extends SceneTree
## QA Pass 4 (UI Pass 3, v0.4.0): editor comparison screenshots and pixel checks.
## Needs a real display (Xvfb, screen >= 3200x2200):
##   godot --display-driver x11 --rendering-driver opengl3 --path . \
##     --script <abs>/qa_editor_capture.gd -- --out=<abs dir> [--only=<group>]
## Groups: editor, scales, settings, about, focus, nodes, ports, dense, grid, perf, togglescale.

const SCENE_PATH: String = "res://scenes/editor_main.tscn"
const SAMPLE_PATH: String = "res://samples/demo_story.story.json"

var _out: String = ""
var _only: String = ""
var _tmp: String = ""
var _n: int = 0


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_tmp = ProjectSettings.globalize_path("user://qa4_%d" % Time.get_ticks_usec())
	_run()


func _want(group: String) -> bool:
	return _only.is_empty() or _only.split(",").has(group)


func _run() -> void:
	var _d: Error = DirAccess.make_dir_recursive_absolute(_out)
	var _t: Error = DirAccess.make_dir_recursive_absolute(_tmp)
	await process_frame
	if _want("editor"):
		await _g_editor()
	if _want("scales"):
		await _g_scales()
	if _want("settings"):
		await _g_settings()
	if _want("about"):
		await _g_about()
	if _want("focus"):
		await _g_focus()
	if _want("nodes"):
		await _g_nodes()
	if _want("ports"):
		await _g_ports()
	if _want("dense"):
		await _g_dense()
	if _want("grid"):
		await _g_grid()
	if _want("perf"):
		await _g_perf()
	if _want("togglescale"):
		await _g_togglescale()
	if _want("device"):
		await _g_device()
	if _want("aboutprobe"):
		await _g_aboutprobe()
	if _want("dialogs"):
		await _g_dialogs()
	print("qa4: %d screenshots in %s" % [_n, _out])
	quit(0)

# --- helpers ---------------------------------------------------------------------------------


func _editor(logical: Vector2i, ui_scale: float, lang: String) -> EditorMain:
	_n += 0
	var ed: EditorMain = (load(SCENE_PATH) as PackedScene).instantiate() as EditorMain
	ed.settings_path = _tmp.path_join("s_%d.cfg" % Time.get_ticks_usec())
	root.add_child(ed)
	await _frames(3)
	ed.get_settings().set_ui_scale(ui_scale)
	ed.get_settings_dialog().ui_scale_changed.emit(ui_scale)
	var win: Window = ed.get_window()
	win.size = Vector2i(roundi(logical.x * ui_scale), roundi(logical.y * ui_scale))
	ed.set_ui_language(lang)
	await _frames(4)
	return ed


func _close(ed: Node) -> void:
	ed.queue_free()
	await _frames(3)


func _frames(n: int) -> void:
	for _i: int in range(n):
		await process_frame


func _grab() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func _shot(label: String) -> Image:
	var img: Image = await _grab()
	_save(img, label)
	return img


func _save(img: Image, label: String) -> void:
	var err: Error = img.save_png(_out.path_join("%s.png" % label))
	if err == OK:
		_n += 1
	else:
		printerr("qa4: save failed %s" % label)
	if _is_blank(img):
		printerr("qa4: BLANK FRAME %s" % label)


func _is_blank(img: Image) -> bool:
	var first: Color = img.get_pixel(0, 0)
	var step: int = maxi(1, img.get_width() / 40)
	for y: int in range(0, img.get_height(), step):
		for x: int in range(0, img.get_width(), step):
			if not _same(img.get_pixel(x, y), first):
				return false
	return true


func _same(a: Color, b: Color, tol: float = 0.02) -> bool:
	return absf(a.r - b.r) < tol and absf(a.g - b.g) < tol and absf(a.b - b.b) < tol


func _node(ge: EvaGraphEdit, node_id: String) -> EvaGraphNode:
	for child: Node in ge.get_children():
		var gn: EvaGraphNode = child as EvaGraphNode
		if gn != null and gn.node_def_id == node_id:
			return gn
	return null


func _select_first_speech(ed: EditorMain) -> void:
	var ge: EvaGraphEdit = ed.get_graph_edit()
	for child: Node in ge.get_children():
		var gn: EvaGraphNode = child as EvaGraphNode
		if gn != null and gn.title.to_upper().contains("SPEECH"):
			ge.set_selected(gn)
			return


func _mk(id: String, type: String, pos: Vector2) -> NodeDef:
	var nd: NodeDef = NodeDef.create(id, type, pos)
	match type:
		NodeDef.TYPE_SPEECH:
			nd.text_en = "The keeper lights the lamp and waits for the ferry."
			nd.text_ru = "Смотритель зажигает лампу и ждёт паром."
		NodeDef.TYPE_CHOICE:
			nd.choices = [
				{ "id": "a", "text_en": "Climb the stairs", "text_ru": "Подняться" },
				{ "id": "b", "text_en": "Stay below", "text_ru": "Остаться" },
			]
		NodeDef.TYPE_BRANCH:
			nd.branches = [{ "condition": "trust >= 3", "label": "trusted" }]
		NodeDef.TYPE_SET_VAR:
			nd.var_id = "trust"
			nd.op = "+="
			nd.value = "1"
		NodeDef.TYPE_COMMAND:
			nd.command_id = "play_sfx"
			nd.payload_json = "{\"id\": \"bell\"}"
	return nd


func _project(name: String, nodes: Array[NodeDef], links: Array[PackedStringArray]) -> StoryProject:
	var proj: StoryProject = StoryProject.new()
	proj.project_name = name
	var ep: EpisodeDef = EpisodeDef.create("ep_qa", "QA")
	ep.nodes = nodes
	for l: PackedStringArray in links:
		var _ok: bool = ep.add_connection(l[0], int(l[1]), l[2], int(l[3]))
	proj.episodes = [ep]
	return proj

# --- groups ----------------------------------------------------------------------------------


func _g_editor() -> void:
	for spec: Array in [
		[Vector2i(1440, 960), "en"],
		[Vector2i(1440, 960), "ru"],
		[Vector2i(1280, 800), "en"],
		[Vector2i(1280, 800), "ru"],
	]:
		var size: Vector2i = spec[0]
		var lang: String = spec[1]
		var ed: EditorMain = await _editor(size, 1.0, lang)
		var _o: bool = ed.open_project_file(ProjectSettings.globalize_path(SAMPLE_PATH))
		await _frames(6)
		_select_first_speech(ed)
		await _frames(4)
		var _i: Image = await _shot("editor_%dx%d_%s" % [size.x, size.y, lang])
		await _close(ed)


func _g_scales() -> void:
	for s: float in [1.0, 1.25, 1.5, 2.0]:
		var ed: EditorMain = await _editor(Vector2i(1280, 800), s, "en")
		var _o: bool = ed.open_project_file(ProjectSettings.globalize_path(SAMPLE_PATH))
		await _frames(6)
		_select_first_speech(ed)
		await _frames(4)
		var tag: String = "%03d" % roundi(s * 100.0)
		var _i: Image = await _shot("scale%s_editor_1280x800_en" % tag)
		ed.open_settings_dialog()
		await _frames(6)
		var img: Image = await _shot("scale%s_settings_1280x800_en" % tag)
		_report_toggle(ed, img, s, tag)
		await _close(ed)


func _report_toggle(ed: EditorMain, img: Image, s: float, tag: String) -> void:
	var dlg: EvaSettingsDialog = ed.get_settings_dialog()
	var tg: CheckButton = dlg.get_mcp_toggle()
	var icon: Texture2D = tg.get_theme_icon("unchecked")
	var r: Rect2 = tg.get_global_rect()
	var origin: Vector2 = (Vector2(dlg.position) + r.position) * s
	var crop: Rect2i = Rect2i(Vector2i(origin), Vector2i((r.size * s).ceil()))
	crop = crop.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	if crop.size.x > 0 and crop.size.y > 0:
		var c: Image = img.get_region(crop)
		c.resize(c.get_width() * 4, c.get_height() * 4, Image.INTERPOLATE_NEAREST)
		_save(c, "scale%s_toggle_zoom4x" % tag)
	print(
		(
			"qa4: scale %.2f toggle icon texture=%s logical rect=%s -> device %s"
			% [s, icon.get_size(), r.size, r.size * s]
		)
	)


func _g_settings() -> void:
	for spec: Array in [
		[Vector2i(1440, 960), 1.0, "en"],
		[Vector2i(1440, 960), 1.0, "ru"],
		[Vector2i(1280, 800), 1.5, "ru"],
		[Vector2i(1280, 800), 1.5, "en"],
	]:
		var size: Vector2i = spec[0]
		var s: float = spec[1]
		var lang: String = spec[2]
		var ed: EditorMain = await _editor(size, s, lang)
		ed.open_settings_dialog()
		await _frames(6)
		var tag: String = "settings_%dx%d_s%03d_%s" % [size.x, size.y, roundi(s * 100.0), lang]
		var _a: Image = await _shot(tag)
		var dlg: EvaSettingsDialog = ed.get_settings_dialog()
		print(
			"qa4: %s dialog pos=%s size=%s window=%s"
			% [tag, dlg.position, dlg.size, ed.get_window().size]
		)
		var sc: ScrollContainer = _find_scroll(dlg)
		if sc != null:
			var vb: VScrollBar = sc.get_v_scroll_bar()
			print(
				"qa4: %s scroll visible=%s max=%.0f page=%.0f"
				% [tag, vb.visible, vb.max_value, vb.page]
			)
			sc.scroll_vertical = 100000
			await _frames(4)
			var _b: Image = await _shot(tag + "_scrolled_bottom")
		if s == 1.0 and lang == "en":
			await _mcp_states(ed)
		await _close(ed)


func _find_scroll(n: Node) -> ScrollContainer:
	for c: Node in n.get_children(true):
		if c is ScrollContainer:
			return c as ScrollContainer
		var f: ScrollContainer = _find_scroll(c)
		if f != null:
			return f
	return null


func _mcp_states(ed: EditorMain) -> void:
	var dlg: EvaSettingsDialog = ed.get_settings_dialog()
	var states: Array[Array] = [
		["off", false, 0, "", 0],
		["starting", false, 8765, "", 1],
		["running", true, 8765, "", 2],
		["error", false, 8765, "Port 8765 is already in use", 3],
	]
	for st: Array in states:
		var running: bool = st[1]
		var port: int = st[2]
		var err_text: String = st[3]
		var rs: int = st[4]
		dlg.set_mcp_state(running, port, err_text, rs)
		await _frames(4)
		var _i: Image = await _shot("settings_mcp_%s_en" % st[0])
		print(
			"qa4: mcp %s -> state text '%s' toggle=%s"
			% [st[0], dlg.get_mcp_state_text(), dlg.get_mcp_toggle().button_pressed]
		)
	# Real busy-port error through the editor.
	var srv: TCPServer = TCPServer.new()
	var _l: Error = srv.listen(18765, "127.0.0.1")
	var ok: bool = ed.start_mcp_server(18765)
	await _frames(6)
	var _j: Image = await _shot("settings_mcp_real_busy_port_en")
	var fo: Control = dlg.get_viewport().gui_get_focus_owner()
	print(
		"qa4: real busy port start=%s state='%s' focus=%s"
		% [ok, dlg.get_mcp_state_text(), fo.get_path() if fo != null else "-"]
	)
	srv.stop()


func _g_about() -> void:
	for lang: String in ["en", "ru"]:
		var ed: EditorMain = await _editor(Vector2i(1440, 960), 1.0, lang)
		ed.open_about_dialog()
		await _frames(6)
		var _i: Image = await _shot("about_1440x960_%s" % lang)
		var fo: Control = ed.get_about_dialog().get_viewport().gui_get_focus_owner()
		print("qa4: about %s focus=%s" % [lang, fo.name if fo != null else "-"])
		await _close(ed)


## Tab traversal in Settings and About; checks an ACCENT ring on all 4 sides of each control.
func _g_focus() -> void:
	for spec: Array in [[1.0, "en", Vector2i(1440, 960)], [1.5, "ru", Vector2i(1280, 800)]]:
		var s: float = spec[0]
		var lang: String = spec[1]
		var wsize: Vector2i = spec[2]
		var ed: EditorMain = await _editor(wsize, s, lang)
		ed.open_settings_dialog()
		await _frames(6)
		await _walk_focus(
			ed.get_settings_dialog(),
			s,
			"settings_%s_s%03d" % [lang, roundi(s * 100.0)],
			30,
		)
		ed.get_settings_dialog().hide()
		await _frames(3)
		ed.open_about_dialog()
		await _frames(6)
		await _walk_focus(
			ed.get_about_dialog(),
			s,
			"about_%s_s%03d" % [lang, roundi(s * 100.0)],
			10,
		)
		await _close(ed)


func _walk_focus(dlg: Window, s: float, tag: String, max_steps: int) -> void:
	var seen: Array[Control] = []
	var order: PackedStringArray = PackedStringArray()
	for i: int in range(max_steps):
		var fo: Control = dlg.get_viewport().gui_get_focus_owner()
		if fo == null:
			print("qa4: focus %s step %d: no focus owner" % [tag, i])
		elif seen.has(fo):
			break
		else:
			seen.append(fo)
			await _frames(2)
			var img: Image = await _grab()
			var sides: String = _ring_sides(img, dlg, fo, s)
			var _o: bool = order.append("%s[%s]" % [fo.name, sides])
			if i < 3 or sides != "TRBL":
				var r: Rect2 = fo.get_global_rect()
				var p: Vector2 = (Vector2(dlg.position) + r.position) * s - Vector2(12, 12)
				var crop: Rect2i = Rect2i(
					Vector2i(p),
					Vector2i((r.size * s).ceil()) + Vector2i(24, 24),
				)
				crop = crop.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
				if crop.size.x > 4 and crop.size.y > 4:
					_save(img.get_region(crop), "focus_%s_%02d_%s" % [tag, i, fo.name])
		for pressed: bool in [true, false]:
			var ev: InputEventKey = InputEventKey.new()
			ev.keycode = KEY_TAB
			ev.physical_keycode = KEY_TAB
			ev.pressed = pressed
			Input.parse_input_event(ev)
		await _frames(2)
	print("qa4: focus order %s (%d): %s" % [tag, order.size(), " > ".join(order)])


## Returns which sides (T/R/B/L) show an ACCENT-coloured line around the control.
func _ring_sides(img: Image, dlg: Window, c: Control, s: float) -> String:
	var r: Rect2 = c.get_global_rect()
	var p0: Vector2 = (Vector2(dlg.position) + r.position) * s
	var p1: Vector2 = p0 + r.size * s
	var acc: Color = EvaEditorTheme.ACCENT
	var out: String = ""
	var best: float = 0.0
	# top / bottom: scan rows in a band of +-5 px around the edge
	for side: String in ["T", "R", "B", "L"]:
		best = 0.0
		for d: int in range(-5, 6):
			var hits: int = 0
			var total: int = 0
			if side == "T" or side == "B":
				var y: int = roundi((p0.y if side == "T" else p1.y)) + d
				for x: int in range(roundi(p0.x) + 4, roundi(p1.x) - 4):
					if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
						total += 1
						if _same(img.get_pixel(x, y), acc, 0.06):
							hits += 1
			else:
				var x2: int = roundi((p0.x if side == "L" else p1.x)) + d
				for y2: int in range(roundi(p0.y) + 4, roundi(p1.y) - 4):
					if x2 >= 0 and y2 >= 0 and x2 < img.get_width() and y2 < img.get_height():
						total += 1
						if _same(img.get_pixel(x2, y2), acc, 0.06):
							hits += 1
			if total > 0:
				best = maxf(best, float(hits) / float(total))
		if best >= 0.6:
			out += side
	return out


func _seven(prefix: String, x0: float, y: float, long_id: bool) -> Array[NodeDef]:
	var out: Array[NodeDef] = []
	var i: int = 0
	for t: String in NodeDef.ALL_TYPES:
		var id: String = "%s_%s" % [prefix, t.to_lower()]
		if long_id:
			id += "_with_a_very_long_identifier_%d" % i
		out.append(_mk(id, t, Vector2(x0 + 260.0 * float(i), y)))
		i += 1
	return out


func _g_nodes() -> void:
	var rows: Array[String] = [
		"default",
		"selected",
		"live",
		"mcp",
		"sel_live_mcp",
		"sel_live_mcp_longid",
	]
	var nodes: Array[NodeDef] = []
	for r: int in range(rows.size()):
		nodes.append_array(_seven(rows[r], 0.0, 210.0 * float(r), rows[r].ends_with("longid")))
	var ed: EditorMain = await _editor(Vector2i(2600, 1500), 1.0, "en")
	ed.load_project(_project("Node states", nodes, []), "")
	await _frames(6)
	var ge: EvaGraphEdit = ed.get_graph_edit()
	ge.zoom = 1.0
	ge.scroll_offset = Vector2(-30.0, -20.0)
	for nd: NodeDef in nodes:
		var gn: EvaGraphNode = _node(ge, nd.id)
		if gn == null:
			printerr("qa4: missing node %s" % nd.id)
			continue
		var row: String = nd.id.split("_")[0]
		var sel: bool = nd.id.begins_with("selected") or nd.id.begins_with("sel_")
		var live: bool = nd.id.begins_with("live") or nd.id.begins_with("sel_")
		var mcp: bool = nd.id.begins_with("mcp") or nd.id.begins_with("sel_")
		gn.selected = sel
		gn.set_sim_active(live)
		gn.set_mcp_active(mcp)
		if row == "sel":
			print(
				"qa4: %s border=%s w=%d selbar=%s live_tag=%s mcp_tag=%s id_label='%s'"
				% [
					nd.id,
					gn.get_outer_border_color().to_html(false),
					gn.get_outer_border_width(),
					gn.has_selection_bar(),
					gn.get_live_tag().visible,
					gn.get_mcp_tag().visible,
					gn.get_node_id_label().text,
				]
			)
	await _frames(20)
	var img: Image = await _shot("nodes_7types_x_states_zoom100")
	var gr: Rect2 = ge.get_global_rect()
	_save(
		img.get_region(Rect2i(Vector2i(gr.position), Vector2i(gr.size))),
		"nodes_7types_x_states_canvas",
	)
	await _close(ed)


func _g_ports() -> void:
	var nodes: Array[NodeDef] = [
		_mk("start", NodeDef.TYPE_START, Vector2(0, 160)),
		_mk("s1", NodeDef.TYPE_SPEECH, Vector2(240, 160)),
		_mk("c1", NodeDef.TYPE_CHOICE, Vector2(540, 160)),
		_mk("v1", NodeDef.TYPE_SET_VAR, Vector2(840, 40)),
		_mk("b1", NodeDef.TYPE_BRANCH, Vector2(840, 300)),
		_mk("cmd", NodeDef.TYPE_COMMAND, Vector2(1140, 300)),
		_mk("end", NodeDef.TYPE_END, Vector2(1440, 120)),
	]
	var links: Array[PackedStringArray] = [
		PackedStringArray(["start", "0", "s1", "0"]),
		PackedStringArray(["s1", "0", "c1", "0"]),
		PackedStringArray(["c1", "0", "v1", "0"]),
		PackedStringArray(["c1", "1", "b1", "0"]),
		PackedStringArray(["b1", "0", "cmd", "0"]),
		PackedStringArray(["b1", "1", "end", "0"]),
		PackedStringArray(["v1", "0", "end", "0"]),
	]
	var ed: EditorMain = await _editor(Vector2i(2600, 1500), 1.0, "en")
	ed.load_project(_project("Ports", nodes, links), "")
	await _frames(6)
	var ge: EvaGraphEdit = ed.get_graph_edit()
	var gr: Rect2 = ge.get_global_rect()
	for z: float in [0.5, 1.0, 2.0]:
		ge.zoom = z
		ge.scroll_offset = Vector2(-40.0, -40.0) if z < 2.0 else Vector2(300.0 * z, 0.0)
		await _frames(6)
		var img: Image = await _grab()
		_save(
			img.get_region(Rect2i(Vector2i(gr.position), Vector2i(gr.size))),
			"ports_all_types_zoom%03d" % roundi(z * 100.0),
		)
	# hover over the free COMMAND output and drag from it into empty space at 100 %
	ge.zoom = 1.0
	ge.scroll_offset = Vector2(-40.0, -40.0)
	await _frames(6)
	var gn: EvaGraphNode = _node(ge, "cmd")
	var p: Vector2 = gr.position + gn.position + gn.get_output_port_position(0) * ge.zoom
	_motion(p, 0)
	await _frames(4)
	var hov: Image = await _grab()
	_save(
		hov.get_region(Rect2i(Vector2i(p) - Vector2i(260, 120), Vector2i(400, 240))),
		"ports_hover_free_output_zoom100",
	)
	print(
		"qa4: hover cmd out hot=%s connected=%s"
		% [gn.is_port_hot(false, 0), gn.is_port_connected(false, 0)]
	)
	_button(p, true)
	await _frames(2)
	_motion(p + Vector2(160, 90), MOUSE_BUTTON_MASK_LEFT)
	await _frames(4)
	var drg: Image = await _grab()
	_save(
		drg.get_region(Rect2i(Vector2i(p) - Vector2i(260, 120), Vector2i(520, 320))),
		"ports_drag_from_free_output_zoom100",
	)
	# cancel the drag with Esc, then release
	for pressed: bool in [true, false]:
		var ev: InputEventKey = InputEventKey.new()
		ev.keycode = KEY_ESCAPE
		ev.physical_keycode = KEY_ESCAPE
		ev.pressed = pressed
		Input.parse_input_event(ev)
	await _frames(3)
	_button(p + Vector2(160, 90), false)
	await _frames(6)
	var aft: Image = await _grab()
	_save(aft, "ports_after_drag_release_empty_zoom100")
	var conns: int = ge.get_connection_list().size()
	print(
		"qa4: after drag cancel connections=%d (expect 7), popups visible=%s"
		% [conns, _visible_popups(ed)]
	)
	# multiple input: END has two inputs; remove one link, END input must stay connected
	var gend: EvaGraphNode = _node(ge, "end")
	print("qa4: end input connected (2 links) = %s" % gend.is_port_connected(true, 0))
	await _close(ed)


func _visible_popups(n: Node) -> String:
	var names: PackedStringArray = PackedStringArray()
	for c: Node in n.find_children("*", "Window", true, false):
		var w: Window = c as Window
		if w.visible:
			var _a: bool = names.append(w.name)
	return ",".join(names)


func _motion(vp_pos: Vector2, mask: int) -> void:
	var mm: InputEventMouseMotion = InputEventMouseMotion.new()
	mm.position = vp_pos
	mm.global_position = vp_pos
	mm.button_mask = mask
	root.push_input(mm, true)


func _button(vp_pos: Vector2, pressed: bool) -> void:
	var ev: InputEventMouseButton = InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	ev.pressed = pressed
	ev.position = vp_pos
	ev.global_position = vp_pos
	root.push_input(ev, true)


func _dense_project(count: int) -> StoryProject:
	var types: Array[String] = [
		NodeDef.TYPE_SPEECH,
		NodeDef.TYPE_SPEECH,
		NodeDef.TYPE_CHOICE,
		NodeDef.TYPE_SPEECH,
		NodeDef.TYPE_SET_VAR,
		NodeDef.TYPE_BRANCH,
		NodeDef.TYPE_COMMAND,
		NodeDef.TYPE_SPEECH,
	]
	var nodes: Array[NodeDef] = [_mk("start", NodeDef.TYPE_START, Vector2(0, 300))]
	var links: Array[PackedStringArray] = []
	var prev: String = "start"
	for i: int in range(count - 2):
		var t: String = types[i % types.size()]
		var col: int = 1 + i / 4
		var row: int = i % 4
		var id: String = "%s_%02d" % [t.to_lower(), i]
		nodes.append(_mk(id, t, Vector2(300.0 * float(col), 40.0 + 200.0 * float(row))))
		links.append(PackedStringArray([prev, "0", id, "0"]))
		prev = id
	nodes.append(_mk("end", NodeDef.TYPE_END, Vector2(300.0 * float(2 + (count - 2) / 4), 300)))
	links.append(PackedStringArray([prev, "0", "end", "0"]))
	return _project("Dense graph", nodes, links)


func _g_dense() -> void:
	var ed: EditorMain = await _editor(Vector2i(1440, 900), 1.0, "en")
	ed.load_project(_dense_project(40), "")
	await _frames(8)
	var ge: EvaGraphEdit = ed.get_graph_edit()
	var g1: EvaGraphNode = _node(ge, "choice_02")
	var g2: EvaGraphNode = _node(ge, "speech_07")
	var g3: EvaGraphNode = _node(ge, "command_06")
	if g1 != null:
		ge.set_selected(g1)
	if g2 != null:
		g2.set_sim_active(true)
	if g3 != null:
		g3.set_mcp_active(true)
	print(
		"qa4: dense nodes=%d connections=%d"
		% [ed.get_graph_node_count(), ge.get_connection_list().size()]
	)
	for z: float in [0.8, 0.4]:
		ge.zoom = z
		ge.scroll_offset = Vector2(-20.0, -20.0)
		await _frames(10)
		var _i: Image = await _shot("dense_graph_40nodes_zoom%03d_1440x900" % roundi(z * 100.0))
	await _close(ed)


func _g_grid() -> void:
	for s: float in [1.25, 1.5]:
		var ed: EditorMain = await _editor(Vector2i(1200, 800), s, "en")
		var _o: bool = ed.open_project_file(ProjectSettings.globalize_path(SAMPLE_PATH))
		await _frames(6)
		var ge: EvaGraphEdit = ed.get_graph_edit()
		var tag: String = "%03d" % roundi(s * 100.0)
		for z: float in [0.4, 0.8, 1.0, 2.0]:
			ge.zoom = z
			ge.scroll_offset = Vector2(-60.0, -60.0)
			await _frames(4)
			var img: Image = await _grab()
			_save(img, "grid_s%s_zoom%03d" % [tag, roundi(z * 100.0)])
			print(
				"qa4: grid s%s zoom%03d dot sizes %s"
				% [tag, roundi(z * 100.0), _dot_hist(img, ge, s)]
			)
		ge.zoom = 1.0
		for i: int in range(6):
			ge.scroll_offset = Vector2(-60.0 + 7.3 * float(i), -60.0 + 3.7 * float(i))
			await _frames(3)
			var pimg: Image = await _grab()
			if i < 3:
				_save(pimg, "grid_s%s_pan%d" % [tag, i])
			print("qa4: grid s%s pan%d dot sizes %s" % [tag, i, _dot_hist(pimg, ge, s)])
		await _close(ed)


## Histogram of dot widths x heights (device px) in an empty canvas strip.
func _dot_hist(img: Image, ge: EvaGraphEdit, s: float) -> String:
	var r: Rect2 = ge.get_global_rect()
	var x0: int = roundi(r.position.x * s) + 4
	var y0: int = roundi(r.position.y * s) + roundi(60.0 * s)
	var w: int = mini(roundi(r.size.x * s) - 8, roundi(260.0 * s))
	var h: int = roundi(120.0 * s)
	var bg: Color = img.get_pixel(x0 + 1, y0 + 1)
	var seen: Dictionary[Vector2i, bool] = { }
	var hist: Dictionary[String, int] = { }
	for y: int in range(y0, y0 + h):
		for x: int in range(x0, x0 + w):
			var key: Vector2i = Vector2i(x, y)
			if seen.has(key):
				continue
			var c: Color = img.get_pixel(x, y)
			if _same(c, EvaEditorTheme.BG_DEEP, 0.01) or _same(c, bg, 0.01):
				continue
			var dw: int = 0
			while x + dw < x0 + w and _same(img.get_pixel(x + dw, y), c, 0.01):
				dw += 1
			var dh: int = 0
			while y + dh < y0 + h and _same(img.get_pixel(x, y + dh), c, 0.01):
				dh += 1
			for yy: int in range(y, y + dh):
				for xx: int in range(x, x + dw):
					seen[Vector2i(xx, yy)] = true
			var k: String = "%dx%d" % [dw, dh]
			hist[k] = hist.get(k, 0) + 1
	return str(hist)


func _g_perf() -> void:
	var ed: EditorMain = await _editor(Vector2i(2560, 1600), 1.0, "en")
	ed.load_project(_dense_project(50), "")
	await _frames(8)
	var ge: EvaGraphEdit = ed.get_graph_edit()
	print("qa4: perf canvas size=%s" % ge.size)
	for z: float in [0.6, 0.55, 1.0]:
		ge.zoom = z
		await _frames(10)
		var t0: int = Time.get_ticks_usec()
		var frames: int = 90
		for i: int in range(frames):
			ge.scroll_offset = Vector2(-200.0 + 3.3 * float(i), -100.0 + 1.7 * float(i))
			await process_frame
		var dt: float = float(Time.get_ticks_usec() - t0) / float(frames) / 1000.0
		var t1: int = Time.get_ticks_usec()
		var reps: int = 50
		var pts: Array[PackedVector2Array] = []
		for _r: int in range(reps):
			pts = EvaGraphEdit.grid_dot_points(
				ge.scroll_offset,
				ge.size,
				z,
				20.0,
				1.0,
				Vector2.ZERO,
			)
		var gen_ms: float = float(Time.get_ticks_usec() - t1) / float(reps) / 1000.0
		print(
			(
				"qa4: perf zoom %.2f pan frame avg %.2f ms (%.1f fps, llvmpipe), grid_dot_points %.2f ms for %d minor + %d major dots"
				% [z, dt, 1000.0 / dt, gen_ms, pts[0].size() / 2, pts[1].size() / 2]
			)
		)
	await _close(ed)


## Hover icon on a toggle while UI scale changes under the cursor.
func _g_togglescale() -> void:
	var ed: EditorMain = await _editor(Vector2i(1280, 800), 1.0, "en")
	ed.open_settings_dialog()
	await _frames(6)
	var dlg: EvaSettingsDialog = ed.get_settings_dialog()
	var tg: CheckButton = dlg.get_mcp_autostart_check()
	var r: Rect2 = tg.get_global_rect()
	var p: Vector2 = Vector2(dlg.position) + r.position + Vector2(r.size.x - 20.0, r.size.y * 0.5)
	_motion(p, 0)
	await _frames(4)
	var a: Image = await _grab()
	_save(a.get_region(_crop_rect(dlg, tg, 1.0, a)), "togglescale_hover_s100")
	for s: float in [1.5, 2.0, 1.0]:
		ed.get_settings().set_ui_scale(s)
		dlg.ui_scale_changed.emit(s)
		ed.get_window().size = Vector2i(roundi(1280.0 * s), roundi(800.0 * s))
		await _frames(6)
		var b: Image = await _grab()
		_save(
			b.get_region(_crop_rect(dlg, tg, s, b)),
			"togglescale_after_switch_s%03d" % roundi(s * 100.0),
		)
		print(
			"qa4: togglescale s=%.2f hovered=%s icon=%s"
			% [s, tg.is_hovered(), tg.get_theme_icon("unchecked").get_size()]
		)
	await _close(ed)


func _crop_rect(dlg: Window, c: Control, s: float, img: Image) -> Rect2i:
	var r: Rect2 = c.get_global_rect()
	var p: Vector2 = (Vector2(dlg.position) + r.position) * s - Vector2(8, 8)
	var cr: Rect2i = Rect2i(Vector2i(p), Vector2i((r.size * s).ceil()) + Vector2i(16, 16))
	return cr.intersection(Rect2i(Vector2i.ZERO, img.get_size()))


## A physical 1280x800 screen at UI scale 1.0 / 1.25 / 1.5 / 2.0 (logical size = 1280x800 / scale).
func _g_device() -> void:
	for s: float in [1.0, 1.25, 1.5, 2.0]:
		for lang: String in ["ru", "en"]:
			if lang == "en" and s != 1.5:
				continue
			var logical: Vector2i = Vector2i(roundi(1280.0 / s), roundi(800.0 / s))
			var ed: EditorMain = await _editor(logical, s, lang)
			ed.get_window().size = Vector2i(1280, 800)
			await _frames(4)
			var _o: bool = ed.open_project_file(ProjectSettings.globalize_path(SAMPLE_PATH))
			await _frames(6)
			_select_first_speech(ed)
			await _frames(4)
			var tag: String = "device1280x800_s%03d_%s" % [roundi(s * 100.0), lang]
			var _a: Image = await _shot(tag + "_editor")
			ed.open_settings_dialog()
			await _frames(6)
			var dlg: EvaSettingsDialog = ed.get_settings_dialog()
			var _b: Image = await _shot(tag + "_settings")
			var sc: ScrollContainer = _find_scroll(dlg)
			var info: String = "-"
			if sc != null:
				var vb: VScrollBar = sc.get_v_scroll_bar()
				info = "scroll visible=%s max=%.0f page=%.0f" % [vb.visible, vb.max_value, vb.page]
				sc.scroll_vertical = 100000
				await _frames(4)
				var _c: Image = await _shot(tag + "_settings_bottom")
			var vp: Vector2 = ed.get_viewport().get_visible_rect().size
			print(
				(
					"qa4: %s logical viewport=%s dialog pos=%s size=%s fits=%s %s"
					% [
						tag,
						vp,
						dlg.position,
						dlg.size,
						dlg.position.y >= 0 and dlg.position.y + dlg.size.y <= roundi(vp.y),
						info,
					]
				)
			)
			await _close(ed)


## About dialog size over the first frames, on first and second open.
func _g_aboutprobe() -> void:
	for lang: String in ["en", "ru"]:
		var ed: EditorMain = await _editor(Vector2i(1440, 960), 1.0, lang)
		var dlg: EvaAboutDialog = ed.get_about_dialog()
		for attempt: int in range(2):
			ed.open_about_dialog()
			for f: int in range(8):
				await RenderingServer.frame_post_draw
				var fo: Control = dlg.get_viewport().gui_get_focus_owner()
				print(
					(
						"qa4: about %s open#%d frame %d pos=%s size=%s min=%s focus=%s"
						% [
							lang,
							attempt + 1,
							f,
							dlg.position,
							dlg.size,
							dlg.get_contents_minimum_size(),
							fo.name if fo != null else "-",
						]
					)
				)
				if f == 7:
					var _i: Image = await _shot(
						"about_probe_%s_open%d_frame7" % [lang, attempt + 1]
					)
				await process_frame
			dlg.hide()
			await _frames(3)
		await _close(ed)


## Fix pass: Shortcuts, Settings and About on 1280x800 at UI 150% (logical 853x533).
func _g_dialogs() -> void:
	for lang: String in ["en", "ru"]:
		var ed: EditorMain = await _editor(Vector2i(853, 533), 1.5, lang)
		for which: String in ["shortcuts", "settings", "about", "open"]:
			var dlg: Window = null
			match which:
				"shortcuts":
					ed.open_shortcuts_dialog()
					dlg = ed.get_shortcuts_dialog()
				"settings":
					ed.open_settings_dialog()
					dlg = ed.get_settings_dialog()
				"about":
					ed.open_about_dialog()
					dlg = ed.get_about_dialog()
				_:
					var fd: FileDialog = ed.get_file_dialogs().values()[0]
					fd.popup_centered_ratio(0.6)
					dlg = fd
			await _frames(6)
			var _i: Image = await _shot("dialog_%s_1280x800_s150_%s" % [which, lang])
			print(
				"qa4: %s %s pos=%s size=%s win=%s"
				% [which, lang, dlg.position, dlg.size, ed.get_viewport().get_visible_rect().size]
			)
			dlg.hide()
			await _frames(2)
		await _close(ed)
		var big: EditorMain = await _editor(Vector2i(1600, 900), 1.0, lang)
		big.open_shortcuts_dialog()
		await _frames(6)
		var _b: Image = await _shot("dialog_shortcuts_1600x900_s100_%s" % lang)
		print("qa4: shortcuts 1x %s size=%s" % [lang, big.get_shortcuts_dialog().size])
		await _close(big)
