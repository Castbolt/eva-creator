class_name StoryProject
extends RefCounted

## 2: per-project `languages`, `source_language` and translatable maps (spec §15.18.1).
const SCHEMA_VERSION: int = 2
const DEFAULT_SCENARIO_LANGUAGE: String = "en"

var schema_version: int = SCHEMA_VERSION
var project_name: String = "Untitled Story"
## Project languages; the array position is the order.
var languages: Array[EvaLanguage] = []
## Code of the source language (always one of `languages` after load).
var source_language: String = DEFAULT_SCENARIO_LANGUAGE
## True if `from_dict` converted a 0.3.x project (no valid `languages`). Not serialised.
var migrated_from_v1: bool = false
## Backup written by the last `save_to_file` (`<file>.v1.bak`), or "". Not serialised.
var last_save_backup_path: String = ""
var actors: Array[ActorDef] = []
var variables: Array[VarDef] = []
var commands: Array[CommandDef] = []
var episodes: Array[EpisodeDef] = []
## Active language: editor view state stored in the optional `"editor"` block of `*.story.json`.
var editor_scenario_language: String = DEFAULT_SCENARIO_LANGUAGE


## Starter project. The source is `ui_lang` (`en` or `ru`); the other of the two is the second
## language, and every starter text and name is filled in both.
static func create_starter(p_name: String = "New Story", ui_lang: String = "en") -> StoryProject:
	var proj: StoryProject = StoryProject.new()
	proj.project_name = p_name
	var src: String = "ru" if ui_lang == "ru" else "en"
	var other: String = "en" if src == "ru" else "ru"
	proj.languages = [EvaLanguage.create(src, EvaLanguage.autonym(src))]
	proj.languages.append(EvaLanguage.create(other, EvaLanguage.autonym(other)))
	proj.source_language = src
	proj.editor_scenario_language = src
	var narrator: ActorDef = ActorDef.create("narrator", "", [], "#6e8898")
	narrator.display_names = { "ru": "Рассказчик", "en": "Narrator" }
	var hero: ActorDef = ActorDef.create("hero", "", ["neutral", "warm"], "#7aa2c4")
	hero.display_names = { "ru": "Герой", "en": "Hero" }
	proj.actors.append(narrator)
	proj.actors.append(hero)

	var ep: EpisodeDef = EpisodeDef.create("episode_01")
	ep.titles = { "ru": "Эпизод 1", "en": "Episode 1" }
	var n_start: NodeDef = NodeDef.create("start", NodeDef.TYPE_START, Vector2(60.0, 180.0))
	var n_speech: NodeDef = NodeDef.create("intro_01", NodeDef.TYPE_SPEECH, Vector2(360.0, 150.0))
	n_speech.actor_id = "narrator"
	n_speech.text_ru = "Начало новой истории."
	n_speech.text_en = "The beginning of a new story."
	var n_end: NodeDef = NodeDef.create("end_01", NodeDef.TYPE_END, Vector2(720.0, 180.0))
	ep.nodes.append(n_start)
	ep.nodes.append(n_speech)
	ep.nodes.append(n_end)
	var _c1: bool = ep.add_connection("start", 0, "intro_01", 0)
	var _c2: bool = ep.add_connection("intro_01", 0, "end_01", 0)
	proj.episodes.append(ep)
	proj.bind_languages()
	return proj


## A new project for the editor: the starter actors and one empty episode; `ui_lang` is the source.
static func create_blank(p_name: String, ui_lang: String) -> StoryProject:
	var proj: StoryProject = create_starter(p_name, ui_lang)
	var ep: EpisodeDef = proj.episodes[0]
	ep.nodes.clear()
	ep.connections.clear()
	return proj


func get_language_codes() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for lang: EvaLanguage in languages:
		var _a: bool = out.append(lang.code)
	return out


func has_language(code: String) -> bool:
	return get_language(code) != null


func get_language(code: String) -> EvaLanguage:
	for lang: EvaLanguage in languages:
		if lang.code == code:
			return lang
	return null


## Label to show for `code`: the project label, else the autonym, else the upper-case code.
func get_language_label(code: String) -> String:
	var lang: EvaLanguage = get_language(code)
	return lang.get_display_label() if lang != null else EvaLanguage.autonym(code)


## `{text, fallback}` for `map` in `code`: the own text, else the source text with
## `fallback == true`; `text == ""` when both are empty.
func resolve(map: Dictionary, code: String) -> Dictionary:
	var own: String = EvaJsonUtil.get_str(map, code, "")
	if not own.is_empty():
		return { "text": own, "fallback": false }
	var src: String = EvaJsonUtil.get_str(map, source_language, "")
	return { "text": src, "fallback": code != source_language and not src.is_empty() }


## `code` if it is a project language, else the source (the rule for the active language).
func resolve_active_language(code: String) -> String:
	var clean: String = EvaLanguage.normalize_code(code)
	return clean if has_language(clean) else source_language


## Every translatable map of the project (SPEECH, CHOICE options, actors, episodes).
## The maps are copies for CHOICE options; read only.
func get_translation_maps() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for a: ActorDef in actors:
		out.append(a.display_names)
	for ep: EpisodeDef in episodes:
		out.append(ep.titles)
		for nd: NodeDef in ep.nodes:
			if nd.node_type == NodeDef.TYPE_SPEECH:
				out.append(nd.texts)
			elif nd.node_type == NodeDef.TYPE_CHOICE:
				for i: int in range(nd.choices.size()):
					out.append(nd.get_choice_texts(i))
	return out


## `Vector2i(missing, total)` for `code`: `total` counts values with a source text and
## `missing` those of them with no text in `code`. Zero for the source language.
func count_missing_translations(code: String) -> Vector2i:
	var missing: int = 0
	var total: int = 0
	for m: Dictionary in get_translation_maps():
		if EvaJsonUtil.get_str(m, source_language, "").is_empty():
			continue
		total += 1
		if code != source_language and EvaJsonUtil.get_str(m, code, "").is_empty():
			missing += 1
	return Vector2i(missing, total)


## Number of non-empty texts in `code` (the delete confirmation of the languages dialog).
func count_texts_in_language(code: String) -> int:
	var n: int = 0
	for m: Dictionary in get_translation_maps():
		if not EvaJsonUtil.get_str(m, code, "").is_empty():
			n += 1
	return n


## Number of SPEECH / CHOICE texts that would be empty errors if `code` were the source.
func count_empty_line_texts(code: String) -> int:
	var n: int = 0
	for ep: EpisodeDef in episodes:
		for nd: NodeDef in ep.nodes:
			if (
				nd.node_type == NodeDef.TYPE_SPEECH
				and nd.get_own_text(code).strip_edges().is_empty()
			):
				n += 1
			elif nd.node_type == NodeDef.TYPE_CHOICE:
				for i: int in range(nd.choices.size()):
					if nd.get_choice_own_text(i, code).strip_edges().is_empty():
						n += 1
	return n


## Replaces the language list and the source (the Project languages dialog). Codes that leave
## the list are removed from every map; the active language falls back to the source.
func apply_languages(new_languages: Array[EvaLanguage], new_source: String) -> void:
	var keep: PackedStringArray = PackedStringArray()
	for lang: EvaLanguage in new_languages:
		var _a: bool = keep.append(lang.code)
	for old_code: String in get_language_codes():
		if not keep.has(old_code):
			remove_language_texts(old_code)
	languages = new_languages.duplicate()
	source_language = (
		new_source
		if keep.has(new_source)
		else (keep[0] if not keep.is_empty() else "")
	)
	editor_scenario_language = resolve_active_language(editor_scenario_language)
	bind_languages()


## Removes `code` from every translatable map.
func remove_language_texts(code: String) -> void:
	for a: ActorDef in actors:
		a.set_display_name(code, "")
	for ep: EpisodeDef in episodes:
		ep.set_title(code, "")
		for nd: NodeDef in ep.nodes:
			nd.set_text(code, "")
			for i: int in range(nd.choices.size()):
				if nd.get_choice_texts(i).has(code):
					nd.set_choice_text(i, code, "")


## Binds actors and episodes to the source language: their legacy `display_name` / `title`
## adapters then read and write the source value, and a name set before binding moves to it.
func bind_languages() -> void:
	for a: ActorDef in actors:
		a.source_language = source_language
		var unbound: String = a.display_names.get(ActorDef.UNBOUND_KEY, "")
		var _ea: bool = a.display_names.erase(ActorDef.UNBOUND_KEY)
		var src_name: String = a.display_names.get(source_language, "")
		if not unbound.is_empty() and src_name.is_empty():
			a.display_names[source_language] = unbound
	for ep: EpisodeDef in episodes:
		ep.source_language = source_language
		var unbound_t: String = ep.titles.get(ActorDef.UNBOUND_KEY, "")
		var _ee: bool = ep.titles.erase(ActorDef.UNBOUND_KEY)
		var src_title: String = ep.titles.get(source_language, "")
		if not unbound_t.is_empty() and src_title.is_empty():
			ep.titles[source_language] = unbound_t


func get_actor(actor_id: String) -> ActorDef:
	for a: ActorDef in actors:
		if a.id == actor_id:
			return a
	return null


func has_actor(actor_id: String) -> bool:
	return get_actor(actor_id) != null


func get_variable(var_id: String) -> VarDef:
	for v: VarDef in variables:
		if v.id == var_id:
			return v
	return null


func has_variable(var_id: String) -> bool:
	return get_variable(var_id) != null


func get_command(command_id: String) -> CommandDef:
	for c: CommandDef in commands:
		if c.id == command_id:
			return c
	return null


func has_command(command_id: String) -> bool:
	return get_command(command_id) != null


func get_episode(episode_id: String) -> EpisodeDef:
	for ep: EpisodeDef in episodes:
		if ep.id == episode_id:
			return ep
	return null


func has_episode(episode_id: String) -> bool:
	return get_episode(episode_id) != null


func generate_episode_id(prefix: String = "episode") -> String:
	var clean_prefix: String = prefix.strip_edges().to_lower()
	if clean_prefix.is_empty() or not EpisodeDef.is_valid_id(clean_prefix):
		clean_prefix = "episode"
	var idx: int = 1
	while idx < 10000:
		var candidate: String = "%s_%02d" % [clean_prefix, idx]
		if not has_episode(candidate):
			return candidate
		idx += 1
	return "%s_%d" % [clean_prefix, episodes.size() + 1]


func rename_episode(old_id: String, new_id: String) -> bool:
	var clean: String = new_id.strip_edges()
	if not EpisodeDef.is_valid_id(clean) or clean == old_id or has_episode(clean):
		return false
	var ep: EpisodeDef = get_episode(old_id)
	if ep == null:
		return false
	ep.id = clean
	for item_ep: EpisodeDef in episodes:
		for nd: NodeDef in item_ep.nodes:
			if nd.node_type == NodeDef.TYPE_END and nd.next_episode_id == old_id:
				nd.next_episode_id = clean
	return true


func to_dict() -> Dictionary:
	bind_languages()
	var codes: PackedStringArray = get_language_codes()
	var langs_out: Array[Dictionary] = []
	for lang: EvaLanguage in languages:
		langs_out.append(lang.to_dict())

	var actors_out: Array[Dictionary] = []
	for a: ActorDef in actors:
		actors_out.append(a.to_dict(codes))

	var vars_out: Array[Dictionary] = []
	for v: VarDef in variables:
		vars_out.append(v.to_dict())

	var cmds_out: Array[Dictionary] = []
	for c: CommandDef in commands:
		cmds_out.append(c.to_dict())

	var eps_out: Array[Dictionary] = []
	for ep: EpisodeDef in episodes:
		eps_out.append(ep.to_dict(codes))

	return {
		"schema_version": SCHEMA_VERSION,
		"project_name": project_name,
		"languages": langs_out,
		"source_language": source_language,
		"actors": actors_out,
		"variables": vars_out,
		"commands": cmds_out,
		"episodes": eps_out,
		"editor": { "scenario_language": editor_scenario_language },
	}


func to_json_string() -> String:
	return JSON.stringify(to_dict(), "  ", true) + "\n"


static func from_dict(data: Dictionary) -> StoryProject:
	var proj: StoryProject = StoryProject.new()
	proj.project_name = EvaJsonUtil.get_str(data, "project_name", "Untitled Story")

	var raw_actors: Array[Dictionary] = EvaJsonUtil.get_dict_array(data, "actors")
	for ad: Dictionary in raw_actors:
		proj.actors.append(ActorDef.from_dict(ad))

	var raw_vars: Array[Dictionary] = EvaJsonUtil.get_dict_array(data, "variables")
	for vd: Dictionary in raw_vars:
		proj.variables.append(VarDef.from_dict(vd))

	var raw_cmds: Array[Dictionary] = EvaJsonUtil.get_dict_array(data, "commands")
	for cd: Dictionary in raw_cmds:
		proj.commands.append(CommandDef.from_dict(cd))

	var raw_eps: Array[Dictionary] = EvaJsonUtil.get_dict_array(data, "episodes")
	for ed: Dictionary in raw_eps:
		proj.episodes.append(EpisodeDef.from_dict(ed))

	proj.languages = parse_languages(data)
	if proj.languages.is_empty():
		proj._migrate_v1_languages()
	else:
		proj.source_language = EvaLanguage.normalize_code(
			EvaJsonUtil.get_str(data, "source_language", "")
		)
		if not proj.has_language(proj.source_language):
			proj.source_language = proj.languages[0].code

	var editor_block: Dictionary = EvaJsonUtil.get_dict(data, "editor")
	proj.editor_scenario_language = proj.resolve_active_language(
		EvaJsonUtil.get_str(editor_block, "scenario_language", "")
	)
	proj.bind_languages()
	return proj


## Valid entries of `languages[]`: normalised, unique case-insensitively, at most 16.
static func parse_languages(data: Dictionary) -> Array[EvaLanguage]:
	var out: Array[EvaLanguage] = []
	var seen: Dictionary[String, bool] = { }
	for item: Dictionary in EvaJsonUtil.get_dict_array(data, "languages"):
		var code: String = EvaLanguage.normalize_code(EvaJsonUtil.get_str(item, "code", ""))
		if not EvaLanguage.is_valid_code(code) or seen.has(code.to_lower()):
			continue
		seen[code.to_lower()] = true
		out.append(EvaLanguage.create(code, EvaJsonUtil.get_str(item, "label", "")))
		if out.size() >= EvaLanguage.MAX_LANGUAGES:
			break
	return out


## §15.18.2: a 0.3.x project gets `[ru, en]`; the source is `en` only if there are no RU line
## texts and at least one EN line text. Texts were already converted by `NodeDef.from_dict`;
## names set from the legacy keys are unbound and move to the source in `bind_languages`.
func _migrate_v1_languages() -> void:
	var ru_count: int = 0
	var en_count: int = 0
	for ep: EpisodeDef in episodes:
		for nd: NodeDef in ep.nodes:
			if nd.node_type == NodeDef.TYPE_SPEECH:
				ru_count += 0 if nd.get_own_text("ru").is_empty() else 1
				en_count += 0 if nd.get_own_text("en").is_empty() else 1
			elif nd.node_type == NodeDef.TYPE_CHOICE:
				for i: int in range(nd.choices.size()):
					ru_count += 0 if nd.get_choice_own_text(i, "ru").is_empty() else 1
					en_count += 0 if nd.get_choice_own_text(i, "en").is_empty() else 1
	source_language = "en" if ru_count == 0 and en_count > 0 else "ru"
	var other: String = "en" if source_language == "ru" else "ru"
	languages = [EvaLanguage.create(source_language, EvaLanguage.autonym(source_language))]
	languages.append(EvaLanguage.create(other, EvaLanguage.autonym(other)))
	migrated_from_v1 = true


## Normalises a language code typed or stored outside a project (no list check).
static func normalize_scenario_language(code: String) -> String:
	var clean: String = EvaLanguage.normalize_code(code)
	return clean if EvaLanguage.is_valid_code(clean) else DEFAULT_SCENARIO_LANGUAGE


static func from_json_string(json_text: String) -> StoryProject:
	var parser: JSON = JSON.new()
	var err: Error = parser.parse(json_text)
	if err != OK:
		return null
	if typeof(parser.data) != TYPE_DICTIONARY:
		return null
	var root: Dictionary = parser.data
	return from_dict(root)


## Writes the project. If the file on disk is still in the 0.3 format (no valid `languages`),
## its bytes are first copied to `<path>.v1.bak` unless that backup exists
## (`last_save_backup_path` reports it).
func save_to_file(path: String) -> Error:
	last_save_backup_path = ""
	var backup_err: Error = _backup_v1_file(path)
	if backup_err != OK:
		return backup_err
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var ok: bool = file.store_string(to_json_string())
	file.close()
	if ok:
		migrated_from_v1 = false
	return OK if ok else ERR_FILE_CANT_WRITE


func _backup_v1_file(path: String) -> Error:
	if not FileAccess.file_exists(path):
		return OK
	var backup: String = path + ".v1.bak"
	if FileAccess.file_exists(backup):
		return OK
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var parser: JSON = JSON.new()
	if parser.parse(bytes.get_string_from_utf8()) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return OK
	var root: Dictionary = parser.data
	if not parse_languages(root).is_empty():
		return OK
	var out: FileAccess = FileAccess.open(backup, FileAccess.WRITE)
	if out == null:
		return FileAccess.get_open_error()
	var ok: bool = out.store_buffer(bytes)
	out.close()
	if not ok:
		return ERR_FILE_CANT_WRITE
	last_save_backup_path = backup
	return OK


static func load_from_file(path: String) -> StoryProject:
	if not FileAccess.file_exists(path):
		return null
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var text: String = file.get_as_text()
	file.close()
	return from_json_string(text)
