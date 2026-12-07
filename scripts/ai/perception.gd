class_name Perception
extends RefCounted
## Perception — vision cone + hearing for enemy AI.
## Line of sight is raycast only when the target is inside the view cone, which
## keeps the per-frame cost low even with many enemies.

var view_distance: float = 70.0
var fov_degrees: float = 110.0
var hearing_radius: float = 28.0
var eye_height: float = 1.6

var _last_seen_position: Vector3 = Vector3.ZERO
var _has_seen: bool = false


func _init(distance: float = 70.0, fov: float = 110.0, hearing: float = 28.0) -> void:
	view_distance = distance
	fov_degrees = fov
	hearing_radius = hearing


func can_see(observer: Node3D, target: Node3D, space: PhysicsDirectSpaceState3D) -> bool:
	if target == null or observer == null:
		return false
	var eye := observer.global_position + Vector3.UP * eye_height
	var target_pos: Vector3 = target.global_position + Vector3.UP * 1.2
	var to_target := target_pos - eye
	if to_target.length() > view_distance:
		return false
	var forward := -observer.global_transform.basis.z
	var angle := rad_to_deg(forward.angle_to(to_target.normalized()))
	if angle > fov_degrees * 0.5:
		return false
	var query := PhysicsRayQueryParameters3D.create(eye, target_pos)
	query.exclude = [observer.get_rid()]
	if observer is CollisionObject3D:
		query.exclude = [observer.get_rid()]
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return false
	var collider: Object = hit.get("collider")
	if collider == target:
		_last_seen_position = target_pos
		_has_seen = true
		return true
	return false


func can_hear(observer: Node3D, noise_position: Vector3) -> bool:
	return observer.global_position.distance_to(noise_position) <= hearing_radius


func last_seen_position() -> Vector3:
	return _last_seen_position


func has_seen_target() -> bool:
	return _has_seen


func forget() -> void:
	_has_seen = false
