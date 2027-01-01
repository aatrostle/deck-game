extends Node

## Keeps the mouse pointer inside the game, and provides a way out that works
## from any screen: hold View and Menu on a controller, or press Ctrl+Q.

const HOLD_SECONDS := 2.0

var quit_action := func() -> void: get_tree().quit()
var held_for := 0.0
## Devices to watch besides the connected ones, so tests can simulate a pad.
var extra_devices: Array[int] = []

var _label := Label.new()


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 24)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 32)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 8)
	_label.text = "Keep holding to quit"
	_label.visible = false
	layer.add_child(_label)
	_capture()


func _notification(what: int) -> void:
	# The system can release the pointer when another window takes over.
	if what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_capture()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_Q and event.ctrl_pressed:
		quit_action.call()
	elif event is InputEventMouseButton and event.pressed:
		_capture()


func _process(delta: float) -> void:
	var holding := false
	for device in Input.get_connected_joypads() + extra_devices:
		if Input.is_joy_button_pressed(device, JOY_BUTTON_BACK) and Input.is_joy_button_pressed(device, JOY_BUTTON_START):
			holding = true
	var before := held_for
	held_for = held_for + delta if holding else 0.0
	_label.visible = holding
	if before < HOLD_SECONDS and held_for >= HOLD_SECONDS:
		quit_action.call()


func _capture() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
