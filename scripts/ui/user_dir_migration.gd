class_name EvaUserDirMigration
extends RefCounted
## One-time copy of the 0.3.x user data (`<data>/godot/app_userdata/Eva Creator/`) into the
## custom user dir used since 0.4.0 (`<data>/eva-creator/`).
##
## Files are copied, never moved: the old folder stays as it is. Existing files in the new
## folder are never overwritten. A marker file makes the migration run only once.

const MARKER_FILE: String = ".migrated-from-app-userdata"
const LEGACY_APP_NAME: String = "Eva Creator"
## Engine-generated folders that must not be carried over.
const SKIPPED_DIRS: Array[String] = ["logs", "shader_cache", "vulkan"]


## `<data>/godot/app_userdata/Eva Creator` on Linux, `%APPDATA%\Godot\app_userdata\Eva Creator`
## on Windows.
static func legacy_user_dir() -> String:
	var godot_dir: String = "Godot" if OS.get_name() in ["Windows", "macOS"] else "godot"
	return OS.get_data_dir().path_join(godot_dir).path_join("app_userdata").path_join(
		LEGACY_APP_NAME
	)


## Copies `old_dir` into `new_dir` once. Returns the number of copied files, or -1 on an error
## (the marker is then not written, so the next start retries).
static func migrate(old_dir: String, new_dir: String) -> int:
	if (
		old_dir.is_empty() or new_dir.is_empty()
		or old_dir.simplify_path() == new_dir.simplify_path()
	):
		return 0
	var marker: String = new_dir.path_join(MARKER_FILE)
	if FileAccess.file_exists(marker):
		return 0
	var copied: int = 0
	if DirAccess.dir_exists_absolute(old_dir):
		copied = _copy_tree(old_dir, new_dir, true)
		if copied < 0:
			return -1
	if DirAccess.make_dir_recursive_absolute(new_dir) != OK:
		return -1
	var f: FileAccess = FileAccess.open(marker, FileAccess.WRITE)
	if f == null:
		return -1
	var _ok: bool = f.store_string("Copied from: %s\nFiles: %d\n" % [old_dir, copied])
	f.close()
	return copied


static func _copy_tree(src: String, dst: String, is_root: bool) -> int:
	if DirAccess.make_dir_recursive_absolute(dst) != OK:
		return -1
	var dir: DirAccess = DirAccess.open(src)
	if dir == null:
		return -1
	dir.include_hidden = true
	var copied: int = 0
	for sub: String in dir.get_directories():
		if is_root and SKIPPED_DIRS.has(sub):
			continue
		var n: int = _copy_tree(src.path_join(sub), dst.path_join(sub), false)
		if n < 0:
			return -1
		copied += n
	for file_name: String in dir.get_files():
		var target: String = dst.path_join(file_name)
		if FileAccess.file_exists(target):
			continue
		if DirAccess.copy_absolute(src.path_join(file_name), target) != OK:
			return -1
		copied += 1
	return copied
