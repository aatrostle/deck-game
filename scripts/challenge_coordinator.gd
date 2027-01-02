class_name ChallengeCoordinator
extends Node

## Owns a run: one world, and one challenge stop at a time inside it. The lobby
## Session belongs to the caller and is only given each stop's points.
##
## A single challenge is a run of one stop: start_stop(), then end_run(). A run
## of several stops calls start_stop() for each and end_run() after the last.

## The stop is over and its points are recorded. Nothing has been freed yet.
signal stop_finished

const PLAYER := preload("res://scenes/player.tscn")
## Render layer for things only one player sees: this plus the player's index.
const FIRST_PRIVATE_LAYER := 11

var session: Session
## Where the split-screen views go.
var views: Node
var world: World
var definition: ChallengeDef
var runtime: Node3D
var split: SplitScreen
var players: Array[Player] = []
## The last finished challenge's JetpackResult or KnockOffResult list, for the
## score screen. Empty otherwise.
var results: Array = []

var _world_scene: PackedScene


func setup(lobby: Session, view_parent: Node) -> void:
	session = lobby
	views = view_parent


## Starts a challenge, loading its world only if this run does not have it.
## Returns false, with an error, if the definition cannot be started.
func start_stop(next: ChallengeDef) -> bool:
	end_stop()
	if next.world_scene == null or next.runtime_scene == null:
		push_error("Challenge '%s' needs a world scene and a runtime scene." % next.title)
		return false
	if _world_scene != next.world_scene:
		end_run()
		_world_scene = next.world_scene
		world = _world_scene.instantiate()
		add_child(world)
	var location: Node3D = world
	if not next.location_path.is_empty():
		location = world.get_node_or_null(next.location_path) as Node3D
	if location == null:
		push_error("Challenge '%s': no location at '%s'." % [next.title, next.location_path])
		return false

	definition = next
	results = []
	runtime = definition.runtime_scene.instantiate()
	location.add_child(runtime)
	if definition.effect_scene != null:
		runtime.add_child(definition.effect_scene.instantiate())
	world.set_challenge_environment(definition.environment)
	_spawn_players()
	if runtime.has_method("setup"):
		runtime.setup(definition, world, players)
	if runtime.has_signal("finished"):
		runtime.connect("finished", _on_runtime_finished)
	_add_views()
	return true


## Frees what this stop added. The world and the session stay.
func end_stop() -> void:
	if runtime == null:
		return
	world.players = []
	for player in players:
		_discard(player)
	players = []
	_discard(runtime)
	runtime = null
	_discard(split)
	split = null
	world.set_challenge_environment(null)
	definition = null


func end_run() -> void:
	end_stop()
	if world != null:
		_discard(world)
		world = null
	_world_scene = null


func set_paused(paused: bool) -> void:
	var mode := Node.PROCESS_MODE_DISABLED if paused else Node.PROCESS_MODE_INHERIT
	for player in players:
		player.process_mode = mode
	if runtime != null:
		runtime.process_mode = mode


func _discard(node: Node) -> void:
	node.get_parent().remove_child(node)
	node.queue_free()


func _spawn_players() -> void:
	for i in session.slots.size():
		var marker: Node3D = runtime.get_node("Spawns/Player%d" % (i + 1))
		var spawn := marker.global_position
		spawn.y = world.ground_at(spawn) + Player.HALF_HEIGHT + 0.3
		var player: Player = PLAYER.instantiate()
		player.setup(i, spawn, Session.COLORS[i])
		world.add_child(player)
		players.append(player)
	world.players = players


func _add_views() -> void:
	var race := runtime as JetpackRace
	var knock_off := runtime as KnockOff
	split = SplitScreen.new()
	views.add_child(split)
	for player in players:
		var viewport := split.add_view()
		var camera := FollowCamera.new()
		camera.player = player
		camera.world = world
		camera.fov = 70.0
		for other in Session.MAX_PLAYERS:
			if other != player.index:
				camera.set_cull_mask_value(FIRST_PRIVATE_LAYER + other, false)
		if race != null:
			# Start out looking toward the first ring.
			var ahead := race.centers[0] - player.position
			camera.yaw = atan2(-ahead.x, -ahead.z)
		if knock_off != null:
			var inward := knock_off.look_target() - player.position
			camera.yaw = atan2(-inward.x, -inward.z)
		viewport.add_child(camera)
		camera.current = true
		camera.update()
		var hud := Hud.new()
		hud.player = player
		hud.camera = camera
		hud.race = race
		hud.knock_off = knock_off
		viewport.add_child(hud)
		if player.index == 0:
			world.terrain.set_camera(camera)


func _on_runtime_finished(round_results: Array) -> void:
	results = round_results
	var points: Array[int] = []
	points.resize(session.slots.size())
	points.fill(0)
	for result in results:
		points[result.slot] = result.points
	session.record_round(points)
	stop_finished.emit()
