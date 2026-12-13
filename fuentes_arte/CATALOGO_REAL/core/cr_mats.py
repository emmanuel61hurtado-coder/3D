# Catálogo Real — materiales PBR de moto moderna (Cycles). Se suman a los de rxq_mats.make_bike().
from rxq_lib import pbr, _nodes, setin, noise, maprange, bump_chain, coord
import rxq_mats


def _link(nt, a, b):
    nt.links.new(a, b)


def emissive(name, color, strength, base=(0.03, 0.03, 0.03), rough=0.15):
    m, nt, b = _nodes(name)
    setin(b, 'Base Color', (*base, 1))
    setin(b, 'Roughness', rough)
    setin(b, 'Coat Weight', 1.0)
    setin(b, 'Emission Color', (*color, 1))
    setin(b, 'Emission Strength', strength)
    return m


def radiator_core(name):
    """Panal del radiador: aletas horizontales finas (bump por onda) sobre núcleo negro metálico."""
    m, nt, b = _nodes(name)
    setin(b, 'Base Color', (0.035, 0.036, 0.038, 1))
    setin(b, 'Metallic', 0.65)
    setin(b, 'Roughness', 0.48)
    w = nt.nodes.new('ShaderNodeTexWave')
    w.wave_type = 'BANDS'
    w.bands_direction = 'Z'
    w.inputs['Scale'].default_value = 340.0
    w.inputs['Distortion'].default_value = 0.0
    _link(nt, coord(nt, 'Object'), w.inputs['Vector'])
    w2 = nt.nodes.new('ShaderNodeTexWave')
    w2.wave_type = 'BANDS'
    w2.bands_direction = 'X'
    w2.inputs['Scale'].default_value = 60.0
    _link(nt, coord(nt, 'Object'), w2.inputs['Vector'])
    bump_chain(nt, b, [(w.outputs['Fac'], 0.55, 0.0012), (w2.outputs['Fac'], 0.35, 0.0015)])
    return m


def textured_plastic(name, color, rough=0.6, grain=0.18):
    return pbr(name, color, 0.0, rough, rvar=0.05, bump=grain, bscale=1600, bdist=0.00018, spec=0.42)


def make_modern(pal, tank_cfg, tag):
    """Devuelve el diccionario de materiales completo para una moto moderna según su paleta."""
    P = dict(pal)
    ALIAS = ('fork_outer', 'fork_inner', 'clamp', 'bar', 'rim', 'hub', 'spoke', 'carrier', 'caliper', 'swingarm',
             'shock_body', 'sprocket', 'chain', 'decal', 'headlight_shell')
    late = {k: P[k] for k in ALIAS if isinstance(P.get(k), str) and P[k] in MODERN_ONLY}
    base_alias = {k: 'alu_black' for k in ALIAS if k in late or P.get(k) == 'cast'}   # 'cast' = basculante fundido propio
    MAT = rxq_mats.make_bike({**P, **base_alias}, tank_cfg, tag)
    MAT['frame'] = pbr(f"MAT_{tag}_Frame_CastAlu_Painted", P['frame'], 0.72, 0.38, coat=0.35, coat_rough=0.22,
                       rvar=0.06, bump=0.05, bscale=650, bdist=0.0003)
    MAT['subframe'] = pbr(f"MAT_{tag}_Subframe", P.get('subframe', (0.012, 0.012, 0.013)), 0.35, 0.52, bump=0.06, bscale=700)
    MAT['swingarm'] = pbr(f"MAT_{tag}_Swingarm_CastAlu", P.get('swingarm_col', (0.56, 0.57, 0.59)), 1.0, 0.34,
                          rvar=0.05, bump=0.03, bscale=900, bdist=0.00015, scratches=0.015) \
        if P.get('swingarm', 'cast') == 'cast' else MAT[P['swingarm']]
    MAT['engine_case'] = pbr(f"MAT_{tag}_Engine_Case", P.get('engine', (0.030, 0.031, 0.034)), 0.55, 0.46,
                             rvar=0.07, bump=0.10, bscale=520, bdist=0.0003)
    MAT['engine_cover'] = pbr(f"MAT_{tag}_Engine_Cover", P.get('engine_cover', (0.020, 0.020, 0.022)), 0.62, 0.32,
                              coat=0.45, coat_rough=0.12, scratches=0.03)
    MAT['engine_machined'] = MAT['alu_machined']
    MAT['radiator_core'] = radiator_core(f"MAT_{tag}_Radiator_Core")
    MAT['plastic_matte'] = textured_plastic(f"MAT_{tag}_Plastic_Matte", (0.016, 0.017, 0.018))
    MAT['plastic_gloss'] = pbr(f"MAT_{tag}_Plastic_Gloss", (0.008, 0.008, 0.009), 0.0, 0.10, coat=1.0, coat_rough=0.02, spec=0.5)
    MAT['accent'] = pbr(f"MAT_{tag}_Paint_Accent", P.get('accent', (0.06, 0.062, 0.066)), 0.55, 0.40, coat=0.6,
                        coat_rough=0.18, rvar=0.04)
    MAT['wheel'] = pbr(f"MAT_{tag}_Wheel_Paint", P['wheel'], 0.45, 0.30, coat=1.0, coat_rough=0.04, rvar=0.04)
    MAT['led_white'] = emissive(f"MAT_{tag}_LED_White", (1.0, 0.97, 0.92), 14.0)
    MAT['led_drl'] = emissive(f"MAT_{tag}_LED_DRL", (0.85, 0.92, 1.0), 9.0)
    MAT['led_amber'] = emissive(f"MAT_{tag}_LED_Amber", (1.0, 0.42, 0.02), 0.6, base=(0.35, 0.12, 0.01))
    MAT['led_tail'] = emissive(f"MAT_{tag}_LED_Tail", (1.0, 0.02, 0.01), 3.0, base=(0.25, 0.01, 0.01))
    MAT['screen'] = emissive(f"MAT_{tag}_TFT", (0.25, 0.45, 0.80), 0.6, base=(0.005, 0.005, 0.006), rough=0.05)
    MAT['exhaust_black'] = pbr(f"MAT_{tag}_Exhaust_HeatproofBlack", (0.014, 0.014, 0.015), 0.35, 0.62, bump=0.12, bscale=1200)
    MAT['plate'] = pbr(f"MAT_{tag}_Plate_Blank", (0.72, 0.72, 0.70), 0.0, 0.35)
    MAT['caliper'] = pbr(f"MAT_{tag}_Caliper", P.get('caliper_col', (0.025, 0.026, 0.028)), 0.6, 0.32, coat=0.5,
                         coat_rough=0.15)
    MAT['carbon'] = carbon(f"MAT_{tag}_CarbonFiber")
    for k in ('rim', 'hub'):
        MAT[k] = MAT['wheel']
    MAT['tank_livery'] = MAT['paint'] if P.get('livery', 'none') == 'none' else MAT['tank_livery']
    MAT['gold_anod'] = pbr(f"MAT_{tag}_Anodized_Gold", (0.80, 0.55, 0.16), 1.0, 0.24, rvar=0.03, scratches=0.02)
    MAT['alu_brushed'] = pbr(f"MAT_{tag}_Aluminium_Brushed", (0.62, 0.63, 0.65), 1.0, 0.34, coat=0.5, coat_rough=0.08,
                             rvar=0.025)
    MAT['screen_tint'] = pbr(f"MAT_{tag}_Windscreen_Smoked", (0.06, 0.065, 0.07), 0.0, 0.02, spec=0.5)
    MAT['screen_tint'].node_tree.nodes['Principled BSDF'].inputs['Transmission Weight'].default_value = 0.85
    MAT['screen_tint'].node_tree.nodes['Principled BSDF'].inputs['IOR'].default_value = 1.49
    if P.get('spring_col'):
        MAT['spring'] = pbr(f"MAT_{tag}_Spring_Painted", P['spring_col'], 0.0, 0.28, coat=1.0)
    for k, v in late.items():
        MAT[k] = MAT[v]
    if P.get('tank_mat'):
        MAT['tank_livery'] = MAT[P['tank_mat']]
    return MAT


MODERN_ONLY = {'gold_anod', 'alu_brushed', 'carbon', 'frame', 'accent', 'wheel', 'caliper', 'plastic_matte', 'plastic_gloss'}


def carbon(name):
    """Fibra de carbono sarga 2x2 con resina transparente (trama procedural)."""
    m, nt, b = _nodes(name)
    tc = coord(nt, 'Object')
    mp = nt.nodes.new('ShaderNodeMapping')
    mp.inputs['Scale'].default_value = (220.0, 220.0, 220.0)
    _link(nt, tc, mp.inputs['Vector'])
    sep = nt.nodes.new('ShaderNodeSeparateXYZ')
    _link(nt, mp.outputs[0], sep.inputs[0])
    def wave(axis_out):
        s = nt.nodes.new('ShaderNodeMath')
        s.operation = 'SINE'
        _link(nt, axis_out, s.inputs[0])
        return s.outputs[0]
    add = nt.nodes.new('ShaderNodeMath')
    add.operation = 'ADD'
    _link(nt, sep.outputs['X'], add.inputs[0])
    _link(nt, sep.outputs['Y'], add.inputs[1])
    sub = nt.nodes.new('ShaderNodeMath')
    sub.operation = 'SUBTRACT'
    _link(nt, sep.outputs['X'], sub.inputs[0])
    _link(nt, sep.outputs['Z'], sub.inputs[1])
    mul = nt.nodes.new('ShaderNodeMath')
    mul.operation = 'MULTIPLY'
    _link(nt, wave(add.outputs[0]), mul.inputs[0])
    _link(nt, wave(sub.outputs[0]), mul.inputs[1])
    fac = maprange(nt, mul.outputs[0], -1, 1, 0, 1)
    mix = nt.nodes.new('ShaderNodeMix')
    mix.data_type = 'RGBA'
    _link(nt, fac, mix.inputs['Factor'])
    mix.inputs['A'].default_value = (0.008, 0.008, 0.009, 1)
    mix.inputs['B'].default_value = (0.045, 0.046, 0.05, 1)
    _link(nt, mix.outputs['Result'], b.inputs['Base Color'])
    setin(b, 'Metallic', 0.15)
    _link(nt, maprange(nt, fac, 0, 1, 0.42, 0.28), b.inputs['Roughness'])
    setin(b, 'Anisotropic', 0.5)
    setin(b, 'Coat Weight', 1.0)
    setin(b, 'Coat Roughness', 0.03)
    bump_chain(nt, b, [(fac, 0.2, 0.0003)])
    return m
