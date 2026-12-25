"""Reading, smoothing and rigging of the simple animal models (see make.py)."""
import json, struct
import numpy as np
np.seterr(all="ignore")  # numpy on a Mac warns about every matrix product, without a reason
KIND = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
WIDE = dict(SCALAR=1, VEC2=2, VEC3=3, VEC4=4, MAT4=16)


def read(path):
    """Every triangle of a .glb, with corners in the same place made one."""
    d = open(path, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    j, b = json.loads(d[20:20 + n]), d[28 + n:]

    def get(i):
        a = j["accessors"][i]
        t, w = np.dtype(KIND[a["componentType"]]), WIDE[a["type"]]
        v = j["bufferViews"][a["bufferView"]]
        o, step = v.get("byteOffset", 0) + a.get("byteOffset", 0), v.get("byteStride") or t.itemsize * w
        return np.array([np.frombuffer(b, t, w, o + k * step) for k in range(a["count"])])

    def matrix(q):
        if "matrix" in q:
            return np.array(q["matrix"], float).reshape(4, 4).T
        x, y, z, w = q.get("rotation", [0, 0, 0, 1])
        r = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
        m = np.eye(4)
        m[:3, :3], m[:3, 3] = r * np.array(q.get("scale", [1, 1, 1])), q.get("translation", [0, 0, 0])
        return m
    vs, fs, count = [], [], 0

    def walk(i, m):
        nonlocal count
        q = j["nodes"][i]
        m = m @ matrix(q)
        if "mesh" in q:
            for p in j["meshes"][q["mesh"]]["primitives"]:
                v = get(p["attributes"]["POSITION"]).astype(float)
                vs.append(v @ m[:3, :3].T + m[:3, 3])
                fs.append((get(p["indices"]).reshape(-1, 3).astype(int) if "indices" in p else np.arange(len(v)).reshape(-1, 3)) + count)
                count += len(v)
        for c in q.get("children", []):
            walk(c, m)
    for r in j["scenes"][j.get("scene", 0)]["nodes"]:
        walk(r, np.eye(4))
    v, f = np.concatenate(vs), np.concatenate(fs)
    _, first, inv = np.unique(np.round(v / np.ptp(v, 0).max() * 20000).astype(int), axis=0, return_index=True, return_inverse=True)
    v, f = v[first], inv.ravel()[f]
    f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])]
    f = f[np.sort(np.unique(np.sort(f, 1), axis=0, return_index=True)[1])]
    # 100 units long or tall, standing on 0, with its head to +Z
    lo, hi = v.min(0), v.max(0)
    return (v - [(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2]) / np.ptp(v, 0).max() * 100, f


def pieces(v, f):
    p = np.arange(len(v))
    while True:
        q, m = p.copy(), p[f].min(1)
        for k in range(3):
            np.minimum.at(q, f[:, k], m)
        q = q[q]
        if (q == p).all():
            break
        p = q
    out = []
    for k in np.unique(p[f[:, 0]]):
        g = f[p[f[:, 0]] == k]
        used, inv = np.unique(g, return_inverse=True)
        out.append((v[used], inv.reshape(-1, 3)))
    return sorted(out, key=lambda a: -len(a[0]))


def _plan(f, n):
    """Loop's subdivision as weights: old corners in, new corners out."""
    e = np.sort(np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), 1)
    opp = np.concatenate([f[:, 2], f[:, 0], f[:, 1]])
    u, inv, ct = np.unique(e, axis=0, return_inverse=True, return_counts=True)
    inv = inv.ravel()
    m = np.zeros((n + len(u), n), np.float32)
    k = n + np.arange(len(u))
    inner = (ct == 2)[:, None]
    np.add.at(m, (k, u[:, 0]), np.where(inner[:, 0], .375, .5))
    np.add.at(m, (k, u[:, 1]), np.where(inner[:, 0], .375, .5))
    ok = ct[inv] == 2
    np.add.at(m, (n + inv[ok], opp[ok]), .125)
    near = np.zeros((n, n), bool)
    near[u[:, 0], u[:, 1]] = near[u[:, 1], u[:, 0]] = True
    edge = np.zeros(n, bool)
    rim = np.zeros((n, n), bool)
    o = u[ct != 2]
    edge[o.ravel()] = True
    rim[o[:, 0], o[:, 1]] = rim[o[:, 1], o[:, 0]] = True
    for i in range(n):
        if edge[i]:
            r = np.flatnonzero(rim[i])
            m[i, i] = .75
            m[i, r] = .25 / max(len(r), 1)
        else:
            r = np.flatnonzero(near[i])
            c = max(len(r), 1)
            b = (.625 - (.375 + .25 * np.cos(2 * np.pi / c)) ** 2) / c
            m[i, i] = 1 - c * b
            m[i, r] = b
    t = len(f)
    a, b, c = n + inv[:t], n + inv[t:2 * t], n + inv[2 * t:]
    g = np.concatenate([np.c_[f[:, 0], a, c], np.c_[f[:, 1], b, a], np.c_[f[:, 2], c, b], np.c_[a, b, c]])
    return m, g


def smooth(v, f, times=2, keep=.85):
    """Rounder, but not thinner: the corners it was made with stay nearly where they were."""
    plans, g = [], f
    n = len(v)
    for _ in range(times):
        m, g = _plan(g, n)
        plans.append(m)
        n = len(m)

    def go(p):
        for m in plans:
            p = m @ p
        return p
    p = v.copy()
    for _ in range(12):
        p += (v - go(p)[:len(v)]) * keep * .6
    return go(p), g


def normals(v, f):
    c = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    n = np.zeros_like(v)
    for k in range(3):
        np.add.at(n, f[:, k], c)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)


def cut(v, f, side):
    """Splits the triangles that `side` (a number for each corner) changes sign on, so that no triangle lies on both."""
    v, side = list(v), list(side)
    new, made = [], {}

    def between(a, b):
        k = (min(a, b), max(a, b))
        if k not in made:
            t = side[a] / (side[a] - side[b])
            made[k] = len(v)
            v.append(v[a] + (v[b] - v[a]) * t)
            side.append(0.0)
        return made[k]
    for t in f:
        s = [0 if abs(side[i]) < 1e-6 else np.sign(side[i]) for i in t]
        if min(s) >= 0 or max(s) <= 0:
            new.append(t)
            continue
        if 0 in s:
            i = s.index(0)
            a, b, c = t[i], t[(i + 1) % 3], t[(i + 2) % 3]
            m = between(b, c)
            new += [[a, b, m], [a, m, c]]
        else:
            i = [k for k in range(3) if s[k] == -sum(s)][0]
            a, b, c = t[i], t[(i + 1) % 3], t[(i + 2) % 3]
            p, q = between(a, b), between(a, c)
            new += [[a, p, q], [p, b, c], [p, c, q]]
    return np.array(v), np.array(new), np.array(side)


def weights(v, f, bones, soft=10):
    """How much each bone holds each corner. bones: name -> (from, to, how thick, side). The nearest bone first, then softened along the skin."""
    names = list(bones)
    d = np.zeros((len(v), len(names)))
    for k, n in enumerate(names):
        a, b, r, side = bones[n]
        a, b = np.array(a, float), np.array(b, float)
        ab = b - a
        t = np.clip((v - a) @ ab / max(ab @ ab, 1e-9), 0, 1)
        d[:, k] = np.linalg.norm(v - a - t[:, None] * ab, axis=1) / r
        if side:
            d[:, k] += 9 * np.clip(-v[:, 0] * side - .4, 0, None)
    w = np.zeros_like(d)
    w[np.arange(len(v)), d.argmin(1)] = 1
    e = np.unique(np.sort(np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), 1), axis=0)
    deg = np.maximum(np.bincount(e.ravel(), minlength=len(v)), 1)[:, None]
    for _ in range(soft):
        s = np.zeros_like(w)
        np.add.at(s, e[:, 0], w[e[:, 1]])
        np.add.at(s, e[:, 1], w[e[:, 0]])
        w = .5 * w + .5 * s / deg
    i = np.argsort(-w, 1)[:, :4]
    q = np.take_along_axis(w, i, 1)
    return i, q / q.sum(1, keepdims=True)


def ball(at, r, axis, rings=7, sides=12):
    """An eye: UV.x is how far each corner is from where it looks, from 0 to 1."""
    at, axis = np.array(at, float), np.array(axis, float) / np.linalg.norm(axis)
    x = np.cross(axis, [0, 1, 0] if abs(axis[1]) < .9 else [0, 0, 1])
    x /= np.linalg.norm(x)
    y = np.cross(x, axis)
    v, u, f = [], [], []
    for i in range(rings + 1):
        a = np.pi * .62 * i / rings
        for k in range(sides):
            b = 2 * np.pi * k / sides
            v.append(at + r * (axis * np.cos(a) + np.sin(a) * (x * np.cos(b) + y * np.sin(b))))
            u.append([i / rings, k / sides])
            if i:
                p, q = (i - 1) * sides, i * sides
                f += [[p + k, q + k, q + (k + 1) % sides], [p + k, q + (k + 1) % sides, p + (k + 1) % sides]]
    return np.array(v), _outward(np.array(v), np.array(f), at), np.array(u)


def horn(points, radii, sides=8):
    """A tube that ends in a point: claws, teeth, horns"""
    p = np.array(points, float)
    v, f = [], []
    for i in range(len(p)):
        t = p[min(i + 1, len(p) - 1)] - p[max(i - 1, 0)]
        t /= np.linalg.norm(t)
        x = np.cross(t, [1, 0, 0] if abs(t[0]) < .8 else [0, 1, 0])
        x /= np.linalg.norm(x)
        y = np.cross(t, x)
        for k in range(sides):
            b = 2 * np.pi * k / sides
            v.append(p[i] + radii[i] * (x * np.cos(b) + y * np.sin(b)))
            if i:
                a, c = (i - 1) * sides, i * sides
                f += [[a + k, a + (k + 1) % sides, c + (k + 1) % sides], [a + k, c + (k + 1) % sides, c + k]]
    v, f = np.array(v), np.array(f)
    n = normals(v, f)
    mid = np.repeat(p, sides, 0)
    return v, f if ((v - mid) * n).sum() > 0 else f[:, ::-1]


def _outward(v, f, at):
    n = normals(v, f)
    return f if ((v - at) * n).sum() > 0 else f[:, ::-1]
