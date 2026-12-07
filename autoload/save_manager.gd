extends Node
## SaveManager (autoload)
## Persistent offline save using ConfigFile.
## Corrupted or partially written data is handled safely: unknown keys are kept,
## broken sections are dropped and a backup file is written before overwriting.

const SAVE_PATH := "user://alawni_sniper_save.cfg"
const BACKUP_PATH := "user://alawni_sniper_save.cfg.bak"
const SAVE_VERSION := 2

var _data: Dictionary = {}
var _dirty := false


func _ready() -> void:
	load_game()


func _default_data() -> Dictionary:
	return {
		"meta": {"version": SAVE_VERSION, "created": Time.get_datetime_string_from_system()},
		"progress": {
			"credits": 0,
			"xp": 0,
			"rank": 1,
			"missions_completed": [],
			"unlocked_weapons": ["m24", "pistol"],
			"selected_weapon": "m24",
			"total_shots": 0,
			"total_hits": 0,
		},
		"settings": {
			"language": "ar",
			"graphics_preset": "medium",
			"sensitivity": 1.0,
			"scope_sensitivity": 0.55,
			"invert_y": false,
			"master_volume": 0.9,
			"sfx_volume": 1.0,
			"music_volume": 0.6,
		},
		"missions": {},
	}


func load_game() -> void:
	_data = _default_data()
	var cfg := ConfigFile.new()
	var err := cfg.load(SAVE_PATH)
	if err == ERR_FILE_NOT_FOUND:
		return
	if err != OK:
		push_warning("SaveManager: save file unreadable (%s). Loading backup." % error_string(err))
		_try_backup()
		return
	for section in cfg.get_sections():
		if not _data.has(section):
			_data[section] = {}
		for key in cfg.get_section_keys(section):
			var value: Variant = cfg.get_value(section, key)
			if value == null:
				continue
			_data[section][key] = value
	# Migration: v1 stored weapons as a single string.
	if _data["progress"]["unlocked_weapons"] is String:
		_data["progress"]["unlocked_weapons"] = [_data["progress"]["unlocked_weapons"]]
	_dirty = true


func _try_backup() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(BACKUP_PATH) == OK:
		for section in cfg.get_sections():
			if not _data.has(section):
				_data[section] = {}
			for key in cfg.get_section_keys(section):
				_data[section][key] = cfg.get_value(section, key)
	else:
		push_warning("SaveManager: no usable save, starting with defaults.")


func save_game() -> void:
	var cfg := ConfigFile.new()
	for section in _data:
		for key in _data[section]:
			cfg.set_value(section, key, _data[section][key])
	# Keep a one-generation backup so a half-written file never destroys progress.
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.copy_absolute(
			ProjectSettings.globalize_path(SAVE_PATH),
			ProjectSettings.globalize_path(BACKUP_PATH)
		)
	var err := cfg.save(SAVE_PATH)
	if err != OK:
		push_error("SaveManager: failed to write save file (%s)" % error_string(err))
		return
	_dirty = false


func get_value(section: String, key: String, default_value: Variant = null) -> Variant:
	if _data.has(section) and _data[section] is Dictionary and _data[section].has(key):
		return _data[section][key]
	return default_value


func set_value(section: String, key: String, value: Variant) -> void:
	if not _data.has(section):
		_data[section] = {}
	_data[section][key] = value
	_dirty = true


func has(section: String, key: String) -> bool:
	return _data.has(section) and _data[section] is Dictionary and _data[section].has(key)


func add_credits(amount: int) -> void:
	var credits := int(get_value("progress", "credits", 0)) + amount
	set_value("progress", "credits", credits)


func record_mission_result(mission_id: String, success: bool, score: int, reward: int) -> void:
	var entry := {
		"success": success,
		"score": score,
		"reward": reward,
		"date": Time.get_datetime_string_from_system(),
	}
	var missions: Dictionary = get_value("missions", mission_id, {})
	missions["best_score"] = maxi(int(missions.get("best_score", 0)), score)
	missions["attempts"] = int(missions.get("attempts", 0)) + 1
	missions["last"] = entry
	set_value("missions", mission_id, missions)
	if success:
		var completed: Array = get_value("progress", "missions_completed", [])
		if not completed.has(mission_id):
			completed.append(mission_id)
			set_value("progress", "missions_completed", completed)


func reset_all() -> void:
	_data = _default_data()
	save_game()


func is_dirty() -> bool:
	return _dirty
