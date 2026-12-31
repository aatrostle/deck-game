class_name SplitScreen
extends Control

## One SubViewport per player, all looking at the same world.


## Screen rectangles for each player, as decided in docs/engine-requirements.md.
static func layout(count: int, area: Vector2) -> Array[Rect2]:
	var half := area / 2.0
	match count:
		1:
			return [Rect2(Vector2.ZERO, area)]
		2:
			return [Rect2(0, 0, area.x, half.y), Rect2(0, half.y, area.x, half.y)]
		3:
			return [Rect2(0, 0, area.x, half.y), Rect2(0, half.y, half.x, half.y),
				Rect2(half.x, half.y, half.x, half.y)]
		_:
			return [Rect2(Vector2.ZERO, half), Rect2(Vector2(half.x, 0), half),
				Rect2(Vector2(0, half.y), half), Rect2(half, half)]


var views: Array[SubViewportContainer] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	resized.connect(_arrange)


## Adds a view and returns its viewport.
func add_view() -> SubViewport:
	var container := SubViewportContainer.new()
	container.stretch = true
	var viewport := SubViewport.new()
	viewport.msaa_3d = Viewport.MSAA_DISABLED
	container.add_child(viewport)
	add_child(container)
	views.append(container)
	_arrange()
	return viewport


func _arrange() -> void:
	if views.is_empty():
		return
	var rects := layout(views.size(), size)
	for i in views.size():
		views[i].position = rects[i].position + Vector2.ONE
		views[i].size = rects[i].size - Vector2.ONE * 2.0
