extends Node
## Headless test runner.
## Run from the project root:
##   godot --headless --path . res://tests/run_tests.tscn
## Exits with code 0 when every check passes, 1 otherwise.
## Autoloads are loaded normally because this runs as a scene, so tests can use
## SaveManager / Localization exactly as the game does.

const TEST_SCRIPTS := [
	"res://tests/test_weapon_data.gd",
	"res://tests/test_missions.gd",
	"res://tests/test_save_manager.gd",
]


func _ready() -> void:
	var total_passed := 0
	var total_failed := 0
	var report: PackedStringArray = []
	for path in TEST_SCRIPTS:
		var script: GDScript = load(path)
		if script == null:
			total_failed += 1
			report.append("[FAIL] %s could not be loaded" % path)
			continue
		var instance: RefCounted = script.new()
		var result: Dictionary = instance.run()
		total_passed += int(result.get("passed", 0))
		total_failed += int(result.get("failed", 0))
		report.append("== %s ==" % String(result.get("name", path)))
		for line in result.get("log", []):
			report.append("   %s" % String(line))
	print("\n".join(report))
	print("ALAWNI SNIPER TESTS: %d passed, %d failed" % [total_passed, total_failed])
	get_tree().quit(0 if total_failed == 0 else 1)
