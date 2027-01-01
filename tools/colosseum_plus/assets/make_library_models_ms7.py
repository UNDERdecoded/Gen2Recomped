# COLOSSEUM+ asset library (MS7, 2026-12-31; user: "keep the model agents going until all of the lower detailed objects are done as well"):
# the seventh set of plain pieces RE-MADE - ORIGINAL models (no disc data, no game art; every shape and texture generated here, seeded).
# Same origin, footprint, height, facing as the ones they stand in for (the comment at each function = the old bounds, front -Y).
#   blender.exe -b --factory-startup --python make_library_models_ms7.py -- <outdir> [name,name,...]
# Helpers = make_library_models_ms6.py's, the shared near white pictures = make_library_models_mi1.py's (equal bytes = one image in the TexCache).
import os, sys
_h13 = os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(_h13, "make_library_models_ms6.py"), encoding="utf-8").read().split("\n# ---- run ---")[0])
MODELS.clear(); SEED7 = 10101
def farther(name, ratio):
    base = MODELS[name]
    def go():
        base(); ob = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]; bpy.context.view_layer.objects.active = ob; ob.select_set(True); m = ob.modifiers.new("far", "DECIMATE"); m.ratio = ratio; bpy.ops.object.modifier_apply(modifier="far")
    go.__name__ = name; MODELS[name.replace("_ms7", "_lod_ms7")] = go
def quoin(B, c, u, n, w, h, col, mi, seed, b=0.5, d=0.9, chip=0.0):
    """the face of one laid stone: its front a little proud of the wall and not quite true, a worn arris round it down to the joint; c = the middle of the joint plane, u = along the wall, n = outwards"""
    rnd = random.Random(seed); c, u, n = Vector(c), Vector(u).normalized(), Vector(n).normalized(); O, I = [], []
    for s, t in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        k = chip if rnd.random() < 0.3 else 0.0; O.append(c + u * s * w / 2 + Z * t * h / 2); I.append(c + u * s * (w / 2 - b - k * rnd.random()) + Z * t * (h / 2 - b - k * rnd.random()) + n * (d + rnd.uniform(-0.16, 0.16) - k * 0.2))
    vo, vi = [B.bm.verts.new(p) for p in O], [B.bm.verts.new(p) for p in I]; fs = [B.bm.faces.new(vi)] + [B.bm.faces.new([vo[i], vo[(i + 1) % 4], vi[(i + 1) % 4], vi[i]]) for i in range(4)]
    for f in fs: f.normal_update()
    if fs[0].normal.dot(n) < 0: [f.normal_flip() for f in fs]
    q = rnd.uniform(0.86, 1.1); paint(B, fs, col, mi, 0.045, 0.3, False)
    for i, f in enumerate(fs): B.facecol[f] = mul(col, q * (1.0 if i == 0 else 0.74 if i == 1 else 1.02 if i == 3 else 0.86))
    return fs
def ashlar(B, sx, sy, h, courses, pal, mi, seed, joint, tint=None, moss=None):
    """a block of laid stone, its sides at +-sx / 2, +-sy / 2: a closed core in the colour of the joints, the stones' faces in staggered courses on it"""
    rnd = random.Random(seed); ex, ey = sx / 2 - 0.55, sy / 2 - 0.55; loft(B, [[(x, y, z) for x, y in ((-ex, -ey), (ex, -ey), (ex, ey), (-ex, ey))] for z in (-0.05, h - 0.4)], joint, mi, (False, False), 0.05)
    zs = [0.0]
    for k in range(courses): zs.append(zs[-1] + rnd.uniform(0.85, 1.15))
    zs = [z / zs[-1] * (h - 0.35) for z in zs]
    for k in range(courses):
        for side, (L, e, u, n) in enumerate(((2 * ex, ey, (1, 0, 0), (0, -1, 0)), (2 * ey, ex, (0, 1, 0), (1, 0, 0)), (2 * ex, ey, (-1, 0, 0), (0, 1, 0)), (2 * ey, ex, (0, -1, 0), (-1, 0, 0)))):
            m = max(2, round(L / 13.0)); head = 5.6 if (k + side) % 2 else 9.4; tail = 9.4 if (k + side) % 2 else 5.6; w = [head] + [(L - head - tail) / (m - 1) * rnd.uniform(0.86, 1.14) for _ in range(m - 1)]; w = [q for q in w] + [tail]; s = (L - head - tail) / sum(w[1:-1]); w = [w[0]] + [q * s for q in w[1:-1]] + [w[-1]]; x = -L / 2
            for i, q in enumerate(w):
                c = Vector(u) * (x + q / 2) + Vector(n) * e + Z * ((zs[k] + zs[k + 1]) / 2); col = pal[rnd.randrange(len(pal))]; fq = quoin(B, c, u, n, q - 0.12, zs[k + 1] - zs[k] - 0.12, tint(c, col) if tint else col, mi, rnd.random() * 1e6, 0.45, 0.9, 0.8); x += q
                if moss: kc = B.facecol[fq[0]]; inner = {v for v in fq[0].verts}; run(B, fq, lambda p: moss(p, Vector(n), kc)); [B.vcol.__setitem__((round(v.co.x, 3), round(v.co.y, 3), round(v.co.z, 3)), mul(moss(v.co, Vector(n), kc), 0.72)) for f in fq for v in f.verts if v not in inner]
def flags(B, hx_, hy_, h, nx, ny, pal, mi, seed, joint):
    """a paved top exactly at h: a kerb of coping stones, slabs inside it with sunk joints"""
    rnd = random.Random(seed); flat(B, ((-hx_ + 0.3, -hy_ + 0.3, h - 0.75), (hx_ - 0.3, -hy_ + 0.3, h - 0.75), (hx_ - 0.3, hy_ - 0.3, h - 0.75), (-hx_ + 0.3, hy_ - 0.3, h - 0.75)), joint, mi); ys = [-hy_ + 2 * hy_ * j / ny for j in range(ny + 1)]
    for j in range(ny):
        off = rnd.uniform(-0.2, 0.2); xs = [-hx_] + [-hx_ + 2 * hx_ * (i + off * (1 if j % 2 else -1)) / nx for i in range(1, nx)] + [hx_]
        for i in range(nx):
            x0, x1, y0, y1 = xs[i] + 0.12, xs[i + 1] - 0.12, ys[j] + 0.12, ys[j + 1] - 0.12; b = 0.35; vo = [B.bm.verts.new(p) for p in ((x0, y0, h - 0.35), (x1, y0, h - 0.35), (x1, y1, h - 0.35), (x0, y1, h - 0.35))]; vi = [B.bm.verts.new(p) for p in ((x0 + b, y0 + b, h), (x1 - b, y0 + b, h), (x1 - b, y1 - b, h), (x0 + b, y1 - b, h))]
            fs = [B.bm.faces.new(vi)] + [B.bm.faces.new([vo[a], vo[(a + 1) % 4], vi[(a + 1) % 4], vi[a]]) for a in range(4)]; c = mul(pal[rnd.randrange(len(pal))], rnd.uniform(0.86, 1.02)); paint(B, fs, c, mi, 0.045, 0.3, False)
            for f in fs[1:]: B.facecol[f] = mul(c, 0.84)
def scree(B, box, sx, sy, n, pal, mi, seed):
    """fallen stones: one reaches each side of the old bounds, n more lie along the foot"""
    rnd = random.Random(seed); X0, X1, Y0, Y1 = box
    for k, (ex, ey, dx, dy) in enumerate(((X0, 0, -1, 0), (X1, 0, 1, 0), (0, Y0, 0, -1), (0, Y1, 0, 1))):
        gap = (abs(ex) - sx / 2) if dx else (abs(ey) - sy / 2)
        if gap < 1.2: continue
        r = min(2.4, gap * 0.52); t = rnd.uniform(-0.35, 0.35); rock(B, (ex - dx * r * 1.05 if dx else t * sx, ey - dy * r * 0.95 if dy else t * sy, r * 0.3), (r * 1.1, r, r * 0.8), pal[k % len(pal)], mi, k + seed, 1)
    for k in range(n):
        s = rnd.randrange(4); r = rnd.uniform(0.8, 1.9); q = r * 0.7 + rnd.uniform(0.2, 1.4); x, y = (rnd.uniform(-sx / 2, sx / 2), (1 if s == 0 else -1) * (sy / 2 + q)) if s < 2 else ((1 if s == 2 else -1) * (sx / 2 + q), rnd.uniform(-sy / 2, sy / 2)); x, y = max(X0 + r * 1.3, min(X1 - r * 1.3, x)), max(Y0 + r * 1.1, min(Y1 - r * 1.1, y)); rock(B, (x, y, r * 0.25), (r * 1.25, r, r * 0.75), mul(pal[k % len(pal)], rnd.uniform(0.86, 1.04)), mi, k + seed + 9, 1)
def board(B, M, w, L, t, col, wd, seed, broken=True):
    """a sawn plank from the origin of M along its +y, its end snapped off in splinters; the top at z 0"""
    rnd = random.Random(seed); e = [(w / 2, L * rnd.uniform(0.84, 0.94)), (w * 0.22, L * rnd.uniform(0.80, 0.9)), (w * 0.08, L), (-w * 0.12, L * rnd.uniform(0.84, 0.92)), (-w * 0.3, L * rnd.uniform(0.93, 0.99)), (-w / 2, L * rnd.uniform(0.80, 0.9))] if broken else [(w / 2, L), (-w / 2, L)]; P = [(-w / 2, 0.0), (w / 2, 0.0)] + e
    def f():
        V = [[B.bm.verts.new((x, y, z)) for x, y in P] for z in (0, -t)]; n = len(P); fs = [B.bm.faces.new(V[0]), B.bm.faces.new(V[1][::-1])] + [B.bm.faces.new([V[1][i], V[1][(i + 1) % n], V[0][(i + 1) % n], V[0][i]]) for i in range(n)]; paint(B, fs, col, wd, 0.05, 0.3, False)
        for i in range(2, n - 0): B.facecol[fs[2 + (i % n)]] = mul(OAKL, 1.02) if 2 <= i < n - 1 and broken else mul(col, 0.8)
    grab(B, f, M)

# ==== batch 1: the jump sites' masonry, the crumbling slab, ladder and planks ============================================
@model
def lib_j1_abut_40_ms7():   # x -20.35 .. 27.71, y -20.35 .. 31.00, z -0.04 .. 40.60 (a bridge abutment, top 40; the broken footbridge at +Y: stringers at x +-7, planks up to z 40.6)
    B = Builder(); st, wd, mt, cl = mats(B, "stone", "wood", "metal", "cloth"); K[0] = 0.7; PL = (hx("#CFAE86"), hx("#BC9970"), hx("#D8BA94"), hx("#AE8A62")); J = hx("#6E543C")
    ashlar(B, 40, 40, 40, 6, PL, st, SEED7 + 1, J, lambda c, q: mix(SANDY, q, 0.45 + c.z / 12)); flags(B, 20, 20, 40, 4, 4, PL, st, SEED7 + 2, J)
    for k in range(3): rbeam(B, (-12 + 12 * k, -20.42, 38.6), (6.4 - 0.5 * k, 0.4, 1.0), 0.1, OCH6, st, "x", 0.05)                          # the runners' ochre
    for s in (-1, 1):                                                                                                                  # the footbridge: stringers in their sockets, struts under them, both snapped
        flat(B, [(s * 7 - 1.7, 20.42, 36.9), (s * 7 + 1.7, 20.42, 36.9), (s * 7 + 1.7, 20.42, 39.9), (s * 7 - 1.7, 20.42, 39.9)][::-1], mul(J, 0.6), st); L = 11.4 if s > 0 else 8.4
        grab(B, lambda: baulk(B, (0, 0, 0), (0, L - 1.6, -0.25), 1.9, 1.7, hx("#A5784A"), wd, 5 + s), T(s * 7, 19.8, 38.7)); [grab(B, lambda: loft(B, [[(-0.35, 0, -0.35), (0.35, 0, -0.3), (0, 0, 0.4)], [(-0.02, q, 0), (0.02, q, 0), (0, q, 0.03)]], OAKL, wd), T(s * 7 + x, 19.8 + L - 1.8, 38.45 + z)) for x, z, q in ((-0.45, 0.35, 1.5), (0.4, 0.1, 1.2), (0.0, -0.4, 0.8))]
        strut(B, (s * 7, 20.3, 32.4), (s * 7, 25.4, 37.8), 1.3, 1.3, 0.2, OAKD, wd); [stud(B, (s * 7 + s * 1.02, 22.2 + k * 2.1, 38.7), (s, 0, 0), 0.28, GRAPH, mt, 6) for k in range(2)]
    for k, (y, L, a, r) in enumerate(((21.2, 17.4, 0.02, 0.0), (23.5, 16.6, -0.05, 0.015), (25.9, 13.4, 0.11, -0.03))): grab(B, lambda: board(B, ID, 2.1, L, 0.62, mul((OAKL, OAK, PINE)[k], 0.94), wd, 31 + k), T(-8.6 + 0.5 * k, y, 40.42 - 0.18 * k) @ Rz(-pi / 2 + a) @ Rx(r) @ T(0, 0, 0))
    grab(B, lambda: board(B, ID, 2.0, 7.6, 0.6, mul(OAK, 0.9), wd, 39), T(6.2, 27.6, 39.2) @ Rx(-1.15) @ Rz(0.12)); torus(B, (0, 20.95, 34), 1.2, 0.26, 10, 5, GRAPH, mt, axis=(0, 1, 0)); turned(B, [(0.55, 0), (0.5, 0.5), (0.001, 0.7)], 7, GRAPH, mt, fr((0, 20.4, 35.3), (0, 1, 0)))
    swept(B, [(0.2, 21.3, 32.9), (0.5, 21.6, 30.4), (0.1, 21.4, 27.4), (0.6, 21.5, 24.6)], 0.26, ROPEC, cl, 5, 2); scree(B, (-20.35, 27.71, -20.35, 31.0), 40, 40, 5, PL, st, 61)
    B.finish("lib_j1_abut_40_ms7", ao=0.20, top=0.30, bounce=0.10)
@model
def lib_j1_pier_40_ms7():   # x -29.84 .. 26.02, y -30.78 .. 30.76, z 0 .. 41.80 (an aqueduct's pier, top 40; the channel's walls at x +-8, z 41.8; arch springers on +-X at y +-22, z 31)
    B = Builder(); st, wd = mats(B, "stone", "wood"); K[0] = 0.7; PL = (hx("#D6CAB0"), hx("#C2B498"), hx("#E0D6C0"), hx("#B2A488")); J = hx("#6A6048"); MS = hx("#7E8A4A"); rnd = random.Random(SEED7 + 3)
    ashlar(B, 40, 60, 40, 6, PL, st, SEED7 + 4, J, lambda c, q: mix(SANDY, q, 0.45 + c.z / 12), lambda p, n, q: mix(q, MS, min(0.8, max(0.0, (0.55 * (n.y > 0.5) + 0.42 * (n.x < -0.5) * (0.4 + (p.y + 30) / 60)) * (1.5 - 0.022 * p.z) * (0.5 + 1.5 * noise.noise(Vector((p.x * 0.085, p.y * 0.085, p.z * 0.045 + 3)))))))); flags(B, 20, 30, 40, 4, 6, PL, st, SEED7 + 5, J)
    for s in (-1, 1):                                                                                                                  # the channel: worn curb stones, one missing; its bed darker, silt in it
        for k in range(6):
            if (s, k) == (1, 1): continue
            y = -24.2 + k * 9.68; zt = 41.8 - (0.5 if (k + s) % 4 == 0 else 0); grab(B, lambda: rbeam(B, (0, 0, 0), (2.6, 9.4, zt - 39.8), 0.5, mul(PL[(k * 2 + s) % 4], 0.9 + 0.05 * (k % 3)), st, "y", 0.3, 0.05, 0), T(s * 8, y, (zt + 39.8) / 2) @ Rz(0.02 * math.sin(k * 2.3 + s)))
        for q in (-1, 1):                                                                                                               # springers: three stones stepping out where the arch broke away
            for k in range(3): rbeam(B, (s * (20.4 + 0.35 * k), q * 22, 28.9 + 2.1 * k), (2.0 + 0.7 * k, 10.0 - 0.6 * (k == 2), 2.0), 0.4, PL[(k + q) % 4], st, "y", 0.25, 0.05, 0)
    flat(B, ((-6.6, -29.0, 40.05), (6.6, -29.0, 40.05), (6.6, 29.0, 40.05), (-6.6, 29.0, 40.05)), hx("#8E8064"), st); rock(B, (11.6, -15.6, 40.6), (2.6, 1.7, 1.1), PL[1], st, 5, 1)
    n = 3
    for k in range(n): rbeam(B, (-13 + 13 * k, -30.42, 38.5), (6.0, 0.4, 1.0), 0.1, OCH6, st, "x", 0.05)
    for k in range(10):                                                                                                                 # grass in the joints
        side = k % 4; x, y = ((rnd.uniform(-16, 16), -30) if side == 0 else (20, rnd.uniform(-26, 26)) if side == 1 else (rnd.uniform(-16, 16), 30) if side == 2 else (-20, rnd.uniform(-26, 26))); d = Vector((0, -1, 0) if side == 0 else (1, 0, 0) if side == 1 else (0, 1, 0) if side == 2 else (-1, 0, 0)); p = onto(B, (x * (0.5 if side % 2 else 1), y * (1 if side % 2 else 0.5), rnd.uniform(3, 34)), d, 0.1)[0]; q = Vector((-d.y, d.x, 0))
        for j in range(3): t = p + d * 1.2 + q * (j - 1) * 1.2 + Z * (1.7 - 0.6 * (j % 2)); flat(B, (p - q * 0.35, p + q * 0.35, t), mul(MS, 1.0 + 0.12 * j), st); flat(B, (p + q * 0.35, p - q * 0.35, t), mul(MS, 0.8), st)
    scree(B, (-29.84, 26.02, -30.78, 30.76), 40, 60, 6, PL, st, 81); B.finish("lib_j1_pier_40_ms7", ao=0.20, top=0.30, bounce=0.10)
@model
def lib_j1_lookout_72_ms7():   # x -28.37 .. 23.18, y -28.42 .. 26.67, z 0 .. 94.00 (a round tower, top 72, r 22; the pennant's pole at (-9, 8), a cairn at (7, 9))
    B = Builder(); st, wd, cl = mats(B, "stone", "wood", "cloth"); K[0] = 0.8; PL = (hx("#D8C29A"), hx("#C6AC82"), hx("#E2D0AC"), hx("#B89C72")); J = hx("#6E5A40"); rnd = random.Random(SEED7 + 6); H = 72.0; n = 14; cs = 9
    ro = lambda z: 22.9 - 1.0 * z / H; loft(B, [[(math.cos(k / n * tau) * (ro(z) - 1.1), math.sin(k / n * tau) * (ro(z) - 1.1), z) for k in range(n)] for z in (-0.05, 71.6)], J, st, (False, False), 0.05); zs = [0]
    for k in range(cs): zs.append(zs[-1] + rnd.uniform(0.86, 1.14))
    zs = [z / zs[-1] * 68.6 for z in zs]
    for k in range(cs):
        zc = (zs[k] + zs[k + 1]) / 2; ap = (ro(zc) - 0.5) * math.cos(pi / n); w = 2 * (ro(zc) - 0.5) * math.sin(pi / n)
        for i in range(n): a = (i + 0.5 * (k % 2)) / n * tau; c = Vector((math.cos(a) * (ap - 0.55), math.sin(a) * (ap - 0.55), zc)); q = PL[rnd.randrange(4)]; quoin(B, c, (-math.sin(a), math.cos(a), 0), c * Vector((1, 1, 0)), w - 0.1, zs[k + 1] - zs[k] - 0.12, mix(SANDY, q, 0.45 + zc / 14), st, rnd.random() * 1e6, 0.45, 0.95, 0.9)
    N = 16; cope = [(21.4, 68.5), (22.1, 68.9), (22.2, 71.3), (21.6, 72.0), (18.6, 72.0)]; f0 = set(B.bm.faces)                                                                       # the coping: a proud ring, painted ochre by the runners, worn
    for i in range(N):
        a0, a1 = (i + 0.03) / N * tau, (i + 0.97) / N * tau; rows = [[Vector((math.cos(a) * r, math.sin(a) * r, z)) for r, z in cope] for a in (a0, a1)]; V = [[B.bm.verts.new(p) for p in r] for r in rows]; q = mul(PL[rnd.randrange(4)], rnd.uniform(0.92, 1.06))
        for j in range(4): f = B.bm.faces.new([V[0][j], V[1][j], V[1][j + 1], V[0][j + 1]]); f.normal_update(); paint(B, [f], mix(q, OCH6, rnd.uniform(0.55, 0.95)) if j == 1 else q, st, 0.045, 0.3, False)
    flat(B, [(math.cos(i / N * tau) * 21.9, math.sin(i / N * tau) * 21.9, 71.62) for i in range(N)], J, st)
    for i in range(8):                                                                                                                  # paving: a ring of eight wedges, a round slab in the middle
        a0, a1 = (i + 0.02) / 8 * tau, (i + 0.98) / 8 * tau; am = (a0 + a1) / 2; f = flat(B, [(math.cos(a) * r, math.sin(a) * r, 72.0) for r, a in ((9.2, a0), (18.35, a0), (18.35, am), (18.35, a1), (9.2, a1), (9.2, am))], mul(PL[i % 4], rnd.uniform(0.84, 0.98)), st)
    flat(B, [(math.cos(i / 8 * tau) * 8.9, math.sin(i / 8 * tau) * 8.9, 72.0) for i in range(8)], mul(PL[2], 0.92), st)
    for k in range(6): a = k / 6 * tau - pi / 2; u = Vector((-math.sin(a), math.cos(a), 0)); d = Vector((math.cos(a), math.sin(a), 0)); [flat(B, [d * 22.45 + u * s * x + Z * z for x, z in ((0.0, 63.6), (2.6, 66.4), (2.6, 67.7), (0.0, 64.9))][::s], hx("#F2EBDC"), st) for s in (-1, 1)]
    P0 = Vector((-9, 8, 72)); turned(B, [(2.0, 0), (1.7, 1.0), (0.9, 1.5), (0.6, 1.5)], 8, PL[1], st, T(*P0)); turned(B, [(0.55, 0.5), (0.42, 21.6), (0.62, 21.7), (0.5, 22.0), (0.001, 22.0)], 6, OAK, wd, T(*P0))
    fl = lambda i, j: P0 + Vector((0.45 + 9.3 * i / 6, 0.9 * math.sin(i * 1.15) * i / 6, 21.4 - 0.4 * i / 6 - (6.0 - 0.4) * (j / 3) * (1 - 0.94 * i / 6) - 2.6 * i / 6))
    for flip in (False, True): skin(B, fl, 6, 3, lambda i, j: OCH6 if j == 1 else hx("#CC432F") if j == 0 else hx("#B43626"), cl, flip)
    for k in range(5): r = 2.5 - 0.42 * k; rock(B, (7 + 0.3 * math.sin(k * 2.2), 9 + 0.3 * math.cos(k * 3), 72.45 + k * 1.05), (r, r * 0.86, 0.75), PL[(k * 3) % 4], st, k + 20, 1)
    for x, y, r in ((-25.8, -9, 2.4), (-23, -14, 1.5), (7, -26.0, 2.3), (-5, -25.0, 1.4), (12, 24.2, 2.3), (-15, 21, 1.5), (18, -17, 1.3)): rock(B, (x, y, r * 0.3), (r * 1.08, r, r * 0.8), PL[int(r * 10) % 4], st, int(x + 50), 1)
    B.finish("lib_j1_lookout_72_ms7", ao=0.20, top=0.30, bounce=0.10)
@model
def lib_j1_crumble_34_ms7():   # x -16.65 .. 15.00, y -15.00 .. 17.55, z -0.04 .. 34.00 (a cracked slab 30 x 30 x 4 on a post of loose stones; it sinks under one's feet)
    B = Builder(); st = mats(B, "stone")[0]; PL = (hx("#DEC6A0"), hx("#C8AA80"), hx("#E6D4B4"), hx("#B8986C")); DK = hx("#5E4630"); rnd = random.Random(SEED7 + 7); K[0] = 0.7
    out = [(-14.0, -15), (-5, -14.7), (3, -15), (12.2, -14.6), (15, -12.4), (14.6, -4), (15, 5), (14.7, 11.2), (12.0, 12.4), (10.6, 15), (2, 14.6), (-7, 15), (-13.6, 14.6), (-15, 12.6), (-14.6, 3), (-15, -6), (-15, -13.4)]; N = len(out)                                  # the slab, one corner broken off
    ringz = lambda k, z, j: [(x * k + 0.5 * noise.noise(Vector((i, j, 3))), y * k + 0.5 * noise.noise(Vector((i, j, 9))), z + (0.8 * noise.noise(Vector((i * 1.3, j, 5))) if j < 2 else 0)) for i, (x, y) in enumerate(out)]
    f0 = set(B.bm.faces); loft(B, [ringz(0.80, 29.3, 0), ringz(0.955, 30.2, 1), ringz(0.985, 32.4, 1.5), [(x * 0.995, y * 0.995, 33.3) for x, y in out], [(x * 0.965, y * 0.965, 34.0) for x, y in out]], WHITE, st, (True, True), 0.05, 0.4); fs = since(B, f0); run(B, fs, lambda c: mul(mix(PL[1], PL[0], (c.z - 29) / 4), 1 + 0.22 * noise.noise(c * 0.25)))
    for f in fs: f.smooth = False
    for pts in (((-15, -2), (-8.5, -3.6), (-3.8, -0.8), (1.2, -2.6), (5.2, 1.4), (9.6, 0.6), (14.7, 3.4)), ((-3.8, -0.8), (-5.6, 5.2), (-3.0, 9.4), (-5.0, 14.7)), ((5.2, 1.4), (7.4, 7.4), (11.2, 12.8)), ((1.2, -2.6), (3.0, -8.0), (1.6, -14.8))):              # cracks right through it, running down its sides
        for a, b in zip(pts, pts[1:]):
            a, b = Vector((a[0], a[1], 34.03)), Vector((b[0], b[1], 34.03)); d = (b - a).normalized(); u = Vector((-d.y, d.x, 0)); wa, wb = 0.16 + 0.12 * (len(pts) % 2), 0.26; flat(B, (a - u * wa - d * 0.1, b - u * wb + d * 0.1, b + u * wb + d * 0.1, a + u * wa - d * 0.1), DK, st); flat(B, (a + u * wa, b + u * wb, b + u * (wb + 0.22), a + u * (wa + 0.18)), hx("#F4E8D0"), st)
        e = pts[0] if abs(pts[0][0]) > 14 else pts[-1]
        for e in ([pts[0], pts[-1]] if abs(pts[0][0]) > 14 else [pts[-1]]):
            d = Vector((1 if e[0] > 0 else -1, 0, 0)) if abs(e[0]) > abs(e[1]) else Vector((0, 1 if e[1] > 0 else -1, 0)); u = Vector((-d.y, d.x, 0)); q = [onto(B, (e[0] * 0.5 + u.x * (dx) + (e[0] * 0.5 if not d.x else 0), e[1] * 0.5 + u.y * dx + (e[1] * 0.5 if not d.y else 0), z), d, -0.05)[0] for dx, z in ((-0.2, 33.2), (-0.5, 31.0), (0.1, 30.4), (0.25, 31.4), (0.35, 33.2))]; f = flat(B, q, DK, st)[0]; f.normal_update(); f.normal_flip() if f.normal.dot(d) < 0 else None
    z = 0.0
    for k in range(6):                                                                                                                  # the post: loose stones, none quite over the one below
        h = (5.6, 5.0, 5.2, 4.6, 5.0, 4.4)[k]; s = 17.2 - 1.05 * k; grab(B, lambda: dressed(B, (0, 0), s, s * rnd.uniform(0.84, 1.0), 0, h + 0.1, mul(PL[(k * 3 + 1) % 4], rnd.uniform(0.9, 1.02)), st, 100 + k, 0.8, 1.1, tw=0.05, fine=False), T(rnd.uniform(-1.3, 1.3), rnd.uniform(-1.3, 1.3), z) @ Rz(rnd.uniform(-0.3, 0.3)) @ Rx(rnd.uniform(-0.035, 0.035))); z += h - 0.05
    for k in range(5): a = k * 1.3 + 0.4; r = rnd.uniform(1.0, 1.7); zz = (5.7, 15.9, 10.6, 25.0, 20.4)[k]; p = onto(B, (0, 0, zz), (math.cos(a), math.sin(a), 0), 0.4)[0]; rock(B, tuple(p), (r, r, r * 0.6), PL[k % 4], st, k + 40, 1, flat=False)     # wedges between them
    for x, y, r in ((-14.0, -3, 2.2), (12.4, 4.0, 2.0), (4, 15.2, 2.2), (-3, -12.8, 1.9), (-10.5, 10.5, 1.6), (11, -10, 1.4), (-12, -11, 1.1)): rock(B, (x, y, r * 0.3), (r * 1.15, r, r * 0.8), PL[int(r * 10) % 4], st, int(x + 60), 1)
    B.finish("lib_j1_crumble_34_ms7", ao=0.20, top=0.30, bounce=0.10)
@model
def lib_j1_ladder_ms7():   # x -3.59 .. 4.70, y -5.93 .. 2.90, z -0.17 .. 21.13 (a broken ladder leaning on a face: feet at y -5.5, the whole stile's head at (-3.2, 1.0, 21), the other snapped at z 15.5)
    B = Builder(); wd, cl = mats(B, "wood", "cloth"); PO, RU = hx("#9A7448"), hx("#B98F5C"); at = lambda z: -5.5 + 6.5 * z / 21.0
    limb(B, [(-3.2, at(z) , z) for z in (0, 5, 10.5, 16, 20.9)], (0.52, 0.47, 0.5, 0.44, 0.40), 7, PO, wd, 3, 0.05, 0.15, mul(PO, 0.78), OAKL); limb(B, [(3.2, at(0), 0), (3.22, at(5), 5), (3.15, at(10), 10), (3.25, at(15.2), 15.2)], (0.52, 0.48, 0.46, 0.44), 7, PO, wd, 8, 0.05, 0.15, mul(PO, 0.78), OAKL)
    grab(B, lambda: limb(B, [(0, 0, 0), (0.45, 0.9, 0.75), (1.3, 3.2, 1.6)], (0.40, 0.33, 0.06), 6, OAKL, wd, 5, 0.1, 0.2, mul(OAKL, 0.8)), T(3.2, at(15.0) + 0.1, 15.0)); [grab(B, lambda: loft(B, [[(-0.16, 0, 0), (0.16, 0, 0), (0, 0.22, 0)], [(-0.02, 0, L), (0.02, 0, L), (0, 0.02, L)]], OAKL, wd), T(3.2 + x, at(15.0) + y, 14.9)) for x, y, L in ((-0.2, 0, 1.5), (0.1, -0.25, 1.1))]
    for k in range(9):
        z = (k + 0.5) / 9 * 15.0; y = at(z) - 0.30
        for s in (-1, 1):                                                                                                               # lashings at every joint
            if s > 0 and k == 6: continue
            grab(B, lambda: turned(B, [(0.45, -0.34), (0.68, -0.2), (0.55, 0.0), (0.68, 0.2), (0.45, 0.34)], 6, lambda i, k: ROPEC if k % 2 else mul(ROPEC, 0.85), cl, ID), fr((s * 3.2, at(z), z), (0, 6.5, 21)))
        if k == 4: limb(B, [(-3.6, y, z), (-1.9, y, z - 0.1), (-0.9, y - 0.1, z - 0.35)], (0.32, 0.3, 0.05), 5, RU, wd, k, 0.06, 0.2, mul(RU, 0.8), OAKL); limb(B, [(3.6, y, z), (2.4, y, z - 0.25)], (0.32, 0.1), 5, RU, wd, k + 1, 0.06, 0.2, mul(RU, 0.8), OAKL); continue
        if k == 6: grab(B, lambda: limb(B, [(0, 0, 0.3), (0.1, 0, -2.4), (0.0, 0, -5.6)], (0.3, 0.3, 0.26), 5, RU, wd, k, 0.06, 0.2, mul(RU, 0.8), OAKL), T(-3.2, y - 0.25, z) @ Ry(-0.22)); continue
        limb(B, [(-3.59, y, z + 0.05), (0, y + 0.02, z - 0.08), (3.62, y, z + 0.06 * (-1) ** k)], (0.29, 0.32, 0.28), 6, mul(RU, 0.92 + 0.05 * (k % 3)), wd, k + 20, 0.05, 0.2, mul(RU, 0.8), OAKL)
    B.finish("lib_j1_ladder_ms7", ao=0.16, top=0.30, bounce=0.08)
@model
def lib_j1_planks_ms7():   # x -8 .. 8, y 0 .. 11.82, z -7.74 .. 0.26 (what is left of a footbridge: hangs off an edge at the origin over +Y and droops)
    B = Builder(); wd, mt, cl = mats(B, "wood", "metal", "cloth"); GRY = hx("#A58A66")
    for s, L, a in ((-1, 11.4, 0.38), (1, 12.1, 0.29)): grab(B, lambda: (baulk(B, (0, 0.05, 0), (0, L - 1.3, 0), 1.5, 1.35, hx("#8E6440"), wd, 4 + s), [loft(B, [[(x - 0.3, L - 1.5, z - 0.3), (x + 0.3, L - 1.5, z - 0.25), (x, L - 1.5, z + 0.3)], [(x - 0.02, L - 1.5 + q, z), (x + 0.02, L - 1.5 + q, z), (x, L - 1.5 + q, z + 0.03)]], OAKL, wd) for x, z, q in ((-0.3, 0.25, 1.4), (0.3, 0.1, 1.0), (0.0, -0.35, 0.7))]), T(s * 6.5, 0, -1.0) @ Rx(-a))
    PK = ((1.35, 16.0, 0.00, 0.012, -0.18, 1), (3.75, 15.7, 0.02, -0.02, -0.75, 1), (6.2, 13.4, -0.05, 0.10, -1.75, 0), (8.6, 9.6, 0.07, -0.20, -3.0, 0))
    for k, (y, L, rz, ry, z, whole) in enumerate(PK):
        s = -1 if k != 3 else 1; grab(B, lambda: board(B, ID, 2.15, L, 0.6, mul((OAKL, GRY, OAK, GRY)[k], 0.96), wd, 51 + k, not whole), T(s * 8.0, y, z + 0.1) @ Rz(s * pi / 2 + rz) @ Rx(ry) @ Ry(-s * (0.33 if k else 0.12))); [stud(B, (q * 6.5, y, z + 0.12), (0, 0.35, 1), 0.2, GRAPH, mt, 5) for q in (-1, 1) if whole]
    swept(B, [(-5.6, 7.9, -3.2), (-4.4, 8.4, -5.0), (-2.4, 8.7, -5.7), (0.6, 8.8, -4.4), (3.4, 8.7, -3.3)], 0.17, ROPEC, cl, 4, 2); swept(B, [(-6.3, 9.0, -3.8), (-6.0, 9.6, -5.6), (-6.3, 9.7, -7.5)], 0.17, ROPEC, cl, 4, 1)
    B.finish("lib_j1_planks_ms7", ao=0.16, top=0.30, bounce=0.08)

# ==== batch 2: the parts of the two original battle stages (plus/stage/PlusStage), one picture each, under 1,500 triangles ==
# the stages' ANALYTIC ground, the same sines as make_library_models_snow1.py and PlusStage.GROUND: keep in step (Blender Y = -port z)
def sm7(t): t = max(0.0, min(1.0, t)); return t * t * (3 - 2 * t)
def wav7(x, y, k): return math.sin(x * 0.011 * k + 1.3) * math.cos(y * 0.009 * k + 0.4) * 0.6 + math.sin((x + y) * 0.006 * k + 0.8) * 0.4
def gsnow(x, y):
    r, a = math.hypot(x, y), math.atan2(y, x)
    def fl(x, y, r):
        if r <= 200: return 0.0
        t = sm7((r - 200) / 520); return t ** 1.4 * 28 + wav7(x, y, 1.0) * 7 * t + 8 * max(0.0, math.sin(a * 3 + 0.7)) * sm7((r - 380) / 300)
    return fl(x, y, r) if r <= 720 else fl(720 * math.cos(a), 720 * math.sin(a), 720) + sm7((r - 720) / 930) * (38 + 16 * math.sin(3 * a + 1.1) + 12 * math.sin(7 * a + 0.3) + 6 * math.sin(13 * a + 2.0))
def gsand(x, y):
    r, a = math.hypot(x, y), math.atan2(y, x)
    def fl(x, y, r):
        if r <= 200: return 0.0
        t = sm7((r - 200) / 520); return t ** 1.6 * 22 + wav7(x, y, 0.75) * 10 * t
    return fl(x, y, r) if r <= 720 else fl(720 * math.cos(a), 720 * math.sin(a), 720) + sm7((r - 720) / 1000) * (30 + 14 * math.sin(2 * a + 0.4) + 9 * math.sin(5 * a + 1.7) + 5 * math.sin(11 * a + 0.2))
S7, S7D = hx("#E0BC82"), hx("#C69654"); STN = (hx("#C77E54"), hx("#DDA470"), hx("#A8613E"), hx("#D08F62")); SN, SND = hx("#F1F6FF"), hx("#B4C6E2"); HAZE = hx("#C9D8E4")
def mound(B, g, c, L, W, h, rot, col, mi, seed, n=12, uv=0.02, horn=0.4, lee=0.36):
    """a wind-blown drift lying on the ground g(x, y): a ragged foot sunk into it, long to windward, a crest pushed to the lee, its two ends drawn out; col(t, s) = the colour at the height t (0 .. 1) on the side s (1 = lee)"""
    ca, sa = math.cos(rot), math.sin(rot); R = []; cl = {}
    def P(k, sh, t, a):
        q = 1 + 0.16 * noise.noise(Vector((math.cos(a) * 1.7 + seed, math.sin(a) * 1.7, k * 0.8))); x, y = math.cos(a) * L * k * q, math.sin(a) * W * k * q + sh * W; y += horn * W * (x / L) ** 2 * (1 - 0.5 * t); X, Y = c[0] + x * ca - y * sa, c[1] + x * sa + y * ca; v = Vector((X, Y, g(X, Y) - 2.2 + (h + 2.2) * t * (1 + 0.12 * noise.noise(Vector((x * 0.05, seed, t))) if t else 1))); cl[(round(v.x, 3), round(v.y, 3), round(v.z, 3))] = col(t, 0.5 + 0.5 * math.sin(a)); return v
    for k, sh, t in ((1.0, 0.0, 0.0), (0.70, lee * 0.42, 0.50), (0.36, lee * 0.8, 0.88)): R.append([P(k, sh, t, i / n * tau) for i in range(n)])
    V = [[B.bm.verts.new(p) for p in r] for r in R]; o = B.bm.verts.new(P(0.0, lee, 1.0, 0)); fs = [B.bm.faces.new([V[j][i], V[j][(i + 1) % n], V[j + 1][(i + 1) % n], V[j + 1][i]]) for j in range(2) for i in range(n)] + [B.bm.faces.new([V[2][i], V[2][(i + 1) % n], o]) for i in range(n)]; paint(B, fs, WHITE, mi, uv, 3.0)
    run(B, fs, lambda p: cl.get((round(p.x, 3), round(p.y, 3), round(p.z, 3)), WHITE)); return fs
def outcrop(B, g, c, rx, ry, h, rot, mi, seed, n=8, beds=3, step=0.16, round_=0.0, uv=0.035, tilt=0.05):
    """sandstone in beds: each a ragged plate standing back from the one below it, dust lying on the steps, its foot sunk in the ground"""
    ca, sa = math.cos(rot), math.sin(rot); rows = []; g0 = min(g(c[0] + dx * rx * 0.8, c[1] + dy * ry * 0.8) for dx in (-1, 0, 1) for dy in (-1, 0, 1)) - 2.5
    for b in range(beds):
        z0, z1 = g0 + (h + 2.5) * b / beds, g0 + (h + 2.5) * (b + 0.86) / beds
        for e, z in ((0.03, z0 if b == 0 else z0 + 0.02 * h), (0.0 if b < beds - 1 or not round_ else -round_, z1)):
            r = []
            for i in range(n): a = i / n * tau; q = (1 - step * b) * (1 + e) * (1 + 0.30 * noise.noise(Vector((math.cos(a) * 1.3 + seed, math.sin(a) * 1.3, b * 0.8))) + 0.07 * (-1) ** (i + b)); x, y = math.cos(a) * rx * q + rx * 0.06 * b * math.sin(seed), math.sin(a) * ry * q; r.append((c[0] + x * ca - y * sa, c[1] + x * sa + y * ca, z + tilt * x + 0.05 * h * noise.noise(Vector((i * 1.7, b, seed)))))
            rows.append(r)
    f0 = set(B.bm.faces); loft(B, rows, WHITE, mi, (False, True), uv, 0.3); fs = since(B, f0)
    for f in fs:
        f.smooth = False; f.normal_update(); zt = (f.calc_center_median().z - g0) / (h + 2.5); q = STN[int(zt * beds * 1.02 + 0.15) % 4]; q = mul(q, 1 + 0.16 * noise.noise(f.calc_center_median() * 0.13 + Vector((seed, 0, 0)))); B.facecol[f] = mix(q, S7, 0.55 if f.normal.z > 0.75 else max(0, 0.45 - zt * 1.8))
    return fs
def tuft(B, p, mi, rnd, n=6, L=7.0, c0=hx("#8E7A48"), c1=hx("#DCCB92")):
    for q in range(n):
        a = q / n * tau + rnd.uniform(-0.3, 0.3); d = Vector((math.cos(a), math.sin(a), 0)); u = Vector((-d.y, d.x, 0)) * 0.42; l = L * rnd.uniform(0.7, 1.15); t = Vector(p) + d * l * rnd.uniform(0.25, 0.6) + Z * l
        for s in (1, -1): f = flat(B, [Vector(p) + d * 0.4 - u * s, Vector(p) + d * 0.4 + u * s, t], c0, mi); run(B, f, lambda v, t=t: c1 if (v - t).length < 0.01 else c0)
def ground7(B, g, radii, segs, colf, mi, uv=0.01, zf=None):
    V = [[B.bm.verts.new((r * math.cos(j / segs * tau), r * math.sin(j / segs * tau), zf(i, j / segs * tau, r) if zf else g(r * math.cos(j / segs * tau), r * math.sin(j / segs * tau)) - (4.0 if i == 0 else 0))) for j in range(segs)] for i, r in enumerate(radii)]
    fs = [B.bm.faces.new([V[i][j], V[i][(j + 1) % segs], V[i + 1][(j + 1) % segs], V[i + 1][j]]) for i in range(len(radii) - 1) for j in range(segs)]
    for f in fs: f.normal_update(); f.normal_flip() if f.normal.z < 0 else None
    paint(B, fs, WHITE, mi, uv, 3.0); run(B, fs, colf); return fs
@model
def lib_bst1_sable_rocks_ms7():   # x -244.62 .. 324.12, y -323.13 .. 326.18, z -4.08 .. 9.71 (boulders, pebbles and grass tufts near the ring; places as before)
    B = Builder(); st = mats(B, "stone")[0]; rnd = random.Random(SEED7 + 21)
    for k, (x, y, rx, ry, h, a) in enumerate(((240.7, -72.3, 9.5, 7.6, 6.0, 0.3), (-164.2, 152.8, 15, 11, 8.2, 0.1), (-230.9, 85.5, 12.4, 9.6, 8.4, -0.2), (-32.7, 317.2, 11.6, 8.4, 6.4, 0.0), (-163.7, -285.5, 12.6, 10.4, 7.0, 0.2), (-179, -268.9, 14.8, 11.4, 8.4, -0.1))):
        outcrop(B, gsand, (x, y), rx, ry, h, a, st, k * 3.7 + 1, 9, 3, 0.10, 0.24, 0.05, 0.05); s = 3.2 + 0.4 * (k % 3); b = a + 2.4 + k; q = (x + math.cos(b) * rx * 1.05, y + math.sin(b) * ry * 1.2); rock(B, (q[0], q[1], gsand(*q) + s * 0.3), (s * 1.3, s, s * 0.8), mix(STN[k % 4], S7, 0.25), st, k + 3, 2 if k < 3 else 1)
    for k, (x, y, s) in enumerate(((-241.5, -13.6, 2.4), (-233.4, -1.5, 2.8), (101.9, 178.4, 1.8), (103.8, 185.3, 2.8), (40.2, -320.0, 2.8), (37.1, -313.4, 3.3), (119.9, 105.1, 2.2), (126.9, 106.5, 1.9), (-209.8, 83.3, 2.7), (-205.5, 80.5, 2.2), (-73.9, 196.6, 2.0), (-76.6, 197.6, 2.6))): rock(B, (x, y, gsand(x, y) + s * 0.2), (s * 1.2, s, s * 0.75), mix(STN[(k * 3) % 4], S7, 0.3), st, k + 40, 1)
    for x, y in ((183.5, 95.9), (-195, -117.9), (-240.8, -150.4), (247.6, -222.8), (-197.9, -167.9), (-145.5, -257.4), (321, -6.9), (-221.9, 7.6)): tuft(B, (x, y, gsand(x, y) - 0.6), st, rnd, 7, 6.6)
    B.finish("lib_bst1_sable_rocks_ms7", ao=0.0, top=0.24, bounce=0.06)
@model
def lib_bst1_sable_dunes_ms7():   # x, y +-1850, z -3.57 .. 76.09 (dunes and sandstone ledges on the floor's rim, r 330 .. 680, and the ground past the rim, r 700 .. 1850; behind the foe, +Y, it stays open)
    B = Builder(); st = mats(B, "stone")[0]
    dc = lambda t, s: mix(mix(S7D, S7, 0.25 + 0.75 * t), hx("#A8763E"), 0.55 * s * (1 - t) * (1 if t > 0 else 0.3))
    for k, (x, y, L, h, a) in enumerate(((619, 98, 82, 24, 1.42), (325, 187, 62, 21, 2.05), (-392, 267, 82, 21, 0.95), (-336, 63, 62, 17, 1.4), (-475, -61, 64, 15, 1.75), (-375, -317, 64, 18, 2.35), (-144, -556, 76, 17, 2.9), (100, -348, 98, 17, 3.35), (215, -313, 82, 19, 3.75), (360, -128, 62, 18, 1.2))): mound(B, gsand, (x, y), L, 26 + (k * 7) % 12, h, a, dc, st, k * 2.3 + 1, 12, 0.035, 0.4, 0.62)
    for k, (x, y, rx, ry, h, a) in enumerate(((444, -386, 24, 17, 17, 0.7), (396, -157, 21, 17, 15, 0.3), (207, 471, 21, 15, 15, 1.0), (-134, -398, 24, 16, 15, 0.4), (182, -518, 22, 16, 16, 0.2), (-514, -193, 25, 18, 16, 0.8))): outcrop(B, gsand, (x, y), rx, ry, h, a, st, k * 5.1 + 2, 7, 3, 0.11, 0.06, 0.035, 0.04 * (-1) ** k)
    ground7(B, gsand, [700, 770, 900, 1100, 1400, 1850], 40, lambda p: mix(mix(hx("#BE9A6C"), hx("#DDBF90"), 0.45 + 0.45 * (0.5 + 0.5 * wav7(p.x, p.y, 0.5))), hx("#EADCC2"), 0.04 + 0.14 * (math.hypot(p.x, p.y) - 700) / 1150), st)
    B.finish("lib_bst1_sable_dunes_ms7", ao=0.0, top=0.22, bounce=0.06)
@model
def lib_bst1_sable_mesas_ms7():   # x, y +-2900, z -8 .. 333.44 (the far mesas, r 1750 .. 2900, where the old ones stood)
    B = Builder(); st = mats(B, "stone")[0]; sd = 2318; m_ = lambda a: noise.noise(Vector((math.cos(a) * 3.6, math.sin(a) * 3.6, sd))); N = 720; on = [m_(i / N * tau) > 0.16 for i in range(N)]; runs = []
    s = next(i for i in range(N) if not on[i]); i = 0
    while i < N:
        j = i
        while j < N and on[(s + j) % N]: j += 1
        if j > i: runs.append(((s + i) / N * tau, (s + j) / N * tau)); i = j
        i += 1
    low = lambda i, a, r: -8.0 if i == 0 else 120.0 if i == 3 else (44, 78)[i - 1] + 16 * noise.noise(Vector((math.cos(a) * 5, math.sin(a) * 5, i * 3.0)))
    ground7(B, None, [1750, 1980, 2400, 2900], 40, lambda p: mix(mix(STN[1], S7, 0.55 + 0.4 * noise.noise(p * 0.004)), HAZE, 0.06 + 0.20 * (math.hypot(p.x, p.y) - 1750) / 1150), st, 0.004, low)
    runs = sorted(runs, key=lambda q: q[0] - q[1]); L = []
    for a0, a1 in runs:                                                                                                                 # a wide one is a group: a long table and a butte that broke away from it
        L += [(a0 + (a1 - a0) * 0.36, (a1 - a0) * 0.62, 1.0, 0.0), (a0 + (a1 - a0) * 0.88, (a1 - a0) * 0.20, 0.8, 150.0)] if a1 - a0 > 0.36 else [((a0 + a1) / 2, a1 - a0, 1.0, 60.0 * math.sin(a0 * 5))]
    n = 12
    for k, (a, da, hk, dr) in enumerate(L[:8]):
        R = 2330 + dr; H = hk * (225 + 220 * abs(noise.noise(Vector((math.cos(a) * 1.6, math.sin(a) * 1.6, sd + 2))))); hw = max(75, da * R * 0.5); hd = min(210, 90 + hw * 0.35); rows = []; hz = 0.12 + 0.0001 * dr; ca, sa = math.cos(a + pi / 2), math.sin(a + pi / 2); cx, cy = math.cos(a) * R, math.sin(a) * R
        for t, e in ((0.05, 1.42), (0.30, 1.16), (0.46, 1.04), (0.50, 0.97), (0.72, 0.95), (0.76, 0.90), (1.0, 0.86)):                     # talus, cliff, a ledge, cliff, the rim
            r = []
            for i in range(n): q = i / n * tau; g_ = 0.20 * noise.noise(Vector((math.cos(q) * 2.2 + k * 3, math.sin(q) * 2.2, 0.3 * t))) + (0.075 * (-1) ** i if t > 0.3 else 0.03 * (-1) ** i); f_ = e * (1 + g_); x, y = math.cos(q) * hw * f_, math.sin(q) * hd * f_; r.append((cx + x * ca - y * sa, cy + x * sa + y * ca, H * t + (9 * noise.noise(Vector((i * 0.9, k, 2))) if t >= 0.46 else 14 * noise.noise(Vector((i * 1.3, k, t * 9))))))
            rows.append(r)
        f0 = set(B.bm.faces); loft(B, rows, WHITE, st, (False, True), 0.006, 0.3)
        for j, f in enumerate(since(B, f0)): f.smooth = False; b = min(5, j // n); q = (mix(STN[0], S7, 0.45), mix(STN[2], S7, 0.18), STN[2], STN[0], mul(STN[2], 0.92), STN[1])[b] if len(f.verts) == 4 else mix(STN[1], S7, 0.5); B.facecol[f] = mix(mul(q, 1 + 0.18 * noise.noise(Vector((j * 1.9, k * 2.0, 0.5)))), HAZE, hz)
    B.finish("lib_bst1_sable_mesas_ms7", ao=0.0, top=0.12, bounce=0.10)
@model
def lib_bst1_snow_drifts_ms7():   # x -581.55 .. 533.72, y -569.55 .. 483.15, z -19.08 .. 34.82 (drifts and frosted shrubs round the floor)
    B = Builder(); st = mats(B, "metal")[0]; rnd = random.Random(SEED7 + 24); sc = lambda t, s: mix(SN, SND, (0.05 if t > 0.9 else 0.16 + 0.62 * s) if t > 0 else 0.10 + 0.12 * s)
    for k, (x, y, L, h, a) in enumerate(((460, 53, 58, 20, 1.45), (411, 215, 74, 17, 2.05), (275, 325, 70, 13, 2.45), (45, 403, 50, 11, 3.0), (-71, 447, 56, 13, 3.3), (-198, 300, 56, 12, 3.75), (-443, 186, 52, 19, 4.3), (-549, -70, 70, 11, 4.8), (-377, -240, 56, 15, 5.4), (-287, -374, 64, 22, 5.6), (-119, -386, 54, 14, 6.0), (110, -531, 62, 17, 0.2), (222, -334, 62, 12, 0.6), (501, -296, 48, 15, 1.0))): mound(B, gsnow, (x, y), L, 25 + (k * 5) % 13, h, a, sc, st, k * 3.1 + 2, 12, 0.0002, 0.45, 0.62)
    for x, y in ((101, -378.6), (-435, 73.6), (338.7, -189), (387, -185.3), (-500.8, -104.3), (-112.8, 280), (-252.8, -205.4), (-195.2, 462.4), (-185, 206)):                          # shrubs: forked twigs, white with rime at their ends
        g = gsnow(x, y); br, w = hx("#5A4A40"), hx("#F4F8FC")
        for t in range(6):
            a = t / 6 * tau + rnd.uniform(-0.3, 0.3); d = Vector((math.cos(a), math.sin(a), 0)); L = rnd.uniform(7, 12); p = Vector((x, y, g - 1)); q = p + d * L * 0.28 + Z * L * 0.55; e = q + d * L * 0.25 + Z * L * 0.5; u = Vector((-d.y, d.x, 0)) * 0.5
            for tip, w0 in ((e, 0.5), (q + (d + u * 1.6).normalized() * L * 0.4 + Z * L * 0.25, 0.4)): f0 = set(B.bm.faces); b0 = p if tip is e else p.lerp(q, 0.7); loft(B, [[b0 + u * w0, b0 - u * w0 * 0.5 + d * w0 * 0.4, b0 - u * w0 * 0.5 - d * w0 * 0.4], [tip + u * 0.16, tip - u * 0.1 + d * 0.1, tip - u * 0.1 - d * 0.1]], br, st, (False, False), 0.02, 3.0); run(B, since(B, f0), lambda v, b0=b0: br if (v - b0).length < 1.0 else w)
    B.finish("lib_bst1_snow_drifts_ms7", ao=0.0, top=0.36, bounce=0.10)
@model
def lib_bst1_snow_ice_ms7():   # x -494.18 .. 418.20, y -570.83 .. 500.59, z -0.20 .. 48.56 (clusters of ice standing out of the snow, r 340 .. 600)
    B = Builder(); st = mats(B, "metal")[0]; I0, I1, I2 = hx("#5E9CC8"), hx("#A8D6F0"), hx("#F0FAFF")
    def shard(p, r, h, lean, n, seed):
        rr = random.Random(seed); d = Vector((math.cos(lean[0]), math.sin(lean[0]), 0)) * lean[1]; rows = []; c0 = rr.uniform(0, tau); off = Vector((math.cos(c0), math.sin(c0), 0)) * r * 0.35
        for t, k in ((0, 1.0), (0.42, 0.92), (0.74, 0.70)): rows.append([Vector(p) + d * h * t + Vector((math.cos(i / n * tau + 0.25 * t) * r * k * (1 + 0.16 * (-1) ** i), math.sin(i / n * tau + 0.25 * t) * r * k * 0.86, h * t + (0.10 * h * math.cos(i / n * tau - c0) if t > 0.6 else 0))) for i in range(n)])
        V = [[B.bm.verts.new(q) for q in w] for w in rows]; o = B.bm.verts.new(Vector(p) + d * h + off + Z * h); fs = [B.bm.faces.new([V[j][i], V[j][(i + 1) % n], V[j + 1][(i + 1) % n], V[j + 1][i]]) for j in range(2) for i in range(n)] + [B.bm.faces.new([V[2][i], V[2][(i + 1) % n], o]) for i in range(n)]
        paint(B, fs, WHITE, st, 0.03, 0.2, False)
        for k, f in enumerate(fs): f.normal_update(); t = (f.calc_center_median().z - p[2]) / h; q = mix(I0, I1, t * 1.7) if t < 0.55 else mix(I1, I2, (t - 0.5) * 1.6); B.facecol[f] = mix(mul(q, (0.88, 1.06, 0.97)[k % 3]), SN, 0.5 if f.normal.z > 0.45 else 0)
        run(B, fs, lambda v: (lambda t: mix(I0, I1, t * 1.9) if t < 0.52 else mix(I1, I2, (t - 0.5) * 2.0))((v.z - p[2]) / h))
    for k, (a, r) in enumerate(((-0.55, 360), (0.35, 430), (1.2, 520), (2.0, 400), (2.6, 560), (3.5, 470), (4.25, 380), (5.1, 600), (5.7, 340))):
        x, y = r * math.cos(a), r * math.sin(a); g = gsnow(x, y) - 2.5; H = (30, 25, 34, 22, 27, 33, 24, 30, 28)[k]; b = k * 2.1
        shard((x, y, g), 8.0, H, (b, 0.10), 6, k); shard((x + math.cos(b + 2) * 9, y + math.sin(b + 2) * 9, g), 4.8, H * 0.58, (b + 2, 0.32), 5, k + 20); shard((x + math.cos(b + 4.1) * 8.5, y + math.sin(b + 4.1) * 8.5, g), 4.2, H * 0.42, (b + 4.1, 0.42), 5, k + 40); shard((x + math.cos(b + 0.4) * 9.5, y + math.sin(b + 0.4) * 9.5, g), 3.0, H * 0.26, (b + 0.4, 0.5), 4, k + 60)
        mound(B, gsnow, (x + 2, y - 2), 19, 15, 4.2, b, lambda t, s: mix(SN, SND, 0.10 + 0.35 * s * (t < 0.9)), st, k * 1.9, 10, 0.0002, 0.2, 0.15)
    B.finish("lib_bst1_snow_ice_ms7", ao=0.0, top=0.22, bounce=0.14)
@model
def lib_bst1_snow_far_ms7():   # x, y +-3200, z 19.04 .. 463.18 (the foothills r 700 .. 1660, the pine belt at r ~1250, the far summits r 2650 .. 3200)
    B = Builder(); st = B.mat(material("bst1_far7_vc")); HO = hx("#E6ECF2"); PN = hx("#2E4A3C"); FP = (0.0, 0.85, 1.0, 0.55)
    ground7(B, gsnow, [700, 770, 880, 1030, 1220, 1440, 1660], 56, lambda p: mix(mix(hx("#F2F5FA"), hx("#C9D6E6"), 0.15 + 0.3 * (0.5 + 0.5 * wav7(p.x, p.y, 0.5))), HO, 0.04 + 0.16 * (math.hypot(p.x, p.y) - 700) / 960), st)
    def fz(i, a, r): c, s = math.cos(a), math.sin(a); n1 = 1 - abs(noise.noise(Vector((c * 3.1, s * 3.1, 61 + i * 0.25)))); n2 = 1 - abs(noise.noise(Vector((c * 9, s * 9, 67 + i * 0.4)))); return 40 + FP[i] * (90 + 320 * (n1 ** 2.0 * 0.85 + n2 ** 2.5 * 0.3))
    fs = ground7(B, None, [2650, 2820, 3000, 3200], 80, lambda p: WHITE, st, 0.01, fz); B.bm.normal_update()
    nz = {(round(v.co.x, 3), round(v.co.y, 3), round(v.co.z, 3)): v.normal.z for f in fs for v in f.verts}
    def fc(p): z = p.z; a = math.atan2(p.y, p.x); sn = nz.get((round(p.x, 3), round(p.y, 3), round(z, 3)), 1) > 0.72 - 0.25 * sm7((z - 200) / 150) + 0.1 * noise.noise(Vector((math.cos(a) * 8, math.sin(a) * 8, 83.0))); return mix(hx("#EEF2F8") if sn else mix(hx("#6F7C90"), hx("#8D99AB"), sm7(z / 600)), hx("#D5DFEB"), 0.46)
    run(B, fs, fc); k = 0; j = 0; rnd = random.Random(SEED7 + 26)
    while j < 230 and k < 114:                                                                                                          # the pines: three snowy tiers each, in clumps, near and far ones, facing the ring
        a = (j * 0.61803) % 1.0 * tau; j += 1
        if noise.noise(Vector((math.cos(a) * 5, math.sin(a) * 5, 77.0))) < -0.14: continue
        k += 1; R = 1165 + 190 * rnd.random(); h = (46 + 44 * rnd.random()) * R / 1250; d = Vector((math.cos(a), math.sin(a), 0)); u = Vector((-d.y, d.x, 0)); o = d * R; g = gsnow(o.x, o.y) - 4; w = h * 0.30; hz = 0.16 + 0.20 * (R - 1165) / 190; ln = rnd.uniform(-0.04, 0.04)
        for t in range(3):
            z0, z1, w_ = h * (0.06 + 0.25 * t), h * (0.54 + 0.23 * t), w * (1 - 0.27 * t); q = [o - d * 2.0 * t + u * w_ * s * (1 + 0.12 * rnd.uniform(-1, 1)) + Z * (g + z0 + rnd.uniform(-1, 1)) for s in (-1, 1)] + [o - d * 2.0 * t + u * ln * h + Z * (g + z1)]; f = flat(B, q, PN, st)[0]; f.normal_update(); f.normal_flip() if f.normal.dot(d) > 0 else None
            f.smooth = False; tip = q[2]; dk = mix(mul(PN, 1.0 + 0.15 * t), HO, hz); run(B, [f], lambda v, tip=tip, dk=dk: mix(hx("#E9F0F6"), HO, 0.2) if (v - tip).length < 0.01 else dk)
    B.finish("lib_bst1_snow_far_ms7", ao=0.0, top=0.12, bounce=0.12)

# ==== more batches above this line ======================================================================================
for _n, _r in (("lib_j1_abut_40_ms7", 0.45), ("lib_j1_pier_40_ms7", 0.52), ("lib_j1_lookout_72_ms7", 0.45)): farther(_n, _r)
# ---- run ---------------------------------------------------------------------------------------------------------------
if __name__ == "__main__":
    for name, fn in MODELS.items():
        if ONLY and name not in ONLY: continue
        reset(); K[0] = 1.0; fn(); p, tris = export(name); print("TRIS", name, tris, os.path.getsize(p) // 1024)
    print("DONE")
