# Ficha #4 — BMW R 1200 S (2006-2008). Deportiva bóxer: bicilíndrico opuesto aire/aceite, Telelever, Paralever, cardán.
# Verificado con el manual del propietario oficial de BMW Motorrad (R 1200 S, edición US 2006/07, «Technical data»):
# 1170 cc, 101 × 73 mm, 12,5:1, 122 hp (90 kW) a 8250 rpm, 112 N·m a 6800 rpm, ralentí 1150 rpm, primaria 1,824 (31:17),
# cambio 2,277 · 1,583 · 1,259 · 1,033 · 0,903 · 0,805, grupo cónico trasero 2,62:1, embrague monodisco en seco,
# 120/70-17 en 3,50" y 180/55-17 en 5,50", recorridos 110/120 mm, 213 kg DIN en orden de marcha (90 % de gasolina),
# 17 L, 0-100 km/h en 3,15 s, longitud 2151 mm, asiento 830 mm. Batalla 1487 mm, 66° de dirección y 87 mm de avance,
# discos de 320 mm (pinzas fijas de 4 pistones) y 265 mm (pinza flotante de 2 pistones) según las fichas publicadas.

SPEC = dict(
    id="r1200s",
    tag="R12S",
    order=4,
    kind="boxer",
    ref_model="BMW R 1200 S (2006)",
    game_name="Bóreas 1200 S",         # nombre en el juego (sin marca registrada; cambiar si hay licencia)
    category="Deportiva bóxer",

    tech=dict(
        engine_layout="Bóxer bicilíndrico 4T longitudinal, aire/aceite, un árbol de levas en cabeza por cilindro, 8 válvulas",
        displacement_cc=1170,
        bore_mm=101.0, stroke_mm=73.0, compression_ratio=12.5, cylinders=2,
        power="122 hp (90 kW) a 8250 rpm",
        torque="112 N·m a 6800 rpm",
        fuel_system="Inyección electrónica secuencial con gestión BMS-K, cuerpos de aceleración de 50 mm",
        cooling="Aire/aceite",
        gearbox="6 velocidades helicoidales con amortiguador torsional, embrague monodisco en seco, transmisión final por cardán",
        frame="Celosía tubular de acero (secciones delantera y central) con el motor portante; sección trasera de aluminio",
        suspension="Telelever con amortiguador central (110 mm) · Paralever monobrazo con amortiguador central y tirante de reacción (120 mm)",
        brakes="2 discos flotantes de 320 mm, pinzas fijas de 4 pistones · disco trasero 265 mm en el grupo cónico, pinza flotante de 2 pistones · ABS opcional",
        tires="120/70 ZR17 · 180/55 ZR17, llantas de aluminio fundido de 5 radios dobles",
        chain="Cardán",
        wheelbase_mm=1487, rake_deg=24.0, trail_mm=87, seat_mm=830, wet_kg=213, fuel_l=17,
    ),

    physics=dict(
        body_style=1,              # SPORT (semicarenado deportivo)
        induction=1,
        primary_ratio=1.824,
        secondary_ratio=2.62,      # grupo cónico trasero (cardán): no hay piñón ni corona que cambiar
        front_sprocket=0, rear_sprocket=0,
        gear_ratios=[2.277, 1.583, 1.259, 1.033, 0.903, 0.805],
        price=16000,
        mass_kg=289.0,             # 213 kg DIN (90 % de gasolina) + 1 kg hasta el depósito lleno + 75 kg de piloto
        cg_height_m=0.54,          # el bóxer lleva los cilindros a la altura del cigüeñal: centro de gravedad bajo
        cg_front_fraction=0.50,
        # curva de par (rpm, N·m): 112 N·m @ 6800 y 90 kW @ 8250 (104,2 N·m) oficiales; forma reconstruida
        # (bicilíndrico grande: mucho par abajo, meseta entre 5500 y 7500, caída suave hasta el corte).
        torque_nm=[(0, 45), (1150, 58), (2000, 70), (3000, 84), (4000, 94), (5000, 102), (6000, 108), (6800, 112),
                   (7500, 109), (8250, 104.2), (8800, 97), (9500, 86)],
        idle_rpm=1150.0, max_rpm=9500.0, rev_limit_rpm=8800.0, limiter_hysteresis_rpm=250.0,
        engine_friction_nm_per_krpm=0.55,
        throttle_response_per_s=9.0,
        rpm_rise_rate=17000.0, rpm_fall_rate=10500.0,  # cigüeñal y volante pesados de bóxer
        start_temp_c=80.0, max_temp_c=130.0, heat_rate_c_per_s=1.4, cool_rate_c_per_s=0.7, overheat_torque_factor=0.88,
        drivetrain_efficiency=0.88,            # el cardán con grupo cónico pierde más que una cadena
        shift_time_s=0.20,                     # cambio mecánico sin asistente
        clutch_engage_rpm=4200.0,
        clutch_capacity_nm=210.0,              # monodisco en seco
        flywheel_boost=0.20,
        auto_shift_rpm=8600.0,
        tire_grip_coef=1.15,                   # deportivo de carretera, trasero 180/55 (convención del juego)
        tire_kinetic_ratio=0.8, tire_optimal_temp_c=45.0, tire_temp_window_c=20.0,
        wheelie_loss_factor=0.45,
        drag_coef_area=0.37,                   # semicarenado: cilindros y piernas al aire
        rolling_resistance=0.015,
        brake_decel_mps2=9.8,
        sound_cylinders=2, engine_stroke=4, sound_gain_db=0.0,
    ),

    cfg=dict(
        wb=1.487, rake=24.0, offs=0.0425,
        f_rim=17, f_h=0.084, f_w=0.120, f_tread='street', f_blocks=26,
        r_rim=17, r_h=0.099, r_w=0.180, r_tread='street', r_blocks=24,
        wheels='cast', spokes=10, spoke_twist=0.0,
        head_z=0.930, head_len=0.180,
        fork='telelever', fork_x=0.100,
        swing=0.585, pivot_z=0.440, rear='mono',
        bars='clipon',
        knee_pads=False, letter='',
        chain_pitch=0.015875, chain_code='', front_teeth=17, rear_teeth=40, chain_x=0.0,
        sj_y=0.62, rail_z=0.78, tail_y=-0.20, tail_z=0.90,
        tank=dict(y0=0.62, y1=1.11, top=[0.905, 0.955, 0.985, 0.995, 0.985, 0.955],
                  wid=[0.110, 0.150, 0.170, 0.172, 0.160, 0.120], drop=0.08),
        eng=dict(
            crank=(0.92, 0.415), tilt=0.0, case_hw=0.105,
            # cárter + caja de cambios atornillada detrás (perfil y, z)
            case=[(1.075, 0.50), (1.085, 0.37), (1.05, 0.28), (0.96, 0.245), (0.82, 0.25), (0.72, 0.30), (0.62, 0.345),
                  (0.575, 0.42), (0.585, 0.52), (0.66, 0.575), (0.80, 0.585), (0.95, 0.575), (1.03, 0.555)],
            ribs=[(0.74, 0.33, 0.55), (0.98, 0.27, 0.52)],
            joint_z=0.42,
            cyl_r=0.064, cyl_x=(0.10, 0.262, 0.355, 0.388), offset=0.045,
            fins=10, fin_h=0.013, head_size=(0.165, 0.170), head_fins=5, cover_r=0.074,
            airbox=(0.0, 0.80, 0.665, 0.25, 0.26, 0.13),
            front_cover=(1.085, 0.43, 0.078),
            oil_filter=(0.0, 1.03, 0.27, 0.6, -0.8),
            shift_shaft=(0.66, 0.40),
            sprocket=(0.66, 0.36),
        ),
        oil_cooler=dict(center=(0.175, 1.115, 0.655), normal=(0.45, 1.0, 0.0), w=0.16, h=0.11),
        trellis=dict(
            tube_r=0.0125,
            # (y, z, x) — tubos de la celosía: superior desde la rótula del Telelever al pivote, inferior a los anclajes del motor
            tubes=[[(1.21, 0.905, 0.035), (1.08, 0.875, 0.115), (0.88, 0.815, 0.135), (0.70, 0.745, 0.130), (0.60, 0.60, 0.118)],
                   [(1.17, 0.80, 0.045), (1.05, 0.665, 0.125), (0.90, 0.605, 0.128)]],
            diagonals=[((1.08, 0.875, 0.115), (1.05, 0.665, 0.125)), ((0.88, 0.815, 0.135), (0.90, 0.605, 0.128)),
                       ((0.90, 0.605, 0.128), (0.70, 0.745, 0.130)), ((1.21, 0.905, 0.035), (1.17, 0.80, 0.045))],
            cross=[(1.10, 0.872, 0.105), (0.72, 0.75, 0.128)],
            engine_mounts=[(0.90, 0.605, 0.128), (0.60, 0.60, 0.118), (1.05, 0.665, 0.125)],
            plate=[(0.05, 0.11), (-0.03, 0.10), (-0.05, 0.02), (-0.03, -0.05), (0.04, -0.06), (0.08, 0.0), (0.08, 0.08)],
            plate_x=0.112, plate_t=0.022,
            sub_x=0.075,
            sub_upper=[(0.66, 0.72), (0.42, 0.735), (0.15, 0.765), (-0.12, 0.80)],
            sub_lower=[(0.60, 0.60), (0.40, 0.66), (0.18, 0.75), (0.00, 0.805)],
            sub_cross=[(0.30, 0.745), (-0.08, 0.79)],
        ),
        telelever=dict(bridge_t=0.30, pivot=(1.02, 0.56, 0.115), shock_t=0.42, shock_top=(1.10, 0.86)),
        swarm=dict(
            x_pivot=0.100, x_axle=0.128, y_end=0.055,
            sizes=[(0.032, 0.050), (0.036, 0.056), (0.040, 0.062)],
            strut_frame=(0.56, 0.52),
            shock_bot=(0.33, 0.405, 0.075), shock_top=(0.50, 0.74, 0.040),
        ),
        final_drive=dict(x=0.128, r=0.074, w=0.066, pinion_y=0.12, strut_y=0.07, strut_z=0.395),
        brk=dict(f_dual=True, f_x=0.072, f_r=0.160, f_band=0.034, f_holes=18, f_rows=2, f_ang=30,
                 r_x=0.080, r_r=0.1325, r_band=0.030, r_holes=12, r_rows=2, r_ang=-60),
        exh=dict(
            hdr_r=0.023,
            # colectores (x con signo del cilindro, y, z): bajan por delante de cada culata y se meten bajo el motor
            header=[(0.27, 1.08, 0.30), (0.20, 1.12, 0.22), (0.11, 1.07, 0.165), (0.05, 0.96, 0.150)],
            collector=(0.0, 0.83, 0.160, 0.21, 0.24, 0.10),
            link=[(0.08, 0.72, 0.165), (0.150, 0.60, 0.20), (0.178, 0.46, 0.30), (0.188, 0.33, 0.43)],
            link_r=0.024,
            # silenciador alto en el lado derecho, sobre el Paralever, apuntando hacia el colín
            muffler=[(0.188, 0.34, 0.445), (0.182, 0.18, 0.530), (0.172, 0.02, 0.615)],
            muffler_size=[(0.042, 0.050), (0.060, 0.072), (0.056, 0.066)],
            muffler_mat='alu_machined',
            brackets=[((0.172, 0.06, 0.66), (0.08, 0.05, 0.79)), ((0.185, 0.26, 0.53), (0.08, 0.30, 0.66))],
        ),
        body=dict(
            panels=dict(),
            f_fender=dict(gap=0.012, extra_w=0.02, a0=40, a1=135, mat='paint'),
            hugger=dict(gap=0.02, extra_w=0.04, a0=60, a1=150, mat='plastic_matte', plate=(-0.36, 0.60, 20),
                        plate_from=(-0.15, 0.84)),
            seat_rider=[(0.62, 0.815, 0.070, 0.012, 0.012, 0.45, 0.55), (0.57, 0.808, 0.120, 0.026, 0.030, 0.45, 0.55),
                        (0.47, 0.800, 0.140, 0.030, 0.032, 0.45, 0.55), (0.37, 0.806, 0.135, 0.030, 0.032, 0.45, 0.55),
                        (0.29, 0.818, 0.112, 0.026, 0.030, 0.45, 0.55), (0.24, 0.826, 0.070, 0.012, 0.015, 0.45, 0.55)],
            seat_pillion=[(0.23, 0.855, 0.055, 0.010, 0.010, 0.45, 0.55), (0.19, 0.870, 0.090, 0.024, 0.024, 0.45, 0.55),
                          (0.09, 0.885, 0.085, 0.024, 0.024, 0.45, 0.55), (-0.01, 0.895, 0.065, 0.018, 0.018, 0.45, 0.55),
                          (-0.04, 0.898, 0.032, 0.010, 0.010, 0.45, 0.55)],
            tail=[(0.54, 0.76, 0.125, 0.035, 0.040, 0.6, 0.7), (0.40, 0.775, 0.135, 0.035, 0.050, 0.6, 0.7),
                  (0.24, 0.805, 0.125, 0.035, 0.055, 0.6, 0.7), (0.08, 0.84, 0.105, 0.035, 0.050, 0.6, 0.7),
                  (-0.06, 0.87, 0.075, 0.025, 0.040, 0.6, 0.7), (-0.18, 0.895, 0.040, 0.012, 0.022, 0.6, 0.7),
                  (-0.24, 0.905, 0.012, 0.004, 0.006, 0.6, 0.7)],
            tail_mat='paint',
            tail_light=(-0.17, 0.865, 0.07, 0.018),
        ),
        fairing=dict(
            nose_mat='paint',
            # semicarenado corto: termina por encima de los cilindros (el bóxer queda a la vista)
            nose=[(1.545, 0.790, 0.050, 0.020, 0.030, 25, 1.0, 0.8), (1.51, 0.800, 0.110, 0.040, 0.075, 45, 1.05, 0.72),
                  (1.45, 0.815, 0.165, 0.062, 0.120, 55, 1.0, 0.68), (1.38, 0.830, 0.205, 0.078, 0.160, 60, 0.95, 0.66),
                  (1.31, 0.840, 0.225, 0.088, 0.185, 60, 0.88, 0.65), (1.24, 0.848, 0.232, 0.092, 0.200, 60, 0.8, 0.65)],
            screen=dict(y0=1.24, y1=1.49, a_edge=34, lift=[(1.24, 0.110), (1.32, 0.068), (1.42, 0.028), (1.49, 0.004)]),
            screen_bolts=[1.30, 1.40],
            # faros dobles (uno por lado) en sus alojamientos de la nariz
            intake=dict(x=0.058, y=1.500, z=0.790, w=0.036, h=0.030, depth=0.07),
            projectors=[(0.058, 0.790, 0.026)],
            slits=[],
            stay_x=0.05, stay_z=0.80,
            panels=dict(
                SideFairing=dict(top=[(1.30, 0.86), (1.16, 0.86), (1.04, 0.83), (0.96, 0.78)],
                                 bot=[(1.32, 0.66), (1.22, 0.58), (1.10, 0.55), (0.98, 0.58)],
                                 xt=[0.215, 0.215, 0.195, 0.170], xb=[0.212, 0.222, 0.215, 0.190], bulge=0.012, mat='paint',
                                 th=0.003),
                InnerPanel=dict(top=[(1.24, 0.915), (1.16, 0.925), (1.08, 0.915)],
                                bot=[(1.25, 0.79), (1.16, 0.78), (1.08, 0.79)],
                                xt=[0.150, 0.150, 0.140], xb=[0.185, 0.190, 0.180], bulge=0.004, mat='plastic_matte'),
            ),
            vents=[],
            bolts=[(0.218, 1.20, 0.80), (0.222, 1.08, 0.60), (0.205, 1.26, 0.84)],
        ),
        hl=dict(tft_fwd=0.10, tft_dz=0.0),
        rearsets=dict(x=0.170, peg=(0.60, 0.42),
                      plate=[(0.06, 0.07), (-0.02, 0.075), (-0.06, 0.01), (-0.035, -0.035), (0.03, -0.03), (0.08, 0.03)],
                      pillion=(0.28, 0.54, 0.16), pillion_mount=(0.40, 0.70)),
        mirrors=(0.32, 1.25, 0.93),
        mirror_base=(0.212, 1.27, 0.875),
        mirror_ind=False,
    ),

    pal=dict(
        paint=(0.62, 0.135, 0.008), accent=(0.30, 0.31, 0.33), frame=(0.05, 0.052, 0.056), wheel=(0.32, 0.33, 0.35),
        livery='none', swingarm='cast', swingarm_col=(0.48, 0.49, 0.51), subframe=(0.42, 0.43, 0.45),
        fork_outer='alu_black', fork_inner='chrome', clamp='alu_black', bar='alu_black', spoke='alu_black',
        carrier='alu_black', caliper='alu_black', shock_body='alu_black', spring=(0.62, 0.135, 0.008), spring_col=(0.62, 0.135, 0.008),
        sprocket='zinc', chain='steel_dark', seat=(0.012, 0.012, 0.013), decal='decal_gold', headlight_shell='alu_black',
        caliper_col=(0.30, 0.31, 0.33), engine=(0.20, 0.205, 0.215), engine_cover=(0.035, 0.036, 0.040),
    ),
)
