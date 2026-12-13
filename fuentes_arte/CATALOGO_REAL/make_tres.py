# Genera la ficha MotoData (.tres) del juego a partir de specs/<id>.py — física 100 % propia de cada moto.
# python make_tres.py <id> [<id> ...]
import sys, importlib, os
ROOT = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(ROOT, "specs"))
DATA = r"C:\3d\3D\data\motorcycles"
MODEL_DIR = "res://assets/motorcycles/catalogo_real"


def fmt(v):
    if isinstance(v, float):
        return f"{v:.4f}".rstrip("0").rstrip(".") if v != int(v) else f"{v:.1f}"
    return str(v)


def build(bid):
    S = importlib.import_module(bid).SPEC
    T, P, C = S['tech'], S['physics'], S['cfg']
    peak = max(n for _, n in P['torque_nm'])
    mx = P['max_rpm']
    pts = ", ".join(f"Vector2({rpm / mx:.4f}, {nm / peak:.4f}), 0.0, 0.0, 0, 0" for rpm, nm in P['torque_nm'])
    rR = C['r_rim'] * 0.0254 / 2 + C['r_h']
    # transmisión secundaria: cadena (corona/piñón) o cardán (relación oficial del grupo cónico)
    sec = P['secondary_ratio'] if 'secondary_ratio' in P else P['rear_sprocket'] / P['front_sprocket']
    final = P['primary_ratio'] * sec
    gears = ", ".join(f"{g:.3f}" for g in P['gear_ratios'])
    L = []
    L.append('[gd_resource type="Resource" script_class="MotoData" load_steps=3 format=3]')
    L.append('')
    L.append('[ext_resource type="Script" path="res://scripts/vehicles/moto_data.gd" id="1"]')
    L.append('')
    L.append('[sub_resource type="Curve" id="Curve_1"]')
    L.append(f'_data = [{pts}]')
    L.append(f'point_count = {len(P["torque_nm"])}')
    L.append('')
    L.append(f'; Catálogo real #{S["order"]}: {S["ref_model"]} — {S["category"]}. Generado por CATALOGO_REAL/make_tres.py.')
    L.append(f'; {T["power"]} · {T["torque"]} · {T["wheelbase_mm"]} mm entre ejes · {T["rake_deg"]}° / {T["trail_mm"]} mm · '
             f'{T["wet_kg"]} kg en orden de marcha. Masa = moto + 75 kg de piloto.')
    L.append(f'; Curva de par: pico oficial y potencia máxima oficiales; forma intermedia reconstruida.')
    L.append('[resource]')
    L.append('script = ExtResource("1")')
    F = [
        ("display_name", f'"{S["game_name"]}"'),
        ("category", f'&"cr_{bid}"'),
        ("model_path", f'"{MODEL_DIR}/{bid}.glb"'),
        ("modular", "true"),
        ("paintable", "true"),
        ("displacement_cc", T['displacement_cc']),
        ("engine_layout", f'"{T["engine_layout"]}"'),
        ("fuel_system", f'"{T["fuel_system"]}"'),
        ("cooling", f'"{T["cooling"]}"'),
        ("suspension", f'"{T["suspension"]}"'),
        ("tires", f'"{T["tires"]}"'),
        ("body_style", P['body_style']),
        ("induction", P['induction']),
        ("bore_mm", fmt(float(T['bore_mm']))),
        ("stroke_mm", fmt(float(T['stroke_mm']))),
        ("cylinders", T['cylinders']),
        ("compression_ratio", fmt(float(T['compression_ratio']))),
        ("primary_ratio", fmt(float(P['primary_ratio']))),
        ("front_sprocket", P['front_sprocket']),
        ("rear_sprocket", P['rear_sprocket']),
        ("chain", f'"{T["chain"]}"'),
        ("price", P['price']),
        ("mass_kg", fmt(float(P['mass_kg']))),
        ("wheelbase_m", fmt(T['wheelbase_mm'] / 1000.0)),
        ("cg_height_m", fmt(float(P['cg_height_m']))),
        ("cg_to_rear_m", fmt(round(T['wheelbase_mm'] / 1000.0 * P['cg_front_fraction'], 3))),
        ("wheel_radius_m", fmt(round(rR, 3))),
        ("torque_curve", 'SubResource("Curve_1")'),
        ("peak_torque_nm", fmt(float(peak))),
    ]
    for k in ("idle_rpm", "max_rpm", "rev_limit_rpm", "limiter_hysteresis_rpm", "engine_friction_nm_per_krpm",
              "throttle_response_per_s", "rpm_rise_rate", "rpm_fall_rate", "start_temp_c", "max_temp_c", "heat_rate_c_per_s",
              "cool_rate_c_per_s", "overheat_torque_factor"):
        F.append((k, fmt(float(P[k]))))
    F.append(("gear_ratios", f"PackedFloat32Array({gears})"))
    F.append(("final_drive", fmt(round(final, 3))))
    for k in ("drivetrain_efficiency", "shift_time_s", "clutch_engage_rpm", "clutch_capacity_nm", "flywheel_boost", "auto_shift_rpm",
              "tire_grip_coef", "tire_kinetic_ratio", "tire_optimal_temp_c", "tire_temp_window_c", "wheelie_loss_factor",
              "drag_coef_area", "rolling_resistance", "brake_decel_mps2"):
        F.append((k, fmt(float(P[k]))))
    F.append(("sound_cylinders", P['sound_cylinders']))
    F.append(("engine_stroke", P['engine_stroke']))
    F.append(("sound_gain_db", fmt(float(P['sound_gain_db']))))
    L += [f"{k} = {v}" for k, v in F]
    path = os.path.join(DATA, f"cr_{bid}.tres")
    with open(path, "w", encoding="utf-8", newline="\n") as fh:
        fh.write("\n".join(L) + "\n")
    print("ok", path, f"final={final:.3f} rR={rR:.3f} pico={peak}")


for b in sys.argv[1:]:
    build(b)
