@tool
extends EditorImportPlugin


func _get_recognized_extensions() -> PackedStringArray:
	return PackedStringArray(["pdf"])


func _get_importer_name() -> String:
	return "pdf_importer"


func _get_resource_type():
	return "PackedScene"


func _get_visible_name() -> String:
	return "PDF Scene"


func _get_save_extension() -> String:
	return "scn"


func _get_preset_count() -> int:
	return 1


func _get_preset_name(preset_index: int) -> String:
	return "PDF"


func _get_import_options(path, preset_index):
	return [{"name": "my_option", "default_value": false}]


func _import(source_file, save_path, options, platform_variants, gen_files):
	var file = FileAccess.open(source_file, FileAccess.READ)
	if file == null:
		return FileAccess.get_open_error()
	
	var header_node = Node.new()
	header_node.name = source_file.get_file().get_basename()
	
	var filename = save_path + "." + _get_save_extension()
	print(save_path)
	
	var packed_scene: PackedScene = PackedScene.new()
	packed_scene.pack(header_node)
	return ResourceSaver.save(packed_scene, filename)
