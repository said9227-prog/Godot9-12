extends Control
## MainMenu — the front end. Builds its own layout in code so it stays consistent
## with the RTL Arabic-first localization and the military HUD styling.

@onready var title_label: Label = %TitleLabel

var menu_box: VBoxContainer


func _ready() -> void:
	_build_ui()
	AudioManager.play("ui_click", -10.0)


func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = Color(0.12, 0.14, 0.10)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 80)
	margin.add_theme_constant_override("margin_right", 80)
	margin.add_theme_constant_override("margin_top", 60)
	margin.add_theme_constant_override("margin_bottom", 60)
	add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 18)
	margin.add_child(layout)

	var title := Label.new()
	title.name = "TitleLabel"
	title.text = Localization.t("app.title")
	title.add_theme_font_size_override("font_size", 84)
	title.add_theme_color_override("font_color", Color(0.91, 0.89, 0.82))
	layout.add_child(title)

	var subtitle := Label.new()
	subtitle.text = Localization.t("app.subtitle")
	subtitle.add_theme_font_size_override("font_size", 24)
	subtitle.add_theme_color_override("font_color", Color(0.77, 0.33, 0.10))
	layout.add_child(subtitle)

	layout.add_child(HSeparator.new())
	menu_box = VBoxContainer.new()
	menu_box.add_theme_constant_override("separation", 12)
	layout.add_child(menu_box)

	_add_button("menu.play", _on_play_pressed)
	_add_button("menu.missions", _on_missions_pressed)
	_add_button("menu.weapons", _on_weapons_pressed)
	_add_button("menu.settings", _on_settings_pressed)
	_add_button("menu.about", _on_about_pressed)

	var footer := Label.new()
	footer.text = "v1.0.0 · Godot 4 · GDScript · Offline"
	footer.add_theme_font_size_override("font_size", 16)
	footer.add_theme_color_override("font_color", Color(0.55, 0.56, 0.5))
	layout.add_child(footer)


func _add_button(key: String, handler: Callable) -> void:
	var button := Button.new()
	button.text = Localization.t(key)
	button.custom_minimum_size = Vector2(380, 76)
	button.add_theme_font_size_override("font_size", 30)
	button.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	button.pressed.connect(func():
		AudioManager.play("ui_click", -8.0)
		handler.call())
	menu_box.add_child(button)


func _on_play_pressed() -> void:
	Game.start_mission("recon_ridge")


func _on_missions_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/mission_select.tscn")


func _on_weapons_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/weapon_select.tscn")


func _on_settings_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/settings_menu.tscn")


func _on_about_pressed() -> void:
	var dialog := AcceptDialog.new()
	dialog.title = Localization.t("menu.about")
	dialog.dialog_text = Localization.t("about.text")
	add_child(dialog)
	dialog.popup_centered()
