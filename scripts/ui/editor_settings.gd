class_name EvaEditorSettings
extends RefCounted
## Editor preferences in `user://settings.cfg` (ConfigFile).
##
## Every setter saves at once (callers debounce splitter drags). A file that cannot be parsed is
## renamed to `settings.cfg.bad` and the editor starts from defaults. Unknown keys are kept.
## The scenario language is not stored here: it is per project (`StoryProject`).

const DEFAULT_PATH: String = "user://settings.cfg"
const SCHEMA: int = 1
const UI_LANGUAGES: Array[String] = ["en", "ru"]
const STARTUP_LAST: String = "last"
const STARTUP_DEMO: String = "demo"
const STARTUP_EMPTY: String = "empty"
const STARTUP_MODES: Array[String] = [STARTUP_LAST, STARTUP_DEMO, STARTUP_EMPTY]
const UI_SCALES: Array[float] = [0.0, 1.0, 1.25, 1.5, 1.75, 2.0]
const RECENT_MAX: int = 8
const DIR_OPEN: String = "dir_open"
const DIR_SAVE: String = "dir_save"
const DIR_CSV: String = "dir_csv"
const DIR_EXPORT: String = "dir_export"
const DIR_VOICE_JOB: String = "dir_voice_job"
const DIR_VOICE_PACK: String = "dir_voice_pack"
const DIR_KEYS: Array[String] = [
	DIR_OPEN,
	DIR_SAVE,
	DIR_CSV,
	DIR_EXPORT,
	DIR_VOICE_JOB,
	DIR_VOICE_PACK,
]
const LEFT_WIDTH_DEFAULT: int = 260
const LEFT_WIDTH_MIN: int = 220
const RIGHT_WIDTH_DEFAULT: int = 360
const RIGHT_WIDTH_MIN: int = 300
const SNAP_STEP_MIN: int = 5
const SNAP_STEP_MAX: int = 100
## Touchpad two-finger scroll multipliers; 0.0 means Auto.
const TOUCHPAD_SPEEDS: Array[float] = [0.0, 0.5, 0.75, 1.0, 1.5]
## Multiplier used for Auto until the platform default is measured on real hardware.
const TOUCHPAD_AUTO_SPEED: float = 1.0
const PORT_MIN: int = 1024
const PORT_MAX: int = 65535

var path: String = DEFAULT_PATH
## False for headless runs with the default path: tests never touch the real settings.
var write_enabled: bool = true
## True if the file existed but could not be parsed (it was renamed to `.bad`).
var recovered_from_bad_file: bool = false

var _cfg: ConfigFile = ConfigFile.new()


func _init(settings_path: String = DEFAULT_PATH, can_write: bool = true) -> void:
	path = settings_path
	write_enabled = can_write


## Loads the file; returns false when it was missing or had to be reset.
func load_file() -> bool:
	_cfg = ConfigFile.new()
	recovered_from_bad_file = false
	if not FileAccess.file_exists(path):
		return false
	var err: Error = _cfg.load(path)
	if err == OK:
		return true
	_cfg = ConfigFile.new()
	recovered_from_bad_file = true
	if write_enabled:
		var bad_path: String = path + ".bad"
		if FileAccess.file_exists(bad_path):
			var _rm: Error = DirAccess.remove_absolute(bad_path)
		var mv: Error = DirAccess.rename_absolute(path, bad_path)
		if mv != OK:
			push_warning("Could not rename the damaged settings file: %s (%d)" % [path, mv])
	return false


func save() -> Error:
	if not write_enabled:
		return OK
	_cfg.set_value("meta", "schema", SCHEMA)
	var dir: String = path.get_base_dir()
	if not dir.is_empty() and not DirAccess.dir_exists_absolute(dir):
		var _mk: Error = DirAccess.make_dir_recursive_absolute(dir)
	var err: Error = _cfg.save(path)
	if err != OK:
		push_warning("Could not save settings: %s (%d)" % [path, err])
	return err


func has_key(section: String, key: String) -> bool:
	return _cfg.has_section_key(section, key)

# --- general ---------------------------------------------------------------------------------


func get_ui_language() -> String:
	var raw: String = _get_str("general", "ui_language", "en")
	return raw if UI_LANGUAGES.has(raw) else "en"


func set_ui_language(code: String) -> void:
	_put("general", "ui_language", code if UI_LANGUAGES.has(code) else "en")


## 0.0 means "auto" (follow the display scale).
func get_ui_scale() -> float:
	var raw: float = _get_float("general", "ui_scale", 0.0)
	if raw <= 0.0:
		return 0.0
	return clampf(raw, 1.0, 2.0)


func set_ui_scale(value: float) -> void:
	_put("general", "ui_scale", 0.0 if value <= 0.0 else clampf(value, 1.0, 2.0))


func get_startup() -> String:
	var raw: String = _get_str("general", "startup", STARTUP_LAST)
	return raw if STARTUP_MODES.has(raw) else STARTUP_LAST


func set_startup(mode: String) -> void:
	_put("general", "startup", mode if STARTUP_MODES.has(mode) else STARTUP_LAST)

# --- paths -----------------------------------------------------------------------------------


func get_last_project() -> String:
	return _get_str("paths", "last_project", "")


func set_last_project(file_path: String) -> void:
	_put("paths", "last_project", file_path)


func get_recent() -> PackedStringArray:
	var raw: Variant = _cfg.get_value("paths", "recent", PackedStringArray())
	if raw is PackedStringArray:
		return raw
	return PackedStringArray()


func set_recent(paths: PackedStringArray) -> void:
	var out: PackedStringArray = PackedStringArray()
	for p: String in paths:
		if p.is_empty() or out.has(p):
			continue
		var _ok: bool = out.append(p)
		if out.size() >= RECENT_MAX:
			break
	_put("paths", "recent", out)


## Moves `file_path` to the top of the recent list.
func push_recent(file_path: String) -> void:
	if file_path.is_empty():
		return
	var cur: PackedStringArray = get_recent()
	var out: PackedStringArray = PackedStringArray([file_path])
	for p: String in cur:
		if p != file_path:
			var _ok: bool = out.append(p)
	set_recent(out)


## Drops entries whose files no longer exist; returns the pruned list.
func prune_recent() -> PackedStringArray:
	var cur: PackedStringArray = get_recent()
	var out: PackedStringArray = PackedStringArray()
	for p: String in cur:
		if FileAccess.file_exists(p):
			var _ok: bool = out.append(p)
	if out.size() != cur.size():
		set_recent(out)
	return out


func get_dir(key: String) -> String:
	return _get_str("paths", key, "") if DIR_KEYS.has(key) else ""


func set_dir(key: String, dir_path: String) -> void:
	if DIR_KEYS.has(key):
		_put("paths", key, dir_path)

# --- window / layout -------------------------------------------------------------------------


func get_window_maximized() -> bool:
	return _get_bool("window", "maximized", true)


func set_window_maximized(value: bool) -> void:
	_put("window", "maximized", value)


func get_window_position() -> Vector2i:
	var raw: Variant = _cfg.get_value("window", "position", Vector2i(-1, -1))
	return raw if raw is Vector2i else Vector2i(-1, -1)


func get_window_size() -> Vector2i:
	var raw: Variant = _cfg.get_value("window", "size", Vector2i(1440, 900))
	if raw is Vector2i:
		var v: Vector2i = raw
		return Vector2i(maxi(v.x, 800), maxi(v.y, 560))
	return Vector2i(1440, 900)


func set_window_rect(pos: Vector2i, win_size: Vector2i) -> void:
	_cfg.set_value("window", "position", pos)
	_put("window", "size", win_size)


func get_left_width() -> int:
	return maxi(_get_int("layout", "left_width", LEFT_WIDTH_DEFAULT), LEFT_WIDTH_MIN)


func set_left_width(value: int) -> void:
	_put("layout", "left_width", maxi(value, LEFT_WIDTH_MIN))


func get_right_width() -> int:
	return maxi(_get_int("layout", "right_width", RIGHT_WIDTH_DEFAULT), RIGHT_WIDTH_MIN)


func set_right_width(value: int) -> void:
	_put("layout", "right_width", maxi(value, RIGHT_WIDTH_MIN))


func has_custom_widths() -> bool:
	return has_key("layout", "left_width") or has_key("layout", "right_width")


func get_left_tab() -> int:
	return clampi(_get_int("layout", "left_tab", 0), 0, 4)


func set_left_tab(value: int) -> void:
	_put("layout", "left_tab", clampi(value, 0, 4))


func get_right_tab() -> int:
	return clampi(_get_int("layout", "right_tab", 0), 0, 1)


func set_right_tab(value: int) -> void:
	_put("layout", "right_tab", clampi(value, 0, 1))


func get_sim_split() -> float:
	return clampf(_get_float("layout", "sim_split", 0.62), 0.2, 0.85)


func set_sim_split(value: float) -> void:
	_put("layout", "sim_split", clampf(value, 0.2, 0.85))

# --- canvas ----------------------------------------------------------------------------------


func get_snap() -> bool:
	return _get_bool("canvas", "snap", true)


func set_snap(value: bool) -> void:
	_put("canvas", "snap", value)


func get_snap_step() -> int:
	return clampi(_get_int("canvas", "snap_step", 20), SNAP_STEP_MIN, SNAP_STEP_MAX)


func set_snap_step(value: int) -> void:
	_put("canvas", "snap_step", clampi(value, SNAP_STEP_MIN, SNAP_STEP_MAX))


## Stored touchpad speed choice: 0.0 (Auto) or one of TOUCHPAD_SPEEDS.
func get_touchpad_speed() -> float:
	var raw: float = _get_float("canvas", "touchpad_speed", 0.0)
	for v: float in TOUCHPAD_SPEEDS:
		if is_equal_approx(v, raw):
			return v
	return 0.0


func set_touchpad_speed(value: float) -> void:
	var stored: float = 0.0
	for v: float in TOUCHPAD_SPEEDS:
		if is_equal_approx(v, value):
			stored = v
	_put("canvas", "touchpad_speed", stored)


## Multiplier applied to InputEventPanGesture deltas on the canvas.
func get_effective_touchpad_speed() -> float:
	var v: float = get_touchpad_speed()
	return TOUCHPAD_AUTO_SPEED if v <= 0.0 else v


func get_minimap() -> bool:
	return _get_bool("canvas", "minimap", false)


func set_minimap(value: bool) -> void:
	_put("canvas", "minimap", value)

# --- mcp -------------------------------------------------------------------------------------


func get_mcp_autostart() -> bool:
	return _get_bool("mcp", "autostart", false)


func set_mcp_autostart(value: bool) -> void:
	_put("mcp", "autostart", value)


func get_mcp_port() -> int:
	return clampi(_get_int("mcp", "port", EvaMcpHttpServer.DEFAULT_PORT), PORT_MIN, PORT_MAX)


func set_mcp_port(value: int) -> void:
	_put("mcp", "port", clampi(value, PORT_MIN, PORT_MAX))

# --- typed access ----------------------------------------------------------------------------


func _put(section: String, key: String, value: Variant) -> void:
	_cfg.set_value(section, key, value)
	var _err: Error = save()


func _get_str(section: String, key: String, fallback: String) -> String:
	var raw: Variant = _cfg.get_value(section, key, fallback)
	return raw if raw is String else fallback


func _get_int(section: String, key: String, fallback: int) -> int:
	var raw: Variant = _cfg.get_value(section, key, fallback)
	if raw is int:
		return raw
	if raw is float:
		var f: float = raw
		return roundi(f)
	return fallback


func _get_float(section: String, key: String, fallback: float) -> float:
	var raw: Variant = _cfg.get_value(section, key, fallback)
	if raw is float:
		return raw
	if raw is int:
		var i: int = raw
		return float(i)
	return fallback


func _get_bool(section: String, key: String, fallback: bool) -> bool:
	var raw: Variant = _cfg.get_value(section, key, fallback)
	return raw if raw is bool else fallback
