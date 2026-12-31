extends Node3D

## Orbit camera for the terrain inspection prototype.
## Left stick remains dedicated to player movement; right stick orbits.
## L2/R2 zoom out/in on a gamepad.

@export var min_distance := 24.0
@export var max_distance := 110.0
@export var orbit_speed := 2.2
@export var zoom_speed := 34.0
@export var min_pitch := deg_to_rad(12.0)
@export var max_pitch := deg_to_rad(78.0)

var distance := 70.0
var yaw := 0.0
var pitch := deg_to_rad(34.0)

@onready var target: Node3D = get_parent().get_node("Player")
@onready var camera: Camera3D = $Camera

const DEADZONE := 0.18


func _ready() -> void:
	_add_axis_action(&"camera_left", JOY_AXIS_RIGHT_X, -1.0)
	_add_axis_action(&"camera_right", JOY_AXIS_RIGHT_X, 1.0)
	_add_axis_action(&"camera_up", JOY_AXIS_RIGHT_Y, -1.0)
	_add_axis_action(&"camera_down", JOY_AXIS_RIGHT_Y, 1.0)
	_add_axis_action(&"camera_zoom_out", JOY_AXIS_TRIGGER_LEFT, 1.0)
	_add_axis_action(&"camera_zoom_in", JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_update_camera()


func _process(delta: float) -> void:
	var orbit := Input.get_vector(&"camera_left", &"camera_right", &"camera_up", &"camera_down")
	yaw -= orbit.x * orbit_speed * delta
	pitch = clampf(pitch - orbit.y * orbit_speed * delta, min_pitch, max_pitch)

	var zoom := Input.get_action_strength(&"camera_zoom_in") - Input.get_action_strength(&"camera_zoom_out")
	distance = clampf(distance - zoom * zoom_speed * delta, min_distance, max_distance)
	_update_camera()


func _update_camera() -> void:
	global_position = target.global_position
	var horizontal := cos(pitch) * distance
	camera.position = Vector3(sin(yaw) * horizontal, sin(pitch) * distance, cos(yaw) * horizontal)
	camera.look_at(global_position)


func _add_axis_action(action: StringName, axis: JoyAxis, value: float) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, DEADZONE)
	var event := InputEventJoypadMotion.new()
	event.device = -1
	event.axis = axis
	event.axis_value = value
	InputMap.action_add_event(action, event)
