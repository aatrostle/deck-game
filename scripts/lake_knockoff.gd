class_name LakeKnockoff
extends Node3D

signal finished(results: Array[JetpackResult])
const CONFIG: KnockoffConfig = preload("res://data/lake_knockoff_config.tres")

var config: KnockoffConfig
var players: Array[Player] = []
var alive: Array[bool] = []
var bash_wait: Array[float] = []
var dash_directions: Array[Vector3] = []
var dash_hit: Array[bool] = []
var tiles: Array[StaticBody3D] = []
var rings: Array = []
var elapsed := -3.0
var over := false
var warning_text := ""
var warning_left := 0.0
var alive_count := 0
var _next_ring := 0
var _ring_wait := 0.0
var _pending_out: Array[int] = []
var _started := false
var _warning_ring: Array = []

func can_start(player_count: int) -> bool:
	return player_count >= 2 and player_count <= 4

func setup(_challenge: ChallengeDef, _world: World, participants: Array[Player]) -> void:
	config = CONFIG
	elapsed = -config.countdown
	players = participants
	for i in players.size():
		alive.append(true)
		bash_wait.append(0.0)
		dash_directions.append(Vector3.ZERO)
		dash_hit.append(false)
		players[i].frozen = true
		players[i].eliminate_on_crash = true
		players[i].crashed.connect(_on_player_crashed.bind(i))
	_build_platform()
	alive_count = players.size()
	process_physics_priority = 1

func _build_platform() -> void:
	var grouped := {}
	for z in range(-config.grid_radius, config.grid_radius + 1):
		for x in range(-config.grid_radius, config.grid_radius + 1):
			var ring_index: int = config.grid_radius - maxi(absi(x), absi(z))
			if not grouped.has(ring_index):
				grouped[ring_index] = []
			grouped[ring_index].append(_make_tile(Vector3(x * config.tile_size, 0.0, z * config.tile_size)))
	for ring_index in range(config.grid_radius, -1, -1):
		rings.append(grouped[ring_index])

func _make_tile(offset: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = offset + Vector3.UP * config.platform_height * 0.5
	body.collision_layer = 1
	body.collision_mask = 0
	var mesh := BoxMesh.new()
	mesh.size = Vector3(config.tile_size, config.platform_height, config.tile_size)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.28, 0.48, 0.30)
	material.roughness = 1.0
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = material
	body.add_child(visual)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = mesh.size
	shape.shape = box
	body.add_child(shape)
	add_child(body)
	tiles.append(body)
	return body

func _physics_process(delta: float) -> void:
	if over:
		return
	elapsed += delta
	warning_left = maxf(warning_left - delta, 0.0)
	if elapsed < 0.0:
		return
	if not _started:
		_started = true
		for player in players:
			player.frozen = false
	if not _warning_ring.is_empty() and warning_left <= 0.0:
		_drop_warning_ring()
	if warning_left <= 0.0 and warning_text.begins_with("GROUND WARNING"):
		warning_text = ""
	_update_players(delta)
	_update_bashes()
	if alive_count <= 1:
		_finish()
		return
	if elapsed >= config.ground_start_delay:
		if _next_ring < rings.size():
			if _ring_wait <= 0.0:
				_warn_and_drop_next_ring()
			else:
				_ring_wait = maxf(_ring_wait - delta, 0.0)
	_pending_out.clear()

func _update_players(delta: float) -> void:
	for i in players.size():
		if not alive[i]:
			continue
		var player := players[i]
		if _has_tile_under(player.global_position):
			var point := player.global_position
			point.y = global_position.y + config.platform_height + Player.HALF_HEIGHT
			player.global_position = point
			player.velocity.y = 0.0
		else:
			player.velocity.y -= config.gravity * delta
		bash_wait[i] = maxf(bash_wait[i] - delta, 0.0)
		if _pressed(player.index, "bash") and bash_wait[i] <= 0.0:
			_try_bash(i, _stick(player.index))

func _has_tile_under(point: Vector3) -> bool:
	var local := to_local(point)
	for tile in tiles:
		if not is_instance_valid(tile) or not tile.visible or tile.get_meta("dropping", false):
			continue
		if absf(local.x - tile.position.x) <= config.tile_size * 0.5 and absf(local.z - tile.position.z) <= config.tile_size * 0.5:
			return true
	return false

func _try_bash(i: int, stick: Vector2) -> void:
	if stick.length() < PlayerInput.DEADZONE:
		stick = Vector2(0.0, -1.0)
	var direction := Vector3(stick.x, 0.0, stick.y).normalized().rotated(Vector3.UP, players[i].camera_yaw)
	dash_directions[i] = direction
	dash_hit[i] = false
	bash_wait[i] = config.bash_cooldown
	players[i].dash(direction, config.bash_speed, config.bash_duration)

func _update_bashes() -> void:
	for i in players.size():
		if not alive[i] or players[i].dash_left <= 0.0 or dash_hit[i]:
			continue
		for j in players.size():
			if i == j or not alive[j]:
				continue
			var offset := players[j].global_position - players[i].global_position
			if offset.length() > config.bash_range or offset.dot(dash_directions[i]) < 0.0:
				continue
			players[j].shove(dash_directions[i] * config.bash_knockback, 0.25)
			dash_hit[i] = true
			break

func _warn_and_drop_next_ring() -> void:
	var ring: Array = rings[_next_ring]
	for tile: StaticBody3D in ring:
		var visual := tile.get_child(0) as MeshInstance3D
		var material := visual.material_override as StandardMaterial3D
		material.albedo_color = Color(1.0, 0.18, 0.08)
	_warning_ring = ring
	warning_text = "GROUND WARNING — MOVE!"
	warning_left = config.warning_duration
	_next_ring += 1
	_ring_wait = config.warning_duration + config.ring_interval

func _drop_warning_ring() -> void:
	for tile: StaticBody3D in _warning_ring:
		if not is_instance_valid(tile):
			continue
		tile.set_meta("dropping", true)
		tile.collision_layer = 0
		var shape := tile.get_child(1) as CollisionShape3D
		shape.disabled = true
		var tween := create_tween()
		tween.tween_property(tile, "position:y", tile.position.y - 8.0, 0.35)
		tween.tween_callback(tile.queue_free)
	_warning_ring.clear()

func _on_player_crashed(i: int) -> void:
	if not alive[i]:
		return
	alive[i] = false
	_pending_out.append(i)
	alive_count -= 1
	players[i].frozen = true

func _finish() -> void:
	if over:
		return
	over = true
	var tied_slots: Array[int] = []
	if alive_count == 0 and _pending_out.size() > 1:
		for i in _pending_out:
			tied_slots.append(players[i].index)
	var winner_slot := -1
	if alive_count == 1:
		for i in players.size():
			if alive[i]:
				winner_slot = players[i].index
	var results: Array[JetpackResult] = []
	for i in players.size():
		var result := JetpackResult.new()
		result.slot = players[i].index
		result.finished = alive[i] or tied_slots.has(players[i].index)
		result.place = 1 if result.finished else 0
		result.points = config.winner_points if result.finished else 0
		if tied_slots.has(players[i].index):
			result.summary = "Tied for 1st"
		elif players[i].index == winner_slot:
			result.summary = "Winner"
		else:
			result.summary = "Knocked off"
		results.append(result)
	finished.emit(results)

func _pressed(id: int, action: String) -> bool:
	var name := PlayerInput.action(id, action)
	return InputMap.has_action(name) and Input.is_action_just_pressed(name)

func _stick(id: int) -> Vector2:
	return Input.get_vector(PlayerInput.action(id, "left"), PlayerInput.action(id, "right"),
		PlayerInput.action(id, "forward"), PlayerInput.action(id, "back"))
