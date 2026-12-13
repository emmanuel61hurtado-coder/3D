extends Node3D
## Prueba de integración de las motos RXQ: las construye con MotorcycleView (igual que el garaje),
## comprueba ruedas, montajes y pintura, y guarda una captura en user://rxq_test.png.

const IDS := ["cr_mt09", "cr_r1m", "cr_panigale_v4", "cr_r1200s", "cr_dt125", "cr_ax100", "rx_qm", "cafe_250", "scrambler_400", "bobber_1200", "enduro_250", "naked_600", "pique_4t_150", "street_125", "motard_450", "tracker_500"]


func _ready() -> void:
	var catalog: CustomizationCatalog = load(GameSettings.CATALOG_PATH)
	var ok := 0
	for i in IDS.size():
		var path := "res://data/motorcycles/%s.tres" % (IDS[i] if IDS[i].begins_with("cr_") else "rxq_" + IDS[i])
		var moto: MotoData = load(path)
		if moto == null:
			push_error("No carga " + path)
			continue
		var v := MotorcycleView.new()
		add_child(v)
		v.position = Vector3((i % 6) * 2.2 - 5.5, 0, (i / 6) * 2.6)
		v.rotation_degrees.y = 90
		v.build(moto, MotoLook.new(), catalog, Color(0.1, 0.1, 0.12))
		var w: Array = v._wheels
		var meshes := v.find_children("*", "MeshInstance3D", true, false).size()
		var wheel_parts: int = (w[0] as Node3D).get_child_count() + (w[1] as Node3D).get_child_count()
		var dz: float = absf((w[1] as Node3D).global_position.distance_to((w[0] as Node3D).global_position) - moto.wheelbase_m)
		var good: bool = w.size() == 2 and wheel_parts > 4 and dz < 0.03 and v._livery != Color.WHITE
		if good:
			ok += 1
		print("RXQ %-14s %s mallas=%d piezas_rueda=%d err_wb=%.3f pintura=%s" % [IDS[i], "OK " if good else "MAL", meshes, wheel_parts, dz, v._livery])
	print("RXQ_TOTAL %d/%d" % [ok, IDS.size()])
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 4.8, 9.6)
	cam.look_at(Vector3(0, 0.4, 1.1))
	cam.fov = 50
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.32, 0.33, 0.35)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.65)
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var floor := MeshInstance3D.new()
	floor.mesh = PlaneMesh.new()
	(floor.mesh as PlaneMesh).size = Vector2(20, 20)
	add_child(floor)
	for f in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://rxq_test.png")
	print("RXQ_SHOT ", ProjectSettings.globalize_path("user://rxq_test.png"))
	get_tree().quit()
