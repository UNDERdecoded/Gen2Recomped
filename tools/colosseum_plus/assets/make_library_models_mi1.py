# COLOSSEUM+ asset library (MI1, 2026-12-30; user: "models composed of primitive objects ... look like squares put together"):
# things that stand INDOORS and machines RE-MADE - ORIGINAL models (no disc data, no game art; every shape and texture generated here, seeded).
#   workbench, transit case, fuel drums, supply cases, field generator, camp bench, train seats, vat, data bank, toppled console, conveyor, stone bench
# Same origin, footprint, height, facing, seat / table heights as the ones they stand in for (the comment at each function = the old bounds, front -Y).
#   blender.exe -b --factory-startup --python make_library_models_mi1.py -- <outdir> [name,name,...]
# The shared textures are near white: the colour itself is in the vertices (the cutscene kit reads vertex colours only).
import os, sys
_h3 = os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(_h3, "make_library_models_mv1.py"), encoding="utf-8").read().split("# ---- rolling stock")[0])
import numpy as np
SEEDMI = 9307
INK, RUBBER, ALU, CHROME = hx("#1E2126"), hx("#2B2D31"), hx("#B4BCC2"), hx("#D5DBDE")
OAK, OAKD, OAKL, PINE = hx("#A9773F"), hx("#6E4726"), hx("#C79A5E"), hx("#D2AC74")
AMBER, GREENL, VIOLET, HAZY = hx("#F0B040"), hx("#5EE08A"), hx("#9A5CE0"), hx("#E8B62C")
Z = Vector((0, 0, 1)); K = [1.0]   # K = how finely the round parts of the busier models are cut
_torus, _turned, _rbeam = torus, turned, rbeam
def cut(n): return max(5, round(n * K[0]))
def torus(B, c, R, r, seg, side, *a, **k): return _torus(B, c, R, r, cut(seg), side if K[0] == 1 else max(3, side - 1), *a, **k)
def turned(B, prof, seg, *a, **k): return _turned(B, prof, cut(seg), *a, **k)
def rbeam(B, c, s, r, col, mi, axis="x", ch=0.3, uv=0.03, n=1, sharp=0.6):
    """as before; a small chamfer (ch <= 0.1) means a secondary beam: its ends are cut square"""
    if ch > 0.1: return _rbeam(B, c, s, r, col, mi, axis, ch, uv, n, sharp)
    k = "xyz".index(axis); a, b = [i for i in range(3) if i != k]; rows = []
    for t in (-s[k] / 2, s[k] / 2):
        row = []
        for u, v in tube(s[a] / 2, s[b] / 2, max(0.02, min(r, s[a] * 0.45, s[b] * 0.45)), 0 if min(s) < 0.62 else n):
            p = [0, 0, 0]; p[k] = c[k] + t; p[a] = c[a] + u; p[b] = c[b] + v; row.append(p)
        rows.append(row)
    fs = loft(B, rows, col, mi, s=uv, sharp=sharp)
    if k: grain(B, [f for f in fs if k == 2 or abs(f.normal.z) > 0.72])
    return fs
def ball(B, c, r, col, mi, seg=6):
    r = r if hasattr(r, "__len__") else (r, r, r); turned(B, [(0.001, -1), (0.72, -0.7), (1, 0), (0.72, 0.7), (0.001, 1)], seg, col, mi, T(*c) @ Matrix.Diagonal((r[0], r[1], r[2], 1)))


# ---- helpers -----------------------------------------------------------------------------------------------------------
def fr(c, d): return T(*c) @ Z.rotation_difference(Vector(d).normalized()).to_matrix().to_4x4()    # a frame at c whose z looks along d
def mul(c, k): return (min(1, c[0] * k), min(1, c[1] * k), min(1, c[2] * k), 1)
def stack(B, rows, col, mi, n=3, s=0.03, sharp=0.6, M=ID, caps=(True, True), off=(0, 0)):
    """a solid of rounded rectangles laid on each other: rows = (half width, half depth, corner radius, z)"""
    return loft(B, [[M @ Vector((x + off[0], y + off[1], z)) for x, y in tube(w, d, min(r, w - 0.01, d - 0.01), n)] for w, d, r, z in rows], col, mi, caps, s, sharp)
def strut(B, a, b, w, t, r, col, mi, uv=0.07, ch=0.15):
    a, b = Vector(a), Vector(b); L = (b - a).length
    grab(B, lambda: rbeam(B, (0, 0, 0), (w, t, L), r, col, mi, "z", ch, uv), fr((a + b) / 2, b - a))
def knob(B, c, d, r, h, col, mi, seg=8): turned(B, [(r, 0), (r * 0.94, h * 0.7), (r * 0.7, h), (0.001, h)], seg, col, mi, fr(c, d))
def bolt(B, c, d, r, col, mi): turned(B, [(r, 0), (r * 0.62, r * 0.55), (0.001, r * 0.7)], 6, col, mi, fr(c, d))
def decal(B, c, u, v, w, h, cell, mi, col=WHITE, crop=(0, 0, 1, 1)):
    """a small picture lying on a face: u, v = its right and up as seen from outside; cell = one of the 8 pictures of tex_decals"""
    c, u, v = Vector(c), Vector(u).normalized() * w / 2, Vector(v).normalized() * h / 2
    f = B.bm.faces.new([B.bm.verts.new(c + u * a + v * b) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]); f.material_index = mi; B.facecol[f] = col
    x0, y0 = cell % 4 / 4, cell // 4 / 2; e = 0.006
    for l, (a, b) in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))):
        a, b = crop[0] + (crop[2] - crop[0]) * a, crop[1] + (crop[3] - crop[1]) * b; l[B.uv].uv = (x0 + e + (0.25 - 2 * e) * a, y0 + e * 2 + (0.5 - 4 * e) * b)
def dial(B, c, d, up, r, mi, dm, rim=CHROME):
    """a round instrument: a turned rim, a domed face with ticks and a needle"""
    c, d, up = Vector(c), Vector(d).normalized(), Vector(up); u = up.cross(d).normalized(); v = d.cross(u)
    turned(B, [(r * 1.24, 0), (r * 1.24, r * 0.34), (r * 1.08, r * 0.5), (r * 0.98, r * 0.3)], 14, rim, mi, fr(c, d)); o = c + d * r * 0.31
    vs = [B.bm.verts.new(o + u * math.cos(k / 14 * tau) * r + v * math.sin(k / 14 * tau) * r) for k in range(14)]; f = B.bm.faces.new(vs); f.material_index = dm; B.facecol[f] = WHITE
    for l in f.loops: q = l.vert.co - o; l[B.uv].uv = (0.125 + q.dot(u) / r * 0.117, 0.25 + q.dot(v) / r * 0.234)
def swept(B, pts, r, col, mi, seg=6, sub=3):
    """a smooth hose through the points (Catmull-Rom)"""
    if K[0] < 1: seg, sub = max(4, seg - 1), min(sub, 2)
    P = [Vector(p) for p in pts]; Q = []
    for i in range(len(P) - 1):
        a, b, c, d = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]
        for k in range(sub): t = k / sub; Q.append(0.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return rail(B, Q + [P[-1]], r, col, mi, seg)
def handle(B, a, b, out, r, col, mi, seg=6):
    a, b, o = Vector(a), Vector(b), Vector(out); return rail(B, [a, a + o * 0.75 + (b - a) * 0.03, a + o + (b - a) * 0.14, b + o - (b - a) * 0.14, b + o * 0.75 - (b - a) * 0.03, b], r, col, mi, seg)
def loop_pts(w, d, r, z, n=3): return [(x, y, z) for x, y in tube(w, d, r, n)]
def ring(B, pts, r, col, mi, seg=5):
    """a closed swept loop (piping, rims)"""
    P = [Vector(p) for p in pts]; n = len(P); rows = []
    ax = sum(((P[i] - P[0]).cross(P[(i + 1) % n] - P[0]) for i in range(n)), Vector()).normalized()
    for i, p in enumerate(P):
        d = (P[(i + 1) % n] - P[i - 1]).normalized(); w = d.cross(ax); rows.append([B.bm.verts.new(p + (ax * math.cos(k / seg * tau) + w * math.sin(k / seg * tau)) * r) for k in range(seg)])
    return paint(B, [B.bm.faces.new([rows[i][k], rows[(i + 1) % n][k], rows[(i + 1) % n][(k + 1) % seg], rows[i][(k + 1) % seg]]) for i in range(n) for k in range(seg)], col, mi, sharp=1.4)
def cushion(B, w, d, h, col, mi, M, pipe, buttons=()):
    """a stuffed cushion, z up: swollen sides, a soft crowned top with dimples round its buttons, piping along the seam"""
    v0 = set(B.bm.verts); nx, ny = 6, 3; r = min(w, d) * 0.16
    def make():
        stack(B, [(w / 2 - 0.35, d / 2 - 0.35, r, 0), (w / 2, d / 2, r, h * 0.3), (w / 2 - 0.02, d / 2 - 0.02, r, h * 0.62)], col, mi, 2, 0.12, 1.3, caps=(True, False))
        # the top: a grid pressed into the outline
        G = []
        for j in range(ny + 1):
            row = []
            for i in range(nx + 1):
                a, b = i / nx * 2 - 1, j / ny * 2 - 1; q = max(abs(a), abs(b)); x, y = a * (w / 2 - 0.02), b * (d / 2 - 0.02)
                if abs(a) == 1 and abs(b) == 1: x -= math.copysign(r * 0.3, x); y -= math.copysign(r * 0.3, y)
                z = h * 0.62 + h * 0.42 * (1 - abs(a) ** 3.2) ** 0.6 * (1 - abs(b) ** 3.2) ** 0.6
                for p, k in buttons: z -= h * 0.30 * math.exp(-((x - p) ** 2 + (y - k) ** 2) / (0.05 * d * d))
                row.append(B.bm.verts.new((x, y, z)))
            G.append(row)
        paint(B, [B.bm.faces.new([G[j][i], G[j][i + 1], G[j + 1][i + 1], G[j + 1][i]]) for j in range(ny) for i in range(nx)], lambda c, n: mul(col, 0.90 + 0.16 * n.z), mi, 0.12, 1.4)
        ring(B, loop_pts(w / 2, d / 2, r, h * 0.62, 1), 0.17, pipe, mi, 3)
        for p, k in buttons: turned(B, [(0.34, 0), (0.24, 0.16), (0.001, 0.2)], 5, pipe, mi, T(p, k, h * 0.76))
    grab(B, make, M)
def drift(B, cx, cy, rx, ry, h, col, mi, seed, n=16, m=5):
    """blown sand: a low heap with a soft crest and a ragged foot"""
    rows = []; top = B.bm.verts.new((cx + rx * 0.08, cy + ry * 0.05, h))
    for k in range(1, m + 1):
        t = k / m; rows.append([])
        for i in range(n):
            a = i / n * tau; e = 1 + (0.13 * noise.noise(Vector((math.cos(a) * 1.4, math.sin(a) * 1.4, seed)))) * t
            z = h * (math.cos(t * pi / 2) ** 1.25) * (1 + 0.22 * noise.noise(Vector((math.cos(a) * t * 2, math.sin(a) * t * 2, seed + 4)))) - 0.12 * (k == m)
            rows[-1].append(B.bm.verts.new((cx + math.cos(a) * rx * t * e, cy + math.sin(a) * ry * t * e, z)))
    fs = [B.bm.faces.new([top, rows[0][i], rows[0][(i + 1) % n]]) for i in range(n)]
    fs += [B.bm.faces.new([a[i], b[i], b[(i + 1) % n], a[(i + 1) % n]]) for a, b in zip(rows, rows[1:]) for i in range(n)]
    return paint(B, fs, col, mi, 0.05, 2.0)


# ---- textures ----------------------------------------------------------------------------------------------------------
def _img(name, A):
    h, w = A.shape[:2]; img = bpy.data.images.new(name, w, h, alpha=False); P = np.ones((h, w, 4), dtype=np.float32); P[:, :, :3] = np.clip(A, 0, 1); img.pixels = P.ravel().tolist(); img.pack(); return img
def _wrapnoise(w, h, f, seed):
    A = np.zeros((h, w))
    for y in range(h):
        for x in range(w):
            u, v = x / w * tau, y / h * tau; A[y, x] = noise.noise(Vector((math.cos(u) * f, math.sin(u) * f, math.cos(v) * f + seed)) + Vector((math.sin(v) * f, 0, math.sin(v) * f * 0.7)))
    return A
def tex_metal(name="mi1_metal", w=96, h=96):
    """enamelled sheet in near white: faint clouding, scuffs, a few rubbed chips"""
    a, b, c = _wrapnoise(w, h, 0.9, 11), _wrapnoise(w, h, 4, 5), _wrapnoise(w, h, 9, 31); g = 0.93 + 0.07 * a + 0.05 * b; g = np.where(c > 0.52, g * 0.93, g); A = np.stack([g, g * (1 - 0.02 * (b > 0)), g * 0.985], 2)
    rnd = random.Random(4)
    for _ in range(9):
        x, y, L = rnd.randrange(w), rnd.randrange(h), rnd.randrange(6, 20)
        for k in range(L): A[(y + k // 5) % h, (x + k) % w] *= 1.09
    return _img(name, A)
def tex_rusty(name="mi1_rusty", w=128, h=128):
    """painted drum steel in near white: rust runs down from the hoops and blooms where it was knocked"""
    a, b = _wrapnoise(w, h, 2.2, 3), _wrapnoise(w, h, 8, 9); st = np.array([[max(0, noise.noise(Vector((math.cos(x / w * tau) * 6, math.sin(x / w * tau) * 6, 2.5)))) for x in range(w)]]); fy = (np.arange(h) / h)[:, None]
    m = np.clip((a + 0.30 * b + 0.25 * st - 0.36) * 3.0, 0, 0.85); g = 0.94 + 0.06 * b + 0.04 * a - 0.12 * st; R = np.array([0.66, 0.46, 0.34]); A = np.stack([g * (1 - m) + (R[k] + 0.12 * b) * m for k in range(3)], 2); return _img(name, A)
def tex_cloth(name="mi1_cloth", w=64, h=64):
    """woven plush in near white"""
    y, x = np.mgrid[0:h, 0:w]; g = 0.92 + 0.045 * np.sin(x * tau / 4) * np.sin(y * tau / 4) + 0.10 * _wrapnoise(w, h, 1.6, 8) + 0.05 * _wrapnoise(w, h, 7, 2); return _img(name, np.stack([g] * 3, 2))
def tex_limestone(name="mi1_stone", w=96, h=96):
    """dressed limestone in near white: soft bedding, pits, a hair crack, dust"""
    a, b, c = _wrapnoise(w, h, 1.1, 21), _wrapnoise(w, h, 4, 6), _wrapnoise(w, h, 10, 14); y = (np.arange(h) / h * tau)[:, None]
    g = 0.93 + 0.05 * np.sin(y * 3 + a * 3) * 0.6 + 0.07 * a + 0.05 * b; g = np.where(c > 0.44, g * 0.92, g); g = np.where(np.abs(a + 0.25 * b - 0.05) < 0.010, g * 0.86, g); return _img(name, np.stack([g, g * 0.985, g * 0.955], 2))
def tex_decals(name="mi1_decals", s=96):
    """eight small pictures: 0 gauge, 1 text screen, 2 hazard bars, 3 lamp field / 4 cream label, 5 amber warning plate, 6 trace screen, 7 pierced plate"""
    A = np.zeros((s * 2, s * 4, 3)); y, x = np.mgrid[0:s, 0:s] / (s - 1.0); rnd = random.Random(77); v = lambda h: np.array(hx(h)[:3])
    def put(i, C): A[i // 4 * s:(i // 4 + 1) * s, i % 4 * s:(i % 4 + 1) * s] = C
    dx, dy = x - 0.5, y - 0.5; R = np.hypot(dx, dy); an = np.arctan2(dy, dx); C = np.where((R < 0.49)[..., None], v("#EFE7D0"), v("#24282C"))
    tick = (R > 0.36) & (R < 0.45) & (np.abs(((an + pi * 1.25) % (tau / 12)) - tau / 24) < 0.05) & ~((an < -0.9) & (an > -2.24)); C[tick] = v("#2A2C30"); C[(R > 0.39) & (R < 0.45) & (an > -0.7) & (an < 0.25)] = v("#C8402C")
    q = np.radians(62); t = dx * math.cos(q) + dy * math.sin(q); p = np.abs(-dx * math.sin(q) + dy * math.cos(q)); C[(t > -0.08) & (t < 0.38) & (p < 0.022 - 0.03 * np.clip(t, 0, 1) * 0.4)] = v("#B02A20"); C[R < 0.055] = v("#2A2C30"); put(0, C)
    def screen(a, b): return (v(a) + (v(b) - v(a)) * np.clip(0.9 - R * 1.7, 0, 1)[..., None]) * (0.92 + 0.08 * (np.arange(s) % 3 == 0))[:, None, None]
    C = screen("#07242A", "#125460")
    for k in range(9):
        Y = s - 12 - k * 9; X = 8
        while X < s - 14 - rnd.randrange(30):
            L = rnd.randrange(3, 13); C[Y:Y + 4, X:min(X + L, s - 6)] = v("#8CF4E4" if k else "#F6D67A"); X += L + 3
    put(1, C)
    q = ((x + y) * 3.0) % 1; C = np.where((q < 0.5)[..., None], v("#E9B52C"), v("#1F2124")); put(2, C * (0.90 + 0.12 * _wrapnoise(s, s, 6, 3)[..., None]))
    C = np.ones((s, s, 3)) * v("#191D22")
    for r in range(8):
        C[r * 12:r * 12 + 1] = v("#4A525A")
        for c in range(11):
            k = rnd.random(); col = "#61F0DC" if k < 0.42 else "#F2B23C" if k < 0.55 else "#EE5A48" if k < 0.60 else "#2C4C52"; C[r * 12 + 4:r * 12 + 9, 5 + c * 8:5 + c * 8 + 5] = v(col)
    put(3, C)
    C = np.ones((s, s, 3)) * v("#EDE6D2"); C[:3] = C[-3:] = v("#8C8674"); C[:, :3] = C[:, -3:] = v("#8C8674"); C[70:82, 10:50] = v("#3A5E8A"); C[56:61, 10:84] = C[45:50, 10:70] = v("#4C4C4C"); X = 10
    while X < 84: L = rnd.randrange(1, 5); C[12:34, X:X + L] = v("#26282A"); X += L + rnd.randrange(2, 4)
    put(4, C)
    C = np.ones((s, s, 3)) * v("#EFB02E"); tri = (y > 0.2) & (y < 0.84) & (np.abs(dx) < (0.86 - y) * 0.6); C[tri] = v("#26241E"); inn = (y > 0.27) & (y < 0.74) & (np.abs(dx) < (0.75 - y) * 0.6); C[inn] = v("#EFB02E"); C[(np.abs(dx) < 0.035) & (y > 0.40) & (y < 0.62)] = C[(np.abs(dx) < 0.035) & (y > 0.31) & (y < 0.36)] = v("#26241E"); C[:4] = C[-4:] = v("#7C5A1C"); C[:, :4] = C[:, -4:] = v("#7C5A1C"); put(5, C)
    C = screen("#06202A", "#0E4650"); C[::16] = C[:, ::16] = v("#1C5A62")
    for k in range(s):
        u = k / s; Y = int(s * (0.5 + 0.13 * math.sin(u * 19) + (0.27 * math.exp(-((u - 0.58) * 26) ** 2) - 0.17 * math.exp(-((u - 0.66) * 26) ** 2)))); C[max(0, Y - 1):Y + 2, k] = v("#9CFFE8")
    put(6, C)
    q = (np.hypot((x * 9) % 1 - 0.5, (y * 9) % 1 - 0.5) < 0.30); put(7, np.where(q[..., None], v("#14171A"), v("#C2C8CC"))); return _img(name, A)
_TX = {}
def mats(B, *ks):
    mk = {"wood": lambda: tex_grain("mi1_grain", 5), "metal": tex_metal, "rusty": tex_rusty, "cloth": tex_cloth, "stone": tex_limestone, "decal": tex_decals}
    return [B.mat(material("mi1_mat_" + k, mk[k]())) for k in ks]


# ---- the workbench -----------------------------------------------------------------------------------------------------
@model
def lib_workbench_mi1():   # x -17.37 .. 17.76, y -7.15 .. 4.10, z -0.12 .. 11.90 (table top 9.2, shelf 3.2)
    B = Builder(); wd, mt, cl = mats(B, "wood", "metal", "cloth"); rnd = random.Random(SEEDMI + 1); tones = [OAKL, PINE, hx("#BE8E54"), hx("#CFA368"), hx("#B98850")]
    y = -4.1
    for k, w in enumerate((1.75, 1.55, 1.65, 1.55, 1.7)):                                                  # the top: five planks, their ends not quite true
        e = rnd.uniform(-0.25, 0.1); rbeam(B, (e / 2, y + w / 2, 8.68), (24.2 + e, w - 0.09, 1.04), 0.16, tones[k], wd, "x", 0.12, 0.075)
        for x in (-8.7, 8.7): bolt(B, (x + rnd.uniform(-0.1, 0.1), y + w / 2, 9.2), (0, 0, 1), 0.17, IRON, mt)
        y += w
    for x in (-8.8, 8.8):                                                                                      # two trestles
        rbeam(B, (x, 0, 7.72), (1.3, 7.2, 0.95), 0.2, OAKD, wd, "y", 0.14, 0.075)
        for s in (-1, 1): strut(B, (x, s * 1.9, 7.4), (x + math.copysign(0.7, x), s * 3.35, 0.0), 1.05, 0.95, 0.22, OAKD, wd); turned(B, [(0.8, 0), (0.72, 0.35), (0.5, 0.45)], 8, IRON, mt, T(x + math.copysign(0.68, x), s * 3.3, -0.05))
        rbeam(B, (x + math.copysign(0.38, x), 0, 2.55), (0.75, 6.4, 0.85), 0.16, OAKD, wd, "y", 0.12, 0.075)
    for s in (-1, 1): strut(B, (s * 8.7, 0, 3.4), (s * 3.6, 0, 7.6), 0.75, 0.75, 0.15, OAKD, wd)
    rbeam(B, (0, 0, 7.75), (17.4, 0.9, 0.9), 0.18, OAKD, wd, "x", 0.12, 0.075)
    for k in range(3): rbeam(B, (-0.2 + rnd.uniform(-0.2, 0.2), -1.95 + k * 1.95, 3.14), (18.4, 1.75, 0.42), 0.1, tones[(k + 2) % 5], wd, "x", 0.08, 0.075)
    # on the shelf: a coil of rope, a paint tin, off-cuts
    for k in range(3): torus(B, (-4.6, -0.6, 3.65 + k * 0.52), 1.55 - 0.08 * k, 0.32, 14, 5, hx("#CDB486"), cl)
    turned(B, [(1.0, 0), (1.0, 0.1), (0.93, 0.16), (0.93, 1.75), (1.02, 1.85), (1.02, 2.0), (0.8, 1.94), (0.001, 1.94)], 12, lambda i, k: hx("#3E7C86") if k == 2 else ALU, mt, T(1.2, -0.9, 3.35))
    for k, (x, c) in enumerate(((5.0, PINE), (5.6, OAKL), (4.7, OAK))): rbeam(B, (x, -1.1 + k * 0.95, 3.65 + (k == 1) * 0.0), (4.4 - k * 0.6, 0.85, 0.6), 0.1, c, wd, "x", 0.06, 0.075)
    # the vice on the left front corner: two jaws, a guide, a screw with its bar
    rbeam(B, (-9.4, -3.35, 9.5), (2.4, 1.7, 0.6), 0.2, hx("#3E566A"), mt, "x", 0.12)
    for y, w in ((-3.4, 2.3), (-4.62, 2.3)): prism(B, [(-9.4 - w / 2, 9.35), (-9.4 + w / 2, 9.35), (-9.4 + w * 0.56, 10.2), (-9.4 + w * 0.40, 10.62), (-9.4 - w * 0.40, 10.62), (-9.4 - w * 0.56, 10.2)], y - 0.34, y + 0.34, 0.1, hx("#4C6A80"), mt); rbeam(B, (-9.4, y + (0.32 if y < -4 else -0.32), 10.42), (1.9, 0.14, 0.36), 0.05, ALU, mt)
    rod(B, (-9.4, -3.2, 9.75), (-9.4, -5.9, 9.75), 0.26, 8, CHROME, mt, caps=True); knob(B, (-9.4, -5.6, 9.75), (0, -1, 0), 0.42, 0.45, IRON, mt); rod(B, (-10.6, -5.82, 9.55), (-8.2, -5.82, 9.95), 0.11, 6, CHROME, mt)
    for x, z in ((-10.6, 9.55), (-8.2, 9.95)): ball(B, (x, -5.82, z), (0.2, 0.2, 0.2), IRON, mt)
    # tools: a hand saw, a claw hammer, a smoothing plane, a pencil
    LAY = Rx(-pi / 2)
    grab(B, lambda: prism(B, [(-0.4, 0), (5.2, 0.85), (5.2, 1.5), (-0.2, 2.0)], -0.1, 0, 0.02, CHROME, mt), T(1.2, -3.1, 9.24) @ LAY)
    grab(B, lambda: prism(B, [(0, 0.1), (1.5, -0.2), (1.9, 0.5), (1.6, 1.0), (1.95, 1.6), (1.5, 2.2), (0.1, 2.1), (-0.3, 1.1)], -0.42, 0, 0.1, hx("#7A3E22"), wd, 0.075), T(-0.5, -3.2, 9.22) @ LAY)
    swept(B, [(-5.6, 1.3, 9.5), (-3.6, 0.7, 9.52), (-1.6, 0.0, 9.5)], 0.2, hx("#C48A48"), wd, 6)
    grab(B, lambda: (rbeam(B, (0, 0, 0), (1.5, 0.62, 0.62), 0.14, IRON, mt, "x", 0.1), turned(B, [(0.42, 0), (0.42, 0.35), (0.3, 0.45), (0.001, 0.45)], 8, STEEL, mt, fr((0.6, 0, 0), (1, 0, 0))), prism(B, [(-0.7, -0.26), (-1.5, -0.42), (-1.55, -0.3), (-0.7, 0.28)], -0.26, 0.26, 0.05, STEEL, mt)), T(-5.75, 1.36, 9.56) @ Rz(1.25))
    grab(B, lambda: (rbeam(B, (0, 0, 0.36), (3.0, 0.95, 0.72), 0.12, hx("#9C5A2C"), wd, "x", 0.15, 0.075), prism(B, [(0.1, 0.7), (0.5, 0.7), (0.15, 1.35), (-0.25, 1.3)], -0.3, 0.3, 0.04, CHROME, mt), ball(B, (1.0, 0, 0.98), (0.32, 0.3, 0.34), hx("#6A3618"), wd), prism(B, [(-1.3, 0.7), (-0.75, 0.7), (-0.8, 1.2), (-0.95, 1.52), (-1.35, 1.5), (-1.2, 1.15)], -0.2, 0.2, 0.06, hx("#6A3618"), wd)), T(-2.6, 2.7, 9.2) @ Rz(0.2))
    rod(B, (0.6, 1.2, 9.32), (2.7, 1.7, 9.32), 0.11, 6, HAZY, mt, caps=True)
    # the tool box: a folded lid with a ridge, two catches, a tube handle
    RB = hx("#C2402E"); stack(B, [(2.85, 1.35, 0.25, 9.2), (3.0, 1.48, 0.3, 9.4), (3.0, 1.48, 0.3, 10.55)], RB, mt, 2, off=(7.6, 1.2)); stack(B, [(3.12, 1.6, 0.32, 10.5), (3.12, 1.6, 0.32, 10.78), (3.0, 0.75, 0.3, 11.32), (2.9, 0.6, 0.25, 11.36)], mul(RB, 1.12), mt, 2, off=(7.6, 1.2))
    for x in (6.0, 9.2): rbeam(B, (x, -0.42, 10.45), (0.6, 0.2, 0.85), 0.08, CHROME, mt, "z", 0.05)
    handle(B, (6.3, 1.2, 11.3), (8.9, 1.2, 11.3), (0, 0, 0.45), 0.15, INK, mt)
    # a zinc pail with its bail, a sack of plaster
    turned(B, [(0.001, 0.1), (1.7, 0.1), (1.72, -0.1), (1.82, 0.1), (2.05, 2.2), (2.12, 2.25), (2.12, 2.45), (2.08, 2.5), (2.32, 4.05), (2.46, 4.15), (2.34, 4.26), (2.2, 4.1), (1.8, 1.3), (0.001, 1.3)], 16, lambda i, k: hx("#7C868C") if k > 10 else hx("#A6B0B6"), mt, T(15.3, -1.9, 0))
    swept(B, [(13.0, -1.9, 3.8), (13.1, -3.2, 3.2), (15.3, -4.32, 2.7), (17.5, -3.2, 3.2), (17.6, -1.9, 3.8)], 0.09, STEEL, mt, 5); P0 = len(B.bm.verts)
    prof = [(0.001, 0), (1.9, 0), (2.35, 0.5), (2.45, 1.6), (2.2, 3.0), (1.5, 3.8), (0.55, 4.3), (0.5, 4.5), (0.95, 5.1), (0.7, 5.2), (0.001, 4.8)]
    lathe(B, prof, 12, lambda i, k: hx("#C8A868") if k < 6 else hx("#8E5A34") if k == 6 else hx("#D8BC80"), cl, c=(-14.75, -4.55, 0), uvu=5, uvv=0.16); B.bm.verts.ensure_lookup_table()
    for v in B.bm.verts[P0:]:
        a = math.atan2(v.co.y + 4.55, v.co.x + 14.75); q = 1 + 0.10 * math.sin(a * 3 + v.co.z) + 0.07 * noise.noise(v.co * 0.8); v.co.x = -14.75 + (v.co.x + 14.75) * q + v.co.z * 0.06; v.co.y = -4.55 + (v.co.y + 4.55) * q
    B.finish("lib_workbench_mi1", ao=0.32, top=0.26)


# ---- the transit case ---------------------------------------------------------------------------------------------------
@model
def lib_lab_crate_mi1():   # x +-5.79, y +-5.65, z -0.03 .. 10.05 (the next one stacks at + 10)
    B = Builder(); mt, dc = mats(B, "metal", "decal"); BODY, LID, BAR = hx("#3E6A72"), hx("#4A7C84"), hx("#6F9AA0"); GAP = hx("#14191C")
    stack(B, [(4.4, 4.3, 0.9, 0.5), (4.95, 4.85, 1.1, 0.95), (5.05, 4.95, 1.1, 2.0), (5.05, 4.95, 1.1, 6.3), (4.75, 4.65, 1.0, 6.42), (4.75, 4.65, 1.0, 6.62), (5.1, 5.0, 1.1, 6.74), (5.1, 5.0, 1.1, 8.5), (4.75, 4.65, 1.2, 9.25), (4.1, 4.0, 1.2, 9.5)], lambda c, n: GAP if 6.4 < c.z < 6.65 else LID if c.z > 6.6 else BODY, mt, 3, 0.05)
    ring(B, loop_pts(5.1, 5.0, 1.1, 6.95), 0.16, ALU, mt, 4); ring(B, loop_pts(5.05, 4.95, 1.1, 6.12), 0.16, ALU, mt, 4)
    ring(B, loop_pts(3.7, 3.6, 0.9, 9.72), 0.3, BAR, mt, 5); stack(B, [(3.1, 3.0, 0.6, 9.45), (3.0, 2.9, 0.6, 9.62)], mul(LID, 0.72), mt, 2)      # the stacking rim
    for q in range(-1, 2): rbeam(B, (0, q * 1.5, 9.66), (4.6, 0.42, 0.2), 0.08, BAR, mt)
    for sx in (-1, 1):
        for sy in (-1, 1):                                                                                     # rubber shoes under and over each corner
            for z0, z1, z2 in ((-0.03, 1.9, 2.5), (10.02, 8.0, 7.35)):
                P = [(3.3, 5.05), (4.4, 5.55), (5.35, 5.35), (5.62, 4.4), (5.15, 3.2), (3.3, 3.2)]; s = 1 if z0 < 5 else -1
                rows = [[(sx * (x * k + 4.6 * (1 - k)), sy * (y * k + 4.5 * (1 - k)), z) for x, y in P] for k, z in ((0.82, z0), (1.0, z0 + s * 0.35), (1.0, z1), (0.9, z2))]
                loft(B, rows, RUBBER, mt)
                for d, c in (((sx, 0, 0), (sx * 5.42, sy * 4.05, z1 - s * 0.55)), ((0, sy, 0), (sx * 4.05, sy * 5.36, z1 - s * 0.55))): bolt(B, c, d, 0.26, ALU, mt)
    def side(front):
        def f():
            for x in (-2.75, 2.75):                                                                            # draw latches: a plate, a lever, a hook over the lid
                rbeam(B, (x, -5.12, 5.55), (1.15, 0.34, 1.5), 0.14, ALU, mt, "z", 0.1); rbeam(B, (x, -5.1, 7.25), (1.0, 0.34, 0.8), 0.14, ALU, mt, "z", 0.1)
                rbeam(B, (x, -5.42, 6.1), (0.66, 0.26, 2.2), 0.1, CHROME, mt, "z", 0.08); knob(B, (x, -5.25, 4.98), (0, -1, 0), 0.3, 0.32, IRON, mt, 7)
            for x in (-3.0, 3.0): rbeam(B, (x, -5.0, 3.55), (0.55, 0.3, 2.3), 0.12, BAR, mt, "z", 0.1)
            if front:
                panel(B, (0, -4.95, 3.3), (1, 0, 0), (0, 0, 1), 4.4, 3.9, 0.4, 0.2, BAR, mt); decal(B, (-0.55, -5.165, 3.95), (1, 0, 0), (0, 0, 1), 2.5, 1.9, 4, dc); decal(B, (0, -5.165, 2.05), (1, 0, 0), (0, 0, 1), 3.8, 0.75, 2, dc, crop=(0, 0, 1, 0.22))
                knob(B, (1.45, -5.15, 4.35), (0, -1, 0), 0.42, 0.2, IRON, mt); knob(B, (1.45, -5.3, 4.35), (0, -1, 0), 0.26, 0.14, GREENL, mt); knob(B, (1.45, -5.15, 3.3), (0, -1, 0), 0.34, 0.3, BRASS, mt)
            else:
                panel(B, (0, -4.95, 3.5), (1, 0, 0), (0, 0, 1), 4.4, 2.7, 0.4, 0.16, mul(BODY, 0.62), mt)
                for x in (-1.5, 1.5): rbeam(B, (x, -5.2, 3.9), (0.62, 0.34, 0.9), 0.12, ALU, mt, "z", 0.08)
                swept(B, [(-1.5, -5.32, 3.9), (-1.45, -5.6, 3.3), (0, -5.62, 2.95), (1.45, -5.6, 3.3), (1.5, -5.32, 3.9)], 0.2, INK, mt, 6, 2)
        return f
    for k in range(4): grab(B, side(k % 2 == 0), Rz(k * pi / 2) @ (ID if k % 2 == 0 else T(0, -0.1, 0)))
    B.finish("lib_lab_crate_mi1", ao=0.30, top=0.26)


# ---- fuel drums -----------------------------------------------------------------------------------------------------------
def drum(B, M, col, mt, ru, dc, seed, cap=IRON):
    """a 10 u steel drum: rolled chimes, two pressed hoops, a sunk lid with two bungs, a few dents, a stencilled band"""
    prof = [(0.001, 0.32), (2.95, 0.32), (3.0, 0.0), (3.24, 0.0), (3.26, 0.3), (3.1, 0.5), (3.1, 3.0), (3.32, 3.2), (3.32, 3.42), (3.1, 3.62), (3.1, 6.4), (3.32, 6.6), (3.32, 6.82), (3.1, 7.02), (3.1, 9.5), (3.26, 9.7), (3.24, 10.0), (3.0, 10.0), (2.95, 9.68), (0.001, 9.68)]
    band = mul(col, 1.35)
    def f():
        v0 = set(B.bm.verts); fs = lathe(B, prof, 16, lambda i, k: band if k == 9 else mul(col, 0.8) if k in (2, 3, 15, 16) else mul(col, 0.94) if k > 16 else col, ru, uvu=1, uvv=0.055)
        for f in fs:                                                                                           # (the lids: the picture laid flat, not wound round)
            if abs(f.normal.z) > 0.9 or f.calc_center_median().xy.length < 2.9:
                for l in f.loops: l[B.uv].uv = (l.vert.co.x * 0.05 + seed * 0.1, l.vert.co.y * 0.05)
        for v in B.bm.verts:
            if v in v0 or not 0.6 < v.co.z < 9.4: continue
            n = noise.noise(Vector((v.co.x * 0.35, v.co.y * 0.35, v.co.z * 0.3 + seed))); q = 1 - max(0, n - 0.18) * 0.42; v.co.x *= q; v.co.y *= q
        for (x, y), r, c in (((1.7, 0), 0.52, cap), ((-1.5, 1.3), 0.34, BRASS)): turned(B, [(r * 1.3, 0), (r * 1.3, 0.14), (r, 0.18), (r, 0.6), (0.001, 0.66)], 7, c, mt, T(x, y, 9.68)); rbeam(B, (x, y, 10.38), (r * 1.5, r * 0.5, 0.2), 0.05, c, mt)
        a = -pi / 2; w = 0.36                                                                                  # the warning plate, bent round the drum
        G = [[B.bm.verts.new((math.cos(a + (i - 1.5) * w / 1.5) * 3.16, math.sin(a + (i - 1.5) * w / 1.5) * 3.16, z)) for i in range(4)] for z in (3.95, 6.05)]
        for i in range(3):
            fc = B.bm.faces.new([G[0][i], G[0][i + 1], G[1][i + 1], G[1][i]]); fc.material_index = dc; fc.smooth = True; B.facecol[fc] = WHITE
            for l, (u, v) in zip(fc.loops, ((i, 0), (i + 1, 0), (i + 1, 1), (i, 1))): l[B.uv].uv = (0.256 + u / 3 * 0.238, 0.512 + v * 0.476)
    grab(B, f, M)

@model
def lib_salv_barrels_mi1():   # x -10.15 .. 13.21, y -12.00 .. 11.65, z -0.03 .. 10.60
    B = Builder(); mt, ru, dc, wd = mats(B, "metal", "rusty", "decal", "wood"); RU, BL, YE = hx("#B0603A"), hx("#5C86AC"), hx("#EDBE3C")
    drum(B, T(0, 0, 0) @ Rz(-0.2), RU, mt, ru, dc, 1.0); drum(B, T(7.2, 1, 0) @ Rz(0.5), BL, mt, ru, dc, 5.0); drum(B, T(3.5, 6.4, 0) @ Rz(2.6), YE, mt, ru, dc, 9.0)
    ax = Vector((-math.sin(0.0), -1, 0)); M = T(-6.75, -1.6, 3.28) @ Rx(pi / 2) @ Rz(0.9); drum(B, M, mul(RU, 0.92), mt, ru, dc, 13.0)
    for s in (-1, 1): prism(B, [(-6.75 + s * 1.5, 0), (-6.75 + s * 3.35, 0), (-6.75 + s * 3.35, 1.1), (-6.75 + s * 2.6, 1.15)], -8.4, -6.6, 0.12, OAK, wd, 0.075)      # chocks
    # what it lost: a dark pool with a tongue towards the others, a drip still hanging
    rows = []; n = 26
    for q, z in ((1.0, -0.02), (0.93, 0.09), (0.55, 0.13)):
        row = []
        for i in range(n):
            a = i / n * tau; e = 1 + 0.17 * math.sin(a * 3 + 1) + 0.12 * math.sin(a * 5) + 0.08 * math.cos(a * 8 + 2); row.append((2.0 + math.cos(a) * 9.4 * e * q, 1.9 + math.sin(a) * 9.6 * e * q, z))
        rows.append(row)
    for r in rows:
        for i, p in enumerate(r): r[i] = (max(-9.6, min(13.1, p[0])), max(-9, min(11.6, p[1])), p[2])
    loft(B, rows, lambda c, nn: hx("#3E342E") if (c - Vector((2, 1.6, 0))).length < 3 else hx("#4C4038"), mt, (False, True), sharp=2)
    turned(B, [(1.5, 0), (1.25, 0.09), (0.001, 0.12)], 11, hx("#3A302A"), mt, T(-6.3, -11.0 + 0.6, 0) @ Matrix.Diagonal((1, 0.8, 1, 1)))
    B.finish("lib_salv_barrels_mi1", ao=0.34, top=0.24, bounce=0.04)


# ---- the retrieval team's cases -------------------------------------------------------------------------------------------
def flight_case(B, x, y, z, w, d, h, mt, dc, seed, col, look, ends=(-1, 1)):
    """a moulded travel case: a ribbed shell in an aluminium frame, ball corners, twist latches, a spring handle"""
    W2, D2 = w / 2 - 0.15, d / 2 - 0.15; zl = h * 0.66; r = 0.55
    def f():
        stack(B, [(W2 - 0.35, D2 - 0.35, r, 0.05), (W2, D2, r, 0.4), (W2, D2, r, zl - 0.14), (W2 - 0.18, D2 - 0.18, r, zl - 0.07), (W2 - 0.18, D2 - 0.18, r, zl + 0.07), (W2, D2, r, zl + 0.14), (W2, D2, r, h - 0.4), (W2 - 0.4, D2 - 0.4, r, h)], lambda c, n: INK if abs(c.z - zl) < 0.1 else mul(col, 1.18) if n.z > 0.8 else col, mt, 2, 0.05)
        for q in (zl - 0.26, zl + 0.26): ring(B, loop_pts(W2 + 0.02, D2 + 0.02, r, q, 1), 0.14, ALU, mt, 3)
        for q in (0.36, h - 0.32): ring(B, loop_pts(W2 - 0.02, D2 - 0.02, r, q, 1), 0.17, ALU, mt, 3)
        for sx in (-1, 1):
            for sy in (-1, 1):
                rbeam(B, (sx * (W2 - 0.14), sy * (D2 - 0.14), h / 2), (0.62, 0.62, h - 1.4), 0.2, ALU, mt, "z", 0.05)
                for q in (0.52, h - 0.5): ball(B, (sx * (W2 - 0.2), sy * (D2 - 0.2), q), (0.72, 0.72, 0.62), CHROME, mt)
        nr = max(2, int(w / 3))                                                                               # pressed ribs along the lid, front latches, the handle
        for k in range(nr): rbeam(B, ((k + 0.5) / nr * (w - 2.4) - (w - 2.4) / 2, 0, h + 0.02), (0.7, d - 2.4, 0.26), 0.1, mul(col, 1.5), mt, "y", 0.1)
        for s in (-1, 1):
            lx = s * w * 0.30; panel(B, (lx, -D2 - 0.0, zl - 0.02), (1, 0, 0), (0, 0, 1), 1.25, 1.5, 0.2, 0.16, ALU, mt); knob(B, (lx, -D2 - 0.1, zl), (0, -1, 0), 0.4, 0.2, IRON, mt); rbeam(B, (lx, -D2 - 0.36, zl), (0.22, 0.24, 0.95), 0.06, CHROME, mt, "z", 0.03)
            if s not in ends: continue                                                                          # (an end against the next case)
            for q in (-0.22, 0.22): rbeam(B, (s * (W2 + 0.1), q * d, h * 0.42), (0.2, 0.7, 0.7), 0.08, ALU, mt, "x", 0.03)
            swept(B, [(s * (W2 + 0.14), -0.22 * d, h * 0.42), (s * (W2 + 0.42), -0.2 * d, h * 0.34), (s * (W2 + 0.46), 0, h * 0.30), (s * (W2 + 0.42), 0.2 * d, h * 0.34), (s * (W2 + 0.14), 0.22 * d, h * 0.42)], 0.15, INK, mt, 5, 2)
        if look == "seal":                                                                                     # the team's mark: a gold ring round a sunk lens
            turned(B, [(1.75, 0), (1.75, 0.18), (1.55, 0.3), (1.2, 0.3), (1.08, 0.1)], 16, BRASS, mt, fr((0, -D2 + 0.04, zl - 1.9), (0, -1, 0))); turned(B, [(1.08, 0.08), (0.7, 0.2), (0.001, 0.26)], 16, VIOLET, mt, fr((0, -D2 + 0.04, zl - 1.9), (0, -1, 0)))
            for k in range(4): bolt(B, (math.cos(k * pi / 2 + 0.8) * 1.45, -D2 - 0.24, zl - 1.9 + math.sin(k * pi / 2 + 0.8) * 1.45), (0, -1, 0), 0.13, IRON, mt)
        else:
            decal(B, (-0.0, -D2 - 0.03, zl * 0.44), (1, 0, 0), (0, 0, 1), min(2.6, w * 0.27), min(2.0, zl * 0.5), look, dc)
    grab(B, f, T(x, y, z))

@model
def lib_gl_crates_mi1():   # x -13.20 .. 14.20, y -11.90 .. 6.50, z -0.20 .. 18.40
    K[0] = 0.7; B = Builder(); mt, dc, cl = mats(B, "metal", "decal", "cloth"); A, C = hx("#464A5A"), hx("#5A4E66")
    K[0] = 0.8
    flight_case(B, -6, 0, 0, 14, 12, 10, mt, dc, 1, A, 4, (-1,)); flight_case(B, 8, 1, 0, 12, 11, 9, mt, dc, 2, A, 5, (1,)); flight_case(B, -2, 0, 10, 12, 10, 8, mt, dc, 3, C, "seal"); flight_case(B, 9, -8, 0, 8, 7, 6, mt, dc, 4, C, 4)
    # two webbing straps right round the top case, their loose ends hanging, steel cam buckles
    WB = hx("#D0A55A")
    for x in (-5.3, 1.3):
        path = [(-5.22, 10.1), (-5.25, 17.6), (-4.7, 18.24), (4.7, 18.24), (5.25, 17.6), (5.22, 10.1)]
        for (a, b), (c, d) in zip(path, path[1:]): B.quad([(x - 0.42, a, b), (x + 0.42, a, b), (x + 0.42, c, d), (x - 0.42, c, d)], WB, cl)
        rbeam(B, (x, -5.36, 14.0), (1.25, 0.3, 1.5), 0.1, CHROME, mt, "z", 0.06); rod(B, (x - 0.55, -5.5, 14.2), (x + 0.55, -5.5, 14.2), 0.16, 6, IRON, mt)
        swept(B, [(x, -5.5, 13.6), (x + 0.1, -5.75, 12.4), (x - 0.12, -5.6, 11.2)], 0.16, WB, cl, 4)
    B.finish("lib_gl_crates_mi1", ao=0.34, top=0.30)


# ---- the field generator ----------------------------------------------------------------------------------------------------
@model
def lib_generator_mi1():   # x -10.20 .. 9.60, y -6.10 .. 5.80, z 0 .. 16.73 (rooms draw it at 0.8; the cutscenes keep lib_generator_cpw3)
    B = Builder(); mt, dc = mats(B, "metal", "decal"); YL, YD = hx("#D8A92E"), hx("#A87C1E")
    for s in (-1, 1):                                                                                          # the skid: two tubes turned up at their ends, cross bars
        rail(B, [(-9.5, s * 5.1, 1.5), (-9.3, s * 5.1, 0.9), (-8.6, s * 5.1, 0.55), (8.6, s * 5.1, 0.55), (9.2, s * 5.1, 0.9), (9.4, s * 5.1, 1.5)], 0.55, IRON, mt, 8)
    for x in (-7, 0, 7): rbeam(B, (x, 0, 0.95), (1.1, 10.6, 0.7), 0.2, IRON, mt, "y", 0.1)
    # the canopy: one pressed shell with rounded shoulders, a seam, a darker plinth
    def sec(x, q=0.0):
        hw = 5.3 - q; P = [(x, y, z) for y, z in [(-hw + 0.25, 1.35 + q), (-hw, 1.7 + q), (-hw, 8.3)] + [(-hw + 2.0 - math.cos(a) * 2.0, 8.4 + math.sin(a) * (2.35 - q)) for a in (0.35, 0.75, 1.15, pi / 2)]]
        return P + [(x, 0, 10.9 - q)] + [(a, -y, z) for a, y, z in P[::-1]]
    loft(B, [sec(-8.55, 0.5), sec(-8.2, 0.1), sec(-7.9), sec(7.9), sec(8.2, 0.1), sec(8.55, 0.5)], lambda c, n: YD if c.z < 1.8 else YL, mt, s=0.03, sharp=0.5)
    for x in (-3.9, 4.4): rail(B, [(px, y * 1.012, 5 + (z - 5) * 1.014) for px, y, z in sec(x)][1:-1], 0.13, YD, mt, 4)
    # both long sides: louvres in a pressed frame; the front one also carries the instrument door
    def louvre(x0, x1):
        def f():
            panel(B, ((x0 + x1) / 2, -5.28, 5.55), (1, 0, 0), (0, 0, 1), x1 - x0 + 0.7, 5.5, 0.6, 0.2, YD, mt); grab(B, lambda: slats(B, -x1, -x0, 3.2, 7.9, 5.5, 6, hx("#6A7074"), mt, 0.26), Rz(pi))
        return f
    grab(B, louvre(-7.2, -1.4), ID); grab(B, louvre(-6.6, -0.6), Rz(pi)); grab(B, louvre(1.6, 6.6), Rz(pi))
    panel(B, (4.8, -5.25, 6.1), (1, 0, 0), (0, 0, 1), 6.3, 7.0, 0.6, 0.55, hx("#3E4449"), mt); panel(B, (4.8, -5.8, 6.1), (1, 0, 0), (0, 0, 1), 5.7, 6.4, 0.45, 0.1, hx("#59626A"), mt)
    dial(B, (3.3, -5.9, 7.7), (0, -1, 0), (0, 0, 1), 0.85, mt, dc); dial(B, (5.55, -5.9, 7.7), (0, -1, 0), (0, 0, 1), 0.85, mt, dc); decal(B, (4.4, -5.92, 5.75), (1, 0, 0), (0, 0, 1), 3.6, 1.1, 1, dc, crop=(0, 0.3, 1, 0.75))
    for k, c in enumerate((GREENL, AMBER, RED)): knob(B, (3.0 + k * 0.95, -5.88, 4.55), (0, -1, 0), 0.27, 0.2, c, mt, 7)
    knob(B, (6.35, -5.88, 4.65), (0, -1, 0), 0.5, 0.26, INK, mt); rod(B, (6.35, -6.05, 4.65), (6.65, -6.05, 5.2), 0.12, 5, RED, mt)
    for k in range(3): turned(B, [(0.42, 0), (0.42, 0.14), (0.26, 0.16), (0.24, 0.03)], 8, ALU, mt, fr((3.0 + k * 1.1, -5.88, 3.55), (0, -1, 0)))
    for z in (4.2, 8.2): rod(B, (7.85, -5.72, z - 0.5), (7.85, -5.72, z + 0.5), 0.2, 6, ALU, mt, caps=True)
    for s in (-1, 1): grab(B, lambda: [decal(B, (-5.6 + k * 3.72, -5.335, 1.98), (1, 0, 0), (0, 0, 1), 3.7, 0.5, 2, dc, crop=(0, 0, 1, 0.14)) for k in range(4)], ID if s < 0 else Rz(pi))
    # the radiator end: a rounded frame, bars, the fan behind them
    panel(B, (8.45, 0, 5.7), (0, 1, 0), (0, 0, 1), 8.2, 7.6, 1.0, 0.45, YD, mt, glass=mt, fw=0.55, gcol=hx("#17191B")); torus(B, (8.95, 0, 5.7), 3.05, 0.2, 16, 5, IRON, mt, axis=(1, 0, 0)); knob(B, (8.7, 0, 5.7), (1, 0, 0), 0.75, 0.5, IRON, mt, 9)
    for k in range(6): grab(B, lambda: B.quad([(-0.3, 0.6, 0), (0.45, 0.6, 0.12), (0.62, 2.8, 0.3), (-0.75, 2.8, -0.02)], hx("#7C8488"), mt), T(8.72, 0, 5.7) @ Ry(pi / 2) @ Rz(k * tau / 6))
    for k in range(-4, 5): rod(B, (9.05, k * 0.82, 2.35), (9.05, k * 0.82, 9.05), 0.09, 4, ALU, mt)
    for z in (3.6, 7.8): rod(B, (9.1, -3.8, z), (9.1, 3.8, z), 0.1, 4, ALU, mt)
    # the starter end: a finned drum with a cord handle, a filter pot
    turned(B, [(2.95, 0), (2.95, 0.5), (2.65, 0.6), (2.65, 1.0), (2.8, 1.1), (2.5, 1.6), (1.4, 1.72), (1.3, 1.5), (0.7, 1.5), (0.6, 1.74), (0.001, 1.74)], 18, lambda i, k: STEEL if k in (6, 7, 8, 9) else hx("#3E4246"), mt, fr((-8.45, 0, 4.0), (-1, 0, 0)))
    for k in range(6): a = k * tau / 6; rbeam(B, (-10.1, math.cos(a) * 1.95, 4.0 + math.sin(a) * 1.95), (0.18, 0.5, 0.5), 0.1, INK, mt)
    rbeam(B, (-9.0, 3.6, 6.9), (0.7, 1.8, 0.55), 0.2, RED, mt, "y", 0.12); turned(B, [(1.05, 0), (1.05, 1.0), (0.8, 1.25), (0.001, 1.3)], 12, IRON, mt, fr((-8.5, -3.5, 7.2), (-1, 0, 0)))
    # on the roof: a strapped fuel tank with its filler, the silencer and its bent stack with a rain flap, two lifting eyes
    turned(B, [(0.001, 0), (1.2, 0.1), (1.85, 0.6), (1.95, 1.2), (1.95, 8.8), (1.85, 9.4), (1.2, 9.9), (0.001, 10)], 14, hx("#8E979C"), mt, T(-5.0, 0, 11.2) @ Ry(pi / 2))
    for x in (-2.8, 2.8): turned(B, [(2.05, 0), (2.12, 0.1), (2.12, 0.6), (2.05, 0.7)], 14, IRON, mt, T(x - 0.35, 0, 11.2) @ Ry(pi / 2))
    turned(B, [(0.8, 0), (0.8, 0.25), (0.6, 0.3), (0.6, 0.62), (0.88, 0.68), (0.88, 1.1), (0.001, 1.16)], 10, lambda i, k: RED if k > 3 else CHROME, mt, T(2.5, 0, 12.95))
    turned(B, [(0.001, 0), (0.7, 0.1), (0.85, 0.4), (0.85, 4.2), (0.7, 4.5), (0.001, 4.6)], 10, hx("#6E5A50"), mt, T(-2.2, 3.7, 11.0) @ Ry(-pi / 2)); swept(B, [(-6.3, 3.7, 11.0), (-6.9, 3.65, 11.2), (-7.05, 3.6, 12.2), (-7.05, 3.6, 14.6), (-7.2, 3.6, 15.5), (-7.8, 3.6, 16.1)], 0.46, hx("#7E6456"), mt, 8, 2)
    turned(B, [(0.62, 0), (0.62, 0.9)], 10, IRON, mt, T(-7.05, 3.6, 12.4)); grab(B, lambda: turned(B, [(0.001, 0), (0.7, 0), (0.7, 0.14), (0.001, 0.18)], 10, IRON, mt, ID), T(-7.75, 3.6, 16.3) @ Ry(-0.35))
    for x in (-7.7, 7.7): handle(B, (x, -1.0, 10.7), (x, 1.0, 10.7), (0, 0, 1.25), 0.2, CHROME, mt, 6)
    B.finish("lib_generator_mi1", ao=0.32, top=0.26)


# ---- the camp's bench and welding cart ----------------------------------------------------------------------------------------
@model
def lib_salv_bench_mi1():   # x -14.00 .. 24.00, y -5.75 .. 5.50, z -0.04 .. 22.00 (bench top 10.2)
    K[0] = 0.7; B = Builder(); wd, mt, dc = mats(B, "wood", "metal", "decal"); rnd = random.Random(SEEDMI + 6); tones = [OAK, OAKL, hx("#B4854A"), hx("#A27238")]
    y = -5.5
    for k, w in enumerate((2.3, 2.05, 2.25, 2.1, 2.3)): rbeam(B, (rnd.uniform(-0.12, 0.12), y + w / 2, 9.55), (27.7, w - 0.1, 1.3), 0.2, tones[k % 4], wd, "x", 0.14, 0.07); y += w
    for x in (-12.6, 12.6):
        for q in (-4.4, 4.3): rbeam(B, (x, q, 4.45), (1.6, 1.6, 8.9), 0.3, OAKD, wd, "z", 0.15, 0.07); rbeam(B, (x, q, 0.4), (1.9, 1.9, 0.85), 0.25, IRON, mt, "z", 0.12)
        rbeam(B, (x, 0, 8.3), (1.0, 8.6, 1.2), 0.2, OAKD, wd, "y", 0.1, 0.07); rbeam(B, (x, 0, 2.5), (1.0, 8.6, 0.9), 0.2, OAKD, wd, "y", 0.1, 0.07)
    rbeam(B, (0, -4.6, 8.35), (23.8, 0.8, 1.1), 0.18, OAKD, wd, "x", 0.1, 0.07)
    for k in range(4): rbeam(B, (0, -3.35 + k * 2.2, 3.1), (26.2, 2.05, 0.55), 0.14, tones[(k + 1) % 4], wd, "x", 0.1, 0.07)
    # drawer under the top, a crate of fittings and a rolled hose on the shelf
    panel(B, (5.5, -4.95, 7.95), (1, 0, 0), (0, 0, 1), 6.0, 1.9, 0.2, 0.35, OAKL, wd); handle(B, (4.6, -5.25, 7.9), (6.4, -5.25, 7.9), (0, -0.42, 0), 0.13, BRASS, mt, 5)
    stack(B, [(2.6, 1.9, 0.3, 3.4), (2.9, 2.2, 0.35, 5.7), (3.05, 2.35, 0.35, 5.75), (3.05, 2.35, 0.35, 6.1), (2.7, 2.0, 0.3, 6.1), (2.6, 1.9, 0.3, 5.0)], hx("#48707C"), mt, 2, off=(-6.5, -1.2)); decal(B, (-6.5, -3.32, 4.7), (1, 0, 0), (0, -0.13, 1), 2.4, 1.3, 4, dc)
    for k in range(5): grab(B, lambda: rod(B, (0, 0, -1.2), (0, 0, 1.2), 0.36, 7, (ALU, BRASS, STEEL)[k % 3], mt, caps=True), T(-8.2 + k * 0.85, -1.2 + (k % 2) * 0.8, 5.9) @ Rx(1.1 + k * 0.2) @ Ry(k))
    for k in range(3): torus(B, (3.8, -0.6, 3.75 + k * 0.62), 2.0 - 0.1 * (k % 2), 0.38, 16, 6, hx("#C46A34"), mt)
    # the tool board: a framed panel, tools on pegs
    rbeam(B, (0, 5.0, 16.0), (26.4, 0.5, 10.6), 0.12, hx("#C89E68"), wd, "x", 0.1, 0.06)
    for z in (10.75, 21.5): rbeam(B, (0, 4.85, z), (28, 1.1, 1.0), 0.2, OAKD, wd, "x", 0.12, 0.07)
    for x in (-13.4, 13.4): rbeam(B, (x, 4.85, 16.1), (1.1, 1.1, 10.8), 0.2, OAKD, wd, "z", 0.1, 0.07)
    PB = 4.72
    def spanner(L, r): return [(-0.22, -L / 2), (0.22, -L / 2), (0.25, L / 2 - r), (r, L / 2 - r * 0.2), (r * 0.95, L / 2 + r), (r * 0.42, L / 2 + r * 1.15), (r * 0.3, L / 2 + r * 0.2), (-r * 0.3, L / 2 + r * 0.2), (-r * 0.42, L / 2 + r * 1.15), (-r * 0.95, L / 2 + r), (-r, L / 2 - r * 0.2), (-0.25, L / 2 - r)]
    for k, (L, r) in enumerate(((5.6, 0.95), (4.8, 0.82), (4.0, 0.7), (3.3, 0.6))): grab(B, lambda: prism(B, spanner(L, r), PB - 0.42, PB - 0.12, 0.06, CHROME if k % 2 else STEEL, mt), T(-11.2 + k * 1.95, 0, 16.6 + k * 0.42)); knob(B, (-11.2 + k * 1.95, PB, 19.4), (0, -1, 0), 0.16, 0.7, IRON, mt, 6)
    prism(B, [(-3.0, 18.9), (3.8, 18.1), (3.8, 17.2), (-3.0, 15.8)], PB - 0.3, PB - 0.16, 0.03, CHROME, mt); prism(B, [(-4.9, 19.2), (-2.8, 19.1), (-2.6, 15.7), (-4.6, 15.2), (-5.2, 16.4), (-4.7, 17.3), (-5.3, 18.2)], PB - 0.6, PB - 0.05, 0.12, hx("#8A4424"), wd, 0.07)
    swept(B, [(6.2, PB - 0.4, 13.4), (6.2, PB - 0.42, 16.0), (6.2, PB - 0.4, 18.9)], 0.28, hx("#C48A48"), wd, 6, 2); rbeam(B, (6.2, PB - 0.45, 19.2), (2.7, 0.85, 0.95), 0.2, IRON, mt, "x", 0.14)
    for k, c in enumerate((RED, HAZY, hx("#3E6EA8"))): x = 8.4 + k * 1.25; turned(B, [(0.001, 0), (0.42, 0.06), (0.36, 0.7), (0.44, 1.5), (0.3, 1.75), (0.001, 1.8)], 8, c, mt, T(x, PB - 0.45, 17.6)); rod(B, (x, PB - 0.45, 17.7), (x, PB - 0.45, 15.0 + k * 0.4), 0.13, 5, CHROME, mt)
    rbeam(B, (9.7, PB - 0.45, 17.2), (4.4, 0.8, 0.35), 0.1, OAKD, wd, "x", 0.08, 0.07); torus(B, (11.2, PB - 0.3, 13.4), 1.15, 0.22, 14, 5, hx("#C24A34"), mt, axis=(0, 1, 0.05)); torus(B, (11.3, PB - 0.55, 13.2), 1.05, 0.2, 14, 5, hx("#C24A34"), mt, axis=(0.1, 1, 0)); decal(B, (1.6, PB, 13.7), (1, 0, 0), (0, 0, 1), 4.6, 3.4, 4, dc)
    # the vice, the trued hull plate (a bent sheet with rivets), a mug
    VB = hx("#46647A"); turned(B, [(1.5, 0), (1.5, 0.35), (0.95, 0.7), (0.9, 1.1)], 12, VB, mt, T(-9, -2.6, 10.2))
    for q in (-3.1, -4.9): prism(B, [(-10.4, 11.1), (-7.6, 11.1), (-7.3, 12.4), (-7.7, 13.1), (-10.3, 13.1), (-10.7, 12.4)], q - 0.42, q + 0.42, 0.14, VB, mt); rbeam(B, (-9, q + (0.42 if q < -4 else -0.42), 12.8), (2.5, 0.16, 0.5), 0.06, CHROME, mt)
    rbeam(B, (-9, -1.9, 11.5), (1.4, 2.6, 1.1), 0.25, VB, mt, "y", 0.2); rod(B, (-9, -3.2, 11.7), (-9, -5.5, 11.7), 0.3, 8, CHROME, mt, caps=True); rod(B, (-10.2, -5.5, 11.2), (-7.8, -5.5, 12.2), 0.13, 6, CHROME, mt)
    def plate():
        G = [[(-4 + 8 * i / 6, -2.4 + j * 4.8, 0.3 + 0.55 * math.sin(i / 6 * pi)) for i in range(7)] for j in range(2)]; T0 = [[B.bm.verts.new((x, y0, z + q)) for x, y0, z in r] for q in (0.0, 0.24) for r in G]
        fs = [B.bm.faces.new([T0[2][i], T0[2][i + 1], T0[3][i + 1], T0[3][i]]) for i in range(6)] + [B.bm.faces.new([T0[0][i], T0[0][i + 1], T0[2][i + 1], T0[2][i]]) for i in range(6)] + [B.bm.faces.new([T0[a][i], T0[b][i], T0[b + 2][i], T0[a + 2][i]]) for a, b, i in ((0, 1, 6), (1, 0, 0))]
        paint(B, fs, hx("#E6EAEC"), mt)
        for i in (1, 3, 5):
            for q in (-1.95, 1.95): bolt(B, (-4 + 8 * i / 6, q, 0.54 + 0.55 * math.sin(i / 6 * pi)), (0, 0, 1), 0.2, STEEL, mt)
    grab(B, plate, T(4.5, -1.4, 10.0) @ Rz(0.2))
    turned(B, [(0.001, 0.02), (0.8, 0.02), (0.85, 0.2), (0.8, 1.7), (0.7, 1.7), (0.68, 1.4), (0.001, 1.4)], 10, lambda i, k: hx("#3A2A20") if k == 5 else hx("#D8D2C0"), mt, T(-4.4, 0.8, 10.2)); torus(B, (-3.45, 0.8, 11.1), 0.5, 0.13, 8, 4, hx("#D8D2C0"), mt, axis=(0, 1, 0))
    # the cart: a trolley on two wheels, two gas bottles with gauges held by a chain, the welding set
    rbeam(B, (20.4, 2.0, 0.9), (7.0, 4.6, 0.5), 0.15, IRON, mt); rail(B, [(17.2, 3.9, 1.0), (17.2, 4.2, 9), (17.3, 4.6, 14.4), (17.8, 4.7, 15.4), (23.0, 4.7, 15.4), (23.5, 4.6, 14.4), (23.6, 4.2, 9), (23.6, 3.9, 1.0)], 0.26, hx("#5A6268"), mt, 6)
    for x in (16.75, 23.4): turned(B, [(0.001, 0), (0.7, 0.05), (0.8, 0.2), (1.15, 0.12), (1.3, 0.1), (1.42, 0.35), (1.3, 0.6), (0.7, 0.5), (0.001, 0.6)], 14, lambda i, k: RUBBER if 3 <= k <= 5 else ALU, mt, T(x - 0.3, 3.9, 1.42) @ Ry(pi / 2))
    for (x, c) in ((18.9, hx("#4E9068")), (22.0, hx("#C8503C"))):
        turned(B, [(0.001, 0), (1.45, 0), (1.55, 0.25), (1.55, 11.4), (1.4, 12.4), (0.95, 13.3), (0.6, 13.6), (0.6, 14.0), (0.75, 14.1), (0.75, 14.9), (0.4, 15.0), (0.4, 15.6), (0.001, 15.6)], 14, lambda i, k: BRASS if k >= 7 else mul(c, 1.35) if k == 3 or k == 4 else c, mt, T(x, 2.0, 1.15), uvv=0.05); torus(B, (x, 2.0, 16.9), 0.62, 0.15, 10, 4, INK, mt)
        rod(B, (x, 1.3, 15.7), (x, 0.4, 15.7), 0.25, 6, BRASS, mt, caps=True); dial(B, (x - 0.55, 0.5, 16.2), (0, -1, 0.15), (0, 0, 1), 0.55, mt, dc, BRASS); decal(B, (x, 0.42, 8.0), (1, 0, 0), (0, 0, 1), 1.0, 1.6, 5, dc)
    swept(B, [(17.2, 3.6, 10.6), (17.9, 0.5, 10.2), (20.4, 0.0, 9.9), (23.0, 0.5, 10.2), (23.6, 3.6, 10.6)], 0.17, CHROME, mt, 4)
    stack(B, [(3.2, 2.1, 0.5, 0.35), (3.35, 2.3, 0.6, 0.7), (3.35, 2.3, 0.6, 6.7), (3.0, 1.95, 0.6, 7.4)], hx("#D0642E"), mt, 3, off=(20.5, -3.05)); handle(B, (18.7, -3.05, 7.3), (22.3, -3.05, 7.3), (0, 0, 1.0), 0.24, INK, mt)
    panel(B, (20.5, -5.33, 4.4), (1, 0, 0), (0, 0, 1), 5.4, 3.6, 0.4, 0.16, hx("#3A4046"), mt); dial(B, (19.1, -5.45, 5.0), (0, -1, 0), (0, 0, 1), 0.78, mt, dc); knob(B, (21.2, -5.42, 5.1), (0, -1, 0), 0.6, 0.3, ALU, mt); decal(B, (20.5, -5.36, 1.65), (1, 0, 0), (0, 0, 1), 4.8, 0.8, 7, dc, crop=(0, 0, 1, 0.22))
    for k in range(2): turned(B, [(0.36, 0), (0.36, 0.3), (0.001, 0.32)], 8, BRASS, mt, fr((19.4 + k * 2.2, -5.42, 3.35), (0, -1, 0)))
    for k in range(3): torus(B, (15.6, -3.3 + k * 0.1, 0.35 + k * 0.5), 1.35 - 0.1 * k, 0.24, 14, 5, INK, mt)
    swept(B, [(15.8, -4.6, 0.4), (17.2, -5.3, 0.5), (19.0, -5.5, 1.6), (19.4, -5.5, 3.35)], 0.22, INK, mt, 5); swept(B, [(18.9, 0.6, 15.6), (17.0, -0.8, 14.5), (14.8, -2.0, 11.4), (12.6, -2.2, 10.5), (10.2, -2.9, 10.45), (9.4, -4.0, 10.5)], 0.2, hx("#4E9068"), mt, 5); rod(B, (9.4, -4.0, 10.5), (8.6, -5.1, 10.7), 0.3, 6, BRASS, mt, caps=True)
    B.finish("lib_salv_bench_mi1", ao=0.32, top=0.24, bounce=0.04)


# ---- the train's seat bay -----------------------------------------------------------------------------------------------------
SW = Matrix(((0, 1, 0, 0), (1, 0, 0, 0), (0, 0, 1, 0), (0, 0, 0, 1)))   # (prism cuts plates across Y; this lays them across X)
@model
def lib_rb1_seat_mi1():   # x +-11.80, y +-14.40, z 0 .. 18.00 (seats at 8.2, table top at 10)
    K[0] = 0.7; B = Builder(); wd, cl, mt = mats(B, "wood", "cloth", "metal"); PL, PLD, PIPE, MAH, MAHL = hx("#B03A34"), hx("#98302E"), hx("#E0B46A"), hx("#7C4424"), hx("#A05E32")
    def bench():   # the sitter looks along +Y; the back is at -14.4 .. -11
        rbeam(B, (0, -8.95, 3.2), (21.4, 6.2, 4.6), 0.3, MAH, wd, "x", 0.1, 0.07); rbeam(B, (0, -8.9, 0.55), (21.8, 6.6, 1.1), 0.25, OAKD, wd, "x", 0.1, 0.07)
        for x in (-7, 0, 7): panel(B, (x, -5.86, 3.35), (-1, 0, 0), (0, 0, 1), 6.2, 3.1, 0.35, 0.22, MAHL, wd)
        rod(B, (-10.6, -5.35, 1.5), (10.6, -5.35, 1.5), 0.24, 7, BRASS, mt)
        for x in (-7.1, 0, 7.1):
            cushion(B, 7.0, 6.5, 2.75, PL, cl, T(x, -8.8, 5.45), PIPE)
            cushion(B, 7.0, 9.0, 1.8, PLD, cl, T(x, -12.5, 12.7) @ Rx(-pi / 2 + 0.07) @ Rz(pi), PIPE, ((-1.7, -2.4), (1.7, -2.4), (0, 1.2)))
        grab(B, lambda: prism(B, [(-12.15, 5.3), (-12.75, 17.2), (-13.9, 17.2), (-13.5, 5.3)], -10.9, 10.9, 0.12, MAH, wd, 0.07), SW)
        E = [(-5.75, 0.05), (-5.55, 5.2), (-5.2, 7.6), (-5.3, 8.9), (-6.0, 9.75), (-7.2, 9.9), (-9.2, 9.6), (-10.6, 10.0), (-11.6, 11.4), (-12.2, 13.8), (-12.6, 16.6), (-13.2, 17.5), (-14.1, 17.4), (-14.35, 16.5), (-13.9, 9), (-13.6, 0.05)]
        for s in (-1, 1):                                                                                      # shaped ends: an arm that curls over, a tall wing, a brass boss
            grab(B, lambda: prism(B, E, s * 10.75, s * 11.55, 0.18, MAH, wd, 0.07), SW)
            rail(B, [(s * 11.15, y, z + 0.12) for y, z in E[2:12]], 0.42, MAHL, wd, 5); turned(B, [(0.72, 0), (0.6, 0.18), (0.3, 0.24), (0.001, 0.3)], 10, BRASS, mt, fr((s * 11.5, -6.35, 8.7), (s, 0, 0)))
        rail(B, [(-11.2, -13.45, 17.35), (-10, -13.45, 17.55), (0, -13.45, 17.6), (10, -13.45, 17.55), (11.2, -13.45, 17.35)], 0.4, MAHL, wd, 7)
        for x in (-10.0, -3.55, 3.55, 10.0): turned(B, [(0.3, 0), (0.2, 0.3), (0.2, 0.7)], 6, BRASS, mt, T(x, -12.85, 16.9))
        rod(B, (-10.2, -12.6, 17.65), (10.2, -12.6, 17.65), 0.2, 6, BRASS, mt, caps=True)
    grab(B, bench, ID); grab(B, bench, Rz(pi))
    # the table: a turned iron foot, an oval top with a brass lip, a cup, a folded paper
    turned(B, [(0.001, 0), (2.3, 0), (2.4, 0.25), (2.1, 0.6), (0.9, 1.0), (0.62, 1.8), (0.95, 2.6), (0.62, 3.3), (0.5, 6.6), (0.9, 7.4), (0.62, 8.0), (1.7, 9.0), (1.9, 9.25)], 12, lambda i, k: BRASS if k in (6, 9) else IRON, mt, ID)
    stack(B, [(3.6, 2.7, 1.3, 9.15), (3.9, 3.0, 1.5, 9.35), (3.9, 3.0, 1.5, 9.85), (3.75, 2.85, 1.4, 9.98)], lambda c, n: MAHL if n.z > 0.8 else MAH, wd, 4, 0.07); ring(B, loop_pts(3.9, 3.0, 1.5, 9.72, 4), 0.14, BRASS, mt, 4)
    turned(B, [(0.001, 0.02), (0.85, 0.02), (0.95, 0.12), (0.4, 0.14), (0.42, 0.3), (0.62, 0.9), (0.55, 0.9), (0.4, 0.7), (0.001, 0.7)], 10, lambda i, k: hx("#4A2C1C") if k == 7 else hx("#EFE9DA"), mt, T(-1.9, 0.9, 9.96))
    grab(B, lambda: rbeam(B, (0, 0, 0), (2.4, 1.7, 0.12), 0.04, hx("#E6DFC8"), mt), T(1.5, -0.6, 10.04) @ Rz(0.35))
    B.finish("lib_rb1_seat_mi1", ao=0.34, top=0.24)


# ---- the concentrate vat --------------------------------------------------------------------------------------------------------
@model
def lib_i9_vat_mi1():   # x -10.04 .. 14.00, y +-10.04, z 0 .. 35.20 (the pipe leaves along +X at z 34; vertex colours carry it in the cutscene)
    K[0] = 0.75; B = Builder(); mt, = mats(B, "metal"); ST, SD, PIP = hx("#7E868C"), hx("#4E555C"), hx("#4A4250"); HZ = hx("#D8A62C")
    turned(B, [(0.001, 0), (9.0, 0), (9.05, 0.3), (9.05, 1.2), (8.7, 1.6), (8.2, 1.7)], 20, SD, mt, ID)
    for k in range(10): bolt(B, (math.cos(k * tau / 10 + 0.15) * 8.6, math.sin(k * tau / 10 + 0.15) * 8.6, 1.55), (0, 0, 1), 0.34, ALU, mt)
    prof = [(8.0, 1.6), (8.0, 3.9), (8.34, 4.1), (8.34, 4.7), (8.0, 4.9), (8.0, 11.9), (8.34, 12.1), (8.34, 12.7), (8.0, 12.9), (8.0, 19.9), (8.34, 20.1), (8.34, 20.7), (8.0, 20.9), (7.9, 22.9), (7.1, 24.4), (5.6, 25.3), (3.2, 25.8), (3.0, 27.0), (0.001, 27.0)]
    lathe(B, prof, 20, lambda i, k: ALU if k in (1, 2, 3, 5, 6, 7, 9, 10, 11) else SD if k > 13 else ST, mt)
    for z in (4.4, 12.4, 20.4):
        for k in range(12): bolt(B, (math.cos(k * tau / 12) * 8.32, math.sin(k * tau / 12) * 8.32, z), (math.cos(k * tau / 12), math.sin(k * tau / 12), 0), 0.24, hx("#5A6268"), mt)
    # the sight glass: a round-ended frame, violet concentrate with a bright line where it stands, brass cocks at each end
    panel(B, (0, -8.0, 12.2), (1, 0, 0), (0, 0, 1), 4.2, 14.6, 1.7, 0.55, SD, mt, n=3)
    turned(B, [(1.15, 0), (1.15, 8.2)], 10, hx("#8A48DA"), mt, T(0, -8.05, 6.6)); turned(B, [(1.18, 0), (1.18, 0.7)], 10, hx("#E2B8FF"), mt, T(0, -8.05, 14.4)); turned(B, [(1.15, 0), (1.15, 2.9)], 10, hx("#2A2236"), mt, T(0, -8.05, 15.1))
    for z in (5.7, 17.7): turned(B, [(1.5, 0), (1.6, 0.2), (1.6, 0.9), (1.4, 1.1), (0.001, 1.15)], 10, BRASS, mt, T(0, -8.1, z)); knob(B, (1.5, -8.4, z + 0.5), (1, -0.2, 0), 0.42, 0.7, RED, mt, 7)
    for k in range(3): rbeam(B, (0, -9.22, 8.2 + k * 2.6), (1.5, 0.14, 0.2), 0.03, CREAM, mt)
    # the pressure dial, painted in geometry (no pictures in the cutscene)
    d = Vector((0.57, -0.82, 0)).normalized(); c = d * 8.0 + Vector((0, 0, 17.0)); turned(B, [(0.6, 0), (0.6, 0.5), (1.9, 0.6), (1.9, 1.0), (1.7, 1.12), (1.62, 0.95), (0.001, 0.95)], 16, lambda i, k: CREAM if k == 5 else CHROME, mt, fr(c, d)); e = d.cross(Z); o = c + d * 1.02
    B.quad([o - Z * 0.35, o - e * 0.18, o + Z * 1.25 + e * 0.6, o + e * 0.18], RED, mt)
    # the walkway: an eight-cornered grating with a kick plate and a hand rail, on brackets
    oc = lambda r, z: [(math.cos(k * tau / 8 + tau / 16) * r / math.cos(tau / 16), math.sin(k * tau / 8 + tau / 16) * r / math.cos(tau / 16), z) for k in range(8)]
    fs = []; L = [[B.bm.verts.new(p) for p in P] for P in (oc(7.0, 25.7), oc(9.9, 25.7), oc(9.9, 26.25), oc(7.0, 26.25))]
    for a, b in zip(L, L[1:] + L[:1]): fs += [B.bm.faces.new([a[j], a[(j + 1) % 8], b[(j + 1) % 8], b[j]]) for j in range(8)]
    paint(B, fs, lambda c, n: hx("#6E757B") if n.z > 0.8 else SD, mt); P = oc(9.85, 26.2)
    for j in range(8):
        a, b = Vector(P[j]), Vector(P[(j + 1) % 8]); o = (a + b) / 2; o.z = 0; o.normalize()
        for i in range(1, 5): p = (a * (5 - i) + b * i) / 5; q = p - o * 2.8; strut(B, p + Z * 0.1, q + Z * 0.1, 0.2, 0.14, 0.03, ALU, mt)
        for i in range(4): p, q = a + (b - a) * i / 4, a + (b - a) * (i + 1) / 4; B.quad([p, q, q + Z * 0.95, p + Z * 0.95], HZ if i % 2 else INK, mt)
        strut(B, a, a + Z * 2.9, 0.34, 0.34, 0.1, ALU, mt); strut(B, o * 9.3 + Z * 25.6, o * 7.9 + Z * 22.6, 0.5, 0.5, 0.1, SD, mt)
    ring(B, oc(9.85, 29.05), 0.2, HZ, mt, 5); ring(B, oc(9.85, 27.8), 0.13, ALU, mt, 4)
    # the riser: flanged, bent over in one sweep, a hand wheel on its valve; the drain below
    swept(B, [(0, 0, 26.5), (0, 0, 29.5), (0, 0, 32.0), (0.9, 0, 33.6), (2.6, 0, 34.0), (5.0, 0, 34.0), (12.0, 0, 34.0)], 1.15, PIP, mt, 10, 3)
    for c, ax in (((0, 0, 26.9), (0, 0, 1)), ((0, 0, 30.6), (0, 0, 1)), ((5.2, 0, 34.0), (1, 0, 0)), ((11.2, 0, 34.0), (1, 0, 0))): turned(B, [(1.15, 0), (1.62, 0.05), (1.62, 0.65), (1.15, 0.7)], 12, ALU, mt, fr(c, ax))
    turned(B, [(1.3, 0), (1.5, 0.4), (1.5, 1.6), (1.3, 2.0)], 12, BRASS, mt, fr((7.4, 0, 34), (1, 0, 0))); rod(B, (8.4, -1.2, 34), (8.4, -2.8, 34), 0.28, 6, CHROME, mt); torus(B, (8.4, -2.9, 34), 1.15, 0.2, 12, 5, RED, mt, axis=(0, 1, 0))
    for k in range(2): a = k * pi / 2 + 0.4; e = Vector((math.cos(a), 0, math.sin(a))) * 1.1; rod(B, Vector((8.4, -2.9, 34)) + e, Vector((8.4, -2.9, 34)) - e, 0.13, 4, RED, mt)
    rod(B, (7.2, 2.0, 3.0), (14.0, 2.0, 3.0), 1.0, 10, PIP, mt, caps=True)
    for x in (8.0, 12.6): turned(B, [(1.0, 0), (1.45, 0.05), (1.45, 0.6), (1.0, 0.65)], 12, ALU, mt, fr((x, 2, 3), (1, 0, 0)))
    turned(B, [(0.75, 0), (0.75, 0.9), (0.5, 1.0)], 8, BRASS, mt, T(10.6, 2, 3.8)); strut(B, (10.6, 2, 5.0), (10.6, -0.4, 5.3), 0.4, 0.22, 0.08, RED, mt)
    B.finish("lib_i9_vat_mi1", ao=0.34, top=0.24, bounce=0.06)


# ---- the league's data bank -----------------------------------------------------------------------------------------------------
@model
def lib_fame_databank_mi1():   # x +-8, y +-7, z 0 .. 68 (lit face -Y)
    B = Builder(); st, mt, dc = mats(B, "stone", "metal", "decal"); MA, MD, SL, SK, BZ = hx("#E9E2D2"), hx("#B9AF9C"), hx("#4A5566"), hx("#252B34"), hx("#B8803E")
    stack(B, [(8.0, 7.0, 0.9, 0), (8.0, 7.0, 0.9, 1.5), (7.6, 6.6, 0.8, 2.0), (7.75, 6.75, 0.8, 2.6), (7.2, 6.2, 0.7, 3.6), (7.2, 6.2, 0.7, 4.2)], lambda c, n: MD if c.z < 1.8 else MA, st, 3, 0.05)
    stack(B, [(6.9, 5.9, 1.0, 4.1), (6.9, 5.9, 1.0, 61.9)], SL, mt, 3, 0.02)
    stack(B, [(7.2, 6.2, 0.7, 61.6), (7.2, 6.2, 0.7, 62.2), (7.9, 6.9, 0.8, 63.0), (8.0, 7.0, 0.9, 63.4), (8.0, 7.0, 0.9, 64.0), (7.5, 6.5, 0.9, 64.4)], MA, st, 3, 0.05)
    # the lit face: eight drawers in a sunk frame, each a field of lamps, a pull and a stud
    panel(B, (0, -5.88, 33), (1, 0, 0), (0, 0, 1), 11.9, 55.6, 0.7, 0.6, BZ, mt, glass=mt, fw=0.6, gcol=SK)
    for k in range(8):
        z = 9.15 + k * 6.82; panel(B, (0, -5.98, z), (1, 0, 0), (0, 0, 1), 10.3, 6.2, 0.4, 0.42, hx("#39434F"), mt)
        decal(B, (-0.9, -6.42, z + 0.35), (1, 0, 0), (0, 0, 1), 7.5, 4.5, (3, 3, 6, 3, 3, 1, 3, 3)[k], dc, crop=(0, 0.0, 1, 0.75) if k % 3 else (0, 0.25, 1, 1)); handle(B, (3.85, -6.38, z - 1.7), (3.85, -6.38, z + 1.9), (0, -0.5, 0), 0.17, BZ, mt, 5)
        knob(B, (4.55, -6.36, z - 2.3), (0, -1, 0), 0.2, 0.2, (GREENL, AMBER, GREENL, RED)[k % 4], mt, 6); decal(B, (-2.9, -6.42, z - 2.45), (1, 0, 0), (0, 0, 1), 3.2, 0.8, 4, dc, crop=(0.05, 0.42, 0.95, 0.68))
    for s in (-1, 1):                                                                                           # bronze half columns on the front corners, turned bases and heads; vents and a cable run at the sides
        turned(B, [(1.0, 0), (1.05, 0.7), (0.72, 1.1), (0.85, 1.6), (0.6, 2.1), (0.6, 27), (0.75, 27.3), (0.75, 28.1), (0.6, 28.4), (0.6, 54.6), (0.85, 55.2), (0.72, 55.7), (1.05, 56.3), (1.05, 57.6)], 10, BZ, mt, T(s * 6.6, -5.75, 4.1), uvv=0.05)
        for z in (15, 33, 51):
            panel(B, (s * 6.85, 0.6, z), (0, s, 0), (0, 0, 1), 6.6, 13.5, 0.6, 0.35, mul(SL, 1.3), mt); decal(B, (s * 7.215, 0.6, z), (0, s, 0), (0, 0, 1), 5.2, 5.2, 7, dc)
            for q in (-5.2, -4.2, 4.2, 5.2): rbeam(B, (s * 7.2, 0.6, z + q), (0.3, 5.0, 0.4), 0.08, SK, mt, "y", 0.05)
        for k in range(2): x = s * (6.0 - k * 0.9); rail(B, [(x, 6.0, 4.2), (x, 6.25, 6), (x, 6.25, 60), (x, 6.0, 61.8)], 0.3, (hx("#3E8A96"), INK)[k], mt, 6)
    # the crown: a glass drum with a bright core in a bronze ring
    turned(B, [(5.6, 0), (5.6, 0.5), (5.1, 0.7), (5.1, 0.9)], 18, BZ, mt, T(0, 0, 64.3)); turned(B, [(4.7, 0), (4.95, 0.6), (4.95, 1.2), (4.6, 1.7)], 18, lambda i, k: hx("#BFF6F0") if i % 3 else hx("#5CC8C4"), mt, T(0, 0, 65.0)); turned(B, [(5.3, 0), (5.3, 0.4), (3.4, 1.0), (1.2, 1.25), (0.001, 1.4)], 18, BZ, mt, T(0, 0, 66.6))
    B.finish("lib_fame_databank_mi1", ao=0.32, top=0.2)


# ---- the crashed ship's console ----------------------------------------------------------------------------------------------------
@model
def lib_aerie_console_mi1():   # x -13.37 .. 13.28, y -6.50 .. 15.45, z -1.75 .. 8.70 (the lit screen looks up from (0, -3, 8.6))
    B = Builder(); mt, dc, cl = mats(B, "metal", "decal", "cloth"); PE, GU, GO = hx("#E4E6E2"), hx("#4C545E"), hx("#C8A050"); SA = hx("#DDBB88")
    # the body: a rounded gunmetal housing under a pearl shell that wraps over the front edge
    def prof(q): return [(-5.9 + q, 0.0), (-6.1 + q, 2.6), (-6.4 + q, 5.6), (-6.45 + q, 6.9), (-6.0 + q, 7.7 - q), (-5.0, 7.95 - q), (1.2, 8.3 - q), (2.0, 8.0 - q), (2.5, 7.0 - q), (6.0, 6.8 - q), (6.9 - q, 6.2 - q), (7.0 - q, 0.0)]
    loft(B, [[(x, y, z) for y, z in prof(q)] for x, q in ((-9.95, 0.7), (-9.6, 0.12), (-9.2, 0), (9.2, 0), (9.6, 0.12), (9.95, 0.7))], lambda c, n: PE if c.z > 5.5 and c.y < 2.2 else GU, mt, sharp=0.5)
    # the screen in its deep rounded bezel, a crack running over it
    up = Vector((0, 6.2, 0.35)).normalized(); n = Vector((1, 0, 0)).cross(up); c = Vector((0, -2.5, 8.24)); f0 = set(B.bm.faces)
    panel(B, c, (1, 0, 0), up, 15.6, 6.3, 1.0, 0.42, hx("#2E343C"), mt, glass=dc, fw=0.85, n=3); f = [q for q in B.bm.faces if q not in f0 and q.material_index == dc][0]; B.facecol[f] = WHITE
    for l in f.loops: q = l.vert.co - c; l[B.uv].uv = (0.256 + (q.x / 13.9 + 0.5) * 0.238, 0.012 + (q.dot(up) / 4.6 + 0.5) * 0.476 * 0.62)
    CR = [(-6.7, 1.1), (-4.6, 0.3), (-3.9, 1.0), (-2.2, -0.5), (-1.0, -0.2), (0.4, -1.9)]
    for a, b in zip(CR, CR[1:]): p, q = c + Vector((a[0], 0, 0)) + up * a[1] + n * 0.1, c + Vector((b[0], 0, 0)) + up * b[1] + n * 0.1; o = up * 0.07; B.quad([p - o, q - o * 0.6, q + o * 0.6, p + o], hx("#DDF6F2"), mt)
    # a row of keys behind it, two levers, side vents, plates along the front
    for k in range(7):
        x = -7.2 + k * 2.05; h = 0.14 if k == 4 else 0.42; rbeam(B, (x, 4.4, 6.85 + h / 2), (1.6, 1.5, h), 0.16, (hx("#6FD8D0"), GO, hx("#6FD8D0"), CREAM, RED, hx("#6FD8D0"), GO)[k], mt)
    for x in (7.6, 8.4): e = Vector((x + 0.25, 3.7 + (x > 8) * 1.2, 8.2)); strut(B, (x, 4.4, 6.6), e, 0.2, 0.2, 0.05, CHROME, mt); ball(B, e, (0.34, 0.34, 0.34), INK, mt)
    for s in (-1, 1):
        for k in range(4): rbeam(B, (s * 9.9, 1.0, 1.8 + k * 1.0), (0.35, 5.6, 0.5), 0.12, INK, mt, "y", 0.06)
    for x in (-6.6, -2.2, 2.2, 6.6): panel(B, (x, -6.05, 2.9), (1, 0, 0), (0, -0.1, 1), 3.9, 4.0, 0.5, 0.22, mul(GU, 1.35), mt)
    decal(B, (6.6, -6.29, 3.0), (1, 0, 0), (0, -0.1, 1), 2.4, 1.7, 5, dc); dial(B, (-6.6, -6.22, 3.0), (0, -1, -0.1), (0, 0, 1), 0.95, mt, dc, GO); decal(B, (-2.2, -6.29, 3.0), (1, 0, 0), (0, -0.1, 1), 2.6, 2.4, 7, dc)
    # a torn-off cover leaning on its right side, the loom it uncovered
    grab(B, lambda: (rbeam(B, (0, 0, 0), (0.4, 4.6, 4.4), 0.12, PE, mt, "y", 0.12), [bolt(B, (0.2, a, b), (1, 0, 0), 0.22, GO, mt) for a in (-1.9, 1.9) for b in (-1.8, 1.8)]), T(11.6, 2.6, 1.9) @ Ry(0.42) @ Rz(0.15) @ Rx(0.2))
    for k, (c0, e) in enumerate(((RED, 0), (hx("#6FD8D0"), 1.1), (HAZY, 2.1))): swept(B, [(9.4, -3.6 + e, 4.4), (10.8, -3.9 + e, 4.6), (11.9, -4.2 + e * 0.8, 2.6), (11.4 + k * 0.5, -4.9 + e * 0.7, 0.6), (12.7, -5.2 + e * 1.2, 0.35)], 0.2, c0, mt, 5)
    # the sand that has blown up behind it and round one foot
    drift(B, 0, 9.6, 12.4, 5.5, 5.3, SA, mt, 3.0, 20, 6); drift(B, -10.2, -2.6, 2.8, 3.4, 1.6, SA, mt, 8.0, 12, 4)
    B.quad([(-9, 5, -1.7), (9, 5, -1.7), (9, 10, -1.7), (-9, 10, -1.7)], mul(SA, 0.8), cl)
    B.finish("lib_aerie_console_mi1", ao=0.32, top=0.25, bounce=0.05)


# ---- the mine's conveyor --------------------------------------------------------------------------------------------------------------
@model
def lib_i9_conveyor_mi1():   # x +-30, y -13.80 .. 5.64, z 0 .. 11.67 (belt top 7.7; vertex colours carry it in the cutscene)
    B = Builder(); mt, wd = mats(B, "metal", "wood"); FR, SD, BELT = hx("#5E5468"), hx("#4A5056"), hx("#33302E"); HZ = hx("#D8A62C"); rnd = random.Random(SEEDMI + 11)
    for s in (-1, 1):                                                                                          # rolled channels: a web with two lips
        rbeam(B, (0, s * 5.15, 6.4), (57.6, 0.4, 2.0), 0.1, FR, mt)
        for z in (5.5, 7.35): rbeam(B, (0, s * 5.3, z), (57.8, 0.62, 0.3), 0.1, mul(FR, 1.3), mt)
        for x in range(-24, 25, 12): knob(B, (x, s * 5.36, 6.4), (0, s, 0), 0.6, 0.26, BRASS, mt, 8)
    for n_ in range(6):                                                                                        # splayed legs with feet, tied across
        x = -25 + n_ * 10
        for s in (-1, 1): strut(B, (x, s * 4.6, 5.6), (x, s * 4.75, 0.5), 0.9, 0.7, 0.18, SD, mt); turned(B, [(1.0, 0), (0.95, 0.35), (0.45, 0.55)], 8, IRON, mt, T(x, s * 4.6, 0))
        rbeam(B, (x, 0, 1.7), (0.6, 9.4, 0.55), 0.12, SD, mt, "y", 0.05)
    # the belt: one loop round two end drums, sagging a little between the rollers it runs on
    P = [(-26.8 + 53.6 * i / 14, 7.66 - 0.10 * (i % 2)) for i in range(15)] + [(27.3 + math.sin(a) * 1.75, 5.9 + math.cos(a) * 1.75) for a in (0.5, 1.1, 1.7, 2.3, 2.9)] + [(9, 4.0), (-9, 4.0)] + [(-27.3 - math.sin(a) * 1.75, 5.9 + math.cos(a) * 1.75) for a in (2.9, 2.3, 1.7, 1.1, 0.5)]
    V = [[B.bm.verts.new((x, y, z)) for x, z in P] for y in (-4.45, 4.45)]; m = len(P); paint(B, [B.bm.faces.new([V[0][i], V[0][(i + 1) % m], V[1][(i + 1) % m], V[1][i]]) for i in range(m)], lambda c, n: BELT if int((c.x + 60) / 3.83) % 2 else mul(BELT, 1.1), mt, 0.05, 1.0)
    for s in (-1, 1):
        turned(B, [(0.001, 0), (1.62, 0), (1.62, 9.0), (0.001, 9.0)], 10, STEEL, mt, T(s * 27.3, -4.5, 5.9) @ Rx(-pi / 2)); rod(B, (s * 27.3, -5.55, 5.9), (s * 27.3, 5.55, 5.9), 0.5, 7, IRON, mt, caps=True)
        rbeam(B, (s * 28.6, 5.25, 6.4), (2.4, 0.6, 2.4), 0.3, SD, mt); rbeam(B, (s * 28.6, -5.25, 6.4), (2.4, 0.6, 2.4), 0.3, SD, mt)
        for j in range(4): rbeam(B, (s * 29.45, -5.4, 8.0 + j * 0.82), (0.95, 0.42, 0.8), 0.1, INK if j % 2 else HZ, mt, "z", 0.02)       # end posts
        rail(B, [(s * 29.4, -5.4, 11.0), (s * 29.4, -4.9, 11.45), (s * 29.4, 4.9, 11.45), (s * 29.4, 5.3, 11.1), (s * 29.4, 5.3, 7)], 0.2, HZ, mt, 5)
    for i in range(6): rod(B, (-22.5 + i * 9, -4.7, 6.9), (-22.5 + i * 9, 4.7, 6.9), 0.55, 6, ALU, mt)
    # a low guard along the far side, the motor under the belt with its gear case and fins
    rbeam(B, (0, 5.0, 8.3), (56, 0.24, 1.1), 0.05, mul(FR, 1.15), mt)
    turned(B, [(0.001, 0), (1.3, 0.1), (1.55, 0.5), (1.55, 4.6), (1.3, 5.0), (0.9, 5.1), (0.9, 5.8), (0.001, 5.8)], 10, hx("#3E6A5A"), mt, T(17.0, -1.2, 2.9) @ Ry(pi / 2)); rbeam(B, (24.0, -1.2, 3.3), (2.8, 3.0, 3.0), 0.6, hx("#345A4C"), mt, "x", 0.3)
    for k in range(4): torus(B, (18.0 + k * 0.95, -1.2, 2.9), 1.55, 0.18, 10, 4, hx("#4E8270"), mt, axis=(1, 0, 0))
    # the attendant's side: duck boards on bearers, a control post with a stop button, a pull cord down the length
    for x in (-24, -8, 8, 24): rbeam(B, (x, -10.0, 0.45), (1.0, 7.0, 0.85), 0.15, OAKD, wd, "y", 0.1, 0.07)
    for k in range(4): rbeam(B, (rnd.uniform(-0.4, 0.4), -12.9 + k * 1.95, 1.1), (55 + rnd.uniform(-1, 1), 1.75, 0.5), 0.12, (OAK, hx("#96683A"), OAKL, OAK)[k], wd, "x", 0.1, 0.05)
    rail(B, [(-10, -6.3, 1.3), (-10, -6.3, 8.2), (-10, -6.5, 9.0)], 0.35, SD, mt, 6)
    grab(B, lambda: (stack(B, [(1.7, 1.0, 0.35, -0.4), (1.8, 1.1, 0.4, 0), (1.8, 1.1, 0.4, 0.75), (1.6, 0.9, 0.35, 0.95)], hx("#7C868C"), mt, 2), turned(B, [(0.55, 0), (0.55, 0.15), (0.3, 0.2), (0.3, 0.35), (0.62, 0.42), (0.5, 0.75), (0.001, 0.82)], 9, RED, mt, T(-0.8, 0, 0.94)), knob(B, (0.45, -0.3, 0.94), (0, 0, 1), 0.28, 0.25, GREENL, mt, 6), knob(B, (1.05, 0.25, 0.94), (0, 0, 1), 0.24, 0.25, AMBER, mt, 6)), T(-10, -6.75, 9.2) @ Rx(0.45))
    rod(B, (-27, -5.75, 8.1), (27, -5.75, 8.1), 0.09, 4, RED, mt)
    for x in (-18, 0, 18): rod(B, (x, -5.3, 7.4), (x, -5.75, 8.1), 0.14, 5, ALU, mt)
    # gold crystals riding the belt: leaning six-sided points in little clumps
    for k in range(7):
        x, y = -24 + k * 8 + rnd.uniform(-1.4, 1.4), rnd.uniform(-2.2, 2.2)
        for q in range(3 if k % 2 else 2):
            h, r = rnd.uniform(2.0, 3.6) * (1 - q * 0.25), rnd.uniform(0.75, 1.15) * (1 - q * 0.18); d = Vector((rnd.uniform(-0.55, 0.55), rnd.uniform(-0.5, 0.5), 1)); c = hx(("#F2B83A", "#FFD66A", "#E89A2C")[(k + q) % 3])
            turned(B, [(r * 0.8, -0.3), (r, h * 0.55), (r * 0.12, h), (0.001, h * 1.02)], 6, lambda i, kk: mul(c, 0.82 + 0.16 * (i % 3)), mt, fr((x + rnd.uniform(-0.9, 0.9) * (q > 0), y + rnd.uniform(-1, 1) * (q > 0), 7.75), d) @ Rz(rnd.uniform(0, 1)))
    B.finish("lib_i9_conveyor_mi1", ao=0.32, top=0.22, bounce=0.06)


# ---- the stone bench ------------------------------------------------------------------------------------------------------------------
@model
def lib_stone_bench_mi1():   # x +-10, y +-3.2, z 0 .. 5.80 (the seat)
    B = Builder(); st, = mats(B, "stone"); LI, LD, IN, SUN = hx("#E2D6BC"), hx("#BBAA8A"), hx("#96764E"), hx("#EBCB84")
    # the seat: a moulded slab (bead, hollow, rounded lip), a sunk panel with a worn dip where people sit
    stack(B, [(8.7, 2.45, 0.35, 4.0), (8.8, 2.55, 0.4, 4.25), (9.2, 2.75, 0.45, 4.42), (9.3, 2.85, 0.5, 4.62), (9.75, 3.0, 0.6, 4.8), (10.0, 3.2, 0.7, 5.05), (10.0, 3.2, 0.7, 5.45), (9.8, 3.02, 0.65, 5.72), (9.4, 2.66, 0.5, 5.8), (9.2, 2.46, 0.4, 5.78), (9.12, 2.38, 0.35, 5.62)], lambda c, n: LD if c.z < 4.5 else LI, st, 3, 0.06, caps=(True, False))
    nx, ny = 14, 2; w, d = 9.12, 2.38; G = [[B.bm.verts.new((-w + 2 * w * i / nx, -d + 2 * d * j / ny, 5.60 - 0.07 * (math.sin(pi * i / nx) * (j == 1)))) for i in range(nx + 1)] for j in range(ny + 1)]
    paint(B, [B.bm.faces.new([G[j][i], G[j][i + 1], G[j + 1][i + 1], G[j + 1][i]]) for j in range(ny) for i in range(nx)], IN, st, 0.06)
    # carved in it, standing up to the rim: a sun in the middle, a lozenge either side, two ribs
    for x in (-3.15, 3.15): rbeam(B, (x, 0, 5.62), (0.42, 4.75, 0.3), 0.08, LI, st, "y", 0.05, 0.06)
    turned(B, [(1.02, -0.1), (1.0, 0.1), (0.82, 0.2), (0.62, 0.14), (0.4, 0.22), (0.001, 0.25)], 14, SUN, st, T(0, 0, 5.55))
    for k in range(12):
        a = k * tau / 12; L = 1.02 if k % 2 else 1.42; u = Vector((math.cos(a), math.sin(a), 0)); v = Vector((-u.y, u.x, 0)); c = Vector((0, 0, 5.52)); b0, b1, tp, md = c + u * 1.1 - v * 0.27, c + u * 1.1 + v * 0.27, c + u * (1.0 + L * 0.9), c + u * 1.28 + Vector((0, 0, 0.24))
        paint(B, [B.bm.faces.new([B.bm.verts.new(p) for p in q]) for q in ((b0, tp, md), (tp, b1, md), (b1, b0, md))], SUN if k % 2 else LI, st, 0.06)
    for x in (-6.15, 6.15):
        for (p, q, z0, z1, cc) in ((2.3, 1.5, 5.5, 5.74, LI), (1.35, 0.86, 5.7, 5.79, IN)):
            O = [(x - p, 0), (x, -q), (x + p, 0), (x, q)]; loft(B, [[(a, b, z0) for a, b in O], [(x + (a - x) * 0.80, b * 0.80, z1) for a, b in O]], cc, st, (False, True), 0.06)
        turned(B, [(0.36, 0), (0.3, 0.05), (0.001, 0.08)], 8, SUN, st, T(x, 0, 5.72))
    # the legs: cut scrolls with a coiled volute on both outer faces, standing on moulded feet
    half = [(1.15, 0.55), (1.75, 0.75), (2.0, 1.15), (1.72, 1.6), (1.3, 1.95), (1.22, 2.5), (1.42, 3.0), (1.95, 3.3), (2.4, 3.65), (2.45, 4.1)]
    for s in (-1, 1):
        x = s * 7.6; stack(B, [(1.45, 2.5, 0.25, 0.0), (1.45, 2.5, 0.25, 0.32), (1.3, 2.3, 0.25, 0.5), (1.15, 2.0, 0.2, 0.62)], LD, st, 2, 0.06, off=(x, 0))
        grab(B, lambda: prism(B, half + [(-a, b) for a, b in half[::-1]], x - 1.1, x + 1.1, 0.16, LI, st, 0.06), SW)
        for t in (-1, 1):
            for (yc, zc, r, sg) in ((1.72, 3.55, 0.62, 1), (1.45, 1.12, 0.46, -1)): rail(B, [(x + s * 1.1, t * (yc + math.cos(a * sg) * r * (1 - a / 11)), zc + math.sin(a * sg) * r * (1 - a / 11)) for a in [k * 0.9 for k in range(9)]], 0.13, LD, st, 4)
        turned(B, [(0.72, 0), (0.7, 0.16), (0.5, 0.26), (0.36, 0.18), (0.001, 0.3)], 12, SUN, st, fr((x + s * 1.08, 0, 2.35), (s, 0, 0)))
    stack(B, [(6.6, 0.34, 0.2, 1.62), (6.6, 0.55, 0.25, 1.85), (6.6, 0.55, 0.25, 2.3), (6.6, 0.34, 0.2, 2.52)], LD, st, 2, 0.06); turned(B, [(0.001, 0), (0.75, 0.02), (0.75, 0.15), (0.45, 0.28), (0.001, 0.32)], 12, LI, st, fr((0, -0.5, 2.07), (0, -1, 0)))
    B.finish("lib_stone_bench_mi1", ao=0.40, top=0.24)


@model
def lib_stone_bench_lod_mi1():   # the far version: the same outline and picture, a quarter of the faces
    B = Builder(); st, = mats(B, "stone"); LI, LD, IN, SUN = hx("#E2D6BC"), hx("#BBAA8A"), hx("#96764E"), hx("#EBCB84")
    stack(B, [(8.8, 2.55, 0.4, 4.0), (9.3, 2.85, 0.5, 4.6), (10.0, 3.2, 0.7, 5.05), (10.0, 3.2, 0.7, 5.5), (9.4, 2.66, 0.5, 5.8), (9.12, 2.38, 0.35, 5.62)], lambda c, n: IN if n.z > 0.9 and c.z < 5.7 else LD if c.z < 4.5 else LI, st, 1, 0.06)
    for x in (-3.15, 3.15): B.quad([(x - 0.2, -2.38, 5.7), (x + 0.2, -2.38, 5.7), (x + 0.2, 2.38, 5.7), (x - 0.2, 2.38, 5.7)], LI, st)
    P = [(math.cos(k * tau / 16) * (1.9 if k % 2 else 1.1), math.sin(k * tau / 16) * (1.9 if k % 2 else 1.1), 5.7) for k in range(16)]; paint(B, [B.bm.faces.new([B.bm.verts.new(q) for q in (P[k], P[(k + 1) % 16], (0, 0, 5.78))]) for k in range(16)], SUN, st, 0.06)
    for x in (-6.15, 6.15):
        O = [(x - 2.1, 0), (x, -1.35), (x + 2.1, 0), (x, 1.35)]; B.quad([(a, b, 5.68) for a, b in O], LI, st); B.quad([(x + (a - x) * 0.55, b * 0.55, 5.74) for a, b in O], IN, st)
    half = [(1.15, 0.55), (2.0, 1.15), (1.3, 1.95), (1.3, 2.8), (2.4, 3.65), (2.45, 4.1)]
    for s in (-1, 1):
        x = s * 7.6; stack(B, [(1.45, 2.5, 0.25, 0.0), (1.45, 2.5, 0.25, 0.32), (1.15, 2.0, 0.2, 0.62)], LD, st, 1, 0.06, off=(x, 0)); grab(B, lambda: prism(B, half + [(-a, b) for a, b in half[::-1]], x - 1.1, x + 1.1, 0.16, LI, st, 0.06), SW)
        turned(B, [(0.72, 0), (0.5, 0.26), (0.001, 0.3)], 8, SUN, st, fr((x + s * 1.08, 0, 2.35), (s, 0, 0)))
    rbeam(B, (0, 0, 2.07), (13.2, 1.05, 0.9), 0.25, LD, st, "x", 0.1, 0.06)
    B.finish("lib_stone_bench_lod_mi1", ao=0.40, top=0.24)


# ==== the second set =========================================================================================================
IRN, IRD, GLOW, GLOWD = hx("#3C4046"), hx("#26292D"), hx("#FFE09A"), hx("#FACF7C")
def lantern_mi(B, x, y, top, bot, r, mt, seg=8):
    """a round lantern between top and bot: a stepped cap with a chimney, a bellied warm glass with a flame, four guard wires, a drip cup"""
    h = top - bot; M = T(x, y, bot)
    turned(B, [(0.001, 0), (r * 0.30, h * 0.02), (r * 0.22, h * 0.08), (r * 0.85, h * 0.12), (r, h * 0.17), (r * 0.98, h * 0.22), (r * 0.80, h * 0.23)], seg, IRN, mt, M)
    turned(B, [(r * 0.70, h * 0.22), (r * 0.86, h * 0.36), (r * 0.86, h * 0.52), (r * 0.70, h * 0.68)], seg, lambda i, k: GLOW if k == 1 else GLOWD, mt, M)
    turned(B, [(r * 0.76, h * 0.67), (r * 1.36, h * 0.70), (r * 1.30, h * 0.75), (r * 0.72, h * 0.87), (r * 0.40, h * 0.89), (r * 0.40, h * 0.96), (r * 0.52, h * 0.97), (0.001, h)], seg, lambda i, k: IRD if k > 2 else IRN, mt, M)
    for k in range(4): a = k * pi / 2 + pi / 4; rail(B, [(x + math.cos(a) * r * q, y + math.sin(a) * r * q, bot + h * z) for q, z in ((0.90, 0.2), (1.03, 0.44), (0.90, 0.69))], r * 0.085, IRN, mt, 3)

@model
def lib_lantern_post_mi1():   # x -2.38 .. 2.75, y -7.90 .. 2.09, z -0.03 .. 25.60 (the light hangs at y -6.2, z 14 - 20; many stand in one place: kept light)
    B = Builder(); wd, mt, st = mats(B, "wood", "metal", "stone"); rnd = random.Random(SEEDMI + 21); W1, W2 = hx("#8A5C36"), hx("#6E4628")
    rows = []                                                                                                    # the post: hewn, eight-sided, a slight taper and lean of the axe
    for z, q in ((0.3, 1.02), (0.9, 1.1), (1.5, 0.98), (9.0, 0.92), (17.0, 0.9), (23.2, 0.86), (23.8, 0.86)): rows.append([(x * q + 0.05 * math.sin(z), y * q + 0.04 * math.cos(z * 1.3), z) for x, y in tube(0.92, 0.92, 0.34, 1)])
    fs = loft(B, rows, lambda c, n: W2 if abs(n.x) > 0.8 else W1, wd, s=0.09); grain(B, fs)
    stack(B, [(1.05, 1.05, 0.2, 23.7), (1.2, 1.2, 0.25, 23.95), (1.2, 1.2, 0.25, 24.35), (0.75, 0.75, 0.2, 24.75)], W1, wd, 1, 0.09); turned(B, [(0.62, 0), (0.7, 0.15), (0.35, 0.45), (0.001, 0.95)], 6, IRN, mt, T(0, 0, 24.65))
    for z in (4.6, 18.6): stack(B, [(1.0, 1.0, 0.36, z), (1.06, 1.06, 0.38, z + 0.1), (1.06, 1.06, 0.38, z + 0.6), (1.0, 1.0, 0.36, z + 0.7)], IRN, mt, 1); bolt(B, (0, -1.05, z + 0.35), (0, -1, 0), 0.24, STEEL, mt)
    # the foot: five field stones packed round it
    for k in range(5):
        a = k * tau / 5 + 0.5; r = rnd.uniform(0.75, 1.0); v0 = set(B.bm.verts); ball(B, (math.cos(a) * 1.36 + (0.45 if k == 4 else 0), math.sin(a) * 1.05, 0.42), (1.15 * r, 0.95 * r, 0.85 * r), hx(("#A89C84", "#928670", "#B4A890")[k % 3]), st, 6)
        for v in B.bm.verts:
            if v not in v0: v.co += Vector([noise.noise(v.co * 0.9 + Vector((k * 7, j * 5, 0))) * 0.28 for j in range(3)]); v.co.z = max(-0.03, v.co.z)
    # the bracket: a swan neck with a scroll under it
    swept(B, [(0, -0.85, 20.7), (0, -2.0, 22.6), (0, -4.2, 23.0), (0, -5.8, 22.3), (0, -6.2, 21.2)], 0.25, IRN, mt, 5, 2); rail(B, [(0, -0.9, 18.9), (0, -2.2, 19.4), (0, -3.5, 20.7), (0, -4.0, 22.1), (0, -3.4, 22.5), (0, -3.0, 21.9)], 0.17, IRN, mt, 4)
    torus(B, (0, -6.2, 20.75), 0.5, 0.13, 8, 3, IRN, mt, axis=(1, 0, 0)); lantern_mi(B, 0, -6.2, 20.4, 13.9, 1.28, mt)
    B.finish("lib_lantern_post_mi1", ao=0.30, top=0.25, bounce=0.12)


def ore_cart(B, full):
    """a mine tub: rolled lip, curved riveted sides, cast wheels in a sprung frame, a brake lever, hook couplings"""
    mt, = mats(B, "rusty"); rnd = random.Random(SEEDMI + 22); TU, TD, RU = hx("#727C86"), hx("#4C545C"), hx("#A05A36"); z0, z1 = 4.6, 12.0
    P = [(6.4, 3.9, 1.0, z0 - 0.05), (6.65, 4.15, 1.1, z0 + 0.35), (7.35, 4.6, 1.1, z0 + 3.4), (7.85, 4.9, 1.1, z1 - 0.7), (8.15, 5.15, 1.2, z1 - 0.45), (8.15, 5.15, 1.2, z1 + 0.05), (7.9, 4.95, 1.1, z1 + 0.25), (7.55, 4.65, 1.0, z1 + 0.05), (7.1, 4.3, 1.0, z0 + 3.4), (6.3, 3.75, 0.9, z0 + 0.9)]
    fs = stack(B, P, lambda c, n: hx("#2C2A2A") if n.z > 0.9 and c.z < 7 else TU, mt, 2, 0.05)
    for f in fs:
        c = f.calc_center_median(); inside = c.x * f.normal.x + c.y * f.normal.y < 0
        B.facecol[f] = hx("#34302E") if inside or (f.normal.z > 0.9 and c.z < 7) else hx("#9AA4AC") if c.z > z1 - 0.55 else RU if abs(f.normal.x) > 0.8 else TU
    for z, w, d in ((7.1, 7.05, 4.42), (9.6, 7.58, 4.74)):                                                       # two hoops of flat iron, pressed ribs, rivets
        ring(B, loop_pts(w, d, 1.1, z, 2), 0.26, TD, mt, 4)
    for s in (-1, 1):
        for x in (-5.4, -1.8, 1.8, 5.4): strut(B, (x * 0.93, s * 4.2, 5.3), (x, s * 5.02, 11.3), 0.55, 0.3, 0.08, TD, mt, 0.05, 0.05)
        for x in (-3.6, 0, 3.6): bolt(B, (x, s * 4.7, 7.1), (0, s, 0), 0.24, ALU, mt); bolt(B, (x, s * 5.02, 9.6), (0, s, 0), 0.24, ALU, mt)
        # the frame: a curved solebar, axle boxes on springs
        grab(B, lambda: prism(B, [(-7.4, 4.55), (-7.4, 3.4), (-6.2, 3.1), (-2.6, 3.1), (-1.6, 2.7), (1.6, 2.7), (2.6, 3.1), (6.2, 3.1), (7.4, 3.4), (7.4, 4.55)], -0.4, 0.4, 0.12, IRN, mt, 0.05), T(0, s * 3.0, 0))
        for x in (-4.9, 4.9):
            turned(B, [(0.001, -0.55), (2.1, -0.55), (2.45, -0.45), (2.45, -0.1), (2.2, 0.0), (2.2, 0.55), (1.75, 0.62), (1.65, 0.3), (0.85, 0.35), (0.7, 0.8), (0.001, 0.85)], 14, lambda i, k: hx("#8E979E") if k in (3, 4) else hx("#6A4A38") if k in (7, 8) and i % 3 == 0 else hx("#454A50"), mt, T(x, s * 4.3, 2.45) @ Rx(-s * pi / 2))
            bolt(B, (x, s * 5.15, 2.45), (0, s, 0), 0.4, BRASS, mt)
    for x in (-4.9, 4.9): rod(B, (x, -4.3, 2.45), (x, 4.3, 2.45), 0.42, 6, IRN, mt)
    for s in (-1, 1):
        rbeam(B, (s * 7.7, 0, 3.9), (0.9, 8.0, 1.3), 0.25, hx("#7A5232"), mt, "y", 0.15); rod(B, (s * 7.9, 0, 3.7), (s * 10.1, 0, 3.7), 0.36, 6, IRN, mt, caps=True); torus(B, (s * 10.3, 0, 3.7), 0.5, 0.18, 8, 4, STEEL, mt, axis=(0, 1, 0))
    # the brake lever, a painted lot plate, the maker's lamp hook
    strut(B, (0.6, -5.1, 2.9), (2.5, -5.55, 9.0), 0.42, 0.28, 0.08, IRN, mt, 0.05, 0.05); rail(B, [(2.45, -5.55, 8.8), (2.65, -5.6, 9.6), (2.75, -5.65, 10.4)], 0.34, RED, mt, 6); rbeam(B, (0.6, -4.95, 2.6), (1.4, 0.7, 1.5), 0.25, hx("#7A5232"), mt, "z", 0.1)
    panel(B, (-3.6, -4.88, 8.35), (1, 0, 0), (0, -0.13, 1), 2.6, 2.0, 0.3, 0.16, CREAM, mt); panel(B, (-3.6, -5.04, 8.35), (1, 0, 0), (0, -0.13, 1), 1.5, 0.9, 0.2, 0.06, RED, mt)
    if not full: return
    v0 = set(B.bm.verts); G = [(6.9, 4.1, 1.0, 10.9), (5.6, 3.2, 1.2, 12.0), (3.2, 1.8, 1.0, 12.9), (1.0, 0.6, 0.4, 13.1)]; stack(B, G, hx("#6E3A28"), mt, 2, 0.08, 2.0, caps=(False, True))
    for v in B.bm.verts:
        if v not in v0: v.co += Vector((0.5, 0.4, 0.5)) * noise.noise(v.co * 0.7)
    for k in range(11):
        x, y = rnd.uniform(-5.6, 5.6), rnd.uniform(-3.0, 3.0); z = 12.6 - 1.4 * (abs(x) / 5.6) ** 2 - 1.0 * (abs(y) / 3) ** 2; r = rnd.uniform(0.75, 1.25); w0 = set(B.bm.verts); ball(B, (x, y, z), (r * 1.25, r, r * 0.85), hx(("#9A5034", "#B4643E", "#7E4030")[k % 3]), mt, 5)
        for v in B.bm.verts:
            if v not in w0: v.co += Vector([noise.noise(v.co * 0.8 + Vector((k * 3, j * 9, 1))) * 0.55 for j in range(3)])
    for k in range(9):
        x, y = rnd.uniform(-4.4, 4.4), rnd.uniform(-2.2, 2.2); h, r = rnd.uniform(1.9, 3.3), rnd.uniform(0.5, 0.8); c = hx(("#F2B83A", "#FFD66A", "#E89A2C")[k % 3])
        turned(B, [(r * 0.8, -0.6), (r, h * 0.55), (r * 0.1, h), (0.001, h * 1.02)], 6, lambda i, kk: mul(c, 0.82 + 0.17 * (i % 3)), mt, fr((x, y, 12.7 - abs(x) * 0.22 - abs(y) * 0.25), (x * 0.12 + rnd.uniform(-0.3, 0.3), y * 0.16 + rnd.uniform(-0.3, 0.3), 1)))

@model
def lib_i9_orecart_mi1():   # x +-10.95, y -6.45 .. 5.40, z 0 .. 16.34 (vertex colours carry it in the cutscene)
    K[0] = 0.8; B = Builder(); ore_cart(B, True); B.finish("lib_i9_orecart_mi1", ao=0.35, top=0.25, bounce=0.04)
@model
def lib_i9_orecart_empty_mi1():   # the same, z to 12.25
    K[0] = 0.8; B = Builder(); ore_cart(B, False); B.finish("lib_i9_orecart_empty_mi1", ao=0.35, top=0.25, bounce=0.04)


@model
def lib_wt_walllamp_mi1():   # x +-1.6, y -5.80 .. 0 (the wall behind), z -4.80 .. 1.80
    B = Builder(); mt, = mats(B, "metal")
    panel(B, (0, -0.02, 0), (1, 0, 0), (0, 0, 1), 2.3, 3.6, 0.9, 0.32, IRN, mt, n=3); panel(B, (0, -0.32, 0), (1, 0, 0), (0, 0, 1), 1.5, 2.7, 0.6, 0.14, IRD, mt, n=3)
    for z in (-1.25, 1.25): bolt(B, (0, -0.42, z), (0, -1, 0), 0.24, BRASS, mt)
    swept(B, [(0, -0.4, 0.2), (0, -1.6, 1.25), (0, -3.2, 1.5), (0, -4.1, 1.05), (0, -4.2, 0.35)], 0.22, IRN, mt, 6, 3)
    rail(B, [(0, -0.4, -1.1), (0, -1.6, -1.0), (0, -2.45, -0.2), (0, -2.55, 0.75), (0, -2.0, 1.0), (0, -1.65, 0.6), (0, -1.9, 0.25)], 0.14, IRN, mt, 5); ball(B, (0, -1.95, 0.3), 0.24, BRASS, mt); torus(B, (0, -4.2, 0.12), 0.32, 0.1, 8, 4, IRN, mt, axis=(1, 0, 0))
    lantern_mi(B, 0, -4.2, -0.1, -4.8, 1.15, mt, 10)
    B.finish("lib_wt_walllamp_mi1", ao=0.10, top=0.25, bounce=0.2)


@model
def lib_i9_prism_mi1():   # x +-5.59, y -4.81 .. 6.30, z 0 .. 17.00 (the pane faces -Y; the puzzle turns the whole piece round its origin)
    K[0] = 0.85; B = Builder(); mt, wd = mats(B, "metal", "wood"); BR, BD = hx("#D2A04A"), hx("#94682C")
    for n in range(3):                                                                                           # a surveyor's tripod: twin wooden legs, brass shoes, a spreader
        a = n * tau / 3 + pi / 2; u = Vector((math.cos(a), math.sin(a), 0)); w = Vector((-u.y, u.x, 0))
        for s in (-1, 1): strut(B, u * 1.5 + w * s * 0.55 + Z * 6.5, u * 5.0 + w * s * 0.18 + Z * 1.1, 0.42, 0.42, 0.1, OAK, wd, 0.09, 0.05)
        turned(B, [(0.34, 0), (0.5, 0.3), (0.55, 1.2), (0.4, 1.35)], 6, BD, mt, fr(u * 5.45 - Z * 0.02, u * -0.5 + Z)); turned(B, [(0.62, 0), (0.6, 0.12), (0.2, 0.2)], 7, IRON, mt, T(*(u * 5.45))); rod(B, u * 3.1 + Z * 4.1, (0, 0, 3.7), 0.13, 4, BR, mt)
    turned(B, [(0.001, 3.5), (0.4, 3.55), (0.4, 5.8), (1.5, 6.2), (2.7, 6.5), (2.85, 6.8), (2.85, 7.15), (2.6, 7.3), (2.6, 7.6), (2.2, 7.8), (0.001, 7.85)], 16, lambda i, k: BD if k in (0, 1, 2, 7) else BR, mt, ID)
    for n in range(12): a = n * tau / 12; rbeam(B, (math.cos(a) * 2.88, math.sin(a) * 2.88, 6.97), (0.14, 0.14, 0.3), 0.03, IRD, mt)
    for n in range(4): a = n * pi / 2; u = Vector((math.cos(a), math.sin(a), 0)); rod(B, u * 2.6 + Z * 7.0, u * 4.0 + Z * 7.1, 0.2, 6, BR, mt); ball(B, u * 4.3 + Z * 7.12, (0.5, 0.5, 0.5), RED, mt, 8)
    # the yoke: a cast fork with trunnion caps; between them the gold pane in a moulded frame
    swept(B, [(-5.2, 0, 14.0), (-5.25, 0, 10.0), (-4.7, 0, 8.3), (-3.0, 0, 7.75), (0, 0, 7.7), (3.0, 0, 7.75), (4.7, 0, 8.3), (5.25, 0, 10.0), (5.2, 0, 14.0)], 0.38, BD, mt, 7, 2)
    for s in (-1, 1): turned(B, [(0.001, 0), (0.62, 0.04), (0.62, 0.35), (0.35, 0.42)], 9, BR, mt, fr((s * 5.55, 0, 12.6), (-s, 0, 0))); turned(B, [(0.4, 13.8), (0.5, 14.0), (0.42, 15.6), (0.6, 15.9), (0.45, 16.4), (0.001, 17.0)], 8, BR, mt, T(s * 5.15, 0, 0))
    for s, c in ((1, hx("#FFD978")), (-1, hx("#C08A34"))):
        def face():
            panel(B, (0, -0.1, 12.65), (1, 0, 0), (0, 0, 1), 9.4, 8.2, 0.9, 0.42, BR, mt, glass=mt, fw=0.75, gcol=c, n=3)
            # facets: the pane is cut like a gem, eight slopes round a bright table
            O, I = [(x, -0.2, 12.65 + z) for x, z in tube(3.95, 3.35, 0.6, 1)], [(x, -0.62, 12.65 + z) for x, z in tube(2.35, 1.9, 0.5, 1)]
            V = [[B.bm.verts.new(p) for p in L] for L in (O, I)]; n = len(O); fs = [B.bm.faces.new([V[0][i], V[0][(i + 1) % n], V[1][(i + 1) % n], V[1][i]]) for i in range(n)] + [B.bm.faces.new(V[1])]
            for i, f in enumerate(fs): paint(B, [f], mul(c, (0.98, 0.80, 0.90, 0.70, 0.76, 0.84, 0.95, 1.0, 1.0)[i % 9]), mt, smooth=False)
        grab(B, face, ID if s > 0 else Rz(pi))
    for x, z, w in ((-1.2, 13.6, 0.5), (-0.4, 13.3, 0.22)): B.quad([(x - w, -0.66, z - 1.1), (x, -0.66, z - 1.1), (x + 1.0, -0.66, z + 0.8), (x + 1.0 - w, -0.66, z + 0.8)], hx("#FFF6D8"), mt)
    B.finish("lib_i9_prism_mi1", ao=0.2, top=0.2, bounce=0.12)


def lamp_head(B, c, w, h, d, mt, dc, tilt=0.0, bulbs=False):
    """a flood lamp: a finned cast body, a ribbed reflector behind glass in a gasket frame, a yoke bracket (faces -Y)"""
    def f():
        rr = lambda q, y: [(x * q, y, z * q) for x, z in tube(w / 2, h / 2, min(w, h) * 0.16, 2)]
        loft(B, [rr(0.55, d * 0.55), rr(0.62, d * 0.42), rr(0.94, d * 0.1), rr(1.0, 0), rr(1.0, -d * 0.35), rr(1.05, -d * 0.38), rr(1.05, -d * 0.5), rr(0.9, -d * 0.5)], lambda q, n: hx("#33373C") if q.y > -d * 0.36 else hx("#D8A62C"), mt, (True, False))
        for k in range(5): x = (k - 2) * w * 0.15; rbeam(B, (x, d * 0.42, 0), (w * 0.035, d * 0.5, h * 0.72), 0.02, hx("#565C62"), mt)
        O = [B.bm.verts.new(p) for p in rr(0.9, -d * 0.5)]; I = [B.bm.verts.new(p) for p in rr(0.55, -d * 0.38)]; n = len(O); fs = [B.bm.faces.new([O[i], I[i], I[(i + 1) % n], O[(i + 1) % n]]) for i in range(n)]
        paint(B, fs, lambda q, nn: hx("#FFF0C4") if nn.z < 0.1 else hx("#E8CE92"), mt, sharp=0.2); paint(B, [B.bm.faces.new(I)], hx("#FFFBEA"), mt)
        for q in (-0.3, 0, 0.3): rod(B, (-w * 0.46, -d * 0.53, q * h), (w * 0.46, -d * 0.53, q * h), w * 0.012 + 0.03, 4, hx("#6E757B"), mt)
        for s in (-1, 1): knob(B, (s * w * 0.5, 0, 0), (s, 0, 0), h * 0.10, w * 0.05, BRASS, mt, 7)
    grab(B, f, T(*c) @ Rx(tilt))

def tripod(B, R, top, feet, mt, a0, rad, col, zmid):
    for k in range(3):
        a = a0 + k * tau / 3; u = Vector((math.cos(a), math.sin(a), 0)); p, q = Z * top, u * R; m = p.lerp(q, 0.45)
        rod(B, p, m, rad * 1.25, 7, col, mt); rod(B, m, q + Z * 0.3, rad * 0.9, 7, mul(col, 1.35), mt); turned(B, [(rad * 1.5, -0.4), (rad * 1.7, -0.2), (rad * 1.7, 0.4), (rad * 1.3, 0.55)], 7, IRN, mt, fr(m, q - p)); knob(B, m + Vector((-u.y, u.x, 0)) * rad * 1.5, Vector((-u.y, u.x, 0)), rad * 0.8, rad, RED, mt, 6)
        turned(B, [(feet, -0.1), (feet, 0.25), (feet * 0.6, 0.55), (0.001, 0.7)], 8, RUBBER, mt, T(*q)); rod(B, p.lerp(q, 0.62), Z * zmid, rad * 0.55, 5, col, mt)
    turned(B, [(rad * 1.2, zmid - 0.7), (rad * 2.1, zmid - 0.5), (rad * 2.1, zmid + 0.5), (rad * 1.2, zmid + 0.7)], 8, BRASS, mt, ID); turned(B, [(rad * 1.6, top - 1.6), (rad * 3.0, top - 1.2), (rad * 3.0, top + 0.6), (rad * 1.8, top + 1.0)], 9, IRN, mt, ID)

@model
def lib_salv_worklight_mi1():   # x -7.50 .. 10.31, y -7.63 .. 12.22, z -0.13 .. 36.30 (two lamps, facing -Y)
    B = Builder(); mt, = mats(B, "metal"); ST = hx("#7C858C"); tripod(B, 7.0, 21.5, 0.85, mt, 0.3, 0.42, ST, 8.0)
    rod(B, (0, 0, 21), (0, 0, 27), 0.62, 8, ST, mt); rod(B, (0, 0, 26.6), (0, 0, 31.4), 0.46, 8, CHROME, mt); turned(B, [(0.6, 26.2), (0.95, 26.4), (0.95, 27.1), (0.55, 27.3)], 9, IRN, mt, ID); knob(B, (0.9, 0, 26.75), (1, 0, 0), 0.45, 0.7, RED, mt, 6)
    rbeam(B, (0, 0, 31.6), (13.6, 1.0, 0.9), 0.25, IRN, mt, "x", 0.15)
    for s in (-1, 1):
        rail(B, [(s * 4.5 - 2.95, -1.0, 34), (s * 4.5 - 2.95, -0.6, 32.3), (s * 4.5 - 2.5, -0.4, 31.9), (s * 4.5 + 2.5, -0.4, 31.9), (s * 4.5 + 2.95, -0.6, 32.3), (s * 4.5 + 2.95, -1.0, 34)], 0.2, ST, mt, 5); lamp_head(B, (s * 4.5, -1.3, 34.0), 5.6, 4.4, 4.0, mt, None, 0.10)
        swept(B, [(s * 4.5, 1.0, 34.0), (s * 3.4, 2.0, 32.4), (s * 1.2, 1.0, 30.8), (0, 0.6, 29)], 0.18, INK, mt, 5, 2)
    swept(B, [(0.3, 0.7, 28), (0.6, 0.9, 20), (1.2, 1.6, 10), (2.4, 3.6, 2.4), (4.6, 7.0, 0.35), (8.0, 9.0, 0.25), (9.8, 11.9, 0.25)], 0.24, INK, mt, 5, 3)
    B.finish("lib_salv_worklight_mi1", ao=0.3, top=0.22, bounce=0.05)

@model
def lib_floodrig_mi1():   # x -7.93 .. 6.90, y -9.19 .. 6.48, z -0.13 .. 38.40 (rooms draw it at 0.8, faces +X; the cutscenes keep lib_floodrig_cpw3)
    B = Builder(); mt, = mats(B, "metal"); ST = hx("#666E76"); tripod(B, 6.3, 25.0, 0.95, mt, -pi / 3, 0.5, ST, 10.0)
    rod(B, (0, 0, 24), (0, 0, 29), 0.7, 8, ST, mt); rod(B, (0, 0, 28.6), (0, 0, 33.6), 0.52, 8, CHROME, mt); turned(B, [(0.7, 28.0), (1.05, 28.2), (1.05, 29.0), (0.6, 29.2)], 9, IRN, mt, ID); knob(B, (-1.0, 0, 28.6), (-1, 0, 0), 0.5, 0.7, RED, mt, 6)
    rbeam(B, (0.4, 0, 34.4), (0.9, 9.0, 1.0), 0.25, IRN, mt, "y", 0.15); rbeam(B, (0.4, 0, 34.4), (0.8, 1.0, 7.4), 0.25, IRN, mt, "z", 0.15)
    for y in (-2.15, 2.15):
        for z in (32.4, 36.4): grab(B, lambda: lamp_head(B, (0, 0, 0), 4.0, 3.7, 4.2, mt, None, 0.06), T(3.9, y, z) @ Rz(pi / 2)); rod(B, (0.6, y, z), (2.4, y, z), 0.3, 6, ST, mt)
    for s in (-1, 1): swept(B, [(1.9, s * 2.1, 36.6), (0.2, s * 2.9, 35.0), (-0.6, s * 1.6, 32.4), (-0.3, s * 0.5, 30.4)], 0.17, INK, mt, 5, 2)
    swept(B, [(-0.6, 0.2, 30), (-0.8, 0.4, 20), (-1.2, 0.2, 8), (-2.2, -2.0, 1.2), (-4.2, -5.4, 0.3), (-6.6, -9.0, 0.28)], 0.26, INK, mt, 5, 3)
    B.finish("lib_floodrig_mi1", ao=0.3, top=0.22, bounce=0.05)


@model
def lib_i9_rig_mi1():   # x -22.81 .. 15.20, y -6.30 .. 6.78, z -0.47 .. 24.73 (drill at -X)
    K[0] = 0.7; B = Builder(); mt, dc = mats(B, "metal", "decal"); PU, PD, PL, HZ = hx("#6A5C80"), hx("#40384E"), hx("#8A7AA4"), hx("#E0AE30")
    stack(B, [(13.6, 5.4, 1.2, 3.3), (14.3, 5.9, 1.4, 3.8), (14.3, 5.9, 1.4, 5.2), (13.9, 5.5, 1.3, 5.7)], lambda c, n: PU if n.z > 0.8 else PD, mt, 3)
    for s in (-1, 1):                                                                                            # hazard bumpers, a foot rail, wheels in arches
        rbeam(B, (s * 14.6, 0, 4.4), (1.0, 11.4, 2.2), 0.35, INK, mt, "y", 0.2); decal(B, (s * 15.12, 0, 4.4), (0, s, 0), (0, 0, 1), 10.4, 1.4, 2, dc, crop=(0, 0, 1, 0.16)); rail(B, [(-9.0, s * 5.95, 5.0), (-9.0, s * 6.2, 5.6), (9, s * 6.2, 5.6), (9, s * 5.95, 5.0)], 0.16, HZ, mt, 5)
        for x in (-10, 10):
            turned(B, [(0.001, -0.6), (2.3, -0.6), (3.0, -0.45), (3.0, -0.05), (2.6, 0.1), (2.6, 0.7), (2.1, 0.8), (1.9, 0.4), (1.0, 0.45), (0.85, 0.95), (0.001, 1.0)], 16, lambda i, k: ALU if k in (3, 4) else hx("#4C5258"), mt, T(x, s * 5.0, 2.55) @ Rx(-s * pi / 2)); bolt(B, (x, s * 5.95, 2.55), (0, s, 0), 0.5, BRASS, mt)
    for x in (-10, 10): rod(B, (x, -5, 2.55), (x, 5, 2.55), 0.5, 6, IRN, mt)
    # the slewing ring and the turret: a cast, waisted column with a shoulder joint
    turned(B, [(5.2, 5.6), (5.3, 5.9), (5.3, 6.7), (4.9, 7.0), (4.3, 7.05), (4.2, 7.4), (3.3, 8.2), (2.7, 10.0), (2.55, 12.6), (3.0, 14.2), (3.0, 15.6), (2.2, 16.6), (0.001, 16.8)], 16, lambda i, k: STEEL if k < 5 else PU if k % 4 else PL, mt, T(-6, 0, 0))
    for k in range(10): a = k * tau / 10; bolt(B, (-6 + math.cos(a) * 4.75, math.sin(a) * 4.75, 7.0), (0, 0, 1), 0.32, ALU, mt)
    # the arm: two tapered castings, round joints, a ram with a bright rod, hoses
    def limb(a, b, r0, r1, col): a, b = Vector(a), Vector(b); d = b - a; M = fr(a, d); loft(B, [[M @ Vector((x * q, y * q, z * d.length)) for x, y in tube(1.0, 1.25, 0.4, 2)] for z, q in ((0, r0), (0.12, r0 * 1.08), (0.5, (r0 + r1) / 2), (0.88, r1 * 1.08), (1, r1))], col, mt)
    limb((-6.6, 0, 15.2), (-14.6, 0, 23.0), 1.35, 0.95, PU); limb((-15.2, 0, 23.2), (-20.6, 0, 18.4), 1.0, 0.8, PL)
    for c, r in (((-6.4, 0, 15.0), 1.9), ((-15.0, 0, 23.1), 1.6), ((-20.8, 0, 18.1), 1.35)): turned(B, [(0.001, -2.1), (r * 0.6, -2.1), (r, -1.7), (r, 1.7), (r * 0.6, 2.1), (0.001, 2.1)], 12, STEEL, mt, T(*c) @ Rx(pi / 2)); bolt(B, (c[0], -2.1, c[2]), (0, -1, 0), 0.6, BRASS, mt)
    rod(B, (-5.4, 2.4, 11.6), (-9.4, 2.4, 16.6), 0.72, 8, HZ, mt, caps=True); rod(B, (-9.2, 2.4, 16.4), (-12.4, 2.4, 20.4), 0.36, 7, CHROME, mt, caps=True)
    swept(B, [(-4.4, 2.4, 13.6), (-6.4, 3.6, 19.6), (-11.0, 3.7, 23.6), (-15.6, 3.0, 24.2), (-19.0, 2.6, 21.6), (-20.6, 1.8, 18.6)], 0.32, INK, mt, 6, 3); swept(B, [(-4.4, -2.4, 13.6), (-6.8, -3.3, 18.6), (-11.0, -3.2, 22.4), (-15.6, -2.6, 23.4), (-19.0, -2.3, 20.8), (-20.8, -1.6, 18.2)], 0.24, hx("#8A48DA"), mt, 5, 3)
    # the head: a round housing, a stepped drill crown with teeth, two sprung jaws
    turned(B, [(1.1, 0), (2.0, 0.3), (2.15, 0.8), (2.15, 2.6), (1.6, 3.3), (0.001, 3.4)], 12, IRN, mt, T(-20.9, 0, 14.8)); turned(B, [(0.001, 0), (0.35, 0.2), (0.9, 1.2), (0.8, 1.35), (1.3, 2.2), (1.15, 2.35), (1.7, 3.2), (1.6, 3.5), (1.1, 3.6), (1.1, 4.0)], 9, lambda i, k: BRASS if k in (2, 4) else CHROME if i % 2 else STEEL, mt, T(-20.9, 0, 11.0))
    for k in range(6): a = k * tau / 6; bolt(B, (-20.9 + math.cos(a) * 1.55, math.sin(a) * 1.55, 14.0), (math.cos(a), math.sin(a), -0.6), 0.32, HZ, mt)
    for s in (-1, 1): rail(B, [(-20.9, s * 1.9, 16.4), (-20.9, s * 3.4, 15.4), (-20.9, s * 3.7, 13.4), (-20.9, s * 2.7, 11.7)], 0.45, HZ, mt, 6)
    # the driver's end: a rounded cowl with a screen, two levers, a padded seat, the violet sample flask in its cage
    stack(B, [(3.3, 2.7, 0.7, 5.6), (3.5, 2.9, 0.8, 6.2), (3.4, 2.8, 0.8, 9.6), (2.7, 2.1, 0.8, 11.0)], PU, mt, 3, off=(5.6, 2.2)); panel(B, (5.6, -0.62, 8.4), (1, 0, 0), (0, 0.02, 1), 5.2, 3.0, 0.5, 0.25, IRN, mt, glass=dc, fw=0.4)
    f = [q for q in B.bm.faces if q.material_index == dc][-1]
    for l in f.loops: q = l.vert.co - Vector((5.6, -0.62, 8.4)); l[B.uv].uv = (0.506 + (q.x / 4.4 + 0.5) * 0.238, 0.512 + (q.z / 2.2 + 0.5) * 0.476)
    for k, c in enumerate((GREENL, AMBER, RED)): knob(B, (4.3 + k * 1.3, -0.62, 6.35), (0, -1, 0), 0.36, 0.3, c, mt, 7)
    for x in (4.6, 6.6): rod(B, (x, 1.6, 10.8), (x + 0.3, 0.4, 12.4), 0.16, 5, CHROME, mt); ball(B, (x + 0.3, 0.4, 12.5), 0.4, RED, mt)
    rbeam(B, (11.0, 2.0, 7.6), (3.2, 4.4, 1.4), 0.6, hx("#C08A3A"), mt, "y", 0.35); rbeam(B, (12.7, 2.0, 10.0), (1.1, 4.2, 4.2), 0.45, hx("#C08A3A"), mt, "z", 0.35); rbeam(B, (11.2, 2.0, 6.3), (2.0, 2.6, 1.4), 0.2, IRN, mt)
    turned(B, [(2.1, 5.6), (2.1, 6.3), (1.7, 6.5), (1.7, 7.0)], 12, IRN, mt, T(1.0, -3.4, 0)); turned(B, [(1.6, 6.6), (1.75, 8.6), (1.6, 11.2), (0.9, 12.0)], 12, lambda i, k: hx("#A56CF0") if k == 0 else hx("#7A44C8") if k == 1 else hx("#5C3A94"), mt, T(1.0, -3.4, 0)); turned(B, [(1.1, 11.8), (1.3, 12.0), (1.3, 12.6), (0.6, 13.0), (0.001, 13.05)], 10, BRASS, mt, T(1.0, -3.4, 0))
    for k in range(4): a = k * pi / 2 + 0.78; rod(B, (1 + math.cos(a) * 1.95, -3.4 + math.sin(a) * 1.95, 6.2), (1 + math.cos(a) * 1.3, -3.4 + math.sin(a) * 1.3, 12.2), 0.13, 4, ALU, mt)
    B.finish("lib_i9_rig_mi1", ao=0.35, top=0.25, bounce=0.04)


@model
def lib_salv_winch_mi1():   # x -15.40 .. 17.10, y -40.10 .. 10.10, z -2.00 .. 26.33 (the line runs out to (0, -40, 26))
    K[0] = 0.75; B = Builder(); mt, dc = mats(B, "metal", "decal"); BL, BD, CB = hx("#4E7088"), hx("#33495A"), hx("#8A8272")
    for s in (-1, 1):                                                                                            # the skid: box runners, turned up at the ends, a hazard strip
        grab(B, lambda: prism(B, [(-12.8, 2.6), (-12.4, 1.2), (-11.0, 0.0), (11.0, 0.0), (12.2, 1.2), (12.4, 2.6), (11.0, 2.4), (-11.4, 2.4)], -1.0, 1.0, 0.2, IRN, mt), T(0, s * 6, 0)); decal(B, (0, s * 7.02, 1.5), (-s, 0, 0), (0, 0, 1), 20, 1.0, 2, dc, crop=(0, 0, 1, 0.1))
    for x in (-8, 0, 8): rbeam(B, (x, 0, 2.0), (2.0, 11.4, 1.0), 0.25, IRN, mt, "y", 0.1)
    rbeam(B, (-2, 0, 2.65), (17.5, 10.8, 0.4), 0.12, STEEL, mt)
    # the cheeks: cut plates with a round shoulder and lightening holes; the drum between, wire wound in rows
    ck = [(-5.6, 2.6), (5.6, 2.6), (5.4, 5.0)] + [(math.cos(a) * 5.6, 9 + math.sin(a) * 5.4) for a in (-0.35, 0.05, 0.45, 0.85, 1.25, pi / 2, pi - 1.25, pi - 0.85, pi - 0.45, pi - 0.05, pi + 0.35)] + [(-5.4, 5.0)]
    for s in (-1, 1):
        prism(B, ck, s * 7.0, s * 8.0, 0.18, BL, mt); turned(B, [(3.0, 0), (3.0, 0.25), (2.0, 0.5), (1.9, 1.0), (1.2, 1.1), (1.1, 1.35), (0.001, 1.4)], 14, lambda i, k: BRASS if k == 4 else STEEL, mt, fr((0, s * 7.95, 9), (0, s, 0)))
        for x in (-3.9, 3.9): turned(B, [(1.0, 0), (1.0, 0.12), (0.7, 0.12), (0.65, 0.02), (0.001, 0.02)], 9, lambda i, k: IRD if k > 2 else BD, mt, fr((x, s * 8.0, 4.7), (0, s, 0)))
        for k in range(8): a = k * tau / 8 + 0.2; bolt(B, (math.cos(a) * 2.5, s * 8.2, 9 + math.sin(a) * 2.5), (0, s, 0), 0.26, ALU, mt)
    rows = []
    for k in range(17): rows += [(4.55, -6.3 + k * 0.74), (5.0, -5.93 + k * 0.74)]
    turned(B, [(5.9, -6.95), (5.9, -6.45)] + rows + [(5.9, 6.45), (5.9, 6.95)], 14, lambda i, k: BD if k < 2 or k > 34 else CB if k % 2 else mul(CB, 0.7), mt, T(0, 0, 9) @ Rx(-pi / 2))
    swept(B, [(0, 0, 13.9), (0, -8, 16.4), (0, -20, 20.0), (0, -40, 26)], 0.3, CB, mt, 5, 2)
    # the motor: a round finned body, a terminal box, a gear case, a brake band; a control box on a post
    turned(B, [(0.001, 0), (1.6, 0.05), (2.9, 0.5), (3.1, 1.2), (3.1, 6.6), (2.6, 7.0)], 14, hx("#C8662E"), mt, T(-15.3, 0, 6.8) @ Ry(pi / 2))
    for k in range(5): torus(B, (-13.4 + k * 1.05, 0, 6.8), 3.15, 0.24, 14, 4, hx("#A8501E"), mt, axis=(1, 0, 0))
    stack(B, [(1.5, 1.5, 0.3, 9.6), (1.5, 1.5, 0.3, 10.9), (1.2, 1.2, 0.3, 11.2)], IRN, mt, 2, off=(-11.8, 0)); rbeam(B, (-7.2, 0, 6.3), (3.6, 7.6, 6.6), 0.9, BD, mt, "x", 0.4)
    for s in (-1, 1): bolt(B, (-7.2, s * 3.85, 8.6), (0, s, 0), 0.5, BRASS, mt); rbeam(B, (-12.4, s * 2.6, 3.4), (3.4, 1.2, 1.4), 0.25, IRN, mt)
    rod(B, (-9.8, 7.6, 2.4), (-9.8, 7.6, 7.4), 0.35, 6, IRN, mt); stack(B, [(2.0, 0.9, 0.3, 7.0), (2.1, 1.0, 0.35, 7.3), (2.1, 1.0, 0.35, 11.2), (1.8, 0.75, 0.3, 11.6)], HAZY, mt, 2, off=(-9.8, 7.4)); knob(B, (-10.6, 8.4, 10.2), (0, 1, 0), 0.42, 0.3, GREENL, mt, 7); turned(B, [(0.8, 0), (0.8, 0.2), (0.4, 0.3), (0.65, 0.5), (0.55, 0.8), (0.001, 0.85)], 9, RED, mt, fr((-9.8, 8.4, 8.6), (0, 1, 0))); decal(B, (-9.8, 6.38, 9.4), (1, 0, 0), (0, 0, 1), 2.4, 2.4, 5, dc)
    # the fair-lead arm with its padded cap; four ground anchors with ring heads and chain
    rail(B, [(8.6, 0, 2.6), (10.5, 0, 3.6), (13.8, 0, 7.4), (15.2, 0, 8.4)], 0.75, IRN, mt, 7); rbeam(B, (15.6, 0, 8.7), (2.8, 6.2, 1.4), 0.55, HAZY, mt, "y", 0.35)
    for s in (-1, 1): strut(B, (8.8, s * 3.6, 2.8), (13.6, s * 0.4, 7.2), 0.5, 0.5, 0.12, IRN, mt)
    for (x, y) in ((-12, -9), (-12, 9), (12, -9), (12, 9)):
        turned(B, [(0.001, -2), (0.7, 1.6), (0.7, 3.4), (1.05, 3.5), (1.05, 4.0), (0.001, 4.2)], 8, STEEL, mt, T(x, y, 0)); torus(B, (x, y, 4.6), 0.7, 0.2, 8, 4, IRN, mt, axis=(1, 1, 0)); swept(B, [(x, y, 4.3), (x * 0.98, y * 0.86, 2.6), (x * 0.92, y * 0.72, 2.5)], 0.2, ALU, mt, 4, 2)
    B.finish("lib_salv_winch_mi1", ao=0.28, top=0.24, bounce=0.05)


@model
def lib_gl_lens_mi1():   # x -15.69 .. 15.50, y +-7, z 0 .. 36.50 (the disc's middle at z 22; the beam passes through along Y)
    B = Builder(); st, mt = mats(B, "stone", "metal"); mg = B.mat(material("mi1_lens_glass", alpha=0.55)); FU, FD, SC, GL = hx("#A48A6C"), hx("#7C664E"), hx("#3A3238"), hx("#9CD4E4"); rnd = random.Random(SEEDMI + 28)
    def rough(rows, col, amp, seed, off=(0, 0)):                                                                 # fused stone: melted, rounded, no straight edge left
        v0 = set(B.bm.verts); stack(B, rows, col, st, 3, 0.035, 0.9, off=off)
        for v in B.bm.verts:
            if v not in v0 and v.co.z > 0.1: v.co += Vector([noise.noise(v.co * 0.22 + Vector((seed, j * 11, 0))) * amp for j in range(3)])
    rough([(15.2, 6.7, 3.0, 0), (15.0, 6.6, 3.0, 1.2), (14.3, 6.1, 2.8, 2.6), (14.4, 6.2, 2.8, 3.6), (13.4, 5.4, 2.6, 5.0), (12.6, 4.6, 2.4, 5.7)], lambda c, n: FU if n.z > 0.6 else FD, 0.7, 3)
    for s in (-1, 1):
        rough([(2.6, 4.7, 1.6, 4.0), (2.4, 4.5, 1.6, 8.0), (2.1, 4.0, 1.5, 13.0), (2.3, 3.9, 1.5, 17.0), (2.0, 3.4, 1.4, 20.0), (1.2, 2.3, 1.0, 22.2), (0.5, 1.1, 0.4, 23.0)], lambda c, n: FU if c.z > 12 else FD, 0.9, 7 + s, off=(s * 13.0, 0))
        P = [(s * 13.2, 20.0), (s * 12.7, 17.0), (s * 13.6, 14.0), (s * 12.9, 11.0), (s * 13.9, 8.0)]             # a forked scorch burnt into its face
        for (a, b), (c, d) in zip(P, P[1:]): strut(B, (a, -3.9 - (20 - b) * 0.045, b), (c, -3.9 - (20 - d) * 0.045, d), 0.7, 0.5, 0.1, SC, mt, 0.05, 0.05)
        turned(B, [(1.7, 0), (1.7, 0.8), (1.2, 1.2), (0.001, 1.3)], 9, hx("#8A6A3A"), mt, fr((s * 14.6, 0.8, 21.0), (s, 0, 0)))
    # the disc: a true lens, thick in the middle, in a hammered ring with claws
    lens = lambda s: turned(B, [(12.9, 0.0), (11.0, 0.9), (8.0, 1.8), (4.6, 2.4), (0.001, 2.7)], 28, lambda i, k: mul(GL, (0.86, 1.0, 1.14, 1.3)[k] * (1.0 + 0.10 * ((i % 7) < 2))), mg, fr((0, 1.0, 22), (0, s, 0)))
    lens(-1); lens(1)
    turned(B, [(12.8, -0.9), (13.4, -1.15), (14.4, -0.8), (14.5, 0), (14.4, 0.8), (13.4, 1.15), (12.8, 0.9)], 28, lambda i, k: hx("#54606C") if i % 2 else hx("#46505C"), mt, fr((0, 1.0, 22), (0, -1, 0)))
    for k in range(8): a = k * tau / 8 + tau / 16; c = Vector((math.cos(a), 0, math.sin(a))); strut(B, Vector((0, -0.3, 22)) + c * 13.9, Vector((0, -0.6, 22)) + c * 12.0, 1.1, 0.7, 0.2, hx("#C89A48"), mt); bolt(B, Vector((0, -0.75, 22)) + c * 13.5, (0, -1, 0), 0.34, BRASS, mt)
    # blue crystal that has grown from the melt
    for x, y, r, h in ((-9.6, -3.4, 1.3, 6.4), (-8.2, -4.4, 0.8, 3.6), (4.8, -4.0, 1.2, 5.2), (6.2, -4.6, 0.75, 3.2), (8.4, 4.0, 1.4, 6.8), (-5.0, 4.4, 1.0, 4.4), (-11.0, -4.4, 0.7, 2.6)):
        turned(B, [(r * 0.75, 0), (r, h * 0.62), (r * 0.12, h), (0.001, h * 1.01)], 6, lambda i, k: mul(hx("#5FB4CC"), 0.8 + 0.2 * (i % 3)), mt, fr((x, y, 4.0), (x * 0.03 + rnd.uniform(-0.2, 0.2), y * 0.05, 1)))
    B.finish("lib_gl_lens_mi1", ao=0.35, top=0.3)


@model
def lib_aerie2_holo_mi1():   # x +-30, y -30.43 .. 30, z 0 .. 32.10 (the map table; keyboards on its south side)
    K[0] = 0.7; B = Builder(); mt, dc = mats(B, "metal", "decal"); GU, GO, CY, VI, PE = hx("#525C68"), hx("#C8984A"), hx("#8AF4EC"), hx("#B884FF"), hx("#DDE2E4")
    turned(B, [(0.001, 0), (27.0, 0), (27.6, 0.6), (27.6, 1.6), (25.6, 2.4), (24.6, 4.4), (25.0, 7.0), (27.4, 9.2), (29.4, 10.0), (29.8, 10.6), (29.8, 11.5), (29.0, 12.1), (26.4, 12.2), (25.4, 11.6), (25.2, 11.3)], 32, lambda i, k: IRN if k < 4 else GO if k in (9, 10, 11) else PE if k in (7, 8) else CY if k == 13 else GU, mt, ID)
    turned(B, [(25.2, 11.3), (17.0, 11.45), (16.6, 11.7), (16.2, 11.45), (8.0, 11.6), (7.4, 12.0)], 32, lambda i, k: CY if k in (1, 2) else hx("#1C3040") if (i // 2) % 2 else hx("#223A4C"), mt, ID)
    for k in range(16):                                                                                           # the foot's ribs, the pods' lamps in sockets round the rim
        a = tau * k / 16; u = Vector((math.cos(a), math.sin(a), 0)); w = Vector((-u.y, u.x, 0)); strut(B, u * 25.2 + Z * 2.4, u * 26.4 + Z * 8.8, 1.1, 1.4, 0.3, IRN, mt, 0.05, 0.05)
        turned(B, [(1.9, 11.4), (1.9, 12.0), (1.4, 12.2), (1.3, 12.0)], 8, GO, mt, T(*(u * 21.6))); turned(B, [(1.3, 11.9), (1.2, 12.7), (0.7, 13.1), (0.001, 13.2)], 8, CY if k % 2 else VI, mt, T(*(u * 21.6)))
    # the emitter: a stepped turret with a lens, three claw arms
    turned(B, [(7.2, 11.6), (7.0, 12.6), (5.6, 13.0), (5.2, 14.4), (3.8, 15.2), (3.5, 16.6), (2.7, 17.0), (2.4, 17.6), (0.001, 18.1)], 18, lambda i, k: CY if k > 6 else GO if k in (1, 4) else GU, mt, ID)
    for k in range(3): a = k * tau / 3 + 0.5; u = Vector((math.cos(a), math.sin(a), 0)); swept(B, [u * 6.4 + Z * 12.6, u * 7.4 + Z * 15.4, u * 5.8 + Z * 18.0, u * 4.2 + Z * 18.8], 0.42, STEEL, mt, 6, 2); ball(B, u * 4.0 + Z * 18.9, 0.6, VI, mt)
    # the projection: a globe with bands of land, two light rings, ticks
    turned(B, [(0.001, -6)] + [(math.cos(a) * 6, math.sin(a) * 6) for a in [(-75 + 25 * k) * pi / 180 for k in range(7)]] + [(0.001, 6)], 16, lambda i, k: hx("#B6F6EE") if k in (3, 4) else hx("#86E2DC") if k in (2, 5) else hx("#58BFC2"), mt, T(0, 0, 25.4))
    torus(B, (0, 0, 30), 12, 0.42, 32, 4, hx("#D8FFFB"), mt); torus(B, (0, 0, 30.4), 9, 0.36, 28, 4, hx("#DCC0FF"), mt); torus(B, (0, 0, 25.4), 7.6, 0.2, 24, 3, CY, mt, axis=(0.3, 0.1, 1))
    for k in range(12): a = k * tau / 12; u = Vector((math.cos(a), math.sin(a), 0)); rod(B, u * 12.4 + Z * 30, u * (14.2 if k % 3 == 0 else 13.3) + Z * 30, 0.2, 4, CY, mt)
    # two desks let into the south side: a sloped housing, a screen, two rows of keys, a palm rest
    for s in (-1, 1):
        def desk():
            grab(B, lambda: prism(B, [(-3.6, 6.4), (3.2, 6.0), (3.6, 9.8), (3.0, 10.7), (-3.2, 9.2), (-4.2, 8.4)], -7.0, 7.0, 0.35, PE, mt), SW)
            up = Vector((0, 6.2, 1.5)).normalized(); o = Vector((0, 0, 10.02)); n = Vector((1, 0, 0)).cross(up); panel(B, o + up * 0.9 - n * 0.1, (1, 0, 0), up, 12.4, 3.4, 0.5, 0.3, IRN, mt); decal(B, o + up * 0.9 + n * 0.22, (1, 0, 0), up, 11.4, 2.6, 6 if s < 0 else 1, dc, crop=(0, 0.2, 1, 0.75))
            for r in range(2):
                for k in range(8): c = o + up * (-1.6 - r * 1.05) + n * 0.12 + Vector((-4.9 + k * 1.4, 0, 0)); grab(B, lambda: rbeam(B, (0, 0, 0), (1.05, 0.8, 0.4), 0.12, (CY, PE, GO, VI)[(k * 3 + r) % 4] if (k + r) % 2 else hx("#8E99A4"), mt), T(*c) @ Rx(0.24))
        grab(B, desk, T(s * 19.4, -23.6, 0) @ Rz(s * 0.62))
    B.finish("lib_aerie2_holo_mi1", ao=0.25, top=0.22, bounce=0.08)


@model
def lib_i9_press_mi1():   # x +-29.83, y +-11.20, z 0 .. 44.00 (the ram on the axis; vertex colours carry it in the cutscene)
    K[0] = 0.7; B = Builder(); mt, = mats(B, "metal"); PU, PD, PL, SD, HZ, VI = hx("#64587A"), hx("#403850"), hx("#8878A0"), hx("#525A62"), hx("#DCA82E"), hx("#A05CF0")
    stack(B, [(20.0, 11.0, 1.4, 0), (20.0, 11.0, 1.4, 2.2), (19.4, 10.4, 1.3, 2.8), (18.8, 9.8, 1.2, 3.0)], lambda c, n: SD if n.z > 0.8 else PD, mt, 3)
    for s in (-1, 1):
        for k in range(8): B.quad([(s * 20.03, (-9.6 + k * 2.4) * s, 0.5), (s * 20.03, (-7.2 + k * 2.4) * s, 0.5), (s * 20.03, (-7.2 + k * 2.4) * s, 2.0), (s * 20.03, (-9.6 + k * 2.4) * s, 2.0)], HZ if k % 2 else INK, mt)
        for x in (-16.8, 16.8): bolt(B, (x, s * 8.6, 2.9), (0, 0, 1), 0.8, ALU, mt)
    for k in range(16): B.quad([(-19.2 + k * 2.4, -11.03, 0.5), (-16.8 + k * 2.4, -11.03, 0.5), (-16.8 + k * 2.4, -11.03, 2.0), (-19.2 + k * 2.4, -11.03, 2.0)], HZ if k % 2 else INK, mt)
    # the anvil with its hot core behind bars
    stack(B, [(9.2, 7.2, 1.0, 2.9), (9.2, 7.2, 1.0, 4.0), (8.6, 6.6, 0.9, 4.6), (8.6, 6.6, 0.9, 7.2), (7.8, 5.8, 0.8, 8.0)], SD, mt, 3); panel(B, (0, -6.62, 5.7), (1, 0, 0), (0, 0, 1), 8.6, 2.9, 0.8, 0.5, IRN, mt, glass=mt, fw=0.5, gcol=hx("#FF6A3A"), n=2)
    for x in (-2.4, 0, 2.4): B.quad([(x - 0.75, -6.74, 5.0), (x + 0.75, -6.74, 5.0), (x + 0.75, -6.74, 6.4), (x - 0.75, -6.74, 6.4)], hx("#FFD08A"), mt); rod(B, (x + 1.2, -7.05, 4.4), (x + 1.2, -7.05, 7.0), 0.2, 5, IRN, mt)
    # the columns: round-edged castings, waisted, with riveted collars and a tie rod up each face
    for s in (-1, 1):
        stack(B, [(3.4, 4.9, 0.9, 2.9), (3.4, 4.9, 0.9, 4.6), (2.5, 4.0, 0.8, 6.0), (2.3, 3.7, 0.8, 21.0), (2.5, 4.0, 0.8, 36.6), (3.2, 4.7, 0.9, 38.4)], PU, mt, 3, off=(s * 13, 0))
        for z in (9.0, 20.0, 31.0):
            stack(B, [(2.55, 3.95, 0.8, z - 0.6), (2.8, 4.2, 0.85, z - 0.45), (2.8, 4.2, 0.85, z + 0.45), (2.55, 3.95, 0.8, z + 0.6)], hx("#8E98A2"), mt, 2, off=(s * 13, 0))
            for x in (-1.6, 1.6): bolt(B, (s * 13 + x, -4.2, z), (0, -1, 0), 0.34, BRASS, mt)
        rod(B, (s * 13, -4.25, 5.0), (s * 13, -4.25, 37.5), 0.42, 7, ALU, mt); swept(B, [(s * 6, 6, 3), (s * 6, 6.4, 8), (s * 6, 6.4, 33), (s * 5.4, 5.4, 38)], 0.85, INK, mt, 8, 2)
    # the crosshead: a deep girder with a curved underside, a maker's band, lifting eyes
    grab(B, lambda: prism(B, [(-16.6, 38.2), (-9.0, 38.2), (-6.0, 36.6), (6.0, 36.6), (9.0, 38.2), (16.6, 38.2), (17.0, 39.2), (16.6, 42.4), (15.0, 43.3), (-15.0, 43.3), (-16.6, 42.4), (-17.0, 39.2)], -5.2, 5.2, 0.6, PD, mt), ID)
    panel(B, (0, -5.18, 40.6), (1, 0, 0), (0, 0, 1), 22, 3.0, 0.7, 0.3, HZ, mt); 
    for k in range(9): B.quad([(-10.0 + k * 2.3, -5.5, 39.6), (-9.0 + k * 2.3, -5.5, 39.6), (-8.0 + k * 2.3, -5.5, 41.6), (-9.0 + k * 2.3, -5.5, 41.6)], INK, mt)
    for x in (-11, 11): torus(B, (x, 0, 43.2), 0.62, 0.2, 9, 5, CHROME, mt, axis=(0, 1, 0))
    # the cylinder, the bright ram, the die held by a clamp ring
    turned(B, [(3.4, 26.4), (4.6, 26.6), (4.9, 27.2), (4.9, 28.6), (4.3, 29.0), (4.3, 34.6), (4.9, 35.0), (4.9, 36.8)], 18, lambda i, k: BRASS if k in (1, 2) else SD, mt, ID); turned(B, [(2.6, 15.6), (2.6, 27)], 16, CHROME, mt, ID); turned(B, [(4.6, 15.2), (4.6, 16.0), (3.6, 17.0), (2.6, 17.2)], 16, IRN, mt, ID)
    stack(B, [(5.8, 3.9, 0.8, 11.9), (6.4, 4.5, 0.9, 12.4), (7.1, 5.1, 1.0, 13.2), (7.1, 5.1, 1.0, 14.8), (6.3, 4.4, 0.9, 15.5)], lambda c, n: VI if c.z < 12.3 else SD, mt, 3)
    # the inversion ring: a smooth oval of violet light held in four coil pods with glass caps
    ring(B, [(math.cos(k * tau / 28) * 10.6, math.sin(k * tau / 28) * 7.95, 10.6) for k in range(28)], 0.62, hx("#B878FF"), mt, 6)
    for a in (-0.85, -pi + 0.85, 0.85, pi - 0.85):
        x, y = math.cos(a) * 10.6, math.sin(a) * 7.95; turned(B, [(2.0, 2.9), (2.0, 3.6), (1.4, 4.0), (1.4, 5.0), (1.9, 5.3), (1.5, 5.8), (1.9, 6.3), (1.5, 6.8), (1.9, 7.3), (1.5, 7.8), (1.9, 8.3), (1.4, 8.8), (1.3, 11.6), (0.6, 12.6), (0.001, 12.8)], 10, lambda i, k: hx("#C08A44") if 3 <= k <= 10 else hx("#D2A8FF") if k > 11 else IRN, mt, T(x, y, 0))
    # the chutes: bent trays with rolled lips; gold comes in on the right, black goes out on the left
    rnd = random.Random(SEEDMI + 30)
    for s, z, t in ((1, 9.0, 0.22), (-1, 5.0, 0.12)):
        def tray():
            loft(B, [[(x, y, h) for y, h in ((-3.9, 1.5), (-3.9, 0.2), (-3.3, -0.4), (3.3, -0.4), (3.9, 0.2), (3.9, 1.5), (3.5, 1.5), (3.5, 0.4), (3.1, 0.05), (-3.1, 0.05), (-3.5, 0.4), (-3.5, 1.5))] for x in (-5.4, 5.6)], hx("#767F88"), mt)
            for q in (-1, 1): rod(B, (-5.4, q * 3.7, 1.55), (5.6, q * 3.7, 1.55), 0.28, 6, HZ, mt, caps=True)
            for k in range(5): h, r = rnd.uniform(1.8, 3.0), rnd.uniform(0.7, 1.0); c = hx("#FFC84A") if s > 0 else hx("#3A2A4E"); turned(B, [(r * 0.8, -0.2), (r, h * 0.55), (r * 0.1, h), (0.001, h * 1.01)], 6, lambda i, kk: mul(c, 0.85 + 0.2 * (i % 3)) if s > 0 or i % 3 else hx("#D0543A"), mt, fr((-3.6 + k * 1.8, rnd.uniform(-2.2, 2.2), 0.1), (rnd.uniform(-0.6, 0.6), rnd.uniform(-0.5, 0.5), 1)))
        grab(B, tray, T(s * 24.0, 0, z) @ Ry(-t * s))
        for y in (-3, 3): strut(B, (s * 26.5, y, 0), (s * 26.0, y, z - 0.3), 0.6, 0.6, 0.15, IRN, mt)
    # the reading panel on the front column: a hooded screen, a dial, two lamps
    panel(B, (-13, -3.95, 25.4), (1, 0, 0), (0, 0, 1), 4.0, 6.2, 0.6, 0.75, IRN, mt); panel(B, (-13, -4.7, 26.6), (1, 0, 0), (0, 0, 1), 3.2, 2.4, 0.4, 0.15, SD, mt, glass=mt, fw=0.25, gcol=hx("#7CE8E0"))
    for k in range(3): B.quad([(-14.1, -4.8, 25.95 + k * 0.6), (-13.0 + k * 0.5, -4.8, 25.95 + k * 0.6), (-13.0 + k * 0.5, -4.8, 26.2 + k * 0.6), (-14.1, -4.8, 26.2 + k * 0.6)], hx("#1E4A50"), mt)
    for k, c in enumerate((GREENL, AMBER, RED)): knob(B, (-14.0 + k, -4.7, 23.9), (0, -1, 0), 0.34, 0.3, c, mt, 7)
    B.finish("lib_i9_press_mi1", ao=0.35, top=0.25, bounce=0.06)


@model
def lib_aerie_console_det_mi1():   # x -15.00 .. 10.15, y -9.01 .. 21.20, z 0 .. 8.62 (laid over the toppled console, whose own keys, vents and crack are in its model now)
    B = Builder(); mt, = mats(B, "metal"); PE, GU, GO, CY = hx("#D8DAD6"), hx("#4C545E"), hx("#C8A050"), hx("#6FD8D0"); rnd = random.Random(SEEDMI + 31)
    # a side plate peeled off its frame, curling outward, soot along the tear
    G = [[(-9.95 - 3.9 * (i / 4) ** 1.7, -2.2 + 6.0 * j / 5 + 0.3 * math.sin(i * 2 + j), 1.6 + 5.0 * i / 4 + 1.9 * (i / 4) ** 3 * (0.5 + 0.5 * j / 5)) for j in range(6)] for i in range(5)]
    for d in (0.0, -0.16): V = [[B.bm.verts.new((x + d, y, z)) for x, y, z in r] for r in G]; paint(B, [B.bm.faces.new([V[i][j], V[i][j + 1], V[i + 1][j + 1], V[i + 1][j]][::1 if d else -1]) for i in range(4) for j in range(5)], lambda c, n: hx("#6A5C52") if c.z > 7.0 else PE if d else GU, mt)
    # the loom torn out of its back: four bent cables running off into the sand, bright ends
    for k in range(4):
        x0 = -5.4 + k * 3.4; x1 = x0 + (-4.0, 1.8, -1.6, 4.2)[k]; y1 = 15.4 + k * 1.75; c = (INK, hx("#B0502E"), GO, hx("#4E8E98"))[k]
        swept(B, [(x0, 6.8, 4.4 + k * 0.4), (x0 + (x1 - x0) * 0.1, 8.4, 6.0 + k * 0.3), (x0 + (x1 - x0) * 0.4, 11.4, 5.6), (x0 + (x1 - x0) * 0.75, 14.2 + k, 2.2 if k > 1 else 3.0), (x1, y1, 0.45)], 0.36, c, mt, 6, 3); turned(B, [(0.45, 0), (0.45, 0.7), (0.14, 0.8), (0.12, 1.3), (0.001, 1.35)], 6, BRASS, mt, fr((x1, y1, 0.45), ((x1 - x0) * 0.2, 1.5, 0.2)))
    # what fell in front: a bent bracket, loose key caps, a cracked lens, a curl of trim
    grab(B, lambda: prism(B, [(-2.4, 0), (2.4, 0), (2.4, 0.5), (-1.7, 0.5), (-1.9, 2.0), (-2.5, 2.1)], -1.3, 1.3, 0.12, mul(PE, 0.86), mt), T(-12.0, -6.2, 0.0) @ Rz(0.8))
    for k in range(6): grab(B, lambda: rbeam(B, (0, 0, 0), (1.5, 1.3, 0.42), 0.16, (CY, GO, PE, RED, CY, GU)[k], mt), T((-8.4, -6.6, -1.6, 0.9, 6.6, 8.4)[k], (-7.4, -8.5, -8.2, -7.2, -8.4, -7.2)[k], 0.28) @ Rz(k * 1.3) @ Rx((k % 3) * 0.18))
    turned(B, [(0.95, 0), (0.95, 0.3), (0.75, 0.35), (0.7, 0.18), (0.001, 0.3)], 10, lambda i, k: CY if k > 2 else GO, mt, T(4.4, -7.3, 0.05) @ Rx(0.12))
    B.finish("lib_aerie_console_det_mi1", ao=0.25, top=0.22)


# ---- run -------------------------------------------------------------------------------------------------------------
if __name__ == "__main__":
    for name, fn in MODELS.items():
        if ONLY and name not in ONLY: continue
        reset(); K[0] = 1.0; fn(); p, tris = export(name)
    print("DONE")
