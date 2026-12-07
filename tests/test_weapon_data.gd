extends "res://tests/test_base.gd"
## Verifies every weapon in data/weapons.json loads into a valid WeaponData.

const REQUIRED := ["m24", "awm", "m40", "svd", "barrett", "pistol"]


func _init() -> void:
	name = "weapon_data"


func run() -> Dictionary:
	var weapons := WeaponData.load_all()
	check(weapons.size() >= REQUIRED.size(), "weapons.json parses into %d weapons" % weapons.size())
	for id in REQUIRED:
		check(weapons.has(id), "weapon '%s' exists" % id)
		var w: WeaponData = weapons.get(id)
		if w == null:
			continue
		check(w.damage > 0.0, "'%s' has damage > 0 (%.0f)" % [id, w.damage])
		check(w.mag_size > 0, "'%s' has a magazine (%d)" % [id, w.mag_size])
		check(w.fire_rate > 0.0, "'%s' has a fire rate (%.2f)" % [id, w.fire_rate])
		check(w.zoom_levels.size() >= 1, "'%s' has zoom levels (%s)" % [id, str(w.zoom_levels)])
		check(w.reload_time > 0.0, "'%s' has a reload time" % id)
	var barrett := WeaponData.get_weapon("barrett")
	check(barrett != null and barrett.damage > WeaponData.get_weapon("m24").damage,
		"Barrett out-damages the M24")
	check(WeaponData.get_weapon("nope") == null, "unknown weapon id returns null")
	return result()
