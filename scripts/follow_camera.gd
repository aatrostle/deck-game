class_name FollowCamera
extends Camera3D

## One player's third-person camera: right stick orbits, Y cycles three zooms.

const ZOOMS: Array[float] = [7.0, 12.0, 22.0]
const ORBIT_SPEED := 2.4
const MIN_PITCH := 0.05
const MAX_PITCH := 1.3

var player: Player
var world: World
var yaw := 0.0
var pitch := 0.38
var zoom := 1


func _process(delta: float) -> void:
	var id := player.index
	if InputMap.has_action(PlayerInput.action(id, "zoom")):
		var orbit := Input.get_vector(
			PlayerInput.action(id, "cam_left"), PlayerInput.action(id, "cam_right"),
			PlayerInput.action(id, "cam_up"), PlayerInput.action(id, "cam_down"))
		yaw -= orbit.x * ORBIT_SPEED * delta
		pitch = clampf(pitch - orbit.y * ORBIT_SPEED * delta, MIN_PITCH, MAX_PITCH)
		if Input.is_action_just_pressed(PlayerInput.action(id, "zoom")):
			zoom = (zoom + 1) % ZOOMS.size()
	update()


func update() -> void:
	player.camera_yaw = yaw
	var target := player.global_position + Vector3.UP * 1.2
	var offset := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * ZOOMS[zoom]
	var eye := target + offset
	eye.y = maxf(eye.y, world.height_at(eye) + 0.8)
	look_at_from_position(eye, target)
