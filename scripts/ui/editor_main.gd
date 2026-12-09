class_name EditorMain
extends Control

const APP_VERSION: String = "0.3.0"
const SAMPLE_PROJECT_PATH: String = "res://samples/demo_story.story.json"
const INSPECTOR_COALESCE_MSEC: int = 800

var _project: StoryProject = null
var _current_file_path: String = ""
var _active_episode_id: String = ""
var _selected_node_id: String = ""
var _sim_active_episode_id: String = ""
var _sim_active_node_id: String = ""
var _graph_nodes: Dictionary[String, EvaGraphNode] = { }
var _node_id_to_graph_name: Dictionary[String, String] = { }
var _graph_name_to_node_id: Dictionary[String, String] = { }
var _next_graph_name_counter: int = 0

var _history: EvaProjectHistory = EvaProjectHistory.new()
var _is_restoring_history: bool = false
var _pending_mutation_label: String = ""
var _last_inspector_edit_node: String = ""
var _last_inspector_edit_msec: int = 0

var _mcp_server: EvaMcpHttpServer = null
var _mcp_router: EvaMcpRouter = null
var _mcp_port: int = EvaMcpHttpServer.DEFAULT_PORT

var _camera_tween: Tween = null
var _layout_tween: Tween = null

var _status_label: Label = null
var _lang_opt: OptionButton = null
var _btn_undo: Button = null
var _btn_redo: Button = null
var _btn_mcp_toggle: Button = null
var _outer_split: HSplitContainer = null
var _inner_split: HSplitContainer = null
var _left_panel: LeftBrowserPanel = null
var _graph_edit: EvaGraphEdit = null
var _right_tabs: TabContainer = null
var _inspector_panel: NodeInspectorPanel = null
var _simulator_panel: SimulatorPanel = null

var _open_dialog: FileDialog = null
var _save_dialog: FileDialog = null
var _import_csv_dialog: FileDialog = null
var _export_dir_dialog: FileDialog = null
var _export_voice_job_dialog: FileDialog = null
var _import_voice_pack_dialog: FileDialog = null


func _ready() -> void:
	theme = EvaEditorTheme.build_theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_layout()
	_build_dialogs()
	_init_mcp_subsystem()
	var _cr: int = resized.connect(_update_responsive_splits)
	_update_responsive_splits()

	if FileAccess.file_exists(SAMPLE_PROJECT_PATH):
		var _loaded: bool = load_sample_project()
	else:
		load_project(StoryProject.create_starter("New Story"), "")

	var cli_mcp_port: int = _parse_cli_mcp_port()
	if cli_mcp_port > 0:
		var _started: bool = start_mcp_server(cli_mcp_port)


func _exit_tree() -> void:
	if _mcp_server != null:
		_mcp_server.stop()
	_kill_tween(_camera_tween)
	_camera_tween = null
	_kill_tween(_layout_tween)
	_layout_tween = null


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key_ev: InputEventKey = event as InputEventKey
	if not key_ev.pressed or key_ev.echo:
		return
	if not (key_ev.ctrl_pressed or key_ev.meta_pressed):
		return

	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var focus_owner: Control = vp.gui_get_focus_owner()
	if focus_owner is LineEdit or focus_owner is TextEdit:
		return

	if key_ev.keycode == KEY_Z:
		if key_ev.shift_pressed:
			var _ok_r: bool = redo_last_action()
		else:
			var _ok_u: bool = undo_last_action()
		vp.set_input_as_handled()
	elif key_ev.keycode == KEY_Y:
		var _ok_y: bool = redo_last_action()
		vp.set_input_as_handled()


func get_project() -> StoryProject:
	return _project


func get_selected_node_id() -> String:
	return _selected_node_id


func get_active_episode_id() -> String:
	return _active_episode_id


func get_current_file_path() -> String:
	return _current_file_path


func set_current_file_path(path: String) -> void:
	_current_file_path = path


func get_graph_edit() -> EvaGraphEdit:
	return _graph_edit


func get_graph_node_count() -> int:
	return _graph_nodes.size()


func get_graph_node(node_id: String) -> EvaGraphNode:
	if _graph_nodes.has(node_id):
		return _graph_nodes[node_id]
	return null


func get_simulator_panel() -> SimulatorPanel:
	return _simulator_panel


func get_left_panel() -> LeftBrowserPanel:
	return _left_panel


func get_inspector_panel() -> NodeInspectorPanel:
	return _inspector_panel


func get_right_tabs() -> TabContainer:
	return _right_tabs


func get_history() -> EvaProjectHistory:
	return _history


func get_mcp_server() -> EvaMcpHttpServer:
	return _mcp_server


func get_mcp_router() -> EvaMcpRouter:
	return _mcp_router


func is_mcp_running() -> bool:
	return _mcp_server != null and _mcp_server.is_running()


func get_mcp_port() -> int:
	return _mcp_server.get_port() if _mcp_server != null else _mcp_port


func get_status_text() -> String:
	return _status_label.text if _status_label != null else ""


func set_status_message(msg: String) -> void:
	_set_status(msg)


func apply_layout_for_size(viewport_size: Vector2) -> void:
	size = viewport_size
	_update_responsive_splits()


func start_mcp_server(port: int = EvaMcpHttpServer.DEFAULT_PORT) -> bool:
	if _mcp_server == null:
		_init_mcp_subsystem()
	var err: Error = _mcp_server.start(port)
	if err != OK:
		_update_mcp_button()
		_set_status("Не удалось запустить MCP на 127.0.0.1:%d (err=%d)" % [port, err])
		return false
	_mcp_port = port
	_update_mcp_button()
	_set_status("Локальный MCP запущен: http://127.0.0.1:%d/mcp" % port)
	return true


func stop_mcp_server() -> void:
	if _mcp_server != null:
		_mcp_server.stop()
	_update_mcp_button()
	_set_status("Локальный MCP остановлен.")


func can_undo() -> bool:
	return _history.can_undo()


func can_redo() -> bool:
	return _history.can_redo()


func push_history_checkpoint(label: String) -> void:
	if _is_restoring_history or _project == null:
		return
	_last_inspector_edit_node = ""
	_last_inspector_edit_msec = 0
	_history.push(_capture_snapshot(label))
	_update_history_buttons()


func undo_last_action() -> bool:
	if not _history.can_undo():
		return false
	var undone_label: String = _history.get_undo_label()
	var snap: Dictionary = _history.undo()
	_restore_snapshot(snap)
	_set_status(
		"Отменено: %s" % undone_label if not undone_label.is_empty() else "Действие отменено."
	)
	return true


func redo_last_action() -> bool:
	if not _history.can_redo():
		return false
	var redone_label: String = _history.get_redo_label()
	var snap: Dictionary = _history.redo()
	_restore_snapshot(snap)
	_set_status(
		"Повторено: %s" % redone_label if not redone_label.is_empty() else "Действие повторено."
	)
	return true


func load_sample_project() -> bool:
	var proj: StoryProject = StoryProject.load_from_file(SAMPLE_PROJECT_PATH)
	if proj == null:
		_set_status("Не удалось загрузить пример: %s" % SAMPLE_PROJECT_PATH)
		return false
	load_project(proj, SAMPLE_PROJECT_PATH)
	_set_status("Открыт пример: %s" % proj.project_name)
	return true


func load_project(project: StoryProject, file_path: String) -> void:
	_project = project
	_current_file_path = file_path
	_selected_node_id = ""
	_sim_active_episode_id = ""
	_sim_active_node_id = ""
	if _project != null and not _project.episodes.is_empty():
		_active_episode_id = _project.episodes[0].id
	else:
		_active_episode_id = ""

	_left_panel.bind_project(_project, _active_episode_id)
	_simulator_panel.set_active_episode(_active_episode_id)
	_simulator_panel.bind_project(_project)
	_rebuild_graph()
	_inspector_panel.inspect_node(_project, _get_active_episode(), null)
	var _issues: Array[Dictionary] = run_validation(false)
	if not _is_restoring_history and _project != null:
		_last_inspector_edit_node = ""
		_last_inspector_edit_msec = 0
		_history.reset(_capture_snapshot("Загрузка проекта"))
		_update_history_buttons()


func switch_active_episode(episode_id: String) -> bool:
	if _project == null or not _project.has_episode(episode_id):
		return false
	if _active_episode_id == episode_id:
		return true
	_active_episode_id = episode_id
	_selected_node_id = ""
	_left_panel.set_active_episode(episode_id)
	_simulator_panel.set_active_episode(episode_id)
	_rebuild_graph()
	_inspector_panel.inspect_node(_project, _get_active_episode(), null)
	return true


func run_validation(switch_tab: bool = true) -> Array[Dictionary]:
	var issues: Array[Dictionary] = EvaGraphValidator.validate_project(_project)
	_left_panel.set_issues(issues)
	var errs: int = EvaGraphValidator.count_by_severity(issues, EvaGraphValidator.SEVERITY_ERROR)
	var warns: int = EvaGraphValidator.count_by_severity(issues, EvaGraphValidator.SEVERITY_WARNING)
	_set_status("Проверка: ошибок %d, предупреждений %d" % [errs, warns])
	if switch_tab:
		_left_panel.show_issues_tab()
	return issues


func export_scenario_to(target_dir: String) -> Dictionary:
	var issues: Array[Dictionary] = run_validation(false)
	var errs: int = EvaGraphValidator.count_by_severity(issues, EvaGraphValidator.SEVERITY_ERROR)
	var res: Dictionary = ScenarioExporter.export_to_dir(_project, target_dir)
	if EvaJsonUtil.get_bool(res, "ok", false):
		var files_arr: Array[String] = EvaJsonUtil.get_str_array(res, "files")
		if errs > 0:
			_left_panel.show_issues_tab()
			_set_status(
				"Экспорт завершён с предупреждением (%d ошибок валидации, %d файлов): %s"
				% [errs, files_arr.size(), target_dir]
			)
		else:
			_set_status("Экспорт завершён (%d файлов): %s" % [files_arr.size(), target_dir])
	else:
		_set_status("Ошибка экспорта: %s" % EvaJsonUtil.get_str(res, "error", "неизвестно"))
	return res


func export_voice_job_to(output_path: String, options: Dictionary = { }) -> Dictionary:
	var res: Dictionary = EvaVoiceJobExporter.export_to_file(_project, output_path, options)
	if EvaJsonUtil.get_bool(res, "ok", false):
		_set_status(
			"Voice Job экспортирован (%d ассетов): %s"
			% [
				EvaJsonUtil.get_int(res, "asset_count", 0),
				EvaJsonUtil.get_str(res, "path", output_path),
			]
		)
	else:
		_set_status(
			"Ошибка экспорта Voice Job: %s" % EvaJsonUtil.get_str(res, "error", "неизвестно")
		)
	return res


func import_voice_pack_from(zip_path: String, extract_dir: String = "") -> Dictionary:
	var target_dir: String = extract_dir
	if target_dir.is_empty():
		var stem: String = zip_path.get_file().get_basename()
		if stem.is_empty():
			stem = "voice_pack"
		if not _current_file_path.is_empty() and not _current_file_path.begins_with("res://"):
			target_dir = _current_file_path.get_base_dir().path_join("voice_packs").path_join(stem)
		else:
			target_dir = "user://voice_packs/%s" % stem

	var res: Dictionary = EvaVoicePackImporter.import_voice_pack(zip_path, _project, target_dir)
	if EvaJsonUtil.get_bool(res, "ok", false):
		_reset_live_simulation()
		_rebuild_graph()
		var ep: EpisodeDef = _get_active_episode()
		var nd: NodeDef = ep.get_node_by_id(_selected_node_id) if ep != null else null
		_inspector_panel.inspect_node(_project, ep, nd)
		push_history_checkpoint("Импорт Voice Pack")
		_set_status(
			"Voice Pack импортирован (%s): привязано %d/%d клипов"
			% [
				EvaJsonUtil.get_str(res, "locale", "default"),
				EvaJsonUtil.get_int(res, "bound_count", 0),
				EvaJsonUtil.get_int(res, "extracted_count", 0),
			]
		)
	else:
		_set_status("Ошибка Voice Pack: %s" % EvaJsonUtil.get_str(res, "error", "неизвестно"))
	return res


func focus_node(episode_id: String, node_id: String) -> void:
	if not episode_id.is_empty() and episode_id != _active_episode_id:
		var _sw: bool = switch_active_episode(episode_id)
	if node_id.is_empty() or not _graph_nodes.has(node_id):
		return
	var gnode: EvaGraphNode = _graph_nodes[node_id]
	if gnode == null:
		return
	_select_graph_node(node_id)
	var center_offset: Vector2 = _calc_focus_offset(gnode)
	_graph_edit.scroll_offset = center_offset


func smooth_focus_node(node_id: String) -> void:
	if node_id.is_empty() or not _graph_nodes.has(node_id):
		return
	var gnode: EvaGraphNode = _graph_nodes[node_id]
	if gnode == null or _graph_edit == null:
		return
	var target_offset: Vector2 = _calc_focus_offset(gnode)
	if not is_inside_tree():
		_graph_edit.scroll_offset = target_offset
		return
	_kill_tween(_camera_tween)
	_camera_tween = _graph_edit.create_tween()
	var _t: PropertyTweener = (
		_camera_tween
		.tween_property(_graph_edit, "scroll_offset", target_offset, 0.32)
		.set_trans(Tween.TRANS_QUAD)
		.set_ease(Tween.EASE_OUT)
	)


func _cancel_layout_tween(snap_to_model: bool) -> void:
	_kill_tween(_layout_tween)
	_layout_tween = null
	var ep: EpisodeDef = _get_active_episode()
	for key_str: String in _graph_nodes.keys():
		var gn: EvaGraphNode = _graph_nodes[key_str]
		if is_instance_valid(gn):
			gn.set_animating_position(false)
			if snap_to_model and ep != null:
				var nd: NodeDef = ep.get_node_by_id(key_str)
				if nd != null:
					gn.position_offset = nd.position


func animate_auto_layout() -> void:
	var ep: EpisodeDef = _get_active_episode()
	if ep == null or _graph_edit == null:
		return
	_cancel_layout_tween(false)
	for nd: NodeDef in ep.nodes:
		if _graph_nodes.has(nd.id):
			_graph_nodes[nd.id].cancel_position_animations()

	if not is_inside_tree():
		for nd: NodeDef in ep.nodes:
			if _graph_nodes.has(nd.id):
				_graph_nodes[nd.id].position_offset = nd.position
		return

	var animated_nodes: Array[EvaGraphNode] = []
	var target_positions: Array[Vector2] = []
	var tw: Tween = create_tween()
	_layout_tween = tw
	var _p: Tween = tw.set_parallel(true)

	for nd: NodeDef in ep.nodes:
		if not _graph_nodes.has(nd.id):
			continue
		var gnode: EvaGraphNode = _graph_nodes[nd.id]
		if gnode == null:
			continue
		gnode.set_animating_position(true)
		animated_nodes.append(gnode)
		target_positions.append(nd.position)
		var _tw: PropertyTweener = (
			tw
			.tween_property(gnode, "position_offset", nd.position, 0.38)
			.set_trans(Tween.TRANS_CUBIC)
			.set_ease(Tween.EASE_OUT)
		)

	var _fin: int = tw.finished.connect(
		func() -> void:
			if _layout_tween != tw:
				return
			_layout_tween = null
			for i: int in range(animated_nodes.size()):
				var gn: EvaGraphNode = animated_nodes[i]
				if is_instance_valid(gn):
					gn.position_offset = target_positions[i]
					gn.set_animating_position(false),
	)


func mcp_refresh_metadata(
	status_msg: String,
	history_label: String,
	should_push_history: bool = true,
) -> void:
	_reset_live_simulation()
	_left_panel.bind_project(_project, _active_episode_id)
	var ep: EpisodeDef = _get_active_episode()
	var nd: NodeDef = ep.get_node_by_id(_selected_node_id) if ep != null else null
	_inspector_panel.inspect_node(_project, ep, nd)
	if should_push_history:
		push_history_checkpoint(history_label)
	_set_status(status_msg)


func mcp_on_node_added(
	episode_id: String,
	node_id: String,
	connect_from_node: String,
	connect_from_port: int,
) -> void:
	_reset_live_simulation()
	var was_different_episode: bool = (episode_id != _active_episode_id)
	if was_different_episode:
		var _sw: bool = switch_active_episode(episode_id)
	else:
		_cancel_layout_tween(true)
		var ep: EpisodeDef = _get_active_episode()
		var nd: NodeDef = ep.get_node_by_id(node_id) if ep != null else null
		if ep != null and nd != null:
			var _gnode: EvaGraphNode = _add_graph_node_visual(nd, ep)
			if not connect_from_node.is_empty():
				_sync_port_connections_visual(ep, connect_from_node, connect_from_port)

	if _graph_nodes.has(node_id):
		var target_gn: EvaGraphNode = _graph_nodes[node_id]
		target_gn.play_entrance_animation()
		target_gn.trigger_mcp_pulse()
		_select_graph_node(node_id)
		smooth_focus_node(node_id)

	_left_panel.refresh_all()
	push_history_checkpoint("MCP: add_node %s" % node_id)
	_set_status("MCP: добавлен узел %s" % node_id)


func mcp_on_node_updated(episode_id: String, node_id: String) -> void:
	_reset_live_simulation()
	if episode_id == _active_episode_id:
		_cancel_layout_tween(true)
		var ep: EpisodeDef = _get_active_episode()
		var nd: NodeDef = ep.get_node_by_id(node_id) if ep != null else null
		if ep != null and nd != null:
			if _graph_nodes.has(node_id):
				var gn: EvaGraphNode = _graph_nodes[node_id]
				gn.cancel_position_animations()
				gn.position_offset = nd.position
				var in_place: bool = gn.update_in_place(nd, _project)
				if not in_place:
					_rebuild_graph()
			else:
				_rebuild_graph()
			if _graph_nodes.has(node_id):
				_graph_nodes[node_id].trigger_mcp_pulse()
				_select_graph_node(node_id)
				smooth_focus_node(node_id)
	_left_panel.refresh_all()
	push_history_checkpoint("MCP: update_node %s" % node_id)
	_set_status("MCP: обновлён узел %s" % node_id)


func mcp_on_node_deleted(episode_id: String, node_id: String) -> void:
	_reset_live_simulation()
	if episode_id == _active_episode_id:
		if _selected_node_id == node_id:
			_selected_node_id = ""
		_rebuild_graph()
		_inspector_panel.inspect_node(_project, _get_active_episode(), null)
	_left_panel.refresh_all()
	push_history_checkpoint("MCP: delete_node %s" % node_id)
	_set_status("MCP: удалён узел %s" % node_id)


func mcp_on_connection_changed(
	episode_id: String,
	from_node: String,
	from_port: int,
	to_node: String,
	to_port: int,
	added: bool,
) -> void:
	_reset_live_simulation()
	if episode_id == _active_episode_id:
		var ep: EpisodeDef = _get_active_episode()
		if ep != null:
			if added:
				_sync_port_connections_visual(ep, from_node, from_port)
				if _graph_nodes.has(from_node):
					_graph_nodes[from_node].trigger_mcp_pulse()
				if _graph_nodes.has(to_node):
					_graph_nodes[to_node].trigger_mcp_pulse()
			else:
				if _node_id_to_graph_name.has(from_node) and _node_id_to_graph_name.has(to_node):
					_graph_edit.disconnect_node(
						StringName(_node_id_to_graph_name[from_node]),
						from_port,
						StringName(_node_id_to_graph_name[to_node]),
						to_port,
					)
	_left_panel.refresh_all()
	var action_lbl: String = "connect" if added else "disconnect"
	push_history_checkpoint("MCP: %s %s -> %s" % [action_lbl, from_node, to_node])
	_set_status(
		"MCP: связь %s -> %s (%s)" % [from_node, to_node, "добавлена" if added else "удалена"]
	)


func mcp_on_auto_layout(episode_id: String, animate: bool) -> void:
	if episode_id == _active_episode_id:
		if animate:
			animate_auto_layout()
		else:
			_rebuild_graph()
	push_history_checkpoint("MCP: auto_layout %s" % episode_id)
	_set_status("MCP: автораскладка %s" % episode_id)


func _init_mcp_subsystem() -> void:
	if _mcp_router == null:
		_mcp_router = EvaMcpRouter.new(self)
	if _mcp_server == null:
		_mcp_server = EvaMcpHttpServer.new()
		_mcp_server.name = "LocalMcpServer"
		_mcp_server.set_router(_mcp_router)
		add_child(_mcp_server)
	_update_mcp_button()


func _parse_cli_mcp_port() -> int:
	var all_args: Array[String] = []
	for a: String in OS.get_cmdline_user_args():
		all_args.append(a)
	for a: String in OS.get_cmdline_args():
		all_args.append(a)

	var i: int = 0
	while i < all_args.size():
		var arg: String = all_args[i]
		if arg == "--mcp-port" and i + 1 < all_args.size():
			var raw: String = all_args[i + 1].strip_edges()
			if raw.is_valid_int():
				var p: int = raw.to_int()
				if p >= 1 and p <= 65535:
					return p
			i += 2
			continue
		if arg.begins_with("--mcp-port="):
			var raw: String = arg.substr(11).strip_edges()
			if raw.is_valid_int():
				var p: int = raw.to_int()
				if p >= 1 and p <= 65535:
					return p
		i += 1
	return 0


func _build_layout() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = EvaEditorTheme.BG_DARK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_vbox.add_theme_constant_override("separation", 4)
	add_child(root_vbox)

	# 1. Top Toolbar (wrapping HFlowContainer so it fits 1280x720 cleanly)
	var top_panel: PanelContainer = PanelContainer.new()
	var top_bar: HFlowContainer = HFlowContainer.new()
	top_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_theme_constant_override("h_separation", 6)
	top_bar.add_theme_constant_override("v_separation", 4)
	top_panel.add_child(top_bar)
	root_vbox.add_child(top_panel)

	_add_toolbar_button(top_bar, "Новый", _on_new_project)
	_add_toolbar_button(
		top_bar,
		"Открыть",
		func() -> void:
			_open_dialog.popup_centered_ratio(0.6),
	)
	_add_toolbar_button(top_bar, "Сохранить", _on_save_pressed)
	_btn_undo = _create_toolbar_button(top_bar, "« Отм.", _on_undo_pressed)
	_btn_undo.tooltip_text = "Отменить (Ctrl+Z)"
	_btn_redo = _create_toolbar_button(top_bar, "Повт. »", _on_redo_pressed)
	_btn_redo.tooltip_text = "Повторить (Ctrl+Shift+Z / Ctrl+Y)"
	_update_history_buttons()

	_add_toolbar_button(
		top_bar,
		"Открыть демо",
		func() -> void:
			var _ok: bool = load_sample_project(),
	)
	_add_toolbar_button(
		top_bar,
		"Импорт CSV",
		func() -> void:
			_import_csv_dialog.popup_centered_ratio(0.6),
	)
	_add_toolbar_button(
		top_bar,
		"Проверить",
		func() -> void:
			var _i: Array[Dictionary] = run_validation(true),
	)
	_add_toolbar_button(top_bar, "Симулятор", _on_open_simulator_pressed)
	_add_toolbar_button(
		top_bar,
		"Экспорт scenario/",
		func() -> void:
			_export_dir_dialog.popup_centered_ratio(0.6),
	)
	_add_toolbar_button(
		top_bar,
		"Voice Job »",
		func() -> void:
			_export_voice_job_dialog.popup_centered_ratio(0.6),
	)
	_add_toolbar_button(
		top_bar,
		"« Voice Pack",
		func() -> void:
			_import_voice_pack_dialog.popup_centered_ratio(0.6),
	)
	_btn_mcp_toggle = _create_toolbar_button(top_bar, "MCP: OFF", _on_mcp_toggle_pressed)
	_btn_mcp_toggle.tooltip_text = "Включить/выключить локальный MCP-сервер (127.0.0.1)"

	var lang_lbl: Label = Label.new()
	lang_lbl.text = "Язык:"
	top_bar.add_child(lang_lbl)

	_lang_opt = OptionButton.new()
	_lang_opt.focus_mode = Control.FOCUS_NONE
	_lang_opt.add_item("RU")
	_lang_opt.add_item("EN")
	var _clang: int = _lang_opt.item_selected.connect(_on_language_selected)
	top_bar.add_child(_lang_opt)

	_status_label = Label.new()
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_label.custom_minimum_size = Vector2(180.0, 0.0)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status_label.clip_text = true
	_status_label.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	_status_label.text = "Eva Creator v%s" % APP_VERSION
	top_bar.add_child(_status_label)

	# 2. Main 3-column workspace
	_outer_split = HSplitContainer.new()
	_outer_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_outer_split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(_outer_split)

	_left_panel = LeftBrowserPanel.new()
	var _cep: int = _left_panel.episode_selected.connect(_on_episode_selected)
	var _cren: int = _left_panel.episode_renamed.connect(_on_episode_renamed)
	var _cmut: int = _left_panel.project_mutated.connect(_on_project_mutated)
	var _ciss: int = _left_panel.issue_selected.connect(focus_node)
	var _cmsg: int = _left_panel.status_message.connect(_set_status)
	_outer_split.add_child(_left_panel)

	_inner_split = HSplitContainer.new()
	_inner_split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inner_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_outer_split.add_child(_inner_split)

	# Center column: Wrapping quick-add bar + GraphEdit
	var center_vbox: VBoxContainer = VBoxContainer.new()
	center_vbox.custom_minimum_size = Vector2(320.0, 0.0)
	center_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_vbox.add_theme_constant_override("separation", 4)
	_inner_split.add_child(center_vbox)

	var add_bar_panel: PanelContainer = PanelContainer.new()
	var add_bar: HFlowContainer = HFlowContainer.new()
	add_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_bar.add_theme_constant_override("h_separation", 5)
	add_bar.add_theme_constant_override("v_separation", 4)
	add_bar_panel.add_child(add_bar)
	center_vbox.add_child(add_bar_panel)

	_add_toolbar_button(
		add_bar,
		"+ Старт",
		func() -> void:
			_add_new_node(NodeDef.TYPE_START),
	)
	_add_toolbar_button(
		add_bar,
		"+ Реплика",
		func() -> void:
			_add_new_node(NodeDef.TYPE_SPEECH),
	)
	_add_toolbar_button(
		add_bar,
		"+ Выбор",
		func() -> void:
			_add_new_node(NodeDef.TYPE_CHOICE),
	)
	_add_toolbar_button(
		add_bar,
		"+ Ветка",
		func() -> void:
			_add_new_node(NodeDef.TYPE_BRANCH),
	)
	_add_toolbar_button(
		add_bar,
		"+ Перем.",
		func() -> void:
			_add_new_node(NodeDef.TYPE_SET_VAR),
	)
	_add_toolbar_button(
		add_bar,
		"+ Команда",
		func() -> void:
			_add_new_node(NodeDef.TYPE_COMMAND),
	)
	_add_toolbar_button(
		add_bar,
		"+ Конец",
		func() -> void:
			_add_new_node(NodeDef.TYPE_END),
	)
	_add_toolbar_button(add_bar, "Удалить узел", _on_delete_selected_node)
	var btn_disconnect: Button = _create_toolbar_button(
		add_bar,
		"Разорвать связи",
		_on_disconnect_selected_pressed,
	)
	btn_disconnect.tooltip_text = (
		"Удалить все связи выбранного узла (отменяется Ctrl+Z).\n"
		+ "Одну связь можно снять, потянув её за входной порт в пустое место."
	)
	_add_toolbar_button(add_bar, "Автораскладка", _on_auto_layout_pressed)

	_graph_edit = EvaGraphEdit.new()
	_graph_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_graph_edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# "right" means the input (right) end of a connection, not the right mouse button:
	# left-dragging a connected input port off into empty space disconnects it.
	_graph_edit.right_disconnects = true
	_graph_edit.snapping_enabled = true
	_graph_edit.snapping_distance = 20
	_graph_edit.minimap_enabled = true
	var _cg1: int = _graph_edit.connection_request.connect(_on_connection_request)
	var _cg2: int = _graph_edit.disconnection_request.connect(_on_disconnection_request)
	var _cg3: int = _graph_edit.delete_nodes_request.connect(_on_delete_nodes_request)
	var _cg4: int = _graph_edit.node_selected.connect(_on_graph_node_selected)
	var _cg5: int = _graph_edit.node_deselected.connect(_on_graph_node_deselected)
	var _cg6: int = _graph_edit.end_node_move.connect(_on_end_node_move)
	center_vbox.add_child(_graph_edit)

	# Right column: Inspector + Simulator tabs
	_right_tabs = TabContainer.new()
	_right_tabs.custom_minimum_size = Vector2(320.0, 0.0)
	_right_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_inner_split.add_child(_right_tabs)

	_inspector_panel = NodeInspectorPanel.new()
	var _ci1: int = _inspector_panel.node_modified.connect(_on_node_modified)
	var _ci2: int = _inspector_panel.node_ports_changed.connect(_on_node_ports_changed)
	var _ci3: int = _inspector_panel.node_renamed.connect(_on_node_renamed)
	_right_tabs.add_child(_inspector_panel)

	_simulator_panel = SimulatorPanel.new()
	var _cs1: int = _simulator_panel.active_node_changed.connect(_on_sim_active_node_changed)
	_right_tabs.add_child(_simulator_panel)


func _update_responsive_splits() -> void:
	if _outer_split == null or _inner_split == null:
		return
	var total_w: float = size.x
	if total_w <= 1.0:
		total_w = 1600.0
	var left_w: int = clampi(roundi(total_w * 0.18), 230, 300)
	var right_w: int = clampi(roundi(total_w * 0.27), 320, 420)
	var center_w: int = maxi(320, roundi(total_w) - left_w - right_w - 24)
	_outer_split.split_offset = left_w - roundi(_left_panel.custom_minimum_size.x)
	_inner_split.split_offset = center_w - 320


func _build_dialogs() -> void:
	_open_dialog = FileDialog.new()
	_open_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_open_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_open_dialog.filters = PackedStringArray(["*.story.json ; Story Project JSON"])
	_open_dialog.title = "Открыть проект сценария"
	var _c1: int = _open_dialog.file_selected.connect(_on_open_file_selected)
	add_child(_open_dialog)

	_save_dialog = FileDialog.new()
	_save_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	_save_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_save_dialog.filters = PackedStringArray(["*.story.json ; Story Project JSON"])
	_save_dialog.title = "Сохранить проект сценария"
	var _c2: int = _save_dialog.file_selected.connect(_on_save_file_selected)
	add_child(_save_dialog)

	_import_csv_dialog = FileDialog.new()
	_import_csv_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_import_csv_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_import_csv_dialog.filters = PackedStringArray(["*.csv ; CSV Scenario"])
	_import_csv_dialog.title = "Импорт сценария из CSV"
	var _c3: int = _import_csv_dialog.file_selected.connect(_on_import_csv_selected)
	add_child(_import_csv_dialog)

	_export_dir_dialog = FileDialog.new()
	_export_dir_dialog.file_mode = FileDialog.FILE_MODE_OPEN_DIR
	_export_dir_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_export_dir_dialog.title = "Выбрать папку для экспорта scenario/"
	var _c4: int = _export_dir_dialog.dir_selected.connect(_on_export_dir_selected)
	add_child(_export_dir_dialog)

	_export_voice_job_dialog = FileDialog.new()
	_export_voice_job_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	_export_voice_job_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_export_voice_job_dialog.filters = PackedStringArray(["*.json ; Voice Job JSON"])
	_export_voice_job_dialog.title = "Экспорт Voice Job (voice_job.json)"
	var _c5: int = _export_voice_job_dialog.file_selected.connect(_on_export_voice_job_selected)
	add_child(_export_voice_job_dialog)

	_import_voice_pack_dialog = FileDialog.new()
	_import_voice_pack_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_import_voice_pack_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_import_voice_pack_dialog.filters = PackedStringArray(["*.zip ; Voice Pack ZIP"])
	_import_voice_pack_dialog.title = "Импорт Voice Pack (*_voice_pack.zip)"
	var _c6: int = _import_voice_pack_dialog.file_selected.connect(_on_import_voice_pack_selected)
	add_child(_import_voice_pack_dialog)


func _add_toolbar_button(parent: Control, label: String, callback: Callable) -> void:
	var _btn: Button = _create_toolbar_button(parent, label, callback)


func _create_toolbar_button(parent: Control, label: String, callback: Callable) -> Button:
	var btn: Button = Button.new()
	btn.text = label
	btn.focus_mode = Control.FOCUS_NONE
	var _c: int = btn.pressed.connect(callback)
	parent.add_child(btn)
	return btn


func _update_history_buttons() -> void:
	if _btn_undo != null:
		_btn_undo.disabled = not _history.can_undo()
		var u_lbl: String = _history.get_undo_label()
		_btn_undo.tooltip_text = (
			"Отменить: %s (Ctrl+Z)" % u_lbl if not u_lbl.is_empty() else "Отменить (Ctrl+Z)"
		)
	if _btn_redo != null:
		_btn_redo.disabled = not _history.can_redo()
		var r_lbl: String = _history.get_redo_label()
		_btn_redo.tooltip_text = (
			"Повторить: %s (Ctrl+Shift+Z)" % r_lbl
			if not r_lbl.is_empty()
			else "Повторить (Ctrl+Shift+Z / Ctrl+Y)"
		)


func _update_mcp_button() -> void:
	if _btn_mcp_toggle == null:
		return
	if is_mcp_running():
		_btn_mcp_toggle.text = "MCP: ON (:%d)" % get_mcp_port()
		_btn_mcp_toggle.add_theme_color_override("font_color", EvaEditorTheme.BORDER_MCP_PULSE)
	else:
		_btn_mcp_toggle.text = "MCP: OFF"
		_btn_mcp_toggle.add_theme_color_override("font_color", EvaEditorTheme.TEXT_PRIMARY)


func _capture_snapshot(label: String) -> Dictionary:
	return {
		"project": _project.to_dict() if _project != null else { },
		"active_episode_id": _active_episode_id,
		"selected_node_id": _selected_node_id,
		"label": label,
	}


func _restore_snapshot(snapshot: Dictionary) -> void:
	var proj_dict: Dictionary = EvaJsonUtil.get_dict(snapshot, "project")
	if proj_dict.is_empty():
		return
	_is_restoring_history = true
	var restored: StoryProject = StoryProject.from_dict(proj_dict)
	_project = restored
	var snap_ep: String = EvaJsonUtil.get_str(snapshot, "active_episode_id", "")
	if not snap_ep.is_empty() and _project.has_episode(snap_ep):
		_active_episode_id = snap_ep
	elif not _project.episodes.is_empty():
		_active_episode_id = _project.episodes[0].id
	else:
		_active_episode_id = ""

	_selected_node_id = EvaJsonUtil.get_str(snapshot, "selected_node_id", "")
	_sim_active_episode_id = ""
	_sim_active_node_id = ""

	_left_panel.bind_project(_project, _active_episode_id)
	_simulator_panel.set_active_episode(_active_episode_id)
	_simulator_panel.bind_project(_project)
	_rebuild_graph()

	var ep: EpisodeDef = _get_active_episode()
	var nd: NodeDef = ep.get_node_by_id(_selected_node_id) if ep != null else null
	if nd != null and _graph_nodes.has(_selected_node_id):
		_select_graph_node(_selected_node_id)
	else:
		_selected_node_id = ""
		_inspector_panel.inspect_node(_project, ep, null)

	var _issues: Array[Dictionary] = run_validation(false)
	_is_restoring_history = false
	_update_history_buttons()


func _get_active_episode() -> EpisodeDef:
	if _project == null:
		return null
	return _project.get_episode(_active_episode_id)


func _reset_live_simulation() -> void:
	_sim_active_episode_id = ""
	_sim_active_node_id = ""
	for key_str: String in _graph_nodes.keys():
		_graph_nodes[key_str].set_sim_active(false)
	if _simulator_panel != null and _project != null:
		_simulator_panel.bind_project(_project)


func _next_safe_graph_name() -> String:
	var idx: int = _next_graph_name_counter
	_next_graph_name_counter += 1
	return "gn_%04d" % idx


func _add_graph_node_visual(nd: NodeDef, ep: EpisodeDef) -> EvaGraphNode:
	var gname: String = _next_safe_graph_name()
	var gnode: EvaGraphNode = EvaGraphNode.new()
	gnode.setup_from_def(nd, _project, gname)
	var is_sim_here: bool = ep.id == _sim_active_episode_id and nd.id == _sim_active_node_id
	gnode.set_sim_active(is_sim_here)
	var nd_ref: NodeDef = nd
	var gnode_ref: EvaGraphNode = gnode
	var _cp: int = gnode.position_offset_changed.connect(
		func() -> void:
			if not gnode_ref.is_animating_position():
				nd_ref.position = gnode_ref.position_offset,
	)
	_graph_edit.add_child(gnode)
	_graph_nodes[nd.id] = gnode
	_node_id_to_graph_name[nd.id] = gname
	_graph_name_to_node_id[gname] = nd.id
	return gnode


func _sync_port_connections_visual(ep: EpisodeDef, from_node: String, from_port: int) -> void:
	if not _node_id_to_graph_name.has(from_node):
		return
	var from_gname: StringName = StringName(_node_id_to_graph_name[from_node])
	var existing: Array[Dictionary] = _graph_edit.get_connection_list()
	for entry: Dictionary in existing:
		if (
			EvaJsonUtil.get_str(entry, "from_node", "") == String(from_gname)
			and EvaJsonUtil.get_int(entry, "from_port", -1) == from_port
		):
			_graph_edit.disconnect_node(
				from_gname,
				from_port,
				StringName(EvaJsonUtil.get_str(entry, "to_node", "")),
				EvaJsonUtil.get_int(entry, "to_port", 0),
			)
	for conn: ConnectionDef in ep.connections:
		if conn.from_node == from_node and conn.from_port == from_port:
			if _node_id_to_graph_name.has(conn.to_node):
				var _err: Error = _graph_edit.connect_node(
					from_gname,
					conn.from_port,
					StringName(_node_id_to_graph_name[conn.to_node]),
					conn.to_port,
				)


func _rebuild_graph() -> void:
	_kill_tween(_layout_tween)
	_layout_tween = null
	_graph_edit.clear_connections()
	for child: Node in _graph_edit.get_children():
		if child is EvaGraphNode:
			_graph_edit.remove_child(child)
			child.queue_free()
	_graph_nodes.clear()
	_node_id_to_graph_name.clear()
	_graph_name_to_node_id.clear()
	_next_graph_name_counter = 0

	var ep: EpisodeDef = _get_active_episode()
	if ep == null:
		return

	for nd: NodeDef in ep.nodes:
		var _gn: EvaGraphNode = _add_graph_node_visual(nd, ep)

	for conn: ConnectionDef in ep.connections:
		if (_node_id_to_graph_name.has(conn.from_node) and _node_id_to_graph_name.has(conn.to_node)):
			var _err: Error = _graph_edit.connect_node(
				StringName(_node_id_to_graph_name[conn.from_node]),
				conn.from_port,
				StringName(_node_id_to_graph_name[conn.to_node]),
				conn.to_port,
			)


func _select_graph_node(node_id: String) -> void:
	_selected_node_id = node_id
	for key_str: String in _graph_nodes.keys():
		var gn: EvaGraphNode = _graph_nodes[key_str]
		gn.selected = (key_str == node_id)
	var ep: EpisodeDef = _get_active_episode()
	var nd: NodeDef = ep.get_node_by_id(node_id) if ep != null else null
	_inspector_panel.inspect_node(_project, ep, nd)


func _calc_focus_offset(gnode: EvaGraphNode) -> Vector2:
	return gnode.position_offset * _graph_edit.zoom - (_graph_edit.size * 0.35)


func _add_new_node(node_type: String) -> void:
	var ep: EpisodeDef = _get_active_episode()
	if ep == null:
		return
	var prefix: String = node_type.to_lower()
	var nid: String = ep.generate_node_id(prefix)
	var pos: Vector2 = (
		(_graph_edit.scroll_offset + Vector2(220.0, 180.0)) / maxf(_graph_edit.zoom, 0.25)
	)
	var nd: NodeDef = NodeDef.create(nid, node_type, pos)
	match node_type:
		NodeDef.TYPE_SPEECH:
			if not _project.actors.is_empty():
				nd.actor_id = _project.actors[0].id
			nd.text_ru = "Новая реплика."
			nd.text_en = "New line."
		NodeDef.TYPE_CHOICE:
			nd.choices.append(
				{ "id": "opt_1", "text_ru": "Вариант 1", "text_en": "Option 1", "condition": "" }
			)
			nd.choices.append(
				{ "id": "opt_2", "text_ru": "Вариант 2", "text_en": "Option 2", "condition": "" }
			)
		NodeDef.TYPE_BRANCH:
			var first_var: String = (
				_project.variables[0].id if not _project.variables.is_empty() else "flag"
			)
			nd.branches.append({ "label": "Условие 1", "condition": "%s == true" % first_var })
		NodeDef.TYPE_SET_VAR:
			if not _project.variables.is_empty():
				nd.var_id = _project.variables[0].id
		NodeDef.TYPE_COMMAND:
			if not _project.commands.is_empty():
				nd.command_id = _project.commands[0].id
		_:
			pass

	ep.nodes.append(nd)
	_reset_live_simulation()
	_cancel_layout_tween(true)
	var gnode: EvaGraphNode = _add_graph_node_visual(nd, ep)
	gnode.play_entrance_animation()
	_select_graph_node(nd.id)
	_left_panel.refresh_all()
	push_history_checkpoint("Добавлен узел %s" % nd.id)
	_set_status("Добавлен узел: %s" % nd.id)


func _set_status(msg: String) -> void:
	if _status_label != null:
		_status_label.text = msg


func _on_new_project() -> void:
	load_project(StoryProject.create_starter("New Story"), "")
	_set_status("Создан новый проект.")


func _on_undo_pressed() -> void:
	var _ok: bool = undo_last_action()


func _on_redo_pressed() -> void:
	var _ok: bool = redo_last_action()


func _on_mcp_toggle_pressed() -> void:
	if is_mcp_running():
		stop_mcp_server()
	else:
		var _ok: bool = start_mcp_server(_mcp_port)


func _on_save_pressed() -> void:
	if _project == null:
		return
	if _current_file_path.is_empty() or _current_file_path.begins_with("res://"):
		_save_dialog.popup_centered_ratio(0.6)
		return
	var err: Error = _project.save_to_file(_current_file_path)
	if err == OK:
		_set_status("Сохранено: %s" % _current_file_path)
	else:
		_set_status("Ошибка сохранения (%d)" % err)


func _on_open_file_selected(path: String) -> void:
	var proj: StoryProject = StoryProject.load_from_file(path)
	if proj == null:
		_set_status("Ошибка чтения файла: %s" % path)
		return
	load_project(proj, path)
	_set_status("Открыт проект: %s" % path)


func _on_save_file_selected(path: String) -> void:
	if _project == null:
		return
	var target: String = path if path.ends_with(".story.json") else "%s.story.json" % path
	var err: Error = _project.save_to_file(target)
	if err == OK:
		_current_file_path = target
		_set_status("Сохранено: %s" % target)
	else:
		_set_status("Ошибка сохранения: %s" % target)


func _on_import_csv_selected(path: String) -> void:
	var res: Dictionary = CsvEpisodeImporter.import_from_file_detailed(path)
	var proj: StoryProject = null
	if res.has("project") and res["project"] is StoryProject:
		proj = res["project"]
	if not EvaJsonUtil.get_bool(res, "ok", false) or proj == null:
		_set_status("Ошибка импорта CSV: %s" % EvaJsonUtil.get_str(res, "error", path))
		return
	load_project(proj, "")
	var enc: String = EvaJsonUtil.get_str(res, "encoding", "utf-8")
	var delim: String = CsvEpisodeImporter.delimiter_display_name(
		EvaJsonUtil.get_str(res, "delimiter", ",")
	)
	var rows_n: int = EvaJsonUtil.get_int(res, "row_count", 0)
	_set_status(
		"Импортирован CSV (%s, разд. %s, строк: %d): %s" % [enc, delim, rows_n, path.get_file()]
	)


func _on_export_dir_selected(dir_path: String) -> void:
	var target_dir: String = dir_path.path_join("scenario")
	var _res: Dictionary = export_scenario_to(target_dir)


func _on_export_voice_job_selected(path: String) -> void:
	var target: String = path if path.ends_with(".json") else "%s.json" % path
	var locale: String = "en-US" if (_lang_opt != null and _lang_opt.selected == 1) else "ru-RU"
	var _res: Dictionary = export_voice_job_to(target, { "locale": locale })


func _on_import_voice_pack_selected(path: String) -> void:
	var _res: Dictionary = import_voice_pack_from(path)


func _on_open_simulator_pressed() -> void:
	_right_tabs.current_tab = 1
	var _ok: bool = _simulator_panel.start_simulation(_active_episode_id)


func _on_language_selected(index: int) -> void:
	var lang: String = "en" if index == 1 else "ru"
	_simulator_panel.set_language(lang)
	_set_status("Язык симуляции: %s" % lang.to_upper())


func _on_episode_selected(episode_id: String) -> void:
	var _sw: bool = switch_active_episode(episode_id)


func _on_episode_renamed(old_id: String, new_id: String) -> void:
	if _active_episode_id == old_id:
		_active_episode_id = new_id
	if _sim_active_episode_id == old_id:
		_sim_active_episode_id = new_id
	_simulator_panel.set_active_episode(_active_episode_id)
	_pending_mutation_label = "Переименован эпизод %s -> %s" % [old_id, new_id]
	_set_status("Эпизод переименован: %s -> %s" % [old_id, new_id])


func _on_project_mutated() -> void:
	_reset_live_simulation()
	_rebuild_graph()
	var ep: EpisodeDef = _get_active_episode()
	var nd: NodeDef = ep.get_node_by_id(_selected_node_id) if ep != null else null
	_inspector_panel.inspect_node(_project, ep, nd)
	var label: String = (
		_pending_mutation_label if not _pending_mutation_label.is_empty() else "Изменение проекта"
	)
	_pending_mutation_label = ""
	push_history_checkpoint(label)


func _on_connection_request(
	from_node: StringName,
	from_port: int,
	to_node: StringName,
	to_port: int,
) -> void:
	var ep: EpisodeDef = _get_active_episode()
	if ep == null:
		return
	var from_key: String = String(from_node)
	var to_key: String = String(to_node)
	var from_id: String = (
		_graph_name_to_node_id[from_key] if _graph_name_to_node_id.has(from_key) else from_key
	)
	var to_id: String = (
		_graph_name_to_node_id[to_key] if _graph_name_to_node_id.has(to_key) else to_key
	)
	if ep.add_connection(from_id, from_port, to_id, to_port):
		_reset_live_simulation()
		_sync_port_connections_visual(ep, from_id, from_port)
		push_history_checkpoint("Соединение %s -> %s" % [from_id, to_id])


func _on_disconnection_request(
	from_node: StringName,
	from_port: int,
	to_node: StringName,
	to_port: int,
) -> void:
	var ep: EpisodeDef = _get_active_episode()
	if ep == null:
		return
	var from_key: String = String(from_node)
	var to_key: String = String(to_node)
	var from_id: String = (
		_graph_name_to_node_id[from_key] if _graph_name_to_node_id.has(from_key) else from_key
	)
	var to_id: String = (
		_graph_name_to_node_id[to_key] if _graph_name_to_node_id.has(to_key) else to_key
	)
	if ep.remove_connection(from_id, from_port, to_id, to_port):
		_reset_live_simulation()
		_graph_edit.disconnect_node(from_node, from_port, to_node, to_port)
		push_history_checkpoint("Удалена связь %s -> %s" % [from_id, to_id])


func _on_delete_nodes_request(nodes: Array[StringName]) -> void:
	var ep: EpisodeDef = _get_active_episode()
	if ep == null:
		return
	var removed_any: bool = false
	for n_name: StringName in nodes:
		var key: String = String(n_name)
		var nid: String = _graph_name_to_node_id[key] if _graph_name_to_node_id.has(key) else key
		if ep.remove_node(nid):
			removed_any = true
	if not removed_any:
		return
	_selected_node_id = ""
	_reset_live_simulation()
	_rebuild_graph()
	_inspector_panel.inspect_node(_project, ep, null)
	_left_panel.refresh_all()
	push_history_checkpoint("Удалены узлы")


func _on_delete_selected_node() -> void:
	var _deleted: bool = delete_selected_node()


## Deletes the visibly selected node. Without a selection it does nothing and returns false.
func delete_selected_node() -> bool:
	if _selected_node_id.is_empty():
		return false
	var ep: EpisodeDef = _get_active_episode()
	if ep == null:
		return false
	var removed_id: String = _selected_node_id
	if not ep.remove_node(removed_id):
		return false
	_selected_node_id = ""
	_reset_live_simulation()
	_rebuild_graph()
	_inspector_panel.inspect_node(_project, ep, null)
	_left_panel.refresh_all()
	push_history_checkpoint("Удалён узел %s" % removed_id)
	return true


## Removes every connection to or from the selected node. Returns how many were removed.
func disconnect_selected_node() -> int:
	if _selected_node_id.is_empty():
		return 0
	var ep: EpisodeDef = _get_active_episode()
	if ep == null:
		return 0
	var removed: int = 0
	for i: int in range(ep.connections.size() - 1, -1, -1):
		var conn: ConnectionDef = ep.connections[i]
		if conn.from_node == _selected_node_id or conn.to_node == _selected_node_id:
			ep.connections.remove_at(i)
			removed += 1
	if removed == 0:
		return 0
	_reset_live_simulation()
	_rebuild_graph()
	_select_graph_node(_selected_node_id)
	push_history_checkpoint("Разорваны связи %s" % _selected_node_id)
	return removed


func _on_disconnect_selected_pressed() -> void:
	if _selected_node_id.is_empty():
		_set_status("Выберите узел, чтобы разорвать его связи")
		return
	var removed: int = disconnect_selected_node()
	_set_status("Разорвано связей: %d (%s)" % [removed, _selected_node_id])


func _on_auto_layout_pressed() -> void:
	var ep: EpisodeDef = _get_active_episode()
	if ep == null:
		return
	EvaGraphLayout.auto_layout_episode(ep)
	animate_auto_layout()
	push_history_checkpoint("Автораскладка %s" % ep.id)
	_set_status("Автораскладка выполнена для %s" % ep.id)


func _on_end_node_move() -> void:
	push_history_checkpoint("Перемещение узла")


func _on_graph_node_selected(node: Node) -> void:
	if not (node is EvaGraphNode):
		return
	var gnode: EvaGraphNode = node as EvaGraphNode
	_selected_node_id = gnode.node_def_id
	var ep: EpisodeDef = _get_active_episode()
	var nd: NodeDef = ep.get_node_by_id(_selected_node_id) if ep != null else null
	_inspector_panel.inspect_node(_project, ep, nd)


func _on_graph_node_deselected(node: Node) -> void:
	if not (node is EvaGraphNode):
		return
	var gnode: EvaGraphNode = node as EvaGraphNode
	if gnode.node_def_id != _selected_node_id:
		return
	_selected_node_id = ""
	_inspector_panel.inspect_node(_project, _get_active_episode(), null)


func _on_node_modified(node_id: String) -> void:
	var ep: EpisodeDef = _get_active_episode()
	if ep == null:
		return
	var nd: NodeDef = ep.get_node_by_id(node_id)
	if nd == null:
		return
	if not _sim_active_node_id.is_empty():
		_reset_live_simulation()
	if _graph_nodes.has(node_id):
		var gn: EvaGraphNode = _graph_nodes[node_id]
		var updated_in_place: bool = gn.update_in_place(nd, _project)
		if not updated_in_place:
			_rebuild_graph()
			if _graph_nodes.has(node_id):
				_graph_nodes[node_id].selected = true
	else:
		_rebuild_graph()
		if _graph_nodes.has(node_id):
			_graph_nodes[node_id].selected = true

	var now_ms: int = Time.get_ticks_msec()
	if (
		not _is_restoring_history and _last_inspector_edit_node == node_id
		and (now_ms - _last_inspector_edit_msec) < INSPECTOR_COALESCE_MSEC and _history.can_undo()
	):
		_history.replace_top(_capture_snapshot("Правка %s" % node_id))
		_last_inspector_edit_msec = now_ms
		_update_history_buttons()
	else:
		push_history_checkpoint("Правка %s" % node_id)
		_last_inspector_edit_node = node_id
		_last_inspector_edit_msec = now_ms


func _on_node_ports_changed(node_id: String) -> void:
	_reset_live_simulation()
	_rebuild_graph()
	if _graph_nodes.has(node_id):
		_graph_nodes[node_id].selected = true
	push_history_checkpoint("Изменены порты %s" % node_id)


func _on_node_renamed(old_id: String, new_id: String) -> void:
	if _selected_node_id == old_id:
		_selected_node_id = new_id
	_reset_live_simulation()
	_rebuild_graph()
	_select_graph_node(new_id)
	push_history_checkpoint("Переименован узел %s -> %s" % [old_id, new_id])


func _on_sim_active_node_changed(episode_id: String, node_id: String) -> void:
	_sim_active_episode_id = episode_id
	_sim_active_node_id = node_id
	if not episode_id.is_empty() and episode_id != _active_episode_id:
		var _sw: bool = switch_active_episode(episode_id)
		return
	for key_str: String in _graph_nodes.keys():
		var gn: EvaGraphNode = _graph_nodes[key_str]
		gn.set_sim_active(key_str == node_id and _active_episode_id == episode_id)


static func _kill_tween(tw: Tween) -> void:
	if tw != null and tw.is_valid():
		tw.kill()
