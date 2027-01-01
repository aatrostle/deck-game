extends Node

## The session flow: menu, lobby, challenge select, playing, scores. Screens are
## placeholders. The lobby and its scores live here, outside any one round.

enum State { MENU, LOBBY, SELECT, CONFIRM_CLOSE, PLAYING, PAUSED, RESULTS }

const WORLD := preload("res://scenes/world.tscn")
const PLAYER := preload("res://scenes/player.tscn")
const CHALLENGES: Array[ChallengeDef] = [
	preload("res://data/free_flight.tres"), preload("res://data/ring_course.tres")]
const RESULTS_INPUT_DELAY := 1.0

var session := Session.new()
var state := State.MENU
var selected := 0
var world: World
var split: SplitScreen
var course: Course
var players: Array[Player] = []
var challenge: ChallengeDef

var _return_state := State.LOBBY
var _results_wait := 0.0
var _stick_held := {}

@onready var views: CanvasLayer = $Views
@onready var backdrop: ColorRect = $UI/Backdrop
@onready var title_label: Label = $UI/Panel/Title
@onready var body_label: Label = $UI/Panel/Body


func _ready() -> void:
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	_show(State.MENU)


func _process(delta: float) -> void:
	_results_wait = maxf(_results_wait - delta, 0.0)


func options() -> PackedStringArray:
	match state:
		State.MENU:
			return ["Play", "Quit game"]
		State.SELECT:
			var names: PackedStringArray = []
			for definition in CHALLENGES:
				names.append(definition.title)
			names.append("Back to lobby")
			return names
		State.CONFIRM_CLOSE:
			return ["Keep the lobby", "Close the lobby and reset scores"]
		State.PAUSED:
			return ["Resume", "Back to lobby"]
	return []


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed:
		_on_button(event.device, event.button_index)
	elif event is InputEventJoypadMotion and event.axis == JOY_AXIS_LEFT_Y:
		# One step per push of the stick.
		if absf(event.axis_value) < 0.3:
			_stick_held[event.device] = false
		elif absf(event.axis_value) > 0.6 and not _stick_held.get(event.device, false):
			_stick_held[event.device] = true
			if _may_use_menu(event.device):
				_move(1 if event.axis_value > 0.0 else -1)


func _on_button(device: int, button: JoyButton) -> void:
	# A returned controller takes its place back; that press does nothing else.
	var reclaimed := session.reclaim(device)
	if reclaimed != -1:
		PlayerInput.bind(reclaimed, device)
		_render()
		return
	# A new controller's first button joins. B in an empty lobby still goes back.
	var leaving := button == JOY_BUTTON_B and session.slots.is_empty()
	if state == State.LOBBY and not leaving and session.slot_for_device(device) == -1 and _join(device):
		return
	if not _may_use_menu(device):
		return
	match button:
		JOY_BUTTON_DPAD_UP:
			_move(-1)
		JOY_BUTTON_DPAD_DOWN:
			_move(1)
		JOY_BUTTON_A:
			_confirm()
		JOY_BUTTON_B:
			_back()
		JOY_BUTTON_START:
			if state == State.LOBBY and not session.slots.is_empty():
				_show(State.SELECT)
			elif state == State.PLAYING:
				_set_paused(true)
			elif state == State.PAUSED:
				_set_paused(false)


## Anyone may use the main menu. After that only joined players may, unless none
## of their controllers is connected any more.
func _may_use_menu(device: int) -> bool:
	return state == State.MENU or session.slot_for_device(device) != -1 or not session.has_connected_player()


func _move(step: int) -> void:
	var count := options().size()
	if count > 0:
		selected = posmod(selected + step, count)
		_render()


func _confirm() -> void:
	match state:
		State.MENU:
			if selected == 0:
				_show(State.LOBBY)
			else:
				get_tree().quit()
		State.SELECT:
			if selected < CHALLENGES.size():
				start_challenge(CHALLENGES[selected])
			else:
				_show(State.LOBBY)
		State.CONFIRM_CLOSE:
			if selected == 1:
				_close_lobby()
			else:
				_show(_return_state)
		State.PAUSED:
			if selected == 0:
				_set_paused(false)
			else:
				_end_round()
				_show(State.LOBBY)
		State.RESULTS:
			if _results_wait <= 0.0:
				_show(State.LOBBY)


func _back() -> void:
	match state:
		State.LOBBY:
			if session.slots.is_empty():
				_show(State.MENU)
			else:
				_return_state = State.LOBBY
				_show(State.CONFIRM_CLOSE)
		State.SELECT:
			_show(State.LOBBY)
		State.CONFIRM_CLOSE:
			_show(_return_state)
		State.PAUSED:
			_set_paused(false)


func _join(device: int) -> bool:
	var index := session.join(device, PlayerInput.identity(device))
	if index == -1:
		return false
	PlayerInput.bind(index, device)
	_render()
	return true


func _close_lobby() -> void:
	for i in session.slots.size():
		PlayerInput.unbind(i)
	session.reset()
	_show(State.MENU)


func _on_joy_connection_changed(device: int, connected: bool) -> void:
	if connected:
		var index := session.reconnect(device, PlayerInput.identity(device))
		if index != -1:
			PlayerInput.bind(index, device)
	else:
		var index := session.disconnect_device(device)
		if index != -1:
			PlayerInput.unbind(index)
			if state == State.PLAYING:
				_set_paused(true)
	_render()


func start_challenge(definition: ChallengeDef) -> void:
	challenge = definition
	world = WORLD.instantiate()
	add_child(world)
	split = SplitScreen.new()
	views.add_child(split)
	for i in session.slots.size():
		var player: Player = PLAYER.instantiate()
		player.setup(i, world.spawn_point(i), Session.COLORS[i])
		world.add_child(player)
		players.append(player)
	world.players = players

	if not definition.rings.is_empty():
		course = Course.new()
		world.add_child(course)
		course.setup(definition, world, players)
		course.finished.connect(_on_course_finished)

	for player in players:
		var viewport := split.add_view()
		var camera := FollowCamera.new()
		camera.player = player
		camera.world = world
		camera.fov = 70.0
		for other in Session.MAX_PLAYERS:
			if other != player.index:
				camera.set_cull_mask_value(Course.FIRST_MARKER_LAYER + 1 + other, false)
		if course != null:
			# Start out looking toward the first ring.
			var ahead := course.centers[0] - player.position
			camera.yaw = atan2(-ahead.x, -ahead.z)
		viewport.add_child(camera)
		camera.current = true
		camera.update()
		var hud := Hud.new()
		hud.player = player
		hud.camera = camera
		hud.course = course
		viewport.add_child(hud)
		if player.index == 0:
			world.terrain.set_camera(camera)
	_show(State.PLAYING)


func _on_course_finished() -> void:
	session.record_round(course.scores())
	# Deferred: this arrives in the middle of the course's own physics step.
	_finish_round.call_deferred()


func _finish_round() -> void:
	_end_round()
	_results_wait = RESULTS_INPUT_DELAY
	_show(State.RESULTS)


func _end_round() -> void:
	if world == null:
		return
	remove_child(world)
	world.queue_free()
	views.remove_child(split)
	split.queue_free()
	world = null
	split = null
	course = null
	players = []


func _set_paused(paused: bool) -> void:
	var mode := Node.PROCESS_MODE_DISABLED if paused else Node.PROCESS_MODE_INHERIT
	for player in players:
		player.process_mode = mode
	if course != null:
		course.process_mode = mode
	_show(State.PAUSED if paused else State.PLAYING)


func _show(next: State) -> void:
	state = next
	selected = 0
	_render()


func _render() -> void:
	var title := ""
	var lines: PackedStringArray = []
	var hint := "Up/down to choose, A to confirm"
	match state:
		State.MENU:
			title = "deck-game"
		State.LOBBY:
			title = "Lobby"
			for i in Session.MAX_PLAYERS:
				if i >= session.slots.size():
					lines.append("Player %d: press any button to join" % (i + 1))
				else:
					var slot := session.slots[i]
					var status := "ready" if slot.connected else "controller disconnected"
					lines.append("Player %d: %s, total %d" % [i + 1, status, slot.total])
			hint = "Start: choose a challenge    B: leave"
		State.SELECT:
			title = "Choose a challenge"
			if selected < CHALLENGES.size():
				hint = CHALLENGES[selected].description
		State.CONFIRM_CLOSE:
			title = "Close the lobby?"
		State.PAUSED:
			title = "Paused"
			for i in session.slots.size():
				if not session.slots[i].connected:
					lines.append("Player %d: controller disconnected" % (i + 1))
		State.RESULTS:
			title = "Scores"
			for i in session.slots.size():
				var slot := session.slots[i]
				lines.append("Player %d: round %d, total %d" % [i + 1, slot.round_score, slot.total])
			hint = "A: back to the lobby"
	var next := session.next_reclaim()
	if next != -1 and state != State.PLAYING:
		lines.append("Player %d: press a button on your controller" % (next + 1))
	var choices := options()
	if not choices.is_empty():
		lines.append("")
		for i in choices.size():
			lines.append(("> %s <" if i == selected else "%s") % choices[i])
	lines.append("")
	lines.append(hint)
	title_label.text = title
	body_label.text = "\n".join(lines)
	$UI/Panel.visible = state != State.PLAYING
	backdrop.visible = state != State.PLAYING
	backdrop.color.a = 0.6 if state == State.PAUSED else 1.0
