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
const CEILING := 40.0
const AREA_MIN := -25.0
const AREA_MAX := 105.0
const CRASH_PAUSE := 1.0

var index := 0
var spawn_point := Vector3.ZERO
var camera_yaw := 0.0
var frozen := false
var crash_timer := 0.0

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
	var speed := WALK_SPEED if grounded else FLY_SPEED
	var horizontal := Vector3(velocity.x, 0.0, velocity.z).move_toward(direction * speed, ACCELERATION * delta)

	var climb := (rise - sink) * CLIMB_SPEED
	if grounded and climb <= 0.0:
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


func _dry_ground_below() -> bool:
	var hit := KinematicCollision3D.new()
	if not test_move(global_transform, Vector3.DOWN * LANDING_HEIGHT, hit):
		return false
	return hit.get_position().y > WATER_LEVEL


func crash() -> void:
	position = spawn_point
	velocity = Vector3.ZERO
	crash_timer = CRASH_PAUSE
	reset_physics_interpolation()
	crashed.emit()
