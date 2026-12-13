class_name EvaGraphNode
extends GraphNode
## Canvas card of one scenario node. Previews follow `preview_language` (the scenario
## language); missing text falls back to the other language in italic muted type.

const CARD_WIDTH: float = 228.0
const TITLEBAR_HEIGHT: float = 32.0
const TITLEBAR_CONTENT_H: float = 18.0
const TITLEBAR_PAD_TOP: int = 8
const TITLEBAR_PAD_BOTTOM: int = 6
const SNIPPET_MAX: int = 90
const PORT_SQUARE_SIZE: float = 8.0
const PORT_RING_SIZE: float = 14.0
const PORT_STROKE_MAX: float = 2.5

## Active language of the previews; set before setup_from_def().
var preview_language: String = StoryProject.DEFAULT_SCENARIO_LANGUAGE
var _source_language: String = ""
var node_def_id: String = ""
var _node_type: String = NodeDef.TYPE_SPEECH
var _sim_active: bool = false
var _has_voice: bool = false
var _mcp_pulse_weight: float = 0.0
var _animating_position: bool = false
var _last_slot_count: int = 0
var _last_selected_visual: bool = false
var _summary_text_cache: String = ""
var _speaker_label: Label = null
var _summary_label: Label = null
var _category_marker: PanelContainer = null
var _category_icon: TextureRect = null
var _node_id_label: Label = null
## Full node ID; the label shows it elided with an ellipsis when the header is narrow.
var _node_id_full: String = ""
var _voice_icon: TextureRect = null
var _missing_marker: CenterContainer = null
var _missing_icon: TextureRect = null
var _live_tag: PanelContainer = null
var _mcp_tag: PanelContainer = null
var _port_labels: Array[Label] = []
var _entrance_tween: Tween = null
var _pulse_tween: Tween = null
var _connected_in: Dictionary[int, bool] = { }
var _connected_out: Dictionary[int, bool] = { }
var _hot_in: Dictionary[int, bool] = { }
var _hot_out: Dictionary[int, bool] = { }
var _invalid_in: Dictionary[int, bool] = { }
var _invalid_out: Dictionary[int, bool] = { }


func _ready() -> void:
	var _cs: int = node_selected.connect(_sync_selected_visual)
	var _cd: int = node_deselected.connect(_sync_selected_visual)


func _exit_tree() -> void:
	_kill_tween(_entrance_tween)
	_entrance_tween = null
	_kill_tween(_pulse_tween)
	_pulse_tween = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAW and selected != _last_selected_visual:
		_sync_selected_visual()


func _draw() -> void:
	var header_bottom: float = get_titlebar_height()
	if header_bottom <= 3.0 or size.x <= 4.0:
		return
	var border_col: Color = _current_outer_border_color(selected)
	var border_w: float = float(_current_outer_border_width(selected))
	var top_y: float = 3.0
	var h: float = maxf(0.0, header_bottom - top_y)
	if h > 0.0:
		draw_rect(Rect2(0.0, top_y, border_w, h), border_col, true)
		draw_rect(Rect2(size.x - border_w, top_y, border_w, h), border_col, true)
	var inner_w: float = maxf(0.0, size.x - border_w * 2.0)
	if selected and inner_w > 0.0:
		# §0.3: always-on 2 px ACCENT bar at bottom of selected header (never depends on border).
		draw_rect(Rect2(border_w, header_bottom - 2.0, inner_w, 2.0), EvaEditorTheme.ACCENT, true)
	# §5: 1 px BG_DEEP seam separating header from body.
	draw_line(
		Vector2(border_w, header_bottom),
		Vector2(size.x - border_w, header_bottom),
		EvaEditorTheme.BG_DEEP,
		1.0,
	)


func _draw_port(slot_index: int, position: Vector2i, left: bool, color: Color) -> void:
	var port_idx: int = _slot_to_port_index(left, slot_index)
	var parent_ge: GraphEdit = get_parent() as GraphEdit
	var z: float = parent_ge.zoom if parent_ge != null else 1.0
	var stroke: float = clampf(1.0 / maxf(z, 0.05), 1.0, PORT_STROKE_MAX)
	var pos: Vector2 = Vector2(position)
	var half: float = PORT_SQUARE_SIZE * 0.5
	var port_rect: Rect2 = Rect2(
		pos - Vector2(half, half),
		Vector2(PORT_SQUARE_SIZE, PORT_SQUARE_SIZE),
	)
	var is_invalid: bool = port_idx >= 0 and is_port_invalid(left, port_idx)
	var is_connected: bool = port_idx >= 0 and is_port_connected(left, port_idx)
	var is_hot: bool = port_idx >= 0 and is_port_hot(left, port_idx)

	if is_invalid:
		draw_rect(port_rect, EvaEditorTheme.BG_DEEP, true)
		draw_rect(port_rect, EvaEditorTheme.TEXT_ERROR, false, stroke)
		var x_half: float = 2.0
		draw_line(
			pos + Vector2(-x_half, -x_half),
			pos + Vector2(x_half, x_half),
			EvaEditorTheme.TEXT_ERROR,
			stroke,
		)
		draw_line(
			pos + Vector2(-x_half, x_half),
			pos + Vector2(x_half, -x_half),
			EvaEditorTheme.TEXT_ERROR,
			stroke,
		)
		return

	if is_connected:
		draw_rect(port_rect, color, true)
	else:
		draw_rect(port_rect, EvaEditorTheme.BG_DEEP, true)
		draw_rect(port_rect, color, false, stroke)

	if is_hot:
		var ring_half: float = PORT_RING_SIZE * 0.5
		var ring_rect: Rect2 = Rect2(
			pos - Vector2(ring_half, ring_half),
			Vector2(PORT_RING_SIZE, PORT_RING_SIZE),
		)
		draw_rect(ring_rect, EvaEditorTheme.TEXT_PRIMARY, false, stroke)


func set_port_connected(left: bool, port: int, connected: bool) -> void:
	var store: Dictionary[int, bool] = _connected_in if left else _connected_out
	var prev: bool = store.get(port, false)
	if prev == connected:
		return
	if connected:
		store[port] = true
	else:
		var _erased: bool = store.erase(port)
	queue_redraw()


func is_port_connected(left: bool, port: int) -> bool:
	var store: Dictionary[int, bool] = _connected_in if left else _connected_out
	return store.get(port, false)


func set_port_hot(left: bool, port: int, hot: bool) -> void:
	var store: Dictionary[int, bool] = _hot_in if left else _hot_out
	var prev: bool = store.get(port, false)
	if prev == hot:
		return
	if hot:
		store[port] = true
	else:
		var _erased: bool = store.erase(port)
	queue_redraw()


func is_port_hot(left: bool, port: int) -> bool:
	var store: Dictionary[int, bool] = _hot_in if left else _hot_out
	return store.get(port, false)


func set_port_invalid(left: bool, port: int, invalid: bool) -> void:
	var store: Dictionary[int, bool] = _invalid_in if left else _invalid_out
	var prev: bool = store.get(port, false)
	if prev == invalid:
		return
	if invalid:
		store[port] = true
	else:
		var _erased: bool = store.erase(port)
	queue_redraw()


func is_port_invalid(left: bool, port: int) -> bool:
	var store: Dictionary[int, bool] = _invalid_in if left else _invalid_out
	return store.get(port, false)


func clear_port_interaction_states() -> void:
	if (
		_hot_in.is_empty() and _hot_out.is_empty()
		and _invalid_in.is_empty() and _invalid_out.is_empty()
	):
		return
	_hot_in.clear()
	_hot_out.clear()
	_invalid_in.clear()
	_invalid_out.clear()
	queue_redraw()


func _slot_to_port_index(left: bool, slot_index: int) -> int:
	if left:
		for p: int in range(get_input_port_count()):
			if get_input_port_slot(p) == slot_index:
				return p
		return -1
	for p: int in range(get_output_port_count()):
		if get_output_port_slot(p) == slot_index:
			return p
	return -1


func setup_from_def(nd: NodeDef, project: StoryProject, graph_name: String = "") -> void:
	node_def_id = nd.id
	name = graph_name if not graph_name.is_empty() else nd.id
	_node_type = nd.node_type
	_source_language = project.source_language if project != null else ""
	_has_voice = nd.node_type == NodeDef.TYPE_SPEECH and nd.has_voice_clips()
	position_offset = nd.position
	resizable = false
	custom_minimum_size = Vector2(CARD_WIDTH, 0.0)
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	title = _format_title(nd)
	_ensure_titlebar_parts(nd, project)

	_apply_node_style()
	_rebuild_slots(nd, project)


func update_in_place(nd: NodeDef, project: StoryProject) -> bool:
	node_def_id = nd.id
	_source_language = project.source_language if project != null else ""
	_has_voice = nd.node_type == NodeDef.TYPE_SPEECH and nd.has_voice_clips()
	title = _format_title(nd)
	_ensure_titlebar_parts(nd, project)
	var desired_slots: int = maxi(1, nd.get_output_port_count())
	if nd.node_type != _node_type or desired_slots != _last_slot_count:
		_node_type = nd.node_type
		_refresh_category_marker()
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


func get_category_marker() -> PanelContainer:
	return _category_marker


func get_category_icon() -> TextureRect:
	return _category_icon


func get_node_id_label() -> Label:
	return _node_id_label


func get_live_tag() -> PanelContainer:
	return _live_tag


func get_mcp_tag() -> PanelContainer:
	return _mcp_tag


func get_missing_translation_marker() -> Control:
	return _missing_marker


func get_titlebar_height() -> float:
	var tb: HBoxContainer = get_titlebar_hbox()
	if tb == null:
		return 0.0
	if tb.size.y > 0.0:
		return tb.position.y + tb.size.y + float(TITLEBAR_PAD_BOTTOM)
	return TITLEBAR_HEIGHT


func get_outer_border_color() -> Color:
	return _current_outer_border_color(selected)


func get_outer_border_width() -> int:
	return _current_outer_border_width(selected)


func has_selection_bar() -> bool:
	return selected


func set_sim_active(active: bool) -> void:
	if _sim_active == active:
		return
	_sim_active = active
	_refresh_state_tags()
	_apply_node_style()


func set_mcp_active(active: bool) -> void:
	_kill_tween(_pulse_tween)
	_pulse_tween = null
	_set_mcp_pulse_weight(1.0 if active else 0.0)


func is_animating_position() -> bool:
	return _animating_position


func set_animating_position(animating: bool) -> void:
	_animating_position = animating


func cancel_position_animations() -> void:
	_kill_tween(_entrance_tween)
	_entrance_tween = null
	_animating_position = false
	# Never touch `scale`: GraphEdit keeps it equal to its zoom (P0-02).
	modulate.a = 1.0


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
	_refresh_state_tags()
	_apply_node_style()


func _format_title(nd: NodeDef) -> String:
	return EvaEditorTheme.get_node_type_label(nd.node_type)


func _ensure_titlebar_parts(nd: NodeDef, project: StoryProject) -> void:
	var tb: HBoxContainer = get_titlebar_hbox()
	if tb != null:
		tb.add_theme_constant_override("separation", 6)
		tb.custom_minimum_size = Vector2(0.0, TITLEBAR_CONTENT_H)
	_ensure_category_marker()
	_style_title_label()
	_ensure_node_id_label(nd.id)
	_ensure_voice_icon()
	_ensure_missing_marker(nd, project)
	_ensure_state_tags()
	_order_titlebar_children()
	_sync_selected_visual()


func _ensure_category_marker() -> void:
	var tb: HBoxContainer = get_titlebar_hbox()
	if _category_marker == null:
		_category_marker = PanelContainer.new()
		_category_marker.name = "CategoryMarker"
		_category_marker.custom_minimum_size = Vector2(16.0, 16.0)
		_category_marker.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_category_marker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_category_icon = TextureRect.new()
		_category_icon.name = "CategoryIcon"
		_category_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_category_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_category_icon.custom_minimum_size = Vector2(
			float(EvaEditorTheme.ICON_SIZE_NODE_MARKER),
			float(EvaEditorTheme.ICON_SIZE_NODE_MARKER),
		)
		_category_icon.modulate = EvaEditorTheme.BG_BASE
		_category_marker.add_child(_category_icon)
		if tb != null:
			tb.add_child(_category_marker)
	_refresh_category_marker()


func _refresh_category_marker() -> void:
	if _category_marker == null:
		return
	var cat_col: Color = EvaEditorTheme.get_node_header_color(_node_type)
	var sb: StyleBoxFlat = EvaEditorTheme.make_flat_box(cat_col, Color.TRANSPARENT, 0, 0, 2, 2)
	_category_marker.add_theme_stylebox_override("panel", sb)
	if _category_icon != null:
		_category_icon.texture = EvaEditorTheme.icon(EvaEditorTheme.get_node_icon_name(_node_type))
		_category_icon.modulate = EvaEditorTheme.BG_BASE


func _style_title_label() -> void:
	var tb: HBoxContainer = get_titlebar_hbox()
	if tb == null:
		return
	for child: Node in tb.get_children():
		if child is Label and child != _node_id_label:
			var lbl: Label = child as Label
			lbl.add_theme_font_override("font", EvaEditorTheme.caps_font())
			lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_CAPS)
			lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_PRIMARY)
			lbl.clip_text = false
			lbl.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _ensure_node_id_label(id_text: String) -> void:
	var tb: HBoxContainer = get_titlebar_hbox()
	if _node_id_label == null:
		_node_id_label = Label.new()
		_node_id_label.name = "NodeIdLabel"
		_node_id_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_node_id_label.add_theme_font_override("font", EvaEditorTheme.mono_font())
		_node_id_label.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_CAPS)
		_node_id_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_node_id_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_node_id_label.custom_minimum_size = Vector2(0.0, 0.0)
		_node_id_label.clip_text = true
		_node_id_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var _cr: int = _node_id_label.resized.connect(_elide_node_id)
		if tb != null:
			tb.add_child(_node_id_label)
	_node_id_full = id_text
	_node_id_label.tooltip_text = id_text
	_elide_node_id()


## §15.13: the half of a port that overlaps the card shows the canvas port tooltip.
func _get_tooltip(at_position: Vector2) -> String:
	var ge: EvaGraphEdit = get_parent() as EvaGraphEdit
	if ge != null:
		var local: Vector2 = ge.get_global_transform().affine_inverse() * (
			get_global_transform() * at_position
		)
		var port_tip: String = ge.port_tooltip_at(local)
		if not port_tip.is_empty():
			return port_tip
	return tooltip_text


## Full node ID shown (possibly elided) in the header.
func get_node_id_text() -> String:
	return _node_id_full


## Longest prefix of `full` that fits `max_w` with `ellipsis` appended, or `full` if it fits.
## The engine's own TRIM_ELLIPSIS drops the ellipsis when fewer than 6 characters remain
## (QA Pass 4 B-05: "sel_li" next to LIVE + MCP), so the header elides the ID itself.
static func elide_text(
	full: String,
	font: Font,
	font_size: int,
	max_w: float,
	ellipsis: String = "…",
) -> String:
	if (
		font == null
		or font.get_string_size(full, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= max_w
	):
		return full
	for n: int in range(full.length() - 1, 0, -1):
		var candidate: String = full.left(n) + ellipsis
		var w: float = font.get_string_size(candidate, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		if w <= max_w:
			return candidate
	if font.get_string_size(ellipsis, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= max_w:
		return ellipsis
	return ""


func _elide_node_id() -> void:
	if _node_id_label == null:
		return
	var avail: float = _node_id_label.size.x
	var sb: StyleBox = _node_id_label.get_theme_stylebox("normal")
	if sb != null:
		avail -= sb.get_minimum_size().x
	if avail <= 0.0:
		# Not laid out yet: keep the full ID; the next resize elides it.
		_node_id_label.text = _node_id_full
		return
	_node_id_label.text = elide_text(
		_node_id_full,
		_node_id_label.get_theme_font("font"),
		_node_id_label.get_theme_font_size("font_size"),
		avail,
		_node_id_label.ellipsis_char,
	)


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
		_voice_icon.size_flags_horizontal = Control.SIZE_SHRINK_END
		_voice_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_voice_icon.modulate = EvaEditorTheme.TEXT_AUDIO
		_voice_icon.tooltip_text = "Voice clips bound"
		get_titlebar_hbox().add_child(_voice_icon)
	_voice_icon.visible = _has_voice


func _ensure_missing_marker(nd: NodeDef, project: StoryProject) -> void:
	if _missing_marker == null:
		_missing_marker = CenterContainer.new()
		_missing_marker.name = "MissingTranslationMarker"
		_missing_marker.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_missing_marker.custom_minimum_size = Vector2(
			float(EvaEditorTheme.NODE_MARKER_BOX),
			float(EvaEditorTheme.NODE_MARKER_BOX),
		)
		_missing_marker.size_flags_horizontal = Control.SIZE_SHRINK_END
		_missing_marker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_missing_marker.mouse_filter = Control.MOUSE_FILTER_STOP
		_missing_icon = TextureRect.new()
		_missing_icon.name = "MissingTranslationIcon"
		_missing_icon.texture = EvaEditorTheme.icon("languages")
		_missing_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_missing_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_missing_icon.custom_minimum_size = Vector2(
			float(EvaEditorTheme.ICON_SIZE_NODE_MARKER),
			float(EvaEditorTheme.ICON_SIZE_NODE_MARKER),
		)
		_missing_icon.modulate = EvaEditorTheme.TEXT_WARN
		_missing_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_missing_marker.add_child(_missing_icon)
		var tb: HBoxContainer = get_titlebar_hbox()
		if tb != null:
			tb.add_child(_missing_marker)
	var missing: int = _count_missing_node_texts(nd)
	_missing_marker.visible = missing > 0
	if missing > 0:
		var lang_label: String = (
			project.get_language_label(preview_language)
			if project != null
			else EvaLanguage.autonym(preview_language)
		)
		_missing_marker.tooltip_text = (
			tr_n(
				"Missing %s (%s) translation: %d text",
				"Missing %s (%s) translation: %d texts",
				missing,
			)
			% [lang_label, preview_language.to_upper(), missing]
		)
	else:
		_missing_marker.tooltip_text = ""


func _count_missing_node_texts(nd: NodeDef) -> int:
	if (
		preview_language.is_empty() or _source_language.is_empty()
		or preview_language == _source_language
	):
		return 0
	if nd.node_type == NodeDef.TYPE_SPEECH:
		if (
			nd.get_own_text(preview_language).is_empty()
			and not nd.get_own_text(_source_language).is_empty()
		):
			return 1
		return 0
	if nd.node_type == NodeDef.TYPE_CHOICE:
		var count: int = 0
		for i: int in range(nd.choices.size()):
			if (
				nd.get_choice_own_text(i, preview_language).is_empty()
				and not nd.get_choice_own_text(i, _source_language).is_empty()
			):
				count += 1
		return count
	return 0


func _ensure_state_tags() -> void:
	var tb: HBoxContainer = get_titlebar_hbox()
	if tb == null:
		return
	if _live_tag == null:
		_live_tag = _make_state_tag("LiveTag", "LIVE", EvaEditorTheme.BORDER_SIM_ACTIVE, "play")
		tb.add_child(_live_tag)
	if _mcp_tag == null:
		_mcp_tag = _make_state_tag("McpTag", "MCP", EvaEditorTheme.BORDER_MCP_PULSE, "")
		tb.add_child(_mcp_tag)
	_refresh_state_tags()


func _make_state_tag(
	tag_name: String,
	tag_text: String,
	col: Color,
	icon_name: String,
) -> PanelContainer:
	var chip: PanelContainer = PanelContainer.new()
	chip.name = tag_name
	chip.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	chip.size_flags_horizontal = Control.SIZE_SHRINK_END
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.add_theme_stylebox_override(
		"panel",
		EvaEditorTheme.make_flat_box(EvaEditorTheme.BG_BASE, col, 1, 0, 4, 0),
	)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	chip.add_child(row)
	if not icon_name.is_empty():
		var ic: TextureRect = TextureRect.new()
		ic.name = "Icon"
		ic.texture = EvaEditorTheme.icon(icon_name)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(10.0, 10.0)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.modulate = col
		row.add_child(ic)
	var lbl: Label = Label.new()
	lbl.name = "Label"
	lbl.text = tag_text
	lbl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	lbl.add_theme_font_override("font", EvaEditorTheme.caps_font())
	lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_CAPS)
	lbl.add_theme_color_override("font_color", col)
	row.add_child(lbl)
	return chip


func _refresh_state_tags() -> void:
	if _live_tag != null:
		_live_tag.visible = _sim_active
	if _mcp_tag != null:
		_mcp_tag.visible = _mcp_pulse_weight > 0.01


func _order_titlebar_children() -> void:
	var tb: HBoxContainer = get_titlebar_hbox()
	if tb == null:
		return
	var title_lbl: Label = null
	for child: Node in tb.get_children():
		if child is Label and child != _node_id_label:
			title_lbl = child as Label
			break
	var order: Array[Node] = []
	for item: Node in [
		_category_marker,
		title_lbl,
		_node_id_label,
		_voice_icon,
		_missing_marker,
		_live_tag,
		_mcp_tag,
	]:
		if item != null and item.get_parent() == tb:
			order.append(item)
	for i: int in range(order.size()):
		tb.move_child(order[i], i)


func _sync_selected_visual() -> void:
	_last_selected_visual = selected
	if _node_id_label != null:
		var id_col: Color = (
			EvaEditorTheme.TEXT_MUTED_SELECTED if selected else EvaEditorTheme.TEXT_MUTED
		)
		_node_id_label.add_theme_color_override("font_color", id_col)
	queue_redraw()


func _current_outer_border_color(is_selected: bool) -> Color:
	# §0.3 priority: LIVE > MCP > selected > subtle.
	if _sim_active:
		return EvaEditorTheme.BORDER_SIM_ACTIVE
	var base: Color = (
		EvaEditorTheme.BORDER_ACCENT if is_selected else EvaEditorTheme.BORDER_SUBTLE
	)
	if _mcp_pulse_weight > 0.01:
		return base.lerp(EvaEditorTheme.BORDER_MCP_PULSE, _mcp_pulse_weight)
	return base


func _current_outer_border_width(is_selected: bool) -> int:
	if _sim_active or _mcp_pulse_weight > 0.01 or is_selected:
		return 2
	return 1


func _apply_node_style() -> void:
	var cat_col: Color = EvaEditorTheme.get_node_header_color(_node_type)
	var border_col: Color = _current_outer_border_color(false)
	var sel_border_col: Color = _current_outer_border_color(true)
	var border_w: int = _current_outer_border_width(false)
	var sel_border_w: int = _current_outer_border_width(true)

	var title_sb: StyleBoxFlat = EvaEditorTheme.make_flat_box(
		EvaEditorTheme.SURFACE_RAISED,
		Color.TRANSPARENT,
		0,
		0,
		EvaEditorTheme.SP_12,
		TITLEBAR_PAD_BOTTOM,
	)
	title_sb.border_color = cat_col
	title_sb.border_width_top = 3
	title_sb.content_margin_top = float(TITLEBAR_PAD_TOP)
	title_sb.content_margin_right = float(EvaEditorTheme.SP_8)

	var title_sel_sb: StyleBoxFlat = EvaEditorTheme.make_flat_box(
		EvaEditorTheme.SURFACE_SELECTED,
		Color.TRANSPARENT,
		0,
		0,
		EvaEditorTheme.SP_12,
		TITLEBAR_PAD_BOTTOM,
	)
	title_sel_sb.border_color = cat_col
	title_sel_sb.border_width_top = 3
	title_sel_sb.content_margin_top = float(TITLEBAR_PAD_TOP)
	title_sel_sb.content_margin_right = float(EvaEditorTheme.SP_8)

	var body_sb: StyleBoxFlat = EvaEditorTheme.make_flat_box(
		EvaEditorTheme.SURFACE,
		border_col,
		border_w,
		0,
		EvaEditorTheme.SP_12,
		EvaEditorTheme.SP_8,
	)
	body_sb.border_width_top = 0
	body_sb.content_margin_bottom = 10.0

	var body_sel_sb: StyleBoxFlat = EvaEditorTheme.make_flat_box(
		EvaEditorTheme.SURFACE,
		sel_border_col,
		sel_border_w,
		0,
		EvaEditorTheme.SP_12,
		EvaEditorTheme.SP_8,
	)
	body_sel_sb.border_width_top = 0
	body_sel_sb.content_margin_bottom = 10.0

	add_theme_stylebox_override("titlebar", title_sb)
	add_theme_stylebox_override("titlebar_selected", title_sel_sb)
	add_theme_stylebox_override("panel", body_sb)
	add_theme_stylebox_override("panel_selected", body_sel_sb)
	_sync_selected_visual()
	queue_redraw()


func _rebuild_slots(nd: NodeDef, project: StoryProject) -> void:
	clear_all_slots()
	_connected_in.clear()
	_connected_out.clear()
	_hot_in.clear()
	_hot_out.clear()
	_invalid_in.clear()
	_invalid_out.clear()
	_speaker_label = null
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
			row.custom_minimum_size = Vector2(CARD_WIDTH - 24.0, 24.0)
			var lbl: Label = Label.new()
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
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
	body_box.custom_minimum_size = Vector2(CARD_WIDTH - 24.0, 24.0)
	body_box.add_theme_constant_override("separation", EvaEditorTheme.SP_4)

	if nd.node_type == NodeDef.TYPE_SPEECH:
		_speaker_label = Label.new()
		_speaker_label.name = "SpeakerLabel"
		_speaker_label.add_theme_font_override("font", EvaEditorTheme.bold_font())
		_speaker_label.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_LABEL)
		_speaker_label.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
		_speaker_label.clip_text = true
		_speaker_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		body_box.add_child(_speaker_label)

	_summary_label = Label.new()
	_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary_label.custom_minimum_size = Vector2(CARD_WIDTH - 24.0, 20.0)
	_summary_label.max_lines_visible = 3 if nd.node_type == NodeDef.TYPE_SPEECH else 5
	_summary_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if nd.node_type == NodeDef.TYPE_SET_VAR or nd.node_type == NodeDef.TYPE_COMMAND:
		_summary_label.add_theme_font_override("font", EvaEditorTheme.mono_font())
		_summary_label.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_DATA)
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
	return _summary_text_cache


func get_port_label_texts() -> Array[String]:
	var out: Array[String] = []
	for lbl: Label in _port_labels:
		out.append(lbl.text)
	return out


func _apply_summary(nd: NodeDef, project: StoryProject) -> void:
	_summary_text_cache = _build_summary_text(nd, project)
	if _summary_label == null:
		return
	if nd.node_type == NodeDef.TYPE_SPEECH:
		var speaker_header: String = _format_speech_speaker(nd, project)
		if _speaker_label != null:
			_speaker_label.text = speaker_header
			_speaker_label.visible = not speaker_header.is_empty()
		_summary_label.text = _format_speech_snippet(nd)
		var fallback: bool = nd.is_text_fallback(preview_language, _source_language)
		_set_fallback_style(_summary_label, fallback)
	else:
		_summary_label.text = _summary_text_cache
		if nd.node_type != NodeDef.TYPE_SET_VAR and nd.node_type != NodeDef.TYPE_COMMAND:
			_set_fallback_style(_summary_label, false)


func _apply_port_label(lbl: Label, nd: NodeDef, i: int) -> void:
	var fallback: bool = false
	var out_count: int = nd.get_output_port_count()
	if i >= out_count:
		lbl.text = tr("(no options)")
		lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
		return
	if nd.node_type == NodeDef.TYPE_CHOICE:
		var txt: String = nd.get_choice_text(i, preview_language, _source_language)
		if txt.is_empty():
			txt = EvaJsonUtil.get_str(nd.choices[i], "id", tr("Option %d") % (i + 1))
		lbl.text = "%d. %s" % [i + 1, txt]
		fallback = nd.is_choice_text_fallback(i, preview_language, _source_language)
	elif nd.node_type == NodeDef.TYPE_BRANCH and i < nd.branches.size():
		var raw: String = nd.get_output_port_label(i, preview_language, _source_language)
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


func _format_speech_speaker(nd: NodeDef, project: StoryProject) -> String:
	var spk_name: String = nd.actor_id
	if project != null:
		var actor: ActorDef = project.get_actor(nd.actor_id)
		if actor != null:
			var resolved: Dictionary = project.resolve(actor.display_names, preview_language)
			var disp: String = EvaJsonUtil.get_str(resolved, "text", "")
			if not disp.is_empty():
				spk_name = disp
	return spk_name if nd.emotion.is_empty() else "%s (%s)" % [spk_name, nd.emotion]


func _format_speech_snippet(nd: NodeDef) -> String:
	var snippet: String = nd.get_text(preview_language, _source_language).replace("\n", " ")
	if snippet.length() > SNIPPET_MAX:
		snippet = snippet.substr(0, SNIPPET_MAX - 1) + "…"
	if snippet.is_empty():
		snippet = tr("(empty text)")
	return snippet


func _build_summary_text(nd: NodeDef, project: StoryProject) -> String:
	match nd.node_type:
		NodeDef.TYPE_START:
			return tr("Episode entry point")
		NodeDef.TYPE_SPEECH:
			var header: String = _format_speech_speaker(nd, project)
			var snippet: String = _format_speech_snippet(nd)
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
