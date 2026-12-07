class_name UITheme
extends RefCounted
## Paleta y estilos de la interfaz.

const GRAPHITE: Color = Color("15171a")
const STEEL: Color = Color("5a6068")
const RED: Color = Color("d1202f")
const ORANGE: Color = Color("ff7a1a")
const WHITE: Color = Color("f2f2f2")
const GREEN: Color = Color("2ee66b")
const AMBER: Color = Color("ffb020")
const FONT_SIZE: int = 22
const RADIUS: int = 4


static func build() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = FONT_SIZE
	theme.set_stylebox("normal", "Button", box(GRAPHITE.lightened(0.08), STEEL))
	theme.set_stylebox("hover", "Button", box(RED.darkened(0.3), RED))
	theme.set_stylebox("pressed", "Button", box(RED, ORANGE))
	theme.set_stylebox("focus", "Button", box(Color.TRANSPARENT, ORANGE))
	theme.set_stylebox("panel", "PanelContainer", box(Color(GRAPHITE, 0.92), STEEL))
	theme.set_stylebox("normal", "OptionButton", box(GRAPHITE.lightened(0.08), STEEL))
	theme.set_stylebox("hover", "OptionButton", box(GRAPHITE.lightened(0.15), RED))
	theme.set_color("font_color", "Label", WHITE)
	return theme


static func box(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(RADIUS)
	style.set_content_margin_all(12)
	return style


static func label(text: String, size: int, color: Color = WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	return l


static func button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(320, 56)
	b.pressed.connect(action)
	return b


## Placa inclinada estilo carreras (menú y garaje).
static func plate(fill: Color, edge: Color) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = fill
	st.border_color = edge
	st.set_border_width_all(1)
	st.border_width_left = 6
	st.skew = Vector2(0.28, 0.0)
	st.corner_radius_top_right = 4
	st.corner_radius_bottom_left = 4
	st.shadow_color = Color(0, 0, 0, 0.5)
	st.shadow_size = 6
	st.shadow_offset = Vector2(4, 4)
	st.content_margin_left = 20
	st.content_margin_right = 20
	return st
