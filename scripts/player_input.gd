class_name PlayerInput
extends RefCounted

## Per-player InputMap actions bound to one controller, so that one player's
## sticks never move another player.

const DEADZONE := 0.2
const AXES := {
	"left": [JOY_AXIS_LEFT_X, -1.0],
	"right": [JOY_AXIS_LEFT_X, 1.0],
	"forward": [JOY_AXIS_LEFT_Y, -1.0],
	"back": [JOY_AXIS_LEFT_Y, 1.0],
	"cam_left": [JOY_AXIS_RIGHT_X, -1.0],
	"cam_right": [JOY_AXIS_RIGHT_X, 1.0],
	"cam_up": [JOY_AXIS_RIGHT_Y, -1.0],
	"cam_down": [JOY_AXIS_RIGHT_Y, 1.0],
	"rise": [JOY_AXIS_TRIGGER_RIGHT, 1.0],
	"sink": [JOY_AXIS_TRIGGER_LEFT, 1.0],
}
const BUTTONS := {
	"rise": [JOY_BUTTON_A],
	"sink": [JOY_BUTTON_B],
	"zoom": [JOY_BUTTON_Y],
	"boost": [JOY_BUTTON_RIGHT_SHOULDER],
	"bash": [JOY_BUTTON_X, JOY_BUTTON_LEFT_SHOULDER],
}


static func action(player: int, name: String) -> StringName:
	return StringName("p%d_%s" % [player + 1, name])


static func bind(player: int, device: int) -> void:
	unbind(player)
	for name: String in AXES:
		var event := InputEventJoypadMotion.new()
		event.device = device
		event.axis = AXES[name][0]
		event.axis_value = AXES[name][1]
		_add(action(player, name), event)
	for name: String in BUTTONS:
		for button: JoyButton in BUTTONS[name]:
			var event := InputEventJoypadButton.new()
			event.device = device
			event.button_index = button
			_add(action(player, name), event)


static func unbind(player: int) -> void:
	for name: String in AXES.keys() + BUTTONS.keys():
		var id := action(player, name)
		if InputMap.has_action(id):
			Input.action_release(id)
			InputMap.erase_action(id)


## The controller's serial number where the system provides one, otherwise its
## model id. Steam controller handles are not read yet.
static func identity(device: int) -> String:
	if device not in Input.get_connected_joypads():
		return "device-%d" % device
	var serial := str(Input.get_joy_info(device).get("serial_number", ""))
	return serial if not serial.is_empty() else Input.get_joy_guid(device)


static func _add(id: StringName, event: InputEvent) -> void:
	if not InputMap.has_action(id):
		InputMap.add_action(id, DEADZONE)
	InputMap.action_add_event(id, event)
