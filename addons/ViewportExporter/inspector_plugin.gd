@tool
extends EditorInspectorPlugin

const META_DIR := "export_dir"
const META_NAME := "export_name"

func _can_handle(object: Object) -> bool:
	return object is SubViewport

func _parse_begin(object: Object) -> void:
	var root := VBoxContainer.new()

	# --- Category header ---
	var theme := EditorInterface.get_editor_theme()
	var header := PanelContainer.new()
	if theme.has_stylebox("bg", "EditorInspectorCategory"):
		header.add_theme_stylebox_override("panel", theme.get_stylebox("bg", "EditorInspectorCategory"))
	var title := Label.new()
	title.text = "Image Export"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if theme.has_font("bold", "EditorFonts"):
		title.add_theme_font_override("font", theme.get_font("bold", "EditorFonts"))
	header.add_child(title)
	root.add_child(header)

	# --- Folder row: LineEdit + browse button ---
	var dir_row := HBoxContainer.new()
	var dir_label := Label.new()
	dir_label.text = "Folder"
	dir_label.custom_minimum_size.x = 80
	var dir_edit := LineEdit.new()
	dir_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dir_edit.text = object.get_meta(META_DIR, "res://exports")
	dir_edit.text_changed.connect(func(t: String): object.set_meta(META_DIR, t))
	var browse := Button.new()
	browse.text = "..."
	dir_row.add_child(dir_label)
	dir_row.add_child(dir_edit)
	dir_row.add_child(browse)
	root.add_child(dir_row)

	# Folder picker dialog
	var dialog := EditorFileDialog.new()
	dialog.file_mode = EditorFileDialog.FILE_MODE_OPEN_DIR
	dialog.access = EditorFileDialog.ACCESS_RESOURCES
	dialog.dir_selected.connect(func(path: String):
		path = ProjectSettings.localize_path(path)  # C:/.../game_name/exports -> res://exports
		dir_edit.text = path
		object.set_meta(META_DIR, path))
	root.add_child(dialog)
	browse.pressed.connect(func():
		dialog.current_dir = dir_edit.text
		dialog.popup_file_dialog())

	# --- File name row ---
	var name_row := HBoxContainer.new()
	var name_label := Label.new()
	name_label.text = "File name"
	name_label.custom_minimum_size.x = 80
	var name_edit := LineEdit.new()
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.text = object.get_meta(META_NAME, "image")
	name_edit.placeholder_text = "image (no extension)"
	name_edit.text_changed.connect(func(t: String): object.set_meta(META_NAME, t))
	name_row.add_child(name_label)
	name_row.add_child(name_edit)
	root.add_child(name_row)

	# --- Export button ---
	var button := Button.new()
	button.text = "Export Image"
	button.pressed.connect(func(): _export(object, dir_edit.text, name_edit.text))
	root.add_child(button)

	add_custom_control(root)

func _export(object: Object, dir_path: String, file_name: String) -> void:
	if file_name.strip_edges().is_empty():
		push_warning("Image Export: file name is empty.")
		return

	var image := await _get_image(object)
	if image == null:
		push_warning("Image Export: no image to export.")
		return

	var abs_dir := ProjectSettings.globalize_path(dir_path)
	DirAccess.make_dir_recursive_absolute(abs_dir)
	var full_path := abs_dir.path_join(file_name.get_basename() + ".png")

	var err := image.save_png(full_path)
	if err != OK:
		push_error("Image Export failed: %s" % error_string(err))
		return

	print("Exported to: ", full_path)
	if dir_path.begins_with("res://"):
		EditorInterface.get_resource_filesystem().scan()  # refresh FileSystem dock

func _get_image(object: Object) -> Image:
	var viewport := object as SubViewport
	if viewport == null:
		return null

	# Force one fresh render even if viewport aint updating
	var old_mode := viewport.render_target_update_mode
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw

	var image := viewport.get_texture().get_image()
	viewport.render_target_update_mode = old_mode
	return image
