class_name SimulatorPanel
extends VBoxContainer
## Right panel → Simulator: plays the scenario in memory in the scenario language.

signal active_node_changed(episode_id: String, node_id: String)
signal split_ratio_changed(ratio: float)

const SPLIT_RATIO_DEFAULT: float = 0.62
const VARS_MIN_H: float = 90.0
const TOOLBAR_H: float = 40.0
const LINE_ROW_H: float = 24.0
const CARD_GAP: int = 8
const CARD_PAD_X: int = 12
const CARD_PAD_Y: int = 8
const CURRENT_BAR_W: float = 2.0
const SCROLL_TAIL: int = 8
## System card tags (caps Mono, never translated, like the node tags).
const TAG_CHOICE: String = "CHOICE"
const TAG_SET: String = "SET"
const TAG_COMMAND: String = "COMMAND"
const TAG_END: String = "END"
const TAG_EPISODE: String = "EPISODE"
const TAG_BACK: String = "BACK"
const TAG_WARNING: String = "WARNING"

var _project: StoryProject = null
var _runner: EvaLiveRunner = null
var _language: String = StoryProject.DEFAULT_SCENARIO_LANGUAGE
var _active_episode_id: String = ""
var _voice_player: AudioStreamPlayer = null
var _auto_voice_btn: Button = null
var _split: VSplitContainer = null
var _split_ratio: float = SPLIT_RATIO_DEFAULT
var _btn_restart: Button = null

var _line_id_lbl: Label = null
var _line_row: HBoxContainer = null
var _current_card: PanelContainer = null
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
	add_theme_constant_override("separation", EvaEditorTheme.SP_4)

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
	_set_line_id("")
	_set_idle(true)


func set_active_episode(episode_id: String) -> void:
	_active_episode_id = episode_id


func set_language(lang: String) -> void:
	_language = StoryProject.normalize_scenario_language(lang)
	_runner.set_language(_language)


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
		_append_card(
			TAG_WARNING,
			tr("Could not start the simulation (check the START node)."),
			true,
		)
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
	_line_row.visible = not idle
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
	ctrl_bar.custom_minimum_size = Vector2(0.0, TOOLBAR_H)
	ctrl_bar.alignment = BoxContainer.ALIGNMENT_BEGIN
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

	add_child(ctrl_bar)

	_line_row = HBoxContainer.new()
	_line_row.name = "LineRow"
	_line_row.custom_minimum_size = Vector2(0.0, LINE_ROW_H)
	_line_row.add_theme_constant_override("separation", EvaEditorTheme.SP_8)
	var line_cap: Label = Label.new()
	line_cap.name = "LineCaption"
	line_cap.text = "Line"
	line_cap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line_cap.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_LABEL)
	line_cap.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	_line_row.add_child(line_cap)
	_line_id_lbl = Label.new()
	_line_id_lbl.name = "LineId"
	_line_id_lbl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_line_id_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_line_id_lbl.clip_text = true
	_line_id_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_line_id_lbl.add_theme_font_override("font", EvaEditorTheme.mono_font())
	_line_id_lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_DATA)
	_line_id_lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_PRIMARY)
	_line_row.add_child(_line_id_lbl)
	add_child(_line_row)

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
	_transcript_scroll.name = "TranscriptScroll"
	var tail: MarginContainer = MarginContainer.new()
	tail.name = "TranscriptTail"
	tail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tail.add_theme_constant_override("margin_bottom", SCROLL_TAIL)
	_transcript_box = VBoxContainer.new()
	_transcript_box.name = "TranscriptBox"
	_transcript_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_transcript_box.add_theme_constant_override("separation", CARD_GAP)
	tail.add_child(_transcript_box)
	_transcript_scroll.add_child(tail)
	top.add_child(_transcript_scroll)

	top.add_child(_make_section_header("ActionsHeader", "Actions"))
	_actions_box = VBoxContainer.new()
	_actions_box.name = "Actions"
	_actions_box.add_theme_constant_override("separation", 6)
	top.add_child(_actions_box)

	var bottom: VBoxContainer = VBoxContainer.new()
	bottom.name = "VariablesColumn"
	bottom.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bottom.custom_minimum_size = Vector2(0.0, VARS_MIN_H)
	_split.add_child(bottom)
	bottom.add_child(_make_section_header("VariablesHeader", "Variables"))
	var var_scroll: ScrollContainer = ScrollContainer.new()
	var_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_vars_grid = GridContainer.new()
	_vars_grid.name = "VariablesGrid"
	_vars_grid.columns = 2
	_vars_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vars_grid.add_theme_constant_override("h_separation", EvaEditorTheme.SP_16)
	_vars_grid.add_theme_constant_override("v_separation", EvaEditorTheme.SP_8)
	var_scroll.add_child(_vars_grid)
	bottom.add_child(var_scroll)
	_set_idle(true)


## §15.6 section header: 16 above, SemiBold 16, a 1 px BORDER_SUBTLE rule, 8 below.
func _make_section_header(node_name: String, text: String) -> VBoxContainer:
	var box: VBoxContainer = VBoxContainer.new()
	box.name = node_name
	box.add_theme_constant_override("separation", 0)
	var above: Control = Control.new()
	above.custom_minimum_size = Vector2(0.0, float(EvaEditorTheme.SP_16))
	box.add_child(above)
	var lbl: Label = Label.new()
	lbl.name = "Title"
	lbl.text = text
	lbl.add_theme_font_override("font", EvaEditorTheme.bold_font())
	lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_SECTION)
	lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_PRIMARY)
	box.add_child(lbl)
	var rule: ColorRect = ColorRect.new()
	rule.name = "Rule"
	rule.color = EvaEditorTheme.BORDER_SUBTLE
	rule.custom_minimum_size = Vector2(0.0, 1.0)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(rule)
	var below: Control = Control.new()
	below.custom_minimum_size = Vector2(0.0, float(EvaEditorTheme.SP_8))
	box.add_child(below)
	return box


func _set_line_id(node_id: String) -> void:
	if _line_id_lbl != null:
		_line_id_lbl.text = node_id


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
	if _project != null:
		var actor: ActorDef = _project.get_actor(actor_id)
		if actor != null:
			var resolved: Dictionary = _project.resolve(actor.display_names, _language)
			var disp: String = EvaJsonUtil.get_str(resolved, "text", "")
			speaker_label = disp if not disp.is_empty() else actor.id
	if not emotion.is_empty():
		speaker_label = "%s (%s)" % [speaker_label, emotion]

	_append_card(speaker_label, text, false)
	_set_line_id(line_id)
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
	_set_line_id(_runner.state.current_node_id)
	_clear_actions()
	_btn_next.disabled = true

	if options.is_empty():
		_append_card(TAG_WARNING, tr("No options available (all conditions are false)."), true)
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
				_append_card(TAG_CHOICE, txt_cap, true)
				var _ok: bool = _runner.select_choice(idx_cap),
		)
		_actions_box.add_child(btn)

	_refresh_vars_table()
	active_node_changed.emit(_runner.state.current_episode_id, _runner.state.current_node_id)


func _on_command_requested(command_id: String, payload: Dictionary) -> void:
	stop_voice_playback()
	var payload_str: String = JSON.stringify(payload)
	_append_card(TAG_COMMAND, "%s %s" % [command_id, payload_str], true, true)
	if _runner.get_waiting_mode() != NodeDef.TYPE_COMMAND:
		return

	_set_line_id(_runner.state.current_node_id)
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


func _on_variable_changed(var_id: String, new_value: String) -> void:
	if not _idle:
		_append_card(TAG_SET, "%s = %s" % [var_id, new_value], true, true)
	_refresh_vars_table()


func _on_episode_changed(episode_id: String) -> void:
	_append_card(TAG_EPISODE, tr("Loaded episode: %s") % episode_id, true)


func _on_scenario_finished() -> void:
	stop_voice_playback()
	var err_msg: String = _runner.get_last_error()
	_set_line_id(_runner.state.current_node_id)
	_btn_next.disabled = true
	_clear_actions()
	_append_card(
		TAG_END,
		tr("End of scenario.") if err_msg.is_empty() else tr("Scenario finished: %s") % err_msg,
		true,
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
	_append_card(TAG_BACK, tr("Returned to the previous step."), true)
	var _ok: bool = _runner.step_back()
	_refresh_vars_table()


## §15.6 card: BG_BASE, 1 px BORDER_SUBTLE, padding 8 / 12. Speech cards carry the speaker in
## 12 SemiBold muted; system cards carry a caps Mono tag. The newest card is the current one.
func _append_card(header: String, body: String, is_system: bool, mono_body: bool = false) -> void:
	var card: PanelContainer = PanelContainer.new()
	card.name = "Card%d" % _transcript_box.get_child_count()
	var sb: StyleBoxFlat = EvaEditorTheme.make_flat_box(
		EvaEditorTheme.BG_BASE,
		EvaEditorTheme.BORDER_SUBTLE,
		1,
		0,
		CARD_PAD_X,
		CARD_PAD_Y,
	)
	card.add_theme_stylebox_override("panel", sb)

	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", EvaEditorTheme.SP_4)
	card.add_child(v)

	if is_system:
		var tag: PanelContainer = PanelContainer.new()
		tag.name = "Tag"
		tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		tag.add_theme_stylebox_override(
			"panel",
			EvaEditorTheme.make_chip_box(Color.TRANSPARENT, EvaEditorTheme.BORDER_SUBTLE),
		)
		var tag_lbl: Label = Label.new()
		tag_lbl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		tag_lbl.text = header
		tag_lbl.add_theme_font_override("font", EvaEditorTheme.caps_font())
		tag_lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_CAPS)
		tag_lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
		tag.add_child(tag_lbl)
		v.add_child(tag)
	else:
		var h_lbl: Label = Label.new()
		h_lbl.name = "Speaker"
		h_lbl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		h_lbl.text = header
		h_lbl.add_theme_font_override("font", EvaEditorTheme.bold_font())
		h_lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_LABEL)
		h_lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
		v.add_child(h_lbl)

	var b_lbl: Label = Label.new()
	b_lbl.name = "Body"
	b_lbl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b_lbl.text = body
	b_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if mono_body:
		b_lbl.add_theme_font_override("font", EvaEditorTheme.mono_font())
		b_lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_DATA)
	else:
		b_lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_BODY)
		var line_gap: int = 20 - roundi(
			EvaEditorTheme.base_font().get_height(EvaEditorTheme.FONT_BODY)
		)
		b_lbl.add_theme_constant_override("line_spacing", maxi(0, line_gap))
	b_lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_PRIMARY)
	v.add_child(b_lbl)

	_transcript_box.add_child(card)
	_mark_current(card)
	_scroll_to_last_card.call_deferred()


## Moves the 2 px BORDER_SIM_ACTIVE bar (inside the 1 px border) to `card`.
func _mark_current(card: PanelContainer) -> void:
	if _current_card != null and is_instance_valid(_current_card):
		var old_bar: Node = _current_card.get_node_or_null("CurrentBar")
		if old_bar != null:
			_current_card.remove_child(old_bar)
			old_bar.queue_free()
	_current_card = card
	# The container fits the bar to the padded content rect, so it draws back out to the card
	# edge: 2 px wide, just inside the 1 px border, full card height.
	var bar: Control = Control.new()
	bar.name = "CurrentBar"
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var _cd: int = bar.draw.connect(
		func() -> void:
			var inset: Vector2 = Vector2(float(CARD_PAD_X - 1), float(CARD_PAD_Y - 1))
			bar.draw_rect(
				Rect2(-inset, Vector2(CURRENT_BAR_W, bar.size.y + inset.y * 2.0)),
				EvaEditorTheme.BORDER_SIM_ACTIVE,
			),
	)
	card.add_child(bar)


## §15.6 auto-scroll: one frame after a card is added, its bottom edge + 8 px is visible.
func _scroll_to_last_card() -> void:
	if _transcript_scroll == null or _transcript_box.get_child_count() == 0:
		return
	await get_tree().process_frame
	if _transcript_box.get_child_count() == 0:
		return
	var last: Control = _transcript_box.get_child(-1) as Control
	var bottom: float = last.position.y + last.size.y + float(SCROLL_TAIL)
	var page: float = _transcript_scroll.size.y
	if bottom > float(_transcript_scroll.scroll_vertical) + page:
		_transcript_scroll.scroll_vertical = ceili(bottom - page)


func _clear_transcript() -> void:
	_current_card = null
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

	_add_grid_cell(tr("Name").to_upper(), EvaEditorTheme.TEXT_MUTED, true)
	_add_grid_cell(tr("Value").to_upper(), EvaEditorTheme.TEXT_MUTED, true)

	for vd: VarDef in _project.variables:
		_add_grid_cell(vd.id, EvaEditorTheme.TEXT_PRIMARY)
		var val_str: String = _runner.state.get_str(vd.id, vd.default_value)
		if val_str.is_empty():
			_add_grid_cell(tr("(empty)"), EvaEditorTheme.TEXT_MUTED)
		else:
			_add_grid_cell(val_str, EvaEditorTheme.TEXT_PRIMARY)


func _add_grid_cell(text: String, color: Color, caps: bool = false) -> void:
	var lbl: Label = Label.new()
	lbl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	lbl.text = text
	lbl.add_theme_font_override(
		"font",
		EvaEditorTheme.caps_font() if caps else EvaEditorTheme.mono_font(),
	)
	lbl.add_theme_font_size_override(
		"font_size",
		EvaEditorTheme.FONT_CAPS if caps else EvaEditorTheme.FONT_DATA,
	)
	lbl.add_theme_color_override("font_color", color)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vars_grid.add_child(lbl)
