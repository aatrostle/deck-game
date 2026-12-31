extends SceneTree

# Loads the Terrain3D island scene and independently checks terrain data,
# generated physics collision, CharacterBody3D grounding, movement, and the
# orbit camera setup. The original starter demo remains a guarded fallback.


func _initialize() -> void:
	_run()


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var player: CharacterBody3D = main.get_node("Player")
	var terrain := main.get_node("Terrain") as Terrain3D
	var camera_rig := main.get_node_or_null("CameraRig") as Node3D

	if terrain == null:
		_fail("main scene does not contain a Terrain3D node")
		return
	if camera_rig == null or camera_rig.get_node_or_null("Camera") == null:
		_fail("main scene does not contain the orbit camera")
		return
	if terrain.assets == null or terrain.assets.get_texture_count() < 1:
		_fail("Terrain3D has no configured texture assets")
		return
	if not terrain.ocean_enabled or terrain.ocean_material == null:
		_fail("ocean must be enabled with its material assigned")
		return
	if not terrain.ocean_material is ShaderMaterial:
		_fail("Terrain3D ocean must use the clipmap-compatible ShaderMaterial")
		return
	if (terrain.ocean_material as ShaderMaterial).shader == null:
		_fail("Terrain3D ocean ShaderMaterial has no shader")
		return
	if terrain.data_directory != "res://assets/terrain/island/data":
		_fail("Terrain3D data directory is not configured")
		return

	await process_frame
	if terrain.material.world_background != Terrain3DMaterial.NONE:
		_fail("Terrain3D world background must be off, or flat ground covers the ocean")
		return
	if terrain.data.get_region_locations().size() != 1:
		_fail("island must import as exactly one terrain region")
		return
	if terrain.get_collision_target() != player:
		_fail("Terrain3D collision_target is not bound to Player")
		return
	if terrain.get_clipmap_target() != player:
		_fail("Terrain3D clipmap_target is not bound to Player")
		return

	terrain.snap()
	await _step(300)

	var position := player.global_position
	var has_region := terrain.data.has_regionp(position)
	var surface_height := terrain.data.get_surface_height(position)
	var ray_result: Dictionary = {}
	if is_finite(surface_height):
		var ray_origin := Vector3(position.x, surface_height + 5.0, position.z)
		ray_result = terrain.get_raycast_result(ray_origin, Vector3(0.0, -64.0, 0.0))

	if not has_region:
		_fail("player is outside imported Terrain3D regions; " + _diagnostics(player, terrain, surface_height, ray_result))
		return
	if not is_finite(surface_height):
		_fail("Terrain3D region exists but has no finite surface height; " + _diagnostics(player, terrain, surface_height, ray_result))
		return
	if ray_result.is_empty():
		_fail("Terrain3D surface exists but generated physics collision is missing; " + _diagnostics(player, terrain, surface_height, ray_result))
		return
	if not player.is_on_floor():
		_fail("Terrain3D raycast hits but CharacterBody3D did not ground; " + _diagnostics(player, terrain, surface_height, ray_result))
		return

	var start_z := player.position.z
	Input.action_press(&"move_forward")
	await _step(30)
	Input.action_release(&"move_forward")
	if player.position.z >= start_z - 1.0:
		_fail("player did not move forward on the Terrain3D island")
		return

	main.queue_free()
	await process_frame
	var demo: Node = load("res://scenes/demo.tscn").instantiate()
	root.add_child(demo)
	if demo.get_node_or_null("Player") == null:
		_fail("original demo fallback is missing its player")
		return

	print("SMOKE TEST PASSED")
	quit(0)


func _diagnostics(player: CharacterBody3D, terrain: Terrain3D, surface_height: float, ray_result: Dictionary) -> String:
	return "player_position=%s velocity=%s surface_height=%s collision_mode=%s collision_target=%s collision_target_position=%s clipmap_target=%s ray_hit=%s ray_collider=%s" % [
		player.global_position,
		player.velocity,
		surface_height,
		terrain.collision_mode,
		terrain.get_collision_target(),
		terrain.get_collision_target_position(),
		terrain.get_clipmap_target(),
		not ray_result.is_empty(),
		str(ray_result.get("collider", "none")),
	]


func _step(frames: int) -> void:
	for i in frames:
		await physics_frame


func _fail(message: String) -> void:
	printerr("SMOKE TEST FAILED: " + message)
	quit(1)
