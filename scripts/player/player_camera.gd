extends Node3D
## PlayerCamera — smooth third-person follow with shoulder offset, spring-arm
## collision, adjustable sensitivity and a smooth blend into first-person scope.

@export var target_path: NodePath
@export var sensitivity: float = 1.0
@export var min_pitch: float = -75.0
@export var max_pitch: float = 65.0
@export var follow_distance: float = 3.2
@export var shoulder_offset: Vector3 = Vector3(0.65, 0.25, 0.0)
@export var follow_speed: float = 14.0
@export var camera_height: float = 1.55

@onready var spring_arm: SpringArm3D = $SpringArm
@onready var camera: Camera3D = $SpringArm/Camera

var target: Node3D
var yaw: float = 0.0
var pitch: float = deg_to_rad(-8.0)
var scoped: bool = false
var _scope_blend: float = 0.0


func _ready() -> void:
	target = get_node_or_null(target_path)
	spring_arm.spring_length = follow_distance
	# Explicitly activate the 3D camera; without this the HUD renders over a blank screen.
	camera.make_current()
	camera.current = true
	if target is CollisionObject3D:
		spring_arm.add_excluded_object(target.get_rid())
	if SettingsManager != null:
		sensitivity = SettingsManager.sensitivity
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_apply_look(event.relative)
	elif event is InputEventScreenDrag and MobileInput.active:
		_apply_look(event.relative * 1.6)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_cycle_zoom(1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cycle_zoom(-1)


func _apply_look(relative: Vector2) -> void:
	var sens := sensitivity * (SettingsManager.scope_sensitivity if scoped else SettingsManager.sensitivity)
	if SettingsManager.invert_y:
		relative.y = -relative.y
	yaw -= relative.x * 0.0022 * sens
	pitch = clampf(pitch - relative.y * 0.0022 * sens, deg_to_rad(min_pitch), deg_to_rad(max_pitch))


func set_scoped(value: bool) -> void:
	scoped = value


func _cycle_zoom(_direction: int) -> void:
	pass # Handled by sniper_scope.gd through the weapon manager.


func _process(delta: float) -> void:
	if target == null:
		return
	# Smooth follow: the arm rotates around the player, the camera eases behind it.
	global_position = global_position.lerp(target.global_position + Vector3.UP * camera_height, clampf(follow_speed * delta, 0.0, 1.0))
	rotation.y = lerp_angle(rotation.y, yaw, clampf(follow_speed * delta, 0.0, 1.0))
	spring_arm.rotation.x = lerp_angle(spring_arm.rotation.x, pitch, clampf(follow_speed * delta, 0.0, 1.0))

	_scope_blend = move_toward(_scope_blend, 1.0 if scoped else 0.0, delta * 6.0)
	spring_arm.spring_length = lerpf(follow_distance, 0.12, _scope_blend)
	var target_fov := lerpf(70.0, 12.0, _scope_blend)
	camera.fov = lerpf(camera.fov, target_fov, clampf(8.0 * delta, 0.0, 1.0))
	camera.h_offset = lerpf(camera.h_offset, shoulder_offset.x if not scoped else 0.0, clampf(8.0 * delta, 0.0, 1.0))
	camera.v_offset = lerpf(camera.v_offset, shoulder_offset.y if not scoped else 0.0, clampf(8.0 * delta, 0.0, 1.0))

	if target.has_method("set_camera_basis"):
		target.set_camera_basis(global_transform.basis)


func shake(amount: float, duration: float = 0.12) -> void:
	var tween := create_tween()
	tween.tween_property(camera, "h_offset", camera.h_offset + randf_range(-amount, amount), duration * 0.5)
	tween.tween_property(camera, "h_offset", shoulder_offset.x, duration * 0.5)
