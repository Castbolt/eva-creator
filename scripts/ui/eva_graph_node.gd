class_name EvaGraphNode
extends GraphNode

var node_def_id: String = ""
var _node_type: String = NodeDef.TYPE_SPEECH
var _sim_active: bool = false
var _has_voice: bool = false
var _mcp_pulse_weight: float = 0.0
var _animating_position: bool = false
var _last_slot_count: int = 0
var _summary_label: Label = null
var _audio_badge_label: Label = null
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
	custom_minimum_size = Vector2(240.0, 0.0)
	title = _format_title(nd)

	_apply_node_style()
	_rebuild_slots(nd, project)


func update_in_place(nd: NodeDef, project: StoryProject) -> bool:
	node_def_id = nd.id
	_has_voice = nd.node_type == NodeDef.TYPE_SPEECH and nd.has_voice_clips()
	title = _format_title(nd)
	var desired_slots: int = maxi(1, nd.get_output_port_count())
	if nd.node_type != _node_type or desired_slots != _last_slot_count:
		_node_type = nd.node_type
		_apply_node_style()
		_rebuild_slots(nd, project)
		return false

	if nd.node_type == NodeDef.TYPE_CHOICE or nd.node_type == NodeDef.TYPE_BRANCH:
		var out_count: int = nd.get_output_port_count()
		for i: int in range(_port_labels.size()):
			var lbl: Label = _port_labels[i]
			if i < out_count:
				lbl.text = nd.get_output_port_label(i)
			else:
				lbl.text = "(нет вариантов)"
	else:
		if _summary_label != null:
			_summary_label.text = _build_summary_text(nd, project)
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
	var base: String = "[%s] %s" % [EvaEditorTheme.get_node_type_label(nd.node_type), nd.id]
	if nd.node_type == NodeDef.TYPE_SPEECH and nd.has_voice_clips():
		return "%s [WAV]" % base
	return base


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
	_audio_badge_label = null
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
			row.custom_minimum_size = Vector2(220.0, 22.0)
			var lbl: Label = Label.new()
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			lbl.clip_text = true
			if i < out_count:
				lbl.text = nd.get_output_port_label(i)
			else:
				lbl.text = "(нет вариантов)"
				lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
			row.add_child(lbl)
			add_child(row)
			_port_labels.append(lbl)
			var left_on: bool = has_in and i == 0
			var right_on: bool = i < out_count
			set_slot(i, left_on, 0, EvaEditorTheme.PORT_COLOR_FLOW, right_on, 0, out_color)
		return

	_last_slot_count = 1
	var body_box: VBoxContainer = VBoxContainer.new()
	body_box.custom_minimum_size = Vector2(220.0, 26.0)
	body_box.add_theme_constant_override("separation", 3)

	_summary_label = Label.new()
	_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary_label.custom_minimum_size = Vector2(220.0, 26.0)
	_summary_label.text = _build_summary_text(nd, project)
	body_box.add_child(_summary_label)

	if nd.node_type == NodeDef.TYPE_SPEECH:
		_audio_badge_label = Label.new()
		_audio_badge_label.add_theme_color_override("font_color", EvaEditorTheme.TEXT_AUDIO)
		body_box.add_child(_audio_badge_label)
		_refresh_audio_badge(nd)

	add_child(body_box)
	set_slot(0, has_in, 0, EvaEditorTheme.PORT_COLOR_FLOW, out_count > 0, 0, out_color)


func _refresh_audio_badge(nd: NodeDef) -> void:
	if _audio_badge_label == null:
		return
	if nd.node_type == NodeDef.TYPE_SPEECH and nd.has_voice_clips():
		var locales: Array[String] = []
		for k: String in nd.voice_clips.keys():
			locales.append(k)
		locales.sort()
		_audio_badge_label.text = "WAV: %s" % ", ".join(PackedStringArray(locales))
		_audio_badge_label.visible = true
	else:
		_audio_badge_label.text = ""
		_audio_badge_label.visible = false


func _port_color_for_type(node_type: String) -> Color:
	if node_type == NodeDef.TYPE_CHOICE:
		return EvaEditorTheme.PORT_COLOR_CHOICE
	if node_type == NodeDef.TYPE_BRANCH:
		return EvaEditorTheme.PORT_COLOR_BRANCH
	return EvaEditorTheme.PORT_COLOR_FLOW


func _build_summary_text(nd: NodeDef, project: StoryProject) -> String:
	match nd.node_type:
		NodeDef.TYPE_START:
			return "Точка входа эпизода"
		NodeDef.TYPE_SPEECH:
			var spk_name: String = nd.actor_id
			if project != null:
				var actor: ActorDef = project.get_actor(nd.actor_id)
				if actor != null:
					spk_name = actor.display_name
			var header: String = (
				spk_name if nd.emotion.is_empty() else "%s (%s)" % [spk_name, nd.emotion]
			)
			var snippet: String = nd.text_ru.replace("\n", " ")
			if snippet.length() > 70:
				snippet = snippet.substr(0, 67) + "..."
			if snippet.is_empty():
				snippet = "(пустой текст)"
			return "%s:\n%s" % [header, snippet]
		NodeDef.TYPE_SET_VAR:
			return "%s %s %s" % [nd.var_id, nd.op, nd.value]
		NodeDef.TYPE_COMMAND:
			var wait_tag: String = "ждать ответ" if nd.wait_for_result else "без ожидания"
			return "%s (%s)" % [nd.command_id, wait_tag]
		NodeDef.TYPE_END:
			if nd.next_episode_id.is_empty():
				return "Конец сценария"
			return "Переход к: %s" % nd.next_episode_id
		_:
			return nd.id


static func _kill_tween(tw: Tween) -> void:
	if tw != null and tw.is_valid():
		tw.kill()
