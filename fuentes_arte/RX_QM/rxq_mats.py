# RX Quarter-Mile — biblioteca de materiales físicos (Cycles).
import bpy
from rxq_lib import pbr, _nodes, setin, coord, noise, maprange, bump_chain


def link(nt, a, b):
    nt.links.new(a, b)


def math_(nt, op, a=None, b=None, va=0.0, vb=0.0):
    n = nt.nodes.new('ShaderNodeMath')
    n.operation = op
    if a is not None:
        link(nt, a, n.inputs[0])
    else:
        n.inputs[0].default_value = va
    if b is not None:
        link(nt, b, n.inputs[1])
    else:
        n.inputs[1].default_value = vb
    return n.outputs[0]


def ramp(nt, src, stops, interp='LINEAR'):
    r = nt.nodes.new('ShaderNodeValToRGB')
    r.color_ramp.interpolation = interp
    els = r.color_ramp.elements
    while len(els) > 1:
        els.remove(els[-1])
    els[0].position, els[0].color = stops[0][0], (*stops[0][1], 1)
    for p, c in stops[1:]:
        e = els.new(p)
        e.color = (*c, 1)
    link(nt, src, r.inputs['Fac'])
    return r


def flake_paint(name, color, metal=0.65, rough=0.32, coat=1.0):
    m = pbr(name, color, metal, rough, coat=coat, coat_rough=0.025, rvar=0.05, rscale=40)
    nt = m.node_tree
    b = nt.nodes['Principled BSDF']
    vo = nt.nodes.new('ShaderNodeTexVoronoi')
    vo.inputs['Scale'].default_value = 5200
    link(nt, coord(nt), vo.inputs['Vector'])
    bump_chain(nt, b, [(vo.outputs['Distance'], 0.06, 0.0002)])
    op = noise(nt, 260, 3, 0.5)                                    # piel de naranja del barniz
    bp = nt.nodes.new('ShaderNodeBump')
    bp.inputs['Strength'].default_value = 0.025
    bp.inputs['Distance'].default_value = 0.0005
    link(nt, op.outputs['Fac'], bp.inputs['Height'])
    if 'Coat Normal' in b.inputs:
        link(nt, bp.outputs['Normal'], b.inputs['Coat Normal'])
    return m


def tank_livery(base, c1=(0.82, 0.80, 0.74), c2=(0.78, 0.52, 0.16), y0=0.665, y1=1.005, yref=0.84, zc=0.90, slope=0.42,
                name="MAT_RXQ_Tank_Livery"):
    m = flake_paint(name, base)
    nt = m.node_tree
    b = nt.nodes['Principled BSDF']
    sep = nt.nodes.new('ShaderNodeSeparateXYZ')
    link(nt, coord(nt), sep.inputs[0])
    x, y, z = sep.outputs
    v = math_(nt, 'SUBTRACT', z, math_(nt, 'MULTIPLY', math_(nt, 'SUBTRACT', y, None, vb=yref), None, vb=slope))
    vt = maprange(nt, v, zc - 0.06, zc + 0.06, 0.0, 1.0)
    WHITE, GOLD, BLUE = c1, c2, base
    col = ramp(nt, vt, [(0.0, BLUE), (0.267, WHITE), (0.40, BLUE), (0.425, GOLD), (0.492, BLUE), (0.517, WHITE),
                        (0.542, BLUE)], 'CONSTANT')
    msk = ramp(nt, vt, [(0.0, (0, 0, 0)), (0.267, (1, 1, 1)), (0.40, (0, 0, 0)), (0.425, (1, 1, 1)), (0.492, (0, 0, 0)),
                        (0.517, (1, 1, 1)), (0.542, (0, 0, 0))], 'CONSTANT')
    side = math_(nt, 'GREATER_THAN', math_(nt, 'ABSOLUTE', x), None, vb=0.055)
    yin = math_(nt, 'MULTIPLY', math_(nt, 'GREATER_THAN', y, None, vb=y0), math_(nt, 'LESS_THAN', y, None, vb=y1))
    mk = math_(nt, 'MULTIPLY', math_(nt, 'MULTIPLY', side, yin), msk.outputs['Color'])
    mix = nt.nodes.new('ShaderNodeMix')
    mix.data_type = 'RGBA'
    link(nt, mk, mix.inputs['Factor'])
    mix.inputs['A'].default_value = (*base, 1)
    link(nt, col.outputs['Color'], mix.inputs['B'])
    link(nt, mix.outputs['Result'], b.inputs['Base Color'])
    link(nt, maprange(nt, mk, 0, 1, 0.65, 0.05), b.inputs['Metallic'])
    return m


def heat_pipe():
    m, nt, b = _nodes("MAT_RXQ_Exhaust_HeatTint")
    at = nt.nodes.new('ShaderNodeAttribute')
    at.attribute_name = "heat"
    n = noise(nt, 14, 5, 0.6)
    jitter = maprange(nt, n.outputs['Fac'], 0.3, 0.7, -0.18, 0.18)
    h = math_(nt, 'ADD', at.outputs['Fac'], jitter)
    col = ramp(nt, h, [(0.0, (0.36, 0.34, 0.32)), (0.14, (0.52, 0.38, 0.17)), (0.30, (0.50, 0.25, 0.09)),
                       (0.46, (0.32, 0.11, 0.17)), (0.62, (0.09, 0.12, 0.38)), (0.84, (0.12, 0.16, 0.27)),
                       (1.0, (0.18, 0.18, 0.20))])
    link(nt, col.outputs['Color'], b.inputs['Base Color'])
    setin(b, 'Metallic', 1.0)
    rn = noise(nt, 90, 6, 0.6)
    link(nt, maprange(nt, rn.outputs['Fac'], 0.3, 0.7, 0.34, 0.55), b.inputs['Roughness'])
    gr = noise(nt, 1800, 2, 0.5, dist=4.0)
    bump_chain(nt, b, [(gr.outputs['Fac'], 0.12, 0.0002)])
    return m


def cast_fins(name):
    """Aluminio fundido con aristas de aletas pulidas (Pointiness)."""
    m = pbr(name, (0.66, 0.66, 0.64), 1.0, 0.5, rvar=0.1, rscale=80, bump=0.35, bscale=1300, bdist=0.0003)
    nt = m.node_tree
    b = nt.nodes['Principled BSDF']
    geo = nt.nodes.new('ShaderNodeNewGeometry')
    edge = maprange(nt, geo.outputs['Pointiness'], 0.6, 0.7, 0.0, 1.0)
    old = b.inputs['Roughness'].links[0].from_socket
    mix = nt.nodes.new('ShaderNodeMix')
    mix.data_type = 'FLOAT'
    link(nt, edge, mix.inputs['Factor'])
    link(nt, old, mix.inputs['A'])
    mix.inputs['B'].default_value = 0.12
    link(nt, mix.outputs['Result'], b.inputs['Roughness'])
    cm = nt.nodes.new('ShaderNodeMix')
    cm.data_type = 'RGBA'
    link(nt, edge, cm.inputs['Factor'])
    cm.inputs['A'].default_value = (0.62, 0.62, 0.60, 1)
    cm.inputs['B'].default_value = (0.93, 0.93, 0.92, 1)
    link(nt, cm.outputs['Result'], b.inputs['Base Color'])
    return m


def leather():
    m = pbr("MAT_RXQ_Seat_Leather", (0.014, 0.013, 0.012), 0.0, 0.62, rvar=0.1, rscale=30, spec=0.35)
    nt = m.node_tree
    b = nt.nodes['Principled BSDF']
    vo = nt.nodes.new('ShaderNodeTexVoronoi')
    vo.inputs['Scale'].default_value = 420
    link(nt, coord(nt), vo.inputs['Vector'])
    sep = nt.nodes.new('ShaderNodeSeparateXYZ')
    link(nt, coord(nt), sep.inputs[0])
    x, y, z = sep.outputs
    pl = math_(nt, 'POWER', math_(nt, 'ABSOLUTE', math_(nt, 'SINE', math_(nt, 'MULTIPLY', y, None, vb=125.66))), None, vb=0.3)
    panel = math_(nt, 'MULTIPLY', math_(nt, 'LESS_THAN', math_(nt, 'ABSOLUTE', x), None, vb=0.072),
                  math_(nt, 'GREATER_THAN', z, None, vb=0.875))
    pleat = math_(nt, 'MULTIPLY', pl, panel)
    bump_chain(nt, b, [(pleat, 0.16, 0.0015), (vo.outputs['Distance'], 0.25, 0.0003)])
    setin(b, 'Sheen Weight', 0.05)
    return m


def rubber(name, dust=True):
    m = pbr(name, (0.019, 0.019, 0.019), 0.0, 0.78, rvar=0.08, rscale=50, bump=0.18, bscale=900, bdist=0.0003, spec=0.4)
    if dust:
        nt = m.node_tree
        b = nt.nodes['Principled BSDF']
        n = noise(nt, 6, 4, 0.5)
        f = maprange(nt, n.outputs['Fac'], 0.45, 0.75, 0.0, 0.45)
        mix = nt.nodes.new('ShaderNodeMix')
        mix.data_type = 'RGBA'
        link(nt, f, mix.inputs['Factor'])
        mix.inputs['A'].default_value = (0.019, 0.019, 0.019, 1)
        mix.inputs['B'].default_value = (0.065, 0.06, 0.055, 1)
        link(nt, mix.outputs['Result'], b.inputs['Base Color'])
    return m


def make():
    BLUE = (0.012, 0.075, 0.40)
    M = {}
    M["paint_blue"] = flake_paint("MAT_RXQ_Paint_Main_Blue", BLUE)
    M["tank_livery"] = tank_livery(BLUE)
    M["frame"] = flake_paint("MAT_RXQ_Frame_CandyBlue", (0.014, 0.085, 0.43), 0.7, 0.30, 0.9)
    M["gold"] = pbr("MAT_RXQ_Gold_Anodized", (0.86, 0.57, 0.19), 1.0, 0.2, rvar=0.05, scratches=0.08)
    M["gold_bright"] = pbr("MAT_RXQ_Gold_Bright", (0.92, 0.66, 0.26), 1.0, 0.12)
    M["chrome"] = pbr("MAT_RXQ_Chrome", (0.95, 0.95, 0.95), 1.0, 0.035, rvar=0.02, scratches=0.06)
    M["alu_polish"] = pbr("MAT_RXQ_Alu_Polished", (0.92, 0.92, 0.91), 1.0, 0.09, aniso=0.35, rvar=0.04, scratches=0.12)
    M["alu_machined"] = pbr("MAT_RXQ_Alu_Machined", (0.88, 0.88, 0.87), 1.0, 0.2, aniso=0.7, rvar=0.05, scratches=0.1)
    M["alu_cast"] = pbr("MAT_RXQ_Alu_SandCast", (0.64, 0.64, 0.62), 1.0, 0.5, rvar=0.1, rscale=70, bump=0.4,
                        bscale=1300, bdist=0.0003)
    M["alu_cast_fins"] = cast_fins("MAT_RXQ_Alu_CastFins")
    M["alu_black"] = pbr("MAT_RXQ_Alu_BlackAnod", (0.02, 0.02, 0.022), 0.9, 0.28, scratches=0.1)
    M["rim_black"] = pbr("MAT_RXQ_Rim_BlackAnod", (0.012, 0.012, 0.013), 0.85, 0.22, coat=0.3, scratches=0.08)
    M["spoke_black"] = pbr("MAT_RXQ_Spoke_BlackChrome", (0.03, 0.03, 0.032), 1.0, 0.16)
    M["black_powder"] = pbr("MAT_RXQ_Black_Powder", (0.018, 0.018, 0.02), 0.0, 0.5, bump=0.12, bscale=700)
    M["black_plastic"] = pbr("MAT_RXQ_Black_Plastic", (0.016, 0.016, 0.017), 0.0, 0.45, bump=0.1, bscale=1500)
    M["zinc"] = pbr("MAT_RXQ_Zinc_Plated", (0.74, 0.76, 0.80), 1.0, 0.28)
    M["titanium"] = pbr("MAT_RXQ_Titanium", (0.56, 0.53, 0.49), 1.0, 0.28)
    M["titanium_brushed"] = pbr("MAT_RXQ_Silencer_BrushedTi", (0.62, 0.60, 0.57), 1.0, 0.24, aniso=0.85, rvar=0.06, scratches=0.1)
    M["dlc"] = pbr("MAT_RXQ_Fork_DLC", (0.09, 0.08, 0.07), 1.0, 0.1, coat=0.5)
    M["disc_steel"] = pbr("MAT_RXQ_Disc_Steel", (0.62, 0.62, 0.62), 1.0, 0.22, aniso=0.5, scratches=0.2)
    M["caliper_red"] = pbr("MAT_RXQ_Caliper_Red", (0.52, 0.018, 0.012), 0.0, 0.3, coat=0.8)
    M["steel_dark"] = pbr("MAT_RXQ_Steel_Dark", (0.26, 0.26, 0.27), 1.0, 0.34)
    M["chain_gold"] = pbr("MAT_RXQ_Chain_Gold", (0.86, 0.62, 0.24), 1.0, 0.24, scratches=0.1)
    M["spring_red"] = pbr("MAT_RXQ_Spring_Red", (0.62, 0.014, 0.01), 0.0, 0.26, coat=1.0)
    M["ceramic"] = pbr("MAT_RXQ_Ceramic", (0.9, 0.9, 0.88), 0.0, 0.2)
    M["silicone_red"] = pbr("MAT_RXQ_Silicone_Red", (0.5, 0.02, 0.012), 0.0, 0.48)
    M["rubber_boot"] = pbr("MAT_RXQ_Rubber_Boot", (0.02, 0.02, 0.02), 0.0, 0.6)
    M["brass"] = pbr("MAT_RXQ_Brass", (0.8, 0.6, 0.3), 1.0, 0.3)
    M["filter_red"] = pbr("MAT_RXQ_Filter_RedCotton", (0.55, 0.025, 0.02), 0.0, 0.78, bump=0.45, bscale=650, bdist=0.0004)
    M["weld"] = pbr("MAT_RXQ_Weld_TIG", (0.46, 0.42, 0.40), 1.0, 0.36, bump=0.5, bscale=2200, bdist=0.0002)
    M["heat_pipe"] = heat_pipe()
    M["badge_black"] = pbr("MAT_RXQ_Badge", (0.02, 0.02, 0.022), 0.6, 0.25)
    M["decal_gold"] = pbr("MAT_RXQ_Decal_Gold", (0.84, 0.6, 0.2), 1.0, 0.22)
    M["leather"] = leather()
    M["stitch"] = pbr("MAT_RXQ_Stitch_Thread", (0.55, 0.53, 0.48), 0.0, 0.8)
    M["led_red"] = pbr("MAT_RXQ_LED_Lens", (0.35, 0.0, 0.0), 0.0, 0.08, spec=0.8)
    M["rubber"] = rubber("MAT_RXQ_Rubber_Tyre")
    M["black_rubber_soft"] = rubber("MAT_RXQ_Rubber_Cable", False)
    return M


# ------------------------------------------------------------------ paletas por moto
PALETTE = dict(
    paint=(0.012, 0.075, 0.40), frame=(0.014, 0.085, 0.43), stripe1=(0.82, 0.80, 0.74), stripe2=(0.78, 0.52, 0.16),
    livery='stripes', spring=(0.62, 0.014, 0.01), seat=(0.014, 0.013, 0.012),
    fork_outer='gold', fork_inner='dlc', clamp='alu_black', bar='alu_polish', rim='rim_black', hub='black_powder',
    spoke='spoke_black', carrier='gold', caliper='caliper_red', swingarm='frame', shock_body='gold',
    sprocket='alu_machined', chain='chain_gold', decal='decal_gold', headlight_shell='chrome',
)


def make_bike(pal, tank_cfg=None, tag="RXQ"):
    """Materiales base + alias según la paleta de la moto."""
    P = {**PALETTE, **(pal or {})}
    Mt = make()
    Mt["paint"] = flake_paint(f"MAT_{tag}_Paint_Main", P['paint'])
    Mt["frame"] = flake_paint(f"MAT_{tag}_Frame", P['frame'], 0.7 if max(P['frame']) > 0.05 else 0.3, 0.30, 0.9)
    if P['livery'] == 'stripes' and tank_cfg:
        y0, y1 = tank_cfg['y0'], tank_cfg['y1']
        zc = sum(tank_cfg['top']) / len(tank_cfg['top']) - 0.06
        Mt["tank_livery"] = tank_livery(P['paint'], P['stripe1'], P['stripe2'], y0 + 0.06, y1 - 0.04, (y0 + y1) / 2,
                                        zc, 0.42, f"MAT_{tag}_Tank_Livery_Paint_Main")
    else:
        Mt["tank_livery"] = Mt["paint"]
    Mt["spring"] = pbr(f"MAT_{tag}_Spring", P['spring'], 0.0 if max(P['spring']) < 0.7 else 1.0, 0.26, coat=1.0)
    Mt["leather"] = leather()
    Mt["leather"].node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (*P['seat'], 1)
    Mt["glass"] = glass()
    Mt["plastic_white"] = pbr(f"MAT_{tag}_Plastic", P.get('plastic', (0.8, 0.8, 0.78)), 0.0, 0.38, spec=0.5)
    for k in ('fork_outer', 'fork_inner', 'clamp', 'bar', 'rim', 'hub', 'spoke', 'carrier', 'caliper', 'swingarm',
              'shock_body', 'sprocket', 'chain', 'decal', 'headlight_shell'):
        Mt[k] = Mt[P[k]]
    return Mt


def glass():
    m, nt, b = _nodes("MAT_RXQ_Headlight_Glass")
    setin(b, 'Base Color', (0.95, 0.96, 0.97, 1))
    setin(b, 'Roughness', 0.02)
    setin(b, 'Transmission Weight', 1.0)
    setin(b, 'IOR', 1.5)
    return m
