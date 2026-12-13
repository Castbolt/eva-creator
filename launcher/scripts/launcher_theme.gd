class_name LauncherTheme
extends RefCounted
## Launcher theme tokens — Castbolt Product UI System (v2), synced with `EvaEditorTheme`.

const ICON_DIR: String = "res://assets/icons/"
const APP_ICON_PNG: String = "res://assets/icons/eva-creator-128.png"
const APP_ICON_PNG_PATTERN: String = "res://assets/icons/eva-creator-%d.png"
## Raster sizes shipped in assets/icons (16 = micro, 24–32 = small drawing, 48+ = master).
const APP_ICON_SIZES: PackedInt32Array = [16, 24, 32, 48, 64, 128, 256, 512]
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
const BG_FOOTER: Color = BG_BASE
const BG_HOVER: Color = SURFACE_SELECTED
const BG_PRESSED: Color = Color("#2E2E29")
const BG_SELECTED: Color = SURFACE_SELECTED
const BG_DISABLED_BORDER: Color = Color("#2C2C27")
const BG_NOTICE: Color = SURFACE

# Borders & Pass 3 contrast aliases (§0.1, synced with EvaEditorTheme)
const BORDER_SUBTLE: Color = Color("#33332E")
const BORDER_STRONG: Color = Color("#6B6A61")
const BORDER_ON_RAISED: Color = TEXT_FAINT
const PRIMARY_HOVER_BORDER: Color = ACCENT_HOVER
const SCROLL_GRABBER: Color = TEXT_FAINT
const SCROLL_GRABBER_HOVER: Color = TEXT_MUTED

# Working accent — Oxidized Copper (focus, outlines, icons, progress) + Deep Patina (solid fill)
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
const TEXT_INFO: Color = Color("#8298AA")
const ICON_NORMAL: Color = Color("#C7C4B9")
const ICON_HOVER: Color = Color("#F3EFE6")
const ICON_DISABLED: Color = Color("#56554E")

# BRAND ONLY — STRICTLY FORBIDDEN on working controls (Brand Anchor only)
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
const FOCUS_W: int = 2
const FOCUS_OFFSET: int = 2
const FONT_TITLE: int = 20
const FONT_SECTION: int = 16
const FONT_BODY: int = 14
const FONT_LABEL: int = 12
const FONT_DATA: int = 12
const FONT_CAPS: int = 11
const FONT_SIZE: int = FONT_BODY
const FONT_SIZE_TITLE: int = 17
const FONT_SIZE_SMALL: int = FONT_LABEL
const FONT_SIZE_CAPS: int = FONT_CAPS
const HEADER_H: int = 64
const BUTTON_H: int = 40
## Dialog chrome (spec §15.1), same values as the editor.
const DIALOG_TITLE_H: int = 40
const DIALOG_FOOTER_H: int = SP_12 + CONTROL_H + SP_12
const ICON_BTN: int = 32
const ICON_SIZE: int = 16
const RADIUS_PANEL: int = 0
const RADIUS_CARD: int = 0
const RADIUS: int = 2

const VAR_TOOL_BUTTON: StringName = &"ToolButton"
const VAR_PRIMARY_BUTTON: StringName = &"PrimaryButton"
const VAR_ACCENT_OUTLINE: StringName = &"AccentOutlineButton"
const VAR_GHOST_BUTTON: StringName = &"GhostButton"
## Text link (ACCENT_HOVER, underlined on hover by `LauncherTheme.underline_on_hover`).
const VAR_LINK_BUTTON: StringName = &"LinkTextButton"
const VAR_DESTRUCTIVE_BUTTON: StringName = &"DestructiveButton"
const VAR_SECTION_HEADER: StringName = &"SectionHeader"

# Local SIL OFL 1.1 font bundle
const FONT_REGULAR_PATH: String = "res://assets/fonts/IBMPlexSans-Regular.ttf"
const FONT_BOLD_PATH: String = "res://assets/fonts/IBMPlexSans-SemiBold.ttf"
const FONT_MONO_PATH: String = "res://assets/fonts/IBMPlexMono-Medium.ttf"
const FONT_BRAND_PATH: String = "res://assets/fonts/ArchivoBlack-Regular.ttf"

static var _icon_cache: Dictionary[String, Texture2D] = { }
static var _sized_icon_cache: Dictionary[String, Texture2D] = { }
static var _app_icon: Texture2D = null
static var _app_icon_by_size: Dictionary[int, Texture2D] = { }
static var _base_font: Font = null
static var _bold_font: Font = null
static var _mono_font: Font = null
static var _caps_font: FontVariation = null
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


static func caps_font() -> Font:
	if _caps_font == null:
		_caps_font = FontVariation.new()
		_caps_font.base_font = mono_font()
		_caps_font.spacing_glyph = 1
	return _caps_font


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


static func icon_sized(icon_name: String, px: int = ICON_SIZE) -> Texture2D:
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


## App icon for a logical size at a UI scale: the raster is picked by **device** size (UI spec
## §0.10), so 32 logical px use the small drawing at 1x and the master drawing at 2x.
static func app_icon_for(logical_px: int, ui_scale: float = 1.0) -> Texture2D:
	var device_px: int = roundi(float(logical_px) * maxf(ui_scale, 1.0))
	var chosen: int = APP_ICON_SIZES[APP_ICON_SIZES.size() - 1]
	for candidate: int in APP_ICON_SIZES:
		if candidate >= device_px:
			chosen = candidate
			break
	if _app_icon_by_size.has(chosen):
		return _app_icon_by_size[chosen]
	var raw: PackedByteArray = FileAccess.get_file_as_bytes(APP_ICON_PNG_PATTERN % chosen)
	if raw.is_empty():
		return app_icon()
	var img: Image = Image.new()
	if img.load_png_from_buffer(raw) != OK:
		return app_icon()
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_app_icon_by_size[chosen] = tex
	return tex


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


## 8 px thick grabber that paints only its 4 px centre (spec §9).
static func make_scrollbar_grabber(col: Color, vertical: bool) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = col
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


static func make_empty_box(pad_x: int, pad_y: int) -> StyleBoxEmpty:
	var sb: StyleBoxEmpty = StyleBoxEmpty.new()
	sb.content_margin_left = float(pad_x)
	sb.content_margin_right = float(pad_x)
	sb.content_margin_top = float(pad_y)
	sb.content_margin_bottom = float(pad_y)
	return sb


## Shared keyboard focus ring (2 px ACCENT, 2 px offset outside control).
static func focus_ring() -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = ACCENT
	sb.set_border_width_all(FOCUS_W)
	sb.shadow_size = 0
	sb.set_corner_radius_all(RADIUS + FOCUS_OFFSET)
	sb.set_expand_margin_all(float(FOCUS_W + FOCUS_OFFSET))
	return sb


## Procedural square CheckButton icon (36x20 at 1x) synced with EvaEditorTheme.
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


## Procedural square CheckBox icon (16x16 at 1x) synced with EvaEditorTheme.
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
	var built: Theme = Theme.new()
	built.default_font = base_font()
	built.default_font_size = FONT_SIZE

	var ring: StyleBoxFlat = focus_ring()
	for type_name: String in ["Button", "CheckBox", "CheckButton"]:
		built.set_stylebox("focus", type_name, ring)
	built.set_stylebox("focus", "RichTextLabel", StyleBoxEmpty.new())

	built.set_stylebox(
		"normal",
		"Button",
		make_flat_box(SURFACE_RAISED, BORDER_STRONG, 1, RADIUS, SP_12, 7),
	)
	built.set_stylebox(
		"hover",
		"Button",
		make_flat_box(SURFACE_SELECTED, TEXT_MUTED, 1, RADIUS, SP_12, 7),
	)
	built.set_stylebox("pressed", "Button", make_flat_box(BG_DEEP, ACCENT, 1, RADIUS, SP_12, 7))
	built.set_stylebox(
		"hover_pressed",
		"Button",
		make_flat_box(BG_DEEP, ACCENT, 1, RADIUS, SP_12, 7),
	)
	built.set_stylebox(
		"disabled",
		"Button",
		make_flat_box(SURFACE_RAISED, BG_DISABLED_BORDER, 1, RADIUS, SP_12, 7),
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
	built.set_constant("h_separation", "Button", SP_8)

	built.set_type_variation(VAR_PRIMARY_BUTTON, &"Button")
	var primary_hover: StyleBoxFlat = make_flat_box(
		ACCENT_FILL,
		PRIMARY_HOVER_BORDER,
		1,
		RADIUS,
		SP_12,
		7,
	)
	built.set_stylebox(
		"normal",
		VAR_PRIMARY_BUTTON,
		make_flat_box(ACCENT_FILL, Color.TRANSPARENT, 0, RADIUS, SP_12, 7),
	)
	built.set_stylebox("hover", VAR_PRIMARY_BUTTON, primary_hover)
	built.set_stylebox("hover_pressed", VAR_PRIMARY_BUTTON, primary_hover)
	built.set_stylebox(
		"pressed",
		VAR_PRIMARY_BUTTON,
		make_flat_box(ACCENT_FILL_PRESSED, Color.TRANSPARENT, 0, RADIUS, SP_12, 7),
	)
	built.set_stylebox(
		"disabled",
		VAR_PRIMARY_BUTTON,
		make_flat_box(SURFACE_RAISED, BG_DISABLED_BORDER, 1, RADIUS, SP_12, 7),
	)
	built.set_stylebox("focus", VAR_PRIMARY_BUTTON, ring)
	built.set_color("font_color", VAR_PRIMARY_BUTTON, TEXT_ON_ACCENT)
	built.set_color("font_hover_color", VAR_PRIMARY_BUTTON, TEXT_ON_ACCENT)
	built.set_color("font_pressed_color", VAR_PRIMARY_BUTTON, TEXT_ON_ACCENT)
	built.set_color("font_hover_pressed_color", VAR_PRIMARY_BUTTON, TEXT_ON_ACCENT)
	built.set_color("font_disabled_color", VAR_PRIMARY_BUTTON, TEXT_FAINT)
	built.set_color("icon_normal_color", VAR_PRIMARY_BUTTON, TEXT_ON_ACCENT)
	built.set_color("icon_hover_color", VAR_PRIMARY_BUTTON, TEXT_ON_ACCENT)
	built.set_color("icon_pressed_color", VAR_PRIMARY_BUTTON, TEXT_ON_ACCENT)
	built.set_color("icon_hover_pressed_color", VAR_PRIMARY_BUTTON, TEXT_ON_ACCENT)
	built.set_color("icon_disabled_color", VAR_PRIMARY_BUTTON, ICON_DISABLED)

	built.set_type_variation(VAR_ACCENT_OUTLINE, &"Button")
	built.set_stylebox(
		"normal",
		VAR_ACCENT_OUTLINE,
		make_flat_box(SURFACE_RAISED, ACCENT, 1, RADIUS, SP_12, 6),
	)
	built.set_stylebox(
		"hover",
		VAR_ACCENT_OUTLINE,
		make_flat_box(SURFACE_SELECTED, ACCENT_HOVER, 1, RADIUS, SP_12, 6),
	)
	built.set_stylebox(
		"pressed",
		VAR_ACCENT_OUTLINE,
		make_flat_box(BG_DEEP, ACCENT, 1, RADIUS, SP_12, 6),
	)
	built.set_stylebox(
		"disabled",
		VAR_ACCENT_OUTLINE,
		make_flat_box(SURFACE_RAISED, BG_DISABLED_BORDER, 1, RADIUS, SP_12, 6),
	)
	built.set_stylebox("focus", VAR_ACCENT_OUTLINE, ring)
	built.set_color("font_color", VAR_ACCENT_OUTLINE, TEXT_PRIMARY)
	built.set_color("icon_normal_color", VAR_ACCENT_OUTLINE, ACCENT)
	built.set_color("icon_hover_color", VAR_ACCENT_OUTLINE, TEXT_PRIMARY)

	built.set_type_variation(VAR_GHOST_BUTTON, &"Button")
	built.set_stylebox("normal", VAR_GHOST_BUTTON, make_empty_box(SP_12, 7))
	built.set_stylebox(
		"hover",
		VAR_GHOST_BUTTON,
		make_flat_box(SURFACE_SELECTED, Color.TRANSPARENT, 0, RADIUS, SP_12, 7),
	)
	built.set_stylebox(
		"pressed",
		VAR_GHOST_BUTTON,
		make_flat_box(BG_DEEP, Color.TRANSPARENT, 0, RADIUS, SP_12, 7),
	)
	built.set_stylebox(
		"hover_pressed",
		VAR_GHOST_BUTTON,
		make_flat_box(BG_DEEP, Color.TRANSPARENT, 0, RADIUS, SP_12, 7),
	)
	built.set_stylebox("disabled", VAR_GHOST_BUTTON, make_empty_box(SP_12, 7))
	built.set_stylebox("focus", VAR_GHOST_BUTTON, ring)
	built.set_color("font_color", VAR_GHOST_BUTTON, TEXT_PRIMARY)
	built.set_color("font_hover_color", VAR_GHOST_BUTTON, TEXT_PRIMARY)
	built.set_color("font_pressed_color", VAR_GHOST_BUTTON, TEXT_PRIMARY)
	built.set_color("font_disabled_color", VAR_GHOST_BUTTON, TEXT_FAINT)
	built.set_color("icon_normal_color", VAR_GHOST_BUTTON, ICON_NORMAL)
	built.set_color("icon_hover_color", VAR_GHOST_BUTTON, ICON_HOVER)
	built.set_color("icon_disabled_color", VAR_GHOST_BUTTON, ICON_DISABLED)

	built.set_type_variation(VAR_LINK_BUTTON, &"Button")
	for state_name: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		built.set_stylebox(state_name, VAR_LINK_BUTTON, make_empty_box(2, 2))
	built.set_stylebox("focus", VAR_LINK_BUTTON, ring)
	for color_name: String in [
		"font_color",
		"font_hover_color",
		"font_pressed_color",
		"font_hover_pressed_color",
		"font_focus_color",
		"icon_normal_color",
		"icon_hover_color",
		"icon_pressed_color",
		"icon_focus_color",
	]:
		built.set_color(color_name, VAR_LINK_BUTTON, ACCENT_HOVER)
	built.set_color("font_disabled_color", VAR_LINK_BUTTON, TEXT_FAINT)
	built.set_color("icon_disabled_color", VAR_LINK_BUTTON, ICON_DISABLED)

	built.set_type_variation(VAR_DESTRUCTIVE_BUTTON, &"Button")
	built.set_stylebox(
		"normal",
		VAR_DESTRUCTIVE_BUTTON,
		make_flat_box(SURFACE, TEXT_ERROR, 1, RADIUS, SP_12, 7),
	)
	built.set_stylebox(
		"hover",
		VAR_DESTRUCTIVE_BUTTON,
		make_flat_box(SURFACE_SELECTED, TEXT_ERROR, 1, RADIUS, SP_12, 7),
	)
	built.set_stylebox(
		"pressed",
		VAR_DESTRUCTIVE_BUTTON,
		make_flat_box(BG_DEEP, TEXT_ERROR, 1, RADIUS, SP_12, 7),
	)
	built.set_stylebox(
		"disabled",
		VAR_DESTRUCTIVE_BUTTON,
		make_flat_box(SURFACE, BG_DISABLED_BORDER, 1, RADIUS, SP_12, 7),
	)
	built.set_stylebox("focus", VAR_DESTRUCTIVE_BUTTON, ring)
	built.set_color("font_color", VAR_DESTRUCTIVE_BUTTON, TEXT_PRIMARY)
	built.set_color("font_hover_color", VAR_DESTRUCTIVE_BUTTON, TEXT_PRIMARY)
	built.set_color("font_disabled_color", VAR_DESTRUCTIVE_BUTTON, TEXT_FAINT)
	built.set_color("icon_normal_color", VAR_DESTRUCTIVE_BUTTON, TEXT_ERROR)
	built.set_color("icon_hover_color", VAR_DESTRUCTIVE_BUTTON, TEXT_ERROR)
	built.set_color("icon_disabled_color", VAR_DESTRUCTIVE_BUTTON, ICON_DISABLED)

	built.set_type_variation(VAR_TOOL_BUTTON, &"Button")
	built.set_stylebox("normal", VAR_TOOL_BUTTON, make_empty_box(7, 7))
	built.set_stylebox(
		"hover",
		VAR_TOOL_BUTTON,
		make_flat_box(SURFACE_SELECTED, Color.TRANSPARENT, 0, RADIUS, 7, 7),
	)
	built.set_stylebox(
		"pressed",
		VAR_TOOL_BUTTON,
		make_flat_box(BG_DEEP, BORDER_SUBTLE, 1, RADIUS, 7, 7),
	)
	built.set_stylebox("disabled", VAR_TOOL_BUTTON, make_empty_box(7, 7))
	built.set_stylebox("focus", VAR_TOOL_BUTTON, ring)
	built.set_constant("icon_max_width", VAR_TOOL_BUTTON, ICON_SIZE)

	built.set_type_variation(VAR_SECTION_HEADER, &"Label")
	built.set_font("font", VAR_SECTION_HEADER, caps_font())
	built.set_font_size("font_size", VAR_SECTION_HEADER, FONT_CAPS)
	built.set_color("font_color", VAR_SECTION_HEADER, TEXT_MUTED)

	for state_name: String in ["normal", "pressed", "hover", "hover_pressed", "disabled"]:
		built.set_stylebox(state_name, "CheckBox", make_empty_box(2, 2))
		built.set_stylebox(state_name, "CheckButton", make_empty_box(2, 2))
	built.set_color("font_color", "CheckBox", TEXT_PRIMARY)
	built.set_color("font_hover_color", "CheckBox", TEXT_PRIMARY)
	built.set_color("font_disabled_color", "CheckBox", TEXT_FAINT)
	built.set_color("font_color", "CheckButton", TEXT_PRIMARY)
	built.set_color("font_hover_color", "CheckButton", TEXT_PRIMARY)
	built.set_color("font_disabled_color", "CheckButton", TEXT_FAINT)
	built.set_constant("h_separation", "CheckBox", SP_8)
	built.set_constant("h_separation", "CheckButton", SP_8)
	# CheckBox/CheckButton fall back to the Button type: its 16 px icon_max_width squeezed the
	# 36x20 toggle track. 0 = no limit, the generated textures are drawn at their own size.
	built.set_constant("icon_max_width", "CheckBox", 0)
	built.set_constant("icon_max_width", "CheckButton", 0)
	apply_toggle_icons(built, ui_scale)
	built.set_color("font_color", "Label", TEXT_PRIMARY)
	built.set_color("default_color", "RichTextLabel", TEXT_PRIMARY)
	built.set_font("normal_font", "RichTextLabel", base_font())
	built.set_font("bold_font", "RichTextLabel", bold_font())
	built.set_font("mono_font", "RichTextLabel", mono_font())
	built.set_font_size("normal_font_size", "RichTextLabel", FONT_SIZE)
	built.set_font_size("bold_font_size", "RichTextLabel", FONT_SIZE)
	built.set_font_size("mono_font_size", "RichTextLabel", FONT_DATA)
	built.set_constant("paragraph_separation", "RichTextLabel", SP_4)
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

	# Spec §9 / §0.1 C3: no track, 8 px hit thickness, 4 px painted grabber (2 px transparent
	# borders on the cross axis), idle SCROLL_GRABBER, hover SCROLL_GRABBER_HOVER, drag ACCENT.
	var grabber_cols: Array[Color] = [SCROLL_GRABBER, SCROLL_GRABBER_HOVER, ACCENT]
	var grabber_names: Array[String] = ["grabber", "grabber_highlight", "grabber_pressed"]
	for bar_type: String in ["VScrollBar", "HScrollBar"]:
		var vertical: bool = bar_type == "VScrollBar"
		var track: StyleBoxEmpty = make_empty_box(4, 0) if vertical else make_empty_box(0, 4)
		built.set_stylebox("scroll", bar_type, track)
		built.set_stylebox("scroll_focus", bar_type, track)
		for i: int in range(grabber_names.size()):
			built.set_stylebox(
				grabber_names[i],
				bar_type,
				make_scrollbar_grabber(grabber_cols[i], vertical),
			)

	var hsep: StyleBoxLine = StyleBoxLine.new()
	hsep.color = BORDER_SUBTLE
	built.set_stylebox("separator", "HSeparator", hsep)
	built.set_constant("separation", "HSeparator", 1)

	var tip_sb: StyleBoxFlat = make_flat_box(
		SURFACE_RAISED,
		BORDER_ON_RAISED,
		1,
		RADIUS_PANEL,
		9,
		5,
	)
	built.set_stylebox("panel", "TooltipPanel", tip_sb)

	# Modal dialogs (rollback confirmation), synced with EvaEditorTheme window styling.
	# The title strip is raised; its frame uses the contextual BORDER_ON_RAISED (§0.1 C4).
	var win_sb: StyleBoxFlat = make_flat_box(
		SURFACE_RAISED,
		BORDER_ON_RAISED,
		1,
		RADIUS_PANEL,
		0,
		0,
	)
	win_sb.expand_margin_top = 40.0
	win_sb.expand_margin_left = 1.0
	win_sb.expand_margin_right = 1.0
	win_sb.expand_margin_bottom = 1.0
	built.set_stylebox("embedded_border", "Window", win_sb)
	built.set_stylebox("embedded_unfocused_border", "Window", win_sb)
	built.set_constant("title_height", "Window", 40)
	built.set_font("title_font", "Window", bold_font())
	built.set_font_size("title_font_size", "Window", FONT_BODY)
	built.set_color("title_color", "Window", TEXT_PRIMARY)
	built.set_icon("close", "Window", icon_sized("x", ICON_SIZE))
	built.set_icon("close_pressed", "Window", icon_sized("x", ICON_SIZE))
	built.set_stylebox(
		"panel",
		"AcceptDialog",
		make_flat_box(BG_PANEL, Color.TRANSPARENT, 0, RADIUS_PANEL, SP_24, SP_16),
	)
	built.set_constant("buttons_separation", "AcceptDialog", SP_8)
	built.set_font_size("font_size", "TooltipLabel", FONT_SIZE_SMALL)
	built.set_color("font_color", "TooltipLabel", TEXT_PRIMARY)
	return built


## Draws a 1 px underline under a link button's text while the pointer is over it.
static func underline_on_hover(button: Button) -> void:
	var redraw: Callable = button.queue_redraw
	var _ce: int = button.mouse_entered.connect(redraw)
	var _cx: int = button.mouse_exited.connect(redraw)
	var _cd: int = button.draw.connect(_draw_link_underline.bind(button))


static func _draw_link_underline(button: Button) -> void:
	if not button.is_hovered() or button.disabled:
		return
	var font: Font = button.get_theme_font("font")
	var font_size: int = button.get_theme_font_size("font_size")
	var text_size: Vector2 = font.get_string_size(
		button.tr(button.text),
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		font_size,
	)
	var text_w: float = text_size.x
	var box: StyleBox = button.get_theme_stylebox("normal")
	var left: float = box.get_margin(SIDE_LEFT)
	var baseline: float = (
		(button.size.y - font.get_height(font_size)) * 0.5 + font.get_ascent(font_size) + 2.0
	)
	button.draw_line(
		Vector2(left, baseline),
		Vector2(left + text_w, baseline),
		button.get_theme_color("font_hover_color"),
		1.0,
	)
