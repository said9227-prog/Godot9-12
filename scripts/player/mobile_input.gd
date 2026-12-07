extends Node

signal action_pressed(action: String)
signal action_released(action: String)
## MobileInput (autoload)
## Touch input state shared between the HUD widgets and the player/camera scripts.
## The HUD writes into this state; gameplay code reads it. Keyboard/mouse still work.

var active: bool = false
var move_vector: Vector2 = Vector2.ZERO
var look_delta: Vector2 = Vector2.ZERO
var fire_held: bool = false
var aim_held: bool = false
var crouch_held: bool = false
var prone_held: bool = false
var sprint_held: bool = false
var sensitivity: float = 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	active = DisplayServer.is_touchscreen_available()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		active = true


func set_move(vector: Vector2) -> void:
	move_vector = vector.limit_length(1.0)


func add_look(delta: Vector2) -> void:
	look_delta += delta


func consume_look() -> Vector2:
	var d := look_delta
	look_delta = Vector2.ZERO
	return d


func reset() -> void:
	move_vector = Vector2.ZERO
	look_delta = Vector2.ZERO
	fire_held = false
	aim_held = false
	crouch_held = false
	prone_held = false
	sprint_held = false


func press(action: String, pressed: bool) -> void:
	if pressed:
		action_pressed.emit(action)
	else:
		action_released.emit(action)
	match action:
		"fire": fire_held = pressed
		"aim": aim_held = pressed
		"crouch": crouch_held = pressed
		"prone": prone_held = pressed
		"sprint": sprint_held = pressed
		"scope_toggle":
			if pressed:
				Input.action_press("scope_toggle")
			else:
				Input.action_release("scope_toggle")
		"reload":
			if pressed:
				Input.action_press("reload")
			else:
				Input.action_release("reload")
