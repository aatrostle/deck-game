extends Node3D

func _ready() -> void:
	var player: CharacterBody3D = $Player
	var terrain: Terrain3D = $Terrain

	# Terrain3D v1.1 exposes Node3D targets. Assign live node references
	# explicitly; serialized NodePath values do not reliably bind these
	# GDExtension object properties when the scene is instantiated headlessly.
	terrain.clipmap_target = player
	terrain.collision_target = player
	terrain.snap()
