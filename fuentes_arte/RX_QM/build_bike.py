# Construye una moto del catálogo en su propio .blend (con taller y cámaras) o la exporta para el juego.
# blender -b --factory-startup -P build_bike.py -- <id> <salida.blend|salida.glb> [hi|game]
import bpy, sys, os, importlib, time
HERE = r"C:\3d\blender_motos\RX_QM"
sys.path.insert(0, HERE)
import rxq_lib, rxq_mats, rxq_bike, rxq_studio, rxq_catalog
for m in (rxq_lib, rxq_mats, rxq_bike, rxq_studio, rxq_catalog):
    importlib.reload(m)
from mathutils import Vector as V

argv = sys.argv[sys.argv.index("--") + 1:]
bid, out = argv[0], argv[1]
lod = argv[2] if len(argv) > 2 else ('game' if out.endswith('.glb') else 'hi')
entry = rxq_catalog.BIKES[bid]
t0 = time.time()
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.name = bid.upper()
TAG = bid.upper()
root = rxq_lib.new_col(f"{TAG}_MODEL", sc.collection)
cfg = {**entry['cfg'], 'lod': lod}
tank_cfg = {**rxq_bike.DEFAULT['tank'], **cfg.get('tank', {})}
MAT = rxq_mats.make_bike(entry['pal'], tank_cfg, TAG)
bike = rxq_bike.Bike(cfg, MAT, root, TAG)
parts = bike.build()

def _flat_value(sock, kind):
    """Valor representativo de una entrada procedural (glTF solo exporta valores o imágenes)."""
    if not sock.is_linked:
        return sock.default_value
    n = sock.links[0].from_node
    if n.bl_idname == 'ShaderNodeMix':
        for key in ('A', 'B'):
            for s in n.inputs:
                if s.name == key and s.enabled and not s.is_linked and s.type == ('RGBA' if kind == 'color' else 'VALUE'):
                    return s.default_value
    if n.bl_idname == 'ShaderNodeValToRGB':
        els = n.color_ramp.elements
        if len(els) > 2:   # degradado térmico: tono medio bronce
            e = els[len(els) // 2]
            return e.color
        return els[0].color
    if n.bl_idname == 'ShaderNodeMapRange':
        return (n.inputs['To Min'].default_value + n.inputs['To Max'].default_value) / 2
    if n.bl_idname == 'ShaderNodeMath':
        return _flat_value(n.inputs[0], kind)
    return (0.5, 0.5, 0.5, 1.0) if kind == 'color' else 0.4


def flatten_materials_for_gltf():
    for m in bpy.data.materials:
        if not m.use_nodes:
            continue
        nt = m.node_tree
        for b in [n for n in nt.nodes if n.bl_idname == 'ShaderNodeBsdfPrincipled']:
            for key, kind in (('Base Color', 'color'), ('Roughness', 'v'), ('Metallic', 'v')):
                s = b.inputs[key]
                if s.is_linked and s.links[0].from_node.bl_idname != 'ShaderNodeTexImage':
                    val = _flat_value(s, kind)
                    for l in list(s.links):
                        nt.links.remove(l)
                    s.default_value = val
            for key in ('Normal', 'Coat Normal'):
                if key in b.inputs:
                    for l in list(b.inputs[key].links):
                        nt.links.remove(l)


if out.endswith('.glb'):
    flatten_materials_for_gltf()
    # ---- exportación para Godot: montajes de rueda con sus piezas, modificadores aplicados en el exportador
    mounts = {o.name: o for o in bpy.data.objects if o.type == 'EMPTY'}
    rear = mounts[f"{TAG}_MOUNT_RearWheelMount"]
    front = mounts[f"{TAG}_MOUNT_FrontWheelMount"]
    rootE = bpy.data.objects.new(f"{TAG}_ROOT", None)
    root.objects.link(rootE)
    bpy.context.view_layer.update()   # matrix_world válido antes de re-emparentar
    for o in list(bpy.data.objects):
        if o.hide_render or o == rootE:
            continue
        n = o.name
        par = rootE
        if "_WHL_Rear" in n or "_TRN_RearSprocket" in n or "_TRN_SprocketCarrier" in n:
            par = rear
        elif "_WHL_Front" in n and "Caliper" not in n:
            par = front
        if "Calipers" in n or "CaliperHardware" in n:
            par = rootE
        if o in (rear, front):
            par = rootE
        if o.type == 'EMPTY' and o not in (rear, front) and o.parent is None:
            par = rootE
        mw = o.matrix_world.copy()
        o.parent = par
        o.matrix_world = mw
    # texto: convertir a malla
    for o in [o for o in bpy.data.objects if o.type == 'FONT']:
        bpy.data.objects.remove(o)
    bpy.ops.object.select_all(action='DESELECT')
    for o in bpy.data.objects:
        if not o.hide_render:
            o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', use_selection=True, export_apply=True, export_yup=True,
                              export_extras=True, export_attributes=False)
    print("EXPORTED", out)
else:
    rxq_studio.build(root)
    wb = bike.c['wb']
    k = max(1.0, (wb + bike.rF + bike.rR) / (1.36 + 0.279 + 0.288))
    rxq_studio.TARGET = V((0, wb / 2 - 0.02, 0.52 + (bike.c['head_z'] - 0.97) * 0.4))
    cams = rxq_studio.cameras(scale=k)
    sc.camera = cams["CAM_Lateral"]
    sc.render.engine = 'CYCLES'
    cy = sc.cycles
    cy.device = 'CPU'
    cy.samples = 160
    cy.use_adaptive_sampling = True
    cy.adaptive_threshold = 0.012
    cy.use_denoising = True
    cy.max_bounces = 10
    cy.glossy_bounces = 6
    cy.diffuse_bounces = 4
    cy.transmission_bounces = 6
    cy.caustics_reflective = cy.caustics_refractive = False
    cy.blur_glossy = 0.6
    sc.render.resolution_x, sc.render.resolution_y = 1200, 1350
    vs = sc.view_settings
    try:
        vs.view_transform = 'AgX'
        vs.look = 'AgX - Medium High Contrast'
    except Exception:
        pass
    vs.exposure = -0.2
    bpy.ops.wm.save_as_mainfile(filepath=out)
    print("SAVED", out)
dg = bpy.context.evaluated_depsgraph_get()
tris = 0
for o in bpy.data.objects:
    if o.type == 'MESH' and not o.hide_render:
        try:
            me = o.evaluated_get(dg).to_mesh()
            tris += sum(len(p.vertices) - 2 for p in me.polygons)
            o.evaluated_get(dg).to_mesh_clear()
        except Exception:
            pass
print(f"BIKE {bid} OK lod={lod} piezas={len(parts)} tris={tris} t={time.time() - t0:.1f}s")
