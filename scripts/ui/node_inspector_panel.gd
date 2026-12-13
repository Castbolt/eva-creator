class_name NodeInspectorPanel
extends ScrollContainer
## Right panel → Inspector: edits the selected node. Scenario data widgets never auto-translate.

signal node_modified(node_id: String)
signal node_ports_changed(node_id: String)
signal node_renamed(old_id: String, new_id: String)
## §15.12 UX-2: the header crosshair asks the editor to zoom to the node.
signal show_on_canvas_requested(node_id: String)

## Actor / Emotion sit side by side from this panel width on.
const SIDE_BY_SIDE_MIN_WIDTH: float = 340.0
const SPEECH_TEXT_MIN_H: float = 96.0
const NOTES_MIN_H: float = 56.0
const OPTION_TEXT_MIN_H: float = 34.0
const CONTENT_SEPARATION: int = 6
const HEADER_GAP_PX: int = 12
const CAPTION_ROW_H: float = 16.0

var _project: StoryProject = null
var _episode: EpisodeDef = null
var _node: NodeDef = null
var _scenario_language: String = StoryProject.DEFAULT_SCENARIO_LANGUAGE
var _content: VBoxContainer = null
var _audio_player: AudioStreamPlayer = null
var _actor_grid: GridContainer = null


func _ready() -> void:
	name = "NodeInspectorPanel"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED

	_audio_player = AudioStreamPlayer.new()
	_audio_player.name = "VoicePreviewPlayer"
	add_child(_audio_player)

	var margin: MarginContainer = MarginContainer.new()
	margin.name = "ContentMargin"
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", EvaEditorTheme.SP_4)
	margin.add_theme_constant_override("margin_right", EvaEditorTheme.SP_4)
	margin.add_theme_constant_override("margin_top", EvaEditorTheme.SP_4)
	margin.add_theme_constant_override("margin_bottom", EvaEditorTheme.SP_4)
	add_child(margin)

	_content = VBoxContainer.new()
	_content.name = "Content"
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", CONTENT_SEPARATION)
	margin.add_child(_content)
	var _cr: int = resized.connect(_update_actor_columns)
	_show_empty()


func _exit_tree() -> void:
	stop_voice_preview()


func stop_voice_preview() -> void:
	if _audio_player != null:
		_audio_player.stop()
		_audio_player.stream = null


func play_voice_preview(wav_path: String) -> bool:
	stop_voice_preview()
	var stream: AudioStreamWAV = EvaWavLoader.load_wav_file(wav_path)
	if stream == null or _audio_player == null:
		return false
	_audio_player.stream = stream
	if AudioServer.get_driver_name() != "Dummy":
		_audio_player.play()
	return true


func inspect_node(project: StoryProject, episode: EpisodeDef, node_def: NodeDef) -> void:
	stop_voice_preview()
	_project = project
	_episode = episode
	_node = node_def
	_rebuild_ui()


## Active language bound to every translatable field in the inspector (§15.18.6).
func set_scenario_language(lang: String) -> void:
	if _scenario_language == lang:
		return
	_scenario_language = lang
	_rebuild_ui()


func _active_language() -> String:
	if _project != null:
		return _project.resolve_active_language(_scenario_language)
	return _scenario_language


func refresh() -> void:
	_rebuild_ui()


func get_content() -> VBoxContainer:
	return _content


func _clear_content() -> void:
	_actor_grid = null
	for child: Node in _content.get_children():
		_content.remove_child(child)
		child.queue_free()


func _show_empty() -> void:
	_clear_content()
	_content.add_child(
		EvaEmptyState.create(
			"InspectorEmptyState",
			"mouse-pointer-click",
			"Nothing selected",
			"Select a node on the canvas to edit it. Double-click a node to zoom to it.",
		),
	)


func _rebuild_ui() -> void:
	if _content == null:
		return
	if _node == null or _episode == null or _project == null:
		_show_empty()
		return

	_clear_content()

	var header: HBoxContainer = HBoxContainer.new()
	header.name = "TypeHeader"
	header.add_theme_constant_override("separation", 8)
	var cat_col: Color = EvaEditorTheme.get_node_header_color(_node.node_type)
	var chip: PanelContainer = PanelContainer.new()
	chip.name = "TypeChip"
	chip.add_theme_stylebox_override(
		"panel",
		EvaEditorTheme.make_chip_box(EvaEditorTheme.SURFACE_RAISED, cat_col),
	)
	var chip_lbl: Label = _data_label(EvaEditorTheme.get_node_type_label(_node.node_type))
	chip_lbl.add_theme_font_override("font", EvaEditorTheme.caps_font())
	chip_lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_CAPS)
	chip_lbl.add_theme_color_override("font_color", cat_col)
	chip.add_child(chip_lbl)
	header.add_child(chip)
	var id_hint: Label = _data_label(_node.id)
	id_hint.add_theme_font_override("font", EvaEditorTheme.mono_font())
	id_hint.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_DATA)
	id_hint.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	id_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	id_hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	id_hint.clip_text = true
	header.add_child(id_hint)
	var show_btn: Button = Button.new()
	show_btn.name = "ShowOnCanvasButton"
	show_btn.icon = EvaEditorTheme.icon_sized("crosshair", EvaEditorTheme.ICON_SIZE_SMALL)
	show_btn.tooltip_text = "Show on canvas (Shift+2)"
	show_btn.theme_type_variation = EvaEditorTheme.VAR_INLINE_TOOL_BUTTON
	show_btn.focus_mode = Control.FOCUS_NONE
	show_btn.custom_minimum_size = Vector2(
		float(EvaEditorTheme.INLINE_BTN),
		float(EvaEditorTheme.INLINE_BTN),
	)
	show_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var shown_id: String = _node.id
	var _cs: int = show_btn.pressed.connect(
		func() -> void:
			show_on_canvas_requested.emit(shown_id),
	)
	header.add_child(show_btn)
	_content.add_child(header)
	# §15.14 #12: 12 px between the tag row and the ID label (two content separations).
	var header_gap: Control = Control.new()
	header_gap.name = "HeaderGap"
	header_gap.custom_minimum_size.y = maxf(0.0, float(HEADER_GAP_PX - 2 * CONTENT_SEPARATION))
	_content.add_child(header_gap)

	_add_label("ID")
	var id_row: HBoxContainer = HBoxContainer.new()
	id_row.add_theme_constant_override("separation", 6)
	var id_edit: LineEdit = LineEdit.new()
	id_edit.name = "IdEdit"
	id_edit.text = _node.id
	id_edit.custom_minimum_size.x = 120.0
	id_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	id_edit.add_theme_font_override("font", EvaEditorTheme.mono_font())
	id_edit.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_DATA)
	id_row.add_child(id_edit)

	var rename_err_row: HBoxContainer = HBoxContainer.new()
	rename_err_row.name = "RenameErrorRow"
	rename_err_row.add_theme_constant_override("separation", EvaEditorTheme.SP_4)
	rename_err_row.visible = false
	var rename_err_icon: TextureRect = _make_error_icon("RenameErrorIcon")
	rename_err_row.add_child(rename_err_icon)
	var rename_err: Label = Label.new()
	rename_err.name = "RenameErrorLabel"
	rename_err.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rename_err.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rename_err.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	rename_err.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_LABEL)
	rename_err.add_theme_color_override("font_color", EvaEditorTheme.TEXT_PRIMARY)
	rename_err_row.add_child(rename_err)

	var rename_btn: Button = Button.new()
	rename_btn.name = "RenameButton"
	rename_btn.text = "Rename"
	rename_btn.focus_mode = Control.FOCUS_NONE
	rename_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	var _cr: int = rename_btn.pressed.connect(
		func() -> void:
			var old_id: String = _node.id
			var new_id: String = id_edit.text.strip_edges()
			if new_id == old_id:
				rename_err_row.visible = false
				id_edit.remove_theme_stylebox_override("normal")
				return
			if not EpisodeDef.is_valid_id(new_id):
				rename_err.text = tr("Node ID: only A-Z, a-z, 0-9, _ and - are allowed.")
				rename_err_row.visible = true
				id_edit.add_theme_stylebox_override("normal", _make_error_field_box())
				return
			if _episode.has_node(new_id):
				rename_err.text = tr("A node with ID '%s' already exists.") % new_id
				rename_err_row.visible = true
				id_edit.add_theme_stylebox_override("normal", _make_error_field_box())
				return
			if _episode.rename_node(old_id, new_id):
				rename_err_row.visible = false
				id_edit.remove_theme_stylebox_override("normal")
				node_renamed.emit(old_id, new_id),
	)
	id_row.add_child(rename_btn)
	_content.add_child(id_row)
	_content.add_child(rename_err_row)

	match _node.node_type:
		NodeDef.TYPE_START:
			var info: Label = Label.new()
			info.text = "Episode entry point. Each episode needs exactly one START node."
			info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_LABEL)
			info.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
			_content.add_child(info)
		NodeDef.TYPE_SPEECH:
			_build_speech_fields()
		NodeDef.TYPE_CHOICE:
			_build_choice_fields()
		NodeDef.TYPE_BRANCH:
			_build_branch_fields()
		NodeDef.TYPE_SET_VAR:
			_build_set_var_fields()
		NodeDef.TYPE_COMMAND:
			_build_command_fields()
		NodeDef.TYPE_END:
			_build_end_fields()
		_:
			push_warning("Inspector: unknown node type %s" % _node.node_type)


func _build_speech_fields() -> void:
	_actor_grid = GridContainer.new()
	_actor_grid.name = "ActorEmotionGrid"
	_actor_grid.add_theme_constant_override("h_separation", 8)
	_actor_grid.add_theme_constant_override("v_separation", 6)
	_content.add_child(_actor_grid)

	var actor_box: VBoxContainer = VBoxContainer.new()
	actor_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_actor_grid.add_child(actor_box)
	actor_box.add_child(_make_caption("Actor"))
	var actor_opt: OptionButton = _make_data_option()
	actor_opt.name = "ActorOption"
	var selected_actor_idx: int = -1
	var offset: int = 0
	if _node.actor_id.is_empty() or not _project.has_actor(_node.actor_id):
		var placeholder: String = (
			tr("None") if _node.actor_id.is_empty() else tr("(missing: %s)") % _node.actor_id
		)
		actor_opt.add_item(placeholder)
		actor_opt.set_item_metadata(0, _node.actor_id)
		actor_opt.set_item_disabled(0, true)
		selected_actor_idx = 0
		offset = 1
	var active_lang: String = _active_language()
	for i: int in range(_project.actors.size()):
		var a: ActorDef = _project.actors[i]
		var resolved_name: String = EvaJsonUtil.get_str(
			_project.resolve(a.display_names, active_lang),
			"text",
			"",
		)
		actor_opt.add_item(resolved_name if not resolved_name.is_empty() else a.id)
		actor_opt.set_item_tooltip(i + offset, a.id)
		actor_opt.set_item_metadata(i + offset, a.id)
		if a.id == _node.actor_id:
			selected_actor_idx = i + offset
	if selected_actor_idx >= 0:
		actor_opt.select(selected_actor_idx)
	actor_box.add_child(actor_opt)

	var emo_box: VBoxContainer = VBoxContainer.new()
	emo_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_actor_grid.add_child(emo_box)
	emo_box.add_child(_make_caption("Emotion"))
	var emo_opt: OptionButton = _make_data_option()
	emo_opt.name = "EmotionOption"
	_populate_emotion_option(emo_opt, _node.actor_id, _node.emotion)
	emo_box.add_child(emo_opt)
	_update_actor_columns()

	var _ca: int = actor_opt.item_selected.connect(
		func(idx: int) -> void:
			var aid: String = str(actor_opt.get_item_metadata(idx))
			_node.actor_id = aid
			var actor: ActorDef = _project.get_actor(aid)
			if actor != null and not actor.has_emotion(_node.emotion):
				_node.emotion = ""
			_populate_emotion_option(emo_opt, aid, _node.emotion)
			node_modified.emit(_node.id),
	)
	var _ce: int = emo_opt.item_selected.connect(
		func(idx: int) -> void:
			_node.emotion = str(emo_opt.get_item_metadata(idx))
			node_modified.emit(_node.id),
	)

	_add_speech_text()

	_add_label("Notes")
	var notes_edit: TextEdit = _make_text_edit(_node.notes, NOTES_MIN_H)
	notes_edit.name = "NotesEdit"
	notes_edit.placeholder_text = "Notes for the director or artist"
	var _cn: int = notes_edit.text_changed.connect(
		func() -> void:
			_node.notes = notes_edit.text
			node_modified.emit(_node.id),
	)
	_content.add_child(notes_edit)

	_add_label("Voice")
	if _node.voice_clips.is_empty():
		var no_voice: Label = Label.new()
		no_voice.text = "No clips bound."
		no_voice.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_LABEL)
		no_voice.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
		_content.add_child(no_voice)
		return
	var keys_sorted: Array[String] = []
	for k: String in _node.voice_clips.keys():
		keys_sorted.append(k)
	keys_sorted.sort()
	for loc_key: String in keys_sorted:
		var clip_path: String = _node.voice_clips[loc_key]
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var loc_lbl: Label = _data_label(loc_key)
		loc_lbl.add_theme_font_override("font", EvaEditorTheme.mono_font())
		loc_lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_DATA)
		loc_lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
		row.add_child(loc_lbl)
		var info_lbl: Label = _data_label(clip_path.get_file())
		info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_lbl.clip_text = true
		info_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		info_lbl.tooltip_text = clip_path
		row.add_child(info_lbl)
		var play_btn: Button = _make_icon_button("play", tr("Play clip (%s)") % loc_key)
		var path_cap: String = clip_path
		var _cplay: int = play_btn.pressed.connect(
			func() -> void:
				var _ok: bool = play_voice_preview(path_cap),
		)
		row.add_child(play_btn)
		var stop_btn: Button = _make_icon_button("square", tr("Stop"))
		var _cstop: int = stop_btn.pressed.connect(stop_voice_preview)
		row.add_child(stop_btn)
		_content.add_child(row)


func _add_speech_text() -> void:
	var lang: String = _active_language()
	var src: String = _project.source_language
	var own_val: String = _node.get_own_text(lang)
	var src_val: String = _node.get_own_text(src)

	var head: HBoxContainer = HBoxContainer.new()
	head.name = "SpeechTextHeader"
	head.custom_minimum_size = Vector2(0.0, CAPTION_ROW_H)
	head.add_theme_constant_override("separation", EvaEditorTheme.SP_8)
	head.add_child(_make_caption("Text"))
	var tag: EvaTranslatableTag = EvaTranslatableTag.new()
	tag.name = "SpeechTextTag"
	head.add_child(tag)
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	var err_icon: TextureRect = _make_error_icon("SpeechTextCounterIcon")
	err_icon.visible = false
	head.add_child(err_icon)
	var counter: Label = _data_label("")
	counter.name = "SpeechTextCounter"
	counter.add_theme_font_override("font", EvaEditorTheme.mono_font())
	counter.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_DATA)
	head.add_child(counter)
	_content.add_child(head)

	var edit: TextEdit = _make_text_edit(own_val, SPEECH_TEXT_MIN_H)
	edit.name = "SpeechTextEdit"
	edit.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_sync_translatable_field(edit, tag, lang, own_val, src_val, "")
	_update_counter_state(
		err_icon,
		counter,
		edit,
		own_val.length(),
		EvaGraphValidator.SPEECH_CHAR_LIMIT,
	)
	var _ct: int = edit.text_changed.connect(
		func() -> void:
			_node.set_text(lang, edit.text)
			_sync_translatable_field(edit, tag, lang, edit.text, _node.get_own_text(src), "")
			_update_counter_state(
				err_icon,
				counter,
				edit,
				edit.text.length(),
				EvaGraphValidator.SPEECH_CHAR_LIMIT,
			)
			node_modified.emit(_node.id),
	)
	_content.add_child(edit)


func _build_choice_fields() -> void:
	for i: int in range(_node.choices.size()):
		var ch: Dictionary = _node.choices[i]
		var idx_capture: int = i
		var v: VBoxContainer = _add_port_card(
			tr("Option %d") % (i + 1),
			tr("Remove option"),
			func() -> void:
				_node.choices.remove_at(idx_capture)
				_episode.remove_output_port_and_shift(_node.id, idx_capture)
				_rebuild_ui()
				node_ports_changed.emit(_node.id),
		)
		# §15.14 #11: labelled like every other field (caption 12 muted, 4 above the field).
		var oid_caption: Label = _make_caption("Option ID")
		oid_caption.name = "Option%dIdLabel" % (i + 1)
		v.add_child(oid_caption)
		var oid_edit: LineEdit = LineEdit.new()
		oid_edit.name = "Option%dIdEdit" % (i + 1)
		oid_edit.text = EvaJsonUtil.get_str(ch, "id", "opt_%d" % (i + 1))
		var _coid: int = oid_edit.text_changed.connect(
			func(val: String) -> void:
				_node.choices[idx_capture]["id"] = val
				node_modified.emit(_node.id),
		)
		v.add_child(oid_edit)
		_add_option_text(v, idx_capture)
		var cond_edit: LineEdit = LineEdit.new()
		cond_edit.name = "Option%dConditionEdit" % (i + 1)
		cond_edit.placeholder_text = "Show condition (optional)"
		cond_edit.text = EvaJsonUtil.get_str(ch, "condition", "")
		var _ccond: int = cond_edit.text_changed.connect(
			func(val: String) -> void:
				_node.choices[idx_capture]["condition"] = val
				node_modified.emit(_node.id),
		)
		v.add_child(cond_edit)

	var add_btn: Button = _make_add_button("Add option")
	var _cadd: int = add_btn.pressed.connect(
		func() -> void:
			var next_num: int = _node.choices.size() + 1
			var new_idx: int = _node.choices.size()
			_node.choices.append({ "id": "opt_%d" % next_num, "texts": { }, "condition": "" })
			if _project.has_language("ru"):
				_node.set_choice_text(new_idx, "ru", "Вариант %d" % next_num)
			if _project.has_language("en"):
				_node.set_choice_text(new_idx, "en", "Option %d" % next_num)
			_rebuild_ui()
			node_ports_changed.emit(_node.id),
	)
	_content.add_child(add_btn)


func _add_option_text(parent: VBoxContainer, idx: int) -> void:
	var lang: String = _active_language()
	var src: String = _project.source_language
	var own_val: String = _node.get_choice_own_text(idx, lang)
	var src_val: String = _node.get_choice_own_text(idx, src)

	var head: HBoxContainer = HBoxContainer.new()
	head.name = "Option%dTextHeader" % (idx + 1)
	head.custom_minimum_size = Vector2(0.0, CAPTION_ROW_H)
	head.add_theme_constant_override("separation", EvaEditorTheme.SP_8)
	head.add_child(_make_caption("Text"))
	var tag: EvaTranslatableTag = EvaTranslatableTag.new()
	tag.name = "Option%dTextTag" % (idx + 1)
	head.add_child(tag)
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	var err_icon: TextureRect = _make_error_icon("Option%dTextCounterIcon" % (idx + 1))
	err_icon.visible = false
	head.add_child(err_icon)
	var counter: Label = _data_label("")
	counter.name = "Option%dTextCounter" % (idx + 1)
	counter.add_theme_font_override("font", EvaEditorTheme.mono_font())
	counter.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_DATA)
	head.add_child(counter)
	parent.add_child(head)

	var edit: TextEdit = _make_text_edit(own_val, OPTION_TEXT_MIN_H)
	edit.name = "Option%dTextEdit" % (idx + 1)
	edit.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_sync_translatable_field(edit, tag, lang, own_val, src_val, "")
	_update_counter_state(
		err_icon,
		counter,
		edit,
		own_val.length(),
		EvaGraphValidator.CHOICE_CHAR_LIMIT,
	)
	var _ct: int = edit.text_changed.connect(
		func() -> void:
			_node.set_choice_text(idx, lang, edit.text)
			_sync_translatable_field(
				edit,
				tag,
				lang,
				edit.text,
				_node.get_choice_own_text(idx, src),
				"",
			)
			_update_counter_state(
				err_icon,
				counter,
				edit,
				edit.text.length(),
				EvaGraphValidator.CHOICE_CHAR_LIMIT,
			)
			node_modified.emit(_node.id),
	)
	parent.add_child(edit)


func _sync_translatable_field(
	edit: TextEdit,
	tag: EvaTranslatableTag,
	lang: String,
	own_text: String,
	src_text: String,
	default_placeholder: String,
) -> void:
	var src: String = _project.source_language
	var is_missing: bool = lang != src and own_text.is_empty() and not src_text.is_empty()
	edit.placeholder_text = src_text if is_missing else default_placeholder
	tag.configure(
		lang,
		_project.get_language_label(lang),
		is_missing,
		src,
		_project.get_language_label(src),
	)


func _build_branch_fields() -> void:
	for i: int in range(_node.branches.size()):
		var br: Dictionary = _node.branches[i]
		var idx_capture: int = i
		var v: VBoxContainer = _add_port_card(
			tr("Port %d") % i,
			tr("Remove branch"),
			func() -> void:
				_node.branches.remove_at(idx_capture)
				_episode.remove_output_port_and_shift(_node.id, idx_capture)
				_rebuild_ui()
				node_ports_changed.emit(_node.id),
		)
		var lbl_edit: LineEdit = LineEdit.new()
		lbl_edit.placeholder_text = "Branch label"
		lbl_edit.text = EvaJsonUtil.get_str(br, "label", "")
		var _clbl: int = lbl_edit.text_changed.connect(
			func(val: String) -> void:
				_node.branches[idx_capture]["label"] = val
				node_modified.emit(_node.id),
		)
		v.add_child(lbl_edit)
		var cond_edit: LineEdit = LineEdit.new()
		cond_edit.placeholder_text = "Condition (e.g. beacon_lens == amber)"
		cond_edit.text = EvaJsonUtil.get_str(br, "condition", "")
		var _ccond: int = cond_edit.text_changed.connect(
			func(val: String) -> void:
				_node.branches[idx_capture]["condition"] = val
				node_modified.emit(_node.id),
		)
		v.add_child(cond_edit)

	var else_lbl: Label = Label.new()
	else_lbl.text = tr("Port %d: else (no condition matched)") % _node.branches.size()
	else_lbl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	else_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else_lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_LABEL)
	else_lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	_content.add_child(else_lbl)

	var add_btn: Button = _make_add_button("Add branch")
	var _cadd: int = add_btn.pressed.connect(
		func() -> void:
			var old_else_port: int = _node.branches.size()
			_node.branches.append(
				{ "label": "Branch %d" % (_node.branches.size() + 1), "condition": "" }
			)
			# Shift the existing else connection to the new last port.
			for conn: ConnectionDef in _episode.connections:
				if conn.from_node == _node.id and conn.from_port == old_else_port:
					conn.from_port = old_else_port + 1
			_rebuild_ui()
			node_ports_changed.emit(_node.id),
	)
	_content.add_child(add_btn)


## Card with a header row (caption + remove icon); returns the card body.
func _add_port_card(caption: String, remove_tip: String, on_remove: Callable) -> VBoxContainer:
	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override(
		"panel",
		EvaEditorTheme.make_flat_box(
			EvaEditorTheme.BG_CARD,
			EvaEditorTheme.BORDER_SUBTLE,
			1,
			EvaEditorTheme.RADIUS_CARD,
			8,
			8,
		),
	)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	card.add_child(v)
	var top_row: HBoxContainer = HBoxContainer.new()
	var title_lbl: Label = _data_label(caption)
	title_lbl.add_theme_font_override("font", EvaEditorTheme.bold_font())
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(title_lbl)
	var del_btn: Button = _make_icon_button("x", remove_tip)
	var _cdel: int = del_btn.pressed.connect(on_remove)
	top_row.add_child(del_btn)
	v.add_child(top_row)
	_content.add_child(card)
	return v


func _update_actor_columns() -> void:
	if _actor_grid == null or not is_instance_valid(_actor_grid):
		return
	_actor_grid.columns = 2 if size.x >= SIDE_BY_SIDE_MIN_WIDTH else 1


func _make_data_option() -> OptionButton:
	var opt: OptionButton = OptionButton.new()
	opt.focus_mode = Control.FOCUS_NONE
	opt.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opt.fit_to_longest_item = false
	opt.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	opt.clip_text = true
	return opt


func _make_text_edit(value: String, min_h: float) -> TextEdit:
	var edit: TextEdit = TextEdit.new()
	edit.text = value
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	edit.scroll_fit_content_height = true
	edit.custom_minimum_size = Vector2(0.0, min_h)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return edit


func _make_icon_button(icon_name: String, tip: String) -> Button:
	var btn: Button = Button.new()
	btn.icon = EvaEditorTheme.icon(icon_name)
	btn.tooltip_text = tip
	btn.theme_type_variation = EvaEditorTheme.VAR_INLINE_TOOL_BUTTON
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(
		float(EvaEditorTheme.INLINE_BTN),
		float(EvaEditorTheme.INLINE_BTN),
	)
	return btn


func _make_add_button(caption: String) -> Button:
	var btn: Button = Button.new()
	btn.text = caption
	btn.icon = EvaEditorTheme.icon("plus")
	btn.focus_mode = Control.FOCUS_NONE
	btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return btn


func _make_caption(text: String) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_LABEL)
	lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	return lbl


func _data_label(text: String) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return lbl


func _build_set_var_fields() -> void:
	_add_label("Variable")
	var var_opt: OptionButton = _make_data_option()
	var sel_idx: int = -1
	var offset: int = 0
	if _node.var_id.is_empty() or not _project.has_variable(_node.var_id):
		var placeholder: String = (
			tr("None") if _node.var_id.is_empty() else tr("(missing: %s)") % _node.var_id
		)
		var_opt.add_item(placeholder)
		var_opt.set_item_metadata(0, _node.var_id)
		var_opt.set_item_disabled(0, true)
		sel_idx = 0
		offset = 1
	for i: int in range(_project.variables.size()):
		var v: VarDef = _project.variables[i]
		var_opt.add_item("%s (%s)" % [v.id, v.var_type])
		var_opt.set_item_metadata(i + offset, v.id)
		if v.id == _node.var_id:
			sel_idx = i + offset
	if sel_idx >= 0:
		var_opt.select(sel_idx)
	var _cv: int = var_opt.item_selected.connect(
		func(idx: int) -> void:
			_node.var_id = str(var_opt.get_item_metadata(idx))
			node_modified.emit(_node.id),
	)
	_content.add_child(var_opt)

	_add_label("Operator")
	var op_opt: OptionButton = _make_data_option()
	for i: int in range(NodeDef.VALID_OPS.size()):
		var op_str: String = NodeDef.VALID_OPS[i]
		op_opt.add_item(op_str)
		if op_str == _node.op:
			op_opt.select(i)
	var _cop: int = op_opt.item_selected.connect(
		func(idx: int) -> void:
			_node.op = op_opt.get_item_text(idx)
			node_modified.emit(_node.id),
	)
	_content.add_child(op_opt)

	_add_label("Value")
	var val_edit: LineEdit = LineEdit.new()
	val_edit.text = _node.value
	var _cval: int = val_edit.text_changed.connect(
		func(val: String) -> void:
			_node.value = val
			node_modified.emit(_node.id),
	)
	_content.add_child(val_edit)


func _build_command_fields() -> void:
	_add_label("Command")
	var cmd_opt: OptionButton = _make_data_option()
	var sel_idx: int = -1
	var offset: int = 0
	if _node.command_id.is_empty() or not _project.has_command(_node.command_id):
		var placeholder: String = (
			tr("None")
			if _node.command_id.is_empty()
			else tr("(missing: %s)") % _node.command_id
		)
		cmd_opt.add_item(placeholder)
		cmd_opt.set_item_metadata(0, _node.command_id)
		cmd_opt.set_item_disabled(0, true)
		sel_idx = 0
		offset = 1
	for i: int in range(_project.commands.size()):
		var c: CommandDef = _project.commands[i]
		cmd_opt.add_item(c.id)
		cmd_opt.set_item_metadata(i + offset, c.id)
		if c.id == _node.command_id:
			sel_idx = i + offset
	if sel_idx >= 0:
		cmd_opt.select(sel_idx)
	var _cc: int = cmd_opt.item_selected.connect(
		func(idx: int) -> void:
			_node.command_id = str(cmd_opt.get_item_metadata(idx))
			node_modified.emit(_node.id),
	)
	_content.add_child(cmd_opt)

	_add_label("Payload (JSON)")
	var payload_edit: TextEdit = TextEdit.new()
	payload_edit.custom_minimum_size = Vector2(0.0, 90.0)
	payload_edit.text = _node.payload_json
	var _cp: int = payload_edit.text_changed.connect(
		func() -> void:
			_node.payload_json = payload_edit.text
			node_modified.emit(_node.id),
	)
	_content.add_child(payload_edit)

	var wait_cb: CheckBox = CheckBox.new()
	wait_cb.text = "Wait for the game's result (wait_for_result)"
	wait_cb.focus_mode = Control.FOCUS_NONE
	wait_cb.button_pressed = _node.wait_for_result
	var _cw: int = wait_cb.toggled.connect(
		func(pressed: bool) -> void:
			_node.wait_for_result = pressed
			node_modified.emit(_node.id),
	)
	_content.add_child(wait_cb)


func _build_end_fields() -> void:
	_add_label("Next episode")
	var ep_opt: OptionButton = _make_data_option()
	ep_opt.focus_mode = Control.FOCUS_NONE
	ep_opt.add_item(tr("(End of scenario)"))
	ep_opt.set_item_metadata(0, "")
	var sel_idx: int = 0
	var offset: int = 1
	if not _node.next_episode_id.is_empty() and not _project.has_episode(_node.next_episode_id):
		ep_opt.add_item(tr("(missing: %s)") % _node.next_episode_id)
		ep_opt.set_item_metadata(1, _node.next_episode_id)
		ep_opt.set_item_disabled(1, true)
		sel_idx = 1
		offset = 2
	var active_lang: String = _active_language()
	for i: int in range(_project.episodes.size()):
		var ep: EpisodeDef = _project.episodes[i]
		var resolved_title: String = EvaJsonUtil.get_str(
			_project.resolve(ep.titles, active_lang),
			"text",
			"",
		)
		ep_opt.add_item(
			"%s — %s" % [ep.id, resolved_title if not resolved_title.is_empty() else ep.id]
		)
		ep_opt.set_item_metadata(i + offset, ep.id)
		if ep.id == _node.next_episode_id:
			sel_idx = i + offset
	ep_opt.select(sel_idx)
	var _ce: int = ep_opt.item_selected.connect(
		func(idx: int) -> void:
			_node.next_episode_id = str(ep_opt.get_item_metadata(idx))
			node_modified.emit(_node.id),
	)
	_content.add_child(ep_opt)


func _populate_emotion_option(opt: OptionButton, actor_id: String, current_emotion: String) -> void:
	opt.clear()
	opt.add_item(tr("None"))
	opt.set_item_metadata(0, "")
	var sel_idx: int = 0
	var actor: ActorDef = _project.get_actor(actor_id)
	var offset: int = 1
	if not current_emotion.is_empty() and (actor == null or not actor.has_emotion(current_emotion)):
		opt.add_item(tr("(missing: %s)") % current_emotion)
		opt.set_item_metadata(1, current_emotion)
		opt.set_item_disabled(1, true)
		sel_idx = 1
		offset = 2
	if actor != null:
		for i: int in range(actor.emotions.size()):
			var emo: String = actor.emotions[i]
			opt.add_item(emo)
			opt.set_item_metadata(i + offset, emo)
			if emo == current_emotion:
				sel_idx = i + offset
	opt.select(sel_idx)


func _add_label(text: String) -> void:
	var lbl: Label = _make_caption(text)
	_content.add_child(lbl)


static func _make_error_icon(node_name: String) -> TextureRect:
	var icon_rect: TextureRect = TextureRect.new()
	icon_rect.name = node_name
	icon_rect.texture = EvaEditorTheme.icon_sized("circle-x", 12)
	icon_rect.custom_minimum_size = Vector2(12.0, 12.0)
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_rect.modulate = EvaEditorTheme.TEXT_ERROR
	return icon_rect


static func _make_error_field_box() -> StyleBoxFlat:
	return EvaEditorTheme.make_flat_box(
		EvaEditorTheme.BG_INPUT,
		EvaEditorTheme.TEXT_ERROR,
		1,
		EvaEditorTheme.RADIUS,
		EvaEditorTheme.SP_8,
		7,
	)


func _update_counter_state(
	err_icon: TextureRect,
	lbl: Label,
	edit: TextEdit,
	cur_len: int,
	limit: int,
) -> void:
	lbl.text = "%d / %d" % [cur_len, limit]
	if cur_len > limit:
		err_icon.visible = true
		lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_PRIMARY)
		edit.add_theme_stylebox_override("normal", _make_error_field_box())
	else:
		err_icon.visible = false
		edit.remove_theme_stylebox_override("normal")
		if cur_len * 10 >= limit * 9:
			lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_WARN)
		else:
			lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
