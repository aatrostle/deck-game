extends SceneTree

# Terrain textures need mipmaps, or distant ground shimmers.


func _initialize() -> void:
	var texture: Texture2D = load("res://assets/terrain/textures/grass.svg")
	if texture == null or not texture.get_image().has_mipmaps():
		printerr("ASSETS TEST FAILED: grass texture has no mipmaps")
		quit(1)
		return
	print("ASSETS TEST PASSED")
	quit(0)
