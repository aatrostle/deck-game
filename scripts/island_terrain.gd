extends Node3D

const HEIGHTMAP_PATH := "res://assets/terrain/island/heightmap.r16"
const METADATA_PATH := "res://assets/terrain/island/metadata.json"

var is_loaded := false


func _ready() -> void:
	_load_heightfield()


func _load_heightfield() -> void:
	if not FileAccess.file_exists(METADATA_PATH) or not FileAccess.file_exists(HEIGHTMAP_PATH):
		push_error("Island heightmap is missing. Run tools/island_terrain/generate.py with --output-dir assets/terrain/island.")
		return

	var metadata_variant: Variant = JSON.parse_string(FileAccess.get_file_as_string(METADATA_PATH))
	if not metadata_variant is Dictionary:
		push_error("Island heightmap metadata is not a valid JSON object.")
		return

	var metadata: Dictionary = metadata_variant
	var dimensions: Dictionary = metadata.get("dimensions", {})
	var world_dimensions: Dictionary = metadata.get("horizontal_world_size_m", {})
	var width := int(dimensions.get("width", 0))
	var depth := int(dimensions.get("height", 0))
	var world_size := float(world_dimensions.get("x", 0.0))
	var vertical_range := float(metadata.get("vertical_range_m", 0.0))
	var sea_level := float(metadata.get("sea_level_normalized", 0.0))

	if width < 3 or depth < 3 or world_size <= 0.0 or vertical_range <= 0.0:
		push_error("Island heightmap metadata contains invalid dimensions or scale.")
		return

	var bytes := FileAccess.get_file_as_bytes(HEIGHTMAP_PATH)
	if bytes.size() != width * depth * 2:
		push_error("Island R16 byte count does not match its metadata dimensions.")
		return

	var heights := PackedFloat32Array()
	heights.resize(width * depth)
	for index in range(width * depth):
		var byte_offset := index * 2
		var sample_value := bytes[byte_offset] | (bytes[byte_offset + 1] << 8)
		var sample := float(sample_value) / 65535.0
		heights[index] = (sample - sea_level) * vertical_range

	_build_mesh(width, depth, world_size, heights)
	_build_collision(width, depth, world_size, heights)

	var player := get_parent().get_node_or_null("Player") as CharacterBody3D
	if player != null:
		var center_index := int(depth / 2) * width + int(width / 2)
		player.position.y = heights[center_index] + 1.5

	is_loaded = true


func _build_mesh(width: int, depth: int, world_size: float, heights: PackedFloat32Array) -> void:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	vertices.resize(width * depth)
	normals.resize(width * depth)
	colors.resize(width * depth)
	uvs.resize(width * depth)

	var spacing := world_size / float(width - 1)
	for z in range(depth):
		for x in range(width):
			var index := z * width + x
			var height := heights[index]
			var left := heights[z * width + maxi(x - 1, 0)]
			var right := heights[z * width + mini(x + 1, width - 1)]
			var back := heights[maxi(z - 1, 0) * width + x]
			var forward := heights[mini(z + 1, depth - 1) * width + x]
			var dx := (right - left) / (spacing * (2.0 if x > 0 and x < width - 1 else 1.0))
			var dz := (forward - back) / (spacing * (2.0 if z > 0 and z < depth - 1 else 1.0))

			vertices[index] = Vector3((float(x) / float(width - 1) - 0.5) * world_size, height, (float(z) / float(depth - 1) - 0.5) * world_size)
			normals[index] = Vector3(-dx, 1.0, -dz).normalized()
			colors[index] = _terrain_color(height)
			uvs[index] = Vector2(float(x) / float(width - 1), float(z) / float(depth - 1))

	for z in range(depth - 1):
		for x in range(width - 1):
			var a := z * width + x
			var b := a + 1
			var c := a + width
			var d := c + 1
			# Counter-clockwise winding when viewed from above.
			indices.append(a)
			indices.append(c)
			indices.append(b)
			indices.append(b)
			indices.append(c)
			indices.append(d)

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	$Mesh.mesh = mesh
	$Mesh.material_override = material


func _build_collision(width: int, depth: int, world_size: float, heights: PackedFloat32Array) -> void:
	# HeightMapShape3D samples are spaced one unit apart. Uniformly scale the
	# collision shape to match the mesh, and pre-scale heights to preserve Y.
	var spacing := world_size / float(width - 1)
	var collision_heights := PackedFloat32Array()
	collision_heights.resize(heights.size())
	for index in range(heights.size()):
		collision_heights[index] = heights[index] / spacing

	var height_shape := HeightMapShape3D.new()
	height_shape.map_width = width
	height_shape.map_depth = depth
	height_shape.map_data = collision_heights
	var collision_node := $Collision/CollisionShape as CollisionShape3D
	collision_node.scale = Vector3.ONE * spacing
	collision_node.shape = height_shape


func _terrain_color(height: float) -> Color:
	if height <= 0.02:
		return Color(0.10, 0.28, 0.42)
	if height < 0.9:
		return Color(0.82, 0.75, 0.55)
	if height < 3.0:
		return Color(0.35, 0.55, 0.31)
	if height < 6.0:
		return Color(0.25, 0.43, 0.29)
	return Color(0.55, 0.54, 0.50)
