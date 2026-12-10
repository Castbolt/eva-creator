class_name EvaSettingsDialog
extends AcceptDialog
## Settings dialog: changes apply at once (signals up to EditorMain, which saves them).
## It is also the only place where the local MCP server is started and stopped.

signal ui_language_changed(code: String)
signal ui_scale_changed(value: float)
signal startup_changed(mode: String)
signal snap_step_changed(step: int)
signal minimap_changed(enabled: bool)
signal mcp_server_toggled(enabled: bool)
signal mcp_port_changed(port: int)
signal mcp_autostart_changed(enabled: bool)

enum McpState {
	OFF,
	STARTING,
	RUNNING,
	ERROR,
}

const SECTION_GENERAL: String = "general"
const SECTION_CANVAS: String = "canvas"
const SECTION_MCP: String = "mcp"
const WIDTH: int = 640
const MAX_HEIGHT: int = 760
const CONTROL_COL_W: int = 240
const ROW_MIN_H: int = 56
const FOOTER_H: int = 56

var _sections: Dictionary[String, Control] = { }
var _body_scroll: ScrollContainer = null
var _body_margin: MarginContainer = null
var _footer_bar: HBoxContainer = null
var _footer_stylebox: StyleBoxFlat = null
var _row_containers: Array[Control] = []
var _control_columns: Array[Control] = []
var _ui_language: OptionButton = null
var _ui_scale: OptionButton = null
var _startup: OptionButton = null
var _snap_step: SpinBox = null
var _minimap: CheckButton = null
var _minimap_state_lbl: Label = null
var _mcp_toggle: CheckButton = null
var _mcp_state_icon: TextureRect = null
var _mcp_state: Label = null
var _mcp_port: SpinBox = null
var _mcp_autostart: CheckButton = null
var _mcp_autostart_state_lbl: Label = null
var _open_folder_btn: Button = null
var _auto_scale_percent: int = 100
var _mcp_running: bool = false
var _mcp_running_port: int = 0
var _mcp_error: String = ""
var _mcp_runtime_state: int = McpState.OFF
var _flash_tween: Tween = null


func _init() -> void:
	name = "SettingsDialog"
	title = "Settings"
	ok_button_text = "Close"
	exclusive = true
	transient = true
	min_size = Vector2i(WIDTH, 0)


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
	_build()
	# open_at() picks the height (the body scrolls); the rule keeps it inside the window.
	var _fit: EvaDialogFit = EvaDialogFit.attach(
		self,
		WIDTH,
		EvaDialogFit.Mode.CLAMP_ONLY,
		null,
		MAX_HEIGHT,
	)


func _exit_tree() -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_dynamic_texts()


func get_ui_language_option() -> OptionButton:
	return _ui_language


func get_mcp_toggle() -> CheckButton:
	return _mcp_toggle


func get_mcp_port_spin() -> SpinBox:
	return _mcp_port


func get_mcp_autostart_check() -> CheckButton:
	return _mcp_autostart


func get_snap_step_spin() -> SpinBox:
	return _snap_step


func get_mcp_state_text() -> String:
	return _mcp_state.text if _mcp_state != null else ""


func get_mcp_state_icon() -> TextureRect:
	return _mcp_state_icon


func get_mcp_state_label() -> Label:
	return _mcp_state


func get_mcp_runtime_state() -> int:
	return _mcp_runtime_state


func get_body_scroll() -> ScrollContainer:
	return _body_scroll


func get_footer_bar() -> HBoxContainer:
	return _footer_bar


func get_footer_stylebox() -> StyleBoxFlat:
	return _footer_stylebox


func get_row_containers() -> Array[Control]:
	return _row_containers


func get_control_columns() -> Array[Control]:
	return _control_columns


## Fills every control from `settings` without emitting change signals.
func sync_from(settings: EvaEditorSettings, auto_scale_percent: int) -> void:
	_auto_scale_percent = auto_scale_percent
	_ui_language.select(maxi(0, EvaEditorSettings.UI_LANGUAGES.find(settings.get_ui_language())))
	var scale_idx: int = EvaEditorSettings.UI_SCALES.find(settings.get_ui_scale())
	_ui_scale.select(maxi(0, scale_idx))
	_startup.select(maxi(0, EvaEditorSettings.STARTUP_MODES.find(settings.get_startup())))
	_snap_step.set_value_no_signal(float(settings.get_snap_step()))
	_minimap.set_pressed_no_signal(settings.get_minimap())
	_mcp_port.set_value_no_signal(float(settings.get_mcp_port()))
	_mcp_autostart.set_pressed_no_signal(settings.get_mcp_autostart())
	_refresh_dynamic_texts()


func set_mcp_state(
	running: bool,
	port: int,
	error_text: String = "",
	runtime_state: int = -1,
) -> void:
	var prev_state: int = _mcp_runtime_state
	_mcp_running = running
	_mcp_running_port = port
	_mcp_error = error_text
	if runtime_state >= 0:
		_mcp_runtime_state = runtime_state
	elif running:
		_mcp_runtime_state = McpState.RUNNING
	elif not error_text.is_empty():
		_mcp_runtime_state = McpState.ERROR
	else:
		_mcp_runtime_state = McpState.OFF

	if _mcp_toggle != null:
		var toggle_on: bool = (
			_mcp_runtime_state == McpState.STARTING or _mcp_runtime_state == McpState.RUNNING
			or _mcp_runtime_state == McpState.ERROR
		)
		_mcp_toggle.set_pressed_no_signal(toggle_on)
		_refresh_dynamic_texts()
		# Never steal focus outside Settings (only focus the port field if Settings is open).
		if (
			_mcp_runtime_state == McpState.ERROR
			and prev_state != McpState.ERROR and visible and _mcp_port != null
		):
			_mcp_port.get_line_edit().grab_focus()


## Opens the dialog; `section` ("mcp", "canvas", "general") highlights that group.
func open_at(section: String = "") -> void:
	reset_size()
	var max_w: int = WIDTH
	var max_h: int = MAX_HEIGHT
	var parent_vp: Viewport = get_parent().get_viewport() if get_parent() != null else null
	if parent_vp != null:
		var vp_sz: Vector2 = parent_vp.get_visible_rect().size
		var vp_w: int = roundi(vp_sz.x)
		var vp_h: int = roundi(vp_sz.y)
		if vp_w > 320:
			max_w = mini(WIDTH, vp_w - 16)
		if vp_h > 200:
			max_h = mini(MAX_HEIGHT, maxi(320, vp_h - 48))
	min_size = Vector2i(max_w, 0)
	var body_h: int = (
		roundi(_body_margin.get_combined_minimum_size().y) if _body_margin != null else 560
	)
	var desired_h: int = body_h + FOOTER_H + 4
	var target_h: int = mini(maxi(desired_h, 320), max_h)
	popup_centered(Vector2i(max_w, target_h))
	if _ui_language != null:
		_ui_language.grab_focus()
	if section.is_empty() or not _sections.has(section):
		return
	var header: Control = _sections[section]
	if _body_scroll != null:
		_body_scroll.call_deferred("ensure_control_visible", header)
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	header.modulate = EvaEditorTheme.FLASH_MODULATE
	_flash_tween = header.create_tween()
	var _t: PropertyTweener = _flash_tween.tween_property(header, "modulate", Color.WHITE, 1.2)


func _build() -> void:
	_body_scroll = ScrollContainer.new()
	_body_scroll.name = "BodyScroll"
	_body_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_body_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_body_scroll)

	_body_margin = MarginContainer.new()
	_body_margin.name = "BodyMargin"
	_body_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_margin.add_theme_constant_override("margin_left", EvaEditorTheme.SP_24)
	_body_margin.add_theme_constant_override("margin_right", EvaEditorTheme.SP_24)
	_body_margin.add_theme_constant_override("margin_top", 20)
	_body_margin.add_theme_constant_override("margin_bottom", 20)
	_body_scroll.add_child(_body_margin)

	var body: VBoxContainer = VBoxContainer.new()
	body.name = "BodyVBox"
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 0)
	_body_margin.add_child(body)

	_add_section(body, SECTION_GENERAL, "General", true)
	_ui_language = _make_option("UiLanguageOption", ["English", "Русский"])
	_ui_language.set_item_auto_translate_mode(0, Node.AUTO_TRANSLATE_MODE_DISABLED)
	_ui_language.set_item_auto_translate_mode(1, Node.AUTO_TRANSLATE_MODE_DISABLED)
	var _c1: int = _ui_language.item_selected.connect(
		func(idx: int) -> void:
			ui_language_changed.emit(EvaEditorSettings.UI_LANGUAGES[idx]),
	)
	var _r1: Label = _add_row(
		body,
		"Interface language",
		"Menus, buttons and messages. Scenario text is not affected.",
		_ui_language,
	)
	_ui_scale = _make_option("UiScaleOption", ["Auto", "100%", "125%", "150%", "175%", "200%"])
	var _c2: int = _ui_scale.item_selected.connect(
		func(idx: int) -> void:
			ui_scale_changed.emit(EvaEditorSettings.UI_SCALES[idx]),
	)
	var _r2: Label = _add_row(body, "Interface scale", "Auto follows the display scale.", _ui_scale)
	_startup = _make_option(
		"StartupOption",
		["Reopen last project", "Open demo", "New empty project"],
	)
	var _c3: int = _startup.item_selected.connect(
		func(idx: int) -> void:
			startup_changed.emit(EvaEditorSettings.STARTUP_MODES[idx]),
	)
	var _r3: Label = _add_row(body, "On startup", "", _startup)

	_add_section(body, SECTION_CANVAS, "Canvas", false)
	_snap_step = _make_spin(
		"SnapStepSpin",
		EvaEditorSettings.SNAP_STEP_MIN,
		EvaEditorSettings.SNAP_STEP_MAX,
	)
	_snap_step.suffix = "px"
	var _c4: int = _snap_step.value_changed.connect(
		func(v: float) -> void:
			snap_step_changed.emit(roundi(v)),
	)
	var _r4: Label = _add_row(
		body,
		"Snap step",
		"Grid snapping is toggled on the canvas toolbar.",
		_snap_step,
	)
	_minimap = _make_switch("MinimapCheck")
	_minimap_state_lbl = _make_toggle_state_label("ToggleState_minimap")
	var _c5: int = _minimap.toggled.connect(
		func(on: bool) -> void:
			_refresh_toggle_label(_minimap, _minimap_state_lbl)
			minimap_changed.emit(on),
	)
	var _r5: Label = _add_row(
		body,
		"Show minimap on wide canvases",
		"Auto-hidden when the canvas is under 900 px wide.",
		_minimap,
		_minimap_state_lbl,
	)

	_add_section(body, SECTION_MCP, "MCP", false)
	_mcp_toggle = _make_switch("McpServerToggle")
	var _c6: int = _mcp_toggle.toggled.connect(
		func(on: bool) -> void:
			mcp_server_toggled.emit(on),
	)
	_add_mcp_toggle_row(body)

	_mcp_port = _make_spin("McpPortSpin", EvaEditorSettings.PORT_MIN, EvaEditorSettings.PORT_MAX)
	var _c7: int = _mcp_port.value_changed.connect(
		func(v: float) -> void:
			mcp_port_changed.emit(roundi(v)),
	)
	var _r6: Label = _add_row(body, "Port", "Used the next time the server starts.", _mcp_port)
	_mcp_autostart = _make_switch("McpAutostartCheck")
	_mcp_autostart_state_lbl = _make_toggle_state_label("ToggleState_autostart")
	var _c8: int = _mcp_autostart.toggled.connect(
		func(on: bool) -> void:
			_refresh_toggle_label(_mcp_autostart, _mcp_autostart_state_lbl)
			mcp_autostart_changed.emit(on),
	)
	var _r7: Label = _add_row(
		body,
		"Start on launch",
		"Listens on 127.0.0.1 only.",
		_mcp_autostart,
		_mcp_autostart_state_lbl,
	)

	_build_footer()
	_wire_focus_order()
	_refresh_dynamic_texts()


func _build_footer() -> void:
	var ok_btn: Button = get_ok_button()
	var btn_box: HBoxContainer = ok_btn.get_parent() as HBoxContainer
	if btn_box == null:
		return
	# Keep AcceptDialog internal spacers alive (freeing them invalidates engine pointers);
	# collapse their expansion so our footer row controls alignment cleanly.
	for sib: Node in btn_box.get_children():
		if sib != ok_btn and sib is Control:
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

	var left_row: HBoxContainer = HBoxContainer.new()
	left_row.name = "FooterLeftRow"
	left_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	left_row.add_theme_constant_override("separation", EvaEditorTheme.SP_8)
	_footer_bar.add_child(left_row)
	_footer_bar.move_child(left_row, 1)

	var saved_lbl: Label = Label.new()
	saved_lbl.name = "SavedLabel"
	saved_lbl.text = "Saved automatically to user://settings.cfg"
	saved_lbl.theme_type_variation = EvaEditorTheme.VAR_HINT_LABEL
	saved_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	saved_lbl.clip_text = true
	saved_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	saved_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_row.add_child(saved_lbl)

	var open_btn: Button = Button.new()
	open_btn.name = "OpenFolderButton"
	open_btn.text = "Open folder"
	open_btn.icon = EvaEditorTheme.icon_sized("external-link", 12)
	open_btn.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	open_btn.theme_type_variation = EvaEditorTheme.VAR_LINK_BUTTON
	open_btn.focus_mode = Control.FOCUS_ALL
	open_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	open_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_open_folder_btn = open_btn
	var _c9: int = open_btn.pressed.connect(
		func() -> void:
			var err: Error = OS.shell_open(ProjectSettings.globalize_path("user://"))
			if err != OK:
				push_warning("Could not open the settings folder (%d)" % err),
	)
	left_row.add_child(open_btn)

	var mid_gap: Control = Control.new()
	mid_gap.name = "FooterMidGap"
	mid_gap.custom_minimum_size = Vector2(float(EvaEditorTheme.SP_12), 0.0)
	_footer_bar.add_child(mid_gap)
	_footer_bar.move_child(mid_gap, 2)

	ok_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	ok_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var right_pad: Control = Control.new()
	right_pad.name = "FooterRightPad"
	right_pad.custom_minimum_size = Vector2(float(EvaEditorTheme.SP_24), 0.0)
	_footer_bar.add_child(right_pad)


## Returns the ordered list of focusable dialog controls in visual top-to-bottom order.
func get_focus_order() -> Array[Control]:
	var order: Array[Control] = []
	var candidates: Array[Control] = [
		_ui_language,
		_ui_scale,
		_startup,
		_snap_step.get_line_edit() if _snap_step != null else null,
		_minimap,
		_mcp_toggle,
		_mcp_port.get_line_edit() if _mcp_port != null else null,
		_mcp_autostart,
		_open_folder_btn,
		get_ok_button(),
	]
	for ctrl: Control in candidates:
		if ctrl != null:
			order.append(ctrl)
	return order


func _wire_focus_order() -> void:
	var order: Array[Control] = get_focus_order()
	var n: int = order.size()
	for i: int in range(n):
		var cur: Control = order[i]
		var nxt: Control = order[(i + 1) % n]
		var prev: Control = order[(i - 1 + n) % n]
		cur.focus_next = cur.get_path_to(nxt)
		cur.focus_previous = cur.get_path_to(prev)


func _refresh_dynamic_texts() -> void:
	if _ui_scale == null:
		return
	_ui_scale.set_item_text(0, tr("Auto (%d%%)") % _auto_scale_percent)
	_refresh_toggle_label(_minimap, _minimap_state_lbl)
	_refresh_toggle_label(_mcp_autostart, _mcp_autostart_state_lbl)
	_refresh_mcp_widgets()


func _refresh_toggle_label(sw: CheckButton, lbl: Label) -> void:
	if sw == null or lbl == null:
		return
	lbl.text = tr("On", &"toggle") if sw.button_pressed else tr("Off", &"toggle")
	if sw.disabled:
		lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_FAINT)
	elif sw.button_pressed:
		lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_PRIMARY)
	else:
		lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)


func _refresh_mcp_widgets() -> void:
	if _mcp_state == null or _mcp_state_icon == null or _mcp_port == null:
		return
	var port_le: LineEdit = _mcp_port.get_line_edit()
	if _mcp_runtime_state == McpState.RUNNING:
		_mcp_state_icon.texture = EvaEditorTheme.icon("plug-zap")
		_mcp_state_icon.modulate = EvaEditorTheme.TEXT_OK
		_mcp_state.text = tr("Running on 127.0.0.1:%d") % _mcp_running_port
		_mcp_state.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
		_mcp_port.editable = false
		EvaEditorTheme.set_line_edit_readonly(port_le, true)
		port_le.remove_theme_stylebox_override("normal")
	elif _mcp_runtime_state == McpState.STARTING:
		_mcp_state_icon.texture = EvaEditorTheme.icon("loader-circle")
		_mcp_state_icon.modulate = EvaEditorTheme.TEXT_MUTED
		_mcp_state.text = tr("Starting…")
		_mcp_state.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
		_mcp_port.editable = false
		EvaEditorTheme.set_line_edit_readonly(port_le, true)
		port_le.remove_theme_stylebox_override("normal")
	elif _mcp_runtime_state == McpState.ERROR:
		_mcp_state_icon.texture = EvaEditorTheme.icon("circle-x")
		_mcp_state_icon.modulate = EvaEditorTheme.TEXT_ERROR
		_mcp_state.text = (
			_mcp_error
			if not _mcp_error.is_empty()
			else tr("Error: port %d is busy") % _mcp_running_port
		)
		# §0.1 C2: ivory text with circle-x icon and error border on Port field.
		_mcp_state.add_theme_color_override("font_color", EvaEditorTheme.TEXT_PRIMARY)
		_mcp_port.editable = true
		EvaEditorTheme.set_line_edit_readonly(port_le, false)
		port_le.add_theme_stylebox_override(
			"normal",
			EvaEditorTheme.make_flat_box(
				EvaEditorTheme.BG_INPUT,
				EvaEditorTheme.TEXT_ERROR,
				1,
				EvaEditorTheme.RADIUS,
				EvaEditorTheme.SP_8,
				7,
			),
		)
	else:
		_mcp_state_icon.texture = EvaEditorTheme.icon("plug")
		_mcp_state_icon.modulate = EvaEditorTheme.TEXT_MUTED
		_mcp_state.text = tr("Off")
		_mcp_state.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
		_mcp_port.editable = true
		EvaEditorTheme.set_line_edit_readonly(port_le, false)
		port_le.remove_theme_stylebox_override("normal")


func _add_section(parent: VBoxContainer, key: String, caption: String, is_first: bool) -> void:
	var wrap: MarginContainer = MarginContainer.new()
	wrap.add_theme_constant_override("margin_top", 0 if is_first else EvaEditorTheme.SP_24)
	wrap.add_theme_constant_override("margin_bottom", EvaEditorTheme.SP_8)
	parent.add_child(wrap)
	var lbl: Label = Label.new()
	lbl.name = "Section_%s" % key
	lbl.text = caption
	lbl.add_theme_font_override("font", EvaEditorTheme.bold_font())
	lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_SECTION)
	lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_PRIMARY)
	wrap.add_child(lbl)
	_sections[key] = lbl
	var sep: HSeparator = HSeparator.new()
	sep.add_theme_constant_override("separation", 1)
	parent.add_child(sep)


## Adds "title + hint | control column (240 px)"; returns the hint label.
func _add_row(
	parent: VBoxContainer,
	caption: String,
	hint: String,
	control: Control,
	prefix_label: Label = null,
) -> Label:
	var wrap: MarginContainer = MarginContainer.new()
	wrap.custom_minimum_size = Vector2(0.0, float(ROW_MIN_H))
	wrap.add_theme_constant_override("margin_top", 10)
	wrap.add_theme_constant_override("margin_bottom", 10)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", EvaEditorTheme.SP_16)
	wrap.add_child(row)

	var texts: VBoxContainer = VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 2)
	row.add_child(texts)

	var title_lbl: Label = Label.new()
	title_lbl.text = caption
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(title_lbl)

	var hint_lbl: Label = Label.new()
	hint_lbl.text = hint
	hint_lbl.theme_type_variation = EvaEditorTheme.VAR_HINT_LABEL
	hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_lbl.visible = not hint.is_empty()
	texts.add_child(hint_lbl)

	var col: HBoxContainer = HBoxContainer.new()
	col.custom_minimum_size = Vector2(float(CONTROL_COL_W), 0.0)
	col.size_flags_horizontal = Control.SIZE_SHRINK_END
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.alignment = BoxContainer.ALIGNMENT_END
	col.add_theme_constant_override("separation", EvaEditorTheme.SP_8)
	if prefix_label != null:
		prefix_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		col.add_child(prefix_label)
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_child(control)
	row.add_child(col)

	parent.add_child(wrap)
	_row_containers.append(wrap)
	_control_columns.append(col)
	var sep: HSeparator = HSeparator.new()
	sep.add_theme_constant_override("separation", 1)
	parent.add_child(sep)
	return hint_lbl


func _add_mcp_toggle_row(parent: VBoxContainer) -> void:
	var wrap: MarginContainer = MarginContainer.new()
	wrap.custom_minimum_size = Vector2(0.0, float(ROW_MIN_H))
	wrap.add_theme_constant_override("margin_top", 10)
	wrap.add_theme_constant_override("margin_bottom", 10)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", EvaEditorTheme.SP_16)
	wrap.add_child(row)

	var texts: VBoxContainer = VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 2)
	row.add_child(texts)

	var title_lbl: Label = Label.new()
	title_lbl.text = "Local MCP server"
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(title_lbl)

	var state_row: HBoxContainer = HBoxContainer.new()
	state_row.name = "McpStateRow"
	state_row.add_theme_constant_override("separation", 6)
	texts.add_child(state_row)

	_mcp_state_icon = TextureRect.new()
	_mcp_state_icon.name = "McpStateIcon"
	_mcp_state_icon.custom_minimum_size = Vector2(
		float(EvaEditorTheme.ICON_SIZE_STATUS),
		float(EvaEditorTheme.ICON_SIZE_STATUS),
	)
	_mcp_state_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mcp_state_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_mcp_state_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	state_row.add_child(_mcp_state_icon)

	_mcp_state = Label.new()
	_mcp_state.name = "McpStateLabel"
	_mcp_state.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_mcp_state.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mcp_state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mcp_state.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_LABEL)
	state_row.add_child(_mcp_state)

	var col: HBoxContainer = HBoxContainer.new()
	col.custom_minimum_size = Vector2(float(CONTROL_COL_W), 0.0)
	col.size_flags_horizontal = Control.SIZE_SHRINK_END
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.alignment = BoxContainer.ALIGNMENT_END
	_mcp_toggle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_child(_mcp_toggle)
	row.add_child(col)

	parent.add_child(wrap)
	_row_containers.append(wrap)
	_control_columns.append(col)
	var sep: HSeparator = HSeparator.new()
	sep.add_theme_constant_override("separation", 1)
	parent.add_child(sep)


func _make_option(node_name: String, items: Array[String]) -> OptionButton:
	var opt: OptionButton = OptionButton.new()
	opt.name = node_name
	opt.focus_mode = Control.FOCUS_ALL
	opt.fit_to_longest_item = false
	opt.clip_text = true
	opt.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opt.custom_minimum_size = Vector2(float(CONTROL_COL_W), float(EvaEditorTheme.CONTROL_H))
	for item: String in items:
		opt.add_item(item)
	return opt


func _make_spin(node_name: String, min_v: int, max_v: int) -> SpinBox:
	var spin: SpinBox = SpinBox.new()
	spin.name = node_name
	spin.min_value = float(min_v)
	spin.max_value = float(max_v)
	spin.step = 1.0
	spin.rounded = true
	spin.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	spin.focus_mode = Control.FOCUS_NONE
	var le: LineEdit = spin.get_line_edit()
	le.focus_mode = Control.FOCUS_ALL
	le.add_theme_font_override("font", EvaEditorTheme.mono_font())
	le.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_DATA)
	spin.custom_minimum_size = Vector2(120.0, float(EvaEditorTheme.CONTROL_H))
	return spin


func _make_switch(node_name: String) -> CheckButton:
	var sw: CheckButton = CheckButton.new()
	sw.name = node_name
	sw.text = ""
	sw.focus_mode = Control.FOCUS_ALL
	EvaEditorTheme.enable_toggle_hover(sw)
	return sw


func _make_toggle_state_label(node_name: String) -> Label:
	var lbl: Label = Label.new()
	lbl.name = node_name
	lbl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	lbl.add_theme_font_override("font", EvaEditorTheme.mono_font())
	lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_DATA)
	return lbl
