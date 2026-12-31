extends Node3D

func _ready() -> void:
	var player: CharacterBody3D = $Player
	var terrain: Terrain3D = $Terrain

	# Terrain3D v1.1 exposes Node3D targets. Keep collision centered on the
	# player; the camera rig orbits the player for terrain inspection.
	terrain.clipmap_target = player
	terrain.collision_target = player
	terrain.snap()
