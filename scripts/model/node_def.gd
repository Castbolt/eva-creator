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
## Translatable line: `code → text`; an absent key and `""` both mean missing.
var texts: Dictionary[String, String] = { }
## Legacy adapters over `texts["ru"]` / `texts["en"]` (0.3.x UI and tests).
var text_ru: String:
	get:
		return texts.get("ru", "")
	set(val):
		set_text("ru", val)
var text_en: String:
	get:
		return texts.get("en", "")
	set(val):
		set_text("en", val)
var notes: String = ""
var voice_clips: Dictionary[String, String] = { }

# CHOICE fields: [{id, texts: {code: text}, condition}]. A dict that still carries the legacy
# `text_ru` / `text_en` keys and no `texts` is read through `choice_text_map` (same rule as files).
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


## Sets the speech text in `code`; an empty value removes the key (missing).
func set_text(code: String, text: String) -> void:
	if text.is_empty():
		var _erased: bool = texts.erase(code)
	else:
		texts[code] = text


## Speech text in `lang` without fallback.
func get_own_text(lang: String) -> String:
	return texts.get(lang, "")


## Speech text in `lang`, falling back to `source` (an empty `source` means the other of ru/en,
## the 0.3.x rule kept for callers that do not know the project).
func get_text(lang: String, source: String = "") -> String:
	return _resolve(texts, lang, source)


## True if the text in `lang` is missing and the fallback text is not.
func is_text_fallback(lang: String, source: String = "") -> bool:
	return _is_fallback(texts, lang, source)


## Text map of a choice dict: `texts` wins if present (even `{}`), else the legacy keys.
static func choice_text_map(ch: Dictionary) -> Dictionary[String, String]:
	if ch.has("texts") and typeof(ch["texts"]) == TYPE_DICTIONARY:
		var raw: Dictionary = ch["texts"]
		return EvaLanguage.to_text_map(raw)
	var out: Dictionary[String, String] = { }
	var ru: String = EvaJsonUtil.get_str(ch, "text_ru", "")
	var en: String = EvaJsonUtil.get_str(ch, "text_en", "")
	if not ru.is_empty():
		out["ru"] = ru
	if not en.is_empty():
		out["en"] = en
	return out


## A new choice dict in the current format.
static func make_choice(
	p_id: String,
	p_texts: Dictionary[String, String],
	p_condition: String = "",
) -> Dictionary:
	var clean: Dictionary[String, String] = { }
	for k: String in p_texts.keys():
		if not p_texts[k].is_empty():
			clean[k] = p_texts[k]
	return { "id": p_id, "texts": clean, "condition": p_condition }


func get_choice_texts(idx: int) -> Dictionary[String, String]:
	if idx < 0 or idx >= choices.size():
		return { }
	return choice_text_map(choices[idx])


## Text of choice `idx` in `code` without fallback.
func get_choice_own_text(idx: int, code: String) -> String:
	return get_choice_texts(idx).get(code, "")


## Sets the text of choice `idx` in `code` and converts the dict to the `texts` form.
func set_choice_text(idx: int, code: String, text: String) -> void:
	if idx < 0 or idx >= choices.size():
		return
	var ch: Dictionary = choices[idx]
	var map: Dictionary[String, String] = choice_text_map(ch)
	if text.is_empty():
		var _erased: bool = map.erase(code)
	else:
		map[code] = text
	ch["texts"] = map
	var _r: bool = ch.erase("text_ru")
	var _e: bool = ch.erase("text_en")


## Text of choice `idx` in `lang`, falling back to `source` (see `get_text`), then "".
func get_choice_text(idx: int, lang: String, source: String = "") -> String:
	return _resolve(get_choice_texts(idx), lang, source)


## True if choice `idx` has no text in `lang` but has one in the fallback language.
func is_choice_text_fallback(idx: int, lang: String, source: String = "") -> bool:
	if idx < 0 or idx >= choices.size():
		return false
	return _is_fallback(get_choice_texts(idx), lang, source)


static func _fallback_code(lang: String, source: String) -> String:
	if not source.is_empty():
		return source
	return _other_language(lang)


static func _resolve(map: Dictionary[String, String], lang: String, source: String) -> String:
	var own: String = map.get(lang, "")
	if not own.is_empty():
		return own
	var fb: String = _fallback_code(lang, source)
	if fb == lang:
		return ""
	return map.get(fb, "")


static func _is_fallback(map: Dictionary[String, String], lang: String, source: String) -> bool:
	var fb: String = _fallback_code(lang, source)
	if fb == lang:
		return false
	var own: String = map.get(lang, "")
	var fb_text: String = map.get(fb, "")
	return own.is_empty() and not fb_text.is_empty()


## English label of an output port (UI code translates the generic parts itself).
func get_output_port_label(port_idx: int, lang: String = "en", source: String = "") -> String:
	match node_type:
		TYPE_START, TYPE_SPEECH, TYPE_SET_VAR, TYPE_COMMAND:
			return "Next"
		TYPE_CHOICE:
			if port_idx >= 0 and port_idx < choices.size():
				var txt: String = get_choice_text(port_idx, lang, source)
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


## `codes` are the project language codes in order; they order the maps and decide the legacy
## mirror (`text_ru` / `text_en` only when the project has that exact code).
func to_dict(codes: PackedStringArray = PackedStringArray(["ru", "en"])) -> Dictionary:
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
			d["texts"] = EvaLanguage.ordered_text_map(texts, codes)
			if codes.has("ru"):
				d["text_ru"] = text_ru
			if codes.has("en"):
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
				var ch_map: Dictionary[String, String] = choice_text_map(ch)
				var ch_d: Dictionary = {
					"id": EvaJsonUtil.get_str(ch, "id", ""),
					"texts": EvaLanguage.ordered_text_map(ch_map, codes),
					"condition": EvaJsonUtil.get_str(ch, "condition", ""),
				}
				if codes.has("ru"):
					ch_d["text_ru"] = ch_map.get("ru", "")
				if codes.has("en"):
					ch_d["text_en"] = ch_map.get("en", "")
				ch_out.append(ch_d)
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
	if data.has("texts") and typeof(data["texts"]) == TYPE_DICTIONARY:
		var raw_texts: Dictionary = data["texts"]
		n.texts = EvaLanguage.to_text_map(raw_texts)
	else:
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
			make_choice(
				EvaJsonUtil.get_str(ch, "id", ""),
				choice_text_map(ch),
				EvaJsonUtil.get_str(ch, "condition", ""),
			)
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
