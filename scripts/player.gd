extends CharacterBody3D

const SPEED := 5.0
const JUMP_VELOCITY := 4.5
const DEADZONE := 0.2


func _ready() -> void:
	_add_action(&"move_left", KEY_A, _axis(JOY_AXIS_LEFT_X, -1.0))
	_add_action(&"move_right", KEY_D, _axis(JOY_AXIS_LEFT_X, 1.0))
	_add_action(&"move_forward", KEY_W, _axis(JOY_AXIS_LEFT_Y, -1.0))
	_add_action(&"move_back", KEY_S, _axis(JOY_AXIS_LEFT_Y, 1.0))
	_add_action(&"jump", KEY_SPACE, _button(JOY_BUTTON_A))
	_add_action(&"quit", KEY_ESCAPE, _button(JOY_BUTTON_START))


func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed(&"quit"):
		get_tree().quit()

	if not is_on_floor():
		velocity += get_gravity() * delta
	elif Input.is_action_just_pressed(&"jump"):
		velocity.y = JUMP_VELOCITY

	var input := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	velocity.x = input.x * SPEED
	velocity.z = input.y * SPEED
	move_and_slide()


func _add_action(action: StringName, key: Key, pad: InputEvent) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, DEADZONE)
	var key_event := InputEventKey.new()
	key_event.physical_keycode = key
	InputMap.action_add_event(action, key_event)
	InputMap.action_add_event(action, pad)


func _axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.device = -1
	event.axis = axis
	event.axis_value = value
	return event


func _button(button: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.device = -1
	event.button_index = button
	return event
