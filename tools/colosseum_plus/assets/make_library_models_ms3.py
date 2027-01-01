# COLOSSEUM+ asset library (MS3, 2026-12-31; user: "models composed of primitive objects ... look like squares put together", "keep the new models flowing"):
# the third set of plain pieces RE-MADE - ORIGINAL models (no disc data, no game art; every shape and texture generated here, seeded).
# Same origin, footprint, height, facing as the ones they stand in for (the comment at each function = the old bounds, front -Y).
#   blender.exe -b --factory-startup --python make_library_models_ms3.py -- <outdir> [name,name,...]
# Helpers and the six shared, near white pictures = make_library_models_mi1.py's (equal bytes = one image in the TexCache); the colour is in the vertices.
import os, sys
_h9 = os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(_h9, "make_library_models_mi1.py"), encoding="utf-8").read().split("\n# ---- run ---")[0])
MODELS.clear(); SEEDMS = 9501
MOSS, ROPEC, RUSTC, GRAPH = hx("#7C8450"), hx("#C9AE7C"), hx("#9A5230"), hx("#3C4248")


# ---- helpers -----------------------------------------------------------------------------------------------------------
def rope(B, pts, r, mi, col=ROPEC, lay=0.55, seg=6, sub=3):
    """a three-strand rope: the section has three lobes and turns as it runs"""
    P = [Vector(p) for p in pts]; Q = []
    for i in range(len(P) - 1):
        a, b, c, d = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]
        for k in range(sub): t = k / sub; Q.append(0.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    Q.append(P[-1]); rows = []; up = None; run = 0.0
    for i, p in enumerate(Q):
        d = (Q[min(i + 1, len(Q) - 1)] - Q[max(i - 1, 0)]).normalized(); run += (p - Q[i - 1]).length if i else 0
        if up is None: up = d.orthogonal().normalized()
        up = (up - d * up.dot(d)).normalized(); w = d.cross(up); tw = run / r * lay
        rows.append([p + (up * math.cos(k / seg * tau + tw) + w * math.sin(k / seg * tau + tw)) * r * (1.08 if k % 2 else 0.80) for k in range(seg)])
    fs = loft(B, rows, col, mi, s=0.1, sharp=1.6)
    for j, f in enumerate(fs[:-2]): B.facecol[f] = mul(col, 1.0 if (j % seg) % 2 else 0.80)
    return fs
def disc(B, c, d, up, r, cell, mi, seg=16, dome=0.0, col=WHITE):
    """a round picture (cell of tex_decals) lying on a face that looks along d, a little domed"""
    c, d, up = Vector(c), Vector(d).normalized(), Vector(up); u = up.cross(d).normalized(); v = d.cross(u); x0, y0 = cell % 4 / 4 + 0.125, cell // 4 / 2 + 0.25
    o = B.bm.verts.new(c + d * dome); R = [B.bm.verts.new(c + (u * math.cos(k / seg * tau) + v * math.sin(k / seg * tau)) * r) for k in range(seg)]
    for k in range(seg):
        f = B.bm.faces.new([o, R[k], R[(k + 1) % seg]]); f.material_index = mi; f.smooth = True; B.facecol[f] = col
        for l in f.loops: q = l.vert.co - c; l[B.uv].uv = (x0 + q.dot(u) / r * 0.115, y0 + q.dot(v) / r * 0.23)
def rock(B, c, s, col, mi, seed, sub=2, amp=0.30, flat=True):
    """a weathered stone: an icosphere pushed about, flattened facets, a flat underside"""
    ret = bmesh.ops.create_icosphere(B.bm, subdivisions=sub, radius=1.0); vs = ret["verts"]
    for v in vs:
        p = v.co.copy(); q = 1 + amp * noise.noise(p * 1.1 + Vector((seed, seed * 0.7, 0))) + amp * 0.35 * noise.noise(p * 3.1 + Vector((0, seed, 3)))
        m = max(abs(p.x), abs(p.y), abs(p.z)); p = p * q * (0.62 + 0.38 / max(m, 0.6) * 0.8)
        if flat: p.z = max(p.z, -0.55)
        v.co = Vector((c[0] + p.x * s[0], c[1] + p.y * s[1], c[2] + p.z * s[2]))
    fs = list({f for v in vs for f in v.link_faces}); return paint(B, fs, col if callable(col) else (lambda c_, n: mul(col, 0.92 + 0.12 * n.z)), mi, 0.07, 0.5)
def mossy(c, k): return tuple(c[i] * (1 - k) + MOSS[i] * k for i in range(3)) + (1,)
def dressed(B, c, w, d, z0, z1, col, mi, seed, r=0.35, chip=0.25, uv=0.05, M=ID, taper=0.0, tw=0.0, fine=False):
    """a dressed block gone old: soft arrises, sides that are not quite true, a few knocked corners"""
    rnd = random.Random(seed); rows = []; H = z1 - z0; prof = [(-r * 0.8, z0), (0, z0 + min(r, H * 0.2)), (0.04, z0 + H * 0.5), (0, z1 - min(r, H * 0.2)), (-r * 0.8, z1)]
    if not fine: prof = [(-r * 0.4, z0), (0.02, z0 + H * 0.35), (0, z1 - min(r, H * 0.2)), (-r * 0.8, z1)]
    knock = [max(0.0, rnd.uniform(-1.2, 1.0)) * chip for _ in range(4)]
    for k, (q, z) in enumerate(prof):
        t = (z - z0) / H; hw, hd = w / 2 * (1 - taper * t) + q, d / 2 * (1 - taper * t) + q; P = []
        for s, (x, y) in enumerate(tube(hw, hd, min(r, hw * 0.4, hd * 0.4), 1)):                             # two points a corner, then two more a side
            P.append((x, y))
        full = []
        for i, a in enumerate(P):
            b = P[(i + 1) % len(P)]; full.append(a)
            if i % 2 and not fine: full.append(((a[0] + b[0]) / 2, (a[1] + b[1]) / 2))
            elif i % 2: full += [((a[0] * 2 + b[0]) / 3, (a[1] * 2 + b[1]) / 3), ((a[0] + b[0] * 2) / 3, (a[1] + b[1] * 2) / 3)]
        row = []
        for x, y in full:
            nn = noise.noise(Vector((x * 0.35 + seed, y * 0.35, z * 0.3))); cor = (0 if x > 0 and y > 0 else 1 if y > 0 else 2 if x < 0 else 3); near = max(0, abs(x) / hw + abs(y) / hd - 1.45) * 2 * knock[cor] * (1.6 if t > 0.6 else 0.6)
            e = 1 + 0.022 * nn - near * 0.10; ca, sa = math.cos(tw * t), math.sin(tw * t); X, Y = x * e, y * e
            row.append(M @ Vector((c[0] + X * ca - Y * sa, c[1] + X * sa + Y * ca, z - near * 0.5 * t + 0.10 * nn * (1 if 0 < k < len(prof) - 1 else 0.4))))
        rows.append(row)
    return loft(B, rows, col, mi, s=uv, sharp=0.75)


# ==== set 1 =============================================================================================================
@model
def lib_relay_rack_ms3():   # x +-8.15, y -6.20 .. 4.40, z -0.02 .. 23.90
    B = Builder(); mt, dc, wd = mats(B, "metal", "decal", "wood"); BODY, DK, FACE = hx("#76867C"), hx("#2C3236"), hx("#A8B2A6"); F = -4.16
    stack(B, [(6.7, 3.6, 0.5, -0.02), (6.7, 3.6, 0.5, 1.4)], DK, mt, 2, off=(0, 0.1))
    stack(B, [(7.2, 4.0, 0.8, 1.2), (7.45, 4.25, 0.9, 1.55), (7.45, 4.25, 0.9, 22.3), (7.25, 4.05, 0.9, 22.95), (6.5, 3.4, 0.8, 23.35)], lambda c, n: mul(BODY, 1.12) if n.z > 0.5 else BODY, mt, 3, 0.05, off=(0, 0.1))
    for y in (-1.6, 0.2, 2.0): rbeam(B, (0, y, 23.45), (9.0, 0.9, 0.55), 0.2, mul(BODY, 0.8), mt)                                    # the hood's three vents
    turned(B, [(0.9, 0), (0.9, 0.25), (0.6, 0.35), (0.6, 0.55), (0.001, 0.55)], 10, BRASS, mt, T(5.6, 1.9, 23.34))
    for s in (-1, 1):                                                                                                                  # the rack's rails, bolted
        rbeam(B, (s * 6.75, F - 0.12, 12.4), (0.9, 0.44, 20.2), 0.12, ALU, mt, "z", 0.1)
        for z in (3.0, 6.3, 9.0, 11.6, 15.1, 20.9): bolt(B, (s * 6.75, F - 0.34, z), (0, -1, 0), 0.26, STEEL, mt)
    P = lambda z, h, col, w=12.4: panel(B, (0, F, z), (1, 0, 0), (0, 0, 1), w, h, 0.3, 0.24, col, mt)
    P(21.35, 1.2, DK); decal(B, (-2.6, F - 0.27, 21.35), (1, 0, 0), (0, 0, 1), 5.6, 0.8, 4, dc, crop=(0.05, 0.42, 0.95, 0.66))
    for k, c in enumerate((GREENL, AMBER, RED)): turned(B, [(0.36, 0), (0.36, 0.16), (0.26, 0.3), (0.001, 0.38)], 8, c, mt, fr((2.4 + k * 1.25, F - 0.2, 21.35), (0, -1, 0)))
    P(17.85, 5.4, FACE)                                                                                                                # a round scope, a hooded text screen
    turned(B, [(2.45, 0), (2.45, 0.7), (2.25, 0.95), (2.02, 0.85), (1.95, 0.3)], 20, DK, mt, fr((-3.55, F - 0.2, 17.9), (0, -1, 0))); disc(B, (-3.55, F - 0.5, 17.9), (0, -1, 0), (0, 0, 1), 1.98, 6, dc, 18, 0.22)
    panel(B, (2.45, F - 0.2, 17.9), (1, 0, 0), (0, 0, 1), 6.0, 4.5, 0.7, 0.62, DK, mt, glass=mt, fw=0.55, gcol=INK, n=3); decal(B, (2.45, F - 0.34, 17.9), (1, 0, 0), (0, 0, 1), 4.8, 3.3, 1, dc)
    prism(B, [(-0.6, 20.05), (5.5, 20.05), (5.3, 20.35), (-0.4, 20.35)], F - 1.35, F - 0.15, 0.1, DK, mt)
    P(13.45, 3.0, DK)                                                                                                                  # three meters
    for k in range(3): dial(B, (-4.1 + k * 4.1, F - 0.22, 13.45), (0, -1, 0), (0, 0, 1), 1.12, mt, dc)
    P(10.3, 2.9, FACE)                                                                                                                 # the patch bay with its cords plugged in
    J = lambda i, j: Vector((-5.0 + i * 1.43, F - 0.24, 9.75 + j * 1.15))
    for i in range(8):
        for j in range(2): turned(B, [(0.36, 0), (0.36, 0.14), (0.2, 0.16), (0.2, -0.05)], 6, BRASS if (i + j) % 3 else IRON, mt, fr(J(i, j), (0, -1, 0)))
    for (i, j), (k, l), c, sag in (((0, 1), (3, 0), RED, 1.9), ((2, 1), (6, 1), HAZY, 2.6), ((4, 0), (7, 1), hx("#4E8CA8"), 1.7), ((1, 0), (5, 1), hx("#E6E2D6"), 2.3)):
        a, b = J(i, j), J(k, l); o = Vector((0, -0.75, 0)); m = (a + b) / 2 + Vector((0, -1.0, -sag))
        for q in (a, b): turned(B, [(0.24, 0), (0.24, 0.6), (0.14, 0.75)], 6, INK, mt, fr(q, (0, -1, 0)))
        swept(B, [a + o * 0.8, a + o * 1.25 + Vector((0, 0, -0.35)), m, b + o * 1.25 + Vector((0, 0, -0.35)), b + o * 0.8], 0.15, c, mt, 5, 3)
    P(7.7, 1.6, DK)                                                                                                                    # selector knobs and toggles
    for k in range(3): c = (-4.9 + k * 1.9, F - 0.22, 7.7); knob(B, c, (0, -1, 0), 0.58, 0.55, IRON, mt, 10); rbeam(B, (c[0], c[1] - 0.6, c[2]), (0.16, 0.12, 0.9), 0.04, CREAM, mt, "z")
    for k in range(4): c = (1.2 + k * 1.3, F - 0.22, 7.7); knob(B, c, (0, -1, 0), 0.3, 0.2, CHROME, mt, 7); rod(B, (c[0], c[1] - 0.1, c[2]), (c[0], c[1] - 0.75, c[2] + (0.42 if k % 2 else -0.42)), 0.12, 5, CHROME, mt, caps=True)
    P(4.35, 4.3, BODY); panel(B, (0, F - 0.2, 4.35), (1, 0, 0), (0, 0, 1), 11.2, 3.3, 0.4, 0.3, mul(BODY, 1.15), mt)                    # the battery drawer, its label, the pull and a paper on the ledge
    decal(B, (-3.6, F - 0.53, 4.5), (1, 0, 0), (0, 0, 1), 2.8, 2.0, 5, dc); decal(B, (3.7, F - 0.53, 4.5), (1, 0, 0), (0, 0, 1), 2.9, 1.9, 4, dc)
    handle(B, (-1.5, F - 0.4, 4.4), (1.5, F - 0.4, 4.4), (0, -1.05, 0), 0.24, CHROME, mt, 7)
    rbeam(B, (0, F - 1.0, 6.62), (12.2, 2.0, 0.3), 0.12, ALU, mt)
    for x in (-5.2, 5.2): prism(B, [(x - 0.16, 6.55), (x + 0.16, 6.55), (x + 0.16, 5.7), (x - 0.16, 5.7)], F - 1.2, F, 0.04, DK, mt)
    grab(B, lambda: decal(B, (0, 0, 0), (1, 0, 0), (0, 1, 0), 2.6, 1.5, 4, dc), T(3.6, F - 1.05, 6.80) @ Rz(0.18)); rod(B, (0.5, F - 0.7, 6.88), (2.2, F - 1.3, 6.88), 0.1, 6, HAZY, mt, caps=True)
    for s in (-1, 1):                                                                                                                  # louvred sides, lifting handles
        M = Rz(-s * pi / 2) if s > 0 else Rz(pi / 2)
        grab(B, lambda: slats(B, -2.6, 2.6, 13.0, 19.5, 0, 7, mul(BODY, 0.92), mt, 0.34), T(s * 7.43, 0.1, 0) @ M); handle(B, (s * 7.4, -1.4, 10.2), (s * 7.4, 1.6, 10.2), (s * 0.62, 0, 0), 0.2, IRON, mt)
    swept(B, [(-5.2, 4.1, 21.6), (-5.4, 4.2, 16), (-4.6, 4.15, 9), (-5.2, 4.1, 0.4)], 0.28, INK, mt, 6, 2); swept(B, [(-4.2, 4.1, 21.6), (-4.5, 4.2, 14), (-3.6, 4.1, 0.4)], 0.24, RED, mt, 5, 2)
    B.finish("lib_relay_rack_ms3", ao=0.28, top=0.24, bounce=0.03)

@model
def lib_bollard_ms3():   # x -3.40 .. 5.33, y +-3.40, z 0 .. 6.50
    B = Builder(); mt, st, ru, cl = mats(B, "metal", "stone", "rusty", "cloth"); CI = hx("#3A4148")
    dressed(B, (0, 0), 6.7, 6.7, -0.05, 1.05, hx("#CDBE9E"), st, 11, 0.4, 0.5, 0.09)
    prof = [(2.55, 0.95), (2.6, 1.25), (2.35, 1.42), (1.75, 1.62), (1.45, 2.1), (1.36, 3.2), (1.42, 4.3), (1.62, 4.75), (2.2, 4.98), (2.52, 5.2), (2.6, 5.45), (2.45, 5.75), (1.9, 6.1), (1.1, 6.38), (0.001, 6.5)]
    lathe(B, prof, 20, lambda i, k: mul(CI, 1.3) if k in (8, 9, 10) else mul(CI, 1.12) if k > 10 else CI, ru, uvu=1, uvv=0.08)
    for k in range(6): bolt(B, pol(k / 6 * tau + 0.3, 2.12, 1.36), (0, 0, 1), 0.3, mul(CI, 1.5), mt)
    H = [];                                                                                                                              # three round turns, the tail brought off and dropped on the stone
    for k in range(37): a = k / 12 * tau - 1.2; H.append((math.cos(a) * (1.78 + 0.05 * math.sin(k)), math.sin(a) * 1.78, 2.05 + k / 36 * 1.62))
    a = 36 / 12 * tau - 1.2; e = Vector(H[-1]); t = Vector((-math.sin(a), math.cos(a), 0)); H += [e + t * 1.3 + Vector((0.1, 0, -0.35)), (3.15, 0.55, 2.5), (3.75, 1.2, 1.35), (4.2, 1.5, 0.4), (5.0, 1.0, 0.32)]
    rope(B, H, 0.33, cl, seg=6, sub=1)
    for k in range(4): rod(B, (4.95, 1.02, 0.32), (5.3, 0.62 + k * 0.2, 0.12 + 0.13 * (k % 3)), 0.09, 4, mul(ROPEC, 1.1), cl)
    B.finish("lib_bollard_ms3", ao=0.34, top=0.30, bounce=0.05)

@model
def lib_buoy_ms3():   # x -4.81 .. 4.73, y +-4.70, z -4.54 .. 13.00 (the water line near 0)
    B = Builder(); mt, ru = mats(B, "metal", "rusty"); RD, WH, WEED = hx("#D2412E"), hx("#EDE8DA"), hx("#55683A"); S = 20
    prof = [(0.001, -4.5), (0.9, -4.45), (1.1, -4.1), (2.4, -3.6), (3.6, -2.5), (4.2, -1.2), (4.34, -0.35), (4.34, 0.0), (4.7, 0.12), (4.7, 0.62), (4.34, 0.74), (4.3, 1.5), (3.95, 2.35), (3.0, 2.95), (1.9, 3.15), (0.001, 3.15)]
    col = lambda i, k: mul(WEED, 0.8 + 0.3 * ((i * 7 + k) % 5) / 5) if k < 4 else mul(RD, 0.72) if k < 6 else INK if k in (7, 8, 9) else WH if k in (6, 10) else RD
    lathe(B, prof, S, col, ru, uvu=2, uvv=0.07)
    rnd = random.Random(SEEDMS + 3)
    for k in range(9): a = rnd.uniform(0, tau); z = rnd.uniform(-1.4, -0.25); turned(B, [(0.34, 0), (0.18, 0.3), (0.1, 0.22)], 6, hx("#CFC8B4"), mt, fr(pol(a, 4.22, z), pol(a, 1, 0)) @ Matrix.Scale(rnd.uniform(0.7, 1.4), 4))
    for k in range(4):                                                                                                                  # lifting eyes, the deck hatch
        a = k / 4 * tau + pi / 4; handle(B, pol(a - 0.09, 3.15, 2.85), pol(a + 0.09, 3.15, 2.85), pol(a, 0.2, 0.75), 0.14, STEEL, mt, 5)
    turned(B, [(1.5, 0), (1.5, 0.28), (1.3, 0.4), (0.001, 0.44)], 14, mul(RD, 0.8), mt, T(0, 0, 3.12))
    for k in range(6): bolt(B, pol(k / 6 * tau, 1.25, 3.5), (0, 0, 1), 0.16, CHROME, mt)
    L = lambda k, t: Vector((math.cos(k * pi / 2 + pi / 4), math.sin(k * pi / 2 + pi / 4), 0)) * (2.55 - 1.45 * t) + Vector((0, 0, 3.0 + 6.8 * t))   # the lattice
    for k in range(4):
        rod(B, L(k, 0), L(k, 1), 0.22, 7, GRAPH, mt); turned(B, [(0.45, 0), (0.45, 0.16), (0.25, 0.3)], 8, GRAPH, mt, T(*L(k, 0)))
        for a, b in ((0.0, 0.42), (0.42, 0.78)): rod(B, L(k, a), L(k + 1, b), 0.11, 5, STEEL, mt); rod(B, L(k + 1, a), L(k, b), 0.11, 5, STEEL, mt)
        for t in (0.42, 0.78): rod(B, L(k, t), L(k + 1, t), 0.13, 5, GRAPH, mt)
    for k in range(2): grab(B, lambda: prism(B, [(-1.05, 6.0), (0, 4.9), (1.05, 6.0), (0, 7.1)], -0.06, 0.06, 0.03, ALU, mt), Rz(k * pi / 2 + pi / 4))          # the radar reflector inside it
    turned(B, [(1.35, 9.65), (1.5, 9.8), (1.5, 10.1), (1.2, 10.2), (0.95, 10.2)], 14, GRAPH, mt, ID)                                      # the lantern: a ribbed lens in a cage under a cap
    turned(B, [(0.82, 10.1), (0.95, 10.35), (0.84, 10.55), (0.98, 10.8), (0.86, 11.0), (0.98, 11.25), (0.84, 11.5), (0.7, 11.7)], 14, lambda i, k: hx("#FFE08A") if k % 2 else hx("#F8B838"), mt, ID)
    for k in range(5): a = k / 5 * tau; swept(B, [pol(a, 1.3, 10.1), pol(a, 1.4, 10.9), pol(a, 1.15, 11.8)], 0.09, GRAPH, mt, 5, 2)
    turned(B, [(1.4, 11.62), (1.42, 11.8), (1.05, 12.2), (0.4, 12.5), (0.22, 12.6), (0.22, 12.9), (0.001, 13.0)], 14, RD, mt, ID)
    decal_z = 1.95; swept(B, [(4.1, -1.2, 1.9), (4.6, -1.5, 1.0), (4.45, -1.4, -0.6), (3.6, -1.1, -2.6), (2.0, -0.6, -4.2)], 0.17, IRON, mt, 5, 2)      # the mooring pennant
    B.finish("lib_buoy_ms3", ao=0.26, top=0.26, bounce=0.05)

def spoked(B, M, R, col, mi, n=5, tread=CHROME, flange=0.55, w=0.95):
    """a cast rail wheel, axis z of M, flange at the +z side: tread, flange, curved spokes, a hub with its cap"""
    turned(B, [(R - 0.75, -w / 2), (R - 0.08, -w / 2), (R, -w / 2 + 0.1), (R + 0.04, w * 0.2), (R + flange, w * 0.34), (R + flange, w * 0.6), (R - 0.7, w * 0.6), (R - 0.78, 0), (R - 0.75, -w / 2)], 22, lambda i, k: tread if k in (1, 2) else col, mi, M)
    turned(B, [(0.001, -w * 0.9), (0.55, -w * 0.88), (0.62, -w * 0.7), (1.0, -w * 0.6), (1.08, -w * 0.4), (1.08, w * 0.5), (0.001, w * 0.5)], 10, mul(col, 1.15), mi, M)
    for k in range(n):
        a = k / n * tau
        grab(B, lambda: loft(B, [[(r, math.sin(q) * hw + bend, math.cos(q) * 0.26 + 0.02) for q in [j / 6 * tau for j in range(6)]] for r, hw, bend in ((0.9, 0.5, 0), (R * 0.45, 0.34, 0.16), (R - 0.65, 0.5, 0))], col, mi, (False, False), sharp=1.2), M @ Rz(a))
def gear(B, M, R, n, h, col, mi):
    P = []
    for k in range(n):
        for q, r in ((-0.30, 0.86), (-0.16, 1.0), (0.16, 1.0), (0.30, 0.86)): a = (k + q) / n * tau; P.append((math.cos(a) * R * r, math.sin(a) * R * r))
    grab(B, lambda: loft(B, [[(x, y, z) for x, y in P] for z in (-h / 2, h / 2)], col, mi, sharp=0.5), M); turned(B, [(R * 0.62, h / 2), (R * 0.58, h / 2 + 0.05), (R * 0.36, h * 0.5 + 0.05), (R * 0.32, h * 0.95), (0.001, h)], 10, mul(col, 0.8), mi, M)

@model
def lib_handcar_ms3():   # x -18.40 .. 17.00, y -8.70 .. 8.70 (the old one's axles stuck out to -15 by mistake), z -0.63 .. 22.65 (deck top 9.8; rails at y +-7.7)
    B = Builder(); wd, mt, ru, cl = mats(B, "wood", "metal", "rusty", "cloth"); rnd = random.Random(SEEDMS + 4); FRM, WHL = hx("#7C3F2E"), hx("#4C5258"); R = 3.6; dz = 8.2; K[0] = 0.55
    for s in (-1, 1):                                                                                                                  # channel side sills, axle guards with their springs
        rbeam(B, (0, s * 6.4, dz - 0.9), (33.2, 1.0, 1.7), 0.18, FRM, ru, "x", 0.2, 0.05); rbeam(B, (0, s * 6.95, dz - 0.25), (33.2, 0.5, 0.3), 0.06, mul(FRM, 1.15), ru, "x", 0.05, 0.03, 0); rbeam(B, (0, s * 6.95, dz - 1.6), (33.2, 0.5, 0.3), 0.06, mul(FRM, 1.15), ru, "x", 0.05, 0.03, 0)
        for x in (-11, 11):
            prism(B, [(x - 2.7, dz - 1.7), (x + 2.7, dz - 1.7), (x + 1.5, 2.3), (x + 1.0, 1.9), (x - 1.0, 1.9), (x - 1.5, 2.3)], s * 6.1 - 0.25, s * 6.1 + 0.25, 0.08, FRM, ru); knob(B, (x, s * 6.3, R), (0, s, 0), 0.95, 0.35, STEEL, mt, 10)
        for x in (-15.6, -5.4, 0.2, 5.8, 15.6): bolt(B, (x, s * 7.2, dz - 0.9), (0, s, 0), 0.3, STEEL, mt)
    for x in (-15.8, -5.5, 5.5, 15.8): rbeam(B, (x, 0, dz - 0.95), (1.1, 12.4, 1.3), 0.15, FRM, ru, "y", 0.1)
    for x in (-11, 11):
        rod(B, (x, -7.2, R), (x, 7.2, R), 0.62, 10, STEEL, mt)
        for s in (-1, 1): spoked(B, T(x, s * 7.75, R) @ Rx(s * pi / 2), R, WHL, mt)
    n = 12; w = 34.0 / n                                                                                                               # the deck: boards of their own length and tone, nailed
    for k in range(n):
        x = -17 + (k + 0.5) * w; e = rnd.uniform(-0.25, 0.2); rbeam(B, (x, rnd.uniform(-0.1, 0.1), dz + 0.6 + rnd.uniform(-0.05, 0.05)), (w - 0.14, 16.6 + e, 1.0), 0.14, mul((OAK, OAKL, hx("#B98850"), OAKD)[(k * 7) % 4 if k % 5 else 0], rnd.uniform(0.86, 1.05)), wd, "y", 0.1, 0.05, 0)
    for s in (-1, 1):
        rbeam(B, (0, s * 7.75, dz + 1.45), (33.6, 0.75, 0.75), 0.15, OAKD, wd, "x", 0.12, 0.05)
        for x in (-14, -7, 0, 7, 14): rbeam(B, (x, s * 7.75, dz + 1.45), (0.7, 0.95, 0.95), 0.1, IRON, mt, "x", 0.05, 0.03, 0)
    top = 19.2                                                                                                                         # the pump stand: two cast frames, curved in, on a bed plate
    rbeam(B, (0, 0, dz + 1.35), (11.4, 7.0, 0.6), 0.2, GRAPH, mt, "x", 0.15)
    for s in (-1, 1):
        out = [(-5.2, dz + 1.6), (-4.0, dz + 1.6), (-2.6, dz + 5.0), (-1.4, dz + 8.4), (-0.6, dz + 9.4), (0.6, dz + 9.4), (1.4, dz + 8.4), (2.6, dz + 5.0), (4.0, dz + 1.6), (5.2, dz + 1.6), (3.7, dz + 5.6), (2.1, dz + 9.6), (1.25, top + 1.2), (0, top + 1.55), (-1.25, top + 1.2), (-2.1, dz + 9.6), (-3.7, dz + 5.6)]
        y0 = s * 2.55
        for a, b in ((0, 8),):                                                                                                          # (a hollow arch cut as strips: outer edge to inner edge)
            I = [(-4.0, dz + 1.6), (-2.6, dz + 5.0), (-1.4, dz + 8.0), (-0.75, dz + 9.3), (0.75, dz + 9.3), (1.4, dz + 8.0), (2.6, dz + 5.0), (4.0, dz + 1.6)]; O = [(-5.3, dz + 1.6), (-3.8, dz + 5.4), (-2.3, dz + 9.4), (-1.3, top + 1.2), (1.3, top + 1.2), (2.3, dz + 9.4), (3.8, dz + 5.4), (5.3, dz + 1.6)]
            loft(B, [[(p[0], y0 - 0.5, p[1]), (q[0], y0 - 0.5, q[1]), (q[0], y0 + 0.5, q[1]), (p[0], y0 + 0.5, p[1])] for p, q in zip(I, O)], GRAPH, mt, sharp=0.7)
        rbeam(B, (0, y0, dz + 4.4), (6.6, 0.6, 0.8), 0.15, GRAPH, mt); knob(B, (0, y0 + s * 0.4, top), (0, s, 0), 1.0, 0.45, BRASS, mt, 12)
        for x in (-4.7, 4.7): bolt(B, (x, y0, dz + 1.65), (0, 0, 1), 0.38, STEEL, mt)
    rod(B, (0, -2.6, top), (0, 2.6, top), 0.6, 10, CHROME, mt)
    tl = math.radians(9); ax, az = math.cos(tl), math.sin(tl); BM = T(0, 0, top) @ Ry(-tl)                                               # the walking beam: tapered timber, iron straps, T handles worn pale
    def beam_():
        loft(B, [[(x, y, z) for y, z in tube(a, b, 0.25, 2)] for x, a, b in ((-15.4, 0.6, 0.62), (-14.8, 0.7, 0.72), (-7, 0.85, 0.95), (0, 0.95, 1.45), (7, 0.85, 0.95), (14.8, 0.7, 0.72), (15.4, 0.6, 0.62))], OAK, wd, s=0.05)
        for x, h in ((-13.6, 0.80), (-5.4, 1.12), (0, 1.52), (5.4, 1.12), (13.6, 0.80)): rbeam(B, (x, 0, 0), (0.9 if x else 2.4, 2.02 if x else 2.2, h * 2 + 0.12), 0.2, IRON, mt, "x", 0.08)
        for x in (-14.6, 14.6):
            turned(B, [(0.001, -5.9), (0.5, -5.85), (0.62, -5.4), (0.5, -4.8), (0.55, -3.2), (0.5, -1.0), (0.5, 1.0), (0.55, 3.2), (0.5, 4.8), (0.62, 5.4), (0.5, 5.85), (0.001, 5.9)], 9, lambda i, k: OAKL if k in (3, 7) else OAK, wd, T(x, 0, 0.75) @ Rx(pi / 2))
            for y in (-1.0, 1.0): knob(B, (x, y - 0.2 * (y > 0) , 0.75), (0, 1, 0), 0.72, 0.3, IRON, mt, 9)
    grab(B, beam_, BM)
    p0, p1 = BM @ Vector((5.6, 0, -0.9)), Vector((9.7, 0, R + 1.5)); rod(B, p0, p1, 0.36, 8, CHROME, mt); knob(B, (p0.x, -0.65, p0.z), (0, 1, 0), 0.75, 1.3, IRON, mt, 9)      # the drive rod, crank and gear pair under the deck
    gear(B, T(11, 0.9, R) @ Rx(pi / 2), 2.3, 14, 0.8, STEEL, mt); gear(B, T(8.0, 0.9, R + 1.9) @ Rx(pi / 2), 1.35, 9, 0.8, RUSTC, mt); rbeam(B, (9.6, -0.2, R + 1.3), (3.2, 0.5, 0.9), 0.2, STEEL, mt, "x", 0.1)
    swept(B, [(-14.6, 5.4, dz + 1.1), (-15.2, 5.4, dz + 3.6), (-17.0, 5.4, dz + 7.4), (-17.6, 5.4, dz + 9.4)], 0.32, REDP, mt, 7, 2); turned(B, [(0.42, 0), (0.55, 0.5), (0.45, 1.5), (0.55, 1.75), (0.001, 1.95)], 9, OAKL, wd, fr((-17.5, 5.4, dz + 8.9), (-0.3, 0, 1)))
    prism(B, [(-17.0, dz + 1.1), (-12.8, dz + 1.1), (-13.2, dz + 2.4), (-14.6, dz + 3.0), (-16.4, dz + 2.6)], 5.7, 6.1, 0.08, IRON, mt)
    RB = hx("#3F6E78"); stack(B, [(3.0, 1.55, 0.25, dz + 1.05), (3.1, 1.62, 0.3, dz + 1.25), (3.1, 1.62, 0.3, dz + 3.4)], RB, mt, 2, off=(-10.6, -5.2)); stack(B, [(3.25, 1.78, 0.3, dz + 3.35), (3.25, 1.78, 0.3, dz + 3.7), (3.05, 1.2, 0.3, dz + 4.2), (2.9, 1.0, 0.25, dz + 4.25)], mul(RB, 1.15), mt, 2, off=(-10.6, -5.2))
    for x in (-12.2, -9.0): rbeam(B, (x, -6.95, dz + 3.2), (0.6, 0.2, 1.0), 0.08, BRASS, mt, "z", 0.05)
    handle(B, (-11.7, -5.2, dz + 4.2), (-9.5, -5.2, dz + 4.2), (0, 0, 0.6), 0.16, INK, mt)
    rope(B, [(math.cos(k / 9 * tau) * (1.9 - 0.02 * k) - 5.6, math.sin(k / 9 * tau) * (1.9 - 0.02 * k) + 5.3, dz + 1.35 + k * 0.055) for k in range(28)], 0.3, cl, sub=1)
    X, Y = 15.0, -5.8                                                                                                                  # the lamp: a round brass bull's-eye on a bent bracket
    swept(B, [(X, Y, dz + 1.0), (X, Y, dz + 3.4), (X + 0.3, Y, dz + 4.8)], 0.3, IRON, mt, 7, 2); turned(B, [(0.9, 0), (1.25, 0.15), (1.25, 2.6), (1.0, 2.9), (0.5, 3.3), (0.6, 3.6), (0.001, 3.7)], 12, BRASS, mt, T(X + 0.3, Y, dz + 4.7))
    turned(B, [(1.05, 0), (1.05, 0.9), (0.85, 1.0), (0.80, 0.75)], 12, BRASS, mt, fr((X + 0.7, Y, dz + 6.1), (1, 0, 0))); turned(B, [(0.82, 0), (0.6, 0.3), (0.001, 0.4)], 12, hx("#FFE9A6"), mt, fr((X + 1.45, Y, dz + 6.1), (1, 0, 0)))
    B.finish("lib_handcar_ms3", ao=0.34, top=0.26, bounce=0.04)


# ==== set 2 =============================================================================================================
def pipe(B, pts, rad, col, mi, seg=10, sub=3, caps=(True, True), sq=1.0):
    """a cast or forged part swept along a smooth curve, its radius given at every point; sq < 1 flattens the section"""
    P = [Vector(p) for p in pts]; Q = []
    for i in range(len(P) - 1):
        a, b, c, d = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]
        for k in range(sub): t = k / sub; Q.append((0.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3), rad[i] + (rad[i + 1] - rad[i]) * t))
    Q.append((P[-1], rad[-1])); rows = []; up = None
    for i, (p, r) in enumerate(Q):
        d = (Q[min(i + 1, len(Q) - 1)][0] - Q[max(i - 1, 0)][0]).normalized()
        if up is None: up = d.orthogonal().normalized()
        up = (up - d * up.dot(d)).normalized(); w = d.cross(up); rows.append([p + (up * math.cos(k / seg * tau) * sq + w * math.sin(k / seg * tau)) * r for k in range(seg)])
    return loft(B, rows, col, mi, caps, sharp=1.0)
def flange(B, c, d, r, col, mi, n=6, h=0.45):
    turned(B, [(r, 0), (r, h), (r * 0.9, h + 0.08), (r * 0.55, h + 0.08)], 14, col, mi, fr(c, d)); F = fr(c, d)
    for k in range(n): q = F @ Vector((math.cos(k / n * tau) * r * 0.78, math.sin(k / n * tau) * r * 0.78, h + 0.06)); bolt(B, q, d, r * 0.11, STEEL, mi)
def handwheel(B, M, R, col, mi, n=5, hub=BRASS):
    """a valve wheel, axis z of M: a finger-grip rim, S-curved spokes, a hub with its nut"""
    rows = []; N = 22
    for i in range(N): a = i / N * tau; q = R * (1 + 0.03 * math.cos(a * 10)); rows.append([(math.cos(a) * (q + math.cos(t) * 0.44), math.sin(a) * (q + math.cos(t) * 0.44), math.sin(t) * 0.40) for t in [j / 6 * tau for j in range(6)]])
    def f():
        V = [[B.bm.verts.new(p) for p in r] for r in rows]; paint(B, [B.bm.faces.new([V[i][j], V[(i + 1) % N][j], V[(i + 1) % N][(j + 1) % 6], V[i][(j + 1) % 6]]) for i in range(N) for j in range(6)], col, mi, 0.05, 1.5)
        for k in range(n): a = k / n * tau; pipe(B, [pol(a, 0.8, 0), pol(a + 0.10, R * 0.5, -0.12), pol(a, R - 0.2, 0)], [0.36, 0.25, 0.3], mul(col, 0.92), mi, 6, 2)
        turned(B, [(1.1, -0.6), (1.15, 0.3), (0.95, 0.6), (0.6, 0.65), (0.6, 1.0), (0.001, 1.1)], 12, hub, mi, ID)
    grab(B, f, M)

@model
def lib_first_pump_ms3():   # x -16.00 .. 15.50, y -13.10 .. 18.70, z 0 .. 28.31 (stands behind Phenac's first pump: spout to -Y, lever to +Y, the valve wheel at +X)
    B = Builder(); mt, st, ru, wd, dc = mats(B, "metal", "stone", "rusty", "wood", "decal"); K[0] = 0.6; CI, CK, SL, SM, SD = hx("#5A666E"), hx("#434C54"), hx("#D9CDB4"), hx("#C4B596"), hx("#A99A80"); C = (0, 1)
    for k, (x, w) in enumerate(((-8.1, 7.7), (0.1, 8.4), (8.2, 7.4))):                                                                 # two courses of dressed blocks, the joints staggered, a cap slab, a worn step
        dressed(B, (x, -5.0), w - 0.15, 9.8, 0, 3.15, (SM, SL, SD)[k], st, 21 + k, 0.35, 0.5, 0.05); dressed(B, (x * 0.98, 5.0), w - 0.15, 9.8, 0, 3.15, (SL, SD, SM)[k], st, 31 + k, 0.35, 0.5, 0.05)
    for k, (x, w) in enumerate(((-5.0, 9.8), (5.1, 9.7))): dressed(B, (x, 0), w - 0.1, 15.8, 3.1, 6.2, (SL, SM)[k], st, 41 + k, 0.3, 0.35, 0.05)
    dressed(B, (0, 0), 19.0, 15.0, 6.15, 7.15, mul(SL, 1.05), st, 47, 0.35, 0.3, 0.05); dressed(B, (0, -11.45), 12.2, 3.3, 0, 1.4, SD, st, 49, 0.4, 0.5, 0.05)
    flange(B, (0, 1, 7.1), (0, 0, 1), 4.6, CK, mt, 8, 0.7)                                                                              # the cast column: fluted, two banded rings, the air chamber over it
    prof = [(4.0, 7.8), (3.5, 8.2), (3.0, 9.0), (2.75, 10.2), (2.75, 11.0), (3.3, 11.2), (3.45, 11.6), (3.3, 12.0), (2.7, 12.2), (2.55, 14.5), (2.55, 16.9), (3.2, 17.2), (3.4, 17.6), (3.2, 18.0), (2.65, 18.2), (2.7, 20.3), (3.5, 20.9), (3.75, 21.3), (3.75, 21.8), (3.45, 22.1), (3.4, 23.4), (3.0, 24.7), (2.1, 25.7), (1.0, 26.2), (0.7, 26.5), (0.95, 26.9), (1.0, 27.3), (0.55, 27.7), (0.25, 28.2), (0.001, 28.3)]
    v0 = set(B.bm.verts); lathe(B, prof, 24, lambda i, k: BRASS if k >= 24 else CK if k in (4, 5, 6, 7, 10, 11, 12, 13, 15, 16, 17, 18) else mul(CI, 1.12 if i % 2 else 0.9) if k in (8, 9) else CI, ru, c=(0, 1, 0), uvu=1, uvv=0.04)
    for v in B.bm.verts:
        if v not in v0 and (12.1 < v.co.z < 17.0): a = math.atan2(v.co.y - 1, v.co.x); q = 1 + 0.07 * math.cos(a * 12); v.co.x *= q; v.co.y = 1 + (v.co.y - 1) * q
    pipe(B, [(0, -1.0, 16.6), (0, -3.6, 16.9), (0, -6.2, 16.0), (0, -7.6, 13.9), (0, -7.8, 11.9)], [1.75, 1.45, 1.3, 1.25, 1.2], CI, mt, 12, 3); turned(B, [(1.2, 0.3), (1.6, 0.1), (1.7, -0.5), (1.45, -0.7), (1.15, -0.6), (1.1, 0.0)], 14, CK, mt, T(0, -7.8, 12.0)); turned(B, [(1.9, 0), (1.9, 0.5), (1.6, 0.6)], 14, CK, mt, fr((0, -1.7, 16.7), (0, -1, 0.05)))
    rod(B, (0, -7.8, 11.3), (0, -7.8, 10.2), 0.13, 5, hx("#A8E0EC"), mt, caps=True); disc(B, (0, -7.8, 7.2), (0, 0, 1), (0, 1, 0), 1.0, 1, mt, 9, 0.06, hx("#5C98AC"))                                                              # one drop, a wet spot
    for x in (-1.15, 1.15): prism(B, [(x - 0.3, 17.6), (x + 0.3, 17.6), (x + 0.3, 21.0), (x - 0.3, 21.0)], 3.0, 5.4, 0.12, CK, mt)        # the fork, the forged lever with its wooden grip, the piston rod
    rod(B, (-1.7, 4.4, 20.2), (1.7, 4.4, 20.2), 0.42, 9, BRASS, mt, caps=True)
    pipe(B, [(0, 0.4, 19.0), (0, 2.6, 19.4), (0, 4.4, 20.2), (0, 8.4, 22.5), (0, 12.8, 23.6), (0, 16.4, 23.9)], [0.55, 0.7, 0.95, 0.62, 0.5, 0.5], CI, mt, 8, 3, sq=0.7)
    turned(B, [(0.001, -2.0), (0.6, -1.95), (0.85, -1.4), (0.72, 0), (0.85, 1.4), (0.6, 1.95), (0.001, 2.0)], 12, hx("#8E5A34"), wd, T(0, 17.7, 23.95) @ Ry(pi / 2)); ball(B, (0, 0.2, 18.8), 0.8, CK, mt, 8)
    dressed(B, (12.4, 2), 3.7, 3.7, 0, 5.4, SM, st, 53, 0.35, 0.4, 0.05); turned(B, [(1.75, 5.3), (1.75, 5.7), (1.2, 6.2), (0.95, 7.4), (0.95, 11.6), (1.3, 12.0), (1.5, 13.0), (1.3, 14.4), (0.7, 14.9), (0.001, 15.0)], 12, CK, mt, T(12.0, 2, 0))   # the valve and its wheel
    rod(B, (12.6, 2, 13.4), (14.3, 2, 13.4), 0.62, 9, CHROME, mt); handwheel(B, T(14.35, 2, 13.4) @ Ry(pi / 2), 4.85, hx("#B23A2C"), mt)
    pipe(B, [(-2.4, 3.6, 9.6), (-3.6, 4.2, 9.4), (-4.4, 4.5, 8.2), (-4.4, 4.5, 7.2)], [0.95] * 4, CK, mt, 10, 3); pipe(B, [(-10.4, 4.2, 4.6), (-12.2, 4.2, 4.6), (-13.8, 4.2, 4.2), (-14.6, 4.2, 2.8), (-14.6, 4.2, -0.1)], [0.95] * 5, CK, mt, 10, 3)      # the pipes: into the slab, out of the plinth, into the ground
    for c, d in (((-4.4, 4.5, 7.1), (0, 0, 1)), ((-10.2, 4.2, 4.6), (-1, 0, 0)), ((-14.6, 4.2, 0), (0, 0, 1))): flange(B, c, d, 1.42, CI, mt, 5, 0.4)
    for z, r0, r1, c in ((0, 1.35, 1.75, hx("#9A6A3C")),):                                                                              # a stave pail under the spout's side, its bail and hoops
        turned(B, [(0.001, 0.25), (1.35, 0.25), (1.4, 0), (1.5, 0.1), (1.86, 2.6), (1.62, 2.62), (1.4, 0.5), (0.001, 0.5)], 14, lambda i, k: mul(c, 0.78 + 0.3 * ((i * 5) % 4) / 4) if k < 6 else hx("#5C98AC"), wd, T(6.4, -4.7, 7.1))
        for q, rr in ((0.5, 1.60), (1.9, 1.82)): torus(B, (6.4, -4.7, 7.1 + q), rr, 0.12, 14, 4, IRON, mt)
        swept(B, [(4.65, -4.7, 9.4), (4.7, -5.8, 8.8), (6.4, -6.6, 8.3), (8.1, -5.8, 8.8), (8.15, -4.7, 9.4)], 0.12, STEEL, mt, 5, 3)
    panel(B, (0, -8.0, 4.65), (1, 0, 0), (0, 0, 1), 6.4, 2.6, 0.5, 0.3, hx("#B08A44"), mt, n=2); panel(B, (0, -8.28, 4.65), (1, 0, 0), (0, 0, 1), 5.6, 1.9, 0.35, 0.10, hx("#D0AC60"), mt)      # the maker's plate: blank, as before
    for x in (-2.7, 2.7): bolt(B, (x, -8.3, 4.65), (0, -1, 0), 0.22, mul(BRASS, 0.7), mt)
    B.finish("lib_first_pump_ms3", ao=0.30, top=0.28, bounce=0.04)

def pokeball(B, c, r, mt):
    """red over white, the dark belt, the button to the front (-Y)"""
    P = [(0.001 if k in (0, 9) else math.cos(a) * r, math.sin(a) * r) for k, a in enumerate((-pi / 2, -1.1, -0.6, -0.12, -0.12, 0.12, 0.12, 0.55, 1.05, pi / 2))]; P[4] = (r * 0.95, P[4][1]); P[5] = (r * 0.95, P[5][1])
    turned(B, P, 14, lambda i, k: hx("#F2F0EA") if k < 3 else INK if k in (3, 4, 5) else hx("#DC3A2E"), mt, T(*c) @ Rx(-0.25)); d = Vector((0, -1, 0.25)).normalized()
    turned(B, [(r * 0.34, 0), (r * 0.34, 0.12), (r * 0.24, 0.13), (r * 0.22, 0.24), (0.001, 0.28)], 9, lambda i, k: INK if k < 2 else hx("#F6F4EE"), mt, fr(Vector(c) + d * r * 0.92, d))

@model
def lib_fame_healer_ms3():   # x +-17.88, y -9.00 .. 11.00, z 0 .. 39.40 (the tray at z 18.6, six balls lying in it; faces -Y)
    B = Builder(); mt, st, dc = mats(B, "metal", "stone", "decal"); MB, GO, WT, SL, TE = hx("#E6DECE"), hx("#D9AE52"), hx("#F1EFE8"), hx("#3E4C5A"), hx("#58E0D4"); K[0] = 0.62
    stack(B, [(15.7, 9.7, 1.6, 0), (16.0, 10.0, 1.8, 0.35), (16.0, 10.0, 1.8, 1.7), (15.4, 9.4, 1.8, 2.2), (15.2, 9.2, 1.8, 3.4), (14.9, 8.9, 1.8, 3.8)], MB, st, 4, 0.05, off=(0, 1)); stack(B, [(14.8, 8.8, 1.8, 3.7), (15.05, 9.05, 1.8, 3.95), (15.05, 9.05, 1.8, 4.6), (14.6, 8.6, 1.8, 4.9)], GO, mt, 4, off=(0, 1))
    stack(B, [(13.7, 7.7, 2.2, 4.8), (14.2, 8.2, 2.4, 6.6), (14.3, 8.3, 2.4, 12.0), (14.0, 8.0, 2.4, 16.2), (14.6, 8.6, 2.4, 16.9), (14.7, 8.7, 2.4, 17.7), (14.2, 8.2, 2.4, 18.1)], lambda c, n: mul(WT, 0.86) if 16.2 < c.z < 17.7 else WT, mt, 4, 0.04, off=(0, 1)); ring(B, loop_pts(14.72, 8.72, 2.4, 17.3, 4), 0.26, GO, mt, 5) if 0 else None
    grab(B, lambda: ring(B, loop_pts(14.72, 8.72, 2.4, 0, 4), 0.28, GO, mt, 5), T(0, 1, 17.3)); grab(B, lambda: ring(B, loop_pts(13.9, 7.9, 2.3, 0, 4), 0.24, GO, mt, 5), T(0, 1, 5.5))
    panel(B, (0, -7.2, 11.3), (1, 0, 0), (0, 0, 1), 23, 8.0, 2.4, 0.5, SL, mt, n=4, bev=0.3); panel(B, (0, -7.66, 11.3), (1, 0, 0), (0, 0, 1), 18.4, 3.2, 1.55, 0.34, GO, mt, glass=mt, fw=0.35, gcol=TE, n=4)                            # the slate front: a lit window between two gilt sun badges
    for x in (-6, -3, 0, 3, 6): rbeam(B, (x, -7.75, 11.3), (0.22, 0.2, 2.6), 0.05, hx("#BFFBF2"), mt, "z")
    for s in (-1, 1): turned(B, [(0.8, 0), (0.8, 0.2), (0.5, 0.3), (0.42, 0.18), (0.001, 0.4)], 12, lambda i, k: TE if k > 2 else GO, mt, fr((s * 10.2, -7.66, 11.3), (0, -1, 0)))
    for x in (-8, -4.8, -1.6, 1.6, 4.8, 8): turned(B, [(0.42, 0), (0.42, 0.18), (0.001, 0.3)], 8, (GREENL, GREENL, AMBER, GREENL, TE, GREENL)[int((x + 8) / 3.2 + 0.1)], mt, fr((x, -7.66, 8.6), (0, -1, 0)))
    stack(B, [(12.2, 5.7, 1.4, 18.0), (12.3, 5.8, 1.4, 18.5), (11.7, 5.2, 1.3, 18.65), (11.5, 5.0, 1.3, 18.45)], SL, mt, 3)                       # the tray, six cradles, six balls
    for r in range(2):
        for c in range(3):
            x, y = -7.6 + c * 7.6, -2.6 + r * 5.2; turned(B, [(2.9, 18.4), (2.95, 18.8), (2.6, 19.2), (2.2, 19.15), (1.9, 18.8)], 16, lambda i, k: GO if k == 1 else hx("#2A343E") if k < 3 else TE, mt, T(x, y, 0)); pokeball(B, (x, y, 20.5), 2.2, mt)
    stack(B, [(14.0, 1.5, 0.7, 17.6), (14.1, 1.6, 0.7, 18.2), (14.1, 1.6, 0.7, 35.4), (13.6, 1.5, 0.7, 37.2), (12.6, 1.3, 0.7, 37.7)], SL, mt, 3, 0.04, off=(0, 8.9))                              # the board behind: a wide screen in a gilt frame, two side fields of lamps
    panel(B, (0, 7.35, 27.6), (1, 0, 0), (0, 0, 1), 17.0, 11.4, 1.1, 0.75, GO, mt, glass=mt, fw=0.55, gcol=hx("#0C3840"), n=3); decal(B, (0, 7.22, 27.6), (1, 0, 0), (0, 0, 1), 15.4, 9.8, 6, dc)
    for s in (-1, 1): panel(B, (s * 11.2, 7.35, 27.6), (1, 0, 0), (0, 0, 1), 3.7, 11.4, 0.5, 0.45, mul(SL, 1.5), mt); decal(B, (s * 11.2, 6.88, 27.6), (1, 0, 0), (0, 0, 1), 3.0, 10.6, 3, dc, crop=(0, 0, 0.36, 1))
    stack(B, [(14.4, 1.9, 0.8, 37.2), (15.0, 2.1, 0.9, 37.7), (15.0, 2.1, 0.9, 38.3), (14.2, 1.8, 0.8, 38.9), (12.8, 1.3, 0.6, 39.4)], MB, st, 3, 0.05, off=(0, 8.8))
    N = 16; rows = []                                                                                                                  # one smooth bronze arch over the tray, a keystone, lamps along it
    for k in range(N + 1):
        a = pi * k / N; c = Vector((math.cos(a) * 14.1, 0.5, 18.2 + math.sin(a) * 12.2)); o = Vector((math.cos(a) / 14.1, 0, math.sin(a) / 12.2)).normalized(); rows.append([c + o * u + Vector((0, v, 0)) for u, v in tube(0.85, 1.15, 0.35, 1)])
    loft(B, rows, hx("#B8843C"), mt, sharp=0.6)
    for k in range(1, 12):
        a = pi * k / 12; o = Vector((math.cos(a) / 14.1, 0, math.sin(a) / 12.2)).normalized(); c = Vector((math.cos(a) * 14.1, -0.62, 18.2 + math.sin(a) * 12.2)); turned(B, [(0.55, 0), (0.5, 0.25), (0.001, 0.42)], 8, TE if k % 2 else hx("#FFE9A6"), mt, fr(c, (0, -1, 0)))
    for s in (-1, 1): stack(B, [(1.3, 1.6, 0.4, 17.9), (1.4, 1.7, 0.4, 18.1), (1.2, 1.5, 0.4, 19.3)], GO, mt, 2, off=(s * 14.1, 0.5))
    for s in (-1, 1):                                                                                                                  # the two glass columns: a glowing coil winding up inside, bronze collars
        X = s * 15.5; turned(B, [(2.38, 4.6), (2.38, 5.3), (2.0, 5.9), (1.7, 6.3), (1.45, 6.3)], 14, hx("#8E6430"), mt, T(X, 1, 0)); turned(B, [(1.4, 6.2), (1.45, 8), (1.45, 16.0), (1.4, 17.8)], 14, lambda i, k: hx("#A9E6E4") if i % 3 else hx("#D6FAF6"), mt, T(X, 1, 0))
        swept(B, [(X + math.cos(k * 0.9) * 1.62, 1 + math.sin(k * 0.9) * 1.62, 6.6 + k * 0.37) for k in range(30)], 0.24, TE, mt, 5, 1)
        turned(B, [(1.5, 17.5), (2.2, 17.8), (2.38, 18.3), (2.0, 19.0), (1.0, 19.5), (0.5, 20.0), (0.6, 20.5), (0.001, 20.9)], 14, GO, mt, T(X, 1, 0))
    B.finish("lib_fame_healer_ms3", ao=0.24, top=0.20, bounce=0.05)

def baulk(B, a, b, w0, w1, col, wd, seed, h=None):
    """an axe-squared timber from a to b, tapering, its edges wandering a little"""
    a, b = Vector(a), Vector(b); L = (b - a).length; F = fr(a, b - a); rows = []
    for k in range(6):
        t = k / 5; w = (w0 + (w1 - w0) * t) / 2; ch = 0.0 if 0 < k < 5 else 0.14
        rows.append([F @ Vector((x * (1 + 0.05 * noise.noise(Vector((t * 5, j, seed)))), y * (h or 1) * (1 + 0.05 * noise.noise(Vector((t * 5, seed, j)))), L * t)) for j, (x, y) in enumerate(tube(w - ch, w - ch, w * 0.3, 1))])
    fs = loft(B, rows, lambda c, n: mul(col, 0.94 + 0.12 * noise.noise(c * 0.3 + Vector((seed, 0, 0)))), wd, s=0.055, sharp=0.7); return fs

@model
def lib_j1_winch_ms3():   # x +-16.78, y -8.20 .. 12.08, z -0.16 .. 35.60 (the cut block hangs at the middle, z 13 - 18)
    B = Builder(); wd, mt, st, cl = mats(B, "wood", "metal", "stone", "cloth"); rnd = random.Random(SEEDMS + 8); TB, TD = hx("#A87C4E"), hx("#7C5736"); SN = hx("#E3CBA0"); K[0] = 0.75
    for s in (-1, 1):                                                                                                                  # two A-frames in iron shoes, a tie, a pin through the head
        for q in (-1, 1): x0, y0 = s * 12 + q * 4.0, q * 5.0; baulk(B, (x0, y0, 0.1), (s * 12 + q * 0.6, q * 0.9, 33.6), 2.1, 1.6, TB if q > 0 else mul(TB, 0.9), wd, s * 3 + q); dressed(B, (x0 + q * 0.1, y0), 1.95, 2.3, -0.16, 0.9, IRON, mt, int(s * 5 + q + 60), 0.3, 0.2)
        baulk(B, (s * 12 - 3.1, -3.7, 10.2), (s * 12 + 3.1, 3.7, 10.2), 1.1, 1.1, TD, wd, s + 9); baulk(B, (s * 12 - 1.7, -2.0, 22.5), (s * 12 + 1.7, 2.0, 22.5), 0.95, 0.95, TD, wd, s + 12)
        for z, r in ((10.2, 2.9), (22.5, 1.65)):
            for q in (-1, 1): bolt(B, (s * 12 + q * r * 0.93 , q * r * 1.13 - 0.95, z), (0, -1, 0), 0.42, IRON, mt)
        baulk(B, (s * 11.4, 0.0, 26.0), (s * 6.0, 0.0, 33.4), 1.15, 1.15, TD, wd, s + 20); rbeam(B, (s * 12, 0, 33.2), (1.5, 3.9, 1.6), 0.25, IRON, mt, "x", 0.1)
    baulk(B, (-14.0, 0, 34.45), (14.0, 0, 34.45), 2.25, 2.25, TB, wd, 30)
    for x in (-13.2, -3.6, 3.6, 13.2): rbeam(B, (x, 0, 34.45), (0.8, 2.4, 2.3), 0.35, IRON, mt, "x", 0.08)
    for s in (-1, 1): prism(B, [(-1.0, 33.6), (1.0, 33.6), (0.7, 31.0), (0, 30.4), (-0.7, 31.0)], s * 0.75 - 0.14, s * 0.75 + 0.14, 0.05, IRON, mt)              # the pulley under the beam
    turned(B, [(1.25, -0.45), (1.45, -0.42), (1.05, 0), (1.45, 0.42), (1.25, 0.45), (0.3, 0.45)], 16, STEEL, mt, T(0, 0, 31.8) @ Rx(pi / 2)); turned(B, [(0.3, -0.45), (1.25, -0.45)], 16, STEEL, mt, T(0, 0, 31.8) @ Rx(pi / 2)); rod(B, (0, -1.1, 31.8), (0, 1.1, 31.8), 0.32, 8, CHROME, mt, caps=True)
    for x in (-8.3, 7.0):                                                                                                              # the winch: a drum in two timber cheeks, a gear and a pinion, a crank each side of reach
        prism(B, [(x - 0.6, 0), (x + 0.6, 0), (x + 0.6, 8.6), (x - 0.6, 8.6)], -7.4, -4.6, 0.16, TD, wd); rbeam(B, (x, -6, 0.5), (1.5, 4.0, 1.0), 0.2, TB, wd, "y", 0.12, 0.05); turned(B, [(1.05, 0), (1.05, 0.25), (0.6, 0.35)], 10, IRON, mt, fr((x + math.copysign(0.6, x), -6, 7.3), (x, 0, 0)))
    baulk(B, (-8.3, -7.0, 1.4), (7.0, -7.0, 1.4), 0.9, 0.9, TD, wd, 41); rod(B, (-9.6, -6, 7.3), (9.3, -6, 7.3), 0.42, 8, STEEL, mt, caps=True)
    turned(B, [(2.15, -7.0), (2.2, -6.6), (1.55, -6.5), (1.5, 0), (1.55, 4.6), (2.2, 4.7), (2.15, 5.1), (0.4, 5.1)], 14, lambda i, k: mul(TB, 0.85 + 0.2 * (i % 2)), wd, T(0, -6, 7.3) @ Ry(pi / 2))
    gear(B, T(5.9, -6, 7.3) @ Ry(pi / 2), 2.3, 16, 0.7, IRON, mt); prism(B, [(5.6, 9.4), (6.2, 9.4), (6.2, 10.6), (5.6, 10.6)], -7.4, -5.4, 0.08, IRON, mt)
    swept(B, [(8.0, -6, 7.3), (9.2, -6, 7.35), (9.4, -6.1, 9.4), (9.5, -6.1, 10.8), (11.8, -6.1, 10.9)], 0.3, IRON, mt, 7, 2); turned(B, [(0.5, 0), (0.62, 0.9), (0.5, 1.9), (0.001, 2.0)], 9, OAKL, wd, fr((9.9, -6.1, 10.88), (1, 0, 0.04)))
    H = [(-4.4 + k / 10 * 0.62, -6 + math.cos(-k / 10 * tau) * 1.82, 7.3 + math.sin(-k / 10 * tau) * 1.82) for k in range(62)]; H = H + [Vector(H[-1]) + Vector((0, 0.5, 1.3))]
    rope(B, H, 0.27, cl, seg=5, sub=1)                                                                                                 # rope: wound on the drum, up over the pulley, down to the hook
    rope(B, [Vector(H[-1]), (-0.35, -3.6, 18.0), (0, -1.6, 28.0), (0, -1.2, 31.6), (0, -0.5, 32.9), (0, 0.6, 32.8), (0, 1.1, 31.6), (0, 0.4, 27.0), (0, 0, 22.0)], 0.27, cl, seg=5, sub=4)
    turned(B, [(0.3, 22.2), (0.62, 21.9), (0.7, 21.4), (0.4, 21.0), (0.001, 20.9)][::-1], 9, IRON, mt, ID); pipe(B, [(0, 0, 21.0), (0.1, 0, 20.3), (0.95, 0, 19.7), (0.75, 0, 18.8), (-0.2, 0, 18.7), (-0.65, 0, 19.3)], [0.3, 0.32, 0.36, 0.38, 0.32, 0.16], IRON, mt, 7, 3)
    dressed(B, (0, 0), 6.4, 4.5, 12.9, 17.6, SN, st, 71, 0.4, 0.6, 0.06, fine=True)                                                         # the block in its chain sling
    for s in (-1, 1): rope(B, [(0.1, 0, 18.9), (s * 1.6, -1.6, 18.2), (s * 2.1, -2.42, 17.4), (s * 2.1, -2.5, 15), (s * 2.1, -2.35, 12.8), (s * 2.1, 0, 12.72), (s * 2.1, 2.35, 12.8), (s * 2.1, 2.5, 15), (s * 2.1, 2.42, 17.4), (s * 1.6, 1.6, 18.2), (0.1, 0, 18.9)], 0.2, cl, hx("#B09468"), seg=4, sub=2)
    for k, (x, y, w, d, h, a) in enumerate(((-8.6, 8.4, 5.4, 3.6, 2.7, 0.3), (1.4, 9.2, 4.6, 3.2, 2.3, -0.2), (7.6, 7.6, 4.2, 3.4, 2.5, 0.7))): dressed(B, (0, 0), w, d, -0.1, h, mul(SN, 1 - 0.06 * k), st, 80 + k, 0.4, 0.8, 0.06, T(x, y, 0) @ Rz(a))
    for k in range(9): rock(B, (rnd.uniform(-11, 11), rnd.uniform(5.2, 11.2), 0.12), (rnd.uniform(0.4, 0.8),) * 2 + (0.4,), mul(SN, rnd.uniform(0.8, 1)), st, k, 1)
    B.finish("lib_j1_winch_ms3", ao=0.28, top=0.28, bounce=0.06)

@model
def lib_i9_points_ms3():   # x -5.18 .. 6.56, y +-3.70, z 0 .. 17.80 (the disc faces -Y)
    B = Builder(); wd, mt, st = mats(B, "wood", "metal", "stone"); RD = hx("#CC3828")
    for y, s in ((-2.6, 3), (2.6, 5)): baulk(B, (-5.1, y, 0.72), (5.1, y, 0.72), 1.5, 1.5, OAKD if y < 0 else mul(OAKD, 1.25), wd, s, 1.42)
    stack(B, [(3.2, 2.9, 0.5, 1.4), (3.2, 2.9, 0.5, 1.75), (2.9, 2.6, 0.5, 1.95)], GRAPH, mt, 2)
    for x in (-2.6, 2.6):
        for y in (-2.25, 2.25): bolt(B, (x, y, 1.85), (0, 0, 1), 0.42, STEEL, mt)
    for s in (-1, 1):                                                                                                                  # two cheeks with the notched quadrant between them
        prism(B, [(-2.1, 1.9), (2.1, 1.9), (1.2, 3.4), (0.85, 4.2), (0, 4.5), (-0.85, 4.2), (-1.2, 3.4)], s * 0.95 - 0.22, s * 0.95 + 0.22, 0.08, GRAPH, mt); knob(B, (0, s * 1.1, 3.2), (0, s, 0), 0.62, 0.3, BRASS, mt, 9)
    N = 20; I, O = [], []
    for k in range(N + 1): a = math.radians(-58 + 116 * k / N); r = 6.4 - (0.38 if k % 4 == 2 else 0); O.append((math.sin(a) * r, 2.0 + math.cos(a) * r * 0.78)); I.append((math.sin(a) * 5.35, 2.0 + math.cos(a) * 5.35 * 0.78))
    for y in (-0.62, 0.62): loft(B, [[(p[0], y - 0.16, p[1]), (q[0], y - 0.16, q[1]), (q[0], y + 0.16, q[1]), (p[0], y + 0.16, p[1])] for p, q in zip(I, O)], STEEL, mt, sharp=0.7)
    for s in (-1, 1): strut(B, (s * 1.7, 0, 2.0), (s * 4.95, 0, 4.7), 0.5, 1.5, 0.1, GRAPH, mt)
    pipe(B, [(-0.35, 0, 2.6), (0.9, 0, 4.7), (3.1, 0, 8.2), (5.2, 0, 11.6), (5.75, 0, 12.6)], [0.62, 0.6, 0.44, 0.4, 0.4], CHROME, mt, 8, 2); turned(B, [(0.42, 0), (0.62, 0.15), (0.56, 0.9), (0.62, 1.7), (0.5, 2.0), (0.001, 2.05)], 10, RD, mt, fr((5.5, 0, 12.1), (0.48, 0, 0.86)))
    swept(B, [(5.0, -0.62, 11.5), (4.5, -0.95, 10.6), (3.4, -0.62, 8.8)], 0.17, STEEL, mt, 5, 2); swept(B, [(3.6, -0.6, 9.0), (2.9, -0.62, 7.9), (2.5, -0.62, 6.9)], 0.13, STEEL, mt, 5, 2); ball(B, (4.95, -0.66, 11.4), 0.26, STEEL, mt)      # the latch and its rod
    pipe(B, [(0, 0, 3.2), (-1.5, 0, 3.9), (-2.8, 0, 3.9)], [0.45, 0.4, 0.36], STEEL, mt, 7, 2); turned(B, [(0.001, -1.45), (0.8, -1.3), (1.4, -0.7), (1.52, 0), (1.4, 0.7), (0.8, 1.3), (0.35, 1.42), (0.35, 1.8), (0.001, 1.85)], 14, GRAPH, mt, fr((-3.6, 0, 3.75), (1, 0, 0.1)))
    turned(B, [(0.75, 0), (0.75, 0.3), (0.45, 0.5), (0.4, 0.8), (0.33, 1.0), (0.31, 13.0), (0.45, 13.1), (0.45, 13.5), (0.001, 13.7)], 9, GRAPH, mt, T(3.6, 2.9, 1.4))                                                         # the target: a dished disc, white bar, a small bull's-eye lamp over the clamp
    turned(B, [(2.2, 0), (2.25, 0.15), (2.12, 0.34), (1.95, 0.24), (0.001, 0.2)], 22, lambda i, k: WHITE if k < 3 else RD, mt, fr((3.6, 2.62, 15.55), (0, -1, 0))); turned(B, [(0.001, 0), (2.2, 0)], 22, mul(RD, 0.6), mt, fr((3.6, 2.62, 15.55), (0, -1, 0)))
    panel(B, (3.6, 2.4, 15.55), (1, 0, 0), (0, 0, 1), 3.4, 0.82, 0.12, 0.12, CREAM, mt); rbeam(B, (3.6, 2.75, 14.0), (1.0, 0.7, 0.6), 0.12, IRON, mt)
    swept(B, [(1.0, 1.3, 2.3), (2.2, 2.4, 2.6), (3.3, 2.9, 3.2)], 0.2, STEEL, mt, 5, 2); rod(B, (-0.4, 1.0, 1.2), (-0.4, 3.6, 1.2), 0.28, 7, STEEL, mt, caps=True); knob(B, (-0.4, 3.2, 1.2), (0, 1, 0), 0.45, 0.45, IRON, mt)
    B.finish("lib_i9_points_ms3", ao=0.28, top=0.24, bounce=0.05)


# ==== set 3 =============================================================================================================
def plank_crate(B, x, y, z, w, d, h, wd, mt, seed, col=PINE, rot=0.0, steel=False):
    """a nailed crate: three boards a side between corner battens, a lid with its own boards and two battens, iron corners"""
    rnd = random.Random(seed)
    def f():
        rbeam(B, (0, 0, h / 2), (w - 0.9, d - 0.9, h - 0.3), 0.2, mul(col, 0.42), wd, "x", 0.05, 0.05, 0)
        n = max(2, round(h / 2.4)); bh = (h - 0.5) / n
        for k in range(n):
            c = mul(col, rnd.uniform(0.82, 1.06)); zz = 0.25 + bh * (k + 0.5)
            for s in (-1, 1): rbeam(B, (0, s * (d / 2 - 0.42), zz), (w - 0.5, 0.45, bh - 0.16), 0.1, c, wd, "x", 0.05, 0.05, 0); rbeam(B, (s * (w / 2 - 0.42), 0, zz), (0.45, d - 0.5, bh - 0.16), 0.1, c, wd, "y", 0.05, 0.05, 0)
        for sx in (-1, 1):
            for sy in (-1, 1): prism(B, [(sx * w / 2, 0), (sx * (w / 2 - 1.15), 0), (sx * (w / 2 - 1.15), h - 0.2), (sx * w / 2, h - 0.2)], sy * (d / 2 - 1.0), sy * (d / 2 + 0.02), 0.1, mul(col, 0.72), wd, 0.05)
        m = max(3, round(w / 3.4)); bw = w / m
        for k in range(m): rbeam(B, (-w / 2 + bw * (k + 0.5), 0, h - 0.05), (bw - 0.14, d + 0.1, 0.5), 0.1, mul(col, rnd.uniform(0.9, 1.12)), wd, "y", 0.05, 0.05, 0)
        for sy in (-1, 1): rbeam(B, (0, sy * d * 0.3, h + 0.32), (w - 0.6, 1.0, 0.36), 0.1, mul(col, 0.75), wd, "x", 0.05, 0.05, 0)
        for s in (-1, 1): strut(B, (-s * (w / 2 - 1.5), s * (d / 2 - 0.12), 0.8), (s * (w / 2 - 1.5), s * (d / 2 - 0.12), h - 0.9), 0.35, 0.95, 0.08, mul(col, 0.76), wd, 0.05, 0.05)
    grab(B, f, T(x, y, z) @ Rz(rot))
def drum_light(B, M, col, mt, ru, dc, seed):
    """the fuel drum for places where many stand: rolled chimes, two hoops, a sunk lid with its bung, a plate"""
    prof = [(3.0, 0.0), (3.26, 0.2), (3.1, 0.5), (3.1, 3.0), (3.34, 3.3), (3.1, 3.6), (3.1, 6.4), (3.34, 6.7), (3.1, 7.0), (3.1, 9.6), (3.26, 9.9), (2.95, 10.0), (2.9, 9.65), (0.001, 9.65)]
    def f():
        lathe(B, prof, 12, lambda i, k: mul(col, 0.94) if k > 10 else mul(col, 1.18) if k in (3, 4, 6, 7) else col, ru, uvu=1, uvv=0.055); turned(B, [(0.7, 9.6), (0.66, 10.1), (0.001, 10.15)], 7, BRASS, mt, T(1.6, 0, 0)); decal(B, (0, -3.16, 5), (1, 0, 0), (0, 0, 1), 1.9, 1.9, 5, dc)
    grab(B, f, M)
def pallet(B, x, y, w, d, wd, seed):
    rnd = random.Random(seed)
    for q in (-1, 0, 1): rbeam(B, (x, y + q * (d / 2 - 0.9), 0.5), (w - 0.3, 1.2, 1.0), 0.12, hx("#6E5238"), wd, "x", 0.05, 0.05, 0)
    n = max(4, round(w / 2.6)); bw = w / n
    n -= 1
    bw = w / n
    for k in range(n): rbeam(B, (x - w / 2 + bw * (k + 0.5), y + rnd.uniform(-0.1, 0.1), 1.28), (bw * 0.76, d, 0.5), 0.1, mul(hx("#A07E54"), rnd.uniform(0.82, 1.08)), wd, "y", 0.05, 0.05, 0)

@model
def lib_cpol2_cargo_26_ms3():   # x +-16.60, y +-12.60, z 0 .. 13.06 (eleven stand in the crawler's hold: kept light)
    """as it was stowed: a barred captive crate, two steel transport cases, four drums"""
    B = Builder(); wd, mt, ru, dc = mats(B, "wood", "metal", "rusty", "decal"); K[0] = 0.7; TQ = hx("#5E8078"); BAR = hx("#5A5650")
    for k, (x, y) in enumerate(((-8.45, 6.4), (8.45, 6.4), (-8.45, -6.4), (8.45, -6.4))): pallet(B, x, y, 16.2, 12.3, wd, 90 + k)
    X, Y, Z0, W, D, H = -8.45, -6.4, 1.55, 14.4, 10.8, 11.3                                                                              # the captive crate: a floor, a riveted frame, round bars, a door with its lock, something's straw
    rbeam(B, (X, Y, Z0 + 0.35), (W, D, 0.7), 0.2, hx("#3E3A36"), mt, "x", 0.1); stack(B, [(W / 2, D / 2, 0.5, Z0 + H - 1.0), (W / 2 + 0.1, D / 2 + 0.1, 0.5, Z0 + H - 0.7), (W / 2, D / 2, 0.5, Z0 + H - 0.1), (W / 2 - 0.8, D / 2 - 0.8, 0.5, Z0 + H + 0.15)], hx("#4A4640"), ru, 2, off=(X, Y))
    for sx in (-1, 1):
        for sy in (-1, 1): rbeam(B, (X + sx * (W / 2 - 0.55), Y + sy * (D / 2 - 0.55), Z0 + H / 2), (1.1, 1.1, H - 1), 0.15, hx("#4A4640"), ru, "z", 0.1, 0.05)
    for s in (-1, 1):
        for k in range(6): rod(B, (X - W * 0.36 + k * W * 0.144, Y + s * (D / 2 - 0.5), Z0 + 0.6), (X - W * 0.36 + k * W * 0.144, Y + s * (D / 2 - 0.5), Z0 + H - 0.9), 0.24, 5, BAR, mt)
        for k in range(4): rod(B, (X + s * (W / 2 - 0.5), Y - D * 0.3 + k * D * 0.2, Z0 + 0.6), (X + s * (W / 2 - 0.5), Y - D * 0.3 + k * D * 0.2, Z0 + H - 0.9), 0.24, 5, BAR, mt)
    rbeam(B, (X, Y - D / 2 + 0.35, Z0 + 4.9), (W - 1.2, 0.35, 0.8), 0.1, BAR, mt, "x", 0.05); panel(B, (X + 2.7, Y - D / 2 + 0.2, Z0 + 5.0), (1, 0, 0), (0, 0, 1), 2.4, 2.8, 0.3, 0.4, hx("#C8A050"), mt); knob(B, (X + 2.7, Y - D / 2 - 0.15, Z0 + 5.3), (0, -1, 0), 0.45, 0.2, IRON, mt)
    grab(B, lambda: drift(B, 0, 0, W * 0.4, D * 0.38, 1.5, hx("#C8A858"), wd, 4.0, 10, 3), T(X, Y, Z0 + 0.75))
    for k, (x, y, w, d, h) in enumerate(((-8.45, 6.4, 14.6, 11.0, 9.6), (8.45, 6.4, 14.2, 11.0, 8.6))):                                  # steel cases: pressed ribs, air holes, clasps, a lid with a turned edge
        c = TQ if k else mul(TQ, 0.86); stack(B, [(w / 2 - 0.4, d / 2 - 0.4, 0.7, 1.55), (w / 2, d / 2, 0.8, 1.9), (w / 2, d / 2, 0.8, 1.5 + h)], c, ru, 2, off=(x, y)); stack(B, [(w / 2 + 0.3, d / 2 + 0.3, 0.9, 1.0 + h), (w / 2 + 0.3, d / 2 + 0.3, 0.9, 1.75 + h), (w / 2 - 0.5, d / 2 - 0.5, 0.8, 2.35 + h)], mul(c, 1.14), ru, 2, off=(x, y))
        rbeam(B, (x, y, 2.45 + h), (w * 0.66, 1.3, 0.4), 0.15, mul(c, 0.8), mt); rbeam(B, (x, y + 3, 2.45 + h), (w * 0.66, 1.3, 0.4), 0.15, mul(c, 0.8), mt); rbeam(B, (x, y - 3, 2.45 + h), (w * 0.66, 1.3, 0.4), 0.15, mul(c, 0.8), mt)
        for s in (-1, 1):
            for q in (-1, 1): rbeam(B, (x + q * w * 0.36, y + s * (d / 2 + 0.12), 1.5 + h / 2), (1.0, 0.4, h - 1.2), 0.15, mul(c, 0.9), mt, "z", 0.1); 
            for r_ in range(2):
                for q in range(4): turned(B, [(0.62, 0.03), (0.46, 0.14), (0.001, 0.05)], 7, lambda i, kk: hx("#14181A") if kk > 0 else mul(c, 1.2), mt, fr((x - w * 0.2 + q * w * 0.133, y + s * d / 2, 1.5 + h * (0.42 + 0.26 * r_)), (0, s, 0)))
            e = 1 if x > 0 else -1; rbeam(B, (x + e * (w / 2 + 0.1), y + s * d * 0.28, 1.4 + h), (0.45, 1.1, 1.8), 0.12, CHROME, mt, "z", 0.08)
        handle(B, (x + (1 if x > 0 else -1) * w / 2, y - 1.7, 1.5 + h * 0.55), (x + (1 if x > 0 else -1) * w / 2, y + 1.7, 1.5 + h * 0.55), ((1 if x > 0 else -1) * 0.8, 0, 0), 0.24, IRON, mt, 6)
    for k, (dx, dy, c, z) in enumerate(((-3.9, -2.95, hx("#B4623A"), 0), (3.9, -2.95, hx("#4F7C68"), 0), (-3.9, 2.95, hx("#4F7C68"), 0), (3.9, 2.95, hx("#B4623A"), 0))): drum_light(B, T(8.45 + dx, -6.4 + dy, 1.53) @ Rz(k * 1.7 + (0 if k < 2 else 2)) @ Matrix.Diagonal((0.86, 0.86, 0.90, 1)), c, mt, ru, dc, 20.0 + k)
    swept(B, [(8.45 - 6.8, -6.4, 7.0), (8.45 - 5.6, -11.9, 7.05), (8.45, -12.25, 7.0), (8.45 + 5.6, -11.9, 7.05), (8.45 + 6.8, -6.4, 7.0)], 0.2, hx("#D8B23C"), mt, 4, 2)                                                             # a lashing strap round the drums
    B.finish("lib_cpol2_cargo_26_ms3", ao=0.34, top=0.26, bounce=0.05)

@model
def lib_cpol2_stanchion_ms3():   # x +-4.00, y -7.29 .. 7.36, z -0.04 .. 41.00
    """a hold column: a rolled H section with real fillets, a bolted foot, gussets, curved knees to the deck beam, a hazard collar, a fire point"""
    B = Builder(); mt, ru, dc = mats(B, "metal", "rusty", "decal"); ST, SD = hx("#74807E"), hx("#505A5A"); H = 40.0; K[0] = 0.8
    rbeam(B, (0, 0, 0.45), (8, 8, 1.0), 0.5, SD, ru, "x", 0.2); rbeam(B, (0, 0, H + 0.5), (7.2, 7.2, 1.0), 0.4, SD, ru, "x", 0.2)
    for sx in (-1, 1):
        for sy in (-1, 1): turned(B, [(0.62, 0), (0.62, 0.35), (0.35, 0.4), (0.35, 0.8), (0.001, 0.85)], 6, STEEL, mt, T(sx * 3.1, sy * 3.1, 0.92))
    f, t, w = 2.45, 0.32, 0.3; y1 = 2.5                                                                                                # half the H: flanges at +-y, the web along y, filleted roots
    q = [(f, y1), (-f, y1), (-f, y1 - t * 2), (-w - 0.5, y1 - t * 2), (-w, y1 - t * 2 - 0.5), (-w, -y1 + t * 2 + 0.5), (-w - 0.5, -y1 + t * 2), (-f, -y1 + t * 2), (-f, -y1), (f, -y1), (f, -y1 + t * 2), (w + 0.5, -y1 + t * 2), (w, -y1 + t * 2 + 0.5), (w, y1 - t * 2 - 0.5), (w + 0.5, y1 - t * 2), (f, y1 - t * 2)]
    for z0, z1 in ((0.9, 8.0), (8.0, 20.0), (20.0, 32.0), (32.0, H)): loft(B, [[(x, y, z) for x, y in q] for z in (z0, z1)], lambda c, n: ST if abs(n.y) > 0.5 and abs(c.y) > 2.3 else mul(ST, 0.78), ru, (False, False), 0.05, 0.6)
    for sx in (-1, 1):                                                                                                                 # foot gussets and stiffeners
        prism(B, [(sx * 0.3, 0.95), (sx * 3.6, 0.95), (sx * 0.9, 5.4), (sx * 0.3, 5.4)], -0.2, 0.2, 0.05, SD, mt)
        for z in (14.0, 27.0): rbeam(B, (sx * 1.35, 0, z), (2.0, 3.7, 0.4), 0.08, SD, mt, "x", 0.05)
    turned(B, [(3.05, 0), (3.2, 0.2), (3.2, 5.8), (3.05, 6.0)], 4, WHITE, dc, T(0, 0, 9.0) @ Rz(pi / 4) @ Matrix.Diagonal((1.12, 1.12, 1, 1))) if 0 else None
    for s in (-1, 1): panel(B, (0, s * 2.52, 12.0), (-s, 0, 0), (0, 0, 1), 4.7, 5.2, 0.3, 0.16, WHITE, mt); decal(B, (0, s * 2.70, 12.0), (-s, 0, 0), (0, 0, 1), 4.4, 4.9, 2, dc)
    for s in (-1, 1):                                                                                                                  # the knees: curved plates with a rolled lip
        P = [(s * (2.5 + 4.65 * (1 - math.cos(k / 6 * pi / 2))), H - 9.0 + 8.6 * math.sin(k / 6 * pi / 2)) for k in range(7)]
        grab(B, lambda: prism(B, P + [(s * 7.15, H + 0.2), (s * 2.5, H + 0.2)], -0.2, 0.2, 0.05, SD, mt), Rz(pi / 2) @ MX if s > 0 else Rz(pi / 2) @ MX)
        rows = [[(x, y, z) for x in (-0.9, 0.9) for _ in (0,)] for y, z in P]
        fs = [B.bm.faces.new([B.bm.verts.new((x, y, z)) for x, y, z in ((-0.9, a[0], a[1]), (0.9, a[0], a[1]), (0.9, b[0], b[1]), (-0.9, b[0], b[1]))]) for a, b in zip(P, P[1:])]; paint(B, fs, ST, mt, 0.05, 1.0)
        for x in (-1.6, 1.6):
            for k in range(8): bolt(B, (x, s * 2.52, 16.5 + k * 2.0), (0, s, 0), 0.24, mul(ST, 1.2), mt)
    swept(B, [(1.4, -1.5, 0.9), (1.45, -1.5, 10), (1.35, -1.55, 20), (1.45, -1.5, 30), (1.4, -1.5, 39.9)], 0.35, hx("#A8583A"), mt, 6, 1)      # a conduit with a junction box
    stack(B, [(0.95, 0.7, 0.2, 21), (1.05, 0.8, 0.25, 21.2), (1.05, 0.8, 0.25, 24.0), (0.95, 0.7, 0.2, 24.2)], hx("#C8923C"), mt, 1, off=(1.35, -1.7))
    B.finish("lib_cpol2_stanchion_ms3", ao=0.26, top=0.24, bounce=0.05)

@model
def lib_summon_altar_ms3():   # x -16.57 .. 14.19, y -16.17 .. 14.29, z -0.60 .. 27.19 (floor 2.8, open in the middle; the crystal hangs at (0, 8.8, 20 - 26); lectern in front)
    B = Builder(); st, mt, dc = mats(B, "stone", "metal", "decal"); SL, SM, SD, SA = hx("#B3A68F"), hx("#9A8D78"), hx("#7C705F"), hx("#D9B98A"); VI, VL = hx("#7A48C8"), hx("#C9A2F6"); rnd = random.Random(SEEDMS + 13)
    def ringstones(r0, r1, z0, z1, n, off, col, gap=0.05, tilt=0.0):                                                                     # wedge-cut paving, each stone its own tone and level, a few sunk
        for k in range(n):
            a0, a1 = (k + gap) / n * tau + off, (k + 1 - gap) / n * tau + off; dz = rnd.uniform(-0.10, 0.10) - (0.35 if rnd.random() < 0.13 else 0); m = 3; e = rnd.uniform(-0.25, 0.25); c = mul(col, rnd.uniform(0.86, 1.10))
            def loop(q, z): return [pol(a0 + (a1 - a0) * (0.5 + (j / m - 0.5) * (1 - q * 0.05)), r1 + e - q * 0.22, z) for j in range(m + 1)] + [pol(a0 + (a1 - a0) * (0.5 + (j / m - 0.5) * (1 - q * 0.05)), r0 + q * 0.18, z) for j in range(m, -1, -1)]
            loft(B, [loop(0, z0), loop(0, z1 + dz - 0.22), loop(1, z1 + dz)], c, st, (False, True), 0.06, 0.6)
    lathe(B, [(14.0, -0.3), (13.9, 1.1), (0.001, 1.1)], 24, SD, st, uvu=6, uvv=0.06); lathe(B, [(11.4, 1.0), (11.3, 2.25), (0.001, 2.25)], 24, SD, st, uvu=6, uvv=0.06)
    ringstones(11.2, 14.1, -0.2, 1.55, 16, 0.1, SM); ringstones(8.95, 11.6, 1.0, 2.75, 13, 0.3, SL); ringstones(4.85, 7.35, 1.0, 2.75, 9, 0.0, SL)
    rows = [(8.95, 2.42), (8.8, 2.62), (7.5, 2.62), (7.35, 2.42)]; lathe(B, rows, 32, hx("#5E5548"), st, uvu=6, uvv=0.06)                 # the rune channel between the rings: gilt marks, some lost
    for k in range(12):
        if k in (3, 7, 8): continue
        a = k / 12 * tau + 0.13; M = Rz(a - pi / 2) @ T(0, 8.15, 2.64)
        S = ([(-0.8, 0.35), (0.8, 0.35), (0.8, 0.12), (0.12, 0.12), (0.12, -0.42), (-0.12, -0.42), (-0.12, 0.12), (-0.8, 0.12)], [(-0.7, -0.4), (0, 0.45), (0.7, -0.4), (0.42, -0.4), (0, 0.12), (-0.42, -0.4)], [(-0.75, 0.12), (-0.12, 0.12), (-0.12, 0.45), (0.12, 0.45), (0.12, 0.12), (0.75, 0.12), (0.75, -0.12), (-0.75, -0.12)])[k % 3]
        grab(B, lambda: prism(B, S, -0.10, 0.02, 0.02, hx("#C9A24E"), mt), M @ Rx(-pi / 2))
    lathe(B, [(4.85, 2.55), (4.75, 2.82), (4.45, 2.86), (4.35, 2.66), (0.001, 2.72)], 24, lambda i, k: hx("#C9A24E") if k in (1,) else hx("#8D7F9C") if k < 3 else hx("#352A48"), st, uvu=4, uvv=0.06)      # the dark heart of the circle: polished stone with a star cut in it
    for k in range(6): a = k / 6 * tau; B.quad([tuple(pol(a, 3.9, 2.80)), tuple(pol(a + 0.28, 1.5, 2.80)), (0, 0, 2.80), tuple(pol(a - 0.28, 1.5, 2.80))][::-1], hx("#6B4CA0"), st)
    def menhir(x0, y0, x1, y1, z1, w, d, col, seed):                                                                                     # a standing stone: tapering, split along its bedding, never square
        rows = []; N = 9
        for k in range(N):
            t = k / (N - 1); z = 0.9 + (z1 - 0.9) * t; q = (1.12 - 0.26 * t + 0.05 * math.sin(t * 9 + seed)); row = []
            for i in range(12):
                a = i / 12 * tau; c, s_ = math.cos(a), math.sin(a); p = (abs(c) ** 3.2 + abs(s_) ** 3.2) ** (-1 / 3.2); n1 = noise.noise(Vector((c * 1.1 + seed, s_ * 1.1, t * 3.2))); n2 = noise.noise(Vector((c * 2.6, s_ * 2.6 + seed, t * 9)))
                e = p * q * (1 + 0.16 * n1 + 0.07 * n2); row.append((x0 + (x1 - x0) * t + c * w * e, y0 + (y1 - y0) * t + s_ * d * e, z + 0.5 * n1 * (1 if 0 < k < N - 1 else 0.6)))
            rows.append(row)
        loft(B, rows, lambda c, n: mossy(SM, 0.45) if (c.z < 4.5 and noise.noise(c * 0.3 + Vector((seed, 0, 0))) > 0.05) else mul(col, 0.92 + 0.16 * noise.noise(c * 0.25)), st, s=0.055, sharp=0.55)
    menhir(-8.6, 8.4, -7.3, 8.8, 23.8, 2.35, 1.85, SM, 2.0); menhir(8.6, 8.4, 7.3, 8.8, 25.0, 2.35, 1.85, SL, 6.0)
    def lintel(xa, xb, za, zb, seed, ca, cb):                                                                                            # the lintel in two halves, cracked through at the crystal, one end lower
        rows = []; N = 6
        for k in range(N):
            t = k / (N - 1); x = xa + (xb - xa) * t; z = za + (zb - za) * t; row = []
            for i in range(10):
                a = i / 10 * tau; c, s_ = math.cos(a), math.sin(a); p = (abs(c) ** 3 + abs(s_) ** 3) ** (-1 / 3); n1 = noise.noise(Vector((c + seed, s_, t * 2.5))); e = p * (1 + 0.13 * n1) * (0.9 if k in (0, N - 1) else 1)
                row.append((x + (0.5 * noise.noise(Vector((c * 2, s_ * 2, seed + k))) if k in (0, N - 1) else 0), 8.8 + c * 1.72 * e, z + s_ * 1.55 * e))
            rows.append(row)
        loft(B, rows, lambda c, n: mossy(SM, 0.35) if n.z > 0.6 and noise.noise(c * 0.35) > 0.0 else mul(SM, 0.95 + 0.14 * noise.noise(c * 0.3)), st, s=0.055, sharp=0.6)
    lintel(-10.6, -0.9, 24.4, 25.0, 3.0, 0, 0); lintel(0.9, 10.6, 25.1, 25.6, 8.0, 0, 0)
    def shard(c, r, h0, h1, col, M=ID, n=6): grab(B, lambda: turned(B, [(0.001, -h0), (r, -h0 * 0.18), (r * 0.92, h1 * 0.35), (0.001, h1)], n, lambda i, k: (col, mul(col, 1.18), mul(col, 0.88))[(i + k) % 3], mt, ID), T(*c) @ M)
    v0 = set(B.bm.edges); shard((0, 8.8, 23.0), 1.65, 3.0, 4.0, hx("#A070E4")); shard((-1.0, 8.2, 22.8), 0.75, 1.7, 2.3, VL, Ry(-0.35)); shard((1.0, 9.3, 23.0), 0.7, 1.5, 2.6, VI, Ry(0.4))
    for e in B.bm.edges:
        if e not in v0: e.smooth = False
    for q in (-1, 1): swept(B, [(q * 2.3, 7.0, 25.4), (q * 1.5, 7.05, 23.2), (0, 7.05, 22.4)], 0.16, hx("#C9A24E"), mt, 5, 2)                 # the old gilt straps that hold it
    dressed(B, (0, -9.9), 4.4, 3.2, 1.2, 6.0, SM, st, 97, 0.4, 0.5, 0.06, taper=0.22); dressed(B, (0, -9.9), 5.2, 3.6, 0.9, 2.6, SD, st, 98, 0.35, 0.4, 0.06)                                        # the lectern: a leaning desk stone with an open stone book
    grab(B, lambda: (dressed(B, (0, 0), 5.6, 3.5, -0.5, 0.35, SL, st, 99, 0.3, 0.4, 0.06), prism(B, [(-2.1, 0.35), (-1.0, 0.72), (0, 0.42), (1.0, 0.72), (2.1, 0.35), (2.1, 0.2), (-2.1, 0.2)], -1.2, 1.2, 0.04, hx("#E8DFC8"), st)), T(0, -10.1, 6.25) @ Rx(0.32))
    for s in (-1, 1):
        for k in range(3): grab(B, lambda: B.quad([(-0.65, 0, 0), (0.65, 0, 0), (0.65, 0.12, 0), (-0.65, 0.12, 0)], hx("#6B4CA0"), mt), T(s * 1.05, -10.55 + k * 0.5, 6.93 + k * 0.165) @ Rx(0.32) @ Ry(s * 0.05))
    drift(B, -11.0, -6.6, 5.9, 5.2, 1.7, SA, st, 3.0, 14, 4); drift(B, 9.6, -9.0, 4.8, 4.4, 1.5, SA, st, 9.0, 14, 4)
    for k in range(11):
        a = rnd.uniform(0, tau); d = rnd.uniform(12.6, 14.6); s = rnd.uniform(0.5, 1.3); rock(B, (math.cos(a) * d - 0.6, math.sin(a) * d - 0.6, 0.35 * s), (s * 1.25, s, s * 0.8), (SM, SL, SD)[k % 3], st, k * 1.7, 1)
    rock(B, (5.2, -14.9, 0.3), (1.5, 1.05, 0.8), SM, st, 5.5, 1)
    B.finish("lib_summon_altar_ms3", ao=0.32, top=0.26, bounce=0.05)

@model
def lib_rb1_bike_stand_ms3():   # x -18.08 .. 13.00, y -6.40 .. 11.00, z -0.19 .. 32.00 (the rack behind at y 7 - 11, the spare wheel up on its stand in front)
    B = Builder(); wd, mt, dc, cl = mats(B, "wood", "metal", "decal", "cloth"); K[0] = 0.75; BLU, OX = hx("#3C5F7E"), hx("#B23A2C")
    def bikewheel(M, R, spokes, tyre=RUBBER, hubc=CHROME, w=0.55):
        torus_ = [(math.cos(t) * w + R - w, math.sin(t) * w) for t in [k / 6 * tau for k in range(7)]]; N = K[0]; K[0] = 1.0
        turned(B, torus_, 22, lambda i, k: mul(tyre, 1.25) if (i % 2 and k in (0, 6)) else tyre, mt, M); turned(B, [(R - w * 1.9, -w * 0.55), (R - w * 1.5, -w * 0.6), (R - w * 1.5, w * 0.6), (R - w * 1.9, w * 0.55), (R - w * 1.9, -w * 0.55)], 22, hubc, mt, M); K[0] = N
        if spokes:
            turned(B, [(0.35, -1.0), (0.72, -0.95), (0.72, -0.7), (0.42, -0.55), (0.42, 0.55), (0.72, 0.7), (0.72, 0.95), (0.35, 1.0), (0.3, 1.3), (0.001, 1.3)], 12, hubc, mt, M)
            for k in range(spokes): a = k / spokes * tau; s = -1 if k % 2 else 1; rod(B, M @ Vector((math.cos(a + s * 0.5) * 0.66, math.sin(a + s * 0.5) * 0.66, s * 0.8)), M @ Vector((math.cos(a) * (R - w * 1.6), math.sin(a) * (R - w * 1.6), 0)), 0.075, 4, CHROME, mt)
    for s in (-1, 1):                                                                                                                  # the work stand: two bent-tube trestles, a cross tube, a clamp head holding the wheel's axle
        swept(B, [(s * 9.0, -5.4, 0.3), (s * 8.0, -3.6, 8.0), (s * 6.8, -1.2, 16.6), (s * 6.5, 0, 17.9), (s * 6.8, 1.0, 16.6), (s * 7.8, 2.8, 8.0), (s * 8.6, 4.2, 0.3)], 0.5, BLU, mt, 8, 2)
        for y in (-5.4, 4.2): turned(B, [(0.95, -0.15), (1.0, 0.2), (0.75, 1.1), (0.55, 1.2)], 9, RUBBER, mt, T(s * (9.0 if y < 0 else 8.6), y, 0))
        rod(B, (s * 8.1, -3.9, 7.0), (s * 7.9, 3.1, 7.0), 0.3, 7, BLU, mt)
    rod(B, (-6.6, 0, 17.8), (6.6, 0, 17.8), 0.62, 10, BLU, mt); stack(B, [(1.1, 0.9, 0.3, 16.6), (1.2, 1.0, 0.35, 16.9), (1.2, 1.0, 0.35, 18.8), (0.9, 0.7, 0.3, 19.2)], GRAPH, mt, 2); knob(B, (0, -0.9, 17.9), (0, -1, 0), 0.8, 0.9, OX, mt, 10)
    swept(B, [(0, -0.4, 16.8), (0, -1.1, 14.2), (0, -1.1, 11.6), (0, -0.7, 11.0)], 0.38, CHROME, mt, 7, 2); bikewheel(T(0, -2.0, 11) @ Rx(pi / 2), 7.0, 16); rod(B, (0, -3.4, 11), (0, -0.4, 11), 0.26, 8, STEEL, mt, caps=True)
    bikewheel(T(-12.0, -3.1, 5.55) @ Rx(pi / 2 - 0.24) @ Rz(0.3), 5.75, 0, w=0.7); torus(B, (-12.2, -3.2, 0.28), 2.0, 0.3, 14, 5, RUBBER, mt) if 0 else None
    for x in (-12.4, 0, 12.4): rbeam(B, (x, 9.0, 12.0), (0.9, 3.9, 24.2), 0.15, OAKD, wd, "z", 0.1, 0.05)                               # the rack: three uprights, a boarded back, four shelves with lips
    for k in range(7): rbeam(B, (0, 10.7, 2.0 + k * 3.35), (25.4, 0.45, 3.15), 0.1, mul(OAK, 0.72 + 0.10 * ((k * 3) % 4) / 2), wd, "x", 0.05, 0.05, 0)
    for z in (1.4, 6.2, 13.2, 20.2): rbeam(B, (0, 8.6, z), (25.2, 4.0, 0.6), 0.12, OAKL, wd, "x", 0.08, 0.05); rbeam(B, (0, 6.75, z + 0.35), (25.4, 0.3, 0.95), 0.1, OAK, wd, "x", 0.05, 0.05, 0)
    def bin_(x, z, w, h, c): stack(B, [(w / 2 - 0.25, 1.3, 0.25, z), (w / 2, 1.5, 0.3, z + h), (w / 2 + 0.12, 1.62, 0.3, z + h + 0.05), (w / 2 + 0.12, 1.62, 0.3, z + h + 0.35), (w / 2 - 0.25, 1.25, 0.2, z + h + 0.35), (w / 2 - 0.4, 1.1, 0.2, z + h - 0.5)], lambda q, n: mul(c, 0.5) if q.z < z + h and n.z > 0.8 else c, mt, 2, off=(x, 8.4)); decal(B, (x, 6.83, z + h * 0.52), (1, 0, 0), (0, 0, 1), w * 0.5, h * 0.42, 4, dc)
    for x, w, c in ((-9.7, 4.2, BLU), (-4.6, 4.2, OX), (4.3, 5.2, hx("#C8963A")), (9.6, 4.0, BLU)): bin_(x, 6.5, w, 3.3, c)
    for k, x in enumerate((-10.6, -8.2, -5.9)):                                                                                       # coil springs standing in a row
        rope_pts = [(x + math.cos(q * 0.95) * 0.85, 8.3 + math.sin(q * 0.95) * 0.85, 13.7 + q * 0.155) for q in range(24)]; swept(B, rope_pts, 0.2, (BRASS, CHROME, BRASS)[k], mt, 4, 1)
    for k in range(3): turned(B, [(0.001, 0), (0.62, 0), (0.66, 0.1), (0.66, 2.0), (0.4, 2.5), (0.28, 2.6), (0.28, 3.1), (0.001, 3.15)], 9, lambda i, q, k=k: IRON if q > 4 else (OX, hx("#D8B23C"), hx("#4F7C68"))[k], mt, T(-2.6 + k * 1.7, 8.2 + 0.3 * (k % 2), 13.5))      # oil bottles
    gear(B, T(6.4, 7.5, 16.6) @ Rx(pi / 2 - 0.12), 2.75, 16, 0.4, STEEL, mt); gear(B, T(10.4, 7.7, 15.4) @ Rx(pi / 2 - 0.12), 1.6, 11, 0.4, mul(STEEL, 0.8), mt)
    for k in range(4): torus(B, (-9.3, 8.5, 20.9 + k * 0.7), 2.1 - 0.05 * k, 0.36, 14, 4, RUBBER, mt)                                  # inner tubes, a folded rag, a helmet of tins
    for k in range(3): stack(B, [(1.7, 1.1, 0.3, 20.55 + k * 0.42), (1.8, 1.2, 0.35, 20.75 + k * 0.42), (1.7, 1.1, 0.3, 20.95 + k * 0.42)], (CREAM, OX, CREAM)[k], cl, 2, off=(0.2 * k - 2.6, 8.4))
    bin_(4.4, 20.5, 5.6, 2.4, hx("#4F7C68")); bin_(10.0, 20.5, 3.6, 2.0, hx("#C8963A"))
    panel(B, (0, 10.55, 28.0), (1, 0, 0), (0, 0, 1), 24.0, 7.7, 0.6, 0.45, hx("#5E8468"), mt, n=2); rbeam(B, (0, 10.6, 31.7), (24.6, 0.8, 0.6), 0.15, OAK, wd, "x", 0.08, 0.05); rbeam(B, (0, 10.6, 24.4), (24.6, 0.8, 0.6), 0.15, OAK, wd, "x", 0.08, 0.05)      # the tool board: spanners, a hammer, pliers, a chain on its hook
    for x in (-12, 12): rbeam(B, (x, 10.6, 28.0), (0.7, 0.8, 7.8), 0.15, OAK, wd, "z", 0.08, 0.05)
    def spanner(x, z, L, a): grab(B, lambda: prism(B, [(-0.22, -L / 2 + 0.6), (-0.62, -L / 2), (-0.5, -L / 2 - 0.6), (-0.18, -L / 2 - 0.25), (0.18, -L / 2 - 0.25), (0.5, -L / 2 - 0.6), (0.62, -L / 2), (0.22, -L / 2 + 0.6), (0.22, L / 2 - 0.6), (0.62, L / 2), (0.5, L / 2 + 0.6), (0.18, L / 2 + 0.25), (-0.18, L / 2 + 0.25), (-0.5, L / 2 + 0.6), (-0.62, L / 2), (-0.22, L / 2 - 0.6)], -0.3, 0, 0.04, CHROME, mt), T(x, 10.05, z) @ Ry(a))
    for k in range(4): spanner(-10 + k * 1.7, 28.2 + 0.25 * k, 5.0 - k * 0.6, 0.04 * (k - 1))
    rod(B, (-2.2, 9.85, 25.4), (-2.2, 9.85, 30.2), 0.28, 7, OAKL, wd, caps=True); rbeam(B, (-2.2, 9.85, 30.3), (2.6, 0.8, 0.9), 0.2, IRON, mt, "x", 0.12)
    for s in (-1, 1): swept(B, [(1.0 + s * 0.75, 9.9, 25.6), (1.0 + s * 0.6, 9.9, 27.6), (1.0 + s * 0.05, 9.9, 28.7), (1.0 - s * 0.35, 9.9, 29.6), (1.0 - s * 0.05, 9.9, 30.4)], 0.2, OX if s > 0 else mul(OX, 0.9), mt, 5, 2)
    ring(B, [(5.6 + math.sin(k / 16 * tau) * 1.6, 9.8, 28.0 + math.cos(k / 16 * tau) * 2.7) for k in range(16)], 0.22, STEEL, mt, 4); ring(B, [(9.4 + math.sin(k / 14 * tau) * 1.3, 9.8, 28.2 + math.cos(k / 14 * tau) * 1.3) for k in range(14)], 0.26, BRASS, mt, 4)
    turned(B, [(0.001, 0.1), (2.2, 0.1), (2.3, 0), (2.5, 0.2), (2.9, 2.6), (2.75, 2.75), (2.3, 0.6), (0.001, 0.6)], 14, lambda i, k: hx("#2E3236") if k > 5 else ALU, mt, T(-14.9, 2.4, -0.05) @ Matrix.Diagonal((1, 1, 0.8, 1)))           # a wash pan by the tyre
    B.finish("lib_rb1_bike_stand_ms3", ao=0.30, top=0.24, bounce=0.05)

@model
def lib_road_barrier_ms3():   # x +-11.00, y +-2.50, z -0.03 .. 9.60 (stands in rows across a road)
    B = Builder(); wd, mt, dc, cl = mats(B, "wood", "metal", "decal", "cloth"); rnd = random.Random(SEEDMS + 15); LG = hx("#5C6670")
    for x in (-8.9, 8.9):                                                                                                              # two folding trestles of angle iron, sand bags on their feet
        for s in (-1, 1): strut(B, (x, s * 2.05, 0.35), (x, s * 0.30, 9.0), 1.05, 0.38, 0.06, LG, mt, 0.05, 0.05); rbeam(B, (x, s * 2.1, 0.22), (1.7, 0.8, 0.45), 0.12, INK, mt, "x", 0.08)
        rod(B, (x - 0.65, 0, 8.7), (x + 0.65, 0, 8.7), 0.42, 8, CHROME, mt, caps=True); rbeam(B, (x, 0, 2.7), (0.7, 3.0, 0.4), 0.08, LG, mt, "y", 0.05)
    def board(z, h, sag, seed, face):
        r = random.Random(seed); N = 10; rows = []
        for i in range(N + 1):
            t = i / N; x = -10.95 + 21.9 * t; d = -sag * math.sin(pi * t); q = 0.10 * noise.noise(Vector((t * 9, seed, 0))); w = 0.42; e = 0.12 if i in (0, N) else 0
            rows.append([(x, y, z + d + zz) for y, zz in ((-w + e, -h / 2 + 0.14 + q), (-w + 0.1, -h / 2 + q), (w - 0.1, -h / 2 + q), (w - e, -h / 2 + 0.14 + q), (w - e, h / 2 - 0.14 - q), (w - 0.1, h / 2 - q), (-w + 0.1, h / 2 - q), (-w + e, h / 2 - 0.14 - q))])
        fs = loft(B, rows, WHITE, wd, s=0.05, sharp=0.6)
        for f in fs: f.material_index = wd; B.facecol[f] = mul(OAK, 0.9)
        for s in (-1, 1):                                                                                                              # the stripes are painted boards laid on: slanting red and cream, worn at the edges
            n = 9; ww = 21.4 / n
            for k in range(n):
                P = []
                for a, b in ((0, 0), (1, 0), (1, 1), (0, 1)):
                    x = max(-10.8, min(10.8, -10.7 + (k + a) * ww + (b - 0.5) * 1.8)); x = -10.75 if (k == 0 and a == 0) else 10.75 if (k == n - 1 and a == 1) else x; t = (x + 10.95) / 21.9
                    P.append((x, s * 0.445, z - sag * math.sin(pi * t) + (b - 0.5) * (h - 0.36)))
                f = B.bm.faces.new([B.bm.verts.new(p) for p in (P if s < 0 else P[::-1])]); paint(B, [f], mul((hx("#D8402E"), hx("#EFE6D0"))[k % 2] if face else (hx("#E2A92E"), hx("#2C2E32"))[k % 2], r.uniform(0.86, 1.04)), mt, 0.05)
    board(8.0, 2.9, 0.10, 3, True); board(4.35, 1.9, 0.18, 8, False)
    for x in (-8.9, 8.9):
        for z in (8.0, 4.35):
            for s in (-1, 1): bolt(B, (x, s * 0.47, z), (0, s, 0), 0.32, CHROME, mt)
    for x in (-10.0, 10.0): turned(B, [(0.42, 0), (0.42, 0.22), (0.30, 0.25), (0.001, 0.32)], 10, lambda i, k: IRON if k < 2 else hx("#FFB43C"), mt, fr((x, -0.44, 8.0), (0, -1, 0)))      # reflectors at the ends
    for x, y, a, s in ((-8.7, 1.5, 0.15, 1), (8.8, -1.45, -0.2, 4)):                                                                      # a sand bag on one foot of each trestle: slumped, tied at the end
        rows = []
        for i, (u, w, h) in enumerate(((-2.1, 0.25, 0.2), (-1.85, 0.62, 0.45), (-1.1, 0.9, 0.68), (0, 0.95, 0.62), (1.1, 0.9, 0.7), (1.8, 0.6, 0.46), (2.05, 0.2, 0.2))): rows.append([(u, math.cos(t) * w * (1 + 0.08 * math.sin(i * 2 + s)), 0.55 + max(-0.16, math.sin(t) * h) + (0.35 if abs(u) < 0.2 and math.sin(t) > 0 else 0)) for t in [k / 9 * tau for k in range(9)]])
        grab(B, lambda: loft(B, rows, lambda c, n: mul(hx("#C8AE7E"), 0.94 + 0.1 * n.z), cl, s=0.12, sharp=1.2), T(x, y, 0.0) @ Rz(a))
    B.finish("lib_road_barrier_ms3", ao=0.30, top=0.28, bounce=0.05)


# ==== set 4 =============================================================================================================
def tex_pane(name="ms3_pane", w=32, h=32):
    """a window with someone's light behind it, near white: brighter low down, two soft slanting glints"""
    y, x = np.mgrid[0:h, 0:w]; g = 0.80 + 0.16 * np.cos((y / h) * pi * 0.5); q = (x + y * 0.8) % 44; g = g + np.where((q > 10) & (q < 17), 0.10, 0) + np.where((q > 19) & (q < 21), 0.06, 0); return _img(name, np.stack([g * 0.97, g, g], 2))
def screenquad(B, c, u, v, w, h, mi, col): c, u, v = Vector(c), Vector(u) * w / 2, Vector(v) * h / 2; B.quad([tuple(c - u - v), tuple(c + u - v), tuple(c + u + v), tuple(c - u + v)], col, mi)

@model
def lib_aerie2b_station_ms3():   # x -131.26 .. 120.00, y -23.00 .. 103.00, z -1.50 .. 85.00 (origin at the door; its dressing, lib_aerie2b_stationdet_cpa2b, lies over it: same wall, roof and portal faces)
    B = Builder(); mt, gl = mats(B, "metal")[0], B.mat(material("ms3_mat_pane", tex_pane())); rnd = random.Random(SEEDMS + 21); K[0] = 0.6
    WH, W2, DK, ST, SN, TE, WA = hx("#D3D9E0"), hx("#BCC5D0"), hx("#363E4A"), hx("#75808E"), hx("#EDF5FC"), hx("#6FE4E0"), hx("#FFD79A"); U = 0.02
    def block(cx, cy, hw, hd, z0, z1, r, body, seams, lip, foot=1.6):
        """a wall block with a battered foot, rounded corners, pressed seams all the way round, a parapet with a snow bed"""
        rows = [(hw + foot, hd + foot, r + 0.8, z0), (hw + foot, hd + foot, r + 0.8, z0 + 3.5), (hw, hd, r, z0 + 6.5)]
        for z in seams: rows += [(hw, hd, r, z), (hw - 0.7, hd - 0.7, r - 0.4, z + 0.5), (hw - 0.7, hd - 0.7, r - 0.4, z + 1.1), (hw, hd, r, z + 1.6)]
        rows += [(hw, hd, r, z1)]; stack(B, rows, lambda c, n: DK if c.z < z0 + 6 else body if not any(z + 0.3 < c.z < z + 1.3 for z in seams) else mul(body, 0.55), mt, 2, U, 0.7, off=(cx, cy))
        stack(B, [(hw + 0.3, hd + 0.3, r, z1 - 0.6), (hw + lip, hd + lip, r + 1, z1 + 0.5), (hw + lip, hd + lip, r + 1, z1 + 2.2), (hw + lip - 1.4, hd + lip - 1.4, r, z1 + 3.2), (hw + lip - 2.6, hd + lip - 2.6, r, z1 + 3.2), (hw + lip - 2.9, hd + lip - 2.9, r, z1 + 2.4)], DK, mt, 2, U, 0.7, off=(cx, cy))
    def snow(cx, cy, hw, hd, z, seed, nx=12, ny=8, h=1.3):                                                                               # a soft snow bed on a flat roof, thin at the rims, drifted against one side
        V = [[B.bm.verts.new((cx + (i / nx * 2 - 1) * hw, cy + (j / ny * 2 - 1) * hd, z + (0 if i in (0, nx) or j in (0, ny) else h * (0.75 + 0.7 * noise.noise(Vector((i * 0.45, j * 0.45, seed))) + 0.5 * (i / nx) ** 3)))) for i in range(nx + 1)] for j in range(ny + 1)]
        paint(B, [B.bm.faces.new([V[j][i], V[j][i + 1], V[j + 1][i + 1], V[j + 1][i]]) for j in range(ny) for i in range(nx)], lambda c, n: SN, mt, U, 2.0)
    stack(B, [(88, 52, 6, 0), (88, 52, 6, 2.2), (86.8, 50.8, 5.5, 3.0)], DK, mt, 2, U, off=(0, 51)); block(0, 51, 80, 45, 3.0, 51, 6, WH, (21.5, 41.5), 3.0); snow(0, 51, 79, 44, 53.6, 1.0, 12, 7)
    block(-104, 46, 24, 35, 0, 34, 4, W2, (22.0,), 2.0, 1.0); snow(-104, 46, 22.8, 33.8, 36.5, 4.0, 6, 8); block(99, 56, 19, 32, 0, 40, 4, WH, (15.0, 32.5), 2.0, 1.0); snow(99, 56, 17.8, 30.8, 42.5, 7.0, 6, 8)
    def window(w, h, r, lit, hood=True):                                                                                                 # at the origin, looking along -Y: a deep rounded frame, a mullion, a hood with snow on it
        panel(B, (0, 0, 0), (1, 0, 0), (0, 0, 1), w, h, r, 1.3, ST, mt, glass=gl, fw=1.0, gcol=lit, n=2, bev=0.35); rbeam(B, (0, -0.55, 0), (0.55, 0.7, h - 1.8), 0.1, ST, mt, "z", 0.05)
        if hood: prism(B, [(-w / 2 - 0.4, h / 2 + 0.1), (w / 2 + 0.4, h / 2 + 0.1), (w / 2 - 0.4, h / 2 + 1.1), (-w / 2 + 0.4, h / 2 + 1.1)], -2.3, 0.1, 0.2, DK, mt); prism(B, [(-w / 2, h / 2 + 1.05), (w / 2, h / 2 + 1.05), (w / 2 - 1.6, h / 2 + 1.75), (-w / 2 + 1.6, h / 2 + 1.7)], -2.2, 0.1, 0.25, SN, mt)
    F = lambda a, d, x, z, cx=0, cy=51: T(cx, cy, 0) @ Rz(a) @ T(x, -d, z)
    for k in range(10):
        x = -66 + k * 14.6
        if abs(x) > 22 and k not in (0, 9) or k in (0, 9): grab(B, lambda: window(11.0, 8.4, 2.6, TE if k % 3 else WA), F(0, 45, x if abs(x) > 23 else math.copysign(26, x), 33))
    for k in range(5): grab(B, lambda: window(11.0, 8.4, 2.6, WA if k == 1 else mul(TE, 0.7)), F(pi, 45, -56 + k * 28, 33)); grab(B, lambda: panel(B, (0, 0, 0), (1, 0, 0), (0, 0, 1), 15, 7.5, 1.0, 0.8, W2, mt, n=2, bev=0.3), F(pi, 45, -56 + k * 28, 14))
    for k in range(3): grab(B, lambda: window(9.0, 6.0, 2.4, mul(TE, 0.85)), F(pi / 2, 19, -20 + k * 20, 26, 99, 56)); grab(B, lambda: window(9.0, 6.0, 2.4, mul(TE, 0.7), False), F(-pi / 2, 24, -20 + k * 20, 28.5, -104, 46))
    grab(B, lambda: window(28, 8.0, 3.8, TE), F(0, 32, 0, 24.5, 99, 56)); grab(B, lambda: panel(B, (0, 0, 0), (1, 0, 0), (0, 0, 1), 26, 7.0, 1.0, 0.7, W2, mt, n=2, bev=0.3), F(0, 32, 0, 9.5, 99, 56))
    BU = [(-1.0, 3.0), (6.2, 3.0), (6.0, 6.0), (3.4, 14.0), (2.6, 24), (2.4, 45.0), (3.2, 47.0), (3.2, 51.0), (-1.0, 51.0)]                       # buttresses: a swept foot, a waist, a capital under the eaves
    for a, d, xs in ((0, 45, (-73, -40, 40, 73)), (pi, 45, (-73, -42, -14, 14, 42, 73))):
        for x in xs:
            grab(B, lambda: prism(B, BU, -2.6, 2.6, 0.6, ST, mt, U), F(a, d, x, 0) @ Rz(-pi / 2)); grab(B, lambda: (rbeam(B, (0, -3.0, 30), (1.5, 0.5, 21), 0.15, mul(ST, 0.7), mt, "z", 0.1), bolt(B, (0, -3.4, 48.9), (0, -1, 0), 0.8, W2, mt)), F(a, d, x, 0))
    for q, (a, d, x) in enumerate(((pi / 2, 80, -26), (pi / 2, 80, 26), (-pi / 2, 80, 26))): grab(B, lambda: slats(B, -7, 7, 40.0, 48.0, 0, 5, ST, mt, 1.4), F(a, d, x, 0) @ Rz(pi))
    # the service door in the west wing's front: a ribbed roller in a frame with a hood lamp
    grab(B, lambda: (panel(B, (0, 0, 13.5), (1, 0, 0), (0, 0, 1), 33, 18, 1.5, 0.9, DK, mt, n=2), [rbeam(B, (0, -0.55, 6.6 + k * 2.0), (29.5, 0.7, 1.7), 0.35, ST if k % 2 else mul(ST, 0.9), mt, "x", 0.15) for k in range(8)], prism(B, [(-16, 23.0), (16, 23.0), (15, 24.6), (-15, 24.6)], -3.4, 0, 0.3, DK, mt), turned(B, [(1.0, 0), (1.3, 0.8), (1.1, 1.1), (0.001, 1.4)], 10, WA, mt, T(0, -2.0, 21.7))), F(0, 35, 0, 0, -104, 46))
    # the observatory: a ring wall with bolts, a dome in sixteen gores, an open slit with the telescope looking out of it
    C = (40, 60, 0); lathe(B, [(26.5, 53.0), (26.5, 55.2), (25.6, 56.2), (25.4, 59.6), (26.4, 60.4), (26.4, 61.6), (25.2, 62.2)], 32, lambda i, k: DK if k < 1 else ST if k in (1, 2) else mul(ST, 0.8), mt, C, uvu=8, uvv=0.02)
    for k in range(0): bolt(B, Vector(C) + pol(k / 16 * tau, 26.5, 61.0), pol(k / 16 * tau, 1, 0), 0.7, W2, mt)
    R0, H0 = 24.6, 23.0; NP = 7; prof = [(R0 * math.cos(k / NP * pi / 2), 61.6 + H0 * math.sin(k / NP * pi / 2)) for k in range(NP + 1)]; prof[-1] = (0.001, prof[-1][1])
    lathe(B, prof, 32, lambda i, k: WH if (i // 2) % 2 else mul(WH, 0.93), mt, C, uvu=8, uvv=0.02)
    for k in range(16):
        a = k / 16 * tau + pi / 32 * 2 + 0.0
        if abs(math.sin(a) + 1) < 0.08: continue
        rows = [[Vector(C) + Vector((math.cos(a), math.sin(a), 0)) * (r + 0.05 + o * 0.45 * math.cos(t)) + Vector((-math.sin(a), math.cos(a), 0)) * w + Vector((0, 0, z + o * 0.45 * math.sin(t))) for o, w in ((0, -0.45), (1, -0.25), (1, 0.25), (0, 0.45))] for t, (r, z) in [(j / NP * pi / 2, prof[j]) for j in range(NP)]]
        loft(B, rows, ST, mt, (False, False), sharp=0.6)
    S = lambda x, t, o: (40 + x, 60 - math.cos(t) * (R0 + o), 61.6 + math.sin(t) * (H0 + o)); TT = [0.05 + j / 8 * 1.62 for j in range(9)]                       # the slit: dark inside, two rails, a lit rim
    for a, b in zip(TT, TT[1:]): B.quad([S(-3.8, a, 0.45), S(3.8, a, 0.45), S(3.8, b, 0.45), S(-3.8, b, 0.45)], hx("#10202A"), mt)
    for s in (-1, 1):
        loft(B, [[S(s * 3.6, t, 0.2), S(s * 3.6, t, 1.5), S(s * 4.9, t, 1.5), S(s * 4.9, t, 0.2)] for t in TT], DK, mt, sharp=0.6)
        for a, b in zip(TT[:6], TT[1:7]): B.quad([S(s * 3.55, a, 0.55), S(s * 3.05, a, 0.55), S(s * 3.05, b, 0.55), S(s * 3.55, b, 0.55)][::s], TE, mt)
    pipe(B, [(40, 44, 70), (40, 38.0, 74.2), (40, 33.4, 77.4)], [2.4, 2.4, 2.5], W2, mt, 14, 1); turned(B, [(2.5, 0), (2.95, 0.2), (2.95, 1.6), (2.5, 1.8), (2.3, 1.2), (0.001, 1.0)], 14, lambda i, k: DK if k < 4 else TE, mt, fr((40, 33.8, 77.1), (0, -4.6, 3.2)))
    # the entrance: a heavy portal with canted head and lit reveal, two leaves with ribs and portholes, a hood, a grated step
    P0 = [(20, 0), (20, 34.5), (15.5, 41.0), (-15.5, 41.0), (-20, 34.5), (-20, 0)]; P1 = [(13.9, 0), (13.9, 30.4), (12.2, 32.6), (-12.2, 32.6), (-13.9, 30.4), (-13.9, 0)]
    def frame_(p, q, y0, y1, col, ch=0.8):
        rows = []
        for (a, b), (c, d) in zip(p, q):
            m = Vector((c - a, d - b)).normalized() * ch; rows.append([(a, y1, b), (a, y0 + ch, b), (a + m.x, y0, b + m.y * (1 if b else 0)), (c - m.x, y0, d - m.y * (1 if d else 0)), (c, y0 + ch, d), (c, y1, d)])
        loft(B, rows, col, mt, s=U, sharp=0.4)
    frame_(P0, P1, -10.1, 6.6, DK); frame_([(x * 0.995, z * 0.998 if z else 0) for x, z in P1], [(x * 0.94, z * 0.968 if z else 0) for x, z in P1], -9.0, -8.2, TE, 0.1); frame_([(x * 0.99, z * 0.99 if z else 0) for x, z in P1], [(x * 0.90, z * 0.95 if z else 0) for x, z in P1], 2.0, 6.0, ST, 0.4)
    prism(B, [(-13, 0.4), (13, 0.4), (13, 32), (-13, 32)], 5.2, 6.2, 0.1, hx("#171C24"), mt)
    for s in (-1, 1):
        prism(B, [(s * 0.35, 0.6), (s * 12.4, 0.6), (s * 12.4, 29.4), (s * 10.8, 31.0), (s * 0.35, 31.0)], 3.9, 5.4, 0.35, hx("#4C5664"), mt); rbeam(B, (s * 0.42, 3.75, 15.8), (0.35, 0.4, 29.6), 0.05, TE, mt, "z", 0.05)
        for z in (4.4, 9.2): prism(B, [(s * 2.0, z - 1.7), (s * 11.0, z - 1.7), (s * 11.0, z + 1.7), (s * 2.0, z + 1.7)], 3.4, 4.2, 0.3, ST, mt)
        turned(B, [(3.3, 0), (3.3, 0.7), (2.7, 0.8), (2.5, 0.2), (0.001, 0.2)], 16, lambda i, k: ST if k < 3 else mul(TE, 0.9), mt, fr((s * 6.5, 4.0, 21.5), (0, -1, 0))); handle(B, (s * 2.2, 3.9, 12.6), (s * 2.2, 3.9, 17.0), (0, -1.2, 0), 0.35, W2, mt)
        for z in (3.5, 31.5): bolt(B, (s * 17, -10.1, z), (0, -1, 0), 0.8, W2, mt) if z > 30 else None
    prism(B, [(-15.5, 38.0), (15.5, 38.0), (15.5, 42.6), (-15.5, 42.6)], -11.2, -9.6, 0.5, W2, mt); rbeam(B, (0, -11.3, 40.3), (22, 0.4, 1.7), 0.15, TE, mt); prism(B, [(-20.5, 41.0), (20.5, 41.0), (17.5, 43.6), (-17.5, 43.6)], -9.4, 6.4, 0.5, ST, mt); prism(B, [(-18.6, 43.4), (18.6, 43.4), (15.5, 45.2), (-14.8, 45.0)], -8.6, 6.0, 0.7, SN, mt)
    stack(B, [(22, 7, 1.0, -0.2), (22, 7, 1.0, 0.7), (21.4, 6.4, 0.8, 1.2)], DK, mt, 1, U, off=(0, -16)); stack(B, [(21, 5, 1.0, 1.0), (20.6, 4.6, 0.8, 1.9)], mul(DK, 1.3), mt, 1, U, off=(0, -4))
    for (x, y, rx, ry, h) in ((-58, 2, 30, 7.5, 5.0), (52, 2, 32, 7.5, 4.6), (-112, 7, 19, 7, 4.0), (-60, 99, 24, 5, 3.6), (100, 22, 17, 5, 3.0)): drift(B, x, y, rx, ry, h, SN, mt, x * 0.1, 18, 4)                 # snow blown against the walls
    for s in (-1, 1): rbeam(B, (-100, -14 + s * 4.4, 0.9), (27, 1.2, 1.0), 0.3, ST, mt, "x", 0.3); swept(B, [(-114, -14 + s * 4.4, 0.9), (-116.4, -14 + s * 4.4, 1.7), (-117.2, -14 + s * 4.4, 3.6)], 0.6, ST, mt, 6, 2)      # the supply sled: runners, slats, two strapped cases under a net
    for x in (-110, -100, -90): rbeam(B, (x, -14, 2.4), (1.2, 10, 2.4), 0.2, ST, mt, "y", 0.1)
    for k in range(4): rbeam(B, (-100, -18.6 + k * 3.05, 4.2), (25.5, 2.7, 0.9), 0.2, hx("#8C6A42"), mt, "x", 0.15)
    for cx, w, h, c in ((-105.4, 5.4, 9.0, hx("#D9A23A")), (-93.2, 4.3, 6.6, hx("#5E7FA0"))):
        stack(B, [(w - 0.5, 4.2, 0.8, 4.6), (w, 4.7, 1.0, 5.2), (w, 4.7, 1.0, 3.6 + h), (w - 0.7, 4.0, 0.9, 4.6 + h)], c, mt, 2, off=(cx, -14)); stack(B, [(w - 1.0, 3.6, 0.9, 4.5 + h), (w - 1.6, 3.0, 0.9, 5.2 + h)], SN, mt, 2, off=(cx, -14))
        for q in (-0.5, 0.5): ring(B, [(cx + q * w, -14 + y, 4.6 + h / 2 + z) for y, z in tube(4.95, h / 2 + 0.25, 0.9, 1)], 0.3, INK, mt, 4)
    B.finish("lib_aerie2b_station_ms3", ao=0.26, top=0.22, bounce=0.06)

@model
def lib_fame_mainframe_ms3():   # x +-114.48, y -24.48 .. 29.00, z -0.04 .. 81.00 (the record screen's middle at z 44, faces -Y; the console before it; four data cabinets a side curving round the dais)
    B = Builder(); mt, st, dc = mats(B, "metal", "stone", "decal"); gl = B.mat(material("ms3_mat_pane", tex_pane())); K[0] = 0.6; rnd = random.Random(SEEDMS + 22)
    MB, MD, GO, BZ, SL, TE = hx("#EEE6D6"), hx("#CFC5B0"), hx("#D9AE52"), hx("#8C6430"), hx("#3E4C5A"), hx("#7CEAE4"); U = 0.03
    stack(B, [(78, 15, 3, -0.04), (78, 15, 3, 2.6), (77, 14, 2.6, 3.4), (75.4, 13.4, 2.4, 3.6), (75.0, 13.0, 2.4, 5.2)], MD, st, 2, U, off=(0, 14)); grab(B, lambda: ring(B, loop_pts(76.4, 13.8, 2.6, 0, 2), 0.45, GO, mt, 5), T(0, 14, 3.7))
    for s in (-1, 1):                                                                                                                  # fluted marble columns with turned bases and gilt capitals carry a curved pediment
        P = [(4.4, 5.0), (4.4, 6.6), (3.7, 7.4), (3.9, 8.2), (3.3, 9.0), (3.1, 10.2), (3.05, 40), (2.9, 66.0), (3.2, 66.6), (3.2, 67.4), (3.0, 67.8), (4.2, 71.0), (4.5, 71.2), (4.5, 72.2)]; v0 = set(B.bm.verts)
        lathe(B, P, 24, lambda i, k: GO if k in (2, 7, 8, 9, 10, 11) else mul(MB, 1.0 if i % 2 else 0.84) if k in (5, 6) else MB, st, c=(s * 38.8, 8.6, 0), uvu=3, uvv=U)
        for v in B.bm.verts:
            if v not in v0 and 10 < v.co.z < 66.3: a = math.atan2(v.co.y - 8.6, v.co.x - s * 38.8); q = 1 + 0.06 * math.cos(a * 6); v.co.x = s * 38.8 + (v.co.x - s * 38.8) * q; v.co.y = 8.6 + (v.co.y - 8.6) * q
        torus(B, (s * 38.8, 8.6, 40), 3.25, 0.4, 20, 5, GO, mt)
    stack(B, [(42.5, 5.0, 0.8, 72.0), (43, 5.6, 1.0, 72.4), (43, 5.6, 1.0, 74.0), (44.4, 6.8, 1.2, 74.8), (44.4, 6.8, 1.2, 75.8), (43.0, 5.6, 1.0, 76.2)], lambda c, n: GO if 74.0 < c.z < 74.9 else MB, st, 2, U, off=(0, 9.6))
    AR = [(math.cos(pi * k / 16) * 36, 76.0 + math.sin(pi * k / 16) * 5.0) for k in range(17)]; prism(B, AR[::-1], 5.2, 15, 0.5, MB, st); loft(B, [[(x, 4.8, z - 0.5), (x, 4.6, z + 0.1), (x, 15, z + 0.1), (x, 15, z - 0.5)] for x, z in AR], GO, mt, sharp=0.5) if 0 else None
    swept(B, [(x * 0.96, 5.0, 76.3 + (z - 76) * 0.80) for x, z in AR], 0.45, GO, mt, 6, 1)
    M = fr((0, 3.6, 74.0), (0, -1, 0)); turned(B, [(6.9, -1.2), (6.9, 0), (6.4, 0.5), (5.5, 0.6), (5.2, 0.1), (0.001, 0.0)], 28, lambda i, k: GO if k < 4 else hx("#2E7C8C"), mt, M)                                 # the League's sun: a gilt rim, teal enamel, a boss with rays
    for k in range(12): a = k / 12 * tau; L = 4.6 if k % 2 == 0 else 3.5; grab(B, lambda: B.quad([(1.6, -0.62, 0.35), (L, 0, 0.2), (1.6, 0.62, 0.35), (1.2, 0, 0.75)], GO, mt), M @ Rz(a))
    turned(B, [(2.1, 0.1), (1.9, 0.9), (1.1, 1.4), (0.001, 1.6)], 16, hx("#F0CC72"), mt, M)
    stack(B, [(36.4, 2.6, 1.6, 19.2), (36.4, 2.6, 1.6, 20), (36.4, 2.6, 1.6, 68), (35.4, 2.0, 1.4, 69.2)], BZ, mt, 2, U, off=(0, 10.4)); panel(B, (0, 7.8, 44.2), (1, 0, 0), (0, 0, 1), 71.5, 47.4, 2.6, 1.0, GO, mt, glass=gl, fw=1.8, gcol=hx("#1F5F6C"), n=3, bev=0.5)
    for x in (-24, 0, 24): grab(B, lambda: slats(B, -8, 8, 30, 58, 0, 6, mul(BZ, 0.8), mt, 0.6), T(x, 12.9, 0))
    for r in range(2):                                                                                                                  # six record plates: a gilt frame, a lit field, a champion's ball in relief, the name lines under it
        for c in range(3):
            x, z = -21 + c * 21, 54.6 - r * 19.6; panel(B, (x, 7.2, z), (1, 0, 0), (0, 0, 1), 17.6, 16.0, 1.6, 0.9, GO, mt, glass=gl, fw=0.9, gcol=hx("#BDF2F2") if (r + c) % 2 == 0 else hx("#8FDDE2"), n=3, bev=0.25); F = fr((x, 7.0, z + 1.7), (0, -1, 0))
            for a0, col in ((0.0, hx("#DC3A2E")), (pi, hx("#F4F2EC"))):                                                                   # (two half discs, domed)
                o = B.bm.verts.new(F @ Vector((0, 0, 1.0))); rim = [[B.bm.verts.new(F @ Vector((math.cos(a0 + pi * k / 9) * q, -math.sin(a0 + pi * k / 9) * q * -1, h))) for k in range(10)] for q, h in ((3.2, 0.75), (4.7, 0.0))]
                fs = [B.bm.faces.new([o, rim[0][k], rim[0][k + 1]]) for k in range(9)] + [B.bm.faces.new([rim[0][k], rim[1][k], rim[1][k + 1], rim[0][k + 1]]) for k in range(9)]; paint(B, fs, col, mt, U, 1.2)
            rbeam(B, (x, 6.35, z + 1.7), (9.5, 1.4, 0.9), 0.1, INK, mt, "x", 0.05, U, 0); turned(B, [(1.5, 0), (1.5, 0.5), (1.0, 0.55), (0.95, 0.9), (0.001, 1.0)], 14, lambda i, k: INK if k < 2 else WHITE, mt, fr((x, 5.75, z + 1.7), (0, -1, 0)))
            decal(B, (x, 6.98, z - 5.2), (1, 0, 0), (0, 0, 1), 12.5, 3.0, 1, dc, crop=(0.06, 0.52, 0.94, 0.9))
    rbeam(B, (0, 6.4, 22.4), (62, 1.0, 1.5), 0.3, hx("#F0CC72"), mt)
    for s in (-1, 1):                                                                                                                  # the data cabinets: rounded cases, a framed door with three lamp fields behind glass, a louvred foot, a gilt cap
        for k in range(4):
            a = s * (0.16 + 0.17 * k); M = T(s * (52 + k * 17.0), 12 - k * 6.0 - (k * k) * 0.8, 0) @ Rz(a)
            def cab():
                stack(B, [(7.9, 6.7, 1.2, 0.2), (7.9, 6.7, 1.2, 4.2), (8.2, 7.0, 1.5, 5.2), (8.2, 7.0, 1.5, 62.0), (7.6, 6.4, 1.3, 63.2)], lambda c, n: hx("#262E36") if c.z < 4.6 else SL, mt, 1, U); stack(B, [(7.9, 6.7, 1.3, 63.0), (8.7, 7.5, 1.6, 63.8), (8.7, 7.5, 1.6, 65.2), (7.9, 6.7, 1.3, 66.3)], mul(SL, 1.35), mt, 1, U); grab(B, lambda: ring(B, loop_pts(8.25, 7.05, 1.5, 0, 1), 0.32, GO, mt, 3), T(0, 0, 62.4))
                panel(B, (0, -7.0, 37.8), (1, 0, 0), (0, 0, 1), 13.6, 45.0, 1.6, 0.7, mul(SL, 1.5), mt, glass=mt, fw=0.9, gcol=hx("#12181E"), n=2, bev=0.25)
                for j in range(3): decal(B, (0, -7.16, 52.0 - j * 14.4), (1, 0, 0), (0, 0, 1), 11.4, 13.6, 3, dc, crop=((0, 0, 1, 1), (1, 0, 0, 1), (0, 1, 1, 0))[(j + k + (s > 0)) % 3]); rbeam(B, (0, -7.35, 44.8 - j * 14.4), (11.8, 0.5, 0.55), 0.1, mul(SL, 1.5), mt, "x", 0.05, U, 0) if j < 2 else None
                for j in range(4): prism(B, [(-5.8, 7.2 + j * 1.75), (5.8, 7.2 + j * 1.75), (5.8, 8.2 + j * 1.75), (-5.8, 8.2 + j * 1.75)], -7.7, -6.8, 0.2, mul(SL, 0.7), mt)
                handle(B, (5.9, -7.6, 34), (5.9, -7.6, 40), (0, -0.9, 0), 0.3, GO, mt, 4); rbeam(B, (0, -7.75, 60.7), (4.6, 0.3, 0.9), 0.1, TE, mt, "x", 0.05, U, 0)
                for x in (-3.5, 3.5): turned(B, [(2.2, 66.2), (2.2, 66.9), (1.7, 67.0), (1.6, 66.5), (0.001, 66.5)], 10, lambda i, q: INK if q > 2 else mul(SL, 1.5), mt, T(x, 0, 0))
            grab(B, cab, M)
    N = 14; CV = [(-28.5 + 57 * k / N, -1.8 * (1 - ((k / N - 0.5) * 2) ** 2)) for k in range(N + 1)]                                       # the operator's desk: one curved marble front, a sloped slate top with key banks, two screens on arms
    def deskrow(x, b, prof): return [(x * q, y + b * w, z) for q, y, z, w in prof]
    loft(B, [deskrow(x, b, ((0.97, -13.2, 0, 1), (0.97, -13.2, 1.8, 1), (0.93, -11.6, 2.6, 1), (0.95, -11.8, 10.0, 1), (0.99, -14.0, 12.6, 1), (0.99, -14.0, 13.4, 1), (0.97, -3.0, 14.8, 0), (0.97, -2.6, 14.0, 0), (0.93, -3.4, 0, 0))) for x, b in CV], lambda c, n: MB if c.z < 12.8 else SL, st, sharp=0.6)
    swept(B, [(x * 0.985, -14.05 + b, 12.7) for x, b in CV], 0.35, GO, mt, 5, 1); swept(B, [(x * 0.95, -13.3 + b, 2.2) for x, b in CV], 0.35, GO, mt, 5, 1)
    TL = math.atan2(1.4, 11.0)
    for k in range(5): x = -20.8 + k * 10.4; grab(B, lambda: panel(B, (0, 0, 0), (1, 0, 0), (0, 0.98, 0.18), 7.6, 6.4, 0.6, 0.35, TE if k % 2 == 0 else hx("#FFDFA0"), mt, glass=gl, fw=0.45, gcol=TE if k % 2 == 0 else hx("#FFDFA0"), n=2), T(x, -10.0 - 1.5 * (1 - (x / 28) ** 2), 13.95))
    for k in range(5):
        for j in range(3): x = -20.8 + k * 10.4; rbeam(B, (x, -12.0 + j * 2.1 - 1.5 * (1 - (x / 28) ** 2), 13.95 + 0.27 * j), (6.4, 1.3, 0.5), 0.12, (hx("#F4F0E4"), SL, GO)[j], mt, "x", 0.05, U, 0)
    for s in (-1, 1):
        swept(B, [(s * 14, -3.4, 14.0), (s * 14, -2.6, 16.5), (s * 14, -3.8, 18.6)], 0.7, GO, mt, 7, 2)
        grab(B, lambda: (panel(B, (0, -0.5, 0), (1, 0, 0), (0, 0, 1), 14.4, 9.4, 1.2, 0.7, SL, mt, glass=mt, fw=0.7, gcol=INK, n=3), decal(B, (0, -0.66, 0), (1, 0, 0), (0, 0, 1), 12.6, 7.7, 6 if s > 0 else 1, dc), stack(B, [(7.0, 0.5, 0.4, -4.5), (7.0, 0.5, 0.4, 4.5)], mul(SL, 0.8), mt, 1)), T(s * 14, -4.6, 18.9) @ Rz(s * 0.12) @ Rx(-0.12))
        lathe(B, [(3.3, 0), (3.3, 1.6), (2.7, 2.4), (2.5, 12.0), (3.1, 13.2), (3.2, 14.2), (2.0, 15.0), (1.0, 15.4), (1.2, 16.6), (0.001, 17.4)], 16, lambda i, k: GO if k in (1, 4, 7, 8) else MB, st, c=(s * 30.6, -7.0, 0), uvu=3, uvv=U)      # a marble newel at each end of the desk
    B.finish("lib_fame_mainframe_ms3", ao=0.26, top=0.20, bounce=0.05)

@model
def lib_j1_cart_ms3():   # x +-5.50, y +-16.00, z 0 .. 9.56 (runs along Y on its own bit of track, rails at x +-3.5)
    B = Builder(); wd, mt, ru, st = mats(B, "wood", "metal", "rusty", "stone"); K[0] = 0.7; rnd = random.Random(SEEDMS + 23); BD = hx("#A2553A"); SN = hx("#E3CBA0")
    for k in range(8): baulk(B, (-5.4 + rnd.uniform(-0.1, 0.1), -14.2 + k * 4.06, 0.42), (5.4, -14.2 + k * 4.06 + rnd.uniform(-0.25, 0.25), 0.42), 1.25, 1.2, mul(OAKD, rnd.uniform(0.9, 1.2)), wd, k, 0.72)
    for s in (-1, 1):                                                                                                                  # flat-bottomed rail: foot, web, head; spikes and a fish plate
        Q = [(-0.55, 0.78), (0.55, 0.78), (0.5, 0.92), (0.14, 1.0), (0.14, 1.42), (0.32, 1.48), (0.32, 1.78), (-0.32, 1.78), (-0.32, 1.48), (-0.14, 1.42), (-0.14, 1.0), (-0.5, 0.92)]
        loft(B, [[(s * 3.5 + x, y, z) for x, z in Q] for y in (-16, 16)], lambda c, n: CHROME if n.z > 0.8 and c.z > 1.6 else hx("#6E5044"), mt, sharp=0.6)
        for k in range(0, 8): bolt(B, (s * 4.0, -14.2 + k * 4.06, 0.82), (0, 0, 1), 0.24, IRON, mt)
    def ringr(hw, hd, z, r=0.9): return [(x, y, z) for x, y in tube(hw, hd, r, 2)]
    loft(B, [ringr(2.9, 4.2, 2.9), ringr(3.3, 4.7, 3.4), ringr(4.15, 5.5, 7.2), ringr(4.3, 5.65, 7.5), ringr(4.3, 5.65, 7.85), ringr(3.95, 5.3, 7.85), ringr(3.7, 5.0, 6.4)], lambda c, n: mul(BD, 0.6) if c.z > 6.4 and n.z > -0.5 and max(abs(c.x) / 4, abs(c.y) / 5.4) < 0.98 else BD, ru, (True, True), 0.06, 0.6)
    for y in (-3.4, 0, 3.4):                                                                                                           # pressed ribs up the sides, a riveted band, buffers and a coupling
        for s in (-1, 1): strut(B, (s * 3.35, y, 3.3), (s * 4.3, y, 7.4), 0.35, 0.7, 0.1, mul(BD, 0.82), mt)
    for s in (-1, 1):
        strut(B, (0, s * 4.7, 3.4), (0, s * 5.62, 7.3), 0.7, 0.35, 0.1, mul(BD, 0.82), mt); rbeam(B, (0, s * 5.4, 2.7), (4.6, 1.3, 0.9), 0.2, GRAPH, mt); swept(B, [(-0.45, s * 6.0, 2.7), (-0.4, s * 7.1, 2.6), (0.4, s * 7.1, 2.6), (0.45, s * 6.0, 2.7)], 0.17, STEEL, mt, 5, 2); handle(B, (-1.8, s * 5.7, 6.9), (1.8, s * 5.7, 6.9), (0, s * 0.55, 0.1), 0.17, IRON, mt, 5)
        rbeam(B, (s * 2.3, 0, 2.6), (0.7, 11.2, 0.8), 0.15, GRAPH, mt, "y", 0.1)
        for y in (-3.6, 3.6): spoked(B, T(s * 3.5, y, 3.45) @ Rx(pi / 2) @ Rz(0) if False else T(s * 3.55, y, 3.42) @ Ry(-s * pi / 2), 1.62, GRAPH, mt, 5, flange=0.36, w=0.72); knob(B, (s * 4.0, y, 3.42), (s, 0, 0), 0.5, 0.35, BRASS, mt, 8)
    for y in (-3.6, 3.6): rod(B, (-3.6, y, 3.42), (3.6, y, 3.42), 0.3, 7, STEEL, mt)
    for k, (x, y, r) in enumerate(((-1.9, -3.1, 1.6), (1.4, -3.4, 1.7), (-0.3, -0.9, 1.9), (2.2, -0.2, 1.4), (-2.3, 1.1, 1.5), (0.8, 2.0, 1.8), (-1.2, 3.6, 1.5), (2.2, 3.7, 1.3), (0.2, 0.6, 1.5))): rock(B, (x, y, 7.3 + (1.0 if k == 8 else 0)), (r, r * 0.9, r * 0.78), mul(SN, rnd.uniform(0.86, 1.04)), st, k * 2.3, 1)
    for k in range(6): rock(B, (rnd.uniform(-4.6, 4.6), rnd.uniform(-14, 14), 0.2), (0.6, 0.5, 0.4), SN, st, 30 + k, 1)
    B.finish("lib_j1_cart_ms3", ao=0.30, top=0.28, bounce=0.05)


# ---- far versions: the same pictures, a share of the triangles (drawn by assets/PieceLod when the piece stands far off) -----------
def farther(name, ratio):
    base = MODELS[name]
    def go():
        base(); ob = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]; bpy.context.view_layer.objects.active = ob; ob.select_set(True); m = ob.modifiers.new("far", "DECIMATE"); m.ratio = ratio; bpy.ops.object.modifier_apply(modifier="far")
    go.__name__ = name; MODELS[name.replace("_ms3", "_lod_ms3")] = go


# ==== set 5 =============================================================================================================
CANV, CANVD, OLIVE = hx("#B59E74"), hx("#6B5B42"), hx("#6E7350")
def sheet(B, P0, nu, nv, col, mi, lin=None, gap=0.16, s=0.06, sharp=1.2, flip=False):
    """a hanging or stretched cloth: P(u, v) over a grid; lin = the colour of its other side (a second skin a hair behind)"""
    P = (lambda u, v: P0(1 - u, v)) if flip else P0
    G = [[Vector(P(i / nu, j / nv)) for j in range(nv + 1)] for i in range(nu + 1)]
    for back in ((False, True) if lin else (False,)):
        V = []
        for i in range(nu + 1):
            row = []
            for j in range(nv + 1):
                p = G[i][j]
                if back: a = G[min(i + 1, nu)][j] - G[max(i - 1, 0)][j]; b = G[i][min(j + 1, nv)] - G[i][max(j - 1, 0)]; n = a.cross(b); p = p - n.normalized() * gap if n.length > 1e-6 else p
                row.append(B.bm.verts.new(p))
            V.append(row)
        fs = []
        for i in range(nu):
            for j in range(nv):
                q = [V[i][j], V[i + 1][j], V[i + 1][j + 1], V[i][j + 1]]; fs.append(B.bm.faces.new(q[::-1] if back else q))
        paint(B, fs, lin if back else col, mi, s, sharp)
def netting(B, P, n, m, w, col, mi):
    """a knotted net over the surface P(u, v): flat cords running both ways on the slant, n meshes wide and m high"""
    for d in (1, -1):
        for k in range(n + m):
            pts = []
            for j in range(m + 1):
                u = (k - m + j) / n if d > 0 else (k - j + 0.0) / n
                if -1e-6 <= u <= 1 + 1e-6: pts.append(Vector(P(min(1, max(0, u)), j / m)))
            for a, b in zip(pts, pts[1:]):
                t = (b - a).normalized(); o = t.cross(Vector((0, 1, 0)) if abs(t.y) < 0.9 else Vector((1, 0, 0)))
                if o.length < 1e-4: continue
                o = o.normalized() * w; f = B.bm.faces.new([B.bm.verts.new(p) for p in (a - o, b - o, b + o, a + o)]); paint(B, [f], col, mi, 0.1)
def stave(B, a, b, r0, r1, col, mi, seed, seg=7, ends=CREAM):
    """a barked pole: not quite straight, not quite round, its cut ends pale"""
    a, b = Vector(a), Vector(b); F = fr(a, b - a); L = (b - a).length; rows = []; N = 4 if L > 12 else 3
    for k in range(N):
        t = k / (N - 1); r = r0 + (r1 - r0) * t; bx, by = [0.35 * r * noise.noise(Vector((t * 2.3, seed, q))) * (1 if 0 < k < N - 1 else 0) for q in (0, 5)]
        rows.append([F @ Vector((bx + math.cos(i / seg * tau) * r * (1 + 0.14 * noise.noise(Vector((i * 1.7, seed, t)))), by + math.sin(i / seg * tau) * r * (1 + 0.14 * noise.noise(Vector((i * 1.7, t, seed)))), L * t)) for i in range(seg)])
    fs = loft(B, rows, col, mi, s=0.06, sharp=1.1); grain(B, fs)
    for f in fs[-2:]: B.facecol[f] = mul(ends, 0.8)
    return fs
def lash(B, c, d, r, col, mi, h=0.9, n=2):
    """a rope lashing: a few turns round a joint"""
    F = fr(c, d)
    for k in range(n): torus(B, F @ Vector((0, 0, (k - (n - 1) / 2) * h / n)), r, 0.22, 7, 3, mul(ROPEC, 0.9 + 0.1 * (k % 2)), mi, F.to_3x3().to_4x4()) if False else turned(B, [(r * 0.92, -h / 2 / n), (r * 1.12, 0), (r * 0.92, h / 2 / n)], 8, mul(ROPEC, 0.9 + 0.12 * (k % 2)), mi, F @ T(0, 0, (k - (n - 1) / 2) * h / n))
def peg(B, x, y, sx, col, mi): strut(B, (x, y, -0.2), (x + sx * 0.7, y, 1.8), 0.55, 0.55, 0.1, col, mi, 0.07, 0.05)
def airholes(B, x, y, z, d, up, n, gap, mt, r=0.62, light=False):
    d = Vector(d).normalized(); u = Vector(up).cross(d)
    if light:
        for k in range(n): turned(B, [(r * 1.35, 0.03), (r, 0.14), (0.001, 0.05)], 10, lambda i, q: IRON if q < 1 else hx("#17130F"), mt, fr(Vector((x, y, z)) + u * (k - (n - 1) / 2) * gap, d))
        return
    for k in range(n): turned(B, [(r * 1.35, 0), (r * 1.25, 0.18), (r, 0.2), (r * 0.9, 0.03), (0.001, 0.03)], 13, lambda i, q: IRON if q < 2 else hx("#17130F"), mt, fr(Vector((x, y, z)) + u * (k - (n - 1) / 2) * gap, d))

@model
def lib_camp1_cargo_ms3():   # x -13.23 .. 12.03, y -5.28 .. 6.59, z -0.15 .. 20.77 (three crates a POKeMON fits in, a net thrown over the top one)
    B = Builder(); wd, mt, cl = mats(B, "wood", "metal", "cloth"); K[0] = 0.6; CR = hx("#B98B55")
    for k, (x, y, z, w, d, h, r) in enumerate(((-7, 0.3, 0, 11.4, 9.8, 9.4, 0.05), (6, 1, 0, 10.6, 9.6, 8.4, -0.12), (-1, 0.6, 9.9, 9.8, 8.8, 7.6, 0.2))):
        plank_crate(B, x, y, z, w, d, h, wd, mt, 110 + k, mul(CR, (1, 0.93, 1.06)[k]), r)
        def fit():
            airholes(B, 0, -d / 2 - 0.02, h * 0.66, (0, -1, 0), (0, 0, 1), 3, w * 0.21, mt); airholes(B, w / 2 + 0.02, 0, h * 0.66, (1, 0, 0), (0, 0, 1), 2, d * 0.24, mt); airholes(B, -w / 2 - 0.02, 0, h * 0.66, (-1, 0, 0), (0, 0, 1), 2, d * 0.24, mt)
            for s in (-1, 1): ring(B, [(s * w * 0.31, a, h / 2 + 0.3 + b) for a, b in tube(d / 2 + 0.12, h / 2 + 0.26, 0.3, 0)], 0.24, hx("#8A3E2A"), mt, 4); rbeam(B, (s * w * 0.31, -d / 2 - 0.3, h * 0.30), (1.1, 0.35, 0.9), 0.1, IRON, mt, "z", 0.05, 0.03, 0)      # the hoops with their buckles
        grab(B, fit, T(x, y, z) @ Rz(r))
    NP = lambda u, v: (-1 + (u - 0.5) * 10.9, 0.6 + (v - 0.5) * 10.2, 18.35 + 1.7 * math.sin(pi * u) ** 0.6 * math.sin(pi * v) ** 0.6 * (0.8 + 0.35 * noise.noise(Vector((u * 4, v * 4, 2)))) - 3.4 * max(0, abs(u - 0.5) * 2 - 0.80) * 3 - 3.0 * max(0, abs(v - 0.5) * 2 - 0.80) * 3)
    sheet(B, NP, 6, 5, OLIVE, cl, None, sharp=2); netting(B, lambda u, v: Vector(NP(u, v)) + Vector((0, 0, 0.16)), 6, 5, 0.11, mul(ROPEC, 0.95), cl)
    B.finish("lib_camp1_cargo_ms3", ao=0.34, top=0.26, bounce=0.04)

@model
def lib_camp1_tent_ms3():   # x +-18.30, y -34.08 .. 18.10, z -0.20 .. 19.00 (open to -Y under its awning)
    B = Builder(); cl, wd, mt = mats(B, "cloth", "wood", "metal"); K[0] = 0.7; y0, y1, W, H = -17.0, 17.0, 11.0, 17.0; rnd = random.Random(SEEDMS + 52)
    def side(s):
        def P(u, v):                                                                                                                    # the roof: hangs between the ridge and the pegs, sinks between the ropes
            y = y0 + (y1 - y0) * u; q = 1 - v; sag = 1.1 * math.sin(pi * v) * (0.75 + 0.35 * math.cos(u * tau * 2)); x = W * v - sag * 0.75; z = H * q - sag * 0.55 - 0.55 * math.sin(pi * u) * q
            return (s * (x + 0.05), y, max(0.0, z) + 0.05)
        return P
    for s in (-1, 1): sheet(B, side(s) if s > 0 else (lambda u, v: side(-1)(1 - u, v)), 8, 5, CANV if s < 0 else mul(CANV, 0.9), cl, CANVD, flip=True)
    for k in range(4):                                                                                                                  # patches sewn on, a seam rope along the ridge
        s = (-1, 1, -1, 1)[k]; u, v = (0.22, 0.55, 0.72, 0.30)[k], (0.45, 0.62, 0.30, 0.35)[k]; c = [Vector(side(s)(u + a, v + b)) for a, b in ((-0.05, -0.09), (0.05, -0.08), (0.055, 0.09), (-0.045, 0.08))]; n = (c[1] - c[0]).cross(c[3] - c[0]).normalized(); n = n if n.x * s > 0 else -n; B.quad([tuple(p + n * 0.12) for p in (c if s < 0 else c[::-1])], (OLIVE, hx("#94603E"), mul(CANV, 0.7), OLIVE)[k], cl)
    BK = lambda u, v: ((u - 0.5) * 2 * W * v * 0.98, y1 + 0.35 * math.sin(pi * v), (H - 0.3) * (1 - v) + 0.05); sheet(B, lambda u, v: BK(1 - u, v), 4, 4, mul(CANV, 0.84), cl, CANVD, flip=True)
    for s in (-1, 1):                                                                                                                  # the front: two flaps, one tied back in a roll, the other hanging loose
        inn = 1.0 if s < 0 else 5.2
        F = lambda u, v, s=s, inn=inn: (s * ((inn * v ** 0.7) * (1 - u) + W * v * 0.98 * u), y0 - (0.8 if s > 0 else 0.25) * math.sin(pi * u) * v, (H - 0.3) * (1 - v) + 0.06); sheet(B, (lambda u, v, F=F: F(1 - u, v)) if s < 0 else F, 4, 4, mul(CANV, 0.95), cl, CANVD, flip=True)
    pipe(B, [(5.4, y0 - 0.6, 0.2), (4.7, y0 - 0.9, 4.2), (3.6, y0 - 0.9, 8.0), (1.0, y0 - 0.4, 15.6)], [0.9, 0.55, 0.85, 0.25], mul(CANV, 1.08), cl, 7, 2); lash(B, (4.6, y0 - 0.9, 4.4), (-0.2, 0, 1), 0.65, None, cl, 0.8, 1)
    B.quad([(-W * 0.9, y0 + 0.6, 0.05), (W * 0.9, y0 + 0.6, 0.05), (W * 0.9, y1 - 0.5, 0.05), (-W * 0.9, y1 - 0.5, 0.05)], hx("#4A3D2C"), cl); sheet(B, lambda u, v: (-7 + u * 5.6, -9 + v * 17, 0.5 + 0.9 * math.sin(pi * u) ** 0.5 + (0.6 if v > 0.85 else 0)), 3, 4, hx("#8E4A38"), cl)      # the floor, a bed made up inside
    for y in (y0 - 0.55, y1 + 0.6): stave(B, (0, y, -0.2), (0.1, y, H + 1.9), 0.62, 0.5, OAKD, wd, y)
    stave(B, (0, y0 - 1.0, H + 0.45), (0, y1 + 1.0, H + 0.45), 0.45, 0.42, OAKD, wd, 3.3)
    for y in (y0 - 0.55, y1 + 0.6): lash(B, (0, y, H + 0.45), (0, 1, 0.3), 0.72, None, cl, 0.9, 2)
    AW = lambda u, v: ((u - 0.5) * (12.4 + 7.0 * v), y0 - 12.2 * v, 12.4 - 1.5 * v - 1.5 * math.sin(pi * v) * math.sin(pi * u) - 0.3 * math.sin(pi * u) * v); sheet(B, lambda u, v: AW(1 - u, v), 6, 4, mul(CANV, 1.05), cl, CANVD)                                # the awning, its scalloped hem
    for k in range(6):
        a, b = Vector(AW(k / 6, 1)), Vector(AW((k + 1) / 6, 1)); f = B.bm.faces.new([B.bm.verts.new(p) for p in (a, b, b * 0.8 + a * 0.2 + Vector((0, -0.1, -1.3)), (a + b) / 2 + Vector((0, -0.1, -1.7)), a * 0.8 + b * 0.2 + Vector((0, -0.1, -1.3)))]); paint(B, [f], (hx("#8A3E2A"), mul(CANV, 1.05))[k % 2], cl, 0.06)
    for s in (-1, 1):
        stave(B, (s * 9.2, y0 - 12.2, -0.2), (s * 9.5, y0 - 12.2, 11.7), 0.5, 0.4, OAK, wd, s + 7); swept(B, [(s * 9.5, y0 - 12.2, 11.2), (s * 12.0, y0 - 14.4, 5.2), (s * 14.2, y0 - 16.7, 0.8)], 0.14, ROPEC, cl, 4, 1); peg(B, s * 14.0, y0 - 16.7, s * -0.4, OAKD, wd)
        for y in (-13.0, -2.0, 13.0): a = Vector(side(s)((y - y0) / 34, 0.45)); swept(B, [tuple(a), (s * 13.6, y, a.z * 0.42), (s * 17.8, y, 0.9)], 0.14, ROPEC, cl, 4, 1); peg(B, s * 17.4, y, s * 0.6, OAKD, wd)
    plank_crate(B, -6.4, y0 - 6.2, 0, 5.0, 5.0, 4.4, wd, mt, 131, hx("#B98B55"), 0.15)                                                   # under it: a crate with a lantern on it, a rolled blanket, a kettle
    turned(B, [(0.8, 0), (0.8, 0.3), (0.55, 0.45), (0.62, 1.5), (0.5, 1.8), (0.2, 2.1), (0.001, 2.15)], 9, lambda i, k: AMBER if k in (2, 3) else IRON, mt, T(-6.4, y0 - 6.2, 4.95)); swept(B, [(-7.1, y0 - 6.2, 6.4), (-6.4, y0 - 6.2, 8.0), (-5.7, y0 - 6.2, 6.4)], 0.1, IRON, mt, 4, 2)
    turned(B, [(0.001, -3.6), (0.7, -3.55), (1.25, -3.4), (1.3, 0), (1.25, 3.4), (0.7, 3.55), (0.001, 3.6)], 10, lambda i, k: hx("#7A6B4A") if k in (0, 5) else hx("#8C7A54"), cl, T(5, y0 - 5, 1.2) @ Ry(pi / 2))
    for x in (3.2, 6.8): turned(B, [(1.34, -0.25), (1.42, 0), (1.34, 0.25)], 10, hx("#5A3A26"), cl, T(x, y0 - 5, 1.2) @ Ry(pi / 2))
    B.finish("lib_camp1_tent_ms3", ao=0.30, top=0.24, bounce=0.05)

@model
def lib_camp1_rack_ms3():   # x +-13.00, y -2.20 .. 5.00, z -0.50 .. 24.00
    B = Builder(); wd, mt, cl = mats(B, "wood", "metal", "cloth"); K[0] = 0.8
    for s in (-1, 1):
        stave(B, (s * 12, 0, -0.4), (s * 11.8, 0.1, 20.4), 0.85, 0.7, OAKD, wd, s + 2); stave(B, (s * 11.9, 0.3, 8.6), (s * 12.1, 4.7, 0.0), 0.5, 0.5, OAKD, wd, s + 5)
        for z in (10, 18): lash(B, (s * 11.9, 0, z), (0, 0.3, 1) if z < 12 else (0.4, 0, 1), 1.0, None, cl, 1.2, 2)
    stave(B, (-13, -0.5, 18), (13, -0.5, 18.2), 0.6, 0.5, OAK, wd, 9.0); stave(B, (-13, -0.5, 10.1), (13, -0.5, 9.9), 0.55, 0.5, OAK, wd, 13.0)
    for k in range(3):                                                                                                                  # catch poles: a steel tube with a grip, a cable noose at the tip
        a, b = Vector((-8.6 + k * 4.6, 3.6, 0)), Vector((-7.4 + k * 4.6, -0.9, 20.6)); rod(B, a, b, 0.3, 7, STEEL, mt, caps=True); d = b - a
        pipe(B, [a + d * 0.10, a + d * 0.2, a + d * 0.3], [0.45, 0.52, 0.45], hx("#8A3E2A") if k % 2 else INK, mt, 7, 1); turned(B, [(0.5, 0), (0.62, 0.3), (0.5, 0.9), (0.001, 1.0)], 8, BRASS, mt, fr(b - d.normalized() * 0.6, d))
        ring(B, [(b.x + math.sin(q / 14 * tau) * 1.45, b.y - 0.15 + 0.1 * math.cos(q), b.z + 1.75 + math.cos(q / 14 * tau) * 1.65) for q in range(14)], 0.17, mul(ROPEC, 0.95), cl, 4)
    for x0, w, h, c in ((2.6, 8.4, 12.2, OLIVE), (-5.0, 6.0, 8.2, mul(ROPEC, 0.85))):                                                     # nets thrown over the top rail, their hems weighted
        NP = lambda u, v, x0=x0, w=w, h=h: (x0 + u * w + 0.5 * math.sin(v * 5 + x0) * v, -1.15 - 0.55 * math.sin(pi * min(1, v * 1.4)) - 0.35 * math.sin(u * 9), 18.5 - h * v - 1.2 * math.sin(pi * u) * v); netting(B, NP, 7, 8, 0.13, c, cl)
        rail(B, [NP(q / 6, 0) for q in range(7)], 0.2, ROPEC, cl, 4); rail(B, [NP(q / 6, 1) for q in range(7)], 0.17, ROPEC, cl, 4)
        for q in range(4): ball(B, NP(q / 3, 1.02), 0.36, IRON, mt)
    for x in (-10.0, 10.2):                                                                                                             # coils of rope on their pegs, a snap hook hanging from one
        rod(B, (x, -0.2, 8.9), (x, -2.0, 9.2), 0.28, 6, OAKD, wd, caps=True)
        rope(B, [(x + math.sin(k / 9 * tau) * (1.75 + 0.05 * (k % 3)), -1.3 - 0.018 * k, 7.2 + math.cos(k / 9 * tau) * 2.0) for k in range(24)], 0.26, cl, sub=1, seg=5)
    stack(B, [(1.6, 1.0, 0.3, 0), (1.75, 1.15, 0.35, 0.3), (1.75, 1.15, 0.35, 2.1), (1.55, 0.95, 0.3, 2.4)], hx("#6E7350"), mt, 1, off=(8.0, 2.6)); handle(B, (7.2, 2.6, 2.3), (8.8, 2.6, 2.3), (0, 0, 0.7), 0.15, INK, mt, 4)                       # a tin of bait at its foot
    B.finish("lib_camp1_rack_ms3", ao=0.28, top=0.24, bounce=0.05)

@model
def lib_camp1_watchtower_ms3():   # x -11.18 .. 11.15, y -12.30 .. 10.97, z -0.15 .. 62.00 (deck top 34.8, the ladder up the front)
    B = Builder(); wd, cl, mt, st = mats(B, "wood", "cloth", "metal", "stone"); K[0] = 0.6; H = 34.0; rnd = random.Random(SEEDMS + 54); TB, TD = hx("#A07848"), hx("#76522F")
    at = lambda sx, sy, z: Vector((sx, sy, 0)) * (9.0 - 3.0 * z / 36) + Vector((0, 0, z)); C4 = ((-1, -1), (1, -1), (1, 1), (-1, 1))
    for k, (sx, sy) in enumerate(C4):
        stave(B, at(sx, sy, -0.1), at(sx, sy, H + 0.4), 1.25, 1.0, TB, wd, k * 3.1, 7); rock(B, (sx * 9.2, sy * 9.2, 0.1), (1.7, 1.5, 1.0), hx("#9A8D78"), st, k + 3, 1)
        a, b = C4[k], C4[(k + 1) % 4]; out = Vector((a[0] + b[0], a[1] + b[1], 0)).normalized() * 0.9
        for z0, z1 in ((4, 17), (18, 31)): strut(B, at(*a, z0) + out, at(*b, z1) + out, 0.85, 0.6, 0.1, TD, wd, 0.06, 0.05); strut(B, at(*b, z0) + out * 1.5, at(*a, z1) + out * 1.5, 0.85, 0.6, 0.1, mul(TD, 1.12), wd, 0.06, 0.05)
        strut(B, at(*a, 17.5) + out, at(*b, 17.5) + out, 0.9, 0.7, 0.1, TB, wd, 0.06, 0.05); lash(B, at(*a, 17.5), at(*a, 20) - at(*a, 15), 1.3, None, cl, 1.4, 2); strut(B, at(*a, H - 1.2) + out * 0.6, at(*b, H - 1.2) + out * 0.6, 1.0, 1.2, 0.1, TD, wd, 0.06, 0.05)
    for k in range(7): rbeam(B, (-7.2 + k * 2.4, rnd.uniform(-0.15, 0.15), H + 0.3 + rnd.uniform(-0.05, 0.05)), (2.25, 17 + rnd.uniform(-0.3, 0.3), 0.9), 0.1, mul(PINE, rnd.uniform(0.75, 0.98)), wd, "y", 0.05, 0.05, 0)
    for k, (sx, sy) in enumerate(C4):
        stave(B, (sx * 8, sy * 8, H - 0.5), (sx * 7.9, sy * 7.9, H + 14.3), 0.72, 0.6, TB, wd, k * 2.3 + 1, 6); a, b = C4[k], C4[(k + 1) % 4]
        for z in (H + 3.9, H + 7.4):
            if not (k == 0 and z < H + 5): stave(B, (a[0] * 8.3, a[1] * 8.3, z), (b[0] * 8.3, b[1] * 8.3, z + 0.15), 0.42, 0.38, TD, wd, k + z, 6)
        lash(B, (sx * 8, sy * 8, H + 7.4), (0, 0, 1), 0.95, None, cl, 0.9, 1)
    SC = [(hx("#8A3E2A"), CANV)[q] for q in (0, 1)]                                                                                      # a hide shield tied to the front rail, the roof: canvas sagging between the ribs, a red hem
    sheet(B, lambda u, v: (3.2 + u * 4.4, -8.75 - 0.3 * math.sin(pi * u), H + 7.6 - v * 6.4 - 0.5 * math.sin(pi * u) * v), 3, 3, OLIVE, cl)
    for k in range(4):
        def P(u, v, k=k):
            a = pi / 4 * (2 * k - 1) + u * pi / 2 - pi / 2; e = 1 / max(abs(math.cos(a)), abs(math.sin(a))); r = 10.9 * v * e; return (math.cos(a) * r, math.sin(a) * r, H + 21.2 - 7.4 * v ** 0.85 - 0.8 * math.sin(pi * u) * v - 0.3 * math.sin(pi * v))
        sheet(B, lambda u, v: P(u, max(0.02, v)), 4, 4, mul(CANV, (1, 0.92, 0.85, 0.92)[k]), cl, CANVD, flip=True)
        for q in range(4):
            a, b = Vector(P(q / 4, 1)), Vector(P((q + 1) / 4, 1)); f = B.bm.faces.new([B.bm.verts.new(p) for p in (a, b, b * 0.75 + a * 0.25 + Vector((0, 0, -1.3)), a * 0.75 + b * 0.25 + Vector((0, 0, -1.3)))][::-1]); paint(B, [f], SC[q % 2], cl, 0.06)
        a = pi / 4 + k * pi / 2; rod(B, pol(a, 11.0, H + 13.7), (0, 0, H + 20.9), 0.32, 5, TD, wd)
    rod(B, (0, 0, H + 20.0), (0, 0, 62.0), 0.32, 6, IRON, mt, caps=True); ball(B, (0, 0, 61.6), 0.5, BRASS, mt)
    sheet(B, lambda u, v: (0.3 + u * 7.2, -0.3 * math.sin(u * 6) * (u + 0.2), H + 27.2 - (v - 0.5) * -2.9 * (1 - u * 0.92) - 1.4 * u * u), 5, 2, hx("#B5432E"), cl)
    turned(B, [(0.001, 3.0), (0.5, 2.95), (0.95, 2.4), (1.15, 1.2), (1.75, 0.2), (1.9, 0.0), (1.6, 0.0), (1.1, 0.9), (0.001, 2.2)], 12, lambda i, k: BRASS if k < 6 else mul(BRASS, 0.5), mt, T(3, -3, H + 9.2)); rod(B, (3, -3, H + 12.0), (2.2, -2.2, H + 18.6), 0.16, 4, IRON, mt); ball(B, (3, -3, H + 9.2), 0.45, IRON, mt); swept(B, [(3, -3, H + 9.0), (3.1, -3, H + 6), (2.9, -3, H + 3.2)], 0.13, ROPEC, cl, 4, 1)
    for s in (-1, 1): stave(B, (s * 2.4, -12.0, -0.1), (s * 2.3, -6.9, H + 3.4), 0.42, 0.38, PINE, wd, s + 11, 6)
    for k in range(1, 11): t = k / 11; y = -12.0 + 5.1 * t * (H + 1) / (H + 3.4); stave(B, (-2.9, y - 0.2, t * (H + 1)), (2.9, y - 0.2, t * (H + 1) + rnd.uniform(-0.15, 0.15)), 0.28, 0.28, TD, wd, k, 5)
    stack(B, [(1.5, 1.2, 0.3, H + 0.75), (1.7, 1.4, 0.3, H + 1.0), (1.7, 1.4, 0.3, H + 2.8), (1.5, 1.2, 0.3, H + 3.0)], hx("#6E7350"), mt, 1, off=(-5.2, 4.6))
    B.finish("lib_camp1_watchtower_ms3", ao=0.30, top=0.24, bounce=0.04)


# ==== set 6 =============================================================================================================
@model
def lib_warp_frame_b14_ms3():   # x +-9.90, y -6.10 .. 2.30, z 0 .. 26.50 (the leaf's opening: x +-5.6, z 0 .. 20.1, clear through y +-2)
    B = Builder(); st, wd, mt = mats(B, "stone", "wood", "metal"); K[0] = 0.7; S1, S2, S3 = hx("#D8B98A"), hx("#C6A375"), hx("#B08E64"); J = hx("#4E3320")
    for s in (-1, 1):                                                                                                                  # the pilasters: six dressed blocks a side, wide and narrow in turn, a foot and a moulded cap
        dressed(B, (s * 8.0, 0), 3.8, 4.6, 0, 1.7, S3, st, 140 + s, 0.3, 0.3, 0.06); z = 1.7
        for k, h in enumerate((3.9, 3.3, 3.9, 3.3, 3.6)): dressed(B, (s * (8.05 if k % 2 else 7.95), 0), 3.35 if k % 2 == 0 else 2.95, 4.0 - 0.25 * (k % 2), z, z + h - 0.12, (S1, S2, mul(S1, 1.06), S2, S1)[k], st, 150 + k * 2 + (s > 0), 0.25, 0.4, 0.06); z += h
        stack(B, [(1.55, 1.95, 0.2, 19.6), (1.65, 2.05, 0.25, 19.9), (1.9, 2.3, 0.25, 20.5), (1.9, 2.3, 0.25, 21.1), (1.6, 2.0, 0.2, 21.3)], mul(S1, 1.08), st, 1, 0.06, off=(s * 8.0, 0))
        rbeam(B, (s * 6.1, 0, 10.3), (1.0, 3.0, 20.6), 0.18, J, wd, "z", 0.12, 0.06)
    A9 = [pi * k / 14 for k in range(15)]; loft(B, [[(math.cos(a) * 6.4, y, 21.1 + math.sin(a) * 2.35) for y in (-1.6, 1.7)] + [(math.cos(a) * 9.2, y, 21.1 + math.sin(a) * 4.75) for y in (1.7, -1.6)] for a in A9], S3, st, s=0.06)      # the mortar core behind the joints
    N = 9                                                                                                                              # nine wedge stones, the keystone longer and carved with a sun
    for k in range(N):
        a0, a1 = pi * (k + 0.03) / N, pi * (k + 0.97) / N; ks = k == N // 2; ri, ro = (6.1, 9.5); q = 1.0; zi = lambda a: 21.2 + math.sin(a) * 2.2; zo = lambda a: 21.2 + math.sin(a) * (5.0 if not ks else 5.25)
        P = [(math.cos(a0) * ro, zo(a0)), (math.cos((a0 + a1) / 2) * ro, zo((a0 + a1) / 2)), (math.cos(a1) * ro, zo(a1)), (math.cos(a1) * ri, zi(a1)), (math.cos(a0) * ri, zi(a0))]
        prism(B, P, -2.25 if ks else -1.95 - 0.1 * (k % 2), 2.0, 0.22, (S1, S2, mul(S1, 1.05))[k % 3] if not ks else mul(S1, 1.12), st, 0.06)
    rbeam(B, (0, 0, 20.75), (13.2, 3.0, 1.1), 0.2, J, wd, "x", 0.12, 0.06); prism(B, [(-6.2, 21.2), (6.2, 21.2), (5.2, 22.3), (3.0, 23.1), (0, 23.4), (-3.0, 23.1), (-5.2, 22.3)], -1.2, 1.2, 0.12, hx("#6E4A2E"), wd, 0.06)      # the lintel, a panelled tympanum over it
    stack(B, [(6.3, 1.7, 0.2, 0), (6.3, 1.7, 0.2, 0.3), (6.1, 1.5, 0.2, 0.42)], S3, st, 1, 0.06)
    prism(B, [(-2.5, 21.5), (2.5, 21.5), (2.5, 23.4), (0, 25.1), (-2.5, 23.4)], -2.75, -2.15, 0.12, J, wd, 0.06); prism(B, [(-1.5, 21.9), (1.5, 21.9), (1.5, 23.25), (-1.5, 23.25)], -2.95, -2.7, 0.08, hx("#EAD9A8"), wd); prism(B, [(-2.0, 23.2), (2.0, 23.2), (0, 24.6)], -3.05, -2.7, 0.08, hx("#B8432E"), wd); prism(B, [(-0.42, 21.9), (0.42, 21.9), (0.42, 22.7), (0, 22.95), (-0.42, 22.7)], -3.05, -2.9, 0.04, J, wd)      # the house plaque
    swept(B, [(8.0, -1.9, 17.4), (8.0, -3.2, 18.9), (8.0, -4.5, 18.9), (8.0, -4.6, 18.2)], 0.24, IRON, mt, 6, 2); turned(B, [(0.8, 0), (0.8, 0.2), (0.4, 0.3)], 8, IRON, mt, fr((8.0, -1.9, 17.4), (0, -1, 0)))                         # the lantern on its scrolled bracket: a six sided glass under a turned hood
    turned(B, [(0.001, 14.3), (0.35, 14.4), (0.9, 14.7), (1.15, 14.8), (1.15, 15.05), (0.95, 15.1), (1.2, 17.0), (1.5, 17.05), (1.4, 17.35), (0.6, 18.0), (0.3, 18.1), (0.3, 18.4), (0.001, 18.45)], 9, lambda i, k: hx("#FFE2A2") if k == 5 else IRON, mt, T(8.0, -4.6, 0))
    for k in range(6): a = k / 6 * tau; rod(B, (8.0 + math.cos(a) * 1.0, -4.6 + math.sin(a) * 1.0, 15.0), (8.0 + math.cos(a) * 1.24, -4.6 + math.sin(a) * 1.24, 17.1), 0.1, 4, IRON, mt)
    for z in (3.5, 16.5): rbeam(B, (-5.72, 0, z), (0.42, 1.2, 2.2), 0.08, IRON, mt, "z", 0.05); rod(B, (-5.62, -0.65, z - 1.2), (-5.62, -0.65, z + 1.2), 0.24, 6, STEEL, mt, caps=True)
    B.finish("lib_warp_frame_b14_ms3", ao=0.28, top=0.22, bounce=0.05)

def steel_case(B, x, y, w, d, h, c, mt, ru, z0=1.55, side=1):
    stack(B, [(w / 2 - 0.4, d / 2 - 0.4, 0.7, z0), (w / 2, d / 2, 0.8, z0 + 0.35), (w / 2, d / 2, 0.8, z0 + h)], c, ru, 2, off=(x, y)); stack(B, [(w / 2 + 0.3, d / 2 + 0.3, 0.9, z0 + h - 0.5), (w / 2 + 0.3, d / 2 + 0.3, 0.9, z0 + h + 0.2), (w / 2 - 0.5, d / 2 - 0.5, 0.8, z0 + h + 0.8)], mul(c, 1.14), ru, 2, off=(x, y))
    for q in (-1, 0, 1): rbeam(B, (x, y + q * d * 0.27, z0 + h + 0.9), (w * 0.66, 1.3, 0.4), 0.15, mul(c, 0.8), mt, "x", 0.1)
    for s in (-1, 1):
        for q in (-1, 1): rbeam(B, (x + q * w * 0.36, y + s * (d / 2 + 0.12), z0 + h / 2), (1.0, 0.4, h - 1.2), 0.15, mul(c, 0.9), mt, "z", 0.05)
        for r_ in range(2): airholes(B, x, y + s * d / 2, z0 + h * (0.42 + 0.26 * r_), (0, s, 0), (0, 0, 1), 4, w * 0.133, mt, 0.5, True)
        rbeam(B, (x + side * (w / 2 + 0.1), y + s * d * 0.28, z0 + h - 0.1), (0.45, 1.1, 1.8), 0.12, CHROME, mt, "z", 0.08)
    handle(B, (x + side * w / 2, y - 1.7, z0 + h * 0.55), (x + side * w / 2, y + 1.7, z0 + h * 0.55), (side * 0.7, 0, 0), 0.24, IRON, mt, 6)
def bars_crate(B, X, Y, W, D, H, mt, ru, wd, Z0=1.55):
    rbeam(B, (X, Y, Z0 + 0.35), (W, D, 0.7), 0.2, hx("#3E3A36"), mt, "x", 0.1); stack(B, [(W / 2, D / 2, 0.5, Z0 + H - 1.0), (W / 2 + 0.1, D / 2 + 0.1, 0.5, Z0 + H - 0.7), (W / 2, D / 2, 0.5, Z0 + H - 0.1), (W / 2 - 0.8, D / 2 - 0.8, 0.5, Z0 + H + 0.15)], hx("#4A4640"), ru, 2, off=(X, Y))
    for sx in (-1, 1):
        for sy in (-1, 1): rbeam(B, (X + sx * (W / 2 - 0.55), Y + sy * (D / 2 - 0.55), Z0 + H / 2), (1.1, 1.1, H - 1), 0.15, hx("#4A4640"), ru, "z", 0.1, 0.05)
    for s in (-1, 1):
        for k in range(6): rod(B, (X - W * 0.36 + k * W * 0.144, Y + s * (D / 2 - 0.5), Z0 + 0.6), (X - W * 0.36 + k * W * 0.144, Y + s * (D / 2 - 0.5), Z0 + H - 0.9), 0.24, 5, hx("#5A5650"), mt)
        for k in range(4): rod(B, (X + s * (W / 2 - 0.5), Y - D * 0.3 + k * D * 0.2, Z0 + 0.6), (X + s * (W / 2 - 0.5), Y - D * 0.3 + k * D * 0.2, Z0 + H - 0.9), 0.24, 5, hx("#5A5650"), mt)
    grab(B, lambda: drift(B, 0, 0, W * 0.4, D * 0.38, 1.5, hx("#C8A858"), wd, 4.0, 10, 3), T(X, Y, Z0 + 0.75))
def strap(B, X, Y, w, d, z0, z1, mt, q=0.0, col=None):
    """a lashing strap over a stack, its ratchet at the front"""
    ring(B, [(X + q, Y + a, (z0 + z1) / 2 + b) for a, b in tube(d / 2 + 0.2, (z1 - z0) / 2 + 0.1, 0.4, 1)], 0.22, col or hx("#D8B23C"), mt, 4); rbeam(B, (X + q, Y - d / 2 - 0.45, z0 + (z1 - z0) * 0.45), (1.2, 0.5, 1.5), 0.12, IRON, mt, "z", 0.05)
def tarp(B, X, Y, w, d, z, drop, col, cl, seed):
    """a sheet thrown over a stack: soft on top, hanging in folds round the edges"""
    def P(u, v):
        x, y = (u - 0.5) * 2, (v - 0.5) * 2; m = max(abs(x), abs(y)); f = 0.72; ex = max(0, (m - f) / (1 - f)); k = min(1, f / m) if m > 0 else 1; e = 0.05 * ex * math.sin((x * 7 + y * 9) + seed)
        return (X + x * k / f * w / 2 * (1 + e), Y + y * k / f * d / 2 * (1 + e), z + (0.35 + 0.5 * noise.noise(Vector((x * 2, y * 2, seed)))) * (1 - ex) - drop * ex * (1 + 0.25 * math.sin(x * 5 + y * 3 + seed)))
    sheet(B, P, 8, 8, col, cl, None, sharp=1.6)

@model
def lib_cpol2_cargo_42_ms3():   # x +-16.60, y +-20.68, z -0.04 .. 16.76
    """four pallets: a tarped stack of crates, a tall pair of crates, one long low crate, a steel case"""
    B = Builder(); wd, mt, ru, cl = mats(B, "wood", "metal", "rusty", "cloth"); K[0] = 0.7; CR = hx("#B08450"); TQ = hx("#5E8078")
    for k, (x, y) in enumerate(((-8.45, 10.4), (8.45, 10.4), (-8.45, -10.4), (8.45, -10.4))): pallet(B, x, y, 16.2, 20.2, wd, 170 + k)
    plank_crate(B, -8.4, -10.3, 1.55, 14.2, 17.6, 7.6, wd, mt, 180, CR); tarp(B, -8.4, -10.3, 14.6, 18.0, 9.9, 2.6, hx("#BCA678"), cl, 2.0); strap(B, -8.4, -10.3, 14.6, 18.2, 1.6, 10.2, mt, -3.6); strap(B, -8.4, -10.3, 14.6, 18.2, 1.6, 10.2, mt, 3.6)
    plank_crate(B, 8.4, -10.4, 1.55, 14.6, 18.0, 6.6, wd, mt, 181, mul(CR, 0.88), 0.02); strap(B, 8.4, -10.4, 14.6, 18.2, 1.6, 8.6, mt, 0.0, hx("#8A3E2A"))
    plank_crate(B, 8.2, 10.3, 1.55, 14.4, 17.0, 7.2, wd, mt, 182, CR, -0.02); plank_crate(B, 8.8, 10.8, 9.15, 11.2, 13.4, 6.9, wd, mt, 183, mul(CR, 1.08), 0.07); strap(B, 8.6, 10.6, 11.6, 13.9, 9.2, 16.5, mt, 2.6)
    steel_case(B, -8.4, 10.3, 14.2, 17.6, 9.4, TQ, mt, ru, side=-1)
    B.finish("lib_cpol2_cargo_42_ms3", ao=0.34, top=0.26, bounce=0.05)

@model
def lib_cpol2_cargo_52_ms3():   # x +-16.60, y +-25.60, z 0 .. 15.54
    """six pallets: two steel cases, four drums, a tarped stack, a barred crate, a crate with a smaller one on it"""
    B = Builder(); wd, mt, ru, dc = mats(B, "wood", "metal", "rusty", "decal"); cl = mt; K[0] = 0.7; CR = hx("#B08450"); TQ = hx("#5E8078")
    for k, (x, y) in enumerate(((-8.45, -17.1), (8.45, -17.1), (-8.45, 0), (8.45, 0), (-8.45, 17.1), (8.45, 17.1))): pallet(B, x, y, 16.2, 16.2, wd, 190 + k)
    steel_case(B, -8.4, -17.0, 14.2, 13.8, 10.0, TQ, mt, ru, side=-1); steel_case(B, -8.4, 0.0, 14.0, 13.8, 8.8, mul(TQ, 0.88), mt, ru, side=-1)
    for k, (dx, dy) in enumerate(((-3.8, -3.7), (3.8, -3.7), (-3.8, 3.7), (3.8, 3.7))): drum_light(B, T(8.45 + dx, -17.0 + dy, 1.53) @ Rz((k % 2) * 0.4 + (0 if k < 2 else 2)) @ Matrix.Diagonal((1.04, 1.04, 0.92, 1)), hx("#B4623A") if k in (0, 3) else hx("#4F7C68"), mt, ru, dc, 40.0 + k)
    swept(B, [(8.45 - 7.2, -17.0, 7.2), (8.45 - 6.0, -23.9, 7.25), (8.45, -24.1, 7.2), (8.45 + 6.0, -23.9, 7.25), (8.45 + 7.2, -17.0, 7.2)], 0.2, hx("#D8B23C"), mt, 4, 2)
    plank_crate(B, 8.4, 0.1, 1.55, 14.0, 14.0, 11.2, wd, mt, 200, CR); tarp(B, 8.4, 0.1, 14.4, 14.4, 13.7, 3.4, hx("#BCA678"), cl, 5.0); strap(B, 8.4, 0.1, 14.4, 14.6, 1.6, 14.0, mt, 0)
    bars_crate(B, 8.45, 17.0, 14.0, 13.6, 11.2, mt, ru, wd)
    plank_crate(B, -8.4, 17.0, 1.55, 14.4, 14.2, 6.8, wd, mt, 201, mul(CR, 0.9)); plank_crate(B, -9.6, 17.6, 8.75, 9.4, 9.6, 5.6, wd, mt, 202, mul(CR, 1.08), 0.2)
    B.finish("lib_cpol2_cargo_52_ms3", ao=0.34, top=0.26, bounce=0.05)

@model
def lib_salv_crates_ms3():   # x -13.20 .. 18.92, y -11.79 .. 7.56, z -0.25 .. 18.25 (three crates, the ammunition box, a loose board on the sand)
    B = Builder(); wd, mt, ru, dc = mats(B, "wood", "metal", "rusty", "decal"); K[0] = 0.7; CR = hx("#A87C4C"); BAND = hx("#3A4048")
    for k, (x, y, z, w, d, h, r) in enumerate(((0, 0, 0, 14.4, 10.4, 9.4, 0.05), (13.0, 1.7, 0, 9.8, 9.0, 7.7, -0.2), (3, 0.9, 9.9, 9.8, 8.2, 7.6, 0.3))):
        plank_crate(B, x, y, z, w, d, h, wd, mt, 210 + k, mul(CR, (1.0, 1.12, 0.9)[k]), r)
        def fit():
            for s in (-1, 1):
                ring(B, [(s * w * 0.27, a, h / 2 + 0.3 + b) for a, b in tube(d / 2 + 0.12, h / 2 + 0.26, 0.3, 0)], 0.3, BAND, mt, 4)
                for a in (-1, 1): rbeam(B, (s * w * 0.27, a * (d / 2 + 0.3), h * 0.55), (1.1, 0.4, 1.0), 0.1, STEEL, mt, "z", 0.05, 0.03, 0)
            decal(B, (0, -d / 2 - 0.16, h * 0.52), (1, 0, 0), (0, 0, 1), min(4.2, w * 0.34), 2.6, 4, dc)
            for s in (-1, 1): handle(B, (s * w / 2, -1.6, h * 0.62), (s * w / 2, 1.6, h * 0.62), (s * 0.7, 0, 0), 0.26, ROPEC, wd, 5)
        grab(B, fit, T(x, y, z) @ Rz(r))
    OL = hx("#6E7A5C"); stack(B, [(2.8, 2.8, 0.5, -0.05), (3.0, 3.0, 0.6, 0.3), (3.0, 3.0, 0.6, 5.0)], OL, ru, 2, off=(-10, -3)); stack(B, [(3.15, 3.15, 0.65, 4.9), (3.15, 3.15, 0.65, 5.7), (2.7, 2.7, 0.6, 6.2)], mul(OL, 1.15), ru, 2, off=(-10, -3))
    handle(B, (-11.6, -3, 6.1), (-8.4, -3, 6.1), (0, 0, 0.7), 0.22, IRON, mt, 6); rbeam(B, (-10, -6.15, 4.9), (1.0, 0.4, 1.7), 0.1, STEEL, mt, "z", 0.08); decal(B, (-10, -6.03, 2.6), (1, 0, 0), (0, 0, 1), 3.6, 1.7, 2, dc, crop=(0, 0, 1, 0.45))
    for s in (-1, 1): rbeam(B, (-10 + s * 2.95, -3, 2.5), (0.5, 5.0, 3.4), 0.12, mul(OL, 0.85), mt, "y", 0.05)
    grab(B, lambda: (rbeam(B, (0, 0, 0.25), (16.4, 2.3, 0.7), 0.12, mul(CR, 0.85), wd, "x", 0.1, 0.055), rbeam(B, (1.4, -1.9, 0.15), (11.0, 1.3, 0.5), 0.1, mul(CR, 1.05), wd, "x", 0.1, 0.055), bolt(B, (-7, 0.4, 0.6), (0, 0, 1), 0.2, IRON, mt), bolt(B, (7, -0.4, 0.6), (0, 0, 1), 0.2, IRON, mt)), T(6.2, -8.6, 0) @ Rz(0.1))
    B.finish("lib_salv_crates_ms3", ao=0.32, top=0.24, bounce=0.05)


# ==== set 7 =============================================================================================================
def ashlar(B, M, w, d, h, col, st, seed, **k): dressed(B, (0, 0), w, d, 0, h, col, st, seed, k.get("r", 0.35), k.get("chip", 0.5), 0.055, M, fine=k.get("fine", False))

def i9_seal(lit):
    """the mine's round seal: a cast door in a ring of wedge stones, eight bolts drawn to a hub, the crystal cluster set in its middle"""
    B = Builder(); st, mt, ru = mats(B, "stone", "metal", "rusty"); K[0] = 0.85; RK = hx("#8F7A68"); GO = hx("#C89A44"); CI = hx("#3E444C"); C = Vector((0, 0, 12.0)); F = T(0, -2.2, 12.0) @ Rx(pi / 2) @ Matrix.Diagonal((0.83, 0.83, 1, 1))      # local z looks along -Y
    P = lambda a, r, y: Vector((math.cos(a) * r, y, 12.0 + math.sin(a) * r)); N = 15
    for k in range(N):                                                                                                                 # the wedge stones, each its own depth, some chipped
        a0, a1 = (k - 0.5) / N * tau + 0.012 + pi / 2, (k + 0.5) / N * tau - 0.012 + pi / 2; am = (a0 + a1) / 2; ro = 17.2 + 0.7 * noise.noise(Vector((k * 1.3, 2, 0))); y0 = -3.4 - 0.9 * abs(noise.noise(Vector((k * 0.9, 7, 0)))); lo = 12.0 + math.sin(am) * ro
        if lo < -3.5: continue
        rows = [[P(a, r, y) for a, r in ((a0 + 0.01, 14.0 + q), (am, 14.0 + q), (a1 - 0.01, 14.0 + q), (a1 - 0.01, ro - q), (am, ro + 0.25 - q), (a0 + 0.01, ro - q))] for y, q in ((3.0, 0), (y0 + 0.5, 0), (y0, 0.5))]
        loft(B, rows, mul(RK, 0.9 + 0.2 * ((k * 7) % 5) / 5), st, s=0.055, sharp=0.6)
    MA = [-0.42 + (pi + 0.84) * k / 20 for k in range(21)]; loft(B, [[P(a, 14.2, 2.6), P(a, 16.2, 2.6), P(a, 16.2, -1.6), P(a, 14.2, -1.6)] for a in MA], mul(RK, 0.55), st, s=0.055, sharp=0.6)      # the mortar behind the joints
    turned(B, [(17.6, -3.5), (17.6, 0.0), (17.0, 0.9), (15.9, 1.0), (15.4, 0.2), (15.0, 0.0), (11.6, 0.35), (11.2, 0.9), (10.2, 0.9), (9.8, 0.3), (7.4, 0.8), (7.0, 1.9), (6.0, 2.1), (5.7, 1.2), (0.001, 1.1)], 34, lambda i, k: (1.3, 0.95, 0.36, 1) if lit and k > 9 else hx("#8A6A34") if lit and k == 9 else hx("#5C4E3A") if lit and k == 8 else GO if k in (11, 12) else mul(CI, 1.35) if k in (2, 3, 7, 8) else CI, ru, F, uvu=8, uvv=0.03)      # the plate: a rolled rim, a middle ring, a gilt boss
    for k in range(20): a = (k + 0.5) / 20 * tau; bolt(B, F @ Vector((math.cos(a) * 16.4, math.sin(a) * 16.4, 0.95)), (0, -1, 0), 0.5, STEEL, mt)
    for k in range(8):                                                                                                                 # the bolts, their guides, a gear ring that draws them
        a = k / 8 * tau + pi / 8; u = Vector((math.cos(a), math.sin(a), 0)); rod(B, F @ (u * 7.0 + Vector((0, 0, 1.2))), F @ (u * 16.8 + Vector((0, 0, 1.3))), 0.55, 8, CHROME if not lit else hx("#F6D77E"), mt, caps=True)
        for r in (9.0, 13.6): grab(B, lambda: rbeam(B, (0, 0, 0.55), (1.3, 2.4, 1.5), 0.3, GRAPH, mt, "x", 0.1), F @ Rz(a) @ T(r, 0, 0.4))
    for k in range(24): a = k / 24 * tau; grab(B, lambda: prism(B, [(-0.45, 0), (0.45, 0), (0.28, 0.75), (-0.28, 0.75)], -0.5, 0.5, 0.06, (1.35, 1.0, 0.40, 1) if lit else GO, mt), F @ Rz(a - pi / 2) @ T(0, 7.0, 1.3) @ Rx(0) )
    rnd = random.Random(SEEDMS + 71); v0 = set(B.bm.edges)                                                                              # the socket's crystals (quests' text: asleep "a dead grey crystal", awake it "blazes gold"): one close cluster that fills the ring
    VC = [(1.75, 1.55, 0.98, 1), (1.65, 1.28, 0.50, 1), (1.50, 1.02, 0.28, 1)] if lit else [hx("#B4B2B0"), hx("#94918F"), hx("#76736F")]
    turned(B, [(6.6, 0.6), (6.2, 1.5), (4.4, 2.3), (2.2, 2.7), (0.001, 2.8)], 14, lambda i, q: ((1.45, 0.98, 0.30, 1), (1.6, 1.2, 0.45, 1))[(i + q) % 2] if lit else (hx("#5E5B58"), hx("#6C6966"))[(i + q) % 2], mt, F)
    for k, (r, a, w, L, lean) in enumerate([(0, 0, 2.5, 7.0, 0)] + [(2.7, q * tau / 6 + 0.2, 1.75, (5.4, 4.5, 5.8, 4.7, 5.2, 4.3)[q], 0.32) for q in range(6)] + [(4.9, q * tau / 11, 1.35, (3.6, 2.9, 4.1, 3.2)[q % 4], 0.62) for q in range(11)]):
        d = Vector((math.cos(a) * lean, math.sin(a) * lean, 1)); M = F @ T(math.cos(a) * r, math.sin(a) * r, 1.1) @ Z.rotation_difference(d.normalized()).to_matrix().to_4x4() @ Rz(k * 0.7)
        turned(B, [(w * 0.75, 0), (w, L * 0.58), (w * 0.45, L * 0.86), (0.001, L)], 7, lambda i, q, k=k: VC[(i + (q > 0) + k) % 3] if q < 2 else VC[0], mt, M)
    for e in B.bm.edges:
        if e not in v0: e.smooth = False
    for s in (-1, 1): ashlar(B, T(s * 19.6, -2.6, 1.4) @ Rz(s * 0.1), 5.6, 5.0, 4.6, mul(RK, 1.05), st, 224 + s)
    for s in (-1, 1): ashlar(B, T(s * 20.4, -4.2, -5.3) @ Rz(s * 0.16), 7.2, 5.6, 6.6, mul(RK, 0.85), st, 220 + s)
    for k in range(7): rock(B, (-15 + k * 5 + rnd.uniform(-1.5, 1.5), rnd.uniform(-9.6, -6.4), -5.0), (rnd.uniform(0.7, 1.5), rnd.uniform(0.6, 1.2), 0.8), mul(RK, rnd.uniform(0.8, 1)), st, k + 0.5, 1)
    B.finish("lib_i9_seal_lit_ms3" if lit else "lib_i9_seal_ms3", ao=0.28 if not lit else 0.18, top=0.22, bounce=0.05 if not lit else 0.12)
@model
def lib_i9_seal_ms3(): i9_seal(False)       # x +-24.34, y -11.00 .. 3.04, z -5.50 .. 29.50 (the crystals asleep)
@model
def lib_i9_seal_lit_ms3(): i9_seal(True)    # the same, awake

@model
def lib_vault_door_ms3():   # x -43.45 .. 40.67, y -6.50 .. 22.06, z -4.00 .. 51.07 (a frozen vault's doors in a rock face, front -Y)
    B = Builder(); st, mt, ru = mats(B, "stone", "metal", "rusty"); K[0] = 0.8; RK, SN, SS, IR, GL = hx("#8E8478"), hx("#EEF5FB"), hx("#CDBB98"), hx("#76838E"), hx("#6FC6EA"); rnd = random.Random(SEEDMS + 72)
    def face(u, v):                                                                                                                    # the cliff: one weathered wall that frames the doorway, strata, snow lying on its ledges
        a = u * pi; x = -math.cos(a) * (28 + 14.0 * v ** 0.8) - 1.4; z = -4 + (17 + 37 * math.sin(a) ** 0.55) * v ** 0.75 if False else -4 + 54 * v ** 0.8 * (0.42 + 0.58 * math.sin(a) ** 0.45)
        n1 = noise.noise(Vector((x * 0.06, z * 0.09, 3))); n2 = noise.noise(Vector((x * 0.17, z * 0.26, 9))); return Vector((x, 0.0, z)), n1, n2
    NU, NV = 34, 10; V = []; B.quad([(-20, 0.35, -3.6), (20, 0.35, -3.6), (20, 0.35, 36.5), (-20, 0.35, 36.5)], hx("#20262C"), mt)
    for i in range(NU + 1):                                                                                                            # rings of the rock from the doorway's edge outward and back
        a = pi * i / NU; ca, sa = -math.cos(a), math.sin(a); e = 1 / max(abs(ca) / 24.0, sa / 41.0 if sa > 1e-6 else 0); row = []
        ix, iz = ca * e, sa * e - 2.5
        for j in range(NV + 1):
            t = j / NV; ox, oz = ca * 41.5 - 1.3, sa ** 0.8 * 54.3 - 3.4; x, z = ix + (ox - ix) * t, iz + (oz - iz) * t; n1, n2 = noise.noise(Vector((x * 0.07, z * 0.10, 3))), noise.noise(Vector((x * 0.19, z * 0.30, 9)))
            y = 1.0 - 4.6 * math.sin(pi * min(1, t * 1.25)) * (0.75 + 1.3 * n1) - 3.4 * n2 + 19.5 * max(0, t - 0.45) ** 1.4 * 2.1 + (math.floor(z * 0.16 + n1 * 1.4) % 2) * 0.9 * math.sin(pi * t); k = 4.2 * math.sin(pi * t) + 1.2 * t
            row.append(B.bm.verts.new((x + n2 * k, min(22, max(-6.3, y)), max(-4, z + n1 * k))))
        V.append(row)
    fs = [B.bm.faces.new([V[i][j], V[i + 1][j], V[i + 1][j + 1], V[i][j + 1]]) for i in range(NU) for j in range(NV)]
    for f in fs: f.normal_update()
    if sum(f.normal.y for f in fs) > 0: bmesh.ops.reverse_faces(B.bm, faces=fs)
    paint(B, fs, lambda c, n: mul(RK, 0.9 + 0.22 * noise.noise(Vector((c.x * 0.05, 0, c.z * 0.4)))), st, 0.035, 0.55)
    for s in (-1, 1):                                                                                                                  # dressed jambs, a corbelled lintel with a snow cap
        z = -4.0
        for k, h in enumerate((8.6, 7.4, 8.6, 7.4, 8.4)): dressed(B, (s * 22.3, -2.6), 6.6 if k % 2 == 0 else 5.8, 6.4, z, z + h - 0.2, mul(SS, (1, 0.92, 1.04, 0.9, 0.98)[k]), st, 230 + k * 2 + (s > 0), 0.45, 0.6, 0.045); z += h
        panel(B, (s * 22.3, -5.85, 25.0), (1, 0, 0), (0, 0, 1), 3.6, 4.6, 0.5, 0.4, mul(SS, 0.8), mt); prism(B, [(s * 22.3 + a, 25 + b) for a, b in ((0, 1.5), (1.0, 0), (0, -1.5), (-1.0, 0))], -6.5, -6.1, 0.15, GL, mt)      # frost runes
    for k in range(3): dressed(B, ((k - 1) * 17.2, -2.9), 17.0, 7.0, 36.4, 41.2, mul(SS, (0.95, 1.05, 0.98)[k]), st, 250 + k, 0.5, 0.5, 0.045)
    grab(B, lambda: drift(B, 0, 0, 27.5, 4.2, 2.6, SN, st, 4.0, 22, 3), T(0, -2.7, 41.0))
    for k in range(15): x = -23 + k * 3.3 + rnd.uniform(-0.7, 0.7); L = rnd.uniform(2.0, 5.6); turned(B, [(0.001, -L), (0.28, -L * 0.55), (0.62, -0.6), (0.75, 0.1)], 6, hx("#D4ECFA"), mt, T(x, -5.9 + rnd.uniform(0, 0.8), 36.6))
    for s in (-1, 1):                                                                                                                  # two iron leaves: a pressed frame, three panels each, straps on long hinges, half a wheel lock over the seam
        x0, x1 = s * 0.25, s * 19.0; prism(B, [(x0, -3.6), (x1, -3.6), (x1, 36.4), (x0, 36.4)], -2.2, 0.4, 0.25, IR, ru, 0.03)
        for z, h in ((2.8, 9.6), (15.6, 12.6), (29.6, 11.0)): panel(B, (s * 9.6, -2.2, z), (1, 0, 0), (0, 0, 1), 15.6, h, 1.0, 0.55, mul(IR, 0.86), ru, bev=0.5, n=2); panel(B, (s * 9.6, -2.7, z), (1, 0, 0), (0, 0, 1), 12.6, h - 3.0, 0.8, 0.46, mul(IR, 1.08), ru, bev=0.3, n=2)
        for z in (-1.6, 9.1, 23.2, 34.9):
            prism(B, [(s * 1.0, z - 0.75), (s * 18.8, z - 0.95), (s * 18.8, z + 0.95), (s * 1.0, z + 0.75), (s * 0.2, z)], -3.3, -2.1, 0.12, GRAPH, mt); rod(B, (s * 18.9, -2.9, z - 1.7), (s * 18.9, -2.9, z + 1.7), 0.75, 8, GRAPH, mt, caps=True)
            for k in range(4): bolt(B, (s * (3.5 + k * 4.4), -3.3, z), (0, -1, 0), 0.42, STEEL, mt)
        ring(B, [(s * 5.6 + math.sin(k / 14 * tau) * 1.5, -4.0, 9.0 + math.cos(k / 14 * tau) * 1.5) for k in range(14)], 0.3, BRASS, mt, 6); ball(B, (s * 5.6, -3.4, 10.5), 0.6, BRASS, mt) if True else None
    FW = T(0, -2.6, 22.0) @ Rx(pi / 2); turned(B, [(7.2, 0), (7.2, 0.9), (6.6, 1.3), (5.6, 1.3), (5.3, 0.7), (4.2, 0.7), (3.9, 1.6), (3.1, 1.8), (2.8, 1.2), (0.001, 1.1)], 26, lambda i, k: mul(IR, 1.2) if k in (2, 6) else GL if k == 8 else hx("#A9DDF2") if k > 8 else GRAPH, mt, FW)      # the lock: a dial round a shard of blue ice
    for k in range(12): a = k / 12 * tau; grab(B, lambda: rbeam(B, (0, 0, 0), (0.9, 0.34, 0.4), 0.08, BRASS, mt, "x", 0.05), FW @ Rz(a) @ T(6.1, 0, 1.4))
    v0 = set(B.bm.edges); turned(B, [(1.5, 0), (1.7, 1.0), (0.001, 2.6)], 6, lambda i, k: (GL, hx("#BDE8F8"), hx("#4EA8D4"))[i % 3], mt, FW @ T(0, 0, 1.0))
    for e in B.bm.edges:
        if e not in v0: e.smooth = False
    for x, y, z, r in ((-31.5, 1.5, -1.2, 5.4), (33.0, 2.0, -1.0, 5.0), (-34.5, 8.0, 6.0, 6.2), (33.0, 8.5, 9.0, 5.6), (-27.5, 5.5, 21.0, 5.0), (27.0, 6.0, 27.0, 4.6)): rock(B, (x, y, z), (r, r * 0.8, r * 0.95), lambda c, n: mul(RK, 0.95 + 0.2 * n.z), st, x * 0.31, 2, 0.4)
    drift(B, -18, -3.2, 13, 3.2, 3.4, SN, st, 2.0, 16, 4); drift(B, 19, -3.4, 12, 3.0, 2.8, SN, st, 8.0, 16, 4)
    for v in B.bm.verts:
        if v.co.z < 3.5 and v.co.y < -2 and abs(v.co.x) > 4 and len(v.link_faces) and all(B.facecol.get(f) == SN for f in v.link_faces): v.co.z -= 3.9
    # snow on the rock: every vertex asks how much its part of the hill looks up (averaged over its neighbours, so it lies in connected drifts), the colour runs over
    B.bm.normal_update(); RV = [v for v in B.bm.verts if v.link_faces and all(f.material_index == st and B.facecol.get(f) != SN and B.facecol[f][0] < RK[0] * 1.35 and B.facecol[f][2] < 0.62 for f in v.link_faces) and (v.co.y > -5.0 or abs(v.co.x) > 26)]; W = {v: v.normal.z for v in RV}
    for _ in range(3): W = {v: 0.45 * W[v] + 0.55 * (sum(W[o] for o in q) / len(q) if q else W[v]) for v in RV for q in [[e.other_vert(v) for e in v.link_edges if e.other_vert(v) in W]]}
    KEY = lambda c: (round(c.x, 2), round(c.y, 2), round(c.z, 2)); SW = {KEY(v.co): max(0.0, min(1.0, (W[v] + 0.10 * noise.noise(v.co * 0.12) + 0.004 * (v.co.z - 14) - 0.34) / 0.22)) for v in RV}
    B.finish("lib_vault_door_ms3", ao=0.26, top=0.22, bounce=0.06); me = [o for o in bpy.context.scene.objects if o.type == "MESH"][0].data; ca = me.color_attributes.active_color or me.color_attributes[0]
    for l in me.loops:
        w = SW.get(KEY(me.vertices[l.vertex_index].co), 0.0)
        if w > 0.01:
            d = ca.data[l.index if ca.domain == "CORNER" else l.vertex_index]; c = d.color; k = min(1.0, 0.74 + 0.36 * max(0.0, me.vertices[l.vertex_index].normal.z)); d.color = [c[q] * (1 - w) + SN[q] * k * w for q in range(3)] + [1.0]

@model
def lib_camp1_gate_ms3():   # x +-25.65, y -4.64 .. 15.85, z -1.00 .. 34.00 (the way through is x +-17, the leaves stand open to the back)
    B = Builder(); wd, mt, st, cl = mats(B, "wood", "metal", "stone", "cloth"); K[0] = 0.7; TB, TD = hx("#8E6238"), hx("#6B4626"); rnd = random.Random(SEEDMS + 73)
    def log_post(x, y, h, r, seed, tip=3.4):                                                                                           # an axe-pointed log: bark below, the pale cut above
        rows = []; prof = ((-1.0, 1.12), (h * 0.33, 1.0), (h * 0.66, 0.96), (h - tip, 0.93), (h - tip + 0.25, 0.84), (h, 0.06))
        for z, q in prof: rows.append([(x + math.cos(i / 9 * tau) * r * q * (1 + 0.10 * noise.noise(Vector((i * 1.3, z * 0.08, seed)))), y + math.sin(i / 9 * tau) * r * q * (1 + 0.10 * noise.noise(Vector((i * 1.3, seed, z * 0.08)))), z) for i in range(9)])
        grain(B, loft(B, rows, lambda c, n: hx("#D9B27C") if c.z > h - tip + 0.1 else mul(TB, 0.88 + 0.2 * noise.noise(c * 0.25)), wd, s=0.05, sharp=0.9))
    for s in (-1, 1):
        log_post(s * 19.6, 0, 33.9, 2.45, s + 3); log_post(s * 24.1, 0.5, 24.5 if s > 0 else 26.8, 1.5, s + 7, 3.0)
        for z in (8, 19): lash(B, (s * 21.9, 0.2, z), (1, 0, 0), 2.7, None, cl, 1.6, 1) if False else stave(B, (s * 18.2, -1.9, z), (s * 25.4, -1.2, z + 0.3), 0.55, 0.5, TD, wd, z + s); lash(B, (s * 19.6, 0, z), (0, 0, 1), 2.62, None, cl, 1.7, 3); lash(B, (s * 24.1, 0.5, z), (0, 0, 1), 1.72, None, cl, 1.4, 2)
        for k in range(4): rock(B, (s * 19.6 + math.cos(k * 1.7) * 2.7, math.sin(k * 1.7) * 2.6 - (0.9 if math.sin(k * 1.7) < 0 else 0), -0.1), (1.3, 1.1, 0.95), hx("#9A8D78"), st, k + s * 3, 1)
        M = T(s * 17.0, 1.9, 0) @ Rz(pi / 2 + s * 0.12)                                                                                 # the leaf, swung back: five pales, two rails, a brace, strap hinges
        def leaf():
            for k in range(5): x = 1.6 + k * 2.75; h = 19.8 + 1.0 * math.sin(k * 1.9 + s); prism(B, [(x - 1.2, 1.3), (x + 1.2, 1.3), (x + 1.2, h), (x, h + 1.7), (x - 1.2, h)], -0.35, 0.35, 0.1, mul(TB, 0.92 + 0.14 * ((k * 3) % 4) / 3), wd, 0.05)
            for z in (4.6, 16.6): rbeam(B, (7.1, s * 0.75, z), (13.6, 0.8, 1.5), 0.15, TD, wd, "x", 0.1, 0.05); rbeam(B, (4.0, -s * 0.5, z), (7.6, 0.3, 1.0), 0.1, IRON, mt, "x", 0.05); turned(B, [(0.7, -0.9), (0.7, 0.9)], 8, IRON, mt, T(0.1, 0, z)); [bolt(B, (2 + k * 2.6, -s * 0.66, z), (0, -s, 0), 0.26, STEEL, mt) for k in range(3)]
            strut(B, (1.4, s * 0.75, 5.2), (13.0, s * 0.75, 16.0), 1.2, 0.7, 0.1, TD, wd, 0.05, 0.05)
        grab(B, leaf, M)
    stave(B, (-23.6, 0, 28.6), (23.6, 0, 28.9), 1.35, 1.2, TD, wd, 31.0, 9); stave(B, (-17.5, -0.4, 25.2), (17.5, -0.4, 25.0), 0.6, 0.55, TB, wd, 33.0)
    for x in (-19.6, 19.6): lash(B, (x, -0.2, 28.7), (1, 0, 0.0), 1.55, None, cl, 2.4, 3)
    for x in (-10, 0.0, 10): lash(B, (x, -0.3, 27), (0.02, 0, 1), 0.34, None, cl, 3.4, 1); rod(B, (x, -0.3, 25.0), (x, -0.2, 28.8), 0.2, 5, ROPEC, cl)
    prism(B, [(-6.4, 25.8), (6.4, 25.4), (6.8, 32.8), (0.4, 33.6), (-6.6, 33.0)], -2.4, -1.6, 0.25, hx("#8A3A28"), mt, 0.05)                                                            # the ring's sign: a red iron plate, its two fangs, bolts
    prism(B, [(-5.7, 26.4), (5.7, 26.1), (6.0, 32.2), (0.4, 32.9), (-5.9, 32.4)], -2.72, -1.9, 0.02, hx("#A5472F"), mt, 0.05)
    for s in (-1, 1): prism(B, [(s * 1.0, 31.4), (s * 4.6, 31.2), (s * 3.9, 29.2), (s * 2.6, 26.9), (s * 1.8, 29.0)], -3.45, -2.5, 0.08, hx("#EDE4CE"), mt); [bolt(B, (s * 5.3, -2.6, z), (0, -1, 0), 0.34, STEEL, mt) for z in (27.2, 31.4)]
    B.finish("lib_camp1_gate_ms3", ao=0.30, top=0.24, bounce=0.04)


# ==== set 8 =============================================================================================================
def iron_cage(done):
    """the poachers' iron cage: a plank skid on runners, riveted angle iron corners, round bars with collars, a hinged door; done = burst from inside"""
    B = Builder(); wd, mt, ru = mats(B, "wood", "metal", "rusty"); K[0] = 0.7; hw, hd, H = 15.0, 13.0, 22.0; RU, BA = hx("#8C5236"), hx("#7B848C"); rnd = random.Random(SEEDMS + 81)
    for s in (-1, 1): rbeam(B, (0, s * 10.5, 0.55), (36, 2.4, 1.1), 0.2, OAKD, wd, "x", 0.3, 0.05); handle(B, (s * 17.8, -4, 0.9), (s * 17.8, 4, 0.9), (s * 0.1, 0, 0.0), 0.2, ROPEC, wd, 4) if False else None
    for k in range(9): rbeam(B, (-15.6 + k * 3.9, rnd.uniform(-0.1, 0.1), 1.65), (3.65, 29.6, 1.1), 0.12, mul((OAK, OAKL, OAKD)[(k * 2) % 3], rnd.uniform(0.8, 0.98)), wd, "y", 0.1, 0.05, 0)
    C4 = ((-hw, -hd), (hw, -hd), (hw, hd), (-hw, hd))
    for x, y in C4:
        sx, sy = math.copysign(1, x), math.copysign(1, y); q = [(x + sx * 1.1, y + sy * 1.1), (x - sx * 1.3, y + sy * 1.1), (x - sx * 1.3, y + sy * 0.55), (x + sx * 0.55, y + sy * 0.55), (x + sx * 0.55, y - sy * 1.3), (x + sx * 1.1, y - sy * 1.3)]
        loft(B, [[(a, b, z) for a, b in q] for z in (2.1, 24.6)], RU, ru, s=0.05, sharp=0.5); rbeam(B, (x + sx * 0.2, y + sy * 0.2, 2.5), (3.4, 3.4, 0.7), 0.2, mul(RU, 0.7), ru, "x", 0.1)
        for z in (3.6, 13.0, 23.4): bolt(B, (x - sx * 0.5, y + sy * 1.1, z), (0, sy, 0), 0.32, STEEL, mt); bolt(B, (x + sx * 1.1, y - sy * 0.5, z), (sx, 0, 0), 0.32, STEEL, mt)
    for k in range(4):
        a, b = C4[k], C4[(k + 1) % 4]; ax = "x" if k % 2 == 0 else "y"; L = hw * 2 if ax == "x" else hd * 2; m = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2); n = 7 if ax == "x" else 6
        for z in (3.4, 13.4, 23.8):
            if k == 0 and (z == 13.4 or done and z > 20): continue
            rbeam(B, (*m, z), (L - 1, 1.3, 1.0) if ax == "x" else (1.3, L - 1, 1.0), 0.15, RU, ru, ax, 0.1, 0.05)
        for j in range(1, n):
            t = j / n; x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
            if k == 0 and abs(x) < 5.4: continue
            if k == 0 and done: pipe(B, [(x, y, 3.4), (x * 1.06, y - 2.6, 8.5), (x * (1.10 + 0.05 * j), y - 5.8, 14.0), (x * 1.04, y - 4.6, 19.5), (x * 0.96, y - 2.4, 22.8)], [0.55, 0.52, 0.5, 0.48, 0.42], BA, mt, 7, 2)
            else:
                rod(B, (x, y, 3.2), (x, y, 24), 0.52, 7, BA, mt)
                if k != 0: turned(B, [(0.55, -0.4), (0.85, -0.2), (0.85, 0.2), (0.55, 0.4)], 7, mul(BA, 0.7), mt, T(x, y, 9.0 + 9 * (j % 2)))
    for k in range(5): rod(B, (-12 + k * 6, -hd, 24.5), (-12 + k * 6, hd, 24.5), 0.45, 7, mul(BA, 0.85), mt, caps=True)
    def door():                                                                                                                        # hinged on its left stile at the origin, 10 u wide
        for x in (0.6, 9.6): rbeam(B, (x, 0, 10.0), (1.1, 0.9, 20.0), 0.15, RU, ru, "z", 0.1, 0.05)
        for z in (0.5, 10.0, 19.5): rbeam(B, (5.1, 0, z), (8.4, 0.9, 1.1), 0.15, RU, ru, "x", 0.05, 0.05)
        for x in (2.9, 5.1, 7.3): pipe(B, [(x, 0, 0.6), (x + (0.8 if done else 0), 0.7 if done else 0, 9), (x, 0, 19.4)], [0.45] * 3, BA, mt, 6, 1)
        panel(B, (8.6, -0.5, 9.0), (1, 0, 0), (0, 0, 1), 3.0, 4.4, 0.4, 0.4, GRAPH, mt)
        for z in (2.6, 17.4): rod(B, (0, 0, z - 1.1), (0, 0, z + 1.1), 0.7, 8, GRAPH, mt, caps=True)
    def lock(): stack(B, [(1.4, 0.7, 0.4, -4.2), (1.7, 0.85, 0.5, -3.7), (1.7, 0.85, 0.5, -0.8), (1.4, 0.7, 0.4, -0.3)], hx("#D9A63C"), mt, 2); swept(B, [(-1.0, 0, -0.5), (-1.0, 0, 1.0), (0, 0, 1.9), (1.0, 0, 1.0), (1.0, 0, -0.5 if not done else 0.6)], 0.3, CHROME, mt, 6, 2); turned(B, [(0.5, 0), (0.35, 0.12), (0.001, 0.12)], 8, INK, mt, fr((0, -0.85, -2.2), (0, -1, 0)))
    if done:
        grab(B, door, T(-7.5, -35.4, 3.1) @ Rz(0.3) @ Rx(-pi / 2) @ T(0, 0, 0)); grab(B, lock, T(9.6, -18.6, 1.0) @ Rz(0.9) @ Rx(-pi / 2) @ T(0, 0, 2.2))
        for k in range(9): grab(B, lambda: rod(B, (-1.2, 0, 0), (1.2, 0, 0), 0.4, 6, BA, mt, caps=True), T(rnd.uniform(-14, 14), -hd - rnd.uniform(4, 11), 0.35) @ Rz(rnd.uniform(0, 3)))
    else:
        grab(B, door, T(-5.1, -hd - 0.9, 3.6)); grab(B, lock, T(4.4, -hd - 2.3, 14.4))
        for k in range(7): torus(B, (3.0 + 0.55 * k if k < 4 else 4.6 + 0.4 * (k - 4), -hd - 1.7 - 0.2 * (k % 2), 15.8 - 0.35 * (3 - abs(k - 3))), 0.55, 0.17, 8, 4, STEEL, mt, axis=(0, 1, 0.4) if k % 2 else (1, 0.3, 0.8))
    grab(B, lambda: drift(B, 0, 0, hw - 2.2, hd - 2.0, 1.1, hx("#CDAE62"), wd, 6.0, 16, 3), T(0, 0, 2.3))
    turned(B, [(0.001, 0.2), (1.8, 0.2), (2.0, 0), (2.5, 1.3), (2.3, 1.3), (1.9, 0.5), (0.001, 0.5)], 11, STEEL, mt, T(9.0, 6.0, 2.9) if not done else T(9.0, 6.0, 3.0) @ Rx(0.3))                       # a tin bowl
    B.finish("lib_camp1_cage_iron_done_ms3" if done else "lib_camp1_cage_iron_ms3", ao=0.30, top=0.24, bounce=0.05)
@model
def lib_camp1_cage_iron_ms3(): iron_cage(False)         # x +-18.00, y -16.80 .. 15.00, z 0 .. 25.00 (a POKeMON stands inside, deck 2.4)
@model
def lib_camp1_cage_iron_done_ms3(): iron_cage(True)     # x +-18.00, y -37.22 .. 15.00, z 0 .. 25.00

def energy_cage(done):
    """the energy lock: a steel deck, four coil emitters on ceramic feet, field bars between them, a console; done = overloaded, one emitter thrown down"""
    B = Builder(); mt, ru, dc = mats(B, "metal", "rusty", "decal"); K[0] = 0.75; hw, hd = 15.0, 13.0; ST, SD, PA = hx("#8B959E"), hx("#4C555E"), hx("#DDE1DE"); CY, HOT, CH_ = hx("#58CFE0"), hx("#B6F4F6"), hx("#2A2826")
    stack(B, [(17.0, 15.0, 2.0, 0), (17.08, 15.1, 2.2, 0.4), (17.08, 15.1, 2.2, 1.5), (16.4, 14.4, 2.0, 2.05)], ST, ru, 3, 0.03); stack(B, [(13.6, 11.6, 1.6, 2.0), (13.4, 11.4, 1.6, 2.42)], SD, mt, 2, 0.05)
    for k in range(7): rbeam(B, (-11.4 + k * 3.8, 0, 2.5), (0.5, 21.6, 0.22), 0.06, hx("#D9B23A") if not done or k not in (2, 3) else CH_, mt, "y", 0.05, 0.05, 0)
    for s in (-1, 1): decal(B, (0, s * 15.13, 0.95), (-s, 0, 0), (0, 0, 1), 22, 1.05, 2, dc, crop=(0, 0, 1, 0.12))
    def emitter():
        turned(B, [(3.0, 0), (3.0, 0.8), (2.3, 1.2), (2.1, 2.0), (1.4, 2.3), (1.3, 4.0)], 14, SD, mt, ID)
        for z in (4.0, 9.0, 14.0, 19.0): turned(B, [(1.3, 0), (2.2, 0.25), (2.35, 0.7), (1.5, 1.0), (2.2, 1.4), (2.35, 1.8), (1.4, 2.2), (1.25, 2.5), (1.25, 5.0)], 14, lambda i, k: (CH_ if done else CY) if k < 6 else (mul(CH_, 1.6) if done else HOT) if k == 6 else ST, mt, T(0, 0, z))
        turned(B, [(1.3, 24.0), (2.4, 24.3), (2.4, 24.9), (1.6, 25.3), (1.7, 26.4), (0.9, 27.7), (0.001, 28.3)], 14, lambda i, k: SD if k < 3 else CH_ if done else HOT, mt, ID)
    for k, (x, y) in enumerate(((-hw, -hd), (hw, -hd), (hw, hd), (-hw, hd))):
        if done and k == 0: grab(B, emitter, T(-hw - 0.6, -hd - 1.4, 2.6) @ Rz(math.atan2(-15.5, -11)) @ Ry(pi / 2 + 0.02) @ Matrix.Diagonal((0.93, 0.93, 0.70, 1)))
        else: grab(B, emitter, T(x, y, 0.1 if not done else 0.1) @ Matrix.Diagonal((1, 1, 1 if not done else 0.915, 1)))
    if done:
        turned(B, [(3.0, 2.0), (2.6, 3.0), (1.9, 2.6), (2.1, 4.2), (0.9, 3.4), (0.001, 2.8)], 9, CH_, mt, T(-hw, -hd, 0))
        for k in range(9): a = k * 1.9; pipe(B, [(math.cos(a) * 1.0, math.sin(a) * 1.0 - 2, 2.52), (math.cos(a) * (4.4 + k % 3), math.sin(a) * (3.6 + k % 3) - 2, 2.56), (math.cos(a + 0.2) * (7.6 + 1.2 * (k % 3)), math.sin(a + 0.2) * (6.0 + k % 2) - 2, 2.5)], [1.4, 0.7, 0.1], CH_, mt, 5, 1, sq=0.12)      # the scorch: a burst star on the deck
    else:
        C4 = ((-hw, -hd), (hw, -hd), (hw, hd), (-hw, hd))
        for k in range(4):                                                                                                             # the field: bowed ribbons of light, top and foot rails
            a, b = Vector((*C4[k], 0)), Vector((*C4[(k + 1) % 4], 0)); n = 5 if k % 2 == 0 else 4; o = Vector((a.x + b.x, a.y + b.y, 0)).normalized()
            for j in range(1, n): p = a.lerp(b, j / n); pipe(B, [p + Vector((0, 0, 2.4)), p + o * 0.5 + Vector((0, 0, 8)), p + o * 0.25 + Vector((0, 0, 14)), p + o * 0.5 + Vector((0, 0, 20)), p + Vector((0, 0, 24.6))], [0.55, 0.24, 0.34, 0.24, 0.5], HOT if j % 2 else CY, mt, 5, 1)
            for z in (24.6, 3.4): rod(B, a + Vector((0, 0, z)), b + Vector((0, 0, z)), 0.26, 6, HOT, mt)
    X, Y = hw + 6.0, -hd + 2.0                                                                                                          # the console: a sloped desk, a screen, three lamps, a key switch, cables to the coils
    stack(B, [(2.7, 2.2, 0.4, 0), (2.95, 2.5, 0.5, 0.5), (2.95, 2.5, 0.5, 7.4), (2.7, 2.3, 0.5, 7.8)], mul(PA, 0.55) if done else PA, ru if done else mt, 2, off=(X, Y)); prism(B, [(-2.9, 7.6), (2.9, 7.6), (2.9, 14.2), (2.3, 14.9), (-2.3, 14.9), (-2.9, 14.2)], -1.2, 2.4, 0.3, mul(PA, 0.5) if done else PA, ru if done else mt) if False else grab(B, lambda: prism(B, [(-2.9, 7.6), (2.9, 7.6), (2.9, 14.2), (2.3, 14.9), (-2.3, 14.9), (-2.9, 14.2)], -1.3, 2.3, 0.3, mul(PA, 0.5) if done else PA, ru if done else mt), T(X, Y, 0))
    panel(B, (X, Y - 1.3, 11.8), (1, 0, 0), (0, 0, 1), 4.8, 3.6, 0.5, 0.35, SD, mt, glass=mt, fw=0.4, gcol=INK, n=2)
    if not done: decal(B, (X, Y - 1.42, 11.8), (1, 0, 0), (0, 0, 1), 3.8, 2.6, 6, dc)
    prism(B, [(X - 2.7, 7.7), (X + 2.7, 7.7), (X + 2.7, 8.2), (X - 2.7, 8.2)], Y - 3.3, Y - 1.1, 0.12, SD, mt)
    for k in range(3): turned(B, [(0.5, 0), (0.5, 0.2), (0.36, 0.42), (0.001, 0.5)], 8, CH_ if done else (GREENL, GREENL, RED)[k], mt, T(X - 1.6 + k * 1.6, Y - 2.2, 8.2))
    decal(B, (X, Y - 2.53, 4.4), (1, 0, 0), (0, 0, 1), 3.4, 3.2, 5, dc); turned(B, [(0.9, 14.7), (0.9, 15.2), (0.6, 15.9), (0.001, 16.1)], 9, CH_ if done else hx("#F0A83C"), mt, T(X, Y + 0.5, 0))
    for y0, y1 in ((Y + 1.4, -hd + 1.0), (Y + 2.0, hd - 1.0)): swept(B, [(X - 2.4, y0, 1.6), (X - 3.6, y0 + 0.6, 0.6), (hw + 2.4 + 0.4, (y0 + y1) / 2, 0.45), (hw + 1.4, y1, 1.2), (hw, y1, 2.4)], 0.42, INK, mt, 6, 3)
    B.finish("lib_camp1_cage_energy_done_ms3" if done else "lib_camp1_cage_energy_ms3", ao=0.24, top=0.22, bounce=0.06)
@model
def lib_camp1_cage_energy_ms3(): energy_cage(False)     # x -17.08 .. 24.00, y +-15.40, z 0 .. 28.40 (a POKeMON stands inside, deck 2.4; the panel front right)
@model
def lib_camp1_cage_energy_done_ms3(): energy_cage(True) # x -28.85 .. 24.00, y -32.23 .. 15.30, z -0.22 .. 26.00

@model
def lib_salv_cage_ms3():   # x +-13.50, y -29.10 .. 13.50, z 0 .. 39.47 (open to -Y, the chain climbs away to the front)
    B = Builder(); mt, ru, dc = mats(B, "metal", "rusty", "decal"); K[0] = 0.7; ST, GU, YE = hx("#8E98A0"), hx("#4A535B"), hx("#D9A92E")
    stack(B, [(12.7, 12.7, 1.0, 0), (13.0, 13.0, 1.2, 0.3), (13.0, 13.0, 1.2, 1.0), (12.7, 12.7, 1.1, 1.22)], GU, ru, 2, 0.05)
    for k in range(6): rbeam(B, (-8.0 + k * 3.2, 0, 1.3), (2.6, 20, 0.22), 0.06, mul(ST, 0.72), mt, "y", 0.05, 0.06, 0)
    for k in range(4): grab(B, lambda: [decal(B, (x, -11.7, 1.27), (1, 0, 0), (0, 1, 0), 8.0, 1.5, 2, dc, crop=(0, 0, 1, 0.19)) for x in (-8, 0, 8)], Rz(k * pi / 2))
    C4 = ((-12.0, -12.0), (12.0, -12.0), (12.0, 12.0), (-12.0, 12.0))
    for x, y in C4:                                                                                                                    # angle iron corners on bolted feet, yellow at the shin
        sx, sy = math.copysign(1, x), math.copysign(1, y); q = [(x + sx * 0.9, y + sy * 0.9), (x - sx * 1.0, y + sy * 0.9), (x - sx * 1.0, y + sy * 0.4), (x + sx * 0.4, y + sy * 0.4), (x + sx * 0.4, y - sy * 1.0), (x + sx * 0.9, y - sy * 1.0)]
        for z0, z1, c in ((1.2, 5.0, YE), (5.0, 21.6, ST)): loft(B, [[(a, b, z) for a, b in q] for z in (z0, z1)], c, ru, s=0.05, sharp=0.5)
        rbeam(B, (x, y, 1.6), (2.9, 2.9, 0.7), 0.25, GU, mt, "x", 0.1); bolt(B, (x - sx * 0.7, y - sy * 0.7, 1.95), (0, 0, 1), 0.36, STEEL, mt)
        for z in (11.0, 20.8): prism(B, [(x, z), (x - sx * 2.6, z), (x, z - 2.6)], y + sy * 0.85, y + sy * 0.5, 0.05, mul(ST, 0.8), mt)
    for z in (11.0, 21.0):
        for s in (-1, 1):
            if not (s < 0 and z < 15): rbeam(B, (0, s * 12, z), (23, 1.3, 1.3), 0.3, ST, ru, "x", 0.1, 0.05)
            rbeam(B, (s * 12, 0, z), (1.3, 23, 1.3), 0.3, ST, ru, "y", 0.1, 0.05)
    for s in (-1, 1): handle(B, (s * 12.5, -9.6, 13.4), (s * 12.5, -9.6, 18.6), (s * 0.6, 0, 0), 0.24, YE, mt, 5)
    for P in (lambda u, v: (-11.2 + 22.4 * u, 12.3, 1.6 + 18.8 * v), lambda u, v: (12.3, -11.2 + 22.4 * u, 1.6 + 18.8 * v), lambda u, v: (-12.3, -11.2 + 22.4 * u, 1.6 + 18.8 * v)): netting(B, P, 8, 7, 0.14, mul(ST, 0.86), mt)      # chain-link mesh on three sides
    for a in (0, pi / 2): rbeam(B, (0, 0, 21.2), (24, 1.4, 1.2) if a == 0 else (1.4, 24, 1.2), 0.3, ST, ru, "x" if a == 0 else "y", 0.1, 0.05)
    turned(B, [(1.9, 21.6), (1.9, 22.2), (1.2, 22.5), (0.7, 22.6)], 10, GU, mt, ID); ring(B, [(math.cos(k / 14 * tau) * 1.45, 0, 23.6 + math.sin(k / 14 * tau) * 1.45) for k in range(14)], 0.42, CHROME, mt, 6)
    a, b = Vector((0, 0, 24.9)), Vector((0, -28.6, 38.4)); n = 17; pr = None                                                           # the chain up to the rib it hangs from: real oval links, every other one on edge
    pt = lambda t: a.lerp(b, t) - Vector((0, 0, 3.0 * 4 * t * (1 - t)))
    for k in range(n):
        p, q = pt(k / n), pt((k + 1) / n); d = (q - p).normalized(); w = Vector((1, 0, 0)) if k % 2 else Vector((1, 0, 0)).cross(d); m = (p + q) / 2; L = (q - p).length * 0.78; ring(B, [m + d * math.cos(j / 10 * tau) * L + w * math.sin(j / 10 * tau) * 0.72 for j in range(10)], 0.24, STEEL, mt, 4)
    B.finish("lib_salv_cage_ms3", ao=0.22, top=0.22, bounce=0.05)

@model
def lib_salv_tractor_ms3():   # x -21.87 .. 20.87, y +-15.28, z 0 .. 10.70 (the tracks; the body, lib_salv_tractorb, sits over them: fender tops at 10.7)
    B = Builder(); mt, ru, dc = mats(B, "metal", "rusty", "decal"); K[0] = 0.5; GU, ST, YE = hx("#4A5158"), hx("#828B93"), hx("#E3A62E")
    xs, xi, rr, zc = 16.4, -17.0, 3.75, 4.75
    for s in (-1, 1):
        y = s * 11.0; path = []; top = 11                                                                                                # the track: 38 shoes, each with its grouser and guide horn, the upper run sagging
        for k in range(top): t = k / top; path.append((xi + (xs - xi) * t, zc + rr - 0.55 * math.sin(pi * t) - 0.12 * math.sin(pi * t * 3)))
        for k in range(6): a = pi / 2 - pi * k / 6; path.append((xs + math.cos(a) * rr, zc + math.sin(a) * rr))
        for k in range(top): path.append((xs - (xs - xi) * k / top, zc - rr))
        for k in range(6): a = -pi / 2 - pi * k / 6; path.append((xi + math.cos(a) * rr, zc + math.sin(a) * rr))
        n = len(path)
        for k in range(n):
            p, q = Vector((path[k][0], 0, path[k][1])), Vector((path[(k + 1) % n][0], 0, path[(k + 1) % n][1])); d = q - p; L = d.length; an = math.atan2(d.z, d.x); m = (p + q) / 2
            grab(B, lambda: loft(B, [[(-L * 0.48, yy, -0.32), (L * 0.40, yy, -0.32), (L * 0.40, yy, 0.18), (-L * 0.10, yy, 0.22), (-L * 0.16, yy, 0.85), (-L * 0.34, yy, 0.85), (-L * 0.40, yy, 0.22), (-L * 0.48, yy, 0.18)] for yy in (-3.8, 3.8)], mul(ST, 0.78) if k % 2 else GU, ru, s=0.05, sharp=0.4), T(m.x, y, m.z) @ Ry(-an))
        def wheel(x, z, r, teeth):
            M = T(x, y + s * 3.1, z) @ Rx(-s * pi / 2) if s > 0 else T(x, y - 3.1, z) @ Rx(pi / 2)
            turned(B, [(r, -6.0), (r, 0.0), (r * 0.9, 0.35), (r * 0.74, 0.35), (r * 0.66, -0.35), (r * 0.42, -0.35), (r * 0.36, 0.6), (r * 0.2, 0.85), (0.001, 0.85)], 18 if r > 3 else 14, lambda i, k: GU if k < 2 else YE if k in (4,) and teeth else ST if k > 4 else mul(GU, 1.25), mt, M)
            for j in range(6): bolt(B, M @ Vector((math.cos(j / 6 * tau) * r * 0.55, math.sin(j / 6 * tau) * r * 0.55, -0.3)), (0, s, 0), 0.24, STEEL, mt)
        wheel(xs, zc, 3.2, True); wheel(xi, zc, 3.2, False); gear(B, T(xs, y + s * 2.2, zc) @ Rx(pi / 2), 3.75, 13, 1.0, ST, mt)
        for k in range(5): wheel(-10.4 + k * 5.3, 2.75, 1.95, False)
        for x in (-6, 6): turned(B, [(0.9, -2.8), (1.15, -2.4), (1.15, 2.4), (0.9, 2.8)], 9, GU, mt, T(x, y, 7.1) @ Rx(pi / 2))
        prism(B, [(-13.5, 3.6), (13.0, 3.6), (14.5, 5.4), (11.5, 6.8), (-12.0, 6.8), (-14.8, 5.4)], y - 2.0, y + 2.0, 0.3, mul(GU, 1.15), ru)      # the track frame, an oiled ram, the fender with its rolled lip and tread plate
        rod(B, (-13.5, y + s * 2.2, 6.2), (-8.0, y + s * 2.2, 6.2), 0.55, 8, CHROME, mt, caps=True); rod(B, (-8.0, y + s * 2.2, 6.2), (-2.0, y + s * 2.2, 6.2), 0.85, 8, YE, mt, caps=True)
        F = [(-21.3, 8.0), (-20.8, 9.6), (-19.4, 10.45), (17.6, 10.45), (19.4, 9.9), (20.5, 8.4)]; loft(B, [[(x, y - 4.2, z), (x, y + 4.2, z), (x, y + 4.2, z - 0.55), (x, y - 4.2, z - 0.55)] for x, z in F], YE, ru, sharp=0.4)
        rbeam(B, (-0.8, y, 10.56), (34, 5.6, 0.26), 0.1, mul(GU, 1.4), mt, "x", 0.05); prism(B, [(-20.8, 9.7), (-19.4, 10.4), (17.6, 10.4), (19.4, 9.8), (18.6, 8.6), (-20.0, 8.6)], y + s * 4.0, y + s * 4.28, 0.05, mul(YE, 0.9), ru)
        for x in (-15, -5, 5, 14): bolt(B, (x, y + s * 4.28, 9.5), (0, s, 0), 0.32, STEEL, mt)
        decal(B, (-20.95, y, 8.9), (0, -1, 0), (0.3, 0, 1), 7.6, 1.2, 2, dc, crop=(0, 0, 1, 0.16)); turned(B, [(0.8, 0), (0.8, 0.35), (0.5, 0.6), (0.001, 0.65)], 9, RED, mt, fr((20.1, y, 9.0), (1, 0, 0.6)))
    B.finish("lib_salv_tractor_ms3", ao=0.26, top=0.24, bounce=0.05)


# ==== more sets above this line ==========================================================================================
for _n, _r in (("lib_relay_rack_ms3", 0.28), ("lib_buoy_ms3", 0.35), ("lib_handcar_ms3", 0.25), ("lib_first_pump_ms3", 0.25), ("lib_j1_winch_ms3", 0.28), ("lib_cpol2_cargo_26_ms3", 0.35), ("lib_summon_altar_ms3", 0.30), ("lib_rb1_bike_stand_ms3", 0.28), ("lib_bollard_ms3", 0.45), ("lib_road_barrier_ms3", 0.5), ("lib_cpol2_cargo_42_ms3", 0.32), ("lib_cpol2_cargo_52_ms3", 0.28), ("lib_vault_door_ms3", 0.32), ("lib_salv_crates_ms3", 0.50), ("lib_camp1_watchtower_ms3", 0.45), ("lib_camp1_gate_ms3", 0.50), ("lib_camp1_cage_iron_ms3", 0.40), ("lib_camp1_cage_energy_ms3", 0.40), ("lib_salv_tractor_ms3", 0.35)): farther(_n, _r)
# ---- run ---------------------------------------------------------------------------------------------------------------
if __name__ == "__main__":
    for name, fn in MODELS.items():
        if ONLY and name not in ONLY: continue
        reset(); K[0] = 1.0; fn(); p, tris = export(name); print("TRIS", name, tris, os.path.getsize(p) // 1024)
    print("DONE")
