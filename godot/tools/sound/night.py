"""Makes the sound of the frozen lake far off on the coldest night (scripts/night.gd): python tools/sound/night.py
Writes assets/sound/ice_sing_*.ogg from nothing but sums. Needs numpy and soundfile.
When ice cracks in the cold, the high tones run through it faster than the low ones, so far away it is heard as a falling note."""
import os
import numpy as np, soundfile as sf
R = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/sound/')
rng = np.random.default_rng(31)
n = lambda t: int(round(t * R))
def low(x, hz, k=2):
    f = np.fft.rfftfreq(len(x), 1 / R); return np.fft.irfft(np.fft.rfft(x) / (1 + (f / hz) ** (2 * k)), len(x))
def sing(far, top, long):
    """one crack, `far` away in the ice: f = (far / t)^2"""
    t = np.arange(n(long)) / R + far / np.sqrt(top)
    f = (far / t) ** 2 + 52
    x = np.sin(2 * np.pi * np.cumsum(f) / R) + .4 * np.sin(2 * np.pi * np.cumsum(f * 1.51) / R + 1)
    return x * np.minimum(1, np.arange(len(t)) / n(.006)) * np.exp(-np.arange(len(t)) / R / (long * .22)) * np.sqrt(f / top + .05)
def valley(x, tail):
    """it comes back from the mountains, softer and duller"""
    m = len(x) + n(tail); y = np.zeros(m); y[:len(x)] += x
    u = np.arange(n(tail)) / R
    h = low(rng.standard_normal(len(u)), 900) * np.exp(-u / (tail * .20)) * np.minimum(1, u / .12)
    h /= np.sqrt((h ** 2).sum())
    p = 1 << int(np.ceil(np.log2(m + len(h))))
    y += .55 * np.fft.irfft(np.fft.rfft(x, p) * np.fft.rfft(h, p), p)[:m]
    return y
for i, all_ in enumerate([[(0., 3.0, 2600, .9, 1.)], [(0., 4.6, 2000, 1.2, .8), (.42, 2.7, 2400, .7, .5)], [(0., 6.5, 1300, 1.6, 1.), (.9, 3.4, 2200, .8, .28), (1.15, 2.5, 2600, .6, .2)]]):
    x = np.zeros(n(3.2))
    for at, far, top, long, much in all_:
        s = sing(far, top, long) * much; x[n(at):n(at) + len(s)] += s[:len(x) - n(at)]
    x = low(valley(low(x, 2600), 3.4), 2400)
    x[-n(.8):] *= np.linspace(1, 0, n(.8)) ** 1.5
    sf.write(OUT + 'ice_sing_%d.ogg' % (i + 1), x * .6 / np.abs(x).max(), R, format='OGG', subtype='VORBIS')
