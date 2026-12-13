# Genera las fichas MotoData del juego para el catálogo RXQ a partir de fichas existentes de la misma clase.
import re, sys
sys.path.insert(0, r"C:\3d\blender_motos\RX_QM")
from rxq_catalog import BIKES

DATA = r"C:\3d\3D\data\motorcycles"
DEF = dict(wb=1.36, f_rim=17, f_h=0.063, r_rim=17, r_h=0.072)
SPEC = {
    # id: (ficha base, body_style, precio, motor, alimentación, refrigeración, suspensión, neumáticos, cilindros, tiempos)
    "rx_qm": ("d2t_drag_2t", 9, 5200, "Monocilíndrico 2T 115 cc, admisión por láminas", "Carburador de 28 mm", "Aire",
              "Horquilla invertida / monoamortiguador con basculante de pique", "2.50-17 · 90/80-17, rayos negros", 1, 2),
    "cafe_250": ("sport_300", 7, 6900, "Monocilíndrico 4T SOHC 249 cc", "Carburador con trompeta", "Aire",
                 "Horquilla convencional / doble amortiguador", "90/90-18 · 110/80-18, rayos cromados", 1, 4),
    "scrambler_400": ("v_cumbre_450", 4, 8400, "Monocilíndrico 4T 399 cc", "Carburador con filtro cónico", "Aire",
                      "Horquilla con fuelles / doble amortiguador", "100/90-19 · 130/80-17, tacos", 1, 4),
    "bobber_1200": ("crucero_1200", 3, 16500, "Bicilíndrico en V a 48°, 1202 cc", "Carburador central", "Aire",
                    "Horquilla convencional / doble amortiguador", "130/90-16 · 150/80-16, rayos cromados", 2, 4),
    "enduro_250": ("v_cumbre_450", 6, 9200, "Monocilíndrico 2T 249 cc, admisión por láminas", "Carburador de 38 mm", "Aire",
                   "Horquilla invertida / monoamortiguador progresivo", "80/100-21 · 110/100-18, tacos", 1, 2),
    "naked_600": ("super_600", 0, 11800, "Monocilíndrico 4T de gran cilindrada (estética), 599 cc", "Inyección", "Aire/aceite",
                  "Horquilla invertida / monoamortiguador", "120/70-17 · 180/55-17, aleación", 4, 4),
    "pique_4t_150": ("street_125", 0, 4800, "Monocilíndrico 4T 149 cc preparado para pique", "Carburador con trompeta", "Aire",
                     "Horquilla invertida / monoamortiguador con basculante largo", "2.50-17 · slick 100/80-17", 1, 4),
    "motard_450": ("v_cumbre_450", 2, 9900, "Monocilíndrico 4T DOHC 449 cc", "Inyección", "Líquida",
                   "Horquilla invertida / monoamortiguador", "120/70-17 · 150/60-17, rayos", 1, 4),
    "tracker_500": ("v_cumbre_450", 4, 8900, "Monocilíndrico 4T 499 cc", "Carburador", "Aire",
                    "Horquilla convencional / doble amortiguador", "100/90-19 · 130/80-19, tacos de óvalo", 1, 4),
    "street_125": ("street_125", 0, 2600, "Monocilíndrico 4T 124 cc", "Carburador", "Aire",
                   "Horquilla convencional / doble amortiguador", "2.75-18 · 3.00-18, rayos cromados", 1, 4),
}

TUNE = {"pique_4t_150": (1.3, 195), "cafe_250": (0.80, 215), "enduro_250": (1.0, 180),
        "scrambler_400": (0.86, 250), "bobber_1200": (1.0, 385), "street_125": (1.0, 200), "motard_450": (1.08, 215), "tracker_500": (1.0, 225)}

for bid, e in BIKES.items():
    base, style, price, layout, fuel, cool, susp, tires, cyl, stroke = SPEC[bid]
    c = {**DEF, **e['cfg']}
    txt = open(f"{DATA}\\{base}.tres", encoding="utf-8").read()
    rR = c['r_rim'] * 0.0254 / 2 + c['r_h']
    def sub(key, val):
        global txt
        pat = rf'^{key} = .*$'
        if re.search(pat, txt, flags=re.M):
            txt = re.sub(pat, f'{key} = {val}', txt, count=1, flags=re.M)
        else:
            txt = txt.replace('script = ExtResource("1")', f'script = ExtResource("1")\n{key} = {val}', 1)
    sub("display_name", f'"{e["label"]}"')
    sub("category", f'&"rxq_{bid}"')
    sub("model_path", f'"res://assets/motorcycles/rxq/{bid}.glb"')
    sub("modular", "true")
    sub("paintable", "true")
    sub("body_style", str(style))
    sub("price", str(price))
    sub("displacement_cc", str(e['cc']))
    sub("engine_layout", f'"{layout}"')
    sub("fuel_system", f'"{fuel}"')
    sub("induction", "1" if "Inyecc" in fuel else "0")
    sub("cooling", f'"{cool}"')
    sub("suspension", f'"{susp}"')
    sub("tires", f'"{tires}"')
    sub("wheelbase_m", f"{c['wb']:.3f}")
    sub("wheel_radius_m", f"{rR:.3f}")
    sub("cg_to_rear_m", f"{c['wb'] * 0.45:.3f}")
    sub("sound_cylinders", str(cyl))
    sub("engine_stroke", str(stroke))
    # ajuste por moto: (multiplicador de par, masa moto+piloto en kg)
    tq, mass = TUNE.get(bid, (1.0, None))
    m = re.search(r'^peak_torque_nm = ([\d.]+)', txt, flags=re.M)
    if m and tq != 1.0:
        sub("peak_torque_nm", f"{float(m.group(1)) * tq:.1f}")
    if mass:
        sub("mass_kg", f"{mass:.1f}")
    txt = re.sub(r'^; Ficha.*\n(;.*\n)*', '', txt, flags=re.M)
    txt = txt.replace('[resource]', f'; Ficha RXQ generada por make_tres.py (física basada en {base}.tres). Nombre ficticio.\n[resource]', 1)
    open(f"{DATA}\\rxq_{bid}.tres", "w", encoding="utf-8", newline="\n").write(txt)
    print("ok", bid, base)
