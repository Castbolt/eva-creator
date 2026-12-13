class_name ProjectLanguagesDialog
extends ConfirmationDialog
## Modal dialog to add, reorder, relabel, delete and choose the source language of a project
## (spec §15.18.5). Edits a working copy; nothing touches the project until Apply.

signal languages_applied(new_languages: Array[EvaLanguage], new_source: String)

const WIDTH: int = 640
const MAX_H: int = 760
const CONFIRM_WIDTH: int = 480
const SOURCE_OPT_W: float = 240.0
const ROW_H: float = 40.0
const CODE_CHIP_W: float = 72.0
const CODE_CHIP_H: float = 24.0
const SOURCE_SLOT_W: float = 80.0
const ADD_CODE_W: float = 120.0

var _project: StoryProject = null
var _orig_snapshot: Array[Dictionary] = []
var _orig_source: String = ""
var _draft: Array[EvaLanguage] = []
var _draft_source: String = ""
var _pending_delete_code: String = ""

var _chrome: EvaDialogChrome = null
var _fit: EvaDialogFit = null
var _body_scroll: ScrollContainer = null
var _source_opt: OptionButton = null
var _source_hint: Label = null
var _list_count: Label = null
var _rows_vbox: VBoxContainer = null
var _add_code_edit: LineEdit = null
var _add_label_edit: LineEdit = null
var _add_btn: Button = null
var _add_error_row: HBoxContainer = null
var _add_error: Label = null
var _footer_meta_lbl: Label = null

var _delete_confirm: ConfirmationDialog = null
var _delete_heading: Label = null
var _delete_body: Label = null
var _delete_hint: Label = null


func _init() -> void:
	name = "ProjectLanguagesDialog"
	title = "Project languages"
	ok_button_text = "Apply"
	cancel_button_text = "Cancel"
	exclusive = true
	transient = true


func _ready() -> void:
	_build_ui()
	_chrome = EvaDialogChrome.attach(self, EvaDialogChrome.BODY_PAD, _body_scroll)
	_chrome.initial_focus = _source_opt
	_build_footer_meta()
	_build_delete_confirm()
	_fit = EvaDialogFit.attach(self, WIDTH, EvaDialogFit.Mode.FIT_CONTENT, _body_scroll, MAX_H)
	var _cc: int = confirmed.connect(_on_apply_confirmed)
	var _ci: int = window_input.connect(_on_dialog_window_input)
	_refresh_static_texts()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_static_texts()
		_refresh_all()


func open_for_project(project: StoryProject) -> void:
	_project = project
	_orig_snapshot.clear()
	_draft.clear()
	if _project != null:
		for lang: EvaLanguage in _project.languages:
			var copy_lang: EvaLanguage = EvaLanguage.create(lang.code, lang.label)
			_draft.append(copy_lang)
			_orig_snapshot.append({ "code": lang.code, "label": lang.label })
		_orig_source = _project.source_language
		_draft_source = _project.source_language
	else:
		_orig_source = ""
		_draft_source = ""
	if _add_code_edit != null:
		_add_code_edit.text = ""
	if _add_label_edit != null:
		_add_label_edit.text = ""
	_set_add_error("")
	_refresh_all()
	popup_centered()


func get_delete_confirmation() -> ConfirmationDialog:
	return _delete_confirm


func get_working_codes() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for entry: EvaLanguage in _draft:
		var _a: bool = out.append(entry.code)
	return out


func _build_ui() -> void:
	_body_scroll = ScrollContainer.new()
	_body_scroll.name = "BodyScroll"
	_body_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_body_scroll)

	var pad: MarginContainer = MarginContainer.new()
	pad.name = "BodyMargin"
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		pad.add_theme_constant_override(side, EvaEditorTheme.SP_24)
	_body_scroll.add_child(pad)

	var col: VBoxContainer = VBoxContainer.new()
	col.name = "BodyColumn"
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 0)
	pad.add_child(col)

	var src_lbl: Label = _make_caption("SourceLabel", "Source language")
	col.add_child(src_lbl)
	col.add_child(_make_gap(EvaEditorTheme.SP_4))

	_source_opt = OptionButton.new()
	_source_opt.name = "SourceLanguageOption"
	_source_opt.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_source_opt.focus_mode = Control.FOCUS_ALL
	_source_opt.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_source_opt.custom_minimum_size = Vector2(SOURCE_OPT_W, float(EvaEditorTheme.CONTROL_H))
	_source_opt.fit_to_longest_item = false
	_source_opt.clip_text = true
	_source_opt.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var _cs: int = _source_opt.item_selected.connect(_on_source_selected)
	col.add_child(_source_opt)
	col.add_child(_make_gap(EvaEditorTheme.SP_4))

	_source_hint = Label.new()
	_source_hint.name = "SourceHint"
	_source_hint.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_source_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_source_hint.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_LABEL)
	_source_hint.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	col.add_child(_source_hint)

	col.add_child(_make_gap(EvaEditorTheme.SP_24))

	var list_head: HBoxContainer = HBoxContainer.new()
	list_head.name = "ListHeaderRow"
	list_head.add_theme_constant_override("separation", EvaEditorTheme.SP_8)
	var list_hdr: Label = Label.new()
	list_hdr.name = "ListHeader"
	list_hdr.text = "LANGUAGES"
	list_hdr.uppercase = true
	list_hdr.theme_type_variation = EvaEditorTheme.VAR_SECTION_HEADER
	list_hdr.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	list_head.add_child(list_hdr)
	_list_count = Label.new()
	_list_count.name = "ListCount"
	_list_count.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_list_count.add_theme_font_override("font", EvaEditorTheme.mono_font())
	_list_count.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_CAPS)
	_list_count.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	list_head.add_child(_list_count)
	col.add_child(list_head)
	col.add_child(_make_gap(EvaEditorTheme.SP_8))

	var list_panel: PanelContainer = PanelContainer.new()
	list_panel.name = "LanguagesList"
	list_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_panel.add_theme_stylebox_override(
		"panel",
		EvaEditorTheme.make_flat_box(
			EvaEditorTheme.BG_BASE,
			EvaEditorTheme.BORDER_SUBTLE,
			1,
			EvaEditorTheme.RADIUS_PANEL,
			0,
			0,
		),
	)
	_rows_vbox = VBoxContainer.new()
	_rows_vbox.name = "LanguagesRows"
	_rows_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows_vbox.add_theme_constant_override("separation", 0)
	list_panel.add_child(_rows_vbox)
	col.add_child(list_panel)

	col.add_child(_make_gap(EvaEditorTheme.SP_16))
	col.add_child(_make_caption("AddLabel", "Add language"))
	col.add_child(_make_gap(EvaEditorTheme.SP_4))

	var add_row: HBoxContainer = HBoxContainer.new()
	add_row.name = "AddRow"
	add_row.add_theme_constant_override("separation", EvaEditorTheme.SP_8)

	_add_code_edit = LineEdit.new()
	_add_code_edit.name = "AddLanguageCodeEdit"
	_add_code_edit.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_add_code_edit.placeholder_text = "de, pt-BR"
	_add_code_edit.custom_minimum_size = Vector2(ADD_CODE_W, float(EvaEditorTheme.CONTROL_H))
	_add_code_edit.add_theme_font_override("font", EvaEditorTheme.mono_font())
	_add_code_edit.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_DATA)
	var _cc1: int = _add_code_edit.text_changed.connect(_on_add_code_changed)
	var _cs1: int = _add_code_edit.text_submitted.connect(
		func(_t: String) -> void:
			_try_add_language(),
	)
	add_row.add_child(_add_code_edit)

	_add_label_edit = LineEdit.new()
	_add_label_edit.name = "AddLanguageLabelEdit"
	_add_label_edit.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_add_label_edit.max_length = EvaLanguage.MAX_LABEL_LENGTH
	_add_label_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add_label_edit.custom_minimum_size = Vector2(0.0, float(EvaEditorTheme.CONTROL_H))
	var _cs2: int = _add_label_edit.text_submitted.connect(
		func(_t: String) -> void:
			_try_add_language(),
	)
	add_row.add_child(_add_label_edit)

	_add_btn = Button.new()
	_add_btn.name = "AddLanguageButton"
	_add_btn.text = "Add"
	_add_btn.icon = EvaEditorTheme.icon_sized("plus", EvaEditorTheme.ICON_SIZE_SMALL)
	_add_btn.focus_mode = Control.FOCUS_ALL
	_add_btn.custom_minimum_size = Vector2(0.0, float(EvaEditorTheme.CONTROL_H))
	_add_btn.disabled = true
	var _ca: int = _add_btn.pressed.connect(_try_add_language)
	add_row.add_child(_add_btn)
	col.add_child(add_row)

	col.add_child(_make_gap(EvaEditorTheme.SP_4))
	# §0.1 C2 (G-01): error message = circle-x 12 px TEXT_ERROR + ivory Label 12 px.
	_add_error_row = HBoxContainer.new()
	_add_error_row.name = "AddLanguageError"
	_add_error_row.add_theme_constant_override("separation", EvaEditorTheme.SP_4)
	_add_error_row.visible = false
	var err_icon: TextureRect = TextureRect.new()
	err_icon.name = "AddLanguageErrorIcon"
	err_icon.texture = EvaEditorTheme.icon_sized("circle-x", 12)
	err_icon.set_meta("icon_name", "circle-x")
	err_icon.custom_minimum_size = Vector2(12.0, 12.0)
	err_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	err_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	err_icon.modulate = EvaEditorTheme.TEXT_ERROR
	_add_error_row.add_child(err_icon)
	_add_error = Label.new()
	_add_error.name = "AddLanguageErrorText"
	_add_error.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add_error.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_add_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_add_error.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_LABEL)
	_add_error.add_theme_color_override("font_color", EvaEditorTheme.TEXT_PRIMARY)
	_add_error_row.add_child(_add_error)
	col.add_child(_add_error_row)


func _build_footer_meta() -> void:
	_footer_meta_lbl = Label.new()
	_footer_meta_lbl.name = "FooterMetaCount"
	_footer_meta_lbl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_footer_meta_lbl.add_theme_font_override("font", EvaEditorTheme.mono_font())
	_footer_meta_lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_DATA)
	_footer_meta_lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	_chrome.get_footer_meta().add_child(_footer_meta_lbl)


func _build_delete_confirm() -> void:
	_delete_confirm = ConfirmationDialog.new()
	_delete_confirm.name = "DeleteLanguageConfirmDialog"
	_delete_confirm.title = "Delete language"
	_delete_confirm.ok_button_text = "Delete language"
	_delete_confirm.cancel_button_text = "Cancel"
	_delete_confirm.exclusive = true
	_delete_confirm.transient = true

	var box: VBoxContainer = VBoxContainer.new()
	box.name = "ConfirmBody"
	box.add_theme_constant_override("separation", EvaEditorTheme.SP_8)

	_delete_heading = Label.new()
	_delete_heading.name = "ConfirmHeading"
	_delete_heading.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_delete_heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_delete_heading.add_theme_font_override("font", EvaEditorTheme.bold_font())
	_delete_heading.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_SECTION)
	_delete_heading.add_theme_color_override("font_color", EvaEditorTheme.TEXT_PRIMARY)
	box.add_child(_delete_heading)

	_delete_body = Label.new()
	_delete_body.name = "ConfirmText"
	_delete_body.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_delete_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_delete_body.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_BODY)
	_delete_body.add_theme_color_override("font_color", EvaEditorTheme.TEXT_PRIMARY)
	box.add_child(_delete_body)

	_delete_hint = Label.new()
	_delete_hint.name = "ConfirmHint"
	_delete_hint.text = "You can undo this with Ctrl+Z after applying."
	_delete_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_delete_hint.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_LABEL)
	_delete_hint.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	box.add_child(_delete_hint)

	_delete_confirm.add_child(box)
	add_child(_delete_confirm)

	var dc_chrome: EvaDialogChrome = EvaDialogChrome.attach(_delete_confirm)
	dc_chrome.initial_focus = _delete_confirm.get_cancel_button()
	dc_chrome.enter_activates_primary = false
	var ok_btn: Button = _delete_confirm.get_ok_button()
	ok_btn.theme_type_variation = EvaEditorTheme.VAR_DESTRUCTIVE_BUTTON
	ok_btn.icon = EvaEditorTheme.icon_sized("trash-2", EvaEditorTheme.ICON_SIZE_SMALL)
	var _dc_fit: EvaDialogFit = EvaDialogFit.attach(_delete_confirm, CONFIRM_WIDTH)
	var _cd: int = _delete_confirm.confirmed.connect(_on_delete_confirmed)


func _refresh_static_texts() -> void:
	if _add_label_edit != null and _add_code_edit != null:
		_sync_add_placeholder()


func _refresh_all() -> void:
	_rebuild_rows()
	_refresh_source_option()
	_refresh_source_hint()
	_refresh_counts_and_apply()
	_sync_add_placeholder()
	if _fit != null and visible:
		_fit.queue_refit()


func _rebuild_rows() -> void:
	if _rows_vbox == null:
		return
	for child: Node in _rows_vbox.get_children():
		_rows_vbox.remove_child(child)
		child.queue_free()

	for i: int in range(_draft.size()):
		if i > 0:
			var sep: ColorRect = ColorRect.new()
			sep.name = "RowSep_%d" % i
			sep.color = EvaEditorTheme.BORDER_SUBTLE
			sep.custom_minimum_size = Vector2(0.0, 1.0)
			sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_rows_vbox.add_child(sep)
		_rows_vbox.add_child(_make_language_row(i, _draft[i]))


func _make_language_row(idx: int, entry: EvaLanguage) -> PanelContainer:
	var code: String = entry.code
	var is_source: bool = code == _draft_source

	var row_panel: PanelContainer = PanelContainer.new()
	row_panel.name = "LanguageRow_%s" % code
	row_panel.custom_minimum_size = Vector2(0.0, ROW_H)
	row_panel.add_theme_stylebox_override(
		"panel",
		EvaEditorTheme.make_empty_box(EvaEditorTheme.SP_8, 0),
	)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.name = "RowContent"
	hbox.add_theme_constant_override("separation", EvaEditorTheme.SP_8)
	row_panel.add_child(hbox)

	var grip: Button = Button.new()
	grip.name = "DragHandle"
	grip.theme_type_variation = EvaEditorTheme.VAR_INLINE_TOOL_BUTTON
	grip.icon = EvaEditorTheme.icon_sized("grip-vertical", EvaEditorTheme.ICON_SIZE_SMALL)
	grip.focus_mode = Control.FOCUS_NONE
	grip.tooltip_text = "Drag to reorder"
	grip.custom_minimum_size = Vector2(
		float(EvaEditorTheme.INLINE_BTN),
		float(EvaEditorTheme.INLINE_BTN),
	)
	grip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	grip.add_theme_color_override("icon_normal_color", EvaEditorTheme.TEXT_MUTED)
	hbox.add_child(grip)

	var chip: PanelContainer = PanelContainer.new()
	chip.name = "CodeChip"
	chip.custom_minimum_size = Vector2(CODE_CHIP_W, CODE_CHIP_H)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.mouse_filter = Control.MOUSE_FILTER_STOP
	chip.tooltip_text = "Language code (BCP 47). It cannot be changed after adding."
	chip.add_theme_stylebox_override(
		"panel",
		EvaEditorTheme.make_flat_box(
			EvaEditorTheme.BG_BASE,
			EvaEditorTheme.BORDER_SUBTLE,
			1,
			EvaEditorTheme.RADIUS_PANEL,
			EvaEditorTheme.SP_8,
			0,
		),
	)
	var chip_lbl: Label = Label.new()
	chip_lbl.name = "CodeLabel"
	chip_lbl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	chip_lbl.text = code.to_upper()
	chip_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chip_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip_lbl.add_theme_font_override("font", EvaEditorTheme.mono_font())
	chip_lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_DATA)
	chip_lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_PRIMARY)
	chip.add_child(chip_lbl)
	hbox.add_child(chip)

	var lbl_edit: LineEdit = LineEdit.new()
	lbl_edit.name = "LabelEdit"
	lbl_edit.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	lbl_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_edit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lbl_edit.custom_minimum_size = Vector2(0.0, float(EvaEditorTheme.CONTROL_H))
	lbl_edit.max_length = EvaLanguage.MAX_LABEL_LENGTH
	lbl_edit.text = entry.label
	lbl_edit.placeholder_text = EvaLanguage.autonym(code)
	var _cl: int = lbl_edit.text_changed.connect(
		func(new_text: String) -> void:
			entry.label = new_text.left(EvaLanguage.MAX_LABEL_LENGTH)
			_refresh_source_option()
			_refresh_counts_and_apply(),
	)
	hbox.add_child(lbl_edit)

	var slot: HBoxContainer = HBoxContainer.new()
	slot.name = "SourceTagSlot"
	slot.custom_minimum_size = Vector2(SOURCE_SLOT_W, CODE_CHIP_H)
	slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slot.alignment = BoxContainer.ALIGNMENT_BEGIN
	if is_source:
		var src_tag: EvaTranslatableTag = EvaTranslatableTag.new(false)
		src_tag.name = "SourceTag"
		src_tag.configure_static("SOURCE")
		slot.add_child(src_tag)
	hbox.add_child(slot)

	var up_btn: Button = Button.new()
	up_btn.name = "MoveUpButton"
	up_btn.theme_type_variation = EvaEditorTheme.VAR_INLINE_TOOL_BUTTON
	up_btn.icon = EvaEditorTheme.icon_sized("arrow-up", EvaEditorTheme.ICON_SIZE_SMALL)
	up_btn.focus_mode = Control.FOCUS_ALL
	up_btn.tooltip_text = "Move up (Alt+Up)"
	up_btn.custom_minimum_size = Vector2(
		float(EvaEditorTheme.INLINE_BTN),
		float(EvaEditorTheme.INLINE_BTN),
	)
	up_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	up_btn.disabled = idx == 0
	var _cu: int = up_btn.pressed.connect(
		func() -> void:
			_move_row(idx, idx - 1, "MoveUpButton"),
	)
	hbox.add_child(up_btn)

	var down_btn: Button = Button.new()
	down_btn.name = "MoveDownButton"
	down_btn.theme_type_variation = EvaEditorTheme.VAR_INLINE_TOOL_BUTTON
	down_btn.icon = EvaEditorTheme.icon_sized("arrow-down", EvaEditorTheme.ICON_SIZE_SMALL)
	down_btn.focus_mode = Control.FOCUS_ALL
	down_btn.tooltip_text = "Move down (Alt+Down)"
	down_btn.custom_minimum_size = Vector2(
		float(EvaEditorTheme.INLINE_BTN),
		float(EvaEditorTheme.INLINE_BTN),
	)
	down_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	down_btn.disabled = idx == _draft.size() - 1
	var _cd: int = down_btn.pressed.connect(
		func() -> void:
			_move_row(idx, idx + 1, "MoveDownButton"),
	)
	hbox.add_child(down_btn)

	var del_btn: Button = Button.new()
	del_btn.name = "DeleteButton"
	del_btn.theme_type_variation = EvaEditorTheme.VAR_INLINE_TOOL_BUTTON
	del_btn.icon = EvaEditorTheme.icon_sized("trash-2", EvaEditorTheme.ICON_SIZE_SMALL)
	del_btn.focus_mode = Control.FOCUS_ALL
	del_btn.custom_minimum_size = Vector2(
		float(EvaEditorTheme.INLINE_BTN),
		float(EvaEditorTheme.INLINE_BTN),
	)
	del_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	del_btn.disabled = is_source
	if is_source:
		del_btn.tooltip_text = (
			"The source language cannot be deleted.\nChoose another source language first."
		)
		del_btn.add_theme_color_override("icon_disabled_color", EvaEditorTheme.ICON_DISABLED)
	else:
		del_btn.tooltip_text = "Delete language"
		del_btn.add_theme_color_override("icon_normal_color", EvaEditorTheme.TEXT_ERROR)
		del_btn.add_theme_color_override("icon_hover_color", EvaEditorTheme.TEXT_ERROR)
		del_btn.add_theme_color_override("icon_focus_color", EvaEditorTheme.TEXT_ERROR)
		del_btn.add_theme_color_override("icon_pressed_color", EvaEditorTheme.TEXT_ERROR)
		var _cdel: int = del_btn.pressed.connect(
			func() -> void:
				_open_delete_confirm(code),
		)
	hbox.add_child(del_btn)
	return row_panel


func _refresh_source_option() -> void:
	if _source_opt == null:
		return
	_source_opt.clear()
	var sel_idx: int = 0
	for i: int in range(_draft.size()):
		var entry: EvaLanguage = _draft[i]
		_source_opt.add_item("%s — %s" % [entry.code.to_upper(), entry.get_display_label()], i)
		_source_opt.set_item_metadata(i, entry.code)
		if entry.code == _draft_source:
			sel_idx = i
	if not _draft.is_empty():
		_source_opt.select(sel_idx)


func _refresh_source_hint() -> void:
	if _source_hint == null:
		return
	var empty_n: int = 0
	if _project != null and _draft_source != _orig_source and not _draft_source.is_empty():
		empty_n = _project.count_empty_line_texts(_draft_source)
	if empty_n > 0:
		var up: String = _draft_source.to_upper()
		_source_hint.text = (
			tr("%s has %d empty texts. They become validation errors while %s is the source.")
			% [up, empty_n, up]
		)
		_source_hint.add_theme_color_override("font_color", EvaEditorTheme.TEXT_WARN)
	else:
		_source_hint.text = tr(
			"Other languages fall back to the source text. An empty source text is an error; a missing translation is a warning."
		)
		_source_hint.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)


func _refresh_counts_and_apply() -> void:
	if _list_count != null:
		_list_count.text = str(_draft.size())
	if _footer_meta_lbl != null:
		_footer_meta_lbl.text = (
			tr("%d of %d languages") % [_draft.size(), EvaLanguage.MAX_LANGUAGES]
		)
	var ok_btn: Button = get_ok_button()
	if ok_btn != null:
		ok_btn.disabled = not _has_changes()


func _has_changes() -> bool:
	if _draft_source != _orig_source:
		return true
	if _draft.size() != _orig_snapshot.size():
		return true
	for i: int in range(_draft.size()):
		var orig: Dictionary = _orig_snapshot[i]
		var cur: EvaLanguage = _draft[i]
		if cur.code != EvaJsonUtil.get_str(orig, "code", ""):
			return true
		var cur_lbl: String = cur.label.strip_edges()
		if cur_lbl.is_empty():
			cur_lbl = EvaLanguage.autonym(cur.code)
		var orig_lbl: String = EvaJsonUtil.get_str(orig, "label", "").strip_edges()
		if orig_lbl.is_empty():
			orig_lbl = EvaLanguage.autonym(cur.code)
		if cur_lbl != orig_lbl:
			return true
	return false


func _on_source_selected(index: int) -> void:
	if index < 0 or index >= _source_opt.item_count:
		return
	var next_src: String = str(_source_opt.get_item_metadata(index))
	if next_src == _draft_source:
		return
	_draft_source = next_src
	_refresh_all()


func _on_add_code_changed(_new_text: String) -> void:
	_set_add_error("")
	_sync_add_placeholder()
	if _add_btn != null and _add_code_edit != null:
		_add_btn.disabled = _add_code_edit.text.strip_edges().is_empty()


func _sync_add_placeholder() -> void:
	if _add_label_edit == null or _add_code_edit == null:
		return
	var norm: String = EvaLanguage.normalize_code(_add_code_edit.text)
	if not norm.is_empty() and EvaLanguage.is_valid_code(norm) and norm != "id":
		_add_label_edit.placeholder_text = EvaLanguage.autonym(norm)
	else:
		_add_label_edit.placeholder_text = tr("Label")


func _set_add_error(msg: String) -> void:
	if _add_error == null or _add_error_row == null or _add_code_edit == null:
		return
	_add_error.text = msg
	_add_error_row.visible = not msg.is_empty()
	if msg.is_empty():
		_add_code_edit.remove_theme_stylebox_override("normal")
	else:
		_add_code_edit.add_theme_stylebox_override(
			"normal",
			EvaEditorTheme.make_flat_box(
				EvaEditorTheme.BG_INPUT,
				EvaEditorTheme.TEXT_ERROR,
				1,
				EvaEditorTheme.RADIUS,
				EvaEditorTheme.SP_8,
				7,
			),
		)
	if _fit != null and visible:
		_fit.queue_refit()


func _try_add_language() -> void:
	var raw: String = _add_code_edit.text.strip_edges()
	if raw.is_empty():
		return
	var code: String = EvaLanguage.normalize_code(raw)
	if code == "id":
		_set_add_error(tr('Use id-ID for Indonesian: "id" is reserved in CSV files.'))
		return
	if not EvaLanguage.is_valid_code(code):
		_set_add_error(tr("Use a language code such as de, pt-BR or zh-Hans."))
		return
	for existing: EvaLanguage in _draft:
		if existing.code.to_lower() == code.to_lower():
			_set_add_error(tr("%s is already in the project.") % code.to_upper())
			return
	if _draft.size() >= EvaLanguage.MAX_LANGUAGES:
		_set_add_error(tr("A project can have up to %d languages.") % EvaLanguage.MAX_LANGUAGES)
		return

	var lbl: String = _add_label_edit.text.strip_edges().left(EvaLanguage.MAX_LABEL_LENGTH)
	if lbl.is_empty():
		lbl = EvaLanguage.autonym(code)
	_draft.append(EvaLanguage.create(code, lbl))
	_add_code_edit.text = ""
	_add_label_edit.text = ""
	_add_btn.disabled = true
	_set_add_error("")
	_refresh_all()
	if _add_code_edit.is_visible_in_tree():
		_add_code_edit.grab_focus()


func _move_row(from_idx: int, to_idx: int, focus_ctrl_name: String = "") -> void:
	if from_idx < 0 or from_idx >= _draft.size() or to_idx < 0 or to_idx >= _draft.size():
		return
	if from_idx == to_idx:
		return
	var moved: EvaLanguage = _draft[from_idx]
	_draft.remove_at(from_idx)
	var _ins: int = _draft.insert(to_idx, moved)
	_refresh_all()
	if not focus_ctrl_name.is_empty():
		var row: Node = _rows_vbox.get_node_or_null("LanguageRow_%s" % moved.code)
		if row != null:
			var target: Control = row.find_child(focus_ctrl_name, true, false) as Control
			if (
				target != null and target.is_visible_in_tree()
				and target.focus_mode != Control.FOCUS_NONE
			):
				if not (target is BaseButton and (target as BaseButton).disabled):
					target.grab_focus()
					return
			var fallback: Control = row.find_child("LabelEdit", true, false) as Control
			if fallback != null and fallback.is_visible_in_tree():
				fallback.grab_focus()


func _open_delete_confirm(code: String) -> void:
	if code == _draft_source:
		return
	var target: EvaLanguage = null
	for entry: EvaLanguage in _draft:
		if entry.code == code:
			target = entry
			break
	if target == null:
		return
	_pending_delete_code = code
	var disp: String = target.get_display_label()
	var n: int = _project.count_texts_in_language(code) if _project != null else 0
	_delete_heading.text = tr("Delete %s — %s?") % [code.to_upper(), disp]
	_delete_body.text = (
		tr_n(
			"%d text in %s will be removed from the project when you apply the changes.",
			"%d texts in %s will be removed from the project when you apply the changes.",
			n,
		)
		% [n, disp]
	)
	_delete_confirm.popup_centered()


func _on_delete_confirmed() -> void:
	if _pending_delete_code.is_empty() or _pending_delete_code == _draft_source:
		return
	for i: int in range(_draft.size() - 1, -1, -1):
		if _draft[i].code == _pending_delete_code:
			_draft.remove_at(i)
			break
	_pending_delete_code = ""
	_refresh_all()


func _on_apply_confirmed() -> void:
	var out: Array[EvaLanguage] = []
	for entry: EvaLanguage in _draft:
		var final_label: String = entry.label.strip_edges().left(EvaLanguage.MAX_LABEL_LENGTH)
		if final_label.is_empty():
			final_label = EvaLanguage.autonym(entry.code)
		out.append(EvaLanguage.create(entry.code, final_label))
	languages_applied.emit(out, _draft_source)


func _on_dialog_window_input(event: InputEvent) -> void:
	var key_ev: InputEventKey = event as InputEventKey
	if key_ev == null or not key_ev.pressed or key_ev.echo:
		return
	if not key_ev.alt_pressed or key_ev.ctrl_pressed or key_ev.meta_pressed or key_ev.shift_pressed:
		return
	if key_ev.keycode != KEY_UP and key_ev.keycode != KEY_DOWN:
		return
	var focus: Control = gui_get_focus_owner()
	if focus == null or _rows_vbox == null or not _rows_vbox.is_ancestor_of(focus):
		return
	var row_idx: int = _find_row_index_for_control(focus)
	if row_idx < 0:
		return
	var delta: int = -1 if key_ev.keycode == KEY_UP else 1
	var target_idx: int = row_idx + delta
	if target_idx >= 0 and target_idx < _draft.size():
		_move_row(row_idx, target_idx, focus.name)
		set_input_as_handled()


func _find_row_index_for_control(ctrl: Control) -> int:
	var cur: Node = ctrl
	while cur != null and cur.get_parent() != _rows_vbox:
		cur = cur.get_parent()
	if cur == null:
		return -1
	var row_name: String = cur.name
	if not row_name.begins_with("LanguageRow_"):
		return -1
	var code: String = row_name.substr("LanguageRow_".length())
	for i: int in range(_draft.size()):
		if _draft[i].code == code:
			return i
	return -1


static func _make_caption(node_name: String, text: String) -> Label:
	var lbl: Label = Label.new()
	lbl.name = node_name
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_LABEL)
	lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	return lbl


static func _make_gap(px: int) -> Control:
	var gap: Control = Control.new()
	gap.custom_minimum_size = Vector2(0.0, float(px))
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return gap
