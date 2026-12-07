class_name RecoilPattern
extends RefCounted
## RecoilPattern — deterministic, seedable recoil with recovery.
## Vertical kick is applied first, horizontal drift is randomised within a cone so
## a player can learn the pattern of each weapon.

var vertical: float = 3.0
var horizontal: float = 0.7
var recovery_speed: float = 6.0
var _accumulated: Vector2 = Vector2.ZERO
var _rng := RandomNumberGenerator.new()


func _init(v: float = 3.0, h: float = 0.7, seed_value: int = 0) -> void:
	vertical = v
	horizontal = h
	if seed_value != 0:
		_rng.seed = seed_value


func kick() -> Vector2:
	var side := _rng.randf_range(-1.0, 1.0)
	_accumulated.x += side * horizontal
	_accumulated.y += vertical
	return Vector2(_accumulated.x - (_accumulated.x - side * horizontal), vertical)


func current_offset() -> Vector2:
	return _accumulated


func recover(delta: float) -> Vector2:
	_accumulated = _accumulated.move_toward(Vector2.ZERO, recovery_speed * delta)
	return _accumulated


func reset() -> void:
	_accumulated = Vector2.ZERO
