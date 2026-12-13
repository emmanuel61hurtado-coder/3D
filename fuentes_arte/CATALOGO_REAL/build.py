# Construye una moto del catálogo real: .blend de presentación (taller, luces, 3 cámaras) o GLB para el juego.
# blender -b --factory-startup -P build.py -- <id> <salida.blend|salida.glb> [hi|game]
import bpy, sys, importlib, time
ROOT = r"C:\3d\blender_motos\CATALOGO_REAL"
sys.path[:0] = [ROOT + r"\core", ROOT + r"\specs", r"C:\3d\blender_motos\RX_QM"]
import rxq_lib, rxq_mats, rxq_bike, rxq_studio, cr_geom, cr_mats, cr_modern, cr_sport, cr_v4, cr_boxer, cr_classic, cr_export
for m in (rxq_lib, rxq_mats, rxq_bike, rxq_studio, cr_geom, cr_mats, cr_modern, cr_sport, cr_v4, cr_boxer, cr_classic, cr_export):
    importlib.reload(m)
from mathutils import Vector as V

argv = sys.argv[sys.argv.index("--") + 1:]
bid, out = argv[0], argv[1]
lod = argv[2] if len(argv) > 2 else ('game' if out.endswith('.glb') else 'hi')
spec = importlib.import_module(bid).SPEC
t0 = time.time()
import os
os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
TAG = spec['tag']
sc.name = TAG
root = rxq_lib.new_col(f"{TAG}_MODEL", sc.collection)
cfg = {**spec['cfg'], 'lod': lod}
tank_cfg = {**rxq_bike.DEFAULT['tank'], **cfg.get('tank', {})}
MAT = cr_mats.make_modern(spec['pal'], tank_cfg, TAG)
KIND = {'modern': cr_modern.ModernBike, 'sport': cr_sport.SportBike, 'v4': cr_v4.VBike, 'boxer': cr_boxer.BoxerBike, 'classic': cr_classic.ClassicBike}
bike = KIND[spec.get('kind', 'modern')](cfg, MAT, root, TAG)
parts = bike.build()

if out.endswith('.glb'):
    cr_export.export_glb(TAG, root, out)
else:
    rxq_studio.build(root)
    wb = bike.c['wb']
    k = max(1.0, (wb + bike.rF + bike.rR) / (1.36 + 0.279 + 0.288))
    rxq_studio.TARGET = V((0, wb / 2 - 0.02, 0.55))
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
