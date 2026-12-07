extends Control
## WeaponSelect — inventory screen driven entirely by data/weapons.json.

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = Color(0.12, 0.14, 0.10)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 60
	scroll.offset_right = -60
	scroll.offset_top = 40
	scroll.offset_bottom = -120
	add_child(scroll)

	var grid := VBoxContainer.new()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("separation", 12)
	scroll.add_child(grid)

	var title := Label.new()
	title.text = Localization.t("menu.weapons")
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_color_override("font_color", Color(0.91, 0.89, 0.82))
	grid.add_child(title)

	var weapons := WeaponData.load_all()
	for id in weapons:
		grid.add_child(_weapon_row(id, weapons[id]))

	var back := Button.new()
	back.text = Localization.t("mission.back")
	back.custom_minimum_size = Vector2(240, 72)
	back.position = Vector2(60, size.y - 100)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	add_child(back)


func _weapon_row(id: String, data: WeaponData) -> Control:
	var unlocked := id in Game.unlocked_weapons
	var panel := PanelContainer.new()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	panel.add_child(row)

	var name_label := Label.new()
	name_label.text = WeaponData.localized_name(id)
	name_label.custom_minimum_size = Vector2(260, 0)
	name_label.add_theme_font_size_override("font_size", 30)
	row.add_child(name_label)

	var stats := Label.new()
	stats.text = "%s  ·  %s %d  ·  %s %d  ·  %s %d%%" % [
		data.weapon_class,
		"DMG", int(data.damage),
		"RPM", int(data.fire_rate * 60.0),
		"ACC", int((1.0 - data.spread_aim) * 100.0),
	]
	stats.add_theme_font_size_override("font_size", 20)
	stats.add_theme_color_override("font_color", Color(0.72, 0.73, 0.66))
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(stats)

	var action := Button.new()
	action.custom_minimum_size = Vector2(220, 62)
	action.text = Localization.t("menu.play") if unlocked else "%s (%d)" % ["LOCKED", data.unlock_cost]
	action.disabled = not unlocked
	action.pressed.connect(func():
		Game.selected_weapon = id
		SaveManager.set_value("progress", "selected_weapon", id)
		SaveManager.save_game())
	row.add_child(action)
	return panel
