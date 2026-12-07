extends Control
## ResultsScreen — mission status, score, accuracy, time, rating and rewards.

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var success := Game.state == Game.State.RESULTS
	var background := ColorRect.new()
	background.color = Color(0.10, 0.12, 0.09) if success else Color(0.14, 0.09, 0.08)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.add_theme_constant_override("separation", 14)
	add_child(box)

	var heading := Label.new()
	heading.text = Localization.t("results.victory") if success else Localization.t("results.defeat")
	heading.add_theme_font_size_override("font_size", 76)
	heading.add_theme_color_override("font_color", Color(0.77, 0.33, 0.10) if success else Color(0.8, 0.3, 0.25))
	box.add_child(heading)

	var rating := _rating()
	for row in [
		[Localization.t("mission.score"), str(Game.score)],
		[Localization.t("mission.accuracy"), "%d%%" % int(Game.accuracy() * 100.0)],
		[Localization.t("mission.time"), "%.1fs" % Game.mission_time()],
		[Localization.t("mission.reward"), str(int(MissionManager.active_mission.reward_credits) if success else 0)],
		[Localization.t("mission.rating"), rating],
	]:
		var line := HBoxContainer.new()
		line.custom_minimum_size = Vector2(520, 44)
		var label := Label.new()
		label.text = String(row[0])
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.add_theme_font_size_override("font_size", 26)
		var value := Label.new()
		value.text = String(row[1])
		value.add_theme_font_size_override("font_size", 26)
		value.add_theme_color_override("font_color", Color(0.91, 0.89, 0.82))
		line.add_child(label)
		line.add_child(value)
		box.add_child(line)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	box.add_child(buttons)
	_add_button(buttons, Localization.t("menu.missions"), func(): get_tree().change_scene_to_file("res://scenes/mission_select.tscn"))
	_add_button(buttons, Localization.t("menu.play"), func(): Game.start_mission(Game.current_mission_id))
	_add_button(buttons, Localization.t("menu.quit"), func(): Game.return_to_menu())


func _add_button(parent: Control, text: String, handler: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(220, 68)
	button.add_theme_font_size_override("font_size", 26)
	button.pressed.connect(handler)
	parent.add_child(button)


func _rating() -> String:
	var accuracy := Game.accuracy()
	if accuracy >= 0.85:
		return "S"
	if accuracy >= 0.7:
		return "A"
	if accuracy >= 0.5:
		return "B"
	if accuracy >= 0.3:
		return "C"
	return "D"
