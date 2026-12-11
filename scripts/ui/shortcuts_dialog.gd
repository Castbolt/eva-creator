class_name EvaShortcutsDialog
extends AcceptDialog
## Help → Keyboard and gestures (F1): read-only list of shortcuts and touchpad gestures.

## Pairs of [keys, action]; keys are not translated, actions are msgids.
const ROWS: Array[Array] = [
	["Ctrl+N", "New project"],
	["Ctrl+O", "Open project…"],
	["Ctrl+S", "Save project"],
	["Ctrl+Shift+S", "Save as…"],
	["Ctrl+E", "scenario/ folder…"],
	["Ctrl+Z", "Undo"],
	["Ctrl+Shift+Z / Ctrl+Y", "Redo"],
	["F7", "Validate scenario"],
	["F5", "Run from start in simulator"],
	["Ctrl+,", "Settings…"],
	["F1", "Keyboard and gestures"],
	["Shift+A", "Add node at the mouse pointer"],
	["1 … 6", "Add Speech / Choice / Branch / Set variable / Command / End (canvas focused)"],
	["Delete / Backspace", "Delete selected node"],
	["Ctrl+Shift+L", "Auto layout"],
	["H", "Hand tool — drag empty canvas to pan"],
	["Space + drag", "Pan anywhere, nodes included"],
	["Shift+1", "Fit all nodes"],
	["Ctrl+= / Ctrl+- / Ctrl+0", "Zoom in / Zoom out / Reset zoom"],
	["Ctrl+1 … Ctrl+5", "Episodes · Actors · Variables · Commands · Issues"],
	["Alt+Left / Alt+Right", "Simulator: step back / next line"],
	["Two fingers", "Scroll the canvas"],
	["Ctrl + two fingers / pinch", "Zoom the canvas"],
]
## Preferred width: every row on one line in EN and RU on a large window. Narrower windows cap
## the dialog and the action column wraps instead of being cut at the dialog edge.
const WIDTH: int = 880
## Narrowest action column before wrapping stops shrinking it.
const ACTION_MIN_W: float = 200.0


func _init() -> void:
	name = "ShortcutsDialog"
	title = "Keyboard and gestures"
	ok_button_text = "Close"
	exclusive = true
	transient = true


func _ready() -> void:
	# The list is taller than a 1280x800 window at 150 %; it scrolls so Close stays visible.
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
	var grid: GridContainer = GridContainer.new()
	grid.name = "ShortcutGrid"
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 6)
	pad.add_child(grid)
	for row: Array in ROWS:
		var keys: String = row[0]
		var action: String = row[1]
		var key_lbl: Label = Label.new()
		key_lbl.text = keys
		key_lbl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		key_lbl.add_theme_font_override("font", EvaEditorTheme.mono_font())
		key_lbl.add_theme_color_override("font_color", EvaEditorTheme.ACCENT)
		grid.add_child(key_lbl)
		var act_lbl: Label = Label.new()
		act_lbl.text = action
		act_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		act_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		act_lbl.custom_minimum_size = Vector2(ACTION_MIN_W, 0.0)
		grid.add_child(act_lbl)
	var _chrome: EvaDialogChrome = EvaDialogChrome.attach(self, EvaDialogChrome.BODY_PAD, scroll)
	var _fit: EvaDialogFit = EvaDialogFit.attach(self, WIDTH, EvaDialogFit.Mode.FIT_CONTENT, scroll)


func get_row_count() -> int:
	return ROWS.size()
