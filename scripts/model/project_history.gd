class_name EvaProjectHistory
extends RefCounted

const DEFAULT_MAX_DEPTH: int = 100

var _max_depth: int = DEFAULT_MAX_DEPTH
var _snapshots: Array[Dictionary] = []
var _cursor: int = -1


func _init(max_depth: int = DEFAULT_MAX_DEPTH) -> void:
	_max_depth = maxi(2, max_depth)


func reset(snapshot: Dictionary) -> void:
	_snapshots.clear()
	_snapshots.append(_clone_snapshot(snapshot))
	_cursor = 0


func push(snapshot: Dictionary) -> void:
	if _cursor >= 0 and _cursor < _snapshots.size() - 1:
		var _r1: int = _snapshots.resize(_cursor + 1)
	_snapshots.append(_clone_snapshot(snapshot))
	while _snapshots.size() > _max_depth:
		_snapshots.remove_at(0)
	_cursor = _snapshots.size() - 1


func replace_top(snapshot: Dictionary) -> void:
	if _cursor < 0 or _cursor >= _snapshots.size():
		push(snapshot)
		return
	if _cursor < _snapshots.size() - 1:
		var _r2: int = _snapshots.resize(_cursor + 1)
	_snapshots[_cursor] = _clone_snapshot(snapshot)


func can_undo() -> bool:
	return _cursor > 0


func can_redo() -> bool:
	return _cursor >= 0 and _cursor < _snapshots.size() - 1


func undo() -> Dictionary:
	if not can_undo():
		return { }
	_cursor -= 1
	return _clone_snapshot(_snapshots[_cursor])


func redo() -> Dictionary:
	if not can_redo():
		return { }
	_cursor += 1
	return _clone_snapshot(_snapshots[_cursor])


func get_undo_label() -> String:
	if not can_undo():
		return ""
	return EvaJsonUtil.get_str(_snapshots[_cursor], "label", "")


func get_redo_label() -> String:
	if not can_redo():
		return ""
	return EvaJsonUtil.get_str(_snapshots[_cursor + 1], "label", "")


func get_size() -> int:
	return _snapshots.size()


func get_cursor() -> int:
	return _cursor


static func _clone_snapshot(snapshot: Dictionary) -> Dictionary:
	var project_dict: Dictionary = EvaJsonUtil.get_dict(snapshot, "project").duplicate(true)
	return {
		"project": project_dict,
		"active_episode_id": EvaJsonUtil.get_str(snapshot, "active_episode_id", ""),
		"selected_node_id": EvaJsonUtil.get_str(snapshot, "selected_node_id", ""),
		"label": EvaJsonUtil.get_str(snapshot, "label", ""),
	}
