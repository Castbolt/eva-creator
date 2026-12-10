class_name EvaAboutDialog
extends AcceptDialog
## Help → About Eva Creator.

signal version_info_copied()

const REPO_URL: String = "https://github.com/Castbolt/eva-creator"
const REPO_LABEL: String = "github.com/Castbolt/eva-creator"
const APP_ICON_PATH: String = "res://assets/icon/eva-creator.svg"
const ACTION_COPY: StringName = &"copy_version"
const CONTENT_WIDTH: int = 480
const KEY_COL_W: int = 96
const ROW_H: int = 32
const FOOTER_H: int = 56
const COPIED_FEEDBACK_SEC: float = 1.5

var _app_icon: TextureRect = null
var _meta_table: PanelContainer = null
var _meta_row_count: int = 0
var _version_val: Label = null
var _engine_val: Label = null
var _platform_val: Label = null
var _repo_link: Button = null
var _copy_btn: Button = null
var _footer_bar: HBoxContainer = null
var _footer_stylebox: StyleBoxFlat = null
var _copied_timer: Timer = null
var _copied_active: bool = false
var _fit: EvaDialogFit = null


func _init() -> void:
	name = "AboutDialog"
	title = "About Eva Creator"
	ok_button_text = "Close"
	exclusive = true
	transient = true


func _ready() -> void:
	add_theme_stylebox_override(
		"panel",
		EvaEditorTheme.make_flat_box(EvaEditorTheme.SURFACE, Color.TRANSPARENT, 0, 0, 0, 0),
	)
	add_theme_constant_override("buttons_separation", 0)
	var ok_btn: Button = get_ok_button()
	ok_btn.focus_mode = Control.FOCUS_ALL
	ok_btn.theme_type_variation = EvaEditorTheme.VAR_PRIMARY_BUTTON
	ok_btn.custom_minimum_size = Vector2(88.0, float(EvaEditorTheme.CONTROL_H))
	_copy_btn = add_button("Copy version info", false, String(ACTION_COPY))
	_copy_btn.name = "CopyVersionButton"
	_copy_btn.icon = EvaEditorTheme.icon("copy")
	_copy_btn.focus_mode = Control.FOCUS_ALL
	_copy_btn.custom_minimum_size = Vector2(0.0, float(EvaEditorTheme.CONTROL_H))
	var _cc: int = custom_action.connect(_on_custom_action)
	var _cp: int = about_to_popup.connect(_on_about_to_popup)
	var _cv: int = visibility_changed.connect(_on_visibility_changed)

	_copied_timer = Timer.new()
	_copied_timer.name = "CopiedFeedbackTimer"
	_copied_timer.one_shot = true
	_copied_timer.wait_time = COPIED_FEEDBACK_SEC
	var _ct: int = _copied_timer.timeout.connect(_on_copied_timeout)
	add_child(_copied_timer)

	_build()
	# Wrapped labels make the pre-layout minimum height huge; keep the dialog at its content.
	_fit = EvaDialogFit.attach(self, CONTENT_WIDTH)


## Plain-text version line, e.g. "Eva Creator 0.4.0 / Godot 4.7.2.stable / Linux / GL Compatibility".
static func version_info() -> String:
	return "Eva Creator %s / Godot %s / %s / %s" % [
		EditorMain.APP_VERSION,
		_godot_version(),
		OS.get_name(),
		_renderer_name(),
	]


func get_app_icon() -> TextureRect:
	return _app_icon


func get_metadata_table() -> PanelContainer:
	return _meta_table


func get_metadata_row_count() -> int:
	return _meta_row_count


func get_footer_bar() -> HBoxContainer:
	return _footer_bar


func get_footer_stylebox() -> StyleBoxFlat:
	return _footer_stylebox


func get_copy_button() -> Button:
	return _copy_btn


func get_repo_link() -> Button:
	return _repo_link


func get_fit() -> EvaDialogFit:
	return _fit


func get_copied_feedback_text() -> String:
	return _copy_btn.tooltip_text if _copy_btn != null else ""


func is_copied_feedback_active() -> bool:
	return _copied_active


func get_focus_order() -> Array[Control]:
	var order: Array[Control] = []
	for ctrl: Control in [_repo_link, _copy_btn, get_ok_button()]:
		if ctrl != null and ctrl.visible:
			order.append(ctrl)
	return order


func get_text_content() -> String:
	var parts: Array[String] = []
	_collect_text(self, parts)
	return "\n".join(PackedStringArray(parts))


func _collect_text(node: Node, parts: Array[String]) -> void:
	if node is Label:
		parts.append((node as Label).text)
	elif node is Button:
		parts.append((node as Button).text)
	for child: Node in node.get_children():
		_collect_text(child, parts)


func _build() -> void:
	var body_margin: MarginContainer = MarginContainer.new()
	body_margin.name = "BodyMargin"
	body_margin.add_theme_constant_override("margin_left", EvaEditorTheme.SP_24)
	body_margin.add_theme_constant_override("margin_right", EvaEditorTheme.SP_24)
	body_margin.add_theme_constant_override("margin_top", EvaEditorTheme.SP_24)
	body_margin.add_theme_constant_override("margin_bottom", EvaEditorTheme.SP_24)
	add_child(body_margin)

	var body: VBoxContainer = VBoxContainer.new()
	body.name = "BodyVBox"
	body.add_theme_constant_override("separation", EvaEditorTheme.SP_16)
	body.custom_minimum_size = Vector2(float(CONTENT_WIDTH - EvaEditorTheme.SP_24 * 2), 0.0)
	body_margin.add_child(body)

	var header: HBoxContainer = HBoxContainer.new()
	header.name = "HeaderRow"
	header.add_theme_constant_override("separation", 20)
	body.add_child(header)

	_app_icon = TextureRect.new()
	_app_icon.name = "AppIcon"
	_app_icon.texture = load(APP_ICON_PATH) as Texture2D
	_app_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_app_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_app_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_app_icon.custom_minimum_size = Vector2(64.0, 64.0)
	_app_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_app_icon)

	var title_col: VBoxContainer = VBoxContainer.new()
	title_col.add_theme_constant_override("separation", EvaEditorTheme.SP_4)
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_child(title_col)

	var name_lbl: Label = Label.new()
	name_lbl.name = "AppNameLabel"
	name_lbl.text = "Eva Creator"
	name_lbl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	name_lbl.add_theme_font_override("font", EvaEditorTheme.bold_font())
	name_lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_TITLE)
	title_col.add_child(name_lbl)

	var desc: Label = Label.new()
	desc.name = "AppDescLabel"
	desc.text = "Visual scenario editor for branching visual novels."
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	title_col.add_child(desc)

	_build_metadata_table(body)
	_build_footer()
	_wire_focus_order()


func _build_metadata_table(parent: VBoxContainer) -> void:
	_meta_table = PanelContainer.new()
	_meta_table.name = "MetadataTable"
	_meta_table.add_theme_stylebox_override(
		"panel",
		EvaEditorTheme.make_flat_box(
			EvaEditorTheme.BG_BASE,
			EvaEditorTheme.BORDER_SUBTLE,
			1,
			EvaEditorTheme.RADIUS_PANEL,
			0,
			0,
		),
	)
	parent.add_child(_meta_table)

	var rows: VBoxContainer = VBoxContainer.new()
	rows.name = "MetadataRows"
	rows.add_theme_constant_override("separation", 0)
	_meta_table.add_child(rows)

	_meta_row_count = 0

	var ver_box: HBoxContainer = HBoxContainer.new()
	ver_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ver_box.add_theme_constant_override("separation", EvaEditorTheme.SP_8)
	_version_val = _make_value_label("VersionValue", EditorMain.APP_VERSION, true)
	ver_box.add_child(_version_val)
	if EditorMain.APP_VERSION.contains("-") or EditorMain.APP_VERSION.to_lower().contains("dev"):
		var dev_chip: PanelContainer = PanelContainer.new()
		dev_chip.name = "DevTag"
		dev_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dev_chip.add_theme_stylebox_override(
			"panel",
			EvaEditorTheme.make_chip_box(
				EvaEditorTheme.SURFACE_RAISED,
				EvaEditorTheme.BORDER_SUBTLE,
			),
		)
		var dev_lbl: Label = Label.new()
		dev_lbl.text = "DEV"
		dev_lbl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		dev_lbl.add_theme_font_override("font", EvaEditorTheme.caps_font())
		dev_lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_CAPS)
		dev_lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
		dev_chip.add_child(dev_lbl)
		ver_box.add_child(dev_chip)
	_add_meta_row(rows, "Version", ver_box, false)

	_engine_val = _make_value_label("EngineValue", "Godot %s" % _godot_version_short(), true)
	_add_meta_row(rows, "Engine", _engine_val, true)

	_platform_val = _make_value_label(
		"PlatformValue",
		"%s · %s" % [OS.get_name(), _renderer_name()],
		true,
	)
	_add_meta_row(rows, "Platform", _platform_val, true)

	var lic_val: Label = _make_value_label("LicenseValue", "MIT", false)
	_add_meta_row(rows, "License", lic_val, true)

	var fonts_val: Label = _make_value_label(
		"FontsValue",
		"IBM Plex, Archivo Black · SIL OFL 1.1",
		false,
	)
	_add_meta_row(rows, "Fonts", fonts_val, true)

	var icons_val: Label = _make_value_label("IconsValue", "Lucide · ISC", false)
	_add_meta_row(rows, "Icons", icons_val, true)

	if not REPO_URL.is_empty():
		var link: Button = Button.new()
		link.name = "RepoLink"
		link.text = REPO_LABEL
		link.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		link.icon = EvaEditorTheme.icon_sized("external-link", 12)
		link.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		link.theme_type_variation = EvaEditorTheme.VAR_LINK_BUTTON
		link.add_theme_color_override("font_color", EvaEditorTheme.ACCENT_HOVER)
		link.add_theme_color_override("icon_normal_color", EvaEditorTheme.ACCENT_HOVER)
		link.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_LABEL)
		link.focus_mode = Control.FOCUS_ALL
		link.alignment = HORIZONTAL_ALIGNMENT_LEFT
		link.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		link.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var _cl: int = link.pressed.connect(
			func() -> void:
				var err: Error = OS.shell_open(REPO_URL)
				if err != OK:
					push_warning("Could not open %s (%d)" % [REPO_URL, err]),
		)
		_repo_link = link
		_add_meta_row(rows, "Source", link, true)


func _add_meta_row(
	parent: VBoxContainer,
	key_text: String,
	value_ctrl: Control,
	add_top_sep: bool,
) -> void:
	if add_top_sep:
		var sep: HSeparator = HSeparator.new()
		sep.add_theme_constant_override("separation", 1)
		parent.add_child(sep)
	var pad: MarginContainer = MarginContainer.new()
	pad.custom_minimum_size = Vector2(0.0, float(ROW_H))
	pad.add_theme_constant_override("margin_left", EvaEditorTheme.SP_12)
	pad.add_theme_constant_override("margin_right", EvaEditorTheme.SP_12)
	pad.add_theme_constant_override("margin_top", EvaEditorTheme.SP_4)
	pad.add_theme_constant_override("margin_bottom", EvaEditorTheme.SP_4)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", EvaEditorTheme.SP_12)
	pad.add_child(row)

	var key_lbl: Label = Label.new()
	key_lbl.text = key_text
	key_lbl.custom_minimum_size = Vector2(float(KEY_COL_W), 0.0)
	key_lbl.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	key_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	key_lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_LABEL)
	key_lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	row.add_child(key_lbl)

	value_ctrl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(value_ctrl)
	parent.add_child(pad)
	_meta_row_count += 1


func _make_value_label(node_name: String, val_text: String, monospace: bool) -> Label:
	var lbl: Label = Label.new()
	lbl.name = node_name
	lbl.text = val_text
	lbl.tooltip_text = val_text
	lbl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.clip_text = true
	lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if monospace:
		lbl.add_theme_font_override("font", EvaEditorTheme.mono_font())
		lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_DATA)
	else:
		lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_LABEL)
	lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_PRIMARY)
	return lbl


func _build_footer() -> void:
	var ok_btn: Button = get_ok_button()
	var btn_box: HBoxContainer = ok_btn.get_parent() as HBoxContainer
	if btn_box == null:
		return
	for sib: Node in btn_box.get_children():
		if sib != ok_btn and sib != _copy_btn and sib is Control:
			var ctrl: Control = sib as Control
			ctrl.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			ctrl.custom_minimum_size = Vector2.ZERO

	_footer_bar = btn_box
	_footer_bar.custom_minimum_size = Vector2(0.0, float(FOOTER_H))
	_footer_bar.add_theme_constant_override("separation", 0)
	_footer_stylebox = EvaEditorTheme.make_flat_box(
		EvaEditorTheme.BG_BASE,
		Color.TRANSPARENT,
		0,
		EvaEditorTheme.RADIUS_PANEL,
		0,
		0,
	)
	_footer_stylebox.border_color = EvaEditorTheme.BG_DEEP
	_footer_stylebox.border_width_top = 1
	var _cdraw: int = _footer_bar.draw.connect(
		func() -> void:
			if _footer_bar != null and _footer_stylebox != null:
				_footer_bar.draw_style_box(_footer_stylebox, Rect2(Vector2.ZERO, _footer_bar.size)),
	)

	var left_pad: Control = Control.new()
	left_pad.name = "FooterLeftPad"
	left_pad.custom_minimum_size = Vector2(float(EvaEditorTheme.SP_24), 0.0)
	_footer_bar.add_child(left_pad)
	_footer_bar.move_child(left_pad, 0)

	var brand_row: HBoxContainer = HBoxContainer.new()
	brand_row.name = "BrandAnchor"
	brand_row.add_theme_constant_override("separation", EvaEditorTheme.SP_8)
	brand_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	brand_row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	brand_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_footer_bar.add_child(brand_row)
	_footer_bar.move_child(brand_row, 1)

	var brand_mark: TextureRect = TextureRect.new()
	brand_mark.name = "CastboltMark"
	brand_mark.texture = load(EvaEditorTheme.CASTBOLT_MARK_PATH) as Texture2D
	brand_mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	brand_mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	brand_mark.custom_minimum_size = Vector2(24.0, 24.0)
	brand_mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	brand_row.add_child(brand_mark)

	var brand_text: VBoxContainer = VBoxContainer.new()
	brand_text.add_theme_constant_override("separation", 0)
	brand_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	brand_row.add_child(brand_text)

	var wordmark: Label = Label.new()
	wordmark.name = "CastboltWordmark"
	wordmark.text = "CASTBOLT"
	wordmark.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	wordmark.add_theme_font_override("font", EvaEditorTheme.brand_font())
	wordmark.add_theme_font_size_override("font_size", 14)
	wordmark.add_theme_color_override("font_color", EvaEditorTheme.TEXT_PRIMARY)
	brand_text.add_child(wordmark)

	var tagline: Label = Label.new()
	tagline.name = "CastboltTagline"
	tagline.text = "GAMES & DEV TOOLS"
	tagline.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	tagline.add_theme_font_override("font", EvaEditorTheme.caps_font())
	tagline.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_CAPS)
	tagline.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	brand_text.add_child(tagline)

	var spacer: Control = Control.new()
	spacer.name = "FooterSpacer"
	spacer.custom_minimum_size = Vector2(float(EvaEditorTheme.SP_16), 0.0)
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_footer_bar.add_child(spacer)
	_footer_bar.move_child(spacer, 2)

	if _copy_btn != null:
		_copy_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
		_copy_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ok_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	ok_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var btn_gap: Control = Control.new()
	btn_gap.name = "FooterBtnGap"
	btn_gap.custom_minimum_size = Vector2(float(EvaEditorTheme.SP_8), 0.0)
	_footer_bar.add_child(btn_gap)
	_footer_bar.move_child(btn_gap, ok_btn.get_index())

	var right_pad: Control = Control.new()
	right_pad.name = "FooterRightPad"
	right_pad.custom_minimum_size = Vector2(float(EvaEditorTheme.SP_24), 0.0)
	_footer_bar.add_child(right_pad)


func _wire_focus_order() -> void:
	var order: Array[Control] = get_focus_order()
	var n: int = order.size()
	for i: int in range(n):
		var cur: Control = order[i]
		var nxt: Control = order[(i + 1) % n]
		var prev: Control = order[(i - 1 + n) % n]
		cur.focus_next = cur.get_path_to(nxt)
		cur.focus_previous = cur.get_path_to(prev)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		if _copied_active and _copy_btn != null:
			_copy_btn.tooltip_text = tr("Copied")


func _on_about_to_popup() -> void:
	get_ok_button().grab_focus()


func _on_visibility_changed() -> void:
	if visible:
		get_ok_button().grab_focus()


func _on_custom_action(action: StringName) -> void:
	if action != ACTION_COPY:
		return
	DisplayServer.clipboard_set(version_info())
	_copied_active = true
	if _copy_btn != null:
		_copy_btn.tooltip_text = tr("Copied")
		_copy_btn.grab_focus()
	if _copied_timer != null:
		_copied_timer.start(COPIED_FEEDBACK_SEC)
	version_info_copied.emit()


func _on_copied_timeout() -> void:
	_copied_active = false
	if _copy_btn != null:
		_copy_btn.tooltip_text = ""


static func _godot_version() -> String:
	var info: Dictionary = Engine.get_version_info()
	return "%s.%s" % [_godot_version_short(), EvaJsonUtil.get_str(info, "status", "stable")]


static func _godot_version_short() -> String:
	var info: Dictionary = Engine.get_version_info()
	var ver: String = "%d.%d" % [
		EvaJsonUtil.get_int(info, "major", 4),
		EvaJsonUtil.get_int(info, "minor", 0),
	]
	var patch: int = EvaJsonUtil.get_int(info, "patch", 0)
	if patch > 0:
		ver += ".%d" % patch
	return ver


static func _renderer_name() -> String:
	var method: String = str(ProjectSettings.get_setting("rendering/renderer/rendering_method", ""))
	match method:
		"gl_compatibility":
			return "GL Compatibility"
		"mobile":
			return "Mobile"
		"forward_plus":
			return "Forward+"
		_:
			return method
