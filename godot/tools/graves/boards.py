"""Makes the three boards at the graves (scripts/graves.gd): station boards with worn white paint, a name cut in with a knife.
Run it from godot/: python tools/graves/boards.py . The wood is assets/textures/weathered_brown_planks (assets/CREDITS.md)."""
import glob, math, random
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

NAMES = ["MARTA", "ELIAS", "JONAS"]
W, H = 1280, 352 # a board of 0.62 x 0.17 m
# each letter as strokes of a knife, in a box 1 high; long straight cuts, since a knife cuts no curves
STROKES = {
    "A": (.62, [[(0, 1), (.31, 0)], [(.31, 0), (.62, 1)], [(.12, .64), (.51, .64)]]),
    "E": (.48, [[(0, 0), (0, 1)], [(0, 0), (.48, 0)], [(0, .5), (.38, .5)], [(0, 1), (.48, 1)]]),
    "I": (.02, [[(0, 0), (0, 1)]]),
    "J": (.42, [[(.42, 0), (.42, .76)], [(.42, .76), (.24, 1)], [(.24, 1), (0, .80)]]),
    "L": (.45, [[(0, 0), (0, 1)], [(0, 1), (.45, 1)]]),
    "M": (.70, [[(0, 1), (.04, 0)], [(.04, 0), (.35, .62)], [(.35, .62), (.66, 0)], [(.66, 0), (.70, 1)]]),
    "N": (.55, [[(0, 1), (0, 0)], [(0, 0), (.55, 1)], [(.55, 1), (.55, 0)]]),
    "O": (.58, [[(.20, 0), (.44, .03)], [(.44, .03), (.58, .42)], [(.58, .42), (.40, 1)], [(.40, 1), (.10, .92)], [(.10, .92), (0, .45)], [(0, .45), (.20, 0)]]),
    "R": (.52, [[(0, 0), (0, 1)], [(0, 0), (.42, .10)], [(.42, .10), (.44, .38)], [(.44, .38), (0, .52)], [(.08, .52), (.52, 1)]]),
    "S": (.46, [[(.46, .10), (.18, 0)], [(.18, 0), (0, .24)], [(0, .24), (.44, .64)], [(.44, .64), (.34, .95)], [(.34, .95), (0, .92)]]),
    "T": (.58, [[(.29, 0), (.29, 1)], [(0, 0), (.58, 0)]]),
}

def noise(rng, h, w, sy, sx):
    n = nd.gaussian_filter(rng.standard_normal((h, w)), (sy, sx), mode="wrap")
    return (n - n.mean()) / n.std()

plank = Image.open(glob.glob("assets/textures/weathered_brown_planks/*diff*.jpg")[0]).convert("RGB")
for i, name in enumerate(NAMES):
    rng = np.random.default_rng(40 + i)
    dice = random.Random(7 + i)
    # one plank of the picture, its grain along the board
    a = np.asarray(plank.resize((2048, 2048))).astype(float) / 255
    if np.abs(np.diff(a.mean(2), axis=0)).mean() < np.abs(np.diff(a.mean(2), axis=1)).mean():
        a = a.transpose(1, 0, 2)
    wood = np.asarray(Image.fromarray((a[300 + i * 420:300 + i * 420 + 180, 100:1380] * 255).astype("uint8")).resize((W, H), Image.BICUBIC)).astype(float) / 255
    grey = wood.mean(2)
    wood = wood * .45 + grey[..., None] * np.array([.58, .55, .51])
    grain = noise(rng, H, W, 1.3, 60) * .7 + noise(rng, H, W, 3, 120) * .5
    y, x = np.mgrid[0:H, 0:W]
    rim = np.minimum(np.minimum(x, W - x), np.minimum(y, H - y))
    worn = noise(rng, H, W, 9, 34) * .55 + grain * .55 + noise(rng, H, W, 40, 110) * .5 + 1.5 * np.exp(-rim / 14.)
    paint = np.clip((.78 - worn) * 3.2, 0, 1)
    white = np.array([.74, .75, .72]) * (1 + .035 * grain + .05 * noise(rng, H, W, 50, 90))[..., None]
    # the cuts: a V, deepest in the middle of a stroke, and it slips past the corner now and then
    big = 4
    im = Image.new("L", (W, H), 0)
    deep = np.zeros((H, W))
    tall = 168
    gap = 46
    wide = sum(STROKES[c][0] * tall for c in name) + gap * (len(name) - 1)
    at = (W - wide) / 2 + dice.uniform(-24, 24) - (90 if name == "JONAS" else 0) # the spectacles hang on its right
    for c in name:
        up = (H - tall) / 2 + dice.uniform(-11, 11)
        size = tall * dice.uniform(.93, 1.06)
        lean = dice.uniform(-.05, .05)
        for s in STROKES[c][1]:
            for go in range(2): # each cut was gone over more than once
                p = [np.array([at + (q[0] + lean * (.5 - q[1])) * size + dice.uniform(-3, 3), up + q[1] * size + dice.uniform(-3, 3)]) for q in s]
                d = (p[1] - p[0]) / np.linalg.norm(p[1] - p[0])
                p0, p1 = p[0] - d * dice.uniform(2, 9), p[1] + d * dice.uniform(3, 16)
                long = np.linalg.norm(p1 - p0)
                r = np.stack([x - p0[0], y - p0[1]], -1)
                t = np.clip(r @ d / long, 0, 1)
                off = np.linalg.norm(r - (t * long)[..., None] * d, axis=-1)
                half = dice.uniform(6.6, 8.6) * np.clip(np.minimum(t, 1 - t) * 7, .12, 1) ** .6
                deep = np.maximum(deep, np.clip(1 - off / np.maximum(half, .5), 0, 1))
        at += STROKES[c][0] * tall + gap
    near = nd.gaussian_filter((deep > 0).astype(float), 5)
    paint = paint * np.clip(1 - 2.2 * np.clip(near - .22 + .10 * noise(rng, H, W, 3, 6), 0, 1), 0, 1) # it chipped off along the cuts
    cut = np.clip(deep * 3, 0, 1)
    c = wood * (1 - paint[..., None]) + white * paint[..., None]
    raw = np.array([.40, .285, .175]) * (1 - .62 * deep)[..., None] * (1 + .10 * grain)[..., None]
    c = c * (1 - cut[..., None]) + raw * cut[..., None]
    for sx in (.13, .87): # nails, with rust below them
        for sy in (.27, .73):
            nx, ny = sx * W + dice.uniform(-8, 8), sy * H + dice.uniform(-6, 6)
            r = np.hypot(x - nx, y - ny)
            streak = np.exp(-((x - nx) / 5) ** 2) * np.clip((y - ny) / 8, 0, 1) * np.exp(-np.clip(y - ny, 0, None) / 38)
            k = np.clip(streak * .55 + np.exp(-(r / 13) ** 2) * .5, 0, 1)[..., None]
            c = c * (1 - k) + np.array([.30, .15, .07]) * k
            head = np.clip(8.5 - r, 0, 1)[..., None]
            c = c * (1 - head) + np.array([.17, .135, .115]) * head
    Image.fromarray((np.clip(c, 0, 1) * 255).astype("uint8")).save(f"assets/textures/grave_{i + 1}.png")
    high = paint * 1.0 + grain * .35 - deep * 11.0
    gy, gx = np.gradient(nd.gaussian_filter(high, .8))
    n = np.stack([-gx * .8, gy * .8, np.ones_like(gx)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    Image.fromarray(((n * .5 + .5) * 255).astype("uint8")).save(f"assets/textures/grave_{i + 1}_n.png")
