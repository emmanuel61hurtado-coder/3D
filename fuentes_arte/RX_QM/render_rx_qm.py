# Render de una vista.  blender -b RX_QM_v001.blend -P render_rx_qm.py -- <camara> <salida.png> [escala%] [muestras]
import bpy, sys
argv = sys.argv[sys.argv.index("--") + 1:]
cam, out = argv[0], argv[1]
pct = int(argv[2]) if len(argv) > 2 else 100
spp = int(argv[3]) if len(argv) > 3 else 192
sc = bpy.context.scene
sc.camera = bpy.data.objects[cam]
sc.render.resolution_percentage = pct
sc.cycles.samples = spp
sc.cycles.device = 'CPU'
sc.render.threads_mode = 'AUTO'
sc.render.image_settings.file_format = 'PNG'
sc.render.filepath = out
bpy.ops.render.render(write_still=True)
print("RENDERED", out)
