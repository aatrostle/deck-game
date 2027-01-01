class_name JetpackRace
extends Node3D

## The jetpack ring race. Everyone flies the same rings at once, in order, and
## can boost and bash (a sudden dash that hits rivals in its way). Rings are the markers under Rings, in the location's
## space: x and z place them, y is the height above the ground or sea.

signal finished(results: Array[JetpackResult])

const COUNTDOWN := 3.0


class Racer:
	var next_ring := 0
	var time := -1.0
	var boost_left := 0.0
	var boost_wait := 0.0
	var bash_wait := 0.0
	var slow_left := 0.0
	## Direction of the dash under way, and whether it has hit anyone yet.
	var dash := Vector3.ZERO
	var dash_hit := false
	## The way the camera faced when the dash began.
	var dash_heading := Vector3.FORWARD
	var bashes := 0
	var previous := Vector3.ZERO
	var marker: MeshInstance3D
	var flash: MeshInstance3D


var definition: ChallengeDef
var players: Array[Player] = []
var racers: Array[Racer] = []
## Ring centres and directions of travel, in world space.
var centers: Array[Vector3] = []
var normals: Array[Vector3] = []
var elapsed := -COUNTDOWN
var over := false


func _init() -> void:
	# Run after the players have moved.
	process_physics_priority = 1


func setup(challenge: ChallengeDef, world: World, flyers: Array[Player]) -> void:
	definition = challenge
	players = flyers
	var start := Vector3.ZERO
	var spawns := $Spawns.get_children()
	for spawn: Node3D in spawns:
		start += spawn.global_position / spawns.size()
	for ring: Node3D in $Rings.get_children():
		var place := global_transform * Vector3(ring.position.x, 0.0, ring.position.z)
		centers.append(Vector3(place.x, world.ground_at(place) + ring.position.y, place.z))
	for i in centers.size():
		var direction := centers[i] - (centers[i - 1] if i > 0 else start)
		direction.y = 0.0
		normals.append(direction.normalized())
		_place(_add_torus(definition.ring_radius, 0.2, Color.WHITE, 1), i)
	for player in players:
		var racer := Racer.new()
		racer.previous = player.position
		racer.marker = _add_torus(definition.ring_radius + 0.45, 0.3,
			Session.COLORS[player.index], 1 << (ChallengeCoordinator.FIRST_PRIVATE_LAYER - 1 + player.index))
		_place(racer.marker, 0)
		racer.flash = _add_flash(Session.COLORS[player.index])
		racers.append(racer)
		player.frozen = true
		player.crashed.connect(_on_crashed.bind(player.index))


func _physics_process(delta: float) -> void:
	if over or racers.is_empty():
		return
	var was_waiting := elapsed < 0.0
	elapsed += delta
	if elapsed < 0.0:
		return
	if was_waiting:
		for player in players:
			player.frozen = false

	for i in players.size():
		_tick(i, delta)
	for i in players.size():
		_check_ring(i)
		var id := players[i].index
		if _pressed(id, "boost"):
			try_boost(i)
		if _pressed(id, "bash"):
			try_bash(i, _stick(id))
		_check_bash_hit(i)
		_apply_scales(i)
		_update_flash(i)

	if elapsed >= definition.time_limit or racers.all(func(r: Racer) -> bool: return r.time >= 0.0):
		_finish()


func try_boost(i: int) -> bool:
	var racer := racers[i]
	if not _can_act(i) or racer.boost_left > 0.0 or racer.boost_wait > 0.0:
		return false
	racer.boost_left = definition.boost_duration
	_apply_scales(i)
	return true


## Dashes where the stick points, relative to the camera: x is right and y is
## back. A centred stick dashes forward.
func try_bash(i: int, stick := Vector2.ZERO) -> bool:
	var racer := racers[i]
	if not _can_act(i) or racer.bash_wait > 0.0:
		return false
	if stick.length() < PlayerInput.DEADZONE:
		stick = Vector2(0.0, -1.0)
	var player := players[i]
	racer.dash = Vector3(stick.x, 0.0, stick.y).normalized().rotated(Vector3.UP, player.camera_yaw)
	racer.dash_heading = Vector3.FORWARD.rotated(Vector3.UP, player.camera_yaw)
	racer.dash_hit = false
	racer.bash_wait = definition.bash_cooldown
	player.dash(racer.dash, definition.bash_dash_speed, definition.bash_dash_duration)
	return true


## A dash hits the first rival it reaches, once.
func _check_bash_hit(i: int) -> void:
	var racer := racers[i]
	var attacker := players[i]
	if attacker.dash_left <= 0.0 or racer.dash_hit or not _can_act(i):
		return
	for other in players.size():
		if other == i or not _can_act(other):
			continue
		var offset := players[other].position - attacker.position
		# Not someone the dash is moving away from.
		if offset.length() > definition.bash_range or offset.dot(racer.dash) < 0.0:
			continue
		# Push across the course: the way of a sideways dash, or for a forward or
		# backward one, toward the side the rival is on.
		var right := racer.dash_heading.cross(Vector3.UP)
		var lean := racer.dash.dot(right)
		if absf(lean) < 0.3:
			lean = offset.dot(right)
		var push := right if lean >= 0.0 else -right
		players[other].shove(push * definition.bash_knockback, definition.bash_slow_scale)
		racers[other].slow_left = definition.bash_slow_duration
		_apply_scales(other)
		racer.dash_hit = true
		racer.bashes += 1
		return


## True when moving from one point to the other goes forward or back through the ring.
func passes(from: Vector3, to: Vector3, ring: int) -> bool:
	var before := normals[ring].dot(from - centers[ring])
	var after := normals[ring].dot(to - centers[ring])
	if before == after or before * after > 0.0:
		return false
	var crossing := from.lerp(to, before / (before - after))
	return crossing.distance_to(centers[ring]) <= definition.ring_radius


## Placement and finishing points go to finishers only; bash points to anyone.
## Equal times are ordered by bash points, and players equal on both share a place.
func results() -> Array[JetpackResult]:
	var list: Array[JetpackResult] = []
	for i in players.size():
		var racer := racers[i]
		var result := JetpackResult.new()
		result.slot = players[i].index
		result.finished = racer.time >= 0.0
		result.time = racer.time
		result.rings_passed = racer.next_ring
		result.bashes = racer.bashes
		result.bash_points = mini(racer.bashes, definition.scored_bashes) * definition.bash_points
		list.append(result)
	for result in list:
		result.points = result.bash_points
		if not result.finished:
			continue
		result.place = 1
		for other in list:
			if other.finished and (other.time < result.time
					or (other.time == result.time and other.bash_points > result.bash_points)):
				result.place += 1
		result.points += definition.place_points[result.place - 1] + definition.finish_points
	return list


func _finish() -> void:
	over = true
	for i in racers.size():
		racers[i].boost_left = 0.0
		racers[i].slow_left = 0.0
		racers[i].flash.visible = false
		_apply_scales(i)
	finished.emit(results())


## Racing now: the countdown is over, and the player has neither finished nor crashed.
func _can_act(i: int) -> bool:
	return not over and elapsed >= 0.0 and racers[i].time < 0.0 and players[i].crash_timer <= 0.0


func _pressed(id: int, action: String) -> bool:
	var name := PlayerInput.action(id, action)
	return InputMap.has_action(name) and Input.is_action_just_pressed(name)


func _tick(i: int, delta: float) -> void:
	var racer := racers[i]
	if racer.boost_left > 0.0:
		racer.boost_left -= delta
		if racer.boost_left <= 0.0:
			racer.boost_wait = definition.boost_cooldown
	else:
		racer.boost_wait = maxf(racer.boost_wait - delta, 0.0)
	racer.bash_wait = maxf(racer.bash_wait - delta, 0.0)
	racer.slow_left = maxf(racer.slow_left - delta, 0.0)


func _check_ring(i: int) -> void:
	var racer := racers[i]
	var now := players[i].position
	if racer.time < 0.0 and passes(racer.previous, now, racer.next_ring):
		# This ring is now where a crash sends the player back to.
		players[i].spawn_point = centers[racer.next_ring]
		racer.next_ring += 1
		if racer.next_ring == centers.size():
			racer.time = elapsed
			racer.boost_left = 0.0
			racer.marker.visible = false
		else:
			_place(racer.marker, racer.next_ring)
	racer.previous = now


func _apply_scales(i: int) -> void:
	var boosting := racers[i].boost_left > 0.0
	var slowed := racers[i].slow_left > 0.0
	var player := players[i]
	player.speed_scale = (definition.boost_speed_scale if boosting else 1.0) \
		* (definition.bash_slow_scale if slowed else 1.0)
	player.acceleration_scale = definition.boost_acceleration_scale if boosting else 1.0
	player.turn_scale = definition.boost_turn_scale if boosting else 1.0


func _update_flash(i: int) -> void:
	var racer := racers[i]
	racer.flash.visible = players[i].dash_left > 0.0
	if racer.flash.visible:
		racer.flash.global_position = players[i].global_position + racer.dash * 1.0


func _stick(id: int) -> Vector2:
	return Input.get_vector(PlayerInput.action(id, "left"), PlayerInput.action(id, "right"),
		PlayerInput.action(id, "forward"), PlayerInput.action(id, "back"))


func _on_crashed(i: int) -> void:
	var racer := racers[i]
	# The jump to the checkpoint must not count as flying through anything.
	racer.previous = players[i].position
	if racer.boost_left > 0.0:
		racer.boost_left = 0.0
		racer.boost_wait = definition.boost_cooldown
	racer.slow_left = 0.0
	_apply_scales(i)


func _add_torus(radius: float, thickness: float, color: Color, layers: int) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - thickness / 2.0
	mesh.outer_radius = radius + thickness / 2.0
	mesh.rings = 32
	mesh.ring_segments = 8
	return _add_mesh(mesh, color, layers)


## The flash that leads a dash, seen by everyone.
func _add_flash(color: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.45
	mesh.height = 0.9
	var instance := _add_mesh(mesh, color, 1)
	instance.visible = false
	return instance


func _add_mesh(mesh: Mesh, color: Color, layers: int) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.layers = layers
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	return instance


func _place(instance: MeshInstance3D, ring: int) -> void:
	# A torus lies flat; stand it up with its hole facing along the course.
	var facing := Basis.looking_at(normals[ring])
	instance.global_transform = Transform3D(facing * Basis(Vector3.RIGHT, PI / 2.0), centers[ring])
