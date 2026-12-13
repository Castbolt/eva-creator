extends SceneTree
## Acceptance test suite for Eva Creator 0.4.0 UI redesign (spec.md §12, items 1-27 + 4a + 14a).

const SCENE_PATH: String = "res://scenes/editor_main.tscn"

var _passed: int = 0
var _failures: Array[String] = []
var _tmp_root: String = ""
var _finished: bool = false


func _initialize() -> void:
	_tmp_root = ProjectSettings.globalize_path("user://eva_v040_ui_test_%d" % Time.get_ticks_usec())
	var _mk: Error = DirAccess.make_dir_recursive_absolute(_tmp_root)
	_run()


func _run() -> void:
	await process_frame
	var packed: PackedScene = ResourceLoader.load(SCENE_PATH) as PackedScene
	_expect(packed != null, "scene: editor_main.tscn loads")
	if packed != null:
		await _test_main_editor(packed)
		await _test_castbolt_ui_system(packed)
		await _test_settings_persistence(packed)
		await _test_corrupted_settings(packed)
		await _test_headless_default_settings_isolated(packed)
		await _test_addendum_dialog_chrome(packed)
		await _test_addendum_auto_layout_zoom(packed)
		await _test_addendum_minimap(packed)
		await _test_addendum_scenario_language(packed)
		await _test_addendum_ui_scale_cap(packed)
		await _test_addendum_empty_states(packed)
		await _test_addendum_simulator(packed)
		await _test_addendum_file_dialog(packed)
		await _test_addendum_shortcuts(packed)
		await _test_addendum_left_panel(packed)
		await _test_addendum_tab_strips(packed)
		await _test_addendum_first_view(packed)
		await _test_addendum_canvas_camera(packed)
		await _test_addendum_port_tooltip(packed)
		await _test_addendum_p2_polish(packed)
		await _test_l10n_ui_suite(packed)
	_test_ru_po_coverage()
	_test_user_dir_migration()
	_finished = true

	_remove_dir_recursive(_tmp_root)
	_expect(_finished, "suite ran to completion")
	if _failures.is_empty():
		print("V040 UI SUITE PASSED: %d checks OK, 0 failures." % _passed)
		quit(0)
	else:
		printerr("V040 UI SUITE FAILED: %d passed, %d failed:" % [_passed, _failures.size()])
		for msg: String in _failures:
			printerr("  - %s" % msg)
		quit(1)


func _expect(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(label)


func _spawn_editor(packed: PackedScene, cfg_path: String) -> EditorMain:
	var ed: EditorMain = packed.instantiate() as EditorMain
	ed.settings_path = cfg_path
	root.add_child(ed)
	await process_frame
	await process_frame
	return ed


func _test_main_editor(packed: PackedScene) -> void:
	var cfg_path: String = _tmp_root.path_join("fresh_settings.cfg")
	var ed: EditorMain = await _spawn_editor(packed, cfg_path)

	# --- AC 1: Top bar interactive children in exact order ---
	var top_bar: Control = ed.get_top_bar()
	var top_hbox: Node = top_bar.get_node_or_null("HBox")
	var interactive_names: Array[String] = []
	if top_hbox != null:
		for child: Node in top_hbox.get_children():
			if child is BaseButton:
				interactive_names.append(String(child.name))
	var expected_order: Array[String] = [
		"MainMenuButton",
		"NewButton",
		"OpenButton",
		"SaveButton",
		"UndoButton",
		"RedoButton",
		"ValidateButton",
		"RunButton",
		"ScenarioLanguageOption",
		"SettingsButton",
		"HelpMenuButton",
	]
	_expect(
		interactive_names == expected_order,
		"AC 1: top bar interactive order matches spec (got %s)" % ", ".join(interactive_names),
	)

	# --- AC 2 & AC 3: Icon buttons, hit targets, shortcuts ---
	var icon_btn_specs: Array[Array] = [
		["NewButton", KEY_N, true, false],
		["OpenButton", KEY_O, true, false],
		["SaveButton", KEY_S, true, false],
		["UndoButton", KEY_Z, true, false],
		["RedoButton", KEY_Z, true, true],
		["ValidateButton", KEY_F7, false, false],
		["RunButton", KEY_F5, false, false],
	]
	for spec: Array in icon_btn_specs:
		var bname: String = spec[0]
		var key: Key = spec[1]
		var ctrl: bool = spec[2]
		var shift: bool = spec[3]
		var btn: Button = top_hbox.get_node_or_null(bname) as Button
		var min_sz: Vector2 = btn.get_combined_minimum_size() if btn != null else Vector2.ZERO
		_expect(
			btn != null and btn.text == "" and btn.icon != null and not btn.tooltip_text.is_empty()
			and btn.focus_mode == Control.FOCUS_NONE and min_sz.x >= 28.0 and min_sz.y >= 28.0,
			"AC 2: %s icon-only, tooltip, FOCUS_NONE, >=28x28 (%s)" % [bname, min_sz],
		)
		_expect(
			btn != null and btn.shortcut_in_tooltip
			and _has_shortcut_key(btn.shortcut, key, ctrl, shift),
			"AC 3: %s has expected shortcut and shortcut_in_tooltip" % bname,
		)

	# --- AC 4: SettingsButton (plain Button, Ctrl+,) & HelpMenuButton ---
	var settings_btn: Button = ed.get_settings_button()
	var help_btn: MenuButton = ed.get_help_menu()
	_expect(
		settings_btn != null and not (settings_btn is MenuButton)
		and settings_btn.text == "Settings" and settings_btn.icon == null
		and _has_shortcut_key(settings_btn.shortcut, KEY_COMMA, true, false),
		"AC 4: SettingsButton is plain Button 'Settings', no icon, Ctrl+,",
	)
	_expect(
		help_btn != null and help_btn.text == "Help" and help_btn.icon == null,
		"AC 4: HelpMenuButton is 'Help', no icon",
	)
	settings_btn.pressed.emit()
	await process_frame
	var settings_dlg: EvaSettingsDialog = ed.get_settings_dialog()
	_expect(settings_dlg.visible, "AC 4: pressing SettingsButton opens SettingsDialog")
	# D-01 regression: first-open height is compact and Close button stays inside dialog rect.
	var ok_btn: Button = settings_dlg.get_ok_button()
	var dlg_rect: Rect2 = Rect2(Vector2.ZERO, Vector2(settings_dlg.size))
	var ok_rect: Rect2 = ok_btn.get_global_rect()
	var avail_h: int = EvaDialogFit.available_size(settings_dlg).y
	_expect(
		settings_dlg.size.y <= avail_h and dlg_rect.encloses(ok_rect),
		"D-01/R-P1-01: SettingsDialog fits host (%d <= %d) & Close inside dialog (ok=%s)"
		% [settings_dlg.size.y, avail_h, ok_rect],
	)
	settings_dlg.hide()
	await process_frame

	# --- AC 4a: MCP controlled only in Settings; status bar opens Settings -> MCP ---
	var mcp_item: Button = ed.get_status_bar().get_mcp_item()
	_expect(
		mcp_item.tooltip_text.contains("Settings") and mcp_item.tooltip_text.contains("MCP"),
		"AC 4a: status-bar MCP tooltip mentions Settings -> MCP (%s)" % mcp_item.tooltip_text,
	)
	_expect(not ed.is_mcp_running(), "AC 4a: MCP off initially")
	mcp_item.pressed.emit()
	await process_frame
	_expect(
		settings_dlg.visible and not ed.is_mcp_running(),
		"AC 4a: clicking status-bar MCP opens Settings and does not toggle server",
	)
	_expect(
		settings_dlg.get_mcp_toggle() != null and settings_dlg.get_mcp_port_spin() != null
		and settings_dlg.get_mcp_autostart_check() != null,
		"AC 4a: Settings dialog has McpServerToggle, port spin and autostart check",
	)
	var test_port: int = _find_free_port()
	if test_port > 0:
		settings_dlg.get_mcp_port_spin().value = float(test_port)
		settings_dlg.get_mcp_toggle().button_pressed = true
		await process_frame
		_expect(
			ed.is_mcp_running() and ed.get_mcp_port() == test_port,
			"AC 4a: McpServerToggle starts MCP",
		)
		settings_dlg.get_mcp_toggle().button_pressed = false
		await process_frame
		_expect(not ed.is_mcp_running(), "AC 4a: McpServerToggle stops MCP")
	settings_dlg.hide()
	await process_frame

	# --- AC 5: Help popup items & Open demo ---
	var help_popup: PopupMenu = help_btn.get_popup()
	_expect(
		help_popup.item_count == 4 and help_popup.get_item_text(0) == "Open demo"
		and help_popup.get_item_text(1) == "Keyboard and gestures"
		and help_popup.is_item_separator(2) and help_popup.get_item_text(3) == "About Eva Creator",
		"AC 5: Help popup has exact 4 entries",
	)
	var new_btn: Button = top_hbox.get_node("NewButton") as Button
	new_btn.pressed.emit()
	await process_frame
	_expect(
		ed.get_project().project_name == "New Story",
		"AC 5: switched to New Story before Open demo",
	)
	help_popup.id_pressed.emit(EditorMain.HELP_DEMO)
	await process_frame
	_expect(
		ed.get_project().project_name == "Cape Lighthouse",
		"AC 5: Help -> Open demo loads Cape Lighthouse",
	)

	# --- AC 6: About dialog ---
	ed.open_about_dialog()
	await process_frame
	var about_dlg: EvaAboutDialog = ed.get_about_dialog()
	var ver_val: Label = about_dlg.find_child("VersionValue", true, false) as Label
	_expect(
		about_dlg.visible and ver_val != null and ver_val.text == EditorMain.APP_VERSION,
		"AC 6: About dialog visible and VersionValue == " + EditorMain.APP_VERSION,
	)
	about_dlg.hide()
	await process_frame

	# --- AC 7 & AC 8: Version label, StatusBar & TopBar single row at 1280x800 and 1440x960 ---
	var ver_lbl: Label = ed.get_version_label()
	_expect(
		ver_lbl.text == "v" + EditorMain.APP_VERSION,
		"AC 7: version label == v" + EditorMain.APP_VERSION,
	)
	var name_lbl: Label = top_hbox.find_child("NameLabel", true, false) as Label
	var file_lbl: Label = top_hbox.find_child("FileLabel", true, false) as Label
	for vp_size: Vector2 in [Vector2(1280.0, 800.0), Vector2(1440.0, 960.0)]:
		ed.apply_layout_for_size(vp_size)
		await process_frame
		var sb_rect: Rect2 = ed.get_status_bar().get_global_rect()
		var vp_rect: Rect2 = Rect2(Vector2.ZERO, vp_size)
		_expect(
			ver_lbl.is_visible_in_tree() and vp_rect.encloses(sb_rect),
			"AC 7: status bar & version inside %.0fx%.0f (sb=%s)" % [vp_size.x, vp_size.y, sb_rect],
		)
		# D-02 regression: DocTitle labels stay visibly wide at both 1280x800 and 1440x960.
		_expect(
			name_lbl != null and file_lbl != null
			and name_lbl.size.x >= 40.0 and file_lbl.size.x >= 40.0,
			"D-02: DocTitle visible at %.0fx%.0f (name_w=%.1f, file_w=%.1f)"
			% [
				vp_size.x,
				vp_size.y,
				name_lbl.size.x if name_lbl != null else 0.0,
				file_lbl.size.x if file_lbl != null else 0.0,
			],
		)
	# D-05 regression: ScenarioLanguageOption keeps a non-null icon after selection.
	var lang_opt: OptionButton = ed.get_scenario_language_option()
	_expect(
		lang_opt != null and lang_opt.selected >= 0 and lang_opt.icon != null,
		"D-05: ScenarioLanguageOption has non-null icon on selected item",
	)
	ed.apply_layout_for_size(Vector2(1280.0, 800.0))
	await process_frame
	var top_rect: Rect2 = top_bar.get_global_rect()
	var max_child_x: float = 0.0
	for child: Node in top_hbox.get_children():
		if child is Control and (child as Control).visible:
			max_child_x = maxf(max_child_x, (child as Control).get_global_rect().end.x)
	_expect(
		top_rect.size.y <= 48.0 and max_child_x <= 1280.5,
		"AC 8: 1280x800 top bar single row (h=%.1f, max_x=%.1f)" % [top_rect.size.y, max_child_x],
	)
	ed.apply_layout_for_size(Vector2(1600.0, 900.0))
	await process_frame

	# --- AC 9: Zero Cyrillic in EN UI chrome ---
	var cyr_offenders: Array[String] = []
	_scan_cyrillic_ui(ed, cyr_offenders)
	_expect(
		cyr_offenders.is_empty(),
		"AC 9: no Cyrillic in EN UI chrome (offenders: %s)" % ", ".join(cyr_offenders),
	)

	# --- AC 10: Main menu Import & Export submenus open corresponding FileDialogs ---
	var main_popup: PopupMenu = ed.get_main_menu().get_popup()
	var import_menu: PopupMenu = main_popup.get_node_or_null("ImportMenu") as PopupMenu
	var export_menu: PopupMenu = main_popup.get_node_or_null("ExportMenu") as PopupMenu
	_expect(
		import_menu != null and import_menu.item_count == 2
		and import_menu.get_item_text(0) == "CSV scenario…"
		and import_menu.get_item_text(1) == "Voice Pack (.zip)…",
		"AC 10: Main menu Import submenu has CSV and Voice Pack",
	)
	_expect(
		export_menu != null and export_menu.item_count == 2
		and export_menu.get_item_text(0) == "scenario/ folder…"
		and export_menu.get_item_text(1) == "Voice Job…",
		"AC 10: Main menu Export submenu has scenario/ and Voice Job",
	)
	var dialogs: Dictionary[String, FileDialog] = ed.get_file_dialogs()
	var menu_dlg_pairs: Array[Array] = [
		[import_menu, EditorMain.MENU_IMPORT_CSV, "csv"],
		[import_menu, EditorMain.MENU_IMPORT_VOICE_PACK, "voice_pack"],
		[export_menu, EditorMain.MENU_EXPORT_SCENARIO, "export"],
		[export_menu, EditorMain.MENU_EXPORT_VOICE_JOB, "voice_job"],
	]
	for pair: Array in menu_dlg_pairs:
		var pm: PopupMenu = pair[0]
		var mid: int = pair[1]
		var dkey: String = pair[2]
		var fd: FileDialog = dialogs[dkey]
		pm.id_pressed.emit(mid)
		await process_frame
		_expect(fd.visible, "AC 10: main menu id %d opens %s FileDialog" % [mid, dkey])
		fd.hide()
		await process_frame

	# --- AC 11: Fresh settings -> EN UI, built-in demo opens in UI language (en), no scenario key in settings.cfg ---
	_expect(
		ed.get_ui_language() == "en" and TranslationServer.get_locale().begins_with("en"),
		"AC 11: fresh UI language is en",
	)
	_expect(
		ed.get_scenario_language() == "en",
		"AC 11 / G-02: fresh EN UI opens built-in demo in en",
	)
	_expect(
		not ed.get_settings().has_key("general", "scenario_language")
		and not ed.get_settings().has_key("editor", "scenario_language"),
		"AC 11: settings.cfg has no scenario_language key",
	)

	# --- AC 12: Exactly one RU/EN language picker in open editor tree ---
	var lang_pickers: Array[OptionButton] = []
	_find_language_pickers(ed, lang_pickers)
	_expect(
		lang_pickers.size() == 1 and lang_pickers[0].name == "ScenarioLanguageOption",
		"AC 12: exactly 1 language picker outside closed SettingsDialog (got %d)"
		% lang_pickers.size(),
	)
	_expect(
		settings_dlg.get_ui_language_option().name == "UiLanguageOption",
		"AC 12: Settings dialog interface language picker named UiLanguageOption",
	)

	# --- AC 13: UI language switch RU <-> EN + persistence ---
	ed.set_ui_language("ru")
	await process_frame
	var undo_btn: Button = top_hbox.get_node("UndoButton") as Button
	_expect(settings_btn.text == "Настройки", "AC 13: RU SettingsButton.text == Настройки")
	_expect(
		undo_btn.tooltip_text.begins_with("Отменить"),
		"AC 13: RU Undo tooltip starts with Отменить (got %s)" % undo_btn.tooltip_text,
	)
	var reloaded_settings: EvaEditorSettings = EvaEditorSettings.new(cfg_path, false)
	var _rl: bool = reloaded_settings.load_file()
	_expect(
		reloaded_settings.get_ui_language() == "ru",
		"AC 13: general/ui_language persisted as ru",
	)
	var start_gn: EvaGraphNode = ed.get_graph_node("start")
	_expect(
		start_gn != null and start_gn.get_summary_text() == "Точка входа эпизода",
		"D-06: START card translates to RU on live UI language switch (got %s)"
		% (start_gn.get_summary_text() if start_gn != null else "<null>"),
	)
	ed.set_ui_language("en")
	await process_frame
	_expect(
		settings_btn.text == "Settings" and undo_btn.tooltip_text.begins_with("Undo"),
		"AC 13: restored EN UI text",
	)
	_expect(
		start_gn != null and start_gn.get_summary_text() == "Episode entry point",
		"D-06: START card restores EN text on live UI language switch (got %s)"
		% (start_gn.get_summary_text() if start_gn != null else "<null>"),
	)

	# --- AC 14: Scenario language RU <-> EN (simulator, preview, voice job, view state, no Undo) ---
	var hist_before: bool = ed.can_undo()
	ed.set_scenario_language("en")
	await process_frame
	var s1_node: EvaGraphNode = ed.get_graph_node("s1_open_01")
	_expect(ed.get_simulator_panel().get_language() == "en", "AC 14: simulator language is en")
	_expect(
		s1_node != null and s1_node.get_summary_text().contains("Evening mist"),
		"AC 14: s1_open_01 preview shows EN text",
	)
	_expect(ed.get_voice_job_locale() == "en-US", "AC 14: Voice Job locale is en-US")
	_expect(
		ed.get_ui_language() == "en",
		"AC 14: UI language unchanged after scenario language change",
	)
	_expect(
		not ed.is_dirty(),
		"AC 14: changing scenario language is view state (does not mark project dirty)",
	)
	_expect(ed.can_undo() == hist_before, "AC 14: changing scenario language adds no history entry")
	ed.set_scenario_language("ru")
	await process_frame
	s1_node = ed.get_graph_node("s1_open_01")
	_expect(
		s1_node != null and s1_node.get_summary_text().contains("Вечерний туман")
		and ed.get_voice_job_locale() == "ru-RU",
		"AC 14: switching back to ru updates preview & Voice Job locale",
	)

	# --- AC 14a: Per-project scenario language storage + Undo preserves language ---
	var path_a: String = _tmp_root.path_join("proj_a.story.json")
	var path_b: String = _tmp_root.path_join("proj_b.story.json")
	ed.set_scenario_language("ru")
	_expect(ed.save_project_to(path_a) == OK, "AC 14a: saved project A (ru)")
	var raw_a: Variant = JSON.parse_string(FileAccess.get_file_as_string(path_a))
	var dict_a: Dictionary = raw_a if raw_a is Dictionary else { }
	var ed_blk_a: Dictionary = EvaJsonUtil.get_dict(dict_a, "editor")
	_expect(
		EvaJsonUtil.get_str(ed_blk_a, "scenario_language", "") == "ru"
		and EvaJsonUtil.get_int(dict_a, "schema_version", 0) == StoryProject.SCHEMA_VERSION,
		"AC 14a: saved A JSON has editor.scenario_language=ru and schema_version=2",
	)
	ed.set_scenario_language("en")
	_expect(ed.save_project_to(path_b) == OK, "AC 14a: saved project B (en)")
	_expect(
		ed.open_project_file(path_a) and ed.get_scenario_language() == "ru",
		"AC 14a: opening A restores ru",
	)
	_expect(
		ed.open_project_file(path_b) and ed.get_scenario_language() == "en",
		"AC 14a: opening B restores en",
	)
	# File without editor block opens in its source language (ru for demo)
	var path_no_blk: String = _tmp_root.path_join("legacy.story.json")
	var legacy_dict: Dictionary = dict_a.duplicate(true)
	var _erased: bool = legacy_dict.erase("editor")
	var lf: FileAccess = FileAccess.open(path_no_blk, FileAccess.WRITE)
	var _lw: bool = lf.store_string(JSON.stringify(legacy_dict, "  ", true))
	lf.close()
	_expect(
		ed.open_project_file(path_no_blk) and ed.get_scenario_language() == "ru",
		"AC 14a: file without editor block opens in source language (ru)",
	)
	# New project defaults to en
	ed.set_scenario_language("ru")
	new_btn.pressed.emit()
	await process_frame
	_expect(ed.get_scenario_language() == "en", "AC 14a: new project defaults to en")
	# Undo after language change keeps language
	var graph: EvaGraphEdit = ed.get_graph_edit()
	graph.get_add_menu().get_popup().id_pressed.emit(0)
	await process_frame
	ed.set_scenario_language("ru")
	_expect(ed.undo_last_action(), "AC 14a: undo after content + language change succeeds")
	_expect(ed.get_scenario_language() == "ru", "AC 14a: undo preserves current scenario language")

	# G-02: user files ignore UI locale, while load_sample_project() matches the active UI language.
	ed.set_ui_language("ru")
	await process_frame
	_expect(
		ed.open_project_file(path_b) and ed.get_scenario_language() == "en",
		"G-02: user file B keeps stored scenario_language=en even in RU UI",
	)
	_expect(
		ed.load_sample_project() and ed.get_scenario_language() == "ru",
		"G-02: load_sample_project() in RU UI opens built-in demo in ru",
	)
	ed.set_ui_language("en")
	await process_frame
	# Reload demo for canvas & panel checks
	var _demo_ok: bool = ed.load_sample_project()
	await process_frame
	_expect(
		_demo_ok and ed.get_scenario_language() == "en",
		"G-02: load_sample_project() in EN UI opens built-in demo in en",
	)

	# --- AC 20: Hand & Fit buttons ---
	var hand_btn: Button = graph.get_hand_button()
	var fit_btn: Button = graph.get_fit_button()
	_expect(
		hand_btn.text == "" and hand_btn.icon != null and hand_btn.tooltip_text.contains("Hand")
		and _has_shortcut_key(hand_btn.shortcut, KEY_H, false, false),
		"AC 20: Hand button icon-only, tooltip mentions Hand, shortcut H",
	)
	_expect(
		fit_btn.text == "" and fit_btn.icon != null and fit_btn.tooltip_text.contains("Fit")
		and _has_shortcut_key(fit_btn.shortcut, KEY_1, false, true),
		"AC 20: Fit button icon-only, tooltip mentions Fit, shortcut Shift+1",
	)

	# --- AC 21 & D-03: GraphEdit built-ins hidden, zoom buttons styled, own Snap & Minimap ---
	_expect(
		not graph.show_grid_buttons and not graph.show_arrange_button
		and not graph.show_minimap_button and graph.show_zoom_buttons,
		"AC 21: GraphEdit built-in flags match spec",
	)
	var zoom_btns: Array[Button] = graph.get_zoom_buttons()
	var expected_zoom_tips: Array[String] = ["Zoom out", "Reset zoom", "Zoom in"]
	_expect(
		zoom_btns.size() == 3,
		"D-03: GraphEdit exposes 3 built-in zoom buttons (got %d)" % zoom_btns.size(),
	)
	for zi: int in range(mini(3, zoom_btns.size())):
		var zb: Button = zoom_btns[zi]
		_expect(
			zb.tooltip_text == expected_zoom_tips[zi]
			and zb.theme_type_variation == EvaEditorTheme.VAR_CANVAS_TOOL_BUTTON,
			"D-03: zoom button[%d] tooltip='%s' & CanvasToolButton (got tip='%s', var='%s')"
			% [zi, expected_zoom_tips[zi], zb.tooltip_text, String(zb.theme_type_variation)],
		)
	if zoom_btns.size() == 3:
		var want_pct: String = "%d%%" % roundi(graph.zoom * 100.0)
		_expect(
			zoom_btns[0].icon
			== EvaEditorTheme.icon_sized("zoom-out", EvaEditorTheme.ICON_SIZE_SMALL)
			and zoom_btns[2].icon
			== EvaEditorTheme.icon_sized("zoom-in", EvaEditorTheme.ICON_SIZE_SMALL)
			and zoom_btns[1].icon == null and zoom_btns[1].text == want_pct,
			"D-03: zoom out/in use Lucide icons, reset shows '%s' without stock icon (text='%s')"
			% [want_pct, zoom_btns[1].text],
		)
	var snap_btn: Button = graph.get_snap_button()
	var minimap_btn: Button = graph.get_minimap_button()
	snap_btn.button_pressed = false
	_expect(not graph.snapping_enabled, "AC 21: Snap toggle disables snapping_enabled")
	snap_btn.button_pressed = true
	_expect(graph.snapping_enabled, "AC 21: Snap toggle enables snapping_enabled")
	ed.apply_layout_for_size(Vector2(1600.0, 900.0))
	await process_frame
	minimap_btn.button_pressed = true
	_expect(
		graph.minimap_enabled,
		"AC 21: Minimap toggle enables the minimap (canvas >= 480 x 320)",
	)
	minimap_btn.button_pressed = false
	_expect(not graph.minimap_enabled, "AC 21: Minimap toggle disables minimap")

	# --- AC 22: No quick-add bar; Add menu has 7 types; selecting Speech adds 1 node + history ---
	_expect(ed.find_child("AddBarPanel", true, false) == null, "AC 22: quick-add bar removed")
	var add_popup: PopupMenu = graph.get_add_menu().get_popup()
	var non_sep_ids: Array[int] = []
	for idx: int in range(add_popup.item_count):
		if not add_popup.is_item_separator(idx):
			non_sep_ids.append(add_popup.get_item_id(idx))
	_expect(non_sep_ids == [0, 1, 2, 3, 4, 5, 6], "AC 22: Add menu has 7 node type ids 0..6")
	var before_nodes: int = ed.get_graph_node_count()
	var before_undo: bool = ed.can_undo()
	add_popup.id_pressed.emit(0)
	await process_frame
	var added_id: String = ed.get_selected_node_id()
	var added_nd: NodeDef = ed.get_project().get_episode(ed.get_active_episode_id()).get_node_by_id(
		added_id
	)
	_expect(
		ed.get_graph_node_count() == before_nodes + 1
		and added_nd != null and added_nd.node_type == NodeDef.TYPE_SPEECH
		and ed.can_undo() and (before_undo or ed.can_undo()),
		"AC 22: choosing Speech adds 1 SPEECH node and pushes history",
	)

	# --- AC 23: Shift+A over canvas opens Add popup and creates node at mouse graph pos ---
	var local_pt: Vector2 = Vector2(graph.size.x * 0.5, graph.size.y * 0.5)
	var global_pt: Vector2 = graph.get_global_transform() * local_pt
	var expected_graph_pos: Vector2 = graph.local_to_graph(local_pt)
	ed.get_viewport().warp_mouse(global_pt)
	var mm: InputEventMouseMotion = InputEventMouseMotion.new()
	mm.position = global_pt
	mm.global_position = global_pt
	ed.get_viewport().push_input(mm, true)
	await process_frame
	var shift_a: InputEventKey = InputEventKey.new()
	shift_a.keycode = KEY_A
	shift_a.physical_keycode = KEY_A
	shift_a.shift_pressed = true
	shift_a.pressed = true
	ed.get_viewport().push_input(shift_a, true)
	await process_frame
	_expect(
		add_popup.visible,
		"AC 23: Shift+A over canvas opens Add popup (mouse=%s, graph_rect=%s, focus=%s)"
		% [
			ed.get_viewport().get_mouse_position(),
			graph.get_global_rect(),
			ed.get_viewport().gui_get_focus_owner(),
		],
	)
	add_popup.hide()
	add_popup.id_pressed.emit(0)
	await process_frame
	var at_mouse_id: String = ed.get_selected_node_id()
	var at_mouse_nd: NodeDef = ed \
			.get_project() \
			.get_episode(ed.get_active_episode_id()) \
			.get_node_by_id(at_mouse_id)
	var snap_tol: float = float(graph.snapping_distance) + 1.0
	_expect(
		at_mouse_nd != null and at_mouse_nd.position.distance_to(expected_graph_pos) <= snap_tol,
		"AC 23: Shift+A creates node at mouse graph pos (got %s vs %s, tol %.0f)"
		% [
			at_mouse_nd.position if at_mouse_nd != null else Vector2.ZERO,
			expected_graph_pos,
			snap_tol,
		],
	)

	# --- AC 24: Left panel 5 icon-only tabs fit at 220 px without offset arrows ---
	var left: LeftBrowserPanel = ed.get_left_panel()
	var left_tb: TabBar = left.get_tab_bar()
	var tabs_ok: bool = left.get_tab_count() == 5
	for i: int in range(left.get_tab_count()):
		if (
			not left.get_tab_title(i).is_empty() or left.get_tab_icon(i) == null
			or left_tb.get_tab_tooltip(i).is_empty()
		):
			tabs_ok = false
	_expect(tabs_ok, "AC 24: left TabContainer has 5 icon-only tabs with empty titles & tooltips")
	ed.get_settings().set_left_width(220)
	ed.apply_layout_for_size(Vector2(1280.0, 800.0))
	await process_frame
	_expect(
		not left_tb.get_offset_buttons_visible(),
		"AC 24: all 5 left tabs fit at 220 px without scroll arrows (left w=%.1f)" % left.size.x,
	)

	# --- AC 25: Project with 2 warnings -> Issues badge/tooltip and status bar show 2 ---
	var warn_proj: StoryProject = StoryProject.create_starter("Warn Test")
	var w_ep: EpisodeDef = warn_proj.episodes[0]
	var w_sp: NodeDef = w_ep.get_node_by_id("intro_01")
	w_sp.text_ru = "A".repeat(EvaGraphValidator.SPEECH_CHAR_LIMIT + 10)
	w_sp.text_en = "B".repeat(EvaGraphValidator.SPEECH_CHAR_LIMIT + 10)
	ed.load_project(warn_proj, "")
	var w_issues: Array[Dictionary] = ed.run_validation(false)
	await process_frame
	var w_cnt: int = EvaGraphValidator.count_by_severity(
		w_issues,
		EvaGraphValidator.SEVERITY_WARNING,
	)
	_expect(
		w_cnt == 2 and left.get_issues_badge_count() == 2
		and left.get_issues_dot().visible
		and left.get_issues_dot_color() == EvaEditorTheme.TEXT_WARN
		and left_tb.get_tab_tooltip(4).contains("2") and ed
		.get_status_bar()
		.get_warnings_item()
		.text
		== "2",
		"AC 25: 2 warnings reflected in Issues dot (%s), tooltip (%s) and status bar (%s)"
		% [
			str(left.get_issues_dot().visible),
			left_tb.get_tab_tooltip(4),
			ed.get_status_bar().get_warnings_item().text,
		],
	)

	# --- AC 26: Simulator icon control bar + VSplitContainer ---
	var sim: SimulatorPanel = ed.get_simulator_panel()
	var sim_btns: Array[Button] = sim.get_control_buttons()
	var sim_btns_ok: bool = sim_btns.size() == 4
	for sb: Button in sim_btns:
		if sb == null or sb.text != "" or sb.icon == null or sb.tooltip_text.is_empty():
			sim_btns_ok = false
	_expect(sim_btns_ok, "AC 26: Simulator control bar buttons are icon-only with tooltips")
	var sim_split: VSplitContainer = sim.get_split()
	_expect(
		sim_split != null and sim_split.find_child("VariablesGrid", true, false) != null
		and sim_split.find_child("TranscriptColumn", true, false) != null,
		"AC 26: Simulator transcript and variables sit in a VSplitContainer",
	)

	# --- AC 27: Inspector CHOICE option texts & SPEECH notes are wrapping TextEdits ---
	var _reload_demo: bool = ed.load_sample_project()
	await process_frame
	ed.focus_node("episode_01", "s1_reply")
	await process_frame
	var insp: NodeInspectorPanel = ed.get_inspector_panel()
	var opt_te: TextEdit = insp.find_child("Option1TextEdit", true, false) as TextEdit
	_expect(
		opt_te != null and opt_te.wrap_mode != TextEdit.LINE_WRAPPING_NONE,
		"AC 27: CHOICE option text is wrapping TextEdit",
	)
	ed.focus_node("episode_01", "s1_open_01")
	await process_frame
	var notes_te: TextEdit = insp.find_child("NotesEdit", true, false) as TextEdit
	_expect(
		notes_te != null and notes_te.wrap_mode != TextEdit.LINE_WRAPPING_NONE,
		"AC 27: SPEECH Notes is wrapping TextEdit",
	)

	ed.queue_free()
	await process_frame


func _test_settings_persistence(packed: PackedScene) -> void:
	# --- AC 16: snap_step, left_width, recent, mcp/port persist across re-instantiation ---
	var cfg_path: String = _tmp_root.path_join("persist_settings.cfg")
	var dummy_proj: String = _tmp_root.path_join("recent_demo.story.json")
	var _save_ok: Error = StoryProject.create_starter("Recent").save_to_file(dummy_proj)

	var ed1: EditorMain = await _spawn_editor(packed, cfg_path)
	var s1: EvaEditorSettings = ed1.get_settings()
	s1.set_snap_step(35)
	s1.set_left_width(310)
	s1.push_recent(dummy_proj)
	s1.set_mcp_port(19876)
	ed1.queue_free()
	await process_frame

	var ed2: EditorMain = await _spawn_editor(packed, cfg_path)
	ed2.apply_layout_for_size(Vector2(1600.0, 900.0))
	await process_frame
	_expect(
		ed2.get_graph_edit().snapping_distance == 35,
		"AC 16: snap_step restored (got %d)" % ed2.get_graph_edit().snapping_distance,
	)
	var ws: HSplitContainer = ed2.find_child("Workspace", true, false) as HSplitContainer
	_expect(
		absf(ed2.get_left_panel().size.x - 310.0) <= 4.0,
		"AC 16: left_width restored within +-4 px (got %.1f, split_offset=%d, offsets=%s, sf=%d, ws=%s, cfg=%d)"
		% [
			ed2.get_left_panel().size.x,
			ws.split_offset,
			str(ws.split_offsets),
			ed2.get_left_panel().size_flags_horizontal,
			ws.size,
			ed2.get_settings().get_left_width(),
		],
	)
	_expect(ed2.get_settings().get_recent().has(dummy_proj), "AC 16: paths/recent restored")
	_expect(
		ed2.get_mcp_port() == 19876,
		"AC 16: mcp/port default restored (got %d)" % ed2.get_mcp_port(),
	)
	ed2.queue_free()
	await process_frame


func _test_corrupted_settings(packed: PackedScene) -> void:
	# --- AC 17: Corrupted settings.cfg -> defaults + settings.cfg.bad ---
	var cfg_path: String = _tmp_root.path_join("broken_settings.cfg")
	var f: FileAccess = FileAccess.open(cfg_path, FileAccess.WRITE)
	var _ok: bool = f.store_buffer(PackedByteArray([91, 91, 91, 0, 255, 61, 61, 10]))
	f.close()

	var ed: EditorMain = await _spawn_editor(packed, cfg_path)
	_expect(
		ed.get_settings().recovered_from_bad_file and ed.get_ui_language() == "en",
		"AC 17: corrupted settings starts with defaults",
	)
	_expect(FileAccess.file_exists(cfg_path + ".bad"), "AC 17: corrupted settings renamed to .bad")
	ed.queue_free()
	await process_frame


func _test_headless_default_settings_isolated(packed: PackedScene) -> void:
	# --- AC 18: Headless run with default settings_path does not write user://settings.cfg ---
	var default_abs: String = ProjectSettings.globalize_path(EvaEditorSettings.DEFAULT_PATH)
	var existed_before: bool = FileAccess.file_exists(default_abs)
	var mtime_before: int = FileAccess.get_modified_time(default_abs) if existed_before else 0

	var ed: EditorMain = await _spawn_editor(packed, EvaEditorSettings.DEFAULT_PATH)
	ed.get_settings().set_snap_step(45)
	_expect(
		not ed.get_settings().write_enabled,
		"AC 18: headless default settings has write_enabled=false",
	)
	ed.queue_free()
	await process_frame

	var existed_after: bool = FileAccess.file_exists(default_abs)
	var mtime_after: int = FileAccess.get_modified_time(default_abs) if existed_after else 0
	_expect(
		existed_after == existed_before and mtime_after == mtime_before,
		"AC 18: headless default run did not create or modify user://settings.cfg",
	)


func _test_ru_po_coverage() -> void:
	# --- AC 15: Every tr() in scripts/ui/*.gd (plus validator/csv _t()) has non-empty msgstr in ru.po ---
	var po_text: String = FileAccess.get_file_as_string("res://locale/ru.po")
	var entries: Dictionary[String, String] = _parse_po(po_text)
	_expect(entries.size() > 100, "AC 15: ru.po parsed (%d entries)" % entries.size())

	var tr_rx: RegEx = RegEx.create_from_string("\\b(?:tr|_t)\\(\"((?:[^\"\\\\]|\\\\.)*)\"\\)")
	var files: Array[String] = [
		"res://scripts/validator/graph_validator.gd",
		"res://scripts/importer/csv_episode_importer.gd",
	]
	var ui_dir: DirAccess = DirAccess.open("res://scripts/ui")
	if ui_dir != null:
		for fname: String in ui_dir.get_files():
			if fname.ends_with(".gd"):
				files.append("res://scripts/ui".path_join(fname))

	var missing: Array[String] = []
	for path: String in files:
		var src: String = FileAccess.get_file_as_string(path)
		for m: RegExMatch in tr_rx.search_all(src):
			var msgid: String = m.get_string(1)
			if not entries.has(msgid) or entries[msgid].is_empty():
				missing.append("%s: %s" % [path.get_file(), msgid])
	_expect(
		missing.is_empty(),
		"AC 15: 100%% ru.po coverage for tr()/_t() (missing %d: %s)"
		% [missing.size(), ", ".join(missing.slice(0, 5))],
	)


func _test_user_dir_migration() -> void:
	var old_dir: String = _tmp_root.path_join("old_userdata")
	var new_dir: String = _tmp_root.path_join("new_userdata")
	var _m1: Error = DirAccess.make_dir_recursive_absolute(old_dir.path_join("voice_packs/demo"))
	var _m2: Error = DirAccess.make_dir_recursive_absolute(old_dir.path_join("logs"))
	var _m3: Error = DirAccess.make_dir_recursive_absolute(new_dir)
	_write_file(old_dir.path_join("voice_packs/demo/clip.wav"), "wavdata")
	_write_file(old_dir.path_join("existing.txt"), "old")
	_write_file(old_dir.path_join("logs/godot.log"), "skip")
	_write_file(new_dir.path_join("existing.txt"), "new")

	var n1: int = EvaUserDirMigration.migrate(old_dir, new_dir)
	_expect(n1 == 1, "Migration: copied 1 file, skipped logs and existing (got %d)" % n1)
	_expect(
		FileAccess.get_file_as_string(new_dir.path_join("voice_packs/demo/clip.wav")) == "wavdata",
		"Migration: voice_packs file copied",
	)
	_expect(
		FileAccess.get_file_as_string(new_dir.path_join("existing.txt")) == "new",
		"Migration: existing file in target not overwritten",
	)
	_expect(
		not FileAccess.file_exists(new_dir.path_join("logs/godot.log")),
		"Migration: logs directory skipped",
	)
	_expect(
		FileAccess.file_exists(new_dir.path_join(EvaUserDirMigration.MARKER_FILE)),
		"Migration: marker written",
	)
	var n2: int = EvaUserDirMigration.migrate(old_dir, new_dir)
	_expect(n2 == 0, "Migration: second run is a no-op")


static func _write_file(path: String, text: String) -> void:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		var _ok: bool = f.store_string(text)
		f.close()


static func _parse_po(po_text: String) -> Dictionary[String, String]:
	var out: Dictionary[String, String] = { }
	var id_rx: RegEx = RegEx.create_from_string("^msgid \"((?:[^\"\\\\]|\\\\.)*)\"$")
	var str_rx: RegEx = RegEx.create_from_string("^msgstr \"((?:[^\"\\\\]|\\\\.)*)\"$")
	var cur_id: String = ""
	var have_id: bool = false
	for line: String in po_text.split("\n"):
		var trimmed: String = line.strip_edges()
		var m_id: RegExMatch = id_rx.search(trimmed)
		if m_id != null:
			cur_id = m_id.get_string(1)
			have_id = true
			continue
		var m_str: RegExMatch = str_rx.search(trimmed)
		if m_str != null and have_id:
			if not cur_id.is_empty():
				out[cur_id] = m_str.get_string(1)
			have_id = false
	return out


static func _has_shortcut_key(sc: Shortcut, key: Key, ctrl: bool, shift: bool) -> bool:
	if sc == null:
		return false
	for ev: Variant in sc.events:
		if ev is InputEventKey:
			var k: InputEventKey = ev
			var has_ctrl: bool = k.command_or_control_autoremap or k.ctrl_pressed
			if k.keycode == key and has_ctrl == ctrl and k.shift_pressed == shift:
				return true
	return false


func _scan_cyrillic_ui(node: Node, offenders: Array[String]) -> void:
	if node is FileDialog or node is EvaGraphNode:
		return
	if node is ItemList:
		# Left browser lists contain scenario content (titles, actors, etc.).
		return
	if (
		node is OptionButton
		and (node.name == "UiLanguageOption" or node.name == "ScenarioLanguageOption")
	):
		# Native language autonyms (e.g. "Русский") are intentionally project/native data (§15.18.1).
		return
	if node is LineEdit or node is TextEdit:
		# Scenario data text is excluded, but check UI placeholder_text if translated.
		var ph: String = (
			(node as LineEdit).placeholder_text
			if node is LineEdit
			else (node as TextEdit).placeholder_text
		)
		if _has_cyrillic(ph):
			offenders.append("%s.placeholder=%s" % [node.name, ph])
		return
	if node is Label:
		var lbl: Label = node as Label
		# Skip scenario content labels inside Simulator transcript & DocTitle project name.
		if node.name != "NameLabel" and not _is_inside_transcript(node) and _has_cyrillic(lbl.text):
			offenders.append("%s=%s" % [node.name, lbl.text])
	elif node is Button:
		var btn: Button = node as Button
		if not _is_inside_transcript(node) and _has_cyrillic(btn.text):
			offenders.append("%s=%s" % [node.name, btn.text])
		if not _is_inside_transcript(node) and _has_cyrillic(btn.tooltip_text):
			offenders.append("%s.tip=%s" % [node.name, btn.tooltip_text])
	elif node is TabContainer:
		var tc: TabContainer = node as TabContainer
		var tb: TabBar = tc.get_tab_bar()
		for i: int in range(tc.get_tab_count()):
			if _has_cyrillic(tc.get_tab_title(i)):
				offenders.append("%s.tab[%d]=%s" % [node.name, i, tc.get_tab_title(i)])
			if _has_cyrillic(tb.get_tab_tooltip(i)):
				offenders.append("%s.tabtip[%d]=%s" % [node.name, i, tb.get_tab_tooltip(i)])
	for child: Node in node.get_children():
		_scan_cyrillic_ui(child, offenders)


static func _is_inside_transcript(node: Node) -> bool:
	var p: Node = node.get_parent()
	while p != null:
		if p.name == "TranscriptColumn" or p.name == "VariablesGrid":
			return true
		p = p.get_parent()
	return false


static func _has_cyrillic(text: String) -> bool:
	for i: int in range(text.length()):
		var code: int = text.unicode_at(i)
		if (code >= 0x0400 and code <= 0x04FF) or (code >= 0x0500 and code <= 0x052F):
			return true
	return false


func _find_language_pickers(node: Node, out: Array[OptionButton]) -> void:
	if node is EvaSettingsDialog and not (node as EvaSettingsDialog).visible:
		return
	if node is OptionButton:
		var opt: OptionButton = node as OptionButton
		var has_ru: bool = false
		var has_en: bool = false
		for i: int in range(opt.item_count):
			var txt: String = opt.get_item_text(i).to_lower()
			var meta: String = str(opt.get_item_metadata(i)).to_lower()
			if txt.contains("russian") or txt.contains("русск") or meta == "ru":
				has_ru = true
			if txt.contains("english") or txt.contains("англ") or meta == "en":
				has_en = true
		if has_ru and has_en:
			out.append(opt)
	for child: Node in node.get_children():
		_find_language_pickers(child, out)


static func _find_free_port() -> int:
	for port: int in range(28765, 28820):
		var srv: TCPServer = TCPServer.new()
		if srv.listen(port, "127.0.0.1") == OK:
			srv.stop()
			return port
	return 0


static func _remove_dir_recursive(abs_dir: String) -> void:
	if not DirAccess.dir_exists_absolute(abs_dir):
		return
	var d: DirAccess = DirAccess.open(abs_dir)
	if d == null:
		return
	d.include_hidden = true
	for f: String in d.get_files():
		var _rm: Error = DirAccess.remove_absolute(abs_dir.path_join(f))
	for sub: String in d.get_directories():
		_remove_dir_recursive(abs_dir.path_join(sub))
	var _rmd: Error = DirAccess.remove_absolute(abs_dir)


func _test_castbolt_ui_system(packed: PackedScene) -> void:
	# 1. Local SIL OFL 1.1 font bundle loads cleanly (from source or exported .pck)
	var base_f: Font = EvaEditorTheme.base_font()
	var bold_f: Font = EvaEditorTheme.bold_font()
	var mono_f: Font = EvaEditorTheme.mono_font()
	var brand_f: Font = EvaEditorTheme.brand_font()
	_expect(
		base_f != null and base_f != ThemeDB.fallback_font,
		"Castbolt: base_font (IBM Plex Sans) loads",
	)
	_expect(
		bold_f != null and bold_f != ThemeDB.fallback_font,
		"Castbolt: bold_font (IBM Plex Sans SemiBold) loads",
	)
	_expect(
		mono_f != null and mono_f != ThemeDB.fallback_font,
		"Castbolt: mono_font (IBM Plex Mono) loads",
	)
	_expect(
		brand_f != null and brand_f != ThemeDB.fallback_font,
		"Castbolt: brand_font (Archivo Black) loads",
	)
	_expect(
		base_f != bold_f and base_f != mono_f and base_f != brand_f,
		"Castbolt: 4 distinct font resources",
	)

	# 2. Approved Castbolt Product Palette v2 tokens
	_expect(
		EvaEditorTheme.ACCENT == Color("#709B91"),
		"Castbolt: ACCENT is Oxidized Copper #709B91",
	)
	_expect(
		EvaEditorTheme.ACCENT_FILL == Color("#3F635B"),
		"Castbolt: ACCENT_FILL is Deep Patina #3F635B",
	)
	_expect(EvaEditorTheme.BG_BASE == Color("#161614"), "Castbolt: BG_BASE is #161614")
	_expect(
		EvaEditorTheme.RADIUS_PANEL == 0 and EvaEditorTheme.RADIUS_CARD == 0,
		"Castbolt: panel/card radius is 0 px",
	)
	_expect(EvaEditorTheme.RADIUS <= 2, "Castbolt: control radius <= 2 px")

	# 3. Theme audit: zero BRAND_ACCENT (#F5C400) and zero drop shadows on working controls
	var built: Theme = EvaEditorTheme.build_theme()
	var yellow_violations: Array[String] = []
	var shadow_violations: Array[String] = []
	for type_name: String in built.get_stylebox_type_list():
		for sb_name: String in built.get_stylebox_list(type_name):
			var sb: StyleBox = built.get_stylebox(sb_name, type_name)
			if sb is StyleBoxFlat:
				var flat: StyleBoxFlat = sb as StyleBoxFlat
				if (
					flat.bg_color == EvaEditorTheme.BRAND_ACCENT
					or flat.border_color == EvaEditorTheme.BRAND_ACCENT
				):
					yellow_violations.append("%s.%s" % [type_name, sb_name])
				if flat.shadow_size > 0:
					shadow_violations.append("%s.%s" % [type_name, sb_name])
	for type_name: String in built.get_color_type_list():
		for col_name: String in built.get_color_list(type_name):
			if built.get_color(col_name, type_name) == EvaEditorTheme.BRAND_ACCENT:
				yellow_violations.append("%s.color.%s" % [type_name, col_name])
	_expect(
		yellow_violations.is_empty(),
		"Castbolt: zero Safety Yellow #F5C400 in working theme (%s)" % ", ".join(yellow_violations),
	)
	_expect(
		shadow_violations.is_empty(),
		"Castbolt: zero drop shadows in working theme (%s)" % ", ".join(shadow_violations),
	)

	# 4. Industrial Foundry graph cards for all 7 node categories
	var all_types: Array[String] = [
		NodeDef.TYPE_START,
		NodeDef.TYPE_SPEECH,
		NodeDef.TYPE_CHOICE,
		NodeDef.TYPE_BRANCH,
		NodeDef.TYPE_SET_VAR,
		NodeDef.TYPE_COMMAND,
		NodeDef.TYPE_END,
	]
	var proj: StoryProject = StoryProject.new()
	for nt: String in all_types:
		var nd: NodeDef = NodeDef.new()
		nd.id = "cb_%s" % nt
		nd.node_type = nt
		var gn: EvaGraphNode = EvaGraphNode.new()
		gn.setup_from_def(nd, proj)
		var tb_sb: StyleBoxFlat = gn.get_theme_stylebox("titlebar") as StyleBoxFlat
		var tb_sel_sb: StyleBoxFlat = gn.get_theme_stylebox("titlebar_selected") as StyleBoxFlat
		var body_sb: StyleBoxFlat = gn.get_theme_stylebox("panel") as StyleBoxFlat
		var expected_cat: Color = EvaEditorTheme.get_node_header_color(nt)
		_expect(
			tb_sb != null and tb_sb.bg_color == Color("#272723"),
			"Castbolt node [%s]: unified #272723 header" % nt,
		)
		_expect(
			tb_sel_sb != null and tb_sel_sb.bg_color == Color("#34342F"),
			"Castbolt node [%s]: selected #34342F header" % nt,
		)
		_expect(
			tb_sb != null and tb_sb.border_width_top == 3 and tb_sb.border_color == expected_cat,
			"Castbolt node [%s]: 3 px category top stripe" % nt,
		)
		var zero_radii: bool = (
			tb_sb != null and body_sb != null and tb_sb.corner_radius_top_left == 0
			and tb_sb.corner_radius_top_right == 0 and tb_sb.corner_radius_bottom_left == 0
			and tb_sb.corner_radius_bottom_right == 0 and body_sb.corner_radius_top_left == 0
			and body_sb.corner_radius_top_right == 0
			and body_sb.corner_radius_bottom_left == 0 and body_sb.corner_radius_bottom_right == 0
			and tb_sb.shadow_size == 0 and body_sb.shadow_size == 0
		)
		_expect(zero_radii, "Castbolt node [%s]: 0 px radii and 0 shadow" % nt)
		var marker: PanelContainer = gn.get_category_marker()
		var marker_icon: TextureRect = gn.get_category_icon()
		var marker_sb: StyleBoxFlat = (
			marker.get_theme_stylebox("panel") as StyleBoxFlat if marker != null else null
		)
		_expect(
			marker != null and marker.custom_minimum_size == Vector2(16.0, 16.0)
			and marker_sb != null and marker_sb.bg_color == expected_cat
			and marker_sb.corner_radius_top_left == 0
			and marker_icon != null and marker_icon.texture != null,
			"Castbolt node [%s]: 16x16 square category marker with icon" % nt,
		)
		gn.free()

	# 5. Brand Anchor strictly inside AboutDialog
	var cfg_path: String = _tmp_root.path_join("castbolt_about.cfg")
	var ed: EditorMain = await _spawn_editor(packed, cfg_path)
	var about: EvaAboutDialog = ed.get_about_dialog()
	var anchor: Node = about.find_child("BrandAnchor", true, false)
	var mark: TextureRect = about.find_child("CastboltMark", true, false) as TextureRect
	var wordmark: Label = about.find_child("CastboltWordmark", true, false) as Label
	var tagline: Label = about.find_child("CastboltTagline", true, false) as Label
	_expect(anchor != null, "Castbolt: AboutDialog has BrandAnchor")
	_expect(
		mark != null and mark.texture != null,
		"Castbolt: AboutDialog CastboltMark texture loads",
	)
	_expect(wordmark != null and wordmark.text == "CASTBOLT", "Castbolt: AboutDialog wordmark")
	_expect(
		tagline != null and tagline.text == "GAMES & DEV TOOLS",
		"Castbolt: AboutDialog tagline",
	)
	_expect(
		about.get_text_content().contains("SIL OFL 1.1"),
		"Castbolt: AboutDialog license lists SIL OFL 1.1 fonts",
	)
	ed.queue_free()
	await process_frame

# --- Addendum 0.4.0 (spec §15.1): shared dialog chrome ---------------------------------------


func _collect_accept_dialogs(node: Node, out: Array[AcceptDialog]) -> void:
	for child: Node in node.get_children(true):
		if child is AcceptDialog:
			out.append(child as AcceptDialog)
		_collect_accept_dialogs(child, out)


## Opens `dlg` the way the app does and waits for its layout.
func _open_like_app(ed: EditorMain, dlg: AcceptDialog) -> void:
	if dlg == ed.get_settings_dialog():
		ed.open_settings_dialog()
	elif dlg == ed.get_about_dialog():
		ed.open_about_dialog()
	elif dlg == ed.get_shortcuts_dialog():
		ed.open_shortcuts_dialog()
	elif dlg is FileDialog:
		dlg.popup_centered(EditorMain.FILE_DIALOG_SIZE)
	else:
		dlg.popup_centered()
	await process_frame
	await process_frame
	await process_frame


func _chrome_error(dlg: AcceptDialog) -> String:
	var chrome: EvaDialogChrome = EvaDialogChrome.of(dlg)
	if chrome == null:
		return "no chrome"
	if not dlg.borderless:
		return "not borderless"
	var bar: PanelContainer = chrome.get_title_bar()
	var footer: PanelContainer = chrome.get_footer()
	var close: Button = chrome.get_close_button()
	if roundi(bar.size.y) != EvaEditorTheme.DIALOG_TITLE_H:
		return "title bar %.0f px" % bar.size.y
	if footer.size.y < float(EvaEditorTheme.DIALOG_FOOTER_H) - 0.5:
		return "footer %.0f px" % footer.size.y
	if close.size != Vector2(28.0, 28.0):
		return "close %s" % close.size
	var right_gap: float = bar.size.x - (close.position.x + close.size.x)
	if absf(right_gap - float(EvaDialogChrome.CLOSE_RIGHT)) > 0.5:
		return "close right margin %.1f" % right_gap
	if close.focus_mode != Control.FOCUS_ALL:
		return "close not FOCUS_ALL"
	if close.tooltip_text != "Close (Esc)":
		return "close tooltip '%s'" % close.tooltip_text
	if chrome.get_title_label().text != dlg.title:
		return "title '%s' != '%s'" % [chrome.get_title_label().text, dlg.title]
	var ok: Button = dlg.get_ok_button()
	var ok_right: float = ok.get_global_position().x + ok.size.x
	var want_right: float = float(dlg.size.x - 1 - EvaEditorTheme.SP_24)
	if absf(ok_right - want_right) > 0.5:
		return "Primary right edge %.1f, want %.1f" % [ok_right, want_right]
	if ok.custom_minimum_size.x < 88.0 or ok.size.y < 32.0:
		return "Primary %s under 88 x 32" % ok.size
	if ok.get_parent() != chrome.get_footer_row():
		return "Primary not in FooterRow"
	return ""


func _test_addendum_dialog_chrome(packed: PackedScene) -> void:
	var ed: EditorMain = await _spawn_editor(packed, _tmp_root.path_join("chrome.cfg"))
	ed.apply_layout_for_size(Vector2(1600.0, 900.0))
	await process_frame
	var dialogs: Array[AcceptDialog] = []
	_collect_accept_dialogs(ed, dialogs)
	_expect(dialogs.size() >= 9, "§15.1: found %d dialogs (>= 9)" % dialogs.size())
	var bad: Array[String] = []
	for dlg: AcceptDialog in dialogs:
		if dlg.get_parent() is FileDialog:
			continue
		await _open_like_app(ed, dlg)
		var err: String = _chrome_error(dlg)
		if not err.is_empty():
			bad.append("%s: %s" % [dlg.name, err])
		dlg.hide()
		await process_frame
	_expect(
		bad.is_empty(),
		"§15.1: title bar 40, footer >= 56, close 28 x 28 at right 12, FOCUS_ALL, Primary "
		+ "right edge W - 25 on every dialog (%s)" % "; ".join(PackedStringArray(bad)),
	)

	# FileDialog sub-dialogs (overwrite, new folder, errors) carry the chrome and a fitter.
	var subs_bad: Array[String] = []
	for dlg: AcceptDialog in dialogs:
		if dlg.get_parent() is FileDialog:
			if EvaDialogChrome.of(dlg) == null or EvaDialogFit.of(dlg) == null:
				subs_bad.append(dlg.name)
	_expect(
		subs_bad.is_empty(),
		"§15.1: FileDialog sub-dialogs have chrome and fitter (missing: %s)"
		% ", ".join(PackedStringArray(subs_bad)),
	)

	# Close button and Esc path: hide and emit canceled.
	var about: EvaAboutDialog = ed.get_about_dialog()
	await _open_like_app(ed, about)
	var canceled: Array[int] = [0]
	var _cc: int = about.canceled.connect(
		func() -> void:
			canceled[0] += 1,
	)
	EvaDialogChrome.of(about).get_close_button().pressed.emit()
	await process_frame
	_expect(
		not about.visible and canceled[0] == 1,
		"§15.1: the title-bar close button closes like Esc (visible=%s, canceled=%d)"
		% [about.visible, canceled[0]],
	)

	# About is 480 wide in EN and RU.
	for lang: String in ["en", "ru"]:
		ed.set_ui_language(lang)
		await process_frame
		await _open_like_app(ed, about)
		_expect(
			about.size.x == 480,
			"§15.1: About width is 480 in %s (got %d)" % [lang, about.size.x],
		)
		about.hide()
		await process_frame
	ed.set_ui_language("en")
	await process_frame

	# Settings: H = 40 + body + 56 (+ 2 px frame), capped ONLY by host_h - 32 (R-P1-01).
	var settings: EvaSettingsDialog = ed.get_settings_dialog()
	_expect(
		settings.get_fit().max_height == 0,
		"R-P1-01: SettingsDialog has no artificial height cap (max_height=%d)"
		% settings.get_fit().max_height,
	)
	var heights: Array[int] = []
	var orig_scale: float = root.content_scale_factor
	for factor: float in [1.0, 900.0 / 1080.0]:
		root.content_scale_factor = factor
		await process_frame
		await _open_like_app(ed, settings)
		var body_h: int = ceili(
			EvaDialogChrome.of(settings).get_body().get_combined_minimum_size().y
		)
		var inner: Control = settings.get_body_scroll().get_child(0) as Control
		var inner_h: int = ceili(inner.get_combined_minimum_size().y)
		var capped: bool = settings.get_body_scroll().size.y + 0.5 < float(inner_h)
		var host_h: int = EvaDialogFit.host_rect(settings).size.y
		var full_h: int = 2 + EvaEditorTheme.DIALOG_TITLE_H + inner_h + EvaEditorTheme.DIALOG_FOOTER_H
		if full_h <= host_h - 32:
			_expect(
				not capped and settings.size.y == full_h,
				"R-P1-01: Settings fits without scrollbar on tall host (size=%d, full=%d, host_h=%d, scale=%.2f)"
				% [settings.size.y, full_h, host_h, factor],
			)
		else:
			_expect(
				settings.size.y <= host_h - 32,
				"R-P1-01: Settings capped to host_h - 32 on short host (size=%d, host_h=%d, scale=%.2f)"
				% [settings.size.y, host_h, factor],
			)
		_expect(
			capped
			or settings.size.y
			== 2 + EvaEditorTheme.DIALOG_TITLE_H + body_h + EvaEditorTheme.DIALOG_FOOTER_H,
			"§15.1: Settings H %d = 40 + body %d + 56 + frame, no empty band (scale %.2f)"
			% [settings.size.y, body_h, factor],
		)
		_expect(settings.size.x == 640, "§15.1: Settings width 640 (got %d)" % settings.size.x)
		heights.append(settings.size.y)
		settings.hide()
		await process_frame
	root.content_scale_factor = orig_scale
	await process_frame
	_expect(
		heights.size() == 2 and heights[0] == heights[1],
		"§15.1: Settings height identical at 1600x900 and 1920x1080 (%s)" % str(heights),
	)

	# Enter activates Primary when focus is not on a button or text field.
	await _open_like_app(ed, about)
	var confirmed: Array[int] = [0]
	var _cf: int = about.confirmed.connect(
		func() -> void:
			confirmed[0] += 1,
	)
	about.get_metadata_table().focus_mode = Control.FOCUS_ALL
	about.get_metadata_table().grab_focus()
	var enter: InputEventKey = InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	about.window_input.emit(enter)
	await process_frame
	_expect(
		confirmed[0] == 1 and not about.visible,
		"§15.1: Enter activates Primary (confirmed=%d, visible=%s)" % [confirmed[0], about.visible],
	)
	about.get_metadata_table().focus_mode = Control.FOCUS_NONE

	# Initial focus: Settings -> first body input (interface language).
	await _open_like_app(ed, settings)
	_expect(
		settings.get_ui_language_option().has_focus(),
		"§15.1: Settings opens with focus on its first input",
	)
	settings.hide()
	await process_frame

	# P2-4: the Settings config path is Mono 12 muted with ~ for $HOME.
	var path_lbl: Label = settings.get_path_label()
	_expect(
		path_lbl != null and path_lbl.get_theme_font("font") == EvaEditorTheme.mono_font()
		and path_lbl.get_theme_font_size("font_size") == 12
		and path_lbl.get_theme_color("font_color") == EvaEditorTheme.TEXT_MUTED
		and path_lbl.get_parent() == EvaDialogChrome.of(settings).get_footer_meta(),
		"P2-4: Settings footer path is Mono 12 TEXT_MUTED in FooterMeta",
	)
	var home: String = OS.get_environment("HOME")
	_expect(
		home.is_empty() or EvaSettingsDialog.tidy_path(home + "/.local/x.cfg") == "~/.local/x.cfg",
		"P2-4: home directory shown as ~",
	)
	var mono: Font = EvaEditorTheme.mono_font()
	var long_path: String = "~/.local/share/godot/app_userdata/Eva Creator/settings.cfg"
	var short: String = EvaSettingsDialog.middle_ellipsis(long_path, mono, 12, 160.0)
	_expect(
		short.contains("…") and short.begins_with("~/") and short.ends_with(".cfg")
		and mono.get_string_size(short, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x <= 160.0,
		"P2-4: long path is cut in the middle ('%s')" % short,
	)

	# P2-14: a capped body's scrollbar sits 4 px inside the frame.
	var body: MarginContainer = EvaDialogChrome.of(settings).get_body()
	_expect(
		body.get_theme_constant("margin_right") == EvaDialogChrome.SCROLL_INSET
		and body.get_child(0) == settings.get_body_scroll(),
		"P2-14: Settings scroll body is inset 4 px from the frame",
	)
	ed.queue_free()
	await process_frame


## P0-02: auto layout at zoom != 100 % keeps every node at the current scale, during and after.
func _test_addendum_auto_layout_zoom(packed: PackedScene) -> void:
	var ed: EditorMain = await _spawn_editor(packed, _tmp_root.path_join("layout_zoom.cfg"))
	ed.apply_layout_for_size(Vector2(1600.0, 900.0))
	var _loaded: bool = ed.load_sample_project()
	await process_frame
	await process_frame
	var ge: EvaGraphEdit = ed.get_graph_edit()
	ge.zoom = 0.6
	await process_frame
	ed.animate_auto_layout()
	var bad: Array[String] = []
	for frame: int in range(30):
		await process_frame
		for child: Node in ge.get_children():
			var gn: EvaGraphNode = child as EvaGraphNode
			if gn != null and not gn.scale.is_equal_approx(Vector2(ge.zoom, ge.zoom)):
				bad.append("frame %d %s scale %s" % [frame, gn.name, gn.scale])
				break
	_expect(
		bad.is_empty(),
		"P0-02: node scale equals zoom 0.6 during and after auto layout (%s)"
		% ", ".join(PackedStringArray(bad.slice(0, 3))),
	)
	ed.queue_free()
	await process_frame


## §15.2 minimap: size steps, disabled state below 480 x 320, flat theme, one control.
func _test_addendum_minimap(packed: PackedScene) -> void:
	var sizes: Dictionary[int, Vector2] = {
		502: Vector2(160, 100),
		726: Vector2(176, 112),
		818: Vector2(192, 120),
		960: Vector2(240, 152),
		1400: Vector2(240, 152),
	}
	var size_bad: Array[String] = []
	for cw: int in sizes:
		var got: Vector2 = EvaGraphEdit.minimap_size_for(float(cw))
		if got != sizes[cw]:
			size_bad.append("%d -> %s" % [cw, got])
	_expect(
		size_bad.is_empty(),
		"§15.2: minimap size table 502/726/818/960 (%s)" % ", ".join(PackedStringArray(size_bad)),
	)
	var ed: EditorMain = await _spawn_editor(packed, _tmp_root.path_join("minimap.cfg"))
	ed.apply_layout_for_size(Vector2(1600.0, 900.0))
	await process_frame
	var ge: EvaGraphEdit = ed.get_graph_edit()
	var btn: Button = ge.get_minimap_button()
	btn.button_pressed = true
	await process_frame
	_expect(
		ge.minimap_enabled and ge.minimap_size == EvaGraphEdit.minimap_size_for(ge.size.x)
		and btn.tooltip_text == "Hide minimap (M)" and not btn.disabled,
		"§15.2: minimap on at canvas %s, size %s, tooltip '%s'"
		% [ge.size, ge.minimap_size, btn.tooltip_text],
	)
	_expect(
		btn.shortcut != null and btn.shortcut_context == ge,
		"§15.2: M toggles the minimap while the canvas has focus",
	)
	# Narrow canvas: disabled, hidden, reason in the tooltip, intent kept.
	ge.size = Vector2(470.0, ge.size.y)
	await process_frame
	_expect(
		btn.disabled and not ge.minimap_enabled and btn.button_pressed
		and btn.tooltip_text
		== "Minimap needs a canvas at least 480 × 320 px. Widen the window or narrow the side panels.",
		"§15.2: canvas 470 px wide disables the button with the reason (disabled=%s, tip='%s')"
		% [btn.disabled, btn.tooltip_text],
	)
	ed.apply_layout_for_size(Vector2(1601.0, 900.0))
	await process_frame
	await process_frame
	_expect(
		not btn.disabled and ge.minimap_enabled,
		"§15.2: minimap comes back when the canvas is wide enough again",
	)
	btn.button_pressed = false
	await process_frame
	_expect(btn.tooltip_text == "Minimap (M)", "§15.2: tooltip 'Minimap (M)' when off")
	var panel_sb: StyleBoxFlat = ge.get_theme_stylebox("panel", "GraphEditMinimap") as StyleBoxFlat
	var node_sb: StyleBoxFlat = ge.get_theme_stylebox("node", "GraphEditMinimap") as StyleBoxFlat
	var cam_sb: StyleBoxFlat = ge.get_theme_stylebox("camera", "GraphEditMinimap") as StyleBoxFlat
	_expect(
		panel_sb != null and panel_sb.corner_radius_top_left == 0
		and panel_sb.bg_color == EvaEditorTheme.SURFACE_RAISED and node_sb != null
		and node_sb.border_color == EvaEditorTheme.BORDER_ON_RAISED
		and cam_sb != null and not cam_sb.draw_center
		and cam_sb.border_color == EvaEditorTheme.ACCENT and ge.minimap_opacity == 1.0,
		"§15.2: GraphEditMinimap theme flat, square, outlined nodes, accent camera, opacity 1.0",
	)
	_expect(
		ed.get_settings_dialog().find_child("MinimapCheck", true, false) == null,
		"P2-5: Settings has no MinimapCheck; the toolbar toggle is the only control",
	)
	ed.queue_free()
	await process_frame


## §15.3: the top-bar select is the scenario language: scroll-text icon, code in Mono caps 11,
## autonyms in the popup, never translated.
func _test_addendum_scenario_language(packed: PackedScene) -> void:
	var ed: EditorMain = await _spawn_editor(packed, _tmp_root.path_join("scen_lang.cfg"))
	ed.set_ui_language("ru")
	ed.set_scenario_language("en")
	await process_frame
	var opt: OptionButton = ed.get_scenario_language_option()
	var icon_img: Image = opt.icon.get_image() if opt.icon != null else null
	var want_img: Image = EvaEditorTheme \
			.icon_sized("scroll-text", EvaEditorTheme.ICON_SIZE_SMALL) \
			.get_image()
	_expect(
		icon_img != null and want_img != null and icon_img.get_data() == want_img.get_data(),
		"§15.3: ScenarioLanguageOption icon is scroll-text",
	)
	_expect(
		opt.text == "EN" and opt.get_theme_font_size("font_size") == 11
		and opt.get_theme_font("font") == EvaEditorTheme.caps_font()
		and opt.auto_translate_mode == Node.AUTO_TRANSLATE_MODE_DISABLED,
		"§15.3: label 'EN' in Mono caps 11 in an RU UI with an EN scenario (got '%s')" % opt.text,
	)
	var items: Array[String] = []
	for i: int in range(opt.item_count):
		items.append(opt.get_item_text(i))
	_expect(
		items.size() == 4 and items[0] == "RU — Русский · исходный"
		and items[1].begins_with("EN — English")
		and opt.get_popup().is_item_separator(2) and items[3] == "Управление языками…",
		"§15.3 / §15.18.4: popup items are autonyms in project order + separator + Manage (%s)"
		% str(items),
	)
	_expect(
		opt.tooltip_text.begins_with("Язык сценария: English (EN)\n"),
		"§15.3 / F-P2-05: RU tooltip uses uppercase code (EN) (got '%s')"
		% opt.tooltip_text.left(40),
	)
	# F-P1-01: popup items are never radio_checkable or checkable; only active item has check icon.
	var popup: PopupMenu = opt.get_popup()
	popup.about_to_popup.emit()
	await process_frame
	var check_bytes: PackedByteArray = EvaEditorTheme \
			.icon_sized("check", EvaEditorTheme.ICON_SIZE_SMALL) \
			.get_image() \
			.get_data()
	var any_checkable: bool = false
	var check_indices: Array[int] = []
	for i: int in range(popup.item_count):
		if popup.is_item_radio_checkable(i) or popup.is_item_checkable(i):
			any_checkable = true
		if not popup.is_item_separator(i):
			var ic: Texture2D = popup.get_item_icon(i)
			if ic != null and ic.get_image() != null and ic.get_image().get_data() == check_bytes:
				check_indices.append(i)
	_expect(
		not any_checkable and check_indices == ([opt.selected] as Array[int]),
		"F-P1-01: ScenarioLanguageOption popup has no checkable/radio items and check icon only on active item (selected=%d, checks=%s)"
		% [opt.selected, str(check_indices)],
	)
	ed.set_ui_language("en")
	await process_frame
	_expect(
		opt.tooltip_text.begins_with("Scenario language: English (EN)\n"),
		"F-P2-05: EN tooltip uses uppercase code (EN) (got '%s')" % opt.tooltip_text.left(40),
	)
	ed.queue_free()
	await process_frame


## §15.4 (B-04): the UI-scale cap table and the layout at the minimum logical window.
func _test_addendum_ui_scale_cap(packed: PackedScene) -> void:
	var wins: Array[Vector2i] = [
		Vector2i(1280, 800),
		Vector2i(1440, 960),
		Vector2i(1920, 1080),
		Vector2i(1920, 1080),
		Vector2i(2560, 1600),
		Vector2i(1280, 800),
	]
	var chosen: Array[float] = [1.5, 1.5, 1.5, 2.0, 2.0, 1.0]
	var want: Array[float] = [1.2, 1.35, 1.5, 1.65, 2.0, 1.0]
	var bad: Array[String] = []
	for i: int in range(wins.size()):
		var got: float = EditorMain.compute_effective_ui_scale(chosen[i], wins[i])
		if absf(got - want[i]) > 0.001:
			bad.append("%s @ %.2f -> %.3f (want %.2f)" % [wins[i], chosen[i], got, want[i]])
	_expect(bad.is_empty(), "§15.4: scale cap table (%s)" % "; ".join(PackedStringArray(bad)))
	_expect(
		is_equal_approx(EditorMain.compute_effective_ui_scale(1.5, Vector2i(900, 500)), 1.0),
		"§15.4: the effective scale never drops below 100 %",
	)

	var ed: EditorMain = await _spawn_editor(packed, _tmp_root.path_join("scale_cap.cfg"))
	var dlg: EvaSettingsDialog = ed.get_settings_dialog()
	var hint: Label = dlg.get_scale_hint()
	dlg.set_scale_cap(120, 150)
	_expect(
		hint.text == "Using 120%: the window is too small for 150%."
		and hint.get_theme_color("font_color") == EvaEditorTheme.TEXT_WARN
		and hint.get_theme_font_size("font_size") == 12,
		"§15.4: capped hint in TEXT_WARN 12 ('%s')" % hint.text,
	)
	ed.set_ui_language("ru")
	await process_frame
	_expect(
		hint.text == "Сейчас 120%: окно слишком маленькое для 150%.",
		"§15.4: capped hint RU ('%s')" % hint.text,
	)
	dlg.set_scale_cap(150, 150)
	await process_frame
	_expect(
		hint.get_theme_color("font_color") == EvaEditorTheme.TEXT_MUTED
		and hint.text == EvaSettingsDialog.SCALE_HINT,
		"§15.4: uncapped hint returns to the default ('%s')" % hint.text,
	)

	var min_size: Vector2 = Vector2(EvaEditorTheme.MIN_LOGICAL_SIZE)
	for lang: String in ["en", "ru"]:
		ed.set_ui_language(lang)
		ed.apply_layout_for_size(min_size)
		await process_frame
		await process_frame
		var ge: EvaGraphEdit = ed.get_graph_edit()
		var menu: Control = ge.get_menu_hbox().get_parent_control()
		var menu_right: float = menu.get_global_rect().end.x - ge.get_global_rect().position.x
		var insp: Rect2 = ed.get_right_tabs().get_global_rect()
		_expect(
			menu_right <= ge.size.x - 8.0 and ge.get_snap_button().is_visible_in_tree()
			and ge.get_minimap_button().is_visible_in_tree()
			and menu.get_global_rect().end.x <= insp.position.x,
			"§15.4 (%s): canvas toolbar fits at 1056x640 (right %.1f, canvas %.1f, inspector x %.1f)"
			% [lang, menu_right, ge.size.x, insp.position.x],
		)
	ed.set_ui_language("en")
	ed.apply_layout_for_size(Vector2(1600.0, 900.0))
	ed.queue_free()
	await process_frame


## §15.5 (P1-08, P2-7): empty states on a new project and hidden canvas scrollbars.
func _test_addendum_empty_states(packed: PackedScene) -> void:
	var ed: EditorMain = await _spawn_editor(packed, _tmp_root.path_join("empty.cfg"))
	ed.apply_layout_for_size(Vector2(1440.0, 960.0))
	(ed.get_top_bar().find_child("NewButton", true, false) as Button).pressed.emit()
	await process_frame
	await process_frame
	var ge: EvaGraphEdit = ed.get_graph_edit()
	var names: Array[String] = ["CanvasEmptyState", "InspectorEmptyState", "SimulatorEmptyState"]
	var bad: Array[String] = []
	for state_name: String in names:
		var state: EvaEmptyState = ed.find_child(state_name, true, false) as EvaEmptyState
		if state == null:
			bad.append("%s missing" % state_name)
			continue
		var title: Label = state.get_title_label()
		if state_name == "SimulatorEmptyState":
			ed.get_right_tabs().current_tab = 1
			await process_frame
		if not state.is_visible_in_tree():
			bad.append("%s hidden" % state_name)
		if title.get_theme_font_size("font_size") != 20:
			bad.append("%s title %d" % [state_name, title.get_theme_font_size("font_size")])
		ed.get_right_tabs().current_tab = 0
	_expect(
		bad.is_empty(),
		"§15.5: new project empty states (%s)" % ", ".join(PackedStringArray(bad)),
	)
	var hidden_bars: bool = not ge.get_scrollbars().is_empty()
	for bar: ScrollBar in ge.get_scrollbars():
		if bar.modulate.a > 0.0 or bar.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			hidden_bars = false
	_expect(hidden_bars, "P2-7: canvas scrollbars hidden on an empty graph")
	var sim: SimulatorPanel = ed.get_simulator_panel()
	_expect(
		sim.is_idle() and not (sim.find_child("ControlBar", true, false) as Control).visible,
		"§15.5: idle simulator shows only the empty state",
	)

	var canvas_state: EvaEmptyState = ge.get_empty_state()
	var add_btn: Button = canvas_state.find_child("AddStartButton", true, false) as Button
	add_btn.pressed.emit()
	await process_frame
	await process_frame
	var center_graph: Vector2 = (ge.scroll_offset + ge.size * 0.5) / ge.zoom
	var start_rect: Rect2 = ge.get_content_rect()
	_expect(
		ge.get_graph_node_count() == 1 and not canvas_state.visible
		and start_rect.grow(40.0).has_point(center_graph)
		and not ed.get_selected_node_id().is_empty(),
		"§15.5: Add Start node adds 1 centred selected node (count %d, rect %s, centre %s)"
		% [ge.get_graph_node_count(), start_rect, center_graph],
	)
	_expect(
		(ed.find_child("InspectorEmptyState", true, false) as Control) == null,
		"§15.5: the Inspector empty state goes away when the node is selected",
	)

	ed.set_ui_language("ru")
	(ed.get_top_bar().find_child("NewButton", true, false) as Button).pressed.emit()
	await process_frame
	_expect(
		canvas_state.visible and canvas_state.get_title_label().text == "This episode is empty"
		and canvas_state.get_title_label().tr(canvas_state.get_title_label().text) == "Эпизод пуст",
		"§15.5: RU canvas empty state",
	)
	ed.set_ui_language("en")
	ed.queue_free()
	await process_frame


## §15.6 (P1-09): neutral simulator cards, one current bar, auto-scroll, no green values.
func _test_addendum_simulator(packed: PackedScene) -> void:
	var ed: EditorMain = await _spawn_editor(packed, _tmp_root.path_join("sim.cfg"))
	ed.apply_layout_for_size(Vector2(1440.0, 960.0))
	var _demo: bool = ed.load_sample_project()
	ed.get_right_tabs().current_tab = 1
	var sim: SimulatorPanel = ed.get_simulator_panel()
	var _ok: bool = sim.start_simulation()
	for i: int in range(4):
		await process_frame
		sim.advance_if_waiting()
	await process_frame
	await process_frame
	await process_frame
	var box: VBoxContainer = sim.find_child("TranscriptBox", true, false) as VBoxContainer
	var bad_border: Array[String] = []
	var bars: int = 0
	for card: Node in box.get_children():
		var panel: PanelContainer = card as PanelContainer
		var sb: StyleBoxFlat = panel.get_theme_stylebox("panel") as StyleBoxFlat
		if (
			sb == null or sb.border_color != EvaEditorTheme.BORDER_SUBTLE
			or sb.bg_color != EvaEditorTheme.BG_BASE
		):
			bad_border.append(card.name)
		if card.get_node_or_null("CurrentBar") != null:
			bars += 1
	_expect(
		box.get_child_count() >= 2 and bad_border.is_empty(),
		"§15.6: %d cards, all BG_BASE + BORDER_SUBTLE (bad: %s)"
		% [box.get_child_count(), ", ".join(PackedStringArray(bad_border))],
	)
	_expect(bars == 1, "§15.6: exactly one card has CurrentBar (%d)" % bars)
	var scroll: ScrollContainer = sim.find_child("TranscriptScroll", true, false) as ScrollContainer
	var last: Control = box.get_child(-1) as Control
	_expect(
		float(scroll.get_v_scroll()) + scroll.size.y >= last.position.y + last.size.y + 8.0 - 0.5,
		"§15.6: auto-scroll keeps the last card + 8 visible (scroll %d, page %.0f, bottom %.0f)"
		% [scroll.get_v_scroll(), scroll.size.y, last.position.y + last.size.y],
	)
	var green: Array[String] = []
	_collect_colored_labels(sim, EvaEditorTheme.TEXT_OK, green)
	_expect(
		green.is_empty(),
		"§15.6: no simulator label uses TEXT_OK (%s)" % ", ".join(PackedStringArray(green)),
	)
	var line_row: Control = sim.find_child("LineRow", true, false) as Control
	var ctrl: Control = sim.find_child("ControlBar", true, false) as Control
	var line_id: Label = sim.find_child("LineId", true, false) as Label
	_expect(
		line_row.size.y == 24.0 and ctrl.size.y == 40.0 and not line_id.text.is_empty()
		and sim.find_child("LanguageChip", true, false) == null,
		"§15.6: toolbar 40, Line row 24 with id '%s', no [EN] chip" % line_id.text,
	)
	ed.queue_free()
	await process_frame


func _collect_colored_labels(node: Node, color: Color, out: Array[String]) -> void:
	for child: Node in node.get_children():
		if child is Label:
			var lbl: Label = child as Label
			if (
				lbl.has_theme_color_override("font_color")
				and lbl.get_theme_color("font_color") == color
			):
				out.append(lbl.text)
		_collect_colored_labels(child, color, out)


## §15.7 (P1-07): embedded FileDialog features, theme, list rows and RU strings.
func _test_addendum_file_dialog(packed: PackedScene) -> void:
	var ed: EditorMain = await _spawn_editor(packed, _tmp_root.path_join("fd.cfg"))
	ed.apply_layout_for_size(Vector2(1440.0, 960.0))
	var dialogs: Dictionary[String, FileDialog] = ed.get_file_dialogs()
	var bad: Array[String] = []
	for key: String in dialogs:
		var fd: FileDialog = dialogs[key]
		var creates: bool = EditorMain.FOLDER_CREATION_DIALOGS.has(String(fd.name))
		if (
			fd.favorites_enabled or fd.recent_list_enabled or fd.layout_toggle_enabled
			or fd.display_mode != FileDialog.DISPLAY_LIST or fd.file_filter_toggle_enabled
			or fd.file_sort_options_enabled or fd.deleting_enabled
			or not fd.hidden_files_toggle_enabled or fd.folder_creation_enabled != creates
			or not fd.overwrite_warning_enabled or fd.use_native_dialog
		):
			bad.append("%s features" % fd.name)
		if fd.find_child("DialogTitleBar", true, false) == null:
			bad.append("%s title bar" % fd.name)
		var meta: HBoxContainer = EvaDialogChrome.of(fd).get_footer_meta()
		var has_filter: bool = false
		for c: Node in meta.get_children():
			if c is OptionButton:
				var fw: float = (c as OptionButton).custom_minimum_size.x
				if (fw >= EvaFileDialogStyle.FILTER_MIN_W and fw <= EvaFileDialogStyle.FILTER_MAX_W):
					has_filter = true
		if not has_filter and not fd.filters.is_empty():
			bad.append("%s filter not in footer" % fd.name)
	_expect(bad.is_empty(), "§15.7: six FileDialogs (%s)" % ", ".join(PackedStringArray(bad)))
	var th: Theme = ed.theme
	_expect(
		th.get_color("folder_icon_color", "FileDialog") == EvaEditorTheme.ICON_NORMAL
		and th.get_color("file_icon_color", "FileDialog") == EvaEditorTheme.ICON_NORMAL
		and th.get_icon("folder", "FileDialog").get_width() == 16,
		"§15.7: FileDialog icons are Lucide 16 px in ICON_NORMAL",
	)

	ed.set_ui_language("ru")
	await process_frame
	var open_fd: FileDialog = dialogs[dialogs.keys()[0]]
	open_fd.popup_centered(EditorMain.FILE_DIALOG_SIZE)
	await process_frame
	await process_frame
	var ru_path: bool = false
	var en_path: bool = false
	var stack: Array[Node] = [open_fd]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		for child: Node in cur.get_children(true):
			stack.append(child)
			var lbl: Label = child as Label
			if lbl != null and lbl.is_visible_in_tree():
				var shown: String = lbl.atr(lbl.text) if lbl.can_auto_translate() else lbl.text
				ru_path = ru_path or shown == "Путь:"
				en_path = en_path or shown == "Path:"
	var list: ItemList = null
	stack = [open_fd]
	while not stack.is_empty():
		var cur2: Node = stack.pop_back()
		for child: Node in cur2.get_children(true):
			stack.append(child)
			if child is ItemList and (child as ItemList).is_visible_in_tree():
				list = child as ItemList
	_expect(ru_path and not en_path, "§15.7: RU FileDialog shows 'Путь:' and no 'Path:'")
	var row_h: float = list.get_item_rect(0).size.y if list != null and list.item_count > 0 else 0.0
	_expect(
		list != null and absf(row_h - float(EvaEditorTheme.LIST_ROW_H)) <= 1.0,
		"§15.7: file list rows are %d high (%.1f)" % [EvaEditorTheme.LIST_ROW_H, row_h],
	)
	# R-P1-02 & R-P2-06: File: row separation >= 12, sidebar split collapsed, ACCENT bar + gap,
	# and footer filter expands up to 340 px to fit RU Story Project filter without clipping.
	var sel_sb: StyleBoxFlat = list.get_theme_stylebox("selected") as StyleBoxFlat
	_expect(
		sel_sb != null and sel_sb.border_width_left == 2
		and sel_sb.border_color == EvaEditorTheme.ACCENT
		and list.get_theme_constant("h_separation") >= EvaFileDialogStyle.LIST_H_SEPARATION,
		"R-P1-02: FileDialog list selected row has 2 px ACCENT bar and >= 16 px h_separation",
	)
	var file_row_sep: int = 0
	var sidebar_collapsed: bool = true
	for n: Node in EvaFileDialogStyle._internal_descendants(open_fd):
		if n is HSplitContainer:
			var hs: HSplitContainer = n as HSplitContainer
			if hs.dragger_visibility != SplitContainer.DRAGGER_HIDDEN_COLLAPSED:
				sidebar_collapsed = false
			for sc: Node in hs.get_children(true):
				if sc is VSplitContainer and (sc as VSplitContainer).visible:
					sidebar_collapsed = false
		elif n is HBoxContainer and EvaFileDialogStyle._is_label_input_row(n as HBoxContainer):
			file_row_sep = maxi(file_row_sep, (n as HBoxContainer).get_theme_constant("separation"))
	_expect(
		sidebar_collapsed,
		"R-P1-02: FileDialog sidebar VSplitContainer hidden and dragger collapsed (no 1 px line)",
	)
	_expect(
		file_row_sep >= EvaEditorTheme.SP_12,
		"R-P1-02: FileDialog File: row separation >= 12 px (got %d)" % file_row_sep,
	)
	# F-P1-02: measure actual layout gap between File:/Файл: label and LineEdit in RU and EN.
	var ru_file_gap: float = _measure_file_dialog_label_gap(open_fd)
	_expect(
		ru_file_gap >= 12.0,
		"F-P1-02: RU FileDialog 'Файл:' -> LineEdit actual layout gap >= 12 px (got %.1f)"
		% ru_file_gap,
	)
	var filter_opt: OptionButton = null
	for fc: Node in EvaDialogChrome.of(open_fd).get_footer_meta().get_children():
		if fc is OptionButton:
			filter_opt = fc as OptionButton
			break
	_expect(
		filter_opt != null and filter_opt.custom_minimum_size.x > 240.0
		and filter_opt.custom_minimum_size.x <= EvaFileDialogStyle.FILTER_MAX_W,
		"R-P2-06: RU Story Project filter width in (240, 340] (got %.1f)"
		% (filter_opt.custom_minimum_size.x if filter_opt != null else 0.0),
	)
	open_fd.hide()
	ed.set_ui_language("en")
	await process_frame
	open_fd.popup_centered()
	await process_frame
	await process_frame
	var en_file_gap: float = _measure_file_dialog_label_gap(open_fd)
	_expect(
		en_file_gap >= 12.0,
		"F-P1-02: EN FileDialog 'File:' -> LineEdit actual layout gap >= 12 px (got %.1f)"
		% en_file_gap,
	)
	open_fd.hide()
	ed.queue_free()
	await process_frame


static func _measure_file_dialog_label_gap(dlg: FileDialog) -> float:
	var file_edit: LineEdit = dlg.get_line_edit()
	if file_edit == null or not file_edit.is_visible_in_tree():
		return -1.0
	for n: Node in EvaFileDialogStyle._internal_descendants(dlg):
		var lbl: Label = n as Label
		if lbl == null or not lbl.is_visible_in_tree():
			continue
		var shown: String = lbl.atr(lbl.text) if lbl.can_auto_translate() else lbl.text
		if lbl.text == "File:" or shown == "File:" or shown == "Файл:":
			return file_edit.global_position.x - (lbl.global_position.x + lbl.size.x)
	return -1.0


## §15.8 (P1-11): Shortcuts at 640 with groups and key chips; tab tooltips with Ctrl+1…5.
func _test_addendum_shortcuts(packed: PackedScene) -> void:
	_expect(
		EvaShortcutsDialog.split_keys("Ctrl+Shift+Z / Ctrl+Y")
		== (["Ctrl", "+", "Shift", "+", "Z", "/", "Ctrl", "+", "Y"] as Array[String]),
		"§15.8: key strings split into chips and joiners",
	)
	var ed: EditorMain = await _spawn_editor(packed, _tmp_root.path_join("sc.cfg"))
	ed.apply_layout_for_size(Vector2(1440.0, 960.0))
	ed.open_shortcuts_dialog()
	await process_frame
	await process_frame
	var dlg: EvaShortcutsDialog = ed.get_shortcuts_dialog()
	var accent_keys: Array[String] = []
	_collect_colored_labels(dlg, EvaEditorTheme.ACCENT, accent_keys)
	var close_btn: Button = dlg.get_ok_button()
	var groups: Array[String] = []
	for g: Array in EvaShortcutsDialog.GROUPS:
		var title: String = g[0]
		groups.append(title)
	_expect(
		dlg.size.x == 640 and accent_keys.is_empty() and close_btn.get_parent().name == "FooterRow"
		and dlg.get_key_rows().has("Shift+2") and dlg.get_key_rows().has("M")
		and dlg.get_key_rows().has("Ctrl+L") and dlg.get_key_rows().has("Alt+L")
		and groups
		== (
			["File", "Edit", "Canvas", "Panels", "Languages", "Simulator", "Touchpad"]
			as Array[String]
		),
		"§15.8 / §15.18.10: width %d, no ACCENT keys (%d), Close in %s, Shift+2/Ctrl+L/Alt+L rows, seven groups"
		% [dlg.size.x, accent_keys.size(), close_btn.get_parent().name],
	)
	var chip: PanelContainer = dlg.find_child("KeyChip", true, false) as PanelContainer
	var chip_sb: StyleBoxFlat = chip.get_theme_stylebox("panel") as StyleBoxFlat
	_expect(
		chip.size.y == 20.0 and chip_sb.bg_color == EvaEditorTheme.BG_BASE
		and chip_sb.border_color == EvaEditorTheme.BORDER_SUBTLE,
		"§15.8: key chip 20 high, BG_BASE + BORDER_SUBTLE (h %.0f)" % chip.size.y,
	)
	dlg.hide()
	var tb: TabBar = ed.get_left_panel().get_tab_bar()
	_expect(
		tb.get_tab_tooltip(0) == "Episodes (Ctrl+1)"
		and tb.get_tab_tooltip(3) == "Commands (Ctrl+4)",
		"§15.8: tab tooltips carry Ctrl+1…5 ('%s')" % tb.get_tab_tooltip(0),
	)
	ed.set_ui_language("ru")
	await process_frame
	_expect(
		tb.get_tab_tooltip(1) == "Актёры (Ctrl+2)",
		"§15.8: RU tab tooltip ('%s')" % tb.get_tab_tooltip(1),
	)
	# R-P1-04: verbal chips translated in RU, hardware keys stay Latin, Ctrl+E uses "сценария".
	var chip_shown: Array[String] = []
	var action_shown: Array[String] = []
	var sc_stack: Array[Node] = [dlg]
	while not sc_stack.is_empty():
		var cur: Node = sc_stack.pop_back()
		for child: Node in cur.get_children():
			sc_stack.append(child)
			var lbl: Label = child as Label
			if lbl == null:
				continue
			var shown: String = lbl.atr(lbl.text) if lbl.can_auto_translate() else lbl.text
			if (
				cur is PanelContainer and cur.get_parent() != null
				and cur.get_parent().name == "Keys"
			):
				chip_shown.append(shown)
			elif lbl.name == "Action":
				action_shown.append(shown)
	_expect(
		chip_shown.has("Двойной клик по узлу") and chip_shown.has("перетаскивание")
		and chip_shown.has("Ctrl") and chip_shown.has("Space") and chip_shown.has("Shift")
		and not chip_shown.has("Double-click node") and not chip_shown.has("drag"),
		"R-P1-04: RU Shortcuts translates verbal chips and keeps Latin key names",
	)
	_expect(
		action_shown.has("Экспорт папки сценария…")
		and not action_shown.has("Экспорт папки scenario…"),
		"R-P1-04: RU Ctrl+E translates as 'Экспорт папки сценария…'",
	)
	# R-P2-03: RU Issues tab uses "Проблемы" (header) and "Проблем не найдено." (empty state).
	ed.get_left_panel().set_issues([])
	ed.get_left_panel().show_issues_tab()
	await process_frame
	var issues_page: Node = ed.get_left_panel().find_child("IssuesPage", true, false)
	var issues_header: Label = (
		issues_page.find_child("HeaderTitle", true, false) as Label if issues_page != null else null
	)
	var issues_summary: Label = ed.get_left_panel().find_child("IssuesSummary", true, false) as Label
	var issues_hdr_text: String = (
		issues_header.atr(issues_header.text)
		if issues_header != null and issues_header.can_auto_translate()
		else (issues_header.text if issues_header != null else "")
	)
	_expect(
		issues_hdr_text == "Проблемы" and issues_summary != null
		and issues_summary.text == "Проблем не найдено.",
		"R-P2-03: RU Issues uses 'Проблемы' and 'Проблем не найдено.' (hdr='%s', sum='%s')"
		% [issues_hdr_text, issues_summary.text if issues_summary != null else ""],
	)
	# R-P2-02: validation status pluralization in RU and EN.
	_expect(
		EditorMain.format_validation_summary(1, 0) == "Проверка: 1 ошибка, 0 предупреждений"
		and EditorMain.format_validation_summary(2, 1) == "Проверка: 2 ошибки, 1 предупреждение"
		and EditorMain.format_validation_summary(5, 2) == "Проверка: 5 ошибок, 2 предупреждения",
		"R-P2-02: RU validation pluralization (%s)" % EditorMain.format_validation_summary(1, 0),
	)
	ed.set_ui_language("en")
	await process_frame
	_expect(
		EditorMain.format_validation_summary(1, 0) == "Validation: 1 error, 0 warnings"
		and EditorMain.format_validation_summary(0, 1) == "Validation: 0 errors, 1 warning"
		and EditorMain.format_validation_summary(2, 3) == "Validation: 2 errors, 3 warnings",
		"R-P2-02: EN validation pluralization (%s)" % EditorMain.format_validation_summary(1, 0),
	)
	ed.queue_free()
	await process_frame


func _collect_line_edits(node: Node, out: Array[LineEdit]) -> void:
	for child: Node in node.get_children():
		if child is LineEdit:
			out.append(child as LineEdit)
		_collect_line_edits(child, out)


func _test_addendum_left_panel(packed: PackedScene) -> void:
	var ed: EditorMain = await _spawn_editor(packed, _tmp_root.path_join("lp.cfg"))
	ed.apply_layout_for_size(Vector2(1440.0, 960.0))
	var _loaded: bool = ed.load_sample_project()
	await process_frame
	var left: LeftBrowserPanel = ed.get_left_panel()
	var ep_list_initial: ItemList = left.get_list(LeftBrowserPanel.TAB_EPISODES)
	var ep_form_initial: PanelContainer = left.get_form(LeftBrowserPanel.TAB_EPISODES)
	_expect(
		ep_list_initial.is_anything_selected() and not ep_form_initial.visible,
		"R-P2-04: EpisodeForm is hidden on project load while active episode stays highlighted",
	)
	var first_ep: String = ed.get_project().episodes[0].id
	var _added: String = left.add_new_episode_from_fields("ep_lp_second", "Second")
	var _sw: bool = ed.switch_active_episode(first_ep)
	left.current_tab = LeftBrowserPanel.TAB_EPISODES
	await process_frame
	await process_frame
	var list: ItemList = left.get_list(LeftBrowserPanel.TAB_EPISODES)
	list.item_selected.emit(0)
	await process_frame
	var pitch: float = list.get_item_rect(1).position.y - list.get_item_rect(0).position.y
	var guide: Color = list.get_theme_color("guide_color")
	var sel_sb: StyleBoxFlat = list.get_theme_stylebox("selected") as StyleBoxFlat
	_expect(
		pitch == 28.0 and guide.a == 0.0 and sel_sb != null
		and sel_sb.bg_color == EvaEditorTheme.SURFACE_SELECTED
		and sel_sb.border_width_left == 2 and sel_sb.border_color == EvaEditorTheme.ACCENT,
		"§15.9: list pitch 28 (%.1f), guide alpha 0, selected = fill + 2 px accent bar" % pitch,
	)
	_expect(
		left.get_episode_index_text(0) == "01" and left.get_episode_index_text(1) == "02"
		and list.get_item_text(1) == "Second",
		"§15.9: episode rows show index 01/02 and the title ('%s')" % list.get_item_text(1),
	)
	var page: Control = left.get_child(LeftBrowserPanel.TAB_EPISODES) as Control
	var header: Control = page.get_node("Header") as Control
	var count_lbl: Label = left.get_header_count_label(LeftBrowserPanel.TAB_EPISODES)
	var add_btn: Button = header.find_child("AddButton", true, false) as Button
	_expect(
		header.size.y == 36.0 and count_lbl.text == "2"
		and add_btn.tooltip_text == "New episode" and add_btn.size == Vector2(28.0, 28.0),
		"§15.9: header 36 (%.0f), count '%s', + 28 with 'New episode'"
		% [header.size.y, count_lbl.text],
	)
	var form: PanelContainer = left.get_form(LeftBrowserPanel.TAB_EPISODES)
	var band: StyleBoxFlat = form.get_theme_stylebox("panel") as StyleBoxFlat
	var edits: Array[LineEdit] = []
	_collect_line_edits(form, edits)
	var labelled: bool = not edits.is_empty()
	for le: LineEdit in edits:
		var idx: int = le.get_index()
		var prev: Node = le.get_parent().get_child(idx - 1) if idx > 0 else null
		var has_lbl: bool = (
			prev is Label
			or (prev is HBoxContainer and prev.get_child_count() > 0 and prev.get_child(0) is Label)
		)
		labelled = labelled and has_lbl
	var del_btn: Button = form.find_child("DeleteButton", true, false) as Button
	var apply_btn: Button = form.find_child("ApplyButton", true, false) as Button
	_expect(
		form.visible and labelled and band.bg_color == EvaEditorTheme.BG_BASE
		and band.border_width_top == 1 and band.border_color == EvaEditorTheme.BG_DEEP
		and band.border_width_left == 0,
		"§15.9: selected episode shows the form band; every field has a label above",
	)
	_expect(
		del_btn.theme_type_variation == &"DestructiveButton" and del_btn.size == Vector2(32.0, 32.0)
		and del_btn.text.is_empty() and apply_btn.size.x >= 88.0 and apply_btn.text == "Apply",
		"§15.9: Delete is a 32 × 32 icon DestructiveButton (%s), Apply ≥ 88" % str(del_btn.size),
	)
	list.empty_clicked.emit(Vector2(4.0, 300.0), MOUSE_BUTTON_LEFT)
	await process_frame
	_expect(not form.visible, "§15.9: no selection hides EpisodeForm")

	left.current_tab = LeftBrowserPanel.TAB_ACTORS
	await process_frame
	var actor_form: PanelContainer = left.get_form(LeftBrowserPanel.TAB_ACTORS)
	var hidden_before: bool = not actor_form.visible
	left.begin_create(LeftBrowserPanel.TAB_ACTORS)
	await process_frame
	var focus: Control = ed.get_viewport().gui_get_focus_owner()
	var a_title: Label = actor_form.find_child("FormTitle", true, false) as Label
	var a_apply: Button = actor_form.find_child("ApplyButton", true, false) as Button
	var a_cancel: Button = actor_form.find_child("CancelButton", true, false) as Button
	var a_del: Button = actor_form.find_child("DeleteButton", true, false) as Button
	_expect(
		hidden_before and actor_form.visible and a_title.visible
		and a_title.text == "New actor" and a_apply.text == "Create" and a_cancel.visible
		and not a_del.visible and focus != null and focus.name == "ActorIdEdit",
		"§15.9: + opens create mode (title, Create / Cancel, focus in the first field)",
	)
	var esc: InputEventKey = InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	ed.get_viewport().push_input(esc)
	await process_frame
	_expect(
		not actor_form.visible and not left.is_create_mode(LeftBrowserPanel.TAB_ACTORS),
		"§15.9: Esc cancels create mode",
	)
	_expect(
		LeftBrowserPanel.variable_row_text(VarDef.create("flag", VarDef.TYPE_BOOL, ""))
		== "flag : bool"
		and LeftBrowserPanel.variable_row_text(VarDef.create("n", VarDef.TYPE_INT, "3"))
		== "n : int = 3",
		"P2-9: `= value` only when the default is not empty",
	)

	var issues: Array[Dictionary] = [
		{
			"severity": EvaGraphValidator.SEVERITY_ERROR,
			"episode_id": first_ep,
			"node_id": "a",
			"code": "X",
			"message": "Node 'a' is short.",
		},
		{
			"severity": EvaGraphValidator.SEVERITY_WARNING,
			"episode_id": first_ep,
			"node_id": "b",
			"code": "Y",
			"message": "Node 'ch_door_01' option 2 leads nowhere and this sentence is long enough to need many more lines than two in the left panel.",
		},
	]
	left.set_issues(issues)
	left.current_tab = LeftBrowserPanel.TAB_ISSUES
	await process_frame
	await process_frame
	await process_frame
	await process_frame
	var rows: Array[Control] = left.get_issue_rows()
	var issue_count: Label = left.get_header_count_label(LeftBrowserPanel.TAB_ISSUES)
	var warn_rt: RichTextLabel = (
		rows[1].find_child("IssueText", true, false) as RichTextLabel if rows.size() > 1 else null
	)
	var warn_ic: TextureRect = (
		rows[1].find_child("SeverityIcon", true, false) as TextureRect if rows.size() > 1 else null
	)
	_expect(
		rows.size() == 2 and rows[0].size.y == 28.0 and rows[1].size.y == 48.0
		and rows[1].tooltip_text == str(issues[1]["message"]) and issue_count.text == "2 issues",
		"§15.9 / P2-8: issue rows 28 / 48 (%s), full tooltip, header '%s'"
		% [
			str(
				rows.map(
					func(r: Control) -> float:
						return r.size.y,
				)
			),
			issue_count.text,
		],
	)
	_expect(
		warn_rt != null and warn_rt.get_line_count() <= 2
		and warn_rt.get_parsed_text().ends_with("…"),
		"F-P2-02: overflowing 2-line issue row truncates with ellipsis ('%s', lines=%d)"
		% [
			warn_rt.get_parsed_text() if warn_rt != null else "",
			warn_rt.get_line_count() if warn_rt != null else -1,
		],
	)
	_expect(
		warn_rt != null and warn_ic != null
		and warn_rt.get_theme_color("default_color") == EvaEditorTheme.TEXT_PRIMARY
		and warn_ic.modulate == EvaEditorTheme.TEXT_WARN,
		"F-P2-03: warning issue row text is TEXT_PRIMARY (ivory) and icon carries TEXT_WARN",
	)
	_expect(
		LeftBrowserPanel.issue_bbcode("Node 'ab_1' [x]").contains("[font=")
		and not LeftBrowserPanel.issue_bbcode("Node 'ab_1'").contains("'"),
		"§15.9: quoted ids render in Mono without quotes, [ escaped",
	)
	ed.set_ui_language("ru")
	await process_frame
	_expect(
		issue_count.text == "2 проблемы" and add_btn.tooltip_text == "New episode" and tr_n_ru_ok(),
		"§15.9: RU plural header ('%s')" % issue_count.text,
	)
	# F-P2-04: at 1280x800 and 1056x720, long episode title truncates with ellipsis >= 8 px from counter.
	ed.set_ui_language("en")
	var _demo_ok: bool = ed.load_sample_project()
	ed.set_scenario_language("en")
	left.current_tab = LeftBrowserPanel.TAB_EPISODES
	ed.apply_layout_for_size(Vector2(1280.0, 800.0))
	await process_frame
	await process_frame
	var ep_list_1280: ItemList = left.get_list(LeftBrowserPanel.TAB_EPISODES)
	var ep0_text_1280: String = ep_list_1280.get_item_text(0)
	var ep0_tip_1280: String = ep_list_1280.get_item_tooltip(0)
	var ep0_gap_1280: float = left.get_episode_counter_clearance(0)
	_expect(
		ep0_text_1280.ends_with("…") and ep0_gap_1280 >= 8.0
		and ep0_tip_1280.contains("Episode 1: Cape Lighthouse"),
		"F-P2-04: 1280x800 Episodes row elides with '…' and >= 8 px gap before counter (text='%s', gap=%.1f)"
		% [ep0_text_1280, ep0_gap_1280],
	)
	ed.apply_layout_for_size(Vector2(1056.0, 720.0))
	await process_frame
	await process_frame
	var ep0_text_1056: String = ep_list_1280.get_item_text(0)
	var ep0_gap_1056: float = left.get_episode_counter_clearance(0)
	_expect(
		ep0_text_1056.ends_with("…") and ep0_gap_1056 >= 8.0
		and ep_list_1280.get_item_tooltip(0).contains("Episode 1: Cape Lighthouse"),
		"F-P2-04: 1056x720 Episodes row elides with '…' and >= 8 px gap before counter (text='%s', gap=%.1f)"
		% [ep0_text_1056, ep0_gap_1056],
	)
	ed.queue_free()
	await process_frame


func tr_n_ru_ok() -> bool:
	var tr_obj: Translation = TranslationServer.get_translation_object("ru")
	return (
		tr_obj != null and tr_obj.get_plural_message("%d issue", "%d issues", 5) == "%d проблем"
		and tr_obj.get_plural_message("%d issue", "%d issues", 21) == "%d проблема"
	)


## §15.10 (P1-01, P1-06): both tab strips 40 high on the same line; Issues dot replaces the badge.
func _test_addendum_tab_strips(packed: PackedScene) -> void:
	var ed: EditorMain = await _spawn_editor(packed, _tmp_root.path_join("tabs.cfg"))
	ed.apply_layout_for_size(Vector2(1440.0, 960.0))
	var _demo: bool = ed.load_sample_project()
	await process_frame
	await process_frame
	var left: LeftBrowserPanel = ed.get_left_panel()
	var ltb: TabBar = left.get_tab_bar()
	var rtb: TabBar = ed.get_right_tabs().get_tab_bar()
	_expect(
		ltb.size.y == 40.0 and rtb.size.y == 40.0 and ltb.global_position.y == rtb.global_position.y
		and ltb.get_tab_rect(0).size.y == 40.0 and rtb.get_tab_rect(0).size.y == 40.0,
		"§15.10: tab strips 40 / 40 (%.0f / %.0f) at the same y, tabs fill the strip"
		% [ltb.size.y, rtb.size.y],
	)
	left.set_issues([] as Array[Dictionary])
	var dot: Control = left.get_issues_dot()
	var hidden_clean: bool = not dot.visible
	var issues: Array[Dictionary] = [
		{
			"severity": EvaGraphValidator.SEVERITY_ERROR,
			"episode_id": "",
			"node_id": "",
			"code": "X",
			"message": "x",
		},
	]
	left.set_issues(issues)
	await process_frame
	var tab_rect: Rect2 = ltb.get_tab_rect(LeftBrowserPanel.TAB_ISSUES)
	var icon_rect: Rect2 = Rect2(tab_rect.position + Vector2(11.0, 11.0), Vector2(18.0, 18.0))
	var dot_rect: Rect2 = Rect2(dot.position, dot.size)
	_expect(
		hidden_clean and dot.visible and dot.size == Vector2(6.0, 6.0)
		and not dot_rect.intersects(icon_rect)
		and dot_rect.position == tab_rect.position + Vector2(30.0, 8.0)
		and left.get_issues_dot_color() == EvaEditorTheme.TEXT_ERROR,
		"§15.10: Issues dot 6 × 6 at tab x 30 / y 8 (%s), clear of the icon, red on errors, hidden at 0"
		% str(dot_rect),
	)
	ed.queue_free()
	await process_frame


## §15.11 (P1-10) + amendment: frame START → first convergence after the first CHOICE at
## zoom >= 0.75, else whole cards from START; nothing under the toolbar band.
func _test_addendum_first_view(packed: PackedScene) -> void:
	var demo: StoryProject = StoryProject.load_from_file(EditorMain.SAMPLE_PROJECT_PATH)
	var ep: EpisodeDef = demo.episodes[0]
	var targets: Array[String] = EvaFirstView.target_ids(ep)
	_expect(
		targets.size() == 10 and targets[0] == "start" and targets.has("s1_reply")
		and targets.has("s1_reply_c_01") and targets[targets.size() - 1] == "s1_open_03",
		"§15.11: demo target = START … first convergence s1_open_03 (%s)" % ", ".join(targets),
	)
	var rects: Dictionary[String, Rect2] = { }
	for nd: NodeDef in ep.nodes:
		rects[nd.id] = Rect2(nd.position, Vector2(228.0, 100.0))
	var v1440: EvaFirstView = EvaFirstView.compute(
		rects,
		"start",
		targets,
		Rect2(0.0, 55.0, 818.0, 833.0),
	)
	var v1920: EvaFirstView = EvaFirstView.compute(
		rects,
		"start",
		targets,
		Rect2(0.0, 55.0, 1298.0, 953.0),
	)
	var start_x: float = rects["start"].position.x * v1440.zoom - v1440.scroll_offset.x
	var max_r1440: float = 0.0
	for fid: String in v1440.framed_ids:
		max_r1440 = maxf(max_r1440, rects[fid].end.x * v1440.zoom - v1440.scroll_offset.x)
	_expect(
		v1440.zoom >= EvaFirstView.BRANCH_MIN_ZOOM and v1440.zoom <= 0.86
		and absf(start_x - 32.0) <= 2.0 and v1440.framed_ids.has("s1_reply")
		and v1440.framed_ids.has("set_greeting_tone_calm")
		and v1440.framed_ids.has("set_greeting_tone_curious")
		and v1440.framed_ids.has("set_greeting_tone_wary") and 818.0 - max_r1440 >= 47.5,
		"R-P1-03 / R-P2-05: 1440 canvas → zoom %.2f, START at %.0f, %d cards incl. 3 CHOICE branches, right clearance %.1f"
		% [v1440.zoom, start_x, v1440.framed_ids.size(), 818.0 - max_r1440],
	)
	var v1280: EvaFirstView = EvaFirstView.compute(
		rects,
		"start",
		targets,
		Rect2(0.0, 55.0, 726.0, 673.0),
	)
	var max_r1280: float = 0.0
	for fid: String in v1280.framed_ids:
		max_r1280 = maxf(max_r1280, rects[fid].end.x * v1280.zoom - v1280.scroll_offset.x)
	_expect(
		v1280.zoom >= 0.75 and v1280.framed_ids.has("s1_reply") and 726.0 - max_r1280 >= 47.5,
		"R-P1-03 / R-P2-05: 1280 canvas → zoom %.2f >= 0.75, CHOICE framed with %.1f px right clearance"
		% [v1280.zoom, 726.0 - max_r1280],
	)
	_expect(
		v1920.zoom >= 0.75 and v1920.framed_ids.has("s1_reply_c_01")
		and not v1920.framed_ids.has("s1_open_03"),
		"§15.11: 1920 canvas → zoom %.2f ≥ 0.75 shows the three reply rows" % v1920.zoom,
	)
	var small: Dictionary[String, Rect2] = {
		"start": Rect2(0.0, 0.0, 228.0, 60.0),
		"end": Rect2(340.0, 0.0, 228.0, 60.0),
	}
	var both: Array[String] = ["start", "end"]
	var v_small: EvaFirstView = EvaFirstView.compute(
		small,
		"start",
		both,
		Rect2(0.0, 55.0, 818.0, 833.0),
	)
	var centre: Vector2 = Rect2(0.0, 0.0, 568.0, 60.0).get_center() * v_small.zoom
	centre -= v_small.scroll_offset
	_expect(
		v_small.zoom == 1.0 and centre.distance_to(Vector2(409.0, 55.0 + 416.5)) < 1.0,
		"§15.11: a graph that fits is centred in S at zoom 1.0 (%s)" % str(centre),
	)

	var ed: EditorMain = await _spawn_editor(packed, _tmp_root.path_join("fv.cfg"))
	ed.apply_layout_for_size(Vector2(1440.0, 960.0))
	var _demo: bool = ed.load_sample_project()
	for _i: int in range(6):
		await process_frame
	var ge: EvaGraphEdit = ed.get_graph_edit()
	var safe: Rect2 = ed.get_canvas_safe_rect()
	var cut: Array[String] = []
	for child: Node in ge.get_children():
		if not (child is EvaGraphNode):
			continue
		var gn: EvaGraphNode = child as EvaGraphNode
		var r: Rect2 = Rect2(gn.position_offset * ge.zoom - ge.scroll_offset, gn.size * ge.zoom)
		if r.intersects(Rect2(Vector2.ZERO, ge.size)) and not safe.grow(0.5).encloses(r):
			cut.append(str(gn.name))
	var bars: Array[ScrollBar] = ge.get_scrollbars()
	var v_hidden_1440: bool = bars.size() >= 2 and bars[1].modulate.a == 0.0
	_expect(
		ed.get_last_first_view() != null and ge.zoom >= EvaFirstView.BRANCH_MIN_ZOOM
		and cut.is_empty() and safe.position.y > 0.0 and v_hidden_1440,
		"§15.11 / R-P1-03 / R-P2-05: opened demo at zoom %.2f, no card cut, vertical scrollbar hidden (%s)"
		% [ge.zoom, ", ".join(cut)],
	)
	ed.queue_free()
	await process_frame


func _node_centre_in_view(ge: EvaGraphEdit, gn: EvaGraphNode) -> Vector2:
	return (gn.position_offset + gn.size * 0.5) * ge.zoom - ge.scroll_offset


func _test_addendum_canvas_camera(packed: PackedScene) -> void:
	var ed: EditorMain = await _spawn_editor(packed, _tmp_root.path_join("cam.cfg"))
	ed.apply_layout_for_size(Vector2(1440.0, 960.0))
	var _demo: bool = ed.load_sample_project()
	for _i: int in range(6):
		await process_frame
	var ge: EvaGraphEdit = ed.get_graph_edit()
	var safe: Rect2 = ed.get_canvas_safe_rect()
	var ep: EpisodeDef = ed.get_project().episodes[0]
	var far_id: String = ep.nodes[ep.nodes.size() - 1].id
	var gn: EvaGraphNode = ed.get_graph_node(far_id)

	# UX-1: double-click on a card zooms to >= 1.0 and centres it in S.
	ge.zoom = 0.6
	ge.scroll_offset = Vector2.ZERO
	var dbl: InputEventMouseButton = InputEventMouseButton.new()
	dbl.button_index = MOUSE_BUTTON_LEFT
	dbl.pressed = true
	dbl.double_click = true
	dbl.position = Vector2(gn.size.x * 0.5, 14.0)
	gn.gui_input.emit(dbl)
	_expect(ge.is_camera_animating(), "§15.12 UX-1: double-click starts the camera glide")
	await create_timer(0.45).timeout
	var c1: Vector2 = _node_centre_in_view(ge, gn)
	_expect(
		ge.zoom >= 1.0 and c1.distance_to(safe.get_center()) <= 2.0
		and ed.get_selected_node_id() == far_id,
		"§15.12 UX-1: double-click → zoom %.2f, centre %s vs S %s"
		% [ge.zoom, str(c1), str(safe.get_center())],
	)

	# UX-2: the inspector button emits the show request and carries its tooltip.
	var insp: NodeInspectorPanel = ed.get_inspector_panel()
	var show_btn: Button = insp.find_child("ShowOnCanvasButton", true, false) as Button
	_expect(
		show_btn != null and show_btn.tooltip_text == "Show on canvas (Shift+2)"
		and show_btn.focus_mode == Control.FOCUS_NONE,
		"§15.12 UX-2: inspector has ShowOnCanvasButton with the Shift+2 tooltip",
	)
	ge.zoom = 0.7
	ge.scroll_offset = Vector2(-2000.0, -2000.0)
	if show_btn != null:
		show_btn.pressed.emit()
	await create_timer(0.45).timeout
	var c2: Vector2 = _node_centre_in_view(ge, gn)
	_expect(
		ge.zoom >= 1.0 and c2.distance_to(safe.get_center()) <= 2.0,
		"§15.12 UX-2: Show on canvas → zoom %.2f, centre %s" % [ge.zoom, str(c2)],
	)

	# UX-3: a simulator step to an off-screen node pans it into S (inset 32), zoom kept.
	ge.zoom = 0.8
	ge.scroll_offset = Vector2(-3000.0, 0.0)
	ed.get_simulator_panel().active_node_changed.emit(ep.id, far_id)
	await create_timer(0.45).timeout
	var r3: Rect2 = Rect2(gn.position_offset * ge.zoom - ge.scroll_offset, gn.size * ge.zoom)
	_expect(
		is_equal_approx(ge.zoom, 0.8) and safe.encloses(r3),
		"§15.12 UX-3: LIVE node followed into S at kept zoom (%s in %s)" % [str(r3), str(safe)],
	)
	var before: Vector2 = ge.scroll_offset
	ed.get_simulator_panel().active_node_changed.emit(ep.id, far_id)
	await process_frame
	_expect(
		not ge.is_camera_animating() and ge.scroll_offset == before,
		"§15.12 UX-3: a visible LIVE node does not move the camera",
	)

	# UX-4: two-finger pan honours the touchpad speed; any input cancels a glide.
	ge.touchpad_speed = 1.0
	var s0: Vector2 = ge.scroll_offset
	var pan: InputEventPanGesture = InputEventPanGesture.new()
	pan.delta = Vector2(0.0, 10.0)
	pan.position = safe.get_center()
	ge._gui_input(pan)
	_expect(
		absf(ge.scroll_offset.y - s0.y - 10.0) <= 0.5,
		"§15.12 UX-4: pan delta 10 at k 1.0 → Δy %.2f" % (ge.scroll_offset.y - s0.y),
	)
	ge.touchpad_speed = 0.5
	var s1: Vector2 = ge.scroll_offset
	ge._gui_input(pan)
	_expect(
		absf(ge.scroll_offset.y - s1.y - 5.0) <= 0.5,
		"§15.12 UX-4: pan delta 10 at k 0.5 → Δy %.2f" % (ge.scroll_offset.y - s1.y),
	)
	ed.show_node_on_canvas(far_id)
	ge._gui_input(pan)
	_expect(not ge.is_camera_animating(), "§15.12: a touchpad pan cancels the camera glide")

	# Touchpad speed setting: persisted choice, Auto resolves to 1.0, dialog applies it.
	var st: EvaEditorSettings = ed.get_settings()
	_expect(
		st.get_touchpad_speed() == 0.0 and is_equal_approx(st.get_effective_touchpad_speed(), 1.0),
		"§15.12: touchpad speed defaults to Auto (= 1.0)",
	)
	var dlg: EvaSettingsDialog = ed.get_settings_dialog()
	var opt: OptionButton = dlg.find_child("TouchpadSpeedOption", true, false) as OptionButton
	_expect(
		opt != null and opt.item_count == 5 and dlg.get_focus_order().has(opt),
		"§15.12: Settings → Canvas has the Touchpad speed option in the focus chain",
	)
	if opt != null:
		opt.select(2)
		opt.item_selected.emit(2)
	_expect(
		is_equal_approx(st.get_touchpad_speed(), 0.75) and is_equal_approx(ge.touchpad_speed, 0.75),
		"§15.12: choosing 75%% stores 0.75 and applies it to the canvas (%.2f)" % ge.touchpad_speed,
	)
	st.set_touchpad_speed(0.3)
	_expect(st.get_touchpad_speed() == 0.0, "§15.12: unknown touchpad speeds fall back to Auto")
	ed.queue_free()
	await process_frame


func _port_local(ge: EvaGraphEdit, gn: EvaGraphNode, is_input: bool, port: int) -> Vector2:
	var p: Vector2 = (
		gn.get_input_port_position(port)
		if is_input
		else gn.get_output_port_position(port)
	)
	return gn.position + p * ge.zoom


func _test_addendum_port_tooltip(packed: PackedScene) -> void:
	var ed: EditorMain = await _spawn_editor(packed, _tmp_root.path_join("tip.cfg"))
	ed.apply_layout_for_size(Vector2(1440.0, 960.0))
	var _demo: bool = ed.load_sample_project()
	for _i: int in range(6):
		await process_frame
	var ge: EvaGraphEdit = ed.get_graph_edit()
	ge.zoom = 1.0
	var reply: EvaGraphNode = ed.get_graph_node("s1_reply")
	ge.scroll_offset = reply.position_offset - Vector2(300.0, 200.0)
	await process_frame
	await process_frame
	var links: Array[Dictionary] = ge.get_connection_list()
	var out_target: String = ""
	var incoming: int = 0
	for c: Dictionary in links:
		if c["from_node"] == reply.name and c["from_port"] == 0:
			var to_gn: EvaGraphNode = ge.get_node_or_null(NodePath(str(c["to_node"]))) as EvaGraphNode
			out_target = to_gn.get_node_id_text()
		if c["to_node"] == reply.name and c["to_port"] == 0:
			incoming += 1
	var out_tip: String = ge._get_tooltip(_port_local(ge, reply, false, 0))
	_expect(
		not out_target.is_empty() and out_tip == "Connected to %s · drag to reconnect" % out_target,
		"§15.13: connected output → '%s'" % out_tip,
	)
	var in_tip: String = ge._get_tooltip(_port_local(ge, reply, true, 0))
	_expect(
		incoming == 1 and in_tip == "1 incoming link",
		"§15.13: input with links → '%s'" % in_tip,
	)
	var node_tip: String = reply._get_tooltip(reply.get_output_port_position(0) - Vector2(2.0, 0.0))
	_expect(node_tip == out_tip, "§15.13: the card half of a port shows the same tooltip")
	_expect(
		ge._get_tooltip(reply.position + reply.size * 0.5).is_empty(),
		"§15.13: no port tooltip over the card body",
	)
	for c: Dictionary in links:
		if c["from_node"] == reply.name and c["from_port"] == 0:
			var to_name: StringName = c["to_node"]
			var to_port: int = c["to_port"]
			ge.disconnect_node(reply.name, 0, to_name, to_port)
	_expect(
		ge._get_tooltip(_port_local(ge, reply, false, 0)) == "Drag to connect",
		"§15.13: free output → 'Drag to connect'",
	)
	for c: Dictionary in ge.get_connection_list():
		if c["to_node"] == reply.name:
			var from_name: StringName = c["from_node"]
			var from_port: int = c["from_port"]
			var in_port: int = c["to_port"]
			ge.disconnect_node(from_name, from_port, reply.name, in_port)
	_expect(
		ge._get_tooltip(_port_local(ge, reply, true, 0)) == "Drop a wire here",
		"§15.13: unlinked input → 'Drop a wire here'",
	)
	ge._on_connection_drag_started(reply.name, 0, true)
	_expect(
		ge._get_tooltip(_port_local(ge, reply, false, 0)).is_empty(),
		"§15.13: no port tooltip while a wire is dragged",
	)
	ge._on_connection_drag_ended()
	ed.set_ui_language("ru")
	await process_frame
	_expect(
		ge._get_tooltip(_port_local(ge, reply, false, 0)) == "Перетащите, чтобы соединить"
		and tr_n("%d incoming link", "%d incoming links", 3) % 3 == "3 входящие связи",
		"§15.13: RU port tooltips and plural forms",
	)
	ed.set_ui_language("en")
	ed.queue_free()
	await process_frame


func _test_addendum_p2_polish(packed: PackedScene) -> void:
	var ed: EditorMain = await _spawn_editor(packed, _tmp_root.path_join("p2.cfg"))
	ed.apply_layout_for_size(Vector2(1440.0, 960.0))
	var _demo: bool = ed.load_sample_project()
	for _i: int in range(6):
		await process_frame
	var ge: EvaGraphEdit = ed.get_graph_edit()
	var menu_panel: Control = ge.get_menu_hbox().get_parent_control()
	_expect(
		menu_panel.position == Vector2(8.0, 8.0),
		"§15.14 #1: canvas toolbar at (8, 8) (%s)" % str(menu_panel.position),
	)
	ge.zoom = 1.0
	await process_frame
	var zl: Button = ge.get_zoom_label()
	_expect(
		zl != null and zl.text == "100%" and zl.custom_minimum_size.x >= 48.0
		and zl.get_theme_font("font") == EvaEditorTheme.mono_font()
		and zl.get_theme_font_size("font_size") == EvaEditorTheme.FONT_DATA
		and zl.get_theme_color("font_color") == EvaEditorTheme.TEXT_PRIMARY,
		"§15.14 #2: zoom label Mono 12 TEXT_PRIMARY, min width 48, '100%'",
	)

	# #3: status bar shows the file name; the tooltip has the full path.
	var save_path: String = _tmp_root.path_join("p2_story.story.json")
	var _err: Error = ed.save_project_to(save_path)
	var sb: EvaStatusBar = ed.get_status_bar()
	_expect(
		ed.get_status_text() == "Saved: p2_story.story.json"
		and sb.get_message_tooltip() == "Saved: %s" % EvaSettingsDialog.tidy_path(save_path),
		"§15.14 #3: status shows the file name, tooltip the full path (%s)" % ed.get_status_text(),
	)

	# #13: the unsaved marker exists only while dirty.
	var dot: Control = ed.find_child("DirtyDot", true, false) as Control
	_expect(dot != null and not dot.visible, "§15.14 #13: no unsaved marker when saved")
	ed.show_node_on_canvas("s1_reply")
	await process_frame
	ed.push_history_checkpoint("P2 test edit")
	_expect(dot != null and dot.visible, "§15.14 #13: unsaved marker visible when dirty")

	# #11 / #12: Option ID label; 12 px between the tag row and the ID label.
	var insp: NodeInspectorPanel = ed.get_inspector_panel()
	await process_frame
	await process_frame
	var oid_lbl: Label = insp.find_child("Option1IdLabel", true, false) as Label
	_expect(
		oid_lbl != null and oid_lbl.text == "Option ID"
		and oid_lbl.get_theme_color("font_color") == EvaEditorTheme.TEXT_MUTED,
		"§15.14 #11: choice option ID field has an 'Option ID' caption",
	)
	var header: Control = insp.find_child("TypeHeader", true, false) as Control
	var content: VBoxContainer = header.get_parent() as VBoxContainer
	var id_caption: Control = content.get_child(header.get_index() + 2) as Control
	var gap: float = id_caption.position.y - (header.position.y + header.size.y)
	_expect(
		absf(gap - 12.0) < 0.5,
		"§15.14 #12: 12 px between the tag row and the ID label (%.1f)" % gap,
	)

	# #15: every main menu item has an icon.
	var popup: PopupMenu = ed.get_main_menu().get_popup()
	var no_icon: Array[String] = []
	for i: int in range(popup.item_count):
		if not popup.is_item_separator(i) and popup.get_item_icon(i) == null:
			no_icon.append(popup.get_item_text(i))
	_expect(
		no_icon.is_empty(),
		"§15.14 #15: main menu icons on all items (%s)" % ", ".join(no_icon),
	)

	# P1-03: SpinBox arrows inside the field box.
	var dlg: EvaSettingsDialog = ed.get_settings_dialog()
	var spin: SpinBox = dlg.find_child("SnapStepSpin", true, false) as SpinBox
	var le_box: StyleBoxFlat = spin.get_line_edit().get_theme_stylebox("normal") as StyleBoxFlat
	var up_box: StyleBoxFlat = spin.get_theme_stylebox("up_background") as StyleBoxFlat
	_expect(
		spin.get_theme_constant("field_and_buttons_separation") == 0
		and spin.get_theme_constant("buttons_width") == EvaEditorTheme.SPIN_BUTTONS_W
		and le_box != null and le_box.border_width_right == 0 and up_box != null
		and up_box.border_width_right == 1 and up_box.border_width_top == 1
		and up_box.border_color == le_box.border_color,
		"P1-03: SpinBox arrows sit inside one field border",
	)

	# Gap 6: floating canvas panels use a 1 px BORDER_SUBTLE border.
	var menu_sb: StyleBoxFlat = ge.get_theme_stylebox("menu_panel") as StyleBoxFlat
	_expect(
		menu_sb != null and menu_sb.border_color == EvaEditorTheme.BORDER_SUBTLE
		and menu_sb.border_width_top == 1,
		"gap 6: canvas toolbar border is 1 px BORDER_SUBTLE",
	)
	ed.queue_free()
	await process_frame


func _field_has_translatable_tag(ctrl: Control) -> bool:
	if ctrl == null or ctrl.get_parent() == null:
		return false
	var parent: Node = ctrl.get_parent()
	for sib: Node in parent.get_children():
		if sib is EvaTranslatableTag:
			return true
	var idx: int = ctrl.get_index()
	if idx > 0:
		var prev: Node = parent.get_child(idx - 1)
		if prev is HBoxContainer:
			for sub: Node in prev.get_children():
				if sub is EvaTranslatableTag:
					return true
	return false


## §15.18.14 UI tests 12–20 + Voice Job fallback confirmation modal.
func _test_l10n_ui_suite(packed: PackedScene) -> void:
	var ed: EditorMain = await _spawn_editor(packed, _tmp_root.path_join("l10n_ui.cfg"))
	ed.apply_layout_for_size(Vector2(1440.0, 960.0))
	ed.set_ui_language("en")
	var _loaded: bool = ed.load_sample_project()
	await process_frame

	# --- Test 12: ScenarioLanguageOption menu + Manage languages… ---
	var opt: OptionButton = ed.get_scenario_language_option()
	var proj: StoryProject = ed.get_project()
	_expect(
		opt.item_count == proj.languages.size() + 2,
		"L10n #12: ScenarioLanguageOption has project-count + 2 items (got %d)" % opt.item_count,
	)
	_expect(
		opt.get_item_text(0) == "RU — Русский · source",
		"L10n #12: item 0 is 'RU — Русский · source' in EN UI (got '%s')" % opt.get_item_text(0),
	)
	var before_lang: String = ed.get_scenario_language()
	var manage_idx: int = opt.get_item_index(EditorMain.LANG_MENU_MANAGE)
	opt.item_selected.emit(manage_idx)
	await process_frame
	await process_frame
	var dlg: ProjectLanguagesDialog = ed.get_project_languages_dialog()
	_expect(
		ed.get_scenario_language() == before_lang and dlg != null and dlg.visible,
		"L10n #12: Manage languages… keeps active language and opens ProjectLanguagesDialog",
	)

	# --- Test 17: ProjectLanguagesDialog §15.1 chrome checks ---
	var chrome: EvaDialogChrome = EvaDialogChrome.of(dlg)
	var tb_bar: Control = chrome.get_title_bar() if chrome != null else null
	var footer: Control = chrome.get_footer() if chrome != null else null
	var close_btn: Button = chrome.get_close_button() if chrome != null else null
	_expect(
		chrome != null and tb_bar != null and roundi(tb_bar.size.y) == 40
		and footer != null and roundi(footer.size.y) >= 56 and close_btn != null
		and close_btn.size == Vector2(28.0, 28.0) and dlg.size.x == 640,
		"L10n #17: ProjectLanguagesDialog chrome (title %.0f, footer %.0f, close %s, w %d)"
		% [
			tb_bar.size.y if tb_bar != null else -1.0,
			footer.size.y if footer != null else -1.0,
			str(close_btn.size) if close_btn != null else "null",
			dlg.size.x,
		],
	)

	# --- Test 16: ProjectLanguagesDialog validation, add, delete + confirm, Apply, Ctrl+Z ---
	var ru_row: Node = dlg.find_child("LanguageRow_ru", true, false)
	var ru_del: Button = ru_row.find_child("DeleteButton", true, false) as Button if ru_row != null else null
	_expect(ru_del != null and ru_del.disabled, "L10n #16: source row DeleteButton is disabled")
	var add_code: LineEdit = dlg.find_child("AddLanguageCodeEdit", true, false) as LineEdit
	var add_btn: Button = dlg.find_child("AddLanguageButton", true, false) as Button
	var add_err_row: HBoxContainer = (
		dlg.find_child("AddLanguageError", true, false) as HBoxContainer
	)
	var add_err_icon: TextureRect = (
		add_err_row.find_child("AddLanguageErrorIcon", true, false) as TextureRect
		if add_err_row != null
		else null
	)
	var add_err: Label = (
		add_err_row.find_child("AddLanguageErrorText", true, false) as Label
		if add_err_row != null
		else null
	)
	var count_before_bad: int = dlg.get_working_codes().size()
	add_code.text = "german"
	add_code.text_changed.emit("german")
	add_btn.pressed.emit()
	await process_frame
	_expect(
		add_err_row != null and add_err_row.visible and add_err != null
		and not add_err.text.is_empty()
		and add_err.get_theme_color("font_color") == EvaEditorTheme.TEXT_PRIMARY
		and add_err.get_theme_font_size("font_size") == EvaEditorTheme.FONT_LABEL
		and add_err_icon != null and str(add_err_icon.get_meta("icon_name", "")) == "circle-x"
		and add_err_icon.custom_minimum_size == Vector2(12.0, 12.0)
		and add_err_icon.modulate == EvaEditorTheme.TEXT_ERROR
		and dlg.get_working_codes().size() == count_before_bad,
		"L10n #16 / G-01: adding 'german' shows C2 HBox error (circle-x 12 TEXT_ERROR + ivory 12 Label) and adds no row ('%s')"
		% (add_err.text if add_err != null else ""),
	)
	add_code.text = "pt_br"
	add_code.text_changed.emit("pt_br")
	add_btn.pressed.emit()
	await process_frame
	var pt_row: Node = dlg.find_child("LanguageRow_pt-BR", true, false)
	_expect(
		pt_row != null and dlg.get_working_codes().has("pt-BR")
		and add_err_row != null and not add_err_row.visible,
		"L10n #16 / G-01: adding 'pt_br' adds LanguageRow_pt-BR and hides AddLanguageError",
	)
	# Also add 'de' now for subsequent tests after we test deleting 'en' & undoing
	var en_row: Node = dlg.find_child("LanguageRow_en", true, false)
	var en_del: Button = en_row.find_child("DeleteButton", true, false) as Button if en_row != null else null
	en_del.pressed.emit()
	await process_frame
	var del_confirm: ConfirmationDialog = dlg.get_delete_confirmation()
	_expect(
		del_confirm != null and del_confirm.visible,
		"L10n #16: clicking DeleteButton opens confirmation dialog",
	)
	del_confirm.confirmed.emit()
	del_confirm.hide()
	await process_frame
	dlg.confirmed.emit()
	dlg.hide()
	await process_frame
	var ep0: EpisodeDef = ed.get_project().episodes[0]
	var sp0: NodeDef = ep0.get_node_by_id("s1_open_01")
	_expect(
		not ed.get_project().has_language("en") and sp0 != null
		and sp0.get_own_text("en").is_empty(),
		"L10n #16: Apply removes 'en' from project and every text map",
	)
	var undone: bool = ed.undo_last_action()
	await process_frame
	var sp0_after: NodeDef = ed.get_project().episodes[0].get_node_by_id("s1_open_01")
	_expect(
		undone and ed.get_project().has_language("en") and sp0_after != null
		and not sp0_after.get_own_text("en").is_empty(),
		"L10n #16: one Ctrl+Z restores 'en' and its texts",
	)

	# Add DE language to the project for tests 13, 14, 15, 18, 19, 20 and Voice Job modal
	ed.open_project_languages_dialog()
	await process_frame
	add_code.text = "de"
	add_code.text_changed.emit("de")
	add_btn.pressed.emit()
	await process_frame
	dlg.confirmed.emit()
	dlg.hide()
	await process_frame
	ed.mark_saved(_tmp_root.path_join("l10n_clean.story.json"))

	# --- Test 13: SPEECH inspector single SpeechTextEdit, no legacy nodes ---
	ed.set_scenario_language("en")
	ed.focus_node("episode_01", "s1_open_01")
	await process_frame
	var insp: NodeInspectorPanel = ed.get_inspector_panel()
	var speech_edit: TextEdit = insp.find_child("SpeechTextEdit", true, false) as TextEdit
	_expect(
		speech_edit != null and insp.find_child("TextRUEdit", true, false) == null
		and insp.find_child("TextENEdit", true, false) == null
		and insp.find_child("PreviewPill", true, false) == null,
		"L10n #13: SPEECH inspector has SpeechTextEdit and no TextRUEdit/TextENEdit/PreviewPill",
	)

	# --- Test 14: SpeechTextTag EN -> DE · MISSING (TEXT_WARN + source placeholder) -> typing -> DE ---
	var speech_tag: EvaTranslatableTag = (
		insp.find_child("SpeechTextTag", true, false) as EvaTranslatableTag
	)
	_expect(
		speech_tag != null and speech_tag.get_label().text == "EN",
		"L10n #14: SpeechTextTag text is 'EN' when EN is active (got '%s')"
		% (speech_tag.get_label().text if speech_tag != null else "null"),
	)
	var src_text: String = ed.get_project().episodes[0].get_node_by_id("s1_open_01").get_own_text(
		"ru"
	)
	ed.set_scenario_language("de")
	await process_frame
	speech_edit = insp.find_child("SpeechTextEdit", true, false) as TextEdit
	speech_tag = insp.find_child("SpeechTextTag", true, false) as EvaTranslatableTag
	_expect(
		speech_tag != null and speech_tag.get_label().text == "DE · MISSING"
		and speech_tag.get_border_color() == EvaEditorTheme.TEXT_WARN and speech_edit != null
		and speech_edit.text.is_empty() and speech_edit.placeholder_text == src_text,
		"L10n #14: DE missing shows 'DE · MISSING', TEXT_WARN border, source placeholder",
	)
	speech_edit.text = "A"
	speech_edit.text_changed.emit()
	await process_frame
	_expect(
		speech_tag.get_label().text == "DE"
		and speech_tag.get_border_color() == EvaEditorTheme.BORDER_SUBTLE,
		"L10n #14: typing 1 char switches tag to 'DE' with BORDER_SUBTLE",
	)
	speech_edit.text = ""
	speech_edit.text_changed.emit()
	await process_frame
	_expect(
		speech_tag.get_label().text == "DE · MISSING",
		"L10n #14: clearing text returns tag to 'DE · MISSING'",
	)

	# --- Test 15: ActorNameTag, EpisodeTitleTag exist; technical fields have NO tag sibling ---
	var left: LeftBrowserPanel = ed.get_left_panel()
	var actor_tag: EvaTranslatableTag = (
		left.find_child("ActorNameTag", true, false) as EvaTranslatableTag
	)
	var ep_tag: EvaTranslatableTag = (
		left.find_child("EpisodeTitleTag", true, false) as EvaTranslatableTag
	)
	var actor_emos: Control = left.find_child("ActorEmotionsEdit", true, false) as Control
	var ep_id_edit: Control = left.find_child("EpisodeIdEdit", true, false) as Control
	var notes_edit: Control = insp.find_child("NotesEdit", true, false) as Control
	var notes_ok: bool = notes_edit != null and not _field_has_translatable_tag(notes_edit)
	var speech_has_tag: bool = _field_has_translatable_tag(speech_edit)
	ed.focus_node("episode_01", "s1_reply")
	await process_frame
	var opt1_id: Control = insp.find_child("Option1IdEdit", true, false) as Control
	var opt1_cond: Control = insp.find_child("Option1ConditionEdit", true, false) as Control
	var opt1_text: Control = insp.find_child("Option1TextEdit", true, false) as Control
	var actor_name_edit: Control = left.find_child("ActorNameEdit", true, false) as Control
	var ep_title_edit: Control = left.find_child("EpisodeTitleEdit", true, false) as Control
	_expect(
		actor_tag != null and ep_tag != null and notes_ok and speech_has_tag
		and _field_has_translatable_tag(opt1_text)
		and _field_has_translatable_tag(actor_name_edit)
		and _field_has_translatable_tag(ep_title_edit)
		and not _field_has_translatable_tag(actor_emos)
		and not _field_has_translatable_tag(ep_id_edit) and not _field_has_translatable_tag(opt1_id) and not _field_has_translatable_tag(
			opt1_cond
		),
		"L10n #15: ActorNameTag/EpisodeTitleTag exist; technical fields have no EvaTranslatableTag",
	)

	# --- Test 18: Canvas MissingTranslationMarker visible on DE, hidden on source ---
	var ge: EvaGraphEdit = ed.get_graph_edit()
	var gnode_sp: EvaGraphNode = null
	for child: Node in ge.get_children():
		if child is EvaGraphNode and (child as EvaGraphNode).node_def_id == "s1_open_01":
			gnode_sp = child as EvaGraphNode
			break
	var marker_de: Control = (
		gnode_sp.get_missing_translation_marker() if gnode_sp != null else null
	)
	_expect(
		marker_de != null and marker_de.visible and marker_de.tooltip_text.contains("DE"),
		"L10n #18: MissingTranslationMarker visible when DE has missing text",
	)
	ed.set_scenario_language("ru")
	await process_frame
	gnode_sp = null
	for child: Node in ge.get_children():
		if child is EvaGraphNode and (child as EvaGraphNode).node_def_id == "s1_open_01":
			gnode_sp = child as EvaGraphNode
			break
	var marker_src: Control = (
		gnode_sp.get_missing_translation_marker() if gnode_sp != null else null
	)
	_expect(
		marker_src != null and not marker_src.visible,
		"L10n #18: MissingTranslationMarker hidden when source language is active",
	)

	# --- Test 19: Issues tab with DE active (MISSING_TRANSLATION + TRANSLATION_INCOMPLETE click) ---
	# Create a missing EN text so EN produces a TRANSLATION_INCOMPLETE summary while DE is active
	ed.get_project().episodes[0].get_node_by_id("s1_open_01").set_text("en", "")
	ed.set_scenario_language("de")
	await process_frame
	var issues: Array[Dictionary] = EvaGraphValidator.validate_project(ed.get_project(), "de")
	var has_missing_node: bool = false
	var incomplete_en_idx: int = -1
	for i: int in range(issues.size()):
		var item: Dictionary = issues[i]
		var ic: String = EvaJsonUtil.get_str(item, "code", "")
		if ic == "MISSING_TRANSLATION" and EvaJsonUtil.get_str(item, "node_id", "") == "s1_open_01":
			has_missing_node = true
		if ic == "TRANSLATION_INCOMPLETE" and EvaJsonUtil.get_str(item, "language", "") == "en":
			incomplete_en_idx = i
	var issue_rows: Array[Control] = left.get_issue_rows()
	var incomplete_row: Control = (
		issue_rows[incomplete_en_idx]
		if incomplete_en_idx >= 0 and incomplete_en_idx < issue_rows.size()
		else null
	)
	var sev_ic: TextureRect = (
		incomplete_row.find_child("SeverityIcon", true, false) as TextureRect
		if incomplete_row != null
		else null
	)
	_expect(
		has_missing_node and incomplete_en_idx >= 0 and sev_ic != null
		and str(sev_ic.get_meta("icon_name", "")) == "languages"
		and incomplete_row.tooltip_text == "Switch to EN to see the missing texts",
		"L10n #19: DE issues contain MISSING_TRANSLATION and EN TRANSLATION_INCOMPLETE with languages icon",
	)
	# F-P2-03: warning rows use TEXT_PRIMARY for text and TEXT_WARN on icon.
	var inc_rt: RichTextLabel = (
		incomplete_row.find_child("IssueText", true, false) as RichTextLabel
		if incomplete_row != null
		else null
	)
	_expect(
		inc_rt != null and inc_rt.get_theme_color("default_color") == EvaEditorTheme.TEXT_PRIMARY
		and sev_ic != null and sev_ic.modulate == EvaEditorTheme.TEXT_WARN,
		"F-P2-03: TRANSLATION_INCOMPLETE row text is TEXT_PRIMARY and languages icon is TEXT_WARN",
	)
	# F-P2-01 + F-P2-02: switching UI language EN <-> RU live retranslates Issues rows without
	# manual revalidation, and long RU CHOICE missing-translation rows elide with '…' within 2 lines
	# (including at narrow 1.35x/1.5x effective viewport width).
	left.current_tab = LeftBrowserPanel.TAB_ISSUES
	ed.set_ui_language("ru")
	ed.apply_layout_for_size(Vector2(960.0, 640.0))
	await process_frame
	await process_frame
	await process_frame
	var ru_issue_rows: Array[Control] = left.get_issue_rows()
	var ru_translated_ok: bool = not ru_issue_rows.is_empty()
	var long_choice_found: bool = false
	var long_choice_ok: bool = true
	for r: Control in ru_issue_rows:
		var rt: RichTextLabel = r.find_child("IssueText", true, false) as RichTextLabel
		if rt == null:
			ru_translated_ok = false
			continue
		var txt: String = rt.get_parsed_text()
		if txt.contains("has no DE") or txt.contains("not translated to DE"):
			ru_translated_ok = false
		if r.tooltip_text.contains("s2_log_choice"):
			long_choice_found = true
			if rt.get_line_count() > 2 or not txt.ends_with("…"):
				long_choice_ok = false
	_expect(
		ru_translated_ok,
		"F-P2-01: switching UI language EN -> RU retranslates validated Issues rows immediately",
	)
	_expect(
		long_choice_found and long_choice_ok,
		"F-P2-02: long RU CHOICE missing-translation row at narrow 1.35x/1.5x width fits in <= 2 lines with ellipsis",
	)
	ed.apply_layout_for_size(Vector2(1440.0, 960.0))
	ed.set_ui_language("en")
	await process_frame
	await process_frame
	var en_back_rows: Array[Control] = left.get_issue_rows()
	var en_back_ok: bool = not en_back_rows.is_empty()
	for r: Control in en_back_rows:
		var rt: RichTextLabel = r.find_child("IssueText", true, false) as RichTextLabel
		if rt == null:
			en_back_ok = false
			continue
		var txt: String = rt.get_parsed_text()
		if txt.contains("нет перевода") or txt.contains("не переведён"):
			en_back_ok = false
	_expect(
		en_back_ok,
		"F-P2-01: switching UI language RU -> EN retranslates validated Issues rows back to EN immediately",
	)
	left.activate_issue(incomplete_en_idx)
	await process_frame
	_expect(
		ed.get_scenario_language() == "en",
		"L10n #19: clicking TRANSLATION_INCOMPLETE switches active language to EN (got '%s')"
		% ed.get_scenario_language(),
	)

	# --- Voice Job fallback confirmation modal (§15.18.3) ---
	ed.set_scenario_language("de")
	await process_frame
	var vj_path: String = _tmp_root.path_join("fallback_voice_job.json")
	var immediate: bool = ed.request_export_voice_job(vj_path)
	await process_frame
	var vj_dlg: ConfirmationDialog = ed.get_voice_job_confirm_dialog()
	_expect(
		not immediate and vj_dlg != null and vj_dlg.visible and not FileAccess.file_exists(vj_path),
		"L10n #10 UI: Voice Job export with missing DE lines opens confirmation modal before writing",
	)
	vj_dlg.confirmed.emit()
	vj_dlg.hide()
	await process_frame
	_expect(
		FileAccess.file_exists(vj_path) and ed.get_status_text().contains("source text"),
		"L10n #10 UI: confirming modal writes voice_job.json and repeats fallback count in status",
	)

	# --- Test 20: Ctrl+L with SpeechTextEdit focused opens popup; Alt+L toggles source <-> DE, keeps focus, _dirty unchanged ---
	ed.mark_saved(_tmp_root.path_join("l10n_shortcuts.story.json"))
	ed.focus_node("episode_01", "s1_open_01")
	await process_frame
	speech_edit = insp.find_child("SpeechTextEdit", true, false) as TextEdit
	speech_edit.grab_focus()
	await process_frame
	var ctrl_l: InputEventKey = InputEventKey.new()
	ctrl_l.keycode = KEY_L
	ctrl_l.ctrl_pressed = true
	ctrl_l.pressed = true
	ed.get_viewport().push_input(ctrl_l)
	await process_frame
	_expect(
		opt.get_popup().visible,
		"L10n #20: Ctrl+L with SpeechTextEdit focused opens language menu popup",
	)
	opt.get_popup().hide()
	await process_frame
	speech_edit.grab_focus()
	await process_frame
	var dirty_before: bool = ed.is_dirty()
	var alt_l: InputEventKey = InputEventKey.new()
	alt_l.keycode = KEY_L
	alt_l.alt_pressed = true
	alt_l.pressed = true
	ed.get_viewport().push_input(alt_l)
	await process_frame
	var focus_after_1: Control = ed.get_viewport().gui_get_focus_owner()
	_expect(
		ed.get_scenario_language() == "ru" and focus_after_1 != null
		and focus_after_1.name == "SpeechTextEdit" and ed.is_dirty() == dirty_before,
		"L10n #20: Alt+L switches DE -> RU, preserves SpeechTextEdit focus, does not change _dirty",
	)
	ed.get_viewport().push_input(alt_l)
	await process_frame
	var focus_after_2: Control = ed.get_viewport().gui_get_focus_owner()
	_expect(
		ed.get_scenario_language() == "de" and focus_after_2 != null
		and focus_after_2.name == "SpeechTextEdit" and ed.is_dirty() == dirty_before,
		"L10n #20: second Alt+L switches RU -> DE, preserves SpeechTextEdit focus, _dirty unchanged",
	)

	ed.queue_free()
	await process_frame
