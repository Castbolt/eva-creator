class_name EditorMain
extends Control
## Root of the editor: top bar, three-column workspace, status bar and dialogs.

const APP_VERSION: String = "0.4.0"
const SAMPLE_PROJECT_PATH: String = "res://samples/demo_story.story.json"
const INSPECTOR_COALESCE_MSEC: int = 800
## Logical size used when there is no real window (headless tests).
const HEADLESS_LOGICAL_SIZE: Vector2i = Vector2i(1600, 900)
## At or below this width the default column widths are the compact ones.
const COMPACT_WIDTH: float = 1280.0
const LEFT_WIDTH_COMPACT: int = 232
const RIGHT_WIDTH_COMPACT: int = 320
const CANVAS_MIN_WIDTH: int = 360
const LEFT_MAX_SHARE: float = 0.4
const RIGHT_MAX_SHARE: float = 0.45
## FileDialog size before the window cap (spec §15.1 size table).
const FILE_DIALOG_SIZE: Vector2i = Vector2i(800, 560)
const FOLDER_CREATION_DIALOGS: Array[String] = [
	"SaveDialog",
	"ExportDirDialog",
	"ExportVoiceJobDialog",
]

const MENU_NEW: int = 0
const MENU_OPEN: int = 1
const MENU_SAVE: int = 3
const MENU_SAVE_AS: int = 4
const MENU_PROJECT_LANGUAGES: int = 5
const MENU_QUIT: int = 9
const MENU_IMPORT_CSV: int = 20
const MENU_IMPORT_VOICE_PACK: int = 21
const MENU_EXPORT_SCENARIO: int = 30
const MENU_EXPORT_VOICE_JOB: int = 31
const MENU_RECENT_CLEAR: int = 100
const LANG_MENU_MANAGE: int = 1000
const LANG_MENU_MAX_LABEL_LEN: int = 32
const LANG_MENU_MAX_VISIBLE_ITEMS: int = 12
const LANG_MENU_ITEM_H: int = 28
const LANG_MENU_PAD_Y: int = 8
const HELP_DEMO: int = 0
const HELP_SHORTCUTS: int = 1
const HELP_ABOUT: int = 2

## §15.12 focus_on_node zoom modes.
const FOCUS_KEEP_ZOOM: int = 0
const FOCUS_ZOOM_IN: int = 1
const FOLLOW_INSET_PX: float = 32.0
## §15.11: frames to wait for the canvas and cards to get laid-out sizes.
const FIRST_VIEW_MAX_FRAMES: int = 30

## Settings file; tests point this to a temporary file before the node enters the tree.
@export var settings_path: String = EvaEditorSettings.DEFAULT_PATH

var _settings: EvaEditorSettings = null
var _project: StoryProject = null
var _current_file_path: String = ""
var _dirty: bool = false
var _active_episode_id: String = ""
var _selected_node_id: String = ""
var _sim_active_episode_id: String = ""
var _sim_active_node_id: String = ""
var _graph_nodes: Dictionary[String, EvaGraphNode] = { }
var _node_id_to_graph_name: Dictionary[String, String] = { }
var _graph_name_to_node_id: Dictionary[String, String] = { }
var _next_graph_name_counter: int = 0

var _history: EvaProjectHistory = EvaProjectHistory.new()
var _is_restoring_history: bool = false
var _pending_mutation_label: String = ""
var _last_inspector_edit_node: String = ""
var _last_inspector_edit_msec: int = 0

var _mcp_server: EvaMcpHttpServer = null
var _mcp_router: EvaMcpRouter = null
var _mcp_port: int = EvaMcpHttpServer.DEFAULT_PORT
var _mcp_error: String = ""
var _mcp_state: int = EvaSettingsDialog.McpState.OFF

var _first_view_frames_left: int = 0
var _last_first_view: EvaFirstView = null
var _layout_tween: Tween = null
var _last_mouse_pos: Vector2 = Vector2.ZERO
var _has_mouse_pos: bool = false

var _top_bar: PanelContainer = null
var _main_menu: MenuButton = null
var _recent_menu: PopupMenu = null
var _import_menu: PopupMenu = null
var _export_menu: PopupMenu = null
var _btn_new: Button = null
var _btn_open: Button = null
var _btn_save: Button = null
var _btn_undo: Button = null
var _btn_redo: Button = null
var _btn_validate: Button = null
var _btn_run: Button = null
var _doc_name: Label = null
var _doc_dot: Panel = null
var _doc_file: Label = null
var _lang_opt: OptionButton = null
var _btn_settings: Button = null
var _help_menu: MenuButton = null
var _status_bar: EvaStatusBar = null
var _outer_split: HSplitContainer = null
var _inner_split: HSplitContainer = null
var _center_column: VBoxContainer = null
var _left_panel: LeftBrowserPanel = null
var _graph_edit: EvaGraphEdit = null
var _right_tabs: TabContainer = null
var _inspector_panel: NodeInspectorPanel = null
var _simulator_panel: SimulatorPanel = null

var _open_dialog: FileDialog = null
var _save_dialog: FileDialog = null
var _import_csv_dialog: FileDialog = null
var _export_dir_dialog: FileDialog = null
var _export_voice_job_dialog: FileDialog = null
var _import_voice_pack_dialog: FileDialog = null
var _settings_dialog: EvaSettingsDialog = null
var _about_dialog: EvaAboutDialog = null
var _shortcuts_dialog: EvaShortcutsDialog = null
var _project_languages_dialog: ProjectLanguagesDialog = null
var _voice_job_confirm: ConfirmationDialog = null
var _voice_job_confirm_body: Label = null
var _pending_voice_job_path: String = ""
var _pending_voice_job_options: Dictionary = { }
var _last_non_source_language: String = ""
var _missing_counts_cache: Dictionary[String, Vector2i] = { }
var _last_validated_issues: Array[Dictionary] = []
var _lang_menu_empty_icon: ImageTexture = null
var _ui_scale_pending: bool = false
var _file_dialog_filters: Dictionary[String, Array] = { }


func _ready() -> void:
	_init_settings()
	TranslationServer.set_locale(_settings.get_ui_language())
	if _is_headless():
		_emulate_headless_viewport()
	theme = EvaEditorTheme.build_theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_layout()
	_build_dialogs()
	_init_mcp_subsystem()
	_apply_canvas_settings()
	var _cr: int = resized.connect(_update_responsive_splits)
	_update_responsive_splits()
	if not _is_headless():
		_apply_window_settings()

	_open_startup_project()
	_left_panel.current_tab = clampi(_settings.get_left_tab(), 0, _left_panel.get_tab_count() - 1)
	_right_tabs.current_tab = clampi(_settings.get_right_tab(), 0, _right_tabs.get_tab_count() - 1)

	var cli_mcp_port: int = _parse_cli_mcp_port()
	if cli_mcp_port > 0:
		var _started: bool = start_mcp_server(cli_mcp_port)
	elif _settings.get_mcp_autostart():
		var _auto: bool = start_mcp_server(_settings.get_mcp_port())
	refresh_texts()


func _exit_tree() -> void:
	if _mcp_server != null:
		_mcp_server.stop()
	if _graph_edit != null:
		_graph_edit.cancel_camera()
	_kill_tween(_layout_tween)
	_layout_tween = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh_texts()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST and _settings != null and not _is_headless():
		_store_window_settings()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_last_mouse_pos = (event as InputEventMouseMotion).position
		_has_mouse_pos = true
		return
	# Ctrl+Y is an extra Redo binding; Ctrl+Z / Ctrl+Shift+Z come from the button shortcuts.
	if not (event is InputEventKey):
		return
	var key_ev: InputEventKey = event as InputEventKey
	if not key_ev.pressed or key_ev.echo:
		return
	var ctrl: bool = key_ev.ctrl_pressed or key_ev.meta_pressed
	if key_ev.keycode == KEY_L and not key_ev.shift_pressed and not _has_visible_modal_dialog():
		if ctrl and not key_ev.alt_pressed:
			open_language_menu()
			get_viewport().set_input_as_handled()
			return
		if key_ev.alt_pressed and not ctrl:
			toggle_source_language()
			get_viewport().set_input_as_handled()
			return
	if key_ev.keycode != KEY_Y:
		return
	if not ctrl or key_ev.shift_pressed or key_ev.alt_pressed:
		return
	if _text_input_focused():
		return
	var _ok_y: bool = redo_last_action()
	get_viewport().set_input_as_handled()


func _unhandled_key_input(event: InputEvent) -> void:
	var key_ev: InputEventKey = event as InputEventKey
	if key_ev == null or not key_ev.pressed or key_ev.echo:
		return
	var ctrl: bool = key_ev.ctrl_pressed or key_ev.meta_pressed
	var handled: bool = true
	if key_ev.keycode == KEY_F1 and not ctrl:
		open_shortcuts_dialog()
	elif ctrl and key_ev.keycode == KEY_COMMA:
		open_settings_dialog()
	elif ctrl and key_ev.shift_pressed and key_ev.keycode == KEY_S:
		_on_save_as_pressed()
	elif ctrl and not key_ev.shift_pressed and key_ev.keycode == KEY_E:
		_popup_file_dialog(_export_dir_dialog, EvaEditorSettings.DIR_EXPORT)
	elif ctrl and not key_ev.shift_pressed and key_ev.keycode == KEY_Q:
		_quit()
	elif ctrl and not key_ev.shift_pressed and key_ev.keycode >= KEY_1 and key_ev.keycode <= KEY_5:
		_left_panel.current_tab = int(key_ev.keycode - KEY_1)
	elif (
		ctrl
		and (
			key_ev.keycode == KEY_EQUAL or key_ev.keycode == KEY_PLUS
			or key_ev.keycode == KEY_KP_ADD
		)
	):
		_graph_edit.cancel_camera()
		_graph_edit.zoom = minf(_graph_edit.zoom * _graph_edit.zoom_step, _graph_edit.zoom_max)
	elif ctrl and (key_ev.keycode == KEY_MINUS or key_ev.keycode == KEY_KP_SUBTRACT):
		_graph_edit.cancel_camera()
		_graph_edit.zoom = maxf(_graph_edit.zoom / _graph_edit.zoom_step, _graph_edit.zoom_min)
	elif ctrl and (key_ev.keycode == KEY_0 or key_ev.keycode == KEY_KP_0):
		_graph_edit.cancel_camera()
		_graph_edit.zoom = 1.0
	elif (
		key_ev.shift_pressed and not ctrl and not key_ev.alt_pressed
		and (key_ev.physical_keycode == KEY_2 or key_ev.keycode == KEY_2)
		and not _text_input_focused() and not _selected_node_id.is_empty()
	):
		show_node_on_canvas(_selected_node_id)
	elif (
		key_ev.shift_pressed and not ctrl and not key_ev.alt_pressed
		and key_ev.keycode == KEY_A and not _text_input_focused() and _pointer_over_canvas()
	):
		_graph_edit.open_add_menu_at_mouse(_get_mouse_viewport_pos())
	elif (
		not ctrl and not key_ev.shift_pressed and not key_ev.alt_pressed
		and not _text_input_focused() and _is_canvas_focused()
		and key_ev.keycode >= KEY_1 and key_ev.keycode <= KEY_6
	):
		var type_idx: int = int(key_ev.keycode - KEY_1)
		_add_new_node(EvaGraphEdit.ADD_MENU_TYPES[type_idx], false)
	elif (
		not ctrl and not key_ev.shift_pressed and not key_ev.alt_pressed
		and not _text_input_focused() and _right_tabs.current_tab == 1
		and (key_ev.keycode == KEY_ENTER or key_ev.keycode == KEY_KP_ENTER)
	):
		_simulator_panel.advance_if_waiting()
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()


func get_project() -> StoryProject:
	return _project


func get_settings() -> EvaEditorSettings:
	return _settings


func get_selected_node_id() -> String:
	return _selected_node_id


func get_active_episode_id() -> String:
	return _active_episode_id


func get_current_file_path() -> String:
	return _current_file_path


func set_current_file_path(path: String) -> void:
	_current_file_path = path
	_refresh_doc_title()


## Called after the project was written to `path` (Save, Save as, MCP save_project).
func mark_saved(path: String) -> void:
	_current_file_path = path
	_dirty = false
	if not path.is_empty() and not path.begins_with("res://"):
		_settings.set_last_project(path)
		_settings.push_recent(path)
	_refresh_doc_title()


func is_dirty() -> bool:
	return _dirty


func get_graph_edit() -> EvaGraphEdit:
	return _graph_edit


func get_graph_node_count() -> int:
	return _graph_nodes.size()


func get_graph_node(node_id: String) -> EvaGraphNode:
	if _graph_nodes.has(node_id):
		return _graph_nodes[node_id]
	return null


func get_simulator_panel() -> SimulatorPanel:
	return _simulator_panel


func get_left_panel() -> LeftBrowserPanel:
	return _left_panel


func get_inspector_panel() -> NodeInspectorPanel:
	return _inspector_panel


func get_right_tabs() -> TabContainer:
	return _right_tabs


func get_history() -> EvaProjectHistory:
	return _history


func get_mcp_server() -> EvaMcpHttpServer:
	return _mcp_server


func get_mcp_router() -> EvaMcpRouter:
	return _mcp_router


func is_mcp_running() -> bool:
	return _mcp_server != null and _mcp_server.is_running()


func get_mcp_port() -> int:
	return _mcp_server.get_port() if is_mcp_running() else _mcp_port


func get_top_bar() -> Control:
	return _top_bar


func get_status_bar() -> EvaStatusBar:
	return _status_bar


func get_version_label() -> Label:
	return _status_bar.get_version_label()


func get_main_menu() -> MenuButton:
	return _main_menu


func get_settings_button() -> Button:
	return _btn_settings


func get_help_menu() -> MenuButton:
	return _help_menu


func get_scenario_language_option() -> OptionButton:
	return _lang_opt


func get_settings_dialog() -> EvaSettingsDialog:
	return _settings_dialog


func get_about_dialog() -> EvaAboutDialog:
	return _about_dialog


func get_shortcuts_dialog() -> EvaShortcutsDialog:
	return _shortcuts_dialog


func get_project_languages_dialog() -> ProjectLanguagesDialog:
	return _project_languages_dialog


func get_voice_job_confirm_dialog() -> ConfirmationDialog:
	return _voice_job_confirm


func open_project_languages_dialog() -> void:
	if _project != null and _project_languages_dialog != null:
		_project_languages_dialog.open_for_project(_project)


func open_language_menu() -> void:
	if _lang_opt == null:
		return
	_lang_opt.show_popup()
	var popup: PopupMenu = _lang_opt.get_popup()
	if popup != null and _lang_opt.selected >= 0 and _lang_opt.selected < popup.item_count:
		popup.set_focused_item(_lang_opt.selected)


func toggle_source_language() -> void:
	if _project == null:
		return
	if _project.languages.size() <= 1:
		_set_status(tr("The project has one language. Add languages in Project languages…"))
		return
	var active: String = get_scenario_language()
	var src: String = _project.source_language
	if active != src:
		_last_non_source_language = active
		set_scenario_language(src)
		return
	var target: String = ""
	if (
		not _last_non_source_language.is_empty() and _last_non_source_language != src
		and _project.has_language(_last_non_source_language)
	):
		target = _last_non_source_language
	else:
		for entry: EvaLanguage in _project.languages:
			if entry.code != src:
				target = entry.code
				break
	if not target.is_empty():
		set_scenario_language(target)


func _has_visible_modal_dialog() -> bool:
	for dlg: Window in [
		_open_dialog,
		_save_dialog,
		_import_csv_dialog,
		_export_dir_dialog,
		_export_voice_job_dialog,
		_import_voice_pack_dialog,
		_settings_dialog,
		_about_dialog,
		_shortcuts_dialog,
		_project_languages_dialog,
		_voice_job_confirm,
	]:
		if dlg != null and dlg.visible:
			return true
	return false


func get_file_dialogs() -> Dictionary[String, FileDialog]:
	return {
		"open": _open_dialog,
		"save": _save_dialog,
		"csv": _import_csv_dialog,
		"export": _export_dir_dialog,
		"voice_job": _export_voice_job_dialog,
		"voice_pack": _import_voice_pack_dialog,
	}


func get_status_text() -> String:
	return _status_bar.get_message() if _status_bar != null else ""


func set_status_message(msg: String) -> void:
	_set_status(msg)


## Lays the editor out for a logical viewport size (tests and screenshots).
func apply_layout_for_size(viewport_size: Vector2) -> void:
	if _is_headless():
		get_tree().root.content_scale_size = Vector2i(viewport_size)
	size = viewport_size
	_update_responsive_splits()


func open_settings_dialog(section: String = "") -> void:
	_settings_dialog.sync_from(_settings, roundi(_auto_ui_scale() * 100.0))
	_update_mcp_ui()
	_settings_dialog.open_at(section)


func open_about_dialog() -> void:
	_about_dialog.popup_centered()


func open_shortcuts_dialog() -> void:
	_shortcuts_dialog.popup_centered()


func get_ui_language() -> String:
	return _settings.get_ui_language()


func set_ui_language(code: String) -> void:
	_settings.set_ui_language(code)
	TranslationServer.set_locale(_settings.get_ui_language())
	refresh_texts()


func get_scenario_language() -> String:
	return _project.editor_scenario_language if _project != null else StoryProject.DEFAULT_SCENARIO_LANGUAGE


## Switches the active language of the open project: canvas previews, simulator, Voice Job
## locale. View state (§15.18.1): it does not mark the project unsaved and is not an Undo step;
## it is written on the next save. A code outside the project languages selects the source.
func set_scenario_language(code: String) -> void:
	if _project == null:
		return
	var lang: String = _project.resolve_active_language(code)
	if lang != _project.source_language:
		_last_non_source_language = lang
	if lang == _project.editor_scenario_language:
		_sync_language_picker()
		return
	_project.editor_scenario_language = lang
	_apply_scenario_language()
	_set_status(tr("Scenario language: %s") % lang.to_upper())


func get_voice_job_locale() -> String:
	return EvaLanguage.voice_locale(get_scenario_language())


## Re-applies every text that is built at runtime (static texts translate by themselves).
func refresh_texts() -> void:
	if _btn_settings == null:
		return
	_btn_settings.text = tr("Settings")
	_help_menu.text = tr("Help")
	_update_history_buttons()
	_sync_language_picker()
	_refresh_doc_title()
	_update_mcp_ui()
	_graph_edit.refresh_texts()
	_status_bar.refresh_texts()
	for dlg: FileDialog in [
		_open_dialog,
		_save_dialog,
		_import_csv_dialog,
		_export_dir_dialog,
		_export_voice_job_dialog,
		_import_voice_pack_dialog,
	]:
		if dlg != null:
			_apply_file_dialog_filters(dlg)
	if _project != null:
		_inspector_panel.refresh()
		_left_panel.refresh_all()
		# F-P2-01: rebuild validated Issues in the new UI locale immediately on language switch.
		if _left_panel.has_validated() and _left_panel.get_issues() == _last_validated_issues:
			_revalidate_silent()
		_refresh_graph_node_texts()


func _refresh_graph_node_texts() -> void:
	var ep: EpisodeDef = _get_active_episode()
	if ep == null:
		return
	for node_id: String in _graph_nodes.keys():
		var nd: NodeDef = ep.get_node_by_id(node_id)
		var gn: EvaGraphNode = _graph_nodes[node_id]
		if nd != null and is_instance_valid(gn):
			var _in_place: bool = gn.update_in_place(nd, _project)


func start_mcp_server(port: int = EvaMcpHttpServer.DEFAULT_PORT) -> bool:
	if _mcp_server == null:
		_init_mcp_subsystem()
	_mcp_port = port
	_mcp_error = ""
	_mcp_state = EvaSettingsDialog.McpState.STARTING
	_update_mcp_ui()
	var err: Error = _mcp_server.start(port)
	if err != OK:
		_mcp_state = EvaSettingsDialog.McpState.ERROR
		if err == ERR_ALREADY_IN_USE or err == ERR_CANT_CREATE:
			_mcp_error = tr("Error: port %d is busy") % port
		else:
			_mcp_error = tr("Could not start MCP on 127.0.0.1:%d (error %d)") % [port, err]
		_update_mcp_ui()
		_set_status(_mcp_error)
		return false
	_mcp_port = port
	_mcp_error = ""
	_mcp_state = EvaSettingsDialog.McpState.RUNNING
	_update_mcp_ui()
	_set_status(tr("Local MCP server running: http://127.0.0.1:%d/mcp") % port)
	return true


func stop_mcp_server() -> void:
	if _mcp_server != null:
		_mcp_server.stop()
	_mcp_error = ""
	_mcp_state = EvaSettingsDialog.McpState.OFF
	_update_mcp_ui()
	_set_status(tr("Local MCP server stopped."))


func can_undo() -> bool:
	return _history.can_undo()


func can_redo() -> bool:
	return _history.can_redo()


func push_history_checkpoint(label: String) -> void:
	if _is_restoring_history or _project == null:
		return
	_last_inspector_edit_node = ""
	_last_inspector_edit_msec = 0
	_history.push(_capture_snapshot(label))
	_set_dirty(true)
	_update_history_buttons()


func undo_last_action() -> bool:
	if not _history.can_undo():
		return false
	var undone_label: String = _history.get_undo_label()
	var snap: Dictionary = _history.undo()
	_restore_snapshot(snap)
	_set_dirty(true)
	_set_status(
		tr("Undone: %s") % undone_label if not undone_label.is_empty() else tr("Action undone.")
	)
	return true


func redo_last_action() -> bool:
	if not _history.can_redo():
		return false
	var redone_label: String = _history.get_redo_label()
	var snap: Dictionary = _history.redo()
	_restore_snapshot(snap)
	_set_dirty(true)
	_set_status(
		tr("Redone: %s") % redone_label if not redone_label.is_empty() else tr("Action redone.")
	)
	return true


func load_sample_project() -> bool:
	var proj: StoryProject = StoryProject.load_from_file(SAMPLE_PROJECT_PATH)
	if proj == null:
		_set_status_path(tr("Could not load the demo: %s"), SAMPLE_PROJECT_PATH)
		return false
	# G-02: built-in demo opens in the active UI language when available in project.languages;
	# normal user files opened via open_project_file() preserve their stored scenario_language.
	var ui_lang: String = get_ui_language()
	if proj.has_language(ui_lang):
		proj.editor_scenario_language = ui_lang
	load_project(proj, SAMPLE_PROJECT_PATH)
	_settings.set_last_project("")
	_set_status(tr("Opened demo: %s") % proj.project_name)
	return true


## Opens a *.story.json file from disk and remembers it as the last/recent project.
func open_project_file(path: String) -> bool:
	var proj: StoryProject = StoryProject.load_from_file(path)
	if proj == null:
		_set_status_path(tr("Could not read file: %s"), path)
		return false
	load_project(proj, path)
	_settings.set_last_project(path)
	_settings.push_recent(path)
	if proj.migrated_from_v1:
		_set_status(
			tr("Languages: %s. The file is saved in the new format on the next save.")
			% _migrated_languages_text(proj)
		)
	else:
		_set_status_path(tr("Opened: %s"), path)
	return true


## `RU (source), EN` for the migration status (§15.18.2).
func _migrated_languages_text(proj: StoryProject) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for code: String in proj.get_language_codes():
		var item: String = code.to_upper()
		if code == proj.source_language:
			item = "%s (%s)" % [item, tr("source")]
		var _a: bool = parts.append(item)
	return ", ".join(parts)


## Saves to `path` (adds ".story.json" when missing). Returns OK or the write error.
func save_project_to(path: String) -> Error:
	if _project == null:
		return ERR_UNCONFIGURED
	var target: String = path if path.ends_with(".story.json") else "%s.story.json" % path
	var err: Error = _project.save_to_file(target)
	if err == OK:
		mark_saved(target)
		if not _project.last_save_backup_path.is_empty():
			_set_status(
				tr(
					"Project upgraded to the multi-language format. The original file is kept as %s."
				)
				% _project.last_save_backup_path.get_file()
			)
		else:
			_set_status_path(tr("Saved: %s"), target)
	else:
		_set_status_path(tr("Save failed: %s"), target)
	return err


func load_project(project: StoryProject, file_path: String) -> void:
	_project = project
	_missing_counts_cache.clear()
	_last_validated_issues = []
	_last_non_source_language = ""
	_current_file_path = file_path
	_selected_node_id = ""
	_sim_active_episode_id = ""
	_sim_active_node_id = ""
	if _project != null and not _project.episodes.is_empty():
		_active_episode_id = _project.episodes[0].id
	else:
		_active_episode_id = ""

	_left_panel.bind_project(_project, _active_episode_id)
	_simulator_panel.set_active_episode(_active_episode_id)
	_simulator_panel.bind_project(_project)
	_apply_scenario_language()
	_inspector_panel.inspect_node(_project, _get_active_episode(), null)
	var _issues: Array[Dictionary] = run_validation(false)
	if not _is_restoring_history and _project != null:
		_last_inspector_edit_node = ""
		_last_inspector_edit_msec = 0
		_history.reset(_capture_snapshot(tr("Load project")))
		_update_history_buttons()
	_set_dirty(false)
	_schedule_first_view()


func switch_active_episode(episode_id: String) -> bool:
	if _project == null or not _project.has_episode(episode_id):
		return false
	if _active_episode_id == episode_id:
		return true
	_active_episode_id = episode_id
	_selected_node_id = ""
	_left_panel.set_active_episode(episode_id)
	_simulator_panel.set_active_episode(episode_id)
	_rebuild_graph()
	_inspector_panel.inspect_node(_project, _get_active_episode(), null)
	_schedule_first_view()
	return true


func run_validation(switch_tab: bool = true) -> Array[Dictionary]:
	var issues: Array[Dictionary] = EvaGraphValidator.validate_project(_project)
	_missing_counts_cache = EvaGraphValidator.count_missing_by_language(_project)
	_sync_language_picker()
	_last_validated_issues = issues
	_left_panel.set_issues(issues)
	var errs: int = EvaGraphValidator.count_by_severity(issues, EvaGraphValidator.SEVERITY_ERROR)
	var warns: int = EvaGraphValidator.count_by_severity(issues, EvaGraphValidator.SEVERITY_WARNING)
	_status_bar.set_counts(errs, warns)
	_set_status(format_validation_summary(errs, warns))
	if switch_tab:
		_left_panel.show_issues_tab()
	return issues


func _revalidate_silent() -> void:
	if _project == null:
		return
	var issues: Array[Dictionary] = EvaGraphValidator.validate_project(
		_project,
		get_scenario_language(),
	)
	_missing_counts_cache = EvaGraphValidator.count_missing_by_language(_project)
	_last_validated_issues = issues
	_left_panel.set_issues(issues)
	var errs: int = EvaGraphValidator.count_by_severity(issues, EvaGraphValidator.SEVERITY_ERROR)
	var warns: int = EvaGraphValidator.count_by_severity(issues, EvaGraphValidator.SEVERITY_WARNING)
	_status_bar.set_counts(errs, warns)


## Pluralized validation summary for the status bar (EN/RU, R-P2-02).
static func format_validation_summary(errs: int, warns: int) -> String:
	var err_part: String = TranslationServer.translate_plural("%d error", "%d errors", errs) % errs
	var warn_part: String = (
		TranslationServer.translate_plural("%d warning", "%d warnings", warns) % warns
	)
	return TranslationServer.translate("Validation: %s, %s") % [err_part, warn_part]


func export_scenario_to(target_dir: String) -> Dictionary:
	var issues: Array[Dictionary] = run_validation(false)
	var errs: int = EvaGraphValidator.count_by_severity(issues, EvaGraphValidator.SEVERITY_ERROR)
	var res: Dictionary = ScenarioExporter.export_to_dir(_project, target_dir)
	if EvaJsonUtil.get_bool(res, "ok", false):
		var files_arr: Array[String] = EvaJsonUtil.get_str_array(res, "files")
		if errs > 0:
			_left_panel.show_issues_tab()
			var with_errs: String = tr("Exported with %d validation errors (%d files): %s")
			_set_status(
				with_errs % [errs, files_arr.size(), _path_name(target_dir)],
				with_errs % [errs, files_arr.size(), EvaSettingsDialog.tidy_path(target_dir)],
			)
		else:
			var done: String = tr("Exported %d files: %s")
			_set_status(
				done % [files_arr.size(), _path_name(target_dir)],
				done % [files_arr.size(), EvaSettingsDialog.tidy_path(target_dir)],
			)
	else:
		_set_status(tr("Export failed: %s") % EvaJsonUtil.get_str(res, "error", tr("unknown")))
	return res


func request_export_voice_job(output_path: String, options: Dictionary = { }) -> bool:
	if _project == null:
		return false
	var opts: Dictionary = (
		options.duplicate()
		if not options.is_empty()
		else { "language": get_scenario_language(), "locale": get_voice_job_locale() }
	)
	var fb: Vector2i = EvaVoiceJobExporter.count_fallback_lines(_project, opts)
	if fb.x > 0 and _voice_job_confirm != null and _voice_job_confirm_body != null:
		var lang_code: String = EvaJsonUtil.get_str(opts, "language", get_scenario_language())
		_pending_voice_job_path = output_path
		_pending_voice_job_options = opts
		_voice_job_confirm_body.text = (
			tr("%d of %d lines have no %s text. They will be exported with the %s source text.")
			% [fb.x, fb.y, lang_code.to_upper(), _project.source_language.to_upper()]
		)
		_voice_job_confirm.popup_centered()
		return false
	var _res: Dictionary = export_voice_job_to(output_path, opts)
	return EvaJsonUtil.get_bool(_res, "ok", false)


func export_voice_job_to(output_path: String, options: Dictionary = { }) -> Dictionary:
	var fb: Vector2i = (
		EvaVoiceJobExporter.count_fallback_lines(_project, options)
		if _project != null
		else Vector2i.ZERO
	)
	var res: Dictionary = EvaVoiceJobExporter.export_to_file(_project, output_path, options)
	if EvaJsonUtil.get_bool(res, "ok", false):
		var assets: int = EvaJsonUtil.get_int(res, "asset_count", 0)
		var job_path: String = EvaJsonUtil.get_str(res, "path", output_path)
		if fb.x > 0 and _project != null:
			var src_up: String = _project.source_language.to_upper()
			var fb_tpl: String = tr("Voice Job exported (%d assets, %d with %s source text): %s")
			_set_status(
				fb_tpl % [assets, fb.x, src_up, _path_name(job_path)],
				fb_tpl % [assets, fb.x, src_up, EvaSettingsDialog.tidy_path(job_path)],
			)
		else:
			var job_tpl: String = tr("Voice Job exported (%d assets): %s")
			_set_status(
				job_tpl % [assets, _path_name(job_path)],
				job_tpl % [assets, EvaSettingsDialog.tidy_path(job_path)],
			)
	else:
		_set_status(
			tr("Voice Job export failed: %s") % EvaJsonUtil.get_str(res, "error", tr("unknown"))
		)
	return res


func import_voice_pack_from(zip_path: String, extract_dir: String = "") -> Dictionary:
	var target_dir: String = extract_dir
	if target_dir.is_empty():
		var stem: String = zip_path.get_file().get_basename()
		if stem.is_empty():
			stem = "voice_pack"
		if not _current_file_path.is_empty() and not _current_file_path.begins_with("res://"):
			target_dir = _current_file_path.get_base_dir().path_join("voice_packs").path_join(stem)
		else:
			target_dir = "user://voice_packs/%s" % stem

	var res: Dictionary = EvaVoicePackImporter.import_voice_pack(zip_path, _project, target_dir)
	if EvaJsonUtil.get_bool(res, "ok", false):
		_reset_live_simulation()
		_rebuild_graph()
		var ep: EpisodeDef = _get_active_episode()
		var nd: NodeDef = ep.get_node_by_id(_selected_node_id) if ep != null else null
		_inspector_panel.inspect_node(_project, ep, nd)
		push_history_checkpoint(tr("Import Voice Pack"))
		_set_status(
			tr("Voice Pack imported (%s): %d/%d clips bound")
			% [
				EvaJsonUtil.get_str(res, "locale", "default"),
				EvaJsonUtil.get_int(res, "bound_count", 0),
				EvaJsonUtil.get_int(res, "extracted_count", 0),
			]
		)
	else:
		_set_status(tr("Voice Pack failed: %s") % EvaJsonUtil.get_str(res, "error", tr("unknown")))
	return res


func focus_node(episode_id: String, node_id: String) -> void:
	if not episode_id.is_empty() and episode_id != _active_episode_id:
		var _sw: bool = switch_active_episode(episode_id)
	if node_id.is_empty() or not _graph_nodes.has(node_id):
		return
	var gnode: EvaGraphNode = _graph_nodes[node_id]
	if gnode == null:
		return
	_select_graph_node(node_id)
	var center_offset: Vector2 = _calc_focus_offset(gnode)
	_graph_edit.scroll_offset = center_offset


## Canvas rect below the floating toolbar band (spec §15.11 `S`), in GraphEdit local px.
func get_canvas_safe_rect() -> Rect2:
	if _graph_edit == null:
		return Rect2()
	var top: float = 0.0
	var menu_panel: Control = _graph_edit.get_menu_hbox().get_parent_control()
	if menu_panel != null and menu_panel.visible:
		top = menu_panel.position.y + menu_panel.size.y + float(EvaEditorTheme.SP_8)
	return Rect2(0.0, top, _graph_edit.size.x, maxf(_graph_edit.size.y - top, 0.0))


func get_last_first_view() -> EvaFirstView:
	return _last_first_view


## Frames the active episode once the canvas and the cards have their laid-out sizes.
func _schedule_first_view() -> void:
	var already: bool = _first_view_frames_left > 0
	_first_view_frames_left = FIRST_VIEW_MAX_FRAMES
	if not already and is_inside_tree():
		var _c: int = get_tree().process_frame.connect(_try_first_view, CONNECT_ONE_SHOT)


func _try_first_view() -> void:
	if _first_view_frames_left <= 0 or not is_inside_tree():
		_first_view_frames_left = 0
		return
	_first_view_frames_left -= 1
	var ready_nodes: bool = _graph_edit.size.x > 1.0 and _graph_edit.size.y > 1.0
	for key_str: String in _graph_nodes.keys():
		var gn: EvaGraphNode = _graph_nodes[key_str]
		if gn.size.x <= 0.0:
			ready_nodes = false
			break
	if not ready_nodes and _first_view_frames_left > 0:
		var _c: int = get_tree().process_frame.connect(_try_first_view, CONNECT_ONE_SHOT)
		return
	_first_view_frames_left = 0
	apply_first_view()


## §15.11 first view: START → first convergence after the first CHOICE, zoom >= 0.75,
## whole cards only, everything below the toolbar band.
func apply_first_view() -> void:
	var ep: EpisodeDef = _get_active_episode()
	if ep == null or _graph_nodes.is_empty():
		return
	var rects: Dictionary[String, Rect2] = { }
	for key_str: String in _graph_nodes.keys():
		var gn: EvaGraphNode = _graph_nodes[key_str]
		rects[key_str] = Rect2(gn.position_offset, gn.size)
	var view: EvaFirstView = EvaFirstView.compute(
		rects,
		EvaFirstView.start_node_id(ep),
		EvaFirstView.target_ids(ep),
		get_canvas_safe_rect(),
	)
	_graph_edit.cancel_camera()
	_graph_edit.zoom = view.zoom
	_graph_edit.scroll_offset = view.scroll_offset
	_last_first_view = view


func smooth_focus_node(node_id: String) -> void:
	focus_on_node(node_id, FOCUS_KEEP_ZOOM)


## §15.12 shared camera move: the node centre glides to the centre of `S` in 320 ms
## (QUAD / OUT); `FOCUS_ZOOM_IN` also zooms to max(current, 1.0) in parallel.
func focus_on_node(node_id: String, zoom_mode: int) -> void:
	if node_id.is_empty() or not _graph_nodes.has(node_id) or _graph_edit == null:
		return
	var gnode: EvaGraphNode = _graph_nodes[node_id]
	if gnode == null:
		return
	var target_zoom: float = _graph_edit.zoom
	if zoom_mode == FOCUS_ZOOM_IN:
		target_zoom = maxf(_graph_edit.zoom, 1.0)
	var centre: Vector2 = gnode.position_offset + gnode.size * 0.5
	_graph_edit.animate_camera(centre, target_zoom, get_canvas_safe_rect().get_center())


## UX-2 / Shift+2: select the node (if needed) and zoom to it.
func show_node_on_canvas(node_id: String) -> void:
	if node_id.is_empty() or not _graph_nodes.has(node_id):
		return
	if _selected_node_id != node_id:
		_select_graph_node(node_id)
	focus_on_node(node_id, FOCUS_ZOOM_IN)


## UX-3: keep the LIVE node inside S (inset 32) and clear of the minimap (+ 8), pan only.
func follow_live_node(node_id: String) -> void:
	if node_id.is_empty() or not _graph_nodes.has(node_id) or _graph_edit == null:
		return
	var gnode: EvaGraphNode = _graph_nodes[node_id]
	var z: float = _graph_edit.zoom
	var rect: Rect2 = Rect2(gnode.position_offset * z - _graph_edit.scroll_offset, gnode.size * z)
	var inner: Rect2 = get_canvas_safe_rect().grow(-FOLLOW_INSET_PX)
	var minimap: Rect2 = _graph_edit.get_minimap_rect()
	var under_minimap: bool = minimap.has_area() and rect.intersects(minimap.grow(8.0))
	if inner.encloses(rect) and not under_minimap:
		return
	focus_on_node(node_id, FOCUS_KEEP_ZOOM)


func _cancel_layout_tween(snap_to_model: bool) -> void:
	_kill_tween(_layout_tween)
	_layout_tween = null
	var ep: EpisodeDef = _get_active_episode()
	for key_str: String in _graph_nodes.keys():
		var gn: EvaGraphNode = _graph_nodes[key_str]
		if is_instance_valid(gn):
			gn.set_animating_position(false)
			if snap_to_model and ep != null:
				var nd: NodeDef = ep.get_node_by_id(key_str)
				if nd != null:
					gn.position_offset = nd.position


func animate_auto_layout() -> void:
	var ep: EpisodeDef = _get_active_episode()
	if ep == null or _graph_edit == null:
		return
	_cancel_layout_tween(false)
	for nd: NodeDef in ep.nodes:
		if _graph_nodes.has(nd.id):
			_graph_nodes[nd.id].cancel_position_animations()

	if not is_inside_tree():
		for nd: NodeDef in ep.nodes:
			if _graph_nodes.has(nd.id):
				_graph_nodes[nd.id].position_offset = nd.position
		return

	var animated_nodes: Array[EvaGraphNode] = []
	var target_positions: Array[Vector2] = []
	var tw: Tween = create_tween()
	_layout_tween = tw
	var _p: Tween = tw.set_parallel(true)

	for nd: NodeDef in ep.nodes:
		if not _graph_nodes.has(nd.id):
			continue
		var gnode: EvaGraphNode = _graph_nodes[nd.id]
		if gnode == null:
			continue
		gnode.set_animating_position(true)
		animated_nodes.append(gnode)
		target_positions.append(nd.position)
		var _tw: PropertyTweener = (
			tw
			.tween_property(gnode, "position_offset", nd.position, 0.38)
			.set_trans(Tween.TRANS_CUBIC)
			.set_ease(Tween.EASE_OUT)
		)

	var _fin: int = tw.finished.connect(
		func() -> void:
			if _layout_tween != tw:
				return
			_layout_tween = null
			for i: int in range(animated_nodes.size()):
				var gn: EvaGraphNode = animated_nodes[i]
				if is_instance_valid(gn):
					gn.position_offset = target_positions[i]
					gn.set_animating_position(false),
	)


func mcp_refresh_metadata(
	status_msg: String,
	history_label: String,
	should_push_history: bool = true,
) -> void:
	_reset_live_simulation()
	_left_panel.bind_project(_project, _active_episode_id)
	var ep: EpisodeDef = _get_active_episode()
	var nd: NodeDef = ep.get_node_by_id(_selected_node_id) if ep != null else null
	_inspector_panel.inspect_node(_project, ep, nd)
	if should_push_history:
		push_history_checkpoint(history_label)
	_set_status(status_msg)


func mcp_on_node_added(
	episode_id: String,
	node_id: String,
	connect_from_node: String,
	connect_from_port: int,
) -> void:
	_reset_live_simulation()
	var was_different_episode: bool = (episode_id != _active_episode_id)
	if was_different_episode:
		var _sw: bool = switch_active_episode(episode_id)
	else:
		_cancel_layout_tween(true)
		var ep: EpisodeDef = _get_active_episode()
		var nd: NodeDef = ep.get_node_by_id(node_id) if ep != null else null
		if ep != null and nd != null:
			var _gnode: EvaGraphNode = _add_graph_node_visual(nd, ep)
			if not connect_from_node.is_empty():
				_sync_port_connections_visual(ep, connect_from_node, connect_from_port)

	if _graph_nodes.has(node_id):
		var target_gn: EvaGraphNode = _graph_nodes[node_id]
		target_gn.play_entrance_animation()
		target_gn.trigger_mcp_pulse()
		_select_graph_node(node_id)
		smooth_focus_node(node_id)

	_left_panel.refresh_all()
	push_history_checkpoint("MCP: add_node %s" % node_id)
	_set_status(tr("MCP: added node %s") % node_id)


func mcp_on_node_updated(episode_id: String, node_id: String) -> void:
	_reset_live_simulation()
	if episode_id == _active_episode_id:
		_cancel_layout_tween(true)
		var ep: EpisodeDef = _get_active_episode()
		var nd: NodeDef = ep.get_node_by_id(node_id) if ep != null else null
		if ep != null and nd != null:
			if _graph_nodes.has(node_id):
				var gn: EvaGraphNode = _graph_nodes[node_id]
				gn.cancel_position_animations()
				gn.position_offset = nd.position
				var in_place: bool = gn.update_in_place(nd, _project)
				if not in_place:
					_rebuild_graph()
			else:
				_rebuild_graph()
			if _graph_nodes.has(node_id):
				_graph_nodes[node_id].trigger_mcp_pulse()
				_select_graph_node(node_id)
				smooth_focus_node(node_id)
	_left_panel.refresh_all()
	push_history_checkpoint("MCP: update_node %s" % node_id)
	_set_status(tr("MCP: updated node %s") % node_id)


func mcp_on_node_deleted(episode_id: String, node_id: String) -> void:
	_reset_live_simulation()
	if episode_id == _active_episode_id:
		if _selected_node_id == node_id:
			_selected_node_id = ""
		_rebuild_graph()
		_inspector_panel.inspect_node(_project, _get_active_episode(), null)
	_left_panel.refresh_all()
	push_history_checkpoint("MCP: delete_node %s" % node_id)
	_set_status(tr("MCP: deleted node %s") % node_id)


func mcp_on_connection_changed(
	episode_id: String,
	from_node: String,
	from_port: int,
	to_node: String,
	to_port: int,
	added: bool,
) -> void:
	_reset_live_simulation()
	if episode_id == _active_episode_id:
		var ep: EpisodeDef = _get_active_episode()
		if ep != null:
			if added:
				_sync_port_connections_visual(ep, from_node, from_port)
				if _graph_nodes.has(from_node):
					_graph_nodes[from_node].trigger_mcp_pulse()
				if _graph_nodes.has(to_node):
					_graph_nodes[to_node].trigger_mcp_pulse()
			else:
				if _node_id_to_graph_name.has(from_node) and _node_id_to_graph_name.has(to_node):
					_graph_edit.disconnect_node(
						StringName(_node_id_to_graph_name[from_node]),
						from_port,
						StringName(_node_id_to_graph_name[to_node]),
						to_port,
					)
					_refresh_port_states()
	_left_panel.refresh_all()
	var action_lbl: String = "connect" if added else "disconnect"
	push_history_checkpoint("MCP: %s %s -> %s" % [action_lbl, from_node, to_node])
	_set_status(
		(tr("MCP: connected %s -> %s") if added else tr("MCP: disconnected %s -> %s"))
		% [from_node, to_node]
	)


func mcp_on_auto_layout(episode_id: String, animate: bool) -> void:
	if episode_id == _active_episode_id:
		if animate:
			animate_auto_layout()
		else:
			_rebuild_graph()
	push_history_checkpoint("MCP: auto_layout %s" % episode_id)
	_set_status(tr("MCP: auto layout %s") % episode_id)


func _get_active_episode() -> EpisodeDef:
	if _project == null:
		return null
	return _project.get_episode(_active_episode_id)


func _reset_live_simulation() -> void:
	_sim_active_episode_id = ""
	_sim_active_node_id = ""
	for key_str: String in _graph_nodes.keys():
		_graph_nodes[key_str].set_sim_active(false)
	if _simulator_panel != null and _project != null:
		_simulator_panel.bind_project(_project)


func _next_safe_graph_name() -> String:
	var idx: int = _next_graph_name_counter
	_next_graph_name_counter += 1
	return "gn_%04d" % idx


func _add_graph_node_visual(nd: NodeDef, ep: EpisodeDef) -> EvaGraphNode:
	var gname: String = _next_safe_graph_name()
	var gnode: EvaGraphNode = EvaGraphNode.new()
	gnode.preview_language = get_scenario_language()
	gnode.setup_from_def(nd, _project, gname)
	var is_sim_here: bool = ep.id == _sim_active_episode_id and nd.id == _sim_active_node_id
	gnode.set_sim_active(is_sim_here)
	var nd_ref: NodeDef = nd
	var gnode_ref: EvaGraphNode = gnode
	var _cp: int = gnode.position_offset_changed.connect(
		func() -> void:
			if not gnode_ref.is_animating_position():
				nd_ref.position = gnode_ref.position_offset,
	)
	var _cg: int = gnode.gui_input.connect(_on_graph_node_gui_input.bind(gname))
	_graph_edit.add_child(gnode)
	_graph_nodes[nd.id] = gnode
	_node_id_to_graph_name[nd.id] = gname
	_graph_name_to_node_id[gname] = nd.id
	return gnode


## UX-1: double-click on a card header or body (not a port; text fields keep the event).
func _on_graph_node_gui_input(event: InputEvent, graph_name: String) -> void:
	if not (event is InputEventMouseButton):
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if not mb.double_click or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if not _graph_name_to_node_id.has(graph_name):
		return
	var gn: EvaGraphNode = _graph_edit.get_node_or_null(NodePath(graph_name)) as EvaGraphNode
	if gn == null:
		return
	var local: Vector2 = _graph_edit.get_global_transform().affine_inverse() * (
		gn.get_global_transform() * mb.position
	)
	if _graph_edit.find_port_at(local) != null:
		return
	show_node_on_canvas(_graph_name_to_node_id[graph_name])


func _sync_port_connections_visual(ep: EpisodeDef, from_node: String, from_port: int) -> void:
	if not _node_id_to_graph_name.has(from_node):
		return
	var from_gname: StringName = StringName(_node_id_to_graph_name[from_node])
	var existing: Array[Dictionary] = _graph_edit.get_connection_list()
	for entry: Dictionary in existing:
		if (
			EvaJsonUtil.get_str(entry, "from_node", "") == String(from_gname)
			and EvaJsonUtil.get_int(entry, "from_port", -1) == from_port
		):
			_graph_edit.disconnect_node(
				from_gname,
				from_port,
				StringName(EvaJsonUtil.get_str(entry, "to_node", "")),
				EvaJsonUtil.get_int(entry, "to_port", 0),
			)
	for conn: ConnectionDef in ep.connections:
		if conn.from_node == from_node and conn.from_port == from_port:
			if _node_id_to_graph_name.has(conn.to_node):
				var _err: Error = _graph_edit.connect_node(
					from_gname,
					conn.from_port,
					StringName(_node_id_to_graph_name[conn.to_node]),
					conn.to_port,
				)
	_refresh_port_states()


func _refresh_port_states() -> void:
	if _graph_edit == null:
		return
	var connected_from: Dictionary[String, bool] = { }
	var connected_to: Dictionary[String, bool] = { }
	for entry: Dictionary in _graph_edit.get_connection_list():
		var fn: String = EvaJsonUtil.get_str(entry, "from_node", "")
		var fp: int = EvaJsonUtil.get_int(entry, "from_port", -1)
		var tn: String = EvaJsonUtil.get_str(entry, "to_node", "")
		var tp: int = EvaJsonUtil.get_int(entry, "to_port", -1)
		if not fn.is_empty() and fp >= 0:
			connected_from["%s:%d" % [fn, fp]] = true
		if not tn.is_empty() and tp >= 0:
			connected_to["%s:%d" % [tn, tp]] = true
	for key_str: String in _graph_nodes.keys():
		var gn: EvaGraphNode = _graph_nodes[key_str]
		if gn == null or not is_instance_valid(gn):
			continue
		var gname: String = String(gn.name)
		for p: int in range(gn.get_input_port_count()):
			gn.set_port_connected(true, p, connected_to.has("%s:%d" % [gname, p]))
		for p: int in range(gn.get_output_port_count()):
			gn.set_port_connected(false, p, connected_from.has("%s:%d" % [gname, p]))


func _rebuild_graph() -> void:
	_kill_tween(_layout_tween)
	_layout_tween = null
	_graph_edit.clear_connections()
	for child: Node in _graph_edit.get_children():
		if child is EvaGraphNode:
			_graph_edit.remove_child(child)
			child.queue_free()
	_graph_nodes.clear()
	_node_id_to_graph_name.clear()
	_graph_name_to_node_id.clear()
	_next_graph_name_counter = 0

	var ep: EpisodeDef = _get_active_episode()
	if ep == null:
		return

	for nd: NodeDef in ep.nodes:
		var _gn: EvaGraphNode = _add_graph_node_visual(nd, ep)

	for conn: ConnectionDef in ep.connections:
		if (_node_id_to_graph_name.has(conn.from_node) and _node_id_to_graph_name.has(conn.to_node)):
			var _err: Error = _graph_edit.connect_node(
				StringName(_node_id_to_graph_name[conn.from_node]),
				conn.from_port,
				StringName(_node_id_to_graph_name[conn.to_node]),
				conn.to_port,
			)
	_refresh_port_states()


func _select_graph_node(node_id: String) -> void:
	_selected_node_id = node_id
	for key_str: String in _graph_nodes.keys():
		var gn: EvaGraphNode = _graph_nodes[key_str]
		gn.selected = (key_str == node_id)
	var ep: EpisodeDef = _get_active_episode()
	var nd: NodeDef = ep.get_node_by_id(node_id) if ep != null else null
	_inspector_panel.inspect_node(_project, ep, nd)


func _calc_focus_offset(gnode: EvaGraphNode) -> Vector2:
	var centre: Vector2 = gnode.position_offset + gnode.size * 0.5
	return centre * _graph_edit.zoom - get_canvas_safe_rect().get_center()


func _add_new_node(node_type: String, at_mouse: bool = false, at_center: bool = false) -> void:
	var ep: EpisodeDef = _get_active_episode()
	if ep == null:
		return
	var prefix: String = node_type.to_lower()
	var nid: String = ep.generate_node_id(prefix)
	var pos: Vector2 = (
		(_graph_edit.scroll_offset + Vector2(220.0, 180.0)) / maxf(_graph_edit.zoom, 0.25)
	)
	if at_mouse:
		pos = _graph_edit.get_add_mouse_graph_pos()
		if _graph_edit.snapping_enabled and _graph_edit.snapping_distance > 0:
			pos = pos.snapped(Vector2.ONE * float(_graph_edit.snapping_distance))
	var nd: NodeDef = NodeDef.create(nid, node_type, pos)
	match node_type:
		NodeDef.TYPE_SPEECH:
			if not _project.actors.is_empty():
				nd.actor_id = _project.actors[0].id
			nd.text_ru = "Новая реплика."
			nd.text_en = "New line."
		NodeDef.TYPE_CHOICE:
			nd.choices.append(
				{ "id": "opt_1", "text_ru": "Вариант 1", "text_en": "Option 1", "condition": "" }
			)
			nd.choices.append(
				{ "id": "opt_2", "text_ru": "Вариант 2", "text_en": "Option 2", "condition": "" }
			)
		NodeDef.TYPE_BRANCH:
			var first_var: String = (
				_project.variables[0].id if not _project.variables.is_empty() else "flag"
			)
			nd.branches.append({ "label": "Condition 1", "condition": "%s == true" % first_var })
		NodeDef.TYPE_SET_VAR:
			if not _project.variables.is_empty():
				nd.var_id = _project.variables[0].id
		NodeDef.TYPE_COMMAND:
			if not _project.commands.is_empty():
				nd.command_id = _project.commands[0].id
		_:
			pass

	ep.nodes.append(nd)
	_reset_live_simulation()
	_cancel_layout_tween(true)
	var gnode: EvaGraphNode = _add_graph_node_visual(nd, ep)
	if at_center:
		var view_center: Vector2 = (
			(_graph_edit.scroll_offset + _graph_edit.size * 0.5) / _graph_edit.zoom
		)
		var center_pos: Vector2 = view_center - gnode.get_combined_minimum_size() * 0.5
		if _graph_edit.snapping_enabled and _graph_edit.snapping_distance > 0:
			center_pos = center_pos.snapped(Vector2.ONE * float(_graph_edit.snapping_distance))
		nd.position = center_pos
		gnode.position_offset = center_pos
	gnode.play_entrance_animation()
	_select_graph_node(nd.id)
	_left_panel.refresh_all()
	push_history_checkpoint(tr("Added node %s") % nd.id)
	_set_status(tr("Added node: %s") % nd.id)


## §15.5 canvas empty state: Add Start node (at the canvas centre) or open the demo.
func _build_canvas_empty_state() -> EvaEmptyState:
	var state: EvaEmptyState = EvaEmptyState.create(
		"CanvasEmptyState",
		"network",
		"This episode is empty",
		"Add a Start node to begin the story, or open the demo project to look around.",
	)
	var add_btn: Button = state.add_primary("AddStartButton", "Add Start node")
	var _ca: int = add_btn.pressed.connect(add_start_node_at_center)
	var demo_btn: Button = state.add_ghost("OpenDemoButton", "Open demo project")
	var _cd: int = demo_btn.pressed.connect(
		func() -> void:
			var _ok: bool = load_sample_project(),
	)
	state.set_hint("Shift+A adds a node at the pointer")
	return state


## Adds a START node centred in the visible canvas and selects it.
func add_start_node_at_center() -> void:
	_add_new_node(NodeDef.TYPE_START, false, true)


func _on_add_node_requested(node_type: String, at_mouse: bool) -> void:
	_add_new_node(node_type, at_mouse)


func _set_status(msg: String, tip: String = "") -> void:
	if _status_bar != null:
		_status_bar.set_message(msg, tip)


## §15.14 #3: `template` with the file or folder name only; the full path (`~` for the home
## folder) goes in the tooltip.
func _set_status_path(template: String, path: String) -> void:
	_set_status(template % _path_name(path), template % EvaSettingsDialog.tidy_path(path))


static func _path_name(path: String) -> String:
	var name_only: String = path.trim_suffix("/").get_file()
	return name_only if not name_only.is_empty() else path


func _on_new_project() -> void:
	load_project(StoryProject.create_blank("New Story", _settings.get_ui_language()), "")
	_set_status(tr("New project created."))


func _on_undo_pressed() -> void:
	var _ok: bool = undo_last_action()


func _on_redo_pressed() -> void:
	var _ok: bool = redo_last_action()


func _on_save_pressed() -> void:
	if _project == null:
		return
	if _current_file_path.is_empty() or _current_file_path.begins_with("res://"):
		_on_save_as_pressed()
		return
	var _err: Error = save_project_to(_current_file_path)


func _on_save_as_pressed() -> void:
	if _project == null:
		return
	if not _current_file_path.is_empty() and not _current_file_path.begins_with("res://"):
		_save_dialog.current_file = _current_file_path.get_file()
	else:
		_save_dialog.current_file = "%s.story.json" % _project.project_name.to_snake_case()
	_popup_file_dialog(_save_dialog, EvaEditorSettings.DIR_SAVE)


func _on_open_file_selected(path: String) -> void:
	_remember_dir(EvaEditorSettings.DIR_OPEN, path, false)
	var _ok: bool = open_project_file(path)


func _on_save_file_selected(path: String) -> void:
	_remember_dir(EvaEditorSettings.DIR_SAVE, path, false)
	var _err: Error = save_project_to(path)


func _on_import_csv_selected(path: String) -> void:
	_remember_dir(EvaEditorSettings.DIR_CSV, path, false)
	var res: Dictionary = CsvEpisodeImporter.import_from_file_detailed(path)
	var proj: StoryProject = null
	if res.has("project") and res["project"] is StoryProject:
		proj = res["project"]
	if not EvaJsonUtil.get_bool(res, "ok", false) or proj == null:
		_set_status(tr("CSV import failed: %s") % CsvEpisodeImporter.localize_error(res, path))
		return
	load_project(proj, "")
	var enc: String = EvaJsonUtil.get_str(res, "encoding", "utf-8")
	var delim: String = CsvEpisodeImporter.delimiter_display_name(
		EvaJsonUtil.get_str(res, "delimiter", ",")
	)
	var rows_n: int = EvaJsonUtil.get_int(res, "row_count", 0)
	_set_status(
		tr("Imported CSV (%s, delimiter %s, %d rows): %s") % [enc, delim, rows_n, path.get_file()]
	)


func _on_export_dir_selected(dir_path: String) -> void:
	_remember_dir(EvaEditorSettings.DIR_EXPORT, dir_path, true)
	var target_dir: String = dir_path.path_join("scenario")
	var _res: Dictionary = export_scenario_to(target_dir)


func _on_export_voice_job_selected(path: String) -> void:
	_remember_dir(EvaEditorSettings.DIR_VOICE_JOB, path, false)
	var target: String = path if path.ends_with(".json") else "%s.json" % path
	var _exported: bool = request_export_voice_job(
		target,
		{ "language": get_scenario_language(), "locale": get_voice_job_locale() },
	)


func _on_import_voice_pack_selected(path: String) -> void:
	_remember_dir(EvaEditorSettings.DIR_VOICE_PACK, path, false)
	var _res: Dictionary = import_voice_pack_from(path)


func _on_open_simulator_pressed() -> void:
	_right_tabs.current_tab = 1
	var _ok: bool = _simulator_panel.start_simulation(_active_episode_id)


func _init_settings() -> void:
	var default_path: bool = settings_path == EvaEditorSettings.DEFAULT_PATH
	# Headless runs (tests, CI) with the default path neither read nor write the real settings.
	var isolated: bool = _is_headless() and default_path
	if default_path and not isolated:
		var copied: int = EvaUserDirMigration.migrate(
			EvaUserDirMigration.legacy_user_dir(),
			OS.get_user_data_dir(),
		)
		if copied < 0:
			push_warning("Could not copy the 0.3.x user data to %s" % OS.get_user_data_dir())
	_settings = EvaEditorSettings.new(settings_path, not isolated)
	if not isolated:
		var _ok: bool = _settings.load_file()


static func _is_headless() -> bool:
	return DisplayServer.get_name() == "headless"


## Without a real window the root viewport is tiny; lay the UI out at a desktop size instead.
func _emulate_headless_viewport() -> void:
	var root_win: Window = get_tree().root
	if root_win.content_scale_mode != Window.CONTENT_SCALE_MODE_DISABLED:
		return
	root_win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root_win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	root_win.content_scale_size = HEADLESS_LOGICAL_SIZE


func _auto_ui_scale() -> float:
	if _is_headless():
		return 1.0
	var win: Window = get_window()
	return maxf(1.0, DisplayServer.screen_get_scale(win.current_screen))


## The Settings value with Auto resolved to the display scale.
func _chosen_ui_scale() -> float:
	var chosen: float = _settings.get_ui_scale()
	return _auto_ui_scale() if chosen <= 0.0 else chosen


func _effective_ui_scale() -> float:
	return compute_effective_ui_scale(_chosen_ui_scale(), get_window().size)


## B-04 (§15.4): caps `chosen` so the logical window stays at least `MIN_LOGICAL_SIZE`;
## 5 % steps, never below 100 %. `window_px` is the physical client size.
static func compute_effective_ui_scale(chosen: float, window_px: Vector2i) -> float:
	var min_size: Vector2i = EvaEditorTheme.MIN_LOGICAL_SIZE
	var cap: float = minf(
		float(window_px.x) / float(min_size.x),
		float(window_px.y) / float(min_size.y),
	)
	return maxf(1.0, floorf(minf(chosen, cap) * 20.0) / 20.0)


func _apply_ui_scale() -> void:
	var ui_scale: float = 1.0 if _is_headless() else _effective_ui_scale()
	apply_toggle_icon_scale(ui_scale)
	if _is_headless():
		return
	get_window().content_scale_factor = ui_scale
	if _settings_dialog != null:
		_settings_dialog.set_scale_cap(roundi(ui_scale * 100.0), roundi(_chosen_ui_scale() * 100.0))


## Window resizes re-evaluate the UI-scale cap once per frame at most.
func _on_window_size_changed() -> void:
	if _ui_scale_pending:
		return
	_ui_scale_pending = true
	var _c: int = get_tree().process_frame.connect(
		func() -> void:
			_ui_scale_pending = false
			if not is_equal_approx(_effective_ui_scale(), get_window().content_scale_factor):
				_apply_ui_scale(),
		CONNECT_ONE_SHOT,
	)


## Redraws the procedural toggle / checkbox icons at `ui_scale` device px per logical px so they
## stay sharp at 1.25 / 1.5 / 2 (QA Pass 4 B-02); called on every UI scale change.
func apply_toggle_icon_scale(ui_scale: float) -> void:
	if theme != null:
		EvaEditorTheme.apply_toggle_icons(theme, ui_scale)


func _apply_window_settings() -> void:
	var win: Window = get_window()
	win.min_size = EvaEditorTheme.MIN_LOGICAL_SIZE
	if not win.size_changed.is_connected(_on_window_size_changed):
		var _cs: int = win.size_changed.connect(_on_window_size_changed)
	_apply_ui_scale()
	if _settings.get_window_maximized():
		win.mode = Window.MODE_MAXIMIZED
		return
	win.mode = Window.MODE_WINDOWED
	win.size = _settings.get_window_size()
	var pos: Vector2i = _settings.get_window_position()
	if pos.x >= 0 and pos.y >= 0:
		win.position = pos


func _store_window_settings() -> void:
	var win: Window = get_window()
	var maximized: bool = win.mode == Window.MODE_MAXIMIZED or win.mode == Window.MODE_FULLSCREEN
	_settings.set_window_maximized(maximized)
	if not maximized:
		_settings.set_window_rect(win.position, win.size)


func _open_startup_project() -> void:
	var mode: String = _settings.get_startup()
	if mode == EvaEditorSettings.STARTUP_LAST:
		var last: String = _settings.get_last_project()
		if not last.is_empty() and FileAccess.file_exists(last) and open_project_file(last):
			return
		mode = EvaEditorSettings.STARTUP_DEMO
	if mode == EvaEditorSettings.STARTUP_DEMO and FileAccess.file_exists(SAMPLE_PROJECT_PATH):
		if load_sample_project():
			return
	load_project(StoryProject.create_blank("New Story", _settings.get_ui_language()), "")


func _apply_canvas_settings() -> void:
	_graph_edit.snapping_distance = _settings.get_snap_step()
	_graph_edit.touchpad_speed = _settings.get_effective_touchpad_speed()
	_graph_edit.set_snapping(_settings.get_snap())
	_graph_edit.set_minimap_intent(_settings.get_minimap())


func _init_mcp_subsystem() -> void:
	if _mcp_router == null:
		_mcp_router = EvaMcpRouter.new(self)
	if _mcp_server == null:
		_mcp_server = EvaMcpHttpServer.new()
		_mcp_server.name = "LocalMcpServer"
		_mcp_server.set_router(_mcp_router)
		add_child(_mcp_server)
	if _settings != null:
		_mcp_port = _settings.get_mcp_port()
	_update_mcp_ui()


func _parse_cli_mcp_port() -> int:
	var all_args: Array[String] = []
	for a: String in OS.get_cmdline_user_args():
		all_args.append(a)
	for a: String in OS.get_cmdline_args():
		all_args.append(a)

	var i: int = 0
	while i < all_args.size():
		var arg: String = all_args[i]
		if arg == "--mcp-port" and i + 1 < all_args.size():
			var raw: String = all_args[i + 1].strip_edges()
			if raw.is_valid_int():
				var p: int = raw.to_int()
				if p >= 1 and p <= 65535:
					return p
			i += 2
			continue
		if arg.begins_with("--mcp-port="):
			var raw: String = arg.substr(11).strip_edges()
			if raw.is_valid_int():
				var p: int = raw.to_int()
				if p >= 1 and p <= 65535:
					return p
		i += 1
	return 0


func _build_layout() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.name = "Background"
	bg.color = EvaEditorTheme.BG_DEEP
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.name = "Root"
	root_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_vbox.add_theme_constant_override("separation", 0)
	add_child(root_vbox)

	_build_top_bar(root_vbox)

	_outer_split = HSplitContainer.new()
	_outer_split.name = "Workspace"
	_outer_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_outer_split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(_outer_split)

	_left_panel = LeftBrowserPanel.new()
	_left_panel.custom_minimum_size = Vector2(float(EvaEditorSettings.LEFT_WIDTH_MIN), 0.0)
	_left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var _cep: int = _left_panel.episode_selected.connect(_on_episode_selected)
	var _cren: int = _left_panel.episode_renamed.connect(_on_episode_renamed)
	var _cmut: int = _left_panel.project_mutated.connect(_on_project_mutated)
	var _ciss: int = _left_panel.issue_selected.connect(focus_node)
	var _cisl: int = _left_panel.issue_language_selected.connect(set_scenario_language)
	var _cmsg: int = _left_panel.status_message.connect(_set_status)
	var _ctab: int = _left_panel.tab_changed.connect(
		func(tab: int) -> void:
			_settings.set_left_tab(tab),
	)
	_outer_split.add_child(_left_panel)

	_inner_split = HSplitContainer.new()
	_inner_split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inner_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_outer_split.add_child(_inner_split)
	var _cd1: int = _outer_split.drag_ended.connect(_on_split_drag_ended)
	var _cd2: int = _inner_split.drag_ended.connect(_on_split_drag_ended)

	_center_column = VBoxContainer.new()
	_center_column.name = "CanvasColumn"
	_center_column.custom_minimum_size = Vector2(float(CANVAS_MIN_WIDTH), 0.0)
	_center_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_center_column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_inner_split.add_child(_center_column)

	_graph_edit = EvaGraphEdit.new()
	_graph_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_graph_edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# "right" means the input (right) end of a connection, not the right mouse button:
	# left-dragging a connected input port off into empty space disconnects it.
	_graph_edit.right_disconnects = true
	_graph_edit.snapping_enabled = true
	_graph_edit.snapping_distance = 20
	var _cg1: int = _graph_edit.connection_request.connect(_on_connection_request)
	var _cg2: int = _graph_edit.disconnection_request.connect(_on_disconnection_request)
	var _cg3: int = _graph_edit.delete_nodes_request.connect(_on_delete_nodes_request)
	var _cg4: int = _graph_edit.node_selected.connect(_on_graph_node_selected)
	var _cg5: int = _graph_edit.node_deselected.connect(_on_graph_node_deselected)
	var _cg6: int = _graph_edit.end_node_move.connect(_on_end_node_move)
	var _cg7: int = _graph_edit.add_node_requested.connect(_on_add_node_requested)
	var _cg8: int = _graph_edit.delete_node_requested.connect(_on_delete_selected_node)
	var _cg9: int = _graph_edit.disconnect_requested.connect(_on_disconnect_selected_pressed)
	var _cg10: int = _graph_edit.auto_layout_requested.connect(_on_auto_layout_pressed)
	var _cg11: int = _graph_edit.snap_toggled.connect(
		func(on: bool) -> void:
			_settings.set_snap(on),
	)
	var _cg12: int = _graph_edit.minimap_toggled.connect(
		func(on: bool) -> void:
			_settings.set_minimap(on),
	)
	_center_column.add_child(_graph_edit)
	_graph_edit.set_empty_state(_build_canvas_empty_state())

	_right_tabs = TabContainer.new()
	_right_tabs.name = "RightTabs"
	_right_tabs.custom_minimum_size = Vector2(float(EvaEditorSettings.RIGHT_WIDTH_MIN), 0.0)
	_right_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right_tabs.focus_mode = Control.FOCUS_NONE
	_right_tabs.get_tab_bar().focus_mode = Control.FOCUS_NONE
	_right_tabs.get_tab_bar().custom_minimum_size = Vector2(0.0, float(EvaEditorTheme.TABSTRIP_H))
	_inner_split.add_child(_right_tabs)
	var _crt: int = _right_tabs.tab_changed.connect(
		func(tab: int) -> void:
			_settings.set_right_tab(tab),
	)

	_inspector_panel = NodeInspectorPanel.new()
	var _ci1: int = _inspector_panel.node_modified.connect(_on_node_modified)
	var _ci2: int = _inspector_panel.node_ports_changed.connect(_on_node_ports_changed)
	var _ci3: int = _inspector_panel.node_renamed.connect(_on_node_renamed)
	var _ci4: int = _inspector_panel.show_on_canvas_requested.connect(show_node_on_canvas)
	_right_tabs.add_child(_inspector_panel)
	_right_tabs.set_tab_title(0, "Inspector")

	_simulator_panel = SimulatorPanel.new()
	_simulator_panel.set_split_ratio(_settings.get_sim_split())
	var _cs1: int = _simulator_panel.active_node_changed.connect(_on_sim_active_node_changed)
	var _cs2: int = _simulator_panel.split_ratio_changed.connect(
		func(ratio: float) -> void:
			_settings.set_sim_split(ratio),
	)
	_right_tabs.add_child(_simulator_panel)
	_right_tabs.set_tab_title(1, "Simulator")

	_status_bar = EvaStatusBar.new()
	root_vbox.add_child(_status_bar)
	var _csi: int = _status_bar.issues_clicked.connect(
		func() -> void:
			_left_panel.show_issues_tab(),
	)
	var _csm: int = _status_bar.mcp_clicked.connect(
		func() -> void:
			open_settings_dialog(EvaSettingsDialog.SECTION_MCP),
	)


func _build_top_bar(root_vbox: VBoxContainer) -> void:
	_top_bar = PanelContainer.new()
	_top_bar.name = "TopBar"
	_top_bar.theme_type_variation = EvaEditorTheme.VAR_TOP_BAR
	_top_bar.custom_minimum_size = Vector2(0.0, float(EvaEditorTheme.TOPBAR_H))
	root_vbox.add_child(_top_bar)
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "HBox"
	row.add_theme_constant_override("separation", 2)
	_top_bar.add_child(row)

	_main_menu = MenuButton.new()
	_main_menu.name = "MainMenuButton"
	_main_menu.icon = EvaEditorTheme.icon("menu")
	_main_menu.tooltip_text = "Main menu"
	_main_menu.theme_type_variation = EvaEditorTheme.VAR_MENU_TOOL_BUTTON
	_main_menu.focus_mode = Control.FOCUS_NONE
	_main_menu.flat = true
	_main_menu.custom_minimum_size = Vector2(
		float(EvaEditorTheme.ICON_BTN),
		float(EvaEditorTheme.ICON_BTN),
	)
	row.add_child(_main_menu)
	_build_main_menu()
	row.add_child(_make_top_separator())

	_btn_new = _make_top_button("NewButton", "file-plus", "New project", _key(KEY_N, true, false))
	var _c1: int = _btn_new.pressed.connect(_on_new_project)
	row.add_child(_btn_new)
	_btn_open = _make_top_button(
		"OpenButton",
		"folder-open",
		"Open project…",
		_key(KEY_O, true, false),
	)
	var _c2: int = _btn_open.pressed.connect(
		func() -> void:
			_popup_file_dialog(_open_dialog, EvaEditorSettings.DIR_OPEN),
	)
	row.add_child(_btn_open)
	_btn_save = _make_top_button("SaveButton", "save", "Save project", _key(KEY_S, true, false))
	var _c3: int = _btn_save.pressed.connect(_on_save_pressed)
	row.add_child(_btn_save)
	row.add_child(_make_top_separator())

	_btn_undo = _make_top_button("UndoButton", "undo-2", "Undo", _key(KEY_Z, true, false))
	var _c4: int = _btn_undo.pressed.connect(_on_undo_pressed)
	row.add_child(_btn_undo)
	_btn_redo = _make_top_button("RedoButton", "redo-2", "Redo", _key(KEY_Z, true, true))
	var _c5: int = _btn_redo.pressed.connect(_on_redo_pressed)
	row.add_child(_btn_redo)
	row.add_child(_make_top_separator())

	_btn_validate = _make_top_button(
		"ValidateButton",
		"circle-check-big",
		"Validate scenario",
		_key(KEY_F7, false, false),
	)
	var _c6: int = _btn_validate.pressed.connect(
		func() -> void:
			var _i: Array[Dictionary] = run_validation(true),
	)
	row.add_child(_btn_validate)
	_btn_run = _make_top_button(
		"RunButton",
		"play",
		"Run from start in simulator",
		_key(KEY_F5, false, false),
	)
	_btn_run.add_theme_color_override("icon_normal_color", EvaEditorTheme.ICON_RUN)
	_btn_run.add_theme_color_override("icon_hover_color", EvaEditorTheme.ICON_RUN.lightened(0.25))
	var _c7: int = _btn_run.pressed.connect(_on_open_simulator_pressed)
	row.add_child(_btn_run)

	var title_center: HBoxContainer = HBoxContainer.new()
	title_center.name = "TitleCenter"
	title_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_center.clip_contents = true
	title_center.custom_minimum_size = Vector2(80.0, 0.0)
	title_center.alignment = BoxContainer.ALIGNMENT_CENTER
	title_center.add_theme_constant_override("separation", 0)
	row.add_child(title_center)
	var doc: HBoxContainer = HBoxContainer.new()
	doc.name = "DocTitle"
	doc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	doc.alignment = BoxContainer.ALIGNMENT_CENTER
	doc.add_theme_constant_override("separation", 8)
	title_center.add_child(doc)
	_doc_name = Label.new()
	_doc_name.name = "NameLabel"
	_doc_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_doc_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_doc_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_doc_name.clip_text = true
	_doc_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_doc_name.add_theme_font_override("font", EvaEditorTheme.bold_font())
	_doc_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	doc.add_child(_doc_name)
	_doc_dot = Panel.new()
	_doc_dot.name = "DirtyDot"
	_doc_dot.custom_minimum_size = Vector2(6.0, 6.0)
	_doc_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_doc_dot.mouse_filter = Control.MOUSE_FILTER_PASS
	_doc_dot.add_theme_stylebox_override(
		"panel",
		EvaEditorTheme.make_flat_box(EvaEditorTheme.TEXT_WARN, Color.TRANSPARENT, 0, 0, 0, 0),
	)
	doc.add_child(_doc_dot)
	_doc_file = Label.new()
	_doc_file.name = "FileLabel"
	_doc_file.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_doc_file.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_doc_file.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_doc_file.clip_text = true
	_doc_file.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_doc_file.add_theme_font_override("font", EvaEditorTheme.mono_font())
	_doc_file.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_SIZE_SMALL)
	_doc_file.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	_doc_file.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	doc.add_child(_doc_file)

	_lang_opt = OptionButton.new()
	_lang_opt.name = "ScenarioLanguageOption"
	_lang_opt.theme_type_variation = EvaEditorTheme.VAR_TOOLBAR_SELECT
	# Icon scroll-text (set in _sync_language_picker): scenario language, not the interface (§15.3).
	_lang_opt.focus_mode = Control.FOCUS_NONE
	_lang_opt.fit_to_longest_item = false
	# The code label and the autonyms in the popup are never translated.
	_lang_opt.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_lang_opt.add_theme_font_override("font", EvaEditorTheme.caps_font())
	_lang_opt.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_CAPS)
	_lang_opt.custom_minimum_size = Vector2(0.0, float(EvaEditorTheme.ICON_BTN))
	_lang_opt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var _cl: int = _lang_opt.item_selected.connect(_on_scenario_language_selected)
	var _clp: int = _lang_opt.get_popup().about_to_popup.connect(_clear_lang_popup_checkables)
	row.add_child(_lang_opt)
	row.add_child(_make_top_separator())

	_btn_settings = Button.new()
	_btn_settings.name = "SettingsButton"
	_btn_settings.text = "Settings"
	_btn_settings.theme_type_variation = EvaEditorTheme.VAR_MENU_TEXT_BUTTON
	_btn_settings.focus_mode = Control.FOCUS_NONE
	_btn_settings.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_btn_settings.shortcut = _key(KEY_COMMA, true, false)
	_btn_settings.shortcut_in_tooltip = true
	_btn_settings.shortcut_feedback = false
	_btn_settings.custom_minimum_size = Vector2(0.0, float(EvaEditorTheme.ICON_BTN))
	_btn_settings.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var _cst: int = _btn_settings.pressed.connect(
		func() -> void:
			open_settings_dialog(),
	)
	row.add_child(_btn_settings)

	_help_menu = MenuButton.new()
	_help_menu.name = "HelpMenuButton"
	_help_menu.text = "Help"
	_help_menu.theme_type_variation = EvaEditorTheme.VAR_MENU_TEXT_BUTTON
	_help_menu.focus_mode = Control.FOCUS_NONE
	_help_menu.flat = true
	_help_menu.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_help_menu.custom_minimum_size = Vector2(0.0, float(EvaEditorTheme.ICON_BTN))
	_help_menu.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var help_popup: PopupMenu = _help_menu.get_popup()
	help_popup.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_ALWAYS
	help_popup.add_icon_item(EvaEditorTheme.icon("book-open"), "Open demo", HELP_DEMO)
	help_popup.add_icon_item(
		EvaEditorTheme.icon("keyboard"),
		"Keyboard and gestures",
		HELP_SHORTCUTS,
	)
	help_popup.set_item_shortcut(
		help_popup.get_item_index(HELP_SHORTCUTS),
		_key(KEY_F1, false, false),
	)
	help_popup.add_separator()
	help_popup.add_icon_item(EvaEditorTheme.icon("info"), "About Eva Creator", HELP_ABOUT)
	var _ch: int = help_popup.id_pressed.connect(_on_help_menu_id)
	row.add_child(_help_menu)


func _build_main_menu() -> void:
	var popup: PopupMenu = _main_menu.get_popup()
	popup.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_ALWAYS
	popup.add_icon_item(EvaEditorTheme.icon("file-plus"), "New project", MENU_NEW)
	popup.set_item_shortcut(popup.get_item_index(MENU_NEW), _key(KEY_N, true, false))
	popup.add_icon_item(EvaEditorTheme.icon("folder-open"), "Open…", MENU_OPEN)
	popup.set_item_shortcut(popup.get_item_index(MENU_OPEN), _key(KEY_O, true, false))
	_recent_menu = PopupMenu.new()
	_recent_menu.name = "RecentMenu"
	_recent_menu.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_ALWAYS
	var _cr: int = _recent_menu.id_pressed.connect(_on_recent_menu_id)
	popup.add_submenu_node_item("Open recent", _recent_menu)
	popup.set_item_icon(popup.item_count - 1, EvaEditorTheme.icon("history"))
	popup.add_icon_item(EvaEditorTheme.icon("save"), "Save", MENU_SAVE)
	popup.set_item_shortcut(popup.get_item_index(MENU_SAVE), _key(KEY_S, true, false))
	popup.add_icon_item(EvaEditorTheme.icon("save"), "Save as…", MENU_SAVE_AS)
	popup.set_item_shortcut(popup.get_item_index(MENU_SAVE_AS), _key(KEY_S, true, true))
	popup.add_icon_item(
		EvaEditorTheme.icon("languages"),
		"Project languages…",
		MENU_PROJECT_LANGUAGES,
	)
	popup.add_separator()
	_import_menu = PopupMenu.new()
	_import_menu.name = "ImportMenu"
	_import_menu.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_ALWAYS
	_import_menu.add_item("CSV scenario…", MENU_IMPORT_CSV)
	_import_menu.add_item("Voice Pack (.zip)…", MENU_IMPORT_VOICE_PACK)
	var _ci: int = _import_menu.id_pressed.connect(_on_main_menu_id)
	popup.add_submenu_node_item("Import", _import_menu)
	popup.set_item_icon(popup.item_count - 1, EvaEditorTheme.icon("file-input"))
	_export_menu = PopupMenu.new()
	_export_menu.name = "ExportMenu"
	_export_menu.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_ALWAYS
	_export_menu.add_item("scenario/ folder…", MENU_EXPORT_SCENARIO)
	_export_menu.set_item_shortcut(
		_export_menu.get_item_index(MENU_EXPORT_SCENARIO),
		_key(KEY_E, true, false),
	)
	_export_menu.add_item("Voice Job…", MENU_EXPORT_VOICE_JOB)
	var _ce: int = _export_menu.id_pressed.connect(_on_main_menu_id)
	popup.add_submenu_node_item("Export", _export_menu)
	popup.set_item_icon(popup.item_count - 1, EvaEditorTheme.icon("file-output"))
	popup.add_separator()
	popup.add_icon_item(EvaEditorTheme.icon("x"), "Quit", MENU_QUIT)
	popup.set_item_shortcut(popup.get_item_index(MENU_QUIT), _key(KEY_Q, true, false))
	var _cm: int = popup.id_pressed.connect(_on_main_menu_id)
	var _cp: int = popup.about_to_popup.connect(_rebuild_recent_menu)


func _rebuild_recent_menu() -> void:
	_recent_menu.clear()
	var paths: PackedStringArray = _settings.prune_recent()
	for i: int in range(paths.size()):
		_recent_menu.add_item(paths[i].get_file(), i)
		_recent_menu.set_item_tooltip(i, EvaSettingsDialog.tidy_path(paths[i]))
		_recent_menu.set_item_auto_translate_mode(i, Node.AUTO_TRANSLATE_MODE_DISABLED)
	if paths.is_empty():
		_recent_menu.add_item("No recent projects", MENU_RECENT_CLEAR + 1)
		_recent_menu.set_item_disabled(0, true)
	else:
		_recent_menu.add_separator()
		_recent_menu.add_item("Clear recent", MENU_RECENT_CLEAR)


func _make_top_button(node_name: String, icon_name: String, tip: String, sc: Shortcut) -> Button:
	var btn: Button = Button.new()
	btn.name = node_name
	btn.icon = EvaEditorTheme.icon(icon_name)
	btn.tooltip_text = tip
	btn.theme_type_variation = EvaEditorTheme.VAR_TOOL_BUTTON
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(
		float(EvaEditorTheme.ICON_BTN),
		float(EvaEditorTheme.ICON_BTN),
	)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.shortcut = sc
	btn.shortcut_in_tooltip = true
	btn.shortcut_feedback = false
	return btn


func _make_top_separator() -> VSeparator:
	var sep: VSeparator = VSeparator.new()
	sep.add_theme_constant_override("separation", 12)
	return sep


static func _key(key: Key, ctrl: bool, shift: bool) -> Shortcut:
	var ev: InputEventKey = InputEventKey.new()
	ev.keycode = key
	ev.command_or_control_autoremap = ctrl
	ev.shift_pressed = shift
	var sc: Shortcut = Shortcut.new()
	sc.events = [ev]
	return sc


func _build_dialogs() -> void:
	_open_dialog = _make_file_dialog(
		"OpenDialog",
		FileDialog.FILE_MODE_OPEN_FILE,
		"Open story project",
		["*.story.json ; Story Project JSON"],
	)
	var _c1: int = _open_dialog.file_selected.connect(_on_open_file_selected)
	_save_dialog = _make_file_dialog(
		"SaveDialog",
		FileDialog.FILE_MODE_SAVE_FILE,
		"Save story project",
		["*.story.json ; Story Project JSON"],
	)
	var _c2: int = _save_dialog.file_selected.connect(_on_save_file_selected)
	_import_csv_dialog = _make_file_dialog(
		"ImportCsvDialog",
		FileDialog.FILE_MODE_OPEN_FILE,
		"Import scenario from CSV",
		["*.csv ; CSV Scenario"],
	)
	var _c3: int = _import_csv_dialog.file_selected.connect(_on_import_csv_selected)
	_export_dir_dialog = _make_file_dialog(
		"ExportDirDialog",
		FileDialog.FILE_MODE_OPEN_DIR,
		"Export scenario folder…",
		[],
	)
	var _c4: int = _export_dir_dialog.dir_selected.connect(_on_export_dir_selected)
	_export_voice_job_dialog = _make_file_dialog(
		"ExportVoiceJobDialog",
		FileDialog.FILE_MODE_SAVE_FILE,
		"Export Voice Job (voice_job.json)",
		["*.json ; Voice Job JSON"],
	)
	var _c5: int = _export_voice_job_dialog.file_selected.connect(_on_export_voice_job_selected)
	_import_voice_pack_dialog = _make_file_dialog(
		"ImportVoicePackDialog",
		FileDialog.FILE_MODE_OPEN_FILE,
		"Import Voice Pack (*_voice_pack.zip)",
		["*.zip ; Voice Pack ZIP"],
	)
	var _c6: int = _import_voice_pack_dialog.file_selected.connect(_on_import_voice_pack_selected)

	_settings_dialog = EvaSettingsDialog.new()
	add_child(_settings_dialog)
	var _s1: int = _settings_dialog.ui_language_changed.connect(set_ui_language)
	var _s2: int = _settings_dialog.ui_scale_changed.connect(
		func(value: float) -> void:
			_settings.set_ui_scale(value)
			_apply_ui_scale(),
	)
	var _s3: int = _settings_dialog.startup_changed.connect(
		func(mode: String) -> void:
			_settings.set_startup(mode),
	)
	var _s4: int = _settings_dialog.snap_step_changed.connect(
		func(step: int) -> void:
			_settings.set_snap_step(step)
			_graph_edit.snapping_distance = _settings.get_snap_step(),
	)
	var _s5: int = _settings_dialog.touchpad_speed_changed.connect(
		func(value: float) -> void:
			_settings.set_touchpad_speed(value)
			_graph_edit.touchpad_speed = _settings.get_effective_touchpad_speed(),
	)
	var _s6: int = _settings_dialog.mcp_server_toggled.connect(_on_mcp_server_toggled)
	var _s7: int = _settings_dialog.mcp_port_changed.connect(
		func(port: int) -> void:
			_settings.set_mcp_port(port)
			if not is_mcp_running():
				_mcp_port = _settings.get_mcp_port()
				if _mcp_state == EvaSettingsDialog.McpState.ERROR:
					var _retried: bool = start_mcp_server(_mcp_port)
					return
			_update_mcp_ui(),
	)
	var _s8: int = _settings_dialog.mcp_autostart_changed.connect(
		func(on: bool) -> void:
			_settings.set_mcp_autostart(on),
	)

	_about_dialog = EvaAboutDialog.new()
	add_child(_about_dialog)
	var _a1: int = _about_dialog.version_info_copied.connect(
		func() -> void:
			_set_status(tr("Version info copied.")),
	)
	_shortcuts_dialog = EvaShortcutsDialog.new()
	add_child(_shortcuts_dialog)
	_project_languages_dialog = ProjectLanguagesDialog.new()
	add_child(_project_languages_dialog)
	var _cpl: int = _project_languages_dialog.languages_applied.connect(
		_on_project_languages_applied
	)
	_build_voice_job_confirm_dialog()


func _build_voice_job_confirm_dialog() -> void:
	_voice_job_confirm = ConfirmationDialog.new()
	_voice_job_confirm.name = "VoiceJobFallbackConfirmDialog"
	_voice_job_confirm.title = "Export Voice Job"
	_voice_job_confirm.ok_button_text = "Export anyway"
	_voice_job_confirm.cancel_button_text = "Cancel"
	_voice_job_confirm.exclusive = true
	_voice_job_confirm.transient = true
	_voice_job_confirm_body = Label.new()
	_voice_job_confirm_body.name = "VoiceJobFallbackText"
	_voice_job_confirm_body.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_voice_job_confirm_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_voice_job_confirm_body.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_BODY)
	_voice_job_confirm_body.add_theme_color_override("font_color", EvaEditorTheme.TEXT_PRIMARY)
	_voice_job_confirm.add_child(_voice_job_confirm_body)
	add_child(_voice_job_confirm)
	var vj_chrome: EvaDialogChrome = EvaDialogChrome.attach(_voice_job_confirm)
	vj_chrome.initial_focus = _voice_job_confirm.get_cancel_button()
	vj_chrome.enter_activates_primary = false
	var _vj_fit: EvaDialogFit = EvaDialogFit.attach(
		_voice_job_confirm,
		ProjectLanguagesDialog.CONFIRM_WIDTH,
	)
	var _cvj: int = _voice_job_confirm.confirmed.connect(_on_voice_job_fallback_confirmed)


func _on_voice_job_fallback_confirmed() -> void:
	if _pending_voice_job_path.is_empty():
		return
	var target_path: String = _pending_voice_job_path
	var opts: Dictionary = _pending_voice_job_options.duplicate()
	_pending_voice_job_path = ""
	_pending_voice_job_options.clear()
	var _res: Dictionary = export_voice_job_to(target_path, opts)


func _make_file_dialog(
	node_name: String,
	mode: FileDialog.FileMode,
	title_text: String,
	filters: Array[String],
) -> FileDialog:
	var dlg: FileDialog = FileDialog.new()
	dlg.name = node_name
	dlg.file_mode = mode
	dlg.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog_filters[node_name] = filters
	dlg.title = title_text
	add_child(dlg)
	# 800 x 560 from _popup_file_dialog(); the rule keeps it inside the window (spec §15.1).
	var chrome: EvaDialogChrome = EvaDialogChrome.attach(dlg, EvaDialogChrome.FILE_BODY_PAD)
	EvaFileDialogStyle.apply(dlg, chrome, FOLDER_CREATION_DIALOGS.has(node_name))
	_apply_file_dialog_filters(dlg)
	var _fit: EvaDialogFit = EvaDialogFit.attach(dlg, 0, EvaDialogFit.Mode.CLAMP_ONLY)
	# The engine's own sub-dialogs (overwrite, new folder, errors) follow the same chrome.
	for child: Node in dlg.get_children(true):
		var sub: AcceptDialog = child as AcceptDialog
		if sub != null:
			var _sub_chrome: EvaDialogChrome = EvaDialogChrome.attach_generic(sub)
	return dlg


## Filter descriptions go through tr() (spec §15.7); re-applied on a UI language change.
func _apply_file_dialog_filters(dlg: FileDialog) -> void:
	var translated: Array[String] = []
	var specs: Array[String] = []
	if _file_dialog_filters.has(String(dlg.name)):
		specs.assign(_file_dialog_filters[String(dlg.name)])
	for spec: String in specs:
		var parts: PackedStringArray = spec.split(";", true, 1)
		var pattern: String = parts[0].strip_edges()
		var desc: String = parts[1].strip_edges() if parts.size() > 1 else ""
		translated.append("%s ; %s" % [pattern, tr(desc)] if not desc.is_empty() else pattern)
	dlg.filters = PackedStringArray(translated)


## Opens a FileDialog in the folder it used last time (per dialog, stored in settings).
func _popup_file_dialog(dlg: FileDialog, dir_key: String) -> void:
	var last_dir: String = _settings.get_dir(dir_key)
	if not last_dir.is_empty() and DirAccess.dir_exists_absolute(last_dir):
		dlg.current_dir = last_dir
	dlg.popup_centered(FILE_DIALOG_SIZE)


func _remember_dir(dir_key: String, path: String, is_dir: bool) -> void:
	_settings.set_dir(dir_key, path if is_dir else path.get_base_dir())


func _update_responsive_splits() -> void:
	if _outer_split == null or _inner_split == null:
		return
	var total_w: float = size.x
	if total_w <= 1.0:
		total_w = float(HEADLESS_LOGICAL_SIZE.x)
	var compact: bool = total_w <= COMPACT_WIDTH
	var left_w: int = LEFT_WIDTH_COMPACT if compact else EvaEditorSettings.LEFT_WIDTH_DEFAULT
	var right_w: int = RIGHT_WIDTH_COMPACT if compact else EvaEditorSettings.RIGHT_WIDTH_DEFAULT
	if _settings.has_custom_widths():
		left_w = _settings.get_left_width()
		right_w = _settings.get_right_width()
	var s1: int = _outer_split.get_theme_constant("separation")
	var s2: int = _inner_split.get_theme_constant("separation")
	var sep: int = s1 + s2
	left_w = clampi(
		left_w,
		EvaEditorSettings.LEFT_WIDTH_MIN,
		maxi(EvaEditorSettings.LEFT_WIDTH_MIN, floori(total_w * LEFT_MAX_SHARE)),
	)
	right_w = clampi(
		right_w,
		EvaEditorSettings.RIGHT_WIDTH_MIN,
		maxi(EvaEditorSettings.RIGHT_WIDTH_MIN, floori(total_w * RIGHT_MAX_SHARE)),
	)
	var overflow: int = left_w + right_w + sep + CANVAS_MIN_WIDTH - roundi(total_w)
	if overflow > 0:
		var cut_right: int = mini(overflow, right_w - EvaEditorSettings.RIGHT_WIDTH_MIN)
		right_w -= cut_right
		left_w -= mini(overflow - cut_right, left_w - EvaEditorSettings.LEFT_WIDTH_MIN)
	var center_w: int = maxi(CANVAS_MIN_WIDTH, roundi(total_w) - left_w - right_w - sep)
	var outer_half: int = floori((total_w - float(s1)) * 0.5)
	var inner_w: float = maxf(
		float(CANVAS_MIN_WIDTH + EvaEditorSettings.RIGHT_WIDTH_MIN),
		total_w - float(left_w) - float(s1),
	)
	var inner_half: int = floori((inner_w - float(s2)) * 0.5)
	_outer_split.split_offset = left_w - outer_half
	_inner_split.split_offset = center_w - inner_half


func _on_split_drag_ended() -> void:
	_settings.set_left_width(roundi(_left_panel.size.x))
	_settings.set_right_width(roundi(_right_tabs.size.x))


func _update_history_buttons() -> void:
	if _btn_undo != null:
		_btn_undo.disabled = not _history.can_undo()
		var u_lbl: String = _history.get_undo_label()
		_btn_undo.tooltip_text = tr("Undo: %s") % u_lbl if not u_lbl.is_empty() else tr("Undo")
	if _btn_redo != null:
		_btn_redo.disabled = not _history.can_redo()
		var r_lbl: String = _history.get_redo_label()
		_btn_redo.tooltip_text = tr("Redo: %s") % r_lbl if not r_lbl.is_empty() else tr("Redo")


func _update_mcp_ui() -> void:
	var running: bool = is_mcp_running()
	var port: int = get_mcp_port()
	var state: int = _mcp_state
	if running:
		state = EvaSettingsDialog.McpState.RUNNING
	elif state == EvaSettingsDialog.McpState.RUNNING:
		state = EvaSettingsDialog.McpState.OFF
	if _status_bar != null:
		_status_bar.set_mcp_state(running, port, state)
	if _settings_dialog != null:
		_settings_dialog.set_mcp_state(running, port, _mcp_error, state)


func _on_mcp_server_toggled(enabled: bool) -> void:
	if enabled:
		var _ok: bool = start_mcp_server(_settings.get_mcp_port())
	else:
		stop_mcp_server()


func _set_dirty(value: bool) -> void:
	_dirty = value
	_refresh_doc_title()


func _refresh_doc_title() -> void:
	if _doc_name == null or _project == null:
		return
	_doc_name.text = _project.project_name
	var file_text: String = tr("Not saved")
	if _current_file_path.begins_with("res://"):
		file_text = _current_file_path.get_file()
	elif not _current_file_path.is_empty():
		file_text = _current_file_path.get_file()
	_doc_file.text = file_text
	_doc_file.tooltip_text = EvaSettingsDialog.tidy_path(_current_file_path)
	# §15.14 #13: the marker exists only while there are unsaved changes.
	_doc_dot.visible = _dirty
	_doc_dot.tooltip_text = tr("Unsaved changes")
	if not _is_headless():
		get_window().title = "%s%s — Eva Creator" % [_project.project_name, " *" if _dirty else ""]


func _apply_scenario_language() -> void:
	var lang: String = get_scenario_language()
	var restore_owner: String = ""
	var restore_name: String = ""
	var vp: Viewport = get_viewport()
	var focused: Control = vp.gui_get_focus_owner() if vp != null else null
	if focused != null:
		if _inspector_panel != null and _inspector_panel.is_ancestor_of(focused):
			if (
				focused.name == "SpeechTextEdit"
				or (focused.name.begins_with("Option") and focused.name.ends_with("TextEdit"))
			):
				restore_owner = "inspector"
				restore_name = focused.name
		elif _left_panel != null and _left_panel.is_ancestor_of(focused):
			if focused.name == "ActorNameEdit" or focused.name == "EpisodeTitleEdit":
				restore_owner = "left"
				restore_name = focused.name

	_simulator_panel.set_language(lang)
	_inspector_panel.set_scenario_language(lang)
	_left_panel.set_scenario_language(lang)
	_rebuild_graph_keep_selection()
	if _project != null:
		_revalidate_silent()
	_sync_language_picker()

	if not restore_name.is_empty():
		var container: Node = _inspector_panel if restore_owner == "inspector" else _left_panel
		var target: Control = (
			container.find_child(restore_name, true, false) as Control if container != null else null
		)
		if target != null and target.is_visible_in_tree():
			target.grab_focus()
			if target is TextEdit:
				var te: TextEdit = target as TextEdit
				var last_line: int = maxi(0, te.get_line_count() - 1)
				te.set_caret_line(last_line)
				te.set_caret_column(te.get_line(last_line).length())
			elif target is LineEdit:
				var le: LineEdit = target as LineEdit
				le.caret_column = le.text.length()


func _rebuild_graph_keep_selection() -> void:
	var keep: String = _selected_node_id
	_rebuild_graph()
	if not keep.is_empty() and _graph_nodes.has(keep):
		_graph_nodes[keep].selected = true


func _get_lang_menu_empty_icon() -> ImageTexture:
	if _lang_menu_empty_icon == null:
		_lang_menu_empty_icon = ImageTexture.create_from_image(
			Image.create_empty(
				EvaEditorTheme.ICON_SIZE_SMALL,
				EvaEditorTheme.ICON_SIZE_SMALL,
				false,
				Image.FORMAT_RGBA8,
			),
		)
	return _lang_menu_empty_icon


func _sync_language_picker() -> void:
	if _lang_opt == null:
		return
	var lang: String = get_scenario_language()
	_lang_opt.clear()
	var popup: PopupMenu = _lang_opt.get_popup()
	popup.max_size.y = LANG_MENU_MAX_VISIBLE_ITEMS * LANG_MENU_ITEM_H + LANG_MENU_PAD_Y
	var selected_idx: int = -1
	var selected_label: String = EvaLanguage.autonym(lang)
	if _project != null and not _project.languages.is_empty():
		if _missing_counts_cache.is_empty():
			_missing_counts_cache = EvaGraphValidator.count_missing_by_language(_project)
		var check_ic: Texture2D = EvaEditorTheme.icon_sized("check", EvaEditorTheme.ICON_SIZE_SMALL)
		var empty_ic: Texture2D = _get_lang_menu_empty_icon()
		for i: int in range(_project.languages.size()):
			var entry: EvaLanguage = _project.languages[i]
			var disp: String = entry.get_display_label()
			var menu_label: String = disp
			if menu_label.length() > LANG_MENU_MAX_LABEL_LEN:
				menu_label = menu_label.left(LANG_MENU_MAX_LABEL_LEN - 1) + "…"
			var item_text: String = "%s — %s" % [entry.code.to_upper(), menu_label]
			if entry.code == _project.source_language:
				item_text += " · " + tr("source")
			else:
				var counts: Vector2i = _missing_counts_cache.get(entry.code, Vector2i.ZERO)
				if counts.x > 0:
					item_text += " · " + (tr("%d missing") % counts.x)
			var is_active: bool = entry.code == lang
			_lang_opt.add_icon_item(check_ic if is_active else empty_ic, item_text, i)
			_lang_opt.set_item_metadata(i, entry.code)
			popup.set_item_auto_translate_mode(i, Node.AUTO_TRANSLATE_MODE_DISABLED)
			if is_active:
				selected_idx = i
				selected_label = disp
		_lang_opt.add_separator()
		_lang_opt.add_icon_item(empty_ic, tr("Manage languages…"), LANG_MENU_MANAGE)
		var manage_idx: int = _lang_opt.get_item_index(LANG_MENU_MANAGE)
		_lang_opt.set_item_metadata(manage_idx, "")
		popup.set_item_auto_translate_mode(manage_idx, Node.AUTO_TRANSLATE_MODE_DISABLED)
	if selected_idx >= 0:
		_lang_opt.select(selected_idx)
	# F-P1-01: OptionButton marks items radio_checkable by default, which draws a second check
	# icon and dark radio circles next to our own 16 px check / empty icon slot.
	_clear_lang_popup_checkables()
	_lang_opt.tooltip_text = (
		tr(
			"Scenario language: %s (%s)\nCanvas previews, simulator and Voice Job export.\nCtrl+L opens this menu · Alt+L switches to the source and back."
		)
		% [selected_label, lang.to_upper()]
	)
	_lang_opt.text = lang.to_upper()
	# select() copies the item icon (check) to the button; the select keeps scroll-text (D-05).
	_lang_opt.icon = EvaEditorTheme.icon_sized("scroll-text", EvaEditorTheme.ICON_SIZE_SMALL)


func _clear_lang_popup_checkables() -> void:
	if _lang_opt == null:
		return
	var popup: PopupMenu = _lang_opt.get_popup()
	if popup == null:
		return
	for i: int in range(popup.item_count):
		popup.set_item_as_radio_checkable(i, false)
		popup.set_item_as_checkable(i, false)
		popup.set_item_checked(i, false)


func _on_scenario_language_selected(index: int) -> void:
	if _lang_opt.get_item_id(index) == LANG_MENU_MANAGE:
		_sync_language_picker()
		open_project_languages_dialog()
		return
	set_scenario_language(str(_lang_opt.get_item_metadata(index)))
	_sync_language_picker()


func _on_project_languages_applied(new_languages: Array[EvaLanguage], new_source: String) -> void:
	if _project == null:
		return
	_project.apply_languages(new_languages, new_source)
	_missing_counts_cache.clear()
	_reset_live_simulation()
	_left_panel.bind_project(_project, _active_episode_id)
	_apply_scenario_language()
	var ep: EpisodeDef = _get_active_episode()
	var nd: NodeDef = ep.get_node_by_id(_selected_node_id) if ep != null else null
	_inspector_panel.inspect_node(_project, ep, nd)
	var _issues: Array[Dictionary] = run_validation(false)
	push_history_checkpoint(tr("Change project languages"))


func _capture_snapshot(label: String) -> Dictionary:
	return {
		"project": _project.to_dict() if _project != null else { },
		"active_episode_id": _active_episode_id,
		"selected_node_id": _selected_node_id,
		"label": label,
	}


func _restore_snapshot(snapshot: Dictionary) -> void:
	var proj_dict: Dictionary = EvaJsonUtil.get_dict(snapshot, "project")
	if proj_dict.is_empty():
		return
	_is_restoring_history = true
	var keep_language: String = get_scenario_language()
	var restored: StoryProject = StoryProject.from_dict(proj_dict)
	# Undo/Redo restores content only; the scenario language is view state.
	restored.editor_scenario_language = restored.resolve_active_language(keep_language)
	_project = restored
	_missing_counts_cache.clear()
	var snap_ep: String = EvaJsonUtil.get_str(snapshot, "active_episode_id", "")
	if not snap_ep.is_empty() and _project.has_episode(snap_ep):
		_active_episode_id = snap_ep
	elif not _project.episodes.is_empty():
		_active_episode_id = _project.episodes[0].id
	else:
		_active_episode_id = ""

	_selected_node_id = EvaJsonUtil.get_str(snapshot, "selected_node_id", "")
	_sim_active_episode_id = ""
	_sim_active_node_id = ""

	_left_panel.bind_project(_project, _active_episode_id)
	_simulator_panel.set_active_episode(_active_episode_id)
	_simulator_panel.bind_project(_project)
	_rebuild_graph()

	var ep: EpisodeDef = _get_active_episode()
	var nd: NodeDef = ep.get_node_by_id(_selected_node_id) if ep != null else null
	if nd != null and _graph_nodes.has(_selected_node_id):
		_select_graph_node(_selected_node_id)
	else:
		_selected_node_id = ""
		_inspector_panel.inspect_node(_project, ep, null)

	var _issues: Array[Dictionary] = run_validation(false)
	_apply_scenario_language()
	_is_restoring_history = false
	_update_history_buttons()


func _on_main_menu_id(id: int) -> void:
	match id:
		MENU_NEW:
			_on_new_project()
		MENU_OPEN:
			_popup_file_dialog(_open_dialog, EvaEditorSettings.DIR_OPEN)
		MENU_SAVE:
			_on_save_pressed()
		MENU_SAVE_AS:
			_on_save_as_pressed()
		MENU_PROJECT_LANGUAGES:
			open_project_languages_dialog()
		MENU_IMPORT_CSV:
			_popup_file_dialog(_import_csv_dialog, EvaEditorSettings.DIR_CSV)
		MENU_IMPORT_VOICE_PACK:
			_popup_file_dialog(_import_voice_pack_dialog, EvaEditorSettings.DIR_VOICE_PACK)
		MENU_EXPORT_SCENARIO:
			_popup_file_dialog(_export_dir_dialog, EvaEditorSettings.DIR_EXPORT)
		MENU_EXPORT_VOICE_JOB:
			_popup_file_dialog(_export_voice_job_dialog, EvaEditorSettings.DIR_VOICE_JOB)
		MENU_QUIT:
			_quit()
		_:
			push_warning("Unknown main menu id %d" % id)


func _on_recent_menu_id(id: int) -> void:
	if id == MENU_RECENT_CLEAR:
		_settings.set_recent(PackedStringArray())
		return
	var paths: PackedStringArray = _settings.get_recent()
	if id >= 0 and id < paths.size():
		var _ok: bool = open_project_file(paths[id])


func _on_help_menu_id(id: int) -> void:
	match id:
		HELP_DEMO:
			var _ok: bool = load_sample_project()
		HELP_SHORTCUTS:
			open_shortcuts_dialog()
		HELP_ABOUT:
			open_about_dialog()
		_:
			push_warning("Unknown help menu id %d" % id)


func _quit() -> void:
	if OS.has_feature("web"):
		return
	if not _is_headless():
		_store_window_settings()
	get_tree().quit()


func _text_input_focused() -> bool:
	var vp: Viewport = get_viewport()
	var focus_owner: Control = vp.gui_get_focus_owner() if vp != null else null
	return focus_owner is LineEdit or focus_owner is TextEdit


func _is_canvas_focused() -> bool:
	if _graph_edit == null:
		return false
	var vp: Viewport = get_viewport()
	var focus_owner: Control = vp.gui_get_focus_owner() if vp != null else null
	return (
		focus_owner != null
		and (focus_owner == _graph_edit or _graph_edit.is_ancestor_of(focus_owner))
	)


func _get_mouse_viewport_pos() -> Vector2:
	if _has_mouse_pos:
		return _last_mouse_pos
	return get_viewport().get_mouse_position()


func _pointer_over_canvas() -> bool:
	if _graph_edit == null or not _graph_edit.is_visible_in_tree():
		return false
	var mouse: Vector2 = _get_mouse_viewport_pos()
	return _graph_edit.get_global_rect().has_point(mouse)


func _on_episode_selected(episode_id: String) -> void:
	var _sw: bool = switch_active_episode(episode_id)


func _on_episode_renamed(old_id: String, new_id: String) -> void:
	if _active_episode_id == old_id:
		_active_episode_id = new_id
	if _sim_active_episode_id == old_id:
		_sim_active_episode_id = new_id
	_simulator_panel.set_active_episode(_active_episode_id)
	_pending_mutation_label = tr("Renamed episode %s -> %s") % [old_id, new_id]
	_set_status(tr("Episode renamed: %s -> %s") % [old_id, new_id])


func _on_project_mutated() -> void:
	_reset_live_simulation()
	_rebuild_graph()
	var ep: EpisodeDef = _get_active_episode()
	var nd: NodeDef = ep.get_node_by_id(_selected_node_id) if ep != null else null
	_inspector_panel.inspect_node(_project, ep, nd)
	var label: String = (
		_pending_mutation_label if not _pending_mutation_label.is_empty() else tr("Project change")
	)
	_pending_mutation_label = ""
	push_history_checkpoint(label)


func _on_connection_request(
	from_node: StringName,
	from_port: int,
	to_node: StringName,
	to_port: int,
) -> void:
	var ep: EpisodeDef = _get_active_episode()
	if ep == null:
		return
	var from_key: String = String(from_node)
	var to_key: String = String(to_node)
	var from_id: String = (
		_graph_name_to_node_id[from_key] if _graph_name_to_node_id.has(from_key) else from_key
	)
	var to_id: String = (
		_graph_name_to_node_id[to_key] if _graph_name_to_node_id.has(to_key) else to_key
	)
	if ep.add_connection(from_id, from_port, to_id, to_port):
		_reset_live_simulation()
		_sync_port_connections_visual(ep, from_id, from_port)
		push_history_checkpoint(tr("Connected %s -> %s") % [from_id, to_id])


func _on_disconnection_request(
	from_node: StringName,
	from_port: int,
	to_node: StringName,
	to_port: int,
) -> void:
	var ep: EpisodeDef = _get_active_episode()
	if ep == null:
		return
	var from_key: String = String(from_node)
	var to_key: String = String(to_node)
	var from_id: String = (
		_graph_name_to_node_id[from_key] if _graph_name_to_node_id.has(from_key) else from_key
	)
	var to_id: String = (
		_graph_name_to_node_id[to_key] if _graph_name_to_node_id.has(to_key) else to_key
	)
	if ep.remove_connection(from_id, from_port, to_id, to_port):
		_reset_live_simulation()
		_graph_edit.disconnect_node(from_node, from_port, to_node, to_port)
		_refresh_port_states()
		push_history_checkpoint(tr("Removed link %s -> %s") % [from_id, to_id])


func _on_delete_nodes_request(nodes: Array[StringName]) -> void:
	var ep: EpisodeDef = _get_active_episode()
	if ep == null:
		return
	var removed_any: bool = false
	for n_name: StringName in nodes:
		var key: String = String(n_name)
		var nid: String = _graph_name_to_node_id[key] if _graph_name_to_node_id.has(key) else key
		if ep.remove_node(nid):
			removed_any = true
	if not removed_any:
		return
	_selected_node_id = ""
	_reset_live_simulation()
	_rebuild_graph()
	_inspector_panel.inspect_node(_project, ep, null)
	_left_panel.refresh_all()
	push_history_checkpoint(tr("Deleted nodes"))


func _on_delete_selected_node() -> void:
	var _deleted: bool = delete_selected_node()


## Deletes the visibly selected node. Without a selection it does nothing and returns false.
func delete_selected_node() -> bool:
	if _selected_node_id.is_empty():
		return false
	var ep: EpisodeDef = _get_active_episode()
	if ep == null:
		return false
	var removed_id: String = _selected_node_id
	if not ep.remove_node(removed_id):
		return false
	_selected_node_id = ""
	_reset_live_simulation()
	_rebuild_graph()
	_inspector_panel.inspect_node(_project, ep, null)
	_left_panel.refresh_all()
	push_history_checkpoint(tr("Deleted node %s") % removed_id)
	_set_status(tr("Deleted %s — Ctrl+Z to undo") % removed_id)
	return true


## Removes every connection to or from the selected node. Returns how many were removed.
func disconnect_selected_node() -> int:
	if _selected_node_id.is_empty():
		return 0
	var ep: EpisodeDef = _get_active_episode()
	if ep == null:
		return 0
	var removed: int = 0
	for i: int in range(ep.connections.size() - 1, -1, -1):
		var conn: ConnectionDef = ep.connections[i]
		if conn.from_node == _selected_node_id or conn.to_node == _selected_node_id:
			ep.connections.remove_at(i)
			removed += 1
	if removed == 0:
		return 0
	_reset_live_simulation()
	_rebuild_graph()
	_select_graph_node(_selected_node_id)
	push_history_checkpoint(tr("Disconnected links of %s") % _selected_node_id)
	return removed


func _on_disconnect_selected_pressed() -> void:
	if _selected_node_id.is_empty():
		_set_status(tr("Select a node to disconnect its links"))
		return
	var removed: int = disconnect_selected_node()
	_set_status(tr("Disconnected %d links (%s)") % [removed, _selected_node_id])


func _on_auto_layout_pressed() -> void:
	var ep: EpisodeDef = _get_active_episode()
	if ep == null:
		return
	EvaGraphLayout.auto_layout_episode(ep)
	animate_auto_layout()
	push_history_checkpoint(tr("Auto layout %s") % ep.id)
	_set_status(tr("Auto layout done for %s") % ep.id)


func _on_end_node_move() -> void:
	push_history_checkpoint(tr("Moved node"))


func _on_graph_node_selected(node: Node) -> void:
	if not (node is EvaGraphNode):
		return
	var gnode: EvaGraphNode = node as EvaGraphNode
	_selected_node_id = gnode.node_def_id
	var ep: EpisodeDef = _get_active_episode()
	var nd: NodeDef = ep.get_node_by_id(_selected_node_id) if ep != null else null
	_inspector_panel.inspect_node(_project, ep, nd)


func _on_graph_node_deselected(node: Node) -> void:
	if not (node is EvaGraphNode):
		return
	var gnode: EvaGraphNode = node as EvaGraphNode
	if gnode.node_def_id != _selected_node_id:
		return
	_selected_node_id = ""
	_inspector_panel.inspect_node(_project, _get_active_episode(), null)


func _on_node_modified(node_id: String) -> void:
	var ep: EpisodeDef = _get_active_episode()
	if ep == null:
		return
	var nd: NodeDef = ep.get_node_by_id(node_id)
	if nd == null:
		return
	if not _sim_active_node_id.is_empty():
		_reset_live_simulation()
	if _graph_nodes.has(node_id):
		var gn: EvaGraphNode = _graph_nodes[node_id]
		var updated_in_place: bool = gn.update_in_place(nd, _project)
		if not updated_in_place:
			_rebuild_graph()
			if _graph_nodes.has(node_id):
				_graph_nodes[node_id].selected = true
	else:
		_rebuild_graph()
		if _graph_nodes.has(node_id):
			_graph_nodes[node_id].selected = true

	var now_ms: int = Time.get_ticks_msec()
	if (
		not _is_restoring_history and _last_inspector_edit_node == node_id
		and (now_ms - _last_inspector_edit_msec) < INSPECTOR_COALESCE_MSEC and _history.can_undo()
	):
		_history.replace_top(_capture_snapshot(tr("Edit %s") % node_id))
		_set_dirty(true)
		_last_inspector_edit_msec = now_ms
		_update_history_buttons()
	else:
		push_history_checkpoint(tr("Edit %s") % node_id)
		_last_inspector_edit_node = node_id
		_last_inspector_edit_msec = now_ms


func _on_node_ports_changed(node_id: String) -> void:
	_reset_live_simulation()
	_rebuild_graph()
	if _graph_nodes.has(node_id):
		_graph_nodes[node_id].selected = true
	push_history_checkpoint(tr("Changed ports of %s") % node_id)


func _on_node_renamed(old_id: String, new_id: String) -> void:
	if _selected_node_id == old_id:
		_selected_node_id = new_id
	_reset_live_simulation()
	_rebuild_graph()
	_select_graph_node(new_id)
	push_history_checkpoint(tr("Renamed node %s -> %s") % [old_id, new_id])


func _on_sim_active_node_changed(episode_id: String, node_id: String) -> void:
	_sim_active_episode_id = episode_id
	_sim_active_node_id = node_id
	if not episode_id.is_empty() and episode_id != _active_episode_id:
		var _sw: bool = switch_active_episode(episode_id)
		return
	for key_str: String in _graph_nodes.keys():
		var gn: EvaGraphNode = _graph_nodes[key_str]
		gn.set_sim_active(key_str == node_id and _active_episode_id == episode_id)
	if _active_episode_id == episode_id:
		follow_live_node(node_id)


static func _kill_tween(tw: Tween) -> void:
	if tw != null and tw.is_valid():
		tw.kill()
