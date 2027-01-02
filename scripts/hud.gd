class_name Hud
extends Control

## One player's text and ring arrow, drawn over their own view.
var player: Player
var camera: FollowCamera
var race: JetpackRace
var knockoff: LakeKnockoff

var _label := Label.new()
var _message := Label.new()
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
	_arrow.polygon = PackedVector2Array([Vector2(0, -22), Vector2(14, 14), Vector2(0, 6), Vector2(-14, 14)])
	_arrow.color = Session.COLORS[player.index]
	add_child(_arrow)

func _process(_delta: float) -> void:
	if knockoff != null:
		var state := "IN" if knockoff.alive[player.index] else "OUT"
		_label.text = "Player %d\n%s  |  Players left: %d\nBash: X / L1" % [player.index + 1, state, knockoff.alive_count]
		_message.text = knockoff.warning_text
		_arrow.visible = false
		return
	var lines: PackedStringArray = ["Player %d" % (player.index + 1)]
	var message := "Splash!" if player.crash_timer > 0.0 else ""
	_arrow.visible = false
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
