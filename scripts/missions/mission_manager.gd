extends Node
## MissionManager (autoload)
## Owns the active mission, routes gameplay events into objectives, tracks the
## clock and decides completion / failure.

signal mission_started(mission: Mission)
signal objective_updated(objective: Objective)
signal objective_completed(objective: Objective)
signal mission_completed(mission: Mission)
signal mission_failed(mission: Mission, reason: String)

var active_mission: Mission
var _running: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE


func begin(raw: Dictionary) -> void:
	active_mission = Mission.from_dict(String(raw.get("id", "mission")), raw)
	_running = true
	mission_started.emit(active_mission)


func _process(delta: float) -> void:
	if not _running or active_mission == null:
		return
	active_mission.elapsed += delta
	if active_mission.time_limit > 0.0 and active_mission.elapsed >= active_mission.time_limit:
		fail("timeout")


func report(event_type: String, amount: int = 1, _position: Vector3 = Vector3.ZERO) -> void:
	if not _running or active_mission == null:
		return
	for objective in active_mission.objectives:
		if objective.type != event_type or objective.is_complete():
			continue
		if objective.advance(amount):
			objective_completed.emit(objective)
			AudioManager.play("mission_alert", -6.0)
		else:
			objective_updated.emit(objective)
	if active_mission.all_objectives_complete():
		complete()


func complete() -> void:
	if not _running:
		return
	_running = false
	active_mission.completed = true
	mission_completed.emit(active_mission)
	Game.finish_mission(true)


func fail(reason: String = "player_dead") -> void:
	if not _running:
		return
	_running = false
	active_mission.failed = true
	mission_failed.emit(active_mission, reason)
	Game.finish_mission(false)


func is_running() -> bool:
	return _running


func objectives_view() -> Array:
	return active_mission.objective_progress() if active_mission != null else []


## Convenience wrappers used by gameplay code.
func on_enemy_defeated(_enemy: Node) -> void:
	report("eliminate", 1)


func on_zone_reached(zone_id: String) -> void:
	if zone_id == "extraction":
		report("extract", 1)
	else:
		report("reach_zone", 1)


func on_interaction(kind: String) -> void:
	match kind:
		"identify": report("identify", 1)
		"free_captain": report("interact", 1)
		"sabotage": report("sabotage", 1)
		"extract": report("extract", 1)
		_: report("interact", 1)


func on_alarm_triggered() -> void:
	fail("alarm_triggered")
