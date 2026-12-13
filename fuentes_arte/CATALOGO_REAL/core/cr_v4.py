# Catálogo Real — módulo de superdeportiva con motor en V (V4 a 90°) y chasis «Front Frame».
# El motor es elemento portante: el bastidor delantero de aluminio va atornillado a las culatas, el basculante pivota en
# el cárter y el subchasis se ancla a la culata trasera. Escape con colectores delanteros bajo el motor y traseros por
# detrás de la bancada trasera. Toda la forma sale de la ficha (cfg['eng'], cfg['spar'], cfg['exh']).
import bmesh, math
from math import sin, cos, pi, radians as rad
from mathutils import Vector as V, Matrix as M
from rxq_lib import *
from rxq_bike import SWAP
from cr_geom import rsweep, ring_se, bridge_rings
from cr_sport import SportBike

X = V((1, 0, 0))


class VBike(SportBike):
    def __init__(self, cfg, MAT, root, prefix):
        super().__init__(cfg, MAT, root, prefix)
        e = self.c['eng']
        a1 = rad(e['front_deg'])                       # bancada delantera respecto a la horizontal
        a2 = a1 + rad(e['vee'])                        # bancada trasera
        self.banks = []
        for k, a in enumerate((a1, a2)):
            A = V((0, cos(a), sin(a)))
            Pex = V((0, sin(a), -cos(a))) if k == 0 else V((0, -sin(a), cos(a)))   # lado de escape (fuera de la V)
            self.banks.append((A, Pex))

    # ================================================================ MOTOR V4 PORTANTE
    def engine(self):
        e = self.c['eng']
        C = self.Cr
        n, pitch, hw, D = e['n_bank'], e['pitch'], e['case_hw'], e['depth']
        W = n * pitch + 0.024
        # cárter con costillas y línea de junta
        bm = bmesh.new()
        add_prism(bm, e['case'], 2 * hw, SWAP, 0.014, 3)
        for y, z0, z1 in e.get('ribs', []):
            for s in (-1, 1):
                add_box(bm, (0.006, 0.008, z1 - z0), M.Translation((s * (hw + 0.002), y, (z0 + z1) / 2)), 0.002)
        self.put("ENG_Crankcase_001", bm, "MOTOR", "engine_case", angle=40)
        bm = bmesh.new()
        ys = [p[0] for p in e['case']]
        for s in (-1, 1):
            add_box(bm, (0.003, max(ys) - min(ys) - 0.06, 0.006), M.Translation((s * (hw + 0.0005), (max(ys) + min(ys)) / 2, e['joint_z'])),
                    0.001)
        self.put("ENG_CaseJoint_001", bm, "MOTOR", "engine_machined")
        b0, b1 = e['blk']
        h0, h1 = e['head']
        k0, k1 = e['cam']
        bmB, bmH, bmC, bmBolt, bmCoil = (bmesh.new() for _ in range(5))
        self.ports = []
        intakes = []
        names = ("Front", "Rear")
        for bi, (A, Pex) in enumerate(self.banks):
            fr = lambda t: frame(C + A * t, A, X)
            add_box(bmB, (W, D, b1 - b0), fr((b0 + b1) / 2), 0.01, 2)
            for i in range(5):
                t = b0 + 0.018 + (b1 - b0 - 0.03) * i / 4
                add_box(bmB, (W + 0.007, D + 0.007, 0.0036), fr(t), 0.0012)
            add_box(bmH, (W + 0.014, D + 0.022, h1 - h0), fr((h0 + h1) / 2), 0.011, 2)
            add_box(bmC, (W - 0.002, D - 0.01, k1 - k0), fr((k0 + k1) / 2), 0.016, 3)
            # tapa de distribución desmodrómica (correa/cadena) en el lado izquierdo de cada bancada
            add_box(bmC, (0.016, D * 0.75, (k1 - b0) * 0.85), frame(C + A * ((b0 + k1) / 2) - X * (W / 2 + 0.008), A, X), 0.006, 2)
            top = C + A * k1
            for i in range(n):
                x = (i - (n - 1) / 2) * pitch
                add_cyl(bmCoil, 0.016, 0.028, 24, frame(top + X * x + A * 0.011, A))
                for pp in (-1, 1):
                    add_hex(bmBolt, top + X * x + Pex * pp * (D / 2 - 0.017) + A * 0.0005, A, 0.0042, 0.005)
                port = C + A * (h0 + (h1 - h0) * 0.45) + Pex * (D / 2 + 0.012) + X * x
                kp, ka = e.get('port_dir', (0.6, -0.8))
                self.ports.append((port, (Pex * kp + A * ka).normalized(), bi, i))
                intakes.append((C + A * (h0 + 0.035) - Pex * (D / 2 + 0.006) + X * x, bi))
            if bi == 0:
                self.head_front = C + A * h1 + Pex * (D / 2)
            else:
                self.head_rear = C + A * k1 - Pex * 0.0
        self.put("ENG_CylinderBlocks_001", bmB, "MOTOR", "engine_case", angle=40)
        self.put("ENG_CylinderHeads_001", bmH, "MOTOR", "engine_case", angle=40)
        self.put("ENG_CamCovers_001", bmC, "MOTOR", "engine_cover", angle=40)
        self.put("ENG_CamCoverBolts_001", bmBolt, "MOTOR", "zinc", angle=60)
        self.put("ENG_IgnitionCoils_001", bmCoil, "MOTOR", "black_plastic", angle=40)
        # admisión en la V: cuerpos de aceleración (uno por cilindro) hacia la caja de aire sobre la V
        ab = V(e['airbox'][:3])
        sx, sy, sz = e['airbox'][3:]
        bm, bma = bmesh.new(), bmesh.new()
        for a, bi in intakes:
            b = V((a.x * 0.9, ab.y + (0.05 if bi == 0 else -0.05), ab.z - sz / 2 + 0.01))
            add_between(bm, a, b, 0.022, 24)
            add_lathe(bm, [(0.023, 0.0), (0.029, 0.0), (0.029, 0.012), (0.023, 0.012)], 24, frame(a.lerp(b, 0.5), b - a), closed=True)
        self.put("ENG_ThrottleBodies_001", bm, "MOTOR", "alu_machined", angle=40)
        add_box(bma, (sx, sy, sz), M.Translation(ab), 0.03, 3)
        self.put("ENG_Airbox_001", bma, "MOTOR", "black_plastic")
        self.carb_top = ab + V((0, sy / 2, 0))
        # tapas: alternador (izq.), embrague (der.), piñón (izq.) + tornillería
        bm, bmb, bmm = bmesh.new(), bmesh.new(), bmesh.new()
        y, z, r = e['cover_l']
        cl = V((-(hw + 0.002), y, z))
        add_lathe(bm, [(0.0005, 0.032), (r * 0.45, 0.030), (r * 0.85, 0.020), (r, 0.008), (r + 0.002, 0.0)], 64, frame(cl, -X))
        self.bolt_ring(bmb, cl - X * 0.011, -X, r - 0.009, 9, a0=0.2)
        y, z, r = e['cover_r']
        cr = V((hw + 0.002, y, z))
        add_lathe(bm, [(0.0005, 0.038), (r * 0.5, 0.036), (r * 0.88, 0.025), (r, 0.01), (r + 0.002, 0.0)], 72, frame(cr, X))
        add_lathe(bmm, [(0.0005, 0.042), (0.034, 0.0405), (0.038, 0.035), (0.039, 0.028)], 48, frame(cr + X * 0.0005, X))
        self.bolt_ring(bmb, cr + X * 0.013, X, r - 0.01, 10, a0=0.1)
        y, z, ry, rz = e['spr_cover']
        sc = V((-(hw + 0.008), y, z))
        add_prism(bm, ellipse2d(0, 0, ry, rz, 40), 0.016, frame(sc, -X, (0, 1, 0)), 0.005, 2)
        self.bolt_ring(bmb, sc - X * 0.009, -X, min(ry, rz) - 0.008, 4, a0=0.6)
        self.put("ENG_SideCovers_001", bm, "MOTOR", "engine_cover", angle=35)
        self.put("ENG_ClutchCoverMachined_001", bmm, "MOTOR", "engine_machined", angle=35)
        self.put("ENG_CoverBolts_001", bmb, "MOTOR", "zinc", angle=60)
        # bomba de agua, filtro de aceite, selector
        bm = bmesh.new()
        y, z = e['water_pump']
        wp = V((-(hw + 0.004), y, z))
        add_lathe(bm, [(0.0005, 0.024), (0.028, 0.022), (0.034, 0.008), (0.036, 0.0)], 40, frame(wp, -X))
        self.water_pump = wp - X * 0.02
        self.put("ENG_WaterPump_001", bm, "MOTOR", "engine_cover")
        bm = bmesh.new()
        fx, fy, fz, dy, dz = e['oil_filter']
        fd = V((0, dy, dz)).normalized()
        add_lathe(bm, [(0.0005, 0.0), (0.031, 0.0)] + [(0.0335 + (0.0018 if k % 2 else 0.0), 0.004 + k * 0.0042) for k in range(16)]
                  + [(0.03, 0.074), (0.0005, 0.076)], 48, frame(V((fx, fy, fz)), fd))
        self.put("ENG_OilFilter_001", bm, "MOTOR", "black_powder", angle=40)
        y, z = e['shift_shaft']
        self.shift_shaft = V((-(hw + 0.02), y, z))
        self.case_hw = hw
        self.case_front = max(p[0] for p in e['case'])
        self.case_rear = min(p[0] for p in e['case'])
        self.case_bot = min(p[1] for p in e['case'])
        self.mounts["EngineMount"] = C

    # ================================================================ FRONT FRAME + PIVOTE EN EL CÁRTER + SUBCHASIS
    def frame(self):
        c, f = self.c, self.c['spar']
        P = self.PIVOT
        bm = bmesh.new()
        hb, ht = self.head_pt(self.t_low - 0.012), self.head_pt(self.t_top + 0.012)
        add_between(bm, hb, ht, f['head_r'], 32)
        hm = (hb + ht) / 2
        add_box(bm, (f['head_w'], 0.08, (ht - hb).length * 0.92), frame(hm + self.NB * 0.035, self.D, X), 0.02, 3)
        for s in (-1, 1):
            pts = [V((s * x, y, z)) for y, z, x in f['pts']]
            rsweep(bm, pts, f['sizes'], up=(0, 0, 1), n=28 if self.hi else 16, ex=0.5, ez=0.55, sub=self.seg(10, 5))
            for a_, b_ in f.get('hangers', []):
                pa = V((s * a_[2], a_[0], a_[1]))
                pb = V((s * b_[2], b_[0], b_[1]))
                rsweep(bm, [pa, pa.lerp(pb, 0.5), pb], [(0.016, 0.03), (0.013, 0.026), (0.016, 0.028)], up=(0, 0, 1), n=16, sub=4)
        # puente superior sobre la caja de aire (cierra el monocasco)
        for y, z, r in f.get('cross', []):
            add_between(bm, (-f['pts'][2][2], y, z), (f['pts'][2][2], y, z), r, 24)
        self.put("CHS_FrontFrame_001", bm, "CHASIS", "frame", angle=35)
        # alojamiento del pivote del basculante fundido en el cárter
        bm = bmesh.new()
        for s in (-1, 1):
            prof = [(P.y + dy, P.z + dz) for dy, dz in f['plate']]
            add_prism(bm, prof, f['plate_t'], M.Translation((s * f['plate_x'], 0, 0)) @ SWAP, 0.008, 3)
            add_cyl(bm, 0.034, 0.012, 40, frame(V((s * (f['plate_x'] + f['plate_t'] / 2 + 0.005), P.y, P.z)), X))
        self.put("ENG_SwingarmPivotHousing_001", bm, "MOTOR", "engine_case", angle=35)
        # subchasis anclado a la culata trasera
        bm = bmesh.new()
        sx = f['sub_x']
        for s in (-1, 1):
            for rail in ('sub_upper', 'sub_lower'):
                pts = [V((s * sx, y, z)) for y, z in f[rail]]
                rsweep(bm, pts, [(0.012, 0.016)] * len(pts), up=(0, 0, 1), n=14, sub=6)
        for y, z in f['sub_cross']:
            add_between(bm, (-sx - 0.008, y, z), (sx + 0.008, y, z), 0.01, 14)
        self.put("CHS_Subframe_001", bm, "CHASIS", "subframe", angle=40)
        # tornillería: anclajes del bastidor a las culatas, pivote y subchasis
        bm = bmesh.new()
        for s in (-1, 1):
            add_hex(bm, V((s * (f['plate_x'] + f['plate_t'] / 2 + 0.012), P.y, P.z)), X * s, 0.013, 0.01)
            for a_, b_ in f.get('hangers', []):
                add_hex(bm, V((s * (b_[2] + 0.017), b_[0], b_[1])), X * s, 0.008, 0.008)
            for y, z in (f['sub_upper'][0], f['sub_lower'][0]):
                add_hex(bm, V((s * (sx + 0.014), y, z)), X * s, 0.007, 0.007)
        self.put("CHS_Bolts_001", bm, "CHASIS", "zinc", angle=60)
        self.sj = V((0, c['sj_y'], c['rail_z']))

    # ================================================================ ESCAPE 4-2-1 (bancada delantera bajo el motor, trasera por detrás)
    def exhaust(self):
        ex = self.c['exh']
        ends = []
        for port, pd, bi, i in self.ports:
            if bi == 0:
                sgn = 1 if port.x > 0 else -1
                ctrl = [port, port + pd * 0.04] + [V((port.x * kx + sgn * dx, y, z)) for kx, dx, y, z in ex['header']]
            else:
                path = ex['rear_paths'][i]
                ctrl = [port, port + pd * 0.035] + [V(p) for p in path]
            self.pipe(ctrl, [ex['hdr_r']] * len(ctrl), heat_peak=0.10, name=f"EXH_Header{names_bank(bi)}{i + 1}", welds=(i == 0))
            ends.append(ctrl[-1])
        cx, cy, cz, sx, sy, sz = ex['collector']
        bm = bmesh.new()
        add_box(bm, (sx, sy, sz), M.Translation((cx, cy, cz)), min(sx, sy, sz) * 0.42, 4)
        self.put("EXH_Collector_Catalyst_001", bm, "ESCAPE", "exhaust_black", angle=40)
        bm = bmesh.new()
        for p in ends:
            add_hex(bm, p + V((0, 0, ex['hdr_r'] + 0.004)), (0, 0.3, 1), 0.007, 0.012)
        self.put("EXH_O2Sensors_001", bm, "ESCAPE", "zinc")
        pts = [V(p) for p in ex['muffler']]
        bm = bmesh.new()
        rsweep(bm, pts, ex['muffler_size'], up=(0, 0, 1), n=32 if self.hi else 16, ex=0.55, ez=0.6, sub=8)
        self.put("EXH_Muffler_001", bm, "ESCAPE", "exhaust_black", angle=35)
        d = (pts[-1] - pts[-2]).normalized()
        w, h = ex['muffler_size'][-1]
        bm, bmt = bmesh.new(), bmesh.new()
        S = d.cross(V((0, 0, 1))).normalized()
        U = S.cross(d)
        if U.z < 0:
            U = -U
        rings = [ring_se(pts[-1] + d * k, S, U, w + 0.002 - k * 0.15, h + 0.002 - k * 0.15, h + 0.002 - k * 0.15, 32, 0.55, 0.6)
                 for k in (-0.012, 0.0, 0.006)]
        bridge_rings(bm, rings)
        for k in (-1, 1):
            tp = pts[-1] + d * 0.004 + U * k * h * 0.42
            add_lathe(bmt, [(0.0005, 0.0), (0.016, 0.0), (0.0175, 0.01), (0.0175, 0.032), (0.015, 0.034)], 32, frame(tp, d))
        self.put("EXH_MufflerEndCap_001", bm, "ESCAPE", "titanium_brushed", angle=40)
        self.put("EXH_Tips_001", bmt, "ESCAPE", "alu_polish", angle=40)
        # protector térmico sobre los colectores traseros (zona del pie del piloto)
        hs = ex.get('heat_shield')
        if hs:
            bm = bmesh.new()
            pts = [V(p) for p in hs['path']]
            rsweep(bm, pts, hs['size'], up=(1, 0, 0), n=16, ex=0.5, ez=0.8, sub=6)
            self.put("EXH_HeatShield_001", bm, "ESCAPE", hs.get('mat', 'carbon'), angle=40)
        self.mounts["ExhaustMount"] = V((cx, cy, cz))


def names_bank(bi):
    return "Front" if bi == 0 else "Rear"
