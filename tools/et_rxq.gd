extends SceneTree
## ET estimado de cuarto de milla para las motos RXQ: godot --headless --path . -s res://tools/et_rxq.gd
func _init() -> void:
	for id in ["cr_mt09", "cr_r1m", "cr_panigale_v4", "cr_r1200s", "cr_dt125", "cr_ax100", "street_125", "pique_4t_150", "rx_qm", "cafe_250", "enduro_250", "scrambler_400", "naked_600", "bobber_1200", "motard_450", "tracker_500"]:
		var m: MotoData = load("res://data/motorcycles/%s.tres" % (id if id.begins_with("cr_") else "rxq_" + id))
		var r: Dictionary = QuarterMileEstimator.estimate(m)
		print("ET %-14s %6.3f s  %s" % [id, r["et"], str(r.get("trap_kmh", r.get("trap", "")))])
	quit()
