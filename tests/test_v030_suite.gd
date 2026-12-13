extends SceneTree

const DEMO_JSON_PATH: String = "res://samples/demo_story.story.json"
const TEMP_ROOT: String = "user://eva_v030_test_tmp"

var _editor: EditorMain = null
var _phase: int = 0
var _tween_wait: float = 0.0
var _mcp_test_port: int = 0
var _passed: int = 0
var _failures: Array[String] = []


func _initialize() -> void:
	var packed: PackedScene = ResourceLoader.load("res://scenes/editor_main.tscn") as PackedScene
	if packed == null:
		printerr("V030 SUITE FAILED: could not load res://scenes/editor_main.tscn")
		quit(1)
		return
	_editor = packed.instantiate() as EditorMain
	if _editor == null:
		printerr("V030 SUITE FAILED: root is not EditorMain")
		quit(1)
		return
	root.add_child(_editor)


func _process(delta: float) -> bool:
	if _phase == 0:
		if _editor == null or not _editor.is_node_ready():
			return false
		_run_all_tests()
		_start_tween_race_case_a()
		_tween_wait = 0.42
		_phase = 10
		return false
	if _phase == 10:
		_tween_wait -= delta
		if _tween_wait > 0.0:
			return false
		_verify_tween_race_case_a_and_start_b()
		_tween_wait = 0.52
		_phase = 11
		return false
	if _phase == 11:
		_tween_wait -= delta
		if _tween_wait > 0.0:
			return false
		_verify_tween_race_case_b_and_start_c()
		_tween_wait = 0.52
		_phase = 12
		return false
	if _phase == 12:
		_tween_wait -= delta
		if _tween_wait > 0.0:
			return false
		_verify_tween_race_case_c_and_cross_episode()
		_editor.stop_mcp_server()
		_expect(not _editor.is_mcp_running(), "MCP: stopped cleanly")
		_editor.queue_free()
		_editor = null
		_phase = 1
		return false
	if _phase == 1:
		_phase = 2
		return false

	_remove_dir_recursive(ProjectSettings.globalize_path(TEMP_ROOT))
	if _failures.is_empty():
		print("V030 SUITE PASSED: %d checks OK, 0 failures." % _passed)
		quit(0)
	else:
		printerr("V030 SUITE FAILED: %d passed, %d failed:" % [_passed, _failures.size()])
		for msg: String in _failures:
			printerr("  - %s" % msg)
		quit(1)
	return true


func _expect(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(label)


func _run_all_tests() -> void:
	_remove_dir_recursive(ProjectSettings.globalize_path(TEMP_ROOT))
	var _mk: Error = DirAccess.make_dir_recursive_absolute(
		ProjectSettings.globalize_path(TEMP_ROOT)
	)
	_test_undo_redo()
	_test_csv_robustness()
	_test_voice_pipeline()
	_test_mcp_http_and_choreography()


func _test_undo_redo() -> void:
	# 1. Pure EvaProjectHistory tests
	var hist: EvaProjectHistory = EvaProjectHistory.new(4)
	hist.reset(
		{
			"project": { "step": 0 },
			"active_episode_id": "ep1",
			"selected_node_id": "",
			"label": "Init",
		}
	)
	_expect(not hist.can_undo(), "History: cannot undo right after reset")
	_expect(not hist.can_redo(), "History: cannot redo right after reset")

	for step: int in range(1, 7):
		hist.push(
			{
				"project": { "step": step },
				"active_episode_id": "ep1",
				"selected_node_id": "n_%d" % step,
				"label": "Step %d" % step,
			}
		)
	_expect(hist.get_size() == 4, "History: enforces max_depth == 4 (got %d)" % hist.get_size())
	_expect(hist.can_undo(), "History: can_undo after pushes")
	_expect(hist.get_undo_label() == "Step 6", "History: undo label is 'Step 6'")

	var u1: Dictionary = hist.undo()
	_expect(
		EvaJsonUtil.get_int(EvaJsonUtil.get_dict(u1, "project"), "step", -1) == 5,
		"History: undo returns step 5",
	)
	_expect(
		hist.can_redo() and hist.get_redo_label() == "Step 6",
		"History: redo label is 'Step 6'",
	)

	# Mutating returned snapshot must not alias internal storage
	var u1_proj: Dictionary = EvaJsonUtil.get_dict(u1, "project")
	u1_proj["step"] = 999
	var r1: Dictionary = hist.redo()
	_expect(
		EvaJsonUtil.get_int(EvaJsonUtil.get_dict(r1, "project"), "step", -1) == 6,
		"History: redo returns step 6",
	)
	var u2: Dictionary = hist.undo()
	_expect(
		EvaJsonUtil.get_int(EvaJsonUtil.get_dict(u2, "project"), "step", -1) == 5,
		"History: deep clone prevented mutation aliasing",
	)

	# Pushing after undo truncates redo branch
	hist.push(
		{
			"project": { "step": 42 },
			"active_episode_id": "ep1",
			"selected_node_id": "n_42",
			"label": "Branch",
		}
	)
	_expect(not hist.can_redo(), "History: push after undo clears redo tail")

	# 2. EditorMain integration
	var starter: StoryProject = StoryProject.create_starter("UndoEditorTest")
	_editor.load_project(starter, "")
	_expect(not _editor.can_undo(), "Editor Undo: disabled right after load_project")
	var initial_count: int = _editor.get_project().episodes[0].nodes.size()
	var ep: EpisodeDef = _editor.get_project().episodes[0]
	var added: NodeDef = NodeDef.create("manual_sp", NodeDef.TYPE_SPEECH, Vector2(400.0, 300.0))
	added.actor_id = "narrator"
	added.text_ru = "Проверка отката"
	ep.nodes.append(added)
	_editor.push_history_checkpoint("Manual add")
	_expect(_editor.can_undo(), "Editor Undo: enabled after push_history_checkpoint")
	_expect(_editor.undo_last_action(), "Editor Undo: undo_last_action succeeded")
	_expect(
		_editor.get_project().episodes[0].nodes.size() == initial_count,
		"Editor Undo: restored node count (%d)" % initial_count,
	)
	_expect(_editor.can_redo(), "Editor Undo: can_redo enabled after undo")
	_expect(_editor.redo_last_action(), "Editor Undo: redo_last_action succeeded")
	_expect(
		_editor.get_project().episodes[0].has_node("manual_sp"),
		"Editor Undo: redo restored manual_sp node",
	)

	# 3. P2-02: Single Undo reverts episode rename & add/delete episode tracks active_episode_id
	var left: LeftBrowserPanel = _editor.get_left_panel()
	var renamed_ok: bool = left.save_episode_fields("ep_renamed_once", "Переименованный эпизод")
	_expect(
		renamed_ok and _editor.get_active_episode_id() == "ep_renamed_once",
		"P2-02: episode renamed to ep_renamed_once",
	)
	_expect(_editor.undo_last_action(), "P2-02: single undo_last_action succeeded")
	_expect(
		_editor.get_active_episode_id() == "episode_01"
		and _editor.get_project().has_episode("episode_01")
		and not _editor.get_project().has_episode("ep_renamed_once"),
		"P2-02: 1x Undo reverted episode rename cleanly (no duplicate snapshot)",
	)
	_expect(_editor.redo_last_action(), "P2-02: 1x Redo restored ep_renamed_once")
	_expect(
		_editor.get_active_episode_id() == "ep_renamed_once",
		"P2-02: active_episode_id == ep_renamed_once after Redo",
	)

	var added_ep_id: String = left.add_new_episode_from_fields("ep_second", "Second")
	_expect(
		added_ep_id == "ep_second" and _editor.get_active_episode_id() == "ep_second",
		"P2-02: added ep_second and switched active episode",
	)
	_expect(_editor.undo_last_action(), "P2-02: 1x Undo removed added ep_second")
	_expect(
		_editor.get_active_episode_id() == "ep_renamed_once"
		and not _editor.get_project().has_episode("ep_second"),
		"P2-02: Undo after add_episode restored previous active_episode_id",
	)
	_expect(_editor.redo_last_action(), "P2-02: Redo re-added ep_second with active_episode_id")
	_expect(
		_editor.get_active_episode_id() == "ep_second",
		"P2-02: Redo snapshot stored updated active_episode_id == ep_second",
	)


func _test_csv_robustness() -> void:
	# 1. Semicolon delimiter with commas inside quoted fields
	var semi_csv: String = (
		"id;scene;speaker;emotion;condition;ru;en;notes\n"
		+ "s1;intro;narrator;;;\"Привет, мир; тест\";\"Hello, world\";\"Заметка, 1\"\n"
	)
	_expect(EvaCsvUtil.detect_delimiter(semi_csv) == ";", "CSV: auto-detects ';' delimiter")
	var semi_res: Dictionary = CsvEpisodeImporter.import_from_csv_bytes_detailed(
		semi_csv.to_utf8_buffer(),
		"SemiTest",
	)
	_expect(EvaJsonUtil.get_bool(semi_res, "ok", false), "CSV: imports ';' CSV cleanly")
	_expect(EvaJsonUtil.get_str(semi_res, "delimiter", "") == ";", "CSV: reports ';' delimiter")
	_expect(EvaJsonUtil.get_str(semi_res, "encoding", "") == "utf-8", "CSV: reports utf-8 encoding")
	if semi_res.has("project") and semi_res["project"] is StoryProject:
		var sp: StoryProject = semi_res["project"]
		var nd: NodeDef = sp.episodes[0].get_node_by_id("s1")
		_expect(
			nd != null and nd.text_ru == "Привет, мир; тест",
			"CSV: preserves quoted comma and semicolon inside field",
		)

	# 2. Tab delimiter
	var tab_csv: String = (
		"id\tscene\tspeaker\temotion\tcondition\tru\ten\tnotes\n"
		+ "t1\tintro\tnarrator\t\t\tТекст с табуляцией\tTabbed text\t\n"
	)
	_expect(EvaCsvUtil.detect_delimiter(tab_csv) == "\t", "CSV: auto-detects TAB delimiter")
	var tab_res: Dictionary = CsvEpisodeImporter.import_from_csv_bytes_detailed(
		tab_csv.to_utf8_buffer(),
		"TabTest",
	)
	_expect(EvaJsonUtil.get_bool(tab_res, "ok", false), "CSV: imports TAB CSV cleanly")
	_expect(EvaJsonUtil.get_str(tab_res, "delimiter", "") == "\t", "CSV: reports TAB delimiter")

	# 3. UTF-8 with BOM bytes
	var bom_bytes: PackedByteArray = PackedByteArray([0xEF, 0xBB, 0xBF])
	bom_bytes.append_array(semi_csv.to_utf8_buffer())
	var bom_res: Dictionary = CsvEpisodeImporter.import_from_csv_bytes_detailed(
		bom_bytes,
		"BomTest",
	)
	_expect(EvaJsonUtil.get_bool(bom_res, "ok", false), "CSV: imports UTF-8 BOM bytes cleanly")
	_expect(
		EvaJsonUtil.get_str(bom_res, "encoding", "") == "utf-8-bom",
		"CSV: detects utf-8-bom encoding",
	)

	# 4. Windows-1251 (CP1251) raw bytes with Cyrillic + ё/Ё + guillemets + №
	# "Привет, ёлка! «Маяк» №1" in CP1251:
	# П=CF р=F0 и=E8 в=E2 е=E5 т=F2 ,=2C ' '=20 ё=B8 л=EB к=EA а=E0 !=21 ' '=20 «=AB М=CC а=E0 я=FF к=EA »=BB ' '=20 №=B9 1=31
	var cp1251_line: PackedByteArray = PackedByteArray(
		[
			0xCF,
			0xF0,
			0xE8,
			0xE2,
			0xE5,
			0xF2,
			0x2C,
			0x20,
			0xB8,
			0xEB,
			0xEA,
			0xE0,
			0x21,
			0x20,
			0xAB,
			0xCC,
			0xE0,
			0xFF,
			0xEA,
			0xBB,
			0x20,
			0xB9,
			0x31,
		]
	)
	var cp_bytes: PackedByteArray = PackedByteArray()
	cp_bytes.append_array(
		"id;scene;speaker;emotion;condition;ru;en;notes\nc1;s;narrator;;;".to_utf8_buffer()
	)
	cp_bytes.append_array(cp1251_line)
	cp_bytes.append_array(";Hello;\n".to_utf8_buffer())

	_expect(
		not EvaCsvUtil.is_valid_utf8(cp_bytes),
		"CSV: rejects raw CP1251 bytes as invalid UTF-8",
	)
	var cp_res: Dictionary = CsvEpisodeImporter.import_from_csv_bytes_detailed(
		cp_bytes,
		"Cp1251Test",
	)
	_expect(
		EvaJsonUtil.get_bool(cp_res, "ok", false),
		"CSV: imports Windows-1251 bytes via fallback",
	)
	_expect(
		EvaJsonUtil.get_str(cp_res, "encoding", "") == "windows-1251",
		"CSV: reports windows-1251 encoding",
	)
	if cp_res.has("project") and cp_res["project"] is StoryProject:
		var cp_proj: StoryProject = cp_res["project"]
		var cp_node: NodeDef = cp_proj.episodes[0].get_node_by_id("c1")
		_expect(
			cp_node != null and cp_node.text_ru == "Привет, ёлка! «Маяк» №1",
			"CSV: CP1251 Cyrillic decoded accurately (got '%s')"
			% (cp_node.text_ru if cp_node != null else "<null>"),
		)

	# 5. Structured error diagnostics
	var err_missing: Dictionary = CsvEpisodeImporter.import_from_file_detailed(
		"user://does_not_exist_eva_v030.csv"
	)
	_expect(
		not EvaJsonUtil.get_bool(err_missing, "ok", true)
		and not EvaJsonUtil.get_str(err_missing, "error", "").is_empty(),
		"CSV: missing file returns structured error",
	)
	var err_empty: Dictionary = CsvEpisodeImporter.import_from_csv_bytes_detailed(PackedByteArray())
	_expect(
		not EvaJsonUtil.get_bool(err_empty, "ok", true)
		and not EvaJsonUtil.get_str(err_empty, "error", "").is_empty(),
		"CSV: empty bytes returns structured error",
	)
	var err_no_id: Dictionary = CsvEpisodeImporter.import_from_csv_bytes_detailed(
		"scene,speaker,ru\nintro,narrator,Hi\n".to_utf8_buffer()
	)
	_expect(
		not EvaJsonUtil.get_bool(err_no_id, "ok", true)
		and EvaJsonUtil.get_str(err_no_id, "error", "").contains("id"),
		"CSV: missing 'id' header returns descriptive error",
	)
	var err_no_rows: Dictionary = CsvEpisodeImporter.import_from_csv_bytes_detailed(
		"id,scene,speaker,ru\n,,,\n".to_utf8_buffer()
	)
	_expect(
		not EvaJsonUtil.get_bool(err_no_rows, "ok", true)
		and not EvaJsonUtil.get_str(err_no_rows, "error", "").is_empty(),
		"CSV: zero valid rows returns descriptive error",
	)


func _test_voice_pipeline() -> void:
	# 1. Windows reserved names & contract ID validation
	_expect(EvaVoiceJobExporter.is_windows_reserved_name("CON"), "VoiceJob: detects CON reserved")
	_expect(
		EvaVoiceJobExporter.is_windows_reserved_name("nul"),
		"VoiceJob: detects nul case-insensitively",
	)
	_expect(EvaVoiceJobExporter.is_windows_reserved_name("COM9"), "VoiceJob: detects COM9 reserved")
	_expect(EvaVoiceJobExporter.is_windows_reserved_name("lpt1"), "VoiceJob: detects lpt1 reserved")
	_expect(not EvaVoiceJobExporter.is_windows_reserved_name("line_01"), "VoiceJob: allows line_01")
	_expect(
		EvaVoiceJobExporter.is_valid_contract_id("ok_id-01"),
		"VoiceJob: accepts valid ASCII ID",
	)
	_expect(
		not EvaVoiceJobExporter.is_valid_contract_id("bad id!"),
		"VoiceJob: rejects spaces/symbols",
	)

	# 2. Voice Job export on demo story + character filter
	var demo: StoryProject = StoryProject.load_from_file(DEMO_JSON_PATH)
	_expect(demo != null, "VoiceJob: loaded demo_story.story.json")
	if demo == null:
		return

	var vj_path: String = TEMP_ROOT.path_join("demo_voice_job.json")
	var keeper_res: Dictionary = EvaVoiceJobExporter.export_to_file(
		demo,
		vj_path,
		{
			"character": "keeper",
			"locale": "ru-RU",
			"project_id": "cape_lighthouse",
			"job_id": "keeper_ru",
		},
	)
	_expect(EvaJsonUtil.get_bool(keeper_res, "ok", false), "VoiceJob: keeper export succeeded")
	var keeper_job: Dictionary = EvaJsonUtil.get_dict(keeper_res, "job")
	var keeper_assets: Array[Dictionary] = EvaJsonUtil.get_dict_array(keeper_job, "assets")
	_expect(
		keeper_assets.size() > 0,
		"VoiceJob: keeper character filter has assets (%d)" % keeper_assets.size(),
	)
	var all_keeper_valid: bool = true
	for ka: Dictionary in keeper_assets:
		var nid: String = EvaJsonUtil.get_str(ka, "eva_node_id", "")
		var nd: NodeDef = demo.episodes[0].get_node_by_id(nid)
		if nd == null or nd.actor_id != "keeper":
			all_keeper_valid = false
	_expect(all_keeper_valid, "VoiceJob: every filtered asset belongs to actor 'keeper'")

	# 3. Reserved node ID ('CON') + case-insensitive collisions ('LineA' vs 'linea')
	var edge_proj: StoryProject = StoryProject.create_starter("EdgeVoice")
	var edge_ep: EpisodeDef = edge_proj.episodes[0]
	var n_con: NodeDef = NodeDef.create("CON", NodeDef.TYPE_SPEECH)
	n_con.actor_id = "narrator"
	n_con.text_ru = "Зарезервированное имя"
	var n_la: NodeDef = NodeDef.create("LineA", NodeDef.TYPE_SPEECH)
	n_la.actor_id = "hero"
	n_la.text_ru = "Строка А"
	var n_lb: NodeDef = NodeDef.create("linea", NodeDef.TYPE_SPEECH)
	n_lb.actor_id = "hero"
	n_lb.text_ru = "Строка а"
	edge_ep.nodes.append(n_con)
	edge_ep.nodes.append(n_la)
	edge_ep.nodes.append(n_lb)

	var edge_res: Dictionary = EvaVoiceJobExporter.build_voice_job(edge_proj, { "locale": "ru-RU" })
	_expect(
		EvaJsonUtil.get_bool(edge_res, "ok", false),
		"VoiceJob: sanitizes CON and case collisions cleanly",
	)
	var edge_assets: Array[Dictionary] = EvaJsonUtil.get_dict_array(
		EvaJsonUtil.get_dict(edge_res, "job"),
		"assets",
	)
	var seen_low: Dictionary[String, bool] = { }
	var safe_and_unique: bool = true
	var preserved_con_meta: bool = false
	for ea: Dictionary in edge_assets:
		var aid: String = EvaJsonUtil.get_str(ea, "id", "")
		if EvaVoiceJobExporter.is_windows_reserved_name(aid) or seen_low.has(aid.to_lower()):
			safe_and_unique = false
		seen_low[aid.to_lower()] = true
		if EvaJsonUtil.get_str(ea, "eva_node_id", "") == "CON":
			preserved_con_meta = true
	_expect(
		safe_and_unique,
		"VoiceJob: all generated IDs are non-reserved and case-insensitive unique",
	)
	_expect(preserved_con_meta, "VoiceJob: preserves original eva_node_id == 'CON'")

	# Explicit reserved job_id must fail; direct contract validator rejects collisions & reserved IDs
	var bad_job_id_res: Dictionary = EvaVoiceJobExporter.build_voice_job(
		edge_proj,
		{ "job_id": "PRN" },
	)
	_expect(
		not EvaJsonUtil.get_bool(bad_job_id_res, "ok", true),
		"VoiceJob: rejects reserved job_id 'PRN'",
	)

	var bad_contract: Dictionary = {
		"schema_version": 1,
		"job_id": "test_job",
		"project_id": "test_proj",
		"revision": 1,
		"title": "Bad",
		"audio_format": {
			"container": "wav",
			"encoding": "pcm_s16le",
			"sample_rate_hz": 48000,
			"channels": 1,
		},
		"assets": [
			{
				"id": "Dup",
				"filename": "Dup.wav",
				"description": "d",
				"text": "t",
				"required": true,
			},
			{
				"id": "dup",
				"filename": "dup.wav",
				"description": "d",
				"text": "t",
				"required": true,
			},
		],
	}
	var bad_val: Dictionary = EvaVoiceJobExporter.validate_voice_job_dict(bad_contract)
	_expect(
		not EvaJsonUtil.get_bool(bad_val, "ok", true),
		"VoiceJob: validate_voice_job_dict rejects case-insensitive collision",
	)

	# 4. EvaWavLoader + unknown chunk skipping
	var valid_wav: PackedByteArray = _make_pcm16_wav_bytes(48000, 1, 240, true)
	var wav_info: Dictionary = EvaWavLoader.parse_wav_header(valid_wav)
	_expect(
		EvaJsonUtil.get_bool(wav_info, "ok", false),
		"WavLoader: parses RIFF/WAVE with JUNK chunk",
	)
	_expect(
		EvaJsonUtil.get_int(wav_info, "sample_rate", 0) == 48000,
		"WavLoader: sample_rate == 48000",
	)
	_expect(EvaJsonUtil.get_int(wav_info, "channels", 0) == 1, "WavLoader: channels == 1")
	_expect(EvaJsonUtil.get_int(wav_info, "bits_per_sample", 0) == 16, "WavLoader: bits == 16")
	var stream: AudioStreamWAV = EvaWavLoader.load_wav_from_bytes(valid_wav)
	_expect(
		stream != null and stream.mix_rate == 48000 and not stream.stereo
		and stream.format == AudioStreamWAV.FORMAT_16_BITS and stream.data.size() == 480,
		"WavLoader: builds valid AudioStreamWAV from bytes",
	)

	# 5. Valid Voice Pack ZIP round-trip import + NodeDef voice_clips serialization
	var pack_proj: StoryProject = StoryProject.create_starter("VoicePackTest")
	var valid_sha: String = EvaVoicePackImporter.sha256_hex(valid_wav)
	var valid_zip: String = TEMP_ROOT.path_join("valid_voice_pack.zip")
	var valid_manifest: Dictionary = {
		"schema_version": 1,
		"locale": "ru-RU",
		"audio_format": {
			"container": "wav",
			"encoding": "pcm_s16le",
			"sample_rate_hz": 48000,
			"channels": 1,
		},
		"assets": [
			{
				"id": "intro_01",
				"path": "audio/intro_01.wav",
				"byte_size": valid_wav.size(),
				"sha256": valid_sha,
			}
		],
	}
	var valid_job_json: Dictionary = {
		"schema_version": 1,
		"locale": "ru-RU",
		"assets": [{ "id": "intro_01", "eva_episode_id": "episode_01", "eva_node_id": "intro_01" }],
	}
	var _z1: Error = _write_zip(
		valid_zip,
		{
			"manifest.json": JSON.stringify(valid_manifest).to_utf8_buffer(),
			"job.json": JSON.stringify(valid_job_json).to_utf8_buffer(),
			"audio/intro_01.wav": valid_wav,
		},
	)
	var extract_ok_dir: String = TEMP_ROOT.path_join("extracted_ok")
	var imp_ok: Dictionary = EvaVoicePackImporter.import_voice_pack(
		valid_zip,
		pack_proj,
		extract_ok_dir,
	)
	_expect(EvaJsonUtil.get_bool(imp_ok, "ok", false), "VoicePack: valid ZIP imports cleanly")
	_expect(EvaJsonUtil.get_int(imp_ok, "bound_count", 0) == 1, "VoicePack: bound 1 SPEECH node")
	var intro_nd: NodeDef = pack_proj.episodes[0].get_node_by_id("intro_01")
	_expect(
		intro_nd != null and intro_nd.has_voice_clips()
		and FileAccess.file_exists(intro_nd.get_voice_clip_for_language("ru")),
		"VoicePack: intro_01 bound to extracted WAV file",
	)
	var rt_proj: StoryProject = StoryProject.from_json_string(pack_proj.to_json_string())
	_expect(
		rt_proj != null and rt_proj.episodes[0].get_node_by_id("intro_01").voice_clips.has("ru-RU"),
		"VoicePack: NodeDef.voice_clips survives JSON round-trip",
	)

	# Verify SimulatorPanel plays bound clip safely in headless Dummy audio driver
	_editor.load_project(pack_proj, "")
	var sim: SimulatorPanel = _editor.get_simulator_panel()
	_expect(sim.start_simulation("episode_01"), "VoicePack UI: simulator starts with voice clip")
	_expect(
		sim.play_voice_clip(intro_nd.get_voice_clip_for_language("ru")),
		"VoicePack UI: SimulatorPanel.play_voice_clip succeeds cleanly",
	)
	sim.stop_voice_playback()

	# 6. Negative Voice Pack tests (atomic — zero files extracted on any error!)
	# 6a. Corrupted SHA-256
	var bad_sha_zip: String = TEMP_ROOT.path_join("bad_sha_pack.zip")
	var bad_sha_manifest: Dictionary = valid_manifest.duplicate(true)
	var bad_sha_assets: Array[Dictionary] = EvaJsonUtil.get_dict_array(bad_sha_manifest, "assets")
	bad_sha_assets[0]["sha256"] = "0".repeat(64)
	bad_sha_manifest["assets"] = bad_sha_assets
	var _z2: Error = _write_zip(
		bad_sha_zip,
		{
			"manifest.json": JSON.stringify(bad_sha_manifest).to_utf8_buffer(),
			"audio/intro_01.wav": valid_wav,
		},
	)
	var bad_sha_dir: String = TEMP_ROOT.path_join("extracted_bad_sha")
	var bad_sha_res: Dictionary = EvaVoicePackImporter.import_voice_pack(
		bad_sha_zip,
		StoryProject.create_starter("S"),
		bad_sha_dir,
	)
	_expect(
		not EvaJsonUtil.get_bool(bad_sha_res, "ok", true)
		and not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(bad_sha_dir)),
		"VoicePack negative: rejects corrupted SHA-256 with zero writes",
	)

	# 6b. Path traversal '../'
	var trav_zip: String = TEMP_ROOT.path_join("traversal_pack.zip")
	var trav_manifest: Dictionary = {
		"schema_version": 1,
		"locale": "ru-RU",
		"audio_format": {
			"container": "wav",
			"encoding": "pcm_s16le",
			"sample_rate_hz": 48000,
			"channels": 1,
		},
		"assets": [
			{
				"id": "intro_01",
				"path": "audio/../escape.wav",
				"byte_size": valid_wav.size(),
				"sha256": valid_sha,
			}
		],
	}
	var _z3: Error = _write_zip(
		trav_zip,
		{
			"manifest.json": JSON.stringify(trav_manifest).to_utf8_buffer(),
			"audio/../escape.wav": valid_wav,
		},
	)
	var trav_dir: String = TEMP_ROOT.path_join("extracted_trav")
	var trav_res: Dictionary = EvaVoicePackImporter.import_voice_pack(
		trav_zip,
		StoryProject.create_starter("T"),
		trav_dir,
	)
	_expect(
		not EvaJsonUtil.get_bool(trav_res, "ok", true)
		and not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(trav_dir)),
		"VoicePack negative: rejects path traversal '../' with zero writes",
	)

	# 6c. Wrong sample rate (44100 Hz)
	var wav_44k: PackedByteArray = _make_pcm16_wav_bytes(44100, 1, 200, false)
	var rate_zip: String = TEMP_ROOT.path_join("bad_rate_pack.zip")
	var rate_manifest: Dictionary = {
		"schema_version": 1,
		"locale": "ru-RU",
		"audio_format": {
			"container": "wav",
			"encoding": "pcm_s16le",
			"sample_rate_hz": 48000,
			"channels": 1,
		},
		"assets": [
			{
				"id": "intro_01",
				"path": "audio/intro_01.wav",
				"byte_size": wav_44k.size(),
				"sha256": EvaVoicePackImporter.sha256_hex(wav_44k),
			}
		],
	}
	var _z4: Error = _write_zip(
		rate_zip,
		{
			"manifest.json": JSON.stringify(rate_manifest).to_utf8_buffer(),
			"audio/intro_01.wav": wav_44k,
		},
	)
	var rate_dir: String = TEMP_ROOT.path_join("extracted_rate")
	var rate_res: Dictionary = EvaVoicePackImporter.import_voice_pack(
		rate_zip,
		StoryProject.create_starter("R"),
		rate_dir,
	)
	_expect(
		not EvaJsonUtil.get_bool(rate_res, "ok", true)
		and not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(rate_dir)),
		"VoicePack negative: rejects 44100 Hz WAV with zero writes",
	)

	# 6d. Stereo channels (2)
	var wav_stereo: PackedByteArray = _make_pcm16_wav_bytes(48000, 2, 200, false)
	var stereo_zip: String = TEMP_ROOT.path_join("stereo_pack.zip")
	var stereo_manifest: Dictionary = {
		"schema_version": 1,
		"locale": "ru-RU",
		"audio_format": {
			"container": "wav",
			"encoding": "pcm_s16le",
			"sample_rate_hz": 48000,
			"channels": 1,
		},
		"assets": [
			{
				"id": "intro_01",
				"path": "audio/intro_01.wav",
				"byte_size": wav_stereo.size(),
				"sha256": EvaVoicePackImporter.sha256_hex(wav_stereo),
			}
		],
	}
	var _z5: Error = _write_zip(
		stereo_zip,
		{
			"manifest.json": JSON.stringify(stereo_manifest).to_utf8_buffer(),
			"audio/intro_01.wav": wav_stereo,
		},
	)
	var stereo_dir: String = TEMP_ROOT.path_join("extracted_stereo")
	var stereo_res: Dictionary = EvaVoicePackImporter.import_voice_pack(
		stereo_zip,
		StoryProject.create_starter("St"),
		stereo_dir,
	)
	_expect(
		not EvaJsonUtil.get_bool(stereo_res, "ok", true)
		and not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(stereo_dir)),
		"VoicePack negative: rejects stereo WAV with zero writes",
	)


func _test_mcp_http_and_choreography() -> void:
	# 1. Verify OFF by default
	_expect(not _editor.is_mcp_running(), "MCP: disabled by default on EditorMain startup")

	_editor.load_project(StoryProject.create_starter("MCP Test Base"), "")

	# Bind to an available high loopback port
	var port: int = 0
	for candidate: int in range(18965, 18995):
		if _editor.start_mcp_server(candidate):
			port = candidate
			break
	_expect(port > 0 and _editor.is_mcp_running(), "MCP: started on 127.0.0.1:%d" % port)
	if port <= 0:
		return

	# 2. GET /health
	var h_resp: Dictionary = _loopback_http(
		port,
		"GET",
		"/health",
		{ "Host": "127.0.0.1:%d" % port },
		"",
	)
	_expect(EvaJsonUtil.get_int(h_resp, "status", 0) == 200, "MCP HTTP: GET /health returns 200")
	var h_json: Dictionary = EvaJsonUtil.parse_dict(EvaJsonUtil.get_str(h_resp, "body", ""))
	_expect(
		EvaJsonUtil.get_bool(h_json, "ok", false)
		and EvaJsonUtil.get_str(h_json, "version", "") == EditorMain.APP_VERSION
		and EvaJsonUtil.get_int(h_json, "port", 0) == port,
		"MCP HTTP: /health payload reports ok=true, version=%s, port=%d"
		% [EditorMain.APP_VERSION, port],
	)

	# 3. Security guards: DNS rebinding Host, non-local Origin, oversized body (>1 MiB)
	var bad_host: Dictionary = _loopback_http(
		port,
		"GET",
		"/health",
		{ "Host": "evil.example.com" },
		"",
	)
	_expect(
		EvaJsonUtil.get_int(bad_host, "status", 0) == 403,
		"MCP Security: rejects evil Host with 403",
	)

	var trick_host: Dictionary = _loopback_http(
		port,
		"GET",
		"/health",
		{ "Host": "localhost.evil.com" },
		"",
	)
	_expect(
		EvaJsonUtil.get_int(trick_host, "status", 0) == 403,
		"MCP Security: rejects localhost.evil.com with 403",
	)

	var bad_origin: Dictionary = _loopback_http(
		port,
		"POST",
		"/mcp",
		{
			"Host": "127.0.0.1:%d" % port,
			"Origin": "https://attacker.example",
			"Content-Type": "application/json",
		},
		"{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"ping\"}",
	)
	_expect(
		EvaJsonUtil.get_int(bad_origin, "status", 0) == 403,
		"MCP Security: rejects foreign Origin with 403",
	)

	var oversized: Dictionary = _loopback_http(
		port,
		"POST",
		"/mcp",
		{
			"Host": "127.0.0.1:%d" % port,
			"Content-Type": "application/json",
			"Content-Length": "1048577",
		},
		"{}",
		true,
	)
	_expect(
		EvaJsonUtil.get_int(oversized, "status", 0) == 413,
		"MCP Security: rejects > 1 MiB Content-Length with 413",
	)

	# 4. MCP JSON-RPC lifecycle: initialize -> notifications/initialized -> ping -> tools/list
	var init_resp: Dictionary = _mcp_rpc(
		port,
		{
			"jsonrpc": "2.0",
			"id": 1,
			"method": "initialize",
			"params": { "protocolVersion": "2025-03-26" },
		},
	)
	_expect(EvaJsonUtil.get_int(init_resp, "status", 0) == 200, "MCP RPC: initialize returns 200")
	var init_raw_body: String = EvaJsonUtil.get_str(init_resp, "body", "")
	_expect(
		init_raw_body.contains("\"id\":1") and not init_raw_body.contains("\"id\":1.0"),
		"P1-01: JSON-RPC result serializes integer id as 1, not 1.0 (got: %s)" % init_raw_body,
	)
	var init_res: Dictionary = EvaJsonUtil.get_dict(EvaJsonUtil.parse_dict(init_raw_body), "result")
	_expect(
		EvaJsonUtil.get_str(init_res, "protocolVersion", "") == "2025-03-26",
		"MCP RPC: protocolVersion == 2025-03-26",
	)

	# P1-01: Verify integer id serialization on JSON-RPC error responses too
	var unknown_method_resp: Dictionary = _mcp_rpc(
		port,
		{ "jsonrpc": "2.0", "id": 1, "method": "nonexistent/method" },
	)
	var err_raw_body: String = EvaJsonUtil.get_str(unknown_method_resp, "body", "")
	_expect(
		err_raw_body.contains("\"id\":1") and not err_raw_body.contains("\"id\":1.0"),
		"P1-01: JSON-RPC error serializes integer id as 1, not 1.0 (got: %s)" % err_raw_body,
	)

	var notif_resp: Dictionary = _mcp_rpc(
		port,
		{ "jsonrpc": "2.0", "method": "notifications/initialized" },
	)
	_expect(
		EvaJsonUtil.get_int(notif_resp, "status", 0) == 202,
		"MCP RPC: notifications/initialized returns 202",
	)

	var ping_resp: Dictionary = _mcp_rpc(port, { "jsonrpc": "2.0", "id": 2, "method": "ping" })
	_expect(EvaJsonUtil.get_int(ping_resp, "status", 0) == 200, "MCP RPC: ping returns 200")

	var list_resp: Dictionary = _mcp_rpc(
		port,
		{ "jsonrpc": "2.0", "id": 3, "method": "tools/list" },
	)
	var list_res: Dictionary = EvaJsonUtil.get_dict(
		EvaJsonUtil.parse_dict(EvaJsonUtil.get_str(list_resp, "body", "")),
		"result",
	)
	var tools: Array[Dictionary] = EvaJsonUtil.get_dict_array(list_res, "tools")
	_expect(tools.size() == 17, "MCP RPC: tools/list exposes all 17 tools (got %d)" % tools.size())

	# 5. Exercise graph-building tools + live incremental addition + exports + undo
	var sum_res: Dictionary = _mcp_call(port, 10, "get_project_summary", { })
	_expect(not EvaJsonUtil.get_bool(sum_res, "isError", true), "MCP tool: get_project_summary ok")

	var meta_res: Dictionary = _mcp_call(
		port,
		11,
		"set_project_meta",
		{ "project_name": "Live MCP Story" },
	)
	_expect(
		not EvaJsonUtil.get_bool(meta_res, "isError", true)
		and _editor.get_project().project_name == "Live MCP Story",
		"MCP tool: set_project_meta renamed project",
	)

	var act_res: Dictionary = _mcp_call(
		port,
		12,
		"upsert_actor",
		{ "id": "guide", "display_name": "Гид", "emotions": ["calm", "alert"], "color": "#58a4b0" },
	)
	_expect(
		not EvaJsonUtil.get_bool(act_res, "isError", true)
		and _editor.get_project().has_actor("guide"),
		"MCP tool: upsert_actor created guide",
	)

	var var_res: Dictionary = _mcp_call(
		port,
		13,
		"upsert_variable",
		{ "id": "trust", "var_type": "int", "default_value": "1" },
	)
	_expect(
		not EvaJsonUtil.get_bool(var_res, "isError", true)
		and _editor.get_project().has_variable("trust"),
		"MCP tool: upsert_variable created trust",
	)

	var cmd_res: Dictionary = _mcp_call(
		port,
		14,
		"upsert_command",
		{
			"id": "signal_bell",
			"description": "Ring bell",
			"mock_outputs": [{ "label": "Done", "vars": { "trust": 2 } }],
		},
	)
	_expect(
		not EvaJsonUtil.get_bool(cmd_res, "isError", true)
		and _editor.get_project().has_command("signal_bell"),
		"MCP tool: upsert_command created signal_bell",
	)

	var ep_res: Dictionary = _mcp_call(
		port,
		15,
		"create_episode",
		{ "id": "ep_live", "title": "Live Episode", "with_start": true, "switch_to": true },
	)
	_expect(
		not EvaJsonUtil.get_bool(ep_res, "isError", true)
		and _editor.get_active_episode_id() == "ep_live",
		"MCP tool: create_episode created and switched to ep_live",
	)

	var start_gn_before: EvaGraphNode = _editor.get_graph_node("start")
	var add_sp: Dictionary = _mcp_call(
		port,
		16,
		"add_node",
		{
			"id": "line_01",
			"node_type": "SPEECH",
			"actor_id": "guide",
			"emotion": "calm",
			"text_ru": "Добро пожаловать на маяк.",
			"text_en": "Welcome to the lighthouse.",
			"connect_from_node": "start",
			"connect_from_port": 0,
		},
	)
	_expect(
		not EvaJsonUtil.get_bool(add_sp, "isError", true)
		and _editor.get_graph_node("line_01") != null
		and _editor.get_graph_node("start") == start_gn_before,
		"MCP tool: add_node added line_01 incrementally without recreating start GraphNode",
	)

	var add_end: Dictionary = _mcp_call(
		port,
		17,
		"add_node",
		{
			"id": "ep_end",
			"node_type": "END",
			"connect_from_node": "line_01",
			"connect_from_port": 0,
		},
	)
	_expect(not EvaJsonUtil.get_bool(add_end, "isError", true), "MCP tool: add_node added ep_end")

	var upd_sp: Dictionary = _mcp_call(
		port,
		18,
		"update_node",
		{ "node_id": "line_01", "text_ru": "Обновлённая реплика.", "notes": "Тихий тон" },
	)
	_expect(
		not EvaJsonUtil.get_bool(upd_sp, "isError", true)
		and _editor.get_project().get_episode("ep_live").get_node_by_id("line_01").text_ru
		== "Обновлённая реплика.",
		"MCP tool: update_node edited line_01 in place",
	)

	var disc_res: Dictionary = _mcp_call(
		port,
		19,
		"disconnect_nodes",
		{ "from_node": "line_01", "from_port": 0, "to_node": "ep_end", "to_port": 0 },
	)
	_expect(not EvaJsonUtil.get_bool(disc_res, "isError", true), "MCP tool: disconnect_nodes ok")

	var conn_res: Dictionary = _mcp_call(
		port,
		20,
		"connect_nodes",
		{ "from_node": "line_01", "from_port": 0, "to_node": "ep_end", "to_port": 0 },
	)
	_expect(not EvaJsonUtil.get_bool(conn_res, "isError", true), "MCP tool: connect_nodes ok")

	var graph_res: Dictionary = _mcp_call(port, 21, "get_graph", { "episode_id": "ep_live" })
	var graph_sc: Dictionary = EvaJsonUtil.get_dict(graph_res, "structuredContent")
	_expect(
		EvaJsonUtil.get_dict_array(graph_sc, "nodes").size() == 3
		and EvaJsonUtil.get_dict_array(graph_sc, "connections").size() == 2,
		"MCP tool: get_graph returns 3 nodes and 2 connections",
	)

	var lay_res: Dictionary = _mcp_call(
		port,
		22,
		"auto_layout",
		{ "episode_id": "ep_live", "animate": true },
	)
	_expect(not EvaJsonUtil.get_bool(lay_res, "isError", true), "MCP tool: auto_layout animated ok")

	var val_res: Dictionary = _mcp_call(port, 23, "validate_graph", { "episode_id": "ep_live" })
	var val_sc: Dictionary = EvaJsonUtil.get_dict(val_res, "structuredContent")
	_expect(
		EvaJsonUtil.get_int(val_sc, "error_count", -1) == 0,
		"MCP tool: validate_graph reports 0 errors on ep_live",
	)

	var vj_out: String = TEMP_ROOT.path_join("mcp_voice_job.json")
	var vj_res: Dictionary = _mcp_call(
		port,
		24,
		"export_voice_job",
		{ "output_path": vj_out, "episode_id": "ep_live", "locale": "ru-RU" },
	)
	_expect(
		not EvaJsonUtil.get_bool(vj_res, "isError", true)
		and FileAccess.file_exists(ProjectSettings.globalize_path(vj_out)),
		"MCP tool: export_voice_job wrote voice_job.json",
	)

	var sc_out: String = TEMP_ROOT.path_join("mcp_scenario")
	var sc_res: Dictionary = _mcp_call(port, 25, "export_scenario", { "output_dir": sc_out })
	_expect(
		not EvaJsonUtil.get_bool(sc_res, "isError", true)
		and FileAccess.file_exists(
			ProjectSettings.globalize_path(sc_out).path_join("manifest.json")
		),
		"MCP tool: export_scenario wrote scenario/manifest.json",
	)
	var manifest_txt: String = FileAccess.get_file_as_string(
		ProjectSettings.globalize_path(sc_out).path_join("manifest.json")
	)
	var manifest_json: Dictionary = EvaJsonUtil.parse_dict(manifest_txt)
	_expect(
		ScenarioExporter.GENERATOR_VERSION == EditorMain.APP_VERSION
		and EvaJsonUtil.get_str(manifest_json, "generator_version", "") == EditorMain.APP_VERSION,
		"P2-01: ScenarioExporter.GENERATOR_VERSION and manifest.json == %s" % EditorMain.APP_VERSION,
	)

	# P1-03: Block res:// and '..' traversal paths in export_voice_job, export_scenario, save_project
	var bad_vj_res: Dictionary = _mcp_call(
		port,
		101,
		"export_voice_job",
		{ "output_path": "res://evil.json" },
	)
	_expect(
		EvaJsonUtil.get_bool(bad_vj_res, "isError", false),
		"P1-03: export_voice_job rejects res://evil.json",
	)
	var bad_sc_res: Dictionary = _mcp_call(
		port,
		102,
		"export_scenario",
		{ "output_dir": "res://evil_dir" },
	)
	_expect(
		EvaJsonUtil.get_bool(bad_sc_res, "isError", false),
		"P1-03: export_scenario rejects res://evil_dir",
	)
	var bad_trav_vj: Dictionary = _mcp_call(
		port,
		103,
		"export_voice_job",
		{ "output_path": "user://../escape.json" },
	)
	_expect(
		EvaJsonUtil.get_bool(bad_trav_vj, "isError", false),
		"P1-03: export_voice_job rejects '..' path traversal",
	)
	var bad_trav_sc: Dictionary = _mcp_call(
		port,
		104,
		"export_scenario",
		{ "output_dir": "user://sub/../../escape_dir" },
	)
	_expect(
		EvaJsonUtil.get_bool(bad_trav_sc, "isError", false),
		"P1-03: export_scenario rejects '..' path traversal",
	)
	var bad_save_res: Dictionary = _mcp_call(
		port,
		105,
		"save_project",
		{ "path": "res://evil.story.json" },
	)
	_expect(
		EvaJsonUtil.get_bool(bad_save_res, "isError", false),
		"P1-03: save_project rejects res://evil.story.json",
	)

	var save_out: String = TEMP_ROOT.path_join("mcp_saved.story.json")
	var save_res: Dictionary = _mcp_call(port, 26, "save_project", { "path": save_out })
	_expect(
		not EvaJsonUtil.get_bool(save_res, "isError", true)
		and FileAccess.file_exists(ProjectSettings.globalize_path(save_out)),
		"MCP tool: save_project wrote .story.json",
	)

	var del_res: Dictionary = _mcp_call(port, 27, "delete_node", { "node_id": "ep_end" })
	_expect(
		not EvaJsonUtil.get_bool(del_res, "isError", true)
		and not _editor.get_project().get_episode("ep_live").has_node("ep_end"),
		"MCP tool: delete_node removed ep_end",
	)

	# Undo after MCP mutation restores ep_end!
	_expect(_editor.undo_last_action(), "MCP + Undo: undo after delete_node succeeded")
	_expect(
		_editor.get_project().get_episode("ep_live").has_node("ep_end"),
		"MCP + Undo: ep_end restored by Undo",
	)

	_mcp_test_port = port


func _start_tween_race_case_a() -> void:
	if _mcp_test_port <= 0:
		return
	# P1-02 Case A: add_node(900, 500) immediately followed by update_node(100, 100)
	var _a: Dictionary = _mcp_call(
		_mcp_test_port,
		201,
		"add_node",
		{
			"episode_id": "ep_live",
			"id": "race_n1",
			"node_type": "SPEECH",
			"actor_id": "guide",
			"text_ru": "Race test",
			"pos_x": 900,
			"pos_y": 500,
		},
	)
	var _u: Dictionary = _mcp_call(
		_mcp_test_port,
		202,
		"update_node",
		{ "episode_id": "ep_live", "node_id": "race_n1", "pos_x": 100, "pos_y": 100 },
	)


func _verify_tween_race_case_a_and_start_b() -> void:
	if _mcp_test_port <= 0:
		return
	var ep: EpisodeDef = _editor.get_project().get_episode("ep_live")
	var nd: NodeDef = ep.get_node_by_id("race_n1") if ep != null else null
	var gn: EvaGraphNode = _editor.get_graph_node("race_n1")
	_expect(
		nd != null and gn != null and nd.position.is_equal_approx(Vector2(100.0, 100.0))
		and gn.position_offset.is_equal_approx(Vector2(100.0, 100.0)),
		"P1-02 Case A: update_node immediately after add_node keeps visual==model (100, 100) (got %s)"
		% str(gn.position_offset if gn != null else Vector2.ZERO),
	)

	# P1-02 Case B: auto_layout(animate=true) immediately followed by update_node(777, 333)
	var _lay: Dictionary = _mcp_call(
		_mcp_test_port,
		203,
		"auto_layout",
		{ "episode_id": "ep_live", "animate": true },
	)
	var _upd: Dictionary = _mcp_call(
		_mcp_test_port,
		204,
		"update_node",
		{ "episode_id": "ep_live", "node_id": "race_n1", "pos_x": 777, "pos_y": 333 },
	)


func _verify_tween_race_case_b_and_start_c() -> void:
	if _mcp_test_port <= 0:
		return
	var ep: EpisodeDef = _editor.get_project().get_episode("ep_live")
	var nd: NodeDef = ep.get_node_by_id("race_n1") if ep != null else null
	var gn: EvaGraphNode = _editor.get_graph_node("race_n1")
	_expect(
		nd != null and gn != null and nd.position.is_equal_approx(Vector2(777.0, 333.0))
		and gn.position_offset.is_equal_approx(Vector2(777.0, 333.0)),
		"P1-02 Case B: update_node after animated auto_layout keeps race_n1 at (777, 333) (got %s)"
		% str(gn.position_offset if gn != null else Vector2.ZERO),
	)
	_expect(
		_all_visual_positions_match_model(ep),
		"P1-02 Case B: all nodes match model positions after interrupted layout tween",
	)

	# P1-02 Case C: add_node immediately followed by auto_layout(animate=true)
	var _a2: Dictionary = _mcp_call(
		_mcp_test_port,
		205,
		"add_node",
		{
			"episode_id": "ep_live",
			"id": "race_n2",
			"node_type": "SPEECH",
			"actor_id": "guide",
			"text_ru": "Race 2",
			"pos_x": 950,
			"pos_y": 420,
			"connect_from_node": "race_n1",
			"connect_from_port": 0,
		},
	)
	var _lay2: Dictionary = _mcp_call(
		_mcp_test_port,
		206,
		"auto_layout",
		{ "episode_id": "ep_live", "animate": true },
	)


func _verify_tween_race_case_c_and_cross_episode() -> void:
	if _mcp_test_port <= 0:
		return
	var ep: EpisodeDef = _editor.get_project().get_episode("ep_live")
	var gn2: EvaGraphNode = _editor.get_graph_node("race_n2")
	_expect(
		_all_visual_positions_match_model(ep),
		"P1-02 Case C: add_node -> auto_layout(animate=true) converges visual==model with zero drift",
	)
	_expect(
		gn2 != null and not gn2.is_animating_position() and is_equal_approx(gn2.modulate.a, 1.0),
		"P1-02 Case C: entrance tween cleanly cancelled before layout tween (alpha=1.0, not animating)",
	)

	# P1-02 Cross-episode add_node switches active episode and spawns node cleanly
	var _ce: Dictionary = _mcp_call(
		_mcp_test_port,
		207,
		"create_episode",
		{ "id": "ep_cross", "title": "Cross Ep", "with_start": true, "switch_to": false },
	)
	var cross_add: Dictionary = _mcp_call(
		_mcp_test_port,
		208,
		"add_node",
		{
			"episode_id": "ep_cross",
			"id": "cross_sp",
			"node_type": "SPEECH",
			"actor_id": "guide",
			"text_ru": "Кросс-эпизод",
			"connect_from_node": "start",
			"connect_from_port": 0,
		},
	)
	_expect(
		not EvaJsonUtil.get_bool(cross_add, "isError", true)
		and _editor.get_active_episode_id() == "ep_cross"
		and _editor.get_graph_node("cross_sp") != null,
		"P1-02: cross-episode add_node switches to ep_cross and renders cross_sp",
	)
	_test_mcp_l10n_contract()


func _test_mcp_l10n_contract() -> void:
	# §15.18.14 Test #11: MCP texts, legacy aliases, display_names, titles, summary, unknown lang error
	var proj: StoryProject = _editor.get_project()
	proj.apply_languages(
		[
			EvaLanguage.create("ru", "Русский"),
			EvaLanguage.create("en", "English"),
			EvaLanguage.create("de", "Deutsch"),
		],
		"ru",
	)
	var sum_res: Dictionary = _mcp_call(_mcp_test_port, 301, "get_project_summary", { })
	var sum_sc: Dictionary = EvaJsonUtil.get_dict(sum_res, "structuredContent")
	_expect(
		not EvaJsonUtil.get_bool(sum_res, "isError", true)
		and EvaJsonUtil.get_str(sum_sc, "source_language", "") == "ru"
		and EvaJsonUtil.get_dict_array(sum_sc, "languages").size() == 3,
		"L10n #11: get_project_summary returns languages and source_language",
	)

	var act_res: Dictionary = _mcp_call(
		_mcp_test_port,
		302,
		"upsert_actor",
		{ "id": "l10n_actor", "display_names": { "ru": "Актёр", "de": "Schauspieler" } },
	)
	var act_obj: ActorDef = proj.get_actor("l10n_actor")
	var act_de: String = EvaJsonUtil.get_str(act_obj.display_names, "de", "") if act_obj != null else ""
	_expect(
		not EvaJsonUtil.get_bool(act_res, "isError", true) and act_obj != null
		and act_de == "Schauspieler" and act_obj.display_name == "Актёр",
		"L10n #11: upsert_actor accepts display_names and preserves source mirror",
	)

	var ep_res: Dictionary = _mcp_call(
		_mcp_test_port,
		303,
		"create_episode",
		{
			"id": "ep_l10n_mcp",
			"titles": { "ru": "Глава", "de": "Kapitel" },
			"with_start": true,
			"switch_to": true,
		},
	)
	var ep_l10n: EpisodeDef = proj.get_episode("ep_l10n_mcp")
	var ep_de: String = EvaJsonUtil.get_str(ep_l10n.titles, "de", "") if ep_l10n != null else ""
	_expect(
		not EvaJsonUtil.get_bool(ep_res, "isError", true) and ep_l10n != null
		and ep_de == "Kapitel" and ep_l10n.title == "Глава",
		"L10n #11: create_episode accepts titles map",
	)

	var add_sp: Dictionary = _mcp_call(
		_mcp_test_port,
		304,
		"add_node",
		{
			"episode_id": "ep_l10n_mcp",
			"id": "sp_l10n",
			"node_type": "SPEECH",
			"actor_id": "l10n_actor",
			"texts": { "ru": "Привет" },
		},
	)
	_expect(
		not EvaJsonUtil.get_bool(add_sp, "isError", true),
		"L10n #11: add_node with texts succeeds",
	)

	var upd_en: Dictionary = _mcp_call(
		_mcp_test_port,
		305,
		"update_node",
		{ "episode_id": "ep_l10n_mcp", "node_id": "sp_l10n", "text_en": "Hello alias" },
	)
	var sp_nd: NodeDef = ep_l10n.get_node_by_id("sp_l10n") if ep_l10n != null else null
	_expect(
		not EvaJsonUtil.get_bool(upd_en, "isError", true)
		and sp_nd != null and sp_nd.get_own_text("en") == "Hello alias",
		"L10n #11: update_node with text_en sets texts.en",
	)

	var upd_de: Dictionary = _mcp_call(
		_mcp_test_port,
		306,
		"update_node",
		{ "episode_id": "ep_l10n_mcp", "node_id": "sp_l10n", "texts": { "de": "x" } },
	)
	_expect(
		not EvaJsonUtil.get_bool(upd_de, "isError", true) and sp_nd != null
		and sp_nd.get_own_text("de") == "x" and sp_nd.get_own_text("en") == "Hello alias",
		"L10n #11: update_node with texts:{de:'x'} sets texts.de without erasing texts.en",
	)

	var graph_res: Dictionary = _mcp_call(
		_mcp_test_port,
		307,
		"get_graph",
		{ "episode_id": "ep_l10n_mcp" },
	)
	var graph_nodes: Array[Dictionary] = EvaJsonUtil.get_dict_array(
		EvaJsonUtil.get_dict(graph_res, "structuredContent"),
		"nodes",
	)
	var found_sp_texts: bool = false
	for gn_d: Dictionary in graph_nodes:
		if EvaJsonUtil.get_str(gn_d, "id", "") == "sp_l10n":
			var tmap: Dictionary = EvaJsonUtil.get_dict(gn_d, "texts")
			found_sp_texts = (
				EvaJsonUtil.get_str(tmap, "de", "") == "x"
				and EvaJsonUtil.get_str(gn_d, "text_en", "") == "Hello alias"
			)
	_expect(found_sp_texts, "L10n #11: get_graph returns texts plus ru/en legacy mirror")

	# Remove ru from project -> update_node with text_ru must return exact error
	proj.apply_languages(
		[EvaLanguage.create("de", "Deutsch"), EvaLanguage.create("en", "English")],
		"de",
	)
	var err_ru: Dictionary = _mcp_call(
		_mcp_test_port,
		308,
		"update_node",
		{ "episode_id": "ep_l10n_mcp", "node_id": "sp_l10n", "text_ru": "Запрещено" },
	)
	var err_msg: String = EvaJsonUtil.get_str(
		EvaJsonUtil.get_dict(err_ru, "structuredContent"),
		"error",
		"",
	)
	_expect(
		EvaJsonUtil.get_bool(err_ru, "isError", false)
		and err_msg == "Language 'ru' is not in the project.",
		"L10n #11: text_ru on project without ru returns exact error (got '%s')" % err_msg,
	)


func _all_visual_positions_match_model(ep: EpisodeDef) -> bool:
	if ep == null:
		return false
	for nd: NodeDef in ep.nodes:
		var gn: EvaGraphNode = _editor.get_graph_node(nd.id)
		if gn == null:
			return false
		if not gn.position_offset.is_equal_approx(nd.position):
			return false
	return true


func _mcp_rpc(port: int, payload: Dictionary) -> Dictionary:
	return _loopback_http(
		port,
		"POST",
		"/mcp",
		{ "Host": "127.0.0.1:%d" % port, "Content-Type": "application/json" },
		JSON.stringify(payload),
	)


func _mcp_call(port: int, req_id: int, tool_name: String, args: Dictionary) -> Dictionary:
	var resp: Dictionary = _mcp_rpc(
		port,
		{
			"jsonrpc": "2.0",
			"id": req_id,
			"method": "tools/call",
			"params": { "name": tool_name, "arguments": args },
		},
	)
	var rpc_dict: Dictionary = EvaJsonUtil.parse_dict(EvaJsonUtil.get_str(resp, "body", ""))
	return EvaJsonUtil.get_dict(rpc_dict, "result")


func _loopback_http(
	port: int,
	method: String,
	path: String,
	headers: Dictionary,
	body: String,
	raw_content_length_override: bool = false,
) -> Dictionary:
	var client: StreamPeerTCP = StreamPeerTCP.new()
	var err_conn: Error = client.connect_to_host("127.0.0.1", port)
	if err_conn != OK:
		return { "status": 0, "body": "" }

	var server: EvaMcpHttpServer = _editor.get_mcp_server()
	var deadline: int = Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < deadline:
		var _p: Error = client.poll()
		server.poll()
		if client.get_status() == StreamPeerTCP.STATUS_CONNECTED:
			break
		OS.delay_msec(2)

	if client.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		client.disconnect_from_host()
		return { "status": 0, "body": "" }

	var body_bytes: PackedByteArray = body.to_utf8_buffer()
	var req_str: String = "%s %s HTTP/1.1\r\n" % [method, path]
	var has_len: bool = false
	for hk: String in headers.keys():
		if hk.to_lower() == "content-length":
			has_len = true
		req_str += "%s: %s\r\n" % [hk, EvaJsonUtil.get_str(headers, hk, "")]
	if not has_len and not raw_content_length_override:
		req_str += "Content-Length: %d\r\n" % body_bytes.size()
	req_str += "Connection: close\r\n\r\n"

	var packet: PackedByteArray = req_str.to_utf8_buffer()
	packet.append_array(body_bytes)
	var _sent: Error = client.put_data(packet)

	var recv_buf: PackedByteArray = PackedByteArray()
	var recv_deadline: int = Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < recv_deadline:
		server.poll()
		var _pc: Error = client.poll()
		var st: StreamPeerTCP.Status = client.get_status()
		if st == StreamPeerTCP.STATUS_CONNECTED:
			var avail: int = client.get_available_bytes()
			if avail > 0:
				var chunk_res: Array = client.get_data(avail)
				if chunk_res.size() == 2 and typeof(chunk_res[1]) == TYPE_PACKED_BYTE_ARRAY:
					var chunk: PackedByteArray = chunk_res[1]
					recv_buf.append_array(chunk)
		else:
			if not recv_buf.is_empty():
				break
			if st == StreamPeerTCP.STATUS_ERROR or st == StreamPeerTCP.STATUS_NONE:
				break
		if _is_complete_http_response(recv_buf):
			break
		OS.delay_msec(2)

	client.disconnect_from_host()
	var raw_resp: String = recv_buf.get_string_from_utf8()
	var split_idx: int = raw_resp.find("\r\n\r\n")
	if split_idx < 0:
		return { "status": 0, "body": raw_resp }
	var head: String = raw_resp.substr(0, split_idx)
	var resp_body: String = raw_resp.substr(split_idx + 4)
	var first_line: String = head.split("\r\n")[0]
	var parts: PackedStringArray = first_line.split(" ", false)
	var code: int = parts[1].to_int() if parts.size() >= 2 and parts[1].is_valid_int() else 0
	return { "status": code, "body": resp_body }


func _is_complete_http_response(buf: PackedByteArray) -> bool:
	var text: String = buf.get_string_from_utf8()
	var split_idx: int = text.find("\r\n\r\n")
	if split_idx < 0:
		return false
	var head: String = text.substr(0, split_idx)
	var expected_len: int = -1
	for line: String in head.split("\r\n"):
		if line.to_lower().begins_with("content-length:"):
			var raw: String = line.substr(15).strip_edges()
			if raw.is_valid_int():
				expected_len = raw.to_int()
	if expected_len < 0:
		return false
	var header_bytes: int = (head + "\r\n\r\n").to_utf8_buffer().size()
	return buf.size() >= header_bytes + expected_len


func _make_pcm16_wav_bytes(
	sample_rate: int,
	channels: int,
	frame_count: int,
	include_junk_chunk: bool,
) -> PackedByteArray:
	var data_size: int = frame_count * channels * 2
	var junk_size: int = 8 if include_junk_chunk else 0
	var junk_total: int = (8 + junk_size) if include_junk_chunk else 0
	var riff_size: int = 4 + (8 + 16) + junk_total + (8 + data_size)

	var buf: PackedByteArray = PackedByteArray()
	buf.append_array("RIFF".to_ascii_buffer())
	_append_u32_le(buf, riff_size)
	buf.append_array("WAVE".to_ascii_buffer())

	buf.append_array("fmt ".to_ascii_buffer())
	_append_u32_le(buf, 16)
	_append_u16_le(buf, 1) # PCM
	_append_u16_le(buf, channels)
	_append_u32_le(buf, sample_rate)
	_append_u32_le(buf, sample_rate * channels * 2)
	_append_u16_le(buf, channels * 2)
	_append_u16_le(buf, 16)

	if include_junk_chunk:
		buf.append_array("JUNK".to_ascii_buffer())
		_append_u32_le(buf, junk_size)
		for _j: int in range(junk_size):
			var _jb: bool = buf.append(0)

	buf.append_array("data".to_ascii_buffer())
	_append_u32_le(buf, data_size)
	for i: int in range(frame_count * channels):
		var sample: int = roundi(sin(float(i) * 0.1) * 8000.0)
		_append_u16_le(buf, sample & 0xFFFF)
	return buf


func _append_u16_le(buf: PackedByteArray, val: int) -> void:
	var _b0: bool = buf.append(val & 0xFF)
	var _b1: bool = buf.append((val >> 8) & 0xFF)


func _append_u32_le(buf: PackedByteArray, val: int) -> void:
	var _b0: bool = buf.append(val & 0xFF)
	var _b1: bool = buf.append((val >> 8) & 0xFF)
	var _b2: bool = buf.append((val >> 16) & 0xFF)
	var _b3: bool = buf.append((val >> 24) & 0xFF)


func _write_zip(zip_path: String, entries: Dictionary) -> Error:
	var abs_zip: String = ProjectSettings.globalize_path(zip_path)
	var packer: ZIPPacker = ZIPPacker.new()
	var err_open: Error = packer.open(abs_zip)
	if err_open != OK:
		return err_open
	for entry_path: String in entries.keys():
		if typeof(entries[entry_path]) == TYPE_PACKED_BYTE_ARRAY:
			var payload: PackedByteArray = entries[entry_path]
			var _es: Error = packer.start_file(entry_path)
			var _ew: Error = packer.write_file(payload)
			var _ee: Error = packer.close_file()
	return packer.close()


func _remove_dir_recursive(abs_dir: String) -> void:
	if not DirAccess.dir_exists_absolute(abs_dir):
		return
	var d: DirAccess = DirAccess.open(abs_dir)
	if d == null:
		return
	var _lb: Error = d.list_dir_begin()
	var item: String = d.get_next()
	while not item.is_empty():
		if item != "." and item != "..":
			var full: String = abs_dir.path_join(item)
			if d.current_is_dir():
				_remove_dir_recursive(full)
			else:
				var _rf: Error = DirAccess.remove_absolute(full)
		item = d.get_next()
	d.list_dir_end()
	var _rd: Error = DirAccess.remove_absolute(abs_dir)
