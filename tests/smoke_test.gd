extends SceneTree

# Loads the Terrain3D island scene, checks collision, then moves the player.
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

	await _step(300)
	if not player.is_on_floor():
		_fail("player did not land on Terrain3D collision")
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


func _step(frames: int) -> void:
	for i in frames:
		await physics_frame


func _fail(message: String) -> void:
	printerr("SMOKE TEST FAILED: " + message)
	quit(1)
