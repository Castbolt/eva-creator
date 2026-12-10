extends SceneTree
## QA capture of the incompatible port state during a drag and the toggle / checkbox hover icons
## (UI spec §6.1, §6.2 step 6, §4.1, §14 step 11). Needs a real display (not --headless):
##   godot --display-driver x11 --path . --script res://tests/qa/capture_port_states.gd \
##     -- --out=/abs/dir

const SCENE_PATH: String = "res://scenes/editor_main.tscn"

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
	_tmp = ProjectSettings.globalize_path("user://port_capture_%d" % Time.get_ticks_usec())
	_run()


func _run() -> void:
	var _dir_ok: Error = DirAccess.make_dir_recursive_absolute(_out)
	var _tmp_ok: Error = DirAccess.make_dir_recursive_absolute(_tmp)
	await process_frame
	await _shoot_ports()
	await _shoot_toggles()
	var _rm: Error = DirAccess.remove_absolute(_tmp.path_join("ports.cfg"))
	var _rm_dir: Error = DirAccess.remove_absolute(_tmp)
	print("capture: %d screenshots in %s" % [_count, _out])
	quit(0)


func _shoot_ports() -> void:
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	var ed: EditorMain = packed.instantiate() as EditorMain
	ed.settings_path = _tmp.path_join("ports.cfg")
	root.add_child(ed)
	await _frames(3)
	ed.get_window().size = Vector2i(1440, 960)
	ed.load_project(_fixture(), "")
	await _frames(3)
	var ge: EvaGraphEdit = ed.get_graph_edit()
	ge.zoom = 2.0
	ge.scroll_offset = Vector2(200.0, 40.0)
	await _frames(3)
	var gn_c1: EvaGraphNode = _node(ge, "c1")
	var gn_s1: EvaGraphNode = _node(ge, "s1")
	if gn_c1 == null or gn_s1 == null:
		printerr("capture: fixture nodes missing")
		return
	var gpos: Vector2 = ge.get_global_rect().position
	var c1_out0: Vector2 = gpos + gn_c1.position + gn_c1.get_output_port_position(0) * ge.zoom
	var c1_out1: Vector2 = gpos + gn_c1.position + gn_c1.get_output_port_position(1) * ge.zoom
	var s1_in0: Vector2 = gpos + gn_s1.position + gn_s1.get_input_port_position(0) * ge.zoom
	_motion(c1_out0, 0)
	_button(c1_out0, true)
	await _frames(2)
	_motion(c1_out1, MOUSE_BUTTON_MASK_LEFT)
	await _frames(3)
	_save(await _grab(), "ports_drag_invalid_sibling_output_zoom200")
	_motion(s1_in0, MOUSE_BUTTON_MASK_LEFT)
	await _frames(3)
	_save(await _grab(), "ports_drag_valid_input_zoom200")
	_motion(c1_out1, MOUSE_BUTTON_MASK_LEFT)
	await _frames(2)
	_button(c1_out1, false)
	await _frames(3)
	_save(await _grab(), "ports_after_drop_on_invalid_zoom200")
	ed.queue_free()
	await _frames(2)


func _shoot_toggles() -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.theme = EvaEditorTheme.build_theme(1.0)
	panel.position = Vector2(20.0, 20.0)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 12)
	panel.add_child(grid)
	root.add_child(panel)
	var hovered: Array[Button] = []
	for row: int in range(2):
		for col: int in range(4):
			var btn: Button = CheckButton.new() if row == 0 else CheckBox.new()
			btn.text = ["off", "on", "off hover", "on hover"][col]
			btn.button_pressed = col % 2 == 1
			EvaEditorTheme.enable_toggle_hover(btn)
			grid.add_child(btn)
			if col >= 2:
				hovered.append(btn)
	await _frames(2)
	for btn: Button in hovered:
		btn.mouse_entered.emit()
	await _frames(3)
	var img: Image = await _grab()
	var crop: Rect2i = Rect2i(Vector2i(panel.position), Vector2i(panel.size) + Vector2i(1, 1))
	_save(img.get_region(crop), "toggle_hover_states_1x")
	panel.queue_free()
	await _frames(2)


func _fixture() -> StoryProject:
	var proj: StoryProject = StoryProject.new()
	proj.project_name = "Port capture"
	var ep: EpisodeDef = EpisodeDef.new()
	ep.id = "ep_ports"
	ep.title = "Ports"
	var n_start: NodeDef = NodeDef.new()
	n_start.id = "start"
	n_start.node_type = NodeDef.TYPE_START
	n_start.position = Vector2(-300.0, 60.0)
	var n_choice: NodeDef = NodeDef.new()
	n_choice.id = "c1"
	n_choice.node_type = NodeDef.TYPE_CHOICE
	n_choice.position = Vector2(140.0, 60.0)
	n_choice.choices = [
		{ "id": "opt_a", "text_en": "Option A" },
		{ "id": "opt_b", "text_en": "Option B" },
	]
	var n_s1: NodeDef = NodeDef.new()
	n_s1.id = "s1"
	n_s1.node_type = NodeDef.TYPE_SPEECH
	n_s1.position = Vector2(460.0, 60.0)
	n_s1.text_en = "Target line"
	ep.nodes = [n_start, n_choice, n_s1]
	proj.episodes = [ep]
	return proj


func _node(ge: EvaGraphEdit, node_id: String) -> EvaGraphNode:
	for child: Node in ge.get_children():
		var gn: EvaGraphNode = child as EvaGraphNode
		if gn != null and gn.node_def_id == node_id:
			return gn
	return null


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
