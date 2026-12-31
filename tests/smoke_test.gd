extends SceneTree

# Loads the Terrain3D island scene and independently checks terrain data,
# physics collision, and CharacterBody3D grounding before testing movement.
# The original starter demo is also loaded to guard the fallback path.


func _initialize() -> void:
	_run()


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var player: CharacterBody3D = main.get_node("Player")
	var terrain := main.get_node("Terrain") as Terrain3D

	if terrain == null:
		_fail("main scene does not contain a Terrain3D node")
		return
	if terrain.data_directory != "res://assets/terrain/island/data":
		_fail("Terrain3D data directory is not configured")
		return

	# Explicitly request target recentering before the physics simulation.
	await process_frame
	terrain.snap()
	await _step(300)

	if not player.is_on_floor():
		var diagnostics := _collision_diagnostics(player, terrain)
		if not terrain.data.has_regionp(player.global_position):
			_fail("player is outside imported Terrain3D regions; " + diagnostics)
		elif not is_finite(terrain.data.get_surface_height(player.global_position)):
			_fail("Terrain3D region exists but has no finite surface height at player; " + diagnostics)
		elif not diagnostics.contains("ray_hit=true"):
			_fail("Terrain3D height data exists but physics raycast found no collision; " + diagnostics)
		else:
			_fail("physics raycast hits terrain but CharacterBody3D did not ground; " + diagnostics)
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


func _collision_diagnostics(player: CharacterBody3D, terrain: Terrain3D) -> String:
	var position := player.global_position
	var has_region := terrain.data.has_regionp(position)
	var surface_height := terrain.data.get_surface_height(position)
	var ray_hit := false
	var ray_collider := "none"

	if is_finite(surface_height):
		var ray_origin := Vector3(position.x, maxf(position.y, surface_height) + 5.0, position.z)
		var ray_result: Dictionary = terrain.get_raycast_result(ray_origin, Vector3(0.0, -64.0, 0.0))
		ray_hit = not ray_result.is_empty()
		if ray_hit:
			ray_collider = str(ray_result.get("collider", "unknown"))

	return "player_position=%s velocity=%s has_region=%s surface_height=%s collision_mode=%s collision_target_position=%s ray_hit=%s ray_collider=%s" % [
		position,
		player.velocity,
		has_region,
		surface_height,
		terrain.collision_mode,
		terrain.get_collision_target_position(),
		ray_hit,
		ray_collider,
	]


func _step(frames: int) -> void:
	for i in frames:
		await physics_frame


func _fail(message: String) -> void:
	printerr("SMOKE TEST FAILED: " + message)
	quit(1)
