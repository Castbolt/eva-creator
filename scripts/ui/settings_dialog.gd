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

const SECTION_GENERAL: String = "general"
const SECTION_CANVAS: String = "canvas"
const SECTION_MCP: String = "mcp"
const WIDTH: int = 600

var _sections: Dictionary[String, Control] = { }
var _ui_language: OptionButton = null
var _ui_scale: OptionButton = null
var _startup: OptionButton = null
var _snap_step: SpinBox = null
var _minimap: CheckButton = null
var _mcp_toggle: CheckButton = null
var _mcp_state: Label = null
var _mcp_port: SpinBox = null
var _mcp_autostart: CheckButton = null
var _open_folder_btn: Button = null
var _auto_scale_percent: int = 100
var _mcp_running: bool = false
var _mcp_running_port: int = 0
var _mcp_error: String = ""
var _flash_tween: Tween = null


func _init() -> void:
	name = "SettingsDialog"
	title = "Settings"
	ok_button_text = "Close"
	exclusive = true
	transient = true
	min_size = Vector2i(WIDTH, 0)


func _ready() -> void:
	var ok_btn: Button = get_ok_button()
	ok_btn.focus_mode = Control.FOCUS_ALL
	ok_btn.theme_type_variation = EvaEditorTheme.VAR_PRIMARY_BUTTON
	ok_btn.custom_minimum_size = Vector2(64.0, 30.0)
	_build()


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


## Fills every control from `settings` without emitting change signals.
func sync_from(settings: EvaEditorSettings, auto_scale_percent: int) -> void:
	_auto_scale_percent = auto_scale_percent
	_refresh_dynamic_texts()
	_ui_language.select(maxi(0, EvaEditorSettings.UI_LANGUAGES.find(settings.get_ui_language())))
	var scale_idx: int = EvaEditorSettings.UI_SCALES.find(settings.get_ui_scale())
	_ui_scale.select(maxi(0, scale_idx))
	_startup.select(maxi(0, EvaEditorSettings.STARTUP_MODES.find(settings.get_startup())))
	_snap_step.set_value_no_signal(float(settings.get_snap_step()))
	_minimap.set_pressed_no_signal(settings.get_minimap())
	_mcp_port.set_value_no_signal(float(settings.get_mcp_port()))
	_mcp_autostart.set_pressed_no_signal(settings.get_mcp_autostart())


func set_mcp_state(running: bool, port: int, error_text: String = "") -> void:
	_mcp_running = running
	_mcp_running_port = port
	_mcp_error = error_text
	if _mcp_toggle != null:
		_mcp_toggle.set_pressed_no_signal(running)
		_refresh_dynamic_texts()


## Opens the dialog; `section` ("mcp", "canvas", "general") highlights that group.
func open_at(section: String = "") -> void:
	reset_size()
	var max_h: int = 720
	var parent_vp: Viewport = get_parent().get_viewport() if get_parent() != null else null
	if parent_vp != null:
		var vp_h: int = roundi(parent_vp.get_visible_rect().size.y)
		if vp_h > 200:
			max_h = maxi(320, vp_h - 64)
	var min_sz: Vector2 = get_contents_minimum_size()
	var target_h: int = mini(maxi(roundi(min_sz.y), 320), max_h)
	popup_centered(Vector2i(WIDTH, target_h))
	if _ui_language != null:
		_ui_language.grab_focus()
	if section.is_empty() or not _sections.has(section):
		return
	var header: Control = _sections[section]
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	header.modulate = EvaEditorTheme.FLASH_MODULATE
	_flash_tween = header.create_tween()
	var _t: PropertyTweener = _flash_tween.tween_property(header, "modulate", Color.WHITE, 1.2)


func _build() -> void:
	var root: VBoxContainer = VBoxContainer.new()
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	var body: VBoxContainer = VBoxContainer.new()
	body.custom_minimum_size = Vector2(float(WIDTH - 32), 0.0)
	body.add_theme_constant_override("separation", 0)
	root.add_child(body)

	_add_section(body, SECTION_GENERAL, "General")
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

	_add_section(body, SECTION_CANVAS, "Canvas")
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
	var _c5: int = _minimap.toggled.connect(
		func(on: bool) -> void:
			minimap_changed.emit(on),
	)
	var _r5: Label = _add_row(
		body,
		"Show minimap on wide canvases",
		"Auto-hidden when the canvas is under 900 px wide.",
		_minimap,
	)

	_add_section(body, SECTION_MCP, "MCP")
	_mcp_toggle = _make_switch("McpServerToggle")
	var _c6: int = _mcp_toggle.toggled.connect(
		func(on: bool) -> void:
			mcp_server_toggled.emit(on),
	)
	_mcp_state = _add_row(body, "Local MCP server", " ", _mcp_toggle)
	_mcp_state.name = "McpStateLabel"
	_mcp_state.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_mcp_port = _make_spin("McpPortSpin", EvaEditorSettings.PORT_MIN, EvaEditorSettings.PORT_MAX)
	var _c7: int = _mcp_port.value_changed.connect(
		func(v: float) -> void:
			mcp_port_changed.emit(roundi(v)),
	)
	var _r6: Label = _add_row(body, "Port", "Used the next time the server starts.", _mcp_port)
	_mcp_autostart = _make_switch("McpAutostartCheck")
	var _c8: int = _mcp_autostart.toggled.connect(
		func(on: bool) -> void:
			mcp_autostart_changed.emit(on),
	)
	var _r7: Label = _add_row(body, "Start on launch", "Listens on 127.0.0.1 only.", _mcp_autostart)

	var footer_sep: HSeparator = HSeparator.new()
	root.add_child(footer_sep)
	var footer: HBoxContainer = HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	root.add_child(footer)
	var saved_lbl: Label = Label.new()
	saved_lbl.text = "Saved automatically to user://settings.cfg"
	saved_lbl.theme_type_variation = EvaEditorTheme.VAR_HINT_LABEL
	footer.add_child(saved_lbl)
	var open_btn: Button = Button.new()
	open_btn.name = "OpenFolderButton"
	open_btn.text = "Open folder"
	open_btn.theme_type_variation = EvaEditorTheme.VAR_LINK_BUTTON
	open_btn.focus_mode = Control.FOCUS_ALL
	_open_folder_btn = open_btn
	var _c9: int = open_btn.pressed.connect(
		func() -> void:
			var err: Error = OS.shell_open(ProjectSettings.globalize_path("user://"))
			if err != OK:
				push_warning("Could not open the settings folder (%d)" % err),
	)
	footer.add_child(open_btn)
	_wire_focus_order()
	_refresh_dynamic_texts()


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
	if _mcp_running:
		_mcp_state.text = tr("Running on 127.0.0.1:%d") % _mcp_running_port
		_mcp_state.add_theme_color_override("font_color", EvaEditorTheme.BORDER_MCP_PULSE)
	elif not _mcp_error.is_empty():
		_mcp_state.text = _mcp_error
		_mcp_state.add_theme_color_override("font_color", EvaEditorTheme.TEXT_ERROR)
	else:
		_mcp_state.text = tr("Off")
		_mcp_state.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)


func _add_section(parent: VBoxContainer, key: String, caption: String) -> void:
	var lbl: Label = Label.new()
	lbl.name = "Section_%s" % key
	lbl.text = caption
	lbl.uppercase = true
	lbl.theme_type_variation = EvaEditorTheme.VAR_SECTION_HEADER
	lbl.custom_minimum_size = Vector2(0.0, 34.0)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	parent.add_child(lbl)
	_sections[key] = lbl


## Adds "title + hint | control"; returns the hint label.
func _add_row(parent: VBoxContainer, caption: String, hint: String, control: Control) -> Label:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.custom_minimum_size = Vector2(0.0, 40.0)
	var texts: VBoxContainer = VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 0)
	row.add_child(texts)
	var title_lbl: Label = Label.new()
	title_lbl.text = caption
	title_lbl.add_theme_font_override("font", EvaEditorTheme.bold_font())
	texts.add_child(title_lbl)
	var hint_lbl: Label = Label.new()
	hint_lbl.text = hint
	hint_lbl.theme_type_variation = EvaEditorTheme.VAR_HINT_LABEL
	hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_lbl.custom_minimum_size = Vector2(340.0, 0.0)
	hint_lbl.visible = not hint.is_empty()
	texts.add_child(hint_lbl)
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(control)
	parent.add_child(row)
	var sep: HSeparator = HSeparator.new()
	sep.add_theme_constant_override("separation", 2)
	parent.add_child(sep)
	return hint_lbl


func _make_option(node_name: String, items: Array[String]) -> OptionButton:
	var opt: OptionButton = OptionButton.new()
	opt.name = node_name
	opt.focus_mode = Control.FOCUS_ALL
	opt.custom_minimum_size = Vector2(170.0, float(EvaEditorTheme.CONTROL_H))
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
	spin.get_line_edit().focus_mode = Control.FOCUS_ALL
	spin.custom_minimum_size = Vector2(110.0, float(EvaEditorTheme.CONTROL_H))
	return spin


func _make_switch(node_name: String) -> CheckButton:
	var sw: CheckButton = CheckButton.new()
	sw.name = node_name
	sw.focus_mode = Control.FOCUS_ALL
	return sw
