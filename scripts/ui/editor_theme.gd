class_name EvaEditorTheme
extends RefCounted
## Single source of the editor look (Castbolt Product UI System v2): colour, font, size, radius
## and spacing tokens plus the Theme built from them. Scripts must take every colour and metric
## from here; the launcher keeps a synced copy in `launcher/scripts/launcher_theme.gd`.

const ICON_DIR: String = "res://assets/icons/"
const CASTBOLT_MARK_PATH: String = "res://assets/icon/castbolt-mark.svg"

# Surfaces & grid (warm graphite Industrial Foundry scale around #161614)
const BG_DEEP: Color = Color("#11110F")
const BG_BASE: Color = Color("#161614")
const SURFACE: Color = Color("#1E1E1B")
const SURFACE_RAISED: Color = Color("#272723")
const SURFACE_SELECTED: Color = Color("#34342F")
const GRID_MINOR: Color = Color("#1C1C19")

# Surface aliases (kept for compatibility across UI scripts)
const BG_DARK: Color = BG_BASE
const BG_CANVAS: Color = BG_DEEP
const BG_PANEL: Color = SURFACE
const BG_CARD: Color = SURFACE
const BG_CANVAS_TOOLBAR: Color = SURFACE_RAISED
const BG_INPUT: Color = BG_DEEP
const BG_STATUS: Color = SURFACE_RAISED
const BG_FOOTER: Color = BG_BASE
const BG_RAISED: Color = SURFACE_RAISED
const BG_POPUP: Color = SURFACE_RAISED
const BG_TOOLTIP: Color = SURFACE_RAISED
const BG_HOVER: Color = SURFACE_SELECTED
const BG_SELECTED: Color = SURFACE_SELECTED
const BG_PRESSED: Color = Color("#2E2E29")
const BG_DISABLED_BORDER: Color = Color("#2C2C27")

# Borders & Pass 3 contrast aliases (§0.1, no new hex values)
const BORDER_SUBTLE: Color = Color("#33332E")
const BORDER_STRONG: Color = Color("#6B6A61")
const BORDER_ON_RAISED: Color = TEXT_FAINT
const PRIMARY_HOVER_BORDER: Color = ACCENT_HOVER
const SCROLL_GRABBER: Color = TEXT_FAINT
const SCROLL_GRABBER_HOVER: Color = TEXT_MUTED

# Text & icons (WCAG 2.1 AA verified)
const TEXT_PRIMARY: Color = Color("#F3EFE6")
const TEXT_MUTED: Color = Color("#99978E")
const TEXT_MUTED_SELECTED: Color = Color("#AAA89F")
const TEXT_FAINT: Color = Color("#828078")
const TEXT_ON_ACCENT: Color = Color("#F3EFE6")
const ICON_NORMAL: Color = Color("#C7C4B9")
const ICON_HOVER: Color = Color("#F3EFE6")
const ICON_TOGGLED: Color = Color("#709B91")
const ICON_DISABLED: Color = Color("#56554E")
const ICON_RUN: Color = Color("#7DB06A")

# Product accent (Oxidized Copper / Deep Patina)
const ACCENT: Color = Color("#709B91")
const ACCENT_HOVER: Color = Color("#83AEA4")
const ACCENT_FILL: Color = Color("#3F635B")
const ACCENT_FILL_HOVER: Color = Color("#497269")
## Custom theme icon names for the toggle / checkbox hover state (see enable_toggle_hover).
const ICON_CHECKED_HOVER: StringName = &"checked_hover"
const ICON_UNCHECKED_HOVER: StringName = &"unchecked_hover"
## Logical sizes of the procedural toggle track and checkbox (device size = logical x UI scale).
const TOGGLE_ICON_SIZE: Vector2i = Vector2i(36, 20)
const CHECK_ICON_SIZE: Vector2i = Vector2i(16, 16)
const ACCENT_FILL_PRESSED: Color = Color("#32514A")
## Compatibility aliases.
const ACCENT_STRONG: Color = ACCENT_FILL
const BORDER_ACCENT: Color = ACCENT

# Semantic (WCAG AA + CVD verified)
const TEXT_OK: Color = Color("#7DB06A")
const TEXT_WARN: Color = Color("#E09B3E")
const TEXT_ERROR: Color = Color("#D6635B")
const TEXT_INFO: Color = Color("#8298AA")
const TEXT_AUDIO: Color = ACCENT

# 7 Industrial Node Categories (3 px top stripe + 16x16 square marker)
const NODE_START: Color = Color("#7BA16A")
const NODE_SPEECH: Color = Color("#7494AD")
const NODE_CHOICE: Color = Color("#CC944B")
const NODE_BRANCH: Color = Color("#9C7EA8")
const NODE_SET_VAR: Color = Color("#669C96")
const NODE_COMMAND: Color = Color("#C4775A")
const NODE_END: Color = Color("#C26F78")
const NODE_UNKNOWN: Color = Color("#6B6A61")

# Dynamic canvas indicators (zero Safety Yellow, zero neon)
const BORDER_SIM_ACTIVE: Color = Color("#E0A444")
const BORDER_MCP_PULSE: Color = Color("#6CC4BC")

# Graph ports
const PORT_COLOR_FLOW: Color = Color("#7494AD")
const PORT_COLOR_CHOICE: Color = Color("#CC944B")
const PORT_COLOR_BRANCH: Color = Color("#9C7EA8")

# Highlight flash of a Settings section header (neutral brightness pulse, no yellow)
const FLASH_MODULATE: Color = Color(1.45, 1.45, 1.45)

# BRAND ONLY — STRICTLY FORBIDDEN on working controls (About / Splash Brand Anchor only)
const BRAND_ACCENT: Color = Color("#F5C400")

# Metrics (4 px grid, Industrial Foundry / Swiss Print geometry)
const SP_4: int = 4
const SP_8: int = 8
const SP_12: int = 12
const SP_16: int = 16
const SP_24: int = 24
const SP_32: int = 32
const CONTROL_H: int = 32
const CONTROL_H_SMALL: int = 28
const TABSTRIP_H: int = 40
## Spec §15 layout constants, each composed from existing tokens.
const DIALOG_TITLE_H: int = TABSTRIP_H
const DIALOG_FOOTER_H: int = SP_12 + CONTROL_H + SP_12
const LIST_ROW_H: int = CONTROL_H_SMALL
const MIN_LOGICAL_SIZE: Vector2i = Vector2i(1056, 640)
const FOCUS_W: int = 2
const FOCUS_OFFSET: int = 2
const FONT_TITLE: int = 20
const FONT_SECTION: int = 16
const FONT_BODY: int = 14
const FONT_LABEL: int = 12
const FONT_DATA: int = 12
const FONT_CAPS: int = 11
const FONT_SIZE: int = FONT_BODY
const FONT_SIZE_SMALL: int = FONT_LABEL
const FONT_SIZE_CAPS: int = FONT_CAPS
const FONT_SIZE_DIALOG_TITLE: int = FONT_TITLE
const TOPBAR_H: int = 44
const STATUSBAR_H: int = 28
const ICON_BTN: int = CONTROL_H
const CANVAS_BTN: int = CONTROL_H_SMALL
const INLINE_BTN: int = CONTROL_H_SMALL
const ICON_SIZE: int = 18
const ICON_SIZE_SMALL: int = 16
const ICON_SIZE_STATUS: int = 14
const ICON_SIZE_NODE_MARKER: int = 12
const NODE_MARKER_BOX: int = 16
const RADIUS_PANEL: int = 0
const RADIUS_CARD: int = 0
const RADIUS: int = 2

const VAR_TOOL_BUTTON: StringName = &"ToolButton"
const VAR_CANVAS_TOOL_BUTTON: StringName = &"CanvasToolButton"
const VAR_INLINE_TOOL_BUTTON: StringName = &"InlineToolButton"
const VAR_MENU_TEXT_BUTTON: StringName = &"MenuTextButton"
const VAR_MENU_TOOL_BUTTON: StringName = &"MenuToolButton"
const VAR_TOOLBAR_SELECT: StringName = &"ToolbarSelect"
const VAR_STATUS_ITEM: StringName = &"StatusItem"
const VAR_PRIMARY_BUTTON: StringName = &"PrimaryButton"
const VAR_GHOST_BUTTON: StringName = &"GhostButton"
const VAR_DESTRUCTIVE_BUTTON: StringName = &"DestructiveButton"
const VAR_LINK_BUTTON: StringName = &"LinkTextButton"
const VAR_SECTION_HEADER: StringName = &"SectionHeader"
const VAR_HINT_LABEL: StringName = &"HintLabel"
const VAR_TOP_BAR: StringName = &"TopBarPanel"
const VAR_STATUS_BAR: StringName = &"StatusBarPanel"
const VAR_SIDE_PANEL: StringName = &"SidePanel"
const VAR_INSET_PANEL: StringName = &"InsetPanel"
const VAR_ICON_TABS: StringName = &"IconTabs"
## LineEdit inside a SpinBox: open on the right so the arrow column closes the field box.
const VAR_SPIN_FIELD: StringName = &"SpinField"
## P1-03: arrow column inside the field (16 px icon slot + 4 px inset).
const SPIN_BUTTONS_W: int = 20
const SPIN_ARROW_PX: int = 12

# Local SIL OFL 1.1 font bundle
const FONT_REGULAR_PATH: String = "res://assets/fonts/IBMPlexSans-Regular.ttf"
const FONT_BOLD_PATH: String = "res://assets/fonts/IBMPlexSans-SemiBold.ttf"
const FONT_MONO_PATH: String = "res://assets/fonts/IBMPlexMono-Medium.ttf"
const FONT_BRAND_PATH: String = "res://assets/fonts/ArchivoBlack-Regular.ttf"

static var _icon_cache: Dictionary[String, Texture2D] = { }
static var _sized_icon_cache: Dictionary[String, Texture2D] = { }
static var _base_font: Font = null
static var _bold_font: Font = null
static var _mono_font: Font = null
static var _caps_font: FontVariation = null
static var _brand_font: Font = null
static var _italic_font: FontVariation = null


## Primary UI typeface (IBM Plex Sans Regular).
static func base_font() -> Font:
	if _base_font == null:
		_base_font = _load_font(FONT_REGULAR_PATH)
	return _base_font


## Semi-bold UI typeface (IBM Plex Sans SemiBold, true font weight — no synthetic embolden).
static func bold_font() -> Font:
	if _bold_font == null:
		_bold_font = _load_font(FONT_BOLD_PATH)
	return _bold_font


## Monospace technical typeface (IBM Plex Mono Medium: headers, IDs, versions, counters, tags).
static func mono_font() -> Font:
	if _mono_font == null:
		_mono_font = _load_font(FONT_MONO_PATH)
	return _mono_font


## Uppercase tracked monospace variant (+0.06 em ≈ 1 px glyph spacing at 11 px).
static func caps_font() -> Font:
	if _caps_font == null:
		_caps_font = FontVariation.new()
		_caps_font.base_font = mono_font()
		_caps_font.spacing_glyph = 1
	return _caps_font


## Brand display typeface (Archivo Black — strictly for English CASTBOLT wordmark only).
static func brand_font() -> Font:
	if _brand_font == null:
		_brand_font = _load_font(FONT_BRAND_PATH)
	return _brand_font


static func _load_font(path: String) -> Font:
	if path.is_empty():
		return ThemeDB.fallback_font
	var f: Font = load(path) as Font
	if f == null:
		push_error("Missing font: %s" % path)
		return ThemeDB.fallback_font
	return f


## Slanted variant of the base font (fallback-language previews).
static func italic_font() -> Font:
	if _italic_font == null:
		_italic_font = FontVariation.new()
		_italic_font.base_font = base_font()
		_italic_font.variation_transform = Transform2D(
			Vector2(1.0, 0.0),
			Vector2(0.2, 1.0),
			Vector2.ZERO,
		)
	return _italic_font


## Lucide icon from `assets/icons/<icon_name>.svg` (white strokes, tinted by the theme).
static func icon(icon_name: String) -> Texture2D:
	if _icon_cache.has(icon_name):
		return _icon_cache[icon_name]
	var tex: Texture2D = load(ICON_DIR + icon_name + ".svg") as Texture2D
	if tex == null:
		push_error("Missing icon: %s" % icon_name)
		return null
	_icon_cache[icon_name] = tex
	return tex


## Lucide icon scaled to an exact logical pixel square for theme slots that ignore `icon_max_width`
## (OptionButton arrow, PopupMenu check/submenu, Window close, GraphEdit zoom).
static func icon_sized(icon_name: String, px: int = ICON_SIZE_SMALL) -> Texture2D:
	var cache_key: String = "%s@%d" % [icon_name, px]
	if _sized_icon_cache.has(cache_key):
		return _sized_icon_cache[cache_key]
	var base: Texture2D = icon(icon_name)
	if base == null:
		return null
	var img: Image = base.get_image()
	if img == null:
		return base
	var copy: Image = img.duplicate() as Image
	copy.resize(px, px, Image.INTERPOLATE_LANCZOS)
	var resized: ImageTexture = ImageTexture.create_from_image(copy)
	_sized_icon_cache[cache_key] = resized
	return resized


static func get_node_header_color(node_type: String) -> Color:
	match node_type:
		NodeDef.TYPE_START:
			return NODE_START
		NodeDef.TYPE_SPEECH:
			return NODE_SPEECH
		NodeDef.TYPE_CHOICE:
			return NODE_CHOICE
		NodeDef.TYPE_BRANCH:
			return NODE_BRANCH
		NodeDef.TYPE_SET_VAR:
			return NODE_SET_VAR
		NodeDef.TYPE_COMMAND:
			return NODE_COMMAND
		NodeDef.TYPE_END:
			return NODE_END
		_:
			return NODE_UNKNOWN


static func get_node_icon_name(node_type: String) -> String:
	match node_type:
		NodeDef.TYPE_START:
			return "play"
		NodeDef.TYPE_SPEECH:
			return "menu"
		NodeDef.TYPE_CHOICE:
			return "network"
		NodeDef.TYPE_BRANCH:
			return "circle-help"
		NodeDef.TYPE_SET_VAR:
			return "variable"
		NodeDef.TYPE_COMMAND:
			return "square-terminal"
		NodeDef.TYPE_END:
			return "square"
		_:
			return "info"


static func get_node_type_label(node_type: String) -> String:
	match node_type:
		NodeDef.TYPE_START:
			return "START"
		NodeDef.TYPE_SPEECH:
			return "SPEECH"
		NodeDef.TYPE_CHOICE:
			return "CHOICE"
		NodeDef.TYPE_BRANCH:
			return "BRANCH"
		NodeDef.TYPE_SET_VAR:
			return "SET_VAR"
		NodeDef.TYPE_COMMAND:
			return "COMMAND"
		NodeDef.TYPE_END:
			return "END"
		_:
			return node_type


static func make_flat_box(
	bg: Color,
	border: Color = Color.TRANSPARENT,
	border_width: int = 1,
	radius: int = RADIUS_CARD,
	pad_x: int = 8,
	pad_y: int = 5,
) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	if border != Color.TRANSPARENT and border_width > 0:
		sb.border_color = border
		sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.shadow_size = 0
	sb.content_margin_left = float(pad_x)
	sb.content_margin_right = float(pad_x)
	sb.content_margin_top = float(pad_y)
	sb.content_margin_bottom = float(pad_y)
	return sb


## P1-03: SpinBox arrows drawn inside the field. The SpinField LineEdit has no right border
## or right radius; the up / down backgrounds carry the field's right edge, so one border wraps
## the value and the arrows. The focus ring is widened over the arrow column.
static func _add_spin_box_styles(
	theme: Theme,
	field: StyleBoxFlat,
	field_read_only: StyleBoxFlat,
	ring: StyleBoxFlat,
) -> void:
	theme.set_type_variation(VAR_SPIN_FIELD, &"LineEdit")
	theme.set_stylebox("normal", VAR_SPIN_FIELD, _open_right(field))
	theme.set_stylebox("read_only", VAR_SPIN_FIELD, _open_right(field_read_only))
	var spin_ring: StyleBoxFlat = ring.duplicate() as StyleBoxFlat
	spin_ring.expand_margin_right += float(SPIN_BUTTONS_W)
	theme.set_stylebox("focus", VAR_SPIN_FIELD, spin_ring)
	theme.set_constant("buttons_width", "SpinBox", SPIN_BUTTONS_W)
	theme.set_constant("field_and_buttons_separation", "SpinBox", 0)
	theme.set_constant("buttons_vertical_separation", "SpinBox", 0)
	theme.set_constant("set_min_buttons_width_from_icons", "SpinBox", 0)
	theme.set_stylebox("field_and_buttons_separator", "SpinBox", StyleBoxEmpty.new())
	theme.set_stylebox("up_down_buttons_separator", "SpinBox", StyleBoxEmpty.new())
	var up_icon: Texture2D = spin_arrow_icon(true)
	var down_icon: Texture2D = spin_arrow_icon(false)
	for dir: String in ["up", "down"]:
		var is_up: bool = dir == "up"
		var arrow: Texture2D = up_icon if is_up else down_icon
		for state: String in ["", "_hover", "_pressed", "_disabled"]:
			theme.set_icon(dir + state, "SpinBox", arrow)
		theme.set_color(dir + "_icon_modulate", "SpinBox", ICON_NORMAL)
		theme.set_color(dir + "_hover_icon_modulate", "SpinBox", ICON_HOVER)
		theme.set_color(dir + "_pressed_icon_modulate", "SpinBox", ICON_HOVER)
		theme.set_color(dir + "_disabled_icon_modulate", "SpinBox", ICON_DISABLED)
		var bg: String = dir + "_background"
		theme.set_stylebox(bg, "SpinBox", _spin_button_box(is_up, field.bg_color, field))
		theme.set_stylebox(bg + "_hovered", "SpinBox", _spin_button_box(is_up, BG_HOVER, field))
		theme.set_stylebox(bg + "_pressed", "SpinBox", _spin_button_box(is_up, BG_HOVER, field))
		theme.set_stylebox(
			bg + "_disabled",
			"SpinBox",
			_spin_button_box(is_up, field_read_only.bg_color, field_read_only),
		)


static func _open_right(box: StyleBoxFlat) -> StyleBoxFlat:
	var open: StyleBoxFlat = box.duplicate() as StyleBoxFlat
	open.border_width_right = 0
	open.corner_radius_top_right = 0
	open.corner_radius_bottom_right = 0
	return open


## Half of the field's right edge: top + right border for up, bottom + right border for down.
static func _spin_button_box(is_up: bool, bg: Color, field: StyleBoxFlat) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = field.border_color
	sb.border_width_right = field.border_width_right
	sb.border_width_top = field.border_width_top if is_up else 0
	sb.border_width_bottom = 0 if is_up else field.border_width_bottom
	sb.corner_radius_top_right = field.corner_radius_top_right if is_up else 0
	sb.corner_radius_bottom_right = 0 if is_up else field.corner_radius_bottom_right
	sb.shadow_size = 0
	return sb


## 12 px chevron for the SpinBox arrow column (`up` is the flipped chevron-down).
static func spin_arrow_icon(up: bool) -> Texture2D:
	var cache_key: String = "spin-%s@%d" % ["up" if up else "down", SPIN_ARROW_PX]
	if _sized_icon_cache.has(cache_key):
		return _sized_icon_cache[cache_key]
	var base: Texture2D = icon_sized("chevron-down", SPIN_ARROW_PX)
	if base == null:
		return null
	var img: Image = base.get_image().duplicate() as Image
	if up:
		img.flip_y()
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_sized_icon_cache[cache_key] = tex
	return tex


static func make_empty_box(pad_x: int, pad_y: int) -> StyleBoxEmpty:
	var sb: StyleBoxEmpty = StyleBoxEmpty.new()
	sb.content_margin_left = float(pad_x)
	sb.content_margin_right = float(pad_x)
	sb.content_margin_top = float(pad_y)
	sb.content_margin_bottom = float(pad_y)
	return sb


## Rectangular Swiss-print technical tag (0 px radius, 1 px border — zero pill badges).
static func make_chip_box(bg: Color, border: Color = BORDER_SUBTLE) -> StyleBoxFlat:
	return make_flat_box(bg, border, 1 if border != Color.TRANSPARENT else 0, RADIUS_CARD, 6, 1)


## Shared keyboard focus ring (2 px ACCENT, 2 px offset outside control; inset for tabs).
static func focus_ring(inset: bool = false) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = ACCENT
	sb.set_border_width_all(FOCUS_W)
	sb.shadow_size = 0
	if inset:
		sb.set_corner_radius_all(RADIUS_PANEL)
		sb.set_expand_margin_all(0.0)
	else:
		sb.set_corner_radius_all(RADIUS + FOCUS_OFFSET)
		sb.set_expand_margin_all(float(FOCUS_W + FOCUS_OFFSET))
	return sb


## Configures a LineEdit as read-only (L2 BG_BASE, BORDER_SUBTLE, ivory selectable text, lock icon).
static func set_line_edit_readonly(le: LineEdit, readonly: bool) -> void:
	if le == null:
		return
	le.editable = not readonly
	le.right_icon = icon_sized("lock", ICON_SIZE_STATUS) if readonly else null
	le.tooltip_text = TranslationServer.translate("Read-only") if readonly else ""


## Procedural square CheckButton icon (36x20 at 1x) built at effective UI scale for pixel-exact edges.
## Toggle / checkbox fill and border (spec §4 table): hover lifts the off border to text2 and
## the on state to ACCENT_FILL_HOVER + ACCENT_HOVER.
static func _check_fill(on: bool, hover: bool) -> Color:
	if not on:
		return BG_DEEP
	return ACCENT_FILL_HOVER if hover else ACCENT_FILL


static func _check_border(on: bool, hover: bool) -> Color:
	if on:
		return ACCENT_HOVER if hover else ACCENT
	return TEXT_MUTED if hover else BORDER_STRONG


## Godot has no hover icon for CheckButton / CheckBox (spec §4.1), so the theme carries
## ICON_CHECKED_HOVER / ICON_UNCHECKED_HOVER and they are swapped in while the pointer is over
## an enabled button.
static func enable_toggle_hover(btn: Button) -> void:
	var _entered: int = btn.mouse_entered.connect(_apply_toggle_hover.bind(btn, true))
	var _exited: int = btn.mouse_exited.connect(_apply_toggle_hover.bind(btn, false))
	var _themed: int = btn.theme_changed.connect(_refresh_toggle_hover.bind(btn))


static func _apply_toggle_hover(btn: Button, hovered: bool) -> void:
	if hovered and not btn.disabled:
		btn.add_theme_icon_override("checked", btn.get_theme_icon(ICON_CHECKED_HOVER))
		btn.add_theme_icon_override("unchecked", btn.get_theme_icon(ICON_UNCHECKED_HOVER))
	else:
		btn.remove_theme_icon_override("checked")
		btn.remove_theme_icon_override("unchecked")


## A rebuilt theme (UI scale change under the pointer) must replace hover icons that are still
## applied as overrides; compare first, since setting an override emits theme_changed again.
static func _refresh_toggle_hover(btn: Button) -> void:
	if not btn.has_theme_icon_override("checked"):
		return
	var on_hover: Texture2D = btn.get_theme_icon(ICON_CHECKED_HOVER)
	var off_hover: Texture2D = btn.get_theme_icon(ICON_UNCHECKED_HOVER)
	if btn.get_theme_icon("checked") != on_hover:
		btn.add_theme_icon_override("checked", on_hover)
	if btn.get_theme_icon("unchecked") != off_hover:
		btn.add_theme_icon_override("unchecked", off_hover)


## Wraps a toggle / checkbox image drawn at `scale` (device px) in a texture that reports its
## logical size, so Button lays it out at 36x20 / 16x16 and the window content scale maps it
## 1:1 to device pixels instead of stretching a 1x bitmap (QA Pass 4 B-02).
static func _logical_sized(img: Image, logical: Vector2i) -> ImageTexture:
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	if img.get_size() != logical:
		tex.set_size_override(logical)
	return tex


## Rebuilds the toggle / checkbox icons of `target` for the UI scale (device px per logical px).
## Controls using `target` pick them up through the theme change; toggles that show a hover icon
## re-read it (enable_toggle_hover).
static func apply_toggle_icons(target: Theme, ui_scale: float) -> void:
	var toggle_on: ImageTexture = make_toggle_icon(true, false, ui_scale)
	var toggle_off: ImageTexture = make_toggle_icon(false, false, ui_scale)
	var toggle_on_dis: ImageTexture = make_toggle_icon(true, true, ui_scale)
	var toggle_off_dis: ImageTexture = make_toggle_icon(false, true, ui_scale)
	target.set_icon("checked", "CheckButton", toggle_on)
	target.set_icon("unchecked", "CheckButton", toggle_off)
	target.set_icon("checked_disabled", "CheckButton", toggle_on_dis)
	target.set_icon("unchecked_disabled", "CheckButton", toggle_off_dis)
	target.set_icon("checked_mirrored", "CheckButton", toggle_on)
	target.set_icon("unchecked_mirrored", "CheckButton", toggle_off)
	target.set_icon("checked_disabled_mirrored", "CheckButton", toggle_on_dis)
	target.set_icon("unchecked_disabled_mirrored", "CheckButton", toggle_off_dis)
	target.set_icon("checked", "CheckBox", make_check_icon(true, false, ui_scale))
	target.set_icon("unchecked", "CheckBox", make_check_icon(false, false, ui_scale))
	target.set_icon("checked_disabled", "CheckBox", make_check_icon(true, true, ui_scale))
	target.set_icon("unchecked_disabled", "CheckBox", make_check_icon(false, true, ui_scale))
	target.set_icon(
		ICON_CHECKED_HOVER,
		"CheckButton",
		make_toggle_icon(true, false, ui_scale, true),
	)
	target.set_icon(
		ICON_UNCHECKED_HOVER,
		"CheckButton",
		make_toggle_icon(false, false, ui_scale, true),
	)
	target.set_icon(ICON_CHECKED_HOVER, "CheckBox", make_check_icon(true, false, ui_scale, true))
	target.set_icon(ICON_UNCHECKED_HOVER, "CheckBox", make_check_icon(false, false, ui_scale, true))


static func make_toggle_icon(
	on: bool,
	disabled: bool,
	scale: float = 1.0,
	hover: bool = false,
) -> ImageTexture:
	var s: float = maxf(scale, 1.0)
	var w: int = roundi(36.0 * s)
	var h: int = roundi(20.0 * s)
	var b: int = maxi(1, roundi(1.0 * s))
	var knob: int = maxi(4, roundi(12.0 * s))
	var inset: int = maxi(b + 1, roundi(4.0 * s))
	var bg: Color = BG_BASE if disabled else _check_fill(on, hover)
	var border: Color = BG_DISABLED_BORDER if disabled else _check_border(on, hover)
	var knob_col: Color = (
		ICON_DISABLED if disabled else (TEXT_PRIMARY if on or hover else ICON_NORMAL)
	)
	var img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(border)
	img.fill_rect(Rect2i(b, b, w - b * 2, h - b * 2), bg)
	var knob_x: int = (w - inset - knob) if on else inset
	var knob_y: int = roundi(float(h - knob) * 0.5)
	img.fill_rect(Rect2i(knob_x, knob_y, knob, knob), knob_col)
	return _logical_sized(img, TOGGLE_ICON_SIZE)


## Procedural square CheckBox icon (16x16 at 1x) with blitted Lucide check glyph when checked.
static func make_check_icon(
	checked: bool,
	disabled: bool,
	scale: float = 1.0,
	hover: bool = false,
) -> ImageTexture:
	var s: float = maxf(scale, 1.0)
	var box_px: int = roundi(16.0 * s)
	var b: int = maxi(1, roundi(1.0 * s))
	var bg: Color = BG_BASE if disabled else _check_fill(checked, hover)
	var border: Color = BG_DISABLED_BORDER if disabled else _check_border(checked, hover)
	var img: Image = Image.create_empty(box_px, box_px, false, Image.FORMAT_RGBA8)
	img.fill(border)
	img.fill_rect(Rect2i(b, b, box_px - b * 2, box_px - b * 2), bg)
	if checked:
		var glyph_px: int = maxi(8, roundi(12.0 * s))
		var glyph_tex: Texture2D = icon_sized("check", glyph_px)
		if glyph_tex != null:
			var glyph_img: Image = glyph_tex.get_image()
			if glyph_img != null:
				var tint: Color = TEXT_FAINT if disabled else TEXT_PRIMARY
				var ox: int = roundi(float(box_px - glyph_img.get_width()) * 0.5)
				var oy: int = roundi(float(box_px - glyph_img.get_height()) * 0.5)
				for gy: int in range(glyph_img.get_height()):
					var dy: int = oy + gy
					if dy < 0 or dy >= box_px:
						continue
					for gx: int in range(glyph_img.get_width()):
						var dx: int = ox + gx
						if dx < 0 or dx >= box_px:
							continue
						var src: Color = glyph_img.get_pixel(gx, gy)
						if src.a <= 0.01:
							continue
						var dst: Color = img.get_pixel(dx, dy)
						var a: float = src.a
						var out_col: Color = Color(
							lerpf(dst.r, tint.r, a),
							lerpf(dst.g, tint.g, a),
							lerpf(dst.b, tint.b, a),
							1.0,
						)
						img.set_pixel(dx, dy, out_col)
	return _logical_sized(img, CHECK_ICON_SIZE)


static func build_theme(ui_scale: float = 1.0) -> Theme:
	var theme: Theme = Theme.new()
	theme.default_font_size = FONT_SIZE
	theme.default_font = base_font()

	var ring: StyleBoxFlat = focus_ring(false)
	var panel_sb: StyleBoxFlat = make_flat_box(BG_PANEL, BORDER_SUBTLE, 1, RADIUS_PANEL, 8, 8)
	var btn_normal: StyleBoxFlat = make_flat_box(SURFACE_RAISED, BORDER_STRONG, 1, RADIUS, SP_12, 7)
	var btn_hover: StyleBoxFlat = make_flat_box(SURFACE_SELECTED, TEXT_MUTED, 1, RADIUS, SP_12, 7)
	var btn_pressed: StyleBoxFlat = make_flat_box(BG_DEEP, ACCENT, 1, RADIUS, SP_12, 7)
	var btn_disabled: StyleBoxFlat = make_flat_box(
		SURFACE_RAISED,
		BG_DISABLED_BORDER,
		1,
		RADIUS,
		SP_12,
		7,
	)
	var select_normal: StyleBoxFlat = make_flat_box(BG_INPUT, BORDER_STRONG, 1, RADIUS, SP_8, 7)
	var select_hover: StyleBoxFlat = make_flat_box(BG_INPUT, TEXT_MUTED, 1, RADIUS, SP_8, 7)
	var select_pressed: StyleBoxFlat = make_flat_box(BG_INPUT, ACCENT, 1, RADIUS, SP_8, 7)
	var select_disabled: StyleBoxFlat = make_flat_box(
		SURFACE_RAISED,
		BG_DISABLED_BORDER,
		1,
		RADIUS,
		SP_8,
		7,
	)
	var input_sb: StyleBoxFlat = make_flat_box(BG_INPUT, BORDER_STRONG, 1, RADIUS, SP_8, 7)
	var input_readonly: StyleBoxFlat = make_flat_box(BG_BASE, BORDER_SUBTLE, 1, RADIUS, SP_8, 7)

	theme.set_stylebox("panel", "PanelContainer", panel_sb)
	theme.set_stylebox(
		"panel",
		"TabContainer",
		make_flat_box(BG_PANEL, Color.TRANSPARENT, 0, RADIUS_PANEL, 8, 8),
	)
	for type_name: String in [
		"Button",
		"OptionButton",
		"MenuButton",
		"CheckBox",
		"CheckButton",
		"LineEdit",
		"TextEdit",
		"SpinBox",
		"ItemList",
	]:
		theme.set_stylebox("focus", type_name, ring)
	theme.set_stylebox("normal", "Button", btn_normal)
	theme.set_stylebox("hover", "Button", btn_hover)
	theme.set_stylebox("pressed", "Button", btn_pressed)
	theme.set_stylebox("hover_pressed", "Button", btn_pressed)
	theme.set_stylebox("disabled", "Button", btn_disabled)
	theme.set_stylebox("normal", "OptionButton", select_normal)
	theme.set_stylebox("hover", "OptionButton", select_hover)
	theme.set_stylebox("pressed", "OptionButton", select_pressed)
	theme.set_stylebox("hover_pressed", "OptionButton", select_pressed)
	theme.set_stylebox("disabled", "OptionButton", select_disabled)
	theme.set_icon("arrow", "OptionButton", icon_sized("chevron-down", ICON_SIZE_SMALL))
	theme.set_constant("arrow_margin", "OptionButton", SP_8)
	theme.set_constant("icon_max_width", "OptionButton", ICON_SIZE_SMALL)
	theme.set_constant("h_separation", "OptionButton", SP_8)
	theme.set_color("font_color", "OptionButton", TEXT_PRIMARY)
	theme.set_color("font_hover_color", "OptionButton", TEXT_PRIMARY)
	theme.set_color("font_pressed_color", "OptionButton", TEXT_PRIMARY)
	theme.set_color("font_disabled_color", "OptionButton", TEXT_FAINT)
	theme.set_color("icon_normal_color", "OptionButton", ICON_NORMAL)
	theme.set_color("icon_hover_color", "OptionButton", ICON_HOVER)
	theme.set_color("icon_disabled_color", "OptionButton", ICON_DISABLED)
	theme.set_stylebox("normal", "LineEdit", input_sb)
	theme.set_stylebox("read_only", "LineEdit", input_readonly)
	_add_spin_box_styles(theme, input_sb, input_readonly, ring)
	theme.set_stylebox("normal", "TextEdit", input_sb)
	theme.set_stylebox("read_only", "TextEdit", input_readonly)
	theme.set_stylebox("panel", "ItemList", make_empty_box(0, 2))
	var row_sel: StyleBoxFlat = selected_row_box()
	for state_name: String in [
		"selected",
		"selected_focus",
		"hovered_selected",
		"hovered_selected_focus",
	]:
		theme.set_stylebox(state_name, "ItemList", row_sel)
	theme.set_stylebox(
		"hovered",
		"ItemList",
		make_flat_box(SURFACE_SELECTED, Color.TRANSPARENT, 0, 0),
	)
	theme.set_color("guide_color", "ItemList", Color(0.0, 0.0, 0.0, 0.0))
	theme.set_stylebox("cursor", "ItemList", StyleBoxEmpty.new())
	theme.set_stylebox("cursor_unfocused", "ItemList", StyleBoxEmpty.new())
	theme.set_constant("v_separation", "ItemList", list_row_v_separation())
	theme.set_constant("icon_margin", "ItemList", 8)

	theme.set_color("font_color", "Label", TEXT_PRIMARY)
	theme.set_color("font_color", "Button", TEXT_PRIMARY)
	theme.set_color("font_hover_color", "Button", TEXT_PRIMARY)
	theme.set_color("font_pressed_color", "Button", TEXT_PRIMARY)
	theme.set_color("font_hover_pressed_color", "Button", TEXT_PRIMARY)
	theme.set_color("font_disabled_color", "Button", TEXT_FAINT)
	theme.set_color("font_color", "LineEdit", TEXT_PRIMARY)
	theme.set_color("font_uneditable_color", "LineEdit", TEXT_PRIMARY)
	theme.set_color("font_placeholder_color", "LineEdit", TEXT_MUTED)
	theme.set_color("font_color", "TextEdit", TEXT_PRIMARY)
	theme.set_color("font_readonly_color", "TextEdit", TEXT_PRIMARY)
	theme.set_color("font_placeholder_color", "TextEdit", TEXT_MUTED)
	theme.set_color("font_color", "ItemList", TEXT_PRIMARY)
	theme.set_color("font_hovered_color", "ItemList", TEXT_PRIMARY)
	theme.set_color("font_selected_color", "ItemList", TEXT_PRIMARY)
	theme.set_color("font_hovered_selected_color", "ItemList", TEXT_PRIMARY)
	_set_icon_colors(theme, "Button")
	theme.set_constant("icon_max_width", "Button", ICON_SIZE_SMALL)
	theme.set_constant("h_separation", "Button", SP_8)

	_add_tool_button_variations(theme, ring)
	_add_panels(theme)
	_add_labels(theme)
	_add_popups(theme)
	_add_tabs(theme)
	_add_graph(theme)
	_add_misc(theme, ui_scale)
	return theme


static func _set_icon_colors(theme: Theme, type_name: StringName) -> void:
	theme.set_color("icon_normal_color", type_name, ICON_NORMAL)
	theme.set_color("icon_hover_color", type_name, ICON_HOVER)
	theme.set_color("icon_focus_color", type_name, ICON_HOVER)
	theme.set_color("icon_pressed_color", type_name, ICON_TOGGLED)
	theme.set_color("icon_hover_pressed_color", type_name, ACCENT_HOVER)
	theme.set_color("icon_disabled_color", type_name, ICON_DISABLED)


static func _add_tool_button_variations(theme: Theme, ring: StyleBoxFlat) -> void:
	var specs: Array[Array] = [
		[VAR_TOOL_BUTTON, &"Button", ICON_SIZE, 7],
		[VAR_CANVAS_TOOL_BUTTON, &"Button", ICON_SIZE_SMALL, 6],
		[VAR_INLINE_TOOL_BUTTON, &"Button", ICON_SIZE_SMALL, 6],
		[VAR_MENU_TOOL_BUTTON, &"MenuButton", ICON_SIZE, 7],
	]
	for spec: Array in specs:
		var var_name: StringName = spec[0]
		var base: StringName = spec[1]
		var icon_size: int = spec[2]
		var pad: int = spec[3]
		theme.set_type_variation(var_name, base)
		theme.set_stylebox("normal", var_name, make_empty_box(pad, pad))
		theme.set_stylebox(
			"hover",
			var_name,
			make_flat_box(BG_HOVER, Color.TRANSPARENT, 0, RADIUS, pad, pad),
		)
		theme.set_stylebox(
			"pressed",
			var_name,
			make_flat_box(BG_SELECTED, ACCENT, 1, RADIUS, pad - 1, pad - 1),
		)
		theme.set_stylebox(
			"hover_pressed",
			var_name,
			make_flat_box(BG_SELECTED, ACCENT_HOVER, 1, RADIUS, pad - 1, pad - 1),
		)
		theme.set_stylebox("disabled", var_name, make_empty_box(pad, pad))
		theme.set_stylebox("focus", var_name, ring)
		theme.set_constant("icon_max_width", var_name, icon_size)
		_set_icon_colors(theme, var_name)
		theme.set_color("font_color", var_name, TEXT_PRIMARY)
		theme.set_color("font_pressed_color", var_name, TEXT_PRIMARY)

	theme.set_type_variation(VAR_MENU_TEXT_BUTTON, &"Button")
	theme.set_stylebox("normal", VAR_MENU_TEXT_BUTTON, make_empty_box(SP_12, 6))
	theme.set_stylebox(
		"hover",
		VAR_MENU_TEXT_BUTTON,
		make_flat_box(SURFACE_SELECTED, Color.TRANSPARENT, 0, RADIUS, SP_12, 6),
	)
	theme.set_stylebox(
		"pressed",
		VAR_MENU_TEXT_BUTTON,
		make_flat_box(BG_DEEP, Color.TRANSPARENT, 0, RADIUS, SP_12, 6),
	)
	theme.set_stylebox(
		"hover_pressed",
		VAR_MENU_TEXT_BUTTON,
		make_flat_box(BG_DEEP, Color.TRANSPARENT, 0, RADIUS, SP_12, 6),
	)
	theme.set_stylebox("disabled", VAR_MENU_TEXT_BUTTON, make_empty_box(SP_12, 6))
	theme.set_stylebox("focus", VAR_MENU_TEXT_BUTTON, ring)
	theme.set_color("font_color", VAR_MENU_TEXT_BUTTON, TEXT_PRIMARY)
	theme.set_color("font_pressed_color", VAR_MENU_TEXT_BUTTON, TEXT_PRIMARY)
	theme.set_color("font_disabled_color", VAR_MENU_TEXT_BUTTON, TEXT_FAINT)

	theme.set_type_variation(VAR_STATUS_ITEM, &"Button")
	theme.set_stylebox("normal", VAR_STATUS_ITEM, make_empty_box(5, 1))
	theme.set_stylebox(
		"hover",
		VAR_STATUS_ITEM,
		make_flat_box(BG_HOVER, Color.TRANSPARENT, 0, RADIUS_CARD, 5, 1),
	)
	theme.set_stylebox(
		"pressed",
		VAR_STATUS_ITEM,
		make_flat_box(BG_SELECTED, Color.TRANSPARENT, 0, RADIUS_CARD, 5, 1),
	)
	theme.set_stylebox(
		"hover_pressed",
		VAR_STATUS_ITEM,
		make_flat_box(BG_SELECTED, Color.TRANSPARENT, 0, RADIUS_CARD, 5, 1),
	)
	theme.set_stylebox("focus", VAR_STATUS_ITEM, ring)
	theme.set_font("font", VAR_STATUS_ITEM, mono_font())
	theme.set_font_size("font_size", VAR_STATUS_ITEM, FONT_SIZE_SMALL)
	theme.set_constant("icon_max_width", VAR_STATUS_ITEM, ICON_SIZE_STATUS)
	theme.set_constant("h_separation", VAR_STATUS_ITEM, 5)
	theme.set_color("font_color", VAR_STATUS_ITEM, TEXT_MUTED)
	theme.set_color("font_hover_color", VAR_STATUS_ITEM, TEXT_PRIMARY)
	theme.set_color("icon_normal_color", VAR_STATUS_ITEM, TEXT_MUTED)
	theme.set_color("icon_hover_color", VAR_STATUS_ITEM, TEXT_PRIMARY)

	theme.set_type_variation(VAR_PRIMARY_BUTTON, &"Button")
	var primary_hover: StyleBoxFlat = make_flat_box(
		ACCENT_FILL,
		PRIMARY_HOVER_BORDER,
		1,
		RADIUS,
		SP_12,
		7,
	)
	theme.set_stylebox(
		"normal",
		VAR_PRIMARY_BUTTON,
		make_flat_box(ACCENT_FILL, Color.TRANSPARENT, 0, RADIUS, SP_12, 7),
	)
	theme.set_stylebox("hover", VAR_PRIMARY_BUTTON, primary_hover)
	theme.set_stylebox("hover_pressed", VAR_PRIMARY_BUTTON, primary_hover)
	theme.set_stylebox(
		"pressed",
		VAR_PRIMARY_BUTTON,
		make_flat_box(ACCENT_FILL_PRESSED, Color.TRANSPARENT, 0, RADIUS, SP_12, 7),
	)
	theme.set_stylebox(
		"disabled",
		VAR_PRIMARY_BUTTON,
		make_flat_box(SURFACE_RAISED, BG_DISABLED_BORDER, 1, RADIUS, SP_12, 7),
	)
	theme.set_stylebox("focus", VAR_PRIMARY_BUTTON, ring)
	theme.set_color("font_color", VAR_PRIMARY_BUTTON, TEXT_ON_ACCENT)
	theme.set_color("font_hover_color", VAR_PRIMARY_BUTTON, TEXT_ON_ACCENT)
	theme.set_color("font_pressed_color", VAR_PRIMARY_BUTTON, TEXT_ON_ACCENT)
	theme.set_color("font_hover_pressed_color", VAR_PRIMARY_BUTTON, TEXT_ON_ACCENT)
	theme.set_color("font_disabled_color", VAR_PRIMARY_BUTTON, TEXT_FAINT)
	theme.set_color("icon_normal_color", VAR_PRIMARY_BUTTON, TEXT_ON_ACCENT)
	theme.set_color("icon_hover_color", VAR_PRIMARY_BUTTON, TEXT_ON_ACCENT)
	theme.set_color("icon_pressed_color", VAR_PRIMARY_BUTTON, TEXT_ON_ACCENT)
	theme.set_color("icon_hover_pressed_color", VAR_PRIMARY_BUTTON, TEXT_ON_ACCENT)
	theme.set_color("icon_disabled_color", VAR_PRIMARY_BUTTON, ICON_DISABLED)

	theme.set_type_variation(VAR_GHOST_BUTTON, &"Button")
	theme.set_stylebox("normal", VAR_GHOST_BUTTON, make_empty_box(SP_12, 7))
	theme.set_stylebox(
		"hover",
		VAR_GHOST_BUTTON,
		make_flat_box(SURFACE_SELECTED, Color.TRANSPARENT, 0, RADIUS, SP_12, 7),
	)
	theme.set_stylebox(
		"pressed",
		VAR_GHOST_BUTTON,
		make_flat_box(BG_DEEP, Color.TRANSPARENT, 0, RADIUS, SP_12, 7),
	)
	theme.set_stylebox(
		"hover_pressed",
		VAR_GHOST_BUTTON,
		make_flat_box(BG_DEEP, Color.TRANSPARENT, 0, RADIUS, SP_12, 7),
	)
	theme.set_stylebox("disabled", VAR_GHOST_BUTTON, make_empty_box(SP_12, 7))
	theme.set_stylebox("focus", VAR_GHOST_BUTTON, ring)
	theme.set_color("font_color", VAR_GHOST_BUTTON, TEXT_PRIMARY)
	theme.set_color("font_hover_color", VAR_GHOST_BUTTON, TEXT_PRIMARY)
	theme.set_color("font_pressed_color", VAR_GHOST_BUTTON, TEXT_PRIMARY)
	theme.set_color("font_hover_pressed_color", VAR_GHOST_BUTTON, TEXT_PRIMARY)
	theme.set_color("font_disabled_color", VAR_GHOST_BUTTON, TEXT_FAINT)
	_set_icon_colors(theme, VAR_GHOST_BUTTON)

	theme.set_type_variation(VAR_DESTRUCTIVE_BUTTON, &"Button")
	theme.set_stylebox(
		"normal",
		VAR_DESTRUCTIVE_BUTTON,
		make_flat_box(SURFACE, TEXT_ERROR, 1, RADIUS, SP_12, 7),
	)
	theme.set_stylebox(
		"hover",
		VAR_DESTRUCTIVE_BUTTON,
		make_flat_box(SURFACE_SELECTED, TEXT_ERROR, 1, RADIUS, SP_12, 7),
	)
	theme.set_stylebox(
		"pressed",
		VAR_DESTRUCTIVE_BUTTON,
		make_flat_box(BG_DEEP, TEXT_ERROR, 1, RADIUS, SP_12, 7),
	)
	theme.set_stylebox(
		"hover_pressed",
		VAR_DESTRUCTIVE_BUTTON,
		make_flat_box(BG_DEEP, TEXT_ERROR, 1, RADIUS, SP_12, 7),
	)
	theme.set_stylebox(
		"disabled",
		VAR_DESTRUCTIVE_BUTTON,
		make_flat_box(SURFACE, BG_DISABLED_BORDER, 1, RADIUS, SP_12, 7),
	)
	theme.set_stylebox("focus", VAR_DESTRUCTIVE_BUTTON, ring)
	theme.set_color("font_color", VAR_DESTRUCTIVE_BUTTON, TEXT_PRIMARY)
	theme.set_color("font_hover_color", VAR_DESTRUCTIVE_BUTTON, TEXT_PRIMARY)
	theme.set_color("font_pressed_color", VAR_DESTRUCTIVE_BUTTON, TEXT_PRIMARY)
	theme.set_color("font_hover_pressed_color", VAR_DESTRUCTIVE_BUTTON, TEXT_PRIMARY)
	theme.set_color("font_disabled_color", VAR_DESTRUCTIVE_BUTTON, TEXT_FAINT)
	theme.set_color("icon_normal_color", VAR_DESTRUCTIVE_BUTTON, TEXT_ERROR)
	theme.set_color("icon_hover_color", VAR_DESTRUCTIVE_BUTTON, TEXT_ERROR)
	theme.set_color("icon_focus_color", VAR_DESTRUCTIVE_BUTTON, TEXT_ERROR)
	theme.set_color("icon_pressed_color", VAR_DESTRUCTIVE_BUTTON, TEXT_ERROR)
	theme.set_color("icon_hover_pressed_color", VAR_DESTRUCTIVE_BUTTON, TEXT_ERROR)
	theme.set_color("icon_disabled_color", VAR_DESTRUCTIVE_BUTTON, ICON_DISABLED)

	theme.set_type_variation(VAR_TOOLBAR_SELECT, &"OptionButton")
	theme.set_stylebox("normal", VAR_TOOLBAR_SELECT, make_empty_box(SP_8, 6))
	theme.set_stylebox(
		"hover",
		VAR_TOOLBAR_SELECT,
		make_flat_box(SURFACE_SELECTED, Color.TRANSPARENT, 0, RADIUS, SP_8, 6),
	)
	theme.set_stylebox(
		"pressed",
		VAR_TOOLBAR_SELECT,
		make_flat_box(BG_DEEP, Color.TRANSPARENT, 0, RADIUS, SP_8, 6),
	)
	theme.set_stylebox(
		"hover_pressed",
		VAR_TOOLBAR_SELECT,
		make_flat_box(BG_DEEP, Color.TRANSPARENT, 0, RADIUS, SP_8, 6),
	)
	theme.set_stylebox("disabled", VAR_TOOLBAR_SELECT, make_empty_box(SP_8, 6))
	theme.set_stylebox("focus", VAR_TOOLBAR_SELECT, ring)
	theme.set_icon("arrow", VAR_TOOLBAR_SELECT, icon_sized("chevron-down", 12))
	theme.set_constant("arrow_margin", VAR_TOOLBAR_SELECT, SP_8)
	theme.set_constant("icon_max_width", VAR_TOOLBAR_SELECT, ICON_SIZE_SMALL)
	theme.set_constant("h_separation", VAR_TOOLBAR_SELECT, SP_8)
	theme.set_color("font_color", VAR_TOOLBAR_SELECT, TEXT_PRIMARY)
	theme.set_color("font_hover_color", VAR_TOOLBAR_SELECT, TEXT_PRIMARY)
	theme.set_color("font_pressed_color", VAR_TOOLBAR_SELECT, TEXT_PRIMARY)
	theme.set_color("font_disabled_color", VAR_TOOLBAR_SELECT, TEXT_FAINT)
	_set_icon_colors(theme, VAR_TOOLBAR_SELECT)

	theme.set_type_variation(VAR_LINK_BUTTON, &"Button")
	for state_name: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		theme.set_stylebox(state_name, VAR_LINK_BUTTON, make_empty_box(2, 2))
	theme.set_stylebox("focus", VAR_LINK_BUTTON, ring)
	theme.set_color("font_color", VAR_LINK_BUTTON, ACCENT)
	theme.set_color("font_hover_color", VAR_LINK_BUTTON, ACCENT_HOVER)
	theme.set_color("font_pressed_color", VAR_LINK_BUTTON, ACCENT)
	theme.set_color("font_disabled_color", VAR_LINK_BUTTON, TEXT_FAINT)
	theme.set_color("icon_normal_color", VAR_LINK_BUTTON, ACCENT)
	theme.set_color("icon_hover_color", VAR_LINK_BUTTON, ACCENT_HOVER)
	theme.set_color("icon_disabled_color", VAR_LINK_BUTTON, ICON_DISABLED)
	theme.set_constant("icon_max_width", VAR_LINK_BUTTON, ICON_SIZE_STATUS)


static func _add_panels(theme: Theme) -> void:
	theme.set_type_variation(VAR_TOP_BAR, &"PanelContainer")
	var top_sb: StyleBoxFlat = make_flat_box(
		SURFACE_RAISED,
		Color.TRANSPARENT,
		0,
		RADIUS_PANEL,
		SP_8,
		0,
	)
	top_sb.border_color = BG_DEEP
	top_sb.border_width_bottom = 1
	theme.set_stylebox("panel", VAR_TOP_BAR, top_sb)

	theme.set_type_variation(VAR_STATUS_BAR, &"PanelContainer")
	var status_sb: StyleBoxFlat = make_flat_box(
		BG_STATUS,
		Color.TRANSPARENT,
		0,
		RADIUS_PANEL,
		SP_12,
		0,
	)
	status_sb.border_color = BG_DEEP
	status_sb.border_width_top = 1
	theme.set_stylebox("panel", VAR_STATUS_BAR, status_sb)

	theme.set_type_variation(VAR_SIDE_PANEL, &"PanelContainer")
	theme.set_stylebox(
		"panel",
		VAR_SIDE_PANEL,
		make_flat_box(BG_PANEL, Color.TRANSPARENT, 0, RADIUS_PANEL, 0, 0),
	)

	theme.set_type_variation(VAR_INSET_PANEL, &"PanelContainer")
	theme.set_stylebox("panel", VAR_INSET_PANEL, form_band_box())


## §15.9 form band: BG_BASE, 1 px BG_DEEP seam on top, padding 12.
static func form_band_box() -> StyleBoxFlat:
	var sb: StyleBoxFlat = make_flat_box(BG_BASE, Color.TRANSPARENT, 0, RADIUS_PANEL, SP_12, SP_12)
	sb.border_color = BG_DEEP
	sb.border_width_top = 1
	sb.content_margin_top = float(SP_12 + 1)
	return sb


## Selected list row: SURFACE_SELECTED fill and a 2 px ACCENT bar on the left (§15.9).
static func selected_row_box() -> StyleBoxFlat:
	var sb: StyleBoxFlat = make_flat_box(SURFACE_SELECTED, Color.TRANSPARENT, 0, 0)
	sb.border_color = ACCENT
	sb.border_width_left = 2
	return sb


## v_separation that gives LIST_ROW_H (28) rows for 14 px text (§15.9, gap 5).
static func list_row_v_separation() -> int:
	return maxi(0, LIST_ROW_H - ceili(base_font().get_height(FONT_BODY)))


static func _add_labels(theme: Theme) -> void:
	theme.set_type_variation(VAR_SECTION_HEADER, &"Label")
	theme.set_font("font", VAR_SECTION_HEADER, caps_font())
	theme.set_font_size("font_size", VAR_SECTION_HEADER, FONT_CAPS)
	theme.set_color("font_color", VAR_SECTION_HEADER, TEXT_MUTED)
	theme.set_type_variation(VAR_HINT_LABEL, &"Label")
	theme.set_font_size("font_size", VAR_HINT_LABEL, FONT_LABEL)
	theme.set_color("font_color", VAR_HINT_LABEL, TEXT_MUTED)


static func _add_popups(theme: Theme) -> void:
	var popup_sb: StyleBoxFlat = make_flat_box(BG_POPUP, BORDER_SUBTLE, 1, RADIUS_PANEL, 4, 4)
	theme.set_stylebox("panel", "PopupMenu", popup_sb)
	theme.set_stylebox(
		"hover",
		"PopupMenu",
		make_flat_box(BG_SELECTED, Color.TRANSPARENT, 0, RADIUS_CARD, 6, 2),
	)
	var sep_sb: StyleBoxLine = StyleBoxLine.new()
	sep_sb.color = BORDER_SUBTLE
	sep_sb.grow_begin = -4.0
	sep_sb.grow_end = -4.0
	theme.set_stylebox("separator", "PopupMenu", sep_sb)
	theme.set_constant("v_separation", "PopupMenu", 10)
	theme.set_constant("h_separation", "PopupMenu", 8)
	theme.set_constant("icon_max_width", "PopupMenu", ICON_SIZE_SMALL)
	theme.set_constant("item_start_padding", "PopupMenu", 8)
	theme.set_constant("item_end_padding", "PopupMenu", 10)
	theme.set_color("font_color", "PopupMenu", TEXT_PRIMARY)
	theme.set_color("font_hover_color", "PopupMenu", TEXT_PRIMARY)
	theme.set_color("font_accelerator_color", "PopupMenu", TEXT_MUTED_SELECTED)
	theme.set_color("font_disabled_color", "PopupMenu", TEXT_FAINT)
	theme.set_icon("checked", "PopupMenu", icon_sized("check", ICON_SIZE_SMALL))
	theme.set_icon("radio_checked", "PopupMenu", icon_sized("check", ICON_SIZE_SMALL))
	theme.set_icon("submenu", "PopupMenu", icon_sized("chevron-right", ICON_SIZE_SMALL))

	var tip_sb: StyleBoxFlat = make_flat_box(BG_TOOLTIP, BORDER_ON_RAISED, 1, RADIUS_PANEL, 9, 5)
	theme.set_stylebox("panel", "TooltipPanel", tip_sb)
	theme.set_font_size("font_size", "TooltipLabel", FONT_SIZE_SMALL)
	theme.set_color("font_color", "TooltipLabel", TEXT_PRIMARY)

	var win_sb: StyleBoxFlat = make_flat_box(BG_PANEL, BORDER_STRONG, 1, RADIUS_PANEL, 0, 0)
	win_sb.expand_margin_top = 36.0
	win_sb.expand_margin_left = 1.0
	win_sb.expand_margin_right = 1.0
	win_sb.expand_margin_bottom = 1.0
	theme.set_stylebox("embedded_border", "Window", win_sb)
	theme.set_stylebox("embedded_unfocused_border", "Window", win_sb)
	theme.set_constant("title_height", "Window", 36)
	theme.set_font("title_font", "Window", bold_font())
	theme.set_font_size("title_font_size", "Window", FONT_SIZE)
	theme.set_color("title_color", "Window", TEXT_PRIMARY)
	theme.set_icon("close", "Window", icon_sized("x", ICON_SIZE_SMALL))
	theme.set_icon("close_pressed", "Window", icon_sized("x", ICON_SIZE_SMALL))
	theme.set_stylebox(
		"panel",
		"AcceptDialog",
		make_flat_box(BG_PANEL, Color.TRANSPARENT, 0, RADIUS_PANEL, 16, 14),
	)


static func _add_tabs(theme: Theme) -> void:
	var sel: StyleBoxFlat = make_flat_box(
		Color.TRANSPARENT,
		Color.TRANSPARENT,
		0,
		RADIUS_PANEL,
		12,
		7,
	)
	sel.border_color = ACCENT
	sel.border_width_bottom = 2
	var unsel: StyleBoxEmpty = make_empty_box(12, 7)
	var hov: StyleBoxFlat = make_flat_box(BG_HOVER, Color.TRANSPARENT, 0, RADIUS_PANEL, 12, 7)
	# §15.10: text tabs fill TABSTRIP_H (40) like the 18 px icon tabs (11 + 18 + 11).
	var text_h: int = ceili(base_font().get_height(FONT_BODY))
	var pad_top: int = ceili(float(TABSTRIP_H - text_h) * 0.5)
	var pad_bottom: int = TABSTRIP_H - text_h - pad_top
	for sb: StyleBox in [sel, unsel, hov]:
		sb.content_margin_top = float(pad_top)
		sb.content_margin_bottom = float(pad_bottom)
	var tab_ring: StyleBoxFlat = focus_ring(true)
	for type_name: StringName in [&"TabContainer", &"TabBar"]:
		theme.set_stylebox("tab_selected", type_name, sel)
		theme.set_stylebox("tab_unselected", type_name, unsel)
		theme.set_stylebox("tab_hovered", type_name, hov)
		theme.set_stylebox("tab_focus", type_name, tab_ring)
		theme.set_stylebox("tab_disabled", type_name, unsel)
		theme.set_color("font_selected_color", type_name, TEXT_PRIMARY)
		theme.set_color("font_unselected_color", type_name, TEXT_MUTED)
		theme.set_color("font_hovered_color", type_name, TEXT_PRIMARY)
		theme.set_color("font_disabled_color", type_name, TEXT_FAINT)
		theme.set_color("icon_selected_color", type_name, ACCENT)
		theme.set_color("icon_unselected_color", type_name, ICON_NORMAL)
		theme.set_color("icon_hovered_color", type_name, ICON_HOVER)
		theme.set_color("icon_disabled_color", type_name, ICON_DISABLED)
		theme.set_constant("icon_max_width", type_name, ICON_SIZE)
	var bar_sb: StyleBoxFlat = make_flat_box(
		SURFACE_RAISED,
		Color.TRANSPARENT,
		0,
		RADIUS_PANEL,
		0,
		0,
	)
	bar_sb.border_color = BG_DEEP
	bar_sb.border_width_bottom = 1
	theme.set_stylebox("tabbar_background", "TabContainer", bar_sb)

	theme.set_type_variation(VAR_ICON_TABS, &"TabContainer")
	var icon_sel: StyleBoxFlat = make_flat_box(
		Color.TRANSPARENT,
		Color.TRANSPARENT,
		0,
		RADIUS_PANEL,
		11,
		11,
	)
	icon_sel.border_color = ACCENT
	icon_sel.border_width_bottom = 2
	theme.set_stylebox("tab_selected", VAR_ICON_TABS, icon_sel)
	theme.set_stylebox("tab_unselected", VAR_ICON_TABS, make_empty_box(11, 11))
	theme.set_stylebox(
		"tab_hovered",
		VAR_ICON_TABS,
		make_flat_box(BG_HOVER, Color.TRANSPARENT, 0, RADIUS_PANEL, 11, 11),
	)
	theme.set_stylebox("tab_focus", VAR_ICON_TABS, tab_ring)
	theme.set_stylebox("tab_disabled", VAR_ICON_TABS, make_empty_box(11, 11))
	theme.set_constant("side_margin", VAR_ICON_TABS, 4)
	theme.set_stylebox(
		"panel",
		VAR_ICON_TABS,
		make_flat_box(BG_PANEL, Color.TRANSPARENT, 0, RADIUS_PANEL, 0, 0),
	)


## GraphEditMinimap (spec §15.2): flat, square, nodes outlined so they read on the raised fill.
static func _add_minimap(theme: Theme) -> void:
	theme.set_stylebox(
		"panel",
		"GraphEditMinimap",
		make_flat_box(SURFACE_RAISED, BORDER_SUBTLE, 1, RADIUS_PANEL, 0, 0),
	)
	theme.set_stylebox(
		"node",
		"GraphEditMinimap",
		make_flat_box(SURFACE, BORDER_ON_RAISED, 1, RADIUS_PANEL, 0, 0),
	)
	var camera: StyleBoxFlat = make_flat_box(Color.TRANSPARENT, ACCENT, 1, RADIUS_PANEL, 0, 0)
	camera.draw_center = false
	theme.set_stylebox("camera", "GraphEditMinimap", camera)
	theme.set_icon(
		"resizer",
		"GraphEditMinimap",
		ImageTexture.create_from_image(Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)),
	)
	theme.set_color("resizer_color", "GraphEditMinimap", Color(0.0, 0.0, 0.0, 0.0))


static func _add_graph(theme: Theme) -> void:
	theme.set_stylebox(
		"panel",
		"GraphEdit",
		make_flat_box(BG_CANVAS, Color.TRANSPARENT, 0, RADIUS_PANEL, 0, 0),
	)
	theme.set_stylebox(
		"panel_focus",
		"GraphEdit",
		make_flat_box(BG_CANVAS, Color.TRANSPARENT, 0, RADIUS_PANEL, 0, 0),
	)
	theme.set_color("grid_minor", "GraphEdit", GRID_MINOR)
	theme.set_color("grid_major", "GraphEdit", BORDER_SUBTLE)
	var menu_sb: StyleBoxFlat = make_flat_box(
		BG_CANVAS_TOOLBAR,
		BORDER_SUBTLE,
		1,
		RADIUS_PANEL,
		4,
		4,
	)
	theme.set_stylebox("menu_panel", "GraphEdit", menu_sb)
	theme.set_icon("zoom_out", "GraphEdit", icon_sized("zoom-out", ICON_SIZE_SMALL))
	theme.set_icon("zoom_in", "GraphEdit", icon_sized("zoom-in", ICON_SIZE_SMALL))
	var empty_reset: ImageTexture = ImageTexture.create_from_image(
		Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	)
	theme.set_icon("zoom_reset", "GraphEdit", empty_reset)
	_add_minimap(theme)
	EvaFileDialogStyle.add_theme_items(theme)
	theme.set_constant("port_hotzone_inner_extent", "GraphEdit", 12)
	theme.set_constant("port_hotzone_outer_extent", "GraphEdit", 16)
	theme.set_constant("connection_hover_thickness", "GraphEdit", 0)
	theme.set_color("connection_rim_color", "GraphEdit", BG_DEEP)
	theme.set_color("connection_hover_tint_color", "GraphEdit", Color(1.0, 1.0, 1.0, 0.15))
	theme.set_color("connection_valid_target_tint_color", "GraphEdit", Color(ACCENT, 0.6))
	theme.set_color("selection_fill", "GraphEdit", Color(ACCENT, 0.14))
	theme.set_color("selection_stroke", "GraphEdit", Color(ACCENT, 0.85))
	theme.set_color("activity", "GraphEdit", ACCENT)
	var port_icon: ImageTexture = ImageTexture.create_from_image(
		Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	)
	theme.set_icon("port", "GraphNode", port_icon)
	theme.set_constant("port_h_offset", "GraphNode", 0)


static func _add_misc(theme: Theme, ui_scale: float) -> void:
	var vsep: StyleBoxLine = StyleBoxLine.new()
	vsep.color = BORDER_SUBTLE
	vsep.vertical = true
	vsep.grow_begin = -8.0
	vsep.grow_end = -8.0
	theme.set_stylebox("separator", "VSeparator", vsep)
	theme.set_constant("separation", "VSeparator", 9)
	var hsep: StyleBoxLine = StyleBoxLine.new()
	hsep.color = BORDER_SUBTLE
	theme.set_stylebox("separator", "HSeparator", hsep)
	theme.set_constant("separation", "HSeparator", 9)
	var split_grabber: StyleBoxFlat = make_flat_box(
		BG_DEEP,
		Color.TRANSPARENT,
		0,
		RADIUS_PANEL,
		0,
		0,
	)
	theme.set_stylebox("split_bar_background", "HSplitContainer", split_grabber)
	theme.set_stylebox("split_bar_background", "VSplitContainer", split_grabber)
	theme.set_constant("separation", "HSplitContainer", 1)
	theme.set_constant("minimum_grab_thickness", "HSplitContainer", 8)
	theme.set_constant("separation", "VSplitContainer", 1)
	theme.set_constant("minimum_grab_thickness", "VSplitContainer", 8)
	var empty_tex: ImageTexture = ImageTexture.create_from_image(
		Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	)
	theme.set_icon("grabber", "HSplitContainer", empty_tex)
	theme.set_icon("grabber", "VSplitContainer", empty_tex)
	var v_scroll_empty: StyleBoxEmpty = make_empty_box(4, 0)
	var h_scroll_empty: StyleBoxEmpty = make_empty_box(0, 4)
	var v_grab_idle: StyleBoxFlat = _make_scrollbar_grabber(SCROLL_GRABBER, true)
	var v_grab_hi: StyleBoxFlat = _make_scrollbar_grabber(SCROLL_GRABBER_HOVER, true)
	var v_grab_drag: StyleBoxFlat = _make_scrollbar_grabber(ACCENT, true)
	var h_grab_idle: StyleBoxFlat = _make_scrollbar_grabber(SCROLL_GRABBER, false)
	var h_grab_hi: StyleBoxFlat = _make_scrollbar_grabber(SCROLL_GRABBER_HOVER, false)
	var h_grab_drag: StyleBoxFlat = _make_scrollbar_grabber(ACCENT, false)
	theme.set_stylebox("scroll", "VScrollBar", v_scroll_empty)
	theme.set_stylebox("scroll_focus", "VScrollBar", v_scroll_empty)
	theme.set_stylebox("grabber", "VScrollBar", v_grab_idle)
	theme.set_stylebox("grabber_highlight", "VScrollBar", v_grab_hi)
	theme.set_stylebox("grabber_pressed", "VScrollBar", v_grab_drag)
	theme.set_stylebox("scroll", "HScrollBar", h_scroll_empty)
	theme.set_stylebox("scroll_focus", "HScrollBar", h_scroll_empty)
	theme.set_stylebox("grabber", "HScrollBar", h_grab_idle)
	theme.set_stylebox("grabber_highlight", "HScrollBar", h_grab_hi)
	theme.set_stylebox("grabber_pressed", "HScrollBar", h_grab_drag)
	for bar_type: String in ["VScrollBar", "HScrollBar"]:
		for arrow_icon: String in [
			"increment",
			"increment_highlight",
			"increment_pressed",
			"decrement",
			"decrement_highlight",
			"decrement_pressed",
		]:
			theme.set_icon(arrow_icon, bar_type, empty_tex)
	theme.set_stylebox(
		"background",
		"ProgressBar",
		make_flat_box(BG_RAISED, BORDER_SUBTLE, 1, RADIUS_CARD, 0, 0),
	)
	theme.set_stylebox(
		"fill",
		"ProgressBar",
		make_flat_box(ACCENT, Color.TRANSPARENT, 0, RADIUS_CARD, 0, 0),
	)
	theme.set_color("font_color", "CheckBox", TEXT_PRIMARY)
	theme.set_color("font_hover_color", "CheckBox", TEXT_PRIMARY)
	theme.set_color("font_pressed_color", "CheckBox", TEXT_PRIMARY)
	theme.set_color("font_hover_pressed_color", "CheckBox", TEXT_PRIMARY)
	theme.set_color("font_disabled_color", "CheckBox", TEXT_FAINT)
	theme.set_color("font_color", "CheckButton", TEXT_PRIMARY)
	theme.set_color("font_hover_color", "CheckButton", TEXT_PRIMARY)
	theme.set_color("font_pressed_color", "CheckButton", TEXT_PRIMARY)
	theme.set_color("font_hover_pressed_color", "CheckButton", TEXT_PRIMARY)
	theme.set_color("font_disabled_color", "CheckButton", TEXT_FAINT)
	theme.set_constant("h_separation", "CheckBox", SP_8)
	theme.set_constant("h_separation", "CheckButton", SP_8)
	# CheckBox/CheckButton fall back to the Button type: its 16 px icon_max_width squeezed the
	# 36x20 toggle track. 0 = no limit, the generated textures are drawn at their own size.
	theme.set_constant("icon_max_width", "CheckBox", 0)
	theme.set_constant("icon_max_width", "CheckButton", 0)
	for state_name: String in ["normal", "pressed", "hover", "hover_pressed", "disabled"]:
		theme.set_stylebox(state_name, "CheckBox", make_empty_box(2, 2))
		theme.set_stylebox(state_name, "CheckButton", make_empty_box(2, 2))
	apply_toggle_icons(theme, ui_scale)


static func _make_scrollbar_grabber(col: Color, vertical: bool) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(0)
	sb.shadow_size = 0
	sb.border_color = Color.TRANSPARENT
	sb.border_blend = false
	if vertical:
		sb.border_width_left = 2
		sb.border_width_right = 2
		sb.content_margin_left = 4.0
		sb.content_margin_right = 4.0
	else:
		sb.border_width_top = 2
		sb.border_width_bottom = 2
		sb.content_margin_top = 4.0
		sb.content_margin_bottom = 4.0
	return sb
