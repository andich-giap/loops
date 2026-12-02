@tool
extends EditorPlugin


const RECOGNIZED_FILE_EXTENTIONS_PATH: String = "docks/filesystem/other_file_extensions"
var pdf_import_plugin: EditorImportPlugin


func _enter_tree() -> void:
	pdf_import_plugin = (preload("uid://bx2eu4qd73dcd") as Script).new()
	add_import_plugin(pdf_import_plugin)
	var editor_settings: EditorSettings = EditorInterface.get_editor_settings()
	var file_extentions: String = editor_settings.get_setting(RECOGNIZED_FILE_EXTENTIONS_PATH)
	if not file_extentions.contains("pdf"):
		var extension: String = "pdf"
		if not file_extentions.length() == 0:
			extension = "," + extension
		file_extentions = file_extentions + extension
		editor_settings.set_setting(RECOGNIZED_FILE_EXTENTIONS_PATH, file_extentions)


func _exit_tree() -> void:
	remove_import_plugin(pdf_import_plugin)
	pdf_import_plugin = null
	var editor_settings: EditorSettings = EditorInterface.get_editor_settings()
	var file_extentions: String = editor_settings.get_setting(RECOGNIZED_FILE_EXTENTIONS_PATH)
	if file_extentions.contains("pdf"):
		file_extentions = file_extentions.replace("pdf", "")
		file_extentions = file_extentions.replace(",,", ",")
		if file_extentions.right(1) == ",":
			file_extentions[-1] = ""
		editor_settings.set_setting(RECOGNIZED_FILE_EXTENTIONS_PATH, file_extentions)
