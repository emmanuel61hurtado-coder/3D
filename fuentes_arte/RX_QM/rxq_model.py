# RX Quarter-Mile — modelo procedural de alta fidelidad.
import bpy, bmesh, math, random
from mathutils import Vector as V, Matrix as M
from math import sin, cos, pi, radians as rad
from rxq_lib import *

random.seed(115)

# ------------------------------------------------------------- geometría base
WB = 1.36                       # distancia entre ejes (basculante alargado de pique)
RAKE = rad(26.0)
R_BEAD = 0.216                  # llanta 17"
F_H, F_W = 0.063, 0.066         # 2.50-17
R_H, R_W = 0.072, 0.092         # 90/80-17
FA = V((0, WB, R_BEAD + F_H))   # eje delantero
RA = V((0, 0, R_BEAD + R_H))    # eje trasero
D = V((0, -sin(RAKE), cos(RAKE)))        # eje de horquilla (hacia arriba)
NB = V((0, -cos(RAKE), -sin(RAKE)))      # perpendicular hacia atrás
OFFS = 0.034                             # avance de tijas
FORK_X = 0.083
CHAIN_X = -0.092
PIVOT = V((0, 0.515, 0.352))
SWAP = M(((0, 0, 1, 0), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1)))   # (u,v,w) -> X=w, Y=u, Z=v


def fork_pt(t, x=0.0):
    return FA + D * t + V((x, 0, 0))


def head_pt(t):
    return FA + D * t + NB * OFFS


def build(MAT, root):
    C = {k: new_col("RXQ_" + k, root) for k in
         ("CHASIS", "SUSPENSION", "MOTOR", "ESCAPE", "TRANSMISION", "RUEDAS", "CARROCERIA", "CONTROLES")}
    parts = {}

    def put(name, bm, col, mat, **kw):
        o = obj("RXQ_" + name, bm, C[col], MAT[mat], **kw)
        parts[name] = o
        return o

    # ============================================================== CHASIS
    TUBE = 0.0145
    bm = bmesh.new()
    h0, h1 = head_pt(0.585), head_pt(0.79)
    add_between(bm, h0, h1, 0.0235, 28)                          # pipa de dirección
    bb_a = head_pt(0.70)
    add_sweep(bm, [bb_a + V((0, 0.01, 0)), V((0, 0.80, 0.858)), V((0, 0.655, 0.842))], 0.0165, 18)   # espina
    rail = fillet([(-0.085, 0.655, 0.842), (-0.085, -0.150, 0.812), (0.085, -0.150, 0.812),
                   (0.085, 0.655, 0.842)], 0.055, 8)
    add_sweep(bm, rail, TUBE, 16)                                # rieles del sillín + aro trasero
    add_sweep(bm, [(-0.092, 0.655, 0.842), (0.092, 0.655, 0.842)], 0.0125, 14)   # travesaño delantero
    add_sweep(bm, [(-0.092, 0.42, 0.835), (0.092, 0.42, 0.835)], 0.0125, 14)     # travesaño del amortiguador
    dt_a = head_pt(0.615)
    add_sweep(bm, fillet([dt_a, (0, 1.0, 0.52), (0, 0.982, 0.36)], 0.08, 8), 0.0165, 18)  # tubo bajante
    for s in (-1, 1):
        x = 0.085 * s
        cr = fillet([(0, 0.982, 0.372), (x, 0.972, 0.31), (x, 0.952, 0.225), (x, 0.885, 0.188),
                     (x, 0.615, 0.188), (x, 0.555, 0.235), (x, 0.548, 0.43), (x * 1.0, 0.535, 0.842)], 0.045, 8)
        add_sweep(bm, cr, TUBE, 16)                              # cuna doble + montante trasero
        add_sweep(bm, fillet([(x * 0.95, 0.548, 0.47), (x, 0.30, 0.66), (x, 0.03, 0.815)], 0.06, 6), 0.012, 14)  # diagonal
        # cartelas del pivote
        add_prism(bm, [(0.598, 0.40), (0.47, 0.40), (0.455, 0.352), (0.47, 0.305), (0.56, 0.255), (0.598, 0.27)],
                  0.006, M.Translation((x + 0.006 * s, 0, 0)) @ SWAP, 0.0015)
    # cartelas de la pipa
    for s in (-1, 1):
        g = [(0, 0), (-0.11, -0.01), (-0.05, -0.12)]
    add_between(bm, (-0.092, 0.92, 0.205), (0.092, 0.92, 0.205), 0.011, 12)     # travesaño bajo motor
    put("CHS_Frame_Tubular_001", bm, "CHASIS", "frame")

    # soldaduras TIG en uniones del chasis
    bm = bmesh.new()
    for p, d in [((0, 0.655, 0.842), (0, 1, 0.05)), ((0.085, 0.535, 0.84), (0, 0, 1)), ((-0.085, 0.535, 0.84), (0, 0, 1)),
                 ((0.085, 0.03, 0.815), (0, -1, 0.5)), ((-0.085, 0.03, 0.815), (0, -1, 0.5)),
                 ((0, 0.982, 0.372), (0, 0, 1))]:
        m = frame(p, d)
        add_lathe(bm, [(0.0195 + 0.0012 * sin(k * 2.1), (k - 4) * 0.0012) for k in range(9)], 28, m)
    put("CHS_Welds_TIG_001", bm, "CHASIS", "frame")

    # tornillería de montaje del motor (placas negras)
    bm = bmesh.new()
    for s in (-1, 1):
        x = 0.088 * s
        for y, z in ((0.935, 0.29), (0.64, 0.205), (0.88, 0.205)):
            add_box(bm, (0.005, 0.045, 0.035), M.Translation((x, y, z)), 0.002)
    put("CHS_EngineMounts_001", bm, "CHASIS", "black_powder")
    bm = bmesh.new()
    for s in (-1, 1):
        for y, z in ((0.935, 0.29), (0.64, 0.205), (0.88, 0.205)):
            add_hex(bm, (0.0905 * s, y, z), (s, 0, 0), 0.0055, 0.005)
    add_hex(bm, (0.118, PIVOT.y, PIVOT.z), (1, 0, 0), 0.011, 0.009)
    add_hex(bm, (-0.118, PIVOT.y, PIVOT.z), (-1, 0, 0), 0.011, 0.009)
    add_between(bm, (-0.122, PIVOT.y, PIVOT.z), (0.122, PIVOT.y, PIVOT.z), 0.0065, 12)
    put("CHS_Bolts_Zinc_001", bm, "CHASIS", "zinc")

    # ============================================================== HORQUILLA INVERTIDA
    bm = bmesh.new()
    for s in (-1, 1):
        x = FORK_X * s
        add_lathe(bm, [(0.0005, 0.0), (0.0255, 0.0), (0.0275, 0.006), (0.0275, 0.47), (0.0262, 0.478),
                       (0.0262, 0.52), (0.024, 0.53)], 40, frame(fork_pt(0.33, x), D))    # tubo exterior
        add_lathe(bm, [(0.0298, 0.0), (0.0298, 0.03), (0.0285, 0.034)], 40, frame(fork_pt(0.31, x), D))   # retén
    put("SUS_ForkOuterTubes_Gold_001", bm, "SUSPENSION", "gold")
    bm = bmesh.new()
    for s in (-1, 1):
        x = FORK_X * s
        add_between(bm, fork_pt(0.06, x), fork_pt(0.34, x), 0.0205, 40)          # barra interior
    put("SUS_ForkInnerTubes_DLC_001", bm, "SUSPENSION", "dlc")
    bm = bmesh.new()
    for s in (-1, 1):
        x = FORK_X * s
        m = frame(fork_pt(0.0, x), D, (0, 1, 0))
        add_box(bm, (0.046, 0.052, 0.11), m @ M.Translation((0, 0.0, 0.045)), 0.008, 3)   # pie de horquilla
        add_cyl(bm, 0.023, 0.03, 32, frame(fork_pt(0.105, x), D))
        add_lathe(bm, [(0.008, 0.0), (0.024, 0.0), (0.025, 0.012), (0.019, 0.02), (0.008, 0.024)], 32,
                  frame(fork_pt(0.865, x), D))                                    # tapón
    put("SUS_ForkFeet_Alu_001", bm, "SUSPENSION", "alu_machined")
    bm = bmesh.new()
    for s in (-1, 1):
        x = FORK_X * s
        add_cyl(bm, 0.009, 0.012, 6, frame(fork_pt(0.889, x), D))               # ajuste de precarga
        for k in (-1, 1):
            add_hex(bm, fork_pt(0.0, x) + D * (0.03 + 0.025 * k) + V((0.024 * s, 0, 0)), (s, 0, 0), 0.0045, 0.004, False)
    put("SUS_ForkAdjusters_Gold_001", bm, "SUSPENSION", "gold_bright")

    # tijas CNC
    bm = bmesh.new()
    pts = []
    for s in (-1, 1):
        pts += circle2d(FORK_X * s, 0.0, 0.036, 28)
    pts += circle2d(0.0, -OFFS, 0.034, 28)
    pts += [(0.0, 0.03)]
    outline = hull2d([(round(a, 6), round(b, 6)) for a, b in pts])
    basis = M(((1, 0, 0), (0, -NB.y, -NB.z), (0, D.y, D.z))).transposed()
    # columnas: X, -NB (hacia delante), D
    Bm = M((V((1, 0, 0)), -NB, D)).transposed().to_4x4()
    for t, th in ((0.585, 0.034), (0.79, 0.024)):
        m = Bm.copy()
        m.translation = FA + D * t
        add_prism(bm, outline, th, m, 0.0035, 2)
    put("CHS_TripleClamps_CNC_001", bm, "CHASIS", "alu_black")
    bm = bmesh.new()
    add_hex(bm, head_pt(0.803), D, 0.017, 0.012)
    for t in (0.585, 0.79):
        for s in (-1, 1):
            p = FA + D * t + V((FORK_X * s + 0.034 * s, 0, 0)) + (-NB) * 0.012
            add_hex(bm, p, (s, 0, 0), 0.0042, 0.004, False)
            add_hex(bm, p - (-NB) * 0.024, (s, 0, 0), 0.0042, 0.004, False)
    put("CHS_ClampBolts_Ti_001", bm, "CHASIS", "titanium")

    # ============================================================== SEMIMANILLARES Y MANDOS
    grips = {}
    bm = bmesh.new()
    bmg = bmesh.new()
    for s in (-1, 1):
        x = FORK_X * s
        c = fork_pt(0.735, x)
        add_cyl(bm, 0.033, 0.032, 32, frame(c, D))                               # abrazadera
        d = V((s * cos(rad(12)), -sin(rad(12)), -sin(rad(7)))).normalized()
        a = c + d * 0.03
        b = c + d * 0.215
        add_between(bm, a, b, 0.0112, 20)                                         # barra
        grips[s] = (b, d)
        add_lathe(bmg, [(0.0005, 0.0)] + [(0.0158 + (0.0012 if k % 2 else 0.0), 0.006 + k * 0.0055) for k in range(22)]
                  + [(0.019, 0.128), (0.019, 0.134), (0.0005, 0.135)], 28, frame(c + d * 0.095, d))   # puño
        add_lathe(bm, [(0.0005, 0.0), (0.0145, 0.0), (0.0155, 0.004), (0.0155, 0.02), (0.012, 0.026),
                       (0.0005, 0.027)], 28, frame(c + d * 0.232, d))             # contrapeso
    put("ACC_ClipOns_Alu_001", bm, "CONTROLES", "alu_polish")
    put("ACC_Grips_Rubber_001", bmg, "CONTROLES", "rubber")
    # manetas CNC
    bm = bmesh.new()
    for s in (-1, 1):
        c = fork_pt(0.735, FORK_X * s)
        d = grips[s][1]
        base = c + d * 0.075
        fwd = V((0, cos(rad(8)), -0.18)).normalized()
        path = [base + fwd * 0.03 + d * k * 0.022 + fwd * (0.012 * (k / 7) ** 2) for k in range(8)]
        add_sweep(bm, path, [0.0062 - 0.0003 * k for k in range(8)], 10)
        add_box(bm, (0.03, 0.035, 0.022), frame(base + fwd * 0.012, d, (0, 0, 1)), 0.004)
    put("ACC_Levers_CNC_001", bm, "CONTROLES", "alu_black")
    bm = bmesh.new()
    c = fork_pt(0.735, FORK_X) + grips[1][1] * 0.075 + V((0, 0.01, 0.035))
    add_lathe(bm, [(0.0005, -0.018), (0.016, -0.018), (0.0165, 0.012), (0.017, 0.016), (0.0005, 0.017)], 28,
              frame(c, (0, 0, 1)))                                                 # depósito líquido de freno
    put("ACC_BrakeReservoir_001", bm, "CONTROLES", "alu_machined")
    # cables y latiguillos
    bm = bmesh.new()
    gr = grips[1][0]
    add_sweep(bm, catmull([fork_pt(0.735, FORK_X) + grips[1][1] * 0.07 + V((0, 0.02, 0)),
                           fork_pt(0.60, FORK_X + 0.03) + V((0, 0.06, 0)),
                           fork_pt(0.30, FORK_X + 0.04) + V((0, 0.035, 0)),
                           fork_pt(0.11, FORK_X + 0.035) + V((0, -0.035, 0))], 10), 0.0042, 10)  # latiguillo freno
    add_sweep(bm, catmull([fork_pt(0.735, FORK_X) + grips[1][1] * 0.06,
                           head_pt(0.66) + V((0.06, 0.03, 0.06)), (0.035, 0.74, 0.76),
                           (0.0, 0.705, 0.585)], 10), 0.0034, 10)                  # cable de gas
    add_sweep(bm, catmull([fork_pt(0.735, -FORK_X) + grips[-1][1] * 0.07,
                           head_pt(0.66) + V((-0.07, 0.03, 0.05)), (-0.09, 0.86, 0.64),
                           (-0.112, 0.80, 0.42)], 10), 0.0034, 10)                 # cable de embrague
    put("ACC_Cables_001", bm, "CONTROLES", "black_rubber_soft")

    # ============================================================== RUEDAS
    def wheel(tag, axle, bead_h, sec_w, rim_hw, hub_w, blocks, front):
        R0 = R_BEAD
        loc = axle
        # neumático con dibujo real
        hh = bead_h
        c_r = R0 + 0.42 * hh
        a_r = 0.58 * hh
        phi_end = math.acos((0.006 - 0.42 * hh) / (0.58 * hh))
        prof = []
        phis = []
        NPROF = 44
        for i in range(NPROF + 1):
            ph = -phi_end + 2 * phi_end * i / NPROF
            phis.append(ph)
            prof.append((c_r + a_r * cos(ph), (sec_w / 2) * sin(ph)))
        prof = [(R0 - 0.004, -rim_hw - 0.002)] + prof + [(R0 - 0.004, rim_hw + 0.002)]
        phis = [None] + phis + [None]
        band = rad(64)
        depth = 0.0055

        def tread(a, j, r):
            ph = phis[j]
            if ph is None:
                return r
            u = ph / band
            if abs(u) > 1.0:
                # línea de llanta en flanco
                return r + (0.0009 if 1.32 < abs(u) < 1.38 else 0.0)
            s = a * blocks / (2 * pi)
            g = 0.0
            if front and abs(u) < 0.05:
                g = 1.0
            f = (s - 1.15 * abs(u) + (0.5 if u < 0 else 0.0)) % 1.0
            if 0.12 < abs(u) < 0.93 and f < 0.15:
                g = 1.0
            f2 = (s * 2 + 0.25 - 0.6 * abs(u)) % 1.0
            if 0.55 < abs(u) < 0.98 and f2 < 0.09:
                g = max(g, 0.6)
            return r - depth * g * (1.0 - 0.4 * abs(u))
        bm = bmesh.new()
        add_lathe(bm, prof, 432, frame((0, 0, 0), (1, 0, 0), (0, 0, 1)), rfun=tread)
        put(f"WHL_{tag}Tyre_001", bm, "RUEDAS", "rubber", angle=30, loc=None).location = loc
        # llanta de aluminio
        w = rim_hw
        rp = [(0.2235, -w - 0.002), (0.2248, -w + 0.0008), (0.2222, -w + 0.0042), (0.2165, -w + 0.0048),
              (0.2142, -w + 0.012), (0.2052, -0.009), (0.2052, 0.009), (0.2142, w - 0.012), (0.2165, w - 0.0048),
              (0.2222, w - 0.0042), (0.2248, w - 0.0008), (0.2235, w + 0.002), (0.2195, w + 0.0032),
              (0.2045, w * 0.62), (0.1985, 0.0), (0.2045, -w * 0.62), (0.2195, -w - 0.0032)]
        bm = bmesh.new()
        add_lathe(bm, rp, 160, frame((0, 0, 0), (1, 0, 0), (0, 0, 1)), closed=True)
        put(f"WHL_{tag}Rim_BlackAnod_001", bm, "RUEDAS", "rim_black", angle=40).location = loc
        # buje
        hw = hub_w
        hp = [(0.012, -hw - 0.012), (0.024, -hw - 0.012), (0.026, -hw), (0.066, -hw + 0.002), (0.068, -hw + 0.006),
              (0.066, -hw + 0.01), (0.045, -hw + 0.016), (0.040, -0.3 * hw), (0.042, 0.0), (0.040, 0.3 * hw),
              (0.045, hw - 0.016), (0.066, hw - 0.01), (0.068, hw - 0.006), (0.066, hw - 0.002), (0.026, hw),
              (0.024, hw + 0.012), (0.012, hw + 0.012)]
        bm = bmesh.new()
        add_lathe(bm, hp, 48, frame((0, 0, 0), (1, 0, 0), (0, 0, 1)))
        put(f"WHL_{tag}Hub_001", bm, "RUEDAS", "black_powder", angle=40).location = loc
        # radios cruzados x3 (36) y niples
        bm = bmesh.new()
        bmn = bmesh.new()
        flx = hw - 0.006
        for side in (-1, 1):
            for i in range(18):
                th = 2 * pi * i / 18 + (pi / 18 if side < 0 else 0.0)
                alt = 1 if i % 2 == 0 else -1
                tr = th + alt * rad(60)
                hpnt = V((side * flx, 0.061 * cos(th), 0.061 * sin(th)))
                rpnt = V((side * 0.006, 0.201 * cos(tr), 0.201 * sin(tr)))
                add_between(bm, hpnt, rpnt, 0.0019, 8)
                dirv = (rpnt - hpnt).normalized()
                add_cyl(bmn, 0.0031, 0.012, 8, frame(rpnt - dirv * 0.002, dirv))
                add_cyl(bm, 0.0032, 0.004, 8, frame(hpnt - dirv * 0.002, dirv))   # cabeza del radio
        put(f"WHL_{tag}Spokes_Black_001", bm, "RUEDAS", "spoke_black", angle=60).location = (0, 0, 0)
        parts[f"WHL_{tag}Spokes_Black_001"].data.transform(M.Translation(V(loc) * 0))
        parts[f"WHL_{tag}Spokes_Black_001"].location = loc
        put(f"WHL_{tag}Nipples_001", bmn, "RUEDAS", "alu_polish", angle=60).location = loc
        # eje
        bm = bmesh.new()
        add_between(bm, (-hw - 0.05, 0, 0), (hw + 0.05, 0, 0), 0.0075, 16)
        add_hex(bm, (hw + 0.045 + (0.0 if front else 0.03), 0, 0), (1, 0, 0), 0.0105, 0.009)
        add_lathe(bm, [(0.008, 0), (0.014, 0), (0.0145, 0.004), (0.014, 0.008), (0.008, 0.008)], 24,
                  frame((-hw - 0.045 - (0.0 if front else 0.03), 0, 0), (-1, 0, 0)))
        put(f"WHL_{tag}Axle_001", bm, "RUEDAS", "chrome", angle=40).location = loc

    wheel("Front", FA, F_H, F_W, 0.0205, 0.048, 30, True)
    wheel("Rear", RA, R_H, R_W, 0.0255, 0.058, 34, False)
    # el bmesh de las ruedas está en coordenadas locales alrededor del eje; sus objetos ya están colocados

    # frenos de disco (wave) delantero y trasero
    def disc(tag, axle, x, r_out, holes):
        bm = bmesh.new()
        outline = []
        for i in range(240):
            a = 2 * pi * i / 240
            rr = r_out + 0.0045 * sin(a * 18)
            outline.append((rr * cos(a), rr * sin(a)))
        inner = r_out - 0.032
        add_prism(bm, outline, 0.0045, frame((x, 0, 0), (1, 0, 0), (0, 0, 1)))
        o = put(f"WHL_{tag}Disc_Wave_001", bm, "RUEDAS", "disc_steel", angle=30)
        o.location = axle
        # agujeros mecanizados (booleana) y centro
        cut = bmesh.new()
        for i in range(holes):
            a = 2 * pi * i / holes
            for k, rr in enumerate((r_out - 0.008, r_out - 0.019)):
                aa = a + (pi / holes if k else 0.0)
                add_cyl(cut, 0.0028, 0.02, 12, frame((x, rr * cos(aa), rr * sin(aa)), (1, 0, 0)))
        # vaciado central
        add_cyl(cut, inner, 0.02, 64, frame((x, 0, 0), (1, 0, 0)))
        co = obj(f"RXQ_WHL_{tag}DiscCutter", cut, C["RUEDAS"], None, smooth=False)
        co.location = axle
        co.hide_render = True
        co.hide_viewport = True
        co.display_type = 'WIRE'
        bmod = o.modifiers.new("Holes", 'BOOLEAN')
        bmod.operation = 'DIFFERENCE'
        bmod.object = co
        bmod.solver = 'EXACT'
        # araña (carrier) dorada con flotantes
        bm = bmesh.new()
        sp = []
        for i in range(5):
            a = 2 * pi * i / 5
            for b_ in (-0.16, 0.16):
                sp.append((inner * 1.02 * cos(a + b_), inner * 1.02 * sin(a + b_)))
        sp = hull2d([(round(p[0], 6), round(p[1], 6)) for p in sp + circle2d(0, 0, 0.045, 30)])
        add_prism(bm, sp, 0.006, frame((x + 0.004 * (1 if x > 0 else -1), 0, 0), (1, 0, 0), (0, 0, 1)), 0.0015)
        for i in range(10):
            a = 2 * pi * i / 10 + pi / 10
            add_cyl(bm, 0.0045, 0.009, 12, frame((x, inner * 1.02 * cos(a), inner * 1.02 * sin(a)), (1, 0, 0)))
        put(f"WHL_{tag}DiscCarrier_Gold_001", bm, "RUEDAS", "gold", angle=30).location = axle
    disc("Front", FA, 0.051, 0.110, 18)
    disc("Rear", RA, 0.066, 0.092, 14)

    # pinzas de freno
    bm = bmesh.new()
    # delantera: radial 4 pistones, detrás de la barra derecha
    a = rad(205)
    cpos = FA + V((0.058, 0.098 * cos(a) * -1 * -1, 0.098 * sin(a)))
    cpos = FA + V((0.051, -0.098 * cos(rad(28)), 0.098 * sin(rad(28))))
    tang = V((0, -sin(rad(28)), -cos(rad(28))))
    m = frame(cpos, tang, (1, 0, 0))
    add_box(bm, (0.040, 0.035, 0.09), m, 0.009, 3)
    add_box(bm, (0.012, 0.03, 0.05), m @ M.Translation((0.01, 0.03, 0.0)), 0.004)
    # trasera: axial bajo el basculante
    cpos2 = RA + V((0.066, 0.075 * cos(rad(-150)) * -1, 0.075 * sin(rad(-150))))
    cpos2 = RA + V((0.066, 0.066, -0.040))
    m2 = frame(cpos2, (0, 0.5, -0.86), (1, 0, 0))
    add_box(bm, (0.04, 0.03, 0.062), m2, 0.007, 3)
    put("WHL_Calipers_Red_001", bm, "RUEDAS", "caliper_red", angle=35)
    bm = bmesh.new()
    add_box(bm, (0.006, 0.12, 0.025), frame(RA + V((0.08, 0.06, -0.02)), (0, 1, -0.25), (1, 0, 0)), 0.003)   # brazo de reacción
    for p in (cpos + V((0.02, 0, 0)), cpos2 + V((0.018, 0, 0))):
        add_hex(bm, p, (1, 0, 0), 0.0045, 0.004, False)
    put("WHL_CaliperHardware_001", bm, "RUEDAS", "alu_machined")

    # ============================================================== TRANSMISIÓN
    def sprocket(N, pitch, thick, center, x, holes):
        Rp = pitch / (2 * sin(pi / N))
        outline = []
        S = 10
        for i in range(N * S):
            a = 2 * pi * i / (N * S)
            ph = (i % S) / S
            tooth = max(0.0, cos(pi * (ph - 0.5) * 1.15)) ** 0.7
            rr = Rp - 0.0042 + 0.0082 * tooth
            outline.append((rr * cos(a), rr * sin(a)))
        bm = bmesh.new()
        add_prism(bm, outline, thick, frame((x, 0, 0), (1, 0, 0), (0, 0, 1)), 0.0008, 1)
        return bm, Rp
    bm, RpR = sprocket(42, 0.0127, 0.0065, RA, CHAIN_X, 6)
    o = put("TRN_RearSprocket_42T_001", bm, "TRANSMISION", "alu_machined", angle=25)
    o.location = RA
    cut = bmesh.new()
    for i in range(6):
        a = 2 * pi * i / 6
        add_cyl(cut, 0.0205, 0.03, 32, frame((CHAIN_X, 0.058 * cos(a), 0.058 * sin(a)), (1, 0, 0)))
    add_cyl(cut, 0.026, 0.03, 32, frame((CHAIN_X, 0, 0), (1, 0, 0)))
    co = obj("RXQ_TRN_SprocketCutter", cut, C["TRANSMISION"], None, smooth=False)
    co.location = RA
    co.hide_render = co.hide_viewport = True
    bmod = o.modifiers.new("Lightening", 'BOOLEAN')
    bmod.operation = 'DIFFERENCE'
    bmod.object = co
    bmod.solver = 'EXACT'
    bm = bmesh.new()
    for i in range(6):
        a = 2 * pi * i / 6 + pi / 6
        add_hex(bm, (CHAIN_X - 0.0035, 0.033 * cos(a), 0.033 * sin(a)), (-1, 0, 0), 0.0055, 0.005)
    add_lathe(bm, [(0.022, 0.0), (0.05, 0.0), (0.05, 0.012), (0.022, 0.012)], 48,
              frame((CHAIN_X + 0.0035, 0, 0), (1, 0, 0)), closed=True)            # porta-catalina
    put("TRN_SprocketCarrier_001", bm, "TRANSMISION", "alu_black").location = RA
    parts["TRN_SprocketCarrier_001"].data.transform(M.Translation((0, 0, 0)))
    FS = V((CHAIN_X, 0.695, 0.300))
    bm, RpF = sprocket(14, 0.0127, 0.0075, FS, CHAIN_X, 0)
    put("TRN_FrontSprocket_14T_001", bm, "TRANSMISION", "steel_dark", angle=25).location = (0, FS.y, FS.z)

    # cadena 428 dorada (eslabones reales sobre la trayectoria tangente)
    c1 = V((RA.y, RA.z))
    c2 = V((FS.y, FS.z))
    r1, r2 = RpR, RpF
    dvec = c2 - c1
    dist = dvec.length
    u = dvec / dist
    perp = V((-u.y, u.x))
    sb = (r1 - r2) / dist
    cb = math.sqrt(1 - sb * sb)
    n_up = sb * u + cb * perp
    n_lo = sb * u - cb * perp
    def ang(v):
        return math.atan2(v.y, v.x)
    path = []
    def arc(cen, r, a0, a1, steps):
        for k in range(steps + 1):
            a = a0 + (a1 - a0) * k / steps
            path.append(cen + r * V((cos(a), sin(a))))
    # tramo superior: catalina -> piñón; arco del piñón (por delante); tramo inferior; arco de la catalina (por detrás)
    a_up, a_lo = ang(n_up), ang(n_lo)
    path.append(c1 + r1 * n_up)
    arc(c2, r2, a_up, a_lo if a_lo < a_up else a_lo - 2 * pi, 40)      # por delante del piñón
    path.append(c1 + r1 * n_lo)
    arc(c1, r1, a_lo, a_up - 2 * pi if a_up > a_lo else a_up, 120)       # por detrás de la catalina
    path.pop()                                                          # cierra en el punto inicial
    # remuestreo por paso
    seglen = [(path[i + 1] - path[i]).length for i in range(len(path) - 1)]
    L = sum(seglen)
    NL = int(round(L / 0.0127))
    if NL % 2:
        NL += 1
    step = L / NL
    def at(sv):
        acc = 0.0
        for i, sl in enumerate(seglen):
            if acc + sl >= sv:
                t = (sv - acc) / sl if sl > 0 else 0
                return path[i].lerp(path[i + 1], t)
            acc += sl
        return path[-1]
    pins = [at(k * step) for k in range(NL)]
    bmp = bmesh.new()
    bmr = bmesh.new()
    stad = []
    for k in range(10):
        a = pi / 2 + pi * k / 9
        stad.append((-0.00635 + 0.0052 * cos(a), 0.0052 * sin(a)))
    for k in range(10):
        a = -pi / 2 + pi * k / 9
        stad.append((0.00635 + 0.0052 * cos(a), 0.0052 * sin(a)))
    for k in range(NL):
        p0, p1 = pins[k], pins[(k + 1) % NL]
        mid = (p0 + p1) / 2
        dv = (p1 - p0).normalized()
        off = 0.0047 if k % 2 == 0 else 0.0033
        for sd in (-1, 1):
            m = M(((0, 0, 1, CHAIN_X + sd * off), (dv.x, -dv.y, 0, mid.x), (dv.y, dv.x, 0, mid.y), (0, 0, 0, 1)))
            add_prism(bmp, stad, 0.0013, m)
        add_cyl(bmr, 0.0039, 0.0062, 10, frame((CHAIN_X, p0.x, p0.y), (1, 0, 0)))
        add_cyl(bmr, 0.0019, 0.0118, 8, frame((CHAIN_X, p0.x, p0.y), (1, 0, 0)))
    put("TRN_Chain_428_Gold_001", bmp, "TRANSMISION", "chain_gold", angle=50)
    put("TRN_ChainRollers_001", bmr, "TRANSMISION", "steel_dark", angle=50)

    # ============================================================== BASCULANTE
    bm = bmesh.new()
    for s in (-1, 1):
        x = 0.116 * s
        a = V((x, PIVOT.y - 0.01, PIVOT.z))
        b = V((x, -0.045, RA.z - 0.002))
        add_box(bm, (0.024, 0.052, (a - b).length), frame((a + b) / 2, (b - a), (1, 0, 0)), 0.0065, 3)
        add_cyl(bm, 0.019, 0.034, 32, frame(a, (1, 0, 0)))                         # buje del pivote
        # cercha superior para el monoamortiguador
        add_sweep(bm, [(x, 0.06, RA.z + 0.03), (x * 0.62, 0.2, 0.445), (0, 0.27, 0.472)], 0.011, 14)
        add_sweep(bm, [(x, 0.44, 0.355), (x * 0.4, 0.33, 0.455), (0, 0.275, 0.474)], 0.011, 14)
    add_sweep(bm, [(-0.116, 0.43, 0.345), (0.116, 0.43, 0.345)], 0.0135, 16)            # travesaño
    add_box(bm, (0.04, 0.03, 0.022), frame((0, 0.27, 0.476), (0, 0, 1)), 0.004)         # oreja del amortiguador
    put("CHS_Swingarm_Drag_001", bm, "CHASIS", "frame")
    bm = bmesh.new()
    for s in (-1, 1):
        x = 0.116 * s
        add_box(bm, (0.026, 0.034, 0.054), M.Translation((x, -0.058, RA.z)), 0.004)    # tensores
        add_between(bm, (x, -0.075, RA.z), (x, -0.105, RA.z), 0.0042, 6)
        add_hex(bm, (x, -0.105, RA.z), (0, -1, 0), 0.0055, 0.005, False)
    put("CHS_ChainAdjusters_001", bm, "CHASIS", "alu_polish")
    bm = bmesh.new()
    add_box(bm, (0.008, 0.20, 0.018), M.Translation((-0.104, 0.36, 0.328)) @ M.Rotation(math.atan2(0.06, 0.5), 4, 'X'), 0.003)
    put("CHS_ChainSlider_001", bm, "CHASIS", "black_plastic")

    # ============================================================== MONOAMORTIGUADOR
    Lw = V((0, 0.27, 0.485))
    Uw = V((0, 0.42, 0.79))
    ax = (Uw - Lw).normalized()
    Ls = (Uw - Lw).length
    bm = bmesh.new()
    add_cyl(bm, 0.0105, 0.03, 24, frame(Lw, (1, 0, 0)))                              # ojo inferior
    add_cyl(bm, 0.0105, 0.03, 24, frame(Uw, (1, 0, 0)))
    add_lathe(bm, [(0.0005, 0.0), (0.0215, 0.0), (0.0225, 0.01), (0.0225, 0.165), (0.026, 0.17), (0.026, 0.19),
                   (0.0005, 0.192)], 40, frame(Uw - ax * 0.205, ax))                  # cuerpo
    add_between(bm, Uw + V((0.032, 0, 0)) - ax * 0.17, Uw + V((0.032, 0, 0)) - ax * 0.05, 0.017, 32)  # depósito
    add_between(bm, Uw - ax * 0.03, Uw + V((0.032, 0, 0)) - ax * 0.05, 0.006, 12)
    put("SUS_RearShock_Body_Gold_001", bm, "SUSPENSION", "gold")
    bm = bmesh.new()
    add_between(bm, Lw + ax * 0.012, Uw - ax * 0.2, 0.0075, 20)                         # vástago
    put("SUS_RearShock_Shaft_001", bm, "SUSPENSION", "chrome")
    bm = bmesh.new()
    add_lathe(bm, [(0.012, 0), (0.034, 0), (0.034, 0.008), (0.012, 0.01)], 40, frame(Lw + ax * 0.03, ax), closed=True)
    add_lathe(bm, [(0.022, 0), (0.035, 0), (0.035, 0.012), (0.022, 0.012)], 40, frame(Uw - ax * 0.12, ax), closed=True)
    put("SUS_RearShock_Perches_001", bm, "SUSPENSION", "alu_black")
    bm = bmesh.new()
    add_helix(bm, Lw + ax * 0.04, Uw - ax * 0.12, 0.0285, 0.0058, 7.5, 10, 30)
    put("SUS_RearShock_Spring_Red_001", bm, "SUSPENSION", "spring_red", angle=60)
    bm = bmesh.new()
    for p in (Lw, Uw):
        add_between(bm, p - V((0.03, 0, 0)), p + V((0.03, 0, 0)), 0.005, 10)
        add_hex(bm, p + V((0.03, 0, 0)), (1, 0, 0), 0.0065, 0.006)
    add_box(bm, (0.05, 0.035, 0.028), M.Translation(Uw + V((0, 0.005, 0.02))), 0.004)
    put("SUS_RearShock_Mounts_001", bm, "SUSPENSION", "zinc")

    # ============================================================== MOTOR 2T
    case_prof = [(0.600, 0.300), (0.618, 0.240), (0.672, 0.212), (0.880, 0.212), (0.938, 0.240), (0.957, 0.320),
                 (0.932, 0.418), (0.872, 0.458), (0.780, 0.470), (0.682, 0.442), (0.622, 0.385)]
    bm = bmesh.new()
    swap = SWAP
    add_prism(bm, case_prof, 0.150, swap, 0.016, 4)
    # nervios de fundición
    for y0, z0, y1, z1 in ((0.70, 0.225, 0.66, 0.40), (0.86, 0.225, 0.92, 0.38)):
        for s in (-1, 1):
            add_between(bm, (0.075 * s, y0, z0), (0.075 * s, y1, z1), 0.0045, 8)
    put("ENG_Crankcase_Cast_001", bm, "MOTOR", "alu_cast", angle=40)
    # tapa de embrague derecha (pulida) y tapa de estator izquierda
    bm = bmesh.new()
    clutch = ellipse2d(0.80, 0.325, 0.128, 0.104, 48)
    add_prism(bm, clutch, 0.030, M.Translation((0.090, 0, 0)) @ swap, 0.013, 5)
    add_prism(bm, ellipse2d(0.80, 0.325, 0.07, 0.058, 40), 0.012, M.Translation((0.110, 0, 0)) @ swap, 0.005, 3)
    add_prism(bm, circle2d(0.69, 0.42, 0.028, 28), 0.018, M.Translation((0.088, 0, 0)) @ swap, 0.005, 3)   # bomba de aceite
    add_prism(bm, circle2d(0.84, 0.345, 0.074, 48), 0.026, M.Translation((-0.088, 0, 0)) @ swap, 0.012, 5)  # estator
    add_prism(bm, circle2d(0.84, 0.345, 0.042, 40), 0.008, M.Translation((-0.104, 0, 0)) @ swap, 0.003, 2)
    put("ENG_SideCovers_Polished_001", bm, "MOTOR", "alu_polish", angle=40)
    bm = bmesh.new()
    for i in range(12):
        a = 2 * pi * i / 12
        add_hex(bm, (0.105, 0.80 + 0.117 * cos(a), 0.325 + 0.094 * sin(a)), (1, 0, 0), 0.0045, 0.0045)
    for i in range(8):
        a = 2 * pi * i / 8 + 0.2
        add_hex(bm, (-0.101, 0.84 + 0.064 * cos(a), 0.345 + 0.064 * sin(a)), (-1, 0, 0), 0.0045, 0.0045)
    for i in range(3):
        a = 2 * pi * i / 3
        add_hex(bm, (0.097, 0.69 + 0.02 * cos(a), 0.42 + 0.02 * sin(a)), (1, 0, 0), 0.003, 0.003, False)
    put("ENG_CaseBolts_Allen_001", bm, "MOTOR", "zinc")
    # cilindro de aletas afiladas, inclinado 15° hacia delante
    tilt = rad(15)
    CA = V((0, sin(tilt), cos(tilt)))
    CF = V((0, cos(tilt), -sin(tilt)))
    CB = V((0, 0.815, 0.462))
    Mc = M((V((1, 0, 0)), CF, CA)).transposed().to_4x4()
    Mc.translation = CB
    bm = bmesh.new()
    add_cyl(bm, 0.036, 0.15, 40, Mc @ M.Translation((0, 0, 0.075)))
    for k in range(10):
        h = 0.010 + k * 0.0138
        sz = 0.178 - 0.0018 * k
        sd = 0.158 - 0.0018 * k
        add_box(bm, (sz, sd, 0.0034), Mc @ M.Translation((0, 0.004, h)), 0.0016, 1)
    put("ENG_Cylinder_Finned_001", bm, "MOTOR", "alu_cast_fins", angle=30)
    bm = bmesh.new()
    for k in range(6):                                                                 # culata radial
        h = 0.150 + k * 0.0125
        sz = 0.182 - 0.014 * max(0, k - 3)
        add_box(bm, (sz, sz * 0.92, 0.0036), Mc @ M.Translation((0, 0.004, h)), 0.0035, 2)
    add_cyl(bm, 0.04, 0.07, 40, Mc @ M.Translation((0, 0.0, 0.183)), r2=0.034)
    put("ENG_CylinderHead_Finned_001", bm, "MOTOR", "alu_cast_fins", angle=30)
    bm = bmesh.new()
    for i in range(4):
        a = pi / 4 + i * pi / 2
        p = Mc @ V((0.058 * cos(a), 0.058 * sin(a) + 0.004, 0.226))
        add_hex(bm, p, CA, 0.0062, 0.008)
        add_cyl(bm, 0.0035, 0.012, 8, frame(p + CA * 0.012, CA))
    put("ENG_HeadNuts_001", bm, "MOTOR", "chrome")
    bm = bmesh.new()
    plug = Mc @ V((0, -0.01, 0.222))
    pd = (CA - CF * 0.5).normalized()
    add_hex(bm, plug, pd, 0.0085, 0.012, False)
    add_cyl(bm, 0.0058, 0.03, 16, frame(plug + pd * 0.027, pd))
    put("ENG_SparkPlug_001", bm, "MOTOR", "ceramic")
    bm = bmesh.new()
    add_lathe(bm, [(0.0005, 0), (0.011, 0.0), (0.012, 0.008), (0.009, 0.04), (0.0065, 0.045)], 20,
              frame(plug + pd * 0.035, pd))                                             # capuchón
    add_sweep(bm, catmull([plug + pd * 0.08, plug + pd * 0.11 + V((0.03, -0.04, 0.02)), V((0.05, 0.68, 0.74)),
                           V((0.02, 0.565, 0.80))], 10), 0.0045, 10)                    # cable de bujía rojo
    put("ENG_SparkPlugWire_Red_001", bm, "MOTOR", "silicone_red")
    bm = bmesh.new()
    add_box(bm, (0.05, 0.075, 0.032), M.Translation((0.0, 0.52, 0.80)), 0.006, 2)      # bobina CDI
    put("ENG_IgnitionCoil_001", bm, "MOTOR", "black_plastic")

    # admisión: láminas, carburador de corredera y filtro cónico rojo
    rear_port = CB - CF * 0.048 + CA * 0.035
    bm = bmesh.new()
    add_between(bm, rear_port + CF * 0.01, rear_port - CF * 0.045 + V((0, 0, 0.012)), 0.027, 28)   # manguito
    add_box(bm, (0.07, 0.016, 0.07), frame(rear_port + CF * 0.008, -CF, (1, 0, 0)), 0.004)
    put("ENG_IntakeBoot_Rubber_001", bm, "MOTOR", "rubber_boot")
    carb_c = V((0, 0.712, 0.517))
    cd = V((0, -1, 0.02)).normalized()
    bm = bmesh.new()
    add_cyl(bm, 0.025, 0.072, 32, frame(carb_c, cd))
    add_lathe(bm, [(0.0005, 0.0), (0.024, 0.0), (0.025, 0.05), (0.022, 0.056), (0.0005, 0.058)], 32,
              frame(carb_c + V((0, 0.0, 0.014)), (0, 0, 1)))                           # torre de la corredera
    add_box(bm, (0.046, 0.044, 0.036), M.Translation(carb_c + V((0, 0, -0.04))), 0.007, 2)   # cuba
    add_between(bm, carb_c + V((-0.026, 0.0, -0.01)), carb_c + V((-0.045, 0.006, -0.01)), 0.004, 8)   # estárter
    add_lathe(bm, [(0.025, 0.0), (0.03, 0.002), (0.031, 0.012), (0.026, 0.014)], 32, frame(carb_c - cd * 0.036, cd), closed=True)
    put("ENG_Carburetor_28mm_001", bm, "MOTOR", "alu_machined")
    bm = bmesh.new()
    add_hex(bm, carb_c + V((0, 0, 0.074)), (0, 0, 1), 0.007, 0.007, False)
    add_between(bm, carb_c + V((0.024, 0, -0.03)), carb_c + V((0.034, 0, -0.03)), 0.004, 6)
    put("ENG_CarbHardware_001", bm, "MOTOR", "brass")
    # filtro cónico plisado
    f0 = carb_c + cd * 0.046
    fd = V((0, -0.97, 0.12)).normalized()
    prof = [(0.03, 0.0), (0.034, 0.003), (0.034, 0.012)] + [(0.054 - 0.012 * (k / 10), 0.014 + k * 0.0085) for k in range(11)] \
           + [(0.044, 0.103), (0.044, 0.108), (0.0005, 0.11)]
    pleat = lambda a, j, r: r + (0.0028 * (0.5 + 0.5 * cos(a * 48)) if 3 <= j <= 13 else 0.0)
    bm = bmesh.new()
    add_lathe(bm, prof[3:14], 192, frame(f0, fd), rfun=pleat)
    put("ENG_AirFilter_Cone_Red_001", bm, "MOTOR", "filter_red", angle=60)
    bm = bmesh.new()
    add_lathe(bm, prof[:4], 64, frame(f0, fd))
    add_lathe(bm, prof[13:], 64, frame(f0, fd))
    add_lathe(bm, [(0.0005, 0.0), (0.016, 0.0), (0.012, 0.006), (0.0005, 0.007)], 32, frame(f0 + fd * 0.11, fd))
    put("ENG_AirFilter_Caps_001", bm, "MOTOR", "chrome")
    bm = bmesh.new()
    add_lathe(bm, [(0.0335, 0.0), (0.0365, 0.0), (0.0365, 0.009), (0.0335, 0.009)], 48, frame(f0 - fd * 0.004, fd), closed=True)
    add_box(bm, (0.008, 0.012, 0.012), M.Translation(f0 + V((0.036, -0.004, 0.0))), 0.001)
    put("ENG_HoseClamp_001", bm, "MOTOR", "zinc")
    # palanca de arranque y pedal de cambios
    bm = bmesh.new()
    add_sweep(bm, catmull([(0.125, 0.745, 0.385), (0.135, 0.68, 0.40), (0.145, 0.56, 0.43), (0.145, 0.53, 0.435)], 8),
              [0.007] * 25, 10)
    add_between(bm, (0.145, 0.535, 0.432), (0.175, 0.535, 0.432), 0.0075, 14)
    put("ENG_KickStarter_001", bm, "MOTOR", "alu_polish")

    # ============================================================== PIPETA DE EXPANSIÓN
    port = CB + CF * 0.046 + CA * 0.055
    ctrl = [port, port + CF * 0.035 + V((0, 0, -0.006)), V((0.008, 0.952, 0.46)), V((0.018, 1.012, 0.385)),
            V((0.032, 1.028, 0.295)), V((0.048, 1.012, 0.198)), V((0.064, 0.952, 0.122)), V((0.083, 0.845, 0.094)),
            V((0.103, 0.700, 0.094)), V((0.125, 0.555, 0.108)), V((0.146, 0.432, 0.148)), V((0.163, 0.330, 0.200)),
            V((0.176, 0.250, 0.245)), V((0.184, 0.200, 0.270))]
    crad = [0.0185, 0.0192, 0.0215, 0.0255, 0.031, 0.039, 0.047, 0.055, 0.059, 0.056, 0.045, 0.030, 0.0165, 0.0155]
    path = catmull(ctrl, 10)
    rr = catmull_scalar(crad, 10)
    bm = bmesh.new()
    rings = add_sweep(bm, path, rr, 40, cap=False)
    # tramos cónicos soldados: ligeras facetas en cada unión
    put("EXH_ExpansionChamber_TIG_001", bm, "ESCAPE", "heat_pipe", angle=70)
    me = parts["EXH_ExpansionChamber_TIG_001"].data
    heat = me.attributes.new("heat", 'FLOAT', 'POINT')
    total = len(path)
    for i, v in enumerate(me.vertices):
        k = i // 40 if i < total * 40 else total - 1
        t = k / (total - 1)
        # más calor en el codo inicial, enfriamiento hacia el cono de salida
        hv = math.exp(-((t - 0.16) / 0.15) ** 2) * 1.0 + 0.45 * math.exp(-((t - 0.40) / 0.12) ** 2)
        heat.data[i].value = min(1.0, hv)
    # cordones de soldadura TIG en cada unión de cono
    bmw = bmesh.new()
    for k in range(4, len(path) - 4, 7):
        p = path[k]
        dvv = (path[k + 1] - path[k - 1]).normalized()
        r0 = rr[k]
        prof_w = [(r0 + 0.0002 + 0.0011 * math.sqrt(max(0.0, 1 - ((j - 4) / 4) ** 2)), (j - 4) * 0.00085) for j in range(9)]
        add_lathe(bmw, prof_w, 64, frame(p, dvv),
                  rfun=lambda a, j, r: r + 0.00035 * (0.5 + 0.5 * sin(a * 140)))
    put("EXH_Welds_TIG_001", bmw, "ESCAPE", "weld", angle=80)
    # brida y muelles
    bm = bmesh.new()
    add_cyl(bm, 0.03, 0.012, 32, frame(port, CF))
    for s in (-1, 1):
        a = port + V((0.03 * s, 0, 0))
        b = path[14] + V((0.028 * s, 0, 0))
        add_helix(bm, a, b, 0.0042, 0.0011, 9, 6, 14, False)
    put("EXH_Flange_Springs_001", bm, "ESCAPE", "chrome")
    # silenciador con remaches y emblema
    s0 = V((0.186, 0.205, 0.272))
    s1 = V((0.198, -0.165, 0.332))
    sd = (s1 - s0).normalized()
    Lsil = (s1 - s0).length
    bm = bmesh.new()
    add_lathe(bm, [(0.016, -0.004), (0.020, 0.0), (0.0385, 0.055), (0.0395, 0.06), (0.0395, Lsil - 0.035),
                   (0.0385, Lsil - 0.03), (0.0395, Lsil - 0.026), (0.036, Lsil - 0.008), (0.022, Lsil),
                   (0.019, Lsil + 0.012), (0.0175, Lsil + 0.012)], 64, frame(s0, sd))
    put("EXH_Silencer_Ti_001", bm, "ESCAPE", "titanium_brushed", angle=40)
    bm = bmesh.new()
    for ring_t in (0.064, Lsil - 0.032):
        for i in range(14):
            a = 2 * pi * i / 14
            n_ = M.Rotation(a, 3, sd) @ sd.orthogonal().normalized()
            p = s0 + sd * ring_t + n_ * 0.0398
            add_lathe(bm, [(0.0005, 0.0), (0.0022, 0.0), (0.0019, 0.0011), (0.0005, 0.0015)], 10, frame(p, n_))
    put("EXH_SilencerRivets_001", bm, "ESCAPE", "alu_polish")
    bm = bmesh.new()
    sidev = V((1, 0, 0))
    up_s = sd.cross(sidev).normalized()
    pc = s0 + sd * (Lsil * 0.52) + sidev * 0.0405
    Mp = M((sd, -up_s, sidev)).transposed().to_4x4()
    Mp.translation = pc
    add_prism(bm, [(0.04 * cos(2 * pi * i / 40), 0.013 * sin(2 * pi * i / 40)) for i in range(40)], 0.0012, Mp, 0.0005, 1)
    put("EXH_SilencerBadge_001", bm, "ESCAPE", "badge_black")
    parts["_badge_frame"] = Mp
    bm = bmesh.new()
    sa_, sb_ = s0 + sd * 0.24 + V((-0.02, 0, 0.035)), V((0.092, -0.07, 0.80))
    add_box(bm, (0.022, 0.006, (sb_ - sa_).length), frame((sa_ + sb_) / 2, sb_ - sa_, (0, 1, 0)), 0.002)   # soporte
    add_lathe(bm, [(0.0405, 0.0), (0.0425, 0.0), (0.0425, 0.02), (0.0405, 0.02)], 48, frame(s0 + sd * 0.24, sd), closed=True)
    put("EXH_SilencerBracket_001", bm, "ESCAPE", "alu_black")

    # ============================================================== TANQUE RX
    T0, T1 = 0.600, 1.050
    NS, NA = 36, 48
    ts = [i / (NS - 1) for i in range(NS)]
    def backbone_z(y):
        return 0.842 + (y - 0.655) / (0.97 - 0.655) * (0.893 - 0.842)
    top_k = catmull_scalar([0.915, 0.972, 1.010, 1.022, 1.010, 0.975], 10)
    wid_k = catmull_scalar([0.085, 0.122, 0.142, 0.146, 0.130, 0.090], 10)
    def sample(arr, t):
        f = t * (len(arr) - 1)
        i = min(int(f), len(arr) - 2)
        return arr[i] + (arr[i + 1] - arr[i]) * (f - i)
    bm = bmesh.new()
    rings = []
    for t in ts:
        y = T0 + (T1 - T0) * t
        zb = backbone_z(y) - 0.062
        zt = sample(top_k, t)
        w = sample(wid_k, t)
        endf = 1.0
        if t > 0.86:
            endf = max(0.1, math.sqrt(max(0.0, 1 - ((t - 0.86) / 0.14) ** 2)))
        if t < 0.04:
            endf = 0.55 + 0.45 * (t / 0.04)
        zc = (zt + zb) / 2
        hz = (zt - zb) / 2
        ring = []
        for k in range(NA):
            a = 2 * pi * k / NA - pi / 2
            ca, sa = cos(a), sin(a)
            ex = 2 / 2.6
            x = w * endf * math.copysign(abs(ca) ** ex, ca)
            z = zc + hz * (endf ** 0.6) * math.copysign(abs(sa) ** (2 / 3.0 if sa > 0 else 2 / 6.0), sa)
            if sa < -0.35 and abs(x) < 0.05:     # túnel de la espina
                z += 0.058 * (1 - (abs(x) / 0.05) ** 2)
            ring.append(bm.verts.new((x, y, z)))
        rings.append(ring)
    for i in range(NS - 1):
        for k in range(NA):
            k2 = (k + 1) % NA
            bm.faces.new((rings[i][k], rings[i + 1][k], rings[i + 1][k2], rings[i][k2]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    tank = put("BDY_Tank_RX_001", bm, "CARROCERIA", "tank_livery", subsurf=2)
    bm = bmesh.new()
    cap_p = V((0, 0.865, sample(top_k, (0.865 - T0) / (T1 - T0)) + 0.002))
    add_lathe(bm, [(0.0005, 0.0), (0.037, 0.0), (0.038, 0.006), (0.033, 0.012), (0.012, 0.014), (0.0005, 0.0145)], 48,
              frame(cap_p, (0, -0.15, 1)))
    add_box(bm, (0.012, 0.03, 0.008), M.Translation(cap_p + V((0, 0.038, 0.004))), 0.002)
    put("BDY_FuelCap_Chrome_001", bm, "CARROCERIA", "chrome")
    # rodilleras de goma
    bm = bmesh.new()
    for s in (-1, 1):
        t = 0.28
        y = T0 + (T1 - T0) * t
        w = sample(wid_k, t) * 1.0
        zc = (sample(top_k, t) + backbone_z(y)) / 2
        n_ = V((s, 0, 0.12)).normalized()
        Mk = M((V((0, 1, 0)), n_.cross(V((0, 1, 0))) * s, n_)).transposed().to_4x4()
        Mk = frame(V((s * (w - 0.006), y, zc + 0.004)), n_, (0, 1, 0))
        add_prism(bm, ellipse2d(0, 0, 0.055, 0.032, 40), 0.006, Mk, 0.002, 2)
    put("BDY_KneePads_Rubber_001", bm, "CARROCERIA", "rubber")
    for o_ in ():
        pass
    # rotulación (texto en relieve sobre el tanque)
    for s in (-1, 1):
        cu = bpy.data.curves.new(f"RXQ_TankLetter_{'R' if s > 0 else 'L'}", 'FONT')
        cu.body = "RX 115"
        cu.size = 0.040
        cu.extrude = 0.0006
        cu.shear = 0.25
        cu.align_x = 'CENTER'
        cu.align_y = 'CENTER'
        cu.space_character = 1.05
        to = bpy.data.objects.new(f"RXQ_BDY_TankLetter_{'R' if s > 0 else 'L'}_001", cu)
        C["CARROCERIA"].objects.link(to)
        t = 0.56
        y = T0 + (T1 - T0) * t
        w = sample(wid_k, t)
        to.location = (s * (w + 0.004), y + 0.0, (sample(top_k, t) + backbone_z(y)) / 2 + 0.012)
        to.rotation_euler = (rad(90), 0, rad(90) if s > 0 else rad(-90))
        to.data.materials.append(MAT["decal_gold"])
        sw = to.modifiers.new("ShrinkToTank", 'SHRINKWRAP')
        sw.target = tank
        sw.wrap_method = 'NEAREST_SURFACEPOINT'
        sw.offset = 0.0004
        parts[to.name] = to

    # ============================================================== SILLÍN DRAG
    S0, S1 = -0.178, 0.612
    NS2, NA2 = 40, 44
    bm = bmesh.new()
    rings = []
    for i in range(NS2):
        t = i / (NS2 - 1)
        y = S0 + (S1 - S0) * t
        zb = 0.828 + 0.0
        zt = 0.893 - 0.006 * t + 0.008 * math.exp(-((t - 0.04) / 0.05) ** 2)
        w = 0.108
        if t > 0.86:
            w = 0.108 - 0.040 * ((t - 0.86) / 0.14) ** 1.5
            zt -= 0.03 * ((t - 0.86) / 0.14) ** 2
        e = 1.0
        if t < 0.035:
            e = 0.35 + 0.65 * math.sqrt(t / 0.035)
        ring = []
        for k in range(NA2):
            a = 2 * pi * k / NA2 - pi / 2
            ca, sa = cos(a), sin(a)
            x = w * e * math.copysign(abs(ca) ** (2 / 5.0), ca)
            hz = (zt - zb) / 2
            z = (zt + zb) / 2 + hz * (0.4 + 0.6 * e) * math.copysign(abs(sa) ** (2 / 4.0), sa)
            ring.append(bm.verts.new((x, y, z)))
        rings.append(ring)
    for i in range(NS2 - 1):
        for k in range(NA2):
            k2 = (k + 1) % NA2
            bm.faces.new((rings[i][k], rings[i + 1][k], rings[i + 1][k2], rings[i][k2]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    put("BDY_Seat_Drag_Leather_001", bm, "CARROCERIA", "leather", subsurf=2)
    # vivo (piping) y costuras reales
    bm = bmesh.new()
    bms = bmesh.new()
    for s in (-1, 1):
        edge = []
        for i in range(2, NS2 - 2):
            t = i / (NS2 - 1)
            y = S0 + (S1 - S0) * t
            w = 0.108 if t <= 0.86 else 0.108 - 0.040 * ((t - 0.86) / 0.14) ** 1.5
            zt = 0.893 - 0.006 * t + 0.008 * math.exp(-((t - 0.04) / 0.05) ** 2)
            if t > 0.86:
                zt -= 0.03 * ((t - 0.86) / 0.14) ** 2
            edge.append(V((s * (w - 0.013), y, zt - 0.006)))
        add_sweep(bm, edge, 0.0028, 8)
        # puntadas a lo largo del vivo, hacia el centro
        L_ = 0.0
        acc = 0.0
        for i in range(len(edge) - 1):
            a, b = edge[i], edge[i + 1]
            seg = (b - a).length
            nst = int(seg / 0.0085)
            for j in range(nst):
                p = a.lerp(b, (j + 0.5) / max(nst, 1)) + V((-s * 0.0075, 0, 0.0035))
                add_cyl(bms, 0.0009, 0.005, 6, frame(p, b - a), r2=0.0009)
        # costura transversal del panel delantero
    for x in [i * 0.012 - 0.084 for i in range(15)]:
        p = V((x, 0.40, 0.8885))
        add_cyl(bms, 0.0009, 0.005, 6, frame(p, (1, 0, 0)))
    put("BDY_SeatPiping_001", bm, "CARROCERIA", "leather")
    put("BDY_SeatStitches_001", bms, "CARROCERIA", "stitch", angle=80)
    bm = bmesh.new()
    add_box(bm, (0.2, 0.84, 0.006), M.Translation((0, 0.24, 0.826)), 0.002)             # base del asiento
    put("BDY_SeatPan_001", bm, "CARROCERIA", "black_plastic")
    # colín: tapa trasera + LED
    bm = bmesh.new()
    add_box(bm, (0.13, 0.012, 0.018), M.Translation((0, -0.172, 0.80)), 0.004, 2)
    put("BDY_TailLED_001", bm, "CARROCERIA", "led_red")
    # tapas laterales (pintura principal)
    bm = bmesh.new()
    for s in (-1, 1):
        sp = [(0.665, 0.745), (0.585, 0.74), (0.575, 0.67), (0.61, 0.615), (0.672, 0.628)]
        add_prism(bm, sp, 0.008, M.Translation((0.098 * s, 0, 0)) @ swap, 0.0035, 3)
    # (sin tapas laterales: estética drag limpia)
    # placa de número lateral? (no) — estriberas atrasadas
    bm = bmesh.new()
    for s in (-1, 1):
        x = 0.112 * s
        add_prism(bm, [(0.55, 0.43), (0.47, 0.43), (0.43, 0.36), (0.45, 0.31), (0.50, 0.30), (0.56, 0.36)],
                  0.006, M.Translation((x, 0, 0)) @ swap, 0.0018, 2)
    put("CHS_RearSets_Plates_001", bm, "CHASIS", "alu_black")
    bm = bmesh.new()
    for s in (-1, 1):
        x = 0.115 * s
        add_lathe(bm, [(0.0005, 0.0)] + [(0.0105 + (0.0012 if k % 2 else 0.0), 0.004 + k * 0.004) for k in range(14)]
                  + [(0.012, 0.062), (0.0005, 0.064)], 24, frame((x, 0.47, 0.335), (s, -0.12, 0)))
    put("CHS_Footpegs_Knurled_001", bm, "CHASIS", "alu_polish")
    bm = bmesh.new()
    add_sweep(bm, catmull([(-0.118, 0.46, 0.38), (-0.125, 0.56, 0.355), (-0.13, 0.62, 0.33), (-0.15, 0.64, 0.325)], 8), 0.0055, 10)
    add_sweep(bm, catmull([(0.118, 0.46, 0.38), (0.124, 0.55, 0.34), (0.13, 0.62, 0.30), (0.15, 0.64, 0.295)], 8), 0.0055, 10)
    put("ACC_Pedals_CNC_001", bm, "CONTROLES", "alu_black")

    # puntos de montaje (estándar del proyecto) para el juego
    mounts = {"RearWheelMount": RA, "FrontWheelMount": FA, "HandlebarMount": fork_pt(0.735), "SeatMount": V((0, 0.22, 0.895)),
              "EngineMount": V((0, 0.78, 0.34)), "ExhaustMount": port, "SwingarmPivot": PIVOT,
              "TankMount": V((0, 0.84, 0.88))}
    mc = new_col("RXQ_MOUNTS", root)
    for k, p in mounts.items():
        e = bpy.data.objects.new("RXQ_MOUNT_" + k, None)
        e.empty_display_size = 0.04
        e.location = p
        mc.objects.link(e)
    return parts
