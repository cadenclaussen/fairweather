"""Makes the boards beside the three signal fires (scripts/signal_fires.gd): station boards with worn white paint, lettered with a brush, and three
marks for the three fires, with the one that stands here filled in.
Run it from godot/: python tools/signal/board.py , then import. The wood is assets/textures/weathered_brown_planks (assets/CREDITS.md)."""
import glob, random
import numpy as np
from PIL import Image
from scipy import ndimage as nd

W, H = 1536, 1024 # 0.72 x 0.48 m
LINES = [("SIGNAL FIRE", 120, 140), ("ONE FIRE IS A CAMP", 390, 88), ("THREE CALL FOR HELP", 548, 88), ("LIGHT ALL THREE", 718, 86)]
S = {
    "A": (.62, [[(0, 1), (.31, 0)], [(.31, 0), (.62, 1)], [(.12, .64), (.51, .64)]]),
    "C": (.52, [[(.52, .12), (.30, 0), (.06, .14), (0, .5), (.06, .86), (.30, 1), (.52, .88)]]),
    "E": (.46, [[(0, 0), (0, 1)], [(0, 0), (.46, 0)], [(0, .5), (.38, .5)], [(0, 1), (.46, 1)]]),
    "F": (.46, [[(0, 0), (0, 1)], [(0, 0), (.46, 0)], [(0, .5), (.38, .5)]]),
    "G": (.58, [[(.55, .12), (.32, 0), (.06, .14), (0, .5), (.06, .86), (.32, 1), (.58, .86), (.58, .54), (.34, .54)]]),
    "H": (.54, [[(0, 0), (0, 1)], [(.54, 0), (.54, 1)], [(0, .5), (.54, .5)]]),
    "I": (.02, [[(0, 0), (0, 1)]]),
    "L": (.44, [[(0, 0), (0, 1)], [(0, 1), (.44, 1)]]),
    "M": (.70, [[(0, 1), (.03, 0)], [(.03, 0), (.35, .62)], [(.35, .62), (.67, 0)], [(.67, 0), (.70, 1)]]),
    "N": (.55, [[(0, 1), (0, 0)], [(0, 0), (.55, 1)], [(.55, 1), (.55, 0)]]),
    "O": (.60, [[(.30, 0), (.06, .14), (0, .5), (.06, .86), (.30, 1), (.54, .86), (.60, .5), (.54, .14), (.30, 0)]]),
    "P": (.48, [[(0, 0), (0, 1)], [(0, 0), (.34, .02), (.48, .14), (.48, .38), (.34, .52), (0, .54)]]),
    "R": (.52, [[(0, 0), (0, 1)], [(0, 0), (.34, .02), (.48, .14), (.48, .38), (.34, .52), (0, .54)], [(.18, .54), (.52, 1)]]),
    "S": (.48, [[(.46, .12), (.26, 0), (.05, .10), (.03, .32), (.24, .47), (.44, .62), (.46, .86), (.24, 1), (0, .88)]]),
    "T": (.56, [[(.28, 0), (.28, 1)], [(0, 0), (.56, 0)]]),
}

def noise(rng, sy, sx):
    n = nd.gaussian_filter(rng.standard_normal((H, W)), (sy, sx), mode="wrap")
    return (n - n.mean()) / n.std()

def smooth(line): # a brush goes round corners
    p = np.array(line, float)
    if len(p) < 3:
        return p
    for _ in range(3):
        q = [p[0]]
        for a, b in zip(p[:-1], p[1:]):
            q += [a * .75 + b * .25, a * .25 + b * .75]
        p = np.array(q + [p[-1]])
    return p

plank = Image.open(glob.glob("assets/textures/weathered_brown_planks/*diff*.jpg")[0]).convert("RGB")
a = np.asarray(plank.resize((2048, 2048))).astype(float) / 255
if np.abs(np.diff(a.mean(2), axis=0)).mean() < np.abs(np.diff(a.mean(2), axis=1)).mean():
    a = a.transpose(1, 0, 2)
y, x = np.mgrid[0:H, 0:W].astype(float)
for one in range(3):
    rng = np.random.default_rng(80 + one)
    dice = random.Random(17 + one)
    wood = np.asarray(Image.fromarray((a[200 + one * 300:200 + one * 300 + 760, 200:1736] * 255).astype("uint8")).resize((W, H), Image.BICUBIC)).astype(float) / 255
    grey = wood.mean(2)
    wood = wood * .45 + grey[..., None] * np.array([.58, .55, .51])
    grain = noise(rng, 1.3, 60) * .7 + noise(rng, 3, 120) * .5
    rim = np.minimum(np.minimum(x, W - x), np.minimum(y, H - y))
    seam = np.min([np.abs(y - H * k / 3) for k in (1, 2)], axis=0) # three boards side by side
    worn = noise(rng, 9, 34) * .45 + grain * .5 + noise(rng, 50, 140) * .45 + 1.5 * np.exp(-rim / 14.) + 1.2 * np.exp(-seam / 9.)
    middle = np.exp(-((x - W / 2) / 520) ** 4) # the paint has lasted best where the words are
    paint = np.clip((.92 + .55 * middle - worn) * 3.0, 0, 1)
    ink = np.zeros((H, W))
    def stroke(line, wide):
        p = smooth(line)
        long = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
        for (p0, p1), s in zip(zip(p[:-1], p[1:]), long):
            d = p1 - p0
            l = max(np.linalg.norm(d), 1e-6)
            lo = np.floor(np.minimum(p0, p1) - wide * 2).astype(int).clip(0)
            hi = np.ceil(np.maximum(p0, p1) + wide * 2).astype(int)
            box = np.s_[lo[1]:hi[1], lo[0]:hi[0]]
            r = np.stack([x[box] - p0[0], y[box] - p0[1]], -1)
            t = np.clip(r @ d / l ** 2, 0, 1)
            off = np.linalg.norm(r - t[..., None] * d, axis=-1)
            dry = 1 - .30 * (s + t * l) / (long[-1] + 60) # the brush runs dry
            ink[box] = np.maximum(ink[box], np.clip((wide - off) / 2.2, 0, 1) * dry)
    for text, top, tall in LINES:
        gap = tall * .26
        size = lambda c: .34 * tall if c == " " else S[c][0] * tall
        at = (W - sum(size(c) + gap for c in text) + gap) / 2 + dice.uniform(-10, 10)
        for c in text:
            if c != " ":
                up, lean, k = top + dice.uniform(-4, 4), dice.uniform(-.03, .03), dice.uniform(.96, 1.04)
                for s in S[c][1]:
                    stroke([(at + (q[0] + lean * (.5 - q[1])) * tall * k + dice.uniform(-2, 2), up + q[1] * tall * k + dice.uniform(-2, 2)) for q in s], tall * (.075 if tall > 110 else .098) * dice.uniform(.9, 1.1))
            at += size(c) + gap
    for k in range(3): # a flame for each fire, as somebody paints it: tongues of fire
        cx, cy = W / 2 + (k - 1) * 170, 905
        drop = [(cx + dx, cy + dy) for dx, dy in ((8, -72), (4, -40), (24, -22), (34, -34), (46, 14), (32, 50), (0, 60), (-32, 50), (-46, 12), (-34, -20), (-20, -6), (-14, -40), (8, -72))]
        stroke(drop, 7)
        if k == one:
            for t in np.linspace(.9, .05, 9):
                stroke([(cx + (px - cx) * t, cy + 14 + (py - cy - 14) * t) for px, py in drop], 8)
    ink *= np.clip(1.42 - .34 * np.clip(worn + .35 * noise(rng, 2, 14), 0, 3), 0, 1)
    white = np.array([.76, .77, .74]) * (1 + .035 * grain + .05 * noise(rng, 50, 90))[..., None]
    c = wood * (1 - paint[..., None]) + white * paint[..., None]
    c = c * (1 - ink[..., None]) + np.array([.055, .065, .085]) * ink[..., None]
    c *= (1 - .75 * np.exp(-(seam / 3.2) ** 2))[..., None]
    for sx in (.10, .90):
        for sy in (.10, .235, .43, .57, .765, .90):
            nx, ny = sx * W + dice.uniform(-8, 8), sy * H + dice.uniform(-6, 6)
            r = np.hypot(x - nx, y - ny)
            streak = np.exp(-((x - nx) / 5) ** 2) * np.clip((y - ny) / 8, 0, 1) * np.exp(-np.clip(y - ny, 0, None) / 38)
            k = np.clip(streak * .55 + np.exp(-(r / 13) ** 2) * .5, 0, 1)[..., None]
            c = c * (1 - k) + np.array([.30, .15, .07]) * k
            head = np.clip(8.5 - r, 0, 1)[..., None]
            c = c * (1 - head) + np.array([.17, .135, .115]) * head
    Image.fromarray((np.clip(c, 0, 1) * 255).astype("uint8")).save(f"assets/textures/signal_{one + 1}.png")
    high = paint * 1.0 + ink * .3 + grain * .35 - 7 * np.exp(-(seam / 3.2) ** 2)
    gy, gx = np.gradient(nd.gaussian_filter(high, .8))
    n = np.stack([-gx * .8, gy * .8, np.ones_like(gx)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    Image.fromarray(((n * .5 + .5) * 255).astype("uint8")).save(f"assets/textures/signal_{one + 1}_n.png")
