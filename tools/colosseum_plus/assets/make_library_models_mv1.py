# COLOSSEUM+ asset library (MV1, 2026-12-30; user: "models composed of primitive objects still that look like squares put together"):
# the vehicles and freight pieces RE-MADE - ORIGINAL models (no disc data, no game art; every shape and texture generated here, seeded).
# Same origin, footprint, height, facing and parts as the ones they stand in for (tools: see each function's bounds comment).
#   blender.exe -b --factory-startup --python make_library_models_mv1.py -- <outdir> [name,name,...]
# The shared neutral textures are near white: the colour itself is in the vertices (the cutscene kit reads vertex colours only).
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_rt = open(os.path.join(_here, "make_library_models_rt1.py"), encoding="utf-8").read()
exec(_rt.split("# ---- run")[0])   # every RT1 helper: Builder, tex_*, bx, rod, torus, add, log, lathe, dish ... (its own models are dropped below)
MODELS.clear()
from mathutils import Matrix
SEEDMV = 9203
CREAM, REDP, IRON, SOOT = hx("#EADFC4"), hx("#B23A2C"), hx("#4A4E54"), hx("#2A2C30")
STEEL, BRASS, WHITE = hx("#8A929A"), hx("#C8A050"), hx("#FFFFFF")
pi = math.pi


# ---- helpers -----------------------------------------------------------------------------------------------------------
def grab(B, fn, M):
    """build with fn(), then move only what it made by the matrix M (a mirroring M turns the faces back out)"""
    v0, f0 = set(B.bm.verts), set(B.bm.faces); fn()
    for v in B.bm.verts:
        if v not in v0: v.co = M @ v.co
    if M.determinant() < 0:
        fs = [f for f in B.bm.faces if f not in f0]
        uv = {f: {l.vert: l[B.uv].uv.copy() for l in f.loops} for f in fs}
        bmesh.ops.reverse_faces(B.bm, faces=fs)
        for f in fs:
            for l in f.loops: l[B.uv].uv = uv[f][l.vert]

def T(x, y, z): return Matrix.Translation((x, y, z))
def Rz(a): return Matrix.Rotation(a, 4, "Z")
def Rx(a): return Matrix.Rotation(a, 4, "X")
def Ry(a): return Matrix.Rotation(a, 4, "Y")
MY = Matrix.Scale(-1, 4, (0, 1, 0)); MX = Matrix.Scale(-1, 4, (1, 0, 0)); ID = Matrix.Identity(4)

def paint(B, fs, col, mi, s=0.03, sharp=0.6, smooth=True):
    """colour (a value or fn(centre, normal)), box-projected UVs, hard edges past `sharp` radians"""
    for f in fs: f.normal_update()
    for f in fs:
        n = f.normal; a = (abs(n.x), abs(n.y), abs(n.z)); f.material_index = mi; f.smooth = smooth
        B.facecol[f] = col(f.calc_center_median(), n) if callable(col) else col
        for l in f.loops:
            p = l.vert.co
            l[B.uv].uv = (p.x * s, p.y * s) if a[2] > 0.72 else ((p.y * s, p.z * s) if a[0] > a[1] else (p.x * s, p.z * s))
    for e in {e for f in fs for e in f.edges}:
        if len(e.link_faces) == 2 and e.calc_face_angle(0) > sharp: e.smooth = False
    return fs

def loft(B, rows, col, mi, caps=(True, True), s=0.03, sharp=0.6):
    """closed rings of the same length joined up; the faces are turned outwards as one solid"""
    rg = [[B.bm.verts.new(p) for p in r] for r in rows]; fs = []; n = len(rg[0])
    for a, b in zip(rg, rg[1:]):
        for j in range(n): fs.append(B.bm.faces.new([a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]]))
    if caps[0]: fs.append(B.bm.faces.new(rg[0][::-1]))
    if caps[1]: fs.append(B.bm.faces.new(rg[-1]))
    if all(caps): bmesh.ops.recalc_face_normals(B.bm, faces=fs)
    return paint(B, fs, col, mi, s, sharp)

def sect(x, hw, zs, r, rise, crown=0.0, n=4, rake=0.0, foot=0.0):
    """a car body's section at x: sides at the heights zs (bottom to shoulder), rounded shoulders, a crowned roof"""
    side = [(hw - (foot if i == 0 else 0), z) for i, z in enumerate(zs)]
    side += [(hw - r + math.cos(k / n * pi / 2) * r, zs[-1] + math.sin(k / n * pi / 2) * rise) for k in range(1, n + 1)]
    inn = hw - r; top = zs[-1] + rise
    roof = [(inn * 0.5, top + crown * 0.75), (0, top + crown)]
    P = side + roof + [(-y, z) for y, z in reversed(side + roof[:1])]
    return [(x + rake * (z - zs[0]), y, z) for y, z in P]

def tube(hy, hz, r, n=3):
    """a rounded rectangle, counter clockwise"""
    if n == 0: return [(hy, hz), (-hy, hz), (-hy, -hz), (hy, -hz)]
    return [(cx + math.cos(a + k / n * pi / 2) * r, cz + math.sin(a + k / n * pi / 2) * r)
            for cx, cz, a in ((hy - r, hz - r, 0), (-hy + r, hz - r, pi / 2), (-hy + r, -hz + r, pi), (hy - r, -hz + r, pi * 1.5)) for k in range(n + 1)]

def rbeam(B, c, s, r, col, mi, axis="x", ch=0.3, uv=0.03, n=1, sharp=0.6):
    """a rounded beam: soft long edges, chamfered ends"""
    k = "xyz".index(axis); a, b = [i for i in range(3) if i != k]; L = s[k] / 2; rows = []
    thin = min(s) < 0.62                                                  # (a thin strip: four edges, plain ends)
    for t, q in (((-L, 0), (L, 0)) if thin or min(s) < 1.25 else ((-L, ch), (-L + ch, 0), (L - ch, 0), (L, ch))):
        row = []
        for u, v in tube(s[a] / 2 - q, s[b] / 2 - q, max(0.02, r - q * 0.5), 0 if thin else n):
            p = [0, 0, 0]; p[k] = c[k] + t; p[a] = c[a] + u; p[b] = c[b] + v; row.append(p)
        rows.append(row)
    fs = loft(B, rows, col, mi, s=uv, sharp=sharp)
    if k: grain(B, [f for f in fs if k == 2 or abs(f.normal.z) > 0.72])    # (the wood's grain runs along the board)
    return fs

def grain(B, fs):
    for f in fs:
        for l in f.loops: l[B.uv].uv = l[B.uv].uv.yx

def prism(B, pts, y0, y1, ch, col, mi, uv=0.03):
    """a cut plate: the outline pts (x, z) from y0 to y1, its rims chamfered"""
    n = len(pts); area = sum(pts[i][0] * pts[(i + 1) % n][1] - pts[(i + 1) % n][0] * pts[i][1] for i in range(n))
    if area < 0: pts = pts[::-1]
    def inset(q):
        out = []
        for i in range(n):
            a, p, b = Vector(pts[i - 1]), Vector(pts[i]), Vector(pts[(i + 1) % n]); e1, e2 = (p - a).normalized(), (b - p).normalized()
            n1, n2 = Vector((-e1.y, e1.x)), Vector((-e2.y, e2.x)); m = (n1 + n2); m = m / max(0.6, m.length_squared / 2) if m.length > 1e-6 else n1
            out.append(p + m * q)
        return out
    I = inset(ch); d = ch if y1 > y0 else -ch
    return loft(B, [[(p[0], y, p[1]) for p in P] for P, y in ((I, y0), (pts, y0 + d), (pts, y1 - d), (I, y1))], col, mi, s=uv)

def panel(B, c, u, v, w, h, r, d, col, mi, glass=None, fw=0.5, gcol=WHITE, n=None, bev=0.12):
    """a raised plate / a framed window lying on a wall: u, v = the wall's right and up as seen from outside (u x v = out)"""
    c, u, v = Vector(c), Vector(u).normalized(), Vector(v).normalized(); o = u.cross(v); n = n or 1
    def loop(q, k): return [B.bm.verts.new(c + u * a + v * b + o * k) for a, b in tube(w / 2 - q, h / 2 - q, max(0.05, r - q), n)]
    L = [loop(0, -0.05), loop(bev, d)]
    if glass is not None: L += [loop(fw, d), loop(fw + 0.06, 0.06)]
    fs = []; m = len(L[0])
    for a, b in zip(L, L[1:]):
        for j in range(m): fs.append(B.bm.faces.new([a[j], a[(j + 1) % m], b[(j + 1) % m], b[j]]))
    face = B.bm.faces.new(L[-1])
    paint(B, fs + ([face] if glass is None else []), col, mi)
    if glass is not None:
        face.normal_update(); face.material_index = glass; B.facecol[face] = gcol
        for l in face.loops: q = l.vert.co - c; l[B.uv].uv = (q.dot(u) / w + 0.5, q.dot(v) / h + 0.5)
        for e in face.edges: e.smooth = False

def turned(B, prof, seg, col, mi, M, uvu=4.0, uvv=0.03): grab(B, lambda: lathe(B, prof, seg, col, mi, uvu=uvu, uvv=uvv), M)

def coil(B, c, r, h, turns, col, mi, seg=8):
    prof = []
    for k in range(turns): z = k / turns * h; prof += [(r * 0.72, z), (r, z + h / turns * 0.45), (r * 0.72, z + h / turns * 0.9)]
    lathe(B, prof, seg, lambda i, k: col if k % 3 != 2 else SOOT, mi, c)

def slats(B, x0, x1, z0, z1, y, n, col, mi, out=0.45):
    """a louvred opening on the +Y side: dark behind, tilted slats"""
    B.quad([(x1, y + 0.05, z0), (x0, y + 0.05, z0), (x0, y + 0.05, z1), (x1, y + 0.05, z1)], hx("#16181A"), mi)
    for k in range(n):
        a = z0 + (z1 - z0) * k / n; b = a + (z1 - z0) / n * 0.72
        fs = [B.bm.faces.new([B.bm.verts.new(p) for p in q]) for q in (
            [(x1, y + out, a), (x0, y + out, a), (x0, y + 0.1, b), (x1, y + 0.1, b)], [(x0, y + out, a), (x1, y + out, a), (x1, y + 0.1, a), (x0, y + 0.1, a)])]
        paint(B, fs, col, mi)

def rail(B, pts, r, col, mi, seg=5):
    """a bent hand rail: one swept tube through the points"""
    P = [Vector(p) for p in pts]; rows = []; up = None
    for i, p in enumerate(P):
        d = ((P[min(i + 1, len(P) - 1)] - p).normalized() + (p - P[max(i - 1, 0)]).normalized()).normalized()
        if up is None: up = d.orthogonal().normalized()
        up = (up - d * up.dot(d)).normalized(); w = d.cross(up)
        rows.append([p + (up * math.cos(t) + w * math.sin(t)) * r for t in [k / seg * tau for k in range(seg)]])
    return loft(B, rows, col, mi, sharp=1.2)

def tex_neutral(name, seed, w=128, h=128, seam=2, rust=0.0):
    """painted steel in near white: faint plate seams with rivets, rain streaks, chips"""
    rnd = random.Random(seed); img = bpy.data.images.new(name, w, h, alpha=False); px = [1.0] * (w * h * 4)
    for y in range(h):
        for x in range(w):
            u, v = x / w * tau, y / h * tau; P = Vector((math.cos(u), math.sin(u), math.cos(v) + seed)); Q = Vector((math.sin(v), 0, 0))
            g = 0.93 + 0.06 * noise.noise(P * 1.3 + Q) + 0.04 * noise.noise((P + Q) * 6)
            st = max(0.0, noise.noise(Vector((math.cos(u) * 9, math.sin(u) * 9, 0.6 * math.cos(v) + seed))) - 0.12) * 0.34
            c = [g * (1 - st * 0.8), g * (1 - st), g * (1 - st * 1.15)]
            fx, fy = (x * seam / w) % 1 * w / seam, (y * seam / h) % 1 * h / seam
            if fx < 1 or fy < 1: c = [k * 0.74 for k in c]
            elif fx < 2 or fy < 2: c = [min(1, k * 1.06) for k in c]
            if (3 <= fx < 5 and int(fy) % 9 in (4, 5)) or (3 <= fy < 5 and int(fx) % 9 in (4, 5)): c = [k * (0.82 if int(fy if fx < 5 else fx) % 9 == 4 else 1.05) for k in c]
            ch = noise.noise((P + Q) * 9 + Vector((3, 1, 7)))
            if rust and ch > 0.52 - rust: t = min(1, (ch - 0.52 + rust) * 5); c = [c[k] * (1 - t) + (0.55, 0.33, 0.22)[k] * t for k in range(3)]
            i = (y * w + x) * 4
            for k in range(3): px[i + k] = max(0, min(1, c[k]))
    img.pixels = px; img.pack(); return img

def tex_glass(name, a="#2C4250", b="#8FB6C4", w=32, h=32):
    """a pane: dark inside, the sky at the top, two slanting glints"""
    img = bpy.data.images.new(name, w, h, alpha=False); px = [1.0] * (w * h * 4); A, C = hx(a), hx(b)
    for y in range(h):
        for x in range(w):
            t = (y / h) ** 1.5; q = (x + y * 0.7) % 40; t = min(1, t + (0.30 if 9 < q < 15 else 0.18 if 17 < q < 19 else 0)); i = (y * w + x) * 4
            for k in range(3): px[i + k] = A[k] * (1 - t) + C[k] * t
    img.pixels = px; img.pack(); return img

def tex_water(name, px_, py_, w=96, h=32):
    """a trough's water from above: deep at the rims, a net of soft light, rings round the pour (px_, py_ in 0..1)"""
    img = bpy.data.images.new(name, w, h, alpha=False); px = [1.0] * (w * h * 4); A, C = hx("#2A6678"), hx("#86C6D0")
    for y in range(h):
        for x in range(w):
            n = 1 - abs(noise.noise(Vector((x * 0.13, y * 0.17, 7)))) * 3.2; m = 0.5 + 0.8 * noise.noise(Vector((x * 0.05, y * 0.08, 2)))
            d = math.hypot((x / w - px_) * 25.4, (y / h - py_) * 7.0); ring = max(0, math.cos(d * 3.4)) * max(0, 1 - d / 3.6)
            t = max(0, min(1, 0.22 + 0.30 * m + 0.34 * max(0, n) ** 3 + 0.5 * ring)); e = min(1, 0.66 + 1.7 * min(y / h, 1 - y / h) + 0.0); i = (y * w + x) * 4
            for k in range(3): px[i + k] = max(0, min(1, (A[k] * (1 - t) + C[k] * t) * e))
    img.pixels = px; img.pack(); return img

def tex_grain(name, seed, w=64, h=64):
    """sawn timber in near white: long grain, a knot, dirt"""
    img = bpy.data.images.new(name, w, h, alpha=False); px = [1.0] * (w * h * 4)
    for y in range(h):
        for x in range(w):
            u = x / w * tau; d = math.hypot((x - 40) / 2.2, y - 22)
            g = noise.noise(Vector((math.cos(u) * 0.7, math.sin(u) * 0.7 + seed, y * 0.42 + 2.2 / (1 + d * 0.3)))); g2 = noise.noise(Vector((math.cos(u) * 5, math.sin(u) * 5, y * 0.9 + seed)))
            v = 0.86 + 0.16 * g + 0.08 * g2
            if d < 3.2: v *= 0.62 + d * 0.09
            i = (y * w + x) * 4
            for k, m in enumerate((1.0, 0.975, 0.94)): px[i + k] = max(0, min(1, v * m))
    img.pixels = px; img.pack(); return img


# ---- rolling stock: shared running gear --------------------------------------------------------------------------------
def bogie(B, cx, wb, R, gy, fy, mi, zf=None):
    """two wheel sets, cut side frames, axle boxes, coil springs, a bolster (centre x, half wheel base, wheel radius, wheel y, frame y)"""
    for sx in (-1, 1):
        x = cx + sx * wb; rod(B, (x, -gy, R), (x, gy, R), 0.7, 8, IRON, mi)
        for s in (-1, 1):
            # (the outer face, the tread, the flange; the back is a flat disc nobody sees)
            prof = [(0.001, -0.9), (R, -0.9), (R * 0.93, -0.3), (R * 0.93, 0.85), (R * 0.72, 0.3), (R * 0.24, 0.9), (0.001, 0.9)]
            turned(B, prof, 13, lambda i, k: STEEL if 1 <= k <= 2 else hx("#5A4A40") if k in (3, 4) else IRON, mi, T(x, s * gy, R) @ Rx(-s * pi / 2))
    z = R + 0.3
    def side():
        o = [(-wb - 3.3, z + 1.7), (-wb + 2.4, z + 1.9), (-2.6, z + 0.2), (2.6, z + 0.2), (wb - 2.4, z + 1.9), (wb + 3.3, z + 1.7), (wb + 1.7, z + 0.2), (wb + 1.5, z - 1.7), (wb - 1.5, z - 1.7), (wb - 1.9, z - 0.2), (2.4, z - 2.3), (-2.4, z - 2.3), (-wb + 1.9, z - 0.2), (-wb + 1.5, z - 1.7), (-wb - 1.5, z - 1.7), (-wb - 1.7, z + 0.2)]
        prism(B, o, fy - 0.5, fy + 0.5, 0.2, IRON, mi)
        for sx in (-1, 1):
            rbeam(B, (sx * wb, fy + 0.55, R), (2.3, 1.1, 2.3), 0.5, SOOT, mi, "y", 0.2); turned(B, [(1.0, 0), (0.9, 0.4), (0.001, 0.5)], 8, BRASS, mi, T(sx * wb, fy + 1.05, R) @ Rx(-pi / 2))
        for q in (-1.3, 1.3): coil(B, (q, fy + 0.4, z - 2.0), 1.05, 2.9, 2, hx("#8C5A34"), mi, 5)
        rbeam(B, (0, fy + 0.4, z + 1.2), (5.4, 1.9, 0.8), 0.3, IRON, mi)
    grab(B, side, T(cx, 0, 0)); grab(B, side, T(cx, 0, 0) @ MY)
    rbeam(B, (cx, 0, z + 0.6), (4.2, fy * 2 - 1, 2.0), 0.6, SOOT, mi, "y")

def coupler(B, x, s, z, mi):
    rbeam(B, (x - s * 1.2, 0, z), (2.6, 1.8, 1.8), 0.4, IRON, mi)
    prism(B, [(x - 0.1 * s, z - 1.3), (x + 1.2 * s, z - 1.2), (x + 1.3 * s, z + 1.2), (x - 0.1 * s, z + 1.3)], -1.5, 1.5, 0.35, hx("#6A4A38"), mi)


# ---- the desert diesel ----------------------------------------------------------------------------------------------------
@model
def lib_rb2_loco_mv1():   # bounds of the old one: x -32 .. 33.4 (front +X), y +-10.3, z 0 .. 30.4
    B = Builder(); nm = "mv1_loco"
    pl = B.mat(material(nm + "_paint", tex_neutral("mv1_steel", 3))); gl = B.mat(material(nm + "_glass", tex_glass("mv1_glass"))); mi = B.mat(material(nm + "_vc"))
    deckz = 9.0
    # the frame: a rounded sill with a cream line, tread plates, the end beams
    loft(B, [[(x, y, z) for y, z in [(hw - 0.5, 5.6), (hw, 6.2), (hw, 7.4), (hw, 8.1), (hw, 8.7), (hw - 0.4, deckz), (0, deckz), (-hw + 0.4, deckz), (-hw, 8.7), (-hw, 8.1), (-hw, 7.4), (-hw, 6.2), (-hw + 0.5, 5.6), (0, 5.6)]] for x, hw in ((-31.2, 9.4), (-30.4, 10.0), (30.4, 10.0), (31.4, 9.4))],
         lambda c, n: hx("#7C8086") if n.z > 0.7 else CREAM if 7.4 < c.z < 8.1 else SOOT, pl)
    # the long hood: rounded shoulders, a cream band that runs into the cab
    lv = [deckz - 0.1, 12.4, 13.2, 15.6, 16.4, 21.6]
    def livery(c, n): return hx("#6E3028") if n.z > 0.85 else REDP if abs(n.x) > 0.9 else CREAM if 13.2 < c.z < 15.6 else hx("#D8B050") if 12.4 < c.z < 13.2 or 15.6 < c.z < 16.4 else REDP
    loft(B, [sect(-29.6, 7.2, lv, 2.4, 2.4, 0.4), sect(-28.8, 8.2, lv, 3.0, 3.0, 0.5), sect(-8, 8.2, lv, 3.0, 3.0, 0.5), sect(14, 8.2, lv, 3.0, 3.0, 0.5)], livery, pl)
    # the cab: raked screens, brow, a roof with an overhang
    cz = [deckz - 0.1, 12.4, 13.2, 15.6, 16.4, 19.0, 26.4]
    loft(B, [sect(12.6, 9.4, cz, 1.5, 1.2, 0.3), sect(13.4, 9.9, cz, 1.8, 1.4, 0.3), sect(25.6, 9.9, cz, 1.8, 1.4, 0.3, rake=0.03), sect(26.8, 9.3, cz, 1.5, 1.2, 0.3, rake=0.02)], livery, pl)
    loft(B, [sect(11.6, 9.4, [27.0, 27.6], 2.2, 1.0, 0.5), sect(12.4, 10.2, [26.7, 27.6], 2.6, 1.4, 0.6), sect(27.2, 10.2, [26.7, 27.6], 2.6, 1.4, 0.6), sect(28.6, 9.2, [26.9, 27.5], 2.2, 1.0, 0.4)], lambda c, n: hx("#8E9298") if n.z > 0.3 else CREAM, pl)
    # the short nose: swept, with cream wings
    nz = [deckz - 0.1, 12.4, 13.2, 15.6, 16.4, 17.6]
    loft(B, [sect(25.5, 7.6, nz, 2.4, 2.2, 0.5), sect(29.2, 7.4, nz, 2.6, 2.1, 0.5, rake=-0.04), sect(30.8, 6.3, nz, 2.6, 1.6, 0.4, rake=-0.09), sect(31.5, 4.6, nz, 2.4, 1.0, 0.3, rake=-0.12)], livery, pl)
    panel(B, (31.18, 0, 14.2), (0, 1, 0), (-0.12, 0, 1), 4.6, 4.6, 0.8, 0.25, CREAM, pl); panel(B, (31.42, 0, 14.4), (0, 1, 0), (-0.12, 0, 1), 3.0, 1.6, 0.4, 0.12, hx("#C89A3C"), mi, bev=0.06)
    # windows: two raked screens, three a side, two over the hood
    for s in (-1, 1):
        panel(B, (27.10, s * 4.6, 22.9), (0, 1, 0), (0.02, 0, 1), 7.6, 5.4, 1.0, 0.35, CREAM, pl, gl, 0.55)
        rail(B, [(27.6, s * 4.6 - 0.4, 20.2), (27.75, s * 4.6 + 1.2, 23.6)], 0.12, SOOT, mi, 4)
        panel(B, (12.55, s * 5.6, 24.0), (0, -1, 0), (0, 0, 1), 5.0, 2.4, 0.6, 0.3, CREAM, pl, gl, 0.4)
    def side():
        for x, w in ((23.0, 4.0), (18.3, 4.4)): panel(B, (x, 9.9, 22.6), (-1, 0, 0), (0, 0, 1), w, 5.2, 0.9, 0.35, CREAM, pl, gl, 0.5)
        rbeam(B, (20.8, 10.05, 19.4), (9.8, 0.5, 0.6), 0.2, CREAM, mi)     # arm rest
        panel(B, (14.8, 9.9, 17.6), (-1, 0, 0), (0, 0, 1), 0.9, 0.9, 0.3, 0.2, BRASS, mi)
        panel(B, (22.6, 9.9, 14.4), (-1, 0, 0), (0, 0, 1), 6.0, 2.2, 0.9, 0.25, hx("#C89A3C"), mi)   # builder's plate
        for k in range(3): B.quad([(21.25 + k * 1.8, 10.17, 13.85), (20.35 + k * 1.8, 10.17, 13.85), (20.35 + k * 1.8, 10.17, 14.95), (21.25 + k * 1.8, 10.17, 14.95)], SOOT, mi)
        # hood doors with handles, louvres at the radiator and the engine
        for x in (9.6, 5.0, 0.4): panel(B, (x, 8.2, 18.4), (-1, 0, 0), (0, 0, 1), 4.2, 5.0, 0.5, 0.22, REDP, pl); rbeam(B, (x - 1.4, 8.55, 18.4), (0.3, 0.3, 1.3), 0.1, STEEL, mi, "z", 0.05)
        for x in (-4.6, -11.0): panel(B, (x, 8.2, 18.7), (-1, 0, 0), (0, 0, 1), 5.8, 5.4, 0.5, 0.22, hx("#8E3026"), pl); slats(B, x - 2.4, x + 2.4, 16.7, 20.8, 8.42, 6, hx("#5C5F64"), mi)
        panel(B, (-21.2, 8.2, 18.8), (-1, 0, 0), (0, 0, 1), 12.4, 5.6, 0.6, 0.25, hx("#8E3026"), pl); slats(B, -26.9, -15.5, 16.5, 21.0, 8.45, 7, hx("#6A6E74"), mi)
        for x in (-24.05, -21.2, -18.35): rbeam(B, (x, 8.9, 18.8), (0.4, 0.3, 4.8), 0.1, IRON, mi, "z", 0.05)
        # walkway rail on stanchions, steps
        xs = [-29.6, -22, -14, -6, 2, 10.6]
        rail(B, [(-30.4, 9.4, deckz), (-30.4, 9.4, 15.2), (-29.6, 9.4, 16.2), (10.2, 9.4, 16.2), (11.4, 9.4, 15.2), (11.4, 9.4, deckz)], 0.22, STEEL, mi)
        for x in xs[1:-1]: rod(B, (x, 9.4, deckz), (x, 9.4, 16.2), 0.2, 5, STEEL, mi)
        for x in (-29.0, 28.6):
            for z in (2.6, 5.0): rbeam(B, (x, 9.3, z), (3.0, 1.6, 0.4), 0.15, IRON, mi)
            for q in (-1.5, 1.5): rod(B, (x + q, 9.9, 2.4), (x + q, 9.9, 7), 0.2, 5, IRON, mi)
        rail(B, [(28.8, 9.4, deckz), (28.8, 9.4, 15), (29.8, 9.2, 15.4), (31.0, 8.6, 14.6), (31.0, 8.6, deckz)], 0.22, STEEL, mi)
        for q in (16.0, 26.0): rail(B, [(q, 9.9, 11), (q, 10.25, 11.5), (q, 10.25, 17.0), (q, 9.9, 17.5)], 0.14, STEEL, mi, 4)
        # nose lamps, tail lamps, sand box, air tank
        turned(B, [(1.35, 0), (1.35, 0.8), (1.05, 1.0), (0.9, 0.5), (0.001, 0.5)], 10, lambda i, k: STEEL if k < 3 else hx("#FFF2C0"), mi, T(30.55, 4.3, 14.4) @ Ry(pi / 2))
        turned(B, [(0.8, 0), (0.8, 0.5), (0.001, 0.8)], 10, lambda i, k: STEEL if k == 0 else hx("#E04028"), mi, T(-29.55, 5.4, 18.6) @ Ry(-pi / 2))
        turned(B, [(0.001, -5), (0.9, -4.8), (1.3, -4.2), (1.3, 4.2), (0.9, 4.8), (0.001, 5)], 10, hx("#7A7E84"), mi, T(0, 8.6, 4.0) @ Ry(pi / 2))
    grab(B, side, ID); grab(B, side, MY)
    # the big headlight in the brow, horns, an aerial, the bell
    rbeam(B, (28.4, 0, 28.2), (1.8, 4.6, 2.0), 0.7, REDP, pl)
    for s in (-1, 1): turned(B, [(0.85, 0), (0.85, 0.35), (0.65, 0.4), (0.001, 0.25)], 10, lambda i, k: STEEL if k < 2 else hx("#FFF2C0"), mi, T(29.25, s * 1.15, 28.2) @ Ry(pi / 2))
    for q, L in ((-4.6, 3.6), (-5.8, 2.8)): turned(B, [(0.25, 0), (0.3, L * 0.6), (0.75, L), (0.55, L)], 10, BRASS, mi, T(20.2, q, 29.9) @ Ry(pi / 2)); rod(B, (20.4, q, 28.8), (20.4, q, 29.9), 0.2, 5, IRON, mi)
    # roof: three radiator fans under guards, the silencer and stack, walk strips
    for x in (-23.5, -15.5, -7.5):
        lathe(B, [(3.4, 24.6), (3.4, 25.8), (3.1, 26.1), (2.8, 25.9), (2.8, 25.0), (0.001, 25.0)], 10, lambda i, k: IRON if k < 4 else SOOT, mi, (x, 0, 0))
        for k in range(6):
            a = k * tau / 6; p = [pol(a, 0.6, 25.2), pol(a - 0.12, 2.6, 25.15), pol(a + 0.5, 2.6, 25.7), pol(a + 0.35, 0.6, 25.5)]
            f = B.quad([(x + q.x, q.y, q.z) for q in p], STEEL, mi)
        lathe(B, [(0.8, 25.4), (0.7, 25.9), (0.001, 26.0)], 8, IRON, mi, (x, 0, 0))
        for k in range(3): v = pol(k * pi / 3, 3.0, 26.05); rod(B, (x + v.x, v.y, v.z), (x - v.x, -v.y, v.z), 0.12, 4, STEEL, mi)
    rbeam(B, (4.0, 0, 25.4), (8.6, 5.0, 1.8), 0.8, hx("#5E5650"), mi, ch=0.6)
    lathe(B, [(1.5, 26.0), (1.35, 27.6), (1.6, 27.7), (1.6, 28.1), (1.1, 28.1), (0.001, 27.2)], 12, lambda i, k: SOOT if k > 3 else hx("#6A5248"), mi, (5.4, 0, 0))
    for y in (-5.6, 5.6): rbeam(B, (-8, y, 24.75), (40, 0.9, 0.35), 0.12, IRON, mi)
    # underneath: tank, bogies, ends
    loft(B, [[(x, y * k, 4.0 + z * k) for y, z in tube(7.6, 2.4, 1.4)] for x, k in ((-9, 0.88), (-8.2, 1), (8.2, 1), (9, 0.88))], hx("#3A3E44"), pl)
    for x in (-5, 5): loft(B, [[(x + q, y, 4.0 + z) for y, z in tube(7.8, 2.6, 1.5)] for q in (-0.5, 0.5)], STEEL, mi)
    for cx in (-19.4, 19.4): bogie(B, cx, 4.9, 3.6, 6.2, 8.0, mi)
    loft(B, [[(x, y, z) for y, z in [(p[0], 6.3 + p[1]) for p in tube(10.3 - q, 2.4 - q * 0.5, 0.6)]] for x, q in ((31.0, 0.3), (31.3, 0), (32.2, 0), (32.6, 0.3))], lambda c, n: CREAM, pl)
    for s in (-1, 1):
        for y in (3.4, 7.0): prism(B, [(32.45, 5.0), (32.75, 5.0), (32.75, 7.8), (32.45, 7.8)], s * y - 0.9, s * y + 0.9, 0.08, REDP, mi)
        turned(B, [(0.7, 0), (0.7, 0.5), (0.001, 0.6)], 10, lambda i, k: STEEL if k == 0 else hx("#F0A030"), mi, T(32.5, s * 9.0, 7.2) @ Ry(pi / 2))
    # the pilot: a swept plough of bars
    for k in range(-4, 5): rod(B, (31.6, k * 2.1, 4.4), (33.2 - abs(k) * 0.28, k * 1.9, 0.9), 0.32, 6, REDP, mi)
    rail(B, [(31.9, -8.4, 0.9), (32.7, -4, 0.8), (33.05, 0, 0.8), (32.7, 4, 0.8), (31.9, 8.4, 0.9)], 0.42, CREAM, mi)
    coupler(B, 32.2, 1, 5.2, mi); rbeam(B, (-31.3, 0, 6.3), (1.2, 20.2, 4.4), 0.5, CREAM, pl, "y"); coupler(B, -30.7, -1, 5.2, mi)
    panel(B, (-29.65, 0, 17.0), (0, -1, 0), (0, 0, 1), 4.6, 9.0, 0.7, 0.3, hx("#A03428"), pl); panel(B, (-29.9, 0, 19.4), (0, -1, 0), (0, 0, 1), 2.8, 2.6, 0.5, 0.3, CREAM, pl, gl, 0.35)
    B.finish("lib_rb2_loco_mv1", ao=0.30, top=0.26)


# ---- the coach ----------------------------------------------------------------------------------------------------------------
@model
def lib_rb2_coach_mv1():   # bounds of the old one: x +-40, y +-10.3, z 0.2 .. 26.5
    B = Builder(); nm = "mv1_coach"
    pl = B.mat(material(nm + "_paint", tex_neutral("mv1_steel", 3))); gl = B.mat(material(nm + "_glass", tex_glass("mv1_glass"))); mi = B.mat(material(nm + "_vc"))
    GOLD, GREY = hx("#D8B050"), hx("#7E838A")
    lv = [5.8, 7.0, 11.6, 12.2, 13.0, 19.4, 20.2]
    def liv(c, n):
        if n.z > 0.35 or c.z > 20.4: return GREY
        return SOOT if c.z < 7.0 else REDP if c.z < 11.6 else GOLD if c.z < 12.2 else hx("#C8BC9C") if 12.2 < c.z < 13.0 else REDP if c.z > 19.4 else CREAM
    loft(B, [sect(-38.4, 9.0, lv, 5.0, 2.8, 0.6), sect(-37.8, 9.8, lv, 5.6, 3.4, 0.7), sect(0, 9.8, lv, 5.6, 3.4, 0.7), sect(37.8, 9.8, lv, 5.6, 3.4, 0.7), sect(38.4, 9.0, lv, 5.0, 2.8, 0.6)], liv, pl)
    # eaves, roof ribs, the clerestory with its little lights
    for s in (-1, 1): rbeam(B, (0, s * 9.85, 20.5), (76.6, 0.7, 0.6), 0.2, hx("#5A5F66"), mi)
    for x in (-30, -15, 0, 15, 30):
        P = [p for p in sect(x, 9.95, [20.6], 5.7, 3.2, 0.7) if p[2] > 20.5]; rows = []
        rail(B, [P[k] for k in range(len(P))], 0.22, hx("#6A6F76"), mi, 4)
    loft(B, [[(x, y * k, 24.6 + (z * k)) for y, z in [(3.6, -1.2), (3.6, 0.5), (3.3, 1.2), (1.8, 1.7), (0, 1.9), (-1.8, 1.7), (-3.3, 1.2), (-3.6, 0.5), (-3.6, -1.2)]] for x, k in ((-34.4, 0.7), (-33.4, 1), (33.4, 1), (34.4, 0.7))], lambda c, n: hx("#8A8F96") if n.z > 0.2 else CREAM, pl)
    for s in (-1, 1):
        for x in range(-28, 29, 14): panel(B, (x, s * 3.6, 24.45), (-s, 0, 0), (0, 0, 1), 11.0, 1.1, 0.35, 0.2, REDP, mi, gl, 0.2, n=1, bev=0.08)
    def side():
        W = (-1, 0, 0); U = (0, 0, 1)
        for k in range(7):
            x = -25.8 + k * 8.6
            panel(B, (x, 9.8, 16.3), W, U, 6.4, 5.4, 1.0, 0.4, hx("#9A4A34"), pl, gl, 0.55)
            rbeam(B, (x, 10.05, 13.2), (6.8, 0.5, 0.45), 0.15, GOLD, mi, n=1)         # sill
        for x in (-21.5, -7.2, 7.2, 21.5): panel(B, (x, 9.8, 9.4), W, U, 12.6, 3.0, 0.4, 0.16, hx("#A83628"), pl)
        # the vestibule doors, grab rails, steps
        for x in (-34.4, 34.4):
            panel(B, (x, 9.8, 13.6), W, U, 5.0, 12.2, 0.8, 0.35, hx("#9A3024"), pl); panel(B, (x, 10.1, 16.5), W, U, 3.4, 4.6, 0.8, 0.12, CREAM, pl, gl, 0.4, bev=0.06)
            panel(B, (x, 10.12, 10.4), W, U, 3.4, 4.0, 0.4, 0.1, REDP, pl, bev=0.06, n=2); rbeam(B, (x + 1.8, 10.22, 13.2), (0.3, 0.15, 1.2), 0.07, BRASS, mi, "z", 0.04, n=1)
            for q in (-3.0, 3.0): rail(B, [(x + q, 9.75, 9), (x + q, 10.15, 9.5), (x + q, 10.15, 17.5), (x + q, 9.75, 18)], 0.14, BRASS, mi, 4)
            for z, y in ((5.4, 9.2), (3.2, 9.5)): rbeam(B, (x, y, z), (5.2, 1.6, 0.45), 0.15, STEEL, mi)
            for q in (-2.4, 2.4): prism(B, [(x + q - 0.2, 3.0), (x + q + 0.2, 3.0), (x + q + 0.2, 7), (x + q - 0.2, 7)], 8.6, 10.1, 0.08, IRON, mi)
        rail(B, [(-19, 8.6, 6.0), (-10.5, 8.6, 2.6), (10.5, 8.6, 2.6), (19, 8.6, 6.0)], 0.28, IRON, mi)     # truss rods, queen posts
        for x in (-10.5, 10.5): rod(B, (x, 8.6, 2.6), (x, 8.6, 6), 0.4, 6, IRON, mi)
        rbeam(B, (4.6, 6.6, 3.9), (8.6, 3.2, 3.4), 0.5, hx("#3E444A"), pl); panel(B, (4.6, 8.2, 3.9), W, U, 7.4, 2.4, 0.4, 0.15, hx("#565C64"), mi, bev=0.08, n=2)
        turned(B, [(0.001, -4.4), (1.1, -4.1), (1.5, -3.5), (1.5, 3.5), (1.1, 4.1), (0.001, 4.4)], 10, GREY, mi, T(-5.4, 6.8, 4.0) @ Ry(pi / 2))
    grab(B, side, ID); grab(B, side, MY)
    rbeam(B, (0, 0, 5.6), (75, 14, 1.4), 0.4, SOOT, mi)
    for cx in (-26, 26): bogie(B, cx, 4.7, 3.3, 6.0, 7.8, mi)
    # both ends: gangway bellows round a door, buffers, lamps, a ladder
    def end():
        rows = []
        for k in range(6): q = 0.0 if k % 2 else 0.55; rows.append([(38.2 + k * 0.336, y, 13.2 + z) for y, z in tube(4.4 - q, 7.0 - q, 1.0, 1)])
        loft(B, rows, hx("#3C3A3A"), mi, (True, True), sharp=2.0)
        panel(B, (39.88, 0, 13.0), (0, 1, 0), (0, 0, 1), 5.4, 11.6, 0.7, 0.1, hx("#A03428"), pl, bev=0.05); panel(B, (39.9, 0, 15.8), (0, 1, 0), (0, 0, 1), 3.4, 4.4, 0.7, 0.09, CREAM, pl, gl, 0.4, bev=0.04)
        for s in (-1, 1):
            panel(B, (38.35, s * 6.7, 16.2), (0, 1, 0), (0, 0, 1), 3.0, 4.6, 0.7, 0.3, hx("#9A4A34"), pl, gl, 0.4)
            turned(B, [(0.55, -1.6), (0.55, 0.4), (1.3, 0.5), (1.3, 0.8), (0.001, 1.0)], 10, STEEL, mi, T(38.95, s * 6.6, 7.4) @ Ry(pi / 2))
            turned(B, [(0.7, 0), (0.7, 0.5), (0.001, 0.7)], 10, lambda i, k: STEEL if k == 0 else hx("#E04028"), mi, T(38.3, s * 7.8, 11.0) @ Ry(pi / 2))
        rbeam(B, (38.4, 0, 6.6), (1.0, 18.4, 2.2), 0.4, SOOT, mi, "y"); coupler(B, 38.7, 1, 5.0, mi)
        for y in (6.4, 8.0): rod(B, (38.9, y, 8.6), (38.9, y, 21.4), 0.16, 5, STEEL, mi)
        for k in range(3): rod(B, (38.9, 6.4, 9.2 + k * 1.5), (38.9, 8.0, 9.2 + k * 1.5), 0.13, 5, STEEL, mi)
    grab(B, end, ID); grab(B, end, MX)
    for x in (-24, -8, 8, 24): turned(B, [(0.9, 0), (0.8, 0.6), (1.1, 0.7), (0.9, 1.0), (0.001, 1.15)], 10, hx("#9AA0A6"), mi, T(x, 6.0, 23.5) @ Rx(-0.35))
    # stand on the rails exactly where the old one did
    for v in B.bm.verts: v.co.z += 0.2
    B.finish("lib_rb2_coach_mv1", ao=0.30, top=0.26)


# ---- crates ---------------------------------------------------------------------------------------------------------------------
def frame_xy(B, fn, k): grab(B, fn, Rz(k * pi / 2))

@model
def lib_crate_a_mv1():   # bounds of the old one: x -1.02 .. 1.06, y -1.10 .. 1.02, z 0 .. 2.02 (placed x 4 - 5)
    B = Builder(); nm = "mv1_crate"; rnd = random.Random(SEEDMV + 1)
    wd = B.mat(material(nm + "_wood", tex_grain("mv1_grain", 5))); mi = B.mat(material(nm + "_vc"))
    tones = [hx(h) for h in ("#B98A56", "#A67846", "#C79A66", "#B08050", "#9C7042")]; FR, NAIL = hx("#8A5E36"), hx("#4C4A48")
    def plank(c, s, col, ax="x", rot=0.0, piv=None, r=0.035):
        def f(): rbeam(B, (0, 0, 0), s, r, col, wd, ax, 0.03, uv=0.9)
        grab(B, f, T(*c) @ (Ry(rot) if rot else ID) @ T(0, 0, 0))
    def nails(pts, y):
        for x, z in pts: turned(B, [(0.034, 0), (0.026, 0.018), (0.001, 0.022)], 6, NAIL, mi, T(x, y, z) @ Rx(pi / 2))
    loft(B, [[(x * 0.9, y * 0.9, z) for x, y in ((1, 1), (-1, 1), (-1, -1), (1, -1))] for z in (0.14, 1.9)], hx("#2A1E14"), mi)   # the dark behind the gaps
    def side(k):
        def f():
            z = 0.12; hs = [0.40, 0.46, 0.38, 0.44]; rnd.shuffle(hs)
            for h in hs: plank((rnd.uniform(-0.012, 0.012), -0.915 + rnd.uniform(-0.012, 0.008), z + h / 2), (1.78, 0.085, h - 0.028), tones[rnd.randrange(5)]); z += h
            for q in (0.19, 1.77): plank((0, -0.975, q), (1.52, 0.07, 0.2), FR)                               # rails
            for x in (-0.84, 0.84): plank((x, -0.972, 0.98), (0.2, 0.08, 1.84), FR, "z"); nails([(x, q) for q in (0.2, 0.62, 1.08, 1.5, 1.8)], -1.01)
            a = math.atan2(1.38, 1.46) * (1 if k % 2 else -1); plank((0, -0.968, 0.98), (1.86, 0.06, 0.18), hx("#966A3E"), rot=a)
            nails([(x, 0.98 - x * math.tan(a)) for x in (-0.36, 0.36)], -0.997)
        return f
    for k in range(4): frame_xy(B, side(k), k)
    # corner irons: folded plates with three rounded lips, screwed on
    for sx in (-1, 1):
        for sy in (-1, 1):
            for z0, sg in ((0.02, 1), (2.0, -1)):
                def iron():
                    P = [(0.74, 1.018), (1.018, 1.018), (1.018, 0.74), (0.98, 0.74), (0.9, 0.9), (0.74, 0.98)]
                    loft(B, [[(x, y, z0 + sg * z) for x, y in P] for z in (0, 0.02, 0.24, 0.26)], NAIL, mi)
                    for q in (0.14,): turned(B, [(0.03, 0), (0.001, 0.016)], 6, STEEL, mi, T(0.84, 1.016, z0 + sg * q) @ Rx(-pi / 2)); turned(B, [(0.03, 0), (0.001, 0.016)], 6, STEEL, mi, T(1.016, 0.84, z0 + sg * q) @ Ry(pi / 2))
                grab(B, iron, Matrix.Diagonal((sx, sy, 1, 1)))
    # the lid: five boards under two battens; skids under the crate
    x = -0.9
    for w in (0.36, 0.33, 0.40, 0.34, 0.37): plank((x + w / 2, rnd.uniform(-0.01, 0.01), 1.92), (w - 0.025, 1.82, 0.08), tones[rnd.randrange(5)], "y"); x += w
    for y in (-0.62, 0.62):
        plank((0, y, 1.975), (1.7, 0.2, 0.07), FR)
        for q in (-0.7, -0.35, 0, 0.35, 0.7): turned(B, [(0.034, 0), (0.001, 0.014)], 6, NAIL, mi, T(q, y, 2.008))
        plank((0, y, 0.06), (1.9, 0.24, 0.12), hx("#6E4A2C"))
    # the violet shipping plate, a rope handle on each end
    panel(B, (-0.02, -1.0, 1.20), (1, 0, 0), (0, 0, 1), 0.98, 0.42, 0.08, 0.05, hx("#6A3A92"), mi, bev=0.02); panel(B, (-0.02, -1.048, 1.20), (1, 0, 0), (0, 0, 1), 0.86, 0.30, 0.06, 0.012, hx("#7E4CAA"), mi, bev=0.01)
    prism(B, [(0.22, 1.2), (0.30, 1.29), (0.38, 1.2), (0.30, 1.11)], -1.075, -1.055, 0.004, CREAM, mi)
    for k in range(3): B.quad([(-0.36, -1.063, 1.10 + k * 0.08), (0.08 - 0.12 * (k == 0), -1.063, 1.10 + k * 0.08), (0.08 - 0.12 * (k == 0), -1.063, 1.13 + k * 0.08), (-0.36, -1.063, 1.13 + k * 0.08)], CREAM, mi)
    for s in (-1, 1):
        def rope():
            for y in (-0.3, 0.3): rbeam(B, (0.985, y, 1.36), (0.07, 0.13, 0.2), 0.03, NAIL, mi, "x", 0.02)
            rail(B, [(0.98, -0.3, 1.38), (1.035, -0.29, 1.3), (1.04, -0.2, 1.16), (1.04, 0, 1.09), (1.04, 0.2, 1.16), (1.035, 0.29, 1.3), (0.98, 0.3, 1.38)], 0.034, hx("#D8C08C"), mi, 6)
        grab(B, rope, ID if s > 0 else Rz(pi))
    B.finish("lib_crate_a_mv1", ao=0.34, top=0.28)


@model
def lib_crate_b_mv1():   # bounds of the old one: x +-1.10, y +-1.00, z 0 .. 1.95 (cutscenes only: vertex colours)
    B = Builder(); mi = B.mat(material("mv1_case_vc")); OL, OD, OLT = hx("#6B7D5A"), hx("#4A5840"), hx("#7F9169")
    def ring(z, hx_, hy, r): return [(x, y, z) for x, y in tube(hx_, hy, r, 2)]
    # one pressed body: a ribbed wall that swells and sinks, a rounded foot, the lid's lip and its domed top
    zs = [(0.05, .94, .84), (0.12, 1.0, .9), (0.42, 1.0, .9), (0.47, 1.05, .95), (0.57, 1.05, .95), (0.62, 1.0, .9), (0.98, 1.0, .9), (1.03, 1.05, .95), (1.13, 1.05, .95), (1.18, 1.0, .9), (1.44, 1.0, .9), (1.45, .97, .87), (1.49, .97, .87), (1.50, 1.05, .95), (1.72, 1.05, .95), (1.82, .99, .89), (1.84, .80, .70), (1.89, .74, .64)]
    loft(B, [ring(z, a, b, 0.17) for z, a, b in zs], lambda c, n: SOOT if 1.44 < c.z < 1.50 else OLT if n.z > 0.6 else OD if (0.45 < c.z < 0.6 or 1.0 < c.z < 1.16) else OL, mi, sharp=0.5)
    for s in (-1, 1): rbeam(B, (s * 0.62, 0, 0.05), (0.3, 1.7, 0.1), 0.03, SOOT, mi, "y", 0.03)
    for x in (-0.5, 0.5):   # over-centre latches: a hooked plate on a keeper
        rbeam(B, (x, -0.945, 1.52), (0.24, 0.10, 0.40), 0.04, STEEL, mi, "z", 0.03); rbeam(B, (x, -0.98, 1.36), (0.18, 0.05, 0.14), 0.02, hx("#5A6066"), mi); rod(B, (x - 0.13, -0.975, 1.66), (x + 0.13, -0.975, 1.66), 0.028, 6, SOOT, mi, caps=True)
        rbeam(B, (x, 0.96, 1.47), (0.26, 0.08, 0.16), 0.03, STEEL, mi)
    for s in (-1, 1):   # recessed drop handles
        def f():
            panel(B, (1.0, 0, 0.80), (0, 1, 0), (0, 0, 1), 0.72, 0.30, 0.07, 0.035, OD, mi, bev=0.02)
            for y in (-0.27, 0.27): rbeam(B, (1.05, y, 0.85), (0.09, 0.10, 0.14), 0.03, STEEL, mi)
            rail(B, [(1.05, -0.27, 0.86), (1.07, -0.26, 0.74), (1.07, -0.19, 0.69), (1.07, 0.19, 0.69), (1.07, 0.26, 0.74), (1.05, 0.27, 0.86)], 0.03, SOOT, mi)
        grab(B, f, ID if s > 0 else Rz(pi))
    for sx in (-1, 1):      # rubber corner bumpers, rounded, top and foot
        for sy in (-1, 1):
            for z in (0.17, 1.62):
                def g():
                    out = [(0.70, 1.0), (0.93, 1.0), (1.06, 0.96), (1.10, 0.83), (1.10, 0.60), (1.0, 0.60), (0.98, 0.84), (0.86, 0.90), (0.70, 0.90)]
                    loft(B, [[(0.9 + (x - 0.9) * q, 0.8 + (y - 0.8) * q, z + d) for x, y in out] for d, q in ((-0.13, 0.9), (-0.09, 1), (0.09, 1), (0.13, 0.9))], SOOT, mi)
                grab(B, g, Matrix.Diagonal((sx, sy, 1, 1)))
    panel(B, (-0.35, -0.9, 0.80), (1, 0, 0), (0, 0, 1), 0.86, 0.28, 0.06, 0.03, hx("#D8A432"), mi, bev=0.015)
    for k in range(4): B.quad([(-0.72 + k * 0.2, -0.935, 0.68), (-0.62 + k * 0.2, -0.935, 0.68), (-0.54 + k * 0.2, -0.935, 0.92), (-0.64 + k * 0.2, -0.935, 0.92)], SOOT, mi)
    turned(B, [(0.10, 0), (0.10, 0.03), (0.06, 0.05), (0.001, 0.05)], 10, BRASS, mi, T(0.55, -0.9, 0.80) @ Rx(pi / 2))   # pressure valve
    for y in (-0.28, 0.28): rbeam(B, (0, y, 1.90), (1.3, 0.10, 0.05), 0.02, OD, mi)
    turned(B, [(0.12, 0), (0.1, 0.05), (0.001, 0.055)], 10, STEEL, mi, T(0.55, 0, 1.885))
    B.finish("lib_crate_b_mv1", ao=0.34, top=0.28)


# ---- timber pieces ------------------------------------------------------------------------------------------------------------------
LOW = [False]                                           # the far version of the same piece: fewer sides, no small fittings
def far(fn):
    def g():
        LOW[0] = True
        try: fn()
        finally: LOW[0] = False
    MODELS[fn.__name__.replace("_mv1", "_lod_mv1")] = g
    return fn
OAK, OAKD, OAKL, STRAP, ROPE = hx("#A87C4E"), hx("#7C5834"), hx("#C49A68"), hx("#4A4A4E"), hx("#CDB07A")
def shade(c, k): return (min(1, c[0] * k), min(1, c[1] * k), min(1, c[2] * k), 1)
def trunk(B, a, b, rad, mi, rnd, col=OAK):              # a round pole, its grain along it
    if LOW[0]: return rod(B, a, b, rad, 5, col, mi)
    a, b = Vector(a), Vector(b); d = b - a; q = Vector((0, 0, 1)).rotation_difference(d.normalized()); L = d.length; k = rnd.uniform(0, 50); sg = 7; rows = []
    bend = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), 0)) * rad * 0.35
    for t in (0, 0.33, 0.67, 1.0):
        rows.append([a + q @ (Vector((math.cos(j / sg * tau) * w, math.sin(j / sg * tau) * w, t * L)) + bend * math.sin(pi * t)) for j in range(sg) for w in [rad * (1.05 - 0.1 * t) * (1 + 0.12 * noise.noise(Vector((math.cos(j / sg * tau) * 1.3 + k, math.sin(j / sg * tau) * 1.3, t * 4))))]])
    fs = loft(B, rows, col, mi, sharp=1.1)
    for f in fs[:-2]:
        for l in f.loops: c = q.inverted() @ (l.vert.co - a); l[B.uv].uv = (c.z * 0.05, (math.atan2(c.y, c.x) / tau) * rad * 0.8)
        if max(l[B.uv].uv.y for l in f.loops) - min(l[B.uv].uv.y for l in f.loops) > rad * 0.4:      # (the seam)
            for l in f.loops:
                if l[B.uv].uv.y < 0: l[B.uv].uv.y += rad * 0.8
    for f in fs[-2:]: B.facecol[f] = hx("#D8B98A")
    return fs
def lashing(B, c, rad, mi, tilt=0.6):                   # turns of rope round a crossing
    if LOW[0]: return
    for z, t in ((-0.32, tilt), (0.22, tilt), (0.0, -tilt)): torus(B, (c[0], c[1], c[2] + z), rad, 0.27, 8, 3, ROPE, mi, axis=(0, math.sin(t), math.cos(t)))
def studs(B, pts, M, mi, rad=0.16, col=STRAP):
    if LOW[0]: return
    for x, y, z in pts: turned(B, [(rad, 0), (0.001, rad * 0.6)], 6, col, mi, T(x, y, z) @ M)
def cloth(B, G, col, mi, su, sv, thick=0.16):           # a two-sided sheet from a grid of points; col(i, j)
    for back in (False, True):
        off = [[None] * len(G[0]) for _ in G]
        for i in range(len(G)):
            for j in range(len(G[0])):
                a = G[min(i + 1, len(G) - 1)][j] - G[max(i - 1, 0)][j]; b = G[i][min(j + 1, len(G[0]) - 1)] - G[i][max(j - 1, 0)]
                off[i][j] = B.bm.verts.new(G[i][j] - (a.cross(b).normalized() * thick if back else Vector((0, 0, 0))))
        for i in range(len(G) - 1):
            for j in range(len(G[0]) - 1):
                ij = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]; ij = ij[::-1] if back else ij
                f = B.bm.faces.new([off[a][b] for a, b in ij]); f.smooth = True; f.material_index = mi; c = col(i, j); B.facecol[f] = shade(c, 0.62) if back else c
                for l, (a, b) in zip(f.loops, ij): l[B.uv].uv = (a * su, b * sv)


@far
@model
def lib_wagon_mv1():   # bounds of the old one: x -8.20 .. 8.95, y -32.1 .. 16.0 (front -Y), z -0.1 .. 21.5
    B = Builder(); nm = "mv1_wagon"; rnd = random.Random(SEEDMV + 3); low = LOW[0]
    wd = B.mat(material(nm + "_wood", tex_grain("mv1_grain", 5))); cv = B.mat(material(nm + "_canvas", tex_canvas("mv1_canvas", hx("#F2E8D2"), hx("#CDBB98"), seed=6))); mi = B.mat(material(nm + "_vc"))
    PT, TRIM = hx("#4E8068"), hx("#D8B050")
    def sheer(y): return 0.9 * ((y - 1) / 13.0) ** 2 * (1.25 if y < 1 else 1)          # the box rises to both ends
    ys = [-12, -4, 6, 14] if low else [-12, -9, -5, 1, 7, 11, 14]
    def strake(x, z, h, t, col):                                                       # a side board, bent with the sheer and leaning out
        rows = []
        for y in ys:
            zz = z + sheer(y); o = (z - 7.0) * 0.10
            rows.append([(x + o + a, y, zz + b) for a, b in ((t, 0.05), (t, h - 0.05), (0, h - 0.05), (0, 0.05))])
        return loft(B, rows, col, wd, s=0.09)
    for k in range(4): rbeam(B, (-4.05 + k * 2.7, 1.0, 6.3 + 0.03 * (k % 2)), (2.6, 25.6, 0.61), 0.2, shade(OAK, 0.9 + 0.08 * (k % 3)), wd, "y", uv=0.09)
    def side():
        for k in range(3): strake(5.25, 6.7 + k * 1.55, 1.5, 0.5, shade(PT, (1.0, 0.88, 1.06)[k]))
        strake(5.2, 11.35, 0.45, 0.85, TRIM if low else OAKD)
        for y in (-10.6, -4.6, 1.4, 7.4, 12.8):
            z = sheer(y); rbeam(B, (5.98, y, 8.9 + z), (0.42, 0.75, 5.6), 0.15, OAKD, wd, "z", 0.08, uv=0.09); studs(B, [(6.2, y, 7.3 + z), (6.2, y, 10.6 + z)], Ry(pi / 2), mi, 0.2)
            if not low: rail(B, [(6.2, y + 0.8, 10.9 + z), (6.55, y + 0.9, 11.6 + z), (6.35, y + 0.4, 12.7 + z)], 0.09, ROPE, mi, 4)
    grab(B, side, ID); grab(B, side, MX)
    for y, dz in ((-12.3, 0.9), (14.1, 0.75)):
        for k in range(3): rbeam(B, (0, y, 7.55 + k * 1.55 + dz), (11.0 + k * 0.3, 0.5, 1.45), 0.15, shade(PT, (0.96, 1.05, 0.9)[k]), wd, uv=0.09)
    if not low:
        for s in (-1, 1): rbeam(B, (s * 3.4, 14.5, 9.9), (0.5, 0.35, 4.4), 0.1, STRAP, mi, "z"); rail(B, [(s * 5.9, 14.0, 11.9), (s * 5.6, 15.0, 10.0), (s * 4.0, 14.8, 8.6)], 0.12, STRAP, mi, 4)
    # wheels: a tyred felloe, tapered spokes, a turned hub
    def wheel(x, y, rr, n):
        def f():
            sg = 12 if low else 20
            lathe(B, [(rr - 0.75, -0.42), (rr - 0.12, -0.48), (rr, -0.42), (rr, 0.42), (rr - 0.12, 0.48), (rr - 0.75, 0.42), (rr - 0.75, -0.42)], sg, lambda i, k: STRAP if k in (1, 2, 3) else shade(OAK, 1.0 if i % (sg // 5) else 0.72), mi)
            lathe(B, [(0.5, -0.9), (0.95, -0.7), (1.05, 0.2), (0.8, 0.9), (0.55, 1.05), (0.5, 1.3), (0.001, 1.35)] if not low else [(0.9, -0.6), (0.9, 0.6), (0.001, 1.2)], 7 if low else 10, lambda i, k: OAKD if k < 3 else BRASS if k > 3 else STRAP, mi)
            for k in range(n):
                a = (k + 0.5) / n * tau; p, q = pol(a, 0.8, 0.25), pol(a, rr - 0.6, 0.0)
                if low: rod(B, p, q, 0.24, 3, OAKL, mi)
                else:
                    m = p.lerp(q, 0.4); d = pol(a + pi / 2, 1, 0); u = Vector((0, 0, 1)); rows = [[c + d * w * x0 + u * w * y0 for x0, y0 in ((1, .7), (-1, .7), (-1, -.7), (1, -.7))] for c, w in ((p, 0.2), (m, 0.3), (q, 0.22))]
                    loft(B, rows, OAKL, mi, sharp=2.0)
        grab(B, f, T(x, y, rr) @ (Ry(pi / 2) if x > 0 else Ry(-pi / 2)))
    for x in (-7.0, 7.0): wheel(x, -7.2, 4.0, 10); wheel(x, 9.0, 4.9, 12)
    for y, rr in ((-7.2, 4.0), (9.0, 4.9)):
        rbeam(B, (0, y, rr), (14.4, 1.1, 1.2), 0.3, OAKD, wd, uv=0.09); rbeam(B, (0, y, rr + (1.5 if rr < 4.5 else 1.0)), (9.4, 1.7, 1.3), 0.35, OAK, wd, uv=0.09)
    rod(B, (0, -7.2, 4.6), (0, 9, 4.6), 0.55, 6, OAKD, mi)
    # the bonnet: canvas over six hoops, slack between them, puckered at both ends, a scalloped hem
    H = 8 if low else 14; st = [-12.8, -11.4, -6.4, -1.4, 3.6, 8.6, 13.6, 15.2] if low else [-12.8, -11.6, -9, -6.5, -4, -1.5, 1, 3.5, 6, 8.5, 11, 13.8, 15.2]; G = []
    for i, y in enumerate(st):
        end = i in (0, len(st) - 1); hoop = low or i % 2 == 1; e = 0.90 if end else 1.0 if hoop else 0.955; row = []
        for k in range(H + 1):
            a = pi * k / H; pk = 1 - (0.05 * (k % 2) if end and not low else 0)
            lean = 1.0 if 0 < k < H else 0.98
            row.append(Vector((math.cos(a) * 6.45 * (e if 0 < k < H else 1) * pk * lean, y + (0.25 if k % 2 and end else 0) * (1 if y > 0 else -1), 11.4 + sheer(y) * 0.6 + (math.sin(a) ** 0.82) * (9.95 - sheer(y) * 0.6) * e * pk - (0.55 * (0 if hoop else 1) if k in (0, H) else 0))))
        G.append(row)
    cloth(B, G, lambda i, j: shade(hx("#F4ECDA"), (1.04 if i % 2 else 0.95) * (0.93 if j in (0, H - 1) else 1)), cv, 0.18, 0.16)
    if not low:
        for y in (-11.6, -6.5, -1.5, 3.5, 8.5, 13.8): rail(B, [(math.cos(pi * k / 8) * 6.2, y, 11.0 + sheer(y) * 0.6 + math.sin(pi * k / 8) ** 0.82 * 9.75) for k in range(9)], 0.22, OAKD, mi, 4)
    # driver's box: seat on two leaf springs, a back rail, the foot board, brake lever, lantern
    rbeam(B, (0, -14.0, 11.2), (10.2, 2.5, 0.65), 0.25, OAKL, wd, uv=0.09); rbeam(B, (0, -12.9, 13.2), (10.2, 0.45, 1.3), 0.2, OAK, wd, uv=0.09)
    for s in (-1, 1):
        rbeam(B, (s * 4.4, -12.9, 12.2), (0.45, 0.4, 2.2), 0.1, STRAP, mi, "z")
        if not low: rail(B, [(s * 3.9, -12.6, 9.4), (s * 3.9, -14.0, 9.0), (s * 3.9, -15.1, 10.0), (s * 3.9, -14.4, 10.9)], 0.24, STRAP, mi, 4)
    rbeam(B, (0, -14.6, 7.3), (10.0, 2.6, 0.5), 0.2, OAK, wd, uv=0.09); grab(B, lambda: rbeam(B, (0, 0, 0), (10.0, 1.6, 0.5), 0.2, OAKD, wd, uv=0.09), T(0, -16.3, 7.8) @ Rx(-0.75))
    rail(B, [(6.6, -11.4, 6.2), (6.7, -11.9, 10), (6.8, -12.6, 13.4)], 0.2, STRAP, mi, 5); turned(B, [(0.001, -0.5), (0.34, -0.2), (0.34, 0.3), (0.001, 0.5)], 6, RED, mi, T(6.82, -12.7, 13.7))
    turned(B, [(0.8, 0), (0.85, 0.3), (0.6, 0.45), (0.62, 1.7), (0.85, 1.8), (0.3, 2.5), (0.001, 2.5)], 6 if low else 10, lambda i, k: hx("#FFD98A") if k == 2 else BRASS, mi, T(-6.95, -12.2, 8.3))
    if not low: rail(B, [(-6.95, -12.9, 10.5), (-6.95, -12.7, 11.6), (-6.95, -11.6, 11.6), (-6.95, -11.5, 10.5)], 0.08, STRAP, mi, 4); rod(B, (-5.8, -12.2, 11.6), (-7.2, -12.2, 11.6), 0.16, 5, STRAP, mi)
    # a bulging water keg in its cradle, a tool chest on the other side, sacks at the tail
    keg = [(0.95, -2.2), (1.25, -1.5), (1.42, 0), (1.25, 1.5), (0.95, 2.2), (0.8, 2.1), (0.001, 2.1)]
    grab(B, lambda: (lathe(B, keg, 8 if low else 12, lambda i, k: shade(OAK, 1.08 if i % 2 else 0.92) if k < 4 else OAKD, wd, uvu=3), [torus(B, (0, 0, z), q, 0.13, 12, 4, STRAP, mi) for z, q in (() if low else ((-1.6, 1.22), (1.6, 1.22), (-0.6, 1.42), (0.6, 1.42)))]), T(7.5, 0.4, 8.7))
    rbeam(B, (7.3, 0.4, 6.3), (3.0, 3.0, 0.5), 0.15, OAKD, wd, uv=0.09)
    if not low: rod(B, (8.8, 0.4, 7.6), (8.95, 0.4, 7.6), 0.2, 6, BRASS, mi, caps=True)
    rbeam(B, (-7.1, 1.0, 8.3), (1.9, 5.4, 2.3), 0.25, OAK, wd, "y", 0.2, uv=0.09); rbeam(B, (-7.15, 1.0, 9.6), (2.1, 5.8, 0.7), 0.2, OAKD, wd, "y", 0.15, uv=0.09)
    if not low:
        for c, q in (((-2.6, 11.4, 8.6), 1.0), ((1.4, 11.0, 8.9), 1.15), ((-0.6, 9.2, 8.8), 1.0)): B.blob((c[0], c[1], c[2] - 1.6), (2.1 * q, 1.5 * q, 1.9 * q), 2, 1.0, hx("#C8AE80"), cv, rnd)
        rbeam(B, (3.0, 5.6, 8.4), (3.6, 4.0, 3.4), 0.3, OAKL, wd, uv=0.09)
    # the pole, its double tree, swing trees with rings, the neck yoke
    if low: rod(B, (0, -7, 4.2), (0, -31.8, 1.5), 0.5, 5, OAK, mi)
    else: trunk(B, (0, -7, 4.2), (0, -31.6, 1.5), 0.58, wd, rnd)
    for x in (-1.5, 1.5): rod(B, (x * 1.6, -7.4, 4.4), (x * 0.2, -13.0, 3.55), 0.32, 5, OAKD, mi)
    turned(B, [(0.55, 0), (0.72, 0.2), (0.72, 0.8), (0.001, 1.0)], 8, STRAP, mi, T(0, -31.1, 1.55) @ Rx(pi / 2))
    for y, z, w in ((-14.6, 3.9, 8.6), (-30.0, 2.35, 8.6)):
        rbeam(B, (0, y, z), (w, 0.9, 0.8), 0.25, OAKD, wd, uv=0.09)
        if not low:
            for s in (-1, 1): torus(B, (s * (w / 2 - 0.5), y - 0.6, z - 0.35), 0.42, 0.11, 8, 4, STRAP, mi, axis=(1, 0.3, 0)); torus(B, (s * (w / 2 - 0.5), y, z), 0.5, 0.1, 8, 4, STRAP, mi, axis=(1, 0, 0))
    B.finish("t", ao=0.30, top=0.28)


@far
@model
def lib_scaffold_mv1():   # bounds of the old one: x +-19, y -14.33 .. 5.49 (ladder in front, -Y), z -0.1 .. 37.93
    B = Builder(); nm = "mv1_scaf"; rnd = random.Random(SEEDMV + 5); low = LOW[0]
    wd = B.mat(material(nm + "_wood", tex_grain("mv1_grain", 5))); cv = B.mat(material(nm + "_canvas", tex_canvas("mv1_canvas", hx("#F2E8D2"), hx("#CDBB98"), seed=6))); mi = B.mat(material(nm + "_vc")); X = (-17.4, -6, 6, 17.4); F, K = -5.4, 3.6
    for x in X:
        for y in (F, K):
            q = 0.82 + rnd.uniform(-0.05, 0.08); trunk(B, (x + rnd.uniform(-0.25, 0.25), y, 0.25), (x, y, 36.2 + rnd.uniform(-0.9, 1.6)), q, wd, rnd, shade(OAKL, rnd.uniform(0.85, 1.0)))
            turned(B, [(1.7, -0.1), (1.65, 0.3), (1.2, 0.45), (0.001, 0.45)], 6 if low else 9, OAKD, wd, T(x, y, 0))          # sole pads
    for z in (11.4, 23.4, 34.4):
        for y in (F - 1.35, K + 1.25):
            trunk(B, (-18.9, y, z - 0.6 + rnd.uniform(-0.2, 0.2)), (18.9, y, z - 0.6 + rnd.uniform(-0.2, 0.2)), 0.62, wd, rnd, shade(OAK, rnd.uniform(0.9, 1.05)))
        for x in X:
            trunk(B, (x + 1.2, F - 2.2, z + 0.3), (x + 1.2, K + 1.5, z + 0.3), 0.5, wd, rnd, OAKD); lashing(B, (x, F - 0.55, z - 0.5), 1.42, mi)
        # the deck: long boards two bays each, lapped over the putlogs, ends uneven; one short on the middle lift
        for j in range(4):
            y = F + 0.4 + j * 2.45
            for i in range(2):
                L = 18.3 + rnd.uniform(-1.2, 0.2); cx = (-9.2 if i == 0 else 9.2) + rnd.uniform(-0.4, 0.4)
                if z == 23.4 and j == 0 and i == 1: L, cx = 10.5, 4.6                                                 # (left clear for the ladder)
                col = shade((OAK, OAKL, shade(OAK, 0.84))[rnd.randrange(3)], rnd.uniform(0.92, 1.08))
                def bd(): rbeam(B, (0, 0, 0), (L, 2.26, 0.61), 0.12, col, wd, uv=0.055)
                grab(B, bd, T(cx, y, z + 1.12 + 0.05 * i + rnd.uniform(0, 0.06)) @ Rz(rnd.uniform(-0.012, 0.012)))
                studs(B, [(cx + q, y + o, z + 1.44) for q in (-L / 2 + 0.7, L / 2 - 0.7) for o in (-0.6, 0.6)], ID, mi, 0.17)
    for i in range(3):   # sway braces in front, across the ends, along the back
        a, b = (X[i], F - 0.95, 1.2), (X[i + 1], F - 0.95, 10.2)
        if i % 2: a, b = (a[0], a[1], b[2]), (b[0], b[1], a[2])
        trunk(B, a, b, 0.46, wd, rnd, OAKD); lashing(B, (a[0], F - 0.4, a[2]), 1.1, mi, 0.9)
    for s in (-1, 1): trunk(B, (s * 18.3, F, 12.8), (s * 18.3, K, 22.4), 0.44, wd, rnd, OAKD); trunk(B, (s * 18.3, K, 24.6), (s * 18.3, F, 33.4), 0.44, wd, rnd, OAKD)
    for z in (16.6, 28.4): rail(B, [(-18.4, K + 0.95, z)] + [(x, K + 0.9, z - (0.0 if k % 2 else 0.7)) for k, x in enumerate((-11.7, -6, 0, 6, 11.7))] + [(18.4, K + 0.95, z)], 0.2, ROPE, mi, 4)     # rope guard rails
    # the ladder: two poles, flat worn rungs let through them
    foot, head = Vector((12, -14.0, 0.1)), Vector((12, -6.9, 27.2))
    for s in (-1, 1): trunk(B, foot + Vector((s * 1.95, 0, 0)), head + Vector((s * 1.65, 0, 0)), 0.46, wd, rnd, OAKL)
    for k in range(1, 12):
        c = foot.lerp(head, k / 12); w = 2.45 - 0.3 * k / 12; rod(B, c + Vector((-w, 0, 0)), c + Vector((w, 0, 0)), 0.3, 4 if low else 6, OAK, mi, caps=not low)
    # a hoist: a beam, a sheave in its cheeks, the fall with a coopered bucket
    trunk(B, (-10, K, 35.6), (-10, -10.2, 35.9), 0.55, wd, rnd, OAKD); turned(B, [(1.35, -0.4), (0.95, -0.1), (0.95, 0.1), (1.35, 0.4), (0.001, 0.4)][::1], 8 if low else 12, STRAP, mi, T(-10, -9.0, 33.7) @ Ry(pi / 2))
    if not low:
        turned(B, [(0.001, -0.42), (1.35, -0.4)], 12, STRAP, mi, T(-10, -9.0, 33.7) @ Ry(pi / 2))
        for s in (-1, 1): rbeam(B, (-10 + s * 0.62, -9.0, 34.2), (0.25, 0.8, 2.6), 0.08, STEEL, mi, "z")
    rod(B, (-10, -10.0, 33.7), (-10, -10.0, 21.2), 0.17, 4, ROPE, mi); rail(B, [(-10, -8.0, 33.6), (-9.6, -7.2, 24), (-9.2, -6.9, 13.4)], 0.17, ROPE, mi, 4)
    turned(B, [(0.001, 16.5), (1.15, 16.5), (1.3, 17.3), (1.42, 18.1), (1.65, 19.5), (1.5, 19.5), (1.2, 18.7), (0.001, 18.7)], 8 if low else 12, lambda i, k: STRAP if k in (2,) else hx("#B8AC98") if k > 5 else shade(OAK, 1.1 if i % 2 else 0.9), mi, T(-10, -10.0, 0))
    rail(B, [(-11.6, -10, 19.2), (-11.2, -10, 20.6), (-10, -10, 21.3), (-8.8, -10, 20.6), (-8.4, -10, 19.2)], 0.12, STRAP, mi, 4)
    # a dust sheet tied along the top ledger, its foot stirring
    nx, nz = (4, 2) if low else (12, 6)
    G = [[Vector((-5.7 + 11.4 * i / nx, 5.0 + (0.10 + 0.45 * j / nz) * math.sin(i * 1.55 + j * 0.5) * 0.3, 34.2 - 9.6 * j / nz - (0.55 * abs(math.sin(i * pi / 3)) if j == 0 else 0) - (0.5 * math.sin(i * 0.8) if j == nz else 0))) for i in range(nx + 1)] for j in range(nz + 1)]
    cloth(B, G, lambda i, j: shade(hx("#E8D9B4"), 1.0 if j % 2 else 0.93), cv, 0.22, 0.16)
    if not low:
        for q in (-5.6, -1.9, 1.9, 5.6): torus(B, (q, K + 1.25, 33.9), 0.85, 0.12, 8, 3, ROPE, mi, axis=(1, 0, 0))
        # left on the decks: a tool box, bricks, a mortar pan with a trowel, a coil of rope
        rbeam(B, (3.4, -2.4, 13.75), (3.6, 1.9, 1.5), 0.25, hx("#A8442E"), mi); rbeam(B, (3.4, -2.4, 14.65), (3.7, 2.0, 0.4), 0.12, hx("#8A3424"), mi); rail(B, [(2.2, -2.4, 14.8), (2.5, -2.4, 15.6), (4.3, -2.4, 15.6), (4.6, -2.4, 14.8)], 0.14, STEEL, mi, 4)
        for j in range(3):
            for i in range(3 - j): grab(B, lambda: rbeam(B, (0, 0, 0), (1.9, 1.0, 0.75), 0.1, shade(hx("#B8694A"), rnd.uniform(0.85, 1.1)), mi), T(-5.4 + i * 2.05 + j, 0.6 + 0.1 * j, 25.2 + j * 0.78) @ Rz(rnd.uniform(-0.07, 0.07)))
        turned(B, [(0.001, 0), (1.5, 0), (2.0, 0.9), (1.85, 0.95), (1.5, 0.45), (0.001, 0.6)], 12, lambda i, k: STEEL if k < 4 else hx("#B4A894"), mi, T(-12.6, -1.6, 12.85))
        for q in range(3): torus(B, (14.6, 0.8, 24.95 + q * 0.38), 1.35 - q * 0.08, 0.22, 10, 3, ROPE, mi)
    for v in B.bm.verts: v.co.z = min(v.co.z, 37.9)
    B.finish("t", ao=0.28, top=0.30)


@far
@model
def lib_trough_mv1():   # bounds of the old one: x +-14.42, y +-4.40, z 0 .. 8.9
    B = Builder(); nm = "mv1_trough"; rnd = random.Random(SEEDMV + 7); low = LOW[0]; wd = B.mat(material(nm + "_wood", tex_grain("mv1_grain", 5))); mi = B.mat(material(nm + "_vc"))
    lean = 0.20; MOSS = hx("#7E8A58")
    def yy(z): return 2.75 + (z - 2.4) * math.tan(lean)
    def side():
        for k in range(3):   # caulked staves, leaning out, wet and green at the foot
            z = 3.35 + k * 1.82; h = 1.78; col = shade((shade(OAKD, 1.12), OAK, OAKL)[k], rnd.uniform(0.94, 1.05)); L = 26.9 + 0.35 * k
            def b(): rbeam(B, (0, 0, 0), (L, 0.64, h), 0.18, lambda c, n: col, wd, ch=0.12, uv=0.07)
            grab(B, b, T(rnd.uniform(-0.12, 0.12), yy(z), z) @ Rx(-lean))
            if not low and k < 2: grab(B, lambda: rbeam(B, (0, 0, 0), (26.4, 0.2, 0.16), 0.05, hx("#4A3826"), mi), T(0, yy(z + 0.91) + 0.2, z + 0.91))
        rbeam(B, (0, 3.92, 8.3), (28.8, 0.96, 0.95), 0.22, OAKD, wd, ch=0.12, uv=0.07)     # coping
        for x in (-6.6, 6.6):   # wrought straps, hammered round the box, a nut on each stave
            P = [(x, 0.2, 2.02), (x, 2.9, 2.05), (x, yy(2.5) + 0.42, 2.5), (x, yy(8.1) + 0.42, 8.1)]
            for a, b2 in zip(P, P[1:]):
                a, b2 = Vector(a), Vector(b2); d = (b2 - a).normalized(); n = Vector((1, 0, 0)).cross(d) * -0.1
                loft(B, [[p + Vector((-0.42, 0, 0)) - n, p + Vector((0.42, 0, 0)) - n, p + Vector((0.42, 0, 0)) + n, p + Vector((-0.42, 0, 0)) + n] for p in (a - d * 0.06, b2 + d * 0.06)], STRAP, mi)
            studs(B, [(x, yy(z) + 0.5, z) for z in (3.35, 5.17, 6.99)], Rx(-pi / 2 - lean), mi, 0.26, IRON)
    grab(B, side, ID); grab(B, side, Rz(pi))
    def end():
        for k in range(3):   # the end boards sit inside the sides, two cleats across them
            z = 3.35 + k * 1.82; rbeam(B, (13.3, 0, z), (0.7, yy(z) * 2 - 0.4, 1.78), 0.18, shade((shade(OAKD, 1.1), OAK, shade(OAK, 1.1))[k], rnd.uniform(0.94, 1.04)), wd, "y", ch=0.05, uv=0.07)
        for s in (-1, 1): rbeam(B, (13.8, s * 1.75, 5.2), (0.5, 0.95, 5.4), 0.15, OAKD, wd, "z", ch=0.1, uv=0.07); studs(B, [(14.05, s * 1.75, z) for z in (3.35, 5.17, 6.99)], Ry(pi / 2), mi, 0.2)
        rbeam(B, (13.72, 0, 8.3), (1.40, 7.0, 0.95), 0.22, OAKD, wd, "y", ch=0.05, uv=0.07)
        # a trestle: splayed legs let into a saddle, a stretcher with a wedge
        for s in (-1, 1): loft(B, [[(10.4 + a, s * y + b, z) for a, b in ((0.62, 0.5), (-0.62, 0.5), (-0.62, -0.5), (0.62, -0.5))] for y, z in ((3.95, 0), (3.85, 0.25), (2.35, 4.4), (2.3, 4.5))], shade(OAKD, 0.95), wd, s=0.07); grain(B, [])
        rbeam(B, (10.4, 0, 1.75), (0.7, 8.0, 0.8), 0.2, OAK, wd, "y", ch=0.1, uv=0.07); rbeam(B, (10.4, 0, 2.05), (1.7, 5.4, 0.65), 0.2, OAKD, wd, "y", ch=0.1, uv=0.07)
        if not low:
            for s in (-1, 1): rbeam(B, (10.4, s * 3.85, 1.75), (1.2, 0.25, 0.45), 0.08, OAKL, wd, uv=0.07)
    grab(B, end, ID); grab(B, end, Rz(pi))
    rbeam(B, (0, 0, 2.5), (26.0, 5.4, 0.62), 0.15, OAKD, wd, uv=0.07)
    # the water: a small swell, the light on it, rings where the pipe pours in, a leaf or two
    wt = B.mat(material(nm + "_water", tex_water("mv1_water", (9.6 + 12.7) / 25.4, 4.1 / 7.0))); nx, ny = (4, 2) if low else (16, 4); V = []; pour = Vector((9.6, 0.6, 0))
    for i in range(nx + 1):
        row = []
        for j in range(ny + 1):
            x, y = -12.7 + 25.4 * i / nx, -3.5 + 7.0 * j / ny; d = math.hypot(x - pour.x, (y - pour.y)); row.append(B.bm.verts.new((x * 1.03, y, 7.3 + 0.05 * math.sin(x * 0.9 + y * 1.3) + (0.12 * math.cos(d * 2.4) / (1 + d * 0.5)))))
        V.append(row)
    for i in range(nx):
        for j in range(ny):
            f = B.bm.faces.new([V[i][j], V[i + 1][j], V[i + 1][j + 1], V[i][j + 1]]); f.smooth = True; f.material_index = wt
            B.facecol[f] = WHITE
            for l in f.loops: l[B.uv].uv = ((l.vert.co.x + 12.7) / 25.4, (l.vert.co.y + 3.5) / 7.0)
    # the stand pipe with a brass tap, over the far side: water runs from it
    sg = 5 if low else 8; CU = hx("#A8623E")
    rail(B, [(9.6, 4.2, 0.0), (9.6, 4.2, 7.6), (9.6, 4.1, 8.45), (9.6, 3.6, 8.62), (9.6, 1.4, 8.62), (9.6, 0.85, 8.5), (9.6, 0.6, 8.1)], 0.27, CU, mi, sg)
    if not low:
        for z in (1.0, 5.6): torus(B, (9.6, 4.17, z), 0.32, 0.12, 8, 4, BRASS, mi)
        turned(B, [(0.42, 0), (0.42, 0.7), (0.001, 0.7)], 8, BRASS, mi, T(9.6, 2.9, 8.62) @ Rx(pi / 2)); rod(B, (9.6, 2.55, 8.6), (10.6, 2.55, 8.62), 0.12, 5, BRASS, mi); torus(B, (10.75, 2.55, 8.62), 0.24, 0.09, 8, 4, RED, mi, axis=(1, 0, 0))
        for q, a in ((-5.0, 0.4), (3.1, 2.0)): B.quad([Vector((q, -0.9 + a * 0.6, 7.46)) + (Rz(a) @ Vector(p)) for p in ((-0.6, 0, 0), (0, -0.26, 0), (0.6, 0, 0.03), (0, 0.26, 0))], hx("#9AA24E"), mi)
    turned(B, [(0.2, 0), (0.13, 0.4), (0.2, 0.85)][::-1], sg, hx("#BFE6EA"), mi, T(9.6, 0.6, 7.28))
    B.finish("t", ao=0.30, top=0.28)


# ---- run -------------------------------------------------------------------------------------------------------------
if __name__ == "__main__":
    for name, fn in MODELS.items():
        if ONLY and name not in ONLY: continue
        reset(); fn(); p, tris = export(name)
    print("DONE")
