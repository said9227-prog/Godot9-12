class_name Objective
extends Resource
## Objective — one tracked goal inside a Mission.

var id: String = ""
var type: String = "reach_zone"
var text: String = ""
var current: int = 0
var target: int = 1
var optional: bool = false
var completed: bool = false


static func from_dict(d: Dictionary) -> Objective:
	var o := Objective.new()
	o.id = String(d.get("id", "objective"))
	o.type = String(d.get("type", "reach_zone"))
	var lang := Localization.language if Localization != null else "en"
	o.text = String(d.get("text_ar" if lang == "ar" else "text_en", o.id))
	o.target = int(d.get("count", 1))
	o.optional = bool(d.get("optional", false))
	return o


func advance(amount: int = 1) -> bool:
	current = clampi(current + amount, 0, target)
	if current >= target:
		completed = true
	return completed


func is_complete() -> bool:
	return completed or current >= target


func reset() -> void:
	current = 0
	completed = false
