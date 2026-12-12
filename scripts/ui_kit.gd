extends RefCounted
## 界面小工具：统一的字体 / 配色 / 控件样式

const FONT_PATH := "res://fonts/LXGWWenKai-Medium.ttf"

const GOLD := Color(0.94, 0.82, 0.56)
const GOLD_HI := Color(1.0, 0.90, 0.70)
const JADE := Color(0.62, 0.92, 0.96)
const DIM := Color(0.60, 0.68, 0.76)
const PAPER := Color(0.93, 0.94, 0.92)
const RED := Color(0.96, 0.55, 0.55)
const PURPLE := Color(0.86, 0.62, 1.0)

static var _font: FontFile


static func font() -> FontFile:
	if _font == null:
		_font = load(FONT_PATH)
	return _font


static func label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func glow(text: String, size: int, color: Color, outline: int) -> Label:
	var l := label(text, size, color)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.05, 1.0))
	l.add_theme_constant_override("outline_size", outline)
	l.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.5))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 4)
	return l


static func panel(bg: Color, border: Color, bw: int, radius: int, shadow: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	if shadow > 0:
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.40)
		sb.shadow_size = shadow
		sb.shadow_offset = Vector2(0, 5)
	return sb


static func flat_button(w: float, h: float) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(w, h)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b


static func style_button(b: Button, accent: Color, enabled: bool) -> void:
	var bg := Color(accent.r * 0.35, accent.g * 0.30, accent.b * 0.18, 0.45) if enabled \
		else Color(0.04, 0.07, 0.10, 0.55)
	var border := Color(accent.r, accent.g, accent.b, 0.85) if enabled else Color(0.30, 0.38, 0.46, 0.28)
	var sb := panel(bg, border, 2 if enabled else 1, 14, 10 if enabled else 0)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("pressed",
		panel(Color(bg.r, bg.g, bg.b, minf(bg.a * 1.6, 1.0)), border, 2, 14, 0))


static func section_title(text: String, y: float, parent: Control) -> Label:
	var l := label(text, 20, Color(GOLD.r, GOLD.g, GOLD.b, 0.55))
	l.position = Vector2(44, y)
	l.size = Vector2(400, 28)
	parent.add_child(l)
	return l
