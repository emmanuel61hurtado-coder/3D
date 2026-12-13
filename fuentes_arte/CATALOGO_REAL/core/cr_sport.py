# Catálogo Real — módulo de superdeportiva con carenado integral.
# Añade a ModernBike: cúpula/nariz (carcasa abierta), parabrisas, toma de aire dinámica central, faros LED en la toma,
# luces de posición LED rasgadas, carenados laterales, quilla, paneles interiores, alerones y tablero tras la cúpula.
# Toda la forma sale de cfg['fairing'] de la ficha; aquí no hay medidas de un modelo concreto.
import bmesh, math
from math import sin, cos, pi, radians as rad
from mathutils import Vector as V, Matrix as M
from rxq_lib import *
from cr_geom import se, rsweep, panel
from cr_modern import ModernBike

X = V((1, 0, 0))


def _lerp_samples(samples, y):
    """Interpola una sección de la carcasa a una Y cualquiera."""
    ss = sorted(samples, key=lambda s: s[0])
    if y <= ss[0][0]:
        return ss[0]
    for a, b in zip(ss, ss[1:]):
        if a[0] <= y <= b[0]:
            k = (y - a[0]) / (b[0] - a[0])
            return tuple(a[i] + (b[i] - a[i]) * k for i in range(len(a)))
    return ss[-1]


def shell_point(samples, y, a_deg):
    """Punto de la carcasa a la altura Y y ángulo a (0° = lado derecho a media altura, 90° = arriba)."""
    _, zc, w, hu, hd, alo, ex, ez = _lerp_samples(samples, y)
    a = rad(a_deg)
    ca, sa = cos(a), sin(a)
    return V((w * se(ca, ex), y, zc + (hu if sa > 0 else hd) * se(sa, ez)))


def shell_y(bm, samples, m=40, nsub=4):
    """Carcasa abierta por abajo a lo largo de Y. samples: [(y, zc, semiancho, alto_arriba, alto_abajo, ang_inf°, ex, ez)].
    Cada sección es un arco que baja por los costados hasta ang_inf bajo la horizontal (carenado abierto por debajo)."""
    ss = sorted(samples, key=lambda s: s[0])
    ys = []
    for a, b in zip(ss, ss[1:]):
        for k in range(nsub):
            ys.append(a[0] + (b[0] - a[0]) * k / nsub)
    ys.append(ss[-1][0])
    rows = []
    for y in ys:
        alo = _lerp_samples(ss, y)[5]
        row = []
        for q in range(m):
            a = -alo + (180 + 2 * alo) * q / (m - 1)
            row.append(bm.verts.new(shell_point(ss, y, a)))
        rows.append(row)
    for i in range(len(rows) - 1):
        for q in range(m - 1):
            bm.faces.new((rows[i][q], rows[i][q + 1], rows[i + 1][q + 1], rows[i + 1][q]))
    return rows


def screen_shell(bm, nose, sc, m=36, nu=24):
    """Parabrisas: arco entre los ángulos a_edge y 180-a_edge sobre la cúpula, elevado según 'lift' [(y, elevación)]."""
    ae = sc['a_edge']
    lift = sorted(sc['lift'])
    def lift_at(y):
        if y <= lift[0][0]:
            return lift[0][1]
        for (ya, la), (yb, lb) in zip(lift, lift[1:]):
            if ya <= y <= yb:
                return la + (lb - la) * (y - ya) / (yb - ya)
        return lift[-1][1]
    rows = []
    sae = sin(rad(ae))
    for i in range(nu):
        y = sc['y0'] + (sc['y1'] - sc['y0']) * i / (nu - 1)
        L = lift_at(y)
        row = []
        for q in range(m):
            a = ae + (180 - 2 * ae) * q / (m - 1)
            p = shell_point(nose, y, a) + V((0, 0, 0.0015))
            k = max(0.0, (sin(rad(a)) - sae) / (1 - sae))
            row.append(p + V((0, 0, L * (k ** 0.7))))
        rows.append(row)
    vs = [[bm.verts.new(p) for p in r] for r in rows]
    for i in range(nu - 1):
        for q in range(m - 1):
            bm.faces.new((vs[i][q], vs[i][q + 1], vs[i + 1][q + 1], vs[i + 1][q]))
    edges = [[r[0] for r in rows], [r[-1] for r in rows], rows[0]]
    return rows, edges


class SportBike(ModernBike):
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

    # ================================================================ CARENADO INTEGRAL
    def fairing(self):
        fa = self.c['fairing']
        nose = fa['nose']
        # cúpula / nariz
        bm = bmesh.new()
        shell_y(bm, nose, m=self.seg(56, 28), nsub=self.seg(6, 3))
        o = self.put("BDY_UpperFairing_001", bm, "CARROCERIA", fa.get('nose_mat', 'paint'))
        self.solid(o, 0.0035, 2)
        # parabrisas ahumado: nace de la superficie de la cúpula y se levanta hacia atrás
        sc = fa['screen']
        bm = bmesh.new()
        rows, edges = screen_shell(bm, nose, sc, m=self.seg(36, 18), nu=self.seg(24, 12))
        o = self.put("BDY_Windscreen_001", bm, "CARROCERIA", "screen_tint")
        self.solid(o, 0.003, 2)
        bm = bmesh.new()
        for edge in edges:
            add_sweep(bm, edge, 0.0026, 8)
        self.put("BDY_WindscreenSeal_001", bm, "CARROCERIA", "black_rubber_soft")
        bm = bmesh.new()
        for y in fa.get('screen_bolts', []):
            for side in (-1, 1):
                p = shell_point(nose, y, 90 - side * (90 - sc['a_edge'] - 4))
                n_ = (p - V((0, y, _lerp_samples(nose, y)[1]))).normalized()
                add_hex(bm, p + n_ * 0.003, n_, 0.0042, 0.004)
        self.put("BDY_WindscreenBolts_001", bm, "CARROCERIA", "titanium")
        # carenados laterales, quilla y paneles interiores (simétricos)
        for name, spec in fa['panels'].items():
            for s in (-1, 1):
                bm = bmesh.new()
                panel(bm, spec['top'], spec['bot'], spec['xt'], spec['xb'], s, spec.get('bulge', 0.0), nu=self.seg(30, 14),
                      nv=self.seg(14, 7))
                o = self.put(f"BDY_{name}_{'R' if s > 0 else 'L'}_001", bm, "CARROCERIA", spec['mat'])
                self.solid(o, spec.get('th', 0.003), 1)
        # tornillería de fijación de los carenados (cabeza de titanio con arandela)
        bm = bmesh.new()
        for x, y, z in fa.get('bolts', []):
            for s in (-1, 1):
                p = V((s * x, y, z))
                add_hex(bm, p, V((s, 0, 0)), 0.0045, 0.005)
                add_cyl(bm, 0.0065, 0.0012, 16, frame(p - V((s * 0.0025, 0, 0)), V((s, 0, 0))))
        self.put("BDY_FairingFasteners_001", bm, "CARROCERIA", "titanium")
        # rejillas de las salidas de aire laterales
        bm, bmv = bmesh.new(), bmesh.new()
        for (y0, z0), (y1, z1), x, nslat in fa.get('vents', []):
            for s in (-1, 1):
                a, b = V((s * x, y0, z0)), V((s * x, y1, z1))
                add_box(bmv, (0.003, (b - a).length + 0.03, 0.062), frame((a + b) / 2 - V((s * 0.002, 0, 0)), b - a, X), 0.012, 3)
                for k in range(nslat):
                    t = (k + 0.5) / nslat
                    p = V((s * x, y0 + (y1 - y0) * t, z0 + (z1 - z0) * t))
                    add_box(bm, (0.006, 0.008, 0.052), frame(p + V((s * 0.001, 0, 0)), V((0, 0.35, 1)).normalized(), X), 0.0015)
        self.put("BDY_SideVentOpening_001", bmv, "CARROCERIA", "black_plastic")
        self.put("BDY_SideVentSlats_001", bm, "CARROCERIA", "plastic_matte")
        # alerones (winglets) de doble plano a los costados de la cúpula
        wl = fa.get('winglets')
        if wl:
            bm = bmesh.new()
            for y, z, x, span, chord, dz in wl:
                for s in (-1, 1):
                    for k in (0, 1):
                        root = V((s * x, y, z + k * dz))
                        tip = root + V((s * span, -chord * 0.35, -0.01 + k * 0.004))
                        rsweep(bm, [root, root.lerp(tip, 0.5), tip], [(chord / 2, 0.0045), (chord * 0.42, 0.0038), (chord * 0.3, 0.003)],
                               up=(0, 0, 1), n=12, ex=0.9, ez=0.5, sub=4)
                    add_box(bm, (0.003, chord * 0.9, dz + 0.006), M.Translation((s * (x + span), y - chord * 0.35, z + dz / 2 - 0.004)),
                            0.001)
            self.put("BDY_Winglets_001", bm, "CARROCERIA", fa.get('winglet_mat', 'carbon'))
        # quilla inferior bajo el motor (cierra los dos carenados laterales)
        bp = fa.get('belly')
        if bp:
            bm = bmesh.new()
            pts = [V((0, y, z)) for y, z in bp['line']]
            rsweep(bm, pts, bp['size'], up=(0, 0, 1), n=self.seg(28, 14), ex=0.45, ez=0.9, sub=6)
            self.put("BDY_BellyPan_001", bm, "CARROCERIA", bp['mat'])

    # ================================================================ LUCES DE LA CÚPULA Y TABLERO
    def lights(self):
        fa = self.c['fairing']
        nose = fa['nose']
        tip_y = max(s[0] for s in nose)
        # toma de aire dinámica central (boca + rejilla + conducto)
        # una toma central (x = 0) o dos simétricas (x > 0), cada una con su conducto y rejilla
        it = fa['intake']
        bm, bmg = bmesh.new(), bmesh.new()
        for s in ((-1, 1) if it.get('x', 0.0) > 0 else (1,)):
            ic = V((s * it.get('x', 0.0), it['y'], it['z']))
            rsweep(bm, [ic - V((0, it['depth'], 0)), ic - V((0, it['depth'] * 0.5, 0)), ic],
                   [(it['w'] * 0.8, it['h'] * 0.8), (it['w'] * 0.95, it['h'] * 0.95), (it['w'], it['h'])],
                   up=(0, 0, 1), n=self.seg(32, 16), ex=0.45, ez=0.55, sub=4, caps=False)
            add_box(bmg, (it['w'] * 1.6, 0.003, it['h'] * 1.5), M.Translation(ic - V((0, it['depth'] * 0.85, 0))), 0.008, 2)
        self.put("BDY_RamAirDuct_001", bm, "CARROCERIA", "black_plastic")
        self.put("BDY_RamAirMesh_001", bmg, "CARROCERIA", "radiator_core")
        # faros LED principales en la toma (proyector + bisel + LED)
        bm, bmb, bml = bmesh.new(), bmesh.new(), bmesh.new()
        F = V((0, 1, 0))
        for x, z, r in fa['projectors']:
            for s in (-1, 1):
                pc = V((s * x, it['y'] - 0.012, z))
                add_lathe(bm, [(0.0005, 0.004), (r * 0.6, 0.003), (r, 0.0)], 32, frame(pc, F))
                add_lathe(bmb, [(r + 0.0008, 0.0015), (r + 0.004, 0.0), (r + 0.004, -0.025), (0.0005, -0.027)], 32, frame(pc, F))
                add_cyl(bml, r * 0.55, 0.003, 24, frame(pc - F * 0.016, F))
        self.put("LGT_HeadlightLens_001", bm, "LUCES", "glass")
        self.put("LGT_HeadlightBezel_001", bmb, "LUCES", "chrome")
        self.put("LGT_HeadlightLED_001", bml, "LUCES", "led_white")
        # luces de posición LED rasgadas sobre la cúpula (siguen la superficie)
        bm, bmh = bmesh.new(), bmesh.new()
        for y0, y1, a0, a1 in fa['slits']:
            for s in (-1, 1):
                pts = []
                for k in range(7):
                    t = k / 6
                    y = y0 + (y1 - y0) * t
                    a = a0 + (a1 - a0) * t
                    aa = a if s > 0 else 180 - a
                    p = shell_point(nose, y, aa)
                    q = shell_point(nose, y, aa + (2 if s > 0 else -2))
                    n_ = (p - V((0, y, _lerp_samples(nose, y)[1]))).normalized()
                    pts.append(p + n_ * 0.0025)
                rsweep(bm, pts, [(0.0055, 0.0032)] * len(pts), up=tuple(n_), n=12, ex=0.5, ez=0.5, sub=4)
                rsweep(bmh, [p - n_ * 0.0015 for p in pts], [(0.0085, 0.0048)] * len(pts), up=tuple(n_), n=12, ex=0.5, ez=0.5, sub=4)
        self.put("LGT_PositionLED_001", bm, "LUCES", "led_drl")
        self.put("LGT_PositionLEDHousing_001", bmh, "LUCES", "black_plastic")
        # soporte de la cúpula (araña) a la pipa de dirección
        bm = bmesh.new()
        hs = self.head_pt(self.t_low + 0.4 * (self.t_top - self.t_low))
        for s in (-1, 1):
            a = hs + V((s * 0.03, 0.02, 0.0))
            b = V((s * fa['stay_x'], tip_y - 0.10, fa['stay_z']))
            add_sweep(bm, catmull([a, a.lerp(b, 0.5) + V((0, 0, 0.02)), b], 6), 0.0065, 12)
        self.put("CHS_FairingStay_001", bm, "CHASIS", "alu_black")
        # tablero TFT tras el parabrisas
        hl = self.c['hl']
        bm, bms = bmesh.new(), bmesh.new()
        tp = self.head_pt(self.t_top + 0.03) + (-self.NB) * hl['tft_fwd'] + V((0, 0, hl.get('tft_dz', 0.04)))
        tn = V((0, -0.55, 1.0)).normalized()
        add_box(bm, (0.13, 0.035, 0.085), frame(tp, tn.cross(X).normalized(), X), 0.008, 2)
        add_box(bms, (0.11, 0.002, 0.068), frame(tp, tn.cross(X).normalized(), X) @ M.Translation((0, -0.0175, 0)), 0.001)
        self.put("ACC_Dash_TFT_001", bm, "CONTROLES", "black_plastic")
        self.put("ACC_Dash_Screen_001", bms, "CONTROLES", "screen")
