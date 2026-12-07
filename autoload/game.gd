extends Node
## GameManager (autoload: Game)
## Global game state: scene flow, mission lifecycle, player progress, pause.

signal state_changed(old_state: int, new_state: int)
signal score_changed(score: int)
signal player_died

enum State { MENU, BRIEFING, PLAYING, PAUSED, RESULTS }

const MAP_SCENES := {
	"forest": "res://scenes/maps/forest.tscn",
	"desert": "res://scenes/maps/desert.tscn",
	"city": "res://scenes/maps/city.tscn",
	"base": "res://scenes/maps/base.tscn",
	"snow": "res://scenes/maps/snow.tscn",
	"port": "res://scenes/maps/port.tscn",
}
const MAX_ACTIVE_ENEMIES := 12

var state: int = State.MENU
var current_map_id: String = "forest"
var current_mission_id: String = ""
var score: int = 0
var shots_fired: int = 0
var shots_hit: int = 0
var enemies_defeated: int = 0
var mission_start_time: float = 0.0
var unlocked_weapons: Array[String] = ["m24", "pistol"]
var selected_weapon: String = "m24"
var active_enemies: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_apply_loaded_profile()


func _apply_loaded_profile() -> void:
	if SaveManager.has("progress", "unlocked_weapons"):
		var saved: Array = SaveManager.get_value("progress", "unlocked_weapons", ["m24", "pistol"])
		unlocked_weapons.clear()
		for w in saved:
			unlocked_weapons.append(String(w))
	selected_weapon = String(SaveManager.get_value("progress", "selected_weapon", "m24"))


func set_state(new_state: int) -> void:
	if new_state == state:
		return
	var old := state
	state = new_state
	state_changed.emit(old, new_state)
	get_tree().paused = (new_state == State.PAUSED)


func start_mission(mission_id: String) -> void:
	current_mission_id = mission_id
	var mission: Dictionary = MissionLibrary.get_mission(mission_id)
	if mission.is_empty():
		push_error("Game.start_mission: unknown mission '%s'" % mission_id)
		return
	current_map_id = String(mission.get("map", "forest"))
	reset_session_stats()
	set_state(State.BRIEFING)
	MissionManager.begin(mission)
	load_map(current_map_id)


func reset_session_stats() -> void:
	score = 0
	shots_fired = 0
	shots_hit = 0
	enemies_defeated = 0
	active_enemies = 0
	mission_start_time = Time.get_ticks_msec() / 1000.0
	score_changed.emit(score)


func load_map(map_id: String) -> void:
	var path: String = MAP_SCENES.get(map_id, MAP_SCENES["forest"])
	if not ResourceLoader.exists(path):
		push_error("Game.load_map: missing scene %s" % path)
		return
	get_tree().change_scene_to_file(path)


func on_enemy_defeated() -> void:
	enemies_defeated += 1
	active_enemies = maxi(0, active_enemies - 1)
	add_score(150)


func register_shot(hit: bool) -> void:
	shots_fired += 1
	if hit:
		shots_hit += 1
		add_score(25)


func add_score(amount: int) -> void:
	score += amount
	score_changed.emit(score)


func accuracy() -> float:
	if shots_fired == 0:
		return 0.0
	return float(shots_hit) / float(shots_fired)


func mission_time() -> float:
	return (Time.get_ticks_msec() / 1000.0) - mission_start_time


func finish_mission(success: bool) -> void:
	var reward := 0
	if success:
		reward = (MissionManager.active_mission.reward_credits if MissionManager.active_mission != null else 500) + int(score * 0.1)
		_grant_weapon_unlocks()
	SaveManager.add_credits(reward)
	SaveManager.record_mission_result(current_mission_id, success, score, reward)
	SaveManager.save_game()
	set_state(State.RESULTS)
	get_tree().change_scene_to_file("res://scenes/results_screen.tscn")


func _grant_weapon_unlocks() -> void:
	var unlock_order: Array[String] = ["m40", "svd", "awm", "barrett"]
	for weapon_id in unlock_order:
		if weapon_id in unlocked_weapons:
			continue
		if SaveManager.get_value("progress", "credits", 0) >= 1500:
			unlocked_weapons.append(weapon_id)
			break
	SaveManager.set_value("progress", "unlocked_weapons", unlocked_weapons)
	SaveManager.set_value("progress", "selected_weapon", selected_weapon)


func return_to_menu() -> void:
	set_state(State.MENU)
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func toggle_pause() -> void:
	if state == State.PLAYING:
		set_state(State.PAUSED)
	elif state == State.PAUSED:
		set_state(State.PLAYING)


## Lightweight mission lookup so data is read once at startup.
class MissionLibrary:
	static var _missions: Dictionary = {}
	static var _loaded := false

	static func load_missions() -> void:
		if _loaded:
			return
		var file := FileAccess.open("res://data/missions.json", FileAccess.READ)
		if file == null:
			push_error("MissionLibrary: data/missions.json not found")
			return
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		if parsed is Dictionary:
			_missions = parsed.get("missions", parsed)
		_loaded = true

	static func get_mission(id: String) -> Dictionary:
		load_missions()
		return _missions.get(id, {})

	static func all_missions() -> Array:
		load_missions()
		var out: Array = []
		for key in _missions:
			var m: Dictionary = _missions[key].duplicate()
			m["id"] = key
			out.append(m)
		out.sort_custom(func(a, b): return int(a.get("order", 0)) < int(b.get("order", 0)))
		return out
