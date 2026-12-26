"""Sculpts the terraces of the hot spring out of the real hillside (scripts/spring.gd).
   python tools/spring/make.py [picture.png]     from godot/, with numpy, scipy (and pillow for the picture)
Reads land.json (the valley's ground there, bare and with snow, every 4 m), writes assets/made/spring.bin.
Each pool is a basin with a rim of pale stone. The rim's outside falls away steeply, as stone left behind by the water does,
and higher pools stand on top of lower ones. Water leaves a pool in the direction of the pools below it."""
import json, struct, sys, os, zlib
import numpy as np
from scipy import ndimage as nd

HERE = os.path.dirname(os.path.abspath(__file__))
X0, Z0, X1, Z1, STEP = -704, -404, -656, -368, 0.1
# x, z, half its size down the slope and along it, how high the water stands, how deep
POOLS = [
    (-672.6, -386.8, 5.0, 4.3, 69.92, 1.15),
    (-679.6, -390.6, 2.5, 3.7, 70.62, 0.95),
    (-679.4, -383.2, 2.0, 3.1, 71.00, 0.75),
    (-675.9, -393.9, 1.1, 1.6, 70.30, 0.40),
    (-675.6, -379.9, 1.2, 1.5, 70.42, 0.40),
    (-682.9, -387.1, 1.9, 2.7, 71.85, 0.80),
    (-683.6, -392.6, 1.6, 2.6, 72.15, 0.70),
    (-683.1, -381.4, 1.5, 2.3, 72.55, 0.55),
    (-686.2, -389.4, 1.7, 3.1, 73.30, 0.80),
    (-686.4, -383.9, 1.6, 2.6, 73.85, 0.65),
    (-687.4, -394.0, 1.2, 1.7, 74.15, 0.45),
    (-689.5, -386.6, 1.6, 2.9, 75.20, 0.75),
    (-689.9, -391.4, 1.5, 2.2, 75.62, 0.60),
    (-692.6, -388.9, 1.5, 2.5, 77.05, 0.65),
    (-692.7, -384.4, 1.2, 1.9, 77.50, 0.50),
    (-695.3, -387.1, 1.4, 2.3, 78.75, 0.80)]
RUN = [(-668.3, -383.9), (-667.3, -382.2), (-666.6, -380.4), (-665.8, -378.8), (-665.0, -377.3)]  # the stream that leaves the big pool
FALLS = 0.42
SOURCE = (-697.35, -387.2)
SPOUT = 79.75

rng = np.random.default_rng(3)
nx, nz = round((X1 - X0) / STEP) + 1, round((Z1 - Z0) / STEP) + 1
x, z = np.meshgrid(X0 + np.arange(nx) * STEP, Z0 + np.arange(nz) * STEP)

def noise(size, seed, octaves=3):
    """Smooth noise about -1 to 1, with lumps `size` metres wide"""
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
    u, v = (x + 712) / 4, (z + 412) / 4
    i, j = np.minimum(u.astype(int), g.shape[1] - 2), np.minimum(v.astype(int), g.shape[0] - 2)
    fx, fz = u - i, v - j
    a, b, c, d = g[j, i], g[j, i + 1], g[j + 1, i], g[j + 1, i + 1]
    return np.where(fx + fz < 1, a + (b - a) * fx + (c - a) * fz, d + (c - d) * (1 - fx) + (b - d) * (1 - fz))

def step(a, b, t):
    t = np.clip((t - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)

def smax(a, b, k):
    h = np.clip(0.5 + 0.5 * (a - b) / k, 0, 1)
    return b + (a - b) * h + k * h * (1 - h)

land = json.load(open(HERE + "/land.json"))
snow, soil = triangles(land["snow"]), triangles(land["soil"])
soil_s = nd.gaussian_filter(soil, 12) + 0.05 * noise(1.6, 1) + 0.02 * noise(0.5, 2)

wob1, wob2 = noise(1.7, 5, 2), noise(0.6, 6, 2)
D, TH, FLOW, S_ = [], [], [], []
for n, (px, pz, a, b, level, deep) in enumerate(POOLS):
    dx, dz = x - px, z - pz
    th = np.arctan2(dz, dx)
    r = np.random.default_rng(40 + n)
    p = r.uniform(0, 6.28, 4)
    # round lobes, as rims of stone grow: each spill builds its own bow
    k = max(4, round((a + b) * 1.15))
    edge = 1 + 0.10 * np.cos(2 * th + p[0]) + 0.07 * np.cos(3 * th + p[1]) + 0.085 * (np.abs(np.sin(k * th / 2 + p[2] + 0.5 * np.sin(th + p[3]))) - 0.6)
    far = np.hypot(dx / a, dz / b)
    edge = 1 + (edge - 1) * step(0.25, 0.85, far)  # the bows belong to the rim: the middle is smooth
    f = far - edge + 0.05 * wob1 / min(a, b) + 0.02 * wob2 / min(a, b)
    gz, gx = np.gradient(f, STEP)
    d = f / np.maximum(np.hypot(gx, gz), 0.12)
    D.append(np.clip(d, -min(a, b), 9))
    TH.append(th)
    # where it spills: towards the nearest pools below it
    below = sorted((np.hypot(q[0] - px, q[1] - pz), q) for q in POOLS if q[4] < level - 0.15 and np.hypot(q[0] - px, q[1] - pz) < 7.4)[:3]
    flow = np.zeros_like(x)
    for m, (_, q) in enumerate(below):
        to = np.arctan2(q[1] - pz, q[0] - px) + r.uniform(-0.15, 0.15)
        off = np.abs(np.angle(np.exp(1j * (th - to)))) * np.hypot(dx, dz)
        wide = r.uniform(0.45, 0.8) * (1.25 if m == 0 else 0.7) * min(1.4, 0.6 + 0.25 * b)
        flow = np.maximum(flow, step(wide * 1.3, wide * 0.55, off + 0.12 * wob2))
    if n == 0:
        flow = step(0.6, 0.25, np.hypot(x - RUN[0][0], z - RUN[0][1]))
    FLOW.append(flow)

# the stream
best, along = np.full_like(x, 99.0), np.zeros_like(x)
for i in range(len(RUN) - 1):
    a, b = np.array(RUN[i]), np.array(RUN[i + 1])
    t = np.clip(((x - a[0]) * (b - a)[0] + (z - a[1]) * (b - a)[1]) / np.dot(b - a, b - a), 0, 1)
    d = np.hypot(x - a[0] - t * (b - a)[0], z - a[1] - t * (b - a)[1])
    along = np.where(d < best, (i + t) / (len(RUN) - 1), along)
    best = np.minimum(best, d)
run = best - 0.30 - 0.07 * wob2 - 0.10 * step(0.15, 0, along)
run_level = POOLS[0][4] - FALLS * step(0, 1, along)

near = np.min([d for d in D] + [run + 1.0], axis=0)
s = np.hypot(x - SOURCE[0], z - SOURCE[1])
near = np.minimum(near, s - 0.7)
melt = 1 - step(1.75, 2.55, near + 0.42 * noise(2.2, 8) + 0.08 * wob2)
melt = np.maximum(melt, nd.gaussian_filter(nd.binary_erosion(nd.binary_fill_holes(nd.binary_closing(np.pad(near < 1.5, 30), iterations=18)), iterations=2)[30:-30, 30:-30] * 1.0, 2))
melt = np.maximum(melt, step(3.6, 2.6, s + 0.3 * wob1))
ground = snow + (soil_s - snow) * melt

# the bank is cut back above each pool, and lies on its rim below
cut = ground.copy()
for d, (px, pz, a, b, level, deep) in zip(D, POOLS):
    cut = np.minimum(cut, level + 0.09 + 0.10 * np.maximum(d, 0) + np.maximum(d - (1.0 + 0.45 * wob1 if level < 70 else 0.35 + 0.12 * wob1), 0) * (1.3 + 0.4 * wob1) + 40 * step(2.6, 4.6, d))
melt = np.maximum(melt, step(0.02, 0.30, nd.gaussian_filter(nd.maximum_filter(ground - cut, 5), 3)))  # no snow hangs on the cut
SURF = np.minimum(cut, snow + (soil_s - snow) * melt)
owner = np.full(x.shape, -1)
stone = step(1.45, 0.75, near + 0.30 * noise(1.1, 9))
stone = np.maximum(stone, nd.gaussian_filter(nd.binary_fill_holes(nd.binary_closing(np.pad(near < 0.5, 30), iterations=16))[30:-30, 30:-30] * 1.0, 2))
flute = noise(0.33, 11, 2)
CONE = []
for n, (d, fl, (px, pz, a, b, level, deep)) in enumerate(zip(D, FLOW, POOLS)):
    lip = level + 0.075 + 0.025 * wob1 - 0.105 * fl
    out = np.maximum(d - 0.13, 0)
    bulge = 0.10 * np.sin(np.clip(out / 0.55, 0, 1) * np.pi)  # stone hangs over in soft folds
    cone = lip - 2.6 * out - 1.2 * np.minimum(out, 0.12) + bulge + 0.05 * flute * step(0, 0.35, out)
    CONE.append(np.where(d < 2.6, cone, -99))
inside = np.full(x.shape, -1)
for n in np.argsort([p[4] for p in POOLS]):
    inside = np.where(D[n] < 0, n, inside)
order = np.argsort([p[4] for p in POOLS])
for n in order:
    c = CONE[n]
    owner = np.where(c > SURF, n, owner)
    SURF = np.where(c > -90, smax(SURF, c, 0.06), SURF)
# small steps in the stone between the pools, each with a lip that holds a little water
tread = 0.17
u = SURF / tread + 1.1 * noise(1.0, 14, 2) + 0.35 * flute
fr = u - np.floor(u)
stair = (np.floor(u) + step(0.62, 1.0, fr) + 0.10 * np.exp(-((fr - 0.0) / 0.10) ** 2) - u) * tread
SURF = SURF + stair * stone * 0.62 * step(0.10, 0.4, near)
# the basins
depth_full = np.zeros_like(x)
h = SURF.copy()
level_at = np.full(x.shape, -99.0)
for n in order:
    d, (px, pz, a, b, level, deep) = D[n], POOLS[n]
    here = inside == n
    t = np.maximum(-d, 0)
    # never steeper than he can walk up: he must get out again (scripts/spring_check.gd)
    wide = min(a, b) * 0.85
    deep = min(deep, 0.18 + (wide - 0.38) * 0.50)
    basin = level + 0.07 - 0.105 * FLOW[n] * step(0.3, 0, t) - (0.07 + 0.18) * step(0.0, 0.42, t) - (deep - 0.18) * step(0.38, wide, t)
    if n < 3:  # a bench to sit on runs round the back of the big ones
        seat = step(-0.2, -0.75, np.cos(TH[n])) * step(0.25, 0.4, t) * step(1.25, 0.95, t)
        basin = np.maximum(basin, basin + (level - 0.46 - basin) * seat)
    basin = basin + 0.022 * wob2 * step(0.2, 0.6, t)
    top = np.full(x.shape, -99.0)
    for m in order:
        if POOLS[m][4] > level:
            top = np.maximum(top, CONE[m])
    h = np.where(here, np.where(top > -90, smax(basin, top, 0.08), basin), h)
    level_at = np.where(here, level, level_at)
# and nowhere under water steeper than 40 degrees, up to the rim
gy, gx = np.mgrid[-14:15, -14:15] * STEP
slope = -0.84 * np.hypot(gx, gy)
for n, (px, pz, a, b, level, deep) in enumerate(POOLS):
    j0, j1 = int((pz - Z0 - b - 2) / STEP), int((pz - Z0 + b + 2) / STEP)
    i0, i1 = int((px - X0 - a - 2) / STEP), int((px - X0 + a + 2) / STEP)
    cut = np.s_[j0:j1, i0:i1]
    rim = np.where(D[n][cut] < 0.3, np.minimum(h[cut], level + 0.06), -99.0)
    raised = nd.grey_dilation(rim, structure=slope, footprint=slope > -1.18)
    h[cut] = np.where((inside[cut] == n) & (D[n][cut] < 0), np.maximum(h[cut], raised), h[cut])
# the stream's bed, and the place where it goes into the ground
bed = run_level + 0.04 + 0.35 * np.maximum(run, 0) - 0.17 * step(0, 0.2, -run)
k = step(0.05, 0.8, run)
h = np.where((run < 0.8) & (D[0] > 0.0), bed + (h - bed) * k, h)
end = np.hypot(x - RUN[-1][0], z - RUN[-1][1])
h = np.minimum(h, (run_level - 0.6) + (h - run_level + 0.6) * step(0.15, 0.6, end))
# the cleft at the top
cx, cz = x - SOURCE[0], z - SOURCE[1]
cleft = step(0.42, 0.16, np.abs(cz) + np.maximum(0, -cx - 0.8)) * (cx < 2.4)
h = np.where(cx > 0, h + (np.minimum(h, SPOUT - 0.05 - 0.42 * np.maximum(cx, 0)) - h) * cleft * (D[15] > 0.05), h + (np.minimum(h, SPOUT - 0.05) - h) * cleft)
frame = np.minimum(np.minimum(x - X0, X1 - x), np.minimum(z - Z0, Z1 - z))
h = snow + (h - snow) * step(0.0, 1.0, frame)

# how far each place is from water, and how high that water stands
wd = np.min(D + [np.where(D[0] > 0, run, 9)], axis=0)
who = np.argmin(D + [np.where(D[0] > 0, run, 9)], axis=0)
stand = np.where(who < len(POOLS), np.array([p[4] for p in POOLS] + [0])[who], run_level)
stand = np.where(inside >= 0, level_at, stand)
# where water runs over the stone
film = np.zeros_like(x)
drop = np.zeros_like(x)
side = np.zeros_like(x)
for n in order:
    if n == 0: continue
    mine = (owner == n) & (D[n] > -0.12) | (inside == n) & (D[n] > -0.12)
    f = FLOW[n] * step(2.6, 2.0, D[n]) * mine
    film = np.where(f > 0.02, f, film)
    drop = np.where(f > 0.02, D[n], drop)
    side = np.where(f > 0.02, TH[n] * max(POOLS[n][2], POOLS[n][3]) + n * 3.1, side)
spout = step(0.30, 0.12, np.abs(cz) - 0.05 * np.maximum(cx, 0)) * (cx > -0.7) * (D[15] > -0.12) * (cx < 2.6)
film, drop, side = np.maximum(film, spout), np.where(spout > 0.02, cx, drop), np.where(spout > 0.02, cz, side)
under = (inside >= 0) & (h < level_at - 0.05)
film = np.where(under, 0, film)
film = nd.gaussian_filter(film, 0.8)
foam = np.clip(nd.gaussian_filter(np.where(h > np.where(inside >= 0, level_at, 1e9) - 0.12, film, 0) * (inside >= 0), 3.0) * 3.2, 0, 1)
foam = np.maximum(foam, np.clip(nd.gaussian_filter(((film > 0.4) & (nd.minimum_filter(np.where(under, 0, 1), 5) == 0)) * 1.0, 3.5) * 2.4, 0, 1))
# light that does not get into corners
ao = np.ones_like(h)
for sg, much in ((3, 1.5), (8, 0.75), (20, 0.32)):
    ao *= 1 - np.clip((nd.gaussian_filter(h, sg) - h) * much, 0, 0.42)
ao = np.where(inside >= 0, np.maximum(ao, 0.72), ao)
ao = 1 + (ao - 1) * melt
gz, gx = np.gradient(h - snow, STEP)
g = np.array(land["snow"])  # and as the valley's own shading leans there, so that no edge shows
gv, gu = np.gradient(g, 4.0)
at = [(z + 412) / 4, (x + 712) / 4]
gx, gz = gx + nd.map_coordinates(gu, at, order=1), gz + nd.map_coordinates(gv, at, order=1)
N = np.stack([-gx, np.ones_like(h), -gz], -1)
N /= np.linalg.norm(N, axis=-1, keepdims=True)
cone_stone = np.maximum(stone, step(-0.02, 0.05, -wd))

out = open(HERE + "/../../assets/made/spring.bin", "wb")
def put(a, kind="<f4"):
    raw = np.asarray(a, kind).tobytes()
    b = zlib.compress(raw, 9)
    out.write(struct.pack("<ii", len(raw), len(b)))
    out.write(b)
def quads(keep):
    j, i = np.nonzero(keep)
    k = j * nx + i
    return np.stack([k, k + 1, k + nx, k + 1, k + nx + 1, k + nx], -1).ravel()
def pick(tri):
    used, where = np.unique(tri, return_inverse=True)
    return used, where
put([X0, Z0, STEP, nx, nz])
put(h)
put(np.stack([x, h, z], -1))
put(N)
put(np.stack([ao, 1 - melt, np.ones_like(h), np.ones_like(h)], -1))
put(np.stack([np.clip(wd, -9, 9), stand], -1))
put(np.stack([cone_stone, nd.gaussian_filter(film, 3.0)], -1))
put(quads(np.ones((nz - 1, nx - 1), bool)), "<i4")
# the water: each pool a flat sheet up to its rim, and the stream
V, U, C, I, base = [], [], [], [], 0
for n in range(len(POOLS) + 1):
    if n < len(POOLS):
        wet = (D[n] < -0.02) & ((inside == n) | (inside == -1) | (D[n] > -0.05)) & (h < POOLS[n][4] + 0.10)
        y = np.full_like(h, POOLS[n][4])
        way = np.zeros(h.shape + (2,))
        live = foam
    else:
        wet = (run < 0.12) & (D[0] > -0.05)
        y = run_level
        i = np.minimum((along * (len(RUN) - 1)).astype(int), len(RUN) - 2)
        R = np.array(RUN)
        way = (R[1:] - R[:-1])[i]
        way = way / np.linalg.norm(way, axis=-1, keepdims=True)
        live = np.ones_like(h)
    keep = wet[:-1, :-1] | wet[1:, :-1] | wet[:-1, 1:] | wet[1:, 1:]
    used, tri = pick(quads(keep))
    V.append(np.stack([x.ravel()[used], y.ravel()[used], z.ravel()[used]], -1))
    U.append(way.reshape(-1, 2)[used])
    tint = np.random.default_rng(90 + n).uniform(0, 1)
    C.append(np.stack([live.ravel()[used], foam.ravel()[used] if n < len(POOLS) else 0 * used, np.full(len(used), tint), np.ones(len(used))], -1))
    I.append(tri + base)
    base += len(used)
for a in (V, U, C): put(np.concatenate(a))
put(np.concatenate(I), "<i4")
# the water that runs over the stone
keep = (film > 0.03)
used, tri = pick(quads(keep[:-1, :-1] | keep[1:, :-1] | keep[:-1, 1:] | keep[1:, 1:]))
lift = 0.015 + 0.018 * film
put(np.stack([x.ravel()[used], (h + lift).ravel()[used], z.ravel()[used]], -1))
put(N.reshape(-1, 3)[used])
put(np.stack([side.ravel()[used], drop.ravel()[used]], -1))
put(np.stack([film.ravel()[used], np.zeros(len(used)), np.zeros(len(used)), np.ones(len(used))], -1))
put(tri, "<i4")
# what he walks on: the same ground, but over a low step, as where the snow ends, he has a short ramp, or he could not get up
gy, gx = np.mgrid[-7:8, -7:8] * STEP
cone = -0.72 * np.hypot(gx, gy)
ramp = nd.grey_dilation(h, structure=cone, footprint=cone > -0.51) - h
ramp = np.minimum(ramp, 0.55) # he must never stand in the air
edge = nd.maximum_filter(h, 11) - nd.minimum_filter(h, 11) < 1.3
ramp *= np.clip(nd.gaussian_filter(nd.binary_dilation(edge, iterations=2) * 1.0, 1.5) * 1.6, 0, 1) * step(0.0, 0.06, wd)
put(h + ramp)
print("ramps", ramp.max(), (ramp > 0.05).mean())
out.close()
print("ground", nx, nz, "water", base, "film", len(used), "film share", (film > 0.3).mean())
if len(sys.argv) > 1:
    from PIL import Image
    L = np.array([0.5, 0.7, 0.35]); L = L / np.linalg.norm(L)
    sh = np.clip(N @ L, 0, 1)[..., None] * ao[..., None]
    col = np.where(melt[..., None] < .5, [.9, .93, 1], np.where(cone_stone[..., None] > .5, [.85, .78, .66], [.35, .4, .15]))
    im = col * (0.3 + 0.8 * sh)
    w = (inside >= 0) & (h < level_at)
    im = np.where(w[..., None], im * np.exp(-(np.where(w, level_at - h, 0))[..., None] * [2.2, .5, .5]) , im)
    im = np.where((film > .3)[..., None], im * .4 + .6, im)
    Image.fromarray((np.clip(im, 0, 1) * 255).astype("uint8")).resize((nx * 3, nz * 3)).save(sys.argv[1])
