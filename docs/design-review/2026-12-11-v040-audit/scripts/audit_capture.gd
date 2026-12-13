extends SceneTree
## Design review 2026-12-11 (v0.4.0): real-pixel captures of the editor on X11 (Xvfb).
##   Xvfb :97 -screen 0 3200x2200x24 -nolisten tcp &
##   DISPLAY=:97 godot --display-driver x11 --rendering-driver opengl3 --path . \
##     --script <abs>/audit_capture.gd -- --out=<abs dir> [--only=matrix,flows,behav]
## Sizes are PHYSICAL window pixels; UI scale is applied through the editor's own setting.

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
	_tmp = ProjectSettings.globalize_path("user://audit_%d" % Time.get_ticks_usec())
	_run()


func _want(g: String) -> bool:
	return _only.is_empty() or _only.split(",").has(g)


func _run() -> void:
	var _d: Error = DirAccess.make_dir_recursive_absolute(_out)
	var _t: Error = DirAccess.make_dir_recursive_absolute(_tmp)
	await process_frame
	if _want("matrix"):
		await _g_matrix()
	if _want("flows"):
		await _g_flows()
	if _want("behav"):
		await _g_behav()
	print("audit: %d screenshots in %s" % [_n, _out])
	quit(0)

# --- helpers ---------------------------------------------------------------------------------


func _editor(phys: Vector2i, s: float, lang: String) -> EditorMain:
	var ed: EditorMain = (load(SCENE_PATH) as PackedScene).instantiate() as EditorMain
	ed.settings_path = _tmp.path_join("s_%d.cfg" % Time.get_ticks_usec())
	root.add_child(ed)
	await _frames(3)
	ed.get_settings().set_ui_scale(s)
	ed.get_settings_dialog().ui_scale_changed.emit(s)
	var win: Window = ed.get_window()
	win.size = phys
	ed.set_ui_language(lang)
	await _frames(6)
	return ed


func _close(ed: Node) -> void:
	for c: Node in ed.get_children(true):
		if c is Window and (c as Window).visible:
			(c as Window).hide()
	ed.queue_free()
	await _frames(3)


func _frames(n: int) -> void:
	for _i: int in range(n):
		await process_frame


func _shot(label: String) -> Image:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var err: Error = img.save_png(_out.path_join("%s.png" % label))
	if err == OK:
		_n += 1
	return img


func _tag(phys: Vector2i, s: float, lang: String) -> String:
	return "%dx%d_s%03d_%s" % [phys.x, phys.y, roundi(s * 100.0), lang]


func _first_of_type(ed: EditorMain, type_word: String) -> EvaGraphNode:
	for child: Node in ed.get_graph_edit().get_children():
		var gn: EvaGraphNode = child as EvaGraphNode
		if gn != null and gn.title.to_upper().contains(type_word):
			return gn
	return null


func _log_rect(label: String, w: Window) -> void:
	if w == null:
		print("audit: %s = null" % label)
		return
	print("audit: %s pos=%s size=%s visible=%s" % [label, w.position, w.size, w.visible])


func _popup_menu(mb: MenuButton) -> PopupMenu:
	var pm: PopupMenu = mb.get_popup()
	pm.position = Vector2i(mb.get_screen_position() + Vector2(0, mb.size.y))
	pm.popup()
	return pm

# --- groups ----------------------------------------------------------------------------------


## Main screen states across resolution x language x UI scale.
func _g_matrix() -> void:
	for phys: Vector2i in [Vector2i(1440, 960), Vector2i(1280, 800), Vector2i(1920, 1080)]:
		for s: float in [1.0, 1.5]:
			for lang: String in ["en", "ru"]:
				var tag: String = _tag(phys, s, lang)
				var ed: EditorMain = await _editor(phys, s, lang)
				var _e: Image = await _shot("m_%s_00_empty" % tag)
				var _o: bool = ed.open_project_file(ProjectSettings.globalize_path(SAMPLE_PATH))
				await _frames(8)
				var _a: Image = await _shot("m_%s_01_sample" % tag)
				var sp: EvaGraphNode = _first_of_type(ed, "SPEECH")
				if sp != null:
					ed.get_graph_edit().set_selected(sp)
				await _frames(6)
				var _b: Image = await _shot("m_%s_02_selected" % tag)
				ed.open_settings_dialog()
				await _frames(8)
				var _c: Image = await _shot("m_%s_03_settings" % tag)
				_log_rect("%s settings" % tag, ed.get_settings_dialog())
				ed.get_settings_dialog().hide()
				await _frames(3)
				ed.open_about_dialog()
				await _frames(8)
				var _f: Image = await _shot("m_%s_04_about" % tag)
				_log_rect("%s about" % tag, ed.get_about_dialog())
				ed.get_about_dialog().hide()
				await _frames(3)
				ed.open_shortcuts_dialog()
				await _frames(8)
				var _g: Image = await _shot("m_%s_05_shortcuts" % tag)
				ed.get_shortcuts_dialog().hide()
				await _frames(3)
				ed.get_right_tabs().current_tab = 1
				var _ok: bool = ed.get_simulator_panel().start_simulation(
					ed.get_active_episode_id()
				)
				await _frames(8)
				var _h: Image = await _shot("m_%s_06_simulator" % tag)
				await _close(ed)


## Left tabs, menus, file dialogs, simulator steps, empty states at 1440x960 EN/RU 1.0.
func _g_flows() -> void:
	for lang: String in ["en", "ru"]:
		var phys: Vector2i = Vector2i(1440, 960)
		var tag: String = _tag(phys, 1.0, lang)
		var ed: EditorMain = await _editor(phys, 1.0, lang)
		var _o: bool = ed.open_project_file(ProjectSettings.globalize_path(SAMPLE_PATH))
		await _frames(8)
		var lp: LeftBrowserPanel = ed.get_left_panel()
		var tabs: TabContainer = lp
		if tabs != null:
			for i: int in range(tabs.get_tab_count()):
				tabs.current_tab = i
				await _frames(5)
				var _t: Image = await _shot("f_%s_left_tab%d" % [tag, i])
		# Menus
		var pm: PopupMenu = _popup_menu(ed.get_main_menu())
		await _frames(5)
		var _m1: Image = await _shot("f_%s_menu_main" % tag)
		pm.hide()
		var hm: PopupMenu = _popup_menu(ed.get_help_menu())
		await _frames(5)
		var _m2: Image = await _shot("f_%s_menu_help" % tag)
		hm.hide()
		var am: PopupMenu = _popup_menu(ed.get_graph_edit().get_add_menu())
		await _frames(5)
		var _m3: Image = await _shot("f_%s_menu_add" % tag)
		am.hide()
		await _frames(3)
		# File dialogs
		var fds: Dictionary[String, FileDialog] = ed.get_file_dialogs()
		for key: String in fds.keys():
			var fd: FileDialog = fds[key]
			ed._popup_file_dialog(fd, EvaEditorSettings.DIR_OPEN)
			await _frames(8)
			var _fd: Image = await _shot("f_%s_filedlg_%s" % [tag, key])
			_log_rect("%s filedlg %s" % [tag, key], fd)
			fd.hide()
			await _frames(3)
		# Simulator: start and step
		ed.get_right_tabs().current_tab = 1
		var sim: SimulatorPanel = ed.get_simulator_panel()
		var _ok: bool = sim.start_simulation(ed.get_active_episode_id())
		await _frames(6)
		for st: int in range(4):
			var _s: bool = _press_first_button(sim, ["Next", "Далее", "1.", "Mock"])
			await _frames(6)
			var _si: Image = await _shot("f_%s_sim_step%d" % [tag, st])
		# Settings scrolled to bottom
		ed.open_settings_dialog()
		await _frames(8)
		var sc: ScrollContainer = _find_scroll(ed.get_settings_dialog())
		if sc != null:
			sc.scroll_vertical = 100000
			await _frames(5)
			var _sb: Image = await _shot("f_%s_settings_bottom" % tag)
		ed.get_settings_dialog().hide()
		await _frames(3)
		# New project (empty graph state)
		var proj: StoryProject = StoryProject.new()
		proj.project_name = "Untitled"
		var ep: EpisodeDef = EpisodeDef.create("episode_01", "Episode 1")
		proj.episodes = [ep]
		ed.load_project(proj, "")
		await _frames(8)
		var _np: Image = await _shot("f_%s_new_project_empty_episode" % tag)
		await _close(ed)


## Behaviour frames: minimap toggle, auto-layout artefact, double-click.
func _g_behav() -> void:
	for phys: Vector2i in [Vector2i(1440, 960), Vector2i(1920, 1080)]:
		var tag: String = _tag(phys, 1.0, "en")
		var ed: EditorMain = await _editor(phys, 1.0, "en")
		var _o: bool = ed.open_project_file(ProjectSettings.globalize_path(SAMPLE_PATH))
		await _frames(8)
		var ge: EvaGraphEdit = ed.get_graph_edit()
		print("audit: %s canvas size=%s" % [tag, ge.size])
		var mb: Button = ge.get_minimap_button()
		var _b0: Image = await _shot("b_%s_minimap_before" % tag)
		mb.button_pressed = true
		await _frames(6)
		var _b1: Image = await _shot("b_%s_minimap_after_press" % tag)
		print(
			"audit: %s minimap pressed=%s enabled=%s intent=%s canvas_w=%.0f"
			% [tag, mb.button_pressed, ge.minimap_enabled, ge.is_minimap_intent(), ge.size.x]
		)
		mb.button_pressed = false
		await _frames(3)
		# Auto layout at zoom 0.6
		ge.zoom = 0.6
		await _frames(6)
		var _z0: Image = await _shot("b_%s_autolayout_0_zoom60_before" % tag)
		ge.get_auto_layout_button().pressed.emit()
		await _frames(2)
		var _z1: Image = await _shot("b_%s_autolayout_1_during" % tag)
		await create_timer(0.8).timeout
		await _frames(2)
		var _z2: Image = await _shot("b_%s_autolayout_2_after_tween" % tag)
		var sp: EvaGraphNode = _first_of_type(ed, "SPEECH")
		if sp != null:
			print("audit: %s after layout node scale=%s zoom=%.2f" % [tag, sp.scale, ge.zoom])
		ge.scroll_offset = ge.scroll_offset + Vector2(0, 1)
		await _frames(4)
		var _z3: Image = await _shot("b_%s_autolayout_3_after_scroll" % tag)
		if sp != null:
			print("audit: %s after scroll node scale=%s" % [tag, sp.scale])
		await _close(ed)


func _find_tabs(n: Node) -> TabContainer:
	for c: Node in n.get_children(true):
		if c is TabContainer:
			return c as TabContainer
		var f: TabContainer = _find_tabs(c)
		if f != null:
			return f
	return null


func _find_scroll(n: Node) -> ScrollContainer:
	for c: Node in n.get_children(true):
		if c is ScrollContainer:
			return c as ScrollContainer
		var f: ScrollContainer = _find_scroll(c)
		if f != null:
			return f
	return null


func _press_first_button(n: Node, words: Array[String]) -> bool:
	for c: Node in n.get_children(true):
		var b: Button = c as Button
		if b != null and b.is_visible_in_tree() and not b.disabled:
			for w: String in words:
				if b.text.begins_with(w) or b.name.contains(w):
					b.pressed.emit()
					return true
		if _press_first_button(c, words):
			return true
	return false
