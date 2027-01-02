extends SceneTree

const RACE := preload("res://data/ring_course.tres")
const FREE := preload("res://data/free_flight.tres")
const KNOCKOFF := preload("res://data/lake_knockoff.tres")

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
	_check_scoring()
	for count in range(1, 5):
		session.reset()
		for i in count:
			session.join(i, "pad-%d" % i)
			PlayerInput.bind(i, i)
		_expect(run.start_stop(RACE), "the race must start with %d players" % count)
		_check_spawns(count)
	if failed: return
	await _check_course_shape()
	await _check_course_is_flyable()
	await _check_stops()
	await _check_moved_location()
	await _check_boost()
	await _check_bash()
	await _check_checkpoints_and_finish()
	await _check_knockoff()
	var totals := _totals()
	var world := run.world
	run.end_run()
	await process_frame
	_expect(not is_instance_valid(world) and run.world == null, "ending the run must free the world")
	_expect(session.slots.size() == 4 and _totals() == totals, "ending the run must keep the session")
	var broken: ChallengeDef = RACE.duplicate()
	broken.location_path = ^"Locations/Nowhere"
	_expect(not run.start_stop(broken) and run.runtime == null, "a missing location must not start")
	run.end_run()
	if not failed:
		print("CHALLENGE TEST PASSED")
		quit(0)

func _check_spawns(count: int) -> void:
	_expect(run.players.size() == count and run.split.views.size() == count, "one player and view each")
	for i in count:
		var marker: Node3D = run.runtime.get_node("Spawns/Player%d" % (i + 1))
		var player := run.players[i]
		_expect(_flat(player.position).distance_to(_flat(marker.global_position)) < 0.01,
			"player %d must start at their marker" % (i + 1))
		_expect(player.position.y > run.world.ground_at(player.position), "spawns must be above ground")
		for other in i:
			_expect(player.position.distance_to(run.players[other].position) > 2.0, "spawns must differ")
		var viewport := run.split.views[i].get_child(0) as SubViewport
		_expect(viewport.find_world_3d() == run.world.get_world_3d(), "views must share the world")

func _check_course_shape() -> void:
	var race := await _start_race()
	var from := run.players[0].spawn_point
	var climbs := 0
	var length := 0.0
	for i in race.centers.size():
		var to := race.centers[i]
		_expect(to.y - run.world.ground_at(to) >= race.definition.ring_radius, "ring %d is in the ground" % (i + 1))
		_expect(to.y + race.definition.ring_radius < Player.CEILING, "ring %d is above the ceiling" % (i + 1))
		var blocked := false
		for step in 101:
			var point := from.lerp(to, step / 100.0)
			var ground := run.world.height_at(point)
			_expect(ground + 2.0 * Player.HALF_HEIGHT + 2.0 < Player.CEILING, "leg %d cannot be flown over" % (i + 1))
			blocked = blocked or ground > point.y
		if blocked: climbs += 1
		length += _flat(from).distance_to(_flat(to))
		from = to
	print("Course: %d rings, %.0f m, %d legs blocked by terrain" % [race.centers.size(), length, climbs])
	_expect(climbs >= 7, "the terrain must get in the way on at least seven legs")
	_expect(length > 600.0 and length < 800.0, "the course should be about 680 m")

func _check_course_is_flyable() -> void:
	var race := await _start_race()
	var one := run.players[0]
	var camera := run.split.views[0].get_child(0).get_child(0) as FollowCamera
	var crashes := [0]
	one.crashed.connect(func() -> void: crashes[0] += 1)
	var began := race.elapsed
	Input.action_press(&"p1_forward")
	for frame in 180 * 60:
		if race.racers[0].next_ring >= race.centers.size(): break
		var to := race.centers[race.racers[0].next_ring] - one.position
		var flat := Vector3(to.x, 0.0, to.z)
		camera.yaw = atan2(-flat.x, -flat.z)
		var height := race.centers[race.racers[0].next_ring].y
		for ahead in range(0, int(minf(flat.length(), 20.0)) + 1, 2):
			height = maxf(height, run.world.ground_at(one.position + flat.normalized() * ahead) + 3.0)
		Input.action_release(&"p1_rise")
		Input.action_release(&"p1_sink")
		if one.position.y < height - 0.3: Input.action_press(&"p1_rise")
		elif one.position.y > height + 0.5: Input.action_press(&"p1_sink")
		if height - one.position.y > 3.0: Input.action_release(&"p1_forward")
		else: Input.action_press(&"p1_forward")
		await physics_frame
	for action: StringName in [&"p1_forward", &"p1_rise", &"p1_sink"]: Input.action_release(action)
	print("Pilot: %d of %d rings in %.1f s, %d crashes" % [race.racers[0].next_ring, race.centers.size(), race.elapsed - began, crashes[0]])
	_expect(race.racers[0].time >= 0.0 and crashes[0] == 0, "the course must be flyable")

func _check_stops() -> void:
	var world := run.world
	var authored: Environment = (world.get_node("Environment") as WorldEnvironment).environment
	var override := Environment.new()
	var effect := Node3D.new()
	effect.name = "Weather"
	var scene := PackedScene.new()
	scene.pack(effect)
	effect.free()
	var weathered: ChallengeDef = RACE.duplicate()
	weathered.environment = override
	weathered.effect_scene = scene
	_expect(run.start_stop(weathered), "a challenge with weather must start")
	var holder := world.get_node("Environment") as WorldEnvironment
	_expect(holder.environment == override, "the challenge environment must apply")
	var old_runtime := run.runtime
	var old_effect := run.runtime.get_node_or_null("Weather")
	var old_players := run.players.duplicate()
	var old_split := run.split
	_expect(run.start_stop(FREE), "free flight must follow in the same run")
	await process_frame
	_expect(run.world == world, "stops must reuse the world")
	_expect(holder.environment == authored, "the authored environment must come back")
	_expect(not is_instance_valid(old_runtime) and not is_instance_valid(old_effect), "a stop must free its runtime and effects")
	_expect(not is_instance_valid(old_split) and old_players.all(func(p: Variant) -> bool: return not is_instance_valid(p)),
		"a stop must free its players and views")
	_check_spawns(4)
	run.end_stop()
	await process_frame
	_expect(run.world == world and world.players.is_empty(), "ending a stop must keep the world")
	_expect(world.get_node("Locations/RingCourse").get_child_count() == 0, "nothing may be left at the location")

func _check_moved_location() -> void:
	var anchor: Node3D = run.world.get_node("Locations/RingCourse")
	var original := anchor.transform
	anchor.transform = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-145, 3, 301))
	_expect(run.start_stop(RACE), "the race must start at a moved location")
	_check_spawns(4)
	var race: JetpackRace = run.runtime
	_expect(_flat(run.players[0].position).distance_to(Vector2(-149.5, 301)) < 0.01, "spawns must turn with the location")
	_expect(_flat(race.centers[0]).distance_to(Vector2(-146, 353)) < 0.01, "rings must turn with the location")
	_expect(is_equal_approx(race.centers[0].y, run.world.ground_at(race.centers[0]) + 5.0), "ring height is above ground")
	_expect(race.passes(race.centers[0] - race.normals[0], race.centers[0] + race.normals[0], 0), "turned rings must register")
	run.end_stop()
	anchor.transform = original
	await process_frame

func _check_boost() -> void:
	var race := await _start_race()
	var one := run.players[0]
	_expect(race.try_boost(0), "boost must start")
	_expect(one.speed_scale > 1.3 and one.acceleration_scale > 1.3 and one.turn_scale < 0.7, "boost trades turning for speed")
	_expect(not race.try_boost(0), "boost cannot be restarted while on")
	one.position.y += 40.0
	await _step(2)
	Input.action_press(&"p1_forward")
	await _step(60)
	_expect(Vector2(one.velocity.x, one.velocity.z).length() > Player.FLY_SPEED * 1.2, "boost must be faster")
	Input.action_release(&"p1_forward")
	await _step(90)
	_expect(one.speed_scale == 1.0 and one.turn_scale == 1.0, "boost must end")
	_expect(not race.try_boost(0), "boost must cool down")
	await _step(320)
	Input.action_press(&"p1_boost")
	await _step(2)
	Input.action_release(&"p1_boost")
	_expect(race.racers[0].boost_left > 0.0, "the boost button must work after the cooldown")

func _check_bash() -> void:
	var race := await _start_race()
	var one := run.players[0]
	var two := run.players[1]
	var high := one.position + Vector3.UP * 40.0
	for i in 4:
		run.players[i].position = high + Vector3(0, 0, 20 * i)
		(run.split.views[i].get_child(0).get_child(0) as FollowCamera).yaw = 0.0
	await _step(2)
	var ways := {Vector2(-1, 0): Vector2(-1, 0), Vector2(1, 0): Vector2(1, 0),
		Vector2(0, -1): Vector2(0, -1), Vector2.ZERO: Vector2(0, -1), Vector2(0, 1): Vector2(0, 1), Vector2(0.7, 0.7): Vector2(0.707, 0.707)}
	for stick: Vector2 in ways:
		one.velocity = Vector3.ZERO
		race.racers[0].bash_wait = 0.0
		var from := _flat(one.position)
		_expect(race.try_bash(0, stick), "a dash must start for stick %s" % stick)
		await _step(20)
		var moved := _flat(one.position) - from
		_expect(moved.length() > 2.0 and moved.normalized().dot(ways[stick]) > 0.99, "wrong dash for stick %s" % stick)
		_expect(one.velocity.length() < 0.5, "a dash must not leave speed behind")
	_expect(race.racers[0].bashes == 0, "dashing at nobody scores nothing")
	one.position = high
	two.position = high + Vector3(1.2, 0, 0)
	race.try_bash(0, Vector2(-1, 0))
	await _step(20)
	_expect(race.racers[0].bashes == 0, "dashing away must not hit")
	one.position = high
	one.velocity = Vector3.ZERO
	two.position = high + Vector3(3, 0, 0)
	two.velocity = Vector3.ZERO
	race.racers[0].bash_wait = 0.0
	race.try_bash(0, Vector2(1, 0))
	_expect(not race.try_bash(0, Vector2(1, 0)), "the dash must cool down")
	await _step(8)
	_expect(race.racers[0].bashes == 1 and two.velocity.x > 5.0, "dashing into a rival pushes them that way")
	_expect(is_equal_approx(two.speed_scale, 0.8), "a hit slows")
	await _step(90)
	_expect(race.racers[0].bashes == 1 and two.position.x > high.x + 4.0, "one hit, knocked sideways")
	_expect(two.speed_scale == 1.0, "the slowdown must wear off")
	race.racers[0].bash_wait = 0.0
	one.velocity = Vector3.ZERO
	var x := one.position.x
	Input.action_press(&"p1_left")
	Input.action_press(&"p1_bash")
	await _step(6)
	Input.action_release(&"p1_bash")
	Input.action_release(&"p1_left")
	_expect(one.position.x < x - 1.0, "the bash button must dash where the stick points")

func _check_checkpoints_and_finish() -> void:
	var race := await _start_race()
	var one := run.players[0]
	var start := one.spawn_point
	one.crash()
	_expect(one.position == start, "before any ring a crash returns to the start")
	await _step(90)
	await _fly_through(race, 0)
	_expect(one.spawn_point == race.centers[0], "a ring becomes the checkpoint")
	await _fly_through(race, 0)
	one.crash()
	_expect(one.position == race.centers[1] and race.racers[0].next_ring == 2, "a crash returns to the last ring and keeps progress")
	await _step(90)
	await _pass_ring(race, 1, 3)
	_expect(race.racers[1].next_ring == 0, "rings must be taken in order")
	var before := _totals()
	var finished: int = stops_finished[0]
	while race.racers[0].next_ring < race.centers.size() and not failed:
		await _fly_through(race, 0)
	race.racers[2].bashes = 6
	race.elapsed = race.definition.time_limit
	await _step(5)
	_expect(stops_finished[0] == finished + 1 and run.results.size() == 4, "every player needs one result")
	_expect(run.results[0].points == 70 and run.results[2].points == 20, "finisher and capped basher points")
	var after := _totals()
	for i in 4:
		_expect(after[i] - before[i] == run.results[i].points and session.slots[i].round_score == run.results[i].points,
			"points must reach the session in roster order")

func _check_scoring() -> void:
	var race := JetpackRace.new()
	race.definition = RACE
	for i in 4:
		var player := Player.new()
		player.index = i
		race.players.append(player)
		race.racers.append(JetpackRace.Racer.new())
		race.centers.append(Vector3.ZERO)
	race.racers[0].time = 30.0
	race.racers[1].time = 30.0
	race.racers[1].bashes = 1
	race.racers[3].time = 20.0
	var results := race.results()
	_expect(results[3].place == 1 and results[3].points == 70, "fastest is first")
	_expect(results[1].place == 2 and results[1].points == 60, "bash points order a time tie")
	_expect(results[0].place == 3 and results[0].points == 40, "then the other")
	_expect(results[2].place == 0 and results[2].points == 0, "unfinished without bashes scores nothing")
	race.racers[1].bashes = 0
	results = race.results()
	_expect(results[0].place == 2 and results[1].place == 2, "a full tie shares the place")
	for player in race.players: player.free()
	race.free()

func _check_knockoff() -> void:
	_expect(not KNOCKOFF.is_available_for_player_count(1), "lake knock-off is unavailable to a solo lobby")
	_expect(KNOCKOFF.is_available_for_player_count(2) and KNOCKOFF.is_available_for_player_count(4), "lake knock-off supports two through four players")
	_expect(not KNOCKOFF.is_available_for_player_count(5), "lake knock-off rejects more than four players")
	session.reset()
	session.join(0, "solo")
	PlayerInput.bind(0, 0)
	_expect(not run.start_stop(KNOCKOFF), "lake knock-off must reject solo play")
	session.reset()
	for i in 2:
		session.join(i, "knockoff-%d" % i)
		PlayerInput.bind(i, i)
	_expect(run.start_stop(KNOCKOFF), "lake knock-off must start with two players")
	var game := run.runtime as LakeKnockoff
	_expect(game != null and game.tiles.size() == 49 and game.rings.size() == 4, "arena builds four edge-in rings of tiles")
	_expect(run.players[0].global_position.y >= 2.2, "players spawn on top of the platform")
	game.elapsed = game.config.countdown
	await _step(2)
	_expect(not run.players[0].frozen, "players unfreeze after countdown")
	# A bash aimed at a nearby rival must apply a stronger shove.
	run.players[0].global_position = game.global_position + Vector3(0, 2.2, 0)
	run.players[1].global_position = game.global_position + Vector3(2.0, 2.2, 0)
	run.players[0].velocity = Vector3.ZERO
	run.players[1].velocity = Vector3.ZERO
	run.players[0].camera_yaw = 0.0
	game._try_bash(0, Vector2(1, 0))
	await _step(1)
	_expect(game.dash_hit[0] and run.players[1].velocity.x > 10.0, "knock-off bash uses strong knockback")
	# Simultaneous last-player falls award a tie and points to both.
	var before := _totals()
	var finished: int = stops_finished[0]
	run.players[0].crash()
	run.players[1].crash()
	await _step(2)
	_expect(game.over and stops_finished[0] == finished + 1, "simultaneous falls finish the round")
	_expect(run.results.size() == 2 and run.results[0].summary == "Tied for 1st" and run.results[1].summary == "Tied for 1st",
		"simultaneous final falls tie")
	_expect(run.results[0].points == game.config.winner_points and run.results[1].points == game.config.winner_points,
		"tied last players both receive winner points")
	_expect(_totals()[0] == before[0] + game.config.winner_points and _totals()[1] == before[1] + game.config.winner_points,
		"knock-off points reach the session")
	run.end_stop()
	await process_frame
	session.reset()
	for i in 4:
		session.join(i, "restored-%d" % i)
		PlayerInput.bind(i, i)

func _start_race() -> JetpackRace:
	run.start_stop(RACE)
	var race: JetpackRace = run.runtime
	race.elapsed = -0.01
	await _step(30)
	return race

func _fly_through(race: JetpackRace, i: int) -> void:
	await _pass_ring(race, i, race.racers[i].next_ring)

func _pass_ring(race: JetpackRace, i: int, ring: int) -> void:
	var player := run.players[i]
	player.position = race.centers[ring] - race.normals[ring]
	player.velocity = race.normals[ring] * Player.FLY_SPEED
	race.racers[i].previous = player.position
	await _step(20)

func _totals() -> Array:
	return session.slots.map(func(slot: Session.Slot) -> int: return slot.total)

func _flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)

func _step(frames: int) -> void:
	for i in frames: await physics_frame

func _expect(condition: bool, message: String) -> void:
	if not condition and not failed:
		failed = true
		printerr("CHALLENGE TEST FAILED: " + message)
		quit(1)
