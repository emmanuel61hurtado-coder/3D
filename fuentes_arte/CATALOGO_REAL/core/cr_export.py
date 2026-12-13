# Catálogo Real — exportación GLB para Godot (piezas de cada rueda colgadas de su montaje, materiales aplanados).
import bpy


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
        return els[len(els) // 2].color if len(els) > 2 else els[0].color
    if n.bl_idname == 'ShaderNodeMapRange':
        return (n.inputs['To Min'].default_value + n.inputs['To Max'].default_value) / 2
    if n.bl_idname == 'ShaderNodeMath':
        return _flat_value(n.inputs[0], kind)
    return (0.5, 0.5, 0.5, 1.0) if kind == 'color' else 0.4


def flatten_materials():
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


def export_glb(TAG, root, out):
    flatten_materials()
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
        elif "_WHL_Front" in n:
            par = front
        if "Calipers" in n or "CaliperHardware" in n or o in (rear, front):
            par = rootE
        mw = o.matrix_world.copy()
        o.parent = par
        o.matrix_world = mw
    for o in [o for o in bpy.data.objects if o.type == 'FONT']:
        bpy.data.objects.remove(o)
    bpy.ops.object.select_all(action='DESELECT')
    for o in bpy.data.objects:
        if not o.hide_render:
            o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', use_selection=True, export_apply=True, export_yup=True,
                              export_extras=True, export_attributes=False)
    print("EXPORTED", out)
