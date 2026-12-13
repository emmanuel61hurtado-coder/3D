# Render de detalle con cámara libre sobre un .blend del catálogo.
# blender -b <moto.blend> -P tools/render_detail.py -- <out.png> <cx,cy,cz> <tx,ty,tz> <lente_mm> [pct] [spp] [f_stop]
import bpy, sys
from mathutils import Vector as V

a = sys.argv[sys.argv.index("--") + 1:]
out = a[0]
loc = V([float(v) for v in a[1].split(",")])
tgt = V([float(v) for v in a[2].split(",")])
lens = float(a[3])
pct = int(a[4]) if len(a) > 4 else 60
spp = int(a[5]) if len(a) > 5 else 64
fst = float(a[6]) if len(a) > 6 else 4.0
sc = bpy.context.scene
cd = bpy.data.cameras.new("CAM_Detalle_Libre")
cd.lens = lens
cd.dof.use_dof = True
cd.dof.aperture_fstop = fst
cam = bpy.data.objects.new("CAM_Detalle_Libre", cd)
sc.collection.objects.link(cam)
cam.location = loc
cam.rotation_euler = (tgt - loc).to_track_quat('-Z', 'Y').to_euler()
cd.dof.focus_distance = (tgt - loc).length
sc.camera = cam
sc.render.resolution_percentage = pct
sc.cycles.samples = spp
sc.render.filepath = out
bpy.ops.render.render(write_still=True)
print("RENDERED", out)
