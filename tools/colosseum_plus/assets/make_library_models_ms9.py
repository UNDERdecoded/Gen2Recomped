# COLOSSEUM+ asset library (MS9, 2026-12-31; user: "keep the model agents going until all of the lower detailed objects are done as well"):
# the last sea pieces, the Aerie's wreck, the Aerie II and the station's dressing RE-MADE - ORIGINAL models (no disc data, no game art; every shape and
# texture generated here, seeded). Same origin, footprint, height, facing as the ones they stand in for (the comment at each function = the old bounds, front -Y).
#   blender.exe -b --factory-startup --python make_library_models_ms9.py -- <outdir> [name,name,...]
# Helpers = make_library_models_ms6.py's (and those it builds on), the shared near white pictures = make_library_models_mi1.py's.
import os, sys
_h15 = os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(_h15, "make_library_models_ms6.py"), encoding="utf-8").read().split("\n# ---- run ---")[0])
MODELS.clear(); SEED9 = 12401
def farther(name, ratio):
    base = MODELS[name]
    def go():
        base(); ob = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]; bpy.context.view_layer.objects.active = ob; ob.select_set(True); m = ob.modifiers.new("far", "DECIMATE"); m.ratio = ratio; bpy.ops.object.modifier_apply(modifier="far")
    go.__name__ = name; MODELS[name.replace("_ms9", "_lod_ms9")] = go
def finish9(self, name, **k):
    """ms5's finish; self.vcol may name the corners themselves"""
    self.vcol = {((round(v.co.x, 3), round(v.co.y, 3), round(v.co.z, 3)) if isinstance(v, bmesh.types.BMVert) else v): c for v, c in getattr(self, "vcol", {}).items()}; return finish5(self, name, **k)
def weld(B, d=0.004, sharp=0.7):
    """loose faces joined at their corners: fewer corners in the file, the folds stay hard"""
    B.vcol = {(round(v.co.x, 3), round(v.co.y, 3), round(v.co.z, 3)): c for v, c in getattr(B, "vcol", {}).items()}
    bmesh.ops.remove_doubles(B.bm, verts=list(B.bm.verts), dist=d); B.bm.normal_update()
    for e in B.bm.edges: e.smooth = not (len(e.link_faces) == 2 and e.calc_face_angle(0) > sharp and e.calc_length() > 0.5)
Builder.finish = finish9
def face(B, pts, col, mi, out, s=0.05, sharp=1.0):
    """one loose face through the points, turned to look along `out`"""
    f = B.bm.faces.new([B.bm.verts.new(p) for p in pts]); f.normal_update()
    if f.normal.dot(Vector(out)) < 0: f.normal_flip()
    paint(B, [f], col, mi, s, sharp); return f

# ==== batch 1: the smugglers' sea chest, the half-sunk skiff, the lily pads =============================================
@model
def lib_sea_chest_ms9():   # x -5.70 .. 11.00, y -4.20 .. 3.75, z -0.20 .. 11.40 (the collider's box stands at x -5.8 .. 11.8; the old lid hung in the air beside its chest)
    B = Builder(); wd, = mats(B, "wood"); mt = wd; rnd = random.Random(SEED9 + 1); K[0] = 0.8
    TONE = [hx(c) for c in ("#8A5E38", "#7A5030", "#94683F", "#6E482C")]; BAND, BR, DARK = hx("#474D55"), hx("#D8AE4A"), hx("#21170F"); W, D, H, X = 7.6, 3.3, 6.0, 2.65
    for s in (-1, 1):                                                                                                                   # the box: three boards a side, a little open at the joints
        for k in range(3):
            z = 0.75 + 1.72 * k + 0.86
            rbeam(B, (X, s * (D - 0.3), z), (2 * W - 0.1, 0.6, 1.66), 0.14, TONE[(k + s) % 4], wd, "x", 0.1, 0.075); rbeam(B, (X + s * (W - 0.32), 0, z), (0.6, 2 * D - 1.2, 1.62), 0.12, TONE[(k + 2 + s) % 4], wd, "y", 0.1, 0.075)
    rbeam(B, (X, 0, 0.42), (2 * W + 0.7, 2 * D + 0.6, 0.84), 0.18, TONE[3], wd, "x", 0.15, 0.075); face(B, [(X - W + .5, -D + .5, 4.6), (X + W - .5, -D + .5, 4.6), (X + W - .5, D - .5, 4.6), (X - W + .5, D - .5, 4.6)], DARK, wd, (0, 0, 1))
    for x in (X - W + 1.0, X, X + W - 1.0):                                                                                             # iron bands with their nails
        for s in (-1, 1): rbeam(B, (x, s * (D + 0.06), 3.35), (1.05, 0.24, 5.2), 0.08, BAND, mt, "z", 0.06); [stud(B, (x, s * (D + 0.17), z), (0, s, 0), 0.24, CHROME, mt, 4) for z in (1.6, 3.3, 5.0) if s < 0]
    for s in (-1, 1):
        for q in (-1, 1): rbeam(B, (X + s * (W + 0.05), q * (D - 0.55), 3.35), (0.24, 1.0, 5.2), 0.08, BAND, mt, "z", 0.06)
        a = X + s * (W + 0.2); rail(B, [(a, -1.5, 3.9), (a + s * 0.42, -1.3, 3.2), (a + s * 0.5, 0, 2.7), (a + s * 0.42, 1.3, 3.2), (a, 1.5, 3.9)], 0.2, ROPEC, wd, 5); [stud(B, (a - s * 0.1, q * 1.5, 4.0), (s, 0, 0), 0.5, BAND, mt, 5) for q in (-1, 1)]
    def lid():                                                                                                                          # the domed lid in its own frame: hinge along the back edge at z 0, the front at y -2 D
        N = 6; A = lambda k, r, o=0.0: (-D - (D + o) * math.cos(k / N * pi), 0.9 + (r + o) * math.sin(k / N * pi)); x0, x1 = X - W, X + W
        for k in range(N):
            (y0, z0), (y1, z1) = A(k, 2.5), A(k + 1, 2.5); c = Vector((0, y0 + y1 + 2 * D, z0 + z1 - 1.8)); face(B, [(x0, y0, z0), (x1, y0, z0), (x1, y1, z1), (x0, y1, z1)], TONE[k % 4], wd, c, 0.075)
            q0, q1 = A(k, 2.0, -0.5), A(k + 1, 2.0, -0.5); face(B, [(x0 + .4, *q0), (x1 - .4, *q0), (x1 - .4, *q1), (x0 + .4, *q1)], DARK, wd, -c)
        for x, s in ((x0, -1), (x1, 1)): face(B, [(x, *A(k, 2.5)) for k in range(N + 1)] + [(x, 0, 0), (x, -2 * D, 0)], TONE[1], wd, (s, 0, 0), 0.075)
        for y, s in ((0, 1), (-2 * D, -1)): face(B, [(x0, y, 0), (x1, y, 0), (x1, y, 0.9), (x0, y, 0.9)], TONE[3], wd, (0, s, 0), 0.075)
        for y0, y1 in ((-0.7, 0), (-2 * D, 0.7 - 2 * D)): face(B, [(x0, y0, 0), (x1, y0, 0), (x1, y1, 0), (x0, y1, 0)], TONE[2], wd, (0, 0, -1))
        for x in (X - W + 1.0, X, X + W - 1.0):
            P = [(0.12, -0.05)] + [A(k, 2.5, 0.09) for k in range(N + 1)][::-1] + [(-2 * D - 0.12, -0.05)]; V = [(Vector((x - .52, y, z)), Vector((x + .52, y, z))) for y, z in P]
            for k, ((a, b), (c, d)) in enumerate(zip(V, V[1:])): o = Vector((0, (a.y + c.y) / 2 + D, (a.z + c.z) / 2 - 0.6)); face(B, [a, b, d, c], BAND, mt, o); 
            for k in (1, 3, 5): y, z = A(k, 2.5, 0.09); stud(B, (x, y, z), (0, y + D, z - 0.9), 0.24, CHROME, mt, 4)
        rbeam(B, (X, -2 * D - 0.22, 0.2), (1.8, 0.3, 1.9), 0.1, BR, mt, "z", 0.08)
    grab(B, lid, T(0, D, 5.8) @ Rx(-0.52)); [rbeam(B, (x, D + 0.1, 5.85), (1.8, 0.5, 0.5), 0.1, BAND, mt, "x") for x in (X - W + 1.0, X, X + W - 1.0)]
    rbeam(B, (X, -D - 0.12, 4.6), (2.1, 0.3, 1.9), 0.1, BR, mt, "x", 0.08); spot(B, (X, -D - 0.28, 4.55), (0, -1, 0), 0.38, DARK, mt, 6); rail(B, [(X - 0.55, -D - 0.35, 5.6), (X - 0.5, -D - 0.6, 6.2), (X + 0.5, -D - 0.6, 6.2), (X + 0.55, -D - 0.35, 5.6)], 0.16, BR, mt, 4)
    for k in range(9): x = X - 5.6 + k * 1.35 + rnd.uniform(-0.3, 0.3); y = -1.9 + rnd.uniform(-0.6, 1.0); spot(B, (x, y, 5.2 + 0.12 * (k % 3)), (rnd.uniform(-0.4, 0.4), rnd.uniform(-0.6, 0.1), 1), 0.68, (hx("#F6CE58"), hx("#E4B23C"))[k % 2], mt, 7)
    hid = [f for f in B.bm.faces if B.facecol.get(f) == BAND and len(f.verts) == 4 and ((lambda c, n: abs(n.y) > 0.9 and n.y * c.y < 0 and abs(c.y) > D - 0.2 and c.z < 5.9 or abs(n.x) > 0.9 and n.x * (c.x - X) < 0 and abs(c.x - X) > W - 0.2)(f.calc_center_median(), f.normal))]
    hid += [f for f in B.bm.faces if f.normal.z < -0.9 and f.calc_center_median().z < 0.9]; bmesh.ops.delete(B.bm, geom=hid, context="FACES")                     # what lies against the boards or the ground is never seen
    for v in B.bm.verts: v.co.y -= 0.2
    weld(B); B.finish("lib_sea_chest_ms9", ao=0.30, top=0.25, bounce=0.06)
@model
def lib_sunk_skiff_ms9():   # x -17.75 .. 26.25, y -11.84 .. 5.33, z -4.62 .. 7.84 (bow at +X, down by the stern and leaning to -Y; the sea stands at z 0.8, so the stern half lies under it)
    B = Builder(); wd, = mats(B, "wood"); cl = wd; rnd = random.Random(SEED9 + 2); K[0] = 0.6; LEN, BEAM, DEP = 34.0, 11.0, 6.0; M = T(0, 0, -2.6) @ Ry(-0.12) @ Rx(0.22); NS, NU = 10, 6
    WO, WI, PAINT, SILT, WEED = (hx("#A98E70"), hx("#96795B"), hx("#B39A7C")), hx("#6E5640"), hx("#5E9AA0"), hx("#A79C82"), (hx("#4E6A2E"), hx("#6E8A3C"), hx("#3C5230"))
    def sec(t): hb = BEAM / 2 * (math.sin(pi * min(1.0, 0.15 + t * 0.95)) ** 0.7) * (0.92 if t < 0.1 else 1.0); return max(0.42, hb), DEP + 4.8 * (t - 0.4) ** 2
    def P(t, u, off=0.0, k=1.0): hb, sh = sec(t); a = u * pi / 2; return M @ Vector((-LEN / 2 + LEN * t, math.copysign(1, k) * ((abs(k) * hb) * math.cos(a) + off * math.cos(a)), sh - math.sin(a) * (sh - (0.45 if abs(k) < 1 else 0)) - off * math.sin(a)))
    hole = {(-1, 6, 1), (-1, 7, 1), (-1, 6, 2)}; rowf = {}
    for s in (-1, 1):
        for i in range(NS):
            t0, t1 = i / NS, (i + 1) / NS; mid = M @ Vector((-LEN / 2 + LEN * (t0 + t1) / 2, 0, DEP * 0.6))
            for j in range(NU):                                                                                                         # clinker planks: every strake's lower edge laps over the next one
                u0, u1 = j / NU, (j + 1) / NU; q = [P(t0, u0, 0, s), P(t1, u0, 0, s), P(t1, u1, 0.26 * (j < 2), s), P(t0, u1, 0.26 * (j < 2), s)]; o = sum(q, Vector()) / 4 - mid
                if (s, i, j) in hole:                                                                                                    # stove in: splintered ends stand in the gap
                    if (s, i - 1, j) not in hole: a, b = q[0], q[3]; face(B, [a, a.lerp(q[1], 0.55), a.lerp(b, 0.5), b], WO[1], wd, o); face(B, [a.lerp(b, 0.5), b.lerp(q[2], 0.35), b], WO[2], wd, o)
                    if (s, i + 1, j) not in hole: a, b = q[1], q[2]; face(B, [a, a.lerp(q[0], 0.3), a.lerp(b, 0.6)], WO[0], wd, o); face(B, [a.lerp(b, 0.4), b.lerp(q[3], 0.5), b], WO[2], wd, o)
                    continue
                c = PAINT if j == 0 else WO[(j + (i // 4)) % 3]; f = face(B, q, c, wd, o, 0.06); wet = 0.55
                B.vcol = getattr(B, "vcol", {})
                for l in f.loops: z = l.vert.co.z; g = mix(c, hx("#54603E"), max(0, min(0.75, (2.6 - z) / 3.2))); B.vcol[l.vert] = mul(g, 0.93 + 0.12 * noise.noise(Vector((l.vert.co.x * 0.5, j * 3.1, 2))))
                if j < 2: face(B, [q[3], q[2], P(t1, u1, 0, s), P(t0, u1, 0, s)], hx("#3E3022"), wd, (0, 0, -1) if j < 4 else -o * -1)
            for j in (0, 2, 4):                                                                                                         # the inside, one sheet over two strakes
                u0, u1 = j / NU, (j + 2) / NU
                if s < 0 and i in (6, 7) and j == 0: continue
                q = [P(t0, u0, 0, s * 0.94), P(t1, u0, 0, s * 0.94), P(t1, u1, 0, s * 0.94), P(t0, u1, 0, s * 0.94)]; face(B, q, mul(WI, 0.86), wd, mid - sum(q, Vector()) / 4 + Vector((0, 0, 0.1)), 0.06)
            if (s, i) != (-1, 7): a, b = P(t0, 0, 0.42, s), P(t1, 0, 0.42, s); c, d = P(t0, 0, 0, s * 0.90), P(t1, 0, 0, s * 0.90); up = M.to_3x3() @ Vector((0, 0, 0.45)); face(B, [a + up, b + up, d + up, c + up], hx("#C9AE86"), wd, (0, 0, 1)); face(B, [a, b, b + up, a + up], hx("#A5855C"), wd, a - mid); face(B, [c, d, d + up, c + up], hx("#8A6C4A"), wd, mid - c)
        for t in (0.13, 0.30, 0.47, 0.60, 0.88):                                                                                        # ribs
            for j in range(3):
                e = 0.011; q = [P(t - e, j / 3, 0, s * 0.90), P(t + e, j / 3, 0, s * 0.90), P(t + e, (j + 1) / 3, -0.1, s * 0.90), P(t - e, (j + 1) / 3, -0.1, s * 0.90)]; mid = M @ Vector((-LEN / 2 + LEN * t, 0, DEP * 0.7)); face(B, q, hx("#B0926A"), wd, mid - sum(q, Vector()) / 4 + Vector((0, 0, 0.1)))
    tr = [P(0, k / 6, 0, 1) for k in range(7)] + [P(0, k / 6, 0, -1) for k in range(5, -1, -1)]; face(B, tr, WO[1], wd, (-1, 0, 0), 0.06); face(B, [p + Vector((0.5, 0, 0)) for p in tr], WI, wd, (1, 0, 0), 0.06)
    def loc(fn): grab(B, fn, M)
    loc(lambda: prism(B, [(16.2, 0.2), (17.6, 1.6), (18.3, 5.0), (18.4, 8.4), (17.2, 8.6), (16.6, 6.0), (15.2, 1.0)], -0.45, 0.45, 0.12, hx("#8A6C4C"), wd, 0.06)); loc(lambda: rbeam(B, (1.0, 0, -0.1), (29.0, 0.8, 0.6), 0.15, hx("#6E5640"), wd, "x", 0.12, 0.06))
    for t, br in ((0.42, 0), (0.70, 1)):                                                                                                # two thwarts, the forward one snapped
        x = -LEN / 2 + LEN * t; hb, sh = sec(t)
        if not br: loc(lambda: rbeam(B, (x, 0, sh - 1.45), (2.3, hb * 1.72, 0.55), 0.12, hx("#B4946C"), wd, "y", 0.1, 0.06))
        else: loc(lambda: grab(B, lambda: prism(B, [(0, -0.28), (hb * 1.05, -0.28), (hb * 0.8, 0.0), (hb * 1.12, 0.05), (hb * 0.9, 0.28), (0, 0.28)], -1.1, 1.1, 0.05, hx("#B4946C"), wd, 0.06), T(x, hb * 0.86, sh - 1.45) @ Rz(pi) @ Matrix(((0, 1, 0, 0), (1, 0, 0, 0), (0, 0, 1, 0), (0, 0, 0, 1))) @ Ry(0.18)))
    def silt(i, j):                                                                                                                     # the hold has filled with sand: deep at the stern, running out forward
        t = 0.02 + 0.80 * i / 7; hb, sh = sec(t); z = (3.4 - 2.7 * (i / 7) ** 1.3) + 0.45 * noise.noise(Vector((i * 0.8, j * 0.9, 7))); w = hb * 0.92 * math.sqrt(max(0.02, 1 - (1 - z / sh) ** 2)); return M @ Vector((-LEN / 2 + LEN * t, (j / 3 * 2 - 1) * w, z + 0.35 * (1 - abs(j / 1.5 - 1))))
    V = skin(B, silt, 7, 3, SILT, cl, False, 0.08, 2.0); B.bm.normal_update()
    for f in {f for r in V for v in r for f in v.link_faces}:
        if f.normal.z < 0: f.normal_flip()
    # an oar left lying over the gunwales, its blade to -Y
    A, C = Vector((25.2, -10.4, 4.1)), Vector((7.0, 1.8, 5.3)); d = (A - C).normalized(); rail(B, [C, C.lerp(A, 0.5), C.lerp(A, 0.78)], 0.34, hx("#C8A878"), wd, 6); n = d.cross(Z).normalized(); bl = [C.lerp(A, 0.76) + n * 0.35, C.lerp(A, 0.84) + n * 0.95, A + n * 0.85, A - n * 0.85, C.lerp(A, 0.84) - n * 0.95, C.lerp(A, 0.76) - n * 0.35]
    for u, c in ((0.16, hx("#D0B084")), (-0.16, hx("#A98A60"))): face(B, [p + Z * u for p in bl], c, wd, (0, 0, u), 0.06)
    for a, b in zip(bl, bl[1:] + bl[:1]): face(B, [a + Z * 0.16, b + Z * 0.16, b - Z * 0.16, a - Z * 0.16], hx("#B89868"), wd, (a + b) / 2 - C.lerp(A, 0.88))
    swept(B, [M @ Vector(p) for p in ((17.4, 0, 8.0), (18.9, -1.8, 6.8), (18.6, -4.0, 4.2), (16.0, -6.6, 2.3), (12.5, -8.6, 1.9), (9.5, -8.1, 1.7))], 0.24, ROPEC, cl, 4, 1)                 # the painter trails into the water
    for k in range(12):                                                                                                                 # weed hanging from the planks along the waterline
        s = (-1, 1)[k % 2]; t = 0.10 + 0.80 * ((k * 0.381) % 1); u = 0.30 + 0.22 * ((k * 0.61) % 1); p = P(t, u, 0.44, s); o = (p - M @ Vector((-LEN / 2 + LEN * t, 0, 4))).normalized(); w = Vector((0.55 + 0.25 * (k % 3), 0, 0)); L = 1.5 + 0.5 * (k % 4); g = Z * -L + o * 0.25
        f = face(B, [p - w, p + w, p + w * 0.7 + g * 0.6 + Vector((0.2, 0, 0)), p + g + Vector((0.3, 0, 0)), p - w * 0.6 + g * 0.7], WEED[k % 3], cl, o)
    for k, (t, u, s, r) in enumerate(((0.36, 0.55, -1, 0.9), (0.62, 0.5, -1, 1.1), (0.75, 0.62, 1, 0.8), (0.5, 0.45, 1, 0.9))): p = P(t, u, 0.2, s); [stud(B, p + Vector((dx, 0, dz)), p - M @ Vector((-LEN / 2 + LEN * t, 0, 4)), 0.42, hx("#E4DCC8"), cl, 5) for dx, dz in ((0, 0), (0.8, 0.25), (0.35, -0.6))]     # barnacles
    for v in B.bm.verts: v.co.z = max(v.co.z, -4.95); v.co.y += 0.1
    weld(B)
    for f in B.bm.faces:
        for l in f.loops: q = l.vert.co; l[B.uv].uv = (q.x * 0.06, (q.y * 0.6 + q.z) * 0.06)
    B.finish("lib_sunk_skiff_ms9", ao=0.30, top=0.25, bounce=0.05)
@model
def lib_lily_pads_ms9():   # x -9.47 .. 6.71, y -10.30 .. 9.67, z 0.20 .. 1.40 (one part, one picture; dozens stand along the streams: kept light)
    rnd = random.Random(117 + 14); B = Builder(); cl, = mats(B, "cloth"); G0, G1, RIM, VEIN = hx("#4E9A3C"), hx("#3A7A30"), hx("#7C5A34"), hx("#8CBC62"); B.vcol = {}; pads = []
    for i in range(6):
        cx, cy = rnd.uniform(-9, 9), rnd.uniform(-9, 9); r = rnd.uniform(2.0, 3.6); a0 = rnd.uniform(0, tau); pads.append((cx, cy, r, a0))
        if i == 2: fx, fy = cx, cy
    for i, (cx, cy, r, a0) in enumerate(pads):
        z = 0.22 + 0.05 * i; n = 9; c = B.bm.verts.new((cx, cy, z + 0.02)); q = lambda s, k, h: Vector((cx + math.cos(a0 + 0.13 + s / n * (tau - 0.26)) * r * k, cy + math.sin(a0 + 0.13 + s / n * (tau - 0.26)) * r * k, z + h)); mid = [B.bm.verts.new(q(s, 0.72, 0.0)) for s in range(n + 1)]
        rim = [B.bm.verts.new(q(s, 1.0 if 0 < s < n else 0.93, 0.10 + 0.13 * ((s * 7 + i) % 3 == 0))) for s in range(n + 1)]; fs = []; base = mix(G0, G1, (i % 3) / 2)
        for s in range(n): fs.append(B.bm.faces.new([c, mid[s], mid[s + 1]])); fs.append(B.bm.faces.new([mid[s], rim[s], rim[s + 1], mid[s + 1]]))
        paint(B, fs, base, cl, 0.12, 3.0); B.vcol[c] = VEIN
        for s in range(n + 1): B.vcol[mid[s]] = mul(base, 1.20 if s % 2 else 0.78); B.vcol[rim[s]] = mix(base, RIM, 0.55 if s % 3 else 0.25)
    for m, r, w, h, col in ((6, 1.35, 0.62, 0.55, hx("#F4B8CC")), (5, 0.8, 0.5, 1.05, hx("#FBE2EA"))):                                       # one open flower: two rows of folded petals round a yellow eye
        for k in range(m): a = k / m * tau + (0.4 if m == 5 else 0); d, e = Vector((math.cos(a), math.sin(a), 0)), Vector((-math.sin(a), math.cos(a), 0)); o = Vector((fx, fy, 0.36)); t = B.bm.verts.new(o + d * r + Z * h); f0, l_, r_ = (B.bm.verts.new(o + v) for v in (d * 0.1, d * r * 0.55 + e * w + Z * h * 0.55, d * r * 0.55 - e * w + Z * h * 0.55)); paint(B, [B.bm.faces.new([f0, r_, t, l_])], col, cl, 0.1); B.vcol[f0] = hx("#E48CAE"); B.vcol[t] = hx("#FFF4F6")
    stud(B, (fx, fy, 0.5), (0, 0, 1), 0.42, hx("#F2C23C"), cl, 5)
    B.bm.normal_update()
    for f in B.bm.faces:
        if f.normal.z < 0: f.normal_flip()
    B.finish("lib_lily_pads_ms9", ao=0.0, top=0.28)

# ==== more batches above this line ======================================================================================
for _n, _r in (("lib_sunk_skiff_ms9", 0.45),): farther(_n, _r)
# ---- run ---------------------------------------------------------------------------------------------------------------
if __name__ == "__main__":
    for name, fn in MODELS.items():
        if ONLY and name not in ONLY: continue
        reset(); K[0] = 1.0; fn(); p, tris = export(name); print("TRIS", name, tris, os.path.getsize(p) // 1024)
    print("DONE")
