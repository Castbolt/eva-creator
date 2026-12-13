class_name EvaShortcutsDialog
extends AcceptDialog
## Help → Keyboard and gestures (F1): read-only list of shortcuts and touchpad gestures.

## Groups of [keys, action] rows (spec §15.8). Keys are not translated; actions and group
## titles are msgids. Joiners `+`, `/` and `…` in the keys split the chips.
const GROUPS: Array[Array] = [
	[
		"File",
		[
			["Ctrl+N", "New project"],
			["Ctrl+O", "Open project…"],
			["Ctrl+S", "Save project"],
			["Ctrl+Shift+S", "Save as…"],
			["Ctrl+E", "Export scenario folder…"],
		],
	],
	[
		"Edit",
		[
			["Ctrl+Z", "Undo"],
			["Ctrl+Shift+Z / Ctrl+Y", "Redo"],
			["Delete / Backspace", "Delete selected node"],
			["F7", "Validate scenario"],
		],
	],
	[
		"Canvas",
		[
			["Shift+A", "Add node at the mouse pointer"],
			[
				"1 … 6",
				"Add Speech / Choice / Branch / Set variable / Command / End (canvas focused)",
			],
			["Shift+1", "Fit all nodes"],
			["Shift+2", "Zoom to selection"],
			["Double-click node", "Zoom to node"],
			["M", "Toggle minimap"],
			["Ctrl+Shift+L", "Auto layout"],
			["H", "Hand tool — drag empty canvas to pan"],
			["Space+drag", "Pan anywhere, nodes included"],
			["Ctrl+=", "Zoom in"],
			["Ctrl+-", "Zoom out"],
			["Ctrl+0", "Reset zoom"],
		],
	],
	[
		"Panels",
		[
			["Ctrl+1", "Episodes"],
			["Ctrl+2", "Actors"],
			["Ctrl+3", "Variables"],
			["Ctrl+4", "Commands"],
			["Ctrl+5", "Issues"],
			["Ctrl+,", "Settings…"],
			["F1", "Keyboard and gestures"],
		],
	],
	[
		"Languages",
		[["Ctrl+L", "Scenario language menu"], ["Alt+L", "Switch to the source language and back"]],
	],
	[
		"Simulator",
		[
			["F5", "Run from start in simulator"],
			["Alt+Left / Alt+Right", "Simulator: step back / next line"],
		],
	],
	[
		"Touchpad",
		[["Two fingers", "Scroll the canvas"], ["Ctrl+two fingers / pinch", "Zoom the canvas"]],
	],
]
const WIDTH: int = 640
const KEYS_COL_W: float = 232.0
const COL_GAP: int = 24
const ROW_MIN_H: float = 28.0
const CHIP_H: float = 20.0
const JOINERS: String = "+/…"
## Verbal action/gesture chips translated in UI locales; hardware key names stay Latin (R-P1-04).
const TRANSLATABLE_CHIPS: Array[String] = [
	"Double-click node",
	"drag",
	"Two fingers",
	"two fingers",
	"pinch",
]

var _key_rows: Array[String] = []


func _init() -> void:
	name = "ShortcutsDialog"
	title = "Keyboard and gestures"
	ok_button_text = "Close"
	exclusive = true
	transient = true


func _ready() -> void:
	# Capped by the window: the list scrolls so Close stays visible.
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = "ShortcutScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var pad: MarginContainer = MarginContainer.new()
	pad.name = "BodyMargin"
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		pad.add_theme_constant_override(side, EvaEditorTheme.SP_24)
	scroll.add_child(pad)
	var body: VBoxContainer = VBoxContainer.new()
	body.name = "ShortcutGroups"
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 0)
	pad.add_child(body)
	for gi: int in range(GROUPS.size()):
		var group: Array = GROUPS[gi]
		var group_title: String = group[0]
		var rows: Array = group[1]
		_add_group_header(body, group_title, gi == 0)
		for ri: int in range(rows.size()):
			var row: Array = rows[ri]
			var keys: String = row[0]
			var action: String = row[1]
			_add_row(body, keys, action, ri == rows.size() - 1)
	var _chrome: EvaDialogChrome = EvaDialogChrome.attach(self, EvaDialogChrome.BODY_PAD, scroll)
	var _fit: EvaDialogFit = EvaDialogFit.attach(self, WIDTH, EvaDialogFit.Mode.FIT_CONTENT, scroll)


## Every key column text, in order (tests).
func get_key_rows() -> Array[String]:
	return _key_rows


## Splits `Ctrl+Shift+Z / Ctrl+Y` into chips and joiners.
static func split_keys(keys: String) -> Array[String]:
	var parts: Array[String] = []
	var cur: String = ""
	for ch: String in keys:
		if JOINERS.contains(ch):
			if not cur.strip_edges().is_empty():
				parts.append(cur.strip_edges())
			parts.append(ch)
			cur = ""
		else:
			cur += ch
	if not cur.strip_edges().is_empty():
		parts.append(cur.strip_edges())
	return parts


func _add_group_header(parent: VBoxContainer, text: String, first: bool) -> void:
	if not first:
		var gap: Control = Control.new()
		gap.custom_minimum_size = Vector2(0.0, float(EvaEditorTheme.SP_16))
		parent.add_child(gap)
	var lbl: Label = Label.new()
	lbl.name = "Group_%s" % text
	lbl.text = text
	lbl.uppercase = true
	lbl.add_theme_font_override("font", EvaEditorTheme.caps_font())
	lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_CAPS)
	lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	parent.add_child(lbl)
	var below: Control = Control.new()
	below.custom_minimum_size = Vector2(0.0, float(EvaEditorTheme.SP_8))
	parent.add_child(below)


func _add_row(parent: VBoxContainer, keys: String, action: String, last: bool) -> void:
	_key_rows.append(keys)
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Row%d" % _key_rows.size()
	row.custom_minimum_size = Vector2(0.0, ROW_MIN_H)
	row.add_theme_constant_override("separation", COL_GAP)
	var chips: HBoxContainer = HBoxContainer.new()
	chips.name = "Keys"
	chips.custom_minimum_size = Vector2(KEYS_COL_W, 0.0)
	chips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chips.add_theme_constant_override("separation", EvaEditorTheme.SP_4)
	for part: String in split_keys(keys):
		if part.length() == 1 and JOINERS.contains(part):
			chips.add_child(_make_joiner(part))
		else:
			chips.add_child(_make_chip(part))
	row.add_child(chips)
	var act_lbl: Label = Label.new()
	act_lbl.name = "Action"
	act_lbl.text = action
	act_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	act_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	act_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	act_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	act_lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_PRIMARY)
	row.add_child(act_lbl)
	parent.add_child(row)
	if not last:
		var rule: ColorRect = ColorRect.new()
		rule.color = EvaEditorTheme.BORDER_SUBTLE
		rule.custom_minimum_size = Vector2(0.0, 1.0)
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(rule)


func _make_chip(text: String) -> PanelContainer:
	var chip: PanelContainer = PanelContainer.new()
	chip.name = "KeyChip"
	chip.custom_minimum_size = Vector2(0.0, CHIP_H)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.add_theme_stylebox_override(
		"panel",
		EvaEditorTheme.make_flat_box(
			EvaEditorTheme.BG_BASE,
			EvaEditorTheme.BORDER_SUBTLE,
			1,
			0,
			4,
			0,
		),
	)
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.auto_translate_mode = (
		Node.AUTO_TRANSLATE_MODE_INHERIT
		if TRANSLATABLE_CHIPS.has(text)
		else Node.AUTO_TRANSLATE_MODE_DISABLED
	)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", EvaEditorTheme.mono_font())
	lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_DATA)
	lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_PRIMARY)
	chip.add_child(lbl)
	return chip


func _make_joiner(text: String) -> Label:
	var lbl: Label = Label.new()
	lbl.name = "Joiner"
	lbl.text = text
	lbl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	lbl.add_theme_font_override("font", EvaEditorTheme.mono_font())
	lbl.add_theme_font_size_override("font_size", EvaEditorTheme.FONT_DATA)
	lbl.add_theme_color_override("font_color", EvaEditorTheme.TEXT_MUTED)
	return lbl


func get_row_count() -> int:
	return _key_rows.size()
