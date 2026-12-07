class_name WeaponData
extends Resource
## WeaponData — single source of truth for every weapon.
## Loaded once from res://data/weapons.json. weapon.gd is fully data driven, so
## adding a weapon never requires a new script.

@export var id: String = ""
@export var display_name: String = ""
@export var weapon_class: String = "sniper_bolt"
@export var damage: float = 80.0
@export var headshot_multiplier: float = 2.2
@export var fire_rate: float = 1.0
@export var mag_size: int = 5
@export var reserve_ammo: int = 40
@export var reload_time: float = 3.0
@export var recoil_vertical: float = 3.0
@export var recoil_horizontal: float = 0.7
@export var spread_hip: float = 2.2
@export var spread_aim: float = 0.02
@export var muzzle_velocity: float = 800.0
@export var weight: float = 5.0
@export var zoom_levels: Array[int] = [4, 8, 12]
@export var automatic: bool = false
@export var sfx: String = "shot_m24"
@export var unlock_cost: int = 0
@export var description: String = ""

static var _cache: Dictionary = {}


static func load_all() -> Dictionary:
	if not _cache.is_empty():
		return _cache
	var file := FileAccess.open("res://data/weapons.json", FileAccess.READ)
	if file == null:
		push_error("WeaponData: res://data/weapons.json missing")
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not (parsed is Dictionary):
		push_error("WeaponData: weapons.json is not a JSON object")
		return {}
	var table: Dictionary = parsed.get("weapons", {})
	for key in table:
		_cache[key] = from_dict(key, table[key])
	return _cache


static func from_dict(id: String, d: Dictionary) -> WeaponData:
	var w := WeaponData.new()
	w.id = id
	w.display_name = String(d.get("name_en", id))
	w.weapon_class = String(d.get("class", "sniper_bolt"))
	w.damage = float(d.get("damage", 80))
	w.headshot_multiplier = float(d.get("headshot_multiplier", 2.2))
	w.fire_rate = float(d.get("fire_rate", 1.0))
	w.mag_size = int(d.get("mag_size", 5))
	w.reserve_ammo = int(d.get("reserve_ammo", 40))
	w.reload_time = float(d.get("reload_time", 3.0))
	w.recoil_vertical = float(d.get("recoil_vertical", 3.0))
	w.recoil_horizontal = float(d.get("recoil_horizontal", 0.7))
	w.spread_hip = float(d.get("spread_hip", 2.2))
	w.spread_aim = float(d.get("spread_aim", 0.02))
	w.muzzle_velocity = float(d.get("muzzle_velocity", 800.0))
	w.weight = float(d.get("weight", 5.0))
	w.automatic = bool(d.get("auto", false))
	w.sfx = String(d.get("sfx", "shot_m24"))
	w.unlock_cost = int(d.get("unlock_cost", 0))
	w.description = String(d.get("description_en", ""))
	for z in d.get("zoom_levels", [4, 8, 12]):
		w.zoom_levels.append(int(z))
	return w


static func get_weapon(id: String) -> WeaponData:
	load_all()
	return _cache.get(id, null)


static func localized_name(id: String) -> String:
	var file := FileAccess.open("res://data/weapons.json", FileAccess.READ)
	if file == null:
		return id
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	var d: Dictionary = parsed.get("weapons", {}).get(id, {})
	var key := "name_ar" if Localization.language == "ar" else "name_en"
	return String(d.get(key, id))
