@tool
extends EditorImportPlugin


const STREAM_START: PackedByteArray = [115, 116, 114, 101, 97, 109, 10] ## "stream\n".
const STREAM_END: PackedByteArray = [101, 110, 100, 115, 116, 114, 101, 97, 109, 10] ## "endstream\n".

const CHAR_NULL: int = 0
const CHAR_HT: int = 9 ## Horizontal tab.
const CHAR_LF: int = 10 ## Line feed i.e. \n.
const CHAR_FF: int = 12 ## Form feed.
const CHAR_CR: int = 13 ## Carriage return i.e. \r.
const CHAR_SP: int = 32 ## Space. 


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


func _import(source_file, save_path, options, platform_variants, gen_files) -> Error:
	var raw_bytes: PackedByteArray = FileAccess.get_file_as_bytes(source_file)
	if raw_bytes.is_empty():
		return FileAccess.get_open_error()
	var read_index: int = 0
	
	var file_node = Node.new()
	file_node.name = source_file.get_file().get_basename().to_snake_case().to_pascal_case()
	
	var byte: int = CHAR_NULL
	var string_bytes: PackedByteArray
	var bytes_builder: PackedByteArray
	var string_builder: String
	
	string_bytes = get_bytes_line(raw_bytes, read_index)
	read_index += string_bytes.size()
	
	var header_node: Node = Node.new()
	header_node.name = "Header " + string_bytes.get_string_from_utf8().strip_edges()
	file_node.add_child(header_node)
	header_node.owner = file_node
	
	string_bytes = get_bytes_line(raw_bytes, read_index)
	read_index += string_bytes.size()
	
	string_bytes.clear()
	string_builder = ""
	byte = CHAR_NULL
	
	string_bytes = get_bytes_line(raw_bytes, read_index)
	read_index += string_bytes.size()
	while is_obj(string_bytes):
		var object: PDFObject = PDFObject.new()
		read_index = handle_obj(object, raw_bytes, read_index - string_bytes.size())
		
		string_bytes = get_bytes_line(raw_bytes, read_index)
		read_index += string_bytes.size()
		assert(string_bytes.get_string_from_ascii().strip_edges() == "endobj")
		string_bytes = get_bytes_line(raw_bytes, read_index)
		read_index += string_bytes.size()
		print(object)
	
	
	
	var filename = save_path + "." + _get_save_extension()
	var packed_scene: PackedScene = PackedScene.new()
	packed_scene.pack(file_node)
	return ResourceSaver.save(packed_scene, filename)


## Return the current read position.
func handle_obj(object: PDFObject, bytes_file: PackedByteArray, from: int) -> int:
	var read_index: int = from
	var string_bytes: PackedByteArray = get_bytes_line(bytes_file, read_index)
	read_index += string_bytes.size()
	var bytes_builder: PackedByteArray
	var string_line: String
	
	object.id = string_bytes.get_string_from_utf8().replace(" obj", "")
	
	string_bytes = get_bytes_line(bytes_file, read_index)
	read_index += string_bytes.size()
	string_line = string_bytes.get_string_from_ascii()
	if string_line.begins_with("<<") and string_line.strip_edges().ends_with(">>"):
		string_line = string_line.remove_chars("<>")
		var properties_strings: PackedStringArray = string_line.split("/")
		for property_string: String in properties_strings:
			if property_string == "Filter":
				object.filter = properties_strings[properties_strings.rfind(property_string) + 1]
			if not property_string or not property_string.contains(" "):
				continue
			var property_name: StringName = property_string.get_slice(" ", 0)
			var property_value: String = property_string.replace(property_name + " ", "")
			object.properties[property_name] = property_value
	elif string_line.begins_with("<<"):
		string_line.strip_edges()
		while not string_line.ends_with(">>"):
			string_bytes = get_bytes_line(bytes_file, read_index)
			read_index += string_bytes.size()
			string_line = string_line + string_bytes.get_string_from_ascii().strip_edges()
		string_line = string_line.remove_chars("<>")
		var properties_strings: PackedStringArray = string_line.split("/")
		for property_string: String in properties_strings:
			if property_string == "Filter":
				object.filter = properties_strings[properties_strings.rfind(property_string) + 1]
			if not property_string or not property_string.contains(" "):
				continue
			var property_name: StringName = property_string.get_slice(" ", 0)
			var property_value: String = property_string.replace(property_name + " ", "")
			object.properties[property_name] = property_value
	else:
		object.properties[""] = string_bytes.get_string_from_ascii()
	
	string_bytes = get_bytes_line(bytes_file, read_index)
	if string_bytes.get_string_from_ascii().strip_edges() == "endobj":
		return read_index
	
	read_index += string_bytes.size()
	
	assert(string_bytes.get_string_from_ascii().strip_edges() == "stream")
	
	while read_index < bytes_file.size():
		string_bytes = get_bytes_line(bytes_file, read_index)
		read_index += string_bytes.size()
		if string_bytes.get_string_from_ascii().strip_edges() == "endstream":
			break
		bytes_builder.append_array(string_bytes)
	
	if bytes_builder.size() > 0 and bytes_builder[-1] == CHAR_LF:
		bytes_builder.resize(bytes_builder.size() - 1)
	if bytes_builder.size() > 0 and bytes_builder[-1] == CHAR_CR:
		bytes_builder.resize(bytes_builder.size() - 1)
	
	var decompressed: PackedByteArray = bytes_builder.decompress_dynamic(-1, FileAccess.COMPRESSION_DEFLATE)
	if decompressed.is_empty():
		push_error("Decompression failed.")
		return Error.ERR_FILE_CANT_READ
	object.streams.append(decompressed.get_string_from_ascii())
	return read_index


func is_obj(bytes_line: PackedByteArray) -> bool:
	return bytes_line.get_string_from_utf8().strip_edges().ends_with(" obj")


func get_bytes_line(bytes: PackedByteArray, from: int = 0) -> PackedByteArray:
	var bytes_line: PackedByteArray
	var i: int = from
	while i < bytes.size():
		var character: int = bytes[i]
		bytes_line.append(character)
		i += 1
		if character == CHAR_LF:
			break
		if character == CHAR_CR:
			if i < bytes.size() and bytes[i] == CHAR_LF:
				bytes_line.append(bytes[i])
			break
	return bytes_line




class PDFObject:
	var id: StringName
	var properties: Dictionary[StringName, String]
	var filter: StringName
	var streams: Array[String]
	
	
	func _to_string() -> String:
		var result = "PDFObject\n"
		result = result + "\tid: %s\tfilter %s\n\tproperties:\n" % [id, filter]
		for property: StringName in properties.keys():
			result = result + "\t\t%s: %s\n" % [property, properties[property]]
		return result
