"""Makes the sounds of the hand radio (scripts/listen.gd), from nothing but noise and small bells: python tools/sound/radio.py
Writes assets/sound/squelch_*, aerial_* and dial_*.ogg. Needs numpy and soundfile. (The hiss itself is the loop 'static' of make.py.)"""
import os
import numpy as np, soundfile as sf
R = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/sound/')
rng = np.random.default_rng(12)
n = lambda t: int(round(t * R))
def band(x, lo, hi, soft=.35):
    m = len(x); p = 1 << int(np.ceil(np.log2(m + 2048))); L = np.log2(np.maximum(np.fft.rfftfreq(p, 1 / R), 1))
    g = 1 / (1 + np.exp(-(L - np.log2(lo)) / soft * 2.2)) / (1 + np.exp((L - np.log2(hi)) / soft * 2.2)); return np.fft.irfft(np.fft.rfft(x, p) * g, p)[:m]
def noise(t): return rng.standard_normal(n(t))
def env(t, up, down, curve=1.3):
    x = np.ones(n(t)); a = n(up); d = n(down); x[:a] = np.linspace(0, 1, a) ** 1.5; x[-d:] *= np.linspace(1, 0, d) ** curve; return x
def slow(t, hz, lo, hi):
    p = rng.uniform(lo, hi, int(t * hz) + 2); u = np.linspace(0, len(p) - 1.001, n(t)); i = u.astype(int); f = u - i; f = f * f * (3 - 2 * f); return p[i] * (1 - f) + p[i + 1] * f
def put(y, x, at, g):
    i = n(at); k = min(len(x), len(y) - i); y[i:i + k] += x[:k] * g
def tick(tones, long, dull):
    """two thin pieces of metal that touch: a few tones that die at once, and the tap itself"""
    u = np.arange(n(long)) / R; x = sum(a * np.sin(2 * np.pi * f * rng.uniform(.97, 1.03) * u + rng.uniform(0, 6)) * np.exp(-u * d) for f, a, d in tones)
    x += band(rng.standard_normal(len(u)), 1200, dull) * np.exp(-u * 700) * .9; return x / np.abs(x).max()
def save(name, x, peak):
    k = n(.003); x = x - x.mean(); x[:k] *= np.linspace(0, 1, k); x[-k:] *= np.linspace(1, 0, k); sf.write(OUT + name + '.ogg', x * peak / np.abs(x).max(), R, format='OGG', subtype='VORBIS')
TUBE = [(2150, .5, 130), (3480, .4, 170), (5230, .25, 240), (7400, .12, 320)]
for i in range(3): # the carrier opens or falls away
    t = [.10, .13, .16][i]; save(f'squelch_{i + 1}', band(noise(t), 480, 3300) * env(t, .003, .03) * slow(t, 60, .5, 1), .5)
for i in range(2): # the aerial's tubes slide out of each other, each to its stop
    x = np.zeros(n(1.35)); s = band(noise(1.2), 1900, 7000) * slow(1.2, 11, .15, 1) * env(1.2, .12, .25); put(x, s / np.abs(s).max(), .03, .13)
    for k in range(4): put(x, tick(TUBE, .07, 8000), .05 + k * .30 + rng.uniform(-.02, .02), rng.uniform(.35, .6))
    save(f'aerial_{i + 1}', x, .5)
for i in range(3): # a ribbed knob between two gloved fingers
    x = np.zeros(n(.9)); s = band(noise(.8), 700, 3000) * slow(.8, 16, .15, 1) * env(.8, .1, .2); put(x, s / np.abs(s).max(), .02, .22)
    for k in range(3): put(x, tick([(1650, .4, 260), (2900, .2, 380)], .03, 5000), rng.uniform(.06, .7), .10)
    save(f'dial_{i + 1}', x, .4)
