class_name LeftBrowserPanel
extends TabContainer
## Left dock: icon-only tabs for Episodes, Actors, Variables, Commands and Issues (spec §15.9, §15.10).

signal episode_selected(episode_id: String)
signal episode_renamed(old_id: String, new_id: String)
signal project_mutated()
signal issue_selected(episode_id: String, node_id: String)
signal issue_language_selected(language_code: String)
signal status_message(msg: String)

const TAB_EPISODES: int = 0
const TAB_ACTORS: int = 1
const TAB_VARIABLES: int = 2
const TAB_COMMANDS: int = 3
const TAB_ISSUES: int = 4
## Tabs that own a list + form pair (everything except Issues).
const FORM_TAB_COUNT: int = 4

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
const PAGE_NAMES: Array[String] = [
	"EpisodesPage",
	"ActorsPage",
	"VariablesPage",
	"CommandsPage",
	"IssuesPage",
]
const NEW_TIPS: Array[String] = ["New episode", "New actor", "New variable", "New command"]
const DELETE_TIPS: Array[String] = [
	"Delete episode",
	"Delete actor",
	"Delete variable",
	"Delete command",
]

## §15.9 measures.
const HEADER_H: int = 36
const HEADER_PAD_LEFT: int = 12
const HEADER_PAD_RIGHT: int = 4
const LIST_INSET: int = 4
## Content starts h_separation / 2 = 8 px from the row edge (2 px bar + 6).
const LIST_H_SEPARATION: int = 16
const LIST_PAD_X: int = 8
## Episode index slot: Mono 12 "01" is ~14 px; 16 + 6 keeps an 8 px gap before the name.
const INDEX_SLOT_PX: int = 16
const INDEX_GAP_PX: int = 6
## Minimum clearance between truncated row text and the right-aligned Mono 12 counter (F-P2-04).
const COUNTER_GAP_PX: float = 8.0
const FORM_PAD: int = 12
const FORM_LABEL_GAP: int = 4
const FORM_GROUP_GAP: int = 12
const FORM_TITLE_GAP: int = 8
const ACTIONS_GAP: int = 8
const APPLY_MIN_W: int = 88
const DELETE_BTN_PX: int = 32
const ISSUE_MAX_LINES: int = 2
const ISSUE_ROW_H: int = 28
const ISSUE_LINE_PITCH: int = 20
const ISSUE_ICON_GAP: int = 8
const ISSUES_DOT_PX: int = 6
const ISSUES_DOT_OFFSET: Vector2 = Vector2(30.0, 8.0)

var _project: StoryProject = null
var _active_episode_id: String = ""
var _scenario_language: String = StoryProject.DEFAULT_SCENARIO_LANGUAGE
var _issues: Array[Dictionary] = []
var _has_validated: bool = false
var _issues_badge_count: int = 0

var _issues_dot: _IssuesDot = null

# Per form tab (0…3): list, header count, form band and its controls.
var _lists: Array[_BrowserItemList] = []
var _count_labels: Array[Label] = []
var _forms: Array[PanelContainer] = []
var _form_titles: Array[Label] = []
var _apply_btns: Array[Button] = []
var _cancel_btns: Array[Button] = []
var _delete_btns: Array[Button] = []
var _first_fields: Array[Control] = []
var _create_mode: Array[bool] = [false, false, false, false]
var _selected_ids: Array[String] = ["", "", "", ""]

# Episodes tab
var _ep_list: _BrowserItemList = null
var _ep_id_edit: LineEdit = null
var _ep_title_edit: LineEdit = null
var _ep_title_tag: EvaTranslatableTag = null
var _ep_error_row: HBoxContainer = null
var _ep_error_lbl: Label = null

# Actors tab
var _actor_list: _BrowserItemList = null
var _actor_id_edit: LineEdit = null
var _actor_name_edit: LineEdit = null
var _actor_name_tag: EvaTranslatableTag = null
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
var _issues_count_lbl: Label = null
var _issues_summary: Label = null
var _issues_rows: VBoxContainer = null
var _issue_messages: Dictionary[int, String] = { }
var _issue_fit_widths: Dictionary[int, float] = { }


## Issues status dot (§15.10): 6 × 6 square in TEXT_ERROR / TEXT_WARN on an 8 × 8
## SURFACE_RAISED outline box, so it stays separate from the tab glyph.
class _IssuesDot:
	extends Control

	var dot_color: Color = EvaEditorTheme.TEXT_ERROR


	func _draw() -> void:
		draw_rect(
			Rect2(Vector2(-1.0, -1.0), size + Vector2(2.0, 2.0)),
			EvaEditorTheme.SURFACE_RAISED,
		)
		draw_rect(Rect2(Vector2.ZERO, size), dot_color)


## ItemList with an optional Mono 12 index slot on the left and right-aligned Mono 12 counters,
## both in TEXT_MUTED_SELECTED on selected/hovered rows (§0.1 C5, §15.9).
class _BrowserItemList:
	extends ItemList

	static var _slot_tex: ImageTexture = null

	var _counters: Array[String] = []
	var _prefixes: Array[String] = []
	var _full_labels: Array[String] = []
	var _hovered_index: int = -1
	var _fit_queued: bool = false


	func _ready() -> void:
		var _cr: int = resized.connect(_queue_fit_row_labels)
		var vbar: VScrollBar = get_v_scroll_bar()
		if vbar != null:
			var _cv: int = vbar.visibility_changed.connect(_queue_fit_row_labels)


	static func _index_slot_texture() -> ImageTexture:
		if _slot_tex == null:
			_slot_tex = ImageTexture.create_from_image(
				Image.create_empty(
					LeftBrowserPanel.INDEX_SLOT_PX,
					LeftBrowserPanel.INDEX_SLOT_PX,
					false,
					Image.FORMAT_RGBA8,
				),
			)
		return _slot_tex


	func clear_rows() -> void:
		clear()
		_counters.clear()
		_prefixes.clear()
		_full_labels.clear()
		_hovered_index = -1


	func add_row(
		label_text: String,
		counter_text: String = "",
		tooltip_str: String = "",
		prefix_text: String = "",
	) -> int:
		var slot: Texture2D = null if prefix_text.is_empty() else _index_slot_texture()
		var idx: int = add_item(label_text, slot)
		_counters.append(counter_text)
		_prefixes.append(prefix_text)
		_full_labels.append(label_text)
		set_item_tooltip(idx, tooltip_str if not tooltip_str.is_empty() else label_text)
		_queue_fit_row_labels()
		return idx


	func get_full_label(index: int) -> String:
		if index < 0 or index >= _full_labels.size():
			return ""
		return _full_labels[index]


	func _queue_fit_row_labels() -> void:
		if _fit_queued or not is_inside_tree():
			return
		_fit_queued = true
		call_deferred("fit_row_labels_now")


	## Elides row labels before right-aligned counters with >= COUNTER_GAP_PX clearance (F-P2-04).
	func fit_row_labels_now() -> void:
		_fit_queued = false
		if size.x <= 0.0 or item_count == 0:
			return
		var body_font: Font = get_theme_font("font")
		var body_size: int = get_theme_font_size("font_size")
		if body_font == null or body_size <= 0:
			return
		var mono_font: Font = EvaEditorTheme.mono_font()
		var mono_size: int = EvaEditorTheme.FONT_DATA
		var vbar: VScrollBar = get_v_scroll_bar()
		var vbar_w: float = vbar.size.x if vbar != null and vbar.visible else 0.0
		var right_edge: float = size.x - vbar_w - 8.0
		var half_sep: float = floorf(float(maxi(get_theme_constant("h_separation"), 0)) * 0.5)
		var icon_margin: int = maxi(get_theme_constant("icon_margin"), 0)
		var icon_adv: float = float(fixed_icon_size.x) + float(icon_margin)
		for i: int in range(mini(item_count, _full_labels.size())):
			var full: String = _full_labels[i]
			var cnt: String = _counters[i] if i < _counters.size() else ""
			if cnt.is_empty():
				if get_item_text(i) != full:
					set_item_text(i, full)
				continue
			var rect: Rect2 = get_item_rect(i, true)
			var text_left: float = rect.position.x + half_sep
			if get_item_icon(i) != null:
				text_left += icon_adv
			var cnt_sz: Vector2 = mono_font.get_string_size(
				cnt,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1.0,
				mono_size,
			)
			var limit_right: float = right_edge - cnt_sz.x - LeftBrowserPanel.COUNTER_GAP_PX
			var max_w: float = maxf(0.0, limit_right - text_left)
			var elided: String = _elide_to_width(body_font, body_size, full, max_w)
			if get_item_text(i) != elided:
				set_item_text(i, elided)


	func get_counter_clearance(index: int) -> float:
		if index < 0 or index >= item_count or index >= _counters.size():
			return -1.0
		var cnt: String = _counters[index]
		if cnt.is_empty():
			return -1.0
		var body_font: Font = get_theme_font("font")
		var body_size: int = get_theme_font_size("font_size")
		if body_font == null or body_size <= 0:
			return -1.0
		var mono_font: Font = EvaEditorTheme.mono_font()
		var mono_size: int = EvaEditorTheme.FONT_DATA
		var vbar: VScrollBar = get_v_scroll_bar()
		var vbar_w: float = vbar.size.x if vbar != null and vbar.visible else 0.0
		var right_edge: float = size.x - vbar_w - 8.0
		var half_sep: float = floorf(float(maxi(get_theme_constant("h_separation"), 0)) * 0.5)
		var icon_margin: int = maxi(get_theme_constant("icon_margin"), 0)
		var rect: Rect2 = get_item_rect(index, true)
		var text_left: float = rect.position.x + half_sep
		if get_item_icon(index) != null:
			text_left += float(fixed_icon_size.x) + float(icon_margin)
		var text_sz: Vector2 = body_font.get_string_size(
			get_item_text(index),
			HORIZONTAL_ALIGNMENT_LEFT,
			-1.0,
			body_size,
		)
		var cnt_sz: Vector2 = mono_font.get_string_size(
			cnt,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1.0,
			mono_size,
		)
		return (right_edge - cnt_sz.x) - (text_left + text_sz.x)


	static func _elide_to_width(font: Font, font_size: int, full: String, max_w: float) -> String:
		if font.get_string_size(full, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x <= max_w:
			return full
		var lo: int = 0
		var hi: int = full.length() - 1
		var best: String = "…"
		while lo <= hi:
			var mid: int = (lo + hi) / 2
			var cand: String = full.left(mid).strip_edges(false, true) + "…"
			if font.get_string_size(cand, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x <= max_w:
				best = cand
				lo = mid + 1
			else:
				hi = mid - 1
		return best


	func get_counter_text(index: int) -> String:
		if index < 0 or index >= _counters.size():
			return ""
		return _counters[index]


	func get_prefix_text(index: int) -> String:
		if index < 0 or index >= _prefixes.size():
			return ""
		return _prefixes[index]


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
		var half_sep: float = floorf(float(maxi(get_theme_constant("h_separation"), 0)) * 0.5)
		for i: int in range(mini(item_count, _counters.size())):
			var rect: Rect2 = get_item_rect(i, true)
			var y_top: float = rect.position.y - scroll_y
			if y_top + rect.size.y < 0.0 or y_top > size.y:
				continue
			var row_col: Color = get_counter_color(i)
			var pre: String = _prefixes[i] if i < _prefixes.size() else ""
			if not pre.is_empty():
				var pre_sz: Vector2 = font.get_string_size(
					pre,
					HORIZONTAL_ALIGNMENT_LEFT,
					-1.0,
					font_size,
				)
				var pre_base: float = (
					y_top + (rect.size.y - pre_sz.y) * 0.5 + font.get_ascent(font_size)
				)
				draw_string(
					font,
					Vector2(rect.position.x + half_sep, roundf(pre_base)),
					pre,
					HORIZONTAL_ALIGNMENT_LEFT,
					-1.0,
					font_size,
					row_col,
				)
			var cnt: String = _counters[i]
			if cnt.is_empty():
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
				right_edge - text_sz.x - 4.0,
				y_top + 1.0,
				text_sz.x + 8.0,
				maxf(rect.size.y - 2.0, 0.0),
			)
			draw_rect(pad_rect, bg_col, true)
			var baseline_y: float = y_top + (rect.size.y - text_sz.y) * 0.5 + font.get_ascent(
				font_size
			)
			draw_string(
				font,
				Vector2(right_edge - text_sz.x, roundf(baseline_y)),
				cnt,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1.0,
				font_size,
				row_col,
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

	tb.custom_minimum_size = Vector2(0.0, float(EvaEditorTheme.TABSTRIP_H))
	_build_issues_dot(tb)
	var _cr: int = resized.connect(_position_issues_dot)
	var _ctb: int = tb.resized.connect(_position_issues_dot)
	refresh_texts()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh_texts()


## Esc in a create-mode form cancels it (§15.9).
func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.is_action_pressed("ui_cancel"):
		return
	var tab: int = current_tab
	if tab < 0 or tab >= FORM_TAB_COUNT or not _create_mode[tab]:
		return
	var owner_ctrl: Control = get_viewport().gui_get_focus_owner()
	if owner_ctrl == null or not _forms[tab].is_ancestor_of(owner_ctrl):
		return
	cancel_create(tab)
	get_viewport().set_input_as_handled()


func bind_project(project: StoryProject, active_ep_id: String) -> void:
	_project = project
	_active_episode_id = active_ep_id
	_scenario_language = (
		project.editor_scenario_language
		if project != null
		else StoryProject.DEFAULT_SCENARIO_LANGUAGE
	)
	_has_validated = false
	_issues = []
	for tab: int in range(FORM_TAB_COUNT):
		_create_mode[tab] = false
		_selected_ids[tab] = ""
	refresh_all()


func set_scenario_language(lang: String) -> void:
	_scenario_language = (_project.resolve_active_language(lang) if _project != null else lang)
	_refresh_episodes()
	_refresh_actors()


func _active_language() -> String:
	if _project != null:
		return _project.resolve_active_language(_scenario_language)
	return _scenario_language


func set_active_episode(episode_id: String) -> void:
	_active_episode_id = episode_id
	_refresh_episodes()


func set_issues(issues: Array[Dictionary]) -> void:
	_issues = issues
	_has_validated = true
	_refresh_issues()


func has_validated() -> bool:
	return _has_validated


func get_issues() -> Array[Dictionary]:
	return _issues


func get_episode_counter_clearance(index: int) -> float:
	if _ep_list == null:
		return -1.0
	return _ep_list.get_counter_clearance(index)


func show_issues_tab() -> void:
	current_tab = TAB_ISSUES


func get_issues_badge_count() -> int:
	return _issues_badge_count


func get_issues_dot() -> Control:
	return _issues_dot


func get_issues_dot_color() -> Color:
	return _issues_dot.dot_color if _issues_dot != null else Color.TRANSPARENT


func get_list(tab: int) -> ItemList:
	return _lists[tab] if tab >= 0 and tab < _lists.size() else null


func get_form(tab: int) -> PanelContainer:
	return _forms[tab] if tab >= 0 and tab < _forms.size() else null


func get_header_count_label(tab: int) -> Label:
	if tab == TAB_ISSUES:
		return _issues_count_lbl
	return _count_labels[tab] if tab >= 0 and tab < _count_labels.size() else null


func get_issue_rows() -> Array[Control]:
	var out: Array[Control] = []
	if _issues_rows == null:
		return out
	for child: Node in _issues_rows.get_children():
		if child is Control and not child.is_queued_for_deletion():
			out.append(child as Control)
	return out


func is_create_mode(tab: int) -> bool:
	return tab >= 0 and tab < FORM_TAB_COUNT and _create_mode[tab]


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


func get_episode_index_text(index: int) -> String:
	if _ep_list == null:
		return ""
	return _ep_list.get_prefix_text(index)


## Opens the create-mode form of a tab (the `+` button): empty or suggested fields,
## title "New …", Create / Cancel, focus in the first field (§15.9).
func begin_create(tab: int) -> void:
	if _project == null or tab < 0 or tab >= FORM_TAB_COUNT:
		return
	_create_mode[tab] = true
	_lists[tab].deselect_all()
	match tab:
		TAB_EPISODES:
			_ep_id_edit.text = ""
			_ep_title_edit.text = ""
			_ep_error_row.visible = false
			_sync_episode_title_tag()
		TAB_ACTORS:
			_prefill_new_actor()
			_sync_actor_name_tag()
		TAB_VARIABLES:
			_prefill_new_var()
		TAB_COMMANDS:
			_prefill_new_cmd()
	_update_form(tab)
	if _first_fields[tab].is_inside_tree():
		_first_fields[tab].grab_focus()


func cancel_create(tab: int) -> void:
	if tab < 0 or tab >= FORM_TAB_COUNT or not _create_mode[tab]:
		return
	_create_mode[tab] = false
	match tab:
		TAB_EPISODES:
			_refresh_episodes()
		TAB_ACTORS:
			_refresh_actors()
		TAB_VARIABLES:
			_refresh_variables()
		TAB_COMMANDS:
			_refresh_commands()


func _build_issues_dot(tb: TabBar) -> void:
	_issues_dot = _IssuesDot.new()
	_issues_dot.name = "IssuesDot"
	_issues_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_issues_dot.size = Vector2(float(ISSUES_DOT_PX), float(ISSUES_DOT_PX))
	_issues_dot.visible = false
	tb.add_child(_issues_dot)


## In a 40 × 40 tab the 18 px icon box is x 11–29, y 11–29; the dot sits at x 30–36, y 8–14.
func _position_issues_dot() -> void:
	if _issues_dot == null:
		return
	var tb: TabBar = get_tab_bar()
	if tb == null or TAB_ISSUES >= tb.tab_count:
		return
	var rect: Rect2 = tb.get_tab_rect(TAB_ISSUES)
	if rect.size.x <= 0.0:
		return
	_issues_dot.size = Vector2(float(ISSUES_DOT_PX), float(ISSUES_DOT_PX))
	_issues_dot.position = rect.position + ISSUES_DOT_OFFSET


func _make_page(tab: int) -> VBoxContainer:
	var box: VBoxContainer = VBoxContainer.new()
	box.name = PAGE_NAMES[tab]
	box.add_theme_constant_override("separation", 0)
	add_child(box)
	return box


## Header 36: caps Mono 11 title, Mono 11 muted count (gap 8), `+` InlineToolButton at the right.
func _make_header(tab: int) -> MarginContainer:
	var margin: MarginContainer = MarginContainer.new()
	margin.name = "Header"
	margin.custom_minimum_size = Vector2(0.0, float(HEADER_H))
	margin.add_theme_constant_override("margin_left", HEADER_PAD_LEFT)
	margin.add_theme_constant_override("margin_right", HEADER_PAD_RIGHT)
	margin.add_theme_constant_override("margin_top", 0)
	margin.add_theme_constant_override("margin_bottom", 0)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", EvaEditorTheme.SP_8)
	margin.add_child(row)
	var title: Label = Label.new()
	title.name = "HeaderTitle"
	title.text = str(TAB_SPECS[tab][1])
	title.uppercase = true
	title.theme_type_variation = EvaEditorTheme.VAR_SECTION_HEADER
	title.add_theme_color_override("font_color", EvaEditorTheme.TEXT_PRIMARY)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(title)
	var count: Label = Label.new()
	count.name = "HeaderCount"
	count.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	count.add_theme_font_override("font", EvaEditorTheme.mono_font())
	count.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_CAPS)
	count.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(count)
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)
	if tab < FORM_TAB_COUNT:
		var add_btn: Button = _make_icon_button(
			"plus",
			NEW_TIPS[tab],
			func() -> void:
				begin_create(tab),
		)
		add_btn.name = "AddButton"
		add_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(add_btn)
		_count_labels.append(count)
	else:
		_issues_count_lbl = count
	return margin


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


## List rows: pitch 28, inset 4, content 8 from the row edge, no guide lines (§15.9).
func _make_data_list(tab: int, node_name: String) -> _BrowserItemList:
	var list: _BrowserItemList = _BrowserItemList.new()
	list.name = node_name
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	list.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	list.add_theme_stylebox_override("panel", EvaEditorTheme.make_empty_box(LIST_INSET, 0))
	list.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	list.add_theme_constant_override("h_separation", LIST_H_SEPARATION)
	list.add_theme_constant_override("icon_margin", INDEX_GAP_PX)
	list.fixed_icon_size = Vector2i(INDEX_SLOT_PX, INDEX_SLOT_PX)
	var _ce: int = list.empty_clicked.connect(
		func(_at: Vector2, _button: int) -> void:
			_on_list_empty_clicked(tab),
	)
	_lists.append(list)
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


func _make_gap(px: int) -> Control:
	var gap: Control = Control.new()
	gap.custom_minimum_size = Vector2(0.0, float(px))
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return gap


## Form band: full width, BG_BASE, 1 px BG_DEEP seam on top, padding 12, hidden until a row
## is selected or `+` opens create mode. Returns the field column.
func _make_form(tab: int, page: VBoxContainer, node_name: String) -> VBoxContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.name = node_name
	panel.theme_type_variation = EvaEditorTheme.VAR_INSET_PANEL
	panel.visible = false
	page.add_child(panel)
	var column: VBoxContainer = VBoxContainer.new()
	column.name = "FormColumn"
	column.add_theme_constant_override("separation", 0)
	panel.add_child(column)
	var title: Label = Label.new()
	title.name = "FormTitle"
	title.text = NEW_TIPS[tab]
	title.add_theme_font_override("font", EvaEditorTheme.bold_font())
	title.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_LABEL)
	title.add_theme_color_override("font_color", EvaEditorTheme.TEXT_PRIMARY)
	title.visible = false
	column.add_child(title)
	var title_gap: Control = _make_gap(FORM_TITLE_GAP)
	title_gap.name = "FormTitleGap"
	title_gap.visible = false
	column.add_child(title_gap)
	_forms.append(panel)
	_form_titles.append(title)
	return column


## Adds a labelled field group: 12 muted label (plus optional translatable tag), 4 gap, field;
## 12 between groups.
func _add_field(
	column: VBoxContainer,
	label_text: String,
	field: Control,
	tag: EvaTranslatableTag = null,
) -> void:
	var has_group: bool = false
	for child: Node in column.get_children():
		if child is VBoxContainer:
			has_group = true
			break
	if has_group:
		column.add_child(_make_gap(FORM_GROUP_GAP))
	var group: VBoxContainer = VBoxContainer.new()
	group.name = "%sGroup" % field.name
	group.add_theme_constant_override("separation", FORM_LABEL_GAP)
	var lbl: Label = Label.new()
	lbl.name = "%sLabel" % field.name
	lbl.text = label_text
	lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_LABEL)
	lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	if tag != null:
		var head: HBoxContainer = HBoxContainer.new()
		head.name = "%sHeader" % field.name
		head.custom_minimum_size = Vector2(0.0, EvaTranslatableTag.TAG_HEIGHT)
		head.add_theme_constant_override("separation", EvaEditorTheme.SP_8)
		head.add_child(lbl)
		head.add_child(tag)
		group.add_child(head)
	else:
		group.add_child(lbl)
	group.add_child(field)
	column.add_child(group)
	if _first_fields.size() < _forms.size():
		_first_fields.append(field)


## Buttons row (gap 8): Primary Apply / Create (min 88), Ghost Cancel (create mode), spacer,
## icon-only DestructiveButton 32 × 32 with trash-2 16.
func _finish_form(tab: int, column: VBoxContainer, on_apply: Callable, on_delete: Callable) -> void:
	column.add_child(_make_gap(FORM_GROUP_GAP))
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "FormActions"
	row.add_theme_constant_override("separation", ACTIONS_GAP)
	var apply_btn: Button = Button.new()
	apply_btn.name = "ApplyButton"
	apply_btn.text = "Apply"
	apply_btn.theme_type_variation = EvaEditorTheme.VAR_PRIMARY_BUTTON
	apply_btn.focus_mode = Control.FOCUS_NONE
	apply_btn.custom_minimum_size = Vector2(float(APPLY_MIN_W), 0.0)
	var _ca: int = apply_btn.pressed.connect(on_apply)
	row.add_child(apply_btn)
	var cancel_btn: Button = Button.new()
	cancel_btn.name = "CancelButton"
	cancel_btn.text = "Cancel"
	cancel_btn.theme_type_variation = EvaEditorTheme.VAR_GHOST_BUTTON
	cancel_btn.focus_mode = Control.FOCUS_NONE
	cancel_btn.visible = false
	var _cc: int = cancel_btn.pressed.connect(
		func() -> void:
			cancel_create(tab),
	)
	row.add_child(cancel_btn)
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)
	var del_btn: Button = Button.new()
	del_btn.name = "DeleteButton"
	del_btn.icon = EvaEditorTheme.icon_sized("trash-2", EvaEditorTheme.ICON_SIZE_SMALL)
	del_btn.tooltip_text = DELETE_TIPS[tab]
	del_btn.theme_type_variation = EvaEditorTheme.VAR_DESTRUCTIVE_BUTTON
	del_btn.focus_mode = Control.FOCUS_NONE
	del_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	del_btn.custom_minimum_size = Vector2(float(DELETE_BTN_PX), float(DELETE_BTN_PX))
	del_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	del_btn.add_theme_constant_override("h_separation", 0)
	var _cd: int = del_btn.pressed.connect(on_delete)
	row.add_child(del_btn)
	column.add_child(row)
	_square_icon_button(del_btn)
	_apply_btns.append(apply_btn)
	_cancel_btns.append(cancel_btn)
	_delete_btns.append(del_btn)


## Icon-only 32 × 32: zero the variation's content margins so the minimum size is the icon box.
func _square_icon_button(btn: Button) -> void:
	for sb_name: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var sb: StyleBox = btn.get_theme_stylebox(sb_name)
		if sb == null:
			continue
		var dup: StyleBox = sb.duplicate() as StyleBox
		dup.content_margin_left = 0.0
		dup.content_margin_right = 0.0
		dup.content_margin_top = 0.0
		dup.content_margin_bottom = 0.0
		btn.add_theme_stylebox_override(sb_name, dup)


func _build_episodes_tab() -> void:
	var page: VBoxContainer = _make_page(TAB_EPISODES)
	page.add_child(_make_header(TAB_EPISODES))
	_ep_list = _make_data_list(TAB_EPISODES, "EpisodesList")
	_ep_list.allow_reselect = true
	var _c1: int = _ep_list.item_selected.connect(_on_ep_list_selected)
	page.add_child(_ep_list)

	var form: VBoxContainer = _make_form(TAB_EPISODES, page, "EpisodeForm")
	_ep_id_edit = _make_id_edit("EpisodeIdEdit", "episode_01")
	_add_field(form, "ID", _ep_id_edit)
	_ep_title_edit = LineEdit.new()
	_ep_title_edit.name = "EpisodeTitleEdit"
	_ep_title_edit.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var _cet: int = _ep_title_edit.text_changed.connect(
		func(_val: String) -> void:
			_sync_episode_title_tag(),
	)
	_ep_title_tag = EvaTranslatableTag.new()
	_ep_title_tag.name = "EpisodeTitleTag"
	_add_field(form, "Title", _ep_title_edit, _ep_title_tag)
	_ep_error_row = _make_error_row("EpisodeErrorRow", "EpisodeErrorLabel")
	_ep_error_lbl = _ep_error_row.get_node("EpisodeErrorLabel") as Label
	form.add_child(_ep_error_row)
	_finish_form(TAB_EPISODES, form, _on_episode_form_apply, _on_delete_episode)


func _build_actors_tab() -> void:
	var page: VBoxContainer = _make_page(TAB_ACTORS)
	page.add_child(_make_header(TAB_ACTORS))
	_actor_list = _make_data_list(TAB_ACTORS, "ActorsList")
	var _c1: int = _actor_list.item_selected.connect(_on_actor_selected)
	page.add_child(_actor_list)

	var form: VBoxContainer = _make_form(TAB_ACTORS, page, "ActorForm")
	_actor_id_edit = _make_id_edit("ActorIdEdit", "guest_01")
	_add_field(form, "ID", _actor_id_edit)
	_actor_name_edit = LineEdit.new()
	_actor_name_edit.name = "ActorNameEdit"
	_actor_name_edit.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var _can: int = _actor_name_edit.text_changed.connect(
		func(_val: String) -> void:
			_sync_actor_name_tag(),
	)
	_actor_name_tag = EvaTranslatableTag.new()
	_actor_name_tag.name = "ActorNameTag"
	_add_field(form, "Display name", _actor_name_edit, _actor_name_tag)
	_actor_emos_edit = LineEdit.new()
	_actor_emos_edit.name = "ActorEmotionsEdit"
	_actor_emos_edit.placeholder_text = "neutral, happy"
	_add_field(form, "Emotions, comma-separated", _actor_emos_edit)
	_actor_color_edit = _make_id_edit("ActorColorEdit", "#7aa2c4")
	_add_field(form, "Color", _actor_color_edit)
	_finish_form(TAB_ACTORS, form, _on_save_actor, _on_delete_actor)


func _build_variables_tab() -> void:
	var page: VBoxContainer = _make_page(TAB_VARIABLES)
	page.add_child(_make_header(TAB_VARIABLES))
	_var_list = _make_data_list(TAB_VARIABLES, "VariablesList")
	var _c1: int = _var_list.item_selected.connect(_on_var_selected)
	page.add_child(_var_list)

	var form: VBoxContainer = _make_form(TAB_VARIABLES, page, "VariableForm")
	_var_id_edit = _make_id_edit("VarIdEdit", "has_key")
	_add_field(form, "ID", _var_id_edit)
	_var_type_opt = OptionButton.new()
	_var_type_opt.name = "VarTypeOption"
	_var_type_opt.focus_mode = Control.FOCUS_NONE
	_var_type_opt.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_var_type_opt.add_item(VarDef.TYPE_STRING)
	_var_type_opt.add_item(VarDef.TYPE_INT)
	_var_type_opt.add_item(VarDef.TYPE_BOOL)
	_add_field(form, "Type", _var_type_opt)
	_var_def_edit = LineEdit.new()
	_var_def_edit.name = "VarDefaultEdit"
	_add_field(form, "Default value", _var_def_edit)
	_finish_form(TAB_VARIABLES, form, _on_save_var, _on_delete_var)


func _build_commands_tab() -> void:
	var page: VBoxContainer = _make_page(TAB_COMMANDS)
	page.add_child(_make_header(TAB_COMMANDS))
	_cmd_list = _make_data_list(TAB_COMMANDS, "CommandsList")
	var _c1: int = _cmd_list.item_selected.connect(_on_cmd_selected)
	page.add_child(_cmd_list)

	var form: VBoxContainer = _make_form(TAB_COMMANDS, page, "CommandForm")
	_cmd_id_edit = _make_id_edit("CmdIdEdit", "select_lens")
	_add_field(form, "ID", _cmd_id_edit)
	_cmd_desc_edit = LineEdit.new()
	_cmd_desc_edit.name = "CmdDescEdit"
	_add_field(form, "Description", _cmd_desc_edit)
	_cmd_mocks_edit = TextEdit.new()
	_cmd_mocks_edit.name = "CmdMocksEdit"
	_cmd_mocks_edit.custom_minimum_size = Vector2(0.0, 95.0)
	_cmd_mocks_edit.placeholder_text = "[{\"label\": \"OK\", \"vars\": {}}]"
	_cmd_mocks_edit.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_add_field(form, "Mock outputs (JSON array)", _cmd_mocks_edit)
	_cmd_error_row = _make_error_row("CmdErrorRow", "CmdErrorLabel")
	_cmd_error_lbl = _cmd_error_row.get_node("CmdErrorLabel") as Label
	form.add_child(_cmd_error_row)
	_finish_form(
		TAB_COMMANDS,
		form,
		func() -> void:
			var _ok: bool = _apply_save_cmd(),
		_on_delete_cmd,
	)


func _build_issues_tab() -> void:
	var page: VBoxContainer = _make_page(TAB_ISSUES)
	page.add_child(_make_header(TAB_ISSUES))

	var summary_margin: MarginContainer = MarginContainer.new()
	summary_margin.name = "IssuesSummaryMargin"
	summary_margin.add_theme_constant_override("margin_left", HEADER_PAD_LEFT)
	summary_margin.add_theme_constant_override("margin_right", HEADER_PAD_LEFT)
	summary_margin.add_theme_constant_override("margin_bottom", EvaEditorTheme.SP_8)
	page.add_child(summary_margin)
	_issues_summary = Label.new()
	_issues_summary.name = "IssuesSummary"
	_issues_summary.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_issues_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_issues_summary.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_LABEL)
	_issues_summary.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	summary_margin.add_child(_issues_summary)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = "IssuesScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var inset: MarginContainer = MarginContainer.new()
	inset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inset.add_theme_constant_override("margin_left", LIST_INSET)
	inset.add_theme_constant_override("margin_right", LIST_INSET)
	scroll.add_child(inset)
	_issues_rows = VBoxContainer.new()
	_issues_rows.name = "IssuesList"
	_issues_rows.add_theme_constant_override("separation", 0)
	_issues_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inset.add_child(_issues_rows)


## Issue row: 16 px severity icon, text wrapped to at most 2 lines (28 / 48 px rows) with
## quoted ids in Mono 12, full message as the tooltip; click focuses the node (§15.9, P2-8).
func _make_issue_row(index: int, item: Dictionary) -> PanelContainer:
	var sev: String = EvaJsonUtil.get_str(item, "severity", EvaGraphValidator.SEVERITY_ERROR)
	var is_err: bool = sev == EvaGraphValidator.SEVERITY_ERROR
	var is_trans: bool = EvaGraphValidator.is_translation_issue(item)
	var code: String = EvaJsonUtil.get_str(item, "code", "")
	var lang_code: String = EvaJsonUtil.get_str(item, "language", "")
	var msg: String = EvaJsonUtil.get_str(item, "message", "")
	var row: PanelContainer = PanelContainer.new()
	row.name = "IssueRow%d" % index
	if code == "TRANSLATION_INCOMPLETE" and not lang_code.is_empty():
		row.tooltip_text = tr("Switch to %s to see the missing texts") % lang_code.to_upper()
	else:
		row.tooltip_text = msg
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.custom_minimum_size = Vector2(0.0, float(ISSUE_ROW_H))
	var normal: StyleBoxEmpty = EvaEditorTheme.make_empty_box(LIST_PAD_X, 0)
	var hover: StyleBoxFlat = EvaEditorTheme.make_flat_box(
		EvaEditorTheme.SURFACE_SELECTED,
		Color.TRANSPARENT,
		0,
		0,
		LIST_PAD_X,
		0,
	)
	row.add_theme_stylebox_override("panel", normal)
	var _ce: int = row.mouse_entered.connect(
		func() -> void:
			row.add_theme_stylebox_override("panel", hover),
	)
	var _cx: int = row.mouse_exited.connect(
		func() -> void:
			row.add_theme_stylebox_override("panel", normal),
	)
	var _cg: int = row.gui_input.connect(
		func(event: InputEvent) -> void:
			if event is InputEventMouseButton:
				var mb: InputEventMouseButton = event as InputEventMouseButton
				if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
					_on_issue_clicked(index),
	)
	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", ISSUE_ICON_GAP)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(hbox)
	var icon_name: String = (
		"circle-x" if is_err else ("languages" if is_trans else "triangle-alert")
	)
	var icon_rect: TextureRect = TextureRect.new()
	icon_rect.name = "SeverityIcon"
	icon_rect.texture = EvaEditorTheme.icon_sized(icon_name, EvaEditorTheme.ICON_SIZE_SMALL)
	icon_rect.set_meta("icon_name", icon_name)
	icon_rect.modulate = EvaEditorTheme.TEXT_ERROR if is_err else EvaEditorTheme.TEXT_WARN
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon_rect.custom_minimum_size = Vector2(
		float(EvaEditorTheme.ICON_SIZE_SMALL),
		float(_issue_font_h()),
	)
	icon_rect.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(icon_rect)
	var text: RichTextLabel = RichTextLabel.new()
	text.name = "IssueText"
	text.bbcode_enabled = true
	text.scroll_active = false
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.clip_contents = true
	text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	text.add_theme_font_size_override("normal_font_size", EvaEditorTheme.FONT_BODY)
	text.add_theme_constant_override("line_separation", maxi(0, ISSUE_LINE_PITCH - _issue_font_h()))
	# F-P2-03: warning and error rows both use TEXT_PRIMARY; severity color lives on the icon.
	text.add_theme_color_override("default_color", EvaEditorTheme.TEXT_PRIMARY)
	var text_id: int = text.get_instance_id()
	_issue_messages[text_id] = msg
	_issue_fit_widths[text_id] = -1.0
	text.text = issue_bbcode(msg)
	text.custom_minimum_size = Vector2(0.0, float(_issue_font_h()))
	var _cr: int = text.resized.connect(_fit_issue_text.bind(text), CONNECT_DEFERRED)
	hbox.add_child(text)
	call_deferred("_fit_issue_text", text)
	return row


## Message → BBCode: `[` escaped, '…'-quoted ids in Mono 12 without the quotes.
static func issue_bbcode(msg: String) -> String:
	var escaped: String = msg.replace("[", "[lb]")
	var re: RegEx = RegEx.create_from_string("'([^'\\n]+)'")
	var mono_path: String = EvaEditorTheme.FONT_MONO_PATH
	return re.sub(
		escaped,
		"[font=%s][font_size=%d]$1[/font_size][/font]" % [mono_path, EvaEditorTheme.FONT_DATA],
		true,
	)


static func _truncated_issue_message(full_msg: String, keep_len: int) -> String:
	if keep_len <= 0:
		return "…"
	var sub: String = full_msg.left(keep_len).strip_edges(false, true)
	if sub.is_empty():
		return "…"
	if sub.count("'") % 2 == 1:
		if sub.ends_with("'"):
			sub = sub.left(sub.length() - 1).strip_edges(false, true)
		else:
			sub += "'"
	if sub.is_empty():
		return "…"
	return sub + "…"


func _issue_font_h() -> int:
	return ceili(EvaEditorTheme.base_font().get_height(EvaEditorTheme.FONT_BODY))


## Text = min(lines, 2) lines at a 20 px pitch, row = 28 / 48; overflow truncates with '…' and
## the tooltip carries the full text (F-P2-02).
func _fit_issue_text(text: RichTextLabel) -> void:
	if text == null or not is_instance_valid(text) or text.size.x <= 0.0:
		return
	var text_id: int = text.get_instance_id()
	var last_w: float = _issue_fit_widths.get(text_id, -1.0)
	if is_equal_approx(last_w, text.size.x):
		return
	_issue_fit_widths[text_id] = text.size.x
	var full_msg: String = _issue_messages.get(text_id, "")
	if not full_msg.is_empty():
		text.text = issue_bbcode(full_msg)
		if text.get_line_count() > ISSUE_MAX_LINES:
			var lo: int = 0
			var hi: int = full_msg.length() - 1
			var best: String = "…"
			while lo <= hi:
				var mid: int = (lo + hi) / 2
				var cand: String = _truncated_issue_message(full_msg, mid)
				text.text = issue_bbcode(cand)
				if text.get_line_count() <= ISSUE_MAX_LINES:
					best = cand
					lo = mid + 1
				else:
					hi = mid - 1
			text.text = issue_bbcode(best)
	var lines: int = clampi(text.get_line_count(), 1, ISSUE_MAX_LINES)
	var target: float = float(_issue_font_h() + (lines - 1) * ISSUE_LINE_PITCH)
	if not is_equal_approx(text.custom_minimum_size.y, target):
		text.custom_minimum_size = Vector2(0.0, target)
	var row: Control = text.get_parent_control().get_parent_control()
	row.custom_minimum_size = Vector2(0.0, float(ISSUE_ROW_H + (lines - 1) * ISSUE_LINE_PITCH))


func _update_form(tab: int) -> void:
	var creating: bool = _create_mode[tab]
	var form: PanelContainer = _forms[tab]
	# R-P2-04: in Episodes the active row stays highlighted on load, while the edit form only
	# opens on an explicit click (tracked in _selected_ids[TAB_EPISODES]) or '+' create mode.
	var has_selection: bool = (
		not _selected_ids[TAB_EPISODES].is_empty()
		if tab == TAB_EPISODES
		else _lists[tab].is_anything_selected()
	)
	form.visible = creating or has_selection
	_form_titles[tab].visible = creating
	var title_gap: Control = _form_titles[tab].get_parent().get_node("FormTitleGap") as Control
	title_gap.visible = creating
	_apply_btns[tab].text = "Create" if creating else "Apply"
	_cancel_btns[tab].visible = creating
	_delete_btns[tab].visible = not creating
	if tab == TAB_EPISODES and not creating:
		_delete_btns[tab].disabled = _project == null or _project.episodes.size() <= 1


func _set_count(tab: int, n: int) -> void:
	_count_labels[tab].text = str(n)


func _on_list_empty_clicked(tab: int) -> void:
	if _create_mode[tab]:
		return
	if tab != TAB_EPISODES:
		_lists[tab].deselect_all()
	_selected_ids[tab] = ""
	_update_form(tab)


func _reselect(tab: int, ids: Array[String]) -> void:
	var sel_id: String = _selected_ids[tab]
	var found: int = ids.find(sel_id) if not sel_id.is_empty() else -1
	if found >= 0 and not _create_mode[tab]:
		_lists[tab].select(found)
	else:
		_selected_ids[tab] = ""
	_update_form(tab)


func _sync_episode_title_tag() -> void:
	if _ep_title_tag == null or _ep_title_edit == null or _project == null:
		return
	var src: String = _project.source_language
	if _create_mode[TAB_EPISODES]:
		_ep_title_edit.placeholder_text = ""
		_ep_title_tag.configure(
			src,
			_project.get_language_label(src),
			false,
			src,
			_project.get_language_label(src),
		)
		return
	var lang: String = _active_language()
	var ep: EpisodeDef = _project.get_episode(_active_episode_id)
	var src_text: String = ep.titles.get(src, "") if ep != null else ""
	var is_missing: bool = (
		lang != src and _ep_title_edit.text.is_empty() and not src_text.is_empty()
	)
	_ep_title_edit.placeholder_text = src_text if is_missing else ""
	_ep_title_tag.configure(
		lang,
		_project.get_language_label(lang),
		is_missing,
		src,
		_project.get_language_label(src),
	)


func _sync_actor_name_tag() -> void:
	if _actor_name_tag == null or _actor_name_edit == null or _project == null:
		return
	var lang: String = _active_language()
	var src: String = _project.source_language
	if _create_mode[TAB_ACTORS]:
		_actor_name_edit.placeholder_text = ""
		_actor_name_tag.configure(
			lang,
			_project.get_language_label(lang),
			false,
			src,
			_project.get_language_label(src),
		)
		return
	var actor: ActorDef = _project.get_actor(_selected_ids[TAB_ACTORS])
	var src_text: String = actor.display_names.get(src, "") if actor != null else ""
	var is_missing: bool = (
		lang != src and _actor_name_edit.text.is_empty() and not src_text.is_empty()
	)
	_actor_name_edit.placeholder_text = src_text if is_missing else ""
	_actor_name_tag.configure(
		lang,
		_project.get_language_label(lang),
		is_missing,
		src,
		_project.get_language_label(src),
	)


func _refresh_episodes() -> void:
	_ep_list.clear_rows()
	if _project == null:
		_set_count(TAB_EPISODES, 0)
		_update_form(TAB_EPISODES)
		return
	var lang: String = _active_language()
	_set_count(TAB_EPISODES, _project.episodes.size())
	for i: int in range(_project.episodes.size()):
		var ep: EpisodeDef = _project.episodes[i]
		var res: Dictionary = _project.resolve(ep.titles, lang)
		var disp_title: String = EvaJsonUtil.get_str(res, "text", "")
		var is_fallback: bool = EvaJsonUtil.get_bool(res, "fallback", false)
		var shown_title: String = disp_title if not disp_title.is_empty() else ep.id
		var count_str: String = str(ep.nodes.size())
		var idx: int = _ep_list.add_row(
			shown_title,
			count_str,
			"%s — %s (%s)" % [ep.id, shown_title, count_str],
			"%02d" % (i + 1),
		)
		if is_fallback:
			_ep_list.set_item_custom_fg_color(idx, EvaEditorTheme.TEXT_MUTED)
		if ep.id == _active_episode_id and not _create_mode[TAB_EPISODES]:
			_ep_list.select(idx)
			_ep_id_edit.text = ep.id
			_ep_title_edit.text = ep.titles.get(lang, "")
	if (
		not _selected_ids[TAB_EPISODES].is_empty()
		and _project.get_episode(_selected_ids[TAB_EPISODES]) == null
	):
		_selected_ids[TAB_EPISODES] = ""
	_sync_episode_title_tag()
	_update_form(TAB_EPISODES)


func _refresh_actors() -> void:
	_actor_list.clear_rows()
	var ids: Array[String] = []
	var lang: String = _active_language()
	if _project != null:
		for a: ActorDef in _project.actors:
			var res: Dictionary = _project.resolve(a.display_names, lang)
			var disp_name: String = EvaJsonUtil.get_str(res, "text", "")
			var is_fallback: bool = EvaJsonUtil.get_bool(res, "fallback", false)
			var idx: int = _actor_list.add_row(
				"%s (%s)" % [a.id, disp_name if not disp_name.is_empty() else a.id]
			)
			if is_fallback:
				_actor_list.set_item_custom_fg_color(idx, EvaEditorTheme.TEXT_MUTED)
			ids.append(a.id)
	_set_count(TAB_ACTORS, ids.size())
	_reselect(TAB_ACTORS, ids)
	if (
		not _create_mode[TAB_ACTORS]
		and not _selected_ids[TAB_ACTORS].is_empty() and _project != null
	):
		var sel_actor: ActorDef = _project.get_actor(_selected_ids[TAB_ACTORS])
		if sel_actor != null:
			_actor_name_edit.text = sel_actor.display_names.get(lang, "")
	_sync_actor_name_tag()


## P2-9: `= value` only when the default is not empty.
static func variable_row_text(v: VarDef) -> String:
	if v.default_value.is_empty():
		return "%s : %s" % [v.id, v.var_type]
	return "%s : %s = %s" % [v.id, v.var_type, v.default_value]


func _refresh_variables() -> void:
	_var_list.clear_rows()
	var ids: Array[String] = []
	if _project != null:
		for v: VarDef in _project.variables:
			var _idx: int = _var_list.add_row(variable_row_text(v))
			ids.append(v.id)
	_set_count(TAB_VARIABLES, ids.size())
	_reselect(TAB_VARIABLES, ids)


func _refresh_commands() -> void:
	_cmd_list.clear_rows()
	var ids: Array[String] = []
	if _project != null:
		for c: CommandDef in _project.commands:
			var full_tip: String = tr("%s (%d mock)") % [c.id, c.mock_outputs.size()]
			var _idx: int = _cmd_list.add_row(c.id, str(c.mock_outputs.size()), full_tip)
			ids.append(c.id)
	_set_count(TAB_COMMANDS, ids.size())
	_reselect(TAB_COMMANDS, ids)


func _refresh_issues() -> void:
	if _issues_rows == null:
		return
	_issue_messages.clear()
	_issue_fit_widths.clear()
	for child: Node in _issues_rows.get_children():
		_issues_rows.remove_child(child)
		child.queue_free()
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
			var err_part: String = tr_n("%d error", "%d errors", err_count) % err_count
			var warn_part: String = tr_n("%d warning", "%d warnings", warn_count) % warn_count
			tb.set_tab_tooltip(TAB_ISSUES, tr("Issues (Ctrl+5) · %s, %s") % [err_part, warn_part])
		else:
			tb.set_tab_tooltip(TAB_ISSUES, tr(TAB_TOOLTIPS[TAB_ISSUES]))

	if _issues_dot != null:
		_issues_dot.dot_color = EvaEditorTheme.TEXT_ERROR if err_count > 0 else EvaEditorTheme.TEXT_WARN
		_issues_dot.visible = _issues_badge_count > 0
		_issues_dot.queue_redraw()
		_position_issues_dot()

	var total: int = _issues.size()
	_issues_count_lbl.text = tr_n("%d issue", "%d issues", total) % total if _has_validated else ""
	_issues_summary.get_parent_control().visible = total == 0
	if not _has_validated:
		_issues_summary.text = tr("Run Validate (F7) to check the scenario.")
		_issues_summary.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
		return
	if total == 0:
		_issues_summary.text = tr("No issues found.")
		_issues_summary.add_theme_color_override("font_color", EvaEditorTheme.TEXT_OK)
		return
	for i: int in range(total):
		_issues_rows.add_child(_make_issue_row(i, _issues[i]))


func _on_ep_list_selected(index: int) -> void:
	if _project == null or index < 0 or index >= _project.episodes.size():
		return
	var ep: EpisodeDef = _project.episodes[index]
	var lang: String = _active_language()
	_create_mode[TAB_EPISODES] = false
	_active_episode_id = ep.id
	_selected_ids[TAB_EPISODES] = ep.id
	_ep_id_edit.text = ep.id
	_ep_title_edit.text = ep.titles.get(lang, "")
	_ep_error_row.visible = false
	_sync_episode_title_tag()
	_update_form(TAB_EPISODES)
	episode_selected.emit(ep.id)


func _on_episode_form_apply() -> void:
	if _create_mode[TAB_EPISODES]:
		var _id: String = _apply_add_episode()
	else:
		var _ok: bool = _apply_save_episode()


func _apply_add_episode() -> String:
	if _project == null:
		return ""
	_ep_error_row.visible = false
	var requested_id: String = _ep_id_edit.text.strip_edges()
	var base_id: String = requested_id
	if base_id.is_empty() or _project.has_episode(base_id) or not EpisodeDef.is_valid_id(base_id):
		base_id = _project.generate_episode_id("episode")

	var title: String = _ep_title_edit.text.strip_edges()
	var cur_ep: EpisodeDef = _project.get_episode(_active_episode_id)
	var cur_title: String = cur_ep.titles.get(_active_language(), "") if cur_ep != null else ""
	if title.is_empty() or (cur_ep != null and (title == cur_ep.title or title == cur_title)):
		title = tr("Episode %d") % (_project.episodes.size() + 1)

	# §15.18.9: a new episode's title goes to the source language only.
	var ep: EpisodeDef = EpisodeDef.create(base_id, title, _project.source_language)
	var n_start: NodeDef = NodeDef.create("start", NodeDef.TYPE_START, Vector2(60.0, 160.0))
	var n_end: NodeDef = NodeDef.create("end_01", NodeDef.TYPE_END, Vector2(400.0, 160.0))
	ep.nodes.append(n_start)
	ep.nodes.append(n_end)
	var _c: bool = ep.add_connection("start", 0, "end_01", 0)
	_project.episodes.append(ep)
	_active_episode_id = ep.id
	_create_mode[TAB_EPISODES] = false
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
	var lang: String = _active_language()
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
			if not _selected_ids[TAB_EPISODES].is_empty():
				_selected_ids[TAB_EPISODES] = new_id
			renamed = true

	if lang != _project.source_language or not new_title.is_empty():
		ep.set_title(lang, new_title)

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
	_selected_ids[TAB_EPISODES] = ""
	_refresh_episodes()
	episode_selected.emit(_active_episode_id)
	project_mutated.emit()
	status_message.emit(tr("Deleted %s — Ctrl+Z to undo") % deleted_id)


func _prefill_new_actor() -> void:
	var idx: int = _project.actors.size() + 1
	var candidate: String = "actor_%02d" % idx
	while _project.has_actor(candidate):
		idx += 1
		candidate = "actor_%02d" % idx
	_actor_id_edit.text = candidate
	_actor_name_edit.text = ""
	_actor_emos_edit.text = "neutral"
	_actor_color_edit.text = "#7aa2c4"


func _on_actor_selected(index: int) -> void:
	if _project == null or index < 0 or index >= _project.actors.size():
		return
	var a: ActorDef = _project.actors[index]
	var lang: String = _active_language()
	_create_mode[TAB_ACTORS] = false
	_selected_ids[TAB_ACTORS] = a.id
	_actor_id_edit.text = a.id
	_actor_name_edit.text = a.display_names.get(lang, "")
	_actor_emos_edit.text = ", ".join(PackedStringArray(a.emotions))
	_actor_color_edit.text = a.color
	_sync_actor_name_tag()
	_update_form(TAB_ACTORS)


func _on_save_actor() -> void:
	if _project == null:
		return
	var aid: String = _actor_id_edit.text.strip_edges()
	if aid.is_empty():
		return
	var lang: String = _active_language()
	var dname: String = _actor_name_edit.text.strip_edges()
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
		if lang == _project.source_language and dname.is_empty():
			dname = aid
		existing.set_display_name(lang, dname)
		existing.emotions = emos
		existing.color = col
	else:
		var src_name: String = dname if not dname.is_empty() else aid
		var created: ActorDef = ActorDef.create(aid, src_name, emos, col, _project.source_language)
		if lang != _project.source_language and not dname.is_empty():
			created.set_display_name(lang, dname)
		_project.actors.append(created)
	_create_mode[TAB_ACTORS] = false
	_selected_ids[TAB_ACTORS] = aid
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
	_selected_ids[TAB_ACTORS] = ""
	_refresh_actors()
	project_mutated.emit()
	status_message.emit(tr("Deleted %s — Ctrl+Z to undo") % aid)


func _prefill_new_var() -> void:
	var idx: int = _project.variables.size() + 1
	var candidate: String = "var_%02d" % idx
	while _project.has_variable(candidate):
		idx += 1
		candidate = "var_%02d" % idx
	_var_id_edit.text = candidate
	_var_type_opt.select(0)
	_var_def_edit.text = ""


func _on_var_selected(index: int) -> void:
	if _project == null or index < 0 or index >= _project.variables.size():
		return
	var v: VarDef = _project.variables[index]
	_create_mode[TAB_VARIABLES] = false
	_selected_ids[TAB_VARIABLES] = v.id
	_var_id_edit.text = v.id
	for i: int in range(_var_type_opt.item_count):
		if _var_type_opt.get_item_text(i) == v.var_type:
			_var_type_opt.select(i)
			break
	_var_def_edit.text = v.default_value
	_update_form(TAB_VARIABLES)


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
	_create_mode[TAB_VARIABLES] = false
	_selected_ids[TAB_VARIABLES] = vid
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
	_selected_ids[TAB_VARIABLES] = ""
	_refresh_variables()
	project_mutated.emit()
	status_message.emit(tr("Deleted %s — Ctrl+Z to undo") % vid)


func _prefill_new_cmd() -> void:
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


func _on_cmd_selected(index: int) -> void:
	if _project == null or index < 0 or index >= _project.commands.size():
		return
	var c: CommandDef = _project.commands[index]
	_create_mode[TAB_COMMANDS] = false
	_selected_ids[TAB_COMMANDS] = c.id
	_cmd_id_edit.text = c.id
	_cmd_desc_edit.text = c.description
	_cmd_mocks_edit.text = JSON.stringify(c.mock_outputs, "  ", true)
	_cmd_error_row.visible = false
	_cmd_error_lbl.text = ""
	_update_form(TAB_COMMANDS)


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
	_create_mode[TAB_COMMANDS] = false
	_selected_ids[TAB_COMMANDS] = cid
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
	_selected_ids[TAB_COMMANDS] = ""
	_refresh_commands()
	project_mutated.emit()
	status_message.emit(tr("Deleted %s — Ctrl+Z to undo") % cid)


func select_actor_by_id(actor_id: String) -> bool:
	if _project == null or actor_id.is_empty():
		return false
	for i: int in range(_project.actors.size()):
		if _project.actors[i].id == actor_id:
			current_tab = TAB_ACTORS
			_actor_list.select(i)
			_on_actor_selected(i)
			return true
	return false


func select_episode_by_id(episode_id: String) -> bool:
	if _project == null or episode_id.is_empty():
		return false
	for i: int in range(_project.episodes.size()):
		if _project.episodes[i].id == episode_id:
			current_tab = TAB_EPISODES
			_ep_list.select(i)
			_on_ep_list_selected(i)
			return true
	return false


func activate_issue(index: int) -> void:
	_on_issue_clicked(index)


func _on_issue_clicked(index: int) -> void:
	if index < 0 or index >= _issues.size():
		return
	var item: Dictionary = _issues[index]
	var code: String = EvaJsonUtil.get_str(item, "code", "")
	var lang_code: String = EvaJsonUtil.get_str(item, "language", "")
	if code == "TRANSLATION_INCOMPLETE" and not lang_code.is_empty():
		issue_language_selected.emit(lang_code)
		return
	var actor_id: String = EvaJsonUtil.get_str(item, "actor_id", "")
	var ep_id: String = EvaJsonUtil.get_str(item, "episode_id", "")
	var node_id: String = EvaJsonUtil.get_str(item, "node_id", "")
	if not actor_id.is_empty() and node_id.is_empty():
		var _sa: bool = select_actor_by_id(actor_id)
		return
	if not ep_id.is_empty() and node_id.is_empty():
		var _se: bool = select_episode_by_id(ep_id)
		return
	issue_selected.emit(ep_id, node_id)
