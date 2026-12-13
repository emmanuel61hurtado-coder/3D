# Catálogo Real — biblioteca de piezas de moto moderna (inyección, refrigeración líquida, chasis fundido).
# Toda la forma sale de la ficha de cada moto (specs/<id>.py); aquí no hay medidas de un modelo concreto.
# Hereda de rxq_bike.Bike: horquilla, manillar, neumáticos/llantas, cadena, depósito base y montajes.
import bpy, bmesh, math
from mathutils import Vector as V, Matrix as M
from math import sin, cos, pi, radians as rad
from rxq_lib import *
from rxq_bike import Bike, SWAP
from cr_geom import se, ring_se, bridge_rings, rsweep, loft_y, panel, lerp_list

X = V((1, 0, 0))


class ModernBike(Bike):
    def __init__(self, cfg, MAT, root, prefix):
        super().__init__(cfg, MAT, root, prefix)
        c = self.c
        for k in ("LUCES", "REFRIGERACION"):
            self.C[k] = new_col(f"{prefix}_{k}", root)
        e = c['eng']
        self.Cr = V((0, e['crank'][0], e['crank'][1]))
        t = rad(e['tilt'])
        self.A = V((0, sin(t), cos(t)))          # eje de cilindros
        self.Pp = V((0, cos(t), -sin(t)))        # perpendicular hacia delante
        self.O = self.Cr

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
        self.seat()
        self.lights()
        self.extras()
        self.make_mounts()
        return self.parts

    def solid(self, o, th, sub=1):
        so = o.modifiers.new("Espesor", 'SOLIDIFY')
        so.thickness = th
        so.offset = -1.0
        if sub and self.hi:
            s = o.modifiers.new("Suavizado", 'SUBSURF')
            s.levels = s.render_levels = sub
        return o

    def bolt_ring(self, bm, center, normal, r, n, br=0.0045, h=0.005, a0=0.0):
        nrm = V(normal).normalized()
        b1 = nrm.orthogonal().normalized()
        b2 = nrm.cross(b1)
        for i in range(n):
            a = a0 + 2 * pi * i / n
            p = center + (b1 * cos(a) + b2 * sin(a)) * r
            add_hex(bm, p, nrm, br, h)

    # ================================================================ MOTOR EN LÍNEA REFRIGERADO POR LÍQUIDO
    def engine(self):
        c, e = self.c, self.c['eng']
        C, A, P = self.Cr, self.A, self.Pp
        n, pitch, hw = e['n'], e['pitch'], e['case_hw']
        W = n * pitch + 0.024
        D = e['depth']
        fr = lambda t, ref=X: frame(C + A * t, A, ref)
        # cárter (perfil lateral extruido) + costillas de fundición
        bm = bmesh.new()
        add_prism(bm, e['case'], 2 * hw, SWAP, 0.014, 3)
        for y, z0, z1 in e.get('ribs', []):
            for s in (-1, 1):
                add_box(bm, (0.006, 0.008, z1 - z0), M.Translation((s * (hw + 0.002), y, (z0 + z1) / 2)), 0.002)
        self.put("ENG_Crankcase_001", bm, "MOTOR", "engine_case", angle=40)
        # plano de junta del cárter (línea mecanizada)
        bm = bmesh.new()
        zj = e['joint_z']
        ys = [p[0] for p in e['case']]
        for s in (-1, 1):
            add_box(bm, (0.003, max(ys) - min(ys) - 0.05, 0.006), M.Translation((s * (hw + 0.0005), (max(ys) + min(ys)) / 2, zj)), 0.001)
        self.put("ENG_CaseJoint_001", bm, "MOTOR", "engine_machined")
        # bloque de cilindros (camisa de agua, costillas cosméticas)
        b0, b1 = e['blk']
        h0, h1 = e['head']
        k0, k1 = e['cam']
        bm = bmesh.new()
        add_box(bm, (W, D, b1 - b0), fr((b0 + b1) / 2), 0.01, 2)
        for i in range(5):
            t = b0 + 0.02 + (b1 - b0 - 0.035) * i / 4
            add_box(bm, (W + 0.007, D + 0.007, 0.0038), fr(t), 0.0012)
        self.put("ENG_CylinderBlock_001", bm, "MOTOR", "engine_case", angle=40)
        bm = bmesh.new()
        add_box(bm, (W + 0.014, D + 0.024, h1 - h0), fr((h0 + h1) / 2), 0.011, 2)
        self.put("ENG_CylinderHead_001", bm, "MOTOR", "engine_case", angle=40)
        bm = bmesh.new()
        add_box(bm, (W - 0.002, D - 0.010, k1 - k0), fr((k0 + k1) / 2), 0.017, 3)
        self.put("ENG_CamCover_001", bm, "MOTOR", "engine_cover", angle=40)
        # tornillería de la tapa de levas + pipas de bobina
        bm, bmc = bmesh.new(), bmesh.new()
        top = C + A * k1
        for i in range(n):
            x = (i - (n - 1) / 2) * pitch
            add_cyl(bmc, 0.017, 0.03, 24, frame(top + X * x + A * 0.012, A))
            add_box(bmc, (0.022, 0.03, 0.018), frame(top + X * x + A * 0.03 - P * 0.012, A), 0.004)
            for pp in (-1, 1):
                add_hex(bm, top + X * x + P * pp * (D / 2 - 0.018) + A * 0.0005, A, 0.0042, 0.005)
        for s in (-1, 1):
            for pp in (-1, 1):
                add_hex(bm, top + X * s * (W / 2 - 0.016) + P * pp * (D / 2 - 0.02), A, 0.0042, 0.005)
        self.put("ENG_CamCoverBolts_001", bm, "MOTOR", "zinc", angle=60)
        self.put("ENG_IgnitionCoils_001", bmc, "MOTOR", "black_plastic", angle=40)
        # lumbreras de escape
        kp, ka = e.get('port_dir', (0.9, -0.45))
        pd = (P * kp + A * ka).normalized()
        self.ports = [(C + A * (h0 + (h1 - h0) * 0.45) + P * (D / 2 + 0.012) + X * ((i - (n - 1) / 2) * pitch), pd) for i in range(n)]
        # admisión: cuerpos de aceleración hacia la caja de aire (bajo el depósito)
        bm, bma = bmesh.new(), bmesh.new()
        ab = V(e['airbox'][:3])
        for i in range(n):
            x = (i - (n - 1) / 2) * pitch
            a = C + A * (h0 + 0.035) - P * (D / 2 + 0.006) + X * x
            b = V((x * 0.85, ab.y + 0.03, ab.z - e['airbox'][5] / 2 + 0.01))
            add_between(bm, a, b, 0.023, 24)
            add_lathe(bm, [(0.024, 0.0), (0.03, 0.0), (0.03, 0.012), (0.024, 0.012)], 24, frame(a.lerp(b, 0.5), b - a), closed=True)
        self.put("ENG_ThrottleBodies_001", bm, "MOTOR", "alu_machined", angle=40)
        sx, sy, sz = e['airbox'][3:]
        add_box(bma, (sx, sy, sz), M.Translation(ab), 0.03, 3)
        self.put("ENG_Airbox_001", bma, "MOTOR", "black_plastic")
        self.carb_top = ab + V((0, sy / 2, 0))
        # tapas laterales: alternador (izq.), embrague (der.), piñón (izq.)
        y, z, r = e['cover_l']
        cl = V((-(hw + 0.002), y, z))
        bm, bmb, bmm = bmesh.new(), bmesh.new(), bmesh.new()
        add_lathe(bm, [(0.0005, 0.034), (r * 0.45, 0.032), (r * 0.85, 0.022), (r, 0.008), (r + 0.002, 0.0)], 64, frame(cl, -X))
        self.bolt_ring(bmb, cl - X * 0.012, -X, r - 0.009, 9, a0=0.2)
        y, z, r = e['cover_r']
        cr = V((hw + 0.002, y, z))
        add_lathe(bm, [(0.0005, 0.04), (r * 0.5, 0.038), (r * 0.88, 0.027), (r, 0.01), (r + 0.002, 0.0)], 72, frame(cr, X))
        add_lathe(bmm, [(0.0005, 0.044), (0.036, 0.0425), (0.04, 0.037), (0.041, 0.03)], 48, frame(cr + X * 0.0005, X))
        self.bolt_ring(bmb, cr + X * 0.014, X, r - 0.01, 11, a0=0.1)
        y, z, ry, rz = e['spr_cover']
        sc = V((-(hw + 0.008), y, z))
        add_prism(bm, ellipse2d(0, 0, ry, rz, 40), 0.016, frame(sc, -X, (0, 1, 0)), 0.005, 2)
        self.bolt_ring(bmb, sc - X * 0.009, -X, min(ry, rz) - 0.008, 4, a0=0.6)
        self.put("ENG_SideCovers_001", bm, "MOTOR", "engine_cover", angle=35)
        self.put("ENG_ClutchCoverMachined_001", bmm, "MOTOR", "engine_machined", angle=35)
        self.put("ENG_CoverBolts_001", bmb, "MOTOR", "zinc", angle=60)
        # bomba de agua y filtro de aceite
        bm = bmesh.new()
        y, z = e['water_pump']
        wp = V((-(hw + 0.004), y, z))
        add_lathe(bm, [(0.0005, 0.026), (0.03, 0.024), (0.036, 0.008), (0.038, 0.0)], 40, frame(wp, -X))
        self.water_pump = wp - X * 0.02
        self.put("ENG_WaterPump_001", bm, "MOTOR", "engine_cover")
        bm = bmesh.new()
        fx, fy, fz, dy, dz = e['oil_filter']
        fd = V((0, dy, dz)).normalized()
        add_lathe(bm, [(0.0005, 0.0), (0.031, 0.0)] + [(0.0335 + (0.0018 if k % 2 else 0.0), 0.004 + k * 0.0042) for k in range(16)]
                  + [(0.03, 0.074), (0.0005, 0.076)], 48, frame(V((fx, fy, fz)), fd))
        self.put("ENG_OilFilter_001", bm, "MOTOR", "black_powder", angle=40)
        # eje del selector
        y, z = e['shift_shaft']
        self.shift_shaft = V((-(hw + 0.02), y, z))
        self.case_hw = hw
        self.case_front = max(p[0] for p in e['case'])
        self.case_rear = min(p[0] for p in e['case'])
        self.case_bot = min(p[1] for p in e['case'])
        self.head_front = C + A * h1 + P * (D / 2)
        self.mounts["EngineMount"] = C

    # ================================================================ REFRIGERACIÓN
    def radiator(self):
        r = self.c['rad']
        b = V((0, r['y_bot'], r['z_bot']))
        t = V((0, r['y_top'], r['z_top']))
        up = (t - b).normalized()
        L = (t - b).length
        cen = (t + b) / 2
        F = V((0, up.z, -up.y))
        w, th = r['w'], r['th']
        bm = bmesh.new()
        add_box(bm, (w, th, L), frame(cen, up, X), 0.002)
        self.put("COL_RadiatorCore_001", bm, "REFRIGERACION", "radiator_core")
        bm = bmesh.new()
        for s in (-1, 1):
            add_box(bm, (0.026, th + 0.012, L + 0.012), frame(cen + X * s * (w / 2 + 0.013), up, X), 0.005, 2)
        for k in (-1, 1):
            add_box(bm, (w + 0.05, th + 0.006, 0.01), frame(cen + up * k * (L / 2 + 0.004), up, X), 0.003)
        fr_, fg = r.get('fan_r', 0.105), r.get('fan_gap', 0.018)
        add_lathe(bm, [(0.0005, -0.006), (fr_ - 0.007, -0.006), (fr_, 0.0), (fr_, 0.006), (0.0005, 0.006)], 48,
                  frame(cen - F * (th / 2 + fg) + up * 0.02, -F))
        self.put("COL_RadiatorFrame_Fan_001", bm, "REFRIGERACION", "black_powder")
        # manguitos: superior al termostato, inferior a la bomba de agua
        hf = self.head_front
        bm = bmesh.new()
        a = cen + up * (L / 2 - 0.03) + X * (-(w / 2 + 0.02))
        add_sweep(bm, catmull([a, a - F * 0.05 + X * 0.02, hf + V((-0.06, 0.03, 0.02)), hf + V((-0.05, -0.005, 0.0))], 8), 0.0135, 16)
        a2 = cen - up * (L / 2 - 0.03) + X * (-(w / 2 + 0.02))
        wp = self.water_pump
        add_sweep(bm, catmull([a2, a2 - F * 0.05, V((wp.x - 0.01, (a2.y + wp.y) / 2 + 0.03, (a2.z + wp.z) / 2 - 0.02)), wp + V((0, 0.03, 0.0))], 8), 0.0135, 16)
        self.put("COL_Hoses_001", bm, "REFRIGERACION", "rubber")
        bm = bmesh.new()
        for p in (a - F * 0.05 + X * 0.02, a2 - F * 0.05):
            add_lathe(bm, [(0.0145, 0.0), (0.0175, 0.0), (0.0175, 0.008), (0.0145, 0.008)], 24, frame(p, F), closed=True)
        self.put("COL_HoseClamps_001", bm, "REFRIGERACION", "zinc")
        self.rad = dict(cen=cen, up=up, F=F, L=L, w=w)

    # ================================================================ CHASIS DE DOBLE VIGA FUNDIDO
    def frame(self):
        c, f = self.c, self.c['spar']
        P = self.PIVOT
        bm = bmesh.new()
        hb, ht = self.head_pt(self.t_low - 0.012), self.head_pt(self.t_top + 0.012)
        add_between(bm, hb, ht, f['head_r'], 32)
        hm = (hb + ht) / 2
        add_box(bm, (f['head_w'], 0.075, (ht - hb).length * 0.92), frame(hm + self.NB * 0.035, self.D, X), 0.02, 3)
        for s in (-1, 1):
            pts = [V((s * x, y, z)) for y, z, x in f['pts']]
            rsweep(bm, pts, f['sizes'], up=(0, 0, 1), n=28 if self.hi else 16, ex=0.5, ez=0.55, sub=self.seg(10, 5))
            for a_, b_ in f.get('hangers', []):
                pa = V((s * a_[2], a_[0], a_[1]))
                pb = V((s * b_[2], b_[0], b_[1]))
                rsweep(bm, [pa, pa.lerp(pb, 0.5) + V((0, 0, -0.005)), pb], [(0.012, 0.022), (0.01, 0.018), (0.012, 0.02)],
                       up=(0, 0, 1), n=16, sub=4)
            prof = [(P.y + dy, P.z + dz) for dy, dz in f['plate']]
            add_prism(bm, prof, f['plate_t'], M.Translation((s * f['plate_x'], 0, 0)) @ SWAP, 0.009, 3)
            add_cyl(bm, 0.036, 0.014, 40, frame(V((s * (f['plate_x'] + f['plate_t'] / 2 + 0.006), P.y, P.z)), X))
        for y, z, r in f['cross']:
            add_between(bm, (-f['plate_x'], y, z), (f['plate_x'], y, z), r, 24)
        self.put("CHS_Frame_Deltabox_001", bm, "CHASIS", "frame", angle=35)
        # subchasis
        bm = bmesh.new()
        sx = f['sub_x']
        for s in (-1, 1):
            for rail in ('sub_upper', 'sub_lower'):
                pts = [V((s * sx, y, z)) for y, z in f[rail]]
                rsweep(bm, pts, [(0.011, 0.015)] * len(pts), up=(0, 0, 1), n=14, sub=6)
        for y, z in f['sub_cross']:
            add_between(bm, (-sx - 0.008, y, z), (sx + 0.008, y, z), 0.01, 14)
        self.put("CHS_Subframe_001", bm, "CHASIS", "subframe", angle=40)
        # tornillería del basculante y soportes de motor
        bm = bmesh.new()
        for s in (-1, 1):
            add_hex(bm, V((s * (f['plate_x'] + f['plate_t'] / 2 + 0.013), P.y, P.z)), X * s, 0.013, 0.01)
            for a_, b_ in f.get('hangers', []):
                add_hex(bm, V((s * (b_[2] + 0.012), b_[0], b_[1])), X * s, 0.0075, 0.007)
        self.put("CHS_Bolts_001", bm, "CHASIS", "zinc", angle=60)
        self.sj = V((0, c['sj_y'], c['rail_z']))

    # ================================================================ BASCULANTE, BIELETAS Y AMORTIGUADOR
    def arm_x(self):
        return self.c['swarm']['x_axle']

    def chain_x(self):
        return self.c['chain_x']

    def front_sprocket_pos(self, CX):
        y, z = self.c['eng']['sprocket']
        return V((CX, y, z))

    def arm_point(self, t, dz=0.0, x=0.0):
        P, sw = self.PIVOT, self.c['swarm']
        yE = sw['y_end']
        p = V((x, P.y + (yE - P.y) * t, P.z + (self.RA.z - P.z) * (t * (P.y - yE) / P.y if P.y else t) ))
        p.z = P.z + (self.RA.z - P.z) * ((P.y - p.y) / P.y)
        p.z += dz
        return p

    def swingarm_and_shocks(self):
        c, sw = self.c, self.c['swarm']
        P, RA = self.PIVOT, self.RA
        x0, x1 = sw['x_pivot'], sw['x_axle']
        bm = bmesh.new()
        for s in (-1, 1):
            pts = []
            for t, dz in sw['path']:
                x = x0 + (x1 - x0) * min(1.0, t)
                pts.append(self.arm_point(t, dz, s * x))
            rsweep(bm, pts, sw['sizes'], up=(0, 0, 1), n=24 if self.hi else 14, ex=0.5, ez=0.6, sub=self.seg(10, 5))
        add_between(bm, (-x0 - 0.01, P.y, P.z), (x0 + 0.01, P.y, P.z), 0.032, 32)
        yb = P.y + (sw['y_end'] - P.y) * sw['brace_t']
        zb = P.z + (RA.z - P.z) * ((P.y - yb) / P.y) + sw['brace_dz']
        xb = x0 + (x1 - x0) * sw['brace_t']
        rsweep(bm, [V((-xb, yb, zb)), V((0, yb, zb + 0.008)), V((xb, yb, zb))], [(0.032, 0.03)] * 3, up=(0, 0, 1), n=20, sub=6)
        # soporte de bieleta bajo el basculante
        rp = V((0, sw['rocker_pivot'][0], sw['rocker_pivot'][1]))
        for s in (-1, 1):
            add_prism(bm, [(rp.y + 0.03, rp.z - 0.012), (rp.y - 0.03, rp.z - 0.012), (yb - 0.02, zb - 0.02), (yb + 0.05, zb - 0.02)],
                      0.008, M.Translation((s * 0.03, 0, 0)) @ SWAP, 0.002)
        self.put("CHS_Swingarm_001", bm, "CHASIS", "swingarm", angle=35)
        # tensores de cadena en las punteras
        bm = bmesh.new()
        for s in (-1, 1):
            x = x1 * s
            add_box(bm, (0.03, 0.045, 0.052), M.Translation((x, -0.02, RA.z)), 0.006, 2)
            add_between(bm, (x, -0.045, RA.z), (x, -0.075, RA.z), 0.0045, 8)
            add_hex(bm, (x, -0.075, RA.z), (0, -1, 0), 0.006, 0.006, False)
        self.put("CHS_ChainAdjusters_001", bm, "CHASIS", "alu_machined")
        # patín de cadena
        bm = bmesh.new()
        cx = self.chain_x()
        a, b = self.arm_point(0.05, sw['sizes'][0][1] + 0.004, cx), self.arm_point(0.38, sw['sizes'][1][1] + 0.004, cx * 1.02)
        add_box(bm, (0.024, (b - a).length, 0.008), frame((a + b) / 2, b - a, (0, 0, 1)), 0.003)
        self.put("CHS_ChainSlider_001", bm, "CHASIS", "black_plastic")
        # bieletas
        Lw = V((0, sw['shock_bot'][0], sw['shock_bot'][1]))
        Uw = V((0, sw['shock_top'][0], sw['shock_top'][1]))
        rod = V((0, sw['rocker_rod'][0], sw['rocker_rod'][1]))
        fr_ = V((0, sw['rod_frame'][0], sw['rod_frame'][1]))
        bm = bmesh.new()
        for s in (-1, 1):
            tri = [(Lw.y, Lw.z), (rp.y, rp.z), (rod.y, rod.z)]
            cy = sum(p[0] for p in tri) / 3
            cz = sum(p[1] for p in tri) / 3
            fat = [(cy + (py - cy) * 1.25, cz + (pz - cz) * 1.25) for py, pz in tri]
            add_prism(bm, fat, 0.007, M.Translation((s * 0.022, 0, 0)) @ SWAP, 0.003, 2)
            add_between(bm, rod + X * s * 0.034, fr_ + X * s * 0.034, 0.0085, 12)
        for p in (Lw, rp, rod, fr_):
            add_between(bm, p - X * 0.045, p + X * 0.045, 0.0075, 12)
        self.put("SUS_Linkage_001", bm, "SUSPENSION", "alu_black")
        self.shock(Lw, Uw)

    def shock(self, Lw, Uw):
        sw = self.c['swarm']
        ax = (Uw - Lw).normalized()
        Ls = (Uw - Lw).length
        bmb, bms, bmsp, bmp = bmesh.new(), bmesh.new(), bmesh.new(), bmesh.new()
        add_cyl(bmb, 0.011, 0.028, 24, frame(Lw, X))
        add_cyl(bmb, 0.011, 0.028, 24, frame(Uw, X))
        bl = min(0.17, Ls * 0.56)
        add_lathe(bmb, [(0.0005, 0.0), (0.0225, 0.0), (0.0235, 0.01), (0.0235, bl - 0.03), (0.028, bl - 0.024), (0.028, bl),
                        (0.0005, bl + 0.002)], 40, frame(Uw - ax * (bl + 0.012), ax))
        if sw.get('reservoir'):
            add_between(bmb, Uw + X * 0.035 - ax * 0.16, Uw + X * 0.035 - ax * 0.05, 0.018, 32)
        add_between(bms, Lw + ax * 0.012, Uw - ax * (bl + 0.01), 0.0078, 20)
        add_lathe(bmp, [(0.012, 0), (0.035, 0), (0.035, 0.008), (0.012, 0.01)], 40, frame(Lw + ax * 0.03, ax), closed=True)
        add_lathe(bmp, [(0.023, 0), (0.036, 0), (0.036, 0.012), (0.023, 0.012)], 40, frame(Uw - ax * (bl - 0.02), ax), closed=True)
        add_helix(bmsp, Lw + ax * 0.04, Uw - ax * (bl - 0.008), 0.0295, 0.0062, max(4.0, (Ls - 0.15) / 0.026), 10, self.seg(30, 14))
        self.put("SUS_RearShock_Body_001", bmb, "SUSPENSION", "shock_body")
        self.put("SUS_RearShock_Shaft_001", bms, "SUSPENSION", "chrome")
        self.put("SUS_RearShock_Perches_001", bmp, "SUSPENSION", "alu_machined")
        self.put("SUS_RearShock_Spring_001", bmsp, "SUSPENSION", "spring", angle=60)

    # ================================================================ LLANTAS DE ALEACIÓN
    def cast_spokes(self, bm, rin, tag):
        c = self.c
        N = c.get('spokes', 10)
        tw = rad(c.get('spoke_twist', 0.0))
        r_hub = 0.074
        for i in range(N):
            a = 2 * pi * i / N
            p0 = V((0, r_hub * cos(a), r_hub * sin(a)))
            rm = (r_hub + rin) / 2
            pm = V((0, rm * cos(a + tw * 0.5), rm * sin(a + tw * 0.5)))
            p1 = V((0, (rin + 0.004) * cos(a + tw), (rin + 0.004) * sin(a + tw)))
            rsweep(bm, [p0, pm, p1], [(0.0115, 0.0145), (0.0082, 0.0105), (0.0072, 0.0112)], up=(1, 0, 0), n=14 if self.hi else 8,
                   ex=0.75, ez=0.7, sub=self.seg(6, 3))
        add_lathe(bm, [(0.034, -0.046), (0.072, -0.034), (0.079, -0.012), (0.079, 0.012), (0.072, 0.034), (0.034, 0.046)], 64,
                  frame((0, 0, 0), X, (0, 0, 1)), closed=True)

    # ================================================================ FRENOS: DISCOS FLOTANTES Y PINZAS RADIALES
    def disc(self, tag, axle, x, R, band, holes, rows=3, floating=True):
        bm = bmesh.new()
        add_prism(bm, circle2d(0, 0, R, 180 if self.hi else 72), 0.005, frame((x, 0, 0), X, (0, 0, 1)), 0.0006, 1)
        o = self.put(f"WHL_{tag}Disc_001", bm, "RUEDAS", "disc_steel", angle=30)
        o.location = axle
        cut = bmesh.new()
        add_cyl(cut, R - band, 0.02, 96, frame((x, 0, 0), X))
        if self.hi:
            for i in range(holes):
                for k in range(rows):
                    a = 2 * pi * i / holes + k * (pi / holes) * 0.66
                    rr = R - band * (0.22 + 0.56 * k / max(rows - 1, 1))
                    add_cyl(cut, 0.0027, 0.02, 12, frame((x, rr * cos(a), rr * sin(a)), X))
        co = obj(f"{self.P}_WHL_{tag}DiscCutter", cut, self.C["RUEDAS"], None, smooth=False)
        co.location = axle
        co.hide_render = co.hide_viewport = True
        bmod = o.modifiers.new("Taladros", 'BOOLEAN')
        bmod.operation = 'DIFFERENCE'
        bmod.object = co
        bmod.solver = 'EXACT'
        self.parts[f"_cut_{tag}"] = co
        # campana / araña con remaches flotantes
        rin = R - band
        bm = bmesh.new()
        arms = self.c['brk'].get('arms', 6 if floating else 5)
        xc = x + (0.004 if x > 0 else -0.004)
        add_lathe(bm, [(0.042, -0.003), (0.064, -0.003), (0.064, 0.003), (0.042, 0.003)], 48, frame((xc, 0, 0), X), closed=True)
        for i in range(arms):
            a = 2 * pi * i / arms
            p0 = V((xc, 0.058 * cos(a), 0.058 * sin(a)))
            p1 = V((xc, rin * 1.015 * cos(a + 0.08), rin * 1.015 * sin(a + 0.08)))
            rsweep(bm, [p0, p0.lerp(p1, 0.5), p1], [(0.011, 0.003), (0.008, 0.003), (0.01, 0.003)], up=(1, 0, 0), n=12, ex=0.6, ez=0.4, sub=4)
        self.put(f"WHL_{tag}DiscCarrier_001", bm, "RUEDAS", "carrier", angle=30).location = axle
        if floating:
            bm = bmesh.new()
            for i in range(10):
                a = 2 * pi * i / 10 + pi / 10
                p = V((x, rin * 1.005 * cos(a), rin * 1.005 * sin(a)))
                add_lathe(bm, [(0.0005, -0.006), (0.0068, -0.006), (0.0068, -0.003), (0.0052, -0.0025), (0.0052, 0.0025),
                               (0.0068, 0.003), (0.0068, 0.006), (0.0005, 0.006)], 16, frame(p, X))
            self.put(f"WHL_{tag}DiscButtons_001", bm, "RUEDAS", "alu_polish", angle=60).location = axle

    def caliper(self, bm, bmh, center, rdir, tdir, x_disc, length, height, half_t, pistons, outer_sign):
        """Pinza de pistones opuestos: dos mitades a cada lado del disco unidas por el puente exterior."""
        for s in (-1, 1):
            add_box(bm, (half_t, height, length), frame(center + X * s * (half_t / 2 + 0.0045), tdir, X), 0.007, 3)
        add_box(bm, (2 * half_t + 0.009, 0.016, length * 0.82), frame(center + rdir * (height / 2 - 0.004), tdir, X), 0.005, 2)
        for k in range(pistons):
            off = (k - (pistons - 1) / 2) * (length * 0.42)
            p = center + tdir * off + X * outer_sign * (half_t + 0.0045)
            add_lathe(bm, [(0.0005, 0.0), (0.0135, 0.0), (0.0128, 0.006), (0.009, 0.008), (0.0005, 0.0085)], 24, frame(p, X * outer_sign))
        for k in (-1, 1):
            add_hex(bmh, center + tdir * k * length * 0.38 + rdir * (height / 2 + 0.004) + X * x_disc * 0, rdir, 0.0055, 0.006)
        add_between(bmh, center + rdir * (height / 2 + 0.006) - X * (half_t + 0.006), center + rdir * (height / 2 + 0.006) + X * (half_t + 0.006), 0.0028, 8)

    def brakes(self):
        c, b = self.c, self.c['brk']
        FA, RA = self.FA, self.RA
        sides = (-1, 1) if b['f_dual'] else (1,)
        for s in sides:
            self.disc(f"Front{'L' if s < 0 else 'R'}", FA, s * b['f_x'], b['f_r'], b['f_band'], b['f_holes'], b.get('f_rows', 3))
        self.disc("Rear", RA, b['r_x'], b['r_r'], b['r_band'], b['r_holes'], b.get('r_rows', 2), floating=False)
        bm, bmh = bmesh.new(), bmesh.new()
        ang = rad(b['f_ang'])
        rc = b['f_r'] - b['f_band'] / 2
        rdir = V((0, -cos(ang), sin(ang)))
        tdir = V((0, sin(ang), cos(ang)))
        for s in sides:
            x = s * b['f_x']
            cen = FA + rdir * rc + X * x
            self.caliper(bm, bmh, cen, rdir, tdir, x, 0.108, 0.05, 0.023, 2, s)
            # orejetas de anclaje radial a la botella de la horquilla
            foot = self.fork_pt(0.03, s * c['fork_x'])
            for k in (-1, 1):
                lug = cen + tdir * k * 0.042 + rdir * 0.03 + X * s * 0.012
                add_between(bm, lug, foot + V((0, -0.025, 0.02 + 0.035 * k)), 0.009, 12)
                add_hex(bmh, lug + rdir * 0.006, rdir, 0.0065, 0.008)
        self.put("WHL_Calipers_Front_001", bm, "RUEDAS", "caliper", angle=35)
        self.put("WHL_CaliperHardware_Front_001", bmh, "RUEDAS", "zinc", angle=60)
        bm, bmh = bmesh.new(), bmesh.new()
        ang = rad(b['r_ang'])
        rc = b['r_r'] - b['r_band'] / 2
        rdir = V((0, cos(ang), sin(ang)))
        tdir = V((0, -sin(ang), cos(ang)))
        cen = RA + rdir * rc + X * b['r_x']
        add_box(bm, (0.026, 0.045, 0.075), frame(cen + X * 0.017, tdir, X), 0.008, 3)
        add_box(bm, (0.01, 0.04, 0.07), frame(cen - X * 0.011, tdir, X), 0.004, 2)
        add_box(bm, (0.036, 0.014, 0.06), frame(cen + rdir * 0.024 + X * 0.003, tdir, X), 0.004, 2)
        # soporte de pinza con brazo de reacción al basculante
        br = cen + X * (0.03) - rdir * 0.02
        arm = self.arm_point(0.25, -0.03, self.c['swarm']['x_axle'])
        add_prism(bmh, [(0.0, 0.0), (0.03, -0.02), (0.05, 0.03), (0.0, 0.05)], 0.006, frame(br, X, (0, 1, 0)), 0.002)
        add_between(bmh, br + V((0, 0.02, 0)), arm + V((0, 0, -0.01)), 0.0055, 10)
        self.put("WHL_Calipers_Rear_001", bm, "RUEDAS", "caliper", angle=35)
        self.put("WHL_CaliperHardware_Rear_001", bmh, "RUEDAS", "alu_black", angle=40)

    # ================================================================ ESCAPE BAJO EL MOTOR
    def exhaust(self):
        ex = self.c['exh']
        for i, (port, pd) in enumerate(self.ports):
            ctrl = [port, port + pd * 0.04] + [V((port.x * kx + dx, y, z)) for kx, dx, y, z in ex['header']]
            self.pipe(ctrl, [ex['hdr_r']] * len(ctrl), heat_peak=0.10, name=f"EXH_Header{i + 1}", welds=(i == 1))
        cx, cy, cz, sx, sy, sz = ex['collector']
        bm = bmesh.new()
        add_box(bm, (sx, sy, sz), M.Translation((cx, cy, cz)), min(sx, sy, sz) * 0.42, 4)
        self.put("EXH_Collector_Catalyst_001", bm, "ESCAPE", "exhaust_black", angle=40)
        bm = bmesh.new()
        for i, (port, pd) in enumerate(self.ports):
            p = V((port.x * ex['header'][-1][0] + ex['header'][-1][1], ex['header'][-1][2], ex['header'][-1][3]))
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
        rings = [ring_se(pts[-1] + d * k, S, U, w + 0.002 - k * 0.15, h + 0.002 - k * 0.15, h + 0.002 - k * 0.15, 32, 0.55, 0.6)
                 for k in (-0.012, 0.0, 0.006)]
        bridge_rings(bm, rings)
        for k in (-1, 1):
            tp = pts[-1] + d * 0.004 + U * k * h * 0.42
            add_lathe(bmt, [(0.0005, 0.0), (0.017, 0.0), (0.0185, 0.01), (0.0185, 0.034), (0.016, 0.036)], 32, frame(tp, d))
        self.put("EXH_MufflerEndCap_001", bm, "ESCAPE", "titanium_brushed", angle=40)
        self.put("EXH_Tips_001", bmt, "ESCAPE", "alu_polish", angle=40)
        self.mounts["ExhaustMount"] = V((cx, cy, cz))

    # ================================================================ CARROCERÍA
    def bodywork(self):
        b = self.c['body']
        for name, spec in b['panels'].items():
            for s in (-1, 1):
                bm = bmesh.new()
                panel(bm, spec['top'], spec['bot'], spec['xt'], spec['xb'], s, spec.get('bulge', 0.0), nu=self.seg(28, 14),
                      nv=self.seg(12, 6))
                o = self.put(f"BDY_{name}_{'R' if s > 0 else 'L'}_001", bm, "CARROCERIA", spec['mat'])
                self.solid(o, spec.get('th', 0.003), 1)
        # guardabarros delantero corto
        ff = b['f_fender']
        o = self.fender("BDY_FenderFront_001", self.FA, self.rF + ff['gap'], self.c['f_w'] + ff['extra_w'], ff['a0'], ff['a1'])
        o.data.materials.clear()
        o.data.materials.append(self.MAT[ff['mat']])
        bm = bmesh.new()
        for s in (-1, 1):
            foot = self.fork_pt(0.12, s * self.c['fork_x'])
            a = self.FA + V((s * (self.c['f_w'] / 2 + 0.012), -0.04, self.rF + ff['gap'] - 0.01))
            add_box(bm, (0.006, 0.05, (foot - a).length + 0.02), frame((a + foot) / 2, foot - a, (0, 1, 0)), 0.002)
        self.put("BDY_FenderFrontStays_001", bm, "CARROCERIA", ff['mat'])
        # guardabarros trasero del basculante + portamatrículas + intermitentes
        h = b['hugger']
        o = self.fender("BDY_RearHugger_001", self.RA, self.rR + h['gap'], self.c['r_w'] + h['extra_w'], h['a0'], h['a1'])
        o.data.materials.clear()
        o.data.materials.append(self.MAT[h['mat']])
        bm, bmp, bml = bmesh.new(), bmesh.new(), bmesh.new()
        a1 = rad(h['a1'])
        tip = self.RA + V((0, (self.rR + h['gap']) * cos(a1), (self.rR + h['gap']) * sin(a1)))
        if h.get('plate_from'):                     # portamatrículas colgado del colín (deportivas)
            tip = V((0, h['plate_from'][0], h['plate_from'][1]))
        pc = V((0, h['plate'][0], h['plate'][1]))
        rsweep(bm, [tip, tip.lerp(pc, 0.5) + V((0, 0, 0.01)), pc + V((0, 0.02, 0.05))], [(0.04, 0.008), (0.035, 0.007), (0.05, 0.007)],
               up=(0, 0, 1), n=16, sub=6)
        tilt = rad(h['plate'][2])
        nrm = V((0, -cos(tilt), sin(tilt)))
        add_box(bmp, (0.18, 0.003, 0.13), frame(pc, V((0, sin(tilt), cos(tilt))), X), 0.004)
        add_box(bm, (0.19, 0.008, 0.14), frame(pc + nrm * 0.006, V((0, sin(tilt), cos(tilt))), X), 0.006)
        for s in (-1, 1):
            ip = tip.lerp(pc, 0.35) + V((s * 0.085, 0, 0.02))
            add_between(bm, ip - V((s * 0.06, 0, 0)), ip, 0.005, 10)
            add_box(bml, (0.035, 0.018, 0.014), frame(ip + V((s * 0.015, 0, 0)), X, (0, 0, 1)), 0.005, 2)
        self.put("BDY_PlateHolder_001", bm, "CARROCERIA", h['mat'])
        self.put("BDY_LicensePlate_001", bmp, "CARROCERIA", "plate")
        self.put("LGT_RearIndicators_001", bml, "LUCES", "led_amber")
        # cubrecadena
        bm = bmesh.new()
        cx = self.chain_x()
        a, bb = self.arm_point(0.12, 0.06, cx - 0.004), self.arm_point(0.6, 0.05, cx - 0.004)
        add_box(bm, (0.004, (bb - a).length, 0.04), frame((a + bb) / 2, bb - a, (0, 0, 1)), 0.0015)
        self.put("BDY_ChainGuard_001", bm, "CARROCERIA", "black_plastic")

    # ================================================================ ASIENTOS Y COLÍN
    def seat(self):
        b = self.c['body']
        for key, mat, name in (('seat_rider', 'leather', 'BDY_SeatRider_001'), ('seat_pillion', 'leather', 'BDY_SeatPillion_001'),
                               ('tail', b.get('tail_mat', 'accent'), 'BDY_TailCowl_001')):
            smp = b[key]
            bm = bmesh.new()
            loft_y(bm, [(y, zc, w, hu, hd, ex, ez) for y, zc, w, hu, hd, ex, ez in smp], n=self.seg(40, 20))
            self.put(name, bm, "CARROCERIA", mat, subsurf=2 if self.hi else 1)
        # costura perimetral del asiento del piloto
        if self.hi:
            bm, bms = bmesh.new(), bmesh.new()
            smp = b['seat_rider']
            for s in (-1, 1):
                edge = [V((s * (w * 0.86), y, zc + hu * 0.55)) for y, zc, w, hu, hd, ex, ez in smp[1:-1]]
                path = catmull(edge, 6)
                add_sweep(bm, path, 0.0024, 8)
                for i in range(len(path) - 1):
                    a, c_ = path[i], path[i + 1]
                    nst = int((c_ - a).length / 0.009)
                    for j in range(nst):
                        p = a.lerp(c_, (j + 0.5) / max(nst, 1)) + V((-s * 0.007, 0, 0.003))
                        add_cyl(bms, 0.0009, 0.005, 6, frame(p, c_ - a))
            self.put("BDY_SeatPiping_001", bm, "CARROCERIA", "leather")
            self.put("BDY_SeatStitches_001", bms, "CARROCERIA", "stitch", angle=80)
        smp = b['seat_rider']
        mid = smp[len(smp) // 2]
        self.mounts["SeatMount"] = V((0, mid[0], mid[1] + mid[3]))
        tl = b['tail_light']
        bm, bml = bmesh.new(), bmesh.new()
        add_box(bml, (tl[2], 0.012, tl[3]), M.Translation((0, tl[0], tl[1])), 0.003, 2)
        add_box(bm, (tl[2] + 0.008, 0.008, tl[3] + 0.008), M.Translation((0, tl[0] - 0.007, tl[1])), 0.004, 2)
        self.put("LGT_TailLight_001", bml, "LUCES", "led_tail")
        self.put("LGT_TailLens_001", bm, "LUCES", "glass")

    # ================================================================ FARO LED, DRL Y TABLERO TFT
    def lights(self):
        hl = self.c['hl']
        hp = self.head_pt(self.t_low + hl['t']) + (-self.NB) * hl['fwd'] + V((0, 0, hl['dz']))
        F = V((0, 1, -0.06)).normalized()
        U = X.cross(F).normalized()
        if U.z < 0:
            U = -U
        w, h, d = hl['w'], hl['h'], hl['depth']
        bm = bmesh.new()
        rings = []
        for k in range(9):
            t = k / 8
            sc = 0.55 + 0.45 * math.sin(t * pi / 2)
            rings.append(ring_se(hp - F * d * (1 - t), X, U, w * sc, h * sc, h * 0.85 * sc, self.seg(40, 20), 0.55, 0.62))
        bridge_rings(bm, rings, caps=True)
        self.put("LGT_HeadlightHousing_001", bm, "LUCES", hl['mat'], subsurf=1)
        # visera superior (ceja)
        bm = bmesh.new()
        brow = [hp + F * 0.004 + U * (h * 0.98) + X * x for x in (-w * 0.95, -w * 0.4, 0, w * 0.4, w * 0.95)]
        brow = [p + U * (-0.012 * (abs(p.x) / w) ** 2) for p in brow]
        rsweep(bm, brow, [(0.012, 0.006)] * 5, up=tuple(F), n=12, sub=6)
        self.put("LGT_HeadlightBrow_001", bm, "LUCES", hl.get('brow_mat', 'paint'))
        # proyector principal
        pc = hp + F * 0.002 + U * hl['proj_z']
        R = hl['proj_r']
        bm = bmesh.new()
        add_lathe(bm, [(0.0005, 0.006), (R * 0.6, 0.004), (R, 0.0)], 48, frame(pc, F))
        self.put("LGT_ProjectorLens_001", bm, "LUCES", "glass")
        bm = bmesh.new()
        add_lathe(bm, [(R + 0.001, 0.002), (R + 0.006, 0.0), (R + 0.006, -0.03), (R * 0.6, -0.04), (0.0005, -0.042)], 48, frame(pc, F))
        self.put("LGT_ProjectorBezel_001", bm, "LUCES", "chrome")
        bm = bmesh.new()
        add_cyl(bm, R * 0.5, 0.004, 32, frame(pc - F * 0.03, F))
        self.put("LGT_ProjectorLED_001", bm, "LUCES", "led_white")
        # DRL en V (luz de posición)
        bm = bmesh.new()
        for s in (-1, 1):
            a = rad(hl['drl_ang'])
            dirv = (X * s * cos(a) + U * sin(a)).normalized()
            cen = hp + F * 0.004 + U * hl['drl_z'] + X * s * hl['drl_x']
            add_box(bm, (0.007, 0.007, hl['drl_len']), frame(cen, dirv, F), 0.0025, 2)
        self.put("LGT_DRL_001", bm, "LUCES", "led_drl")
        # soportes a las barras de horquilla
        bm = bmesh.new()
        for s in (-1, 1):
            tube = self.fork_pt(self.t_low - 0.02, s * self.c['fork_x'])
            a = hp - F * d * 0.6 + X * s * w * 0.8
            add_box(bm, (0.006, 0.03, (tube - a).length + 0.02), frame((a + tube) / 2, tube - a, (0, 0, 1)), 0.002)
        self.put("LGT_HeadlightBrackets_001", bm, "LUCES", "alu_black")
        # tablero TFT sobre la tija
        bm, bms = bmesh.new(), bmesh.new()
        tp = self.head_pt(self.t_top + 0.03) + (-self.NB) * hl['tft_fwd'] + V((0, 0, 0.04))
        tn = V((0, -0.45, 1.0)).normalized()
        add_box(bm, (0.13, 0.035, 0.085), frame(tp, tn.cross(X).normalized(), X), 0.008, 2)
        add_box(bms, (0.11, 0.002, 0.068), frame(tp + tn * 0.0, tn.cross(X).normalized(), X) @ M.Translation((0, -0.0175, 0)), 0.001)
        self.put("ACC_Dash_TFT_001", bm, "CONTROLES", "black_plastic")
        self.put("ACC_Dash_Screen_001", bms, "CONTROLES", "screen")
        # intermitentes delanteros
        bm = bmesh.new()
        for y, z, x in hl.get('ind', []):
            for s in (-1, 1):
                add_box(bm, (0.032, 0.02, 0.014), M.Translation((s * x, y, z)), 0.006, 2)
        self.put("LGT_FrontIndicators_001", bm, "LUCES", "led_amber")

    # ================================================================ MANDOS, ESTRIBERAS Y ESPEJOS
    def extras(self):
        r = self.c['rearsets']
        bm, bmp, bmh = bmesh.new(), bmesh.new(), bmesh.new()
        py, pz = r['peg']
        for s in (-1, 1):
            x = s * r['x']
            prof = [(py + dy, pz + dz) for dy, dz in r['plate']]
            add_prism(bm, prof, 0.008, M.Translation((x, 0, 0)) @ SWAP, 0.0025, 2)
            add_lathe(bmp, [(0.0005, 0.0)] + [(0.0105 + (0.0014 if k % 2 else 0.0), 0.004 + k * 0.0045) for k in range(15)]
                      + [(0.012, 0.072), (0.0005, 0.074)], 24, frame(V((x, py, pz)), V((s, -0.1, 0))))
            ppy, ppz, ppx = r['pillion']
            hx = s * ppx
            ha = V((s * self.c['spar']['sub_x'], r['pillion_mount'][0], r['pillion_mount'][1]))
            hb = V((hx, ppy, ppz))
            rsweep(bmh, [ha, ha.lerp(hb, 0.5) + V((0, 0, -0.01)), hb], [(0.009, 0.018), (0.008, 0.015), (0.01, 0.016)], up=(0, 0, 1),
                   n=14, sub=5)
            add_lathe(bmp, [(0.0005, 0.0), (0.011, 0.0), (0.011, 0.06), (0.0005, 0.062)], 20, frame(hb, V((s, 0, 0))))
        self.put("CHS_RearSets_001", bm, "CHASIS", "frame")
        self.put("CHS_Footpegs_001", bmp, "CHASIS", "rubber")
        self.put("CHS_PillionHangers_001", bmh, "CHASIS", "frame")
        # pedal de cambio (izq.) y freno trasero (der.) con bomba
        bm = bmesh.new()
        ss = self.shift_shaft
        toe = V((-(r['x'] + 0.035), py + 0.085, pz + 0.01))
        add_between(bm, ss, ss + V((-0.008, 0, 0)), 0.012, 16)
        add_sweep(bm, [ss + V((-0.004, 0, 0)), ss.lerp(toe, 0.5) + V((-0.01, 0, -0.03)), toe], 0.0055, 10)
        add_lathe(bm, [(0.0005, 0.0), (0.009, 0.0), (0.009, 0.035), (0.0005, 0.036)], 16, frame(toe, (-1, 0, 0)))
        bp = V((r['x'] + 0.012, py, pz))
        pad = V((r['x'] + 0.03, py + 0.125, pz - 0.02))
        add_sweep(bm, [bp, bp.lerp(pad, 0.5) + V((0, 0, -0.03)), pad], 0.006, 10)
        add_box(bm, (0.03, 0.035, 0.012), M.Translation(pad), 0.004)
        add_between(bm, V((r['x'] - 0.01, py - 0.03, pz + 0.02)), V((r['x'] - 0.01, py - 0.05, pz + 0.13)), 0.011, 20)
        self.put("ACC_Pedals_001", bm, "CONTROLES", "alu_black")
        # caballete lateral (izq., plegado)
        bm = bmesh.new()
        st = V((-(self.c['spar']['plate_x'] - 0.01), self.PIVOT.y + 0.04, self.PIVOT.z - 0.13))
        add_sweep(bm, [st, st + V((-0.025, -0.12, -0.02)), st + V((-0.03, -0.25, -0.03))], 0.0105, 14)
        add_box(bm, (0.03, 0.05, 0.008), M.Translation(st + V((-0.03, -0.25, -0.04))), 0.003)
        self.put("CHS_SideStand_001", bm, "CHASIS", "black_powder")
        # espejos
        bm, bmg, bmi = bmesh.new(), bmesh.new(), bmesh.new()
        mr = self.c['mirrors']
        for s in (-1, 1):
            g0, d = self.grips[s]
            base = g0 - d * 0.035 + V((0, 0.02, 0.025))
            if self.c.get('mirror_base'):           # espejos anclados al carenado
                mb = self.c['mirror_base']
                base = V((s * mb[0], mb[1], mb[2]))
            head = V((s * mr[0], mr[1], mr[2]))
            add_sweep(bm, catmull([base, base + V((s * 0.015, 0.0, (head.z - base.z) * 0.55)), head - V((s * 0.025, -0.01, 0.015)), head], 6), 0.0055, 10)
            nrm = V((s * 0.25, -1, 0.1)).normalized()
            add_box(bm, (0.065, 0.13, 0.03), frame(head + V((s * 0.04, 0, 0.015)), nrm, (0, 0, 1)), 0.012, 3)
            add_box(bmg, (0.054, 0.115, 0.002), frame(head + V((s * 0.04, 0, 0.015)) + nrm * 0.0155, nrm, (0, 0, 1)), 0.008, 2)
            if self.c.get('mirror_ind'):            # intermitente integrado en la carcasa
                add_box(bmi, (0.012, 0.09, 0.008), frame(head + V((s * 0.04, 0, 0.015)) - nrm * 0.012 + V((s * 0.028, 0, 0)),
                                                       nrm, (0, 0, 1)), 0.003, 2)
        self.put("ACC_Mirrors_001", bm, "CONTROLES", "black_plastic")
        self.put("ACC_MirrorGlass_001", bmg, "CONTROLES", "chrome")
        if self.c.get('mirror_ind'):
            self.put("LGT_MirrorIndicators_001", bmi, "LUCES", "led_amber")
