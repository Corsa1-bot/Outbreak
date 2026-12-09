# Blackwell Asylum palette (pure Python: props, map, hooks and the swatch sheet all read it). Ramps = (dark, mid, light), named by material.
# Value plan: floors mid, walls lighter (pale institutional paint + tile reads in the dark), ceilings darkest; dark wood + iron as anchors.
# Saturation stays low everywhere: red only on buyables, green only as the ward paint band, brass as the warm accent metal.
# max 15 ramps (the palette strip has 16 columns incl. white)
BASE = {
    'plaster':  ('#3b3830', '#8a8370', '#cfc6ad'),   # cream lime plaster, cornices, ceilings, Ward B paper (stained)
    'paint':    ('#24332b', '#4f6a5a', '#8fa898'),   # institutional green wall paint + dado band (Ward A, observation)
    'tile':     ('#3a3d3a', '#9aa097', '#dfe3da'),   # white glazed tile / brick (isolation, theatre, shock room, sluice)
    'terrazzo': ('#3a3631', '#7d766b', '#bdb5a6'),   # hall + theatre floors
    'lino':     ('#2c2a24', '#5d584a', '#958d77'),   # ward + corridor linoleum (worn brown-olive)
    'oak':      ('#2a1c13', '#5a3e29', '#8e6a4c'),   # panelling, doors, desks, pews, stair rail
    'brick':    ('#2e211b', '#5e4234', '#8c6a58'),   # exterior + service brick, also grime: water stains, soot, soft rust (brown, never red)
    'iron':     ('#121315', '#2b2d31', '#5a5e64'),   # cast iron: elevator cage, bed frames, radiators, gates, bars; roof slate
    'brass':    ('#3a2c12', '#7d6230', '#c6a45e'),   # fittings, pendants, gauges, call plates (warm accent metal)
    'steel':    ('#2c3136', '#6c747c', '#b9c1c8'),   # theatre kit, trolleys, sinks, workshop
    'canvas':   ('#3d3a30', '#7f7863', '#bcb49a'),   # padded cells, straps, mattresses, curtains (aged)
    'concrete': ('#2d2c29', '#5c5a55', '#8f8c85'),   # basement, Sub-Level B, service floors, garden gravel
    'glass':    ('#141c20', '#41545c', '#94a9b0'),   # wired glass, windows, cabinet doors
    'hedge':    ('#121d12', '#2a3f25', '#4f6a42'),   # box hedges, ivy (dark, desaturated)
    'red':      ('#3e0d10', '#8e1f24', '#d4504f'),   # ACCENT buyables only
}
# Glow (Neon). Dominant family = cold fluorescent white-green (tubes after power). ONE warm accent = amber
# (battery emergency lamps before power, brass pendants, sconces). Zone accents only in their zone.
GLOW = {
    'tube':    ('#d6efe2', 2.2, 'fluorescent tubes: Ward A, pharmacy, sluice (dominant, after power)'),
    'bulk':    ('#f2e7b8', 1.8, 'caged bulkhead bulbs: isolation (yellowed)'),
    'amber':   ('#ffb565', 2.6, 'battery emergency lamps (before power), workshop work light (warm accent)'),
    'pendant': ('#ffd49a', 2.2, 'brass pendant globes + sconces: admissions, doctors corridor'),
    'bare':    ('#ffcf8a', 2.0, 'bare bulbs on cords: rear service corridor, basement'),
    'moon':    ('#9fb4d8', 0.0, 'moonlight through windows (light only, no neon)'),
    'surgical':('#eef6ff', 3.0, 'theatre surgical lamp (Z6 only, after power)'),
    'gauge':   ('#9fd8b0', 1.0, 'switchboard gauges after power (shock room only)'),
    'spark':   ('#bfe0ff', 3.0, 'elevator call lamp sparks, knife switches'),
    'emerg':   ('#ff2a20', 2.0, 'exit / alarm lights, power off'),
    'vault':   ('#7fd8ff', 2.6, 'Vault Cell (same machine as Map 1)'),
}
SUN = ('#7f93b8', 'moon key: cool, dim, through tall barred windows')
AMBIENT = ('#12161c', 'never pure black')
DISTRICT = {'Z1 Hall + workshop': ['amber'], 'Z2 East wing': ['pendant', 'tube'], 'Z3 Garden': ['pendant'],
            'Z4 Ward A': ['tube'], 'Z5 Isolation': ['bulk'], 'Z6 Theatre + service': ['surgical', 'bare'],
            'Z7 Ward B': ['pendant'], 'Z8 Morgue': ['bare', 'tube'], 'Shock room': ['gauge', 'vault']}
