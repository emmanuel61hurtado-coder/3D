# Ficha #6 — Suzuki AX100 (versión latinoamericana 2008-2022). Moto de trabajo 2T de 98 cc.
# Verificado con los datos de Suzuki recogidos en suzukicycles.org (modelos K8, L1, L2, M1 y M2 de México y Argentina):
# monocilíndrico 2T refrigerado por aire de 98 cc con admisión por láminas, 4 velocidades, 10 hp (7,35 kW) a 7500 rpm,
# 9,7 N·m a 6500 rpm, 94 kg en seco, 1865 × 725 × 1050 mm, batalla 1215 mm, despeje 140 mm, asiento a 780 mm.
# De la ficha general del modelo: 50 × 50 mm, 6,6:1, encendido CDI, frenos de tambor de 110 mm, 2.75-18 y 3.00-18,
# 12 L de gasolina y 1,3 L de aceite, 85 km/h de velocidad máxima declarada. Suzuki no publica las relaciones de cambio:
# se reconstruyen (ver physics) a partir de la secundaria 14/42 y de la velocidad máxima declarada.

SPEC = dict(
    id="ax100",
    tag="AX100",
    order=6,
    kind="classic",
    ref_model="Suzuki AX100 (Latinoamérica, 2008-2022)",
    game_name="Faena 100",            # nombre en el juego (sin marca registrada; cambiar si hay licencia)
    category="Trabajo 2T",

    tech=dict(
        engine_layout="Monocilíndrico 2T refrigerado por aire, admisión por láminas en el cárter, engrase separado (CCI)",
        displacement_cc=98,
        bore_mm=50.0, stroke_mm=50.0, compression_ratio=6.6, cylinders=1,
        power="10 hp (7,35 kW) a 7500 rpm",
        torque="9,7 N·m a 6500 rpm",
        fuel_system="Carburador de corredera",
        cooling="Aire",
        gearbox="4 velocidades de toma constante, embrague multidisco en baño de aceite, arranque a pedal",
        frame="Cuna simple de tubo de acero",
        suspension="Horquilla telescópica hidráulica · basculante con dos amortiguadores hidráulicos y muelle coaxial",
        brakes="Tambor de 110 mm delante y detrás",
        tires="2.75-18 4PR · 3.00-18 6PR, rines de rayos",
        chain="428",
        wheelbase_mm=1215, rake_deg=27.0, trail_mm=80, seat_mm=780, wet_kg=104, fuel_l=12,
    ),

    physics=dict(
        body_style=0,              # NAKED (moto de calle estándar, no paso bajo)
        induction=0,               # carburador
        # primaria y cambio reconstruidos (Suzuki no los publica): con 14/42 dan 85 km/h a ~7700 rpm en 4.ª,
        # la velocidad máxima declarada, y una 1.ª corta para arrancar cargada.
        primary_ratio=3.722,
        front_sprocket=14, rear_sprocket=42,
        gear_ratios=[3.182, 1.875, 1.300, 0.913],
        price=1900,
        mass_kg=179.0,             # 94 kg en seco + 9 kg de gasolina (12 L) + 1 kg de aceite 2T + 75 kg de piloto
        cg_height_m=0.55,
        cg_front_fraction=0.45,
        # curva de par (rpm, N·m): 9,7 N·m @ 6500 y 7,35 kW @ 7500 (9,36 N·m) oficiales; forma reconstruida de 2T
        # de trabajo: escape suave, par más plano que una DT y sin «golpe» fuerte.
        torque_nm=[(0, 3.0), (1300, 4.4), (2500, 5.8), (3500, 7.0), (4500, 8.2), (5500, 9.2), (6000, 9.55), (6500, 9.7),
                   (7000, 9.6), (7500, 9.36), (8000, 8.4), (8500, 7.0)],
        idle_rpm=1300.0, max_rpm=8500.0, rev_limit_rpm=8200.0, limiter_hysteresis_rpm=150.0,
        engine_friction_nm_per_krpm=0.05,
        throttle_response_per_s=12.0,
        rpm_rise_rate=20000.0, rpm_fall_rate=14000.0,
        start_temp_c=70.0, max_temp_c=115.0, heat_rate_c_per_s=1.4, cool_rate_c_per_s=0.9, overheat_torque_factor=0.85,
        drivetrain_efficiency=0.90,
        shift_time_s=0.25,
        clutch_engage_rpm=4200.0,
        clutch_capacity_nm=26.0,
        flywheel_boost=0.30,
        auto_shift_rpm=7900.0,
        tire_grip_coef=0.95,                   # llantas estrechas de calle 2.75/3.00 (convención del juego)
        tire_kinetic_ratio=0.8, tire_optimal_temp_c=45.0, tire_temp_window_c=20.0,
        wheelie_loss_factor=0.6,
        drag_coef_area=0.40,
        rolling_resistance=0.018,
        brake_decel_mps2=6.4,                  # tambores de 110 mm
        sound_cylinders=1, engine_stroke=2, sound_gain_db=-4.0,
    ),

    cfg=dict(
        wb=1.215, rake=27.0, offs=0.045,
        f_rim=18, f_h=0.063, f_w=0.070, f_tread='street', f_blocks=30,
        r_rim=18, r_h=0.069, r_w=0.076, r_tread='street', r_blocks=30,
        wheels='spoke', head_z=0.94, head_len=0.17,
        fork='conv', fork_x=0.072, gaiters=False,
        engine='2t', eng_z=0.33, eng_dy=0.245, eng_s=0.90,
        pivot_z=0.36, swing=0.46, rear='twin',
        exhaust='chamber', intake='cone',
        seat='bench', seat_y0=-0.19, seat_y1=0.56,
        bars='flat', light='round', plate=False, f_fender='low', r_fender='low',
        rail_z=0.78, sj_y=0.58, tail_y=-0.21, tail_z=0.80, rail_w=0.075,
        tank=dict(y0=0.54, y1=0.96, top=[0.875, 0.925, 0.955, 0.962, 0.952, 0.920],
                  wid=[0.085, 0.120, 0.137, 0.140, 0.126, 0.088], drop=0.06),
        letter="FAENA", chain_code='428', chain_pitch=0.0127, front_teeth=14, rear_teeth=42,
        knee_pads=True,
        drum=dict(f_r=0.058, r_r=0.058, f_side=1, r_side=1, front_cam=110, front_lever=75, rear_cam=60, rear_lever=95),
        classic=dict(
            side_panels=dict(x=0.098, plate=(0.10, 0.04),
                             profile=[(0.52, 0.745), (0.34, 0.755), (0.30, 0.70), (0.33, 0.62), (0.47, 0.60), (0.54, 0.66)]),
            kick=(0.57, 0.33),
            autolube=(0.66, 0.37),
            oil_line_red=False,
            pipe_paint='chrome',
            airbox=dict(center=(0.0, 0.42, 0.64), size=(0.15, 0.18, 0.12)),
        ),
    ),

    pal=dict(
        paint=(0.50, 0.012, 0.010), stripe1=(0.85, 0.85, 0.83), stripe2=(0.02, 0.02, 0.02), frame=(0.018, 0.018, 0.02),
        fork_outer='alu_polish', fork_inner='chrome', rim='chrome', spoke='chrome', hub='alu_cast', spring=(0.9, 0.9, 0.9),
        shock_body='chrome', chain='steel_dark', seat=(0.016, 0.016, 0.017), plastic=(0.02, 0.02, 0.022),
        swingarm='black_powder', decal='decal_gold', clamp='alu_black', bar='chrome', carrier='alu_black', caliper='alu_black',
        sprocket='zinc', headlight_shell='chrome', wheel=(0.55, 0.56, 0.58), accent=(0.02, 0.02, 0.022),
    ),
)
