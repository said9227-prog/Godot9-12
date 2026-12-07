extends DirectionalLight3D
## DayNight — slow sun rotation with warm/cool colour shifts. Disabled on LOW.

@export var day_length_seconds: float = 900.0
@export var enabled_cycle: bool = true

var _time: float = 0.28


func _ready() -> void:
	enabled_cycle = bool(SettingsManager.get_preset().get("day_night", true))
	_apply()


func _process(delta: float) -> void:
	if not enabled_cycle:
		return
	_time = fposmod(_time + delta / maxf(60.0, day_length_seconds), 1.0)
	_apply()


func _apply() -> void:
	var angle := _time * TAU
	rotation.x = -PI * 0.5 + sin(angle) * 1.1
	rotation.y = angle * 0.35
	var daylight := clampf(sin(angle) * 0.6 + 0.55, 0.12, 1.0)
	light_energy = daylight * 1.25
	light_color = Color(1.0, 0.94, 0.82).lerp(Color(1.0, 0.72, 0.5), 1.0 - daylight)
	shadow_enabled = SettingsManager.shadow_quality() > 0
