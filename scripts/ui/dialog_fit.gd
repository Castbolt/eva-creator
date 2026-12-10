class_name EvaDialogFit
extends Node
## Keeps its parent dialog inside the window and sized to its laid-out content.
##
## Window.wrap_controls only ever grows a dialog. A wrapped Label measured before its first
## layout (width ~0, one word per line) reports a minimum height of hundreds of px, so a dialog
## opened with popup_centered() grows to that height and never shrinks back (QA Pass 4 B-01,
## rollback 14h, D-01). This node caps the dialog with max_size from the first frame and
## refits it whenever the content minimum size, a wrapped label width or the window size
## changes, instead of waiting a fixed number of frames.

## Minimum gap between the dialog (title bar included) and the window edge.
const DEFAULT_MARGIN: int = 16

## Width the dialog keeps when its content is narrower (0 = content width).
var min_width: int = 0
## Gap between the dialog and the window edge, in logical px.
var margin: int = DEFAULT_MARGIN
## When true the height follows the content; when false the current height is only clamped.
var fit_height: bool = true

var _dialog: Window = null
var _refit_queued: bool = false


## Adds a fitter to `dialog` (call after its content is built) and returns it.
static func attach(
	dialog: Window,
	width: int,
	follow_content_height: bool = true,
	edge_margin: int = DEFAULT_MARGIN,
) -> EvaDialogFit:
	var fitter: EvaDialogFit = EvaDialogFit.new()
	fitter.name = "DialogFit"
	fitter.min_width = width
	fitter.fit_height = follow_content_height
	fitter.margin = edge_margin
	dialog.add_child(fitter)
	return fitter


## Largest size the dialog body may take so that the dialog and its title bar fit the window.
static func available_size(dialog: Window, edge_margin: int = DEFAULT_MARGIN) -> Vector2i:
	var host: Vector2i = _host_size(dialog)
	var title_h: int = _title_height(dialog)
	return Vector2i(maxi(1, host.x - edge_margin * 2), maxi(1, host.y - edge_margin * 2 - title_h))


func _ready() -> void:
	_dialog = get_parent() as Window
	if _dialog == null:
		push_error("EvaDialogFit must be a child of a Window")
		return
	var _limits: Vector2i = _apply_limits()
	var _cv: int = _dialog.visibility_changed.connect(_on_visibility_changed)
	var _cp: int = _dialog.about_to_popup.connect(_on_about_to_popup)
	var host_vp: Viewport = _host_viewport()
	if host_vp != null:
		var _cs: int = host_vp.size_changed.connect(queue_refit)
	for child: Node in _dialog.get_children(true):
		_watch(child)


## Refits the dialog at the end of the frame (coalesces bursts of layout signals).
func queue_refit() -> void:
	if _refit_queued:
		return
	_refit_queued = true
	refit.call_deferred()


## Sizes the open dialog to its content (or clamps it) and centres it, title bar included.
func refit() -> void:
	_refit_queued = false
	if _dialog == null or not _dialog.visible:
		return
	var avail: Vector2i = _apply_limits()
	var content: Vector2 = _dialog.get_contents_minimum_size()
	var w: int = clampi(maxi(min_width, ceili(content.x)), 1, avail.x)
	var want_h: int = ceili(content.y) if fit_height else _dialog.size.y
	var h: int = clampi(want_h, 1, avail.y)
	_dialog.size = Vector2i(w, h)
	var host: Vector2i = _host_size(_dialog)
	var title_h: int = _title_height(_dialog)
	_dialog.position = Vector2i(
		maxi(margin, (host.x - w) / 2),
		maxi(margin + title_h, (host.y - h - title_h) / 2 + title_h),
	)


func _on_visibility_changed() -> void:
	if _dialog.visible:
		# Fit at once (no frame at the stale size), then again after the first layout.
		refit()
		queue_refit()


func _on_about_to_popup() -> void:
	var _limits: Vector2i = _apply_limits()


func _apply_limits() -> Vector2i:
	var avail: Vector2i = available_size(_dialog, margin)
	# min_size must never exceed max_size, or the window keeps the larger one.
	_dialog.min_size = Vector2i(mini(min_width, avail.x), 0)
	_dialog.max_size = avail
	return avail


func _watch(node: Node) -> void:
	if node is Label and (node as Label).autowrap_mode != TextServer.AUTOWRAP_OFF:
		# A wrapped label's minimum height changes on resize without always propagating.
		var _lr: int = (node as Label).resized.connect(queue_refit)
	if node is Container:
		var _cm: int = (node as Container).minimum_size_changed.connect(queue_refit)
	for child: Node in node.get_children(true):
		_watch(child)


func _host_viewport() -> Viewport:
	return _host_viewport_of(_dialog) if _dialog != null else null


static func _host_viewport_of(dialog: Window) -> Viewport:
	var parent: Node = dialog.get_parent()
	return parent.get_viewport() if parent != null else null


static func _host_size(dialog: Window) -> Vector2i:
	var host_vp: Viewport = _host_viewport_of(dialog)
	if host_vp != null and host_vp.gui_embed_subwindows:
		return Vector2i(host_vp.get_visible_rect().size)
	return DisplayServer.screen_get_usable_rect(dialog.current_screen).size


static func _title_height(dialog: Window) -> int:
	if dialog.borderless:
		return 0
	return dialog.get_theme_constant("title_height")
