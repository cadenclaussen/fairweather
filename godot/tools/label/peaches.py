"""Draws the old paper label of the tinned peaches: assets/textures/peach_label.png
usage: python3 tools/label/peaches.py   (needs Pillow and numpy; run it from godot/)"""
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
W, H = 2048, 684
rng = np.random.default_rng(7)

def noise(w, h, cell, octaves=4):
    out = np.zeros((h, w)); amp = 1.0
    for o in range(octaves):
        c = max(2, int(cell / 2 ** o)); g = rng.random((h // c + 3, w // c + 3)).astype(np.float32)
        out += amp * np.asarray(Image.fromarray(g).resize(((w // c + 3) * c, (h // c + 3) * c), Image.BICUBIC))[:h, :w]; amp *= .5
    return (out - out.min()) / (out.max() - out.min())
def step(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

img = np.zeros((H, W, 3)) + np.array([.86, .78, .60])
Y, X = np.mgrid[0:H, 0:W].astype(float)

def put(mask, colour):
    global img; img = img * (1 - mask[..., None]) + np.asarray(colour) * mask[..., None]
def peach(cx, cy, r, tilt, seed):
    dx, dy = (X - cx) / r, (Y - cy) / r
    a = np.arctan2(dy, dx) - tilt; d = np.hypot(dx, dy * 1.04) / (1 + .035 * np.cos(2 * a) - .06 * np.exp(-((a + np.pi / 2) / .35) ** 2))
    z = np.sqrt(np.clip(1 - d * d, 0, 1)); light = np.clip(-.45 * dx - .55 * dy + .70 * z, 0, 1)
    blush = step(-.1, .9, dx * np.cos(tilt) * .8 + dy * .35 + .35 * (noise(W, H, 90)) )
    c = np.array([.96, .70, .27]) * (1 - blush[..., None]) + np.array([.80, .25, .12]) * blush[..., None]
    seam = np.exp(-((dx * np.cos(tilt) + dy * np.sin(tilt) + .28 * (1 - dy * dy) - .1) / .035) ** 2) * step(1, .8, d)
    c = c * (.42 + .75 * light[..., None]) * (1 - .35 * seam[..., None]) + .22 * (light ** 14)[..., None]
    c = c * (.94 + .12 * noise(W, H, 6, 2)[..., None]) # the fuzz, as a printer's dots
    shade = np.exp(-(((X - cx) / (r * 1.05)) ** 2 + ((Y - cy - r * .93) / (r * .22)) ** 2) * 1.6) * .45
    put(shade, [.25, .16, .08]); put(step(1.0, 1 - 2.2 / r, d), c)
def leaf(cx, cy, long, wide, turn):
    u = ((X - cx) * np.cos(turn) + (Y - cy) * np.sin(turn)) / long; v = (-(X - cx) * np.sin(turn) + (Y - cy) * np.cos(turn)) / wide
    w = np.where((u > 0) & (u < 1), np.sin(np.pi * np.clip(u, 0, 1) ** .8) , 0) ; bend = v - .35 * np.sin(np.pi * u)
    m = step(1.0, .9, np.abs(bend) / np.maximum(w, 1e-3)) * (w > .02)
    vein = np.exp(-(bend / .05) ** 2) + .35 * np.exp(-((((u * 7 + np.abs(bend) * 1.6) % 1) - .5) / .09) ** 2)
    put(m, (np.array([.23, .36, .15]) * (1.05 - .35 * np.clip(bend, -1, 1))[..., None] + .12 * np.clip(vein, 0, 1)[..., None]))

def panel(x0): # the picture and the name, twice round the tin
    for a in [(x0 + 325, 250, 190, 48, -2.75), (x0 + 420, 215, 200, 52, -.35), (x0 + 480, 300, 170, 44, .15)]: leaf(*a)
    peach(x0 + 445, 330, 118, .35, 1); peach(x0 + 265, 345, 128, -.25, 2); peach(x0 + 362, 398, 112, .1, 3)
for x0 in (0, W // 2): panel(x0)
# bands
for y0, y1, c in [(0, 74, [.52, .11, .08]), (74, 84, [.80, .60, .25]), (H - 128, H - 118, [.80, .60, .25]), (H - 118, H, [.52, .11, .08])]:
    put(((Y >= y0) & (Y < y1)).astype(float), c)
pic = Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8)); d = ImageDraw.Draw(pic)
def font(n, s, bold=700):
    f = ImageFont.truetype(f'assets/fonts/{n}.ttf', s)
    try: f.set_variation_by_axes([bold])
    except Exception: pass
    return f
def word(x, y, t, f, c, edge=None):
    d.text((x, y), t, font=f, fill=c, anchor='mm', stroke_width=5 if edge else 0, stroke_fill=edge)
for x0 in (0, W // 2):
    word(x0 + 770, 262, 'PEACHES', font('Cinzel', 92, 900), (134, 28, 20), (240, 222, 178))
    word(x0 + 770, 350, 'in heavy syrup', font('Caveat', 74), (70, 46, 24))
    word(x0 + 770, 442, 'HALVES', font('Cinzel', 46), (70, 46, 24))
    d.line([(x0 + 600, 400), (x0 + 940, 400)], fill=(150, 104, 44), width=4)
    word(x0 + W // 4, 40, 'ORCHARD  PACKED', font('Cinzel', 40), (232, 206, 150))
    word(x0 + W // 4, H - 58, 'NET WEIGHT  1 LB  13 OZ', font('Cinzel', 42), (232, 206, 150))
img = np.asarray(pic.filter(ImageFilter.GaussianBlur(.8))).astype(float) / 255
# thirty years on a shelf
grey = img.mean(2, keepdims=True); img = img * .80 + grey * .20
old = noise(W, H, 300); damp = noise(W, H, 170); fine = noise(W, H, 8, 3)
img *= (.80 + .25 * old)[..., None] * (.93 + .12 * fine)[..., None]
ring = np.exp(-((damp - .62) / .018) ** 2) * .30 + step(.62, .8, damp) * .22 + step(.80, 1.0, Y / H) * .25 * noise(W, H, 60)
img = img * (1 - ring[..., None]) + np.array([.30, .18, .08]) * ring[..., None]
edge = np.minimum(np.minimum(Y, H - 1 - Y), 999)
torn = edge + 26 * (noise(W, H, 60) - .55) * 2 - 60 * step(.66, .9, noise(W, H, 210))
gone = step(.80, .84, noise(W, H, 120)) * step(.35, .7, fine)
alpha = step(1, 4, torn) * (1 - gone)
rim = step(16, 3, torn) * .35; img = img * (1 - rim[..., None]) + np.array([.62, .52, .38]) * rim[..., None]
Image.fromarray((np.dstack([np.clip(img, 0, 1), alpha]) * 255).astype(np.uint8)).save('assets/textures/peach_label.png')
