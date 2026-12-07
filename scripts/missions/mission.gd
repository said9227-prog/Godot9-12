class_name Mission
extends Resource
## Mission — runtime representation of one entry from data/missions.json.

var id: String = ""
var title: String = ""
var briefing: String = ""
var map: String = "forest"
var type: String = "reconnaissance"
var difficulty: int = 1
var reward_credits: int = 500
var time_limit: float = 600.0
var objectives: Array = []
var fail_conditions: Array = []
var completed: bool = false
var failed: bool = false
var elapsed: float = 0.0


static func from_dict(id: String, d: Dictionary) -> Mission:
	var m := Mission.new()
	m.id = id
	var lang := Localization.language if Localization != null else "en"
	m.title = String(d.get("title_ar" if lang == "ar" else "title_en", id))
	m.briefing = String(d.get("briefing_ar" if lang == "ar" else "briefing_en", ""))
	m.map = String(d.get("map", "forest"))
	m.type = String(d.get("type", "reconnaissance"))
	m.difficulty = int(d.get("difficulty", 1))
	m.reward_credits = int(d.get("reward_credits", 500))
	m.time_limit = float(d.get("time_limit", 600.0))
	m.fail_conditions = d.get("fail_conditions", [])
	for o in d.get("objectives", []):
		m.objectives.append(Objective.from_dict(o))
	return m


func objective_progress() -> Array:
	var out: Array = []
	for o in objectives:
		out.append({"id": o.id, "text": o.text, "current": o.current, "target": o.target, "done": o.is_complete()})
	return out


func all_objectives_complete() -> bool:
	for o in objectives:
		if not o.is_complete():
			return false
	return true


func progress_ratio() -> float:
	if objectives.is_empty():
		return 0.0
	var done := 0.0
	for o in objectives:
		done += clampf(float(o.current) / float(o.target), 0.0, 1.0)
	return done / objectives.size()
