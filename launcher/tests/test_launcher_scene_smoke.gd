extends SceneTree
## Headless smoke test of the launcher scene (no network: auto check disabled, fixtures injected).

const SCENE_PATH: String = "res://scenes/launcher_main.tscn"

var _passed: int = 0
var _failures: Array[String] = []
var _fixtures: String = "res://tests/fixtures"
var _tmp: String = ""
var _finished: bool = false


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--fixtures="):
			_fixtures = arg.trim_prefix("--fixtures=")
	_tmp = "user://launcher_smoke_test_%d" % Time.get_ticks_usec()
	_run()


func _run() -> void:
	await process_frame
	_expect(LauncherFs.ensure_dir(_tmp), "temp dir created")
	var packed: PackedScene = load(SCENE_PATH)
	_expect(packed != null, "scene loads")
	if packed != null:
		await _test_scene(packed)
		await _test_corrupted_state(packed)
		await _test_pass3_scenarios(packed)
	_expect(_finished, "scene suite ran to completion")
	_expect(LauncherFs.remove_tree(_tmp, "user://"), "temp dir removed")
	if _failures.is_empty():
		print("LAUNCHER SCENE SMOKE PASSED: %d checks OK, 0 failures." % _passed)
		quit(0)
	else:
		printerr("LAUNCHER SCENE SMOKE FAILED: %d passed, %d failed:" % [_passed, _failures.size()])
		for msg: String in _failures:
			printerr("  - %s" % msg)
		quit(1)


func _expect(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(label)


func _test_scene(packed: PackedScene) -> void:
	var main: LauncherMain = packed.instantiate() as LauncherMain
	_expect(main != null, "root is LauncherMain")
	if main == null:
		return
	main.auto_check_on_ready = false
	main.base_dir = _tmp
	var shortcut_home: String = ProjectSettings.globalize_path(_tmp.path_join("дом с пробелом"))
	main.shortcut_data_dir = shortcut_home.path_join(".local/share")
	main.shortcut_exec_path = shortcut_home.path_join("Eva Creator/eva-creator-launcher.x86_64")
	var leftover: String = _tmp.path_join("versions/.staging-v9.9.9")
	var stale: String = _tmp.path_join("versions/v0.0.1")
	_expect(
		LauncherFs.ensure_dir(leftover) and LauncherFs.ensure_dir(stale),
		"leftover dirs prepared",
	)
	root.add_child(main)
	await process_frame
	await process_frame

	_expect(main.state != null and main.state.current == null, "fresh state: nothing installed")
	_expect(
		not DirAccess.dir_exists_absolute(leftover),
		"interrupted install leftovers removed on start",
	)
	_expect(
		DirAccess.dir_exists_absolute(stale),
		"unknown version dir kept without a trusted state",
	)
	_expect(
		main.installed_label.text == "Not installed",
		"installed label: %s" % main.installed_label.text,
	)
	_expect(
		main.refresh_button.text == "" and main.refresh_button.icon != null
		and main.refresh_button.tooltip_text == "Check for updates",
		"v1.2.0: RefreshButton is icon-only with tooltip 'Check for updates'",
	)
	_expect(
		main.launch_button.text.begins_with("Launch") and main.launch_button.icon != null,
		"v1.2.0: LaunchButton has play icon and text 'Launch…'",
	)
	_expect(main.launch_button.disabled, "launch disabled without install")
	_expect(main.install_button.disabled, "install disabled before check")
	_expect(not main.rollback_button.visible, "rollback hidden without previous")
	_expect(not main.progress_bar.visible, "progress hidden when idle")
	_expect(
		main.shortcut_check.visible and main.shortcut_check.button_pressed,
		"shortcut option shown and enabled by default",
	)
	_expect(main.sync_shortcut().is_empty(), "shortcut: nothing to do without install")
	_expect(
		not LauncherShortcut.is_installed(main.shortcut_data_dir),
		"shortcut: not created before an install",
	)

	var releases_json: String = FileAccess.get_file_as_string(_fixtures.path_join("releases.json"))
	var releases: Array[ReleaseInfo] = LauncherLogic.parse_releases(releases_json).releases
	main.apply_releases(releases, false)
	_expect(main.latest != null and main.latest.tag == "v0.2.0", "stable latest shown")
	_expect(
		main.install_button.text == "Install v0.2.0",
		"install text: %s" % main.install_button.text,
	)
	_expect(not main.install_button.disabled, "install enabled after check")
	_expect(main.notes_view.text == "Лаунчер и быстрые обновления", "release notes shown")

	main.channel_check.button_pressed = true
	await process_frame
	_expect(main.state.channel == LauncherConfig.CHANNEL_DEV, "channel switched to dev")
	_expect(main.latest != null and main.latest.tag == "v0.3.0-dev.2", "dev latest shown")
	_expect(main.latest_detail_label.text.contains("dev build"), "dev release marked")
	var saved: LauncherState = LauncherState.load_from(_tmp.path_join(LauncherConfig.STATE_FILE))
	_expect(saved.channel == LauncherConfig.CHANNEL_DEV, "channel persisted")
	main.channel_check.button_pressed = false
	await process_frame

	main.apply_latest_meta(
		ReleaseMeta.parse(
			FileAccess.get_file_as_string(_fixtures.path_join("release_meta_new_engine.json"))
		)
	)
	_expect(main.launcher_notice.visible, "newer launcher notice visible")
	_expect(main.launcher_notice_label.text.contains("1.3.0"), "notice names new launcher version")
	main.apply_latest_meta(
		ReleaseMeta.parse(
			FileAccess.get_file_as_string(_fixtures.path_join("release_meta_v0.2.0.json"))
		)
	)
	_expect(not main.launcher_notice.visible, "notice hidden for same launcher version")

	var _r1: PackedStringArray = main.state.record_install(_entry("v0.1.1"))
	var _r2: PackedStringArray = main.state.record_install(_entry("v0.2.0"))
	main.apply_releases(releases, false)
	_expect(main.install_button.text == "Reinstall", "reinstall text for current version")
	_expect(
		main.rollback_button.visible and main.rollback_button.text == "Roll back to v0.1.1",
		"rollback button",
	)
	_expect(not main.launch_button.disabled, "launch enabled with install")
	main.rollback()
	_expect(main.state.current.tag == "v0.1.1", "rollback applied")
	_expect(main.install_button.text == "Update to v0.2.0", "update text after rollback")
	_expect(main.rollback_button.text == "Return to v0.2.0", "return to newer is labelled")

	var _r3: PackedStringArray = main.state.record_install(_entry("v0.3.0-dev.12"))
	main.apply_releases(releases, false)
	_expect(
		main.install_button.text == "Latest version installed",
		"no downgrade offered: %s" % main.install_button.text,
	)
	_expect(main.install_button.disabled, "install disabled when newer is installed")
	_expect(main.status_label.text == "You have the latest version.", "status for newer installed")
	main.channel_check.button_pressed = true
	await process_frame
	await process_frame
	var buttons: Control = main.find_child("Buttons", true, false) as Control
	var right_edge: float = 0.0
	for child: Node in buttons.get_children():
		var button: Control = child as Control
		if button.visible:
			right_edge = maxf(right_edge, button.get_global_rect().end.x)
	_expect(
		right_edge <= main.size.x,
		"buttons wrap with long tags (%.0f <= %.0f)" % [right_edge, main.size.x],
	)
	var window_height: int = ProjectSettings.get_setting("display/window/size/viewport_height", 0)
	_expect(
		window_height > 0 and window_height <= 680,
		"window height fits 1280x720 with a panel (%d)" % window_height,
	)
	_expect(
		main.find_child("Scroll", true, false) is ScrollContainer,
		"content scrolls when the window is small",
	)
	main.channel_check.button_pressed = false
	await process_frame

	main.launch()
	_expect(
		main.status_label.text.contains("missing"),
		"launch reports missing files: %s" % main.status_label.text,
	)
	_expect(main.get_tree() != null, "launcher still running after failed launch")

	main.show_check_error(LauncherLogic.OFFLINE_MESSAGE)
	_expect(main.status_label.text == LauncherLogic.OFFLINE_MESSAGE, "offline message shown")
	_expect(not main.launch_button.disabled, "offline: installed version still launchable")
	_expect(main.install_button.disabled, "offline: install disabled")

	main.close_check.button_pressed = false
	_expect(not LauncherState.load_from(_tmp.path_join(LauncherConfig.STATE_FILE)).close_on_launch, "close setting saved")
	await _test_shortcut_option(main)

	var focus_violations: Array[String] = []
	_check_focus(main, focus_violations)
	_expect(
		focus_violations.is_empty(),
		"Pass 3 focus: toolbar buttons FOCUS_NONE, dialog controls FOCUS_ALL: %s"
		% ", ".join(focus_violations),
	)
	var missing: Array[String] = []
	_check_glyphs(main, LauncherTheme.base_font(), missing)
	_expect(missing.is_empty(), "all glyphs in base_font: %s" % ", ".join(missing))

	_test_castbolt_theme(main)
	_test_release_link(main)
	_test_notes_heading_typography(main)

	main.queue_free()
	await process_frame
	_finished = true


func _test_castbolt_theme(main: LauncherMain) -> void:
	var base_f: Font = LauncherTheme.base_font()
	var bold_f: Font = LauncherTheme.bold_font()
	var mono_f: Font = LauncherTheme.mono_font()
	var brand_f: Font = LauncherTheme.brand_font()
	_expect(
		base_f != null and base_f != ThemeDB.fallback_font,
		"Castbolt launcher: base_font loads",
	)
	_expect(
		bold_f != null and bold_f != ThemeDB.fallback_font,
		"Castbolt launcher: bold_font loads",
	)
	_expect(
		mono_f != null and mono_f != ThemeDB.fallback_font,
		"Castbolt launcher: mono_font loads",
	)
	_expect(
		brand_f != null and brand_f != ThemeDB.fallback_font,
		"Castbolt launcher: brand_font loads",
	)
	_expect(LauncherTheme.ACCENT == Color("#709B91"), "Castbolt launcher: ACCENT #709B91")
	_expect(LauncherTheme.ACCENT_FILL == Color("#3F635B"), "Castbolt launcher: ACCENT_FILL #3F635B")
	_expect(LauncherTheme.BG_BASE == Color("#161614"), "Castbolt launcher: BG_BASE #161614")
	var built: Theme = LauncherTheme.build_theme()
	var yellow_hits: Array[String] = []
	var shadow_hits: Array[String] = []
	for type_name: String in built.get_stylebox_type_list():
		for sb_name: String in built.get_stylebox_list(type_name):
			var sb: StyleBox = built.get_stylebox(sb_name, type_name)
			if sb is StyleBoxFlat:
				var flat: StyleBoxFlat = sb as StyleBoxFlat
				if (
					flat.bg_color == LauncherTheme.BRAND_ACCENT
					or flat.border_color == LauncherTheme.BRAND_ACCENT
				):
					yellow_hits.append("%s.%s" % [type_name, sb_name])
				if flat.shadow_size > 0:
					shadow_hits.append("%s.%s" % [type_name, sb_name])
	for type_name: String in built.get_color_type_list():
		for col_name: String in built.get_color_list(type_name):
			if built.get_color(col_name, type_name) == LauncherTheme.BRAND_ACCENT:
				yellow_hits.append("%s.color.%s" % [type_name, col_name])
	_expect(yellow_hits.is_empty(), "Castbolt launcher: zero Safety Yellow in working theme")
	_expect(shadow_hits.is_empty(), "Castbolt launcher: zero drop shadows in working theme")
	# QA Pass 4 B-02: toggle / checkbox bitmaps follow the UI scale, layout size stays logical.
	for ui_scale: float in [1.0, 1.5, 2.0]:
		var scaled: Theme = LauncherTheme.build_theme(ui_scale)
		var tog: Texture2D = scaled.get_icon("unchecked", "CheckButton")
		var tog_hover: Texture2D = scaled.get_icon(LauncherTheme.ICON_CHECKED_HOVER, "CheckButton")
		var box: Texture2D = scaled.get_icon("checked", "CheckBox")
		var want: Vector2i = Vector2i(roundi(36.0 * ui_scale), roundi(20.0 * ui_scale))
		var box_px: int = roundi(16.0 * ui_scale)
		_expect(
			tog.get_image().get_size() == want and tog.get_size() == Vector2(36, 20)
			and tog_hover.get_image().get_size() == want
			and box.get_image().get_size() == Vector2i(box_px, box_px)
			and box.get_size() == Vector2(16, 16),
			"B-02 launcher: toggle %s / checkbox %d px bitmaps at UI scale %.1f"
			% [want, box_px, ui_scale],
		)

	# Pass 3 Step 4 mirrored theme & icon checks
	_expect(
		LauncherTheme.BG_FOOTER == LauncherTheme.BG_BASE
		and LauncherTheme.BORDER_ON_RAISED == LauncherTheme.TEXT_FAINT
		and LauncherTheme.PRIMARY_HOVER_BORDER == LauncherTheme.ACCENT_HOVER
		and LauncherTheme.SCROLL_GRABBER == LauncherTheme.TEXT_FAINT
		and LauncherTheme.SCROLL_GRABBER_HOVER == LauncherTheme.TEXT_MUTED,
		"Pass 3 launcher: surface and contrast aliases synced with editor",
	)
	var p_hov: StyleBoxFlat = (
		built.get_stylebox("hover", LauncherTheme.VAR_PRIMARY_BUTTON) as StyleBoxFlat
	)
	_expect(
		p_hov != null and p_hov.bg_color == LauncherTheme.ACCENT_FILL
		and p_hov.border_width_left == 1 and p_hov.border_color == LauncherTheme.ACCENT_HOVER,
		"Pass 3 launcher: PrimaryButton hover uses 1 px ACCENT_HOVER inset",
	)
	var btn_focus: StyleBoxFlat = built.get_stylebox("focus", "Button") as StyleBoxFlat
	_expect(
		btn_focus != null and not btn_focus.draw_center and btn_focus.border_width_left == 2
		and btn_focus.border_color == LauncherTheme.ACCENT,
		"Pass 3 launcher: Button focus ring is 2 px ACCENT",
	)
	var t_off: Texture2D = built.get_icon("unchecked", "CheckButton")
	var t_on: Texture2D = built.get_icon("checked", "CheckButton")
	_expect(
		t_off != null and t_off.get_width() == 36 and t_off.get_height() == 20
		and t_on != null and t_on.get_width() == 36 and t_on.get_height() == 20,
		"Pass 3 launcher: CheckButton procedural 36x20 icons present",
	)
	for ic_name: String in ["info", "external-link", "x", "triangle-alert", "wifi-off"]:
		_expect(
			LauncherTheme.icon(ic_name) != null,
			"Pass 3 launcher: Lucide icon '%s' loads" % ic_name,
		)
	var anchor: Node = main.find_child("BrandAnchor", true, false)
	var mark: TextureRect = main.find_child("CastboltMark", true, false) as TextureRect
	var wordmark: Label = main.find_child("CastboltWordmark", true, false) as Label
	_expect(anchor != null, "Castbolt launcher: BrandAnchor present")
	_expect(mark != null and mark.texture != null, "Castbolt launcher: CastboltMark texture loads")
	_expect(
		wordmark != null and wordmark.text == "CASTBOLT",
		"Castbolt launcher: wordmark CASTBOLT",
	)
	# Spec §9 / §0.1 C3: no track, 8 px hit thickness, 4 px painted grabber in SCROLL_GRABBER.
	var th: Theme = main.theme
	for bar_type: String in ["VScrollBar", "HScrollBar"]:
		var vertical: bool = bar_type == "VScrollBar"
		var grab: StyleBoxFlat = th.get_stylebox("grabber", bar_type) as StyleBoxFlat
		var hi: StyleBoxFlat = th.get_stylebox("grabber_highlight", bar_type) as StyleBoxFlat
		var drag: StyleBoxFlat = th.get_stylebox("grabber_pressed", bar_type) as StyleBoxFlat
		_expect(
			th.get_stylebox("scroll", bar_type) is StyleBoxEmpty,
			"Pass 3 launcher: %s has no painted track" % bar_type,
		)
		var ok: bool = grab != null and hi != null and drag != null
		if ok:
			var thick: float = grab.get_minimum_size().x if vertical else grab.get_minimum_size().y
			var cut: int = (
				grab.border_width_left + grab.border_width_right
				if vertical
				else grab.border_width_top + grab.border_width_bottom
			)
			ok = (
				is_equal_approx(thick, 8.0) and cut == 4
				and grab.border_color.a == 0.0 and grab.bg_color == LauncherTheme.SCROLL_GRABBER
				and hi.bg_color == LauncherTheme.SCROLL_GRABBER_HOVER
				and drag.bg_color == LauncherTheme.ACCENT
			)
		_expect(ok, "Pass 3 launcher: %s grabber 8 px hit / 4 px painted, C3 colours" % bar_type)
	# Spec §4.1 toggle hover: the hover icon swaps in while hovered and is restored on exit.
	var ch: CheckButton = main.channel_check
	ch.mouse_entered.emit()
	var hover_ok: bool = (
		ch.get_theme_icon("unchecked")
		== th.get_icon(LauncherTheme.ICON_UNCHECKED_HOVER, "CheckButton")
	)
	ch.mouse_exited.emit()
	_expect(
		hover_ok and not ch.has_theme_icon_override("unchecked"),
		"Pass 3 launcher: channel toggle swaps to the hover icon and back",
	)
	var cb: CheckBox = main.close_check
	cb.mouse_entered.emit()
	var cb_hover_ok: bool = cb.has_theme_icon_override("checked")
	cb.mouse_exited.emit()
	_expect(cb_hover_ok, "Pass 3 launcher: footer checkbox has a hover icon")


## The menu entry follows the option: created after an install (sync_shortcut() is what
## install_latest() calls), removed when unchecked, recreated when checked again.
func _test_shortcut_option(main: LauncherMain) -> void:
	var data_dir: String = main.shortcut_data_dir
	var desktop: String = LauncherShortcut.desktop_path(data_dir)
	_expect(main.sync_shortcut().is_empty(), "shortcut: created after install")
	_expect(
		FileAccess.get_file_as_string(desktop)
		== LauncherShortcut.desktop_entry(main.shortcut_exec_path),
		"shortcut: entry points to the launcher",
	)
	_expect(
		FileAccess.file_exists(LauncherShortcut.icon_path(data_dir, 256)),
		"shortcut: icon installed",
	)
	main.shortcut_check.button_pressed = false
	await process_frame
	_expect(not FileAccess.file_exists(desktop), "shortcut: removed when unchecked")
	_expect(
		not FileAccess.file_exists(LauncherShortcut.icon_path(data_dir, 256)),
		"shortcut: icons removed when unchecked",
	)
	_expect(main.status_label.text.contains("Removed"), "shortcut: removal reported")
	var state_path: String = _tmp.path_join(LauncherConfig.STATE_FILE)
	_expect(not LauncherState.load_from(state_path).desktop_shortcut, "shortcut: option saved")
	_expect(main.sync_shortcut().is_empty(), "shortcut: install keeps it off")
	_expect(not FileAccess.file_exists(desktop), "shortcut: disabled option is respected")
	main.shortcut_check.button_pressed = true
	await process_frame
	_expect(FileAccess.file_exists(desktop), "shortcut: recreated when checked")
	_expect(LauncherState.load_from(state_path).desktop_shortcut, "shortcut: option re-enabled")


## [M-11] Starting with a corrupted state.json keeps and re-detects installed versions.
func _test_corrupted_state(packed: PackedScene) -> void:
	var base: String = _tmp.path_join("corrupted")
	var runner: String = LauncherLogic.runner_binary_name(OS.get_executable_path())
	for tag: String in ["v0.1.1", "v0.2.0"]:
		var dir: String = base.path_join("versions").path_join(tag)
		var _a: bool = LauncherFs.write_bytes(dir.path_join(runner), PackedByteArray([1]))
		var _b: bool = LauncherFs.write_bytes(
			LauncherLogic.runner_pck_path(dir.path_join(runner)),
			PackedByteArray([1]),
		)
	var state_path: String = base.path_join(LauncherConfig.STATE_FILE)
	var stale: LauncherState = LauncherState.new()
	var _r: PackedStringArray = stale.record_install(_entry("v0.1.1"))
	_expect(
		LauncherFs.write_bytes(
			LauncherState.backup_path(state_path),
			JSON.stringify(stale.to_dict()).to_utf8_buffer(),
		),
		"[M-14] stale backup (v0.1.1 only) written",
	)
	_expect(
		LauncherFs.write_bytes(state_path, "{\"current\": {\"tag\": \"v0.1".to_utf8_buffer()),
		"corrupt state written",
	)
	var main: LauncherMain = packed.instantiate() as LauncherMain
	main.auto_check_on_ready = false
	main.base_dir = base
	root.add_child(main)
	await process_frame
	_expect(
		not main.shortcut_check.visible,
		"shortcut option hidden when the launcher is not an exported binary",
	)
	_expect(
		DirAccess.dir_exists_absolute(base.path_join("versions/v0.1.1")),
		"corrupt state: v0.1.1 kept",
	)
	_expect(
		DirAccess.dir_exists_absolute(base.path_join("versions/v0.2.0")),
		"corrupt state: v0.2.0 kept",
	)
	_expect(
		main.state.current != null and main.state.current.tag == "v0.2.0",
		"corrupt state: current recovered",
	)
	_expect(main.rollback_button.text == "Roll back to v0.1.1", "corrupt state: previous recovered")
	_expect(
		main.status_label.text.contains("rebuilt"),
		"corrupt state: user told (%s)" % main.status_label.text,
	)
	_expect(FileAccess.file_exists(state_path + ".corrupted"), "corrupt state: broken copy kept")
	var saved: LauncherState = LauncherState.load_from(state_path)
	_expect(
		saved.current != null and saved.current.tag == "v0.2.0",
		"corrupt state: repaired state saved",
	)
	main.queue_free()
	await process_frame


## Pass 3 (UI spec §0.8, §12, step 9 acceptance): scenario hierarchy, focus, cards and rollback.
func _test_pass3_scenarios(packed: PackedScene) -> void:
	var base: String = _tmp.path_join("pass3")
	_expect(LauncherFs.ensure_dir(base), "Pass 3 launcher: base dir created")
	var main: LauncherMain = packed.instantiate() as LauncherMain
	main.auto_check_on_ready = false
	main.base_dir = base
	root.add_child(main)
	await process_frame
	await process_frame

	var footer_sb: StyleBoxFlat = main.footer.get_theme_stylebox("panel") as StyleBoxFlat
	_expect(
		footer_sb != null and footer_sb.bg_color == LauncherTheme.BG_BASE,
		"Pass 3 launcher: footer background is BG_BASE",
	)
	var icon_1x: Texture2D = LauncherTheme.app_icon_for(32, 1.0)
	var icon_2x: Texture2D = LauncherTheme.app_icon_for(32, 2.0)
	_expect(
		icon_1x != null and icon_1x.get_width() == 32
		and icon_2x != null and icon_2x.get_width() == 64,
		"Pass 3 launcher: header icon raster picked by device size (32 at 1x, 64 at 2x)",
	)
	_expect(
		(main.notes_view.size_flags_vertical & Control.SIZE_EXPAND) == 0
		and (main.notes_card.size_flags_vertical & Control.SIZE_EXPAND) == 0,
		"Pass 3 launcher: NotesView and its card are not SIZE_EXPAND_FILL",
	)
	_expect(
		not main.status_row.visible and main.status_label.text == "Click Check for updates.",
		"Pass 3 launcher: StatusRow hidden while idle (text kept)",
	)

	var releases: Array[ReleaseInfo] = LauncherLogic \
			.parse_releases(FileAccess.get_file_as_string(_fixtures.path_join("releases.json"))) \
			.releases
	var _r1: PackedStringArray = main.state.record_install(_entry("v0.1.1"))
	main.apply_releases(releases, false)
	await process_frame
	_expect(
		main.scenario == LauncherLogic.Scenario.QUICK_UPDATE,
		"Pass 3 launcher: stable update with unknown kind is a quick update",
	)
	_expect_hierarchy(main, main.install_button, main.launch_button, "quick update")
	_expect(
		main.launch_button.text == "Launch v0.1.1"
		and main.install_button.text == "Update to v0.2.0",
		"Pass 3 launcher: quick update labels (%s / %s)"
		% [main.launch_button.text, main.install_button.text],
	)
	_expect(
		not main.status_row.visible and main.status_label.text == "Version v0.2.0 is available.",
		"Pass 3 launcher: StatusRow hidden for 'update available' (text kept)",
	)
	_expect(
		main.notes_version_label.visible and main.notes_version_label.text == "v0.2.0",
		"Pass 3 launcher: WHAT'S NEW shows the confirmed version once",
	)

	main.apply_latest_meta(
		ReleaseMeta.parse(
			FileAccess.get_file_as_string(_fixtures.path_join("release_meta_new_engine.json"))
		)
	)
	await process_frame
	_expect(
		main.scenario == LauncherLogic.Scenario.FULL_UPDATE,
		"Pass 3 launcher: full build available",
	)
	_expect_hierarchy(main, main.launch_button, main.install_button, "full build")
	_expect(
		main.install_button.text == "Download v0.2.0",
		"Pass 3 launcher: full build offered as download (%s)" % main.install_button.text,
	)
	_expect(
		main.launcher_notice.visible and main.launcher_notice_hint.text.contains("1.2.0")
		and main.launcher_notice.tooltip_text.contains("release page"),
		"Pass 3 launcher: notice with muted 'you have' hint and file hint in tooltip",
	)

	await _test_downloading_cancel(main)

	var _r2: PackedStringArray = main.state.record_install(_entry("v0.2.0"))
	main.apply_releases(releases, false)
	await process_frame
	_expect(main.scenario == LauncherLogic.Scenario.UP_TO_DATE, "Pass 3 launcher: up to date")
	_expect_hierarchy(main, main.launch_button, main.rollback_button, "up to date")
	_expect(
		main.rollback_button.theme_type_variation == LauncherTheme.VAR_GHOST_BUTTON,
		"Pass 3 launcher: roll back is a Ghost button",
	)
	_expect(
		not main.status_row.visible and main.status_label.text == "You have the latest version.",
		"Pass 3 launcher: StatusRow hidden for 'up to date' (text kept)",
	)

	await _test_dialog_rule(main)
	await _test_rollback_confirm(main)

	main.show_check_error("GitHub is temporarily unavailable (HTTP 503). Try again later.")
	await process_frame
	_expect(main.scenario == LauncherLogic.Scenario.NETWORK_ERROR, "Pass 3 launcher: network error")
	_expect_hierarchy(main, main.launch_button, main.retry_button, "network error")
	var error_sb: StyleBoxFlat = main.status_row.get_theme_stylebox("panel") as StyleBoxFlat
	_expect(
		main.status_row.visible and main.status_kind == LauncherMain.StatusKind.ERROR
		and error_sb != null and error_sb.border_color == LauncherTheme.TEXT_ERROR
		and main.status_title_label.visible and not main.status_title_label.text.is_empty(),
		"Pass 3 launcher: network error card with error border, title and reason",
	)
	var reason_color: Color = main.status_label.get_theme_color("font_color")
	_expect(
		reason_color != LauncherTheme.TEXT_ERROR,
		"Pass 3 launcher: C2 error text is not error-coloured",
	)
	var error_icon: TextureRect = main.find_child("StatusIcon", true, false) as TextureRect
	_expect(
		error_icon != null and error_icon.visible
		and error_icon.texture == LauncherTheme.icon("circle-x")
		and error_icon.modulate == LauncherTheme.TEXT_ERROR,
		"Pass 3 launcher: network error card has the circle-x icon",
	)
	_expect(
		main.latest_label.text == "Unknown" and not main.notes_version_label.visible
		and main.notes_placeholder.visible and not main.notes_card.visible,
		"Pass 3 launcher: with no confirmed latest, WHAT'S NEW shows no version",
	)

	main.show_check_error(LauncherLogic.OFFLINE_MESSAGE)
	await process_frame
	_expect(main.scenario == LauncherLogic.Scenario.OFFLINE, "Pass 3 launcher: offline")
	_expect_hierarchy(main, main.launch_button, main.retry_button, "offline")
	_expect(
		main.retry_button.theme_type_variation == LauncherTheme.VAR_GHOST_BUTTON,
		"Pass 3 launcher: offline Retry is a Ghost button",
	)
	_expect(
		main.status_row.visible and main.status_kind == LauncherMain.StatusKind.OFFLINE
		and error_icon.texture == LauncherTheme.icon("wifi-off"),
		"Pass 3 launcher: offline notice with wifi-off icon",
	)
	var offline_text: String = main.status_label.text.to_lower()
	_expect(
		not offline_text.contains("cache") and not offline_text.contains("last known")
		and not offline_text.contains("latest release"),
		"Pass 3 launcher: offline notice makes no claim about cached release data",
	)

	main.queue_free()
	await process_frame


## Exactly one visible PrimaryButton (= `primary`), `second` is visible and the focus is on the plan's
## focus action.
func _expect_hierarchy(main: LauncherMain, primary: Button, second: Button, label: String) -> void:
	var buttons: Control = main.find_child("Buttons", true, false) as Control
	var primaries: Array[String] = []
	for child: Node in buttons.get_children():
		var button: Button = child as Button
		if button.visible and button.theme_type_variation == LauncherTheme.VAR_PRIMARY_BUTTON:
			primaries.append(String(button.name))
	_expect(
		primaries.size() == 1 and primaries[0] == String(primary.name),
		"Pass 3 launcher (%s): exactly one Primary = %s (%s)"
		% [label, primary.name, ", ".join(primaries)],
	)
	_expect(
		second.visible and second.get_index() == primary.get_index() + 1,
		"Pass 3 launcher (%s): %s follows the Primary" % [label, second.name],
	)
	var focus_owner: Control = main.get_viewport().gui_get_focus_owner()
	var expected_focus: Button = primary if not primary.disabled else second
	if main.scenario == LauncherLogic.Scenario.DOWNLOADING:
		expected_focus = main.cancel_button
	_expect(
		focus_owner == expected_focus,
		"Pass 3 launcher (%s): focus on %s (got %s)"
		% [label, expected_focus.name, focus_owner.name if focus_owner != null else "none"],
	)


## Downloading (14d): Launch disabled, Cancel focused; cancel keeps the installed version.
func _test_downloading_cancel(main: LauncherMain) -> void:
	var server: TCPServer = TCPServer.new()
	_expect(server.listen(0, "127.0.0.1") == OK, "Pass 3 cancel: stalling server listening")
	var url: String = "http://127.0.0.1:%d/" % server.get_local_port()
	var release: ReleaseInfo = ReleaseInfo.new()
	release.tag = "v0.2.0"
	release.assets = {
		LauncherConfig.META_ASSET: url + LauncherConfig.META_ASSET,
		LauncherConfig.SUMS_ASSET: url + LauncherConfig.SUMS_ASSET,
	}
	var before: String = main.state.current.tag
	main.latest = release
	main.install_latest()
	for _i: int in range(5):
		await process_frame
	var peers: Array[StreamPeerTCP] = []
	if server.is_connection_available():
		peers.append(server.take_connection())
	_expect(
		main.scenario == LauncherLogic.Scenario.DOWNLOADING,
		"Pass 3 cancel: downloading scenario",
	)
	_expect(main.launch_button.disabled, "Pass 3 cancel: Launch disabled while downloading")
	_expect(
		main.cancel_button.visible and not main.cancel_button.disabled
		and not main.install_button.visible and not main.rollback_button.visible,
		"Pass 3 cancel: Cancel shown, install and roll back hidden",
	)
	_expect(
		main.get_viewport().gui_get_focus_owner() == main.cancel_button,
		"Pass 3 cancel: Cancel has focus",
	)
	var progress_sb: StyleBoxFlat = main.status_row.get_theme_stylebox("panel") as StyleBoxFlat
	_expect(
		main.status_row.visible and main.status_kind == LauncherMain.StatusKind.PROGRESS
		and main.progress_bar.visible and progress_sb != null
		and progress_sb.bg_color == LauncherTheme.BG_BASE,
		"Pass 3 cancel: progress card visible",
	)
	main.cancel_button.pressed.emit()
	var waited: int = 0
	while main.scenario == LauncherLogic.Scenario.DOWNLOADING and waited < 120:
		await process_frame
		waited += 1
	_expect(main.scenario != LauncherLogic.Scenario.DOWNLOADING, "Pass 3 cancel: download ended")
	_expect(
		main.state.current != null and main.state.current.tag == before,
		"Pass 3 cancel: installed version unchanged",
	)
	_expect(
		main.status_label.text == LauncherMain.CANCELLED_TEXT and main.status_row.visible,
		"Pass 3 cancel: cancellation reported (%s)" % main.status_label.text,
	)
	_expect(
		not main.launch_button.disabled and not main.cancel_button.visible
		and main.install_button.visible and not main.install_button.disabled,
		"Pass 3 cancel: buttons restored",
	)
	var saved: LauncherState = LauncherState.load_from(
		_tmp.path_join("pass3").path_join(LauncherConfig.STATE_FILE)
	)
	_expect(
		saved.current == null or saved.current.tag == before,
		"Pass 3 cancel: saved state not switched to the cancelled version",
	)
	for peer: StreamPeerTCP in peers:
		peer.disconnect_from_host()
	server.stop()


## Class rule after QA Pass 4 B-01: every launcher dialog follows LauncherDialogFit and stays
## inside the window with its title bar and buttons, also on a window shorter than the dialog cap.
func _test_dialog_rule(main: LauncherMain) -> void:
	var dialogs: Array[AcceptDialog] = []
	_collect_dialogs(main, dialogs)
	var no_rule: Array[String] = []
	for dlg: AcceptDialog in dialogs:
		if LauncherDialogFit.of(dlg) == null:
			no_rule.append(dlg.name)
	_expect(
		not dialogs.is_empty() and no_rule.is_empty(),
		"dialog rule: every launcher dialog has a LauncherDialogFit (%d dialogs, missing: %s)"
		% [dialogs.size(), ", ".join(PackedStringArray(no_rule))],
	)
	var orig: Vector2i = root.content_scale_size
	for win: Vector2i in [orig, Vector2i(640, 300), Vector2i(520, 240)]:
		root.content_scale_size = win
		await process_frame
		main.rollback_dialog_summary.size = Vector2(1.0, 0.0)
		main.rollback_dialog_note.size = Vector2(1.0, 0.0)
		main.request_rollback()
		var dlg: ConfirmationDialog = main.rollback_dialog
		var frame0_ok: bool = LauncherDialogFit.host_rect(dlg).encloses(
			LauncherDialogFit.outer_rect(dlg)
		)
		await process_frame
		await process_frame
		var host: Rect2i = LauncherDialogFit.host_rect(dlg)
		var outer: Rect2i = LauncherDialogFit.outer_rect(dlg)
		var inner: Rect2 = Rect2(Vector2.ZERO, Vector2(dlg.size)).grow(0.5)
		var ok_r: Rect2 = Rect2(dlg.get_ok_button().get_global_position(), dlg.get_ok_button().size)
		var cancel_r: Rect2 = Rect2(
			dlg.get_cancel_button().get_global_position(),
			dlg.get_cancel_button().size,
		)
		_expect(
			frame0_ok and host.encloses(outer) and inner.encloses(ok_r) and inner.encloses(cancel_r),
			"dialog rule: rollback dialog %s with title and buttons inside window %s"
			% [outer, host],
		)
		dlg.hide()
		await process_frame
	root.content_scale_size = orig
	await process_frame
	await _test_rollback_chrome(main)


## Spec §15.1: the rollback dialog uses the shared chrome; Cancel has the initial focus and
## Enter activates the focused button, not Primary.
func _test_rollback_chrome(main: LauncherMain) -> void:
	var dlg: ConfirmationDialog = main.rollback_dialog
	main.request_rollback()
	await process_frame
	await process_frame
	await process_frame
	var chrome: LauncherDialogChrome = LauncherDialogChrome.of(dlg)
	var ok_parent_ok: bool = (
		chrome != null and dlg.get_ok_button().get_parent() == chrome.get_footer_row()
	)
	_expect(
		chrome != null and dlg.borderless and ok_parent_ok
		and roundi(chrome.get_title_bar().size.y) == LauncherTheme.DIALOG_TITLE_H
		and chrome.get_footer().size.y >= float(LauncherTheme.DIALOG_FOOTER_H) - 0.5
		and chrome.get_close_button().size == Vector2(28.0, 28.0)
		and chrome.get_close_button().focus_mode == Control.FOCUS_ALL
		and chrome.get_title_label().text == dlg.title,
		"§15.1: rollback dialog has the shared chrome (title 40, footer 56, close 28 x 28)",
	)
	_expect(
		dlg.get_cancel_button().has_focus() and chrome != null
		and not chrome.enter_activates_primary,
		"§15.1: rollback opens with Cancel focused, Enter does not force Primary",
	)
	_expect(dlg.size.x == 480, "§15.1: rollback width 480 (got %d)" % dlg.size.x)
	dlg.hide()
	await process_frame


func _collect_dialogs(node: Node, out: Array[AcceptDialog]) -> void:
	for child: Node in node.get_children():
		if child is AcceptDialog:
			out.append(child as AcceptDialog)
		_collect_dialogs(child, out)


## Rollback confirmation (14h): safe focus on Cancel, Esc cancels, neutral wording, OK rolls back.
func _test_rollback_confirm(main: LauncherMain) -> void:
	var before: String = main.state.current.tag
	# Reproduce a never-laid-out dialog: wrapped labels shaped at ~0 px width report a minimum
	# height of hundreds of px until they are resized (QA Pass 4: 14h was a full-height blank).
	main.rollback_dialog_summary.size = Vector2(1.0, 0.0)
	main.rollback_dialog_note.size = Vector2(1.0, 0.0)
	main.rollback_button.pressed.emit()
	await process_frame
	await process_frame
	var dialog: ConfirmationDialog = main.rollback_dialog
	_expect(dialog.visible, "Pass 3 rollback: confirmation opens instead of rolling back")
	_expect(main.state.current.tag == before, "Pass 3 rollback: nothing changed before confirming")
	_expect(
		dialog.gui_get_focus_owner() == dialog.get_cancel_button(),
		"Pass 3 rollback: initial focus on Cancel",
	)
	# The dialog height follows its content (wrapped labels must not inflate it) and the whole
	# dialog, with its text and both buttons, stays inside the launcher window.
	_expect_rollback_dialog_fits(main, "first open")
	# Stale layout mid-flight: an inflated size is capped by max_size at once and shrinks back to
	# the content as soon as the wrapped labels re-shape at the dialog width.
	dialog.size = Vector2i(LauncherMain.ROLLBACK_DIALOG_SIZE.x, 3000)
	_expect(
		dialog.size.y <= LauncherMain.ROLLBACK_DIALOG_MAX_H,
		"Pass 3 rollback: max_size caps an inflated dialog (%s)" % dialog.size,
	)
	# Content height changing after popup (labels re-shaping late) refits the dialog both ways.
	var summary_text: String = main.rollback_dialog_summary.text
	main.rollback_dialog_summary.text = " ".join(
		PackedStringArray([summary_text, summary_text, summary_text])
	)
	await process_frame
	await process_frame
	_expect(
		dialog.size.y == ceili(dialog.get_contents_minimum_size().y),
		"Pass 3 rollback: dialog grows with late content (%s)" % dialog.size,
	)
	main.rollback_dialog_summary.text = summary_text
	await process_frame
	await process_frame
	_expect_rollback_dialog_fits(main, "after late re-shape")
	_expect(
		dialog.get_ok_button().theme_type_variation == LauncherTheme.VAR_PRIMARY_BUTTON
		and dialog.get_cancel_button().theme_type_variation == LauncherTheme.VAR_GHOST_BUTTON,
		"Pass 3 rollback: Roll back is Primary, Cancel is Ghost",
	)
	var note: String = main.rollback_dialog_note.text
	_expect(
		note.contains("project files are not touched") and note.contains("may not open")
		and not note.contains("settings are not changed"),
		"Pass 3 rollback: neutral wording without a compatibility guarantee",
	)
	var esc: InputEventKey = InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	main.get_viewport().push_input(esc)
	await process_frame
	await process_frame
	_expect(not dialog.visible, "Pass 3 rollback: Esc closes the confirmation")
	_expect(main.state.current.tag == before, "Pass 3 rollback: Esc keeps the current version")
	main.rollback_button.pressed.emit()
	await process_frame
	await process_frame
	_expect_rollback_dialog_fits(main, "second open")
	_expect(
		dialog.gui_get_focus_owner() == dialog.get_cancel_button(),
		"Pass 3 rollback: focus on Cancel again after reopening",
	)
	dialog.get_ok_button().pressed.emit()
	await process_frame
	_expect(
		main.state.current.tag != before and not dialog.visible,
		"Pass 3 rollback: confirming rolls back",
	)
	_expect(
		main.status_row.visible and main.status_kind == LauncherMain.StatusKind.SUCCESS,
		"Pass 3 rollback: success message visible (%s)" % main.status_label.text,
	)
	main.rollback()
	await process_frame


func _expect_rollback_dialog_fits(main: LauncherMain, ctx: String) -> void:
	var dialog: ConfirmationDialog = main.rollback_dialog
	var win_rect: Rect2i = Rect2i(Vector2i.ZERO, Vector2i(main.get_viewport_rect().size))
	var dlg_rect: Rect2i = Rect2i(dialog.position, dialog.size)
	var content_h: int = ceili(dialog.get_contents_minimum_size().y)
	_expect(
		dialog.size.x == LauncherMain.ROLLBACK_DIALOG_SIZE.x and dialog.size.y <= content_h + 1
		and dialog.size.y <= LauncherMain.ROLLBACK_DIALOG_MAX_H,
		"Pass 3 rollback (%s): height follows content (size=%s, content=%d)"
		% [ctx, dialog.size, content_h],
	)
	_expect(
		win_rect.encloses(dlg_rect),
		"Pass 3 rollback (%s): dialog %s inside window %s" % [ctx, dlg_rect, win_rect],
	)
	var inner: Rect2 = Rect2(Vector2.ZERO, Vector2(dialog.size))
	var parts: Array[Control] = [
		main.rollback_dialog_summary,
		main.rollback_dialog_note,
		dialog.get_ok_button(),
		dialog.get_cancel_button(),
	]
	var all_inside: bool = true
	for part: Control in parts:
		var r: Rect2 = Rect2(part.get_global_position(), part.size)
		if not part.is_visible_in_tree() or not inner.encloses(r) or r.size.y <= 0.0:
			all_inside = false
	_expect(
		all_inside,
		"Pass 3 rollback (%s): summary, note, Cancel and Roll back are visible inside the dialog"
		% ctx,
	)
	_expect(
		main.rollback_dialog_summary.get_line_count() == 1
		and main.rollback_dialog_note.get_line_count() <= 4,
		"Pass 3 rollback (%s): labels wrap at the dialog width" % ctx,
	)


func _entry(tag: String) -> InstalledVersion:
	return InstalledVersion.create(
		tag,
		tag.trim_prefix("v"),
		LauncherConfig.KIND_PCK,
		"eva-creator-%s.pck" % tag,
		"4.7.2",
	)


## UI spec §4.2: toolbar buttons stay FOCUS_NONE (F5 shortcut), every other button and check is
## keyboard-reachable so that the Primary can hold focus and Enter triggers it.
func _check_focus(node: Node, violations: Array[String]) -> void:
	if node is BaseButton:
		var button: BaseButton = node as BaseButton
		var is_tool: bool = (
			button is Button
			and (button as Button).theme_type_variation == LauncherTheme.VAR_TOOL_BUTTON
		)
		var wanted: Control.FocusMode = Control.FOCUS_NONE if is_tool else Control.FOCUS_ALL
		if button.focus_mode != wanted:
			violations.append(String(node.name))
	for child: Node in node.get_children():
		_check_focus(child, violations)


func _check_glyphs(node: Node, font: Font, missing: Array[String]) -> void:
	if node is Label:
		_scan((node as Label).text, font, missing)
	elif node is Button:
		_scan((node as Button).text, font, missing)
	elif node is RichTextLabel:
		_scan((node as RichTextLabel).get_parsed_text(), font, missing)
	for child: Node in node.get_children():
		_check_glyphs(child, font, missing)


func _scan(text: String, font: Font, missing: Array[String]) -> void:
	for i: int in range(text.length()):
		var code: int = text.unicode_at(i)
		if code > 32 and not font.has_char(code):
			var desc: String = "U+%04X" % code
			if not missing.has(desc):
				missing.append(desc)


## §15.14 #6: `Release page` is a text link in ACCENT_HOVER, underlined only on hover.
func _test_release_link(main: LauncherMain) -> void:
	var link: Button = main.find_child("OpenReleasesButton", true, false) as Button
	_expect(
		link != null and link.theme_type_variation == LauncherTheme.VAR_LINK_BUTTON
		and link.get_theme_color("font_color") == LauncherTheme.ACCENT_HOVER
		and link.get_theme_stylebox("normal") is StyleBoxEmpty,
		"§15.14 #6: Release page is a LinkTextButton in ACCENT_HOVER",
	)
	if link != null:
		_expect(
			link.draw.get_connections().size() > 0
			and link.mouse_entered.get_connections().size() > 0,
			"§15.14 #6: Release page redraws an underline on hover",
		)


## R-P1-05: WHAT'S NEW RichTextLabel uses IBM Plex Sans SemiBold for bold and 14/13 px H2/H3.
func _test_notes_heading_typography(main: LauncherMain) -> void:
	var rtl: RichTextLabel = main.notes_view
	_expect(
		rtl != null and rtl.get_theme_font("bold_font") == LauncherTheme.bold_font()
		and rtl.get_theme_font("normal_font") == LauncherTheme.base_font()
		and rtl.get_theme_font_size("normal_font_size") == LauncherTheme.FONT_SIZE,
		"R-P1-05: NotesView uses bundled IBM Plex Sans Regular & SemiBold at 14 px",
	)
	var sample: String = LauncherLogic.markdown_to_bbcode("## Editor\n- A\n\n### Canvas\n- B")
	_expect(
		sample.contains("[font_size=14][b]Editor[/b][/font_size]")
		and sample.contains("[font_size=13][color=#99978e][b]Canvas[/b][/color][/font_size]"),
		"R-P1-05: NotesView H2=14px SemiBold primary, H3=13px SemiBold muted",
	)
