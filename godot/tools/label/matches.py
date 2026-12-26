"""Draws the worn label of the matchbox in the trapper's cabin: assets/textures/match_label.png
usage: python3 tools/label/matches.py   (needs Pillow and numpy; run it from godot/)"""
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
W, H = 696, 840
rng = np.random.default_rng(5)
def noise(cell):
    out = np.zeros((H, W)); amp = 1.0
    for o in range(4):
        c = max(2, cell >> o); g = rng.random((H // c + 3, W // c + 3)).astype(np.float32)
        out += amp * np.asarray(Image.fromarray(g).resize(((W // c + 3) * c, (H // c + 3) * c), Image.BICUBIC))[:H, :W]; amp *= .5
    return (out - out.min()) / (out.max() - out.min())
def font(n, s, bold=700):
    f = ImageFont.truetype(f'assets/fonts/{n}.ttf', s)
    try: f.set_variation_by_axes([bold])
    except Exception: pass
    return f
red, cream = (150, 34, 22), (226, 200, 146)
pic = Image.new('RGB', (W, H), red); d = ImageDraw.Draw(pic)
d.rectangle((26, 26, W - 27, H - 27), outline=cream, width=7); d.rectangle((42, 42, W - 43, H - 43), outline=cream, width=2)
cx, cy = W // 2, 350
for k in range(32): # rays behind the flame
    a = k * np.pi / 16; d.line([(cx + 118 * np.cos(a), cy + 118 * np.sin(a)), (cx + (196 if k % 2 else 170) * np.cos(a), cy + (196 if k % 2 else 170) * np.sin(a))], fill=cream, width=7)
d.ellipse((cx - 104, cy - 104, cx + 104, cy + 104), fill=cream)
def flame(s, c, up=0): # a drop with a bent point
    t = np.linspace(0, 2 * np.pi, 90); x = s * .52 * np.sin(t) * (1 - np.cos(t)) / 1.3; y = -s * np.cos(t) * .5
    x = x + s * .10 * np.sin((y / s + .5) * np.pi * 1.4)
    d.polygon([(cx + p, cy - 16 + up - q * -1) for p, q in zip(x, y)], fill=c)
flame(150, (196, 74, 22)); flame(86, (232, 160, 50), 26)
d.rectangle((cx - 5, cy + 48, cx + 5, cy + 100), fill=(110, 74, 40))
for y, t, f in [(104, 'STRIKE', font('Cinzel', 92, 900)), (612, 'ANYWHERE', font('Cinzel', 84, 900)), (706, 'MATCHES', font('Cinzel', 62)), (770, 'keep dry', font('Caveat', 54))]:
    d.text((cx, y), t, font=f, fill=cream, anchor='mm')
img = np.asarray(pic.filter(ImageFilter.GaussianBlur(.8))).astype(float) / 255
Y, X = np.mgrid[0:H, 0:W]
edge = np.minimum(np.minimum(X, W - X), np.minimum(Y, H - Y)); worn = noise(90); fine = noise(14)
off = np.clip((worn * .6 + fine * .5 + np.exp(-edge / 16.) * .38 - .80) / .08, 0, 1)[..., None] # rubbed down to the card
img = img * (1 - off) + np.array([.55, .45, .32]) * off
img *= (.72 + .28 * noise(200))[..., None]
Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8)).save('assets/textures/match_label.png')
