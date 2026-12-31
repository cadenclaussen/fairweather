"""Makes every sound of the game (godot/assets/sound/*.ogg) from the recordings listed in godot/assets/CREDITS.md.
   python make.py <folder with the recordings> [names]      needs numpy, soundfile and av
With names (shot,yelp) only the sounds that begin like that are written.
What has no recording is built here from noise. The same recordings always give the same files."""
import sys, os, glob, zlib
import numpy as np, soundfile as sf, av
RAW = sys.argv[1]
ONLY = tuple(sys.argv[2].split(',')) if len(sys.argv) > 2 else ('',)
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/sound/')
R = 44100
rng = np.random.default_rng(3)
cache = {}

# ---------- tools
def rec(start):
    """a recording by the start of its name, in mono"""
    if start not in cache:
        f = sorted(glob.glob(os.path.join(RAW, glob.escape(start) + '*')))
        assert f, 'missing recording: ' + start
        c = av.open(f[0]); s = av.AudioResampler(format='fltp', layout='mono', rate=R); o = []
        for fr in c.decode(audio=0): o += [g.to_ndarray()[0] for g in s.resample(fr)]
        o += [g.to_ndarray()[0] for g in s.resample(None)]
        cache[start] = np.concatenate(o).astype(float)
    return cache[start]
def n(t): return int(round(t * R))
def cut(start, at, long, fade=.012, lead=.004):
    x = rec(start)[max(0, n(at - lead)):n(at + long)].copy(); k = min(len(x) // 2, n(fade)); a = n(.002)
    x[:a] *= np.linspace(0, 1, a); x[-k:] *= np.linspace(1, 0, k) ** 2; return x
def band(x, lo=0, hi=22050, soft=.35):
    """keeps what lies between two pitches, with gentle edges"""
    m = len(x); p = 1 << int(np.ceil(np.log2(m + 2048))); f = np.fft.rfftfreq(p, 1 / R); g = np.ones(len(f)); L = np.log2(np.maximum(f, 1))
    if lo: g *= 1 / (1 + np.exp(-(L - np.log2(lo)) / soft * 2.2))
    if hi < 22050: g *= 1 / (1 + np.exp((L - np.log2(hi)) / soft * 2.2))
    return np.fft.irfft(np.fft.rfft(x, p) * g, p)[:m]
def pitch(x, k):
    """k above 1 is higher and shorter"""
    return np.interp(np.arange(0, len(x) - 1, k), np.arange(len(x)), x)
def noise(t, tilt=0.):
    """tilt 0 is white, 1 brown"""
    m = n(t); F = np.fft.rfft(rng.standard_normal(m)); f = np.maximum(np.fft.rfftfreq(m, 1 / R), 20); x = np.fft.irfft(F / f ** tilt, m); return x / np.abs(x).max()
def slow(t, hz, lo=0., hi=1., loop=False):
    """a line that wanders between lo and hi, about this many times a second"""
    k = max(4, int(t * hz)); p = rng.random(k); p = np.append(p, p[0] if loop else rng.random()); u = np.linspace(0, k, n(t), endpoint=False); i = u.astype(int); f = u - i; f = f * f * (3 - 2 * f)
    return lo + (hi - lo) * (p[i] * (1 - f) + p[i + 1] * f)
def env(t, up, down, curve=3.):
    x = np.ones(n(t)); a = n(up); d = n(down); x[:a] = np.linspace(0, 1, a) ** 1.5; x[-d:] *= np.linspace(1, 0, d) ** curve; return x
def put(y, x, at, g=1.):
    i = n(at); k = min(len(x), len(y) - i)
    if k > 0: y[i:i + k] += x[:k] * g
    return y
def thump(hz, t, drop=0.): # a falling pitch sounds like a drop of water: only for things that are wet
    k = n(t); u = np.arange(k) / R; f = hz * (1 + drop * np.exp(-u * 40)); return np.sin(2 * np.pi * np.cumsum(f) / R) * np.exp(-u / t * 5) * np.minimum(1, u * 400)
def seam(x, t):
    """laps the end over the beginning, so that it can go round for ever"""
    k = n(t); u = np.linspace(0, 1, k); y = x[:-k].copy(); y[:k] = y[:k] * np.sqrt(u) + x[-k:] * np.sqrt(1 - u); return y
def save(name, x, peak=.8, loud=None):
    if not name.startswith(ONLY): return
    x = np.asarray(x, float); x = x - x.mean()
    if loud is not None: # loops are matched by how loud they are, not by their highest point
        x *= 10 ** (loud / 20) / np.sqrt((x ** 2).mean()); x = np.where(np.abs(x) > .4, np.sign(x) * (.4 + .25 * np.tanh((np.abs(x) - .4) / .25)), x)
    else: k = n(.003); x[:k] *= np.linspace(0, 1, k); x[-k:] *= np.linspace(1, 0, k); x *= peak / np.abs(x).max() # no click at either end
    with sf.SoundFile(OUT + name + '.ogg', 'w', R, 1, format='OGG', subtype='VORBIS') as f:
        for i in range(0, len(x), 4096): f.write(x[i:i + 4096])
def takes(name, count, make, **k):
    global rng
    for i in range(count):
        rng = np.random.default_rng(zlib.crc32(name.encode()) + i); save(f'{name}_{i + 1}', make(i), **k)
def fresh(name):
    global rng; rng = np.random.default_rng(zlib.crc32(name.encode()))

# ---------- small dry sounds, thrown together by the dozen: leaves, frost, paper
SHELL = [.37, .61, .92, 2.9, 4.94, 5.29, 7.75, 8.12, 9.06, 9.38, 9.54, 9.85, 12.11, 12.59]
WALK = 'Walking through leaves and sticks' # someone really walking, over leaves and dry sticks
TWIG = [('Snapping twig', .3), ('Snapping twig', 1.85), ('Snapping twig', 3.37), (WALK, 2.42), (WALK, 2.68), (WALK, 3.0), (WALK, 3.7)]
def grains(t, count, shape, lo, hi, small=(.7, 1.6), twigs=.15):
    y = np.zeros(n(t) + n(.2)); u = np.linspace(0, 1, 200); p = np.maximum(shape(u), 0); p /= p.sum()
    for _ in range(count):
        b, at = TWIG[rng.integers(len(TWIG))] if rng.random() < twigs else ('Cracking', rng.choice(SHELL))
        g = pitch(cut(b, at, rng.uniform(.012, .05), .01), rng.uniform(*small)); put(y, g / (np.abs(g).max() + 1e-9), rng.choice(u, p=p) * t, rng.random() ** 2.5 * .9 + .05)
    return band(y, lo, hi)
LEAVES = 'Rustling leaves'
def leaves(t):
    """a piece of a real hand in dry leaves"""
    x = rec(LEAVES); h = n(t); e = np.convolve(x ** 2, np.ones(h) / h, 'valid')[::441]; good = np.flatnonzero(e > np.median(e)); i = int(rng.choice(good)) * 441; return x[i:i + h] / (np.abs(x[i:i + h]).max() + 1e-9)
def even(x, k):
    """turns down the sharp grains inside a sound and leaves its slower swell: k from 0 (as it was) to 1 (none left)"""
    def level(t): w = np.hanning(n(t)); return np.sqrt(np.maximum(0, np.convolve(x ** 2, w / w.sum(), 'same'))) + 1e-3 * np.abs(x).max()
    return x * (level(.05) / level(.004)) ** k
def footsteps(name, f, count, cracks, soft, calm=0, hi=22050):
    """The clearest, softest steps of a real walk, only cut out and faded. Keep it this simple: steps built from layers
    sounded wet, then like knocking on a door, then "just horrible" (the user, 2026-12-25)"""
    x = band(rec(f), 200, 8000); low = band(rec(f), 0, 300); h = n(.005); e = np.sqrt((x[:len(x) // h * h].reshape(-1, h) ** 2).mean(1)); w = np.hanning(25); e = np.convolve(e, w / w.sum(), 'same'); found = []
    for q in range(400, len(e) - 400): # not the bumps as the recording starts and stops
        if e[q] == e[q - 30:q + 31].max():
            a, b = q * h - n(.08), q * h + n(.20); y = x[a:b]; rest = min(e[q - 40:q].min(), e[q:q + 60].min())
            if (low[a:b] ** 2).sum() > .5 * (y ** 2).sum() or (np.abs(y) > 5 * np.sqrt((y ** 2).mean())).sum() > cracks: continue # a thud, or a crack
            found.append((e[q] / rest / (np.abs(y).max() / np.sqrt((y ** 2).mean())) ** .7, a, b)) # stands out from what is round it, without a sharp click
    assert len(found) >= count, f'only {len(found)} clean steps in {f}'
    for i, (_, a, b) in enumerate(sorted(found, reverse=True)[:count]):
        y = x[a:b] * np.minimum(1, np.arange(b - a) / n(.03)) * np.minimum(1, np.arange(b - a, 0, -1) / n(.12)); y /= np.sqrt((y ** 2).mean()); save(f'{name}_{i + 1}', band(even(soft * np.tanh(y / soft), calm), 0, hi, .6), .6); print(name, i + 1, 'at %.2f s' % (a / R + .08))
def cloth(i): # stiff sleeve on stiff coat
    t = rng.uniform(.35, .6); a = noise(t, .25); s = slow(t, 9, 0, 1) ** 2 * slow(t, 45, .45, 1); return band(a, 350, 4200, .6) * s * env(t, .06, .22, 1.5)
def rustle(i):
    t = rng.uniform(.55, .85); x = band(leaves(t), 500, 11000); y = grains(t, 50, lambda u: np.exp(-u * 3), 900, 10000)[:n(t)]; u = np.linspace(0, 1, n(t))
    return (x + .4 * y / np.abs(y).max()) * np.minimum(1, u * 60) * np.exp(-u * 2.2) * np.minimum(1, (1 - u) * 4)
def thud(i):
    t = .5; y = np.zeros(n(t)); x = band(rec('Dull thud')[n(.04):], 30, 700); put(y, pitch(x, [1.0, .88, 1.15][i]) / np.abs(x).max(), 0, .8); put(y, thump(52, .26), .004, .7)
    g = grains(.3, 26, lambda u: np.exp(-u * 5), 700, 7000); return put(y, g / np.abs(g).max(), .01, .22) * env(t, .001, .2)
footsteps('step_grass', 'Walking on grass', 8, 25, 3); footsteps('step_snow', 'Crunchy Snow', 8, 400, 1.6, calm=.6, hi=3000) # as recorded it was a little too crunchy (the user, 2026-12-25)
def boards(i): # someone walking on a wooden floor, as recorded, with most of the boom under it taken away: small speakers play only the rest
    x = cut('Steps in wood floor', [.16, .66, 1.20, 1.69, 2.22, 2.76][i], .32, .20, .07); y = band(x, 170, 9000, .7); return y / np.abs(y).max() + .30 * x / np.abs(x).max()
takes('step_wood', 6, boards, peak=.6)
takes('cloth', 5, cloth, peak=.5); takes('rustle', 5, rustle); takes('thud', 3, thud)

# ---------- wood and fire
def snap(i): f, a = TWIG[i]; return band(cut(f, a, [.14, .05, .06][i], .03), 250, 14000) # short: a longer piece of noise sounds like a radio
def knock(g=1.): # dry wood on dry wood
    x = band(pitch(cut('Hitting wooden pole', rng.choice([.10, .72, 1.30, 1.90, 2.46]), .20, .1), rng.uniform(.95, 1.3)), 180, 9000); return g * x / np.abs(x).max()
def branch(i): # leaves pushed aside, and the dry stick clacking as it comes up
    y = np.zeros(n(.8)); put(y, rustle(i), 0, .5); put(y, knock(), .09, .38); x = snap(i % 3); put(y, x / np.abs(x).max(), .20 + .03 * i, .35); return y
def wood(i):
    y = np.zeros(n(.9)); put(y, knock(), 0, .9); put(y, knock(), rng.uniform(.10, .17), .45); g = grains(.5, 14, lambda u: np.exp(-u * 3), 1200, 9000, twigs=.6); return put(y, g / np.abs(g).max(), .08, .25)
FLAMES = 'Fire Crackle' # a real camp fire: the flames
EMBERS = 'Campfire' # and another: the crackling
def pops(a, b, lo, hi):
    """only the crackling: between the pops the recording hisses like a radio, so it is turned down there"""
    x = band(rec(EMBERS)[n(a):n(b)], lo, hi); h = n(.004); e = np.sqrt(np.convolve(x ** 2, np.ones(h) / h, 'same')); g = np.minimum(1, (e / (5 * np.median(e))) ** 2)
    k = n(.012); g = np.maximum(g, np.convolve(g, np.exp(-np.arange(k) / k * 4) / (k / 4), 'full')[:len(g)]); return x * g
def spit(a, b): x = pops(a, b, 400, 12000); x = x / np.percentile(np.abs(x), 99.5); return 5 * np.tanh(x)
def real(f, a, b, lo, hi): # as loud as its quiet parts, with the loudest pops held back so that the flames are heard too
    x = band(rec(f)[n(a):n(b)], lo, hi); q = np.abs(x); x = x / np.sqrt((x[q < np.percentile(q, 95)] ** 2).mean()); return 7 * np.tanh(x / 7)
def flare(i): t = [1.5, 1.3][i]; return 1.2 * real(FLAMES, [1.1, 11.4][i], [1.1, 11.4][i] + t, 90, 3000) * env(t, .10, 1.0, 2) + spit([17.6, 26.9][i], [17.6, 26.9][i] + t) * env(t, .02, .9, 2)
def catch(i): t = 6.; return (.5 * real(FLAMES, 5.5, 11.5, 70, 3000) * np.linspace(.1, 1, n(t)) + spit(14.6, 20.6) * np.linspace(.4, 1, n(t))) * env(t, .05, 1.6, 1.5)
def hiss(i): t = 1.2; a = [6.2, 24.0][i]; return 1.5 * real(FLAMES, a, a + t, 100, 3300) * env(t, .03, .9, 2) + .6 * spit(35.1, 35.1 + t) * env(t, .01, .9, 2)
takes('snap', 3, snap); takes('branch', 5, branch); takes('wood', 5, wood); takes('flare', 2, flare); takes('catch', 1, catch, peak=.7); takes('hiss', 2, hiss)

# ---------- things in his hands
def box(i): # the tin kit: the catch, the lid, and what rolls about in it
    y = np.zeros(n(1.1)); put(y, cut('Dipswitch', .17, .15, .1), 0, .6)
    x = cut('Metal box springs open', 0, 1.0, .3); return put(y, band(x / np.abs(x).max(), 150, 7000), .10, .7)
def ring(f, t, soft=1.): u = np.arange(n(t)) / R; return sum(np.sin(2 * np.pi * h * u + k) * np.exp(-u * (14 + 9 * k) / t * .3) / (1 + k * soft) for k, h in enumerate(f)) * np.minimum(1, u * 1500)
def tear(i): # threads giving way one after another, faster and faster
    t = [.62, .85, .7][i]; y = np.zeros(n(t) + 400); p = 0.
    while p < t: put(y, noise(.004) * np.linspace(1, 0, n(.004)), p, rng.uniform(.4, 1)); p += rng.uniform(.5, 1.5) * np.interp(p / t, [0, 1], [.0052, .0022])
    y = y[:n(t)]; return (band(y, 700, 7500) + .25 * band(noise(t), 1500, 6000)) * env(t, .05, .05) * slow(t, 14, .5, 1)
def wrapper(i): t = [.9, .7, 1.1][i]; y = grains(t, 80, lambda u: .2 + (rng.random(200) > .75), 2200, 14000, (1.2, 2.8), 0)[:n(t)]; return y * env(t, .02, .15)
def chew(i): x = band(cut('Crunching', [8.78, 10.93, 14.7, 13.18][i], .3, .15), 90, 2200); g = grains(.2, 9, lambda u: np.exp(-u * 3), 800, 4200, (.5, .9), 0); y = np.zeros(n(.35)); put(y, x / np.abs(x).max(), 0, .8); return put(y, g / np.abs(g).max(), 0, .25)
def paper(i): t = [.7, .95][i]; w = band(noise(t, .1), 900, 7000, .6) * slow(t, 11, 0, 1) ** 2; g = grains(t, 26, lambda u: 1 + 0 * u, 1800, 9000, (.9, 1.8), 0)[:n(t)]; return (w / np.abs(w).max() + .3 * g / np.abs(g).max()) * env(t, .04, .2)
def click(i): return band(pitch(cut('Dipswitch', [.17, 2.34][i], .16, .1), .6), 250, 6000)
TIN = 'Putting down thin metal'
def metal(i): x = band(pitch(cut(TIN, .17, .30, .15), [.75, .85, .68][i]), 200, 8000); return x
GLOVES = 'WWS Glovemakerleathercutting1' # leather being handled and cut
def wire(i): # copper is almost silent: its end ticks against things as it bends, over a faint rub
    a, b = [(2.75, 3.3), (8.2, 8.75), (12.3, 12.85)][i]; x = band(rec('Lace cord')[n(a):n(b)], 1500, 9000); y = np.zeros(n(.75)); put(y, x / np.sqrt((x ** 2).mean()) * env(len(x) / R, .06, .2), 0, .05)
    for at in np.cumsum(rng.uniform(.07, .2, 4)): t = band(pitch(cut(TIN, .17, .12, .09), rng.uniform(1.05, 1.6)), 900, 9000); put(y, t / np.abs(t).max(), at, rng.uniform(.25, 1))
    return y
def knife(i): a = [.28, .22][i]; x = band(pitch(rec(GLOVES)[n(a):n(.86)], .9), 250, 9000); return np.tanh(x / np.sqrt((x ** 2).mean()) / 3) * env(len(x) / R, .05, .1, 1.5) # out of its leather sheath
def cut_it(i): # one real cut through leather, slower and duller. No squelching: the scene is grave, not a joke
    x = band(pitch(rec(GLOVES)[n(2.12):n(2.36)], .6), 120, 3200); return x * env(len(x) / R, .02, .15, 1.5)
takes('box', 1, box); takes('tear', 3, tear); takes('wrapper', 3, wrapper, peak=.6); takes('chew', 4, chew, peak=.6); takes('paper', 2, paper, peak=.6); takes('click', 2, click, peak=.6)
takes('metal', 3, metal, peak=.6); takes('wire', 3, wire, peak=.6); takes('knife', 2, knife, peak=.6); takes('cut', 1, cut_it)

# ---------- far away: the high notes are lost in the air, and the valley answers
def valley(x, lo, hi, wet=.5, tail=2.6):
    x = band(x, lo, hi); y = np.concatenate([x, np.zeros(n(tail))]); h = noise(tail, .4) * np.exp(-np.linspace(0, 6, n(tail))); m = len(y); p = 1 << int(np.ceil(np.log2(m * 2)))
    w = np.fft.irfft(np.fft.rfft(y, p) * np.fft.rfft(h, p), p)[:m]; y = y / np.abs(y).max() + wet * w / np.abs(w).max(); return y * env(m / R, .15, 1.0, 1.5)
fresh('far')
def far(name, start, parts, lo, hi, wet): # whole calls: from second a to second b
    for i, (a, b) in enumerate(parts): save(f'{name}_{i + 1}', valley(rec(start)[n(a):n(b)] * env(n(b) / R - n(a) / R, .08, .4, 1), lo, hi, wet))
far('raven', 'Yellowstone', [(3.85, 5.5), (5.65, 7.1), (7.3, 8.95)], 500, 3600, .45)
far('wolf', 'Wolf howls', [(3.3, 12.1), (13.1, 19.5)], 300, 1700, .7)
def owl(i): # hoots are almost pure tones: one, a pause, and then a wavering row
    y = np.zeros(n(4.6)); f = [345, 325][i]
    def hoot(at, t, g, wave=0.):
        u = np.arange(n(t)) / R; h = f * (1 + .035 * np.sin(np.pi * u / t) - .02 * u / t); ph = 2 * np.pi * np.cumsum(h) / R
        put(y, (np.sin(ph) + .10 * np.sin(2 * ph) + .03 * np.sin(3 * ph)) * np.sin(np.pi * np.minimum(1, u / t)) ** .8 * (1 - wave * (.5 + .5 * np.cos(2 * np.pi * 7.5 * u))), at, g)
    hoot(.05, .75, .8)
    if i == 0: hoot(2.3, .16, .4); hoot(2.75, 1.5, 1., .75)
    else: hoot(1.7, .5, .7); hoot(2.4, .9, .9)
    return valley(y, 150, 1200, .6)
takes('owl', 2, owl)
def creak(i): # a trunk leaning in the wind: slow ticks that run together
    t = [1.6, 2.1, 1.3][i]; y = np.zeros(n(t)); p = .05; f = [310, 260, 380][i]
    while p < t - .1: put(y, thump(f * rng.uniform(.96, 1.04), .03, .1) , p, rng.uniform(.3, 1)); p += 1 / (18 + 55 * np.sin(np.pi * p / t) ** 2) * rng.uniform(.85, 1.15)
    return valley(y * env(t, .3, .5, 1.5), 180, 2400, .35, 1.2)
takes('creak', 3, creak)
def rope(i): # old hemp taking weight: dry fibres that slip, one after another, quicker as it tightens
    t = [.75, .95, .60, 1.10, .85][i]; y = np.zeros(n(t)); p = .03; f = [430, 360, 520, 330, 470][i]
    while p < t - .06: put(y, thump(f * rng.uniform(.93, 1.07), .016, .25), p, rng.uniform(.25, 1)); p += 1 / (30 + 85 * np.sin(np.pi * p / t) ** 1.5) * rng.uniform(.75, 1.25)
    x = band(pitch(cut('Lace cord rope', rng.uniform(.1, .5), t * .55, .1), .55), 200, 5200)[:len(y)]; y = band(y, 260, 4200)
    y /= np.abs(y).max(); y[:len(x)] += .55 * x / np.abs(x).max(); return y * env(t, .10, .30, 1.6)
def ropes(i): # a rope that runs through his gloves
    x = band(pitch(cut('Lace cord rope', [.1, .4][i], 1.0, .1), .62), 350, 6500); return x * env(len(x) / R, .15, .5, 1.5)
takes('rope', 5, rope, peak=.6); takes('ropes', 2, ropes, peak=.5)

# ---------- loops
fresh('loops')
def loop(name, x, loud, lap=3.): save(name, seam(x, lap), loud=loud)
t = 43.
w = band(noise(t, .6), 90, 620, .5) * slow(t, .7, .45, 1); f = np.zeros(n(t)) # a moan that wanders in pitch over it
for lo, hi in ((190, 270), (330, 440)): c = slow(t, .35, lo, hi); u = np.cumsum(c) / R; b = band(noise(t, 1.), 0, 18); q = band(noise(t, 1.), 0, 18); f += (b / np.abs(b).max() * np.sin(2 * np.pi * u) + q / np.abs(q).max() * np.cos(2 * np.pi * u)) * slow(t, .3, 0, 1) ** 2
loop('wind', w / np.abs(w).max() + .22 * f / np.abs(f).max(), -20)
x = rec(LEAVES); y = np.zeros(n(37)) # a whole tree: many hands of leaves, softly, over the hush of the needles
for _ in range(150): k = rng.uniform(1.2, 2.8); i = rng.integers(0, len(x) - n(k)); g = pitch(x[i:i + n(k)], rng.uniform(.8, 1.25)); put(y, g * np.hanning(len(g)), rng.uniform(0, 35), rng.random() ** 2)
z = band(noise(37, .35), 500, 6000, .6) * slow(37, 1.2, .5, 1); loop('leaves', band(y, 700, 8000) / np.sqrt((y ** 2).mean()) * .5 + z / np.sqrt((z ** 2).mean()) * .6, -22)
x = rec('20090610')[n(3):n(63)]; loop('air', band(x, 160, 1500, .6), -26, 6.)
loop('fire', band(rec(FLAMES)[n(.3):n(30.3)], 55, 3000), -21)
x = pops(9.5, 47, 300, 13000); loop('crackle', x + .7 * np.roll(x, n(17.3)), -26) # twice over: a bigger fire
t = 19.; x = band(noise(t), 420, 3100, .2) * slow(t, 5, .7, 1); u = np.arange(n(t)) / R; x = x / np.abs(x).max() + .04 * np.sin(2 * np.pi * 780 * u + 6 * slow(t, .5)) * slow(t, .6, 0, 1); p = 0.
while p < t: put(x, noise(.006) * np.linspace(1, 0, n(.006)), p, rng.uniform(.2, .7)); p += rng.exponential(.18)
loop('static', x, -22, 2.)
x = pitch(pops(9.5, 47, 1500, 9000), 1.5); loop('sizzle', x + np.roll(x, n(7.1)) + np.roll(x, n(15.7)), -27, 2.) # fat spitting
# ---------- the lake (Day 2)
ICE, BATH = 'Sound of cracking ice', 'Bathtub water splashes'
def sing(t, top, low, late): # a crack far off: the ice carries its high notes faster than its low ones, so it arrives as a falling note
    u = np.arange(n(t)) / R; f = low + (top - low) * np.exp(-u / late); return np.sin(2 * np.pi * np.cumsum(f) / R) * np.exp(-u * 3.2 / t) * np.minimum(1, u / .004)
def groan(i): t = 2.8; x = np.zeros(n(t)); y = band(pitch(cut(ICE, .2, .8, .3), [.30, .24, .36, .27][i]), 40, 900); put(x, y / np.abs(y).max(), .0, .8); put(x, sing(1.6, [900, 700, 1100, 800][i], [95, 80, 110, 88][i], .07), .05, .35); put(x, sing(1.3, 500, 70, .09), [.6, .9, .5, .75][i], .2); return valley(x, 45, 2500, .35)
def ice_crack(i): x = np.zeros(n(1.5)); put(x, pitch(cut(ICE, [.2, .7, 1.0, .2][i], .7, .2), [.9, .8, .75, .7][i]), 0); y = x / np.abs(x).max(); put(y, sing(.7, 1500, 130, .05), .02, .25); return y
def ice_break(i): # it gives way piece by piece, and then the water
    x = np.zeros(n(3.2))
    for at, k, g in ((0, .8, 1), (.13, .62, .9), (.30, .95, .7), (.42, .5, .9)): y = pitch(cut(ICE, .2, .9, .25), k); put(x, y / np.abs(y).max(), at, g)
    for at, k, g in ((.42, .55, 1.1), (.62, .42, .8)): y = band(pitch(cut(BATH, 3.55, .75, .2), k), 60, 7000); put(x, y / np.abs(y).max(), at, g)
    return x
def under(i): t = 4.; x = band(noise(t, .9), 35, 260, .4) * slow(t, 1.6, .5, 1); x /= np.abs(x).max(); y = band(pitch(cut(BATH, 6.5, 1.6, .3), .32), 40, 420); put(x, y / np.abs(y).max(), .1, .8); return x[:n(t)] * env(t, .05, 1.6)
def climb(i): x = np.zeros(n(3.4)); y = pitch(cut(BATH, 25.1, 1.3, .4), .62); put(x, band(y, 80, 6000) / np.abs(y).max(), 0); y = pitch(cut(BATH, 34.9, 1.1, .4), .7); put(x, band(y, 80, 6000) / np.abs(y).max(), 1.5, .6); return x
def canvas(i): y = band(pitch(cloth(i), .48), 60, 2600); return y * env(len(y) / R, .06, .25)
# sliding over ice in boots: a real walk in crisp snow with its crunch evened out, as one long scrape
SNOW = 'Crunchy Snow'
def push(i):
    a = [5.6, 10.6, 14.5, 7.2][i]; t = .42; x = band(pitch(even(rec(SNOW)[n(a):n(a + 1.2)], 1.0), 1.25), 260, 3600)[:n(t)]; u = np.linspace(0, 1, len(x)); return x * np.sin(np.pi * u ** .6) ** 1.4
takes('push', 4, push, peak=.6)
fresh('glide'); x = band(pitch(even(rec(SNOW)[n(4.0):n(16.5)], 1.0), .8), 180, 1900); w = np.hanning(n(.25)); x = x / np.sqrt(np.maximum(np.convolve(x ** 2, w / w.sum(), 'same'), 1e-9)); x = x * slow(len(x) / R, 3, .75, 1)[:len(x)]; loop('glide', x, -26, 1.5)
takes('groan', 4, groan); takes('ice_crack', 4, ice_crack); takes('ice_break', 1, ice_break); takes('under', 1, under); takes('climb', 1, climb); takes('canvas', 4, canvas)
# climbing the frozen waterfall (Day 5): the pick bites, a boot is kicked in, and splinters run down the ice
def splinters(t, count, first):
    y = np.zeros(n(t) + n(.1))
    for _ in range(count):
        g = pitch(cut(ICE, rng.choice([.2, .7, 1.0]) + rng.uniform(0, .06), rng.uniform(.012, .035), .012), rng.uniform(1.7, 3.0)); put(y, g / (np.abs(g).max() + 1e-9), first + rng.exponential(t * .28) % (t - first), rng.random() ** 2 * .8 + .1)
    return band(y, 1500, 9000)
def ice_pick(i):
    x = np.zeros(n(.75)); a = pitch(cut(ICE, [.2, .7, 1.0, .2, .7][i], .16, .10), [1.45, 1.35, 1.55, 1.25, 1.6][i]); put(x, band(a, 220, 9000) / np.abs(a).max(), 0)
    b = band(pitch(cut('Dull thud', .04, .25, .15), 1.7), 120, 900); put(x, b / np.abs(b).max(), .002, .55); g = splinters(.6, 16, .04); return put(x, g / np.abs(g).max(), 0, .20) * env(.75, .001, .25)
def ice_kick(i):
    x = np.zeros(n(.6)); b = band(pitch(cut('Dull thud', .04, .3, .2), [1.25, 1.1, 1.4, 1.2][i]), 70, 800); put(x, b / np.abs(b).max(), 0, .8); a = pitch(cut(ICE, [.7, .2, 1.0, .7][i], .12, .09), [1.0, .9, 1.1, .8][i]); put(x, band(a, 250, 5000) / np.abs(a).max(), .004, .55)
    c = push(i)[:n(.2)]; put(x, c / np.abs(c).max(), .01, .35); g = splinters(.5, 9, .05); return put(x, g / np.abs(g).max(), 0, .12) * env(.6, .001, .2)
takes('ice_pick', 5, ice_pick, peak=.7); takes('ice_kick', 4, ice_kick, peak=.7)
# the hot spring (Day 5): water over the terraces, his legs pushing through a pool, his first step in, sinking down in it, and drops
BROOK, TRICKLE = '2024-07-26 Molln', '363120 fractalstudios'
def level(x): return x / np.sqrt((x ** 2).mean())
fresh('spring'); a = level(band(rec(BROOK)[n(.4):n(26.2)], 170, 6500, .5)); b = level(band(rec(TRICKLE)[n(1.):n(27.5)], 500, 9000))[:len(a)]; loop('spring', a * slow(len(a) / R, .5, .75, 1)[:len(a)] + .8 * b, -24)
def wade(i): # the leg pushes the water aside: no hard beginning
    x = pitch(cut(BATH, [6.62, 12.42, 17.12, 21.0, 25.2, 30.45][i], .80, .35, 0), [.80, .74, .86, .78, .72, .82][i]); x = band(x, 90, 4200, .5); return x * env(len(x) / R, .14, .45, 2.)
def splash(i):
    x = pitch(cut(BATH, [3.53, 17.0, 20.83, 37.5][i], .55, .3), [1.0, 1.08, .95, 1.05][i]); return band(x, 140, 8000) * env(len(x) / R, .004, .35, 2.)
def soak(i): x = np.zeros(n(2.6)); y = pitch(cut(BATH, 25.05, 1.5, .5), .62); put(x, band(y, 70, 3000) * env(len(y) / R, .35, .8, 2.), 0); y = pitch(cut(BATH, 42.3, 1.2, .4), .75); return put(x, band(y, 90, 4500) * env(len(y) / R, .2, .7, 2.), .9, .5)
def drip(i): x = cut(BATH, [2.28, 11.05, 14.88, 15.72][i], .22, .12, .01); return band(x, 350, 11000) * env(len(x) / R, .004, .12, 2.)
takes('wade', 6, wade, peak=.6); takes('splash', 4, splash, peak=.7); takes('soak', 1, soak, peak=.6); takes('drip', 4, drip, peak=.5)
# ---------- the wolves
DOG = ['Dogs growls s005', 'Dogs growls s007'] # real growls, a little lower: a wolf is bigger
def growl(i): x = pitch(cut(DOG[[0, 1, 0][i]], [.05, .1, 1.1][i], [1.05, 1.1, 1.1][i], .3), [.80, .84, .76][i]); return band(x, 50, 5000) * env(len(x) / R, .10, .35, 1.5)
takes('growl', 3, growl)
def yelp(i): # a moment of a real howl, higher, that breaks off falling
    a = [5.6, 7.4, 15.2][i]; t = [.20, .26, .17][i]; x = band(rec('Wolf howls')[n(a):n(a + 1.6)], 250, 3000); m = n(t); u = np.linspace(0, 1, m)
    k = [2.3, 2.0, 2.6][i] * (.80 + .45 * np.sin(np.pi * np.minimum(1, u * 1.15)) - .25 * u); y = np.interp(np.cumsum(k), np.arange(len(x)), x); y /= np.abs(y).max()
    y = np.tanh(y * 1.8) + .22 * band(noise(t), 900, 5000); y = y * np.minimum(1, u * 14) * (1 - u) ** .8; return np.concatenate([y, np.zeros(n(.05))])
takes('yelp', 3, yelp)
def bite(i): # it snarls, and the sleeve tears
    x = band(pitch(cut(DOG[i], [.30, .35][i], .55, .2), .95), 80, 6000); y = np.zeros(n(.8)); put(y, x / np.abs(x).max(), 0, .8); z = tear(i); put(y, z / np.abs(z).max(), .09, .4); return y
takes('bite', 2, bite)
# one rifle shot out on the lake, and the mountains sending it back
def shot(i): x = band(rec('Gunshots 8')[n(.13):n(.50)], 40, 5000); y = valley(x, 40, 2600, .40, 4.); put(y, valley(x, 60, 900, .5, 2.5), .85, .22); put(y, valley(x, 60, 600, .5, 2.), 1.6, .12); return y
takes('shot', 1, shot)
# the lookouts' flare, a kilometre off: a flat pop, the mountains answering, and the hiss of it burning
def flare_shot(i): x = band(rec('Gunshots 8')[n(.13):n(.42)], 60, 1500); y = valley(x, 60, 900, .55, 3.4); h = band(noise(3.4), 900, 3200) * env(3.4, .5, 2.2, 1.5); return put(y, h / np.abs(h).max(), .15, .035)
takes('flare_shot', 1, flare_shot, peak=.6)
# a match along the side of its box that does not catch
def match_scrape(i): t = .30; x = band(noise(t), 1500, 9500) * slow(t, 60, .35, 1) * env(t, .03, .10, 1.4); return x + .3 * band(noise(t), 500, 1800) * env(t, .02, .12, 1.5)
takes('match_scrape', 1, match_scrape, peak=.5)
print(len(glob.glob(OUT + '*.ogg')), 'sounds,', sum(os.path.getsize(f) for f in glob.glob(OUT + '*.ogg')) // 1024, 'KB')

# ---------- the sample bottle (scripts/sample.gd): bubbles ring as they rise, higher the less air is left in the bottle
def bubble(hz, t):
    k = n(t); u = np.arange(k) / R; return np.sin(2 * np.pi * np.cumsum(hz * (1 + .35 * u / t)) / R) * np.exp(-u / t * 4.5) * np.minimum(1, u * 900)
def bottle_fill(i):
    x = np.zeros(n(3.2)); y = band(cut(BATH, 25.05, 1.5, .5), 250, 5200); put(x, y / np.abs(y).max() * env(len(y) / R, .1, .9, 1.5), 0, .16); at = .02
    while at < 2.55:
        f = at / 2.55; hz = 330 + 420 * f + rng.uniform(-40, 60)
        put(x, bubble(hz, rng.uniform(.05, .09)), at, rng.uniform(.5, 1.) * (1 - .45 * f)); put(x, bubble(hz * rng.uniform(1.9, 2.6), .03), at + rng.uniform(.01, .04), .22)
        s = band(cut(BATH, 42.3 + rng.uniform(0, .6), .12, .08), 500, 6000); put(x, s / np.abs(s).max(), at, .14); at += rng.uniform(.10, .19) * (1 - .25 * f)
    return x
def bottle_cap(i):
    x = np.zeros(n(.6)); y = band(pitch(cut('Lace cord rope', [.1, .3, .5][i], .7, .1), 1.25), 1400, 8000); y = y[:n(.45)]; put(x, y / np.abs(y).max() * env(len(y) / R, .08, .15, 1.5), 0, .5)
    for k in range(9): c = band(pitch(cut('Dipswitch', .17, .05, .03), rng.uniform(1.5, 2.1)), 1500, 9000); put(x, c / np.abs(c).max(), .04 + k * .043 + rng.uniform(-.006, .006), rng.uniform(.12, .30))
    return x
def bottle_tap(i): y = band(pitch(cut('Dipswitch', [.17, 2.34, .17][i], .16, .1), [1.0, .9, 1.25][i]), 500, 7000); return y
takes('bottle_fill', 1, bottle_fill, peak=.6); takes('bottle_cap', 3, bottle_cap, peak=.45); takes('bottle_tap', 3, bottle_tap, peak=.5)
# ---------- the graves (scripts/names.gd): a glove wipes caked snow off a board, and it falls into the snow below
def snow_wipe(i): # packed snow that gives way under the hand, over the rub of leather on wood
    a = [2.2, 8.4, 12.6, 16.0][i]; t = 1.05; x = band(pitch(even(rec(SNOW)[n(a):n(a + 1.5)], .9), 1.15), 350, 5200)[:n(t)]; x = x / np.abs(x).max()
    r = band(noise(t, .35), 500, 3800, .5) * slow(t, 16, .35, 1); g = grains(t, 30, lambda u: 1 - .5 * u, 700, 6000, (.6, 1.2), 0)[:n(t)]
    y = x[:n(t)] * slow(t, 9, .5, 1)[:len(x)] + .30 * (r / np.abs(r).max())[:len(x)] + .22 * (g / np.abs(g).max())[:len(x)]; u = np.linspace(0, 1, len(y)); return y * np.sin(np.pi * u ** .75) ** 1.1
def snow_drop(i): # lumps that land one after another, dull and soft
    y = np.zeros(n(.7))
    for k in range(6 + i): g = band(pitch(cut(SNOW, rng.uniform(2, 17), rng.uniform(.03, .07), .03), rng.uniform(.7, 1.1)), 160, 2300); put(y, g / (np.abs(g).max() + 1e-9), rng.uniform(0, .5) ** 1.3, rng.uniform(.2, 1))
    return y
takes('snow_wipe', 4, snow_wipe, peak=.55); takes('snow_drop', 4, snow_drop, peak=.5)
# ---------- the old bear (scripts/old_bear.gd): a paw tears through the snow, and it comes down some way off
def snow_throw(i):
    y = np.zeros(n(1.25)); a = [3.1, 9.2, 13.8][i]
    x = band(pitch(even(rec(SNOW)[n(a):n(a + 1.2)], .9), [.80, .74, .86][i]), 110, 4200)[:n(.42)]; u = np.linspace(0, 1, len(x)); put(y, x / np.abs(x).max() * np.sin(np.pi * u ** .55) ** 1.2, 0, 1.)
    w = band(noise(.5, .30), 260, 2600, .5); u = np.linspace(0, 1, len(w)); put(y, w / np.abs(w).max() * np.sin(np.pi * u ** .6) ** 2, .06, .55)
    for k in range(16): g = band(pitch(cut(SNOW, rng.uniform(2, 17), rng.uniform(.03, .06), .03), rng.uniform(.8, 1.3)), 200, 3200); put(y, g / (np.abs(g).max() + 1e-9), .38 + rng.uniform(0, 1) ** 1.6 * .6, rng.uniform(.08, .32))
    return y
takes('snow_throw', 3, snow_throw, peak=.7)
