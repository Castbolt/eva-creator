class_name LauncherDialogChrome
extends Node
## Shared dialog chrome (spec §15.1): every dialog of the app is borderless and gets its title
## bar, body and footer from this helper, because the Godot 4.7 embedded window title has no
## title-bar stylebox, no hover/focus state for the close button and always shares the border
## fill. Attach with LauncherDialogChrome.attach() after the dialog content is built; size the dialog
## with LauncherDialogFit afterwards. Copy of the editor helper (scripts/ui/dialog_chrome.gd);
## keep both in sync.
##
## Tree built under the dialog:
## DialogFrame (PanelContainer) > DialogColumn (VBox) > DialogTitleBar / DialogBody / DialogFooter.
## The dialog's own content (and the engine message label) moves into DialogBody; the engine
## OK / Cancel / custom buttons move into FooterRow, so their signals and enable logic stay intact.

const TITLE_SIDE_RESERVE: int = 48
const CLOSE_BTN: int = 28
const CLOSE_TOP: int = 6
const CLOSE_RIGHT: int = 12
const BUTTON_MIN_W: int = 88
const BODY_PAD: int = 24
const FILE_BODY_PAD: int = 16
## Gap between a capped body's scrollbar and the frame (P2-14).
const SCROLL_INSET: int = 4
const GENERIC_MIN_W: int = 400
const GENERIC_MAX_W: int = 560

var _dialog: AcceptDialog = null
var _frame: PanelContainer = null
var _title_bar: PanelContainer = null
var _title_label: Label = null
var _close_btn: Button = null
var _body: MarginContainer = null
var _footer: PanelContainer = null
var _footer_row: HBoxContainer = null
var _footer_meta: HBoxContainer = null
var _footer_style: StyleBoxFlat = null
var _dragging: bool = false
## Control that gets the keyboard focus when the dialog opens (null = automatic rule).
var initial_focus: Control = null
## Enter activates Primary unless a button or text field has the focus (rollback: false).
var enter_activates_primary: bool = true


## Builds the chrome on `dialog`. `body_pad` is the body padding (FileDialog 16); a non-null
## `scroll` is the dialog's capped body: it is padded 24 inside itself and its scrollbar sits
## SCROLL_INSET px inside the frame.
static func attach(
	dialog: AcceptDialog,
	body_pad: int = BODY_PAD,
	scroll: ScrollContainer = null,
) -> LauncherDialogChrome:
	var chrome: LauncherDialogChrome = LauncherDialogChrome.new()
	chrome.name = "DialogChrome"
	dialog.add_child(chrome)
	chrome._build(dialog, body_pad, scroll)
	return chrome


## Chrome plus a 400–560 content-sized fitter for a generic Accept / Confirmation dialog.
static func attach_generic(dialog: AcceptDialog) -> LauncherDialogChrome:
	var chrome: LauncherDialogChrome = attach(dialog)
	var fitter: LauncherDialogFit = LauncherDialogFit.attach(dialog, GENERIC_MIN_W)
	fitter.max_width = GENERIC_MAX_W
	return chrome


## Returns the chrome of `dialog`, or null if it has none.
static func of(dialog: Window) -> LauncherDialogChrome:
	for child: Node in dialog.get_children(true):
		if child is LauncherDialogChrome:
			return child as LauncherDialogChrome
	return null


func get_frame() -> PanelContainer:
	return _frame


func get_title_bar() -> PanelContainer:
	return _title_bar


func get_title_label() -> Label:
	return _title_label


func get_close_button() -> Button:
	return _close_btn


func get_body() -> MarginContainer:
	return _body


func get_footer() -> PanelContainer:
	return _footer


func get_footer_row() -> HBoxContainer:
	return _footer_row


## Left zone of the footer (paths, brand line); hidden while empty.
func get_footer_meta() -> HBoxContainer:
	return _footer_meta


func get_footer_stylebox() -> StyleBoxFlat:
	return _footer_style


func _build(dialog: AcceptDialog, body_pad: int, scroll: ScrollContainer) -> void:
	_dialog = dialog
	dialog.borderless = true
	dialog.add_theme_stylebox_override("panel", LauncherTheme.make_empty_box(0, 0))
	dialog.add_theme_constant_override("buttons_separation", 0)
	var ok_btn: Button = dialog.get_ok_button()
	var buttons_box: HBoxContainer = ok_btn.get_parent() as HBoxContainer
	buttons_box.add_theme_constant_override("separation", 0)
	var public_children: Array[Node] = dialog.get_children(false)

	# Content first: every Control except the engine background panel and the button row.
	var content: Array[Control] = []
	for child: Node in dialog.get_children(true):
		var ctrl: Control = child as Control
		if ctrl == null or ctrl == buttons_box or ctrl.top_level:
			continue
		if not public_children.has(child):
			# Internal: the background Panel stays, the message label moves only if it has text.
			if ctrl.get_class() == "Panel":
				continue
			if ctrl is Label and (ctrl as Label).text.is_empty():
				ctrl.visible = false
				continue
		content.append(ctrl)

	_frame = PanelContainer.new()
	_frame.name = "DialogFrame"
	_frame.add_theme_stylebox_override(
		"panel",
		LauncherTheme.make_flat_box(
			LauncherTheme.SURFACE,
			LauncherTheme.BORDER_STRONG,
			1,
			LauncherTheme.RADIUS_PANEL,
			1,
			1,
		),
	)
	dialog.add_child(_frame)
	dialog.move_child(_frame, 0)
	var column: VBoxContainer = VBoxContainer.new()
	column.name = "DialogColumn"
	column.add_theme_constant_override("separation", 0)
	_frame.add_child(column)

	_build_title_bar(column)

	_body = MarginContainer.new()
	_body.name = "DialogBody"
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	if scroll != null:
		_body.add_theme_constant_override("margin_left", 0)
		_body.add_theme_constant_override("margin_top", 0)
		_body.add_theme_constant_override("margin_bottom", 0)
		_body.add_theme_constant_override("margin_right", SCROLL_INSET)
	else:
		for side: String in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
			_body.add_theme_constant_override(side, body_pad)
	column.add_child(_body)
	if content.size() == 1:
		content[0].reparent(_body, false)
	elif not content.is_empty():
		var stack: VBoxContainer = VBoxContainer.new()
		stack.name = "BodyStack"
		stack.add_theme_constant_override("separation", LauncherTheme.SP_8)
		_body.add_child(stack)
		for ctrl: Control in content:
			ctrl.reparent(stack, false)
	for ctrl: Control in content:
		ctrl.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)

	_build_footer(column, buttons_box, ok_btn)
	buttons_box.visible = false

	var _cv: int = dialog.visibility_changed.connect(_on_visibility_changed)
	var _ci: int = dialog.window_input.connect(_on_window_input)
	set_process(false)
	_sync_title()


func _build_title_bar(column: VBoxContainer) -> void:
	_title_bar = PanelContainer.new()
	_title_bar.name = "DialogTitleBar"
	_title_bar.custom_minimum_size = Vector2(0.0, float(LauncherTheme.DIALOG_TITLE_H))
	_title_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	var bar_sb: StyleBoxFlat = LauncherTheme.make_flat_box(
		LauncherTheme.SURFACE_RAISED,
		Color.TRANSPARENT,
		0,
		LauncherTheme.RADIUS_PANEL,
		0,
		0,
	)
	bar_sb.border_color = LauncherTheme.BG_DEEP
	bar_sb.border_width_bottom = 1
	_title_bar.add_theme_stylebox_override("panel", bar_sb)
	var _cg: int = _title_bar.gui_input.connect(_on_title_gui_input)
	column.add_child(_title_bar)

	var layer: Control = Control.new()
	layer.name = "TitleLayer"
	layer.mouse_filter = Control.MOUSE_FILTER_PASS
	_title_bar.add_child(layer)

	_title_label = Label.new()
	_title_label.name = "DialogTitle"
	_title_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title_label.clip_text = true
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_label.add_theme_font_override("font", LauncherTheme.bold_font())
	_title_label.add_theme_font_size_override("font_size", LauncherTheme.FONT_BODY)
	_title_label.add_theme_color_override("font_color", LauncherTheme.TEXT_PRIMARY)
	_title_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_label.offset_left = float(TITLE_SIDE_RESERVE)
	_title_label.offset_right = -float(TITLE_SIDE_RESERVE)
	_title_label.offset_bottom = -1.0
	layer.add_child(_title_label)

	_close_btn = Button.new()
	_close_btn.name = "DialogCloseButton"
	# No ToolButton variation: launcher tool buttons are FOCUS_NONE, this one is FOCUS_ALL.
	_close_btn.icon = LauncherTheme.icon_sized("x", LauncherTheme.ICON_SIZE)
	_close_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_close_btn.focus_mode = Control.FOCUS_ALL
	_close_btn.tooltip_text = "Close (Esc)"
	_close_btn.custom_minimum_size = Vector2(float(CLOSE_BTN), float(CLOSE_BTN))
	var pad: int = (CLOSE_BTN - LauncherTheme.ICON_SIZE) / 2
	_close_btn.add_theme_stylebox_override("normal", LauncherTheme.make_empty_box(pad, pad))
	_close_btn.add_theme_stylebox_override(
		"hover",
		LauncherTheme.make_flat_box(
			LauncherTheme.SURFACE_SELECTED,
			Color.TRANSPARENT,
			0,
			LauncherTheme.RADIUS,
			pad,
			pad,
		),
	)
	var pressed_sb: StyleBoxFlat = LauncherTheme.make_flat_box(
		LauncherTheme.BG_PRESSED,
		Color.TRANSPARENT,
		0,
		LauncherTheme.RADIUS,
		pad,
		pad,
	)
	_close_btn.add_theme_stylebox_override("pressed", pressed_sb)
	_close_btn.add_theme_stylebox_override("hover_pressed", pressed_sb)
	_close_btn.add_theme_stylebox_override("focus", LauncherTheme.focus_ring())
	_close_btn.add_theme_color_override("icon_normal_color", LauncherTheme.ICON_NORMAL)
	_close_btn.add_theme_color_override("icon_hover_color", LauncherTheme.ICON_HOVER)
	_close_btn.add_theme_color_override("icon_focus_color", LauncherTheme.ICON_HOVER)
	_close_btn.add_theme_color_override("icon_pressed_color", LauncherTheme.ICON_HOVER)
	_close_btn.add_theme_color_override("icon_hover_pressed_color", LauncherTheme.ICON_HOVER)
	_close_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_close_btn.offset_left = -float(CLOSE_RIGHT + CLOSE_BTN)
	_close_btn.offset_right = -float(CLOSE_RIGHT)
	_close_btn.offset_top = float(CLOSE_TOP)
	_close_btn.offset_bottom = float(CLOSE_TOP + CLOSE_BTN)
	var _cp: int = _close_btn.pressed.connect(close_dialog)
	layer.add_child(_close_btn)


func _build_footer(column: VBoxContainer, buttons_box: HBoxContainer, ok_btn: Button) -> void:
	_footer = PanelContainer.new()
	_footer.name = "DialogFooter"
	_footer.custom_minimum_size = Vector2(0.0, float(LauncherTheme.DIALOG_FOOTER_H))
	_footer_style = LauncherTheme.make_flat_box(
		LauncherTheme.BG_FOOTER,
		Color.TRANSPARENT,
		0,
		LauncherTheme.RADIUS_PANEL,
		LauncherTheme.SP_24,
		0,
	)
	_footer_style.border_color = LauncherTheme.BG_DEEP
	_footer_style.border_width_top = 1
	_footer_style.content_margin_top = 1.0
	_footer.add_theme_stylebox_override("panel", _footer_style)
	column.add_child(_footer)

	_footer_row = HBoxContainer.new()
	_footer_row.name = "FooterRow"
	_footer_row.add_theme_constant_override("separation", LauncherTheme.SP_8)
	_footer.add_child(_footer_row)

	_footer_meta = HBoxContainer.new()
	_footer_meta.name = "FooterMeta"
	_footer_meta.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_footer_meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_footer_meta.add_theme_constant_override("separation", LauncherTheme.SP_8)
	_footer_meta.clip_contents = true
	_footer_row.add_child(_footer_meta)

	var others: Array[Button] = []
	for child: Node in buttons_box.get_children():
		var btn: Button = child as Button
		if btn != null and btn != ok_btn:
			others.append(btn)
	for btn: Button in others:
		_adopt_footer_button(btn, false)
	_adopt_footer_button(ok_btn, true)


func _adopt_footer_button(btn: Button, primary: bool) -> void:
	btn.reparent(_footer_row, false)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.focus_mode = Control.FOCUS_ALL
	btn.custom_minimum_size = Vector2(float(BUTTON_MIN_W), float(LauncherTheme.CONTROL_H))
	btn.theme_type_variation = (
		LauncherTheme.VAR_PRIMARY_BUTTON if primary else LauncherTheme.VAR_GHOST_BUTTON
	)


## Adds a button to the footer, left of Primary (Ghost style). Returns it.
func add_footer_button(btn: Button) -> Button:
	_adopt_footer_button(btn, false)
	var ok_btn: Button = _dialog.get_ok_button()
	_footer_row.move_child(btn, ok_btn.get_index())
	return btn


## Closes like Esc / the window close request: hides and emits `canceled`.
func close_dialog() -> void:
	if _dialog != null and _dialog.visible:
		_dialog.notification(NOTIFICATION_WM_CLOSE_REQUEST)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_sync_title()


func _process(_delta: float) -> void:
	# The dialog title can change at any time (launcher verb, FileDialog mode); keep it in sync
	# while open. Cheap: one string compare per frame of an open dialog.
	_sync_title()


func _sync_title() -> void:
	if _dialog == null or _title_label == null:
		return
	var want: String = _dialog.atr(_dialog.title)
	if _title_label.text != want:
		_title_label.text = want
	if _close_btn != null:
		var tip: String = _dialog.atr("Close (Esc)")
		if _close_btn.tooltip_text != tip:
			_close_btn.tooltip_text = tip


func _on_visibility_changed() -> void:
	set_process(_dialog.visible)
	_dragging = false
	if not _dialog.visible:
		return
	_sync_title()
	_apply_initial_focus.call_deferred()


func _apply_initial_focus() -> void:
	if _dialog == null or not _dialog.visible or _dialog is FileDialog:
		return
	var target: Control = initial_focus
	if target == null or not target.is_visible_in_tree():
		target = _first_input(_body)
	if target == null:
		target = _dialog.get_ok_button()
	if target != null and target.is_visible_in_tree():
		target.grab_focus()


func _first_input(node: Node) -> Control:
	for child: Node in node.get_children():
		var ctrl: Control = child as Control
		if ctrl == null or not ctrl.visible:
			continue
		if ctrl.focus_mode == Control.FOCUS_ALL and _is_form_input(ctrl):
			return ctrl
		var deeper: Control = _first_input(ctrl)
		if deeper != null:
			return deeper
	return null


static func _is_form_input(ctrl: Control) -> bool:
	return (
		ctrl is LineEdit or ctrl is TextEdit or ctrl is OptionButton
		or ctrl is CheckButton or ctrl is CheckBox or ctrl is SpinBox
	)


func _on_window_input(event: InputEvent) -> void:
	if not enter_activates_primary or _dialog is FileDialog:
		return
	var key_ev: InputEventKey = event as InputEventKey
	if key_ev == null or not key_ev.pressed or key_ev.echo:
		return
	if key_ev.keycode != KEY_ENTER and key_ev.keycode != KEY_KP_ENTER:
		return
	var focus: Control = _dialog.gui_get_focus_owner()
	if focus is BaseButton or focus is LineEdit or focus is TextEdit:
		return
	var ok_btn: Button = _dialog.get_ok_button()
	if ok_btn.visible and not ok_btn.disabled:
		_dialog.set_input_as_handled()
		ok_btn.pressed.emit()


func _on_title_gui_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		_dragging = mb.pressed
		_title_bar.accept_event()
		return
	var mm: InputEventMouseMotion = event as InputEventMouseMotion
	if mm == null or not _dragging:
		return
	if (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
		_dragging = false
		return
	var host: Rect2i = LauncherDialogFit.host_rect(_dialog)
	var want: Vector2i = _dialog.position + Vector2i(mm.relative.round())
	var max_x: int = maxi(0, host.size.x - _dialog.size.x)
	var max_y: int = maxi(0, host.size.y - LauncherTheme.DIALOG_TITLE_H)
	_dialog.position = Vector2i(clampi(want.x, 0, max_x), clampi(want.y, 0, max_y))
	_title_bar.accept_event()
