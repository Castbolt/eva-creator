class_name LauncherTheme
extends RefCounted
## Launcher theme tokens — Castbolt Product UI System (v2), synced with `EvaEditorTheme`.

const ICON_DIR: String = "res://assets/icons/"
const APP_ICON_PNG: String = "res://assets/icons/eva-creator-128.png"
const CASTBOLT_MARK_PATH: String = "res://assets/icons/castbolt-mark.svg"

# Surfaces (Castbolt Product UI System v2 — warm charcoal)
const BG_DEEP: Color = Color("#11110F")
const BG_BASE: Color = Color("#161614")
const SURFACE: Color = Color("#1E1E1B")
const SURFACE_RAISED: Color = Color("#272723")
const SURFACE_SELECTED: Color = Color("#34342F")

# Semantic surface aliases
const BG_DARK: Color = BG_BASE
const BG_PANEL: Color = SURFACE
const BG_RAISED: Color = SURFACE_RAISED
const BG_CARD: Color = SURFACE
const BG_HOVER: Color = SURFACE_SELECTED
const BG_PRESSED: Color = Color("#2D2D28")
const BG_SELECTED: Color = SURFACE_SELECTED
const BG_DISABLED_BORDER: Color = Color("#2A2A26")
const BG_NOTICE: Color = SURFACE

# Borders
const BORDER_SUBTLE: Color = Color("#33332E")
const BORDER_STRONG: Color = Color("#6B6A61")

# Working accent — Oxidized Copper (focus, outlines, icons, progress) + Deep Patina (solid fill)
const ACCENT: Color = Color("#709B91")
const ACCENT_HOVER: Color = Color("#83AEA4")
const ACCENT_FILL: Color = Color("#3F635B")
const ACCENT_FILL_HOVER: Color = Color("#497269")
const ACCENT_FILL_PRESSED: Color = Color("#32514A")
const ACCENT_STRONG: Color = ACCENT_FILL

# Text and icons (WCAG AA + CVD verified)
const TEXT_PRIMARY: Color = Color("#F3EFE6")
const TEXT_MUTED: Color = Color("#99978E")
const TEXT_MUTED_SELECTED: Color = Color("#AAA89F")
const TEXT_FAINT: Color = Color("#828078")
const TEXT_ON_ACCENT: Color = Color("#F3EFE6")
const TEXT_OK: Color = Color("#7DB06A")
const TEXT_WARN: Color = Color("#E09B3E")
const TEXT_ERROR: Color = Color("#D6635B")
const ICON_NORMAL: Color = Color("#C7C4B9")
const ICON_HOVER: Color = Color("#F3EFE6")
const ICON_DISABLED: Color = Color("#56554E")

# BRAND ONLY — STRICTLY FORBIDDEN on working controls (Brand Anchor only)
const BRAND_ACCENT: Color = Color("#F5C400")

# Metrics (4 px grid, Industrial Foundry / Swiss Print geometry)
const FONT_SIZE: int = 14
const FONT_SIZE_TITLE: int = 17
const FONT_SIZE_SMALL: int = 12
const FONT_SIZE_CAPS: int = 11
const HEADER_H: int = 64
const BUTTON_H: int = 40
const ICON_BTN: int = 32
const ICON_SIZE: int = 16
const RADIUS_PANEL: int = 0
const RADIUS_CARD: int = 0
const RADIUS: int = 2

const VAR_TOOL_BUTTON: StringName = &"ToolButton"
const VAR_PRIMARY_BUTTON: StringName = &"PrimaryButton"
const VAR_ACCENT_OUTLINE: StringName = &"AccentOutlineButton"
const VAR_GHOST_BUTTON: StringName = &"GhostButton"
const VAR_SECTION_HEADER: StringName = &"SectionHeader"

# Local SIL OFL 1.1 font bundle
const FONT_REGULAR_PATH: String = "res://assets/fonts/IBMPlexSans-Regular.ttf"
const FONT_BOLD_PATH: String = "res://assets/fonts/IBMPlexSans-SemiBold.ttf"
const FONT_MONO_PATH: String = "res://assets/fonts/IBMPlexMono-Medium.ttf"
const FONT_BRAND_PATH: String = "res://assets/fonts/ArchivoBlack-Regular.ttf"

static var _icon_cache: Dictionary[String, Texture2D] = { }
static var _app_icon: Texture2D = null
static var _base_font: Font = null
static var _bold_font: Font = null
static var _mono_font: Font = null
static var _brand_font: Font = null


static func base_font() -> Font:
	if _base_font == null:
		_base_font = _load_font(FONT_REGULAR_PATH)
	return _base_font


static func bold_font() -> Font:
	if _bold_font == null:
		_bold_font = _load_font(FONT_BOLD_PATH)
	return _bold_font


static func mono_font() -> Font:
	if _mono_font == null:
		_mono_font = _load_font(FONT_MONO_PATH)
	return _mono_font


static func brand_font() -> Font:
	if _brand_font == null:
		_brand_font = _load_font(FONT_BRAND_PATH)
	return _brand_font


static func _load_font(path: String) -> Font:
	var loaded: Font = load(path) as Font
	if loaded == null:
		push_error("Missing launcher font: %s" % path)
		return ThemeDB.fallback_font
	return loaded


static func icon(icon_name: String) -> Texture2D:
	if _icon_cache.has(icon_name):
		return _icon_cache[icon_name]
	var tex: Texture2D = load(ICON_DIR + icon_name + ".svg") as Texture2D
	if tex == null:
		push_error("Missing launcher icon: %s" % icon_name)
		return null
	_icon_cache[icon_name] = tex
	return tex


static func app_icon() -> Texture2D:
	if _app_icon != null:
		return _app_icon
	var raw: PackedByteArray = FileAccess.get_file_as_bytes(APP_ICON_PNG)
	if raw.is_empty():
		return null
	var img: Image = Image.new()
	if img.load_png_from_buffer(raw) != OK:
		return null
	_app_icon = ImageTexture.create_from_image(img)
	return _app_icon


static func make_flat_box(
	bg: Color,
	border: Color = Color.TRANSPARENT,
	border_width: int = 1,
	radius: int = RADIUS,
	pad_x: int = 12,
	pad_y: int = 8,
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


static func make_empty_box(pad_x: int, pad_y: int) -> StyleBoxEmpty:
	var sb: StyleBoxEmpty = StyleBoxEmpty.new()
	sb.content_margin_left = float(pad_x)
	sb.content_margin_right = float(pad_x)
	sb.content_margin_top = float(pad_y)
	sb.content_margin_bottom = float(pad_y)
	return sb


static func build_theme() -> Theme:
	var built: Theme = Theme.new()
	built.default_font = base_font()
	built.default_font_size = FONT_SIZE

	var empty: StyleBoxEmpty = StyleBoxEmpty.new()
	for type_name: String in ["Button", "CheckBox", "CheckButton", "RichTextLabel"]:
		built.set_stylebox("focus", type_name, empty)

	built.set_stylebox(
		"normal",
		"Button",
		make_flat_box(BG_RAISED, BORDER_SUBTLE, 1, RADIUS, 14, 8),
	)
	built.set_stylebox("hover", "Button", make_flat_box(BG_HOVER, BORDER_STRONG, 1, RADIUS, 14, 8))
	built.set_stylebox("pressed", "Button", make_flat_box(BG_PRESSED, ACCENT, 1, RADIUS, 14, 8))
	built.set_stylebox(
		"disabled",
		"Button",
		make_flat_box(BG_PANEL, BG_DISABLED_BORDER, 1, RADIUS, 14, 8),
	)
	built.set_color("font_color", "Button", TEXT_PRIMARY)
	built.set_color("font_hover_color", "Button", TEXT_PRIMARY)
	built.set_color("font_pressed_color", "Button", TEXT_PRIMARY)
	built.set_color("font_disabled_color", "Button", TEXT_FAINT)
	built.set_color("icon_normal_color", "Button", ICON_NORMAL)
	built.set_color("icon_hover_color", "Button", ICON_HOVER)
	built.set_color("icon_pressed_color", "Button", ICON_HOVER)
	built.set_color("icon_disabled_color", "Button", ICON_DISABLED)
	built.set_constant("icon_max_width", "Button", ICON_SIZE)
	built.set_constant("h_separation", "Button", 8)

	built.set_type_variation(VAR_PRIMARY_BUTTON, &"Button")
	built.set_stylebox(
		"normal",
		VAR_PRIMARY_BUTTON,
		make_flat_box(ACCENT_FILL, BORDER_SUBTLE, 1, RADIUS, 16, 8),
	)
	built.set_stylebox(
		"hover",
		VAR_PRIMARY_BUTTON,
		make_flat_box(ACCENT_FILL_HOVER, ACCENT, 1, RADIUS, 16, 8),
	)
	built.set_stylebox(
		"pressed",
		VAR_PRIMARY_BUTTON,
		make_flat_box(ACCENT_FILL_PRESSED, ACCENT, 1, RADIUS, 16, 8),
	)
	built.set_stylebox(
		"disabled",
		VAR_PRIMARY_BUTTON,
		make_flat_box(BG_RAISED, BG_DISABLED_BORDER, 1, RADIUS, 16, 8),
	)
	built.set_color("font_color", VAR_PRIMARY_BUTTON, TEXT_ON_ACCENT)
	built.set_color("font_hover_color", VAR_PRIMARY_BUTTON, TEXT_ON_ACCENT)
	built.set_color("font_pressed_color", VAR_PRIMARY_BUTTON, TEXT_ON_ACCENT)
	built.set_color("icon_normal_color", VAR_PRIMARY_BUTTON, TEXT_ON_ACCENT)
	built.set_color("icon_hover_color", VAR_PRIMARY_BUTTON, TEXT_ON_ACCENT)
	built.set_color("icon_pressed_color", VAR_PRIMARY_BUTTON, TEXT_ON_ACCENT)
	built.set_color("icon_disabled_color", VAR_PRIMARY_BUTTON, ICON_DISABLED)

	built.set_type_variation(VAR_ACCENT_OUTLINE, &"Button")
	built.set_stylebox(
		"normal",
		VAR_ACCENT_OUTLINE,
		make_flat_box(BG_RAISED, ACCENT, 1, RADIUS, 14, 8),
	)
	built.set_stylebox(
		"hover",
		VAR_ACCENT_OUTLINE,
		make_flat_box(BG_SELECTED, ACCENT_HOVER, 1, RADIUS, 14, 8),
	)
	built.set_stylebox(
		"pressed",
		VAR_ACCENT_OUTLINE,
		make_flat_box(BG_PRESSED, ACCENT, 1, RADIUS, 14, 8),
	)
	built.set_stylebox(
		"disabled",
		VAR_ACCENT_OUTLINE,
		make_flat_box(BG_PANEL, BG_DISABLED_BORDER, 1, RADIUS, 14, 8),
	)
	built.set_color("font_color", VAR_ACCENT_OUTLINE, TEXT_PRIMARY)
	built.set_color("icon_normal_color", VAR_ACCENT_OUTLINE, ACCENT)
	built.set_color("icon_hover_color", VAR_ACCENT_OUTLINE, TEXT_PRIMARY)

	built.set_type_variation(VAR_GHOST_BUTTON, &"Button")
	built.set_stylebox("normal", VAR_GHOST_BUTTON, make_empty_box(12, 8))
	built.set_stylebox(
		"hover",
		VAR_GHOST_BUTTON,
		make_flat_box(BG_HOVER, BORDER_SUBTLE, 1, RADIUS, 12, 8),
	)
	built.set_stylebox(
		"pressed",
		VAR_GHOST_BUTTON,
		make_flat_box(BG_PRESSED, BORDER_STRONG, 1, RADIUS, 12, 8),
	)
	built.set_stylebox("disabled", VAR_GHOST_BUTTON, make_empty_box(12, 8))
	built.set_color("font_color", VAR_GHOST_BUTTON, TEXT_MUTED)
	built.set_color("font_hover_color", VAR_GHOST_BUTTON, TEXT_PRIMARY)
	built.set_color("icon_normal_color", VAR_GHOST_BUTTON, TEXT_MUTED)
	built.set_color("icon_hover_color", VAR_GHOST_BUTTON, TEXT_PRIMARY)

	built.set_type_variation(VAR_TOOL_BUTTON, &"Button")
	built.set_stylebox("normal", VAR_TOOL_BUTTON, make_empty_box(7, 7))
	built.set_stylebox(
		"hover",
		VAR_TOOL_BUTTON,
		make_flat_box(BG_HOVER, Color.TRANSPARENT, 0, RADIUS, 7, 7),
	)
	built.set_stylebox(
		"pressed",
		VAR_TOOL_BUTTON,
		make_flat_box(BG_PRESSED, BORDER_SUBTLE, 1, RADIUS, 7, 7),
	)
	built.set_stylebox("disabled", VAR_TOOL_BUTTON, make_empty_box(7, 7))
	built.set_constant("icon_max_width", VAR_TOOL_BUTTON, ICON_SIZE)

	built.set_type_variation(VAR_SECTION_HEADER, &"Label")
	built.set_font("font", VAR_SECTION_HEADER, mono_font())
	built.set_font_size("font_size", VAR_SECTION_HEADER, FONT_SIZE_CAPS)
	built.set_color("font_color", VAR_SECTION_HEADER, TEXT_MUTED)

	for state_name: String in ["normal", "pressed", "hover", "hover_pressed", "disabled"]:
		built.set_stylebox(state_name, "CheckBox", make_empty_box(2, 2))
		built.set_stylebox(state_name, "CheckButton", make_empty_box(2, 2))
	built.set_color("font_color", "CheckBox", TEXT_PRIMARY)
	built.set_color("font_color", "CheckButton", TEXT_PRIMARY)
	built.set_color("font_color", "Label", TEXT_PRIMARY)
	built.set_color("default_color", "RichTextLabel", TEXT_PRIMARY)
	built.set_stylebox("normal", "RichTextLabel", make_empty_box(0, 0))
	built.set_stylebox(
		"background",
		"ProgressBar",
		make_flat_box(BG_DEEP, BORDER_SUBTLE, 1, RADIUS_PANEL, 0, 0),
	)
	built.set_stylebox(
		"fill",
		"ProgressBar",
		make_flat_box(ACCENT, Color.TRANSPARENT, 0, RADIUS_PANEL, 0, 0),
	)

	var scroll_track: StyleBoxFlat = make_flat_box(BG_BASE, Color.TRANSPARENT, 0, 0, 2, 2)
	var scroll_grabber: StyleBoxFlat = make_flat_box(BORDER_SUBTLE, Color.TRANSPARENT, 0, 0, 0, 0)
	var scroll_grabber_hi: StyleBoxFlat = make_flat_box(
		BORDER_STRONG,
		Color.TRANSPARENT,
		0,
		0,
		0,
		0,
	)
	for bar_type: String in ["VScrollBar", "HScrollBar"]:
		built.set_stylebox("scroll", bar_type, scroll_track)
		built.set_stylebox("grabber", bar_type, scroll_grabber)
		built.set_stylebox("grabber_highlight", bar_type, scroll_grabber_hi)
		built.set_stylebox("grabber_pressed", bar_type, scroll_grabber_hi)

	var hsep: StyleBoxLine = StyleBoxLine.new()
	hsep.color = BORDER_SUBTLE
	built.set_stylebox("separator", "HSeparator", hsep)
	built.set_constant("separation", "HSeparator", 1)

	var tip_sb: StyleBoxFlat = make_flat_box(SURFACE_RAISED, BORDER_STRONG, 1, RADIUS_PANEL, 9, 5)
	built.set_stylebox("panel", "TooltipPanel", tip_sb)
	built.set_font_size("font_size", "TooltipLabel", FONT_SIZE_SMALL)
	built.set_color("font_color", "TooltipLabel", TEXT_PRIMARY)
	return built
