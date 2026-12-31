class_name ShopUI
extends RefCounted
## Piezas de interfaz compartidas por concesionario, tienda de piezas y tienda (barra superior con dinero,
## placas inclinadas, tarjetas, barras de estadística y fila de pieza).

const RED: Color = Color("f32635")
const MUTED: Color = Color("b8bdc7")
const PANEL: Color = Color(0.008, 0.012, 0.02, 0.86)
const CARD: Color = Color(0.03, 0.035, 0.05, 0.92)
const MENU_SCENE: String = "res://scenes/menus/main_menu.tscn"
const SHOP_SCENE: String = "res://scenes/shop/shop.tscn"


## Barra superior: menú, accesos y dinero a la derecha. Devuelve {"bar", "money", "toast"}.
static func top_bar(parent: Control, title: String, tree: SceneTree) -> Dictionary:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 22
	bar.offset_right = -22
	bar.offset_top = 16
	parent.add_child(bar)
	bar.add_child(plate_button("☰  MENÚ", Vector2(140, 50), 17, func() -> void: tree.change_scene_to_file(MENU_SCENE)))
	bar.add_child(plate_button("USADOS · CAJAS · VENDER", Vector2(250, 50), 15, func() -> void: tree.change_scene_to_file(SHOP_SCENE)))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -6)
	col.add_child(UITheme.label(title, 32))
	var toast := UITheme.label("", 15, UITheme.AMBER)
	col.add_child(toast)
	bar.add_child(col)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(gap)
	var slots := UITheme.label("", 17, MUTED)
	bar.add_child(slots)
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", UITheme.plate(Color(0.02, 0.18, 0.07, 0.95), UITheme.GREEN))
	var money := UITheme.label("", 26, UITheme.GREEN)
	plate.add_child(money)
	bar.add_child(plate)
	return {"bar": bar, "money": money, "toast": toast, "slots": slots}


static func refresh_money(top: Dictionary) -> void:
	(top["money"] as Label).text = "$ %s" % fmt(SaveManager.money)
	(top["slots"] as Label).text = "GARAJE  %d / %d" % [SaveManager.owned_motos.size(), SaveManager.garage_slots]


static func say(top: Dictionary, host: Node, text: String, ok: bool) -> void:
	var l: Label = top["toast"]
	l.text = text
	l.add_theme_color_override("font_color", UITheme.GREEN if ok else RED)
	l.modulate.a = 1.0
	var tw := host.create_tween()
	tw.tween_interval(2.5)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)


static func plate_button(text: String, size: Vector2, font: int, action: Callable, accent: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = size
	if action.is_valid():
		b.pressed.connect(action)
	b.add_theme_font_size_override("font_size", font)
	b.add_theme_stylebox_override("normal", UITheme.plate(Color(0.5, 0.04, 0.07, 0.95) if accent else PANEL,
		RED if accent else Color(0.5, 0.52, 0.58, 0.5)))
	var hover := UITheme.plate(Color(0.62, 0.04, 0.08, 0.96), RED)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_stylebox_override("pressed", UITheme.plate(Color(0.85, 0.08, 0.12), Color.WHITE))
	b.add_theme_stylebox_override("disabled", UITheme.plate(Color(0.1, 0.1, 0.12, 0.8), Color(0.3, 0.3, 0.3, 0.5)))
	return b


static func card(border: Color, fill: Color = CARD) -> PanelContainer:
	var p := PanelContainer.new()
	var st := UITheme.box(fill, border)
	st.set_corner_radius_all(8)
	st.set_content_margin_all(12)
	p.add_theme_stylebox_override("panel", st)
	return p


## Barra de estadística segmentada (10 segmentos).
static func stat_bar(title: String, frac: float, color: Color = UITheme.GREEN) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.add_child(UITheme.label(title, 14, MUTED))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	var lit: int = clampi(roundi(frac * 10.0), 1, 10)
	for i in 10:
		var seg := ColorRect.new()
		seg.custom_minimum_size = Vector2(20, 10)
		seg.color = color if i < lit else Color(1, 1, 1, 0.12)
		row.add_child(seg)
	col.add_child(row)
	return col


static func part_row(part: PartData, compatible: bool) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var tier := PanelContainer.new()
	tier.custom_minimum_size = Vector2(118, 0)
	var c: Color = Shop.TIER_COLORS[part.quality]
	var tst := UITheme.box(c.darkened(0.6), c)
	tst.set_content_margin_all(6)
	tier.add_theme_stylebox_override("panel", tst)
	var tl := UITheme.label(Shop.TIER_NAMES[part.quality], 12, c)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tier.add_child(tl)
	row.add_child(tier)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", -2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var n := UITheme.label(part.display_name, 17)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(n)
	var fx := UITheme.label(", ".join(part.effects()), 12, MUTED)
	fx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(fx)
	if not compatible:
		info.add_child(UITheme.label("No compatible con tu moto actual", 12, RED))
	row.add_child(info)
	return row


static func fmt(n: int) -> String:
	var s: String = str(absi(n))
	var out: String = ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out
