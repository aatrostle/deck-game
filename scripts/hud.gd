class_name Hud
extends Control

## One player's text and ring arrow, drawn over their own view.

var player: Player
var camera: FollowCamera
var race: JetpackRace
var knock_off: KnockOff

var _label := Label.new()
var _message := Label.new()
var _banner := Label.new()
var _arrow := Polygon2D.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_label.position = Vector2(16, 40)
	_label.add_theme_color_override("font_color", Session.COLORS[player.index])
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 6)
	_label.add_theme_font_size_override("font_size", 24)
	add_child(_label)
	_message.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_message.add_theme_color_override("font_outline_color", Color.BLACK)
	_message.add_theme_constant_override("outline_size", 8)
	_message.add_theme_font_size_override("font_size", 48)
	add_child(_message)
	# Along the bottom: the top has the player's text and the build label.
	_banner.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	_banner.offset_top = -48.0
	_banner.offset_bottom = -8.0
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_color_override("font_color", KnockOff.WARNING)
	_banner.add_theme_color_override("font_outline_color", Color.BLACK)
	_banner.add_theme_constant_override("outline_size", 8)
	_banner.add_theme_font_size_override("font_size", 28)
	add_child(_banner)
	_arrow.polygon = PackedVector2Array([Vector2(0, -22), Vector2(14, 14), Vector2(0, 6), Vector2(-14, 14)])
	_arrow.color = Session.COLORS[player.index]
	add_child(_arrow)


func _process(_delta: float) -> void:
	var lines: PackedStringArray = ["Player %d" % (player.index + 1)]
	var message := "Splash!" if player.crash_timer > 0.0 else ""
	_arrow.visible = false
	if knock_off != null:
		message = _knock_off_text(lines, message)
		_banner.text = knock_off.warning_for(player)
	if race != null:
		var i := player.index
		var racer := race.racers[i]
		var total := race.centers.size()
		lines.append("Ring %d / %d" % [racer.next_ring, total])
		var time := racer.time if racer.time >= 0.0 else clampf(race.elapsed, 0.0, race.definition.time_limit)
		lines.append("Time %.1f / %d" % [time, int(race.definition.time_limit)])
		if race.elapsed < 0.0:
			message = str(ceili(-race.elapsed))
		elif racer.time >= 0.0:
			message = "Finished!"
		else:
			var boost := "ready"
			if racer.boost_left > 0.0:
				boost = "ON"
			elif racer.boost_wait > 0.0:
				boost = "%d s" % ceili(racer.boost_wait)
			lines.append("Boost %s    Bashes %d" % [boost, racer.bashes])
			if racer.slow_left > 0.0 and message.is_empty():
				message = "Bashed!"
			var to_ring := race.centers[racer.next_ring] - player.position
			var relative := to_ring.rotated(Vector3.UP, -camera.yaw)
			_arrow.visible = true
			_arrow.position = Vector2(size.x / 2.0, 36)
			_arrow.rotation = atan2(relative.x, -relative.z)
			lines.append("%s %d m" % ["Up" if to_ring.y > 0.0 else "Down", absi(roundi(to_ring.y))])
	_label.text = "\n".join(lines)
	_message.text = message


## Adds the knock-off lines and returns the message for the middle of the view.
func _knock_off_text(lines: PackedStringArray, message: String) -> String:
	var rules := knock_off.definition
	var i := knock_off.players.find(player)
	var fighter := knock_off.fighters[i]
	lines.append("Round %d of %d    Wins %d" % [knock_off.round_number, rules.rounds, fighter.wins])
	lines.append("Players left %d" % knock_off.alive_count())
	var shrink_in := rules.shrink_start - knock_off.elapsed
	lines.append("Ground breaks in %d s" % ceili(shrink_in) if shrink_in > 0.0 else "Ground is breaking!")
	lines.append("Dash %s" % ("ready" if fighter.bash_wait <= 0.0 else "..."))
	match knock_off.phase:
		KnockOff.Phase.COUNTDOWN:
			return str(ceili(knock_off.wait_left))
		KnockOff.Phase.BREAK, KnockOff.Phase.OVER:
			var numbers: PackedStringArray = []
			for slot in knock_off.round_winners:
				numbers.append(str(slot + 1))
			if numbers.size() == 1:
				return "Player %s wins the round!" % numbers[0]
			# Short enough for a quarter of the screen, even with four.
			return "Tie!\nPlayers %s" % ", ".join(numbers)
	if not fighter.alive:
		return "Splash!" if player.crash_timer > 0.0 else "Out"
	return "Bashed!" if fighter.slow_left > 0.0 else message
