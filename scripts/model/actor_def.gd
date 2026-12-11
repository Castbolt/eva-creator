class_name ActorDef
extends RefCounted

## Key of a name set before the actor is bound to a project (see `StoryProject.bind_languages`).
const UNBOUND_KEY: String = ""

var id: String = ""
## Translatable display name: `code → name`.
var display_names: Dictionary[String, String] = { }
## The project source language; set by `StoryProject.bind_languages`, not serialised.
var source_language: String = ""
## Legacy adapter: reads the source name (or the first non-empty one), writes the source name.
var display_name: String:
	get:
		return EvaLanguage.mirror_value(display_names, source_language)
	set(val):
		set_display_name(source_language, val)
var emotions: Array[String] = []
var color: String = "#7aa2c4"


static func create(
	p_id: String,
	p_display_name: String,
	p_emotions: Array[String] = [],
	p_color: String = "#7aa2c4",
	p_source: String = "",
) -> ActorDef:
	var item: ActorDef = ActorDef.new()
	item.id = p_id
	item.source_language = p_source
	item.display_name = p_display_name
	item.emotions = p_emotions.duplicate()
	item.color = p_color
	return item


func set_display_name(code: String, text: String) -> void:
	if text.is_empty():
		var _erased: bool = display_names.erase(code)
	else:
		display_names[code] = text


func has_emotion(emotion_name: String) -> bool:
	if emotion_name.is_empty():
		return true
	return emotions.has(emotion_name)


func to_dict(codes: PackedStringArray = PackedStringArray()) -> Dictionary:
	var sorted_emotions: Array[String] = emotions.duplicate()
	return {
		"id": id,
		"display_names": EvaLanguage.ordered_text_map(display_names, codes),
		"display_name": display_name,
		"emotions": sorted_emotions,
		"color": color,
	}


static func from_dict(data: Dictionary) -> ActorDef:
	var item: ActorDef = ActorDef.new()
	item.id = EvaJsonUtil.get_str(data, "id", "")
	if data.has("display_names") and typeof(data["display_names"]) == TYPE_DICTIONARY:
		var raw: Dictionary = data["display_names"]
		item.display_names = EvaLanguage.to_text_map(raw)
	else:
		item.display_name = EvaJsonUtil.get_str(data, "display_name", item.id)
	item.emotions = EvaJsonUtil.get_str_array(data, "emotions")
	item.color = EvaJsonUtil.get_str(data, "color", "#7aa2c4")
	return item
