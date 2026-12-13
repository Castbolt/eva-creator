extends SceneTree
## QA capture of the launcher scenarios (UI spec §0.8, mockups 14a–14i). Needs a real display
## (not --headless), e.g. under Xvfb:
##   godot --display-driver x11 --path launcher --script res://tests/qa/capture_launcher_screens.gd \
##     -- --out=/abs/dir
## Never touches the network: release data is injected and the download stalls on a local socket.

const SCENE_PATH: String = "res://scenes/launcher_main.tscn"
const NOTES_BODY: String = "# What's new in v0.4.0\n\n## Editor\n- Castbolt Product UI System v2 (warm graphite, Oxidized Copper / Deep Patina)\n- 7 node cards with a 3 px category stripe and a 16×16 square marker\n- Separate interface language (EN/RU) and per-project scenario language\n\n## Launcher\n- Bundled SIL OFL 1.1 fonts: IBM Plex Sans, IBM Plex Mono Medium, Archivo Black"

var _out: String = ""
var _tmp: String = ""
var _count: int = 0


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
	if _out.is_empty():
		printerr("capture: pass -- --out=<absolute dir>")
		quit(2)
		return
	_tmp = "user://launcher_capture_%d" % Time.get_ticks_usec()
	_run()


func _run() -> void:
	var _dir_ok: Error = DirAccess.make_dir_recursive_absolute(_out)
	await process_frame
	await _shot_quick_update()
	await _shot_full_dev()
	await _shot_downloading()
	await _shot_errors()
	await _shot_up_to_date()
	await _shot_long_changelog()
	var _cleaned: bool = LauncherFs.remove_tree(_tmp, "user://")
	print("capture: %d screenshots in %s" % [_count, _out])
	quit(0)


func _new_main(case_name: String) -> LauncherMain:
	var base: String = _tmp.path_join(case_name)
	var _made: bool = LauncherFs.ensure_dir(base)
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	var main: LauncherMain = packed.instantiate() as LauncherMain
	main.auto_check_on_ready = false
	main.base_dir = base
	root.add_child(main)
	return main


func _release(tag: String, prerelease: bool, body: String) -> ReleaseInfo:
	var info: ReleaseInfo = ReleaseInfo.new()
	info.tag = tag
	info.prerelease = prerelease
	info.body = body
	info.html_url = "https://example.invalid/%s" % tag
	info.assets = {
		LauncherConfig.META_ASSET: "https://example.invalid/%s/meta" % tag,
		LauncherConfig.SUMS_ASSET: "https://example.invalid/%s/sums" % tag,
	}
	return info


func _entry(tag: String, kind: String) -> InstalledVersion:
	return InstalledVersion.create(tag, tag.trim_prefix("v"), kind, "eva-creator", "4.7.2")


func _meta(tag: String, godot: String, launcher_version: String) -> ReleaseMeta:
	var meta: ReleaseMeta = ReleaseMeta.new()
	meta.tag = tag
	meta.version = tag.trim_prefix("v")
	meta.godot_version = godot
	meta.pck_asset = "eva-creator-%s.pck" % tag
	meta.linux_asset = "eva-creator-%s-linux-x86_64.tar.gz" % tag
	meta.launcher_version = launcher_version
	meta.launcher_linux_asset = "eva-creator-launcher-linux-x86_64.tar.gz"
	return meta


func _save(file_name: String) -> void:
	for _i: int in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var path: String = _out.path_join(file_name)
	if img.save_png(path) == OK:
		_count += 1
		print("capture: %s %s" % [path, img.get_size()])
	else:
		printerr("capture: could not save %s" % path)


func _close(main: LauncherMain) -> void:
	main.queue_free()
	await process_frame


func _shot_quick_update() -> void:
	var main: LauncherMain = _new_main("quick")
	await process_frame
	await _save("launcher_00_idle.png")
	var _r: PackedStringArray = main.state.record_install(_entry("v0.3.1", LauncherConfig.KIND_PCK))
	var list: Array[ReleaseInfo] = [_release("v0.4.0", false, NOTES_BODY)]
	main.apply_releases(list, false)
	main.apply_latest_meta(_meta("v0.4.0", "4.7.2", "1.3.0"))
	await _save("launcher_14a_quick_update.png")
	await _close(main)


func _shot_full_dev() -> void:
	var main: LauncherMain = _new_main("full")
	await process_frame
	var _r: PackedStringArray = main.state.record_install(
		_entry("v0.3.1", LauncherConfig.KIND_FULL)
	)
	main.channel_check.set_pressed_no_signal(true)
	main.state.channel = LauncherConfig.CHANNEL_DEV
	var list: Array[ReleaseInfo] = [_release("v0.5.0-dev.1", true, NOTES_BODY)]
	main.apply_releases(list, false)
	await _save("launcher_14b_full_dev_update.png")
	await _close(main)


func _shot_downloading() -> void:
	var main: LauncherMain = _new_main("download")
	await process_frame
	var _r: PackedStringArray = main.state.record_install(_entry("v0.3.1", LauncherConfig.KIND_PCK))
	var server: TCPServer = TCPServer.new()
	var _listen: Error = server.listen(0, "127.0.0.1")
	var url: String = "http://127.0.0.1:%d/" % server.get_local_port()
	var release: ReleaseInfo = _release("v0.4.0", false, NOTES_BODY)
	release.assets = {
		LauncherConfig.META_ASSET: url + "meta",
		LauncherConfig.SUMS_ASSET: url + "sums",
	}
	var list: Array[ReleaseInfo] = [release]
	main.apply_releases(list, false)
	main.install_latest()
	await process_frame
	var installer: LauncherInstaller = main.find_child("Installer", false, false) as LauncherInstaller
	installer.progress_changed.emit(0.33, "Downloading eva-creator-v0.4.0.pck: 12.4 of 38.0 MB")
	await _save("launcher_14d_downloading.png")
	main.cancel_install()
	for _i: int in range(5):
		await process_frame
	await _save("launcher_14d2_download_cancelled.png")
	server.stop()
	await _close(main)


func _shot_errors() -> void:
	var main: LauncherMain = _new_main("errors")
	await process_frame
	var _r: PackedStringArray = main.state.record_install(_entry("v0.3.1", LauncherConfig.KIND_PCK))
	main.show_check_error(
		"The server is taking too long to respond. Check your connection and try again."
	)
	await _save("launcher_14e_network_error.png")
	main.show_check_error(LauncherLogic.OFFLINE_MESSAGE)
	await _save("launcher_14f_offline.png")
	await _close(main)


func _shot_up_to_date() -> void:
	var main: LauncherMain = _new_main("uptodate")
	await process_frame
	var _r1: PackedStringArray = main.state.record_install(
		_entry("v0.3.1", LauncherConfig.KIND_PCK)
	)
	var _r2: PackedStringArray = main.state.record_install(
		_entry("v0.4.0", LauncherConfig.KIND_FULL)
	)
	var list: Array[ReleaseInfo] = [_release("v0.4.0", false, NOTES_BODY)]
	main.apply_releases(list, false)
	await _save("launcher_14g_uptodate.png")
	main.request_rollback()
	await _save("launcher_14h_rollback_confirm.png")
	await _close(main)


func _shot_long_changelog() -> void:
	var main: LauncherMain = _new_main("long")
	await process_frame
	var _r: PackedStringArray = main.state.record_install(_entry("v0.3.1", LauncherConfig.KIND_PCK))
	var lines: PackedStringArray = PackedStringArray(
		["## What's new in v0.4.0", "", "## Editor", "### Canvas"],
	)
	for i: int in range(12):
		var _a: bool = lines.append(
			"- Change %02d: a long release note line to check wrapping and scrolling" % (i + 1)
		)
	var _h2: bool = lines.append("")
	var _h2b: bool = lines.append("## Launcher")
	for i: int in range(12, 24):
		var _a2: bool = lines.append(
			"- Change %02d: a long release note line to check wrapping and scrolling" % (i + 1)
		)
	var list: Array[ReleaseInfo] = [_release("v0.4.0", false, "\n".join(lines))]
	main.apply_releases(list, false)
	await _save("launcher_14i_long_changelog.png")
	await _close(main)
