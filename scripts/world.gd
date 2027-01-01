class_name World
extends Node3D

## The island: terrain, sea, sun and sky. Challenges and players are added to it.

const CENTER := Vector3(40, 0, 40)

@onready var terrain: Terrain3D = $Terrain
@onready var focus: Node3D = $Focus

var players: Array[Player] = []


func _ready() -> void:
	# The island is small, so build all of its collision: players can be anywhere.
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


func spawn_point(index: int) -> Vector3:
	var point := CENTER + Vector3((index % 2) * 3.0 - 1.5, 0.0, (index / 2) * 3.0 - 1.5)
	point.y = maxf(height_at(point), 0.0) + Player.HALF_HEIGHT + 0.3
	return point
