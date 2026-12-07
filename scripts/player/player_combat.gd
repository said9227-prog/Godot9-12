extends Node3D
## PlayerCombat — binds input to the weapon manager, the camera and the scope.
## Owns the "shoot / aim / scope / reload / switch" contract so player.gd stays
## purely about movement and stances.

@onready var player: CharacterBody3D = get_parent()
@onready var camera_rig = $"../CameraRig"
@onready var camera: Camera3D = $"../CameraRig/SpringArm/Camera"
@onready var weapon_manager = $"../WeaponManager"
@onready var scope = $"../SniperScope"

var aiming: bool = false
var scoped: bool = false
var _fire_cooldown: float = 0.0


func _ready() -> void:
	scope.setup(camera, weapon_manager.zoom_levels())
	weapon_manager.weapon_changed.connect(_on_weapon_changed)
	scope.zoom_changed.connect(func(level: int): player.is_scoped = scoped)
	MobileInput.action_pressed.connect(_on_mobile_action)
	MobileInput.action_released.connect(_on_mobile_action_released)


func _on_weapon_changed(weapon: Weapon) -> void:
	if weapon != null:
		scope.setup(camera, weapon.zoom_levels())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("fire"):
		_fire()
	elif event.is_action_pressed("reload"):
		weapon_manager.reload()
	elif event.is_action_pressed("scope_toggle"):
		toggle_scope()
	elif event.is_action_pressed("scope_zoom_in"):
		scope.cycle_zoom(1)
	elif event.is_action_pressed("scope_zoom_out"):
		scope.cycle_zoom(-1)
	elif event.is_action_pressed("weapon_next"):
		weapon_manager.switch_next()
	elif event.is_action_pressed("aim"):
		set_aiming(not aiming)


func _on_mobile_action(action: String) -> void:
	match action:
		"fire": _fire()
		"scope_toggle": toggle_scope()
		"reload":
			weapon_manager.reload()
			if player.has_method("play_soldier_action"):
				player.play_soldier_action("reload")
		"weapon_next": weapon_manager.switch_next()
		"aim": set_aiming(true)


func _on_mobile_action_released(action: String) -> void:
	if action == "aim":
		set_aiming(false)


func _process(delta: float) -> void:
	_fire_cooldown = maxf(0.0, _fire_cooldown - delta)
	# Holding the fire button keeps firing for automatic weapons.
	if MobileInput.fire_held and weapon_manager.current_weapon() != null:
		if weapon_manager.current_weapon().data.automatic and _fire_cooldown <= 0.0:
			_fire()
	# Touch look is consumed here and forwarded to the camera.
	var look := MobileInput.consume_look()
	if look != Vector2.ZERO and camera_rig.has_method("_apply_look"):
		camera_rig._apply_look(look)


func _fire() -> void:
	if Game.state != Game.State.PLAYING and Game.state != Game.State.BRIEFING:
		return
	if weapon_manager.is_reloading():
		return
	var active_weapon: Weapon = weapon_manager.current_weapon()
	if active_weapon != null and active_weapon.can_fire() and player.has_method("play_soldier_action"):
		player.play_soldier_action("fire")
	var result: Dictionary = weapon_manager.fire(_aim_point(), player)
	if not result.is_empty():
		_fire_cooldown = 0.12
		if camera_rig.has_method("shake"):
			var kick: Vector2 = weapon_manager.current_weapon().recoil_offset()
			camera_rig.shake(0.02 + kick.length() * 0.004)
		if result.get("headshot", false):
			Game.add_score(75)


func _aim_point() -> Vector3:
	var space := get_world_3d().direct_space_state
	var from := camera.global_position
	var to := from + (-camera.global_transform.basis.z) * 1200.0
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [player.get_rid()]
	var hit := space.intersect_ray(query)
	return hit.get("position", to) if not hit.is_empty() else to


func toggle_scope() -> void:
	scoped = not scoped
	scope.set_active(scoped)
	player.is_scoped = scoped
	player.is_aiming = scoped or aiming
	camera_rig.set_scoped(scoped)


func set_aiming(value: bool) -> void:
	aiming = value
	player.is_aiming = aiming or scoped
	camera_rig.set_scoped(scoped)
