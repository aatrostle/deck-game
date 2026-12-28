extends SceneTree

# Loads the main scene, checks the player lands, then moves forward.


func _initialize() -> void:
	_run()


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var player: CharacterBody3D = main.get_node("Player")

	await _step(90)
	if not player.is_on_floor():
		_fail("player did not land on the floor")
		return

	var start_z := player.position.z
	Input.action_press(&"move_forward")
	await _step(30)
	Input.action_release(&"move_forward")
	if player.position.z >= start_z - 1.0:
		_fail("player did not move forward")
		return

	print("SMOKE TEST PASSED")
	quit(0)


func _step(frames: int) -> void:
	for i in frames:
		await physics_frame


func _fail(message: String) -> void:
	printerr("SMOKE TEST FAILED: " + message)
	quit(1)
