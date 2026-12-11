class_name SimulatorPanel
extends VBoxContainer
## Right panel → Simulator: plays the scenario in memory in the scenario language.

signal active_node_changed(episode_id: String, node_id: String)
signal split_ratio_changed(ratio: float)

const SPLIT_RATIO_DEFAULT: float = 0.62
const VARS_MIN_H: float = 90.0

var _project: StoryProject = null
var _runner: EvaLiveRunner = null
var _language: String = StoryProject.DEFAULT_SCENARIO_LANGUAGE
var _active_episode_id: String = ""
var _voice_player: AudioStreamPlayer = null
var _auto_voice_btn: Button = null
var _lang_chip_lbl: Label = null
var _split: VSplitContainer = null
var _split_ratio: float = SPLIT_RATIO_DEFAULT
var _btn_restart: Button = null

var _status_lbl: Label = null
var _transcript_scroll: ScrollContainer = null
var _transcript_box: VBoxContainer = null
var _actions_box: VBoxContainer = null
var _vars_grid: GridContainer = null
var _btn_next: Button = null
var _btn_back: Button = null
var _ctrl_bar: HBoxContainer = null
var _empty_state: EvaEmptyState = null
var _run_btn: Button = null
var _idle: bool = true


func _ready() -> void:
	name = "SimulatorPanel"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 6)

	_runner = EvaLiveRunner.new()
	_runner.name = "LiveRunner"
	add_child(_runner)
	var _c1: int = _runner.speech_shown.connect(_on_speech_shown)
	var _c2: int = _runner.choices_offered.connect(_on_choices_offered)
	var _c3: int = _runner.command_requested.connect(_on_command_requested)
	var _c4: int = _runner.variable_changed.connect(_on_variable_changed)
	var _c5: int = _runner.episode_changed.connect(_on_episode_changed)
	var _c6: int = _runner.scenario_finished.connect(_on_scenario_finished)

	_voice_player = AudioStreamPlayer.new()
	_voice_player.name = "VoiceAudioPlayer"
	add_child(_voice_player)

	_build_ui()


func _exit_tree() -> void:
	stop_voice_playback()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_vars_table()


func advance_if_waiting() -> void:
	if _runner != null and _btn_next != null and not _btn_next.disabled:
		_runner.advance()


func play_voice_clip(wav_path: String) -> bool:
	stop_voice_playback()
	if wav_path.is_empty() or _voice_player == null:
		return false
	var stream: AudioStreamWAV = EvaWavLoader.load_wav_file(wav_path)
	if stream == null:
		return false
	_voice_player.stream = stream
	if AudioServer.get_driver_name() != "Dummy":
		_voice_player.play()
	return true


func stop_voice_playback() -> void:
	if _voice_player != null:
		_voice_player.stop()
		_voice_player.stream = null


func is_auto_voice_enabled() -> bool:
	return _auto_voice_btn != null and _auto_voice_btn.button_pressed


func get_control_buttons() -> Array[Button]:
	return [_btn_restart, _btn_back, _btn_next, _auto_voice_btn]


func get_split() -> VSplitContainer:
	return _split


func get_language() -> String:
	return _language


## Transcript share of the VSplit (0.2 .. 0.9).
func set_split_ratio(ratio: float) -> void:
	_split_ratio = clampf(ratio, 0.2, 0.9)
	_apply_split_ratio()


func bind_project(project: StoryProject) -> void:
	stop_voice_playback()
	_project = project
	_runner.bind_project(_project)
	_clear_transcript()
	_clear_actions()
	_refresh_vars_table()
	_status_lbl.text = tr("Ready to simulate.")
	_set_idle(true)


func set_active_episode(episode_id: String) -> void:
	_active_episode_id = episode_id


func set_language(lang: String) -> void:
	_language = StoryProject.normalize_scenario_language(lang)
	_runner.set_language(_language)
	if _lang_chip_lbl != null:
		_lang_chip_lbl.text = _language.to_upper()


func start_simulation(episode_id: String = "") -> bool:
	stop_voice_playback()
	if _project == null:
		return false
	var target_ep: String = episode_id if not episode_id.is_empty() else _active_episode_id
	_runner.bind_project(_project)
	_runner.set_language(_language)
	_clear_transcript()
	_clear_actions()
	_set_idle(false)
	var ok: bool = _runner.start(target_ep)
	_refresh_vars_table()
	if not ok:
		_status_lbl.text = tr("Could not start the simulation (check the START node).")
	return ok


func get_runner() -> EvaLiveRunner:
	return _runner


func is_idle() -> bool:
	return _idle


func get_empty_state() -> EvaEmptyState:
	return _empty_state


## §15.5: before the first run only the empty state is shown (toolbar, line row, transcript,
## Actions and Variables are hidden).
func _set_idle(idle: bool) -> void:
	_idle = idle
	if _empty_state == null:
		return
	_empty_state.visible = idle
	_ctrl_bar.visible = not idle
	_status_lbl.visible = not idle
	_split.visible = not idle


func _build_ui() -> void:
	_empty_state = EvaEmptyState.create(
		"SimulatorEmptyState",
		"play",
		"Not running",
		"Run the scenario to read it line by line and watch variables change.",
	)
	_run_btn = _empty_state.add_primary("RunFromStartButton", "Run from start")
	_run_btn.icon = EvaEditorTheme.icon_sized("play", EvaEditorTheme.ICON_SIZE_SMALL)
	_run_btn.tooltip_text = "Run from start (F5)"
	var _crun: int = _run_btn.pressed.connect(
		func() -> void:
			var _ok: bool = start_simulation(_active_episode_id),
	)
	add_child(_empty_state)

	var ctrl_bar: HBoxContainer = HBoxContainer.new()
	_ctrl_bar = ctrl_bar
	ctrl_bar.name = "ControlBar"
	ctrl_bar.add_theme_constant_override("separation", 2)

	_btn_restart = _make_tool("RestartButton", "rotate-ccw", "Restart from START", null)
	var _cs: int = _btn_restart.pressed.connect(
		func() -> void:
			var _ok: bool = start_simulation(_active_episode_id),
	)
	ctrl_bar.add_child(_btn_restart)
	_btn_back = _make_tool("StepBackButton", "step-back", "Step back", _alt_key(KEY_LEFT))
	var _cb: int = _btn_back.pressed.connect(_on_step_back_pressed)
	ctrl_bar.add_child(_btn_back)
	_btn_next = _make_tool("NextLineButton", "step-forward", "Next line", _alt_key(KEY_RIGHT))
	var _cn: int = _btn_next.pressed.connect(
		func() -> void:
			_runner.advance(),
	)
	ctrl_bar.add_child(_btn_next)
	_auto_voice_btn = _make_tool("AutoVoiceButton", "audio-lines", "Auto-play voice clips", null)
	_auto_voice_btn.toggle_mode = true
	_auto_voice_btn.button_pressed = true
	ctrl_bar.add_child(_auto_voice_btn)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ctrl_bar.add_child(spacer)
	var chip: PanelContainer = PanelContainer.new()
	chip.name = "LanguageChip"
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.tooltip_text = "Scenario language (change it in the top bar)"
	chip.mouse_filter = Control.MOUSE_FILTER_STOP
	chip.add_theme_stylebox_override(
		"panel",
		EvaEditorTheme.make_chip_box(EvaEditorTheme.SURFACE_RAISED, EvaEditorTheme.BORDER_SUBTLE),
	)
	_lang_chip_lbl = Label.new()
	_lang_chip_lbl.text = _language.to_upper()
	_lang_chip_lbl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_lang_chip_lbl.add_theme_font_override("font", EvaEditorTheme.caps_font())
	_lang_chip_lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_CAPS)
	_lang_chip_lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	chip.add_child(_lang_chip_lbl)
	ctrl_bar.add_child(chip)
	add_child(ctrl_bar)

	_status_lbl = Label.new()
	_status_lbl.name = "SimStatus"
	_status_lbl.text = tr("Press Restart (F5) to start a run.")
	_status_lbl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_LABEL)
	_status_lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	add_child(_status_lbl)

	_split = VSplitContainer.new()
	_split.name = "TranscriptSplit"
	_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_split)
	var _cdr: int = _split.drag_ended.connect(_on_split_drag_ended)
	var _crs: int = _split.resized.connect(_apply_split_ratio)

	var top: VBoxContainer = VBoxContainer.new()
	top.name = "TranscriptColumn"
	top.add_theme_constant_override("separation", 6)
	top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top.custom_minimum_size = Vector2(0.0, VARS_MIN_H)
	_split.add_child(top)

	_transcript_scroll = ScrollContainer.new()
	_transcript_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_transcript_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_transcript_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_transcript_box = VBoxContainer.new()
	_transcript_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_transcript_box.add_theme_constant_override("separation", 6)
	_transcript_scroll.add_child(_transcript_box)
	top.add_child(_transcript_scroll)

	var act_title: Label = Label.new()
	act_title.text = "Actions"
	act_title.theme_type_variation = EvaEditorTheme.VAR_SECTION_HEADER
	top.add_child(act_title)
	_actions_box = VBoxContainer.new()
	_actions_box.name = "Actions"
	_actions_box.add_theme_constant_override("separation", 6)
	top.add_child(_actions_box)

	var bottom: VBoxContainer = VBoxContainer.new()
	bottom.name = "VariablesColumn"
	bottom.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bottom.custom_minimum_size = Vector2(0.0, VARS_MIN_H)
	_split.add_child(bottom)
	var var_title: Label = Label.new()
	var_title.text = "Variables"
	var_title.theme_type_variation = EvaEditorTheme.VAR_SECTION_HEADER
	bottom.add_child(var_title)
	var var_scroll: ScrollContainer = ScrollContainer.new()
	var_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_vars_grid = GridContainer.new()
	_vars_grid.name = "VariablesGrid"
	_vars_grid.columns = 3
	_vars_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vars_grid.add_theme_constant_override("h_separation", 10)
	_vars_grid.add_theme_constant_override("v_separation", 4)
	var_scroll.add_child(_vars_grid)
	bottom.add_child(var_scroll)
	_set_idle(true)


func _make_tool(node_name: String, icon_name: String, tip: String, sc: Shortcut) -> Button:
	var btn: Button = Button.new()
	btn.name = node_name
	btn.icon = EvaEditorTheme.icon(icon_name)
	btn.tooltip_text = tip
	btn.theme_type_variation = EvaEditorTheme.VAR_CANVAS_TOOL_BUTTON
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(
		float(EvaEditorTheme.CANVAS_BTN),
		float(EvaEditorTheme.CANVAS_BTN),
	)
	if sc != null:
		btn.shortcut = sc
		btn.shortcut_in_tooltip = true
		btn.shortcut_feedback = false
	return btn


static func _alt_key(key: Key) -> Shortcut:
	var ev: InputEventKey = InputEventKey.new()
	ev.keycode = key
	ev.alt_pressed = true
	var sc: Shortcut = Shortcut.new()
	sc.events = [ev]
	return sc


func _apply_split_ratio() -> void:
	if _split == null or _split.size.y <= 1.0:
		return
	var sep: float = float(_split.get_theme_constant("separation"))
	var target: int = roundi((_split.size.y - sep) * _split_ratio)
	var half: int = floori((_split.size.y - sep) * 0.5)
	_split.split_offset = target - half


func _on_split_drag_ended() -> void:
	if _split == null or _split.size.y <= 1.0:
		return
	var first: Control = _split.get_child(0) as Control
	_split_ratio = clampf(first.size.y / _split.size.y, 0.2, 0.9)
	split_ratio_changed.emit(_split_ratio)


func _on_speech_shown(actor_id: String, emotion: String, text: String, line_id: String) -> void:
	stop_voice_playback()
	var speaker_label: String = actor_id
	var accent: Color = EvaEditorTheme.ACCENT_STRONG
	if _project != null:
		var actor: ActorDef = _project.get_actor(actor_id)
		if actor != null:
			speaker_label = actor.display_name
			if Color.html_is_valid(actor.color):
				accent = Color.html(actor.color)
	if not emotion.is_empty():
		speaker_label = "%s (%s)" % [speaker_label, emotion]

	_append_card(speaker_label, text, accent)
	_status_lbl.text = tr("Line: %s [%s]") % [line_id, _language.to_upper()]
	_clear_actions()
	_btn_next.disabled = false

	var clip_path: String = _resolve_current_speech_clip()
	if not clip_path.is_empty():
		var audio_row: HBoxContainer = HBoxContainer.new()
		audio_row.add_theme_constant_override("separation", 6)

		var play_btn: Button = _make_tool(
			"PlayClipButton",
			"play",
			tr("Play clip (%s)") % _language,
			null,
		)
		var clip_cap: String = clip_path
		var _cp: int = play_btn.pressed.connect(
			func() -> void:
				var _ok: bool = play_voice_clip(clip_cap),
		)
		audio_row.add_child(play_btn)

		var stop_btn: Button = _make_tool("StopClipButton", "square", "Stop", null)
		var _cs: int = stop_btn.pressed.connect(stop_voice_playback)
		audio_row.add_child(stop_btn)

		_actions_box.add_child(audio_row)
		if is_auto_voice_enabled():
			var _auto_ok: bool = play_voice_clip(clip_path)

	var next_btn: Button = Button.new()
	next_btn.text = "Next"
	next_btn.theme_type_variation = EvaEditorTheme.VAR_PRIMARY_BUTTON
	next_btn.focus_mode = Control.FOCUS_NONE
	var _cn: int = next_btn.pressed.connect(
		func() -> void:
			_runner.advance(),
	)
	_actions_box.add_child(next_btn)

	_refresh_vars_table()
	active_node_changed.emit(_runner.state.current_episode_id, _runner.state.current_node_id)


func _resolve_current_speech_clip() -> String:
	if _project == null or _runner == null:
		return ""
	var ep: EpisodeDef = _project.get_episode(_runner.state.current_episode_id)
	if ep == null:
		return ""
	var nd: NodeDef = ep.get_node_by_id(_runner.state.current_node_id)
	if nd == null or nd.node_type != NodeDef.TYPE_SPEECH:
		return ""
	return nd.get_voice_clip_for_language(_language)


func _on_choices_offered(options: Array[Dictionary]) -> void:
	stop_voice_playback()
	_status_lbl.text = tr("Player choice (%d options)") % options.size()
	_clear_actions()
	_btn_next.disabled = true

	if options.is_empty():
		_append_card(
			tr("Warning"),
			tr("No options available (all conditions are false)."),
			EvaEditorTheme.TEXT_WARN,
		)
		return

	for i: int in range(options.size()):
		var opt: Dictionary = options[i]
		var btn: Button = Button.new()
		btn.text = "%d. %s" % [i + 1, EvaJsonUtil.get_str(opt, "text", tr("Option %d") % (i + 1))]
		btn.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		var idx_cap: int = i
		var txt_cap: String = EvaJsonUtil.get_str(opt, "text", "")
		var _c: int = btn.pressed.connect(
			func() -> void:
				_append_card(tr("Choice"), txt_cap, EvaEditorTheme.PORT_COLOR_CHOICE)
				var _ok: bool = _runner.select_choice(idx_cap),
		)
		_actions_box.add_child(btn)

	_refresh_vars_table()
	active_node_changed.emit(_runner.state.current_episode_id, _runner.state.current_node_id)


func _on_command_requested(command_id: String, payload: Dictionary) -> void:
	stop_voice_playback()
	var payload_str: String = JSON.stringify(payload)
	_append_card(
		tr("Command: %s") % command_id,
		"Payload: %s" % payload_str,
		EvaEditorTheme.get_node_header_color(NodeDef.TYPE_COMMAND),
	)
	if _runner.get_waiting_mode() != NodeDef.TYPE_COMMAND:
		return

	_status_lbl.text = tr("Waiting for command: %s") % command_id
	_clear_actions()
	_btn_next.disabled = true

	var cmd_def: CommandDef = _project.get_command(command_id) if _project != null else null
	if cmd_def != null and not cmd_def.mock_outputs.is_empty():
		for m: Dictionary in cmd_def.mock_outputs:
			var m_label: String = EvaJsonUtil.get_str(m, "label", tr("Run"))
			var m_vars: Dictionary = EvaJsonUtil.get_dict(m, "vars").duplicate(true)
			var btn: Button = Button.new()
			btn.text = tr("Mock: %s") % m_label
			btn.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.focus_mode = Control.FOCUS_NONE
			var _cm: int = btn.pressed.connect(
				func() -> void:
					var _ok: bool = _runner.complete_command(m_vars),
			)
			_actions_box.add_child(btn)
	else:
		var btn_default: Button = Button.new()
		btn_default.text = tr("Mock: finish command (%s)") % command_id
		btn_default.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		btn_default.focus_mode = Control.FOCUS_NONE
		var _cd: int = btn_default.pressed.connect(
			func() -> void:
				var _ok: bool = _runner.complete_command({ }),
		)
		_actions_box.add_child(btn_default)

	_refresh_vars_table()
	active_node_changed.emit(_runner.state.current_episode_id, _runner.state.current_node_id)


func _on_variable_changed(_var_id: String, _new_value: String) -> void:
	_refresh_vars_table()


func _on_episode_changed(episode_id: String) -> void:
	_append_card(tr("Episode"), tr("Loaded episode: %s") % episode_id, EvaEditorTheme.TEXT_OK)


func _on_scenario_finished() -> void:
	stop_voice_playback()
	var err_msg: String = _runner.get_last_error()
	if err_msg.is_empty():
		_status_lbl.text = tr("Scenario finished.")
	else:
		_status_lbl.text = tr("Scenario finished: %s") % err_msg
	_btn_next.disabled = true
	_clear_actions()
	_append_card(
		tr("End"),
		tr("End of scenario.") if err_msg.is_empty() else tr("Scenario finished: %s") % err_msg,
		EvaEditorTheme.get_node_header_color(NodeDef.TYPE_END),
	)

	var restart_btn: Button = Button.new()
	restart_btn.text = "Play again"
	restart_btn.focus_mode = Control.FOCUS_NONE
	var _cr: int = restart_btn.pressed.connect(
		func() -> void:
			var _ok: bool = start_simulation(_active_episode_id),
	)
	_actions_box.add_child(restart_btn)
	_refresh_vars_table()
	active_node_changed.emit(_runner.state.current_episode_id, "")


func _on_step_back_pressed() -> void:
	stop_voice_playback()
	if not _runner.can_step_back():
		return
	_append_card(tr("Step back"), tr("Returned to the previous step."), EvaEditorTheme.TEXT_MUTED)
	var _ok: bool = _runner.step_back()
	_refresh_vars_table()


func _append_card(header: String, body: String, accent: Color) -> void:
	var card: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = EvaEditorTheme.make_flat_box(
		EvaEditorTheme.BG_CARD,
		accent,
		1,
		EvaEditorTheme.RADIUS_CARD,
		8,
		6,
	)
	sb.border_width_left = 3
	card.add_theme_stylebox_override("panel", sb)

	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	card.add_child(v)

	var h_lbl: Label = Label.new()
	h_lbl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	h_lbl.text = header
	h_lbl.add_theme_color_override("font_color", accent.lightened(0.25))
	v.add_child(h_lbl)

	var b_lbl: Label = Label.new()
	b_lbl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b_lbl.text = body
	b_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(b_lbl)

	_transcript_box.add_child(card)
	call_deferred("_scroll_transcript_to_bottom")


func _scroll_transcript_to_bottom() -> void:
	if _transcript_scroll == null:
		return
	var vbar: VScrollBar = _transcript_scroll.get_v_scroll_bar()
	if vbar != null:
		_transcript_scroll.scroll_vertical = ceili(vbar.max_value)


func _clear_transcript() -> void:
	for child: Node in _transcript_box.get_children():
		_transcript_box.remove_child(child)
		child.queue_free()


func _clear_actions() -> void:
	for child: Node in _actions_box.get_children():
		_actions_box.remove_child(child)
		child.queue_free()


func _refresh_vars_table() -> void:
	for child: Node in _vars_grid.get_children():
		_vars_grid.remove_child(child)
		child.queue_free()

	if _project == null:
		return

	_add_grid_cell(tr("Name"), EvaEditorTheme.TEXT_MUTED)
	_add_grid_cell(tr("Type"), EvaEditorTheme.TEXT_MUTED)
	_add_grid_cell(tr("Value"), EvaEditorTheme.TEXT_MUTED)

	for vd: VarDef in _project.variables:
		_add_grid_cell(vd.id, EvaEditorTheme.TEXT_PRIMARY)
		_add_grid_cell(vd.var_type, EvaEditorTheme.TEXT_MUTED)
		var val_str: String = _runner.state.get_str(vd.id, vd.default_value)
		_add_grid_cell(val_str if not val_str.is_empty() else tr("(empty)"), EvaEditorTheme.TEXT_OK)


func _add_grid_cell(text: String, color: Color) -> void:
	var lbl: Label = Label.new()
	lbl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	lbl.text = text
	lbl.add_theme_color_override("font_color", color)
	_vars_grid.add_child(lbl)
