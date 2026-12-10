extends SceneTree


func _initialize() -> void:
	_run()


func _run() -> void:
	var ed: EditorMain = (load("res://scenes/editor_main.tscn") as PackedScene).instantiate() as EditorMain
	ed.settings_path = ProjectSettings.globalize_path("user://qa4_about_min.cfg")
	root.add_child(ed)
	for _i: int in range(10):
		await process_frame
	print("qa4min: window=%s" % ed.get_window().size)
	ed.open_about_dialog()
	for _i: int in range(5):
		await process_frame
	var d: EvaAboutDialog = ed.get_about_dialog()
	print("qa4min: about size=%s min=%s" % [d.size, d.get_contents_minimum_size()])
	await RenderingServer.frame_post_draw
	var _s: Error = root.get_texture().get_image().save_png(
		"/tmp/claude-1000/s/769006345233/scratchpad/about_min.png"
	)
	quit(0)
