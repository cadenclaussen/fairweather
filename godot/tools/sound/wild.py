"""Makes the voices of the wild animals (godot/assets/sound/), from the recordings listed in godot/assets/CREDITS.md.
   python wild.py <folder with the recordings>      needs numpy, soundfile and av
The marmot, the squirrel, the chipmunk and the grouse's wings have no free recording: they are built here from tones and noise.
The bear's growls are the wolf's (make.py), lower. Then: Godot --headless --path godot --import"""
import glob, os, sys, zlib
import av, numpy as np, soundfile as sf
RAW, R = sys.argv[1], 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/sound/')
rng = np.random.default_rng(1)
cache = {}


def rec(start):
    if start not in cache:
        f = sorted(glob.glob(os.path.join(RAW, glob.escape(start) + '*')))
        assert f, 'missing recording: ' + start
        c, s, o = av.open(f[0]), av.AudioResampler(format='fltp', layout='mono', rate=R), []
        for fr in c.decode(audio=0):
            o += [g.to_ndarray()[0] for g in s.resample(fr)]
        cache[start] = np.concatenate(o).astype(float)
    return cache[start]


def n(t):
    return int(round(t * R))


def cut(start, a, b, fade=.06):
    x = rec(start)[n(a):n(b)].copy()
    k = n(fade)
    x[:n(.015)] *= np.linspace(0, 1, n(.015))
    x[-k:] *= np.linspace(1, 0, k) ** 2
    return x


def band(x, lo, hi, soft=.35):
    p = 1 << int(np.ceil(np.log2(len(x) + 2048)))
    L = np.log2(np.maximum(np.fft.rfftfreq(p, 1 / R), 1))
    g = 1 / (1 + np.exp(-(L - np.log2(lo)) / soft * 2.2)) / (1 + np.exp((L - np.log2(hi)) / soft * 2.2))
    return np.fft.irfft(np.fft.rfft(x, p) * g, p)[:len(x)]


def pitch(x, k):
    return np.interp(np.arange(0, len(x) - 1, k), np.arange(len(x)), x)


def tone(f):
    return np.sin(2 * np.pi * np.cumsum(f) / R)


def put(y, x, at, g=1.):
    i = n(at)
    k = min(len(x), len(y) - i)
    if k > 0:
        y[i:i + k] += x[:k] * g


def save(name, count, make, peak=.8):
    global rng
    for i in range(count):
        rng = np.random.default_rng(zlib.crc32(name.encode()) + i)
        x = make(i)
        x = x - x.mean()
        k = n(.004)
        x[:k] *= np.linspace(0, 1, k)
        x[-k:] *= np.linspace(1, 0, k)
        with sf.SoundFile(f'{OUT}{name}_{i + 1}.ogg', 'w', R, 1, format='OGG', subtype='VORBIS') as f:
            x = x * peak / np.abs(x).max()
            for j in range(0, len(x), 4096):
                f.write(x[j:j + 4096])
        print(name, i + 1, f'{len(x) / R:.2f} s')


BEAR, ROAR = 'Grizzly Bear vocalizations', 'Grizzly Bears Roar'


def growl(i, k):
    x, r = sf.read(f'{OUT}growl_{i % 3 + 1}.ogg')
    return pitch(x, k * r / R)


def huff(i):
    a, b = [(23.35, 24.3), (32.0, 32.8), (36.75, 37.6)][i]
    x = band(cut(BEAR, a, b, .2), 140, 5000)
    u = np.linspace(0, 1, len(x))
    return np.tanh(x / np.abs(x).max() * 3) * np.sin(np.pi * u ** .6) ** .5


def roar(i):
    a, b = [(2.1, 3.15), (4.45, 5.6), (7.0, 8.4)][i]
    x = pitch(band(cut(ROAR, a, b, .25), 90, 6000), .72)
    x = np.tanh(x / np.abs(x).max() * 2.5)
    y = np.zeros(max(len(x), n(1.5)))
    put(y, x, 0)
    g = growl(i, .52)
    put(y, g / np.abs(g).max(), .05, .9)
    return y * np.minimum(1, np.linspace(1, 0, len(y)) * 4)


def clack(i):
    a = [56.55, 41.72][i]
    x = rec(BEAR)[n(a - .2):n(a + .3)]
    m = np.abs(x).argmax()
    x = x[max(0, m - n(.01)):m + n(.09)].copy()
    y = np.zeros(n(.42))
    for at, g in ((0, 1.), (.15 + .03 * i, .8)):
        put(y, x * np.exp(-np.linspace(0, 5, len(x))), at, g)
    return y


def marmot(i): # one long clear whistle, that starts sharply and sinks a little
    t = [.62, .50, .78][i]
    u = np.linspace(0, 1, n(t))
    f = [2750, 2900, 2650][i] * (1 + .05 * np.exp(-u * 14) - .035 * u ** 2)
    x = tone(f) + .10 * tone(f * 2) + .03 * tone(f * 3)
    y = np.zeros(n(t + .5))
    x *= np.minimum(1, u * 40) * np.minimum(1, (1 - u) * 7)
    put(y, x, 0)
    for at, g in ((.11, .16), (.19, .10), (.31, .06)): # from the rocks across
        put(y, x, at, g)
    return y


def squirrel(i): # a long rattle, and then single barks
    y = np.zeros(n(2.0))
    at = 0.
    for k in range([26, 20, 30][i]):
        t = rng.uniform(.020, .028)
        u = np.linspace(0, 1, n(t))
        f = rng.uniform(4300, 4900) * (1.18 - .55 * u)
        put(y, (tone(f) + .35 * tone(f * .5) + .25 * rng.standard_normal(len(u))) * np.sin(np.pi * u ** .5), at, .5 + .5 * np.sin(np.pi * min(1, k / 18)))
        at += rng.uniform(.040, .050) * (1 + .012 * k)
    return band(y[:n(at + .05)], 1500, 9500)


def chipmunk(i):
    y = np.zeros(n(1.7))
    for k in range(4):
        u = np.linspace(0, 1, n(.045))
        f = rng.uniform(6200, 6800) * (1 - .45 * u)
        put(y, tone(f) * np.sin(np.pi * u ** .4), k * rng.uniform(.36, .42), 1)
    return y


def wings(i): # heavy, quick beats that go away from him
    y = np.zeros(n(1.5))
    at = 0.
    while at < 1.3:
        t = .040
        u = np.linspace(0, 1, n(t))
        x = band(rng.standard_normal(n(t)), 120, 2600) * np.sin(np.pi * u ** .6) ** 2
        put(y, x / np.abs(x).max() + .5 * tone(np.full(n(t), 85.)) * np.sin(np.pi * u), at, np.exp(-at * 2.0) * rng.uniform(.85, 1))
        at += .046 + .006 * at
    return y


save('bear_huff', 3, huff)
save('bear_growl', 3, lambda i: growl(i, .60))
save('bear_roar', 3, roar, .92)
save('bear_clack', 2, clack)
save('chickadee', 3, lambda i: band(cut('Black-capped Chickadee', *[(.15, 1.3), (6.3, 7.45), (9.85, 10.95)][i]), 2200, 12000), .6)
save('goose', 3, lambda i: band(cut('Low flyover', *[(12.9, 15.7), (15.4, 17.3), (17.8, 19.4)][i], .2), 350, 5200))
save('elk', 1, lambda i: band(cut('American Elk', .3, 5.0, .5), 500, 3800))
save('marmot', 3, marmot, .6)
save('squirrel', 3, squirrel, .5)
save('chipmunk', 2, chipmunk, .45)
save('grouse', 2, wings)
