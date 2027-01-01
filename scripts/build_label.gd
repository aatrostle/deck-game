extends Label

var _title := ""


func _ready() -> void:
	var build := "dev"
	if FileAccess.file_exists("res://build.txt"):
		build = FileAccess.get_file_as_string("res://build.txt").strip_edges()
	_title = "deck-game build %s" % build
	text = _title


# The frame rate is shown so that play tests can report it (#11).
func _process(_delta: float) -> void:
	text = "%s   %d FPS" % [_title, Engine.get_frames_per_second()]
