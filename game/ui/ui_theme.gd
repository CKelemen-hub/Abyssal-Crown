class_name UiTheme
## Colours, fonts and spacing from the Abyssal Crown design system, in one place.
## Fonts load from res://assets/fonts/ (Crimson Pro, Commissioner, Source Code Pro,
## all SIL Open Font License, see assets/fonts/licenses/). If a file is missing,
## the closest installed font is used instead.

# Surfaces: obsidian tiers that stay quiet behind character art.
const SURFACE_LOWEST := Color(0.043, 0.055, 0.082)   # #0B0E15
const SURFACE := Color(0.063, 0.075, 0.102)          # #10131A
const SURFACE_LOW := Color(0.098, 0.106, 0.137)      # #191B23
const SURFACE_CONTAINER := Color(0.114, 0.125, 0.153)  # #1D2027
const SURFACE_HIGH := Color(0.153, 0.165, 0.196)     # #272A32
const OUTLINE_VARIANT := Color(0.235, 0.286, 0.278)  # #3C4947
const OUTLINE := Color(0.522, 0.58, 0.565)           # #859490
const ON_SURFACE := Color(0.878, 0.886, 0.925)       # #E0E2EC
const ON_SURFACE_VARIANT := Color(0.733, 0.792, 0.776)  # #BBCAC6

# Accents.
const PRIMARY := Color(0.31, 0.859, 0.784)           # #4FDBC8 shadow teal
const SECONDARY := Color(0.365, 0.902, 1.0)          # #5DE6FF storm cyan
const TERTIARY := Color(1.0, 0.702, 0.714)           # #FFB3B6 sacrifice crimson
const TERTIARY_STRONG := Color(0.745, 0.0, 0.216)    # #BE0037

# Spacing (8 px rhythm).
const GUTTER_SM := 8
const GUTTER_MD := 16
const GUTTER_LG := 24
const GUTTER_XL := 32

const FONT_FOLDER := "res://assets/fonts/"

static var _fonts := {}


## Crimson Pro: champion names and screen titles.
static func display_font() -> Font:
	return _font("display", ["CrimsonPro-VariableFont_wght.ttf", "CrimsonPro-Bold.ttf"], ["Crimson Pro", "Georgia", "Palatino Linotype", "Times New Roman"], 700)


## Commissioner: descriptions, buttons, labels.
static func body_font(semibold: bool = false) -> Font:
	var files := ["Commissioner-VariableFont_wght.ttf", "Commissioner-VariableFont_FLAR,VOLM,slnt,wght.ttf"]
	if semibold:
		return _font("body_semibold", files + ["Commissioner-SemiBold.ttf"], ["Commissioner", "Segoe UI Semibold", "Segoe UI", "Arial"], 600)
	return _font("body", files + ["Commissioner-Regular.ttf"], ["Commissioner", "Segoe UI", "Arial"], 400)


## Source Code Pro: key binds, cooldowns, numbers.
static func mono_font() -> Font:
	return _font("mono", ["SourceCodePro-VariableFont_wght.ttf", "SourceCodePro-Medium.ttf"], ["Source Code Pro", "Consolas", "Courier New"], 500)


## A font with extra space between letters (for small uppercase labels).
static func spaced(font: Font, spacing: int) -> FontVariation:
	var variation: FontVariation
	if font is FontVariation:
		# Copy it, so the chosen weight is kept.
		variation = font.duplicate()
	else:
		variation = FontVariation.new()
		variation.base_font = font
	variation.spacing_glyph = spacing
	return variation


static func label(text: String, font: Font, font_size: int, color: Color) -> Label:
	var result := Label.new()
	result.text = text
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.add_theme_font_override("font", font)
	result.add_theme_font_size_override("font_size", font_size)
	result.add_theme_color_override("font_color", color)
	return result


## A flat panel style: fill, 1 px hairline border, slightly sharp corners.
static func panel(fill: Color, border: Color = Color.TRANSPARENT, border_width: int = 1, radius: int = 4) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_width if border.a > 0.0 else 0)
	style.set_corner_radius_all(radius)
	return style


static func _font(key: String, files: Array, names: Array, weight: int) -> Font:
	if _fonts.has(key):
		return _fonts[key]
	var system := SystemFont.new()
	system.font_names = PackedStringArray(names)
	system.font_weight = weight
	var font: Font = system
	for file: String in files:
		var path := FONT_FOLDER + file
		if not ResourceLoader.exists(path):
			continue
		var loaded: Font = load(path)
		if "VariableFont" in file:
			# One file holds every weight: pick the one this style uses.
			var variation := FontVariation.new()
			variation.base_font = loaded
			# Keyed by the axis's numeric tag: Godot does not match the text "wght".
			var weight_axis := TextServerManager.get_primary_interface().name_to_tag("wght")
			variation.variation_opentype = {weight_axis: weight}
			loaded = variation
		# Any symbol the font lacks is drawn with the installed font instead.
		loaded.fallbacks = [system]
		font = loaded
		break
	_fonts[key] = font
	return font
