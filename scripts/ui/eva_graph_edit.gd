class_name EvaGraphEdit
extends GraphEdit
## GraphEdit tuned for touchpads and mice without a middle button.
##
## Navigation (none of it needs the middle or right mouse button):
## - Two-finger swipe / mouse wheel pans on both axes (`SCROLL_PANS`), Shift swaps axes.
## - Ctrl + two-finger swipe / Ctrl + wheel zooms around the cursor; pinch zooms where the
##   platform delivers `InputEventMagnifyGesture` (handled by the built-in `ViewPanner`).
## - Space held: left-drag anywhere on the canvas pans, nodes included (nodes are neither
##   selected nor moved), independent of keyboard focus.
## - "Hand" toggle: left-drag on empty canvas pans; nodes and ports stay interactive.
## - Without Space/Hand left-drag on empty canvas keeps the default box selection.
## - "Fit all" zooms and scrolls so that every node is visible.
##
## The built-in menu bar is restyled as a floating toolbar: Add menu, delete, disconnect,
## auto layout | hand, fit, built-in zoom | snap, minimap. The built-in grid, snap, minimap and
## arrange buttons are hidden.

signal hand_mode_changed(enabled: bool)
signal add_node_requested(node_type: String, at_mouse: bool)
signal delete_node_requested()
signal disconnect_requested()
signal auto_layout_requested()
signal snap_toggled(enabled: bool)
signal minimap_toggled(enabled: bool)

const FIT_MARGIN_PX: float = 48.0
const FIT_MAX_ZOOM: float = 1.0
const CAMERA_TWEEN_SEC: float = 0.32
## §15.14 #1: the floating toolbar sits 8 px from the canvas top-left (the engine uses 10).
const TOOLBAR_INSET: Vector2 = Vector2(8.0, 8.0)
## §15.14 #2: zoom readout width so the toolbar does not jump between 9 % and 100 %.
const ZOOM_LABEL_MIN_W: float = 48.0
## Long dialogue chains are many thousands of pixels wide; the stock minimum (~0.23)
## cannot fit them, so allow zooming further out for an overview.
const MIN_ZOOM: float = 0.05
const PORT_HIT_MARGIN_PX: float = 16.0
const HOTZONE_OUTER_BASE: float = 16.0
const HOTZONE_OUTER_MAX_GRAPH: float = 24.0
const HOTZONE_INNER_BASE: float = 12.0
const HOTZONE_INNER_MAX_GRAPH: float = 40.0
const HOTZONE_MIN_HALF_H: float = 12.0
const WIRE_THICKNESS_PX: float = 2.0
const WIRE_CURVATURE: float = 0.5
## Below this canvas size the minimap button is disabled and the minimap hidden (spec §15.2).
const MINIMAP_MIN_CANVAS: Vector2 = Vector2(480.0, 320.0)
const MINIMAP_MIN_W: int = 160
const MINIMAP_MAX_W: int = 240
## Grid C (spec §0.9): custom 2x2 logical-px dots instead of Godot's fixed 3x3 screen-px DOTS.
## Dots scale with the UI scale factor (content_scale_factor), never with zoom.
const GRID_DOT_PX: float = 2.0
const GRID_MAJOR_EVERY: int = 5
## A dot row whose on-screen step is below this is not drawn (minor first, then major).
const GRID_MIN_SCREEN_STEP_PX: float = 12.0
## Add-menu order: digits 1..6 map to the first six types, START comes after a separator.
const ADD_MENU_TYPES: Array[String] = [
	NodeDef.TYPE_SPEECH,
	NodeDef.TYPE_CHOICE,
	NodeDef.TYPE_BRANCH,
	NodeDef.TYPE_SET_VAR,
	NodeDef.TYPE_COMMAND,
	NodeDef.TYPE_END,
	NodeDef.TYPE_START,
]
const ADD_MENU_LABELS: Array[String] = [
	"Speech",
	"Choice",
	"Branch",
	"Set variable",
	"Command",
	"End",
	"Start",
]

var _hand_mode: bool = false
var _space_held: bool = false
var _hand_dragging: bool = false
var _space_dragging: bool = false
var _hand_button: Button = null
var _fit_button: Button = null
var _add_menu: MenuButton = null
var _delete_button: Button = null
var _disconnect_button: Button = null
var _layout_button: Button = null
var _snap_button: Button = null
var _minimap_button: Button = null
var _zoom_buttons: Array[Button] = []
var _zoom_reset_button: Button = null
var _last_zoom_percent: int = -1
var _minimap_intent: bool = false
var _add_at_mouse: bool = false
var _add_mouse_graph_pos: Vector2 = Vector2.ZERO
var _drag_active: bool = false
var _drag_from_node: StringName = &""
var _drag_from_port: int = -1
var _drag_from_output: bool = true
var _hover_node: EvaGraphNode = null
var _hover_left: bool = false
var _hover_port: int = -1
var _empty_state: EvaEmptyState = null
var _scrollbars: Array[ScrollBar] = []
var _h_scroll: ScrollBar = null
var _v_scroll: ScrollBar = null
var _h_scroll_hidden: bool = false
var _v_scroll_hidden: bool = false
## §15.12 UX-4: canvas px per touchpad gesture px (Settings → Touchpad speed; Auto = 1.0).
var touchpad_speed: float = 1.0
var _camera_tween: Tween = null
var _minimap_ctrl: Control = null


## Port under a point (§15.12 double-click guard, §15.13 tooltip).
class PortHit:
	extends RefCounted

	var node: EvaGraphNode = null
	var is_input: bool = false
	var port: int = -1


func _init() -> void:
	panning_scheme = GraphEdit.SCROLL_PANS
	zoom_min = MIN_ZOOM


func _ready() -> void:
	show_grid = false
	show_grid_buttons = false
	show_arrange_button = false
	show_minimap_button = false
	show_zoom_buttons = true
	minimap_enabled = false
	minimap_opacity = 1.0
	connection_lines_thickness = WIRE_THICKNESS_PX
	connection_lines_antialiased = true
	connection_lines_curvature = WIRE_CURVATURE
	var _cds: int = connection_drag_started.connect(_on_connection_drag_started)
	var _cde: int = connection_drag_ended.connect(_on_connection_drag_ended)
	var _soc: int = scroll_offset_changed.connect(_on_scroll_offset_changed_redraw_grid)
	var menu: HBoxContainer = get_menu_hbox()
	menu.add_theme_constant_override("separation", 2)
	var top_layer: Control = menu.get_parent_control().get_parent_control()
	_h_scroll = top_layer.get_node_or_null("_h_scroll") as ScrollBar
	_v_scroll = top_layer.get_node_or_null("_v_scroll") as ScrollBar
	for bar: ScrollBar in [_h_scroll, _v_scroll]:
		if bar != null:
			_scrollbars.append(bar)
	for internal: Node in get_children(true):
		if internal.is_class("GraphEditMinimap"):
			_minimap_ctrl = internal as Control
	# Godot 4.7 places a hidden Label before the three built-in zoom Buttons (out, reset, in).
	var builtin_tips: Array[String] = ["Zoom out", "Reset zoom", "Zoom in"]
	_zoom_buttons.clear()
	for child: Node in menu.get_children():
		if child is Button and _zoom_buttons.size() < 3:
			_zoom_buttons.append(child as Button)
	for i: int in range(_zoom_buttons.size()):
		var zb: Button = _zoom_buttons[i]
		zb.theme_type_variation = EvaEditorTheme.VAR_CANVAS_TOOL_BUTTON
		zb.focus_mode = Control.FOCUS_NONE
		zb.tooltip_text = builtin_tips[i]
		zb.custom_minimum_size = Vector2(
			float(EvaEditorTheme.CANVAS_BTN),
			float(EvaEditorTheme.CANVAS_BTN),
		)
	if _zoom_buttons.size() >= 2:
		_zoom_reset_button = _zoom_buttons[1]
		_zoom_reset_button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_zoom_reset_button.icon = null
		_zoom_reset_button.add_theme_font_override("font", EvaEditorTheme.mono_font())
		_zoom_reset_button.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_DATA)
		for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			_zoom_reset_button.add_theme_color_override(state, EvaEditorTheme.TEXT_PRIMARY)
		_zoom_reset_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		_zoom_reset_button.custom_minimum_size.x = ZOOM_LABEL_MIN_W
		_sync_zoom_reset_label()

	_add_menu = MenuButton.new()
	_add_menu.name = "AddNodeMenu"
	_add_menu.text = "Add"
	_add_menu.icon = EvaEditorTheme.icon("square-plus")
	_add_menu.tooltip_text = "Add node"
	_add_menu.theme_type_variation = EvaEditorTheme.VAR_MENU_TOOL_BUTTON
	_add_menu.add_theme_constant_override("icon_max_width", EvaEditorTheme.ICON_SIZE_SMALL)
	_add_menu.add_theme_stylebox_override("normal", _add_menu_box(Color.TRANSPARENT))
	_add_menu.add_theme_stylebox_override("hover", _add_menu_box(EvaEditorTheme.BG_HOVER))
	_add_menu.add_theme_stylebox_override("pressed", _add_menu_box(EvaEditorTheme.BG_SELECTED))
	_add_menu.focus_mode = Control.FOCUS_NONE
	_add_menu.set_disable_shortcuts(true)
	_add_menu.custom_minimum_size = Vector2(0.0, float(EvaEditorTheme.CANVAS_BTN))
	var chevron: TextureRect = TextureRect.new()
	chevron.texture = EvaEditorTheme.icon("chevron-down")
	chevron.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	chevron.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	chevron.modulate = EvaEditorTheme.ICON_NORMAL
	chevron.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chevron.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	chevron.offset_left = -22.0
	chevron.offset_right = -8.0
	chevron.offset_top = -7.0
	chevron.offset_bottom = 7.0
	_add_menu.add_child(chevron)
	var popup: PopupMenu = _add_menu.get_popup()
	for i: int in range(ADD_MENU_TYPES.size()):
		if i == ADD_MENU_TYPES.size() - 1:
			popup.add_separator()
		var node_type: String = ADD_MENU_TYPES[i]
		popup.add_icon_item(
			_make_dot(EvaEditorTheme.get_node_header_color(node_type)),
			ADD_MENU_LABELS[i],
			i,
		)
		if i < 6:
			popup.set_item_accelerator(popup.get_item_index(i), KEY_1 + i)
	var _cp: int = popup.id_pressed.connect(_on_add_menu_id)
	var _ch: int = popup.popup_hide.connect(
		func() -> void:
			call_deferred("_clear_add_at_mouse"),
	)
	menu.add_child(_add_menu)
	menu.move_child(_add_menu, 0)

	var pos: int = 1
	pos = _insert(menu, _make_separator(), pos)
	_delete_button = _make_tool(
		"DeleteNodeButton",
		"trash-2",
		"Delete selected node",
		_keys([KEY_DELETE, KEY_BACKSPACE], false, false),
	)
	var _cd: int = _delete_button.pressed.connect(
		func() -> void:
			delete_node_requested.emit(),
	)
	pos = _insert(menu, _delete_button, pos)
	_disconnect_button = _make_tool(
		"DisconnectButton",
		"unlink",
		"Disconnect links of selected node",
		null,
	)
	var _cx: int = _disconnect_button.pressed.connect(
		func() -> void:
			disconnect_requested.emit(),
	)
	pos = _insert(menu, _disconnect_button, pos)
	_layout_button = _make_tool(
		"AutoLayoutButton",
		"network",
		"Auto layout",
		_ctrl_key(KEY_L, true, true),
	)
	var _cl: int = _layout_button.pressed.connect(
		func() -> void:
			auto_layout_requested.emit(),
	)
	pos = _insert(menu, _layout_button, pos)
	pos = _insert(menu, _make_separator(), pos)

	_hand_button = _make_tool("HandButton", "hand", "", _ctrl_key(KEY_H, false, false))
	_hand_button.toggle_mode = true
	var _ct: int = _hand_button.toggled.connect(set_hand_mode)
	pos = _insert(menu, _hand_button, pos)
	_fit_button = _make_tool("FitButton", "scan", "Fit all nodes", _ctrl_key(KEY_1, false, true))
	var _cf: int = _fit_button.pressed.connect(zoom_to_fit)
	pos = _insert(menu, _fit_button, pos)

	menu.add_child(_make_separator())
	_snap_button = _make_tool("SnapButton", "magnet", "Snap to grid", null)
	_snap_button.toggle_mode = true
	_snap_button.set_pressed_no_signal(snapping_enabled)
	var _cs: int = _snap_button.toggled.connect(
		func(on: bool) -> void:
			snapping_enabled = on
			snap_toggled.emit(on),
	)
	menu.add_child(_snap_button)
	_minimap_button = _make_tool("MinimapButton", "map", "", _ctrl_key(KEY_M, false, false))
	# The tooltip names the shortcut itself (spec §15.2 wording).
	_minimap_button.shortcut_in_tooltip = false
	_minimap_button.toggle_mode = true
	var _cm: int = _minimap_button.toggled.connect(
		func(on: bool) -> void:
			set_minimap_intent(on)
			minimap_toggled.emit(on),
	)
	menu.add_child(_minimap_button)
	var _cr: int = resized.connect(_update_minimap)
	refresh_texts()


func refresh_texts() -> void:
	if _hand_button == null:
		return
	_hand_button.tooltip_text = (
		tr("Hand tool — drag empty canvas to pan") + "\n"
		+ tr(
			"Hold Space to pan anywhere · Two fingers scroll · Ctrl + two fingers or pinch to zoom"
		)
	)
	_disconnect_button.tooltip_text = (
		tr("Disconnect links of selected node") + "\n"
		+ tr("Tip: drag a link off its input port to remove just that one.")
	)
	_update_minimap_tooltip()


func get_add_menu() -> MenuButton:
	return _add_menu


func get_delete_button() -> Button:
	return _delete_button


func get_disconnect_button() -> Button:
	return _disconnect_button


func get_auto_layout_button() -> Button:
	return _layout_button


func get_snap_button() -> Button:
	return _snap_button


## §15.5: the canvas empty state, shown while the graph has no nodes.
func set_empty_state(state: EvaEmptyState) -> void:
	_empty_state = state
	add_child(state)
	move_child(state, 0)
	_refresh_canvas_chrome()


func get_empty_state() -> EvaEmptyState:
	return _empty_state


func get_scrollbars() -> Array[ScrollBar]:
	return _scrollbars


func get_graph_node_count() -> int:
	var count: int = 0
	for child: Node in get_children():
		if child is GraphElement and not child.is_queued_for_deletion():
			count += 1
	return count


func _process(_delta: float) -> void:
	_refresh_canvas_chrome()


## §15.5 empty state and P2-7 / R-P2-05 scrollbars: hide each scrollbar independently when
## the graph is empty or fits along that axis, so an unused vertical scrollbar never sits near
## rightmost CHOICE output port hotzones.
func _refresh_canvas_chrome() -> void:
	var empty: bool = get_graph_node_count() == 0
	if _empty_state != null and _empty_state.visible != empty:
		_empty_state.visible = empty
	var content: Rect2 = get_content_rect() if not empty else Rect2()
	var view: Rect2 = Rect2(scroll_offset / maxf(zoom, 0.01), size / maxf(zoom, 0.01))
	var hide_h: bool = (
		empty
		or (
			view.position.x <= content.position.x - FIT_MARGIN_PX
			and view.end.x >= content.end.x + FIT_MARGIN_PX
		)
	)
	var hide_v: bool = (
		empty
		or (
			view.position.y <= content.position.y - FIT_MARGIN_PX
			and view.end.y >= content.end.y + FIT_MARGIN_PX
		)
	)
	if _h_scroll != null and hide_h != _h_scroll_hidden:
		_h_scroll_hidden = hide_h
		_set_scrollbar_hidden(_h_scroll, hide_h)
	if _v_scroll != null and hide_v != _v_scroll_hidden:
		_v_scroll_hidden = hide_v
		_set_scrollbar_hidden(_v_scroll, hide_v)


static func _set_scrollbar_hidden(bar: ScrollBar, hidden: bool) -> void:
	bar.modulate.a = 0.0 if hidden else 1.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE if hidden else Control.MOUSE_FILTER_STOP


func get_minimap_button() -> Button:
	return _minimap_button


func get_zoom_buttons() -> Array[Button]:
	return _zoom_buttons


func _sync_zoom_reset_label() -> void:
	if _zoom_reset_button == null:
		return
	var pct: int = roundi(zoom * 100.0)
	if pct != _last_zoom_percent:
		_last_zoom_percent = pct
		_zoom_reset_button.text = "%d%%" % pct
		for child: Node in get_children():
			if child is EvaGraphNode:
				(child as EvaGraphNode).queue_redraw()
	if _zoom_reset_button.icon != null:
		_zoom_reset_button.icon = null


## Hotzone B outer extent in graph units at zoom `z`: min(16 / min(z, 1), 24).
static func hotzone_outer_graph(z: float) -> float:
	return minf(HOTZONE_OUTER_BASE / clampf(z, 0.01, 1.0), HOTZONE_OUTER_MAX_GRAPH)


## Hotzone B inner extent in graph units at zoom `z`: min(12 / min(z, 1), 40).
static func hotzone_inner_graph(z: float) -> float:
	return minf(HOTZONE_INNER_BASE / clampf(z, 0.01, 1.0), HOTZONE_INNER_MAX_GRAPH)


## Hotzone B total on-screen width in logical pixels at zoom `z`.
static func hotzone_screen_width(z: float) -> float:
	var safe_z: float = maxf(z, 0.01)
	return (hotzone_outer_graph(safe_z) + hotzone_inner_graph(safe_z)) * safe_z


func _is_in_input_hotzone(in_node: Object, in_port: int, mouse_position: Vector2) -> bool:
	return _is_in_port_hotzone(in_node, in_port, false, mouse_position)


func _is_in_output_hotzone(in_node: Object, in_port: int, mouse_position: Vector2) -> bool:
	return _is_in_port_hotzone(in_node, in_port, true, mouse_position)


func _is_node_hover_valid(
	from_node: StringName,
	_from_port: int,
	to_node: StringName,
	_to_port: int,
) -> bool:
	return from_node != to_node


func _is_in_port_hotzone(
	in_node: Object,
	port_idx: int,
	is_output: bool,
	mouse_position: Vector2,
) -> bool:
	if not (in_node is GraphNode):
		return false
	var gn: GraphNode = in_node as GraphNode
	var count: int = gn.get_output_port_count() if is_output else gn.get_input_port_count()
	if port_idx < 0 or port_idx >= count:
		return false
	var safe_z: float = maxf(zoom, 0.01)
	var node_origin: Vector2 = gn.position / safe_z
	var port_local: Vector2 = (
		gn.get_output_port_position(port_idx) if is_output else gn.get_input_port_position(port_idx)
	)
	var port_center: Vector2 = node_origin + port_local
	var outer: float = hotzone_outer_graph(safe_z)
	var inner: float = hotzone_inner_graph(safe_z)
	var dx: float = mouse_position.x - port_center.x
	if is_output:
		if dx < -inner or dx > outer:
			return false
	else:
		if dx < -outer or dx > inner:
			return false
	var half_h: float = _port_half_height_graph(gn, port_idx, is_output)
	var dy_self: float = absf(mouse_position.y - port_center.y)
	if dy_self > half_h:
		return false
	# Nearest port centre wins when neighbouring row zones meet or overlap.
	for other: int in range(count):
		if other == port_idx:
			continue
		var other_local: Vector2 = (
			gn.get_output_port_position(other) if is_output else gn.get_input_port_position(other)
		)
		var other_center: Vector2 = node_origin + other_local
		var other_half_h: float = _port_half_height_graph(gn, other, is_output)
		var dy_other: float = absf(mouse_position.y - other_center.y)
		if dy_other > other_half_h:
			continue
		if dy_other < dy_self - 0.001:
			return false
		if absf(dy_other - dy_self) <= 0.001 and other < port_idx:
			return false
	return true


func _port_half_height_graph(gn: GraphNode, port_idx: int, is_output: bool) -> float:
	var slot_idx: int = (
		gn.get_output_port_slot(port_idx) if is_output else gn.get_input_port_slot(port_idx)
	)
	var row_h: float = 0.0
	if slot_idx >= 0 and slot_idx < gn.get_child_count():
		var child_ctrl: Control = gn.get_child(slot_idx) as Control
		if child_ctrl != null:
			row_h = child_ctrl.size.y
	var sep: float = float(gn.get_theme_constant("separation"))
	return maxf((row_h + sep) * 0.5, HOTZONE_MIN_HALF_H)


func _on_connection_drag_started(from_node: StringName, from_port: int, is_output: bool) -> void:
	_clear_all_port_hover()
	_drag_active = true
	_drag_from_node = from_node
	_drag_from_port = from_port
	_drag_from_output = is_output
	var src: EvaGraphNode = get_node_or_null(NodePath(from_node)) as EvaGraphNode
	if src != null:
		src.set_port_hot(not is_output, from_port, true)


func _on_connection_drag_ended() -> void:
	_drag_active = false
	_drag_from_node = &""
	_drag_from_port = -1
	_clear_all_port_hover()


func _clear_all_port_hover() -> void:
	_hover_node = null
	_hover_port = -1
	for child: Node in get_children():
		if child is EvaGraphNode:
			(child as EvaGraphNode).clear_port_interaction_states()


## Port whose hot zone contains `local_pos` (GraphEdit local px), topmost node first.
func find_port_at(local_pos: Vector2) -> PortHit:
	var mouse_graph: Vector2 = local_pos / maxf(zoom, 0.01)
	var children: Array[Node] = get_children()
	for i: int in range(children.size() - 1, -1, -1):
		var gn: EvaGraphNode = children[i] as EvaGraphNode
		if gn == null or not gn.visible:
			continue
		for p: int in range(gn.get_input_port_count()):
			if _is_in_port_hotzone(gn, p, false, mouse_graph):
				return _port_hit(gn, true, p)
		for p: int in range(gn.get_output_port_count()):
			if _is_in_port_hotzone(gn, p, true, mouse_graph):
				return _port_hit(gn, false, p)
	return null


## §15.13 tooltip for the port under `local_pos` (GraphEdit local px); "" when there is
## no port or while a wire is dragged or the canvas is panned.
func port_tooltip_at(local_pos: Vector2) -> String:
	if _drag_active or _space_held or _space_dragging or _hand_dragging:
		return ""
	var hit: PortHit = find_port_at(local_pos)
	if hit == null:
		return ""
	var gname: StringName = hit.node.name
	var links: Array[Dictionary] = get_connection_list()
	if hit.is_input:
		var incoming: int = 0
		for c: Dictionary in links:
			if c["to_node"] == gname and c["to_port"] == hit.port:
				incoming += 1
		if incoming == 0:
			return tr("Drop a wire here")
		return tr_n("%d incoming link", "%d incoming links", incoming) % incoming
	for c: Dictionary in links:
		if c["from_node"] == gname and c["from_port"] == hit.port:
			var to_name: StringName = c["to_node"]
			var target: EvaGraphNode = get_node_or_null(NodePath(to_name)) as EvaGraphNode
			var target_id: String = target.get_node_id_text() if target != null else str(to_name)
			return tr("Connected to %s · drag to reconnect") % target_id
	return tr("Drag to connect")


func _get_tooltip(at_position: Vector2) -> String:
	var port_tip: String = port_tooltip_at(at_position)
	return port_tip if not port_tip.is_empty() else tooltip_text


static func _port_hit(gn: EvaGraphNode, is_input: bool, port: int) -> PortHit:
	var hit: PortHit = PortHit.new()
	hit.node = gn
	hit.is_input = is_input
	hit.port = port
	return hit


func _update_port_hover(local_pos: Vector2) -> void:
	var safe_z: float = maxf(zoom, 0.01)
	var mouse_graph: Vector2 = local_pos / safe_z
	if _drag_active:
		_update_drag_target(mouse_graph)
		return

	if _space_held or _space_dragging or _hand_dragging:
		_clear_all_port_hover()
		return

	var hit: PortHit = find_port_at(local_pos)
	var hit_node: EvaGraphNode = hit.node if hit != null else null
	var hit_left: bool = hit.is_input if hit != null else false
	var hit_port: int = hit.port if hit != null else -1

	if hit_node == _hover_node and hit_left == _hover_left and hit_port == _hover_port:
		return
	if _hover_node != null and is_instance_valid(_hover_node) and _hover_port >= 0:
		_hover_node.set_port_hot(_hover_left, _hover_port, false)
	_hover_node = hit_node
	_hover_left = hit_left
	_hover_port = hit_port
	if _hover_node != null and _hover_port >= 0:
		_hover_node.set_port_hot(_hover_left, _hover_port, true)


## Marks the port under the cursor during a connection drag (spec §6.1, §6.2 steps 5-6):
## a compatible opposite-side port is hot; an opposite-side port that fails the connection
## check, or any same-side port (outputs never connect to outputs), is invalid (no snap).
func _update_drag_target(mouse_graph: Vector2) -> void:
	var target_node: EvaGraphNode = null
	var target_port: int = -1
	var target_left: bool = false
	var target_ok: bool = false
	var opposite_is_output: bool = not _drag_from_output
	var src_gn: EvaGraphNode = get_node_or_null(NodePath(_drag_from_node)) as EvaGraphNode
	var children: Array[Node] = get_children()
	for i: int in range(children.size() - 1, -1, -1):
		var gn: EvaGraphNode = children[i] as EvaGraphNode
		if gn == null or not gn.visible:
			continue
		var opposite_count: int = (
			gn.get_output_port_count() if opposite_is_output else gn.get_input_port_count()
		)
		for p: int in range(opposite_count):
			if _is_in_port_hotzone(gn, p, opposite_is_output, mouse_graph):
				target_node = gn
				target_port = p
				target_left = not opposite_is_output
				target_ok = _is_drag_target_valid(src_gn, gn, p)
				break
		if target_node != null:
			break
		var same_count: int = (
			gn.get_output_port_count() if _drag_from_output else gn.get_input_port_count()
		)
		for p: int in range(same_count):
			if gn == src_gn and p == _drag_from_port:
				continue
			if _is_in_port_hotzone(gn, p, _drag_from_output, mouse_graph):
				target_node = gn
				target_port = p
				target_left = not _drag_from_output
				target_ok = false
				break
		if target_node != null:
			break
	for child: Node in children:
		var gn: EvaGraphNode = child as EvaGraphNode
		if gn != null:
			gn.clear_port_interaction_states()
	if src_gn != null:
		src_gn.set_port_hot(not _drag_from_output, _drag_from_port, true)
	if target_node != null and target_port >= 0:
		if target_ok:
			target_node.set_port_hot(target_left, target_port, true)
		else:
			target_node.set_port_invalid(target_left, target_port, true)


func _is_drag_target_valid(src_gn: EvaGraphNode, dst_gn: EvaGraphNode, dst_port: int) -> bool:
	if src_gn == null or dst_gn == null:
		return false
	var from_n: StringName = _drag_from_node if _drag_from_output else dst_gn.name
	var from_p: int = _drag_from_port if _drag_from_output else dst_port
	var to_n: StringName = dst_gn.name if _drag_from_output else _drag_from_node
	var to_p: int = dst_port if _drag_from_output else _drag_from_port
	var from_gn: EvaGraphNode = src_gn if _drag_from_output else dst_gn
	var to_gn: EvaGraphNode = dst_gn if _drag_from_output else src_gn
	if not _is_node_hover_valid(from_n, from_p, to_n, to_p):
		return false
	var from_type: int = from_gn.get_output_port_type(from_p)
	var to_type: int = to_gn.get_input_port_type(to_p)
	# Same rule GraphEdit applies before emitting connection_request: equal port types always
	# connect (is_valid_connection_type() only covers registered cross-type pairs).
	return (
		from_type == to_type or dst_gn.is_ignoring_valid_connection_type()
		or is_valid_connection_type(from_type, to_type)
	)


func is_minimap_intent() -> bool:
	return _minimap_intent


## User intent; the minimap is shown only on a canvas of at least MINIMAP_MIN_CANVAS.
func set_minimap_intent(enabled: bool) -> void:
	_minimap_intent = enabled
	if _minimap_button != null and _minimap_button.button_pressed != enabled:
		_minimap_button.set_pressed_no_signal(enabled)
	_update_minimap()


func set_snapping(enabled: bool) -> void:
	snapping_enabled = enabled
	if _snap_button != null and _snap_button.button_pressed != enabled:
		_snap_button.set_pressed_no_signal(enabled)


## Opens the Add popup at the mouse pointer; the chosen node is created there.
func open_add_menu_at_mouse(viewport_mouse: Vector2 = Vector2(-1.0, -1.0)) -> void:
	if _add_menu == null:
		return
	_add_at_mouse = true
	var mouse: Vector2 = (
		viewport_mouse if viewport_mouse.x >= 0.0 else get_viewport().get_mouse_position()
	)
	var local_mouse: Vector2 = get_global_transform().affine_inverse() * mouse
	_add_mouse_graph_pos = local_to_graph(local_mouse)
	var popup: PopupMenu = _add_menu.get_popup()
	var screen_pos: Vector2 = get_viewport().get_screen_transform() * mouse
	var win: Window = get_window()
	popup.popup(
		Rect2i(
			Vector2i(screen_pos) + (win.position if not win.is_embedded() else Vector2i.ZERO),
			Vector2i.ZERO,
		)
	)


func get_add_mouse_graph_pos() -> Vector2:
	return _add_mouse_graph_pos


func _clear_add_at_mouse() -> void:
	_add_at_mouse = false


## Graph (unzoomed) coordinates of a GraphEdit-local point.
func local_to_graph(local_pos: Vector2) -> Vector2:
	return (scroll_offset + local_pos) / maxf(zoom, 0.01)


## Minimap size for a canvas `canvas_w` px wide: 16-px steps between 160 and 240, 5:8 aspect,
## height a multiple of 4 (spec §15.2).
static func minimap_size_for(canvas_w: float) -> Vector2:
	var w: int = clampi(16 * floori(canvas_w / 64.0), MINIMAP_MIN_W, MINIMAP_MAX_W)
	var h: int = 4 * floori(float(w) * 5.0 / 32.0 + 0.5)
	return Vector2(float(w), float(h))


func is_minimap_available() -> bool:
	return size.x >= MINIMAP_MIN_CANVAS.x and size.y >= MINIMAP_MIN_CANVAS.y


func _update_minimap() -> void:
	var available: bool = is_minimap_available()
	var want_size: Vector2 = minimap_size_for(size.x)
	if minimap_size != want_size:
		minimap_size = want_size
	var want: bool = _minimap_intent and available
	if minimap_enabled != want:
		minimap_enabled = want
	if _minimap_button != null and _minimap_button.disabled == available:
		_minimap_button.disabled = not available
	_update_minimap_tooltip()


func _update_minimap_tooltip() -> void:
	if _minimap_button == null:
		return
	var tip: String
	if not is_minimap_available():
		tip = tr(
			"Minimap needs a canvas at least 480 × 320 px. Widen the window or narrow the side panels."
		)
	elif _minimap_intent:
		tip = tr("Hide minimap (M)")
	else:
		tip = tr("Minimap (M)")
	if _minimap_button.tooltip_text != tip:
		_minimap_button.tooltip_text = tip


func _on_add_menu_id(id: int) -> void:
	if id < 0 or id >= ADD_MENU_TYPES.size():
		return
	var at_mouse: bool = _add_at_mouse
	_add_at_mouse = false
	add_node_requested.emit(ADD_MENU_TYPES[id], at_mouse)


func _make_tool(node_name: String, icon_name: String, tip: String, sc: Shortcut) -> Button:
	var btn: Button = Button.new()
	btn.name = node_name
	btn.icon = EvaEditorTheme.icon(icon_name)
	btn.tooltip_text = tip
	btn.theme_type_variation = EvaEditorTheme.VAR_CANVAS_TOOL_BUTTON
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(
		float(EvaEditorTheme.CANVAS_BTN),
		float(EvaEditorTheme.CANVAS_BTN),
	)
	if sc != null:
		btn.shortcut = sc
		btn.shortcut_in_tooltip = true
		btn.shortcut_feedback = false
		btn.shortcut_context = self
	return btn


func _make_separator() -> VSeparator:
	var sep: VSeparator = VSeparator.new()
	sep.add_theme_constant_override("separation", 7)
	return sep


static func _insert(menu: HBoxContainer, child: Control, pos: int) -> int:
	menu.add_child(child)
	menu.move_child(child, pos)
	return pos + 1


static func _ctrl_key(key: Key, ctrl: bool, shift: bool) -> Shortcut:
	return _keys([key], ctrl, shift)


static func _keys(keys: Array[Key], ctrl: bool, shift: bool) -> Shortcut:
	var sc: Shortcut = Shortcut.new()
	var evs: Array = []
	for key: Key in keys:
		var ev: InputEventKey = InputEventKey.new()
		ev.keycode = key
		ev.command_or_control_autoremap = ctrl
		ev.shift_pressed = shift
		evs.append(ev)
	sc.events = evs
	return sc


static func _add_menu_box(bg: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = EvaEditorTheme.make_flat_box(
		bg,
		Color.TRANSPARENT,
		0,
		EvaEditorTheme.RADIUS,
		8,
		5,
	)
	sb.content_margin_right = 26.0
	return sb


func _on_scroll_offset_changed_redraw_grid(_offset: Vector2) -> void:
	queue_redraw()


## Canvas-to-device-pixel transform of the grid, including the window content scale (UI scale).
## get_screen_transform() leaves content_scale_factor out, so at 1.25 the dots were sized and
## snapped for 1x and flickered between 2 and 3 device px while panning (QA Pass 4 B-03).
func grid_device_transform() -> Transform2D:
	return get_viewport().get_final_transform() * get_global_transform_with_canvas()


func _draw() -> void:
	var xf: Transform2D = grid_device_transform()
	var pts: Array[PackedVector2Array] = grid_dot_points(
		scroll_offset,
		size,
		zoom,
		float(snapping_distance),
		xf.get_scale().x,
		xf.origin,
	)
	var dot_w: float = device_snapped_len(GRID_DOT_PX, xf.get_scale().x)
	if not pts[0].is_empty():
		draw_multiline(pts[0], get_theme_color("grid_minor"), dot_w)
	if not pts[1].is_empty():
		draw_multiline(pts[1], get_theme_color("grid_major"), dot_w)


## Returns [minor, major] segment lists for draw_multiline: each dot is a horizontal segment of
## GRID_DOT_PX length drawn GRID_DOT_PX wide, centred on a grid point and snapped to device pixels.
static func grid_dot_points(
	offset: Vector2,
	view_size: Vector2,
	z: float,
	step_graph: float,
	device_scale: float,
	device_origin: Vector2,
) -> Array[PackedVector2Array]:
	var minor: PackedVector2Array = PackedVector2Array()
	var major: PackedVector2Array = PackedVector2Array()
	var step: float = maxf(step_graph, 1.0) * maxf(z, 0.01)
	if step * float(GRID_MAJOR_EVERY) < GRID_MIN_SCREEN_STEP_PX:
		return [minor, major]
	var with_minor: bool = step >= GRID_MIN_SCREEN_STEP_PX
	var stride: int = 1 if with_minor else GRID_MAJOR_EVERY
	var ds: float = maxf(device_scale, 0.01)
	var dot: float = device_snapped_len(GRID_DOT_PX, ds)
	var half: float = dot * 0.5
	var first_x: int = floori(offset.x / step)
	var first_y: int = floori(offset.y / step)
	if not with_minor:
		first_x = floori(float(first_x) / float(GRID_MAJOR_EVERY)) * GRID_MAJOR_EVERY
		first_y = floori(float(first_y) / float(GRID_MAJOR_EVERY)) * GRID_MAJOR_EVERY
	var last_x: int = ceili((offset.x + view_size.x) / step)
	var last_y: int = ceili((offset.y + view_size.y) / step)
	for gy: int in range(first_y, last_y + 1, stride):
		var y_major: bool = posmod(gy, GRID_MAJOR_EVERY) == 0
		var sy: float = _device_snapped(float(gy) * step - offset.y - half, ds, device_origin.y)
		for gx: int in range(first_x, last_x + 1, stride):
			var is_major: bool = y_major and posmod(gx, GRID_MAJOR_EVERY) == 0
			if not is_major and not with_minor:
				continue
			var sx: float = _device_snapped(float(gx) * step - offset.x - half, ds, device_origin.x)
			# Packed arrays are value types: push into the named local, never through an alias.
			if is_major:
				var _ma: bool = major.push_back(Vector2(sx, sy + half))
				var _mb: bool = major.push_back(Vector2(sx + dot, sy + half))
			else:
				var _na: bool = minor.push_back(Vector2(sx, sy + half))
				var _nb: bool = minor.push_back(Vector2(sx + dot, sy + half))
	return [minor, major]


static func _device_snapped(local: float, ds: float, device_origin: float) -> float:
	return (roundf(local * ds + device_origin) - device_origin) / ds


static func device_snapped_len(local_len: float, ds: float) -> float:
	var safe_ds: float = maxf(ds, 0.01)
	return maxf(roundf(local_len * safe_ds), 1.0) / safe_ds


static func _make_dot(col: Color) -> ImageTexture:
	var px: int = 16
	var img: Image = Image.create_empty(px, px, false, Image.FORMAT_RGBA8)
	for y: int in range(2, px - 2):
		for x: int in range(2, px - 2):
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_space_held = false
		_hand_dragging = false
		_space_dragging = false
		if not _drag_active:
			_clear_all_port_hover()
	elif what == NOTIFICATION_MOUSE_EXIT:
		if not _drag_active:
			_clear_all_port_hover()
	elif what == NOTIFICATION_THEME_CHANGED or what == NOTIFICATION_DRAW:
		_sync_zoom_reset_label()
		_place_toolbar()
	elif what == NOTIFICATION_RESIZED:
		_place_toolbar()


## §15.14 #1: keep the floating toolbar at (8, 8); the engine re-places it at (10, 10).
func _place_toolbar() -> void:
	var panel: Control = get_menu_hbox().get_parent_control()
	if panel != null and panel.position != TOOLBAR_INSET:
		panel.position = TOOLBAR_INSET


func get_zoom_label() -> Button:
	return _zoom_reset_button


func get_hand_button() -> Button:
	return _hand_button


func get_fit_button() -> Button:
	return _fit_button


func is_hand_mode() -> bool:
	return _hand_mode


func set_hand_mode(enabled: bool) -> void:
	if _hand_mode == enabled:
		return
	_hand_mode = enabled
	if not enabled:
		_hand_dragging = false
	mouse_default_cursor_shape = Control.CURSOR_DRAG if enabled else Control.CURSOR_ARROW
	if _hand_button != null and _hand_button.button_pressed != enabled:
		_hand_button.set_pressed_no_signal(enabled)
	hand_mode_changed.emit(enabled)


func is_space_held() -> bool:
	return _space_held


func is_hand_dragging() -> bool:
	return _hand_dragging or _space_dragging


## Returns true if `local_pos` (GraphEdit local coordinates) hits no graph element or port.
func is_empty_canvas_point(local_pos: Vector2) -> bool:
	var margin: float = hotzone_outer_graph(zoom) * maxf(zoom, 0.01)
	for child: Node in get_children():
		if not (child is GraphElement):
			continue
		var element: GraphElement = child as GraphElement
		if not element.visible:
			continue
		var screen_rect: Rect2 = Rect2(
			element.position_offset * zoom - scroll_offset,
			element.size * zoom,
		)
		if screen_rect.grow(margin).has_point(local_pos):
			return false
	return true


## Returns the bounding rectangle of all graph elements in graph (unzoomed) coordinates.
func get_content_rect() -> Rect2:
	var has_any: bool = false
	var bounds: Rect2 = Rect2()
	for child: Node in get_children():
		if not (child is GraphElement):
			continue
		var element: GraphElement = child as GraphElement
		if not element.visible:
			continue
		var rect: Rect2 = Rect2(element.position_offset, element.size)
		bounds = rect if not has_any else bounds.merge(rect)
		has_any = true
	return bounds


func zoom_to_fit() -> void:
	var content: Rect2 = get_content_rect()
	if content.size == Vector2.ZERO or size.x <= 1.0 or size.y <= 1.0:
		return
	var avail: Vector2 = (size - Vector2(FIT_MARGIN_PX, FIT_MARGIN_PX) * 2.0).max(Vector2.ONE)
	var fit: Vector2 = avail / content.size.max(Vector2.ONE)
	zoom = clampf(minf(minf(fit.x, fit.y), FIT_MAX_ZOOM), zoom_min, zoom_max)
	scroll_offset = content.get_center() * zoom - size * 0.5


func _input(event: InputEvent) -> void:
	# Space-panning is handled before the GUI so it behaves the same everywhere on the
	# canvas (nodes and ports included) and regardless of keyboard focus. It also keeps
	# the built-in ViewPanner Space handling (focus-dependent) from ever seeing the clicks.
	if event is InputEventKey:
		var key_ev: InputEventKey = event as InputEventKey
		if key_ev.keycode != KEY_SPACE or key_ev.echo:
			return
		if not key_ev.pressed:
			_space_held = false
			_space_dragging = false
			return
		var vp: Viewport = get_viewport()
		var focus_owner: Control = vp.gui_get_focus_owner() if vp != null else null
		if focus_owner is LineEdit or focus_owner is TextEdit:
			return
		_space_held = true
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed and _space_held and _is_pointer_over_canvas(mb.position):
			cancel_camera()
			_space_dragging = true
			get_viewport().set_input_as_handled()
		elif not mb.pressed and _space_dragging:
			_space_dragging = false
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		if _space_dragging:
			if (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
				_space_dragging = false
				return
			scroll_offset -= mm.relative
			get_viewport().set_input_as_handled()
			return
		if is_visible_in_tree():
			var local_pos: Vector2 = get_global_transform().affine_inverse() * mm.position
			if (
				Rect2(Vector2.ZERO, size).has_point(local_pos)
				and _is_pointer_over_canvas(mm.position)
			):
				_update_port_hover(local_pos)
			elif not _drag_active:
				_clear_all_port_hover()


## §15.12: tween the view so `graph_center` lands on `view_center` (local px) at
## `target_zoom` (320 ms, QUAD / OUT). Any user pan or zoom input cancels it.
func animate_camera(
	graph_center: Vector2,
	target_zoom: float,
	view_center: Vector2,
	duration: float = CAMERA_TWEEN_SEC,
) -> void:
	cancel_camera()
	var z1: float = clampf(target_zoom, zoom_min, zoom_max)
	if not is_inside_tree() or duration <= 0.0:
		zoom = z1
		scroll_offset = graph_center * zoom - view_center
		return
	var z0: float = maxf(zoom, 0.01)
	var c0: Vector2 = (scroll_offset + view_center) / z0
	_camera_tween = create_tween()
	var _t: MethodTweener = (
		_camera_tween
		.tween_method(_camera_step.bind(c0, graph_center, z0, z1, view_center), 0.0, 1.0, duration)
		.set_trans(Tween.TRANS_QUAD)
		.set_ease(Tween.EASE_OUT)
	)


func _camera_step(t: float, c0: Vector2, c1: Vector2, z0: float, z1: float, vc: Vector2) -> void:
	zoom = lerpf(z0, z1, t)
	scroll_offset = c0.lerp(c1, t) * zoom - vc


func cancel_camera() -> void:
	if _camera_tween != null and _camera_tween.is_valid():
		_camera_tween.kill()
	_camera_tween = null


func is_camera_animating() -> bool:
	return _camera_tween != null and _camera_tween.is_valid() and _camera_tween.is_running()


## Minimap rect in local px, or an empty rect when it is hidden.
func get_minimap_rect() -> Rect2:
	if _minimap_ctrl == null or not minimap_enabled or not _minimap_ctrl.visible:
		return Rect2()
	return Rect2(_minimap_ctrl.position, _minimap_ctrl.size)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventPanGesture:
		# §15.12 UX-4: Wayland sends two-finger scrolling as pan gestures in surface px;
		# the built-in ViewPanner multiplies them by scroll_speed (32).
		cancel_camera()
		var pg: InputEventPanGesture = event as InputEventPanGesture
		if not pg.is_command_or_control_pressed():
			scroll_offset += pg.delta * touchpad_speed
			accept_event()
		return
	if event is InputEventMagnifyGesture:
		cancel_camera()
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index != MOUSE_BUTTON_LEFT:
			cancel_camera()
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed and _hand_mode:
			cancel_camera()
		if mb.pressed:
			if _hand_mode and is_empty_canvas_point(mb.position):
				_hand_dragging = true
				accept_event()
		elif _hand_dragging:
			_hand_dragging = false
			accept_event()
		return
	if event is InputEventMouseMotion and _hand_dragging:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		if (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
			_hand_dragging = false
			return
		scroll_offset -= mm.relative
		accept_event()


## True if the pointer is over this canvas (nodes included) and not over its menu bar
## or over a dialog/popup covering the canvas.
func _is_pointer_over_canvas(viewport_pos: Vector2) -> bool:
	if not is_visible_in_tree() or not get_global_rect().has_point(viewport_pos):
		return false
	var hovered: Control = get_viewport().gui_get_hovered_control()
	if hovered == null or (hovered != self and not is_ancestor_of(hovered)):
		return false
	var menu_panel: Control = get_menu_hbox().get_parent_control()
	return menu_panel == null or not (hovered == menu_panel or menu_panel.is_ancestor_of(hovered))
