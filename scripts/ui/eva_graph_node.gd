class_name EvaGraphNode
extends GraphNode
## Canvas card of one scenario node. Previews follow `preview_language` (the scenario
## language); missing text falls back to the other language in italic muted type.

const CARD_WIDTH: float = 228.0
const SNIPPET_MAX: int = 90

## Scenario language of the previews ("ru" / "en"); set before setup_from_def().
var preview_language: String = StoryProject.DEFAULT_SCENARIO_LANGUAGE
var node_def_id: String = ""
var _node_type: String = NodeDef.TYPE_SPEECH
var _sim_active: bool = false
var _has_voice: bool = false
var _mcp_pulse_weight: float = 0.0
var _animating_position: bool = false
var _last_slot_count: int = 0
var _summary_label: Label = null
var _voice_icon: TextureRect = null
var _port_labels: Array[Label] = []
var _entrance_tween: Tween = null
var _pulse_tween: Tween = null


func _exit_tree() -> void:
	_kill_tween(_entrance_tween)
	_entrance_tween = null
	_kill_tween(_pulse_tween)
	_pulse_tween = null


func setup_from_def(nd: NodeDef, project: StoryProject, graph_name: String = "") -> void:
	node_def_id = nd.id
	name = graph_name if not graph_name.is_empty() else nd.id
	_node_type = nd.node_type
	_has_voice = nd.node_type == NodeDef.TYPE_SPEECH and nd.has_voice_clips()
	position_offset = nd.position
	resizable = false
	custom_minimum_size = Vector2(CARD_WIDTH, 0.0)
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	title = _format_title(nd)
	_ensure_voice_icon()

	_apply_node_style()
	_rebuild_slots(nd, project)


func update_in_place(nd: NodeDef, project: StoryProject) -> bool:
	node_def_id = nd.id
	_has_voice = nd.node_type == NodeDef.TYPE_SPEECH and nd.has_voice_clips()
	title = _format_title(nd)
	_ensure_voice_icon()
	var desired_slots: int = maxi(1, nd.get_output_port_count())
	if nd.node_type != _node_type or desired_slots != _last_slot_count:
		_node_type = nd.node_type
		_apply_node_style()
		_rebuild_slots(nd, project)
		return false

	if nd.node_type == NodeDef.TYPE_CHOICE or nd.node_type == NodeDef.TYPE_BRANCH:
		for i: int in range(_port_labels.size()):
			var lbl: Label = _port_labels[i]
			_apply_port_label(lbl, nd, i)
	else:
		_apply_summary(nd, project)
		_refresh_audio_badge(nd)
	return true


func set_sim_active(active: bool) -> void:
	if _sim_active == active:
		return
	_sim_active = active
	_apply_node_style()


func is_animating_position() -> bool:
	return _animating_position


func set_animating_position(animating: bool) -> void:
	_animating_position = animating


func cancel_position_animations() -> void:
	_kill_tween(_entrance_tween)
	_entrance_tween = null
	_animating_position = false
	modulate.a = 1.0
	scale = Vector2.ONE


func play_entrance_animation() -> void:
	if not is_inside_tree():
		return
	cancel_position_animations()
	var target_pos: Vector2 = position_offset
	_animating_position = true
	modulate.a = 0.0
	position_offset = target_pos + Vector2(0.0, 22.0)

	var tw: Tween = create_tween()
	_entrance_tween = tw
	var _p: Tween = tw.set_parallel(true)
	var _t1: PropertyTweener = (
		tw
		.tween_property(self, "modulate:a", 1.0, 0.28)
		.set_trans(Tween.TRANS_CUBIC)
		.set_ease(Tween.EASE_OUT)
	)
	var _t2: PropertyTweener = (
		tw
		.tween_property(self, "position_offset", target_pos, 0.28)
		.set_trans(Tween.TRANS_CUBIC)
		.set_ease(Tween.EASE_OUT)
	)
	var _fin: int = tw.finished.connect(
		func() -> void:
			if _entrance_tween != tw:
				return
			_entrance_tween = null
			_animating_position = false
			position_offset = target_pos
			modulate.a = 1.0,
	)


func trigger_mcp_pulse() -> void:
	if not is_inside_tree():
		return
	_kill_tween(_pulse_tween)
	_set_mcp_pulse_weight(1.0)
	_pulse_tween = create_tween()
	var _hold: IntervalTweener = _pulse_tween.tween_interval(0.25)
	var _fade: MethodTweener = (
		_pulse_tween
		.tween_method(_set_mcp_pulse_weight, 1.0, 0.0, 0.85)
		.set_trans(Tween.TRANS_QUAD)
		.set_ease(Tween.EASE_OUT)
	)


func _set_mcp_pulse_weight(weight: float) -> void:
	_mcp_pulse_weight = clampf(weight, 0.0, 1.0)
	_apply_node_style()


func _format_title(nd: NodeDef) -> String:
	return "%s   %s" % [EvaEditorTheme.get_node_type_label(nd.node_type), nd.id]


func _ensure_voice_icon() -> void:
	if _voice_icon == null:
		_voice_icon = TextureRect.new()
		_voice_icon.name = "VoiceIcon"
		_voice_icon.texture = EvaEditorTheme.icon("volume-2")
		_voice_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_voice_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_voice_icon.custom_minimum_size = Vector2(
			float(EvaEditorTheme.ICON_SIZE_STATUS),
			float(EvaEditorTheme.ICON_SIZE_STATUS),
		)
		_voice_icon.modulate = EvaEditorTheme.TEXT_AUDIO
		_voice_icon.tooltip_text = "Voice clips bound"
		get_titlebar_hbox().add_child(_voice_icon)
	_voice_icon.visible = _has_voice


func _apply_node_style() -> void:
	var header_col: Color = EvaEditorTheme.get_node_header_color(_node_type)
	var base_border: Color = (
		EvaEditorTheme.BORDER_SIM_ACTIVE if _sim_active else EvaEditorTheme.BORDER_SUBTLE
	)
	var sel_base_border: Color = (
		EvaEditorTheme.BORDER_SIM_ACTIVE if _sim_active else EvaEditorTheme.BORDER_ACCENT
	)
	var border_col: Color = base_border.lerp(EvaEditorTheme.BORDER_MCP_PULSE, _mcp_pulse_weight)
	var sel_border_col: Color = sel_base_border.lerp(
		EvaEditorTheme.BORDER_MCP_PULSE,
		_mcp_pulse_weight,
	)
	var pulse_w: int = 3 if _mcp_pulse_weight > 0.15 else (2 if _mcp_pulse_weight > 0.01 else 1)
	var border_w: int = maxi(3 if _sim_active else 1, pulse_w)
	var sel_border_w: int = maxi(3 if _sim_active else 2, pulse_w)

	var title_bg: Color = header_col.lerp(
		EvaEditorTheme.BORDER_MCP_PULSE.darkened(0.45),
		_mcp_pulse_weight * 0.45,
	)
	var title_sb: StyleBoxFlat = EvaEditorTheme.make_flat_box(
		title_bg,
		border_col,
		border_w,
		4,
		8,
		5,
	)
	title_sb.corner_radius_bottom_left = 0
	title_sb.corner_radius_bottom_right = 0

	var title_sel_sb: StyleBoxFlat = EvaEditorTheme.make_flat_box(
		title_bg.lightened(0.14),
		sel_border_col,
		sel_border_w,
		4,
		8,
		5,
	)
	title_sel_sb.corner_radius_bottom_left = 0
	title_sel_sb.corner_radius_bottom_right = 0

	var body_sb: StyleBoxFlat = EvaEditorTheme.make_flat_box(
		EvaEditorTheme.BG_CARD,
		border_col,
		border_w,
		4,
		8,
		6,
	)
	body_sb.corner_radius_top_left = 0
	body_sb.corner_radius_top_right = 0

	var body_sel_sb: StyleBoxFlat = EvaEditorTheme.make_flat_box(
		EvaEditorTheme.BG_CARD.lightened(0.06),
		sel_border_col,
		sel_border_w,
		4,
		8,
		6,
	)
	body_sel_sb.corner_radius_top_left = 0
	body_sel_sb.corner_radius_top_right = 0

	add_theme_stylebox_override("titlebar", title_sb)
	add_theme_stylebox_override("titlebar_selected", title_sel_sb)
	add_theme_stylebox_override("panel", body_sb)
	add_theme_stylebox_override("panel_selected", body_sel_sb)


func _rebuild_slots(nd: NodeDef, project: StoryProject) -> void:
	clear_all_slots()
	_summary_label = null
	_port_labels.clear()
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()

	var has_in: bool = nd.has_input_port()
	var out_count: int = nd.get_output_port_count()
	var out_color: Color = _port_color_for_type(nd.node_type)

	if nd.node_type == NodeDef.TYPE_CHOICE or nd.node_type == NodeDef.TYPE_BRANCH:
		var row_count: int = maxi(1, out_count)
		_last_slot_count = row_count
		for i: int in range(row_count):
			var row: HBoxContainer = HBoxContainer.new()
			row.custom_minimum_size = Vector2(CARD_WIDTH - 20.0, 22.0)
			var lbl: Label = Label.new()
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			lbl.clip_text = true
			lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			_apply_port_label(lbl, nd, i)
			row.add_child(lbl)
			add_child(row)
			_port_labels.append(lbl)
			var left_on: bool = has_in and i == 0
			var right_on: bool = i < out_count
			set_slot(i, left_on, 0, EvaEditorTheme.PORT_COLOR_FLOW, right_on, 0, out_color)
		return

	_last_slot_count = 1
	var body_box: VBoxContainer = VBoxContainer.new()
	body_box.custom_minimum_size = Vector2(CARD_WIDTH - 20.0, 26.0)
	body_box.add_theme_constant_override("separation", 3)

	_summary_label = Label.new()
	_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary_label.custom_minimum_size = Vector2(CARD_WIDTH - 20.0, 26.0)
	_summary_label.max_lines_visible = 5
	_summary_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	body_box.add_child(_summary_label)
	_apply_summary(nd, project)

	add_child(body_box)
	set_slot(0, has_in, 0, EvaEditorTheme.PORT_COLOR_FLOW, out_count > 0, 0, out_color)


func _refresh_audio_badge(nd: NodeDef) -> void:
	_has_voice = nd.node_type == NodeDef.TYPE_SPEECH and nd.has_voice_clips()
	if _voice_icon == null:
		return
	_voice_icon.visible = _has_voice
	if _has_voice:
		var locales: Array[String] = []
		for k: String in nd.voice_clips.keys():
			locales.append(k)
		locales.sort()
		_voice_icon.tooltip_text = tr("Voice clips: %s") % ", ".join(PackedStringArray(locales))


func get_summary_text() -> String:
	return _summary_label.text if _summary_label != null else ""


func get_port_label_texts() -> Array[String]:
	var out: Array[String] = []
	for lbl: Label in _port_labels:
		out.append(lbl.text)
	return out


func _apply_summary(nd: NodeDef, project: StoryProject) -> void:
	if _summary_label == null:
		return
	_summary_label.text = _build_summary_text(nd, project)
	var fallback: bool = (
		nd.node_type == NodeDef.TYPE_SPEECH and nd.is_text_fallback(preview_language)
	)
	_set_fallback_style(_summary_label, fallback)


func _apply_port_label(lbl: Label, nd: NodeDef, i: int) -> void:
	var fallback: bool = false
	var out_count: int = nd.get_output_port_count()
	if i >= out_count:
		lbl.text = tr("(no options)")
		lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
		return
	if nd.node_type == NodeDef.TYPE_CHOICE:
		var txt: String = nd.get_choice_text(i, preview_language)
		if txt.is_empty():
			txt = EvaJsonUtil.get_str(nd.choices[i], "id", tr("Option %d") % (i + 1))
		lbl.text = "%d. %s" % [i + 1, txt]
		fallback = nd.is_choice_text_fallback(i, preview_language)
	elif nd.node_type == NodeDef.TYPE_BRANCH and i < nd.branches.size():
		var raw: String = nd.get_output_port_label(i, preview_language)
		lbl.text = raw if raw != "Branch %d" % (i + 1) else tr("Branch %d") % (i + 1)
	elif nd.node_type == NodeDef.TYPE_BRANCH:
		lbl.text = "else"
	else:
		lbl.text = tr("Next")
	lbl.tooltip_text = lbl.text
	_set_fallback_style(lbl, fallback)


static func _set_fallback_style(lbl: Label, fallback: bool) -> void:
	if fallback:
		lbl.add_theme_font_override("font", EvaEditorTheme.italic_font())
		lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	else:
		lbl.remove_theme_font_override("font")
		lbl.remove_theme_color_override("font_color")


func _port_color_for_type(node_type: String) -> Color:
	if node_type == NodeDef.TYPE_CHOICE:
		return EvaEditorTheme.PORT_COLOR_CHOICE
	if node_type == NodeDef.TYPE_BRANCH:
		return EvaEditorTheme.PORT_COLOR_BRANCH
	return EvaEditorTheme.PORT_COLOR_FLOW


func _build_summary_text(nd: NodeDef, project: StoryProject) -> String:
	match nd.node_type:
		NodeDef.TYPE_START:
			return tr("Episode entry point")
		NodeDef.TYPE_SPEECH:
			var spk_name: String = nd.actor_id
			if project != null:
				var actor: ActorDef = project.get_actor(nd.actor_id)
				if actor != null:
					spk_name = actor.display_name
			var header: String = (
				spk_name if nd.emotion.is_empty() else "%s (%s)" % [spk_name, nd.emotion]
			)
			var snippet: String = nd.get_text(preview_language).replace("\n", " ")
			if snippet.length() > SNIPPET_MAX:
				snippet = snippet.substr(0, SNIPPET_MAX - 1) + "…"
			if snippet.is_empty():
				snippet = tr("(empty text)")
			return "%s:\n%s" % [header, snippet]
		NodeDef.TYPE_SET_VAR:
			return "%s %s %s" % [nd.var_id, nd.op, nd.value]
		NodeDef.TYPE_COMMAND:
			var wait_tag: String = tr("wait for result") if nd.wait_for_result else tr("no wait")
			return "%s (%s)" % [nd.command_id, wait_tag]
		NodeDef.TYPE_END:
			if nd.next_episode_id.is_empty():
				return tr("End of scenario")
			return tr("Go to: %s") % nd.next_episode_id
		_:
			return nd.id


static func _kill_tween(tw: Tween) -> void:
	if tw != null and tw.is_valid():
		tw.kill()
