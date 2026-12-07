extends "res://tests/test_base.gd"
## Verifies mission definitions and objective progression logic.

func _init() -> void:
	name = "missions"


func run() -> Dictionary:
	var missions := Game.MissionLibrary.all_missions()
	check(missions.size() >= 3, "at least 3 missions defined (%d)" % missions.size())
	for raw in missions:
		var mission := Mission.from_dict(String(raw["id"]), raw)
		check(not mission.title.is_empty(), "mission '%s' has a title" % mission.id)
		check(not mission.briefing.is_empty(), "mission '%s' has a briefing" % mission.id)
		check(mission.objectives.size() >= 3, "mission '%s' has >= 3 objectives" % mission.id)
		check(mission.reward_credits > 0, "mission '%s' has a reward" % mission.id)
		check(not mission.fail_conditions.is_empty(), "mission '%s' has fail conditions" % mission.id)
		check(not mission.all_objectives_complete(), "mission '%s' starts incomplete" % mission.id)
		for objective in mission.objectives:
			check(objective.target >= 1, "objective '%s' has a target count" % objective.id)
			objective.advance(objective.target)
			check(objective.is_complete(), "objective '%s' completes after enough progress" % objective.id)
		check(mission.all_objectives_complete(), "mission '%s' completes when objectives are done" % mission.id)
		check(mission.progress_ratio() >= 1.0, "mission '%s' progress ratio reaches 1.0" % mission.id)
	var m := Mission.from_dict("x", Game.MissionLibrary.get_mission("recon_ridge"))
	m.objectives[0].reset()
	check(not m.objectives[0].is_complete(), "objective reset clears completion")
	return result()
