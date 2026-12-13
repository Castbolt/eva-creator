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
		await _test_step3_tokens_and_surfaces(packed)
		await _test_step4_components_and_keyboard(packed)
		await _test_step5_typography_contrast_counters(packed)
		await _test_step6_node_anatomy(packed)
		await _test_step7_settings_dialog(packed)
		await _test_step8_about_dialog(packed)
		await _test_about_dialog_fits_content(packed, "en")
		await _test_about_dialog_fits_content(packed, "ru")
		await _test_all_dialogs_fit_window(packed, "en")
		await _test_all_dialogs_fit_window(packed, "ru")
		await _test_step10_grid_and_scrollbars(packed)
		await _test_step11_incompatible_port_and_toggle_hover(packed)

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


func _test_step3_tokens_and_surfaces(packed: PackedScene) -> void:
	var ed: EditorMain = await _spawn_editor(packed, "step3.cfg")
	var theme: Theme = ed.theme
	_expect(theme != null, "step3: editor theme exists")

	# 1. §2.1 & §0.1 Pass 3 aliases (no new hex values)
	_expect(EvaEditorTheme.BG_CANVAS == EvaEditorTheme.BG_DEEP, "step3: BG_CANVAS == BG_DEEP")
	_expect(
		EvaEditorTheme.BG_CANVAS_TOOLBAR == EvaEditorTheme.SURFACE_RAISED,
		"step3: BG_CANVAS_TOOLBAR == SURFACE_RAISED (opaque)",
	)
	_expect(
		EvaEditorTheme.BG_STATUS == EvaEditorTheme.SURFACE_RAISED,
		"step3: BG_STATUS == SURFACE_RAISED",
	)
	_expect(EvaEditorTheme.BG_FOOTER == EvaEditorTheme.BG_BASE, "step3: BG_FOOTER == BG_BASE")
	_expect(
		EvaEditorTheme.PRIMARY_HOVER_BORDER == EvaEditorTheme.ACCENT_HOVER,
		"step3: PRIMARY_HOVER_BORDER == ACCENT_HOVER",
	)
	_expect(
		EvaEditorTheme.SCROLL_GRABBER == EvaEditorTheme.TEXT_FAINT,
		"step3: SCROLL_GRABBER == TEXT_FAINT",
	)
	_expect(
		EvaEditorTheme.SCROLL_GRABBER_HOVER == EvaEditorTheme.TEXT_MUTED,
		"step3: SCROLL_GRABBER_HOVER == TEXT_MUTED",
	)
	_expect(
		EvaEditorTheme.BORDER_ON_RAISED == EvaEditorTheme.TEXT_FAINT,
		"step3: BORDER_ON_RAISED == TEXT_FAINT",
	)
	_expect(EvaEditorTheme.STATUSBAR_H == 28, "step3: STATUSBAR_H == 28")
	_expect(EvaEditorTheme.CANVAS_BTN == 28, "step3: CANVAS_BTN == 28")
	_expect(EvaEditorTheme.TABSTRIP_H == 40, "step3: TABSTRIP_H == 40")

	# 2. §3 Surface roles and 1 px BG_DEEP seams
	var bg_rect: ColorRect = ed.find_child("Background", false, false) as ColorRect
	_expect(
		bg_rect != null and bg_rect.color == EvaEditorTheme.BG_DEEP,
		"step3: Background ColorRect == BG_DEEP",
	)

	var ge_panel: StyleBoxFlat = theme.get_stylebox("panel", "GraphEdit") as StyleBoxFlat
	var ge_focus: StyleBoxFlat = theme.get_stylebox("panel_focus", "GraphEdit") as StyleBoxFlat
	_expect(
		ge_panel != null and ge_panel.bg_color == EvaEditorTheme.BG_DEEP,
		"step3: GraphEdit.panel.bg_color == BG_DEEP",
	)
	_expect(
		ge_focus != null and ge_focus.bg_color == EvaEditorTheme.BG_DEEP,
		"step3: GraphEdit.panel_focus.bg_color == BG_DEEP",
	)

	var menu_panel: StyleBoxFlat = theme.get_stylebox("menu_panel", "GraphEdit") as StyleBoxFlat
	_expect(
		menu_panel != null and menu_panel.bg_color == EvaEditorTheme.SURFACE_RAISED
		and menu_panel.border_color == EvaEditorTheme.BORDER_SUBTLE,
		"step3: GraphEdit.menu_panel is opaque SURFACE_RAISED with BORDER_SUBTLE",
	)

	var top_sb: StyleBoxFlat = theme.get_stylebox("panel", EvaEditorTheme.VAR_TOP_BAR) as StyleBoxFlat
	_expect(
		top_sb != null and top_sb.bg_color == EvaEditorTheme.SURFACE_RAISED
		and top_sb.border_width_bottom == 1 and top_sb.border_color == EvaEditorTheme.BG_DEEP,
		"step3: TopBarPanel is SURFACE_RAISED with 1 px BG_DEEP bottom seam",
	)

	var status_bar: EvaStatusBar = ed.find_child("StatusBar", true, false) as EvaStatusBar
	var status_sb: StyleBoxFlat = (
		theme.get_stylebox("panel", EvaEditorTheme.VAR_STATUS_BAR) as StyleBoxFlat
	)
	_expect(
		status_bar != null and roundi(status_bar.custom_minimum_size.y) == 28
		and status_bar.size.y >= 28.0,
		"step3: StatusBarPanel height is 28",
	)
	_expect(
		status_sb != null and status_sb.bg_color == EvaEditorTheme.SURFACE_RAISED
		and status_sb.border_width_top == 1 and status_sb.border_color == EvaEditorTheme.BG_DEEP,
		"step3: StatusBarPanel is SURFACE_RAISED with 1 px BG_DEEP top seam",
	)

	var tabbar_sb: StyleBoxFlat = (
		theme.get_stylebox("tabbar_background", "TabContainer") as StyleBoxFlat
	)
	_expect(
		tabbar_sb != null and tabbar_sb.bg_color == EvaEditorTheme.SURFACE_RAISED
		and tabbar_sb.border_width_bottom == 1 and tabbar_sb.border_color == EvaEditorTheme.BG_DEEP,
		"step3: TabContainer.tabbar_background is SURFACE_RAISED with 1 px BG_DEEP seam",
	)

	var split_sb: StyleBoxFlat = (
		theme.get_stylebox("split_bar_background", "HSplitContainer") as StyleBoxFlat
	)
	_expect(
		split_sb != null and split_sb.bg_color == EvaEditorTheme.BG_DEEP
		and theme.get_constant("separation", "HSplitContainer") == 1
		and theme.get_constant("minimum_grab_thickness", "HSplitContainer") == 8,
		"step3: HSplitContainer split_bar_background is 1 px BG_DEEP with 8 px grab thickness",
	)

	var ep_form: PanelContainer = ed.find_child("EpisodeForm", true, false) as PanelContainer
	var ep_form_sb: StyleBoxFlat = (
		ep_form.get_theme_stylebox("panel") as StyleBoxFlat if ep_form != null else null
	)
	_expect(
		ep_form != null and ep_form_sb != null and ep_form_sb.bg_color == EvaEditorTheme.BG_BASE,
		"step3: Left panel EpisodeForm sits on L2 BG_BASE",
	)

	var popup_sb: StyleBoxFlat = theme.get_stylebox("panel", "PopupMenu") as StyleBoxFlat
	var tip_sb: StyleBoxFlat = theme.get_stylebox("panel", "TooltipPanel") as StyleBoxFlat
	_expect(
		popup_sb != null and popup_sb.bg_color == EvaEditorTheme.SURFACE_RAISED
		and popup_sb.border_color != EvaEditorTheme.BORDER_STRONG,
		"step3: PopupMenu.panel avoids BORDER_STRONG on SURFACE_RAISED",
	)
	_expect(
		tip_sb != null and tip_sb.bg_color == EvaEditorTheme.SURFACE_RAISED
		and tip_sb.border_color == EvaEditorTheme.BORDER_ON_RAISED,
		"step3: TooltipPanel.panel uses BORDER_ON_RAISED on SURFACE_RAISED",
	)

	# 3. Tree-walk check: BORDER_STRONG must never touch an immediately adjacent SURFACE_RAISED.
	# First validate the detector itself on synthetic controls (violation, intermediate surface,
	# and contextual BORDER_ON_RAISED).
	var probe_root: PanelContainer = PanelContainer.new()
	probe_root.theme = theme
	probe_root.add_theme_stylebox_override(
		"panel",
		EvaEditorTheme.make_flat_box(EvaEditorTheme.SURFACE_RAISED, Color.TRANSPARENT, 0, 0, 0, 0),
	)
	var bad_edit: LineEdit = LineEdit.new()
	bad_edit.name = "BadStrongOnRaised"
	probe_root.add_child(bad_edit)
	var good_mid: PanelContainer = PanelContainer.new()
	good_mid.name = "IntermediateSurface"
	good_mid.add_theme_stylebox_override(
		"panel",
		EvaEditorTheme.make_flat_box(EvaEditorTheme.SURFACE, Color.TRANSPARENT, 0, 0, 0, 0),
	)
	var ok_nested: LineEdit = LineEdit.new()
	ok_nested.name = "StrongInsideSurface"
	good_mid.add_child(ok_nested)
	probe_root.add_child(good_mid)
	var ok_contextual: LineEdit = LineEdit.new()
	ok_contextual.name = "ContextualOnRaised"
	ok_contextual.add_theme_stylebox_override(
		"normal",
		EvaEditorTheme.make_flat_box(
			EvaEditorTheme.BG_INPUT,
			EvaEditorTheme.BORDER_ON_RAISED,
			1,
			EvaEditorTheme.RADIUS,
			8,
			5,
		),
	)
	probe_root.add_child(ok_contextual)
	root.add_child(probe_root)
	await process_frame
	var probe_hits: Array[String] = _collect_border_strong_on_raised(probe_root)
	_expect(
		probe_hits.size() == 1 and probe_hits[0].contains("BadStrongOnRaised"),
		"step3: tree-walk catches direct BORDER_STRONG on raised, allows intermediate surface & BORDER_ON_RAISED (got %s)"
		% str(probe_hits),
	)
	probe_root.queue_free()
	await process_frame

	# Now walk the entire live EditorMain tree (including Settings and About dialogs)
	var live_violations: Array[String] = _collect_border_strong_on_raised(ed)
	_expect(
		live_violations.is_empty(),
		"step3: zero BORDER_STRONG controls directly on SURFACE_RAISED in live editor (%s)"
		% ", ".join(live_violations),
	)

	ed.queue_free()
	await process_frame


func _test_step4_components_and_keyboard(packed: PackedScene) -> void:
	var ed: EditorMain = await _spawn_editor(packed, "step4.cfg")
	var theme: Theme = ed.theme
	_expect(theme != null, "step4: editor theme exists")

	# 1. Unified focus_ring() on every listed control type & button variation (zero StyleBoxEmpty)
	var focus_types: Array[StringName] = [
		&"Button",
		&"OptionButton",
		&"MenuButton",
		&"CheckBox",
		&"CheckButton",
		&"LineEdit",
		&"TextEdit",
		&"SpinBox",
		&"ItemList",
		EvaEditorTheme.VAR_PRIMARY_BUTTON,
		EvaEditorTheme.VAR_GHOST_BUTTON,
		EvaEditorTheme.VAR_DESTRUCTIVE_BUTTON,
		EvaEditorTheme.VAR_TOOLBAR_SELECT,
		EvaEditorTheme.VAR_TOOL_BUTTON,
		EvaEditorTheme.VAR_CANVAS_TOOL_BUTTON,
		EvaEditorTheme.VAR_INLINE_TOOL_BUTTON,
		EvaEditorTheme.VAR_MENU_TOOL_BUTTON,
		EvaEditorTheme.VAR_MENU_TEXT_BUTTON,
		EvaEditorTheme.VAR_STATUS_ITEM,
		EvaEditorTheme.VAR_LINK_BUTTON,
	]
	for tname: StringName in focus_types:
		var sb: StyleBox = theme.get_stylebox("focus", tname)
		var flat: StyleBoxFlat = sb as StyleBoxFlat
		_expect(
			flat != null and not flat.draw_center and flat.border_width_left == 2
			and flat.border_width_right == 2 and flat.border_width_top == 2
			and flat.border_width_bottom == 2 and flat.border_color == EvaEditorTheme.ACCENT
			and is_equal_approx(flat.expand_margin_left, 4.0),
			"step4: %s focus is 2 px ACCENT ring with 2 px offset" % String(tname),
		)
	for tab_type: StringName in [&"TabBar", &"TabContainer", EvaEditorTheme.VAR_ICON_TABS]:
		var tsb: StyleBoxFlat = theme.get_stylebox("tab_focus", tab_type) as StyleBoxFlat
		_expect(
			tsb != null and not tsb.draw_center and tsb.border_width_left == 2
			and tsb.border_color == EvaEditorTheme.ACCENT
			and is_equal_approx(tsb.expand_margin_left, 0.0),
			"step4: %s tab_focus is inset 2 px ACCENT ring" % String(tab_type),
		)

	# 2. PrimaryButton inset hover (§0.1 C1, no ACCENT_FILL_HOVER) & button state ladders (§0.2)
	var p_norm: StyleBoxFlat = (
		theme.get_stylebox("normal", EvaEditorTheme.VAR_PRIMARY_BUTTON) as StyleBoxFlat
	)
	var p_hov: StyleBoxFlat = (
		theme.get_stylebox("hover", EvaEditorTheme.VAR_PRIMARY_BUTTON) as StyleBoxFlat
	)
	var p_hp: StyleBoxFlat = (
		theme.get_stylebox("hover_pressed", EvaEditorTheme.VAR_PRIMARY_BUTTON) as StyleBoxFlat
	)
	var p_prs: StyleBoxFlat = (
		theme.get_stylebox("pressed", EvaEditorTheme.VAR_PRIMARY_BUTTON) as StyleBoxFlat
	)
	_expect(
		p_norm != null and p_norm.bg_color == EvaEditorTheme.ACCENT_FILL
		and p_norm.border_width_left == 0,
		"step4: PrimaryButton normal is ACCENT_FILL without border",
	)
	_expect(
		p_hov != null and p_hov.bg_color == EvaEditorTheme.ACCENT_FILL
		and p_hov.border_width_left == 1 and p_hov.border_color == EvaEditorTheme.ACCENT_HOVER
		and p_hov.bg_color != EvaEditorTheme.ACCENT_FILL_HOVER,
		"step4: PrimaryButton hover is ACCENT_FILL + 1 px ACCENT_HOVER inset (no ACCENT_FILL_HOVER)",
	)
	_expect(
		p_hp != null and p_hp.bg_color == EvaEditorTheme.ACCENT_FILL
		and p_hp.border_color == EvaEditorTheme.ACCENT_HOVER,
		"step4: PrimaryButton hover_pressed uses inset hover",
	)
	_expect(
		p_prs != null and p_prs.bg_color == EvaEditorTheme.ACCENT_FILL_PRESSED,
		"step4: PrimaryButton pressed is ACCENT_FILL_PRESSED",
	)

	var s_norm: StyleBoxFlat = theme.get_stylebox("normal", "Button") as StyleBoxFlat
	var s_hov: StyleBoxFlat = theme.get_stylebox("hover", "Button") as StyleBoxFlat
	var s_prs: StyleBoxFlat = theme.get_stylebox("pressed", "Button") as StyleBoxFlat
	_expect(
		s_norm != null and s_norm.bg_color == EvaEditorTheme.SURFACE_RAISED
		and s_norm.border_color == EvaEditorTheme.BORDER_STRONG,
		"step4: Secondary default is raised + BORDER_STRONG",
	)
	_expect(
		s_hov != null and s_hov.bg_color == EvaEditorTheme.SURFACE_SELECTED
		and s_hov.border_color == EvaEditorTheme.TEXT_MUTED,
		"step4: Secondary hover is selected + TEXT_MUTED border",
	)
	_expect(
		s_prs != null and s_prs.bg_color == EvaEditorTheme.BG_DEEP
		and s_prs.border_color == EvaEditorTheme.ACCENT,
		"step4: Secondary pressed is deep + ACCENT border",
	)

	var g_hov: StyleBoxFlat = (
		theme.get_stylebox("hover", EvaEditorTheme.VAR_GHOST_BUTTON) as StyleBoxFlat
	)
	var g_prs: StyleBoxFlat = (
		theme.get_stylebox("pressed", EvaEditorTheme.VAR_GHOST_BUTTON) as StyleBoxFlat
	)
	_expect(
		theme.get_stylebox("normal", EvaEditorTheme.VAR_GHOST_BUTTON) is StyleBoxEmpty
		and g_hov != null and g_hov.bg_color == EvaEditorTheme.SURFACE_SELECTED
		and g_prs != null and g_prs.bg_color == EvaEditorTheme.BG_DEEP,
		"step4: GhostButton normal transparent, hover selected, pressed deep",
	)

	var d_norm: StyleBoxFlat = (
		theme.get_stylebox("normal", EvaEditorTheme.VAR_DESTRUCTIVE_BUTTON) as StyleBoxFlat
	)
	var d_hov: StyleBoxFlat = (
		theme.get_stylebox("hover", EvaEditorTheme.VAR_DESTRUCTIVE_BUTTON) as StyleBoxFlat
	)
	var d_prs: StyleBoxFlat = (
		theme.get_stylebox("pressed", EvaEditorTheme.VAR_DESTRUCTIVE_BUTTON) as StyleBoxFlat
	)
	_expect(
		d_norm != null and d_norm.bg_color == EvaEditorTheme.SURFACE
		and d_norm.border_color == EvaEditorTheme.TEXT_ERROR and d_hov != null
		and d_hov.bg_color == EvaEditorTheme.SURFACE_SELECTED and d_prs != null
		and d_prs.bg_color == EvaEditorTheme.BG_DEEP
		and theme.get_color("icon_normal_color", EvaEditorTheme.VAR_DESTRUCTIVE_BUTTON)
		== EvaEditorTheme.TEXT_ERROR,
		"step4: DestructiveButton surface/selected/deep with TEXT_ERROR border and icon",
	)

	# 3. Button min height >= 32 px across variants
	var probe_box: VBoxContainer = VBoxContainer.new()
	probe_box.theme = theme
	var btn_variants: Array[StringName] = [
		&"",
		EvaEditorTheme.VAR_PRIMARY_BUTTON,
		EvaEditorTheme.VAR_GHOST_BUTTON,
		EvaEditorTheme.VAR_DESTRUCTIVE_BUTTON,
	]
	var probe_buttons: Array[Button] = []
	for vname: StringName in btn_variants:
		var b: Button = Button.new()
		b.text = "Action"
		if not vname.is_empty():
			b.theme_type_variation = vname
		probe_box.add_child(b)
		probe_buttons.append(b)
	var ro_edit: LineEdit = LineEdit.new()
	ro_edit.text = "locked_value"
	EvaEditorTheme.set_line_edit_readonly(ro_edit, true)
	probe_box.add_child(ro_edit)
	root.add_child(probe_box)
	await process_frame
	for i: int in range(btn_variants.size()):
		var min_h: float = probe_buttons[i].get_combined_minimum_size().y
		var label_v: String = "Button" if btn_variants[i].is_empty() else String(btn_variants[i])
		_expect(min_h >= 32.0, "step4: %s min height >= 32 px (got %.1f)" % [label_v, min_h])

	# 4. Read-only LineEdit: BG_BASE, BORDER_SUBTLE, TEXT_PRIMARY, lock icon present
	var ro_sb: StyleBoxFlat = ro_edit.get_theme_stylebox("read_only") as StyleBoxFlat
	_expect(
		not ro_edit.editable and ro_sb != null and ro_sb.bg_color == EvaEditorTheme.BG_BASE
		and ro_sb.border_color == EvaEditorTheme.BORDER_SUBTLE
		and ro_edit.get_theme_color("font_uneditable_color") == EvaEditorTheme.TEXT_PRIMARY
		and ro_edit.right_icon != null,
		"step4: read-only LineEdit has BG_BASE, BORDER_SUBTLE, TEXT_PRIMARY and lock icon",
	)
	probe_box.queue_free()
	await process_frame

	# 5. Procedural CheckButton & CheckBox icons at scales 1.0, 1.5, 2.0
	for sc: float in [1.0, 1.5, 2.0]:
		var t_built: Theme = EvaEditorTheme.build_theme(sc)
		var off_tex: Texture2D = t_built.get_icon("unchecked", "CheckButton")
		var on_tex: Texture2D = t_built.get_icon("checked", "CheckButton")
		var want_w: int = roundi(36.0 * sc)
		var want_h: int = roundi(20.0 * sc)
		# Drawn at want_w x want_h device px, laid out at 36x20 logical (B-02).
		_expect(
			off_tex != null and off_tex.get_image().get_width() == want_w
			and off_tex.get_image().get_height() == want_h
			and off_tex.get_size() == Vector2(EvaEditorTheme.TOGGLE_ICON_SIZE),
			"step4: CheckButton unchecked bitmap is %dx%d, logical 36x20 at %.1fx"
			% [want_w, want_h, sc],
		)
		if off_tex != null and on_tex != null:
			var off_img: Image = off_tex.get_image()
			var on_img: Image = on_tex.get_image()
			var cl_x: int = roundi(10.0 * sc)
			var cr_x: int = roundi(26.0 * sc)
			var cy: int = roundi(10.0 * sc)
			_expect(
				off_img.get_pixel(0, 0).is_equal_approx(EvaEditorTheme.BORDER_STRONG)
				and off_img.get_pixel(cl_x, cy).is_equal_approx(EvaEditorTheme.ICON_NORMAL)
				and off_img.get_pixel(cr_x, cy).is_equal_approx(EvaEditorTheme.BG_DEEP),
				"step4: CheckButton OFF corner=BORDER_STRONG, left knob=ICON_NORMAL at %.1fx" % sc,
			)
			_expect(
				on_img.get_pixel(0, 0).is_equal_approx(EvaEditorTheme.ACCENT)
				and on_img.get_pixel(cr_x, cy).is_equal_approx(EvaEditorTheme.TEXT_PRIMARY)
				and on_img.get_pixel(cl_x, cy).is_equal_approx(EvaEditorTheme.ACCENT_FILL),
				"step4: CheckButton ON corner=ACCENT, right knob=TEXT_PRIMARY at %.1fx" % sc,
			)
		var cb_off: Texture2D = t_built.get_icon("unchecked", "CheckBox")
		var cb_on: Texture2D = t_built.get_icon("checked", "CheckBox")
		var cb_px: int = roundi(16.0 * sc)
		_expect(
			cb_off != null and cb_off.get_image().get_size() == Vector2i(cb_px, cb_px)
			and cb_on != null and cb_on.get_image().get_size() == Vector2i(cb_px, cb_px)
			and cb_off.get_size() == Vector2(EvaEditorTheme.CHECK_ICON_SIZE)
			and cb_on.get_size() == Vector2(EvaEditorTheme.CHECK_ICON_SIZE),
			"step4: CheckBox bitmaps are %dx%d, logical 16x16 at %.1fx" % [cb_px, cb_px, sc],
		)
		if cb_off != null and cb_on != null:
			var cb_off_img: Image = cb_off.get_image()
			var cb_on_img: Image = cb_on.get_image()
			_expect(
				cb_off_img.get_pixel(0, 0).is_equal_approx(EvaEditorTheme.BORDER_STRONG)
				and cb_on_img.get_pixel(0, 0).is_equal_approx(EvaEditorTheme.ACCENT),
				"step4: CheckBox border BORDER_STRONG (off) / ACCENT (on) at %.1fx" % sc,
			)

	# 6. Pass 3 Lucide icons load cleanly in editor bundle
	for icon_name: String in ["lock", "wifi-off", "loader-circle"]:
		_expect(
			EvaEditorTheme.icon(icon_name) != null,
			"step4: editor Lucide icon '%s' loads" % icon_name,
		)

	# 7. Selected-row text colour rule (§0.1 C5)
	_expect(
		theme.get_color("font_selected_color", "ItemList") != EvaEditorTheme.TEXT_MUTED
		and theme.get_color("font_accelerator_color", "PopupMenu")
		== EvaEditorTheme.TEXT_MUTED_SELECTED,
		"step4: no TEXT_MUTED on selected rows / PopupMenu accelerators use TEXT_MUTED_SELECTED",
	)

	# 8. Keyboard focus rules (§4.2): AboutDialog FOCUS_ALL & SettingsDialog visual Tab order
	var about: EvaAboutDialog = ed.get_about_dialog()
	var copy_btn: Button = about.find_child("CopyVersionButton", true, false) as Button
	var repo_link: Button = about.find_child("RepoLink", true, false) as Button
	_expect(
		copy_btn != null and copy_btn.focus_mode == Control.FOCUS_ALL
		and repo_link != null and repo_link.focus_mode == Control.FOCUS_ALL,
		"step4: AboutDialog CopyVersionButton and RepoLink use FOCUS_ALL",
	)

	var settings_dlg: EvaSettingsDialog = ed.get_settings_dialog()
	var order: Array[Control] = settings_dlg.get_focus_order()
	_expect(
		order.size() == 11 and order[10] == settings_dlg.get_chrome().get_close_button(),
		"step4: SettingsDialog has 11 controls in Tab order, title-bar close last (got %d)"
		% order.size(),
	)
	var tab_chain_ok: bool = true
	for i: int in range(order.size()):
		var cur: Control = order[i]
		var expected_next: Control = order[(i + 1) % order.size()]
		if cur.focus_mode != Control.FOCUS_ALL:
			tab_chain_ok = false
		var resolved: Control = cur.find_next_valid_focus()
		if cur.get_node_or_null(cur.focus_next) != expected_next:
			tab_chain_ok = false
		var _r: Control = resolved
	_expect(
		tab_chain_ok,
		"step4: SettingsDialog focus_next chain visits every control in visual order",
	)
	# Also test live visual-order traversal via focus_next while dialog is popped up
	settings_dlg.open_at("")
	await process_frame
	var visited: Array[Control] = []
	var cur_ctrl: Control = order[0]
	for _step: int in range(order.size()):
		visited.append(cur_ctrl)
		cur_ctrl = cur_ctrl.get_node_or_null(cur_ctrl.focus_next) as Control
		if cur_ctrl == null:
			break
	_expect(
		visited == order and cur_ctrl == order[0],
		"step4: SettingsDialog Tab traversal visits all controls in exact visual order and wraps",
	)
	settings_dlg.hide()
	await process_frame

	ed.queue_free()
	await process_frame


func _test_step5_typography_contrast_counters(packed: PackedScene) -> void:
	var ed: EditorMain = await _spawn_editor(packed, "step5.cfg")
	var theme: Theme = ed.theme
	_expect(theme != null, "step5: editor theme exists")

	# 1. §2.3 Type scale constants and caps_font()
	_expect(
		EvaEditorTheme.FONT_TITLE == 20 and EvaEditorTheme.FONT_SECTION == 16
		and EvaEditorTheme.FONT_BODY == 14 and EvaEditorTheme.FONT_LABEL == 12
		and EvaEditorTheme.FONT_DATA == 12 and EvaEditorTheme.FONT_CAPS == 11,
		"step5: §2.3 type scale constants 20/16/14/12/12/11",
	)
	var caps_f: FontVariation = EvaEditorTheme.caps_font() as FontVariation
	_expect(
		caps_f != null and caps_f.base_font == EvaEditorTheme.mono_font()
		and caps_f.spacing_glyph == 1,
		"step5: caps_font() is FontVariation on mono_font() with spacing_glyph == 1",
	)
	_expect(
		theme.get_font("font", EvaEditorTheme.VAR_SECTION_HEADER) == EvaEditorTheme.caps_font()
		and theme.get_font_size("font_size", EvaEditorTheme.VAR_SECTION_HEADER) == 11,
		"step5: SectionHeader uses caps_font() at 11 px",
	)

	# 2. Font import flags: grayscale AA, light hinting, auto subpixel positioning
	var font_names: Array[String] = [
		"IBMPlexSans-Regular",
		"IBMPlexSans-SemiBold",
		"IBMPlexMono-Medium",
		"ArchivoBlack-Regular",
	]
	var font_objs: Array[Font] = [
		EvaEditorTheme.base_font(),
		EvaEditorTheme.bold_font(),
		EvaEditorTheme.mono_font(),
		EvaEditorTheme.brand_font(),
	]
	for fi: int in range(font_names.size()):
		var fname: String = font_names[fi]
		var ff: FontFile = font_objs[fi] as FontFile
		_expect(
			ff != null and ff.antialiasing == TextServer.FONT_ANTIALIASING_GRAY
			and ff.hinting == TextServer.HINTING_LIGHT
			and ff.subpixel_positioning == TextServer.SUBPIXEL_POSITIONING_AUTO,
			"step5: %s import flags are grayscale AA, light hinting, auto subpixel" % fname,
		)

	# 3. Focus a SPEECH node with voice clip & validate issues badge to inspect all labels
	var proj: StoryProject = ed.get_project()
	var ep: EpisodeDef = proj.episodes[0]
	var sp_nd: NodeDef = ep.get_node_by_id("s1_open_01")
	_expect(sp_nd != null, "step5: demo s1_open_01 node found")
	if sp_nd != null:
		sp_nd.voice_clips["en-US"] = "user://sample.wav"
		ed.focus_node(ep.id, sp_nd.id)
		await process_frame

	# Add a second episode so we can check selected vs unselected row counter colours (C5)
	var left: LeftBrowserPanel = ed.get_left_panel()
	var ep2_id: String = left.add_new_episode_from_fields("ep_second", "Second Episode")
	var _sw_back: bool = ed.switch_active_episode(ep.id)
	await process_frame
	_expect(not ep2_id.is_empty(), "step5: added second episode for C5 check")
	_expect(
		left.get_episode_counter_color(0, false) == EvaEditorTheme.TEXT_MUTED_SELECTED,
		"step5: C5 selected episode row counter uses TEXT_MUTED_SELECTED",
	)
	_expect(
		left.get_episode_counter_color(1, false) == EvaEditorTheme.TEXT_MUTED,
		"step5: C5 unselected episode row counter uses TEXT_MUTED",
	)
	_expect(
		left.get_episode_counter_color(1, true) == EvaEditorTheme.TEXT_MUTED_SELECTED,
		"step5: C5 hovered episode row counter uses TEXT_MUTED_SELECTED",
	)
	var il_hov: StyleBoxFlat = theme.get_stylebox("hovered", "ItemList") as StyleBoxFlat
	_expect(
		il_hov != null and il_hov.bg_color == EvaEditorTheme.SURFACE_SELECTED
		and theme.get_color("font_accelerator_color", "PopupMenu")
		== EvaEditorTheme.TEXT_MUTED_SELECTED,
		"step5: C5 ItemList hover is SURFACE_SELECTED and PopupMenu shortcuts use TEXT_MUTED_SELECTED",
	)

	# Trigger warnings so the Issues dot is visible
	if sp_nd != null:
		sp_nd.text_en = "E".repeat(EvaGraphValidator.SPEECH_CHAR_LIMIT + 5)
	var _issues: Array[Dictionary] = ed.run_validation(false)
	await process_frame
	var issues_dot: Control = left.get_issues_dot()
	_expect(
		issues_dot != null and issues_dot.visible and issues_dot.size == Vector2(6.0, 6.0),
		"step5: Issues dot (6 × 6, §15.10 replaces the numeric badge) is visible with warnings",
	)

	# 4. Zero 10 px (or smaller) labels across entire live editor tree
	if sp_nd != null:
		ed.focus_node(ep.id, sp_nd.id)
		await process_frame
	var small_labels: Array[String] = []
	_collect_small_labels(ed, 11, small_labels)
	_expect(
		small_labels.is_empty(),
		"step5: zero Labels with font_size < 11 in editor (%s)" % ", ".join(small_labels),
	)

	# 5. Inspector caption labels are 12 + TEXT_MUTED, flat layout preserved (no Inspector B groups)
	ed.set_scenario_language("en")
	await process_frame
	var insp: NodeInspectorPanel = ed.get_inspector_panel()
	var expected_captions: Array[String] = ["ID", "Actor", "Emotion", "Text", "Notes", "Voice"]
	var found_captions: Dictionary[String, bool] = { }
	var bad_captions: Array[String] = []
	var group_b_found: bool = false
	_inspect_labels_recursive(
		insp,
		func(lbl: Label) -> void:
			if lbl.text in ["Identity", "Dialogue", "Metadata"]:
				group_b_found = true
			if expected_captions.has(lbl.text):
				found_captions[lbl.text] = true
				var fsz: int = lbl.get_theme_font_size("font_size")
				var fcol: Color = lbl.get_theme_color("font_color")
				if fsz != 12 or fcol != EvaEditorTheme.TEXT_MUTED:
					bad_captions.append("%s(sz=%d,col=%s)" % [lbl.text, fsz, fcol.to_html(false)]),
	)
	_expect(
		found_captions.size() == expected_captions.size() and bad_captions.is_empty(),
		"step5: Inspector captions are 12 px TEXT_MUTED (found=%d/%d, bad=%s)"
		% [found_captions.size(), expected_captions.size(), ", ".join(bad_captions)],
	)
	_expect(not group_b_found, "step5: Inspector keeps flat layout (variant B not applied)")

	# 6. C7 / §15.18.6: SpeechTextTag replaces PREVIEW pill (neutral BORDER_SUBTLE + TEXT_MUTED + Mono 11 caps)
	var speech_tag: EvaTranslatableTag = insp.find_child("SpeechTextTag", true, false) as EvaTranslatableTag
	var tag_sb: StyleBoxFlat = (
		speech_tag.get_theme_stylebox("panel") as StyleBoxFlat if speech_tag != null else null
	)
	var tag_lbl: Label = speech_tag.get_label() if speech_tag != null else null
	_expect(
		speech_tag != null and tag_sb != null
		and tag_sb.border_color == EvaEditorTheme.BORDER_SUBTLE
		and tag_lbl != null and tag_lbl.get_theme_color("font_color") == EvaEditorTheme.TEXT_MUTED
		and tag_lbl.get_theme_font_size("font_size") == 11
		and tag_lbl.get_theme_font("font") == EvaEditorTheme.caps_font()
		and insp.find_child("PreviewPill", true, false) == null,
		"step5: C7 SpeechTextTag is neutral BORDER_SUBTLE + TEXT_MUTED + Mono 11 caps",
	)

	# 7. C8: Inspector text counters — normal (TEXT_MUTED), >=90% (TEXT_WARN), over limit (circle-x + ivory + error border)
	var te_en: TextEdit = insp.find_child("SpeechTextEdit", true, false) as TextEdit
	var cnt_en: Label = insp.find_child("SpeechTextCounter", true, false) as Label
	var icon_en: TextureRect = insp.find_child("SpeechTextCounterIcon", true, false) as TextureRect
	_expect(
		te_en != null and cnt_en != null and icon_en != null,
		"step5: C8 SpeechTextEdit, SpeechTextCounter, SpeechTextCounterIcon exist",
	)
	if te_en != null and cnt_en != null and icon_en != null:
		# Over limit (already > 200 from step above)
		var over_sb: StyleBoxFlat = te_en.get_theme_stylebox("normal") as StyleBoxFlat
		_expect(
			icon_en.visible and icon_en.modulate == EvaEditorTheme.TEXT_ERROR
			and cnt_en.get_theme_color("font_color") == EvaEditorTheme.TEXT_PRIMARY
			and over_sb != null and over_sb.border_color == EvaEditorTheme.TEXT_ERROR,
			"step5: C8 over-limit shows circle-x (TEXT_ERROR), ivory number (TEXT_PRIMARY) and error border",
		)
		# >= 90% warning (180 / 200)
		te_en.text = "W".repeat(180)
		te_en.text_changed.emit()
		await process_frame
		var warn_sb: StyleBoxFlat = te_en.get_theme_stylebox("normal") as StyleBoxFlat
		_expect(
			not icon_en.visible and cnt_en.get_theme_color("font_color") == EvaEditorTheme.TEXT_WARN
			and warn_sb != null and warn_sb.border_color != EvaEditorTheme.TEXT_ERROR,
			"step5: C8 >=90%% shows TEXT_WARN without error icon or error border",
		)
		# Normal (< 90%, e.g. 40 / 200) -> TEXT_MUTED (no green TEXT_OK)
		te_en.text = "N".repeat(40)
		te_en.text_changed.emit()
		await process_frame
		_expect(
			not icon_en.visible
			and cnt_en.get_theme_color("font_color") == EvaEditorTheme.TEXT_MUTED
			and cnt_en.get_theme_color("font_color") != EvaEditorTheme.TEXT_OK,
			"step5: C8 normal count uses TEXT_MUTED (green TEXT_OK removed)",
		)

	# 8. Glyph coverage for EN and RU using each control's resolved theme font
	for lang_code: String in ["en", "ru"]:
		ed.set_ui_language(lang_code)
		await process_frame
		var missing_glyphs: Array[String] = []
		_check_resolved_glyphs(ed, missing_glyphs)
		_expect(
			missing_glyphs.is_empty(),
			"step5: glyph coverage passes in %s (missing: %s)"
			% [lang_code.to_upper(), ", ".join(missing_glyphs)],
		)
	ed.set_ui_language("en")
	await process_frame

	ed.queue_free()
	await process_frame


func _test_step6_node_anatomy(packed: PackedScene) -> void:
	var ed: EditorMain = await _spawn_editor(packed, "step6.cfg")
	var ge: EvaGraphEdit = ed.get_graph_edit()
	_expect(ge != null, "step6: graph edit exists")

	# 1. Fixture summary text regressions check on demo project (EN UI opens demo in en per G-02)
	var demo_start: EvaGraphNode = _find_graph_node(ge, "start")
	var demo_sp: EvaGraphNode = _find_graph_node(ge, "s1_open_01")
	_expect(
		demo_start != null and demo_start.get_summary_text() == "Episode entry point"
		and demo_sp != null and demo_sp.get_summary_text().contains("Evening mist")
		and demo_sp.get_summary_text().contains(":\n"),
		"step6: get_summary_text() preserved without regressions on demo nodes",
	)

	# 2. Build a fixture episode containing all 7 node types with long IDs
	var proj: StoryProject = StoryProject.new()
	proj.project_name = "Anatomy Test"
	proj.actors = [ActorDef.create("narrator", "Narrator", ["calm"], "#7aa2c4")]
	var ep: EpisodeDef = EpisodeDef.new()
	ep.id = "ep_anatomy"
	ep.title = "Anatomy"
	var all_types: Array[String] = [
		NodeDef.TYPE_START,
		NodeDef.TYPE_SPEECH,
		NodeDef.TYPE_CHOICE,
		NodeDef.TYPE_BRANCH,
		NodeDef.TYPE_SET_VAR,
		NodeDef.TYPE_COMMAND,
		NodeDef.TYPE_END,
	]
	var long_suffix: String = "_very_long_scenario_node_identifier_for_truncation_test_001"
	for i: int in range(all_types.size()):
		var nt: String = all_types[i]
		var nd: NodeDef = NodeDef.new()
		nd.id = "%s%s" % [nt, long_suffix]
		nd.node_type = nt
		nd.position = Vector2(float(i) * 280.0, 80.0)
		if nt == NodeDef.TYPE_SPEECH:
			nd.actor_id = "narrator"
			nd.emotion = "calm"
			nd.text_en = "Evening mist settles over the cape."
			nd.voice_clips["en-US"] = "user://v.wav"
		elif nt == NodeDef.TYPE_CHOICE:
			nd.choices = [{ "id": "a", "text_en": "Alpha" }, { "id": "b", "text_en": "Beta" }]
		elif nt == NodeDef.TYPE_BRANCH:
			nd.branches = [{ "label": "Check", "condition": "x == 1" }]
		elif nt == NodeDef.TYPE_SET_VAR:
			nd.var_id = "flag"
			nd.op = "set"
			nd.value = "true"
		elif nt == NodeDef.TYPE_COMMAND:
			nd.command_id = "play_sfx"
			nd.wait_for_result = true
		ep.nodes.append(nd)
	proj.episodes = [ep]
	ed.load_project(proj, "")
	await process_frame
	await process_frame

	# 3. Check all 7 types x all 8 combinations of (selected, LIVE, MCP)
	var all_combos_ok: bool = true
	var combo_errors: Array[String] = []
	for nt: String in all_types:
		var expected_id: String = "%s%s" % [nt, long_suffix]
		var gn: EvaGraphNode = _find_graph_node(ge, expected_id)
		if gn == null:
			all_combos_ok = false
			combo_errors.append("missing %s" % nt)
			continue
		var want_title: String = EvaEditorTheme.get_node_type_label(nt)
		var id_lbl: Label = gn.get_node_id_label()
		var live_tag: PanelContainer = gn.get_live_tag()
		var mcp_tag: PanelContainer = gn.get_mcp_tag()
		var cat_col: Color = EvaEditorTheme.get_node_header_color(nt)
		var tb_h: float = gn.get_titlebar_height()
		if absf(tb_h - 32.0) > 1.0:
			all_combos_ok = false
			combo_errors.append("%s titlebar_h=%.1f" % [nt, tb_h])
		if gn.title != want_title:
			all_combos_ok = false
			combo_errors.append("%s title='%s'!=%s" % [nt, gn.title, want_title])
		if (
			id_lbl == null or gn.get_node_id_text() != expected_id
			or id_lbl.tooltip_text != expected_id or not id_lbl.clip_text
			or id_lbl.text_overrun_behavior != TextServer.OVERRUN_TRIM_ELLIPSIS
		):
			all_combos_ok = false
			combo_errors.append("%s NodeIdLabel invalid" % nt)
		if live_tag == null or mcp_tag == null:
			all_combos_ok = false
			combo_errors.append("%s missing state tags" % nt)
			continue
		if (
			live_tag.auto_translate_mode != Node.AUTO_TRANSLATE_MODE_DISABLED
			or mcp_tag.auto_translate_mode != Node.AUTO_TRANSLATE_MODE_DISABLED
		):
			all_combos_ok = false
			combo_errors.append("%s tags auto-translate not disabled" % nt)

		for sel_i: int in range(2):
			for live_i: int in range(2):
				for mcp_i: int in range(2):
					var is_sel: bool = sel_i == 1
					var is_live: bool = live_i == 1
					var is_mcp: bool = mcp_i == 1
					gn.selected = is_sel
					gn.set_sim_active(is_live)
					gn.set_mcp_active(is_mcp)
					await process_frame

					var want_border: Color = EvaEditorTheme.BORDER_SUBTLE
					var want_w: int = 1
					if is_live:
						want_border = EvaEditorTheme.BORDER_SIM_ACTIVE
						want_w = 2
					elif is_mcp:
						want_border = EvaEditorTheme.BORDER_MCP_PULSE
						want_w = 2
					elif is_sel:
						want_border = EvaEditorTheme.BORDER_ACCENT
						want_w = 2

					if (
						gn.get_outer_border_color() != want_border
						or gn.get_outer_border_width() != want_w
					):
						all_combos_ok = false
						combo_errors.append(
							"%s[%d%d%d] border=%s(w=%d) want=%s(w=%d)"
							% [
								nt,
								sel_i,
								live_i,
								mcp_i,
								gn.get_outer_border_color().to_html(false),
								gn.get_outer_border_width(),
								want_border.to_html(false),
								want_w,
							],
						)
					var tb_sb: StyleBoxFlat = gn.get_theme_stylebox("titlebar") as StyleBoxFlat
					var tb_sel_sb: StyleBoxFlat = (
						gn.get_theme_stylebox("titlebar_selected") as StyleBoxFlat
					)
					if (
						tb_sb == null or tb_sb.border_width_top != 3
						or tb_sb.border_color != cat_col or tb_sel_sb == null
						or tb_sel_sb.border_width_top != 3 or tb_sel_sb.border_color != cat_col
						or tb_sel_sb.bg_color != EvaEditorTheme.SURFACE_SELECTED
					):
						all_combos_ok = false
						combo_errors.append(
							"%s[%d%d%d] stripe/header broken" % [nt, sel_i, live_i, mcp_i]
						)
					var want_id_col: Color = (
						EvaEditorTheme.TEXT_MUTED_SELECTED if is_sel else EvaEditorTheme.TEXT_MUTED
					)
					if id_lbl.get_theme_color("font_color") != want_id_col:
						all_combos_ok = false
						combo_errors.append(
							"%s[%d%d%d] NodeIdLabel colour mismatch" % [nt, sel_i, live_i, mcp_i]
						)
					if gn.has_selection_bar() != is_sel:
						all_combos_ok = false
						combo_errors.append(
							"%s[%d%d%d] selection bar mismatch" % [nt, sel_i, live_i, mcp_i]
						)
					if live_tag.visible != is_live or mcp_tag.visible != is_mcp:
						all_combos_ok = false
						combo_errors.append(
							"%s[%d%d%d] tag visibility mismatch" % [nt, sel_i, live_i, mcp_i]
						)
					var elide_err: String = _node_id_elision_error(gn, expected_id)
					if not elide_err.is_empty():
						all_combos_ok = false
						combo_errors.append("%s[%d%d%d] %s" % [nt, sel_i, live_i, mcp_i, elide_err])
					if is_live and is_mcp:
						var tb_box: HBoxContainer = gn.get_titlebar_hbox()
						var live_end: float = live_tag.position.x + live_tag.size.x
						var mcp_end: float = mcp_tag.position.x + mcp_tag.size.x
						if (
							live_tag.position.x >= mcp_tag.position.x
							or live_end > tb_box.size.x + 1.0 or mcp_end > tb_box.size.x + 1.0
							or gn.size.x > EvaGraphNode.CARD_WIDTH + 4.0
						):
							all_combos_ok = false
							combo_errors.append(
								"%s[%d%d%d] tags overflowed (live=%.1f..%.1f mcp=%.1f..%.1f tb_w=%.1f card_w=%.1f)"
								% [
									nt,
									sel_i,
									live_i,
									mcp_i,
									live_tag.position.x,
									live_end,
									mcp_tag.position.x,
									mcp_end,
									tb_box.size.x,
									gn.size.x,
								],
							)
	_expect(
		all_combos_ok,
		"step6: all 7 node types x 8 (selected/LIVE/MCP) combos pass with long ID (%s)"
		% ", ".join(combo_errors.slice(0, 6)),
	)

	# 4. LIVE and MCP tags stay untranslated in RU locale
	ed.set_ui_language("ru")
	await process_frame
	var gn_speech: EvaGraphNode = _find_graph_node(ge, "%s%s" % [NodeDef.TYPE_SPEECH, long_suffix])
	var live_lbl: Label = (
		gn_speech.get_live_tag().find_child("Label", true, false) as Label
		if gn_speech != null and gn_speech.get_live_tag() != null
		else null
	)
	var mcp_lbl: Label = (
		gn_speech.get_mcp_tag().find_child("Label", true, false) as Label
		if gn_speech != null and gn_speech.get_mcp_tag() != null
		else null
	)
	_expect(
		live_lbl != null and live_lbl.text == "LIVE" and mcp_lbl != null and mcp_lbl.text == "MCP",
		"step6: LIVE and MCP tags stay untranslated in RU",
	)
	ed.set_ui_language("en")
	await process_frame

	ed.queue_free()
	await process_frame


func _test_step7_settings_dialog(packed: PackedScene) -> void:
	var ed: EditorMain = await _spawn_editor(packed, "step7.cfg")
	var dlg: EvaSettingsDialog = ed.get_settings_dialog()
	_expect(dlg != null, "step7: SettingsDialog exists")
	if dlg == null:
		ed.queue_free()
		await process_frame
		return

	# 1. Geometry: width 640, rows >= 56, control columns == 240, footer BG_BASE
	dlg.open_at("")
	await process_frame
	await process_frame
	_expect(dlg.size.x == 640, "step7: SettingsDialog width == 640 (got %d)" % dlg.size.x)
	var rows: Array[Control] = dlg.get_row_containers()
	var cols: Array[Control] = dlg.get_control_columns()
	var all_rows_56: bool = rows.size() == 8
	for r: Control in rows:
		if r.size.y < 55.5:
			all_rows_56 = false
	_expect(all_rows_56, "step7: all 8 Settings rows have height >= 56 px")
	var all_cols_240: bool = cols.size() == 8
	for c: Control in cols:
		if absf(c.size.x - 240.0) > 1.0:
			all_cols_240 = false
	_expect(all_cols_240, "step7: all 8 Settings control columns are 240 px wide")
	var footer_sb: StyleBoxFlat = dlg.get_footer_stylebox()
	_expect(
		dlg.get_footer_bar() != null and footer_sb != null
		and footer_sb.bg_color == EvaEditorTheme.BG_BASE and footer_sb.border_width_top == 1
		and footer_sb.border_color == EvaEditorTheme.BG_DEEP,
		"step7: Settings footer sits on BG_BASE with 1 px BG_DEEP top seam",
	)

	# 2. OptionButtons in RU: ellipsis enabled, min width <= 240, no clipping
	ed.set_ui_language("ru")
	await process_frame
	var opts_ok: bool = true
	for opt_name: String in ["UiLanguageOption", "UiScaleOption", "StartupOption"]:
		var opt: OptionButton = dlg.find_child(opt_name, true, false) as OptionButton
		if (
			opt == null or opt.fit_to_longest_item or not opt.clip_text
			or opt.text_overrun_behavior != TextServer.OVERRUN_TRIM_ELLIPSIS
			or opt.get_minimum_size().x > 240.5
		):
			opts_ok = false
	_expect(opts_ok, "step7: Settings OptionButtons use ellipsis and fit <= 240 px in RU")

	# 3. Toggle On/Off labels track state in RU (Вкл/Выкл via msgctxt) & EN (On/Off); MCP has none
	# (The minimap row moved to the canvas toolbar in 0.4.0, spec §15.2 P2-5.)
	var mini_lbl: Label = dlg.find_child("ToggleState_autostart", true, false) as Label
	var mini_sw: CheckButton = dlg.get_mcp_autostart_check()
	var mcp_col: Node = dlg.get_mcp_toggle().get_parent()
	_expect(
		mini_lbl != null and mini_sw != null and dlg.find_child("MinimapCheck", true, false) == null
		and mcp_col != null and mcp_col.get_child_count() == 1,
		"step7: ToggleState_autostart exists, no MinimapCheck; MCP row has no On/Off label",
	)
	if mini_lbl != null and mini_sw != null:
		mini_sw.button_pressed = true
		await process_frame
		_expect(
			mini_lbl.text == "Вкл"
			and mini_lbl.get_theme_color("font_color") == EvaEditorTheme.TEXT_PRIMARY,
			"step7: RU toggle On shows 'Вкл' in TEXT_PRIMARY (got '%s')" % mini_lbl.text,
		)
		mini_sw.button_pressed = false
		await process_frame
		_expect(
			mini_lbl.text == "Выкл"
			and mini_lbl.get_theme_color("font_color") == EvaEditorTheme.TEXT_MUTED,
			"step7: RU toggle Off shows 'Выкл' in TEXT_MUTED (got '%s')" % mini_lbl.text,
		)
		_expect(
			dlg.get_mcp_state_text() == "Выключен",
			"step7: RU MCP Off keeps 'Выключен' distinct from toggle 'Выкл' (got '%s')"
			% dlg.get_mcp_state_text(),
		)
	ed.set_ui_language("en")
	await process_frame
	if mini_lbl != null and mini_sw != null:
		mini_sw.button_pressed = true
		await process_frame
		_expect(mini_lbl.text == "On", "step7: EN toggle On shows 'On'")
		mini_sw.button_pressed = false
		await process_frame
		_expect(mini_lbl.text == "Off", "step7: EN toggle Off shows 'Off'")

	# 4. MCP runtime states: Off -> Starting -> Running -> Error (busy port) + no focus steal outside Settings
	dlg.set_mcp_state(false, 18765, "", EvaSettingsDialog.McpState.STARTING)
	ed.get_status_bar().set_mcp_state(false, 18765, EvaSettingsDialog.McpState.STARTING)
	await process_frame
	var port_le: LineEdit = dlg.get_mcp_port_spin().get_line_edit()
	_expect(
		dlg.get_mcp_toggle().button_pressed and dlg.get_mcp_state_text() == "Starting…"
		and not port_le.editable and port_le.right_icon != null
		and ed.get_status_bar().get_mcp_item().text == "MCP starting…",
		"step7: MCP Starting state sets toggle On, Starting… hint, read-only Port and status bar",
	)
	dlg.hide()
	await process_frame

	# Bind a blocker TCPServer to simulate a busy port
	var blocker: TCPServer = TCPServer.new()
	var busy_port: int = 0
	for p: int in range(28910, 28960):
		if blocker.listen(p, "127.0.0.1") == OK:
			busy_port = p
			break
	_expect(busy_port > 0, "step7: allocated busy port for MCP error test")
	if busy_port > 0:
		# Reset to OFF first
		ed.stop_mcp_server()
		await process_frame
		# Trigger busy port while Settings is CLOSED: must NOT steal focus from editor controls!
		ed.focus_node("episode_01", "s1_open_01")
		await process_frame
		var id_edit: LineEdit = ed.get_inspector_panel().find_child("IdEdit", true, false) as LineEdit
		if id_edit != null:
			id_edit.grab_focus()
			await process_frame
		var started_busy: bool = ed.start_mcp_server(busy_port)
		await process_frame
		_expect(not started_busy, "step7: start_mcp_server fails on busy port")
		_expect(
			ed.get_status_bar().get_mcp_item().text == "MCP error"
			and ed.get_status_bar().get_mcp_item().get_theme_color("font_color")
			== EvaEditorTheme.TEXT_PRIMARY
			and ed.get_status_bar().get_mcp_item().get_theme_color("icon_normal_color")
			== EvaEditorTheme.TEXT_ERROR,
			"step7: status bar shows 'MCP error' with ivory text and TEXT_ERROR icon (C2)",
		)
		_expect(
			dlg.get_mcp_toggle().button_pressed
			and dlg.get_mcp_state_text() == "Error: port %d is busy" % busy_port
			and dlg.get_mcp_state_label().get_theme_color("font_color")
			== EvaEditorTheme.TEXT_PRIMARY
			and dlg.get_mcp_state_icon().modulate == EvaEditorTheme.TEXT_ERROR,
			"step7: Settings MCP error keeps toggle On, ivory message + TEXT_ERROR circle-x icon (C2)",
		)
		var port_err_sb: StyleBoxFlat = port_le.get_theme_stylebox("normal") as StyleBoxFlat
		_expect(
			port_err_sb != null and port_err_sb.border_color == EvaEditorTheme.TEXT_ERROR,
			"step7: MCP error puts TEXT_ERROR border on Port field",
		)
		_expect(
			not port_le.has_focus() and (id_edit == null or id_edit.has_focus()),
			"step7: busy port outside Settings does NOT steal focus from editor",
		)

		# Now trigger busy port INSIDE open Settings dialog: Port field SHOULD receive focus
		ed.stop_mcp_server()
		dlg.get_mcp_port_spin().value = float(busy_port)
		ed.get_settings().set_mcp_port(busy_port)
		dlg.open_at(EvaSettingsDialog.SECTION_MCP)
		await process_frame
		dlg.get_mcp_toggle().button_pressed = true
		await process_frame
		_expect(
			dlg.get_mcp_runtime_state() == EvaSettingsDialog.McpState.ERROR
			and dlg.get_mcp_toggle().button_pressed and port_le.has_focus(),
			"step7: busy port inside open Settings keeps toggle On and focuses Port field",
		)
		blocker.stop()
		# Retry on the now-free port via toggle Off -> On -> RUNNING
		dlg.get_mcp_toggle().button_pressed = false
		await process_frame
		dlg.get_mcp_toggle().button_pressed = true
		await process_frame
		_expect(
			ed.is_mcp_running()
			and dlg.get_mcp_state_text() == "Running on 127.0.0.1:%d" % busy_port
			and not port_le.editable and port_le.right_icon != null,
			"step7: MCP Running shows Running hint and makes Port field read-only with lock",
		)
		dlg.get_mcp_toggle().button_pressed = false
		await process_frame
		_expect(
			not ed.is_mcp_running() and port_le.editable and port_le.right_icon == null,
			"step7: MCP Off restores editable Port field without lock",
		)
		dlg.hide()
		await process_frame

	# 5. RU at UI scale 1.5 on 1280x800: body scrolls with visible grabber, footer stays pinned
	var orig_size: Vector2i = root.size
	var orig_scale: float = root.content_scale_factor
	ed.set_ui_language("ru")
	root.size = Vector2i(1280, 800)
	root.content_scale_factor = 1.5
	await process_frame
	dlg.open_at("")
	await process_frame
	await process_frame
	var body_scroll: ScrollContainer = dlg.get_body_scroll()
	var vbar: VScrollBar = body_scroll.get_v_scroll_bar() if body_scroll != null else null
	var grab_sb: StyleBoxFlat = (
		vbar.get_theme_stylebox("grabber") as StyleBoxFlat if vbar != null else null
	)
	var dlg_local_rect: Rect2 = Rect2(Vector2.ZERO, Vector2(dlg.size))
	var ok_rect: Rect2 = dlg.get_ok_button().get_global_rect()
	var body_margin: MarginContainer = dlg.find_child("BodyMargin", true, false) as MarginContainer
	_expect(
		dlg.size.y <= roundi(EvaDialogFit.host_rect(dlg).size.y) - 32
		and vbar != null and vbar.visible and grab_sb != null
		and grab_sb.bg_color == EvaEditorTheme.SCROLL_GRABBER and dlg_local_rect.encloses(ok_rect)
		and body_margin != null and body_margin.get_theme_constant("margin_left") >= 4
		and body_margin.get_theme_constant("margin_top") >= 4,
		"step7: RU 1280x800 @ 1.5x scrolls body with visible SCROLL_GRABBER, pinned footer and >=4 px focus margin (dlg=%s, vbar=%s, ok=%s)"
		% [dlg.size, str(vbar.visible if vbar != null else false), ok_rect],
	)
	dlg.hide()
	ed.set_ui_language("en")
	root.content_scale_factor = orig_scale
	root.size = orig_size
	await process_frame

	ed.queue_free()
	await process_frame


## QA Pass 4 B-05: the header ID is cut first, always with an ellipsis, and never under the tags.
func _node_id_elision_error(gn: EvaGraphNode, full_id: String) -> String:
	var lbl: Label = gn.get_node_id_label()
	var font: Font = lbl.get_theme_font("font")
	var font_size: int = lbl.get_theme_font_size("font_size")
	var shown: String = lbl.text
	var shown_w: float = font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	if shown_w > lbl.size.x + 0.5:
		return "ID '%s' (%.1f px) overflows its %.1f px label" % [shown, shown_w, lbl.size.x]
	if shown != full_id:
		var head: String = shown.trim_suffix(lbl.ellipsis_char)
		if not shown.ends_with(lbl.ellipsis_char) or not full_id.begins_with(head):
			return "ID cut without an ellipsis ('%s')" % shown
		if head.is_empty():
			return "ID shows no characters ('%s', label %.1f px)" % [shown, lbl.size.x]
	var id_end: float = lbl.position.x + lbl.size.x
	for tag: PanelContainer in [gn.get_live_tag(), gn.get_mcp_tag()]:
		if tag.visible and id_end > tag.position.x + 0.5:
			return "ID label ends at %.1f under %s at %.1f" % [id_end, tag.name, tag.position.x]
	return ""


func _test_step8_about_dialog(packed: PackedScene) -> void:
	var ed: EditorMain = await _spawn_editor(packed, "step8.cfg")
	var about: EvaAboutDialog = ed.get_about_dialog()
	_expect(about != null, "step8: AboutDialog exists")
	if about == null:
		ed.queue_free()
		await process_frame
		return

	# 1. App icon: Bolt Notch master SVG at 64x64 (imported at 128x128 with mipmaps)
	var app_icon: TextureRect = about.get_app_icon()
	_expect(
		app_icon != null and app_icon.texture != null
		and app_icon.texture.resource_path == EvaAboutDialog.APP_ICON_PATH
		and app_icon.texture.get_width() == 128 and app_icon.texture.get_height() == 128
		and app_icon.custom_minimum_size == Vector2(64.0, 64.0),
		"step8: AboutDialog AppIcon uses master eva-creator.svg (128 px) at 64x64",
	)

	# 2. 7-row metadata table on BG_BASE with VersionValue == APP_VERSION and RepoLink
	var table: PanelContainer = about.get_metadata_table()
	var table_sb: StyleBoxFlat = (
		table.get_theme_stylebox("panel") as StyleBoxFlat if table != null else null
	)
	var ver_val: Label = about.find_child("VersionValue", true, false) as Label
	var eng_val: Label = about.find_child("EngineValue", true, false) as Label
	var plat_val: Label = about.find_child("PlatformValue", true, false) as Label
	var fonts_val: Label = about.find_child("FontsValue", true, false) as Label
	var icons_val: Label = about.find_child("IconsValue", true, false) as Label
	var repo_link: Button = about.get_repo_link()
	_expect(
		table != null and table_sb != null and table_sb.bg_color == EvaEditorTheme.BG_BASE
		and table_sb.border_color == EvaEditorTheme.BORDER_SUBTLE
		and about.get_metadata_row_count() == 7,
		"step8: AboutDialog metadata table has 7 rows on BG_BASE (got %d)"
		% about.get_metadata_row_count(),
	)
	_expect(
		ver_val != null and ver_val.text == EditorMain.APP_VERSION
		and ver_val.clip_text and ver_val.text_overrun_behavior == TextServer.OVERRUN_TRIM_ELLIPSIS
		and eng_val != null and eng_val.text.begins_with("Godot ")
		and plat_val != null and plat_val.text.contains(" · ")
		and fonts_val != null and fonts_val.text.contains("SIL OFL 1.1")
		and icons_val != null and icons_val.text.contains("Lucide")
		and repo_link != null and repo_link.text == EvaAboutDialog.REPO_LABEL,
		"step8: AboutDialog metadata values match spec (VersionValue, Engine, Platform, Fonts, Icons, Source)",
	)

	# 3. Footer on BG_BASE contains BrandAnchor, CopyVersionButton, Close
	var footer_bar: HBoxContainer = about.get_footer_bar()
	var footer_sb: StyleBoxFlat = about.get_footer_stylebox()
	var brand_anchor: Node = (
		footer_bar.find_child("BrandAnchor", true, false) if footer_bar != null else null
	)
	var copy_btn: Button = about.get_copy_button()
	var close_btn: Button = about.get_ok_button()
	_expect(
		footer_bar != null and footer_sb != null and footer_sb.bg_color == EvaEditorTheme.BG_BASE
		and footer_sb.border_width_top == 1
		and footer_sb.border_color == EvaEditorTheme.BG_DEEP and brand_anchor != null,
		"step8: AboutDialog footer is BG_BASE with 1 px BG_DEEP seam and contains BrandAnchor",
	)

	# 4. Every interactive button uses FOCUS_ALL, exact Tab order Source -> Copy -> Close -> x
	# (spec §15.1: the title-bar close button is last in the Tab cycle), Close focused on open
	var order: Array[Control] = about.get_focus_order()
	var x_btn: Button = about.get_chrome().get_close_button()
	_expect(
		order.size() == 4 and order[0] == repo_link and order[1] == copy_btn
		and order[2] == close_btn and order[3] == x_btn
		and repo_link.focus_mode == Control.FOCUS_ALL and copy_btn.focus_mode == Control.FOCUS_ALL
		and close_btn.focus_mode == Control.FOCUS_ALL and x_btn.focus_mode == Control.FOCUS_ALL,
		"step8: AboutDialog buttons all FOCUS_ALL in exact Tab order Source -> Copy -> Close -> x",
	)
	var chain_ok: bool = true
	for i: int in range(order.size()):
		var cur: Control = order[i]
		var nxt: Control = order[(i + 1) % order.size()]
		if cur.get_node_or_null(cur.focus_next) != nxt:
			chain_ok = false
	_expect(chain_ok, "step8: AboutDialog Tab chain wraps Source -> Copy -> Close -> x -> Source")

	ed.open_about_dialog()
	await process_frame
	await process_frame
	_expect(
		about.visible and close_btn.has_focus(),
		"step8: Close button has focus on AboutDialog open",
	)

	# 5. Copy version info emits signal, preserves full version_info(), shows Copied feedback & keeps focus
	var copied_signals: Array[int] = [0]
	var _csig: int = about.version_info_copied.connect(
		func() -> void:
			copied_signals[0] += 1,
	)
	var full_ver: String = EvaAboutDialog.version_info()
	_expect(
		full_ver.begins_with("Eva Creator %s / Godot " % EditorMain.APP_VERSION),
		"step8: version_info() returns full version string (%s)" % full_ver,
	)
	about.custom_action.emit(EvaAboutDialog.ACTION_COPY)
	await process_frame
	_expect(
		copied_signals[0] == 1 and about.is_copied_feedback_active()
		and about.get_copied_feedback_text() == "Copied" and copy_btn.has_focus(),
		"step8: Copy shows 'Copied' feedback and keeps focus on CopyVersionButton (got '%s')"
		% about.get_copied_feedback_text(),
	)

	# 6. RU translations of Copied and About table keys
	ed.set_ui_language("ru")
	await process_frame
	_expect(
		about.get_copied_feedback_text() == "Скопировано",
		"step8: RU Copy feedback translates to 'Скопировано' (got '%s')"
		% about.get_copied_feedback_text(),
	)
	var ru_keys_ok: bool = true
	for k: String in ["Version", "Engine", "Platform", "License", "Fonts", "Icons", "Source"]:
		var tr_k: String = TranslationServer.translate(k)
		if tr_k == k or tr_k.is_empty():
			ru_keys_ok = false
	_expect(ru_keys_ok, "step8: all 7 About metadata keys translate in RU")

	about.hide()
	ed.set_ui_language("en")
	await process_frame
	ed.queue_free()
	await process_frame


## QA Pass 4 B-01: About opened at 480x1390 (EN) / 582x1588 (RU) because its wrapped description
## was measured before layout; Close, Copy version info and the footer were off-screen.
func _test_about_dialog_fits_content(packed: PackedScene, lang: String) -> void:
	var ed: EditorMain = await _spawn_editor(packed, "about_fit_%s.cfg" % lang)
	ed.set_ui_language(lang)
	await process_frame
	var about: EvaAboutDialog = ed.get_about_dialog()
	var desc: Label = about.find_child("AppDescLabel", true, false) as Label
	# Reproduce a never-laid-out dialog: a wrapped label at ~0 px width is one word per line.
	desc.size = Vector2(1.0, 0.0)
	ed.open_about_dialog()
	# The very first frame must already be inside the window (max_size cap).
	_expect_about_inside_window(ed, about, "%s first open, frame 0" % lang)
	await process_frame
	await process_frame
	_expect_about_fits(ed, about, "%s first open" % lang)
	about.hide()
	await process_frame
	ed.open_about_dialog()
	_expect_about_inside_window(ed, about, "%s second open, frame 0" % lang)
	await process_frame
	await process_frame
	_expect_about_fits(ed, about, "%s second open" % lang)
	about.hide()
	ed.set_ui_language("en")
	await process_frame
	ed.queue_free()
	await process_frame


## Class rule after QA Pass 4 B-01: every dialog of the editor follows EvaDialogFit, and opened
## the way the app opens it, stays inside the window with its title bar and its OK button, from
## the first frame, at large, medium and 1280x800 @ 150 % window sizes.
func _test_all_dialogs_fit_window(packed: PackedScene, lang: String) -> void:
	var ed: EditorMain = await _spawn_editor(packed, "dialogs_fit_%s.cfg" % lang)
	ed.set_ui_language(lang)
	await process_frame
	var dialogs: Array[AcceptDialog] = []
	_collect_dialogs(ed, dialogs)
	_expect(dialogs.size() >= 9, "dialog rule (%s): found %d dialogs" % [lang, dialogs.size()])
	var no_rule: Array[String] = []
	for dlg: AcceptDialog in dialogs:
		if EvaDialogFit.of(dlg) == null:
			no_rule.append(dlg.name)
	_expect(
		no_rule.is_empty(),
		"dialog rule (%s): every dialog has an EvaDialogFit (missing: %s)"
		% [lang, ", ".join(PackedStringArray(no_rule))],
	)
	var orig_size: Vector2 = ed.get_viewport().get_visible_rect().size
	for win: Vector2 in [Vector2(1600, 900), Vector2(1024, 640), Vector2(853, 533)]:
		ed.apply_layout_for_size(win)
		await process_frame
		await process_frame
		var bad: Array[String] = []
		for dlg: AcceptDialog in dialogs:
			if dlg == ed.get_about_dialog():
				# Never laid out on a fresh open: wrapped labels at ~0 px width.
				var desc: Label = dlg.find_child("AppDescLabel", true, false) as Label
				desc.size = Vector2(1.0, 0.0)
				ed.open_about_dialog()
			elif dlg == ed.get_settings_dialog():
				ed.open_settings_dialog()
			elif dlg == ed.get_shortcuts_dialog():
				ed.open_shortcuts_dialog()
			else:
				dlg.popup_centered_ratio(0.6)
			var err0: String = _dialog_fit_error(dlg, false)
			await process_frame
			await process_frame
			var err2: String = _dialog_fit_error(dlg, true)
			if not err0.is_empty():
				bad.append("%s frame 0: %s" % [dlg.name, err0])
			if not err2.is_empty():
				bad.append("%s: %s" % [dlg.name, err2])
			dlg.hide()
			await process_frame
		_expect(
			bad.is_empty(),
			"dialog rule (%s, window %s): all dialogs inside the window (%s)"
			% [lang, win, "; ".join(PackedStringArray(bad))],
		)
	ed.apply_layout_for_size(orig_size)
	ed.set_ui_language("en")
	await process_frame
	ed.queue_free()
	await process_frame


func _collect_dialogs(node: Node, out: Array[AcceptDialog]) -> void:
	for child: Node in node.get_children():
		if child is AcceptDialog:
			out.append(child as AcceptDialog)
		_collect_dialogs(child, out)


## Labels are checked only after layout: container sorting is deferred to the end of the frame.
func _dialog_fit_error(dlg: AcceptDialog, check_labels: bool) -> String:
	if not dlg.visible:
		return "not visible"
	var host: Rect2i = EvaDialogFit.host_rect(dlg)
	var outer: Rect2i = EvaDialogFit.outer_rect(dlg)
	if not host.encloses(outer):
		return "%s with title outside %s" % [outer, host]
	if not check_labels:
		# Frame 0: the footer row is a Container, sorted at the end of the frame (before the
		# first draw), so only the dialog rect is meaningful here.
		return ""
	var ok: Button = dlg.get_ok_button()
	var ok_rect: Rect2 = Rect2(ok.get_global_position(), ok.size)
	if not Rect2(Vector2.ZERO, Vector2(dlg.size)).grow(0.5).encloses(ok_rect):
		return "OK button %s outside dialog %s" % [ok_rect, dlg.size]
	var cut: String = _label_cut_at_dialog_edge(dlg, dlg.size.x)
	if not cut.is_empty():
		return cut
	return ""


## A label that runs past the left or right dialog edge is cut off mid-text (QA Pass 4 fix pass:
## the longest RU Shortcuts row was clipped at 1280x800 @ 150 %).
func _label_cut_at_dialog_edge(node: Node, dlg_w: int) -> String:
	for child: Node in node.get_children():
		var lbl: Label = child as Label
		if lbl != null and lbl.is_visible_in_tree() and not lbl.text.is_empty():
			var x0: float = lbl.get_global_position().x
			if x0 < -0.5 or x0 + lbl.size.x > float(dlg_w) + 0.5:
				return "label '%s' x %.0f..%.0f cut by dialog width %d" % [
					lbl.text.left(24),
					x0,
					x0 + lbl.size.x,
					dlg_w,
				]
		var deeper: String = _label_cut_at_dialog_edge(child, dlg_w)
		if not deeper.is_empty():
			return deeper
	return ""


func _expect_about_inside_window(ed: EditorMain, about: EvaAboutDialog, ctx: String) -> void:
	var win_rect: Rect2i = Rect2i(
		Vector2i.ZERO,
		Vector2i(ed.get_viewport().get_visible_rect().size),
	)
	var dlg_rect: Rect2i = EvaDialogFit.outer_rect(about)
	_expect(
		about.visible and win_rect.encloses(dlg_rect),
		"B-01 About (%s): dialog with title bar %s inside window %s" % [ctx, dlg_rect, win_rect],
	)


func _expect_about_fits(ed: EditorMain, about: EvaAboutDialog, ctx: String) -> void:
	_expect_about_inside_window(ed, about, ctx)
	var content: Vector2i = Vector2i(about.get_contents_minimum_size().ceil())
	_expect(
		about.size.y <= content.y + 1
		and about.size.x <= maxi(EvaAboutDialog.CONTENT_WIDTH, content.x) + 1
		and about.size.x >= EvaAboutDialog.CONTENT_WIDTH,
		"B-01 About (%s): size %s follows the laid-out content %s" % [ctx, about.size, content],
	)
	_expect(
		about.size.y < 600,
		"B-01 About (%s): height %d stays near the 414 px content, not the pre-layout height"
		% [ctx, about.size.y],
	)
	var inner: Rect2 = Rect2(Vector2.ZERO, Vector2(about.size))
	var parts: Array[Control] = [
		about.get_ok_button(),
		about.get_copy_button(),
		about.get_repo_link(),
		about.get_metadata_table(),
		about.get_footer_bar(),
		about.find_child("BrandAnchor", true, false) as Control,
		about.find_child("AppDescLabel", true, false) as Control,
	]
	var hidden: Array[String] = []
	for part: Control in parts:
		var r: Rect2 = Rect2(part.get_global_position(), part.size)
		if not part.is_visible_in_tree() or r.size.x <= 0.0 or r.size.y <= 0.0:
			hidden.append("%s(hidden)" % part.name)
		elif not inner.grow(0.5).encloses(r):
			hidden.append("%s%s" % [part.name, r])
	_expect(
		hidden.is_empty(),
		"B-01 About (%s): Close, Copy, Source, table, footer and BrandAnchor visible inside %s: %s"
		% [ctx, inner, ", ".join(PackedStringArray(hidden))],
	)
	_expect(about.get_ok_button().has_focus(), "B-01 About (%s): Close has focus" % ctx)


## Pans by fractional offsets (as in QA: 7.3 / 3.7 px steps) and checks that every dot covers the
## same whole number of device pixels on both axes, with edges on device pixel boundaries.
func _expect_grid_dots_stable(ui_scale: float, origin: Vector2) -> void:
	var want_px: int = maxi(1, roundi(EvaGraphEdit.GRID_DOT_PX * ui_scale))
	var bad: Array[String] = []
	for i: int in range(8):
		var offset: Vector2 = Vector2(-60.0 + 7.3 * float(i), -60.0 + 3.7 * float(i))
		var pts: Array[PackedVector2Array] = EvaGraphEdit.grid_dot_points(
			offset,
			Vector2(300, 200),
			1.0,
			20.0,
			ui_scale,
			origin,
		)
		var width_dev: float = (
			EvaGraphEdit.device_snapped_len(EvaGraphEdit.GRID_DOT_PX, ui_scale) * ui_scale
		)
		for list: PackedVector2Array in pts:
			for k: int in range(0, list.size(), 2):
				var a: Vector2 = list[k] * ui_scale + origin
				var b: Vector2 = list[k + 1] * ui_scale + origin
				var top: float = a.y - width_dev * 0.5
				var ok: bool = (
					is_equal_approx(b.x - a.x, float(want_px))
					and is_equal_approx(width_dev, float(want_px))
					and is_equal_approx(a.x, roundf(a.x)) and is_equal_approx(top, roundf(top))
				)
				if not ok and bad.size() < 3:
					bad.append("pan%d %s..%s w=%.2f" % [i, a, b, width_dev])
	_expect(
		bad.is_empty(),
		"B-03 grid: %d x %d device px dots on whole pixels at %.2fx while panning (%s)"
		% [want_px, want_px, ui_scale, ", ".join(PackedStringArray(bad))],
	)


func _test_step10_grid_and_scrollbars(packed: PackedScene) -> void:
	var ed: EditorMain = await _spawn_editor(packed, "step10.cfg")
	var ge: EvaGraphEdit = ed.get_graph_edit()
	var theme: Theme = ed.theme
	_expect(ge != null and theme != null, "step10: graph edit and theme exist")
	if ge == null or theme == null:
		ed.queue_free()
		await process_frame
		return

	# 1. Grid C, 2x2 decision: built-in grid off, custom _draw on EvaGraphEdit.
	_expect(not ge.show_grid, "step10: GraphEdit.show_grid == false (custom dot grid)")
	_expect(ge.has_method("_draw"), "step10: EvaGraphEdit overrides _draw")
	_expect(ge.snapping_distance == 20, "step10: snapping_distance unchanged (20)")
	_expect(
		theme.get_color("grid_minor", "GraphEdit") == EvaEditorTheme.GRID_MINOR,
		"step10: grid_minor == GRID_MINOR",
	)
	_expect(
		theme.get_color("grid_major", "GraphEdit") == EvaEditorTheme.BORDER_SUBTLE,
		"step10: grid_major == BORDER_SUBTLE",
	)
	_expect(
		EvaGraphEdit.GRID_MAJOR_EVERY == 5 and is_equal_approx(EvaGraphEdit.GRID_DOT_PX, 2.0),
		"step10: 2x2 logical dots, major every 5 steps",
	)

	# 2. Dot geometry at 100 %: 0..200 px view shows majors at 0/100/200 on both axes.
	var pts: Array[PackedVector2Array] = EvaGraphEdit.grid_dot_points(
		Vector2.ZERO,
		Vector2(200, 200),
		1.0,
		20.0,
		1.0,
		Vector2.ZERO,
	)
	var minor_n: int = pts[0].size() / 2
	var major_n: int = pts[1].size() / 2
	_expect(major_n == 9, "step10: 100%% zoom 200x200 has 3x3 major dots (got %d)" % major_n)
	_expect(minor_n == 121 - 9, "step10: 100%% zoom has 112 minor dots (got %d)" % minor_n)
	var first_major_ok: bool = (
		pts[1].size() >= 2 and pts[1][0].is_equal_approx(Vector2(-1, 0))
		and pts[1][1].is_equal_approx(Vector2(1, 0))
	)
	_expect(first_major_ok, "step10: dot is a 2 px segment centred on the grid point")
	# 2x UI scale: dots stay 2 logical px (= 4 device px), positions snap to device pixels.
	var pts2: Array[PackedVector2Array] = EvaGraphEdit.grid_dot_points(
		Vector2(3.3, 0),
		Vector2(200, 200),
		1.0,
		20.0,
		2.0,
		Vector2.ZERO,
	)
	var snapped_ok: bool = pts2[1].size() >= 2
	for v: Vector2 in pts2[1]:
		if not is_equal_approx(fmod(v.x * 2.0, 1.0), 0.0):
			snapped_ok = false
	_expect(snapped_ok, "step10: dot edges snap to whole device pixels at 2x")
	# Minor dots hide below a 12 px screen step (40 %: 8 px), majors stay (40 px).
	var pts40: Array[PackedVector2Array] = EvaGraphEdit.grid_dot_points(
		Vector2.ZERO,
		Vector2(400, 400),
		0.4,
		20.0,
		1.0,
		Vector2.ZERO,
	)
	_expect(
		pts40[0].is_empty() and pts40[1].size() / 2 == 121,
		"step10: 40%% zoom hides minor dots and keeps 11x11 majors",
	)
	var pts_far: Array[PackedVector2Array] = EvaGraphEdit.grid_dot_points(
		Vector2.ZERO,
		Vector2(400, 400),
		0.1,
		20.0,
		1.0,
		Vector2.ZERO,
	)
	_expect(
		pts_far[0].is_empty() and pts_far[1].is_empty(),
		"step10: 10%% zoom draws no dots (major step < 12 px)",
	)
	var pts_neg: Array[PackedVector2Array] = EvaGraphEdit.grid_dot_points(
		Vector2(-150, -150),
		Vector2(150, 150),
		1.0,
		20.0,
		1.0,
		Vector2.ZERO,
	)
	_expect(
		pts_neg[1].size() / 2 == 4,
		"step10: negative scroll offsets keep majors on multiples of 5 steps",
	)

	# QA Pass 4 B-03: fractional UI scale. The grid must size and snap dots in device pixels of
	# the real window content scale; every pan step then gives the same whole-pixel dot.
	# Headless stretches the root to an emulated viewport, so compare against the 1x scale.
	var orig_csf: float = root.content_scale_factor
	root.content_scale_factor = 1.0
	await process_frame
	var base_scale: float = ge.grid_device_transform().get_scale().x
	for ui_scale: float in [1.0, 1.25, 1.5, 2.0]:
		root.content_scale_factor = ui_scale
		await process_frame
		var dev_scale: float = ge.grid_device_transform().get_scale().x
		_expect(
			is_equal_approx(dev_scale, base_scale * ui_scale)
			and is_equal_approx(dev_scale, root.get_final_transform().get_scale().x),
			"B-03 grid: device scale %.3f follows UI scale %.2f (1x: %.3f)"
			% [dev_scale, ui_scale, base_scale],
		)
		_expect_grid_dots_stable(ui_scale, Vector2(233.0, 44.0) * ui_scale)
		_expect_grid_dots_stable(ui_scale, Vector2(261.5, 44.25))
	root.content_scale_factor = orig_csf
	await process_frame

	# 3. Scrollbars (§9, §0.1 C3): no track, 8 px hit, 4 px painted grabber, SCROLL_GRABBER.
	for bar_type: String in ["VScrollBar", "HScrollBar"]:
		var vertical: bool = bar_type == "VScrollBar"
		var track: StyleBox = theme.get_stylebox("scroll", bar_type)
		_expect(track is StyleBoxEmpty, "step10: %s has no painted track" % bar_type)
		var grab: StyleBoxFlat = theme.get_stylebox("grabber", bar_type) as StyleBoxFlat
		_expect(grab != null, "step10: %s grabber is StyleBoxFlat" % bar_type)
		if grab == null:
			continue
		var thick: float = (grab.get_minimum_size().x if vertical else grab.get_minimum_size().y)
		var cut: int = (
			grab.border_width_left + grab.border_width_right
			if vertical
			else grab.border_width_top + grab.border_width_bottom
		)
		_expect(
			is_equal_approx(thick, 8.0) and cut == 4 and grab.border_color.a == 0.0,
			"step10: %s grabber hit 8 px, painted 4 px (thick=%s, cut=%d)" % [bar_type, thick, cut],
		)
		_expect(
			grab.bg_color == EvaEditorTheme.SCROLL_GRABBER and grab.get_corner_radius(0) == 0,
			"step10: %s grabber idle SCROLL_GRABBER, radius 0" % bar_type,
		)
		var hi: StyleBoxFlat = theme.get_stylebox("grabber_highlight", bar_type) as StyleBoxFlat
		var drag: StyleBoxFlat = theme.get_stylebox("grabber_pressed", bar_type) as StyleBoxFlat
		_expect(
			hi != null and drag != null and hi.bg_color == EvaEditorTheme.SCROLL_GRABBER_HOVER
			and drag.bg_color == EvaEditorTheme.ACCENT,
			"step10: %s grabber hover TEXT_MUTED, drag ACCENT" % bar_type,
		)

	ed.queue_free()
	await process_frame


func _test_step11_incompatible_port_and_toggle_hover(packed: PackedScene) -> void:
	var ed: EditorMain = await _spawn_editor(packed, "step11.cfg")
	var ge: EvaGraphEdit = ed.get_graph_edit()
	var proj: StoryProject = StoryProject.new()
	proj.project_name = "Incompatible Test"
	var ep: EpisodeDef = EpisodeDef.new()
	ep.id = "ep_bad"
	ep.title = "Bad"
	var n_start: NodeDef = NodeDef.new()
	n_start.id = "start"
	n_start.node_type = NodeDef.TYPE_START
	n_start.position = Vector2(60.0, 60.0)
	var n_s1: NodeDef = NodeDef.new()
	n_s1.id = "s1"
	n_s1.node_type = NodeDef.TYPE_SPEECH
	n_s1.position = Vector2(60.0, 300.0)
	n_s1.text_en = "Line"
	var n_choice: NodeDef = NodeDef.new()
	n_choice.id = "c1"
	n_choice.node_type = NodeDef.TYPE_CHOICE
	n_choice.position = Vector2(420.0, 60.0)
	n_choice.choices = [
		{ "id": "opt_a", "text_en": "Option A" },
		{ "id": "opt_b", "text_en": "Option B" },
	]
	ep.nodes = [n_start, n_s1, n_choice]
	var _c0: bool = ep.add_connection("start", 0, "c1", 0)
	proj.episodes = [ep]
	ed.load_project(proj, "")
	ge.zoom = 1.0
	ge.scroll_offset = Vector2.ZERO
	await process_frame
	await process_frame
	var gn_s1: EvaGraphNode = _find_graph_node(ge, "s1")
	var gn_c1: EvaGraphNode = _find_graph_node(ge, "c1")
	_expect(gn_s1 != null and gn_c1 != null, "step11: fixture nodes exist")
	if gn_s1 == null or gn_c1 == null:
		ed.queue_free()
		await process_frame
		return
	var links_before: int = ge.get_connection_list().size()
	var gpos: Vector2 = ge.get_global_rect().position
	var c1_out0: Vector2 = gpos + gn_c1.position + gn_c1.get_output_port_position(0)
	var c1_out1: Vector2 = gpos + gn_c1.position + gn_c1.get_output_port_position(1)
	var c1_in0: Vector2 = gpos + gn_c1.position + gn_c1.get_input_port_position(0)
	var s1_out0: Vector2 = gpos + gn_s1.position + gn_s1.get_output_port_position(0)
	var s1_in0: Vector2 = gpos + gn_s1.position + gn_s1.get_input_port_position(0)

	_push_motion(c1_out0, 0)
	_push_button(c1_out0, true)
	await process_frame
	_expect(gn_c1.is_port_hot(false, 0), "step11: Choice output 0 is the hot drag source")
	# Over a sibling output of the same Choice: invalid, not hot.
	_push_motion(c1_out1, MOUSE_BUTTON_MASK_LEFT)
	await process_frame
	_expect(
		gn_c1.is_port_invalid(false, 1) and not gn_c1.is_port_hot(false, 1),
		"step11: dragging Choice output over its other output marks it invalid",
	)
	# Over another node's output: invalid; the previous target is cleared.
	_push_motion(s1_out0, MOUSE_BUTTON_MASK_LEFT)
	await process_frame
	_expect(
		gn_s1.is_port_invalid(false, 0) and not gn_c1.is_port_invalid(false, 1),
		"step11: dragging over another node's output marks only that output invalid",
	)
	# Over the Choice's own input: the existing self-loop check fails -> invalid.
	_push_motion(c1_in0, MOUSE_BUTTON_MASK_LEFT)
	await process_frame
	_expect(
		gn_c1.is_port_invalid(true, 0) and not gn_c1.is_port_hot(true, 0),
		"step11: own input (self-loop) is invalid via _is_node_hover_valid",
	)
	# Over a compatible input elsewhere: hot, not invalid.
	_push_motion(s1_in0, MOUSE_BUTTON_MASK_LEFT)
	await process_frame
	_expect(
		gn_s1.is_port_hot(true, 0) and not gn_s1.is_port_invalid(true, 0),
		"step11: compatible input stays hot (valid drop target)",
	)
	# Drop over the incompatible output: nothing is connected, marks are cleared.
	_push_motion(s1_out0, MOUSE_BUTTON_MASK_LEFT)
	await process_frame
	_push_button(s1_out0, false)
	await process_frame
	_expect(
		ge.get_connection_list().size() == links_before,
		"step11: drop on an incompatible output does nothing (links %d -> %d)"
		% [links_before, ge.get_connection_list().size()],
	)
	_expect(
		not gn_s1.is_port_invalid(false, 0) and not gn_c1.is_port_hot(false, 0),
		"step11: invalid and hot marks cleared after the drop",
	)

	# Toggle hover (§4.1): hover icons exist and swap in only while hovered and enabled.
	var theme: Theme = ed.theme
	for type_name: String in ["CheckButton", "CheckBox"]:
		var on_hover: Texture2D = theme.get_icon(EvaEditorTheme.ICON_CHECKED_HOVER, type_name)
		var off_hover: Texture2D = theme.get_icon(EvaEditorTheme.ICON_UNCHECKED_HOVER, type_name)
		_expect(
			on_hover != null and off_hover != null
			and on_hover != theme.get_icon("checked", type_name)
			and off_hover.get_size() == theme.get_icon("unchecked", type_name).get_size(),
			"step11: %s has same-size hover icons" % type_name,
		)
	_expect(
		theme.get_constant("icon_max_width", "CheckButton") == 0
		and theme.get_constant("icon_max_width", "CheckBox") == 0,
		"step11: toggle / checkbox icons are not squeezed by Button.icon_max_width",
	)
	var off_img: Image = EvaEditorTheme.make_toggle_icon(false, false, 1.0, true).get_image()
	var on_img: Image = EvaEditorTheme.make_toggle_icon(true, false, 1.0, true).get_image()
	_expect(
		off_img.get_pixel(0, 0).is_equal_approx(EvaEditorTheme.TEXT_MUTED)
		and off_img.get_pixel(5, 10).is_equal_approx(EvaEditorTheme.TEXT_PRIMARY),
		"step11: toggle off-hover border text2, knob primary",
	)
	_expect(
		on_img.get_pixel(0, 0).is_equal_approx(EvaEditorTheme.ACCENT_HOVER)
		and on_img.get_pixel(3, 3).is_equal_approx(EvaEditorTheme.ACCENT_FILL_HOVER),
		"step11: toggle on-hover border ACCENT_HOVER, fill ACCENT_FILL_HOVER",
	)
	var sw: CheckButton = CheckButton.new()
	ed.add_child(sw)
	EvaEditorTheme.enable_toggle_hover(sw)
	sw.mouse_entered.emit()
	_expect(
		sw.get_theme_icon("unchecked")
		== theme.get_icon(EvaEditorTheme.ICON_UNCHECKED_HOVER, "CheckButton"),
		"step11: hovered toggle draws the hover icon",
	)
	sw.mouse_exited.emit()
	_expect(
		sw.get_theme_icon("unchecked") == theme.get_icon("unchecked", "CheckButton"),
		"step11: toggle icon restored after hover",
	)
	sw.disabled = true
	sw.mouse_entered.emit()
	_expect(not sw.has_theme_icon_override("unchecked"), "step11: disabled toggle ignores hover")
	sw.queue_free()

	# QA Pass 4 B-02: the editor redraws toggle / checkbox bitmaps for the live UI scale, and a
	# toggle hovered while the scale changes swaps its hover icon for the rebuilt one.
	var mcp_sw: CheckButton = (
		ed.get_settings_dialog().find_child("McpServerToggle", true, false) as CheckButton
	)
	mcp_sw.mouse_entered.emit()
	for ui_scale: float in [1.5, 2.0, 1.25, 1.0]:
		ed.apply_toggle_icon_scale(ui_scale)
		await process_frame
		var want: Vector2i = Vector2i(roundi(36.0 * ui_scale), roundi(20.0 * ui_scale))
		var t_off: Texture2D = ed.theme.get_icon("unchecked", "CheckButton")
		var t_box: Texture2D = ed.theme.get_icon("checked", "CheckBox")
		var hover_tex: Texture2D = mcp_sw.get_theme_icon("unchecked")
		var box_px: int = roundi(16.0 * ui_scale)
		_expect(
			t_off.get_image().get_size() == want and t_off.get_size() == Vector2(36, 20)
			and t_box.get_image().get_size() == Vector2i(box_px, box_px)
			and t_box.get_size() == Vector2(16, 16),
			"B-02: toggle %s / checkbox %d px bitmaps at UI scale %.2f (got %s / %s)"
			% [want, box_px, ui_scale, t_off.get_image().get_size(), t_box.get_image().get_size()],
		)
		_expect(
			hover_tex == ed.theme.get_icon(EvaEditorTheme.ICON_UNCHECKED_HOVER, "CheckButton")
			and hover_tex.get_image().get_size() == want,
			"B-02: hovered toggle shows the rebuilt hover icon at UI scale %.2f" % ui_scale,
		)
	mcp_sw.mouse_exited.emit()
	_expect(
		mcp_sw.get_theme_icon("unchecked") == ed.theme.get_icon("unchecked", "CheckButton"),
		"B-02: toggle returns to the current-scale icon after hover",
	)

	ed.queue_free()
	await process_frame


func _push_motion(vp_pos: Vector2, mask: int) -> void:
	var mm: InputEventMouseMotion = InputEventMouseMotion.new()
	mm.position = vp_pos
	mm.global_position = vp_pos
	mm.button_mask = mask
	root.push_input(mm, true)


func _push_button(vp_pos: Vector2, pressed: bool) -> void:
	var ev: InputEventMouseButton = InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	ev.pressed = pressed
	ev.position = vp_pos
	ev.global_position = vp_pos
	root.push_input(ev, true)


func _collect_small_labels(node: Node, min_px: int, offenders: Array[String]) -> void:
	if node is Label:
		var lbl: Label = node as Label
		var fsz: int = lbl.get_theme_font_size("font_size")
		if fsz < min_px:
			offenders.append("%s(sz=%d,txt='%s')" % [String(lbl.name), fsz, lbl.text.left(20)])
	for child: Node in node.get_children():
		_collect_small_labels(child, min_px, offenders)


func _inspect_labels_recursive(node: Node, visitor: Callable) -> void:
	if node is Label:
		visitor.call(node as Label)
	for child: Node in node.get_children():
		_inspect_labels_recursive(child, visitor)


func _check_resolved_glyphs(node: Node, missing: Array[String]) -> void:
	if node is Label:
		var lbl: Label = node as Label
		_scan_font_glyphs(lbl.text, lbl.get_theme_font("font"), missing)
	elif node is Button:
		var btn: Button = node as Button
		_scan_font_glyphs(btn.text, btn.get_theme_font("font"), missing)
	elif node is TabContainer:
		var tc: TabContainer = node as TabContainer
		var f: Font = tc.get_theme_font("font")
		for i: int in range(tc.get_tab_count()):
			_scan_font_glyphs(tc.get_tab_title(i), f, missing)
	elif node is GraphNode:
		var gn: GraphNode = node as GraphNode
		_scan_font_glyphs(gn.title, gn.get_theme_font("title_font"), missing)
	for child: Node in node.get_children():
		_check_resolved_glyphs(child, missing)


func _scan_font_glyphs(text: String, font: Font, missing: Array[String]) -> void:
	if font == null:
		return
	for i: int in range(text.length()):
		var ch: String = text[i]
		var code: int = ch.unicode_at(0)
		if code <= 32:
			continue
		if not font.has_char(code):
			var desc: String = "'%s'(U+%04X)" % [ch, code]
			if not missing.has(desc):
				missing.append(desc)


func _collect_border_strong_on_raised(root_node: Node) -> Array[String]:
	var violations: Array[String] = []
	_walk_border_strong(root_node, violations)
	return violations


func _walk_border_strong(node: Node, violations: Array[String]) -> void:
	if node is Control:
		var ctrl: Control = node as Control
		var sb_name: StringName = _resting_stylebox_name(ctrl)
		if not sb_name.is_empty():
			var sb: StyleBox = ctrl.get_theme_stylebox(sb_name)
			if sb is StyleBoxFlat:
				var flat: StyleBoxFlat = sb as StyleBoxFlat
				var has_border: bool = (
					flat.border_width_left > 0 or flat.border_width_right > 0
					or flat.border_width_top > 0 or flat.border_width_bottom > 0
				)
				if has_border and flat.border_color == EvaEditorTheme.BORDER_STRONG:
					var behind: Color = _nearest_painted_surface(ctrl)
					if behind == EvaEditorTheme.SURFACE_RAISED:
						violations.append("%s (%s)" % [String(ctrl.name), ctrl.get_class()])
	for child: Node in node.get_children():
		_walk_border_strong(child, violations)


func _resting_stylebox_name(ctrl: Control) -> StringName:
	if ctrl is LineEdit or ctrl is TextEdit:
		return &"normal"
	if ctrl is OptionButton or ctrl is MenuButton or ctrl is Button:
		return &"normal"
	if ctrl is PanelContainer or ctrl is Panel:
		return &"panel"
	return &""


func _nearest_painted_surface(ctrl: Control) -> Color:
	var child_ref: Node = ctrl
	var cur: Node = ctrl.get_parent()
	while cur != null:
		if cur is ColorRect:
			var cr: ColorRect = cur as ColorRect
			if cr.color.a > 0.01:
				return cr.color
		elif cur is TabContainer:
			var tc: TabContainer = cur as TabContainer
			var sb_key: StringName = (
				&"tabbar_background" if child_ref == tc.get_tab_bar() else &"panel"
			)
			var sb: StyleBox = tc.get_theme_stylebox(sb_key)
			if sb is StyleBoxFlat:
				var flat: StyleBoxFlat = sb as StyleBoxFlat
				if flat.draw_center and flat.bg_color.a > 0.01:
					return flat.bg_color
		elif cur is GraphNode:
			var gn: GraphNode = cur as GraphNode
			var sb_key: StringName = (
				&"titlebar" if child_ref == gn.get_titlebar_hbox() else &"panel"
			)
			var sb: StyleBox = gn.get_theme_stylebox(sb_key)
			if sb is StyleBoxFlat:
				var flat: StyleBoxFlat = sb as StyleBoxFlat
				if flat.draw_center and flat.bg_color.a > 0.01:
					return flat.bg_color
		elif cur is PanelContainer or cur is Panel or cur is GraphEdit:
			var sb: StyleBox = (cur as Control).get_theme_stylebox("panel")
			if sb is StyleBoxFlat:
				var flat: StyleBoxFlat = sb as StyleBoxFlat
				if flat.draw_center and flat.bg_color.a > 0.01:
					return flat.bg_color
		elif cur is AcceptDialog:
			var dlg: AcceptDialog = cur as AcceptDialog
			var sb: StyleBox = dlg.get_theme_stylebox("panel")
			if sb is StyleBoxFlat:
				var flat: StyleBoxFlat = sb as StyleBoxFlat
				if flat.draw_center and flat.bg_color.a > 0.01:
					return flat.bg_color
		# Check for a full-rect Background ColorRect placed as an earlier sibling of child_ref.
		if cur is Control:
			for sib: Node in cur.get_children():
				if sib == child_ref:
					break
				if sib is ColorRect and sib.name == "Background":
					var bg: ColorRect = sib as ColorRect
					if bg.color.a > 0.01:
						return bg.color
		child_ref = cur
		cur = cur.get_parent()
	return Color.TRANSPARENT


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
