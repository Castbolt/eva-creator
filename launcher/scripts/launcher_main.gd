class_name LauncherMain
extends Control
## Launcher window: shows installed/latest versions, installs updates, rolls back, launches the editor.
## Layout and footer hierarchy follow UI spec §12 and the scenario matrix in §0.8.

## What the status row shows. Idle informational messages keep `status_label.text` but are hidden:
## the status tag already carries them (UI spec §12 "Idle status").
enum StatusKind {
	HIDDEN,
	INFO,
	SUCCESS,
	ERROR,
	OFFLINE,
	PROGRESS,
}

const NO_NOTES_TEXT: String = "No release notes."
const NOTES_UNCHECKED_TEXT: String = "Release notes appear after the update check."
const NOTES_UNAVAILABLE_TEXT: String = "Release notes are unavailable."
const CHECK_FAILED_TITLE: String = "Could not check for updates"
const CANCELLED_TEXT: String = "Download cancelled. The installed version was not changed."
const ROLLBACK_SCOPE_TEXT: String = "Only the installed app build changes; your project files are not touched. You can update again at any time."
const ROLLBACK_COMPAT_TEXT: String = "Projects saved by a newer version may not open in an older one."
const HEADLESS_SIZE: Vector2i = Vector2i(960, 640)
const WINDOW_MIN_SIZE: Vector2i = Vector2i(720, 520)
const NOTES_MAX_H: float = 240.0
const KEY_COLUMN_W: float = 96.0
const ROW_H: float = 40.0
const STRIPE_W: float = 3.0
const TAG_ICON: int = 12
const HEADER_ICON_LOGICAL: int = 32
const ROLLBACK_DIALOG_SIZE: Vector2i = Vector2i(480, 160)
## Hard cap for the rollback dialog height; the real height follows the wrapped text.
const ROLLBACK_DIALOG_MAX_H: int = 400
## Minimum gap between the rollback dialog and the launcher window edge.
const ROLLBACK_DIALOG_MARGIN: int = 24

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
var installed_detail_label: Label = null
var latest_label: Label = null
var latest_detail_label: Label = null
var channel_check: CheckButton = null
var channel_state_label: Label = null
var notes_header: Label = null
var notes_version_label: Label = null
var notes_card: PanelContainer = null
var notes_scroll: ScrollContainer = null
var notes_view: RichTextLabel = null
var notes_placeholder: Label = null
var launcher_notice: PanelContainer = null
var launcher_notice_label: Label = null
var launcher_notice_hint: Label = null
var status_row: PanelContainer = null
var status_title_label: Label = null
var status_label: Label = null
var status_percent_label: Label = null
var progress_bar: ProgressBar = null
var launch_button: Button = null
var install_button: Button = null
var cancel_button: Button = null
var retry_button: Button = null
var rollback_button: Button = null
var refresh_button: Button = null
var close_check: CheckBox = null
var shortcut_check: CheckBox = null
var rollback_dialog: ConfirmationDialog = null
var _rollback_fit: LauncherDialogFit = null
var _rollback_chrome: LauncherDialogChrome = null
var rollback_dialog_summary: Label = null
var rollback_dialog_note: Label = null
var footer: PanelContainer = null
var scenario: LauncherLogic.Scenario = LauncherLogic.Scenario.IDLE
var footer_plan: LauncherFooterPlan = null
var status_kind: StatusKind = StatusKind.HIDDEN

var _status_icon: TextureRect = null
var _status_stripe: ColorRect = null
var _status_tag: PanelContainer = null
var _status_tag_icon: TextureRect = null
var _status_tag_label: Label = null
var _buttons: HFlowContainer = null
var _modal_shade: ColorRect = null
var _installer: LauncherInstaller = null
var _releases: Array[ReleaseInfo] = []
var _busy: bool = false
var _downloading: bool = false
var _cancel_requested: bool = false
var _check_failure: LauncherLogic.CheckFailure = LauncherLogic.CheckFailure.NONE
var _install_action: LauncherLogic.InstallAction = LauncherLogic.InstallAction.NONE
var _checked: bool = false
var _focused_scenario: int = -1


func _ready() -> void:
	if _is_headless():
		_emulate_headless_viewport()
	else:
		_apply_window_settings()
	# Toggle / checkbox bitmaps are drawn at the window content scale (QA Pass 4 B-02).
	theme = LauncherTheme.build_theme(_ui_scale())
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
		_set_status(startup_message, StatusKind.ERROR)
	if auto_check_on_ready:
		check_updates()
	elif startup_message.is_empty():
		_set_status("Click Check for updates.", StatusKind.HIDDEN)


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
	_set_status("Checking for updates…", StatusKind.INFO, "", "refresh-cw")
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


## Shows a failed update check; the installed version stays launchable. Nothing about the latest
## release is shown afterwards: the launcher has no confirmed data for it (no cached claims).
func show_check_error(message: String) -> void:
	_checked = false
	_releases.clear()
	latest = null
	latest_meta = null
	_check_failure = LauncherLogic.check_failure_kind(message)
	_refresh_view()
	if _check_failure == LauncherLogic.CheckFailure.OFFLINE:
		_set_status(message, StatusKind.OFFLINE)
	else:
		_set_status(message, StatusKind.ERROR, CHECK_FAILED_TITLE)


func apply_releases(releases: Array[ReleaseInfo], fetch_meta: bool) -> void:
	_releases = releases
	_checked = true
	_check_failure = LauncherLogic.CheckFailure.NONE
	_select_latest(fetch_meta)


func apply_latest_meta(meta: ReleaseMeta) -> void:
	latest_meta = meta
	_refresh_view()


func _select_latest(fetch_meta: bool) -> void:
	latest = LauncherLogic.select_latest(_releases, state.channel)
	latest_meta = null
	_refresh_view()
	if latest == null:
		_set_status("No versions are available in this channel yet.", StatusKind.INFO)
		return
	var action: LauncherLogic.InstallAction = LauncherLogic.install_action(state.current, latest)
	if (
		action == LauncherLogic.InstallAction.REINSTALL
		or action == LauncherLogic.InstallAction.NEWER_INSTALLED
	):
		_set_status("You have the latest version.", StatusKind.HIDDEN)
	else:
		_set_status("Version %s is available." % latest.tag, StatusKind.HIDDEN)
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
	var target: ReleaseInfo = latest
	_cancel_requested = false
	_downloading = true
	_set_busy(true)
	progress_bar.value = 0.0
	_set_status("Preparing download of %s…" % target.tag, StatusKind.PROGRESS)
	_refresh_view()
	var outcome: InstallOutcome = await _installer.install(target, state)
	_downloading = false
	_set_busy(false)
	var cancelled: bool = _cancel_requested
	_cancel_requested = false
	if not outcome.ok:
		_refresh_view()
		if cancelled:
			_set_status(CANCELLED_TEXT, StatusKind.INFO, "", "x")
		else:
			_set_status(outcome.error, StatusKind.ERROR, "Could not install %s" % target.tag)
		return
	latest_meta = outcome.meta
	_refresh_view()
	var shortcut_error: String = sync_shortcut()
	if not shortcut_error.is_empty():
		_set_status(
			"Version %s installed. %s" % [outcome.entry.display_name(), shortcut_error],
			StatusKind.ERROR,
		)
		return
	_set_status(
		"Version %s installed. Ready to launch." % outcome.entry.display_name(),
		StatusKind.SUCCESS,
	)


## Aborts the running download. The installer only changes the state after a verified download,
## so the installed version stays as it was.
func cancel_install() -> void:
	if not _downloading:
		return
	_cancel_requested = true
	_installer.cancel()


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


## Opens the rollback confirmation (14h). Focus starts on Cancel so that Enter right after opening
## never changes the version; Esc cancels.
func request_rollback() -> void:
	if _busy or not state.can_rollback():
		return
	var verb_text: String = LauncherLogic.rollback_button_text(state)
	rollback_dialog.title = "%s?" % verb_text
	rollback_dialog_summary.text = (
		"%s will be replaced by %s." % [state.current.display_name(), state.previous.display_name()]
	)
	var older: bool = LauncherLogic.compare_versions(state.previous.tag, state.current.tag) < 0
	rollback_dialog_note.text = (
		"%s %s" % [ROLLBACK_SCOPE_TEXT, ROLLBACK_COMPAT_TEXT] if older else ROLLBACK_SCOPE_TEXT
	)
	rollback_dialog.ok_button_text = "Roll back" if older else "Return"
	rollback_dialog.popup_centered(ROLLBACK_DIALOG_SIZE)
	rollback_dialog.get_cancel_button().grab_focus.call_deferred()
	fit_rollback_dialog()


## Refits the open rollback dialog to its content at the fixed width and re-centres it.
## LauncherDialogFit also does this whenever the wrapped labels re-shape or the window resizes.
func fit_rollback_dialog() -> void:
	if rollback_dialog.visible and _rollback_fit != null:
		_rollback_fit.refit(true)


func rollback() -> void:
	if _busy or not state.rollback():
		return
	if state.save_to(_installer.state_path()) != OK:
		_set_status("Could not save launcher settings.", StatusKind.ERROR)
	else:
		_set_status("Current version: %s." % state.current.display_name(), StatusKind.SUCCESS)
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
		_set_status(command.error, StatusKind.ERROR, "Could not start the editor")
		return
	var pid: int = OS.create_process(command.path, command.args)
	if pid <= 0:
		_set_status("Could not start the editor.", StatusKind.ERROR)
		return
	_set_status("Editor %s started." % entry.display_name(), StatusKind.SUCCESS)
	if state.close_on_launch:
		get_tree().quit()

# --- View -----------------------------------------------------------------------------------


func _refresh_view() -> void:
	if state.current == null:
		installed_label.text = "Not installed"
		installed_label.add_theme_color_override("font_color", LauncherTheme.TEXT_MUTED)
		installed_detail_label.text = ""
	else:
		installed_label.text = state.current.display_name()
		installed_label.add_theme_color_override("font_color", LauncherTheme.TEXT_PRIMARY)
		installed_detail_label.text = (
			"quick update (PCK)" if state.current.kind == LauncherConfig.KIND_PCK else "full build"
		)

	if latest == null:
		latest_label.text = "—" if _checked else "Unknown"
		latest_label.add_theme_color_override("font_color", LauncherTheme.TEXT_MUTED)
		latest_detail_label.text = ""
		notes_version_label.text = ""
		notes_version_label.visible = false
		notes_view.text = ""
		notes_card.visible = false
		notes_placeholder.visible = true
		notes_placeholder.text = (
			NOTES_UNAVAILABLE_TEXT
			if _check_failure != LauncherLogic.CheckFailure.NONE or _checked
			else NOTES_UNCHECKED_TEXT
		)
	else:
		latest_label.text = latest.tag
		latest_label.add_theme_color_override("font_color", LauncherTheme.TEXT_PRIMARY)
		latest_detail_label.text = "dev build" if latest.prerelease else "stable"
		notes_version_label.text = latest.tag
		notes_version_label.visible = true
		var notes: String = LauncherLogic.markdown_to_bbcode(latest.body)
		notes_view.text = notes if not notes.is_empty() else NO_NOTES_TEXT
		notes_card.visible = true
		notes_placeholder.visible = false
	_update_notes_height.call_deferred()

	var has_update_notice: bool = LauncherLogic.is_launcher_update_available(latest_meta)
	launcher_notice.visible = has_update_notice
	if has_update_notice:
		var asset: String = latest_meta.launcher_asset(_installer.platform)
		launcher_notice_label.text = "Launcher %s is available" % latest_meta.launcher_version
		launcher_notice_hint.text = "(you have %s)" % LauncherConfig.LAUNCHER_VERSION
		launcher_notice.tooltip_text = (
			"Download it from the release page (file %s)." % asset
			if not asset.is_empty()
			else "Download it from the release page."
		)

	_install_action = LauncherLogic.install_action(state.current, latest)
	scenario = LauncherLogic.launcher_scenario(
		_install_action,
		latest,
		_latest_install_kind(),
		_downloading,
		_check_failure,
	)
	footer_plan = LauncherLogic.footer_plan(scenario)
	_refresh_status_tag()
	install_button.text = LauncherLogic.install_label(
		scenario,
		_install_action,
		latest.tag if latest != null else "",
	)
	launch_button.text = LauncherLogic.launch_button_text(state)
	rollback_button.text = LauncherLogic.rollback_button_text(state)
	_apply_footer_plan()
	_update_buttons()
	_focus_plan_action()


func _latest_install_kind() -> String:
	if latest_meta == null:
		return ""
	return LauncherLogic.choose_install_kind(latest_meta, _installer.engine_version)


## Shows the footer actions of the current plan in hierarchy order: Primary, scenario second
## action, then tertiary Ghost actions (roll back, reinstall) that stay available.
func _apply_footer_plan() -> void:
	var action_install: LauncherFooterPlan.Action = LauncherFooterPlan.Action.INSTALL
	var downloading: bool = scenario == LauncherLogic.Scenario.DOWNLOADING
	launch_button.visible = true
	install_button.visible = (
		footer_plan.primary == action_install or footer_plan.secondary == action_install
		or (
			scenario == LauncherLogic.Scenario.UP_TO_DATE
			and _install_action == LauncherLogic.InstallAction.REINSTALL
		)
	)
	cancel_button.visible = downloading
	retry_button.visible = footer_plan.secondary == LauncherFooterPlan.Action.RETRY
	rollback_button.visible = state.can_rollback() and not downloading
	var ordered: Array[Button] = []
	ordered.append(_button_for(footer_plan.primary))
	if footer_plan.secondary != LauncherFooterPlan.Action.NONE:
		ordered.append(_button_for(footer_plan.secondary))
	for extra: Button in [
		install_button,
		rollback_button,
		launch_button,
		retry_button,
		cancel_button,
	]:
		if not ordered.has(extra):
			ordered.append(extra)
	for index: int in range(ordered.size()):
		var button: Button = ordered[index]
		_buttons.move_child(button, index)
		button.theme_type_variation = _variation_for(footer_plan.style_of(_action_of(button)))


func _button_for(action: LauncherFooterPlan.Action) -> Button:
	match action:
		LauncherFooterPlan.Action.INSTALL:
			return install_button
		LauncherFooterPlan.Action.CANCEL:
			return cancel_button
		LauncherFooterPlan.Action.RETRY:
			return retry_button
		LauncherFooterPlan.Action.ROLLBACK:
			return rollback_button
		_:
			return launch_button


func _action_of(button: Button) -> LauncherFooterPlan.Action:
	if button == install_button:
		return LauncherFooterPlan.Action.INSTALL
	if button == cancel_button:
		return LauncherFooterPlan.Action.CANCEL
	if button == retry_button:
		return LauncherFooterPlan.Action.RETRY
	if button == rollback_button:
		return LauncherFooterPlan.Action.ROLLBACK
	return LauncherFooterPlan.Action.LAUNCH


static func _variation_for(style: LauncherFooterPlan.Style) -> StringName:
	match style:
		LauncherFooterPlan.Style.PRIMARY:
			return LauncherTheme.VAR_PRIMARY_BUTTON
		LauncherFooterPlan.Style.GHOST:
			return LauncherTheme.VAR_GHOST_BUTTON
		_:
			return &""


## Moves keyboard focus to the plan's focus action when the scenario changes, so Enter triggers
## the Primary (or Cancel while downloading). Falls back to the second action when the target is
## disabled (for example Launch with nothing installed).
func _focus_plan_action() -> void:
	if _focused_scenario == scenario or not is_inside_tree():
		return
	if rollback_dialog != null and rollback_dialog.visible:
		return
	var candidates: Array[Button] = [
		_button_for(footer_plan.focus),
		_button_for(footer_plan.primary),
	]
	if footer_plan.secondary != LauncherFooterPlan.Action.NONE:
		candidates.append(_button_for(footer_plan.secondary))
	for button: Button in candidates:
		if button.visible and not button.disabled and button.is_inside_tree():
			button.grab_focus()
			_focused_scenario = scenario
			return


func _refresh_status_tag() -> void:
	if latest == null:
		_status_tag.visible = false
		return
	var tag_color: Color = LauncherTheme.TEXT_INFO
	var tag_icon: String = "download"
	if scenario == LauncherLogic.Scenario.UP_TO_DATE:
		_status_tag_label.text = "Up to date"
		tag_color = LauncherTheme.TEXT_OK
		tag_icon = "check"
	elif (
		scenario == LauncherLogic.Scenario.QUICK_UPDATE
		or scenario == LauncherLogic.Scenario.FULL_UPDATE
		or scenario == LauncherLogic.Scenario.DOWNLOADING
	):
		_status_tag_label.text = "Update available"
	elif scenario == LauncherLogic.Scenario.FIRST_INSTALL:
		_status_tag_label.text = "Ready to install"
	else:
		_status_tag.visible = false
		return
	_status_tag_label.add_theme_color_override("font_color", tag_color)
	_status_tag_icon.texture = LauncherTheme.icon_sized(tag_icon, TAG_ICON)
	_status_tag_icon.modulate = tag_color
	_status_tag.add_theme_stylebox_override(
		"panel",
		LauncherTheme.make_flat_box(
			Color.TRANSPARENT,
			tag_color,
			1,
			LauncherTheme.RADIUS_CARD,
			8,
			1,
		),
	)
	_status_tag.visible = true


func _update_buttons() -> void:
	launch_button.disabled = _busy or state.current == null
	install_button.disabled = (
		_busy or _install_action == LauncherLogic.InstallAction.NONE
		or _install_action == LauncherLogic.InstallAction.NEWER_INSTALLED
	)
	cancel_button.disabled = not _downloading
	retry_button.disabled = _busy
	rollback_button.disabled = _busy
	refresh_button.disabled = _busy
	channel_check.disabled = _busy
	_refresh_channel_state()


func _refresh_channel_state() -> void:
	channel_state_label.text = "On" if channel_check.button_pressed else "Off"
	var color: Color = LauncherTheme.TEXT_MUTED
	if channel_check.disabled:
		color = LauncherTheme.TEXT_FAINT
	elif channel_check.button_pressed:
		color = LauncherTheme.TEXT_PRIMARY
	channel_state_label.add_theme_color_override("font_color", color)


func _set_busy(value: bool) -> void:
	_busy = value
	_update_buttons()


## Sets the status message (tests read `status_label.text`) and restyles the status row:
## hidden for idle messages, a card for progress, errors (C2: ivory text, error icon and border)
## and offline (info stripe, `wifi-off`, no claims about cached data).
func _set_status(
	text: String,
	kind: StatusKind,
	title: String = "",
	icon_name: String = "",
) -> void:
	status_label.text = text
	status_kind = kind
	status_row.visible = kind != StatusKind.HIDDEN
	status_title_label.text = title
	status_title_label.visible = not title.is_empty()
	status_label.add_theme_color_override(
		"font_color",
		LauncherTheme.TEXT_MUTED if not title.is_empty() else LauncherTheme.TEXT_PRIMARY,
	)
	status_label.add_theme_font_size_override(
		"font_size",
		LauncherTheme.FONT_LABEL if not title.is_empty() else LauncherTheme.FONT_BODY,
	)
	_status_stripe.visible = kind == StatusKind.OFFLINE
	progress_bar.visible = kind == StatusKind.PROGRESS
	status_percent_label.visible = kind == StatusKind.PROGRESS
	var icon_color: Color = LauncherTheme.ICON_NORMAL
	var default_icon: String = "info"
	var panel: StyleBox = LauncherTheme.make_empty_box(0, 0)
	match kind:
		StatusKind.SUCCESS:
			icon_color = LauncherTheme.TEXT_OK
			default_icon = "check"
		StatusKind.ERROR:
			icon_color = LauncherTheme.TEXT_ERROR
			default_icon = "circle-x"
			panel = LauncherTheme.make_flat_box(
				LauncherTheme.SURFACE,
				LauncherTheme.TEXT_ERROR,
				1,
				LauncherTheme.RADIUS_CARD,
				LauncherTheme.SP_16,
				10,
			)
		StatusKind.OFFLINE:
			icon_color = LauncherTheme.TEXT_INFO
			default_icon = "wifi-off"
			var offline_box: StyleBoxFlat = LauncherTheme.make_flat_box(
				LauncherTheme.SURFACE,
				LauncherTheme.BORDER_SUBTLE,
				1,
				LauncherTheme.RADIUS_CARD,
				LauncherTheme.SP_16,
				10,
			)
			offline_box.content_margin_left = 0.0
			panel = offline_box
		StatusKind.PROGRESS:
			default_icon = "download"
			panel = LauncherTheme.make_flat_box(
				LauncherTheme.BG_BASE,
				LauncherTheme.BORDER_SUBTLE,
				1,
				LauncherTheme.RADIUS_CARD,
				LauncherTheme.SP_16,
				12,
			)
	status_row.add_theme_stylebox_override("panel", panel)
	_status_icon.visible = kind != StatusKind.PROGRESS
	_status_icon.texture = LauncherTheme.icon(
		icon_name if not icon_name.is_empty() else default_icon
	)
	_status_icon.modulate = icon_color


func _update_notes_height() -> void:
	if notes_view == null or notes_scroll == null:
		return
	var content_h: float = notes_view.get_combined_minimum_size().y
	notes_scroll.custom_minimum_size = Vector2(0.0, minf(content_h, NOTES_MAX_H))

# --- Signals --------------------------------------------------------------------------------


func _on_progress_changed(fraction: float, text: String) -> void:
	progress_bar.value = fraction * 100.0
	status_percent_label.text = "%d %%" % roundi(fraction * 100.0)
	_set_status(text, StatusKind.PROGRESS)


func _on_channel_toggled(pressed: bool) -> void:
	state.channel = LauncherConfig.CHANNEL_DEV if pressed else LauncherConfig.CHANNEL_STABLE
	_refresh_channel_state()
	_save_settings()
	if _checked:
		_select_latest(true)


func _on_close_toggled(pressed: bool) -> void:
	state.close_on_launch = pressed
	_save_settings()


func _on_shortcut_toggled(pressed: bool) -> void:
	state.desktop_shortcut = pressed
	if state.save_to(_installer.state_path()) != OK:
		_set_status("Could not save launcher settings.", StatusKind.ERROR)
		return
	if not pressed:
		var remove_error: String = LauncherShortcut.remove(_shortcut_dir())
		if remove_error.is_empty():
			_set_status("Removed from the application menu.", StatusKind.SUCCESS)
		else:
			_set_status(remove_error, StatusKind.ERROR)
		return
	if state.current == null:
		_set_status("The shortcut will be added after the editor is installed.", StatusKind.INFO)
		return
	var install_error: String = sync_shortcut()
	if install_error.is_empty():
		_set_status("Added to the application menu.", StatusKind.SUCCESS)
	else:
		_set_status(install_error, StatusKind.ERROR)


func _on_open_releases_page() -> void:
	var url: String = (
		latest.html_url
		if latest != null and not latest.html_url.is_empty()
		else LauncherConfig.RELEASES_PAGE_URL
	)
	if OS.shell_open(url) != OK:
		_set_status("Open manually: %s" % url, StatusKind.INFO)


func _on_rollback_dialog_visibility() -> void:
	_modal_shade.visible = rollback_dialog.visible


func _save_settings() -> void:
	if state.save_to(_installer.state_path()) != OK:
		_set_status("Could not save launcher settings.", StatusKind.ERROR)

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
	background.name = "Background"
	background.color = LauncherTheme.SURFACE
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
	margin.name = "Body"
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", LauncherTheme.SP_24)
	margin.add_theme_constant_override("margin_right", LauncherTheme.SP_24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	scroll.add_child(margin)

	var column: VBoxContainer = VBoxContainer.new()
	column.name = "Column"
	column.add_theme_constant_override("separation", LauncherTheme.SP_16)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_child(column)

	_build_info_card(column)
	_build_launcher_notice(column)
	_build_status_row(column)
	_build_notes(column)
	_build_footer(root_col)
	_build_rollback_dialog()


func _build_header(parent: VBoxContainer) -> void:
	var header: PanelContainer = PanelContainer.new()
	header.name = "Header"
	header.custom_minimum_size = Vector2(0.0, float(LauncherTheme.HEADER_H))
	var header_sb: StyleBoxFlat = LauncherTheme.make_flat_box(
		LauncherTheme.SURFACE_RAISED,
		Color.TRANSPARENT,
		0,
		0,
		LauncherTheme.SP_24,
		0,
	)
	header_sb.border_color = LauncherTheme.BG_DEEP
	header_sb.border_width_bottom = 1
	header.add_theme_stylebox_override("panel", header_sb)
	parent.add_child(header)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", LauncherTheme.SP_12)
	header.add_child(row)

	var app_icon: TextureRect = TextureRect.new()
	app_icon.name = "AppIcon"
	app_icon.texture = LauncherTheme.app_icon_for(HEADER_ICON_LOGICAL, _ui_scale())
	app_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	app_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	app_icon.custom_minimum_size = Vector2(float(HEADER_ICON_LOGICAL), float(HEADER_ICON_LOGICAL))
	app_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(app_icon)

	var title_box: VBoxContainer = VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	title_box.add_theme_constant_override("separation", 0)
	row.add_child(title_box)

	var title: Label = Label.new()
	title.text = "Eva Creator"
	title.add_theme_font_override("font", LauncherTheme.bold_font())
	title.add_theme_font_size_override("font_size", LauncherTheme.FONT_SECTION)
	title_box.add_child(title)

	var subtitle: Label = Label.new()
	subtitle.text = "Launcher %s" % LauncherConfig.LAUNCHER_VERSION
	subtitle.add_theme_font_override("font", LauncherTheme.mono_font())
	subtitle.add_theme_font_size_override("font_size", LauncherTheme.FONT_CAPS)
	subtitle.add_theme_color_override("font_color", LauncherTheme.TEXT_MUTED)
	title_box.add_child(subtitle)

	var brand_row: HBoxContainer = HBoxContainer.new()
	brand_row.name = "BrandAnchor"
	brand_row.add_theme_constant_override("separation", LauncherTheme.SP_8)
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
	brand_wordmark.add_theme_font_size_override("font_size", LauncherTheme.FONT_LABEL)
	brand_wordmark.add_theme_color_override("font_color", LauncherTheme.TEXT_PRIMARY)
	brand_wordmark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	brand_row.add_child(brand_wordmark)

	var divider: ColorRect = ColorRect.new()
	divider.name = "HeaderDivider"
	divider.color = LauncherTheme.BORDER_SUBTLE
	divider.custom_minimum_size = Vector2(1.0, float(LauncherTheme.SP_24))
	divider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(divider)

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
			LauncherTheme.BG_BASE,
			LauncherTheme.BORDER_SUBTLE,
			1,
			LauncherTheme.RADIUS_CARD,
			0,
			0,
		),
	)
	parent.add_child(card)

	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 0)
	card.add_child(rows)

	var row1: HBoxContainer = _make_kv_row(rows, "Installed")
	installed_label = _add_value_label(row1, "InstalledLabel")
	installed_detail_label = _add_detail_label(row1, "InstalledDetailLabel")

	rows.add_child(HSeparator.new())

	var row2: HBoxContainer = _make_kv_row(rows, "Latest")
	latest_label = _add_value_label(row2, "LatestLabel")
	latest_detail_label = _add_detail_label(row2, "LatestDetailLabel")
	_status_tag = PanelContainer.new()
	_status_tag.name = "StatusTag"
	_status_tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_status_tag.custom_minimum_size = Vector2(0.0, 20.0)
	_status_tag.visible = false
	row2.add_child(_status_tag)
	var tag_row: HBoxContainer = HBoxContainer.new()
	tag_row.add_theme_constant_override("separation", 6)
	_status_tag.add_child(tag_row)
	_status_tag_icon = TextureRect.new()
	_status_tag_icon.name = "StatusTagIcon"
	_status_tag_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_status_tag_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tag_row.add_child(_status_tag_icon)
	_status_tag_label = Label.new()
	_status_tag_label.name = "StatusTagLabel"
	_status_tag_label.uppercase = true
	_status_tag_label.add_theme_font_override("font", LauncherTheme.caps_font())
	_status_tag_label.add_theme_font_size_override("font_size", LauncherTheme.FONT_SIZE_CAPS)
	tag_row.add_child(_status_tag_label)

	rows.add_child(HSeparator.new())

	var row3: HBoxContainer = _make_kv_row(rows, "Channel")
	row3.add_theme_constant_override("separation", LauncherTheme.SP_12)
	channel_check = CheckButton.new()
	channel_check.name = "ChannelCheck"
	channel_check.text = ""
	channel_check.tooltip_text = "Include dev builds"
	channel_check.focus_mode = Control.FOCUS_ALL
	channel_check.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	LauncherTheme.enable_toggle_hover(channel_check)
	var _c1: int = channel_check.toggled.connect(_on_channel_toggled)
	row3.add_child(channel_check)
	var channel_label: Label = Label.new()
	channel_label.name = "ChannelLabel"
	channel_label.text = "Include dev builds"
	row3.add_child(channel_label)
	channel_state_label = Label.new()
	channel_state_label.name = "ChannelStateLabel"
	channel_state_label.add_theme_font_override("font", LauncherTheme.mono_font())
	channel_state_label.add_theme_font_size_override("font_size", LauncherTheme.FONT_DATA)
	row3.add_child(channel_state_label)


func _make_kv_row(parent: VBoxContainer, key_text: String) -> HBoxContainer:
	var pad: MarginContainer = MarginContainer.new()
	pad.custom_minimum_size = Vector2(0.0, ROW_H)
	pad.add_theme_constant_override("margin_left", LauncherTheme.SP_16)
	pad.add_theme_constant_override("margin_right", LauncherTheme.SP_16)
	parent.add_child(pad)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", LauncherTheme.SP_12)
	pad.add_child(row)
	var key_lbl: Label = Label.new()
	key_lbl.text = key_text
	key_lbl.custom_minimum_size = Vector2(KEY_COLUMN_W - LauncherTheme.SP_12, 0.0)
	key_lbl.add_theme_font_size_override("font_size", LauncherTheme.FONT_LABEL)
	key_lbl.add_theme_color_override("font_color", LauncherTheme.TEXT_MUTED)
	key_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(key_lbl)
	return row


func _add_value_label(row: HBoxContainer, node_name: String) -> Label:
	var label: Label = Label.new()
	label.name = node_name
	label.add_theme_font_override("font", LauncherTheme.mono_font())
	label.add_theme_font_size_override("font_size", LauncherTheme.FONT_BODY)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	return label


func _add_detail_label(row: HBoxContainer, node_name: String) -> Label:
	var label: Label = Label.new()
	label.name = node_name
	label.add_theme_font_size_override("font_size", LauncherTheme.FONT_LABEL)
	label.add_theme_color_override("font_color", LauncherTheme.TEXT_MUTED)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(label)
	return label


## Notice card shell: surface fill, subtle border and an optional 3 px stripe on the left edge.
func _make_stripe_row(panel: PanelContainer, stripe_color: Color) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", LauncherTheme.SP_12)
	panel.add_child(row)
	var stripe: ColorRect = ColorRect.new()
	stripe.name = "Stripe"
	stripe.color = stripe_color
	stripe.custom_minimum_size = Vector2(STRIPE_W, 0.0)
	stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(stripe)
	return row


func _make_icon(node_name: String, icon_name: String, color: Color) -> TextureRect:
	var tex: TextureRect = TextureRect.new()
	tex.name = node_name
	tex.texture = LauncherTheme.icon(icon_name)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex.custom_minimum_size = Vector2(
		float(LauncherTheme.ICON_SIZE),
		float(LauncherTheme.ICON_SIZE),
	)
	tex.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tex.modulate = color
	return tex


func _build_launcher_notice(parent: VBoxContainer) -> void:
	launcher_notice = PanelContainer.new()
	launcher_notice.name = "LauncherNotice"
	launcher_notice.visible = false
	var notice_box: StyleBoxFlat = LauncherTheme.make_flat_box(
		LauncherTheme.SURFACE,
		LauncherTheme.BORDER_SUBTLE,
		1,
		LauncherTheme.RADIUS_CARD,
		LauncherTheme.SP_8,
		LauncherTheme.SP_4,
	)
	notice_box.content_margin_left = 0.0
	notice_box.content_margin_top = 0.0
	notice_box.content_margin_bottom = 0.0
	launcher_notice.add_theme_stylebox_override("panel", notice_box)
	launcher_notice.custom_minimum_size = Vector2(0.0, ROW_H)
	parent.add_child(launcher_notice)

	var row: HBoxContainer = _make_stripe_row(launcher_notice, LauncherTheme.TEXT_INFO)
	row.add_child(_make_icon("LauncherNoticeIcon", "info", LauncherTheme.TEXT_INFO))

	var texts: HBoxContainer = HBoxContainer.new()
	texts.add_theme_constant_override("separation", 6)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	launcher_notice_label = Label.new()
	launcher_notice_label.name = "LauncherNoticeLabel"
	launcher_notice_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	texts.add_child(launcher_notice_label)
	launcher_notice_hint = Label.new()
	launcher_notice_hint.name = "LauncherNoticeHint"
	launcher_notice_hint.add_theme_color_override("font_color", LauncherTheme.TEXT_MUTED)
	launcher_notice_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	texts.add_child(launcher_notice_hint)

	var notice_button: Button = _add_button(row, "OpenReleasesButton", "Release page")
	notice_button.icon = LauncherTheme.icon("external-link")
	notice_button.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	notice_button.theme_type_variation = LauncherTheme.VAR_LINK_BUTTON
	LauncherTheme.underline_on_hover(notice_button)
	notice_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var _c2: int = notice_button.pressed.connect(_on_open_releases_page)


func _build_status_row(parent: VBoxContainer) -> void:
	status_row = PanelContainer.new()
	status_row.name = "StatusRow"
	status_row.visible = false
	parent.add_child(status_row)

	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", LauncherTheme.SP_8)
	status_row.add_child(col)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", LauncherTheme.SP_12)
	col.add_child(row)

	_status_stripe = ColorRect.new()
	_status_stripe.name = "StatusStripe"
	_status_stripe.color = LauncherTheme.TEXT_INFO
	_status_stripe.custom_minimum_size = Vector2(STRIPE_W, 0.0)
	_status_stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_stripe.visible = false
	row.add_child(_status_stripe)

	_status_icon = _make_icon("StatusIcon", "info", LauncherTheme.ICON_NORMAL)
	row.add_child(_status_icon)

	var texts: VBoxContainer = VBoxContainer.new()
	texts.add_theme_constant_override("separation", 2)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(texts)

	status_title_label = Label.new()
	status_title_label.name = "StatusTitle"
	status_title_label.visible = false
	texts.add_child(status_title_label)

	status_label = _add_label(texts, "StatusLabel")
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	status_percent_label = Label.new()
	status_percent_label.name = "StatusPercent"
	status_percent_label.visible = false
	status_percent_label.add_theme_font_override("font", LauncherTheme.mono_font())
	status_percent_label.add_theme_font_size_override("font_size", LauncherTheme.FONT_DATA)
	status_percent_label.add_theme_color_override("font_color", LauncherTheme.TEXT_MUTED)
	status_percent_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(status_percent_label)

	progress_bar = ProgressBar.new()
	progress_bar.name = "ProgressBar"
	progress_bar.show_percentage = false
	progress_bar.custom_minimum_size = Vector2(0.0, float(LauncherTheme.SP_4))
	progress_bar.visible = false
	col.add_child(progress_bar)


func _build_notes(parent: VBoxContainer) -> void:
	var header_row: HBoxContainer = HBoxContainer.new()
	header_row.name = "NotesHeaderRow"
	header_row.add_theme_constant_override("separation", LauncherTheme.SP_8)
	parent.add_child(header_row)

	notes_header = Label.new()
	notes_header.name = "NotesHeader"
	notes_header.text = "What's new"
	notes_header.uppercase = true
	notes_header.theme_type_variation = LauncherTheme.VAR_SECTION_HEADER
	header_row.add_child(notes_header)

	notes_version_label = Label.new()
	notes_version_label.name = "NotesVersion"
	notes_version_label.visible = false
	notes_version_label.add_theme_font_override("font", LauncherTheme.mono_font())
	notes_version_label.add_theme_font_size_override("font_size", LauncherTheme.FONT_CAPS)
	notes_version_label.add_theme_color_override("font_color", LauncherTheme.TEXT_PRIMARY)
	header_row.add_child(notes_version_label)

	notes_placeholder = Label.new()
	notes_placeholder.name = "NotesPlaceholder"
	notes_placeholder.text = NOTES_UNCHECKED_TEXT
	notes_placeholder.add_theme_color_override("font_color", LauncherTheme.TEXT_MUTED)
	parent.add_child(notes_placeholder)

	notes_card = PanelContainer.new()
	notes_card.name = "NotesCard"
	notes_card.size_flags_vertical = Control.SIZE_FILL
	notes_card.add_theme_stylebox_override(
		"panel",
		LauncherTheme.make_flat_box(
			LauncherTheme.BG_BASE,
			LauncherTheme.BORDER_SUBTLE,
			1,
			LauncherTheme.RADIUS_CARD,
			LauncherTheme.SP_16,
			LauncherTheme.SP_12,
		),
	)
	parent.add_child(notes_card)

	notes_scroll = ScrollContainer.new()
	notes_scroll.name = "NotesScroll"
	notes_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	notes_scroll.size_flags_vertical = Control.SIZE_FILL
	notes_card.add_child(notes_scroll)

	notes_view = RichTextLabel.new()
	notes_view.name = "NotesView"
	notes_view.bbcode_enabled = true
	notes_view.selection_enabled = true
	notes_view.fit_content = true
	notes_view.scroll_active = false
	notes_view.focus_mode = Control.FOCUS_NONE
	notes_view.size_flags_vertical = Control.SIZE_FILL
	notes_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var _cn: int = notes_view.resized.connect(_update_notes_height)
	var _cf: int = notes_view.finished.connect(_update_notes_height)
	notes_scroll.add_child(notes_view)


func _build_footer(parent: VBoxContainer) -> void:
	footer = PanelContainer.new()
	footer.name = "Footer"
	footer.custom_minimum_size = Vector2(0.0, float(LauncherTheme.HEADER_H))
	var footer_sb: StyleBoxFlat = LauncherTheme.make_flat_box(
		LauncherTheme.BG_FOOTER,
		Color.TRANSPARENT,
		0,
		0,
		LauncherTheme.SP_24,
		LauncherTheme.SP_16,
	)
	footer_sb.border_color = LauncherTheme.BG_DEEP
	footer_sb.border_width_top = 1
	footer.add_theme_stylebox_override("panel", footer_sb)
	parent.add_child(footer)

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.add_theme_constant_override("separation", LauncherTheme.SP_16)
	footer.add_child(top_row)

	_buttons = HFlowContainer.new()
	_buttons.name = "Buttons"
	_buttons.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_buttons.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_buttons.add_theme_constant_override("h_separation", LauncherTheme.SP_8)
	_buttons.add_theme_constant_override("v_separation", LauncherTheme.SP_8)
	top_row.add_child(_buttons)

	launch_button = _add_button(_buttons, "LaunchButton", "Launch")
	launch_button.icon = LauncherTheme.icon("play")
	launch_button.theme_type_variation = LauncherTheme.VAR_PRIMARY_BUTTON
	var _c3: int = launch_button.pressed.connect(launch)

	install_button = _add_button(_buttons, "InstallButton", "Install")
	install_button.icon = LauncherTheme.icon("download")
	var _c4: int = install_button.pressed.connect(install_latest)

	cancel_button = _add_button(_buttons, "CancelButton", "Cancel download")
	cancel_button.icon = LauncherTheme.icon("x")
	cancel_button.visible = false
	var _c6: int = cancel_button.pressed.connect(cancel_install)

	retry_button = _add_button(_buttons, "RetryButton", "Retry")
	retry_button.icon = LauncherTheme.icon("refresh-cw")
	retry_button.visible = false
	var _c9: int = retry_button.pressed.connect(check_updates)

	rollback_button = _add_button(_buttons, "RollbackButton", "Roll back")
	rollback_button.icon = LauncherTheme.icon("history")
	rollback_button.theme_type_variation = LauncherTheme.VAR_GHOST_BUTTON
	var _c5: int = rollback_button.pressed.connect(request_rollback)

	var checks: HFlowContainer = HFlowContainer.new()
	checks.name = "FooterOptions"
	checks.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	checks.add_theme_constant_override("h_separation", LauncherTheme.SP_16)
	checks.add_theme_constant_override("v_separation", LauncherTheme.SP_4)
	top_row.add_child(checks)

	close_check = CheckBox.new()
	close_check.name = "CloseCheck"
	close_check.text = "Close after launch"
	close_check.tooltip_text = "Close the launcher after starting the editor"
	close_check.focus_mode = Control.FOCUS_ALL
	LauncherTheme.enable_toggle_hover(close_check)
	var _c7: int = close_check.toggled.connect(_on_close_toggled)
	checks.add_child(close_check)

	shortcut_check = CheckBox.new()
	shortcut_check.name = "ShortcutCheck"
	shortcut_check.text = "App menu shortcut"
	shortcut_check.tooltip_text = "Add Eva Creator to the application menu (Linux)"
	shortcut_check.focus_mode = Control.FOCUS_ALL
	LauncherTheme.enable_toggle_hover(shortcut_check)
	var _c8: int = shortcut_check.toggled.connect(_on_shortcut_toggled)
	checks.add_child(shortcut_check)


func _build_rollback_dialog() -> void:
	_modal_shade = ColorRect.new()
	_modal_shade.name = "ModalShade"
	_modal_shade.color = Color(LauncherTheme.BG_DEEP, 0.6)
	_modal_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_shade.visible = false
	add_child(_modal_shade)

	rollback_dialog = ConfirmationDialog.new()
	rollback_dialog.name = "RollbackDialog"
	rollback_dialog.theme = theme
	rollback_dialog.exclusive = true
	rollback_dialog.ok_button_text = "Roll back"
	rollback_dialog.cancel_button_text = "Cancel"
	add_child(rollback_dialog)

	# The body scrolls when the window is too short for it (spec §15.1: capped body scrolls).
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = "RollbackScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rollback_dialog.add_child(scroll)
	var pad: MarginContainer = MarginContainer.new()
	pad.name = "RollbackPad"
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		pad.add_theme_constant_override(side, LauncherDialogChrome.BODY_PAD)
	scroll.add_child(pad)
	var body: VBoxContainer = VBoxContainer.new()
	body.name = "RollbackBody"
	body.add_theme_constant_override("separation", LauncherTheme.SP_8)
	pad.add_child(body)
	rollback_dialog_summary = _add_label(body, "RollbackSummary")
	rollback_dialog_note = _add_label(body, "RollbackNote")
	rollback_dialog_note.add_theme_color_override("font_color", LauncherTheme.TEXT_MUTED)

	var ok: Button = rollback_dialog.get_ok_button()
	ok.theme_type_variation = LauncherTheme.VAR_PRIMARY_BUTTON
	ok.icon = LauncherTheme.icon("history")
	ok.focus_mode = Control.FOCUS_ALL
	ok.custom_minimum_size = Vector2(0.0, float(LauncherTheme.CONTROL_H))
	var cancel: Button = rollback_dialog.get_cancel_button()
	cancel.theme_type_variation = LauncherTheme.VAR_GHOST_BUTTON
	cancel.focus_mode = Control.FOCUS_ALL
	cancel.custom_minimum_size = Vector2(0.0, float(LauncherTheme.CONTROL_H))
	var _cc: int = rollback_dialog.confirmed.connect(rollback)
	var _cv: int = rollback_dialog.visibility_changed.connect(_on_rollback_dialog_visibility)
	# Spec §15.1: shared chrome; Cancel has the initial focus and Enter activates the focused button.
	_rollback_chrome = LauncherDialogChrome.attach(
		rollback_dialog,
		LauncherDialogChrome.BODY_PAD,
		scroll,
	)
	_rollback_chrome.initial_focus = cancel
	_rollback_chrome.enter_activates_primary = false
	# Wrapped labels shaped before their first layout report hundreds of px of height; the rule
	# caps the dialog from the first frame and refits it to the content (QA Pass 4 14h, B-01).
	_rollback_fit = LauncherDialogFit.attach(
		rollback_dialog,
		ROLLBACK_DIALOG_SIZE.x,
		LauncherDialogFit.Mode.FIT_CONTENT,
		scroll,
		ROLLBACK_DIALOG_MAX_H,
	)
	_rollback_fit.margin = ROLLBACK_DIALOG_MARGIN


func _ui_scale() -> float:
	if _is_headless() or not is_inside_tree():
		return 1.0
	return maxf(1.0, get_window().content_scale_factor)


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
	button.focus_mode = Control.FOCUS_ALL
	button.custom_minimum_size = Vector2(0.0, float(LauncherTheme.CONTROL_H))
	parent.add_child(button)
	return button


static func _key(keycode: Key) -> Shortcut:
	var ev: InputEventKey = InputEventKey.new()
	ev.keycode = keycode
	var sc: Shortcut = Shortcut.new()
	sc.events = [ev]
	return sc
