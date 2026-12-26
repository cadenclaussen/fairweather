"""The frozen waterfall (docs/exploring.md): the bay it stands in, cut out of the real cliff, and the ice, both modelled as soft solid shapes
and turned into triangles. Needs numpy, scipy, scikit-image and trimesh. From godot/:
  Godot --headless --path . --fixed-fps 60 -s tools/icefall/land.gd -- FOLDER/land.bin
  python tools/icefall/make.py FOLDER/land.bin ice & python tools/icefall/make.py FOLDER/land.bin rock      write assets/models/icefall/{rock,ice}.glb and assets/made/icefall.bin
Metres of the world: x east, y up, z south. The cliff faces north. Everything is saved relative to ORIGIN."""
import sys, os
from multiprocessing import get_context
import numpy as np
from scipy.ndimage import map_coordinates, gaussian_filter
from skimage.measure import marching_cubes
import trimesh

ORIGIN = np.array([-794., 136., -300.])
CX = -794.
X0, X1, Z0, Z1 = -816., -772., -324., -272.  # the finer ground, on the lines of the valley's grid
ROPE = -794.75, -291.95  # where the rope lies: level ground
FLOOR, LEDGE, LIP = 135.7, 147.6, 154.0
raw = np.fromfile(sys.argv[1], np.float32)
LX, LZ, W, H = raw[0], raw[1], int(raw[2]), int(raw[3])
LAND = raw[4:].reshape(H, W)
rng = np.random.default_rng(4)
LAT = [np.random.default_rng(90 + i).random((48, 48, 48)).astype(np.float32) for i in range(3)]


def noise(x, y, z, size, seed=0):
    """Smooth lumps about `size` metres wide, from -1 to 1"""
    x, y, z = np.broadcast_arrays(x, y, z)
    c = np.stack([x / size + seed * 7.3, y / size + seed * 3.1, z / size + seed * 5.7]).astype(np.float32)
    f = np.floor(c); t = c - f; c = f + t * t * (3 - 2 * t)
    return map_coordinates(LAT[seed % 3], c, order=1, mode='grid-wrap') * 2 - 1


def land(x, z):
    """The hillside on the very triangles of the valley (_triangle in wreck_night.gd)"""
    u, v = np.clip((x - LX) / 4, 0, W - 1.001), np.clip((z - LZ) / 4, 0, H - 1.001)
    i, j = u.astype(int), v.astype(int); a, b = u - i, v - j
    q = LAND[j, i], LAND[j, i + 1], LAND[j + 1, i], LAND[j + 1, i + 1]
    return np.where(a + b <= 1, q[0] * (1 - a - b) + q[1] * a + q[2] * b, q[3] * (a + b - 1) + q[1] * (1 - b) + q[2] * (1 - a))


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def melt(a, b, k):
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k * .25


def carve(a, b, k):
    return -melt(-a, b, k)


def face(y):
    """Where the lower wall stands"""
    return -299.9 + (y - FLOOR) * .125


# the cleft the water comes out of: it splits the cliff above the fall, runs into the mountain and bends away out of sight
CLEFT = np.array([[-794.1, -297.0], [-794.4, -291.0], [-795.3, -287.0], [-798.0, -283.2], [-802.0, -280.6], [-806.0, -279.6]])
SEEPS = [(-5.6, 144.6, .95), (-6.9, 143.0, .5), (4.7, 146.2, 1.0), (6.2, 143.6, .55)]  # where the thin falls beside it come out of the rock


def along(x, z):
    """How far from the middle of the cleft, and how far into it"""
    best, up, at = np.full(np.broadcast(x, z).shape, 99., np.float32), np.zeros(np.broadcast(x, z).shape, np.float32), 0.
    for a, b in zip(CLEFT[:-1], CLEFT[1:]):
        l = np.linalg.norm(b - a)
        t = np.clip(((x - a[0]) * (b[0] - a[0]) + (z - a[1]) * (b[1] - a[1])) / l ** 2, 0, 1)
        d = np.hypot(x - a[0] - t * (b[0] - a[0]), z - a[1] - t * (b[1] - a[1]))
        up = np.where(d < best, at + t * l, up); best = np.minimum(best, d); at += l
    return best, up


def bed(up):
    """The floor of the cleft: over the lip, then up in steep steps, which are seen from below, and on into the dark"""
    return LIP - .75 + up * .10 + 1.5 * smooth(2.6, 3.7, up) + 1.9 * smooth(4.9, 6.1, up) + 1.6 * smooth(7.6, 8.9, up) + .7 * smooth(12, 14, up)


def half(up, over, under):
    """Half its width, this far in, this high over its floor and this far under the hillside: wide below, a mere crack at the top,
    and broken wider where it comes out"""
    tall = 16.5 - .30 * np.clip(up - 4, 0, 16)
    t = np.clip(over / tall, 0, 1.3)
    return (2.15 * np.clip(1 - t, 0, 1) ** .8 + 1.9 * smooth(3.4, 0, under) * np.clip(1 - t * 1.15, 0, 1)) * (1 - .35 * smooth(8, 18, up)) - 3 * np.clip(t - 1, 0, 1)


def stepped(x, z):
    """So that no step in it runs straight across"""
    return 1.15 * noise(x, 0 * x, z, 1.7, 3) + .4 * noise(x, 0 * x, z, .6, 5)


def leaning(y):
    """How far the cleft leans to the side at this height, in crooked steps as rock splits"""
    return .13 * np.clip(y - 154, 0, 18) + .75 * noise(0 * y + 2, y, 0 * y, 3.1, 4) + .28 * noise(0 * y + 7, y, 0 * y, .9, 6)


def rock(x, y, z):
    """Below 0 in the rock. The bay and the hollow are cut out of the hillside; cracks and ledges only where it was cut."""
    x, y, z = np.broadcast_arrays(x, y, z)
    d = (y - land(x, z)) * .55
    edge = np.minimum(np.minimum(x - X0, X1 - x), np.minimum(z - Z0, Z1 - z))
    warp = noise(x, y, z, 5.5, 1) * .9 + noise(x, y, z, 2.1, 2) * .38
    # layers of rock, tilted a little, each standing out by its own amount
    layer = y + x * .16 + z * .05 + noise(x, y, z, 7, 4) * .7
    band = noise(0 * x + 3, layer, 0 * x, .85, 5)
    crag = warp + np.sign(band) * np.abs(band) ** .5 * .24 + np.abs(noise(x, y * .55, z, 1.15, 3)) * .34 + noise(x, y, z, .42, 6) * .07
    # the cliff round it is broken rock too, less and less further off, and smooth again where the valley's own ground begins
    much = smooth(18, 7, np.hypot((x - CX) * .9, (y - 151) * .55)) * smooth(.5, 5, edge) * smooth(138.5, 143, land(x, z))
    high = smooth(149, 155, y)
    # above the fall the cliff is split into tall blocks, side by side with the cleft
    block = noise(x + .13 * (y - 154) + noise(x, y, z, 2.3, 5) * .5, y * .16, z * .3, 1.7, 8)
    d = d - much * ((crag - .25) * (.95 + .5 * high) + high * (np.sign(block) * np.abs(block) ** .45 * .55 - .15))
    wide = 4.3 + np.clip(y - FLOOR, 0, 30) * .62 + noise(0 * x + 5, y, z, 3.1, 9) * .9
    floor = FLOOR + np.clip(z + 309, 0, 20) * .05 + noise(x, 0 * x, z, 2.6, 7) * .10
    bay = np.maximum(np.maximum((np.abs(x - CX - .3) - wide) * .93, z - face(y)) - crag, floor - y)
    bay = np.maximum(np.maximum(bay, y - 162), -315. - z)  # it ends well before the edge
    d = carve(d, bay, .5)
    # the hollow: a low room whose roof climbs towards its mouth
    roof = LEDGE + 2.35 + np.clip(-292.2 - z, 0, 4) * .62
    room = np.maximum(np.maximum((np.abs(x - CX - .2) - 3.35) * .95, z + 290.9), y - roof) - crag * .55
    room = np.maximum(room, LEDGE + noise(x, 0 * x, z, 1.4, 8) * .07 * smooth(.4, .9, np.hypot(x - ROPE[0], z - ROPE[1])) - y)
    room = np.maximum(room, -299.5 - z)
    d = carve(d, room, .35)
    # the cleft leans a little, and its walls match each other as in rock that has split
    far, up = along(x + leaning(y), z)
    up = up + stepped(x, z)
    slot = np.maximum(far - half(up, y - bed(up), land(x, z) - y), bed(up) - y) - crag * .42
    d = carve(d, np.maximum(slot, -297. - z), .22)
    for px, top, w in SEEPS:
        q = np.maximum(np.maximum(-(d + .42), np.abs(y - top - .12 - .12 * np.sin(x * 3 + px)) - .15 * smooth(w * 1.5, w * .4, np.abs(x - CX - px))), np.abs(x - CX - px) - w * 1.4)
        d = carve(d, q, .12)
    return d


def both(x, y, z):
    return np.minimum(rock(x, y, z), ice(x, y, z))


def _part(job):
    name, a, b, c = job
    a, b, c = np.broadcast_arrays(a, b, c)
    # deep in the rock and high in the air there is nothing to work out
    over = b - land(a, c)
    near = np.abs(over) < 7
    near |= (over < 7) & (np.abs(a + 797) < 15) & (np.abs(c + 293) < 19) & (b < 175)
    if name != 'rock':
        k = near.copy(); r = np.full(a.shape, 9., np.float32); r[k] = rock(a[k], b[k], c[k])
        near &= (r > -1) & (r < 5)
    out = np.where(over > 0, 1., -1. if name != 'ice' else 1.).astype(np.float32)
    if near.any():
        out[near] = globals()[name](a[near], b[near], c[near])
    return out


def grid(field, ax):
    """The field over a whole box, a slice on each core"""
    g = [(field.__name__, ax[0][s:s + 8, None, None], ax[1][None, :, None], ax[2][None, None, :]) for s in range(0, len(ax[0]), 8)]
    return np.concatenate(POOL.map(_part, g, 1))


def at(field, v):
    """The field at each of these points"""
    v = v.astype(np.float32)
    return np.concatenate(POOL.map(_part, [(field.__name__, *v[i:i + 20000].T) for i in range(0, len(v), 20000)]))


def mesh(field, lo, hi, step):
    """Marching cubes over a box, with the normals of the shape itself"""
    ax = [np.arange(lo[i], hi[i] + step * .5, step, dtype=np.float32) for i in range(3)]
    vol = grid(field, ax)
    v, f, n, _ = marching_cubes(vol, 0, spacing=(step,) * 3)
    return v + np.array(lo), f, n, vol


def facing(v, f, n, field):
    """Normals that point out of the solid, and triangles that agree with them"""
    n = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-6)
    k = rng.choice(len(v), 400)
    e = v[k] + n[k] * .03
    if np.mean(field(e[:, 0], e[:, 1], e[:, 2]) - field(v[k, 0], v[k, 1], v[k, 2])) < 0:
        n = -n
    g = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    if np.mean(np.sum(g * n[f[:, 0]], 1)) < 0:
        f = f[:, ::-1]
    return f, n


# ---------- the ice

SIDE = []  # icicles that hang on the rock beside the fall: x, top, how long, how thick
TUBES = []  # x, z, top, bottom, how thick at the top, at the bottom, what it is


def tubes():
    # organ pipes down the lower wall, from three broken steps
    for top, many, spread in [(LEDGE + .15, 30, 3.7), (144.2, 24, 4.0), (140.6, 22, 4.3)]:
        for i in range(many):
            x = CX - .2 + spread * (2 * (i + rng.random()) / many - 1)
            edge = 1 - abs(x - CX + .2) / (spread + .6)
            r = (.13 + .30 * rng.random() ** 1.6) * (.6 + .6 * edge)
            tall = (1.2 + 4.2 * rng.random()) * (.45 + .75 * edge)
            t = top - rng.random() * 1.5 - (1 - edge) * 1.7 - .5 * np.sin(x * 1.9 + top)
            TUBES.append((x, face(t) - .20 - .50 * edge * rng.random() - r * .4, t, t - tall, r, r * .25, 0))
    # thin falls of their own, beside the big one
    for x, top, many, spread in [(-5.6, 144.6, 13, .75), (-6.9, 143.0, 7, .4), (4.7, 146.2, 14, .8), (6.2, 143.6, 8, .45)]:
        for i in range(many):
            q = CX + x + spread * (2 * rng.random() - 1); t = top - rng.random() * 1.1 - abs(q - CX - x) * 1.2
            SIDE.append((q, t, .7 + rng.random() * 3.2, .07 + .13 * rng.random()))
    # the pillars before the hollow. There is a way in between x +0.8 and +1.95
    for x, r, z in [(-3.0, .30, -294.7), (-2.35, .46, -294.95), (-1.55, .38, -294.75), (-.75, .58, -295.05), (.02, .40, -294.85), (.50, .27, -294.75), (2.36, .36, -295.0), (2.85, .30, -294.7), (3.35, .24, -294.6)]:
        TUBES.append((CX + x, z, LIP + .5 - .11 * x * x, LEDGE - .4, r, r * 1.12, 1))
    # teeth between them, and over the way in, above his head
    for i in range(46):
        x = -3.3 + 6.9 * (i + rng.random()) / 46
        way = .55 < x < 2.2
        # low on one side of the way in and high on the other, so that it does not look like a door
        tall = (.9 + rng.random() * .7 + 2.3 * smooth(1.45, .75, x) + 1.1 * smooth(1.75, 2.1, x)) if way else (1.2 + rng.random() ** 1.5 * 3.4)
        r = .07 + .05 * tall * rng.random() + (.04 if not way else 0)
        u = LIP - .1 - rng.random() * .5 - .11 * x * x
        TUBES.append((CX + x, -294.55 - rng.random() * .75, u, u - .4 - tall, r, .012, 2))


def ice(x, y, z):
    x, y, z = np.broadcast_arrays(x, y, z)
    r = rock(x, y, z)
    sway = noise(x, y * .22, z, 1.3, 2) * .16
    ribs = 1 - np.abs(noise(x + sway, y * .10, 0 * x, .52, 1)) * 1.6 + .5 * noise(x + sway, y * .16, 0 * x, .23, 3)
    lumps = noise(x, y * .5, z, .8, 4) * .10 + noise(x, y * .6, z, .30, 5) * .045 + noise(x, y, z, .15, 6) * .014
    # the sheet frozen to the lower wall, thicker below each step, with a ragged edge
    side = np.abs(x - CX + .2 + .7 * noise(0 * x, y, 0 * x + 4, 3.4, 5)) / (3.9 + 1.0 * noise(0 * x + np.sign(x - CX) * 5, y, 0 * x, 1.7, 8) + .45 * noise(0 * x + np.sign(x - CX) * 5, y, 0 * x, .6, 2) + np.clip(FLOOR + 8 - y, -5, 9) * .17)
    low = smooth(1.05, .55, side) * smooth(-290.5, -296.6, z) * smooth(-303.6, -300.8, z)
    step = sum(np.exp(-((y - q) / .75) ** 2) for q in (LEDGE - .7, 143.6 + .8 * np.sin(x * 1.1), 140.0 - .7 * np.sin(x * .9 + 1)))
    thick = low * (.42 + .24 * ribs + .34 * step) - (1 - low) * .5
    d = r * .9 - np.where(y < LEDGE + .35, thick, -.5) - lumps * (low > .05)
    # what flowed down on to the pool: a cone, and steps of smooth lumps
    for px, pz, rx, ry, rz, py in [(-794.6, -301.2, 3.0, 2.5, 1.7, 135.6), (-793.0, -301.0, 2.1, 1.7, 1.6, 135.6), (-796.5, -301.0, 1.9, 1.3, 1.4, 135.6), (-794.1, -302.7, 2.9, .85, 2.0, 135.5), (-795.4, -304.0, 2.4, .42, 1.8, 135.5), (-792.2, -303.0, 1.9, .5, 1.5, 135.5)]:
        q = np.sqrt(((x - px) / rx) ** 2 + ((y - py) / ry) ** 2 + ((z - pz) / rz) ** 2)
        d = melt(d, (q - 1) * min(rx, ry, rz) * .9 - lumps * 1.7 - .05 * ribs, .5)
    # the frozen stream above, and the lip it goes over
    far, up = along(x + leaning(y), z)
    up = up + stepped(x, z)
    b = bed(up)
    run = y - b - .62 - .16 * noise(x, 0 * x, z, 1.5, 7) - .22 * smooth(.2, 1.5, far) - lumps * 1.3  # the stream, a little hollow in its middle
    run = np.maximum(np.maximum(run * .62, far - 3.4), b - 1.1 - y)
    run = np.maximum(run, -295.6 - z)
    d = melt(d, np.maximum(run, r - .5), .35)
    wall = smooth(4.4, .8, y - b + 1.6 * noise(x, 0 * x, z, 1.1, 2)) * smooth(b - 1.2, b - .6, y) * smooth(17, 13, up) * smooth(-296.2, -294.6, z) * smooth(3.6, 2.8, far)
    d = melt(d, np.where(wall > .01, r * .9 - wall * (.16 + .13 * ribs) + (1 - wall) * .25 - lumps * .7, 9), .2)
    lip = np.sqrt(((x - CX - .05) / 3.9) ** 2 + ((y - LIP - .12 + .11 * (x - CX) ** 2) / .62) ** 2 + ((z + 294.5) / 1.0) ** 2)
    d = melt(d, (lip - 1) * .6 - lumps * 2.4 - .16 * noise(x, y, z, 1.0, 8), .45)
    # where he climbs over the edge (ice_climb.gd) the columns froze together, with nothing deep between them
    q = np.sqrt(np.maximum(np.abs(x + 792.6) - .75, 0) ** 2 + (y - 146.45) ** 2 + (z + 298.30) ** 2)
    d = melt(d, q - .84 - lumps * .5 - .03 * ribs, .35)
    # it froze over the pocket at the side, too
    q = np.sqrt(((x + 796.8) / 1.35) ** 2 + ((y - 156.0) / .95) ** 2 + ((z + 291.7) / 1.2) ** 2)
    d = melt(d, (q - 1) * .85 - lumps * 1.8 - .05 * ribs, .5)
    # a wide foot where the pillars stand on the ledge
    for px, pz, rx, rz in [(-795.6, -295.0, 2.3, .85), (-794.2, -295.0, 1.0, .8), (-791.1, -294.8, .95, .7)]:
        q = np.sqrt(((x - px) / rx) ** 2 + ((y - LEDGE) / .42) ** 2 + ((z - pz) / rz) ** 2)
        d = melt(d, (q - 1) * .4 - lumps * .35, .3)
    # where the thin falls beside it have wetted the rock
    for px, top, w in [(-5.6, 144.4, .85), (-6.9, 142.8, .45), (4.7, 146.0, .95), (6.2, 143.4, .5)]:
        m = smooth(1.15, .3, np.abs(x - CX - px + .3 * noise(0 * x, y, 0 * x + px, 1.2, 4)) / (w * (1 + .10 * np.maximum(0, top - y)))) * smooth(top + .5, top - .5, y) * smooth(-304.5, -302.5, z)
        if m.max() > 0:
            d = melt(d, np.where(m > .01, r * .9 - m * (.14 + .13 * ribs) + (1 - m) * .3 - lumps * .7, 9), .12)
    lo = [x.min(), y.min(), z.min()]; hi = [x.max(), y.max(), z.max()]
    for tx, tz, top, end, r0, r1, kind in TUBES:
        if tx < lo[0] - 1.2 or tx > hi[0] + 1.2 or top + .6 < lo[1] or end - .3 > hi[1]:
            continue
        t = (top - y) / (top - end)
        wob = noise(0 * x + tx * 3, y, 0 * x, 1.1, 2) * .07, noise(0 * x + tx * 3, y, 0 * x + 9, 1.1, 5) * .07
        c = np.hypot(x - tx - wob[0], z - tz - wob[1])
        tt = np.clip(t, 0, 1)
        if kind == 1:
            rad = r0 * (1 + .55 * np.exp(-tt * 5) + .75 * np.exp(-(1 - tt) * 6.5) + .16 * noise(0 * x + tx, y, 0 * x, .9, 7)) * (1 - .12 * np.sin(np.pi * tt))
            e = c - rad - lumps * 1.1 - .05 * noise(x, y * .08, z, .26, 8)
            k = .28
        else:
            rad = r0 + (r1 - r0) * tt ** (1.3 if kind == 2 else 1.0)
            e = c - rad * (1 + .10 * noise(0 * x + tx, y, 0 * x, .33, 7)) - lumps * (.8 if kind == 0 else .3)
            k = .16 if kind == 0 else .11
        e = np.maximum(e, np.maximum(-t, t - 1) * (top - end))
        near = e < d + k
        d = np.where(near, melt(d, e, k), d)
    return d.astype(np.float32)


# ---------- light that is baked in: how open each place is, and how thick the ice is behind it

def openness(v, n, solid, reach=7.):
    step = .3
    lo = v.min(0) - reach
    ax = [np.arange(lo[i], v[:, i].max() + reach, step, dtype=np.float32) for i in range(3)]
    occ = grid(solid, ax) < 0
    k = np.arange(40) + .5; a = np.pi * (1 + 5 ** .5) * k; c = 1 - 2 * k / 40
    dirs = np.stack([np.cos(a) * np.sqrt(1 - c * c), c, np.sin(a) * np.sqrt(1 - c * c)], 1)
    seen, total = np.zeros(len(v)), np.zeros(len(v))
    for w in dirs:
        cos = np.maximum(n[:, 0] * w[0] + n[:, 1] * w[1] + n[:, 2] * w[2], 0) * (1.35 if w[1] > 0 else .65)
        free = np.ones(len(v), bool)
        for t in np.concatenate([np.arange(.45, 2, .3), np.arange(2, reach, .6)]):
            q = ((v + n * .12 + w * t - lo) / step + .5).astype(int)
            free &= ~occ[q[:, 0], q[:, 1], q[:, 2]]
        seen += cos * free; total += cos
    return seen / np.maximum(total, 1e-6)


def save(name, v, f, n, c):
    p = v - ORIGIN
    m = trimesh.Trimesh(p, f, vertex_normals=n, vertex_colors=(np.clip(c, 0, 1) * 255).astype(np.uint8), process=False)
    os.makedirs('assets/models/icefall', exist_ok=True)
    m.export('assets/models/icefall/%s.glb' % name, include_normals=True)
    print(name, len(v), 'points', len(f), 'triangles', v.min(0).round(1), v.max(0).round(1))


def depth_of(v):
    """1 in the daylight, and down to nothing far inside the cleft"""
    far, up = along(v[:, 0] + leaning(v[:, 1]), v[:, 2])
    under = land(v[:, 0], v[:, 2]) - v[:, 1]
    return 1 - smooth(6, 14.5, up) * smooth(1, 5, under) * (v[:, 1] > LIP - 1.5) * (far < 4)


def cones(v, n):
    """Thin icicles, too fine for the solid shape, under whatever hangs over"""
    out_v, out_f, out_n = [], [], []
    under = np.where((n[:, 1] < -.55) & (v[:, 2] < -293.6) & (v[:, 1] > 139) & (v[:, 1] < 163))[0]
    many, at = 0, []
    for k in rng.permutation(under):
        p = v[k]
        if any(np.hypot(*(p - q)[[0, 2]]) < .07 and abs(p[1] - q[1]) < 1 for q in at[-400:]):
            continue
        way = -793.45 < p[0] < -791.6 and LEDGE + .5 < p[1] and p[2] < -293
        tall = min(.10 + .75 * rng.random() ** 2.4, p[1] - LEDGE - 2.15 if way else 9)
        if tall < .06:
            continue
        at.append(p); r = .012 + tall * .036; rings = 9; sides = 7; base = many * rings * sides
        bend = (rng.random(2) - .5) * .05 * tall
        for i in range(rings):
            t = i / (rings - 1); rr = r * (1 - t) ** .75 * (1 + .14 * np.sin(t * tall * 60 + k)) + .0008
            a = np.arange(sides) * 2 * np.pi / sides
            out_v.append(np.stack([p[0] + np.cos(a) * rr + bend[0] * t * t, np.full(sides, p[1] + .05 - (tall + .05) * t), p[2] + np.sin(a) * rr + bend[1] * t * t], 1))
            out_n.append(np.stack([np.cos(a), np.full(sides, -.05), np.sin(a)], 1))
        for i in range(rings - 1):
            for s in range(sides):
                a, b = base + i * sides + s, base + i * sides + (s + 1) % sides
                out_f += [[a, b, a + sides], [b, b + sides, a + sides]]
        many += 1
        if many == 520:
            break
    return np.concatenate(out_v), np.array(out_f), np.concatenate(out_n)


def hang():
    """Finds where the rock beside the fall is, and hangs the icicles there"""
    zz = np.arange(-309, -286, .05)
    # and along both walls of the cleft
    for i in range(54):
        up = .8 + 9.5 * rng.random(); over = 2.0 + 3.6 * rng.random(); hand = 1 if i % 2 else -1
        k = 0; left = up
        while left > np.linalg.norm(CLEFT[k + 1] - CLEFT[k]):
            left -= np.linalg.norm(CLEFT[k + 1] - CLEFT[k]); k += 1
        w = (CLEFT[k + 1] - CLEFT[k]) / np.linalg.norm(CLEFT[k + 1] - CLEFT[k]); p = CLEFT[k] + w * left; out = np.array([-w[1], w[0]]) * hand
        y = float(bed(up) + over); t = np.arange(-.4, 3.8, .04)
        x = p[0] + out[0] * t - float(leaning(np.array([y]))[0]); q = rock(x, np.float64(y), p[1] + out[1] * t) < 0
        if not q[12:].any() or q[8]:
            continue
        at_ = t[12 + np.argmax(q[12:])] - .06
        TUBES.append((p[0] + out[0] * at_ - float(leaning(np.array([y]))[0]), p[1] + out[1] * at_, y + .25, y + .25 - min(over + .2, .6 + 2.6 * rng.random() ** 1.5), .06 + .13 * rng.random(), .012, 2))
    for x, t, tall, r in SIDE:
        q = rock(np.float64(x), np.float64(t), zz) < 0
        z = zz[np.argmax(q)]
        TUBES.append((x, z - r * .5, t, t - tall, r, .012, 2))


tubes()
hang()


def make_ice():
    v, f, n, _ = mesh(ice, (-803.4, 135.0, -307.2), (-785.8, 157.0, -290.4), .075)
    f, n = facing(v, f, n, ice)
    v2, f2, n2, _ = mesh(ice, (-807.5, 156.86, -297.), (-788., 167.5, -277.6), .09)
    f2, n2 = facing(v2, f2, n2, ice)
    f = np.concatenate([f, f2 + len(v)]); v = np.concatenate([v, v2]); n = np.concatenate([n, n2])
    # nothing that lies inside the rock is kept
    d = at(rock, v)
    keep = (d > -.12)[f].any(1); f = f[keep]
    used = np.unique(f); to = np.zeros(len(v), int); to[used] = np.arange(len(used)); v, n, f = v[used], n[used], to[f]
    # loose crumbs are not kept either
    whole = trimesh.Trimesh(v, f, process=False)
    lab = trimesh.graph.connected_component_labels(whole.face_adjacency, node_count=len(f))
    f = f[np.bincount(lab)[lab] > 700]
    used = np.unique(f); to = np.zeros(len(v), int); to[used] = np.arange(len(used)); v, n, f = v[used], n[used], to[f]
    iv, jf, jn = cones(v, n)
    f = np.concatenate([f, jf + len(v)]); thick = np.zeros(len(v))
    for t in (.08, .16, .28, .45, .7, 1.0):
        q = v - n * t
        thick += (at(ice, q) < 0) / 6
    thick = np.concatenate([thick, np.full(len(iv), .1)]); v = np.concatenate([v, iv]); n = np.concatenate([n, jn])
    save('ice', v, f, n, np.stack([openness(v, n, both), thick, depth_of(v) ** 1.6, np.ones(len(v))], 1))


def make_rock():
    ys = LAND[3:19, 5:19]
    v, f, n, vol = mesh(rock, (X0, float(ys.min()) - 2, Z0), (X1, float(ys.max()) + 2, Z1), .2)
    f, n = facing(v, f, n, rock)
    # the closed ends of the box are not kept, and at its edges it is lit like the valley beside it
    e = 1e-3
    mid = v[f].mean(1)
    f = f[(mid[:, 1] > ys.min() - 1.9)]
    old = lambda x, z: land(x, z)
    gx = np.gradient(LAND, 4, axis=1); gz = np.gradient(LAND, 4, axis=0)
    c = [(v[:, 2] - LZ) / 4, (v[:, 0] - LX) / 4]
    s = np.stack([-map_coordinates(gx, c, order=1), np.ones(len(v)), -map_coordinates(gz, c, order=1)], 1); s /= np.linalg.norm(s, axis=1, keepdims=True)
    cut = smooth(.02, .5, np.abs(v[:, 1] - land(v[:, 0], v[:, 2])))
    n = n * cut[:, None] + s * (1 - cut[:, None]); n /= np.linalg.norm(n, axis=1, keepdims=True)
    o = openness(v, n, both)
    inside = smooth(-297.2, -295.8, v[:, 2]) * (v[:, 1] < land(v[:, 0], v[:, 2]) - .6) * (v[:, 1] > LEDGE - .6) * (np.abs(v[:, 0] - CX) < 5)
    dark = depth_of(v)
    inside = np.maximum(inside, (smooth(.6, 2.2, land(v[:, 0], v[:, 2]) - v[:, 1]) * (v[:, 1] > LIP - 1) * (along(v[:, 0] + leaning(v[:, 1]), v[:, 2])[0] < 4)))
    save('rock', v, f, n, np.stack([(1 - (1 - o) * .75 * cut) * dark ** 1.6, np.ones(len(v)), np.ones(len(v)), 1 - inside], 1))
    # the height of its top, for feet, tracks and plants
    gx, gz = np.arange(X0, X1 + .1, .25), np.arange(Z0, Z1 + .1, .25)
    q = np.stack(np.meshgrid(gx, gz), -1).reshape(-1, 2); old = land(q[:, 0], q[:, 1])
    up = np.arange(3., -24, -.15)
    f = at(rock, np.stack([np.repeat(q[:, 0], len(up)), (old[:, None] + up).ravel(), np.repeat(q[:, 1], len(up))], 1)).reshape(len(q), -1)
    k = np.maximum(np.argmax(f < 0, 1), 1); n_ = np.arange(len(q))
    a, b = f[n_, k - 1], f[n_, k]
    top = (old + up[k - 1] - .15 * a / (a - b)).reshape(len(gz), len(gx)).astype(np.float32)
    top.tofile('assets/made/icefall.bin')


if __name__ == '__main__':
    POOL = get_context('fork').Pool(5)
    if sys.argv[2] == 'ice':
        make_ice()
    else:
        make_rock()
    POOL.close()
