@tool
extends EditorInspectorPlugin

const FORMATS := ["PNG", "JPG", "WebP"]
const EXTENSIONS := ["png", "jpg", "webp"]
const MAX_SIZE := 8192

# Metadata keys (settings are stored on the SubViewport node)
const META := {
	dir = "vpexport_dir",
	name = "vpexport_name",
	format = "vpexport_format",
	quality = "vpexport_quality",
	override = "vpexport_override",
	width = "vpexport_width",
	height = "vpexport_height",
	increment = "vpexport_increment",
}

func _can_handle(object: Object) -> bool:
	return object is SubViewport

func _parse_begin(object: Object) -> void:
	var viewport := object as SubViewport
	var root := VBoxContainer.new()

	root.add_child(_make_header("Image Export"))

	# --- Folder + browse button ---
	var dir_edit := LineEdit.new()
	dir_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dir_edit.text = object.get_meta(META.dir, "res://exports")
	dir_edit.text_changed.connect(func(t: String): object.set_meta(META.dir, t))
	var browse := Button.new()
	browse.text = "..."
	var dir_box := HBoxContainer.new()
	dir_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dir_box.add_child(dir_edit)
	dir_box.add_child(browse)
	root.add_child(_row("Folder", dir_box))

	var dialog := EditorFileDialog.new()
	dialog.file_mode = EditorFileDialog.FILE_MODE_OPEN_DIR
	dialog.access = EditorFileDialog.ACCESS_RESOURCES
	dialog.dir_selected.connect(func(path: String):
		path = ProjectSettings.localize_path(path)
		dir_edit.text = path
		object.set_meta(META.dir, path))
	root.add_child(dialog)
	browse.pressed.connect(func():
		dialog.current_dir = dir_edit.text
		dialog.popup_file_dialog())

	# --- File name ---
	var name_edit := LineEdit.new()
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.placeholder_text = "image (no extension)"
	name_edit.text = object.get_meta(META.name, "image")
	name_edit.text_changed.connect(func(t: String): object.set_meta(META.name, t))
	root.add_child(_row("File name", name_edit))

	# --- Format ---
	var format_option := OptionButton.new()
	format_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for f in FORMATS:
		format_option.add_item(f)
	format_option.selected = object.get_meta(META.format, 0)
	root.add_child(_row("Format", format_option))

	# --- Quality (JPG / WebP only) ---
	var quality_spin := _make_spin(1, 100, object.get_meta(META.quality, 90))
	quality_spin.value_changed.connect(func(v: float): object.set_meta(META.quality, int(v)))
	var quality_row := _row("Quality", quality_spin)
	quality_row.visible = format_option.selected != 0
	root.add_child(quality_row)
	format_option.item_selected.connect(func(i: int):
		object.set_meta(META.format, i)
		quality_row.visible = i != 0)

	# --- Resolution override ---
	var override_check := CheckBox.new()
	override_check.text = "Override resolution"
	override_check.button_pressed = object.get_meta(META.override, false)
	root.add_child(override_check)

	var w_spin := _make_spin(1, MAX_SIZE, object.get_meta(META.width, viewport.size.x))
	var h_spin := _make_spin(1, MAX_SIZE, object.get_meta(META.height, viewport.size.y))
	w_spin.value_changed.connect(func(v: float): object.set_meta(META.width, int(v)))
	h_spin.value_changed.connect(func(v: float): object.set_meta(META.height, int(v)))
	var x_label := Label.new()
	x_label.text = "x"
	var size_box := HBoxContainer.new()
	size_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_box.add_child(w_spin)
	size_box.add_child(x_label)
	size_box.add_child(h_spin)
	var size_row := _row("Size", size_box)
	size_row.visible = override_check.button_pressed
	root.add_child(size_row)
	override_check.toggled.connect(func(on: bool):
		object.set_meta(META.override, on)
		size_row.visible = on)

	# --- Auto-increment ---
	var increment_check := CheckBox.new()
	increment_check.text = "Auto-increment file name (image_001, image_002...)"
	increment_check.button_pressed = object.get_meta(META.increment, false)
	increment_check.toggled.connect(func(on: bool): object.set_meta(META.increment, on))
	root.add_child(increment_check)

	# --- Export button ---
	var button := Button.new()
	button.text = "Export Image"
	button.pressed.connect(func(): _export(viewport))
	root.add_child(button)

	add_custom_control(root)

# ---------- UI helpers ----------

func _make_header(text: String) -> Control:
	var theme := EditorInterface.get_editor_theme()
	var header := PanelContainer.new()
	if theme.has_stylebox("bg", "EditorInspectorCategory"):
		header.add_theme_stylebox_override("panel", theme.get_stylebox("bg", "EditorInspectorCategory"))
	var title := Label.new()
	title.text = text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if theme.has_font("bold", "EditorFonts"):
		title.add_theme_font_override("font", theme.get_font("bold", "EditorFonts"))
	header.add_child(title)
	return header

func _row(label_text: String, control: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size.x = 80
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	row.add_child(control)
	return row

func _make_spin(min_v: int, max_v: int, value: int) -> SpinBox:
	var spin := SpinBox.new()
	spin.min_value = min_v
	spin.max_value = max_v
	spin.step = 1
	spin.value = value
	spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return spin

# ---------- Export logic ----------

func _export(viewport: SubViewport) -> void:
	var dir_path: String = viewport.get_meta(META.dir, "res://exports")
	var format_index: int = viewport.get_meta(META.format, 0)
	var quality: int = viewport.get_meta(META.quality, 90)
	var use_override: bool = viewport.get_meta(META.override, false)
	var increment: bool = viewport.get_meta(META.increment, false)

	# Clean up the file name and drop a typed extension if there is one
	var base: String = str(viewport.get_meta(META.name, "image")).strip_edges().validate_filename()
	if base.get_extension().to_lower() in ["png", "jpg", "jpeg", "webp"]:
		base = base.get_basename()
	if base.is_empty():
		push_warning("Image Export: file name is empty.")
		return

	var target_size := Vector2i(
		viewport.get_meta(META.width, viewport.size.x),
		viewport.get_meta(META.height, viewport.size.y))

	var image := await _render(viewport, use_override, target_size)
	if image == null:
		push_warning("Image Export: no image to export.")
		return

	var abs_dir := ProjectSettings.globalize_path(dir_path)
	DirAccess.make_dir_recursive_absolute(abs_dir)

	var ext: String = EXTENSIONS[format_index]
	var full_path := _next_path(abs_dir, base, ext) if increment else abs_dir.path_join("%s.%s" % [base, ext])

	var err := OK
	match format_index:
		0:
			err = image.save_png(full_path)
		1:
			image.convert(Image.FORMAT_RGB8)  # JPG has no alpha loool (its over)
			err = image.save_jpg(full_path, quality / 100.0)
		2:
			err = image.save_webp(full_path, quality < 100, quality / 100.0)

	if err != OK:
		push_error("Image Export failed: %s" % error_string(err))
		return

	print("Exported to: ", full_path)
	if dir_path.begins_with("res://"):
		EditorInterface.get_resource_filesystem().scan()

func _render(viewport: SubViewport, use_override: bool, target_size: Vector2i) -> Image:
	var old_size := viewport.size
	var old_mode := viewport.render_target_update_mode

	if use_override:
		viewport.size = target_size
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

	await RenderingServer.frame_post_draw
	if use_override:
		await RenderingServer.frame_post_draw  # extra frame after a resize

	if not is_instance_valid(viewport):
		return null

	var image := viewport.get_texture().get_image()
	viewport.size = old_size
	viewport.render_target_update_mode = old_mode
	return image

func _next_path(dir: String, base: String, ext: String) -> String:
	var i := 1
	var path := dir.path_join("%s_%03d.%s" % [base, i, ext])
	while FileAccess.file_exists(path):
		i += 1
		path = dir.path_join("%s_%03d.%s" % [base, i, ext])
	return path
