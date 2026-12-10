extends SceneTree
## Headless acceptance tests for Eva Creator 0.4.x UI Pass 3 (spec.md §14).

const SCENE_PATH: String = "res://scenes/editor_main.tscn"

var _passed: int = 0
var _failures: Array[String] = []
var _tmp_root: String = ""


func _initialize() -> void:
	_tmp_root = ProjectSettings.globalize_path(
		"user://eva_ui_pass3_test_%d" % Time.get_ticks_usec()
	)
	var _mk: Error = DirAccess.make_dir_recursive_absolute(_tmp_root)
	_run()


func _run() -> void:
	await process_frame
	var packed: PackedScene = ResourceLoader.load(SCENE_PATH) as PackedScene
	_expect(packed != null, "scene: editor_main.tscn loads")
	if packed != null:
		await _test_step2_ports_wires_hotzone(packed)

	_remove_dir_recursive(_tmp_root)
	if _failures.is_empty():
		print("UI PASS 3 SUITE PASSED: %d checks OK, 0 failures." % _passed)
		quit(0)
	else:
		printerr("UI PASS 3 SUITE FAILED: %d passed, %d failed:" % [_passed, _failures.size()])
		for msg: String in _failures:
			printerr("  - %s" % msg)
		quit(1)


func _expect(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(label)


func _spawn_editor(packed: PackedScene, cfg_name: String) -> EditorMain:
	var ed: EditorMain = packed.instantiate() as EditorMain
	ed.settings_path = _tmp_root.path_join(cfg_name)
	root.add_child(ed)
	await process_frame
	await process_frame
	return ed


func _test_step2_ports_wires_hotzone(packed: PackedScene) -> void:
	var ed: EditorMain = await _spawn_editor(packed, "step2.cfg")
	var ge: EvaGraphEdit = ed.get_graph_edit()
	var theme: Theme = ed.theme
	_expect(ge != null and theme != null, "step2: graph edit and theme exist")

	# 1. Theme constants & port icon dimensions
	var port_tex: Texture2D = theme.get_icon("port", "GraphNode")
	_expect(
		port_tex != null and port_tex.get_width() == 8 and port_tex.get_height() == 8,
		"step2: GraphNode.port icon is 8x8",
	)
	_expect(
		theme.get_constant("port_h_offset", "GraphNode") == 0,
		"step2: GraphNode.port_h_offset == 0",
	)
	_expect(
		theme.get_constant("port_hotzone_inner_extent", "GraphEdit") == 12,
		"step2: port_hotzone_inner_extent == 12",
	)
	_expect(
		theme.get_constant("port_hotzone_outer_extent", "GraphEdit") == 16,
		"step2: port_hotzone_outer_extent == 16",
	)
	_expect(
		is_equal_approx(ge.connection_lines_thickness, 2.0),
		"step2: connection_lines_thickness == 2.0",
	)
	_expect(ge.connection_lines_antialiased, "step2: connection_lines_antialiased == true")
	_expect(
		theme.get_color("connection_rim_color", "GraphEdit") == EvaEditorTheme.BG_DEEP,
		"step2: connection_rim_color == BG_DEEP",
	)
	_expect(
		theme.get_constant("connection_hover_thickness", "GraphEdit") == 0,
		"step2: connection_hover_thickness == 0",
	)

	# 2. Controlled graph invariant: is_port_connected <=> get_connection_list()
	_assert_port_states_match_connections(ge, "demo project initial")

	# Build an isolated test episode with Start, 2 Speech nodes, Choice (3 options), and End
	var proj: StoryProject = StoryProject.new()
	proj.project_name = "Ports Test"
	var ep: EpisodeDef = EpisodeDef.new()
	ep.id = "ep_ports"
	ep.title = "Ports"
	var n_start: NodeDef = NodeDef.new()
	n_start.id = "start"
	n_start.node_type = NodeDef.TYPE_START
	n_start.position = Vector2(80.0, 120.0)
	var n_s1: NodeDef = NodeDef.new()
	n_s1.id = "s1"
	n_s1.node_type = NodeDef.TYPE_SPEECH
	n_s1.position = Vector2(400.0, 80.0)
	n_s1.text_en = "First line"
	var n_s2: NodeDef = NodeDef.new()
	n_s2.id = "s2"
	n_s2.node_type = NodeDef.TYPE_SPEECH
	n_s2.position = Vector2(400.0, 260.0)
	n_s2.text_en = "Second line"
	var n_choice: NodeDef = NodeDef.new()
	n_choice.id = "c1"
	n_choice.node_type = NodeDef.TYPE_CHOICE
	n_choice.position = Vector2(740.0, 120.0)
	n_choice.choices = [
		{ "id": "opt_a", "text_en": "Option A" },
		{ "id": "opt_b", "text_en": "Option B" },
		{ "id": "opt_c", "text_en": "Option C" },
	]
	var n_end: NodeDef = NodeDef.new()
	n_end.id = "end1"
	n_end.node_type = NodeDef.TYPE_END
	n_end.position = Vector2(1080.0, 120.0)
	ep.nodes = [n_start, n_s1, n_s2, n_choice, n_end]
	var _c0: bool = ep.add_connection("start", 0, "s1", 0)
	var _c1: bool = ep.add_connection("s1", 0, "c1", 0)
	var _c2: bool = ep.add_connection("s2", 0, "c1", 0)
	var _c3: bool = ep.add_connection("c1", 0, "end1", 0)
	proj.episodes = [ep]
	ed.load_project(proj, "")
	await process_frame
	await process_frame

	_assert_port_states_match_connections(ge, "custom ports fixture")
	var gn_start: EvaGraphNode = _find_graph_node(ge, "start")
	var gn_s1: EvaGraphNode = _find_graph_node(ge, "s1")
	var gn_s2: EvaGraphNode = _find_graph_node(ge, "s2")
	var gn_choice: EvaGraphNode = _find_graph_node(ge, "c1")
	var gn_end: EvaGraphNode = _find_graph_node(ge, "end1")
	_expect(
		gn_start != null and gn_s1 != null and gn_s2 != null
		and gn_choice != null and gn_end != null,
		"step2: all 5 fixture graph nodes created",
	)
	if gn_start != null and gn_s1 != null and gn_s2 != null and gn_choice != null and gn_end != null:
		_expect(gn_start.is_port_connected(false, 0), "step2: start output 0 connected")
		_expect(gn_choice.is_port_connected(false, 0), "step2: choice output 0 connected")
		_expect(not gn_choice.is_port_connected(false, 1), "step2: choice output 1 unconnected")
		_expect(not gn_choice.is_port_connected(false, 2), "step2: choice output 2 unconnected")
		_expect(gn_choice.is_port_connected(true, 0), "step2: choice input 0 connected (2 links)")

		# Multiple-input check: disconnecting s1 -> c1 must keep c1 input 0 connected (s2 -> c1 remains)
		ge.disconnection_request.emit(gn_s1.name, 0, gn_choice.name, 0)
		await process_frame
		_expect(
			not gn_s1.is_port_connected(false, 0),
			"step2: s1 output 0 cleared after disconnect",
		)
		_expect(gn_s2.is_port_connected(false, 0), "step2: s2 output 0 still connected")
		_expect(
			gn_choice.is_port_connected(true, 0),
			"step2: multi-input stays connected while one incoming link remains",
		)
		_assert_port_states_match_connections(ge, "after first multi-input disconnect")

		# Disconnecting the second link s2 -> c1 must clear c1 input 0
		ge.disconnection_request.emit(gn_s2.name, 0, gn_choice.name, 0)
		await process_frame
		_expect(not gn_s2.is_port_connected(false, 0), "step2: s2 output 0 cleared")
		_expect(
			not gn_choice.is_port_connected(true, 0),
			"step2: multi-input cleared after last incoming link removed",
		)
		_assert_port_states_match_connections(ge, "after last multi-input disconnect")

		# Reconnecting via connection_request updates port states immediately
		ge.connection_request.emit(gn_s1.name, 0, gn_choice.name, 0)
		await process_frame
		_expect(gn_s1.is_port_connected(false, 0), "step2: s1 output 0 connected after reconnect")
		_expect(
			gn_choice.is_port_connected(true, 0),
			"step2: choice input 0 connected after reconnect",
		)
		_assert_port_states_match_connections(ge, "after reconnect")

		# 3. Wire endpoints dock within 1 px of port centres at zoom 0.5 / 1.0 / 2.0
		for z: float in [0.5, 1.0, 2.0]:
			ge.zoom = z
			ge.scroll_offset = Vector2(40.0, 25.0)
			await process_frame
			var p_out: Vector2 = gn_start.position + gn_start.get_output_port_position(0) * z
			var p_in: Vector2 = gn_s1.position + gn_s1.get_input_port_position(0) * z
			var pts: PackedVector2Array = ge.get_connection_line(p_out, p_in)
			_expect(
				pts.size() >= 2 and pts[0].distance_to(p_out) <= 1.0
				and pts[pts.size() - 1].distance_to(p_in) <= 1.0,
				"step2: wire endpoints within 1 px of port centres at zoom %.1f" % z,
			)

		# 4. Hotzone B formula table check (40 / 50 / 80 / 100 / 150 / 200 %)
		var expected_widths: Dictionary[float, float] = {
			0.4: 21.6,
			0.5: 24.0,
			0.8: 28.0,
			1.0: 28.0,
			1.5: 42.0,
			2.0: 56.0,
		}
		for z_key: float in expected_widths.keys():
			var w: float = EvaGraphEdit.hotzone_screen_width(z_key)
			var want: float = expected_widths[z_key]
			_expect(
				absf(w - want) <= 0.05,
				"step2: Hotzone B screen width at %.0f%% == %.1f (got %.2f)"
				% [z_key * 100.0, want, w],
			)

		# 5. Synthetic InputEventMouseButton hit-area test at 40 / 50 / 80 / 100 / 150 / 200 %
		# Test on gn_s2 (free input 0 and free output 0) so right_disconnects does not re-route
		# the input press to an upstream node, then test right_disconnects separately below.
		var drag_events: Array[String] = []
		var _cd_sig: int = ge.connection_drag_started.connect(
			func(fn: StringName, fp: int, is_out: bool) -> void:
				drag_events.append("%s:%d:%s" % [String(fn), fp, str(is_out)]),
		)
		var ge_rect: Rect2 = ge.get_global_rect()
		for z: float in [0.4, 0.5, 0.8, 1.0, 1.5, 2.0]:
			ge.zoom = z
			# Centre gn_s2 inside the visible GraphEdit area (away from edges and menu bar)
			ge.scroll_offset = (gn_s2.position_offset + gn_s2.size * 0.5) * z - ge.size * 0.5
			await process_frame
			await process_frame
			var out_local: Vector2 = gn_s2.position + gn_s2.get_output_port_position(0) * z
			var in_local: Vector2 = gn_s2.position + gn_s2.get_input_port_position(0) * z
			var outer_px: float = EvaGraphEdit.hotzone_outer_graph(z) * z
			var inner_px: float = EvaGraphEdit.hotzone_inner_graph(z) * z

			# Output port: 1 px inside outer edge -> starts drag
			drag_events.clear()
			await _click_and_release(ge_rect.position + out_local + Vector2(outer_px - 1.0, 0.0))
			_expect(
				drag_events.size() == 1 and drag_events[0] == "%s:0:true" % String(gn_s2.name),
				"step2: z=%.1f output +outer-1px starts drag (got %s)" % [z, str(drag_events)],
			)

			# Output port: 2 px outside outer edge -> does NOT start drag
			drag_events.clear()
			await _click_and_release(ge_rect.position + out_local + Vector2(outer_px + 2.0, 0.0))
			_expect(
				drag_events.is_empty(),
				"step2: z=%.1f output +outer+2px does not start drag" % z,
			)

			# Output port: 1 px inside inner edge -> starts drag
			drag_events.clear()
			await _click_and_release(ge_rect.position + out_local + Vector2(-inner_px + 1.0, 0.0))
			_expect(
				drag_events.size() == 1 and drag_events[0] == "%s:0:true" % String(gn_s2.name),
				"step2: z=%.1f output -inner+1px starts drag (got %s)" % [z, str(drag_events)],
			)

			# Output port: 2 px inside node body beyond inner edge -> does NOT start drag
			drag_events.clear()
			await _click_and_release(ge_rect.position + out_local + Vector2(-inner_px - 2.0, 0.0))
			_expect(
				drag_events.is_empty(),
				"step2: z=%.1f output -inner-2px selects node instead of dragging" % z,
			)

			# Input port: 1 px inside outer edge -> starts drag
			drag_events.clear()
			await _click_and_release(ge_rect.position + in_local + Vector2(-outer_px + 1.0, 0.0))
			_expect(
				drag_events.size() == 1 and drag_events[0] == "%s:0:false" % String(gn_s2.name),
				"step2: z=%.1f input -outer+1px starts drag (got %s)" % [z, str(drag_events)],
			)

			# Input port: 2 px outside outer edge -> does NOT start drag
			drag_events.clear()
			await _click_and_release(ge_rect.position + in_local + Vector2(-outer_px - 2.0, 0.0))
			_expect(
				drag_events.is_empty(),
				"step2: z=%.1f input -outer-2px does not start drag" % z,
			)

			# Input port: 1 px inside inner edge -> starts drag
			drag_events.clear()
			await _click_and_release(ge_rect.position + in_local + Vector2(inner_px - 1.0, 0.0))
			_expect(
				drag_events.size() == 1 and drag_events[0] == "%s:0:false" % String(gn_s2.name),
				"step2: z=%.1f input +inner-1px starts drag (got %s)" % [z, str(drag_events)],
			)

			# Input port: 2 px inside node body beyond inner edge -> does NOT start drag
			drag_events.clear()
			await _click_and_release(ge_rect.position + in_local + Vector2(inner_px + 2.0, 0.0))
			_expect(
				drag_events.is_empty(),
				"step2: z=%.1f input +inner+2px selects node instead of dragging" % z,
			)

		# 5b. Connected input port drag-off (right_disconnects = true) disconnects link and updates ports
		ge.zoom = 1.0
		ge.scroll_offset = (gn_s1.position_offset + gn_s1.size * 0.5) - ge.size * 0.5
		await process_frame
		await process_frame
		var s1_in_vp: Vector2 = ge_rect.position + gn_s1.position + gn_s1.get_input_port_position(0)
		drag_events.clear()
		await _drag_and_release(s1_in_vp, s1_in_vp + Vector2(-80.0, -40.0))
		_expect(
			drag_events.size() == 1 and drag_events[0] == "%s:0:true" % String(gn_start.name),
			"step2: right_disconnects pulls start->s1 off s1 input (got %s)" % str(drag_events),
		)
		_expect(
			not gn_start.is_port_connected(false, 0) and not gn_s1.is_port_connected(true, 0),
			"step2: drag-off disconnect clears both start output and s1 input immediately",
		)
		_assert_port_states_match_connections(ge, "after right_disconnects drag-off")

		# 5c. Disconnect tool removes all links of selected node and updates ports
		ge.connection_request.emit(gn_start.name, 0, gn_s1.name, 0)
		await process_frame
		_expect(gn_start.is_port_connected(false, 0), "step2: start->s1 restored before tool test")
		gn_s1.selected = true
		ed._on_graph_node_selected(gn_s1)
		var removed_links: int = ed.disconnect_selected_node()
		await process_frame
		_expect(
			removed_links >= 2,
			"step2: disconnect tool removed s1 links (got %d)" % removed_links,
		)
		_assert_port_states_match_connections(ge, "after disconnect_selected_node")
		# Refresh references after _rebuild_graph()
		gn_start = _find_graph_node(ge, "start")
		gn_s1 = _find_graph_node(ge, "s1")
		gn_s2 = _find_graph_node(ge, "s2")
		gn_choice = _find_graph_node(ge, "c1")
		gn_end = _find_graph_node(ge, "end1")

		# 6. Neighbouring row effective zones never overlap & nearest port centre wins
		for z: float in [0.4, 0.8, 1.0, 2.0]:
			ge.zoom = z
			ge.scroll_offset = (gn_choice.position_offset + gn_choice.size * 0.5) * z - ge.size * 0.5
			await process_frame
			var origin_g: Vector2 = gn_choice.position / z
			var p0: Vector2 = origin_g + gn_choice.get_output_port_position(0)
			var p1: Vector2 = origin_g + gn_choice.get_output_port_position(1)
			var p2: Vector2 = origin_g + gn_choice.get_output_port_position(2)
			var overlap_found: bool = false
			var y_min: float = p0.y - 20.0
			var y_max: float = p2.y + 20.0
			var steps: int = 120
			for s: int in range(steps + 1):
				var y_val: float = lerpf(y_min, y_max, float(s) / float(steps))
				var pt: Vector2 = Vector2(p0.x + 2.0, y_val)
				var hits: int = 0
				for idx: int in range(3):
					if ge._is_in_output_hotzone(gn_choice, idx, pt):
						hits += 1
				if hits > 1:
					overlap_found = true
					break
			_expect(
				not overlap_found,
				"step2: Choice neighbouring output effective zones never overlap at z=%.1f" % z,
			)
			# Nearest-centre check around midpoint between port 0 and port 1
			var mid01: float = (p0.y + p1.y) * 0.5
			var near0: Vector2 = Vector2(p0.x + 2.0, mid01 - 1.0)
			var near1: Vector2 = Vector2(p0.x + 2.0, mid01 + 1.0)
			var exact_mid: Vector2 = Vector2(p0.x + 2.0, mid01)
			_expect(
				ge._is_in_output_hotzone(gn_choice, 0, near0)
				and not ge._is_in_output_hotzone(gn_choice, 1, near0),
				"step2: nearest wins -> point above midpoint hits port 0 only at z=%.1f" % z,
			)
			_expect(
				ge._is_in_output_hotzone(gn_choice, 1, near1)
				and not ge._is_in_output_hotzone(gn_choice, 0, near1),
				"step2: nearest wins -> point below midpoint hits port 1 only at z=%.1f" % z,
			)
			var mid_hits: int = (
				int(ge._is_in_output_hotzone(gn_choice, 0, exact_mid))
				+ int(ge._is_in_output_hotzone(gn_choice, 1, exact_mid))
			)
			_expect(mid_hits <= 1, "step2: exact midpoint maps to at most 1 port at z=%.1f" % z)

		# 7. Hover / drag hot-port state & self-loop validity guard
		_expect(
			not ge._is_node_hover_valid(gn_s1.name, 0, gn_s1.name, 0),
			"step2: _is_node_hover_valid rejects self-loop",
		)
		_expect(
			ge._is_node_hover_valid(gn_s1.name, 0, gn_choice.name, 0),
			"step2: _is_node_hover_valid accepts distinct nodes",
		)
		ge.zoom = 1.0
		ge.scroll_offset = (gn_s1.position_offset + gn_s1.size * 0.5) - ge.size * 0.5
		await process_frame
		var s1_out_vp: Vector2 = ge_rect.position + gn_s1.position + gn_s1.get_output_port_position(
			0
		)
		var hover_mm: InputEventMouseMotion = InputEventMouseMotion.new()
		hover_mm.position = s1_out_vp
		hover_mm.global_position = s1_out_vp
		ed.get_viewport().push_input(hover_mm, true)
		await process_frame
		_expect(gn_s1.is_port_hot(false, 0), "step2: hovered port marked hot")
		var press_ev: InputEventMouseButton = InputEventMouseButton.new()
		press_ev.button_index = MOUSE_BUTTON_LEFT
		press_ev.button_mask = MOUSE_BUTTON_MASK_LEFT
		press_ev.pressed = true
		press_ev.position = s1_out_vp
		press_ev.global_position = s1_out_vp
		ed.get_viewport().push_input(press_ev, true)
		await process_frame
		_expect(gn_s1.is_port_hot(false, 0), "step2: drag source port marked hot during drag")
		var rel_ev: InputEventMouseButton = InputEventMouseButton.new()
		rel_ev.button_index = MOUSE_BUTTON_LEFT
		rel_ev.pressed = false
		rel_ev.position = s1_out_vp + Vector2(60.0, 0.0)
		rel_ev.global_position = s1_out_vp + Vector2(60.0, 0.0)
		ed.get_viewport().push_input(rel_ev, true)
		await process_frame
		_expect(not gn_s1.is_port_hot(false, 0), "step2: drag source port cleared after drag end")

	ed.queue_free()
	await process_frame


func _assert_port_states_match_connections(ge: EvaGraphEdit, ctx: String) -> void:
	var expected_from: Dictionary[String, bool] = { }
	var expected_to: Dictionary[String, bool] = { }
	for entry: Dictionary in ge.get_connection_list():
		var fn: String = EvaJsonUtil.get_str(entry, "from_node", "")
		var fp: int = EvaJsonUtil.get_int(entry, "from_port", -1)
		var tn: String = EvaJsonUtil.get_str(entry, "to_node", "")
		var tp: int = EvaJsonUtil.get_int(entry, "to_port", -1)
		expected_from["%s:%d" % [fn, fp]] = true
		expected_to["%s:%d" % [tn, tp]] = true
	var mismatches: Array[String] = []
	for child: Node in ge.get_children():
		if not (child is EvaGraphNode):
			continue
		var gn: EvaGraphNode = child as EvaGraphNode
		var gname: String = String(gn.name)
		for p: int in range(gn.get_input_port_count()):
			var want: bool = expected_to.has("%s:%d" % [gname, p])
			if gn.is_port_connected(true, p) != want:
				mismatches.append(
					"%s.in[%d]=%s(want %s)" % [gn.node_def_id, p, str(not want), str(want)]
				)
		for p: int in range(gn.get_output_port_count()):
			var want: bool = expected_from.has("%s:%d" % [gname, p])
			if gn.is_port_connected(false, p) != want:
				mismatches.append(
					"%s.out[%d]=%s(want %s)" % [gn.node_def_id, p, str(not want), str(want)]
				)
	_expect(
		mismatches.is_empty(),
		"step2: is_port_connected <=> get_connection_list (%s): %s" % [ctx, ", ".join(mismatches)],
	)


func _find_graph_node(ge: EvaGraphEdit, node_id: String) -> EvaGraphNode:
	for child: Node in ge.get_children():
		if child is EvaGraphNode and (child as EvaGraphNode).node_def_id == node_id:
			return child as EvaGraphNode
	return null


func _click_and_release(vp_pos: Vector2) -> void:
	var mm: InputEventMouseMotion = InputEventMouseMotion.new()
	mm.position = vp_pos
	mm.global_position = vp_pos
	root.push_input(mm, true)
	var press: InputEventMouseButton = InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.button_mask = MOUSE_BUTTON_MASK_LEFT
	press.pressed = true
	press.position = vp_pos
	press.global_position = vp_pos
	root.push_input(press, true)
	await process_frame
	var release: InputEventMouseButton = InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = vp_pos
	release.global_position = vp_pos
	root.push_input(release, true)
	await process_frame


func _drag_and_release(from_pos: Vector2, to_pos: Vector2) -> void:
	var mm0: InputEventMouseMotion = InputEventMouseMotion.new()
	mm0.position = from_pos
	mm0.global_position = from_pos
	root.push_input(mm0, true)
	var press: InputEventMouseButton = InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.button_mask = MOUSE_BUTTON_MASK_LEFT
	press.pressed = true
	press.position = from_pos
	press.global_position = from_pos
	root.push_input(press, true)
	await process_frame
	var mm1: InputEventMouseMotion = InputEventMouseMotion.new()
	mm1.position = to_pos
	mm1.global_position = to_pos
	mm1.relative = to_pos - from_pos
	mm1.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(mm1, true)
	await process_frame
	var release: InputEventMouseButton = InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = to_pos
	release.global_position = to_pos
	root.push_input(release, true)
	await process_frame


func _remove_dir_recursive(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	var d: DirAccess = DirAccess.open(path)
	if d == null:
		return
	var _lb: Error = d.list_dir_begin()
	var item: String = d.get_next()
	while not item.is_empty():
		if item != "." and item != "..":
			var full: String = path.path_join(item)
			if d.current_is_dir():
				_remove_dir_recursive(full)
			else:
				var _rm: Error = DirAccess.remove_absolute(full)
		item = d.get_next()
	d.list_dir_end()
	var _rmd: Error = DirAccess.remove_absolute(path)
