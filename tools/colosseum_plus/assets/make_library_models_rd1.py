# HEART OF ORRE asset library (ROADS-DRESS 1, 2026-12-31, tag "-- roaddress1"; user: "the new places in road 1 and other roads need to be
# polished and fit the game and they look too basic and bare"): ORIGINAL pieces that dress the filled places of the roads (road/RoadMore1,
# road/RoadDress1). No disc data, no reference image; seeded. Fronts face -Y; a wall piece's back (+Y) sinks into the land's own cliff.
#   lib_cliff_<red|green|sand>_<a|b|c>_rd1   layered cliff face, ledges, joints, plants in the cracks (~130 wide, 200 high, leans back 24 u)
#   lib_talus_<red|green|sand>_<a|b>_rd1     blocks fallen from the wall, the small ones round them
#   lib_elder_tree_rd1                       a great old tree on mossy rocks, its roots over them (~105 u)
#   lib_post_<name>_rd1                      the jump course's posts (see further down)
#   blender.exe -b --factory-startup --python make_library_models_rd1.py -- <outdir> [name,name,...]
import os
_hrd = os.path.dirname(os.path.abspath(__file__))
_S7M = open(os.path.join(_hrd, "make_library_models_cpmodel7.py"), encoding="utf-8").read()
exec(_S7M[:_S7M.index("# ---- run ---")])
MODELS.clear()
SEEDR = 31121

def tex_bedrock(name, seed):
    """neutral bedded rock: soft beds of different brightness, grit, short cracks across and along; takes any colour"""
    n = TEXN; m = fbm(n, seed, 3, 5); f = fbm(n, seed + 1, 26, 2); b = fbm(n, seed + 2, 2, 4, (1, 7)); c = fbm(n, seed + 3, 4, 4, (4, 1)); d = fbm(n, seed + 4, 3, 4, (1, 5))
    k = 0.90 + 0.30 * (b - 0.5) + 0.22 * (m - 0.5) + 0.16 * (f - 0.5)
    k[np.abs(c - 0.5) < 0.007] *= 0.66; k[np.abs(d - 0.52) < 0.010] *= 0.72; k[np.abs(d - 0.545) < 0.008] *= 1.10
    return _img(name, np.clip(np.stack([k, k * 0.985, k * 0.965], -1), 0, 1))
def mkr(kind):
    if kind in TEX: return TEX[kind]
    if kind == "bed": TEX[kind] = material("rd1_mat_bed", tex_bedrock("rd1_stone_bed", SEEDR + 1)); return TEX[kind]
    return mk7(kind)

_rm9, _pb9 = rock_mass, pebble
def rock_mass(B, c, r, h, m, col, rnd, **k): return _rm9(B, c, (r, r * rnd.uniform(0.72, 0.98)), h, m, col, rnd, sub=1 if r < 5 else 3 if r > 9 and not FAR[0] else 2, facet=False, **k)
def pebble(B, c, r, h, m, col, rnd): return _rm9(B, c, (r * 1.2, r), h, m, col, rnd, sub=1)

LOOK = {   # two rock colours, the light bed, the ledge's top, leaves
    "red":   ((0.86, 0.50, 0.35), (0.66, 0.36, 0.26), (0.98, 0.68, 0.48), (0.96, 0.70, 0.47), None),
    "sand":  ((0.93, 0.68, 0.45), (0.74, 0.51, 0.34), (1.06, 0.84, 0.60), (1.06, 0.84, 0.58), None),
    "green": ((0.74, 0.50, 0.36), (0.55, 0.38, 0.28), (0.86, 0.64, 0.46), (0.46, 0.54, 0.28), (1.10, 1.22, 0.92)),
}
def c4(c, k=1.0): return (c[0] * k, c[1] * k, c[2] * k, 1)
def lerp3(a, b, t): return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))

def mossy(B, fs, r):
    """moss on a rock's back, running a little down its sides"""
    vs = {v for f in fs for v in f.verts}; z0, z1 = min(v.co.z for v in vs), max(v.co.z for v in vs)
    for v in vs:
        t = (v.co.z - z0) / (z1 - z0) + 0.55 * nz(v.co.x * 0.11, v.co.y * 0.11, 3, 1.0); g = max(0.0, min(1.0, (t - 0.45) / 0.5)) * 0.8; q = 0.94 + 0.16 * nz(v.co.x * 0.3, v.co.y * 0.3, v.co.z * 0.3, 1.0)
        tint(B, v, (q * (1 - 0.42 * g), q * (1 - 0.10 * g), q * (1 - 0.46 * g)))

def tuft(B, m, p, h, col, rnd, n=7, w=0.7):
    for k in range(n):
        a = rnd.uniform(0, TAU); d = Vector((math.cos(a), math.sin(a), 0)); s = Vector((-d.y, d.x, 0)) * w; L = h * rnd.uniform(0.6, 1.1)
        f = tri_fan(B, [V3(p) - s, V3(p) + s, V3(p) + d * L * 0.5 + Vector((0, 0, L))], m, c4(col, rnd.uniform(0.75, 1.2)), 9)

def leafball(B, m, c, r, h, col, seed, n=9, rnd=None, sprays=7):
    c = V3(c); G = []
    for i, z in enumerate((-0.8, -0.2, 0.45, 0.88)):
        q = math.sqrt(1 - z * z); G.append([Vector((c.x + math.cos(k / n * TAU + i * 0.3) * r * q * (1.0 + 0.34 * nz(k * 2.1, i * 1.7, seed, 1.0) + 0.08 * (k % 2)), c.y + math.sin(k / n * TAU + i * 0.3) * r * q * (1.0 + 0.34 * nz(k * 1.7, i * 2.3, seed + 4, 1.0) + 0.08 * (k % 2)), c.z + z * h)) for k in range(n)])
    vs, fs = sheet(B, G, m, c4(col), lambda i, j, p: (j / n * max(2, round(r / 5)), p.z / 13), closed=True)
    for r2, z, q in ((vs[-1], c.z + h * 1.03, 1.2), (vs[0][::-1], c.z - h * 0.9, 0.42)):
        tv = B.bm.verts.new((c.x, c.y, z)); tint(B, tv, (q, q, q))
        for j in range(n):
            f = B.bm.faces.new((r2[j], r2[(j + 1) % n], tv)); f.material_index = m; f.smooth = True; B.facecol[f] = c4(col)
            for l in f.loops: l[B.uv].uv = (l.vert.co.x / 13, l.vert.co.y / 13)
    for i, r3 in enumerate(vs):
        for v in r3: q = 0.50 + 0.70 * (i / 3) ** 0.8; tint(B, v, (q * 1.02, q, q * 0.86))
    for k in range(sprays):
        a, e = k * 2.4 + seed, (-0.3, 0.15, 0.55, 0.85)[k % 4]; q = math.sqrt(1 - e * e); o = Vector((math.cos(a) * q, math.sin(a) * q, e)); p = c + Vector((o.x * r * 0.95, o.y * r * 0.95, o.z * h * 0.95))
        t = o.cross(Vector((0.1, 0.2, 1))); t = t.normalized() * r * 0.2 if t.length > 0.01 else Vector((r * 0.2, 0, 0)); tri_fan(B, [p - t, p + t, p + o * r * 0.36 + Vector((0, 0, -0.06 * r))], m, c4(col, 0.72 + 0.3 * (e + 0.4)), 13)

def ivy(B, m, p, L, w, col, rnd):
    """a curtain of leaves hanging from a ledge: three narrow ragged strips, each a little in front of the last"""
    p = V3(p)
    for s in range(3):
        x = p.x + rnd.uniform(-w, w) * 0.6; l = L * rnd.uniform(0.5, 1.0); n = max(3, int(l / 8)); G = []; ww = w * rnd.uniform(0.35, 0.6)
        for i in range(n + 1):
            t = i / n; k = ww * (1 - t ** 1.6 * 0.85) * rnd.uniform(0.7, 1.25); y = p.y - 1.2 - s * 0.7 - 1.6 * math.sin(t * 3) ; z = p.z - l * t
            G.append([Vector((x - k + rnd.uniform(-1, 1), y + 1.2, z)), Vector((x + rnd.uniform(-0.6, 0.6), y - 1.1, z - 1.6)), Vector((x + k + rnd.uniform(-1, 1), y + 1.2, z))])
        sheet(B, G, m, lambda i, j: c4(col, 1.7 - 0.6 * i / n), lambda i, j, q: (q.x / 13, q.z / 13))

def cliff(look, seed, w=132.0, h=200.0):
    A, D, Lt, TOP, LEAF = LOOK[look]; rnd = random.Random(SEEDR + seed); B = Builder(); m = B.mat(mkr("bed")); lf = B.mat(mkr("leaf7")); far = FAR[0]
    nx = 13 if far else 30
    # the beds from the foot up: thicker below; each with its own reach out of the wall and its own colour
    Z = [-14.0]
    while Z[-1] < h: Z.append(Z[-1] + rnd.choice((7, 9, 14, 24, 38, 46)) * rnd.uniform(0.85, 1.2))
    beds = []; reach = 21.0
    for i in range(len(Z) - 1):
        t = max(0.0, (Z[i] + Z[i + 1]) / 2 / h); reach = (4 + 17 * max(0.0, 1 - t) ** 1.3) + (rnd.uniform(4, 12) if i % 2 else rnd.uniform(-4, 1)); beds.append((Z[i], Z[i + 1], reach, lerp3(lerp3(A, D, rnd.random() * 0.9), Lt, 0.75 if rnd.random() < 0.28 else 0.05), rnd.uniform(15, 40), rnd.uniform(0, 99)))
    def side(x, z): # the outline: ragged, wider at the foot
        e = w / 2 * (0.98 - 0.26 * max(0, z) / h) + 13 * nz(z * 0.05, x > 0 and 3 or 9, seed, 1.0) * 2; return max(0.0, min(1.0, (e - abs(x)) / 24.0))
    def topz(x): return h * (0.93 + 0.12 * nz(x * 0.03, 2.2, seed, 1.0))
    G, info = [], []
    for bi, (z0, z1, rc, col, bw, bs) in enumerate(beds):
        rows = ((z0 + 0.2, -1.6, 0.78), (z0 + (z1 - z0) * 0.22, 0.6, 1.0), (z1 - (z1 - z0) * 0.2, 0.0, 1.04), (z1, -1.7, 1.12)) if not far else ((z0 + 0.2, -0.8, 0.85), (z1, -0.6, 1.1))
        for z, dy, q in rows:
            r = []
            for i in range(nx + 1):
                x = -w / 2 + w * i / nx; j = math.floor((x + bs) / bw); jit = (hash((j, bi, seed)) % 1000) / 1000.0
                s = side(x, z); out = (rc + dy + jit * 7 - 2 + 24 * nz(x * 0.028, z * 0.006, seed + 21, 1.0) + 5 * nz(x * 0.07, z * 0.06, seed, 1.0)) * (s ** 0.6) - 7 * (1 - s); zb = z + (10 * nz(x * 0.02, z * 0.004, seed + 6, 1.0) if z > 4 else 0); zz = min(zb + 1.6 * nz(x * 0.08, z * 0.1, seed + 2, 1.0), topz(x)) if z > 0 else z
                y = 24.0 * max(0.0, zz) / h - out; edge = abs((x + bs) / bw - round((x + bs) / bw)) * bw
                r.append(Vector((x + 1.6 * nz(z * 0.1, x * 0.1, seed + 5, 1.0), y + (2.2 if edge < w / nx * 0.5 else 0), zz)))
            G.append(r); info.append((bi, q))
    def colr(i, j):
        bi, q = info[min(i, len(info) - 1)]; col = beds[bi][3]
        ledge = i + 1 < len(info) and info[i + 1][0] != bi
        if ledge: return c4(TOP, 1.0)
        return c4(col, q)
    vs, fs = sheet(B, G, m, colr, lambda i, j, p: (p.x / 62, p.z / 62 + p.y / 80), smooth=False)
    for i, r in enumerate(vs):
        for v in r:
            q = info[i][1] * (0.93 + 0.2 * nz(v.co.x * 0.05, v.co.z * 0.05, seed + 7, 1.0)); z = v.co.z
            if z < 26: q *= 0.72 + 0.28 * max(0, z) / 26
            g = 0.0
            if look == "green": g = max(0.0, min(1.0, 1.5 * nz(v.co.x * 0.045, z * 0.012, seed + 11, 1.0) + 0.42 + 0.3 * z / h))
            tint(B, v, (q * (1 - 0.42 * g), q * (1 + 0.02 * g), q * (1 - 0.40 * g)))
    # the ledges: blocks lying on them, plants, what hangs down
    for bi, (z0, z1, rc, col, bw, bs) in enumerate(beds[:-1]):
        nxt = beds[bi + 1][2]
        if z1 < 4 or z1 > h * 0.9: continue
        room = rc - nxt
        for k in range(2 if far else 4):
            x = rnd.uniform(-0.36, 0.36) * w * (1 - 0.25 * z1 / h); y = 24 * z1 / h - (rc + nxt) / 2 * min(1, side(x, z1) ** 0.6 + 0.1) - 1.0
            if room > 2.5 and rnd.random() < 0.5 and not far: rock_mass(B, (x, y, z1 - 0.6), rnd.uniform(2.4, 4.6), rnd.uniform(2.6, 5.4), m, c4(col, rnd.uniform(0.85, 1.1)), rnd)
            elif LEAF:
                if rnd.random() < 0.55: leafball(B, lf, (x, y, z1 + 2.4), rnd.uniform(4, 7.5), rnd.uniform(3, 5), lerp3(LEAF, (0.8, 1.0, 0.5), rnd.random()), rnd.uniform(0, 50), n=7 if not far else 5, sprays=0 if far else 5)
                if rnd.random() < 0.6: ivy(B, lf, (x + rnd.uniform(-8, 8), 24 * z1 / h - rc * min(1, side(x, z1) ** 0.6 + 0.1) - 1.2, z1 + 1), rnd.uniform(16, 44), rnd.uniform(4, 8), lerp3(LEAF, (0.7, 0.95, 0.5), rnd.random()), rnd)
            elif rnd.random() < 0.34 and not far: tuft(B, lf, (x, y, z1 - 0.4), rnd.uniform(5, 9), (2.2, 1.75, 1.0) if look != "green" else (1, 1.1, 0.7), rnd, 8, 0.5)
    B.finish("t", ao=0.26, reach=7.0, rays=0.5)

for _lk, _sd in (("red", 10), ("green", 20), ("sand", 30)):
    for _i, _v in enumerate("abc"):
        MODELS["lib_cliff_%s_%s_rd1" % (_lk, _v)] = (lambda lk=_lk, sd=_sd + _i, ww=(132.0, 150.0, 104.0)[_i]: cliff(lk, sd, ww))

def talus(look, seed, n=9, spread=52.0):
    A, D, Lt, TOP, LEAF = LOOK[look]; rnd = random.Random(SEEDR + 200 + seed); B = Builder(); m = B.mat(mkr("bed")); lf = B.mat(mkr("leaf7")); far = FAR[0]; P = []
    for k in range(n if not far else 5):
        r = (15.0, 11.0, 9.0, 7.5, 6.0)[k] if k < 5 else rnd.uniform(2.4, 4.6)
        for _ in range(30):
            x, y = rnd.uniform(-spread, spread) * (0.55 if k < 2 else 1.0), rnd.uniform(-22, 10) + (8 if k < 2 else 0)
            if all((x - a) ** 2 + (y - b) ** 2 > (r + c) ** 2 * 0.55 for a, b, c in P): break
        P.append((x, y, r)); col = lerp3(lerp3(A, D, rnd.random()), Lt, rnd.random() * 0.4)
        fs = rock_mass(B, (x, y, -1.5), r, r * rnd.uniform(0.8, 1.15), m, c4(col), rnd, flat=rnd.uniform(0.15, 0.4))
        if LEAF and r > 5: # moss on its back, a fern at its foot
            mossy(B, fs, r)
            for q in range(2): tuft(B, lf, (x + rnd.choice((-1, 1)) * r * 0.95, y - r * 0.55, -0.3), rnd.uniform(5, 9), (1.05, 1.25, 0.7), rnd, 7, 0.8)
        elif r > 5 and not far: tuft(B, lf, (x + r * 0.9, y - r * 0.5, -0.3), rnd.uniform(5, 8), (2.2, 1.75, 1.0), rnd, 8, 0.45)
    if not far:
        for k in range(12): r = rnd.uniform(0.8, 2.0); pebble(B, (rnd.uniform(-spread, spread) * 1.1, rnd.uniform(-34, 4), -0.3), r, r * 1.2, m, c4(lerp3(A, D, rnd.random())), rnd)
    B.finish("t", ao=0.40, reach=8.0, rays=0.8)
for _lk, _sd in (("red", 1), ("green", 4), ("sand", 7)):
    for _i, _v in enumerate("ab"): MODELS["lib_talus_%s_%s_rd1" % (_lk, _v)] = (lambda lk=_lk, sd=_sd + _i, nn=(13, 10)[_i], sp=(52.0, 34.0)[_i]: talus(lk, sd, nn, sp))

def lib_elder_tree_rd1():
    rnd = random.Random(SEEDR + 400); B = Builder(); bk = B.mat(mkr("bark")); lf = B.mat(mkr("leaf7")); m = B.mat(mkr("bed")); far = FAR[0]
    BK, RK = (1.16, 0.98, 0.80, 1), (0.72, 0.62, 0.52, 1)
    # the rocks it grew over
    for x, y, z, r in ((-13, 4, 2, 15), (12, 7, 2, 14), (2, -9, 0.5, 11), (22, -7, 0, 7), (-24, -6, 0, 8), (-4, 18, 1, 13)):
        mossy(B, rock_mass(B, (x, y, z - 3), r, r * 0.95, m, RK, rnd), r)
    # the trunk: a bundle of grown-together stems, twisting
    top = Vector((3, 2, 50))
    for k in range(5):
        a = k * TAU / 5; pts = []
        for i in range(7): t = i / 6; rr = 7.6 * (1 - t) ** 1.4 + 2.4; an = a + t * 1.5; pts.append(Vector((math.cos(an) * rr, math.sin(an) * rr, 5)).lerp(Vector((top.x + math.cos(an) * 2.2, top.y + math.sin(an) * 2.2, top.z)), t) if False else Vector((top.x * t + math.cos(an) * rr, top.y * t + math.sin(an) * rr, 3 + t * (top.z - 3))))
        tube(B, pts, [7.2, 6.4, 5.6, 5.0, 4.4, 4.0, 3.4], bk, BK, seg=8, ulen=16, caps=False, swap=True)
    tube(B, [(0, 0, 0), (0.6, 0.6, 20), (3, 2, 50)], [8.5, 7.0, 4.5], bk, BK, seg=8, ulen=16, caps=False, swap=True)
    # roots over the rocks into the ground
    for k in range(9):
        a = k * TAU / 9 + rnd.uniform(-.15, .15); d = Vector((math.cos(a), math.sin(a), 0)); L = rnd.uniform(24, 40); s = Vector((-d.y, d.x, 0)) * rnd.uniform(-7, 7)
        tube(B, [d * 6 + Vector((0, 0, 13)), d * 12 + s * 0.3 + Vector((0, 0, 11.5)), d * (L * 0.55) + s + Vector((0, 0, 8.2)), d * (L * 0.8) + s * 1.4 + Vector((0, 0, 2.6)), d * L + s * 1.2 + Vector((0, 0, -2.0))], [4.2, 3.5, 2.7, 1.9, 0.7], bk, BK, seg=6, ulen=14, caps=False, swap=True)
    # great boughs, each with its crowns
    CR = []
    for k, (a, L, z, up) in enumerate(((0.3, 36, 38, 20), (1.5, 30, 42, 24), (2.7, 40, 34, 17), (3.8, 33, 40, 22), (4.9, 38, 36, 16), (5.7, 26, 47, 27))):
        d = Vector((math.cos(a), math.sin(a), 0)); b0 = Vector((3 * z / 50, 2 * z / 50, z)); e = b0 + d * L + Vector((0, 0, up)); mid = b0 + d * L * 0.5 + Vector((0, 0, up * 0.32))
        tube(B, [b0, mid, e], [3.9, 2.6, 1.2], bk, BK, seg=6, ulen=14, caps=False, swap=True); CR.append((e, 17.5, 11.5)); CR.append((mid + d * 5 + Vector((d.y * 13, -d.x * 13, up * 0.5)), 12.5, 8.5))
        tube(B, [mid, mid + Vector((d.y * 8, -d.x * 8, up * 0.3)), mid + d * 5 + Vector((d.y * 12, -d.x * 12, up * 0.45))], [1.7, 1.1, 0.6], bk, BK, seg=5, ulen=14, caps=False, swap=True)
    CR += [(Vector((4, 2, 78)), 23, 15), (Vector((-10, 6, 68)), 17, 11), (Vector((15, -6, 69)), 17, 11)]
    for i, (c, r, h) in enumerate(CR): leafball(B, lf, c, r, h, lerp3((1.15, 1.22, 0.95), (1.5, 1.45, 1.05), rnd.random()), i * 3.7, n=9 if far else 13, sprays=0 if far else 16)
    # long beards of moss from the boughs, shelves of fungus on the trunk
    for i, (c, r, h) in enumerate(CR[:12]):
        if not far or i % 2 == 0: ivy(B, lf, (c.x + rnd.uniform(-5, 5), c.y + rnd.uniform(-6, 6), c.z - h * 0.62), rnd.uniform(14, 26), 4.0, (0.95, 1.10, 0.74), rnd)
    if not far:
        for k in range(7):
            a, z = -1.9 + k * 0.35, 14 + (k * 7) % 22; d = Vector((math.cos(a), math.sin(a), 0)); c = d * 10.8 * (1 - z / 90) + Vector((z * 0.05, 0, z)); s = Vector((-d.y, d.x, 0)); r = 3.4 - k * 0.2
            tri_fan(B, [c + s * r * math.cos(t * math.pi / 6) + d * r * math.sin(t * math.pi / 6) for t in range(7)], m, (1.0, 0.72, 0.42, 1), 9); tri_fan(B, [c + s * r * math.cos(t * math.pi / 6) + d * r * math.sin(t * math.pi / 6) + Vector((0, 0, 0.0)) for t in range(6, -1, -1)] + [c - Vector((0, 0, 2.2))], m, (0.70, 0.46, 0.30, 1), 9)
    B.finish("t", ao=0.34, reach=12.0, rays=0.8)
MODELS["lib_elder_tree_rd1"] = lib_elder_tree_rd1

# ---- the jump courses' blocks: same footprint and top as jump/JumpSites' blocks (jump1.step_22, pier_40, pillar_54, lookout_72) --------------------
WD, WDP, ROPE, IRN, STN = (1.30, 1.06, 0.82, 1), (1.62, 1.36, 1.06, 1), (1.02, 0.84, 0.56, 1), (0.30, 0.27, 0.26, 1), (0.70, 0.60, 0.50, 1)
def kc(c, k): return (c[0] * k, c[1] * k, c[2] * k, 1)
def beam(B, a, b, r, m, rnd, col=WD, seg=7):
    a, b = V3(a), V3(b); tube(B, [a, a.lerp(b, 0.5) + Vector((rnd.uniform(-.3, .3), rnd.uniform(-.3, .3), 0)), b], [r * rnd.uniform(1.0, 1.12), r, r * rnd.uniform(0.88, 1.0)], m, kc(col, rnd.uniform(0.85, 1.12)), seg=seg, ulen=14, caps=True, swap=True)
def lash(B, c, d, r, m, n=3):   # rope wound round a joint
    M = frame(V3(c), V3(d))
    for k in range(1 if FAR[0] else n): z = (k - (n - 1) / 2) * 0.95; lathe(B, [(r, z - 0.45), (r + 0.62, z), (r, z + 0.45)], 9, m, kc(ROPE, 0.86 + 0.1 * (k % 2)), M, caps=(False, False))
def planks(B, x0, x1, y0, y1, top, m, rnd, t=1.7, along="x", n=None, gap=0.35):
    a0, a1 = (y0, y1) if along == "x" else (x0, x1); n = n or max(3, round((a1 - a0) / 5.4)); w = (a1 - a0) / n
    for k in range(n):
        c = a0 + w * (k + 0.5); e0, e1 = rnd.uniform(-1.1, 0.3), rnd.uniform(-0.3, 1.1); col = kc(WDP, rnd.uniform(0.74, 1.1)); z = top - t / 2 - rnd.uniform(0, 0.25)
        if along == "x": slab(B, ((x0 + e0 + x1 + e1) / 2, c, z), (x1 + e1 - x0 - e0, w - gap, t), m, col, bev=0.25, segs=1)
        else: slab(B, (c, (y0 + e0 + y1 + e1) / 2, z), (w - gap, y1 + e1 - y0 - e0, t), m, col, bev=0.25, segs=1)
def footing(B, x, y, r, m, rnd, n=6):
    for k in range(n if not FAR[0] else 3): a = k / n * TAU + rnd.uniform(-.3, .3); q = rnd.uniform(1.9, 3.6); rock_mass(B, (x + math.cos(a) * (r + q * 0.55), y + math.sin(a) * (r + q * 0.55), -1.0), q, q * 1.1, m, kc(STN, rnd.uniform(0.8, 1.15)), rnd)
def coil(B, c, m):
    for k in range(3): lathe(B, [(3.4 - k * 0.25, 0.75 * k), (4.3 - k * 0.25, 0.75 * k + 0.5), (3.4 - k * 0.25, 0.75 * k + 1.0)], 12, m, kc(ROPE, 0.8 + 0.08 * k), Matrix.Translation(V3(c)), caps=(False, False))
def pennant(B, x, y, z0, z1, m, rnd, col=(0.86, 0.24, 0.16, 1)):
    beam(B, (x, y, z0), (x + 0.4, y, z1), 0.6, m, rnd, WDP, 6); G = [[Vector((x + 0.4 + 11 * t, y + 1.6 * math.sin(t * 5), z1 - 1 - 3.2 * t * (1 - s) - s * (7.5 - 3.6 * t) - 1.2 * t)) for t in (0, .25, .5, .75, 1)] for s in (0, 1)]
    sheet(B, G, m, col, lambda i, j, p: (p.x / 16, p.z / 16)); sheet(B, [r[::-1] for r in G], m, kc(col, 0.8), lambda i, j, p: (p.x / 16, p.z / 16))

def lib_jump_step_rd1():     # 32 x 32, top 22: a crib of logs with a plank top
    rnd = random.Random(SEEDR + 501); B = Builder(); w = B.mat(mkr("bark")); s = B.mat(mkr("bed")); z = 2.2; k = 0
    while z < 19:
        for d in (-12.2, 12.2):
            beam(B, *(((-16.5, d, z), (16.5, d + rnd.uniform(-.5, .5), z)) if k % 2 == 0 else ((d, -16.5, z), (d + rnd.uniform(-.5, .5), 16.5, z))), 2.2, w, rnd)
        z += 3.7; k += 1
    planks(B, -16, 16, -16, 16, 22, w, rnd)
    for x, y in ((-12.2, -12.2), (12.2, -12.2), (12.2, 12.2), (-12.2, 12.2)): lash(B, (x, y, 17.4), (0, 0, 1), 3.3, s); footing(B, x * 1.12, y * 1.12, 1.6, s, rnd, 4)
    tube(B, [(-16.6, -9, 21), (-17.4, -5, 12), (-17.0, 0, 9), (-17.4, 5, 12), (-16.6, 9, 21)], 0.6, s, ROPE, seg=6); B.finish("t", ao=0.42, reach=6.0, rays=0.8)
def lib_jump_pier_rd1():     # 40 x 60, top 40: a braced trestle, stores under it
    rnd = random.Random(SEEDR + 502); B = Builder(); w = B.mat(mkr("bark")); s = B.mat(mkr("bed"))
    for x in (-16, 16):
        for y in (-26, 0, 26): beam(B, (x * 1.08, y, -3), (x, y, 36.4), 2.3, w, rnd); footing(B, x * 1.08, y, 2.0, s, rnd, 5); lash(B, (x, y, 33.8), (0, 0, 1), 2.4, s)
        beam(B, (x, -30, 36.2), (x, 30, 36.2), 1.9, w, rnd); beam(B, (x * 1.12, -26, 5), (x * 1.04, 0, 31), 1.3, w, rnd); beam(B, (x * 1.12, 26, 5), (x * 1.04, 0, 31), 1.3, w, rnd)
    for y in (-26, 0, 26): beam(B, (-19, y, 32.4), (19, y, 32.4), 1.7, w, rnd); beam(B, (-17, y - 1.6, 6), (17, y - 1.6, 28), 1.2, w, rnd)
    planks(B, -20, 20, -30, 30, 40, w, rnd, t=2.0, along="x"); coil(B, (9, 8, -0.2), s)
    for x, y, r, h in ((-6, 10, 5, 13), (5, -12, 5, 13), (-7, -10, 4.4, 11)):
        M = Matrix.Translation(Vector((x, y, -0.3))); lathe(B, [(r * .84, 0), (r, h * .3), (r * 1.02, h * .6), (r * .86, h)], 11, w, kc(WD, rnd.uniform(.9, 1.1)), M)
        for q in (0.16, 0.8): lathe(B, [(r * 0.94, h * q), (r * 1.04, h * q + .6), (r * 0.94, h * q + 1.3)], 11, s, IRN, M, caps=(False, False))
    for k in range(5): beam(B, (20.4, 18.5, 5 + k * 7), (20.4, 27.5, 5 + k * 7), 0.75, w, rnd, WDP, 6)
    for y in (18.5, 27.5): beam(B, (22.6, y, -1), (19.8, y, 39), 1.0, w, rnd, WD, 6)
    B.finish("t", ao=0.42, reach=9.0, rays=0.8)
def lib_jump_pillar_rd1():   # r 12, top 54: a great sunk post, banded, propped, a plank lid
    rnd = random.Random(SEEDR + 503); B = Builder(); w = B.mat(mkr("bark")); s = B.mat(mkr("bed"))
    tube(B, [(0, 0, -4), (0.4, -0.3, 10), (-0.2, 0.3, 30), (0, 0, 51.6)], [10.6, 9.4, 8.8, 9.0], w, WD, seg=13, ulen=18, caps=False, swap=True); footing(B, 0, 0, 9.5, s, rnd, 11)
    for z in (13, 40): lathe(B, [(8.7, z - 1.2), (10.0, z - .9), (10.0, z + .9), (8.7, z + 1.2)], 14, s, IRN, caps=(False, False))
    for k in range(3 if FAR[0] else 7): z = 21 + k * 1.5; lathe(B, [(8.6, z - .7), (9.9, z), (8.6, z + .7)], 14, s, kc(ROPE, 0.82 + 0.12 * (k % 2)), caps=(False, False))
    for k in range(4): a = k * TAU / 4 + 0.5; d = Vector((math.cos(a), math.sin(a), 0)); beam(B, d * 19 + Vector((0, 0, -2)), d * 9.3 + Vector((0, 0, 24 + k)), 1.7, w, rnd); beam(B, d * 7.5 + Vector((0, 0, 42)), d * 11.2 + Vector((0, 0, 51)), 1.2, w, rnd)
    n = 6; ww = 23.4 / n
    for k in range(n): y = -11.7 + ww * (k + .5); hx = math.sqrt(max(4, 12.2 ** 2 - y * y)); slab(B, (rnd.uniform(-.4, .4), y, 53.0 - rnd.uniform(0, .2)), (hx * 2, ww - .3, 2.0), w, kc(WDP, rnd.uniform(.76, 1.1)), bev=0.25, segs=1)
    B.finish("t", ao=0.40, reach=8.0, rays=0.8)
def lib_jump_lookout_rd1():  # r 22, top 72: a braced tower with a round deck, a half rail of rope, a pennant
    rnd = random.Random(SEEDR + 504); B = Builder(); w = B.mat(mkr("bark")); s = B.mat(mkr("bed")); N = 6
    P = lambda k, z, r0=21.0, r1=16.5: Vector((math.cos((k + .5) / N * TAU), math.sin((k + .5) / N * TAU), 0)) * (r0 + (r1 - r0) * z / 68) + Vector((0, 0, z))
    for k in range(N):
        beam(B, P(k, -4), P(k, 68), 2.3, w, rnd); footing(B, P(k, 0).x, P(k, 0).y, 2.0, s, rnd, 4)
        for z in (22, 46): beam(B, P(k, z), P(k + 1, z), 1.3, w, rnd); lash(B, P(k, z), P(k, z + 1) - P(k, z), 2.5, s, 2)
        for z0, z1 in ((1, 21), (23, 45), (47, 67)): (beam(B, P(k, z0), P(k + 1, z1), 1.05, w, rnd) if (k + z0) % 2 else beam(B, P(k + 1, z0), P(k, z1), 1.05, w, rnd))
        beam(B, P(k, 68), P(k + 1, 68), 1.8, w, rnd)
    n = 9; ww = 43.6 / n
    for k in range(n): y = -21.8 + ww * (k + .5); hx = math.sqrt(max(16, 22.2 ** 2 - y * y)) + rnd.uniform(-.4, .8); slab(B, (0, y, 70.9 - rnd.uniform(0, .2)), (hx * 2, ww - .35, 2.2), w, kc(WDP, rnd.uniform(.74, 1.1)), bev=0.25, segs=1)
    R = [Vector((math.cos(a), math.sin(a), 0)) * 20.4 for a in [0.75 + i * 0.42 for i in range(5)]]                # rail posts on the back (+Y) third
    for i, p in enumerate(R): beam(B, p + Vector((0, 0, 70)), p * 1.03 + Vector((0, 0, 83)), 0.9, w, rnd, WDP, 6)
    for z in (77, 82):
        pts = []
        for i in range(4): a, b = R[i] * 1.02, R[i + 1] * 1.02; pts += [a + Vector((0, 0, z)), a.lerp(b, .5) + Vector((0, 0, z - 1.3))]
        tube(B, pts + [R[4] * 1.02 + Vector((0, 0, z))], 0.5, s, ROPE, seg=5)
    pennant(B, R[4].x, R[4].y, 70, 100, w, rnd); coil(B, (8, 9, 72), s)
    for k in range(9): beam(B, (-4, -23.6 + k * .55, 4 + k * 7.4), (4, -23.6 + k * .55, 4 + k * 7.4), 0.7, w, rnd, WDP, 6)
    for x in (-4.4, 4.4): beam(B, (x, -24.2, -2), (x, -18.6, 70), 0.95, w, rnd, WD, 6)
    B.finish("t", ao=0.36, reach=9.0, rays=0.8)
for _f in (lib_jump_step_rd1, lib_jump_pier_rd1, lib_jump_pillar_rd1, lib_jump_lookout_rd1): MODELS[_f.__name__] = _f

# ---- ROCK CLIMB holds in the wall's own rock ----------------------------------------------------------------------------------------------------
def hold(look, seed):
    A, D, Lt, TOP, LEAF = LOOK[look]; rnd = random.Random(SEEDR + 600 + seed); B = Builder(); m = B.mat(mkr("bed"))
    for x, y, z, r, h, c in ((0, 5.5, -5.0, 9.5, 6.0, A), (-5.6, 7, -8.0, 6.0, 6.0, D), (5.2, 7, -7.0, 6.4, 5.4, lerp3(A, D, .5))): _rm9(B, (x, y, z), (r, r * 0.8), h, m, c4(c, 0.95), rnd, sub=2, amp=0.3, flat=0.45)
    _rm9(B, (0.4, 2.6, -0.6), (6.4, 4.2), 1.5, m, c4(lerp3(A, Lt, 0.55), 1.02), rnd, sub=1, amp=0.15, flat=0.4); B.finish("t", ao=0.35, reach=4.0, rays=0.6)
for _i, _lk in enumerate(("red", "sand", "green")):
    for _j, _v in enumerate("ab"): MODELS["lib_hold_%s_%s_rd1" % (_lk, _v)] = (lambda lk=_lk, sd=_i * 2 + _j: hold(lk, sd))

# ---- centres ----------------------------------------------------------------------------------------------------------------------------------------
def blade(B, m, look, seed, w, h, d, holes, at=(0, 0), rot=0.0):
    """a standing blade of bedded rock with wind-worn holes right through it: holes = [(x, z, rx, rz)]"""
    A, D, Lt, TOP, LEAF = LOOK[look]; nx, nk = (max(8, int(w / 6)), max(9, int(h / 7.5))) if FAR[0] else (int(w / 3.3), int(h / 4.2)); R = {}; bd = random.Random(seed * 77); beds = [bd.random() for _ in range(40)]; c, s = math.cos(rot), math.sin(rot)
    for sd in (0, 1):
        for k in range(nk + 1):
            z0 = -8 + (h + 8) * k / nk; t = max(0.0, z0) / h; hw = w / 2 * (1 - 0.30 * t - 0.45 * max(0.0, t - 0.72) / 0.28) * (1 + 0.10 * nz(z0 * 0.11, 1, seed, 1.0)); b = beds[int((z0 + 10) / 9.5) % 40]
            for i in range(nx + 1):
                u = i / nx * 2 - 1; z = z0; x = u * hw + 6 * nz(z * 0.03, 4, seed, 1.0); e = max(0.0, 1 - abs(u) ** 2.6); q = min([math.hypot((x - a) / rx, (z - g) / rz) for a, g, rx, rz in holes] + [9.0])
                th = (d / 2 * (1.25 - 0.5 * t) * (0.82 + 0.30 * b) + 2.0 * nz(x * 0.09, z * 0.07, seed + sd, 1.0)) * e ** 0.5
                if q < 1.35: th *= max(0.0, min(1.0, (q - 0.86) / 0.49)) ** 0.5
                for a, g, rx, rz in holes:                                     # the grid's corners go to the hole's rim
                    r = math.hypot((x - a) / rx, (z - g) / rz)
                    if 0.6 < r < 1.0: x, z = a + (x - a) / r, g + (z - g) / r
                y = -th if sd == 0 else th; v = B.bm.verts.new((at[0] + x * c - y * s, at[1] + x * s + y * c, z)); R[sd, k, i] = (v, q, b)
                g2 = (0.90 + 0.22 * nz(x * 0.05, z * 0.05, seed + 3, 1.0)) * (0.72 + 0.28 * min(1, max(0, z) / 22)) * (0.62 + 0.38 * min(1.0, max(0.0, (q - 0.9) / 0.5))); tint(B, v, (g2, g2, g2))
        for k in range(nk):
            for i in range(nx):
                q4 = [R[sd, a, j] for a, j in ((k, i), (k, i + 1), (k + 1, i + 1), (k + 1, i))]
                if sum(v[1] for v in q4) / 4 < 0.80: continue
                vs = [v[0] for v in q4]; f = B.bm.faces.new(vs if sd == 0 else vs[::-1]); bb = q4[0][2]; f.material_index = m; f.smooth = False; B.facecol[f] = c4(lerp3(lerp3(A, D, bb), Lt, 0.7 if bb > 0.78 else 0.0))
                for l in f.loops: l[B.uv].uv = ((l.vert.co.x + l.vert.co.y) / 62, l.vert.co.z / 62)
def lib_whistle_rock_rd1(look="red"):
    """three blades of rock the wind has bored through: it whistles in them"""
    rnd = random.Random(SEEDR + 700); B = Builder(); m = B.mat(mkr("bed")); lf = B.mat(mkr("leaf7")); A, D, Lt, TOP, LEAF = LOOK[look]
    blade(B, m, look, 5, 74, 118, 30, [(-4, 72, 15, 21), (10, 34, 7, 9), (-15, 30, 5, 6)], (0, 6), 0.1); blade(B, m, look, 9, 46, 78, 22, [(2, 44, 9, 13)], (-52, -8), -0.5); blade(B, m, look, 14, 40, 62, 20, [(-1, 36, 7, 10)], (47, -12), 0.55)
    for x, y, r in ((-26, -16, 9), (24, -18, 7), (-70, -20, 6), (62, -26, 7), (6, -22, 5), (-6, 26, 8), (30, 24, 10), (-40, 20, 7)): rock_mass(B, (x, y, -1.5), r, r * rnd.uniform(.8, 1.1), m, c4(lerp3(A, D, rnd.random())), rnd, flat=0.25)
    if not FAR[0]:
        for k in range(16): r = rnd.uniform(.9, 2.2); pebble(B, (rnd.uniform(-74, 74), rnd.uniform(-34, 30), -0.3), r, r * 1.2, m, c4(lerp3(A, D, rnd.random())), rnd)
        for x, y in ((-31, -20), (29, -22), (56, -20), (-62, -16), (14, -14)): tuft(B, lf, (x, y, -0.4), rnd.uniform(7, 11), (2.2, 1.75, 1.0), rnd, 9, 0.5)
    B.finish("t", ao=0.30, reach=10.0, rays=0.7)
def lib_great_nest_rd1():    # a nest of sticks ~44 across, shell bits in it
    rnd = random.Random(SEEDR + 720); B = Builder(); w = B.mat(mkr("bark")); m = B.mat(mkr("bed")); far = FAR[0]
    G = [[Vector((math.cos(a) * r, math.sin(a) * r, z + 0.7 * nz(a * 3, r, 2, 1.0))) for a in [k / 18 * TAU for k in range(18)]] for r, z in ((25, -1.0), (22.5, 5.5), (18.5, 8.0), (14.5, 5.0), (9, 1.6), (3, 1.0))]
    sheet(B, G, w, lambda i, j: kc(WD, (0.62, 0.8, 0.95, 0.7, 0.55, 0.5)[min(i, 5)]), lambda i, j, p: (j / 18 * 6, i * 0.5), closed=True)
    for k in range(34 if far else 88):
        a = rnd.uniform(0, TAU); r = rnd.uniform(16, 24); z = 8.6 - abs(r - 18.5) * 0.9 + rnd.uniform(-1.5, 1.2); t = a + math.pi / 2 + rnd.uniform(-.5, .5); L = rnd.uniform(7, 15); c = Vector((math.cos(a) * r, math.sin(a) * r, z)); d = Vector((math.cos(t), math.sin(t), rnd.uniform(-.18, .22))) * L / 2
        tube(B, [c - d, c + Vector((0, 0, rnd.uniform(-.4, .7))), c + d], [rnd.uniform(.35, .75), .5, .2], w, kc(WDP if k % 3 else WD, rnd.uniform(.6, 1.1)), seg=4, ulen=14, caps=False, swap=True)
    for x, y, r in ((-4, 2, 3.2), (4.5, -2, 2.6), (1, 6, 2.0)):   # broken shells
        M = Matrix.Translation(Vector((x, y, 1.6))) @ Matrix.Rotation(rnd.uniform(-.7, .7), 4, "X"); lathe(B, [(r * .5, 0), (r, r * .8), (r * 1.02, r * 1.4)], 9, m, (1.25, 1.18, 1.0, 1), M, caps=(True, False)); lathe(B, [(r * .97, r * 1.38), (r * .95, r * .8), (r * .4, .3)], 9, m, (0.8, 0.74, 0.62, 1), M, caps=(False, False))
    B.finish("t", ao=0.36, reach=5.0, rays=0.8)
for _f in (lib_whistle_rock_rd1, lib_great_nest_rd1): MODELS[_f.__name__] = _f

# ---- run -------------------------------------------------------------------------------------------------------------------------------
LODR = {}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    FAR[0] = False; SEGK[0] = 1.0; LEAN[0] = 0.0; reset(); TEX.clear(); fn(); export(name)
    if os.environ.get("NOFAR") != "1":
        FAR[0] = True; reset(); TEX.clear(); fn(); FAR[0] = False; thin(LODR.get(name, 0.7)); export(name.replace("_rd1", "_lod_rd1"))
print("DONE")
