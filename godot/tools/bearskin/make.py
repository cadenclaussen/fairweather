"""Works out how the bear's hide moves when Wren takes it (scripts/skinning.gd), once and for all, so that nothing can go wrong in the
game: the flap he pulls back over its spine, and the whole hide he throws over his shoulders. Writes assets/made/bearskin.bin.
  python tools/bearskin/make.py /some/folder/dead.f32      (written by dead.gd; needs numpy and scipy; about a minute)
  With "flap" or "hide" after it only that part is worked out again, and the other is taken from the last time.
The space is his: X to his right, which is towards the bear's head, Y up, Z towards him. He kneels behind its back. If the bear lies on
its other side the game mirrors the flap."""
import os
import subprocess
import sys
import numpy as np
from scipy.spatial import cKDTree
from scipy.spatial.transform import Rotation as R, Slerp

FPS, SUB = 30, 12
ALONG = .10                       # where the middle of the flap is, along the bear
Z0, Z1 = -.40, .22                # the flap on the standing bear: from here to here along it,
A0, A1, MID = 95., -10., .60      # and from this angle round its body to this one, about a line this high
OUT = 'assets/made/bearskin.bin'
PART = sys.argv[2] if len(sys.argv) > 2 else ''
if not PART:                      # both at the same time
    two = [subprocess.Popen([sys.executable, __file__, sys.argv[1], w, 'alone']) for w in ('flap', 'hide')]
    if any([q.wait() for q in two]): sys.exit(1)
KEPT = sys.argv[1] + '.%s.npz'
a = np.fromfile(sys.argv[1], 'f4').reshape(-1, 13).astype(float)
P = np.c_[-(a[:, 2] - ALONG), a[:, 1], a[:, 0]]
N = np.c_[-a[:, 5], a[:, 4], a[:, 3]]
S, HAIR, DYE = a[:, 6:9], a[:, 9], a[:, 10:13]
tree = cKDTree(P)
ANG = np.degrees(np.arctan2(S[:, 0], S[:, 1] - MID))

def ss(x, a=0., b=1.):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)

def body(p, gap):
    """Out of the bear, and out of the ground"""
    d, i = tree.query(p, k=4)
    w = 1 / (d + .004) ** 2
    w /= w.sum(1, keepdims=True)
    n = (N[i] * w[..., None]).sum(1)
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
    deep = gap - ((p - (P[i] * w[..., None]).sum(1)) * n).sum(1)
    hit = (deep > 0) & (d[:, 0] < .25)
    p = p + n * (deep * hit)[:, None]
    low = np.maximum(0, gap * .6 - p[:, 1])
    p[:, 1] += low
    return p, hit | (low > 0)

class Cloth:
    """A grid of points held at their distances: along, across, slantwise, and weakly over two so that it does not fold sharply"""
    def __init__(self, p, stiff=.30):
        self.s = p.shape[:2]
        self.p, self.old = p.reshape(-1, 3).copy(), p.reshape(-1, 3).copy()
        self.w = np.ones(len(self.p))
        n = np.arange(len(self.p)).reshape(self.s)
        self.links = []
        def add(i, j, much, only_out=False):
            for k in (0, 1):
                pass
            self.links.append((i.ravel(), j.ravel(), np.linalg.norm(self.p[i.ravel()] - self.p[j.ravel()], axis=1), much, only_out))
        for k in (0, 1):
            add(n[k:-1:2, :], n[k + 1::2, :], 1.)
            add(n[:, k:-1:2], n[:, k + 1::2], 1.)
        for k in (0, 1):
            add(n[k:-1:2, :-1], n[k + 1::2, 1:], .5)
            add(n[k:-1:2, 1:], n[k + 1::2, :-1], .5)
        for far in (2, 4):
            for k in range(2 * far):
                m = np.arange(k, self.s[0] - far, 2 * far)
                if len(m): add(n[m, :], n[m + far, :], stiff)
                m = np.arange(k, self.s[1] - far, 2 * far)
                if len(m): add(n[:, m], n[:, m + far], stiff)
    def step(self, h, pins, solid, force=None, drag=.996, rounds=14):
        v = (self.p - self.old) * drag
        self.old = self.p.copy()
        g = np.array([0, -9.8, 0]) if force is None else force
        self.p = self.p + v + g * h * h
        w = self.w.copy()
        w[pins[0]] = 0
        self.p[pins[0]] = pins[1]
        for r in range(rounds):
            for i, j, l, much, _ in self.links:
                d = self.p[j] - self.p[i]
                far = np.linalg.norm(d, axis=1) + 1e-9
                ww = w[i] + w[j]
                k = (far - l) / far * much / np.maximum(ww, 1e-6) * (ww > 0)
                self.p[i] += d * (k * w[i])[:, None]
                self.p[j] -= d * (k * w[j])[:, None]
            if r % 4 == 3 or r == rounds - 1:
                q, hit = solid(self.p)
                self.p = np.where((w > 0)[:, None], q, self.p)
                self.old = np.where((hit & (w > 0))[:, None], self.old + (self.p - self.old) * .35, self.old)

def frame(y, x):
    y = np.array(y, float); y /= np.linalg.norm(y)
    x = np.array(x, float); x -= y * (x @ y); x /= np.linalg.norm(x)
    return np.c_[x, y, np.cross(x, y)]

def path(keys, t):
    """Through every key without stopping: [seconds, value...]"""
    from scipy.interpolate import PchipInterpolator
    k = np.array([q[0] for q in keys], float)
    return PchipInterpolator(k, np.array([q[1] for q in keys], float), axis=0)(np.clip(t, k[0], k[-1]))

def turns(keys, t):
    k = [q[0] for q in keys]
    t = np.clip(t, k[0], k[-1])
    i = min(np.searchsorted(k, t, side='right') - 1, len(k) - 2)
    u = float(ss(t, k[i], k[i + 1]))
    return Slerp([0, 1], R.from_matrix([keys[i][1], keys[i + 1][1]]))(u).as_matrix()

mirror = np.diag([-1., 1, 1])
def other(m):  # the same turn for his left hand: the thumb points the other way, and so does the palm's side of the space
    b = mirror @ m
    return np.c_[b[:, 0], b[:, 1], np.cross(b[:, 0], b[:, 1])]

def write(name, rest_extra, frames, front, eyes, hands):
    f = np.array(frames, 'f4')
    np.savez(KEPT % name, f=f, front=np.array(front, 'f4'), eyes=np.array(eyes, 'f4'), hands=np.array(hands, 'f4'), size=rest_extra)
    d = np.linalg.norm(np.diff(f, axis=0), axis=-1)
    print(name, f.shape, 'fastest %.3f m in a frame, sharpest change %.3f' % (d.max(), np.abs(np.diff(f, 2, axis=0)).max()))

# ---------- the flap

NU, NV = 38, 36
uu, vv = np.linspace(0, 1, NU), np.linspace(0, 1, NV)
rest = np.zeros((NU, NV, 3)); nrm = np.zeros_like(rest)
trunk = np.where((np.hypot(S[:, 0], S[:, 1] - MID) > .10) & (S[:, 1] > .30))[0]
near = cKDTree(np.c_[S[trunk, 2] / .05, ANG[trunk] / 9.])
for i, u in enumerate(uu):
    for j, v in enumerate(vv):
        d, k = near.query([(Z0 + (Z1 - Z0) * u) / .05, (A0 + (A1 - A0) * v) / 9.], k=14)
        w = np.exp(-(d / max(d[5], .5)) ** 2); w /= w.sum()
        q = trunk[k]
        # a plane through them, so that it neither shrinks nor steps
        A = np.c_[np.ones(14), S[q, 2] / .05 - (Z0 + (Z1 - Z0) * u) / .05, ANG[q] / 9. - (A0 + (A1 - A0) * v) / 9.] * np.sqrt(w)[:, None]
        rest[i, j] = np.linalg.lstsq(A, P[q] * np.sqrt(w)[:, None], rcond=None)[0][0]
        nrm[i, j] = (N[q] * w[:, None]).sum(0)
nrm /= np.linalg.norm(nrm, axis=-1, keepdims=True)
tapers = lambda u: ss(u, .02, .24) * ss(u, .98, .76)
GRIPS = [.30, .70]                # left hand, right hand
arc = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(rest[NU // 2], axis=0), axis=1))])
FRONT = [[0, .035], [.35, .05], [1.25, .24], [1.6, .25], [2.45, .39], [2.8, .40], [3.7, .52], [4.3, .53]]
LONG1 = 4.3
def surf(u, v, what=rest):
    x, y = u * (NU - 1), v * (NV - 1)
    i, j = min(int(x), NU - 2), min(int(y), NV - 2)
    x -= i; y -= j
    return (what[i, j] * (1 - x) + what[i + 1, j] * x) * (1 - y) + (what[i, j + 1] * (1 - x) + what[i + 1, j + 1] * x) * y
def hand1(k, t):
    f = float(path(FRONT, t)) * float(tapers(GRIPS[k]))
    h = surf(GRIPS[k], f)
    n = surf(GRIPS[k], f, nrm); n /= np.linalg.norm(n)
    along = surf(GRIPS[k], max(f - .03, 0)) - surf(GRIPS[k], f + .03); along /= np.linalg.norm(along)
    along -= n * (n @ along)
    free = np.interp(f, vv, arc)
    turn = np.radians(131) * ss(f, .02, .40)
    p = h + free * .90 * (np.cos(turn) * along + np.sin(turn) * n) + n * .012
    p[0] += (-1, 1)[k] * .02 * ss(f, .1, .6)
    y = [-1, .10, -.12 - .1 * ss(f, .2, .6)]
    x = [.22, .12 - .30 * ss(f, .10, .55), .80]  # nearly flat, or he would look along his hands and see only the wrists
    m = frame(y, x)
    return p, (m if k else other(m))
c = Cloth(rest)
lift = ss(np.arange(NV), 0, 2)
frames, front, eyes, hands = [], [], [], []
n = int(LONG1 * FPS) + 1 if PART == 'flap' else 0
UV = np.stack(np.meshgrid(uu, vv, indexing='ij'), -1).reshape(-1, 2)
for fr in range(n):
    for s in range(SUB if fr else 1):
        t = (fr - 1 + (s + 1) / SUB) / FPS if fr else 0.
        f = float(path(FRONT, t))
        held = UV[:, 1] > f * tapers(UV[:, 0]) + .012
        idx = list(np.where(held)[0]); pos = list(rest.reshape(-1, 3)[held])
        for k in (0, 1):
            p, m = hand1(k, t)
            for i in np.where(np.abs(uu - GRIPS[k]) < .068)[0]:
                x = (uu[i] - GRIPS[k]) * (arc[-1] * 0 + np.linalg.norm(rest[-1, 0] - rest[0, 0]))
                q = i * NV
                if q in idx: continue
                idx.append(q); pos.append(p + m[:, 1] * x * (1 if m[0, 1] > 0 else -1))
        c.step(1 / FPS / SUB, (np.array(idx), np.array(pos)), lambda p: body(p, .048), rounds=22)
    frames.append(c.p.reshape(NU, NV, 3).copy()); front.append(f)
    lean = float(path([[0, 0], [.35, 0], [1.25, .6], [1.6, .55], [2.45, .85], [2.8, .8], [3.7, 1], [4.3, 1]], t))
    eyes.append([0, 1.00 + .13 * lean, .80 + .36 * lean, -.77 - .19 * lean])
    hands.append([np.r_[p, R.from_matrix(m).as_quat()] for p, m in (hand1(0, t), hand1(1, t))])
if n: write('flap', np.r_[NU, NV], frames, front, eyes, hands)

# ---------- the whole hide. It lies with its raw side up, as it came off: so the fur is outside once it has gone over his head

MU, MV, WIDE, LONG = 50, 44, 1.30, 1.16
x, z = np.linspace(-WIDE / 2, WIDE / 2, MU), np.linspace(0, LONG, MV)
start = np.stack([np.repeat(x[:, None], MV, 1), np.full((MU, MV), .74), .66 - np.repeat(z[None], MU, 0)], -1)
c = Cloth(start, .12)
for i in range(3 * FPS if PART == 'hide' else 0):
    for s in range(6):
        row = np.arange(MU) * MV            # its near edge stays within his reach
        c.step(1 / FPS / 6, (row, np.c_[x * .97, np.full(MU, .68 - .02 * (i > 60)), np.full(MU, .60)]) if i < 85 else (np.array([], int), np.zeros((0, 3))), lambda p: body(p, .055), drag=.985, rounds=10)
rest2 = c.p.reshape(MU, MV, 3).copy()
c.old = c.p.copy()
GU = [.25, .75]
g0 = [rest2[int(round(g * (MU - 1))), 0] for g in GU]
e0 = (g0[1] * [1, 1, 1] + g0[0] * [-1, 1, 1]) / 2
T_UP, T_OVER, T_BACK, T_DOWN, LONG2 = 1.45, 2.10, 2.50, 3.55, 4.4
RIGHT = [[0, e0], [.25, e0 + [0, .02, .01]], [.85, [.32, .98, .70]], [T_UP, [.35, 1.36, .70]], [1.70, [.36, 1.42, .72]], [T_OVER, [.34, 1.53, 1.02]], [T_BACK, [.27, 1.38, 1.44]],
         [2.78, [.27, 1.12, 1.42]], [3.05, [.31, 1.05, 1.16]], [T_DOWN, [.13, .97, .84]], [LONG2, [.115, .95, .84]]]
TURNS = [[0, frame([-1, 0, -.1], [.15, .35, .9])], [.85, frame([-1, .05, -.1], [.2, -.45, .85])], [T_UP, frame([-1, .1, -.1], [.2, -.95, .30])], [T_OVER, frame([-1, .1, 0], [.35, -.8, -.45])],
         [T_BACK, frame([-.8, .5, .2], [.45, -.45, -.75])], [3.05, frame([-.3, .9, -.2], [.75, -.55, -.2])], [T_DOWN, frame([-.25, .92, -.30], [.80, -.05, .60])], [LONG2, frame([-.25, .92, -.30], [.80, -.08, .60])]]
EYE = [[0, [0, 1.04, .98, -.80]], [.25, [0, 1.04, .98, -.80]], [.85, [0, 1.14, 1.09, -.42]], [T_UP, [0, 1.22, 1.12, -.10]], [1.70, [0, 1.22, 1.12, -.08]], [T_OVER, [0, 1.16, 1.12, -.30]], [T_BACK, [0, 1.17, 1.12, -.42]],
       [3.0, [0, 1.20, 1.12, -.40]], [T_DOWN, [0, 1.22, 1.12, -.56]], [LONG2, [0, 1.22, 1.12, -.56]]]
def hand2(k, t):
    t = max(0, t - (.045 if k == 0 else 0) * (t < LONG2 - .3))
    p, m = path(RIGHT, t), turns(TURNS, t)
    if k: return p, m
    return np.r_[-p[0], p[1:]], other(m)
def seg(p, a, b, r):
    a, b = np.array(a, float), np.array(b, float)
    d = b - a
    k = np.clip(((p - a) * d).sum(1) / (d * d).sum(), 0, 1)
    v = p - (a + k[:, None] * d)
    l = np.linalg.norm(v, axis=1) + 1e-9
    hit = l < r
    return p + v * ((r - l) / l * hit)[:, None], hit
def him(p, e, t):
    q, h = body(p, .050)
    head = np.array([0, e[1] + .02, e[2] + .085])
    for a_, b_, r in ((head + [0, .03, 0], head - [0, .10, 0], .155), ([-.17, e[1] - .27, e[2] + .13], [.17, e[1] - .27, e[2] + .13], .085), ([-.08, e[1] - .40, e[2] + .12], [-.08, .30, e[2] + .16], .15), ([.08, e[1] - .40, e[2] + .12], [.08, .30, e[2] + .16], .15)):
        q, g = seg(q, a_, b_, r)
        h = h | g
    return q, h
frames, front, eyes, hands = [], [], [], []
n = int(LONG2 * FPS) + 1 if PART == 'hide' else 0
for fr in range(n):
    for s in range(SUB if fr else 1):
        t = (fr - 1 + (s + 1) / SUB) / FPS if fr else 0.
        e = path(EYE, t)
        idx, pos = [], []
        for k in (0, 1):
            p, m = hand2(k, t)
            shut = ss(t, 0, .25)
            for i in np.where(np.abs(np.linspace(0, 1, MU) - GU[k]) < .036)[0]:
                off = (np.linspace(0, 1, MU)[i] - GU[k]) * WIDE
                goal = p + m[:, 1] * off * (-1 if k else 1)
                goal = goal + (m[:, 0] * .056 + np.array([0, -.012, .012])) * ss(t, 2.8, T_DOWN)   # in front his fists stand out of it
                idx.append(i * MV); pos.append(rest2[i, 0] * (1 - shut) + goal * shut)
        # the throw: it flies up over his head and falls behind him
        force = np.tile([0., -9.8, 0.], (MU * MV, 1))
        fling = ss(t, 1.72, 1.95) * (1 - ss(t, 2.45, 2.75))
        ahead = c.p[:, 2] < e[2] + .16
        top = e[1] + .30
        force[:, 1] += fling * (30 * ahead * (c.p[:, 1] < top) - 0)
        force[:, 2] += fling * 40 * (c.p[:, 1] > e[1] - .05) + fling * 10
        c.step(1 / FPS / SUB, (np.array(idx), np.array(pos)), lambda p: him(p, e, t), force, drag=.992)
    frames.append(c.p.reshape(MU, MV, 3).copy()); front.append(0.); eyes.append(e)
    hands.append([np.r_[p, R.from_matrix(m).as_quat()] for p, m in (hand2(0, t), hand2(1, t))])
    if fr % 6 == 0:
        q = c.p.reshape(MU, MV, 3); mid = q[MU // 2]
        cover = ((np.abs(c.p[:, 0]) < .3) & (np.abs(c.p[:, 1] - e[1]) < .3) & (c.p[:, 2] < e[2])).sum()
        print('%.1f s  hem %s  middle %s  before his face %d' % (t, mid[-1].round(2), mid[MV // 2].round(2), cover))
if n: write('hide', np.r_[MU, MV], frames, front, eyes, hands)

# what the whole hide looks like: the colour and the hair of the bear's back and sides
cu, cv = np.meshgrid(np.linspace(0, 1, MU), np.linspace(0, 1, MV), indexing='ij')
zz, an = .45 - cu * 1.0, 105 - cv * 210       # along the bear, and round it from one side to the other
r = .33
at = np.stack([np.sin(np.radians(an)) * r, MID + np.cos(np.radians(an)) * r, zz], -1).reshape(-1, 3)
d, k = cKDTree(S).query(at, k=6)
w = 1 / (d + .01); w /= w.sum(1, keepdims=True)
looks = np.c_[at, (DYE[k] * w[..., None]).sum(1), (HAIR[k] * w).sum(1)].astype('f4')

if len(sys.argv) > 3: sys.exit()
with open(OUT, 'wb') as f:
    for name in ('flap', 'hide'):
        q = np.load(KEPT % name)
        np.array([len(q['f']), *q['size']], '<i4').tofile(f)
        for w in ('f', 'front', 'eyes', 'hands'): q[w].astype('<f4').tofile(f)
    looks.tofile(f)
    np.array([ALONG, Z0, Z1, A0, A1, MID], '<f4').tofile(f)
