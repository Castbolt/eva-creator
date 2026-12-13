class_name EvaVoiceJobExporter
extends RefCounted

const CONTRACT_SCHEMA_VERSION: int = 1
const MAX_ASSETS: int = 500
const MAX_JSON_BYTES: int = 2097152
const MAX_ID_LENGTH: int = 100
const EXPECTED_SAMPLE_RATE_HZ: int = 48000
const EXPECTED_CHANNELS: int = 1

const WINDOWS_RESERVED_NAMES: PackedStringArray = [
	"CON",
	"PRN",
	"AUX",
	"NUL",
	"COM1",
	"COM2",
	"COM3",
	"COM4",
	"COM5",
	"COM6",
	"COM7",
	"COM8",
	"COM9",
	"LPT1",
	"LPT2",
	"LPT3",
	"LPT4",
	"LPT5",
	"LPT6",
	"LPT7",
	"LPT8",
	"LPT9",
]


static func is_valid_contract_id(raw_id: String) -> bool:
	if raw_id.is_empty() or raw_id.length() > MAX_ID_LENGTH:
		return false
	for i: int in range(raw_id.length()):
		var code: int = raw_id.unicode_at(i)
		var is_upper: bool = code >= 65 and code <= 90
		var is_lower: bool = code >= 97 and code <= 122
		var is_digit: bool = code >= 48 and code <= 57
		var is_sep: bool = code == 95 or code == 45
		if not (is_upper or is_lower or is_digit or is_sep):
			return false
	return true


static func is_windows_reserved_name(raw_id: String) -> bool:
	return WINDOWS_RESERVED_NAMES.has(raw_id.to_upper())


static func is_safe_asset_id(raw_id: String) -> bool:
	return is_valid_contract_id(raw_id) and not is_windows_reserved_name(raw_id)


static func sanitize_contract_id(raw: String, fallback: String = "eva_item") -> String:
	var chars: PackedStringArray = PackedStringArray()
	for i: int in range(raw.length()):
		var code: int = raw.unicode_at(i)
		var is_upper: bool = code >= 65 and code <= 90
		var is_lower: bool = code >= 97 and code <= 122
		var is_digit: bool = code >= 48 and code <= 57
		var is_sep: bool = code == 95 or code == 45
		if is_upper or is_lower or is_digit or is_sep:
			var _a: bool = chars.append(raw[i])
		else:
			if chars.is_empty() or chars[chars.size() - 1] != "_":
				var _b: bool = chars.append("_")
	var clean: String = "".join(chars).strip_edges()
	while clean.begins_with("_"):
		clean = clean.substr(1)
	while clean.ends_with("_"):
		clean = clean.substr(0, clean.length() - 1)
	if clean.is_empty():
		clean = fallback
	if clean.length() > MAX_ID_LENGTH:
		clean = clean.substr(0, MAX_ID_LENGTH)
	if is_windows_reserved_name(clean):
		clean = "clip_" + clean
		if clean.length() > MAX_ID_LENGTH:
			clean = clean.substr(0, MAX_ID_LENGTH)
	return clean


## Resolves the project language code and TTS locale from `options` (`language` and/or `locale`).
static func _resolve_language_and_locale(project: StoryProject, options: Dictionary) -> Dictionary:
	var raw_lang: String = EvaJsonUtil.get_str(options, "language", "").strip_edges()
	var raw_locale: String = EvaJsonUtil.get_str(options, "locale", "").strip_edges()
	var lang: String = ""
	if not raw_lang.is_empty():
		lang = (
			project.resolve_active_language(raw_lang)
			if not project.languages.is_empty()
			else EvaLanguage.normalize_code(raw_lang)
		)
	elif not raw_locale.is_empty():
		var norm_loc: String = EvaLanguage.normalize_code(raw_locale)
		if project.has_language(norm_loc):
			lang = norm_loc
		else:
			var prefix: String = norm_loc.split("-")[0]
			if project.has_language(prefix):
				lang = prefix
			elif not project.source_language.is_empty():
				lang = project.source_language
			else:
				lang = prefix if not prefix.is_empty() else "ru"
	else:
		lang = (
			project.resolve_active_language(project.editor_scenario_language)
			if not project.languages.is_empty()
			else "ru"
		)

	var locale: String = raw_locale if not raw_locale.is_empty() else EvaLanguage.voice_locale(lang)
	if locale.is_empty():
		locale = "ru-RU"
	return { "language": lang, "locale": locale }


## Counts `Vector2i(fallback_lines, total_lines)` for the given filter and language options.
static func count_fallback_lines(project: StoryProject, options: Dictionary = { }) -> Vector2i:
	if project == null:
		return Vector2i.ZERO
	var episode_filter: String = EvaJsonUtil.get_str(options, "episode_id", "").strip_edges()
	var character_filter: String = EvaJsonUtil.get_str(options, "character", "").strip_edges()
	var resolved_ll: Dictionary = _resolve_language_and_locale(project, options)
	var lang: String = EvaJsonUtil.get_str(resolved_ll, "language", project.source_language)

	var target_episodes: Array[EpisodeDef] = []
	if not episode_filter.is_empty():
		var ep: EpisodeDef = project.get_episode(episode_filter)
		if ep != null:
			target_episodes.append(ep)
	else:
		for ep: EpisodeDef in project.episodes:
			target_episodes.append(ep)

	var fallback_count: int = 0
	var total_count: int = 0
	for ep: EpisodeDef in target_episodes:
		for nd: NodeDef in ep.nodes:
			if nd.node_type != NodeDef.TYPE_SPEECH:
				continue
			if not character_filter.is_empty() and nd.actor_id != character_filter:
				continue
			total_count += 1
			var resolved_text: Dictionary = project.resolve(nd.texts, lang)
			if EvaJsonUtil.get_bool(resolved_text, "fallback", false):
				fallback_count += 1
	return Vector2i(fallback_count, total_count)


static func build_voice_job(project: StoryProject, options: Dictionary = { }) -> Dictionary:
	if project == null:
		return { "ok": false, "error": "Project is null." }

	var episode_filter: String = EvaJsonUtil.get_str(options, "episode_id", "").strip_edges()
	var character_filter: String = EvaJsonUtil.get_str(options, "character", "").strip_edges()
	var resolved_ll: Dictionary = _resolve_language_and_locale(project, options)
	var lang: String = EvaJsonUtil.get_str(resolved_ll, "language", project.source_language)
	var locale: String = EvaJsonUtil.get_str(resolved_ll, "locale", "ru-RU")
	var revision: int = EvaJsonUtil.get_int(options, "revision", 1)
	if revision < 1:
		return { "ok": false, "error": "Revision must be a positive integer (>= 1)." }

	var project_id: String = EvaJsonUtil.get_str(options, "project_id", "").strip_edges()
	if project_id.is_empty():
		project_id = sanitize_contract_id(project.project_name.to_lower(), "eva_project")
	elif not is_safe_asset_id(project_id):
		return {
			"ok": false,
			"error": "Invalid project_id '%s' (must match ^[a-zA-Z0-9_-]{1,100}$ and not be reserved)."
			% project_id,
		}

	var job_id: String = EvaJsonUtil.get_str(options, "job_id", "").strip_edges()
	if job_id.is_empty():
		var parts: PackedStringArray = PackedStringArray([project_id])
		if not episode_filter.is_empty():
			var _p1: bool = parts.append(episode_filter)
		if not character_filter.is_empty():
			var _p2: bool = parts.append(character_filter)
		var _p3: bool = parts.append(locale)
		job_id = sanitize_contract_id("_".join(parts).to_lower(), "voice_job")
	elif not is_safe_asset_id(job_id):
		return {
			"ok": false,
			"error": "Invalid job_id '%s' (must match ^[a-zA-Z0-9_-]{1,100}$ and not be reserved)."
			% job_id,
		}

	var target_episodes: Array[EpisodeDef] = []
	if not episode_filter.is_empty():
		var ep: EpisodeDef = project.get_episode(episode_filter)
		if ep == null:
			return { "ok": false, "error": "Episode not found: %s" % episode_filter }
		target_episodes.append(ep)
	else:
		for ep: EpisodeDef in project.episodes:
			target_episodes.append(ep)

	var multi_episode: bool = target_episodes.size() > 1
	var seen_lower_ids: Dictionary[String, bool] = { }
	var assets: Array[Dictionary] = []
	var fallback_count: int = 0

	for ep: EpisodeDef in target_episodes:
		var ep_title_resolved: Dictionary = project.resolve(ep.titles, lang)
		var ep_title: String = EvaJsonUtil.get_str(ep_title_resolved, "text", "").strip_edges()
		if ep_title.is_empty():
			ep_title = ep.title if not ep.title.is_empty() else ep.id
		for nd: NodeDef in ep.nodes:
			if nd.node_type != NodeDef.TYPE_SPEECH:
				continue
			if not character_filter.is_empty() and nd.actor_id != character_filter:
				continue

			var raw_base: String = ("%s__%s" % [ep.id, nd.id]) if multi_episode else nd.id
			var asset_id: String = _make_unique_safe_asset_id(raw_base, seen_lower_ids)
			seen_lower_ids[asset_id.to_lower()] = true

			var actor_name: String = nd.actor_id
			var actor_def: ActorDef = project.get_actor(nd.actor_id)
			if actor_def != null:
				var actor_resolved: Dictionary = project.resolve(actor_def.display_names, lang)
				var resolved_name: String = EvaJsonUtil \
						.get_str(actor_resolved, "text", "") \
						.strip_edges()
				if not resolved_name.is_empty():
					actor_name = resolved_name
				elif not actor_def.display_name.is_empty():
					actor_name = actor_def.display_name
			if actor_name.is_empty():
				actor_name = "speaker"

			var description: String = "%s / %s (%s)" % [ep_title, actor_name, nd.id]
			var text_resolved: Dictionary = project.resolve(nd.texts, lang)
			var is_fallback: bool = EvaJsonUtil.get_bool(text_resolved, "fallback", false)
			var final_text: String = EvaJsonUtil.get_str(text_resolved, "text", "").strip_edges()
			if is_fallback:
				fallback_count += 1
			if final_text.is_empty():
				final_text = nd.id

			var dir_parts: Array[String] = []
			if not nd.emotion.strip_edges().is_empty():
				dir_parts.append("emotion: %s" % nd.emotion.strip_edges())
			if not nd.notes.strip_edges().is_empty():
				dir_parts.append(nd.notes.strip_edges())
			var direction: String = "; ".join(PackedStringArray(dir_parts))

			var asset_entry: Dictionary = {
				"id": asset_id,
				"filename": "%s.wav" % asset_id,
				"description": description,
				"text": final_text,
				"required": true,
				"eva_episode_id": ep.id,
				"eva_node_id": nd.id,
			}
			if not direction.is_empty():
				asset_entry["direction"] = direction
			assets.append(asset_entry)

	if assets.is_empty():
		return { "ok": false, "error": "No SPEECH nodes matched the export criteria." }
	if assets.size() > MAX_ASSETS:
		return {
			"ok": false,
			"error": "Voice job exceeds maximum limit of %d assets (got %d)."
			% [MAX_ASSETS, assets.size()],
		}

	var title: String = EvaJsonUtil.get_str(options, "title", "").strip_edges()
	if title.is_empty():
		title = project.project_name.strip_edges()
		if title.is_empty():
			title = "Eva Creator Voice Job"
		if not character_filter.is_empty():
			title = "%s (%s)" % [title, character_filter]

	var job: Dictionary = {
		"schema_version": CONTRACT_SCHEMA_VERSION,
		"job_id": job_id,
		"project_id": project_id,
		"revision": revision,
		"title": title,
		"locale": locale,
		"audio_format": {
			"container": "wav",
			"encoding": "pcm_s16le",
			"sample_rate_hz": EXPECTED_SAMPLE_RATE_HZ,
			"channels": EXPECTED_CHANNELS,
		},
		"assets": assets,
	}
	if not character_filter.is_empty():
		job["character"] = character_filter

	var validation: Dictionary = validate_voice_job_dict(job)
	if not EvaJsonUtil.get_bool(validation, "ok", false):
		return validation

	var json_text: String = JSON.stringify(job, "  ", true) + "\n"
	var byte_size: int = json_text.to_utf8_buffer().size()
	if byte_size > MAX_JSON_BYTES:
		return {
			"ok": false,
			"error": "Serialized voice_job.json exceeds 2 MiB limit (%d bytes)." % byte_size,
		}

	return {
		"ok": true,
		"error": "",
		"job": job,
		"json_text": json_text,
		"asset_count": assets.size(),
		"fallback_count": fallback_count,
		"language": lang,
		"byte_size": byte_size,
	}


static func validate_voice_job_dict(job: Dictionary) -> Dictionary:
	if EvaJsonUtil.get_int(job, "schema_version", 0) != CONTRACT_SCHEMA_VERSION:
		return { "ok": false, "error": "Unsupported voice_job schema_version (expected 1)." }

	var job_id: String = EvaJsonUtil.get_str(job, "job_id", "")
	if not is_safe_asset_id(job_id):
		return { "ok": false, "error": "Invalid or reserved job_id: '%s'." % job_id }

	var project_id: String = EvaJsonUtil.get_str(job, "project_id", "")
	if not is_safe_asset_id(project_id):
		return { "ok": false, "error": "Invalid or reserved project_id: '%s'." % project_id }

	if EvaJsonUtil.get_int(job, "revision", 0) < 1:
		return { "ok": false, "error": "revision must be >= 1." }

	if EvaJsonUtil.get_str(job, "title", "").strip_edges().is_empty():
		return { "ok": false, "error": "title must be non-empty." }

	var fmt: Dictionary = EvaJsonUtil.get_dict(job, "audio_format")
	if (
		EvaJsonUtil.get_str(fmt, "container", "") != "wav"
		or EvaJsonUtil.get_str(fmt, "encoding", "") != "pcm_s16le"
		or EvaJsonUtil.get_int(fmt, "sample_rate_hz", 0) != EXPECTED_SAMPLE_RATE_HZ
		or EvaJsonUtil.get_int(fmt, "channels", 0) != EXPECTED_CHANNELS
	):
		return {
			"ok": false,
			"error": "audio_format must be wav / pcm_s16le / 48000 Hz / 1 channel.",
		}

	var assets: Array[Dictionary] = EvaJsonUtil.get_dict_array(job, "assets")
	if assets.is_empty():
		return { "ok": false, "error": "assets array must not be empty." }
	if assets.size() > MAX_ASSETS:
		return { "ok": false, "error": "assets array exceeds maximum of %d items." % MAX_ASSETS }

	var seen_lower: Dictionary[String, bool] = { }
	for item: Dictionary in assets:
		var aid: String = EvaJsonUtil.get_str(item, "id", "")
		if not is_valid_contract_id(aid):
			return { "ok": false, "error": "Invalid asset id: '%s'." % aid }
		if is_windows_reserved_name(aid):
			return {
				"ok": false,
				"error": "Asset id '%s' is a reserved Windows device name." % aid,
			}
		var low: String = aid.to_lower()
		if seen_lower.has(low):
			return { "ok": false, "error": "Case-insensitive asset id collision: '%s'." % aid }
		seen_lower[low] = true

		var fname: String = EvaJsonUtil.get_str(item, "filename", "")
		if fname != "%s.wav" % aid:
			return {
				"ok": false,
				"error": "Asset filename '%s' does not match '%s.wav'." % [fname, aid],
			}
		if EvaJsonUtil.get_str(item, "description", "").strip_edges().is_empty():
			return { "ok": false, "error": "Asset '%s' has empty description." % aid }
		if EvaJsonUtil.get_str(item, "text", "").strip_edges().is_empty():
			return { "ok": false, "error": "Asset '%s' has empty text." % aid }

	var serialized: String = JSON.stringify(job, "  ", true) + "\n"
	if serialized.to_utf8_buffer().size() > MAX_JSON_BYTES:
		return { "ok": false, "error": "voice_job.json exceeds 2 MiB size limit." }

	return { "ok": true, "error": "" }


static func export_to_file(
	project: StoryProject,
	output_path: String,
	options: Dictionary = { },
) -> Dictionary:
	var built: Dictionary = build_voice_job(project, options)
	if not EvaJsonUtil.get_bool(built, "ok", false):
		return built

	var abs_path: String = ProjectSettings.globalize_path(output_path)
	var parent_dir: String = abs_path.get_base_dir()
	if not parent_dir.is_empty():
		var mk_err: Error = DirAccess.make_dir_recursive_absolute(parent_dir)
		if mk_err != OK:
			return { "ok": false, "error": "Failed to create directory: %s" % parent_dir }

	var file: FileAccess = FileAccess.open(abs_path, FileAccess.WRITE)
	if file == null:
		return {
			"ok": false,
			"error": "Failed to open output file '%s' (err=%d)."
			% [abs_path, FileAccess.get_open_error()],
		}
	var json_text: String = EvaJsonUtil.get_str(built, "json_text", "")
	var ok_write: bool = file.store_string(json_text)
	file.close()
	if not ok_write:
		return { "ok": false, "error": "Failed to write voice_job.json: %s" % abs_path }

	return {
		"ok": true,
		"error": "",
		"path": abs_path,
		"asset_count": EvaJsonUtil.get_int(built, "asset_count", 0),
		"fallback_count": EvaJsonUtil.get_int(built, "fallback_count", 0),
		"language": EvaJsonUtil.get_str(built, "language", ""),
		"byte_size": EvaJsonUtil.get_int(built, "byte_size", 0),
		"job": EvaJsonUtil.get_dict(built, "job"),
	}


static func _make_unique_safe_asset_id(
	raw_base: String,
	seen_lower_ids: Dictionary[String, bool],
) -> String:
	var base: String = sanitize_contract_id(raw_base, "clip")
	if not seen_lower_ids.has(base.to_lower()):
		return base
	var suffix: int = 2
	while suffix < 10000:
		var suffix_str: String = "_%d" % suffix
		var trimmed_base: String = base
		if trimmed_base.length() + suffix_str.length() > MAX_ID_LENGTH:
			trimmed_base = trimmed_base.substr(0, MAX_ID_LENGTH - suffix_str.length())
		var candidate: String = trimmed_base + suffix_str
		if not is_windows_reserved_name(candidate) and not seen_lower_ids.has(candidate.to_lower()):
			return candidate
		suffix += 1
	return "clip_%d" % (seen_lower_ids.size() + 1)
