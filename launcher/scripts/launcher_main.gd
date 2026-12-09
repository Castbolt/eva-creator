class_name LauncherMain
extends Control
## Launcher window: shows installed/latest versions, installs updates, rolls back, launches the editor.

const NO_NOTES_TEXT: String = "No release notes."
const HEADLESS_SIZE: Vector2i = Vector2i(960, 640)
const WINDOW_MIN_SIZE: Vector2i = Vector2i(720, 520)

## Disabled by tests so that the scene never touches the network.
@export var auto_check_on_ready: bool = true
## Root for state.json and versions/ (tests point it to a temporary directory).
@export var base_dir: String = "user://"
## Data directory for the application-menu entry; empty means $XDG_DATA_HOME or ~/.local/share.
@export var shortcut_data_dir: String = ""
## Exec target of the menu entry; empty means this launcher binary (exported builds only).
@export var shortcut_exec_path: String = ""

var state: LauncherState = null
var latest: ReleaseInfo = null
var latest_meta: ReleaseMeta = null

var installed_label: Label = null
var latest_label: Label = null
var channel_check: CheckButton = null
var notes_view: RichTextLabel = null
var launcher_notice: PanelContainer = null
var launcher_notice_label: Label = null
var status_label: Label = null
var progress_bar: ProgressBar = null
var launch_button: Button = null
var install_button: Button = null
var rollback_button: Button = null
var refresh_button: Button = null
var close_check: CheckBox = null
var shortcut_check: CheckBox = null

var _status_icon: TextureRect = null
var _status_tag: PanelContainer = null
var _status_tag_label: Label = null
var _notes_header: Label = null
var _installer: LauncherInstaller = null
var _releases: Array[ReleaseInfo] = []
var _busy: bool = false
var _install_action: LauncherLogic.InstallAction = LauncherLogic.InstallAction.NONE
var _checked: bool = false


func _ready() -> void:
	if _is_headless():
		_emulate_headless_viewport()
	else:
		_apply_window_settings()
	theme = LauncherTheme.build_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_installer = LauncherInstaller.new()
	_installer.name = "Installer"
	_installer.base_dir = base_dir
	add_child(_installer)
	var _conn: int = _installer.progress_changed.connect(_on_progress_changed)
	_build_ui()
	var startup_message: String = _load_state()
	channel_check.set_pressed_no_signal(state.channel == LauncherConfig.CHANNEL_DEV)
	close_check.set_pressed_no_signal(state.close_on_launch)
	shortcut_check.set_pressed_no_signal(state.desktop_shortcut)
	shortcut_check.visible = shortcuts_supported()
	_refresh_view()
	if startup_message.is_empty() and shortcuts_supported() and state.desktop_shortcut:
		startup_message = LauncherShortcut.refresh(_shortcut_dir(), _shortcut_exec())
	if not startup_message.is_empty():
		_set_status(startup_message, LauncherTheme.TEXT_ERROR, "circle-x")
	if auto_check_on_ready:
		check_updates()
	elif startup_message.is_empty():
		_set_status("Click Check for updates.", LauncherTheme.TEXT_MUTED, "download")


## Loads state.json; if it lost the installed versions, rebuilds them from versions/ instead of
## treating them as stale. Returns a user-facing note when something had to be repaired.
func _load_state() -> String:
	var path: String = _installer.state_path()
	state = LauncherState.load_from(path)
	var message: String = ""
	if state.load_failed and DirAccess.copy_absolute(path, path + ".corrupted") != OK:
		push_warning("Could not keep a copy of the corrupted state: %s" % path)
	var changed: bool = _installer.recover_state(state)
	if state.load_failed or changed:
		if state.current != null:
			message = "Launcher settings were damaged and have been rebuilt from the installed versions."
		else:
			message = "Launcher settings were damaged and have been reset."
		if state.save_to(path) != OK:
			message = "Could not save launcher settings."
	_installer.clean_temp_dirs()
	return message


func _exit_tree() -> void:
	if _installer != null:
		_installer.cancel()

# --- Actions --------------------------------------------------------------------------------


func check_updates() -> void:
	if _busy:
		return
	_set_busy(true)
	_set_status("Checking for updates…", LauncherTheme.TEXT_MUTED, "download")
	var response: HttpResponse = await _installer.http().get_url(
		LauncherConfig.RELEASES_API_URL,
		LauncherConfig.ACCEPT_API,
	)
	var list: ReleaseList = LauncherLogic.releases_from_response(
		response,
		Time.get_unix_time_from_system(),
	)
	_set_busy(false)
	if not list.error.is_empty():
		show_check_error(list.error)
		return
	apply_releases(list.releases, true)


## Shows a failed update check; the installed version stays launchable.
func show_check_error(message: String) -> void:
	_checked = false
	_releases.clear()
	latest = null
	latest_meta = null
	_refresh_view()
	_set_status(message, LauncherTheme.TEXT_ERROR, "circle-x")


func apply_releases(releases: Array[ReleaseInfo], fetch_meta: bool) -> void:
	_releases = releases
	_checked = true
	_select_latest(fetch_meta)


func apply_latest_meta(meta: ReleaseMeta) -> void:
	latest_meta = meta
	_refresh_view()


func _select_latest(fetch_meta: bool) -> void:
	latest = LauncherLogic.select_latest(_releases, state.channel)
	latest_meta = null
	_refresh_view()
	if latest == null:
		_set_status(
			"No versions are available in this channel yet.",
			LauncherTheme.TEXT_MUTED,
			"download",
		)
		return
	var action: LauncherLogic.InstallAction = LauncherLogic.install_action(state.current, latest)
	if (
		action == LauncherLogic.InstallAction.REINSTALL
		or action == LauncherLogic.InstallAction.NEWER_INSTALLED
	):
		_set_status("You have the latest version.", LauncherTheme.TEXT_OK, "check")
	else:
		_set_status("Version %s is available." % latest.tag, LauncherTheme.TEXT_PRIMARY, "download")
	if fetch_meta:
		var wanted: ReleaseInfo = latest
		_set_busy(true)
		var meta: ReleaseMeta = await _installer.fetch_meta(wanted)
		_set_busy(false)
		if wanted == latest:
			apply_latest_meta(meta)


func install_latest() -> void:
	if _busy or latest == null or install_button.disabled:
		return
	_set_busy(true)
	progress_bar.value = 0.0
	progress_bar.visible = true
	var outcome: InstallOutcome = await _installer.install(latest, state)
	progress_bar.visible = false
	_set_busy(false)
	if not outcome.ok:
		_set_status(outcome.error, LauncherTheme.TEXT_ERROR, "circle-x")
		_refresh_view()
		return
	latest_meta = outcome.meta
	_refresh_view()
	var shortcut_error: String = sync_shortcut()
	if not shortcut_error.is_empty():
		_set_status(
			"Version %s installed. %s" % [outcome.entry.display_name(), shortcut_error],
			LauncherTheme.TEXT_ERROR,
			"circle-x",
		)
		return
	_set_status(
		"Version %s installed. Ready to launch." % outcome.entry.display_name(),
		LauncherTheme.TEXT_OK,
		"check",
	)


## Installs or updates the application-menu entry when it is enabled and a version is installed.
## Returns "" or a user-facing error.
func sync_shortcut() -> String:
	if not shortcuts_supported() or not state.desktop_shortcut or state.current == null:
		return ""
	return LauncherShortcut.install(_shortcut_dir(), _shortcut_exec())


## The menu entry needs Linux, a data directory and the launcher's own binary as Exec target (a
## launcher started from the Godot editor has none).
func shortcuts_supported() -> bool:
	return (
		_installer.platform == LauncherConfig.PLATFORM_LINUX
		and not _shortcut_dir().is_empty() and not _shortcut_exec().is_empty()
	)


func _shortcut_dir() -> String:
	if not shortcut_data_dir.is_empty():
		return shortcut_data_dir
	return LauncherShortcut.default_data_home()


func _shortcut_exec() -> String:
	if not shortcut_exec_path.is_empty():
		return shortcut_exec_path
	return OS.get_executable_path() if OS.has_feature("template") else ""


func rollback() -> void:
	if _busy or not state.rollback():
		return
	if state.save_to(_installer.state_path()) != OK:
		_set_status("Could not save launcher settings.", LauncherTheme.TEXT_ERROR, "circle-x")
	else:
		_set_status(
			"Current version: %s." % state.current.display_name(),
			LauncherTheme.TEXT_OK,
			"check",
		)
	_refresh_view()


func launch() -> void:
	if _busy:
		return
	var entry: InstalledVersion = state.current
	var version_dir: String = ""
	if entry != null:
		version_dir = ProjectSettings.globalize_path(_installer.version_dir(entry.tag))
	var command: LaunchCommand = LauncherLogic.build_launch_command(entry, version_dir)
	if not command.error.is_empty():
		_set_status(command.error, LauncherTheme.TEXT_ERROR, "circle-x")
		return
	var pid: int = OS.create_process(command.path, command.args)
	if pid <= 0:
		_set_status("Could not start the editor.", LauncherTheme.TEXT_ERROR, "circle-x")
		return
	_set_status("Editor %s started." % entry.display_name(), LauncherTheme.TEXT_OK, "check")
	if state.close_on_launch:
		get_tree().quit()

# --- View -----------------------------------------------------------------------------------


func _refresh_view() -> void:
	if state.current == null:
		installed_label.text = "Not installed"
		installed_label.add_theme_color_override("font_color", LauncherTheme.TEXT_MUTED)
	else:
		var mode: String = (
			"quick update (PCK)" if state.current.kind == LauncherConfig.KIND_PCK else "full build"
		)
		installed_label.text = "%s · %s" % [state.current.display_name(), mode]
		installed_label.add_theme_color_override("font_color", LauncherTheme.TEXT_PRIMARY)

	if latest == null:
		latest_label.text = "—" if _checked else "Unknown"
		latest_label.add_theme_color_override("font_color", LauncherTheme.TEXT_MUTED)
		_notes_header.text = "What's new"
		notes_view.text = ""
	else:
		var suffix: String = " · dev build" if latest.prerelease else " · stable"
		latest_label.text = "%s%s" % [latest.tag, suffix]
		latest_label.add_theme_color_override("font_color", LauncherTheme.TEXT_PRIMARY)
		_notes_header.text = "What's new in %s" % latest.tag
		var notes: String = LauncherLogic.markdown_to_bbcode(latest.body)
		notes_view.text = notes if not notes.is_empty() else NO_NOTES_TEXT

	var has_update_notice: bool = LauncherLogic.is_launcher_update_available(latest_meta)
	launcher_notice.visible = has_update_notice
	if has_update_notice:
		var asset: String = latest_meta.launcher_asset(_installer.platform)
		var file_hint: String = " (file %s)" % asset if not asset.is_empty() else ""
		launcher_notice_label.text = (
			"Launcher %s is available (you have %s). Download it from the release page%s."
			% [latest_meta.launcher_version, LauncherConfig.LAUNCHER_VERSION, file_hint]
		)

	_install_action = LauncherLogic.install_action(state.current, latest)
	_refresh_status_tag()
	install_button.text = LauncherLogic.install_button_text(
		_install_action,
		latest.tag if latest != null else "",
	)
	install_button.theme_type_variation = (
		LauncherTheme.VAR_ACCENT_OUTLINE
		if _install_action == LauncherLogic.InstallAction.UPDATE
		else &""
	)
	rollback_button.visible = state.can_rollback()
	rollback_button.text = LauncherLogic.rollback_button_text(state)
	_update_buttons()


func _refresh_status_tag() -> void:
	if latest == null:
		_status_tag.visible = false
		return
	if (
		_install_action == LauncherLogic.InstallAction.REINSTALL
		or _install_action == LauncherLogic.InstallAction.NEWER_INSTALLED
	):
		_status_tag_label.text = "Up to date"
		_status_tag_label.add_theme_color_override("font_color", LauncherTheme.TEXT_OK)
		_status_tag.add_theme_stylebox_override(
			"panel",
			LauncherTheme.make_flat_box(
				LauncherTheme.SURFACE_RAISED,
				LauncherTheme.TEXT_OK,
				1,
				LauncherTheme.RADIUS_CARD,
				8,
				2,
			),
		)
		_status_tag.visible = true
	elif (
		_install_action == LauncherLogic.InstallAction.UPDATE
		or _install_action == LauncherLogic.InstallAction.INSTALL
	):
		_status_tag_label.text = "Update available" if state.current != null else "Ready to install"
		_status_tag_label.add_theme_color_override("font_color", LauncherTheme.ACCENT)
		_status_tag.add_theme_stylebox_override(
			"panel",
			LauncherTheme.make_flat_box(
				LauncherTheme.SURFACE_RAISED,
				LauncherTheme.ACCENT,
				1,
				LauncherTheme.RADIUS_CARD,
				8,
				2,
			),
		)
		_status_tag.visible = true
	else:
		_status_tag.visible = false


func _update_buttons() -> void:
	launch_button.disabled = _busy or state.current == null
	install_button.disabled = (
		_busy or _install_action == LauncherLogic.InstallAction.NONE
		or _install_action == LauncherLogic.InstallAction.NEWER_INSTALLED
	)
	rollback_button.disabled = _busy
	refresh_button.disabled = _busy
	channel_check.disabled = _busy


func _set_busy(value: bool) -> void:
	_busy = value
	_update_buttons()


func _set_status(text: String, color: Color, icon_name: String = "download") -> void:
	status_label.text = text
	status_label.add_theme_color_override("font_color", color)
	if _status_icon != null:
		_status_icon.texture = LauncherTheme.icon(icon_name)
		_status_icon.modulate = color

# --- Signals --------------------------------------------------------------------------------


func _on_progress_changed(fraction: float, text: String) -> void:
	progress_bar.value = fraction * 100.0
	_set_status(text, LauncherTheme.TEXT_PRIMARY, "download")


func _on_channel_toggled(pressed: bool) -> void:
	state.channel = LauncherConfig.CHANNEL_DEV if pressed else LauncherConfig.CHANNEL_STABLE
	_save_settings()
	if _checked:
		_select_latest(true)


func _on_close_toggled(pressed: bool) -> void:
	state.close_on_launch = pressed
	_save_settings()


func _on_shortcut_toggled(pressed: bool) -> void:
	state.desktop_shortcut = pressed
	if state.save_to(_installer.state_path()) != OK:
		_set_status("Could not save launcher settings.", LauncherTheme.TEXT_ERROR, "circle-x")
		return
	if not pressed:
		var remove_error: String = LauncherShortcut.remove(_shortcut_dir())
		if remove_error.is_empty():
			_set_status("Removed from the application menu.", LauncherTheme.TEXT_OK, "check")
		else:
			_set_status(remove_error, LauncherTheme.TEXT_ERROR, "circle-x")
		return
	if state.current == null:
		_set_status(
			"The shortcut will be added after the editor is installed.",
			LauncherTheme.TEXT_MUTED,
			"download",
		)
		return
	var install_error: String = sync_shortcut()
	if install_error.is_empty():
		_set_status("Added to the application menu.", LauncherTheme.TEXT_OK, "check")
	else:
		_set_status(install_error, LauncherTheme.TEXT_ERROR, "circle-x")


func _on_open_releases_page() -> void:
	var url: String = (
		latest.html_url
		if latest != null and not latest.html_url.is_empty()
		else LauncherConfig.RELEASES_PAGE_URL
	)
	if OS.shell_open(url) != OK:
		_set_status("Open manually: %s" % url, LauncherTheme.TEXT_PRIMARY, "download")


func _save_settings() -> void:
	if state.save_to(_installer.state_path()) != OK:
		_set_status("Could not save launcher settings.", LauncherTheme.TEXT_ERROR, "circle-x")

# --- Window & Construction ------------------------------------------------------------------


static func _is_headless() -> bool:
	return DisplayServer.get_name() == "headless"


func _emulate_headless_viewport() -> void:
	var root_win: Window = get_tree().root
	if root_win.content_scale_mode != Window.CONTENT_SCALE_MODE_DISABLED:
		return
	root_win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root_win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	root_win.content_scale_size = HEADLESS_SIZE


func _apply_window_settings() -> void:
	var win: Window = get_window()
	win.min_size = WINDOW_MIN_SIZE
	win.content_scale_factor = maxf(1.0, DisplayServer.screen_get_scale(win.current_screen))


func _build_ui() -> void:
	var background: ColorRect = ColorRect.new()
	background.color = LauncherTheme.BG_DARK
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var root_col: VBoxContainer = VBoxContainer.new()
	root_col.name = "Root"
	root_col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_col.add_theme_constant_override("separation", 0)
	add_child(root_col)

	_build_header(root_col)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_col.add_child(scroll)

	var margin: MarginContainer = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	scroll.add_child(margin)

	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(column)

	_build_info_card(column)

	_notes_header = Label.new()
	_notes_header.name = "NotesHeader"
	_notes_header.text = "What's new"
	_notes_header.uppercase = true
	_notes_header.theme_type_variation = LauncherTheme.VAR_SECTION_HEADER
	column.add_child(_notes_header)

	var notes_card: PanelContainer = PanelContainer.new()
	notes_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	notes_card.add_theme_stylebox_override(
		"panel",
		LauncherTheme.make_flat_box(
			LauncherTheme.BG_CARD,
			LauncherTheme.BORDER_SUBTLE,
			1,
			LauncherTheme.RADIUS_CARD,
			16,
			12,
		),
	)
	column.add_child(notes_card)

	notes_view = RichTextLabel.new()
	notes_view.name = "NotesView"
	notes_view.bbcode_enabled = true
	notes_view.selection_enabled = true
	notes_view.focus_mode = Control.FOCUS_NONE
	notes_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	notes_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	notes_view.custom_minimum_size = Vector2(0.0, 110.0)
	notes_card.add_child(notes_view)

	_build_launcher_notice(column)
	_build_status_row(column)
	_build_footer(root_col)


func _build_header(parent: VBoxContainer) -> void:
	var header: PanelContainer = PanelContainer.new()
	header.name = "Header"
	header.custom_minimum_size = Vector2(0.0, float(LauncherTheme.HEADER_H))
	var header_sb: StyleBoxFlat = LauncherTheme.make_flat_box(
		LauncherTheme.BG_PANEL,
		Color.TRANSPARENT,
		0,
		0,
		20,
		10,
	)
	header_sb.border_color = LauncherTheme.BORDER_SUBTLE
	header_sb.border_width_bottom = 1
	header.add_theme_stylebox_override("panel", header_sb)
	parent.add_child(header)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	header.add_child(row)

	var app_icon: TextureRect = TextureRect.new()
	app_icon.name = "AppIcon"
	app_icon.texture = LauncherTheme.app_icon()
	app_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	app_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	app_icon.custom_minimum_size = Vector2(36.0, 36.0)
	app_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(app_icon)

	var title_box: VBoxContainer = VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	title_box.add_theme_constant_override("separation", 1)
	row.add_child(title_box)

	var title: Label = Label.new()
	title.text = "Eva Creator"
	title.add_theme_font_override("font", LauncherTheme.bold_font())
	title.add_theme_font_size_override("font_size", LauncherTheme.FONT_SIZE_TITLE)
	title_box.add_child(title)

	var subtitle: Label = Label.new()
	subtitle.text = "Launcher %s" % LauncherConfig.LAUNCHER_VERSION
	subtitle.add_theme_font_override("font", LauncherTheme.mono_font())
	subtitle.add_theme_font_size_override("font_size", LauncherTheme.FONT_SIZE_SMALL)
	subtitle.add_theme_color_override("font_color", LauncherTheme.TEXT_MUTED)
	title_box.add_child(subtitle)

	var brand_row: HBoxContainer = HBoxContainer.new()
	brand_row.name = "BrandAnchor"
	brand_row.add_theme_constant_override("separation", 6)
	brand_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(brand_row)

	var brand_mark: TextureRect = TextureRect.new()
	brand_mark.name = "CastboltMark"
	brand_mark.texture = load(LauncherTheme.CASTBOLT_MARK_PATH) as Texture2D
	brand_mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	brand_mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	brand_mark.custom_minimum_size = Vector2(18.0, 18.0)
	brand_mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	brand_row.add_child(brand_mark)

	var brand_wordmark: Label = Label.new()
	brand_wordmark.name = "CastboltWordmark"
	brand_wordmark.text = "CASTBOLT"
	brand_wordmark.add_theme_font_override("font", LauncherTheme.brand_font())
	brand_wordmark.add_theme_font_size_override("font_size", 12)
	brand_wordmark.add_theme_color_override("font_color", LauncherTheme.TEXT_PRIMARY)
	brand_wordmark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	brand_row.add_child(brand_wordmark)

	refresh_button = Button.new()
	refresh_button.name = "RefreshButton"
	refresh_button.text = ""
	refresh_button.icon = LauncherTheme.icon("refresh-cw")
	refresh_button.tooltip_text = "Check for updates"
	refresh_button.theme_type_variation = LauncherTheme.VAR_TOOL_BUTTON
	refresh_button.focus_mode = Control.FOCUS_NONE
	refresh_button.shortcut = _key(KEY_F5)
	refresh_button.shortcut_in_tooltip = true
	refresh_button.shortcut_feedback = false
	refresh_button.custom_minimum_size = Vector2(
		float(LauncherTheme.ICON_BTN),
		float(LauncherTheme.ICON_BTN),
	)
	refresh_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var _cr: int = refresh_button.pressed.connect(check_updates)
	row.add_child(refresh_button)


func _build_info_card(parent: VBoxContainer) -> void:
	var card: PanelContainer = PanelContainer.new()
	card.name = "InfoCard"
	card.add_theme_stylebox_override(
		"panel",
		LauncherTheme.make_flat_box(
			LauncherTheme.BG_CARD,
			LauncherTheme.BORDER_SUBTLE,
			1,
			LauncherTheme.RADIUS_CARD,
			16,
			10,
		),
	)
	parent.add_child(card)

	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 10)
	card.add_child(rows)

	var row1: HBoxContainer = _make_kv_row(rows, "Installed")
	installed_label = _add_label(row1, "InstalledLabel")
	installed_label.add_theme_font_override("font", LauncherTheme.mono_font())
	installed_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	rows.add_child(HSeparator.new())

	var row2: HBoxContainer = _make_kv_row(rows, "Latest")
	latest_label = _add_label(row2, "LatestLabel")
	latest_label.add_theme_font_override("font", LauncherTheme.mono_font())
	latest_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_tag = PanelContainer.new()
	_status_tag.name = "StatusTag"
	_status_tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_status_tag.visible = false
	_status_tag_label = Label.new()
	_status_tag_label.name = "StatusTagLabel"
	_status_tag_label.add_theme_font_override("font", LauncherTheme.mono_font())
	_status_tag_label.add_theme_font_size_override("font_size", LauncherTheme.FONT_SIZE_CAPS)
	_status_tag.add_child(_status_tag_label)
	row2.add_child(_status_tag)

	rows.add_child(HSeparator.new())

	var row3: HBoxContainer = _make_kv_row(rows, "Channel")
	channel_check = CheckButton.new()
	channel_check.name = "ChannelCheck"
	channel_check.text = "Include dev builds"
	channel_check.focus_mode = Control.FOCUS_NONE
	var _c1: int = channel_check.toggled.connect(_on_channel_toggled)
	row3.add_child(channel_check)


func _make_kv_row(parent: VBoxContainer, key_text: String) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var key_lbl: Label = Label.new()
	key_lbl.text = key_text
	key_lbl.custom_minimum_size = Vector2(92.0, 0.0)
	key_lbl.add_theme_color_override("font_color", LauncherTheme.TEXT_MUTED)
	row.add_child(key_lbl)
	parent.add_child(row)
	return row


func _build_launcher_notice(parent: VBoxContainer) -> void:
	launcher_notice = PanelContainer.new()
	launcher_notice.name = "LauncherNotice"
	launcher_notice.visible = false
	launcher_notice.add_theme_stylebox_override(
		"panel",
		LauncherTheme.make_flat_box(
			LauncherTheme.BG_NOTICE,
			LauncherTheme.TEXT_WARN,
			1,
			LauncherTheme.RADIUS_CARD,
			12,
			8,
		),
	)
	parent.add_child(launcher_notice)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	launcher_notice.add_child(row)

	var notice_icon: TextureRect = TextureRect.new()
	notice_icon.name = "LauncherNoticeIcon"
	notice_icon.texture = LauncherTheme.icon("download")
	notice_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	notice_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	notice_icon.custom_minimum_size = Vector2(
		float(LauncherTheme.ICON_SIZE),
		float(LauncherTheme.ICON_SIZE),
	)
	notice_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	notice_icon.modulate = LauncherTheme.TEXT_WARN
	row.add_child(notice_icon)

	launcher_notice_label = _add_label(row, "LauncherNoticeLabel")
	launcher_notice_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	launcher_notice_label.add_theme_color_override("font_color", LauncherTheme.TEXT_WARN)
	var notice_button: Button = _add_button(row, "OpenReleasesButton", "Open release page")
	notice_button.custom_minimum_size = Vector2(0.0, 34.0)
	var _c2: int = notice_button.pressed.connect(_on_open_releases_page)


func _build_status_row(parent: VBoxContainer) -> void:
	var status_box: VBoxContainer = VBoxContainer.new()
	status_box.add_theme_constant_override("separation", 6)
	parent.add_child(status_box)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	status_box.add_child(row)

	_status_icon = TextureRect.new()
	_status_icon.name = "StatusIcon"
	_status_icon.texture = LauncherTheme.icon("download")
	_status_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_status_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_status_icon.custom_minimum_size = Vector2(
		float(LauncherTheme.ICON_SIZE),
		float(LauncherTheme.ICON_SIZE),
	)
	_status_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_status_icon)

	status_label = _add_label(row, "StatusLabel")
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	progress_bar = ProgressBar.new()
	progress_bar.name = "ProgressBar"
	progress_bar.show_percentage = false
	progress_bar.custom_minimum_size = Vector2(0.0, 6.0)
	progress_bar.visible = false
	status_box.add_child(progress_bar)


func _build_footer(parent: VBoxContainer) -> void:
	var footer: PanelContainer = PanelContainer.new()
	footer.name = "Footer"
	var footer_sb: StyleBoxFlat = LauncherTheme.make_flat_box(
		LauncherTheme.BG_PANEL,
		Color.TRANSPARENT,
		0,
		0,
		20,
		14,
	)
	footer_sb.border_color = LauncherTheme.BORDER_SUBTLE
	footer_sb.border_width_top = 1
	footer.add_theme_stylebox_override("panel", footer_sb)
	parent.add_child(footer)

	var footer_col: VBoxContainer = VBoxContainer.new()
	footer_col.add_theme_constant_override("separation", 10)
	footer.add_child(footer_col)

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 16)
	footer_col.add_child(top_row)

	var buttons: HFlowContainer = HFlowContainer.new()
	buttons.name = "Buttons"
	buttons.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_theme_constant_override("h_separation", 10)
	buttons.add_theme_constant_override("v_separation", 8)
	top_row.add_child(buttons)

	launch_button = _add_button(buttons, "LaunchButton", "Launch")
	launch_button.icon = LauncherTheme.icon("play")
	launch_button.theme_type_variation = LauncherTheme.VAR_PRIMARY_BUTTON
	var _c3: int = launch_button.pressed.connect(launch)

	install_button = _add_button(buttons, "InstallButton", "Install")
	install_button.icon = LauncherTheme.icon("download")
	var _c4: int = install_button.pressed.connect(install_latest)

	rollback_button = _add_button(buttons, "RollbackButton", "Roll back")
	rollback_button.icon = LauncherTheme.icon("history")
	rollback_button.theme_type_variation = LauncherTheme.VAR_GHOST_BUTTON
	var _c5: int = rollback_button.pressed.connect(rollback)

	var checks: HFlowContainer = HFlowContainer.new()
	checks.name = "FooterOptions"
	checks.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	checks.add_theme_constant_override("h_separation", 14)
	checks.add_theme_constant_override("v_separation", 4)
	top_row.add_child(checks)

	close_check = CheckBox.new()
	close_check.name = "CloseCheck"
	close_check.text = "Close after launch"
	close_check.tooltip_text = "Close the launcher after starting the editor"
	close_check.focus_mode = Control.FOCUS_NONE
	var _c7: int = close_check.toggled.connect(_on_close_toggled)
	checks.add_child(close_check)

	shortcut_check = CheckBox.new()
	shortcut_check.name = "ShortcutCheck"
	shortcut_check.text = "App menu shortcut"
	shortcut_check.tooltip_text = "Add Eva Creator to the application menu (Linux)"
	shortcut_check.focus_mode = Control.FOCUS_NONE
	var _c8: int = shortcut_check.toggled.connect(_on_shortcut_toggled)
	checks.add_child(shortcut_check)


func _add_label(parent: Control, node_name: String) -> Label:
	var label: Label = Label.new()
	label.name = node_name
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label


func _add_button(parent: Control, node_name: String, text: String) -> Button:
	var button: Button = Button.new()
	button.name = node_name
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0.0, float(LauncherTheme.BUTTON_H))
	parent.add_child(button)
	return button


static func _key(keycode: Key) -> Shortcut:
	var ev: InputEventKey = InputEventKey.new()
	ev.keycode = keycode
	var sc: Shortcut = Shortcut.new()
	sc.events = [ev]
	return sc
