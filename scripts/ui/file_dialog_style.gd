class_name EvaFileDialogStyle
extends RefCounted
## Spec §15.7 (P1-07): features, theme and layout of the embedded FileDialog. The engine builds
## the dialog from unnamed internal nodes, so the walk below finds them by type and tooltip.

const LIST_ICON_PX: int = 16
const FILTER_W: float = 200.0
const NAV_BTN: float = 28.0
## Tooltips of the internal buttons (engine msgids) that identify each one.
const TIP_HIDDEN: String = "Toggle the visibility of hidden files."
const TIP_RELOAD: String = "Refresh files."
const TIP_CREATE: String = "Create a new folder."
const NAV_TIPS: Array[String] = [
	"Go to previous folder.",
	"Go to next folder.",
	"Go to parent folder.",
	TIP_RELOAD,
	TIP_HIDDEN,
	TIP_CREATE,
]


## Engine icons → Lucide (16 px) and the icon colours of the `FileDialog` type.
static func add_theme_items(theme: Theme) -> void:
	var icons: Dictionary[String, String] = {
		"folder": "folder",
		"file": "file",
		"parent_folder": "arrow-up",
		"back_folder": "chevron-left",
		"forward_folder": "chevron-right",
		"reload": "refresh-cw",
		"toggle_hidden": "eye",
		"create_folder": "folder-plus",
	}
	for item: String in icons:
		theme.set_icon(item, "FileDialog", EvaEditorTheme.icon_sized(icons[item], LIST_ICON_PX))
	theme.set_color("folder_icon_color", "FileDialog", EvaEditorTheme.ICON_NORMAL)
	theme.set_color("file_icon_color", "FileDialog", EvaEditorTheme.ICON_NORMAL)
	theme.set_color("file_disabled_color", "FileDialog", EvaEditorTheme.TEXT_FAINT)


## `can_create_folder`: Save and the two export dialogs; never for open / import dialogs.
static func apply(dlg: FileDialog, chrome: EvaDialogChrome, can_create_folder: bool) -> void:
	dlg.use_native_dialog = false
	dlg.favorites_enabled = false
	dlg.recent_list_enabled = false
	dlg.layout_toggle_enabled = false
	dlg.display_mode = FileDialog.DISPLAY_LIST
	dlg.file_filter_toggle_enabled = false
	dlg.file_sort_options_enabled = false
	dlg.deleting_enabled = false
	dlg.hidden_files_toggle_enabled = true
	dlg.folder_creation_enabled = can_create_folder
	dlg.overwrite_warning_enabled = true
	_style_internals(dlg, chrome)


static func _style_internals(dlg: FileDialog, chrome: EvaDialogChrome) -> void:
	var nav_row: HBoxContainer = null
	var reload_btn: Button = null
	var hidden_btn: Button = null
	for node: Node in _internal_descendants(dlg):
		if node is OptionButton:
			_move_filter_to_footer(node as OptionButton, chrome)
		elif node is MenuButton:
			# The path history drop-down next to the path field (not in mockup 06).
			var mb: MenuButton = node as MenuButton
			if mb.get_parent() is HBoxContainer and mb.tooltip_text.is_empty():
				(mb.get_parent() as Control).visible = false
		elif node is Button:
			var btn: Button = node as Button
			if NAV_TIPS.has(btn.tooltip_text):
				btn.theme_type_variation = EvaEditorTheme.VAR_INLINE_TOOL_BUTTON
				btn.custom_minimum_size = Vector2(NAV_BTN, NAV_BTN)
				btn.flat = true
			if btn.tooltip_text == TIP_RELOAD:
				reload_btn = btn
				nav_row = btn.get_parent() as HBoxContainer
			elif btn.tooltip_text == TIP_HIDDEN:
				hidden_btn = btn
		elif node is ItemList:
			_style_list(node as ItemList)
		elif node is VSeparator:
			(node as VSeparator).modulate.a = 0.0
		elif node is Label and node.get_parent() is HBoxContainer:
			# Field labels: Path:, Directories & Files:, Filter:, File:.
			var lbl: Label = node as Label
			lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_LABEL)
			lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	# Mockup 06: the hidden-files eye sits in the path row after Refresh.
	if nav_row != null and hidden_btn != null and reload_btn != null:
		hidden_btn.get_parent().remove_child(hidden_btn)
		reload_btn.add_sibling(hidden_btn)
	for node: Node in _internal_descendants(dlg):
		if node is LineEdit and node.get_parent() == nav_row:
			var path_edit: LineEdit = node as LineEdit
			path_edit.add_theme_font_override("font", EvaEditorTheme.mono_font())
			path_edit.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_DATA)


## Every descendant, including the engine's internal children.
static func _internal_descendants(root_node: Node) -> Array[Node]:
	var out: Array[Node] = []
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		for child: Node in cur.get_children(true):
			if child is Window:
				continue
			out.append(child)
			stack.append(child)
	return out


static func _style_list(list: ItemList) -> void:
	var panel: StyleBoxFlat = EvaEditorTheme.make_flat_box(
		EvaEditorTheme.BG_DEEP,
		EvaEditorTheme.BORDER_STRONG,
		1,
		0,
		1,
		1,
	)
	list.add_theme_stylebox_override("panel", panel)
	list.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var selected: StyleBoxFlat = selected_row_box()
	for state_name: String in [
		"selected",
		"selected_focus",
		"hovered_selected",
		"hovered_selected_focus",
	]:
		list.add_theme_stylebox_override(state_name, selected)
	list.add_theme_stylebox_override(
		"hovered",
		EvaEditorTheme.make_flat_box(EvaEditorTheme.SURFACE_SELECTED, Color.TRANSPARENT, 0, 0),
	)
	list.add_theme_color_override("guide_color", Color.TRANSPARENT)
	list.fixed_icon_size = Vector2i(LIST_ICON_PX, LIST_ICON_PX)
	list.add_theme_constant_override("icon_margin", EvaEditorTheme.SP_8)
	list.add_theme_constant_override("h_separation", EvaEditorTheme.SP_8)
	var font_h: float = EvaEditorTheme.base_font().get_height(EvaEditorTheme.FONT_BODY)
	var content_h: int = ceili(maxf(font_h, float(LIST_ICON_PX)))
	list.add_theme_constant_override("v_separation", maxi(0, EvaEditorTheme.LIST_ROW_H - content_h))


## Selected row: SURFACE_SELECTED fill and a 2 px ACCENT bar on the left (§15.9).
static func selected_row_box() -> StyleBoxFlat:
	var sb: StyleBoxFlat = EvaEditorTheme.make_flat_box(
		EvaEditorTheme.SURFACE_SELECTED,
		Color.TRANSPARENT,
		0,
		0,
	)
	sb.border_color = EvaEditorTheme.ACCENT
	sb.border_width_left = 2
	return sb


static func _move_filter_to_footer(filter: OptionButton, chrome: EvaDialogChrome) -> void:
	var meta: HBoxContainer = chrome.get_footer_meta()
	filter.get_parent().remove_child(filter)
	filter.custom_minimum_size = Vector2(FILTER_W, 0.0)
	filter.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	filter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	filter.clip_text = true
	filter.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	filter.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_LABEL)
	filter.fit_to_longest_item = false
	meta.add_child(filter)
