extends SceneTree

var _editor: EditorMain = null
var _phase: int = 0
var _wait_frames: int = 0
var _nav_sel_id: String = ""
var _passed: int = 0
var _failures: Array[String] = []


func _initialize() -> void:
	var packed: PackedScene = ResourceLoader.load("res://scenes/editor_main.tscn") as PackedScene
	if packed == null:
		printerr("EDITOR SMOKE FAILED: could not load res://scenes/editor_main.tscn")
		quit(1)
		return
	_editor = packed.instantiate() as EditorMain
	if _editor == null:
		printerr("EDITOR SMOKE FAILED: root is not EditorMain")
		quit(1)
		return
	root.add_child(_editor)


func _process(_delta: float) -> bool:
	if _phase == 0:
		if _editor == null or not _editor.is_node_ready():
			return false
		_run_assertions()
		_wait_frames = 3
		_phase = 5
		return false
	if _phase == 5:
		_wait_frames -= 1
		if _wait_frames > 0:
			return false
		_run_touchpad_navigation_checks()
		_wait_frames = 2
		_phase = 6
		return false
	if _phase == 6:
		_wait_frames -= 1
		if _wait_frames > 0:
			return false
		_run_node_input_checks_space()
		_wait_frames = 2
		_phase = 7
		return false
	if _phase == 7:
		_wait_frames -= 1
		if _wait_frames > 0:
			return false
		_run_node_input_checks_hand()
		_editor.queue_free()
		_editor = null
		_phase = 1
		return false
	if _phase == 1:
		_phase = 2
		return false

	if _failures.is_empty():
		print("EDITOR SMOKE PASSED: %d checks OK, 0 failures." % _passed)
		quit(0)
	else:
		printerr("EDITOR SMOKE FAILED: %d passed, %d failed:" % [_passed, _failures.size()])
		for msg: String in _failures:
			printerr("  - %s" % msg)
		quit(1)
	return true


func _expect(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(label)


func _run_assertions() -> void:
	# 1. Demo sample auto-loaded into EditorMain
	var proj: StoryProject = _editor.get_project()
	_expect(proj != null, "Editor: project loaded on startup")
	if proj == null:
		return
	_expect(proj.project_name == "Cape Lighthouse", "Editor: demo 'Cape Lighthouse' loaded")

	# 2. GraphEdit rendered all nodes and connections
	var ep: EpisodeDef = proj.episodes[0]
	var graph: GraphEdit = _editor.get_graph_edit()
	_expect(graph != null, "Editor: GraphEdit exists")
	_expect(
		_editor.get_graph_node_count() == ep.nodes.size(),
		"Editor: %d GraphNodes rendered (got %d)"
		% [ep.nodes.size(), _editor.get_graph_node_count()],
	)
	var conns: Array[Dictionary] = graph.get_connection_list()
	_expect(
		conns.size() == ep.connections.size(),
		"Editor: %d connections rendered on GraphEdit (got %d)"
		% [ep.connections.size(), conns.size()],
	)

	# 3. Validation check
	var issues: Array[Dictionary] = _editor.run_validation(false)
	var err_count: int = EvaGraphValidator.count_by_severity(
		issues,
		EvaGraphValidator.SEVERITY_ERROR,
	)
	_expect(err_count == 0, "Editor: demo validates with 0 errors")

	# 4. Inspector focus on a SPEECH node and a CHOICE node
	_editor.focus_node("episode_01", "s1_open_01")
	_editor.focus_node("episode_01", "s1_reply")

	# 5. Live Simulator end-to-end check inside EditorMain (in-memory, no disk export)
	var sim: SimulatorPanel = _editor.get_simulator_panel()
	_expect(sim != null, "Editor: SimulatorPanel exists")
	var started: bool = sim.start_simulation("episode_01")
	_expect(started, "Simulator: started episode_01 in memory")

	var runner: EvaLiveRunner = sim.get_runner()
	_expect(
		runner.state.current_node_id == "s1_open_01",
		"Simulator: paused on first speech s1_open_01",
	)
	_expect(
		runner.get_mounted_episode_root() != null,
		"Simulator: mounted white Node tree in memory",
	)

	runner.advance() # s1_reply CHOICE
	_expect(
		runner.state.current_node_id == "s1_reply",
		"Simulator: advance moved to the s1_reply CHOICE",
	)
	var backed: bool = runner.step_back()
	_expect(
		backed and runner.state.current_node_id == "s1_open_01",
		"Simulator: step_back restored s1_open_01",
	)

	# Play through choices and commands
	var safety: int = 0
	var reached_choice: bool = false
	var reached_lens_cmd: bool = false
	while not runner.is_finished() and safety < 120:
		safety += 1
		var mode: String = runner.get_waiting_mode()
		if mode == NodeDef.TYPE_SPEECH:
			runner.advance()
		elif mode == NodeDef.TYPE_CHOICE:
			reached_choice = true
			var _ok_c: bool = runner.select_choice(0)
		elif mode == NodeDef.TYPE_COMMAND:
			var cur_id: String = runner.state.current_node_id
			if cur_id.contains("lens"):
				reached_lens_cmd = true
				var _ok_lens: bool = runner.complete_command({ "beacon_lens": "cobalt" })
			elif cur_id.contains("polish"):
				var _ok_pl: bool = runner.complete_command({ "lamp_cleaned": 95 })
			else:
				var _ok_cmd: bool = runner.complete_command({ })
		else:
			break

	_expect(reached_choice, "Simulator: encountered CHOICE node")
	_expect(reached_lens_cmd, "Simulator: encountered select_lens COMMAND node")
	_expect(runner.is_finished(), "Simulator: completed full playthrough in memory")
	_expect(
		runner.state.get_str("beacon_lens", "") == "cobalt",
		"Simulator: ScenarioState captured beacon_lens == cobalt",
	)

	# 6. Verify ALL UI text glyphs exist in ThemeDB.fallback_font (no tofu boxes!)
	var missing_glyphs: Array[String] = []
	var font: Font = ThemeDB.fallback_font
	_check_glyphs_recursive(_editor, font, missing_glyphs)
	_expect(
		missing_glyphs.is_empty(),
		"Glyphs: all UI labels/buttons/tabs use valid fallback_font glyphs (missing: %s)"
		% ", ".join(PackedStringArray(missing_glyphs)),
	)

	# 7. M-07: Verify all action buttons have focus_mode == FOCUS_NONE
	var bad_focus_buttons: Array[String] = []
	_check_button_focus_recursive(_editor, bad_focus_buttons)
	_expect(
		bad_focus_buttons.is_empty(),
		"M-07: all UI buttons use FOCUS_NONE (violators: %s)"
		% ", ".join(PackedStringArray(bad_focus_buttons)),
	)

	# 8. M-02: Verify layout fits cleanly within 1280x720 without horizontal overflow
	_editor.apply_layout_for_size(Vector2(1280.0, 720.0))
	var min_size_1280: Vector2 = _editor.get_combined_minimum_size()
	_expect(
		min_size_1280.x <= 1280.0,
		"M-02: EditorMain minimum width %.1f fits inside 1280px" % min_size_1280.x,
	)
	_editor.apply_layout_for_size(Vector2(1600.0, 900.0))

	# 9. M-08: Verify invalid JSON in command mocks does NOT wipe existing mocks
	var left: LeftBrowserPanel = _editor.get_left_panel()
	var lens_cmd: CommandDef = proj.get_command("select_lens")
	var orig_mock_count: int = lens_cmd.mock_outputs.size() if lens_cmd != null else 0
	var bad_save_ok: bool = left.save_command_fields("select_lens", "desc", "{broken json")
	_expect(not bad_save_ok, "M-08: saving invalid mock JSON returns false")
	_expect(not left.get_cmd_error_text().is_empty(), "M-08: displays JSON error message")
	_expect(
		lens_cmd != null and lens_cmd.mock_outputs.size() == orig_mock_count
		and orig_mock_count == 4,
		"M-08: existing 4 mocks preserved after invalid JSON",
	)

	# 10. C-02: Renaming active episode ID keeps graph rendered and syncs EditorMain
	var renamed_ok: bool = left.save_episode_fields("ep_lighthouse", "Маяк (переименован)")
	_expect(renamed_ok, "C-02: LeftBrowserPanel renamed active episode to ep_lighthouse")
	_expect(
		_editor.get_active_episode_id() == "ep_lighthouse",
		"C-02: EditorMain synced _active_episode_id == ep_lighthouse",
	)
	_expect(
		_editor.get_graph_node_count() == ep.nodes.size(),
		"C-02: graph canvas kept all %d nodes after episode rename (got %d)"
		% [ep.nodes.size(), _editor.get_graph_node_count()],
	)

	# 11. M-09: Adding episodes after deleting a middle episode never duplicates IDs
	var ep_a: String = left.add_new_episode_from_fields("episode_02", "Ep 2")
	var ep_b: String = left.add_new_episode_from_fields("episode_03", "Ep 3")
	_expect(
		ep_a == "episode_02" and ep_b == "episode_03",
		"M-09: created episode_02 and episode_03",
	)
	proj.episodes.remove_at(1) # Delete middle episode_02
	var ep_c: String = left.add_new_episode_from_fields("", "")
	var ep_d: String = left.add_new_episode_from_fields("", "")
	var seen_ep_ids: Dictionary[String, bool] = { }
	var all_unique_eps: bool = true
	for item_ep: EpisodeDef in proj.episodes:
		if seen_ep_ids.has(item_ep.id):
			all_unique_eps = false
		seen_ep_ids[item_ep.id] = true
	_expect(
		all_unique_eps and ep_c != "episode_03" and ep_d != "episode_03" and ep_c != ep_d,
		"M-09: adding episodes after middle delete yields unique IDs (%s, %s)" % [ep_c, ep_d],
	)

	# 12. v0.4.0: Version, MCP OFF by default, Undo/Redo stack active, voice UI glyphs & focus
	_expect(EditorMain.APP_VERSION == "0.4.0", "v0.4.0: EditorMain.APP_VERSION == 0.4.0")
	_expect(not _editor.is_mcp_running(), "v0.3.0: MCP server is OFF by default")
	_expect(_editor.can_undo(), "v0.3.0: history stack recorded editor mutations")
	_expect(_editor.undo_last_action(), "v0.3.0: undo_last_action succeeded in smoke test")
	_expect(_editor.can_redo(), "v0.3.0: can_redo enabled after undo")
	_expect(_editor.redo_last_action(), "v0.3.0: redo_last_action succeeded in smoke test")

	# Bind a mock clip path on a SPEECH node and re-check glyphs + FOCUS_NONE on inspector/sim
	var cur_ep: EpisodeDef = _editor.get_project().get_episode(_editor.get_active_episode_id())
	var sp_node: NodeDef = cur_ep.get_node_by_id("s1_open_01") if cur_ep != null else null
	if sp_node != null:
		sp_node.voice_clips["ru-RU"] = "user://sample_clip.wav"
		_editor.focus_node(cur_ep.id, sp_node.id)
		var _sim_ok: bool = sim.start_simulation(cur_ep.id)
		var voice_missing_glyphs: Array[String] = []
		_check_glyphs_recursive(_editor, font, voice_missing_glyphs)
		_expect(
			voice_missing_glyphs.is_empty(),
			"v0.3.0: voice UI labels/buttons use valid fallback_font glyphs (missing: %s)"
			% ", ".join(PackedStringArray(voice_missing_glyphs)),
		)
		var voice_bad_focus: Array[String] = []
		_check_button_focus_recursive(_editor, voice_bad_focus)
		_expect(
			voice_bad_focus.is_empty(),
			"v0.3.0: voice UI buttons use FOCUS_NONE (violators: %s)"
			% ", ".join(PackedStringArray(voice_bad_focus)),
		)


func _check_button_focus_recursive(node: Node, violators: Array[String]) -> void:
	if node is AcceptDialog:
		return
	if node is GraphEdit:
		return
	if node is BaseButton:
		var btn: BaseButton = node as BaseButton
		if btn.focus_mode != Control.FOCUS_NONE:
			violators.append("%s(%s)" % [btn.get_class(), btn.name])
	for child: Node in node.get_children():
		_check_button_focus_recursive(child, violators)


func _check_glyphs_recursive(node: Node, font: Font, missing: Array[String]) -> void:
	if node is Label:
		_scan_text((node as Label).text, font, missing)
	elif node is Button:
		_scan_text((node as Button).text, font, missing)
	elif node is LineEdit:
		var le: LineEdit = node as LineEdit
		_scan_text(le.text, font, missing)
		_scan_text(le.placeholder_text, font, missing)
	elif node is GraphNode:
		var gn: GraphNode = node as GraphNode
		_scan_text(gn.title, font, missing)
		var tb: HBoxContainer = gn.get_titlebar_hbox()
		if tb != null:
			var id_lbl: Label = tb.get_node_or_null("NodeIdLabel") as Label
			if id_lbl != null:
				_scan_text(id_lbl.text, font, missing)
	elif node is TabContainer:
		var tc: TabContainer = node as TabContainer
		for i: int in range(tc.get_tab_count()):
			_scan_text(tc.get_tab_title(i), font, missing)
	elif node is ItemList:
		var il: ItemList = node as ItemList
		for i: int in range(il.item_count):
			_scan_text(il.get_item_text(i), font, missing)

	for child: Node in node.get_children():
		_check_glyphs_recursive(child, font, missing)


func _scan_text(text: String, font: Font, missing: Array[String]) -> void:
	for i: int in range(text.length()):
		var ch: String = text[i]
		var code: int = ch.unicode_at(0)
		if code <= 32:
			continue
		if not font.has_char(code):
			var desc: String = "'%s'(U+%04X)" % [ch, code]
			if not missing.has(desc):
				missing.append(desc)


func _run_touchpad_navigation_checks() -> void:
	var graph: EvaGraphEdit = _editor.get_graph_edit()
	# Use the large demo episode (long chain, thousands of px wide), not the small test episodes.
	var _switched: bool = _editor.switch_active_episode(_editor.get_project().episodes[0].id)
	var ep: EpisodeDef = _editor.get_project().get_episode(_editor.get_active_episode_id())
	if graph == null or ep == null:
		_expect(false, "Touchpad: graph and active episode available")
		return
	_expect(
		graph.panning_scheme == GraphEdit.SCROLL_PANS,
		"Touchpad: GraphEdit uses SCROLL_PANS (two-finger swipe pans, Ctrl zooms)",
	)
	var hand_btn: Button = graph.get_hand_button()
	var fit_btn: Button = graph.get_fit_button()
	_expect(
		hand_btn != null and hand_btn.is_visible_in_tree()
		and hand_btn.toggle_mode and hand_btn.focus_mode == Control.FOCUS_NONE,
		"Touchpad: visible 'Hand' toggle in the canvas menu",
	)
	_expect(
		fit_btn != null and fit_btn.is_visible_in_tree()
		and fit_btn.focus_mode == Control.FOCUS_NONE,
		"Touchpad: visible 'Fit all' button in the canvas menu",
	)
	_expect(graph.show_zoom_buttons and graph.show_menu, "Touchpad: zoom -/100%/+ buttons visible")

	# Fit all: every node lies inside the visible canvas afterwards.
	graph.zoom = graph.zoom_max
	fit_btn.pressed.emit()
	var content: Rect2 = graph.get_content_rect()
	var on_screen: Rect2 = Rect2(
		content.position * graph.zoom - graph.scroll_offset,
		content.size * graph.zoom,
	)
	_expect(
		ep.nodes.size() > 40 and content.size.x > graph.size.x * 4.0
		and Rect2(Vector2.ZERO, graph.size).encloses(on_screen),
		"Touchpad: 'Fit all' shows every node (content %s, canvas %s)" % [on_screen, graph.size],
	)

	var local_pt: Vector2 = _find_empty_canvas_point(graph)
	_expect(local_pt.x >= 0.0, "Touchpad: found an empty canvas point for input tests")
	if local_pt.x < 0.0:
		return
	var global_pt: Vector2 = graph.get_global_transform() * local_pt
	_push_motion(global_pt, Vector2.ZERO, 0)

	var sel_id: String = ep.nodes[0].id
	_editor.focus_node(ep.id, sel_id)
	graph.zoom_to_fit()
	var sel_node: EvaGraphNode = _editor.get_graph_node(sel_id)
	var node_count: int = _editor.get_graph_node_count()
	var conn_count: int = graph.get_connection_list().size()
	var model_pos: Vector2 = ep.nodes[0].position
	var tol: float = 0.01

	# Mouse wheel / X11 touchpad scroll: vertical, horizontal (buttons 6/7 + factor), Shift swap.
	var z0: float = graph.zoom
	var s0: Vector2 = graph.scroll_offset
	_push_wheel(global_pt, MOUSE_BUTTON_WHEEL_DOWN, 1.0, false, false)
	_expect(
		graph.scroll_offset.distance_to(s0 + Vector2(0.0, 32.0)) < tol and graph.zoom == z0,
		"Touchpad: wheel down pans down 32 px without zoom (got %s)" % (graph.scroll_offset - s0),
	)
	s0 = graph.scroll_offset
	_push_wheel(global_pt, MOUSE_BUTTON_WHEEL_RIGHT, 0.5, false, false)
	_expect(
		graph.scroll_offset.distance_to(s0 + Vector2(16.0, 0.0)) < tol,
		"Touchpad: horizontal wheel (factor 0.5) pans right 16 px (got %s)"
		% (graph.scroll_offset - s0),
	)
	s0 = graph.scroll_offset
	_push_wheel(global_pt, MOUSE_BUTTON_WHEEL_LEFT, 1.0, false, false)
	_expect(
		graph.scroll_offset.distance_to(s0 - Vector2(32.0, 0.0)) < tol,
		"Touchpad: wheel left pans left 32 px",
	)
	s0 = graph.scroll_offset
	_push_wheel(global_pt, MOUSE_BUTTON_WHEEL_UP, 1.0, false, true)
	_expect(
		graph.scroll_offset.distance_to(s0 - Vector2(32.0, 0.0)) < tol and graph.zoom == z0,
		"Touchpad: Shift + wheel pans horizontally",
	)
	_push_wheel(global_pt, MOUSE_BUTTON_WHEEL_UP, 1.0, true, false)
	var z_in: float = graph.zoom
	_expect(z_in > z0, "Touchpad: Ctrl + wheel up zooms in (%.3f -> %.3f)" % [z0, z_in])
	_push_wheel(global_pt, MOUSE_BUTTON_WHEEL_DOWN, 1.0, true, false)
	_expect(graph.zoom < z_in, "Touchpad: Ctrl + wheel down zooms out")

	# Wayland touchpad: smooth two-finger scroll arrives as InputEventPanGesture.
	# §15.12 UX-4: 1 gesture px × touchpad speed (Auto = 1.0), not ViewPanner's × 32.
	z0 = graph.zoom
	s0 = graph.scroll_offset
	var pan: InputEventPanGesture = InputEventPanGesture.new()
	pan.position = global_pt
	pan.delta = Vector2(1.5, -0.5)
	_editor.get_viewport().push_input(pan, true)
	_expect(
		graph.scroll_offset.distance_to(s0 + pan.delta * graph.touchpad_speed) < tol
		and graph.zoom == z0,
		"Touchpad: pan gesture pans both axes (got %s)" % (graph.scroll_offset - s0),
	)
	var pan_zoom: InputEventPanGesture = InputEventPanGesture.new()
	pan_zoom.position = global_pt
	pan_zoom.delta = Vector2(0.0, -2.0)
	pan_zoom.ctrl_pressed = true
	_editor.get_viewport().push_input(pan_zoom, true)
	_expect(graph.zoom > z0, "Touchpad: Ctrl + pan gesture zooms")

	# Pinch: zoom around the cursor (graph point under the cursor stays put).
	z0 = graph.zoom
	var anchor_before: Vector2 = (graph.scroll_offset + local_pt) / graph.zoom
	var pinch: InputEventMagnifyGesture = InputEventMagnifyGesture.new()
	pinch.position = global_pt
	pinch.factor = 1.2
	_editor.get_viewport().push_input(pinch, true)
	var anchor_after: Vector2 = (graph.scroll_offset + local_pt) / graph.zoom
	_expect(
		absf(graph.zoom - z0 * 1.2) < 0.001 and anchor_after.distance_to(anchor_before) < 0.5,
		"Touchpad: pinch zooms x1.2 around the cursor (zoom %.3f -> %.3f)" % [z0, graph.zoom],
	)

	# Restore a known view so that every drag stays inside the scroll limits.
	graph.zoom_to_fit()
	local_pt = _find_empty_canvas_point(graph)
	global_pt = graph.get_global_transform() * local_pt
	_editor.focus_node(ep.id, sel_id)
	graph.zoom_to_fit()

	# Space + left drag on empty canvas pans and keeps selection and graph intact.
	var drag: Vector2 = Vector2(-40.0, 25.0)
	s0 = graph.scroll_offset
	_push_key(KEY_SPACE, true)
	_expect(graph.is_space_held(), "Touchpad: Space is tracked as pan modifier")
	_push_left_drag(global_pt, drag)
	_push_key(KEY_SPACE, false)
	_expect(
		graph.scroll_offset.distance_to(s0 - drag) < tol,
		"Touchpad: Space + left drag pans the canvas (got %s)" % (graph.scroll_offset - s0),
	)
	_expect(
		sel_node != null and sel_node.selected and not graph.is_hand_dragging(),
		"Touchpad: Space + drag on empty canvas keeps the node selection",
	)
	_expect(
		_editor.get_graph_node_count() == node_count
		and graph.get_connection_list().size() == conn_count and ep.nodes[0].position == model_pos,
		"Touchpad: Space + drag leaves nodes, connections and positions untouched",
	)

	# Hand toggle: left drag on empty canvas pans without Space.
	hand_btn.button_pressed = true
	_expect(graph.is_hand_mode(), "Touchpad: 'Hand' toggle enables hand mode")
	s0 = graph.scroll_offset
	_push_left_drag(global_pt, -drag)
	_expect(
		graph.scroll_offset.distance_to(s0 + drag) < tol and sel_node.selected,
		"Touchpad: hand mode left drag pans the canvas and keeps selection",
	)
	var node_center: Vector2 = (
		sel_node.position_offset * graph.zoom - graph.scroll_offset
		+ sel_node.size * graph.zoom * 0.5
	)
	_expect(
		not graph.is_empty_canvas_point(node_center),
		"Touchpad: hand mode leaves nodes draggable (node center is not empty canvas)",
	)
	hand_btn.button_pressed = false
	_expect(not graph.is_hand_mode(), "Touchpad: 'Hand' toggle disables hand mode")

	# Default mouse behaviour: left drag on empty canvas is box selection, not panning.
	s0 = graph.scroll_offset
	_push_left_drag(global_pt, drag)
	_expect(
		graph.scroll_offset.distance_to(s0) < tol and not sel_node.selected,
		"Touchpad: without Space/Hand left drag on empty canvas still box-selects (no pan)",
	)

	# Deselected node: 'Delete node' / 'Disconnect' have no effect.
	_expect(
		_editor.get_selected_node_id().is_empty(),
		"Selection: deselecting on the canvas clears the editor's selected node",
	)
	var conns_before_noop: int = ep.connections.size()
	_expect(
		_editor.disconnect_selected_node() == 0
		and not _editor.delete_selected_node() and ep.connections.size() == conns_before_noop
		and _editor.get_graph_node_count() == node_count,
		"Selection: 'Disconnect' and 'Delete node' do nothing without a selected node",
	)

	# Real input on a node at 100% zoom; node positions refresh deferred, so the input
	# checks run in the following frames.
	graph.zoom = 1.0
	_editor.focus_node(ep.id, sel_id)
	_nav_sel_id = sel_id


func _run_node_input_checks_space() -> void:
	var graph: EvaGraphEdit = _editor.get_graph_edit()
	var ep: EpisodeDef = _editor.get_project().get_episode(_editor.get_active_episode_id())
	var sel_node: EvaGraphNode = _editor.get_graph_node(_nav_sel_id)
	if graph == null or ep == null or sel_node == null:
		_expect(false, "Node input: graph, episode and node available")
		return
	var tol: float = 0.01
	var model_pos: Vector2 = ep.get_node_by_id(_nav_sel_id).position
	var empty_local: Vector2 = _find_empty_canvas_point(graph)
	var empty_global: Vector2 = graph.get_global_transform() * empty_local
	_push_left_drag(empty_global, Vector2.ZERO) # plain click on empty canvas
	_expect(
		not sel_node.selected and _editor.get_selected_node_id().is_empty() and graph.has_focus(),
		"Node input: click on empty canvas deselects and focuses the canvas",
	)

	# Space held (canvas focused): drag on a node pans; the node is neither selected nor moved.
	var title_global: Vector2 = _node_title_point(graph, sel_node)
	var node_off: Vector2 = sel_node.position_offset
	var node_drag: Vector2 = Vector2(60.0, 40.0)
	var s0: Vector2 = graph.scroll_offset
	_push_key(KEY_SPACE, true)
	_push_left_drag(title_global, node_drag)
	_push_key(KEY_SPACE, false)
	_expect(
		graph.scroll_offset.distance_to(s0 - node_drag) < tol,
		"Node input: Space + drag on a node pans the canvas (got %s)" % (graph.scroll_offset - s0),
	)
	_expect(
		not sel_node.selected and _editor.get_selected_node_id().is_empty()
		and sel_node.position_offset == node_off
		and ep.get_node_by_id(_nav_sel_id).position == model_pos,
		"Node input: Space + drag on a node neither selects nor moves it",
	)

	# Same without keyboard focus on the canvas (must not depend on focus).
	graph.release_focus()
	s0 = graph.scroll_offset
	_push_key(KEY_SPACE, true)
	_push_left_drag(title_global + node_drag, -node_drag) # node moved on screen by +drag
	_push_key(KEY_SPACE, false)
	_expect(
		not graph.has_focus() and graph.scroll_offset.distance_to(s0 + node_drag) < tol,
		"Node input: Space + drag on a node pans without canvas focus (got %s)"
		% (graph.scroll_offset - s0),
	)
	_expect(
		not sel_node.selected and sel_node.position_offset == node_off
		and ep.get_node_by_id(_nav_sel_id).position == model_pos,
		"Node input: unfocused Space + drag on a node neither selects nor moves it",
	)


func _run_node_input_checks_hand() -> void:
	var graph: EvaGraphEdit = _editor.get_graph_edit()
	var ep: EpisodeDef = _editor.get_project().get_episode(_editor.get_active_episode_id())
	var sel_node: EvaGraphNode = _editor.get_graph_node(_nav_sel_id)
	if graph == null or ep == null or sel_node == null:
		_expect(false, "Node input (hand): graph, episode and node available")
		return
	var sel_id: String = _nav_sel_id
	var tol: float = 0.01
	var hand_btn: Button = graph.get_hand_button()
	var node_off: Vector2 = sel_node.position_offset
	var node_drag: Vector2 = Vector2(60.0, 40.0)
	var s0: Vector2 = Vector2.ZERO

	# Hand mode: a node is still selected by a click and moved by a drag; canvas stays put.
	hand_btn.button_pressed = true
	var title_global: Vector2 = _node_title_point(graph, sel_node)
	_push_left_drag(title_global, Vector2.ZERO)
	_expect(
		sel_node.selected and _editor.get_selected_node_id() == sel_id,
		"Node input: hand mode click on a node selects it",
	)
	s0 = graph.scroll_offset
	_push_left_drag(title_global, node_drag)
	_expect(
		sel_node.position_offset.distance_to(node_off) > 20.0
		and graph.scroll_offset.distance_to(s0) < tol
		and ep.get_node_by_id(sel_id).position == sel_node.position_offset,
		"Node input: hand mode drag on a node moves the node, not the canvas (%s -> %s)"
		% [node_off, sel_node.position_offset],
	)
	hand_btn.button_pressed = false

	# Disconnect without the right mouse button: toolbar action on the selected node.
	var linked_id: String = ""
	for conn: ConnectionDef in ep.connections:
		linked_id = conn.from_node
		break
	_editor.focus_node(ep.id, linked_id)
	var before_conns: int = ep.connections.size()
	var removed: int = _editor.disconnect_selected_node()
	_expect(
		removed > 0 and ep.connections.size() == before_conns - removed
		and graph.get_connection_list().size() == ep.connections.size(),
		"Touchpad: 'Disconnect' removes the selected node's connections (%d)" % removed,
	)
	var _undo_ok: bool = _editor.undo_last_action()
	var undo_ep: EpisodeDef = _editor.get_project().get_episode(ep.id)
	_expect(
		undo_ep != null and undo_ep.connections.size() == before_conns,
		"Touchpad: undo restores connections removed by 'Disconnect'",
	)


func _find_empty_canvas_point(graph: EvaGraphEdit) -> Vector2:
	var menu_rect: Rect2 = Rect2(
		graph.get_menu_hbox().get_global_rect().position - graph.global_position,
		graph.get_menu_hbox().get_global_rect().size,
	).grow(24.0)
	var minimap_rect: Rect2 = Rect2(
		graph.size - graph.minimap_size - Vector2(40.0, 40.0),
		graph.minimap_size + Vector2(40.0, 40.0),
	)
	var step: float = 24.0
	var y: float = 60.0
	while y < graph.size.y - 40.0:
		var x: float = 40.0
		while x < graph.size.x - 40.0:
			var p: Vector2 = Vector2(x, y)
			if (
				not menu_rect.has_point(p) and not minimap_rect.has_point(p)
				and graph.is_empty_canvas_point(p)
				and graph.is_empty_canvas_point(p + Vector2(60.0, 40.0))
			):
				return p
			x += step
		y += step
	return Vector2(-1.0, -1.0)


func _push_motion(global_pos: Vector2, relative: Vector2, mask: int) -> void:
	var mm: InputEventMouseMotion = InputEventMouseMotion.new()
	mm.position = global_pos
	mm.global_position = global_pos
	mm.relative = relative
	mm.button_mask = mask
	_editor.get_viewport().push_input(mm, true)


func _push_wheel(
	global_pos: Vector2,
	button: MouseButton,
	factor: float,
	ctrl: bool,
	shift: bool,
) -> void:
	for pressed: bool in [true, false]:
		var mb: InputEventMouseButton = InputEventMouseButton.new()
		mb.position = global_pos
		mb.global_position = global_pos
		mb.button_index = button
		mb.factor = factor
		mb.ctrl_pressed = ctrl
		mb.shift_pressed = shift
		mb.pressed = pressed
		_editor.get_viewport().push_input(mb, true)


func _push_key(keycode: Key, pressed: bool) -> void:
	var key: InputEventKey = InputEventKey.new()
	key.keycode = keycode
	key.physical_keycode = keycode
	key.pressed = pressed
	_editor.get_viewport().push_input(key, true)


func _node_title_point(graph: EvaGraphEdit, node: GraphNode) -> Vector2:
	var local: Vector2 = (
		node.position_offset * graph.zoom - graph.scroll_offset
		+ Vector2(node.size.x * 0.5, 10.0) * graph.zoom
	)
	return graph.get_global_transform() * local


func _push_left_drag(start: Vector2, delta: Vector2) -> void:
	_push_motion(start, Vector2.ZERO, 0)
	var press: InputEventMouseButton = InputEventMouseButton.new()
	press.position = start
	press.global_position = start
	press.button_index = MOUSE_BUTTON_LEFT
	press.button_mask = MOUSE_BUTTON_MASK_LEFT
	press.pressed = true
	_editor.get_viewport().push_input(press, true)
	var half: Vector2 = delta * 0.5
	_push_motion(start + half, half, MOUSE_BUTTON_MASK_LEFT)
	_push_motion(start + delta, half, MOUSE_BUTTON_MASK_LEFT)
	var release: InputEventMouseButton = InputEventMouseButton.new()
	release.position = start + delta
	release.global_position = start + delta
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	_editor.get_viewport().push_input(release, true)
