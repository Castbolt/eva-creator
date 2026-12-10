extends SceneTree
## QA Pass 4: launcher rollback dialog first frames, Enter/Esc safety, focus ring.
##   godot --display-driver x11 --path launcher --script <abs>/qa_launcher_extra.gd -- --out=<abs dir>

const SCENE_PATH: String = "res://scenes/launcher_main.tscn"

var _out: String = ""
var _tmp: String = ""


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
	_tmp = "user://qa4_launcher_%d" % Time.get_ticks_usec()
	_run()


func _run() -> void:
	var _d: Error = DirAccess.make_dir_recursive_absolute(_out)
	await process_frame
	await _rollback_frames()
	await _rollback_enter()
	await _rollback_esc()
	var _c: bool = LauncherFs.remove_tree(_tmp, "user://")
	quit(0)


func _new_main(case_name: String) -> LauncherMain:
	var base: String = _tmp.path_join(case_name)
	var _m: bool = LauncherFs.ensure_dir(base)
	var main: LauncherMain = (load(SCENE_PATH) as PackedScene).instantiate() as LauncherMain
	main.auto_check_on_ready = false
	main.base_dir = base
	root.add_child(main)
	return main


func _entry(tag: String, kind: String) -> InstalledVersion:
	return InstalledVersion.create(tag, tag.trim_prefix("v"), kind, "eva-creator", "4.7.2")


func _setup(name: String) -> LauncherMain:
	var main: LauncherMain = _new_main(name)
	await process_frame
	var _a: PackedStringArray = main.state.record_install(_entry("v0.3.1", LauncherConfig.KIND_PCK))
	var _b: PackedStringArray = main.state.record_install(
		_entry("v0.4.0", LauncherConfig.KIND_FULL)
	)
	await process_frame
	return main


func _rollback_frames() -> void:
	var main: LauncherMain = await _setup("frames")
	await RenderingServer.frame_post_draw
	main.request_rollback()
	for i: int in range(6):
		await RenderingServer.frame_post_draw
		var dlg: ConfirmationDialog = main.rollback_dialog
		var img: Image = root.get_texture().get_image()
		var p: String = _out.path_join("launcher_rollback_frame%d.png" % i)
		var _s: Error = img.save_png(p)
		var fo: Control = main.get_viewport().gui_get_focus_owner()
		var fo2: Control = dlg.get_viewport().gui_get_focus_owner()
		print(
			(
				"qa4: rollback frame %d dialog pos=%s size=%s focus_main=%s focus_dlg=%s"
				% [
					i,
					dlg.position,
					dlg.size,
					fo.name if fo != null else "-",
					fo2.name if fo2 != null else "-",
				]
			)
		)
		await process_frame
	main.queue_free()
	await process_frame


func _key(code: Key, target: Window) -> void:
	for pressed: bool in [true, false]:
		var ev: InputEventKey = InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = pressed
		target.push_input(ev)


func _rollback_enter() -> void:
	var main: LauncherMain = await _setup("enter")
	var before: String = main.state.current.tag if main.state.current != null else "-"
	main.request_rollback()
	await process_frame
	await process_frame
	await process_frame
	_key(KEY_ENTER, main.rollback_dialog)
	for _i: int in range(4):
		await process_frame
	var after: String = main.state.current.tag if main.state.current != null else "-"
	print(
		"qa4: enter-on-open current %s -> %s, dialog visible=%s"
		% [before, after, main.rollback_dialog.visible]
	)
	main.queue_free()
	await process_frame


func _rollback_esc() -> void:
	var main: LauncherMain = await _setup("esc")
	var before: String = main.state.current.tag if main.state.current != null else "-"
	main.request_rollback()
	for _i: int in range(3):
		await process_frame
	_key(KEY_ESCAPE, main.rollback_dialog)
	for _i: int in range(4):
		await process_frame
	var after: String = main.state.current.tag if main.state.current != null else "-"
	print(
		"qa4: esc(push to dialog) current %s -> %s, dialog visible=%s"
		% [before, after, main.rollback_dialog.visible]
	)
	_key(KEY_ESCAPE, root)
	for _i: int in range(4):
		await process_frame
	print("qa4: esc(push to root) dialog visible=%s" % main.rollback_dialog.visible)
	if main.rollback_dialog.visible:
		for pressed: bool in [true, false]:
			var ev: InputEventKey = InputEventKey.new()
			ev.keycode = KEY_ESCAPE
			ev.physical_keycode = KEY_ESCAPE
			ev.pressed = pressed
			Input.parse_input_event(ev)
		for _i: int in range(4):
			await process_frame
		print("qa4: esc(Input.parse_input_event) dialog visible=%s" % main.rollback_dialog.visible)
	main.request_rollback()
	for _i: int in range(3):
		await process_frame
	for pressed: bool in [true, false]:
		var ev2: InputEventKey = InputEventKey.new()
		ev2.keycode = KEY_ESCAPE
		ev2.physical_keycode = KEY_ESCAPE
		ev2.pressed = pressed
		Input.parse_input_event(ev2)
	for _i: int in range(4):
		await process_frame
	print(
		"qa4: fresh open + Input.parse_input_event Esc -> dialog visible=%s"
		% main.rollback_dialog.visible
	)
	await RenderingServer.frame_post_draw
	var _s: Error = root.get_texture().get_image().save_png(
		_out.path_join("launcher_after_esc.png")
	)
	main.queue_free()
	await process_frame
