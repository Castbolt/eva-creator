extends SceneTree
## QA capture of Grid C and canvas scrollbars (UI spec §0.9, §8, §9, §14 step 10). Needs a real
## display (not --headless), e.g. under Xvfb with a screen of at least 2400x1600:
##   godot --display-driver x11 --path . --script res://tests/qa/capture_grid_screens.gd \
##     -- --out=/abs/dir
## Shots: zoom 40/80/100/150/200 % at UI scale 1x and 2x, plus a pan sequence at 100 %.
## Prints the measured dot and grabber sizes in device pixels for the QA report.

const SCENE_PATH: String = "res://scenes/editor_main.tscn"
const SAMPLE_PATH: String = "res://samples/demo_story.story.json"
const LOGICAL_SIZE: Vector2i = Vector2i(1200, 800)
const ZOOMS: Array[float] = [0.4, 0.8, 1.0, 1.5, 2.0]
const SCALES: Array[float] = [1.0, 2.0]

var _out: String = ""
var _tmp: String = ""
var _count: int = 0


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
	if _out.is_empty():
		printerr("capture: pass -- --out=<absolute dir>")
		quit(2)
		return
	_tmp = ProjectSettings.globalize_path("user://grid_capture_%d" % Time.get_ticks_usec())
	_run()


func _run() -> void:
	var _dir_ok: Error = DirAccess.make_dir_recursive_absolute(_out)
	var _tmp_ok: Error = DirAccess.make_dir_recursive_absolute(_tmp)
	await process_frame
	for ui_scale: float in SCALES:
		await _shoot_scale(ui_scale)
	var _rm: Error = DirAccess.remove_absolute(_tmp.path_join("grid.cfg"))
	var _rm_dir: Error = DirAccess.remove_absolute(_tmp)
	print("capture: %d screenshots in %s" % [_count, _out])
	quit(0)


func _shoot_scale(ui_scale: float) -> void:
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	var ed: EditorMain = packed.instantiate() as EditorMain
	ed.settings_path = _tmp.path_join("grid.cfg")
	root.add_child(ed)
	await _frames(3)
	var win: Window = ed.get_window()
	win.content_scale_factor = ui_scale
	win.size = Vector2i(roundi(LOGICAL_SIZE.x * ui_scale), roundi(LOGICAL_SIZE.y * ui_scale))
	var _opened: bool = ed.open_project_file(ProjectSettings.globalize_path(SAMPLE_PATH))
	await _frames(4)
	var ge: EvaGraphEdit = ed.get_graph_edit()
	var tag: String = "%dx" % roundi(ui_scale)
	for z: float in ZOOMS:
		ge.zoom = z
		await _frames(2)
		# Put the graph origin a little inside the canvas so empty space and nodes both show.
		ge.scroll_offset = Vector2(-60.0, -60.0)
		await _frames(3)
		var img: Image = await _grab()
		var label: String = "grid_%s_zoom%03d" % [tag, roundi(z * 100.0)]
		_save(img, label)
		_report(img, ge, ui_scale, label)
	# Pan sequence at 100 %: fractional offsets must not change the dot size (no shimmer).
	ge.zoom = 1.0
	for i: int in range(3):
		ge.scroll_offset = Vector2(-60.0 + 7.3 * float(i), -60.0 + 3.7 * float(i))
		await _frames(3)
		var pan_img: Image = await _grab()
		var pan_label: String = "grid_%s_pan%d" % [tag, i]
		_save(pan_img, pan_label)
		_report(pan_img, ge, ui_scale, pan_label)
	ed.queue_free()
	await _frames(2)


func _frames(n: int) -> void:
	for _i: int in range(n):
		await process_frame


func _grab() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func _save(img: Image, label: String) -> void:
	var path: String = _out.path_join("%s.png" % label)
	var err: Error = img.save_png(path)
	if err == OK:
		_count += 1
	else:
		printerr("capture: could not save %s (%s)" % [path, error_string(err)])


## Measures the first major dot's device size and the painted width of the canvas V grabber.
func _report(img: Image, ge: EvaGraphEdit, ui_scale: float, label: String) -> void:
	var major: Color = EvaEditorTheme.BORDER_SUBTLE
	var origin: Vector2 = ge.get_global_rect().position * ui_scale
	# The graph origin (a major dot) sits at canvas-local -scroll_offset.
	var cx: int = roundi(origin.x - ge.scroll_offset.x * ui_scale)
	var cy: int = roundi(origin.y - ge.scroll_offset.y * ui_scale)
	var dot_w: int = _run_length(img, cx - 6, cy, 12, true, major)
	var dot_h: int = _run_length(img, cx, cy - 6, 12, false, major)
	var grab_w: int = -1
	for bar: VScrollBar in _vbars(ge):
		if bar.is_visible_in_tree():
			var r: Rect2 = bar.get_global_rect()
			var gx: int = roundi(r.position.x * ui_scale) - 2
			var y0: int = roundi(r.position.y * ui_scale)
			for gy: int in range(y0, y0 + roundi(r.size.y * ui_scale), 4):
				grab_w = maxi(
					grab_w,
					_count_matching(
						img,
						gx,
						gy,
						roundi(r.size.x * ui_scale) + 4,
						EvaEditorTheme.SCROLL_GRABBER,
					),
				)
	print(
		(
			"capture: %s dot=%dx%d device px (expect %dx%d), v-grabber painted=%d device px"
			% [label, dot_w, dot_h, roundi(2.0 * ui_scale), roundi(2.0 * ui_scale), grab_w]
		)
	)


func _vbars(node: Node) -> Array[VScrollBar]:
	var found: Array[VScrollBar] = []
	for child: Node in node.get_children(true):
		if child is VScrollBar:
			found.append(child as VScrollBar)
		elif not (child is GraphNode):
			found.append_array(_vbars(child))
	return found


func _run_length(img: Image, x0: int, y0: int, span: int, horizontal: bool, col: Color) -> int:
	var best: int = 0
	var cur: int = 0
	for i: int in range(span):
		var x: int = x0 + i if horizontal else x0
		var y: int = y0 if horizontal else y0 + i
		if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
			continue
		if _same(img.get_pixel(x, y), col):
			cur += 1
			best = maxi(best, cur)
		else:
			cur = 0
	return best


func _count_matching(img: Image, x0: int, y: int, span: int, col: Color) -> int:
	var n: int = 0
	for i: int in range(span):
		var x: int = x0 + i
		if x >= 0 and x < img.get_width() and y >= 0 and y < img.get_height():
			if _same(img.get_pixel(x, y), col):
				n += 1
	return n


func _same(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) < 0.02 and absf(a.g - b.g) < 0.02 and absf(a.b - b.b) < 0.02
