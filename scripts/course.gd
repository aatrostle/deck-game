class_name Course
extends Node3D

## Runs one ring course round: who is at which ring, and everyone's time.

signal finished

const COUNTDOWN := 3.0
const FIRST_MARKER_LAYER := 10

var definition: ChallengeDef
var players: Array[Player] = []
var centers: Array[Vector3] = []
var normals: Array[Vector3] = []
var next_ring: Array[int] = []
var times: Array[float] = []
var elapsed := -COUNTDOWN
var over := false

var _previous: Array[Vector3] = []
var _markers: Array[MeshInstance3D] = []


func setup(challenge: ChallengeDef, world: World, flyers: Array[Player]) -> void:
	definition = challenge
	players = flyers
	for ring in challenge.rings:
		var ground := maxf(world.height_at(Vector3(ring.x, 0.0, ring.z)), 0.0)
		centers.append(Vector3(ring.x, ground + ring.y, ring.z))
	for i in centers.size():
		var from := centers[i - 1] if i > 0 else players[0].spawn_point
		var direction := centers[i] - from
		direction.y = 0.0
		normals.append(direction.normalized())
		_add_torus(i, challenge.ring_radius, 0.2, Color(1, 1, 1), 1)
	for player in players:
		next_ring.append(0)
		times.append(-1.0)
		_previous.append(player.position)
		player.frozen = true
		player.crashed.connect(_on_crashed.bind(player))
		var marker := _add_torus(0, challenge.ring_radius + 0.45, 0.3,
			Session.COLORS[player.index], 1 << (FIRST_MARKER_LAYER + player.index))
		_markers.append(marker)


func _physics_process(delta: float) -> void:
	if over:
		return
	var was_waiting := elapsed < 0.0
	elapsed += delta
	if elapsed < 0.0:
		return
	if was_waiting:
		for player in players:
			player.frozen = false

	for i in players.size():
		var position_now := players[i].position
		if times[i] < 0.0 and passes(_previous[i], position_now, next_ring[i]):
			next_ring[i] += 1
			if next_ring[i] == centers.size():
				times[i] = elapsed
				_markers[i].visible = false
			else:
				_place(_markers[i], next_ring[i])
		_previous[i] = position_now

	if elapsed >= definition.time_limit or times.all(func(t: float) -> bool: return t >= 0.0):
		over = true
		finished.emit()


## True when moving from one point to the other goes through the ring.
func passes(from: Vector3, to: Vector3, ring: int) -> bool:
	var before := normals[ring].dot(from - centers[ring])
	var after := normals[ring].dot(to - centers[ring])
	if before == after or before * after > 0.0:
		return false
	var crossing := from.lerp(to, before / (before - after))
	return crossing.distance_to(centers[ring]) <= definition.ring_radius


## Finishing beats not finishing; a faster finish scores more.
func scores() -> Array[int]:
	var result: Array[int] = []
	for i in players.size():
		if times[i] >= 0.0:
			result.append(maxi(100, 1000 - int(times[i] * 5.0)))
		else:
			result.append(next_ring[i] * 10)
	return result


func _on_crashed(player: Player) -> void:
	# The jump back to the start must not count as flying through anything.
	_previous[player.index] = player.position


func _add_torus(ring: int, radius: float, thickness: float, color: Color, layers: int) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - thickness / 2.0
	mesh.outer_radius = radius + thickness / 2.0
	mesh.rings = 32
	mesh.ring_segments = 8
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.layers = layers
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	_place(instance, ring)
	return instance


func _place(instance: MeshInstance3D, ring: int) -> void:
	# A torus lies flat; stand it up with its hole facing along the course.
	var facing := Basis.looking_at(normals[ring])
	instance.transform = Transform3D(facing * Basis(Vector3.RIGHT, PI / 2.0), centers[ring])
