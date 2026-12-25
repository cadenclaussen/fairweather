#!/usr/bin/env python3
"""Makes the birds, the same way as make.py (which see). The body is made with its wings folded, as a bird stands. The open wings
and the open tail are built here feather by feather, and only shown when it flies (scripts/bird.gd).
  python3 tools/animals/birds.py FOLDER [name ...]"""
import glob, os, sys
import numpy as np
from mesh import *
from make import ss, Coat, Body, out_to

BLACK = (.012, .011, .011)


def raven(c):
    c.on(1, (.0085, .0090, .0115), 1)


def chickadee(c):
    c.on(1, (.155, .145, .125), 1, -.15)
    c.on(ss(-.1, -.5, c.h), (.56, .50, .42), 1, 0)
    c.on(ss(-.0, -.3, c.h) * ss(-.75, -.45, c.h) * (c.z < 26), (.40, .30, .20), 1, 0)
    wing = ss(8.5, 10.5, c.x + (c.z < 0) * 3) * ss(27, 23, c.z) * (c.z > -12) * ss(-.45, -.25, c.h)
    c.on(wing, (.085, .083, .085), 1, -.8)
    c.on(c.z < -9, (.080, .080, .085), 1, -.3)
    head = ss(28, 32, c.z + (c.y - 50) * .5)
    c.on(head, (.62, .60, .56), .8, 0)
    c.on(head * ss(57.8, 58.8, c.y + (c.z - 38) * .12), BLACK, .8, 0)
    c.on(ss(1.6, .7, np.abs(c.y - 55.4 - (c.z - 40) * .05)) * ss(30, 34, c.z), BLACK, .8, 0)
    c.on(ss(6.5, 4.5, c.x) * ss(50.5, 49, c.y) * ss(34, 37, c.z) * (c.y > 41), BLACK, .8, 0)
    c.on(c.y < 15.5, (.05, .05, .055), 0, 0, 1)


def eagle(c):
    c.on(1, (.050, .029, .016), 1, .35)
    c.on(ss(24, 34, c.z) * ss(-.2, .3, c.h), (.27, .135, .045), 1, .25)
    c.on(ss(10, 4, c.y - 14) * (c.z > -6) * (c.y > 6), (.085, .050, .027), 1, .1)
    c.on((c.z < -28), (.036, .023, .015), 1, .2)
    c.on(ss(43.4, 44.2, c.z) * ss(3.4, 2.6, c.x) * ss(55.5, 54.5, c.y), (.50, .33, .04), 0, 0, 1)
    c.on(ss(44.6, 45.8, c.z), (.030, .029, .031), 0, 0, 1)
    c.on((c.y < 5.2), (.55, .36, .04), 0, 0, 1)


def owl(c):
    c.on(1, (.150, .105, .066), 1, .55)
    c.on(ss(-.0, -.4, c.h) * (c.y < 72), (.36, .27, .17), 1, .35)
    c.on(ss(72, 74, c.y) * ss(5, 7.5, c.x) * ss(16, 20, c.z) * (c.y < 87), (.30, .150, .062), .9, .1)
    c.on(ss(8.6, 10.2, c.x) * (c.y > 71) * (c.y < 90) * (c.z > 12) * ss(24, 20, c.z), BLACK, .9, 0)
    c.on(ss(6.2, 4.4, c.x) * ss(68, 70, c.y) * ss(74.5, 72.5, c.y) * (c.z > 16), (.62, .58, .50), .9, 0)
    c.on(ss(3.4, 1.8, c.x) * ss(79, 82, c.y) * (c.z > 18), (.42, .34, .25), .9, 0)
    c.on(ss(89, 91, c.y) * ss(7, 8, c.x), (.035, .025, .018), .9, 0)
    c.on(c.y < 26, (.36, .27, .18), .4, 0)


def grouse(c):
    c.on(1, (.165, .098, .050), 1, .6)
    c.on(ss(.05, -.45, c.h) * (c.y < 72), (.42, .32, .21), 1, .7)
    c.on(ss(7, 9, c.x) * ss(63, 66, c.y) * ss(76, 72, c.y), (.020, .015, .013), 1, .2)
    c.on(ss(74, 80, c.y), (.20, .115, .056), 1, .4)
    c.on(ss(1.3, .6, np.abs(c.y - 91.5)) * (c.z > 18), (.45, .34, .22), .8, 0)
    c.on(ss(5, 3, c.x) * ss(84, 81, c.y) * (c.z > 26) * (c.y > 74), (.45, .35, .24), .8, 0)
    c.on((c.y + (c.z + 50) * .0 < 13) * (c.z < -30) * (c.y > 7), (.016, .012, .010), 1, 0)
    c.on((c.y < 21.5) * (c.z > -14), (.24, .18, .12), 0, 0, 1)


def goose(c):
    c.on(1, (.105, .073, .050), 1, -.75)
    c.on(ss(.0, -.45, c.h), (.30, .24, .175), 1, -.45)
    c.on(ss(14, 24, c.z) * ss(50, 44, c.y), (.40, .34, .27), 1, -.3)
    c.on(ss(-20, -26, c.z) * ss(.1, -.2, c.h), (.68, .66, .62), 1, 0)
    c.on(ss(-36, -39, c.z), (.014, .012, .012), 1, 0)
    c.on(ss(60.5, 63.5, c.y - (c.z - 20) * .25), (.012, .011, .012), .5, 0)
    c.on(ss(88.6, 89.8, c.y + c.x * .2) * ss(97, 95.6, c.y) * ss(20.5, 22, c.z + (c.y - 92) * .5) * ss(31, 29, c.z), (.70, .68, .64), .5, 0)
    c.on(ss(35.4, 36.4, c.z) * (c.y > 80), (.014, .013, .014), 0, 0, 1)
    c.on((c.y < 25) * (c.x > 3), (.020, .019, .019), 0, 0, 1)


# spine: hips, chest, neck, (neck2,) head, tip of the beak. leg: hip, heel, foot, toes. beak: where it begins (z).
# wing: how long and how wide one is, how deep its fingers are cut, how round its end is, and its colours above and below
B = {
    "raven": dict(src="cf56e0", scale=.0056, coat=raven, spine=[(38, -4), (56, 17), (76, 24), (90, 27), (94, 50)], tail=[(28, -24), (7, -50)], thick=(16, 9, 8),
        leg=[(6.5, 29, 6), (7.5, 16, 7), (6, 2.5, 14), (6, 1, 28)], eye=(5, 93.4, 32, 1.35, (.030, .016, .010)), beak=(35, 90, (.013, .013, .015)), shoulder=(10, 62, 17),
        wing=(116, 38, .75, .55), up=(.010, .0105, .014), low=(.013, .013, .015), cover=(.0085, .009, .012), lowcover=(.009, .009, .011), gloss=.8, fluffy=.2),
    "chickadee": dict(src="771a40", scale=.00125, coat=chickadee, spine=[(29, 2), (40, 18), (49, 28), (55, 35), (52, 50)], tail=[(25, -9), (20, -50)], thick=(12, 9, 9),
        leg=[(7, 25, 17), (7, 15, 11), (7.5, 2, 19), (7.5, .7, 28)], eye=(6, 55.8, 39.8, 1.35, BLACK), beak=(43.5, 47, (.020, .019, .021)), shoulder=(9, 46, 20),
        wing=(82, 33, .15, .7), up=(.075, .074, .078), low=(.20, .20, .21), cover=(.13, .125, .115), lowcover=(.42, .39, .35), gloss=.1, fluffy=1.),
    "eagle": dict(src="875c17", scale=.0085, coat=eagle, spine=[(37, -9), (41, 14), (46, 27), (53, 36), (52, 50)], tail=[(32, -22), (18, -50)], thick=(13, 9, 7),
        leg=[(8, 27, 9), (8.3, 14, 7), (8, 3.6, 11.5), (8, 2, 20)], eye=(4.2, 55.4, 41, 1.05, (.42, .20, .04)), beak=(43, 50, None), shoulder=(9, 45, 20),
        wing=(122, 40, .95, .6), up=(.036, .023, .015), low=(.085, .070, .056), cover=(.070, .041, .022), lowcover=(.050, .029, .017), bars=((.020, .014, .010), 5, .55), gloss=.15, fluffy=.4),
    "owl": dict(src="a268f5", scale=.0071, coat=owl, drop=[1], lift=-17.2, spine=[(38, -8), (56, 5), (70, 11), (78, 13), (78, 29)], tail=[(29, -19), (17, -32)], thick=(16, 12, 12),
        leg=[(5, 33, 2), (5, 27, 2), (5, 21, 4), (5, 19, 9)], eye=(5.4, 80.6, 24, 2.35, (.80, .46, .03)), forward=True, beak=(26, 70, (.030, .028, .028)), shoulder=(11, 62, 8),
        wing=(88, 38, .4, 1.), up=(.135, .094, .058), low=(.36, .28, .19), cover=(.130, .090, .056), lowcover=(.42, .31, .19), bars=((.045, .032, .022), 6, .85), gloss=0., fluffy=.9),
    "grouse": dict(src="4c5d17", scale=.0034, coat=grouse, drop=[1], lift=-2.6, spine=[(38, -8), (52, 10), (72, 18), (86, 23), (84, 37)], tail=[(26, -27), (1, -50)], thick=(19, 11, 9),
        leg=[(6, 23, -2), (6, 18, -2), (6, 5, 6), (6, 3.3, 18)], eye=(6, 87.5, 26.5, 1.6, (.09, .045, .015)), beak=(31.5, 80, (.060, .048, .038)), shoulder=(14, 60, 12),
        wing=(86, 40, .5, 1.), up=(.150, .098, .058), low=(.26, .21, .16), cover=(.165, .098, .050), lowcover=(.32, .25, .17), bars=((.36, .27, .17), 6, .45), gloss=.05, fluffy=.5, tail_band=True),
    "goose": dict(src="695103", scale=.0088, coat=goose, spine=[(44, -12), (47, 14), (62, 25), (78, 24), (92, 26), (89.5, 46)], tail=[(43, -27), (37.5, -47)], thick=(19, 8, 7),
        leg=[(8, 27, -7), (8, 18, -7), (8, 3, -6), (8, 1, 4)], eye=(3.3, 95.2, 31.5, .95, BLACK), beak=(35.6, 80, None), shoulder=(13, 54, 14),
        wing=(100, 33, .35, .35), up=(.070, .050, .036), low=(.20, .175, .15), cover=(.115, .080, .055), lowcover=(.19, .155, .125), gloss=.1, fluffy=.2)}


def feather(root, way, long, wide, up, rows=5, finger=0., bend=0., tip=.55):
    """One feather, as a narrow leaf that is a little higher along its shaft. Returns corners, triangles, and for each corner how far along and which side it is."""
    way = np.array(way, float) / np.linalg.norm(way)
    side = np.cross(way, up)
    side /= np.linalg.norm(side)
    v, t, s = [], [], []
    for i in range(rows + 1):
        q = [0, .18, .42, .66, .86, 1.][i] if rows == 5 else i / rows
        w = wide * min(1, .45 + q * 3) * (1 - finger * .55 * float(ss(.38, .62, q)))
        if q > .8:
            w *= tip if q < .95 else tip * .16
        for k in (-1, 0, 1):
            v.append(np.array(root) + way * long * q + side * w * .5 * k + np.array(up) * (long * bend * q * q - abs(k) * wide * .045))
            t.append(q)
            s.append(k)
    f = [[i * 3 + k, i * 3 + k + 1, i * 3 + k + 4] for i in range(rows) for k in (0, 1)] + [[i * 3 + k, i * 3 + k + 4, i * 3 + k + 3] for i in range(rows) for k in (0, 1)]
    return np.array(v), np.array(f), np.array(t), np.array(s)


def paint(a, colour, t, s, i, tip=None):
    c = np.tile(np.array(colour, float), (len(t), 1)) * (1 + .10 * np.sin(i * 2.4))
    c *= (1 - .22 * (s == 0))[:, None]
    if tip is not None:
        w = ss(.7, .95, t)[:, None]
        c = c * (1 - w) + np.array(tip) * w
    return np.c_[c, np.ones(len(t))]


def wings(a, b, names):
    long, chord, finger, round_ = a["wing"]
    rnd = np.random.default_rng(3)
    for side, k in (("l", 1), ("r", -1)):
        sh = np.array([a["shoulder"][0] * k, *a["shoulder"][1:]], float)
        P = lambda x, z, y=0.: sh + [x * k, y, z]
        E, W, T = P(.25 * long, -.16 * chord), P(.48 * long, .20 * chord), P(.69 * long, .08 * chord)
        root = P(-a["shoulder"][0] * .55, .02 * chord)
        ids = [names.index(f"{n}_{side}") for n in ("arm", "fore", "hand")]
        line = np.array([root, E, W, T])

        def on(q):  # 0 the shoulder, 1 the elbow, 2 the wrist, 3 the end of the hand
            i = min(int(q), 2)
            return line[i] + (line[i + 1] - line[i]) * (q - i)

        def put(v, f, colour, hold, t, s, bars):
            j, w = np.zeros((len(v), 4), int), np.zeros((len(v), 4))
            for m, (bone, much) in enumerate(hold):
                j[:, m], w[:, m] = bone, much
            n = normals(v, f)
            n *= np.sign(n[:, 1:2] + 1e-9)
            b.add(2, v, f, n, colour, (bars, 0), j, w, np.c_[t, s * .5 + .5])

        def held(q):
            i = min(int(q), 2)
            e = q - i
            if e > .75 and i < 2:
                return [(ids[i], 1 - (e - .75) * 2), (ids[i + 1], (e - .75) * 2)]
            if e < .25 and i > 0:
                return [(ids[i], .5 + e * 2), (ids[i - 1], .5 - e * 2)]
            return [(ids[i], 1)]
        up = np.array([0, 1., 0])
        first, second = 10, 13
        rows = []
        for i in range(second):
            t = i / (second - 1)
            q = .10 + 1.86 * t
            rows.append((q, np.array([k * (.02 + .16 * t * t), 0, -1]), chord * (.80 + .20 * np.sin(t * 2.6)) * (1 if i > 1 else .8), chord * .30, 0.))
        for i in range(first):
            t = i / (first - 1)
            th = np.radians(12 + 62 * t ** .92)
            far = (long * .315 * (1 + (.10 if round_ < .5 else .02) * t) if round_ < .8 else long * (.335 - .055 * t * t))
            m = chord * .98 + (far - chord * .98) * ss(0, .75, t)
            rows.append((2.05 + .93 * t, np.array([k * np.sin(th), 0, -np.cos(th)]), m, chord * (.28 - .05 * t), finger * ss(.25, .6, t)))
        for i, (q, way, m, wide, fin) in enumerate(rows):
            for below in (0, 1):
                v, f, t, s = feather(on(q) + up * (i * .035 * chord / 38 - below * .02 * chord), way, m, wide, up, 5, fin, .0, .72 if fin > .3 else .6)
                put(v, f, paint(a, a["low" if below else "up"], t, s, i, np.array(a["up"]) * .8 if fin > .3 else None), held(q), t, s, a.get("bars", (0, 0, 0))[2])
        for row, (part, high) in enumerate(((.50, .030), (.30, .055), (.17, .075))):  # the smaller ones that lie over their roots
            many = 24 + row * 6
            for i in range(many):
                q = .06 + 2.9 * i / (many - 1)
                near = min(rows, key=lambda r: abs(r[0] - q))
                for below in (0, 1):
                    v, f, t, s = feather(on(q) + np.array([0, (high if not below else -high - .02) * chord, .05 * chord * row]), near[1] + [0, 0, .0], chord * part * (1 if q < 2 else 1 - .25 * (q - 2)), chord * .20, up, 3, 0, 0, .8)
                    put(v, f, paint(a, np.array(a["lowcover" if below else "cover"]) * rnd.uniform(.85, 1.12), t, s, i), held(q), t, s, a.get("bars", (0, 0, 0))[2] * .5)
        # the arm itself, along the front edge
        v, f, t = [], [], []
        for i in range(19):
            q = 3 * i / 18
            r = chord * (.105 - .024 * q)
            for m in range(8):
                g = 2 * np.pi * m / 8
                v.append(on(q) + [0, r * .72 * np.sin(g), r * (1.1 * np.cos(g) + .1)])
                t.append(q)
            if i:
                f += [[(i - 1) * 8 + m, (i - 1) * 8 + (m + 1) % 8, i * 8 + (m + 1) % 8] for m in range(8)] + [[(i - 1) * 8 + m, i * 8 + (m + 1) % 8, i * 8 + m] for m in range(8)]
        v, f, t = np.array(v), np.array(f), np.array(t)
        j, w = np.zeros((len(v), 4), int), np.zeros((len(v), 4))
        for x in range(len(v)):
            for m, (bone, much) in enumerate(held(min(t[x], 2.99))):
                j[x, m], w[x, m] = bone, much
        n = normals(v, f)
        mid = np.array([on(q) for q in t])
        n *= np.sign(((v - mid) * n).sum(1, keepdims=True))
        low = ss(.2, -.5, n[:, 1])[:, None]
        b.add(2, v, f, n, np.c_[np.array(a["cover"]) * (1 - low) + np.array(a["lowcover"]) * low, np.ones(len(v))], (0, 0), j, w, np.c_[np.full(len(v), .3), np.full(len(v), .5)])
    # the tail, spread
    t0, t1 = (np.array([0, *q], float) for q in a["tail"])
    way = (t1 - t0) / np.linalg.norm(t1 - t0)
    side = np.array([1., 0, 0])
    up = np.cross(side, way)
    up *= np.sign(up[1])
    m = np.linalg.norm(t1 - t0) * 1.04
    n12 = 12
    for i in range(n12):
        x = (i + .5) / n12 * 2 - 1
        th = x * .52
        for below in (0, 1):
            v, f, t, s = feather(t0 + side * x * 2.2 + up * (-abs(x) * .5 + .6 - below * .5), way * np.cos(th) + side * np.sin(th), m * (1 - .06 * x * x), m * .24, up, 5, 0, 0, .75)
            j, w = np.zeros((len(v), 4), int), np.zeros((len(v), 4))
            j[:, 0], w[:, 0] = names.index("fan"), 1
            n = normals(v, f)
            n *= np.sign((n @ up)[:, None] + 1e-9)
            c = paint(a, a["low" if below else "up"], t, s, i)
            if a.get("tail_band"):
                c[:, :3] += (np.array((.015, .012, .010)) - c[:, :3]) * (ss(.60, .70, t) * ss(.98, .9, t))[:, None]
            b.add(2, v, f, n, c, (a.get("bars", (0, 0, 0))[2], 0), j, w, np.c_[t, s * .5 + .5])


def make(name, folder):
    a = B[name]
    v, f = read(glob.glob(f"{folder}/{a['src']}*.glb")[0])
    all_ = [p for i, p in enumerate(pieces(v, f)) if i not in a.get("drop", []) and len(p[0]) > 10]
    b = Body()
    b.parts.append([])
    sp = [np.array([0, y, z], float) for y, z in a["spine"]]
    order = ["hips", "chest", "neck", "neck2", "head"] if len(sp) == 6 else ["hips", "chest", "neck", "head"]
    thick, nk, hd = a["thick"]
    bones, hold = [], {}

    def add(n, parent, at, to=None, r=1., side=0):
        bones.append([n, [q[0] for q in bones].index(parent) if parent else -1, [float(q) for q in at]])
        if to is not None:
            hold[n] = (at, to, r, side)
    for i, n in enumerate(order):
        add(n, order[i - 1] if i else None, sp[i], sp[i + 1], thick if i < 2 else hd if n == "head" else nk)
    t = [np.array([0, *q], float) for q in a["tail"]]
    add("tail", "hips", t[0], t[1], 6)
    add("fan", "tail", t[0])
    for s, k in (("l", 1), ("r", -1)):
        q = [np.array([x * k, y, z], float) for x, y, z in a["leg"]]
        for i, n in enumerate(("up", "low", "foot")):
            add(f"leg_{n}_{s}", "hips" if i == 0 else f"leg_{('up', 'low')[i - 1]}_{s}", q[i], q[i + 1], 3.2 if i == 0 else 1.6, k)
        long, chord = a["wing"][:2]
        sh = np.array([a["shoulder"][0] * k, *a["shoulder"][1:]], float)
        add(f"arm_{s}", None, sh)
        add(f"fore_{s}", None, sh + [.25 * long * k, 0, -.16 * chord])
        add(f"hand_{s}", None, sh + [.48 * long * k, 0, .20 * chord])
    names = [q[0] for q in bones]
    axis = (sp[1] - t[0]) / np.linalg.norm(sp[1] - t[0])
    high = np.cross(axis, [1., 0, 0])
    high *= np.sign(high[1])
    vs, fs, ns, js, ws, cs, o = [], [], [], [], [], [], 0
    for p, g in all_:
        beak = name == "owl" and len(p) == 35 or name == "chickadee" and len(p) == 25
        p, g = smooth(p, g, 2)
        if beak:
            b.solid(p, g, a["beak"][2], names.index("head"), .35)
            continue
        j, w = weights(p, g, hold, 7)
        vs.append(p), fs.append(g + o), ns.append(normals(p, g)), js.append(np.array([names.index(n) for n in hold])[j]), ws.append(w)
        o += len(p)
    v, f, n, j, w = (np.concatenate(q) for q in (vs, fs, ns, js, ws))
    c = Coat(v, n)
    c.h = n @ high  # +1 along its back, -1 underneath
    a["coat"](c)
    if a["beak"][2] and name not in ("owl", "chickadee"):
        z, y, col = a["beak"]
        c.on(ss(z - .4, z + .6, v[:, 2]) * (v[:, 1] > y) * (1 if name != 'grouse' else ss(3.6, 2.8, c.x) * ss(88.4, 87.6, v[:, 1])), col, 0, 0, 1)
    if name == "raven":
        c.on(ss(27, 24.5, v[:, 1]) * (v[:, 2] > 3), (.016, .015, .016), 0, 0, 1)
    along = v @ axis
    out = v - np.outer(along, axis)
    uv = np.c_[along, np.arctan2(v[:, 0], (v - sp[1]) @ high + 6) * 9] * a["scale"]
    lie = -np.tile(axis, (len(v), 1))
    lie -= n * (lie * n).sum(1, keepdims=True)
    lie /= np.maximum(np.linalg.norm(lie, axis=1, keepdims=True), 1e-9)
    b.add(0, v, f, n, np.c_[c.c, np.clip(c.long, 0, 1)], np.c_[c.dark, np.clip(c.bare, 0, 1)], j, w, uv, lie)
    x, y, z, r, iris = a["eye"]
    for k in (1, -1):
        if a.get("forward"):
            q = out_to(v, f, np.array([x * k, y, 12.]), (0., 0., 1.))
            e = ball([x * k, y, q[2] - r * .55], r, [k * .28, .04, .95])
        else:
            q = out_to(v, f, np.array([0., y, z]), (float(k), 0., 0.))
            e = ball([k * ((abs(q[0]) if q is not None else x) - r * .5), y, z], r, [k * .95, .08, .28])
        b.solid(e[0], e[1], iris, names.index("head"), .06, e[2], 1)
    wings(a, b, names)
    lift = a.get("lift", 0)
    for q in b.parts:
        for p in q:
            p["v"] = p["v"] + [0, lift, 0]
    os.makedirs(f"{folder}/out", exist_ok=True)
    bars = a.get("bars", ((0, 0, 0), 0, 0))
    b.write(f"{folder}/out/{name}.bin", [[q, p, ((np.array(at) + [0, lift, 0]) * a["scale"]).tolist()] for q, p, at in bones], a["scale"],
        dict(kind="bird", fur=.0, fine=a["fluffy"], gloss=a["gloss"], bars=[*bars[0], bars[1]], nose=[0, (sp[-1][1] + lift) * a["scale"], sp[-1][2] * a["scale"]]))
    print(name, *[sum(len(p["f"]) for p in q) for q in b.parts], "triangles,", len(bones), "bones")


if __name__ == "__main__":
    for q in sys.argv[2:] or list(B):
        make(q, sys.argv[1])
