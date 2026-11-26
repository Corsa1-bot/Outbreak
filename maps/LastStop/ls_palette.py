# Last Stop v2 palette (pure Python: props, map, hooks and the swatch sheet all read it). Ramps = (dark, mid, light), named by material.
# Value plan: floors mid, walls darker, ceilings darkest; saturation only on buyables (red), product shelves and neon.
BASE = {
    'tile':     ('#33362f', '#6f7368', '#aeb1a4'),   # VCT shop / laundromat floor (grimy)
    'wall':     ('#2f3634', '#66716c', '#a3ada6'),   # painted block, cool green-grey (shop, garage)
    'concrete': ('#353431', '#686560', '#9f9b92'),   # slab, kerbs, columns, pool shell
    'asphalt':  ('#121315', '#26282b', '#46494d'),   # road, lots
    'steel':    ('#2c3136', '#6c747c', '#b9c1c8'),   # fixtures, frames, pumps, chrome
    'laminate': ('#3d2b1e', '#7c5a40', '#b8916c'),   # counter tops, booth tables, doors
    'wood':     ('#33241a', '#634632', '#977157'),   # planks, pallets, debris
    'red':      ('#3e0d10', '#8e1f24', '#d4504f'),   # ACCENT buyables, tool chests, diner vinyl, pump trim
    'teal':     ('#0f2e30', '#245f5d', '#5f9e97'),   # motel doors, diner trim, laundromat machines
    'cream':    ('#4e4636', '#a39477', '#ddd2b6'),   # diner + motel walls, laminate fronts
    'yellow':   ('#4e3a08', '#b48619', '#e8c86a'),   # bollards, product, safety
    'blue':     ('#0d2038', '#285284', '#729cc8'),   # product, car paint, laundromat
    'rubber':   ('#0c0c0e', '#1e1f22', '#424347'),   # tyres, black plastic, hoses
    'glass':    ('#141e24', '#43596a', '#9db5c2'),   # glazing, cooler glass
    'dirt':     ('#25251b', '#4a4734', '#787257'),   # verge, weeds, stains
}
# Glow (Neon). Dominant family = cold fluorescent (shop, laundromat, car wash), ONE warm accent = sodium/amber
# (canopy, diner, street). Zone accents used only in their zone: owl pink (diner sign), vacancy red-pink (motel),
# screen (drive-in), emergency red (power-off).
GLOW = {
    'tube':    ('#d6efe2', 2.2, 'fluorescent tubes: shop, laundromat (dominant)'),
    'cooler':  ('#e4f4ff', 1.6, 'cooler door LED strips (shop back wall)'),
    'wash':    ('#bfe0ff', 2.0, 'car wash strip lights'),
    'sodium':  ('#ffad55', 3.0, 'canopy + street lights (warm accent)'),
    'amber':   ('#ffcc88', 2.4, 'diner pendants, motel porch lamps'),
    'neon':    ('#ff4d7d', 2.6, 'diner owl sign (Z4 only)'),
    'vacancy': ('#ff3b4a', 2.6, 'motel neon (Z6 only)'),
    'screen':  ('#a3b4c4', 0.3, 'drive-in screen after power (Z7 only)'),
    'emerg':   ('#ff2a20', 2.0, 'emergency / exit lights, power off'),
    'display': ('#7fd6a8', 1.2, 'pump + register screens, small'),
    'core':    ('#ff5a1e', 2.4, 'boss cores: Boulder ember'),
    'bile':    ('#9be03c', 2.0, 'Bloat boss bile'),
    'void':    ('#b45cff', 2.4, 'Abomination core + veins'),
}
SUN = ('#7f93b8', 'moon key: cool, dim, high')
AMBIENT = ('#141a22', 'never pure black')
DISTRICT = {'Z1 Shop': ['tube', 'cooler'], 'Z2 Garage': ['amber'], 'Z3 Forecourt': ['sodium'], 'Z4 Diner': ['amber', 'neon'],
            'Z5 Car Wash': ['wash'], 'Z6 Motel': ['tube', 'vacancy', 'amber'], 'Z7 Drive-in': ['screen', 'sodium']}
