class_name EvaAboutDialog
extends AcceptDialog
## Help → About Eva Creator.

signal version_info_copied()

const REPO_URL: String = "https://github.com/Castbolt/eva-creator"
const REPO_LABEL: String = "github.com/Castbolt/eva-creator"
const APP_ICON_PATH: String = "res://assets/icon/eva-creator.svg"
const ACTION_COPY: StringName = &"copy_version"

var _version_lbl: Label = null
var _copy_btn: Button = null


func _init() -> void:
	name = "AboutDialog"
	title = "About Eva Creator"
	ok_button_text = "Close"
	exclusive = true
	transient = true


func _ready() -> void:
	var ok_btn: Button = get_ok_button()
	ok_btn.focus_mode = Control.FOCUS_ALL
	ok_btn.theme_type_variation = EvaEditorTheme.VAR_PRIMARY_BUTTON
	ok_btn.custom_minimum_size = Vector2(88.0, float(EvaEditorTheme.CONTROL_H))
	_copy_btn = add_button("Copy version info", true, String(ACTION_COPY))
	_copy_btn.name = "CopyVersionButton"
	_copy_btn.icon = EvaEditorTheme.icon("copy")
	_copy_btn.focus_mode = Control.FOCUS_ALL
	_copy_btn.custom_minimum_size = Vector2(0.0, float(EvaEditorTheme.CONTROL_H))
	var _cc: int = custom_action.connect(_on_custom_action)
	_build()


## Plain-text version line, e.g. "Eva Creator 0.4.0 / Godot 4.7.2.stable / Linux / GL Compatibility".
static func version_info() -> String:
	return "Eva Creator %s / Godot %s / %s / %s" % [
		EditorMain.APP_VERSION,
		_godot_version(),
		OS.get_name(),
		_renderer_name(),
	]


func get_text_content() -> String:
	var parts: Array[String] = []
	_collect_text(self, parts)
	return "\n".join(PackedStringArray(parts))


func _collect_text(node: Node, parts: Array[String]) -> void:
	if node is Label:
		parts.append((node as Label).text)
	elif node is Button:
		parts.append((node as Button).text)
	for child: Node in node.get_children():
		_collect_text(child, parts)


func _build() -> void:
	var root: VBoxContainer = VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	root.custom_minimum_size = Vector2(420.0, 0.0)
	add_child(root)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	root.add_child(row)

	var app_icon: TextureRect = TextureRect.new()
	app_icon.texture = load(APP_ICON_PATH) as Texture2D
	app_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	app_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	app_icon.custom_minimum_size = Vector2(72.0, 72.0)
	app_icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(app_icon)

	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var name_lbl: Label = Label.new()
	name_lbl.text = "Eva Creator"
	name_lbl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	name_lbl.add_theme_font_override("font", EvaEditorTheme.bold_font())
	name_lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_SIZE_DIALOG_TITLE)
	col.add_child(name_lbl)
	_version_lbl = Label.new()
	_version_lbl.name = "VersionLabel"
	_version_lbl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_version_lbl.add_theme_font_override("font", EvaEditorTheme.mono_font())
	_version_lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_SIZE_SMALL)
	col.add_child(_version_lbl)
	var desc: Label = Label.new()
	desc.text = "Visual scenario editor for branching visual novels."
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(310.0, 0.0)
	col.add_child(desc)
	var tech: Label = Label.new()
	tech.text = "Godot %s · %s · %s" % [_godot_version_short(), OS.get_name(), _renderer_name()]
	tech.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	tech.add_theme_font_override("font", EvaEditorTheme.mono_font())
	tech.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_SIZE_SMALL)
	tech.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	col.add_child(tech)
	var lic: Label = Label.new()
	lic.text = "MIT License · Lucide (ISC) · IBM Plex / Archivo (OFL)"
	lic.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_SIZE_SMALL)
	lic.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	col.add_child(lic)
	var link: Button = Button.new()
	link.name = "RepoLink"
	link.text = REPO_LABEL
	link.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	link.icon = EvaEditorTheme.icon("external-link")
	link.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	link.theme_type_variation = EvaEditorTheme.VAR_LINK_BUTTON
	link.focus_mode = Control.FOCUS_ALL
	link.alignment = HORIZONTAL_ALIGNMENT_LEFT
	link.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var _cl: int = link.pressed.connect(
		func() -> void:
			var err: Error = OS.shell_open(REPO_URL)
			if err != OK:
				push_warning("Could not open %s (%d)" % [REPO_URL, err]),
	)
	col.add_child(link)

	var brand_sep: HSeparator = HSeparator.new()
	root.add_child(brand_sep)

	var brand_row: HBoxContainer = HBoxContainer.new()
	brand_row.name = "BrandAnchor"
	brand_row.add_theme_constant_override("separation", 10)
	brand_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	root.add_child(brand_row)

	var brand_mark: TextureRect = TextureRect.new()
	brand_mark.name = "CastboltMark"
	brand_mark.texture = load(EvaEditorTheme.CASTBOLT_MARK_PATH) as Texture2D
	brand_mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	brand_mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	brand_mark.custom_minimum_size = Vector2(28.0, 28.0)
	brand_mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	brand_row.add_child(brand_mark)

	var brand_text: VBoxContainer = VBoxContainer.new()
	brand_text.add_theme_constant_override("separation", 1)
	brand_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	brand_row.add_child(brand_text)

	var wordmark: Label = Label.new()
	wordmark.name = "CastboltWordmark"
	wordmark.text = "CASTBOLT"
	wordmark.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	wordmark.add_theme_font_override("font", EvaEditorTheme.brand_font())
	wordmark.add_theme_font_size_override("font_size", 14)
	wordmark.add_theme_color_override("font_color", EvaEditorTheme.TEXT_PRIMARY)
	brand_text.add_child(wordmark)

	var tagline: Label = Label.new()
	tagline.name = "CastboltTagline"
	tagline.text = "GAMES & DEV TOOLS"
	tagline.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	tagline.add_theme_font_override("font", EvaEditorTheme.mono_font())
	tagline.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_SIZE_CAPS)
	tagline.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	brand_text.add_child(tagline)

	refresh_texts()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh_texts()


func refresh_texts() -> void:
	if _version_lbl != null:
		_version_lbl.text = tr("Version %s") % EditorMain.APP_VERSION


func _on_custom_action(action: StringName) -> void:
	if action != ACTION_COPY:
		return
	DisplayServer.clipboard_set(version_info())
	version_info_copied.emit()


static func _godot_version() -> String:
	var info: Dictionary = Engine.get_version_info()
	return "%s.%s" % [_godot_version_short(), EvaJsonUtil.get_str(info, "status", "stable")]


static func _godot_version_short() -> String:
	var info: Dictionary = Engine.get_version_info()
	var ver: String = "%d.%d" % [
		EvaJsonUtil.get_int(info, "major", 4),
		EvaJsonUtil.get_int(info, "minor", 0),
	]
	var patch: int = EvaJsonUtil.get_int(info, "patch", 0)
	if patch > 0:
		ver += ".%d" % patch
	return ver


static func _renderer_name() -> String:
	var method: String = str(ProjectSettings.get_setting("rendering/renderer/rendering_method", ""))
	match method:
		"gl_compatibility":
			return "GL Compatibility"
		"mobile":
			return "Mobile"
		"forward_plus":
			return "Forward+"
		_:
			return method
