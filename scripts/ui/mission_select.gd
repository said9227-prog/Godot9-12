extends Control
## MissionSelect — lists the playable missions from data/missions.json.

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

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 16)
	scroll.add_child(list)

	var title := Label.new()
	title.text = Localization.t("menu.missions")
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_color_override("font_color", Color(0.91, 0.89, 0.82))
	list.add_child(title)

	for raw in Game.MissionLibrary.all_missions():
		list.add_child(_mission_card(raw))

	var back := Button.new()
	back.text = Localization.t("mission.back")
	back.custom_minimum_size = Vector2(240, 72)
	back.position = Vector2(60, size.y - 100)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	add_child(back)


func _mission_card(raw: Dictionary) -> Control:
	var mission := Mission.from_dict(String(raw.get("id", "")), raw)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(0, 190)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)

	var header := HBoxContainer.new()
	var name_label := Label.new()
	name_label.text = mission.title
	name_label.add_theme_font_size_override("font_size", 34)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(name_label)
	var diff := Label.new()
	diff.text = "★".repeat(mission.difficulty)
	diff.add_theme_color_override("font_color", Color(0.77, 0.33, 0.10))
	diff.add_theme_font_size_override("font_size", 26)
	header.add_child(diff)
	box.add_child(header)

	var briefing := Label.new()
	briefing.text = mission.briefing
	briefing.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	briefing.custom_minimum_size = Vector2(0, 60)
	box.add_child(briefing)

	var objectives := Label.new()
	var lines: PackedStringArray = []
	for o in mission.objectives:
		lines.append("• %s" % o.text)
	objectives.text = "\n".join(lines)
	objectives.add_theme_font_size_override("font_size", 18)
	box.add_child(objectives)

	var launch := Button.new()
	launch.text = Localization.t("mission.start")
	launch.custom_minimum_size = Vector2(260, 64)
	launch.pressed.connect(func(): Game.start_mission(mission.id))
	box.add_child(launch)
	return panel
