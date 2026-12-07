extends CanvasLayer
## SniperScope — functional scope overlay bound to the live aiming system.
## The overlay is a Control with a circular mask drawn in code; magnification is
## applied to the real Camera3D FOV, so what you see through the reticle is the
## actual scene at the actual zoom level.

signal zoom_changed(level: int)

@export var zoom_levels: Array[int] = [4, 8, 12]
@export var transition_speed: float = 8.0

var active: bool = false
var zoom_index: int = 0
var _target_fov: float = 70.0
var _camera: Camera3D
var _overlay
var _reticle


func _ready() -> void:
	_overlay = preload("res://scripts/ui/scope_overlay.gd").new()
	_overlay.visible = false
	add_child(_overlay)
	layer = 10


func setup(camera: Camera3D, weapon_zoom_levels: Array) -> void:
	_camera = camera
	zoom_levels.clear()
	for z in weapon_zoom_levels:
		zoom_levels.append(int(z))
	if zoom_levels.is_empty():
		zoom_levels = [4, 8, 12]
	zoom_index = 0


func toggle() -> void:
	set_active(not active)


func set_active(value: bool) -> void:
	active = value
	if _overlay != null:
		_overlay.visible = active
	if active:
		_apply_zoom()
	else:
		_target_fov = 70.0
		if _camera != null:
			_camera.fov = 70.0


func cycle_zoom(direction: int) -> void:
	if not active:
		return
	zoom_index = wrapi(zoom_index + direction, 0, zoom_levels.size())
	_apply_zoom()


func _apply_zoom() -> void:
	var magnification := float(zoom_levels[zoom_index])
	_target_fov = clampf(70.0 / magnification, 3.0, 70.0)
	if _camera != null:
		var tween := create_tween()
		tween.tween_property(_camera, "fov", _target_fov, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	zoom_changed.emit(zoom_levels[zoom_index])


func current_zoom() -> int:
	return zoom_levels[zoom_index] if not zoom_levels.is_empty() else 1


func is_active() -> bool:
	return active


func _process(delta: float) -> void:
	if active and _overlay != null and _camera != null:
		_overlay.update_readout(current_zoom(), _camera.global_transform.basis)
