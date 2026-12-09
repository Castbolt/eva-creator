class_name EvaGraphEdit
extends GraphEdit
## GraphEdit tuned for touchpads and mice without a middle button.
##
## Navigation (none of it needs the middle or right mouse button):
## - Two-finger swipe / mouse wheel pans on both axes (`SCROLL_PANS`), Shift swaps axes.
## - Ctrl + two-finger swipe / Ctrl + wheel zooms around the cursor; pinch zooms where the
##   platform delivers `InputEventMagnifyGesture` (handled by the built-in `ViewPanner`).
## - Left-drag on empty canvas pans while Space is held or the "Hand" toggle is on.
##   Without them left-drag on empty canvas keeps the default box selection.
## - "Fit all" zooms and scrolls so that every node is visible.

signal hand_mode_changed(enabled: bool)

const FIT_MARGIN_PX: float = 48.0
const FIT_MAX_ZOOM: float = 1.0
## Long dialogue chains are many thousands of pixels wide; the stock minimum (~0.23)
## cannot fit them, so allow zooming further out for an overview.
const MIN_ZOOM: float = 0.05
const PORT_HIT_MARGIN_PX: float = 16.0
const HAND_BUTTON_TEXT: String = "Рука"
const FIT_BUTTON_TEXT: String = "Показать всё"

var _hand_mode: bool = false
var _space_held: bool = false
var _hand_dragging: bool = false
var _hand_button: Button = null
var _fit_button: Button = null


func _init() -> void:
	panning_scheme = GraphEdit.SCROLL_PANS
	zoom_min = MIN_ZOOM


func _ready() -> void:
	var menu: HBoxContainer = get_menu_hbox()
	_hand_button = Button.new()
	_hand_button.text = HAND_BUTTON_TEXT
	_hand_button.toggle_mode = true
	_hand_button.focus_mode = Control.FOCUS_NONE
	_hand_button.tooltip_text = (
		"Рука: перетаскивание пустого места двигает холст (то же — с зажатым Space).\n"
		+ "Два пальца — прокрутка, Ctrl + два пальца или щипок — масштаб."
	)
	var _ct: int = _hand_button.toggled.connect(set_hand_mode)
	menu.add_child(_hand_button)

	_fit_button = Button.new()
	_fit_button.text = FIT_BUTTON_TEXT
	_fit_button.focus_mode = Control.FOCUS_NONE
	_fit_button.tooltip_text = "Масштабировать и прокрутить так, чтобы были видны все узлы"
	var _cf: int = _fit_button.pressed.connect(zoom_to_fit)
	menu.add_child(_fit_button)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_space_held = false
		_hand_dragging = false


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
	return _hand_dragging


## Returns true if `local_pos` (GraphEdit local coordinates) hits no graph element or port.
func is_empty_canvas_point(local_pos: Vector2) -> bool:
	var margin: float = PORT_HIT_MARGIN_PX * zoom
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
	if not (event is InputEventKey):
		return
	var key_ev: InputEventKey = event as InputEventKey
	if key_ev.keycode != KEY_SPACE or key_ev.echo:
		return
	if not key_ev.pressed:
		_space_held = false
		return
	var vp: Viewport = get_viewport()
	var focus_owner: Control = vp.gui_get_focus_owner() if vp != null else null
	if focus_owner is LineEdit or focus_owner is TextEdit:
		return
	_space_held = true


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed:
			if (_hand_mode or _space_held) and is_empty_canvas_point(mb.position):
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
