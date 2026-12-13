class_name EvaMcpRouter
extends RefCounted

const PROTOCOL_VERSION: String = "2025-03-26"
const SERVER_NAME: String = "eva-creator"
const SERVER_VERSION: String = "0.3.1"

var _editor: EditorMain = null


func _init(editor: EditorMain = null) -> void:
	_editor = editor


func set_editor(editor: EditorMain) -> void:
	_editor = editor


func handle_json_rpc(raw_body: String) -> Dictionary:
	var parser: JSON = JSON.new()
	var parse_err: Error = parser.parse(raw_body)
	if parse_err != OK or typeof(parser.data) != TYPE_DICTIONARY:
		var err_resp: Dictionary = _make_rpc_error_null(-32700, "Parse error: invalid JSON object")
		return { "status": 400, "body": JSON.stringify(err_resp) }

	var req: Dictionary = parser.data
	if EvaJsonUtil.get_str(req, "jsonrpc", "") != "2.0":
		var err_ver: Dictionary = _make_rpc_error_from_req(
			req,
			-32600,
			"Invalid Request: jsonrpc must be '2.0'",
		)
		return { "status": 400, "body": JSON.stringify(err_ver) }

	var method: String = EvaJsonUtil.get_str(req, "method", "").strip_edges()
	if method.is_empty():
		var err_m: Dictionary = _make_rpc_error_from_req(
			req,
			-32600,
			"Invalid Request: missing method",
		)
		return { "status": 400, "body": JSON.stringify(err_m) }

	var has_id: bool = req.has("id") and req["id"] != null
	if not has_id:
		if method == "notifications/initialized" or method.begins_with("notifications/"):
			return { "status": 202, "body": "" }
		return { "status": 202, "body": "" }

	var params: Dictionary = EvaJsonUtil.get_dict(req, "params")

	match method:
		"initialize":
			var init_result: Dictionary = {
				"protocolVersion": PROTOCOL_VERSION,
				"capabilities": { "tools": { } },
				"serverInfo": { "name": SERVER_NAME, "version": SERVER_VERSION },
			}
			return { "status": 200, "body": JSON.stringify(_make_rpc_result(req, init_result)) }
		"ping":
			return { "status": 200, "body": JSON.stringify(_make_rpc_result(req, { })) }
		"tools/list":
			var list_result: Dictionary = { "tools": get_tool_definitions() }
			return { "status": 200, "body": JSON.stringify(_make_rpc_result(req, list_result)) }
		"tools/call":
			var tool_name: String = EvaJsonUtil.get_str(params, "name", "").strip_edges()
			if tool_name.is_empty():
				var err_tn: Dictionary = _make_rpc_error_from_req(
					req,
					-32602,
					"Invalid params: missing tool name",
				)
				return { "status": 200, "body": JSON.stringify(err_tn) }
			var arguments: Dictionary = EvaJsonUtil.get_dict(params, "arguments")
			var call_res: Dictionary = call_tool(tool_name, arguments)
			return { "status": 200, "body": JSON.stringify(_make_rpc_result(req, call_res)) }
		_:
			var err_nf: Dictionary = _make_rpc_error_from_req(
				req,
				-32601,
				"Method not found: %s" % method,
			)
			return { "status": 200, "body": JSON.stringify(err_nf) }


func call_tool(tool_name: String, args: Dictionary) -> Dictionary:
	if _editor == null:
		return _tool_error("Editor instance is not bound to MCP router.")
	var proj: StoryProject = _editor.get_project()
	if proj == null:
		return _tool_error("No active StoryProject loaded in editor.")

	match tool_name:
		"get_project_summary":
			return _tool_get_project_summary(proj)
		"get_graph":
			return _tool_get_graph(proj, args)
		"set_project_meta":
			return _tool_set_project_meta(proj, args)
		"upsert_actor":
			return _tool_upsert_actor(proj, args)
		"upsert_variable":
			return _tool_upsert_variable(proj, args)
		"upsert_command":
			return _tool_upsert_command(proj, args)
		"create_episode":
			return _tool_create_episode(proj, args)
		"add_node":
			return _tool_add_node(proj, args)
		"update_node":
			return _tool_update_node(proj, args)
		"delete_node":
			return _tool_delete_node(proj, args)
		"connect_nodes":
			return _tool_connect_nodes(proj, args)
		"disconnect_nodes":
			return _tool_disconnect_nodes(proj, args)
		"auto_layout":
			return _tool_auto_layout(proj, args)
		"validate_graph":
			return _tool_validate_graph(proj, args)
		"export_voice_job":
			return _tool_export_voice_job(proj, args)
		"export_scenario":
			return _tool_export_scenario(args)
		"save_project":
			return _tool_save_project(proj, args)
		_:
			return _tool_error("Unknown tool: %s" % tool_name)


func _tool_get_project_summary(proj: StoryProject) -> Dictionary:
	var codes: PackedStringArray = proj.get_language_codes()
	var langs_out: Array[Dictionary] = []
	for lang: EvaLanguage in proj.languages:
		langs_out.append(lang.to_dict())

	var actors_out: Array[Dictionary] = []
	for a: ActorDef in proj.actors:
		actors_out.append(a.to_dict(codes))

	var vars_out: Array[Dictionary] = []
	for v: VarDef in proj.variables:
		vars_out.append(v.to_dict())

	var cmds_out: Array[Dictionary] = []
	for c: CommandDef in proj.commands:
		cmds_out.append(c.to_dict())

	var eps_out: Array[Dictionary] = []
	for ep: EpisodeDef in proj.episodes:
		eps_out.append(
			{
				"id": ep.id,
				"title": ep.title,
				"titles": EvaLanguage.ordered_text_map(ep.titles, codes),
				"node_count": ep.nodes.size(),
				"connection_count": ep.connections.size(),
			}
		)

	return _tool_ok(
		{
			"project_name": proj.project_name,
			"languages": langs_out,
			"source_language": proj.source_language,
			"current_file_path": _editor.get_current_file_path(),
			"active_episode_id": _editor.get_active_episode_id(),
			"actors": actors_out,
			"variables": vars_out,
			"commands": cmds_out,
			"episodes": eps_out,
		}
	)


func _tool_get_graph(proj: StoryProject, args: Dictionary) -> Dictionary:
	var ep: EpisodeDef = _resolve_episode(proj, args)
	if ep == null:
		return _tool_error("Episode not found.")
	var ep_dict: Dictionary = ep.to_dict(proj.get_language_codes())
	return _tool_ok(
		{
			"episode_id": ep.id,
			"title": ep.title,
			"titles": ep_dict["titles"],
			"nodes": ep_dict["nodes"],
			"connections": ep_dict["connections"],
		}
	)


func _tool_set_project_meta(proj: StoryProject, args: Dictionary) -> Dictionary:
	var mutated_name: bool = false
	if args.has("project_name"):
		var new_name: String = EvaJsonUtil.get_str(args, "project_name", "").strip_edges()
		if new_name.is_empty():
			return _tool_error("project_name must be non-empty.")
		proj.project_name = new_name
		mutated_name = true

	if args.has("active_episode_id"):
		var ep_id: String = EvaJsonUtil.get_str(args, "active_episode_id", "").strip_edges()
		if not proj.has_episode(ep_id):
			return _tool_error("Episode not found: %s" % ep_id)
		var _switched: bool = _editor.switch_active_episode(ep_id)

	if mutated_name:
		_editor.mcp_refresh_metadata(
			"MCP: проект переименован в '%s'" % proj.project_name,
			"MCP: set_project_meta",
			true,
		)

	return _tool_ok(
		{ "project_name": proj.project_name, "active_episode_id": _editor.get_active_episode_id() }
	)


func _tool_upsert_actor(proj: StoryProject, args: Dictionary) -> Dictionary:
	var aid: String = EvaJsonUtil.get_str(args, "id", "").strip_edges()
	if not EpisodeDef.is_valid_id(aid):
		return _tool_error("Invalid actor id '%s' (use A-Z, a-z, 0-9, _, -)." % aid)

	if args.has("display_names") and typeof(args["display_names"]) == TYPE_DICTIONARY:
		var dn_err: String = _validate_lang_map_keys(proj, args["display_names"])
		if not dn_err.is_empty():
			return _tool_error(dn_err)

	var actor: ActorDef = proj.get_actor(aid)
	var created: bool = false
	if actor == null:
		var disp: String = EvaJsonUtil.get_str(args, "display_name", "").strip_edges()
		var emos: Array[String] = EvaJsonUtil.get_str_array(args, "emotions")
		var col: String = EvaJsonUtil.get_str(args, "color", "#7aa2c4").strip_edges()
		if not Color.html_is_valid(col):
			col = "#7aa2c4"
		actor = ActorDef.create(aid, "", emos, col, proj.source_language)
		if args.has("display_names") and typeof(args["display_names"]) == TYPE_DICTIONARY:
			_apply_lang_map_to_actor(actor, args["display_names"])
		if not disp.is_empty():
			actor.set_display_name(proj.source_language, disp)
		elif actor.display_names.is_empty():
			actor.set_display_name(proj.source_language, aid)
		proj.actors.append(actor)
		created = true
	else:
		actor.source_language = proj.source_language
		if args.has("display_names") and typeof(args["display_names"]) == TYPE_DICTIONARY:
			_apply_lang_map_to_actor(actor, args["display_names"])
		if args.has("display_name"):
			var disp: String = EvaJsonUtil.get_str(args, "display_name", "").strip_edges()
			if not disp.is_empty():
				actor.set_display_name(proj.source_language, disp)
		if args.has("emotions"):
			actor.emotions = EvaJsonUtil.get_str_array(args, "emotions")
		if args.has("color"):
			var col: String = EvaJsonUtil.get_str(args, "color", "").strip_edges()
			if Color.html_is_valid(col):
				actor.color = col

	_editor.mcp_refresh_metadata(
		"MCP: актор '%s' %s" % [aid, "создан" if created else "обновлён"],
		"MCP: upsert_actor %s" % aid,
		true,
	)
	return _tool_ok({ "created": created, "actor": actor.to_dict(proj.get_language_codes()) })


func _tool_upsert_variable(proj: StoryProject, args: Dictionary) -> Dictionary:
	var vid: String = EvaJsonUtil.get_str(args, "id", "").strip_edges()
	if not EpisodeDef.is_valid_id(vid):
		return _tool_error("Invalid variable id '%s'." % vid)

	var vtype: String = EvaJsonUtil.get_str(args, "var_type", "").strip_edges()
	if not vtype.is_empty() and not VarDef.VALID_TYPES.has(vtype):
		return _tool_error("Invalid var_type '%s' (expected bool, int, or string)." % vtype)

	var vdef: VarDef = proj.get_variable(vid)
	var created: bool = false
	if vdef == null:
		var final_type: String = vtype if not vtype.is_empty() else VarDef.TYPE_STRING
		var def_val: String = EvaJsonUtil.get_str(args, "default_value", "")
		if def_val.is_empty() and not args.has("default_value"):
			if final_type == VarDef.TYPE_INT:
				def_val = "0"
			elif final_type == VarDef.TYPE_BOOL:
				def_val = "false"
		vdef = VarDef.create(vid, final_type, def_val)
		proj.variables.append(vdef)
		created = true
	else:
		if not vtype.is_empty():
			vdef.var_type = vtype
		if args.has("default_value"):
			vdef.default_value = EvaJsonUtil.get_str(args, "default_value", "")

	_editor.mcp_refresh_metadata(
		"MCP: переменная '%s' %s" % [vid, "создана" if created else "обновлена"],
		"MCP: upsert_variable %s" % vid,
		true,
	)
	return _tool_ok({ "created": created, "variable": vdef.to_dict() })


func _tool_upsert_command(proj: StoryProject, args: Dictionary) -> Dictionary:
	var cid: String = EvaJsonUtil.get_str(args, "id", "").strip_edges()
	if not EpisodeDef.is_valid_id(cid):
		return _tool_error("Invalid command id '%s'." % cid)

	var cdef: CommandDef = proj.get_command(cid)
	var created: bool = false
	if cdef == null:
		var desc: String = EvaJsonUtil.get_str(args, "description", "")
		var mocks: Array[Dictionary] = _normalize_mock_outputs(
			EvaJsonUtil.get_dict_array(args, "mock_outputs")
		)
		cdef = CommandDef.create(cid, desc, mocks)
		proj.commands.append(cdef)
		created = true
	else:
		if args.has("description"):
			cdef.description = EvaJsonUtil.get_str(args, "description", "")
		if args.has("mock_outputs"):
			cdef.mock_outputs = _normalize_mock_outputs(
				EvaJsonUtil.get_dict_array(args, "mock_outputs")
			)

	_editor.mcp_refresh_metadata(
		"MCP: команда '%s' %s" % [cid, "создана" if created else "обновлена"],
		"MCP: upsert_command %s" % cid,
		true,
	)
	return _tool_ok({ "created": created, "command": cdef.to_dict() })


func _tool_create_episode(proj: StoryProject, args: Dictionary) -> Dictionary:
	var eid: String = EvaJsonUtil.get_str(args, "id", "").strip_edges()
	if not EpisodeDef.is_valid_id(eid):
		return _tool_error("Invalid episode id '%s'." % eid)
	if proj.has_episode(eid):
		return _tool_error("Episode '%s' already exists." % eid)

	if args.has("titles") and typeof(args["titles"]) == TYPE_DICTIONARY:
		var t_err: String = _validate_lang_map_keys(proj, args["titles"])
		if not t_err.is_empty():
			return _tool_error(t_err)

	var title: String = EvaJsonUtil.get_str(args, "title", "").strip_edges()
	var with_start: bool = EvaJsonUtil.get_bool(args, "with_start", true)
	var switch_to: bool = EvaJsonUtil.get_bool(args, "switch_to", true)

	var ep: EpisodeDef = EpisodeDef.create(eid, "", proj.source_language)
	ep.titles.clear()
	if args.has("titles") and typeof(args["titles"]) == TYPE_DICTIONARY:
		_apply_lang_map_to_episode(ep, args["titles"])
	if not title.is_empty():
		ep.set_title(proj.source_language, title)
	elif ep.titles.is_empty():
		ep.set_title(proj.source_language, eid)
	if with_start:
		ep.nodes.append(NodeDef.create("start", NodeDef.TYPE_START, Vector2(60.0, 180.0)))
	proj.episodes.append(ep)

	if switch_to:
		var _sw: bool = _editor.switch_active_episode(eid)
	_editor.mcp_refresh_metadata(
		"MCP: создан эпизод '%s'" % eid,
		"MCP: create_episode %s" % eid,
		true,
	)
	return _tool_ok(
		{
			"episode_id": ep.id,
			"title": ep.title,
			"titles": EvaLanguage.ordered_text_map(ep.titles, proj.get_language_codes()),
			"node_count": ep.nodes.size(),
			"active_episode_id": _editor.get_active_episode_id(),
		}
	)


func _tool_add_node(proj: StoryProject, args: Dictionary) -> Dictionary:
	var ep: EpisodeDef = _resolve_episode(proj, args)
	if ep == null:
		return _tool_error("Episode not found.")

	var raw_type: String = EvaJsonUtil.get_str(args, "node_type", "").strip_edges().to_upper()
	if not NodeDef.ALL_TYPES.has(raw_type):
		return _tool_error("Invalid node_type '%s'." % raw_type)

	var nid: String = EvaJsonUtil.get_str(args, "id", "").strip_edges()
	if nid.is_empty():
		nid = ep.generate_node_id(raw_type.to_lower())
	else:
		if not EpisodeDef.is_valid_id(nid):
			return _tool_error("Invalid node id '%s'." % nid)
		if ep.has_node(nid):
			return _tool_error("Node '%s' already exists in episode '%s'." % [nid, ep.id])

	var connect_from: String = EvaJsonUtil.get_str(args, "connect_from_node", "").strip_edges()
	var connect_port: int = EvaJsonUtil.get_int(args, "connect_from_port", 0)
	var from_nd: NodeDef = null
	if not connect_from.is_empty():
		from_nd = ep.get_node_by_id(connect_from)
		if from_nd == null:
			return _tool_error(
				"connect_from_node '%s' not found in episode '%s'." % [connect_from, ep.id]
			)
		if raw_type == NodeDef.TYPE_START:
			return _tool_error("Cannot connect an incoming edge to a START node.")
		if connect_port < 0 or connect_port >= from_nd.get_output_port_count():
			return _tool_error(
				"Invalid connect_from_port %d on node '%s' (ports: %d)."
				% [connect_port, connect_from, from_nd.get_output_port_count()]
			)

	var lang_err: String = _validate_node_language_args(proj, args)
	if not lang_err.is_empty():
		return _tool_error(lang_err)

	var pos: Vector2 = _compute_smart_node_position(ep, args, from_nd, connect_port)
	var nd: NodeDef = NodeDef.create(nid, raw_type, pos)
	_apply_node_fields(nd, args)

	if raw_type == NodeDef.TYPE_SPEECH and nd.actor_id.is_empty() and not proj.actors.is_empty():
		nd.actor_id = proj.actors[0].id

	ep.nodes.append(nd)
	var connected: bool = false
	if from_nd != null:
		connected = ep.add_connection(from_nd.id, connect_port, nd.id, 0)

	_editor.mcp_on_node_added(ep.id, nd.id, connect_from if connected else "", connect_port)
	return _tool_ok(
		{
			"episode_id": ep.id,
			"node": nd.to_dict(proj.get_language_codes()),
			"connected": connected,
			"connected_from": connect_from if connected else "",
			"connected_from_port": connect_port if connected else -1,
		}
	)


func _tool_update_node(proj: StoryProject, args: Dictionary) -> Dictionary:
	var ep: EpisodeDef = _resolve_episode(proj, args)
	if ep == null:
		return _tool_error("Episode not found.")
	var nid: String = EvaJsonUtil.get_str(args, "node_id", "").strip_edges()
	var nd: NodeDef = ep.get_node_by_id(nid)
	if nd == null:
		return _tool_error("Node '%s' not found in episode '%s'." % [nid, ep.id])

	var lang_err: String = _validate_node_language_args(proj, args)
	if not lang_err.is_empty():
		return _tool_error(lang_err)

	if args.has("pos_x") or args.has("pos_y"):
		var px: float = EvaJsonUtil.get_float(args, "pos_x", nd.position.x)
		var py: float = EvaJsonUtil.get_float(args, "pos_y", nd.position.y)
		nd.position = Vector2(px, py)

	_apply_node_fields(nd, args)
	ep.prune_invalid_port_connections(nd.id)
	_editor.mcp_on_node_updated(ep.id, nd.id)
	return _tool_ok({ "episode_id": ep.id, "node": nd.to_dict(proj.get_language_codes()) })


func _tool_delete_node(proj: StoryProject, args: Dictionary) -> Dictionary:
	var ep: EpisodeDef = _resolve_episode(proj, args)
	if ep == null:
		return _tool_error("Episode not found.")
	var nid: String = EvaJsonUtil.get_str(args, "node_id", "").strip_edges()
	if not ep.remove_node(nid):
		return _tool_error("Node '%s' not found in episode '%s'." % [nid, ep.id])
	_editor.mcp_on_node_deleted(ep.id, nid)
	return _tool_ok({ "episode_id": ep.id, "deleted_node_id": nid })


func _tool_connect_nodes(proj: StoryProject, args: Dictionary) -> Dictionary:
	var ep: EpisodeDef = _resolve_episode(proj, args)
	if ep == null:
		return _tool_error("Episode not found.")
	var from_id: String = EvaJsonUtil.get_str(args, "from_node", "").strip_edges()
	var from_port: int = EvaJsonUtil.get_int(args, "from_port", 0)
	var to_id: String = EvaJsonUtil.get_str(args, "to_node", "").strip_edges()
	var to_port: int = EvaJsonUtil.get_int(args, "to_port", 0)

	var from_nd: NodeDef = ep.get_node_by_id(from_id)
	var to_nd: NodeDef = ep.get_node_by_id(to_id)
	if from_nd == null:
		return _tool_error("Source node '%s' not found." % from_id)
	if to_nd == null:
		return _tool_error("Target node '%s' not found." % to_id)
	if from_id == to_id:
		return _tool_error("Self-connections are not allowed.")
	if not to_nd.has_input_port():
		return _tool_error("Target node '%s' (%s) has no input port." % [to_id, to_nd.node_type])
	if from_port < 0 or from_port >= from_nd.get_output_port_count():
		return _tool_error(
			"Invalid from_port %d for node '%s' (output ports: %d)."
			% [from_port, from_id, from_nd.get_output_port_count()]
		)
	if to_port != 0:
		return _tool_error("Invalid to_port %d (expected 0)." % to_port)

	var ok: bool = ep.add_connection(from_id, from_port, to_id, to_port)
	if not ok:
		return _tool_error("Failed to create connection.")
	_editor.mcp_on_connection_changed(ep.id, from_id, from_port, to_id, to_port, true)
	return _tool_ok(
		{
			"episode_id": ep.id,
			"from_node": from_id,
			"from_port": from_port,
			"to_node": to_id,
			"to_port": to_port,
		}
	)


func _tool_disconnect_nodes(proj: StoryProject, args: Dictionary) -> Dictionary:
	var ep: EpisodeDef = _resolve_episode(proj, args)
	if ep == null:
		return _tool_error("Episode not found.")
	var from_id: String = EvaJsonUtil.get_str(args, "from_node", "").strip_edges()
	var from_port: int = EvaJsonUtil.get_int(args, "from_port", 0)
	var to_id: String = EvaJsonUtil.get_str(args, "to_node", "").strip_edges()
	var to_port: int = EvaJsonUtil.get_int(args, "to_port", 0)

	var removed: bool = ep.remove_connection(from_id, from_port, to_id, to_port)
	if not removed:
		return _tool_error("Connection not found.")
	_editor.mcp_on_connection_changed(ep.id, from_id, from_port, to_id, to_port, false)
	return _tool_ok(
		{
			"episode_id": ep.id,
			"disconnected": true,
			"from_node": from_id,
			"from_port": from_port,
			"to_node": to_id,
			"to_port": to_port,
		}
	)


func _tool_auto_layout(proj: StoryProject, args: Dictionary) -> Dictionary:
	var ep: EpisodeDef = _resolve_episode(proj, args)
	if ep == null:
		return _tool_error("Episode not found.")
	var animate: bool = EvaJsonUtil.get_bool(args, "animate", true)
	EvaGraphLayout.auto_layout_episode(ep)
	_editor.mcp_on_auto_layout(ep.id, animate)
	return _tool_ok({ "episode_id": ep.id, "node_count": ep.nodes.size(), "animated": animate })


func _tool_validate_graph(proj: StoryProject, args: Dictionary) -> Dictionary:
	var filter_ep: String = EvaJsonUtil.get_str(args, "episode_id", "").strip_edges()
	var all_issues: Array[Dictionary] = _editor.run_validation(false)
	var issues: Array[Dictionary] = []
	if filter_ep.is_empty():
		issues = all_issues
	else:
		if not proj.has_episode(filter_ep):
			return _tool_error("Episode not found: %s" % filter_ep)
		for item: Dictionary in all_issues:
			var item_ep: String = EvaJsonUtil.get_str(item, "episode_id", "")
			if item_ep.is_empty() or item_ep == filter_ep:
				issues.append(item)

	var errs: int = EvaGraphValidator.count_by_severity(issues, EvaGraphValidator.SEVERITY_ERROR)
	var warns: int = EvaGraphValidator.count_by_severity(issues, EvaGraphValidator.SEVERITY_WARNING)
	return _tool_ok(
		{ "episode_id": filter_ep, "error_count": errs, "warning_count": warns, "issues": issues }
	)


func _tool_export_voice_job(proj: StoryProject, args: Dictionary) -> Dictionary:
	var out_path: String = EvaJsonUtil.get_str(args, "output_path", "").strip_edges()
	var path_err: String = _validate_output_path(out_path, "output_path")
	if not path_err.is_empty():
		return _tool_error(path_err)
	var opts: Dictionary = { }
	for key: String in [
		"episode_id",
		"language",
		"locale",
		"character",
		"project_id",
		"job_id",
		"title",
	]:
		if args.has(key):
			opts[key] = EvaJsonUtil.get_str(args, key, "")
	if args.has("revision"):
		opts["revision"] = EvaJsonUtil.get_int(args, "revision", 1)

	var res: Dictionary = EvaVoiceJobExporter.export_to_file(proj, out_path, opts)
	if not EvaJsonUtil.get_bool(res, "ok", false):
		return _tool_error(EvaJsonUtil.get_str(res, "error", "Voice job export failed."))

	_editor.set_status_message(
		"MCP: экспорт voice_job (%d ассетов): %s"
		% [EvaJsonUtil.get_int(res, "asset_count", 0), EvaJsonUtil.get_str(res, "path", out_path)]
	)
	return _tool_ok(
		{
			"ok": true,
			"path": EvaJsonUtil.get_str(res, "path", ""),
			"asset_count": EvaJsonUtil.get_int(res, "asset_count", 0),
			"byte_size": EvaJsonUtil.get_int(res, "byte_size", 0),
		}
	)


func _tool_export_scenario(args: Dictionary) -> Dictionary:
	var out_dir: String = EvaJsonUtil.get_str(args, "output_dir", "").strip_edges()
	var path_err: String = _validate_output_path(out_dir, "output_dir")
	if not path_err.is_empty():
		return _tool_error(path_err)
	var res: Dictionary = _editor.export_scenario_to(out_dir)
	if not EvaJsonUtil.get_bool(res, "ok", false):
		return _tool_error(EvaJsonUtil.get_str(res, "error", "Scenario export failed."))
	return _tool_ok(res)


func _tool_save_project(proj: StoryProject, args: Dictionary) -> Dictionary:
	var target: String = EvaJsonUtil.get_str(args, "path", "").strip_edges()
	if target.is_empty():
		target = _editor.get_current_file_path()
	var path_err: String = _validate_output_path(target, "path")
	if not path_err.is_empty():
		return _tool_error(path_err)
	if not target.ends_with(".story.json"):
		target = "%s.story.json" % target
	var abs_target: String = ProjectSettings.globalize_path(target)
	var parent_dir: String = abs_target.get_base_dir()
	if not parent_dir.is_empty():
		var mk_err: Error = DirAccess.make_dir_recursive_absolute(parent_dir)
		if mk_err != OK:
			return _tool_error("Failed to create parent directory: %s" % parent_dir)
	var err: Error = proj.save_to_file(abs_target)
	if err != OK:
		return _tool_error("Failed to save project to '%s' (err=%d)." % [abs_target, err])
	_editor.set_current_file_path(abs_target)
	_editor.set_status_message("MCP: проект сохранён: %s" % abs_target)
	return _tool_ok({ "ok": true, "path": abs_target })


static func _validate_output_path(raw_path: String, param_name: String) -> String:
	var trimmed: String = raw_path.strip_edges()
	if trimmed.is_empty():
		return "Specify a writable filesystem %s." % param_name
	if trimmed.contains("\r") or trimmed.contains("\n"):
		return "Invalid newline in %s." % param_name
	var low: String = trimmed.to_lower()
	if low.begins_with("res://"):
		return "%s must not target res:// (specify a writable filesystem path)." % param_name
	var check_part: String = trimmed
	if low.begins_with("user://"):
		check_part = trimmed.substr(7)
		if check_part.strip_edges().is_empty():
			return "%s must include a target path under user://." % param_name
	var normalized: String = check_part.replace("\\", "/")
	for seg: String in normalized.split("/"):
		if seg == "..":
			return "%s must not contain '..' path traversal segments." % param_name
	return ""


func _resolve_episode(proj: StoryProject, args: Dictionary) -> EpisodeDef:
	var ep_id: String = EvaJsonUtil.get_str(args, "episode_id", "").strip_edges()
	if ep_id.is_empty():
		ep_id = _editor.get_active_episode_id()
	if ep_id.is_empty() and not proj.episodes.is_empty():
		ep_id = proj.episodes[0].id
	return proj.get_episode(ep_id)


func _compute_smart_node_position(
	ep: EpisodeDef,
	args: Dictionary,
	from_nd: NodeDef,
	connect_port: int,
) -> Vector2:
	if args.has("pos_x") and args.has("pos_y"):
		return Vector2(
			EvaJsonUtil.get_float(args, "pos_x", 0.0),
			EvaJsonUtil.get_float(args, "pos_y", 0.0),
		)

	var candidate: Vector2 = Vector2(EvaGraphLayout.ORIGIN_X, 180.0)
	if from_nd != null:
		candidate = Vector2(
			from_nd.position.x + EvaGraphLayout.COLUMN_SPACING,
			from_nd.position.y + float(connect_port) * EvaGraphLayout.ROW_SPACING,
		)
	elif not ep.nodes.is_empty():
		var max_x: float = ep.nodes[0].position.x
		var ref_y: float = ep.nodes[0].position.y
		for existing: NodeDef in ep.nodes:
			if existing.position.x >= max_x:
				max_x = existing.position.x
				ref_y = existing.position.y
		candidate = Vector2(max_x + EvaGraphLayout.COLUMN_SPACING, ref_y)

	if args.has("pos_x"):
		candidate.x = EvaJsonUtil.get_float(args, "pos_x", candidate.x)
	if args.has("pos_y"):
		candidate.y = EvaJsonUtil.get_float(args, "pos_y", candidate.y)

	var safety: int = 0
	while _has_nearby_node(ep, candidate) and safety < 30:
		candidate.y += EvaGraphLayout.ROW_SPACING
		safety += 1
	return candidate


func _has_nearby_node(ep: EpisodeDef, pos: Vector2) -> bool:
	for existing: NodeDef in ep.nodes:
		if absf(existing.position.x - pos.x) < 120.0 and absf(existing.position.y - pos.y) < 100.0:
			return true
	return false


func _validate_lang_map_keys(proj: StoryProject, raw_map: Variant) -> String:
	if typeof(raw_map) != TYPE_DICTIONARY:
		return ""
	var dict_map: Dictionary = raw_map
	for raw_k: Variant in dict_map.keys():
		var raw_code: String = str(raw_k).strip_edges()
		var norm: String = EvaLanguage.normalize_code(raw_code)
		if not proj.has_language(norm):
			return "Language '%s' is not in the project." % (
				norm if not norm.is_empty() else raw_code
			)
	return ""


func _validate_node_language_args(proj: StoryProject, args: Dictionary) -> String:
	if args.has("texts"):
		var err: String = _validate_lang_map_keys(proj, args["texts"])
		if not err.is_empty():
			return err
	if args.has("text_ru") and not proj.has_language("ru"):
		return "Language 'ru' is not in the project."
	if args.has("text_en") and not proj.has_language("en"):
		return "Language 'en' is not in the project."
	if args.has("choices"):
		var raw_choices: Array[Dictionary] = EvaJsonUtil.get_dict_array(args, "choices")
		for ch: Dictionary in raw_choices:
			if ch.has("texts"):
				var ch_err: String = _validate_lang_map_keys(proj, ch["texts"])
				if not ch_err.is_empty():
					return ch_err
			if ch.has("text_ru") and not proj.has_language("ru"):
				return "Language 'ru' is not in the project."
			if ch.has("text_en") and not proj.has_language("en"):
				return "Language 'en' is not in the project."
	return ""


func _apply_lang_map_to_actor(actor: ActorDef, raw_map: Variant) -> void:
	if typeof(raw_map) != TYPE_DICTIONARY:
		return
	var dict_map: Dictionary = raw_map
	for raw_k: Variant in dict_map.keys():
		var code: String = EvaLanguage.normalize_code(str(raw_k))
		if not code.is_empty():
			actor.set_display_name(code, str(dict_map[raw_k]))


func _apply_lang_map_to_episode(ep: EpisodeDef, raw_map: Variant) -> void:
	if typeof(raw_map) != TYPE_DICTIONARY:
		return
	var dict_map: Dictionary = raw_map
	for raw_k: Variant in dict_map.keys():
		var code: String = EvaLanguage.normalize_code(str(raw_k))
		if not code.is_empty():
			ep.set_title(code, str(dict_map[raw_k]))


func _apply_node_fields(nd: NodeDef, args: Dictionary) -> void:
	if args.has("actor_id"):
		nd.actor_id = EvaJsonUtil.get_str(args, "actor_id", "")
	if args.has("emotion"):
		nd.emotion = EvaJsonUtil.get_str(args, "emotion", "")
	if args.has("texts") and typeof(args["texts"]) == TYPE_DICTIONARY:
		var raw_texts: Dictionary = args["texts"]
		for raw_k: Variant in raw_texts.keys():
			var code: String = EvaLanguage.normalize_code(str(raw_k))
			if not code.is_empty():
				nd.set_text(code, str(raw_texts[raw_k]))
	if args.has("text_ru"):
		nd.set_text("ru", EvaJsonUtil.get_str(args, "text_ru", ""))
	if args.has("text_en"):
		nd.set_text("en", EvaJsonUtil.get_str(args, "text_en", ""))
	if args.has("notes"):
		nd.notes = EvaJsonUtil.get_str(args, "notes", "")
	if args.has("choices"):
		var raw_choices: Array[Dictionary] = EvaJsonUtil.get_dict_array(args, "choices")
		var clean_choices: Array[Dictionary] = []
		for i: int in range(raw_choices.size()):
			var ch: Dictionary = raw_choices[i]
			var ch_texts: Dictionary[String, String] = { }
			if ch.has("texts") and typeof(ch["texts"]) == TYPE_DICTIONARY:
				var raw_ch_texts: Dictionary = ch["texts"]
				for raw_k: Variant in raw_ch_texts.keys():
					var code: String = EvaLanguage.normalize_code(str(raw_k))
					var val: String = str(raw_ch_texts[raw_k])
					if not code.is_empty() and not val.is_empty():
						ch_texts[code] = val
			if ch.has("text_ru"):
				var tru: String = EvaJsonUtil.get_str(ch, "text_ru", "")
				if tru.is_empty():
					var _er: bool = ch_texts.erase("ru")
				else:
					ch_texts["ru"] = tru
			if ch.has("text_en"):
				var ten: String = EvaJsonUtil.get_str(ch, "text_en", "")
				if ten.is_empty():
					var _ee: bool = ch_texts.erase("en")
				else:
					ch_texts["en"] = ten
			clean_choices.append(
				NodeDef.make_choice(
					EvaJsonUtil.get_str(ch, "id", "opt_%d" % (i + 1)),
					ch_texts,
					EvaJsonUtil.get_str(ch, "condition", ""),
				)
			)
		nd.choices = clean_choices
	if args.has("branches"):
		var raw_branches: Array[Dictionary] = EvaJsonUtil.get_dict_array(args, "branches")
		var clean_branches: Array[Dictionary] = []
		for i: int in range(raw_branches.size()):
			var br: Dictionary = raw_branches[i]
			clean_branches.append(
				{
					"condition": EvaJsonUtil.get_str(br, "condition", ""),
					"label": EvaJsonUtil.get_str(br, "label", "branch_%d" % (i + 1)),
				}
			)
		nd.branches = clean_branches
	if args.has("var_id"):
		nd.var_id = EvaJsonUtil.get_str(args, "var_id", "")
	if args.has("op"):
		var raw_op: String = EvaJsonUtil.get_str(args, "op", "=")
		if NodeDef.VALID_OPS.has(raw_op):
			nd.op = raw_op
	if args.has("value"):
		nd.value = EvaJsonUtil.get_str(args, "value", "")
	if args.has("command_id"):
		nd.command_id = EvaJsonUtil.get_str(args, "command_id", "")
	if args.has("payload_json"):
		nd.payload_json = EvaJsonUtil.get_str(args, "payload_json", "{}")
	if args.has("wait_for_result"):
		nd.wait_for_result = EvaJsonUtil.get_bool(args, "wait_for_result", true)
	if args.has("next_episode_id"):
		nd.next_episode_id = EvaJsonUtil.get_str(args, "next_episode_id", "")


func _normalize_mock_outputs(raw_mocks: Array[Dictionary]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item: Dictionary in raw_mocks:
		result.append(
			{
				"label": EvaJsonUtil.get_str(item, "label", "Mock"),
				"vars": EvaJsonUtil.get_dict(item, "vars").duplicate(true),
			}
		)
	return result


func _tool_ok(payload: Dictionary) -> Dictionary:
	return {
		"content": [{ "type": "text", "text": JSON.stringify(payload) }],
		"structuredContent": payload,
		"isError": false,
	}


func _tool_error(message: String) -> Dictionary:
	var payload: Dictionary = { "error": message }
	return {
		"content": [{ "type": "text", "text": JSON.stringify(payload) }],
		"structuredContent": payload,
		"isError": true,
	}


func _make_rpc_result(req: Dictionary, result_data: Dictionary) -> Dictionary:
	var resp: Dictionary = { "jsonrpc": "2.0", "result": result_data }
	_set_normalized_rpc_id(resp, req)
	return resp


func _make_rpc_error_from_req(req: Dictionary, code: int, message: String) -> Dictionary:
	var resp: Dictionary = { "jsonrpc": "2.0", "error": { "code": code, "message": message } }
	_set_normalized_rpc_id(resp, req)
	return resp


func _set_normalized_rpc_id(resp: Dictionary, req: Dictionary) -> void:
	if not req.has("id") or req["id"] == null:
		resp["id"] = null
		return
	var id_type: int = typeof(req["id"])
	if id_type == TYPE_FLOAT:
		var fv: float = req["id"]
		if (
			not is_nan(fv) and not is_inf(fv) and floor(fv) == fv
			and fv >= -9007199254740991.0 and fv <= 9007199254740991.0
		):
			resp["id"] = roundi(fv)
			return
		resp["id"] = fv
		return
	if id_type == TYPE_INT:
		var iv: int = req["id"]
		resp["id"] = iv
		return
	resp["id"] = str(req["id"])


func _make_rpc_error_null(code: int, message: String) -> Dictionary:
	return { "jsonrpc": "2.0", "id": null, "error": { "code": code, "message": message } }


static func get_tool_definitions() -> Array[Dictionary]:
	return [
		_tool_schema(
			"get_project_summary",
			"Return project metadata, languages, source_language, actors, variables, commands, and episodes summary.",
			{ },
			[],
		),
		_tool_schema(
			"get_graph",
			"Return full node and connection lists for an episode (nodes include texts plus deprecated text_ru/text_en mirror keys for ru/en; legacy keys planned for removal in 0.5).",
			{ "episode_id": { "type": "string" } },
			[],
		),
		_tool_schema(
			"set_project_meta",
			"Rename project and/or switch active episode.",
			{ "project_name": { "type": "string" }, "active_episode_id": { "type": "string" } },
			[],
		),
		_tool_schema(
			"upsert_actor",
			"Create or update an actor definition.",
			{
				"id": { "type": "string" },
				"display_names": { "type": "object", "additionalProperties": { "type": "string" } },
				"display_name": {
					"type": "string",
					"description": "Sets the source-language display name.",
				},
				"emotions": { "type": "array", "items": { "type": "string" } },
				"color": { "type": "string" },
			},
			["id"],
		),
		_tool_schema(
			"upsert_variable",
			"Create or update a story variable (bool, int, or string).",
			{
				"id": { "type": "string" },
				"var_type": { "type": "string", "enum": ["bool", "int", "string"] },
				"default_value": { "type": "string" },
			},
			["id"],
		),
		_tool_schema(
			"upsert_command",
			"Create or update a command definition with optional simulator mock outputs.",
			{
				"id": { "type": "string" },
				"description": { "type": "string" },
				"mock_outputs": { "type": "array", "items": { "type": "object" } },
			},
			["id"],
		),
		_tool_schema(
			"create_episode",
			"Create a new episode, optionally with a START node and switching to it.",
			{
				"id": { "type": "string" },
				"titles": { "type": "object", "additionalProperties": { "type": "string" } },
				"title": { "type": "string", "description": "Sets the source-language title." },
				"with_start": { "type": "boolean" },
				"switch_to": { "type": "boolean" },
			},
			["id"],
		),
		_tool_schema(
			"add_node",
			"Add a node to an episode with smart placement, optional immediate connection, and live animation.",
			{
				"episode_id": { "type": "string" },
				"id": { "type": "string" },
				"node_type": {
					"type": "string",
					"enum": ["START", "SPEECH", "CHOICE", "BRANCH", "SET_VAR", "COMMAND", "END"],
				},
				"pos_x": { "type": "number" },
				"pos_y": { "type": "number" },
				"actor_id": { "type": "string" },
				"emotion": { "type": "string" },
				"texts": { "type": "object", "additionalProperties": { "type": "string" } },
				"text_ru": {
					"type": "string",
					"description": "Deprecated alias for texts.ru (planned for removal in 0.5).",
				},
				"text_en": {
					"type": "string",
					"description": "Deprecated alias for texts.en (planned for removal in 0.5).",
				},
				"notes": { "type": "string" },
				"choices": { "type": "array", "items": { "type": "object" } },
				"branches": { "type": "array", "items": { "type": "object" } },
				"var_id": { "type": "string" },
				"op": { "type": "string", "enum": ["=", "+=", "-="] },
				"value": { "type": "string" },
				"command_id": { "type": "string" },
				"payload_json": { "type": "string" },
				"wait_for_result": { "type": "boolean" },
				"next_episode_id": { "type": "string" },
				"connect_from_node": { "type": "string" },
				"connect_from_port": { "type": "integer" },
			},
			["node_type"],
		),
		_tool_schema(
			"update_node",
			"Update fields on an existing node in place.",
			{
				"episode_id": { "type": "string" },
				"node_id": { "type": "string" },
				"pos_x": { "type": "number" },
				"pos_y": { "type": "number" },
				"actor_id": { "type": "string" },
				"emotion": { "type": "string" },
				"texts": { "type": "object", "additionalProperties": { "type": "string" } },
				"text_ru": {
					"type": "string",
					"description": "Deprecated alias for texts.ru (planned for removal in 0.5).",
				},
				"text_en": {
					"type": "string",
					"description": "Deprecated alias for texts.en (planned for removal in 0.5).",
				},
				"notes": { "type": "string" },
				"choices": { "type": "array", "items": { "type": "object" } },
				"branches": { "type": "array", "items": { "type": "object" } },
				"var_id": { "type": "string" },
				"op": { "type": "string", "enum": ["=", "+=", "-="] },
				"value": { "type": "string" },
				"command_id": { "type": "string" },
				"payload_json": { "type": "string" },
				"wait_for_result": { "type": "boolean" },
				"next_episode_id": { "type": "string" },
			},
			["node_id"],
		),
		_tool_schema(
			"delete_node",
			"Delete a node and its incident connections.",
			{ "episode_id": { "type": "string" }, "node_id": { "type": "string" } },
			["node_id"],
		),
		_tool_schema(
			"connect_nodes",
			"Connect an output port of from_node to an input port of to_node.",
			{
				"episode_id": { "type": "string" },
				"from_node": { "type": "string" },
				"from_port": { "type": "integer" },
				"to_node": { "type": "string" },
				"to_port": { "type": "integer" },
			},
			["from_node", "to_node"],
		),
		_tool_schema(
			"disconnect_nodes",
			"Disconnect an edge between two nodes.",
			{
				"episode_id": { "type": "string" },
				"from_node": { "type": "string" },
				"from_port": { "type": "integer" },
				"to_node": { "type": "string" },
				"to_port": { "type": "integer" },
			},
			["from_node", "to_node"],
		),
		_tool_schema(
			"auto_layout",
			"Run layered DAG auto-layout on an episode, optionally with smooth tween animation.",
			{ "episode_id": { "type": "string" }, "animate": { "type": "boolean" } },
			[],
		),
		_tool_schema(
			"validate_graph",
			"Validate the project graph and return structured errors and warnings.",
			{ "episode_id": { "type": "string" } },
			[],
		),
		_tool_schema(
			"export_voice_job",
			"Export a contract-v1 voice_job.json file for voice recording.",
			{
				"output_path": { "type": "string" },
				"episode_id": { "type": "string" },
				"language": { "type": "string" },
				"locale": { "type": "string" },
				"character": { "type": "string" },
				"project_id": { "type": "string" },
				"job_id": { "type": "string" },
				"revision": { "type": "integer" },
			},
			["output_path"],
		),
		_tool_schema(
			"export_scenario",
			"Export the read-only Godot scenario/ directory.",
			{ "output_dir": { "type": "string" } },
			["output_dir"],
		),
		_tool_schema(
			"save_project",
			"Save the current project as a deterministic .story.json file.",
			{ "path": { "type": "string" } },
			[],
		),
	]


static func _tool_schema(
	tool_name: String,
	description: String,
	properties: Dictionary,
	required: Array[String],
) -> Dictionary:
	return {
		"name": tool_name,
		"description": description,
		"inputSchema": { "type": "object", "properties": properties, "required": required },
	}
