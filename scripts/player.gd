class_name Player
extends CharacterBody3D

## A walking and hovering jetpack flyer. The left stick is relative to this
## player's camera; letting go of everything in the air holds position.

signal crashed

const WALK_SPEED := 6.0
const FLY_SPEED := 11.0
const CLIMB_SPEED := 6.0
const ACCELERATION := 18.0
const HALF_HEIGHT := 1.0
const LANDING_HEIGHT := 1.2
const WATER_LEVEL := 0.0
const CEILING := 80.0
## A little beyond the edge of the terrain, in both x and z.
const AREA_MIN := -560.0
const AREA_MAX := 560.0
const CRASH_PAUSE := 1.0
const FALL_SPEED := 12.0

var index := 0
## Where the player starts, and where a crash sends them back to.
var spawn_point := Vector3.ZERO
var camera_yaw := 0.0
var frozen := false
var crash_timer := 0.0
## Movement changes a challenge can apply; 1 is normal flight.
var speed_scale := 1.0
var acceleration_scale := 1.0
var turn_scale := 1.0
## A challenge can keep the pack on the ground: no flying, and with nothing
## underfoot the player falls, except while dashing.
var low_hover := false

var dash_left := 0.0
var _dash_velocity := Vector3.ZERO
## Flat velocity from before the dash, which the dash returns to.
var _cruise := Vector3.ZERO

@onready var body: Node3D = $Body


func setup(player_index: int, spawn: Vector3, color: Color) -> void:
	index = player_index
	spawn_point = spawn
	position = spawn
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	($Body/Mesh as MeshInstance3D).material_override = material


func _physics_process(delta: float) -> void:
	if crash_timer > 0.0:
		crash_timer -= delta
		return
	if frozen:
		velocity = Vector3.ZERO
		return

	var stick := Vector2.ZERO
	var rise := 0.0
	var sink := 0.0
	if InputMap.has_action(PlayerInput.action(index, "rise")):
		stick = Input.get_vector(
			PlayerInput.action(index, "left"), PlayerInput.action(index, "right"),
			PlayerInput.action(index, "forward"), PlayerInput.action(index, "back"))
		rise = Input.get_action_strength(PlayerInput.action(index, "rise"))
		sink = Input.get_action_strength(PlayerInput.action(index, "sink"))

	var grounded := is_on_floor()
	var direction := Vector3(stick.x, 0.0, stick.y).rotated(Vector3.UP, camera_yaw)
	var speed := (WALK_SPEED if grounded or low_hover else FLY_SPEED) * speed_scale
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	if dash_left > 0.0:
		dash_left -= delta
		horizontal = _cruise + _dash_velocity if dash_left > 0.0 else _cruise
	else:
		horizontal = _steer(horizontal, direction * speed, delta)

	var climb := (rise - sink) * CLIMB_SPEED
	if low_hover:
		if dash_left > 0.0:
			velocity.y = 0.0
		elif grounded:
			velocity.y = -1.0
		else:
			velocity.y = move_toward(velocity.y, -FALL_SPEED, ACCELERATION * delta)
	elif grounded and climb <= 0.0:
		# A small push down keeps the feet on slopes.
		velocity.y = -1.0
	elif climb == 0.0 and _dry_ground_below():
		# Close to dry ground the pack sets you down instead of hovering.
		velocity.y = -3.0
	else:
		velocity.y = move_toward(velocity.y, climb, ACCELERATION * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	move_and_slide()

	position.x = clampf(position.x, AREA_MIN, AREA_MAX)
	position.z = clampf(position.z, AREA_MIN, AREA_MAX)
	position.y = minf(position.y, CEILING)

	# Lean into the direction of travel.
	if horizontal.length() > 0.5:
		body.rotation.y = atan2(-horizontal.x, -horizontal.z)
	body.rotation.x = 0.0 if is_on_floor() else -0.5 * horizontal.length() / FLY_SPEED

	if position.y - HALF_HEIGHT < WATER_LEVEL - 0.05:
		crash()


## Speeding up uses acceleration_scale; turning and braking use turn_scale.
func _steer(from: Vector3, to: Vector3, delta: float) -> Vector3:
	var step := ACCELERATION * delta
	if (acceleration_scale == 1.0 and turn_scale == 1.0) or from.length() < 0.1:
		return from.move_toward(to, step * acceleration_scale)
	var ahead := from.normalized()
	var change := to - from
	var along := ahead * change.dot(ahead)
	var across := change - along
	var along_scale := acceleration_scale if change.dot(ahead) > 0.0 else turn_scale
	return from + along.limit_length(step * along_scale) + across.limit_length(step * turn_scale)


## The flat direction the player's body points.
func facing() -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, body.rotation.y)


## A sudden burst in a flat direction; steering resumes when it ends.
func dash(direction: Vector3, dash_speed: float, duration: float) -> void:
	_cruise = Vector3(velocity.x, 0.0, velocity.z)
	_dash_velocity = direction * dash_speed
	dash_left = duration
	velocity.x = _cruise.x + _dash_velocity.x
	velocity.z = _cruise.z + _dash_velocity.z


## Knocks the player sideways and takes some of their speed.
func shove(impulse: Vector3, keep: float) -> void:
	dash_left = 0.0
	velocity.x = velocity.x * keep + impulse.x
	velocity.z = velocity.z * keep + impulse.z


func _dry_ground_below() -> bool:
	var hit := KinematicCollision3D.new()
	if not test_move(global_transform, Vector3.DOWN * LANDING_HEIGHT, hit):
		return false
	return hit.get_position().y > WATER_LEVEL


func crash() -> void:
	position = spawn_point
	velocity = Vector3.ZERO
	dash_left = 0.0
	crash_timer = CRASH_PAUSE
	reset_physics_interpolation()
	crashed.emit()
