# Construye el proyecto aislado RX Quarter-Mile desde cero y lo guarda.
# Uso: blender -b --factory-startup -P build_rx_qm.py -- <salida.blend>
import bpy, sys, os, importlib, time
HERE = r"C:\3d\blender_motos\RX_QM"
sys.path.insert(0, HERE)
import rxq_lib, rxq_mats, rxq_model, rxq_studio
for m in (rxq_lib, rxq_mats, rxq_model, rxq_studio):
    importlib.reload(m)

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
out = argv[0] if argv else os.path.join(HERE, "RX_QM_v001.blend")
t0 = time.time()
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.name = "RX_QUARTER_MILE"
sc.unit_settings.system = 'METRIC'
root = rxq_lib.new_col("RXQ_RX_QUARTER_MILE", sc.collection)
MAT = rxq_mats.make()
parts = rxq_model.build(MAT, root)
rxq_studio.build(root)
cams = rxq_studio.cameras()
sc.camera = cams["CAM_Lateral"]

# render físico (CPU: el driver AMD actual cierra Eevee)
sc.render.engine = 'CYCLES'
cy = sc.cycles
cy.device = 'CPU'
cy.samples = 192
cy.use_adaptive_sampling = True
cy.adaptive_threshold = 0.012
cy.use_denoising = True
try:
    cy.denoiser = 'OPENIMAGEDENOISE'
except Exception:
    pass
cy.max_bounces = 10
cy.glossy_bounces = 6
cy.diffuse_bounces = 4
cy.transmission_bounces = 6
cy.caustics_reflective = False
cy.caustics_refractive = False
cy.blur_glossy = 0.6
sc.render.resolution_x = 1200
sc.render.resolution_y = 1350
sc.render.film_transparent = False
vs = sc.view_settings
for vt, look in (('AgX', 'AgX - Medium High Contrast'), ('Filmic', 'Medium High Contrast')):
    try:
        vs.view_transform = vt
        vs.look = look
        break
    except Exception:
        continue
vs.exposure = -0.2

tris = 0
dg = bpy.context.evaluated_depsgraph_get()
for o in bpy.data.objects:
    if o.name.startswith("RXQ_") and o.type in ('MESH', 'FONT') and not o.hide_render:
        ev = o.evaluated_get(dg)
        try:
            me = ev.to_mesh()
            tris += sum(len(p.vertices) - 2 for p in me.polygons)
            ev.to_mesh_clear()
        except Exception:
            pass
print(f"RXQ BUILD OK  piezas={len([o for o in bpy.data.objects if o.name.startswith('RXQ_')])}  tris={tris}  t={time.time()-t0:.1f}s")
bpy.ops.wm.save_as_mainfile(filepath=out)
print("SAVED", out)
