extends SceneTree

# Plays the whole loop with simulated controllers: menu, lobby, ring course,
# scores, back to lobby, then free flight, plus the island and water checks.

var game: Node
var failed := false


func _initialize() -> void:
	_run()


func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame

	# Read before any terrain uses it: headless Terrain3D empties the list after a frame.
	var assets: Terrain3DAssets = load("res://assets/terrain/terrain_assets.tres")
	_expect(assets.get_texture_count() >= 1, "terrain needs its texture")

	_check_session_rules()
	_check_layouts()

	_expect(game.state == game.State.MENU, "game must open on the main menu")
	await _press(0, JOY_BUTTON_A)
	_expect(game.state == game.State.LOBBY, "Play must open the lobby")
	_expect(game.session.slots.is_empty(), "the press that opened the lobby must not also join")
	for device in 4:
		# Any button joins, not only A.
		await _press(device, JOY_BUTTON_START if device == 2 else JOY_BUTTON_A)
	await _press(0, JOY_BUTTON_A)
	_expect(game.session.slots.size() == 4, "four controllers must take four slots")
	await _press(5, JOY_BUTTON_A)
	_expect(game.session.slots.size() == 4, "a fifth controller must not join")

	await _press(1, JOY_BUTTON_B)
	_expect(game.state == game.State.CONFIRM_CLOSE, "leaving must ask first")
	await _press(1, JOY_BUTTON_A)
	_expect(game.state == game.State.LOBBY and game.session.slots.size() == 4, "cancel must keep the lobby")

	# Two identical controllers drop; one returns and presses a button.
	game._on_joy_connection_changed(2, false)
	game._on_joy_connection_changed(3, false)
	game.session.slots[2].identity = "device-2"
	game.session.slots[3].identity = "device-2"
	game._on_joy_connection_changed(2, true)
	_expect(not game.session.slots[2].connected, "an ambiguous return must wait for a press")
	await _press(2, JOY_BUTTON_A)
	_expect(game.session.slots[2].connected and InputMap.has_action(&"p3_rise"), "the press must restore player 3")
	# The other one is now the only match, so it returns by itself.
	game.session.slots[3].identity = "device-3"
	game._on_joy_connection_changed(3, true)
	_expect(game.session.slots[3].connected, "a single match must reconnect")

	await _press(0, JOY_BUTTON_START)
	_expect(game.state == game.State.SELECT, "Start must open challenge select")
	await _press(0, JOY_BUTTON_DPAD_DOWN)
	await _press(0, JOY_BUTTON_A)
	_expect(game.state == game.State.PLAYING and game.run.runtime is JetpackRace, "ring race must start")
	if failed:
		return
	await _check_island()
	await _check_course()

	_expect(game.state == game.State.RESULTS, "finishing the course must show scores")
	var first_total: int = game.session.slots[0].total
	_expect(first_total == 70, "first to finish scores 50 plus 20")
	_expect(game.session.slots[1].total == 0, "not finishing and not bashing scores nothing")
	_expect(game.run.world == null and game.run.split == null, "a single challenge must free its world")
	await _press(0, JOY_BUTTON_A)
	_expect(game.state == game.State.RESULTS, "scores must not be skipped by a held button")
	await _step(90)
	await _press(0, JOY_BUTTON_A)
	_expect(game.state == game.State.LOBBY, "scores must return to the lobby")
	_expect(game.session.slots.size() == 4 and game.session.slots[0].total == first_total, "lobby must keep players and totals")

	await _check_free_flight()
	await _check_quit_hold()

	await _press(0, JOY_BUTTON_B)
	await _press(0, JOY_BUTTON_DPAD_DOWN)
	await _press(0, JOY_BUTTON_A)
	_expect(game.state == game.State.MENU and game.session.slots.is_empty(), "closing must reset the session")
	_expect(not InputMap.has_action(&"p1_rise"), "closing must release player controls")

	if not failed:
		print("SMOKE TEST PASSED")
		quit(0)


func _check_session_rules() -> void:
	var session := Session.new()
	session.join(0, "pad-a")
	session.join(1, "pad-b")
	session.disconnect_device(0)
	_expect(session.join(0, "new") == 2, "a new controller must not take a reserved slot")
	_expect(session.reconnect(7, "pad-a") == 0, "a returning controller must get its slot back")
	session.disconnect_device(7)
	session.disconnect_device(1)
	session.slots[1].identity = "pad-a"
	_expect(session.reconnect(8, "pad-a") == -1, "identical controllers must not be guessed")
	_expect(session.reconnect(9, "pad-a") == -1, "the second identical controller waits too")
	_expect(session.reclaim(5) == -1, "only a returned controller can reclaim")
	_expect(session.next_reclaim() == 0, "the lowest slot is asked for first")
	_expect(session.reclaim(9) == 0 and session.reclaim(8) == 1, "presses restore slots in player order")
	_expect(session.next_reclaim() == -1 and session.waiting.is_empty(), "nobody is left waiting")


func _check_layouts() -> void:
	var area := Vector2(1280, 800)
	for count in range(1, 5):
		_expect(SplitScreen.layout(count, area).size() == count, "one view per player")
	var three := SplitScreen.layout(3, area)
	_expect(three[0] == Rect2(0, 0, 1280, 400) and three[2] == Rect2(640, 400, 640, 400), "three player layout")


func _check_island() -> void:
	var world: World = game.run.world
	var terrain := world.terrain
	_expect(terrain.ocean_enabled and terrain.ocean_material is ShaderMaterial, "ocean must be on")
	_expect(terrain.material.world_background == Terrain3DMaterial.NONE, "flat world background must stay off")
	_expect(terrain.data.get_region_locations().size() == 4, "island must be four terrain regions")
	_expect(game.run.players.size() == 4 and game.run.split.views.size() == 4, "four players and four views")
	var start: Vector3 = game.run.players[0].position
	Input.action_press(&"p1_forward")
	await _step(30)
	_expect(game.run.players[0].position.distance_to(start) < 0.1, "players must wait for the countdown")
	Input.action_release(&"p1_forward")
	await _step(240)
	for player: Player in game.run.players:
		_expect(player.is_on_floor(), "player %d must stand on the terrain" % (player.index + 1))


func _check_course() -> void:
	var race: JetpackRace = game.run.runtime
	var one: Player = game.run.players[0]
	var two: Player = game.run.players[1]

	# Pause freezes the clock.
	await _press(0, JOY_BUTTON_START)
	var clock := race.elapsed
	await _step(30)
	_expect(game.state == game.State.PAUSED and race.elapsed == clock, "pause must stop the round")
	await _press(0, JOY_BUTTON_START)
	_expect(game.state == game.State.PLAYING, "Start must resume")

	await _fly_through(race, two)
	_expect(race.racers[1].next_ring == 1 and race.racers[0].next_ring == 0, "rings count per player")
	for ring in race.centers.size():
		if game.state != game.State.PLAYING:
			break
		await _fly_through(race, one)
	_expect(race.racers[0].time >= 0.0, "flying every ring must finish")
	race.elapsed = race.definition.time_limit
	await _step(5)


# Puts the player just before their next ring and lets the game move them on.
func _fly_through(race: JetpackRace, player: Player) -> void:
	var ring := race.racers[player.index].next_ring
	var normal := race.normals[ring]
	player.position = race.centers[ring] - normal
	player.velocity = normal * Player.FLY_SPEED
	race.racers[player.index].previous = player.position
	await _step(20)


func _check_free_flight() -> void:
	await _press(0, JOY_BUTTON_START)
	await _press(0, JOY_BUTTON_A)
	_expect(game.state == game.State.PLAYING and not game.run.runtime is JetpackRace, "free flight must start")
	if failed:
		return
	await _step(120)
	var one: Player = game.run.players[0]
	var two: Player = game.run.players[1]

	# Real stick events move only their own player.
	var start_one := one.position
	var start_two := two.position
	await _stick(1, JOY_AXIS_LEFT_Y, -1.0)
	await _step(30)
	await _stick(1, JOY_AXIS_LEFT_Y, 0.0)
	_expect(two.position.z < start_two.z - 1.0, "stick up must move away from the camera")
	_expect(one.position.distance_to(start_one) < 0.2, "one controller must not move another player")

	# With the camera turned a quarter, forward follows it.
	var camera := game.run.split.views[0].get_child(0).get_child(0) as FollowCamera
	camera.yaw = PI / 2.0
	await _step(2)
	start_one = one.position
	Input.action_press(&"p1_forward")
	await _step(30)
	Input.action_release(&"p1_forward")
	_expect(one.position.x < start_one.x - 1.0 and absf(one.position.z - start_one.z) < 0.5,
		"movement must be relative to the camera")

	# Rise, then hover.
	Input.action_press(&"p1_rise")
	await _step(60)
	Input.action_release(&"p1_rise")
	await _step(60)
	var height := one.position.y
	await _step(60)
	_expect(height > start_one.y + 3.0 and absf(one.position.y - height) < 0.1, "jetpack must rise and hold")

	# Hovering low over shallow water holds; it must not set the player down in it.
	var shallow := _find_shallows()
	_expect(shallow != Vector3.ZERO, "test needs a shallow spot")
	one.position = shallow
	one.velocity = Vector3.ZERO
	await _step(90)
	_expect(one.position.distance_to(shallow) < 0.1, "hover over shallow water must hold")

	# Water: crash and respawn.
	var crashes := [0]
	one.crashed.connect(func() -> void: crashes[0] += 1)
	one.position = Vector3(-350, 3, 250)
	Input.action_press(&"p1_sink")
	await _step(120)
	Input.action_release(&"p1_sink")
	_expect(crashes[0] == 1, "touching the water must crash once")
	_expect(one.position.distance_to(one.spawn_point) < 2.0, "crash must respawn at the start")

	await _press(0, JOY_BUTTON_START)
	await _press(0, JOY_BUTTON_DPAD_DOWN)
	await _press(0, JOY_BUTTON_A)
	_expect(game.state == game.State.LOBBY and game.run.world == null, "pause menu must return to the lobby")


# A point just above sea that is 0.2 to 0.4 deep, with the feet 0.5 above it.
func _find_shallows() -> Vector3:
	for x in range(-160, -130):
		for z in range(380, 500):
			var depth: float = -game.run.world.height_at(Vector3(x, 0, z))
			if depth > 0.2 and depth < 0.4:
				return Vector3(x, Player.HALF_HEIGHT + 0.5, z)
	return Vector3.ZERO


func _check_quit_hold() -> void:
	var guard := game.get_node("WindowGuard")
	var quits := [0]
	guard.quit_action = func() -> void: quits[0] += 1
	guard.extra_devices = [6] as Array[int]
	await _hold(6, JOY_BUTTON_BACK, true)
	await _step(180)
	_expect(quits[0] == 0, "View alone must not quit")
	await _hold(6, JOY_BUTTON_START, true)
	await _step(60)
	_expect(quits[0] == 0, "a short hold must not quit")
	await _step(90)
	_expect(quits[0] == 1, "holding View and Menu must quit once")
	await _hold(6, JOY_BUTTON_BACK, false)
	await _hold(6, JOY_BUTTON_START, false)


func _hold(device: int, button: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = device
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await process_frame


func _press(device: int, button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.device = device
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame


func _stick(device: int, axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await process_frame


func _step(frames: int) -> void:
	for i in frames:
		await physics_frame


func _expect(condition: bool, message: String) -> void:
	if not condition and not failed:
		failed = true
		printerr("SMOKE TEST FAILED: " + message)
		quit(1)
