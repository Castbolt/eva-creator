class_name EvaVoicePackImporter
extends RefCounted

const EXPECTED_SCHEMA_VERSION: int = 1
const EXPECTED_SAMPLE_RATE_HZ: int = 48000
const EXPECTED_CHANNELS: int = 1
const EXPECTED_BITS_PER_SAMPLE: int = 16


static func is_safe_audio_zip_path(rel_path: String) -> bool:
	if rel_path.is_empty():
		return false
	if rel_path.contains("\\") or rel_path.contains(":"):
		return false
	if rel_path.begins_with("/") or not rel_path.begins_with("audio/"):
		return false
	if not rel_path.to_lower().ends_with(".wav"):
		return false
	var segments: PackedStringArray = rel_path.split("/")
	if segments.size() < 2:
		return false
	for seg: String in segments:
		if seg.is_empty() or seg == "." or seg == "..":
			return false
	return true


static func sha256_hex(bytes: PackedByteArray) -> String:
	var ctx: HashingContext = HashingContext.new()
	var err_start: Error = ctx.start(HashingContext.HASH_SHA256)
	if err_start != OK:
		return ""
	if not bytes.is_empty():
		var err_upd: Error = ctx.update(bytes)
		if err_upd != OK:
			return ""
	var digest: PackedByteArray = ctx.finish()
	return digest.hex_encode()


static func import_voice_pack(
	zip_path: String,
	project: StoryProject,
	extract_dir: String,
) -> Dictionary:
	if project == null:
		return { "ok": false, "error": "Project is null." }
	var abs_zip: String = ProjectSettings.globalize_path(zip_path)
	if not FileAccess.file_exists(abs_zip):
		return { "ok": false, "error": "Voice pack ZIP not found: %s" % abs_zip }

	var reader: ZIPReader = ZIPReader.new()
	var open_err: Error = reader.open(abs_zip)
	if open_err != OK:
		return { "ok": false, "error": "Failed to open ZIP archive (err=%d)." % open_err }

	var manifest_name: String = "manifest.json"
	if not reader.file_exists(manifest_name):
		var _c0: Error = reader.close()
		return { "ok": false, "error": "ZIP archive is missing manifest.json." }

	var manifest_bytes: PackedByteArray = reader.read_file(manifest_name)
	var manifest: Dictionary = _parse_json_dict(manifest_bytes)
	if manifest.is_empty():
		var _c1: Error = reader.close()
		return { "ok": false, "error": "manifest.json is not a valid JSON object." }

	if EvaJsonUtil.get_int(manifest, "schema_version", 0) != EXPECTED_SCHEMA_VERSION:
		var _c2: Error = reader.close()
		return { "ok": false, "error": "Unsupported manifest schema_version (expected 1)." }

	var fmt: Dictionary = EvaJsonUtil.get_dict(manifest, "audio_format")
	if (
		EvaJsonUtil.get_str(fmt, "container", "") != "wav"
		or EvaJsonUtil.get_str(fmt, "encoding", "") != "pcm_s16le"
		or EvaJsonUtil.get_int(fmt, "sample_rate_hz", 0) != EXPECTED_SAMPLE_RATE_HZ
		or EvaJsonUtil.get_int(fmt, "channels", 0) != EXPECTED_CHANNELS
	):
		var _c3: Error = reader.close()
		return {
			"ok": false,
			"error": "Unsupported audio_format in manifest (expected wav/pcm_s16le/48000/1).",
		}

	var job_meta_by_id: Dictionary = { }
	var job_locale: String = ""
	if reader.file_exists("job.json"):
		var job_dict: Dictionary = _parse_json_dict(reader.read_file("job.json"))
		job_locale = EvaJsonUtil.get_str(job_dict, "locale", "").strip_edges()
		var job_assets: Array[Dictionary] = EvaJsonUtil.get_dict_array(job_dict, "assets")
		for ja: Dictionary in job_assets:
			var jid: String = EvaJsonUtil.get_str(ja, "id", "").strip_edges()
			if not jid.is_empty():
				job_meta_by_id[jid] = {
					"eva_episode_id": EvaJsonUtil.get_str(ja, "eva_episode_id", "").strip_edges(),
					"eva_node_id": EvaJsonUtil.get_str(ja, "eva_node_id", "").strip_edges(),
				}

	var locale_key: String = EvaJsonUtil.get_str(manifest, "locale", "").strip_edges()
	if locale_key.is_empty():
		locale_key = job_locale if not job_locale.is_empty() else "default"

	var assets: Array[Dictionary] = EvaJsonUtil.get_dict_array(manifest, "assets")
	if assets.is_empty():
		var _c4: Error = reader.close()
		return { "ok": false, "error": "manifest.json contains no assets." }

	# Phase 1: Full atomic verification in memory (zero disk writes until all assets pass)
	var verified_entries: Array[Dictionary] = []
	var verified_buffers: Array[PackedByteArray] = []
	var seen_paths: Dictionary[String, bool] = { }

	for item: Dictionary in assets:
		var aid: String = EvaJsonUtil.get_str(item, "id", "").strip_edges()
		var rel_path: String = EvaJsonUtil.get_str(item, "path", "").strip_edges()
		var expected_size: int = EvaJsonUtil.get_int(item, "byte_size", -1)
		var expected_sha: String = EvaJsonUtil.get_str(item, "sha256", "").strip_edges().to_lower()

		if aid.is_empty():
			var _ce1: Error = reader.close()
			return { "ok": false, "error": "Manifest asset entry is missing 'id'." }
		if not is_safe_audio_zip_path(rel_path):
			var _ce2: Error = reader.close()
			return {
				"ok": false,
				"error": "Unsafe asset path in manifest (must stay under audio/*.wav): '%s'."
				% rel_path,
			}
		var low_path: String = rel_path.to_lower()
		if seen_paths.has(low_path):
			var _ce3: Error = reader.close()
			return { "ok": false, "error": "Duplicate asset path in manifest: '%s'." % rel_path }
		seen_paths[low_path] = true

		if not reader.file_exists(rel_path):
			var _ce4: Error = reader.close()
			return { "ok": false, "error": "Asset file missing from ZIP: '%s'." % rel_path }

		var wav_bytes: PackedByteArray = reader.read_file(rel_path)
		if expected_size < 0 or wav_bytes.size() != expected_size:
			var _ce5: Error = reader.close()
			return {
				"ok": false,
				"error": "Size mismatch for '%s' (expected %d, got %d)."
				% [rel_path, expected_size, wav_bytes.size()],
			}

		var actual_sha: String = sha256_hex(wav_bytes)
		if expected_sha.is_empty() or actual_sha != expected_sha:
			var _ce6: Error = reader.close()
			return {
				"ok": false,
				"error": "SHA-256 mismatch for '%s' (expected %s, got %s)."
				% [rel_path, expected_sha, actual_sha],
			}

		var wav_info: Dictionary = EvaWavLoader.parse_wav_header(wav_bytes)
		if not EvaJsonUtil.get_bool(wav_info, "ok", false):
			var _ce7: Error = reader.close()
			return {
				"ok": false,
				"error": "Invalid WAV header for '%s': %s"
				% [rel_path, EvaJsonUtil.get_str(wav_info, "error", "unknown")],
			}
		if (
			EvaJsonUtil.get_int(wav_info, "audio_format", 0) != 1
			or EvaJsonUtil.get_int(wav_info, "channels", 0) != EXPECTED_CHANNELS
			or EvaJsonUtil.get_int(wav_info, "sample_rate", 0) != EXPECTED_SAMPLE_RATE_HZ
			or EvaJsonUtil.get_int(wav_info, "bits_per_sample", 0) != EXPECTED_BITS_PER_SAMPLE
			or EvaJsonUtil.get_int(wav_info, "data_size", 0) <= 0
		):
			var _ce8: Error = reader.close()
			return {
				"ok": false,
				"error": "WAV format mismatch for '%s' (expected 16-bit 48000 Hz mono PCM)."
				% rel_path,
			}

		var eva_ep_id: String = EvaJsonUtil.get_str(item, "eva_episode_id", "").strip_edges()
		var eva_node_id: String = EvaJsonUtil.get_str(item, "eva_node_id", "").strip_edges()
		if eva_node_id.is_empty() and job_meta_by_id.has(aid):
			var jmeta: Dictionary = EvaJsonUtil.get_dict(job_meta_by_id, aid)
			eva_ep_id = EvaJsonUtil.get_str(jmeta, "eva_episode_id", "")
			eva_node_id = EvaJsonUtil.get_str(jmeta, "eva_node_id", "")

		verified_entries.append(
			{
				"id": aid,
				"rel_path": rel_path,
				"eva_episode_id": eva_ep_id,
				"eva_node_id": eva_node_id,
			}
		)
		verified_buffers.append(wav_bytes)

	var _close_ok: Error = reader.close()

	# Phase 2: Extract verified WAV files and bind SPEECH nodes
	var abs_extract: String = ProjectSettings.globalize_path(extract_dir)
	var mk_root_err: Error = DirAccess.make_dir_recursive_absolute(abs_extract)
	if mk_root_err != OK:
		return { "ok": false, "error": "Failed to create extraction directory: %s" % abs_extract }

	var written_files: Array[String] = []
	var bound_count: int = 0
	var unmatched_ids: Array[String] = []

	for i: int in range(verified_entries.size()):
		var entry: Dictionary = verified_entries[i]
		var wav_data: PackedByteArray = verified_buffers[i]
		var rel_path: String = EvaJsonUtil.get_str(entry, "rel_path", "")
		var dest_path: String = abs_extract.path_join(rel_path)
		var dest_parent: String = dest_path.get_base_dir()
		var mk_sub: Error = DirAccess.make_dir_recursive_absolute(dest_parent)
		if mk_sub != OK:
			return { "ok": false, "error": "Failed to create directory: %s" % dest_parent }

		var out_file: FileAccess = FileAccess.open(dest_path, FileAccess.WRITE)
		if out_file == null:
			return { "ok": false, "error": "Failed to write extracted WAV: %s" % dest_path }
		var ok_write: bool = out_file.store_buffer(wav_data)
		out_file.close()
		if not ok_write:
			return {
				"ok": false,
				"error": "Failed to write bytes to extracted WAV: %s" % dest_path,
			}
		written_files.append(dest_path)

		var target_node: NodeDef = _resolve_speech_node(
			project,
			EvaJsonUtil.get_str(entry, "eva_episode_id", ""),
			EvaJsonUtil.get_str(entry, "eva_node_id", ""),
			EvaJsonUtil.get_str(entry, "id", ""),
		)
		if target_node != null:
			target_node.voice_clips[locale_key] = dest_path
			bound_count += 1
		else:
			unmatched_ids.append(EvaJsonUtil.get_str(entry, "id", ""))

	return {
		"ok": true,
		"error": "",
		"locale": locale_key,
		"extract_dir": abs_extract,
		"extracted_count": written_files.size(),
		"bound_count": bound_count,
		"unmatched_ids": unmatched_ids,
		"files": written_files,
	}


static func _parse_json_dict(bytes: PackedByteArray) -> Dictionary:
	if bytes.is_empty():
		return { }
	var text: String = bytes.get_string_from_utf8()
	if not text.is_empty() and text.unicode_at(0) == 0xFEFF:
		text = text.substr(1)
	var parser: JSON = JSON.new()
	if parser.parse(text) != OK:
		return { }
	if typeof(parser.data) != TYPE_DICTIONARY:
		return { }
	var out: Dictionary = parser.data
	return out


static func _resolve_speech_node(
	project: StoryProject,
	eva_episode_id: String,
	eva_node_id: String,
	asset_id: String,
) -> NodeDef:
	if not eva_episode_id.is_empty() and not eva_node_id.is_empty():
		var ep: EpisodeDef = project.get_episode(eva_episode_id)
		if ep != null:
			var nd: NodeDef = ep.get_node_by_id(eva_node_id)
			if nd != null and nd.node_type == NodeDef.TYPE_SPEECH:
				return nd

	var lookup_id: String = eva_node_id if not eva_node_id.is_empty() else asset_id
	if lookup_id.is_empty():
		return null
	for ep: EpisodeDef in project.episodes:
		var nd: NodeDef = ep.get_node_by_id(lookup_id)
		if nd != null and nd.node_type == NodeDef.TYPE_SPEECH:
			return nd
	return null
