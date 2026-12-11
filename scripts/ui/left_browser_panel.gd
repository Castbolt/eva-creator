class_name LeftBrowserPanel
extends TabContainer
## Left dock: icon-only tabs for Episodes, Actors, Variables, Commands and Issues (with badge).

signal episode_selected(episode_id: String)
signal episode_renamed(old_id: String, new_id: String)
signal project_mutated()
signal issue_selected(episode_id: String, node_id: String)
signal status_message(msg: String)

const TAB_EPISODES: int = 0
const TAB_ACTORS: int = 1
const TAB_VARIABLES: int = 2
const TAB_COMMANDS: int = 3
const TAB_ISSUES: int = 4

const TAB_SPECS: Array[Array] = [
	["clapperboard", "Episodes"],
	["users", "Actors"],
	["variable", "Variables"],
	["square-terminal", "Commands"],
	["triangle-alert", "Issues"],
]
## §15.8: tab tooltips carry the Ctrl+1…5 shortcut.
const TAB_TOOLTIPS: Array[String] = [
	"Episodes (Ctrl+1)",
	"Actors (Ctrl+2)",
	"Variables (Ctrl+3)",
	"Commands (Ctrl+4)",
	"Issues (Ctrl+5)",
]

var _project: StoryProject = null
var _active_episode_id: String = ""
var _issues: Array[Dictionary] = []
var _has_validated: bool = false
var _issues_badge_count: int = 0

var _issues_badge: PanelContainer = null
var _issues_badge_lbl: Label = null

# Episodes tab
var _ep_list: _BrowserItemList = null
var _ep_id_edit: LineEdit = null
var _ep_title_edit: LineEdit = null
var _ep_error_row: HBoxContainer = null
var _ep_error_lbl: Label = null

# Actors tab
var _actor_list: _BrowserItemList = null
var _actor_id_edit: LineEdit = null
var _actor_name_edit: LineEdit = null
var _actor_emos_edit: LineEdit = null
var _actor_color_edit: LineEdit = null

# Variables tab
var _var_list: _BrowserItemList = null
var _var_id_edit: LineEdit = null
var _var_type_opt: OptionButton = null
var _var_def_edit: LineEdit = null

# Commands tab
var _cmd_list: _BrowserItemList = null
var _cmd_id_edit: LineEdit = null
var _cmd_desc_edit: LineEdit = null
var _cmd_mocks_edit: TextEdit = null
var _cmd_error_row: HBoxContainer = null
var _cmd_error_lbl: Label = null

# Issues tab
var _issues_summary: Label = null
var _issues_list: _BrowserItemList = null


## ItemList with right-aligned Mono 12 row counters using TEXT_MUTED_SELECTED on selected/hovered rows (§0.1 C5).
class _BrowserItemList:
	extends ItemList

	var _counters: Array[String] = []
	var _hovered_index: int = -1


	func clear_rows() -> void:
		clear()
		_counters.clear()
		_hovered_index = -1


	func add_row(
		label_text: String,
		counter_text: String = "",
		tooltip_str: String = "",
		icon_tex: Texture2D = null,
	) -> int:
		var idx: int = add_item(label_text, icon_tex)
		_counters.append(counter_text)
		set_item_tooltip(idx, tooltip_str if not tooltip_str.is_empty() else label_text)
		return idx


	func get_counter_text(index: int) -> String:
		if index < 0 or index >= _counters.size():
			return ""
		return _counters[index]


	func get_counter_color(index: int, hovered_override: bool = false) -> Color:
		if hovered_override or is_selected(index) or index == _hovered_index:
			return EvaEditorTheme.TEXT_MUTED_SELECTED
		return EvaEditorTheme.TEXT_MUTED


	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			var mm: InputEventMouseMotion = event as InputEventMouseMotion
			var hit: int = get_item_at_position(mm.position, true)
			if hit != _hovered_index:
				_hovered_index = hit
				queue_redraw()


	func _notification(what: int) -> void:
		if what == NOTIFICATION_MOUSE_EXIT and _hovered_index != -1:
			_hovered_index = -1
			queue_redraw()


	func _draw() -> void:
		if _counters.is_empty():
			return
		var font: Font = EvaEditorTheme.mono_font()
		var font_size: int = EvaEditorTheme.FONT_DATA
		var vbar: VScrollBar = get_v_scroll_bar()
		var scroll_y: float = vbar.value if vbar != null and vbar.visible else 0.0
		var right_edge: float = size.x - (vbar.size.x if vbar != null and vbar.visible else 0.0) - 8.0
		for i: int in range(mini(item_count, _counters.size())):
			var cnt: String = _counters[i]
			if cnt.is_empty():
				continue
			var rect: Rect2 = get_item_rect(i, true)
			var y_top: float = rect.position.y - scroll_y
			if y_top + rect.size.y < 0.0 or y_top > size.y:
				continue
			var text_sz: Vector2 = font.get_string_size(
				cnt,
				HORIZONTAL_ALIGNMENT_RIGHT,
				-1.0,
				font_size,
			)
			var is_hi: bool = is_selected(i) or i == _hovered_index
			var bg_col: Color = EvaEditorTheme.SURFACE_SELECTED if is_hi else EvaEditorTheme.SURFACE
			var pad_rect: Rect2 = Rect2(
				right_edge - text_sz.x - 6.0,
				y_top + 1.0,
				text_sz.x + 10.0,
				maxf(rect.size.y - 2.0, 0.0),
			)
			draw_rect(pad_rect, bg_col, true)
			var baseline_y: float = y_top + (rect.size.y - text_sz.y) * 0.5 + font.get_ascent(
				font_size
			)
			draw_string(
				font,
				Vector2(right_edge - text_sz.x, baseline_y),
				cnt,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1.0,
				font_size,
				get_counter_color(i),
			)


func _ready() -> void:
	name = "LeftBrowserPanel"
	theme_type_variation = EvaEditorTheme.VAR_ICON_TABS
	custom_minimum_size = Vector2(float(EvaEditorSettings.LEFT_WIDTH_MIN), 0.0)
	focus_mode = Control.FOCUS_NONE
	var tb: TabBar = get_tab_bar()
	tb.focus_mode = Control.FOCUS_NONE

	_build_episodes_tab()
	_build_actors_tab()
	_build_variables_tab()
	_build_commands_tab()
	_build_issues_tab()

	for i: int in range(TAB_SPECS.size()):
		set_tab_title(i, "")
		set_tab_icon(i, EvaEditorTheme.icon(str(TAB_SPECS[i][0])))

	_build_issues_badge(tb)
	var _cr: int = resized.connect(_position_issues_badge)
	var _ctb: int = tb.resized.connect(_position_issues_badge)
	refresh_texts()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh_texts()


func bind_project(project: StoryProject, active_ep_id: String) -> void:
	_project = project
	_active_episode_id = active_ep_id
	_has_validated = false
	_issues = []
	refresh_all()


func set_active_episode(episode_id: String) -> void:
	_active_episode_id = episode_id
	_refresh_episodes()


func set_issues(issues: Array[Dictionary]) -> void:
	_issues = issues
	_has_validated = true
	_refresh_issues()


func show_issues_tab() -> void:
	current_tab = TAB_ISSUES


func get_issues_badge_count() -> int:
	return _issues_badge_count


func get_issues_badge_label() -> Label:
	return _issues_badge_lbl


func refresh_texts() -> void:
	var tb: TabBar = get_tab_bar()
	for i: int in range(TAB_SPECS.size()):
		tb.set_tab_tooltip(i, tr(TAB_TOOLTIPS[i]))
	_refresh_issues()


func refresh_all() -> void:
	_refresh_episodes()
	_refresh_actors()
	_refresh_variables()
	_refresh_commands()
	_refresh_issues()


func save_episode_fields(new_id: String, new_title: String) -> bool:
	_ep_id_edit.text = new_id
	_ep_title_edit.text = new_title
	return _apply_save_episode()


func add_new_episode_from_fields(custom_id: String = "", custom_title: String = "") -> String:
	_ep_id_edit.text = custom_id
	_ep_title_edit.text = custom_title
	return _apply_add_episode()


func save_command_fields(cmd_id: String, desc: String, mocks_json: String) -> bool:
	_cmd_id_edit.text = cmd_id
	_cmd_desc_edit.text = desc
	_cmd_mocks_edit.text = mocks_json
	return _apply_save_cmd()


func get_cmd_error_text() -> String:
	return _cmd_error_lbl.text if _cmd_error_lbl != null else ""


func get_episode_counter_color(index: int, hovered: bool = false) -> Color:
	if _ep_list == null:
		return EvaEditorTheme.TEXT_MUTED
	return _ep_list.get_counter_color(index, hovered)


func get_episode_counter_text(index: int) -> String:
	if _ep_list == null:
		return ""
	return _ep_list.get_counter_text(index)


func _build_issues_badge(tb: TabBar) -> void:
	_issues_badge = PanelContainer.new()
	_issues_badge.name = "IssuesBadge"
	_issues_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_issues_badge.visible = false
	_issues_badge_lbl = Label.new()
	_issues_badge_lbl.name = "IssuesBadgeLabel"
	_issues_badge_lbl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_issues_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_issues_badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_issues_badge_lbl.add_theme_font_override("font", EvaEditorTheme.mono_font())
	_issues_badge_lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_CAPS)
	_issues_badge_lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_PRIMARY)
	_issues_badge.add_child(_issues_badge_lbl)
	tb.add_child(_issues_badge)


func _position_issues_badge() -> void:
	if _issues_badge == null or not _issues_badge.visible:
		return
	var tb: TabBar = get_tab_bar()
	if tb == null or TAB_ISSUES >= tb.tab_count:
		return
	var rect: Rect2 = tb.get_tab_rect(TAB_ISSUES)
	if rect.size.x <= 0.0:
		return
	var bsize: Vector2 = _issues_badge.get_combined_minimum_size()
	_issues_badge.size = bsize
	_issues_badge.position = Vector2(
		rect.position.x + rect.size.x - bsize.x - 2.0,
		rect.position.y + 2.0,
	)


func _make_section_header(
	caption: String,
	add_tip: String = "",
	on_add: Callable = Callable(),
) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var lbl: Label = Label.new()
	lbl.text = caption
	lbl.uppercase = true
	lbl.theme_type_variation = EvaEditorTheme.VAR_SECTION_HEADER
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(lbl)
	if on_add.is_valid():
		var add_btn: Button = _make_icon_button("plus", add_tip, on_add)
		add_btn.name = "AddButton"
		row.add_child(add_btn)
	return row


func _make_form_actions(
	on_apply: Callable,
	delete_tip: String,
	on_delete: Callable,
) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var apply_btn: Button = Button.new()
	apply_btn.name = "ApplyButton"
	apply_btn.text = "Apply"
	apply_btn.theme_type_variation = EvaEditorTheme.VAR_PRIMARY_BUTTON
	apply_btn.focus_mode = Control.FOCUS_NONE
	var _ca: int = apply_btn.pressed.connect(on_apply)
	row.add_child(apply_btn)
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	var del_btn: Button = _make_icon_button("trash-2", delete_tip, on_delete)
	del_btn.name = "DeleteButton"
	row.add_child(del_btn)
	return row


func _make_icon_button(icon_name: String, tip: String, callback: Callable) -> Button:
	var btn: Button = Button.new()
	btn.icon = EvaEditorTheme.icon(icon_name)
	btn.tooltip_text = tip
	btn.theme_type_variation = EvaEditorTheme.VAR_INLINE_TOOL_BUTTON
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(
		float(EvaEditorTheme.INLINE_BTN),
		float(EvaEditorTheme.INLINE_BTN),
	)
	var _c: int = btn.pressed.connect(callback)
	return btn


func _make_data_list(node_name: String) -> _BrowserItemList:
	var list: _BrowserItemList = _BrowserItemList.new()
	list.name = node_name
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	list.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return list


func _make_error_row(row_name: String, label_name: String) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = row_name
	row.add_theme_constant_override("separation", EvaEditorTheme.SP_4)
	row.visible = false
	var icon_rect: TextureRect = TextureRect.new()
	icon_rect.texture = EvaEditorTheme.icon_sized("circle-x", 12)
	icon_rect.custom_minimum_size = Vector2(12.0, 12.0)
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_rect.modulate = EvaEditorTheme.TEXT_ERROR
	row.add_child(icon_rect)
	var lbl: Label = Label.new()
	lbl.name = label_name
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_LABEL)
	lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_PRIMARY)
	row.add_child(lbl)
	return row


func _make_id_edit(node_name: String, placeholder: String) -> LineEdit:
	var le: LineEdit = LineEdit.new()
	le.name = node_name
	le.placeholder_text = placeholder
	le.add_theme_font_override("font", EvaEditorTheme.mono_font())
	le.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_DATA)
	return le


func _make_inset_form(node_name: String) -> VBoxContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.name = node_name
	panel.theme_type_variation = EvaEditorTheme.VAR_INSET_PANEL
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", EvaEditorTheme.SP_8)
	panel.add_child(vbox)
	return vbox


func _build_episodes_tab() -> void:
	var box: VBoxContainer = VBoxContainer.new()
	box.name = "EpisodesPage"
	box.add_theme_constant_override("separation", 6)
	add_child(box)

	box.add_child(
		_make_section_header(
			"Episodes",
			"Add episode",
			func() -> void:
				var _id: String = _apply_add_episode(),
		)
	)

	_ep_list = _make_data_list("EpisodesList")
	var _c1: int = _ep_list.item_selected.connect(_on_ep_list_selected)
	box.add_child(_ep_list)

	var form: VBoxContainer = _make_inset_form("EpisodeForm")
	box.add_child(form.get_parent())

	_ep_id_edit = _make_id_edit("EpisodeIdEdit", "Episode ID")
	form.add_child(_ep_id_edit)

	_ep_title_edit = LineEdit.new()
	_ep_title_edit.name = "EpisodeTitleEdit"
	_ep_title_edit.placeholder_text = "Title"
	form.add_child(_ep_title_edit)

	_ep_error_row = _make_error_row("EpisodeErrorRow", "EpisodeErrorLabel")
	_ep_error_lbl = _ep_error_row.get_node("EpisodeErrorLabel") as Label
	form.add_child(_ep_error_row)

	form.add_child(
		_make_form_actions(
			func() -> void:
				var _ok: bool = _apply_save_episode(),
			"Delete episode",
			_on_delete_episode,
		)
	)


func _build_actors_tab() -> void:
	var box: VBoxContainer = VBoxContainer.new()
	box.name = "ActorsPage"
	box.add_theme_constant_override("separation", 6)
	add_child(box)

	box.add_child(_make_section_header("Actors", "Add actor", _on_prepare_new_actor))

	_actor_list = _make_data_list("ActorsList")
	var _c1: int = _actor_list.item_selected.connect(_on_actor_selected)
	box.add_child(_actor_list)

	var form: VBoxContainer = _make_inset_form("ActorForm")
	box.add_child(form.get_parent())

	_actor_id_edit = _make_id_edit("ActorIdEdit", "Actor ID (guest_01)")
	form.add_child(_actor_id_edit)

	_actor_name_edit = LineEdit.new()
	_actor_name_edit.name = "ActorNameEdit"
	_actor_name_edit.placeholder_text = "Display name"
	form.add_child(_actor_name_edit)

	_actor_emos_edit = LineEdit.new()
	_actor_emos_edit.name = "ActorEmotionsEdit"
	_actor_emos_edit.placeholder_text = "Emotions, comma-separated"
	form.add_child(_actor_emos_edit)

	_actor_color_edit = LineEdit.new()
	_actor_color_edit.name = "ActorColorEdit"
	_actor_color_edit.placeholder_text = "Color (#7aa2c4)"
	form.add_child(_actor_color_edit)

	form.add_child(_make_form_actions(_on_save_actor, "Delete actor", _on_delete_actor))


func _build_variables_tab() -> void:
	var box: VBoxContainer = VBoxContainer.new()
	box.name = "VariablesPage"
	box.add_theme_constant_override("separation", 6)
	add_child(box)

	box.add_child(_make_section_header("Variables", "Add variable", _on_prepare_new_var))

	_var_list = _make_data_list("VariablesList")
	var _c1: int = _var_list.item_selected.connect(_on_var_selected)
	box.add_child(_var_list)

	var form: VBoxContainer = _make_inset_form("VariableForm")
	box.add_child(form.get_parent())

	_var_id_edit = _make_id_edit("VarIdEdit", "Variable ID")
	form.add_child(_var_id_edit)

	_var_type_opt = OptionButton.new()
	_var_type_opt.name = "VarTypeOption"
	_var_type_opt.focus_mode = Control.FOCUS_NONE
	_var_type_opt.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_var_type_opt.add_item(VarDef.TYPE_STRING)
	_var_type_opt.add_item(VarDef.TYPE_INT)
	_var_type_opt.add_item(VarDef.TYPE_BOOL)
	form.add_child(_var_type_opt)

	_var_def_edit = LineEdit.new()
	_var_def_edit.name = "VarDefaultEdit"
	_var_def_edit.placeholder_text = "Default value"
	form.add_child(_var_def_edit)

	form.add_child(_make_form_actions(_on_save_var, "Delete variable", _on_delete_var))


func _build_commands_tab() -> void:
	var box: VBoxContainer = VBoxContainer.new()
	box.name = "CommandsPage"
	box.add_theme_constant_override("separation", 6)
	add_child(box)

	box.add_child(_make_section_header("Commands", "Add command", _on_prepare_new_cmd))

	_cmd_list = _make_data_list("CommandsList")
	var _c1: int = _cmd_list.item_selected.connect(_on_cmd_selected)
	box.add_child(_cmd_list)

	var form: VBoxContainer = _make_inset_form("CommandForm")
	box.add_child(form.get_parent())

	_cmd_id_edit = _make_id_edit("CmdIdEdit", "Command ID (select_lens)")
	form.add_child(_cmd_id_edit)

	_cmd_desc_edit = LineEdit.new()
	_cmd_desc_edit.name = "CmdDescEdit"
	_cmd_desc_edit.placeholder_text = "Description"
	form.add_child(_cmd_desc_edit)

	var mock_lbl: Label = Label.new()
	mock_lbl.text = "Mock outputs (JSON array)"
	mock_lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_LABEL)
	mock_lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	form.add_child(mock_lbl)

	_cmd_mocks_edit = TextEdit.new()
	_cmd_mocks_edit.name = "CmdMocksEdit"
	_cmd_mocks_edit.custom_minimum_size = Vector2(0.0, 95.0)
	_cmd_mocks_edit.placeholder_text = "[{\"label\": \"OK\", \"vars\": {}}]"
	_cmd_mocks_edit.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	form.add_child(_cmd_mocks_edit)

	_cmd_error_row = _make_error_row("CmdErrorRow", "CmdErrorLabel")
	_cmd_error_lbl = _cmd_error_row.get_node("CmdErrorLabel") as Label
	form.add_child(_cmd_error_row)

	form.add_child(
		_make_form_actions(
			func() -> void:
				var _ok: bool = _apply_save_cmd(),
			"Delete command",
			_on_delete_cmd,
		)
	)


func _build_issues_tab() -> void:
	var box: VBoxContainer = VBoxContainer.new()
	box.name = "IssuesPage"
	box.add_theme_constant_override("separation", 6)
	add_child(box)

	box.add_child(_make_section_header("Issues"))

	_issues_summary = Label.new()
	_issues_summary.name = "IssuesSummary"
	_issues_summary.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_issues_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_issues_summary.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_LABEL)
	_issues_summary.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	box.add_child(_issues_summary)

	_issues_list = _make_data_list("IssuesList")
	_issues_list.fixed_icon_size = Vector2i(
		EvaEditorTheme.ICON_SIZE_SMALL,
		EvaEditorTheme.ICON_SIZE_SMALL,
	)
	var _c1: int = _issues_list.item_selected.connect(_on_issue_clicked)
	box.add_child(_issues_list)


func _refresh_episodes() -> void:
	_ep_list.clear_rows()
	if _project == null:
		return
	for i: int in range(_project.episodes.size()):
		var ep: EpisodeDef = _project.episodes[i]
		var full_label: String = "%s — %s" % [ep.id, ep.title]
		var count_str: String = str(ep.nodes.size())
		var idx: int = _ep_list.add_row(full_label, count_str, "%s (%s)" % [full_label, count_str])
		if ep.id == _active_episode_id:
			_ep_list.select(idx)
			_ep_id_edit.text = ep.id
			_ep_title_edit.text = ep.title


func _refresh_actors() -> void:
	_actor_list.clear_rows()
	if _project == null:
		return
	for a: ActorDef in _project.actors:
		var _idx: int = _actor_list.add_row("%s (%s)" % [a.id, a.display_name])


func _refresh_variables() -> void:
	_var_list.clear_rows()
	if _project == null:
		return
	for v: VarDef in _project.variables:
		var _idx: int = _var_list.add_row("%s : %s = %s" % [v.id, v.var_type, v.default_value])


func _refresh_commands() -> void:
	_cmd_list.clear_rows()
	if _project == null:
		return
	for c: CommandDef in _project.commands:
		var full_tip: String = tr("%s (%d mock)") % [c.id, c.mock_outputs.size()]
		var _idx: int = _cmd_list.add_row(c.id, str(c.mock_outputs.size()), full_tip)


func _refresh_issues() -> void:
	if _issues_list == null:
		return
	_issues_list.clear_rows()
	var err_count: int = EvaGraphValidator.count_by_severity(
		_issues,
		EvaGraphValidator.SEVERITY_ERROR,
	)
	var warn_count: int = EvaGraphValidator.count_by_severity(
		_issues,
		EvaGraphValidator.SEVERITY_WARNING,
	)
	_issues_badge_count = err_count if err_count > 0 else warn_count

	var tb: TabBar = get_tab_bar()
	if tb != null and TAB_ISSUES < tb.tab_count:
		if err_count > 0 or warn_count > 0:
			tb.set_tab_tooltip(
				TAB_ISSUES,
				tr("Issues (Ctrl+5) · %d errors, %d warnings") % [err_count, warn_count],
			)
		else:
			tb.set_tab_tooltip(TAB_ISSUES, tr(TAB_TOOLTIPS[TAB_ISSUES]))

	if _issues_badge != null:
		if _issues_badge_count > 0:
			var badge_col: Color = EvaEditorTheme.TEXT_ERROR if err_count > 0 else EvaEditorTheme.TEXT_WARN
			_issues_badge.add_theme_stylebox_override(
				"panel",
				EvaEditorTheme.make_flat_box(EvaEditorTheme.SURFACE, badge_col, 1, 0, 4, 0),
			)
			_issues_badge_lbl.add_theme_color_override(
				"font_color",
				EvaEditorTheme.TEXT_PRIMARY if err_count > 0 else EvaEditorTheme.TEXT_WARN,
			)
			_issues_badge_lbl.text = str(_issues_badge_count)
			_issues_badge.visible = true
			_position_issues_badge()
			call_deferred("_position_issues_badge")
		else:
			_issues_badge_lbl.text = ""
			_issues_badge.visible = false

	if not _has_validated:
		_issues_summary.text = tr("Run Validate (F7) to check the scenario.")
		_issues_summary.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
		return

	if err_count == 0 and warn_count == 0:
		_issues_summary.text = tr("No issues found.")
		_issues_summary.add_theme_color_override("font_color", EvaEditorTheme.TEXT_OK)
	else:
		_issues_summary.text = tr("Validation: %d errors, %d warnings") % [err_count, warn_count]
		_issues_summary.add_theme_color_override(
			"font_color",
			EvaEditorTheme.TEXT_PRIMARY if err_count > 0 else EvaEditorTheme.TEXT_WARN,
		)

	var err_icon: Texture2D = EvaEditorTheme.icon("circle-x")
	var warn_icon: Texture2D = EvaEditorTheme.icon("triangle-alert")
	for item: Dictionary in _issues:
		var sev: String = EvaJsonUtil.get_str(item, "severity", EvaGraphValidator.SEVERITY_ERROR)
		var is_err: bool = sev == EvaGraphValidator.SEVERITY_ERROR
		var msg: String = EvaJsonUtil.get_str(item, "message", "")
		var idx: int = _issues_list.add_row(msg, "", msg, err_icon if is_err else warn_icon)
		var icon_col: Color = EvaEditorTheme.TEXT_ERROR if is_err else EvaEditorTheme.TEXT_WARN
		var text_col: Color = EvaEditorTheme.TEXT_PRIMARY if is_err else EvaEditorTheme.TEXT_WARN
		_issues_list.set_item_custom_fg_color(idx, text_col)
		_issues_list.set_item_icon_modulate(idx, icon_col)


func _on_ep_list_selected(index: int) -> void:
	if _project == null or index < 0 or index >= _project.episodes.size():
		return
	var ep: EpisodeDef = _project.episodes[index]
	_active_episode_id = ep.id
	_ep_id_edit.text = ep.id
	_ep_title_edit.text = ep.title
	_ep_error_row.visible = false
	episode_selected.emit(ep.id)


func _apply_add_episode() -> String:
	if _project == null:
		return ""
	_ep_error_row.visible = false
	var requested_id: String = _ep_id_edit.text.strip_edges()
	var base_id: String = requested_id
	if base_id.is_empty() or _project.has_episode(base_id) or not EpisodeDef.is_valid_id(base_id):
		base_id = _project.generate_episode_id("episode")

	var title: String = _ep_title_edit.text.strip_edges()
	if (
		title.is_empty()
		or (
			_project.get_episode(_active_episode_id) != null
			and title == _project.get_episode(_active_episode_id).title
		)
	):
		title = tr("Episode %d") % (_project.episodes.size() + 1)

	var ep: EpisodeDef = EpisodeDef.create(base_id, title)
	var n_start: NodeDef = NodeDef.create("start", NodeDef.TYPE_START, Vector2(60.0, 160.0))
	var n_end: NodeDef = NodeDef.create("end_01", NodeDef.TYPE_END, Vector2(400.0, 160.0))
	ep.nodes.append(n_start)
	ep.nodes.append(n_end)
	var _c: bool = ep.add_connection("start", 0, "end_01", 0)
	_project.episodes.append(ep)
	_active_episode_id = ep.id
	_refresh_episodes()
	episode_selected.emit(ep.id)
	project_mutated.emit()
	return ep.id


func _apply_save_episode() -> bool:
	if _project == null:
		return false
	var ep: EpisodeDef = _project.get_episode(_active_episode_id)
	if ep == null:
		return false
	_ep_error_row.visible = false
	var old_id: String = ep.id
	var new_id: String = _ep_id_edit.text.strip_edges()
	var new_title: String = _ep_title_edit.text.strip_edges()
	var renamed: bool = false

	if new_id != old_id:
		if not EpisodeDef.is_valid_id(new_id):
			_ep_error_lbl.text = tr("Episode ID: only A-Z, a-z, 0-9, _ and - are allowed.")
			_ep_error_row.visible = true
			status_message.emit(_ep_error_lbl.text)
			return false
		if _project.has_episode(new_id):
			_ep_error_lbl.text = tr("An episode with ID '%s' already exists.") % new_id
			_ep_error_row.visible = true
			status_message.emit(_ep_error_lbl.text)
			return false
		if _project.rename_episode(old_id, new_id):
			_active_episode_id = new_id
			renamed = true

	if not new_title.is_empty():
		ep.title = new_title

	_refresh_episodes()
	if renamed:
		episode_renamed.emit(old_id, new_id)
	project_mutated.emit()
	return true


func _on_delete_episode() -> void:
	if _project == null or _project.episodes.size() <= 1:
		return
	var deleted_id: String = _active_episode_id
	for i: int in range(_project.episodes.size()):
		if _project.episodes[i].id == deleted_id:
			_project.episodes.remove_at(i)
			break
	_active_episode_id = _project.episodes[0].id
	_refresh_episodes()
	episode_selected.emit(_active_episode_id)
	project_mutated.emit()
	status_message.emit(tr("Deleted %s — Ctrl+Z to undo") % deleted_id)


func _on_prepare_new_actor() -> void:
	if _project == null:
		return
	_actor_list.deselect_all()
	var idx: int = _project.actors.size() + 1
	var candidate: String = "actor_%02d" % idx
	while _project.has_actor(candidate):
		idx += 1
		candidate = "actor_%02d" % idx
	_actor_id_edit.text = candidate
	_actor_name_edit.text = ""
	_actor_emos_edit.text = "neutral"
	_actor_color_edit.text = "#7aa2c4"
	_actor_id_edit.grab_focus()


func _on_actor_selected(index: int) -> void:
	if _project == null or index < 0 or index >= _project.actors.size():
		return
	var a: ActorDef = _project.actors[index]
	_actor_id_edit.text = a.id
	_actor_name_edit.text = a.display_name
	_actor_emos_edit.text = ", ".join(PackedStringArray(a.emotions))
	_actor_color_edit.text = a.color


func _on_save_actor() -> void:
	if _project == null:
		return
	var aid: String = _actor_id_edit.text.strip_edges()
	if aid.is_empty():
		return
	var dname: String = _actor_name_edit.text.strip_edges()
	if dname.is_empty():
		dname = aid
	var emos: Array[String] = []
	for raw: String in _actor_emos_edit.text.split(","):
		var clean: String = raw.strip_edges()
		if not clean.is_empty() and not emos.has(clean):
			emos.append(clean)
	var col: String = _actor_color_edit.text.strip_edges()
	if col.is_empty():
		col = "#7aa2c4"

	var existing: ActorDef = _project.get_actor(aid)
	if existing != null:
		existing.display_name = dname
		existing.emotions = emos
		existing.color = col
	else:
		_project.actors.append(ActorDef.create(aid, dname, emos, col))
	_refresh_actors()
	project_mutated.emit()


func _on_delete_actor() -> void:
	if _project == null:
		return
	var aid: String = _actor_id_edit.text.strip_edges()
	var removed: bool = false
	for i: int in range(_project.actors.size() - 1, -1, -1):
		if _project.actors[i].id == aid:
			_project.actors.remove_at(i)
			removed = true
			break
	if not removed:
		return
	_refresh_actors()
	project_mutated.emit()
	status_message.emit(tr("Deleted %s — Ctrl+Z to undo") % aid)


func _on_prepare_new_var() -> void:
	if _project == null:
		return
	_var_list.deselect_all()
	var idx: int = _project.variables.size() + 1
	var candidate: String = "var_%02d" % idx
	while _project.has_variable(candidate):
		idx += 1
		candidate = "var_%02d" % idx
	_var_id_edit.text = candidate
	_var_type_opt.select(0)
	_var_def_edit.text = ""
	_var_id_edit.grab_focus()


func _on_var_selected(index: int) -> void:
	if _project == null or index < 0 or index >= _project.variables.size():
		return
	var v: VarDef = _project.variables[index]
	_var_id_edit.text = v.id
	for i: int in range(_var_type_opt.item_count):
		if _var_type_opt.get_item_text(i) == v.var_type:
			_var_type_opt.select(i)
			break
	_var_def_edit.text = v.default_value


func _on_save_var() -> void:
	if _project == null:
		return
	var vid: String = _var_id_edit.text.strip_edges()
	if vid.is_empty():
		return
	var vtype: String = _var_type_opt.get_item_text(_var_type_opt.selected)
	var def_val: String = _var_def_edit.text.strip_edges()
	var existing: VarDef = _project.get_variable(vid)
	if existing != null:
		existing.var_type = vtype
		existing.default_value = def_val
	else:
		_project.variables.append(VarDef.create(vid, vtype, def_val))
	_refresh_variables()
	project_mutated.emit()


func _on_delete_var() -> void:
	if _project == null:
		return
	var vid: String = _var_id_edit.text.strip_edges()
	var removed: bool = false
	for i: int in range(_project.variables.size() - 1, -1, -1):
		if _project.variables[i].id == vid:
			_project.variables.remove_at(i)
			removed = true
			break
	if not removed:
		return
	_refresh_variables()
	project_mutated.emit()
	status_message.emit(tr("Deleted %s — Ctrl+Z to undo") % vid)


func _on_prepare_new_cmd() -> void:
	if _project == null:
		return
	_cmd_list.deselect_all()
	var idx: int = _project.commands.size() + 1
	var candidate: String = "cmd_%02d" % idx
	while _project.has_command(candidate):
		idx += 1
		candidate = "cmd_%02d" % idx
	_cmd_id_edit.text = candidate
	_cmd_desc_edit.text = ""
	_cmd_mocks_edit.text = "[]"
	_cmd_error_row.visible = false
	_cmd_error_lbl.text = ""
	_cmd_id_edit.grab_focus()


func _on_cmd_selected(index: int) -> void:
	if _project == null or index < 0 or index >= _project.commands.size():
		return
	var c: CommandDef = _project.commands[index]
	_cmd_id_edit.text = c.id
	_cmd_desc_edit.text = c.description
	_cmd_mocks_edit.text = JSON.stringify(c.mock_outputs, "  ", true)
	_cmd_error_row.visible = false
	_cmd_error_lbl.text = ""


func _apply_save_cmd() -> bool:
	if _project == null:
		return false
	var cid: String = _cmd_id_edit.text.strip_edges()
	if cid.is_empty():
		return false
	var desc: String = _cmd_desc_edit.text.strip_edges()
	var mocks: Array[Dictionary] = []
	var raw_json: String = _cmd_mocks_edit.text.strip_edges()
	if not raw_json.is_empty():
		var parser: JSON = JSON.new()
		var parse_err: Error = parser.parse(raw_json)
		if parse_err != OK or typeof(parser.data) != TYPE_ARRAY:
			_cmd_error_lbl.text = (
				tr("JSON error in mock outputs (line %d): %s. Existing mocks were kept.")
				% [parser.get_error_line(), parser.get_error_message()]
			)
			_cmd_error_row.visible = true
			status_message.emit(_cmd_error_lbl.text)
			return false
		var arr: Array = parser.data
		for i: int in range(arr.size()):
			if typeof(arr[i]) != TYPE_DICTIONARY:
				_cmd_error_lbl.text = (
					tr("Mock outputs error: item #%d must be a JSON object.") % (i + 1)
				)
				_cmd_error_row.visible = true
				status_message.emit(_cmd_error_lbl.text)
				return false
			var item_d: Dictionary = arr[i]
			mocks.append(item_d.duplicate(true))

	_cmd_error_row.visible = false
	_cmd_error_lbl.text = ""
	var existing: CommandDef = _project.get_command(cid)
	if existing != null:
		existing.description = desc
		existing.mock_outputs = mocks
	else:
		_project.commands.append(CommandDef.create(cid, desc, mocks))
	_refresh_commands()
	project_mutated.emit()
	return true


func _on_delete_cmd() -> void:
	if _project == null:
		return
	var cid: String = _cmd_id_edit.text.strip_edges()
	var removed: bool = false
	for i: int in range(_project.commands.size() - 1, -1, -1):
		if _project.commands[i].id == cid:
			_project.commands.remove_at(i)
			removed = true
			break
	if not removed:
		return
	_refresh_commands()
	project_mutated.emit()
	status_message.emit(tr("Deleted %s — Ctrl+Z to undo") % cid)


func _on_issue_clicked(index: int) -> void:
	if index < 0 or index >= _issues.size():
		return
	var item: Dictionary = _issues[index]
	var ep_id: String = EvaJsonUtil.get_str(item, "episode_id", "")
	var node_id: String = EvaJsonUtil.get_str(item, "node_id", "")
	issue_selected.emit(ep_id, node_id)
