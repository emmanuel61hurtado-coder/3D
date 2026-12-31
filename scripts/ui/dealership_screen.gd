extends Node3D
## Concesionario en 3D: primero se elige una clase de moto (tarjetas con foto), después se recorren sus
## motos sobre la plataforma giratoria con ◀ ▶, barras de velocidad, potencia, peso y agarre, precio y
## botón de compra. La compra usa las reglas de Shop (dinero y plazas del garaje).

const RIDER_SUIT: Color = Color("1a1a1a")
const THUMB_DIR: String = "user://thumbs"
const CLASSES: Array[Dictionary] = [
	{"name": "CALLE Y CAMPO", "hint": "Urbanas, enduro, motard y tracker", "ids": ["v_brisa_150", "rxq_street_125",
		"cr_ax100", "cr_dt125", "v_cumbre_450", "rxq_enduro_250", "rxq_motard_450", "rxq_tracker_500", "rxq_scrambler_400"]},
	{"name": "DEPORTIVAS", "hint": "Superbikes, naked y café racer", "ids": ["v_vertice_1000", "cr_r1m", "cr_panigale_v4",
		"cr_mt09", "rxq_naked_600", "v_furia_800", "rxq_cafe_250", "v_corsario_900"]},
	{"name": "CLÁSICAS Y CRUISER", "hint": "Retro, bobber, touring y chopper", "ids": ["v_clasica_350", "rxq_bobber_1200",
		"cr_r1200s", "v_bravo_1600", "v_andes_1700", "v_diablo_1800"]},
	{"name": "DRAG Y PIQUE", "hint": "Hechas para el cuarto de milla", "ids": ["d2t_drag_2t", "d2r_drag_real",
		"rxq_rx_qm", "rxq_pique_4t_150"]},
]

var _shop: Shop
var _top: Dictionary
var _ui: Control
var _class_layer: Control
var _browse_layer: Control
var _list: Array[MotoData] = []
var _index: int = 0
var _view: MotorcycleView
var _turn: Node3D
var _name: Label
var _sub: Label
var _stats_box: VBoxContainer
var _price: Label
var _buy: Button
var _counter: Label
static var _stat_cache: Dictionary = {}


func _ready() -> void:
	_shop = Shop.new(SaveManager)
	GarageRoom.build(self)
	var cam := OrbitCamera.new()
	cam.yaw = 1.57
	cam.pitch = 0.1
	cam.distance = 3.7
	cam.target = Vector3(0, 0.7, 0)
	cam.attributes = Graphics.camera_attributes()
	add_child(cam)
	var layer := CanvasLayer.new()
	add_child(layer)
	_ui = Control.new()
	_ui.theme = UITheme.build()
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_ui)
	_top = ShopUI.top_bar(_ui, "CONCESIONARIO", get_tree())
	_build_classes()
	_build_browser()
	_shop.changed.connect(_refresh)
	_show_classes()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		if _browse_layer.visible:
			_show_classes()
		else:
			get_tree().change_scene_to_file(ShopUI.MENU_SCENE)
	elif _browse_layer.visible and event.is_action_pressed(&"ui_left"):
		_step(-1)
	elif _browse_layer.visible and event.is_action_pressed(&"ui_right"):
		_step(1)


func _process(delta: float) -> void:
	if _turn:
		_turn.rotation.y += delta * 0.25


# ───────────── Paso 1: clases ─────────────
func _build_classes() -> void:
	_class_layer = Control.new()
	_class_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(_class_layer)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.45)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_class_layer.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_class_layer.add_child(center)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	center.add_child(col)
	var t := UITheme.label("ELIGE UNA CLASE", 30)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(t)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	col.add_child(row)
	for i in CLASSES.size():
		var c: Dictionary = CLASSES[i]
		var motos: Array[MotoData] = _class_motos(i)
		var b := Button.new()
		b.custom_minimum_size = Vector2(330, 300)
		b.add_theme_stylebox_override("normal", UITheme.box(ShopUI.CARD, Color(1, 1, 1, 0.2)))
		b.add_theme_stylebox_override("hover", UITheme.box(Color(0.2, 0.02, 0.04, 0.95), ShopUI.RED))
		b.add_theme_stylebox_override("focus", UITheme.box(Color(0.2, 0.02, 0.04, 0.95), ShopUI.RED))
		b.add_theme_stylebox_override("pressed", UITheme.box(Color(0.4, 0.03, 0.06), Color.WHITE))
		b.pressed.connect(_open_class.bind(i))
		row.add_child(b)
		var inner := VBoxContainer.new()
		inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		inner.offset_left = 14
		inner.offset_right = -14
		inner.offset_top = 14
		inner.offset_bottom = -14
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_theme_constant_override("separation", 6)
		b.add_child(inner)
		var img := TextureRect.new()
		img.custom_minimum_size = Vector2(300, 170)
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		img.texture = _thumb(motos[motos.size() - 1]) if not motos.is_empty() else null
		inner.add_child(img)
		var n := UITheme.label(c["name"], 24)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		inner.add_child(n)
		var h := UITheme.label(c["hint"], 13, ShopUI.MUTED)
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		inner.add_child(h)
		var owned: int = motos.filter(func(m: MotoData) -> bool: return _shop.owns_moto(m)).size()
		var o := UITheme.label("%d motos · tienes %d" % [motos.size(), owned], 14, UITheme.GREEN)
		o.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		inner.add_child(o)


func _class_motos(i: int) -> Array[MotoData]:
	var out: Array[MotoData] = []
	for id in CLASSES[i]["ids"]:
		for m in _shop.motos:
			if String(m.category) == id:
				out.append(m)
	# Motos nuevas sin clase asignada: por cilindrada.
	if i == 0 or i == 1:
		for m in _shop.motos:
			if not _classified(m) and ((m.displacement_cc <= 500) == (i == 0)):
				out.append(m)
	out.sort_custom(func(a: MotoData, b: MotoData) -> bool: return a.price < b.price)
	return out


func _classified(m: MotoData) -> bool:
	for c in CLASSES:
		if (c["ids"] as Array).has(String(m.category)):
			return true
	return false


func _show_classes() -> void:
	_class_layer.visible = true
	_browse_layer.visible = false
	if _view:
		_view.visible = false
	ShopUI.refresh_money(_top)


func _open_class(i: int) -> void:
	_list = _class_motos(i)
	if _list.is_empty():
		return
	_index = 0
	_class_layer.visible = false
	_browse_layer.visible = true
	_refresh()


# ───────────── Paso 2: exposición ─────────────
func _build_browser() -> void:
	_browse_layer = Control.new()
	_browse_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_browse_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_browse_layer)
	var left := ShopUI.plate_button("◀", Vector2(70, 130), 34, func() -> void: _step(-1))
	left.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	left.offset_left = 24
	left.offset_top = -65
	_browse_layer.add_child(left)
	var right := ShopUI.plate_button("▶", Vector2(70, 130), 34, func() -> void: _step(1))
	right.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	right.offset_left = -94
	right.offset_top = -65
	_browse_layer.add_child(right)
	var back := ShopUI.plate_button("‹  CLASES", Vector2(150, 46), 16, _show_classes)
	back.position = Vector2(24, 92)
	_browse_layer.add_child(back)
	# Panel inferior: nombre, barras, precio y compra.
	var panel := ShopUI.card(Color(1, 1, 1, 0.18), ShopUI.PANEL)
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 24
	panel.offset_right = -24
	panel.offset_top = -200
	panel.offset_bottom = -20
	_browse_layer.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	panel.add_child(row)
	var id := VBoxContainer.new()
	id.custom_minimum_size.x = 360
	row.add_child(id)
	_counter = UITheme.label("", 13, ShopUI.MUTED)
	id.add_child(_counter)
	_name = UITheme.label("", 30)
	id.add_child(_name)
	_sub = UITheme.label("", 14, ShopUI.MUTED)
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	id.add_child(_sub)
	_stats_box = VBoxContainer.new()
	_stats_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_stats_box)
	var buy := VBoxContainer.new()
	buy.alignment = BoxContainer.ALIGNMENT_CENTER
	buy.add_theme_constant_override("separation", 8)
	row.add_child(buy)
	buy.add_child(UITheme.label("PRECIO", 14, ShopUI.MUTED))
	_price = UITheme.label("", 30, UITheme.GREEN)
	buy.add_child(_price)
	_buy = ShopUI.plate_button("COMPRAR", Vector2(220, 54), 20, _purchase, true)
	buy.add_child(_buy)


func _step(d: int) -> void:
	_index = wrapi(_index + d, 0, _list.size())
	_refresh()


func _refresh() -> void:
	ShopUI.refresh_money(_top)
	if not _browse_layer.visible or _list.is_empty():
		return
	var m: MotoData = _list[_index]
	if _view == null or _view.get_meta(&"category", &"") != m.category:
		if _view:
			_view.queue_free()
		if _turn == null:
			_turn = Node3D.new()
			add_child(_turn)
		_view = MotorcycleView.new()
		_view.set_meta(&"category", m.category)
		_turn.add_child(_view)
		_view.position = Vector3(0, 0.08, -m.wheelbase_m * 0.5)
		_view.build(m, SaveManager.get_look(m.category), GameSettings.catalog(), RIDER_SUIT)
		_view.set_rider_visible(false)
	_view.visible = true
	_counter.text = "%d / %d" % [_index + 1, _list.size()]
	_name.text = m.display_name
	_sub.text = "%d cc · %s" % [m.displacement_cc, m.engine_layout]
	for c in _stats_box.get_children():
		c.queue_free()
	var s: Dictionary = _stats(m)
	var mx: Dictionary = _maxima()
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 34)
	grid.add_theme_constant_override("v_separation", 10)
	_stats_box.add_child(grid)
	grid.add_child(ShopUI.stat_bar("VELOCIDAD  %d km/h" % roundi(s["trap"]), s["trap"] / mx["trap"]))
	grid.add_child(ShopUI.stat_bar("POTENCIA  %d Nm" % roundi(s["torque"]), s["torque"] / mx["torque"], UITheme.AMBER))
	grid.add_child(ShopUI.stat_bar("PESO  %d kg" % roundi(s["mass"]), mx["min_mass"] / s["mass"], Color("2e8bff")))
	grid.add_child(ShopUI.stat_bar("AGARRE", s["grip"] / mx["grip"], Color("c04bff")))
	var owned: bool = _shop.owns_moto(m)
	_price.text = "$ %s" % ShopUI.fmt(m.price)
	_price.add_theme_color_override("font_color", UITheme.GREEN if owned or SaveManager.money >= m.price else ShopUI.RED)
	_buy.text = "EN TU GARAJE" if owned else "COMPRAR"
	_buy.disabled = owned


func _purchase() -> void:
	var m: MotoData = _list[_index]
	var err: String = _shop.buy_moto(m)
	ShopUI.say(_top, self, "¡%s ya está en tu garaje!" % m.display_name if err.is_empty() else err, err.is_empty())


func _stats(m: MotoData) -> Dictionary:
	var key: String = m.resource_path
	if not _stat_cache.has(key):
		var est: Dictionary = QuarterMileEstimator.estimate(m, GameSettings.track())
		_stat_cache[key] = {"trap": est["trap"] * 3.6, "torque": m.peak_torque_nm, "mass": m.mass_kg, "grip": m.tire_grip_coef}
	return _stat_cache[key]


func _maxima() -> Dictionary:
	var mx := {"trap": 1.0, "torque": 1.0, "grip": 0.1, "min_mass": 9999.0}
	for m in _shop.motos:
		var s: Dictionary = _stats(m)
		mx["trap"] = maxf(mx["trap"], s["trap"])
		mx["torque"] = maxf(mx["torque"], s["torque"])
		mx["grip"] = maxf(mx["grip"], s["grip"])
		mx["min_mass"] = minf(mx["min_mass"], s["mass"])
	return mx


func _thumb(m: MotoData) -> Texture2D:
	var base: String = m.resource_path.get_file().get_basename()
	var d := DirAccess.open(THUMB_DIR)
	if d:
		for f in d.get_files():
			if f.begins_with(base + "_") and f.ends_with(".png"):
				var img := Image.load_from_file(THUMB_DIR + "/" + f)
				return ImageTexture.create_from_image(img) if img else null
	return null
