# Catálogo Real — geometría para piezas de moto moderna (secciones superelípticas, paneles, lofts).
# Ejes: moto mirando a +Y, Z arriba, +X = lado derecho. Unidades: metros.
import math
from math import sin, cos, pi
from mathutils import Vector as V
from rxq_lib import catmull, catmull_scalar


def se(c, e):
    """Potencia con signo (superelipse). e < 1 = sección cuadrada, e = 1 = elipse."""
    return math.copysign(abs(c) ** e, c)


def ring_se(center, S, U, w, h_up, h_dn, n, ex=0.6, ez=0.6):
    pts = []
    for k in range(n):
        a = 2 * pi * k / n
        ca, sa = cos(a), sin(a)
        pts.append(center + S * (w * se(ca, ex)) + U * ((h_up if sa > 0 else h_dn) * se(sa, ez)))
    return pts


def bridge_rings(bm, rings, caps=True):
    vs = [[bm.verts.new(p) for p in r] for r in rings]
    n = len(vs[0])
    for i in range(len(vs) - 1):
        A, B = vs[i], vs[i + 1]
        for k in range(n):
            k2 = (k + 1) % n
            bm.faces.new((A[k], B[k], B[k2], A[k2]))
    if caps:
        bm.faces.new(list(reversed(vs[0])))
        bm.faces.new(vs[-1])
    return vs


def lerp_list(vals, t):
    f = t * (len(vals) - 1)
    i = min(int(f), len(vals) - 2)
    a, b = vals[i], vals[i + 1]
    k = f - i
    if isinstance(a, (tuple, list)):
        return tuple(a[j] + (b[j] - a[j]) * k for j in range(len(a)))
    return a + (b - a) * k


def rsweep(bm, ctrl, sizes, up=(0, 0, 1), n=24, ex=0.6, ez=0.6, sub=8, caps=True):
    """Barrido de sección superelíptica (perfil fundido/caja) por una curva Catmull-Rom.
    sizes: [(semiancho lateral, semialto)] por punto de control."""
    path = catmull(ctrl, sub)
    ws = catmull_scalar([s[0] for s in sizes], sub)
    hs = catmull_scalar([s[1] for s in sizes], sub)
    upv = V(up)
    rings = []
    for i, p in enumerate(path):
        a, b = path[max(i - 1, 0)], path[min(i + 1, len(path) - 1)]
        T = (b - a).normalized()
        S = T.cross(upv)
        if S.length < 1e-6:
            S = T.orthogonal()
        S.normalize()
        U = S.cross(T).normalized()
        rings.append(ring_se(p, S, U, ws[i], hs[i], hs[i], n, ex, ez))
    return bridge_rings(bm, rings, caps)


def loft_y(bm, samples, n=32, caps=True):
    """Loft a lo largo de Y. samples: [(y, z_centro, semiancho, alto_arriba, alto_abajo, ex, ez)]."""
    rings = []
    for y, zc, w, hu, hd, ex, ez in samples:
        rings.append(ring_se(V((0, y, zc)), V((1, 0, 0)), V((0, 0, 1)), w, hu, hd, n, ex, ez))
    return bridge_rings(bm, rings, caps)


def panel(bm, top, bot, xt, xb, side=1, bulge=0.0, nu=24, nv=10, sub=8):
    """Panel de carrocería (abierto) entre una curva superior y una inferior (puntos (y, z)).
    xt / xb: posición lateral arriba / abajo (escalar o lista por punto). Se le da espesor con Solidify."""
    T = catmull([V((0, y, z)) for y, z in top], sub)
    B = catmull([V((0, y, z)) for y, z in bot], sub)
    m = min(len(T), len(B))
    XT = catmull_scalar(xt if isinstance(xt, (list, tuple)) else [xt] * len(top), sub)
    XB = catmull_scalar(xb if isinstance(xb, (list, tuple)) else [xb] * len(bot), sub)
    rows = []
    for i in range(nu):
        u = i / (nu - 1)
        j = u * (m - 1)
        j0 = min(int(j), m - 2)
        k = j - j0
        t = T[j0].lerp(T[j0 + 1], k)
        b = B[j0].lerp(B[j0 + 1], k)
        xt_ = XT[min(int(u * (len(XT) - 1)), len(XT) - 1)]
        xb_ = XB[min(int(u * (len(XB) - 1)), len(XB) - 1)]
        row = []
        for q in range(nv):
            v = q / (nv - 1)
            p = b.lerp(t, v)
            x = xb_ + (xt_ - xb_) * v + bulge * sin(pi * v) * sin(pi * min(1.0, 0.15 + 0.85 * u))
            row.append(bm.verts.new(V((side * x, p.y, p.z))))
        rows.append(row)
    for i in range(nu - 1):
        for q in range(nv - 1):
            f = (rows[i][q], rows[i + 1][q], rows[i + 1][q + 1], rows[i][q + 1])
            bm.faces.new(f if side > 0 else tuple(reversed(f)))
    return rows
