# RX Quarter-Mile — utilidades de geometría y materiales (Blender 5.x, Cycles).
# Unidades: metros. Moto mirando a +Y, Z arriba, +X = lado derecho.
import bpy, bmesh, math
from mathutils import Vector as V, Matrix as M
from math import sin, cos, pi, radians as rad

TEX = r"C:\3d\3D\assets\textures"

# ---------------------------------------------------------------- geometría
def frame(p, d, ref=(1, 0, 0)):
    """Matriz con el eje Z local en la dirección d, origen p."""
    z = V(d).normalized()
    x = V(ref) - V(ref).dot(z) * z
    if x.length < 1e-6:
        x = z.orthogonal()
    x.normalize()
    y = z.cross(x)
    m = M((x, y, z)).transposed().to_4x4()
    m.translation = V(p)
    return m


def add_cyl(bm, r, depth, seg, mat4, r2=None, caps=True):
    g = bmesh.ops.create_cone(bm, cap_ends=caps, cap_tris=False, segments=seg, radius1=r,
                              radius2=r if r2 is None else r2, depth=depth, matrix=mat4)
    return g['verts']


def add_between(bm, a, b, r, seg=12, r2=None, caps=True):
    a, b = V(a), V(b)
    return add_cyl(bm, r, (b - a).length, seg, frame((a + b) / 2, b - a), r2=r2, caps=caps)


_TMP = None


def _merge(dst, src):
    """Añade la geometría de un bmesh temporal al bmesh destino."""
    global _TMP
    if _TMP is None or _TMP.name not in bpy.data.meshes:
        _TMP = bpy.data.meshes.new("_rxq_tmp")
    src.to_mesh(_TMP)
    src.free()
    dst.from_mesh(_TMP)


def _bevel_all(t, bevel, seg):
    if bevel > 0:
        bmesh.ops.bevel(t, geom=list(t.edges), offset=bevel, offset_type='OFFSET', segments=seg,
                        profile=0.5, affect='EDGES', clamp_overlap=True)


def add_box(bm, size, mat4, bevel=0.0, seg=2):
    t = bmesh.new()
    bmesh.ops.create_cube(t, size=1.0)
    bmesh.ops.scale(t, vec=size, verts=t.verts)
    _bevel_all(t, bevel, seg)
    bmesh.ops.transform(t, matrix=mat4, verts=t.verts)
    _merge(bm, t)


def add_prism(bm, pts2d, thick, mat4, bevel=0.0, seg=2):
    """Perfil 2D (u,v) extruido en el eje Z local, centrado en z=0."""
    t = bmesh.new()
    vs = [t.verts.new((u, v, -thick / 2)) for u, v in pts2d]
    f = t.faces.new(vs)
    ext = bmesh.ops.extrude_face_region(t, geom=[f])
    nv = [g for g in ext['geom'] if isinstance(g, bmesh.types.BMVert)]
    bmesh.ops.translate(t, vec=(0, 0, thick), verts=nv)
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    _bevel_all(t, bevel, seg)
    bmesh.ops.transform(t, matrix=mat4, verts=t.verts)
    _merge(bm, t)


def add_lathe(bm, prof, seg, mat4, closed=False, rfun=None):
    """prof: [(r, z)], giro alrededor del eje Z local. rfun(theta, j, r) -> r opcional."""
    rings = []
    for i in range(seg):
        a = 2 * pi * i / seg
        ring = []
        for j, (r, z) in enumerate(prof):
            rr = rfun(a, j, r) if rfun else r
            ring.append(bm.verts.new(mat4 @ V((rr * cos(a), rr * sin(a), z))))
        rings.append(ring)
    n = len(prof)
    for i in range(seg):
        A, B = rings[i], rings[(i + 1) % seg]
        for j in (range(n) if closed else range(n - 1)):
            j2 = (j + 1) % n
            bm.faces.new((A[j], A[j2], B[j2], B[j]))
    return rings


def catmull(pts, n=8):
    P = [V(p) for p in pts]
    P = [P[0] + (P[0] - P[1])] + P + [P[-1] + (P[-1] - P[-2])]
    out = []
    for i in range(1, len(P) - 2):
        p0, p1, p2, p3 = P[i - 1], P[i], P[i + 1], P[i + 2]
        for k in range(n):
            t = k / n
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t
                              + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    out.append(P[-2])
    return out


def catmull_scalar(vals, n=8):
    return [p.x for p in catmull([(v, 0, 0) for v in vals], n)]


def fillet(pts, rad_, n=6):
    """Polilínea con curvas de tubo doblado (radio rad_)."""
    P = [V(p) for p in pts]
    out = [P[0]]
    for i in range(1, len(P) - 1):
        a, b, c = P[i - 1], P[i], P[i + 1]
        d1, d2 = (a - b).normalized(), (c - b).normalized()
        ang = d1.angle(d2)
        if ang > pi - 1e-3:
            out.append(b)
            continue
        t = min(rad_ / math.tan(ang / 2), (a - b).length * 0.45, (c - b).length * 0.45)
        p1, p2 = b + d1 * t, b + d2 * t
        for k in range(n + 1):
            s = k / n
            out.append((1 - s) ** 2 * p1 + 2 * (1 - s) * s * b + s * s * p2)
    out.append(P[-1])
    return out


def add_sweep(bm, path, radii, seg=16, cap=True, closed=False):
    path = [V(p) for p in path]
    n = len(path)
    if not hasattr(radii, '__len__'):
        radii = [radii] * n
    T = []
    for i in range(n):
        if closed:
            a, b = path[(i - 1) % n], path[(i + 1) % n]
        else:
            a, b = path[max(i - 1, 0)], path[min(i + 1, n - 1)]
        T.append((b - a).normalized())
    N = T[0].orthogonal().normalized()
    rings = []
    for i in range(n):
        if i > 0:
            ax = T[i - 1].cross(T[i])
            if ax.length > 1e-9:
                N = M.Rotation(T[i - 1].angle(T[i]), 3, ax.normalized()) @ N
        N = (N - N.dot(T[i]) * T[i]).normalized()
        B = T[i].cross(N)
        rings.append([bm.verts.new(path[i] + radii[i] * (cos(2 * pi * k / seg) * N + sin(2 * pi * k / seg) * B))
                      for k in range(seg)])
    rng = range(n) if closed else range(n - 1)
    for i in rng:
        R1, R2 = rings[i], rings[(i + 1) % n]
        for k in range(seg):
            k2 = (k + 1) % seg
            bm.faces.new((R1[k], R1[k2], R2[k2], R2[k]))
    if cap and not closed:
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[-1])
    return rings


def add_helix(bm, a, b, coil_r, wire_r, turns, seg=8, per_turn=24, closed_ends=True):
    a, b = V(a), V(b)
    m = frame(a, b - a)
    L = (b - a).length
    pts = []
    n = int(turns * per_turn)
    for i in range(n + 1):
        t = i / n
        ang = 2 * pi * turns * t
        z = L * t
        if closed_ends:   # espiras de asiento planas
            ez = 1.2 / turns
            if t < ez:
                z = L * (t * 0.35)
            elif t > 1 - ez:
                z = L * (1 - (1 - t) * 0.35)
            else:
                z = L * (0.35 * ez + (t - ez) * (1 - 0.7 * ez) / (1 - 2 * ez))
        pts.append(m @ V((coil_r * cos(ang), coil_r * sin(ang), z)))
    return add_sweep(bm, pts, wire_r, seg)


def add_hex(bm, p, d, r, h, washer=True):
    m = frame(p, d)
    add_cyl(bm, r, h, 6, m @ M.Translation((0, 0, h / 2)))
    if washer:
        add_cyl(bm, r * 1.35, h * 0.18, 16, m @ M.Translation((0, 0, h * 0.09)))


def hull2d(points):
    pts = sorted(set(points))
    if len(pts) < 3:
        return pts
    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    lo, up = [], []
    for p in pts:
        while len(lo) >= 2 and cross(lo[-2], lo[-1], p) <= 0:
            lo.pop()
        lo.append(p)
    for p in reversed(pts):
        while len(up) >= 2 and cross(up[-2], up[-1], p) <= 0:
            up.pop()
        up.append(p)
    return lo[:-1] + up[:-1]


def circle2d(cx, cy, r, n=24):
    return [(cx + r * cos(2 * pi * i / n), cy + r * sin(2 * pi * i / n)) for i in range(n)]


def ellipse2d(cx, cy, rx, ry, n=32):
    return [(cx + rx * cos(2 * pi * i / n), cy + ry * sin(2 * pi * i / n)) for i in range(n)]


def obj(name, bm, col, mats=None, smooth=True, angle=35, loc=None, subsurf=0):
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name + "_MESH")
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    col.objects.link(o)
    if mats:
        for m in (mats if isinstance(mats, (list, tuple)) else [mats]):
            me.materials.append(m)
    if smooth:
        for p in me.polygons:
            p.use_smooth = True
        try:
            me.set_sharp_from_angle(angle=rad(angle))
        except Exception:
            pass
    if loc is not None:
        me.transform(M.Translation(-V(loc)))
        o.location = loc
    if subsurf:
        s = o.modifiers.new("Subsurf", 'SUBSURF')
        s.levels = subsurf
        s.render_levels = subsurf
    return o


def new_col(name, parent):
    c = bpy.data.collections.get(name) or bpy.data.collections.new(name)
    if c.name not in [x.name for x in parent.children]:
        parent.children.link(c)
    return c


# ---------------------------------------------------------------- materiales
def _nodes(name):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    b = nt.nodes.new('ShaderNodeBsdfPrincipled')
    nt.links.new(b.outputs[0], out.inputs['Surface'])
    return m, nt, b


def setin(b, key, val):
    if key in b.inputs:
        b.inputs[key].default_value = val


def coord(nt, kind='Object'):
    tc = nt.nodes.new('ShaderNodeTexCoord')
    return tc.outputs[kind]


def noise(nt, scale, detail=6, rough=0.55, vec=None, dist=0.0):
    n = nt.nodes.new('ShaderNodeTexNoise')
    n.inputs['Scale'].default_value = scale
    n.inputs['Detail'].default_value = detail
    n.inputs['Roughness'].default_value = rough
    if 'Distortion' in n.inputs:
        n.inputs['Distortion'].default_value = dist
    nt.links.new(vec or coord(nt), n.inputs['Vector'])
    return n


def maprange(nt, src, a, b, c, d):
    mr = nt.nodes.new('ShaderNodeMapRange')
    nt.links.new(src, mr.inputs['Value'])
    mr.inputs['From Min'].default_value = a
    mr.inputs['From Max'].default_value = b
    mr.inputs['To Min'].default_value = c
    mr.inputs['To Max'].default_value = d
    return mr.outputs['Result']


def bump_chain(nt, b, heights):
    """heights: [(socket, strength, distance)] encadenados."""
    normal = None
    for h, s, d in heights:
        bp = nt.nodes.new('ShaderNodeBump')
        bp.inputs['Strength'].default_value = s
        bp.inputs['Distance'].default_value = d
        nt.links.new(h, bp.inputs['Height'])
        if normal is not None:
            nt.links.new(normal, bp.inputs['Normal'])
        normal = bp.outputs['Normal']
    if normal is not None:
        nt.links.new(normal, b.inputs['Normal'])


def pbr(name, color, metal=0.0, rough=0.5, coat=0.0, coat_rough=0.03, aniso=0.0,
        rvar=0.08, rscale=60.0, bump=0.0, bscale=300.0, bdist=0.0004, spec=0.5, scratches=0.0):
    m, nt, b = _nodes(name)
    setin(b, 'Base Color', (*color, 1))
    setin(b, 'Metallic', metal)
    setin(b, 'Specular IOR Level', spec)
    setin(b, 'Coat Weight', coat)
    setin(b, 'Coat Roughness', coat_rough)
    setin(b, 'Anisotropic', aniso)
    # micro-variación de rugosidad (huellas, desgaste)
    n = noise(nt, rscale, 8, 0.6)
    r = maprange(nt, n.outputs['Fac'], 0.3, 0.7, max(0.0, rough - rvar), min(1.0, rough + rvar))
    if scratches > 0:   # micro rayado fino
        sc = noise(nt, 900, 2, 0.5, dist=12.0)
        st = maprange(nt, sc.outputs['Fac'], 0.62, 0.66, 0.0, scratches)
        add = nt.nodes.new('ShaderNodeMath')
        add.operation = 'ADD'
        nt.links.new(r, add.inputs[0])
        nt.links.new(st, add.inputs[1])
        r = add.outputs[0]
    nt.links.new(r, b.inputs['Roughness'])
    hs = []
    if bump > 0:
        nb = noise(nt, bscale, 10, 0.7)
        hs.append((nb.outputs['Fac'], bump, bdist))
    bump_chain(nt, b, hs)
    return m


def tex_image(nt, path, noncolor=False, vec=None):
    t = nt.nodes.new('ShaderNodeTexImage')
    t.image = bpy.data.images.load(path, check_existing=True)
    t.projection = 'BOX'
    t.projection_blend = 0.25
    if noncolor:
        t.image.colorspace_settings.name = 'Non-Color'
    if vec is not None:
        nt.links.new(vec, t.inputs['Vector'])
    return t


def scanned(name, folder, scale, tint=(1, 1, 1), rough_mul=1.0, nstr=1.0):
    """Material PBR escaneado (Poly Haven, CC0) con mapeado por objeto."""
    m, nt, b = _nodes(name)
    mp = nt.nodes.new('ShaderNodeMapping')
    mp.inputs['Scale'].default_value = (scale, scale, scale)
    nt.links.new(coord(nt, 'Object'), mp.inputs['Vector'])
    base = f"{TEX}\\{folder}\\{folder}"
    d = tex_image(nt, base + "_diff_1k.jpg", vec=mp.outputs[0])
    rr = tex_image(nt, base + "_rough_1k.jpg", True, mp.outputs[0])
    nn = tex_image(nt, base + "_nor_gl_1k.jpg", True, mp.outputs[0])
    mix = nt.nodes.new('ShaderNodeMix')
    mix.data_type = 'RGBA'
    mix.blend_type = 'MULTIPLY'
    mix.inputs['Factor'].default_value = 1.0
    nt.links.new(d.outputs['Color'], mix.inputs['A'])
    mix.inputs['B'].default_value = (*tint, 1)
    nt.links.new(mix.outputs['Result'], b.inputs['Base Color'])
    mr = nt.nodes.new('ShaderNodeMath')
    mr.operation = 'MULTIPLY'
    mr.inputs[1].default_value = rough_mul
    nt.links.new(rr.outputs['Color'], mr.inputs[0])
    nt.links.new(mr.outputs[0], b.inputs['Roughness'])
    nm = nt.nodes.new('ShaderNodeNormalMap')
    nm.inputs['Strength'].default_value = nstr
    nt.links.new(nn.outputs['Color'], nm.inputs['Color'])
    nt.links.new(nm.outputs['Normal'], b.inputs['Normal'])
    return m, nt, b, mix
