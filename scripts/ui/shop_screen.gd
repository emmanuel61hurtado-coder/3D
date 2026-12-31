extends Control
## Tienda: concesionario, piezas nuevas por nivel, mercado de usados del día, cajas de piezas y
## gestión del garaje (vender motos y piezas, ampliar plazas). Mismo lenguaje visual que el menú.

const MENU_SCENE: String = "res://scenes/menus/main_menu.tscn"
const BACKGROUND: String = "res://assets/ui/menu_background.png"
const THUMB_DIR: String = "user://thumbs"
const RED: Color = Color("f32635")
const MUTED: Color = Color("b8bdc7")
const PANEL: Color = Color(0.008, 0.012, 0.02, 0.86)
const CARD: Color = Color(0.03, 0.035, 0.05, 0.92)
const PAGES: PackedStringArray = ["CONCESIONARIO", "PIEZAS", "USADOS", "CAJAS", "MI GARAJE"]
const PAGE_HINTS: PackedStringArray = ["Motos nuevas: cada una ocupa una plaza del garaje",
	"Piezas nuevas por categoría y nivel", "Piezas de segunda mano a precio de ocasión. El stock cambia cada día",
	"Pieza aleatoria del nivel elegido. Nunca repite una que ya tengas", "Tus motos, tus piezas y las plazas del garaje"]

var _shop: Shop
var _page: int = 0
var _category: int = 0
var _tabs: Array[Button] = []
var _content: VBoxContainer
var _money: Label
var _slots: Label
var _toast: Label
var _toast_tween: Tween
var _armed: Button             ## botón de venta esperando confirmación
var _thumb_cache: Dictionary = {}


func _ready() -> void:
	_shop = Shop.new(SaveManager)
	theme = UITheme.build()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := TextureRect.new()
	bg.texture = load(BACKGROUND)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var shade := ColorRect.new()
	shade.color = Color(0.005, 0.008, 0.016, 0.62)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 26)
	add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 16)
	margin.add_child(page)
	# Barra superior: volver, título, dinero y plazas.
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	page.add_child(top)
	top.add_child(_plate_button("‹  MENÚ", Vector2(150, 54), 18, func() -> void: get_tree().change_scene_to_file(MENU_SCENE)))
	var title := VBoxContainer.new()
	title.add_theme_constant_override("separation", -6)
	title.add_child(UITheme.label("TIENDA", 38))
	_toast = UITheme.label("", 15, UITheme.AMBER)
	title.add_child(_toast)
	top.add_child(title)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(gap)
	_slots = UITheme.label("", 18, MUTED)
	top.add_child(_slots)
	var money_plate := PanelContainer.new()
	money_plate.add_theme_stylebox_override("panel", UITheme.plate(Color(0.02, 0.18, 0.07, 0.95), UITheme.GREEN))
	_money = UITheme.label("", 28, UITheme.GREEN)
	money_plate.add_child(_money)
	top.add_child(money_plate)
	# Cuerpo: pestañas a la izquierda, contenido desplazable a la derecha.
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 22)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(body)
	var rail := VBoxContainer.new()
	rail.add_theme_constant_override("separation", 10)
	body.add_child(rail)
	for i in PAGES.size():
		var b := _plate_button(PAGES[i], Vector2(240, 62), 19, func() -> void: _show(i))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		rail.add_child(b)
		_tabs.append(b)
	var panel := PanelContainer.new()
	var st := UITheme.box(PANEL, Color(1, 1, 1, 0.2))
	st.set_corner_radius_all(12)
	st.set_content_margin_all(20)
	st.border_width_left = 4
	st.border_color = RED
	panel.add_theme_stylebox_override("panel", st)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 12)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_content)
	_shop.changed.connect(_refresh)
	_show(0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_tree().change_scene_to_file(MENU_SCENE)


func _show(i: int) -> void:
	_page = i
	_armed = null
	for t in _tabs.size():
		var on: bool = t == i
		_tabs[t].add_theme_stylebox_override("normal", UITheme.plate(Color(0.45, 0.03, 0.06, 0.95) if on else PANEL,
			RED if on else Color(0.5, 0.52, 0.58, 0.5)))
	_refresh()


func _refresh() -> void:
	_money.text = "$ %s" % _fmt(_shop.money())
	_slots.text = "GARAJE  %d / %d" % [SaveManager.owned_motos.size(), SaveManager.garage_slots]
	for c in _content.get_children():
		c.queue_free()
	var head := VBoxContainer.new()
	head.add_theme_constant_override("separation", -4)
	head.add_child(UITheme.label(PAGES[_page], 26))
	head.add_child(UITheme.label(PAGE_HINTS[_page], 14, MUTED))
	_content.add_child(head)
	match _page:
		0: _dealer_page()
		1: _parts_page()
		2: _used_page()
		3: _crates_page()
		4: _garage_page()


# ───────────── Concesionario ─────────────
func _dealer_page() -> void:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	_content.add_child(grid)
	var list: Array[MotoData] = _shop.motos.duplicate()
	list.sort_custom(func(a: MotoData, b: MotoData) -> bool: return a.price < b.price)
	for m in list:
		var owned: bool = _shop.owns_moto(m)
		var card := _card(UITheme.GREEN if owned else Color(1, 1, 1, 0.18))
		card.custom_minimum_size = Vector2(326, 0)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(card)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 4)
		card.add_child(col)
		var img := TextureRect.new()
		img.custom_minimum_size = Vector2(300, 150)
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		img.texture = _thumb(m)
		col.add_child(img)
		var nm := UITheme.label(m.display_name, 20)
		nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nm.custom_minimum_size.x = 300
		col.add_child(nm)
		var spec := UITheme.label("%d cc · %s" % [m.displacement_cc, m.engine_layout if m.engine_layout else "—"], 13, MUTED)
		spec.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		spec.custom_minimum_size.x = 300
		spec.tooltip_text = m.engine_layout
		col.add_child(spec)
		var best: float = SaveManager.get_best(m.category)
		col.add_child(UITheme.label("Mejor 1/4: %s" % ("%.3f s" % best if best > 0.0 else "—"), 13, MUTED))
		var row := HBoxContainer.new()
		col.add_child(row)
		row.add_child(UITheme.label("$ %s" % _fmt(m.price), 22, UITheme.GREEN if _shop.money() >= m.price or owned else RED))
		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(sp)
		if owned:
			row.add_child(UITheme.label("EN TU GARAJE", 15, UITheme.GREEN))
		else:
			row.add_child(_action_button("COMPRAR", Vector2(140, 44), func() -> void: _result(_shop.buy_moto(m), "¡%s es tuya!" % m.display_name)))


# ───────────── Piezas nuevas ─────────────
func _parts_page() -> void:
	var cats := HFlowContainer.new()
	cats.add_theme_constant_override("h_separation", 8)
	cats.add_theme_constant_override("v_separation", 8)
	_content.add_child(cats)
	for c in PartData.CATEGORY_KEYS.size():
		var b := _plate_button(tr(PartData.CATEGORY_KEYS[c]), Vector2(0, 42), 15, func() -> void:
			_category = c
			_refresh())
		if c == _category:
			b.add_theme_stylebox_override("normal", UITheme.plate(Color(0.45, 0.03, 0.06, 0.95), RED))
		cats.add_child(b)
	var moto: MotoData = GameSettings.selected_moto()
	_content.add_child(UITheme.label("Compatibilidad con tu moto actual: %s" % moto.display_name, 13, MUTED))
	for part in _shop.workshop.parts:
		if int(part.category) != _category:
			continue
		var owned: bool = _shop.workshop.owns(part)
		var row := _part_row(part, part.is_compatible(moto))
		row.add_child(UITheme.label("$ %s" % _fmt(part.price), 20, UITheme.GREEN if _shop.money() >= part.price or owned else RED))
		if owned:
			row.add_child(_fixed_label("TIENES", 140))
		else:
			row.add_child(_action_button("COMPRAR", Vector2(140, 42), func() -> void: _result(_shop.buy_part(part), "Comprada: %s" % part.display_name)))


# ───────────── Usados ─────────────
func _used_page() -> void:
	var left: int = _shop.seconds_to_restock()
	_content.add_child(UITheme.label("Nuevo stock en %02d:%02d h" % [left / 3600, (left % 3600) / 60], 15, UITheme.AMBER))
	var moto: MotoData = GameSettings.selected_moto()
	for entry in _shop.market_stock():
		var part: PartData = _shop.market_part(entry)
		if part == null:
			continue
		var row := _part_row(part, part.is_compatible(moto))
		var cond := VBoxContainer.new()
		cond.custom_minimum_size.x = 130
		var pct: int = roundi(float(entry["cond"]) * 100.0)
		cond.add_child(UITheme.label("Estado %d%%" % pct, 13, MUTED))
		var bar := ProgressBar.new()
		bar.value = pct
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(120, 10)
		var fill := StyleBoxFlat.new()
		fill.bg_color = UITheme.GREEN if pct >= 75 else (UITheme.AMBER if pct >= 55 else RED)
		bar.add_theme_stylebox_override("fill", fill)
		cond.add_child(bar)
		row.add_child(cond)
		var price := VBoxContainer.new()
		price.add_theme_constant_override("separation", -4)
		price.add_child(UITheme.label("$ %s" % _fmt(int(entry["price"])), 20, UITheme.GREEN if _shop.money() >= int(entry["price"]) else RED))
		price.add_child(UITheme.label("nueva $ %s  (−%d%%)" % [_fmt(part.price), 100 - roundi(100.0 * int(entry["price"]) / maxf(part.price, 1.0))], 12, MUTED))
		row.add_child(price)
		if entry["sold"]:
			row.add_child(_fixed_label("VENDIDA", 140))
		elif _shop.workshop.owns(part):
			row.add_child(_fixed_label("TIENES", 140))
		else:
			row.add_child(_action_button("COMPRAR", Vector2(140, 42), func() -> void: _result(_shop.buy_used(entry), "Comprada usada: %s" % part.display_name)))
	_content.add_child(UITheme.label("Una pieza usada rinde igual, pero al venderla vale según su estado.", 13, MUTED))


# ───────────── Cajas ─────────────
func _crates_page() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	_content.add_child(row)
	for i in Shop.CRATES.size():
		var crate: Dictionary = Shop.CRATES[i]
		var color: Color = crate["color"]
		var card := _card(color)
		card.custom_minimum_size = Vector2(300, 300)
		row.add_child(card)
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 10)
		card.add_child(col)
		var box := PanelContainer.new()
		box.custom_minimum_size = Vector2(150, 110)
		box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var bst := UITheme.box(color.darkened(0.55), color)
		bst.set_border_width_all(4)
		bst.set_corner_radius_all(10)
		box.add_theme_stylebox_override("panel", bst)
		var q := UITheme.label("?", 64, color)
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(q)
		col.add_child(box)
		var name := UITheme.label(crate["name"], 22, color)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(name)
		var left: int = _shop.crate_left(i)
		var info := UITheme.label("%d piezas por descubrir" % left, 13, MUTED)
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(info)
		var b := _action_button("ABRIR  $ %s" % _fmt(int(crate["price"])), Vector2(220, 48), func() -> void: _open_crate(i))
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.disabled = left == 0
		col.add_child(b)


func _open_crate(i: int) -> void:
	if _shop.money() < int(Shop.CRATES[i]["price"]):
		_say("Dinero insuficiente", RED)
		return
	var part: PartData = _shop.open_crate(i)
	if part == null:
		_say("Ya tienes todas las piezas de este nivel", UITheme.AMBER)
		return
	_reveal(part, Shop.CRATES[i]["color"])


## Revelado de la pieza: el panel crece desde el centro con el color del nivel.
func _reveal(part: PartData, color: Color) -> void:
	var layer := ColorRect.new()
	layer.color = Color(0, 0, 0, 0.75)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(layer)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var card := _card(color)
	card.custom_minimum_size = Vector2(520, 300)
	center.add_child(card)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 10)
	card.add_child(col)
	for l in [UITheme.label("¡NUEVA PIEZA!", 18, MUTED), UITheme.label(Shop.TIER_NAMES[part.quality], 20, color),
			UITheme.label(part.display_name, 32), UITheme.label(", ".join(part.effects()), 15, MUTED),
			UITheme.label("Valor $ %s · instálala en el taller" % _fmt(part.price), 15, UITheme.GREEN)]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(l)
	var ok := _action_button("GENIAL", Vector2(200, 48), layer.queue_free)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(ok)
	card.pivot_offset = card.custom_minimum_size / 2.0
	card.scale = Vector2(0.2, 0.2)
	card.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(card, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "modulate:a", 1.0, 0.2)
	ok.grab_focus.call_deferred()


# ───────────── Mi garaje ─────────────
func _garage_page() -> void:
	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 14)
	_content.add_child(slots)
	slots.add_child(UITheme.label("Plazas: %d ocupadas de %d" % [SaveManager.owned_motos.size(), SaveManager.garage_slots], 18))
	slots.add_child(_action_button("AMPLIAR GARAJE  $ %s" % _fmt(_shop.slot_price()), Vector2(300, 44),
		func() -> void: _result(_shop.buy_slot(), "Garaje ampliado")))
	_content.add_child(UITheme.label("MIS MOTOS · se venden al %d %% (sus piezas vuelven al inventario)" % roundi(Shop.MOTO_SELL_RATIO * 100), 16, MUTED))
	for m in _shop.motos:
		if not _shop.owns_moto(m):
			continue
		var row := _row_box()
		var img := TextureRect.new()
		img.custom_minimum_size = Vector2(120, 60)
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		img.texture = _thumb(m)
		row.add_child(img)
		var n := UITheme.label(m.display_name, 19)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(n)
		row.add_child(UITheme.label("$ %s" % _fmt(_shop.moto_sell_price(m)), 19, UITheme.GREEN))
		row.add_child(_sell_button(func() -> String: return _shop.sell_moto(m), "Vendida: %s" % m.display_name))
	_content.add_child(UITheme.label("MIS PIEZAS", 16, MUTED))
	var any: bool = false
	for part in _shop.workshop.parts:
		if not _shop.workshop.owns(part):
			continue
		any = true
		var row := _part_row(part, true)
		var used: bool = SaveManager.used_parts.has(String(part.id))
		row.add_child(UITheme.label("usada %d%%" % roundi(float(SaveManager.used_parts[String(part.id)]) * 100) if used else "nueva", 13, MUTED))
		row.add_child(UITheme.label("$ %s" % _fmt(_shop.part_sell_price(part)), 19, UITheme.GREEN))
		row.add_child(_sell_button(func() -> String: return _shop.sell_part(part), "Vendida: %s" % part.display_name))
	if not any:
		_content.add_child(UITheme.label("Aún no tienes piezas.", 15, MUTED))


# ───────────── Piezas de interfaz ─────────────
func _part_row(part: PartData, compatible: bool) -> HBoxContainer:
	var row := _row_box()
	var tier := PanelContainer.new()
	tier.custom_minimum_size = Vector2(130, 0)
	var tst := UITheme.box(Shop.TIER_COLORS[part.quality].darkened(0.6), Shop.TIER_COLORS[part.quality])
	tst.set_content_margin_all(6)
	tier.add_theme_stylebox_override("panel", tst)
	var tl := UITheme.label(Shop.TIER_NAMES[part.quality], 13, Shop.TIER_COLORS[part.quality])
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tier.add_child(tl)
	row.add_child(tier)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", -2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(UITheme.label(part.display_name, 18))
	var fx := UITheme.label(", ".join(part.effects()), 13, MUTED)
	fx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(fx)
	if not compatible:
		info.add_child(UITheme.label("No compatible con tu moto actual", 12, RED))
	row.add_child(info)
	return row


func _row_box() -> HBoxContainer:
	var card := _card(Color(1, 1, 1, 0.12))
	_content.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	card.add_child(row)
	return row


func _card(border: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var st := UITheme.box(CARD, border)
	st.set_corner_radius_all(8)
	st.set_content_margin_all(12)
	p.add_theme_stylebox_override("panel", st)
	return p


func _fixed_label(text: String, width: float) -> Label:
	var l := UITheme.label(text, 15, UITheme.GREEN)
	l.custom_minimum_size.x = width
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _action_button(text: String, size: Vector2, action: Callable) -> Button:
	var b := _plate_button(text, size, 16, action)
	b.add_theme_stylebox_override("normal", UITheme.plate(Color(0.5, 0.04, 0.07, 0.95), RED))
	return b


## Vender pide una segunda pulsación para confirmar.
func _sell_button(action: Callable, ok_text: String) -> Button:
	var b := _plate_button("VENDER", Vector2(140, 42), 16, Callable())
	b.pressed.connect(func() -> void:
		if _armed != b:
			_armed = b
			b.text = "¿SEGURO?"
			return
		_armed = null
		_result(action.call(), ok_text))
	return b


func _plate_button(text: String, size: Vector2, font: int, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = size
	if action.is_valid():
		b.pressed.connect(action)
	b.add_theme_font_size_override("font_size", font)
	b.add_theme_stylebox_override("normal", UITheme.plate(PANEL, Color(0.5, 0.52, 0.58, 0.5)))
	var hover := UITheme.plate(Color(0.62, 0.04, 0.08, 0.96), RED)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_stylebox_override("pressed", UITheme.plate(Color(0.85, 0.08, 0.12), Color.WHITE))
	b.add_theme_stylebox_override("disabled", UITheme.plate(Color(0.1, 0.1, 0.12, 0.8), Color(0.3, 0.3, 0.3, 0.5)))
	return b


func _result(err: String, ok_text: String) -> void:
	if err.is_empty():
		_say(ok_text, UITheme.GREEN)
	else:
		_say(err, RED)


func _say(text: String, color: Color) -> void:
	_toast.text = text
	_toast.add_theme_color_override("font_color", color)
	if _toast_tween:
		_toast_tween.kill()
	_toast.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.5)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.5)


## Usa las miniaturas que el garaje ya guardó en disco.
func _thumb(m: MotoData) -> Texture2D:
	var base: String = m.resource_path.get_file().get_basename()
	if _thumb_cache.has(base):
		return _thumb_cache[base]
	var tex: Texture2D = null
	var d := DirAccess.open(THUMB_DIR)
	if d:
		for f in d.get_files():
			if f.begins_with(base + "_") and f.ends_with(".png"):
				var img := Image.load_from_file(THUMB_DIR + "/" + f)
				if img:
					tex = ImageTexture.create_from_image(img)
				break
	_thumb_cache[base] = tex
	return tex


static func _fmt(n: int) -> String:
	var s: String = str(absi(n))
	var out: String = ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out
