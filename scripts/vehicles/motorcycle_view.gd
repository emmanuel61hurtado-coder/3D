class_name MotorcycleView
extends Node3D
## Representación 3D: solo refleja la simulación (posición, wheelie, suspensión, vibración).

const TIRE_WIDTH: float = 0.13
const SPOKES: int = 5
const PAINT_SHADER: Shader = preload("res://shaders/vehicle_paint.gdshader")

var first_person_anchor: Node3D
var third_person_anchor: Node3D
var _pivot: Node3D
var _body: Node3D
var _wheels: Array[Node3D] = []
var _hidden_in_fp: Array[Node3D] = []
var _dash: Node3D
var _bars_pos: Vector3
var _mirror_on: bool = false
var _mirror_tick: bool = false
var _mirror_vp: SubViewport
var _needle: Node3D
var _speed_label: Label3D
var _gear_label: Label3D
var _shift_lamp: MeshInstance3D
var _moto: MotoData
var _paint: StandardMaterial3D
var _rim: StandardMaterial3D
var _exhaust: StandardMaterial3D
var _naked: Node3D
var _sport: Node3D
var _model_material: ShaderMaterial
var _grip_half_width: float = 0.27
var _builder: BikeBuilder
var _livery: Color = Color.WHITE
var _livery_rim: Color = Color.WHITE
var telemetry := MotoTelemetry.new()      ## estado para animación (solo lectura de la física)
var _animator := MotoAnimator.new()
var _rider: RiderRig


func build(moto: MotoData, look: MotoLook, catalog: CustomizationCatalog, rider_color: Color, rival_variant: bool = false) -> void:
	_moto = moto
	var r: float = moto.wheel_radius_m
	var wb: float = moto.wheelbase_m
	_pivot = Node3D.new()
	_pivot.position = Vector3(0, r, wb * 0.5)
	add_child(_pivot)
	_body = Node3D.new()
	_pivot.add_child(_body)
	_paint = _mat(Color.WHITE, 0.55, 0.22)
	_paint.clearcoat_enabled = true
	_rim = _mat(Color.WHITE, 0.8, 0.3)
	_exhaust = _mat(Color.WHITE, 0.9, 0.2)
	var dark := _mat(Color(0.04, 0.04, 0.05), 0.1, 0.8)
	var metal := _mat(Color(0.55, 0.56, 0.6), 0.9, 0.35)
	var chrome := _mat(Color(0.85, 0.85, 0.88), 1.0, 0.1)
	var suit := _mat(rider_color, 0.0, 0.75)
	var glass := _mat(Color(0.1, 0.12, 0.15, 0.45), 0.0, 0.05)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if moto.modular:
		_build_modular(moto, suit, dark, glass)
		apply_look(look, catalog)
		return
	if not moto.model_path.is_empty():
		_build_model(moto, moto.rival_model_path if rival_variant and not moto.rival_model_path.is_empty() else moto.model_path, dark, suit, glass)
		apply_look(look, catalog)
		return
	# Moto generada en detalle por estilo y ficha real (BikeBuilder).
	var bb := BikeBuilder.new()
	bb.build(_body, _pivot, moto)
	_builder = bb
	_wheels.assign(bb.wheels)
	_paint = bb.paint
	_livery = bb.paint.albedo_color
	_rim = bb.wheel_mat
	_livery_rim = bb.wheel_mat.albedo_color
	_exhaust = bb.exhaust_mat
	_naked = Node3D.new()
	_body.add_child(_naked)
	_sport = Node3D.new()
	_body.add_child(_sport)
	_grip_half_width = bb.grip_half
	_contact_shadow(wb)
	_rider_and_dash(bb.bars, bb.hips, suit, dark, glass)
	apply_look(look, catalog)


func _rider_and_dash(bars: Vector3, hips: Vector3, suit: StandardMaterial3D, dark: StandardMaterial3D, glass: StandardMaterial3D) -> void:
	var wb: float = _moto.wheelbase_m
	var dash := Node3D.new()
	dash.position = bars + Vector3(0, 0.06, -0.06)
	dash.rotation_degrees.x = -40
	_body.add_child(dash)
	_dash = dash
	# Sin tablero físico en la moto: velocidad, rpm y marcha solo en el HUD de pantalla.
	dash.visible = false
	_bars_pos = bars
	_part(dash, _box(Vector3(0.26, 0.13, 0.03)), dark, Vector3(0, 0, -0.005))
	_part(dash, _cyl(0.058, 0.01), _mat(Color("101214"), 0.0, 0.3), Vector3(-0.06, 0, 0.012), Vector3(90, 0, 0))
	_needle = Node3D.new()
	_needle.position = Vector3(-0.06, 0, 0.02)
	dash.add_child(_needle)
	_part(_needle, _box(Vector3(0.005, 0.05, 0.003)), _mat(UITheme.ORANGE, 0.0, 0.5, true), Vector3(0, 0.024, 0))
	_speed_label = _label3d(dash, Vector3(0.06, 0.015, 0.02), 40)
	_gear_label = _label3d(dash, Vector3(0.06, -0.032, 0.02), 32)
	_gear_label.modulate = UITheme.ORANGE
	_shift_lamp = _part(dash, _sphere(0.008), _mat(UITheme.RED, 0.0, 0.5), Vector3(0, 0.05, 0.02))
	_rider = RiderRig.new()
	_body.add_child(_rider)
	_rider.build(hips, bars, _grip_half_width, wb, suit, dark, _paint, glass)
	_hidden_in_fp.append_array(_rider.fp_hidden)
	# Cámara de 1.ª persona en los ojos del casco: hereda agachado, inercia y estabilización de la cabeza.
	first_person_anchor = Node3D.new()
	first_person_anchor.position = Vector3(0, 0.12, 0.24)
	first_person_anchor.rotation_degrees.x = -16
	_rider.head.add_child(first_person_anchor)
	var r: float = _moto.wheel_radius_m
	_animator.setup(self, _pivot, _body, _wheels[0], _wheels[1], hips + Vector3(0, -0.04, 0.55),
		Vector3(0.17, 0.05, 0.12), bars + Vector3(0, -0.1, -0.22), r)
	third_person_anchor = Node3D.new()
	third_person_anchor.position = Vector3(0, 1.5, 3.4)
	third_person_anchor.rotation_degrees.x = -12
	_pivot.add_child(third_person_anchor)


func _build_model(moto: MotoData, path: String, dark: StandardMaterial3D, suit: StandardMaterial3D, glass: StandardMaterial3D) -> void:
	var rig: Dictionary = ModelRig.get_rig(path)
	var scale: float = moto.wheelbase_m / rig["wheelbase"]
	_contact_shadow(moto.wheelbase_m)
	_pivot.position = Vector3(0, rig["radius"] * scale, moto.wheelbase_m * 0.5)
	_model_material = ShaderMaterial.new()
	_model_material.shader = PAINT_SHADER
	var source: BaseMaterial3D = rig["material"]
	_model_material.set_shader_parameter("albedo_tex", source.albedo_texture)
	_model_material.set_shader_parameter("normal_tex", source.normal_texture)
	_model_material.set_shader_parameter("orm_tex", source.roughness_texture)
	var body := MeshInstance3D.new()
	body.mesh = rig["body"]
	body.material_override = _model_material
	body.scale = Vector3.ONE * scale
	_body.add_child(body)
	for i in 2:
		var wheel := Node3D.new()
		wheel.position = Vector3.ZERO if i == 0 else Vector3(0, 0, -moto.wheelbase_m)
		(_pivot if i == 0 else _body).add_child(wheel)
		var mi := MeshInstance3D.new()
		mi.mesh = rig["wheel_rear"] if i == 0 else rig["wheel_front"]
		mi.material_override = _model_material
		mi.scale = Vector3.ONE * scale
		wheel.add_child(mi)
		_wheels.append(wheel)
	var grip: Vector3 = rig["grip"] * scale
	var bars := Vector3(0, grip.y - 0.02, grip.z + 0.04)
	_grip_half_width = absf(grip.x) - 0.04
	var seat: Vector3 = rig["seat"] * scale
	_rider_and_dash(bars, seat + Vector3(0, 0.06, 0), suit, dark, glass)


## Moto modular de Blender: cada pieza es un nodo propio colgado de su montaje (D2T_MOUNT_*).
## El eje trasero queda en el origen de _body; las piezas de cada rueda pasan a un nodo que gira.
func _build_modular(moto: MotoData, suit: StandardMaterial3D, dark: StandardMaterial3D, glass: StandardMaterial3D) -> void:
	var scene: Node3D = (load(moto.model_path) as PackedScene).instantiate()
	var rear: Node3D = scene.find_child("*_MOUNT_RearWheelMount", true, false)
	var front: Node3D = scene.find_child("*_MOUNT_FrontWheelMount", true, false)
	var offset: Vector3 = -_local_to(scene, rear)
	scene.position = offset
	_body.add_child(scene)
	for mount in [rear, front]:
		var wheel := Node3D.new()
		wheel.position = _local_to(scene, mount) + offset
		(_pivot if mount == rear else _body).add_child(wheel)
		for part in mount.get_children():
			part.reparent(wheel, false)
		_wheels.append(wheel)
	# Pintura principal recoloreable desde la estética del garaje.
	var found := false
	for mi in scene.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i)
			if mat and mat.resource_name.contains("Paint_Main"):
				if not found:
					found = true
					_livery = (mat as BaseMaterial3D).albedo_color
					_paint.albedo_color = _livery
					_paint.metallic = (mat as BaseMaterial3D).metallic
					_paint.roughness = (mat as BaseMaterial3D).roughness
				m.set_surface_override_material(i, _paint)
	_contact_shadow(moto.wheelbase_m)
	var bar: Node3D = scene.find_child("*_MOUNT_HandlebarMount", true, false)
	var seat: Node3D = scene.find_child("*_MOUNT_SeatMount", true, false)
	_grip_half_width = 0.29
	_rider_and_dash(_local_to(scene, bar) + offset, _local_to(scene, seat) + offset + Vector3(0, 0.06, 0), suit, dark, glass)
	_split_fork(scene, _wheels[1].position)


## La horquilla viene unida al tren delantero en una sola malla. Separa las botellas (todo lo que queda
## por debajo del hueco más grande a lo largo del eje de la horquilla, junto al eje de la rueda) en un
## nodo propio que el animador desliza con la compresión; las barras (Fork_Slide) quedan fijas.
func _split_fork(scene: Node3D, axle: Vector3) -> void:
	var src: MeshInstance3D = null
	for mi in scene.find_children("*Fork*", "MeshInstance3D", true, false):
		src = mi
		break
	if src == null:
		return
	var xf := Transform3D.IDENTITY
	var cur: Node = src
	while cur and cur != _body:
		xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	var axis := Vector3(0, cos(deg_to_rad(MotoAnimator.FORK_RAKE_DEG)), -sin(deg_to_rad(MotoAnimator.FORK_RAKE_DEG)))
	var h := func(v: Vector3) -> float: return (xf * v - axle).dot(axis)
	# Corte: mitad del hueco más grande entre 4 y 35 cm sobre el eje.
	var heights: Array[float] = []
	var mesh: Mesh = src.mesh
	for si in mesh.get_surface_count():
		for v in mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
			var y: float = h.call(v)
			if y > 0.0 and y < 0.35:
				heights.append(y)
	heights.sort()
	var cut: float = -1.0
	var gap: float = 0.03
	for i in range(1, heights.size()):
		if heights[i - 1] > 0.04 and heights[i] - heights[i - 1] > gap:
			gap = heights[i] - heights[i - 1]
			cut = (heights[i] + heights[i - 1]) * 0.5
	if cut < 0.0:
		return
	var upper := ArrayMesh.new()
	var lower := ArrayMesh.new()
	for si in mesh.get_surface_count():
		var arr: Array = mesh.surface_get_arrays(si)
		var mat: Material = src.get_active_material(si)
		var slide: bool = mat != null and mat.resource_name.contains("Fork_Slide")
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(verts.size()))
		var up := PackedInt32Array()
		var lo := PackedInt32Array()
		for t in range(0, idx.size(), 3):
			var c: float = (h.call(verts[idx[t]]) + h.call(verts[idx[t + 1]]) + h.call(verts[idx[t + 2]])) / 3.0
			var dst: PackedInt32Array = lo if (not slide and c < cut) else up
			dst.append(idx[t]); dst.append(idx[t + 1]); dst.append(idx[t + 2])
		for pair in [[upper, up], [lower, lo]]:
			if (pair[1] as PackedInt32Array).is_empty():
				continue
			var a: Array = arr.duplicate()
			a[Mesh.ARRAY_INDEX] = pair[1]
			var target: ArrayMesh = pair[0]
			target.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			target.surface_set_material(target.get_surface_count() - 1, mat)
	if lower.get_surface_count() == 0:
		return
	src.mesh = upper
	for i in upper.get_surface_count():
		src.set_surface_override_material(i, null)
	var lower_node := Node3D.new()
	_body.add_child(lower_node)
	var lmi := MeshInstance3D.new()
	lmi.mesh = lower
	lmi.transform = xf
	lower_node.add_child(lmi)
	_animator.fork_lower = lower_node

func _local_to(root: Node3D, n: Node3D) -> Vector3:
	var t := Transform3D.IDENTITY
	var cur: Node = n
	while cur and cur != root:
		t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t.origin


func apply_look(look: MotoLook, catalog: CustomizationCatalog) -> void:
	if _moto.modular:
		_paint.albedo_color = _livery if look.paint_index == 0 else catalog.paint(look)
		return
	if _model_material:
		_model_material.set_shader_parameter("paint_color", catalog.paint(look))
		_model_material.set_shader_parameter("paint_amount", 1.0 if _moto.paintable and look.paint_index > 0 else 0.0)
		_paint.albedo_color = catalog.paint(look)
		return
	_paint.albedo_color = _livery if look.paint_index == 0 else catalog.paint(look)
	_rim.albedo_color = _livery_rim if look.rim_index == 0 else catalog.rim(look)
	if look.exhaust_index != 0:
		_exhaust.albedo_color = catalog.exhaust(look)
	_naked.visible = look.fairing_index == CustomizationCatalog.Fairing.NAKED
	_sport.visible = look.fairing_index == CustomizationCatalog.Fairing.SPORT


func set_first_person(enabled: bool) -> void:
	for node in _hidden_in_fp:
		node.visible = not enabled
	if _mirror_vp:
		_mirror_on = enabled
		_mirror_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED


func update_from(sim: MotoSimulation, start_z: float, delta: float, input: DriverInput = null, finished: bool = false) -> void:
	position.z = start_z - sim.distance
	telemetry.sample(sim, input, finished, delta)
	# Retrovisores a 30 Hz: la imagen es pequeña y lejana, la mitad de coste sin diferencia visible.
	if _mirror_on:
		_mirror_tick = not _mirror_tick
		if _mirror_tick:
			_mirror_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_animator.animate(telemetry, delta)
	_rider.animate(telemetry, _animator.pitch, delta)
	if _mirror_vp:
		var cam: Camera3D = _mirror_vp.get_meta(&"cam")
		cam.global_transform = _body.global_transform * Transform3D(Basis.from_euler(Vector3(deg_to_rad(-3), PI, 0)), _bars_pos + Vector3(0, 0.3, 0.1))


## Cabina de la moto del jugador: retrovisores con imagen real (cámara trasera de baja resolución, solo activa en 1.ª persona).
func enable_cockpit() -> void:
	# Retrovisores.
	_mirror_vp = SubViewport.new()
	_mirror_vp.size = Vector2i(320, 140)
	_mirror_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_mirror_vp.positional_shadow_atlas_size = 0
	_mirror_vp.mesh_lod_threshold = 8.0
	add_child(_mirror_vp)
	var rear_cam := Camera3D.new()
	rear_cam.fov = 28.0
	rear_cam.far = 400.0
	rear_cam.position = _bars_pos + Vector3(0, 0.3, 0.1)
	rear_cam.rotation_degrees = Vector3(-3, 180, 0)
	_mirror_vp.add_child(rear_cam)
	_mirror_vp.set_meta(&"cam", rear_cam)
	var mirror_mat := StandardMaterial3D.new()
	mirror_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mirror_mat.albedo_texture = _mirror_vp.get_texture()
	mirror_mat.albedo_color = Color(0.82, 0.84, 0.88)
	mirror_mat.uv1_scale = Vector3(-1, 1, 1)
	mirror_mat.uv1_offset = Vector3(1, 0, 0)
	var housing := _mat(Color(0.03, 0.03, 0.035), 0.3, 0.35)
	for side in [-1.0, 1.0]:
		var stalk_from: Vector3 = _bars_pos + Vector3(side * (_grip_half_width - 0.06), 0.03, -0.02)
		var head: Vector3 = _bars_pos + Vector3(side * (_grip_half_width + 0.1), 0.2, -0.06)
		_beam(_body, stalk_from, head - Vector3(0, 0.03, 0), 0.008, housing)
		var shell := _part(_body, _sphere(0.07), housing, head)
		shell.scale = Vector3(1.5, 0.75, 0.45)
		var face := QuadMesh.new()
		face.size = Vector2(0.19, 0.085)
		_part(_body, face, mirror_mat, head + Vector3(0, 0, 0.033), Vector3(0, side * -8.0, 0))


## Capa de piezas del taller visibles sobre esta moto.
func part_visuals() -> PartVisuals:
	var pv := PartVisuals.new()
	add_child(pv)
	pv.setup(_body, _wheels[0], _wheels[1], _moto.wheelbase_m, _moto.wheel_radius_m)
	if _builder:
		pv.mirrors = _builder.mirrors
	return pv


## Oculta el piloto (exhibición en el garaje).
func set_rider_visible(v: bool) -> void:
	if _rider:
		_rider.visible = v


func celebrate() -> void:
	_rider.celebrate()


func set_night(enabled: bool) -> void:
	_animator.set_night(enabled)


## Reproduce un fotograma grabado (repetición): posición y telemetría, sin simulación.
func play_snapshot(z: float, snap: Dictionary, delta: float) -> void:
	position.z = z
	for k in snap:
		telemetry.set(k, snap[k])
	_animator.animate(telemetry, delta)
	_rider.animate(telemetry, _animator.pitch, delta)


func set_surface(wet: bool, dusty: bool) -> void:
	_animator.set_surface(wet, dusty)


func _beam(parent: Node3D, from: Vector3, to: Vector3, radius: float, mat: Material) -> MeshInstance3D:
	var beam := _part(parent, _capsule(radius, from.distance_to(to) + radius * 2.0), mat, (from + to) * 0.5)
	beam.basis = Basis(Quaternion(Vector3.UP, (to - from).normalized()))
	return beam


func _part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


func _label3d(parent: Node3D, pos: Vector3, size: int) -> Label3D:
	var l := Label3D.new()
	l.font_size = size
	l.pixel_size = 0.0008
	l.position = pos
	l.modulate = UITheme.WHITE
	parent.add_child(l)
	return l


func _mat(color: Color, metallic: float, roughness: float, emissive: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	m.emission = color
	m.emission_enabled = emissive
	return m


func _box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


func _cyl(radius: float, height: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = 20
	m.rings = 1
	return m


func _sphere(radius: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 20
	m.rings = 10
	return m


func _capsule(radius: float, height: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = maxf(height, radius * 2.0)
	m.radial_segments = 14
	m.rings = 4
	return m


## Sombra de contacto: oclusión suave proyectada bajo ruedas y chasis (asienta la moto en el asfalto
## aun fuera del alcance de las cascadas de sombra). Más oscura en los parches de contacto.
func _contact_shadow(wheelbase: float) -> void:
	var img := Image.create(32, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 32:
			var u: float = (x + 0.5) / 32.0 * 2.0 - 1.0
			var v: float = (y + 0.5) / 128.0
			var body: float = clampf(1.0 - u * u, 0.0, 1.0) * clampf(sin(v * PI), 0.0, 1.0) * 0.55
			var patch := 0.0
			for c in [0.17, 0.83]:
				var dv: float = (v - c) * 4.0
				patch = maxf(patch, exp(-(u * u * 2.5 + dv * dv) * 3.0))
			img.set_pixel(x, y, Color(0, 0, 0, clampf(maxf(body, patch * 0.9), 0.0, 0.92)))
	var decal := Decal.new()
	decal.texture_albedo = ImageTexture.create_from_image(img)
	decal.size = Vector3(0.8, 0.5, wheelbase + 0.75)
	decal.position = Vector3(0, 0.05, 0)
	decal.upper_fade = 0.3
	decal.lower_fade = 0.3
	decal.cull_mask = 1
	add_child(decal)
