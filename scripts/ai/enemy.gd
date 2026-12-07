extends CharacterBody3D
## Enemy — soldier driven by EnemyStateMachine + Perception.
## Uses NavigationAgent3D for pathing and throttled updates (update_interval from
## data/enemies.json) so a dozen enemies stay inside the 30 FPS budget on mobile.

signal died(enemy: Node3D)
signal alerted(enemy: Node3D, position: Vector3)

@export var enemy_type: String = "rifleman"
@export var patrol_path: NodePath
@export var update_interval: float = 0.2

@onready var agent: NavigationAgent3D = $NavigationAgent3D
@onready var vision_ray: RayCast3D = $VisionRay
@onready var state_label: Label3D = $StateLabel

var stats: Dictionary = {}
var health: float = 100.0
var max_health: float = 100.0
var fsm: EnemyStateMachine
var perception: Perception
var target: Node3D
var _update_timer: float = 0.0
var _fire_cooldown: float = 0.0
var _patrol_points: Array[Vector3] = []
var _patrol_index: int = 0
var _search_timer: float = 0.0
var _alive: bool = true
@onready var rig: Node3D = $Rig
var soldier_visual: Node3D


func _ready() -> void:
	# The original enemy scene had collision and a floating label but no rendered soldier.
	if rig != null and rig.get_child_count() == 0:
		soldier_visual = SoldierModel.attach(rig, "EnemySoldier")
	else:
		soldier_visual = rig.get_node_or_null("EnemySoldier") as Node3D
	stats = _load_stats()
	max_health = float(stats.get("health", 100))
	health = max_health
	update_interval = float(stats.get("update_interval", 0.2))
	fsm = EnemyStateMachine.new()
	perception = Perception.new(
		float(stats.get("view_distance", 70.0)),
		float(stats.get("fov_degrees", 110.0)),
		float(stats.get("hearing_radius", 28.0))
	)
	target = get_tree().get_first_node_in_group("player")
	_collect_patrol_points()
	fsm.state_changed.connect(_on_state_changed)
	Game.active_enemies += 1


func _on_state_changed(_from: int, _to: int) -> void:
	if state_label != null and fsm != null:
		state_label.text = fsm.state_name()


func _load_stats() -> Dictionary:
	var file := FileAccess.open("res://data/enemies.json", FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	return parsed.get("enemy_types", {}).get(enemy_type, {})


func _collect_patrol_points() -> void:
	_patrol_points.clear()
	var container := get_node_or_null(patrol_path)
	if container == null:
		return
	for child in container.get_children():
		if child is Marker3D:
			_patrol_points.append(child.global_position)


func _physics_process(delta: float) -> void:
	if not _alive:
		return
	_fire_cooldown = maxf(0.0, _fire_cooldown - delta)
	_update_timer -= delta
	if _update_timer <= 0.0:
		_update_timer = update_interval
		_think()
	_act(delta)
	move_and_slide()
	_update_soldier_animation()
	if state_label != null:
		state_label.text = fsm.state_name()


func _think() -> void:
	var space := get_world_3d().direct_space_state
	var sees := perception.can_see(self, target, space) if target != null else false
	match fsm.state:
		EnemyStateMachine.State.IDLE:
			if sees:
				fsm.transition(EnemyStateMachine.State.ALERT)
			elif not _patrol_points.is_empty():
				fsm.transition(EnemyStateMachine.State.PATROL)
		EnemyStateMachine.State.PATROL:
			if sees:
				fsm.transition(EnemyStateMachine.State.ALERT)
		EnemyStateMachine.State.INVESTIGATE:
			if sees:
				fsm.transition(EnemyStateMachine.State.COMBAT)
			elif fsm.time_in_state > 6.0:
				fsm.transition(EnemyStateMachine.State.SEARCH)
		EnemyStateMachine.State.ALERT:
			if sees and fsm.time_in_state > float(stats.get("reaction_time", 0.6)):
				fsm.transition(EnemyStateMachine.State.COMBAT)
			elif fsm.time_in_state > 4.0:
				fsm.transition(EnemyStateMachine.State.SEARCH)
		EnemyStateMachine.State.SEARCH:
			_search_timer += update_interval
			if sees:
				fsm.transition(EnemyStateMachine.State.COMBAT)
			elif _search_timer > float(stats.get("alert_cooldown", 12.0)):
				_search_timer = 0.0
				perception.forget()
				fsm.transition(EnemyStateMachine.State.PATROL)
		EnemyStateMachine.State.COMBAT:
			if not sees and fsm.time_in_state > 5.0:
				fsm.transition(EnemyStateMachine.State.SEARCH)


func _act(delta: float) -> void:
	match fsm.state:
		EnemyStateMachine.State.IDLE:
			velocity.x = 0.0
			velocity.z = 0.0
		EnemyStateMachine.State.PATROL:
			_move_to(_next_patrol_point(), float(stats.get("walk_speed", 2.4)), delta)
			if global_position.distance_to(_next_patrol_point()) < 1.5:
				_patrol_index = (_patrol_index + 1) % max(1, _patrol_points.size())
		EnemyStateMachine.State.INVESTIGATE, EnemyStateMachine.State.SEARCH:
			_move_to(perception.last_seen_position(), float(stats.get("walk_speed", 2.4)) * 1.3, delta)
		EnemyStateMachine.State.ALERT:
			_face_target(delta)
			velocity.x = 0.0
			velocity.z = 0.0
		EnemyStateMachine.State.COMBAT:
			_face_target(delta)
			_move_to(perception.last_seen_position(), float(stats.get("run_speed", 5.2)) * 0.7, delta)
			_try_fire()
		_:
			velocity = Vector3.ZERO
	velocity.y -= 18.0 * delta if not is_on_floor() else 0.0



func _update_soldier_animation() -> void:
	if soldier_visual == null:
		return
	var speed := Vector2(velocity.x, velocity.z).length()
	match fsm.state:
		EnemyStateMachine.State.COMBAT:
			SoldierModel.play_state(soldier_visual, "aim_walk" if speed > 0.3 else "aim")
		EnemyStateMachine.State.PATROL, EnemyStateMachine.State.INVESTIGATE, EnemyStateMachine.State.SEARCH:
			SoldierModel.play_state(soldier_visual, "run" if speed > 3.2 else "walk")
		_:
			SoldierModel.play_state(soldier_visual, "idle")


func _next_patrol_point() -> Vector3:
	if _patrol_points.is_empty():
		return global_position
	return _patrol_points[_patrol_index]


func _move_to(destination: Vector3, speed: float, delta: float) -> void:
	if agent == null:
		return
	agent.target_position = destination
	var next := agent.get_next_path_position()
	var direction := (next - global_position)
	direction.y = 0.0
	direction = direction.normalized() if direction.length() > 0.05 else Vector3.ZERO
	velocity.x = move_toward(velocity.x, direction.x * speed, 10.0 * delta)
	velocity.z = move_toward(velocity.z, direction.z * speed, 10.0 * delta)
	if direction.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(direction.x, direction.z), 6.0 * delta)


func _face_target(delta: float) -> void:
	if target == null:
		return
	var to_target := target.global_position - global_position
	rotation.y = lerp_angle(rotation.y, atan2(to_target.x, to_target.z), 6.0 * delta)


func _try_fire() -> void:
	if target == null or _fire_cooldown > 0.0:
		return
	var accuracy := float(stats.get("accuracy", 0.5))
	if randf() > accuracy:
		_fire_cooldown = float(stats.get("fire_rate", 1.6))
		AudioManager.play_at("shot_m24", global_position, -10.0)
		return
	_fire_cooldown = float(stats.get("fire_rate", 1.6))
	AudioManager.play_at("shot_m24", global_position, -6.0)
	if target.has_method("take_damage"):
		target.take_damage(float(stats.get("damage", 12)), target.global_position)


func hear_noise(position: Vector3) -> void:
	if perception.can_hear(self, position):
		perception._last_seen_position = position
		perception._has_seen = true
		alerted.emit(self, position)
		fsm.transition(EnemyStateMachine.State.INVESTIGATE)


func take_damage(amount: float, hit_position: Vector3 = Vector3.ZERO) -> void:
	if not _alive:
		return
	health = maxf(0.0, health - amount * (1.0 - clampf(float(stats.get("armor", 0)) / 200.0, 0.0, 0.6)))
	if hit_position != Vector3.ZERO and hit_position.y > global_position.y + 1.2:
		health = 0.0
	if health <= 0.0:
		_die()
	else:
		fsm.transition(EnemyStateMachine.State.ALERT, true)
		hear_noise(hit_position if hit_position != Vector3.ZERO else global_position)


func is_headshot_hit(hit_position: Vector3) -> bool:
	return hit_position.y > global_position.y + 1.2


func is_alive() -> bool:
	return _alive


func _die() -> void:
	_alive = false
	fsm.transition(EnemyStateMachine.State.DEFEATED, true)
	velocity = Vector3.ZERO
	if vision_ray != null:
		vision_ray.enabled = false
	Game.on_enemy_defeated()
	died.emit(self)
	set_physics_process(false)
	# Fade and free the corpse to keep the scene graph small on mobile.
	# Collapse the ragdoll-free corpse and free it later to keep the tree small.
	var tween := create_tween()
	tween.tween_property(self, "rotation:x", -1.4, 0.6).set_trans(Tween.TRANS_QUAD)
	tween.tween_interval(45.0)
	tween.tween_callback(queue_free)
