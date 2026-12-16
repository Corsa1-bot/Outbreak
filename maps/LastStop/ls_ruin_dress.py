# The wreckage over Last Stop (user 2026-12-16: "the colours are too clean we want a post apocalyptic feel, more ruin"): fallen
# plaster, bricks, snapped boards, ceiling tiles, paper, against walls and in corners. Nothing higher than .9, no colliders, the
# running lines stay clear. WORLD coordinates, one prop per place so Client World/MapCull drops the far ones. KIT=ruindress.
from ls_garage_dress import *


def chunk(a, rng, x, z, r, sh, y=0):
    a.add(at(lathe([(0, 0), (r, 0), (r * rng.uniform(.6, .9), r * rng.uniform(.35, .7)), (0, r * rng.uniform(.4, .8))], rng.choice((4, 5, 5, 6))), (x, y, z), (rng.uniform(-22, 22), rng.uniform(0, 360), rng.uniform(-22, 22))), sh)


def heap(a, rng, x, z, r, n=26, brick=True):
    """a heap of broken wall: dust under it, lumps that get bigger toward the middle, a few whole bricks"""
    a.add(at(lathe([(0, .0), (r, .012), (r * .55, .13 * r), (0, .2 * r)], 9), (x, 0, z), (0, rng.uniform(0, 90), 0)), CN(.34))
    for k in range(n):
        d = r * 1.15 * rng.random() ** .7; t = rng.uniform(0, math.tau); h = max(0, 1 - d / r)
        px, pz = x + math.cos(t) * d, z + math.sin(t) * d
        if brick and k % 4 == 0: a.b((.78, .24, .36), (px, .1 + h * .22 * r, pz), RE(.2), 0, (rng.uniform(-18, 18), rng.uniform(0, 180), rng.uniform(-18, 18)))
        else: chunk(a, rng, px, pz, rng.uniform(.1, .2) + h * .2, CN(.46) if k % 3 else CN(.34), h * .16 * r)


def plank(a, rng, x, z, L, yaw, y=.07, pitch=0):
    s = det.Sub(a, x, y, z, yaw); w = rng.uniform(.3, .46)
    s.b((L, .09, w), (0, 0, 0), WD(.24), 0, (0, 0, pitch))
    for e in (-1, 1): s.b((rng.uniform(.2, .5), .07, w * .4), (e * (L / 2 + .1), math.sin(math.radians(pitch)) * e * L / 2, rng.uniform(-.1, .1)), WD(.24), 0, (0, rng.uniform(-9, 9), pitch))


def litter(a, rng, x0, x1, z0, z1, n):
    """ceiling tiles and paper, flat on the floor"""
    for k in range(n):
        x, z, t = rng.uniform(x0, x1), rng.uniform(z0, z1), rng.uniform(0, 180)
        if k % 3: a.b((.52, .012, .7), (x, .03 + k * .0007, z), CR(.42), 0, (0, t, 0))
        else: a.b((rng.uniform(.5, 1.1), .06, rng.uniform(.4, .9)), (x, .045, z), CR(.42), 0, (0, t, 0))


def place(name, seed, heaps=(), planks=(), papers=()):
    P = Prop('RuinDress' + name); a = At(P, 0, 0, 0, 0); rng = random.Random(seed)
    for h in heaps: heap(a, rng, *h)
    for p in planks: plank(a, rng, *p)
    for p in papers: litter(a, rng, *p)
    return P


ROOMS = [
    ('Shop', 1, ((-23.6, 46.6, 1.5), (23.7, 30.6, 1.1, 18)), ((21.9, 31.8, 2.6, 38), (-21.4, 46.9, 2.2, -12)), ((-22, 22, 11, 44, 22),)),
    ('Garage', 2, ((-60.2, 14.6, 1.4), (-27.2, -10.6, 1.3)), ((-59.4, 16.4, 3, 70), (-29.6, -10.7, 2.6, 8)), ((-58, -30, -8, 26, 14),)),
    ('Diner', 3, ((41.9, -38.2, 1.3), (78.2, -19.9, 1.1, 18)), ((43.9, -38.6, 2.4, 10),), ((43, 77, -37, -20, 20),)),
    ('CarWash', 4, ((34.7, 48.4, 1.1, 18),), ((34.6, 45.9, 2.6, 84),), ((35, 45, 9, 47, 8),)),
    ('Laundry', 5, ((104.1, -38.5, 1.0, 14), (85.7, -17.7, 1.1, 18)), ((88.2, -17.5, 2.4, 6),), ((86, 102, -27, -18, 12),)),
    ('Forecourt', 6, ((-24.3, 5.6, 1.5, 22), (25.0, 4.8, 1.4, 22)), ((-21.6, 6.0, 3, 12), (22.5, 5.2, 2.6, -14)), ((-24, 24, -14, 4, 9),)),
    ('Motel', 7, ((105, -14.6, 1.5, 24), (138.5, 41.6, 1.7, 26), (138.7, -8.6, 1.2, 16)), ((107.6, -14.3, 3, 8), (138.4, 38.8, 3.2, 80)), ((88, 134, -12, -4, 9),)),
    ('BackLot', 8, ((-23.7, 50.6, 1.6, 24), (31.0, 51.2, 1.5, 24)), ((-13.4, 49.4, 3, 6), (30.4, 53.6, 2.8, 66)), ((-20, 34, 50, 62, 10),)),
]
JOBS = [(place, r, 6) for r in ROOMS]
