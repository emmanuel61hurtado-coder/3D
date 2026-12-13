# Generador paramétrico de motocicletas (Blender 5.x) — familia RXQ.
# Moto mirando a +Y, Z arriba, +X derecha. Eje trasero en Y=0. 1 unidad = 1 m.
import bpy, bmesh, math
from mathutils import Vector as V, Matrix as M
from math import sin, cos, pi, radians as rad
from rxq_lib import *

SWAP = M(((0, 0, 1, 0), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1)))   # perfil (u=Y, v=Z) extruido en X

DEFAULT = dict(
    wb=1.36, rake=26.0, offs=0.034,
    f_rim=17, f_h=0.063, f_w=0.066, f_tread='street', f_blocks=30,
    r_rim=17, r_h=0.072, r_w=0.092, r_tread='street', r_blocks=34,
    wheels='spoke', head_z=0.97, head_len=0.19,
    fork='usd', fork_x=0.083, gaiters=False,
    swing=0.515, pivot_z=0.352, rear='mono',
    engine='2t', eng_dy=0.265, eng_z=0.33, eng_s=1.0,
    exhaust='chamber', intake='cone',
    rail_z=0.842, sj_y=0.655, tail_y=-0.15, tail_z=0.812, rail_w=0.085,
    tank=dict(y0=0.60, y1=1.05, top=[0.915, 0.972, 1.010, 1.022, 1.010, 0.975],
              wid=[0.085, 0.122, 0.142, 0.146, 0.130, 0.090], drop=0.062),
    seat='drag', seat_y0=-0.178, seat_y1=0.612,
    bars='clipon', light='none', f_fender='none', r_fender='none', plate=False,
    letter="RX 115", disc_f=0.110, disc_r=0.092,
    lod='hi',
)


class Bike:
    def __init__(self, cfg, MAT, root, prefix="RXQ"):
        self.c = c = {**DEFAULT, **cfg}
        self.c['tank'] = {**DEFAULT['tank'], **cfg.get('tank', {})}
        self.MAT, self.root, self.P = MAT, root, prefix
        self.parts = {}
        self.C = {k: new_col(f"{prefix}_{k}", root) for k in
                  ("CHASIS", "SUSPENSION", "MOTOR", "ESCAPE", "TRANSMISION", "RUEDAS", "CARROCERIA", "CONTROLES")}
        self.hi = c['lod'] == 'hi'
        self.Rbf = c['f_rim'] * 0.0254 / 2
        self.Rbr = c['r_rim'] * 0.0254 / 2
        self.rF = self.Rbf + c['f_h']
        self.rR = self.Rbr + c['r_h']
        self.RA = V((0, 0, self.rR))
        self.FA = V((0, c['wb'], self.rF))
        r = rad(c['rake'])
        self.D = V((0, -sin(r), cos(r)))
        self.NB = V((0, -cos(r), -sin(r)))
        self.t_top = (c['head_z'] - self.rF - self.NB.z * c['offs']) / self.D.z
        self.t_low = self.t_top - c['head_len']
        self.PIVOT = V((0, c['swing'], c['pivot_z']))
        s = c['eng_s']
        self.O = V((0, self.PIVOT.y + c['eng_dy'] * s, c['eng_z']))
        self.mounts = {}

    # ------------------------------------------------------------ utilidades
    def fork_pt(self, t, x=0.0):
        return self.FA + self.D * t + V((x, 0, 0))

    def head_pt(self, t):
        return self.FA + self.D * t + self.NB * self.c['offs']

    def rail_z(self, y):
        c = self.c
        k = (y - c['sj_y']) / (c['tail_y'] - c['sj_y'])
        return c['rail_z'] + (c['tail_z'] - c['rail_z']) * k

    def put(self, name, bm, col, mat, **kw):
        o = obj(f"{self.P}_{name}", bm, self.C[col], self.MAT[mat] if mat else None, **kw)
        self.parts[name] = o
        return o

    def seg(self, hi, lo):
        return hi if self.hi else lo

    # ------------------------------------------------------------ construcción
    def build(self):
        self.engine()
        self.frame()
        self.fork()
        self.bars()
        self.wheels()
        self.brakes()
        self.swingarm_and_shocks()
        self.drive()
        self.exhaust()
        self.tank()
        self.seat()
        self.extras()
        self.make_mounts()
        return self.parts

    # ================================================================ MOTOR
    def engine(self):
        c, O, s = self.c, self.O, self.c['eng_s']
        kind = c['engine']
        if kind == 'vtwin':
            prof = [(-0.20, -0.02), (-0.17, -0.11), (-0.08, -0.15), (0.08, -0.15), (0.17, -0.10), (0.20, 0.0),
                    (0.16, 0.10), (0.06, 0.14), (-0.06, 0.14), (-0.16, 0.09)]
            hw = 0.085
        else:
            prof = [(-0.180, -0.030), (-0.162, -0.090), (-0.108, -0.118), (0.100, -0.118), (0.158, -0.090),
                    (0.177, -0.010), (0.152, 0.088), (0.092, 0.128), (0.0, 0.140), (-0.098, 0.112), (-0.158, 0.055)]
            hw = 0.075 if kind == '2t' else 0.082
        prof = [(O.y + u * s, O.z + v * s) for u, v in prof]
        self.case_front = max(p[0] for p in prof)
        self.case_rear = min(p[0] for p in prof)
        self.case_bot = min(p[1] for p in prof)
        self.case_hw = hw * s
        bm = bmesh.new()
        add_prism(bm, prof, 2 * hw * s, SWAP, 0.016 * s, self.seg(4, 2))
        self.put("ENG_Crankcase_Cast_001", bm, "MOTOR", "alu_cast", angle=40)
        # tapas laterales pulidas
        bm = bmesh.new()
        X = hw * s
        if kind == 'vtwin':
            pc = [(O.y - 0.10 + 0.13 * cos(a), O.z - 0.02 + 0.085 * sin(a)) for a in [2 * pi * i / 40 for i in range(40)]]
            add_prism(bm, pc, 0.03, M.Translation((-(X + 0.015), 0, 0)) @ SWAP, 0.013, 5)       # primaria
            add_prism(bm, circle2d(O.y - 0.13, O.z - 0.02, 0.05, 36), 0.012, M.Translation((-(X + 0.035), 0, 0)) @ SWAP, 0.004, 2)
            add_prism(bm, ellipse2d(O.y + 0.03, O.z - 0.03, 0.085, 0.075, 40), 0.024, M.Translation((X + 0.012, 0, 0)) @ SWAP, 0.01, 4)
        else:
            add_prism(bm, ellipse2d(O.y + 0.02 * s, O.z - 0.005 * s, 0.128 * s, 0.104 * s, 48), 0.030,
                      M.Translation((X + 0.015, 0, 0)) @ SWAP, 0.013, self.seg(5, 2))
            add_prism(bm, ellipse2d(O.y + 0.02 * s, O.z - 0.005 * s, 0.07 * s, 0.058 * s, 40), 0.012,
                      M.Translation((X + 0.035, 0, 0)) @ SWAP, 0.005, 2)
            add_prism(bm, circle2d(O.y + 0.06 * s, O.z + 0.015 * s, 0.074 * s, 48), 0.026,
                      M.Translation((-(X + 0.013), 0, 0)) @ SWAP, 0.012, self.seg(5, 2))
        self.put("ENG_SideCovers_Polished_001", bm, "MOTOR", "alu_polish", angle=40)
        bm = bmesh.new()
        if self.hi:
            for i in range(12):
                a = 2 * pi * i / 12
                add_hex(bm, (X + 0.030, O.y + 0.02 * s + 0.117 * s * cos(a), O.z - 0.005 * s + 0.094 * s * sin(a)), (1, 0, 0), 0.0045, 0.0045)
            for i in range(8):
                a = 2 * pi * i / 8 + 0.2
                add_hex(bm, (-(X + 0.026), O.y + 0.06 * s + 0.064 * s * cos(a), O.z + 0.015 * s + 0.064 * s * sin(a)), (-1, 0, 0), 0.0045, 0.0045)
            self.put("ENG_CaseBolts_Allen_001", bm, "MOTOR", "zinc")
        else:
            bm.free()
        # cilindros
        cyls = []
        if kind == '2t':
            cyls.append(dict(base=V((0, O.y + 0.035 * s, O.z + 0.132 * s)), tilt=15, n=10, sz=0.178, sd=0.158, sp=0.0138,
                             barrel=0.036, head='radial', port_h=0.055, port_side=1))
        elif kind == '4t':
            cyls.append(dict(base=V((0, O.y + 0.04 * s, O.z + 0.135 * s)), tilt=12, n=8, sz=0.155, sd=0.14, sp=0.0158,
                             barrel=0.04, head='ohc', port_h=0.165, port_side=1))
        else:
            cyls.append(dict(base=V((0, O.y + 0.075, O.z + 0.12)), tilt=24, n=9, sz=0.15, sd=0.15, sp=0.0145,
                             barrel=0.046, head='rocker', port_h=0.17, port_side=1))
            cyls.append(dict(base=V((0, O.y - 0.075, O.z + 0.12)), tilt=-24, n=9, sz=0.15, sd=0.15, sp=0.0145,
                             barrel=0.046, head='rocker', port_h=0.17, port_side=-1))
        self.ports, self.intakes, self.plugs = [], [], []
        bmc, bmh, bmk, bmn = bmesh.new(), bmesh.new(), bmesh.new(), bmesh.new()
        for cy in cyls:
            tl = rad(cy['tilt'])
            CA = V((0, sin(tl), cos(tl)))
            CF = V((0, cos(tl), -sin(tl)))
            Mc = M((V((1, 0, 0)), CF, CA)).transposed().to_4x4()
            Mc.translation = cy['base']
            cy['CA'], cy['CF'], cy['Mc'] = CA, CF, Mc
            add_cyl(bmc, cy['barrel'] * s, cy['n'] * cy['sp'] * s + 0.02, 40, Mc @ M.Translation((0, 0, (cy['n'] * cy['sp'] * s) / 2)))
            for k in range(cy['n']):
                h = (0.010 + k * cy['sp']) * s
                add_box(bmc, ((cy['sz'] - 0.0018 * k) * s, (cy['sd'] - 0.0018 * k) * s, 0.0034), Mc @ M.Translation((0, 0.004, h)), 0.0016, 1)
            htop = (0.010 + cy['n'] * cy['sp']) * s
            if cy['head'] == 'radial':
                for k in range(6):
                    sz = (0.182 - 0.014 * max(0, k - 3)) * s
                    add_box(bmh, (sz, sz * 0.92, 0.0036), Mc @ M.Translation((0, 0.004, htop + 0.006 + k * 0.0125 * s)), 0.0035, 2)
                add_cyl(bmh, 0.04 * s, 0.07 * s, 40, Mc @ M.Translation((0, 0, htop + 0.04 * s)), r2=0.034 * s)
                plug_h = htop + 0.075 * s
            elif cy['head'] == 'ohc':
                for k in range(5):
                    add_box(bmh, (0.165 * s, 0.15 * s, 0.004), Mc @ M.Translation((0, 0.0, htop + 0.006 + k * 0.014 * s)), 0.003, 2)
                add_box(bmh, (0.12 * s, 0.12 * s, 0.07 * s), Mc @ M.Translation((0, 0, htop + 0.04 * s)), 0.012, 3)
                add_box(bmk, (0.105 * s, 0.13 * s, 0.045 * s), Mc @ M.Translation((0, -0.005, htop + 0.095 * s)), 0.018, 4)  # tapa de levas
                for k in (-1, 1):
                    add_cyl(bmk, 0.022 * s, 0.03, 32, Mc @ M.Translation((0.06 * s, 0.035 * k * s, htop + 0.08 * s)) @ M.Rotation(rad(90), 4, 'Y'))
                plug_h = htop + 0.06 * s
            else:
                for k in range(5):
                    add_box(bmh, (0.16, 0.16, 0.004), Mc @ M.Translation((0, 0.0, htop + 0.006 + k * 0.013)), 0.003, 2)
                add_box(bmk, (0.13, 0.15, 0.06), Mc @ M.Translation((0, 0, htop + 0.09)), 0.022, 4)          # balancines
                plug_h = htop + 0.05
            cy['htop'] = htop
            # tuercas de culata
            for i in range(4):
                a = pi / 4 + i * pi / 2
                p = Mc @ V((0.058 * s * cos(a), 0.058 * s * sin(a) + 0.004, htop + (0.076 * s if cy['head'] == 'radial' else 0.074 * s)))
                if self.hi:
                    add_hex(bmn, p, CA, 0.0062, 0.008)
            sideways = V((0.0, 0, 0)) if cy['head'] == 'radial' else V((0.0, 0, 0))
            plug = Mc @ V((0.0 if cy['head'] == 'radial' else 0.07 * s, -0.01, plug_h))
            self.plugs.append((plug, (CA - CF * 0.5).normalized() if cy['head'] == 'radial' else V((1, 0, 0.4)).normalized()))
            ps = cy['port_side']
            port = Mc @ V((0, ps * (cy['sd'] * 0.30 * s + 0.0), cy['port_h'] * s)) if cy['head'] != 'radial' else \
                cy['base'] + CF * 0.046 * s + CA * 0.055 * s
            self.ports.append((port, CF * ps))
            intake = cy['base'] - CF * (0.048 * s) * ps + CA * (0.035 if kind == '2t' else cy['port_h'] * s)
            self.intakes.append((intake, -CF * ps))
        self.cyls = cyls
        self.put("ENG_Cylinders_Finned_001", bmc, "MOTOR", "alu_cast_fins", angle=30)
        self.put("ENG_Heads_Finned_001", bmh, "MOTOR", "alu_cast_fins", angle=30)
        if len(bmk.verts):
            self.put("ENG_CamCovers_Polished_001", bmk, "MOTOR", "alu_polish", angle=40)
        else:
            bmk.free()
        if len(bmn.verts):
            self.put("ENG_HeadNuts_001", bmn, "MOTOR", "chrome")
        else:
            bmn.free()
        # bujías y cables
        bm, bmw = bmesh.new(), bmesh.new()
        for plug, pd in self.plugs:
            add_hex(bm, plug, pd, 0.0085, 0.012, False)
            add_cyl(bm, 0.0058, 0.03, 16, frame(plug + pd * 0.027, pd))
            add_lathe(bmw, [(0.0005, 0), (0.011, 0.0), (0.012, 0.008), (0.009, 0.04), (0.0065, 0.045)], 20, frame(plug + pd * 0.035, pd))
            coil = V((0.0, self.c['sj_y'] - 0.13, self.rail_z(self.c['sj_y'] - 0.13) - 0.045))
            add_sweep(bmw, catmull([plug + pd * 0.08, plug + pd * 0.12 + V((0.03, -0.04, 0.03)), coil + V((0.02, 0.06, -0.05)),
                                    coil + V((0.02, 0.04, 0.0))], 8), 0.0045, 10)
        self.put("ENG_SparkPlugs_001", bm, "MOTOR", "ceramic")
        self.put("ENG_PlugWires_001", bmw, "MOTOR", "silicone_red")
        bm = bmesh.new()
        coil = V((0.0, self.c['sj_y'] - 0.13, self.rail_z(self.c['sj_y'] - 0.13) - 0.042))
        add_box(bm, (0.05, 0.075, 0.032), M.Translation(coil), 0.006, 2)
        self.put("ENG_IgnitionCoil_001", bm, "MOTOR", "black_plastic")
        self.intake_system()

    def intake_system(self):
        c, s = self.c, self.c['eng_s']
        bmb, bmc, bmf, bmk = bmesh.new(), bmesh.new(), bmesh.new(), bmesh.new()
        for i, (ip, idir) in enumerate(self.intakes):
            if c['engine'] == 'vtwin':
                # colector central y filtro redondo cromado a la derecha
                continue
            d = (idir + V((0, 0, 0.12))).normalized()
            add_between(bmb, ip, ip + d * 0.045, 0.027, 28)
            carb_c = ip + d * 0.075 + V((0, 0, 0.005))
            cd = V((0, d.y, 0.02)).normalized()
            add_cyl(bmc, 0.025, 0.072, 32, frame(carb_c, cd))
            add_lathe(bmc, [(0.0005, 0.0), (0.024, 0.0), (0.025, 0.05), (0.022, 0.056), (0.0005, 0.058)], 32, frame(carb_c + V((0, 0, 0.014)), (0, 0, 1)))
            add_box(bmc, (0.046, 0.044, 0.036), M.Translation(carb_c + V((0, 0, -0.04))), 0.007, 2)
            self.carb_top = carb_c + V((0, 0, 0.072))
            f0 = carb_c + cd * 0.046
            fd = V((0, cd.y, 0.12 * (1 if cd.y < 0 else -1))).normalized()
            if c['intake'] == 'cone':
                prof = [(0.054 - 0.012 * (k / 10), 0.014 + k * 0.0085) for k in range(11)]
                pleat = lambda a, j, r: r + 0.0028 * (0.5 + 0.5 * cos(a * 48))
                add_lathe(bmf, prof, self.seg(192, 64), frame(f0, fd), rfun=pleat)
                add_lathe(bmk, [(0.03, 0.0), (0.034, 0.003), (0.034, 0.012), (0.054, 0.014)], 48, frame(f0, fd))
                add_lathe(bmk, [(0.042, 0.1), (0.044, 0.103), (0.044, 0.108), (0.0005, 0.11)], 48, frame(f0, fd))
            else:   # velocity stack de carreras
                add_lathe(bmk, [(0.026, 0.0), (0.027, 0.03), (0.034, 0.045), (0.042, 0.05), (0.043, 0.054), (0.038, 0.055),
                                (0.03, 0.05), (0.0235, 0.035), (0.0225, 0.0)], 48, frame(f0, fd), closed=True)
        if c['engine'] == 'vtwin':
            O = self.O
            ac = V((self.case_hw + 0.065, O.y, O.z + 0.235))
            add_between(bmb, V((0.02, O.y, O.z + 0.225)), ac - V((0.03, 0, 0)), 0.026, 24)
            add_lathe(bmk, [(0.0005, 0.0), (0.105, 0.0), (0.11, 0.008), (0.11, 0.03), (0.1, 0.045), (0.0005, 0.05)], 64,
                      frame(ac - V((0.02, 0, 0)), (1, 0, 0)))
            add_box(bmc, (0.06, 0.07, 0.06), M.Translation(V((0.02, O.y, O.z + 0.215))), 0.01, 2)
            self.carb_top = V((0.04, O.y, O.z + 0.25))
        self.put("ENG_IntakeBoots_001", bmb, "MOTOR", "rubber_boot")
        self.put("ENG_Carburetors_001", bmc, "MOTOR", "alu_machined")
        if len(bmf.verts):
            self.put("ENG_AirFilters_Red_001", bmf, "MOTOR", "filter_red", angle=60)
        else:
            bmf.free()
        self.put("ENG_IntakeTrim_001", bmk, "MOTOR", "chrome")

    # ================================================================ CHASIS
    def frame(self):
        c = self.c
        TUBE = 0.0145
        rw = c['rail_w']
        bm = bmesh.new()
        add_between(bm, self.head_pt(self.t_low - 0.005), self.head_pt(self.t_top + 0.01), 0.0235, 28)
        bb_a = self.head_pt(self.t_low + 0.55 * (self.t_top - self.t_low))
        sj = V((0, c['sj_y'], c['rail_z']))
        mid = bb_a.lerp(sj, 0.5) + V((0, 0, 0.008))
        add_sweep(bm, [bb_a + V((0, 0.01, 0)), mid, sj], 0.0165, 18)
        ty, tz = c['tail_y'], c['tail_z']
        rail = fillet([(-rw, sj.y, sj.z), (-rw, ty, tz), (rw, ty, tz), (rw, sj.y, sj.z)], 0.055, 8)
        add_sweep(bm, rail, TUBE, 16)
        add_sweep(bm, [(-rw - 0.007, sj.y, sj.z), (rw + 0.007, sj.y, sj.z)], 0.0125, 14)
        ys = self.shock_top_y()
        add_sweep(bm, [(-rw - 0.007, ys, self.rail_z(ys)), (rw + 0.007, ys, self.rail_z(ys))], 0.0125, 14)
        # bajante + cuna doble
        cf = self.case_front + 0.025
        cz = self.case_bot - 0.024
        dt_a = self.head_pt(self.t_low + 0.025)
        y_split = cf + 0.03
        split = V((0, y_split, max(cz + 0.18, self.O.z + 0.04)))
        bend = dt_a.lerp(split, 0.5) + V((0, 0.02, 0))
        add_sweep(bm, fillet([dt_a, bend, split], 0.08, 8), 0.0165, 18)
        uy = self.PIVOT.y + 0.033
        self.upright_y = uy
        for s in (-1, 1):
            x = rw * s
            cr = fillet([split + V((0, 0, 0.012)), (x, y_split - 0.01, split.z - 0.06), (x, cf, cz + 0.035), (x, cf - 0.07, cz),
                         (x, uy + 0.065, cz), (x, uy + 0.007, cz + 0.045), (x, uy, self.PIVOT.z + 0.08), (x, sj.y - 0.12, self.rail_z(sj.y - 0.12))],
                        0.045, 8)
            add_sweep(bm, cr, TUBE, 16)
            dy0 = ty + 0.18
            add_sweep(bm, fillet([(x * 0.95, uy, self.PIVOT.z + 0.12), ((x, (uy + dy0) / 2, (self.PIVOT.z + 0.12 + self.rail_z(dy0)) / 2 + 0.03)),
                                  (x, dy0, self.rail_z(dy0))], 0.06, 6), 0.012, 14)
            P = self.PIVOT
            add_prism(bm, [(P.y + 0.083, P.z + 0.048), (P.y - 0.045, P.z + 0.048), (P.y - 0.06, P.z), (P.y - 0.045, P.z - 0.047),
                           (P.y + 0.045, P.z - 0.097), (P.y + 0.083, P.z - 0.082)], 0.006, M.Translation((x + 0.006 * s, 0, 0)) @ SWAP, 0.0015)
        add_between(bm, (-rw - 0.007, cf - 0.035, cz + 0.017), (rw + 0.007, cf - 0.035, cz + 0.017), 0.011, 12)
        self.put("CHS_Frame_Tubular_001", bm, "CHASIS", "frame")
        self.sj = sj
        bm = bmesh.new()
        for s in (-1, 1):
            for y, z in ((cf - 0.02, self.O.z - 0.04), (self.case_rear + 0.04, cz + 0.017), (cf - 0.07, cz + 0.017)):
                add_box(bm, (0.005, 0.045, 0.035), M.Translation((rw * s + 0.003 * s, y, z)), 0.002)
        self.put("CHS_EngineMounts_001", bm, "CHASIS", "black_powder")
        bm = bmesh.new()
        P = self.PIVOT
        aw = self.arm_x()
        add_hex(bm, (aw + 0.002, P.y, P.z), (1, 0, 0), 0.011, 0.009)
        add_hex(bm, (-aw - 0.002, P.y, P.z), (-1, 0, 0), 0.011, 0.009)
        add_between(bm, (-aw - 0.006, P.y, P.z), (aw + 0.006, P.y, P.z), 0.0065, 12)
        self.put("CHS_Bolts_Zinc_001", bm, "CHASIS", "zinc")

    def arm_x(self):
        return max(self.c['r_w'] / 2 + 0.07, abs(self.chain_x()) + 0.024)

    def chain_x(self):
        return -(self.case_hw + 0.017) if self.c['engine'] != 'vtwin' else -(self.case_hw + 0.05)

    def shock_top_y(self):
        if self.c['rear'] == 'mono':
            return self.PIVOT.y - 0.095
        return 0.13

    # ================================================================ HORQUILLA Y TIJAS
    def fork(self):
        c, FX = self.c, self.c['fork_x']
        tt, tl = self.t_top, self.t_low
        gold = 'fork_outer'
        if c['fork'] == 'usd':
            bm = bmesh.new()
            outer_lo = 0.33
            for s in (-1, 1):
                x = FX * s
                L = tt + 0.075 - outer_lo
                add_lathe(bm, [(0.0005, 0.0), (0.0255, 0.0), (0.0275, 0.006), (0.0275, L - 0.06), (0.0262, L - 0.052),
                               (0.0262, L - 0.01), (0.024, L)], 40, frame(self.fork_pt(outer_lo, x), self.D))
                add_lathe(bm, [(0.0298, 0.0), (0.0298, 0.03), (0.0285, 0.034)], 40, frame(self.fork_pt(outer_lo - 0.02, x), self.D))
            self.put("SUS_ForkOuterTubes_001", bm, "SUSPENSION", gold)
            bm = bmesh.new()
            for s in (-1, 1):
                add_between(bm, self.fork_pt(0.06, FX * s), self.fork_pt(outer_lo + 0.01, FX * s), 0.0205, 40)
            self.put("SUS_ForkInnerTubes_001", bm, "SUSPENSION", "fork_inner")
        else:
            bm = bmesh.new()
            for s in (-1, 1):
                add_between(bm, self.fork_pt(0.25, FX * s), self.fork_pt(tt + 0.03, FX * s), 0.019 if c['f_rim'] < 21 else 0.021, 40)
            self.put("SUS_ForkStanchions_001", bm, "SUSPENSION", "fork_inner")
            bm = bmesh.new()
            for s in (-1, 1):
                x = FX * s
                add_lathe(bm, [(0.0005, -0.02), (0.022, -0.02), (0.0255, 0.0), (0.0265, 0.27), (0.0255, 0.29), (0.0215, 0.31),
                               (0.0005, 0.311)], 40, frame(self.fork_pt(0.0, x), self.D))
            self.put("SUS_ForkSliders_001", bm, "SUSPENSION", gold)
            if c['gaiters']:
                bm = bmesh.new()
                for s in (-1, 1):
                    prof = [(0.024 + (0.006 if k % 2 else 0.0), k * 0.012) for k in range(14)]
                    add_lathe(bm, prof, 32, frame(self.fork_pt(0.30, FX * s), self.D))
                self.put("SUS_ForkGaiters_001", bm, "SUSPENSION", "rubber_boot")
        bm = bmesh.new()
        for s in (-1, 1):
            x = FX * s
            m = frame(self.fork_pt(0.0, x), self.D, (0, 1, 0))
            add_box(bm, (0.046, 0.052, 0.11), m @ M.Translation((0, 0.0, 0.045)), 0.008, 3)
            top = tt + (0.075 if c['fork'] == 'usd' else 0.03)
            add_lathe(bm, [(0.008, 0.0), (0.024, 0.0), (0.025, 0.012), (0.019, 0.02), (0.008, 0.024)], 32, frame(self.fork_pt(top, x), self.D))
        self.put("SUS_ForkFeetCaps_001", bm, "SUSPENSION", "alu_machined")
        # tijas
        pts = []
        for s in (-1, 1):
            pts += circle2d(FX * s, 0.0, 0.036, 28)
        pts += circle2d(0.0, -c['offs'], 0.034, 28)
        outline = hull2d([(round(a, 6), round(b, 6)) for a, b in pts])
        Bm = M((V((1, 0, 0)), -self.NB, self.D)).transposed().to_4x4()
        bm = bmesh.new()
        for t, th in ((tl - 0.005, 0.034), (tt + 0.005, 0.024)):
            m = Bm.copy()
            m.translation = self.FA + self.D * t
            add_prism(bm, outline, th, m, 0.0035, 2)
        self.put("CHS_TripleClamps_CNC_001", bm, "CHASIS", "clamp")
        bm = bmesh.new()
        add_hex(bm, self.head_pt(tt + 0.018), self.D, 0.017, 0.012)
        self.put("CHS_StemNut_001", bm, "CHASIS", "titanium")

    # ================================================================ MANUBRIO
    def bars(self):
        c, FX, tt = self.c, self.c['fork_x'], self.t_top
        bmb, bmg, bml = bmesh.new(), bmesh.new(), bmesh.new()
        ends = {}
        kind = c['bars']
        if kind == 'clipon':
            for s in (-1, 1):
                cc = self.fork_pt(tt - 0.055, FX * s)
                add_cyl(bmb, 0.033, 0.032, 32, frame(cc, self.D))
                d = V((s * cos(rad(12)), -sin(rad(12)), -sin(rad(7)))).normalized()
                add_between(bmb, cc + d * 0.03, cc + d * 0.215, 0.0112, 20)
                ends[s] = (cc + d * 0.095, d)
        else:
            top = self.head_pt(tt + 0.012)
            rise = c.get('bar_rise', {'flat': 0.05, 'mx': 0.06, 'ape': 0.30, 'drag': 0.03}[kind])
            half = c.get('bar_half', {'flat': 0.37, 'mx': 0.40, 'ape': 0.36, 'drag': 0.30}[kind])
            for s in (-1, 1):
                rb = top + V((0.032 * s, 0.02, 0.0))
                add_between(bmb, rb, rb + V((0, 0, 0.045)), 0.012, 20)            # torres
            cen = top + V((0, 0.02, 0.05))
            if kind == 'ape':
                pts = []
                for s in (-1, 1):
                    pts.append([cen + V((0.05 * s, 0, 0)), cen + V((0.16 * s, -0.02, 0.0)), cen + V((0.22 * s, -0.06, rise * 0.85)),
                                cen + V((0.27 * s, -0.12, rise)), cen + V((half * s, -0.2, rise - 0.02))])
                for s, p in zip((-1, 1), pts):
                    path = catmull(p, 8)
                    add_sweep(bmb, path, 0.011, 16)
                    d = (path[-1] - path[-4]).normalized()
                    ends[s] = (path[-1] - d * 0.13, d)
                add_between(bmb, cen + V((-0.06, 0, 0)), cen + V((0.06, 0, 0)), 0.011, 16)
            else:
                path = catmull([cen + V((-half, -0.11, rise)), cen + V((-half * 0.62, -0.05, rise * 0.8)), cen + V((-0.12, 0, 0.0)),
                                cen + V((0.12, 0, 0.0)), cen + V((half * 0.62, -0.05, rise * 0.8)), cen + V((half, -0.11, rise))], 8)
                add_sweep(bmb, path, 0.011, 16)
                for s in (-1, 1):
                    p_end = path[-1] if s > 0 else path[0]
                    p_in = path[-6] if s > 0 else path[5]
                    d = (p_end - p_in).normalized()
                    ends[s] = (p_end - d * 0.13, d)
                if kind == 'mx':
                    add_between(bmb, cen + V((-0.15, -0.035, rise * 0.55)), cen + V((0.15, -0.035, rise * 0.55)), 0.009, 12)
                    add_box(bmg, (0.22, 0.05, 0.045), M.Translation(cen + V((0, -0.03, rise * 0.55))), 0.018, 3)
        for s in (-1, 1):
            g0, d = ends[s]
            add_lathe(bmg, [(0.0005, 0.0)] + [(0.0158 + (0.0012 if k % 2 else 0.0), 0.006 + k * 0.0055) for k in range(22)]
                      + [(0.019, 0.128), (0.019, 0.134), (0.0005, 0.135)], 28, frame(g0, d))
            add_lathe(bmb, [(0.0005, 0.0), (0.0145, 0.0), (0.0155, 0.004), (0.0155, 0.02), (0.012, 0.026), (0.0005, 0.027)], 28,
                      frame(g0 + d * 0.137, d))
            fwd = V((0, 1, -0.18)).normalized()
            base = g0 - d * 0.02
            lever = [base + fwd * 0.03 + d * k * 0.022 + fwd * (0.012 * (k / 7) ** 2) for k in range(8)]
            add_sweep(bml, lever, [0.0062 - 0.0003 * k for k in range(8)], 10)
            add_box(bml, (0.03, 0.035, 0.022), frame(base + fwd * 0.012, d, (0, 0, 1)), 0.004)
        self.grips = ends
        self.put("ACC_Handlebar_001", bmb, "CONTROLES", "bar")
        self.put("ACC_Grips_001", bmg, "CONTROLES", "rubber")
        self.put("ACC_Levers_CNC_001", bml, "CONTROLES", "alu_black")
        bm = bmesh.new()
        g0, d = ends[1]
        rc = g0 - d * 0.02 + V((0, 0.012, 0.035))
        add_lathe(bm, [(0.0005, -0.018), (0.016, -0.018), (0.0165, 0.012), (0.017, 0.016), (0.0005, 0.017)], 28, frame(rc, (0, 0, 1)))
        self.put("ACC_BrakeReservoir_001", bm, "CONTROLES", "alu_machined")
        bm = bmesh.new()
        FXr = FX
        add_sweep(bm, catmull([rc - V((0, 0, 0.03)), self.fork_pt(self.t_low - 0.02, FXr + 0.03) + V((0, 0.06, 0)),
                               self.fork_pt(0.30, FXr + 0.04) + V((0, 0.035, 0)), self.fork_pt(0.11, FXr + 0.035) + V((0, -0.035, 0))], 10), 0.0042, 10)
        ct = getattr(self, 'carb_top', self.O + V((0, -0.06, 0.25)))
        add_sweep(bm, catmull([g0 - d * 0.03, self.head_pt(self.t_low + 0.06) + V((0.06, 0.03, 0.06)),
                               V((0.035, (self.head_pt(self.t_low).y + ct.y) / 2, ct.z + 0.16)), ct + V((0, 0, 0.012))], 10), 0.0034, 10)
        gl, dl = ends[-1]
        add_sweep(bm, catmull([gl - dl * 0.03, self.head_pt(self.t_low + 0.06) + V((-0.07, 0.03, 0.05)),
                               V((-(self.case_hw + 0.02), self.O.y + 0.06, self.O.z + 0.2)), V((-(self.case_hw + 0.035), self.O.y + 0.02, self.O.z + 0.09))], 10), 0.0034, 10)
        self.put("ACC_Cables_001", bm, "CONTROLES", "black_rubber_soft")
        self.mounts["HandlebarMount"] = (ends[1][0] + ends[-1][0]) / 2

    # ================================================================ RUEDAS
    def wheels(self):
        c = self.c
        self.wheel("Front", self.FA, self.Rbf, c['f_h'], c['f_w'], max(0.0185, c['f_w'] * 0.30), 0.048, c['f_blocks'], c['f_tread'], True)
        self.wheel("Rear", self.RA, self.Rbr, c['r_h'], c['r_w'], max(0.0215, c['r_w'] * 0.30), 0.058 + max(0, c['r_w'] - 0.1) * 0.5,
                   c['r_blocks'], c['r_tread'], False)

    def wheel(self, tag, axle, R0, hh, sec_w, rim_hw, hub_w, blocks, tread, front):
        c = self.c
        self.mounts[f"{tag}WheelMount"] = axle
        a_r = 0.58 * hh
        c_r = R0 + 0.42 * hh
        phi_end = math.acos(max(-0.99, (0.006 - 0.42 * hh) / (0.58 * hh)))
        NP = self.seg(44, 22)
        prof, phis = [], []
        flat = 0.35 if tread == 'slick' else 0.0
        for i in range(NP + 1):
            ph = -phi_end + 2 * phi_end * i / NP
            phis.append(ph)
            rr = c_r + a_r * (cos(ph) * (1 - flat) + flat * max(0.0, cos(ph * 0.6)))
            prof.append((rr, (sec_w / 2) * sin(ph)))
        prof = [(R0 - 0.004, -rim_hw - 0.002)] + prof + [(R0 - 0.004, rim_hw + 0.002)]
        phis = [None] + phis + [None]
        band = rad(64 if tread != 'knobby' else 80)

        def street(a, j, r):
            ph = phis[j]
            if ph is None:
                return r
            u = ph / band
            if abs(u) > 1.0:
                return r + (0.0009 if 1.32 < abs(u) < 1.38 else 0.0)
            s = a * blocks / (2 * pi)
            g = 0.0
            if tread == 'slick':
                return r
            if tread == 'cruiser':
                if abs(u) < 0.04 or 0.42 < abs(u) < 0.47:
                    g = 1.0
                f = (s * 1.0 + 0.3 * abs(u)) % 1.0
                if 0.5 < abs(u) < 0.95 and f < 0.10:
                    g = 0.8
                return r - 0.0045 * g
            if tread == 'knobby':
                # tacos cuadrados alternos en 3 filas
                row = 0 if abs(u) < 0.28 else (1 if abs(u) < 0.62 else 2)
                sh = (0.5 if row == 1 else 0.0) + (0.25 if u < 0 and row == 2 else 0.0)
                f = (s * (1.0 if row != 1 else 1.0) + sh) % 1.0
                knob = f < 0.48 and not (0.26 < abs(u) < 0.32) and not (0.6 < abs(u) < 0.66)
                return r if knob else r - 0.0105 * (1.0 - 0.35 * abs(u))
            if front and abs(u) < 0.05:
                g = 1.0
            f = (s - 1.15 * abs(u) + (0.5 if u < 0 else 0.0)) % 1.0
            if 0.12 < abs(u) < 0.93 and f < 0.15:
                g = 1.0
            f2 = (s * 2 + 0.25 - 0.6 * abs(u)) % 1.0
            if 0.55 < abs(u) < 0.98 and f2 < 0.09:
                g = max(g, 0.6)
            return r - 0.0055 * g * (1.0 - 0.4 * abs(u))
        steps = self.seg(432 if tread != 'knobby' else 480, 120 if tread == 'slick' else 160)
        bm = bmesh.new()
        add_lathe(bm, prof, steps, frame((0, 0, 0), (1, 0, 0), (0, 0, 1)), rfun=street)
        self.put(f"WHL_{tag}Tyre_001", bm, "RUEDAS", "rubber", angle=30).location = axle
        w = rim_hw
        Rr = R0
        rp = [(Rr + 0.0075, -w - 0.002), (Rr + 0.0088, -w + 0.0008), (Rr + 0.0062, -w + 0.0042), (Rr + 0.0005, -w + 0.0048),
              (Rr - 0.0018, -w + 0.012), (Rr - 0.0108, -0.009), (Rr - 0.0108, 0.009), (Rr - 0.0018, w - 0.012), (Rr + 0.0005, w - 0.0048),
              (Rr + 0.0062, w - 0.0042), (Rr + 0.0088, w - 0.0008), (Rr + 0.0075, w + 0.002), (Rr + 0.0035, w + 0.0032),
              (Rr - 0.0115, w * 0.62), (Rr - 0.0175, 0.0), (Rr - 0.0115, -w * 0.62), (Rr + 0.0035, -w - 0.0032)]
        bm = bmesh.new()
        add_lathe(bm, rp, self.seg(160, 64), frame((0, 0, 0), (1, 0, 0), (0, 0, 1)), closed=True)
        self.put(f"WHL_{tag}Rim_001", bm, "RUEDAS", "rim", angle=40).location = axle
        hw = hub_w
        hp = [(0.012, -hw - 0.012), (0.024, -hw - 0.012), (0.026, -hw), (0.066, -hw + 0.002), (0.068, -hw + 0.006),
              (0.066, -hw + 0.01), (0.045, -hw + 0.016), (0.040, -0.3 * hw), (0.042, 0.0), (0.040, 0.3 * hw),
              (0.045, hw - 0.016), (0.066, hw - 0.01), (0.068, hw - 0.006), (0.066, hw - 0.002), (0.026, hw),
              (0.024, hw + 0.012), (0.012, hw + 0.012)]
        bm = bmesh.new()
        add_lathe(bm, hp, 48, frame((0, 0, 0), (1, 0, 0), (0, 0, 1)))
        self.put(f"WHL_{tag}Hub_001", bm, "RUEDAS", "hub", angle=40).location = axle
        bm, bmn = bmesh.new(), bmesh.new()
        rin = Rr - 0.015
        if c['wheels'] == 'spoke':
            flx = hw - 0.006
            for side in (-1, 1):
                for i in range(18):
                    th = 2 * pi * i / 18 + (pi / 18 if side < 0 else 0.0)
                    alt = 1 if i % 2 == 0 else -1
                    tr = th + alt * rad(60)
                    hpnt = V((side * flx, 0.061 * cos(th), 0.061 * sin(th)))
                    rpnt = V((side * 0.006, rin * cos(tr), rin * sin(tr)))
                    add_between(bm, hpnt, rpnt, 0.0019, 8 if self.hi else 5)
                    dv = (rpnt - hpnt).normalized()
                    add_cyl(bmn, 0.0031, 0.012, 8, frame(rpnt - dv * 0.002, dv))
            self.put(f"WHL_{tag}Spokes_001", bm, "RUEDAS", "spoke", angle=60).location = axle
            self.put(f"WHL_{tag}Nipples_001", bmn, "RUEDAS", "alu_polish", angle=60).location = axle
        else:
            self.cast_spokes(bm, rin, tag)
            self.put(f"WHL_{tag}CastSpokes_001", bm, "RUEDAS", "rim", angle=40).location = axle
            bmn.free()
        bm = bmesh.new()
        add_between(bm, (-hw - 0.05, 0, 0), (hw + 0.05, 0, 0), 0.0075, 16)
        add_hex(bm, (hw + 0.045 + (0.0 if front else 0.03), 0, 0), (1, 0, 0), 0.0105, 0.009)
        self.put(f"WHL_{tag}Axle_001", bm, "RUEDAS", "chrome", angle=40).location = axle

    def cast_spokes(self, bm, rin, tag):
        if True:
            # aleación de 5 radios dobles (Y), sección elíptica afilada
            for i in range(5):
                a = 2 * pi * i / 5
                for b_ in (-0.13, 0.13):
                    p0 = V((0, 0.05 * cos(a), 0.05 * sin(a)))
                    pm = V((0, 0.12 * cos(a + b_ * 0.4), 0.12 * sin(a + b_ * 0.4)))
                    p1 = V((0, rin * cos(a + b_), rin * sin(a + b_)))
                    add_sweep(bm, catmull([p0, pm, p1], 6), [0.0125 - 0.004 * k / 12 for k in range(13)], 10)
            add_lathe(bm, [(0.042, -0.03), (0.068, -0.026), (0.072, 0.0), (0.068, 0.026), (0.042, 0.03)], 48,
                      frame((0, 0, 0), (1, 0, 0), (0, 0, 1)), closed=True)

    def brakes(self):
        c = self.c
        for tag, axle, x, r_out, holes in (("Front", self.FA, 0.051, c['disc_f'], 18), ("Rear", self.RA, 0.066 + max(0, c['r_w'] - 0.1) * 0.5, c['disc_r'], 14)):
            bm = bmesh.new()
            outline = [((r_out + 0.0045 * sin(2 * pi * i / 240 * 18)) * cos(2 * pi * i / 240),
                        (r_out + 0.0045 * sin(2 * pi * i / 240 * 18)) * sin(2 * pi * i / 240)) for i in range(240)]
            add_prism(bm, outline, 0.0045, frame((x, 0, 0), (1, 0, 0), (0, 0, 1)))
            o = self.put(f"WHL_{tag}Disc_Wave_001", bm, "RUEDAS", "disc_steel", angle=30)
            o.location = axle
            inner = r_out - 0.032
            cut = bmesh.new()
            if self.hi:
                for i in range(holes):
                    a = 2 * pi * i / holes
                    for k, rr in enumerate((r_out - 0.008, r_out - 0.019)):
                        aa = a + (pi / holes if k else 0.0)
                        add_cyl(cut, 0.0028, 0.02, 12, frame((x, rr * cos(aa), rr * sin(aa)), (1, 0, 0)))
            add_cyl(cut, inner, 0.02, 64, frame((x, 0, 0), (1, 0, 0)))
            co = obj(f"{self.P}_WHL_{tag}DiscCutter", cut, self.C["RUEDAS"], None, smooth=False)
            co.location = axle
            co.hide_render = co.hide_viewport = True
            bmod = o.modifiers.new("Holes", 'BOOLEAN')
            bmod.operation = 'DIFFERENCE'
            bmod.object = co
            bmod.solver = 'EXACT'
            self.parts[f"_cut_{tag}"] = co
            bm = bmesh.new()
            sp = []
            for i in range(5):
                a = 2 * pi * i / 5
                for b_ in (-0.16, 0.16):
                    sp.append((inner * 1.02 * cos(a + b_), inner * 1.02 * sin(a + b_)))
            sp = hull2d([(round(p[0], 6), round(p[1], 6)) for p in sp + circle2d(0, 0, 0.045, 30)])
            add_prism(bm, sp, 0.006, frame((x + 0.004, 0, 0), (1, 0, 0), (0, 0, 1)), 0.0015)
            for i in range(10):
                a = 2 * pi * i / 10 + pi / 10
                add_cyl(bm, 0.0045, 0.009, 12, frame((x, inner * 1.02 * cos(a), inner * 1.02 * sin(a)), (1, 0, 0)))
            self.put(f"WHL_{tag}DiscCarrier_001", bm, "RUEDAS", "carrier", angle=30).location = axle
            setattr(self, f"disc_x_{tag}", x)
        bm = bmesh.new()
        ang = rad(28)
        rcal = c['disc_f'] - 0.012
        cpos = self.FA + V((0.051, -rcal * cos(ang), rcal * sin(ang)))
        add_box(bm, (0.040, 0.035, 0.09), frame(cpos, (0, -sin(ang), -cos(ang)), (1, 0, 0)), 0.009, 3)
        xr = self.disc_x_Rear
        cpos2 = self.RA + V((xr, 0.066, -0.040)) * 1.0
        add_box(bm, (0.04, 0.03, 0.062), frame(cpos2, (0, 0.5, -0.86), (1, 0, 0)), 0.007, 3)
        self.put("WHL_Calipers_001", bm, "RUEDAS", "caliper")

    # ================================================================ BASCULANTE Y AMORTIGUACIÓN
    def swingarm_and_shocks(self):
        c, RA, P = self.c, self.RA, self.PIVOT
        aw = self.arm_x()
        bm = bmesh.new()
        for s in (-1, 1):
            x = aw * s
            a = V((x, P.y - 0.01, P.z))
            b = V((x, -0.045, RA.z - 0.002))
            add_box(bm, (0.024, 0.052, (a - b).length), frame((a + b) / 2, (b - a), (1, 0, 0)), 0.0065, 3)
            add_cyl(bm, 0.019, 0.034, 32, frame(a, (1, 0, 0)))
        add_sweep(bm, [(-aw, P.y - 0.085, P.z - 0.007), (aw, P.y - 0.085, P.z - 0.007)], 0.0135, 16)
        if c['rear'] == 'mono':
            Uw = V((0, self.shock_top_y(), self.rail_z(self.shock_top_y()) - 0.045))
            Lw = Uw + V((0, -0.15, -0.305))
            # mantener el ojo inferior por encima del neumático
            if abs(Lw.y) < self.rR:
                clear = RA.z + math.sqrt(self.rR ** 2 - Lw.y ** 2) + 0.075
                if Lw.z < clear:
                    Lw.z = clear
            for s in (-1, 1):
                x = aw * s
                zarm = RA.z + (P.z - RA.z) * (0.06 / P.y)
                add_sweep(bm, catmull([(x, 0.06, zarm + 0.03), (x * 0.62, (0.06 + Lw.y) / 2 + 0.03, (zarm + Lw.z) / 2 + 0.04), (0, Lw.y, Lw.z - 0.013)], 6), 0.011, 14)
                y2 = P.y - 0.075
                z2 = RA.z + (P.z - RA.z) * (y2 / P.y)
                add_sweep(bm, catmull([(x, y2, z2), (x * 0.4, (y2 + Lw.y) / 2, (z2 + Lw.z) / 2 + 0.01), (0, Lw.y + 0.005, Lw.z - 0.011)], 6), 0.011, 14)
            add_box(bm, (0.04, 0.03, 0.022), frame(Lw - V((0, 0, 0.009)), (0, 0, 1)), 0.004)
            shocks = [(Lw, Uw)]
        else:
            shocks = []
            for s in (-1, 1):
                Lw = V((aw * s, 0.035, RA.z + 0.03))
                Uw = V(((c['rail_w'] + 0.022) * s, 0.13, self.rail_z(0.13) - 0.012))
                shocks.append((Lw, Uw))
                add_box(bm, (0.006, 0.03, 0.04), M.Translation((aw * s + 0.015 * s, 0.035, RA.z + 0.025)), 0.002)
        self.put("CHS_Swingarm_001", bm, "CHASIS", "swingarm")
        bm = bmesh.new()
        for s in (-1, 1):
            x = aw * s
            add_box(bm, (0.026, 0.034, 0.054), M.Translation((x, -0.058, RA.z)), 0.004)
            add_between(bm, (x, -0.075, RA.z), (x, -0.105, RA.z), 0.0042, 6)
            add_hex(bm, (x, -0.105, RA.z), (0, -1, 0), 0.0055, 0.005, False)
        self.put("CHS_ChainAdjusters_001", bm, "CHASIS", "alu_polish")
        # amortiguadores
        bmb, bms, bmp, bmsp, bmm = bmesh.new(), bmesh.new(), bmesh.new(), bmesh.new(), bmesh.new()
        for Lw, Uw in shocks:
            ax = (Uw - Lw).normalized()
            Ls = (Uw - Lw).length
            add_cyl(bmb, 0.0105, 0.03, 24, frame(Lw, (1, 0, 0)))
            add_cyl(bmb, 0.0105, 0.03, 24, frame(Uw, (1, 0, 0)))
            bl = min(0.19, Ls * 0.55)
            add_lathe(bmb, [(0.0005, 0.0), (0.0215, 0.0), (0.0225, 0.01), (0.0225, bl - 0.025), (0.026, bl - 0.02), (0.026, bl),
                            (0.0005, bl + 0.002)], 40, frame(Uw - ax * (bl + 0.013), ax))
            if c['rear'] == 'mono':
                add_between(bmb, Uw + V((0.032, 0, 0)) - ax * 0.17, Uw + V((0.032, 0, 0)) - ax * 0.05, 0.017, 32)
                add_between(bmb, Uw - ax * 0.03, Uw + V((0.032, 0, 0)) - ax * 0.05, 0.006, 12)
            add_between(bms, Lw + ax * 0.012, Uw - ax * (bl + 0.01), 0.0075, 20)
            add_lathe(bmp, [(0.012, 0), (0.034, 0), (0.034, 0.008), (0.012, 0.01)], 40, frame(Lw + ax * 0.03, ax), closed=True)
            add_lathe(bmp, [(0.022, 0), (0.035, 0), (0.035, 0.012), (0.022, 0.012)], 40, frame(Uw - ax * 0.12, ax), closed=True)
            add_helix(bmsp, Lw + ax * 0.04, Uw - ax * 0.12, 0.0285, 0.0058, max(4.0, (Ls - 0.16) / 0.024), 10, self.seg(30, 14))
            for p in (Lw, Uw):
                add_between(bmm, p - V((0.025, 0, 0)), p + V((0.025, 0, 0)), 0.005, 10)
                add_hex(bmm, p + V((0.025, 0, 0)), (1, 0, 0), 0.0065, 0.006)
        self.put("SUS_RearShocks_Body_001", bmb, "SUSPENSION", "shock_body")
        self.put("SUS_RearShocks_Shaft_001", bms, "SUSPENSION", "chrome")
        self.put("SUS_RearShocks_Perches_001", bmp, "SUSPENSION", "alu_black")
        self.put("SUS_RearShocks_Spring_001", bmsp, "SUSPENSION", "spring", angle=60)
        self.put("SUS_RearShocks_Mounts_001", bmm, "SUSPENSION", "zinc")

    # ================================================================ TRANSMISIÓN
    def drive(self):
        RA, CX = self.RA, self.chain_x()
        PITCH = self.c.get('chain_pitch', 0.0127)
        kp = PITCH / 0.0127
        def sprocket(N, thick):
            Rp = PITCH / (2 * sin(pi / N))
            S = 10
            outline = []
            for i in range(N * S):
                a = 2 * pi * i / (N * S)
                ph = (i % S) / S
                tooth = max(0.0, cos(pi * (ph - 0.5) * 1.15)) ** 0.7
                rr = Rp - 0.0042 * kp + 0.0082 * kp * tooth
                outline.append((rr * cos(a), rr * sin(a)))
            bm = bmesh.new()
            add_prism(bm, outline, thick, frame((CX, 0, 0), (1, 0, 0), (0, 0, 1)), 0.0008, 1)
            return bm, Rp
        bm, RpR = sprocket(self.c.get('rear_teeth', 42), 0.0065)
        o = self.put("TRN_RearSprocket_001", bm, "TRANSMISION", "sprocket", angle=25)
        o.location = RA
        cut = bmesh.new()
        for i in range(6):
            a = 2 * pi * i / 6
            add_cyl(cut, 0.0205 * RpR / 0.085, 0.03, 32, frame((CX, 0.058 * RpR / 0.085 * cos(a), 0.058 * RpR / 0.085 * sin(a)), (1, 0, 0)))
        add_cyl(cut, 0.026, 0.03, 32, frame((CX, 0, 0), (1, 0, 0)))
        co = obj(f"{self.P}_TRN_SprocketCutter", cut, self.C["TRANSMISION"], None, smooth=False)
        co.location = RA
        co.hide_render = co.hide_viewport = True
        bmod = o.modifiers.new("Lightening", 'BOOLEAN')
        bmod.operation = 'DIFFERENCE'
        bmod.object = co
        bmod.solver = 'EXACT'
        bm = bmesh.new()
        add_lathe(bm, [(0.022, 0.0), (0.05, 0.0), (0.05, 0.012), (0.022, 0.012)], 48, frame((CX + 0.0035, 0, 0), (1, 0, 0)), closed=True)
        hw_end = 0.07 + max(0, self.c['r_w'] - 0.1) * 0.5
        if abs(CX) - 0.0035 > hw_end + 0.005:
            add_between(bm, (CX + 0.004, 0, 0), (-hw_end + 0.002, 0, 0), 0.03, 32)
        self.put("TRN_SprocketCarrier_001", bm, "TRANSMISION", "alu_black").location = RA
        FS = self.front_sprocket_pos(CX)
        bm, RpF = sprocket(self.c.get('front_teeth', 14), 0.0075)
        self.put("TRN_FrontSprocket_001", bm, "TRANSMISION", "steel_dark", angle=25).location = (0, FS.y, FS.z)
        c1, c2 = V((RA.y, RA.z)), V((FS.y, FS.z))
        r1, r2 = RpR, RpF
        dvec = c2 - c1
        dist = dvec.length
        u = dvec / dist
        perp = V((-u.y, u.x))
        sb = (r1 - r2) / dist
        cb = math.sqrt(1 - sb * sb)
        n_up, n_lo = sb * u + cb * perp, sb * u - cb * perp
        a_up, a_lo = math.atan2(n_up.y, n_up.x), math.atan2(n_lo.y, n_lo.x)
        path = []
        def arc(cen, r, a0, a1, steps):
            for k in range(steps + 1):
                a = a0 + (a1 - a0) * k / steps
                path.append(cen + r * V((cos(a), sin(a))))
        path.append(c1 + r1 * n_up)
        arc(c2, r2, a_up, a_lo if a_lo < a_up else a_lo - 2 * pi, 40)
        path.append(c1 + r1 * n_lo)
        arc(c1, r1, a_lo, a_up - 2 * pi if a_up > a_lo else a_up, 120)
        path.pop()
        seglen = [(path[i + 1] - path[i]).length for i in range(len(path) - 1)]
        L = sum(seglen)
        NL = int(round(L / PITCH))
        NL += NL % 2
        step = L / NL
        def at(sv):
            acc = 0.0
            for i, sl in enumerate(seglen):
                if acc + sl >= sv:
                    return path[i].lerp(path[i + 1], (sv - acc) / sl if sl > 0 else 0)
                acc += sl
            return path[-1]
        pins = [at(k * step) for k in range(NL)]
        hp_, rp_ = PITCH / 2, 0.0052 * kp
        stad = [(-hp_ + rp_ * cos(pi / 2 + pi * k / 9), rp_ * sin(pi / 2 + pi * k / 9)) for k in range(10)] + \
               [(hp_ + rp_ * cos(-pi / 2 + pi * k / 9), rp_ * sin(-pi / 2 + pi * k / 9)) for k in range(10)]
        bmp, bmr = bmesh.new(), bmesh.new()
        for k in range(NL):
            p0, p1 = pins[k], pins[(k + 1) % NL]
            mid = (p0 + p1) / 2
            dv = (p1 - p0).normalized()
            off = (0.0047 if k % 2 == 0 else 0.0033) * kp
            for sd in (-1, 1):
                m = M(((0, 0, 1, CX + sd * off), (dv.x, -dv.y, 0, mid.x), (dv.y, dv.x, 0, mid.y), (0, 0, 0, 1)))
                add_prism(bmp, stad, 0.0013, m)
            add_cyl(bmr, 0.0039 * kp, 0.0062 * kp, 10 if self.hi else 6, frame((CX, p0.x, p0.y), (1, 0, 0)))
        self.put(f"TRN_Chain_{self.c.get('chain_code', '428')}_001", bmp, "TRANSMISION", "chain", angle=50)
        self.put("TRN_ChainRollers_001", bmr, "TRANSMISION", "steel_dark", angle=50)

    def front_sprocket_pos(self, CX):
        if self.c['engine'] == 'vtwin':
            return V((CX, self.O.y - 0.16, self.O.z - 0.06))
        return V((CX, self.O.y - 0.085 * self.c['eng_s'], self.O.z - 0.03 * self.c['eng_s']))

    # ================================================================ ESCAPES
    def exhaust(self):
        c, kind = self.c, self.c['exhaust']
        RA = self.RA
        cb = self.case_bot
        cf = self.case_front
        xs = self.case_hw + 0.05
        if kind == 'chamber':
            port, pd = self.ports[0]
            O = self.O
            ctrl = [port, port + pd * 0.035 + V((0, 0, -0.006)), V((0.008, cf - 0.005, O.z + 0.13)), V((0.018, cf + 0.055, O.z + 0.055)),
                    V((0.032, cf + 0.071, O.z - 0.035)), V((0.048, cf + 0.055, O.z - 0.132)), V((0.064, cf - 0.005, cb - 0.09)),
                    V((0.083, cf - 0.112, cb - 0.118)), V((0.103, cf - 0.257, cb - 0.118)), V((0.125, cf - 0.402, cb - 0.104)),
                    V((0.146, cf - 0.525, cb - 0.064)), V((0.163, 0.33, 0.20)), V((0.176, 0.25, 0.245)), V((0.184, 0.200, 0.270))]
            crad = [0.0185, 0.0192, 0.0215, 0.0255, 0.031, 0.039, 0.047, 0.055, 0.059, 0.056, 0.045, 0.030, 0.0165, 0.0155]
            self.pipe(ctrl, crad, heat_peak=0.16)
            self.silencer(V((0.186, 0.205, 0.272)), V((0.198, -0.165, 0.332)), 0.0395)
        elif kind == 'mx':
            port, pd = self.ports[0]
            O = self.O
            ctrl = [port, port + pd * 0.04 + V((0, 0, -0.01)), V((0.02, cf + 0.05, O.z + 0.08)), V((0.06, cf + 0.04, O.z - 0.03)),
                    V((0.10, cf - 0.06, O.z - 0.02)), V((0.135, cf - 0.22, O.z + 0.03)), V((0.15, cf - 0.38, O.z + 0.13)),
                    V((0.152, self.PIVOT.y - 0.06, self.rail_z(self.PIVOT.y) - 0.20)), V((0.15, self.PIVOT.y - 0.14, self.rail_z(self.PIVOT.y) - 0.16))]
            crad = [0.0185, 0.02, 0.026, 0.036, 0.048, 0.056, 0.05, 0.026, 0.016]
            self.pipe(ctrl, crad, heat_peak=0.22)
            a = ctrl[-1] + V((0.005, 0.02, -0.005))
            self.silencer(a, V((0.15, c['tail_y'] + 0.06, self.rail_z(c['tail_y']) - 0.02)), 0.042)
        elif kind == 'megaphone':
            port, pd = self.ports[0]
            ctrl = [port, port + pd * 0.04 + V((0.01, 0, -0.03)), V((0.06, cf + 0.03, self.O.z)), V((0.10, cf - 0.04, cb - 0.03)),
                    V((0.125, cf - 0.18, cb - 0.035)), V((0.145, self.PIVOT.y - 0.05, cb + 0.0)), V((0.155, self.PIVOT.y - 0.2, cb + 0.04))]
            self.pipe(ctrl, [0.019] * len(ctrl), heat_peak=0.1, mat="heat_pipe" if c.get('pipe_heat', True) else "chrome")
            a = ctrl[-1] + (ctrl[-1] - ctrl[-2]).normalized() * 0.01
            b = V((0.17, -0.12, RA.z + 0.07))
            self.megaphone(a, b)
        elif kind == 'upswept':
            port, pd = self.ports[0]
            yU = self.PIVOT.y - 0.12
            ctrl = [port, port + pd * 0.04 + V((0.012, 0, -0.035)), V((0.07, cf + 0.02, self.O.z - 0.02)), V((0.115, cf - 0.08, cb + 0.0)),
                    V((0.14, cf - 0.22, cb + 0.02)), V((0.155, yU + 0.08, self.O.z + 0.05)), V((0.165, yU - 0.02, self.rail_z(yU) - 0.17))]
            self.pipe(ctrl, [0.019] * len(ctrl), heat_peak=0.12)
            a = ctrl[-1] + (ctrl[-1] - ctrl[-2]).normalized() * 0.01
            b = V((0.175, c['tail_y'] + 0.05, self.rail_z(c['tail_y']) - 0.06))
            self.silencer(a, b, 0.04, shield=True)
        elif kind == 'dragpipes':
            for i, (port, pd) in enumerate(self.ports):
                z_off = 0.05 * i
                ctrl = [port, port + pd * 0.05 + V((0.02, 0, -0.03)), V((xs + 0.02, port.y + pd.y * 0.05, port.z - 0.12)),
                        V((xs + 0.03 + 0.012 * i, self.PIVOT.y + 0.05, cb + 0.06 + z_off)), V((xs + 0.035 + 0.012 * i, -0.08, RA.z + 0.04 + z_off)),
                        V((xs + 0.036 + 0.012 * i, -0.22, RA.z + 0.055 + z_off))]
                self.pipe(ctrl, [0.022] * len(ctrl), heat_peak=0.12, mat="chrome", name=f"EXH_DragPipe_{i + 1}", welds=False)
        self.mounts["ExhaustMount"] = self.ports[0][0]

    def pipe(self, ctrl, crad, heat_peak=0.16, mat="heat_pipe", name="EXH_Header", welds=True):
        path = catmull(ctrl, self.seg(10, 5))
        rr = catmull_scalar(crad, self.seg(10, 5))
        segs = self.seg(40, 16)
        bm = bmesh.new()
        add_sweep(bm, path, rr, segs, cap=False)
        o = self.put(name + "_001", bm, "ESCAPE", mat, angle=70)
        me = o.data
        heat = me.attributes.new("heat", 'FLOAT', 'POINT')
        total = len(path)
        for i in range(len(me.vertices)):
            t = min(total - 1, i // segs) / (total - 1)
            heat.data[i].value = min(1.0, math.exp(-((t - heat_peak) / 0.15) ** 2) + 0.45 * math.exp(-((t - heat_peak - 0.24) / 0.12) ** 2))
        if welds and self.hi:
            bmw = bmesh.new()
            for k in range(4, len(path) - 4, 7):
                p = path[k]
                dv = (path[k + 1] - path[k - 1]).normalized()
                r0 = rr[k]
                prof_w = [(r0 + 0.0002 + 0.0011 * math.sqrt(max(0.0, 1 - ((j - 4) / 4) ** 2)), (j - 4) * 0.00085) for j in range(9)]
                add_lathe(bmw, prof_w, 64, frame(p, dv), rfun=lambda a, j, r: r + 0.00035 * (0.5 + 0.5 * sin(a * 140)))
            self.put(name + "_Welds_001", bmw, "ESCAPE", "weld", angle=80)
        bm = bmesh.new()
        port, pd = ctrl[0], (ctrl[1] - ctrl[0]).normalized()
        add_cyl(bm, crad[0] + 0.011, 0.012, 32, frame(port, pd))
        self.put(name + "_Flange_001", bm, "ESCAPE", "chrome")

    def silencer(self, s0, s1, R, shield=False):
        sd = (s1 - s0).normalized()
        Ls = (s1 - s0).length
        bm = bmesh.new()
        add_lathe(bm, [(0.016, -0.004), (0.020, 0.0), (R - 0.001, 0.055), (R, 0.06), (R, Ls - 0.035), (R - 0.001, Ls - 0.03), (R, Ls - 0.026),
                       (R - 0.0035, Ls - 0.008), (0.022, Ls), (0.019, Ls + 0.012), (0.0175, Ls + 0.012)], 64, frame(s0, sd))
        self.put("EXH_Silencer_001", bm, "ESCAPE", "titanium_brushed", angle=40)
        if self.hi:
            bm = bmesh.new()
            for ring_t in (0.064, Ls - 0.032):
                for i in range(14):
                    a = 2 * pi * i / 14
                    n_ = M.Rotation(a, 3, sd) @ sd.orthogonal().normalized()
                    add_lathe(bm, [(0.0005, 0.0), (0.0022, 0.0), (0.0019, 0.0011), (0.0005, 0.0015)], 10, frame(s0 + sd * ring_t + n_ * (R + 0.0003), n_))
            self.put("EXH_SilencerRivets_001", bm, "ESCAPE", "alu_polish")
        if shield:
            bm = bmesh.new()
            pts = []
            add_box(bm, (0.012, 0.045, Ls * 0.6), frame(s0 + sd * Ls * 0.45 + V((R + 0.004, 0, 0)), sd, (0, 0, 1)), 0.004, 2)
            self.put("EXH_HeatShield_001", bm, "ESCAPE", "alu_black")
        bm = bmesh.new()
        sa = s0 + sd * Ls * 0.55 + V((-0.02, 0, 0.03))
        y_t = sa.y
        sb = V((self.c['rail_w'] + 0.006, y_t - 0.03, self.rail_z(y_t - 0.03) - 0.005))
        add_box(bm, (0.022, 0.006, (sb - sa).length), frame((sa + sb) / 2, sb - sa, (0, 1, 0)), 0.002)
        add_lathe(bm, [(R + 0.001, 0.0), (R + 0.003, 0.0), (R + 0.003, 0.02), (R + 0.001, 0.02)], 48, frame(s0 + sd * Ls * 0.55, sd), closed=True)
        self.put("EXH_SilencerBracket_001", bm, "ESCAPE", "alu_black")

    def megaphone(self, a, b):
        sd = (b - a).normalized()
        L = (b - a).length
        bm = bmesh.new()
        add_lathe(bm, [(0.019, -0.01), (0.021, 0.0), (0.03, L * 0.35), (0.048, L * 0.92), (0.05, L), (0.046, L + 0.004), (0.036, L + 0.004)],
                  64, frame(a, sd))
        self.put("EXH_Megaphone_001", bm, "ESCAPE", "chrome", angle=40)
        bm = bmesh.new()
        sa = a + sd * L * 0.6 + V((-0.02, 0, 0.03))
        sb = V((self.c['rail_w'] + 0.006, sa.y - 0.02, self.rail_z(sa.y - 0.02) - 0.005))
        add_box(bm, (0.02, 0.006, (sb - sa).length), frame((sa + sb) / 2, sb - sa, (0, 1, 0)), 0.002)
        self.put("EXH_MegaphoneBracket_001", bm, "ESCAPE", "alu_black")

    # ================================================================ TANQUE
    def tank(self):
        c, T = self.c, self.c['tank']
        T0, T1 = T['y0'], T['y1']
        NS, NA = self.seg(36, 20), self.seg(48, 28)
        hd = self.head_pt(self.t_low + 0.55 * (self.t_top - self.t_low))
        def bb_z(y):
            k = (y - self.sj.y) / (hd.y - self.sj.y)
            return self.sj.z + (hd.z - self.sj.z) * k
        top_k = catmull_scalar(T['top'], 10)
        wid_k = catmull_scalar(T['wid'], 10)
        def sample(arr, t):
            f = t * (len(arr) - 1)
            i = min(int(f), len(arr) - 2)
            return arr[i] + (arr[i + 1] - arr[i]) * (f - i)
        bm = bmesh.new()
        rings = []
        for i in range(NS):
            t = i / (NS - 1)
            y = T0 + (T1 - T0) * t
            zb = bb_z(y) - T['drop']
            zt = sample(top_k, t)
            w = sample(wid_k, t)
            e = 1.0
            if t > 0.86:
                e = max(0.1, math.sqrt(max(0.0, 1 - ((t - 0.86) / 0.14) ** 2)))
            if t < 0.04:
                e = 0.55 + 0.45 * (t / 0.04)
            zc, hz = (zt + zb) / 2, (zt - zb) / 2
            ring = []
            for k in range(NA):
                a = 2 * pi * k / NA - pi / 2
                ca, sa = cos(a), sin(a)
                x = w * e * math.copysign(abs(ca) ** (2 / 2.6), ca)
                z = zc + hz * (e ** 0.6) * math.copysign(abs(sa) ** (2 / 3.0 if sa > 0 else 2 / 6.0), sa)
                if sa < -0.35 and abs(x) < 0.05:
                    z += (T['drop'] - 0.004) * (1 - (abs(x) / 0.05) ** 2)
                ring.append(bm.verts.new((x, y, z)))
            rings.append(ring)
        for i in range(NS - 1):
            for k in range(NA):
                k2 = (k + 1) % NA
                bm.faces.new((rings[i][k], rings[i + 1][k], rings[i + 1][k2], rings[i][k2]))
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[-1])
        tank = self.put("BDY_Tank_001", bm, "CARROCERIA", "tank_livery", subsurf=2 if self.hi else 1)
        self.mounts["TankMount"] = V((0, (T0 + T1) / 2, sample(top_k, 0.5)))
        bm = bmesh.new()
        cap_t = 0.6
        cap_p = V((0, T0 + (T1 - T0) * cap_t, sample(top_k, cap_t) + 0.002))
        add_lathe(bm, [(0.0005, 0.0), (0.037, 0.0), (0.038, 0.006), (0.033, 0.012), (0.012, 0.014), (0.0005, 0.0145)], 48, frame(cap_p, (0, -0.15, 1)))
        self.put("BDY_FuelCap_001", bm, "CARROCERIA", "chrome")
        bm = bmesh.new()
        for s in ((-1, 1) if c.get('knee_pads', True) else ()):
            t = 0.28
            y = T0 + (T1 - T0) * t
            zc = (sample(top_k, t) + bb_z(y) - T['drop']) / 2
            n_ = V((s, 0, 0.12)).normalized()
            add_prism(bm, ellipse2d(0, 0, 0.055, 0.032, 40), 0.006, frame(V((s * (sample(wid_k, t) - 0.006), y, zc + 0.01)), n_, (0, 1, 0)), 0.002, 2)
        self.put("BDY_KneePads_001", bm, "CARROCERIA", "rubber")
        if c['letter'] and self.hi:
            for s in (-1, 1):
                cu = bpy.data.curves.new(f"{self.P}_TankLetter_{'R' if s > 0 else 'L'}", 'FONT')
                cu.body = c['letter']
                cu.size = 0.040
                cu.extrude = 0.0006
                cu.shear = 0.25
                cu.align_x = 'CENTER'
                cu.align_y = 'CENTER'
                to = bpy.data.objects.new(f"{self.P}_BDY_TankLetter_{'R' if s > 0 else 'L'}_001", cu)
                self.C["CARROCERIA"].objects.link(to)
                t = 0.56
                y = T0 + (T1 - T0) * t
                to.location = (s * (sample(wid_k, t) + 0.004), y, (sample(top_k, t) + bb_z(y) - T['drop']) / 2 + 0.025)
                to.rotation_euler = (rad(90), 0, rad(90) if s > 0 else rad(-90))
                to.data.materials.append(self.MAT["decal"])
                sw = to.modifiers.new("ShrinkToTank", 'SHRINKWRAP')
                sw.target = tank
                sw.wrap_method = 'NEAREST_SURFACEPOINT'
                sw.offset = 0.0004
                self.parts[to.name] = to

    # ================================================================ SILLÍN
    def seat(self):
        c = self.c
        kind = c['seat']
        S0, S1 = c['seat_y0'], c['seat_y1']
        NS2, NA2 = self.seg(40, 22), self.seg(44, 26)
        thick = {'drag': 0.06, 'cafe': 0.055, 'bench': 0.085, 'solo': 0.06, 'enduro': 0.09}[kind]
        width = {'drag': 0.108, 'cafe': 0.105, 'bench': 0.118, 'solo': 0.12, 'enduro': 0.085}[kind]
        def zt_at(t, y):
            base = self.rail_z(y) + 0.008 + thick
            if kind == 'cafe':
                base -= 0.012 * t
            if kind == 'solo':
                base += 0.035 * math.sin(pi * t)
            return base
        def w_at(t):
            w = width
            if kind == 'solo':
                w = width * (0.55 + 0.45 * math.sin(pi * min(1.0, t * 1.3)) if t < 0.77 else 0.55 + 0.45)
                w = width * (0.45 + 0.55 * (1 - abs(t - 0.38) / 0.62))
            if t > 0.86:
                w -= (width * 0.37) * ((t - 0.86) / 0.14) ** 1.5
            return w
        bm = bmesh.new()
        rings = []
        for i in range(NS2):
            t = i / (NS2 - 1)
            y = S0 + (S1 - S0) * t
            zb = self.rail_z(y) + 0.006 + (0.04 if kind == 'solo' else 0.0)
            zt = zt_at(t, y) + (0.04 if kind == 'solo' else 0.0)
            if t > 0.86:
                zt -= 0.03 * ((t - 0.86) / 0.14) ** 2
            w = w_at(t)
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
        self.put("BDY_Seat_001", bm, "CARROCERIA", "leather", subsurf=2 if self.hi else 1)
        self.mounts["SeatMount"] = V((0, S0 + (S1 - S0) * 0.45, zt_at(0.45, S0 + (S1 - S0) * 0.45)))
        if self.hi:
            bm, bms = bmesh.new(), bmesh.new()
            for s in (-1, 1):
                edge = []
                for i in range(2, NS2 - 2):
                    t = i / (NS2 - 1)
                    y = S0 + (S1 - S0) * t
                    zt = zt_at(t, y) + (0.04 if kind == 'solo' else 0.0)
                    if t > 0.86:
                        zt -= 0.03 * ((t - 0.86) / 0.14) ** 2
                    edge.append(V((s * (w_at(t) - 0.013), y, zt - 0.006)))
                add_sweep(bm, edge, 0.0028, 8)
                for i in range(len(edge) - 1):
                    a, b = edge[i], edge[i + 1]
                    nst = int((b - a).length / 0.0085)
                    for j in range(nst):
                        p = a.lerp(b, (j + 0.5) / max(nst, 1)) + V((-s * 0.0075, 0, 0.0035))
                        add_cyl(bms, 0.0009, 0.005, 6, frame(p, b - a), r2=0.0009)
            self.put("BDY_SeatPiping_001", bm, "CARROCERIA", "leather")
            self.put("BDY_SeatStitches_001", bms, "CARROCERIA", "stitch", angle=80)
        if kind == 'solo':
            bm = bmesh.new()
            for s in (-1, 1):
                y = S0 + 0.06
                add_helix(bm, V((0.07 * s, y, self.rail_z(y) + 0.005)), V((0.07 * s, y, self.rail_z(y) + 0.05)), 0.014, 0.0032, 5.5, 8, 20, False)
            self.put("BDY_SeatSprings_001", bm, "CARROCERIA", "chrome")
        if kind == 'cafe':
            # colín jorobado pintado
            y0, y1 = c['tail_y'] - 0.02, c['seat_y0'] + 0.12
            bm = bmesh.new()
            rings = []
            N = self.seg(20, 12)
            for i in range(N):
                t = i / (N - 1)
                y = y0 + (y1 - y0) * t
                zb = self.rail_z(y) + 0.005
                h = 0.12 * math.sin(pi * min(1, (1 - t) * 0.9 + 0.1)) + 0.02
                h *= (1 - t ** 3)
                w = 0.10 * (0.7 + 0.3 * math.sin(pi * (1 - t) * 0.5 + 0.5))
                ring = []
                for k in range(32):
                    a = 2 * pi * k / 32 - pi / 2
                    ca, sa = cos(a), sin(a)
                    ring.append(bm.verts.new((w * math.copysign(abs(ca) ** 0.7, ca), y, zb + h * 0.5 + h * 0.5 * math.copysign(abs(sa) ** 0.6, sa))))
                rings.append(ring)
            for i in range(N - 1):
                for k in range(32):
                    k2 = (k + 1) % 32
                    bm.faces.new((rings[i][k], rings[i + 1][k], rings[i + 1][k2], rings[i][k2]))
            bm.faces.new(list(reversed(rings[0])))
            bm.faces.new(rings[-1])
            self.put("BDY_TailCowl_001", bm, "CARROCERIA", "paint", subsurf=1)
        bm = bmesh.new()
        add_box(bm, (0.13, 0.012, 0.018), M.Translation((0, c['tail_y'] - 0.022, c['tail_z'] - 0.012)), 0.004, 2)
        self.put("BDY_TailLED_001", bm, "CARROCERIA", "led_red")

    # ================================================================ EXTRAS
    def extras(self):
        c = self.c
        # estriberas
        bm, bmp = bmesh.new(), bmesh.new()
        py = self.PIVOT.y - 0.045
        pz = self.PIVOT.z - 0.017
        for s in (-1, 1):
            x = self.arm_x() * s
            add_prism(bm, [(py + 0.035, pz + 0.078), (py - 0.045, pz + 0.078), (py - 0.085, pz + 0.008), (py - 0.065, pz - 0.042),
                           (py - 0.015, pz - 0.052), (py + 0.045, pz + 0.008)], 0.006, M.Translation((x - 0.004 * s, 0, 0)) @ SWAP, 0.0018, 2)
            add_lathe(bmp, [(0.0005, 0.0)] + [(0.0105 + (0.0012 if k % 2 else 0.0), 0.004 + k * 0.004) for k in range(14)]
                      + [(0.012, 0.062), (0.0005, 0.064)], 24, frame((x, py, pz), (s, -0.12, 0)))
        self.put("CHS_RearSets_001", bm, "CHASIS", "alu_black")
        self.put("CHS_Footpegs_001", bmp, "CHASIS", "alu_polish")
        # faro
        if c['light'] in ('round', 'bubble'):
            hp = self.head_pt(self.t_low + 0.03) + (-self.NB) * 0.155
            fwd = V((0, 1, -0.05)).normalized()
            R = 0.085
            bm = bmesh.new()
            add_lathe(bm, [(0.0005, -0.07), (0.04, -0.068), (0.07, -0.05), (R, -0.015), (R + 0.001, 0.0)], 48, frame(hp, fwd))
            self.put("ACC_HeadlightShell_001", bm, "CONTROLES", "headlight_shell")
            bm = bmesh.new()
            add_lathe(bm, [(R + 0.002, -0.004), (R + 0.006, 0.0), (R + 0.006, 0.008), (R - 0.003, 0.012)], 64, frame(hp, fwd), closed=True)
            self.put("ACC_HeadlightRing_001", bm, "CONTROLES", "chrome")
            bm = bmesh.new()
            add_lathe(bm, [(0.0005, 0.016), (R * 0.5, 0.0145), (R - 0.002, 0.009)], 64, frame(hp, fwd))
            self.put("ACC_HeadlightLens_001", bm, "CONTROLES", "glass")
            bm = bmesh.new()
            add_lathe(bm, [(0.0005, -0.03), (R * 0.45, -0.034), (R * 0.85, -0.012), (R - 0.004, 0.004)], 48, frame(hp, fwd))
            self.put("ACC_HeadlightReflector_001", bm, "CONTROLES", "chrome")
            bm = bmesh.new()
            for s in (-1, 1):
                a = hp + V((s * (R + 0.004), -0.03, 0.0))
                b = self.fork_pt(self.t_low - 0.03, c['fork_x'] * s)
                add_box(bm, (0.006, 0.025, (b - a).length + 0.02), frame((a + b) / 2, b - a, (0, 1, 0)), 0.002)
            self.put("ACC_HeadlightBrackets_001", bm, "CONTROLES", "alu_black")
            if c['light'] == 'bubble':
                bm = bmesh.new()
                rings = []
                for i in range(16):
                    t = i / 15
                    ring = []
                    for k in range(40):
                        a = pi * k / 39
                        r_ = 0.23 * (1 - 0.15 * t)
                        ring.append(bm.verts.new(hp + V((0, -0.07 + t * 0.12, 0)) + V((r_ * cos(a) * 1.05, 0, r_ * sin(a) * 0.85 - 0.06 + t * 0.03)) * (0.82 + 0.18 * (1 - t))))
                    rings.append(ring)
                for i in range(15):
                    for k in range(39):
                        bm.faces.new((rings[i][k], rings[i + 1][k], rings[i + 1][k + 1], rings[i][k + 1]))
                o = self.put("BDY_HalfFairing_001", bm, "CARROCERIA", "paint")
                so = o.modifiers.new("Thick", 'SOLIDIFY')
                so.thickness = 0.004
                o.modifiers.new("Sub", 'SUBSURF').levels = 1
        if c['plate']:
            hp = self.head_pt(self.t_low + 0.06) + (-self.NB) * 0.1
            bm = bmesh.new()
            pts = [(-0.11, -0.13), (0.11, -0.13), (0.125, 0.05), (0.07, 0.14), (-0.07, 0.14), (-0.125, 0.05)]
            add_prism(bm, pts, 0.004, frame(hp, V((0, 1, 0.35)).normalized(), (1, 0, 0)), 0.0015, 2)
            self.put("BDY_NumberPlate_001", bm, "CARROCERIA", "plastic_white")
        # guardabarros
        if c['f_fender'] != 'none':
            if c['f_fender'] == 'high':
                self.fender("BDY_FenderFront_001", self.FA, self.rF + 0.09, 0.095, 60, 160, plastic=True,
                            lift=self.fork_pt(self.t_low - 0.04).z - self.FA.z - (self.rF + 0.09))
            else:
                self.fender("BDY_FenderFront_001", self.FA, self.rF + 0.018, c['f_w'] + 0.03, 30, 150)
        if c['r_fender'] != 'none':
            if c['r_fender'] == 'high':
                self.fender("BDY_FenderRear_001", self.RA, self.rR + 0.05, 0.11, 60, 140, plastic=True)
            else:
                self.fender("BDY_FenderRear_001", self.RA, self.rR + 0.022, c['r_w'] + 0.03, 40, 150)

    def fender(self, name, axle, R, width, a0, a1, plastic=False, lift=0.0):
        bm = bmesh.new()
        N, K = 40, 10
        rows = []
        for i in range(N):
            a = rad(a0 + (a1 - a0) * i / (N - 1))
            row = []
            for k in range(K):
                u = -1 + 2 * k / (K - 1)
                rr = R - 0.012 * u * u
                p = V((u * width / 2, rr * cos(a), rr * sin(a))) + axle + V((0, 0, lift))
                row.append(bm.verts.new(p))
            rows.append(row)
        for i in range(N - 1):
            for k in range(K - 1):
                bm.faces.new((rows[i][k], rows[i + 1][k], rows[i + 1][k + 1], rows[i][k + 1]))
        o = self.put(name, bm, "CARROCERIA", "plastic_white" if plastic else "paint")
        so = o.modifiers.new("Thick", 'SOLIDIFY')
        so.thickness = 0.003
        return o

    def make_mounts(self):
        mc = new_col(f"{self.P}_MOUNTS", self.root)
        self.mounts.setdefault("EngineMount", self.O)
        self.mounts["SwingarmPivot"] = self.PIVOT
        for k, p in self.mounts.items():
            e = bpy.data.objects.new(f"{self.P}_MOUNT_{k}", None)
            e.empty_display_size = 0.04
            e.location = p
            mc.objects.link(e)
