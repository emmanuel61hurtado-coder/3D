# Catálogo Real — módulo de moto clásica de dos tiempos refrigerada por aire (doble propósito / trabajo).
# Parte del generador RXQ (motor 2T aleteado, rines de rayos, cámara de expansión, monoamortiguador) y le añade lo que
# distingue a estas motos: frenos de tambor con plato, leva, palanca y brazo de reacción; carenado de faro de plástico;
# tapas laterales portanúmero; pedal de arranque; bomba de engrase separado (Autolube) con su cable.
import bmesh
from math import sin, cos, pi, radians as rad
from mathutils import Vector as V, Matrix as M
from rxq_lib import *
from rxq_bike import Bike, SWAP

X = V((1, 0, 0))


class ClassicBike(Bike):
    def __init__(self, cfg, MAT, root, prefix):
        super().__init__(cfg, MAT, root, prefix)
        self.C["LUCES"] = new_col(f"{prefix}_LUCES", root)
        if self.c['classic'].get('pipe_paint'):
            # cámara de expansión pintada de negro mate resistente al calor (sin tornasol de acero desnudo)
            self.MAT = {**self.MAT, 'heat_pipe': self.MAT[self.c['classic']['pipe_paint']]}

    # ================================================================ ADMISIÓN: CARBURADOR A CAJA DE AIRE BAJO EL ASIENTO
    def intake_system(self):
        ab = self.c['classic'].get('airbox')
        if not ab:
            return super().intake_system()
        self.c['intake'] = 'stack'
        super().intake_system()
        import bpy
        o = self.parts.pop("ENG_IntakeTrim_001", None)
        if o:
            bpy.data.objects.remove(o, do_unlink=True)
        ip, idir = self.intakes[0]
        d = (idir + V((0, 0, 0.12))).normalized()
        carb_c = ip + d * 0.075 + V((0, 0, 0.005))
        cd = V((0, d.y, 0.02)).normalized()
        f0 = carb_c + cd * 0.046
        cen = V(ab['center'])
        sx, sy, sz = ab['size']
        bm, bmb = bmesh.new(), bmesh.new()
        add_box(bm, (sx, sy, sz), M.Translation(cen), 0.025, 3)
        add_box(bm, (sx + 0.006, 0.012, sz * 0.7), M.Translation(cen + V((0, -sy / 2 + 0.03, 0))), 0.004, 2)
        self.put("ENG_Airbox_001", bm, "MOTOR", "black_plastic")
        mouth = cen + V((0, sy / 2, -sz * 0.15))
        add_sweep(bmb, catmull([f0, f0 + cd * 0.03, mouth + V((0, 0.05, -0.02)), mouth], 8), 0.028, 24)
        prof = [(0.028 + (0.004 if k % 2 else 0.0), k * 0.008) for k in range(7)]
        add_lathe(bmb, prof, 24, frame(f0 + cd * 0.004, cd))
        self.put("ENG_AirboxBoot_001", bmb, "MOTOR", "rubber_boot")

    # ================================================================ FRENOS DE TAMBOR
    def drum(self, tag, axle, hub_w, R, side):
        """Tambor con aletas de refrigeración en el lado del plato y plato de freno con leva y palanca."""
        d = self.c['drum']
        bm, bmp, bmh = bmesh.new(), bmesh.new(), bmesh.new()
        x0, x1 = side * 0.004, side * (hub_w + 0.004)
        lo, hi_ = min(x0, x1), max(x0, x1)
        add_lathe(bm, [(0.03, lo), (R, lo), (R + 0.003, lo + 0.004), (R + 0.003, hi_ - 0.004), (R, hi_), (0.03, hi_)], 56,
                  frame((0, 0, 0), X, (0, 0, 1)), closed=True)
        nf = 5
        for k in range(nf):
            xf = lo + 0.008 + (hi_ - lo - 0.016) * k / (nf - 1)
            add_lathe(bm, [(R, xf - 0.0016), (R + 0.0085, xf - 0.001), (R + 0.0085, xf + 0.001), (R, xf + 0.0016)], 56,
                      frame((0, 0, 0), X, (0, 0, 1)), closed=True)
        self.put(f"WHL_{tag}DrumHub_001", bm, "RUEDAS", "alu_cast_fins", angle=40).location = axle
        # plato de freno (fundición) con nervio, boss de la leva y tapón de inspección
        xp = side * (hub_w + 0.012)
        add_lathe(bmp, [(0.012, -0.006), (R + 0.006, -0.006), (R + 0.007, -0.002), (R + 0.005, 0.004), (R * 0.55, 0.008),
                        (0.016, 0.009)], 56, frame(V((xp, 0, 0)), X * side, (0, 0, 1)), closed=False)
        ca = rad(d[f'{tag.lower()}_cam'])
        cam = V((xp + side * 0.006, R * 0.62 * cos(ca), R * 0.62 * sin(ca)))
        add_cyl(bmp, 0.013, 0.014, 20, frame(cam, X))
        sa = ca + pi
        stop = V((xp, (R + 0.004) * cos(sa), (R + 0.004) * sin(sa)))
        add_box(bmp, (0.012, 0.03, 0.022), frame(stop, V((0, cos(sa), sin(sa))), X), 0.004, 2)
        self.put(f"WHL_{tag}BrakePlate_001", bmp, "RUEDAS", "alu_cast", angle=40).location = axle
        # palanca de la leva + tornillería
        la = rad(d[f'{tag.lower()}_lever'])
        tip = cam + V((side * 0.004, 0.075 * cos(la), 0.075 * sin(la)))
        add_box(bmh, (0.006, 0.016, (tip - cam).length + 0.014), frame((cam + tip) / 2 + X * side * 0.004, tip - cam, X), 0.003, 2)
        add_hex(bmh, cam + X * side * 0.011, X * side, 0.0065, 0.006)
        add_hex(bmh, V((xp + side * 0.009, 0, 0)), X * side, 0.012, 0.01)
        self.put(f"WHL_{tag}BrakeLever_001", bmh, "RUEDAS", "zinc", angle=50).location = axle
        return axle + cam, axle + tip, axle + stop

    def brakes(self):
        c, d = self.c, self.c['drum']
        hwF = 0.048
        hwR = 0.058 + max(0, c['r_w'] - 0.1) * 0.5
        cam, tip, stop = self.drum("Front", self.FA, hwF, d['f_r'], d['f_side'])
        # cable del freno delantero: de la palanca, por delante de la barra, a la maneta
        s = d['f_side']
        bm = bmesh.new()
        top = self.fork_pt(self.t_low - 0.12, s * (c['fork_x'] + 0.03)) + V((0, 0.03, 0))
        add_sweep(bm, catmull([tip, tip + V((s * 0.01, 0.04, 0.06)), self.fork_pt(0.34, s * (c['fork_x'] + 0.028)) + V((0, 0.03, 0)),
                               top], 8), 0.0035, 8)
        self.put("CTL_FrontBrakeCable_001", bm, "CONTROLES", "black_rubber_soft")
        # brazo de reacción delantero: tetón del plato encajado en la botella
        bm = bmesh.new()
        foot = self.fork_pt(0.05, s * c['fork_x'])
        add_between(bm, stop + X * s * 0.004, V((foot.x, foot.y - 0.01, foot.z + 0.01)), 0.006, 10)
        self.put("WHL_FrontTorqueStop_001", bm, "RUEDAS", "alu_cast")
        # trasero: plato en el lado derecho con varilla al pedal y tirante de reacción al basculante
        cam, tip, stop = self.drum("Rear", self.RA, hwR, d['r_r'], d['r_side'])
        s = d['r_side']
        P = self.PIVOT
        aw = self.arm_x() * s
        bm = bmesh.new()
        ped = V((aw + s * 0.022, P.y - 0.03, P.z - 0.07))
        add_between(bm, tip, ped, 0.0035, 10)
        add_helix(bm, tip.lerp(ped, 0.05), tip.lerp(ped, 0.2), 0.0075, 0.0012, 6, 6, 12)
        add_hex(bm, tip + (ped - tip).normalized() * 0.012, (ped - tip).normalized(), 0.0055, 0.008)
        self.put("CTL_RearBrakeRod_001", bm, "CONTROLES", "zinc")
        bm = bmesh.new()
        arm_pt = V((aw + s * 0.014, self.RA.y + 0.26, self.RA.z + (P.z - self.RA.z) * (0.26 / P.y) - 0.03))
        add_between(bm, stop + X * s * 0.006, arm_pt, 0.0055, 10)
        for p in (stop + X * s * 0.006, arm_pt):
            add_hex(bm, p + X * s * 0.006, X * s, 0.0055, 0.006)
        self.put("WHL_RearTorqueRod_001", bm, "RUEDAS", "black_powder")
        # pedal de freno (der.) que recibe la varilla
        bm = bmesh.new()
        pv = V((aw + s * 0.03, P.y - 0.02, P.z - 0.015))
        pad = V((aw + s * 0.045, P.y + 0.16, P.z - 0.03))
        add_sweep(bm, [ped, pv, pv.lerp(pad, 0.5) + V((0, 0, -0.02)), pad], 0.0065, 10)
        add_box(bm, (0.028, 0.035, 0.01), M.Translation(pad), 0.003)
        self.put("ACC_BrakePedal_001", bm, "CONTROLES", "black_powder")

    # ================================================================ EXTRAS DE LA CLÁSICA 2T
    def extras(self):
        super().extras()
        c, k = self.c, self.c['classic']
        O, hw = self.O, self.case_hw
        # carenado de faro de plástico (portanúmero delantero) con soportes
        if k.get('cowl'):
            cw = k['cowl']
            hp = self.head_pt(self.t_low + 0.03) + (-self.NB) * 0.155
            bm = bmesh.new()
            w, h, dpt = cw['w'], cw['h'], cw['d']
            prof = [(-w / 2, -h * 0.55), (w / 2, -h * 0.55), (w * 0.56, h * 0.15), (w * 0.42, h * 0.5), (-w * 0.42, h * 0.5),
                    (-w * 0.56, h * 0.15)]
            fwd = V((0, 1, -0.05)).normalized()
            add_prism(bm, prof, dpt, frame(hp - fwd * 0.03 + V((0, 0, cw.get('dz', 0.0))), fwd, (0, 0, 1)), 0.012, 3)
            self.put("BDY_HeadlightCowl_001", bm, "CARROCERIA", "plastic_white")
        # tapas laterales portanúmero (bajo el asiento, a ambos lados)
        sp = k['side_panels']
        bm = bmesh.new()
        for s in (-1, 1):
            add_prism(bm, sp['profile'], 0.004, M.Translation((s * sp['x'], 0, 0)) @ SWAP, 0.004, 2)
        o = self.put("BDY_SideCovers_001", bm, "CARROCERIA", "plastic_white")
        bm = bmesh.new()
        cy = sum(p[0] for p in sp['profile']) / len(sp['profile'])
        cz = sum(p[1] for p in sp['profile']) / len(sp['profile'])
        for s in (-1, 1):
            add_box(bm, (0.002, sp['plate'][0], sp['plate'][1]), M.Translation((s * (sp['x'] + 0.003), cy, cz)), 0.006, 2)
        self.put("BDY_SideNumberPlates_001", bm, "CARROCERIA", "paint")
        # pedal de arranque (lado derecho, plegado hacia atrás)
        bm = bmesh.new()
        ky, kz = k['kick']
        ks = V((hw + 0.012, ky, kz))
        add_cyl(bm, 0.011, 0.02, 16, frame(ks, X))
        arm_end = ks + V((0.025, -0.15, 0.05))
        add_sweep(bm, [ks + X * 0.008, ks + V((0.02, -0.04, 0.012)), arm_end], 0.0075, 10)
        add_lathe(bm, [(0.0005, 0.0), (0.009, 0.0)] + [(0.0105 + (0.0012 if j % 2 else 0.0), 0.004 + j * 0.004) for j in range(8)]
                  + [(0.009, 0.038), (0.0005, 0.04)], 16, frame(arm_end, X))
        self.put("ENG_KickStarter_001", bm, "MOTOR", "chrome")
        # bomba Autolube (tapa derecha) con su cable al puño y el tubo de aceite
        bm, bmc = bmesh.new(), bmesh.new()
        ay, az = k['autolube']
        pc = V((hw + 0.008, ay, az))
        add_box(bm, (0.018, 0.045, 0.035), M.Translation(pc), 0.005, 2)
        add_cyl(bm, 0.009, 0.012, 16, frame(pc + V((0.012, 0, 0.004)), X))
        self.put("ENG_AutolubePump_001", bm, "MOTOR", "alu_cast")
        g0, dg = self.grips[1]
        add_sweep(bmc, catmull([pc + V((0.012, 0.0, 0.02)), pc + V((0.03, 0.06, 0.18)), V((0.12, self.sj.y + 0.10, self.sj.z + 0.18)),
                                g0 - dg * 0.02 + V((0, -0.01, -0.03))], 8), 0.0032, 8)
        self.put("CTL_AutolubeCable_001", bmc, "CONTROLES", "black_rubber_soft")
        bm = bmesh.new()
        add_sweep(bm, catmull([pc + V((0.005, -0.02, 0.02)), pc + V((0.02, -0.08, 0.10)), V((sp['x'] - 0.02, cy, cz + 0.04))], 6),
                  0.0035, 8)
        self.put("ENG_OilFeedLine_001", bm, "MOTOR", "silicone_red" if k.get('oil_line_red') else "black_rubber_soft")
