extends Control
## SettingsMenu — graphics preset, sensitivity, language, audio.

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = Color(0.12, 0.14, 0.10)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.add_theme_constant_override("separation", 16)
	add_child(box)

	var title := Label.new()
	title.text = Localization.t("menu.settings")
	title.add_theme_font_size_override("font_size", 56)
	box.add_child(title)

	_add_option_row(box, Localization.t("settings.graphics"), ["graphics.low", "graphics.medium", "graphics.high"],
		["low", "medium", "high"], SettingsManager.graphics_preset, func(value: String): SettingsManager.set_preset(value))
	_add_option_row(box, Localization.t("settings.language"), ["العربية", "English"], ["ar", "en"],
		Localization.language, func(value: String): Localization.set_language(value))
	_add_slider_row(box, Localization.t("settings.sensitivity"), 0.2, 3.0, SettingsManager.sensitivity,
		func(value: float): SettingsManager.sensitivity = value)
	_add_slider_row(box, Localization.t("settings.scope_sensitivity"), 0.1, 2.0, SettingsManager.scope_sensitivity,
		func(value: float): SettingsManager.scope_sensitivity = value)
	_add_slider_row(box, Localization.t("settings.volume"), 0.0, 1.0, SaveManager.get_value("settings", "master_volume", 0.9),
		func(value: float):
			AudioManager.set_master_volume(value)
			SaveManager.set_value("settings", "master_volume", value))

	var save := Button.new()
	save.text = Localization.t("settings.save")
	save.custom_minimum_size = Vector2(320, 68)
	save.pressed.connect(func():
		SettingsManager.save_settings()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	box.add_child(save)


func _add_option_row(parent: Control, label_text: String, labels: Array, values: Array, current: String, handler: Callable) -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(560, 56)
	var label := Label.new()
	label.text = label_text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", 24)
	row.add_child(label)
	var option := OptionButton.new()
	for i in labels.size():
		option.add_item(String(labels[i]), i)
	for i in values.size():
		if String(values[i]) == current:
			option.select(i)
	option.item_selected.connect(func(index: int): handler.call(String(values[index])))
	row.add_child(option)
	parent.add_child(row)


func _add_slider_row(parent: Control, label_text: String, min_value: float, max_value: float, current: float, handler: Callable) -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(560, 56)
	var label := Label.new()
	label.text = label_text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", 24)
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = min_value
	slider.max_value = max_value
	slider.step = 0.05
	slider.value = float(current)
	slider.custom_minimum_size = Vector2(280, 40)
	slider.value_changed.connect(func(value: float): handler.call(value))
	row.add_child(slider)
	parent.add_child(row)
