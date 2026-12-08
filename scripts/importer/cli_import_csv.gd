extends SceneTree


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() < 2:
		printerr(
			"Usage: --script res://scripts/importer/cli_import_csv.gd -- <in.csv> <out.story.json>"
		)
		quit(1)
		return

	var csv_path: String = args[0]
	var out_path: String = args[1]
	var proj_name: String = args[2] if args.size() >= 3 else "Imported Story"
	var import_res: Dictionary = CsvEpisodeImporter.import_from_file_detailed(csv_path, proj_name)
	var proj: StoryProject = null
	if import_res.has("project") and import_res["project"] is StoryProject:
		proj = import_res["project"]
	if not EvaJsonUtil.get_bool(import_res, "ok", false) or proj == null:
		printerr(
			"Failed to import CSV: %s (%s)"
			% [csv_path, EvaJsonUtil.get_str(import_res, "error", "unknown error")]
		)
		quit(1)
		return

	var abs_out: String = ProjectSettings.globalize_path(out_path)
	var parent_dir: String = abs_out.get_base_dir()
	var mk_err: Error = DirAccess.make_dir_recursive_absolute(parent_dir)
	if mk_err != OK:
		printerr("Failed to create directory: %s" % parent_dir)
		quit(1)
		return

	var save_err: Error = proj.save_to_file(abs_out)
	if save_err != OK:
		printerr("Failed to save project: %s (err=%d)" % [out_path, save_err])
		quit(1)
		return

	var issues: Array[Dictionary] = EvaGraphValidator.validate_project(proj)
	var errs: int = EvaGraphValidator.count_by_severity(issues, EvaGraphValidator.SEVERITY_ERROR)
	var warns: int = EvaGraphValidator.count_by_severity(issues, EvaGraphValidator.SEVERITY_WARNING)
	print(
		"Imported %s -> %s (nodes=%d, conns=%d, errors=%d, warnings=%d)"
		% [
			csv_path,
			out_path,
			proj.episodes[0].nodes.size(),
			proj.episodes[0].connections.size(),
			errs,
			warns,
		]
	)
	for item: Dictionary in issues:
		print(
			"  [%s] %s (%s): %s"
			% [
				EvaJsonUtil.get_str(item, "severity", ""),
				EvaJsonUtil.get_str(item, "code", ""),
				EvaJsonUtil.get_str(item, "node_id", ""),
				EvaJsonUtil.get_str(item, "message", ""),
			]
		)
	quit(0 if errs == 0 else 1)
