"""The black bear's body, modelled in code: soft shapes for each part of it (skull, cheeks, ribs, belly, thighs, toes), melted together
and turned into triangles. A big male in autumn, fat for the winter. Needs numpy and scikit-image. Units and axes as in make.py.
Proportions: American black bears stand up to 1.05 m at the shoulder and are up to 1.9 m long, with no hump, the rump at least as high
as the shoulders, a long straight muzzle, and small round ears set well apart.
`old` is the old bear of the open day (docs/exploring.md): the same trunk, because the films in which Wren takes its fur were made for it
(tools/bearskin), with the wide head and heavy jowls of a very old male, bigger paws, and half of its right ear gone."""
import numpy as np
from skimage.measure import marching_cubes


def egg(p, at, r, tilt=0.0, lean=0.0):
    """An egg: tilt turns it nose down (round X), lean outwards (round Z)"""
    q = p - np.array(at, float)
    if tilt:
        c, s = np.cos(tilt), np.sin(tilt)
        q = np.stack([q[..., 0], q[..., 1] * c + q[..., 2] * s, q[..., 2] * c - q[..., 1] * s], -1)
    if lean:
        c, s = np.cos(lean), np.sin(lean)
        q = np.stack([q[..., 0] * c - q[..., 1] * s, q[..., 1] * c + q[..., 0] * s, q[..., 2]], -1)
    r = np.array(r, float)
    a = np.linalg.norm(q / r, axis=-1)
    return a * (a - 1) / np.maximum(np.linalg.norm(q / r ** 2, axis=-1), 1e-6)


def limb(p, a, b, ra, rb):
    """A cone with round ends"""
    a, b = np.array(a, float), np.array(b, float)
    t = np.clip((p - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
    return np.linalg.norm(p - a - t[..., None] * (b - a), axis=-1) - ra - (rb - ra) * t


def melt(a, b, k):
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k * .25


def carve(a, b, k):
    return -melt(-a, b, k)


def all_of(k, *parts):
    d = parts[0]
    for q in parts[1:]:
        d = melt(d, q, k)
    return d


def shape(p, old=False):
    p = p.copy()
    side = p[..., 0]
    p[..., 0] = np.abs(side)
    # body
    d = all_of(9, egg(p, (0, 36, 5), (13.8, 14.6, 19)), egg(p, (0, 33.2, -11), (17.4, 16.6, 21.5)), egg(p, (0, 37.6, -27), (15.4, 14.4, 16.5)))
    d = melt(d, egg(p, (7.2, 37.5, 10), (7.0, 13.5, 9.5), .12), 6)  # shoulder blades
    d = melt(d, egg(p, (0, 44.0, 9), (7, 6.2, 13)), 8)
    d = melt(d, limb(p, (0, 39.5, 15), (0, 43.4, 29.5), 13.4, 9.2), 8)  # neck
    d = melt(d, egg(p, (0, 34.5, 21), (8.0, 8.5, 10), -.35), 7)  # loose skin under it
    d = melt(d, limb(p, (0, 42.5, -41), (0, 37.5, -46), 2.7, 1.9), 3)  # tail
    if old:  # a thick neck with hanging skin, before the piece that Wren takes
        d = melt(d, limb(p, (0, 40.0, 18), (0, 42.0, 28.0), 13.2, 10.0), 6)
        d = melt(d, egg(p, (0, 32.2, 22.5), (6.6, 8.6, 8.0), -.45), 6)
    # legs
    f = limb(p, (9.6, 33, 11), (11.8, 21, 7.8), 8.6, 6.7)
    f = melt(f, limb(p, (11.8, 21, 7.8), (11.4, 8, 11.0), 6.5, 4.7), 4)
    f = melt(f, egg(p, (12.6, 17.0, 7.0), (4.6, 7.5, 5.2)), 4)  # forearm
    f = melt(f, egg(p, (11.4, 3.5, 14.2), (5.4, 3.5, 6.6)), 3.4)
    b = limb(p, (9.2, 34, -28), (11.6, 22.5, -25.5), 11.6, 8.0)
    b = melt(b, limb(p, (11.6, 22, -25.5), (11.2, 9, -33.6), 7.4, 4.6), 5)
    b = melt(b, egg(p, (11.2, 5.0, -34.4), (4.3, 4.6, 4.6)), 3.5)  # heel
    b = melt(b, egg(p, (11.4, 3.2, -27.5), (4.9, 3.2, 8.2)), 3.5)
    for i in range(5):
        out = (i - 2) * 1.95
        back = abs(i - 2) ** 1.7 * .55
        f = melt(f, egg(p, (11.4 + out, 2.0, 19.6 - back), (1.25, 1.65, 2.5)), .9)
        b = melt(b, egg(p, (11.4 + out * .9, 1.9, -20.4 - back), (1.15, 1.5, 2.3)), .9)
    if old:
        f = melt(f, egg(p, (11.7, 3.7, 14.6), (6.3, 3.9, 7.0)), 3)
        b = melt(b, egg(p, (11.6, 3.4, -27.5), (5.6, 3.6, 8.6)), 3)
    d = melt(d, f, 5)
    d = melt(d, b, 6)
    # head
    h = all_of(5, egg(p, (0, 45.2, 31.5), (8.0, 7.4, 8.6)), egg(p, (4.2, 41.6, 32.5), (4.8, 5.8, 6.4)), egg(p, (0, 46.0, 35.6), (5.8, 4.9, 5.6)))
    if old:  # muscle over the jaw and on top of the skull
        h = melt(h, egg(p, (5.6, 40.6, 31.8), (5.0, 6.4, 6.0)), 4)
        h = melt(h, egg(p, (0, 47.0, 32.5), (4.6, 5.2, 7.0)), 4)
    m = limb(p * [.92, 1, 1], (0, 42.2, 36.5), (0, 40.7, 47.0), 4.7, 2.75)  # muzzle: long and straight
    m = melt(m, limb(p, (0, 38.2, 35), (0, 37.7, 45.6), 3.5, 1.75), 1.8)  # lower jaw
    m = melt(m, egg(p, (2.0, 39.3, 43.4), (1.7, 1.7, 4.2)), 1.6)  # lips
    h = melt(h, m, 3.6)
    h = melt(h, egg(p, (3.3, 46.0, 38.4), (2.0, 1.25, 2.0), .5), 1.8)  # brows
    h = carve(h, egg(p, (5.7, 44.1, 40.2), (1.6, 1.25, 1.7)), 1.6)  # where the eyes lie
    h = melt(h, egg(p, (0, 41.7, 49.0), (1.95, 1.45, 1.35)), .8)  # nose
    h = carve(h, egg(p, (.95, 41.6, 50.4), (.55, .48, .8)), .35)
    h = carve(h, egg(p, (0, 40.4, 50.3), (.16, 1.0, .5)), .3)
    x, y = (8.5, 51.3) if old else (7.6, 51.0)
    e = egg(p, (x, y, 29.6), (3.4, 3.5, 1.7), -.12, .38)  # ears
    e = carve(e, egg(p, (x + .15, y + .4, 31.2), (2.45, 2.55, 1.5), -.12, .38), .5)
    if old:  # another bear has had half of the right one, and the left is notched
        torn = p[..., 1] - 52.2 - .55 * (p[..., 0] - 8.5) + .55 * np.sin(p[..., 0] * 3.1)
        e = np.where(side < 0, carve(e, -torn, .5), carve(e, egg(p, (11.8, 53.2, 29.6), (1.5, 1.7, 3.0), 0, .6), .4))
    h = melt(h, e, 1.5)
    return melt(d, h, 5)


def body(old=False):
    """Corners and triangles, finer where the head is"""
    def steps(*stretches):
        out = [stretches[0][0]]
        for a, b, wide in stretches:
            n = max(1, round((b - a) / wide))
            out += list(a + (b - a) * (np.arange(n) + 1) / n)
        return np.array(out)
    right = steps((0, 10, .95), (10, 24, 1.15))
    x = np.concatenate([-right[:0:-1], right])
    y = steps((-1.2, 5, .75), (5, 34, 1.9), (34, 57, .95), (57, 60, 1.5))
    z = steps((-50, -20, 1.9), (-20, 6, 2.3), (6, 27, 1.7), (27, 52, .80))
    g = np.stack(np.meshgrid(x, y, z, indexing="ij"), -1)
    v, f, _, _ = marching_cubes(shape(g, old), 0.0)
    v = np.stack([np.interp(v[:, k], np.arange(len(a)), a) for k, a in enumerate((x, y, z))], 1)
    # corners almost in the same place are made one, or their triangles would have no direction
    _, first, inv = np.unique(np.round(v / .22).astype(int), axis=0, return_index=True, return_inverse=True)
    v, f = v[first], inv.ravel()[f]
    f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])]
    a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]
    if (np.cross(b - a, c - a) * a).sum() < 0:
        f = f[:, ::-1]
    v[:, 1] = np.maximum(v[:, 1], 0.05)  # flat soles
    return v, f
