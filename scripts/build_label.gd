extends Label


func _ready() -> void:
	var build := "dev"
	if FileAccess.file_exists("res://build.txt"):
		build = FileAccess.get_file_as_string("res://build.txt").strip_edges()
	text = "deck-game build %s" % build
