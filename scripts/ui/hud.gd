extends Control
## HUD — health, stamina, ammo, objectives, compass, scope readout and the pause
## button. Every string goes through Localization so the HUD is Arabic-first.

var health_bar: ProgressBar
var stamina_bar: ProgressBar
var ammo_label: Label
var weapon_label: Label
var objective_box: VBoxContainer
var compass_bar: Label
var scope_label: Label
var alert_label: Label
var health_label: Label
var stamina_label: Label
var objectives_title: Label

var player: Node3D
var weapon_manager


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()
	refresh_objectives()


func _build_ui() -> void:
	# Top-left: vitals.
	var vitals := VBoxContainer.new()
	vitals.set_anchors_preset(Control.PRESET_TOP_LEFT)
	vitals.position = Vector2(32, 28)
	vitals.add_theme_constant_override("separation", 6)
	add_child(vitals)

	health_label = Label.new()
	health_label.text = Localization.t("hud.health")
	vitals.add_child(health_label)
	health_bar = ProgressBar.new()
	health_bar.name = "HealthBar"
	health_bar.custom_minimum_size = Vector2(280, 22)
	health_bar.max_value = 100.0
	health_bar.value = 100.0
	health_bar.show_percentage = false
	vitals.add_child(health_bar)

	stamina_label = Label.new()
	stamina_label.text = Localization.t("hud.stamina")
	vitals.add_child(stamina_label)
	stamina_bar = ProgressBar.new()
	stamina_bar.name = "StaminaBar"
	stamina_bar.custom_minimum_size = Vector2(280, 16)
	stamina_bar.max_value = 100.0
	stamina_bar.value = 100.0
	stamina_bar.show_percentage = false
	vitals.add_child(stamina_bar)

	# Top-right: weapon + ammo.
	var ammo_box := VBoxContainer.new()
	ammo_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	ammo_box.position = Vector2(-220, 28)
	add_child(ammo_box)
	weapon_label = Label.new()
	weapon_label.add_theme_font_size_override("font_size", 24)
	ammo_box.add_child(weapon_label)
	ammo_label = Label.new()
	ammo_label.text = "-- / --"
	ammo_label.add_theme_font_size_override("font_size", 46)
	ammo_label.add_theme_color_override("font_color", Color(0.91, 0.89, 0.82))
	ammo_box.add_child(ammo_label)

	# Centre-top: compass + scope readout.
	var centre_box := VBoxContainer.new()
	centre_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	centre_box.position = Vector2(-120, 20)
	add_child(centre_box)
	compass_bar = Label.new()
	compass_bar.text = "N  000°"
	compass_bar.add_theme_font_size_override("font_size", 28)
	centre_box.add_child(compass_bar)
	scope_label = Label.new()
	scope_label.text = ""
	scope_label.visible = false
	scope_label.add_theme_font_size_override("font_size", 22)
	scope_label.add_theme_color_override("font_color", Color(0.77, 0.33, 0.10))
	centre_box.add_child(scope_label)

	# Left rail: objectives.
	var objectives_panel := PanelContainer.new()
	objectives_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	objectives_panel.position = Vector2(32, 190)
	objectives_panel.custom_minimum_size = Vector2(340, 0)
	add_child(objectives_panel)
	var objectives_root := VBoxContainer.new()
	objectives_panel.add_child(objectives_root)
	objectives_title = Label.new()
	objectives_title.text = Localization.t("hud.objectives")
	objectives_title.add_theme_color_override("font_color", Color(0.77, 0.33, 0.10))
	objectives_root.add_child(objectives_title)
	objective_box = VBoxContainer.new()
	objective_box.name = "ObjectiveBox"
	objective_box.add_theme_constant_override("separation", 4)
	objectives_root.add_child(objective_box)

	# Bottom-centre: transient mission alert.
	alert_label = Label.new()
	alert_label.text = ""
	alert_label.modulate.a = 0.0
	alert_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	alert_label.position = Vector2(-260, -160)
	alert_label.add_theme_font_size_override("font_size", 28)
	alert_label.add_theme_color_override("font_color", Color(0.93, 0.72, 0.32))
	add_child(alert_label)


func bind(player_node: Node3D, weapons: WeaponManager) -> void:
	player = player_node
	weapon_manager = weapons
	if player != null:
		player.health_changed.connect(_on_health_changed)
		player.stamina_changed.connect(_on_stamina_changed)
	if weapon_manager != null:
		weapon_manager.weapon_changed.connect(_on_weapon_changed)
		var w: Weapon = weapon_manager.current_weapon()
		if w != null:
			w.ammo_changed.connect(_on_ammo_changed)
			_on_weapon_changed(w)
	MissionManager.objective_updated.connect(_on_objective_updated)
	MissionManager.objective_completed.connect(_on_objective_completed)


func _process(_delta: float) -> void:
	_update_compass()


func _on_health_changed(current: float, maximum: float) -> void:
	health_bar.max_value = maximum
	health_bar.value = current


func _on_stamina_changed(current: float, maximum: float) -> void:
	stamina_bar.max_value = maximum
	stamina_bar.value = current


func _on_weapon_changed(weapon: Weapon) -> void:
	if weapon == null:
		return
	weapon_label.text = WeaponData.localized_name(weapon.data_path)
	ammo_label.text = weapon.ammo_text()
	if not weapon.ammo_changed.is_connected(_on_ammo_changed):
		weapon.ammo_changed.connect(_on_ammo_changed)


func _on_ammo_changed(mag_ammo: int, reserve_ammo: int) -> void:
	ammo_label.text = "%d / %d" % [mag_ammo, reserve_ammo]


func _on_objective_updated(_objective: Objective) -> void:
	refresh_objectives()


func _on_objective_completed(objective: Objective) -> void:
	alert_label.text = "%s — %s" % [Localization.t("mission.objective_complete"), objective.text]
	alert_label.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_interval(2.2)
	tween.tween_property(alert_label, "modulate:a", 0.0, 0.8)
	refresh_objectives()


func refresh_objectives() -> void:
	if objective_box == null:
		return
	for child in objective_box.get_children():
		child.queue_free()
	for entry in MissionManager.objectives_view():
		var row := HBoxContainer.new()
		var check := Label.new()
		check.text = "■" if entry["done"] else "□"
		check.add_theme_color_override("font_color", Color(0.77, 0.33, 0.10) if entry["done"] else Color(0.85, 0.85, 0.8))
		var text := Label.new()
		text.text = "%s  (%d/%d)" % [entry["text"], entry["current"], entry["target"]]
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(check)
		row.add_child(text)
		objective_box.add_child(row)


func _update_compass() -> void:
	if player == null or compass_bar == null:
		return
	var yaw := rad_to_deg(player.rotation.y)
	var bearing := fposmod(-yaw, 360.0)
	var dirs := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
	var index := int(round(bearing / 45.0)) % 8
	compass_bar.text = "%s  %03d°" % [dirs[index], int(bearing)]


func set_scope_visible(visible_state: bool, zoom: int) -> void:
	scope_label.visible = visible_state
	scope_label.text = "%s %dx" % [Localization.t("hud.zoom"), zoom]
