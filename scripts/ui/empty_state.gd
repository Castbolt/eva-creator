class_name EvaEmptyState
extends CenterContainer
## Shared empty state (spec §15.5): icon, title, body, optional actions and hint, centred in the
## host rect with a 360 px column. Only the buttons take the mouse; the rest lets it through.

const MAX_W: float = 360.0
const ICON_PX: int = 32
const TITLE_LINE_H: int = 28
const BODY_LINE_H: int = 20
const ACTION_H: float = 32.0
const GAP_ICON: int = 16
const GAP_TITLE: int = 8
const GAP_BODY: int = 24
const GAP_ACTIONS: int = 16
const GAP_BUTTONS: int = 8

var _column: VBoxContainer = null
var _icon_rect: TextureRect = null
var _title: Label = null
var _body: Label = null
var _actions: HBoxContainer = null
var _hint: Label = null
var _host: Control = null


static func create(
	node_name: String,
	icon_name: String,
	title: String,
	body: String,
) -> EvaEmptyState:
	var state: EvaEmptyState = EvaEmptyState.new()
	state.name = node_name
	state._build(icon_name, title, body)
	return state


func get_title_label() -> Label:
	return _title


func get_body_label() -> Label:
	return _body


func get_actions() -> HBoxContainer:
	return _actions


func get_hint_label() -> Label:
	return _hint


func add_primary(node_name: String, text: String) -> Button:
	return _add_action(node_name, text, EvaEditorTheme.VAR_PRIMARY_BUTTON)


func add_ghost(node_name: String, text: String) -> Button:
	return _add_action(node_name, text, EvaEditorTheme.VAR_GHOST_BUTTON)


func set_hint(text: String) -> void:
	_hint.text = text
	_hint.visible = not text.is_empty()
	_refresh_gaps()


func _build(icon_name: String, title: String, body: String) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	_column = VBoxContainer.new()
	_column.name = "Column"
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.custom_minimum_size = Vector2(MAX_W, 0.0)
	_column.add_theme_constant_override("separation", 0)
	add_child(_column)

	_icon_rect = TextureRect.new()
	_icon_rect.name = "Icon"
	_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon_rect.texture = EvaEditorTheme.icon_sized(icon_name, ICON_PX) if not icon_name.is_empty() else null
	_icon_rect.visible = not icon_name.is_empty()
	_icon_rect.custom_minimum_size = Vector2(float(ICON_PX), float(ICON_PX))
	_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_icon_rect.self_modulate = EvaEditorTheme.ICON_NORMAL
	_column.add_child(_icon_rect)

	_title = _make_label("Title", title, EvaEditorTheme.FONT_TITLE, TITLE_LINE_H)
	_title.add_theme_font_override("font", EvaEditorTheme.bold_font())
	_title.add_theme_color_override("font_color", EvaEditorTheme.TEXT_PRIMARY)
	_title.custom_minimum_size = Vector2(0.0, float(TITLE_LINE_H))
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_column.add_child(_title)

	_body = _make_label("Body", body, EvaEditorTheme.FONT_BODY, BODY_LINE_H)
	_body.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_column.add_child(_body)

	_actions = HBoxContainer.new()
	_actions.name = "Actions"
	_actions.alignment = BoxContainer.ALIGNMENT_CENTER
	_actions.add_theme_constant_override("separation", GAP_BUTTONS)
	_actions.visible = false
	_column.add_child(_actions)

	_hint = _make_label("Hint", "", EvaEditorTheme.FONT_LABEL, 0)
	_hint.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	_hint.visible = false
	_column.add_child(_hint)
	_refresh_gaps()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PARENTED:
		_host = _find_width_host()
		if _host != null:
			var _cr: int = _host.resized.connect(_fit_column)
	elif what == NOTIFICATION_UNPARENTED:
		if _host != null and _host.resized.is_connected(_fit_column):
			_host.resized.disconnect(_fit_column)
		_host = null


## The control whose width does not depend on this one: the nearest ScrollContainer (its child
## grows with our minimum width), otherwise the parent.
func _find_width_host() -> Control:
	var node: Node = get_parent()
	while node != null:
		if node is ScrollContainer:
			return node as Control
		node = node.get_parent()
	return get_parent_control()


## The column is 360 wide at most and keeps a 16 px side margin in narrow hosts. The width
## comes from the host, never from this container, so the host can always shrink.
func _fit_column() -> void:
	if _host == null:
		return
	var avail: float = _host.size.x - 2.0 * float(EvaEditorTheme.SP_16)
	_column.custom_minimum_size.x = clampf(avail, 0.0, MAX_W)


func _make_label(node_name: String, text: String, font_size: int, line_h: int) -> Label:
	var lbl: Label = Label.new()
	lbl.name = node_name
	lbl.text = text
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", font_size)
	if line_h > 0:
		var font: Font = EvaEditorTheme.bold_font() if line_h == TITLE_LINE_H else EvaEditorTheme.base_font()
		var extra: int = line_h - roundi(font.get_height(font_size))
		lbl.add_theme_constant_override("line_spacing", maxi(0, extra))
	return lbl


func _add_action(node_name: String, text: String, variation: StringName) -> Button:
	var btn: Button = Button.new()
	btn.name = node_name
	btn.text = text
	btn.theme_type_variation = variation
	btn.custom_minimum_size = Vector2(0.0, ACTION_H)
	# Editor rule M-07: panel buttons never take keyboard focus from the canvas.
	btn.focus_mode = Control.FOCUS_NONE
	_actions.add_child(btn)
	_actions.visible = true
	_refresh_gaps()
	return btn


## Spacer gaps after each visible child (icon 16, title 8, body 24, actions 16).
func _refresh_gaps() -> void:
	for child: Node in _column.get_children():
		if child.name.begins_with("Gap"):
			_column.remove_child(child)
			child.queue_free()
	var items: Array[Control] = [_icon_rect, _title, _body, _actions, _hint]
	var gaps: Array[int] = [GAP_ICON, GAP_TITLE, GAP_BODY, GAP_ACTIONS, 0]
	var visible_items: Array[int] = []
	for i: int in range(items.size()):
		if items[i].visible:
			visible_items.append(i)
	for k: int in range(visible_items.size() - 1):
		var i: int = visible_items[k]
		var gap: Control = Control.new()
		gap.name = "Gap%d" % i
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gap.custom_minimum_size = Vector2(0.0, float(gaps[i]))
		_column.add_child(gap)
		_column.move_child(gap, items[i].get_index() + 1)
