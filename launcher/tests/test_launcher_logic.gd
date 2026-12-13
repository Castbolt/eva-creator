extends SceneTree
## Network-free launcher logic suite.
## Source mode:  godot --headless --path launcher --script res://tests/test_launcher_logic.gd
## Export mode:  godot --headless --main-pack <launcher.pck> --script <abs>/test_launcher_logic.gd \
##                 -- --fixtures=<abs>/tests/fixtures

const UNREACHABLE_URL: String = "https://127.0.0.1:1/asset"

var _passed: int = 0
var _failures: Array[String] = []
var _fixtures: String = "res://tests/fixtures"
var _tmp: String = ""
var _installer_suite_finished: bool = false
var _stall_pump_running: bool = false
var _stall_max_gap_usec: int = 0
var _stall_peers: Array[StreamPeerTCP] = []


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--fixtures="):
			_fixtures = arg.trim_prefix("--fixtures=")
	_tmp = "user://launcher_logic_test_%d" % Time.get_ticks_usec()
	_run()


func _run() -> void:
	_expect(LauncherFs.ensure_dir(_tmp), "temp dir created")
	_test_parse_releases()
	_test_select_latest()
	_test_compare_versions()
	_test_godot_versions()
	_test_release_meta()
	_test_install_kind()
	_test_launcher_update_notice()
	_test_sha256sums()
	_test_state_and_rollback()
	_test_state_persistence()
	_test_state_backup()
	_test_state_recovery()
	_test_safe_delete()
	_test_atomic_swap()
	_test_archive_links()
	_test_labels()
	_test_markdown()
	_test_strip_leading_heading()
	_test_scenario_matrix()
	await _test_stall_watchdog()
	_test_backup_scenario_a()
	_test_backup_scenario_b()
	_test_backup_scenario_c()
	_test_first_session_rotation()
	_test_recovered_session_keeps_orphans()
	_test_unsaved_install_not_trusted()
	_test_shortcut_exec_quoting()
	_test_shortcut_data_home()
	_test_shortcut_files()
	_test_http_errors()
	_test_launch_command()
	_test_safe_paths()
	_test_zip_extraction()
	_test_tar_extraction()
	_test_v120_english_only()
	await _test_installer_offline()
	_expect(_installer_suite_finished, "installer: async suite ran to completion")
	_expect(LauncherFs.remove_tree(_tmp, "user://"), "temp dir removed")

	if _failures.is_empty():
		print("LAUNCHER LOGIC SUITE PASSED: %d checks OK, 0 failures." % _passed)
		quit(0)
	else:
		printerr("LAUNCHER LOGIC SUITE FAILED: %d passed, %d failed:" % [_passed, _failures.size()])
		for msg: String in _failures:
			printerr("  - %s" % msg)
		quit(1)


func _expect(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(label)


func _fixture_text(file_name: String) -> String:
	return FileAccess.get_file_as_string(_fixtures.path_join(file_name))


func _find(releases: Array[ReleaseInfo], tag: String) -> ReleaseInfo:
	for info: ReleaseInfo in releases:
		if info.tag == tag:
			return info
	return null


func _fixture_releases() -> Array[ReleaseInfo]:
	return LauncherLogic.parse_releases(_fixture_text("releases.json")).releases


func _meta(file_name: String) -> ReleaseMeta:
	return ReleaseMeta.parse(_fixture_text(file_name))


func _test_parse_releases() -> void:
	var list: ReleaseList = LauncherLogic.parse_releases(_fixture_text("releases.json"))
	_expect(list.error.is_empty(), "releases: fixture parses without error")
	_expect(
		list.releases.size() == 5,
		"releases: 5 tagged releases (got %d)" % list.releases.size(),
	)
	var v020: ReleaseInfo = _find(list.releases, "v0.2.0")
	_expect(v020 != null, "releases: v0.2.0 found")
	if v020 != null:
		_expect(v020.assets.size() == 5, "releases: asset without URL skipped")
		_expect(v020.body == "Лаунчер и быстрые обновления", "releases: Cyrillic body kept")
		_expect(
			v020.asset_url("eva-creator-v0.2.0.pck")
			== "https://example.invalid/v020/eva-creator-v0.2.0.pck",
			"releases: asset URL mapped",
		)
	var draft: ReleaseInfo = _find(list.releases, "v0.2.1")
	_expect(
		draft != null and draft.draft and draft.published_at.is_empty(),
		"releases: draft with null date",
	)
	_expect(
		not LauncherLogic.parse_releases("{not json").error.is_empty(),
		"releases: broken JSON -> error",
	)
	_expect(
		not LauncherLogic.parse_releases("{\"message\": \"Not Found\"}").error.is_empty(),
		"releases: API error object -> error",
	)
	var bom: String = String.chr(LauncherLogic.BOM_CODE) + "[]"
	var ok_response: HttpResponse = HttpResponse.make(
		HTTPRequest.RESULT_SUCCESS,
		200,
		bom.to_utf8_buffer(),
	)
	_expect(
		LauncherLogic.releases_from_response(ok_response, 0.0).error.is_empty(),
		"releases: BOM body accepted",
	)


func _test_select_latest() -> void:
	var releases: Array[ReleaseInfo] = _fixture_releases()
	var stable: ReleaseInfo = LauncherLogic.select_latest(releases, LauncherConfig.CHANNEL_STABLE)
	_expect(
		stable != null and stable.tag == "v0.2.0",
		"select: stable -> v0.2.0 (draft and meta-less skipped)",
	)
	var dev: ReleaseInfo = LauncherLogic.select_latest(releases, LauncherConfig.CHANNEL_DEV)
	_expect(dev != null and dev.tag == "v0.3.0-dev.2", "select: dev -> v0.3.0-dev.2")
	var empty: Array[ReleaseInfo] = []
	_expect(
		LauncherLogic.select_latest(empty, LauncherConfig.CHANNEL_DEV) == null,
		"select: empty -> null",
	)
	var only_dev: Array[ReleaseInfo] = []
	for info: ReleaseInfo in releases:
		if info.prerelease:
			only_dev.append(info)
	_expect(
		LauncherLogic.select_latest(only_dev, LauncherConfig.CHANNEL_STABLE) == null,
		"select: stable ignores dev",
	)
	var newer_stable: ReleaseInfo = ReleaseInfo.new()
	newer_stable.tag = "v0.3.0"
	newer_stable.assets = { LauncherConfig.META_ASSET: "a", LauncherConfig.SUMS_ASSET: "b" }
	var mixed: Array[ReleaseInfo] = releases.duplicate()
	mixed.append(newer_stable)
	var dev_pick: ReleaseInfo = LauncherLogic.select_latest(mixed, LauncherConfig.CHANNEL_DEV)
	_expect(
		dev_pick != null and dev_pick.tag == "v0.3.0",
		"select: dev picks stable newer than prerelease",
	)


func _test_compare_versions() -> void:
	_expect(LauncherLogic.compare_versions("v0.2.0", "0.1.1") == 1, "semver: 0.2.0 > 0.1.1")
	_expect(LauncherLogic.compare_versions("0.1.10", "0.1.9") == 1, "semver: numeric not lexical")
	_expect(LauncherLogic.compare_versions("v1.0.0", "1.0.0") == 0, "semver: v prefix ignored")
	_expect(
		LauncherLogic.compare_versions("0.3.0-dev.2", "0.3.0") == -1,
		"semver: prerelease < release",
	)
	_expect(
		LauncherLogic.compare_versions("0.3.0-dev.10", "0.3.0-dev.9") == 1,
		"semver: natural suffix",
	)
	_expect(
		LauncherLogic.compare_versions("1.0", "1.0.0+build5") == 0,
		"semver: padding and build metadata",
	)
	_expect(LauncherLogic.compare_versions("", "0.0.1") == -1, "semver: empty is lowest")


func _test_godot_versions() -> void:
	_expect(
		LauncherLogic.normalize_godot_version("4.7.2.stable.official.abc") == "4.7.2",
		"godot: long string",
	)
	_expect(LauncherLogic.normalize_godot_version("4.7") == "4.7.0", "godot: missing patch")
	var info: Dictionary = Engine.get_version_info()
	var engine_string: String = LauncherJson.get_str(info, "string")
	_expect(
		LauncherLogic.engine_version() == LauncherLogic.normalize_godot_version(engine_string),
		"godot: engine_version matches %s" % engine_string,
	)
	_expect(LauncherLogic.engine_version().count(".") == 2, "godot: engine_version is X.Y.Z")


func _test_release_meta() -> void:
	var meta: ReleaseMeta = _meta("release_meta_v0.2.0.json")
	_expect(meta.error.is_empty(), "meta: v0.2.0 valid")
	_expect(meta.version == "0.2.0" and meta.tag == "v0.2.0", "meta: version and tag")
	_expect(meta.schema_version == 1 and meta.godot_version == "4.7.2", "meta: schema and engine")
	_expect(
		meta.platform_asset("linux") == "eva-creator-v0.2.0-linux-x86_64.tar.gz",
		"meta: linux asset",
	)
	_expect(
		meta.platform_asset("windows") == "eva-creator-v0.2.0-windows-x86_64.zip",
		"meta: windows asset",
	)
	_expect(meta.platform_asset("macos").is_empty(), "meta: unknown platform")
	_expect(
		meta.launcher_asset("linux") == "eva-creator-launcher-linux-x86_64.tar.gz",
		"meta: launcher asset",
	)
	var legacy: ReleaseMeta = _meta("release_meta_v0.1.1.json")
	_expect(
		legacy.error.is_empty() and legacy.launcher_version.is_empty(),
		"meta: v0.1.1 without launcher fields",
	)
	_expect(
		not _meta("release_meta_future_schema.json").error.is_empty(),
		"meta: future schema rejected",
	)
	_expect(not ReleaseMeta.parse("[1,2]").error.is_empty(), "meta: non-object rejected")
	_expect(
		not ReleaseMeta.parse("{\"version\": \"1\"}").error.is_empty(),
		"meta: missing fields rejected",
	)


func _test_install_kind() -> void:
	var same: ReleaseMeta = _meta("release_meta_v0.2.0.json")
	var newer: ReleaseMeta = _meta("release_meta_new_engine.json")
	_expect(
		LauncherLogic.choose_install_kind(same, "4.7.2") == LauncherConfig.KIND_PCK,
		"kind: same engine -> pck",
	)
	_expect(
		LauncherLogic.choose_install_kind(same, "4.7.2.stable") == LauncherConfig.KIND_PCK,
		"kind: engine string normalized",
	)
	_expect(
		LauncherLogic.choose_install_kind(newer, "4.7.2") == LauncherConfig.KIND_FULL,
		"kind: other engine -> full",
	)
	_expect(
		LauncherLogic.choose_install_kind(same, "4.7.1") == LauncherConfig.KIND_FULL,
		"kind: patch differs -> full",
	)
	var no_pck: ReleaseMeta = _meta("release_meta_v0.2.0.json")
	no_pck.pck_asset = ""
	_expect(
		LauncherLogic.choose_install_kind(no_pck, "4.7.2") == LauncherConfig.KIND_FULL,
		"kind: no pck -> full",
	)
	_expect(
		LauncherLogic.install_asset_name(same, LauncherConfig.KIND_PCK, "linux")
		== "eva-creator-v0.2.0.pck",
		"asset: pck",
	)
	_expect(
		LauncherLogic.install_asset_name(newer, LauncherConfig.KIND_FULL, "windows")
		== "eva-creator-v0.4.0-windows-x86_64.zip",
		"asset: windows full",
	)
	_expect(
		LauncherLogic.install_asset_name(newer, LauncherConfig.KIND_FULL, "linux")
		== "eva-creator-v0.4.0-linux-x86_64.tar.gz",
		"asset: linux full",
	)


func _test_launcher_update_notice() -> void:
	_expect(not LauncherLogic.is_launcher_update_available(null), "notice: no meta")
	_expect(
		not LauncherLogic.is_launcher_update_available(_meta("release_meta_v0.1.1.json")),
		"notice: legacy",
	)
	_expect(
		not LauncherLogic.is_launcher_update_available(_meta("release_meta_v0.2.0.json")),
		"notice: same version",
	)
	_expect(
		LauncherLogic.is_launcher_update_available(_meta("release_meta_new_engine.json")),
		"notice: newer launcher",
	)


func _test_sha256sums() -> void:
	var sums: Dictionary[String, String] = LauncherLogic.parse_sha256sums(
		_fixture_text("SHA256SUMS.fixture")
	)
	_expect(sums.size() == 2, "sums: 2 valid lines (got %d)" % sums.size())
	_expect(sums.has("payload.bin"), "sums: BOM + CRLF line parsed")
	_expect(
		_sum(sums, "release-meta.json", "")
		== "1c7fb4f19523840bf4284cd2fffa4ffda17e6c3722d6673398f086c505e447c6",
		"sums: binary-mode '*' entry, lowercased",
	)
	_expect(
		not sums.has("bogus.txt") and not sums.has("bad-hex.bin"),
		"sums: malformed lines skipped",
	)
	var payload: String = _fixtures.path_join("payload.bin")
	_expect(
		LauncherLogic.sha256_file(payload) == _sum(sums, "payload.bin", "-"),
		"sha: file hash matches SHA256SUMS",
	)
	_expect(LauncherLogic.verify_sha256(payload, _sum(sums, "payload.bin", "")), "sha: verify ok")
	_expect(not LauncherLogic.verify_sha256(payload, "abc"), "sha: short digest rejected")
	var meta_bytes: PackedByteArray = FileAccess.get_file_as_bytes(
		_fixtures.path_join("release_meta_v0.2.0.json")
	)
	_expect(
		LauncherLogic.sha256_bytes(meta_bytes) == _sum(sums, "release-meta.json", "-"),
		"sha: bytes hash",
	)
	var tampered: String = _tmp.path_join("payload_tampered.bin")
	var data: PackedByteArray = FileAccess.get_file_as_bytes(payload)
	data[0] = data[0] ^ 1
	_expect(LauncherFs.write_bytes(tampered, data), "sha: tampered copy written")
	_expect(
		not LauncherLogic.verify_sha256(tampered, _sum(sums, "payload.bin", "")),
		"sha: tampered file rejected",
	)
	_expect(LauncherLogic.sha256_file(_tmp.path_join("missing.bin")).is_empty(), "sha: missing file -> empty")
	_expect(
		LauncherLogic.sha256_bytes("abc".to_utf8_buffer())
		== "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad",
		"sha: known vector",
	)


func _sum(sums: Dictionary[String, String], key: String, fallback: String) -> String:
	var value: String = sums.get(key, fallback)
	return value


func _entry(tag: String) -> InstalledVersion:
	return InstalledVersion.create(
		tag,
		tag.trim_prefix("v"),
		LauncherConfig.KIND_PCK,
		"eva-creator-%s.pck" % tag,
		"4.7.2",
	)


func _test_state_and_rollback() -> void:
	var state: LauncherState = LauncherState.new()
	_expect(not state.can_rollback() and not state.rollback(), "state: nothing to roll back")
	_expect(state.record_install(_entry("v0.1.0")).is_empty(), "state: first install removes nothing")
	_expect(
		state.current.tag == "v0.1.0" and state.previous == null,
		"state: first install current",
	)
	_expect(state.record_install(_entry("v0.1.1")).is_empty(), "state: second install removes nothing")
	_expect(
		state.current.tag == "v0.1.1" and state.previous.tag == "v0.1.0",
		"state: previous kept",
	)
	var removed: PackedStringArray = state.record_install(_entry("v0.2.0"))
	_expect(
		removed == PackedStringArray(["v0.1.0"]),
		"state: oldest version dropped (%s)" % ",".join(removed),
	)
	_expect(state.current.tag == "v0.2.0" and state.previous.tag == "v0.1.1", "state: rotation")
	_expect(state.record_install(_entry("v0.2.0")).is_empty(), "state: reinstall removes nothing")
	_expect(state.previous.tag == "v0.1.1", "state: reinstall keeps previous")
	_expect(state.rollback(), "state: rollback succeeds")
	_expect(
		state.current.tag == "v0.1.1" and state.previous.tag == "v0.2.0",
		"state: rollback swaps",
	)
	_expect(state.record_install(_entry("v0.2.0")).is_empty(), "state: install of previous removes nothing")
	_expect(
		state.current.tag == "v0.2.0" and state.previous.tag == "v0.1.1",
		"state: back to newest",
	)


func _test_state_persistence() -> void:
	var path: String = _tmp.path_join("state.json")
	var fresh: LauncherState = LauncherState.load_from(path)
	_expect(
		fresh.current == null and fresh.channel == LauncherConfig.CHANNEL_STABLE,
		"persist: defaults",
	)
	_expect(fresh.close_on_launch, "persist: close on launch by default")
	var state: LauncherState = LauncherState.new()
	state.channel = LauncherConfig.CHANNEL_DEV
	state.close_on_launch = false
	var _r1: PackedStringArray = state.record_install(_entry("v0.1.1"))
	var full: InstalledVersion = InstalledVersion.create(
		"v0.2.0",
		"0.2.0",
		LauncherConfig.KIND_FULL,
		"eva-creator-v0.2.0-linux-x86_64/eva-creator.x86_64",
		"4.8.0",
	)
	var _r2: PackedStringArray = state.record_install(full)
	_expect(state.save_to(path) == OK, "persist: saved")
	_expect(not FileAccess.file_exists(path + ".tmp"), "persist: temp file renamed")
	var loaded: LauncherState = LauncherState.load_from(path)
	_expect(
		loaded.channel == LauncherConfig.CHANNEL_DEV and not loaded.close_on_launch,
		"persist: settings",
	)
	_expect(
		loaded.current != null and loaded.current.kind == LauncherConfig.KIND_FULL,
		"persist: current kind",
	)
	_expect(loaded.current.launch_file == full.launch_file, "persist: launch file")
	_expect(loaded.previous != null and loaded.previous.tag == "v0.1.1", "persist: previous")

	_expect(
		LauncherFs.write_bytes(path, "{broken".to_utf8_buffer()),
		"persist: corrupt file written",
	)
	var broken: LauncherState = LauncherState.load_from(path)
	_expect(broken.load_failed, "persist: corrupt -> load_failed")
	_expect(
		not broken.trusted and not broken.can_prune("v0.2.0"),
		"persist: corrupt state is never trusted",
	)
	_expect(LauncherFs.write_bytes(path, PackedByteArray()), "persist: empty file written")
	_expect(LauncherState.load_from(path).load_failed, "persist: empty file -> load_failed")
	var unsafe: String = JSON.stringify(
		{
			"current": { "tag": "../../etc", "kind": "pck", "launch_file": "x.pck" },
			"previous": { "tag": "v0.1.0", "kind": "full", "launch_file": "a/eva-creator.x86_64" },
			"channel": "weird",
		},
	)
	_expect(LauncherFs.write_bytes(path, unsafe.to_utf8_buffer()), "persist: unsafe file written")
	var sanitized: LauncherState = LauncherState.load_from(path)
	_expect(
		sanitized.current != null and sanitized.current.tag == "v0.1.0",
		"persist: unsafe current dropped",
	)
	_expect(sanitized.previous == null, "persist: previous promoted")
	_expect(
		sanitized.channel == LauncherConfig.CHANNEL_STABLE,
		"persist: unknown channel -> stable",
	)


func _test_state_backup() -> void:
	var path: String = _tmp.path_join("backup/state.json")
	_expect(LauncherFs.ensure_dir(path.get_base_dir()), "backup: dir")
	var state: LauncherState = LauncherState.new()
	var _r1: PackedStringArray = state.record_install(_entry("v0.1.1"))
	_expect(state.save_to(path) == OK, "backup: first save")
	var _r2: PackedStringArray = state.record_install(_entry("v0.2.0"))
	_expect(state.save_to(path) == OK, "backup: second save")
	_expect(
		FileAccess.get_file_as_string(LauncherState.backup_path(path))
		== FileAccess.get_file_as_string(path),
		"backup: .bak is a copy of the new file, never lagging",
	)
	var primary: LauncherState = LauncherState.load_from(path)
	_expect(primary.trusted and not primary.load_failed, "backup: valid primary is trusted")
	_expect(
		LauncherFs.write_bytes(path, "{\"current\": {\"tag\": \"v0.1".to_utf8_buffer()),
		"backup: truncate",
	)
	var restored: LauncherState = LauncherState.load_from(path)
	_expect(
		restored.current != null and restored.current.tag == "v0.2.0",
		"backup: .bak used for content",
	)
	_expect(not restored.trusted and restored.load_failed, "backup: .bak state is never trusted")
	_expect(not restored.can_prune("v0.1.1"), "backup: .bak state cannot prune")


## Simulates the launcher start: load, reconcile with disk, clean temp dirs.
func _start(installer: LauncherInstaller) -> LauncherState:
	var state: LauncherState = LauncherState.load_from(installer.state_path())
	var _changed: bool = installer.recover_state(state)
	installer.clean_temp_dirs()
	return state


func _new_installer(base: String) -> LauncherInstaller:
	var installer: LauncherInstaller = LauncherInstaller.new()
	installer.base_dir = base
	installer.platform = LauncherConfig.PLATFORM_LINUX
	installer.runner_source = "/opt/launcher/eva-creator-launcher.x86_64"
	return installer


func _install(installer: LauncherInstaller, state: LauncherState, tag: String) -> void:
	_make_install(installer.base_dir, tag, false)
	_expect(
		commit_ok(installer.commit_install(state, _runner_entry(tag))),
		"flow: install %s" % tag,
	)


func commit_ok(err: Error) -> bool:
	return err == OK


func _runner_entry(tag: String) -> InstalledVersion:
	return InstalledVersion.create(
		tag,
		tag.trim_prefix("v"),
		LauncherConfig.KIND_PCK,
		"eva-creator.x86_64",
		"4.7.2",
	)


## [M-14] A: update, then state.json truncated/empty -> the new version survives and is current,
## including when state.json.bak lags behind the disk (written by an older launcher build).
func _test_backup_scenario_a() -> void:
	for content: String in ["{\"current\": {\"tag\": \"v0.1", "", "[]"]:
		for stale_backup: bool in [false, true]:
			var base: String = _tmp.path_join(
				"scenario_a_%d_%d" % [content.length(), int(stale_backup)]
			)
			var installer: LauncherInstaller = _new_installer(base)
			var state: LauncherState = _start(installer)
			_install(installer, state, "v0.1.1")
			if stale_backup:
				_expect(
					DirAccess.copy_absolute(
						installer.state_path(),
						LauncherState.backup_path(installer.state_path()),
					)
					== OK,
					"A: stale backup with v0.1.1 only",
				)
			state = _start(installer)
			_install(installer, state, "v0.2.0")
			if stale_backup:
				var old: LauncherState = LauncherState.new()
				var _r: PackedStringArray = old.record_install(_runner_entry("v0.1.1"))
				_expect(
					LauncherFs.write_bytes(
						LauncherState.backup_path(installer.state_path()),
						JSON.stringify(old.to_dict()).to_utf8_buffer(),
					),
					"A: backup lags behind disk",
				)
			_expect(
				LauncherFs.write_bytes(installer.state_path(), content.to_utf8_buffer()),
				"A: state damaged",
			)
			var after: LauncherState = _start(installer)
			var label: String = "A('%s', stale .bak=%s)" % [content, stale_backup]
			_expect(
				DirAccess.dir_exists_absolute(installer.version_dir("v0.2.0")),
				label + ": v0.2.0 kept",
			)
			_expect(
				DirAccess.dir_exists_absolute(installer.version_dir("v0.1.1")),
				label + ": v0.1.1 kept",
			)
			_expect(
				after.load_failed and not after.trusted,
				label + ": reported as damaged, untrusted",
			)
			_expect(
				after.current != null and after.current.tag == "v0.2.0",
				label + ": newest on disk is current",
			)
			_expect(
				after.previous != null and after.previous.tag == "v0.1.1",
				label + ": previous from disk",
			)
			installer.free()


## [M-14] B: v0.1.1 -> v0.2.0 -> v0.3.3, empty state.json -> v0.3.3 kept, rollback offers an
## existing version only.
func _test_backup_scenario_b() -> void:
	var installer: LauncherInstaller = _new_installer(_tmp.path_join("scenario_b"))
	var state: LauncherState = _start(installer)
	_install(installer, state, "v0.1.1")
	state = _start(installer)
	_install(installer, state, "v0.2.0")
	state = _start(installer)
	_expect(state.trusted, "B: normal start is trusted")
	_install(installer, state, "v0.3.3")
	_expect(
		not DirAccess.dir_exists_absolute(installer.version_dir("v0.1.1")),
		"B: trusted update drops v0.1.1",
	)
	_expect(LauncherFs.write_bytes(installer.state_path(), PackedByteArray()), "B: state emptied")
	var after: LauncherState = _start(installer)
	_expect(DirAccess.dir_exists_absolute(installer.version_dir("v0.3.3")), "B: v0.3.3 kept")
	_expect(DirAccess.dir_exists_absolute(installer.version_dir("v0.2.0")), "B: v0.2.0 kept")
	_expect(after.current != null and after.current.tag == "v0.3.3", "B: v0.3.3 is current")
	_expect(after.previous != null and after.previous.tag == "v0.2.0", "B: rollback target exists")
	_expect(LauncherLogic.rollback_button_text(after) == "Roll back to v0.2.0", "B: rollback label")
	installer.free()


## [M-14] C: invalid current, valid previous -> nothing deleted, the current version is kept.
func _test_backup_scenario_c() -> void:
	var installer: LauncherInstaller = _new_installer(_tmp.path_join("scenario_c"))
	var state: LauncherState = _start(installer)
	_install(installer, state, "v0.1.1")
	state = _start(installer)
	_install(installer, state, "v0.2.0")
	var broken: String = JSON.stringify(
		{
			"current": { "tag": "../../x", "kind": "pck", "launch_file": "eva-creator.x86_64" },
			"previous": _runner_entry("v0.1.1").to_dict(),
		},
	)
	_expect(
		LauncherFs.write_bytes(installer.state_path(), broken.to_utf8_buffer()),
		"C: state written",
	)
	var after: LauncherState = _start(installer)
	_expect(after.load_failed and not after.trusted, "C: partial state untrusted")
	_expect(DirAccess.dir_exists_absolute(installer.version_dir("v0.2.0")), "C: v0.2.0 kept")
	_expect(after.current != null and after.current.tag == "v0.2.0", "C: v0.2.0 is current")
	_expect(after.previous != null and after.previous.tag == "v0.1.1", "C: v0.1.1 is previous")
	_install(installer, after, "v0.3.3")
	_expect(
		DirAccess.dir_exists_absolute(installer.version_dir("v0.1.1")),
		"C: untrusted session deletes nothing",
	)
	installer.free()


## [m-17] Fresh HOME, one launcher run: v0.1.1, then updates to v0.2.0 and v0.3.3 -> only the
## current and previous versions stay (the session trusts what it installed and saved itself).
func _test_first_session_rotation() -> void:
	var installer: LauncherInstaller = _new_installer(_tmp.path_join("дом пользователя/m17"))
	var state: LauncherState = _start(installer)
	_expect(not state.trusted, "m-17: first run starts untrusted")
	for tag: String in ["v0.1.1", "v0.2.0", "v0.3.3"]:
		_install(installer, state, tag)
	var dirs: PackedStringArray = LauncherFs.list_dirs(installer.versions_dir())
	dirs.sort()
	_expect(
		dirs == PackedStringArray(["v0.2.0", "v0.3.3"]),
		"m-17: only current and previous kept (%s)" % ",".join(dirs),
	)
	_expect(state.current.tag == "v0.3.3" and state.previous.tag == "v0.2.0", "m-17: state rotated")
	var reloaded: LauncherState = _start(installer)
	_expect(
		reloaded.trusted and reloaded.current.tag == "v0.3.3",
		"m-17: next run loads a trusted state",
	)
	installer.free()


## [m-17] A recovered session deletes only versions it installed itself; versions it found on
## disk stay (the invariant: never delete what no trusted state referenced).
func _test_recovered_session_keeps_orphans() -> void:
	var installer: LauncherInstaller = _new_installer(_tmp.path_join("m17_recovered"))
	_make_install(installer.base_dir, "v0.2.0", false)
	_make_install(installer.base_dir, "v0.3.3", false)
	_expect(
		LauncherFs.write_bytes(installer.state_path(), PackedByteArray()),
		"m-17 recovered: empty state",
	)
	var state: LauncherState = _start(installer)
	_expect(state.save_to(installer.state_path()) == OK, "m-17 recovered: repaired state saved")
	_install(installer, state, "v0.4.0")
	_install(installer, state, "v0.4.1")
	_install(installer, state, "v0.5.0")
	var dirs: PackedStringArray = LauncherFs.list_dirs(installer.versions_dir())
	dirs.sort()
	_expect(
		dirs == PackedStringArray(["v0.2.0", "v0.3.3", "v0.4.1", "v0.5.0"]),
		"m-17 recovered: disk versions kept, own v0.4.0 dropped (%s)" % ",".join(dirs),
	)
	installer.free()


func _test_unsaved_install_not_trusted() -> void:
	var path: String = _tmp.path_join("m17_unsaved/state.json")
	_expect(LauncherFs.ensure_dir(path.get_base_dir()), "m-17 unsaved: dir")
	var state: LauncherState = LauncherState.new()
	var _r1: PackedStringArray = state.record_install(_entry("v0.1.1"))
	_expect(not state.can_prune("v0.1.1"), "m-17 unsaved: install without save is not trusted")
	_expect(state.save_to(path) == OK, "m-17 unsaved: saved")
	_expect(state.can_prune("v0.1.1"), "m-17 unsaved: own saved install is trusted")
	_expect(not state.can_prune("v0.0.9"), "m-17 unsaved: unknown version is not trusted")
	_expect(LauncherState.load_from(path).desktop_shortcut, "shortcut setting: enabled by default")
	state.desktop_shortcut = false
	_expect(state.save_to(path) == OK, "shortcut setting: saved")
	_expect(not LauncherState.load_from(path).desktop_shortcut, "shortcut setting: persisted")


## Decodes an Exec value back into arguments (string escapes, then quoting, then %%).
func _parse_exec(value: String) -> PackedStringArray:
	var unescaped: String = ""
	var i: int = 0
	while i < value.length():
		var c: String = value[i]
		if c == "\\" and i + 1 < value.length():
			var n: String = value[i + 1]
			var escapes: Dictionary[String, String] = {
				"s": " ",
				"n": "\n",
				"t": "\t",
				"r": "\r",
				"\\": "\\",
			}
			var mapped: String = escapes.get(n, "\\" + n)
			unescaped += mapped
			i += 2
			continue
		unescaped += c
		i += 1
	var args: PackedStringArray = PackedStringArray()
	var arg: String = ""
	var in_quotes: bool = false
	i = 0
	while i < unescaped.length():
		var c: String = unescaped[i]
		if in_quotes and c == "\\" and i + 1 < unescaped.length():
			arg += unescaped[i + 1]
			i += 2
			continue
		if c == "\"":
			in_quotes = not in_quotes
		elif c == " " and not in_quotes:
			if not arg.is_empty():
				var _a: bool = args.append(arg.replace("%%", "%"))
			arg = ""
		else:
			arg += c
		i += 1
	if not arg.is_empty():
		var _b: bool = args.append(arg.replace("%%", "%"))
	return args


func _test_shortcut_exec_quoting() -> void:
	_expect(
		LauncherShortcut.quote_exec_arg("/home/Ева Иванова/Eva Creator/eva-creator-launcher.x86_64")
		== "\"/home/Ева Иванова/Eva Creator/eva-creator-launcher.x86_64\"",
		"exec: spaces and Cyrillic quoted",
	)
	var tricky: String = "/opt/a\\b/$HOME \"q\" `c` 100%/лаунчер.x86_64"
	var quoted: String = LauncherShortcut.quote_exec_arg(tricky)
	_expect(
		quoted == "\"/opt/a\\\\\\\\b/\\\\$HOME \\\\\"q\\\\\" \\\\`c\\\\` 100%%/лаунчер.x86_64\"",
		"exec: reserved characters escaped (%s)" % quoted,
	)
	_expect(
		_parse_exec(quoted) == PackedStringArray([tricky]),
		"exec: round trip (%s)" % ",".join(_parse_exec(quoted)),
	)
	_expect(LauncherShortcut.is_valid_exec_path(tricky), "exec: tricky path accepted")
	_expect(not LauncherShortcut.is_valid_exec_path("relative/launcher"), "exec: relative rejected")
	_expect(not LauncherShortcut.is_valid_exec_path("/opt/a\nb"), "exec: newline rejected")
	var entry: String = LauncherShortcut.desktop_entry("/home/Ева Иванова/eva launcher.x86_64")
	_expect(entry.begins_with("[Desktop Entry]\n"), "desktop: group header first")
	_expect(
		entry.contains("\nExec=\"/home/Ева Иванова/eva launcher.x86_64\"\n"),
		"desktop: Exec points to the launcher",
	)
	_expect(entry.contains("\nIcon=eva-creator\n"), "desktop: themed icon name")
	_expect(
		entry.contains("\nStartupWMClass=Eva Creator Launcher\n"),
		"desktop: StartupWMClass matches the launcher window",
	)
	var project_name: String = ProjectSettings.get_setting("application/config/name", "")
	_expect(LauncherShortcut.WM_CLASS == project_name, "desktop: WM class is the project name")


func _test_shortcut_data_home() -> void:
	_expect(
		LauncherShortcut.data_home("/home/Ева Иванова", "") == "/home/Ева Иванова/.local/share",
		"data home: default under HOME",
	)
	_expect(
		LauncherShortcut.data_home("/home/u", "/data/xdg dir/") == "/data/xdg dir",
		"data home: absolute XDG_DATA_HOME wins",
	)
	_expect(
		LauncherShortcut.data_home("/home/u", "relative/xdg") == "/home/u/.local/share",
		"data home: relative XDG_DATA_HOME ignored",
	)
	_expect(LauncherShortcut.data_home("", "") == "", "data home: none without HOME")


## Menu entry files under a HOME whose path has a space and Cyrillic letters, with and without
## XDG_DATA_HOME; only the launcher's own files are written and removed.
func _test_shortcut_files() -> void:
	var saved_home: String = OS.get_environment("HOME")
	var had_xdg: bool = OS.has_environment("XDG_DATA_HOME")
	var saved_xdg: String = OS.get_environment("XDG_DATA_HOME")
	var home: String = ProjectSettings.globalize_path(_tmp.path_join("Домашняя папка"))
	var exec: String = home.path_join("Программы/Eva Creator/eva-creator-launcher.x86_64")
	OS.set_environment("HOME", home)
	OS.unset_environment("XDG_DATA_HOME")
	var data_dir: String = LauncherShortcut.default_data_home()
	_expect(data_dir == home.path_join(".local/share"), "shortcut: data dir from HOME")
	var foreign: String = data_dir.path_join("applications/other-app.desktop")
	_expect(LauncherFs.write_bytes(foreign, "x".to_utf8_buffer()), "shortcut: foreign entry")
	_expect(LauncherShortcut.install(data_dir, exec).is_empty(), "shortcut: installed")
	var desktop: String = data_dir.path_join("applications/eva-creator.desktop")
	_expect(
		FileAccess.get_file_as_string(desktop) == LauncherShortcut.desktop_entry(exec),
		"shortcut: desktop entry written",
	)
	_expect(
		_parse_exec(_desktop_value(desktop, "Exec")) == PackedStringArray([exec]),
		"shortcut: Exec decodes to the launcher path",
	)
	for size: int in LauncherShortcut.ICON_SIZES:
		var icon: String = data_dir.path_join(
			"icons/hicolor/%dx%d/apps/eva-creator.png" % [size, size]
		)
		var image: Image = Image.load_from_file(icon)
		_expect(
			image != null and image.get_width() == size and image.get_height() == size,
			"shortcut: %d px icon" % size,
		)
	_expect(not FileAccess.file_exists(desktop + ".tmp"), "shortcut: no temp file left")
	_expect(
		LauncherShortcut.refresh(data_dir, exec).is_empty()
		and FileAccess.get_file_as_string(desktop) == LauncherShortcut.desktop_entry(exec),
		"shortcut: refresh keeps an up-to-date entry",
	)
	var moved: String = home.path_join("Новая папка/eva-creator-launcher.x86_64")
	_expect(LauncherShortcut.refresh(data_dir, moved).is_empty(), "shortcut: refresh after move")
	_expect(
		_parse_exec(_desktop_value(desktop, "Exec")) == PackedStringArray([moved]),
		"shortcut: refresh updates Exec",
	)
	_expect(LauncherShortcut.remove(data_dir).is_empty(), "shortcut: removed")
	_expect(not FileAccess.file_exists(desktop), "shortcut: desktop entry gone")
	_expect(
		not FileAccess.file_exists(LauncherShortcut.icon_path(data_dir, 48)),
		"shortcut: icons gone",
	)
	_expect(FileAccess.file_exists(foreign), "shortcut: foreign entry untouched")
	_expect(
		LauncherShortcut.refresh(data_dir, exec).is_empty() and not FileAccess.file_exists(desktop),
		"shortcut: refresh does not recreate a removed entry",
	)

	var xdg: String = home.path_join("данные XDG")
	OS.set_environment("XDG_DATA_HOME", xdg)
	_expect(LauncherShortcut.default_data_home() == xdg, "shortcut: XDG_DATA_HOME respected")
	_expect(LauncherShortcut.install(xdg, exec).is_empty(), "shortcut: installed into XDG dir")
	_expect(
		FileAccess.file_exists(xdg.path_join("applications/eva-creator.desktop")),
		"shortcut: XDG desktop entry",
	)
	_expect(LauncherShortcut.remove(xdg).is_empty(), "shortcut: XDG entry removed")
	_expect(
		not LauncherShortcut.install(xdg, "relative/path").is_empty(),
		"shortcut: invalid Exec rejected",
	)
	_expect(
		not FileAccess.file_exists(xdg.path_join("applications/eva-creator.desktop")),
		"shortcut: nothing written for invalid Exec",
	)

	OS.set_environment("HOME", saved_home)
	if had_xdg:
		OS.set_environment("XDG_DATA_HOME", saved_xdg)
	else:
		OS.unset_environment("XDG_DATA_HOME")


func _desktop_value(path: String, key: String) -> String:
	for line: String in FileAccess.get_file_as_string(path).split("\n"):
		if line.begins_with(key + "="):
			return line.trim_prefix(key + "=")
	return ""


func _make_install(base: String, tag: String, full: bool) -> void:
	var dir: String = base.path_join("versions").path_join(tag)
	if full:
		var root: String = dir.path_join("eva-creator-%s-linux-x86_64" % tag)
		var _a: bool = LauncherFs.write_bytes(
			root.path_join("eva-creator.x86_64"),
			PackedByteArray([1]),
		)
		var _b: bool = LauncherFs.write_bytes(
			root.path_join("eva-creator.pck"),
			PackedByteArray([1]),
		)
	else:
		var _c: bool = LauncherFs.write_bytes(
			dir.path_join("eva-creator.x86_64"),
			PackedByteArray([1]),
		)
		var _d: bool = LauncherFs.write_bytes(
			dir.path_join("eva-creator.pck"),
			PackedByteArray([1]),
		)


## [M-11] A corrupted/empty state.json must not delete installed versions.
func _test_state_recovery() -> void:
	var base: String = _tmp.path_join("recovery")
	var installer: LauncherInstaller = LauncherInstaller.new()
	installer.base_dir = base
	installer.platform = LauncherConfig.PLATFORM_LINUX
	installer.runner_source = "/opt/launcher/eva-creator-launcher.x86_64"
	_make_install(base, "v0.1.1", false)
	_make_install(base, "v0.2.0", true)
	_expect(LauncherFs.ensure_dir(base.path_join("versions/v0.0.9")), "recovery: junk dir")
	_expect(
		LauncherFs.ensure_dir(base.path_join("versions/.staging-v0.3.0")),
		"recovery: leftover staging",
	)
	for content: String in [
		"{\"current\": {\"tag\": \"v0.1",
		"",
		"{\"current\": {\"tag\": \"../x\"}}",
	]:
		_expect(
			LauncherFs.write_bytes(installer.state_path(), content.to_utf8_buffer()),
			"recovery: state written",
		)
		var state: LauncherState = LauncherState.load_from(installer.state_path())
		installer.clean_temp_dirs()
		_expect(
			DirAccess.dir_exists_absolute(installer.version_dir("v0.1.1")),
			"recovery: v0.1.1 kept ('%s')" % content,
		)
		_expect(
			DirAccess.dir_exists_absolute(installer.version_dir("v0.2.0")),
			"recovery: v0.2.0 kept ('%s')" % content,
		)
		_expect(installer.recover_state(state), "recovery: recovered ('%s')" % content)
		_expect(
			state.current != null and state.current.tag == "v0.2.0",
			"recovery: newest is current",
		)
		_expect(state.current.kind == LauncherConfig.KIND_FULL, "recovery: full build detected")
		_expect(
			state.previous != null and state.previous.tag == "v0.1.1",
			"recovery: previous detected",
		)
		_expect(state.previous.kind == LauncherConfig.KIND_PCK, "recovery: pck install detected")
		_expect(
			not state.can_prune("v0.1.1") and not state.can_prune("v0.2.0"),
			"recovery: recovered state not trusted for pruning",
		)
		installer.clean_temp_dirs()
		_expect(
			DirAccess.dir_exists_absolute(installer.version_dir("v0.0.9")),
			"recovery: unknown dir kept",
		)
	_expect(
		not DirAccess.dir_exists_absolute(installer.version_dir(".staging-v0.3.0")),
		"recovery: leftovers removed",
	)
	var launch: LaunchCommand = LauncherLogic.build_launch_command(
		LauncherState.load_from(installer.state_path()).current,
		"",
	)
	_expect(not launch.error.is_empty(), "recovery: broken state alone cannot launch")
	installer.free()


## Reinstalling a version swaps directories atomically; a locked old directory (running editor on
## Windows, simulated with a read-only parent) leaves the installed version untouched.
func _test_atomic_swap() -> void:
	var installer: LauncherInstaller = LauncherInstaller.new()
	installer.base_dir = _tmp.path_join("swap")
	var final_dir: String = installer.version_dir("v0.2.0")
	var staging: String = installer.versions_dir().path_join(".staging-v0.2.0")
	_expect(
		LauncherFs.write_bytes(final_dir.path_join("old.txt"), PackedByteArray([1])),
		"swap: old install",
	)
	_expect(
		LauncherFs.write_bytes(staging.path_join("new.txt"), PackedByteArray([2])),
		"swap: staging",
	)
	_expect(installer._swap_in(staging, final_dir).is_empty(), "swap: reinstall succeeds")
	_expect(FileAccess.file_exists(final_dir.path_join("new.txt")), "swap: new files in place")
	_expect(not FileAccess.file_exists(final_dir.path_join("old.txt")), "swap: old files gone")
	_expect(
		LauncherFs.list_dirs(installer.versions_dir()) == PackedStringArray(["v0.2.0"]),
		"swap: no leftovers",
	)
	if OS.get_name() == "Linux":
		var versions_abs: String = ProjectSettings.globalize_path(installer.versions_dir())
		_expect(
			LauncherFs.write_bytes(staging.path_join("newer.txt"), PackedByteArray([3])),
			"swap: second staging",
		)
		_expect(FileAccess.set_unix_permissions(versions_abs, 365) == OK, "swap: lock versions dir")
		var locked: String = installer._swap_in(staging, final_dir)
		_expect(
			FileAccess.set_unix_permissions(versions_abs, 493) == OK,
			"swap: unlock versions dir",
		)
		_expect(locked.contains("Close the editor"), "swap: locked install reported (%s)" % locked)
		_expect(
			FileAccess.file_exists(final_dir.path_join("new.txt")),
			"swap: installed version untouched",
		)
	installer.free()


## [M-12] Deletion never follows symlinks and never leaves the given root.
func _test_safe_delete() -> void:
	if OS.get_name() != "Linux":
		return
	var outside: String = ProjectSettings.globalize_path(_tmp.path_join("outside"))
	var canary: String = outside.path_join("Документы/story.json")
	_expect(LauncherFs.write_bytes(canary, "keep".to_utf8_buffer()), "delete: canary")
	var root: String = _tmp.path_join("root")
	var tree: String = ProjectSettings.globalize_path(root.path_join("versions/v1"))
	_expect(LauncherFs.write_bytes(tree.path_join("a.txt"), PackedByteArray([1])), "delete: tree")
	var output: Array = []
	var _l1: int = OS.execute(
		"ln",
		PackedStringArray(["-s", outside, tree.path_join("userdocs")]),
		output,
	)
	var _l2: int = OS.execute(
		"ln",
		PackedStringArray(["-s", canary, tree.path_join("file-link")]),
		output,
	)
	var _l3: int = OS.execute(
		"ln",
		PackedStringArray(
			["-s", outside, ProjectSettings.globalize_path(root.path_join("versions/v2"))]
		),
		output,
	)
	_expect(LauncherFs.is_link(tree.path_join("userdocs")), "delete: link created")
	_expect(
		LauncherFs.find_link(ProjectSettings.globalize_path(root)) != "",
		"delete: find_link sees links",
	)
	_expect(
		LauncherFs.remove_tree(root.path_join("versions/v1"), root),
		"delete: tree with links removed",
	)
	_expect(
		LauncherFs.remove_tree(root.path_join("versions/v2"), root),
		"delete: top-level link removed",
	)
	_expect(FileAccess.get_file_as_string(canary) == "keep", "delete: canary outside survived")
	_expect(not LauncherFs.remove_tree(outside, root), "delete: path outside root refused")
	_expect(
		not LauncherFs.remove_tree(root.path_join("../outside"), root),
		"delete: '..' escape refused",
	)
	_expect(not LauncherFs.remove_tree(root, root), "delete: root itself refused")
	var _l4: int = OS.execute(
		"ln",
		PackedStringArray(["-s", outside, ProjectSettings.globalize_path(root.path_join("hop"))]),
		output,
	)
	_expect(
		not LauncherFs.remove_tree(root.path_join("hop/Документы"), root),
		"delete: path through a link refused",
	)
	_expect(FileAccess.file_exists(canary), "delete: canary still there")


## [M-12] Archives with links are rejected before anything is written outside staging.
func _test_archive_links() -> void:
	var zip_link: String = LauncherFs.zip_symlink_entry(_fixtures.path_join("symlink.zip"))
	_expect(zip_link == "eva/link", "archive: zip symlink entry detected (%s)" % zip_link)
	var zip_error: String = LauncherFs.extract_archive(
		_fixtures.path_join("symlink.zip"),
		_tmp.path_join("zip_link_out"),
	)
	_expect(zip_error.contains("link"), "archive: zip with symlink rejected (%s)" % zip_error)
	_expect(
		not DirAccess.dir_exists_absolute(_tmp.path_join("zip_link_out/eva")),
		"archive: zip not extracted",
	)
	if OS.get_name() != "Linux":
		return
	var src: String = ProjectSettings.globalize_path(_tmp.path_join("tar_link_src"))
	var outside: String = ProjectSettings.globalize_path(_tmp.path_join("tar_outside"))
	_expect(
		LauncherFs.write_bytes(outside.path_join("canary.txt"), "keep".to_utf8_buffer()),
		"archive: canary",
	)
	_expect(
		LauncherFs.write_bytes(src.path_join("eva/eva-creator.x86_64"), PackedByteArray([1])),
		"archive: src",
	)
	var output: Array = []
	var _l: int = OS.execute(
		"ln",
		PackedStringArray(["-s", outside, src.path_join("eva/link")]),
		output,
	)
	var archive: String = ProjectSettings.globalize_path(_tmp.path_join("link.tar.gz"))
	var code: int = OS.execute(
		"tar",
		PackedStringArray(["-czf", archive, "-C", src, "eva"]),
		output,
		true,
	)
	_expect(code == 0, "archive: tar with symlink created")
	var tar_error: String = LauncherFs.extract_archive(archive, _tmp.path_join("tar_link_out"))
	_expect(tar_error.contains("link"), "archive: tar with symlink rejected (%s)" % tar_error)
	_expect(
		not DirAccess.dir_exists_absolute(_tmp.path_join("tar_link_out/eva")),
		"archive: tar not extracted",
	)
	var hard_src: String = ProjectSettings.globalize_path(_tmp.path_join("tar_hard_src"))
	_expect(
		LauncherFs.write_bytes(hard_src.path_join("eva/a.bin"), PackedByteArray([1])),
		"archive: hard src",
	)
	var _h: int = OS.execute(
		"ln",
		PackedStringArray([hard_src.path_join("eva/a.bin"), hard_src.path_join("eva/b.bin")]),
		output,
	)
	var hard_archive: String = ProjectSettings.globalize_path(_tmp.path_join("hard.tar.gz"))
	var _t: int = OS.execute(
		"tar",
		PackedStringArray(["-czf", hard_archive, "-C", hard_src, "eva"]),
		output,
		true,
	)
	_expect(
		not LauncherFs.extract_archive(hard_archive, _tmp.path_join("hard_out")).is_empty(),
		"archive: hardlink rejected",
	)
	_expect(
		FileAccess.get_file_as_string(outside.path_join("canary.txt")) == "keep",
		"archive: canary intact",
	)


func _test_labels() -> void:
	var latest: ReleaseInfo = ReleaseInfo.new()
	latest.tag = "v0.2.0"
	_expect(
		LauncherLogic.install_action(null, null) == LauncherLogic.InstallAction.NONE,
		"label: nothing",
	)
	_expect(
		LauncherLogic.install_action(null, latest) == LauncherLogic.InstallAction.INSTALL,
		"label: install",
	)
	_expect(
		LauncherLogic.install_action(_entry("v0.1.1"), latest) == LauncherLogic.InstallAction.UPDATE,
		"label: update",
	)
	_expect(
		LauncherLogic.install_action(_entry("v0.2.0"), latest)
		== LauncherLogic.InstallAction.REINSTALL,
		"label: reinstall",
	)
	var newer: LauncherLogic.InstallAction = LauncherLogic.install_action(
		_entry("v0.3.0-dev.1"),
		latest,
	)
	_expect(newer == LauncherLogic.InstallAction.NEWER_INSTALLED, "label: never offer a downgrade")
	_expect(
		LauncherLogic.install_button_text(newer, "v0.2.0") == "Latest version installed",
		"label: newest installed text",
	)
	var state: LauncherState = LauncherState.new()
	_expect(LauncherLogic.rollback_button_text(state).is_empty(), "label: no rollback")
	var _r1: PackedStringArray = state.record_install(_entry("v0.1.1"))
	var _r2: PackedStringArray = state.record_install(_entry("v0.2.0"))
	_expect(
		LauncherLogic.rollback_button_text(state) == "Roll back to v0.1.1",
		"label: roll back to older",
	)
	var _rb: bool = state.rollback()
	_expect(
		LauncherLogic.rollback_button_text(state) == "Return to v0.2.0",
		"label: return to newer",
	)


func _test_markdown() -> void:
	var md: String = "## Fixed\r\n- **CSV** import of `[x]` keys\n  * nested *item*\nSee [notes](https://example.invalid) [b]raw[/b]"
	var bb: String = LauncherLogic.markdown_to_bbcode(md)
	var lines: PackedStringArray = bb.split("\n")
	_expect(lines.size() == 4, "md: 4 lines (%d)" % lines.size())
	_expect(
		lines[0] == "[font_size=14][b]Fixed[/b][/font_size]",
		"md: H2 heading uses 14 px SemiBold (%s)" % lines[0],
	)
	var sub_bb: String = LauncherLogic.markdown_to_bbcode("## Editor\n- item\n\n### Details\n- sub")
	_expect(
		sub_bb.contains("[font_size=14][b]Editor[/b][/font_size]")
		and sub_bb.contains("[font_size=13][color=#99978e][b]Details[/b][/color][/font_size]")
		and not sub_bb.contains("font_size=26") and not sub_bb.contains("font_size=22"),
		"R-P1-05: H2=14px primary, H3=13px muted, no 26/22px headings (%s)" % sub_bb,
	)
	_expect(
		lines[1] == "[ul bullet=•][b]CSV[/b] import of [code][lb]x[rb][/code] keys",
		"md: bold, code (%s)" % lines[1],
	)
	_expect(
		lines[2] == "[ul bullet=–]nested [i]item[/i][/ul][/ul]",
		"md: nested list, italic (%s)" % lines[2],
	)
	_expect(
		lines[3] == "See notes [lb]b[rb]raw[lb]/b[rb]",
		"md: link text, BBCode escaped (%s)" % lines[3],
	)
	var label: RichTextLabel = RichTextLabel.new()
	label.bbcode_enabled = true
	label.text = bb
	_expect(label.get_parsed_text().contains("[b]raw[/b]"), "md: escaped BBCode shown literally")
	_expect(not label.get_parsed_text().contains("**"), "md: no raw markdown left")
	_expect(
		label.get_paragraph_count() == 4,
		"md: list items do not add blank paragraphs (%d)" % label.get_paragraph_count(),
	)
	label.free()
	_expect(LauncherLogic.markdown_to_bbcode("").is_empty(), "md: empty")


## UI spec §12: the release body's own "What's new" H1/H2 is dropped (the launcher has a header).
func _test_strip_leading_heading() -> void:
	_expect(
		LauncherLogic.strip_leading_heading("# What's new in v0.4.0\n\n- Item") == "- Item",
		"strip heading: H1 What's new removed",
	)
	_expect(
		LauncherLogic.strip_leading_heading("\n## WHAT’S NEW\n- Item") == "- Item",
		"strip heading: H2, curly apostrophe, case-insensitive, leading blank line",
	)
	_expect(
		LauncherLogic.strip_leading_heading("- Item\n# What's new") == "- Item\n# What's new",
		"strip heading: no leading heading, text unchanged",
	)
	_expect(
		LauncherLogic.strip_leading_heading("# Fixed\n- Item") == "# Fixed\n- Item",
		"strip heading: a different heading is kept",
	)
	_expect(
		LauncherLogic.strip_leading_heading("### What's new\n- Item") == "### What's new\n- Item",
		"strip heading: H3 is not treated as the release title",
	)
	var bb: String = LauncherLogic.markdown_to_bbcode("# What's new in v0.4.0\n- **A**")
	_expect(
		bb == "[ul bullet=•][b]A[/b][/ul]",
		"strip heading: applied before BBCode conversion (%s)" % bb,
	)


## UI spec §0.8: scenario -> footer hierarchy for every applicable row (critical deferred to 0.5).
func _test_scenario_matrix() -> void:
	var stable: ReleaseInfo = ReleaseInfo.new()
	stable.tag = "v0.4.0"
	var dev: ReleaseInfo = ReleaseInfo.new()
	dev.tag = "v0.5.0-dev.1"
	dev.prerelease = true
	var act: Dictionary[String, LauncherLogic.InstallAction] = {
		"update": LauncherLogic.InstallAction.UPDATE,
		"install": LauncherLogic.InstallAction.INSTALL,
		"same": LauncherLogic.InstallAction.REINSTALL,
		"newer": LauncherLogic.InstallAction.NEWER_INSTALLED,
		"none": LauncherLogic.InstallAction.NONE,
	}
	var no_fail: LauncherLogic.CheckFailure = LauncherLogic.CheckFailure.NONE
	var pck: String = LauncherConfig.KIND_PCK
	var full: String = LauncherConfig.KIND_FULL
	var scenarios: Dictionary[String, LauncherLogic.Scenario] = {
		"quick": LauncherLogic.launcher_scenario(act["update"], stable, pck, false, no_fail),
		"quick, kind unknown": LauncherLogic.launcher_scenario(
			act["update"],
			stable,
			"",
			false,
			no_fail,
		),
		"full": LauncherLogic.launcher_scenario(act["update"], stable, full, false, no_fail),
		"dev": LauncherLogic.launcher_scenario(act["update"], dev, pck, false, no_fail),
		"first install": LauncherLogic.launcher_scenario(
			act["install"],
			stable,
			pck,
			false,
			no_fail,
		),
		"up to date": LauncherLogic.launcher_scenario(act["same"], stable, pck, false, no_fail),
		"newer installed": LauncherLogic.launcher_scenario(act["newer"], stable, "", false, no_fail),
		"downloading": LauncherLogic.launcher_scenario(act["update"], stable, pck, true, no_fail),
		"network error": LauncherLogic.launcher_scenario(
			act["none"],
			null,
			"",
			false,
			LauncherLogic.CheckFailure.NETWORK,
		),
		"offline": LauncherLogic.launcher_scenario(
			act["none"],
			null,
			"",
			false,
			LauncherLogic.CheckFailure.OFFLINE,
		),
		"idle": LauncherLogic.launcher_scenario(act["none"], null, "", false, no_fail),
	}
	var expected: Dictionary[String, LauncherLogic.Scenario] = {
		"quick": LauncherLogic.Scenario.QUICK_UPDATE,
		"quick, kind unknown": LauncherLogic.Scenario.QUICK_UPDATE,
		"full": LauncherLogic.Scenario.FULL_UPDATE,
		"dev": LauncherLogic.Scenario.FULL_UPDATE,
		"first install": LauncherLogic.Scenario.FIRST_INSTALL,
		"up to date": LauncherLogic.Scenario.UP_TO_DATE,
		"newer installed": LauncherLogic.Scenario.UP_TO_DATE,
		"downloading": LauncherLogic.Scenario.DOWNLOADING,
		"network error": LauncherLogic.Scenario.NETWORK_ERROR,
		"offline": LauncherLogic.Scenario.OFFLINE,
		"idle": LauncherLogic.Scenario.IDLE,
	}
	for key: String in expected:
		_expect(
			scenarios[key] == expected[key],
			"scenario: %s -> %d (got %d)" % [key, expected[key], scenarios[key]],
		)
	_expect(
		LauncherLogic.check_failure_kind(LauncherLogic.OFFLINE_MESSAGE)
		== LauncherLogic.CheckFailure.OFFLINE,
		"scenario: offline message classified as offline",
	)
	_expect(
		LauncherLogic.check_failure_kind("GitHub is temporarily unavailable (HTTP 503).")
		== LauncherLogic.CheckFailure.NETWORK,
		"scenario: other check errors classified as network errors",
	)
	_expect(
		LauncherLogic.check_failure_kind("") == LauncherLogic.CheckFailure.NONE,
		"scenario: no message, no failure",
	)

	var a: Dictionary[String, LauncherFooterPlan.Action] = {
		"none": LauncherFooterPlan.Action.NONE,
		"launch": LauncherFooterPlan.Action.LAUNCH,
		"install": LauncherFooterPlan.Action.INSTALL,
		"cancel": LauncherFooterPlan.Action.CANCEL,
		"retry": LauncherFooterPlan.Action.RETRY,
		"rollback": LauncherFooterPlan.Action.ROLLBACK,
	}
	var sec: LauncherFooterPlan.Style = LauncherFooterPlan.Style.SECONDARY
	var ghost: LauncherFooterPlan.Style = LauncherFooterPlan.Style.GHOST
	# [scenario, primary, secondary, secondary style, focus]
	var rows: Array[Array] = [
		[LauncherLogic.Scenario.QUICK_UPDATE, a["install"], a["launch"], sec, a["install"]],
		[LauncherLogic.Scenario.FULL_UPDATE, a["launch"], a["install"], sec, a["launch"]],
		[LauncherLogic.Scenario.FIRST_INSTALL, a["install"], a["launch"], sec, a["install"]],
		[LauncherLogic.Scenario.DOWNLOADING, a["launch"], a["cancel"], sec, a["cancel"]],
		[LauncherLogic.Scenario.NETWORK_ERROR, a["launch"], a["retry"], sec, a["launch"]],
		[LauncherLogic.Scenario.OFFLINE, a["launch"], a["retry"], ghost, a["launch"]],
		[LauncherLogic.Scenario.UP_TO_DATE, a["launch"], a["rollback"], ghost, a["launch"]],
		[LauncherLogic.Scenario.IDLE, a["launch"], a["none"], sec, a["launch"]],
	]
	for row: Array in rows:
		var row_scenario: LauncherLogic.Scenario = row[0]
		var plan: LauncherFooterPlan = LauncherLogic.footer_plan(row_scenario)
		var p_primary: LauncherFooterPlan.Action = row[1]
		var p_secondary: LauncherFooterPlan.Action = row[2]
		var p_style: LauncherFooterPlan.Style = row[3]
		var p_focus: LauncherFooterPlan.Action = row[4]
		_expect(
			plan.primary == p_primary and plan.secondary == p_secondary
			and plan.secondary_style == p_style and plan.focus == p_focus,
			"footer plan: scenario %d -> primary %d, second %d (style %d), focus %d"
			% [row_scenario, p_primary, p_secondary, p_style, p_focus],
		)
		_expect(
			plan.style_of(plan.primary) == LauncherFooterPlan.Style.PRIMARY
			and plan.primary != plan.secondary,
			"footer plan: scenario %d has exactly one Primary" % row_scenario,
		)
	_expect(
		LauncherLogic.install_label(
			LauncherLogic.Scenario.FULL_UPDATE,
			LauncherLogic.InstallAction.UPDATE,
			"v0.5.0-dev.1",
		)
		== "Download v0.5.0-dev.1",
		"footer plan: full/dev build is offered as a download",
	)
	_expect(
		LauncherLogic.install_label(
			LauncherLogic.Scenario.QUICK_UPDATE,
			LauncherLogic.InstallAction.UPDATE,
			"v0.4.0",
		)
		== "Update to v0.4.0",
		"footer plan: quick update label unchanged",
	)
	var launch_state: LauncherState = LauncherState.new()
	_expect(
		LauncherLogic.launch_button_text(launch_state) == "Launch",
		"launch label: nothing installed",
	)
	var _r: PackedStringArray = launch_state.record_install(_entry("v0.3.1"))
	_expect(
		LauncherLogic.launch_button_text(launch_state) == "Launch v0.3.1",
		"launch label: names the installed version",
	)


## [M-13] A stalled download is aborted by the watchdog without freezing the main loop.
func _test_stall_watchdog() -> void:
	var server: TCPServer = TCPServer.new()
	_expect(server.listen(0, "127.0.0.1") == OK, "stall: server listening")
	var http: LauncherHttp = LauncherHttp.new()
	http.stall_timeout_msec = 1500
	root.add_child(http)
	await process_frame
	_stall_peers.clear()
	_stall_pump_running = true
	_stall_max_gap_usec = 0
	_pump_stalled_server(server)
	var started: int = Time.get_ticks_msec()
	var url: String = "http://127.0.0.1:%d/eva-creator.pck" % server.get_local_port()
	var response: HttpResponse = await http.get_url(
		url,
		LauncherConfig.ACCEPT_BINARY,
		_tmp.path_join("stalled.pck"),
	)
	var elapsed: int = Time.get_ticks_msec() - started
	await process_frame
	await process_frame
	_stall_pump_running = false
	_expect(
		response.result == HTTPRequest.RESULT_TIMEOUT,
		"stall: aborted with timeout (result %d)" % response.result,
	)
	_expect(
		elapsed >= 1500 and elapsed < 6000,
		"stall: aborted after the watchdog (%d ms)" % elapsed,
	)
	_expect(
		_stall_max_gap_usec < 250000,
		"stall: frames kept coming, max gap %d ms" % (_stall_max_gap_usec / 1000),
	)
	_expect(
		not LauncherLogic.describe_http_error(response, 0.0).is_empty(),
		"stall: user-facing message",
	)
	server.stop()
	http.queue_free()


func _pump_stalled_server(server: TCPServer) -> void:
	var last: int = Time.get_ticks_usec()
	while _stall_pump_running:
		await process_frame
		var now: int = Time.get_ticks_usec()
		_stall_max_gap_usec = maxi(_stall_max_gap_usec, now - last)
		last = now
		if server.is_connection_available():
			var peer: StreamPeerTCP = server.take_connection()
			var head: String = "HTTP/1.1 200 OK\r\nContent-Length: 10000000\r\nContent-Type: application/octet-stream\r\n\r\n"
			var _sent: Error = peer.put_data(head.to_utf8_buffer())
			var body: PackedByteArray = PackedByteArray()
			var _sized: int = body.resize(200000)
			var _sent_body: Error = peer.put_data(body)
			_stall_peers.append(peer)
		for peer: StreamPeerTCP in _stall_peers:
			var _polled: Error = peer.poll()


func _response(result: int, code: int, headers: PackedStringArray) -> HttpResponse:
	var response: HttpResponse = HttpResponse.make(result, code, PackedByteArray())
	response.headers = headers
	return response


func _test_http_errors() -> void:
	var none: PackedStringArray = PackedStringArray()
	var ok: HttpResponse = _response(HTTPRequest.RESULT_SUCCESS, 200, none)
	_expect(LauncherLogic.describe_http_error(ok, 0.0).is_empty(), "http: 200 ok")
	for result: int in [
		HTTPRequest.RESULT_CANT_RESOLVE,
		HTTPRequest.RESULT_CANT_CONNECT,
		HTTPRequest.RESULT_NO_RESPONSE,
	]:
		_expect(
			LauncherLogic.describe_http_error(_response(result, 0, none), 0.0)
			== LauncherLogic.OFFLINE_MESSAGE,
			"http: offline result %d" % result,
		)
	var limited: HttpResponse = _response(
		HTTPRequest.RESULT_SUCCESS,
		403,
		PackedStringArray(["X-RateLimit-Remaining: 0", "X-RateLimit-Reset: 1600"]),
	)
	var limit_msg: String = LauncherLogic.describe_http_error(limited, 1000.0)
	_expect(
		limit_msg.contains("rate-limiting") and limit_msg.contains("10 min"),
		"http: rate limit with reset (%s)" % limit_msg,
	)
	var forbidden: String = LauncherLogic.describe_http_error(
		_response(HTTPRequest.RESULT_SUCCESS, 403, none),
		0.0,
	)
	_expect(
		forbidden.contains("403") and not forbidden.contains("rate-limiting"),
		"http: plain 403",
	)
	_expect(
		LauncherLogic.describe_http_error(_response(HTTPRequest.RESULT_SUCCESS, 429, none), 0.0).contains(
			"rate-limiting"
		),
		"http: 429",
	)
	_expect(LauncherLogic.describe_http_error(_response(HTTPRequest.RESULT_SUCCESS, 404, none), 0.0).contains(
			"404"
		), "http: 404")
	_expect(LauncherLogic.describe_http_error(_response(HTTPRequest.RESULT_SUCCESS, 503, none), 0.0).contains(
			"503"
		), "http: 503")
	_expect(not LauncherLogic.describe_http_error(_response(HTTPRequest.RESULT_TIMEOUT, 0, none), 0.0).is_empty(), "http: timeout")
	_expect(not LauncherLogic.describe_http_error(_response(
			HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR,
			0,
			none,
		), 0.0).is_empty(), "http: tls")
	var offline_list: ReleaseList = LauncherLogic.releases_from_response(
		_response(HTTPRequest.RESULT_CANT_CONNECT, 0, none),
		0.0,
	)
	_expect(
		offline_list.error == LauncherLogic.OFFLINE_MESSAGE and offline_list.releases.is_empty(),
		"http: offline list",
	)


func _test_launch_command() -> void:
	_expect(
		LauncherLogic.runner_binary_name("/opt/l/eva-creator-launcher.x86_64")
		== "eva-creator.x86_64",
		"runner: linux",
	)
	_expect(
		LauncherLogic.runner_binary_name("C:/l/eva-creator-launcher.exe") == "eva-creator.exe",
		"runner: windows",
	)
	_expect(
		LauncherLogic.runner_binary_name("/usr/bin/godot") == "eva-creator",
		"runner: no extension",
	)
	_expect(
		LauncherLogic.runner_pck_path("/v/eva-creator.x86_64") == "/v/eva-creator.pck",
		"runner: pck next to binary",
	)
	_expect(
		LauncherLogic.runner_pck_path("/v/eva-creator") == "/v/eva-creator.pck",
		"runner: pck without extension",
	)

	var dir: String = ProjectSettings.globalize_path(_tmp.path_join("versions/v0.2.0"))
	var pck: InstalledVersion = InstalledVersion.create(
		"v0.2.0",
		"0.2.0",
		LauncherConfig.KIND_PCK,
		"eva-creator.x86_64",
		"4.7.2",
	)
	_expect(
		not LauncherLogic.build_launch_command(null, dir).error.is_empty(),
		"launch: none installed",
	)
	_expect(
		not LauncherLogic.build_launch_command(pck, dir).error.is_empty(),
		"launch: missing runner reported",
	)
	_expect(
		LauncherFs.write_bytes(dir.path_join("eva-creator.x86_64"), PackedByteArray([1])),
		"launch: runner file",
	)
	_expect(
		not LauncherLogic.build_launch_command(pck, dir).error.is_empty(),
		"launch: missing pck reported",
	)
	_expect(
		LauncherFs.write_bytes(dir.path_join("eva-creator.pck"), PackedByteArray([1])),
		"launch: pck file",
	)
	var command: LaunchCommand = LauncherLogic.build_launch_command(pck, dir)
	_expect(command.error.is_empty(), "launch: pck ok (%s)" % command.error)
	_expect(
		command.path == dir.path_join("eva-creator.x86_64") and command.args.is_empty(),
		"launch: runs runner binary",
	)

	var full: InstalledVersion = InstalledVersion.create(
		"v0.2.0",
		"0.2.0",
		LauncherConfig.KIND_FULL,
		"bin/eva-creator.x86_64",
		"4.8.0",
	)
	_expect(
		not LauncherLogic.build_launch_command(full, dir).error.is_empty(),
		"launch: missing binary reported",
	)
	_expect(
		LauncherFs.write_bytes(dir.path_join("bin/eva-creator.x86_64"), PackedByteArray([1])),
		"launch: bin file",
	)
	var full_cmd: LaunchCommand = LauncherLogic.build_launch_command(full, dir)
	_expect(
		full_cmd.error.is_empty() and full_cmd.path == dir.path_join("bin/eva-creator.x86_64"),
		"launch: full binary",
	)
	_expect(full_cmd.args.is_empty(), "launch: full binary without args")
	var weird: InstalledVersion = InstalledVersion.create(
		"v0.2.0",
		"0.2.0",
		"zip",
		"bin/eva-creator.x86_64",
		"4.8.0",
	)
	_expect(
		not LauncherLogic.build_launch_command(weird, dir).error.is_empty(),
		"launch: unknown kind",
	)


func _test_safe_paths() -> void:
	_expect(LauncherLogic.is_safe_relative_path("a/b.pck"), "path: nested ok")
	_expect(LauncherLogic.is_safe_relative_path("v0.2.0-dev.1"), "path: tag ok")
	for bad: String in ["", "/etc/passwd", "../x", "a/../../b", "C:/x", "a\\b"]:
		_expect(not LauncherLogic.is_safe_relative_path(bad), "path: rejects '%s'" % bad)


func _write_zip(path: String, files: Dictionary[String, String]) -> bool:
	var packer: ZIPPacker = ZIPPacker.new()
	if packer.open(path) != OK:
		return false
	for entry: String in files:
		if packer.start_file(entry) != OK:
			return false
		if packer.write_file(files[entry].to_utf8_buffer()) != OK:
			return false
		if packer.close_file() != OK:
			return false
	return packer.close() == OK


func _test_zip_extraction() -> void:
	var archive: String = _tmp.path_join("full.zip")
	var root: String = "eva-creator-v9.0.0-windows-x86_64"
	var files: Dictionary[String, String] = {
		root + "/eva-creator.exe": "exe",
		root + "/eva-creator.pck": "pck",
		root + "/README.md": "readme",
	}
	_expect(_write_zip(archive, files), "zip: fixture archive written")
	var dest: String = _tmp.path_join("zip_out")
	_expect(LauncherFs.extract_archive(archive, dest).is_empty(), "zip: extracted")
	_expect(
		FileAccess.get_file_as_string(dest.path_join(root + "/README.md")) == "readme",
		"zip: content",
	)
	_expect(
		LauncherFs.find_binary(dest, "windows") == root + "/eva-creator.exe",
		"zip: binary found",
	)
	_expect(LauncherFs.find_binary(dest, "linux").is_empty(), "zip: no linux binary")
	var evil: String = _tmp.path_join("evil.zip")
	var evil_files: Dictionary[String, String] = { "../escaped.txt": "x" }
	_expect(_write_zip(evil, evil_files), "zip: evil archive written")
	_expect(
		not LauncherFs.extract_archive(evil, _tmp.path_join("evil_out")).is_empty(),
		"zip: traversal rejected",
	)
	_expect(not FileAccess.file_exists(_tmp.path_join("escaped.txt")), "zip: nothing escaped")
	_expect(not LauncherFs.extract_archive(_tmp.path_join("x.rar"), dest).is_empty(), "zip: unknown format")


func _test_tar_extraction() -> void:
	if OS.get_name() != "Linux":
		return
	var src: String = ProjectSettings.globalize_path(_tmp.path_join("tar_src"))
	var root: String = "eva-creator-v9.0.0-linux-x86_64"
	_expect(
		LauncherFs.write_bytes(src.path_join(root + "/eva-creator.x86_64"), "bin".to_utf8_buffer()),
		"tar: src",
	)
	_expect(
		FileAccess.set_unix_permissions(src.path_join(root + "/eva-creator.x86_64"), 493) == OK,
		"tar: src exec bit",
	)
	var archive: String = ProjectSettings.globalize_path(_tmp.path_join("full.tar.gz"))
	var output: Array = []
	var code: int = OS.execute(
		"tar",
		PackedStringArray(["-czf", archive, "-C", src, root]),
		output,
		true,
	)
	_expect(code == 0, "tar: fixture archive created")
	var dest: String = _tmp.path_join("tar_out")
	_expect(LauncherFs.extract_archive(archive, dest).is_empty(), "tar: extracted")
	var binary: String = LauncherFs.find_binary(dest, "linux")
	_expect(binary == root + "/eva-creator.x86_64", "tar: binary found (%s)" % binary)
	var perms: int = FileAccess.get_unix_permissions(
		ProjectSettings.globalize_path(dest.path_join(binary))
	)
	_expect((perms & FileAccess.UNIX_EXECUTE_OWNER) != 0, "tar: exec bit preserved")
	_expect(
		not LauncherFs.extract_archive(_tmp.path_join("missing.tar.gz"), dest).is_empty(),
		"tar: missing archive",
	)


func _test_installer_offline() -> void:
	var installer: LauncherInstaller = LauncherInstaller.new()
	installer.base_dir = _tmp.path_join("installer")
	root.add_child(installer)
	await process_frame
	var release: ReleaseInfo = ReleaseInfo.new()
	release.tag = "v0.2.0"
	release.assets = {
		LauncherConfig.META_ASSET: UNREACHABLE_URL,
		LauncherConfig.SUMS_ASSET: UNREACHABLE_URL,
	}
	var state: LauncherState = LauncherState.new()
	var outcome: InstallOutcome = await installer.install(release, state)
	_expect(
		not outcome.ok and outcome.error == LauncherLogic.OFFLINE_MESSAGE,
		"installer: offline (%s)" % outcome.error,
	)
	_expect(state.current == null, "installer: state untouched")
	_expect(
		not DirAccess.dir_exists_absolute(installer.version_dir("v0.2.0")),
		"installer: no version dir",
	)
	var no_assets: ReleaseInfo = ReleaseInfo.new()
	no_assets.tag = "v0.2.0"
	var missing: InstallOutcome = await installer.install(no_assets, state)
	_expect(not missing.ok and not missing.error.is_empty(), "installer: release without meta")
	var unsafe: ReleaseInfo = ReleaseInfo.new()
	unsafe.tag = "../escape"
	var unsafe_outcome: InstallOutcome = await installer.install(unsafe, state)
	_expect(not unsafe_outcome.ok, "installer: unsafe tag rejected")
	installer.queue_free()
	_installer_suite_finished = true


func _test_v120_english_only() -> void:
	_expect(
		LauncherConfig.LAUNCHER_VERSION == "1.2.0",
		"v1.2.0: LauncherConfig.LAUNCHER_VERSION == 1.2.0 (got %s)"
		% LauncherConfig.LAUNCHER_VERSION,
	)
	var scripts_dir: String = "res://scripts"
	var offenders: Array[String] = []
	var dir: DirAccess = DirAccess.open(scripts_dir)
	if dir != null:
		for file_name: String in dir.get_files():
			if not file_name.ends_with(".gd"):
				continue
			var src: String = FileAccess.get_file_as_string(scripts_dir.path_join(file_name))
			for i: int in range(src.length()):
				var code: int = src.unicode_at(i)
				if (code >= 0x0400 and code <= 0x04FF) or (code >= 0x0500 and code <= 0x052F):
					offenders.append("%s(U+%04X)" % [file_name, code])
					break
	_expect(
		offenders.is_empty(),
		"v1.2.0: no Cyrillic in launcher/scripts/ (offenders: %s)" % ", ".join(offenders),
	)
