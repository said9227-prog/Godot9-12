extends Node
## SettingsManager (autoload)
## Graphics presets + input sensitivity + audio levels.
## Presets are tuned for the reference device: MT6765 / 6 GB / 720x1504 @ 30 FPS.

signal settings_changed

const PRESETS := {
	"low": {
		"render_scale": 0.65,
		"shadows": 0,
		"msaa": 0,
		"vegetation_density": 0.25,
		"draw_distance": 320.0,
		"lod_bias": 1.6,
		"particles": false,
		"fog": true,
		"day_night": false,
	},
	"medium": {
		"render_scale": 0.85,
		"shadows": 1,
		"msaa": 1,
		"vegetation_density": 0.6,
		"draw_distance": 520.0,
		"lod_bias": 1.1,
		"particles": true,
		"fog": true,
		"day_night": true,
	},
	"high": {
		"render_scale": 1.0,
		"shadows": 2,
		"msaa": 2,
		"vegetation_density": 1.0,
		"draw_distance": 800.0,
		"lod_bias": 0.85,
		"particles": true,
		"fog": true,
		"day_night": true,
	},
}

var language: String = "ar"
var graphics_preset: String = "medium"
var sensitivity: float = 1.0
var scope_sensitivity: float = 0.55
var invert_y: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	apply_graphics_preset(graphics_preset)


func load_settings() -> void:
	language = String(SaveManager.get_value("settings", "language", "ar"))
	graphics_preset = String(SaveManager.get_value("settings", "graphics_preset", "medium"))
	sensitivity = float(SaveManager.get_value("settings", "sensitivity", 1.0))
	scope_sensitivity = float(SaveManager.get_value("settings", "scope_sensitivity", 0.55))
	invert_y = bool(SaveManager.get_value("settings", "invert_y", false))
	if not PRESETS.has(graphics_preset):
		graphics_preset = "medium"


func save_settings() -> void:
	SaveManager.set_value("settings", "language", language)
	SaveManager.set_value("settings", "graphics_preset", graphics_preset)
	SaveManager.set_value("settings", "sensitivity", sensitivity)
	SaveManager.set_value("settings", "scope_sensitivity", scope_sensitivity)
	SaveManager.set_value("settings", "invert_y", invert_y)
	SaveManager.save_game()
	settings_changed.emit()


func set_preset(preset: String) -> void:
	if not PRESETS.has(preset):
		push_warning("SettingsManager: unknown preset '%s'" % preset)
		return
	graphics_preset = preset
	apply_graphics_preset(preset)
	save_settings()


func get_preset() -> Dictionary:
	return PRESETS.get(graphics_preset, PRESETS["medium"])


func apply_graphics_preset(preset: String) -> void:
	var p: Dictionary = PRESETS.get(preset, PRESETS["medium"])
	var window := get_window()
	if window != null:
		var scale := float(p["render_scale"])
		var base := Vector2i(1504, 720)
		window.size = Vector2i(Vector2(base) * scale) if scale < 1.0 else base
	ProjectSettings.set_setting("rendering/anti_aliasing/quality/msaa_3d", int(p["msaa"]))
	var env := get_tree().root.get_node_or_null("WorldEnvironment")
	if env != null and env is WorldEnvironment:
		var environment: Environment = env.environment
		environment.fog_enabled = bool(p["fog"])
		environment.glow_enabled = preset == "high"


func shadow_quality() -> int:
	return int(get_preset().get("shadows", 1))


func vegetation_density() -> float:
	return float(get_preset().get("vegetation_density", 0.6))


func draw_distance() -> float:
	return float(get_preset().get("draw_distance", 520.0))
