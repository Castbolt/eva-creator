class_name LauncherDialogFit
extends Node
## Rule for every dialog of the app: it never exceeds the window and, once laid out, fits its
## content. Add one with LauncherDialogFit.attach() right after the dialog content is built.
##
## Window.wrap_controls only ever grows a dialog. A wrapped Label measured before its first
## layout (width ~0, one word per line) reports a minimum height of hundreds of px, so a dialog
## opened with popup_centered() grows to that height and never shrinks back (QA Pass 4 B-01,
## rollback 14h, D-01). This node caps the dialog with max_size from the first frame and
## refits it whenever the content minimum size, a wrapped label width or the window size
## changes, instead of waiting a fixed number of frames.
## Copy of the editor rule (scripts/ui/dialog_fit.gd); keep both in sync.

enum Mode {
	## Size = laid-out content (width at least min_width); re-centred on every refit.
	FIT_CONTENT,
	## Size chosen by the caller (popup size, ratio); only clamped to the window.
	CLAMP_ONLY,
}

## Minimum gap between the dialog (title bar included) and the window edge.
const DEFAULT_MARGIN: int = 16
## Smallest height a scroll body is squeezed to when the window is short.
const MIN_SCROLL_BODY_H: int = 48

## Width the dialog keeps when its content is narrower (0 = content width).
var min_width: int = 0
## Extra cap for the dialog height (0 = only the window limits it).
var max_height: int = 0
## Extra cap for the dialog width (0 = only the window limits it); equal to min_width for a
## fixed-width dialog (spec §15.1 size table).
var max_width: int = 0
## Gap between the dialog and the window edge, in logical px.
var margin: int = DEFAULT_MARGIN
var mode: Mode = Mode.FIT_CONTENT
## Optional scrollable part of the content: on a short window it shrinks so that the rest of the
## dialog (title, footer buttons) stays visible instead of the dialog being clipped.
var scroll_body: ScrollContainer = null

var _dialog: Window = null
var _refit_queued: bool = false


## Adds a fitter to `dialog` (call after its content is built) and returns it.
static func attach(
	dialog: Window,
	width: int,
	fit_mode: Mode = Mode.FIT_CONTENT,
	scroll: ScrollContainer = null,
	height_cap: int = 0,
) -> LauncherDialogFit:
	var fitter: LauncherDialogFit = LauncherDialogFit.new()
	fitter.name = "DialogFit"
	fitter.min_width = width
	fitter.max_width = width if fit_mode == Mode.FIT_CONTENT and width > 0 else 0
	fitter.mode = fit_mode
	fitter.scroll_body = scroll
	fitter.max_height = height_cap
	dialog.add_child(fitter)
	return fitter


## Returns the fitter of `dialog`, or null if the dialog does not follow the rule.
static func of(dialog: Window) -> LauncherDialogFit:
	for child: Node in dialog.get_children(true):
		if child is LauncherDialogFit:
			return child as LauncherDialogFit
	return null


## Largest size the dialog body may take so that the dialog and its title bar fit the window.
static func available_size(dialog: Window, edge_margin: int = DEFAULT_MARGIN) -> Vector2i:
	var host: Vector2i = _host_size(dialog)
	var title_h: int = title_height(dialog)
	return Vector2i(maxi(1, host.x - edge_margin * 2), maxi(1, host.y - edge_margin * 2 - title_h))


## Height of the embedded title bar drawn above the dialog position.
static func title_height(dialog: Window) -> int:
	if dialog.borderless:
		return 0
	return dialog.get_theme_constant("title_height")


## Rect of the dialog including its title bar, in window coordinates.
static func outer_rect(dialog: Window) -> Rect2i:
	var title_h: int = title_height(dialog)
	return Rect2i(dialog.position - Vector2i(0, title_h), dialog.size + Vector2i(0, title_h))


## Rect of the window the dialog lives in.
static func host_rect(dialog: Window) -> Rect2i:
	return Rect2i(Vector2i.ZERO, _host_size(dialog))


func _ready() -> void:
	_dialog = get_parent() as Window
	if _dialog == null:
		push_error("LauncherDialogFit must be a child of a Window")
		return
	var _limits: Vector2i = _apply_limits()
	var _cv: int = _dialog.visibility_changed.connect(_on_visibility_changed)
	var _cp: int = _dialog.about_to_popup.connect(_on_about_to_popup)
	var host_vp: Viewport = _host_viewport_of(_dialog)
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


## Applies the rule to the open dialog: size inside the window (title bar included), content
## size in FIT_CONTENT mode, centred on open and kept on screen afterwards.
func refit(center: bool = false) -> void:
	_refit_queued = false
	if _dialog == null or not _dialog.visible:
		return
	var avail: Vector2i = _apply_limits()
	_fit_scroll_body(avail.y)
	var content: Vector2 = _dialog.get_contents_minimum_size()
	var want: Vector2i = Vector2i(maxi(min_width, ceili(content.x)), ceili(content.y))
	if mode == Mode.CLAMP_ONLY:
		want = want.max(_dialog.size)
	var new_size: Vector2i = Vector2i(clampi(want.x, 1, avail.x), clampi(want.y, 1, avail.y))
	_dialog.size = new_size
	var host: Vector2i = _host_size(_dialog)
	var title_h: int = title_height(_dialog)
	var pos: Vector2i = _dialog.position
	if center or mode == Mode.FIT_CONTENT:
		pos = Vector2i((host.x - new_size.x) / 2, (host.y - new_size.y - title_h) / 2 + title_h)
	_dialog.position = Vector2i(
		clampi(pos.x, margin, maxi(margin, host.x - margin - new_size.x)),
		clampi(pos.y, margin + title_h, maxi(margin + title_h, host.y - margin - new_size.y)),
	)


func _on_visibility_changed() -> void:
	if _dialog.visible:
		# Fit at once (no frame at the stale size), then again after the first layout.
		refit(true)
		queue_refit()


func _on_about_to_popup() -> void:
	var _limits: Vector2i = _apply_limits()


func _apply_limits() -> Vector2i:
	var avail: Vector2i = available_size(_dialog, margin)
	if max_height > 0:
		avail.y = mini(avail.y, max_height)
	if max_width > 0:
		avail.x = mini(avail.x, max_width)
	# min_size must never exceed max_size, or the window keeps the larger one.
	_dialog.min_size = Vector2i(mini(min_width, avail.x), 0)
	_dialog.max_size = avail
	return avail


## Gives the scroll body the height left after the rest of the dialog, up to its content height.
func _fit_scroll_body(avail_h: int) -> void:
	if scroll_body == null or scroll_body.get_child_count() == 0:
		return
	var inner: Control = scroll_body.get_child(0) as Control
	if inner == null:
		return
	var body_now: int = ceili(scroll_body.get_combined_minimum_size().y)
	var chrome: int = ceili(_dialog.get_contents_minimum_size().y) - body_now
	var target: int = clampi(
		avail_h - chrome,
		mini(MIN_SCROLL_BODY_H, ceili(inner.get_combined_minimum_size().y)),
		ceili(inner.get_combined_minimum_size().y),
	)
	if roundi(scroll_body.custom_minimum_size.y) != target:
		scroll_body.custom_minimum_size.y = float(target)


func _watch(node: Node) -> void:
	if node is Label and (node as Label).autowrap_mode != TextServer.AUTOWRAP_OFF:
		# A wrapped label's minimum height changes on resize without always propagating.
		var _lr: int = (node as Label).resized.connect(queue_refit)
	if node is Container:
		var _cm: int = (node as Container).minimum_size_changed.connect(queue_refit)
	for child: Node in node.get_children(true):
		_watch(child)


## Viewport that embeds `dialog` (a dialog owned by another dialog lives in the main window).
static func _host_viewport_of(dialog: Window) -> Viewport:
	var parent: Node = dialog.get_parent()
	var vp: Viewport = parent.get_viewport() if parent != null else null
	var guard: int = 0
	while vp != null and not vp.gui_embed_subwindows and vp is Window and guard < 16:
		guard += 1
		var up: Node = vp.get_parent()
		if up == null:
			break
		vp = up.get_viewport()
	return vp


static func _host_size(dialog: Window) -> Vector2i:
	var host_vp: Viewport = _host_viewport_of(dialog)
	if host_vp != null and host_vp.gui_embed_subwindows:
		return Vector2i(host_vp.get_visible_rect().size)
	return DisplayServer.screen_get_usable_rect(dialog.current_screen).size
