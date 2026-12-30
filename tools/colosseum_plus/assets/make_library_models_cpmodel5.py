# HEART OF ORRE asset library (CPLUS-MODELS-5, 2026-12-29, tag "-- cpmodel5"): RE-MADE, chosen by how much of the player's screen each piece fills
# in the real rooms (kit models5, RANKING.tsv): the ORRE RAIL's passenger car (window bays, seats, floor, ceiling, end wall, conductor's nook, the
# land it stands on and the three strips of scenery sliding past), and the large plain pieces of the coast, the mine, the highland and the stations.
# A piece keeps its library id, its origin and the older file's bounds; files are lib_<name>_cpm5.glb, PlusModelImport.CPMODEL5 points back at the
# older ones. Far versions lib_<name>_lod_cpm5.glb (same pictures, plainer shape; assets/PieceLod swaps them).
# Built headless from code: no disc data, no reference image; seeded. Run:
#   blender.exe -b --factory-startup --python make_library_models_cpmodel5.py -- <outdir> [name,name,...]
import os
_here5 = os.path.dirname(os.path.abspath(__file__))
_S4M = open(os.path.join(_here5, "make_library_models_cpmodel4.py"), encoding="utf-8").read()
exec(_S4M[:_S4M.index("# ---- rock ------")])            # the earlier rounds' painted maps, shapes, bake and export
MODELS.clear()
SEED5 = 29125
BR, BR_DK, BR_LT = (0.86, 0.62, 0.24, 1), (0.52, 0.36, 0.14, 1), (1.35, 1.05, 0.50, 1)            # brass
WAL, WAL_DK, WAL_LT = (0.74, 0.52, 0.38, 1), (0.42, 0.28, 0.21, 1), (1.06, 0.82, 0.62, 1)         # walnut, over the varnish map
CRM, CRM_DK = (1.55, 1.36, 1.02, 1), (0.72, 0.62, 0.46, 1)
WINE, WINE_DK, WINE_LT = (0.62, 0.15, 0.13, 1), (0.36, 0.08, 0.09, 1), (0.86, 0.27, 0.20, 1)
GRN, GRN_DK, GRN_LT = (0.20, 0.48, 0.34, 1), (0.11, 0.28, 0.20, 1), (0.34, 0.66, 0.48, 1)

# ---- painted maps ----------------------------------------------------------------------------------------------------------------
def tex_varnish5(name, seed):
    """varnished boards, four to a tile, grain along u: cathedral figure, a dark joint, a line of light on each board's edge"""
    n = TEXN; yy, xx = np.mgrid[0:n, 0:n] / n; rgb = np.zeros((n, n, 3)); rs = np.random.RandomState(seed)
    for b in range(4):
        r = slice(b * 32, b * 32 + 32); w = fbm(n, seed + b * 7, 2, 4, (1, 3)); s = fbm(n, seed + 50 + b, 2, 4, (1, 14)); g = 0.5 + 0.5 * np.sin((yy * 26 + (w - 0.5) * 5.5) * TAU)
        k = (0.74 + 0.05 * b % 3 * 0.02 + 0.13 * g + 0.30 * (s - 0.5) + 0.08 * rs.uniform(-1, 1)); c = _col((0.98, 0.78 + 0.03 * rs.uniform(-1, 1), 0.60)) * k[:, :, None]; rgb[r] = c[r]
        rgb[b * 32:b * 32 + 1] *= 0.34; rgb[b * 32 + 1:b * 32 + 2] *= 1.22; rgb[b * 32 + 31] *= 0.62
    return _img(name, np.clip(rgb, 0, 1))

def tex_damask5(name, seed):
    """woven stuff, near white (the piece's own colour goes over it): a fine weave, narrow stripes, a small tone-on-tone sprig in each lozenge"""
    n = TEXN; yy, xx = np.mgrid[0:n, 0:n]; m = fbm(n, seed, 3, 4); k = 0.90 + 0.035 * np.where((xx + yy) % 2 == 0, 1, -1) + 0.10 * (m - 0.5)
    for ox, oy in ((0, 0), (32, 32)):
        dx = (xx + ox) % 64 - 32; dy = (yy + oy) % 64 - 32; d = np.abs(dx) + np.abs(dy); a = np.arctan2(dy, dx); r = np.sqrt(dx ** 2 + dy ** 2)
        k = np.where(np.abs(d - 30.5) < 1.2, k * 0.86, k); k = np.where(r < 7 + 5.5 * np.cos(4 * a), k * 0.80, k); k = np.where(r < 3, k * 1.24, k)
    return _img(name, np.clip(_col((1.0, 0.985, 0.95)) * k[:, :, None], 0, 1))

def tex_tuft5(name, seed):
    """deep-buttoned upholstery, near white: diamonds swelling between buttons, dark folds running from button to button (a tile = 2 x 2 diamonds)"""
    n = TEXN; yy, xx = np.mgrid[0:n, 0:n]; m = fbm(n, seed, 4, 4); u, v = (xx + yy) / 64.0, (xx - yy) / 64.0; fu, fv = u % 1, v % 1
    p = np.sin(fu * np.pi) * np.sin(fv * np.pi); e = np.minimum(np.minimum(fu, 1 - fu), np.minimum(fv, 1 - fv)); k = 0.52 + 0.46 * p ** 0.55 + 0.10 * (m - 0.5) + 0.12 * (fv - fu)
    k = np.where(e < 0.045, k * 0.66, k); cu, cv = np.minimum(fu, 1 - fu), np.minimum(fv, 1 - fv); r = np.sqrt(cu ** 2 + cv ** 2); k = np.where(r < 0.10, 0.34, k); k = np.where(r < 0.065, 0.98, k)
    return _img(name, np.clip(_col((1.0, 0.99, 0.96)) * k[:, :, None], 0, 1))

def tex_runner5(name, seed):
    """the aisle's carpet: u along it (one lozenge a tile), v across (mapped once): wine ground, a navy border between gold lines, eight-petal medallions"""
    n = TEXN; yy, xx = np.mgrid[0:n, 0:n].astype(float); m = fbm(n, seed, 6, 4); rgb = np.zeros((n, n, 3)); rgb[:] = (0.56, 0.11, 0.10); d = np.minimum(yy, n - 1 - yy); GO, NV, CR = (0.84, 0.62, 0.26), (0.10, 0.17, 0.28), (0.90, 0.80, 0.58)
    dx = xx - 63.5; dy = yy - 63.5; q = np.abs(dx) / 62 + np.abs(dy) / 38; rgb[q > 1.0] = (0.44, 0.08, 0.09); rgb[np.abs(q - 1.0) < 0.045] = GO; rgb[np.abs(q - 0.86) < 0.022] = CR
    r = np.sqrt(dx ** 2 + dy ** 2); a = np.arctan2(dy, dx); rgb[r < 17 + 6 * np.cos(8 * a)] = NV; rgb[r < 12 + 4 * np.cos(8 * a)] = GO; rgb[r < 6] = CR; rgb[r < 3] = (0.56, 0.11, 0.10)
    for s in (-1, 1):
        r2 = np.sqrt((np.abs(dx) - 63.5) ** 2 + (dy - s * 27) ** 2); rgb[r2 < 9] = NV; rgb[r2 < 6] = GO; rgb[r2 < 2.6] = CR
    rgb[d < 22] = NV; rgb[(d < 22) & (np.abs(d - 12) < 5) & (np.abs(((xx + 8) % 16) - 8) + np.abs(d - 12) < 4.6)] = GO; rgb[np.abs(d - 22) < 1.6] = GO; rgb[np.abs(d - 3) < 1.6] = GO; rgb[d < 1.2] = (0.30, 0.06, 0.06)
    k = 0.86 + 0.07 * np.where((xx // 1 + yy // 1) % 2 == 0, 1, -1) + 0.34 * (m - 0.5); return _img(name, np.clip(rgb * k[:, :, None], 0, 1))

def tex_tin5(name, seed):
    """a pressed-tin ceiling, cream: square coffers with a beaded frame and a rosette, a hundred years of smoke in the corners"""
    n = TEXN; yy, xx = np.mgrid[0:n, 0:n].astype(float); m = fbm(n, seed, 3, 4); x, y = xx % 64 - 31.5, yy % 64 - 31.5; e = np.maximum(np.abs(x), np.abs(y)); r = np.sqrt(x ** 2 + y ** 2); a = np.arctan2(y, x); lit = (x + y) / 64
    k = np.full((n, n), 0.90); k = np.where(e > 29.5, 0.52, k); k = np.where((e > 26.5) & (e <= 29.5), 1.0, k); k = np.where((e > 23) & (e <= 26.5), 0.74 - 0.12 * lit, k); k = np.where((e > 23) & (e <= 26.5) & ((np.minimum(np.abs(x), np.abs(y)) // 2.6) % 2 < 1), k * 1.22, k)
    pet = 13 + 5 * np.cos(a * 8); k = np.where(np.abs(r - pet) < 1.4, 0.58, k); k = np.where(r < pet - 1.4, 0.98 - 0.16 * lit + 0.10 * np.cos(a * 8), k); k = np.where(np.abs(r - 5) < 1.1, 0.60, k); q = np.abs(np.abs(x) - np.abs(y)); k = np.where((q < 1.4) & (r > 21) & (e <= 23), 0.70, k)
    k *= 0.86 + 0.22 * m; return _img(name, np.clip(_col((1.0, 0.95, 0.80)) * k[:, :, None], 0, 1))

def tex_desert5(name, seed):
    """open desert, seen flat from the train: soft wind ripples that fork and fade, gravel patches, small stones with their shadows"""
    n = TEXN; yy, xx = np.mgrid[0:n, 0:n] / n; w = fbm(n, seed, 2, 4) - 0.5; m = fbm(n, seed + 3, 3, 4); f = fbm(n, seed + 5, 16, 2); amp = np.clip((fbm(n, seed + 7, 2, 3) - 0.40) * 3, 0, 1)
    k = 0.86 + 0.07 * amp * np.sin((yy * 13 + 1.6 * w + xx) * TAU) + 0.20 * (m - 0.5) + 0.07 * (f - 0.5); rgb = _col((0.98, 0.82, 0.60)) * k[:, :, None]; rs = np.random.RandomState(seed)
    g = np.clip((fbm(n, seed + 9, 3, 3) - 0.56) * 5, 0, 1)[:, :, None]; rgb = rgb * (1 - 0.30 * g) + _col((0.74, 0.54, 0.38)) * k[:, :, None] * 0.30 * g; Y, X = np.mgrid[0:n, 0:n]
    for _ in range(46):
        cx, cy, r = rs.randint(0, n), rs.randint(0, n), rs.uniform(0.7, 2.1); dx = (X - cx + 64) % n - 64; dy = (Y - cy + 64) % n - 64; rgb[(dx - 1) ** 2 + ((dy - 1.2) * 1.3) ** 2 < (r + 0.7) ** 2] *= 0.78; rgb[dx ** 2 + (dy * 1.3) ** 2 < r ** 2] = np.array((0.80, 0.62, 0.46)) * rs.uniform(0.7, 1.15)
    return _img(name, np.clip(rgb, 0, 1))

def mk5(kind):
    if kind in TEX: return TEX[kind]
    f = {"varn": lambda: tex_varnish5("cpm5_wood_varnish", SEED5 + 1), "dam": lambda: tex_damask5("cpm5_cloth_damask", SEED5 + 2), "tuft": lambda: tex_tuft5("cpm5_cloth_tuft", SEED5 + 3), "runner": lambda: tex_runner5("cpm5_cloth_runner", SEED5 + 4),
         "tin5": lambda: tex_tin5("cpm5_plaster_tin", SEED5 + 5), "desert": lambda: tex_desert5("cpm5_sand_desert", SEED5 + 6)}.get(kind)
    if f is None: return mk4(kind)
    TEX[kind] = material("cpm5_mat_" + kind, f()); return TEX[kind]
def glowmat(a=0.20): return material("cpm5_glow", alpha=a)

# ---- shapes ------------------------------------------------------------------------------------------------------------------------
def mould(B, prof, a, b, out, mi, col, up=(0, 0, 1), T=16.0, smooth=True, caps=False, off=0.0):
    """a run of moulding: prof = [(out, up), ...] drawn along a -> b; one row of corners at each end, so it is cheap and its edges catch the light softly"""
    a, b, o, u = V3(a), V3(b), V3(out), V3(up); G = [[a + o * p[0] + u * p[1] for p in prof], [b + o * p[0] + u * p[1] for p in prof]]; L = (b - a).length; q = [0.0]
    for p, r in zip(prof, prof[1:]): q.append(q[-1] + math.hypot(r[0] - p[0], r[1] - p[1]))
    fl = (b - a).cross(u).dot(o) > 0; vs, fs = sheet(B, G, mi, col, lambda i, j, p: (off + i * L / T, (off * 3.7 + q[j] / T) % 7), smooth=smooth, flip=not fl)
    if caps:
        for r, e in ((G[0], not fl), (G[1], fl)): f = tri_fan(B, r if not e else r[::-1], mi, mul(col, 0.9))
    return fs
def board(B, q, mi, col, T=16.0, off=(0, 0), grain=None):
    """a flat face, its picture laid true to size; grain = 'v' turns it to run up the piece"""
    q = [V3(p) for p in q]; u = (q[1] - q[0]).normalized(); n = (q[1] - q[0]).cross(q[-1] - q[0]).normalized(); v = n.cross(u); w = [((p - q[0]).dot(u) / T + off[0], (p - q[0]).dot(v) / T + off[1]) for p in q]
    return B.quad([tuple(p) for p in q], col, mi, uvs=[(y, x) for x, y in w] if grain == "v" else w)
def rpanel(B, q, th, ins, mi, col, T=16.0, off=(0, 0), grain=None, edge=(0.60, 1.14)):
    """a raised panel: a bevel all round (dark at the foot, light on the arris) and its field"""
    q = [V3(p) for p in q]; n = (q[1] - q[0]).cross(q[3] - q[0]).normalized(); u = (q[1] - q[0]).normalized(); v = n.cross(u); t = []
    for i in range(4): e1, e2 = (q[(i + 1) % 4] - q[i]).normalized(), (q[i - 1] - q[i]).normalized(); t.append(q[i] + (e1 + e2) * ins + n * th)
    a, b = [B.bm.verts.new(p) for p in q], [B.bm.verts.new(p) for p in t]; fs = [B.bm.faces.new(b)] + [B.bm.faces.new((a[i], a[(i + 1) % 4], b[(i + 1) % 4], b[i])) for i in range(4)]
    for f in fs:
        f.material_index = mi; B.facecol[f] = col
        for l in f.loops: d = l.vert.co - q[0]; w = (d.dot(u) / T + off[0], d.dot(v) / T + off[1]); l[B.uv].uv = w[::-1] if grain == "v" else w
    for x in b: tint(B, x, (edge[1],) * 3)
    for x in a: tint(B, x, (edge[0],) * 3)
    _soft(B, fs); return fs
def block5(B, c, s, mi, col, T=16.0, drop="+y-z", off=(0, 0), bev=0.0):
    """a box of boards, the hidden sides left out (drop: any of +x -x +y -y +z -z)"""
    x, y, z = c; a, b, h = s[0] / 2, s[1] / 2, s[2] / 2; F = {"-y": [(x - a, y - b, z - h), (x + a, y - b, z - h), (x + a, y - b, z + h), (x - a, y - b, z + h)], "+y": [(x + a, y + b, z - h), (x - a, y + b, z - h), (x - a, y + b, z + h), (x + a, y + b, z + h)],
        "-x": [(x - a, y + b, z - h), (x - a, y - b, z - h), (x - a, y - b, z + h), (x - a, y + b, z + h)], "+x": [(x + a, y - b, z - h), (x + a, y + b, z - h), (x + a, y + b, z + h), (x + a, y - b, z + h)],
        "+z": [(x - a, y - b, z + h), (x + a, y - b, z + h), (x + a, y + b, z + h), (x - a, y + b, z + h)], "-z": [(x - a, y + b, z - h), (x + a, y + b, z - h), (x + a, y - b, z - h), (x - a, y - b, z - h)]}
    out = []
    for k, q in F.items():
        if k in drop: continue
        w, t = (V3(q[1]) - V3(q[0])).length, (V3(q[3]) - V3(q[0])).length; out.append(board(B, q, mi, col, T, off, "v" if t > w * 1.2 else None))
    return out
def disc5(B, c, r, out, mi, col, seg=8): return face_disc(B, c, r, mi, col, seg, out)
def orb(B, c, r, mi, col, sub=1, sq=1.0):
    fs = ball(B, c, r, mi, col, sub=sub, sq=sq); return fs
def loop_uv(fs, B, T):
    for f in fs:
        for l in f.loops: l[B.uv].uv = (l[B.uv].uv.x * T, l[B.uv].uv.y * T)
def case5(B, c, s, mi, col, trim, bev=0.5):
    """a suitcase: soft edges, two straps with buckles, a handle"""
    fs = slab(B, c, s, mi, col, bev=bev, segs=1); loop_uv(fs, B, 1.6); x, y, z = c; a, b, h = s[0] / 2, s[1] / 2, s[2] / 2
    for k in (-0.52, 0.52): u = k * s[0] / 1.55; mould(B, [(-0.05, -h + 0.1), (0.14, -h + 0.5), (0.14, h - 0.4), (-0.3, h + 0.12)], (x + u - 0.45, y - b, z), (x + u + 0.45, y - b, z), (0, -1, 0), mi, trim, T=8); rpanel(B, [(x + u - 0.42, y - b - 0.16, z - 0.5), (x + u + 0.42, y - b - 0.16, z - 0.5), (x + u + 0.42, y - b - 0.16, z + 0.5), (x + u - 0.42, y - b - 0.16, z + 0.5)], 0.12, 0.15, mi, BR)
    tube(B, [(x - 1.3, y - b * 0.4, z + h - 0.1), (x - 0.8, y - b * 0.4, z + h + 0.75), (x + 0.8, y - b * 0.4, z + h + 0.75), (x + 1.3, y - b * 0.4, z + h - 0.1)], 0.22, mi, trim, seg=4, caps=False)
_finish4 = Builder.finish
def _finish5(self, name, **kw):
    """no face without a piece of the picture: where its corners all fall on one point or line, the next-gen light drops the face (the car's lamp shade vanished)"""
    self.bm.normal_update()
    for f in self.bm.faces:
        u = [l[self.uv].uv.copy() for l in f.loops]
        if max(abs((u[i] - u[0]).cross(u[i + 1] - u[0])) for i in range(1, len(u) - 1)) > 1e-7: continue
        n = f.normal; a = n.orthogonal().normalized(); b = n.cross(a); c = f.calc_center_median(); m = sum(u, Vector((0, 0))) / len(u)
        for l in f.loops: d = l.vert.co - c; l[self.uv].uv = (m.x + d.dot(a) * 0.01, m.y + d.dot(b) * 0.01)
    return _finish4(self, name, **kw)
Builder.finish = _finish5
def bounds(B, name, lo, hi):
    """says how far the shape is from the older file's bounds (glTF space); no stretching: these pieces meet end to end"""
    vs = B.bm.verts; g = lambda k: ([v.co.x for v in vs], [v.co.z for v in vs], [-v.co.y for v in vs])[k]; d = [(min(g(k)) - lo[k], max(g(k)) - hi[k]) for k in range(3)]; print("FITTED", name, " ".join("%+.2f/%+.2f" % q for q in d))

# ---- the ORRE RAIL's passenger car (Wes 17.5 u; the car is cut away on the camera's side) ----------------------------------------------
def wall5(name, mix):
    """one 40 u window bay: raised-panel wainscot, moulded casing, open sash, damask drapes under a scalloped valance, a lit sconce, the bags on the rack"""
    B = Builder(); w, d = B.mat(mk5("varn")), B.mat(mk5("dam")); r = random.Random(SEED5 + mix); Y = (0, -1, 0); W = 20.0
    board(B, [(-W, 0, 0), (W, 0, 0), (W, 0, 14), (-W, 0, 14)], w, WAL_DK)
    for q in ([(W, 2, 0), (-W, 2, 0), (-W, 2, 14.6), (W, 2, 14.6)], [(-12, 2, 14.6), (-W, 2, 14.6), (-W, 2, 40.5), (-12, 2, 40.5)], [(W, 2, 14.6), (12, 2, 14.6), (12, 2, 40.5), (W, 2, 40.5)], [(12, 2, 33), (-12, 2, 33), (-12, 2, 40.5), (12, 2, 40.5)]): board(B, q, w, WAL_DK, T=40)        # the car's skin behind it, the window left open: the land slides past in it
    mould(B, [(0.0, 2.2), (0.35, 1.9), (0.5, 1.4), (0.5, 0.0)], (-W, 0, 0), (W, 0, 0), Y, w, WAL_DK); mould(B, [(0.0, 13.0), (0.55, 13.3), (0.55, 13.7), (1.0, 14.0), (1.0, 14.5), (0.0, 14.7)], (-W, 0, 0), (W, 0, 0), Y, w, WAL_LT, off=0.3)
    for k in range(4):
        x = -15 + k * 10; o = (r.random(), r.random()); rpanel(B, [(x - 4.1, -0.05, 2.9), (x + 4.1, -0.05, 2.9), (x + 4.1, -0.05, 12.4), (x - 4.1, -0.05, 12.4)], 0.42, 0.5, w, WAL, off=o, grain="v", edge=(0.42, 1.0))
        rpanel(B, [(x - 3.0, -0.50, 4.0), (x + 3.0, -0.50, 4.0), (x + 3.0, -0.50, 11.3), (x - 3.0, -0.50, 11.3)], 0.40, 0.75, w, WAL_LT if (k + mix) % 2 else mul(WAL_LT, 0.90), off=(o[1], o[0]), grain="v", edge=(0.60, 1.12))
    for s in (-1, 1):                                                     # the piers: damask paper in a gilt fillet, then the casing
        board(B, [(s * 16.6 - 3.4, 0, 14.6), (s * 16.6 + 3.4, 0, 14.6), (s * 16.6 + 3.4, 0, 35), (s * 16.6 - 3.4, 0, 35)], d, CRM, T=12, off=(0.25 * s, 0))
        for x0 in (s * 19.2,): mould(B, [(0, -0.2), (0.22, 0), (0, 0.2)], (x0, 0, 15.4), (x0, 0, 34.4), Y, d, BR, up=(1, 0, 0))
        mould(B, [(0.0, -1.25), (0.75, -1.05), (0.95, -0.4), (0.60, 0.1), (0.75, 0.7), (0.0, 0.9)][::1], (s * 13.2, 0, 14.6), (s * 13.2, 0, 34.0), Y, w, WAL, up=(s, 0, 0), off=0.4)
        board(B, [(s * 12.0, 0.0 if s < 0 else 2.0, 14.6), (s * 12.0, 2.0 if s < 0 else 0.0, 14.6), (s * 12.0, 2.0 if s < 0 else 0.0, 33), (s * 12.0, 0.0 if s < 0 else 2.0, 33)], w, WAL_DK, grain="v")
    mould(B, [(0.0, 13.6), (0.5, 13.7), (0.6, 14.4), (2.4, 14.7), (2.6, 15.1), (2.4, 15.5), (0.0, 15.6)], (-14.4, 0, 0), (14.4, 0, 0), Y, w, WAL_LT, caps=True)
    for s in (-1, 1): mould(B, [(0.0, 11.4), (0.7, 11.8), (0.9, 12.8), (2.0, 13.6), (2.2, 14.6)], (s * 10.2 - 0.6, 0, 0), (s * 10.2 + 0.6, 0, 0), Y, w, WAL, caps=True)
    # the sash: its lower half dropped behind the sill (one rail to be seen), the upper glazed with the sky in it
    for z, h in ((15.9, 0.9), (29.4, 1.0), (33.0, 0.8)): block5(B, (0, 0.6, z), (24.2, 0.9, h), w, WAL, drop="+y+x-x")
    for k in range(4): x = -9 + k * 6; board(B, [(x - 3, 0.7, 29.8), (x + 3, 0.7, 29.8), (x + 3, 0.7, 32.7), (x - 3, 0.7, 32.7)], d, (0.60, 0.80, 0.90, 1) if (k + mix) % 2 else (0.72, 0.90, 0.98, 1), T=40)
    for x in (-6, 0, 6): block5(B, (x, 0.45, 31.3), (0.5, 0.5, 3.2), w, WAL_DK, drop="+y-z+z")
    board(B, [(-W, 0, 34.6), (W, 0, 34.6), (W, 0, 40.2), (-W, 0, 40.2)], d, CRM, T=12); mould(B, [(0, 39.4), (0.25, 39.5), (0.55, 40.0), (0.65, 40.5), (0, 40.5)], (-W, 0, 0), (W, 0, 0), Y, d, BR)
    mould(B, [(1.5, 33.5), (2.6, 33.6), (3.0, 34.0), (3.0, 35.2), (3.5, 35.7), (3.5, 36.1), (0.0, 36.3)], (-16.4, 0, 0), (16.4, 0, 0), Y, w, WAL, caps=True, off=0.6)
    n = 25; G = []                                                        # the valance: five swags, folds falling to a gold fringe
    for i, q in enumerate((0.0, 0.5, 0.88, 1.0)):
        G.append([(-15.9 + 31.8 * k / n, -2.6 - 0.45 * abs(math.sin(k / 5 * math.pi)) - 0.25 * (k % 2) - 0.25 * q, 34.2 - q * (1.5 + 1.9 * abs(math.sin(k / 5 * math.pi)) ** 0.8)) for k in range(n + 1)])
    vs, fs = sheet(B, [[Vector(p) for p in q] for q in G], d, lambda i, j: BR if i == 2 else (WINE if (j // 5) % 2 else WINE_LT), lambda i, j, p: (p.x / 10, p.z / 10), flip=True)
    for j, v in enumerate(vs[1]): tint(B, v, (1.25,) * 3 if j % 2 else (0.72,) * 3)
    for s in (-1, 1):                                                     # drapes: gathered folds, tied back at the sill's height
        C, R = 8, 6; V = []
        for i in range(R + 1):
            v = i / R; tie = 0.56; inn = 10.6 + 3.9 * (v / tie) ** 1.5 if v <= tie else 14.5 - 2.0 * ((v - tie) / (1 - tie)) ** 0.8; q = 1 - 0.65 * math.exp(-((v - tie) / 0.13) ** 2)
            V.append([Vector((s * (inn + (16.6 - inn) * c / C), -1.25 - 1.25 * q * (0.5 + 0.5 * math.cos(c * math.pi)) - 0.5 * (1 - q), 33.6 - v * 18.4)) for c in range(C + 1)])
        vs, fs = sheet(B, V, d, WINE, lambda i, j, p: (abs(p.x) / 10, p.z / 10), flip=s > 0)
        for i, row in enumerate(vs):
            for c, v in enumerate(row): k = (1.50 if c % 2 == 0 else 0.62) * (0.86 + 0.2 * (1 - i / R)); tint(B, v, (k, k * 0.92, k * 0.92))
        tube(B, [(s * 13.5, -1.5, 24.4), (s * 14.4, -2.9, 23.2), (s * 16.0, -2.7, 23.3), (s * 16.9, -0.6, 24.6)], 0.42, d, BR_LT, seg=4, caps=False); lathe(B, [(0.1, 0), (0.55, -0.6), (0.45, -1.0), (0.75, -3.0), (0.0, -3.1)], 6, d, BR, T(s * 14.2, -3.0, 22.9), caps=(False, False))
    sx = -16.5 if mix == 1 else 16.5; z0 = 27.4                           # the sconce: a cartouche, a swept arm, a glass chimney with the flame in it
    lathe(B, [(1.5, 0), (1.3, 0.35), (0.7, 0.5), (0.0, 0.8)], 8, d, BR, frame((sx, 0, 26.4), Y), sy=1.5, caps=(False, False)); tube(B, [(sx, -0.6, 26.0), (sx, -1.8, 25.2), (sx, -3.1, 25.5), (sx, -3.4, 26.4)], 0.3, d, BR_LT, seg=5, caps=False)
    lathe(B, [(0.3, 25.9), (1.2, 26.4), (1.35, 26.9), (0.6, 27.0)], 8, d, BR, T(sx, -3.4), caps=(False, False)); lathe(B, [(0.15, 27.0), (0.55, 27.6), (0.42, 28.5), (0.0, 29.5)], 6, d, (3.0, 2.3, 1.2, 1), T(sx, -3.4), caps=(False, False))
    fs, rg = lathe(B, [(0.7, 26.9), (1.5, 27.9), (1.45, 29.0), (0.85, 30.4), (0.95, 30.9)], 8, d, (2.4, 2.0, 1.3, 1), T(sx, -3.4), caps=(False, True)); [tint(B, v, (k, k * 0.97, k * 0.90)) for q, k in zip(rg, (0.62, 1.0, 1.05, 0.80, 0.55)) for v in q]       # frosted glass lit from inside (no see-through shells: ten draws saved over the car)
    LEA, LEA2, CAN, SAGE = (0.62, 0.30, 0.17, 1), (0.36, 0.18, 0.12, 1), (0.86, 0.72, 0.48, 1), (0.42, 0.48, 0.34, 1)
    if mix == 1: case5(B, (-11, -6.0, 36.7), (11, 6.5, 4.8), d, LEA, LEA2); case5(B, (2.6, -5.6, 36.0), (8.6, 5.6, 3.4), d, CAN, LEA2)
    else: case5(B, (-6, -6.0, 36.3), (10, 6.0, 4.2), d, SAGE, LEA2); case5(B, (-15.6, -5.5, 35.7), (6, 5.0, 3.0), d, LEA, LEA2)
    if mix == 1:                                                          # a duffel, its mouth drawn shut
        lathe(B, [(0.0, 0), (1.9, 0.3), (2.5, 1.6), (2.6, 4.5), (2.3, 6.4), (0.8, 7.2), (1.1, 7.9), (0.0, 7.6)], 8, d, SAGE, frame((9.2, -5.8, 36.9), (1, 0, 0)), rf=lambda k, i: 1 + 0.07 * math.sin(k * 2.4 + i), tile=10, caps=(False, False))
    else:                                                                 # a bedroll, two straps
        lathe(B, [(0.0, 0.2), (1.4, 0.0), (2.4, 0.3), (2.5, 9.6), (1.4, 9.9), (0.0, 9.7)], 9, d, (0.60, 0.40, 0.30, 1), frame((4.4, -5.6, 36.9), (1, 0, 0)), tile=8, caps=(False, False))
        for q in (2.2, 7.4): lathe(B, [(2.45, q), (2.72, q + 0.1), (2.72, q + 0.8), (2.45, q + 0.9)], 9, d, LEA2, frame((4.4, -5.6, 36.9), (1, 0, 0)), caps=(False, False))
    bounds(B, name, *(((-20.87, 0, -2), (20.1, 40.5, 9.35)) if mix == 1 else ((-20.1, 0, -2), (20.87, 40.5, 9.1)))); B.finish(name, ao=0.22, reach=4.0, rays=0.62, ground=False)

@model
def lib_rb2_wall_a(): wall5("lib_rb2_wall_a", 1)
@model
def lib_rb2_wall_b(): wall5("lib_rb2_wall_b", 2)

@model
def lib_rb2_seats():
    """two facing benches: deep-buttoned green velvet, a rolled front edge, wings and scrolled arms of walnut, brass; the table at the window"""
    B = Builder(); w, t = B.mat(mk5("varn")), B.mat(mk5("tuft")); D = 13.0
    for s in (-1, 1):
        X = lambda u: s * u
        def across(prof, y0, y1, mi, col, T=9.0, smooth=True):            # a long shape across the car: prof = (distance from the bay's middle, height)
            G = [[Vector((X(p[0]), y, p[1])) for p in prof] for y in (y0, y1)]; q = [0.0]
            for a, b in zip(prof, prof[1:]): q.append(q[-1] + math.hypot(b[0] - a[0], b[1] - a[1]))
            return sheet(B, G, mi, col, lambda i, j, p: ((p.y / T), q[j] / T), smooth=smooth, flip=s < 0)
        across([(11.2, 0.0), (11.2, 0.9), (11.7, 1.1), (11.7, 3.1)], -D + 0.6, -0.4, w, WAL_DK, T=16); across([(10.7, 3.0), (10.5, 3.4), (10.7, 4.0), (11.3, 4.1)], -D + 0.6, -0.4, w, WAL_LT, T=16)          # kick board, seat rail
        for y0, y1 in ((-D + 0.8, -D / 2 - 0.05), (-D / 2 + 0.05, -0.6)):   # each place its own cushions
            vs, _ = across([(11.0, 3.9), (10.35, 4.5), (10.5, 5.35), (11.6, 5.75), (14.0, 5.65), (16.6, 5.2)], y0, y1, t, GRN); [tint(B, v, (k, k, k)) for r in vs for v, k in zip(r, (0.6, 0.9, 1.35, 1.25, 1.0, 0.55))]
            vs, _ = across([(16.2, 5.0), (15.7, 6.4), (16.0, 8.0), (16.6, 10.4), (16.9, 11.8), (17.6, 12.3), (18.3, 12.0)], y0, y1, t, GRN); [tint(B, v, (k, k, k)) for r in vs for v, k in zip(r, (0.5, 0.95, 1.1, 1.2, 1.4, 1.3, 0.8))]
            for y in (y0, y1): f = tri_fan(B, [(X(u), y, z) for u, z in ((11.0, 3.9), (10.35, 4.5), (10.5, 5.35), (11.6, 5.75), (16.6, 5.2))][:: s if y == y0 else -s], t, GRN_DK)
        across([(18.9, 0.0), (18.9, 11.6), (18.5, 12.6), (17.9, 12.95), (17.3, 12.7), (17.2, 12.2)][::-1], -D + 0.2, -0.1, w, WAL, T=16)    # the back's frame and its rolled top
        PR = [(10.3, 0.0), (18.9, 0.0), (18.9, 12.4), (18.2, 12.95), (17.0, 12.3), (16.3, 9.6), (15.2, 8.2), (12.2, 7.6), (10.9, 7.7), (10.1, 7.0), (10.4, 5.9), (11.0, 5.2), (10.6, 3.0)]
        for y0, y1, e in ((-D - 0.1, -D + 0.7, -1), (-0.8, 0.0, 1)):      # the end frames: one carved outline, an inlaid panel, the arm's scroll
            for y, o in ((y0, -1), (y1, 1)):
                f = B.bm.faces.new([B.bm.verts.new((X(u), y, z)) for u, z in (PR if (s * o < 0) else PR[::-1])]); f.material_index = w; B.facecol[f] = WAL
                for l in f.loops: l[B.uv].uv = (l.vert.co.z / 16, l.vert.co.x / 16)
            C = PR + [PR[0]]; vs, _ = sheet(B, [[Vector((X(u), y, z)) for u, z in C[2:]] for y in (y0, y1)], w, WAL_LT, lambda i, j, p: (j * 0.2, i * 0.05), flip=s > 0)
            if e < 0: rpanel(B, [(X(11.6) if s > 0 else X(17.8), y0 - 0.02, 1.0), (X(17.8) if s > 0 else X(11.6), y0 - 0.02, 1.0), (X(17.8) if s > 0 else X(11.6), y0 - 0.02, 6.8), (X(11.6) if s > 0 else X(17.8), y0 - 0.02, 6.8)], 0.16, 0.4, w, WAL_LT, grain="v", edge=(0.45, 1.1))
            lathe(B, [(0.0, -0.12), (0.95, -0.1), (1.05, 0.2), (1.05, 0.8), (0.95, 1.05), (0.0, 1.1)], 8, w, WAL_LT, frame((X(11.0), y1 + 0.1, 7.1), (0, -1, 0)), caps=(False, False))
            tube(B, [(X(10.9), (y0 + y1) / 2, 7.9), (X(13.0), (y0 + y1) / 2, 8.1), (X(15.2), (y0 + y1) / 2, 8.6), (X(16.4), (y0 + y1) / 2, 10.0)], [0.55, 0.6, 0.55, 0.35], w, WAL_LT, seg=5, caps=False)
        disc5(B, (X(11.0), -D - 0.28 + 0.08, 7.1), 0.5, (0, -1, 0), t, BR_LT, 6); tube(B, [(X(17.4), -D - 0.1, 10.2), (X(17.0), -D - 0.28, 10.9), (X(17.4), -D - 0.28, 12.0), (X(18.1), -D - 0.1, 12.2)], 0.2, t, BR_LT, seg=4, caps=False)
    mould(B, [(-0.2, 7.2), (0.1, 7.3), (0.25, 7.6), (0.1, 7.9), (-0.2, 7.95)], (-3.8, -5.8, 0), (3.8, -5.8, 0), (0, -1, 0), w, WAL_LT); board(B, [(-3.8, -5.6, 7.95), (3.8, -5.6, 7.95), (3.8, 0, 7.95), (-3.8, 0, 7.95)], w, WAL, off=(0.2, 0.4))
    for s in (-1, 1): board(B, [(s * 3.8, -5.6 if s > 0 else 0, 7.2), (s * 3.8, 0 if s > 0 else -5.6, 7.2), (s * 3.8, 0 if s > 0 else -5.6, 7.95), (s * 3.8, -5.6 if s > 0 else 0, 7.95)], w, WAL_DK)
    vs, _ = sheet(B, [[Vector((x, y, z)) for x in (-1.5, 0, 1.5)] for y, z in ((-0.1, 8.02), (-5.95, 8.02), (-6.1, 7.6), (-6.05, 6.3))], t, (1.5, 1.36, 1.10, 1), lambda i, j, p: (0.5 + p.x * 0.006, 0.25 + (p.y - p.z) * 0.006), flip=True); tube(B, [(0, -0.3, 3.0), (0, -2.2, 5.2), (0, -4.2, 7.3)], 0.3, t, BR, seg=4, caps=False)
    lathe(B, [(0.55, 8.0), (0.75, 8.1), (0.3, 8.4), (0.8, 9.0), (0.85, 10.1), (0.7, 10.1), (0.0, 9.9)], 7, t, (0.95, 0.95, 0.92, 1), T(-2.7, -2.2), caps=(False, False)); rpanel(B, [(1.2, -4.8, 8.0), (3.2, -4.4, 8.0), (2.8, -1.9, 8.0), (0.8, -2.3, 8.0)], 0.35, 0.12, t, (0.24, 0.32, 0.46, 1))       # a cup, a book
    bounds(B, "seats", (-18.9, 0, -0.12), (18.9, 12.95, 13.3)); B.finish("lib_rb2_seats", ao=0.30, reach=4.5, rays=0.65)

@model
def lib_rb2_floor():
    B = Builder(); w, c = B.mat(mk5("varn")), B.mat(mk5("runner")); r = random.Random(SEED5 + 5); y = -21.88
    for k in range(8):                                                    # boards, four to a strip of the picture, each strip its own light and its own length of tree
        d = (15.38 if k in (3, 4) else 0); y1 = y + 43.76 / 8; q = r.uniform(0.84, 1.10); mould(B, [(-(y1 - 0.02), 0.5), (-(y1 - 0.12), 0.56), (-(y + 0.12), 0.56), (-(y + 0.02), 0.5)][::-1], (-20, 0, 0), (20, 0, 0), (0, -1, 0), w, (0.92 * q, 0.70 * q, 0.52 * q, 1), T=20.0, off=round(r.random() * 8) / 8); y = y1
    board(B, [(-20, -21.88, 0), (20, -21.88, 0), (20, -21.88, 0.5), (-20, -21.88, 0.5)], w, WAL_DK)
    vs, _ = sheet(B, [[Vector((x, y, z)) for x in (-20, 0, 20)] for y, z in ((-6.0, 0.5), (-5.8, 0.79), (5.8, 0.79), (6.0, 0.5))], c, (1.12, 1.12, 1.12, 1), lambda i, j, p: (p.x / 10, 0.02 + 0.96 * (p.y + 6) / 12))
    bounds(B, "floor", (-20, 0, -21.88), (20, 0.79, 21.88)); B.finish("lib_rb2_floor", ao=0.05, top=0.30, rays=0.2, ground=False)

@model
def lib_rb2_ceiling():
    """pressed tin on a coved ceiling, a raised clerestory with vents, walnut arches, a pendant lamp; the luggage rack over the window bay"""
    B = Builder(); p, w = B.mat(mk5("tin5")), B.mat(mk5("varn")); H = 42.0; S = [(-22, 39.6), (-20.6, 40.8), (-18, 41.6), (-14, 42.0), (-7.2, 42.2), (-7.0, 41.6), (-6.4, 41.6), (-6.2, 42.7), (0, 42.8)]; S = S + [(-a, b) for a, b in S[-2::-1]]; q = [0.0]
    for a, b in zip(S, S[1:]): q.append(q[-1] + math.hypot(b[0] - a[0], b[1] - a[1]))
    trim = lambda i, j: BR if j in (4, 5, 6, 9, 10, 11) else (1.08, 1.02, 0.90, 1)
    vs, fs = sheet(B, [[Vector((x, a, b)) for a, b in S] for x in (-20, 20)], p, trim, lambda i, j, P: (P.x / 16, q[j] / 16), flip=True)
    for r in vs:
        for v, k in zip(r, (0.62, 0.78, 0.92, 1.0, 1.0, 0.9, 1.0, 0.8, 0.95, 0.8, 1.0, 0.9, 1.0, 1.0, 0.92, 0.78, 0.62)): tint(B, v, (k, k * 0.98, k * 0.94))
    for x0, x1 in ((-20, -18.6), (18.6, 20)):                             # half an arch at each end: two bays make a whole one
        P = [(a, b - 0.9) for a, b in S if abs(a) not in (7.2, 6.4)]; P = [(a, min(b, 41.3)) for a, b in P]; A = [[Vector((x, a, b)) for a, b in P] for x in (x0, x1)]; sheet(B, A, w, WAL, lambda i, j, v: (v.y / 16, i * 0.08), flip=True)
        xe = x1 if x0 < 0 else x0; sheet(B, [[Vector((xe, a, b)) for a, b in P], [Vector((xe, a, min(41.95, b + 0.85))) for a, b in P]], w, WAL_DK, lambda i, j, v: (v.y / 16, 0.3 + i * 0.08), flip=x0 > 0)
    for x in (-12.5, 12.5):                                               # the clerestory's vents: a brass frame, louvres
        rpanel(B, [(x - 4, 4.4, 42.6), (x + 4, 4.4, 42.6), (x + 4, -4.4, 42.6), (x - 4, -4.4, 42.6)], 0.25, 0.4, w, BR); [mould(B, [(-0.5, 0.10), (0.0, -0.18), (0.5, 0.10)], (x - 3.2, y, 42.28), (x + 3.2, y, 42.28), (0, -1, 0), w, WAL_DK if k % 2 else BR_DK) for k, y in enumerate((-3.0, -1.5, 0.0, 1.5, 3.0))]
    lathe(B, [(3.0, 42.6), (2.8, 42.0), (1.6, 41.7), (0.5, 41.3), (0.22, 41.0), (0.22, 38.4), (1.2, 38.0), (1.7, 37.2)], 10, w, BR_LT, T(0, 0), caps=(False, False))
    rf = lambda k, i: 1.0 + (0.05 if k % 2 else -0.03) * min(i, 3); lathe(B, [(1.6, 37.5), (2.7, 36.7), (3.6, 35.4), (4.1, 34.2), (3.7, 34.0)], 16, p, (1.9, 1.65, 1.15, 1), T(0, 0), rf=rf, caps=(False, False)); [setattr(l[B.uv], "uv", (0.246 + 0.004 * l.vert.co.x + 0.003 * l.vert.co.y, 0.754 + 0.005 * (l.vert.co.z - 36))) for r in B.bm.faces if r.material_index == p and B.facecol.get(r) == (1.9, 1.65, 1.15, 1) for l in r.loops]; lathe(B, [(4.05, 34.35), (4.35, 34.15), (4.05, 33.9)], 16, w, BR_LT, T(0, 0), caps=(False, False))
    orb(B, (0, 0, 34.6), 1.5, p, (3.2, 2.7, 1.7, 1))                       # (no see-through glow shells: with one, every ceiling bay was drawn on its own - plus/render/Batch1 bakes only solid pieces)
    o = 20.0                                                              # the rack: scrolled brackets out of the wall, tube rails, a corded net
    for x in (-18, 0, 18):
        tube(B, [(x, o - 0.4, 30.4), (x, o - 2.2, 30.8), (x, o - 5.4, 32.2), (x, o - 8.6, 33.4), (x, o - 9.8, 34.2), (x, o - 9.8, 35.9)], [0.34, 0.38, 0.36, 0.32, 0.30, 0.30], w, BR_LT, seg=5, caps=False); tube(B, [(x, o - 3.4, 32.0), (x, o - 2.4, 32.9), (x, o - 1.4, 32.4), (x, o - 1.9, 31.6)], 0.24, w, BR, seg=4, caps=False); orb(B, (x, o - 9.8, 36.1), 0.55, w, BR_LT, sub=1)
        tube(B, [(x, o - 0.4, 34.2), (x, o - 9.8, 34.2)], 0.28, w, BR, seg=4, caps=False)
    for y, z, r in ((-1.5, 34.2, 0.30), (-9.8, 34.2, 0.32), (-9.8, 35.6, 0.24)): tube(B, [(-20, o + y, z), (20, o + y, z)], r, w, BR_LT, seg=5, caps=False)
    for k in range(9):
        for d in (-1, 1):
            a, b = -18 + k * 4.5, -18 + k * 4.5 + d * 8.3
            if abs(b) < 19.6: tube(B, [(a, o - 1.5, 34.0), (b, o - 9.8, 34.0)], 0.12, w, (0.62, 0.50, 0.32, 1), seg=3, caps=False)
    bounds(B, "ceiling", (-20, 27.6, -22), (20, 42.8, 22)); B.finish("lib_rb2_ceiling", ao=0.0, top=0.0, bounce=0.34, reach=2.5, rays=0.35, ground=False)

@model
def lib_rb2_end():
    """the car's end wall: a vestibule door with an arched light, panelled sides, a carved cornice, a brass plate"""
    B = Builder(); w, d = B.mat(mk5("varn")), B.mat(mk5("dam")); Y = (0, -1, 0); block5(B, (0, 1.0, 20), (44, 2.0, 40), w, WAL_DK, drop="-z")
    mould(B, [(0, 2.4), (0.5, 2.0), (0.7, 1.4), (0.7, 0)], (-22, 0, 0), (22, 0, 0), Y, w, WAL_DK); mould(B, [(0, 37.0), (0.4, 37.2), (0.5, 38.0), (0.95, 38.6), (1.1, 39.3), (1.3, 39.6), (1.3, 40.0), (0, 40.0)], (-22, 0, 0), (22, 0, 0), Y, w, WAL_LT); mould(B, [(0.45, 38.0), (0.75, 38.2), (0.75, 38.4), (0.6, 38.5)], (-22, 0, 0), (22, 0, 0), Y, d, BR_LT)
    for s in (-1, 1):
        x = s * 14.6
        rpanel(B, [(x - 6.4, -0.02, 3.2), (x + 6.4, -0.02, 3.2), (x + 6.4, -0.02, 14.4), (x - 6.4, -0.02, 14.4)], 0.40, 0.6, w, WAL, grain="v", edge=(0.45, 1.0)); rpanel(B, [(x - 5.0, -0.44, 4.6), (x + 5.0, -0.44, 4.6), (x + 5.0, -0.44, 13.0), (x - 5.0, -0.44, 13.0)], 0.40, 1.0, w, WAL_LT, off=(0.3, 0.6), grain="v", edge=(0.6, 1.12))
        mould(B, [(0.0, 14.9), (0.55, 15.2), (0.55, 15.6), (1.0, 15.9), (1.0, 16.4), (0.0, 16.6)], (s * 7.8, 0, 0), (s * 22, 0, 0), Y, w, WAL_LT)
        rpanel(B, [(x - 6.4, -0.02, 17.6), (x + 6.4, -0.02, 17.6), (x + 6.4, -0.02, 36.2), (x - 6.4, -0.02, 36.2)], 0.36, 0.55, w, WAL, grain="v", edge=(0.45, 1.05)); board(B, [(x - 5.5, -0.42, 18.5), (x + 5.5, -0.42, 18.5), (x + 5.5, -0.42, 35.3), (x - 5.5, -0.42, 35.3)], d, CRM, T=12)
        for z in (18.9, 34.9): mould(B, [(0.40, -0.2), (0.62, 0), (0.40, 0.2)], (x - 5.1, 0, z), (x + 5.1, 0, z), Y, d, BR)
        for q in (-5.1, 5.1): mould(B, [(0.40, -0.2), (0.62, 0), (0.40, 0.2)], (x + q, 0, 18.9), (x + q, 0, 34.9), Y, d, BR, up=(1, 0, 0))
        mould(B, [(0.0, -1.0), (0.9, -0.9), (1.25, -0.3), (1.25, 0.3), (0.9, 0.9), (0.0, 1.0)], (s * 7.0, 0, 0), (s * 7.0, 0, 35.8), Y, w, WAL, up=(1, 0, 0)); rpanel(B, [(s * 7.0 - 1.3, -0.1, 34.6), (s * 7.0 + 1.3, -0.1, 34.6), (s * 7.0 + 1.3, -0.1, 37.0), (s * 7.0 - 1.3, -0.1, 37.0)], 1.35, 0.3, w, WAL_LT)
        # a framed picture of the line on each side: a mesa under an evening sky (our own few strokes)
        zf = 27.0; q = 3.7; rpanel(B, [(x - q, -0.44, zf - 3.4), (x + q, -0.44, zf - 3.4), (x + q, -0.44, zf + 3.4), (x - q, -0.44, zf + 3.4)], 0.5, 0.5, w, WAL_LT, edge=(0.6, 1.3)); a, b = x - q + 0.6, x + q - 0.6; Z = lambda t: zf - 2.7 + 5.4 * t
        for t0, t1, c in ((0, 0.30, (0.72, 0.46, 0.26, 1)), (0.30, 0.55, (1.0, 0.66, 0.36, 1)), (0.55, 1.0, (0.40, 0.56, 0.66, 1))): board(B, [(a, -0.97, Z(t0)), (b, -0.97, Z(t0)), (b, -0.97, Z(t1)), (a, -0.97, Z(t1))], d, c, T=60)
        c0 = a + 1.6 + (s > 0) * 1.2; tri_fan(B, [(c0 - 1.2, -1.0, Z(0.28)), (c0 + 2.4, -1.0, Z(0.28)), (c0 + 1.7, -1.0, Z(0.62)), (c0 - 0.5, -1.0, Z(0.62))], d, (0.56, 0.24, 0.17, 1))
    door = lambda x0, x1, z0, z1, th=0.3, col=WAL_LT, y=-0.28: rpanel(B, [(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], th, 0.45, w, col, grain="v", edge=(0.5, 1.1))
    board(B, [(-6.2, -0.26, 0.4), (6.2, -0.26, 0.4), (6.2, -0.26, 35), (-6.2, -0.26, 35)], w, WAL, grain="v"); door(-4.9, -0.4, 5.2, 13.6); door(0.4, 4.9, 5.2, 13.6); door(-4.9, 4.9, 14.6, 17.0, 0.22, WAL); rpanel(B, [(-5.6, -0.27, 0.9), (5.6, -0.27, 0.9), (5.6, -0.27, 4.0), (-5.6, -0.27, 4.0)], 0.16, 0.2, d, BR)
    arc = [(-4.6, 18.4), (4.6, 18.4), (4.6, 28.6), (4.2, 30.6), (3.0, 32.2), (1.5, 33.1), (0, 33.4), (-1.5, 33.1), (-3.0, 32.2), (-4.2, 30.6), (-4.6, 28.6)]; f = tri_fan(B, [(x, -0.34, z) for x, z in arc], d, (0.62, 0.84, 0.94, 1)); C = arc + arc[:1]          # the door's light: sky in it, a bright bar of reflection
    for v in f.verts: tint(B, v, (1.15,) * 3 if v.co.z > 26 else (0.72, 0.78, 0.82))
    sheet(B, [[Vector((x * k, y, 26 + (z - 26) * k)) for x, z in C] for k, y in ((1.12, -0.28), (1.10, -0.70), (1.0, -0.74), (0.98, -0.36))], w, WAL_DK, lambda i, j, p: (j * 0.3, i * 0.06)); tri_fan(B, [(-3.4, -0.36, 19.4), (-1.9, -0.36, 19.4), (1.6, -0.36, 30.4), (0.2, -0.36, 30.4)], d, (0.92, 1.06, 1.1, 1))
    mould(B, [(0.34, -0.3), (0.7, 0), (0.34, 0.3)], (-4.6, 0, 26.6), (4.6, 0, 26.6), Y, w, WAL_DK); mould(B, [(0.34, -0.3), (0.7, 0), (0.34, 0.3)], (0, 0, 18.4), (0, 0, 33.3), Y, w, WAL_DK, up=(1, 0, 0))
    rpanel(B, [(4.7, -0.28, 14.8), (5.9, -0.28, 14.8), (5.9, -0.28, 19.2), (4.7, -0.28, 19.2)], 0.2, 0.2, d, BR); lathe(B, [(0.35, 0), (0.35, 0.5), (0.75, 0.6), (0.85, 0.9), (0.5, 1.02), (0, 1.02)], 8, d, BR_LT, frame((5.3, -0.28, 17.2), Y), caps=(False, False))
    rpanel(B, [(-4.4, -0.05, 35.6), (4.4, -0.05, 35.6), (4.4, -0.05, 36.9), (-4.4, -0.05, 36.9)], 0.4, 0.2, d, BR); [rpanel(B, [(q - 0.35, -0.46, 35.95), (q + 0.35, -0.46, 35.95), (q + 0.35, -0.46, 36.55), (q - 0.35, -0.46, 36.55)], 0.05, 0.08, d, BR_DK) for q in (-3, -2, -1, 1, 2, 3)]
    bounds(B, "end", (-22, 0, -2), (22, 40, 1.3)); B.finish("lib_rb2_end", ao=0.22, reach=4.0, rays=0.6, ground=False)

@model
def lib_rb2_nook():
    """the conductor's corner: a desk with drawers, pigeonholes full of tickets, a clock, a green-shaded lamp, a round stool"""
    B = Builder(); w, d = B.mat(mk5("varn")), B.mat(mk5("dam")); r = random.Random(SEED5 + 9); Y = (0, -1, 0)
    block5(B, (0, 2.4, 5), (15.6, 6.4, 10), w, WAL_DK, drop="+y-z+z"); mould(B, [(-0.4, 9.9), (0.0, 10.1), (0.3, 10.5), (0.0, 10.85), (-0.4, 10.9)], (-8.5, -2.7, 0), (8.5, -2.7, 0), Y, w, WAL_LT, caps=True); board(B, [(-8.5, -2.4, 10.9), (8.5, -2.4, 10.9), (8.5, 6, 10.9), (-8.5, 6, 10.9)], w, WAL)
    for s in (-1, 1): block5(B, (s * 8.2, 1.8, 10.45), (0.6, 8.2, 0.9), w, WAL_LT, drop="+y-y-z")
    for x0 in (-7.4, 2.4):
        for k in range(3): z = 0.9 + k * 3.0; rpanel(B, [(x0, -0.82, z), (x0 + 5, -0.82, z), (x0 + 5, -0.82, z + 2.7), (x0, -0.82, z + 2.7)], 0.4, 0.35, w, WAL, edge=(0.45, 1.12)); lathe(B, [(0.25, 0), (0.25, 0.35), (0.5, 0.5), (0, 0.75)], 6, d, BR_LT, frame((x0 + 2.5, -1.2, z + 1.4), Y), caps=(False, False))
    board(B, [(-2.4, -0.7, 0.4), (2.4, -0.7, 0.4), (2.4, -0.7, 9.6), (-2.4, -0.7, 9.6)], w, (0.20, 0.13, 0.10, 1))
    block5(B, (0, 5.4, 21.9), (16, 1.2, 22), w, WAL, drop="+y-z"); mould(B, [(0, 31.4), (0.6, 31.7), (0.7, 32.4), (1.2, 32.8), (1.2, 33.0), (0, 33.0)], (-8.2, 4.8, 0), (8.2, 4.8, 0), Y, w, WAL_LT, caps=True)
    for i in range(3):                                                    # pigeonholes: dark boxes, slips of ticket paper standing in them
        for j in range(5):
            x, z = -7.0 + j * 2.8, 13.2 + i * 3.5; board(B, [(x + 0.15, 4.74, z), (x + 2.65, 4.74, z), (x + 2.65, 4.74, z + 3.1), (x + 0.15, 4.74, z + 3.1)], w, (0.17, 0.11, 0.09, 1)); h = r.uniform(1.2, 2.6)
            board(B, [(x + 0.4, 4.2, z), (x + 2.3, 4.2, z), (x + 2.3 - r.uniform(0, 0.3), 4.2, z + h), (x + 0.4 + r.uniform(0, 0.4), 4.2, z + h)], d, r.choice(((1.0, 0.92, 0.72, 1), (0.90, 0.56, 0.44, 1), (0.60, 0.76, 0.74, 1), (0.96, 0.80, 0.46, 1))), T=30)
    for i in range(4): mould(B, [(0, -0.2), (1.5, -0.2), (1.5, 0.2), (0, 0.2)], (-7.2, 4.8, 13.0 + i * 3.5), (7.2, 4.8, 13.0 + i * 3.5), Y, w, WAL_LT, smooth=False)
    for j in range(6): mould(B, [(0, -0.16), (1.4, -0.16), (1.4, 0.16), (0, 0.16)], (-7.1 + j * 2.8, 4.8, 13.0), (-7.1 + j * 2.8, 4.8, 23.5), Y, w, WAL, up=(1, 0, 0), smooth=False)
    lathe(B, [(3.0, 0), (3.0, 0.7), (2.6, 1.0), (2.4, 0.7)], 14, d, BR_LT, frame((0, 4.8, 27.6), Y), caps=(False, False)); disc5(B, (0, 4.05, 27.6), 2.5, Y, d, (1.1, 1.04, 0.90, 1), 14)
    for a, l in ((0.0, 1.9), (2.1, 1.3)): v = Vector((math.sin(a), 0, math.cos(a))); n = Vector((v.z, 0, -v.x)) * 0.16; c = Vector((0, 3.95, 27.6)); B.quad([tuple(c - n), tuple(c + n), tuple(c + n + v * l), tuple(c - n + v * l)], (0.10, 0.10, 0.12, 1), d)
    for k in range(12): a = k * TAU / 12; c = Vector((math.sin(a) * 2.1, 3.98, 27.6 + math.cos(a) * 2.1)); q = 0.16; B.quad([(c.x - q, c.y, c.z - q), (c.x + q, c.y, c.z - q), (c.x + q, c.y, c.z + q), (c.x - q, c.y, c.z + q)], (0.16, 0.14, 0.14, 1), d)
    lathe(B, [(1.6, 10.9), (1.5, 11.3), (0.5, 11.7), (0.35, 14.6), (0.5, 15.2)], 8, d, BR_LT, T(6, 1.6), caps=(False, False)); lathe(B, [(0.5, 16.9), (1.6, 16.6), (2.4, 15.4), (2.5, 14.8), (2.2, 15.0)], 10, d, (0.16, 0.56, 0.36, 1), T(6, 1.6), caps=(False, False)); lathe(B, [(2.2, 14.95), (0.0, 15.3)], 10, d, (3, 2.6, 1.6, 1), T(6, 1.6), caps=(False, False))
    for s in (-1, 1): rpanel(B, [(-5.4 + (s > 0) * 2.6, -1.4, 10.95), (-2.9 + (s > 0) * 2.6, -1.4, 10.95), (-2.9 + (s > 0) * 2.6, 2.0, 10.95), (-5.4 + (s > 0) * 2.6, 2.0, 10.95)], 0.35, 0.15, d, (1.0, 0.94, 0.78, 1))
    slab(B, (2.4, -0.6, 11.5), (1.6, 1.0, 1.2), d, (0.28, 0.29, 0.32, 1), bev=0.2, segs=1); tube(B, [(2.0, -0.6, 12.0), (2.2, -0.6, 13.2), (3.4, -0.6, 13.0)], 0.2, d, BR_LT, seg=4)
    lathe(B, [(3.2, 0), (2.9, 0.6), (1.0, 1.4), (0.7, 3.0), (0.7, 6.4), (1.6, 7.6), (3.2, 7.9)], 10, w, WAL_LT, T(0, -8), caps=(False, False)); lathe(B, [(3.2, 7.8), (3.4, 8.3), (3.2, 9.0), (1.8, 9.3), (0, 9.2)], 10, d, WINE_LT, T(0, -8), caps=(False, False))
    bounds(B, "nook", (-8.5, 0, -6), (8.5, 33, 11.4)); B.finish("lib_rb2_nook", ao=0.28, reach=4.0, rays=0.6)

@model
def lib_rb2_ground():
    """the desert the line runs through: low dunes, dry pans and gravel, never the same twice over 1600 u; the ballast bed, sleepers, rails; the car's underframe"""
    B = Builder(); s, g = B.mat(mk5("desert")), B.mat(matc("gravel")); N = 19; r = random.Random(SEED5 + 10); nz = lambda x, y, k, o: noise.noise(Vector((x * k + o, y * k - o, o * 0.7)))
    def at(i): t = i / N * 2 - 1; return math.copysign(abs(t) ** 1.5, t) * 800       # finer near the car
    vs, fs = sheet(B, [[Vector((at(i), at(j), -16.0)) for i in range(N + 1)] for j in range(N + 1)], s, (1, 1, 1, 1), lambda i, j, p: (0, 0))
    for f in fs:
        for l in f.loops: p = l.vert.co; l[B.uv].uv = ((p.x + 26 * nz(p.x, p.y, 0.008, 3.1)) / 58, (p.y + 26 * nz(p.x, p.y, 0.008, 9.4)) / 58)
    for q in vs:
        for v in q:
            x, y = v.co.x, v.co.y; a = min(1, max(0, (abs(y) - 34) / 120)); d = nz(x, y, 0.006, 1.7); v.co.z = -16 + a * max(0.0, 5.2 * d + 1.8 * nz(x, y, 0.017, 5.0)) * (abs(y) < 799 and abs(x) < 799); k = 0.92 + 0.50 * nz(x, y, 0.0045, 6.0) + 0.24 * nz(x, y, 0.02, 2.0) + 0.02 * (v.co.z + 16); c = nz(x, y, 0.0035, 12.0); far = min(1, math.hypot(x, y) / 1100); tint(B, v, tuple((1 - far * 0.35) * k * w + far * 0.35 * h for w, h in zip((1.0 + 0.10 * c, 0.92 - 0.12 * c, 0.86 - 0.26 * c), (1.0, 0.94, 0.88))))
    X = [-800 + 1600 * i / 16 for i in range(17)]
    vs, _ = sheet(B, [[Vector((x, y + (1.6 * nz(x, y, 0.09, 4) if abs(y) > 18 else 0), z)) for x in X] for y, z in ((-31, -15.9), (-25, -14.0), (-19, -8.4), (19, -8.4), (25, -14.0), (31, -15.9))], g, (0.92, 0.84, 0.74, 1), lambda i, j, p: (p.x / 12.5, (i * 9 + (13 if i > 2 else 0)) / 12.5))
    for i, q in enumerate(vs): [tint(B, v, ((1.05, 0.94, 0.78), (0.86, 0.80, 0.72), (1, 1, 1), (1, 1, 1), (0.86, 0.80, 0.72), (1.05, 0.94, 0.78))[i]) for v in q]
    for k in range(34): x = -396 + k * 24; mould(B, [(-1.7, -8.4), (-1.5, -7.2), (1.5, -7.2), (1.7, -8.4)], (x, -15 - r.uniform(0, 1), 0), (x, 15 + r.uniform(0, 1), 0), (1, 0, 0), g, mul((0.50, 0.37, 0.27, 1), r.uniform(0.8, 1.15)), T=30, off=r.random())
    for y in (-9, 9): mould(B, [(-1.5, -7.1), (-0.5, -6.7), (-0.55, -5.95), (0.55, -5.95), (0.5, -6.7), (1.5, -7.1)], (-800, y, 0), (800, y, 0), (0, 1, 0), g, (0.44, 0.38, 0.36, 1), T=40); mould(B, [(-0.5, -5.93), (0.5, -5.93)], (-800, y, 0), (800, y, 0), (0, 1, 0), g, (1.0, 1.04, 1.1, 1), T=400)
    block5(B, (0, 0, -3.5), (400, 40, 3), g, (0.15, 0.15, 0.17, 1), T=60, drop="+z")
    for x in (-150, 150):
        block5(B, (x, 0, -5.4), (30, 30, 2.4), g, (0.12, 0.12, 0.14, 1), T=60, drop="+z"); [lathe(B, [(4.2, 0), (4.0, 1.0), (1.2, 0.9), (0, 1.6)], 9, g, (0.30, 0.28, 0.28, 1), frame((x + q, -13.4, -6.2), (0, -1, 0)), caps=(False, False)) for q in (-9, 9)]
    for k in range(5):                                                    # stones by the line, a few far out
        x, y = -340 + 170 * k + r.uniform(-40, 40), r.choice((-1, 1)) * r.uniform(48, 220); rock_mass(B, (x, y, -16.4), (r.uniform(2.5, 9), r.uniform(2.5, 7)), r.uniform(2, 6), s, mul((0.86, 0.60, 0.44, 1), r.uniform(0.75, 1.1)), r, sub=1, amp=0.3, facet=False)
    for v in B.bm.verts: v.co.z = max(v.co.z, -16.0)
    B.quad([(-803.77, -2, -16), (-800, -2, -16), (-800, 2, -16), (-803.77, 2, -16)], (0.9, 0.7, 0.5, 1), s)
    bounds(B, "ground", (-803.77, -16, -800), (800, -2, 800)); B.finish("lib_rb2_ground", ao=0.0, top=0.30, rays=0.30, reach=5.0, ground=False)

STRC = [(0.92, 0.66, 0.54, 1), (0.74, 0.50, 0.44, 1), (1.04, 0.78, 0.62, 1), (0.82, 0.58, 0.50, 1)]
def mesa5(B, m, x0, w, h, y, seed, haze, col=1.0, talus=0.34, n=9, dep=0.45):
    """a mesa far off, its near side only: a talus apron, fluted cliffs in bands, a caprock with a broken rim; paler and bluer with distance"""
    r = random.Random(seed); G = []; J = n + 3; pr = ((0.0, 1.0, 0.0), (0.18, 0.80, 0.0), (talus, 0.64, 0.5), (0.56, 0.61, 1.0), (0.60, 0.73, 0.6), (0.84, 0.67, 1.0), (0.88, 0.80, 0.5), (1.0, 0.76, 0.6)); fl = [r.uniform(-1, 1) for _ in range(J + 1)]; rim = [0.0] + [r.uniform(-0.05, 0.0) for _ in range(J - 1)] + [0.0]; foot = w * 0.24
    for q, o, a in pr:
        row = []
        for j in range(J + 1): t = j / J; b = math.sin(t * math.pi) ** 0.45; e = foot * max(0, (o - 0.62) / 0.38) * (1.0 if q < 0.5 else 0.25); px = x0 - e + (w + 2 * e) * t + a * fl[j] * w * 0.012; row.append(Vector((px, y - b * (o * w * dep * 0.5) - a * fl[j] * w * 0.020, h * (q + (rim[j] if q > 0.9 else 0.012 * fl[j] * (q > 0.1))))))
        G.append(row)
    G.append([p + Vector((0, min(8.5, w * 0.2), -h * 0.02)) for p in G[-1]]); vs, _ = sheet(B, G, m, lambda i, j: mul(STRC[i % 4] if i > 1 else (0.98, 0.72, 0.56, 1), col * (0.92 + 0.10 * fl[j % J])), lambda i, j, p: (p.x / (w * 0.42), p.z / (h * 0.62)))
    for i, q in enumerate(vs):
        for v in q: k = (0.74, 0.92, 1.0, 0.86, 1.14, 0.88, 1.20, 1.18, 1.1)[i]; tint(B, v, tuple(k * (1 - haze) + haze * c for c in (1.22, 1.24, 1.34)))
    return vs
@model
def lib_rb2_far():
    B = Builder(); m = B.mat(mk2("mesa")); r = random.Random(SEED5 + 11); L = 800.0
    for k, (x, w, h, y) in enumerate(((-400, 86, 66, 0), (-296, 138, 108, 0.0), (-140, 44, 82, -1), (-72, 150, 58, 0), (96, 34, 98, -1), (146, 118, 78, 0), (290, 52, 111.6, 0), (372, 92, 52, -1))): mesa5(B, m, x, w, h, y, SEED5 + 40 + k, 0.36, dep=0.06, n=max(4, int(w / 14)))
    xs = [-L / 2 + L * i / 40 for i in range(41)]; hz = lambda i: 7 + 5 * math.sin(i / 40 * TAU * 3) + 3 * math.sin(i / 40 * TAU * 7 + 1); vs, _ = sheet(B, [[Vector((x, -5.4, 0)) for x in xs], [Vector((x, -4.6, hz(i))) for i, x in enumerate(xs)], [Vector((x, 10, 6)) for x in xs]], m, (1.05, 0.86, 0.66, 1), lambda i, j, p: (p.x / 90, p.z / 90))       # the long dunes at their foot, meeting end to end
    [tint(B, v, (1.0, 1.0, 1.02)) for v in vs[0]]; [tint(B, v, (1.16, 1.14, 1.12)) for v in vs[1]]
    bounds(B, "far", (-423.53, 0, -10), (486.7, 111.69, 0.5)); B.finish("lib_rb2_far", ao=0.0, top=0.12, bounce=0.24, rays=0.15, reach=12, ground=False)

@model
def lib_rb2_mid():
    """the middle ground: long wind-shaped dunes, red outcrops in layered beds with rubble at their feet, saguaros; both ends run on into the next strip"""
    B = Builder(); s, m = B.mat(mk5("desert")), B.mat(mk2("mesa")); r = random.Random(SEED5 + 12); L = 600.0; n = 20; xs = [-300 + L * i / n for i in range(n + 1)]; w = lambda i, a, b, c: a * math.sin(i / n * TAU * b + c)
    for y0, h, o in ((15, 15, 0.0), (-4, 6.5, 2.1)):
        z = [max(1.0, h * 0.55 + w(i, h * 0.34, 3, o) + w(i, h * 0.18, 5, o * 2.3)) for i in range(n + 1)]; vs, _ = sheet(B, [[Vector((x, y0 - 13 + w(i, 2.0, 4, o), -0.2)) for i, x in enumerate(xs)], [Vector((x, y0 - 5, z[i] * 0.62)) for i, x in enumerate(xs)], [Vector((x + w(i, 3, 6, o), y0, z[i])) for i, x in enumerate(xs)], [Vector((x, y0 + 7, z[i] * 0.3)) for i, x in enumerate(xs)]], s, (1.0, 0.90, 0.80, 1), lambda i, j, p: (p.x / 50, (p.y + p.z) / 40))
        for i, q in enumerate(vs): [tint(B, v, (k, k * 0.99, k * 0.97)) for v in q for k in ((0.86, 0.98, 1.16, 0.7)[i],)]
    for k, (x, a, h) in enumerate(((-258, 26, 22), (-150, 34, 25.2), (-96, 13, 12), (4, 22, 17), (92, 30, 23), (176, 15, 24), (262, 24, 15))):
        mesa5(B, m, x - a, a * 2, h, 2 - (k % 3) * 2, 70 + k, 0.10, dep=0.34, n=3 if a < 20 else 6, talus=0.26)
        q = -1 if k % 2 else 1; k in (1, 3, 4) and rock_mass(B, (x + q * a * r.uniform(0.9, 1.2), -11 - r.uniform(0, 3), -0.6), (r.uniform(3, 6), r.uniform(2.6, 4)), r.uniform(2.4, 5), m, STRC[(k + q) % 4], r, sub=1, amp=0.34, facet=False)
    for x, y, h in ((-206, -12, 17), (-40, -13, 21), (140, -13, 18)):
        C = (0.34, 0.44, 0.24, 1); tube(B, [(x, y, -0.5), (x + 0.2, y, h * 0.92), (x + 0.2, y, h)], [1.6, 1.6, 0.5], s, C, seg=6, caps=False)
        for q, z in ((-1, 0.42), (1, 0.56)): tube(B, [(x, y, h * z), (x + q * 3.6, y, h * z + 0.8), (x + q * 3.8, y, h * (z + 0.26)), (x + q * 3.8, y, h * (z + 0.30))], [0.9, 1.05, 0.95, 0.3], s, C, seg=5, caps=False)
    rock_mass(B, (-303, 1, -0.5), (6.2, 6), 6, m, STRC[0], r, sub=1, facet=False); rock_mass(B, (330, 2, -0.5), (15.5, 9), 9, m, STRC[1], r, sub=1, facet=False)
    for v in B.bm.verts: v.co.z = max(v.co.z, 0.0)
    bounds(B, "mid", (-309.24, 0, -17.9), (345.57, 25.21, 23.34)); B.finish("lib_rb2_mid", ao=0.16, top=0.28, reach=7.0, rays=0.55, ground=False)

@model
def lib_rb2_near():
    """beside the line: weathered poles with braced arms and glass insulators, wires hanging between them, a leaning fence, brush and stones"""
    B = Builder(); w = s = B.mat(mk5("desert")); r = random.Random(SEED5 + 13); L = 400.0
    for k in range(4):
        x = -150 + k * 100; ln = r.uniform(-0.5, 0.5); tube(B, [(x, 0, 0), (x + ln * 0.3, 0, 20), (x, 0, 44)], [1.15, 1.0, 0.8], w, (0.70, 0.52, 0.40, 1), seg=7, ulen=20, swap=True)
        for z, a in ((40.4, 7), (36.6, 5)): block5(B, (x, -1.0, z), (a * 2, 0.9, 1.2), w, (0.62, 0.46, 0.36, 1), drop="+y"); [tube(B, [(x + q * a * 0.62, -1.1, z - 0.4), (x + q * 0.5, -0.9, z - 3.4)], 0.22, w, (0.32, 0.28, 0.28, 1), seg=3, caps=False) for q in (-1, 1) if a > 6]
        for ix in (-6, -3, 3, 6): lathe(B, [(0.72, 41.1), (0.36, 43.0)], 4, s, (0.44, 0.80, 0.78, 1), T(x + ix, -1.0), caps=(False, False))
    for ix in (-6, -3, 3, 6):                                             # wires: hung pole to pole, meeting the next strip's
        P = [(x, -1.0, 42.4 - 3.8 * (1 - ((x - 50 + 1000) % 100 / 50 - 1) ** 2)) for x in range(-200, 201, 25)]; tube(B, [(p[0], p[1] + ix * 0.12, p[2]) for p in P], 0.13, w, (0.10, 0.09, 0.09, 1), seg=3, caps=False)
    for k in range(11): x = -190 + k * 38 + r.uniform(-3, 3); t = r.uniform(-0.9, 0.9); tube(B, [(x, -10, -0.3), (x + t, -10, 8.0)], [0.62, 0.5], w, (0.74, 0.60, 0.48, 1), seg=5, ulen=16, swap=True)
    for z in (3.4, 6.6): tube(B, [(-200 + 50 * i, -10.4, z - 0.4 * (i % 2)) for i in range(9)], 0.10, w, (0.24, 0.20, 0.18, 1), seg=3, caps=False)
    for k in range(10):
        x, y = -180 + 40 * k + r.uniform(-12, 12), r.uniform(-11, 11); C = r.choice(((0.50, 0.52, 0.28, 1), (0.42, 0.46, 0.26, 1), (0.70, 0.58, 0.34, 1), (0.56, 0.56, 0.36, 1))); h = r.uniform(3.4, 7.0)
        for q in range(5):                                                # a brush: thin bent blades fanning from one root, pale at the tips
            a = q * 2.4+ r.uniform(-0.3, 0.3); e = r.uniform(0.35, 0.95); b = Vector((math.cos(a) * h * 0.55 * e, math.sin(a) * h * 0.42 * e, h * (1.25 - 0.55 * e))); n = Vector((-math.sin(a), math.cos(a), 0)) * h * 0.075; o = Vector((x, y, -0.2)); md = o + b * 0.55 + Vector((0, 0, h * 0.10)); vs = [B.bm.verts.new(p) for p in (o - n * 0.6, o + n * 0.6, md + n, md - n, o + b)]
            for ix in ((0, 1, 2, 3), (3, 2, 4)): f = B.bm.faces.new([vs[i] for i in ix]); f.material_index = s; B.facecol[f] = C; f.smooth = True
            [tint(B, v, (z,) * 3) for v, z in zip(vs, (0.5, 0.5, 1.0, 1.0, 1.4))]
    for k in range(2): x = -150 + 200 * k + r.uniform(8, 40); rock_mass(B, (x, r.uniform(-11, 10), -0.5), (r.uniform(1.2, 3.8), r.uniform(1.2, 3)), r.uniform(1, 2.8), s, mul((0.84, 0.60, 0.46, 1), r.uniform(0.75, 1.1)), r, sub=1, amp=0.3, facet=False)
    for v in B.bm.verts: v.co.z = max(v.co.z, 0.0)
    bounds(B, "near", (-201.13, 0, -12.59), (200, 44, 14.35)); B.finish("lib_rb2_near", ao=0.16, top=0.25, reach=4.0, rays=0.45, ground=False)

# ---- the coast, the highland ---------------------------------------------------------------------------------------------------------------
def tex_coast5(name, seed):
    """sea-worn sandstone: thin pale beds, wavy, a few hard lines, honeycomb pits, rust runs"""
    n = TEXN; yy, xx = np.mgrid[0:n, 0:n] / n; w = fbm(n, seed, 2, 4) - 0.5; m = fbm(n, seed + 1, 4, 4); f = fbm(n, seed + 2, 14, 3); q = yy * 9 + 0.55 * w + 0.05 * np.sin(xx * TAU * 2); b = np.floor(q) % 9; t = q % 1; rs = np.random.RandomState(seed).rand(9); k = 0.80 + 0.16 * (rs[b.astype(int)] - 0.5) + 0.20 * (m - 0.5) + 0.10 * (f - 0.5)
    k = np.where(t < 0.10, k * 0.62, k); k = np.where((t >= 0.10) & (t < 0.20), k * 1.12, k); rgb = _col((1.0, 0.87, 0.69)) * k[:, :, None]; rgb = np.where((rs[b.astype(int)] > 0.72)[:, :, None], rgb * _col((1.0, 0.88, 0.78)), rgb); p = (fbm(n, seed + 5, 18, 2) > 0.66) & (fbm(n, seed + 6, 3, 3) > 0.48); rgb[p] *= 0.60
    s = np.clip((fbm(n, seed + 8, 3, 4, (4, 1)) - 0.60) * 4, 0, 1)[:, :, None] * 0.35; return _img(name, np.clip(rgb * (1 - s) + _col((0.60, 0.34, 0.20)) * s, 0, 1))
def tex_dune5(name, seed):
    """clean dune sand: wind ripples that fork and fade, soft light and shade, a sparkle of grains"""
    n = TEXN; yy, xx = np.mgrid[0:n, 0:n] / n; w = fbm(n, seed, 2, 4) - 0.5; m = fbm(n, seed + 3, 3, 4); amp = 0.35 + np.clip((fbm(n, seed + 7, 2, 3) - 0.40) * 3, 0, 1); g = np.random.RandomState(seed).rand(n, n); s = np.sin((yy * 12 + 1.5 * w + xx) * TAU)
    k = 0.86 + 0.085 * amp * np.where(s > 0, np.abs(s) ** 0.6, -np.abs(s)) + 0.12 * (m - 0.5) + 0.05 * (g - 0.5); return _img(name, np.clip(_col((1.0, 0.81, 0.54)) * k[:, :, None], 0, 1))
def blades(B, p, h, mi, col, seed, n=6, w=0.10, lean=0.6):
    """a tuft of grass: bent blades from one root, dark at the foot and pale at the tips"""
    r = random.Random(seed)
    for q in range(n):
        a = q * 2.4 + r.uniform(-0.3, 0.3); e = r.uniform(0.35, 1.0) * lean; o = V3(p); b = Vector((math.cos(a) * h * e, math.sin(a) * h * e, h * (1.15 - 0.45 * e))); t = Vector((-math.sin(a), math.cos(a), 0)) * h * w; md = o + b * 0.55 + Vector((0, 0, h * 0.10)); vs = [B.bm.verts.new(x) for x in (o - t * 0.7, o + t * 0.7, md + t, md - t, o + b)]
        for ix in ((0, 1, 2, 3), (3, 2, 4)): f = B.bm.faces.new([vs[i] for i in ix]); f.material_index = mi; B.facecol[f] = mul(col, 1.7); f.smooth = True; [setattr(l[B.uv], "uv", (0.5 + 0.004 * (l.vert.co.x + 0.6 * l.vert.co.y), 0.5 + 0.004 * l.vert.co.z)) for l in f.loops]      # (a small patch of the picture; never one point: the next-gen light drops a face whose picture has no size)
        [tint(B, v, (z,) * 3) for v, z in zip(vs, (0.55, 0.55, 1.0, 1.0, 1.4))]
_fit0, EXTRA = fit, [None]
def fit(B, lo, hi):
    if EXTRA[0]: EXTRA[0](B); EXTRA[0] = None
    _fit0(B, lo, hi)

@model
def lib_coast_cliff():
    TEX["coast5"] = material("cpm5_mat_coast", tex_coast5("cpm5_stone_coast", SEED5 + 20))
    def extra(B):                                                         # marram grass on the crest and hanging over its lip, wet rock at the sea's edge
        r = random.Random(SEED5 + 21); B.bm.normal_update()
        for f in B.bm.faces:                                              # the beds lie level across every step and gully; ledges take the picture from above
            n = f.normal
            for l in f.loops: c = l.vert.co; l[B.uv].uv = (c.x / 24, c.y / 24) if abs(n.z) > 0.72 else ((c.y if abs(n.x) > 0.8 else c.x) / 26, c.z / 23)
        for k in range(6 if FAR[0] else 11): x = -47 + 94 * (k + r.random() * 0.8) / (6 if FAR[0] else 11); blades(B, (x, r.uniform(1.0, 9.0), 62.8), r.uniform(4.0, 7.5), 0, (0.62, 0.70, 0.34, 1) if k % 3 else (0.86, 0.76, 0.42, 1), k, n=4, w=0.12)
        for v in B.bm.verts:
            if v.co.z < 7: k = max(0.0, 1 - v.co.z / 7.0) * 0.45; t = getattr(B, "vtint", {}).get(v, (1, 1, 1)); tint(B, v, (t[0] * (1 - k), t[1] * (1 - 0.8 * k), t[2] * (1 - 0.7 * k)))
    EXTRA[0] = extra; cliff("lib_coast_cliff", "coast5", (-60, 0, -30), (60, 57.72, 11.8), SEED5 + 22, [0, 6, 17, 22, 36, 41, 54, 63.2], (0.80, 0.82, 0.50, 1), 9.0, 17.0, 4.2, 0.9, [(1.10, 1.03, 0.92, 1), (1.24, 1.18, 1.04, 1), (0.92, 0.85, 0.76, 1), (1.18, 1.10, 0.96, 1)])

@model
def lib_dune_skirt():
    """the coast's dunes: a sharp wind-cut crest line over a long slope, a second ridge behind, slip faces in shade, marram grass, a few stones"""
    TEX["dune5"] = material("cpm5_mat_dune", tex_dune5("cpm5_sand_dune", SEED5 + 23)); B = Builder(); s = B.mat(TEX["dune5"]); nx, ny = (10, 8) if FAR[0] else (20, 14); r = random.Random(SEED5 + 24)
    def h(x, y):
        y = max(0.0, y); t = y / 120.0; base = 13.4 * t ** 1.4 + 3.4 * noise.noise(Vector((x * 0.03, y * 0.04, 3))) * t; o = 0.0; e = min(1, (100 - abs(x)) / 26.0)
        for c, a, w, p in ((46, 4.6, 0.030, 0.7), (92, 5.2, 0.024, 2.2)):   # each ridge: a gentle back toward the player, a steep drop beyond
            d = y - (c + 9 * math.sin(x * w + p) + 4 * math.sin(x * w * 2.3 + p)); o += a * e * (0.6 + 0.4 * math.sin(x * w * 1.3 + p)) * (math.exp(-(d / 24) ** 2) if d < 0 else math.exp(-(d / 9) ** 2))
        return base + o - 0.5 * (1 - min(1, y / 20))
    ys = [120 * (j / ny) ** 0.95 for j in range(ny + 1)]; vs, _ = sheet(B, [[Vector((-100 + 200 * i / nx, y, h(-100 + 200 * i / nx, y))) for i in range(nx + 1)] for y in ys], s, (1, 1, 1, 1), lambda i, j, p: ((p.x + 5 * math.sin(p.y * 0.07)) / 23, (p.y + 5 * math.sin(p.x * 0.06)) / 23))
    for q in vs:
        for v in q: x, y = v.co.x, v.co.y; g = h(x, y + 3) - h(x, y - 3); k = 1.06 + 0.055 * max(-6, min(3.0, g)) + 0.18 * noise.noise(Vector((x * 0.02, y * 0.03, 8))); tint(B, v, (k * 1.03, k * 0.99, k * (0.93 + 0.02 * max(0, -g))))
    for k in range(7 if FAR[0] else 24): x, y = r.uniform(-94, 94), r.choice((38, 44, 86, 92)) + r.uniform(-9, 9); blades(B, (x, y, h(x, y) - 0.2), r.uniform(3.2, 6.4), s, (0.62, 0.66, 0.36, 1) if k % 3 else (0.90, 0.78, 0.46, 1), k, n=5, w=0.10)
    for k in range(4): x, y = r.uniform(-90, 90), r.uniform(14, 100); rock_mass(B, (x, y, h(x, y) - 0.6), (r.uniform(1.6, 3.6), r.uniform(1.4, 2.8)), r.uniform(1.2, 2.6), s, (0.78, 0.66, 0.54, 1), r, sub=1, amp=0.3, facet=False)
    fit(B, (-100, -0.5, -120), (100, 18.47, 0)); B.finish("lib_dune_skirt", ao=0.0, top=0.32, rays=0.35, reach=8, ground=False)

@model
def lib_crag_spur():
    B = Builder(); m = B.mat(mk2("crag")); r = random.Random(SEED5 + 26); far = FAR[0]; C = [(0.92, 0.93, 0.96, 1), (1.10, 1.09, 1.06, 1), (0.80, 0.82, 0.86, 1), (1.0, 1.0, 0.98, 1)]
    beds(B, m, [0, 9, 13, 24, 28, 40, 45, 56, 61, 69.6], lambda z: (-0.6 + 2.4 * math.sin(z * 0.05), 0.6 - 1.6 * math.sin(z * 0.05), 21.5 - 9.0 * (z / 70) ** 0.9, 19.5 - 8.0 * (z / 70) ** 0.9, 2.5), 14 if far else 24, 31, C, (0.62, 0.84, 0.42, 1), blk=3, hard=0.05, jut=0.13, gul=((4.5, 0.16, 0.24), (5.8, 0.10, 0.18), (3.5, 0.10, 0.18), (1.4, 0.2, 0.18)), zj=2.6)
    for k, (x, y, q) in enumerate(((-18, -13, 4.6), (-10, -17, 2.6), (15, -13, 4.2), (6, -18, 2.0), (4, 2, 2.6))): chunk(B, (x, y, 69.0 if k > 3 else -0.4), q, m, C[k % 4], r)
    if not far: [blades(B, (math.cos(a) * 9.5, math.sin(a) * 8.6, 69.0), r.uniform(2.6, 4.6), m, (0.66, 0.86, 0.40, 1), k, n=5, w=0.12) for k, a in enumerate([k * 0.9 for k in range(7)])]
    fit(B, (-25.65, 0, -24.45), (23.44, 70.95, 22.83)); B.finish("lib_crag_spur", ao=0.30, reach=8.0, rays=0.75)

def runpillar(name, H, seed, lo, hi):
    """a course's running pillar: stacked weathered drums, soft beds eaten back, a cut capstone with a level top (r 12), the ochre ring and arrows of the course, rubble"""
    B = Builder(); m = B.mat(matc("sandst")); r = random.Random(seed); far = FAR[0]; N = 14 if far else (22 if H < 50 else 18); n = max(2, round(H / 9.0)); P, K = [], []
    for k in range(n):
        z0, z1 = (H - 3.4) * k / n, (H - 3.4) * (k + 1) / n; q = 12.8 - 0.9 * z0 / H; P += [(q - 1.0, z0), (q + 0.10, z0 + 0.8), (q + 0.05, (z0 + z1) / 2), (q - 0.05, z1 - 0.8), (q - 1.1, z1 - 0.1)]; K += [0.56, 1.0, 0.96, 1.08, 0.72]
    P += [(11.0, H - 3.3), (12.0, H - 2.8), (12.0, H - 0.5), (11.6, H), (0.02, H)]; K += [0.60, 0.98, 1.05, 1.16, 1.04]; ph = [r.uniform(0, TAU) for _ in P]
    def rf(k, i): return 1.0 if i >= len(P) - 4 else 0.945 + 0.030 * math.sin(k * TAU / N * 3 + ph[i // 5]) + 0.022 * math.sin(k * TAU / N * 7 + ph[i // 5] * 2) + 0.012 * math.sin(k * 2.4 + i)
    fs, rg = lathe(B, P, N, m, (1.0, 0.95, 0.88, 1), rf=rf, caps=(False, False), tile=24.0)
    for i, f in enumerate(fs):
        if i // N == len(P) - 4: B.facecol[f] = (0.96, 0.52, 0.16, 1)          # the painted ring
        elif i // N < len(P) - 5: q = 0.90 + 0.20 * ((i // N // 5 * 7 + (i % N) // 5 * 3) % 5) / 4; B.facecol[f] = (q, q * 0.95, q * 0.87, 1)
    for i, k in enumerate(K): [tint(B, v, (k * (1 + 0.06 * math.sin(j * 1.9 + i)),) * 3) for j, v in enumerate(rg[i])]
    if not far:
        for k in range(4):                                                 # an arrow of paint on each side, worn at its ends
            a = k * TAU / 4 + 0.4; at = lambda u, z: (math.cos(a + u / 12.6) * 12.55, math.sin(a + u / 12.6) * 12.55, z)
            for s in (-1, 1): z = H - 7.4; B.quad([at(0, z + 1.6), at(s * 2.6, z - 0.4), at(s * 2.6, z - 1.7), at(0, z + 0.3)][::-s], (1.2, 0.62, 0.20, 1), m)
    for ax, sg, e in ((0, -1, -lo[0]), (0, 1, hi[0]), (1, 1, -lo[2]), (1, -1, hi[2])):      # fallen stones at its foot, the outermost of each side where the older file's was
        for k in range(1 if far else 2):
            q = min(11.9, e - 2.9) if k else e - 1.8; o = r.uniform(-5, 5); fs = chunk(B, (sg * q, o, 0.0) if ax == 0 else (o, sg * q, 0.0), r.uniform(1.5, 2.1), m, (0.9, 0.82, 0.72, 1), r); vs = {v for f in fs for v in f.verts}
            if not k: d = sg * e - (max if sg > 0 else min)(v.co[ax] for v in vs); [setattr(v.co, "xy"[ax], v.co[ax] + d) for v in vs]
    for v in B.bm.verts: v.co.z = max(0.0, v.co.z)
    bounds(B, name, lo, hi); B.finish(name, ao=0.26, top=0.30, reach=5.0, rays=0.6)
@model
def lib_j1_pillar_18(): runpillar("lib_j1_pillar_18", 18.0, SEED5 + 30, (-12.79, 0, -16.45), (14.2, 18, 17.89))
@model
def lib_j1_pillar_36(): runpillar("lib_j1_pillar_36", 36.0, SEED5 + 31, (-17.56, 0, -13.89), (17.29, 36, 18.44))
@model
def lib_j1_pillar_54(): runpillar("lib_j1_pillar_54", 54.0, SEED5 + 32, (-16.18, 0, -17.29), (12.89, 54, 17.17))

# ---- the mine and the rift -----------------------------------------------------------------------------------------------------------------
BARK5, WC5, WD5 = (1.42, 1.18, 0.96, 1), (1.40, 1.24, 1.0, 1), (0.98, 0.82, 0.66, 1)
def soft5(B, c, r, m, col, rnd): return rock_mass(B, c, (r * rnd.uniform(0.9, 1.35), r * rnd.uniform(0.75, 1.1)), r * rnd.uniform(0.6, 0.95), m, mul(col, rnd.uniform(0.82, 1.1)), rnd, sub=1, amp=0.40, facet=False)
chunk = soft5; BARK, WOODC, WOODD = BARK5, WC5, WD5                      # from here on: stones on a third of the corners, timber a little paler
def log5(B, p, q, rad, mb, mw, r, seg=8, n=3, col=BARK5):
    """a rough log: a little crooked, its sawn ends pale"""
    p, q = V3(p), V3(q); n = 2 if FAR[0] else n; pts = [p.lerp(q, k / n) + Vector((r.uniform(-.3, .3), r.uniform(-.3, .3), r.uniform(-.2, .2))) * (0 < k < n) for k in range(n + 1)]; tube(B, pts, [rad * r.uniform(0.92, 1.08) for _ in pts], mb, col, seg=seg, ulen=16, swap=True, caps=False); d = (q - p).normalized()
    for c, e in ((p, -d), (q, d)): face_disc(B, c + e * 0.06, rad * 0.98, mw, (1.5, 1.24, 0.96, 1), seg, e)
@model
def lib_shoring_frame_lg3():
    """a mine shoring set: barked posts on stone feet, iron bands, a double cap log on corbels with driven wedges, knee braces, a lantern on its hook, rubble held back"""
    B = Builder(); mb, mw, m = B.mat(mat_of("bark")), B.mat(mat_of("wood")), B.mat(matc("steel")); r = random.Random(SEED5 + 34); far = FAR[0]; PX, H = 36.6, 42.0; ST = (0.66, 0.60, 0.56, 1)
    for s in (-1, 1):
        x = s * PX; chunk(B, (x, 0.4, -0.6), 3.9, mb, ST, r); log5(B, (x + s * 0.8, 0, 1.4), (x, 0, H), 2.4, mb, mw, r, seg=9)
        for z in (9.0, 24.0, H - 4.0): lathe(B, [(2.55, -0.5), (2.78, -0.3), (2.78, 0.3), (2.55, 0.5)], 9, m, IRON, T(x + s * 0.8 * (1 - z / H), 0, z), caps=(False, False))
        slab(B, (x - s * 1.6, 0, H + 0.9), (7.6, 5.0, 1.8), mw, WOODC, bev=0.3, segs=1, jit=0.1, rnd=r); slab(B, (x - s * 3.4, -0.4, 1.6), (1.6, 3.4, 2.6), mw, WOODD, bev=0.2, segs=1, rot=0.12 * s)
        tube(B, [(x - s * 0.8, -0.3, 28.0), (x - s * 11.5, -0.3, H + 1.6)], 1.25, mb, BARK, seg=6, ulen=16, swap=True, caps=False)
        for k in range(2 if far else 4): chunk(B, (s * (PX + 5.5 + r.uniform(0, 4)), r.uniform(-1.5, 2.6), k * 1.2 - 0.6), r.uniform(1.6, 3.0), mb, mul(ST, r.uniform(0.8, 1.15)), r)
    log5(B, (-41, 0.2, H + 3.7), (41, 0.2, H + 3.7), 2.1, mb, mw, r, seg=9, n=4); log5(B, (-39, -0.8, H - 8.6), (39, -0.8, H - 9.2), 1.3, mb, mw, r, seg=6, n=3)
    for k in range(5): x = -27 + k * 13.5 + r.uniform(-2, 2); slab(B, (x, 0.2, H + 6.05), (3.4, 4.4, 1.5), mw, (WOODC, WOODD)[k % 2], bev=0.15, segs=1, rot=r.uniform(-0.18, 0.18), jit=0.15, rnd=r)
    for k in range(4): x0 = -33 + k * 17; q = r.uniform(-0.25, 0.25); board(B, [(x0, -2.35, H + 5.6 + q), (x0 + 15.6, -2.35, H + 5.6 - q), (x0 + 15.6, 2.8, H + 5.7 - q), (x0, 2.8, H + 5.7 + q)], mw, (WOODD, WOODC)[k % 2], off=(k * 0.3, k * 0.2)); board(B, [(x0, -2.35, H + 5.0 + q), (x0 + 15.6, -2.35, H + 5.0 - q), (x0 + 15.6, -2.35, H + 5.6 - q), (x0, -2.35, H + 5.6 + q)], mw, WOODC)
    log5(B, (-35, 1.5, 0.9), (35, 1.5, 0.9), 1.0, mb, mw, r, seg=6)
    lx = -15.0; tube(B, [(lx, -2.0, H - 7.4), (lx, -2.6, H - 8.0), (lx, -2.7, H - 10.6), (lx, -2.4, H - 11.6)], 0.24, m, IRON_LT, seg=4, caps=False); lathe(B, [(0.4, H - 11.6), (1.7, H - 12.4), (1.8, H - 12.8), (1.2, H - 12.9)], 8, m, IRON_DK, T(lx, -2.6), caps=(False, False)); lathe(B, [(1.15, H - 16.0), (1.4, H - 15.0), (1.4, H - 13.8), (1.1, H - 12.9)], 8, m, (2.2, 1.6, 0.8, 1), T(lx, -2.6), caps=(False, False)); lathe(B, [(1.5, H - 16.9), (1.6, H - 16.2), (1.2, H - 15.9)], 8, m, IRON_DK, T(lx, -2.6), caps=(True, False))
    if not far:
        for a in range(4): q = a * TAU / 4 + 0.78; tube(B, [(lx + math.cos(q) * 1.5, -2.6 + math.sin(q) * 1.5, z) for z in (H - 16.1, H - 12.7)], 0.14, m, IRON_DK, seg=3, caps=False)
        for s in (-1, 1): tubes(B, [(s * (PX - 0.6), -2.2, H - 3.0), (s * (PX - 0.8), -2.9, H - 2.0), (s * (PX - 2.0), -2.8, H + 3.6), (s * (PX - 2.4), -2.0, H + 4.4)], 0.28, m, IRON_DK, seg=4)
    fit(B, (-48.07, -0.05, -4.97), (48.64, 48.9, 3.74)); B.finish("lib_shoring_frame_lg3", ao=0.30, reach=5.0, rays=0.62)

@model
def lib_shoring_boards_lg3():
    """the workings boarded off: split planks with gaps and broken ends over the set, two crossed poles, a ranger's painted warning, dust drifted at the foot"""
    B = Builder(); mw, m = B.mat(mat_of("wood")), B.mat(matc("steel")); r = random.Random(SEED5 + 35); z = 1.6
    board(B, [(-34, -1.5, 0.6), (34, -1.5, 0.6), (34, -1.5, 36.6), (-34, -1.5, 36.6)], mw, (0.12, 0.10, 0.09, 1))
    for k in range(8):                                                    # each plank: a front with a jagged end or two, a lit top edge, a dark lower one
        h = (4.5, 3.8, 4.7, 4.0, 4.4, 3.7, 4.3, 3.9)[k]; a, b = -36.5 - r.uniform(0, 2.4), 36.5 + r.uniform(0, 2.0); t = r.uniform(-0.55, 0.55); y = -2.9 - r.uniform(0, 0.5); c = mul((WOODC, WOODD, mul(WOODC, 0.82), mul(WOODD, 1.3))[k % 4], r.uniform(0.9, 1.1)); o = (r.random(), k * 0.27); n = 6; X = [a + (b - a) * i / n for i in range(n + 1)]
        jl, jr = [r.uniform(-1.6, 0.6) for _ in range(3)], [r.uniform(-0.6, 1.6) for _ in range(3)]; row = lambda q, dy: [Vector((x + (jl[int(q * 2)] if i == 0 else jr[int(q * 2)] if i == n else 0), y + dy + 0.12 * math.sin(i * 1.7 + k), z + h * q + t * (i / n * 2 - 1))) for i, x in enumerate(X)]
        vs, _ = sheet(B, [row(0.0, 0.5), row(0.0, 0.0), row(0.5, -0.06), row(1.0, 0.0), row(1.0, 0.6)], mw, c, lambda i, j, p: (p.x / 24 + o[0], (0, 0.02, 0.10, 0.20, 0.22)[i] + o[1]))
        for i, q in enumerate(vs): [tint(B, v, ((0.40,) * 3, (0.70,) * 3, (1.0,) * 3, (1.14,) * 3, (0.8,) * 3)[i]) for v in q]
        for s in (-1, 1): [riv(B, (s * 35.0, y - 0.05, z + h * q + t * s), (0, -1, 0), m, 0.5, IRON_LT) for q in (0.28, 0.72)]
        z += h + r.uniform(0.15, 0.7)
    for a, b in (((-34, -4.4, 3.2), (34, -4.2, 35.6)), ((34, -5.1, 3.2), (-34, -4.9, 35.6))): log5(B, a, b, 1.25, mw, mw, r, seg=7, n=4, col=WOODD)
    tube(B, [(-1.6, -4.0, 18.0), (0, -6.4, 19.6), (1.7, -6.3, 20.4), (1.2, -4.0, 21.8)], 0.42, mw, ROPEC, seg=5, caps=False)       # the lashing where they cross
    q = [(-7.4, -6.5, 21.2), (7.2, -6.5, 21.8), (7.0, -6.3, 29.4), (-7.2, -6.3, 28.6)]; rpanel(B, q, 0.4, 0.3, mw, (1.5, 1.36, 1.04, 1), edge=(0.6, 1.05)); S = sub(q, 0.06, 0.94, 0.08, 0.92); pt = lambda u, v: V3(S[0]).lerp(V3(S[1]), u).lerp(V3(S[3]).lerp(V3(S[2]), u), v) + Vector((0, -0.46, 0)); RD = (0.80, 0.16, 0.10, 1)
    def bar5(a, b, w): a, b = pt(*a), pt(*b); d = (b - a).normalized(); n = Vector((-d.z, 0, d.x)) * w; f = [a - n, b - n, b + n, a + n]; B.quad([tuple(p) for p in f], RD, m)
    bar5((0.5, 0.94), (0.22, 0.10), 0.34); bar5((0.22, 0.10), (0.78, 0.10), 0.34); bar5((0.78, 0.10), (0.5, 0.94), 0.34); bar5((0.5, 0.40), (0.5, 0.68), 0.40); bar5((0.5, 0.22), (0.5, 0.29), 0.40)        # a warning triangle, by hand
    for k in range(8): x = -31 + k * 8.8 + r.uniform(-2, 2); chunk(B, (x, -5.6 + r.uniform(-0.8, 1.2), -0.2), r.uniform(1.0, 2.2), m, mul((0.60, 0.52, 0.46, 1), r.uniform(0.8, 1.2)), r)
    fit(B, (-39.21, 0.1, 1.3), (38.77, 38.77, 8.18)); B.finish("lib_shoring_boards_lg3", ao=0.24, reach=4.0, rays=0.6)

VIO = (0.74, 0.62, 1.0, 1)
def quartz5(B, m, base, d, L, r, col, seg=6, a0=0.3, sharp=0.76):
    """a violet quartz: a stout prism of broad and narrow faces, deep colour at the root, a frosted belt, a clear many-sided point"""
    rf = lambda k, i: 1.0 if k % 2 else 0.90; fs, rg = lathe(B, [(r * 0.80, 0), (r, L * 0.16), (r * 0.97, L * 0.44), (r * 0.90, L * sharp), (r * 0.40, L * 0.93), (r * 0.03, L)], seg, m, col, frame(base, d), rf=rf, smooth=False, caps=(False, False), a0=a0, tile=max(8.0, r * 2.6))
    for i, f in enumerate(fs): q = 0.72 + 0.14 * ((i * 5 + i // seg * 2) % 6); B.facecol[f] = (col[0] * q, col[1] * q * (0.94 + 0.04 * (i % 3)), min(1.6, col[2] * (0.4 + 0.6 * q)), 1)
    for i, k in enumerate(((0.32, 0.24, 0.42), (0.62, 0.52, 0.76), (0.92, 0.84, 1.0), (1.18, 1.14, 1.12), (1.5, 1.5, 1.3), (1.7, 1.8, 1.4))): [tint(B, v, k) for v in rg[i]]
def shardring(B, m, r, n, q, h, sy=0.9):
    for k in range(n): a = k * TAU / n + r.uniform(-0.2, 0.2); spike(B, (math.cos(a) * q, math.sin(a) * q * sy, 0.2), (math.cos(a) * 0.9, math.sin(a) * 0.9, 1), h * r.uniform(0.6, 1.1), h * 0.17, m, mul(VIO, r.uniform(0.85, 1.1)), seg=4)
@model
def lib_crystal_spine():
    B = Builder(); m = B.mat(mk4("crys")); r = random.Random(SEED5 + 36); far = FAR[0]; RK = (0.42, 0.38, 0.46, 1)
    quartz5(B, m, (0, 0, -2), (0.12, 0.08, 1), 58, 7.4, VIO); quartz5(B, m, (5.4, -3.2, -1), (0.60, -0.22, 1), 27, 3.8, mul(VIO, 0.92)); quartz5(B, m, (-5.8, 2.0, -1), (-0.48, 0.28, 1), 23, 3.4, mul(VIO, 1.06)); quartz5(B, m, (2, 6, -1), (0.2, 0.7, 1), 15, 2.6, VIO); quartz5(B, m, (-4.6, -5.0, -1), (-0.34, -0.42, 1), 17, 2.5, mul(VIO, 0.88)); quartz5(B, m, (4.6, 2.8, 0), (0.30, 0.16, 1), 32, 3.0, mul(VIO, 1.1))
    if not far: shardring(B, m, r, 9, 8.6, 5.2)
    for k in range(5 if far else 8): a = k * TAU / (5 if far else 8) + 0.4; chunk(B, (math.cos(a) * 9.4, math.sin(a) * 8.2, -0.8), r.uniform(2.6, 4.4), m, mul(RK, r.uniform(0.8, 1.2)), r)
    fit(B, (-15.81, -2.9, -13.93), (19.66, 55.41, 10.2)); B.finish("lib_crystal_spine", ao=0.20, reach=5.0, bounce=0.16)
@model
def lib_crystal_cluster():
    B = Builder(); m = B.mat(mk4("crys")); r = random.Random(SEED5 + 37); far = FAR[0]; RK = (0.42, 0.38, 0.46, 1)
    quartz5(B, m, (0, 0, 0.6), (0.05, -0.04, 1), 22.4, 2.9, VIO)
    for k in range(7): a = k * TAU / 7 + r.uniform(-0.25, 0.25); q = r.uniform(0.40, 0.62); quartz5(B, m, (math.cos(a) * 2.8, math.sin(a) * 2.8, 0.6), (math.cos(a) * q, math.sin(a) * q, 1), r.uniform(8.5, 16.5), r.uniform(1.4, 2.3), mul(VIO, (1.1, 0.86, 1.0, 0.94)[k % 4]), seg=5)
    if not far: shardring(B, m, r, 8, 4.6, 3.0)
    for k in range(4 if far else 6): a = k * TAU / 6; chunk(B, (math.cos(a) * 5.0, math.sin(a) * 4.8, -0.5), r.uniform(1.6, 2.7), m, mul(RK, r.uniform(0.8, 1.2)), r)
    fit(B, (-9.17, -0.28, -8.68), (10.21, 23, 8.97)); B.finish("lib_crystal_cluster", ao=0.18, reach=3.0, bounce=0.16)

# ---- machines, the rail's boards -----------------------------------------------------------------------------------------------------------
@model
def lib_cr_piston():
    """the crawler's engine: a ribbed crankcase on bearers, two banks of finned cylinders, rocker covers with bolts, exhaust pipes into a collector, a toothed flywheel, belts"""
    B = Builder(); m = B.mat(mk3("hull")); s = B.mat(matc("steel")); r = random.Random(SEED5 + 38); OC, OCD = (0.98, 0.72, 0.34, 1), (0.60, 0.42, 0.20, 1); X = lambda z, x: x
    prof = [(12.6, -1.0), (15.2, 0.6), (15.2, 5.6), (13.6, 7.0), (13.6, 12.0), (15.0, 13.4), (10.6, 18.0), (4.0, 19.6)]
    for q in (-1, 1): mould(B, prof, (0, -28, 0), (0, 28, 0), (q, 0, 0), m, OCHRE if q > 0 else OCHRE, T=30, smooth=False); [rpanel(B, [(q * 13.65, y - q * 4.6, 7.4), (q * 13.65, y + q * 4.6, 7.4), (q * 13.65, y + q * 4.6, 11.6), (q * 13.65, y - q * 4.6, 11.6)], 0.9, 0.7, m, OC, T=30) for y in (-17, 0, 17)]
    board(B, [(-4, -28, 19.6), (4, -28, 19.6), (4, 28, 19.6), (-4, 28, 19.6)], m, OCHRE_DK, T=30)
    for y, d in ((-28, 1), (28, -1)): P = [(x, y, z) for x, z in prof] + [(-x, y, z) for x, z in prof[::-1]]; f = tri_fan(B, P[::d], m, OCHRE_DK, uv=30)
    for q in (-1, 1):                                                     # the banks
        ax = Vector((q * 0.50, 0, 0.866)); o = Vector((q * 7.6, 0, 15.2)); sd = Vector((0.866 * q, 0, -0.5))
        for k in range(4): y = -18 + k * 12; c = o + Vector((0, y, 0)); lathe(B, [(4.5, 0), (5.3, 2.8), (4.4, 4.4), (5.3, 6.4), (4.6, 9.4)], 8, s, (0.74, 0.76, 0.80, 1), frame(c, ax), caps=(False, False))
        h = o + ax * 9.2; mould(B, [(-5.2, 0), (-5.2, 2.6), (-3.4, 4.0), (-2.6, 5.4), (2.6, 5.4), (3.4, 4.0), (5.2, 2.6), (5.2, 0)], h + Vector((0, -25, 0)), h + Vector((0, 25, 0)), sd, m, (0.86, 0.30, 0.20, 1), up=ax, T=26, smooth=False, caps=True)
        for k in range(4): p = h + ax * 5.4 + Vector((0, -18 + k * 12, 0)); riv(B, p, ax, s, 1.2, IRON_LT)
        for k in range(4): y = -18 + k * 12; a = h + sd * 4.6 + ax * 1.0 + Vector((0, y, 0)); e = Vector((q * 16.6, y - 3, 14.4)); tube(B, [a, a + sd * 3.0 + ax * -0.6, e], [1.45, 1.6, 1.4], s, RUST_LT, seg=5, caps=False)
        tube(B, [(q * 16.6, -25, 14.0), (q * 16.6, 18, 14.0), (q * 14.6, 25, 14.6)], [1.9, 1.9, 1.7], s, RUST, seg=6)
    tube(B, [(0, -24, 20.0), (0, -20, 23.6), (0, 20, 23.6), (0, 24, 20.4)], [2.4, 2.6, 2.6, 2.0], s, (0.60, 0.64, 0.70, 1), seg=6)
    M = frame((0, 28.4, 12), (0, 1, 0)); lathe(B, [(13.6, 0), (13.6, 3.4), (10.6, 2.6), (4.8, 2.0), (4.2, 3.9), (0, 4.4)], 13, s, (0.62, 0.65, 0.70, 1), M, caps=(False, False))
    F = lambda x, z, q, col, y=-28: lathe(B, [(q, 0), (q * 0.8, 0.9), (q * 0.8, 2.0), (q, 2.9), (0.4, 3.2)], 9, s, col, frame((x, y, z), (0, -1, 0)), caps=(False, False)); F(0, 8, 5.4, IRON_LT); F(8.4, 17.0, 3.0, BR)
    P = [(-5.0, 6.2), (0.0, 2.9), (5.0, 6.0), (11.0, 16.0), (9.6, 19.6), (7.4, 19.9), (-5.0, 11.0), (-5.0, 6.2)]; C = [Vector((x, -29.45, z)) for x, z in P]; sheet(B, [[c + Vector((0, 0.7, 0)) for c in C], [c - Vector((0, 0.7, 0)) for c in C]], s, (0.12, 0.12, 0.13, 1), lambda i, j, p: (j * 0.2, i * 0.1))
    slab(B, (0, -36, 5.6), (11, 9, 9), m, OC, bev=0.8, segs=1); lathe(B, [(3.6, 10.0), (3.6, 13.6), (4.4, 14.0), (4.4, 17.0), (3.8, 17.6), (0, 18.2)], 10, s, (0.86, 0.30, 0.20, 1), T(0, -37), caps=(False, False)); tube(B, [(0, -33, 16), (0, -30, 19), (0, -27, 21)], 1.3, s, IRON, seg=6, caps=False); lathe(B, [(2.2, 0), (2.2, 1.8), (1.6, 2.4), (0, 2.4)], 8, s, IRON_LT, frame((0, -40.6, 6), (0, -1, 0)), caps=(False, False))
    for q in (-1, 1): mould(B, [(-1.6, 2.2), (1.6, 2.2), (1.6, -1.0), (-1.6, -1.0)], (q * 9, -43, 0), (q * 9, 30, 0), (1, 0, 0), s, IRON_DK, T=30, smooth=False)
    fit(B, (-18.55, -1.0, -33.1), (18.55, 31.2, 43.0)); B.finish("lib_cr_piston", ao=0.30, reach=6.0, rays=0.65)

@model
def lib_cr_pipe_run():
    """the crawler's pipes: four lines, each its own size and paint, bolted flanges, a U-bend expansion, two spoked valve wheels, three gauges, saddles on the wall rails"""
    B = Builder(); s = B.mat(matc("steel")); g = B.mat(matc("dial")); r = random.Random(SEED5 + 39); Y = (0, -1, 0)
    for z, q, c in ((8, 2.3, RUST_LT), (14, 1.6, (0.72, 0.76, 0.82, 1)), (19, 2.8, (0.90, 0.64, 0.30, 1)), (25, 1.25, (0.38, 0.62, 0.44, 1))):
        if z == 25: P = [(-30, 0, 25), (-10, 0, 25), (-6, 0, 25), (-5, -1.4, 25), (-5, -4.4, 25), (-4, -5.2, 25), (0, -5.2, 25), (1, -4.4, 25), (1, -1.4, 25), (2, 0, 25), (30, 0, 25)]
        else: P = [(-30, 0, z), (-10, 0, z), (10, 0, z), (30, 0, z)]
        fs, rg = tube(B, P, q, s, c, seg=8 if q > 2 else 6, ulen=26, caps=False)
        for ring in rg: [tint(B, v, (0.62 + 0.62 * max(0, min(1, (v.co.z - z) / q * 0.5 + 0.5)),) * 3) for v in ring]
        for x in ((-26, -13, 13, 26) if z == 19 else (-25, 10, 25)): lathe(B, [(q, -1.35), (q + 1.0, -1.2), (q + 1.0, 1.2), (q, 1.35)], 7, s, IRON_LT, frame((x, 0, z), (1, 0, 0)), caps=(False, False))      # two flanges bolted face to face
    for x in (-19, 19):
        block5(B, (x, 2.6, 16), (1.8, 1.8, 22), s, IRON_DK, T=24, drop="+y"); [mould(B, [(-0.7, 0), (-0.7, 0.35), (0.7, 0.35), (0.7, 0)], (x, 0, 0), (x, 0.01, 0), Y, s, IRON) for _ in ()]
        for z, q in ((8, 2.3), (14, 1.6), (19, 2.8), (25, 1.25)): n = 6; C = [Vector((0, -math.sin(k / n * math.pi) * (q + 0.35), math.cos(k / n * math.pi) * (q + 0.35))) for k in range(n + 1)]; C = [Vector((0, 2.0, q + 0.35))] + C + [Vector((0, 2.0, -q - 0.35))]; sheet(B, [[Vector((x + e, c.y, z + c.z)) for c in C] for e in (-0.8, 0.8)], s, IRON, lambda i, j, p: (j * 0.1, i * 0.1), flip=True)
    for x, z, c, w in ((-8, 19, (0.92, 0.24, 0.16, 1), 3.6), (7.0, 8, (0.92, 0.24, 0.16, 1), 3.1)):   # the valves: a cast body, a yoke, a spoked wheel
        q = 3.7 if z > 9 else 3.2; lathe(B, [(q * 0.8, -3.4), (q, -1.6), (q, 1.6), (q * 0.8, 3.4)], 8, s, IRON_LT, frame((x, 0, z), (1, 0, 0)), caps=(False, False)); lathe(B, [(1.9, 1.6), (2.3, 3.4), (0.7, 3.9), (0.6, 5.2)], 7, s, IRON, frame((x, 0, z), Y), caps=(False, False)); y = -5.4; P = [(x + math.cos(k * TAU / 12) * w, y, z + math.sin(k * TAU / 12) * w) for k in range(13)]; tube(B, P, 0.50, s, c, seg=4, caps=False)
        for k in range(5): a = k * TAU / 5 + 0.3; tube(B, [(x, y, z), (x + math.cos(a) * w, y, z + math.sin(a) * w)], 0.34, s, c, seg=3, caps=False)
        lathe(B, [(0.95, -0.4), (0.95, 0.5), (0.5, 0.8), (0, 0.8)], 7, s, BR, frame((x, y, z), Y), caps=(False, False))
    for x in (-22, 0, 22): lathe(B, [(0.7, 1.4), (2.4, 2.4), (2.6, 3.5), (2.1, 3.6)], 10, s, BR, frame((x, 0, 14.4), Y), caps=(False, False)); face_disc(B, (x, -3.5, 14.4), 2.15, g, (1.2, 1.18, 1.1, 1), 10, Y)
    fit(B, (-30, 5.0, -3.6), (30, 27.0, 6.4)); B.finish("lib_cr_pipe_run", ao=0.24, reach=3.5, rays=0.6, ground=False)

def tex_times5(name, seed):
    """the departures board (mapped once, 256 x 128): ORRE RAIL in cream on red, the line drawn as stops on a rule, six rows of chalked times, a lit row"""
    H, W = 128, 256; yy, xx = np.mgrid[0:H, 0:W].astype(float); m = np.tile(fbm(H, seed, 3, 4), (1, 2)); f = np.tile(fbm(H, seed + 1, 12, 3), (1, 2)); rgb = _col((0.10, 0.27, 0.21)) * (0.84 + 0.34 * m + 0.06 * (f - 0.5))[:, :, None]; pen = _penner(rgb); CR = (0.96, 0.90, 0.72); h = yy < 27; rgb[h] = (_col((0.66, 0.16, 0.12)) * (0.88 + 0.24 * m)[:, :, None])[h]
    for y in (27.5, 124): pen([(0, y), (255, y)], 1.2, (0.84, 0.64, 0.28))
    x = 62
    for ch in "ORRE RAIL":
        if ch != " ": pen([(x + a * 11, 6 + b * 14) for a, b in _STROKE[ch]], 1.7, CR)
        x += 15
    pen([(16, 40), (240, 40)], 1.3, CR); [pen([(q, 40), (q + 0.4, 40)], 4.2, CR) or pen([(q, 40), (q + 0.4, 40)], 2.2, (0.78, 0.22, 0.14)) for q in (18, 74, 128, 182, 238)]; rs = np.random.RandomState(seed)
    for k in range(6):
        y = 54 + k * 12; c = (1.0, 0.80, 0.30) if k == 0 else (0.86, 0.90, 0.82); q = 18
        for w in rs.randint(3, 8, 3): pen([(q, y + rs.uniform(-0.4, 0.4)), (q + w * 6, y)], 1.9, c, 0.55 + 0.6 * f); q += w * 6 + 9
        for d, ch in enumerate(("0640", "0815", "1030", "1305", "1620", "1945")[k]):
            u = 184 + d * 11 + (d > 1) * 6; S7 = {"a": ((0, -3.4), (5, -3.4)), "b": ((5, -3.4), (5, 0)), "c": ((5, 0), (5, 3.4)), "d": ((0, 3.4), (5, 3.4)), "e": ((0, 0), (0, 3.4)), "f": ((0, -3.4), (0, 0)), "g": ((0, 0), (5, 0))}
            for q7 in {"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd", "6": "afgedc", "8": "abcdefg", "9": "abcdfg"}[ch]: p7 = S7[q7]; pen([(u + p7[0][0], y + p7[0][1]), (u + p7[1][0], y + p7[1][1])], 0.7, c)
        pen([(208.5, y - 1.6), (208.8, y - 1.6)], 0.8, c); pen([(208.5, y + 1.6), (208.8, y + 1.6)], 0.8, c); pen([(14, y + 6), (242, y + 6)], 0.35, (0.30, 0.46, 0.38))
    return _img3(name, np.clip(rgb, 0, 1))
@model
def lib_rb1_board():
    """the station's departures board: planed posts on a stone sill, the painted board in a moulded frame, a tin roof on brackets, a lamp over it"""
    TEX["times"] = material("cpm5_mat_times", tex_times5("cpm5_paint_times", SEED5 + 41)); B = Builder(); w, s, t = B.mat(mat_of("wood")), B.mat(matc("steel")), B.mat(TEX["times"]); r = random.Random(SEED5 + 40); far = FAR[0]; TC = (0.92, 0.66, 0.46, 1); TD = (0.56, 0.38, 0.28, 1)
    slab(B, (0, 0, 0.5), (22, 4, 1.0), s, (0.80, 0.72, 0.62, 1), bev=0.22, segs=1)
    for x in (-9.2, 9.2):
        slab(B, (x, 0, 9.8), (1.5, 1.5, 18.2), w, TC, bev=0.18, segs=1); slab(B, (x, 0, 1.6), (2.3, 2.3, 1.4), s, IRON_DK, bev=0.2, segs=1); tube(B, [(x, -0.7, 16.6), (x, -1.6, 17.4), (x, -2.5, 19.0)], 0.28, s, IRON_DK, seg=4, caps=False); tube(B, [(x, 0.7, 17.4), (x, 1.6, 19.4)], 0.28, s, IRON_DK, seg=4, caps=False)
    q = [(-8.3, -0.72, 7.6), (8.3, -0.72, 7.6), (8.3, -0.72, 18.2), (-8.3, -0.72, 18.2)]; back(B, q, t, (1.5, 1.5, 1.5, 1)); board(B, [(8.6, 0.6, 7.3), (-8.6, 0.6, 7.3), (-8.6, 0.6, 18.5), (8.6, 0.6, 18.5)], w, TD)
    F = [(0.0, -0.55), (0.42, -0.45), (0.55, 0.0), (0.30, 0.35), (0.05, 0.5)]; mould(B, F, (-8.7, -0.65, 18.4), (8.7, -0.65, 18.4), (0, -1, 0), w, TC, up=(0, 0, -1), T=12); mould(B, F, (-8.7, -0.65, 7.4), (8.7, -0.65, 7.4), (0, -1, 0), w, TC, T=12)
    for x in (-1, 1): mould(B, F, (x * 8.55, -0.65, 7.2), (x * 8.55, -0.65, 18.6), (0, -1, 0), w, TC, up=(-x, 0, 0), T=12)
    n = 11 if far else 22; G = [[Vector((-11 + 22 * k / n, y, z + (0.0 if k % 2 else 0.16))) for k in range(n + 1)] for y, z in ((-3.0, 18.9), (-2.95, 19.05), (0.3, 20.42), (2.0, 19.5))]; vs, _ = sheet(B, G, s, (0.50, 0.58, 0.56, 1), lambda i, j, p: (p.x / 20, p.y / 20)); [tint(B, v, (1.12 if j % 2 == 0 else 0.74,) * 3) for g in vs for j, v in enumerate(g)]
    sheet(B, [[g.co + Vector((0, 0, -0.14)) for g in vs[i][::n]] for i in range(4)], s, (0.22, 0.20, 0.19, 1), lambda i, j, p: (p.x / 20, p.y / 20), flip=True); tube(B, [(-11, 0.3, 20.46), (11, 0.3, 20.46)], 0.14, s, IRON, seg=4, caps=False)
    for x in (-9.2, 9.2): lathe(B, [(0.35, 17.6), (0.95, 17.2), (1.0, 16.9)], 8, s, IRON_DK, T(x, -1.75), caps=(False, False)); lathe(B, [(0.55, 15.3), (0.85, 16.0), (0.80, 16.9)], 8, s, LAMP, T(x, -1.75), caps=(True, False))       # a lantern on each post
    if not far: [bolt(B, (x, -1.32, z), (0, -1, 0), s, 0.2, IRON_LT) for x in (-8.55, 8.55) for z in (7.4, 12.9, 18.4)]
    fit(B, (-11, 0, -2.0), (11, 20.6, 3.0)); B.finish("lib_rb1_board", ao=0.22, reach=2.5, rays=0.55)

# ---- run -------------------------------------------------------------------------------------------------------------------------------
LOD5 = {"lib_coast_cliff": 0.62, "lib_dune_skirt": 1.0, "lib_crag_spur": 0.72, "lib_shoring_frame_lg3": 0.70, "lib_crystal_spine": 0.80, "lib_crystal_cluster": 0.80, "lib_rb1_board": 0.70, "lib_j1_pillar_36": 0.80, "lib_j1_pillar_54": 0.80, "lib_cr_piston": 0.60}
TRIM5 = {"lib_rb2_mid": 0.98, "lib_shoring_frame_lg3": 0.86, "lib_cr_pipe_run": 0.90}
SAME5 = {}
def thin(ratio):
    if ratio >= 1: return
    for o in [o for o in bpy.context.scene.objects if o.type == "MESH"]: d = o.modifiers.new("thin", "DECIMATE"); d.ratio = ratio; d.use_collapse_triangulate = True; o.modifiers.move(len(o.modifiers) - 1, 0)
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    print("  for", name); FAR[0] = False; reset(); TEX.clear(); fn(); thin(TRIM5.get(name, 1.0)); export(name + "_cpm5")
    if name in SAME5: reset(); TEX.clear(); fn(); thin(SAME5[name]); export(name + "_lod_cpm5")
    elif name in LOD5: FAR[0] = True; reset(); TEX.clear(); fn(); FAR[0] = False; thin(LOD5[name]); export(name + "_lod_cpm5")
print("DONE")
