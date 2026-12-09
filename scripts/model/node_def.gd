class_name NodeDef
extends RefCounted

const TYPE_START: String = "START"
const TYPE_SPEECH: String = "SPEECH"
const TYPE_CHOICE: String = "CHOICE"
const TYPE_BRANCH: String = "BRANCH"
const TYPE_SET_VAR: String = "SET_VAR"
const TYPE_COMMAND: String = "COMMAND"
const TYPE_END: String = "END"

const ALL_TYPES: PackedStringArray = [
	TYPE_START,
	TYPE_SPEECH,
	TYPE_CHOICE,
	TYPE_BRANCH,
	TYPE_SET_VAR,
	TYPE_COMMAND,
	TYPE_END,
]

const VALID_OPS: PackedStringArray = ["=", "+=", "-="]

var id: String = ""
var node_type: String = TYPE_SPEECH
var position: Vector2 = Vector2.ZERO

# SPEECH fields
var actor_id: String = ""
var emotion: String = ""
var text_ru: String = ""
var text_en: String = ""
var notes: String = ""
var voice_clips: Dictionary[String, String] = { }

# CHOICE fields: [{id, text_ru, text_en, condition}]
var choices: Array[Dictionary] = []

# BRANCH fields: [{condition, label}] + implicit final 'else' port
var branches: Array[Dictionary] = []

# SET_VAR fields
var var_id: String = ""
var op: String = "="
var value: String = ""

# COMMAND fields
var command_id: String = ""
var payload_json: String = "{}"
var wait_for_result: bool = true

# END fields
var next_episode_id: String = ""


static func create(p_id: String, p_type: String, p_pos: Vector2 = Vector2.ZERO) -> NodeDef:
	var n: NodeDef = NodeDef.new()
	n.id = p_id
	n.node_type = p_type if ALL_TYPES.has(p_type) else TYPE_SPEECH
	n.position = p_pos
	return n


func has_input_port() -> bool:
	return node_type != TYPE_START


func get_output_port_count() -> int:
	match node_type:
		TYPE_START, TYPE_SPEECH, TYPE_SET_VAR, TYPE_COMMAND:
			return 1
		TYPE_CHOICE:
			return choices.size()
		TYPE_BRANCH:
			return branches.size() + 1
		TYPE_END:
			return 0
		_:
			return 0


## Text of choice `idx` in `lang` ("ru" / "en"); falls back to the other language, then "".
func get_choice_text(idx: int, lang: String) -> String:
	if idx < 0 or idx >= choices.size():
		return ""
	var ch: Dictionary = choices[idx]
	var primary: String = EvaJsonUtil.get_str(ch, "text_%s" % lang, "")
	if not primary.is_empty():
		return primary
	return EvaJsonUtil.get_str(ch, "text_%s" % _other_language(lang), "")


## True if choice `idx` has no text in `lang` but has one in the other language.
func is_choice_text_fallback(idx: int, lang: String) -> bool:
	if idx < 0 or idx >= choices.size():
		return false
	var ch: Dictionary = choices[idx]
	return (
		EvaJsonUtil.get_str(ch, "text_%s" % lang, "").is_empty()
		and not EvaJsonUtil.get_str(ch, "text_%s" % _other_language(lang), "").is_empty()
	)


## Speech text in `lang`, falling back to the other language.
func get_text(lang: String) -> String:
	var primary: String = text_en if lang == "en" else text_ru
	if not primary.is_empty():
		return primary
	return text_ru if lang == "en" else text_en


func is_text_fallback(lang: String) -> bool:
	var primary: String = text_en if lang == "en" else text_ru
	var other: String = text_ru if lang == "en" else text_en
	return primary.is_empty() and not other.is_empty()


## English label of an output port (UI code translates the generic parts itself).
func get_output_port_label(port_idx: int, lang: String = "en") -> String:
	match node_type:
		TYPE_START, TYPE_SPEECH, TYPE_SET_VAR, TYPE_COMMAND:
			return "Next"
		TYPE_CHOICE:
			if port_idx >= 0 and port_idx < choices.size():
				var txt: String = get_choice_text(port_idx, lang)
				if txt.is_empty():
					txt = EvaJsonUtil.get_str(choices[port_idx], "id", "Option %d" % (port_idx + 1))
				return "%d. %s" % [port_idx + 1, txt]
			return "Option %d" % (port_idx + 1)
		TYPE_BRANCH:
			if port_idx >= 0 and port_idx < branches.size():
				var br: Dictionary = branches[port_idx]
				var lbl: String = EvaJsonUtil.get_str(br, "label", "")
				var cond: String = EvaJsonUtil.get_str(br, "condition", "")
				if not lbl.is_empty():
					return lbl
				if not cond.is_empty():
					return cond
				return "Branch %d" % (port_idx + 1)
			return "else"
		_:
			return ""


static func _other_language(lang: String) -> String:
	return "ru" if lang == "en" else "en"


func has_voice_clips() -> bool:
	return not voice_clips.is_empty()


func get_voice_clip_for_language(lang: String) -> String:
	if voice_clips.is_empty():
		return ""
	var low_lang: String = lang.strip_edges().to_lower()
	if not low_lang.is_empty():
		for k: String in voice_clips.keys():
			if k.to_lower() == low_lang:
				return voice_clips[k]
		var prefix: String = low_lang.split("-")[0].split("_")[0]
		if not prefix.is_empty():
			var keys_sorted: Array[String] = []
			for k: String in voice_clips.keys():
				keys_sorted.append(k)
			keys_sorted.sort()
			for k: String in keys_sorted:
				var low_k: String = k.to_lower()
				if (
					low_k == prefix or low_k.begins_with(prefix + "-")
					or low_k.begins_with(prefix + "_")
				):
					return voice_clips[k]
	var fallback_keys: Array[String] = []
	for k: String in voice_clips.keys():
		fallback_keys.append(k)
	fallback_keys.sort()
	return voice_clips[fallback_keys[0]]


func to_dict() -> Dictionary:
	var d: Dictionary = {
		"id": id,
		"node_type": node_type,
		"pos_x": roundi(position.x),
		"pos_y": roundi(position.y),
	}
	match node_type:
		TYPE_SPEECH:
			d["actor_id"] = actor_id
			d["emotion"] = emotion
			d["text_ru"] = text_ru
			d["text_en"] = text_en
			d["notes"] = notes
			if not voice_clips.is_empty():
				var vc_out: Dictionary = { }
				var vc_keys: Array[String] = []
				for k: String in voice_clips.keys():
					vc_keys.append(k)
				vc_keys.sort()
				for k: String in vc_keys:
					vc_out[k] = voice_clips[k]
				d["voice_clips"] = vc_out
		TYPE_CHOICE:
			var ch_out: Array[Dictionary] = []
			for ch: Dictionary in choices:
				ch_out.append(
					{
						"id": EvaJsonUtil.get_str(ch, "id", ""),
						"text_ru": EvaJsonUtil.get_str(ch, "text_ru", ""),
						"text_en": EvaJsonUtil.get_str(ch, "text_en", ""),
						"condition": EvaJsonUtil.get_str(ch, "condition", ""),
					}
				)
			d["choices"] = ch_out
		TYPE_BRANCH:
			var br_out: Array[Dictionary] = []
			for br: Dictionary in branches:
				br_out.append(
					{
						"condition": EvaJsonUtil.get_str(br, "condition", ""),
						"label": EvaJsonUtil.get_str(br, "label", ""),
					}
				)
			d["branches"] = br_out
		TYPE_SET_VAR:
			d["var_id"] = var_id
			d["op"] = op
			d["value"] = value
		TYPE_COMMAND:
			d["command_id"] = command_id
			d["payload_json"] = payload_json
			d["wait_for_result"] = wait_for_result
		TYPE_END:
			d["next_episode_id"] = next_episode_id
		_:
			pass
	return d


static func from_dict(data: Dictionary) -> NodeDef:
	var n: NodeDef = NodeDef.new()
	n.id = EvaJsonUtil.get_str(data, "id", "")
	var raw_type: String = EvaJsonUtil.get_str(data, "node_type", TYPE_SPEECH)
	n.node_type = raw_type if ALL_TYPES.has(raw_type) else TYPE_SPEECH
	n.position = Vector2(
		EvaJsonUtil.get_float(data, "pos_x", 0.0),
		EvaJsonUtil.get_float(data, "pos_y", 0.0),
	)
	n.actor_id = EvaJsonUtil.get_str(data, "actor_id", "")
	n.emotion = EvaJsonUtil.get_str(data, "emotion", "")
	n.text_ru = EvaJsonUtil.get_str(data, "text_ru", "")
	n.text_en = EvaJsonUtil.get_str(data, "text_en", "")
	n.notes = EvaJsonUtil.get_str(data, "notes", "")
	var raw_vc: Dictionary = EvaJsonUtil.get_dict(data, "voice_clips")
	for k: String in raw_vc.keys():
		var clean_k: String = k.strip_edges()
		var clean_v: String = EvaJsonUtil.get_str(raw_vc, k, "").strip_edges()
		if not clean_k.is_empty() and not clean_v.is_empty():
			n.voice_clips[clean_k] = clean_v

	var raw_choices: Array[Dictionary] = EvaJsonUtil.get_dict_array(data, "choices")
	for ch: Dictionary in raw_choices:
		n.choices.append(
			{
				"id": EvaJsonUtil.get_str(ch, "id", ""),
				"text_ru": EvaJsonUtil.get_str(ch, "text_ru", ""),
				"text_en": EvaJsonUtil.get_str(ch, "text_en", ""),
				"condition": EvaJsonUtil.get_str(ch, "condition", ""),
			}
		)

	var raw_branches: Array[Dictionary] = EvaJsonUtil.get_dict_array(data, "branches")
	for br: Dictionary in raw_branches:
		n.branches.append(
			{
				"condition": EvaJsonUtil.get_str(br, "condition", ""),
				"label": EvaJsonUtil.get_str(br, "label", ""),
			}
		)

	n.var_id = EvaJsonUtil.get_str(data, "var_id", "")
	var raw_op: String = EvaJsonUtil.get_str(data, "op", "=")
	n.op = raw_op if VALID_OPS.has(raw_op) else "="
	n.value = EvaJsonUtil.get_str(data, "value", "")

	n.command_id = EvaJsonUtil.get_str(data, "command_id", "")
	n.payload_json = EvaJsonUtil.get_str(data, "payload_json", "{}")
	n.wait_for_result = EvaJsonUtil.get_bool(data, "wait_for_result", true)

	n.next_episode_id = EvaJsonUtil.get_str(data, "next_episode_id", "")
	return n
