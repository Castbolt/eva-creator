class_name EvaLanguage
extends RefCounted
## One project language (`languages[]` in `*.story.json`): a BCP 47 code and a free label.

const MAX_LANGUAGES: int = 16
const MAX_LABEL_LENGTH: int = 40
const CODE_PATTERN: String = "^[a-z]{2,3}(-[A-Z][a-z]{3})?(-([A-Z]{2}|[0-9]{3}))?$"

## Built-in names for an empty label (data, never translated by the UI).
const AUTONYMS: Dictionary[String, String] = {
	"en": "English",
	"ru": "Русский",
	"de": "Deutsch",
	"fr": "Français",
	"es": "Español",
	"es-419": "Español (Latinoamérica)",
	"it": "Italiano",
	"pt": "Português",
	"pt-BR": "Português (Brasil)",
	"pl": "Polski",
	"uk": "Українська",
	"tr": "Türkçe",
	"ja": "日本語",
	"ko": "한국어",
	"zh-Hans": "简体中文",
	"zh-Hant": "繁體中文",
}

## Voice locale for a language code without a region.
const VOICE_LOCALES: Dictionary[String, String] = {
	"ru": "ru-RU",
	"en": "en-US",
	"de": "de-DE",
	"fr": "fr-FR",
	"es": "es-ES",
	"it": "it-IT",
	"pt": "pt-PT",
	"pl": "pl-PL",
	"uk": "uk-UA",
	"tr": "tr-TR",
	"ja": "ja-JP",
	"ko": "ko-KR",
}

static var _code_re: RegEx = null

var code: String = ""
var label: String = ""


static func create(p_code: String, p_label: String = "") -> EvaLanguage:
	var item: EvaLanguage = EvaLanguage.new()
	item.code = normalize_code(p_code)
	item.label = p_label.strip_edges().left(MAX_LABEL_LENGTH)
	return item


## The label to show: the stored label, else the autonym, else the upper-case code.
func get_display_label() -> String:
	if not label.is_empty():
		return label
	return autonym(code)


func to_dict() -> Dictionary:
	return { "code": code, "label": label }


## Normalises case and separators: `pt_br` → `pt-BR`, `ZH-hans` → `zh-Hans`.
static func normalize_code(raw: String) -> String:
	var clean: String = raw.strip_edges().replace("_", "-")
	if clean.is_empty():
		return ""
	var parts: PackedStringArray = clean.split("-")
	var out: PackedStringArray = PackedStringArray()
	for i: int in range(parts.size()):
		var part: String = parts[i]
		if i == 0:
			var _a: bool = out.append(part.to_lower())
		elif part.length() == 4 and _is_alpha(part):
			var _b: bool = out.append(part.left(1).to_upper() + part.substr(1).to_lower())
		elif part.length() == 2 and _is_alpha(part):
			var _c: bool = out.append(part.to_upper())
		else:
			var _d: bool = out.append(part)
	return "-".join(out)


## True if `p_code` is a normalised `language[-Script][-REGION]` code.
static func is_valid_code(p_code: String) -> bool:
	if _code_re == null:
		_code_re = RegEx.create_from_string(CODE_PATTERN)
	return _code_re.search(p_code) != null


static func autonym(p_code: String) -> String:
	if AUTONYMS.has(p_code):
		return AUTONYMS[p_code]
	return p_code.to_upper()


## TTS locale for a project language: the code itself if it has a region, else the table value.
static func voice_locale(p_code: String) -> String:
	var parts: PackedStringArray = p_code.split("-")
	if parts.size() > 1:
		var last: String = parts[parts.size() - 1]
		if last.length() == 2 or (last.length() == 3 and last.is_valid_int()):
			return p_code
	if VOICE_LOCALES.has(p_code):
		return VOICE_LOCALES[p_code]
	return p_code


## Converts a raw JSON map to a typed `code → text` map; empty values and non-strings are dropped.
static func to_text_map(raw: Dictionary) -> Dictionary[String, String]:
	var out: Dictionary[String, String] = { }
	for k: Variant in raw.keys():
		if typeof(k) != TYPE_STRING:
			continue
		var key: String = k
		var val: Variant = raw[key]
		if typeof(val) != TYPE_STRING:
			continue
		var text: String = val
		if not text.is_empty():
			out[key] = text
	return out


## Writes `map` with the project codes first (in project order), then unknown keys unchanged.
static func ordered_text_map(
	map: Dictionary[String, String],
	codes: PackedStringArray,
) -> Dictionary:
	var out: Dictionary = { }
	for c: String in codes:
		var text: String = map.get(c, "")
		if not text.is_empty():
			out[c] = text
	for k: String in map.keys():
		if k.is_empty() or out.has(k) or codes.has(k) or map[k].is_empty():
			continue
		out[k] = map[k]
	return out


static func _is_alpha(s: String) -> bool:
	for i: int in range(s.length()):
		var ch: int = s.unicode_at(i)
		var is_letter: bool = (ch >= 65 and ch <= 90) or (ch >= 97 and ch <= 122)
		if not is_letter:
			return false
	return true


## Legacy single value of a name map: the source value, else the unbound value, else the first
## non-empty value in map order.
static func mirror_value(map: Dictionary[String, String], source: String) -> String:
	var own: String = map.get(source, "")
	if not own.is_empty():
		return own
	var unbound: String = map.get("", "")
	if not unbound.is_empty():
		return unbound
	for k: String in map.keys():
		if not map[k].is_empty():
			return map[k]
	return ""
