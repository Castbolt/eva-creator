class_name EvaTranslatableTag
extends PanelContainer
## Inline badge marking a translatable field (spec §15.18.6): Normal (`EN`, BORDER_SUBTLE) or
## Missing (`DE · MISSING`, TEXT_WARN), plus a static icon-less variant (`SOURCE`, §15.18.5).

const TAG_HEIGHT: float = 16.0
const PAD_X: int = 4
const GAP_PX: int = 4

var _icon: TextureRect = null
var _label: Label = null
var _box: StyleBoxFlat = null
var _show_icon: bool = true
var _is_static: bool = false
var _static_msgid: String = ""
var _active_code: String = ""
var _active_label: String = ""
var _source_code: String = ""
var _source_label: String = ""
var _missing: bool = false


func _init(show_icon: bool = true) -> void:
	_show_icon = show_icon
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	custom_minimum_size = Vector2(0.0, TAG_HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	_box = EvaEditorTheme.make_flat_box(
		Color.TRANSPARENT,
		EvaEditorTheme.BORDER_SUBTLE,
		1,
		0,
		PAD_X,
		0,
	)
	_box.draw_center = false
	add_theme_stylebox_override("panel", _box)

	var row: HBoxContainer = HBoxContainer.new()
	row.name = "TagRow"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", GAP_PX)
	add_child(row)

	if _show_icon:
		_icon = TextureRect.new()
		_icon.name = "TagIcon"
		_icon.texture = EvaEditorTheme.icon("languages")
		_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_icon.custom_minimum_size = Vector2(
			float(EvaEditorTheme.ICON_SIZE_NODE_MARKER),
			float(EvaEditorTheme.ICON_SIZE_NODE_MARKER),
		)
		_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_icon.modulate = EvaEditorTheme.TEXT_MUTED
		row.add_child(_icon)

	_label = Label.new()
	_label.name = "TagLabel"
	_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_override("font", EvaEditorTheme.caps_font())
	_label.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_CAPS)
	_label.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	row.add_child(_label)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_refresh_visual()


func configure(
	active_code: String,
	active_label: String,
	is_missing: bool,
	source_code: String = "",
	source_label: String = "",
) -> void:
	_is_static = false
	_active_code = active_code
	_active_label = active_label
	_missing = is_missing
	_source_code = source_code
	_source_label = source_label
	_refresh_visual()


func configure_static(text_msgid: String) -> void:
	_is_static = true
	_static_msgid = text_msgid
	_missing = false
	_refresh_visual()


func get_label() -> Label:
	return _label


func get_border_color() -> Color:
	return _box.border_color if _box != null else Color.TRANSPARENT


func is_missing_state() -> bool:
	return _missing


func _refresh_visual() -> void:
	if _label == null or _box == null:
		return
	if _is_static:
		_box.border_color = EvaEditorTheme.BORDER_SUBTLE
		_label.text = tr(_static_msgid)
		_label.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
		if _icon != null:
			_icon.modulate = EvaEditorTheme.TEXT_MUTED
		tooltip_text = ""
		return

	var code_upper: String = _active_code.to_upper()
	var act_disp: String = _active_label if not _active_label.is_empty() else code_upper
	if _missing:
		_box.border_color = EvaEditorTheme.TEXT_WARN
		_label.text = "%s · %s" % [code_upper, tr("MISSING")]
		_label.add_theme_color_override("font_color", EvaEditorTheme.TEXT_WARN)
		if _icon != null:
			_icon.modulate = EvaEditorTheme.TEXT_WARN
		var src_upper: String = _source_code.to_upper()
		var src_disp: String = _source_label if not _source_label.is_empty() else src_upper
		tooltip_text = (
			tr(
				"Missing %s (%s) translation.\nThe %s (%s) source text is shown as a placeholder and is used in previews, the simulator and exports."
			)
			% [act_disp, code_upper, src_disp, src_upper]
		)
	else:
		_box.border_color = EvaEditorTheme.BORDER_SUBTLE
		_label.text = code_upper
		_label.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
		if _icon != null:
			_icon.modulate = EvaEditorTheme.TEXT_MUTED
		tooltip_text = (
			tr("Translatable · %s (%s)\nCtrl+L: change language") % [act_disp, code_upper]
		)
