# RX Quarter-Mile — taller mecánico real, iluminación de estudio y cámaras de presentación.
import bpy, bmesh, math, os
from mathutils import Vector as V, Matrix as M
from math import radians as rad, sin, cos, pi
from rxq_lib import *
from rxq_lib import _nodes
from rxq_mats import link, math_, ramp

MODELS = r"C:\3d\3D\assets\models"
HDRI = r"C:\3d\3D\assets\hdri\kloofendal_overcast_puresky_2k.hdr"
TARGET = V((0, 0.66, 0.50))


def floor_mat():
    """Concreto de taller alisado: árido fino, manchas, aceite y marcas de neumático (procedural)."""
    m, nt, b = _nodes("MAT_STU_Floor_WornConcrete")
    co = coord(nt, 'Object')
    agg = nt.nodes.new('ShaderNodeTexVoronoi')
    agg.inputs['Scale'].default_value = 260
    link(nt, co, agg.inputs['Vector'])
    grain = noise(nt, 38, 10, 0.65, co)
    base = math_(nt, 'ADD', maprange(nt, grain.outputs['Fac'], 0.3, 0.7, 0.155, 0.225),
                 maprange(nt, agg.outputs['Distance'], 0.0, 0.5, -0.03, 0.02))
    mix = nt.nodes.new('ShaderNodeMix')
    mix.data_type = 'RGBA'
    mix.blend_type = 'MULTIPLY'
    mix.inputs['Factor'].default_value = 1.0
    cb = nt.nodes.new('ShaderNodeCombineColor')
    link(nt, base, cb.inputs[0])
    link(nt, math_(nt, 'MULTIPLY', base, None, vb=0.985), cb.inputs[1])
    link(nt, math_(nt, 'MULTIPLY', base, None, vb=0.95), cb.inputs[2])
    link(nt, cb.outputs[0], mix.inputs['A'])
    link(nt, mix.outputs['Result'], b.inputs['Base Color'])
    rn = noise(nt, 3.0, 6, 0.6, co)
    link(nt, maprange(nt, rn.outputs['Fac'], 0.3, 0.7, 0.42, 0.78), b.inputs['Roughness'])
    fine = noise(nt, 520, 8, 0.7, co)
    pits = maprange(nt, agg.outputs['Distance'], 0.0, 0.12, 0.0, 1.0)
    bump_chain(nt, b, [(fine.outputs['Fac'], 0.18, 0.0004), (pits, 0.12, 0.0006)])
    stain = noise(nt, 0.35, 6, 0.62, co)
    sg = maprange(nt, stain.outputs['Fac'], 0.38, 0.72, 1.0, 0.58)
    # manchas de aceite (más oscuras y brillantes)
    oil = noise(nt, 1.4, 8, 0.7, co, dist=0.6)
    of = maprange(nt, oil.outputs['Fac'], 0.60, 0.68, 0.0, 1.0)
    # marcas de neumático en la zona de trabajo
    sep = nt.nodes.new('ShaderNodeSeparateXYZ')
    link(nt, co, sep.inputs[0])
    st = nt.nodes.new('ShaderNodeMapping')
    st.inputs['Scale'].default_value = (14.0, 0.25, 1.0)
    st.inputs['Rotation'].default_value = (0, 0, rad(8))
    link(nt, co, st.inputs['Vector'])
    tn = noise(nt, 1.0, 4, 0.5, st.outputs[0])
    tm = maprange(nt, tn.outputs['Fac'], 0.62, 0.70, 0.0, 0.5)
    near = maprange(nt, math_(nt, 'ABSOLUTE', sep.outputs[0]), 0.4, 1.6, 1.0, 0.0)
    tire = math_(nt, 'MULTIPLY', tm, near)
    dark = math_(nt, 'MULTIPLY', sg, maprange(nt, math_(nt, 'ADD', of, tire), 0, 1, 1.0, 0.35))
    cm = nt.nodes.new('ShaderNodeCombineColor')
    for i in range(3):
        link(nt, dark, cm.inputs[i])
    link(nt, cm.outputs[0], mix.inputs['B'])
    rough_in = b.inputs['Roughness'].links[0].from_socket
    rmix = nt.nodes.new('ShaderNodeMix')
    rmix.data_type = 'FLOAT'
    link(nt, of, rmix.inputs['Factor'])
    link(nt, rough_in, rmix.inputs['A'])
    rmix.inputs['B'].default_value = 0.18
    link(nt, rmix.outputs['Result'], b.inputs['Roughness'])
    return m


def wall_mat():
    m, nt, b, mix = scanned("MAT_STU_Wall_PaintedConcrete", "concrete_pavement", 0.45, (0.80, 0.80, 0.78), 1.1, 0.5)
    sep = nt.nodes.new('ShaderNodeSeparateXYZ')
    link(nt, coord(nt, 'Object'), sep.inputs[0])
    band = math_(nt, 'LESS_THAN', sep.outputs[2], None, vb=1.15)
    c = nt.nodes.new('ShaderNodeMix')
    c.data_type = 'RGBA'
    link(nt, band, c.inputs['Factor'])
    c.inputs['A'].default_value = (0.78, 0.78, 0.76, 1)
    c.inputs['B'].default_value = (0.20, 0.21, 0.22, 1)
    link(nt, c.outputs['Result'], mix.inputs['B'])
    return m


def emissive(name, strength, color=(1, 0.97, 0.92)):
    m, nt, b = _nodes(name)
    setin(b, 'Base Color', (*color, 1))
    setin(b, 'Emission Color', (*color, 1))
    setin(b, 'Emission Strength', strength)
    return m


def area(name, loc, size, energy, target, col, shape='RECTANGLE', sy=None, color=(1, 0.98, 0.95)):
    ld = bpy.data.lights.new(name, 'AREA')
    ld.shape = shape
    ld.size = size
    if sy:
        ld.size_y = sy
    ld.energy = energy
    ld.color = color
    o = bpy.data.objects.new(name, ld)
    col.objects.link(o)
    o.location = loc
    d = V(target) - V(loc)
    o.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    return o


def import_gltf(path, col, loc, rot_z=0.0, scale=1.0, name=None):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    roots = [o for o in new if o.parent is None or o.parent not in new]
    for o in new:
        for c in list(o.users_collection):
            c.objects.unlink(o)
        col.objects.link(o)
    for r in roots:
        r.location = loc
        r.rotation_euler = (r.rotation_euler.x, r.rotation_euler.y, rot_z)
        r.scale = (scale, scale, scale)
    return roots


def build(root):
    S = new_col("STU_TALLER", root.id_data if False else bpy.context.scene.collection)
    W, Dp, H = 6.5, 7.5, 4.3
    mf, mw = floor_mat(), wall_mat()
    steel = pbr("MAT_STU_Steel_Beam", (0.17, 0.18, 0.19), 0.6, 0.45, bump=0.2, bscale=200)
    red = pbr("MAT_STU_ToolChest_Red", (0.45, 0.02, 0.015), 0.2, 0.32, coat=0.6)
    chrome = pbr("MAT_STU_Chrome", (0.9, 0.9, 0.9), 1.0, 0.06)
    darkm = pbr("MAT_STU_DarkMetal", (0.05, 0.05, 0.055), 0.7, 0.4)
    wood = pbr("MAT_STU_Bench_Top", (0.22, 0.14, 0.08), 0.0, 0.6, bump=0.3, bscale=60)
    peg = pbr("MAT_STU_Pegboard", (0.10, 0.11, 0.12), 0.3, 0.5, bump=0.3, bscale=180)
    tube = emissive("MAT_STU_Fluorescent", 6.0)
    # piso
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=W * 1.6)
    o = obj("STU_Floor", bm, S, mf, smooth=False)
    # paredes
    bm = bmesh.new()
    for (cx, cy, sx, sy) in ((0, Dp, W, 0.1), (0, -Dp, W, 0.1), (W, 0, 0.1, Dp), (-W, 0, 0.1, Dp)):
        add_box(bm, (sx * 2, sy * 2, H), M.Translation((cx, cy, H / 2)))
    obj("STU_Walls", bm, S, mw, smooth=False)
    bm = bmesh.new()
    add_box(bm, (W * 2, Dp * 2, 0.1), M.Translation((0, 0, H)))
    obj("STU_Ceiling", bm, S, darkm, smooth=False)
    # columnas de acero (perfil I) y vigas
    bm = bmesh.new()
    for x, y in ((W - 0.15, -Dp + 2.5), (W - 0.15, 2.5), (-W + 0.15, -2.0), (-W + 0.15, 3.0), (-3.0, Dp - 0.15),
                 (2.5, Dp - 0.15), (-2.5, -Dp + 0.15), (2.0, -Dp + 0.15)):
        side = abs(abs(x) - W) < 0.3          # columna en pared X: alma a lo largo de X
        for dx, sx, sy in ((0.0, 0.22, 0.014), (0.105, 0.016, 0.24), (-0.105, 0.016, 0.24)):
            if side:
                add_box(bm, (sx, sy, H), M.Translation((x, y + dx, H / 2)))
            else:
                add_box(bm, (sy, sx, H), M.Translation((x + dx, y, H / 2)))
    for y in (-4.5, -1.5, 1.5, 4.5):
        add_box(bm, (W * 2, 0.16, 0.3), M.Translation((0, y, H - 0.25)))
    obj("STU_SteelStructure", bm, S, steel, smooth=False)
    # tubos fluorescentes
    bm = bmesh.new()
    bmf = bmesh.new()
    for y in (-3.0, 0.0, 3.0):
        for x in (-3.0, 0.0, 3.0):
            add_box(bmf, (0.16, 1.3, 0.06), M.Translation((x, y, H - 0.5)))
            for k in (-1, 1):
                add_between(bm, (x + 0.035 * k, y - 0.6, H - 0.54), (x + 0.035 * k, y + 0.6, H - 0.54), 0.014, 10)
    obj("STU_LightTubes", bm, S, tube)
    obj("STU_LightFixtures", bmf, S, darkm, smooth=False)
    # utilería del taller a lo largo de las paredes
    def chest(x, y, rz, h=1.05):
        bm = bmesh.new()
        bmc = bmesh.new()
        m = M.Translation((x, y, 0)) @ M.Rotation(rz + pi, 4, 'Z')   # +Y local mira a la pared
        add_box(bm, (0.72, 0.46, h), m @ M.Translation((0, 0, h / 2 + 0.08)), 0.01)
        for k in range(6):
            z = 0.16 + k * (h - 0.12) / 6
            add_box(bmc, (0.5, 0.02, 0.012), m @ M.Translation((0, -0.235, z + 0.08)), 0.004)
        for s in (-1, 1):
            for t in (-1, 1):
                add_cyl(bmc, 0.04, 0.03, 16, m @ M.Translation((0.3 * s, 0.17 * t, 0.04)) @ M.Rotation(rad(90), 4, 'X'))
        obj(f"STU_ToolChest_{x:.0f}_{y:.0f}", bm, S, red)
        obj(f"STU_ToolChestHandles_{x:.0f}_{y:.0f}", bmc, S, chrome)
    def bench(x, y, rz, L=2.2):
        bm = bmesh.new()
        bmw = bmesh.new()
        bmp = bmesh.new()
        m = M.Translation((x, y, 0)) @ M.Rotation(rz + pi, 4, 'Z')   # +Y local mira a la pared
        add_box(bmw, (L, 0.7, 0.05), m @ M.Translation((0, 0, 0.9)), 0.005)
        for s in (-1, 1):
            for t in (-1, 1):
                add_box(bm, (0.05, 0.05, 0.88), m @ M.Translation((s * (L / 2 - 0.08), t * 0.28, 0.44)))
        add_box(bm, (L - 0.1, 0.6, 0.02), m @ M.Translation((0, 0, 0.18)))
        add_box(bmp, (L, 0.02, 1.0), m @ M.Translation((0, 0.34, 1.55)))
        for k in range(14):                                   # herramientas colgadas
            u = -L / 2 + 0.15 + k * (L - 0.3) / 13
            hh = 0.18 + 0.12 * ((k * 7) % 5) / 5
            add_box(bm, (0.025 + 0.01 * (k % 3), 0.012, hh), m @ M.Translation((u, 0.32, 1.75 - hh / 2)), 0.004)
        add_box(bm, (0.12, 0.18, 0.4), m @ M.Translation((0.6, 0.05, 1.12)), 0.01)        # tornillo de banco
        obj(f"STU_Bench_{x:.0f}_{y:.0f}", bm, S, darkm)
        obj(f"STU_BenchTop_{x:.0f}_{y:.0f}", bmw, S, wood)
        obj(f"STU_Pegboard_{x:.0f}_{y:.0f}", bmp, S, peg, smooth=False)
    def drill(x, y):
        bm = bmesh.new()
        add_box(bm, (0.5, 0.4, 0.06), M.Translation((x, y, 0.03)))
        add_cyl(bm, 0.04, 1.7, 20, M.Translation((x, y + 0.1, 0.88)))
        add_box(bm, (0.24, 0.5, 0.28), M.Translation((x, y - 0.05, 1.55)), 0.03)
        add_cyl(bm, 0.14, 0.03, 24, M.Translation((x, y - 0.12, 1.0)))
        obj(f"STU_DrillPress_{x:.0f}", bm, S, darkm)
    def extinguisher(x, y):
        bm = bmesh.new()
        add_lathe(bm, [(0.001, 0), (0.08, 0), (0.08, 0.48), (0.06, 0.53), (0.02, 0.56), (0.001, 0.56)], 32,
                  M.Translation((x, y, 0.9)))
        obj(f"STU_Extinguisher_{x:.0f}", bm, S, red)
    # pared trasera de la vista lateral (+X), pared -X y paredes Y
    bench(W - 0.4, -0.8, rad(90))
    chest(W - 0.4, 2.0, rad(90))
    chest(W - 0.4, 2.8, rad(90), 0.8)
    drill(W - 0.5, -3.2)
    bench(-W + 0.4, 0.8, rad(-90), 2.6)
    chest(-W + 0.4, -1.6, rad(-90))
    extinguisher(-W + 0.12, 3.0)
    bench(-1.2, -Dp + 0.4, rad(0), 2.4)
    chest(1.8, -Dp + 0.4, 0.0)
    chest(2.6, -Dp + 0.4, 0.0, 0.8)
    drill(-3.6, -Dp + 0.5)
    extinguisher(-4.8, -Dp + 0.12)
    bench(1.0, Dp - 0.4, rad(180), 2.4)
    chest(-1.8, Dp - 0.4, rad(180))
    extinguisher(3.2, Dp - 0.12)
    # neumáticos y bidones escaneados (Poly Haven, CC0)
    try:
        for i, (x, y) in enumerate(((-W + 0.6, -3.4), (W - 0.6, 4.6), (-4.2, Dp - 0.6))):
            for k in range(3):
                import_gltf(os.path.join(MODELS, "old_tyre", "old_tyre_1k.gltf"), S, (x, y, 0.0 + k * 0.2), rad(30 * k))
        for x, y in ((-W + 0.7, -4.6), (W - 0.7, -5.6), (4.5, Dp - 0.7)):
            import_gltf(os.path.join(MODELS, "barrel_03", "barrel_03_1k.gltf"), S, (x, y, 0.0))
    except Exception as e:
        print("gltf:", e)
    # mundo: HDRI tenue para los reflejos
    w = bpy.data.worlds.new("STU_World")
    bpy.context.scene.world = w
    w.use_nodes = True
    nt = w.node_tree
    bg = nt.nodes['Background']
    env = nt.nodes.new('ShaderNodeTexEnvironment')
    env.image = bpy.data.images.load(HDRI, check_existing=True)
    nt.links.new(env.outputs['Color'], bg.inputs['Color'])
    bg.inputs['Strength'].default_value = 0.15
    # luces de estudio/taller
    L = new_col("STU_LUCES", bpy.context.scene.collection)
    area("STU_Softbox_Top", (0, 0.65, 2.9), 2.6, 300, (0, 0.65, 0), L, sy=1.1)
    area("STU_Key_FrontRight", (2.6, 3.0, 2.0), 1.4, 170, TARGET, L)
    area("STU_Key_LeftSide", (-2.8, 0.9, 1.7), 1.6, 140, TARGET, L, sy=0.8)
    area("STU_Rim_Back", (1.2, -2.8, 1.6), 1.2, 150, TARGET, L, color=(0.92, 0.95, 1.0))
    area("STU_Rim_Front", (-1.5, 3.5, 1.2), 1.0, 90, TARGET, L, color=(0.92, 0.95, 1.0))


def cameras(scale=1.0):
    C = new_col("STU_CAMARAS", bpy.context.scene.collection)
    cams = {}
    for name, az, dist, h, lens in (("CAM_34_Frontal", 38.0, 4.05, 0.92, 70),
                                    ("CAM_Lateral", 90.0, 4.30, 0.70, 70),
                                    ("CAM_34_Trasera", 142.0, 4.05, 0.92, 70)):
        cd = bpy.data.cameras.new(name)
        cd.lens = lens
        cd.sensor_fit = 'HORIZONTAL'
        cd.sensor_width = 36
        cd.dof.use_dof = True
        cd.dof.aperture_fstop = 4.0
        o = bpy.data.objects.new(name, cd)
        C.objects.link(o)
        a = rad(az)
        dist *= scale
        # az medido desde +Y hacia +X (0 = de frente); la lateral mira el lado izquierdo (cadena)
        if name == "CAM_Lateral":
            p = TARGET + V((-dist, 0.0, 0)) + V((0, 0, h - TARGET.z))
        else:
            p = TARGET + V((sin(a) * dist, cos(a) * dist, 0)) + V((0, 0, h - TARGET.z))
        o.location = p
        d = TARGET + V((0, 0, -0.03)) - p
        o.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
        cd.dof.focus_distance = (TARGET - p).length
        cams[name] = o
    for name, p, tgt, lens, fs in (("CAM_Detalle_Motor", (1.05, 1.25, 0.62), (0.06, 0.74, 0.36), 85, 2.8),
                                   ("CAM_Detalle_Tanque", (-0.95, 1.55, 1.15), (0.0, 0.70, 0.80), 85, 2.8),
                                   ("CAM_Detalle_Escape", (0.95, -0.55, 0.45), (0.15, 0.22, 0.27), 85, 2.8)):
        cd = bpy.data.cameras.new(name)
        cd.lens = lens
        cd.sensor_fit = 'HORIZONTAL'
        cd.sensor_width = 36
        cd.dof.use_dof = True
        cd.dof.aperture_fstop = fs
        o = bpy.data.objects.new(name, cd)
        C.objects.link(o)
        o.location = p
        d = V(tgt) - V(p)
        o.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
        cd.dof.focus_distance = d.length
        cams[name] = o
    return cams
