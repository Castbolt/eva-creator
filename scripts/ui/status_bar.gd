class_name EvaStatusBar
extends PanelContainer
## Bottom status bar: message, validation counters, MCP indicator and the app version.

signal issues_clicked()
signal mcp_clicked()

var _message: Label = null
var _errors: Button = null
var _warnings: Button = null
var _mcp: Button = null
var _version: Label = null
var _err_count: int = 0
var _warn_count: int = 0
var _validated: bool = false
var _mcp_running: bool = false
var _mcp_port: int = 0
var _mcp_runtime_state: int = 0


func _ready() -> void:
	name = "StatusBar"
	theme_type_variation = EvaEditorTheme.VAR_STATUS_BAR
	custom_minimum_size = Vector2(0.0, float(EvaEditorTheme.STATUSBAR_H))
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "HBox"
	row.add_theme_constant_override("separation", 6)
	add_child(row)

	_message = Label.new()
	_message.name = "StatusLabel"
	_message.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_message.clip_text = true
	_message.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_message.mouse_filter = Control.MOUSE_FILTER_PASS
	_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_message.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_message.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_SIZE_SMALL)
	_message.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	row.add_child(_message)

	_errors = _make_item("ErrorsItem", "circle-x")
	var _ce: int = _errors.pressed.connect(
		func() -> void:
			issues_clicked.emit(),
	)
	row.add_child(_errors)
	_warnings = _make_item("WarningsItem", "triangle-alert")
	var _cw: int = _warnings.pressed.connect(
		func() -> void:
			issues_clicked.emit(),
	)
	row.add_child(_warnings)
	_mcp = _make_item("McpItem", "plug")
	var _cm: int = _mcp.pressed.connect(
		func() -> void:
			mcp_clicked.emit(),
	)
	row.add_child(_mcp)

	_version = Label.new()
	_version.name = "VersionLabel"
	_version.text = "v%s" % EditorMain.APP_VERSION
	_version.mouse_filter = Control.MOUSE_FILTER_STOP
	_version.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_version.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_version.add_theme_font_override("font", EvaEditorTheme.mono_font())
	_version.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_SIZE_SMALL)
	_version.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	row.add_child(_version)
	refresh_texts()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh_texts()


func get_message() -> String:
	return _message.text if _message != null else ""


func get_message_tooltip() -> String:
	return _message.tooltip_text if _message != null else ""


## `tip` replaces the tooltip (e.g. the full path behind a file name); default = `msg`.
func set_message(msg: String, tip: String = "") -> void:
	_message.text = msg
	_message.tooltip_text = tip if not tip.is_empty() else msg


func get_version_label() -> Label:
	return _version


func get_errors_item() -> Button:
	return _errors


func get_warnings_item() -> Button:
	return _warnings


func get_mcp_item() -> Button:
	return _mcp


func set_counts(errors: int, warnings: int) -> void:
	_err_count = errors
	_warn_count = warnings
	_validated = true
	refresh_texts()


func set_mcp_state(running: bool, port: int, runtime_state: int = -1) -> void:
	_mcp_running = running
	_mcp_port = port
	if runtime_state >= 0:
		_mcp_runtime_state = runtime_state
	else:
		_mcp_runtime_state = (
			EvaSettingsDialog.McpState.RUNNING if running else EvaSettingsDialog.McpState.OFF
		)
	refresh_texts()


func refresh_texts() -> void:
	if _errors == null:
		return
	_errors.text = str(_err_count)
	_warnings.text = str(_warn_count)
	var err_col: Color = EvaEditorTheme.TEXT_ERROR if _err_count > 0 else EvaEditorTheme.TEXT_MUTED
	var warn_col: Color = EvaEditorTheme.TEXT_WARN if _warn_count > 0 else EvaEditorTheme.TEXT_MUTED
	_tint(_errors, err_col)
	_tint(_warnings, warn_col)
	var counts_tip: String = tr("Errors: %d · Warnings: %d — click to show") % [
		_err_count,
		_warn_count,
	]
	if not _validated:
		counts_tip = tr("Run Validate (F7) to check the scenario.")
	_errors.tooltip_text = counts_tip
	_warnings.tooltip_text = counts_tip

	var state: String = ""
	if _mcp_runtime_state == EvaSettingsDialog.McpState.RUNNING or _mcp_running:
		_mcp.icon = EvaEditorTheme.icon("plug-zap")
		_mcp.text = tr("MCP :%d") % _mcp_port
		_tint(_mcp, EvaEditorTheme.BORDER_MCP_PULSE)
		state = tr("running on port %d") % _mcp_port
	elif _mcp_runtime_state == EvaSettingsDialog.McpState.STARTING:
		_mcp.icon = EvaEditorTheme.icon("loader-circle")
		_mcp.text = tr("MCP starting…")
		_tint(_mcp, EvaEditorTheme.TEXT_MUTED)
		state = tr("Starting…")
	elif _mcp_runtime_state == EvaSettingsDialog.McpState.ERROR:
		_mcp.icon = EvaEditorTheme.icon("circle-x")
		_mcp.text = tr("MCP error")
		_tint_pair(_mcp, EvaEditorTheme.TEXT_PRIMARY, EvaEditorTheme.TEXT_ERROR)
		state = tr("MCP error")
	else:
		_mcp.icon = EvaEditorTheme.icon("plug")
		_mcp.text = tr("MCP off")
		_tint(_mcp, EvaEditorTheme.TEXT_MUTED)
		state = tr("off")
	_mcp.tooltip_text = tr("Local MCP server (127.0.0.1): %s. Click to open Settings → MCP.") % state
	_version.tooltip_text = tr("Eva Creator %s — Help → About") % EditorMain.APP_VERSION


func _make_item(node_name: String, icon_name: String) -> Button:
	var btn: Button = Button.new()
	btn.name = node_name
	btn.theme_type_variation = EvaEditorTheme.VAR_STATUS_ITEM
	btn.icon = EvaEditorTheme.icon(icon_name)
	btn.focus_mode = Control.FOCUS_NONE
	btn.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	btn.custom_minimum_size = Vector2(0.0, 22.0)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return btn


static func _tint(btn: Button, col: Color) -> void:
	_tint_pair(btn, col, col)


static func _tint_pair(btn: Button, font_col: Color, icon_col: Color) -> void:
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("icon_normal_color", icon_col)
	btn.add_theme_color_override("font_hover_color", font_col.lightened(0.2))
	btn.add_theme_color_override("icon_hover_color", icon_col.lightened(0.2))
