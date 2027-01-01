"""Lays Wren's blanket, once over the empty bed and once over Wren, for the night of the open day (scripts/bed.gd). Writes assets/made/bed.bin.
  python tools/bed/make.py      (from godot/; needs numpy; about half a minute)
The space is the bed's: his eyes are over (0, 0), his feet towards -Z, X to his right, and the boughs are TOP high.
It is cloth: points held at their distances, which fall and lie on what is under them. The frames: 0 the empty bed; 1 over him, breathed out; 2 breathed in;
from 3 on he stretches his bent leg."""
import os, subprocess, sys, tempfile
import numpy as np
TOP, WIDE, LONG, D = .115, 1.50, 1.98, .025
NX, NZ = int(WIDE / D) + 1, int(LONG / D) + 1
LEGS = 16
H = 1 / 120.
rng = np.random.default_rng(5)

def ss(x):
    x = np.clip(x, 0, 1)
    return x * x * (3 - 2 * x)

def him(inn=0., leg=0.):
    """What he is made of: [from, to, how thick there and there]. `inn`: breathed in, `leg`: his bent leg is stretched out"""
    b, k = .016 * inn, ss(leg)
    knee = np.array([.15 - .02 * k, .435 - .215 * k, -1.20 - .07 * k])
    heel = np.array([.13, .165, -1.47 - .17 * k])
    toe = np.array([.155 + .02 * k, .175 + .16 * k, -1.72 - .01 * k])
    out = [[(-.085, TOP + .120 + b, -.26), (-.08, TOP + .115 + b * .6, -.78), .122, .116], [(.085, TOP + .120 + b, -.26), (.08, TOP + .115 + b * .6, -.78), .122, .116],
           [(-.12, TOP + .11, -.14), (.12, TOP + .11, -.14), .10, .10],
           [(-.255, TOP + .09, -.20), (-.335, TOP + .07, -.50), .068, .056], [(.255, TOP + .09, -.20), (.330, TOP + .07, -.50), .068, .056],
           [(-.335, TOP + .07, -.50), (-.07, TOP + .235 + b, -.60), .052, .048], [(.330, TOP + .07, -.50), (.085, TOP + .225 + b, -.68), .052, .048],
           [(-.095, TOP + .095, -.80), (-.125, TOP + .105, -1.27), .095, .070], [(-.125, TOP + .105, -1.27), (-.135, TOP + .065, -1.66), .066, .056],
           [(-.135, TOP + .065, -1.66), (-.195, TOP + .245, -1.73), .056, .046],
           [(.095, TOP + .095, -.80), knee, .095, .072], [knee, heel, .068, .056], [heel, toe, .056, .046]]
    return [(np.array(a, float), np.array(c, float), r, q) for a, c, r, q in out]

def ground(p):
    """The boughs and the under blanket: softly rounded at the sides, and the snow round them"""
    x = np.abs(p[:, 0]); z = p[:, 2]
    e = np.minimum(.52 - x, np.minimum(z + 2.02, .40 - z))
    return TOP * ss(e / .11 + .1) + .003 * np.sin(p[:, 0] * 9 + 1.) * np.sin(z * 4.)

class Cloth:
    def __init__(self, p):
        self.p, self.old = p.reshape(-1, 3).copy(), p.reshape(-1, 3).copy()
        gx, gz = np.meshgrid(np.arange(NX) * D, np.arange(NZ) * D)
        flat = np.c_[gx.ravel(), gz.ravel()]
        n = np.arange(NX * NZ).reshape(NZ, NX)
        self.links = []
        def add(i, j, much):
            i, j = i.ravel(), j.ravel()
            self.links.append((i, j, np.linalg.norm(flat[i] - flat[j], axis=1), much))
        for k in (0, 1):
            add(n[k:-1:2], n[k + 1::2], 1.); add(n[:, k:-1:2], n[:, k + 1::2], 1.)
        for k in (0, 1):
            add(n[k:-1:2, :-1], n[k + 1::2, 1:], .35); add(n[k:-1:2, 1:], n[k + 1::2, :-1], .35)
        for k in range(6):
            m = np.arange(k, NZ - 3, 6); add(n[m], n[m + 3], .22)
            m = np.arange(k, NX - 3, 6); add(n[:, m], n[:, m + 3], .22)
    def step(self, body, pins=None, drag=.985, rounds=10):
        v = np.clip((self.p - self.old) * drag, -.02, .02)
        self.old = self.p.copy()
        self.p = self.p + v + np.array([0, -9.8 * H * H, 0])
        for go in range(rounds):
            for i, j, far, much in self.links:
                d = self.p[j] - self.p[i]
                l = np.linalg.norm(d, axis=1)
                d *= (.5 * much * (l - far) / (l + 1e-9))[:, None]
                self.p[i] += d; self.p[j] -= d
            if pins: self.p[pins[0]] = pins[1]
            if go % 3 == 2 or go == rounds - 1: self.out(body)
    def out(self, body):
        hit = np.zeros(len(self.p), bool)
        for a, c, r, q in body:
            d = c - a
            t = np.clip((self.p - a) @ d / (d @ d), 0, 1)
            to = self.p - (a + t[:, None] * d)
            l = np.linalg.norm(to, axis=1)
            deep = r + (q - r) * t + .008 - l
            k = deep > 0
            self.p[k] += to[k] / l[k, None] * deep[k, None]
            hit |= k
        g = ground(self.p) + .008
        k = self.p[:, 1] < g
        self.p[k, 1] = g[k]
        hit |= k
        self.old[hit] = self.p[hit] - (self.p[hit] - self.old[hit]) * .25   # it does not slide far

def start(high, tight, wavy=1.):
    """Held out over him a little gathered, so that it falls into folds"""
    u, v = np.meshgrid(np.linspace(-.5, .5, NX), np.linspace(0, 1, NZ))
    x = u * WIDE * tight + .012 * np.sin(v * 9 + 1)
    z = .035 - v * LONG * tight
    y = high + wavy * .030 * np.sin(u * 31 + 3 * np.sin(v * 5.)) * (.4 + v) + wavy * .022 * np.sin(v * 27 + 2 * np.sin(u * 7)) + rng.normal(0, .002, u.shape)
    if wavy < 1.:                                       # a few long creases, where it was not pulled flat
        for a, b, s, w, t in [(.35, .3, .5, .035, .020), (-.2, .62, -.35, .030, .016), (.1, .85, .15, .04, .014), (-.35, .2, 1.2, .03, .012)]:
            y += t * np.exp(-(((u - a) * s + (v - b)) / w) ** 2) * np.exp(-((u - a) / .35) ** 2)
    return np.stack([x, y, z], -1)

def empty():
    c = Cloth(start(TOP + .06, .988, .12))
    for i in range(360): c.step([], drag=.97)
    return [c.p]

def over():
    c = Cloth(start(TOP + .50, .955))
    for i in range(420): c.step(him(), drag=.975)
    top = np.arange(NX)
    pins = (top, c.p[top].copy())                       # he holds it at his chin
    for i in range(120): c.step(him(), pins, drag=.95)
    out = [c.p.copy()]
    keep = c.p.copy(), c.old.copy()
    for i in range(90): c.step(him(ss(i / 60.)), pins, drag=.93)
    out.append(c.p.copy())
    c.p, c.old = keep
    for f in range(LEGS):
        for i in range(12): c.step(him(0, (f * 12 + i + 1) / (12. * (LEGS - 4))), pins, drag=.96)
        out.append(c.p.copy())
    return out

if __name__ == '__main__':
    if len(sys.argv) > 2:
        np.save(sys.argv[2], np.array({'empty': empty, 'over': over}[sys.argv[1]]())); sys.exit()
    t = tempfile.mkdtemp()
    two = [subprocess.Popen([sys.executable, __file__, w, '%s/%s.npy' % (t, w)]) for w in ('empty', 'over')]
    if any([q.wait() for q in two]): sys.exit(1)
    f = np.concatenate([np.load(t + '/empty.npy'), np.load(t + '/over.npy')]).astype('<f4')
    with open('assets/made/bed.bin', 'wb') as o:
        np.array([NX, NZ, len(f)], '<i4').tofile(o); f.tofile(o)
    b = him()
    print(f.shape, 'highest %.3f, lowest %.3f' % (f[1][:, 1].max(), f[1][:, 1].min()), 'top edge', f[1].reshape(NZ, NX, 3)[0, [0, 15, 30, 45, 60]].round(2).tolist(), os.path.getsize('assets/made/bed.bin'))
    print('moves between frames', [round(float(np.abs(f[i + 1] - f[i]).max()), 3) for i in range(1, len(f) - 1)])
