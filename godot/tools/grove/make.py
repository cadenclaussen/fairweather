"""Shapes the poisoned pool of the dead grove out of the real ground (scripts/grove.gd).
   python tools/grove/make.py [picture.png]     from godot/, with numpy, scipy (and pillow for the picture)
Reads land.json (the valley's ground there, bare and with snow, every 4 m), writes assets/made/grove.bin.
The valley already has a hollow there without a way out. Water from below the mine seeps out of the slope in the west, runs down
to it in a thin line and stays: it is so full of salts that it does not freeze, and it leaves a pale crust as it dries."""
import json, struct, sys, os, zlib
import numpy as np
from scipy import ndimage as nd

HERE = os.path.dirname(os.path.abspath(__file__))
X0, Z0, X1, Z1, STEP = -628, -628, -580, -588, 0.1
LEVEL = 84.46
# round pieces that make up the pool: x, z, how far round
LOBES = [(-595.4, -606.6, 5.2), (-597.6, -611.8, 4.0), (-593.0, -602.4, 3.0), (-599.8, -607.6, 2.6), (-592.4, -609.6, 2.8)]
SEEP = [(-619.6, -614.2), (-617.2, -613.2), (-614.6, -613.7), (-612.2, -612.2), (-609.8, -611.9), (-607.4, -610.3), (-605.2, -610.0), (-603.2, -608.9), (-601.4, -608.6)]

nx, nz = round((X1 - X0) / STEP) + 1, round((Z1 - Z0) / STEP) + 1
x, z = np.meshgrid(X0 + np.arange(nx) * STEP, Z0 + np.arange(nz) * STEP)

def noise(size, seed, octaves=3):
    out, amp, tot = 0, 1, 0
    r = np.random.default_rng(seed)
    for _ in range(octaves):
        g = r.standard_normal((int((Z1 - Z0) / size) + 6, int((X1 - X0) / size) + 6))
        out = out + amp * nd.map_coordinates(g, [(z - Z0) / size + 2, (x - X0) / size + 2], order=3)
        tot += amp * amp
        amp *= 0.5
        size /= 2
    return out / np.sqrt(tot) / 1.1

def triangles(rows):
    """The valley as it is drawn: two flat triangles in each square of 4 m"""
    g = np.array(rows)
    u, v = (x + 636) / 4, (z + 636) / 4
    i, j = np.minimum(u.astype(int), g.shape[1] - 2), np.minimum(v.astype(int), g.shape[0] - 2)
    fx, fz = u - i, v - j
    a, b, c, d = g[j, i], g[j, i + 1], g[j + 1, i], g[j + 1, i + 1]
    return np.where(fx + fz < 1, a + (b - a) * fx + (c - a) * fz, d + (c - d) * (1 - fx) + (b - d) * (1 - fz))

def step(a, b, t):
    t = np.clip((t - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)

land = json.load(open(HERE + "/land.json"))
frame = np.minimum(np.minimum(x - X0, X1 - x), np.minimum(z - Z0, Z1 - z))
flat = triangles(land["snow"])
# away from the border the flat triangles are rounded off
snow = flat + (nd.gaussian_filter(flat, 13) + 0.035 * noise(3.0, 21) - flat) * step(0.6, 5.0, frame)
soil = nd.gaussian_filter(triangles(land["soil"]), 13) + 0.05 * noise(1.6, 1) + 0.02 * noise(0.5, 2)
big, wob1, wob2 = noise(4.5, 4, 2), noise(1.7, 5, 2), noise(0.55, 6, 2)

# the water's edge: the pieces melted together
k = 0.9
f = -np.log(sum(np.exp(-(np.hypot(x - a, z - b) - r) / k) for a, b, r in LOBES)) * k
f = f + 0.42 * big + 0.24 * wob1 + 0.05 * wob2
inside = nd.binary_fill_holes(f < 0)
lab, n = nd.label(inside)
inside = lab == np.argmax(np.bincount(lab.ravel())[1:]) + 1
d = np.where(inside, -nd.distance_transform_edt(inside), nd.distance_transform_edt(~inside)) * STEP
d = nd.gaussian_filter(d, 1.5)

# the seep
P = np.array(SEEP)
Q = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]])  # a smooth line through them
P = np.array([0.5 * (2 * Q[i] + (Q[i + 1] - Q[i - 1]) * s + (2 * Q[i - 1] - 5 * Q[i] + 4 * Q[i + 1] - Q[i + 2]) * s * s + (3 * Q[i] - Q[i - 1] - 3 * Q[i + 1] + Q[i + 2]) * s ** 3)
              for i in range(1, len(Q) - 2) for s in np.arange(6) / 6] + [P[-1]])
best, along = np.full_like(x, 99.0), np.zeros_like(x)
for i in range(len(P) - 1):
    a, b = P[i], P[i + 1]
    t = np.clip(((x - a[0]) * (b - a)[0] + (z - a[1]) * (b - a)[1]) / np.dot(b - a, b - a), 0, 1)
    e = np.hypot(x - a[0] - t * (b - a)[0], z - a[1] - t * (b - a)[1])
    along = np.where(e < best, (i + t) / (len(P) - 1), along)
    best = np.minimum(best, e)
run = best - 0.15 - 0.10 * step(0.2, 1.0, along) - 0.06 * wob1 - 0.03 * wob2

# the snow has gone where the salt is
near = np.minimum(d, run * 2.2 + 0.62)
melt = 1 - step(1.05, 1.90, near + 0.45 * noise(2.4, 8) + 0.10 * wob2)
ground = snow + (soil - snow) * melt
# round the pool the ground is a flat pan of crust, with a low edge for every summer it dried a little
t = np.maximum(d, 0)
pan = LEVEL + 0.035 + 0.075 * t + 0.03 * wob1 * step(0.1, 0.8, t)
rings = 0.022 * (np.abs(((t + 0.12 * wob1) / 0.30) % 1.0 - 0.5) * 2) ** 3 * step(0.05, 0.2, t)
bank = np.maximum(t - 1.7 - 0.5 * wob1, 0)
h = np.minimum(ground, pan + rings + bank * 0.75 + 40 * step(3.0, 7.0, d))
low = step(3.2, 1.6, d)
h = np.maximum(h, (LEVEL + 0.03 + 0.04 * t) * low + h * (1 - low))
# the seep has built itself a low bed of crust with small steps in it
bed = nd.gaussian_filter(soil, 4)
stair = bed / 0.16 + 0.5 * wob1
bed = bed + ((np.floor(stair) + step(0.6, 1.0, stair - np.floor(stair))) - stair) * 0.16 * 0.55
crusty = step(0.75, 0.12, run + 0.10 * wob1) * step(0.0, 0.4, d)
h = h + (np.minimum(bed + 0.05, h + 0.02) - h) * crusty
chan = step(0.05, -0.10, run) * step(-0.1, 0.3, d)
h = h - 0.07 * chan
# under water: a shelf of crust, then it falls away. Lumps of salt stand on the shelf
u = np.maximum(-d, 0)
lumps = 0.055 * np.clip(noise(0.42, 13, 2) - 0.25, 0, 1.4) * step(0.05, 0.3, u) * step(1.5, 0.7, u)
under = LEVEL + 0.03 - 0.16 * step(0, 0.55, u) - 0.22 * step(0.4, 1.8, u + 0.30 * wob1) - 1.6 * step(0.9, 5.4, u + 0.45 * wob1) + lumps
h = np.where(inside, np.minimum(under, h), h)
h = flat + (h - flat) * step(0.0, 1.2, frame)
melt = melt * step(0.3, 1.2, frame)
snowy = 1 - melt

wd = np.minimum(d, np.where(d > 0, run, 9))
stand = np.where((run < d) & (d > 0), h, LEVEL)
crust = np.maximum(step(1.75, 0.75, d + 0.35 * noise(1.1, 9)), step(0.55, 0.15, run + 0.1 * wob1))
film = step(0.02, -0.08, run) * step(-0.35, 0.05, d)

ao = np.ones_like(h)
for sg, much in ((3, 1.2), (8, 0.7), (20, 0.3)):
    ao *= 1 - np.clip((nd.gaussian_filter(h, sg) - h) * much, 0, 0.40)
ao = 1 + (ao - 1) * np.maximum(melt, 0.3)
g = np.array(land["snow"])  # at the border the slope is the one the valley is shaded with, so that no edge shows
gv, gu = np.gradient(g, 4.0)
at = [(z + 636) / 4, (x + 636) / 4]
w = step(0.4, 3.5, frame)
gz, gx = np.gradient(h, STEP)
gx = nd.map_coordinates(gu, at, order=1) * (1 - w) + gx * w
gz = nd.map_coordinates(gv, at, order=1) * (1 - w) + gz * w
N = np.stack([-gx, np.ones_like(h), -gz], -1)
N /= np.linalg.norm(N, axis=-1, keepdims=True)

out = open(HERE + "/../../assets/made/grove.bin", "wb")
def put(a, kind="<f4"):
    raw = np.asarray(a, kind).tobytes()
    b = zlib.compress(raw, 9)
    out.write(struct.pack("<ii", len(raw), len(b)))
    out.write(b)
def quads(keep):
    j, i = np.nonzero(keep)
    k = j * nx + i
    return np.stack([k, k + 1, k + nx, k + 1, k + nx + 1, k + nx], -1).ravel()
def cells(q):
    return q[:-1, :-1] | q[1:, :-1] | q[:-1, 1:] | q[1:, 1:]
put(h)
put(np.stack([x, h, z], -1))
put(N)
put(np.stack([ao, snowy, np.ones_like(h), np.ones_like(h)], -1))
put(np.stack([np.clip(wd, -9, 9), stand], -1))
put(np.stack([crust, film], -1))
put(quads(np.ones((nz - 1, nx - 1), bool)), "<i4")
# the water: the pool (COLOR.r 0), and the seep (1), which runs the way of UV
for wet, y, live in ((d < 0.12, np.full_like(h, LEVEL), 0.0), ((run < 0.06) & (d > -0.12), h + 0.030 + 0.02 * chan, 1.0)):
    used, tri = np.unique(quads(cells(wet)), return_inverse=True)
    i = np.minimum((along * (len(P) - 1)).astype(int), len(P) - 2)
    way = (P[1:] - P[:-1])[i]
    way = way / np.linalg.norm(way, axis=-1, keepdims=True) * live
    put(np.stack([x.ravel()[used], y.ravel()[used], z.ravel()[used]], -1))
    put((N * live + np.array([0, 1, 0]) * (1 - live)).reshape(-1, 3)[used])
    put(way.reshape(-1, 2)[used])
    put(np.stack([np.full(len(used), live), step(0.06, -0.10, run).ravel()[used], np.clip(-d / 4, 0, 1).ravel()[used], np.ones(len(used))], -1))
    put(tri, "<i4")
# what he walks on: short ramps up onto the snow, and a wall he does not see round the water: he does not step into that
gy, gx = np.mgrid[-7:8, -7:8] * STEP
cone = -0.72 * np.hypot(gx, gy)
ramp = np.minimum(nd.grey_dilation(h, structure=cone, footprint=cone > -0.51) - h, 0.5) * step(0.0, 0.1, d) * step(0.2, 1.0, frame)
put(np.where(d < -0.12, LEVEL + 1.6, h + ramp))
out.close()
print("pool", round(inside.sum() * STEP * STEP), "m2, deepest", round(LEVEL - h.min(), 2), "x", x[inside].min(), x[inside].max(), "z", z[inside].min(), z[inside].max(), "ramp", ramp.max())
if len(sys.argv) > 1:
    from PIL import Image
    L = np.array([0.5, 0.7, 0.35]); L = L / np.linalg.norm(L)
    sh = np.clip(N @ L, 0, 1)[..., None] * ao[..., None]
    col = np.where(melt[..., None] < .5, [.9, .93, 1], np.where(crust[..., None] > .5, [.8, .82, .78], [.3, .27, .2]))
    im = col * (0.3 + 0.8 * sh)
    im = np.where(inside[..., None], im * np.exp(-np.maximum(LEVEL - h, 0)[..., None] * [6, .9, .4]), im)
    im = np.where((film > .3)[..., None], [.2, .6, .8], im)
    Image.fromarray((np.clip(im, 0, 1) * 255).astype("uint8")).resize((nx * 3, nz * 3)).save(sys.argv[1])
