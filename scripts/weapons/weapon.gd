class_name Weapon
extends Node3D
## Weapon — one modular implementation driven by WeaponData.
## Handles firing, ammo/magazine state, reloading, recoil, spread, muzzle flash,
## tracers and audio. Attach to any weapon model; the model is only a visual.

signal fired(weapon: Weapon)
signal reloaded(weapon: Weapon)
signal ammo_changed(mag_ammo: int, reserve_ammo: int)
signal empty(weapon: Weapon)

@export var data_path: String = "m24"

var muzzle: Marker3D
var muzzle_flash: OmniLight3D
var animation_player: AnimationPlayer

var data: WeaponData
var mag_ammo: int = 0
var reserve_ammo: int = 0
var cooldown: float = 0.0
var is_reloading: bool = false
var _reload_timer: float = 0.0
var _recoil: RecoilPattern
var _muzzle_timer: float = 0.0


func _ready() -> void:
	_ensure_nodes()
	setup(data_path)


## The weapon can be built in code (weapon_manager) or from weapon.tscn; both
## must end up with a muzzle, a flash light and an animation player.
func _ensure_nodes() -> void:
	if get_node_or_null("Muzzle") == null:
		var muzzle_node := Marker3D.new()
		muzzle_node.name = "Muzzle"
		muzzle_node.position = Vector3(0, 0.01, -1.32)
		add_child(muzzle_node)
		var flash := OmniLight3D.new()
		flash.name = "Flash"
		flash.light_color = Color(1.0, 0.72, 0.32)
		flash.omni_range = 4.0
		flash.visible = false
		muzzle_node.add_child(flash)
	if get_node_or_null("AnimationPlayer") == null:
		add_child(AnimationPlayer.new())
	var has_mesh := false
	for child in get_children():
		if child is MeshInstance3D or child.name == "ImportedWeaponVisual":
			has_mesh = true
	if not has_mesh:
		var imported_path := "res://assets/models/sniper.glb" if data_path in ["m24", "m40", "awm", "svd", "barrett"] else "res://assets/models/pistol.glb"
		if ResourceLoader.exists(imported_path):
			var packed := load(imported_path) as PackedScene
			if packed != null:
				var visual := packed.instantiate() as Node3D
				if visual != null:
					visual.name = "ImportedWeaponVisual"
					visual.scale = Vector3.ONE * 0.42
					visual.rotation_degrees = Vector3(0, 180, 0)
					add_child(visual)
		if not has_node("ImportedWeaponVisual"):
			add_child(MeshFactory.build_sniper_rifle(data_path))
	muzzle = get_node("Muzzle")
	muzzle_flash = get_node("Muzzle/Flash")
	animation_player = get_node("AnimationPlayer")


func setup(weapon_id: String) -> void:
	data = WeaponData.get_weapon(weapon_id)
	if data == null:
		push_error("Weapon.setup: unknown weapon '%s'" % weapon_id)
		data = WeaponData.new()
	data_path = weapon_id
	mag_ammo = data.mag_size
	reserve_ammo = data.reserve_ammo
	_recoil = RecoilPattern.new(data.recoil_vertical, data.recoil_horizontal, weapon_id.hash())
	if muzzle_flash != null:
		muzzle_flash.visible = false
	ammo_changed.emit(mag_ammo, reserve_ammo)


func _process(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	if is_reloading:
		_reload_timer -= delta
		if _reload_timer <= 0.0:
			_finish_reload()
	if _muzzle_timer > 0.0:
		_muzzle_timer -= delta
		if _muzzle_timer <= 0.0 and muzzle_flash != null:
			muzzle_flash.visible = false
	if _recoil != null:
		_recoil.recover(delta)


func can_fire() -> bool:
	return cooldown <= 0.0 and not is_reloading and mag_ammo > 0


func fire(aim_point: Vector3, shooter: Node3D) -> Dictionary:
	if not can_fire():
		if mag_ammo <= 0 and not is_reloading:
			empty.emit(self)
			AudioManager.play("ui_click", -14.0)
		return {}
	cooldown = 1.0 / maxf(0.05, data.fire_rate)
	mag_ammo -= 1
	ammo_changed.emit(mag_ammo, reserve_ammo)

	var spread := data.spread_aim if (shooter.has_method("is_scoped") and shooter.is_scoped()) else data.spread_hip
	var direction := (aim_point - muzzle.global_position).normalized()
	direction = direction.rotated(Vector3.UP, deg_to_rad(randf_range(-spread, spread)))
	direction = direction.rotated(direction.cross(Vector3.UP).normalized(), deg_to_rad(randf_range(-spread, spread)))

	var result := _hitscan(muzzle.global_position, direction * data.muzzle_velocity, shooter)
	_play_fire_effects()
	fired.emit(self)
	return result


func _hitscan(from: Vector3, to: Vector3, shooter: Node3D) -> Dictionary:
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from, from + to)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	if shooter is CollisionObject3D:
		query.exclude = [shooter.get_rid()]
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return {}
	var collider: Object = hit.get("collider")
	var is_headshot := false
	var damage := data.damage
	if collider != null and collider.has_method("take_damage"):
		if collider.has_method("is_headshot_hit"):
			is_headshot = collider.is_headshot_hit(hit.get("position", Vector3.ZERO))
		if is_headshot:
			damage *= data.headshot_multiplier
		collider.take_damage(damage, hit.get("position", Vector3.ZERO))
		Game.register_shot(true)
	else:
		Game.register_shot(false)
	return {
		"position": hit.get("position", Vector3.ZERO),
		"normal": hit.get("normal", Vector3.UP),
		"collider": collider,
		"damage": damage,
		"headshot": is_headshot,
	}


func _play_fire_effects() -> void:
	AudioManager.play_at(data.sfx, muzzle.global_position, -2.0, randf_range(0.97, 1.03))
	if muzzle_flash != null:
		muzzle_flash.visible = true
		muzzle_flash.light_energy = randf_range(2.4, 3.6)
		_muzzle_timer = 0.055
	if animation_player != null and animation_player.has_animation("fire"):
		animation_player.play("fire")


func start_reload() -> bool:
	if is_reloading or mag_ammo >= data.mag_size or reserve_ammo <= 0:
		return false
	is_reloading = true
	_reload_timer = data.reload_time
	AudioManager.play("reload", -4.0)
	if animation_player != null and animation_player.has_animation("reload"):
		animation_player.play("reload")
	return true


func _finish_reload() -> void:
	is_reloading = false
	var needed := data.mag_size - mag_ammo
	var taken := mini(needed, reserve_ammo)
	mag_ammo += taken
	reserve_ammo -= taken
	ammo_changed.emit(mag_ammo, reserve_ammo)
	reloaded.emit(self)


func recoil_offset() -> Vector2:
	return _recoil.current_offset() if _recoil != null else Vector2.ZERO


func zoom_levels() -> Array:
	return data.zoom_levels if data != null else [4, 8, 12]


func ammo_text() -> String:
	return "%d / %d" % [mag_ammo, reserve_ammo]
