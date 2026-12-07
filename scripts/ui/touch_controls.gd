extends Control
## TouchControls — landscape Android HUD input layer.
## Left: movement joystick. Right half: look drag. Buttons are large (>= 88 px)
## and laid out around the safe area so nothing overlaps the notch or the system bar.

signal action_pressed(action: String)
signal action_released(action: String)

const BUTTON_DEFS := [
	{"action": "fire", "label": "▲", "size": Vector2(132, 132), "anchor": "right_low"},
	{"action": "scope_toggle", "label": "◎", "size": Vector2(104, 104), "anchor": "right_mid"},
	{"action": "reload", "label": "⟳", "size": Vector2(96, 96), "anchor": "right_up"},
	{"action": "crouch", "label": "⌄", "size": Vector2(88, 88), "anchor": "left_up"},
	{"action": "prone", "label": "≡", "size": Vector2(88, 88), "anchor": "left_up2"},
	{"action": "sprint", "label": "»", "size": Vector2(88, 88), "anchor": "left_mid"},
	{"action": "weapon_next", "label": "⇄", "size": Vector2(88, 88), "anchor": "right_top"},
	{"action": "pause", "label": "II", "size": Vector2(72, 72), "anchor": "top_center"},
]

var joystick_base: Control
var joystick_knob: Control
var _joystick_touch_id: int = -1
var _look_touch_id: int = -1
var _joystick_vector: Vector2 = Vector2.ZERO
var _buttons: Array[Button] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_build_joystick()
	_build_buttons()
	_layout_controls()
	get_viewport().size_changed.connect(_layout_controls)


func _apply_safe_area() -> void:
	var margin := DisplayServer.get_display_safe_area()
	if margin.size.x > 0 and margin.size.y > 0:
		var scale := DisplayServer.screen_get_scale()
		var offset := Vector2(margin.position) / maxf(scale, 1.0)
		var inset := Control.new()
		inset.set_anchors_preset(Control.PRESET_FULL_RECT)
		inset.offset_left = offset.x
		inset.offset_top = offset.y
		add_child(inset)


func _build_joystick() -> void:
	joystick_base = _make_panel(Vector2(200, 200))
	joystick_base.position = Vector2(64, size.y - 300)
	joystick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(joystick_base)
	joystick_knob = _make_panel(Vector2(88, 88))
	joystick_knob.position = joystick_base.position + Vector2(56, 56)
	joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(joystick_knob)


func _build_buttons() -> void:
	for def in BUTTON_DEFS:
		var button := Button.new()
		button.text = String(def["label"])
		button.custom_minimum_size = def["size"]
		button.size = def["size"]
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 30)
		button.modulate = Color(1, 1, 1, 0.82)
		button.set_meta("layout_anchor", String(def["anchor"]))
		button.set_meta("base_size", def["size"])
		button.add_theme_stylebox_override("normal", _button_style(Color(0.07, 0.10, 0.08, 0.78), Color(0.55, 0.62, 0.43, 0.9)))
		button.add_theme_stylebox_override("pressed", _button_style(Color(0.30, 0.38, 0.20, 0.92), Color(0.90, 0.78, 0.35, 1.0)))
		button.add_theme_stylebox_override("hover", _button_style(Color(0.16, 0.22, 0.13, 0.88), Color(0.70, 0.78, 0.48, 1.0)))
		_buttons.append(button)

		var action := String(def["action"])
		button.button_down.connect(func(): _on_button(action, true))
		button.button_up.connect(func(): _on_button(action, false))
		add_child(button)


var _ui_scale: float = 1.0
var _joystick_radius: float = 88.0


func _layout_controls() -> void:
	var viewport_size := get_viewport_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	size = viewport_size
	_ui_scale = clampf(minf(size.x / 1504.0, size.y / 720.0), 0.62, 1.18)
	var margin := 22.0 * _ui_scale
	_joystick_radius = 88.0 * _ui_scale
	if joystick_base != null:
		var center := Vector2(size.x * 0.15, size.y - 150.0 * _ui_scale - margin)
		joystick_base.size = Vector2.ONE * (_joystick_radius * 2.0)
		joystick_base.position = center - Vector2.ONE * _joystick_radius
		if joystick_knob != null:
			var knob_radius := 38.0 * _ui_scale
			joystick_knob.size = Vector2.ONE * (knob_radius * 2.0)
			if _joystick_touch_id == -1:
				joystick_knob.position = center - Vector2.ONE * knob_radius
	for button in _buttons:
		var anchor := String(button.get_meta("layout_anchor", ""))
		var base_size: Vector2 = button.get_meta("base_size", Vector2(88, 88))
		button.size = base_size * _ui_scale
		button.custom_minimum_size = button.size
		button.add_theme_font_size_override("font_size", int(clampf(29.0 * _ui_scale, 20.0, 34.0)))
		var b := button.size
		match anchor:
			"right_low": button.position = Vector2(size.x - b.x - margin, size.y - b.y - margin)
			"right_mid": button.position = Vector2(size.x - b.x - margin, size.y - 2.0 * b.y - 2.0 * margin)
			"right_up": button.position = Vector2(size.x - b.x - margin, size.y - 3.0 * b.y - 3.0 * margin)
			"right_top": button.position = Vector2(size.x - b.x - margin, margin + 68.0 * _ui_scale)
			"left_up": button.position = Vector2(size.x * 0.29, size.y - b.y - margin)
			"left_up2": button.position = Vector2(size.x * 0.29 + b.x + 10.0 * _ui_scale, size.y - b.y - margin)
			"left_mid": button.position = Vector2(size.x * 0.29, size.y - 2.0 * b.y - 2.0 * margin)
			"top_center": button.position = Vector2(size.x * 0.5 - b.x * 0.5, margin)


func _touch_over_button(point: Vector2) -> bool:
	for button in _buttons:
		if button.get_global_rect().has_point(point):
			return true
	return false


func _on_button(action: String, pressed: bool) -> void:
	if action == "weapon_next":
		if pressed:
			action_pressed.emit(action)
		return
	if pressed:
		MobileInput.press(action, true)
		action_pressed.emit(action)
	else:
		MobileInput.press(action, false)
		action_released.emit(action)


func _button_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style


func _make_panel(panel_size: Vector2) -> Control:
	var panel := Panel.new()
	panel.size = panel_size
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.11, 0.08, 0.28)
	style.border_color = Color(0.62, 0.68, 0.46, 0.65)
	style.set_border_width_all(2)
	style.set_corner_radius_all(100)
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < size.x * 0.42 and event.position.y > size.y * 0.35 and _joystick_touch_id == -1 and not _touch_over_button(event.position):
				_joystick_touch_id = event.index
				joystick_base.position = event.position - Vector2.ONE * _joystick_radius
				joystick_knob.position = event.position - Vector2.ONE * (38.0 * _ui_scale)
			elif event.position.x > size.x * 0.5 and _look_touch_id == -1 and not _touch_over_button(event.position):
				_look_touch_id = event.index
		else:
			if event.index == _joystick_touch_id:
				_joystick_touch_id = -1
				_joystick_vector = Vector2.ZERO
				MobileInput.set_move(Vector2.ZERO)
			elif event.index == _look_touch_id:
				_look_touch_id = -1
	elif event is InputEventScreenDrag:
		if event.index == _joystick_touch_id:
			var delta: Vector2 = (event.position - (joystick_base.position + Vector2.ONE * _joystick_radius)).limit_length(_joystick_radius)
			_joystick_vector = delta / _joystick_radius
			var knob_radius := 38.0 * _ui_scale
			joystick_knob.position = joystick_base.position + Vector2.ONE * _joystick_radius + delta - Vector2.ONE * knob_radius
			MobileInput.set_move(_joystick_vector)
		elif event.index == _look_touch_id:
			MobileInput.add_look(event.relative * MobileInput.sensitivity)
