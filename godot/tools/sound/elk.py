"""Makes the sounds of the morning fog of Day 3: python tools/sound/elk.py <folder with the recordings>
The breath is a horse's (0285, 0286, 0287 and 1543.ogg of bigsoundbank.com, see assets/CREDITS.md), the rest noise and small bells.
Writes assets/sound/elk_breath_*, elk_snort_*, elk_step_*, elk_last, stone_*, far_ice_* and hollow.ogg. Needs numpy and soundfile."""
import os, sys
import numpy as np, soundfile as sf
R = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/sound/')
rng = np.random.default_rng(31)
n = lambda t: int(round(t * R))
def band(x, lo, hi, soft=.35):
    m = len(x); p = 1 << int(np.ceil(np.log2(m + 2048))); L = np.log2(np.maximum(np.fft.rfftfreq(p, 1 / R), 1))
    g = 1 / (1 + np.exp(-(L - np.log2(lo)) / soft * 2.2)) / (1 + np.exp((L - np.log2(hi)) / soft * 2.2)); return np.fft.irfft(np.fft.rfft(x, p) * g, p)[:m]
noise = lambda t: rng.standard_normal(n(t))
def slow(t, hz, lo, hi):
    p = rng.uniform(lo, hi, int(t * hz) + 3); u = np.linspace(0, len(p) - 2.001, n(t)); i = u.astype(int); f = u - i; f = f * f * (3 - 2 * f); return p[i] * (1 - f) + p[i + 1] * f
def put(y, x, at, g=1.):
    i = n(at); k = min(len(x), len(y) - i); y[i:i + k] += x[:k] * g
def hump(t, peak, a=1.6, b=1.9):
    u = np.linspace(0, 1, n(t)); return np.where(u < peak, np.clip(np.sin(np.pi / 2 * np.minimum(u / peak, 1)), 0, 1) ** a, np.clip(np.cos(np.pi / 2 * np.clip((u - peak) / (1 - peak), 0, 1)), 0, 1) ** b)
def norm(x): return x / np.abs(x).max()
def save(name, x, peak):
    k = n(.004); x = x - x.mean(); x[:k] *= np.linspace(0, 1, k); x[-k:] *= np.linspace(1, 0, k); sf.write(OUT + name + '.ogg', x * peak / np.abs(x).max(), R, format='OGG', subtype='VORBIS')
RAW = sys.argv[1]
def horse(name, k, cut=None):
    """a real breath of a horse, k times as fast: below 1 it is lower and longer, from a bigger chest"""
    x, r = sf.read(os.path.join(RAW, name + '.ogg')); x = x.mean(1) if x.ndim > 1 else x
    w = int(r * .01); e = np.sqrt(np.convolve(x ** 2, np.ones(w) / w, 'same')); on = np.flatnonzero(e > e.max() * .03); x = x[max(0, on[0] - w):on[-1] + w]
    x = np.interp(np.arange(0, len(x) - 1, k * r / R), np.arange(len(x)), x)
    return band(x, 90, cut) if cut else x
def soft(x, a, b):
    """comes and goes gently: a seconds in, b out"""
    x = x.copy(); i, j = n(a), min(n(b), len(x)); x[:i] *= np.sin(np.linspace(0, np.pi / 2, i)) ** 2; x[-j:] *= np.cos(np.linspace(0, np.pi / 2, j)) ** 2; return x
HORSE = ['0285', '0286', '0287', '1543']
for i, h in enumerate(HORSE): save(f'elk_breath_{i + 1}', soft(horse(h, .70, 2600), .09, .45), .5)
for i, h in enumerate(['1543', '0287']): save(f'elk_snort_{i + 1}', soft(horse(h, .84), .004, .2), .8) # when it is cut
x = soft(horse('0286', .36, 1700), .18, 1.1); save('elk_last_1', np.r_[np.zeros(n(1.75)), x], .5) # mercy.gd: it breathes in first, unheard
for i in range(5): # a heavy hoof: the weight, the crust that breaks, and frozen stalks
    x = np.zeros(n(.42)); u = np.arange(n(.2)) / R; put(x, np.sin(2 * np.pi * (62 + rng.uniform(-6, 6)) * u * (1 - .5 * u)) * np.exp(-u * 30), 0, .9); put(x, norm(band(noise(.06), 180, 1100)) * np.exp(-np.arange(n(.06)) / R * 60), 0, .5)
    for k in range(16): d = rng.uniform(.004, .013); put(x, norm(band(noise(d), 1400, 7000)) * np.hanning(n(d)), rng.uniform(0, 1) ** 1.6 * .28, rng.uniform(.06, .26))
    save(f'elk_step_{i + 1}', x, .6)
def knock(f, d, t=.12):
    u = np.arange(n(t)) / R; return sum(a * np.sin(2 * np.pi * f * k * u + rng.uniform(0, 6)) * np.exp(-u * d * (1 + .3 * j)) for j, (k, a) in enumerate([(1, 1), (1.72, .6), (2.61, .4), (4.1, .2)])) + norm(band(rng.standard_normal(len(u)), 900, 6000)) * np.exp(-u * 260) * .6
for i in range(2): # stones slip from under his boot, knock against the rock twice, and then there is nothing
    x = np.zeros(n(1.5)); s = band(noise(.5), 700, 5000) * slow(.5, 40, .0, 1) * hump(.5, .2); put(x, norm(s), 0, .4)
    for at, f, g in [(.22, 900, .5), (.40, 1250, .8), (.66, 760, .6), (.78, 1400, .35), (1.10, 980, .22)]: put(x, knock(f * rng.uniform(.9, 1.1), 55), at + rng.uniform(-.03, .03), g)
    save(f'stone_{i + 1}', x, .6)
for i in range(2): # and far below it lands on the lake: thin ice sings downwards from high to low, and the cliffs give it back
    x = np.zeros(n(3.6)); u = np.arange(n(.5)) / R; f = 260 + 1700 * np.exp(-u * (26 - 6 * i)); chirp = np.sin(2 * np.pi * np.cumsum(f) / R) * np.exp(-u * 13); tap = chirp + .5 * np.r_[knock(520, 40, .15), np.zeros(len(u) - n(.15))]
    for at, g, hi in [(0, 1, 4200), (.13, .35, 2600), (.47, .34, 1700), (.83, .22, 1200), (1.3, .13, 900), (1.95, .07, 700)]: put(x, band(tap, 120, hi), at, g)
    save(f'far_ice_{i + 1}', x, .55)
t = 16.; x = band(noise(t), 60, 260, .5) * slow(t, .5, .5, 1) + .35 * band(noise(t), 300, 900, .4) * slow(t, .7, .1, 1); k = n(2.) # the open air over the edge: a loop
y = x[:-k].copy(); f = np.linspace(0, 1, k); y[:k] = x[:k] * np.sqrt(f) + x[-k:] * np.sqrt(1 - f); sf.write(OUT + 'hollow.ogg', y * .5 / np.abs(y).max(), R, format='OGG', subtype='VORBIS')
