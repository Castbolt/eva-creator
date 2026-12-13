class_name EvaFileDialogStyle
extends RefCounted
## Spec §15.7 (P1-07): features, theme and layout of the embedded FileDialog. The engine builds
## the dialog from unnamed internal nodes, so the walk below finds them by type and tooltip.

const LIST_ICON_PX: int = 16
## Content starts h_separation / 2 = 8 px from the row edge (2 px ACCENT bar + 6 px gap, §15.9).
const LIST_H_SEPARATION: int = 16
const FILTER_MIN_W: float = 200.0
const FILTER_MAX_W: float = 340.0
const FILTER_CHROME_W: float = 52.0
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
			_move_filter_to_footer(dlg, node as OptionButton, chrome)
		elif node is HSplitContainer:
			_collapse_sidebar_split(node as HSplitContainer)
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
		elif (
			node is Label
			and (node.get_parent() is HBoxContainer or node.get_parent() is GridContainer)
		):
			# Field labels: Path:, Directories & Files:, Filter:, File:.
			var lbl: Label = node as Label
			lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_LABEL)
			lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	# Mockup 06: the hidden-files eye sits in the path row after Refresh.
	if nav_row != null and hidden_btn != null and reload_btn != null:
		hidden_btn.get_parent().remove_child(hidden_btn)
		reload_btn.add_sibling(hidden_btn)
	_apply_file_input_gap(dlg, nav_row)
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
	var selected: StyleBoxFlat = EvaEditorTheme.selected_row_box()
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
	list.add_theme_constant_override("h_separation", LIST_H_SEPARATION)
	list.add_theme_constant_override("v_separation", EvaEditorTheme.list_row_v_separation())


## Hides the empty Favorites/Recent sidebar and its 1 px dragger seam (R-P1-02).
static func _collapse_sidebar_split(split: HSplitContainer) -> void:
	split.dragger_visibility = SplitContainer.DRAGGER_HIDDEN_COLLAPSED
	split.add_theme_constant_override("separation", 0)
	for child: Node in split.get_children(true):
		if child is VSplitContainer:
			(child as VSplitContainer).visible = false


## Ensures at least SP_12 (12 px) between field labels (File:, Filter:) and their LineEdit
## so the 2 px focus ring never touches the colon (F-P1-02 / R-P1-02).
static func _apply_file_input_gap(dlg: FileDialog, nav_row: HBoxContainer) -> void:
	for node: Node in _internal_descendants(dlg):
		if node == nav_row:
			continue
		if node is HBoxContainer and _is_label_input_row(node as HBoxContainer):
			(node as HBoxContainer).add_theme_constant_override("separation", EvaEditorTheme.SP_12)
		elif node is GridContainer and _has_label_and_edit(node as GridContainer):
			(
				node as GridContainer
			).add_theme_constant_override("h_separation", EvaEditorTheme.SP_12)
	var file_edit: LineEdit = dlg.get_line_edit()
	if file_edit == null:
		return
	var cur: Node = file_edit.get_parent()
	while cur != null and cur != dlg:
		if cur is GridContainer:
			(cur as GridContainer).add_theme_constant_override("h_separation", EvaEditorTheme.SP_12)
			break
		if cur is HBoxContainer and cur != nav_row:
			(cur as HBoxContainer).add_theme_constant_override("separation", EvaEditorTheme.SP_12)
			if _has_label_descendant(cur):
				break
		cur = cur.get_parent()


## True for compact "Label: [LineEdit]" rows (File:, Filter:) that need >= 12 px clearance so
## the 2 px LineEdit focus ring never touches the label colon (R-P1-02).
static func _is_label_input_row(row: HBoxContainer) -> bool:
	var has_label: bool = false
	var has_edit: bool = false
	var visible_count: int = 0
	for child: Node in row.get_children(true):
		if not (child is Control):
			continue
		var ctrl: Control = child as Control
		if ctrl is Label:
			has_label = true
		elif ctrl is LineEdit:
			has_edit = true
		if ctrl.visible:
			visible_count += 1
	return has_label and has_edit and visible_count <= 2


static func _has_label_and_edit(container: Container) -> bool:
	var has_label: bool = false
	var has_edit: bool = false
	for child: Node in container.get_children(true):
		if child is Label:
			has_label = true
		elif child is LineEdit:
			has_edit = true
	return has_label and has_edit


static func _has_label_descendant(root: Node) -> bool:
	for child: Node in root.get_children(true):
		if child is Label:
			return true
	return false


static func _move_filter_to_footer(
	dlg: FileDialog,
	filter: OptionButton,
	chrome: EvaDialogChrome,
) -> void:
	var meta: HBoxContainer = chrome.get_footer_meta()
	filter.get_parent().remove_child(filter)
	filter.custom_minimum_size = Vector2(FILTER_MIN_W, 0.0)
	filter.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	filter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	filter.clip_text = true
	filter.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	filter.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_LABEL)
	filter.fit_to_longest_item = false
	meta.add_child(filter)
	var fit_cb: Callable = func() -> void:
		fit_filter_width(filter)
	var _cp: int = dlg.about_to_popup.connect(fit_cb)
	var _cv: int = dlg.visibility_changed.connect(
		func() -> void:
			if dlg.visible:
				fit_filter_width(filter),
	)
	var _cs: int = filter.item_selected.connect(
		func(_idx: int) -> void:
			fit_filter_width(filter),
	)
	fit_filter_width(filter)


## Sizes the footer filter OptionButton to fit its longest label within [200, 340] px (R-P2-06).
static func fit_filter_width(filter: OptionButton) -> void:
	if filter == null or not is_instance_valid(filter):
		return
	var font: Font = EvaEditorTheme.base_font()
	var fsize: int = EvaEditorTheme.FONT_LABEL
	var max_text_w: float = 0.0
	for i: int in range(filter.item_count):
		var txt: String = filter.get_item_text(i)
		if filter.can_auto_translate():
			txt = filter.atr(txt)
		var w: float = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fsize).x
		max_text_w = maxf(max_text_w, w)
	var want_w: float = clampf(ceilf(max_text_w) + FILTER_CHROME_W, FILTER_MIN_W, FILTER_MAX_W)
	filter.custom_minimum_size = Vector2(want_w, 0.0)
