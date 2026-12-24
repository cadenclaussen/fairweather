"""Turns a free UH-1B model into the crashed yellow helicopter. See README.md here.
   Blender --background --factory-startup --python crash.py -- uh1b.glb
In the file: X is forward, Y is left, Z is up, in metres, after scaling to a real Huey's size."""
import bpy, bmesh, sys, os, math, random
import numpy as np
from mathutils import Vector, Matrix, noise
SRC = sys.argv[-1]
OUT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/models/helicopter'))
S = 1.35            # the source is smaller than a real one
CUT = -3.05         # where the tail tore off
random.seed(4)
V = Vector
def sm(a, b, x):
    t = max(0, min(1, (x - a) / (b - a))); return t * t * (3 - 2 * t)
def nz(p, f, k=0): return noise.noise(p * f + V((k * 7.3, k * 3.1, k * 5.7)))

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
bpy.context.view_layer.update()

# ---------- textures: olive and red become yellow paint, the army letters go
IM = {'body': (0, 1, 2), 'cockpit': (3, 4, 5), 'miss': (6, 7, 8)}
rg = np.random.default_rng(3)
def px(i):
    im = bpy.data.images['Image_%d' % i]; w, h = im.size
    return np.array(im.pixels[:], dtype=np.float32).reshape(h, w, 4)
def save(a, name):
    h, w = a.shape[:2]; im = bpy.data.images.new(name, w, h); im.pixels = a.ravel().tolist()
    im.filepath_raw = os.path.join(OUT, name + '.png'); im.file_format = 'PNG'; im.save()
for k, (c, o, n) in IM.items():
    a = px(c); h, w = a.shape[:2]
    if k != 'cockpit':
        r, g, b = a[..., 0], a[..., 1], a[..., 2]
        olive = np.clip((np.minimum(r, g) - b) / .16, 0, 1) * np.clip((g - r * .92) / .03, 0, 1)
        red = np.clip((r - g) / .22, 0, 1)
        if k == 'body':
            y, x = np.mgrid[0:h, 0:w]; y = h - 1 - y
            lum = a[..., :3].max(-1)
            BOX = box = (x > 245) & (x < 425) & (((y > 540) & (y < 612)) | ((y > 670) & (y < 738)))
            red = np.maximum(red, box * ((lum < .42) | (olive > .3)))
        lum = np.clip(g / .25, .55, 1.5)[..., None] ** .55
        paint = np.array([.86, .66, .13]) * lum
        m = np.clip(olive + red, 0, 1)[..., None]
        flat = np.array([.86, .66, .13]) * (1 + rg.normal(0, .02, (h, w, 1)))
        a[..., :3] = a[..., :3] * (1 - m) + np.where(red[..., None] > .4, flat, paint) * m
    else:
        r, g, b = a[..., 0], a[..., 1], a[..., 2]     # green canvas seats become worn dark grey
        m = np.clip((g - np.maximum(r, b)) / .05, 0, 1)[..., None]
        a[..., :3] = a[..., :3] * (1 - m) + (g[..., None] * np.array([.98, .92, .84])) * m
    save(np.clip(a, 0, 1), k + '_c'); q = px(o)
    if k == 'body': q[BOX] = np.median(q[BOX], axis=0)      # the letters are in the shine map too
    save(q, k + '_orm'); save(px(n), k + '_n')

# ---------- split the source into its parts
parts = {}
for o in [o for o in bpy.data.objects if o.type == 'MESH' and o.data.materials]:
    k = o.data.materials[0].name
    bm = bmesh.new(); bm.from_mesh(o.data); bm.transform(o.matrix_world)
    bm.transform(Matrix(((0, 1, 0, 0), (0, 0, -1, 0), (-1, 0, 0, .87), (0, 0, 0, 1))))      # the file lies on its side
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    bmesh.ops.scale(bm, vec=(S, S, S), verts=bm.verts)
    left = set(bm.faces); isl = []
    while left:
        f = left.pop(); st = [f]; g = [f]
        while st:
            for e in st.pop().edges:
                for r in e.link_faces:
                    if r in left: left.remove(r); st.append(r); g.append(r)
        isl.append(g)
    def box(g):
        P = [v.co for f in g for v in f.verts]
        return V([min(p[i] for p in P) for i in range(3)]) / S, V([max(p[i] for p in P) for i in range(3)]) / S
    for g in isl:
        lo, hi = box(g); n = len(g)
        if k == 'cockpit': t = 'cabin'
        elif k == 'miss':
            if hi.x < -3: t = 'tailbits'
            else: t = ('slide' if n == 184 else 'door') + ('R' if hi.y < 0 else 'L')
        elif n == 1680: t = 'hull'
        elif hi.x < -2.5: t = 'tailbits_b'
        elif n in (140,): t = 'skidR' if hi.y < 0 else 'skidL'
        elif n == 172: t = 'skidbars'
        elif n == 20 and hi.x > 2: t = 'bladeF'
        elif n == 20 and lo.x < -2: t = 'bladeB'
        elif lo.z > 1.95 or n == 974: t = 'mast'
        else: t = 'fittings'
        parts.setdefault(t, []).append((k, bm, g))
def take(t):
    """one bmesh with all the pieces of a part, its first UVs, and its undamaged X and Z as second UVs"""
    k = parts[t][0][0]; out = bmesh.new(); uvo = out.loops.layers.uv.new('UVMap'); uv2 = out.loops.layers.uv.new('Rest')
    for _, bm, g in parts[t]:
        uv = bm.loops.layers.uv.active; vm = {}
        for f in g:
            vs = []
            for v in f.verts:
                if v not in vm: vm[v] = out.verts.new(v.co)
                vs.append(vm[v])
            try: nf = out.faces.new(vs)
            except ValueError: continue
            for a, b in zip(nf.loops, f.loops): a[uvo].uv = b[uv].uv
    for f in out.faces:
        for l in f.loops: l[uv2].uv = (l.vert.co.x * .1 + .5, l.vert.co.z * .1 + .5)
    out.normal_update()
    return k, out
def fine(bm, size, keep=lambda e: True):
    for _ in range(7):
        E = [e for e in bm.edges if e.calc_length() > size and keep(e)]
        if not E: break
        bmesh.ops.subdivide_edges(bm, edges=E, cuts=1, use_grid_fill=False)
        bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])

# ---------- the damage: one field in space, so doors, frames and cabin all bend together
DENT = [((2.9, -.55, .95), .75, V((-.30, .16, .05))), ((3.1, .4, 1.2), .6, V((-.22, -.05, -.05))),
        ((-.95, -1.2, 1.35), .55, V((.02, .17, 0))), ((-1.9, -1.0, 1.75), .5, V((.05, .16, -.06))),
        ((-2.5, -.6, 1.3), .5, V((.03, .20, .02))), ((.55, -1.2, .75), .42, V((0, .13, .03))),
        ((-.4, 1.2, 1.2), .7, V((0, -.2, 0))), ((-1.9, 1.0, 1.5), .6, V((0, -.2, 0))),
        ((1.1, -.55, 2.1), .55, V((0, .02, -.13))), ((-.1, .5, 2.15), .6, V((0, 0, -.12))),
        ((-1.5, -.35, 2.75), .35, V((.03, .08, -.12))), ((1.9, -1.0, 1.0), .4, V((-.05, .12, 0)))]
def bend(p):
    q = p.copy()
    n = sm(2.0, 3.45, p.x)
    q.x -= n * (.34 - .10 * p.z) + n * .10 * nz(p, 2.2, 1)
    q.z += n * .16 * sm(1.5, .5, p.z)
    q.y += n * .10 + .05 * sm(-2.0, -3.2, p.x)
    q.z -= .14 * sm(-1.6, -3.2, p.x)                             # the stub of the tail sags
    q.z += sm(.80, .45, p.z) * .13                                # flattened belly
    for c, r, d in DENT:
        t = (p - V(c)).length / r
        if t < 1.25:
            t2 = t + .22 * nz(p, 3.0, 2)
            q += d * 1.5 * sm(1, .15, t2)
    w = .016 + .050 * n + .050 * sm(-2.1, -3.0, p.x) + .022 * sm(.9, .5, p.z) + .012 * sm(-.6, -1.2, p.y)
    cr = 1 - abs(nz(p, 2.6, 3)) * 2.2                             # sharp folds
    cf = 1 - abs(nz(p, 6.5, 5)) * 2.2
    q += V((nz(p, 2, 6) * .5, -math.copysign(1, p.y) * (cr * .8 + cf * .4), nz(p, 2.3, 8) * .7)) * w
    return q
def lathe_out(bm):
    for v in bm.verts: v.co = bend(v.co)

ob = {}
def emit(name, bm, smooth=38, origin=None):
    bm.normal_update()
    if origin is not None: bmesh.ops.translate(bm, vec=-origin, verts=bm.verts)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    me.shade_smooth()
    if smooth: me.set_sharp_from_angle(angle=math.radians(smooth))
    ob[name] = o; return o

# ---------- the glass is worked out from the undamaged openings
from mathutils.bvhtree import BVHTree
_, hullbm = take('hull'); glass = bmesh.new(); gu = glass.loops.layers.uv.new('UVMap'); cracked = bmesh.new(); cu = cracked.loops.layers.uv.new('UVMap')
def pane(src, ax, sg, u0, u1, v0, v1, mode, move=None, bent=True, wall=lambda u, v: False):
    """ax: which axis we look along (0 front, 1 side). Finds the hole by rays and fills it."""
    T = BVHTree.FromBMesh(src); st = .025; nu = int((u1 - u0) / st); nv = int((v1 - v0) / st)
    far = 4.2 if ax == 0 else 2.2
    D = np.full((nv, nu), np.nan)
    for j in range(nv):
        for i in range(nu):
            u, v = u0 + i * st, v0 + j * st
            o = V((far, u, v)) if ax == 0 else V((u, sg * far, v)); d = V((-1, 0, 0)) if ax == 0 else V((0, -sg, 0))
            h = T.ray_cast(o, d, 2.0 if ax == 0 else 1.35)
            if h[0] is not None: D[j, i] = h[0][ax]
    if ax == 0:      # rays that hit something far behind the frame went through the opening
        D[D < 1.75] = np.nan
    H = np.isnan(D)
    for j in range(nv):
        for i in range(nu): H[j, i] &= not wall(u0 + i * st, v0 + j * st)
    # keep only holes that do not touch the edge of the search window
    lab = np.zeros(H.shape, int); best = None; k = 0
    for j in range(nv):
        for i in range(nu):
            if H[j, i] and not lab[j, i]:
                k += 1; stk = [(j, i)]; lab[j, i] = k; n = 0; edge = False
                while stk:
                    a, b = stk.pop(); n += 1; edge |= a in (0, nv - 1) or b in (0, nu - 1)
                    for c, d in ((a+1,b),(a-1,b),(a,b+1),(a,b-1)):
                        if 0 <= c < nv and 0 <= d < nu and H[c, d] and not lab[c, d]: lab[c, d] = k; stk.append((c, d))
                if not edge and (best is None or n > best[1]): best = (k, n)
    if os.environ.get('SHOWHOLES'):
        for r in H[::-3]: print('LOG', ''.join('.' if q else '#' for q in r[::2]))
    if best is None or best[1] < 40: print('LOG no hole', ax, sg, u0, v0, mode); return
    M = lab == best[0]; print('LOG pane', mode, 'cells', best[1])
    U = np.isnan(D); X = np.where(U, np.nanmedian(np.where(np.roll(M, 3, 0) | np.roll(M, -3, 0) | np.roll(M, 3, 1) | np.roll(M, -3, 1), D, np.nan)), D)
    for _ in range(500):
        P = np.pad(X, 1, mode='edge'); A = (P[:-2, 1:-1] + P[2:, 1:-1] + P[1:-1, :-2] + P[1:-1, 2:]) / 4; X = np.where(U, A, X)
    G = M.copy()
    for s, a in ((1, 0), (-1, 0), (1, 1), (-1, 1)): G |= np.roll(M, s, a)
    def pt(u, v):
        i = min(max(int(round((u - u0) / st)), 0), nu - 1); j = min(max(int(round((v - v0) / st)), 0), nv - 1)
        d = X[j, i] - (.012 if ax == 0 else sg * .012)
        p = V((d, u, v)) if ax == 0 else V((u, d, v))
        if bent: p = bend(p)
        return move @ p if move else p
    if mode == 'cracked':
        vm = {}
        for j in range(nv - 1):
            for i in range(nu - 1):
                if G[j, i] or G[j+1, i] or G[j, i+1] or G[j+1, i+1]:
                    q = []
                    for a, b in ((j, i), (j, i+1), (j+1, i+1), (j+1, i)):
                        if (a, b) not in vm: vm[a, b] = cracked.verts.new(pt(u0 + b * st, v0 + a * st))
                        q.append(vm[a, b])
                    f = cracked.faces.new(q)
                    for l, (a, b) in zip(f.loops, ((j, i), (j, i+1), (j+1, i+1), (j+1, i))): l[cu].uv = (b * st, a * st)
        return
    # shards left standing in the frame, wide at the rim and pointed inwards
    jj, ii = np.nonzero(M); cu0, cv0 = u0 + ii.mean() * st, v0 + jj.mean() * st
    rim = [(u0 + i * st, v0 + j * st) for j, i in zip(*np.nonzero(G & ~M))]
    rim.sort(key=lambda q: math.atan2(q[1] - cv0, q[0] - cu0)); i = 0
    while i < len(rim) - 3:
        w = random.randint(3, 9); a = V(rim[i]); b = V(rim[min(i + w, len(rim) - 1)]); i += random.randint(2, w)
        if (b - a).length > .4: continue
        m = (a + b) / 2; inn = (V((cu0, cv0)) - m); L = inn.length
        tip = m + inn / L * min(L * .8, random.uniform(.03, .11) + (random.random() < .3) * random.uniform(.05, .25)) + (b - a) * random.uniform(-.4, .4)
        mid = b.lerp(tip, .55) + (b - a) * random.uniform(-.05, .2)
        f = glass.faces.new([glass.verts.new(pt(*q)) for q in (a, b, mid, tip)])
        for l, q in zip(f.loops, (a, b, mid, tip)): l[gu].uv = q

slideM = Matrix.Translation((-1.12, -.10, -.03)) @ Matrix.Translation((.9, -1.1, 1.9)) @ Matrix.Rotation(math.radians(5), 4, 'Y') @ Matrix.Rotation(math.radians(-4), 4, 'X') @ Matrix.Translation((-.9, 1.1, -1.9))
src = {}
for t in ('doorL', 'doorR', 'slideL', 'slideR'): src[t] = take(t)
PILLAR = lambda u, v: abs(u) > .82 - max(0, v - 1.5) * .15 or v > 2.05
pane(hullbm, 0, 1, -1.1, .03, .9, 2.25, 'broken', wall=PILLAR); pane(hullbm, 0, 1, .02, 1.1, .9, 2.25, 'cracked', wall=PILLAR)
pane(src['doorL'][1], 1, 1, 1.60, 2.72, .68, 1.95, 'broken', wall=lambda u, v: u > min(2.14 + 1.9 - v, 2.62))
pane(src['slideL'][1], 1, 1, .18, 1.56, .68, 1.99, 'cracked')
pane(src['slideR'][1], 1, -1, .18, 1.56, .68, 1.99, 'cracked', slideM)
print('LOG glass faces', len(glass.faces), len(cracked.faces))

# ---------- hull: finer mesh, tail torn off, dents
fine(hullbm, .11, lambda e: max(v.co.x for v in e.verts) > -4.2)
fine(hullbm, .045, lambda e: abs((e.verts[0].co.x + e.verts[1].co.x) / 2 - CUT) < .5)
def torn(p): return p.x - CUT - .20 * nz(p, 1.7, 11) - .13 * nz(p, 5.5, 12) - .05 * nz(p, 15, 13)
tail = hullbm.copy()
bmesh.ops.delete(hullbm, geom=[f for f in hullbm.faces if torn(f.calc_center_median()) < 0], context='FACES')
bmesh.ops.delete(tail, geom=[f for f in tail.faces if torn(f.calc_center_median()) > -.03], context='FACES')
# ribs and a bulkhead inside the stub
ribs = bmesh.new()
def section(x):
    c = hullbm.copy()
    r = bmesh.ops.bisect_plane(c, geom=c.verts[:] + c.edges[:] + c.faces[:], plane_co=(x, 0, 0), plane_no=(1, 0, 0))
    P = [g.co.copy() for g in r['geom_cut'] if isinstance(g, bmesh.types.BMVert)]; c.free()
    m = sum(P, V()) / len(P); B = {}
    for p in P:
        a = int((math.atan2(p.z - m.z, p.y - m.y) + math.pi) / math.tau * 48) % 48
        if a not in B or (p - m).length > (B[a] - m).length: B[a] = p
    return m, [B[a] for a in sorted(B)]
for x in (-2.86, -2.52, -2.18):
    m, R = section(x); n = len(R)
    for i in range(n):
        a, b = R[i], R[(i + 1) % n]
        A = [bend(p + (m - p).normalized() * d + V((dx, 0, 0))) for p in (a, b) for d, dx in ((.055, 0), (.12, 0), (.12, .04))]
        ribs.faces.new([ribs.verts.new(q) for q in (A[0], A[3], A[4], A[1])]); ribs.faces.new([ribs.verts.new(q) for q in (A[1], A[4], A[5], A[2])])
m, R = section(-1.9); ribs.faces.new([ribs.verts.new(bend(p + (m - p) * .02)) for p in R])
def tube(bm, pts, r, n=6):
    rings = []
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized(); a = t.orthogonal().normalized(); b = t.cross(a)
        rings.append([bm.verts.new(p + (a * math.cos(k / n * math.tau) + b * math.sin(k / n * math.tau)) * r) for k in range(n)])
    for q, s in zip(rings, rings[1:]):
        for k in range(n): bm.faces.new((q[k], q[(k + 1) % n], s[(k + 1) % n], s[k]))
    bm.faces.new(rings[-1])
mid, _ = section(-2.9); m, R = section(-2.4)
for k in range(0, len(R), 4):                                       # lengthwise stiffeners, some sticking out
    p = R[k] + (m - R[k]).normalized() * .15; e = CUT + random.uniform(-.22, .12)
    tube(ribs, [bend(V((x, p.y * (1 - .34 * max(0, -x - 2.4)), mid.z + (p.z - mid.z) * (1 - .34 * max(0, -x - 2.4))))) + V((0, 0, .05 * nz(p, 3) * (x < -2.9))) for x in (-2.35, -2.6, -2.85, e)], .011, 4)
tube(ribs, [V((-1.9, 0, 1.92)), V((-2.8, .01, 1.83)), V((-3.1, .03, 1.76)), V((-3.34, .10, 1.62))], .032, 10)    # tail rotor shaft
wires = bmesh.new()
mid, _ = section(-2.9)
for k in range(9):
    a = V((-2.3, random.uniform(-.13, .13), mid.z + random.uniform(-.15, .15))); L = random.uniform(.5, 1.05); e = V((CUT - random.uniform(.15, .4), a.y * 1.2, a.z - random.uniform(.02, .15)))
    pts = [a, a.lerp(e, .5) + V((0, 0, -.05)), e]
    for q in range(1, 6): pts.append(e + V((-.10 * q ** .5, nz(V((k, q * .3, 0)), 1.3) * .12, -L * (q / 5) ** 1.4)))
    tube(wires, pts, random.choice((.004, .006, .009)), 5)
for v in hullbm.verts:                                              # the torn edge curls
    t = sm(.30, 0, torn(v.co))
    if t > 0:
        o = V((0, v.co.y, v.co.z - 1.45)).normalized(); v.co += o * t * t * (.03 + .20 * nz(v.co, 2.6, 21)) + V((t * .05, 0, 0))
lathe_out(hullbm)
T = BVHTree.FromBMesh(hullbm)                                       # the dents push the skin in, so pull the ribs in behind it
for v in ribs.verts:
    if v.co.x > CUT + .2:
        up, dn = (T.ray_cast(V((v.co.x, 0, 1.35)), V((0, 0, k)))[0] for k in (1, -1))
        c = V((v.co.x, .05, (up.z + dn.z) / 2 if up and dn else 1.35)); d = v.co - c
        h = T.ray_cast(c, d.normalized())
        if h[0] is not None and h[3] - .035 < d.length: v.co = c + d.normalized() * max(.02, h[3] - .035)
emit('hull', hullbm); emit('ribs', ribs, 30); emit('wires', wires)
_, c = take('cabin'); fine(c, .22); lathe_out(c); emit('cabin', c)
_, f = take('fittings'); fine(f, .2); lathe_out(f); emit('fittings', f)
for t in ('doorL', 'slideL', 'slideR'):
    b = src[t][1]; fine(b, .12); lathe_out(b)
    if t == 'slideR': b.transform(slideM)
    emit(t, b)
emit('glass', glass, 0); emit('glass_cracked', cracked, 60)

# ---------- skids: splayed flat by the landing, the right one broken off
def splay(p):
    t = sm(.62, .05, p.z); return V((p.x, p.y + math.copysign(1, p.y) * t * .42 * min(1, abs(p.y) * 2), p.z + t * .36 + t * .05 * nz(p, 1.2, 4)))
_, b = take('skidbars'); fine(b, .12)
for v in b.verts: v.co = splay(v.co)
emit('skid_bars', b)
_, b = take('skidL'); fine(b, .2)
for v in b.verts: v.co = splay(v.co)
emit('skid_l', b)
_, b = take('skidR'); fine(b, .15)
for v in b.verts: v.co.y += .16 * sm(.3, 2.2, v.co.x) * v.co.x; v.co.z += .1 * sm(1.0, 0, v.co.x)
emit('off_skid', b, origin=V((.7, -1.15, .03)))

# ---------- rotor: leaning mast, one blade folded to the ground, one snapped
hub = V((0, 0, 1.55)); lean = Matrix.Translation(hub) @ Matrix.Rotation(math.radians(-7), 4, 'X') @ Matrix.Rotation(math.radians(-9), 4, 'Y') @ Matrix.Rotation(math.radians(38), 4, 'Z') @ Matrix.Translation(-hub)
_, b = take('mast'); b.transform(lean); emit('mast', b)
_, b = take('bladeF'); fine(b, .16)
for v in b.verts:
    d = abs(v.co.x); t = max(0, d - 1.1); v.co.z -= .055 * t ** 2 + .75 * max(0, d - 3.6); v.co.x -= .25 * max(0, d - 3.6); v.co.y += .10 * nz(V((d, 0, 0)), .8, 2) * t
b.transform(lean); emit('blade_bent', b)
_, b = take('bladeB'); fine(b, .10)
far = b.copy(); snap = lambda p: abs(p.x) - 2.6 - .14 * nz(p, 7, 3)
bmesh.ops.delete(b, geom=[f for f in b.faces if snap(f.calc_center_median()) > 0], context='FACES')
bmesh.ops.delete(far, geom=[f for f in far.faces if snap(f.calc_center_median()) < 0], context='FACES')
for v in b.verts: d = abs(v.co.x); v.co.z -= .10 * max(0, d - 1.2) ** 2
b.transform(lean); emit('blade_stub', b)
for v in far.verts: v.co.z += .06 * (abs(v.co.x) - 4.5) ** 2 * .5
emit('off_blade', far, origin=V((-4.5, 0, min(v.co.z for v in far.verts))))

# ---------- what lies loose on the snow, and the tail
_, b = src['doorR']; fine(b, .12)
for v in b.verts: p = v.co; v.co = p + V((0, .05 * nz(p, 2.5, 5) + .07 * sm(.9, .4, p.z), 0))
b.transform(Matrix.Rotation(math.radians(90), 4, 'X') @ Matrix.Translation(-V((2.15, -.95, 1.3)))); emit('off_door', b)
sh = bmesh.new(); su = sh.loops.layers.uv.new('UVMap')
for i in range(150):
    c = V((random.gauss(0, .55), random.gauss(0, .45), random.uniform(.002, .02))); a0 = random.random() * 6.28; r = random.uniform(.012, .06); n = random.choice((3, 3, 4)); tl = V((random.gauss(0, .25), random.gauss(0, .25)))
    P = [V((math.cos(a0 + k / n * 6.28), math.sin(a0 + k / n * 6.28))) * r * random.uniform(.6, 1.2) for k in range(n)]
    f = sh.faces.new([sh.verts.new(c + V((p.x, p.y, p.dot(tl)))) for p in P])
emit('off_shards', sh, 0)
for v in tail.verts:
    t = sm(.35, 0, -torn(v.co)); o = V((0, v.co.y, v.co.z - 1.5)); v.co += o.normalized() * t * t * .22 * nz(v.co, 2.6, 31)
    v.co += V((0, -math.copysign(1, v.co.y), 0)) * .03 * (1 - abs(nz(v.co, 2.4, 9)) * 2) * sm(-6.5, -3, v.co.x)
emit('tail_hull', tail, origin=V((-5.4, 0, 1.5)))
for t, n in (('tailbits_b', 'tail_body'), ('tailbits', 'tail_rotor')): emit(n, take(t)[1], origin=V((-5.4, 0, 1.5)))

for o in list(bpy.data.objects):
    if o.name not in ob: bpy.data.objects.remove(o)
for m in list(bpy.data.materials): bpy.data.materials.remove(m)
for n, o in ob.items(): print('LOG', n, len(o.data.polygons), [round(x, 2) for x in (*o.bound_box[0], *o.bound_box[6])])
def export(names, file):
    bpy.ops.object.select_all(action='DESELECT')
    for n in names: ob[n].select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, file), use_selection=True, export_materials='NONE', export_tangents=False, export_normals=True, export_apply=True)
export([n for n in ob if not n.startswith(('off_', 'tail_'))], 'wreck.glb')
export([n for n in ob if n.startswith('off_')], 'loose.glb')
export([n for n in ob if n.startswith('tail_')], 'tail.glb')
print('LOG done')
