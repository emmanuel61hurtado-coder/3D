# Ficha #5 — Yamaha DT125 (modelo de mercados de exportación, el que se vende en Latinoamérica). Doble propósito 2T.
# Verificado con la página oficial de Yamaha Motor para mercados de exportación (DT125/175): monocilíndrico 2T de láminas
# refrigerado por aire, 123 cc, 56,0 × 50,0 mm, 7,2:1, 11,0 kW (15,0 PS) a 7000 rpm, 15,2 N·m a 6500 rpm, engrase
# separado, carburador, encendido CDI, arranque a pedal, 6 velocidades, 9,5 L de gasolina y 0,9 L de aceite 2T,
# 2110 × 865 × 1165 mm, asiento a 830 mm, batalla 1340 mm, despeje 260 mm, 107 kg con aceite y depósito lleno,
# horquilla telescópica y basculante, frenos de tambor, 2.75-21 y 4.10-18.
# Transmisión y geometría tomadas de la ficha de servicio de la DT125 de aire con monoamortiguador (1977-80, misma
# familia de motor 56 × 50): primaria 3,23 (71/22), cambio 3,50 · 2,21 · 1,56 · 1,19 · 0,96 · 0,80, secundaria 15/49,
# carburador VM24SS, lanzamiento 30°, avance 127 mm, recorridos 170/100 mm.

SPEC = dict(
    id="dt125",
    tag="DT125",
    order=5,
    kind="classic",
    ref_model="Yamaha DT125 (exportación / Latinoamérica)",
    game_name="Trocha 125",           # nombre en el juego (sin marca registrada; cambiar si hay licencia)
    category="Doble propósito 2T",

    tech=dict(
        engine_layout="Monocilíndrico 2T refrigerado por aire, admisión por láminas, engrase separado Autolube",
        displacement_cc=123,
        bore_mm=56.0, stroke_mm=50.0, compression_ratio=7.2, cylinders=1,
        power="11,0 kW (15,0 PS) a 7000 rpm",
        torque="15,2 N·m a 6500 rpm",
        fuel_system="Carburador Mikuni VM24SS",
        cooling="Aire",
        gearbox="6 velocidades de toma constante, embrague multidisco en baño de aceite, arranque a pedal",
        frame="Cuna simple de tubo de acero con monoamortiguador bajo el depósito",
        suspension="Horquilla telescópica con fuelles (170 mm) · basculante de acero con monoamortiguador (100 mm)",
        brakes="Tambor delantero · tambor trasero accionado por varilla",
        tires="2.75-21 45P · 4.10-18 59P, rines de rayos",
        chain="428",
        wheelbase_mm=1340, rake_deg=30.0, trail_mm=127, seat_mm=830, wet_kg=107, fuel_l=9.5,
    ),

    physics=dict(
        body_style=6,              # MX / doble propósito
        induction=0,               # carburador
        primary_ratio=3.227,
        front_sprocket=15, rear_sprocket=49,
        gear_ratios=[3.500, 2.210, 1.560, 1.190, 0.960, 0.800],
        price=3200,
        mass_kg=182.0,             # 107 kg con aceite y depósito lleno + 75 kg de piloto
        cg_height_m=0.63,          # moto alta de trocha (despeje de 260 mm)
        cg_front_fraction=0.47,
        # curva de par (rpm, N·m): 15,2 N·m @ 6500 y 11,0 kW @ 7000 (15,0 N·m) oficiales; forma reconstruida de 2T:
        # poco par abajo, «golpe» de la cámara de expansión entre 5000 y 7500 rpm, caída rápida después.
        torque_nm=[(0, 3.5), (1400, 5.5), (2500, 7.0), (3500, 8.8), (4500, 10.8), (5000, 12.4), (5500, 13.9), (6000, 14.8),
                   (6500, 15.2), (7000, 15.0), (7500, 13.9), (8000, 12.0), (8500, 9.8), (9000, 7.6)],
        idle_rpm=1400.0, max_rpm=9000.0, rev_limit_rpm=8700.0, limiter_hysteresis_rpm=150.0,
        engine_friction_nm_per_krpm=0.07,
        throttle_response_per_s=13.0,
        rpm_rise_rate=24000.0, rpm_fall_rate=15000.0,   # cigüeñal ligero de 2T: sube y cae rápido
        start_temp_c=70.0, max_temp_c=115.0, heat_rate_c_per_s=1.5, cool_rate_c_per_s=0.9, overheat_torque_factor=0.85,
        drivetrain_efficiency=0.90,
        shift_time_s=0.22,
        clutch_engage_rpm=5200.0,
        clutch_capacity_nm=40.0,
        flywheel_boost=0.30,
        auto_shift_rpm=8300.0,
        tire_grip_coef=0.98,                   # llantas mixtas de trocha sobre asfalto (convención del juego)
        tire_kinetic_ratio=0.8, tire_optimal_temp_c=45.0, tire_temp_window_c=20.0,
        wheelie_loss_factor=0.55,
        drag_coef_area=0.42,                   # piloto erguido, sin carenado
        rolling_resistance=0.018,
        brake_decel_mps2=6.8,                  # frenos de tambor
        sound_cylinders=1, engine_stroke=2, sound_gain_db=-3.0,
    ),

    cfg=dict(
        wb=1.340, rake=30.0, offs=0.0565,
        f_rim=21, f_h=0.066, f_w=0.072, f_tread='knobby', f_blocks=28,
        r_rim=18, r_h=0.100, r_w=0.104, r_tread='knobby', r_blocks=24,
        wheels='spoke', head_z=1.075, head_len=0.18,
        fork='conv', fork_x=0.085, gaiters=True,
        engine='2t', eng_z=0.425, eng_dy=0.255, eng_s=0.98,
        pivot_z=0.44, swing=0.54, rear='mono',
        exhaust='mx', intake='cone',
        seat='enduro', seat_y0=-0.20, seat_y1=0.70,
        bars='mx', light='round', plate=False, f_fender='high', r_fender='high',
        rail_z=0.925, sj_y=0.66, tail_y=-0.24, tail_z=0.95, rail_w=0.08,
        tank=dict(y0=0.62, y1=0.99, top=[0.990, 1.030, 1.055, 1.062, 1.052, 1.020],
                  wid=[0.085, 0.118, 0.135, 0.138, 0.124, 0.088], drop=0.065),
        letter="TROCHA", chain_code='428', chain_pitch=0.0127, front_teeth=15, rear_teeth=49,
        knee_pads=False,
        drum=dict(f_r=0.066, r_r=0.068, f_side=1, r_side=1, front_cam=110, front_lever=75, rear_cam=60, rear_lever=95),
        classic=dict(
            cowl=dict(w=0.185, h=0.20, d=0.035, dz=0.005),
            side_panels=dict(x=0.112, plate=(0.12, 0.06),
                             profile=[(0.60, 0.885), (0.40, 0.895), (0.36, 0.84), (0.40, 0.76), (0.54, 0.74), (0.62, 0.79)]),
            kick=(0.69, 0.42),
            autolube=(0.80, 0.47),
            oil_line_red=False,
            pipe_paint='black_powder',
            airbox=dict(center=(0.0, 0.50, 0.76), size=(0.17, 0.20, 0.13)),
        ),
    ),

    pal=dict(
        paint=(0.010, 0.085, 0.42), stripe1=(0.85, 0.85, 0.83), stripe2=(0.02, 0.02, 0.02), frame=(0.025, 0.026, 0.028),
        fork_outer='alu_polish', fork_inner='chrome', rim='alu_polish', spoke='zinc', hub='alu_cast', spring=(0.02, 0.02, 0.02),
        shock_body='black_powder', chain='steel_dark', seat=(0.016, 0.016, 0.017), plastic=(0.86, 0.86, 0.84),
        swingarm='black_powder', decal='decal_gold', clamp='alu_black', bar='chrome', carrier='alu_black', caliper='alu_black',
        sprocket='zinc', headlight_shell='black_powder', wheel=(0.55, 0.56, 0.58), accent=(0.02, 0.02, 0.022),
    ),
)
