extends SceneTree

const HEIGHTMAP_PATH := "res://assets/terrain/island/heightmap.r16"
const METADATA_PATH := "res://assets/terrain/island/metadata.json"
const IMPORTER_SCENE := "res://addons/terrain_3d/tools/importer.tscn"
const DATA_DIRECTORY := "res://assets/terrain/island/data"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if not FileAccess.file_exists(HEIGHTMAP_PATH) or not FileAccess.file_exists(METADATA_PATH):
		_fail("Generated R16 heightmap or metadata is missing.")
		return

	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(METADATA_PATH))
	if not parsed is Dictionary:
		_fail("Terrain metadata is not a valid JSON object.")
		return

	var metadata: Dictionary = parsed
	var dimensions: Dictionary = metadata.get("dimensions", {})
	var world_size: Dictionary = metadata.get("horizontal_world_size_m", {})
	var width := int(dimensions.get("width", 0))
	var height := int(dimensions.get("height", 0))
	var horizontal_size := float(world_size.get("x", 0.0))
	var vertical_range := float(metadata.get("vertical_range_m", 0.0))
	var sea_level := float(metadata.get("sea_level_normalized", 0.0))

	if width < 3 or height < 3 or horizontal_size <= 0.0 or vertical_range <= 0.0:
		_fail("Terrain metadata contains invalid dimensions or scale.")
		return

	var absolute_data_path := ProjectSettings.globalize_path(DATA_DIRECTORY)
	var directory_error := DirAccess.make_dir_recursive_absolute(absolute_data_path)
	if directory_error != OK:
		_fail("Could not create Terrain3D data directory: " + error_string(directory_error))
		return

	# Remove regions left by an earlier import, so they cannot linger in a local checkout.
	for file_name in DirAccess.get_files_at(DATA_DIRECTORY):
		if file_name.begins_with("terrain3d") and file_name.ends_with(".res"):
			DirAccess.remove_absolute(absolute_data_path.path_join(file_name))

	var importer: Terrain3D = load(IMPORTER_SCENE).instantiate() as Terrain3D
	if importer == null:
		_fail("Could not instantiate the pinned Terrain3D importer scene.")
		return

	root.add_child(importer)
	await process_frame

	importer.set("height_file_name", ProjectSettings.globalize_path(HEIGHTMAP_PATH))
	importer.set("r16_size", Vector2i(width, height))
	importer.set("r16_range", Vector2(0.0, 1.0))
	importer.set("height_scale", vertical_range)
	importer.set("height_offset", -sea_level * vertical_range)
	importer.set("vertex_spacing", horizontal_size / float(width - 1))
	importer.set("destination_directory", DATA_DIRECTORY)

	importer.call("start_import")
	importer.call("save_data")

	var region_file := absolute_data_path.path_join("terrain3d_00_00.res")
	if not FileAccess.file_exists(region_file):
		_fail("Terrain3D importer did not save the expected region file.")
		return

	# A heightmap even one sample wider than a region spills into extra regions,
	# which fill with flat land at sea level and show up as a square around the island.
	var region_count: int = importer.data.get_region_locations().size()
	if region_count != 1:
		_fail("Expected exactly one terrain region, got %d. Check the heightmap size." % region_count)
		return

	print("TERRAIN3D_IMPORT_PASSED")
	quit(0)


func _fail(message: String) -> void:
	printerr("TERRAIN3D_IMPORT_FAILED: " + message)
	quit(1)
