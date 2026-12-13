# Catálogo Real — módulo de bóxer (bicilíndrico opuesto longitudinal) con Telelever, Paralever y cardán.
# Cigüeñal longitudinal: los cilindros salen a los costados (±X) desplazados entre sí a lo largo del cigüeñal.
# Refrigeración aire/aceite: cilindros y culatas aleteados, radiador de aceite lateral.
# Delantera Telelever: horquilla telescópica guiada por un brazo oscilante (trapecio) anclado al motor, rótula en el puente
# inferior y amortiguador central. Trasera Paralever: brazo monobrazo derecho con el árbol de transmisión dentro, grupo
# cónico en la rueda y tirante de reacción. Bastidor tubular de acero (multitubular) + sección trasera de aluminio.
import bmesh, math
from math import sin, cos, pi, radians as rad
from mathutils import Vector as V, Matrix as M
from rxq_lib import *
from rxq_bike import SWAP
from cr_geom import rsweep, ring_se, bridge_rings
from cr_sport import SportBike

X = V((1, 0, 0))
Y = V((0, 1, 0))


class BoxerBike(SportBike):
    def build(self):
        self.engine()
        self.radiator()
        self.frame()
        self.fork()
        self.bars()
        self.wheels()
        self.brakes()
        self.swingarm_and_shocks()
        self.drive()
        self.exhaust()
        self.tank()
        self.bodywork()
        self.fairing()
        self.seat()
        self.lights()
        self.extras()
        self.make_mounts()
        return self.parts

    # ================================================================ MOTOR BÓXER AIRE/ACEITE
    def engine(self):
        e = self.c['eng']
        C = self.Cr
        hw = e['case_hw']
        bm = bmesh.new()
        add_prism(bm, e['case'], 2 * hw, SWAP, 0.016, 3)
        for y, z0, z1 in e.get('ribs', []):
            for s in (-1, 1):
                add_box(bm, (0.006, 0.008, z1 - z0), M.Translation((s * (hw + 0.002), y, (z0 + z1) / 2)), 0.002)
        self.put("ENG_Crankcase_Gearbox_001", bm, "MOTOR", "engine_case", angle=40)
        # cárter partido verticalmente (mitades izquierda/derecha): la junta asoma como un filo mecanizado en el plano medio
        bm = bmesh.new()
        ys = [p[0] for p in e['case']]
        cy_, cz_ = sum(p[0] for p in e['case']) / len(e['case']), sum(p[1] for p in e['case']) / len(e['case'])
        grown = [(cy_ + (y - cy_) * 1.012 + (0.003 if y > cy_ else -0.003), cz_ + (z - cz_) * 1.02) for y, z in e['case']]
        add_prism(bm, grown, 0.005, SWAP, 0.001, 1)
        self.put("ENG_CaseJoint_001", bm, "MOTOR", "engine_machined")
        # cilindros horizontales aleteados + culatas + tapas de balancines hexagonales
        r_cyl = e['cyl_r']
        x0, x1, x2, x3 = e['cyl_x']               # inicio cilindro, junta culata, tapa, extremo
        bmC, bmF, bmH, bmV, bmB, bmP = (bmesh.new() for _ in range(6))
        self.ports = []
        self.heads = {}
        for s in (-1, 1):
            cy = C.y + s * e['offset'] / 2 * (-1)     # el cilindro izquierdo va adelantado
            ax = V((s, 0, 0))
            base = V((s * x0, cy, C.z))
            add_between(bmC, base, V((s * x1, cy, C.z)), r_cyl, 48)
            nf = e['fins']
            for k in range(nf):
                xf = x0 + 0.012 + (x1 - x0 - 0.02) * k / max(nf - 1, 1)
                add_lathe(bmF, [(r_cyl - 0.002, -0.0018), (r_cyl + e['fin_h'], -0.0012), (r_cyl + e['fin_h'], 0.0012),
                                (r_cyl - 0.002, 0.0018)], 48, frame(V((s * xf, cy, C.z)), ax), closed=True)
            hc = V((s * (x1 + x2) / 2, cy, C.z))
            hy, hz = e['head_size']
            add_box(bmH, (x2 - x1, hy, hz), M.Translation(hc), 0.016, 3)
            for k in range(e['head_fins']):
                xf = x1 + 0.01 + (x2 - x1 - 0.02) * k / max(e['head_fins'] - 1, 1)
                add_box(bmF, (0.0028, hy + 0.012, hz + 0.012), M.Translation((s * xf, cy, C.z)), 0.0012)
            # tapa de balancines hexagonal (seña de identidad) con nervio central y tornillos
            hexr = e['cover_r']
            prof = [(hexr * cos(pi / 6 + i * pi / 3) * 1.15, hexr * sin(pi / 6 + i * pi / 3) * 0.95) for i in range(6)]
            add_prism(bmV, prof, x3 - x2, frame(V((s * (x2 + x3) / 2, cy, C.z)), ax, (0, 0, 1)), 0.012, 3)
            add_box(bmV, (0.008, hexr * 1.5, 0.022), M.Translation((s * (x3 + 0.002), cy, C.z)), 0.004, 2)
            for i in range(6):
                a = pi / 6 + i * pi / 3
                add_hex(bmB, V((s * (x3 + 0.001), cy + hexr * 0.92 * cos(a), C.z + hexr * 0.78 * sin(a))), ax, 0.0042, 0.005)
            # bujía / pipa central
            add_cyl(bmP, 0.014, 0.03, 24, frame(V((s * (x2 + 0.005), cy - 0.012, C.z + hz / 2 + 0.008)), (s * 0.3, 0, 1)))
            # lumbreras: escape adelante-abajo, admisión arriba-atrás
            port = V((s * (x1 + 0.025), cy + hy / 2 + 0.008, C.z - hz * 0.22))
            self.ports.append((port, V((0, 0.55, -0.83)).normalized(), s))
            self.heads[s] = dict(cy=cy, top=V((s * (x1 + 0.03), cy - hy / 2 - 0.004, C.z + hz * 0.3)))
        self.put("ENG_Cylinders_001", bmC, "MOTOR", "engine_case", angle=40)
        self.put("ENG_CoolingFins_001", bmF, "MOTOR", "engine_case", angle=40)
        self.put("ENG_CylinderHeads_001", bmH, "MOTOR", "engine_case", angle=40)
        self.put("ENG_ValveCovers_001", bmV, "MOTOR", "engine_cover", angle=40)
        self.put("ENG_ValveCoverBolts_001", bmB, "MOTOR", "zinc", angle=60)
        self.put("ENG_SparkPlugCaps_001", bmP, "MOTOR", "black_plastic", angle=40)
        # protectores de las tapas (deslizaderas de plástico)
        bm = bmesh.new()
        for s in (-1, 1):
            cy = self.heads[s]['cy']
            add_box(bm, (0.012, e['cover_r'] * 1.3, 0.05), M.Translation((s * (x3 + 0.012), cy, C.z - 0.01)), 0.005, 2)
        self.put("ENG_ValveCoverGuards_001", bm, "MOTOR", "black_plastic")
        # admisión: cuerpos de aceleración desde la parte trasera-superior de cada culata hacia la caja de aire
        ab = V(e['airbox'][:3])
        sx, sy, sz = e['airbox'][3:]
        bm, bma = bmesh.new(), bmesh.new()
        for s in (-1, 1):
            a = self.heads[s]['top']
            b = V((s * sx / 2 * 0.85, ab.y, ab.z - sz * 0.2))
            add_sweep(bm, catmull([a, a + V((-s * 0.02, -0.04, 0.05)), b], 8), 0.024, 24)
            add_lathe(bm, [(0.025, 0.0), (0.031, 0.0), (0.031, 0.014), (0.025, 0.014)], 24, frame(a.lerp(b, 0.45), b - a), closed=True)
        self.put("ENG_ThrottleBodies_001", bm, "MOTOR", "alu_machined", angle=40)
        add_box(bma, (sx, sy, sz), M.Translation(ab), 0.03, 3)
        self.put("ENG_Airbox_001", bma, "MOTOR", "black_plastic")
        self.carb_top = ab + V((0, sy / 2, 0))
        # tapa delantera (alternador/correa) y tapa del embrague seco/caja
        bm, bmb = bmesh.new(), bmesh.new()
        y, z, r = e['front_cover']
        fc = V((0, y, z))
        add_lathe(bm, [(0.0005, 0.03), (r * 0.5, 0.028), (r * 0.9, 0.018), (r, 0.006), (r + 0.002, 0.0)], 64, frame(fc, Y))
        self.bolt_ring(bmb, fc + Y * 0.012, Y, r - 0.01, 8, a0=0.2)
        self.put("ENG_FrontCover_001", bm, "MOTOR", "engine_cover", angle=35)
        self.put("ENG_CoverBolts_001", bmb, "MOTOR", "zinc", angle=60)
        # filtro de aceite (bajo el cárter, delante) y selector
        bm = bmesh.new()
        fx, fy, fz, dy, dz = e['oil_filter']
        fd = V((0, dy, dz)).normalized()
        add_lathe(bm, [(0.0005, 0.0), (0.031, 0.0)] + [(0.0335 + (0.0018 if k % 2 else 0.0), 0.004 + k * 0.0042) for k in range(14)]
                  + [(0.03, 0.064), (0.0005, 0.066)], 48, frame(V((fx, fy, fz)), fd))
        self.put("ENG_OilFilter_001", bm, "MOTOR", "black_powder", angle=40)
        y, z = e['shift_shaft']
        self.shift_shaft = V((-(hw + 0.02), y, z))
        self.case_hw = hw
        self.case_front = max(ys)
        self.case_rear = min(ys)
        self.case_bot = min(p[1] for p in e['case'])
        self.head_front = V((0, max(ys), C.z))
        self.water_pump = V((-(hw + 0.02), C.y, C.z - 0.1))
        self.mounts["EngineMount"] = C

    # ================================================================ RADIADOR DE ACEITE LATERAL
    def radiator(self):
        oc = self.c['oil_cooler']
        cen = V(oc['center'])
        nrm = V(oc['normal']).normalized()
        up = V((0, 0, 1))
        side = nrm.cross(up).normalized()
        bm, bmf = bmesh.new(), bmesh.new()
        add_box(bm, (oc['w'], 0.022, oc['h']), frame(cen, up, side), 0.002)
        self.put("COL_OilCoolerCore_001", bm, "REFRIGERACION", "radiator_core")
        for k in (-1, 1):
            add_box(bmf, (oc['w'] + 0.02, 0.03, 0.012), frame(cen + up * k * (oc['h'] / 2 + 0.006), up, side), 0.004)
        for k in (-1, 1):
            add_box(bmf, (0.012, 0.03, oc['h'] + 0.02), frame(cen + side * k * (oc['w'] / 2 + 0.006), up, side), 0.004)
        self.put("COL_OilCoolerFrame_001", bmf, "REFRIGERACION", "black_powder")
        # latiguillos de aceite trenzados al cárter
        bm, bmc = bmesh.new(), bmesh.new()
        C = self.Cr
        for k in (-1, 1):
            a = cen - nrm * 0.02 + up * k * oc['h'] * 0.3 - side * oc['w'] * 0.4
            b = V((0.06 * k, self.case_front - 0.02, C.z + 0.08 + 0.03 * k))
            add_sweep(bm, catmull([a, a - nrm * 0.05, (a + b) / 2 + V((0, 0.03, 0.02)), b], 8), 0.0065, 12)
            for p in (a, b):
                add_hex(bmc, p, (b - a).normalized(), 0.0085, 0.012)
        self.put("COL_OilLines_001", bm, "REFRIGERACION", "steel_dark")
        self.put("COL_OilLineFittings_001", bmc, "REFRIGERACION", "alu_machined")
        self.rad = dict(cen=cen, up=up, F=nrm, L=oc['h'], w=oc['w'])

    # ================================================================ BASTIDOR MULTITUBULAR DE ACERO + SECCIÓN TRASERA DE ALUMINIO
    def frame(self):
        c, f = self.c, self.c['trellis']
        P = self.PIVOT
        bm = bmesh.new()
        # alojamiento de la rótula superior del Telelever (no hay pipa de dirección convencional)
        ht = self.head_pt(self.t_top + 0.012)
        hb = self.head_pt(self.t_top - 0.07)
        add_between(bm, hb, ht, 0.034, 32)
        for s in (-1, 1):
            for tube in f['tubes']:
                pts = [V((s * x, y, z)) for y, z, x in tube]
                add_sweep(bm, catmull(pts, 6) if len(pts) > 2 else pts, f['tube_r'], 16)
            for a_, b_ in f['diagonals']:
                add_between(bm, V((s * a_[2], a_[0], a_[1])), V((s * b_[2], b_[0], b_[1])), f['tube_r'] * 0.8, 14)
        for y, z, x in f.get('cross', []):
            add_between(bm, V((-x, y, z)), V((x, y, z)), f['tube_r'], 16)
        self.put("CHS_Frame_SteelTrellis_001", bm, "CHASIS", "frame", angle=40)
        # soldaduras en los nudos (cordón TIG)
        if self.hi:
            bm = bmesh.new()
            for s in (-1, 1):
                for a_, b_ in f['diagonals']:
                    for p in (a_, b_):
                        add_lathe(bm, [(f['tube_r'] * 0.8, -0.004), (f['tube_r'] * 0.8 + 0.0022, 0.0), (f['tube_r'] * 0.8, 0.004)], 16,
                                  frame(V((s * p[2], p[0], p[1])), (V((s * b_[2], b_[0], b_[1])) - V((s * a_[2], a_[0], a_[1]))).normalized()),
                                  closed=True)
            self.put("CHS_FrameWelds_001", bm, "CHASIS", "weld")
        # sección central (pivote del Paralever) fundida sobre la caja de cambios
        bm = bmesh.new()
        for s in (-1, 1):
            prof = [(P.y + dy, P.z + dz) for dy, dz in f['plate']]
            add_prism(bm, prof, f['plate_t'], M.Translation((s * f['plate_x'], 0, 0)) @ SWAP, 0.008, 3)
            add_cyl(bm, 0.034, 0.012, 40, frame(V((s * (f['plate_x'] + f['plate_t'] / 2 + 0.005), P.y, P.z)), X))
        self.put("CHS_CenterSection_001", bm, "CHASIS", "engine_case", angle=35)
        # sección trasera de aluminio
        bm = bmesh.new()
        sx = f['sub_x']
        for s in (-1, 1):
            for rail in ('sub_upper', 'sub_lower'):
                pts = [V((s * sx, y, z)) for y, z in f[rail]]
                rsweep(bm, pts, [(0.012, 0.018)] * len(pts), up=(0, 0, 1), n=14, sub=6)
        for y, z in f['sub_cross']:
            add_between(bm, (-sx - 0.008, y, z), (sx + 0.008, y, z), 0.011, 14)
        self.put("CHS_RearFrame_Alu_001", bm, "CHASIS", "subframe", angle=40)
        bm = bmesh.new()
        for s in (-1, 1):
            add_hex(bm, V((s * (f['plate_x'] + f['plate_t'] / 2 + 0.012), P.y, P.z)), X * s, 0.013, 0.01)
            for y, z, x in f['engine_mounts']:
                add_hex(bm, V((s * (x + 0.012), y, z)), X * s, 0.008, 0.008)
        self.put("CHS_Bolts_001", bm, "CHASIS", "zinc", angle=60)
        self.sj = V((0, c['sj_y'], c['rail_z']))
        # compatibilidad con piezas comunes (caballete, estriberas)
        self.c.setdefault('spar', {})
        self.c['spar'].setdefault('plate_x', f['plate_x'])
        self.c['spar'].setdefault('sub_x', sx)

    # ================================================================ TELELEVER
    def fork(self):
        c, FX = self.c, self.c['fork_x']
        tt = self.t_top
        tl = self.c['telelever']['bridge_t']
        bm = bmesh.new()
        for s in (-1, 1):
            add_between(bm, self.fork_pt(0.25, FX * s), self.fork_pt(tt - 0.02, FX * s), 0.0205, 40)
        self.put("SUS_ForkStanchions_001", bm, "SUSPENSION", "fork_inner")
        bm = bmesh.new()
        for s in (-1, 1):
            x = FX * s
            add_lathe(bm, [(0.0005, -0.02), (0.023, -0.02), (0.0265, 0.0), (0.0275, 0.27), (0.0265, 0.29), (0.0225, 0.31),
                           (0.0005, 0.311)], 40, frame(self.fork_pt(0.0, x), self.D))
        self.put("SUS_ForkSliders_001", bm, "SUSPENSION", "fork_outer")
        bm = bmesh.new()
        for s in (-1, 1):
            x = FX * s
            add_box(bm, (0.048, 0.054, 0.11), frame(self.fork_pt(0.0, x), self.D, (0, 1, 0)) @ M.Translation((0, 0.0, 0.045)), 0.008, 3)
            add_lathe(bm, [(0.008, 0.0), (0.024, 0.0), (0.025, 0.012), (0.019, 0.02), (0.008, 0.024)], 32,
                      frame(self.fork_pt(tt - 0.02, x), self.D))
        self.put("SUS_ForkFeetCaps_001", bm, "SUSPENSION", "alu_machined")
        # puente inferior (con la rótula del brazo) y puente superior (rótula superior en el bastidor)
        pts = []
        for s in (-1, 1):
            pts += circle2d(FX * s, 0.0, 0.037, 28)
        pts += circle2d(0.0, -c['offs'], 0.04, 28)
        outline = hull2d([(round(a, 6), round(b, 6)) for a, b in pts])
        Bm = M((V((1, 0, 0)), -self.NB, self.D)).transposed().to_4x4()
        bm = bmesh.new()
        for t, th in ((tl, 0.045), (tt - 0.045, 0.026)):
            m = Bm.copy()
            m.translation = self.FA + self.D * t
            add_prism(bm, outline, th, m, 0.005, 2)
        self.put("CHS_ForkBridges_001", bm, "CHASIS", "clamp")
        # brazo longitudinal (trapecio) anclado al motor + rótula + amortiguador central
        tv = self.c['telelever']
        ball = self.head_pt(tl) + self.D * (-0.03)
        bm, bmj = bmesh.new(), bmesh.new()
        for s in (-1, 1):
            piv = V((s * tv['pivot'][2], tv['pivot'][0], tv['pivot'][1]))
            rsweep(bm, [ball + X * s * 0.02, ball.lerp(piv, 0.5) + V((0, 0, 0.012)), piv], [(0.016, 0.022), (0.014, 0.024), (0.018, 0.026)],
                   up=(0, 0, 1), n=18, sub=6)
            add_cyl(bmj, 0.022, 0.03, 24, frame(piv, X))
        add_between(bm, V((-tv['pivot'][2], tv['pivot'][0], tv['pivot'][1])), V((tv['pivot'][2], tv['pivot'][0], tv['pivot'][1])), 0.016, 20)
        add_lathe(bmj, [(0.0005, -0.022), (0.026, -0.018), (0.03, 0.0), (0.026, 0.018), (0.0005, 0.022)], 32, frame(ball, self.D))
        self.put("SUS_TeleleverArm_001", bm, "SUSPENSION", "alu_black", angle=40)
        self.put("SUS_TeleleverJoints_001", bmj, "SUSPENSION", "alu_machined")
        lo = ball.lerp(V((0, tv['pivot'][0], tv['pivot'][1])), tv['shock_t']) + V((0, 0, 0.02))
        up = V((0, tv['shock_top'][0], tv['shock_top'][1]))
        self.strut(lo, up, "SUS_TeleleverStrut")

    def strut(self, a, b, name):
        ax = (b - a).normalized()
        L = (b - a).length
        bmb, bms, bmsp = bmesh.new(), bmesh.new(), bmesh.new()
        add_cyl(bmb, 0.011, 0.026, 20, frame(a, X))
        add_cyl(bmb, 0.011, 0.026, 20, frame(b, X))
        bl = L * 0.55
        add_lathe(bmb, [(0.0005, 0.0), (0.022, 0.0), (0.023, 0.01), (0.023, bl), (0.026, bl + 0.004), (0.026, bl + 0.012), (0.0005, bl + 0.014)],
                  28, frame(b - ax * (bl + 0.014), ax))
        add_between(bms, a + ax * 0.012, b - ax * bl, 0.0075, 16)
        add_helix(bmsp, a + ax * 0.03, b - ax * (bl - 0.01), 0.032, 0.0058, max(4.0, (L - bl - 0.02) / 0.022), 10, self.seg(28, 12))
        self.put(f"{name}Body_001", bmb, "SUSPENSION", "shock_body")
        self.put(f"{name}Shaft_001", bms, "SUSPENSION", "chrome")
        self.put(f"{name}Spring_001", bmsp, "SUSPENSION", "spring")

    # ================================================================ PARALEVER + GRUPO CÓNICO
    def arm_x(self):
        return self.c['swarm']['x_axle']

    def swingarm_and_shocks(self):
        sw = self.c['swarm']
        P, RA = self.PIVOT, self.RA
        x0, x1 = sw['x_pivot'], sw['x_axle']
        bm = bmesh.new()
        # horquilla corta del pivote (abraza la junta cardán) y brazo derecho de sección cajón
        add_between(bm, (-x0 - 0.01, P.y, P.z), (x0 + 0.01, P.y, P.z), 0.03, 32)
        for s in (-1, 1):
            a = V((s * x0, P.y, P.z))
            add_box(bm, (0.03, 0.09, 0.06), frame(a + V((0, -0.04, 0)), Y, (0, 0, 1)), 0.012, 3)
        yd = sw['y_end']
        end = V((x1, yd, RA.z + 0.01))
        rsweep(bm, [V((x0, P.y - 0.06, P.z)), V((x1 * 0.98, (P.y + yd) / 2, (P.z + RA.z) / 2 + 0.006)), end],
               sw['sizes'], up=(0, 0, 1), n=24 if self.hi else 14, ex=0.5, ez=0.6, sub=self.seg(10, 5))
        add_box(bm, (0.05, 0.10, 0.03), M.Translation((0, P.y - 0.05, P.z - 0.035)), 0.012, 2)
        self.put("CHS_Paralever_001", bm, "CHASIS", "swingarm", angle=35)
        # fuelle de la junta cardán en el pivote
        bm = bmesh.new()
        prof = [(0.03 + (0.006 if k % 2 else 0.0), k * 0.008) for k in range(8)]
        add_lathe(bm, prof, 28, frame(V((x0 * 0.7, P.y - 0.005, P.z)), (V((x1, yd, RA.z)) - V((x0, P.y, P.z))).normalized()))
        self.put("DRV_UJointBoot_001", bm, "TRANSMISION", "rubber_boot")
        # grupo cónico trasero (carcasa con aletas, tapa y piñón de ataque)
        fd = self.c['final_drive']
        bm, bmb = bmesh.new(), bmesh.new()
        xc = fd['x']
        add_lathe(bm, [(0.0005, -fd['w'] / 2), (fd['r'] * 0.7, -fd['w'] / 2), (fd['r'], -fd['w'] * 0.2), (fd['r'] * 0.98, fd['w'] * 0.3),
                       (fd['r'] * 0.75, fd['w'] / 2), (0.0005, fd['w'] / 2)], 56, frame(V((xc, RA.y, RA.z)), X))
        ph = V((xc - 0.01, fd['pinion_y'], RA.z + 0.008))
        add_between(bm, V((xc - 0.005, RA.y + fd['r'] * 0.6, RA.z + 0.005)), ph, fd['r'] * 0.55, 32)
        for k in range(6):
            a = 2 * pi * k / 6
            add_box(bm, (0.006, 0.05, 0.012), M.Translation((xc + fd['w'] * 0.35, RA.y + 0.045 * cos(a), RA.z + 0.045 * sin(a))) @
                    M.Rotation(a, 4, 'X'), 0.002)
        self.bolt_ring(bmb, V((xc + fd['w'] / 2 + 0.001, RA.y, RA.z)), X, fd['r'] * 0.55, 8)
        self.put("DRV_FinalDriveHousing_001", bm, "TRANSMISION", "engine_case", angle=40)
        self.put("DRV_FinalDriveBolts_001", bmb, "TRANSMISION", "zinc", angle=60)
        # tirante de reacción (encima del brazo) del grupo cónico al bastidor
        bm = bmesh.new()
        ts = V((xc - 0.02, fd['strut_y'], fd['strut_z']))
        tf = V((x0 + 0.02, sw['strut_frame'][0], sw['strut_frame'][1]))
        add_between(bm, ts, tf, 0.011, 16)
        for p in (ts, tf):
            add_cyl(bm, 0.016, 0.03, 20, frame(p, X))
        self.put("CHS_TorqueStrut_001", bm, "CHASIS", "alu_black")
        # amortiguador trasero central
        lo = V((sw['shock_bot'][2], sw['shock_bot'][0], sw['shock_bot'][1]))
        up = V((sw['shock_top'][2], sw['shock_top'][0], sw['shock_top'][1]))
        self.strut(lo, up, "SUS_RearShock")

    def drive(self):
        """Cardán: el árbol va dentro del Paralever; no hay cadena ni coronas."""
        return

    # ================================================================ ESCAPE 2-1 CON PRESILENCIADOR Y SILENCIADOR ALTO DERECHO
    def exhaust(self):
        ex = self.c['exh']
        for port, pd, s in self.ports:
            ctrl = [port, port + pd * 0.04] + [V((s * x, y, z)) for x, y, z in ex['header']]
            self.pipe(ctrl, [ex['hdr_r']] * len(ctrl), heat_peak=0.05, name=f"EXH_Header{'L' if s < 0 else 'R'}", welds=True)
        cx, cy, cz, sx, sy, sz = ex['collector']
        bm = bmesh.new()
        add_box(bm, (sx, sy, sz), M.Translation((cx, cy, cz)), min(sx, sy, sz) * 0.42, 4)
        self.put("EXH_PreSilencer_Catalyst_001", bm, "ESCAPE", "exhaust_black", angle=40)
        link = [V(p) for p in ex['link']]
        self.pipe(link, [ex['link_r']] * len(link), heat_peak=0.05, name="EXH_LinkPipe", welds=False)
        pts = [V(p) for p in ex['muffler']]
        bm = bmesh.new()
        rsweep(bm, pts, ex['muffler_size'], up=(1, 0, 0), n=32 if self.hi else 16, ex=0.7, ez=0.85, sub=8)
        self.put("EXH_Muffler_001", bm, "ESCAPE", ex.get('muffler_mat', 'alu_machined'), angle=35)
        d = (pts[-1] - pts[-2]).normalized()
        w, h = ex['muffler_size'][-1]
        S = d.cross(V((1, 0, 0))).normalized()
        U = S.cross(d)
        bm, bmt = bmesh.new(), bmesh.new()
        rings = [ring_se(pts[-1] + d * k, S, U, h + 0.002 - k * 0.2, w + 0.002 - k * 0.2, w + 0.002 - k * 0.2, 32, 0.85, 0.7)
                 for k in (-0.012, 0.0, 0.008)]
        bridge_rings(bm, rings)
        add_lathe(bmt, [(0.0005, 0.0), (0.02, 0.0), (0.022, 0.012), (0.022, 0.03), (0.019, 0.032)], 32, frame(pts[-1] + d * 0.006, d))
        self.put("EXH_MufflerEndCap_001", bm, "ESCAPE", "titanium_brushed", angle=40)
        self.put("EXH_Tips_001", bmt, "ESCAPE", "alu_polish", angle=40)
        bm = bmesh.new()
        for a, b in ex.get('brackets', []):
            add_between(bm, V(a), V(b), 0.006, 10)
        self.put("EXH_MufflerBrackets_001", bm, "ESCAPE", "alu_black")
        self.mounts["ExhaustMount"] = V((cx, cy, cz))
