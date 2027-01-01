# COLOSSEUM+ asset library (MS6, 2026-12-31; user: "keep the model agents going until all of the lower detailed objects are done as well"):
# the sixth set of plain pieces RE-MADE - ORIGINAL models (no disc data, no game art; every shape and texture generated here, seeded).
# Same origin, footprint, height, facing as the ones they stand in for (the comment at each function = the old bounds, front -Y).
#   blender.exe -b --factory-startup --python make_library_models_ms6.py -- <outdir> [name,name,...]
# Helpers = make_library_models_ms5.py's, the shared near white pictures = make_library_models_mi1.py's (equal bytes = one image in the TexCache).
import os, sys
_h12 = os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(_h12, "make_library_models_ms5.py"), encoding="utf-8").read().split("\n# ---- run ---")[0])
MODELS.clear(); SEED6 = 9901
def farther(name, ratio):
    base = MODELS[name]
    def go():
        base(); ob = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]; bpy.context.view_layer.objects.active = ob; ob.select_set(True); m = ob.modifiers.new("far", "DECIMATE"); m.ratio = ratio; bpy.ops.object.modifier_apply(modifier="far")
    go.__name__ = name; MODELS[name.replace("_ms6", "_lod_ms6")] = go
SANDY = hx("#D8BA88")
def flat(B, pts, col, mi):
    """one loose face through the points, seen from the side they run round counter clockwise"""
    f = B.bm.faces.new([B.bm.verts.new(p) for p in pts]); return paint(B, [f], col, mi)
def skin(B, P, nu, nv, col, mi, flip=False, s=0.04, sharp=1.2):
    """an open sheet: P(i, j) = the corner points; col(i, j) = the colour of a panel or col(centre, normal) via run()"""
    V = [[B.bm.verts.new(P(i, j)) for j in range(nv + 1)] for i in range(nu + 1)]; out = {}
    for i in range(nu):
        for j in range(nv): q = [V[i][j], V[i + 1][j], V[i + 1][j + 1], V[i][j + 1]]; out[(i, j)] = B.bm.faces.new(q[::-1] if flip else q)
    paint(B, list(out.values()), col if not callable(col) else WHITE, mi, s, sharp)
    if callable(col):
        for (i, j), f in out.items(): paint(B, [f], col(i, j), mi, s, sharp)
    return V


# ==== batch 1: hull fin, gust shelter, inversion emitter, deck hatch, sand sift ==========================================
@model
def lib_salv_fin_ms6():   # x -25.01 .. 16.35, y -9.45 .. 9.27, z -1.00 .. 21.20 (the root at x -16 .. 4, the tip light at (13, 0, 19.6); stands before the nests, half in the sand)
    B = Builder(); ru, mt, cl = mats(B, "rusty", "metal", "cloth"); K[0] = 0.7; rnd = random.Random(SEED6 + 1); HL, HD, GO, GU = hx("#E9E3D4"), hx("#BDB6A6"), hx("#C9983E"), hx("#4A535B")
    ST = ((0, 0, 18, 1.95), (3, 0, 19.4, 1.9), (6.5, 0.2, 21.0, 1.8), (9.5, 1.6, 22.4, 1.7), (12.5, 7.6, 23.8, 1.55), (17, 12.4, 25.8, 1.4), (22, 16.9, 28.2, 1.2), (26, 20.6, 29.8, 1.0), (28.6, 23.0, 28.6, 0.8), (29.8, 24.4, 26.6, 0.35)); U = ((0, 0.10), (0.17, 0.50), (0.40, 0.90), (0.64, 1.0), (0.82, 0.86), (0.94, 0.55), (1.0, 0.0))
    def at(t):
        for a, b in zip(ST, ST[1:]):
            if t <= b[0]: q = (t - a[0]) / (b[0] - a[0]); return [a[k] + (b[k] - a[k]) * q for k in range(4)]
        return list(ST[-1])
    def wide(u):
        for a, b in zip(U, U[1:]):
            if u <= b[0]: return a[1] + (b[1] - a[1]) * (u - a[0]) / (b[0] - a[0])
        return 0
    def P(u, t, s, o=0.0): _, l, r, h = at(t); return Vector((l + (r - l) * u - 15, s * (h * wide(u) + o), 3 + t * 0.55))
    def tone(i, j):
        c = GO if i >= 4 else mul(HD, 0.92) if i == 0 and 3 < j < 8 else HL if (i // 2 + j // 2) % 2 else mix(HL, HD, 0.5); c = hx("#B9593A") if j == 6 and i < 4 else c
        return mul(c, 0.94 + 0.10 * noise.noise(Vector((i * 1.3, j * 0.9, 4))))
    f0 = set(B.bm.faces); rows = [[P(u, t, -1) for u, _ in U] + [P(u, t, 1) for u, _ in U[-2::-1]] for t, *_ in ST]; loft(B, rows, HL, ru, s=0.05, sharp=0.75); n = len(rows[0])
    for f in since(B, f0):                                                                                                              # painted panel by panel, sand-stained at the foot
        c = f.calc_center_median(); t = (c.z - 3) / 0.55; j = max([k for k in range(9) if ST[k][0] <= t] or [0]); _, l, r, _h = at(t); u = (c.x + 15 - l) / max(0.1, r - l); i = max([k for k in range(6) if U[k][0] <= u + 1e-4] or [0]); paint(B, [f], mix(SANDY, tone(i, j), 0.45 + t / 9), ru, 0.05, 0.75)
    def seam(pts, w, col, s, o=0.05):                                                                                                   # a dark joint between the panels, lying on the skin
        for (ua, ta), (ub, tb) in zip(pts, pts[1:]):
            a, b = P(ua, ta, s, o), P(ub, tb, s, o); d = (b - a).normalized(); e = Vector((-d.z, 0, d.x)) * w; q = [a - e, b - e, b + e, a + e]; f = B.bm.faces.new([B.bm.verts.new(v) for v in q]); f.normal_update()
            if f.normal.y * s < 0: f.normal_flip()
            paint(B, [f], col, mt)
    JO = hx("#4E4A44")
    for s in (-1, 1):
        seam([(0.17, 13.2), (0.17, 17), (0.17, 22), (0.17, 25.5)], 0.13, JO, s, 0.07); seam([(0.80, 1.4), (0.80, 6.5), (0.80, 12.5), (0.80, 17), (0.80, 22), (0.80, 26)], 0.10, JO, s, 0.09)
        for t in (6.5, 12.5, 22.0): seam([(0.18, t), (0.40, t), (0.64, t), (0.79, t)], 0.10, JO, s, 0.09)
        for t in (7.6, 11.4, 13.6, 20.9, 23.1): [stud(B, P(u, t, s, 0.0), (0, s, 0), 0.27, STEEL, mt, 4) for u in (0.27, 0.47, 0.70)]
    hole = [(0.36, 15.0), (0.50, 14.4), (0.60, 15.6), (0.66, 17.4), (0.56, 19.4), (0.44, 19.8), (0.38, 18.2), (0.30, 17.0)]                            # shot through: a dark hole, its torn skin curled out, a rib showing
    f = B.bm.faces.new([B.bm.verts.new(Vector((q.x, min(P(0.5, 17, -1).y, q.y) - 0.10, q.z))) for q in [P(u, t, -1) for u, t in hole]]); f.normal_update(); f.normal_flip() if f.normal.y > 0 else None; paint(B, [f], hx("#1D1B1A"), mt)
    C0 = sum((P(u, t, -1) for u, t in hole), Vector()) / len(hole)
    for k in range(len(hole)):
        a, b = P(*hole[k], -1, 0.1), P(*hole[(k + 1) % len(hole)], -1, 0.1); m = (a + b) / 2; o = (m - C0).normalized(); tp = m + o * 0.7 + Vector((0, -0.9 - 0.4 * (k % 3), 0)); g = B.bm.faces.new([B.bm.verts.new(v) for v in (a, b, tp)]); g.normal_update(); g.normal_flip() if g.normal.y > 0 else None; paint(B, [g], (hx("#8C8478"), hx("#C8BFAF"), hx("#5C4038"))[k % 3], mt); h_ = B.bm.faces.new([B.bm.verts.new(v) for v in (b, a, tp - o * 0.12)]); h_.normal_update(); h_.normal_flip() if h_.normal.y < 0 else None; paint(B, [h_], hx("#4A3A34"), mt)
    for x in (-0.9, 0.9): rbeam(B, (C0.x + x, C0.y - 0.16, C0.z), (0.34, 0.2, 2.5), 0.05, hx("#8A7A54"), mt, "z", 0.05)
    rail(B, [P(1.0, t, 1) + Vector((0.12, 0, -0.05)) for t in (0.3, 6.5, 12.5, 17, 22, 25.6)], 0.62, mul(GO, 1.12), mt, 6)                                      # the bright leading edge
    rbeam(B, (-6, 0, 3.3), (20, 6.0, 3.2), 0.6, GU, ru, "x", 0.35); rbeam(B, (-6, 0, 5.15), (18.6, 4.8, 0.9), 0.3, mul(GU, 1.35), ru, "x", 0.2)                          # the root: its fairing and the row of bolts that let go
    for k in range(6):
        for s in (-1, 1): turned(B, [(0.95, 0), (0.95, 0.22), (0.62, 0.26), (0.58, 0.62), (0.001, 0.7)], 8, lambda i, j: STEEL if j > 1 else mul(GU, 0.7), mt, fr((-14 + k * 3.2, s * 2.96, 3.3), (0, s, 0)))
    for k, (y, z, a, L) in enumerate(((-1.9, 2.6, -0.5, 3.0), (-0.4, 4.0, 0.55, 2.4), (1.0, 2.9, 0.15, 3.3), (2.2, 4.2, 0.8, 2.0))): grab(B, lambda: loft(B, [[(-x, w, z_) for w, z_ in ((-0.55, -0.12), (0.55, -0.12), (0.55, 0.12), (-0.55, 0.12))] for x in (0,)] + [[(-x, w, z_ + q) for w, z_ in ((-0.5, -0.1), (0.5, -0.1), (0.5, 0.1), (-0.5, 0.1))] for x, q in ((L * 0.6, 0.25), (L, 0.9))], hx("#6A5048"), mt, s=0.06), T(-15.8, y, z) @ Ry(a))
    swept(B, [(-15.6, 0.6, 3.6), (-18.0, 0.2, 5.0), (-19.6, -1.4, 3.6), (-20.6, -3.4, 2.4)], 0.32, INK, mt, 5, 2); swept(B, [(-15.6, -0.8, 3.2), (-17.6, -2.4, 3.9), (-18.0, -4.6, 2.6)], 0.24, hx("#B4483C"), mt, 4, 2); swept(B, [(-15.6, 1.8, 3.4), (-18.4, 3.0, 4.4), (-20.0, 4.4, 2.3)], 0.24, hx("#D9A52E"), mt, 4, 2)
    turned(B, [(0.001, -1.75), (1.0, -1.6), (1.75, -1.2), (1.75, 1.0), (1.45, 1.35), (1.25, 1.2)], 14, lambda i, k: GU if k < 4 else hx("#8E989E"), mt, fr((13, 0.1, 19.55), (0, -1, 0))); turned(B, [(1.25, 1.1), (1.1, 1.6), (0.6, 1.95), (0.001, 2.05)], 14, lambda i, k: (hx("#1E5C62"), hx("#3FA9AE"), hx("#8FE6E6"))[min(k, 2)], mt, fr((13, 0.1, 19.55), (0, -1, 0)))
    for q in (-1, 1): rail(B, [(13 + q * 1.5, -1.2, 19.55), (13 + q * 0.9, -2.25, 19.55), (13 + q * 0.15, -2.35, 19.55)], 0.13, STEEL, mt, 3)
    grab(B, lambda: drift(B, -12.6, 0.0, 12.3, 9.2, 4.0, SANDY, cl, 21, 16, 4), T(0, 0, -1)); grab(B, lambda: drift(B, 0, 0, 6.5, 4.4, 2.6, mul(SANDY, 1.03), cl, 9, 10, 3), T(0.5, 1.2, -0.9))
    for k, (x, y) in enumerate(((-2, -7.6), (4, -6.9), (9.4, -5.6))): turned(B, [(0.7, 0), (0.7, 0.45), (0.3, 0.5), (0.3, 1.0), (0.001, 1.05)], 7, (STEEL, RUSTC, STEEL)[k], mt, T(x, y, 0.0) @ Rz(k) @ Rx(0.3 * k))
    B.finish("lib_salv_fin_ms6", ao=0.18, top=0.24, bounce=0.06)

@model
def lib_salv_shelter_ms6():   # x -21.22 .. 22.52, y -13.94 .. 8.74, z -2.00 .. 26.84 (a curved hull plate stood up against the wind, sand banked on -Y, the lee at +Y; also by a road: kept light)
    B = Builder(); ru, mt, cl = mats(B, "rusty", "metal", "cloth"); K[0] = 0.6; rnd = random.Random(SEED6 + 10); HL, HD, GU = hx("#E6E0D0"), hx("#BDB6A6"), hx("#566069"); R, A, N = 30.0, 0.6, 16
    tops = [25.4 - abs(k - N / 2) * 0.95 + (0, 1.3, -1.8, 0.6, -2.4, 1.2, 0.2, 1.4, -2.2, 0.9, 1.3, -1.6, 1.0, -0.9, 1.6, -1.4, 0)[k] for k in range(N + 1)]; ZR = (-1.2, 4.5, 9.0, 13.5, 18.0)
    def F(a, z, o=0.0): q = R + o; return Vector((math.sin(a) * q, math.cos(a) * q - R, z))
    an = lambda k: -A + 2 * A * k / N
    def Pf(k, j, o=0.0): z = ZR[j] if j < 5 else tops[k]; d = 0.55 * noise.noise(Vector((k * 0.55, j * 0.8, 5))); return F(an(k), z, d - (1.0 if j == 5 and k % 3 == 1 else 0) + o)
    def col(i, j):
        c = (HL, HD, HL, mix(HL, HD, 0.5))[(i // 4 + (j // 2) * 3) % 4]; c = hx("#B9593A") if j == 2 and i < 12 else c
        c = mix(SANDY, c, 0.35 + j * 0.4); return mix(c, hx("#4A3A34"), (0.55 + 0.35 * noise.noise(Vector((i * 0.8, 0, 2)))) if j == 4 else 0.16 if j == 3 else 0.0)
    skin(B, Pf, N, 5, col, ru); skin(B, lambda k, j: Pf(k, j, 1.3), N, 5, lambda i, j: mul(GU, 0.72 + 0.05 * ((i // 4 + j) % 2)), ru, True)
    for k in range(N): a, b, c, d = Pf(k, 5), Pf(k + 1, 5), Pf(k + 1, 5, 1.3), Pf(k, 5, 1.3); flat(B, (a, b, c, d), hx("#A9A296") if k % 3 else hx("#6A5048"), mt)                 # the torn rim
    for k, s in ((0, 1), (N, -1)):
        for j in range(5): q = [Pf(k, j), Pf(k, j + 1), Pf(k, j + 1, 1.3), Pf(k, j, 1.3)]; flat(B, q if s > 0 else q[::-1], hx("#8A8378"), mt)
    def lay(a0, z0, a1, z1, w, c, o=-0.62):                                                                                             # a strap or a seam lying on the front
        n = max(1, round(abs(a1 - a0) / 0.15))
        for i in range(n):
            p, q = [F(a0 + (a1 - a0) * t / n, z0 + (z1 - z0) * t / n, o) for t in (i, i + 1)]; e = Vector((0, 0, w)) if abs(z1 - z0) < 1 else F((a0 + a1) / 2 + w / R, 0, 0) - F((a0 + a1) / 2, 0, 0); flat(B, (p - e, q - e, q + e, p + e) if abs(z1 - z0) < 1 else (p - e, p + e, q + e, q - e), c, mt)
    for z in (9.0, 18.0): lay(-A, z, A, z, 0.42, hx("#C79A4A")); [stud(B, F(-0.56 + 1.12 * k / 11, z, -0.66), -F(-0.56 + 1.12 * k / 11, 0, 0) + Vector((0, -R, 0)), 0.33, STEEL, mt, 4) for k in range(12)]
    for a in (an(4), an(12)): lay(a, 4.0, a, 17.4, 0.16, hx("#4E4A44"), -0.60); [stud(B, F(a + s * 0.028, z, -0.45), (0, -1, 0), 0.28, STEEL, mt, 4) for z in (11, 13.4, 15.8) for s in (-1, 1)]
    pa = -0.02; M = fr(F(pa, 13.6, -0.35), (-math.sin(pa), -1, 0)); turned(B, [(3.1, -0.3), (3.1, 0.35), (2.75, 0.75), (2.2, 0.55), (2.15, 0.1)], 20, lambda i, k: hx("#C79A4A") if k < 2 else GU, mt, M); spot(B, M @ Vector((0, 0, 0.32)), (-math.sin(pa), -1, 0), 2.2, hx("#15242A"), mt, 12); [stud(B, M @ Vector((math.cos(q) * 2.8, math.sin(q) * 2.8, 0.62)), (-math.sin(pa), -1, 0), 0.24, STEEL, mt, 4) for q in [k * tau / 8 for k in range(8)]]
    for q0, q1, r in ((0.3, 1.3, 0.9), (2.2, 3.5, 0.7), (4.2, 5.4, 1.1)): flat(B, [M @ Vector((math.cos(q) * e, math.sin(q) * e, 0.36)) for q, e in ((q0, 2.12), ((q0 + q1) / 2, 2.12), (q1, 2.12), ((q0 + q1) / 2, r))], hx("#8CC6CC"), mt)          # what is left of the pane
    for a in (-0.42, 0.0, 0.42):                                                                                                        # frames behind, their lightening holes
        zt = 21.5 if a else 23.0; d = Vector((math.sin(a), math.cos(a), 0)); u = Vector((d.y, -d.x, 0)); p = F(a, 0, 1.6); rows = [[p + u * x + d * y + Z * z for x, y in ((-0.4, 0), (0.4, 0), (0.4, 2.2), (-0.4, 2.2))] for z in (0.0, zt)]; loft(B, rows, GU, ru, s=0.05); rows = [[p + u * x + d * (2.2 + y) + Z * z for x, y in ((-1.1, 0), (1.1, 0), (1.1, 0.4), (-1.1, 0.4))] for z in (0.0, zt - 0.5)]; loft(B, rows, mul(GU, 1.3), ru, s=0.05)
        for z in (4.5, 8.5, 12.5, 16.5): [spot(B, p + d * 1.15 + u * s * 0.44 + Z * z, u * s, 0.75, hx("#17191C"), mt, 7) for s in (-1, 1)]
    for z in (6.4, 15.6): rail(B, [F(-0.55 + 1.1 * k / 6, z, 2.0) for k in range(7)], 0.5, mul(GU, 1.15), mt, 4)
    for a in (-0.42, 0.42):                                                                                                             # props: old spars, a plank under their feet
        d = Vector((math.sin(a), math.cos(a), 0)); p = F(a, 0, 4.2); y1 = min(8.4, (8.9 - p.y) / d.y); rod(B, p + Z * 14.0 - d * 0.4, p + d * (y1 - 0.9) + Z * 0.7, 0.62, 6, OAK, cl, caps=True); rod(B, p + Z * 6.5 - d * 0.2, p + d * (y1 * 0.45) + Z * 4.0, 0.4, 5, OAKD, cl, caps=True); grab(B, lambda: rbeam(B, (0, 0, 0.4), (5.0, 1.8, 0.8), 0.1, OAKD, cl, "x", 0.08), T(*(p + d * (y1 - 1.1))) @ Rz(-a))
        torus(B, p + Z * 13.6 - d * 0.1, 0.85, 0.24, 8, 4, ROPEC, cl)
    def tarp(i, j): u, v = i / 6, j / 4; a = 0.10 + 0.30 * u; return F(a, 20.0 - 10.5 * v - 1.6 * math.sin(pi * u) * (1 - v) + 1.2 * u * v, 4.5 + 0.55 * math.sin(u * 13 + v * 2) * (0.3 + v) + 0.4 * v)          # a blanket hung up on the lee side
    skin(B, tarp, 6, 4, lambda i, j: mul(hx("#7C8A5E") if i not in (1, 4) else hx("#C9A860"), 1.0 + 0.05 * (j % 2)), cl, True, 0.05, 2.0); skin(B, lambda i, j: tarp(i, j) + Vector((0, -0.12, 0)), 6, 4, hx("#5C6848"), cl, False, 0.05, 2.0)
    for u in (0, 1): rail(B, [tarp(6 * u, 0) + Vector((0, 0, -0.2)), F(0.42 * (u * 1.0) , 21.0, 4.4)], 0.14, ROPEC, cl, 3)
    grab(B, lambda: drift(B, 0.6, -5.4, 21.2, 8.3, 6.6, SANDY, cl, 10, 20, 5), T(0, 0, -2)); grab(B, lambda: drift(B, 13.5, 0.0, 8.2, 5.4, 3.6, mul(SANDY, 1.03), cl, 14, 10, 3), T(0, 0, -1.6)); grab(B, lambda: drift(B, -7, 2.8, 7.4, 3.6, 2.6, mul(SANDY, 0.97), cl, 17, 9, 3), T(0, 0, -1.2))
    B.finish("lib_salv_shelter_ms6", ao=0.18, top=0.24, bounce=0.06)

@model
def lib_i9_emitter_ms6():   # x -8.20 .. 10.20, y -10.38 .. 12.45, z -0.26 .. 34.88 (six stand round the heartstone, the dish looks to -Y, a glow lies at z 30)
    B = Builder(); mt, dc = mats(B, "metal", "decal"); K[0] = 0.8; CI, CD, BR, VL = hx("#6E6488"), hx("#3C384E"), hx("#C79A4A"), hx("#A45CFF"); VH = hx("#E8D0FF")
    for k in range(3):                                                                                                                  # a surveyor's tripod: two tubes and a clamp to every leg, a spiked shoe
        a = tau * k / 3 + 0.3; f_ = Vector((math.cos(a) * 8.45, math.sin(a) * 8.45, 0.5)); h = Vector((math.cos(a) * 1.9, math.sin(a) * 1.9, 21.4)); m = f_.lerp(h, 0.46); d = (h - f_).normalized(); s = d.cross(Z).normalized()
        rod(B, f_, m + d * 1.5, 0.62, 8, hx("#9AA3AC"), mt); [rod(B, m + s * e, h + s * e * 1.2, 0.46, 7, CD, mt) for e in (-0.95, 0.95)]; grab(B, lambda: stack(B, [(1.75, 0.95, 0.4, -0.9), (1.9, 1.1, 0.45, -0.6), (1.9, 1.1, 0.45, 0.6), (1.75, 0.95, 0.4, 0.9)], CI, mt, 1), fr(m, d) if False else Matrix.Translation(m) @ Matrix((s, d.cross(s), d)).transposed().to_4x4()); turned(B, [(0.5, 0), (0.5, 0.7), (0.85, 0.8), (0.85, 1.2), (0.001, 1.25)], 8, BR, mt, fr(m + d.cross(s) * 1.0, d.cross(s)))
        turned(B, [(1.6, -0.26), (1.75, 0.1), (1.5, 0.5), (0.95, 0.75), (0.8, 1.6), (0.001, 1.7)], 10, lambda i, j: CD if j < 3 else BR, mt, T(f_.x, f_.y, 0)); stud(B, (f_.x + math.cos(a + 1.6) * 1.15, f_.y + math.sin(a + 1.6) * 1.15, 0.62), Z, 0.26, STEEL, mt, 4)
        g = f_.lerp(h, 0.40); rod(B, g - s * 0.0, Vector((0, 0, 9.4)), 0.26, 5, STEEL, mt)
    turned(B, [(0.001, 8.4), (0.7, 8.6), (0.9, 9.4), (0.7, 10.2), (0.5, 10.4), (0.5, 11.6)], 10, CI, mt, ID)
    turned(B, [(0.5, 11.4), (1.9, 11.8), (2.1, 12.4), (1.5, 12.8), (1.5, 20.6), (2.4, 20.9), (2.6, 21.6), (2.6, 23.0), (2.1, 23.5), (1.7, 24.4), (1.7, 25.4), (0.001, 25.6)], 14, lambda i, j: CD if j in (0, 1, 2) else hx("#4E2A86") if j == 3 else CI if j < 8 else hx("#8A93A0"), mt, ID)       # the column, its windings, the head
    for k in range(5): z = 13.8 + k * 1.45; torus(B, (0, 0, z), 2.15, 0.52, 14, 5, (VL, BR, VL, BR, VL)[k], mt)
    for k in range(3): a = tau * k / 3 + 0.3 + pi / 3; rod(B, pol(a, 2.75, 12.2), pol(a, 2.75, 21.2), 0.24, 5, BR, mt)
    D = Vector((0, -0.98, 0.19)).normalized(); C_ = Vector((0, -1.7, 29.2)); F_ = fr(C_, D)                                                                       # the yoke and the dish: aimed at the middle of the stone (100 away, 88 tall)
    for s in (-1, 1): grab(B, lambda: acrossx(B, [(-1.3, 24.6), (1.3, 24.6), (1.1, 28.6), (0.4, 30.3), (-0.9, 30.3), (-1.4, 29.0)], s * 2.35 - 0.35, s * 2.35 + 0.35, 0.12, CI, mt), T(0, 0.5, 0)); turned(B, [(0.95, 0), (0.95, 0.5), (0.5, 0.75), (0.001, 0.8)], 9, BR, mt, fr((s * 2.7, 0.3, 28.9), (s, 0, 0)))
    turned(B, [(0.001, -3.4), (1.5, -3.2), (1.9, -2.6), (1.9, -0.9), (2.3, -0.7)], 12, lambda i, j: CD if j < 2 else CI, mt, F_)
    turned(B, [(1.7, -1.0), (3.4, -0.55), (5.0, 0.35), (6.0, 1.45), (6.35, 1.62), (6.35, 1.95), (6.0, 1.95), (4.9, 0.75), (3.3, -0.12), (1.6, -0.5), (0.001, -0.6)], 20, lambda i, j: CI if j < 3 else BR if j < 6 else (hx("#8E86A8") if i % 2 else hx("#A49CBC")) if j < 8 else hx("#5A3C94"), mt, F_)
    for k in range(8):                                                                                                                  # ribs on its back
        a = k * tau / 8 + 0.2; q = [F_ @ Vector((math.cos(a) * r, math.sin(a) * r, z)) for r, z in ((2.0, -1.25), (3.5, -0.85), (5.1, 0.05), (6.1, 1.2))]; rail(B, q, 0.2, CD, mt, 4)
    for k in range(3): a = k * tau / 3 + pi / 2; rail(B, [F_ @ Vector((math.cos(a) * 5.7, math.sin(a) * 5.7, 1.5)), F_ @ Vector((math.cos(a) * 3.6, math.sin(a) * 3.6, 4.3)), F_ @ Vector((math.cos(a) * 0.9, math.sin(a) * 0.9, 5.5))], 0.17, BR, mt, 4)
    quartz(B, F_ @ Vector((0, 0, 0.0)), D, 1.15, 4.2, mt, 6, hx("#6A28C8"), VL, VH, 6, 0.7); turned(B, [(1.1, 5.0), (1.25, 5.3), (1.0, 6.2), (0.45, 6.6), (0.001, 6.7)], 10, lambda i, j: CD if j < 2 else VL, mt, F_)
    grab(B, lambda: (stack(B, [(1.9, 1.05, 0.3, -2.5), (2.05, 1.2, 0.35, -2.2), (2.05, 1.2, 0.35, 2.2), (1.9, 1.05, 0.3, 2.5)], CI, mt, 1), decal(B, (0, -1.24, 0.9), (1, 0, 0), (0, 0, 1), 2.8, 1.7, 6, dc), decal(B, (0, -1.24, -1.2), (1, 0, 0), (0, 0, 1), 2.8, 1.5, 2, dc)), T(0.0, -3.6, 17.8)); [rod(B, (x, -2.6, 17.8), (x, -1.2, 17.8), 0.3, 5, CD, mt) for x in (-0.9, 0.9)]
    swept(B, [(0.8, 1.8, 24.8), (1.8, 3.6, 21.0), (1.2, 4.0, 12.0), (2.6, 5.4, 3.0), (3.2, 8.4, 0.6), (2.0, 12.0, 0.4)], 0.42, hx("#2B2838"), mt, 6, 3); swept(B, [(-0.6, 1.8, 24.6), (-1.4, 3.4, 22.6), (-0.6, 2.4, 20.6)], 0.26, VL, mt, 5, 2); rod(B, (9.4, 1.6, 0.2), (9.9, 1.4, 0.2), 0.2, 4, CD, mt)
    for f in list(B.bm.faces):
        if B.facecol.get(f) in (VL, VH): B.fmul[f] = 1.35
    B.finish("lib_i9_emitter_ms6", ao=0.16, top=0.24, bounce=0.10)

@model
def lib_cr_hatch_ms6():   # x +-11.30, y -9.00 .. 9.20, z 0 .. 7.20 (hinges at +Y; on the crawler's deck and on the roof)
    B = Builder(); ru, mt, dc = mats(B, "rusty", "metal", "decal"); K[0] = 0.8; HB, LD = hx("#8A4A30"), hx("#B98A3E")
    f0 = set(B.bm.faces); stack(B, [(11.2, 8.9, 1.5, 0.0), (11.2, 8.9, 1.5, 0.45), (10.95, 8.65, 1.4, 0.65), (10.0, 7.7, 1.2, 0.8), (9.75, 7.45, 1.2, 1.3), (9.75, 7.45, 1.2, 3.5), (10.15, 7.85, 1.3, 3.8), (10.15, 7.85, 1.3, 4.25), (9.9, 7.6, 1.2, 4.4)], HB, ru, 3); run(B, since(B, f0), lambda c: mix(mul(HB, 0.8 + 0.25 * noise.noise(c * 0.3)), hx("#C06A38"), max(0, 0.9 * noise.noise(Vector((c.x * 0.5, c.y * 0.5, c.z * 0.12))) )))
    f0 = set(B.bm.faces); stack(B, [(9.5, 7.2, 1.3, 4.3), (9.7, 7.4, 1.4, 4.55), (9.7, 7.4, 1.4, 5.05), (9.2, 6.9, 1.3, 5.35), (7.9, 5.6, 1.2, 5.45), (7.5, 5.2, 1.2, 5.75), (3.0, 2.4, 1.0, 5.95)], LD, ru, 3); run(B, since(B, f0), lambda c: mix(LD, hx("#7A4426"), max(0, 0.15 + 1.1 * noise.noise(Vector((c.x * 0.28, c.y * 0.35, 7))))))
    for s in (-1, 1): rbeam(B, (s * 5.2, 0, 5.92), (0.9, 9.4, 0.62), 0.12, mul(LD, 0.86), ru, "y", 0.12); [stud(B, (s * 5.2, y, 6.2), Z, 0.26, STEEL, mt, 5) for y in (-3.8, 0, 3.8)]
    for k in range(7): x = -9.6 + k * 3.2; [stud(B, (x, s * 8.28, 0.60), Z, 0.40, STEEL, mt, 6) for s in (-1, 1)]
    for k in range(4): y = -5.4 + k * 3.6; [stud(B, (s * 10.55, y, 0.60), Z, 0.40, STEEL, mt, 6) for s in (-1, 1)]
    turned(B, [(1.5, 5.8), (1.5, 6.15), (0.75, 6.25), (0.6, 6.75), (0.95, 6.8), (0.95, 7.1), (0.001, 7.2)], 12, lambda i, j: mul(GRAPH, 1.2) if j < 4 else STEEL, mt, ID); torus(B, (0, 0, 6.75), 3.05, 0.34, 24, 7, hx("#C8402C"), mt); [rod(B, pol(k * tau / 5, 0.7, 6.72), pol(k * tau / 5, 2.95, 6.75), 0.22, 5, hx("#A8382A"), mt) for k in range(5)]
    for sx in (-1, 1):                                                                                                                  # swing bolts that clamp the lid: an eye on the coaming, the bolt, a wing nut on the lid's rim
        for y in (-4.4, 4.4): grab(B, lambda: (rbeam(B, (0, 0, 3.1), (0.8, 1.9, 1.1), 0.12, GRAPH, mt, "z", 0.05), rod(B, (0.25, 0, 3.0), (0.25, 0, 5.7), 0.3, 6, STEEL, mt), stack(B, [(0.95, 0.8, 0.25, 5.06), (0.95, 0.8, 0.25, 5.35)], GRAPH, mt, 1), turned(B, [(0.62, 5.4), (0.62, 5.75), (0.3, 5.95), (0.001, 6.0)], 6, STEEL, mt, T(0.25, 0, 0)), rbeam(B, (0.25, 0, 5.85), (0.3, 2.1, 0.5), 0.08, STEEL, mt, "y", 0.05)), T(sx * 10.05, y, 0) @ Rz(0 if sx > 0 else pi))
    for x in (-5.6, 5.6): rod(B, (x - 1.5, 8.35, 4.6), (x + 1.5, 8.35, 4.6), 0.62, 9, GRAPH, mt, caps=True); rod(B, (x - 1.9, 8.35, 4.6), (x + 1.9, 8.35, 4.6), 0.28, 6, STEEL, mt, caps=True); rbeam(B, (x, 7.6, 5.28), (2.3, 2.6, 0.4), 0.1, GRAPH, mt, "y", 0.08); rbeam(B, (x, 8.2, 3.3), (2.3, 1.1, 2.2), 0.12, GRAPH, mt, "z", 0.08); [stud(B, (x + e, 6.8, 5.46), Z, 0.25, STEEL, mt, 5) for e in (-0.7, 0.7)]
    rail(B, [(-2.6, -7.35, 4.8), (-2.6, -8.3, 4.95), (-2.1, -8.6, 5.0), (2.1, -8.6, 5.0), (2.6, -8.3, 4.95), (2.6, -7.35, 4.8)], 0.27, STEEL, mt, 6)                       # the lifting handle
    decal(B, (0, -7.50, 2.5), (1, 0, 0), (0, 0, 1), 3.4, 1.7, 5, dc); [decal(B, (x, -7.50, 2.4), (1, 0, 0), (0, 0, 1), 4.6, 1.1, 2, dc) for x in (-6.0, 6.0)]
    B.finish("lib_cr_hatch_ms6", ao=0.24, top=0.26, bounce=0.05)

@model
def lib_sand_sift_ms6():   # x -10.90 .. 10.63, y -9.08 .. 8.74, z -0.50 .. 7.40 (an outpost resource: under 700; the sieve leans back on its props, x -4.5 .. 3.5)
    B = Builder(); wd, mt, cl = mats(B, "wood", "metal", "cloth"); K[0] = 0.6; W = hx("#9A6A3C"); SW2 = hx("#E0C48E")
    grab(B, lambda: drift(B, 0.2, 1.4, 10.3, 7.1, 4.0, SW2, cl, 31, 15, 4), T(0, 0, -0.5)); grab(B, lambda: drift(B, -0.8, -5.0, 6.4, 3.9, 2.0, mul(SW2, 1.05), cl, 33, 11, 3), T(0, 0, -0.45))
    def sieve():
        for s in (-1, 1): rbeam(B, (s * 4.3, 0, 3.9), (0.75, 1.7, 8.6), 0.1, mul(W, 0.95 + 0.06 * s), wd, "z", 0.1)
        for z, w in ((7.6, 1.5), (0.3, 1.5)): rbeam(B, (0, 0.02, z), (7.8, w, 0.8), 0.1, mul(W, 1.08), wd, "x", 0.1)
        rbeam(B, (0, 0.55, 3.9), (7.8, 0.5, 0.5), 0.05, mul(W, 0.8), wd, "x", 0.05)
        for k in range(8): x = -3.4 + k * 0.97; rail(B, [(x, 0.1, 0.6), (x, 0.1, 7.3)], 0.085, hx("#B9BFC2"), mt, 3)
        for k in range(6): z = 1.4 + k * 1.03; rail(B, [(-3.9, 0.0, z), (3.9, 0.0, z)], 0.085, hx("#8E979C"), mt, 3)
        for x, z in ((-4.3, 7.6), (4.3, 7.6)): stud(B, (x, -0.86, z), (0, -1, 0), 0.26, STEEL, mt, 5)
    grab(B, sieve, T(-0.5, -2.7, 0.0) @ Rx(-0.42))
    for s in (-1, 1): rod(B, (-0.5 + s * 4.0, 0.6, 6.4), (-0.5 + s * 5.0, 5.0, -0.2), 0.36, 5, mul(W, 0.82), wd, caps=True)
    grab(B, lambda: (rod(B, (0, 0, 0.6), (0, 0, 7.4), 0.27, 6, OAKL, wd, caps=True), rbeam(B, (0, 0, 7.4), (1.7, 0.5, 0.5), 0.1, OAKL, wd, "x", 0.05), loft(B, [[(-0.35, -0.1, 1.3), (0.35, -0.1, 1.3), (0.35, 0.15, 1.3), (-0.35, 0.15, 1.3)], [(-1.15, -0.12, 0.7), (1.15, -0.12, 0.7), (1.15, 0.12, 0.7), (-1.15, 0.12, 0.7)], [(-1.1, -0.1, -1.2), (1.1, -0.1, -1.2), (1.1, 0.06, -1.2), (-1.1, 0.06, -1.2)]], STEEL, mt)), T(6.2, 1.6, 2.1) @ Ry(0.42) @ Rx(-0.12) @ Matrix.Scale(0.68, 4))
    for k, (x, y, z, r) in enumerate(((6.6, -4.4, 0.5, 1.35), (8.4, -3.0, 0.3, 0.9), (4.9, -6.0, 0.25, 0.75), (-7.4, -3.8, 0.35, 0.95), (7.4, -5.8, 0.1, 0.6))): rock(B, (x, y, z), (r, r * 0.85, r * 0.75), (hx("#8E7A66"), hx("#A8927A"), hx("#7C6C5C"))[k % 3], cl, k + 3, 1)
    B.finish("lib_sand_sift_ms6", ao=0.16, top=0.26, bounce=0.06)

# ==== batch 2: what is gathered along the roads (each under 700): clay bank, gravel bed, log, driftwood, scrap, barrel cactus; the rangers' flare case =
def spade(B, wd, mt, L=7.0, w=1.1, col=OAKL):
    """a digging spade, its blade's edge at z -1.9, the grip at z L"""
    rod(B, (0, 0, 0.5), (0, 0, L - 0.2), 0.25, 5, col, wd); rbeam(B, (0, 0, L), (1.7, 0.45, 0.45), 0.1, mul(col, 0.9), wd, "x", 0.05); loft(B, [[(-0.32, -0.16, 1.2), (0.32, -0.16, 1.2), (0.32, 0.16, 1.2), (-0.32, 0.16, 1.2)], [(-w, -0.1, 0.4), (w, -0.1, 0.4), (w, 0.08, 0.4), (-w, 0.08, 0.4)], [(-w * 0.95, -0.02, -1.3), (w * 0.95, -0.02, -1.3), (w * 0.95, 0.08, -1.3), (-w * 0.95, 0.08, -1.3)], [(-w * 0.3, 0, -1.9), (w * 0.3, 0, -1.9), (w * 0.3, 0.06, -1.9), (-w * 0.3, 0.06, -1.9)]], lambda c, n: STEEL if c.z < -0.6 else hx("#7A6A60"), mt)
@model
def lib_clay_bank_ms6():   # x -13.61 .. 13.66, y -9.69 .. 9.75, z -0.52 .. 8.70 (dug into from -Y in three steps; the spade at x 5)
    B = Builder(); st, wd, mt = mats(B, "stone", "wood", "metal"); K[0] = 0.7; CL, WET, DRY = hx("#C2714A"), hx("#8E4A32"), hx("#DDA078"); N = 20; TOP = 5.4
    LV = (-0.5, 0.0, 1.75, 1.85, 3.5, 3.6, 5.2); STEP = (0.0, 0.0, 0.0, 1.8, 1.8, 3.55, 3.55)                                                     # the front keeps the width of the step it stands on
    def rad(a, z, zs):
        w = max(0.0, min(1.0, (-math.sin(a + 0.25) + 0.10) * 1.6)); s =  lambda q: max(0.0, 1 - max(q, 0) / (TOP + 0.75)) ** 0.62; q = s(z) * (1 - w) + (s(zs) - 0.05 * max(0, z - zs)) * w
        return q * (1 + (0.05 if zs < 1 else 0.04 + 0.18 * w) *  noise.noise(Vector((math.cos(a) * 2.6, math.sin(a) * 2.6, 4.0 + zs))) + 0.05 * noise.noise(Vector((math.cos(a) * 2, math.sin(a) * 2, 1))))
    rows = [[(0.3 + math.cos(k / N * tau) * 12.7 * rad(k / N * tau, z, zs), 0.4 + math.sin(k / N * tau) * 9.0 * rad(k / N * tau, z, zs), z + (0.35 * noise.noise(Vector((k * 0.7, z, 2))) if z > 3.4 else 0)) for k in range(N)] for z, zs in zip(LV, STEP)]
    f0 = set(B.bm.faces); loft(B, rows, CL, st, s=0.05, sharp=0.55); fs = since(B, f0)
    for f in fs:
        c, n = f.calc_center_median(), f.normal; cut_ = c.y < -1 and abs(n.z) < 0.55; g = 0.10 * noise.noise(c * 0.45); paint(B, [f], mul(mix(WET, CL, 0.25 + c.z * 0.1) if cut_ else mix(CL, DRY, 0.45 + 0.6 * n.z - 0.4 if n.z > 0.5 else 0.15), 1 + g), st, 0.05, 0.55)
    for x, y, z, h, a in ((-6.4, -7.05, 0.15, 1.5, 0.1), (-1.8, -7.75, 0.15, 1.5, 0.0), (2.6, -7.55, 0.15, 1.45, -0.06), (-4.6, -5.55, 2.0, 1.4, 0.1), (0.6, -5.85, 2.0, 1.4, 0.0)):                                       # the bright slices a spade leaves
        b = onto(B, (x, 0, z + 0.75), (0, -1, 0))[0]; w = 0.85; f = B.bm.faces.new([B.bm.verts.new((x + dx, b.y - 0.10 + dy, z + dz)) for dx, dy, dz in ((-w, 0, 0), (w, 0, 0), (w * 0.9, 0.05, h), (-w * 0.8, 0.05, h * 0.92))]); paint(B, [f], hx("#D8845A"), st); f.smooth = False
    for k, (x, y, z, a) in enumerate(((-8.6, -7.6, 0.75, 0.3), (-6.0, -8.5, 0.75, -0.15), (-7.4, -7.9, 2.2, 0.1))): grab(B, lambda: rbeam(B, (0, 0, 0), (2.7, 1.7, 1.4), 0.25, mul((CL, hx("#B0603C"), hx("#CC7C54"))[k], 1.0), st, "x", 0.2), T(x, y, z) @ Rz(a))                 # cut blocks, set out to dry
    for k, (x, y, r) in enumerate(((1.4, -8.6, 0.85), (3.4, -9.0, 0.6), (10.6, -6.4, 1.1), (12.2, -4.6, 0.7), (-12.0, -5.2, 0.8), (6.8, -8.3, 0.75))): rock(B, (x, y, r * 0.35), (r * 1.2, r, r * 0.8), mul(CL, 0.8 + 0.1 * (k % 3)), st, k + 2, 1)
    b = onto(B, (5.0, -1.0, 4.0), Z)[0]; grab(B, lambda: spade(B, wd, mt, 5.8), T(b.x, b.y - 0.3, b.z + 0.1) @ Ry(0.20) @ Rx(-0.10) @ Matrix.Scale(0.60, 4))
    B.finish("lib_clay_bank_ms6", ao=0.18, top=0.26, bounce=0.06)
@model
def lib_gravel_bed_ms6():   # x -13.35 .. 12.19, y -9.03 .. 10.50, z -0.90 .. 8.01 (a washed bank; the spade in its foot at (7, -6))
    B = Builder(); st, wd, mt = mats(B, "stone", "wood", "metal"); K[0] = 0.7; rnd = random.Random(SEED6 + 22); PC = (hx("#A9A39A"), hx("#8C857C"), hx("#C9C1B2"), hx("#7A6E66"), hx("#B49A82"), hx("#93A0A2"))
    f0 = set(B.bm.faces); grab(B, lambda: drift(B, -0.4, 0.6, 12.4, 9.1, 7.0, hx("#93887A"), st, 41, 15, 5), T(0, 0, -0.8)); fs = since(B, f0)
    paint(B, fs, hx("#9A8E80"), st, 0.12, 2.0); run(B, fs, lambda c: mix(hx("#7E7060"), hx("#B2A99C"), 0.5 + 1.1 * noise.noise(c * 0.7)))
    for k in range(23):                                                                                                                # cobbles bedded in it, the big ones low
        a = k * 2.39996; t = ((k + 0.6) / 23) ** 0.62; x, y = -0.4 + math.cos(a) * 11.0 * t, 0.6 + math.sin(a) * 7.9 * t; r = rnd.uniform(0.75, 1.1) + 0.75 * t * rnd.random(); p = onto(B, (x, y, 0), Z)[0]; rock(B, (p.x, p.y, max(p.z, 0.0) + r * 0.12), (r * 1.25, r * rnd.uniform(0.85, 1.1), r * 0.8), mul(PC[k % 6], rnd.uniform(0.88, 1.08)), st, k + 60, 1)
    grab(B, lambda: spade(B, wd, mt, 8.4, 1.15), T(7.6, -5.9, 0.5) @ Rz(0.5) @ Ry(0.30) @ Rx(-0.16) @ Matrix.Scale(0.84, 4))
    B.finish("lib_gravel_bed_ms6", ao=0.16, top=0.28, bounce=0.07)
def limb(B, pts, rad, seg, col, mi, seed, ridge=0.16, twist=0.5, vale=None, end=None):
    """a weathered trunk or limb: ridged and grooved along its length, the grooves dark, slowly turning"""
    P = [Vector(p) for p in pts]; rows, up, cl = [], None, {}; vale = vale or mul(col, 0.62)
    for i, (p, r) in enumerate(zip(P, rad)):
        t = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized(); up = t.orthogonal().normalized() if up is None else (up - t * up.dot(t)).normalized(); w = t.cross(up); rw = []
        for k in range(seg): a = k / seg * tau + i * twist * 0.3; q = noise.noise(Vector((k * 1.9 + seed, i * 0.35, seed * 0.7))); v = p + (up * math.cos(a) + w * math.sin(a)) * r * (1 + ridge * (1 if k % 2 else -1) + ridge * q); rw.append(v); cl[(round(v.x, 3), round(v.y, 3), round(v.z, 3))] = mul(col if k % 2 else vale, 1 + 0.35 * q)
        rows.append(rw)
    f0 = set(B.bm.faces); loft(B, rows, col, mi, (True, True), s=0.05, sharp=1.1); fs = since(B, f0); run(B, fs, lambda c: cl.get((round(c.x, 3), round(c.y, 3), round(c.z, 3)), col))
    if end:
        for f in fs:
            if len(f.verts) == seg: paint(B, [f], end, mi)
    return rows
@model
def lib_log_ms6():   # x -15.13 .. 12.77, y -4.88 .. 5.09, z -0.33 .. 6.91 (a fallen trunk: its root plate at -X, sawn off at +X)
    B = Builder(); wd, cl = mats(B, "wood", "cloth"); K[0] = 0.6; BK, IN = hx("#8E6C4C"), hx("#D9B27C"); rnd = random.Random(SEED6 + 23)
    rows = limb(B, [(-13.2, 0.4, 2.7), (-11.5, 0.35, 2.55), (-8, 0.0, 2.4), (-4, -0.25, 2.3), (0, 0.1, 2.25), (4, 0.35, 2.1), (8.2, 0.05, 2.0), (12.35, -0.3, 1.95)], (2.95, 2.7, 2.5, 2.4, 2.3, 2.2, 2.05, 1.9), 12, BK, wd, 5, 0.10, 0.25, hx("#5E4430"), IN)
    ring_ = rows[-1]; c = sum(ring_, Vector()) / len(ring_); ax = (c - sum(rows[-2], Vector()) / len(rows[-2])).normalized()                       # sawn off clean: a dark rim of bark, the rings, a crack in the heartwood
    RG = ((1.0, 0.86, hx("#6E4E34")), (0.86, 0.68, hx("#E2BE8A")), (0.68, 0.56, hx("#B98650")), (0.56, 0.38, hx("#DDB47C")), (0.38, 0.27, hx("#B07C48")), (0.27, 0.0, hx("#CFA068"))); G = lambda k, e: c + (ring_[k % 12] - c) * e + ax * 0.06
    for e0, e1, q in RG:
        for k in range(12): f = B.bm.faces.new([B.bm.verts.new(v) for v in ((G(k, e0), G(k + 1, e0), G(k + 1, e1), G(k, e1)) if e1 else (G(k, e0), G(k + 1, e0), c + ax * 0.06))]); f.normal_update(); f.normal_flip() if f.normal.dot(ax) < 0 else None; paint(B, [f], q, wd)
    f = B.bm.faces.new([B.bm.verts.new(v) for v in (c + ax * 0.10 + Vector((0, 0.1, 0.05)), c + ax * 0.10 + Vector((0, -0.05, -0.12)), G(4, 0.8) + ax * 0.04)]); f.normal_update(); f.normal_flip() if f.normal.dot(ax) < 0 else None; paint(B, [f], hx("#4A3222"), wd)
    for k, (a, L) in enumerate(((0.45, 4.2), (1.35, 4.1), (2.3, 4.4), (3.35, 4.2), (4.35, 2.5), (5.5, 3.1))): d = Vector((0, math.cos(a), math.sin(a))); o = Vector((-13.0, 0.4, 2.7)); q = [o + d * 1.4 + Vector((0.7, 0, 0)), o + d * L * 0.62 + Vector((-0.8, 0, 0)), o + d * L + Vector((-1.7 - 0.2 * (k % 3), 0.5 * math.sin(k * 2), 0))]; q[2].z = max(q[2].z, 0.05); limb(B, q, (1.35, 0.8, 0.22), 6, BK, wd, k + 10, 0.12, 0.3, hx("#5E4430"))      # roots torn out of the ground
    for x, a, L, r in ((-3.4, 1.05, 3.4, 0.7), (3.6, 1.95, 3.0, 0.62), (7.0, 1.3, 2.3, 0.5)): d = Vector((0.35, math.cos(a), math.sin(a))); o = Vector((x, 0.0, 2.2)); limb(B, [o + d * 1.5, o + d * (1.5 + L * 0.5), o + d * (1.5 + L * 0.93)], (r * 1.4, r, r * 0.75), 6, BK, wd, int(x) + 30, 0.12, 0.3, hx("#5E4430"), IN)                                                      # broken branches
    for k in range(5): a = -0.35 - 0.28 * (k % 2); x = -9.2 + k * 1.15 + 0.3 * (k % 2); p = onto(B, (x, 0, 2.3), (0, math.cos(a + pi), -math.sin(a + pi)))[0]; r = 0.95 - 0.1 * k; fan = [p + Vector((math.cos(q) * r, -math.sin(q) * r * 0.9, 0)) for q in (0, 0.8, 1.57, 2.35, pi)]; flat(B, fan[::-1], hx("#E2A85A"), cl); flat(B, [v - Z * 0.16 for v in fan], hx("#F4E2BC"), cl)      # shelf fungus
    for k in range(5): x, y = rnd.uniform(-9, 11), (-3.7, 3.8, -3.6, 3.7, -3.8)[k]; grab(B, lambda: flat(B, [(-0.9, -0.35, 0.10), (0.8, -0.45, 0.05), (1.0, 0.3, 0.12), (-0.7, 0.4, 0.05)], (BK, IN)[k % 2], wd), T(x, y, 0) @ Rz(k * 1.3))
    B.finish("lib_log_ms6", ao=0.22, top=0.28, bounce=0.08)
@model
def lib_driftwood_ms6():   # x -16.29 .. 11.29, y -6.99 .. 6.63, z -1.01 .. 4.67 (bleached limbs and a root ball at -X, a net rope and a glass float caught in it)
    B = Builder(); wd, cl, mt = mats(B, "wood", "cloth", "metal"); K[0] = 0.6; W1, W2, VA = hx("#D9D2C4"), hx("#C4BBAA"), hx("#8A8274"); rnd = random.Random(SEED6 + 24)
    limb(B, [(-11.5, -2, 1.5), (-8, -1.6, 1.8), (-4, -1.1, 2.0), (0, -1.8, 1.8), (4, -2.6, 1.6), (7.5, -1.7, 1.4), (10.6, -0.4, 1.7)], (2.3, 1.9, 1.7, 1.45, 1.2, 0.9, 0.45), 8, W1, wd, 3, 0.13, 0.55, VA)
    limb(B, [(-8.5, 4.2, 0.8), (-5, 2.6, 1.7), (-1, 1.5, 2.9), (3, 2.4, 3.6), (7, 4.4, 3.2), (10.6, 6.1, 2.2)], (1.0, 1.35, 1.25, 1.0, 0.75, 0.3), 7, W2, wd, 7, 0.14, 0.6, VA)
    limb(B, [(-3.2, -6.2, 0.6), (-0.5, -4.2, 1.3), (2.6, -0.6, 3.0), (5.2, 0.9, 3.3)], (0.75, 1.0, 0.85, 0.35), 6, mul(W1, 0.95), wd, 11, 0.13, 0.6, VA)
    for p, q, r in (((4, 2.6, 3.7), (5.8, 1.6, 4.55), 0.42), ((6.0, -2.2, 1.5), (7.8, -4.3, 2.4), 0.42), ((-4.5, -1.2, 3.2), (-3.4, -0.2, 4.4), 0.5)): limb(B, [p, Vector(p).lerp(Vector(q), 0.55), q], (r * 1.3, r, r * 0.55), 6, W2, wd, 20, 0.1, 0.3, VA, hx("#B8AA90"))
    for k, (a, L) in enumerate(((0.35, 4.2), (1.2, 3.2), (2.0, 3.0), (2.9, 4.4), (3.7, 3.4), (5.6, 3.3))): d = Vector((0, math.cos(a), math.sin(a) * 0.8)); o = Vector((-11.4, -2, 1.6)); q =  [o + d * 1.0, o + d * L * 0.6 + Vector((-1.7, 0, 0)), o + d * L + Vector((-3.6 - 0.35 * (k % 3), 0.6 * math.sin(k), 0.2))]; q[2].z = max(q[2].z, -0.4); limb(B, q, (0.95, 0.6, 0.12), 5, mul(W1, 0.96), wd, k + 40, 0.12, 0.4, VA)
    swept(B, [(1.8, -3.4, 1.4), (2.6, -4.6, 0.3), (4.6, -5.4, 0.15), (5.6, -4.4, 0.15)], 0.2, ROPEC, cl, 4, 1); ball(B, (6.4, -4.6, 0.95), 1.15, hx("#5FB39A"), mt, 12); stud(B, (6.0, -5.42, 1.5), (-0.3, -0.8, 0.6), 0.34, hx("#D8FFF0"), mt, 5)
    for k in range(5): x, y, r = ((-6, -5.6, 0.7), (-9.4, 1.8, 0.6), (9.2, 2.2, 0.8), (3.0, 5.2, 0.6), (8.8, -4.6, 0.6))[k]; rock(B, (x, y, 0.1), (r * 1.2, r, r * 0.7), (hx("#A79C8C"), hx("#84786A"))[k % 2], cl, k + 5, 1)
    B.finish("lib_driftwood_ms6", ao=0.20, top=0.28, bounce=0.08)
@model
def lib_scrap_ms6():   # x -11.41 .. 11.89, y -9.24 .. 8.95, z -1.00 .. 9.14 (a heap by the road: corrugated iron, a wheel at (7, -4), a bent pipe, a broken crate)
    B = Builder(); ru, mt, wd, cl = mats(B, "rusty", "metal", "wood", "cloth"); K[0] = 0.55; TIN, TR = hx("#A9B4B8"), hx("#A65F3A")
    grab(B, lambda: drift(B, 0, 0, 11.6, 9.0, 3.2, SANDY, cl, 51, 14, 3), T(0, 0, -0.9))
    def tin():                                                                                                                         # a sheet of corrugated iron, one corner folded over
        def P(i, j): u, v = i / 14, j / 2; return Vector(((u - 0.5) * 12.5, 0.38 * (1 if i % 2 else -1) + 1.3 * v * v, v * (8.9 - (0, 0.3, 0.2, 0, 0.5, 1.5, 1.9, 1.1, 0.4, 0.2, 0, 0.6, 1.2, 2.6, 3.4)[i])))
        co = lambda i, j: mix(TIN, TR, 0.75 if (i // 5 + j) % 3 == 0 else 0.15 * (i % 3)); skin(B, P, 14, 2, co, mt, s=0.06, sharp=0.5); skin(B, lambda i, j: P(i, j) + Vector((0, 0.09, 0)), 14, 2, lambda i, j: mul(TR, 0.8), mt, True, 0.06, 0.5)
    grab(B, tin, T(-1.8, 0.6, 0.2) @ Rz(0.35) @ Rx(-0.12) @ Ry(0.05)); grab(B, lambda: tornplate(B, 7.5, 6.5, 71, hx("#5E7F8C"), ru, mt, 0.35, 0.8, True), T(5.4, 3.0, 0.6) @ Rz(-0.75) @ Rx(-0.35))
    def wheel():                                                                                                                       # a cart's wheel, its tyre split
        torus(B, (0, 0, 0), 3.75, 0.62, 20, 5, hx("#33343A"), cl); turned(B, [(3.3, -0.35), (3.05, -0.5), (3.05, 0.5), (3.3, 0.35)], 20, TR, ru, ID); turned(B, [(0.001, -0.8), (0.85, -0.7), (0.85, 0.7), (0.001, 0.95)], 10,  hx("#8E8A86"), mt, ID); [rod(B, pol(q * tau / 5 + 0.3, 0.7, 0), pol(q * tau / 5 + 0.3, 3.2, 0), 0.26, 5, mul(TR, 0.9), ru) for q in range(5) if q != 3]
    grab(B, wheel, T(6.8, -4.2, 3.9) @ Rz(1.05) @ Ry(pi / 2 - 0.25))
    pipe(B, [(-9.6, 4.4, 0.5), (-6.4, 5.0, 2.2), (-2.6, 6.0, 2.5), (1.4, 7.6, 0.7)], [0.85] * 4, hx("#8A9298"), mt, 7, 1)
    def crate():
        for k in range(3): rbeam(B, (-2.2 + k * 2.2, 0, 1.9 + 0.3 * (k == 1)), (0.45, 1.5, 4.2 - 0.9 * k), 0.05, mul(OAK, 0.9 + 0.08 * k), wd, "z", 0.05)
        for z, L in ((0.9, 6.0), (2.9, 4.4)): rbeam(B, (-0.3 if z > 2 else 0, -0.45, z), (L, 0.35, 1.0), 0.05, OAKL, wd, "x", 0.05)
    grab(B, crate, T(-6.4, -5.6, 0.3) @ Rz(0.35) @ Rx(-0.32)); turned(B, [(0.001, 0.3), (0.8, 0.3), (0.8, 0.42), (1.4, 0.42), (1.7, -0.2)], 12,  lambda i, j: hx("#C79A4A") if j > 1 else INK, mt, fr((0.6, -6.6, 1.0), (0.2, -0.5, 1)))
    for x, y, a in ((3.2, -7.8, 0.5),): rod(B, (x, y, 0.18), (x + math.cos(a) * 1.7, y + math.sin(a) * 1.7, 0.26), 0.2, 5, TR, ru)
    B.finish("lib_scrap_ms6", ao=0.20, top=0.26, bounce=0.06)
@model
def lib_cactus_ms6():   # x -7.40 .. 9.40, y -6.50 .. 6.25, z -0.30 .. 9.80 (three barrel cacti in flower)
    B = Builder(); cl, = mats(B, "cloth"); K[0] = 0.7; RG, VL_ = hx("#8FB45A"), hx("#2F5A34"); rnd = random.Random(SEED6 + 26)
    for j, (x, y, r, h, n, s) in enumerate(((-1.2, 1.0, 4.4, 7.8, 8, 1), (5.3, -2.0, 2.9, 4.9, 6, 2), (-1.9, -4.1, 1.8, 3.2, 5, 3))):
        q = (0.0, 0.20, 0.45, 0.70, 0.89) if j == 0 else (0.0, 0.42, 0.86); rw = ribbed(B, [(x + 0.15 * h * 0.12 * k, y, -0.3 + h * t) for k, t in enumerate(q)], [r * w for w in ((0.78, 0.99, 1.06, 0.98, 0.76) if j == 0 else (0.84, 1.08, 0.78))], n, cl, RG, VL_, seed=s); spines(B, rw[:-1], cl, rnd, 5, 0.75)
        c = sum(rw[-1], Vector()) / len(rw[-1]); loft(B, [[c + Vector((math.cos(q * tau / 7) * e, math.sin(q * tau / 7) * e, zz)) for q in range(6)] for e, zz in ((r * 0.43, -0.16), (r * 0.34, 0.20), (r * 0.12, 0.42))], hx("#DDD2AE"), cl, (False, True), s=0.05, sharp=1.2)
        for k in range((4, 2, 1)[j]): a = k / (4, 2, 1)[j] * tau + j + 0.6; d = Vector((math.cos(a) * 0.7, math.sin(a) * 0.7, 1)); bloom(B, c + Vector((math.cos(a), math.sin(a), 0)) * r * 0.42, d, 0.85 if j == 0 else 0.7, (hx("#E8457A"), hx("#F2B63C"), hx("#F07CA4"))[(k + j) % 3], cl)
    for k, (x, y, r) in enumerate(((-5.9, -1.9, 1.2), (3.0, -5.3, 1.0), (7.9, 1.7, 1.1))): rock(B, (x, y, r * 0.3), (r * 1.2, r, r * 0.8), (hx("#A98A70"), hx("#8A7260"))[k % 2], cl, k + 3, 1)
    B.finish("lib_cactus_ms6", ao=0.18, top=0.24, bounce=0.06)
@model
def lib_flare_case_ms6():   # x -7.62 .. 12.68, y -7.28 .. 6.22, z 0 .. 9.40 (the rangers' case, open to -Y, one flare rolled out to the right)
    B = Builder(); ru, mt, cl, dc = mats(B, "rusty", "metal", "cloth", "decal"); K[0] = 0.75; GR, GD, FOAM, RED, CAPC, OR_ = hx("#4E7A4A"), hx("#38593A"), hx("#33363A"), hx("#D23A2C"), hx("#F0EAD8"), hx("#E8842E")
    grab(B, lambda: drift(B, -0.6, -0.4, 7.0, 6.4, 1.0, SANDY, cl, 61, 14, 2), T(0, 0, 0.0))
    M0 = T(-0.8, 0, 0); stack(B, [(5.6, 3.7, 0.9, 0.15), (6.0, 4.1, 1.0, 0.6), (6.1, 4.2, 1.0, 3.5), (6.3, 4.4, 1.05, 3.6), (6.3, 4.4, 1.05, 4.15), (6.0, 4.1, 0.95, 4.2), (5.75, 3.85, 0.9, 3.75)], GR, cl, 3, M=M0); stack(B, [(5.7, 3.8, 0.85, 3.5), (5.7, 3.8, 0.85, 3.85)], FOAM, cl, 2, M=M0)
    for x in (-4.6, -0.8, 3.0): [rbeam(B, (x, s * 4.22, 2.0), (1.0, 0.36, 2.7), 0.12, GD, cl, "z", 0.08) for s in (-1, 1)]                                       # ribs pressed into the shell
    def flare(L=8.4, open_=False):
        turned(B, [(0.001, -L / 2), (0.62, -L / 2), (0.66, -L / 2 + 0.15), (0.66, 0.9), (0.70, 0.95), (0.70, 1.55), (0.66, 1.6), (0.66, L / 2 - 1.1)], 9, lambda i, k: CAPC if k == 4 else RED, cl, ID)
        if open_: turned(B, [(0.45, L / 2 - 1.7), (0.42, L / 2 - 0.7), (0.001, L / 2 - 0.5)], 8,  hx("#3A3030"), cl, ID)
        else: turned(B, [(0.72, L / 2 - 1.2), (0.74, L / 2 - 0.3), (0.62, L / 2), (0.001, L / 2)], 9, CAPC, cl, ID)
    for k in range(5): grab(B, flare, T(-0.9 + (0.25 if k % 2 else 0), -2.7 + k * 1.35, 4.42) @ Ry(pi / 2 if k != 3 else -pi / 2))
    def lid():
        stack(B, [(6.3, 2.5, 0.9, -0.55), (6.3, 2.5, 0.9, 0.0), (6.1, 2.35, 0.95, 0.35), (5.7, 1.95, 0.9, 0.62)], GR, cl, 3); stack(B, [(5.7, 1.95, 0.7, -0.60), (5.6, 1.85, 0.7, -0.75)], FOAM, cl, 2)
        for x in (-3.8, 0.0, 3.8): rbeam(B, (x, 0, 0.62), (1.0, 4.0, 0.3), 0.1, GD, cl, "y", 0.08)
        for x in (-3.4, 3.4): rbeam(B, (x, 0, -0.86), (0.7, 3.9, 0.14), 0.04, OR_, cl, "y", 0.03)
        decal(B, (0, 0.1, -0.80), (1, 0, 0), (0, 1, 0), 3.6, 2.4, 5, dc)
    grab(B, lid, T(-0.8, 4.95, 6.72) @ Rx(-pi / 2 - 0.10) @ Rz(pi))
    for x in (-4.6, 3.0): rod(B, (x - 1.0, 4.62, 4.15), (x + 1.0, 4.62, 4.15), 0.32, 7, STEEL, mt, caps=True)
    for x in (-4.4, 2.8): rbeam(B, (x, -4.55, 3.5), (1.5, 0.35, 1.5), 0.12, hx("#A9B0B4"), mt, "z", 0.08); rbeam(B, (x, -4.85, 3.2), (0.7, 0.3, 1.1), 0.1, STEEL, mt, "z", 0.05)
    rail(B, [(-2.4, -4.3, 2.5), (-2.4, -5.0, 2.5), (-2.1, -5.2, 2.5), (0.5, -5.2, 2.5), (0.8, -5.0, 2.5), (0.8, -4.3, 2.5)], 0.26, INK, cl, 6); decal(B, (-0.8, -4.56, 1.35), (1, 0, 0), (0, 0, 1), 2.6, 1.3, 4, dc)
    for sx in (-1, 1): [ball(B, (-0.8 + sx * 5.6, sy * 3.7, 0.72), (0.75, 0.75, 0.65), INK, cl, 6) for sy in (-1, 1)]
    grab(B, lambda: flare(7.6, True), T(9.1, -3.4, 0.75) @ Rz(0.38) @ Ry(pi / 2 + 0.03)); grab(B, lambda: turned(B, [(0.001, 0), (0.62, 0), (0.74, 0.3), (0.74, 1.7), (0.6, 1.7), (0.55, 0.5), (0.001, 0.45)], 10, CAPC, cl, ID), T(9.4, -6.2, 0.74) @ Rz(0.9) @ Ry(pi / 2))
    rbeam(B, (-0.8, 4.9, 9.0), (1.2, 0.4, 0.8), 0.08, OR_, cl, "z", 0.05)
    B.finish("lib_flare_case_ms6", ao=0.18, top=0.26, bounce=0.06)

# ==== batch 3: the outpost's hand tools (four kinds in six metals: grip at the origin, handle +Z, the edge to +X) and the two felling marks ====
TIER6 = {"stone": (hx("#8E887E"), hx("#6E685F"), hx("#BDB6A8")), "iron": (hx("#6A7078"), hx("#4A4F56"), hx("#B9C0C6")), "steel": (hx("#B4C0C8"), hx("#7E8A94"), hx("#F2F7FA")), "diamond": (hx("#8FCFE4"), hx("#5FA6C4"), hx("#EFFCFF")), "emerald": (hx("#2FA468"), hx("#157A48"), hx("#A8F5CC")), "starmetal": (hx("#A878E0"), hx("#6E46B0"), hx("#F2DCFF"))}
def tool6(kind, tier):
    B = Builder(); B.fmul = {}; wd, mt = mats(B, "wood", "metal"); K[0] = 0.8; C, D, E = TIER6[tier]; gem = tier in ("diamond", "emerald", "starmetal"); stone_ = tier == "stone"; rnd = random.Random(SEED6 + len(kind) * 7 + len(tier)); COL = hx("#D9A94A") if gem else hx("#5A5048") if stone_ else hx("#3E434A"); TOPZ = 10.6 if kind == "axe" else 10.3 if kind == "pickaxe" else 10.0 if kind == "shovel" else 5.0
    zs = [-1.5, -1.25, -0.9, 2.4, TOPZ * 0.62, TOPZ - 0.3, TOPZ]; rr = [0.36, 0.56, 0.42, 0.38, 0.35, 0.40, 0.38]; cx = [0.05, 0.02, 0, 0.04, 0.10, 0.02, 0]                                       # an ash handle: a knob at the end, a slight sweep, oval in the hand
    f0 = set(B.bm.faces); loft(B, [[(x + math.cos(a) * r, math.sin(a) * r * 0.82, z) for a in [k / 7 * tau for k in range(7)]] for x, r, z in zip(cx, rr, zs)], hx("#B58550"), wd, s=0.08, sharp=1.3); run(B, since(B, f0), lambda c: mul(mix(hx("#7A5230"), hx("#C8965C"), 0.6 + 0.5 * noise.noise(Vector((c.x * 3, c.y * 3, c.z * 0.35)))), 1.0))
    wrap = (hx("#8E3A2A"), hx("#6E2A20")) if not gem else ((hx("#2F4A78"), hx("#22365A")) if tier == "diamond" else (hx("#5A3A26"), hx("#42291A")) if tier == "emerald" else (hx("#3A2A5E"), hx("#2A1E46")))
    turned(B, [(0.42, -0.85), (0.58, -0.7), (0.50, -0.3), (0.58, 0.05), (0.50, 0.4), (0.58, 0.75), (0.50, 1.1), (0.57, 1.4), (0.40, 1.6)], 9, lambda i, k: wrap[k % 2], wd, ID)                              # the leather, wound round
    def tone(fs, amp=0.10):                                                                                                             # facets that catch the light one by one
        for f in fs: f.normal_update(); f.smooth = False; B.fmul[f] = (1.12 if gem else 1.0) + rnd.uniform(-amp, amp) * (1.6 if gem or stone_ else 0.7)
    def solid(rows, col, sh=0.35, soft=False): g0 = set(B.bm.faces); loft(B, rows, col, mt, s=0.08, sharp=sh); fs = since(B, g0); None if soft else tone(fs); return fs
    def collar(z0, z1, rx, ry): fs = since(B, set(B.bm.faces)); stack(B, [(rx * 0.92, ry * 0.92, 0.2, z0), (rx, ry, 0.24, z0 + 0.18), (rx, ry, 0.24, z1 - 0.18), (rx * 0.92, ry * 0.92, 0.2, z1)], COL, mt, 1)
    if kind == "axe":
        S = ((-0.62, 8.35, 10.75, 0.55),  (0.75, 8.35, 10.75, 0.55), (1.7, 8.55, 10.55, 0.34), (2.9, 8.05, 10.95, 0.22), (3.75, 7.55, 11.25, 0.13)); rows = [[(x, -t, z0), (x, -t * 1.12, (z0 + z1) / 2), (x, -t, z1), (x, t, z1), (x, t * 1.12, (z0 + z1) / 2), (x, t, z0)] for x, z0, z1, t in S]; solid(rows, C, 0.7, True)
        edge = [(4.05, 7.25), (4.42, 8.35), (4.52, 9.4), (4.40, 10.5), (4.05, 11.4)]; back = [(3.72, 7.55 + (11.25 - 7.55) * t) for t in (0, 0.25, 0.5, 0.75, 1)]; tk = lambda z: 0.135 + 0.013 * (1 - abs(z - 9.4) / 1.9)
        for s in (-1, 1):
            for j in range(4): q = [(back[j][0], s * tk(back[j][1]), back[j][1]), (edge[j][0], 0, edge[j][1]), (edge[j + 1][0], 0, edge[j + 1][1]), (back[j + 1][0], s * tk(back[j + 1][1]), back[j + 1][1])]; f = B.bm.faces.new([B.bm.verts.new(v) for v in (q if s < 0 else q[::-1])]); paint(B, [f], E, mt)
        for z, a in ((7.55, 0), (11.25, 1)): q = [(3.72, -0.135, z), (3.72, 0.135, z), (edge[-a][0], 0, edge[-a][1])]; f = B.bm.faces.new([B.bm.verts.new(v) for v in (q if a else q[::-1])]); paint(B, [f], D, mt)
        solid([[(-0.62 - x, y, 9.55 + z) for y, z in ((-w, -h), (w, -h), (w, h), (-w, h))] for x, w, h in ((-0.1, 0.40, 0.75), (0.28, 0.46, 0.85), (0.42, 0.36, 0.7))], D) if not stone_ else None
        loft(B, [[(x, y, z) for x, y in ((-0.3, -0.12), (0.3, -0.12), (0.3, 0.12), (-0.3, 0.12))] for z in (10.4, 10.9)], hx("#D8C08A"), wd, s=0.08)                                                  # the wedge in the eye
    elif kind == "pickaxe":
        P = [(-6.15, 8.05), (-5.0, 8.85), (-3.2, 9.6), (-1.2, 10.0), (0, 10.08), (1.2, 10.0), (3.2, 9.6), (5.0, 8.85), (6.15, 8.05)]; H = [(0.04, 0.05), (0.28, 0.34), (0.42, 0.44), (0.55, 0.52), (0.62, 0.66), (0.55, 0.52), (0.42, 0.42), (0.40, 0.30), (0.52, 0.03)]; rows = []
        for i, ((x, z), (w, h)) in enumerate(zip(P, H)):
            a, b = P[max(i - 1, 0)], P[min(i + 1, 8)]; d = Vector((b[0] - a[0], 0, b[1] - a[1])).normalized(); n = Vector((-d.z, 0, d.x)); c = Vector((x, 0, z)); rows.append([c + n * h * u + Vector((0, w * v, 0)) for u, v in ((1.0, -0.45), (0.0, -1), (-1.0, -0.45), (-1.0, 0.45), (0.0, 1), (1.0, 0.45))])
        g0 = set(B.bm.faces); loft(B, rows, C, mt, s=0.08, sharp=0.35); fs = since(B, g0); [paint(B, [f], E if abs(f.calc_center_median().x) > 5.0 else D if f.normal.z < -0.5 else C, mt) for f in fs]; tone(fs); collar(9.15, 10.75, 0.86, 0.72)
    elif kind == "shovel":
        W_ = ((10.7, 1.45), (11.2, 1.78), (12.6, 1.74), (13.8, 1.45), (14.7, 0.85), (15.18, 0.12)); fr_ = lambda i, j, o: Vector((W_[j][1] * (i / 4 * 2 - 1), 0.30 - 0.62 * (1 - (i / 4 * 2 - 1) ** 2) * (1 - 0.6 * j / 5) + 0.18 * (j / 5) + o, W_[j][0] + (0.0 if j else 0.12 * (1 - abs(i - 2) / 2))))
        cc = lambda i, j: E if j == 4 or (j == 3 and i in (0, 3)) else D if i in (1, 2) and j == 0 else C
        for o, fl in ((-0.06, False), (0.06, True)): g0 = set(B.bm.faces); skin(B, lambda i, j: fr_(i, j, o), 4, 5, C if not fl else mul(C, 0.82), mt, fl, 0.08, 1.2); [paint(B, [f], E, mt, 0.08, 1.2) for f in since(B, g0) if f.calc_center_median().z > 14.0]
        rim = [(i, 0) for i in range(5)] + [(4, j) for j in range(1, 6)] + [(i, 5) for i in (3, 2, 1, 0)] + [(0, j) for j in (4, 3, 2, 1)]
        for a, b in zip(rim, rim[1:] + rim[:1]): flat(B, (fr_(*b, -0.06), fr_(*a, -0.06), fr_(*a, 0.06), fr_(*b, 0.06)), E if a[1] > 2 else D, mt)
        solid([[(math.cos(q) * r, math.sin(q) * r * 0.9 + y, z) for q in [k / 7 * tau for k in range(7)]] for r, z, y in ((0.55, 8.9, 0), (0.58, 9.3, 0), (0.50, 10.4, 0), (0.42, 11.2, -0.05), (0.14, 12.6, -0.16))], COL if gem else D); [stud(B, (0.0, s * 0.5, 9.5), (0, s, 0), 0.17, E, mt, 5) for s in (-1, 1)]
    else:
        A = [(0.0, 4.55, 0.34, 0.30), (-1.3, 5.15, 0.42, 0.28), (-2.45, 6.2, 0.55, 0.24), (-2.62, 7.5, 0.68, 0.20), (-1.6, 8.45, 0.78, 0.17), (0.2, 8.72, 0.80, 0.15), (2.0, 8.1, 0.72, 0.13), (3.2, 6.8, 0.52, 0.10), (3.88, 4.9, 0.04, 0.02)]; rows = []
        for i, (x, z, w, t) in enumerate(A):
            a, b = A[max(i - 1, 0)], A[min(i + 1, 8)]; d = Vector((b[0] - a[0], 0, b[1] - a[1])).normalized(); n = Vector((d.z, 0, -d.x)); c = Vector((x, 0, z)); rows.append([c - n * 0.18 + Vector((0, -t, 0)), c + n * w * 0.55 + Vector((0, -t * 0.6, 0)), c + n * w, c + n * w * 0.55 + Vector((0, t * 0.6, 0)), c - n * 0.18 + Vector((0, t, 0))])
        g0 = set(B.bm.faces); loft(B, rows, C, mt, s=0.08, sharp=0.35); fs = since(B, g0)
        for f in fs: c = f.calc_center_median(); e = min(range(9), key=lambda i: (A[i][0] - c.x) ** 2 + (A[i][1] - c.z) ** 2); paint(B, [f], E if e > 0 and max((v.co - Vector((0.6, 0, 6.2))).length for v in f.verts) < (Vector((A[e][0], 0, A[e][1])) - Vector((0.6, 0, 6.2))).length + 0.12 and abs(f.normal.y) > 0.3 else C if abs(f.normal.y) > 0.4 else D, mt)
        tone(fs); collar(3.9, 5.05, 0.56, 0.50)
    if stone_:                                                                                                                          # hide thongs tie a stone head on
        for k, (z, r) in enumerate({"axe": ((8.1, 0.50), (10.95, 0.46)), "pickaxe": ((9.0, 0.55), (10.95, 0.45)), "shovel": ((9.1, 0.66), (9.7, 0.64)), "sickle": ((4.0, 0.62), (4.7, 0.62))}[kind]): torus(B, (0, 0, min(z, 10.6 if kind != "axe" else z)), r, 0.17, 10, 4, ROPEC, wd)
    if gem and kind != "sickle":                                                                                                        # a cut stone set in the collar, either side
        z, y = {"axe": (9.55, 0.60), "pickaxe": (9.95, 0.70), "shovel": (10.2, 0.44)}[kind]
        for s in (-1, 1): turned(B, [(0.46, 0), (0.46, 0.10), (0.34, 0.12)], 8, COL, mt, fr((0, s * y, z), (0, s, 0))); stud(B, (0, s * (y + 0.06), z), (0, s, 0), 0.34, E, mt, 6)
    B.finish("lib_tool_%s_%s_ms6" % (kind, tier), ao=0.12, top=0.24, bounce=0.16 if gem else 0.08)
for _kind in ("axe", "pickaxe", "shovel", "sickle"):
    for _tier in TIER6:
        def _mk(k=_kind, t=_tier): tool6(k, t)
        _mk.__name__ = "lib_tool_%s_%s_ms6" % (_kind, _tier); MODELS[_mk.__name__] = _mk
def mark6(name, r, z):
    """a felling mark round a trunk of radius r: a red ribbon with a knot and two swallow tails, a fresh blaze cut through the bark above it"""
    B = Builder(); cl, = mats(B, "cloth"); K[0] = 0.8; N = 14; RD, RE = hx("#C8382C"), hx("#8E241E"); rnd = random.Random(SEED6 + int(z)); rows = []
    for j, (zz, o) in enumerate(((z - 0.72, 0.0), (z - 0.25, 0.10), (z + 0.25, 0.03), (z + 0.74, 0.0))): rows.append([(math.cos(k / N * tau) * (r - 0.10 + o), math.sin(k / N * tau) * (r - 0.10 + o), zz + 0.16 * math.sin(k * 1.9) + (0.12 if j in (1, 2) else 0) * math.sin(k * 2.7)) for k in range(N)])
    for a, b, c in zip(rows, rows[1:], (RE, RD, mul(RD, 1.08))):
        for k in range(N): flat(B, (a[k], a[(k + 1) % N], b[(k + 1) % N], b[k]), mul(c, 0.94 + 0.1 * (k % 2)), cl)
    ball(B, (0.05, -r - 0.10, z), (0.62, 0.36, 0.60), mul(RD, 0.95), cl, 8)                                                             # the knot, its loops, the tails
    for s in (-1, 1):
        lp = [(0.2 * s, -r - 0.1, z + 0.1), (1.25 * s, -r - 0.28, z + 0.75), (1.55 * s, -r - 0.05, z + 0.1), (1.1 * s, -r - 0.24, z - 0.45), (0.2 * s, -r - 0.1, z - 0.1)]; c = Vector((0.95 * s, -r - 0.42, z + 0.12))
        for p, q in zip(lp, lp[1:]): flat(B, (p, q, c) if s < 0 else (q, p, c), RD if p[2] > z else RE, cl)
        L, x0 = (3.3, 2.7)[s > 0], 0.35 * s; w = 0.44; T_ = lambda t, e: Vector((x0 + s * (0.55 * t + 0.25 * math.sin(t * 4)) + e * w, -r - 0.16 - 0.16 * math.sin(t * 6 + s), z - 0.35 - L * t))
        for sd in (0, 1):
            o = Vector((0, 0.05 * sd, 0))
            for i in range(3): q = [T_(i / 4, -1) + o, T_(i / 4, 1) + o, T_((i + 1) / 4, 1) + o, T_((i + 1) / 4, -1) + o]; flat(B, q[::-1] if not sd else q, mul(RD if s > 0 else mul(RD, 0.9), 0.85 + 0.12 * ((i + sd) % 2)), cl)
            m = T_(0.75, 0) + o - Z * 0.22; q = [T_(0.75, -1) + o, T_(0.75, 1) + o, m]; flat(B, q[::-1] if not sd else q, mul(RD, 0.9), cl)
            for e in (-1, 1): q = [T_(0.75, e) + o, m, T_(1.0, e) + o]; flat(B, q if (e > 0) == bool(sd) else q[::-1], mul(RD, 0.9), cl)
    f = B.bm.faces.new([B.bm.verts.new((math.cos(a) * r * 0.45, -r * 0.955 - 0.06, z + 3.15 + math.sin(a) * 1.17)) for a in [k / 10 * tau for k in range(10)]]); f.normal_update(); f.normal_flip() if f.normal.y > 0 else None; paint(B, [f], hx("#F0D9A8"), cl)                               # the blaze: pale wood in a rim of raised bark, crossed with paint
    ps = [Vector((math.cos(a) * r * 0.43, -r * 0.955 - 0.10, z + 3.15 + math.sin(a) * 1.12)) for a in [k / 10 * tau for k in range(10)]]; [flat(B, (a, b, b + Vector(((b.x) * 0.16, 0.22, (b.z - z - 3.15) * 0.13)), a + Vector((a.x * 0.16, 0.22, (a.z - z - 3.15) * 0.13))), mul(hx("#7A5638"), 0.9 + 0.06 * (k % 3)), cl) for k, (a, b) in enumerate(zip(ps[1:] + ps[:1], ps))]
    for s in (-1, 1): d = Vector((s * 0.62, 0, 0.70)); n = Vector((-d.z, 0, d.x)).normalized() * 0.13; c = Vector((0, -r * 0.955 - 0.10 - 0.02 * s, z + 3.15)); q = [c - d - n, c + d - n, c + d + n, c - d + n]; f = B.bm.faces.new([B.bm.verts.new(v) for v in q]); f.normal_update(); f.normal_flip() if f.normal.y > 0 else None; paint(B, [f], RD, cl)
    B.finish(name, ao=0.06, top=0.22, bounce=0.12)
@model
def lib_mark_oak_ms6(): mark6("lib_mark_oak_ms6", 2.95, 8.0)            # x, y +-2.95 (front -3.39), z 4.60 .. 12.20
@model
def lib_mark_pine_ms6(): mark6("lib_mark_pine_ms6", 2.0, 7.0)           # x, y +-2.00 (front -2.44), z 3.60 .. 11.20

# ==== batch 4: the smugglers' cave mouth, the aerie's lift, the thorn thicket, the crawler's windsock, the crystal light post ====
@model
def lib_cave_mouth_rock_ms6():   # x -26.88 .. 27.17, y -13.90 .. 22.68, z -0.12 .. 31.00 (the door looks to -Y: posts at x +-7, y -3.6; three plank steps to y -13.9; a lantern at (9.5, -6.5, 11))
    B = Builder(); up = lambda fs, z, n: [setattr(v.co, "z", z + n * noise.noise(v.co * 0.4)) for v in {v for f in fs for v in f.verts} if v.co.z <= 0.0]; st, wd, mt, cl = mats(B, "stone", "wood", "metal", "cloth"); K[0] = 0.7; RA, RB = hx("#94887C"), hx("#77695C"); BK = hx("#14110F")
    crag(B, (-16.2, 4.5, 7.4), (11.6, 11.8, 10.4), RA, st, 3, 3); crag(B, (16.4, 4.0, 7.0), (11.8, 12.2, 10.0), mul(RA, 0.96), st, 8, 3); up(crag(B, (0.5, 9.2, 20.4), (18.6, 11.6, 7.6), RB, st, 11, 3, lie=(0.1, 0.1, 1.0)), 16.2, 0.9); up(crag(B, (1.5, 7.2, 26.6), (11.8, 8.0, 4.4), mul(RB, 0.92), st, 14, 2, lie=(0.1, 0.1, 1.0)), 24.4, 0.5);  crag(B, (0.5, 14.6, 10.0), (14.5, 7.6, 12.5), mul(RA, 0.9), st, 17, 2)
    for x, y, r, k in ((-22.4, -6.2, 2.7, 1), (-13.0, -8.2, 1.7, 2), (21.8, -7.6, 2.3, 3), (14.0, -9.4, 1.3, 4), (-18.0, -9.0, 1.2, 5)): rock(B, (x, y, r * 0.35), (r * 1.25, r, r * 0.85), mul(RB, 0.86 + 0.04 * k), st, k, 1)
    AR = [(-7.6, 0.0), (-7.4, 6.5), (-6.6, 12.0), (-3.6, 15.0), (0.4, 15.6), (4.0, 14.8), (6.8, 11.6), (7.4, 6.0), (7.6, 0.0)]                                      # the passage: rough walls going back into the dark, planks for a floor
    dep = ((-4.2, 1.0), (-1.0, 0.93), (3.0, 0.82)); pt = lambda i, j: Vector((AR[i][0] * dep[j][1] + (0.35 * noise.noise(Vector((i * 2.1, j, 1))) if j else 0), dep[j][0], AR[i][1] * (dep[j][1] if AR[i][1] else 1)))
    skin(B, pt, 8, 2, lambda i, j: (hx("#4A423A"), hx("#241F1B"))[j], st, False); f = flat(B, [pt(i, 2) for i in range(9)], BK, mt)
    for f in B.bm.faces:
        if len(f.verts) == 9: f.normal_update(); f.normal_flip() if f.normal.y > 0 else None
    flat(B, ((-7.4, -4.2, 0.35), (7.4, -4.2, 0.35), (6.2, 3.0, 0.35), (-6.2, 3.0, 0.35)), hx("#2E2620"), wd)
    for s in (-1, 1):
        grab(B, lambda: (rbeam(B, (0, 0, 7.4), (1.9, 1.7, 15.2), 0.35, OAKD, wd, "z", 0.25), rbeam(B, (0, 0, 0.6), (2.7, 2.4, 1.2), 0.3, RB, st, "x", 0.2)), T(s * 7.2, -4.6, 0) @ Ry(-s * 0.03)); strut(B, (s * 6.4, -4.7, 11.4), (s * 3.4, -4.7, 14.7), 1.2, 1.1, 0.15, OAK, wd); [stud(B, (s * 7.2, -5.5, z), (0, -1, 0), 0.3, GRAPH, mt, 5) for z in (12.4, 14.2)]
    grab(B, lambda: rbeam(B, (0, 0, 0), (18.4, 2.3, 2.1), 0.4, OAK, wd, "x", 0.35), T(0, -4.7, 15.6) @ Ry(0.02)); [spot(B, (s * 9.17, -4.7, 15.6 - s * 0.18), (s, 0, 0), 0.7, OAKL, wd, 8) for s in (-1, 1)]; [torus(B, (s * 7.1, -4.7, 15.55), 1.62, 0.24, 9, 4, ROPEC, cl) for s in ()]
    for k in range(3):                                                                                                                  # plank steps on their stringers
        y, z = -6.0 - k * 3.05, 1.75 - k * 0.62
        for q in range(2): grab(B, lambda: rbeam(B, (0, 0, 0), (12.6 - 0.5 * ((k + q) % 2), 1.36, 0.55), 0.12, mul((OAK, OAKL)[(k + q) % 2], 0.92), wd, "x", 0.12), T(0.2 * (q - k), y - 0.72 + q * 1.44, z) @ Rz(0.012 * (k - q)))
    for x in (-5.0, 5.0): prism(B, [(x - 0.45, 0.0), (x + 0.45, 0.0), (x + 0.45, 0.3), (x - 0.45, 0.3)], -13.2, -5.0, 0.05, OAKD, wd)
    rail(B, [(7.6, -5.4, 13.6), (8.6, -6.2, 14.3), (9.5, -6.5, 13.9), (9.5, -6.5, 13.1)], 0.24, IRN, mt, 5); turned(B, [(0.35, 12.9), (1.25, 12.0), (1.3, 11.7), (0.95, 11.6)], 8, IRD, mt, T(9.5, -6.5, 0)); turned(B, [(0.85, 11.65), (1.0, 10.8), (0.85, 9.7)], 8, lambda i, k: GLOW, mt, T(9.5, -6.5, 0)); turned(B, [(0.9, 9.75), (1.25, 9.6), (1.2, 9.2), (0.001, 9.1)], 8, IRD, mt, T(9.5, -6.5, 0)); [rail(B, [(9.5 + math.cos(a) * 0.95, -6.5 + math.sin(a) * 0.95, 11.7), (9.5 + math.cos(a) * 1.12, -6.5 + math.sin(a) * 1.12, 10.8), (9.5 + math.cos(a) * 0.98, -6.5 + math.sin(a) * 0.98, 9.7)], 0.09, IRD, mt, 3) for a in (0.4, 1.97, 3.54, 5.11)]
    swept(B, [(-6.0, -5.6, 15.2), (-2.6, -5.9, 13.6), (1.4, -5.9, 13.9), (4.2, -5.7, 15.0)], 0.22, ROPEC, cl, 4, 2); [flat(B, q, c, cl) for q, c in (([(x, -5.95, z), (x - 1.0, -6.0, z - 2.5 + 0.2 * k), (x + 0.15, -6.05, z - 2.1), (x + 1.1, -6.0, z - 2.7)], hx("#6E7C6A") if k % 2 else hx("#7A6A56")) for k, (x, z) in enumerate(((-3.6, 14.0), (-0.6, 13.6), (2.4, 14.0))))]        # rags of net over the door
    for f in B.bm.faces:
        if B.facecol.get(f) == GLOW: B.fmul = getattr(B, "fmul", {}); B.fmul[f] = 1.4
    grab(B, lambda: drift(B, -9.5, -8.2, 5.0, 3.6, 1.2, SANDY, cl, 71, 9, 2), T(0, 0, -0.1)); B.bm.normal_update(); bmesh.ops.delete(B.bm, geom=[f for f in B.bm.faces if f.normal.z < -0.95 and f.calc_center_median().z < 0.15], context="FACES")
    B.finish("lib_cave_mouth_rock_ms6", ao=0.24, top=0.26, bounce=0.05)

@model
def lib_aerie2_lift_ms6():   # x -25.05 .. 27.33, y -20.00 .. 24.71, z -1.00 .. 33.76 (deck top 3.3 to 3.7, r 17; posts at +-15; open to -Y; the panel at (24, -10); on foot it is walked onto)
    B = Builder(); mt, dc, cl = mats(B, "metal", "decal", "cloth"); K[0] = 0.62; ST_, SD, GO, LT, IC = hx("#8894A4"), hx("#4A5462"), hx("#D0A040"), hx("#8FF0F2"), hx("#D6E6F0"); OC = lambda r, z: [(math.cos(k * tau / 8) * r, math.sin(k * tau / 8) * r, z) for k in range(8)]
    loft(B, [OC(20, 0.0), OC(20, 0.5), OC(19.4, 0.9), OC(19.0, 2.2), OC(18.4, 2.6)], SD, mt, s=0.05, sharp=0.3); loft(B, [OC(17.6, 2.3), OC(17.6, 3.0), OC(17.2, 3.3)], ST_, mt, (False, True), s=0.05, sharp=0.3)
    for k in range(8):                                                                                                                  # a glowing seam round the deck, a bolted lug on every side of the plinth
        a0, a1 = k * tau / 8, (k + 1) * tau / 8; am = (a0 + a1) / 2; p, q = Vector((math.cos(a0), math.sin(a0), 0)), Vector((math.cos(a1), math.sin(a1), 0)); flat(B, (p * 16.5 + Z * 3.34, q * 16.5 + Z * 3.34, q * 16.0 + Z * 3.34, p * 16.0 + Z * 3.34), LT, mt); r = 19.2 * math.cos(tau / 16); grab(B, lambda: (rbeam(B, (0, 0, 1.0), (1.6, 4.2, 2.0), 0.25, ST_, mt, "y", 0.2), [stud(B, (0.8, y, 1.1), (1, 0, 0), 0.36, STEEL, mt, 4) for y in (-1.3, 1.3)]), Rz(am) @ T(r - 0.2, 0, 0))
    for k in range(5):                                                                                                                  # grip strips in the deck plate
        y = -11 + k * 5.5; w = 11.5 if abs(y) < 8 else 8.5; rbeam(B, (0, y, 3.36), (w * 2, 0.9, 0.34), 0.1, SD, mt, "x", 0.08)
    for x, y in ((-15, -15), (15, -15), (-15, 15), (15, 15)):                                                                            # lattice posts: four angles laced together
        c = GO if y > 0 else ST_; sx, sy = (1 if x > 0 else -1), (1 if y > 0 else -1)
        for dx, dy in ((-1, -1), (1, -1), (1, 1), (-1, 1)): rbeam(B, (x + dx * 0.95, y + dy * 0.95, 15.6), (0.62, 0.62, 27.6), 0.1, c, mt, "z", 0.05)
        for j in range(6): z0 = 4.0 + j * 4.2; s = 1 if j % 2 else -1; [rail(B, [(x - s * 0.95, y + e, z0), (x + s * 0.95, y + e, z0 + 4.0)], 0.22, mul(c, 0.82), mt, 3) for e in (-0.95, 0.95)]; rail(B, [(x + sx * 0.95, y - s * 0.95, z0), (x + sx * 0.95, y + s * 0.95, z0 + 4.0)], 0.22, mul(c, 0.82), mt, 3)
        stack(B, [(2.0, 2.0, 0.4, 1.4), (2.0, 2.0, 0.4, 2.4), (1.5, 1.5, 0.3, 2.8)], SD, mt, 1, M=T(x, y, 0)); stack(B, [(1.5, 1.5, 0.3, 28.4), (1.75, 1.75, 0.35, 28.8), (1.75, 1.75, 0.35, 31.2), (1.4, 1.4, 0.3, 31.6)], mul(c, 1.05), mt, 1, M=T(x, y, 0))
    for a, b, ax in (((-15, 15), (15, 15), "x"), ((-15, -15), (15, -15), "x"), ((15, -15), (15, 15), "y"), ((-15, -15), (-15, 15), "y")):                                         # the head frame: I-beams
        c = Vector(((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, 30)); [rbeam(B, c + Z * dz, (27, 1.9, 0.42) if ax == "x" else (1.9, 27, 0.42), 0.08, ST_, mt, ax, 0.05) for dz in (-1.05, 1.05)]; rbeam(B, c, (27, 0.4, 1.9) if ax == "x" else (0.4, 27, 1.9), 0.06, mul(ST_, 0.8), mt, ax, 0.05)
    for x in (-2.9, 2.9): rbeam(B, (x, 0, 30.6), (0.9, 29.6, 1.7), 0.15, SD, mt, "y", 0.12)
    turned(B, [(3.0, -2.6), (4.75, -2.6), (4.75, -2.1), (3.9, -1.9), (4.3, -1.55), (3.9, -1.2), (4.3, -0.6), (3.9, 0.0), (4.3, 0.6), (3.9, 1.2), (4.3, 1.55), (3.9, 1.9), (4.75, 2.1), (4.75, 2.6), (3.0, 2.6)], 20, lambda i, k: GO if k in (0, 1, 13, 14) else hx("#9AA4AC") if 2 < k < 12 else SD, mt, T(0, 0, 29.1) @ Ry(pi / 2))
    for x in (-2.62, 2.62): spot(B, (x, 0, 29.1), (x, 0, 0), 3.0, mul(GO, 0.8), mt, 12); turned(B, [(1.2, 0), (1.2, 0.4), (0.7, 0.7), (0.001, 0.8)], 9, STEEL, mt, fr((x, 0, 29.1), (x, 0, 0)))                                         # the winding drum and its rope
    rbeam(B, (0, 6.2, 29.6), (4.6, 4.2, 3.6), 0.5, SD, mt, "y", 0.3); rod(B, (0, 4.0, 24.95), (0, 13.6, 27.6), 0.2, 5, hx("#9AA4AC"), mt); turned(B, [(0.8, -0.35), (1.0, 0), (0.8, 0.35)], 10, GO, mt, T(0, 14.0, 27.7) @ Ry(pi / 2))
    for x in (-15, 15): rail(B, [(x * 0.985, -13.8, 9.2), (x * 0.985, -13.2, 10.2), (x * 0.985, 13.6, 10.2)], 0.48, STEEL, mt, 7); rail(B, [(x * 0.985, -13.8, 6.4), (x * 0.985, 13.8, 6.4)], 0.32, ST_, mt, 5); [rod(B, (x * 0.985, y, 3.0), (x * 0.985, y, 10.2), 0.34, 5, ST_, mt) for y in (-7, 0, 7)]
    rail(B, [(-13.6, 14.8, 10.2), (13.6, 14.8, 10.2)], 0.48, STEEL, mt, 7); rail(B, [(-13.6, 14.8, 6.4), (13.6, 14.8, 6.4)], 0.32, ST_, mt, 5); [rod(B, (x, 14.8, 3.0), (x, 14.8, 10.2), 0.34, 6, ST_, mt) for x in (-7, 0, 7)]
    for x in (-15, 15): grab(B, lambda: (stack(B, [(1.5, 1.9, 0.4, 0), (1.5, 1.9, 0.4, 0.35), (1.25, 1.65, 0.35, 0.6)], SD, mt, 1), stack(B, [(1.1, 1.5, 0.3, 0.5), (1.0, 1.4, 0.3, 0.85)], LT, mt, 1)), T(x, -16.35, 22) @ Rx(pi / 2)); decal(B, (x, -16.40, 6.5), (1, 0, 0), (0, 0, 1), 1.7, 4.2, 2, dc)
    stack(B, [(2.6, 2.1, 0.5, 0), (2.6, 2.1, 0.5, 0.5), (2.2, 1.8, 0.5, 0.8), (2.1, 1.7, 0.5, 7.6), (2.45, 2.05, 0.5, 8.0)], SD, mt, 2, M=T(24, -10, 0)); prism(B, [(21.55, 8.0), (26.45, 8.0), (26.45, 8.9), (21.55, 8.9)], -12.0, -8.0, 0.1, SD, mt)                                                          # the control post, its panel tilted to the hand
    grab(B, lambda: (rbeam(B, (0, 0, 0), (5.0, 0.7, 4.4), 0.25, ST_, mt, "x", 0.2), decal(B, (0, -0.37, 0.7), (1, 0, 0), (0, 0, 1), 4.0, 2.2, 1, dc), [turned(B, [(0.42, 0), (0.42, 0.18), (0.32, 0.34), (0.001, 0.4)], 8, c, mt, fr((x, -0.35, -1.35), (0, -1, 0))) for x, c in ((-1.4, hx("#E04A3A")), (0, hx("#F0C050")), (1.4, hx("#5EE08A")))]), T(24, -11.2, 10.2) @ Rx(-0.35)); swept(B, [(24, -8.2, 1.4), (23.2, -6.6, 0.4), (20.4, -5.0, 0.4), (18.0, -4.6, 1.0)], 0.4, INK, mt, 6, 2)
    for x, y, rx, ry, h, k in ((-13.5, 18.4, 11.5, 6.2, 3.6, 5), (18.6, 15.0, 8.6, 6.4, 3.0, 9)): grab(B, lambda: drift(B, x, y, rx, ry, h, IC, cl, k, 12, 3), T(0, 0, -0.9))
    for x, y, d, h, k in ((-20.5, 19.0, (-0.4, 0.2, 1), 4.6, 3), (-17.6, 21.0, (0.1, 0.4, 1), 3.2, 4), (22.6, 17.0, (0.4, 0.2, 1), 3.8, 5), (13.4, 20.2, (-0.2, 0.3, 1), 2.8, 6)): quartz(B, (x, y, 0.2), d, 0.95, h, mt, k, hx("#8FB8D4"), hx("#D4ECF8"), hx("#FFFFFF"), 6, 0.7)
    B.fmul = getattr(B, "fmul", {})
    for f in B.bm.faces:
        if B.facecol.get(f) == LT: B.fmul[f] = 1.35
    B.finish("lib_aerie2_lift_ms6", ao=0.18, top=0.24, bounce=0.06)

@model
def lib_bramble_ms6():   # x -17.74 .. 15.20, y -15.50 .. 14.62, z 0 .. 13.47 (a dry thorn thicket across a road, burnt away: it sinks into its flames; kept light)
    B = Builder(); cl, = mats(B, "cloth"); rnd = random.Random(SEED6 + 44); BK, BL, BD, TH, LF, LD_ = hx("#8A6A4C"), hx("#A88660"), hx("#5E4632"), hx("#E2CFA4"), hx("#B08A3E"), hx("#8A6A34")
    grab(B, lambda: drift(B, -0.6, -0.2, 11.8, 9.8, 2.2, hx("#7A6046"), cl, 81, 18, 3), T(0, 0, -0.02)); rim = [v for v in B.bm.verts if v.co.z < 0.35]; [setattr(v, "co", Vector((v.co.x * q, v.co.y * q, v.co.z))) for v, q in ((v, 0.90 + 0.34 * noise.noise(Vector((v.co.x * 0.5, v.co.y * 0.5, 3))) + (0.20 if k % 3 == 0 else -0.10)) for k, v in enumerate(rim))]; run(B, list(B.bm.faces), lambda c: mix(hx("#7A6046"), hx("#A98D66"), (math.hypot(c.x, c.y) - 6.5) / 6))
    def thorn(p, d, L=1.15):
        d = d.normalized(); u = d.orthogonal().normalized() * 0.17; [flat(B, q, TH, cl) for q in ((p - u, p + u, p + d * L), (p + u, p - u, p + d * L))]
    def leaf6(p, a, s, c): d = Vector((math.cos(a), math.sin(a), rnd.uniform(-0.5, 0.3))).normalized(); w = d.cross(Z).normalized() * s * 0.42; t = p + d * s; m = p + d * s * 0.5 + Z * 0.18; [flat(B, q, k, cl) for q, k in (((p, m + w, t, m - w), c), ((p, m - w, t, m + w), mul(c, 0.7)))]
    f0 = set(B.bm.faces); foliage(B, (-1.0, -0.4, 3.6), (8.6, 7.6, 4.6), 52, cl,  rnd, 0.30, 0.55, -0.1, (hx("#8E7440"), hx("#A98C4C"), hx("#6A5434")))                       # dead leaves caught in the heart of it
    for k in range(15):                                                                                                                # briars that spring from the ground, arch over the heap and root again: each from another side
        a = k * 2.39996; r0 = rnd.uniform(5.0, 10.5); sp = pi + rnd.uniform(-1.1, 1.1); r1 = rnd.uniform(7.5, 13.6); H = rnd.uniform(6.4, 12.4) * (1.0 if k % 3 else 0.7); p0, p1 = Vector((math.cos(a) * r0 - 1.0, math.sin(a) * r0 * 0.92 - 0.4, 0.5)), Vector((math.cos(a + sp) * r1 - 1.0, math.sin(a + sp) * r1 * 0.95 - 0.4, 0.2 if k % 2 else rnd.uniform(2.5, 6.0))); sd = Vector((-(p1 - p0).y, (p1 - p0).x, 0)).normalized() * rnd.uniform(-3, 3); c = (BK, BL, BD, BK)[k % 4]; n = 6; P = []
        for i in range(n + 1): t = i / n; P.append(p0.lerp(p1, t) + sd * math.sin(pi * t) + Z * H * math.sin(pi * (t ** 0.8) * (1.0 if k % 2 else 0.85)) * 0.98 + Vector((0.35 * math.sin(i * 2 + k), 0.35 * math.cos(i * 2.3 + k), 0)))
        pipe(B, P, [0.33 - 0.26 * (i / n) for i in range(n + 1)], c, cl, 3, 1, (False, False))
        for i in (1, 2, 4): d = (P[i + 1] - P[i]).normalized(); o = d.cross(Vector((math.sin(i * 2.4 + k), math.cos(i * 1.7 + k), 0.4))).normalized(); thorn(P[i].lerp(P[i + 1], 0.4) + o * 0.2, o + d * 0.35, 1.25)
        if k % 3 == 0: ball(B, P[4] - Z * 0.55, 0.52, hx("#A8402E"), cl, 5)
    for v in {v for f in since(B, f0) for v in f.verts}: v.co.x = v.co.x * 1.50 + 0.3; v.co.y = v.co.y * 1.54 + 0.35; v.co.z *= 0.93
    B.finish("lib_bramble_ms6", ao=0.32, top=0.26, bounce=0.08)

@model
def lib_cr_windsock_ms6():   # x -3.00 .. 18.00, y -6.20 .. 3.00, z -0.04 .. 36.04 (the mast at the origin, the sock blows to +X at y -3)
    B = Builder(); mt, cl = mats(B, "metal", "cloth"); K[0] = 0.8; RD, WH = hx("#D8402E"), hx("#F4EFE2"); GR = hx("#9AA4AA")
    stack(B, [(2.7, 2.7, 0.6, 0.0), (2.7, 2.7, 0.6, 0.45), (2.5, 2.5, 0.55, 0.6)], GRAPH, mt, 2); [stud(B, (x * 2.0, y * 2.0, 0.6), Z, 0.36, STEEL, mt, 6) for x in (-1, 1) for y in (-1, 1)]
    for k in range(4): grab(B, lambda: prism(B, [(0.8, 0.55), (2.1, 0.55), (0.8, 3.4)], -0.12, 0.12, 0.04, mul(GRAPH, 1.2), mt), Rz(k * pi / 2))
    turned(B, [(1.05, 0.5), (1.0, 3.0), (0.78, 3.3), (0.74, 16.0), (0.95, 16.1), (0.95, 17.0), (0.62, 17.2), (0.55, 34.0), (0.75, 34.2), (0.75, 34.8), (0.001, 35.0)], 9, lambda i, k: GRAPH if k in (4, 8) else mul(GR, 0.9 + 0.02 * k), mt, ID); [rod(B, ((-1.5 if k % 2 else 0.2), 0.0, 5 + k * 2.6), ((-0.2 if k % 2 else 1.5), 0.0, 5 + k * 2.6), 0.16, 5, STEEL, mt, caps=True) for k in range(9)]
    turned(B, [(0.45, 34.9), (0.5, 35.2), (0.42, 35.8), (0.001, 36.0)], 8, hx("#FF7058"), mt, ID)                                                                               # the red lamp on top
    rod(B, (0, 0.4, 33.0), (0, -3.0, 33.0), 0.32, 7, STEEL, mt); rod(B, (0, -0.5, 30.6), (0, -2.4, 32.6), 0.22, 5, STEEL, mt); grab(B, lambda: torus(B, (0, 0, 0), 3.05, 0.22, 20, 5, STEEL, mt), T(0.15, -3, 33) @ Ry(pi / 2)); [rod(B, (0.15, -3, 33), (0.15, -3 + math.cos(a) * 3.0, 33 + math.sin(a) * 3.0), 0.13, 4, STEEL, mt) for a in (0.3, 2.4, 4.5)]
    N = 14; X = (0.2, 1.8, 3.6, 5.4, 7.2, 9.0, 10.8, 12.6, 14.4, 16.2, 17.9)                                                                                                # the sock: filled at its mouth, slack and folded towards the end, five bands
    def S(i, j, o=0.0):
        x = X[j]; t = x / 18; r = 3.0 - 1.95 * t + 0.10 * math.sin(j * 2.1); a = i / N * tau; q = r * (1 + 0.16 * t * math.sin(a * 4 + j * 0.7) + 0.05 * math.sin(a * 3 + j)) - o; return Vector((x - 0.5 * t * t * math.sin(a), -3 + math.cos(a) * q * (1 - 0.18 * t) + 0.7 * math.sin(t * 5) * t, 33 - 3.6 * t * t + math.sin(a) * q))
    band = lambda i, j: mul((RD, WH)[(j // 2) % 2], 0.94 + 0.08 * (i % 2)); skin(B, lambda i, j: S(i, j), N, 10, band, cl, False, 0.05, 2.0); skin(B, lambda i, j: S(i, j, 0.12), N, 2, lambda i, j: mul(RD, 0.6), cl, True, 0.05, 2.0); skin(B, lambda i, j: S(i, j + 9, 0.12), N, 1, lambda i, j: mul(RD, 0.6), cl, True, 0.05, 2.0)
    B.finish("lib_cr_windsock_ms6", ao=0.16, top=0.26, bounce=0.08)

@model
def lib_cps1_lightpost_ms6():   # x, y +-2.80, z 0 .. 26.80 (a crystal lantern on a stone post; the crystal's middle at z 22)
    B = Builder(); st, mt = mats(B, "stone", "metal"); K[0] = 0.8; S0, S1, S2 = hx("#B8AFA2"), hx("#968D82"), hx("#7C746A"); BZ, BZL = hx("#8A6A3A"), hx("#C79A4A"); CR, CH = hx("#7ADCF2"), hx("#E8FCFF"); OC = lambda r, z, tw=0: [(math.cos((k + 0.5) * tau / 8 + tw) * r, math.sin((k + 0.5) * tau / 8 + tw) * r, z) for k in range(8)]
    f0 = set(B.bm.faces); loft(B, [OC(2.75, 0), OC(2.75, 0.55), OC(2.55, 0.75), OC(2.2, 0.85), OC(2.2, 1.7), OC(1.75, 2.3), OC(1.62, 2.6), OC(1.28, 15.6), OC(1.28, 16.2), OC(1.6, 16.5), OC(1.6, 17.1), OC(1.3, 17.4), OC(1.45, 18.2), OC(2.25, 19.0), OC(2.3, 19.7)], S0, st, s=0.09, sharp=0.32); run(B, since(B, f0), lambda c: mul(mix(S1, S0, c.z / 9), 1 + 0.16 * noise.noise(c * 0.6) - (0.16 if c.z < 1.6 else 0)))
    for k in range(8):                                                                                                                  # flutes cut into the shaft, a rune on every other side of the collar
        a = (k + 1) * tau / 8; n = Vector((math.cos(a), math.sin(a), 0)); u = Vector((-n.y, n.x, 0)); R0, R1 = 1.60 * math.cos(tau / 16) + 0.02, 1.30 * math.cos(tau / 16) + 0.02; p, q = n * R0 + Z * 3.4, n * R1 + Z * 14.8; f = flat(B, (p - u * 0.24, p + u * 0.24, q + u * 0.18, q - u * 0.18), S2, st)
        if k % 2: g = n * (1.6 * math.cos(tau / 16) + 0.03) + Z * 16.8; flat(B, (g - Z * 0.24, g + u * 0.2, g + Z * 0.24, g - u * 0.2), CR, mt)
    turned(B, [(2.25, 19.65), (2.45, 19.8), (2.45, 20.15), (1.9, 20.3), (0.001, 20.35)], 16, BZL, mt, ID)
    for k in range(4):                                                                                                                  # a bronze cage, its ribs bowed out
        a = k * pi / 2 + pi / 4; rail(B, [pol(a, 1.75, 20.2), pol(a, 2.15, 21.4), pol(a, 2.15, 23.0), pol(a, 1.7, 24.5)], 0.17, BZ, mt, 5); stud(B, pol(a, 2.32, 22.2), pol(a, 1, 0), 0.22, BZL, mt, 5)
    quartz(B, (0, 0, 21.9), (0.02, 0.01, 1), 0.98, 2.5, mt, 3, CR, CR, CH, 6, 0.7); quartz(B, (0, 0, 22.1), (0.01, 0.02, -1), 0.98, 1.7, mt, 3, CR, hx("#3FA8C8"), hx("#3FA8C8"), 6, 0.7); [quartz(B, (math.cos(a) * 0.9, math.sin(a) * 0.9, 20.25), (math.cos(a) * 0.4, math.sin(a) * 0.4, 1), 0.34, 1.1, mt, int(a * 9), hx("#3FA8C8"), CR, CH, 5) for a in (0.2, 2.3, 4.4)]
    turned(B, [(1.6, 24.4), (2.75, 24.5), (2.8, 24.75), (2.1, 25.3), (1.0, 25.75), (0.5, 26.0), (0.55, 26.35), (0.001, 26.8)], 16, lambda i, k: BZL if k in (1, 5, 6) else BZ, mt, ID)
    B.fmul = getattr(B, "fmul", {})
    for f in B.bm.faces:
        if 20.3 < f.calc_center_median().z < 24.6 and f.calc_center_median().xy.length < 1.6 and f.material_index == mt: B.fmul[f] = B.fmul.get(f, 1.0) * 1.35
    B.finish("lib_cps1_lightpost_ms6", ao=0.18, top=0.24, bounce=0.08)

# ==== batch 5: the jump sites' ledges, plinths and blocks: the walkable top is flat at exactly h over the whole collider (sx x sy, centred) ====
OCH6 = hx("#E8A42C")
def terrace(name, sx, sy, h, style, seed, box):
    """a natural or cut block one jumps onto: beds of rock standing out and worn back, one closed shell (the old ones could be seen through), a flat top; box = the old bounds, reached by the scree"""
    B = Builder(); st, wd = mats(B, "stone", "wood"); rnd = random.Random(SEED6 + seed); K[0] = 0.7
    PAL_ = {"ledge": (hx("#B4603E"), hx("#96492E"), hx("#C67650"), hx("#A5563A")), "plinth": (hx("#D8CCB4"), hx("#BFB299"), hx("#E4DAC6"), hx("#CABDA4")), "block": (hx("#DCBE8E"), hx("#C4A272"), hx("#E8CFA2"), hx("#D0AF80"))}["block" if style == "step" else style]
    g_ = 8 if style == "step" else 13; nx, ny = max(2, round(sx / g_)), max(2, round(sy / g_)); hx_, hy_ = sx / 2 + 0.5, sy / 2 + 0.5; cr = 2.6; base = []                                                    # the outline, its corners cut
    for k in range(nx + 1): base.append((-hx_ + cr + (2 * hx_ - 2 * cr) * k / nx, -hy_))
    for k in range(ny + 1): base.append((hx_, -hy_ + cr + (2 * hy_ - 2 * cr) * k / ny))
    for k in range(nx + 1): base.append((hx_ - cr - (2 * hx_ - 2 * cr) * k / nx, hy_))
    for k in range(ny + 1): base.append((-hx_, hy_ - cr - (2 * hy_ - 2 * cr) * k / ny))
    N = len(base); beds = max(2, round(h / 11)); zs = [0.0]
    for k in range(beds - 1): zs.append(h * (k + 1) / beds + rnd.uniform(-1.6, 1.6))
    zs.append(h); rows = []; tone_ = []; crack = [rnd.random() < 0.16 for _ in range(N)]
    def ring(z, out, rough, dz=0.0, bed=0):
        r = []
        for i, (x, y) in enumerate(base):
            n = Vector((x / hx_ if abs(x) > hx_ - cr - 0.1 else 0, y / hy_ if abs(y) > hy_ - cr - 0.1 else 0, 0)); n = n.normalized() if n.length > 0 else Vector((0, 0, 0)); o = out + rough * (0.5 + noise.noise(Vector((x * 0.16 + seed, y * 0.16, z * 0.21)))) - (0.9 if crack[i] and z < h - 0.5 else 0) + (1.6 * abs(noise.noise(Vector((i * 1.37 + 0.5, bed * 2.3 + seed, 0.7)))) + 0.7 * ((i + bed) % 2) if z < h - 0.05 else 0); o = min(o, 1.5 + 0.1 * math.sin(i * 2.0 + z) if style == "step" else 3.1 + 0.2 * math.sin(i * 2.0 + z)); tx = 2.6 * noise.noise(Vector((i * 2.1, bed * 1.9, seed))) * (0 if n.x and n.y or z > h - 0.05 else 1); r.append((x + n.x * o + tx * abs(n.y), y + n.y * o + tx * abs(n.x),  z + dz * noise.noise(Vector((x * 0.12, y * 0.12, z + seed)))))
        return r
    for k in range(beds):                                                                                                              # each bed: a worn foot, a proud belly, a rounded shoulder
        z0, z1 = zs[k], zs[k + 1]; top = k == beds - 1; fl = 0.9 * (1 - k / beds) - (1.6 if style == "step" else 1.0); wv = 0.0 if style in ("block", "step") else 1.6
        rows.append(ring(z0 if k == 0 else z0 + 0.25, 0.1 + fl if k else 1.0 + fl, 0.9, 0 if k == 0 else wv, k)); tone_.append(PAL_[k % 4]); rows.append(ring(z0 + (z1 - z0) * (0.35 if k % 2 else 0.6), 0.9 + fl, 1.8, wv, k)); tone_.append(PAL_[k % 4])
        rows.append(ring(z1 - (0.9 if top else 0.35), 0.8 + fl * 0.8, 1.6 if not top else 0.7, 0 if top else wv, k)); tone_.append(mul(PAL_[(k + 1) % 4], 0.72 if not top else 1.0))
    rows.append(ring(h, 0.25, 0.4)); f0 = set(B.bm.faces); loft(B, rows, WHITE, st, (False, False), s=0.045, sharp=0.6); fs = since(B, f0)
    zz = sorted((sum(p[2] for p in r) / N, c) for r, c in zip(rows, tone_ + [PAL_[2]]))
    def tint(c):
        q = min(zz, key=lambda t: abs(t[0] - c.z)); g = noise.noise(Vector((c.x * 0.11, c.y * 0.11, c.z * 0.5 + seed))); k = mul(q[1], 1.0 + 0.26 * g + 0.10 * noise.noise(c * 0.5)); return mix(mix(SANDY, k, 0.35 + c.z / 7), hx("#7A8450"), max(0, 0.9 * noise.noise(Vector((c.x * 0.13, c.y * 0.13, c.z * 0.05 + 9))) - 0.12) if style == "plinth" else 0)
    run(B, fs, tint); B.fmul = getattr(B, "fmul", {})
    for f in fs: f.normal_update(); f.smooth = False; B.fmul[f] = 1.0 + 0.10 * noise.noise(f.calc_center_median() * 0.7 + Vector((seed, 0, 0)))
    inn = [(x * 0.86, y * 0.90, h) for x, y, _ in rows[-1]]; V0, V1 = [[B.bm.verts.new(p) for p in r] for r in (rows[-1], inn)]; ga = [B.bm.faces.new([V0[i], V0[(i + 1) % N], V1[(i + 1) % N], V1[i]]) for i in range(N)]; paint(B, ga, WHITE, st, 0.045); run(B, ga, lambda c: mul(PAL_[2], 0.90 + 0.12 * noise.noise(c * 0.3)))         # the top: a trodden rim, slabs inside it
    x0, x1, y0, y1 = [f_(p[a] for p in inn) for a in (0, 1) for f_ in (min, max)]; tp = B.bm.faces.new([B.bm.verts.new(p) for p in inn]); paint(B, [tp], mul(PAL_[0], 0.90), st, 0.045)
    if style != "ledge":
        ny_ = max(2, round((y1 - y0) / 15)); [flat(B, ((x0 + 2.2, y - 0.16, h + 0.035), (x1 - 2.2, y - 0.16, h + 0.035), (x1 - 2.2, y + 0.16, h + 0.035), (x0 + 2.2, y + 0.16, h + 0.035)), mul(PAL_[1], 0.6), st) for y in [y0 + (y1 - y0) * (k + 1) / ny_ + rnd.uniform(-1, 1) for k in range(ny_ - 1)]]
    else:
        for k in range(3):                                                                                                             # cracks run over the ledge
            a = rnd.uniform(0, tau); p = Vector((rnd.uniform(x0, x1) * 0.6, rnd.uniform(y0, y1) * 0.6, h + 0.035)); q = p + Vector((math.cos(a), math.sin(a), 0)) * rnd.uniform(6, 10); u = Vector((-math.sin(a), math.cos(a), 0)) * 0.3; m = p.lerp(q, 0.5) + u * 5; f = flat(B, (p, m - u, q, m + u), mul(PAL_[1], 0.55), st)[0]; f.normal_update(); f.normal_flip() if f.normal.z < 0 else None
    if style != "plinth":                                                                                                               # the runners' ochre on the front rim
        n = int((sx - 6) / 10); fy = min(p[1] for p in rows[-2]) - 0.10
        for k in range(n): x = (k - (n - 1) / 2) * 10 + rnd.uniform(-0.6, 0.6); a, b, c, d = [Vector((x + dx, fy + dy, h - dz)) for dx, dz, dy in ((-2.6, 1.7, 0.1), (2.4, 1.6, 0.1), (2.6, 0.55, 0), (-2.5, 0.5, 0))]; rbeam(B, (x, fy + 0.15, h - 1.15), (5.0 + rnd.uniform(-0.8, 0.5), 0.5, 1.05), 0.1, OCH6, st, "x", 0.05)
    if style == "block":                                                                                                                # timber shoring on the front
        hp = min(h, 30); [rbeam(B, (x, -hy_ - 3.4, hp / 2), (2.2, 2.2, hp), 0.3, OAK, wd, "z", 0.2) for x in (-13, 13)]; rbeam(B, (0, -hy_ - 3.4, hp + 0.9), (32, 2.6, 2.2), 0.3, OAKD, wd, "x", 0.25); [strut(B, (s * 13, -hy_ - 3.4, hp - 8), (s * 6, -hy_ - 3.4, hp - 0.4), 1.4, 1.4, 0.15, OAKL, wd) for s in (-1, 1)]
    X0, X1, Y0, Y1 = box; m = 0 if style == "step" else 5 if sx < 40 else 6                                                                                                # scree: one stone reaches each side of the old bounds, the rest lie along the front
    L = [(X0, 0, -1, 0, 2.3), (X1, 0, 1, 0, 2.6), (0, Y0, 0, -1, 2.7), (0, Y1, 0, 1, 2.2)][:4 if style != "step" else 2]
    for k, (ex, ey, dx, dy, r) in enumerate(L):
        t = rnd.uniform(-0.4, 0.4); x = ex - dx * r * 1.05 if dx else t * sx; y = ey - dy * r * 0.95 if dy else t * sy; rock(B, (x, y, r * 0.35), (r * 1.1, r * 1.0, r * 0.8), PAL_[k % 4], st, k + seed, 1)
    for k in range(m): r = rnd.uniform(1.0, 2.5); rock(B, (-sx / 2 + sx * (k + rnd.random()) / m, -sy / 2 - rnd.uniform(2.5, max(3.0, -Y0 - sy / 2 - 2.5)), r * 0.3), (r * 1.25, r, r * 0.8), mul(PAL_[k % 4], rnd.uniform(0.85, 1.05)), st, k + seed + 7, 1)
    if style == "step": [rock(B, (x, y, r * 0.3), (r * 1.25, r, r * 0.8), PAL_[k % 4], st, k + 91, 1) for k, (x, y, r) in enumerate(((-9, 17.2, 1.5), (4, 17.0, 1.9), (11, 17.6, 1.1), (18.4, -6, 1.5)))]
    if style == "plinth":                                                                                                               # grass in the joints and at the foot
        for k in range(9):
            a = rnd.choice((-1, 1)); x, y = (rnd.uniform(-sx / 2, sx / 2), a * hy_) if k % 2 else (a * hx_, rnd.uniform(-sy / 2, sy / 2)); p, d = onto(B, (x * 0.5, y * 0.5, rnd.uniform(2, h - 5)), (0, a, 0) if k % 2 else (a, 0, 0), 0.15)
            for j in range(3): q = Vector((-d.y, d.x, 0)); t = p + d * 1.3 + q * (j - 1) * 1.1 + Z * (1.5 - 0.5 * (j % 2)); flat(B, (p - q * 0.3 + Z * 0.1 * j, p + q * 0.3, t), mul(hx("#7E9A4A"), 0.85 + 0.12 * j), st); flat(B, (p + q * 0.3, p - q * 0.3 + Z * 0.1 * j, t), hx("#5E7A38"), st)
    B.finish(name, ao=0.20, top=0.30, bounce=0.10)
TERR = {"e_l1": (32, 62, 22, "ledge", 121, (-18.2, 20.0, -41.7, 32.8)), "e_l2": (32, 62, 44, "ledge", 122, (-19.4, 18.2, -41.6, 32.7)), "e_l3": (32, 62, 44, "ledge", 223,  (-21.7, 18.2, -41.0, 32.9)), "e_l4": (48, 72, 66, "ledge", 124, (-29.2, 25.6, -46.1, 37.7)), "c_c1": (32, 62, 20, "plinth", 111, (-18.3, 22.0, -39.4, 33.2)), "c_c2": (32, 62, 40, "plinth", 112, (-22.1, 21.6, -40.2, 33.4)), "c_c3": (32, 62, 40, "plinth", 113, (-21.4, 21.3, -39.1, 33.9)), "c_dais": (50, 66, 58, "plinth", 114, (-27.9, 28.1, -41.6, 35.4)), "block_52": (40, 40, 52, "block", 125, (-27.7, 30.9, -30.8, 21.9)), "step_22": (32, 32, 22, "step", 126, (-22.4, 21.0, -16.4, 19.0))}
for _k, _a in TERR.items():
    if _a[3] == "block0": continue
    def _mk(n="lib_j1_%s_ms6" % _k, a=_a): terrace(n, *a)
    _mk.__name__ = "lib_j1_%s_ms6" % _k; MODELS[_mk.__name__] = _mk

# ==== more batches above this line ======================================================================================
for _n, _r in (("lib_salv_fin_ms6", 0.45), ("lib_salv_shelter_ms6", 0.45), ("lib_i9_emitter_ms6", 0.42), ("lib_cr_hatch_ms6", 0.42), ("lib_flare_case_ms6", 0.42), ("lib_cave_mouth_rock_ms6", 0.52), ("lib_aerie2_lift_ms6", 0.42)): farther(_n, _r)
# ---- run ---------------------------------------------------------------------------------------------------------------
if __name__ == "__main__":
    for name, fn in MODELS.items():
        if ONLY and name not in ONLY: continue
        reset(); K[0] = 1.0; fn(); p, tris = export(name); print("TRIS", name, tris, os.path.getsize(p) // 1024)
    print("DONE")
