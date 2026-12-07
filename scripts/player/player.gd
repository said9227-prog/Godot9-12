extends CharacterBody3D
## Player controller — third person movement with stance states.
## Stances: STAND / WALK / RUN / CROUCH / PRONE. Camera and weapon systems are
## siblings driven from here so a single script owns the movement contract.

signal health_changed(current: float, maximum: float)
signal stamina_changed(current: float, maximum: float)
signal stance_changed(stance: int)
signal died

enum Stance { STAND, WALK, RUN, CROUCH, PRONE }

const SPEEDS := {
	Stance.STAND: 3.2,
	Stance.WALK: 3.2,
	Stance.RUN: 6.4,
	Stance.CROUCH: 1.7,
	Stance.PRONE: 0.9,
}
const ACCELERATION := 12.0
const AIR_CONTROL := 3.0
const GRAVITY := 18.0
const TURN_SPEED := 10.0
const STANCE_HEIGHTS := {Stance.STAND: 1.8, Stance.WALK: 1.8, Stance.RUN: 1.8, Stance.CROUCH: 1.15, Stance.PRONE: 0.55}

@export var max_health: float = 100.0
@export var max_stamina: float = 100.0
@export var stamina_drain: float = 16.0
@export var stamina_regen: float = 12.0

@onready var collision: CollisionShape3D = $CollisionShape3D
@onready var rig: Node3D = $Rig
@onready var head: Node3D = $Head
@onready var footstep_timer: Timer = $FootstepTimer

var health: float
var stamina: float
var stance: int = Stance.STAND
var is_aiming: bool = false
var is_scoped: bool = false
var move_input: Vector2 = Vector2.ZERO
var alive: bool = true
var soldier_visual: Node3D
var _soldier_action_lock: float = 0.0
var _camera_basis: Basis = Basis.IDENTITY
var _step_distance: float = 0.0


func _ready() -> void:
	if rig != null and rig.get_child_count() == 0:
		soldier_visual = SoldierModel.attach(rig, "PlayerSoldier")
	else:
		soldier_visual = rig.get_node_or_null("PlayerSoldier") as Node3D
	health = max_health
	stamina = max_stamina
	health_changed.emit(health, max_health)
	stamina_changed.emit(stamina, max_stamina)
	_apply_stance_shape()


func _physics_process(delta: float) -> void:
	if not alive:
		return
	_read_movement_input()
	_update_stance()
	_apply_gravity(delta)
	_apply_horizontal_motion(delta)
	_update_footsteps(delta)
	move_and_slide()
	_soldier_action_lock = maxf(0.0, _soldier_action_lock - delta)
	if _soldier_action_lock <= 0.0:
		_update_soldier_animation()


func _read_movement_input() -> void:
	var raw := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if MobileInput.active:
		raw = MobileInput.move_vector
	move_input = raw


func _update_stance() -> void:
	var new_stance := stance
	if is_scoped:
		new_stance = Stance.CROUCH if stance != Stance.PRONE else Stance.PRONE
	elif Input.is_action_pressed("prone") or MobileInput.prone_held:
		new_stance = Stance.PRONE
	elif Input.is_action_pressed("crouch") or MobileInput.crouch_held:
		new_stance = Stance.CROUCH
	elif Input.is_action_pressed("sprint") and move_input.length() > 0.2 and stamina > 5.0 and not is_aiming:
		new_stance = Stance.RUN
	elif move_input.length() > 0.1:
		new_stance = Stance.WALK
	else:
		new_stance = Stance.STAND
	if new_stance != stance:
		stance = new_stance
		_apply_stance_shape()
		stance_changed.emit(stance)


func _apply_stance_shape() -> void:
	var height: float = STANCE_HEIGHTS.get(stance, 1.8)
	if collision.shape is CapsuleShape3D:
		var capsule: CapsuleShape3D = collision.shape.duplicate()
		capsule.height = height
		capsule.radius = 0.32 if stance != Stance.PRONE else 0.38
		collision.shape = capsule
	collision.position.y = height * 0.5
	# Keep the skeleton at its authored scale; crouch/prone is animated, not scaled.



func _update_soldier_animation() -> void:
	if soldier_visual == null:
		return
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	var state := "idle"
	if is_scoped or is_aiming:
		state = "aim_walk" if horizontal_speed > 0.25 else "aim"
	elif stance == Stance.CROUCH or stance == Stance.PRONE:
		state = "crouch"
	elif stance == Stance.RUN:
		state = "run"
	elif horizontal_speed > 0.25:
		state = "walk"
	SoldierModel.play_state(soldier_visual, state)


func play_soldier_action(action: String) -> void:
	if soldier_visual == null:
		return
	_soldier_action_lock = 1.15 if action == "reload" else 0.55
	SoldierModel.play_state(soldier_visual, action, true)


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta


func _apply_horizontal_motion(delta: float) -> void:
	var speed: float = SPEEDS.get(stance, 3.2)
	if is_aiming:
		speed *= 0.55
	if is_scoped:
		speed *= 0.35

	var direction := _camera_basis * Vector3(move_input.x, 0.0, move_input.y)
	direction.y = 0.0
	direction = direction.normalized() if direction.length() > 0.01 else Vector3.ZERO

	var accel := ACCELERATION if is_on_floor() else AIR_CONTROL
	var target := direction * speed
	velocity.x = move_toward(velocity.x, target.x, accel * delta * speed)
	velocity.z = move_toward(velocity.z, target.z, accel * delta * speed)

	# Stamina only drains while sprinting on the ground.
	if stance == Stance.RUN and is_on_floor() and direction.length() > 0.1:
		stamina = maxf(0.0, stamina - stamina_drain * delta)
		stamina_changed.emit(stamina, max_stamina)
	else:
		stamina = minf(max_stamina, stamina + stamina_regen * delta)

	# Rotate the body toward movement so the rigged model keeps a natural facing.
	if direction.length() > 0.1 and not is_scoped:
		var target_yaw := atan2(direction.x, direction.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, TURN_SPEED * delta)


func set_camera_basis(basis: Basis) -> void:
	_camera_basis = basis


func _update_footsteps(delta: float) -> void:
	var horizontal := Vector2(velocity.x, velocity.z).length()
	if horizontal < 0.3 or not is_on_floor():
		return
	_step_distance += horizontal * delta
	var stride: float = 1.4 if stance != Stance.RUN else 2.1
	if _step_distance >= stride:
		_step_distance = 0.0
		var volume := -12.0 if stance == Stance.PRONE else -6.0
		AudioManager.play("footstep", volume, randf_range(0.92, 1.08))


func take_damage(amount: float, _hit_position: Vector3 = Vector3.ZERO) -> void:
	if not alive:
		return
	health = maxf(0.0, health - amount)
	health_changed.emit(health, max_health)
	if health <= 0.0:
		_die()


func heal(amount: float) -> void:
	health = minf(max_health, health + amount)
	health_changed.emit(health, max_health)


func _die() -> void:
	alive = false
	velocity = Vector3.ZERO
	died.emit()
	Game.player_died.emit()


func get_eye_position() -> Vector3:
	return head.global_position if head != null else global_position + Vector3.UP * 1.6


func is_alive() -> bool:
	return alive
