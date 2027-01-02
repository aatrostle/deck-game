extends SceneTree

# Lake knock-off: the lake is deep enough, the ground and drop order, no flying,
# dash-bash, falling out, ties, best of three, points, and the menu rule.

const KNOCK := preload("res://data/knock_off.tres")

var session := Session.new()
var run := ChallengeCoordinator.new()
var stops_finished := [0]
var failed := false


func _initialize() -> void:
	_run()


func _run() -> void:
	var views := CanvasLayer.new()
	root.add_child(views)
	run.setup(session, views)
	run.stop_finished.connect(func() -> void: stops_finished[0] += 1)
	root.add_child(run)
	await process_frame
	for count in range(2, 5):
		_join(count)
		_expect(run.start_stop(KNOCK), "knock-off must start with %d players" % count)
		await _step(5)
		_check_start(count)
		if failed:
			return
	await _check_lake()
	await _check_ground()
	await _check_movement()
	await _check_bash()
	await _check_ties()
	await _check_match()
	await _check_text()
	run.end_run()
	await _check_menu()
	if not failed:
		print("KNOCK OFF TEST PASSED")
		quit(0)


func _join(count: int) -> void:
	for i in 4:
		PlayerInput.unbind(i)
	session.reset()
	for i in count:
		session.join(i, "pad-%d" % i)
		PlayerInput.bind(i, i)


func _check_start(count: int) -> void:
	var knock: KnockOff = run.runtime
	_expect(run.players.size() == count and run.split.views.size() == count, "one player and view each")
	for i in count:
		_expect(run.players[i].position.distance_to(knock.fighters[i].start) < 0.01, "players start on their marks")
		for other in i:
			_expect(run.players[i].position.distance_to(run.players[other].position) > 5.0, "starts are apart")


func _check_lake() -> void:
	var knock: KnockOff = run.runtime
	var reach := knock.definition.arena_radius + 8.0
	for x in range(-20, 21, 2):
		for z in range(-20, 21, 2):
			if Vector2(x, z).length() <= reach:
				var height := run.world.height_at(knock.global_position + Vector3(x, 0, z))
				_expect(height < -1.0, "there must be water all around, not %.1f at %d, %d" % [height, x, z])
	await _step(1)


func _check_ground() -> void:
	var knock := await _start(4)
	var rules := knock.definition
	var distances := knock.pieces.map(func(p: KnockOff.Piece) -> float:
		return Vector2(p.body.position.x, p.body.position.z).length())
	for i in range(1, distances.size()):
		_expect(distances[i] <= distances[i - 1] + rules.piece_size * 0.6 + 0.01, "edges must break first")
		_expect(knock.pieces[i].drop_at > knock.pieces[i - 1].drop_at, "one piece at a time")
	var first := knock.pieces[0]
	var color := first.material.albedo_color
	knock.elapsed = rules.shrink_start - rules.warning_time - 0.5
	await _step(3)
	_expect(first.material.albedo_color == color and not first.dropped, "nothing changes before the warning")
	knock.elapsed = rules.shrink_start - rules.warning_time + 0.1
	await _step(3)
	_expect(first.material.albedo_color != color and not first.shape.disabled, "a warning comes before the drop")
	knock.elapsed = rules.shrink_start + 0.01
	await _step(3)
	_expect(first.dropped and first.shape.disabled, "then the piece drops")
	_expect(not knock.pieces[-1].dropped, "the middle is still there")


func _check_movement() -> void:
	var knock := await _start(2)
	var one := run.players[0]
	var ground := one.position.y
	Input.action_press(&"p1_rise")
	await _step(30)
	Input.action_release(&"p1_rise")
	_expect(one.is_on_floor() and absf(one.position.y - ground) < 0.2, "no flying in knock-off")
	one.position = knock.global_position + Vector3(20, ground, 0)
	await _step(60)
	_expect(not knock.fighters[0].alive and not one.visible, "leaving the ground means the water")
	await _step(40)
	_expect(knock.phase == KnockOff.Phase.BREAK and knock.fighters[1].wins == 1, "the survivor wins")
	_expect(knock.round_winners == [1], "the winner is named")
	await _step(200)
	_expect(knock.round_number == 2 and one.visible and one.collision_mask == 1, "a quick rematch brings all back")
	_expect(knock.pieces.all(func(p: KnockOff.Piece) -> bool: return not p.dropped), "with all the ground")


func _check_bash() -> void:
	var knock := await _start(2)
	var one := run.players[0]
	var two := run.players[1]
	var middle := knock.global_position + Vector3.UP * one.position.y
	for i in 2:
		(run.split.views[i].get_child(0).get_child(0) as FollowCamera).yaw = 0.0
	one.position = middle + Vector3(7, 0, 0)
	two.position = middle + Vector3(9, 0, 0)
	await _step(10)
	Input.action_press(&"p1_right")
	Input.action_press(&"p1_bash")
	await _step(6)
	Input.action_release(&"p1_bash")
	Input.action_release(&"p1_right")
	_expect(two.velocity.x > 8.0, "a dash must knock the rival back hard")
	await _step(90)
	_expect(not knock.fighters[1].alive and knock.fighters[0].alive, "bashed off the edge into the water")


func _check_ties() -> void:
	var knock := await _start(3)
	# Player 3 falls well before the other two, who go a moment apart.
	run.players[2].crash()
	await _step(60)
	run.players[0].crash()
	await _step(12)
	_expect(knock.phase == KnockOff.Phase.PLAY, "wait for a survivor who may be falling")
	run.players[1].crash()
	await _step(60)
	_expect(knock.round_winners == [0, 1] and knock.fighters[2].wins == 0, "the last two tie")

	# The ground running out under everyone is a tie too.
	knock = await _start(2)
	knock.elapsed = knock.definition.shrink_start + knock.definition.shrink_duration + 0.1
	run.players[0].position = knock.fighters[0].start * Vector3(0, 1, 0) + knock.global_position * Vector3(1, 0, 1)
	run.players[1].position = run.players[0].position
	await _step(120)
	_expect(knock.round_winners.size() == 2, "a round always ends")


func _check_match() -> void:
	var knock := await _start(2)
	var finished: int = stops_finished[0]
	var before := session.slots.map(func(s: Session.Slot) -> int: return s.total)
	await _lose_round(knock, 1)
	await _step(200)
	_expect(stops_finished[0] == finished, "one round win does not end the match")
	await _step(30)
	await _lose_round(knock, 1)
	await _step(200)
	_expect(stops_finished[0] == finished + 1 and knock.round_number == 2, "two wins take the match")
	_expect(run.results[0].points == 50 and run.results[1].points == 35, "points by place")
	for i in 2:
		_expect(session.slots[i].total - before[i] == run.results[i].points, "points reach the session")

	# One each and then a tie: three rounds, and no more.
	knock = await _start(2)
	await _lose_round(knock, 1)
	await _step(400)
	await _lose_round(knock, 0)
	await _step(400)
	_expect(knock.round_number == 3, "a third round decides")
	run.players[0].crash()
	run.players[1].crash()
	await _step(250)
	_expect(run.results[0].place == 1 and run.results[1].place == 1, "equal wins share the place")


func _lose_round(knock: KnockOff, loser: int) -> void:
	while knock.phase != KnockOff.Phase.PLAY and not failed:
		await _step(1)
	run.players[loser].crash()
	await _step(40)


# The warning banner, and the tie message.
func _check_text() -> void:
	var knock := await _start(4)
	var rules := knock.definition
	var one := run.players[0]
	_expect(_hud(0)._banner.text == "", "no banner before the ground breaks")
	var first := knock.pieces[0]
	knock.elapsed = rules.shrink_start - rules.warning_time + 0.1
	await _step(3)
	_expect(_hud(0)._banner.text == "GROUND WARNING", "a banner warns everyone")
	one.position = knock.global_position + first.body.position + Vector3.UP * 1.4
	await _step(2)
	_expect(_hud(0)._banner.text.ends_with("MOVE!"), "and tells whoever stands on it to move")
	_expect(not _hud(1)._banner.text.ends_with("MOVE!"), "but not the others")
	for player in run.players:
		player.crash()
	await _step(60)
	_expect(_hud(0)._banner.text == "", "the banner goes with the round")
	_expect(_hud(0)._message.text == "Tie!\nPlayers 1, 2, 3, 4", "a four-way tie stays short")


func _hud(i: int) -> Hud:
	for child in run.split.views[i].get_child(0).get_children():
		if child is Hud:
			return child
	return null


# The menu refuses one player, and starts with two.
func _check_menu() -> void:
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.state = game.State.SELECT
	game.selected = 2
	game.session.join(0, "pad-a")
	game._confirm()
	_expect(game.state == game.State.SELECT, "one player cannot start knock-off")
	game.session.join(1, "pad-b")
	game._confirm()
	_expect(game.state == game.State.PLAYING and game.run.runtime is KnockOff, "two players can")
	var knock: KnockOff = game.run.runtime
	knock.fighters[0].wins = 1
	knock.round_number = knock.definition.rounds
	knock._finish()
	await _step(3)
	var body: String = game.body_label.text
	_expect("Player 1: 1st, won 1 round, 50 points, total 50" in body, "the winner's score line")
	_expect("Player 2: 2nd, won 0 rounds, 35 points, total 35" in body, "the loser's score line")


# A fresh match, past the countdown.
func _start(count: int) -> KnockOff:
	_join(count)
	run.start_stop(KNOCK)
	var knock: KnockOff = run.runtime
	knock.wait_left = 0.01
	await _step(30)
	return knock


func _step(frames: int) -> void:
	for i in frames:
		await physics_frame


func _expect(condition: bool, message: String) -> void:
	if not condition and not failed:
		failed = true
		printerr("KNOCK OFF TEST FAILED: " + message)
		quit(1)
