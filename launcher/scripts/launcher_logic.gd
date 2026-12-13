class_name LauncherLogic
extends RefCounted
## Pure, network-free launcher decisions. Covered by tests/test_launcher_logic.gd.

enum InstallAction {
	NONE,
	INSTALL,
	UPDATE,
	REINSTALL,
	NEWER_INSTALLED,
}

## Launcher screen scenario (UI spec §0.8). The `critical` update tier is deferred to 0.5: it needs
## a release-metadata flag that does not exist yet.
enum Scenario {
	IDLE,
	FIRST_INSTALL,
	QUICK_UPDATE,
	FULL_UPDATE,
	DOWNLOADING,
	NETWORK_ERROR,
	OFFLINE,
	UP_TO_DATE,
}

## Why the last update check failed.
enum CheckFailure {
	NONE,
	NETWORK,
	OFFLINE,
}

const BOM_CODE: int = 0xFEFF
const SHA256_HEX_LENGTH: int = 64
const RUNNER_BASENAME: String = "eva-creator"
const OFFLINE_MESSAGE: String = "No internet connection or GitHub is unreachable. You can still launch the installed version."
## Release-notes bullet per list level (top level, nested).
const LIST_BULLETS: Array[String] = ["•", "–"]
const WHATS_NEW_HEADING_PREFIXES: PackedStringArray = ["what's new", "what’s new"]

# --- Releases -------------------------------------------------------------------------------


static func parse_releases(text: String) -> ReleaseList:
	var list: ReleaseList = ReleaseList.new()
	var data: Variant = LauncherJson.parse(text)
	if typeof(data) != TYPE_ARRAY:
		list.error = "GitHub returned an unexpected response. Try again later."
		return list
	var items: Array = data
	for item: Variant in items:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var dict: Dictionary = item
		var info: ReleaseInfo = ReleaseInfo.from_api_dict(dict)
		if not info.tag.is_empty():
			list.releases.append(info)
	return list


static func releases_from_response(response: HttpResponse, now_unix: float) -> ReleaseList:
	var http_error: String = describe_http_error(response, now_unix)
	if not http_error.is_empty():
		var failed: ReleaseList = ReleaseList.new()
		failed.error = http_error
		return failed
	return parse_releases(strip_bom(response.body.get_string_from_utf8()))


## Latest installable release for the channel: stable skips prereleases, dev includes them.
static func select_latest(releases: Array[ReleaseInfo], channel: String) -> ReleaseInfo:
	var best: ReleaseInfo = null
	for info: ReleaseInfo in releases:
		if info.draft:
			continue
		if info.prerelease and channel != LauncherConfig.CHANNEL_DEV:
			continue
		if (
			not info.has_asset(LauncherConfig.META_ASSET)
			or not info.has_asset(LauncherConfig.SUMS_ASSET)
		):
			continue
		if best == null:
			best = info
			continue
		var cmp: int = compare_versions(info.tag, best.tag)
		if cmp > 0 or (cmp == 0 and info.published_at > best.published_at):
			best = info
	return best

# --- Versions -------------------------------------------------------------------------------


## Semantic version comparison ("v0.2.0" > "0.2.0-dev.3" > "0.1.10" > "0.1.9"). Returns -1, 0, 1.
static func compare_versions(a: String, b: String) -> int:
	var core_a: PackedInt64Array = _version_core(a)
	var core_b: PackedInt64Array = _version_core(b)
	for i: int in range(3):
		if core_a[i] != core_b[i]:
			return 1 if core_a[i] > core_b[i] else -1
	var suffix_a: String = _version_suffix(a)
	var suffix_b: String = _version_suffix(b)
	if suffix_a == suffix_b:
		return 0
	if suffix_a.is_empty():
		return 1
	if suffix_b.is_empty():
		return -1
	return clampi(suffix_a.naturalnocasecmp_to(suffix_b), -1, 1)


static func _version_body(version: String) -> String:
	var body: String = version.strip_edges()
	if body.begins_with("v") or body.begins_with("V"):
		body = body.substr(1)
	var plus: int = body.find("+")
	if plus >= 0:
		body = body.substr(0, plus)
	return body


static func _version_core(version: String) -> PackedInt64Array:
	var body: String = _version_body(version)
	var dash: int = body.find("-")
	if dash >= 0:
		body = body.substr(0, dash)
	var parts: PackedStringArray = body.split(".")
	var core: PackedInt64Array = PackedInt64Array([0, 0, 0])
	for i: int in range(mini(parts.size(), 3)):
		if parts[i].is_valid_int():
			core[i] = parts[i].to_int()
	return core


static func _version_suffix(version: String) -> String:
	var body: String = _version_body(version)
	var dash: int = body.find("-")
	return body.substr(dash + 1) if dash >= 0 else ""


## "4.7.2.stable.official" -> "4.7.2", "4.7" -> "4.7.0".
static func normalize_godot_version(version: String) -> String:
	var core: PackedInt64Array = _version_core(version)
	return "%d.%d.%d" % [core[0], core[1], core[2]]


static func engine_version() -> String:
	var info: Dictionary = Engine.get_version_info()
	var major: int = LauncherJson.get_int(info, "major")
	var minor: int = LauncherJson.get_int(info, "minor")
	var patch: int = LauncherJson.get_int(info, "patch")
	return "%d.%d.%d" % [major, minor, patch]


static func current_platform() -> String:
	match OS.get_name():
		"Linux":
			return LauncherConfig.PLATFORM_LINUX
		"Windows":
			return LauncherConfig.PLATFORM_WINDOWS
		_:
			return ""


static func is_launcher_update_available(meta: ReleaseMeta) -> bool:
	if meta == null or meta.launcher_version.is_empty():
		return false
	return compare_versions(meta.launcher_version, LauncherConfig.LAUNCHER_VERSION) > 0

# --- Labels ---------------------------------------------------------------------------------


## What the install button offers. A downgrade is never presented as an update.
static func install_action(current: InstalledVersion, latest: ReleaseInfo) -> InstallAction:
	if latest == null:
		return InstallAction.NONE
	if current == null:
		return InstallAction.INSTALL
	var cmp: int = compare_versions(current.tag, latest.tag)
	if current.tag == latest.tag or cmp == 0:
		return InstallAction.REINSTALL
	return InstallAction.NEWER_INSTALLED if cmp > 0 else InstallAction.UPDATE


static func install_button_text(action: InstallAction, latest_tag: String) -> String:
	match action:
		InstallAction.INSTALL:
			return "Install %s" % latest_tag
		InstallAction.UPDATE:
			return "Update to %s" % latest_tag
		InstallAction.REINSTALL:
			return "Reinstall"
		InstallAction.NEWER_INSTALLED:
			return "Latest version installed"
		_:
			return "Install"


## "Return to" when the other kept version is newer, "Roll back to" when it is older.
static func rollback_button_text(state: LauncherState) -> String:
	if not state.can_rollback():
		return ""
	var verb: String = "Roll back to"
	if compare_versions(state.previous.tag, state.current.tag) > 0:
		verb = "Return to"
	return "%s %s" % [verb, state.previous.display_name()]

# --- Scenarios (UI spec §0.8) ----------------------------------------------------------------


static func check_failure_kind(message: String) -> CheckFailure:
	if message.is_empty():
		return CheckFailure.NONE
	return CheckFailure.OFFLINE if message == OFFLINE_MESSAGE else CheckFailure.NETWORK


## `install_kind` is LauncherConfig.KIND_PCK / KIND_FULL from the latest release metadata, or ""
## while it is unknown. A dev build or a full build is never pushed as the Primary action.
static func launcher_scenario(
	action: InstallAction,
	latest: ReleaseInfo,
	install_kind: String,
	downloading: bool,
	failure: CheckFailure,
) -> Scenario:
	if downloading:
		return Scenario.DOWNLOADING
	if latest == null:
		match failure:
			CheckFailure.OFFLINE:
				return Scenario.OFFLINE
			CheckFailure.NETWORK:
				return Scenario.NETWORK_ERROR
			_:
				return Scenario.IDLE
	match action:
		InstallAction.INSTALL:
			return Scenario.FIRST_INSTALL
		InstallAction.UPDATE:
			if latest.prerelease or install_kind == LauncherConfig.KIND_FULL:
				return Scenario.FULL_UPDATE
			return Scenario.QUICK_UPDATE
		InstallAction.REINSTALL, InstallAction.NEWER_INSTALLED:
			return Scenario.UP_TO_DATE
		_:
			return Scenario.IDLE


## Footer hierarchy for a scenario (UI spec §0.8 matrix, without the deferred critical row).
static func footer_plan(scenario: Scenario) -> LauncherFooterPlan:
	var a_launch: LauncherFooterPlan.Action = LauncherFooterPlan.Action.LAUNCH
	var a_install: LauncherFooterPlan.Action = LauncherFooterPlan.Action.INSTALL
	var secondary: LauncherFooterPlan.Style = LauncherFooterPlan.Style.SECONDARY
	var ghost: LauncherFooterPlan.Style = LauncherFooterPlan.Style.GHOST
	match scenario:
		Scenario.FIRST_INSTALL:
			return LauncherFooterPlan.make(a_install, a_launch, secondary, a_install)
		Scenario.QUICK_UPDATE:
			return LauncherFooterPlan.make(a_install, a_launch, secondary, a_install)
		Scenario.FULL_UPDATE:
			return LauncherFooterPlan.make(a_launch, a_install, secondary, a_launch)
		Scenario.DOWNLOADING:
			return LauncherFooterPlan.make(
				a_launch,
				LauncherFooterPlan.Action.CANCEL,
				secondary,
				LauncherFooterPlan.Action.CANCEL,
			)
		Scenario.NETWORK_ERROR:
			return LauncherFooterPlan.make(
				a_launch,
				LauncherFooterPlan.Action.RETRY,
				secondary,
				a_launch,
			)
		Scenario.OFFLINE:
			return LauncherFooterPlan.make(
				a_launch,
				LauncherFooterPlan.Action.RETRY,
				ghost,
				a_launch,
			)
		Scenario.UP_TO_DATE:
			return LauncherFooterPlan.make(
				a_launch,
				LauncherFooterPlan.Action.ROLLBACK,
				ghost,
				a_launch,
			)
		_:
			return LauncherFooterPlan.make(
				a_launch,
				LauncherFooterPlan.Action.NONE,
				secondary,
				a_launch,
			)


## Install button label for the scenario: a full or dev build is offered as a download.
static func install_label(scenario: Scenario, action: InstallAction, latest_tag: String) -> String:
	if scenario == Scenario.FULL_UPDATE:
		return "Download %s" % latest_tag
	return install_button_text(action, latest_tag)


## "Launch v0.3.1", or "Launch" when nothing is installed.
static func launch_button_text(state: LauncherState) -> String:
	if state == null or state.current == null:
		return "Launch"
	return "Launch %s" % state.current.display_name()


## Drops a leading "# What's new…" / "## What's new…" line: the launcher already shows its own
## WHAT'S NEW header, so the release body must not repeat it. Other headings are kept.
static func strip_leading_heading(markdown: String) -> String:
	var lines: PackedStringArray = strip_bom(markdown).replace("\r", "").split("\n")
	var first: int = 0
	while first < lines.size() and lines[first].strip_edges().is_empty():
		first += 1
	if first >= lines.size():
		return markdown
	var heading: RegEx = RegEx.create_from_string("^#{1,2}\\s+(.*)$")
	var found: RegExMatch = heading.search(lines[first].strip_edges())
	if found == null:
		return markdown
	var title: String = found.get_string(1).strip_edges().to_lower()
	var is_whats_new: bool = false
	for prefix: String in WHATS_NEW_HEADING_PREFIXES:
		is_whats_new = is_whats_new or title.begins_with(prefix)
	if not is_whats_new:
		return markdown
	var rest: PackedStringArray = lines.slice(first + 1)
	return "\n".join(rest).strip_edges()


const NOTES_H2_SIZE: int = 14
const NOTES_H3_SIZE: int = 13
## Matches LauncherTheme.TEXT_MUTED (#99978E) without coupling logic to theme resources.
const NOTES_H3_COLOR: String = "#99978e"


## Minimal Markdown -> BBCode for release notes: headings, bold, italics, inline code, lists,
## links (text kept). Any BBCode in the source is escaped first.
static func markdown_to_bbcode(markdown: String) -> String:
	var bold: RegEx = RegEx.create_from_string("\\*\\*(.+?)\\*\\*|__(.+?)__")
	var italic: RegEx = RegEx.create_from_string("(?<![\\w*])\\*(?!\\s)(.+?)(?<!\\s)\\*(?![\\w*])")
	var code: RegEx = RegEx.create_from_string("`([^`]+)`")
	var link: RegEx = RegEx.create_from_string("\\[lb\\](.+?)\\[rb\\]\\(([^)\\s]+)\\)")
	var heading: RegEx = RegEx.create_from_string("^(#{1,6})\\s+(.*)$")
	var bullet: RegEx = RegEx.create_from_string("^(\\s*)[-*+]\\s+(.*)$")
	var code_mark: String = String.chr(1)
	var open_mark: String = String.chr(2)
	var lines: PackedStringArray = PackedStringArray()
	var open_lists: int = 0
	var source: String = strip_leading_heading(strip_bom(markdown))
	for raw_line: String in source.replace("\r", "").split("\n"):
		var line: String = raw_line.replace("[", open_mark).replace("]", "[rb]").replace(
			open_mark,
			"[lb]",
		)
		line = link.sub(line, "$1", true)
		var codes: PackedStringArray = PackedStringArray()
		for found: RegExMatch in code.search_all(line):
			var _kept: bool = codes.append(found.get_string(1))
		line = code.sub(line, code_mark, true)
		line = bold.sub(line, "[b]$1$2[/b]", true)
		line = italic.sub(line, "[i]$1[/i]", true)
		for kept: String in codes:
			var at: int = line.find(code_mark)
			if at >= 0:
				line = line.substr(0, at) + "[code]%s[/code]" % kept + line.substr(at + 1)
		var heading_match: RegExMatch = heading.search(line)
		var bullet_match: RegExMatch = bullet.search(line)
		if bullet_match != null:
			# §15.14 #6: consecutive items form one [ul] per level, so the bullet hangs and
			# wrapped lines align to the text. A level deeper than the next one is clamped.
			var depth: int = mini(floori(bullet_match.get_string(1).length() / 2.0), open_lists)
			if depth + 1 < open_lists and not lines.is_empty():
				lines[lines.size() - 1] += "[/ul]".repeat(open_lists - depth - 1)
				open_lists = depth + 1
			var opener: String = ""
			if open_lists < depth + 1:
				opener = "[ul bullet=%s]" % (LIST_BULLETS[mini(depth, LIST_BULLETS.size() - 1)])
				open_lists = depth + 1
			line = opener + bullet_match.get_string(2)
		else:
			if open_lists > 0 and not lines.is_empty():
				lines[lines.size() - 1] += "[/ul]".repeat(open_lists)
			open_lists = 0
			if heading_match != null:
				# R-P1-05: H2 = 14 px SemiBold TEXT_PRIMARY (8 px above, 4 px below),
				# H3 = 13 px SemiBold TEXT_MUTED (6 px above, 2 px below).
				var level: int = heading_match.get_string(1).length()
				var text: String = heading_match.get_string(2)
				while not lines.is_empty() and lines[lines.size() - 1].strip_edges().is_empty():
					lines.remove_at(lines.size() - 1)
				if not lines.is_empty():
					var spacer_px: int = 4 if level <= 2 else 2
					var _sp: bool = lines.append("[font_size=%d] [/font_size]" % spacer_px)
				if level <= 2:
					line = "[font_size=%d][b]%s[/b][/font_size]" % [NOTES_H2_SIZE, text]
				else:
					line = (
						"[font_size=%d][color=%s][b]%s[/b][/color][/font_size]"
						% [NOTES_H3_SIZE, NOTES_H3_COLOR, text]
					)
		var _added: bool = lines.append(line)
	if open_lists > 0 and not lines.is_empty():
		lines[lines.size() - 1] += "[/ul]".repeat(open_lists)
	return "\n".join(lines).strip_edges()

# --- Install decisions ----------------------------------------------------------------------


## PCK-only update when the release was built with the launcher's own engine version.
static func choose_install_kind(meta: ReleaseMeta, p_engine_version: String) -> String:
	if meta.pck_asset.is_empty():
		return LauncherConfig.KIND_FULL
	if normalize_godot_version(meta.godot_version) == normalize_godot_version(p_engine_version):
		return LauncherConfig.KIND_PCK
	return LauncherConfig.KIND_FULL


static func install_asset_name(meta: ReleaseMeta, kind: String, platform: String) -> String:
	if kind == LauncherConfig.KIND_PCK:
		return meta.pck_asset
	return meta.platform_asset(platform)


## Rejects absolute paths, drive letters, backslashes and ".." components.
static func is_safe_relative_path(path: String) -> bool:
	if path.is_empty() or path.begins_with("/") or path.contains("\\") or path.contains(":"):
		return false
	for part: String in path.split("/"):
		if part == "..":
			return false
	return true

# --- Checksums ------------------------------------------------------------------------------


static func strip_bom(text: String) -> String:
	if not text.is_empty() and text.unicode_at(0) == BOM_CODE:
		return text.substr(1)
	return text


## Parses `sha256sum` output ("<hex>  <name>" or "<hex> *<name>"). Returns name -> lowercase hex.
static func parse_sha256sums(text: String) -> Dictionary[String, String]:
	var sums: Dictionary[String, String] = { }
	for raw_line: String in strip_bom(text).split("\n"):
		var line: String = raw_line.strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		var space: int = line.find(" ")
		if space != SHA256_HEX_LENGTH:
			continue
		var digest: String = line.substr(0, space).to_lower()
		if not digest.is_valid_hex_number(false):
			continue
		var file_name: String = line.substr(space).strip_edges()
		if file_name.begins_with("*"):
			file_name = file_name.substr(1)
		if not file_name.is_empty():
			sums[file_name] = digest
	return sums


static func sha256_bytes(data: PackedByteArray) -> String:
	var ctx: HashingContext = HashingContext.new()
	if ctx.start(HashingContext.HASH_SHA256) != OK:
		return ""
	if ctx.update(data) != OK:
		return ""
	return ctx.finish().hex_encode()


static func sha256_file(path: String) -> String:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	var ctx: HashingContext = HashingContext.new()
	if ctx.start(HashingContext.HASH_SHA256) != OK:
		return ""
	var length: int = file.get_length()
	while file.get_position() < length:
		if ctx.update(file.get_buffer(1 << 16)) != OK:
			return ""
	file.close()
	return ctx.finish().hex_encode()


static func verify_sha256(path: String, expected: String) -> bool:
	if expected.length() != SHA256_HEX_LENGTH:
		return false
	return sha256_file(path) == expected.to_lower()

# --- Errors ---------------------------------------------------------------------------------


static func is_offline_result(result: int) -> bool:
	return result in [
		HTTPRequest.RESULT_CANT_RESOLVE,
		HTTPRequest.RESULT_CANT_CONNECT,
		HTTPRequest.RESULT_CONNECTION_ERROR,
		HTTPRequest.RESULT_NO_RESPONSE,
	]


## Human-readable English description of a failed request, or "" on success (2xx).
static func describe_http_error(response: HttpResponse, now_unix: float) -> String:
	if is_offline_result(response.result):
		return OFFLINE_MESSAGE
	match response.result:
		HTTPRequest.RESULT_SUCCESS:
			pass
		HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR:
			return "Could not establish a secure connection to GitHub. Check the date and time on this computer."
		HTTPRequest.RESULT_TIMEOUT:
			return "The server is taking too long to respond. Check your connection and try again."
		HTTPRequest.RESULT_DOWNLOAD_FILE_CANT_OPEN, HTTPRequest.RESULT_DOWNLOAD_FILE_WRITE_ERROR:
			return "Could not write the file to disk. Check that there is free space."
		HTTPRequest.RESULT_REDIRECT_LIMIT_REACHED:
			return "GitHub redirected the request too many times. Try again later."
		_:
			return "The download was interrupted (network error %d). Try again." % response.result
	var code: int = response.code
	if code >= 200 and code < 300:
		return ""
	if code == 429 or (code == 403 and response.header_value("x-ratelimit-remaining") == "0"):
		var message: String = "GitHub is temporarily rate-limiting your address."
		var reset_raw: String = response.header_value("x-ratelimit-reset")
		if reset_raw.is_valid_int():
			var minutes: int = maxi(1, ceili((reset_raw.to_int() - now_unix) / 60.0))
			message += " Try again in about %d min." % minutes
		else:
			message += " Try again in an hour."
		return message + " You can still launch the installed version."
	if code == 403:
		return "GitHub denied access (HTTP 403). Try again later."
	if code == 404:
		return "Release file not found on GitHub (HTTP 404)."
	if code >= 500:
		return "GitHub is temporarily unavailable (HTTP %d). Try again later." % code
	return "Unexpected server response (HTTP %d)." % code

# --- Launch ---------------------------------------------------------------------------------


## Every installed version directory is self-contained: either a full archive or a copy of the
## launcher's own engine binary next to the downloaded .pck (official export templates since
## Godot 4.6 refuse `--main-pack`, so the pck is picked up as `<binary basename>.pck`).
static func build_launch_command(entry: InstalledVersion, version_dir: String) -> LaunchCommand:
	var command: LaunchCommand = LaunchCommand.new()
	if entry == null:
		command.error = "The editor is not installed yet. Click Install."
		return command
	var target: String = version_dir.path_join(entry.launch_file)
	if not FileAccess.file_exists(target):
		command.error = "Files for version %s are missing. Install it again." % entry.display_name()
		return command
	if entry.kind == LauncherConfig.KIND_PCK:
		var pck: String = runner_pck_path(target)
		if not FileAccess.file_exists(pck):
			command.error = "Files for version %s are missing. Install it again." % entry.display_name()
			return command
	elif entry.kind != LauncherConfig.KIND_FULL:
		command.error = "Unknown installation type \"%s\"." % entry.kind
		return command
	command.path = target
	return command


## Runner binary name for a pck-only install, keeping the launcher executable's extension.
static func runner_binary_name(executable_path: String) -> String:
	var extension: String = executable_path.get_file().get_extension()
	if extension.is_empty():
		return RUNNER_BASENAME
	return RUNNER_BASENAME + "." + extension


## The pck Godot loads automatically for a binary: same directory, same basename.
static func runner_pck_path(binary_path: String) -> String:
	var file_name: String = binary_path.get_file()
	var base: String = file_name.get_basename() if not file_name.get_extension().is_empty() else file_name
	return binary_path.get_base_dir().path_join(base + ".pck")
