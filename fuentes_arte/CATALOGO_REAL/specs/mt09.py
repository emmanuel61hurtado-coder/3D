# Ficha #1 — Yamaha MT-09 (2024, 3.ª generación). Hyper Naked, tricilíndrico CP3.
# Datos verificados con la ficha oficial de Yamaha (2024): diámetro × carrera, compresión, distancia entre ejes,
# lanzamiento, avance, peso en orden de marcha. Resto: ficha técnica pública del modelo (ver README de la moto).

SPEC = dict(
    id="mt09",
    tag="MT09",
    order=1,
    ref_model="Yamaha MT-09 (2024)",
    game_name="Tridente 890",          # nombre en el juego (sin marca registrada; cambiar si hay licencia)
    category="Hyper Naked",

    # ------------------------------------------------------------------ ficha técnica (texto para el juego y la lámina)
    tech=dict(
        engine_layout="Tricilíndrico en línea 4T (CP3), DOHC 12 válvulas, cigüeñal crossplane a 120°",
        displacement_cc=890,
        bore_mm=78.0, stroke_mm=62.1, compression_ratio=11.5, cylinders=3,
        power="119 CV (87,5 kW) a 10 000 rpm",
        torque="93 N·m a 7000 rpm",
        fuel_system="Inyección electrónica, acelerador electrónico YCC-T",
        cooling="Líquida",
        gearbox="6 velocidades, embrague antirrebote asistido, quickshifter bidireccional",
        frame="Doble viga Deltabox de aluminio fundido a presión; subchasis de aluminio",
        suspension="Horquilla invertida KYB 41 mm (130 mm) · monoamortiguador KYB con bieletas (122 mm)",
        brakes="2 discos flotantes de 298 mm, pinzas radiales de 4 pistones · disco trasero 245 mm, pinza de 1 pistón · ABS en curva",
        tires="120/70 ZR17 · 180/55 ZR17, llantas de aluminio de 10 radios",
        chain="525",
        wheelbase_mm=1430, rake_deg=24.7, trail_mm=108, seat_mm=825, wet_kg=193, fuel_l=14,
    ),

    # ------------------------------------------------------------------ física del juego (todo propio de esta moto)
    physics=dict(
        body_style=0,              # NAKED
        induction=1,               # inyección
        primary_ratio=1.681,       # 79/47
        front_sprocket=16, rear_sprocket=45,
        gear_ratios=[2.571, 1.947, 1.619, 1.381, 1.190, 1.037],
        price=10500,
        mass_kg=268.0,             # 193 kg en orden de marcha + 75 kg de piloto
        cg_height_m=0.62,
        cg_front_fraction=0.47,    # reparto con piloto (más peso atrás que la moto sola)
        # curva de par (rpm, N·m): pico oficial 93 N·m @ 7000 y 119 CV @ 10 000 (83,6 N·m); forma reconstruida
        torque_nm=[(0, 37), (1250, 51), (2000, 61), (3000, 72), (4000, 78), (5000, 83), (6000, 88), (7000, 93),
                   (8000, 91), (9000, 87), (10000, 83.6), (11000, 73), (11500, 65)],
        idle_rpm=1250.0, max_rpm=11500.0, rev_limit_rpm=11000.0, limiter_hysteresis_rpm=200.0,
        engine_friction_nm_per_krpm=0.30,
        throttle_response_per_s=11.0,          # acelerador electrónico
        rpm_rise_rate=24000.0, rpm_fall_rate=13000.0,   # cigüeñal crossplane de inercia media
        start_temp_c=82.0, max_temp_c=115.0, heat_rate_c_per_s=0.8, cool_rate_c_per_s=1.0, overheat_torque_factor=0.92,
        drivetrain_efficiency=0.91,
        shift_time_s=0.11,                     # quickshifter
        clutch_engage_rpm=4200.0,
        clutch_capacity_nm=200.0,
        flywheel_boost=0.18,
        auto_shift_rpm=10700.0,
        tire_grip_coef=1.18,                   # neumático deportivo de calle (convención del juego)
        tire_kinetic_ratio=0.8, tire_optimal_temp_c=45.0, tire_temp_window_c=20.0,   # ventana = temperatura de pista
        wheelie_loss_factor=0.45,              # tiende a levantar la rueda: el control de wheelie recorta
        drag_coef_area=0.41,                   # naked, piloto erguido
        rolling_resistance=0.015,
        brake_decel_mps2=9.6,
        sound_cylinders=3, engine_stroke=4, sound_gain_db=-4.0,
    ),

    # ------------------------------------------------------------------ geometría 3D (metros; eje trasero en Y=0)
    cfg=dict(
        wb=1.430, rake=24.7, offs=0.026,
        f_rim=17, f_h=0.084, f_w=0.120, f_tread='street', f_blocks=26,
        r_rim=17, r_h=0.099, r_w=0.180, r_tread='street', r_blocks=22,
        wheels='cast', spokes=10, spoke_twist=4.0,
        head_z=0.965, head_len=0.165,
        fork='usd', fork_x=0.104,
        swing=0.574, pivot_z=0.427, rear='mono',
        bars='flat', bar_half=0.39, bar_rise=0.045,
        knee_pads=False, letter='',
        chain_pitch=0.015875, chain_code='525', front_teeth=16, rear_teeth=45, chain_x=-0.106,
        sj_y=0.60, rail_z=0.75, tail_y=-0.15, tail_z=0.86,
        tank=dict(y0=0.60, y1=1.08, top=[0.900, 0.958, 0.988, 0.998, 0.992, 0.962],
                  wid=[0.092, 0.122, 0.136, 0.138, 0.126, 0.098], drop=0.07),
        eng=dict(
            n=3, pitch=0.090, crank=(0.845, 0.395), tilt=16.0, depth=0.135, case_hw=0.150,
            case=[(0.615, 0.43), (0.62, 0.31), (0.655, 0.245), (0.73, 0.215), (0.93, 0.215), (0.99, 0.25), (1.005, 0.33),
                  (0.98, 0.41), (0.93, 0.47), (0.80, 0.52), (0.69, 0.525), (0.64, 0.49)],
            ribs=[(0.64, 0.30, 0.44), (0.97, 0.26, 0.40)],
            joint_z=0.315,
            blk=(0.095, 0.215), head=(0.215, 0.300), cam=(0.300, 0.345),
            airbox=(0.0, 0.76, 0.755, 0.26, 0.24, 0.09),
            cover_l=(0.845, 0.395, 0.088),
            cover_r=(0.715, 0.375, 0.100),
            spr_cover=(0.665, 0.375, 0.055, 0.045),
            water_pump=(0.80, 0.27),
            oil_filter=(0.115, 0.985, 0.255, 1.0, -0.25),
            shift_shaft=(0.64, 0.34),
            sprocket=(0.665, 0.375),
            port_dir=(0.6, -0.8),
        ),
        rad=dict(y_bot=1.100, z_bot=0.42, y_top=1.058, z_top=0.725, w=0.32, th=0.032, fan_r=0.09, fan_gap=0.022),
        spar=dict(
            head_r=0.034, head_w=0.10,
            pts=[(1.105, 0.89, 0.05), (1.03, 0.855, 0.125), (0.90, 0.80, 0.158), (0.76, 0.73, 0.163), (0.665, 0.665, 0.163)],
            sizes=[(0.022, 0.050), (0.024, 0.050), (0.022, 0.044), (0.022, 0.046), (0.024, 0.055)],
            hangers=[((0.98, 0.83, 0.135), (0.975, 0.66, 0.152))],
            plate=[(0.10, 0.235), (0.03, 0.25), (-0.045, 0.17), (-0.06, 0.02), (-0.04, -0.07), (0.02, -0.11), (0.09, -0.12),
                   (0.13, -0.04), (0.13, 0.12)],
            plate_x=0.163, plate_t=0.034,
            cross=[(0.60, 0.655, 0.022), (0.56, 0.625, 0.016), (0.555, 0.33, 0.018)],
            sub_x=0.085,
            sub_upper=[(0.64, 0.655), (0.40, 0.745), (0.12, 0.80), (-0.12, 0.845)],
            sub_lower=[(0.54, 0.52), (0.36, 0.64), (0.14, 0.745), (0.02, 0.79)],
            sub_cross=[(0.30, 0.765), (-0.10, 0.84)],
        ),
        swarm=dict(
            x_pivot=0.122, x_axle=0.138, y_end=-0.035,
            path=[(0.0, 0.0), (0.35, -0.006), (0.7, 0.0), (1.0, 0.0)],
            sizes=[(0.019, 0.050), (0.018, 0.045), (0.017, 0.038), (0.016, 0.030)],
            brace_t=0.35, brace_dz=-0.004,
            rocker_pivot=(0.43, 0.345), rocker_rod=(0.45, 0.295), rod_frame=(0.565, 0.30),
            shock_bot=(0.47, 0.335), shock_top=(0.56, 0.62), reservoir=False,
        ),
        brk=dict(f_dual=True, f_x=0.066, f_r=0.149, f_band=0.034, f_holes=24, f_rows=3, f_ang=30,
                 r_x=0.104, r_r=0.1225, r_band=0.030, r_holes=18, r_rows=2, r_ang=-40),
        exh=dict(
            hdr_r=0.0195,
            header=[(1.0, 0.0, 1.012, 0.53), (0.97, 0.0, 1.02, 0.42), (0.75, 0.0, 1.03, 0.30), (0.5, 0.01, 0.985, 0.205),
                    (0.35, 0.02, 0.92, 0.175)],
            collector=(0.015, 0.80, 0.172, 0.25, 0.30, 0.08),
            muffler=[(0.11, 0.68, 0.175), (0.165, 0.60, 0.215), (0.195, 0.52, 0.255), (0.205, 0.45, 0.29)],
            muffler_size=[(0.030, 0.035), (0.042, 0.050), (0.046, 0.055), (0.044, 0.050)],
        ),
        body=dict(
            panels=dict(
                TankScoop=dict(top=[(0.80, 0.975), (0.92, 1.008), (1.04, 0.995), (1.14, 0.94)],
                               bot=[(0.80, 0.80), (0.92, 0.765), (1.04, 0.75), (1.14, 0.785)],
                               xt=[0.118, 0.140, 0.142, 0.136], xb=[0.170, 0.200, 0.205, 0.180], bulge=0.010, mat='paint', th=0.004),
                IntakeMesh=dict(top=[(1.075, 0.955), (1.14, 0.925)], bot=[(1.075, 0.80), (1.14, 0.79)],
                                xt=[0.150, 0.138], xb=[0.190, 0.176], bulge=0.004, mat='radiator_core', th=0.002),
                RadShroud=dict(top=[(1.0, 0.75), (1.07, 0.755), (1.12, 0.76)],
                               bot=[(1.02, 0.60), (1.075, 0.55), (1.115, 0.53)],
                               xt=[0.205, 0.212, 0.208], xb=[0.212, 0.222, 0.216], bulge=0.006, mat='accent'),
            ),
            f_fender=dict(gap=0.014, extra_w=0.018, a0=52, a1=128, mat='plastic_gloss'),
            hugger=dict(gap=0.02, extra_w=0.04, a0=60, a1=150, mat='plastic_matte', plate=(-0.43, 0.46, 15)),
            seat_rider=[(0.64, 0.835, 0.060, 0.012, 0.012, 0.45, 0.55), (0.58, 0.820, 0.100, 0.025, 0.030, 0.45, 0.55),
                        (0.48, 0.800, 0.145, 0.028, 0.035, 0.45, 0.55), (0.36, 0.800, 0.150, 0.028, 0.035, 0.45, 0.55),
                        (0.24, 0.810, 0.140, 0.028, 0.035, 0.45, 0.55), (0.14, 0.825, 0.125, 0.025, 0.035, 0.45, 0.55),
                        (0.10, 0.830, 0.080, 0.015, 0.020, 0.45, 0.55)],
            seat_pillion=[(0.10, 0.865, 0.070, 0.012, 0.012, 0.45, 0.55), (0.06, 0.875, 0.110, 0.026, 0.030, 0.45, 0.55),
                          (-0.04, 0.890, 0.105, 0.026, 0.030, 0.45, 0.55), (-0.12, 0.900, 0.085, 0.022, 0.025, 0.45, 0.55),
                          (-0.15, 0.900, 0.050, 0.012, 0.012, 0.45, 0.55)],
            tail=[(0.34, 0.765, 0.118, 0.030, 0.030, 0.6, 0.7), (0.22, 0.78, 0.124, 0.030, 0.040, 0.6, 0.7),
                  (0.08, 0.81, 0.118, 0.030, 0.045, 0.6, 0.7), (-0.06, 0.845, 0.100, 0.028, 0.040, 0.6, 0.7),
                  (-0.17, 0.872, 0.066, 0.020, 0.030, 0.6, 0.7), (-0.245, 0.89, 0.016, 0.006, 0.010, 0.6, 0.7)],
            tail_mat='accent',
            tail_light=(-0.225, 0.875, 0.10, 0.018),
        ),
        hl=dict(t=0.01, fwd=0.118, dz=-0.028, w=0.074, h=0.064, depth=0.10, proj_z=-0.012, proj_r=0.030,
                drl_ang=18, drl_z=0.036, drl_x=0.032, drl_len=0.05, mat='plastic_gloss', brow_mat='paint',
                tft_fwd=0.09, ind=[(1.13, 0.80, 0.17)]),
        rearsets=dict(x=0.188, peg=(0.505, 0.345),
                      plate=[(0.06, 0.07), (-0.02, 0.075), (-0.06, 0.01), (-0.035, -0.035), (0.03, -0.03), (0.08, 0.03)],
                      pillion=(0.26, 0.52, 0.17), pillion_mount=(0.40, 0.64)),
        mirrors=(0.335, 0.975, 1.165),
    ),

    # ------------------------------------------------------------------ paleta (inspirada en el azul de la gama, sin logotipos)
    pal=dict(
        paint=(0.018, 0.062, 0.29), accent=(0.045, 0.047, 0.052), frame=(0.040, 0.044, 0.052), wheel=(0.018, 0.062, 0.29),
        livery='none', swingarm='frame', subframe=(0.012, 0.012, 0.013),
        fork_outer='alu_black', fork_inner='chrome', clamp='alu_black', bar='alu_black', spoke='alu_black',
        carrier='alu_black', caliper='alu_black', shock_body='alu_black', spring=(0.06, 0.06, 0.065),
        sprocket='zinc', chain='steel_dark', seat=(0.012, 0.012, 0.013), decal='decal_gold', headlight_shell='alu_black',
        caliper_col=(0.03, 0.031, 0.034), engine=(0.062, 0.064, 0.068), engine_cover=(0.018, 0.018, 0.02),
    ),
)
