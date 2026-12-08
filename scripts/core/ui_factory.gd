class_name UIFactory
extends RefCounted
## Shared visual language for every screen.

const BG := Color("#14111d")
const PANEL := Color("#211c2d")
const PANEL_SOFT := Color("#2a2436")
const PANEL_DARK := Color("#171320")
const AMBER := Color("#f0c47c")
const GOLD := Color("#d5a15c")
const CRYSTAL := Color("#9fe3dc")
const CREAM := Color("#ece2d1")
const MUTED := Color("#a79f94")
const DANGER := Color("#dd7364")
const GREEN := Color("#9cc98a")
const BORDER := Color("#7c6448")

static var _font_cache: Dictionary = {}


static func clear_cache() -> void:
	_font_cache.clear()


static func font(kind: String = "sans") -> Font:
	if _font_cache.has(kind):
		return _font_cache[kind]
	var path := "res://assets/fonts/AlegreyaSans-Regular.ttf"
	match kind:
		"cinzel": path = "res://assets/fonts/Cinzel.ttf"
		"serif": path = "res://assets/fonts/Alegreya.ttf"
		"italic": path = "res://assets/fonts/Alegreya-Italic.ttf"
		"bold": path = "res://assets/fonts/AlegreyaSans-Bold.ttf"
	var f: Font = load(path)
	if f == null:
		f = ThemeDB.fallback_font
	_font_cache[kind] = f
	return f


static func label(text: String, size: int = 18, color: Color = CREAM, kind: String = "sans", wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(kind))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var outline := Color(0.04, 0.03, 0.06, 0.85)
	l.add_theme_color_override("font_outline_color", outline)
	l.add_theme_constant_override("outline_size", 0)
	return l


static func title(text: String, size: int = 34, color: Color = AMBER) -> Label:
	return label(text, size, color, "cinzel")


static func style(bg: Color, border: Color = BORDER, radius: int = 8, border_w: int = 1, margin: int = 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.corner_radius_top_left = radius
	s.corner_radius_top_right = radius
	s.corner_radius_bottom_left = radius
	s.corner_radius_bottom_right = radius
	s.border_width_left = border_w
	s.border_width_top = border_w
	s.border_width_right = border_w
	s.border_width_bottom = border_w
	s.border_color = border
	s.content_margin_left = margin
	s.content_margin_right = margin
	s.content_margin_top = margin * 0.6
	s.content_margin_bottom = margin * 0.6
	return s


static func panel(bg: Color = PANEL, border: Color = BORDER, radius: int = 10, margin: int = 16) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style(bg, border, radius, 1, margin))
	return p


static func button(text: String, min_width: float = 0.0, height: float = 42.0,
		size: int = 19, accent: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_width, height)
	b.add_theme_font_override("font", font("bold" if accent else "sans"))
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", CREAM if not accent else Color("#1b1420"))
	b.add_theme_color_override("font_hover_color", AMBER if not accent else Color("#1b1420"))
	b.add_theme_color_override("font_pressed_color", GOLD)
	b.add_theme_color_override("font_disabled_color", Color(0.6, 0.56, 0.52, 0.6))
	var base := PANEL_SOFT if not accent else AMBER
	var hover := Color("#3b3248") if not accent else Color("#f7d99b")
	var pressed := Color("#191521") if not accent else Color("#dcae68")
	b.add_theme_stylebox_override("normal", style(base, BORDER, 7, 1, 14))
	b.add_theme_stylebox_override("hover", style(hover, AMBER, 7, 1, 14))
	b.add_theme_stylebox_override("pressed", style(pressed, AMBER, 7, 1, 14))
	b.add_theme_stylebox_override("disabled", style(Color("#232029"), Color("#46404d"), 7, 1, 14))
	var focus := style(Color(0, 0, 0, 0), AMBER, 7, 2, 14)
	b.add_theme_stylebox_override("focus", focus)
	return b


static func icon_button(icon_path: String, px: float = 40.0, tip: String = "") -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(px, px)
	b.tooltip_text = tip
	var tex: Texture2D = load(icon_path)
	if tex:
		b.icon = tex
		b.expand_icon = true
	b.add_theme_stylebox_override("normal", style(Color(0.08, 0.07, 0.11, 0.75), BORDER, 20, 1, 4))
	b.add_theme_stylebox_override("hover", style(Color(0.16, 0.13, 0.20, 0.9), AMBER, 20, 1, 4))
	b.add_theme_stylebox_override("pressed", style(Color(0.20, 0.15, 0.11, 0.95), AMBER, 20, 1, 4))
	return b


static func texture(path: String, px: Vector2 = Vector2.ZERO, keep_aspect: bool = true) -> TextureRect:
	var t := TextureRect.new()
	var tex: Texture2D = load(path)
	if tex:
		t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if keep_aspect else TextureRect.STRETCH_SCALE
	if px != Vector2.ZERO:
		t.custom_minimum_size = px
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func progress(value: float, maximum: float, fill: Color, height: float = 12.0,
		bg: Color = Color("#17131f")) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.max_value = maxf(1.0, maximum)
	bar.value = clampf(value, 0.0, maximum)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, height)
	var bgs := style(bg, Color(0.05, 0.04, 0.07, 0.95), int(height * 0.5), 1, 1)
	var fills := style(fill, Color(1, 1, 1, 0.0), int(height * 0.5), 0, 1)
	bar.add_theme_stylebox_override("background", bgs)
	bar.add_theme_stylebox_override("fill", fills)
	return bar


static func spacer(px: float, horizontal: bool = false) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(px, 0) if horizontal else Vector2(0, px)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func dim() -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(0.03, 0.02, 0.05, 0.72)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_STOP
	return r


static func full_rect(c: Control) -> void:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.offset_left = 0
	c.offset_top = 0
	c.offset_right = 0
	c.offset_bottom = 0


static func wrap_text(text: String, width: float = 0) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.text = text
	r.fit_content = true
	r.scroll_active = false
	r.add_theme_font_override("normal_font", font("sans"))
	r.add_theme_font_size_override("normal_font_size", 17)
	r.add_theme_color_override("default_color", CREAM)
	if width > 0:
		r.custom_minimum_size.x = width
	return r


static func hline(color: Color = Color(0.45, 0.37, 0.28, 0.6)) -> Control:
	var line := ColorRect.new()
	line.color = color
	line.custom_minimum_size = Vector2(0, 1)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line
