extends Node3D
## Tienda de piezas en 3D: mostrador con una pieza real expuesta por categoría (motor, admisión, escape,
## electrónica, transmisión, suspensión, neumáticos, frenos y aerodinámica). Pasar el ratón la resalta;
## pulsarla acerca la cámara y abre el catálogo de esa categoría con compra directa.

const COUNTER_Z: float = -3.2
const SPACING: float = 1.05
const ROWS: Array[float] = [2.12, 1.47, 0.82]     ## alturas de las tres baldas
const CAM_HOME := Vector3(0, 1.6, 0.75)
const LOOK_HOME := Vector3(0, 1.55, COUNTER_Z)

var _shop: Shop
var _top: Dictionary
var _cam: Camera3D
var _hint: Label
var _panel: PanelContainer
var _list: VBoxContainer
var _title: Label
var _category: int = -1
var _props: Array[Node3D] = []
var _look: Vector3 = LOOK_HOME


func _ready() -> void:
	_shop = Shop.new(SaveManager)
	get_viewport().physics_object_picking = true
	GarageRoom.build(self)
	_build_counter()
	for c in PartData.CATEGORY_KEYS.size():
		_build_prop(c)
	_cam = Camera3D.new()
	_cam.fov = 50
	_cam.attributes = Graphics.camera_attributes()
	add_child(_cam)
	_cam.look_at_from_position(CAM_HOME, LOOK_HOME)
	var lamp := SpotLight3D.new()
	lamp.position = Vector3(0, 3.4, COUNTER_Z + 2.2)
	lamp.rotation_degrees = Vector3(-45, 0, 0)
	lamp.spot_range = 7.0
	lamp.spot_angle = 60
	lamp.light_energy = 6.0
	lamp.shadow_enabled = true
	add_child(lamp)
	_build_ui()
	_shop.changed.connect(_refresh)
	ShopUI.refresh_money(_top)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		if _category >= 0:
			_close()
		else:
			get_tree().change_scene_to_file(ShopUI.MENU_SCENE)


# ───────────── Escena ─────────────
func _build_counter() -> void:
	var w: float = SPACING * 3.0 + 0.5
	var back := _mat(Color(0.16, 0.17, 0.18), 0.55, 0.4)
	var plank := _mat(Color(0.78, 0.79, 0.81), 0.22, 0.95)
	_box(Vector3(w + 1.4, 3.6, 0.06), Vector3(0, 1.8, COUNTER_Z - 0.45), back)
	for side in [-1, 1]:
		_box(Vector3(0.06, 2.5, 0.9), Vector3(side * w * 0.5, 1.45, COUNTER_Z), plank)
	var led := _mat(Color(0.95, 0.95, 1.0), 0.3)
	led.emission_enabled = true
	led.emission = Color(1, 0.97, 0.92)
	led.emission_energy_multiplier = 3.0
	for y in ROWS:
		_box(Vector3(w, 0.035, 0.85), Vector3(0, y - 0.02, COUNTER_Z), plank)
		_box(Vector3(w - 0.1, 0.01, 0.03), Vector3(0, y + 0.6, COUNTER_Z + 0.38), led)
	var strip := _mat(Color(0.9, 0.08, 0.12), 0.4)
	strip.emission_enabled = true
	strip.emission = Color(0.95, 0.1, 0.15)
	strip.emission_energy_multiplier = 2.5
	_box(Vector3(w, 0.05, 0.02), Vector3(0, 2.72, COUNTER_Z - 0.4), strip)
	var sign := Label3D.new()
	sign.text = "TIENDA DE PIEZAS"
	sign.font_size = 64
	sign.pixel_size = 0.003
	sign.modulate = Color(0.95, 0.95, 0.95)
	sign.position = Vector3(0, 2.8, COUNTER_Z + 0.47)
	_box(Vector3(w + 0.1, 0.3, 0.05), Vector3(0, 2.8, COUNTER_Z + 0.43), _mat(Color(0.05, 0.05, 0.06), 0.4, 0.3))
	add_child(sign)


func _build_prop(c: int) -> void:
	var x: float = (c % 3 - 1) * SPACING
	var root := Node3D.new()
	root.position = Vector3(x, ROWS[c / 3], COUNTER_Z)
	add_child(root)
	# Peana con luz propia.
	var base := _cyl_mesh(root, 0.26, 0.03, Vector3(0, 0.02, 0), Vector3.ZERO, _mat(Color(0.05, 0.05, 0.06), 0.3, 0.6))
	base.name = "base"
	var item := Node3D.new()
	item.name = "item"
	item.position.y = 0.04
	root.add_child(item)
	_model(item, c)
	var tag := Label3D.new()
	tag.text = tr(PartData.CATEGORY_KEYS[c]).to_upper()
	tag.font_size = 32
	tag.pixel_size = 0.0022
	tag.position = Vector3(0, -0.05, 0.44)
	tag.modulate = Color(0.85, 0.87, 0.9)
	tag.name = "tag"
	root.add_child(tag)
	# Zona pulsable.
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.95, 0.6, 0.8)
	shape.shape = box
	shape.position.y = 0.28
	body.add_child(shape)
	root.add_child(body)
	body.input_event.connect(func(_c: Node, e: InputEvent, _p: Vector3, _n: Vector3, _i: int) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_open(c))
	body.mouse_entered.connect(func() -> void: _hover(c, true))
	body.mouse_exited.connect(func() -> void: _hover(c, false))
	_props.append(root)


## Modelo representativo de cada categoría con materiales PBR sencillos.
const BLENDER_PROPS: Dictionary = {PartData.Category.ENGINE: "engine", PartData.Category.INTAKE: "intake",
	PartData.Category.EXHAUST: "exhaust", PartData.Category.ELECTRONICS: "electronics",
	PartData.Category.TRANSMISSION: "transmission", PartData.Category.SUSPENSION: "suspension",
	PartData.Category.BRAKES: "brakes", PartData.Category.AERO: "aero"}


func _model(n: Node3D, c: int) -> void:
	# Piezas modeladas en Blender (PBR + mapas de normales); si falta el GLB se usa la versión simple.
	if BLENDER_PROPS.has(c):
		var path: String = "res://assets/props/store/%s.glb" % BLENDER_PROPS[c]
		if ResourceLoader.exists(path):
			var prop: Node3D = (load(path) as PackedScene).instantiate()
			n.add_child(prop)
			var aabb := _aabb(prop)
			var target: float = {"exhaust": 0.72, "aero": 0.46}.get(BLENDER_PROPS[c], 0.5)
			var s: float = target / maxf(aabb.size.y, maxf(aabb.size.x, aabb.size.z))
			prop.scale = Vector3.ONE * s
			prop.position = -Vector3(aabb.get_center().x, aabb.position.y, aabb.get_center().z) * s
			# Vista de 3/4 para que se lea la forma (el motor de lado mostraba solo la tapa).
			n.rotation_degrees.y = {"engine": 35.0, "exhaust": 20.0, "transmission": 30.0, "brakes": 30.0}.get(BLENDER_PROPS[c], 0.0)
			return
	var alu := _mat(Color(0.7, 0.71, 0.74), 0.3, 1.0)
	var black := _mat(Color(0.04, 0.04, 0.045), 0.45, 0.3)
	var chrome := _mat(Color(0.92, 0.92, 0.94), 0.08, 1.0)
	var red := _mat(Color(0.75, 0.04, 0.04), 0.35, 0.4)
	var gold := _mat(Color(0.85, 0.62, 0.2), 0.25, 1.0)
	match c:
		PartData.Category.ENGINE:
			_boxm(n, Vector3(0.34, 0.22, 0.3), Vector3(0, 0.11, 0), alu)
			for i in 6:
				_boxm(n, Vector3(0.24, 0.012, 0.26), Vector3(0, 0.25 + i * 0.03, 0), alu)
			_boxm(n, Vector3(0.22, 0.06, 0.22), Vector3(0, 0.45, 0), black)
			_cyl_mesh(n, 0.08, 0.02, Vector3(0.18, 0.12, 0), Vector3(0, 0, 90), chrome)
		PartData.Category.INTAKE:
			_cyl_mesh(n, 0.13, 0.2, Vector3(0, 0.12, 0), Vector3.ZERO, red)
			_cyl_mesh(n, 0.135, 0.02, Vector3(0, 0.23, 0), Vector3.ZERO, chrome)
			_cyl_mesh(n, 0.135, 0.02, Vector3(0, 0.01, 0), Vector3.ZERO, chrome)
			_cyl_mesh(n, 0.05, 0.12, Vector3(0, 0.3, 0), Vector3.ZERO, black)
		PartData.Category.EXHAUST:
			_cyl_mesh(n, 0.07, 0.42, Vector3(0, 0.22, 0), Vector3(0, 0, 70), _mat(Color(0.2, 0.2, 0.22), 0.3, 0.8))
			_cyl_mesh(n, 0.075, 0.03, Vector3(0.19, 0.29, 0), Vector3(0, 0, 70), chrome)
			_cyl_mesh(n, 0.025, 0.28, Vector3(-0.2, 0.1, 0), Vector3(0, 0, 40), _mat(Color(0.55, 0.42, 0.32), 0.25, 1.0))
		PartData.Category.ELECTRONICS:
			_boxm(n, Vector3(0.3, 0.06, 0.2), Vector3(0, 0.03, 0), black)
			var screen := _mat(Color(0.05, 0.3, 0.1), 0.2)
			screen.emission_enabled = true
			screen.emission = Color(0.1, 0.9, 0.35)
			screen.emission_energy_multiplier = 1.5
			_boxm(n, Vector3(0.22, 0.14, 0.02), Vector3(0, 0.15, 0.0), black, Vector3(-15, 0, 0))
			_boxm(n, Vector3(0.19, 0.11, 0.005), Vector3(0, 0.152, 0.013), screen, Vector3(-15, 0, 0))
		PartData.Category.TRANSMISSION:
			_cyl_mesh(n, 0.18, 0.02, Vector3(0, 0.19, 0), Vector3(90, 0, 0), gold)
			_cyl_mesh(n, 0.05, 0.03, Vector3(0, 0.19, 0), Vector3(90, 0, 0), black)
			_boxm(n, Vector3(0.06, 0.04, 0.06), Vector3(0, 0.02, 0), black)
		PartData.Category.SUSPENSION:
			_cyl_mesh(n, 0.025, 0.46, Vector3(0, 0.25, 0), Vector3.ZERO, chrome)
			_cyl_mesh(n, 0.045, 0.12, Vector3(0, 0.08, 0), Vector3.ZERO, gold)
			for i in 9:
				var t := TorusMesh.new()
				t.inner_radius = 0.045
				t.outer_radius = 0.058
				var mi := MeshInstance3D.new()
				mi.mesh = t
				mi.material_override = red
				mi.position = Vector3(0, 0.17 + i * 0.03, 0)
				n.add_child(mi)
		PartData.Category.TIRES:
			var scene: PackedScene = load("res://assets/models/old_tyre/old_tyre_1k.gltf")
			if scene:
				var tyre: Node3D = scene.instantiate()
				n.add_child(tyre)
				var aabb := _aabb(tyre)
				var s: float = 0.5 / maxf(aabb.size.y, maxf(aabb.size.x, aabb.size.z))
				tyre.scale = Vector3.ONE * s
				tyre.rotation_degrees = Vector3(0, 30, 0)
				tyre.position.y = -aabb.position.y * s
		PartData.Category.BRAKES:
			_cyl_mesh(n, 0.16, 0.012, Vector3(0, 0.2, 0), Vector3(90, 0, 0), _mat(Color(0.6, 0.6, 0.62), 0.35, 1.0))
			_cyl_mesh(n, 0.07, 0.016, Vector3(0, 0.2, 0), Vector3(90, 0, 0), red)
			_boxm(n, Vector3(0.12, 0.08, 0.06), Vector3(0.12, 0.3, 0), red, Vector3(0, 0, -35))
			_boxm(n, Vector3(0.06, 0.04, 0.06), Vector3(0, 0.02, 0), black)
		PartData.Category.AERO:
			var p := PrismMesh.new()
			p.size = Vector3(0.5, 0.36, 0.22)
			p.left_to_right = 0.85
			var mi := MeshInstance3D.new()
			mi.mesh = p
			mi.material_override = _mat(Color(0.92, 0.92, 0.94), 0.2, 0.1)
			mi.position.y = 0.18
			n.add_child(mi)
			_boxm(n, Vector3(0.2, 0.14, 0.005), Vector3(0.05, 0.3, 0.111), _mat(Color(0.1, 0.12, 0.14, 0.6), 0.05), Vector3(0, 0, -30))


func _hover(c: int, on: bool) -> void:
	var item: Node3D = _props[c].get_node("item")
	var tw := create_tween()
	tw.tween_property(item, "scale", Vector3.ONE * (1.15 if on else 1.0), 0.15)
	if on and _category < 0:
		_hint.text = "%s · pulsa para ver el catálogo" % tr(PartData.CATEGORY_KEYS[c]).to_upper()
	elif _category < 0:
		_hint.text = "Elige una pieza del mostrador"


func _process(delta: float) -> void:
	for i in _props.size():
		var item: Node3D = _props[i].get_node("item")
		item.rotation.y += delta * (0.9 if i == _category else 0.25)


# ───────────── Interfaz ─────────────
func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var ui := Control.new()
	ui.theme = UITheme.build()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
	_top = ShopUI.top_bar(ui, "TIENDA DE PIEZAS", get_tree())
	_hint = UITheme.label("Elige una pieza del mostrador", 20)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.offset_top = -60
	_hint.offset_bottom = -24
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.add_child(_hint)
	_panel = ShopUI.card(ShopUI.RED, ShopUI.PANEL)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	_panel.offset_left = -640
	_panel.offset_right = -20
	_panel.offset_top = 90
	_panel.offset_bottom = -20
	_panel.visible = false
	ui.add_child(_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_panel.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	_title = UITheme.label("", 26)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	head.add_child(ShopUI.plate_button("✕", Vector2(54, 44), 18, _close))
	col.add_child(UITheme.label("Compatibilidad con: %s" % GameSettings.selected_moto().display_name, 13, ShopUI.MUTED))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)


func _open(c: int) -> void:
	_category = c
	_panel.visible = true
	for pr in _props:
		pr.get_node("tag").visible = false
	_title.text = tr(PartData.CATEGORY_KEYS[c]).to_upper()
	_hint.text = ""
	var p: Vector3 = _props[c].global_position
	# La cámara se acerca a la pieza, dejándola en el lado izquierdo (el catálogo ocupa la derecha).
	_move_cam(p + Vector3(0.5, 0.36, 1.5), p + Vector3(0.5, 0.2, 0))
	_refresh()


func _close() -> void:
	_category = -1
	_panel.visible = false
	for pr in _props:
		pr.get_node("tag").visible = true
	_hint.text = "Elige una pieza del mostrador"
	_move_cam(CAM_HOME, LOOK_HOME)


func _move_cam(pos: Vector3, look: Vector3) -> void:
	var from_pos: Vector3 = _cam.position
	var from_look: Vector3 = _look
	_look = look
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		_cam.look_at_from_position(from_pos.lerp(pos, t), from_look.lerp(look, t)), 0.0, 1.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _refresh() -> void:
	ShopUI.refresh_money(_top)
	if _category < 0:
		return
	for ch in _list.get_children():
		ch.queue_free()
	var moto: MotoData = GameSettings.selected_moto()
	for part in _shop.workshop.parts:
		if int(part.category) != _category:
			continue
		var card := ShopUI.card(Color(1, 1, 1, 0.12))
		_list.add_child(card)
		var col := VBoxContainer.new()
		card.add_child(col)
		col.add_child(ShopUI.part_row(part, part.is_compatible(moto)))
		var buy := HBoxContainer.new()
		buy.alignment = BoxContainer.ALIGNMENT_END
		buy.add_theme_constant_override("separation", 12)
		col.add_child(buy)
		var owned: bool = _shop.workshop.owns(part)
		buy.add_child(UITheme.label("$ %s" % ShopUI.fmt(part.price), 20,
			UITheme.GREEN if owned or SaveManager.money >= part.price else ShopUI.RED))
		if owned:
			buy.add_child(UITheme.label("EN TU INVENTARIO", 15, UITheme.GREEN))
		else:
			buy.add_child(ShopUI.plate_button("COMPRAR", Vector2(150, 42), 16, func() -> void:
				var err: String = _shop.buy_part(part)
				ShopUI.say(_top, self, "Comprada: %s · instálala en el taller" % part.display_name if err.is_empty() else err, err.is_empty()), true))


# ───────────── Utilidades 3D ─────────────
func _box(size: Vector3, pos: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	mi.position = pos
	add_child(mi)


func _boxm(n: Node3D, size: Vector3, pos: Vector3, m: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	n.add_child(mi)


func _cyl_mesh(n: Node3D, r: float, h: float, pos: Vector3, rot: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 40
	mi.mesh = c
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	n.add_child(mi)
	return mi


func _mat(c: Color, rough: float, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _aabb(n: Node) -> AABB:
	var out := AABB()
	var first: bool = true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var a: AABB = (mi as MeshInstance3D).get_aabb()
		a = (mi as MeshInstance3D).transform * a
		out = a if first else out.merge(a)
		first = false
	return out
