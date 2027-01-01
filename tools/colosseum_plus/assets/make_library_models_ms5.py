# COLOSSEUM+ asset library (MS5, 2026-12-31; user: "keep the model agents going until all of the lower detailed objects are done as well"):
# the fifth set of plain pieces RE-MADE - ORIGINAL models (no disc data, no game art; every shape and texture generated here, seeded).
# Same origin, footprint, height, facing as the ones they stand in for (the comment at each function = the old bounds, front -Y).
#   blender.exe -b --factory-startup --python make_library_models_ms5.py -- <outdir> [name,name,...]
# Helpers = make_library_models_ms4.py's, the shared near white pictures = make_library_models_mi1.py's (equal bytes = one image in the TexCache).
import os, sys
_h11 = os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(_h11, "make_library_models_ms4.py"), encoding="utf-8").read().split("\n# ---- run ---")[0])
MODELS.clear(); SEED5 = 9801
def farther(name, ratio):
    base = MODELS[name]
    def go():
        base(); ob = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]; bpy.context.view_layer.objects.active = ob; ob.select_set(True); m = ob.modifiers.new("far", "DECIMATE"); m.ratio = ratio; bpy.ops.object.modifier_apply(modifier="far")
    go.__name__ = name; MODELS[name.replace("_ms5", "_lod_ms5")] = go
def finish5(self, name, ao=0.45, top=0.25, sun=(0.35, -0.45, 0.82), bounce=0.0):
    """Builder.finish with one addition: a corner listed in self.vcol has its own colour; a face listed in self.fmul is that much brighter or darker (cut facets)"""
    bm = self.bm; bm.normal_update(); zs = [v.co.z for v in bm.verts]; z0, span = min(zs), max(1e-3, max(zs) - min(zs)); sv = Vector(sun).normalized(); vc, fm = getattr(self, "vcol", {}), getattr(self, "fmul", {}); crev = {}
    for v in bm.verts:
        q = [(e.other_vert(v).co - v.co) for e in v.link_edges]; crev[v] = sum(max(0.0, d.normalized().dot(v.normal)) for d in q if d.length > 1e-6) / max(1, sum(d.length > 1e-6 for d in q))
    for f in bm.faces:
        fb = self.facecol.get(f, (1, 1, 1, 1))
        for l in f.loops:
            v = l.vert; base = vc.get((round(v.co.x, 3), round(v.co.y, 3), round(v.co.z, 3)), fb); base = tuple(q * fm.get(f, 1.0) for q in base[:3]) + (1,); occ = (1.0 - ao * (1.0 - (v.co.z - z0) / span) ** 1.6) * (1.0 - 0.35 * crev[v]); m = f.normal if f.smooth is False else v.normal; li = 0.62 + top * max(0.0, m.z) + 0.28 * max(0.0, m.dot(sv)) + bounce
            l[self.col] = tuple(max(0.0, min(1.0, base[k] * occ * li)) for k in range(3)) + (fb[3],)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob); [me.materials.append(m) for m in self.mats]; return ob
Builder.finish = finish5
def mix(a, b, t): t = max(0, min(1, t)); return tuple(a[i] * (1 - t) + b[i] * t for i in range(3)) + (1,)
def since(B, f0): return [f for f in B.bm.faces if f not in f0]
def spot(B, c, d, r, col, mi, n=6):
    """a flat round mark on a face that looks along d: one face (lightening holes, dark sockets)"""
    F = fr(c, d); f = B.bm.faces.new([B.bm.verts.new(F @ Vector((math.cos(k / n * tau) * r, math.sin(k / n * tau) * r, 0))) for k in range(n)]); return paint(B, [f], col, mi)
def stud(B, c, d, r, col, mi, n=5):
    """a rivet or bolt head at its cheapest: a low cone without a base"""
    F = fr(c, d); o = B.bm.verts.new(F @ Vector((0, 0, r * 0.75))); q = [B.bm.verts.new(F @ Vector((math.cos(k / n * tau) * r, math.sin(k / n * tau) * r, 0))) for k in range(n)]; return paint(B, [B.bm.faces.new([o, q[k], q[(k + 1) % n]]) for k in range(n)], col, mi, sharp=2)
VI5, VL5, VD5 = hx("#8A4CE0"), hx("#D9B8FF"), hx("#4A2482")


# ==== batch 1: psi cage, crawler running gear, radio mast, research tent =================================================
@model
def lib_gl_cage_ms5():   # x -27.00 .. 46.00, y +-23.78, z 0 .. 49.00 (six posts at r 24, a POKeMON stands inside; the generator at (40, 0), its screen to -Y)
    B = Builder(); mt, dc = mats(B, "metal", "decal"); mf = B.mat(material("ms5_psi_field", alpha=0.3)); K[0] = 0.62
    ST, GU, CE = hx("#8C96A4"), hx("#474E5C"), hx("#D8CFC0"); P = [(math.cos(k * tau / 6) * 24, math.sin(k * tau / 6) * 24) for k in range(6)]
    def post():                                                                                                                        # local +x = outwards
        turned(B, [(3.0, 0), (3.0, 0.9), (2.5, 1.5), (1.7, 1.9), (1.0, 4.4), (0.95, 13.0)], 16, lambda i, k: GU if k < 4 else ST, mt, ID)
        for z in (13.0, 27.0): turned(B, [(0.95, 0), (1.75, 0.5), (1.75, 1.5), (0.95, 2.2), (0.85, 14.0)], 13, lambda i, k: CE if k == 1 else mul(CE, 0.75) if k in (0, 2) else ST, mt, T(0, 0, z))      # ceramic insulators
        turned(B, [(0.85, 41.0), (2.1, 41.8), (2.2, 42.8), (0.001, 43.7)], 16, GU, mt, ID); ball(B, (0, 0, 45.4), 1.55, VL5, mt, 11)
        for j in range(3): a = j * tau / 3; rail(B, [pol(a, 1.7, 43.0), pol(a, 2.35, 45.2), pol(a, 1.5, 47.4), pol(a, 0.3, 48.2)], 0.36, GU, mt, 4)
        turned(B, [(0.6, 47.6), (1.0, 48.1), (0.001, 49.0)], 10, ST, mt, ID)
        rbeam(B, (-1.35, 0, 22), (0.5, 0.7, 30), 0.1, VI5, mt, "z", 0.05)
    for k in range(6): grab(B, post, T(*P[k], 0) @ Rz(k * tau / 6))
    for k in range(6):
        a, b = Vector((*P[k], 0)), Vector((*P[(k + 1) % 6], 0)); o = (a + b).normalized(); d = (b - a).normalized()
        for z, r in ((3.6, 0.55), (42.5, 0.6)): rod(B, a + Z * z, b + Z * z, r, 7, GU, mt); turned(B, [(r, -1.4), (r * 1.7, -1.1), (r * 1.7, 1.1), (r, 1.4)], 11, ST, mt, fr((a + b) / 2 + Z * z, d))
        f0 = set(B.bm.faces); F = lambda u, v, a=a, b=b, o=o: a.lerp(b, u) + o * (1.1 * math.sin(pi * u) * math.sin(pi * v)) + Z * (4.0 + 38.4 * v); sheet(B, F, 4, 4, VI5, mf)          # the field swells a little, brighter along its rails
        run(B, since(B, f0), lambda c: mix(VI5, VL5, abs((c.z - 23.2) / 19.2) ** 4 * 0.9 + 0.12 * noise.noise(c * 0.13)))
        for j, v in enumerate((0.3, 0.7)):                                                                                      # arcs running from post to post
            rail(B, [F(u, v) + o * 0.35 + Z * (0.9 * math.sin(u * 19 + k * 2 + j * 3)) for u in (0.02, 0.18, 0.34, 0.5, 0.66, 0.82, 0.98)], 0.17, VL5 , mt, 3)
    grab(B, lambda: (stack(B, [(5.7, 7.6, 1.0, 0), (6.0, 7.8, 1.2, 0.5), (6.0, 7.8, 1.2, 1.4), (5.3, 7.1, 1.1, 1.9), (5.3, 7.1, 1.1, 9.8), (4.6, 6.4, 1.1, 10.7), (2.0, 3.0, 0.6, 11.0)], lambda c, n: GU if c.z < 1.8 else hx("#6A6480") if c.z < 9.9 else hx("#7C7694"), mt, 2),
        panel(B, (0, -7.1, 7.0), (1, 0, 0), (0, 0, 1), 7.6, 4.4, 0.6, 0.5, GU, mt, glass=mt, fw=0.5, gcol=INK, n=2), decal(B, (0, -7.24, 7.0), (1, 0, 0), (0, 0, 1), 6.4, 3.3, 6, dc, hx("#E0B8FF")),
        turned(B, [(1.5, 0), (1.5, 0.35), (1.25, 0.5), (1.1, 0.35), (0.001, 0.35)], 16, lambda i, k: hx("#D9AE4A") if k < 3 else GU, mt, fr((0, -7.05, 3.3), (0, -1, 0))), prism(B, [(0, 2.4), (0.55, 3.3), (0, 4.2), (-0.55, 3.3)], -7.75, -7.3, 0.12, VI5, mt)), T(40, 0, 0))
    for s in (-1, 1): [knob(B, (40 + s * 3.4, -7.1, 3.3), (0, -1, 0), 0.6, 0.5, RED if s > 0 else CE, mt, 10)]
    for j in range(5): rbeam(B, (45.5, -4.8 + j * 2.4, 5.9), (0.9, 0.5, 6.6), 0.1, GU, mt, "z", 0.05); rbeam(B, (37.0 + j * 1.5, 7.35, 5.9), (0.45, 0.8, 6.6), 0.1, GU, mt, "z", 0.05)          # cooling fins
    for y in (-3.4, 0.0, 3.4):                                                                                                         # three bushings, a hose from each to a post
        turned(B, [(1.3, 10.2), (1.3, 11.2), (0.8, 11.4), (1.3, 12.0), (0.8, 12.7), (0.5, 14.4), (0.001, 14.6)], 12, lambda i, k: GU if k < 2 else CE if k < 5 else STEEL, mt, T(38.4, y, 0))
    for k, y in ((5, -3.4), (0, 0.0), (1, 3.4)):
        x_, y_ = P[k]; q = Vector((x_, y_, 0)); o = q.normalized(); s = q + o * 2.0 + Z * 9.5; swept(B, [(38.4, y, 14.2), (36.2, y * 1.05, 14.0), (34.0, y * 1.2, 9.0), (31.8, y + (y_ - y) * 0.25, 1.1), tuple(q.lerp(Vector((31, y, 0)), 0.35) + Z * 0.6), tuple(q + o * 3.3 + Z * 2.6), tuple(s)], 0.5, INK, mt, 4, 2)
    B.finish("lib_gl_cage_ms5", ao=0.18, top=0.24, bounce=0.06)

@model
def lib_cr_track_wheels_ms5():   # x -10.00 .. 13.60, y -105.20 .. 102.50, z 0.44 .. 27.56 (stands inside the crawler's track band, seen from +X; six wheels' worth of dust; also on roads: kept light)
    B = Builder(); mt, ru = mats(B, "metal", "rusty"); GU, ST, RB, SA, RD = hx("#6A727A"), hx("#98A0A6"), hx("#2E3034"), hx("#C8A878"), hx("#A8583A"); hl = 104.0; K[0] = 0.7; X = Vector((1, 0, 0))
    def dusty(c0): return lambda c, n: mix(c0, SA, 0.62 - c.z / 16 + 0.25 * noise.noise(c * 0.3))
    for k in range(7):
        y = -hl + 30 + k * 148 / 6; M = fr((0, y, 9), X); a0 = k * 0.7
        turned(B, [(8.4, 4.4), (8.4, 8.3), (7.3, 8.6), (5.2, 7.3), (3.1, 7.6), (2.7, 12.6), (0.001, 13.6)], 17, lambda i, q: dusty((RB, RB, ST, GU, GU, ST, RD)[q])(M @ Vector((0, 0, 0)) + Vector((0, 0, math.sin(i / 14 * tau) * 6)), None), ru, M)      # tyre, rolled rim, dish, hub, cap
        for j in range(4): a = a0 + j * tau / 4; q = Vector((0, y + math.cos(a) * 5.4, 9 + math.sin(a) * 5.4)); spot(B, q + X * 7.75, X + Vector((0, math.cos(a), math.sin(a))) * -0.35, 1.15, INK, mt)      # lightening holes
        turned(B, [(8.4, -8.6), (8.4, -4.4), (3.0, 4.6)], 11, lambda i, q: RB if q == 0 else GU, mt, M)
        rod(B, (0, y + 1.0, 9.6), (0, y + 9.6 if k < 6 else y - 9.6, 18.6), 1.5, 6, GU, ru)                                          # its swing arm
    rbeam(B, (0, -2, 19.2), (6.4, 158, 3.4), 0.6, mul(GU, 0.9), ru, "y", 0.4)                                                              # the frame they hang from
    for k in range(8): stud(B, (3.2, -76 + k * 21.2, 19.2), X, 0.8, ST, mt)
    for k in range(3):
        y = -hl + 50 + k * 54; turned(B, [(0.001, -9.0), (2.6, -8.7), (2.6, -5.4), (1.5, -5.0), (1.5, 5.0), (2.6, 5.4), (2.6, 8.7), (0.001, 9.4)], 12, lambda i, q: ST if q in (1, 5) else GU, mt, fr((0, y, 24.5), X)); grab(B, lambda: acrossx(B, [(y - 3.0, 20.7), (y + 3.0, 20.7), (y + 1.1, 25.9), (y - 1.1, 25.9)], -2.0, 2.0, 0.3, GU, ru), ID)
    c = Vector((0, -hl + 13, 14))                                                                                                      # the drive sprocket: two toothed rings on a waisted drum, a bolted hub
    for x in (-7.4, 7.4):
        n = 12; P = [(math.cos((j + q) / n * tau) * r, math.sin((j + q) / n * tau) * r) for j in range(n) for q, r in ((-0.32, 11.7), (-0.14, 14.1), (0.14, 14.1), (0.32, 11.7))]; F = fr(c + X * x, X)
        loft(B, [[F @ Vector((u, v, w)) for u, v in P] for w in (-1.3, 1.3)], lambda q, n_: ST if (q - c).length > 13.3 and abs(n_.x) < 0.5 else mul(GU, 0.95), ru, sharp=0.5)
    turned(B, [(11.0, -8.2), (8.6, -4.0), (8.6, 4.0), (11.0, 8.2)], 16, mul(GU, 0.7), ru, fr(c, X), uvu=3); turned(B, [(9.0, 8.75), (8.4, 9.3), (5.2, 9.3), (4.4, 11.0), (0.001, 11.6)], 18, lambda i, q: RD if q > 1 else ST, ru, fr(c, X))
    for j in range(8): a = j / 8 * tau; stud(B, c + Vector((9.3, math.cos(a) * 7.0, math.sin(a) * 7.0)), X, 0.85, ST, mt)
    c = Vector((0, hl - 13, 13))                                                                                                       # the idler: a spoked wheel, its tension screw
    turned(B, [(10.0, -10), (11.5, -9.6), (11.5, 9.6), (9.6, 10.0), (9.3, 8.4)], 20, lambda i, q: ST if q == 1 else GU, ru, fr(c, X)); spot(B, c + X * 8.2, X, 9.4, INK, mt, 14); spot(B, c - X * 9.0, -X, 10.2, INK, mt, 14)
    for j in range(6): a = j / 6 * tau + 0.3; d = Vector((0, math.cos(a), math.sin(a))); strut(B, c + X * 8.9 + d * 3.0, c + X * 8.9 + d * 9.8, 2.2, 1.2, 0.3, GU, ru)
    turned(B, [(4.2, 8.2), (4.0, 10.0), (0.001, 11.8)], 13, RD, ru, fr(c, X)); rod(B, c - Vector((0, 4, -1)) , (0, hl - 32, 18.6), 1.5, 8, ST, mt); turned(B, [(1.5, -3), (2.1, -2.6), (2.1, 2.6), (1.5, 3)], 9, RD, mt, fr((0, hl - 27, 17.4), (0, -1, 0.3)))
    B.finish("lib_cr_track_wheels_ms5", ao=0.18, top=0.22, bounce=0.06)

@model
def lib_salv_mast_ms5():   # x +-35.20, y -31.20 .. 39.20, z -0.04 .. 102.60 (block 14 x 14; guys to (-34, -30), (34, -26), (0, 38); the generator at (10, 10))
    B = Builder(); mt, ru, dc, st = mats(B, "metal", "rusty", "decal", "stone"); K[0] = 0.5; ST, GU, WH, RD, YE, CON = hx("#9AA4AC"), hx("#4C555E"), hx("#EDE6D8"), hx("#C4442E"), hx("#DDA52C"), hx("#B5AFA2")
    rbeam(B, (0, 0, 0.78), (14, 14, 1.64), 0.6, CON, st, "z", 0.3); H = 86.0; C = ((-3, -3), (3, -3), (3, 3), (-3, 3)); leg = lambda i, z: Vector((C[i][0] * (1.6 - 1.2 * z / H), C[i][1] * (1.6 - 1.2 * z / H), z)); L = [1.6, 11, 21, 31, 40, 49, 58, 67, 77, H]; tone = lambda z: ST if z < 47 else RD if z < 59 or z > 76 else WH
    for i in range(4):
        rbeam(B, tuple(leg(i, 1.9)), (2.6, 2.6, 0.6), 0.2, GU, ru, "x", 0.1); [stud(B, leg(i, 2.2) + Vector((a, -a * C[i][0] * C[i][1] / 9, 0)), (0, 0, 1), 0.4, STEEL, mt) for a in (-0.95, 0.95)]
        for a, b in zip(L, L[1:]): rod(B, leg(i, a), leg(i, b), 0.55, 5, tone((a + b) / 2), ru)
        for z in (21, 58, 77): turned(B, [(0.55, -0.7), (0.9, 0), (0.55, 0.7)], 9, GU, mt, T(*leg(i, z)))
        j = (i + 1) % 4
        for n, (a, b) in enumerate(zip(L, L[1:])): u, v = (i, j) if (n + i) % 2 else (j, i); rod(B, leg(u, a + 0.4), leg(v, b - 0.4), 0.25, 3, mul(tone((a + b) / 2), 0.9), mt); rod(B, leg(i, b), leg(j, b), 0.28, 3, tone((a + b) / 2), mt)
    zP, w = 40.0, 3 * (1.6 - 1.2 * 40 / H) + 3.0                                                                                       # the rest platform: pierced plates, a kick plate, a bent tube rail
    for q in (-1, 1): rbeam(B, (0, q * w / 2, zP + 0.35), (2 * w, w - 0.12, 0.4), 0.08, GU, ru, "x", 0.05); decal(B, (0, q * w / 2, zP + 0.61), (1, 0, 0), (0, 1, 0), 2 * w - 0.4, w - 0.5, 7, dc, hx("#9AA2A8"))
    for a in range(4): grab(B, lambda: (rbeam(B, (0, w, zP + 0.7), (2 * w, 0.22, 1.1), 0.05, YE, ru, "x", 0.04), strut(B, (0, w - 0.4, zP), (0, 2.6, zP - 4.0), 0.4, 0.4, 0.05, GU, mt)), Rz(a * pi / 2))
    ring(B, [(x, y, zP + 5.2) for x, y in tube(w, w, 0.9, 1)], 0.24, YE, mt, 4); ring(B, [(x, y, zP + 3.0) for x, y in tube(w, w, 0.9, 1)], 0.17, YE, mt, 3)
    for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1), (0, 1), (1, 0), (-1, 0)): rod(B, (x * (w - 0.25 * abs(y)), y * (w - 0.25 * abs(x)), zP + 0.5), (x * (w - 0.25 * abs(y)), y * (w - 0.25 * abs(x)), zP + 5.2), 0.2, 4, YE, mt)
    for s in (-0.9, 0.9): rod(B, (s, -5.6, 1.6), (s, -5.0, zP + 5.0), 0.2, 4, ST, mt)                                                    # the ladder, hoops over its upper half
    for k in range(17): z = 3.4 + k * 2.2; y = -5.6 + 0.6 * z / 45; rod(B, (-0.9, y, z), (0.9, y, z), 0.16, 3, ST, mt)
    for z in (18, 24, 30, 36): y = -5.5 + 0.6 * z / 45; rail(B, [(-0.9, y, z), (-1.3, y - 1.0, z), (0, y - 1.8, z), (1.3, y - 1.0, z), (0.9, y, z)], 0.16, YE, mt, 3)
    rod(B, (0, -7.05, 18), (0, -6.85, 36), 0.11, 4, YE, mt); [rod(B, (s, -5.45, z), (s, leg(0, z).y, z), 0.16, 4, ST, mt) for s in (-0.9, 0.9) for z in (11, 31)]
    D = fr((3.4, -5.4, 66), (0.32, -0.93, 0.24))                                                                                       # the dish: a spun bowl with a rolled rim, ribs behind, its feed on three struts
    turned(B, [(1.2, -2.4), (4.4, -1.6), (7.3, 0.0), (7.4, 0.5), (6.9, 0.3), (4.2, -1.1), (0.001, -1.8)], 34, lambda i, k: hx("#CFC6B4") if k < 2 else ST if k < 4 else hx("#F4EFE2"), mt, D)
    for j in range(6): a = j / 6 * tau; strut(B, D @ Vector(pol(a, 1.2, -2.75)), D @ Vector(pol(a, 6.6, -0.75)), 0.3, 0.5, 0.05, ST, mt)
    for j in range(3): a = j / 3 * tau + 0.5; rod(B, D @ Vector(pol(a, 7.0, 0.3)), D @ Vector((0, 0, 5.2)), 0.15, 3, ST, mt)
    turned(B, [(0.001, 4.0), (0.9, 4.1), (0.55, 6.3)], 11, GU, mt, D); turned(B, [(1.5, -4.0), (1.5, -2.6), (0.9, -2.3)], 11, GU, mt, D); strut(B, D @ Vector((0, 0, -3.6)), (0.6, -1.4, 66), 1.0, 1.0, 0.2, GU, ru); torus(B, (0, 0, 66), 2.1, 0.35, 12, 5, GU, mt)
    rod(B, (0, -9, 80), (0, 9, 80), 0.28, 6, ST, mt, caps=True)                                                                          # the beam antenna: elements of different length in insulators
    for k in range(6): y = -8.4 + k * 3.1; l = 4.2 - k * 0.42; rod(B, (-l, y, 80.35), (l, y, 80.35), 0.15, 3, ST, mt)
    turned(B, [(1.5, H - 0.4), (1.5, H + 0.3), (0.8, H + 0.6), (1.0, H + 1.5), (0.55, H + 2.6), (0.22, H + 14.6)], 11, lambda i, k: GU if k < 2 else WH if k < 4 else ST, mt, ID)
    turned(B, [(0.8, 100.4), (0.8, 100.9), (0.66, 101.8), (0.001, 102.6)], 11, lambda i, k: GU if k < 1 else hx("#F04030"), mt, ID)
    for x, y in ((-34, -30), (34, -26), (0, 38)):                                                                                      # guys: a clamp, insulator eggs, a turnbuckle, an anchor plate with its eye
        a, b = Vector((0, 0, 60)), Vector((x, y, 1.2)); d = (a - b).normalized(); a = a - d * 1.6; rod(B, a, b, 0.18, 3, WIRE, mt)
        for t in (0.25, 0.6): turned(B, [(0.2, -0.7), (0.6, 0), (0.2, 0.7)], 9, WH, mt, fr(a.lerp(b, t), d))
        q = b + d * 5.5; [rod(B, q + d * -1.5 + o, q + d * 1.5 + o, 0.16, 3, YE, mt) for o in (d.orthogonal() * 0.4, d.orthogonal() * -0.4)]; [turned(B, [(0.2, -0.3), (0.6, 0), (0.2, 0.3)], 9, YE, mt, fr(q + d * e, d)) for e in (-1.5, 1.5)]
        rbeam(B, (x, y, 0.35), (2.4, 2.4, 0.7), 0.2, GU, ru, "x", 0.15); torus(B, (x, y, 1.1), 0.55, 0.2, 10, 4, STEEL, mt, axis=(d.y, -d.x, 0))
    G = T(10, 10, 0)                                                                                                                   # the generator on its skid
    def gen():
        OL = hx("#5E7A5A")
        for s in (-1, 1): rbeam(B, (0, s * 3.8, 0.55), (15, 1.1, 1.1), 0.2, GU, ru, "x", 0.4)
        prism(B, [(-7, 1.1), (7, 1.1), (7, 8.4), (6.1, 9.7), (-6.1, 9.7), (-7, 8.4)], -4.4, 4.4, 0.35, OL, ru); prism(B, [(-7.3, 8.9), (-6.4, 10.1), (6.4, 10.1), (7.3, 8.9), (7.0, 8.7), (6.2, 9.72), (-6.2, 9.72), (-7.0, 8.7)][::-1], -4.8, 4.8, 0.1, mul(OL, 0.75), mt)
        grab(B, lambda: slats(B, -2.2, 6.0, 2.4, 7.8, 4.40, 5, mul(OL, 0.8), mt, 0.36), Rz(pi)); panel(B, (4.6, -4.42, 5.6), (1, 0, 0), (0, 0, 1), 3.9, 5.2, 0.4, 0.25, GU, mt, n=1); dial(B, (3.8, -4.7, 7.0), (0, -1, 0), (0, 0, 1), 0.75, mt, dc); dial(B, (5.5, -4.7, 7.0), (0, -1, 0), (0, 0, 1), 0.75, mt, dc)
        for x, c in ((3.6, GREENL), (4.6, AMBER), (5.6, RED)): knob(B, (x, -4.65, 4.6), (0, -1, 0), 0.32, 0.3, c, mt, 8)
        turned(B, [(0.001, -5.6), (1.9, -5.4), (2.6, -4.6), (2.6, 4.6), (1.9, 5.4), (0.001, 5.6)], 18, YE, ru, T(-0.1, 6.2, 3.3) @ Ry(pi / 2)); [turned(B, [(2.6, -0.35), (2.78, 0), (2.6, 0.35)], 18, GU, mt, T(x, 6.2, 3.3) @ Ry(pi / 2)) for x in (-3, 3)]; turned(B, [(0.7, 0), (0.7, 0.6), (0.001, 0.8)], 10, GU, mt, T(1.8, 6.2, 5.8))
        rail(B, [(-4, 2.2, 9.6), (-4, 2.2, 11.4)], 0.5, RUSTC, ru, 8); turned(B, [(0.5, 11.0), (1.25, 11.5), (1.25, 14.0), (0.5, 14.5), (0.45, 16.6)], 12, lambda i, k: RUSTC if k else GU, ru, T(-4, 2.2, 0)); turned(B, [(0.8, 0), (0.75, 0.15), (0.001, 0.25)], 9, GU, mt, T(-4.25, 2.2, 16.95) @ Ry(0.5))
        torus(B, (2, 0, 10.6), 0.9, 0.22, 12, 5, STEEL, mt, axis=(0, 1, 0))
    grab(B, gen, G); swept(B, [(3.2, 8.5, 3.0), (1.6, 8.0, 0.8), (1.4, 5.0, 2.0), (1.8, 2.8, 4.6), (2.2, 2.4, 12), (2.0, 2.0, 24)], 0.32, INK, mt, 5, 2)
    B.finish("lib_salv_mast_ms5", ao=0.14, top=0.22, bounce=0.05)

@model
def lib_rs_tent_ms5():   # x +-22.77, y -32.75 .. 18.40, z -0.45 .. 22.40 (walls x +-13, y +-15, 10 high, ridge 19; the door 9 wide to -Y, the porch to y -26)
    B = Builder(); cl, wd, mt = mats(B, "cloth", "wood", "metal"); K[0] = 0.55; CV, CD, FL, FD, TR = hx("#E6D8B6"), hx("#9C8A66"), hx("#7C8656"), hx("#48583A"), hx("#A8382C"); y0, y1, WH, RH = -15.0, 15.0, 9.0, 18.0; gab = lambda x: WH + (RH - WH) * (1 - abs(x) / 13.0)
    fold = lambda t, v, a=0.35: a * math.sin(t * 1.9) * (1 - v) ** 1.3 + 0.35 * math.sin(pi * v) * math.cos(t * 0.42)
    def dirt(c0, h=3.0): return lambda c, n: mix(hx("#B08A5C"), c0, 0.35 + c.z / h + 0.3 * noise.noise(c * 0.35))                         # sand-stained along the foot
    f0 = set(B.bm.faces)
    for s in (-1, 1): sheet(B, lambda u, v, s=s: (s * (13.0 + fold((u - 0.5) * 30, v)), s * (y0 + 30 * u), WH * v), 8, 3, dirt(CV), cl, CD)
    sheet(B, lambda u, v: (13 - 26 * u, y1 + fold(26 * u, v), gab(13 - 26 * u) * v), 8, 4, dirt(mul(CV, 0.96)), cl, CD)
    for s in (-1, 1): sheet(B, lambda u, v, s=s: ((-13 + 8.5 * u) if s < 0 else (4.5 + 8.5 * u), y0 - fold(8.5 * u + s, v, 0.25), gab((-13 + 8.5 * u) if s < 0 else (4.5 + 8.5 * u)) * v), 3, 4, dirt(CV), cl, CD)
    sheet(B, lambda u, v: (-4.5 + 9 * u, y0 - 0.12 * math.sin(pi * u), 13.0 - 0.5 * math.sin(pi * u) * (1 - v) + (gab(-4.5 + 9 * u) - 13.0) * v), 4, 1, CV, cl, CD)
    run(B, [f for f in since(B, f0) if B.facecol.get(f) != CD], lambda c: dirt(CV)(c, None))
    B.quad([(-12.8, y0 + 0.2, 0.06), (12.8, y0 + 0.2, 0.06), (12.8, y1 - 0.2, 0.06), (-12.8, y1 - 0.2, 0.06)], hx("#7C5E40"), cl)                       # inside: a ground sheet, a rug, a cot, a chest
    sheet(B, lambda u, v: (-3.6 + 7.2 * u, y0 - 0.4 + 15 * v, 0.2 + 0.08 * math.sin(v * 9)), 2, 4, lambda c, n: TR if (int((c.y + 40) / 3.75) % 2) else hx("#D8A84E"), cl)
    sheet(B, lambda u, v: (5.6 + 5.0 * u, -10 + 17 * v, 2.6 + 0.5 * math.sin(pi * u) + (0.8 if v > 0.8 else 0)), 3, 5, lambda c, n: hx("#EDE4CE") if c.y > 3.4 else hx("#4E6E8C"), cl); [rbeam(B, (x, -1.5, 2.4), (0.5, 17.4, 0.5), 0.1, OAKD, wd, "y", 0.05) for x in (5.5, 10.7)]; [rod(B, (x, y, 0), (x, y, 2.4), 0.25, 5, OAKD, wd) for x in (5.6, 10.6) for y in (-9, 6)]
    plank_crate(B, -8.0, -4.0, 0.1, 5.4, 7.0, 4.6, wd, mt, 77, OAKL)
    for s in (-1, 1):                                                                                                                  # the door's two flaps, rolled up and tied
        x = s * 5.3; pipe(B, [(x, y0 - 0.9, 0.5), (x - s * 0.1, y0 - 1.05, 3.4), (x, y0 - 1.0, 8.0), (x - s * 0.4, y0 - 0.9, 12.6)], [1.05, 0.82, 0.95, 0.6], mul(CV, 1.05), cl, 8, 2); [torus(B, (x, y0 - 1.02, z), 0.98, 0.17, 10, 4, TR, cl) for z in (3.4, 9.6)]
        for yc in (-3.0, 6.0):                                                                                                         # side windows: a bound frame, dark mesh, a rolled storm flap on two ties
            xw = s * 13.62; grab(B, lambda: (panel(B, (0, 0, 0), (1, 0, 0), (0, 0, 1), 6.0, 4.4, 0.5, 0.16, mul(CV, 0.78), cl, glass=cl, fw=0.45, gcol=hx("#34382E"), n=1), [rod(B, (a, -0.10, -1.8), (a, -0.10, 1.8), 0.07, 3, CD, cl) for a in (-0.9, 0.9)], rod(B, (-2.6, -0.10, 0), (2.6, -0.10, 0), 0.07, 3, CD, cl),
                turned(B, [(0.001, -3.2), (0.6, -3.15), (0.72, -2.0), (0.62, 0), (0.72, 2.0), (0.6, 3.15), (0.001, 3.2)], 10, mul(CV, 1.05), cl, T(0, -0.5, 2.75) @ Ry(pi / 2)), [torus(B, (a, -0.5, 2.75), 0.74, 0.12, 9, 3, TR, cl, axis=(1, 0, 0)) for a in (-1.9, 1.9)]), T(xw, yc, 5.0) @ Rz(s * pi / 2))
    def fly(s): return lambda u, v: (s * (15.6 * (1 - v)), s * (-17.5 + 35 * u), 8.5 + 11.8 * v - 0.85 * math.sin(pi * v) * (0.8 + 0.3 * math.cos(u * tau * 3)) - 0.45 * (0.5 + 0.5 * math.cos(u * tau * 3 + pi)) * (1 - v) - 0.35 * math.sin(pi * u) * v)
    for s in (-1, 1):                                                                                                                  # the fly: sags between ridge and guys, bleached on top, sand gathered low
        f0 = set(B.bm.faces); F = fly(s); sheet(B, F, 9, 5, FL, cl, FD); run(B, [f for f in since(B, f0) if B.facecol.get(f) != FD], lambda c: mul(mix(mix(FL, hx("#A9AA7C"), (c.z - 13) / 9), hx("#C2A878"), (10.8 - c.z) / 5), 1 + 0.12 * noise.noise(c * 0.3)))
        rail(B, [F(k / 9, 0.0) for k in range(10)], 0.26, TR, cl, 4)
        for k in range(3): u = (0.17, 0.5, 0.83)[k]; a = Vector(F(u, 0.02)); b = Vector((s * 22.4, s * (-17.5 + 35 * u), 0.5)); rope(B, [a, a.lerp(b, 0.5) - Z * 0.35, b], 0.15, cl, sub=1, seg=4); peg(B, s * 22.0, b.y, s * 0.6, OAKD, wd); rbeam(B, tuple(a.lerp(b, 0.72) - Z * 0.2), (0.35, 0.9, 0.35), 0.05, OAKL, wd, "y", 0.03)
        u, v = (0.3, 0.45) if s > 0 else (0.7, 0.55); q = [Vector(F(u + a, v + b)) for a, b in ((-0.05, -0.12), (0.05, -0.11), (0.045, 0.1), (-0.05, 0.12))]; n = (q[1] - q[0]).cross(q[3] - q[0]).normalized(); B.quad([tuple(p + n * 0.22) for p in q], hx("#94603E") if s > 0 else mul(FL, 0.75), cl)          # a sewn patch
    stave(B, (0, -18.4, 20.35), (0, 18.4, 20.35), 0.5, 0.46, OAKD, wd, 5)
    for y in (y0 - 0.9, y1 + 0.95): stave(B, (0, y, -0.4), (0, y, 21.2), 0.62, 0.5, OAK, wd, y); lash(B, (0, y, 20.3), (0, 1, 0.3), 0.75, None, cl, 0.9, 2); turned(B, [(0.5, 21.0), (0.75, 21.3), (0.4, 21.6), (0.6, 21.9), (0.001, 22.4)], 9, BRASS, mt, T(0, y, 0))
    PO = lambda u, v: ((u - 0.5) * (22.0 - 6.0 * v), -26.0 + 8.5 * v, 11.5 + 4.3 * v - 1.0 * math.sin(pi * v) * (0.4 + 0.6 * math.sin(pi * u)) - 0.6 * math.sin(pi * u) * (1 - v)); f0 = set(B.bm.faces); sheet(B, PO, 8, 4, FL, cl, FD); run(B, [f for f in since(B, f0) if B.facecol.get(f) != FD], lambda c: mul(mix(hx("#929A66"), FL, (c.z - 11) / 5), 1 + 0.12 * noise.noise(c * 0.3)))      # the porch
    for k in range(9):
        a, b = Vector(PO(k / 9, 0)), Vector(PO((k + 1) / 9, 0)); w_ = Vector((0, -0.22 * (k % 2), 0)); f = B.bm.faces.new([B.bm.verts.new(p) for p in (a, a.lerp(b, 0.03) - Z * 1.2 + w_, a.lerp(b, 0.5) - Z * 2.1 + w_, a.lerp(b, 0.97) - Z * 1.2 + w_, b)]); paint(B, [f], TR if k % 2 == 0 else hx("#E6D3A0"), cl, 0.06)
        g = B.bm.faces.new([B.bm.verts.new(v.co + Vector((0, 0.1, 0))) for v in reversed(f.verts)]); paint(B, [g], mul(TR, 0.6) if k % 2 == 0 else CD, cl, 0.06)
    for s in (-1, 1):
        x = s * 10.4; stave(B, (x, -26.0, -0.4), (x, -26.0, 12.4), 0.5, 0.42, OAK, wd, s + 9); turned(B, [(0.45, 12.2), (0.65, 12.5), (0.35, 12.8), (0.001, 13.3)], 9, BRASS, mt, T(x, -26.0, 0)); lash(B, (x, -26.0, 10.6), (0, 0, 1), 0.52, None, cl, 0.8, 2); rope(B, [(x, -26.0, 11.9), (s * 13.2, -29.2, 5.6), (s * 15.6, -32.2, 0.8)], 0.15, cl, sub=1, seg=4); peg(B, s * 15.4, -32.2, s * 0.5, OAKD, wd)
    rail(B, [(0, -23, 11.7), (0, -23, 11.0)], 0.09, IRON, mt, 4); turned(B, [(0.35, 11.2), (1.0, 10.6), (1.05, 10.3), (0.72, 10.2), (0.8, 9.4), (0.72, 8.6), (1.0, 8.5), (0.95, 8.0), (0.001, 7.9)][::-1], 12, lambda i, k: hx("#FFD890") if k in (3, 4) else IRON, mt, T(0, -23, 0))
    for y in (-22.0, -19.8):                                                                                                           # a folding stool
        for s in (-1, 1): rod(B, (5.5 + s * 1.7, y + s * 0.12, 0), (5.5 - s * 1.7, y + s * 0.12, 4.2), 0.22, 6, OAK, wd, caps=True)
    sheet(B, lambda u, v: (3.7 + 3.6 * u, -22.4 + 3.0 * v, 4.25 - 0.45 * math.sin(pi * u)), 4, 1, TR, cl, mul(TR, 0.7), 0.1)
    AR = [(-2.2, 0.1), (2.2, 0.1), (2.2, 3.4)] + [(math.cos(a) * 2.2, 3.4 + math.sin(a) * 1.5) for a in (0.5, 1.1, pi / 2, 2.04, 2.64)] + [(-2.2, 3.4)]; TX = (-6.0, -20.8)                       # a strapped travelling trunk with a rounded lid
    grab(B, lambda: (acrossx(B, AR, -3.5, 3.5, 0.18, hx("#8E5C38"), wd, 0.06), [acrossx(B, [(y * 1.05, 3.4 + (z - 3.4) * 1.07 if z > 0.5 else 0.0) for y, z in AR], x - 0.35, x + 0.35, 0.06, hx("#5A3420"), cl) for x in (-2.2, 2.2)], acrossx(B, [(-2.32, 3.15), (2.32, 3.15), (2.32, 3.55), (-2.32, 3.55)], -3.6, 3.6, 0.05, hx("#5A3420"), cl), panel(B, (0, -2.33, 3.2), (1, 0, 0), (0, 0, 1), 1.2, 1.3, 0.3, 0.18, BRASS, mt), handle(B, (3.5, -0.9, 2.2), (3.5, 0.9, 2.2), (0.6, 0, 0), 0.14, IRON, mt, 5)), T(*TX, 0) @ Rz(0.12))
    B.finish("lib_rs_tent_ms5", ao=0.24, top=0.24, bounce=0.06)

# ==== batch 2: the salvage camp's tents, the plate stack, the two steel nests ===========================================
def guy(B, a, b, cl, wd, sag=0.3):
    """a guy rope with its wooden runner and peg, cheap: many stand round a camp"""
    a, b = Vector(a), Vector(b); rail(B, [a, a.lerp(b, 0.5) - Z * sag, b], 0.13, ROPEC, cl, 3); o = b - a; o.z = 0; o.normalize(); rod(B, b - Z * 0.8 - o * 0.35, b + Z * 0.9 + o * 0.35, 0.32, 4, OAKD, wd, caps=True)
def camp_tent(name, L, W, H, ox, mess):
    """a wall tent open at its west gable: sewn canvas widths hanging between the bows, a scalloped eave; mess = the big one with an awning and a table on its -Y side"""
    B = Builder(); cl, wd, mt = mats(B, "cloth", "wood", "metal"); K[0] = 0.5; HW = H * 0.32; X, Y = L / 2, W / 2; CV, CB, CD, RD, PA = hx("#DCC79A"), hx("#BCA070"), hx("#8A7650"), hx("#B05040"), hx("#7C8E66"); nb = 4
    top = lambda y: HW + (H - HW) * (1 - abs(y) / Y) - 0.25; soil = lambda c, k: mix(hx("#A8845A"), c, 0.45 + k + 0.0)
    def roof(s): return lambda u, v: ((X + 0.5) * (2 * u - 1), s * (Y + 1.1) * (1 - v), HW - 0.55 + (H + 0.55 - HW) * v - 0.75 * math.sin(pi * v) * (0.55 + 0.45 * abs(math.sin(u * nb * pi))) - 0.35 * abs(math.sin(u * nb * pi)) * (1 - v))
    for s in (-1, 1):
        R = roof(s); F = (lambda u, v, R=R: R(1 - u, v)) if s > 0 else R
        def tone(c, n): j = int((c.x + 60) / (L / 8)); g = 0.95 + 0.10 * noise.noise(c * 0.23) + 0.05 * (c.z - HW) / (H - HW); return mul(CV if j % 2 else CB, g)
        sheet(B, F, 8, 4, tone, cl); rail(B, [R(k / 8, 0) for k in range(9)], 0.2, CD, cl, 3)
        for k in range(8):                                                                                                             # the scalloped eave
            a, b = Vector(R(k / 8, 0)), Vector(R((k + 1) / 8, 0)); f = B.bm.faces.new([B.bm.verts.new(q) for q in (a, b, b - Z * 0.9, a.lerp(b, 0.5) - Z * 1.35, a - Z * 0.9)][::s]); paint(B, [f], RD if k % 2 else CV, cl)
        sheet(B, lambda u, v, s=s: (s * (X - L * u), s * (Y + 0.35 * math.sin(pi * v) + 0.3 * math.sin(u * 23) * (1 - v)), 0.05 + (HW - 0.1) * v), 8, 2, lambda c, n: soil(CV if c.z > HW * 0.5 else CB, 0.45 if c.z > HW * 0.5 else 0.05), cl)
        for k in range(nb + 1):
            x = -X + L * k / nb
            if not (mess and s < 0): guy(B, (x, s * (Y + 1.0), HW - 0.6), (x, s * (Y + 9), 0.6), cl, wd)
            if k in (0, nb): rod(B, (x, s * (Y - 0.1), -0.2), (x, s * (Y - 0.1), HW), 0.42, 5, OAKD, wd)
        u, v = (0.36, 0.42) if s < 0 else (0.62, 0.5); q = [Vector(F(u + a, v + b)) for a, b in ((-0.07, -0.13), (0.06, -0.12), (0.055, 0.12), (-0.06, 0.13))]; n = (q[1] - q[0]).cross(q[3] - q[0]).normalized(); n = n if n.z > 0 else -n; B.quad([tuple(e + n * 0.3) for e in q], PA if s < 0 else hx("#A06A48"), cl)
    sheet(B, lambda u, v: (X, Y - W * u if False else -Y + W * u, max(0.05, top(-Y + W * u) * v)), 6, 3, lambda c, n: soil(CB, 0.05 + min(0.5, c.z / 10)), cl)      # the back gable; the front one with its door
    dw, dh = W * 0.17, H * 0.70
    for s in (-1, 1): sheet(B, lambda u0, v, s=s: (lambda u: (-X - 0.25 * math.sin(pi * u) * (1 - v), s * (Y + (dw - Y) * u), 0.05 + top(Y + (dw - Y) * u) * v))(u0 if s > 0 else 1 - u0), 2, 3, lambda c, n: soil(CB, 0.05 + min(0.5, c.z / 10)), cl)
    sheet(B, lambda u, v: (-X, dw * (1 - 2 * u), dh + (top(dw * (1 - 2 * u)) - dh) * v), 2, 1, CB, cl)
    for s in (-1, 1):                                                                                                                  # both door flaps rolled back and tied
        y = s * (dw + 0.7); pipe(B, [(-X - 0.8, y, 0.3), (-X - 0.95, y, dh * 0.3), (-X - 0.7, y - s * 0.3, dh)], [1.0, 0.75, 0.55], mul(CV, 0.98), cl, 6, 2, (False, False)); torus(B, (-X - 0.92, y, dh * 0.32), 0.86, 0.16, 12, 3, RD, cl)
    B.quad([(-X, -Y + 0.2, 0.07), (X, -Y + 0.2, 0.07), (X, Y - 0.2, 0.07), (-X, Y - 0.2, 0.07)], hx("#6E563C"), cl)                              # inside: a rug, a camp bed, a box with a lamp
    B.quad([(-X + 1, -dw, 0.14), (X - 6, -dw, 0.14), (X - 6, dw, 0.14), (-X + 1, dw, 0.14)], hx("#8E4438"), cl); B.quad([(-X + 2, -dw + 0.8, 0.2), (X - 7, -dw + 0.8, 0.2), (X - 7, dw - 0.8, 0.2), (-X + 2, dw - 0.8, 0.2)], hx("#C08A4A"), cl)
    stack(B, [(7.2, 2.3, 0.6, 1.4), (7.5, 2.6, 0.8, 2.0), (7.2, 2.3, 0.8, 2.7)], hx("#5A7288"), cl, 1, off=(1, Y - 4)); rbeam(B, (1, Y - 4, 1.1), (15, 4.6, 0.5), 0.1, OAKD, wd, "x", 0.05); stack(B, [(1.6, 1.9, 0.6, 2.6), (1.5, 1.8, 0.7, 3.4)], hx("#EDE4CE"), cl, 1, off=(-4.6, Y - 4))
    rbeam(B, (1.5, -Y + 4, 1.6), (4.4, 3.4, 3.2), 0.25, OAKL, wd, "x", 0.15); turned(B, [(0.8, 3.2), (0.8, 3.6), (0.55, 3.8), (0.6, 4.9), (0.7, 5.1), (0.001, 5.7)], 11, lambda i, k: hx("#FFDF98") if k == 2 else IRON, mt, T(1.5, -Y + 4, 0))
    stave(B, (-X - 1.6, 0, H + 0.45), (X + 1.6, 0, H + 0.45), 0.5, 0.46, OAKD, wd, 5, 6)
    for e in (-1, 1):
        x = e * (X + 0.45); stave(B, (x, 0, -0.4), (x, 0, H + 2.6), 0.62, 0.5, OAK, wd, 9 + e, 6); lash(B, (x, 0, H + 0.45), (1, 0, 0.3), 0.78, None, cl, 0.9, 1)
        for t in (-1, 1): guy(B, (x, 0, H + 1.4), (e * (X + 10), t * (Y + 4), 0.6), cl, wd, 0.5)
    turned(B, [(0.001, -3.5), (1.15, -3.4), (1.25, -2.0), (1.12, 0), (1.25, 2.0), (1.15, 3.4), (0.001, 3.5)], 14, PA, cl, T(-X - 4, W * 0.3 + 3.5, 1.15) @ Rx(pi / 2)) if not mess else None; [torus(B, (-X - 4, W * 0.3 + 3.5 + q, 1.15), 1.22, 0.15, 14, 3, hx("#5A3A26"), cl, axis=(0, 1, 0)) for q in (-1.9, 1.9)] if not mess else None
    if mess:
        y0, y1, zh, zl, ax = -Y, -Y - 15, H * 0.80, H * 0.66, L * 0.42
        A = lambda u, v: (-ax + 2 * ax * u, y1 + (y0 + 5.2 - y1) * v if False else y1 + (y0 + (zh - HW) / (H - HW) * Y - y1) * v, zl + (zh + 0.5 - zl) * v - 0.9 * abs(math.sin(u * 3 * pi)) * (1 - v) - 0.8 * math.sin(pi * v))
        sheet(B, A, 9, 3, lambda c, n: mul(CV if int((c.x + ax) / (2 * ax / 9)) % 2 == 0 else RD, 0.96 + 0.1 * noise.noise(c * 0.25)), cl)
        for k in range(9): a, b = Vector(A(k / 9, 0)), Vector(A((k + 1) / 9, 0)); f = B.bm.faces.new([B.bm.verts.new(q) for q in (a, a - Z * 1.0, a.lerp(b, 0.5) - Z * 1.8, b - Z * 1.0, b)]); paint(B, [f], CV if k % 2 == 0 else RD, cl)
        for s in (-1, 1): x = s * ax; stave(B, (x, y1, -0.3), (x, y1, zl + 0.9), 0.55, 0.46, OAK, wd, 20 + s, 6); lash(B, (x, y1, zl - 0.6), (0, 0, 1), 0.6, None, cl, 0.8, 1); guy(B, (x, y1, zl), (x * 1.15, y1 - 8, 0.6), cl, wd, 0.4)
        ty = -Y - 8                                                                                                                    # the trestle table laid for a meal, benches, a lantern overhead
        for k in range(3): rbeam(B, (0, ty - 2.4 + 2.4 * k, 5.6), (18, 2.25, 0.75), 0.15, (OAKL, OAK, mul(OAKL, 0.92))[k], wd, "x", 0.12)
        for x in (-7, 7):
            for s in (-1, 1): strut(B, (x + 0.35 * s, ty - 3.0 * s, 0), (x + 0.35 * s, ty + 2.2 * s, 5.2), 0.7, 0.6, 0.1, OAKD, wd)
        rbeam(B, (0, ty, 2.7), (14.6, 0.6, 0.6), 0.1, OAKD, wd, "x", 0.05); sheet(B, lambda u, v: (-6 + 8 * u, ty - 4.0 + 8.0 * v, 6.05 - (2.0 if v in (0, 1) else 0)), 2, 3, lambda c, n: RD if abs(c.x + 2) < 1 or True and n.z < 0.5 else hx("#E8DCC0"), cl)
        for x, y in ((-6.4, -1.8), (-3.5, 1.2), (4, -1.4), (6.6, 1.6)): turned(B, [(0.5, 0), (0.62, 0.1), (0.62, 1.2), (0.48, 1.2), (0.45, 0.3), (0.001, 0.3)], 11, hx("#E4DCCB") if x < 0 else hx("#5E88A0"), mt, T(x, ty + y, 6.08))
        turned(B, [(1.3, 0), (1.5, 0.3), (1.5, 1.5), (1.2, 1.7), (0.4, 1.9), (0.35, 2.2), (0.001, 2.3)], 14, IRON, mt, T(2, ty + 0.6, 6.0)); swept(B, [(0.6, ty + 0.6, 7.4), (2, ty + 0.6, 9.4), (3.4, ty + 0.6, 7.4)], 0.13, STEEL, mt, 4, 2); turned(B, [(1.2, 0), (1.5, 0.35), (0.001, 0.2)], 12, hx("#D8A860"), mt, T(-1.2, ty - 1.2, 6.1))
        for s in (-1, 1):
            rbeam(B, (0, ty + s * 6.4, 3.2), (16, 2.0, 0.65), 0.15, OAK, wd, "x", 0.12)
            for x in (-6.5, 6.5): strut(B, (x, ty + s * 6.4 - 0.8, 0), (x, ty + s * 6.4 - 0.3, 3.0), 0.55, 0.55, 0.1, OAKD, wd); strut(B, (x, ty + s * 6.4 + 0.8, 0), (x, ty + s * 6.4 + 0.3, 3.0), 0.55, 0.55, 0.1, OAKD, wd)
        z = A(0.5, 0.5)[2]; y = A(0.5, 0.5)[1]; rail(B, [(0, y, z), (0, y, z - 2.2)], 0.09, IRON, mt, 3); turned(B, [(0.001, z - 5.6), (0.95, z - 5.5), (1.0, z - 5.0), (0.7, z - 4.8), (0.75, z - 3.4), (1.05, z - 3.2), (0.35, z - 2.3), (0.001, z - 2.2)], 11, lambda i, k: hx("#FFD890") if k == 3 else IRON, mt, T(0, y, 0))
    B.finish(name, ao=0.24, top=0.24, bounce=0.06)
@model
def lib_salv_tent_ms5(): camp_tent("lib_salv_tent_ms5", 34, 26, 20, 0, False)      # x +-27.35, y +-22.34, z -0.57 .. 22.60 (walls x +-17, y +-13; the door on -X; also set along roads: kept light)
@model
def lib_salv_tentb_ms5(): camp_tent("lib_salv_tentb_ms5", 48, 32, 25, 0, True)     # x +-34.35, y -39.35 .. 25.34, z -0.57 .. 27.60 (walls x +-24, y +-16; the awning and the table on -Y)

@model
def lib_salv_stack_ms5():   # x -15.46 .. 15.30, y -10.50 .. 10.02, z 0 .. 14.40 (seven hull plates on a pallet, strapped; also along roads: kept light)
    B = Builder(); wd, ru, mt, dc = mats(B, "wood", "rusty", "metal", "decal"); K[0] = 0.55; rnd = random.Random(SEED5 + 8); YE = hx("#D9A52E")
    for k, y in enumerate((-7.4, 0, 7.4)): rbeam(B, (0, y, 0.85), (29.6, 2.3, 1.7), 0.25, mul(OAKD, 0.95 + 0.08 * k), wd, "x", 0.25)
    for k in range(7): rbeam(B, (-13 + k * 4.33, rnd.uniform(-0.2, 0.2), 2.0), (3.1, 19.0 - rnd.uniform(0, 0.6), 0.62), 0.12, mul((OAKL, OAK, PINE)[k % 3], rnd.uniform(0.85, 1.0)), wd, "y", 0.12)
    for k in range(7):                                                                                                                 # bent hull plates: painted skin, a raw steel rim, each a little out of line
        z0 = 2.55 + k * 1.53; dx, dy, a = rnd.uniform(-0.8, 0.8), rnd.uniform(-0.6, 0.6), rnd.uniform(-0.035, 0.035); Lp, Wp = 28.6 - k * 0.5, 17.4 - k * 0.3; c0 = (hx("#E9E4D6"), hx("#C9C2B2"), hx("#8FA0A8"), hx("#EDE8DC"), hx("#B9674A"), hx("#D8D2C2"), hx("#ECE6D8"))[k]; th = 0.62
        rows = [[(x, y, z) for y, z in ((-Wp / 2, 0.12), (-Wp / 2 + 0.25, 0), (Wp / 2 - 0.25, 0), (Wp / 2, 0.12), (Wp / 2, th - 0.12), (Wp / 2 - 0.25, th), (-Wp / 2 + 0.25, th), (-Wp / 2, th - 0.12))] for x in [-Lp / 2 + Lp * j / 6 for j in range(7)]]; rows = [[(x, y, z + 1.7 * math.cos(x / Lp * pi)) for x, y, z in r] for r in rows]
        grab(B, lambda: loft(B, rows, lambda c, n: c0 if n.z > 0.6 else mul(c0, 0.7) if n.z < -0.6 else hx("#C79A4A") if abs(n.y) > 0.8 and k != 4 else hx("#6C747A"), ru, s=0.05, sharp=0.7), T(dx, dy, z0) @ Rz(a))
        if k < 6: [rbeam(B, (x, 0, z0 + th + 0.45 + 1.7 * math.cos(x / 29 * pi)), (1.0, Wp - 1.0, 0.86), 0.1, OAKD, wd, "y", 0.05) for x in (-10.8, 0.0, 10.8)]                       # dunnage between them
    z0 = 2.55 + 6 * 1.53 + 0.62
    for j in range(2):                                                                                                                 # rivet rows on the top plate, a panel seam, chalk marks
        for i in range(8): x = -11.4 + i * 3.26; stud(B, (x, (-7.4, 7.4)[j], z0 + 1.7 * math.cos(x / 25.6 * pi) - 0.02), (0, 0, 1), 0.27, hx("#8E9498"), mt)
    for q in (-8.0, 8.0):                                                                                                              # webbing straps with their ratchets
        zt = z0 + 1.7 * math.cos(q / 25.6 * pi) + 0.05; P = [(-9.55, 1.9), (-9.6, zt - 1.6), (-8.7, zt + 0.12), (0, zt + 0.2), (8.7, zt + 0.12), (9.55, zt - 1.6), (9.5, 1.9)]
        for (ya, za), (yb, zb) in zip(P, P[1:]): d = Vector((0, yb - ya, zb - za)).normalized(); n = Vector((0, -d.z, d.y)); f = B.bm.faces.new([B.bm.verts.new(Vector((q + e, y, z)) + n * 0.12) for e, y, z in ((-1.0, ya, za), (1.0, ya, za), (1.0, yb, zb), (-1.0, yb, zb))]); paint(B, [f], hx("#D07A2C"), mt)
        rbeam(B, (q, -9.95, 6.6), (2.7, 0.7, 2.0), 0.2, STEEL, mt, "x", 0.12); rod(B, (q - 1.7, -10.1, 7.1), (q + 1.7, -10.1, 7.1), 0.38, 7, IRON, mt, caps=True); rbeam(B, (q, -10.25, 8.5), (1.5, 0.35, 2.4), 0.1, YE, mt, "z", 0.05)
    for x in (-14.75, 14.75):
        for y in (-9.0, 9.0): rbeam(B, (x, y, 8.0), (1.15, 1.6, 12.0), 0.2, YE, ru, "z", 0.2); rbeam(B, (x, y, 2.9), (1.4, 2.0, 0.9), 0.1, IRON, mt, "z", 0.05)            # corner stakes in their pockets
    grab(B, lambda: (rbeam(B, (0, 0, 0), (4.8, 0.3, 3.4), 0.1, OAKL, wd, "x", 0.06), decal(B, (0, -0.17, 0), (1, 0, 0), (0, 0, 1), 3.9, 2.6, 4, dc)), T(0.2, -9.7, 7.2) @ Ry(0.07) @ Rx(0.08)); [rail(B, [(0.2 + s * 1.6, -9.85, 8.7), (0.4, -9.6, 10.6)], 0.09, ROPEC, mt, 3) for s in (-1, 1)]
    B.finish("lib_salv_stack_ms5", ao=0.20, top=0.24, bounce=0.06)

def tornplate(B, w, h, seed, col, ru, mt, th=0.7, bow=1.6, rivets=True):
    """a piece of hull skin torn off along its top: bent, its rim burnt, a rib on its back; stands on z 0, outer face to +Y"""
    r = random.Random(seed); nu, nv = 5, 3; jag = [r.uniform(0.62, 1.0) for _ in range(nu + 1)]; jag[r.randint(1, 4)] *= 0.72; cu = r.uniform(-1.2, 1.6)
    P = lambda i, j, b: Vector(((i / nu - 0.5) * w * (1 - 0.10 * (j / nv)) + (0.35 * math.sin(seed + j * 2.1) if i in (0, nu) else 0), bow * math.cos((i / nu - 0.5) * pi) + cu * (j / nv) ** 2 - (th if b else 0), h * jag[i] * j / nv + 0.0))
    V = [[[B.bm.verts.new(P(i, j, b)) for j in range(nv + 1)] for i in range(nu + 1)] for b in (0, 1)]; A, C = V
    fs = [B.bm.faces.new([A[i + 1][j], A[i][j], A[i][j + 1], A[i + 1][j + 1]]) for i in range(nu) for j in range(nv)] + [B.bm.faces.new([C[i][j], C[i + 1][j], C[i + 1][j + 1], C[i][j + 1]]) for i in range(nu) for j in range(nv)]
    rim = [B.bm.faces.new([A[i + 1][nv], A[i][nv], C[i][nv], C[i + 1][nv]]) for i in range(nu)] + [B.bm.faces.new([A[0][j], C[0][j], C[0][j + 1], A[0][j + 1]]) for j in range(nv)] + [B.bm.faces.new([C[nu][j], A[nu][j], A[nu][j + 1], C[nu][j + 1]]) for j in range(nv)]
    top = h * 0.95; paint(B, fs, lambda c, n: mix(col, hx("#5C4038"), max(0, (c.z / top - 0.62) * 1.5) + 0.25 * noise.noise(c * 0.35 + Vector((seed, 0, 0)))), ru, 0.05, 0.9); paint(B, rim, hx("#B9BEC2"), mt)
    if rivets: [stud(B, (P(i, 0, 0) + P(i + 1, 0, 0) + P(i, 1, 0) + P(i + 1, 1, 0)) / 4 + Vector((0, 0.02, 0)), (0, 1, 0), 0.36, STEEL, mt, 4) for i in range(nu)]
HULLS = (hx("#E2DCCC"), hx("#C8C2B4"), hx("#8C979E"), hx("#A85C3E"), hx("#6E8088"), hx("#D6CFBE"))
def plume(B, p, a, L, col, mt, lean=0.35):
    """a steel feather of the bird, stuck in upright: a vane either side of its shaft"""
    p = Vector(p); o = Vector((math.cos(a), math.sin(a), 0)); s = Vector((-o.y, o.x, 0)); Q = [p + Z * L * t + o * lean * L * t * t for t in (0, 0.3, 0.65, 1.0)]; Wd = (0.15, 1.0, 1.15, 0.05)
    for e in (-1, 1):
        for i in range(3): f = B.bm.faces.new([B.bm.verts.new(q) for q in (Q[i], Q[i] + s * e * Wd[i] - o * 0.25 * Wd[i], Q[i + 1] + s * e * Wd[i + 1] - o * 0.25 * Wd[i + 1], Q[i + 1])]); paint(B, [f], mul(col, 1.0 if e > 0 else 0.8), mt)
    rail(B, Q, 0.13, STEEL, mt, 3)
@model
def lib_salv_nest_ms5():   # x -31.30 .. 30.39, y -30.55 .. 31.26, z -3.00 .. 16.21 (the SKARMORY nest: a ring of torn plates round a bowl, the bird stands in the middle at about z 3)
    B = Builder(); cl, ru, mt = mats(B, "cloth", "rusty", "metal"); K[0] = 0.55; rnd = random.Random(SEED5 + 11); SA = hx("#D9BC88")
    rows = []; N = 18                                                                                                                  # sand heaped up round a hollow
    for r, z in ((30.0, -3.0), (28.5, -0.6), (25.5, 1.6), (21.5, 2.9), (17.5, 2.6), (13.0, 1.0), (7.0, 0.5)): rows.append([B.bm.verts.new((math.cos(i / N * tau) * r * (1 + 0.05 * noise.noise(Vector((math.cos(i / N * tau) * 2, math.sin(i / N * tau) * 2, r * 0.1)))), math.sin(i / N * tau) * r, z + (0.6 * noise.noise(Vector((i * 0.9, r * 0.2, 3))) if z > 0 else 0))) for i in range(N)])
    c = B.bm.verts.new((0, 0, 0.6)); fs = [B.bm.faces.new([a[i], a[(i + 1) % N], b[(i + 1) % N], b[i]]) for a, b in zip(rows, rows[1:]) for i in range(N)] + [B.bm.faces.new([rows[-1][i], rows[-1][(i + 1) % N], c]) for i in range(N)]; paint(B, fs, SA, cl, 0.05, 2.0); run(B, fs, lambda c: mix(hx("#7E766C"), mul(SA, 1 + 0.1 * noise.noise(c * 0.2)), (math.hypot(c.x, c.y) - 13) / 9))
    for k in range(15):                                                                                                                # plates in two overlapping rows, leaning in over the rim
        a = (k + rnd.uniform(-0.15, 0.15)) / 15 * tau; r = 28.4 - 1.8 * (k % 2); h, w = (17.5, 11.5, 15.0, 19.0, 12.5, 16.0, 10.5)[k % 7], (11.0, 14.5, 8.5, 12.5, 9.5)[k % 5]; lean = rnd.uniform(0.18, 0.34)
        grab(B, lambda: tornplate(B, w, h, k * 3.7 + 1, (HULLS[0], HULLS[3], hx('#5C666E'), HULLS[1], HULLS[4], hx('#C29446'), HULLS[2], hx('#9A4A34'))[k % 8], ru, mt, rivets=True), T(math.cos(a) * r, math.sin(a) * r, -1.2) @ Rz(a - pi / 2 + rnd.uniform(-0.12, 0.12)) @ Rx(lean) @ Ry(rnd.uniform(-0.12, 0.12)))
    for k in range(12):                                                                                                                # bent bars, pipe and cable woven through
        a = k / 12 * tau + rnd.uniform(-0.2, 0.2); r = rnd.uniform(21.5, 24.5); sp = rnd.uniform(0.7, 1.1); z = rnd.uniform(3, 7.5); c0, q = ((hx("#8D979E"), 0.55), (RUSTC, 0.5), (hx("#33363A"), 0.42))[k % 3]
        swept(B, [(math.cos(a + sp * t) * (r + 3.0 * math.sin(t * 5 + k)), math.sin(a + sp * t) * (r + 3.0 * math.sin(t * 5 + k)), z + 2.4 * math.sin(t * 4 + k * 1.3) - (2.5 if t in (0, 1) else 0)) for t in (0, 0.33, 0.66, 1)], q, c0, mt, 5, 2)
    foliage(B, (0, 0, 1.6), (13.5, 13.5, 1.6), 40, cl, rnd, 0.22, 0.0, 0.1, (hx("#B4AEA8"), hx("#D6D0C8"), hx("#8E8A8A")))                               # down and shreds in the hollow
    for k, (a, r) in enumerate(((0.7, 19), (2.5, 21), (4.3, 18), (5.4, 21))): plume(B, pol(a, r, 1.5), a, 9.5 + k, hx("#C2CCD4") if k % 2 else hx("#B4483C"), mt)
    B.finish("lib_salv_nest_ms5", ao=0.22, top=0.24, bounce=0.06)

@model
def lib_salv_nestb_ms5():   # x -24.16 .. 23.37, y -25.58 .. 24.54, z 0 .. 11.25 (the young pair's nest: strips, bars and scraps woven round a bowl, two steel-grey eggs)
    B = Builder(); cl, ru, mt = mats(B, "cloth", "rusty", "metal"); K[0] = 0.6; rnd = random.Random(SEED5 + 23); CO = (hx("#DCD6C6"), hx("#8C979E"), hx("#A85C3E"), hx("#5E666C"), hx("#C79A4A"), hx("#B8C0C4"))
    N = 16; rows = [[B.bm.verts.new((math.cos(i / N * tau) * r, math.sin(i / N * tau) * r, z + (0.5 * noise.noise(Vector((i * 0.8, r, 1))) if z > 0.3 else 0))) for i in range(N)] for r, z in ((19.0, 0.02), (19.5, 2.2), (17.0, 4.6), (12.5, 2.6), (6.0, 1.5))]; c = B.bm.verts.new((0, 0, 1.4))
    fs = [B.bm.faces.new([a[i], a[(i + 1) % N], b[(i + 1) % N], b[i]]) for a, b in zip(rows, rows[1:]) for i in range(N)] + [B.bm.faces.new([rows[-1][i], rows[-1][(i + 1) % N], c]) for i in range(N)]; paint(B, fs, hx("#6E665C"), cl, 0.05, 2.0); run(B, fs, lambda c: mix(hx("#9A9088"), hx("#5E564E"), math.hypot(c.x, c.y) / 16))
    for k in range(32):                                                                                                                # bent strips of hull trim laid round in courses, in and out of each other
        a = k * 2.39996; t = k / 31; R = 21.2 - 2.0 * abs(t - 0.4) + rnd.uniform(-1.0, 1.0); z = 1.9 + 7.4 * t; sp = rnd.uniform(0.5, 0.85); w = rnd.uniform(0.7, 1.5); th = 0.22; c0 = mul(CO[k % 6], rnd.uniform(0.9, 1.05)); rw = []
        out = rnd.uniform(1.2, 3.6)
        for j in range(5):
            u = j / 4; b = a + sp * (u - 0.5); r = R + 1.1 * math.sin(u * tau + k) + (out * ((u - 0.75) / 0.25) if u > 0.75 else 0); d = Vector((math.cos(b), math.sin(b), 0)); p = d * r + Z * (z + 0.9 * math.sin(u * tau * 0.8 + k * 1.7)); rw.append([p + d * th - Z * w, p + d * th + Z * w, p - d * th + Z * w, p - d * th - Z * w])
        loft(B, rw, lambda c, n: c0 if abs(n.z) < 0.7 else mul(c0, 0.75), ru, s=0.06, sharp=0.7)
    for k in range(9): a = k * 0.72 + 0.3; grab(B, lambda: tornplate(B, rnd.uniform(5, 7.5), rnd.uniform(5.5, 8), k + 40, CO[(k * 2 + 1) % 6], ru, mt, 0.45, 0.7, False), T(math.cos(a) * 20.6, math.sin(a) * 20.6, 2.4) @ Rz(a - pi / 2) @ Rx(rnd.uniform(-0.35, 0.05)) @ Ry(rnd.uniform(-0.3, 0.3)))
    for k in range(9): a = k * 0.7; sp = rnd.uniform(0.8, 1.3); z = rnd.uniform(4, 8); swept(B, [(math.cos(a + sp * t) * (19.6 + 2.8 * math.sin(t * 6 + k)), math.sin(a + sp * t) * (19.6 + 2.8 * math.sin(t * 6 + k)), z + 1.6 * math.sin(t * 5 + k)) for t in (0, 0.33, 0.66, 1)], 0.38, (hx("#2E3134"), RUSTC, hx("#9AA4AA"))[k % 3], mt, 4, 2)
    foliage(B, (0, 0, 2.4), (11, 11, 1.3), 30, cl, rnd, 0.24, 0.0, 0.1, (hx("#B4AEA8"), hx("#D6D0C8"), hx("#8E8A8A")))
    for x, y, t in ((-3, 1, 0.25), (2.8, -1.6, -0.3)): turned(B, [(0.001, -3.1), (1.5, -2.6), (2.45, -1.0), (2.5, 0.4), (1.9, 2.1), (1.0, 3.1), (0.001, 3.5)], 20, lambda i, k: mul(hx("#B2BAC6"), 0.86 + 0.05 * k), mt, T(x, y, 4.4) @ Rx(t) @ Ry(t))
    plume(B, pol(2.0, 15, 3), 2.0, 7.0, hx("#B4483C"), mt); plume(B, pol(5.0, 15.5, 3), 5.0, 6.5, hx("#C2CCD4"), mt)
    B.finish("lib_salv_nestb_ms5", ao=0.24, top=0.24, bounce=0.06)

# ==== batch 3: small things that stand often: cactus, ranch fence, washing, the RING's banner, lanterns, dead and living crystal =
def ribbed(B, pts, rad, n, mi, ridge, vale, dome=2, seed=0):
    """a cactus limb: a pleated column swept along pts, its ribs pale at the crest and dark in the folds, a round top"""
    P = [Vector(p) for p in pts]; R = list(rad); d = (P[-1] - P[-2]).normalized(); r = R[-1]
    for q, h in ((0.80, 0.55), (0.40, 0.92)): P.append(Vector(pts[-1]) + d * r * h); R.append(r * q)
    rows = []; up = None; col = {}
    for i, (p, r) in enumerate(zip(P, R)):
        t = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
        if up is None: up = t.orthogonal().normalized()
        up = (up - t * up.dot(t)).normalized(); w = t.cross(up); rows.append([])
        for k in range(2 * n):
            q = r * (1.0 if k % 2 == 0 else 0.76); v = p + (up * math.cos(k / n * pi) + w * math.sin(k / n * pi)) * q; rows[-1].append(v); col[(round(v.x, 3), round(v.y, 3), round(v.z, 3))] = mix(vale, ridge, 1.0 if k % 2 == 0 else 0.0)
    f0 = set(B.bm.faces); loft(B, rows, ridge, mi, s=0.08, sharp=1.6); run(B, since(B, f0), lambda c: mul(col.get((round(c.x, 3), round(c.y, 3), round(c.z, 3)), ridge), 0.92 + 0.16 * noise.noise(c * 0.3 + Vector((seed, 0, 0)))))
    return rows
def spines(B, rows, mi, rnd, step=1, L=0.55):
    """a pair of pale thorns at the crest of the ribs"""
    for i in range(1, len(rows) - 1):
        c = sum(rows[i], Vector()) / len(rows[i])
        for k in range(0, len(rows[i]), 2):
            if (k // 2 + i) % step: continue
            for p in (rows[i][k], rows[i][k].lerp(rows[i - 1][k], 0.5)):
                o = (p - c); o = (o - Z * o.z * 0.6).normalized(); u = Vector((-o.y, o.x, 0)) * 0.07
                for e in (0.55, -0.35): f = B.bm.faces.new([B.bm.verts.new(q) for q in (p - o * 0.1 - u, p - o * 0.1 + u, p + o * L + Z * e * L + u * e * 6)]); paint(B, [f], hx("#EFE6C8"), mi)
@model
def lib_cactus_saguaro_ms5():   # x +-9.30, y +-3.23, z 0 .. 35.27 (along the roads in numbers: kept light)
    B = Builder(); st, cl = mats(B, "stone", "cloth"); rnd = random.Random(SEED5 + 41); GR, GV = hx("#7FA85A"), hx("#35602F")
    a = ribbed(B, [(0, 0, -0.1), (0.05, 0, 3.5), (0.15, 0.05, 12), (0.0, 0, 21), (-0.1, 0, 29), (-0.05, 0, 32.6)], [2.35, 2.75, 3.0, 3.15, 2.9, 2.45], 8, st, GR, GV, seed=1); spines(B, a, cl, rnd, 3)
    for s, z, h, r, x in ((1, 11.0, 21.0, 1.62, 7.45), (-1, 16.5, 24.6, 1.45, 7.6)):
        q = ribbed(B, [(s * 1.8, 0, z + 0.4), (s * 4.6, 0, z), (s * (x - 0.6), 0, z + 1.1), (s * x, 0.05, z + 4.0), (s * (x + 0.1), 0, h - 1.5)], [r * 0.82, r * 0.98, r, r * 1.05, r * 0.92], 6, st, GR, GV, seed=3 + s); spines(B, q, cl, rnd, 2, 0.45)
        bloom(B, (s * (x + 0.1), 0, h + 0.2 - 0.25), (s * 0.2, -0.2, 1), 1.0, hx("#F4EDE0"), cl)
    for k in range(4): d = pol(k * 1.6 + 0.4, 1.0, 0); bloom(B, (d[0] * 1.3 - 0.05, d[1] * 1.3, 34.45), (d[0] * 0.6, d[1] * 0.6, 1), 1.05, hx("#F4EDE0") if k % 2 else hx("#E8708A"), cl)
    for k in range(3): e = pol(k * 2.3 - 0.5, 2.9 + 0.5 * (k % 2), 0); rock(B, (e[0] * 1.1, e[1] * 0.8, 0.2), (0.75, 0.6, 0.5), hx("#B4946C"), st, k + 3, 1)
    B.finish("lib_cactus_saguaro_ms5", ao=0.16, top=0.22, bounce=0.06)

@model
def lib_or1_fence_posts_ms5():   # x -49.14 .. 49.20, y -10.95 .. 2.95, z -1.57 .. 15.71 (posts every 19.2, the fifth one down in the sand; roads: kept light)
    B = Builder(); wd, mt, cl = mats(B, "wood", "metal", "cloth"); W = hx("#B9A084"); WI = hx("#7C6A5C"); tops = []
    for k, (h, lx, ly) in enumerate(((15.0, 0.4, 0.5), (14.0, -0.9, -0.4), (15.4, 0.7, 0.3), (13.9, 1.0, -0.6), (0, 0, 0), (15.2, 0.9, 0.5))):
        x = -48 + k * 19.2 + (0.3 if k == 0 else -0.3 if k == 5 else 0)
        if k == 4:
            stave(B, (x - 2.0, 2.4, 0.7), (x + 2.3, -10.7, 1.4), 1.1, 0.9, mul(W, 0.9), wd, 7, 6, W); drift(B, x + 0.8, -2.0, 3.6, 2.6, 1.5, hx("#D2B384"), cl, 3, 8, 2); tops.append(None); swept(B, [(x + 1.9, -9.0, 2.3), (x + 4.5, -8.0, 1.0), (x + 3.6, -5.2, 0.5), (x + 5.6, -3.4, 0.4)], 0.13, WI, mt, 3, 2); continue
        a, b = Vector((x, 0, -1.5)), Vector((x + lx, ly, h)); stave(B, a, b, 1.15, 0.92, mul(W, 0.92 + 0.05 * (k % 3)), wd, k * 1.7, 6, W); tops.append((a, b))
        strut(B, b + Vector((-0.5, 0.2, -1.6)), b + Vector((-0.35, 0.1, 0.55 if h < 15.2 else 0.3)), 0.9, 0.7, 0.1, W, wd, 0.07, 0.05); drift(B, x, 0.2, 2.3, 1.9, 0.75, hx("#D2B384"), cl, k, 6, 1)
        for t in (0.90,):
            p = a.lerp(b, t); turned(B, [(1.22, -0.28), (1.34, 0), (1.22, 0.28)], 6, WI, mt, fr(p, b - a))
    for t in (0.60, 0.90):
        for k in range(3):
            p, q = [e[0].lerp(e[1], t) - Vector((0, 1.05, 0)) for e in tops[k:k + 2]]; P = [p.lerp(q, u) - Z * (1.7 * math.sin(pi * u) * (1.25 if t < 0.8 else 1)) for u in (0, 0.33, 0.67, 1)]; rail(B, P, 0.13, WI, mt, 3)
            for u in range(1, 3): f = B.bm.faces.new([B.bm.verts.new(P[u] + Vector(e)) for e in ((-0.12, 0, -0.5), (0.35, -0.1, 0.45), (-0.4, 0.12, 0.3))]); paint(B, [f], WI, mt)      # barbs
    for z, l in ((9.6, 3.2), (13.8, 4.4)): swept(B, [(29.7 + 18.0 - 0.4, -1.0, z), (46.0, -1.6, z - 1.5), (45.2, -1.9, z - l), (44.0, -1.4, z - l - 0.6)], 0.12, WI, mt, 3, 1)      # broken ends hanging from the last post
    B.finish("lib_or1_fence_posts_ms5", ao=0.20, top=0.24, bounce=0.05)

@model
def lib_laundry_line_ms5():   # x -16.63 .. 16.52, y -5.63 .. 3.00, z -0.04 .. 21.00 (two T posts, lines at y +-2.2; front -Y)
    B = Builder(); wd, cl, st = mats(B, "wood", "cloth", "stone"); rnd = random.Random(SEED5 + 43); T0 = 20.0; zl = lambda x: T0 - 0.2 - 2.2 * math.sin(pi * (x + 15) / 30)
    for s in (-1, 1):
        x = s * 15; stave(B, (x, 0, -0.04), (x + s * 0.15, 0, 20.8), 0.85, 0.66, OAKD, wd, s + 4, 6); rbeam(B, (x + s * 0.1, 0, T0 - 0.1), (1.1, 6.0, 0.8), 0.18, OAK, wd, "y", 0.15)
        for q in (-1, 1): strut(B, (x + s * 0.1, q * 0.4, 15.4), (x + s * 0.1, q * 2.5, T0 - 0.4), 0.45, 0.5, 0.1, OAKD, wd, 0.07, 0.05); torus(B, (x + s * 0.1, q * 2.2, T0 - 0.1), 0.62, 0.14, 8, 3, ROPEC, cl, axis=(0, 1, 0))
        for k in range(4): a = k * 1.6 + s; rock(B, (x + s * 0.0 + math.cos(a) * 0.9, math.sin(a) * 1.1, 0.35), (0.85, 0.8, 0.6), hx("#A8A092"), st, k + s, 1)
    for y in (-2.2, 2.2): rail(B, [(x, y, zl(x)) for x in (-15, -10, -5, 0, 5, 10, 15)], 0.15, ROPEC, cl, 4)
    def peg_(x, y): rbeam(B, (x, y, zl(x) + 0.05), (0.32, 0.5, 1.0), 0.05, OAKL, wd, "z", 0.05)
    def cloth(x0, w, h, y, c, k, stripe=None):
        """a towel or sheet: pinned at both ends, so it dips between its pegs and swings in soft folds below"""
        P = lambda u, v: (x0 + w * u + 0.12 * math.sin(v * 3 + k), y + (0.55 * math.sin(u * 7 + k) + 0.35) * v * v + 0.12 * math.sin(u * 9), zl(x0 + w * u) - 0.35 * math.sin(pi * u) * (1 - v) - h * v); f0 = set(B.bm.faces)
        sheet(B, P, 4, 5, lambda q, n: stripe if stripe and int((zl(q.x) - q.z) / h * 5) in (3,) else c, cl); [peg_(x0 + w * u, y) for u in (0.06, 0.94)]
    def shirt(x0, y, c, k, trim):
        z = zl(x0 + 2.6); sw = lambda v: 0.5 * math.sin(k + v * 2) * v
        L = [((1.1, -0.1), (4.1, -0.1)), ((1.0, -1.7), (4.2, -1.7)), ((0.95, -3.6), (4.3, -3.6)), ((0.8, -5.6), (4.5, -5.7))]; sheet(B, lambda u, v: (x0 + L[round(v * 3)][0][0] * (1 - u) + L[round(v * 3)][1][0] * u, y + sw(v) + 0.35 * math.sin(u * 8 + k) * v, z + L[round(v * 3)][0][1]), 4, 3, c, cl)
        for q in ((1.1, -0.1, -1), (4.1, -0.1, 1)): f = B.bm.faces.new([B.bm.verts.new((x0 + q[0] + e, y + o, z + g)) for e, o, g in ((0, 0, 0), (0, 0.05, -1.8), (q[2] * 1.7, 0.3, -2.9), (q[2] * 2.2, 0.25, -1.7))][::-q[2]]); paint(B, [f], mul(c, 0.9), cl)
        f = B.bm.faces.new([B.bm.verts.new((x0 + e, y - 0.12, z + g)) for e, g in ((1.9, -0.1), (2.6, -0.95), (3.3, -0.1))]); paint(B, [f], trim, cl); [peg_(x0 + e, y) for e in (1.4, 3.8)]
    def trousers(x0, y, c, k):
        z = zl(x0 + 1.8)
        for q in (0, 1): sheet(B, lambda u, v, q=q: (x0 + 1.65 * q + 1.75 * u + (0.25 if q else -0.25) * v, y + 0.35 * math.sin(k + v * 3 + q) * v + 0.25 * math.sin(u * pi) * -1, z - 0.1 - 6.6 * v), 2, 4, lambda p, n: mul(c, 1.12) if p.z > z - 1.4 else c, cl)
        [peg_(x0 + e, y) for e in (0.3, 3.1)]
    cloth(-13.2, 4.2, 5.6, -2.2, hx("#EFE7D6"), 0); shirt(-8.4, -2.2, hx("#4E7FA6"), 1, hx("#E9E2D2")); cloth(-2.4, 5.4, 7.6, -2.2, hx("#B8443A"), 2, hx("#EAD9B4")); trousers(4.0, -2.2, hx("#6C6A54"), 3); cloth(8.6, 4.2, 4.8, -2.2, hx("#E2BE62"), 4, hx("#F4ECD8"))
    shirt(-11.0, 2.2, hx("#D9C48E"), 5, hx("#A2593A")); cloth(-3.6, 6.6, 6.8, 2.2, hx("#E9E4DA"), 6); cloth(6.6, 4.4, 5.0, 2.2, hx("#6FA0A8"), 7, hx("#E9E4DA"))
    BX, BY = -10.5, -3.0; turned(B, [(2.1, 0), (2.5, 0.9), (2.35, 1.3), (2.62, 2.1), (2.5, 2.5), (2.75, 2.75), (2.5, 2.9), (2.3, 2.4)], 12, lambda i, k: hx("#B98E54") if (i + k) % 2 else hx("#D2AA6C"), wd, T(BX, BY, 0)); rock(B, (BX, BY, 2.6), (2.1, 2.0, 1.25), lambda c, n: hx("#EDE6D8") if c.x < BX + 0.5 else hx("#7FA2BC"), cl, 5, 2, 0.3)      # the basket with what is still wet
    B.finish("lib_laundry_line_ms5", ao=0.14, top=0.22, bounce=0.07)

@model
def lib_camp1_banner_ms5():   # x +-7.00, y -4.01 .. 3.86, z -1.00 .. 40.40 (the pole; its cloth, lib_camp1_banner_cloth, hangs before it at y -1.6 .. -0.4)
    B = Builder(); wd, cl, mt, st = mats(B, "wood", "cloth", "metal", "stone")
    stave(B, (0, 0.3, -1), (0, 0.3, 38.2), 1.05, 0.72, hx("#7C5A3C"), wd, 3, 7); stave(B, (-6.9, 0.1, 35.2), (6.9, 0.1, 34.9), 0.52, 0.46, OAKD, wd, 9, 6)
    for z in (34.3, 35.0, 35.7): turned(B, [(0.8, -0.35), (0.98, 0), (0.8, 0.35)], 9, mul(ROPEC, 0.95 + 0.05 * (z == 35.0)), cl, T(0, 0.28, z))
    for s in (-1, 1): torus(B, (s * 5.8, 0.0, 34.9), 0.66, 0.2, 9, 4, ROPEC, cl, axis=(1, 0, 0)); rail(B, [(s * 5.8, -0.5, 34.6), (s * 6.1, -0.8, 33.0), (s * 6.0, -0.7, 31.6)], 0.12, ROPEC, cl, 3); knob(B, (s * 6.9, 0.1, 35.05), (s, 0, 0), 0.62, 0.7, IRON, mt, 7)
    turned(B, [(0.95, 37.4), (1.05, 38.0), (0.6, 38.3), (0.4, 38.5)], 9, IRON, mt, T(0, 0.3, 0)); prism(B, [(0, 38.2), (1.05, 38.9), (0, 40.4), (-1.05, 38.9)], 0.05, 0.55, 0.14, hx("#8E8A84"), mt)      # a forged spear head
    for s in (-1, 1): pipe(B, [(s * 0.5, 0.3, 38.3), (s * 1.9, 0.3, 38.0), (s * 2.7, 0.3, 39.1), (s * 2.4, 0.3, 40.1)], [0.36, 0.34, 0.25, 0.05], hx("#E8DEC6"), mt, 5, 1)                      # two fangs bound beneath it
    for k in range(7): a = k / 7 * tau; rock(B, (math.cos(a) * 2.35, math.sin(a) * 2.75, 0.25), (1.45, 1.35, 1.0 + 0.3 * (k % 2)), hx("#A2937C") if k % 2 else hx("#8A7C6A"), st, k + 2, 1)
    B.finish("lib_camp1_banner_ms5", ao=0.24, top=0.22, bounce=0.05)
@model
def lib_camp1_banner_cloth_ms5():   # x +-6.40, y -1.58 .. -0.40, z 10.20 .. 34.40 (hangs from z 34.4; the camp sways the whole piece)
    B = Builder(); cl, = mats(B, "cloth"); RU, RD_, BK = hx("#B4512E"), hx("#7C3220"), hx("#231C1C")
    def P(u, v): x = (u - 0.5) * 2; hem = 24.2 - 4.4 * (1 - abs(x)) - 0.5 * math.sin(u * 9); return (x * (6.35 - 0.35 * v), -0.98 + (0.42 * math.sin(u * 8.5 + 0.6) * (0.35 + 0.65 * v) + 0.12 * math.sin(v * 5)), 34.4 - hem * v)
    f0 = set(B.bm.faces); sheet(B, P, 8, 6, RU, cl); run(B, since(B, f0), lambda c: mul(mix(RU, RD_, (31 - c.z) / 26 + 0.35 * noise.noise(c * 0.35)), 1.0 + 0.10 * math.sin(c.x * 1.33)))
    for o in (-0.10, 0.10):                                                                                                             # the RING's two fangs, painted on both sides
        for s in (-1, 1):
            G = [[Vector(P(0.5 + s * (0.035 + a * w), v)) + Vector((0, o, 0)) for a in (0.0, 1.0)] for v, w in ((0.19, 0.17), (0.32, 0.15), (0.45, 0.10), (0.58, 0.05), (0.68, 0.004))]
            for (a, b), (c, d) in zip(G, G[1:]): q = [a, b, d, c] if (s > 0) == (o > 0) else [b, a, c, d]; f = B.bm.faces.new([B.bm.verts.new(e) for e in q]); paint(B, [f], BK, cl)
        G = [Vector(P(k / 8, 0.055)) + Vector((0, o, 0)) for k in range(9)]; H_ = [Vector(P(k / 8, 0.095)) + Vector((0, o, 0)) for k in range(9)]
        for k in range(8): f = B.bm.faces.new([B.bm.verts.new(e) for e in ((G[k], G[k + 1], H_[k + 1], H_[k]) if o > 0 else (H_[k], H_[k + 1], G[k + 1], G[k]))]); paint(B, [f], hx("#D8A24A"), cl)
    B.finish("lib_camp1_banner_cloth_ms5", ao=0.10, top=0.2, bounce=0.10)

@model
def lib_salv_lanterns_ms5():   # x +-31.50, y -0.70 .. 4.70, z 0 .. 26.04 (three posts at x -30, 0, 30; ten lamps; also by a road: kept light)
    B = Builder(); wd, mt, cl = mats(B, "wood", "metal", "cloth"); K[0] = 0.5; PO = [(-30, 0), (0, 4), (30, 0)]; WR = hx("#3A3630")
    for k, (x, y) in enumerate(PO):
        stave(B, (x, y, 0), (x + 0.2 * (k - 1), y, 26), 0.72, 0.52, OAK, wd, k + 2, 6); rbeam(B, (x + 0.2 * (k - 1), y, 25.2), (3.0, 0.7, 0.7), 0.12, OAKD, wd, "x", 0.1); lash(B, (x + 0.2 * (k - 1), y, 25.1), (0, 0, 1), 0.62, None, cl, 0.7, 1)
        turned(B, [(1.25, 0), (1.1, 0.5), (0.7, 0.7)], 10, hx("#A89878"), wd, T(x, y, 0)); [strut(B, (x + s * 0.4, y, 23.2), (x + s * 1.3, y, 25.0), 0.3, 0.3, 0.05, OAKD, wd, 0.07, 0.05) for s in (-1, 1)]
    for j in range(2):
        a, b = PO[j], PO[j + 1]; q = lambda t: Vector((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, 25 - 20 * t * (1 - t))); rail(B, [q(i / 8) for i in range(9)], 0.17, WR, mt, 3)
        for i in range(1, 6):
            p = q(i / 6); col = hx("#FFDE9A") if (i + j) % 3 else hx("#FFC070"); rail(B, [p, p - Z * 0.7], 0.1, WR, mt, 3)
            turned(B, [(0.001, -4.25), (1.0, -4.2), (1.15, -3.8), (0.78, -3.6), (1.12, -2.7), (0.95, -1.8), (0.7, -1.45), (1.35, -1.25), (0.42, -0.65), (0.001, -0.55)], 12, lambda i, k: col if k in (3, 4, 5) else hx("#8A5A34") if k in (7, 8) else hx("#4A443C"), mt, T(*p))
            for e in range(3): u = pol(e / 3 * tau + 0.4, 1.0, 0); f = B.bm.faces.new([B.bm.verts.new(p + Vector(w)) for w in ((u[0] * 1.05, u[1] * 1.05, -3.75), (u[0] * 1.32, u[1] * 1.32, -2.7), (u[0] * 0.95, u[1] * 0.95, -1.35))]); paint(B, [f], hx("#4A443C"), mt)      # guard wires
    B.finish("lib_salv_lanterns_ms5", ao=0.12, top=0.2, bounce=0.08)

def quartz(B, p, d, r, h, mi, seed, low, high, tip, seg=6, sharp=0.35, flat=False):
    """a six-sided crystal: uneven faces, a slanting point (flat = sawn off), its colour running from the foot to the tip"""
    rn = random.Random(seed); F = fr(p, d); an = [k / seg * tau + rn.uniform(-0.12, 0.12) for k in range(seg)]; rr = [r * rn.uniform(0.86, 1.1) for _ in range(seg)]; f0 = set(B.bm.faces); sh = h if flat else h - min(h * 0.42, r * (1.9 + sharp)); tx, ty = (0, 0) if flat else (math.cos(seed * 2.4) * r * 0.34, math.sin(seed * 2.4) * r * 0.34)
    rows = [[F @ Vector((math.cos(a) * q * w, math.sin(a) * q * w, z + ((-1.05 * math.cos(a - seed * 2.4) * r * 0.8 if not flat else rn.uniform(-0.04, 0.04) * r) if i == 2 else 0))) for a, q in zip(an, rr)] for i, (w, z) in enumerate(((0.82, 0), (1.0, sh * 0.45), (0.94, sh)))]; loft(B, rows, low, mi, (False, flat), s=0.09, sharp=0.25)
    if not flat:
        o = B.bm.verts.new(F @ Vector((tx, ty, h))); q = [B.bm.verts.new(v) for v in rows[-1]]; paint(B, [B.bm.faces.new([q[k], q[(k + 1) % seg], o]) for k in range(seg)], tip, mi, 0.09, 0.25)
    I = F.inverted(); run(B, since(B, f0), lambda c: (lambda z: mix(low, high, z / sh) if z <= sh * 1.08 else mix(high, tip, 0.2 + (z - sh) / max(0.01, h - sh)))((I @ c).z))
    if not hasattr(B, "fmul"): B.fmul = {}
    for f in since(B, f0): f.smooth = False; f.normal_update(); q = I.to_3x3() @ f.normal; B.fmul[f] = 1.0 + 0.22 * math.cos(math.atan2(q.y, q.x) * 2 + seed)
@model
def lib_i9_scar_ms5():   # x -4.76 .. 5.91, y -6.02 .. 3.97, z -0.65 .. 4.57 (a crystal bed cut down: grey stumps sawn flat, drill holes, chips)
    B = Builder(); st, mt = mats(B, "stone", "metal"); rnd = random.Random(SEED5 + 15); GR, GD, GL = hx("#8E8C88"), hx("#5C5A5A"), hx("#B9B8B2")
    rock(B, (-0.6, -0.4, 0.2), (4.0, 3.6, 1.7), hx("#8A5E48"), st, 3, 2, 0.35); rock(B, (2.0, 1.2, 0.0), (3.1, 2.7, 1.3), hx("#74503E"), st, 8, 2, 0.35)
    for k, (x, y, r, h, lx, ly) in enumerate(((-0.6, 0.4, 1.35, 3.5, 0.05, 0.05), (1.2, -0.8, 1.15, 2.9, 0.12, -0.1), (-2.2, -1.0, 1.0, 1.7, -0.2, -0.1), (0.4, 2.0, 1.0, 2.0, 0, 0.2), (2.6, 1.0, 0.95, 1.6, 0.25, 0.05), (-0.8, -2.3, 0.8, 1.2, -0.05, -0.3))):
        quartz(B, (x, y, 0.95), (lx, ly, 1), r, h, st, k + 11, GD, GR, GL, flat=True); d = fr((x, y, 0.95), (lx, ly, 1)); spot(B, d @ Vector((0, 0, h + 0.04)), d.to_3x3() @ Z, r * 0.62, GL, st, 6)            # the cut face, a paler heart in it
    for k, (x, y) in enumerate(((-3.2, -3.4), (3.4, -2.8), (4.6, 1.9), (-3.6, 2.4))): turned(B, [(1.05, 0.02), (0.95, 0.42), (0.6, 0.5), (0.55, 0.12), (0.001, 0.1)], 8, lambda i, q: hx("#9A8878") if q < 2 else hx("#1A1718"), st, T(x, y, 0))      # drill holes with their collars of dust
    for k in range(11): a = k * 2.4; r = rnd.uniform(3.4, 4.9); q = Vector((0.6 + math.cos(a) * r * 1.05, -1.0 + math.sin(a) * r * 1.08, 0)); quartz(B, q + Z * 0.15, (rnd.uniform(-1, 1), rnd.uniform(-1, 1), 0.25), rnd.uniform(0.22, 0.4), rnd.uniform(0.8, 1.3), st, k + 60, GR, GL, GL, 4)
    B.finish("lib_i9_scar_ms5", ao=0.22, top=0.24, bounce=0.05)

@model
def lib_salv_crystal_ms5():   # x -11.84 .. 12.82, y -9.10 .. 10.30, z 0 .. 23.19 (the skyfall crystals of the caves on their burnt stone)
    B = Builder(); st, mt = mats(B, "stone", "metal"); LO, HI, TI = hx("#3F86AE"), hx("#8FD4E8"), hx("#F2FCFF"); rnd = random.Random(SEED5 + 16)
    for k, (x, y, sx, sy, sz) in enumerate(((0.4, 0.4, 10.4, 8.6, 3.0), (-5.6, -3.6, 5.2, 4.4, 2.4), (6.9, 4.0, 5.6, 4.6, 2.2))): rock(B, (x, y, 0.9), (sx, sy, sz), lambda c, n: mix(hx("#5C5654"), hx("#8C827A"), 0.4 + 0.5 * n.z), st, k + 4, 2, 0.32)
    for k, (x, y, dx, dy, r, h) in enumerate(((-2.0, -1.0, -0.30, 0.02, 2.05, 20.5), (2.2, 2.4, 0.06, 0.05, 1.65, 21.0), (0.2, 4.0, -0.10, 0.22, 1.35, 15.5), (4.4, 0.4, 0.28, -0.06, 1.5, 13.8), (2.0, -3.4, 0.10, -0.32, 1.6, 10.4), (-5.4, 2.0, -0.42, 0.24, 1.2, 10.8), (-3.6, -5.0, -0.25, -0.42, 1.05, 7.0), (7.4, 3.8, 0.5, 0.3, 1.05, 7.6), (6.2, -3.4, 0.5, -0.45, 0.85, 5.4), (-8.4, -1.6, -0.6, -0.1, 0.9, 5.0), (0.0, 7.2, 0.0, 0.5, 0.8, 5.0))):
        quartz(B, (x, y, 1.4), (dx, dy, 1), r * 1.15, h * 1.04, mt, k + 21, LO, HI, TI, 6, 0.8)
    for k in range(9): a = k * 0.72 + 0.2; quartz(B, (math.cos(a) * 9.2, math.sin(a) * 7.6, 0.5), (math.cos(a) * 0.7, math.sin(a) * 0.7, 1), rnd.uniform(0.35, 0.6), rnd.uniform(1.6, 2.9), mt, k + 90, LO, HI, TI, 4)
    B.finish("lib_salv_crystal_ms5", ao=0.10, top=0.26, bounce=0.06)

# ==== batch 4: the mine's shadow and heart crystals, brazier, stump, climbing anchor =====================================
SHL, SHM, SHH, SHT = hx("#2A1246"), hx("#6A2FA8"), hx("#B24C9C"), hx("#FF9C8C"); GOL, GOH, GOT = hx("#F2A024"), hx("#FFD868"), hx("#FFFDF0")
def bedrock(B, st, L):
    for k, (x, y, sx, sy, sz) in enumerate(L): rock(B, (x, y, sz * 0.12), (sx, sy, sz), lambda c, n: mix(hx("#4A302A"), hx("#8A5E4C"), 0.45 + 0.5 * n.z), st, k * 3 + 2, 2, 0.34)
def shadow(name, L, bed, chips, R):
    B = Builder(); st, mt = mats(B, "stone", "metal"); bedrock(B, st, bed)
    for k, (x, y, dx, dy, r, h) in enumerate(L): hot = k % 3 == 0; quartz(B, (x, y, 0.4), (dx, dy, 1), r, h, mt, k + 5, SHL, hx("#C23A5E") if hot else SHM, SHT if hot else hx("#C58CFF"), 6, 0.7)
    for k in range(chips): a = k * 2.4 + 0.5; quartz(B, (math.cos(a) * R, math.sin(a) * R * 0.95, 0.3), (math.cos(a) * 0.8, math.sin(a) * 0.8, 1), R * 0.07, R * 0.28, mt, k + 70, SHL, SHM, SHT, 4)
    B.finish(name, ao=0.14, top=0.18, bounce=0.10)
@model
def lib_i9_shadow_m_ms5(): shadow("lib_i9_shadow_m_ms5", ((0.3, 0.4, -0.03, 0.05, 2.0, 15.8), (-2.6, -0.8, -0.32, -0.10, 1.45, 10.2), (1.8, -2.2, 0.20, -0.38, 1.4, 8.2), (2.7, 1.0, 0.27, 0.12, 1.3, 8.8), (-1.6, 2.6, -0.24, 0.40, 1.2, 8.6), (-1.0, -3.0, -0.12, -0.55, 1.15, 6.0), (-3.9, 1.4, -0.75, 0.26, 1.0, 6.6), (1.6, 3.4, 0.24, 0.6, 1.0, 5.4), (3.3, -1.4, 0.5, -0.36, 0.9, 4.4)), ((-1.6, 0.1, 5.4, 5.0, 2.6), (1.0, 0.8, 3.4, 5.4, 2.2)), 6, 4.9)      # x -7.99 .. 5.59, y -6.20 .. 6.56, z -0.74 .. 16.29
@model
def lib_i9_shadow_s_ms5(): shadow("lib_i9_shadow_s_ms5", ((0.2, 0.1, 0.02, 0.04, 1.2, 9.2), (-1.3, -0.4, -0.34, -0.12, 0.9, 6.0), (0.9, -1.3, 0.22, -0.42, 0.85, 4.6), (1.3, 1.0, 0.44, 0.34, 0.75, 4.6), (-0.8, 1.4, -0.3, 0.52, 0.65, 3.6)), ((-0.4, -0.2, 3.3, 2.9, 1.6), (1.9, 0.3, 2.7, 2.5, 1.3)), 4, 2.9)      # x -3.95 .. 4.45, y -3.74 .. 3.33, z -0.67 .. 9.58
@model
def lib_i9_spire_ms5():   # x -12.58 .. 10.66, y -8.72 .. 8.76, z -0.80 .. 44.81
    B = Builder(); st, mt = mats(B, "stone", "metal"); bedrock(B, st, ((-1.6, -1.0, 7.0, 6.2, 3.4), (2.6, 1.6, 6.2, 5.6, 3.0)))
    quartz(B, (0, 0, 0.6), (0.03, 0.04, 1), 4.1, 44.1, mt, 4, GOL, GOH, GOT, 7, 1.0)
    for k, (h, r, t) in enumerate(((18.6, 2.0, 0.56), (12.5, 1.6, 0.6), (17.0, 2.0, 0.46), (13.6, 1.6, 0.55), (14.5, 1.7, 0.55), (10.5, 1.5, 0.5), (16.0, 1.8, 0.50))): a = pi - k * tau / 7 - 0.25; quartz(B, (math.cos(a) * 3.8, math.sin(a) * 3.6, 0.8), (math.cos(a) * t, math.sin(a) * t * 0.80, 1), r, h, mt, k + 31, GOL, GOH, GOT, 6, 0.7)
    for k in range(6): a = k * 1.1; quartz(B, (math.cos(a) * 6.8, math.sin(a) * 5.8, 0.4), (math.cos(a) * 0.9, math.sin(a) * 0.9, 1), 0.6, 2.8, mt, k + 80, GOL, GOH, GOT, 4)
    B.finish("lib_i9_spire_ms5", ao=0.04, top=0.12, bounce=0.36)
def heartstone(name, gold):
    """the mine's heart; both states share every corner (the cutscene lays one over the other)"""
    B = Builder(); st, mt = mats(B, "stone", "metal"); bedrock(B, st, ((-9, 5, 19, 17, 8.5), (8, -7, 17, 15, 7.5), (5, 17, 16, 15, 7.0)))
    L = [(0, 0, 0.02, 0.0, 8.6, 68.5)] + [(math.cos(a) * r0, math.sin(a) * r0, math.cos(a) * t, math.sin(a) * t, r, h) for a, r0, t, r, h in ((0.2, 10, 0.42, 5.0, 43), (0.95, 12, 0.46, 4.3, 36), (1.6, 11, 0.36, 4.8, 46), (2.3, 12, 0.45, 4.2, 37), (3.0, 11, 0.44, 5.0, 45), (3.7, 12, 0.5, 4.2, 33), (4.35, 10, 0.32, 4.6, 32), (5.0, 12, 0.44, 4.0, 24), (5.65, 11, 0.42, 4.6, 34))]
    lo, hi, tp = (GOL, GOH, GOT) if gold else (hx("#B8862E"), hx("#5C2690"), hx("#D8738A"))
    for k, (x, y, dx, dy, r, h) in enumerate(L):
        f0 = set(B.bm.faces); quartz(B, (x, y, 2.0), (dx, dy, 1), r, h, mt, k + 41, lo, hi, tp, 7 if k == 0 else 6, 0.9)
        if not gold: I = fr((x, y, 2.0), (dx, dy, 1)).inverted(); run(B, since(B, f0), lambda c: (lambda t: mix(lo, hi, (t - 0.12) * 4.2) if t < 0.45 else mix(mix(hi, SHL, 0.45), tp, (t - 0.6) * 2.4))((I @ c).z / h))      # still gold at the root, the shadow climbing out of it
    for k in range(8): a = k * 0.8 + 0.3; quartz(B, (math.cos(a) * 21, math.sin(a) * 19 + 2, 1.5), (math.cos(a) * 0.9, math.sin(a) * 0.9, 1), 1.7, 8.5, mt, k + 90, lo, hi, tp, 5)
    B.finish(name, ao=0.04 if gold else 0.16, top=0.12, bounce=0.36 if gold else 0.02)
@model
def lib_i9_heartstone_ms5(): heartstone("lib_i9_heartstone_ms5", False)            # x -31.37 .. 26.83, y -24.56 .. 31.38, z -2.70 .. 70.50
@model
def lib_i9_heartstone_gold_ms5(): heartstone("lib_i9_heartstone_gold_ms5", True)

@model
def lib_cps1_brazier_ms5():   # x, y +-4.60, z -0.20 .. 20.19 (a bronze tripod bowl, burning)
    B = Builder(); mt, st = mats(B, "metal", "stone"); K[0] = 0.7; BR, BD, BL = hx("#A66E3A"), hx("#6E4526"), hx("#E0A860"); FO, FY, FW = hx("#F0601C"), hx("#FFB030"), hx("#FFF0B4")
    for k in range(3): a = k / 3 * tau + 0.3; pipe(B, [pol(a, 3.4, 11.2), pol(a, 2.5, 8.6), pol(a, 2.2, 5.6), pol(a, 3.0, 2.0), pol(a, 3.9, 0.5), pol(a, 4.3, 0.1)], [0.5, 0.42, 0.36, 0.36, 0.55, 0.3], BD, mt, 6, 1); ball(B, pol(a, 4.0, 0.25), (0.6, 0.6, 0.45), BR, mt, 8)
    turned(B, [(2.15, 5.4), (2.5, 5.5), (2.5, 5.9), (2.15, 6.0)], 16, BR, mt, ID); f0 = set(B.bm.faces)
    turned(B, [(0.001, 8.7), (0.7, 8.8), (0.5, 9.4), (2.2, 10.0), (3.7, 11.2), (4.3, 12.4), (4.6, 12.8), (4.55, 13.25), (4.1, 13.2), (3.8, 12.6), (3.3, 12.3)], 22, BR, mt, ID); run(B, since(B, f0), lambda c: BL if 12.7 < c.z else mix(BD, BR, (c.z - 8.6) / 3.4))
    for k in range(8): stud(B, pol(k / 8 * tau, 4.02, 11.9), pol(k / 8 * tau, 1, -0.4), 0.3, BL, mt)
    for k in range(9): a = k * 2.4; r = 2.9 * math.sqrt((k + 0.5) / 9); rock(B, (math.cos(a) * r, math.sin(a) * r, 12.5), (0.95, 0.85, 0.75), hx("#E8541C") if k % 3 == 0 else hx("#3A2622"), st, k, 1)      # coals
    for k, (a, r, h, w) in enumerate(((0.0, 0.2, 7.5, 1.7), (0.9, 1.7, 5.4, 1.15), (2.2, 1.9, 4.3, 1.05), (3.3, 1.7, 5.9, 1.2), (4.4, 1.9, 4.0, 1.0), (5.4, 1.8, 5.0, 1.1))):                                 # tongues of flame, twisting, white hot at the root
        x, y = math.cos(a) * r, math.sin(a) * r; s = 1 if k % 2 else -1; f0 = set(B.bm.faces); pipe(B, [(x, y, 12.4), (x * 1.15 + 0.25 * s, y * 1.15, 12.6 + h * 0.25), (x * 0.95 - 0.35 * s, y * 0.95 + 0.2, 12.6 + h * 0.58), (x * 0.7 + 0.35 * s, y * 0.7 - 0.1, 12.6 + h)], [w * 0.75, w, w * 0.55, 0.03], FY, mt, 6, 2, (False, False)); run(B, since(B, f0), lambda c: mix(FW, FY, (c.z - 12.6) / h * 2.6) if c.z < 12.6 + h * 0.38 else mix(FY, FO, ((c.z - 12.6) / h - 0.38) * 1.9))
    B.finish("lib_cps1_brazier_ms5", ao=0.10, top=0.18, bounce=0.12)

@model
def lib_tree_stump_ms5():   # x -6.12 .. 7.45, y -3.62 .. 4.82, z -1.76 .. 4.80 (felled: the ground at z 0, the cut at z 3.6, a few chips lying about)
    B = Builder(); wd, cl = mats(B, "wood", "cloth"); rnd = random.Random(SEED5 + 71); BK, BD, MO, ML = hx("#80603F"), hx("#46301F"), hx("#6A8440"), hx("#8FA656"); N = 12; K[0] = 0.75
    moss = lambda c: max(0.0, min(1.0, (noise.noise(Vector((c.x * 0.45 + 3, c.y * 0.45, c.z * 0.6))) + 0.02 - 0.05 * max(0, c.z - 1.4)) * 3.4))
    bark = lambda c: mix(mul(mix(BD, BK, 0.35 + c.z / 3.6), 1 + 0.30 * noise.noise(Vector((math.atan2(c.y, c.x) * 5, c.z * 0.25, 0)))), MO if c.z < 1.6 else ML, 0.85 * moss(c))
    def R(i, z): a = i / N * tau; return 2.85 + 0.18 * math.cos(a * 5 + 1) + 0.24 * noise.noise(Vector((i * 1.7, z * 0.5, 2))) + 0.75 * max(0.0, 1 - (max(z, 0.0) + 0.3) / 2.6) ** 2
    rows = [[(math.cos(i / N * tau) * R(i, z), math.sin(i / N * tau) * R(i, z) * 0.93, z) for i in range(N)] for z in (-1.5, 0.3, 1.4, 3.5)]; f0 = set(B.bm.faces); grain(B, loft(B, rows, BK, wd, (False, False), s=0.09, sharp=1.3))
    for k, (a, L, w) in enumerate(((0.12, 6.4, 1.15), (1.25, 4.6, 1.0), (2.45, 5.0, 1.05), (3.5, 5.6, 1.1), (4.55, 3.6, 0.95), (5.45, 4.7, 0.9))):                                                                     # roots: out of the flare, along the ground, into it
        q = lambda r, z, da=0.0: (math.cos(a + da) * r, math.sin(a + da) * r * 0.95, z); pipe(B, [q(2.2, 1.55), q(3.1, 0.55), q(3.1 + (L - 3.1) * 0.55, 0.12, 0.10 * (-1) ** k), q(L, -0.62, 0.02 * k)], [w * 0.95, w * 0.78, w * 0.55, w * 0.30], BK, wd, 5, 1, (False, True), 0.85)
    run(B, since(B, f0), bark)
    W1, W2, W3 = hx("#DDB37A"), hx("#BC8A50"), hx("#EED2A2"); V = [[B.bm.verts.new((math.cos(i / N * tau) * R(i, 3.5) * q, math.sin(i / N * tau) * R(i, 3.5) * 0.93 * q, 3.5 + dz + 0.10 * math.sin(i * 2.1) * q)) for i in range(N)] for q, dz in ((1.0, 0.0), (0.9, 0.16), (0.66, 0.12), (0.58, 0.10), (0.30, 0.15))]
    for j, (a, b) in enumerate(zip(V, V[1:])): paint(B, [B.bm.faces.new([a[i], a[(i + 1) % N], b[(i + 1) % N], b[i]]) for i in range(N)], (BD, W1, W2, W3)[j], cl, 0.05)
    paint(B, [B.bm.faces.new(V[-1])], W2, cl, 0.05); f = B.bm.faces.new([B.bm.verts.new(q) for q in ((-0.2, -0.1, 3.78), (2.3, -1.25, 3.78), (2.4, -1.0, 3.78))]); paint(B, [f], hx("#5A3A22"), cl)      # the cut with its rings, a drying crack
    for k in range(9):                                                                                                                 # where the trunk tore away: splinters, sharp and uneven, standing in a crooked row
        t = k / 8; x, y = 0.4 + 2.0 * t + 0.16 * math.sin(k * 2.6), 2.15 - 1.5 * t * t + 0.16 * math.cos(k * 3.1); h = (0.35, 0.75, 1.05, 0.6, 1.15, 0.8, 0.95, 0.45, 0.3)[k]; w = 0.24 + 0.05 * (k % 3); c = Vector((x, y, 3.5)); o = B.bm.verts.new(c + Vector((0.14 * math.sin(k * 4.1), 0.14 * math.cos(k * 1.9), 0.15 + h))); q = [B.bm.verts.new(c + Vector((math.cos(e) * w * 1.3, math.sin(e) * w * 0.8, 0.02))) for e in (0.3 + k, 2.4 + k, 4.5 + k)]; paint(B, [B.bm.faces.new([q[i], q[(i + 1) % 3], o]) for i in range(3)], (W3, W1, W2)[k % 3], wd, 0.08, 0.3)
    for x, y, z, s in ((-2.75, -1.55, 1.75, 0.62), (-2.45, -2.05, 1.2, 0.8)): turned(B, [(0.001, 0.38), (0.6, 0.28), (1.0, 0.0), (0.9, -0.12), (0.001, -0.05)], 8, lambda i, q: hx("#C8683A") if q < 2 else hx("#F0DCB4"), cl, T(x, y, z) @ Matrix.Scale(s, 4))      # shelf fungus
    for k, (x, y, r, a) in enumerate(((6.6, 1.6, 0.75, 0.4), (4.6, 3.6, 0.6, 1.7), (-5.2, 2.2, 0.7, 2.9), (4.7, -2.7, 0.62, 0.9), (-4.4, -2.7, 0.5, 2.2))):                                                       # chips: thin, lopsided flakes lying flat, one edge a little up
        M_ = T(x, y, 0.06) @ Rz(a) @ Rx(0.05 * (-1) ** k) @ Ry(0.07); P = [(-1.0, -0.22), (-0.35, -0.5), (0.7, -0.34), (1.1, 0.05), (0.45, 0.42), (-0.6, 0.3)]; loft(B, [[M_ @ Vector((u * r, v * r * (1 + 0.3 * math.sin(k + i)), z)) for i, (u, v) in enumerate(P)] for z in (-0.04, 0.13)], (W1, W3, W2)[k % 3], wd, (True, True), s=0.09, sharp=0.5)
    B.finish("lib_tree_stump_ms5", ao=0.10, top=0.24, bounce=0.05)

@model
def lib_salv_anchor_ms5():   # x -14.12 .. 8.70, y -6.39 .. 7.70, z -0.08 .. 22.00 (a belay: rock, eye bolt at (0, -2), a coil at (4.5, 3.5), the rope running off to (-14, -6), a pennant)
    B = Builder(); st, mt, cl, wd = mats(B, "stone", "metal", "cloth", "wood"); K[0] = 0.8; RD_, WH = hx("#C23E30"), hx("#EFE6D2")
    rock(B, (0, 0, 1.6), (6.9, 5.9, 4.4), lambda c, n: mix(hx("#7E5C48"), hx("#B98E6C"), 0.45 + 0.5 * n.z), st, 6, 2, 0.30); [rock(B, (x, y, 0.4), (a, a * 0.8, a * 0.7), hx("#A27C5E"), st, k + 9, 1) for k, (x, y, a) in enumerate(((-5.4, -3.4, 1.5), (5.8, -2.6, 1.2), (-2.4, 5.0, 1.3)))]
    turned(B, [(1.5, 4.7), (1.5, 5.3), (0.75, 5.6), (0.55, 7.2)], 10, hx("#59626A"), mt, T(0, -2, 0)); torus(B, (0, -2, 8.3), 1.25, 0.36, 14, 6, hx("#7C868E"), mt, axis=(0.5, 1, 0)); [stud(B, (math.cos(a) * 1.05, -2 + math.sin(a) * 1.05, 5.35), (0, 0, 1), 0.3, STEEL, mt) for a in (0.6, 2.7, 4.8)]
    C = (4.5, 3.5); [torus(B, (C[0] + 0.2 * math.sin(q * 2), C[1] + 0.2 * math.cos(q * 3), 0.55 + q * 0.92), 3.45 - 0.12 * (q % 2), 0.56, 18, 5, (ROPEC, mul(ROPEC, 0.82))[q % 2], cl, axis=(0.08 * math.sin(q * 4), 0.08 * math.cos(q * 5), 1)) for q in range(4)]; rope(B, [(4.5, 0.2, 3.6), (3.2, -0.2, 4.8), (1.4, -1.0, 6.4), (0.3, -1.9, 7.5)], 0.44, cl, sub=2, seg=5)                                              # the coil, loose turns on each other
    rope(B, [(0.2, -2.0, 7.4), (-0.9, -2.6, 7.2), (-3.2, -3.6, 5.2), (-6.2, -4.4, 2.6), (-9.6, -5.2, 0.8), (-13.7, -5.9, 0.4)], 0.44, cl, sub=2, seg=5); knob(B, (-0.9, -2.6, 7.2), (-0.8, -0.4, -0.5), 0.75, 0.9, ROPEC, cl, 8)
    stave(B, (-6, 4, -0.1), (-5.9, 4, 22), 0.62, 0.45, OAK, wd, 4, 6); [turned(B, [(0.55, -0.4), (0.72, 0), (0.55, 0.4)], 8, ROPEC, cl, T(-5.93, 4, z)) for z in (21.0, 16.9)]
    W = lambda u, v: (-5.5 + 9.0 * u, 4 + 0.75 * math.sin(u * 5.2) * u ** 0.6, 21.4 - 1.7 * u - 0.4 * math.sin(u * 5) - v * (4.7 - 2.5 * u)); sheet(B, W, 7, 3, lambda c, n: WH if abs((W((c.x + 5.5) / 9, 0.5)[2]) - c.z) < 0.5 else RD_, cl)
    B.finish("lib_salv_anchor_ms5", ao=0.20, top=0.24, bounce=0.05)

# ==== batch 5: hoist tower, tarped crates, scrap heap, hull rib, raid beacon, trial post =================================
@model
def lib_salv_hoist_ms5():   # x -24.80 .. 37.58, y +-21.50, z -0.08 .. 59.20 (posts at +-19; the lift runs up the middle on cables to (+-12, 0, 6); the counterweight cage at x 31; the ladder at x -21.4)
    B = Builder(); wd, mt, st, cl = mats(B, "wood", "metal", "stone", "cloth"); K[0] = 0.55; H, S = 56.0, 19.0; T1, T2, T3 = hx("#8C6440"), hx("#A87E50"), hx("#C49A66"); IR = hx("#5A636B")
    for i, (x, y) in enumerate(((-S, -S), (S, -S), (S, S), (-S, S))):
        baulk(B, (x, y, 0.8), (x, y, H), 3.1, 2.8, mul(T1, 0.95 + 0.04 * i), wd, i + 1); rbeam(B, (x, y, 1.1), (4.9, 4.9, 2.2), 0.4, IR, mt, "z", 0.25)
        for z in (15.6, 32.6): rbeam(B, (x, y, z), (3.5, 3.5, 0.9), 0.1, IR, mt, "z", 0.05); stud(B, (x, y + math.copysign(1.8, y), z), (0, y, 0), 0.5, STEEL, mt)
    for j, z in enumerate((17.4, 34.4, H - 1.4)):
        for s in (-1, 1): baulk(B, (-S - 1.8, s * S, z), (S + 1.8, s * S, z), 1.7, 1.7, mul(T2, 0.94 + 0.05 * j), wd, j * 3 + s, 2.2); baulk(B, (s * S, -S - 1.8, z - 1.7), (s * S, S + 1.8, z - 1.7), 1.7, 1.7, mul(T2, 0.98 - 0.04 * j), wd, j * 5 + s, 2.0)
    for a, b in (((-S, S + 1.7, 3), (S, S + 1.7, 32)), ((S, S + 2.3, 3), (-S, S + 2.3, 32)), ((-S - 1.7, -S, 19), (-S - 1.7, S, 32)), ((S + 1.7, -S, 19), (S + 1.7, S, 32))): strut(B, a, b, 1.5, 0.7, 0.12, T3, wd, 0.07, 0.1)
    for x, y in ((-S, -S), (S, -S), (S, S), (-S, S)): strut(B, (x * 0.97, y, H - 10), (x * 0.62, y, H - 2.4), 1.3, 1.3, 0.15, T2, wd, 0.07, 0.1)                                    # knees under the top ring
    baulk(B, (-S - 5, 0, H + 1.4), (S + 5, 0, H + 1.4), 3.8, 3.6, mul(T1, 1.05), wd, 40, 3.3)                                                                                     # the header, strapped, the great sheave in its cheeks
    for x in (-S, -6.4, 6.4, S): rbeam(B, (x, 0, H + 1.4), (1.1, 4.2, 3.7), 0.15, IR, mt, "x", 0.05)
    sheave(B, (0, -2.6, H - 3.5), (0, 1, 0), 4.2, 1.6, hx("#6C767E"), mt, 26); [prism(B, [(-1.3, H - 5.0), (1.3, H - 5.0), (1.7, H + 2.6), (-1.7, H + 2.6)], y - 0.18, y + 0.18, 0.1, IR, mt) for y in (-4.0, -1.35)]; bolt(B, (0, -4.18, H - 3.5), (0, -1, 0), 0.9, STEEL, mt)
    for s in (-1, 1): rod(B, (s * 4.0, -2.6, H - 3.8), (s * 12, 0, 6), 0.34, 5, WIRE, mt); turned(B, [(0.35, 0.9), (0.95, 0.4), (0.95, -0.6), (0.3, -1.1)][::-1], 9, IR, mt, T(s * 12, 0, 6.6))
    x = -S - 2.4                                                                                                                       # the ladder
    for s in (-1.7, 1.7): stave(B, (x, -S + s * 0.0 - s, 0), (x + 0.3, -S - s, H - 3), 0.42, 0.36, T3, wd, s, 5)
    for k in range(15): z = 2.5 + k * 3.5; rod(B, (x + 0.3 * z / H, -S - 1.8, z), (x + 0.3 * z / H, -S + 1.8, z), 0.3, 5, T2, wd)
    for z in (15.7, 32.7): strut(B, (x, -S, z), (-S - 1.2, -S, z), 0.6, 0.5, 0.05, IR, mt)
    turned(B, [(0.001, -4.0), (1.1, -3.9), (1.2, -3.4), (0.85, -3.2), (1.15, -2.1), (0.85, -1.0), (1.4, -0.8), (0.4, 0.0), (0.001, 0.1)], 13, lambda i, k: hx("#FFDA92") if k in (3, 4) else hx("#4A443C"), mt, T(S + 3.6, -1.6, H - 0.7))      # a lantern under the header's end
    cx = S + 12; IC = hx("#6A5A50")                                                                                                    # the counterweight: a riveted cage full of stone
    for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)): angle(B, (cx + a * 6.0, b * 6.0, 5.0), (cx + a * 6.0, b * 6.0, 19.0), 1.3, 0.32, IC, mt, (1, 0, 0))
    for z in (5.4, 12.0, 18.6):
        for s in (-1, 1): rbeam(B, (cx, s * 6.2, z), (13.0, 0.4, 1.1), 0.06, IC, mt, "x", 0.05); rbeam(B, (cx + s * 6.2, 0, z), (0.4, 12.2, 1.1), 0.06, IC, mt, "y", 0.05)
    for s in (-1, 1): [stud(B, (cx + e, s * 6.42, z), (0, s, 0), 0.4, STEEL, mt) for e in (-5.6, 0, 5.6) for z in (5.4, 18.6)]
    B.quad([(cx - 6, -6, 5.3), (cx + 6, -6, 5.3), (cx + 6, 6, 5.3), (cx - 6, 6, 5.3)], mul(IC, 0.7), mt)
    for k, (a, b, z, r) in enumerate(((-2.8, -2.6, 7.6, 3.1), (2.9, -2.4, 7.7, 3.0), (2.6, 2.9, 7.6, 3.1), (-2.9, 2.6, 7.8, 3.0), (-0.4, -1.8, 12.0, 3.4), (1.2, 2.0, 12.2, 3.0))): rock(B, (cx + a, b, z), (r, r * 0.92, r * 0.85), hx("#B08E6C") if k % 2 else hx("#967456"), st, k + 6, 1, 0.3, False)
    for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)): rod(B, (cx + a * 5.6, b * 5.6, 19.0), (cx, 0, 24.0), 0.24, 4, WIRE, mt)
    torus(B, (cx, 0, 24.6), 0.9, 0.28, 12, 5, STEEL, mt, axis=(0, 1, 0)); rod(B, (cx, 0, 25.4), (S + 5.4, 0, H + 0.4), 0.38, 5, WIRE, mt); sheave(B, (S + 5.2, 0, H + 0.2), (0, 1, 0), 1.5, 0.9, hx("#6C767E"), mt, 16)
    B.finish("lib_salv_hoist_ms5", ao=0.18, top=0.24, bounce=0.05)

@model
def lib_salv_tarp_ms5():   # x +-16.48, y -13.40 .. 13.50, z -0.10 .. 15.99 (two crates under a tarpaulin, 16 x 12 x 9 and 10 x 9 x 6 on it at (-3, 1), roped to four pegs)
    B = Builder(); cl, wd, mt = mats(B, "cloth", "wood", "metal"); TA, TD, TW = hx("#7F8F62"), hx("#4E5C40"), hx("#A9A878")
    def Hh(x, y):
        def box(cx, cy, hx_, hy_, h, sl): d = max(abs(x - cx) - hx_, abs(y - cy) - hy_); return h if d <= 0 else max(0.0, h - d * sl)
        d1 = box(0, 0, 8.1, 6.1, 9.4, 3.6 if max(abs(x) - 8.1, abs(y) - 6.1) > 1.2 else 5.0); d2 = box(-3, 1, 5.1, 4.6, 15.7, 6.5); return max(d1, d2)
    XS = [-14.6, -12.2, -10.2, -9.0, -8.1, -5.5, -3, -0.5, 1.9, 2.5, 3.3, 5.5, 8.0, 9.0, 10.2, 12.2, 14.6]; YS = [-11.8, -9.8, -8.2, -7.0, -6.0, -4.4, -3.6, -1, 1.5, 4, 5.5, 6.1, 7.1, 8.3, 10, 11.8]; nx, ny = len(XS) - 1, len(YS) - 1      # the grid's lines lie on the crates' edges
    def P(u, v):
        x, y = XS[round(u * nx)], YS[round(v * ny)]; z = Hh(x, y); w = max(0, 1 - abs(z - 3.6) / 4.0); g = 1.9 * x + 2.3 * y; e = max(0.0, max(abs(x) / 14.6, abs(y) / 11.8) - 0.80) / 0.20
        return (x * (1 + 0.075 * w * math.sin(g)) * (1 + 0.035 * e * math.sin(y * 1.7)), y * (1 + 0.085 * w * math.sin(g + 1)) * (1 + 0.05 * e * math.sin(x * 1.3)), max(0.12, z - 0.30 * (abs(x) in (5.5, 3, 0.5) or abs(y) in (1, 1.5)) * (z > 9) + 0.5 * e * max(0, math.sin(g * 0.8)) + 0.15 * noise.noise(Vector((x, y, 1)))))
    f0 = set(B.bm.faces); sheet(B, P, nx, ny, TA, cl); run(B, since(B, f0), lambda c: mul(mix(mix(hx("#B59C70"), TA, c.z / 3.5), TW, (c.z - 11) / 12), (1 + 0.16 * noise.noise(c * 0.22)) * (0.90 + 0.12 * math.sin(math.atan2(c.y, c.x) * 11) * (1 if 1 < c.z < 8.5 else 0))))
    def over(pts, r=0.24): rail(B, [(x, y * (1.07 if 0.5 < Hh(x, y) < 8 else 1), Hh(x, y) + 0.32) for x, y in pts], r, ROPEC, cl, 4)                       # the lashings lie over the sheet
    over([(5.5, y) for y in (-10.6, -8.2, -7.0, -6.0, 0, 6.1, 7.1, 8.3, 10.6)]); over([(-3, y) for y in (-10.6, -8.2, -7.0, -6.0, -4.4, -3.6, 1, 5.5, 6.1, 7.1, 8.3, 10.6)])
    for x, y in ((-16, -13), (16, -13), (16, 13), (-16, 13)): q = (x * 0.80, y * 0.80, 1.2); rail(B, [(math.copysign(8.3, x), math.copysign(6.2, y), 9.3), (x * 0.78, y * 0.76, 4.4), (x, y, 0.9)], 0.17, ROPEC, cl, 3); rod(B, (x * 0.985, y * 0.985, -0.1), (x * 1.01, y * 1.01, 1.9), 0.4, 5, OAKD, wd, caps=True)
    a = [Vector(P(u, v)) + Vector((0, 0, 0.0)) for u, v in ((11 / 16, 6 / 15), (12 / 16, 6 / 15), (12 / 16, 8 / 15), (11 / 16, 8 / 15))]; B.quad([tuple(q + Z * 0.25) for q in a], hx("#A06A48"), cl)                                         # a sewn patch
    for k, (y, z) in enumerate(((-9.9, 1.2), (-10.4, 2.9))): baulk(B, (7.2 + k * 0.4, y, 0.6 + k * 1.05), (15.2, y - 0.4 + k, 0.6 + k * 0.5), 1.7, 1.5, OAKL if k else OAK, wd, k + 3, 0.6)                                   # spare planks beside it
    B.finish("lib_salv_tarp_ms5", ao=0.22, top=0.24, bounce=0.05)

@model
def lib_salv_scrap_ms5():   # x -14.62 .. 15.22, y -9.93 .. 11.53, z -0.20 .. 5.75 (hull plates, a girder, a trim pipe and a cracked running light half in the sand)
    B = Builder(); ru, mt, cl = mats(B, "rusty", "metal", "cloth"); K[0] = 0.6; GU = hx("#6E7B84"); drift(B, 0, 0, 14.2, 9.6, 1.9, hx("#D8BA88"), cl, 7, 16, 4); D = Rz(0.4)
    def gird():
        for z, w in ((0.9, 3.4), (5.0, 3.8)): rbeam(B, (0, 0, z), (26, w, 0.6), 0.08, mul(GU, 1.15), ru, "x", 0.05)
        rbeam(B, (0, 0, 2.95), (26, 0.7, 3.7), 0.08, GU, ru, "x", 0.05); [spot(B, (-9.6 + k * 4.8, s * 0.37, 2.95), (0, s, 0), 1.15, INK, mt, 9) for k in range(5) for s in (-1, 1)]; [turned(B, [(1.15, 0), (1.45, 0.16), (1.6, 0)], 15, mul(GU, 1.3), mt, fr((-9.6 + k * 4.8, -0.36, 2.95), (0, -1, 0))) for k in range(5)]
        for k in range(4): prism(B, [(13.0, 0.8 + k * 1.1), (14.4 + 0.5 * (k % 2), 1.2 + k * 1.1 + 0.3 * k), (13.0, 1.7 + k * 1.1)], -0.3, 0.3, 0.05, hx("#5C4038"), mt)
    grab(B, gird, T(0, 2, -0.1) @ D @ Rx(0.12))
    for k, (x, y, z, w, h, az, tx, ty, c) in enumerate(((-8.4, -4.2, 2.2, 8.5, 10, 0.5, -1.38, 0.1, 0), (3.6, -4.9, 2.4, 9, 8.5, 2.6, -1.25, -0.12, 1), (9.0, -1.6, 2.3, 7.5, 9.5, 1.3, -1.2, 0.15, 3), (-10.0, 3.2, 2.2, 7, 9, 3.9, -1.15, 0.0, 2), (-2.0, 6.2, 2.0, 9, 8, 4.4, -1.2, 0.1, 5), (6.4, 6.9, 1.9, 7, 7, 5.2, -1.05, 0.2, 0))): grab(B, lambda: tornplate(B, w, h, k * 2.3 + 60, HULLS[c], ru, mt, 0.45, 0.9, k < 3), T(x, y, z) @ Rz(az) @ Rx(tx) @ Ry(ty) @ T(0, 0, -h * 0.45))
    pipe(B, [(-10.4, -5.6, 1.6), (-3.5, -7.2, 1.9), (3.0, -8.2, 2.3), (6.6, -8.6, 3.2), (8.4, -8.4, 4.6)], [0.8] * 5, hx("#C9983E"), mt, 7, 1); swept(B, [(-6, 1.4, 4.6), (-7.6, -1.6, 3.4), (-6.2, -4.6, 1.5), (-9.4, -7.8, 1.0)], 0.3, INK, mt, 4, 2)
    turned(B, [(1.9, 0), (1.9, 0.7), (1.5, 1.0), (1.35, 0.8), (0.9, 1.5), (0.001, 1.8)], 13, lambda i, k: GU if k < 3 else hx("#7FE6EA") if (i + k) % 5 else hx("#C8FCFC"), mt, fr((10.6, 6.6, 1.5), (0.5, -0.5, 1)))
    B.finish("lib_salv_scrap_ms5", ao=0.22, top=0.26, bounce=0.05)

@model
def lib_salv_rib_ms5():   # x -60.01 .. 58.00, y +-9.95, z -6.11 .. 27.02 (a frame of the ship standing out of the sand; also by a road: kept light)
    B = Builder(); ru, mt, cl = mats(B, "rusty", "metal", "cloth"); K[0] = 0.6; HU, GU = hx("#D2CBBC"), hx("#76848D"); Cc = lambda t: (-46 + 92 * t, 4 + math.sin(t * pi) * 22 - t * 6)
    def Fm(t): x, z = Cc(t); x2, z2 = Cc(t + 0.01); x1, z1 = Cc(t - 0.01); return T(x, 0, z) @ Ry(-math.atan2(z2 - z1, x2 - x1))
    pr = [(-3.5, 3.9), (3.5, 3.9), (3.5, 2.7), (0.8, 2.3), (0.8, -2.3), (3.5, -2.7), (3.5, -3.9), (-3.5, -3.9), (-3.5, -2.7), (-0.8, -2.3), (-0.8, 2.3), (-3.5, 2.7)]; n = 15; f0 = set(B.bm.faces)
    loft(B, [[Fm(k / n) @ Vector((0, w, d)) for w, d in pr] for k in range(n + 1)], lambda c, nn: HU, ru, s=0.04, sharp=0.6)
    for f in since(B, f0): B.facecol[f] = GU if abs(f.normal.y) > 0.8 and abs(f.calc_center_median().y) < 1.2 else HU
    B.fmul = {f: 1 + 0.18 * noise.noise(f.calc_center_median() * 0.09) - (0.28 if f.calc_center_median().x > 38 else 0) for f in since(B, f0)}
    for k in range(6):                                                                                                                 # lightening holes with rolled lips
        F = Fm((k + 0.5) / 6)
        for s in (-1, 1): turned(B, [(2.15, 0.0), (1.95, 0.28), (1.6, 0.2)], 13, mul(HU, 1.05), mt, F @ T(0, s * 0.8, 0) @ Rx(-s * pi / 2)); spot(B, F @ Vector((0, s * 0.86, 0)), F.to_3x3() @ Vector((0, s, 0)), 1.62, INK, mt, 8)
    for t in (0.17, 0.5, 0.83):                                                                                                        # bolted joints
        F = Fm(t)
        for s in (-1, 1): grab(B, lambda: (rbeam(B, (0, s * 1.15, 0), (4.2, 0.5, 4.3), 0.08, hx("#B9883C"), ru, "z", 0.05), [stud(B, (a, s * 1.41, b), (0, s, 0), 0.42, STEEL, mt) for a in (-1.4, 1.4) for b in (-1.4, 1.4)]), F)
        grab(B, lambda: rbeam(B, (0, 0, 4.1), (4.6, 7.3, 0.5), 0.1, hx("#B9883C"), ru, "x", 0.08), F)
    for k in range(15): F = Fm(0.05 + 0.06 * k); [stud(B, F @ Vector((0, s * 2.7, 3.9)), F.to_3x3() @ Z, 0.38, STEEL, mt, 4) for s in (-1, 1)]
    E_ = Fm(1.0)                                                                                                                       # the torn end: strips bent out, cable, scraps
    for k, (w, d, bx, bz) in enumerate(((-3.0, 3.3, 5.5, 2.2), (-0.6, 3.4, 7.0, -0.6), (2.6, 3.3, 4.6, 3.4), (0.0, 0.5, 5.8, -1.6), (0.0, -1.6, 4.4, 1.2), (-2.4, -3.3, 6.4, -1.4), (2.4, -3.3, 5.0, -2.2))): pipe(B, [E_ @ Vector(q) for q in ((-0.6, w, d), (bx * 0.28, w * 1.05, d + bz * 0.4 + 0.3), (bx * 0.48, w * 1.35, d + bz * 1.1 + 1.0))], [0.85, 0.7, 0.08], hx("#8A5C48") if k % 2 else HU, ru, 4, 1, sq=0.4)
    for k, (w, d) in enumerate(((0.9, 1.2), (-0.9, -0.4))): swept(B, [E_ @ Vector(q) for q in ((-3, w, d), (1.2, w * 1.5, d + 0.6), (2.6, w * 3, d + 0.4), (3.6, w * 4, d - 0.4))], 0.32, INK if k else hx("#B4483C"), mt, 4, 2)
    for k in range(5): x, y = 50 + k * 1.7, (-7.5, 5.5, -3.0, 8.0, 0.5)[k]; grab(B, lambda: tornplate(B, 2.8, 2.6, k + 80, HULLS[k], ru, mt, 0.3, 0.3, False), T(x, y, -4.9) @ Rz(k * 1.3) @ Rx(-1.35) @ T(0, 0, -1.2))
    grab(B, lambda: (drift(B, 0, 0, 14.0, 9.6, 5.0, hx("#D8BA88"), cl, 5, 14, 4)), T(-46, 0, -1.0))
    B.finish("lib_salv_rib_ms5", ao=0.16, top=0.26, bounce=0.06)

@model
def lib_raid_beacon_ms5():   # x -17.13 .. 16.34, y -14.52 .. 14.70, z -0.36 .. 40.40 (steps r 13, 10.5, 8.2 to z 4.6; the shaft to 26.6; the crystal's middle at z 36)
    B = Builder(); st, mt = mats(B, "stone", "metal"); K[0] = 0.7; rnd = random.Random(SEED5 + 91); BA, BL_, BE = hx("#4A4356"), hx("#6A6078"), hx("#2C2734"); GL, GH = hx("#A45CFF"), hx("#E8D0FF"); IRN = hx("#59606A")
    for j, (r0, r1, zt, n) in enumerate(((10.0, 13.0, 1.6, 26), (7.6, 10.4, 3.2, 21), (0.0, 8.1, 4.6, 1))):                                      # steps of basalt: six-sided columns, no two quite level
        if n == 1: loft(B, [[pol(k / 6 * tau + pi / 6, r, z) for k in range(6)] for r, z in ((8.1, 2.8), (8.1, 4.2), (7.7, 4.6))], BL_, st, s=0.06, sharp=0.4); continue
        for k in range(n):
            a = (k + 0.5 * (j % 2)) / n * tau; hexr = (r1 * 0.90) / max(abs(math.cos(((a) % (tau / 6)) - tau / 12)), 0.5) * 0.98; w = tau * hexr / n * 0.56; c = Vector((math.cos(a) * (hexr - w * 0.35), math.sin(a) * (hexr - w * 0.35), 0)); z = zt + rnd.uniform(-0.35, 0.12); col = mul(BA, rnd.uniform(0.9, 1.25))
            loft(B, [[c + Vector((math.cos(a + q / 6 * tau) * w * e, math.sin(a + q / 6 * tau) * w * e, zz)) for q in range(6)] for e, zz in ((1.0, zt - 2.0), (1.0, z - 0.22), (0.84, z))], col, st, (False, True), s=0.08, sharp=0.4)
        loft(B, [[pol(k / 12 * tau, r1 * 0.86, z) for k in range(12)] for z in (zt - 1.4, zt - 0.35)], BE, st, (False, True), s=0.06, sharp=0.4)
    for j in range(6): a = j * tau / 6 + pi / 6; c = Vector(pol(a, 7.12, 3.72)); d = Vector(pol(a, 1, 0)); prism_ = [(-2.2, -0.28), (2.2, -0.28), (2.5, 0), (2.2, 0.28), (-2.2, 0.28), (-2.5, 0)]; F = T(*c) @ Rz(a + pi / 2); f = B.bm.faces.new([B.bm.verts.new(F @ Vector((x, -0.06, z))) for x, z in prism_]); paint(B, [f], GL, mt)      # light in the joints of the top step
    sec = lambda r, z, tw=0: [Vector((math.cos(q) * r * e, math.sin(q) * r * e, z)) for k in range(4) for q, e in ((k * pi / 2 + pi / 4 - 0.16 + tw, 0.95), (k * pi / 2 + pi / 4 + 0.16 + tw, 0.95))]
    f0 = set(B.bm.faces); loft(B, [sec(5.0, 4.4), sec(5.0, 5.4), sec(4.3, 6.2), sec(3.7, 13.0), sec(3.15, 20.0), sec(2.75, 25.2), sec(3.3, 25.9), sec(3.3, 26.6)], BA, st, s=0.07, sharp=0.35); run(B, since(B, f0), lambda c: mul(mix(BA, BL_, (c.z - 5) / 22), 1 + 0.22 * noise.noise(c * 0.35)))
    for j in range(4):                                                                                                                 # a cut seam up each face, its runes alight
        am = j * pi / 2; R_ = lambda z: (4.3 - 1.55 * (z - 6.2) / 19.0) * 0.95 * math.cos(pi / 4 - 0.16)
        def G(u, z, o=0.07): return Rz(am) @ Vector((R_(z) + o, u, z))
        for u0, u1, za, zb, c in ((-0.42, -0.30, 7.0, 24.6, GL), (0.30, 0.42, 7.0, 24.6, GL)): f = B.bm.faces.new([B.bm.verts.new(q) for q in (G(u0, za), G(u1, za), G(u1, zb), G(u0, zb))]); paint(B, [f], c, mt)
        for t in range(5):
            z = 8.6 + t * 3.4; g = ((0, 1.2), (0.95, 0.2), (0, -0.8), (-0.95, 0.2)) if (t + j) % 3 == 0 else ((-0.9, 0.9), (0.9, 0.9), (0, -0.9)) if (t + j) % 3 == 1 else ((-0.8, -0.8), (0.8, -0.8), (0.8, 0.0), (-0.8, 0.8)); f = B.bm.faces.new([B.bm.verts.new(G(u * 1.05, z + v * 1.05, 0.13)) for u, v in g[::(1 if t % 1 == 0 else -1)]]); f.normal_update()
            if f.normal.dot(Rz(am) @ Vector((1, 0, 0))) < 0: f.normal_flip()
            paint(B, [f], GH, mt)
    for j in range(4):                                                                                                                 # the iron cradle: claws forged round the crystal
        a = j * pi / 2 + pi / 4; pipe(B, [pol(a, 2.3, 25.6), pol(a, 3.9, 27.6), pol(a, 4.6, 31.0), pol(a, 3.9, 35.0), pol(a, 2.2, 37.6), pol(a, 1.7, 38.8)], [0.85, 0.7, 0.55, 0.48, 0.34, 0.06], IRN, mt, 6, 2); ball(B, pol(a, 2.9, 26.4), (0.95, 0.95, 0.8), mul(IRN, 0.8), mt, 9); stud(B, pol(a, 5.2, 31.0), pol(a, 1, 0), 0.4, GL, mt, 6)
    torus(B, (0, 0, 32.2), 4.35, 0.36, 26, 5, mul(IRN, 0.85), mt); torus(B, (0, 0, 32.2), 3.85, 0.16, 26, 4, GL, mt)
    LO, HI = hx("#6A28C8"), hx("#B878FF"); quartz(B, (0, 0, 34.0), (0.03, 0.02, 1), 1.95, 6.4, mt, 4, HI, HI, GH, 6, 0.7); quartz(B, (0, 0, 34.4), (0.02, 0.03, -1), 1.95, 5.0, mt, 4, HI, LO, LO, 6, 0.7)
    for x, y, z, h in ((2.7, -0.6, 34.6, 2.6), (-2.3, 1.2, 37.2, 2.2), (-0.6, -2.7, 32.9, 1.9)): quartz(B, (x, y, z), (0.2, 0.1, 1), 0.55, h * 0.6, mt, int(z), HI, HI, GH, 5); quartz(B, (x, y, z + 0.1), (-0.2, -0.1, -1), 0.55, h * 0.5, mt, int(z), HI, LO, LO, 5)
    for k in range(10): a = k * 0.63 + 0.2; r = 14.2 + 1.8 * (k % 3) * 0.6; quartz(B, (math.cos(a) * r, math.sin(a) * r * 0.83, -0.25), (math.cos(a) * 0.5, math.sin(a) * 0.5, 1), 0.5 + 0.12 * (k % 3), 1.9 + 0.5 * (k % 4), mt, k + 50, BE, LO, GL, 5)
    B.finish("lib_raid_beacon_ms5", ao=0.14, top=0.24, bounce=0.06)

@model
def lib_rb1_trial_post_ms5():   # the old bounds are kept; a chequered flag board on a striped post (stands by the time trial's track)
    B = Builder(); mt, wd, st = mats(B, "metal", "wood", "stone"); K[0] = 0.8; RE, WH, BK = hx("#C8372C"), hx("#F2EDE0"), hx("#26262A")
    stack(B, [(2.5, 2.5, 0.5, 0), (2.5, 2.5, 0.5, 0.7), (2.1, 2.1, 0.5, 1.05)], hx("#9A948A"), st, 1); turned(B, [(1.5, 1.0), (1.5, 1.5), (0.95, 1.7)], 14, hx("#59626A"), mt, ID); [bolt(B, (x, y, 1.05), (0, 0, 1), 0.34, STEEL, mt) for x in (-1.6, 1.6) for y in (-1.6, 1.6)]
    turned(B, [(0.82, 1.6 + k * 2.8) for k in range(9)], 14, lambda i, k: RE if k % 2 else WH, mt, ID); turned(B, [(1.05, 23.8), (1.05, 24.6), (0.8, 25.0), (1.25, 25.6), (1.35, 26.3), (0.9, 27.1), (0.001, 27.4)], 14, lambda i, k: hx("#4A525A") if k < 2 else BRASS, mt, ID)
    P = lambda u, v: (0.9 + 10.5 * u, -0.05 + 0.32 * math.sin(u * 5.5) * u, 26.1 - 5.3 * v - 0.25 * math.sin(u * 5.5))
    sheet(B, lambda u, v: P(u, 1 - v), 6, 4, lambda c, n: WH if (int((c.x - 0.9) / 1.75) + int((26.4 - c.z) / 1.33)) % 2 == 0 else BK, mt)
    rail(B, [P(k / 6, 0) for k in range(7)], 0.2, hx("#59626A"), mt, 4); rail(B, [P(k / 6, 1) for k in range(7)], 0.2, hx("#59626A"), mt, 4); [torus(B, (0, 0, z), 0.95, 0.2, 12, 4, hx("#59626A"), mt) for z in (23.4, 21.0)]
    B.finish("lib_rb1_trial_post_ms5", ao=0.20, top=0.22, bounce=0.05)

# ==== batch 6: the outpost's mining rocks (each under 700 triangles and 64 KB: tests/colosseum_build9_test) ===============
def onto(B, c, d, sink=0.0):
    """the place where a ray from outside towards c meets what is built so far (nothing may float beside a rock)"""
    from mathutils.bvhtree import BVHTree
    B.bm.verts.ensure_lookup_table(); B.bm.faces.ensure_lookup_table(); t = BVHTree.FromBMesh(B.bm); c, d = Vector(c), Vector(d).normalized(); h = t.ray_cast(c + d * 60, -d); return ((h[0] if h[0] else c) - d * sink, d)
def crag(B, c, s, col, mi, seed, sub=3, seam=None, lie=(0.35, 0.2, 1.0), at=(0.0,), wide=0.5, blot=None):
    """a weathered block with bedding ledges; seam = the colour of a band of ore running through it at the heights `at` along `lie`"""
    fs = rock(B, c, s, col, mi, seed, sub, 0.42); mine = {v for f in fs for v in f.verts}; n = Vector(lie).normalized(); C_ = Vector(c)
    for v in mine:
        q = (v.co - C_).dot(n); v.co += Vector((v.co.x - c[0], v.co.y - c[1], 0)) * 0.055 * math.sin(q * 1.9 + seed)
    for v in mine:
        if v.co.z < c[2] - 0.40 * s[2]: v.co.z = min(v.co.z, -0.05)                                                                    # it sits in the ground
    for f in fs: f.normal_update(); f.smooth = False
    def tone(p):
        q = (p - C_).dot(n) + 0.8 * noise.noise(p * 0.32 + Vector((seed, 0, 0))); k = mul(col, 0.80 + 0.14 * math.sin(q * 1.9 + seed) + 0.20 * noise.noise(p * 0.25) + 0.022 * p.z)
        for a in at:
            if seam and abs(q - a) < wide: k = mix(seam, k, abs(q - a) / wide * 0.9)
        if blot: k = mix(k, blot, 1.7 * (math.sin(p.x * 0.52 + p.z * 0.40 - p.y * 0.12 + seed + 2.2 * noise.noise(p * 0.2)) - 0.45))            # rust running down the ore body
        return k
    run(B, fs, tone); return fs
def lit(B, mt, k=1.32):
    """the crystals catch more light than the stone they grow from"""
    for f in B.bm.faces:
        if f.material_index == mt: B.fmul[f] = (0.45 + 0.55 * B.fmul.get(f, 1.0)) * k
def vein(name, S, rk, lo, hi, tp, glow):
    B = Builder(); st, mt = mats(B, "stone", "metal"); DK = mix(rk, lo, 0.35)
    crag(B, (-0.2 * S, 1.2 * S, 3.6 * S), (7.9 * S, 7.5 * S, 5.6 * S), rk, st, 4, 3, mix(rk, hi, 0.75), at=(-1.4 * S, 2.6 * S), wide=0.85 * S); crag(B, (5.0 * S, -4.0 * S, 1.8 * S), (3.9 * S, 3.4 * S, 3.0 * S), mul(rk, 0.92), st, 9, 2, mix(rk, hi, 0.6), at=(0.4 * S,), wide=0.6 * S); crag(B, (-6.2 * S, -4.2 * S, 0.9 * S), (2.4 * S, 2.1 * S, 1.7 * S), mul(rk, 1.05), st, 6, 1)
    G = ((0.4, 0.4, 7.6, 0.06, -0.05, 1.45, 6.3), (-1.4, -0.4, 7.2, -0.40, -0.18, 1.0, 4.2), (1.9, 1.3, 7.2, 0.48, 0.25, 0.9, 3.6), (0.3, -1.6, 7.0, 0.05, -0.62, 0.75, 2.9), (-6.6, 0.6, 4.6, -1.0, 0.05, 0.85, 2.0), (-6.4, -1.2, 3.6, -1.0, -0.5, 0.65, 1.7), (6.2, 2.6, 4.4, 1.0, 0.25, 0.95, 3.5), (2.6, -5.6, 3.6, 0.15, -1.0, 1.0, 3.0), (3.7, -5.7, 2.9, 0.6, -1.0, 0.65, 2.2))
    for k, (x, y, z, dx, dy, r, h) in enumerate(G): quartz(B, (x * S, y * S, z * S) if k < 4 else onto(B, (x * 0.35 * S, y * 0.35 * S, z * S), (x, y, 0.25), 0.7 * S)[0], (dx, dy, 1.0 if k < 4 else 0.35), r * S, h * S, mt, k + 13, lo, hi, tp, 6 if k in (0, 7) else 5, 0.7)
    for k in range(2): a = 3.9 + k * 1.5; quartz(B, (math.cos(a) * 7.6 * S, math.sin(a) * 6.6 * S, 0.2), (math.cos(a), math.sin(a), 0.6), 0.45 * S, 1.6 * S, mt, k + 40, lo, hi, tp, 4)
    lit(B, mt); B.finish(name, ao=0.14, top=0.26, bounce=glow)
SLATE = hx("#6E6468"); EM, DI, STR_ = (hx("#0C7A48"), hx("#35D888"), hx("#CFFFE0")), (hx("#7FB4CC"), hx("#DDF6FF"), hx("#FFFFFF")), (hx("#9A58C8"), hx("#F0A8FF"), hx("#FFF0FF"))
@model
def lib_vein_emerald_ms5(): vein("lib_vein_emerald_ms5", 1.0, SLATE, *EM, 0.10)         # x -9.19 .. 9.51, y -8.06 .. 8.75, z -0.05 .. 13.88
@model
def lib_vein_diamond_ms5(): vein("lib_vein_diamond_ms5", 1.0, SLATE, *DI, 0.10)
@model
def lib_vein_star_ms5(): vein("lib_vein_star_ms5", 1.0, SLATE, *STR_, 0.10)
@model
def lib_emerald_vein_ms5(): vein("lib_emerald_vein_ms5", 1.35, SLATE, *EM, 0.10)        # x -12.41 .. 12.85, y -10.88 .. 11.82, z -0.05 .. 18.74
@model
def lib_diamond_vein_ms5(): vein("lib_diamond_vein_ms5", 1.35, SLATE, *DI, 0.10)
@model
def lib_star_vein_ms5(): vein("lib_star_vein_ms5", 1.35, SLATE, *STR_, 0.10)
def nuggets(B, L, col, mt):
    P = [((x, y, z) if z < 1 else onto(B, (x * 0.25, y * 0.25, min(z, 5.0)), (x * 0.75, y * 0.75, z - min(z, 5.0) + 0.3), r * 0.25)[0]) for x, y, z, r in L]
    for k, ((x, y, z), r) in enumerate(zip(P, [q[3] * 1.15 for q in L])): fs = rock(B, (x, y, z), (r, r * 0.9, r * 0.85), lambda c, n: mul(col, 0.95 + 0.3 * n.z), mt, k * 2 + 3, 1, 0.45, False)
def orerock(name, k_, rk, seam, nug, L, body):
    B = Builder(); st, mt = mats(B, "stone", "metal")
    for i, (c, s, sub, at) in enumerate(body): crag(B, c, s, mul(rk, 1 - 0.05 * i), st, i * 3 + k_, sub, seam, at=at, wide=1.2, blot=mul(seam, 0.80))
    nuggets(B, L, nug, mt); B.finish(name, ao=0.22, top=0.26, bounce=0.05)
RUSTR, OREM, OREG = hx("#8C6A58"), hx("#C8602C"), hx("#D8996C")
@model
def lib_ore_rock_ob1_ms5(): orerock("lib_ore_rock_ob1_ms5", 5, RUSTR, OREM, OREG, ((-6.4, -3.6, 5.6, 1.0), (-4.6, -5.0, 7.0, 0.8), (2.6, -6.0, 5.0, 1.1), (4.2, -5.2, 6.6, 0.7), (-0.6, -6.2, 3.0, 0.8), (6.8, 2.8, 6.0, 0.9), (-8.0, 1.0, 4.4, 0.9), (0.6, 1.0, 10.4, 0.9), (-7.4, -5.4, 0.6, 0.9)), (((-0.8, -0.2, 4.2), (9.0, 7.4, 6.2), 3, (-1.8, 2.4)), ((7.0, -3.0, 1.9), (4.0, 3.8, 3.2), 2, (0.4,)), ((-6.6, 4.4, 1.6), (3.2, 2.9, 2.6), 2, (0.2,))))      # x -10.43 .. 11.29, y -8.76 .. 7.93, z -0.03 .. 11.24
@model
def lib_ore_rock_ob3_ms5(): orerock("lib_ore_rock_ob3_ms5", 8, RUSTR, OREM, OREG, ((-5.6, -3.6, 5.4, 1.0), (-3.6, -5.0, 6.8, 0.8), (3.0, -5.8, 4.8, 1.1), (4.4, -4.8, 6.2, 0.7), (0.0, -6.0, 2.8, 0.8), (6.2, 2.6, 5.6, 0.9), (-7.2, 1.2, 4.0, 0.9), (0.6, 0.8, 9.8, 0.9), (-6.6, -5.0, 0.6, 0.9)), (((-0.6, 0.0, 4.4), (8.0, 7.0, 6.1), 3, (-1.8, 2.2)), ((6.6, -3.4, 1.8), (3.8, 3.5, 3.0), 2, (0.4,)), ((-5.8, 4.2, 1.5), (3.0, 2.8, 2.4), 2, (0.2,))))      # x -9.15 .. 10.60, y -8.02 .. 7.60, z -0.05 .. 10.58
@model
def lib_ore_rich_ms5(): orerock("lib_ore_rich_ms5", 11, hx("#8E6250"), hx("#E0702C"), hx("#F2A868"), ((-3.6, -6.2, 8.4, 1.3), (-1.4, -7.0, 6.2, 1.1), (3.4, -6.0, 9.6, 1.2), (4.6, -6.0, 6.6, 0.9), (0.4, -5.4, 11.6, 1.0), (6.6, 1.6, 8.6, 1.2), (-6.6, 1.4, 9.0, 1.1), (0.8, 0.4, 15.0, 1.1), (-8.6, -6.6, 0.8, 1.2), (1.6, -10.0, 0.7, 1.1)), (((0.2, -0.4, 7.1), (8.2, 7.4, 8.9), 3, (-3.6, 0.6, 4.6)), ((7.3, -3.6, 2.4), (4.1, 4.2, 4.2), 2, (0.6,)), ((-7.6, -2.6, 2.3), (4.0, 4.0, 4.0), 2, (0.4,))))      # x -11.29 .. 12.31, y -11.34 .. 8.05, z -0.03 .. 15.96
@model
def lib_coal_seam_ms5():   # x -11.88 .. 10.81, y -10.53 .. 8.11, z -0.05 .. 11.21
    B = Builder(); st, mt = mats(B, "stone", "metal"); CO, CL = hx("#26272C"), hx("#4A4E58")
    crag(B, (-0.6, 0.6, 4.2), (9.6, 7.4, 6.2), hx("#8A7462"), st, 7, 3, CO, at=(-1.0, -0.2, 0.6), wide=1.1); crag(B, (6.8, -2.4, 1.6), (3.9, 3.6, 3.0), hx("#7E6A5A"), st, 3, 2, CO, at=(0.2,), wide=0.8)
    for k in range(10): a = 3.35 + k * 0.28; r = 7.6 + 1.5 * (k % 2); q = 0.95 + 0.55 * ((k * 7) % 5) / 4; f = rock(B, (math.cos(a) * r * 1.12 - 0.4, math.sin(a) * r, q * 0.72), (q * 1.25, q, q), lambda c, n: mix(CO, CL, 0.5 + 0.7 * n.z), mt, k + 2, 1, 0.5, False); [setattr(e, "smooth", False) for e in f]
    for k, (x, y, z, r) in enumerate(((-5.6, -4.8, 3.8, 1.5), (-2.8, -6.2, 3.4, 1.6), (0.6, -6.6, 3.2, 1.5), (3.4, -5.6, 4.0, 1.3), (-7.6, -2.0, 4.4, 1.3))): f = rock(B, onto(B, (x * 0.3, y * 0.3, z), (x, y, 0.1), 0.5)[0], (r * 1.2, r, r), lambda c, n: mix(CO, CL, 0.5 + 0.7 * n.z), mt, k + 31, 1, 0.5, False); [setattr(e, "smooth", False) for e in f]
    B.finish("lib_coal_seam_ms5", ao=0.18, top=0.28, bounce=0.05)
@model
def lib_quartz_ms5():   # x -9.47 .. 9.35, y -7.47 .. 8.66, z -0.03 .. 15.15
    B = Builder(); st, mt = mats(B, "stone", "metal"); LO, HI, TI = hx("#B8BCC8"), hx("#F2F4FA"), hx("#FFFFFF")
    crag(B, (-0.8, 1.4, 3.4), (7.8, 6.9, 5.0), hx("#D2CDC6"), st, 12, 3, hx("#F6F4F0"), at=(-1.0, 1.8), wide=0.9); crag(B, (5.4, -4.2, 1.5), (3.6, 3.3, 2.6), hx("#C4C0BA"), st, 5, 2, hx("#F6F4F0"), at=(0.2,), wide=0.6)
    for k, (x, y, z, dx, dy, dz, r, h) in enumerate(((0.2, 0.4, 6.6, 0.04, 0.02, 1, 1.7, 8.5), (-1.8, -0.2, 6.4, -0.36, -0.1, 1, 1.2, 5.6), (1.9, 1.2, 6.2, 0.42, 0.2, 1, 1.05, 4.8), (0.4, -1.8, 6.0, 0.08, -0.55, 1, 0.9, 3.6), (-6.4, 0.4, 4.0, -1, 0.0, 0.5, 0.9, 1.9), (3.2, -5.0, 2.8, 0.2, -1, 0.5, 1.05, 2.6), (5.9, 3.0, 3.6, 1, 0.3, 0.5, 0.9, 3.0), (-3.6, -5.2, 2.4, -0.4, -1, 0.5, 0.8, 2.2))): quartz(B, (x, y, z) if k < 4 else onto(B, (x * 0.35, y * 0.35, z), (x, y, 0.2), 0.8)[0], (dx, dy, dz), r, h, mt, k + 21, LO, HI, TI, 6 if k in (0, 1, 5) else 5, 0.7)
    lit(B, mt); B.finish("lib_quartz_ms5", ao=0.10, top=0.24, bounce=0.14)

# ==== more batches above this line ======================================================================================
for _n, _r in (("lib_gl_cage_ms5", 0.40), ("lib_cr_track_wheels_ms5", 0.40), ("lib_salv_mast_ms5", 0.40), ("lib_rs_tent_ms5", 0.42), ("lib_salv_tent_ms5", 0.45), ("lib_salv_tentb_ms5", 0.42), ("lib_salv_stack_ms5", 0.45), ("lib_salv_nest_ms5", 0.42), ("lib_salv_nestb_ms5", 0.50), ("lib_laundry_line_ms5", 0.42), ("lib_salv_lanterns_ms5", 0.42), ("lib_salv_hoist_ms5", 0.42), ("lib_raid_beacon_ms5", 0.42)): farther(_n, _r)
# ---- run ---------------------------------------------------------------------------------------------------------------
if __name__ == "__main__":
    for name, fn in MODELS.items():
        if ONLY and name not in ONLY: continue
        reset(); K[0] = 1.0; fn(); p, tris = export(name); print("TRIS", name, tris, os.path.getsize(p) // 1024)
    print("DONE")
