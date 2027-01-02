class_name KnockOff
extends Node3D

## Lake knock-off: dash-bash rivals off ground that breaks away from the edges
## inward. The last one out of the water wins the round.

signal finished(results: Array[KnockOffResult])

enum Phase { COUNTDOWN, PLAY, BREAK, OVER }

const SAND := Color(0.84, 0.75, 0.5)
const WARNING := Color(1.0, 0.45, 0.05)
const WARNING_FLASH := Color(0.85, 0.08, 0.05)


class Fighter:
	var alive := true
	## Seconds into the round when they fell.
	var out_at := 0.0
	var wins := 0
	var bash_wait := 0.0
	var slow_left := 0.0
	var dash := Vector3.ZERO
	var dash_hit := false
	var start := Vector3.ZERO
	var flash: MeshInstance3D


class Piece:
	var body: StaticBody3D
	var shape: CollisionShape3D
	var mesh: MeshInstance3D
	var material: StandardMaterial3D
	## Seconds into the round when it stops holding anyone.
	var drop_at := 0.0
	var dropped := false
	## Flashing, about to drop.
	var warning := false


var definition: KnockOffDef
var players: Array[Player] = []
var fighters: Array[Fighter] = []
## In the order they drop.
var pieces: Array[Piece] = []
var phase := Phase.COUNTDOWN
var round_number := 0
## Seconds left of the countdown or the break.
var wait_left := 0.0
## Seconds of play in this round.
var elapsed := 0.0
## Slots of the last round's winners.
var round_winners: Array[int] = []

var _settle_left := 0.0
var _random := RandomNumberGenerator.new()


func _init() -> void:
	# Run after the players have moved.
	process_physics_priority = 1


func setup(challenge: ChallengeDef, _world: World, flyers: Array[Player]) -> void:
	definition = challenge as KnockOffDef
	players = flyers
	_random.randomize()
	_build_ground()
	for player in players:
		var fighter := Fighter.new()
		var marker: Node3D = get_node("Spawns/Player%d" % (player.index + 1))
		fighter.start = marker.global_position
		fighter.start.y = global_position.y + definition.ground_height + Player.HALF_HEIGHT + 0.05
		fighter.flash = _add_flash(Session.COLORS[player.index])
		fighters.append(fighter)
		player.low_hover = true
		player.speed_scale = definition.move_speed / Player.WALK_SPEED
		player.crashed.connect(_on_crashed.bind(player.index))
	_start_round()


## Where each view faces at the start.
func look_target() -> Vector3:
	return global_position + Vector3.UP * definition.ground_height


## The banner for one player's view, or nothing while no ground is about to drop.
func warning_for(player: Player) -> String:
	var i := players.find(player)
	var local := to_local(player.global_position)
	var half := definition.piece_size / 2.0
	var text := ""
	for piece in pieces:
		if not piece.warning:
			continue
		text = "GROUND WARNING"
		if fighters[i].alive and absf(local.x - piece.body.position.x) <= half \
				and absf(local.z - piece.body.position.z) <= half:
			return "GROUND WARNING - MOVE!"
	return text


func alive_count() -> int:
	return fighters.filter(func(f: Fighter) -> bool: return f.alive).size()


func _physics_process(delta: float) -> void:
	if fighters.is_empty() or phase == Phase.OVER:
		return
	match phase:
		Phase.COUNTDOWN:
			wait_left -= delta
			if wait_left <= 0.0:
				phase = Phase.PLAY
				for player in players:
					player.frozen = false
		Phase.PLAY:
			_play(delta)
		Phase.BREAK:
			wait_left -= delta
			if wait_left <= 0.0:
				if _match_over():
					_finish()
				else:
					_start_round()
	_animate_ground(delta)


func _play(delta: float) -> void:
	elapsed += delta
	for i in players.size():
		var fighter := fighters[i]
		fighter.bash_wait = maxf(fighter.bash_wait - delta, 0.0)
		fighter.slow_left = maxf(fighter.slow_left - delta, 0.0)
		var id := players[i].index
		var bash := PlayerInput.action(id, "bash")
		if InputMap.has_action(bash) and Input.is_action_just_pressed(bash):
			try_bash(i, Input.get_vector(PlayerInput.action(id, "left"), PlayerInput.action(id, "right"),
				PlayerInput.action(id, "forward"), PlayerInput.action(id, "back")))
	_check_bash_hits()
	for i in players.size():
		_update_flash(i)
	# With one player or none left, no more ground breaks: wait to see whether
	# the last one is falling too.
	if alive_count() <= 1:
		_settle_left -= delta
		if _settle_left <= 0.0:
			_end_round()


## Dashes where the stick points, relative to the camera. A centred stick
## dashes forward.
func try_bash(i: int, stick := Vector2.ZERO) -> bool:
	var fighter := fighters[i]
	if phase != Phase.PLAY or not fighter.alive or fighter.bash_wait > 0.0:
		return false
	if stick.length() < PlayerInput.DEADZONE:
		stick = Vector2(0.0, -1.0)
	var player := players[i]
	fighter.dash = Vector3(stick.x, 0.0, stick.y).normalized().rotated(Vector3.UP, player.camera_yaw)
	fighter.dash_hit = false
	fighter.bash_wait = definition.bash_cooldown
	player.dash(fighter.dash, definition.bash_dash_speed, definition.bash_dash_duration)
	return true


## Each dash hits the first rival it reaches, once. Hits are all found before
## any is applied, so two players dashing into each other both get knocked back.
func _check_bash_hits() -> void:
	var hits: Array[Vector2i] = []
	for i in players.size():
		var fighter := fighters[i]
		var attacker := players[i]
		if attacker.dash_left <= 0.0 or fighter.dash_hit or not fighter.alive:
			continue
		for other in players.size():
			if other == i or not fighters[other].alive:
				continue
			var offset := players[other].position - attacker.position
			# Not someone the dash is moving away from.
			if offset.length() <= definition.bash_range and offset.dot(fighter.dash) >= 0.0:
				hits.append(Vector2i(i, other))
				break
	for hit in hits:
		fighters[hit.x].dash_hit = true
		players[hit.y].shove(fighters[hit.x].dash * definition.bash_knockback, definition.bash_slow_scale)
		fighters[hit.y].slow_left = 0.5


func _on_crashed(i: int) -> void:
	var fighter := fighters[i]
	if phase == Phase.PLAY and fighter.alive:
		fighter.alive = false
		fighter.out_at = elapsed
		_settle_left = definition.tie_window
	_sideline(i)


## Out of the round: hidden above the middle, so their view watches the rest.
func _sideline(i: int) -> void:
	var player := players[i]
	player.frozen = true
	player.visible = false
	player.collision_layer = 0
	player.collision_mask = 0
	player.position = look_target() + Vector3.UP * 3.0
	player.reset_physics_interpolation()
	fighters[i].flash.visible = false


func _start_round() -> void:
	round_number += 1
	elapsed = 0.0
	wait_left = definition.countdown
	phase = Phase.COUNTDOWN
	round_winners = []
	_restore_ground()
	for i in players.size():
		var fighter := fighters[i]
		fighter.alive = true
		fighter.bash_wait = 0.0
		fighter.slow_left = 0.0
		fighter.flash.visible = false
		var player := players[i]
		player.position = fighter.start
		player.spawn_point = fighter.start
		player.velocity = Vector3.ZERO
		player.dash_left = 0.0
		player.crash_timer = 0.0
		player.frozen = true
		player.visible = true
		player.collision_layer = 2
		player.collision_mask = 1
		player.reset_physics_interpolation()
	_settle_left = definition.tie_window


## The survivor wins. With none, everyone who fell with the last one ties, and
## each of them gets the round.
func _end_round() -> void:
	var last := 0.0
	for fighter in fighters:
		last = maxf(last, fighter.out_at if not fighter.alive else 0.0)
	var survivors := alive_count()
	for i in fighters.size():
		var fighter := fighters[i]
		var won := fighter.alive if survivors > 0 else fighter.out_at >= last - definition.tie_window
		if won:
			fighter.wins += 1
			round_winners.append(players[i].index)
		fighter.flash.visible = false
	phase = Phase.BREAK
	wait_left = definition.break_time


func _match_over() -> bool:
	return round_number >= definition.rounds \
		or fighters.any(func(f: Fighter) -> bool: return f.wins >= definition.wins_needed)


## Places go by rounds won; equal wins share a place and its points.
func results() -> Array[KnockOffResult]:
	var list: Array[KnockOffResult] = []
	for i in players.size():
		var result := KnockOffResult.new()
		result.slot = players[i].index
		result.round_wins = fighters[i].wins
		result.place = 1
		for other in fighters:
			if other.wins > fighters[i].wins:
				result.place += 1
		result.points = definition.place_points[result.place - 1]
		list.append(result)
	return list


func _finish() -> void:
	phase = Phase.OVER
	finished.emit(results())


func _build_ground() -> void:
	var size := definition.piece_size
	var reach := int(definition.arena_radius / size)
	var box := BoxShape3D.new()
	box.size = Vector3(size, 0.6, size)
	var mesh := BoxMesh.new()
	# A narrow gap shows where the ground will break.
	mesh.size = Vector3(size - 0.12, 0.6, size - 0.12)
	for x in range(-reach, reach + 1):
		for z in range(-reach, reach + 1):
			var place := Vector2(x, z) * size
			if place.length() > definition.arena_radius:
				continue
			var piece := Piece.new()
			piece.body = StaticBody3D.new()
			piece.body.position = Vector3(place.x, definition.ground_height - 0.3, place.y)
			piece.shape = CollisionShape3D.new()
			piece.shape.shape = box
			piece.body.add_child(piece.shape)
			piece.material = StandardMaterial3D.new()
			piece.mesh = MeshInstance3D.new()
			piece.mesh.mesh = mesh
			piece.mesh.material_override = piece.material
			piece.body.add_child(piece.mesh)
			add_child(piece.body)
			pieces.append(piece)


## All the ground back, with a new drop order: outermost first, with enough
## chance in it that each round breaks differently.
func _restore_ground() -> void:
	var order := {}
	for piece in pieces:
		order[piece] = Vector2(piece.body.position.x, piece.body.position.z).length() \
			+ _random.randf() * definition.piece_size * 0.6
	pieces.sort_custom(func(a: Piece, b: Piece) -> bool: return order[a] > order[b])
	var step := definition.shrink_duration / maxi(pieces.size() - 1, 1)
	for i in pieces.size():
		var piece := pieces[i]
		piece.drop_at = definition.shrink_start + i * step
		piece.dropped = false
		piece.warning = false
		piece.shape.disabled = false
		piece.mesh.visible = true
		piece.mesh.position = Vector3.ZERO
		piece.material.albedo_color = SAND


## A piece flashes and shakes for the warning time, then gives way and sinks.
func _animate_ground(delta: float) -> void:
	var breaking := phase == Phase.PLAY and alive_count() > 1
	for piece in pieces:
		piece.warning = false
		if piece.dropped:
			piece.mesh.position.y -= 6.0 * delta
			piece.mesh.visible = piece.mesh.position.y > -2.5
		elif breaking and elapsed >= piece.drop_at:
			piece.dropped = true
			piece.shape.disabled = true
			piece.mesh.position = Vector3.ZERO
		elif breaking and elapsed >= piece.drop_at - definition.warning_time:
			piece.warning = true
			var on := int(elapsed * 8.0) % 2 == 0
			piece.material.albedo_color = WARNING if on else WARNING_FLASH
			piece.mesh.position.x = 0.08 if on else -0.08


func _add_flash(color: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.45
	mesh.height = 0.9
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.visible = false
	add_child(instance)
	return instance


func _update_flash(i: int) -> void:
	var flash := fighters[i].flash
	flash.visible = fighters[i].alive and players[i].dash_left > 0.0
	if flash.visible:
		flash.global_position = players[i].global_position + fighters[i].dash
