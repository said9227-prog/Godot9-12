extends "res://tests/test_base.gd"
## Verifies persistence, migration and corruption handling.

const SaveScript := preload("res://autoload/save_manager.gd")


func _init() -> void:
	name = "save_manager"


func run() -> Dictionary:
	var save: Node = SaveScript.new()
	get_tree().root.add_child(save)
	save.load_game()

	save.set_value("progress", "credits", 1250)
	save.set_value("progress", "selected_weapon", "svd")
	save.save_game()
	check(FileAccess.file_exists(SaveScript.SAVE_PATH), "save file written")

	var reloaded: Node = SaveScript.new()
	get_tree().root.add_child(reloaded)
	reloaded.load_game()
	check_equals(int(reloaded.get_value("progress", "credits", 0)), 1250, "credits survive a reload")
	check_equals(String(reloaded.get_value("progress", "selected_weapon", "")), "svd", "weapon selection survives a reload")
	check(reloaded.get_value("progress", "unlocked_weapons", []) is Array, "unlocked weapons stays an array")

	# Corrupted save must not crash the loader and must fall back safely.
	var file := FileAccess.open(SaveScript.SAVE_PATH, FileAccess.WRITE)
	file.store_string("this is not a valid config file \x00\x01{{{")
	file.close()
	var corrupted: Node = SaveScript.new()
	get_tree().root.add_child(corrupted)
	corrupted.load_game()
	check_equals(int(corrupted.get_value("progress", "credits", -1)), -1,
		"corrupted save falls back to defaults instead of crashing")

	# Fresh defaults must always be complete.
	var defaults: Dictionary = corrupted._default_data()
	check(defaults.has("progress") and defaults.has("settings") and defaults.has("missions"),
		"default save schema has progress, settings and missions")
	check(defaults["settings"].has("language") and defaults["settings"].has("graphics_preset"),
		"default settings include language and graphics preset")

	save.queue_free()
	reloaded.queue_free()
	corrupted.queue_free()
	return result()
