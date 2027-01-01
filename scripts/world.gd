class_name World
extends Node3D

## The island: terrain, sea, sun and sky. Challenges and players are added to it.

@onready var terrain: Terrain3D = $Terrain
@onready var focus: Node3D = $Focus

var players: Array[Player] = []

var _default_environment: Environment


func _ready() -> void:
	var environment := get_node_or_null("Environment") as WorldEnvironment
	if environment != null:
		_default_environment = environment.environment
	# Build all collision: players spread over the island, and dynamic collision
	# follows only one point.
	terrain.collision_mode = Terrain3DCollision.FULL_GAME
	terrain.clipmap_target = focus
	terrain.collision_target = focus
	terrain.snap()


func _process(_delta: float) -> void:
	if players.is_empty():
		return
	# Terrain detail follows the middle of the group.
	var middle := Vector3.ZERO
	for player in players:
		middle += player.position
	focus.position = middle / players.size()


func height_at(point: Vector3) -> float:
	var height := terrain.data.get_surface_height(point)
	return height if is_finite(height) else -10.0


## The height to stand or measure from: the terrain, or the sea where it is lower.
func ground_at(point: Vector3) -> float:
	return maxf(height_at(point), Player.WATER_LEVEL)


## Shows a challenge's environment, or the authored one again when given null.
func set_challenge_environment(override: Environment) -> void:
	var environment := get_node_or_null("Environment") as WorldEnvironment
	if environment == null:
		if override != null:
			push_error("This world has no WorldEnvironment for a challenge to override.")
		return
	environment.environment = override if override != null else _default_environment
