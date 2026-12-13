class_name EvaGraphValidator
extends RefCounted

const SEVERITY_ERROR: String = "error"
const SEVERITY_WARNING: String = "warning"

const SPEECH_CHAR_LIMIT: int = 200
const CHOICE_CHAR_LIMIT: int = 60


static func _t(msgid: String) -> String:
	return TranslationServer.translate(msgid)


static func _tn(msgid: String, plural: String, n: int) -> String:
	return TranslationServer.translate_plural(msgid, plural, n)


static func is_translation_issue(issue: Dictionary) -> bool:
	var code: String = EvaJsonUtil.get_str(issue, "code", "")
	return code == "MISSING_TRANSLATION" or code == "TRANSLATION_INCOMPLETE"


## Returns `{ code: Vector2i(missing, total) }` for every language in the project.
static func count_missing_by_language(project: StoryProject) -> Dictionary[String, Vector2i]:
	var out: Dictionary[String, Vector2i] = { }
	if project == null:
		return out
	for code: String in project.get_language_codes():
		out[code] = project.count_missing_translations(code)
	return out


static func validate_project(
	project: StoryProject,
	active_language: String = "",
) -> Array[Dictionary]:
	var issues: Array[Dictionary] = []
	if project == null:
		issues.append(_issue(SEVERITY_ERROR, "", "", "NULL_PROJECT", _t("No project is loaded.")))
		return issues

	var src_lang: String = _effective_source_language(project)
	var act_lang: String = (
		project.resolve_active_language(active_language)
		if not active_language.is_empty()
		else project.resolve_active_language(project.editor_scenario_language)
	)
	if act_lang.is_empty():
		act_lang = src_lang

	_validate_registries(project, src_lang, act_lang, issues)

	if project.episodes.is_empty():
		issues.append(
			_issue(SEVERITY_ERROR, "", "", "NO_EPISODES", _t("The project has no episodes."))
		)
		return issues

	var seen_ep_ids: Dictionary[String, bool] = { }
	for ep: EpisodeDef in project.episodes:
		if ep.id.strip_edges().is_empty():
			issues.append(
				_issue(
					SEVERITY_ERROR,
					ep.id,
					"",
					"EMPTY_EPISODE_ID",
					_t("Episode has an empty ID."),
				)
			)
		elif not EpisodeDef.is_valid_id(ep.id):
			issues.append(
				_issue(
					SEVERITY_ERROR,
					ep.id,
					"",
					"INVALID_EPISODE_ID",
					_t(
						"Episode ID '%s' contains invalid characters (allowed: A-Z, a-z, 0-9, _, -)."
					)
					% ep.id,
				)
			)
		elif seen_ep_ids.has(ep.id):
			issues.append(
				_issue(
					SEVERITY_ERROR,
					ep.id,
					"",
					"DUPLICATE_EPISODE_ID",
					_t("Duplicate episode ID: '%s'.") % ep.id,
				)
			)
		else:
			seen_ep_ids[ep.id] = true

		if act_lang != src_lang:
			var ep_src: String = ep.titles.get(src_lang, "")
			var ep_act: String = ep.titles.get(act_lang, "")
			if not ep_src.is_empty() and ep_act.is_empty():
				issues.append(
					_translation_issue(
						ep.id,
						"",
						"MISSING_TRANSLATION",
						_t("Episode '%s' has no %s title.") % [ep.id, act_lang.to_upper()],
						act_lang,
					)
				)

		_validate_episode(project, ep, src_lang, act_lang, issues)

	_validate_inactive_language_summaries(project, src_lang, act_lang, issues)
	return issues


static func _effective_source_language(project: StoryProject) -> String:
	if not project.source_language.is_empty():
		return project.source_language
	var codes: PackedStringArray = project.get_language_codes()
	if not codes.is_empty():
		return codes[0]
	return "ru"


static func _effective_language_codes(project: StoryProject) -> PackedStringArray:
	var codes: PackedStringArray = project.get_language_codes()
	if not codes.is_empty():
		return codes
	return PackedStringArray(["ru", "en"])


static func _validate_inactive_language_summaries(
	project: StoryProject,
	src_lang: String,
	act_lang: String,
	issues: Array[Dictionary],
) -> void:
	for code: String in project.get_language_codes():
		if code == src_lang or code == act_lang:
			continue
		var counts: Vector2i = project.count_missing_translations(code)
		if counts.x > 0:
			issues.append(
				_translation_issue(
					"",
					"",
					"TRANSLATION_INCOMPLETE",
					_t("%s: %d of %d texts not translated.") % [code.to_upper(), counts.x, counts.y],
					code,
				)
			)


static func count_by_severity(issues: Array[Dictionary], severity: String) -> int:
	var total: int = 0
	for item: Dictionary in issues:
		if EvaJsonUtil.get_str(item, "severity", "") == severity:
			total += 1
	return total


static func has_errors(issues: Array[Dictionary]) -> bool:
	return count_by_severity(issues, SEVERITY_ERROR) > 0


static func _validate_registries(
	project: StoryProject,
	src_lang: String,
	act_lang: String,
	issues: Array[Dictionary],
) -> void:
	var seen_actors: Dictionary[String, bool] = { }
	for a: ActorDef in project.actors:
		if a.id.strip_edges().is_empty():
			issues.append(
				_issue(
					SEVERITY_ERROR,
					"",
					"",
					"EMPTY_ACTOR_ID",
					_t("The actors list has an entry with an empty ID."),
				)
			)
		elif seen_actors.has(a.id):
			issues.append(
				_issue(
					SEVERITY_ERROR,
					"",
					"",
					"DUPLICATE_ACTOR_ID",
					_t("Duplicate actor ID: '%s'.") % a.id,
				)
			)
		else:
			seen_actors[a.id] = true
			if act_lang != src_lang:
				var a_src: String = a.display_names.get(src_lang, "")
				var a_act: String = a.display_names.get(act_lang, "")
				if not a_src.is_empty() and a_act.is_empty():
					issues.append(
						_translation_issue(
							"",
							"",
							"MISSING_TRANSLATION",
							_t("Actor '%s' has no %s display name.") % [a.id, act_lang.to_upper()],
							act_lang,
							a.id,
						)
					)

	var seen_vars: Dictionary[String, bool] = { }
	for v: VarDef in project.variables:
		if v.id.strip_edges().is_empty():
			issues.append(
				_issue(
					SEVERITY_ERROR,
					"",
					"",
					"EMPTY_VARIABLE_ID",
					_t("The variables list has an entry with an empty ID."),
				)
			)
		elif seen_vars.has(v.id):
			issues.append(
				_issue(
					SEVERITY_ERROR,
					"",
					"",
					"DUPLICATE_VARIABLE_ID",
					_t("Duplicate variable ID: '%s'.") % v.id,
				)
			)
		else:
			seen_vars[v.id] = true

	var seen_cmds: Dictionary[String, bool] = { }
	for c: CommandDef in project.commands:
		if c.id.strip_edges().is_empty():
			issues.append(
				_issue(
					SEVERITY_ERROR,
					"",
					"",
					"EMPTY_COMMAND_ID",
					_t("The commands list has an entry with an empty ID."),
				)
			)
		elif seen_cmds.has(c.id):
			issues.append(
				_issue(
					SEVERITY_ERROR,
					"",
					"",
					"DUPLICATE_COMMAND_ID",
					_t("Duplicate command ID: '%s'.") % c.id,
				)
			)
		else:
			seen_cmds[c.id] = true


static func _validate_episode(
	project: StoryProject,
	ep: EpisodeDef,
	src_lang: String,
	act_lang: String,
	issues: Array[Dictionary],
) -> void:
	# 1. Duplicate/invalid node IDs and START count
	var nodes_by_id: Dictionary[String, NodeDef] = { }
	var start_nodes: Array[NodeDef] = []
	for n: NodeDef in ep.nodes:
		if n.id.strip_edges().is_empty():
			issues.append(
				_issue(SEVERITY_ERROR, ep.id, n.id, "EMPTY_NODE_ID", _t("Node has an empty ID."))
			)
		elif not EpisodeDef.is_valid_id(n.id):
			issues.append(
				_issue(
					SEVERITY_ERROR,
					ep.id,
					n.id,
					"INVALID_NODE_ID",
					_t("Node ID '%s' contains invalid characters (allowed: A-Z, a-z, 0-9, _, -).")
					% n.id,
				)
			)
			if not nodes_by_id.has(n.id):
				nodes_by_id[n.id] = n
		elif nodes_by_id.has(n.id):
			issues.append(
				_issue(
					SEVERITY_ERROR,
					ep.id,
					n.id,
					"DUPLICATE_NODE_ID",
					_t("Duplicate node ID: '%s'.") % n.id,
				)
			)
		else:
			nodes_by_id[n.id] = n

		if n.node_type == NodeDef.TYPE_START:
			start_nodes.append(n)

	if start_nodes.is_empty():
		issues.append(
			_issue(
				SEVERITY_ERROR,
				ep.id,
				"",
				"MISSING_START",
				_t("Episode '%s' has no START node.") % ep.id,
			)
		)
	elif start_nodes.size() > 1:
		for i: int in range(1, start_nodes.size()):
			var extra: NodeDef = start_nodes[i]
			issues.append(
				_issue(
					SEVERITY_ERROR,
					ep.id,
					extra.id,
					"MULTIPLE_START",
					_t("Episode '%s' has more than one START node (extra: '%s').")
					% [ep.id, extra.id],
				)
			)

	# 2. Connection validity + adjacency map for BFS & instant-loop detection
	var adj: Dictionary[String, PackedStringArray] = { }
	for n: NodeDef in ep.nodes:
		adj[n.id] = PackedStringArray()

	for c: ConnectionDef in ep.connections:
		if not nodes_by_id.has(c.from_node) or not nodes_by_id.has(c.to_node):
			issues.append(
				_issue(
					SEVERITY_ERROR,
					ep.id,
					c.from_node,
					"DANGLING_CONNECTION",
					_t("Connection '%s' -> '%s' points to a missing node.")
					% [c.from_node, c.to_node],
				)
			)
			continue

		var from_nd: NodeDef = nodes_by_id[c.from_node]
		var to_nd: NodeDef = nodes_by_id[c.to_node]
		if to_nd.node_type == NodeDef.TYPE_START:
			issues.append(
				_issue(
					SEVERITY_ERROR,
					ep.id,
					c.to_node,
					"CONNECTION_TO_START",
					_t("Connection '%s' -> '%s' cannot enter a START node.")
					% [c.from_node, c.to_node],
				)
			)
		if c.from_port < 0 or c.from_port >= from_nd.get_output_port_count() or c.to_port != 0:
			issues.append(
				_issue(
					SEVERITY_ERROR,
					ep.id,
					c.from_node,
					"INVALID_CONNECTION_PORT",
					_t("Connection '%s':%d -> '%s':%d uses a non-existent port.")
					% [c.from_node, c.from_port, c.to_node, c.to_port],
				)
			)
			continue

		var outs: PackedStringArray = adj[c.from_node]
		if not outs.has(c.to_node):
			var _a: bool = outs.append(c.to_node)
			adj[c.from_node] = outs

	# 3. Unreachable nodes (BFS from START)
	if not start_nodes.is_empty():
		var visited: Dictionary[String, bool] = { }
		var queue: Array[String] = []
		for st: NodeDef in start_nodes:
			visited[st.id] = true
			queue.append(st.id)

		var head: int = 0
		while head < queue.size():
			var cur_id: String = queue[head]
			head += 1
			if adj.has(cur_id):
				var neighbors: PackedStringArray = adj[cur_id]
				for nxt: String in neighbors:
					if not visited.has(nxt):
						visited[nxt] = true
						queue.append(nxt)

		for n: NodeDef in ep.nodes:
			if not visited.has(n.id):
				issues.append(
					_issue(
						SEVERITY_ERROR,
						ep.id,
						n.id,
						"UNREACHABLE_NODE",
						_t("Node '%s' is unreachable from START.") % n.id,
					)
				)

	# 4. Instant-step infinite loop detection (cycles containing only non-pausing nodes)
	_detect_instant_loops(ep, nodes_by_id, adj, issues)

	# 5. Per-node semantic, port, reference, and length checks
	for n: NodeDef in ep.nodes:
		_validate_node(project, ep, n, src_lang, act_lang, issues)


static func _is_non_pausing_node(n: NodeDef) -> bool:
	match n.node_type:
		NodeDef.TYPE_START, NodeDef.TYPE_BRANCH, NodeDef.TYPE_SET_VAR:
			return true
		NodeDef.TYPE_COMMAND:
			return not n.wait_for_result
		_:
			return false


static func _detect_instant_loops(
	ep: EpisodeDef,
	nodes_by_id: Dictionary[String, NodeDef],
	adj: Dictionary[String, PackedStringArray],
	issues: Array[Dictionary],
) -> void:
	# 0 = unvisited, 1 = on recursion stack, 2 = done
	var color: Dictionary[String, int] = { }
	var reported: Dictionary[String, bool] = { }

	for n: NodeDef in ep.nodes:
		if not _is_non_pausing_node(n):
			continue
		var st: int = color[n.id] if color.has(n.id) else 0
		if st == 0:
			_dfs_instant_loop(ep.id, n.id, nodes_by_id, adj, color, reported, issues)


static func _dfs_instant_loop(
	episode_id: String,
	node_id: String,
	nodes_by_id: Dictionary[String, NodeDef],
	adj: Dictionary[String, PackedStringArray],
	color: Dictionary[String, int],
	reported: Dictionary[String, bool],
	issues: Array[Dictionary],
) -> void:
	color[node_id] = 1
	if adj.has(node_id):
		var outs: PackedStringArray = adj[node_id]
		for nxt: String in outs:
			if not nodes_by_id.has(nxt):
				continue
			var nxt_nd: NodeDef = nodes_by_id[nxt]
			if not _is_non_pausing_node(nxt_nd):
				continue
			var nxt_color: int = color[nxt] if color.has(nxt) else 0
			if nxt_color == 1:
				if not reported.has(node_id):
					reported[node_id] = true
					issues.append(
						_issue(
							SEVERITY_ERROR,
							episode_id,
							node_id,
							"INSTANT_LOOP",
							_t("Instant infinite loop without a pause detected via '%s' -> '%s'.")
							% [node_id, nxt],
						)
					)
			elif nxt_color == 0:
				_dfs_instant_loop(episode_id, nxt, nodes_by_id, adj, color, reported, issues)
	color[node_id] = 2


static func _validate_node(
	project: StoryProject,
	ep: EpisodeDef,
	n: NodeDef,
	src_lang: String,
	act_lang: String,
	issues: Array[Dictionary],
) -> void:
	var lang_codes: PackedStringArray = _effective_language_codes(project)
	match n.node_type:
		NodeDef.TYPE_START:
			if ep.get_first_outgoing_target(n.id, 0).is_empty():
				issues.append(
					_issue(
						SEVERITY_ERROR,
						ep.id,
						n.id,
						"DEAD_END",
						_t("START node '%s' has no outgoing connection.") % n.id,
					)
				)
		NodeDef.TYPE_SPEECH:
			if ep.get_first_outgoing_target(n.id, 0).is_empty():
				issues.append(
					_issue(
						SEVERITY_ERROR,
						ep.id,
						n.id,
						"DEAD_END",
						_t("SPEECH node '%s' is a dead end (no outgoing connection).") % n.id,
					)
				)
			var src_text: String = n.get_own_text(src_lang)
			if src_text.strip_edges().is_empty():
				issues.append(
					_issue(
						SEVERITY_ERROR,
						ep.id,
						n.id,
						"EMPTY_SPEECH_TEXT",
						_t("SPEECH node '%s' has no %s text (source language).")
						% [n.id, src_lang.to_upper()],
					)
				)
			for code: String in lang_codes:
				var txt_lang: String = n.get_own_text(code)
				if txt_lang.length() > SPEECH_CHAR_LIMIT:
					issues.append(
						_issue(
							SEVERITY_WARNING,
							ep.id,
							n.id,
							"SPEECH_TOO_LONG",
							_t("Line '%s' (%s) exceeds %d characters (%d).")
							% [n.id, code.to_upper(), SPEECH_CHAR_LIMIT, txt_lang.length()],
						)
					)
			if (
				act_lang != src_lang and not src_text.is_empty()
				and n.get_own_text(act_lang).is_empty()
			):
				issues.append(
					_translation_issue(
						ep.id,
						n.id,
						"MISSING_TRANSLATION",
						_tn(
							"Node '%s': %d text not translated to %s.",
							"Node '%s': %d texts not translated to %s.",
							1,
						)
						% [n.id, 1, act_lang.to_upper()],
						act_lang,
					)
				)
			var actor: ActorDef = project.get_actor(n.actor_id)
			if actor == null:
				issues.append(
					_issue(
						SEVERITY_ERROR,
						ep.id,
						n.id,
						"UNKNOWN_ACTOR",
						_t("Node '%s' references missing actor '%s'.") % [n.id, n.actor_id],
					)
				)
			elif not n.emotion.is_empty() and not actor.has_emotion(n.emotion):
				issues.append(
					_issue(
						SEVERITY_ERROR,
						ep.id,
						n.id,
						"UNKNOWN_EMOTION",
						_t("Node '%s': emotion '%s' is not defined for actor '%s'.")
						% [n.id, n.emotion, n.actor_id],
					)
				)
		NodeDef.TYPE_CHOICE:
			if n.choices.is_empty():
				issues.append(
					_issue(
						SEVERITY_ERROR,
						ep.id,
						n.id,
						"EMPTY_CHOICES",
						_t("CHOICE node '%s' has no options.") % n.id,
					)
				)
			var seen_choice_ids: Dictionary[String, bool] = { }
			var has_unconditional_option: bool = false
			var choice_missing_count: int = 0
			var choice_source_count: int = 0
			for i: int in range(n.choices.size()):
				var ch: Dictionary = n.choices[i]
				var raw_oid: String = EvaJsonUtil.get_str(ch, "id", "").strip_edges()
				var eff_oid: String = raw_oid if not raw_oid.is_empty() else ("opt_%d" % i)
				if seen_choice_ids.has(eff_oid):
					issues.append(
						_issue(
							SEVERITY_ERROR,
							ep.id,
							n.id,
							"DUPLICATE_CHOICE_ID",
							_t("CHOICE node '%s': duplicate option ID '%s'.") % [n.id, eff_oid],
						)
					)
				else:
					seen_choice_ids[eff_oid] = true

				var src_opt: String = n.get_choice_own_text(i, src_lang)
				var cond: String = EvaJsonUtil.get_str(ch, "condition", "")
				if cond.strip_edges().is_empty():
					has_unconditional_option = true
				if src_opt.strip_edges().is_empty():
					issues.append(
						_issue(
							SEVERITY_ERROR,
							ep.id,
							n.id,
							"EMPTY_CHOICE_TEXT",
							_t("CHOICE node '%s', option #%d: no %s text (source language).")
							% [n.id, i + 1, src_lang.to_upper()],
						)
					)
				for code: String in lang_codes:
					var opt_txt: String = n.get_choice_own_text(i, code)
					if opt_txt.length() > CHOICE_CHAR_LIMIT:
						issues.append(
							_issue(
								SEVERITY_WARNING,
								ep.id,
								n.id,
								"CHOICE_TOO_LONG",
								_t("CHOICE node '%s', option #%d (%s) exceeds %d characters (%d).")
								% [
									n.id,
									i + 1,
									code.to_upper(),
									CHOICE_CHAR_LIMIT,
									opt_txt.length(),
								],
							)
						)
				if act_lang != src_lang and not src_opt.is_empty():
					choice_source_count += 1
					if n.get_choice_own_text(i, act_lang).is_empty():
						choice_missing_count += 1
				if not cond.strip_edges().is_empty():
					_validate_condition(project, ep.id, n.id, cond, issues)
				if ep.get_first_outgoing_target(n.id, i).is_empty():
					issues.append(
						_issue(
							SEVERITY_ERROR,
							ep.id,
							n.id,
							"UNCONNECTED_PORT",
							_t("CHOICE node '%s': output port #%d is not connected.")
							% [n.id, i + 1],
						)
					)
			if act_lang != src_lang and choice_missing_count > 0:
				issues.append(
					_translation_issue(
						ep.id,
						n.id,
						"MISSING_TRANSLATION",
						_tn(
							"Node '%s': %d of %d option not translated to %s.",
							"Node '%s': %d of %d options not translated to %s.",
							choice_missing_count,
						)
						% [n.id, choice_missing_count, choice_source_count, act_lang.to_upper()],
						act_lang,
					)
				)
			if not n.choices.is_empty() and not has_unconditional_option:
				issues.append(
					_issue(
						SEVERITY_WARNING,
						ep.id,
						n.id,
						"NO_UNCONDITIONAL_CHOICE",
						_t(
							"CHOICE node '%s': every option has a condition — if all are false, no option will be available."
						)
						% n.id,
					)
				)
		NodeDef.TYPE_BRANCH:
			for i: int in range(n.branches.size()):
				var br: Dictionary = n.branches[i]
				var cond: String = EvaJsonUtil.get_str(br, "condition", "")
				if cond.strip_edges().is_empty():
					issues.append(
						_issue(
							SEVERITY_ERROR,
							ep.id,
							n.id,
							"EMPTY_BRANCH_CONDITION",
							_t("BRANCH node '%s': branch #%d has an empty condition.")
							% [n.id, i + 1],
						)
					)
				else:
					_validate_condition(project, ep.id, n.id, cond, issues)
				if ep.get_first_outgoing_target(n.id, i).is_empty():
					issues.append(
						_issue(
							SEVERITY_ERROR,
							ep.id,
							n.id,
							"UNCONNECTED_PORT",
							_t("BRANCH node '%s': branch port #%d is not connected.")
							% [n.id, i + 1],
						)
					)
			var else_port: int = n.branches.size()
			if ep.get_first_outgoing_target(n.id, else_port).is_empty():
				issues.append(
					_issue(
						SEVERITY_ERROR,
						ep.id,
						n.id,
						"UNCONNECTED_PORT",
						_t("BRANCH node '%s': 'else' port is not connected.") % n.id,
					)
				)
		NodeDef.TYPE_SET_VAR:
			if ep.get_first_outgoing_target(n.id, 0).is_empty():
				issues.append(
					_issue(
						SEVERITY_ERROR,
						ep.id,
						n.id,
						"DEAD_END",
						_t("SET_VAR node '%s' is a dead end (no outgoing connection).") % n.id,
					)
				)
			var vdef: VarDef = project.get_variable(n.var_id)
			if vdef == null:
				issues.append(
					_issue(
						SEVERITY_ERROR,
						ep.id,
						n.id,
						"UNKNOWN_VARIABLE",
						_t("SET_VAR node '%s' references missing variable '%s'.") % [n.id, n.var_id],
					)
				)
			if not NodeDef.VALID_OPS.has(n.op):
				issues.append(
					_issue(
						SEVERITY_ERROR,
						ep.id,
						n.id,
						"INVALID_OP",
						_t("SET_VAR node '%s' uses an invalid operator '%s'.") % [n.id, n.op],
					)
				)
			elif vdef != null:
				if (
					(vdef.var_type == VarDef.TYPE_BOOL and n.op != "=")
					or (vdef.var_type == VarDef.TYPE_STRING and n.op == "-=")
				):
					issues.append(
						_issue(
							SEVERITY_WARNING,
							ep.id,
							n.id,
							"INCOMPATIBLE_OP",
							_t(
								"SET_VAR node '%s': operator '%s' is incompatible with type '%s' of variable '%s'."
							)
							% [n.id, n.op, vdef.var_type, vdef.id],
						)
					)
		NodeDef.TYPE_COMMAND:
			if ep.get_first_outgoing_target(n.id, 0).is_empty():
				issues.append(
					_issue(
						SEVERITY_ERROR,
						ep.id,
						n.id,
						"DEAD_END",
						_t("COMMAND node '%s' is a dead end (no outgoing connection).") % n.id,
					)
				)
			if not project.has_command(n.command_id):
				issues.append(
					_issue(
						SEVERITY_ERROR,
						ep.id,
						n.id,
						"UNKNOWN_COMMAND",
						_t("COMMAND node '%s' references missing command '%s'.")
						% [n.id, n.command_id],
					)
				)
			if not EvaJsonUtil.is_valid_json_object(n.payload_json):
				issues.append(
					_issue(
						SEVERITY_ERROR,
						ep.id,
						n.id,
						"INVALID_PAYLOAD_JSON",
						_t("COMMAND node '%s': invalid JSON in payload_json.") % n.id,
					)
				)
		NodeDef.TYPE_END:
			if not n.next_episode_id.is_empty() and not project.has_episode(n.next_episode_id):
				issues.append(
					_issue(
						SEVERITY_ERROR,
						ep.id,
						n.id,
						"UNKNOWN_NEXT_EPISODE",
						_t("END node '%s' references missing episode '%s'.")
						% [n.id, n.next_episode_id],
					)
				)
		_:
			pass


static func _validate_condition(
	project: StoryProject,
	episode_id: String,
	node_id: String,
	cond: String,
	issues: Array[Dictionary],
) -> void:
	var parsed: Dictionary = EvaConditionEval.parse_condition(cond)
	if not EvaJsonUtil.get_bool(parsed, "valid", false):
		issues.append(
			_issue(
				SEVERITY_ERROR,
				episode_id,
				node_id,
				"INVALID_CONDITION",
				_t("Node '%s': invalid condition syntax '%s'.") % [node_id, cond],
			)
		)
		return
	var var_id: String = EvaJsonUtil.get_str(parsed, "var_id", "")
	if not var_id.is_empty() and not project.has_variable(var_id):
		issues.append(
			_issue(
				SEVERITY_ERROR,
				episode_id,
				node_id,
				"UNKNOWN_VARIABLE",
				_t("Node '%s': condition references missing variable '%s'.") % [node_id, var_id],
			)
		)


static func _issue(
	severity: String,
	episode_id: String,
	node_id: String,
	code: String,
	message: String,
) -> Dictionary:
	return {
		"severity": severity,
		"episode_id": episode_id,
		"node_id": node_id,
		"code": code,
		"message": message,
	}


static func _translation_issue(
	episode_id: String,
	node_id: String,
	code: String,
	message: String,
	language: String,
	actor_id: String = "",
) -> Dictionary:
	var out: Dictionary = _issue(SEVERITY_WARNING, episode_id, node_id, code, message)
	out["language"] = language
	if not actor_id.is_empty():
		out["actor_id"] = actor_id
	return out
