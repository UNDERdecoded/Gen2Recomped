# COLOSSEUM+ asset library (MS4, 2026-12-31; user: "keep the model agents going until all of the lower detailed objects are done as well"):
# the fourth set of plain pieces RE-MADE - ORIGINAL models (no disc data, no game art; every shape and texture generated here, seeded).
# Same origin, footprint, height, facing as the ones they stand in for (the comment at each function = the old bounds, front -Y).
#   blender.exe -b --factory-startup --python make_library_models_ms4.py -- <outdir> [name,name,...]
# Helpers = make_library_models_ms3.py's, the shared near white pictures = make_library_models_mi1.py's (equal bytes = one image in the TexCache).
import os, sys
_h10 = os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(_h10, "make_library_models_ms3.py"), encoding="utf-8").read().split("\n# ---- run ---")[0])
MODELS.clear(); SEED4 = 9701
LIME, LIMED, SEAB, SEAD, TERRA, SOIL = hx("#FFFBF1"), hx("#EADFCB"), hx("#3F7CBC"), hx("#2C5A90"), hx("#C8714B"), hx("#4A3828")
LEAF = (hx("#5C8C3E"), hx("#7CAC4E"), hx("#476F30")); PETAL = (hx("#E2484A"), hx("#F07CA4"), hx("#F2C850"), hx("#F8F2EE"))


# ---- helpers -----------------------------------------------------------------------------------------------------------
def farther(name, ratio):
    base = MODELS[name]
    def go():
        base(); ob = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]; bpy.context.view_layer.objects.active = ob; ob.select_set(True); m = ob.modifiers.new("far", "DECIMATE"); m.ratio = ratio; bpy.ops.object.modifier_apply(modifier="far")
    go.__name__ = name; MODELS[name.replace("_ms4", "_lod_ms4")] = go
def finish4(self, name, ao=0.45, top=0.25, sun=(0.35, -0.45, 0.82), bounce=0.0):
    """Builder.finish with one addition: a corner listed in self.vcol has its own colour, so a run of colour has no steps"""
    bm = self.bm; bm.normal_update(); zs = [v.co.z for v in bm.verts]; z0, span = min(zs), max(1e-3, max(zs) - min(zs)); sv = Vector(sun).normalized(); vc = getattr(self, "vcol", {}); crev = {}
    for v in bm.verts:
        q = [(e.other_vert(v).co - v.co) for e in v.link_edges]; crev[v] = sum(max(0.0, d.normalized().dot(v.normal)) for d in q if d.length > 1e-6) / max(1, sum(d.length > 1e-6 for d in q))
    for f in bm.faces:
        fb = self.facecol.get(f, (1, 1, 1, 1))
        for l in f.loops:
            v = l.vert; base = vc.get((round(v.co.x, 3), round(v.co.y, 3), round(v.co.z, 3)), fb); occ = (1.0 - ao * (1.0 - (v.co.z - z0) / span) ** 1.6) * (1.0 - 0.35 * crev[v]); m = f.normal if f.smooth is False else v.normal; li = 0.62 + top * max(0.0, m.z) + 0.28 * max(0.0, m.dot(sv)) + bounce
            l[self.col] = tuple(max(0.0, min(1.0, base[k] * occ * li)) for k in range(3)) + (fb[3],)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob); [me.materials.append(m) for m in self.mats]; return ob
Builder.finish = finish4
def run(B, fs, fn):
    """gives every corner of the faces its own colour: fn(place)"""
    if not hasattr(B, "vcol"): B.vcol = {}
    for f in fs:
        for v in f.verts: B.vcol[(round(v.co.x, 3), round(v.co.y, 3), round(v.co.z, 3))] = fn(v.co)                # (by place: the vertex objects do not outlive a removal)
def leaf(B, p, d, n, L, W, col, mi, droop=0.25):
    """a leaf folded along its midrib: from p along d, its upper side towards n"""
    p, d, n = Vector(p), Vector(d).normalized(), Vector(n); s = d.cross(n)
    if s.length < 1e-4: s = d.orthogonal()
    s.normalize(); n = s.cross(d).normalized(); a, m, t = [B.bm.verts.new(q) for q in (p, p + d * L * 0.5 - n * L * 0.06, p + d * L - n * L * droop)]
    for k, c in ((1, 1.0), (-1, 0.84)):
        w = B.bm.verts.new(p + d * L * 0.42 + s * k * W / 2 + n * L * 0.08); f = B.bm.faces.new([a, w, t] if k < 0 else [a, t, w]); f.normal_update()
        if f.normal.dot(n) < 0: f.normal_flip()
        f.material_index = mi; B.facecol[f] = mul(col, c)
    B.bm.verts.remove(m)
def foliage(B, c, r, n, mi, rnd, size=0.42, heart=0.72, low=-0.2, cols=LEAF):
    """a leafy clump: a dark heart with leaves standing off it, paler at the top"""
    c = Vector(c); r = Vector(r)
    if heart: B.blob(c, tuple(r * heart), 1, 1.0, mul(cols[2], 0.62), mi, rnd, amp=0.25, flat_bottom=False)
    for i in range(n):
        z = rnd.uniform(low, 1); a = i * 2.39996 + rnd.uniform(-0.3, 0.3); q = math.sqrt(max(0, 1 - z * z)); d = Vector((math.cos(a) * q, math.sin(a) * q, z))
        p = c + Vector((d.x * r.x, d.y * r.y, d.z * r.z)) * rnd.uniform(0.62, 0.9); L = size * max(r) * rnd.uniform(0.75, 1.2); o = (d + Vector((rnd.uniform(-0.5, 0.5), rnd.uniform(-0.5, 0.5), rnd.uniform(-0.3, 0.4)))).normalized()
        leaf(B, p, o, (d + Z * 0.9), L, L * 0.62, mul(cols[i % 3], 0.80 + 0.22 * (z + 0.2)), mi)
def bloom(B, p, d, r, col, mi, n=5, eye=hx("#F0C040")):
    """an open flower: petals round an eye, facing d"""
    F = fr(p, d); o = [B.bm.verts.new(F @ Vector((0, 0, -r * 0.35)))]
    for k in range(n):
        a = k / n * tau; w = tau / n * 0.46; P = [F @ Vector((math.cos(a + q) * r * e, math.sin(a + q) * r * e, h * r)) for q, e, h in ((-w, 0.72, 0.18), (0, 1.08, 0.10), (w, 0.72, 0.18))]
        f = B.bm.faces.new([o[0]] + [B.bm.verts.new(q) for q in P]); f.material_index = mi; B.facecol[f] = mul(col, 0.90 + 0.12 * (k % 2))
    f = B.bm.faces.new([B.bm.verts.new(F @ Vector((math.cos(k / 4 * tau) * r * 0.26, math.sin(k / 4 * tau) * r * 0.26, r * 0.14))) for k in range(4)]); f.material_index = mi; B.facecol[f] = eye
def acrossx(B, pts, x0, x1, ch, col, mi, uv=0.03): grab(B, lambda: prism(B, pts, x0, x1, ch, col, mi, uv), SW)      # a plate cut in the Y / Z plane, x0 .. x1 thick
def vine(B, pts, n, mi, rnd, r=0.07, L=0.8, out=(0, -1, 0)):
    """a hanging runner with leaves either side"""
    P = [Vector(p) for p in pts]; rail(B, P, r, LEAF[2], mi, 3); o = Vector(out)
    for k in range(n):
        t = (k + 0.5) / n * (len(P) - 1); i = min(int(t), len(P) - 2); p = P[i].lerp(P[i + 1], t - i); d = (P[i + 1] - P[i]).normalized(); s = d.cross(o).normalized() * (1 if k % 2 else -1)
        leaf(B, p, s + d * 0.6 + o * 0.35, o + Z * 0.4, L * rnd.uniform(0.75, 1.15), L * 0.62, LEAF[k % 3], mi, 0.15)
def scroll(c, r, a0, turns, n=9, inner=0.3, sy=1): return [(c[0] + math.cos(a0 + sy * k / n * turns * tau) * r * (1 - (1 - inner) * k / n), c[1] + math.sin(a0 + sy * k / n * turns * tau) * r * (1 - (1 - inner) * k / n)) for k in range(n + 1)]
def limed(seed, base=LIME, low=0.86, z0=0.0, z1=10.0):
    """old whitewash: clouded, a little warmer and greyer towards the foot, streaked"""
    def f(c, n):
        g = 0.965 + 0.06 * noise.noise(Vector((c.x * 0.4 + seed, c.y * 0.4, c.z * 0.3))); t = max(0, min(1, (c.z - z0) / (z1 - z0))); g *= low + (1 - low) * t; return (min(1, base[0] * g), min(1, base[1] * g * (0.985 + 0.015 * t)), min(1, base[2] * g * (0.95 + 0.05 * t)), 1)
    return f


# ==== batch 1: the white town ===========================================================================================
@model
def lib_wt_balcony_ms4():   # x +-12.24, y -7.27 .. 0.20, z -4.90 .. 8.68 (floor 1.2; the wall behind at y 0)
    B = Builder(); st, mt, wd, cl = mats(B, "stone", "metal", "wood", "cloth"); rnd = random.Random(SEED4 + 1); IRB = SEAB
    lm = limed(3, LIME, 0.93, -5, 1); lw = mt
    def slab(rows):
        R = []
        for q, z in rows:                                                                                                              # a moulded nosing on three sides, straight against the wall
            P = [(-12.1 + q, 0.15)] + [(-12.1 + q + 0.5 - math.cos(a) * 0.5, -7.1 + q + 0.5 - math.sin(a) * 0.5) for a in (0, pi / 4, pi / 2)] + [(-4, -7.1 + q), (4, -7.1 + q)] + [(12.1 - q - 0.5 + math.sin(a) * 0.5, -7.1 + q + 0.5 - math.cos(a) * 0.5) for a in (0, pi / 4, pi / 2)] + [(12.1 - q, 0.15)]
            R.append([(x, y, z) for x, y in P])
        loft(B, R, lm, lw, s=0.05, sharp=0.7)
    slab([(0.75, -0.55), (0.65, -0.15), (0.2, 0.05), (0.0, 0.3), (0.0, 0.72), (0.18, 0.9), (0.18, 1.12), (0.3, 1.2)])
    for i in range(8):                                                                                                                 # the floor: glazed tiles in two blues and cream, one cracked away
        for j in range(3):
            if (i, j) == (1, 0): continue
            x, y = -10.15 + i * 2.9, -1.35 - j * 2.0; c = mul((SEAB, hx("#EADFC8"), hx("#7FB0D8"))[(i + j * 2) % 3], rnd.uniform(0.86, 1.02)); h = 1.24 + rnd.uniform(0, 0.03)
            B.quad([(x - 1.38, y - 0.94, h), (x + 1.38, y - 0.94, h), (x + 1.38, y + 0.94, h), (x - 1.38, y + 0.94, h)], c, st)
    for x in (-9.6, 0, 9.6):                                                                                                            # scrolled corbels
        prof = [(0.1, -0.5), (-6.0, -0.5), (-6.25, -0.9), (-6.05, -1.45), (-5.5, -1.75), (-4.9, -1.65), (-4.3, -1.75), (-3.3, -2.3), (-2.5, -3.2), (-2.1, -4.0), (-1.6, -4.5), (-0.9, -4.75), (0.1, -4.9)]
        acrossx(B, prof, x - 0.95, x + 0.95, 0.16, lm, lw, 0.05)
        for s in (-1, 1): turned(B, [(0.62, 0), (0.62, 0.12), (0.40, 0.2), (0.001, 0.14)], 9, LIMED, st, fr((x + s * 0.93, -5.45, -1.1), (s, 0, 0))); turned(B, [(0.5, 0), (0.5, 0.12), (0.3, 0.2), (0.001, 0.14)], 8, LIMED, st, fr((x + s * 0.93, -1.25, -3.95), (s, 0, 0)))
    Y, X = -6.35, 11.35
    def bal(p, o):                                                                                                                      # a bellied iron baluster with a knuckle
        o = Vector(o); p = Vector(p); rail(B, [p, p + o * 0.75 + Z * 1.0, p + o * 0.82 + Z * 1.9, p + o * 0.2 + Z * 3.6, p + Z * 6.0], 0.17, IRB, mt, 4); turned(B, [(0.17, -0.3), (0.33, 0), (0.17, 0.3)], 5, mul(IRB, 1.2), mt, T(*(p + o * 0.2 + Z * 3.6)))
    n = 12
    for k in range(n): bal((-X + (k + 1) * 2 * X / (n + 1), Y, 1.75), (0, -1, 0))
    for s in (-1, 1):
        for k in range(3): bal((s * X, -1.1 - k * 1.65, 1.75), (s, 0, 0))
        for y, h in ((Y, 8.3), (-0.3, 8.3)):                                                                                           # posts with a turned finial
            turned(B, [(0.5, 1.15), (0.5, 1.6), (0.32, 1.8), (0.32, 7.2), (0.42, 7.4)], 8, mul(IRB, 0.86), mt, T(s * X, y, 0))
    for a, b in (((-X, Y), (X, Y)), ((-X, Y), (-X, -0.1)), ((X, Y), (X, -0.1))):
        m = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2); L = abs(a[0] - b[0]) + abs(a[1] - b[1]); ax = "x" if a[1] == b[1] else "y"; sz = lambda w, h: (L + (0.5 if ax == "x" else 0), w, h) if ax == "x" else (w, L, h)
        rbeam(B, (m[0], m[1], 1.72), sz(0.42, 0.24), 0.06, mul(IRB, 0.86), mt, ax, 0.05); rbeam(B, (m[0], m[1], 7.62), sz(0.42, 0.24), 0.06, mul(IRB, 0.86), mt, ax, 0.05)
        prof = [(-0.62, 7.75), (0.62, 7.75), (0.70, 8.1), (0.52, 8.42), (0.0, 8.55), (-0.52, 8.42), (-0.70, 8.1)]                              # the hand rail: moulded wood, painted white, rubbed on top
        if ax == "x": rows = [[(t, m[1] + p, z) for p, z in prof] for t in (-X - 0.85, -4, 4, X + 0.85)]
        else: rows = [[(m[0] + p, t, z) for p, z in prof] for t in (Y + 0.7, -3.2, 0.1)]
        loft(B, rows, lambda c, q: mul(LIME, 0.99) if q.z < 0.6 else hx("#E2D2B0"), wd, s=0.05, sharp=0.7)
    for s in (-1, 1): ball(B, (s * X, Y, 8.55), (0.5, 0.5, 0.13), mul(IRB, 1.1), mt, 7)
    for k in range(6):                                                                                                                 # a painted scroll frieze below the hand rail
        x = -9.6 + k * 3.84; q = scroll((x, 6.75), 0.62, pi / 2, 1.1, 8, 0.3, 1 if k % 2 else -1); rail(B, [(a, Y - 0.05, b) for a, b in q], 0.09, IRB, mt, 3)
    def cl_(u, v):                                                                                                                     # a beach towel over the rail
        x = -6.8 + 4.2 * u; w = 0.10 * math.sin(u * 9 + 1) * abs(v - 0.42) * 2; L = v * 7.4; e = 0.25 * math.sin(u * 5)
        return (x + 0.05 * math.sin(v * 9), -5.45 - w, 8.55 - (2.9 - L)) if L < 2.9 else ((x, -5.45 - (L - 2.9) / 1.7 * 1.75, 8.6 + 0.10 * math.sin((L - 2.9) / 1.7 * pi)) if L < 4.6 else (x + 0.05 * math.sin(v * 9), -7.2 + 0.08 * math.sin(u * 9), 8.55 - (L - 4.6) - (e * 0.4 if v > 0.95 else 0)))
    sheet(B, cl_, 8, 13, lambda c, n: hx("#E8604A") if int((c.x + 20) / 0.75) % 2 else hx("#F6EAD2"), cl, lambda c, n: hx("#C8543F") if int((c.x + 20) / 0.75) % 2 else hx("#DDD0B8"), 0.07, 0.12)
    turned(B, [(1.15, 0), (1.25, 0.15), (1.7, 2.1), (1.95, 2.2), (1.95, 2.6), (1.7, 2.65), (1.55, 2.35), (0.001, 2.3)], 14, lambda i, k: mul(TERRA, 1.08 if k in (3, 4) else 0.95) if k < 6 else SOIL, st, T(8.0, -3.1, 1.24))      # the pots
    foliage(B, (8.0, -3.1, 4.6), (1.9, 1.9, 1.7), 60, cl, rnd, 0.55)
    for k in range(7): a = k * 2.4; z = 0.55 + 0.4 * (k % 2); bloom(B, (8.0 + math.cos(a) * 1.55, -3.1 + math.sin(a) * 1.55, 4.6 + z * 1.5), (math.cos(a), math.sin(a), 0.8), 0.52, PETAL[k % 2], cl)
    turned(B, [(0.8, 0), (1.15, 1.4), (1.3, 1.45), (1.3, 1.75), (1.05, 1.75), (0.001, 1.55)], 10, lambda i, k: mul(SEAB, 1.05) if k < 4 else SOIL, st, T(-9.6, -1.9, 1.24))
    for k in range(9): a = k * 2.4; leaf(B, (-9.6 + math.cos(a) * 0.3, -1.9 + math.sin(a) * 0.3, 2.8), (math.cos(a) * (0.25 + 0.06 * k), math.sin(a) * (0.25 + 0.06 * k), 1), (math.cos(a), math.sin(a), 0.4), 2.9 - 0.12 * k, 0.55, LEAF[k % 3], cl, 0.18)
    vine(B, [(8.9, -4.7, 3.7), (9.3, -6.1, 3.0), (9.4, -6.95, 1.6), (9.2, -7.12, 0.2), (9.5, -7.05, -1.6), (9.2, -6.9, -2.8)], 13, cl, rnd)
    B.finish("lib_wt_balcony_ms4", ao=0.12, top=0.20, bounce=0.14)

@model
def lib_wt_flowerbox_ms4():   # x +-7.00, y -3.60 .. 0, z -4.20 .. 1.84 (origin = its back top edge on the wall)
    B = Builder(); st, mt, cl = mats(B, "stone", "metal", "cloth"); rnd = random.Random(SEED4 + 2)
    tc = lambda c, n: mul(TERRA, (0.92 + 0.12 * noise.noise(Vector((c.x * 0.5, c.z * 0.9, 3)))) * (1.0 if c.z > -2.2 else 0.9))
    stack(B, [(6.2, 1.15, 0.3, -2.85), (6.4, 1.3, 0.35, -2.6), (6.4, 1.3, 0.35, -2.3), (6.25, 1.2, 0.35, -2.15), (6.6, 1.42, 0.35, -0.75), (6.95, 1.6, 0.35, -0.6), (6.98, 1.63, 0.35, -0.25), (6.85, 1.52, 0.35, -0.05), (6.4, 1.15, 0.3, -0.05), (6.35, 1.1, 0.3, -0.4)], tc, st, 2, 0.06, 0.7, off=(0, -1.65))
    B.quad([(-6.3, -2.7, -0.32), (6.3, -2.7, -0.32), (6.3, -0.6, -0.32), (-6.3, -0.6, -0.32)], SOIL, st)
    for i in range(7):                                                                                                                 # a raised garland of rosettes and swags along the front
        x = -5.4 + i * 1.8; turned(B, [(0.36, 0), (0.30, 0.12), (0.12, 0.08), (0.001, 0.16)], 7, mul(TERRA, 1.16), st, fr((x, -2.93, -1.15), (0, -1, 0.12)))
        if i < 6: rail(B, [(x + 0.32 + 1.16 * k / 5, -2.95, -1.2 - 0.42 * math.sin(k / 5 * pi)) for k in range(6)], 0.12, mul(TERRA, 1.1), st, 5)
    for x in (-4.6, 4.6):                                                                                                              # wrought brackets: a strap up the wall, a scroll under the box
        rbeam(B, (x, -0.12, -2.4), (0.6, 0.2, 3.5), 0.05, IRON, mt, "z", 0.05); rbeam(B, (x, -1.6, -2.98), (0.6, 3.1, 0.2), 0.05, IRON, mt, "y", 0.05); rbeam(B, (x, -3.2, -2.75), (0.6, 0.18, 0.65), 0.05, IRON, mt, "z", 0.05)
        q = scroll((-1.05, -3.35), 0.42, pi / 2, 1.0, 7, 0.4); rail(B, [(x, -2.7, -3.1)] + [(x, a, b) for a, b in q[::1]][:0] + [(x, -2.0, -3.2), (x, -1.0, -3.6), (x, -0.4, -4.05)], 0.13, IRON, mt, 5); rail(B, [(x, a, b) for a, b in q], 0.10, IRON, mt, 4)
        for z in (-1.0, -3.9): bolt(B, (x, -0.22, z), (0, -1, 0), 0.2, STEEL, mt)
    for k in range(7): x = -5.7 + k * 1.9 + rnd.uniform(-0.2, 0.2); foliage(B, (x, -1.65 + rnd.uniform(-0.2, 0.2), 0.15), (1.25, 1.15, 0.95 + 0.25 * (k % 2)), 26, cl, rnd, 0.66, 0.44, -0.1)
    for k in range(17):
        x = -6.0 + k * 0.75 + rnd.uniform(-0.2, 0.2); y = -1.7 + rnd.uniform(-1.05, 0.5); h = rnd.uniform(1.05, 1.55) - 0.35 * (y < -2.2); bloom(B, (x, y, h), (rnd.uniform(-0.4, 0.4), -0.55 + rnd.uniform(-0.3, 0.2), 1), rnd.uniform(0.42, 0.56), PETAL[(k // 3 + k % 2) % 4], cl)
    for x, L in ((-5.7, 2.4), (-2.9, 3.1), (-1.2, 1.8), (1.9, 2.7), (3.6, 1.7), (5.8, 3.2)):
        vine(B, [(x, -2.6, 0.1), (x + 0.1, -3.2, 0.15), (x + 0.25, -3.42, -0.5), (x + rnd.uniform(-0.3, 0.3), -3.36, -0.4 - L * 0.55), (x + rnd.uniform(-0.4, 0.4), -3.2, -0.6 - L)], 7, cl, rnd, 0.05, 0.62)
    B.finish("lib_wt_flowerbox_ms4", ao=0.16, top=0.24, bounce=0.16)

@model
def lib_wt_chimney_ms4():   # x, y +-3.70, z 0 .. 13.85
    B = Builder(); st, lw = mats(B, "stone", "metal"); rnd = random.Random(SEED4 + 3); BR = hx("#B4674A"); SOT = hx("#5C554E")
    def lm(c, n):
        g = 0.97 + 0.07 * noise.noise(Vector((c.x * 0.5, c.y * 0.5, c.z * 0.25))); s = max(0, min(1, (c.z - 8.9) / 3.2)) * (0.45 + 0.5 * max(0, noise.noise(Vector((c.x * 1.1, c.y * 1.1, 4))))); return tuple(LIME[i] * g * (1 - s) + SOT[i] * s for i in range(3)) + (1,)
    dressed(B, (0, 0), 6.9, 6.9, 0, 1.2, lm, lw, 5, 0.3, 0.3, 0.06)
    dressed(B, (0, 0), 6.05, 6.05, 1.0, 8.95, lm, lw, 8, 0.35, 0.2, 0.06, taper=0.015, fine=True)
    stack(B, [(3.0, 3.0, 0.3, 8.7), (3.35, 3.35, 0.3, 9.05), (3.4, 3.4, 0.3, 9.45), (3.15, 3.15, 0.3, 9.7), (3.05, 3.05, 0.3, 9.95)], lm, lw, 2, 0.06)
    stack(B, [(3.12, 3.12, 0.3, 7.7), (3.2, 3.2, 0.3, 7.8), (3.2, 3.2, 0.3, 8.15), (3.12, 3.12, 0.3, 8.25)], SEAB, st, 2, 0.06)                   # the blue line under the head
    def bricks(M, cx, cz, rx, rz, seed):                                                                                               # plaster fallen off: a hollow with a broken, lifted rim, the courses inside
        def f():
            n = 17; q = lambda k, e, y: (cx + math.cos(k / n * tau) * rx * R[k % n] * e, y, cz + math.sin(k / n * tau) * rz * R[k % n] * e); rr = random.Random(seed); R = [0.80 + 0.34 * rr.random() for _ in range(n)]
            inside = lambda x, z: all(((x + a - cx) / rx) ** 2 + ((z + b - cz) / rz) ** 2 < 0.92 for a in (-w / 2, w / 2) for b in (-0.2, 0.2))
            m = B.bm.faces.new([B.bm.verts.new(q(k, 0.98, -3.05)) for k in range(n)]); paint(B, [m], hx("#8E7B68"), st, 0.08)                       # old mortar
            for j in range(-5, 6):
                for i in range(-6, 7):
                    w = 0.46; x, z = cx + i * 0.56, cz + j * 0.50                                                                       # (half bricks, so that they reach the rim)
                    if (i + j) % 2 == 0 and inside(x + 0.28, z): w = 1.02; x += 0.28
                    elif (i + j) % 2 and inside(x - 0.28, z) and not False: continue
                    if inside(x, z): rbeam(B, (x, -3.06, z), (w, 0.13, 0.41), 0.04, mul(BR, rr.uniform(0.74, 1.10)), st, "x", 0.04)
            rim = [[B.bm.verts.new(q(k, e, y)) for k in range(n)] for e, y in ((0.86, -3.05), (0.90 , -3.26), (1.02, -3.24), (1.20, -3.0))]
            for w, (u, v) in enumerate(zip(rim, rim[1:])): paint(B, [B.bm.faces.new([u[k], u[(k + 1) % n], v[(k + 1) % n], v[k]]) for k in range(n)], mul(LIMED, 0.80) if w == 0 else mul(LIME, 0.97), lw, 0.06, 0.5)
        grab(B, f, M)
    bricks(ID, -1.05, 2.9, 1.75, 1.25, 4); bricks(Rz(pi / 2), 0.9, 5.5, 1.35, 1.0, 9)
    for a in range(4):                                                                                                                 # four piers joined by round arches
        def side():
            K_ = 6; w, z0, zs, zt = 1.35, 9.8, 11.2, 12.75; O = [(-3.0, z0), (-3.0, zs)] + [(-3.0 + 6.0 * k / K_, zt) for k in range(K_ + 1)] + [(3.0, zs), (3.0, z0)]; I = [(-w, z0), (-w, zs)] + [(-math.cos(k / K_ * pi) * w, zs + math.sin(k / K_ * pi) * 1.05) for k in range(K_ + 1)] + [(w, zs), (w, z0)]
            loft(B, [[(p[0], -3.0, p[1]), (q[0], -3.0, q[1]), (q[0], -2.05, q[1]), (p[0] * 0.69, -2.05, p[1])] for p, q in zip(O, I)], lm, lw, s=0.06, sharp=0.35)
        grab(B, side, Rz(a * pi / 2))
    turned(B, [(1.5, 9.8), (1.5, 11.1), (1.75, 11.2), (1.75, 11.5), (1.35, 11.55), (1.3, 11.0), (0.001, 10.9)], 12, lambda i, k: mul(TERRA, 0.8 - 0.05 * (i % 3)) if k < 4 else hx("#16130F"), st, ID)                  # the clay pot with its black mouth
    stack(B, [(3.1, 3.1, 0.25, 12.6), (3.5, 3.5, 0.25, 12.8), (3.5, 3.5, 0.25, 13.02), (3.35, 3.35, 0.25, 13.08)], lambda c, n: LIMED if n.z > -0.5 else SOT, lw, 1, 0.06)
    for a in range(4):                                                                                                                 # a low cap of barrel tiles, hipped
        def tiles():
            for k in range(7):
                x = -2.94 + k * 0.98; run = 3.55 - abs(x) * 0.98; hh = lambda y: 13.10 + (3.7 + y) / 3.7 * 0.66; y0, y1 = -3.68, -3.68 + max(0.55, run); r = 0.46
                loft(B, [[(x + math.cos(q) * r * w, y, hh(y) - 0.02 + max(0, math.sin(q)) * 0.26 * w) for q in (0, pi / 4, pi / 2, pi * 0.75, pi)] for y, w in ((y0, 1.06), (y1, 0.92))], mul(TERRA, rnd.uniform(0.84, 1.10)), st, s=0.08, sharp=1.2)
        grab(B, tiles, Rz(a * pi / 2))
    stack(B, [(3.45, 3.45, 0.2, 13.05), (0.4, 0.4, 0.1, 13.72)], mul(TERRA, 0.62), st, 1); ball(B, (0, 0, 13.62), (0.55, 0.55, 0.23), mul(TERRA, 1.1), st, 7)
    B.finish("lib_wt_chimney_ms4", ao=0.10, top=0.20, bounce=0.10)

@model
def lib_wt_awning_ms4():   # x +-10.50, y -9.45 .. 0, z -9.30 .. 0.80 (origin = its back top edge on the wall)
    B = Builder(); wd, cl, mt = mats(B, "wood", "cloth", "metal"); W = 9.9; n = 11; BL, CRM = SEAB, hx("#F2EADA")
    def stripe(k):
        def f(c, nn):
            i = min(n - 1, max(0, int((c.x + W) / (2 * W) * n))); g = k * (0.95 + 0.07 * noise.noise(Vector((c.x * 0.5, c.y * 0.5, c.z * 0.5 + 3)))); d = max(0.0, (-c.y - 6.5) / 3) * 0.10; q = BL if i % 2 == 0 else CRM; return (q[0] * (g - d * 0.6), q[1] * (g - d), q[2] * (g - d * 1.4), 1)
        return f
    rbeam(B, (0, -0.42, 0.2), (20.9, 0.8, 1.1), 0.22, OAK, wd, "x", 0.15, 0.05); rbeam(B, (0, -0.5, 0.72), (20.4, 0.9, 0.16), 0.05, OAKL, wd, "x", 0.05)
    for x in (-8, -2.7, 2.7, 8): bolt(B, (x, -0.82, 0.15), (0, -1, 0), 0.26, IRON, mt)
    def can(u, v):                                                                                                                     # the canvas: sags between its three ribs, puckers at the batten and the bar
        x = -W + 2 * W * u; rib = abs(math.sin(u * 3 * pi)); s = math.sin(v * pi); return (x, -0.75 - 8.25 * v, 0.15 - 5.05 * v - 0.55 * s - 0.42 * s * rib + 0.07 * math.sin(u * 2 * n * pi) * (1 - s))
    sheet(B, can, 22, 5, stripe(1.0), cl, stripe(0.74), 0.09, 0.1, 1.5, flip=True)
    def val(u, v):                                                                                                                     # the scalloped valance, moving a little in the wind
        x = -W + 2 * W * u; q = (u * n) % 1; L = 1.35 + 0.85 * math.sin(min(1, q if q > 0 else 0) * pi); return (x, -9.12 - 0.16 * v * math.sin(u * 17) - 0.06 * v, -4.78 - L * v)
    sheet(B, val, n * 4, 2, stripe(1.0), cl, stripe(0.76), 0.07, 0.1, 1.5, flip=True)
    pts = [val(k / (n * 4), 1.0) for k in range(n * 4 + 1)]; rail(B, [(x, y - 0.05, z) for x, y, z in pts], 0.09, SEAD, cl, 3)                             # its bound hem
    rod(B, (-10.3, -8.95, -4.95), (10.3, -8.95, -4.95), 0.34, 8, IRON, mt, True)
    for s in (-1, 1): turned(B, [(0.42, 0), (0.42, 0.2), (0.25, 0.3), (0.001, 0.34)], 8, BRASS, mt, fr((s * 10.1, -8.95, -4.95), (s, 0, 0)))
    for k in range(9): x = -8.8 + k * 2.2; turned(B, [(0.40, -0.16), (0.44, 0), (0.40, 0.16)], 7, mul(ROPEC, 1.05), cl, T(x, -8.95, -4.95) @ Ry(pi / 2))              # cords round the bar
    for x in (-9.0, 0.0, 9.0): rail(B, [(x, -0.7, -0.6), (x, -2.6, -2.35), (x, -4.6, -3.85), (x, -6.6, -4.75), (x, -8.7, -5.05)], 0.16, IRON, mt, 5)                                       # ribs under the canvas
    for s in (-1, 1):                                                                                                                  # wrought arms: a plate on the wall, a stay with a scroll
        x = s * 9.0; panel(B, (x, 0, -8.2), (1, 0, 0), (0, 0, 1), 1.2, 2.2, 0.35, 0.28, IRON, mt, n=2)
        for z in (-9.0, -7.4): bolt(B, (x, -0.26, z), (0, -1, 0), 0.2, STEEL, mt)
        pipe(B, [(x, -0.3, -8.1), (x, -2.2, -7.2), (x, -5.6, -5.75), (x, -8.8, -5.0)], [0.30, 0.24, 0.22, 0.26], IRON, mt, 7, 2)
        q = scroll((-1.75, -5.9), 0.95, -pi / 2, 1.2, 11, 0.25, -1); rail(B, [(x, a, b) for a, b in q], 0.13, IRON, mt, 4); rail(B, [(x, -0.25, -7.5), (x, -0.55, -6.6), (x, -0.9, -5.6), (x, -0.45, -4.6)], 0.13, IRON, mt, 4); ball(B, (x, -1.75, -5.9), 0.26, BRASS, mt, 6)
    rail(B, [(9.6, -8.95, -5.2), (9.65, -8.8, -6.6), (9.6, -8.9, -7.6)], 0.07, ROPEC, cl, 3); turned(B, [(0.08, 0), (0.24, -0.25), (0.24, -0.7), (0.001, -0.8)], 7, OAKL, wd, T(9.6, -8.9, -7.55))
    B.finish("lib_wt_awning_ms4", ao=0.10, top=0.22, bounce=0.18)

# ==== batch 2: the poachers' camp, the salvage crew's tractor ============================================================
BARKC, HEWN, CHARC, STRAWC = hx("#7A5A40"), hx("#C49A66"), hx("#2C2521"), hx("#CDB266")
ICEA, ICEB, ICEC, SNOWC = hx("#A9DAF0"), hx("#6FAFD6"), hx("#E6F7FF"), hx("#F6FBFF")
def pale(B, x, y, z0, h, r, lean, seed, wd, col=BARKC, seg=7, tip=3.6):
    """a barked log, hewn to a point with an axe: flat pale facets, the bark ragged where they begin"""
    rows = []; N = ((0, 1.06), (0.45, 1.0), (0.93, 0.94))
    for t, k in N:
        z = z0 + (h - tip - z0) * t; bx_, by_ = lean[0] * t + 0.25 * noise.noise(Vector((seed, t * 3, 1))), lean[1] * t
        rows.append([(x + bx_ + math.cos(i / seg * tau) * r * k * (1 + 0.16 * noise.noise(Vector((i * 1.9, seed, t)))), y + by_ + math.sin(i / seg * tau) * r * k * (1 + 0.16 * noise.noise(Vector((i * 1.9, t, seed)))), z + (0.5 * noise.noise(Vector((i * 2.3, seed, 7))) if t > 0.9 else 0)) for i in range(seg)])
    c = Vector((x + lean[0], y + lean[1], 0)); rows.append([(c.x + math.cos(i / seg * tau) * r * 0.80, c.y + math.sin(i / seg * tau) * r * 0.80, h - tip + 0.5 * noise.noise(Vector((i * 2.3, seed, 7)))) for i in range(seg)])
    rows.append([(c.x + math.cos(i / seg * tau) * r * 0.42, c.y + math.sin(i / seg * tau) * r * 0.42, h - tip * 0.42) for i in range(seg)]); rows.append([(c.x + 0.15 + math.cos(i / seg * tau) * 0.10, c.y + math.sin(i / seg * tau) * 0.10, h) for i in range(seg)])
    fs = loft(B, rows, col, wd, (False, True), s=0.06, sharp=0.75); grain(B, fs)
    for j, f in enumerate(fs):
        i, q = j % seg, j // seg; g = 0.86 + 0.24 * ((i * 5 + seed * 3) % 7) / 7
        B.facecol[f] = mul(col, g) if q < 2 else mul(HEWN, (0.78 if q == 2 else 0.92 if q == 3 else 1.06) * (0.92 + 0.12 * (i % 2)))
def tie(B, c, r, ry, cl, seed, h=1.5, n=3):
    """a lashing round an upright: turns of cord, a knot, its two ends hanging"""
    c = Vector(c); rnd = random.Random(seed)
    for k in range(n): z = (k - (n - 1) / 2) * h / n; ring(B, [c + Vector((math.cos(a) * r, math.sin(a) * ry, z + 0.10 * math.sin(a + k))) for a in [j / 9 * tau for j in range(9)]], h / n * 0.56, mul(ROPEC, 0.84 + 0.10 * (k % 3)), cl, 3)
    ball(B, c + Vector((0.3, -ry - 0.2, 0)), 0.42, mul(ROPEC, 1.05), cl, 5)
    for s in (-1, 1): rail(B, [c + Vector((0.3, -ry - 0.25, 0)), c + Vector((0.3 + s * 0.4, -ry - 0.4, -0.7)), c + Vector((0.3 + s * rnd.uniform(0.3, 0.8), -ry - 0.3, -rnd.uniform(1.3, 2.0)))], 0.13, ROPEC, cl, 3)

@model
def lib_camp1_palisade_ms4():   # x +-24.05, y -3.01 .. 12.58, z -1.02 .. 25.84 (runs of 48; the front looks to -Y; fourteen stand round a camp: kept light)
    B = Builder(); wd, cl = mats(B, "wood", "cloth"); rnd = random.Random(SEED4 + 11); n = 13; W = 47.4
    for k in range(n):
        x = -W / 2 + (k + 0.5) * W / n + rnd.uniform(-0.25, 0.25); r = rnd.uniform(1.65, 1.95); pale(B, x, rnd.uniform(-0.25, 0.2), -1.0, rnd.uniform(20.6, 25.7) if k != 6 else 25.8, r, (rnd.uniform(-0.5, 0.5), rnd.uniform(-0.3, 0.3)), k + 1, wd, mul((BARKC, hx("#6B4E38"), hx("#8A6A4A"))[k % 3], rnd.uniform(0.9, 1.08)), 6)
        if k % 4 == 1: z = rnd.uniform(7, 14); turned(B, [(0.7, -0.5), (0.5, 0.7), (0.42, 0.75), (0.001, 0.72)], 6, lambda i, q: HEWN if q else BARKC, wd, fr((x + 0.4, -1.5, z), (0.4, -1, 0.35)))          # a cut branch
    for z in (6.2, 15.2):
        stave(B, (-23.9, 2.5, z - 0.3), (23.9, 2.6, z + 0.3), 1.05, 0.9, mul(BARKC, 0.85), wd, int(z), 6)
        for k in range(1, n, 3): x = -W / 2 + (k + 0.5) * W / n; tie(B, (x, 0.75, z), 2.0, 2.75, cl, k, 1.7, 2)
    for s in (-1, 1):
        stave(B, (s * 20, 2.9, 16.2), (s * 18.4, 12.0, -0.3), 0.85, 0.95, mul(BARKC, 0.92), wd, 31 + s, 6); stave(B, (s * 18.2, 12.4, 1.6), (s * 18.6, 11.4, -1.0), 0.5, 0.45, HEWN, wd, 41 + s, 5)
    for k in range(7): x = -21 + k * 7 + rnd.uniform(-1, 1); rock(B, (x, -1.6 + rnd.uniform(-0.3, 0.3), 0.1), (rnd.uniform(1.2, 2.2), 1.2, rnd.uniform(0.8, 1.3)), mul(hx("#A3957E"), rnd.uniform(0.85, 1.08)), wd, k + 3, 1, 0.3)       # stones wedging the foot, thrown up earth
    rows = [[(x, -2.95 + 0.4 * noise.noise(Vector((x * 0.3, 1, 1))), -0.6), (x, -1.4, 0.5 + 0.4 * noise.noise(Vector((x * 0.35, 5, 2)))), (x, 1.4, 0.7 + 0.4 * noise.noise(Vector((x * 0.35, 9, 2)))), (x, 3.3 + 0.4 * noise.noise(Vector((x * 0.3, 1, 8))), -0.6)] for x in [-23.9 + 47.8 * i / 12 for i in range(13)]]; loft(B, rows, lambda c, m: mul(hx("#94805E"), 0.9 + 0.2 * m.z), cl, s=0.05, sharp=1.6)
    B.finish("lib_camp1_palisade_ms4", ao=0.32, top=0.22, bounce=0.05)

def straw(B, w, d, cl, seed, n=46):
    rnd = random.Random(seed); drift(B, 0, 0, w, d, 1.35, lambda c, m: mul(STRAWC, 0.80 + 0.25 * noise.noise(Vector((c.x * 0.6, c.y * 0.6, seed))) + 0.12 * m.z), cl, seed, 16, 4)
    for k in range(n):
        a, q, b = rnd.uniform(0, tau), rnd.uniform(0.2, 1.0), rnd.uniform(0, tau); x, y = math.cos(a) * w * q * 0.98, math.sin(a) * d * q * 0.98; z = 1.45 * math.cos(q * pi / 2) + 0.12; L = rnd.uniform(1.4, 2.8); u = Vector((math.cos(b), math.sin(b), rnd.uniform(0.0, 0.45))) * L; s = Vector((-math.sin(b), math.cos(b), 0)) * 0.14
        p = Vector((x, y, z)); B.quad([p - s, p + u * 0.98, p + u, p + s], mul(STRAWC, rnd.uniform(0.85, 1.25)), cl)
def trough(B, x, y, wd):
    for s in (-1, 1): rbeam(B, (x, y + s * 1.45, 1.35), (5.4, 0.45, 2.1), 0.1, OAKD, wd, "x", 0.05, 0.06, 0); rbeam(B, (x + s * 2.5, y, 1.25), (0.45, 2.5, 1.9), 0.1, OAK, wd, "y", 0.05, 0.06, 0)
    B.quad([(x - 2.4, y - 1.3, 1.95), (x + 2.4, y - 1.3, 1.95), (x + 2.4, y + 1.3, 1.95), (x - 2.4, y + 1.3, 1.95)], hx("#6FA6BC"), wd)

@model
def lib_camp1_cage_wood_ms4():   # x +-16.80, y +-14.80, z -1.00 .. 24.00 (a POKeMON stands inside; roped shut to -Y)
    B = Builder(); wd, cl, mt = mats(B, "wood", "cloth", "metal"); rnd = random.Random(SEED4 + 12); X, Y, H = 15.0, 13.0, 22.0
    straw(B, X - 1.2, Y - 1.2, cl, 5)
    for i, (x, y) in enumerate(((-X, -Y), (X, -Y), (X, Y), (-X, Y))):
        pale(B, x, y, -1.0, 23.9, 1.6, (rnd.uniform(-0.2, 0.2), 0), 50 + i, wd, mul(BARKC, 0.92), 8, 3.2)
        for z in (3.1, 20.0): tie(B, (x * 0.99, y * 0.99, z), 1.95, 1.95, cl, i * 3 + int(z), 2.0)
    def side(a, b, n, out):
        a, b, o = Vector(a), Vector(b), Vector(out)
        for z in (3.0, 19.9): stave(B, a + o * 0.9 + Z * z, b + o * 0.9 + Z * (z + rnd.uniform(-0.3, 0.3)), 0.92, 0.8, mul(BARKC, 0.80), wd, int(z) + n + int(a.x), 6)
        for k in range(1, n):
            p = a.lerp(b, k / n) - o * 0.35 + o.cross(Z) * rnd.uniform(-0.3, 0.3); stave(B, p + Z * 0.1, p + Z * rnd.uniform(20.8, 22.0) + o.cross(Z) * rnd.uniform(-0.5, 0.5), 0.88, 0.70, mul((BARKC, hx("#93724F"), hx("#6E523C"))[(k + n) % 3], rnd.uniform(0.9, 1.1)), wd, k * 7 + n + int(b.y), 6)
            if k % 2: F = fr(p + o * 0.45 + Z * 3.0, o); [rail(B, [F @ Vector((s * 1.05, -1.25, 0.6)), F @ Vector((0, 0, 1.0)), F @ Vector((-s * 1.05, 1.25, 0.6))], 0.2, mul(ROPEC, 0.95), cl, 4) for s in (-1, 1)]
    side((-X, -Y, 0), (X, -Y, 0), 6, (0, -1, 0)); side((X, -Y, 0), (X, Y, 0), 5, (1, 0, 0)); side((X, Y, 0), (-X, Y, 0), 6, (0, 1, 0)); side((-X, Y, 0), (-X, -Y, 0), 5, (-1, 0, 0))
    for k in range(-2, 3): stave(B, (k * 6.0 + rnd.uniform(-0.5, 0.5), -Y - 1.2, 21.9), (k * 6.0 + rnd.uniform(-0.5, 0.5), Y + 1.2, 22.1), 0.75, 0.62, mul(hx("#93724F"), rnd.uniform(0.9, 1.08)), wd, 80 + k, 6)
    for s in (-1, 1): stave(B, (-X - 0.8, s * 6.5, 22.9), (X + 0.8, s * 6.0, 22.8), 0.55, 0.5, BARKC, wd, 90 + s, 5)
    tie(B, (0.1, -12.75, 12.4), 1.5, 1.35, cl, 77, 4.6, 7); rail(B, [(1.2, -13.6, 13.6), (3.2, -13.9, 12.6), (5.0, -13.6, 13.4)], 0.3, ROPEC, cl, 5); rail(B, [(1.2, -13.6, 11.6), (3.0, -13.9, 11.0), (5.0, -13.6, 11.8)], 0.3, mul(ROPEC, 0.9), cl, 5); tie(B, (4.9, -12.75, 12.6), 1.35, 1.2, cl, 78, 2.6, 4)     # the door poles roped together
    rail(B, [(0.3, -14.4, 11.4), (0.9, -14.6, 9.4), (0.7, -14.5, 7.4)], 0.16, ROPEC, cl, 4)
    G = lambda u, v: (-0.7 + 2.9 * u, -14.55 - 0.18 * math.sin(v * 3 + u), 7.4 - 2.3 * v + 0.25 * u); sheet(B, G, 2, 2, hx("#E2D3AC"), cl, hx("#BFAE86"), 0.08)
    for v in (0.3, 0.52, 0.74): a, b = Vector(G(0.18, v)), Vector(G(0.82 - v * 0.3, v)); rbeam(B, (a + b) / 2 + Vector((0, -0.06, 0)), ((b - a).length, 0.05, 0.16), 0.02, hx("#4A3A30"), cl, "x", 0.02)
    trough(B, -10.4, 9.0, wd)
    B.finish("lib_camp1_cage_wood_ms4", ao=0.28, top=0.22, bounce=0.06)

@model
def lib_camp1_cage_wood_done_ms4():   # x -18.67 .. 21.03, y -31.16 .. 14.50, z -1.00 .. 22.00 (broken open to the front)
    B = Builder(); wd, cl = mats(B, "wood", "cloth"); rnd = random.Random(SEED4 + 13); X, Y = 15.0, 13.0
    def snapped(p, h, r, col, seed, lean=(0, 0)):                                                                                       # a pole broken off: a crown of splinters
        p = Vector(p); q = p + Vector((lean[0], lean[1], h)); stave(B, p, q, r, r * 0.9, col, wd, seed, 7, CHARC if col == CHARC else HEWN); R = random.Random(seed)
        for k in range(5): a = k / 5 * tau + 0.3; b = q + Vector((math.cos(a) * r * 0.55, math.sin(a) * r * 0.55, -0.4)); s = Vector((-math.sin(a), math.cos(a), 0)) * r * 0.42; o = Vector((math.cos(a), math.sin(a), 0)) * r * 0.25; t = b + Z * R.uniform(1.2, 3.0) + o * 0.6; B.quad([b - s + o, b + s + o, t], mul(HEWN, R.uniform(0.6, 1.0)), wd); B.quad([b + s - o, b - s - o, t], mul(HEWN, 0.6), wd)
    straw(B, X - 1.2, Y - 1.2, cl, 6, 40)
    snapped((-X, -Y, -1), 6.6, 1.6, CHARC, 1, (-0.4, 0)); snapped((X, -Y, -1), 8.4, 1.6, CHARC, 2, (0.5, -0.4)); pale(B, X, Y, -1, 21.9, 1.6, (0, 0), 53, wd, mul(BARKC, 0.9), 8, 3.2); pale(B, -X, Y, -1, 19.0, 1.6, (-0.4, 0), 54, wd, mul(BARKC, 0.9), 8, 3.2)
    for k in range(1, 6): snapped((-X + 30 * k / 6, Y + 0.35, 0), 19.5 - 4.2 * (k % 2) - k * 0.4, 0.85, mul(BARKC, rnd.uniform(0.9, 1.1)), 10 + k, (rnd.uniform(-0.6, 0.6), 0))
    for k in range(1, 5): snapped((X - 0.3, -Y + 26 * k / 5, 0), 3.5 + k * 3.0, 0.85, CHARC if k < 3 else BARKC, 20 + k, (0.8 - 0.2 * k, 0)); snapped((-X + 0.3, -Y + 26 * k / 5, 0), 2.2 + k * 2.4, 0.85, CHARC if k < 2 else BARKC, 30 + k, (-0.5, 0))
    stave(B, (-X - 0.3, Y - 0.9, 17.0), (X + 0.3, Y - 0.9, 18.0), 0.92, 0.8, mul(BARKC, 0.8), wd, 41, 6); stave(B, (-X, Y - 0.9, 3.0), (X, Y - 0.9, 3.2), 0.92, 0.8, mul(BARKC, 0.8), wd, 42, 6); stave(B, (X + 0.9, Y, 3.0), (X + 1.0, -7, 2.6), 0.9, 0.8, mul(BARKC, 0.8), wd, 43, 6); stave(B, (-9, Y - 1.5, 16.6), (-3.5, -4, 1.0), 0.7, 0.6, BARKC, wd, 44, 6)
    for x, y in ((X, Y), (-X, Y)): [tie(B, (x * 0.99, y * 0.98, z), 1.95, 1.95, cl, int(z + x), 1.9) for z in (3.1, 17.4)]
    for k in range(9):                                                                                                                 # the front lies where it was thrown
        a = rnd.uniform(-0.9, 0.9); x, y, L = -13 + k * 3.4 + rnd.uniform(-1, 1), -15.0 - rnd.uniform(0.5, 7), rnd.uniform(6, 11); p, q = Vector((x, y, 0.75)), Vector((x + math.sin(a) * L * 0.7, y - math.cos(a) * L * 0.75, 0.6 + rnd.uniform(0, 1.4))); stave(B, p, q, 0.8, 0.68, CHARC if k % 3 == 0 else mul(BARKC, rnd.uniform(0.9, 1.15)), wd, 60 + k, 6, CHARC if k % 3 == 0 else HEWN)
    for k in range(22): x, y, a = rnd.uniform(-17, 19), -14 - rnd.uniform(0, 14), rnd.uniform(0, tau); L = rnd.uniform(1.2, 3.4); p = Vector((x, y, 0.22)); u = Vector((math.cos(a) * L, math.sin(a) * L, rnd.uniform(0, 0.6))); strut(B, p, p + u, 0.42, 0.22, 0.05, mul(HEWN, rnd.uniform(0.75, 1.1)) if k % 4 else CHARC, wd, 0.07, 0.05)
    for x, y, a in ((-17.8, -29.0, 2.4), (6.0, -30.6, 0.4), (19.8, -27.0, 1.1)): strut(B, (x, y, 0.25), (x + math.cos(a) * 1.6, y + math.sin(a) * 0.6, 0.4), 0.42, 0.22, 0.05, HEWN, wd, 0.07, 0.05)
    drift(B, -4, -18.0, 7.5, 5.0, 0.32, lambda c, m: mul(CHARC, 1.0 + 0.8 * noise.noise(Vector((c.x * 0.5, c.y * 0.5, 2)))), cl, 9, 14, 3)                 # the scorched ground, the burst rope
    rope(B, [(-4, -21.6, 0.9), (-1.5, -20.6, 0.55), (0.5, -21.8, 0.5), (3.0, -20.2, 0.5), (5.0, -21.0, 0.45), (7.4, -19.2, 0.4)], 0.34, cl, sub=2); trough(B, -10.4, 9.0, wd)
    B.finish("lib_camp1_cage_wood_done_ms4", ao=0.28, top=0.22, bounce=0.06)

def icy(t):
    t = max(0, min(1, t)); a, b, u = (ICEB, ICEA, t / 0.5) if t < 0.5 else (ICEA, ICEC, (t - 0.5) / 0.5); return tuple(a[i] * (1 - u) + b[i] * u for i in range(3)) + (1,)
def crystal(B, p, d, r, h, mi, seed, seg=6, cols=(ICEB, ICEA, ICEC), tip=0.22, tw=0.25):
    """an ice crystal: unequal flat faces, a chisel point, deep blue at its root and white where it is thin"""
    F = fr(p, d) @ Rz(seed * 1.7); R = random.Random(seed); e = [R.uniform(0.78, 1.18) for _ in range(seg)]; a0 = [i / seg * tau + R.uniform(-0.16, 0.16) for i in range(seg)]; rows = []; sl = R.uniform(0, tau)
    lv = ((0, 1.10), (0.42, 0.97), (1 - tip, 0.80), (1, 0.16))
    for t, k in lv:
        rows.append([F @ Vector((math.cos(a + tw * t) * r * k * e[i] + (0.3 * r * math.cos(sl) if t == 1 else 0), math.sin(a + tw * t) * r * k * e[i] + (0.3 * r * math.sin(sl) if t == 1 else 0), h * t - (h * tip * 0.55 * (0.5 + 0.5 * math.cos(a - sl)) if t == 1 - tip else 0))) for i, a in enumerate(a0)])
    fs = loft(B, rows, cols[1], mi, (False, True), s=0.08, sharp=0.3)
    I_ = F.inverted(); run(B, fs, lambda p_: mul(icy((I_ @ p_).z / h * 0.95 if h > 9 else 0.25 + (I_ @ p_).z / h * 0.75), 0.92 + 0.12 * ((seed * 3) % 5) / 4))
def plinth(B, st, mt, wet):
    rnd = random.Random(SEED4 + 14); ST = hx("#8D8A88") if wet else hx("#B5AFA6")
    n = 5
    for s in (-1, 1):
        for k in range(n): w = 32.0 / n; dressed(B, (-16 + (k + 0.5) * w, s * 12.6), w - 0.12, 2.8, 0, 3.3, mul(ST, rnd.uniform(0.86, 1.06)), st, k + 10 * s + 40, 0.35, 0.5, 0.05)
        for k in range(4): w = 22.4 / 4; dressed(B, (s * 14.6, -11.2 + (k + 0.5) * w), 2.8, w - 0.12, 0, 3.3, mul(ST, rnd.uniform(0.86, 1.06)), st, k + 10 * s + 70, 0.35, 0.5, 0.05)
    for i in range(4):
        for j in range(3): x, y = -9.9 + i * 6.6, -7.45 + j * 7.45; rbeam(B, (x, y, 3.0), (6.5, 7.35, 0.6 + rnd.uniform(-0.1, 0.1)), 0.15, mul(ST, rnd.uniform(0.66, 0.84)), st, "x", 0.05, 0.05)
    for x in (-15, 15):
        for y in (-13, 13): sx, sy = math.copysign(1, x), math.copysign(1, y); rbeam(B, (x + sx * 0.2, y - sy * 0.6, 3.5), (2.6, 3.4, 2.8), 0.35, hx("#6A6D74"), mt, "x", 0.12); ball(B, (x + sx * 0.2, y - sy * 0.6, 5.0), 0.8, IRON, mt, 7)
def links(B, pts, r, mt, col=hx("#8E979F"), L=1.5):
    """a chain of oval links through the points, every other one on edge"""
    P = [Vector(p) for p in pts]; Q = []
    for a, b in zip(P, P[1:]): m = max(1, round((b - a).length / (L * 1.35))); Q += [a.lerp(b, k / m) for k in range(m)]
    Q.append(P[-1])
    for k, (p, q) in enumerate(zip(Q, Q[1:])):
        d = (q - p).normalized(); s = d.cross(Z if abs(d.z) < 0.9 else Vector((1, 0, 0))).normalized(); w = s if k % 2 else d.cross(s); m = (p + q) / 2; H = (q - p).length * 0.72; ring(B, [m + d * math.cos(j / 8 * tau) * H + w * math.sin(j / 8 * tau) * 0.62 for j in range(7)], r, mul(col, 0.9 + 0.15 * (k % 2)), mt, 3)

@model
def lib_camp1_cage_ice_ms4():   # x -20.23 .. 20.10, y -16.91 .. 16.57, z 0 .. 27.87 (a POKeMON stands inside, floor 3.4)
    B = Builder(); st, mt = mats(B, "stone", "metal"); rnd = random.Random(SEED4 + 15); X, Y = 15.0, 13.0; plinth(B, st, mt, False); sd = [100]
    def cols(a, b, n):
        a, b = Vector(a), Vector(b)
        for k in range(n):
            p = a.lerp(b, k / n); sd[0] += 1; h = rnd.uniform(19.5, 24.0) if k else 23.8; r = rnd.uniform(1.55, 2.05) if k else 2.3; ln = Vector((rnd.uniform(-0.035, 0.035), rnd.uniform(-0.035, 0.035), 1)); crystal(B, p + Z * 3.2, ln - Vector((p.x, p.y, 0)) * 0.0012, r, h, mt, sd[0])
            for q in range(1 + k % 2): e = rnd.uniform(0, tau); sd[0] += 1; crystal(B, p + Vector((math.cos(e) * r * 0.8, math.sin(e) * r * 0.8, 3.0)), (math.cos(e) * 0.35, math.sin(e) * 0.35, 1), r * rnd.uniform(0.38, 0.55), rnd.uniform(3.5, 8.5), mt, sd[0], 5)
    for a, b, n in (((-X, -Y, 0), (X, -Y, 0), 6), ((X, -Y, 0), (X, Y, 0), 5), ((X, Y, 0), (-X, Y, 0), 6), ((-X, Y, 0), (-X, -Y, 0), 5)): cols(a, b, n)
    def frost(c, m):  return mul(SNOWC, 0.93 + 0.07 * m.z) if m.z > -0.2 else mul(ICEA, 0.95)
    # the frozen lid: a rim of rough ice from column to column, thick snow on it, icicles below, the middle open
    N = 28; ro = []
    for k in range(N):
        a = k / N * tau; q = max(abs(math.cos(a)) / X, abs(math.sin(a)) / Y); R_ = Vector((math.cos(a) / q, math.sin(a) / q, 0)); u = Vector((math.cos(a), math.sin(a), 0)); w = 2.4 + 1.1 * noise.noise(Vector((k * 0.9, 2, 1))); i_ = 4.0 + 1.6 * noise.noise(Vector((k * 0.7, 8, 1))); z = 22.6 + 0.8 * noise.noise(Vector((k * 0.8, 4, 4)))
        ro.append([R_ + u * w * 0.7 + Z * z, R_ + u * w * 0.35 + Z * (z + 1.7), R_ - u * 1.0 + Z * (z + 2.7), R_ - u * i_ + Z * (z + 1.5), R_ - u * (i_ + 0.5) + Z * (z + 0.3), R_ - u * 1.5 + Z * (z - 0.8)])
    loft(B, [[ro[k][j] for k in range(N)] for j in (0, 1, 2, 3, 4, 5, 0)], frost, mt, (False, False), s=0.07, sharp=1.0)
    for k in range(22):
        a = k / 22 * tau + rnd.uniform(-0.05, 0.05); q = max(abs(math.cos(a)) / X, abs(math.sin(a)) / Y); s = rnd.choice((0.93, 1.05, 1.07)); sd[0] += 1; L = rnd.uniform(1.8, 5.2); p = Vector((math.cos(a) / q * s, math.sin(a) / q * s, 22.7)); turned(B, [(0.55, 0), (0.34, -L * 0.45), (0.001, -L)], 5, lambda i, j: (ICEA, ICEC)[j % 2], mt, T(*p))
    links(B, [(-15.2, -15.6, 11.6), (-10, -15.6, 9.2), (-5, -15.6, 8.6), (0, -15.7, 9.4), (5, -15.6, 8.4), (10, -15.6, 9.0), (15.2, -15.5, 11.8)], 0.23, mt); links(B, [(-15.2, -15.6, 11.6), (-17.6, -13, 10.4), (-17.7, -5, 8.6), (-17.6, 3, 10.0)], 0.23, mt)
    rbeam(B, (0.2, -15.9, 7.0), (3.0, 1.1, 3.2), 0.4, hx("#7D8790"), mt, "x", 0.15); handle(B, (-0.8, -15.9, 8.5), (1.2, -15.9, 8.5), (0, 0, 1.6), 0.3, STEEL, mt); turned(B, [(0.5, 0), (0.5, 0.2), (0.001, 0.25)], 8, BRASS, mt, fr((0.2, -16.4, 6.9), (0, -1, 0)))       # the padlock, rimed over
    for x, z in ((-7.6, 8.7), (7.6, 8.6)): sd[0] += 1; rock(B, (x, -15.4, z), (1.7, 1.0, 1.5), ICEA, mt, sd[0], 1, 0.3, False)
    for k in range(14):                                                                                                                # frost banked up against the stones, crystals growing out of it
        a = k / 14 * tau + 0.2; q = max(abs(math.cos(a)) / 17, abs(math.sin(a)) / 14.4); x, y = math.cos(a) / q, math.sin(a) / q; sd[0] += 1; rock(B, (x, y, 0.35), (rnd.uniform(1.8, 2.8), rnd.uniform(1.4, 2.1), rnd.uniform(0.9, 1.9)), frost, mt, sd[0], 1, 0.25)
        if k % 2: crystal(B, (x * 1.02, y * 1.02, 0.4), (math.cos(a) * 0.5, math.sin(a) * 0.4, 1), 0.7, rnd.uniform(2.4, 4.2), mt, sd[0], 5)
    B.finish("lib_camp1_cage_ice_ms4", ao=0.16, top=0.26, bounce=0.08)

@model
def lib_camp1_cage_ice_done_ms4():   # x -21.30 .. 21.79, y -28.30 .. 15.02, z -1.14 .. 8.99 (melted down; the puddles run out to the front)
    B = Builder(); st, mt = mats(B, "stone", "metal"); rnd = random.Random(SEED4 + 16); X, Y = 15.0, 13.0; plinth(B, st, mt, True); WAT = hx("#7FB4C8"); sd = 300
    def film(cx, cy, z, rx, ry, seed):                                                                                                  # a puddle: a ragged flat film, a pale rim of light
        n = 16; P = [(math.cos(k / n * tau) * rx * (1 + 0.30 * noise.noise(Vector((math.cos(k / n * tau) * 1.3, math.sin(k / n * tau) * 1.3, seed)))), math.sin(k / n * tau) * ry * (1 + 0.30 * noise.noise(Vector((math.cos(k / n * tau) * 1.3, math.sin(k / n * tau) * 1.3, seed + 5))))) for k in range(n)]
        O, I = ([B.bm.verts.new((cx + x * q, cy + y * q, z + h)) for x, y in P] for q, h in ((1, 0), (0.86, 0.05))); fs = [B.bm.faces.new([O[k], O[(k + 1) % n], I[(k + 1) % n], I[k]]) for k in range(n)]; paint(B, fs, hx("#C4E4EE"), mt); paint(B, [B.bm.faces.new(I)], WAT, mt)
    film(-4, -2, 3.52, 6.5, 4.6, 1); film(7, 4.5, 3.52, 4.6, 3.4, 2); film(-2.5, -21.0, 0.1, 9.5, 5.6, 3); film(10, -23.8, 0.1, 5.0, 3.6, 4)
    def stump(p, r, h, seed):                                                                                                           # what is left of a column: slumped, glassy, hollowed on top
        rows = []; R = random.Random(seed); lx, ly = R.uniform(-0.3, 0.3), R.uniform(-0.3, 0.3)
        for t, k in ((0, 1.5), (0.12, 1.15), (0.5, 0.86), (0.85, 0.62), (1.0, 0.36), (0.9, 0.12)): rows.append([Vector(p) + Vector((lx * t * h * 0.4 + math.cos(i / 8 * tau) * r * k * (1 + 0.22 * noise.noise(Vector((i * 1.4, seed, t)))), ly * t * h * 0.4 + math.sin(i / 8 * tau) * r * k * (1 + 0.22 * noise.noise(Vector((i * 1.4, seed, t + 4)))), h * t)) for i in range(8)])
        fs = loft(B, rows, ICEA, mt, (False, True), s=0.08, sharp=1.3); run(B, fs, lambda c: icy(0.10 + 0.72 * (c.z - p[2]) / h + 0.12 * noise.noise(Vector((c.x, c.y, seed)))))
    for a, b, n in (((-X, -Y, 3.2), (X, -Y, 3.2), 5), ((X, -Y, 3.2), (X, Y, 3.2), 4), ((X, Y, 3.2), (-X, Y, 3.2), 5), ((-X, Y, 3.2), (-X, -Y, 3.2), 4)):
        for k in range(n): sd += 1; p = Vector(a).lerp(Vector(b), (k + 0.55) / n); stump(p, rnd.uniform(1.4, 2.0), rnd.uniform(1.4, 5.7), sd)
    for k in range(17):                                                                                                                # shards that came down whole
        sd += 1; a = rnd.uniform(0, tau); x, y = rnd.uniform(-18, 19), -15.6 - rnd.uniform(0, 10.0); crystal(B, (x, y, 0.45), (math.cos(a), math.sin(a) * 0.6, rnd.uniform(0.05, 0.5)), rnd.uniform(0.55, 1.0), rnd.uniform(1.8, 4.2), mt, sd, 5)
    for k in range(5): sd += 1; crystal(B, (rnd.uniform(-9, 9), rnd.uniform(-6, 7), 3.7), (math.cos(k * 2.1), math.sin(k * 2.1), 0.2), 0.8, rnd.uniform(2.0, 3.6), mt, sd, 5)
    links(B, [(-13.5, -14.9, 3.9), (-10.0, -14.6, 3.7), (-7.2, -15.5, 1.5), (-6.4, -16.6, 0.5), (-2, -17.4, 0.4), (1.5, -16.2, 0.4), (6, -17.2, 0.4), (10.5, -16.4, 0.4)], 0.23, mt); rbeam(B, (12.6, -16.8, 0.75), (3.0, 3.0, 1.1), 0.3, hx("#7D8790"), mt, "x", 0.12); handle(B, (11.7, -18.2, 0.75), (13.4, -18.2, 0.75), (0.5, -1.6, 0), 0.28, STEEL, mt)
    for x, y in ((-20.4, -13), (20.8, -18), (-19.8, 2)): sd += 1; crystal(B, (x, y, 0.4), (0.7, 0.3, 0.3), 0.7, 2.0, mt, sd, 5)
    for k in range(5): a = k * 1.27; rock(B, (math.cos(a) * 17.6, 4 + math.sin(a) * 9.0, -0.35), (2.2, 1.5, 1.2), SNOWC, mt, k + 60, 1, 0.25)
    B.finish("lib_camp1_cage_ice_done_ms4", ao=0.18, top=0.24, bounce=0.06)

@model
def lib_salv_tractorb_ms4():   # x -20.70 .. 29.67, y +-8.60, z 1.17 .. 31.00 (the body; its tracks, lib_salv_tractor, lie beside it at y +-7 .. 15, fender tops 10.7; grille to -X)
    B = Builder(); mt, ru, cl, dc, wd = mats(B, "metal", "rusty", "cloth", "decal", "wood"); YE, GU, ST = hx("#E8AA30"), hx("#474E55"), hx("#7F8890"); K[0] = 0.8
    for s in (-1, 1): rbeam(B, (0.5, s * 5.6, 7.4), (36.5, 1.6, 3.2), 0.3, GU, ru, "x", 0.2)                                                      # the frame: two channels, cross members, a belly plate
    rbeam(B, (0.5, 0, 6.3), (35.5, 9.8, 0.8), 0.2, mul(GU, 0.8), ru, "x", 0.05)
    for x in (-17.4, -6, 5, 18): rbeam(B, (x, 0, 8.3), (1.2, 10, 1.6), 0.2, GU, ru, "y", 0.05)
    # the hood: a rolled sheet, narrower at the nose, a raised lid with a hinge line, louvres, latches
    def sec(x, w, top, q=0.0): return [(x, y, z) for y, z in [(-w, 9.3), (-w, top - 1.9)] + [(-w + 1.9 - math.cos(a) * 1.9, top - 1.9 + math.sin(a) * 1.9 - q) for a in (0.5, 1.05, pi / 2)] + [(0, top + 0.25)] + [(w - 1.9 + math.cos(a) * 1.9, top - 1.9 + math.sin(a) * 1.9 - q) for a in (pi / 2, 1.05, 0.5)] + [(w, top - 1.9), (w, 9.3)]]
    hw_, tp_ = (lambda x: 7.0 + (x + 18.4) / 21.0 * 0.4), (lambda x: 16.6 + (x + 18.4) / 21.0 * 0.9); loft(B, [sec(-18.9, 6.7, 16.3), sec(-18.4, hw_(-18.4), tp_(-18.4)), sec(2.6, hw_(2.6), tp_(2.6)), sec(3.0, 7.1, 17.2)], YE, mt, s=0.04, sharp=0.5)
    for x in (-9.0, -3.2): loft(B, [sec(x + d, hw_(x) + k, tp_(x) + k) for d, k in ((-0.24, -0.05), (-0.24, 0.13), (0.24, 0.13), (0.24, -0.05))], mul(YE, 0.88), mt, sharp=0.4)
    strut(B, (-17.6, 0, tp_(-17.6) + 0.22), (2.0, 0, tp_(2.0) + 0.22), 0.5, 0.45, 0.12, mul(YE, 0.85), mt, 0.07, 0.05)
    for s in (-1, 1):
        M = Rz(0) if s > 0 else Rz(pi)
        grab(B, lambda: [slats(B, x0, x0 + 4.4, 10.8, 15.2, hw_(x0 if s > 0 else -x0 - 4.4) + 0.12, 6, mul(YE, 0.8), mt, 0.36) for x0 in ((-15.6, -8.2, -2.2) if s > 0 else (11.2, 3.8, -2.2))], M)
        for x in (-10.0, -4.2, 1.6): rbeam(B, (x + 0.5, s * 7.34, 10.0), (1.0, 0.4, 0.5), 0.1, CHROME, mt, "x", 0.05)
        for k in range(5): rbeam(B, (-15.4 + k * 1.05, s * 3.0, tp_(-15.4 + k * 1.05)), (0.42, 3.6, 0.5), 0.1, INK, mt, "y", 0.05)
        # headlamps on brackets
        turned(B, [(0.5, 0), (1.1, 0.35), (1.35, 0.8), (1.35, 1.7), (1.2, 1.85), (1.1, 1.55)], 12, GU, mt, fr((-18.6, s * 5.0, 17.5), (-1, 0, 0))); turned(B, [(1.12, 0), (0.7, 0.3), (0.001, 0.38)], 12, hx("#FFF1BE"), mt, fr((-20.1, s * 5.0, 17.5), (-1, 0, 0))); rod(B, (-18.0, s * 5.0, 16.0), (-18.8, s * 5.0, 17.0), 0.35, 6, GU, mt)
        for x, z in ((-15.5, 7.6), (-8, 7.6), (0, 7.6), (8, 7.6), (15, 7.6)): bolt(B, (x, s * 6.4, z), (0, s, 0), 0.34, ST, mt)
    G = [(-6.2, 9.4), (6.2, 9.4), (6.2, 14.4), (5.0, 15.7), (-5.0, 15.7), (-6.2, 14.4)]; acrossx(B, G, -19.35, -18.6, 0.2, GU, mt)                 # the radiator: a cast surround, a deep core, bars, a guard
    acrossx(B, [(y * 0.86, 12.5 + (z - 12.5) * 0.84) for y, z in G], -19.42, -19.2, 0.05, INK, mt)
    for k in range(9): rbeam(B, (-19.55, -4.6 + k * 1.15, 12.5), (0.35, 0.42, 5.0), 0.05, ST, mt, "z", 0.05)
    turned(B, [(0.8, 0), (0.8, 0.3), (0.5, 0.45), (0.5, 0.75), (0.7, 0.85), (0.001, 1.05)], 9, BRASS, mt, T(-16.6, 0, 16.6)); rbeam(B, (-19.7, 0, 7.6), (1.6, 13.4, 2.6), 0.45, mul(YE, 0.95), ru, "y", 0.2)
    decal(B, (-20.53, 0, 7.6), (0, -1, 0), (0, 0, 1), 12.4, 1.9, 2, dc, crop=(0, 0, 1, 0.17))
    turned(B, [(1.35, 0), (1.35, 0.4), (0.85, 0.6), (0.85, 1.2), (1.5, 1.7), (1.5, 6.0), (0.85, 6.6), (0.80, 9.6), (0.62, 9.6), (0.6, 9.0), (0.001, 8.9)], 11, lambda i, k: RUSTC if k in (4, 5) else mul(GU, 0.9), ru, T(-10, 4.4, 16.9)); turned(B, [(0.95, 0), (0.7, 0.3), (0.001, 0.35)], 9, ST, mt, T(-10.3, 4.4, 26.9) @ Ry(-0.45))   # the stack: a rusted silencer, its flap open
    turned(B, [(0.75, 0), (0.75, 2.0), (1.25, 2.2), (1.35, 2.9), (0.9, 3.4), (0.001, 3.5)], 10, lambda i, k: GU if k < 2 else YE, mt, T(-5.4, -3.6, 17.1))
    # the operator's place: tread deck, a sprung seat with stitched cushions, levers, a dash with two dials, the canopy
    rbeam(B, (8.4, 0, 10.35), (13.8, 15.4, 0.8), 0.25, GU, ru, "x", 0.15)
    for k in range(5): rbeam(B, (3.4 + k * 1.0, 0, 10.82), (0.5, 9.0, 0.16), 0.05, ST, mt, "y", 0.03)
    turned(B, [(1.6, 10.7), (1.1, 11.1), (1.1, 12.2), (1.8, 12.5)], 9, GU, mt, T(10, 0, 0)); LE = hx("#8A5636")
    cushion(B, 5.0, 6.6, 1.5, LE, cl, T(10, 0, 12.5), mul(LE, 0.7), ((-0.9, -1.6), (-0.9, 1.6))); cushion(B, 5.4, 6.4, 1.3, LE, cl, T(13.3, 0, 16.6) @ Ry(-pi / 2 + 0.12), mul(LE, 0.7), ((0.4, -1.5), (0.4, 1.5))); prism(B, [(12.9, 12.6), (13.5, 12.6), (14.2, 19.0), (13.6, 19.0)], -3.0, 3.0, 0.1, GU, mt)
    for s in (-1, 1): rbeam(B, (10.4, s * 3.9, 15.2), (4.4, 0.9, 0.7), 0.25, mul(LE, 0.85), cl, "x", 0.12); rod(B, (11.8, s * 3.9, 15.0), (12.6, s * 3.6, 13.4), 0.24, 5, GU, mt)
    prism(B, [(2.9, 10.7), (4.4, 10.7), (4.4, 13.2), (3.6, 15.6), (2.9, 15.6)], -5.4, 5.4, 0.2, mul(YE, 0.9), ru)
    for k in range(3): dial(B, (4.12, -3.0 + k * 1.9, 14.55), (0.95, 0, 0.32), (0, 0, 1), 0.62, mt, dc)
    for y, c in ((2.8, RED), (3.9, GREENL)): turned(B, [(0.3, 0), (0.3, 0.2), (0.001, 0.4)], 7, c, mt, fr((4.1, y, 14.5), (0.95, 0, 0.32)))
    for y, l in ((-2.6, 0.3), (-1.4, -0.5), (1.6, 0.2), (2.8, -0.2)): rail(B, [(5.4, y, 10.8), (5.6, y, 13.2), (6.4 + l, y, 16.0)], 0.2, CHROME, mt, 5); ball(B, (6.45 + l, y, 16.3), (0.45, 0.45, 0.55), REDP if y > 2 else INK, mt, 7)
    for s in (-1, 1):
        rail(B, [(2.6, s * 7.0, 10.6), (2.9, s * 7.0, 20), (3.5, s * 7.0, 28.6), (4.4, s * 7.0, 30.0), (8, s * 7.0, 30.3), (12.4, s * 7.0, 30.0), (13.6, s * 7.0, 28.6), (14.2, s * 7.0, 20), (14.6, s * 7.0, 10.6)], 0.46, GU, mt, 7)
        for x in (2.6, 14.6): turned(B, [(0.95, 0), (0.95, 0.3), (0.5, 0.5)], 8, GU, mt, T(x, s * 7.0, 10.75))
        rail(B, [(14.2, s * 7.0, 19.5), (9, s * 7.0, 18.2), (7.2, s * 7.0, 14.5), (7.2, s * 7.0, 10.6)], 0.32, YE, mt, 6)
    for x in (3.9, 13.1): rod(B, (x, -7, 29.6), (x, 7, 29.6), 0.42, 7, GU, mt)
    CN = hx("#D2BD90"); cn = lambda k: (lambda c, m: mul(CN if int((c.y + 20) / 1.9) % 2 else hx("#A98A5C"), k * (0.94 + 0.1 * noise.noise(Vector((c.x * 0.4, c.y * 0.4, 3))))))
    can = lambda u, v: (1.7 + 13.4 * u, -8.4 + 16.8 * v, 30.85 - 0.55 * math.sin(v * pi) * math.sin(u * pi) - 0.7 * abs(2 * v - 1) ** 6 - 0.12 * math.sin(v * 9 * pi) * abs(2 * u - 1)); sheet(B, can, 6, 18, cn(1.0), cl, cn(0.72), 0.12, 0.1, 1.5)
    for e, o in ((0, -1), (1, 1)): sheet(B, (lambda u, v, e=e: (can(e, u)[0] + (0.10 if e else -0.10), can(e, u)[1], can(e, u)[2] - 0.05 - v * (1.0 + 0.55 * abs(math.sin(u * 9 * pi))))), 18, 1, cn(0.95), cl, cn(0.7), 0.08, 0.1, 1.5, flip=e == 1)
    # the winch behind: side plates, a drum of wound cable, the gear, the line and its hook
    for s in (-1, 1): prism(B, [(15.2, 7.0), (22.5, 5.8), (26.0, 8.0), (27.0, 12.0), (25.6, 15.4), (22.4, 16.8), (19.6, 15.8), (17.6, 12.2), (15.2, 11.2)], s * 7.5, s * 8.5, 0.18, YE, ru); knob(B, (22, s * 8.3, 11.6), (0, s, 0), 1.5, 0.3, GU, mt, 12); [bolt(B, (22 + math.cos(a) * 3.0, s * 8.45, 11.6 + math.sin(a) * 3.0), (0, s, 0), 0.32, ST, mt) for a in (0.4, 1.7, 3.0, 4.3, 5.6)]
    prof = [(3.2, -7.4), (4.6, -7.3), (4.6, -6.7)] + [(3.7 + 0.25 * (k % 2), -6.6 + k * 1.1) for k in range(13)] + [(4.6, 6.7), (4.6, 7.3), (3.2, 7.4)]; turned(B, prof, 16, lambda i, k: ST if k < 2 or k > 14 else hx("#6B6A66") if k % 2 else hx("#4A4844"), mt, T(22, 0, 11.6) @ Rx(pi / 2))
    swept(B, [(24.6, 0.8, 8.9), (26.4, 0.4, 6.6), (27.4, 0.0, 4.6)], 0.28, hx("#5A5956"), mt, 6, 3); turned(B, [(0.35, 0), (0.75, 0.3), (0.75, 1.1), (0.4, 1.4)], 8, YE, mt, T(27.4, 0, 3.4)); pipe(B, [(27.4, 0, 3.6), (27.35, 0, 2.6), (27.9, 0, 1.75), (28.8, 0, 1.75), (29.25, 0, 2.6), (29.1, 0, 3.4)], [0.40, 0.5, 0.56, 0.5, 0.38, 0.15], ST, mt, 7, 2)
    for k, c in enumerate((hx("#C2452F"), hx("#64783F"))):                                                                              # jerrycans strapped down, the tool chest
        y = -5.2 + k * 3.2; stack(B, [(1.05, 1.35, 0.35, 10.75), (1.15, 1.45, 0.4, 11.0), (1.15, 1.45, 0.4, 14.8), (0.95, 1.2, 0.35, 15.2)], c, ru, 2, off=(16.0, y)); acrossx(B, [(y - 0.9, 11.6), (y + 0.9, 11.6), (y + 0.9, 14.2), (y - 0.9, 14.2)], 14.72, 17.28, 0.1, mul(c, 1.15), mt); handle(B, (16, y - 0.9, 15.1), (16, y + 0.9, 15.1), (0, 0, 0.7), 0.2, mul(c, 0.8), mt); turned(B, [(0.4, 0), (0.4, 0.5), (0.001, 0.6)], 7, BRASS, mt, T(16.7, y + 0.8, 15.0))
    rbeam(B, (16.0, 4.2, 12.1), (3.2, 5.4, 2.6), 0.2, hx("#3F6E78"), mt, "y", 0.12); rbeam(B, (16.0, 4.2, 13.6), (3.4, 5.6, 0.6), 0.2, hx("#4C808A"), mt, "y", 0.12); rbeam(B, (14.25, 4.2, 13.0), (0.25, 0.9, 0.9), 0.06, BRASS, mt, "z", 0.05)
    B.finish("lib_salv_tractorb_ms4", ao=0.24, top=0.24, bounce=0.05)

# ==== batch 3: cranes and the crawler's stack ===========================================================================
CRY, CRG, CRS, WIRE = hx("#E4A92C"), hx("#454C54"), hx("#8A939B"), hx("#3A3B3D")
def sheave(B, c, d, R, w, col, mt, seg=14):
    """a grooved pulley with its pin"""
    turned(B, [(0.001, -w * 0.75), (R * 0.26, -w * 0.72), (R * 0.3, -w * 0.35), (R * 0.78, -w * 0.30), (R, -w / 2), (R, -w * 0.38), (R * 0.84, 0), (R, w * 0.38), (R, w / 2), (R * 0.78, w * 0.30), (R * 0.3, w * 0.35), (R * 0.26, w * 0.72), (0.001, w * 0.75)], seg, lambda i, k: STEEL if k in (0, 1, 10, 11) else mul(col, 0.6) if k in (5, 6) else col, mt, fr(c, d))
def hookblock(B, p, s, col, mt, dc, ax=(0, 1, 0)):
    """a crane's lower block: cheek plates round two sheaves, a swivel, a forged hook with its latch; p = its top"""
    p = Vector(p)
    def f():
        for q in (-1, 1): prism(B, [(-1.0, 0.1), (-1.9, -1.2), (-1.9, -2.7), (-0.9, -4.3), (0.9, -4.3), (1.9, -2.7), (1.9, -1.2), (1.0, 0.1)], q * 1.15, q * 1.42, 0.12, col, mt); bolt(B, (0, q * 1.42, -1.9), (0, q, 0), 0.5, STEEL, mt); [bolt(B, (x, q * 1.42, z), (0, q, 0), 0.2, STEEL, mt) for x, z in ((-1.1, -0.9), (1.1, -0.9), (0, -3.6))]
        for q in (-0.55, 0.55): sheave(B, (0, q, -1.9), (0, 1, 0), 1.55, 0.7, CRG, mt, 12)
        turned(B, [(0.7, -4.2), (0.95, -4.5), (0.95, -5.1), (0.6, -5.4), (0.45, -5.6)], 9, STEEL, mt, ID)
        pipe(B, [(0, 0, -5.2), (0, 0, -6.4), (-0.25, 0, -7.3), (0.55, 0, -8.5), (1.8, 0, -8.4), (2.35, 0, -7.4), (2.15, 0, -6.7)], [0.42, 0.45, 0.62, 0.72, 0.58, 0.40, 0.16], hx("#6E767E"), mt, 7, 2); rod(B, (0.2, 0, -6.2), (1.95, 0, -6.9), 0.14, 5, STEEL, mt, caps=True)
    grab(B, f, T(*p) @ Matrix.Scale(s, 4) @ Rz(math.atan2(ax[1], ax[0]) - pi / 2))
def boom(B, a, b, wa, ha, wb, hb, n, rc, rl, col, mt, side=Vector((1, 0, 0)), lace=None):
    """a lattice boom from a to b: four round chords, zigzag lacing on all sides, a frame at both ends"""
    a, b = Vector(a), Vector(b); d = (b - a).normalized(); up = side.cross(d).normalized(); up = up if up.z > 0 else -up; lace = lace or col
    P = lambda t, i: a.lerp(b, t) + side * (wa + (wb - wa) * t) / 2 * (1 if i in (0, 3) else -1) + up * (ha + (hb - ha) * t) / 2 * (1 if i < 2 else -1)
    for i in range(4): rod(B, P(0, i), P(1, i), rc, 7, col, mt)
    for f in range(4):
        i, j = f, (f + 1) % 4
        for k in range(n): u, v = (i, j) if (k + f) % 2 else (j, i); rod(B, P(k / n, u), P((k + 1) / n, v), rl, 4, lace, mt)
        for t in (0, 1): rod(B, P(t, i), P(t, j), rl * 1.4, 5, col, mt)
    for t in (0.34, 0.67): [turned(B, [(rc * 1.0, -0.5), (rc * 1.55, -0.42), (rc * 1.55, 0.42), (rc, 0.5)], 7, CRG, mt, fr(P(t, i), d)) for i in range(4)]            # bolted joints
    return P

@model
def lib_salv_crane_ms4():   # x +-33.50, y +-20.00, z -0.04 .. 70.34 (the gantry's two A frames on their rails; the top, lib_salv_craneb, has the same origin)
    B = Builder(); mt, ru, wd, dc = mats(B, "metal", "rusty", "wood", "decal"); rnd = random.Random(SEED4 + 21); K[0] = 0.8
    for X in (-30, 30):
        for k in range(8): y = -17.5 + k * 5.0; rbeam(B, (X + rnd.uniform(-0.2, 0.2), y, 0.12), (6.8 + rnd.uniform(-0.3, 0.2), 2.0, 0.8), 0.12, mul(OAKD, rnd.uniform(0.75, 1.05)), wd, "x", 0.08, 0.05)
        for q in (-1.5, 1.5):
            loft(B, [[(X + q + a, y, z) for a, z in ((-0.7, 0.5), (0.7, 0.5), (0.2, 0.75), (0.2, 1.0), (0.42, 1.1), (0.42, 1.42), (-0.42, 1.42), (-0.42, 1.1), (-0.2, 1.0), (-0.2, 0.75))] for y in (-20, 20)], lambda c, n: CHROME if n.z > 0.8 and c.z > 1.3 else RUSTC, ru, sharp=0.5)
        for s in (-1, 1): rbeam(B, (X, s * 19.4, 2.0), (4.6, 1.0, 2.0), 0.25, REDP, mt, "x", 0.12)                                            # end stops
        rbeam(B, (X, 0, 3.7), (3.4, 33.0, 2.0), 0.35, CRG, ru, "y", 0.25)                                                                  # the bogie beam, four flanged wheels in their yokes
        for s in (-1, 1):
            for yy in (13.6, 9.0):
                for q in (-1, 1): prism(B, [(s * yy - 1.0, 3.6), (s * yy + 1.0, 3.6), (s * yy + 0.6, 1.9), (s * yy - 0.6, 1.9)], 0, 0, 0.0, CRG, mt) if False else acrossx(B, [(s * yy - 1.1, 3.9), (s * yy + 1.1, 3.9), (s * yy + 0.7, 2.1), (s * yy - 0.7, 2.1)], X + q * 2.1 - 0.2, X + q * 2.1 + 0.2, 0.08, CRG, mt)
                turned(B, [(1.9, -2.0), (1.9, -1.0), (1.45, -0.9), (1.45, 0.9), (1.9, 1.0), (1.9, 2.0), (0.001, 2.0)] if False else [(0.001, -2.35), (0.5, -2.3), (0.5, -1.9), (1.05, -1.9), (1.05, -0.9), (1.45, -0.9), (1.45, 0.9), (1.05, 0.9), (1.05, 1.9), (0.5, 1.9), (0.5, 2.3), (0.001, 2.35)], 12, lambda i, k: CHROME if k in (4, 5, 6) else STEEL, mt, fr((X, s * yy, 2.55), (1, 0, 0)))
            decal(B, (X, s * 16.56, 3.7), (-s, 0, 0), (0, 0, 1), 3.2, 1.5, 2, dc, crop=(0, 0, 0.8, 0.4)); turned(B, [(0.7, 0), (0.7, 0.9), (1.0, 1.0), (1.0, 1.4), (0.001, 1.5)], 9, REDP, mt, fr((X, s * 16.5, 5.2 - 0.9), (0, s, 0)))
        L = lambda s, z: Vector((X, s * (14.0 - 12.4 * (z - 4) / 66), z))
        for s in (-1, 1):                                                                                                              # the legs: tapered box sections with edge plates, bolted splices
            a, b = L(s, 4.6), L(s, 69.6); F = fr(a, b - a); H = (b - a).length
            grab(B, lambda: loft(B, [[(x, y, z) for x, y in tube(w, d, 0.18, 1)] for z, w, d in ((0, 1.55, 1.75), (H * 0.33, 1.4, 1.5), (H * 0.66, 1.25, 1.25), (H, 1.1, 1.05))], CRY, ru, s=0.03, sharp=0.5), F)
            grab(B, lambda: [loft(B, [[(e * (w + 0.12) + u, v, z) for u, v in ((-0.14, -d - 0.22), (0.14, -d - 0.22), (0.14, d + 0.22), (-0.14, d + 0.22))] for z, w, d in ((0, 1.55, 1.75), (H, 1.1, 1.05))], mul(CRY, 0.86), ru, sharp=0.4) for e in (-1, 1)], F)
            for t, w in ((0.34, 1.62), (0.67, 1.45)): grab(B, lambda: [rbeam(B, (0, 0, H * t), (w * 2 + 0.7, w * 2 + 0.7, 1.7), 0.2, CRG, mt, "z", 0.1)] + [bolt(B, (e * (w + 0.36), q, H * t + h), (e, 0, 0), 0.22, STEEL, mt) for e in (-1, 1) for q in (-0.9, 0.9) for h in (-0.5, 0.5)], F)
            stack(B, [(2.3, 2.5, 0.4, 4.6), (2.3, 2.5, 0.4, 5.2), (1.9, 2.1, 0.35, 5.5)], CRG, mt, 2, off=(X, s * 13.9)); [bolt(B, (X + e * 1.9, s * 13.9 + q * 2.1, 5.2), (0, 0, 1), 0.34, STEEL, mt) for e in (-1, 1) for q in (-1, 1)]
            grab(B, lambda: decal(B, (0, 0, 0), (1, 0, 0), (0, 0, 1), 2.4, 5.0, 2, dc, crop=(0, 0, 0.45, 1)), T(*(L(s, 10.0) + Vector((0, s * 1.75, 0)))) @ Rz(0 if s < 0 else pi) @ Rx(-0.186)) if False else None
        zs = (7.0, 22.0, 36.5, 50.0, 62.0)                                                                                               # ties and crossed angles, gussets where they meet
        for i, z in enumerate(zs[1:]): p, q = L(-1, z), L(1, z); rbeam(B, (p + q) / 2, (1.5, (q - p).length - 1.4, 1.2), 0.2, CRS, mt, "y", 0.1); [acrossx(B, [(s * (abs(p.y) - 1.0), z + 1.9), (s * (abs(p.y) - 3.4), z), (s * (abs(p.y) - 1.0), z - 2.2)], X - 0.95, X - 0.78, 0.04, mul(CRY, 0.8), mt) for s in (-1, 1)]
        for z0, z1 in zip(zs, zs[1:]): rod(B, L(-1, z0) + Vector((0.35, 0.9, 0.3)), L(1, z1) + Vector((0.35, -0.8, -0.8)), 0.34, 6, CRS, mt); rod(B, L(1, z0) + Vector((-0.35, -0.9, 0.3)), L(-1, z1) + Vector((-0.35, 0.8, -0.8)), 0.34, 6, CRS, mt)
        rbeam(B, (X, 0, 68.4), (3.6, 6.4, 3.5), 0.4, CRY, ru, "y", 0.25)                                                                  # the head, its bolts and a grease nipple
        for e in (-1, 1):
            for y in (-2.2, 0, 2.2): bolt(B, (X + e * 1.8, y, 68.4), (e, 0, 0), 0.36, STEEL, mt)
    A = lambda s, z: Vector((30 + 2.0, -(14.0 - 12.4 * (z - 4) / 66) + s, z))                                                            # the climbing irons up the east frame
    for s in (-0.75, 0.75): rod(B, A(s, 6), A(s, 67), 0.17, 5, CRS, mt)
    for k in range(20): z = 7.5 + k * 3.0; rod(B, A(-0.75, z), A(0.75, z), 0.13, 4, CRS, mt)
    B.finish("lib_salv_crane_ms4", ao=0.22, top=0.24, bounce=0.05)

@model
def lib_salv_craneb_ms4():   # x -40.10 .. 35.00, y -10.10 .. 9.00, z 4.00 .. 80.20 (the girder z 69.8 .. 74.2, trolley and hook at x 8, the cab on the west leg)
    B = Builder(); mt, ru, dc, wd = mats(B, "metal", "rusty", "decal", "wood"); K[0] = 0.8; Zt = 74.2
    for s in (-1, 1): rbeam(B, (0, s * 1.35, 72.0), (69.0, 0.4, 3.8), 0.06, CRG, ru, "x", 0.05)                                             # the girder: two webs between flanges, stiffeners, end plates
    for z in (70.05, 73.95): rbeam(B, (0, 0, z), (69.6, 4.4, 0.46), 0.1, mul(CRG, 1.25), ru, "x", 0.05)
    for k in range(13):
        x = -33 + k * 5.5
        for s in (-1, 1): prism(B, [(x - 0.14, 70.3), (x + 0.14, 70.3), (x + 0.14, 73.7), (x - 0.14, 73.7)], s * 1.5, s * 2.1, 0.03, mul(CRG, 1.35), mt)
    for e in (-1, 1):
        rbeam(B, (e * 34.7, 0, 72.0), (0.6, 4.6, 4.5), 0.2, CRY, mt, "x", 0.05)
        for s in (-1, 1): [decal(B, (e * (31.2 - 0.001) + i * 0.0 - e * 0, s * 1.62, 72.0), (-s, 0, 0), (0, 0, 1), 5.0, 3.2, 2, dc)for i in (0,)]
        rbeam(B, (e * 32.4, 0, 75.0), (1.2, 3.4, 1.8), 0.25, REDP, mt, "x", 0.1)
    for s in (-0.95, 0.95): rbeam(B, (0, s, Zt + 0.22), (66, 0.55, 0.5), 0.1, CHROME, mt, "x", 0.05)                                          # the trolley's rails
    for s in (-1, 1):                                                                                                                  # a walkway with its rail along each side
        rail(B, [(-32.6, s * 2.8, 74.1), (-32.6, s * 2.8, 77.7), (-31.8, s * 2.8, 78.1), (31.8, s * 2.8, 78.1), (32.6, s * 2.8, 77.7), (32.6, s * 2.8, 74.1)], 0.26, CRY, mt, 5); rod(B, (-32.6, s * 2.8, 76.1), (32.6, s * 2.8, 76.1), 0.18, 4, CRS, mt)
        for k in range(9): x = -26.0 + k * 6.5; rod(B, (x, s * 2.8, 74.0), (x, s * 2.8, 78.0), 0.2, 5, CRY, mt); prism(B, [(x - 0.2, 73.8), (x + 0.2, 73.8), (x + 0.2, 74.2), (x - 0.2, 74.2)], s * 2.0, s * 3.1, 0.03, CRG, mt)
    rbeam(B, (8, 0, 75.9), (9.4, 5.0, 1.1), 0.25, CRY, ru, "x", 0.15)                                                                  # the trolley: frame, wheels, the rope drum in its cheeks, motor and gearbox
    for dx in (-3.1, 3.1): rod(B, (8 + dx, -2.6, 75.3), (8 + dx, 2.6, 75.3), 0.3, 6, STEEL, mt); [turned(B, [(0.8, -0.35), (0.85, 0.25), (1.2, 0.3), (1.2, 0.5), (0.4, 0.55), (0.001, 0.7)], 12, STEEL, mt, fr((8 + dx, s * 0.95, 75.45), (0, s, 0))) for s in (-1, 1)]
    turned(B, [(1.9, -2.3), (1.9, -2.0)] + [(1.45 + 0.14 * (k % 2), -1.9 + k * 0.42) for k in range(10)] + [(1.9, 2.0), (1.9, 2.3), (0.001, 2.3)], 14, lambda i, k: CRG if k < 1 or k > 11 else hx("#6B6A66") if k % 2 else WIRE, mt, T(7.2, 0, 77.9) @ Rx(pi / 2))
    for s in (-1, 1): loft(B, [[(x, y, z) for x, z in ((5.4, 76.3), (9.2, 76.3), (8.2, 79.4), (6.2, 79.4))] for y in (s * 2.42, s * 2.72)], CRY, mt); bolt(B, (7.2, s * 2.65, 77.9), (0, s, 0), 0.5, STEEL, mt)
    turned(B, [(0.7, -1.6), (1.1, -1.5), (1.15, -0.8), (1.15, 0.9), (1.0, 1.0), (1.0, 1.5), (0.3, 1.6), (0.3, 2.2)], 12, hx("#3E7A8C"), mt, T(10.9, 0, 77.6) @ Rx(pi / 2)); [rbeam(B, (10.9 + math.cos(a) * 1.17, 0.0, 77.6 + math.sin(a) * 1.17), (0.16, 1.7, 0.16), 0.03, hx("#336675"), mt, "y", 0.03) for a in (0.3, 0.9, 1.57, 2.2, 2.8)]
    for dx in (-1.2, 1.2): rod(B, (8 + dx, 0, 76.2), (8 + dx, 0, 34.6), 0.24, 6, WIRE, mt)
    hookblock(B, (8, 0, 35.4), 1.02, CRY, mt, dc)
    # the operator's cab: framed glass on three sides, a rain roof, a platform with a rail; its brackets to the leg
    cx, cy = -36.0, -6.0; GL = hx("#8FC4D8"); rbeam(B, (cx, cy, 17.5), (7.6, 7.8, 0.8), 0.2, CRG, ru, "x", 0.12)
    stack(B, [(3.3, 3.3, 0.5, 17.8), (3.3, 3.3, 0.5, 20.6)], CRY, mt, 2, off=(cx, cy)); stack(B, [(3.75, 3.85, 0.6, 25.6), (4.05, 4.05, 0.7, 25.9), (4.05, 4.05, 0.7, 26.2), (3.2, 3.2, 0.7, 26.7)], CRG, mt, 2, off=(cx, cy))
    stack(B, [(3.05, 3.05, 0.4, 20.5), (3.05, 3.05, 0.4, 25.7)], lambda c, n: mul(GL, 0.55 + 0.5 * max(0, (c.z - 20) / 6) + 0.1 * n.x), mt, 1, off=(cx, cy))
    for sx in (-1, 1):
        for sy in (-1, 1): rbeam(B, (cx + sx * 3.05, cy + sy * 3.05, 23.1), (0.55, 0.55, 5.4), 0.1, CRY, mt, "z", 0.05)
        rbeam(B, (cx + sx * 3.12, cy, 23.1), (0.22, 0.35, 5.0), 0.05, CRY, mt, "z", 0.05); rbeam(B, (cx, cy + sx * 3.12, 23.1), (0.35, 0.22, 5.0), 0.05, CRY, mt, "z", 0.05)
    decal(B, (cx, cy - 3.33, 19.2), (1, 0, 0), (0, 0, 1), 2.4, 1.9, 5, dc); turned(B, [(0.55, 0), (0.7, 0.3), (0.7, 0.9), (0.5, 1.2)], 9, CRG, mt, fr((cx - 1.8, cy - 3.6, 25.2), (0, -1, -0.5))); disc(B, (cx - 1.8, cy - 4.55, 24.72), (0, -1, -0.5), (0, 0, 1), 0.55, 4, dc, 9, 0.1, hx("#FFF0BE"))
    rail(B, [(cx - 3.6, cy + 3.6, 17.9), (cx - 3.6, cy + 3.6, 20.9), (cx - 3.6, cy + 5.6, 20.9), (cx - 3.6, cy + 5.6, 17.9)], 0.2, CRY, mt, 5); rbeam(B, (cx, cy + 4.8, 17.6), (7.4, 2.2, 0.4), 0.1, mul(CRG, 1.3), mt, "x", 0.05)
    for y in (cy - 2.4, cy + 2.4): strut(B, (cx + 2.8, y, 17.2), (-31.0, y * 0.9, 12.6), 0.6, 0.6, 0.1, CRG, mt); rbeam(B, (-32.4, y, 18.0), (3.6, 0.7, 0.9), 0.15, CRG, mt, "x", 0.05)
    for s in (-0.8, 0.8): rod(B, (-33.2, 1.6 + s, 4.2), (-33.2, 1.6 + s, 21.0), 0.18, 5, CRS, mt)
    for k in range(9): rod(B, (-33.2, 0.8, 5.4 + k * 1.7), (-33.2, 2.4, 5.4 + k * 1.7), 0.13, 4, CRS, mt)
    # the motor box below it: doors, louvres, a gauge, its cable up to the cab
    stack(B, [(2.7, 2.8, 0.4, 5.9), (2.9, 3.0, 0.4, 6.2), (2.9, 3.0, 0.4, 13.4), (3.1, 3.2, 0.5, 13.6), (3.1, 3.2, 0.5, 14.0), (2.4, 2.5, 0.5, 14.3)], lambda c, n: hx("#3E7A8C") if c.z < 13.5 else CRG, ru, 2, off=(-36, 6)); rbeam(B, (-36, 6, 5.5), (6.4, 6.4, 0.7), 0.15, CRG, mt, "x", 0.05)
    grab(B, lambda: slats(B, -2.1, 2.1, 7.2, 10.6, 0, 6, hx("#336675"), mt, 0.34), T(-38.93, 6, 0) @ Rz(pi / 2)); decal(B, (-38.94, 6, 12.1), (0, -1, 0), (0, 0, 1), 1.7, 1.5, 5, dc); dial(B, (-36.0, 2.98, 11.4), (0, -1, 0), (0, 0, 1), 0.7, mt, dc)
    for y in (3.6, 8.4): strut(B, (-34.0, y, 5.4), (-31.2, y, 4.9), 0.7, 0.7, 0.1, CRG, mt)
    swept(B, [(-36, 5.0, 14.1), (-36.4, 3.4, 16.2), (-35.6, 1.0, 16.4), (-35.4, -1.4, 17.4)], 0.28, WIRE, mt, 6, 3)
    turned(B, [(0.9, 74.1), (0.9, 74.8), (0.62, 74.9)], 10, CRG, mt, T(-6, 0, 0)); turned(B, [(0.62, 74.8), (0.7, 75.4), (0.5, 76.1), (0.001, 76.3)], 10, hx("#FF9A2A"), mt, T(-6, 0, 0))              # the beacon
    B.finish("lib_salv_craneb_ms4", ao=0.12, top=0.24, bounce=0.05)

def cabhouse(B, mt, ru, dc, z0, w, y0, y1, h, col, cx, cabw):
    """a slewing crane's house: a rounded engine cover with louvres and a rail, counterweights behind, the driver's cab with slanting glass in front (to -Y)"""
    GL = hx("#8FC4D8"); d = y1 - y0
    rbeam(B, (0, (y0 + y1) / 2, z0 + 0.5), (w, d + 1.0, 1.1), 0.3, CRG, ru, "y", 0.2)
    ye = y0 + 5.0; hh = h * 0.80
    loft(B, [[(x, y, z0 + 1.0 + (z)) for x, z in [(-w / 2 + 0.5, 0), (-w / 2 + 0.5, hh - 1.6), (-w / 2 + 1.0, hh - 0.6), (-w / 2 + 2.1, hh), (0, hh + 0.35), (w / 2 - 2.1, hh), (w / 2 - 1.0, hh - 0.6), (w / 2 - 0.5, hh - 1.6), (w / 2 - 0.5, 0)]] for y in (ye - 1.5, y1 - 2.2)], col, ru, s=0.04, sharp=0.5)
    for y in (ye + 2.6, y1 - 3.0): loft(B, [[(x, y + q, z0 + 1.0 + z) for x, z in [(-w / 2 + 0.36, 0), (-w / 2 + 0.36, hh - 1.55), (-w / 2 + 0.9, hh - 0.48), (-w / 2 + 2.05, hh + 0.13), (0, hh + 0.48), (w / 2 - 2.05, hh + 0.13), (w / 2 - 0.9, hh - 0.48), (w / 2 - 0.36, hh - 1.55), (w / 2 - 0.36, 0)]] for q in (-0.2, 0.2)], mul(col, 0.8), mt, sharp=0.5)
    for s in (-1, 1): grab(B, lambda: slats(B, -(y1 - ye - 7.4) / 2, (y1 - ye - 7.4) / 2, z0 + 2.4, z0 + hh - 1.4, 0, 6, mul(col, 0.8), mt, 0.36), T(s * (w / 2 - 0.5), (ye + y1) / 2 - 0.2, 0) @ Rz(-s * pi / 2))
    for k in range(3): rbeam(B, (0, y1 - 1.0, z0 + 2.3 + k * (hh - 1.0) / 3), (w - 0.6 - k * 0.5, 2.2, (hh - 1.0) / 3 - 0.12), 0.4, mul(CRG, 0.9 + 0.12 * (k % 2)), ru, "x", 0.25)      # cast weights
    decal(B, (0, y1 + 0.11, z0 + 2.3), (-1, 0, 0), (0, 0, 1), w - 2.4, 1.2, 2, dc, crop=(0, 0, 1, 0.16))
    X, H = cx, h                                                                                                                       # the cab
    sec = [(y0 + 0.2, 0.9), (ye, 0.9), (ye, H), (y0 + 1.3, H), (y0 + 0.2, H * 0.46)]; acrossx(B, [(y, z0 + z) for y, z in sec], X - cabw / 2, X + cabw / 2, 0.22, mul(col, 1.08), mt)
    def g_(a, b, c_, d_): B.quad([a, b, c_, d_], GL, mt)
    n = Vector((0, -(H * 0.54), 1.1)).normalized(); P = lambda u, t: Vector((X + u * (cabw / 2 - 0.55), y0 + 0.2 + 1.1 * t, z0 + H * 0.46 + H * 0.54 * t)) + n * 0.05
    fs = [B.bm.faces.new([B.bm.verts.new(q) for q in (P(-1, 0.10), P(1, 0.10), P(1, 0.86), P(-1, 0.86))])]; paint(B, fs, GL, mt); run(B, fs, lambda c: mul(GL, 0.55 + 0.5 * (c.z - z0 - H * 0.46) / (H * 0.54)))
    rod(B, P(0, 0.06), P(0, 0.9), 0.16, 5, mul(col, 0.8), mt); rod(B, P(0.35, 0.10) + n * 0.12, P(0.75, 0.62) + n * 0.12, 0.09, 4, INK, mt)
    for s in (-1, 1): panel(B, (X + s * cabw / 2, (y0 + ye) / 2 + 0.4, z0 + H * 0.70), (0, s, 0), (0, 0, 1), (ye - y0) * 0.62, H * 0.40, 0.3, 0.14, mul(col, 0.8), mt, glass=mt, fw=0.3, gcol=mul(GL, 0.85), n=2)
    rbeam(B, (X, (y0 + ye) / 2 + 0.55, z0 + H + 0.12), (cabw + 0.7, ye - y0 + 0.2, 0.5), 0.2, CRG, mt, "x", 0.1)
    for s in (-1, 1): turned(B, [(0.45, 0), (0.62, 0.25), (0.62, 0.8), (0.5, 0.95)], 9, CRG, mt, fr((X + s * cabw * 0.32, y0 + 1.2, z0 + H + 0.6), (0, -1, -0.15))); disc(B, (X + s * cabw * 0.32, y0 + 0.30, z0 + H + 0.46), (0, -1, -0.15), (0, 0, 1), 0.5, 4, dc, 9, 0.1, hx("#FFF0BE"))
    return hh
def jib(B, mt, ru, dc, base, tip, w0, w1, n, col, lace, mast, back, hang, blk, s, rc):
    """the boom with its head pulley, the A-frame, pendants, hoist rope and block"""
    base, tip, mast = Vector(base), Vector(tip), Vector(mast); boom(B, base, tip, w0, w0 * 0.72, w1, w1 * 0.8, n, rc, rc * 0.5, col, mt, lace=lace)
    d = (tip - base).normalized()
    for q in (-1, 1): strut(B, tip + Vector((q * w1 * 0.55, 0, 0)) - d * 1.2, tip + Vector((q * w1 * 0.55, 0, 0)) + d * 1.4, 0.35, 1.8, 0.1, col, mt); knob(B, base + Vector((q * (w0 / 2 - 0.1), 0, 0)), (q, 0, 0), 1.1, 0.7, CRG, mt, 10)
    sheave(B, tip + d * 0.5, (1, 0, 0), 1.35, 0.8, CRG, mt, 14); hx_ = Vector((tip.x, (tip + d * 0.5).y - 1.15, 0))
    for q in (-1, 1):
        rod(B, mast + Vector((q * 1.1, 0, 0)), Vector((q * 3.2, base.y + 7.0, base.z - 1.0)), 0.42, 6, CRS, mt); rod(B, mast + Vector((q * 1.1, 0, 0)), Vector((q * 3.2, back, base.z - 1.6)), 0.36, 6, CRS, mt); rod(B, mast + Vector((q * 0.9, 0, 0.2)), tip + Vector((q * w1 * 0.55, 0, 0.6)), 0.17, 5, WIRE, mt)
    rod(B, mast + Vector((-1.5, 0, 0)), mast + Vector((1.5, 0, 0)), 0.5, 8, CRG, mt, caps=True); [sheave(B, mast + Vector((q, 0, 0)), (1, 0, 0), 0.95, 0.5, CRG, mt, 10) for q in (-0.6, 0.6)]
    rod(B, Vector((0, back - 3.0, base.z)), mast + Vector((0, 0.9, 0)), 0.15, 5, WIRE, mt); rod(B, mast + Vector((0, -0.9, 0.3)), tip + d * 0.5 + Vector((0, 0.3, 1.3)), 0.15, 5, WIRE, mt)
    for q in (-0.35, 0.35): rod(B, (hx_.x + q, hx_.y, tip.z + 0.4), (hx_.x + q, hx_.y, hang), 0.15, 5, WIRE, mt)
    hookblock(B, (hx_.x, hx_.y, hang + 0.6), s, blk, mt, dc, (1, 0, 0))

@model
def lib_cr_crane_ms4():   # x +-10.00, y -59.70 .. 12.14, z 0 .. 59.97 (the crawler's roof crane; hook at y -58, z 16)
    B = Builder(); mt, ru, dc = mats(B, "metal", "rusty", "decal"); K[0] = 0.8; OC = hx("#C08A3C")
    turned(B, [(10.0, 0), (10.0, 0.7), (9.3, 1.0), (8.6, 1.1), (8.6, 1.9), (9.0, 2.0), (9.0, 2.8), (8.0, 3.1), (0.001, 3.1)], 24, lambda i, k: STEEL if k in (4, 5) else CRG if k < 3 else mul(CRG, 1.15), ru, ID); [bolt(B, pol(k / 14 * tau, 9.55, 0.85), (0, 0, 1), 0.34, STEEL, mt) for k in range(14)]
    hh = cabhouse(B, mt, ru, dc, 2.9, 14.4, -7.6, 11.6, 11.0, OC, -4.0, 5.2)
    rail(B, [(6.4, -1.8, 12.2), (6.4, -1.8, 14.4), (6.4, 8.0, 14.4), (6.4, 8.0, 12.2)], 0.2, CRY, mt, 5); turned(B, [(0.8, 0), (0.8, 2.6), (1.0, 2.7), (1.0, 3.2), (0.7, 3.2), (0.6, 2.8)], 10, RUSTC, ru, T(4.6, 7.0, 12.5))
    turned(B, [(1.7, -3.0), (1.7, -2.6)] + [(1.25 + 0.14 * (k % 2), -2.5 + k * 0.6) for k in range(9)] + [(1.7, 2.6), (1.7, 3.0), (0.001, 3.0)], 12, lambda i, k: CRG if k < 1 or k > 10 else hx("#6B6A66") if k % 2 else WIRE, mt, T(1.4, 4.2, 14.0) @ Ry(pi / 2)); [prism(B, [(-1.9 + s * 3.3 + 0.0, 0), (0, 0), (0, 0)], 0, 0, 0, CRG, mt) for s in ()]
    for q in (-1.9, 4.7): acrossx(B, [(2.4, 12.4), (6.0, 12.4), (5.0, 14.8), (3.4, 14.8)], q - 0.18, q + 0.18, 0.06, CRG, mt)
    jib(B, mt, ru, dc, (1.4, -4.6, 9.6), (0, -57.2, 57.2), 5.4, 2.4, 10, hx("#C4603A"), hx("#A24E30"), (0.6, 5.6, 26.0), 10.6, 25.4, CRY, 0.95, 0.52)
    B.finish("lib_cr_crane_ms4", ao=0.22, top=0.24, bounce=0.05)

@model
def lib_cr_deck_crane_ms4():   # x +-7.61, y -55.50 .. 11.00, z 0 .. 50.63 (on a pedestal; hook at y -54, z 10)
    B = Builder(); mt, ru, dc = mats(B, "metal", "rusty", "decal"); K[0] = 0.8; OC = hx("#D2A048"); PD = hx("#7C6A4C")
    turned(B, [(7.5, 0), (7.5, 0.6), (6.6, 0.9), (5.9, 1.2), (5.5, 7.5), (5.7, 12.8), (6.8, 13.6), (6.8, 14.2), (6.2, 14.4), (6.2, 15.0), (6.9, 15.2), (6.9, 16.0), (0.001, 16.1)], 20, lambda i, k: STEEL if k in (8, 9) else CRG if k in (0, 1, 6, 10, 11) else PD, ru, ID, uvu=5, uvv=0.05); [bolt(B, pol(k / 12 * tau, 7.05, 0.75), (0, 0, 1), 0.32, STEEL, mt) for k in range(12)]
    for k in range(6): a = k / 6 * tau + 0.3; grab(B, lambda: prism(B, [(5.4, 0.9), (7.0, 0.9), (5.5, 5.2)], -0.16, 0.16, 0.04, mul(PD, 0.8), mt), Rz(a))                      # stiffening webs, a door, rungs
    panel(B, (0, -5.72, 5.6), (1, 0, 0), (0, 0, 1), 3.0, 6.4, 0.5, 0.45, mul(PD, 1.25), mt, n=2); handle(B, (1.0, -6.1, 5.0), (1.0, -6.1, 6.4), (0, -0.5, 0), 0.14, CHROME, mt)
    for k in range(7): handle(B, (5.5, 1.0, 2.2 + k * 1.7), (5.5, -1.0, 2.2 + k * 1.7), (0.9, 0, 0), 0.15, CRS, mt, 5)
    cabhouse(B, mt, ru, dc, 15.9, 13.6, -7.4, 10.4, 9.6, OC, 3.9, 5.0)
    rail(B, [(-6.0, -1.4, 24.0), (-6.0, -1.4, 26.0), (-6.0, 7.2, 26.0), (-6.0, 7.2, 24.0)], 0.2, CRY, mt, 5)
    jib(B, mt, ru, dc, (-1.6, -4.4, 22.0), (0, -52.6, 48.0), 4.6, 2.0, 8, CRY, hx("#B8861E"), (-0.4, 6.0, 36.6), 9.4, 14.6, REDP, 0.72, 0.46)
    B.finish("lib_cr_deck_crane_ms4", ao=0.22, top=0.24, bounce=0.05)

@model
def lib_cr_stack_ms4():   # x +-8.56, y +-9.00, z 71.96 .. 119.00 (stands on the crawler's roof at z 72; the game lets smoke out of its mouth)
    B = Builder(); mt, ru = mats(B, "metal", "rusty"); IRN_, HOT, SO = hx("#59616A"), hx("#A2603C"), hx("#1C1A1A"); S = 20
    def heat(c):                                                                                                                        # blue-grey steel, straw and rust brown where it runs hot, soot at the mouth
        t = (c.z - 72) / 47 + 0.10 * noise.noise(Vector((c.x * 0.25, c.y * 0.25, c.z * 0.12))); st = [(0, hx("#4C545C")), (0.45, IRN_), (0.62, hx("#7E7660")), (0.76, HOT), (0.88, hx("#5E3A30")), (1.0, SO)]
        for (a, p), (b, q) in zip(st, st[1:]):
            if t <= b: u = max(0, (t - a) / (b - a)); return tuple(p[i] * (1 - u) + q[i] * u for i in range(3)) + (1,)
        return SO
    v0 = set(B.bm.faces)
    turned(B, [(8.5, 71.98), (8.5, 72.7), (7.6, 73.0), (7.1, 74.4), (6.55, 75.0)] + [(r, z) for k in range(5) for r, z in ((6.5 - k * 0.09, 75.0 + k * 7.6), (6.36 - k * 0.09, 82.5 + k * 7.6))] + [(6.2, 113.2), (6.9, 114.2), (8.1, 117.4), (8.35, 118.2), (8.3, 118.9), (7.6, 119.0), (6.0, 114.4), (5.6, 109), (0.001, 108.6)], S, IRN_, ru, ID, uvu=5, uvv=0.03)
    run(B, [f for f in B.bm.faces if f not in v0], lambda c: SO if math.hypot(c.x, c.y) < 5.7 else heat(c))
    for k in range(12): bolt(B, pol(k / 12 * tau, 7.95, 72.75), (0, 0, 1), 0.36, STEEL, mt)
    for k in range(1, 5): z = 75 + k * 7.6; [bolt(B, pol(j / 14 * tau + 0.1, 6.42 - k * 0.09, z + 0.7), pol(j / 14 * tau + 0.1, 1, 0), 0.24, STEEL, mt) for j in range(14)]            # rivets above every lap
    for z in (86.2, 104.8):                                                                                                            # two clamp rings with their lugs, stays running down
        turned(B, [(6.2, z - 0.7), (6.85, z - 0.6), (6.85, z + 0.6), (6.2, z + 0.7)], S, RUSTC, ru, ID)
        for k in range(3): a = k / 3 * tau + pi / 2 + 0.5; grab(B, lambda: prism(B, [(6.6, z - 0.7), (8.1, z - 0.3), (8.1, z + 0.4), (6.6, z + 0.7)], -0.25, 0.25, 0.06, RUSTC, mt), Rz(a))
    for k in range(3): a = k / 3 * tau + pi / 2 + 0.5; rod(B, pol(a, 7.9, 104.6), pol(a, 7.9, 73.0), 0.2, 5, WIRE, mt); turned(B, [(0.3, -0.9), (0.42, -0.7), (0.42, 0.7), (0.3, 0.9)], 7, STEEL, mt, T(*pol(a, 7.9, 77.0)))
    for s in (-0.9, 0.9): rod(B, (s, -7.6, 73.0), (s, -7.2, 112.8), 0.2, 5, CRS, mt)                                                       # the ladder with its hoops
    for k in range(18): z = 74.6 + k * 2.15; y = -7.6 + 0.4 * (z - 73) / 40; rod(B, (-0.9, y, z), (0.9, y, z), 0.15, 4, CRS, mt)
    for z in (80, 95, 110): y = -7.6 + 0.4 * (z - 73) / 40; [rod(B, (s, y, z), (s, -6.0, z), 0.18, 4, CRS, mt) for s in (-0.9, 0.9)]
    for z in (84, 90, 96, 102, 108): rail(B, [(-0.9, -7.4, z), (-1.35, -8.3, z), (0, -8.85, z), (1.35, -8.3, z), (0.9, -7.4, z)], 0.15, CRY, mt, 4)
    for s in (-0.9, 0.0, 0.9): rod(B, (s, -8.7 if s == 0 else -8.45, 84), (s, -8.7 if s == 0 else -8.45, 108), 0.1, 3, CRY, mt)
    swept(B, [(5.4, 3.4, 74.0), (6.4, 3.8, 77), (5.6, 3.6, 81), (5.5, 3.5, 100)], 0.5, hx("#6B7278"), mt, 7, 3); turned(B, [(0.8, -0.4), (1.0, -0.2), (1.0, 0.2), (0.8, 0.4)], 9, STEEL, mt, T(5.5, 3.5, 100)); rod(B, (5.5, 3.5, 100), (5.0, 3.2, 106), 0.5, 7, hx("#6B7278"), mt)
    B.finish("lib_cr_stack_ms4", ao=0.10, top=0.22, bounce=0.05)

# ==== batch 4: catwalk, trestle, tunnel portal, terrace railing =========================================================
def angle(B, a, b, w, t, col, mi, up=(0, 0, 1), turn=0):
    """an L section of steel between two points"""
    a, b = Vector(a), Vector(b); d = (b - a).normalized(); u = Vector(up); u = (u - d * u.dot(d)).normalized(); v = d.cross(u) * (-1 if turn else 1)
    P = [(0, 0), (w, 0), (w, t), (t, t), (t, w), (0, w)]; return loft(B, [[p + u * (x - w / 2) + v * (y - w / 2) for x, y in P] for p in (a, b)], col, mi, sharp=0.5)

@model
def lib_cr_catwalk_ms4():   # x +-15.00, y +-32.35, z -12.60 .. 11.40 (walked on: deck top 0.4; pieces stand end to end every 64)
    B = Builder(); mt, ru, dc = mats(B, "metal", "rusty", "decal"); rnd = random.Random(SEED4 + 31); RS, RL, GY = hx("#8E4A30"), hx("#AE6240"), hx("#59626B"); L = 32.0
    for s in (-1, 1):                                                                                                                  # channel stringers with a kick plate
        rbeam(B, (s * 14.0, 0, -1.5), (0.5, 64, 3.0), 0.08, GY, ru, "y", 0.05); [rbeam(B, (s * 13.4, 0, z), (1.5, 64, 0.4), 0.06, mul(GY, 1.15), ru, "y", 0.05) for z in (-2.85, -0.15)]
        rbeam(B, (s * 13.9, 0, 1.05), (0.28, 64, 1.7), 0.05, hx("#D9A638"), ru, "y", 0.03)
    for k in range(9): rbeam(B, (0, -L + 0.9 + k * 7.775, -1.0), (26.4, 0.9, 1.5), 0.12, mul(GY, 0.75), ru, "x", 0.05)                          # joists
    for j in range(8):                                                                                                                 # pierced tread plates in their frames, a few of them newer
        for i in range(4):
            x, y = -10.05 + i * 6.7, -28.0 + j * 8.0; new = (i * 3 + j * 5) % 11 == 0; h = 0.36 + (0.05 if new else 0); c = mul(hx("#A9B1B7"), 1.0) if new else mul(hx("#979FA5") if (i + j) % 3 else hx("#9C9994"), rnd.uniform(0.95, 1.03))
            rbeam(B, (x, y, h - 0.16), (6.55, 7.85, 0.30), 0.06, mul(c, 0.72), ru, "x", 0.05); decal(B, (x, y, h + 0.012), (1, 0, 0), (0, 1, 0), 6.0, 7.3, 7, dc, col=c)
    for s in (-1, 1):
        x = s * 14.0; N = 8; angle(B, (x, -32.2, -12.0), (x, 32.2, -12.0), 1.3, 0.35, RS, ru, turn=s > 0)                                      # the truss: angles, gussets, rivets
        for k in range(N):
            y0, y1 = -32 + k * 8, -24 + k * 8; a, b = ((y0, -2.9), (y1, -11.7)) if k % 2 == 0 else ((y0, -11.7), (y1, -2.9)); angle(B, (x, a[0] + 0.4, a[1]), (x, b[0] - 0.4, b[1]), 0.95, 0.28, RL, ru, (1, 0, 0), s > 0)
        for k in range(N + 1):
            y = -32 + k * 8; low = k % 2 == 1; z = -11.6 if low else -3.4; q = 1 if low else -1; e = 0.9 if k in (0, N) else 2.0; lo_, hi_ = max(-32.2, y - e), min(32.2, y + e)
            acrossx(B, [(lo_, z - 0.9 * q), (hi_, z - 0.9 * q), (min(32.2, y + e * 0.45), z + 1.7 * q), (max(-32.2, y - e * 0.45), z + 1.7 * q)], x + s * 0.56, x + s * 0.80, 0.03, mul(RS, 0.85), mt)
            for dy in (-1.0, 0.0, 1.0):
                if lo_ + 0.2 < y + dy < hi_ - 0.2: bolt(B, (x + s * 0.80, y + dy, z - 0.3 * q), (s, 0, 0), 0.24, mul(RL, 1.1), mt)
        for k in range(5):                                                                                                             # rail posts on shoes, tubes, bent down at the ends
            y = -31.4 + k * 15.7; rod(B, (x, y, 0.2), (x, y, 11.0), 0.36, 7, CRS, mt); turned(B, [(0.85, 0), (0.85, 0.3), (0.5, 0.5)], 8, GY, mt, T(x, y, 1.85)); knob(B, (x, y, 6.0), (0, 0, 1), 0.55, 0.4, GY, mt, 7)
        rail(B, [(x, -31.4, 9.4), (x, -31.4, 10.3), (x, -30.8, 10.95), (x, -10, 11.0), (x, 10, 11.0), (x, 30.8, 10.95), (x, 31.4, 10.3), (x, 31.4, 9.4)], 0.42, CRY, mt, 7); rod(B, (x, -31.4, 6.2), (x, 31.4, 6.2), 0.26, 5, CRS, mt)
    for k in range(4):                                                                                                                 # bracing across, a cable under the deck
        y = -24 + k * 16; angle(B, (-13.6, y, -11.8), (13.6, y, -3.0), 0.8, 0.25, RS, ru, (0, 1, 0)); angle(B, (13.6, y + 0.9, -11.8), (-13.6, y + 0.9, -3.0), 0.8, 0.25, RS, ru, (0, 1, 0)); rbeam(B, (0, y, -12.0), (27.0, 0.9, 0.8), 0.1, RS, ru, "x", 0.05)
    swept(B, [(12.4, -31.8, -3.3), (12.3, -16, -3.7), (12.4, 0, -3.3), (12.3, 16, -3.7), (12.4, 31.8, -3.3)], 0.3, INK, mt, 6, 3)
    B.finish("lib_cr_catwalk_ms4", ao=0.22, top=0.22, bounce=0.05)

def raillen(B, x0, x1, y, z, ru):
    loft(B, [[(x, y + a, z + h) for a, h in ((-1.0, 0), (1.0, 0), (0.28, 0.3), (0.28, 0.85), (0.55, 1.0), (0.5, 1.45), (-0.5, 1.45), (-0.55, 1.0), (-0.28, 0.85), (-0.28, 0.3))] for x in (x0, x1)], lambda c, n: hx("#B8C0C6") if n.z > 0.8 and c.z > z + 1.2 else hx("#7A5140"), ru, sharp=0.5)
def sleeper(B, x, z, w, d, h, wd, ru, rnd, col=OAKD):
    rbeam(B, (x + rnd.uniform(-0.12, 0.12), rnd.uniform(-0.3, 0.3), z + h / 2), (w, d, h), 0.18, mul(col, rnd.uniform(0.78, 1.12)), wd, "y", 0.14, 0.05)
    for y in (-5, 5): rbeam(B, (x, y, z + h + 0.05), (1.5, 2.9, 0.18), 0.04, hx("#6A4636"), ru, "y", 0.03); [bolt(B, (x, y + q, z + h + 0.12), (0, 0, 1), 0.3, STEEL, ru) for q in (-1.15, 1.15)]

@model
def lib_rail_trestle_ms4():   # x +-48.40, y +-14.00, z -4.00 .. 37.40 (one span of 96 along X, deck 30, rails at y +-5; the walkway on -Y)
    B = Builder(); wd, ru, st, mt = mats(B, "wood", "rusty", "stone", "metal"); rnd = random.Random(SEED4 + 32); K[0] = 0.8; H = 30.0; OLD_ = hx("#8A6440"); GRY = hx("#9C8468")
    for s in (-1, 1):                                                                                                                  # paired stringers bolted through, the joint over the middle bent
        for x0, x1 in ((-48, -0.1), (0.1, 48)):
            for q in (-0.72, 0.72): rbeam(B, ((x0 + x1) / 2, s * 5.6 + q, H - 1.6 + rnd.uniform(-0.05, 0.05)), (x1 - x0, 1.32, 3.0), 0.2, mul(OLD_, rnd.uniform(0.82, 1.02)), wd, "x", 0.12, 0.05)
        for x in (-44, -30, -16, -3, 3, 16, 30, 44): turned(B, [(0.7, 0), (0.7, 0.18), (0.4, 0.2), (0.4, 0.5), (0.001, 0.55)], 7, RUSTC, ru, fr((x, s * 7.0, H - 1.5), (0, s, 0)))
        raillen(B, -48, 48, s * 5.0, H + 1.05, ru)
    for k in range(17): sleeper(B, -46 + k * 5.75, H, 2.2, 16.2, 1.0, wd, ru, rnd, OLD_)
    for k in range(3): rbeam(B, (0, -8.6 - k * 0.98, H + 0.55 + rnd.uniform(-0.04, 0.04)), (95.6 - k * 0.6, 0.9, 0.4), 0.06, mul(GRY, rnd.uniform(0.84, 1.08)), wd, "x", 0.03, 0.04)
    for k in range(7):                                                                                                                 # the walkway's posts with knee braces, two rails
        x = -47.0 + k * 15.67; rbeam(B, (x, -10.0, H - 0.4), (1.2, 7.0, 0.9), 0.15, OLD_, wd, "y", 0.1); stave(B, (x, -11.4, H - 0.6), (x + rnd.uniform(-0.2, 0.2), -11.4, H + 7.1), 0.55, 0.48, mul(GRY, rnd.uniform(0.85, 1.05)), wd, k + 200, 6); strut(B, (x, -13.0, H - 0.3), (x, -11.6, H + 3.4), 0.6, 0.5, 0.1, GRY, wd, 0.07, 0.05); bolt(B, (x, -11.95, H + 6.4), (0, -1, 0), 0.32, RUSTC, ru)
    for z, w in ((H + 6.6, 1.1), (H + 3.6, 0.9)):
        for x0, x1 in ((-48.2, -15.6), (-15.6, 15.8), (15.8, 48.2)): rbeam(B, ((x0 + x1) / 2, -11.9, z + rnd.uniform(-0.15, 0.15)), (x1 - x0 - 0.2, 0.5, w), 0.1, mul(GRY, rnd.uniform(0.88, 1.08)), wd, "x", 0.05, 0.05)
    for i, x in enumerate((-44.0, 0.0, 44.0)):                                                                                            # the bents: round posts, a cap and a sill of squared timber, crossed planks bolted on, a stone footing
        rbeam(B, (x, 0, H - 4.1), (3.2, 20.0, 2.2), 0.3, OLD_, wd, "y", 0.25); rbeam(B, (x, 0, 1.15), (3.8, 26.0, 2.2), 0.3, mul(OLD_, 0.9), wd, "y", 0.25)
        for j in range(4): w = 27.6 / 4; dressed(B, (x, -13.8 + (j + 0.5) * w), 7.0, w - 0.15, -4.0, 0.05, mul(hx("#B0A48E"), rnd.uniform(0.84, 1.06)), st, i * 7 + j + 3, 0.5, 0.7, 0.05)
        for j, (yb, yt) in enumerate(((-12, -8), (-4, -3), (4, 3), (12, 8))): stave(B, (x, yb, 2.0), (x, yt, H - 5.0), 1.15, 1.0, mul(OLD_, rnd.uniform(0.84, 1.06)), wd, i * 9 + j + 300, 8)
        for q in (-1, 1):
            a, b = Vector((x + q * 1.35, q * -11.8, 3.4)), Vector((x + q * 1.35, q * 8.4, H - 6.0)); strut(B, a, b, 0.5, 1.5, 0.1, mul(GRY, rnd.uniform(0.88, 1.05)), wd, 0.07, 0.05); [bolt(B, a.lerp(b, t) + Vector((q * 0.26, 0, 0)), (q, 0, 0), 0.36, RUSTC, ru) for t in (0.04, 0.36, 0.64, 0.96)]
        for s in (-1, 1): prism(B, [(x - 1.75, H - 5.4), (x + 1.75, H - 5.4), (x + 1.75, H - 2.8), (x - 1.75, H - 2.8)], s * 9.8, s * 10.12, 0.04, RUSTC, ru); [bolt(B, (x + dx, s * 10.12, H - 4.1), (0, s, 0), 0.32, STEEL, ru) for dx in (-1, 1)]
    for s in (-1, 1):                                                                                                                  # sway braces between the bents
        for x0, x1 in ((-44, 0), (0, 44)): strut(B, (x0, s * 11.0, 6.0), (x1, s * 8.8, H - 6.5), 0.55, 1.4, 0.1, mul(GRY, rnd.uniform(0.86, 1.05)), wd, 0.07, 0.05); strut(B, (x1, s * 10.2, 6.0), (x0, s * 8.1, H - 6.5), 0.55, 1.4, 0.1, mul(GRY, rnd.uniform(0.86, 1.05)), wd, 0.07, 0.05)
    B.finish("lib_rail_trestle_ms4", ao=0.28, top=0.24, bounce=0.05)

@model
def lib_tunnel_portal_ms4():   # x -21.10 .. 42.00, y -47.98 .. 46.24, z -0.04 .. 57.31 (the line runs along X into the hill at +X; bore radius 14 about z 14, rails at y +-5)
    B = Builder(); st, wd, ru, mt = mats(B, "stone", "wood", "rusty", "metal"); cl = wd; rnd = random.Random(SEED4 + 33); R = 14.0; SA, ROCK, BL = hx("#D2BC94"), hx("#A8805C"), hx("#0B0A0C"); X0 = -1.6
    # the bore: walls that go from daylight to black, seen from inside
    sec = [(-R, 0.0), (-R, 7.0)] + [(-math.cos(k / 14 * pi) * R, 14 + math.sin(k / 14 * pi) * R) for k in range(15)] + [(R, 7.0), (R, 0.0)]; V = [[B.bm.verts.new((x, y, z)) for y, z in sec] for x in (X0 + 0.5, 6, 14, 24, 40)]; fs = []
    for u, v in zip(V, V[1:]):
        for k in range(len(sec) - 1): fs.append(B.bm.faces.new([u[k], v[k], v[k + 1], u[k + 1]]))
    fs.append(B.bm.faces.new(V[-1])); paint(B, fs, WHITE, st, 0.05, 1.0)
    for f in fs:
        c = f.calc_center_median(); f.normal_update(); want = Vector((0, -c.y, 12 - c.z)) if abs(f.normal.x) < 0.9 else Vector((-1, 0, 0))
        if f.normal.dot(want) < 0: f.normal_flip()
    run(B, fs, lambda c: tuple(SA[i] * 0.62 * max(0.0, 1 - (c.x - X0) / 21) ** 1.6 + BL[i] for i in range(3)) + (1,))
    G = [[B.bm.verts.new((x, y, 0.35 + 0.35 * (abs(y) < 9) + 0.15 * noise.noise(Vector((x * 0.4, y * 0.4, 5))))) for y in (-14, -9.5, -6, 0, 6, 9.5, 14)] for x in (-21, -13, -6, 0, 7, 14, 24, 40)]                # ballast
    gf = paint(B, [B.bm.faces.new([a[k], b[k], b[k + 1], a[k + 1]]) for a, b in zip(G, G[1:]) for k in range(6)], WHITE, st, 0.09, 1.5)
    for f in gf:
        f.normal_update()
        if f.normal.z < 0: f.normal_flip()
    run(B, gf, lambda c: tuple(hx("#A6957C")[i] * (0.86 + 0.25 * noise.noise(Vector((c.x, c.y, 1)))) * max(0.0, min(1, 1 - (c.x - X0) / 19)) ** 1.3 + BL[i] for i in range(3)) + (1,))
    for k in range(6): sleeper(B, -18.5 + k * 6.2, 0.55, 2.2, 16.0, 1.0, wd, ru, rnd, hx("#7C5A3C"))
    [raillen(B, -20.8, 24, s * 5.0, 1.6, ru) for s in (-1, 1)]
    # the face: cut stone in courses, jambs, a ring of wedge stones with a proud key, string course, parapet, end piers
    def block(y0, y1, z0, z1, x0, x1, c, ch=0.32): acrossx(B, [(y0 + 0.09, z0 + 0.09), (y1 - 0.09, z0 + 0.09), (y1 - 0.09, z1 - 0.09), (y0 + 0.09, z1 - 0.09)], x0 + rnd.uniform(-0.18, 0.12), x1, ch, c, st, 0.05)
    tone = lambda: mul((SA, hx("#C4A880"), hx("#DCCAA6"))[rnd.randrange(3)], rnd.uniform(0.86, 1.04)); CH_ = 4.7; inn = lambda z: math.sqrt(max(0, 19.6 ** 2 - (z - 14) ** 2)) if z > 14 else 19.6
    for k in range(9):
        z0, z1 = k * CH_, (k + 1) * CH_; a0 = min(inn(z0), inn(z1)) if z1 < 33.4 else 0.0
        for s in (-1, 1):
            y = max(a0 - 0.6, 0); first = True
            while y < 33.4:
                y2 = min(33.6, y + 6.6 * (0.62 if (k % 2 and first) else 1.0) * rnd.uniform(0.92, 1.1)); y2 = 33.6 if 33.6 - y2 < 2.6 else y2; p, q = (y, y2) if s > 0 else (-y2, -y); block(p, q, z0, z1, 0.0, 4.4, tone()); y = y2; first = False
        if z0 < 13.9:                                                                                                                  # jamb stones, long and short
            for s in (-1, 1): w = 5.8 if k % 2 else 4.6; p, q = (R - 0.1, R + w) if s > 0 else (-R - w, -R + 0.1); block(p, q, z0, min(z1, 14.0), -1.1, 5.0, mul(tone(), 1.06), 0.4)
    n = 13
    for i in range(n):
        a0, a1 = pi * i / n + 0.012, pi * (i + 1) / n - 0.012; key = i == n // 2; r0, r1 = R - 0.1 - 0.5 * key, R + 6.0 + (2.2 if key else 0.5 * (i % 2)); P = [(math.cos(a) * r, 14 + math.sin(a) * r) for a, r in ((a0, r0), (a0, r1), (a1, r1), (a1, r0))]
        acrossx(B, P, -1.5 - 0.9 * key + rnd.uniform(-0.12, 0.12), 5.0, 0.4, mul(hx("#E2D2B0"), rnd.uniform(0.86, 1.02)), st, 0.05)
    for y0, y1 in ((-36, -12), (-12, 12), (12, 36)): loft(B, [[(x, y, z) for x, z in ((5, 41.9), (-0.9, 41.9), (-1.9, 42.7), (-1.9, 43.4), (-1.2, 43.8), (5, 43.8))] for y in (y0 + 0.08, y1 - 0.08)], tone(), st, s=0.05, sharp=0.5)
    for k in range(9): block(-34 + k * 7.55, -34 + (k + 1) * 7.55, 43.8, 47.6, 0.2, 4.4, tone())
    for k in range(6): y0 = -34.6 + k * 11.53; loft(B, [[(x, y, z) for x, z in ((5.2, 47.5), (-0.9, 47.5), (-0.9, 48.2), (2.0, 49.0), (5.2, 48.2))] for y in (y0 + 0.08, y0 + 11.45)], mul(hx("#E2D2B0"), rnd.uniform(0.88, 1.0)), st, s=0.05, sharp=0.4)
    for s in (-1, 1): [dressed(B, (1.4, s * 35.2), 7.6, 5.4, z0, z1, tone(), st, int(z0) + 5 * s + 20, 0.5, 0.6, 0.05) for z0, z1 in ((0, 8), (8, 16), (16, 24), (24, 32), (32, 40), (40, 47))]; stack(B, [(4.2, 3.1, 0.4, 46.8), (4.5, 3.5, 0.5, 47.5), (4.5, 3.5, 0.5, 48.4), (3.0, 2.2, 0.4, 50.0), (0.8, 0.6, 0.2, 51.0)], hx("#E2D2B0"), st, 1, 0.05, off=(1.4, s * 35.2))
    panel(B, (-0.25, 0, 38.6), (0, -1, 0), (0, 0, 1), 11.0, 4.4, 0.6, 0.55, hx("#E8DABC"), st, n=2)                                            # the date stone: a carved wheel and two bars, no letters
    turned(B, [(1.35, 0), (1.35, 0.25), (1.0, 0.3), (1.0, 0.12), (0.4, 0.12), (0.4, 0.34), (0.001, 0.36)], 12, hx("#B49A70"), st, fr((-0.75, 0, 38.6), (-1, 0, 0))); [rbeam(B, (-0.9, s * 3.4, 38.6 + z), (0.3, 2.6, 0.5), 0.08, hx("#B49A70"), st, "y", 0.05) for s in (-1, 1) for z in (-0.7, 0.7)]
    # the hill: one weathered mass behind the wall, ledges, fallen stones at its foot
    m = 22; rows = []
    for j, (x, ry, rz) in enumerate(((3.6, 33, 45.5), (7, 40, 52), (15, 45, 55.5), (26, 44, 53.5), (36, 38, 47), (41.5, 25, 34))):
        row = []
        for k in range(m + 1):
            a = pi * k / m; e = 1 + 0.10 * noise.noise(Vector((x * 0.09, math.cos(a) * 2.6, math.sin(a) * 2.6 + 3))) + 0.05 * noise.noise(Vector((x * 0.3, math.cos(a) * 6, math.sin(a) * 6))); led = 1 + 0.06 * (((math.sin(a) * 5.2 + 0.3 * math.sin(x * 0.2 + a * 3)) % 1) - 0.5) * (1 if math.sin(a) < 0.93 else 0); row.append((x + 2.4 * noise.noise(Vector((k * 0.8, x, 1))) * (1 if 0 < j < 5 else 0), -math.cos(a) * ry * e * led, max(-0.03, math.sin(a) ** 0.72 * rz * e)))
        rows.append(row)
    f1 = loft(B, rows, lambda c, q: ROCK, st, (False, True), s=0.06, sharp=1.9); run(B, f1, lambda c: mul(ROCK, 0.98 + 0.13 * noise.noise(Vector((c.x * 0.05, c.y * 0.05, c.z * 0.14))) + 0.07 * math.sin(c.z * 0.42 + 1.5 * noise.noise(Vector((c.x * 0.05, c.y * 0.05, 3))))))
    if sum(1 for f in f1 if f.normal.dot(f.calc_center_median() - Vector((20, 0, 12))) < 0) > len(f1) / 2: [f.normal_flip() for f in f1]
    for x, y, s_, h in ((-5, -40, 6.5, 6), (-3, 41, 5.2, 5), (3, -43.5, 5.0, 12), (4, 42, 5.0, 11), (-11, -36, 3.2, 2.8), (-13, 38, 2.6, 2.2), (-8, 26.5, 1.9, 1.6), (-9.5, -21, 1.6, 1.3)): rock(B, (x, y, h * 0.42), (s_, s_ * 0.8, h), lambda c, q: mul(ROCK, 0.90 + 0.18 * q.z), st, int(abs(x * 7 + y)), 2, 0.34)
    for s in (-1, 1):                                                                                                                  # an iron lamp each side, dry grass on the ledges
        rail(B, [(0.0, s * 24, 25.6), (-2.0, s * 24, 26.8), (-3.6, s * 24, 26.4), (-3.9, s * 24, 25.4)], 0.32, IRON, mt, 6); lantern_mi(B, -3.9, s * 24, 25.4, 20.6, 1.5, mt, 9); panel(B, (-0.1, s * 24, 25.0), (0, -1, 0), (0, 0, 1), 1.7, 3.4, 0.5, 0.3, IRON, mt, n=2)
    for k in range(34):
        x, y, z = (rnd.uniform(-12, -1.5), rnd.choice((-1, 1)) * rnd.uniform(21, 34), 0.0) if k < 18 else (rnd.uniform(1, 4), rnd.uniform(-32, 32), 48.4); [leaf(B, (x, y, z), (rnd.uniform(-0.6, 0.6), rnd.uniform(-0.6, 0.6), 1), (rnd.uniform(-1, 1), rnd.uniform(-1, 1), 0.3), rnd.uniform(2.2, 4.0), 0.55, (hx("#B7A45C"), hx("#8F9A54"), hx("#CDB878"))[(k + j) % 3], cl, 0.2) for j in range(4)]
    B.finish("lib_tunnel_portal_ms4", ao=0.20, top=0.24, bounce=0.06)

@model
def lib_wt_railing_ms4():   # x +-12.50, y +-2.00, z -0.03 .. 11.80 (runs of 24; many stand in a row: kept light)
    B = Builder(); lw, st = mats(B, "metal", "stone"); lm = limed(9, LIME, 0.90, 0, 4)
    rbeam(B, (0, 0, 1.45), (20.0, 2.9, 2.9), 0.25, LIME, lw, "x", 0.05); loft(B, [[(x, y, z) for y, z in ((-1.75, 2.85), (-1.75, 3.15), (-1.2, 3.42), (1.2, 3.42), (1.75, 3.15), (1.75, 2.85))] for x in (-9.7, 9.7)], LIMED, st, sharp=0.6)      # the parapet with a sloped coping, a tile band let into both faces
    for s in (-1, 1):
        for k in range(8):
            x = -8.05 + k * 2.3; A, C = (hx("#EADFC8"), SEAB) if k % 2 == 0 else (SEAB, hx("#EADFC8"))
            for y, c, P in ((1.49, A, ((-1.05, 0.85), (1.05, 0.85), (1.05, 2.15), (-1.05, 2.15))), (1.52, C, ((0, 0.98), (0.62, 1.5), (0, 2.02), (-0.62, 1.5)))): B.quad([(x - a * s, s * y, z) for a, z in P], c, st)
        X = s * 10.85                                                                                                                  # the piers: a plinth, a fielded face, a moulded cap, a ball
        stack(B, [(1.6, 1.85, 0.25, -0.03), (1.6, 1.85, 0.25, 1.0), (1.4, 1.62, 0.25, 1.25), (1.36, 1.58, 0.25, 8.9), (1.5, 1.75, 0.25, 9.15), (1.5, 1.75, 0.25, 9.5)], lm, lw, 1, 0.06, off=(X, 0)); stack(B, [(1.62, 1.95, 0.3, 9.45), (1.65, 2.0, 0.3, 9.7), (1.65, 2.0, 0.3, 10.05), (1.1, 1.3, 0.3, 10.4), (0.5, 0.5, 0.2, 10.55)], SEAB, st, 2, 0.06, off=(X, 0))
        turned(B, [(0.34, 10.4), (0.45, 10.55), (0.78, 10.8), (0.86, 11.15), (0.70, 11.5), (0.3, 11.72), (0.001, 11.8)], 10, LIME, lw, T(X, 0, 0))
        for q in (-1, 1): panel(B, (X, q * 1.60, 5.1), (-q, 0, 0), (0, 0, 1), 1.7, 6.0, 0.4, 0.12, mul(LIME, 0.93), lw, n=2)
    for z in (3.95, 8.45): rbeam(B, (0, 0, z), (19.0, 0.42, 0.26), 0.05, SEAD, lw, "x", 0.03)
    loft(B, [[(x, y, z) for y, z in ((-0.7, 8.75), (0.7, 8.75), (0.85, 9.1), (0.55, 9.45), (-0.55, 9.45), (-0.85, 9.1))] for x in (-9.5, 9.5)], lambda c, n: hx("#EAD9B6") if n.z > 0.7 else LIME, lw, sharp=0.6)
    n = 9
    for k in range(n):
        x = -8.6 + k * 2.15; rail(B, [(x, 0, 4.0), (x, -0.32, 4.9), (x, -0.32, 5.6), (x, 0, 6.6), (x, 0, 8.4)], 0.15, SEAB, lw, 4); turned(B, [(0.15, -0.22), (0.30, 0), (0.15, 0.22)], 5, mul(SEAB, 1.2), lw, T(x, 0, 6.6))
        if k < n - 1:
            c = (x + 1.075, 7.45); q = scroll(c, 0.70, -pi / 2, 1.05, 8, 0.32, 1 if k % 2 else -1); rail(B, [(a, 0, b) for a, b in q], 0.10, SEAB, lw, 3); turned(B, [(0.001, -0.22), (0.24, -0.1), (0.24, 0.1), (0.001, 0.22)], 5, hx("#E8C868"), lw, T(c[0], 0, c[1]) @ Rx(pi / 2))
    B.finish("lib_wt_railing_ms4", ao=0.12, top=0.22, bounce=0.14)

# ==== batch 5: twin lamp, olive urn, dry well, vault ring ===============================================================
@model
def lib_wt_lamp2_ms4():   # x +-7.40, y +-2.40, z 0 .. 27.58 (the two lanterns hang at x +-5.8, z 19 .. 24)
    B = Builder(); mt, st = mats(B, "metal", "stone"); lm = limed(21, LIME, 0.92, 0, 6)
    stack(B, [(2.4, 2.4, 0.3, 0), (2.4, 2.4, 0.3, 0.55), (2.15, 2.15, 0.3, 0.8)], hx("#D8CBB0"), st, 2, 0.07); stack(B, [(1.95, 1.95, 0.3, 0.75), (1.95, 1.95, 0.3, 1.1), (1.7, 1.7, 0.3, 1.35), (1.65, 1.65, 0.3, 2.3), (1.85, 1.85, 0.3, 2.5), (1.85, 1.85, 0.3, 2.75), (1.2, 1.2, 0.3, 3.05)], lm, mt, 2, 0.07)
    for k in range(4): grab(B, lambda: panel(B, (0, -1.68, 1.82), (1, 0, 0), (0, 0, 1), 1.9, 0.62, 0.1, 0.07, SEAB, st), Rz(k * pi / 2))
    S = 16; fl = lambda r, z, d: [(math.cos(k / S * tau) * r * (1 - d * (k % 2)), math.sin(k / S * tau) * r * (1 - d * (k % 2)), z) for k in range(S)]                    # a fluted post, swelling a little
    loft(B, [fl(1.15, 2.9, 0), fl(1.05, 3.3, 0.02), fl(0.86, 3.9, 0.13), fl(0.88, 11.0, 0.13), fl(0.68, 23.4, 0.13), fl(0.78, 23.9, 0.0)], lm, mt, s=0.1, sharp=0.5)
    for z, r in ((3.75, 1.12), (12.4, 1.06), (23.8, 0.98)): turned(B, [(r * 0.8, z - 0.5), (r, z - 0.38), (r * 1.08, z), (r, z + 0.38), (r * 0.8, z + 0.5)], 14, SEAB, mt, ID)
    turned(B, [(0.95, 24.2), (0.95, 24.9), (0.6, 25.3), (0.45, 25.9), (0.75, 26.2), (0.85, 26.6), (0.7, 27.0), (0.3, 27.25), (0.12, 27.5), (0.001, 27.58)], 12, lambda i, k: IRN if k < 4 else hx("#E8C868"), mt, ID)
    for s in (-1, 1):                                                                                                                  # wrought arms with two scrolls and a ball
        pipe(B, [(s * 0.5, 0, 24.5), (s * 2.6, 0, 25.05), (s * 4.8, 0, 24.95), (s * 5.8, 0, 24.45)], [0.36, 0.28, 0.24, 0.2], IRN, mt, 7, 3); ball(B, (s * 6.35, 0, 24.62), 0.28, BRASS, mt, 6); rod(B, (s * 5.7, 0, 24.55), (s * 6.3, 0, 24.62), 0.16, 5, IRN, mt)
        q = scroll((s * 2.0, 23.45), 1.05, pi / 2, 1.25, 14, 0.2, -s); rail(B, [(s * 4.4, 0, 24.8), (s * 3.2, 0, 24.75)] + [(x, 0, z) for x, z in q], 0.17, IRN, mt, 5); q = scroll((s * 1.25, 21.6), 0.62, pi / 2, 1.1, 10, 0.25, s); rail(B, [(s * 1.9, 0, 22.45)] + [(x, 0, z) for x, z in q], 0.13, IRN, mt, 4); ball(B, (s * 2.0, 0, 23.45), 0.24, BRASS, mt, 6)
        torus(B, (s * 5.8, 0, 24.02), 0.34, 0.1, 9, 4, IRN, mt, axis=(0, 1, 0)); lantern_mi(B, s * 5.8, 0, 23.75, 18.9, 1.28, mt, 10)
    B.finish("lib_wt_lamp2_ms4", ao=0.12, top=0.24, bounce=0.16)

@model
def lib_wt_planter_ms4():   # x -5.18 .. 4.82, y +-4.82, z 0 .. 19.13 (urn r 4.8)
    B = Builder(); st, wd, cl = mats(B, "stone", "wood", "cloth"); rnd = random.Random(SEED4 + 41); OL = (hx("#8C9E68"), hx("#A9B888"), hx("#66784A")); BK = hx("#8A7A66")
    turned(B, [(2.9, 0), (3.1, 0.3), (2.7, 0.75), (2.5, 1.0), (3.0, 1.4), (3.75, 2.6), (4.2, 4.0), (4.25, 4.7), (4.05, 5.05), (4.45, 5.25), (4.75, 5.6), (4.7, 6.0), (4.3, 6.1), (4.0, 5.8), (3.9, 5.2), (0.001, 5.25)], 20, lambda i, k: SOIL if k > 13 else mul(TERRA, 1.10 if k in (9, 10, 11) else 0.94 + 0.05 * math.sin(i * 2.1 + k)), st, ID, uvu=4, uvv=0.06)
    for k in range(10):                                                                                                                # a raised garland under the lip, lime wash rubbed into it
        a, b = k / 10 * tau, (k + 1) / 10 * tau; rail(B, [pol(a + (b - a) * t, 4.32 - 0.16 * math.sin(t * pi), 4.5 - 0.95 * math.sin(t * pi)) for t in (0, 0.25, 0.5, 0.75, 1)], 0.13, hx("#E9D8C0"), st, 4); turned(B, [(0.34, 0), (0.26, 0.12), (0.001, 0.2)], 6, hx("#E9D8C0"), st, fr(pol(a, 4.3, 4.5), pol(a, 1, 0)))
    for k in range(4): s = k * 1.7; pipe(B, [(math.cos(s) * 1.0, math.sin(s) * 1.0, 5.0), (math.cos(s + 0.9) * 0.55, math.sin(s + 0.9) * 0.55, 6.8), (0.3 + math.cos(s + 1.9) * 0.42, math.sin(s + 1.9) * 0.42 - 0.1, 8.8), (-0.1 + math.cos(s + 2.8) * 0.4, 0.2 + math.sin(s + 2.8) * 0.4, 10.8)], [0.75, 0.62, 0.55, 0.45], mul(BK, 0.86 + 0.1 * (k % 2)), wd, 7, 3)       # an old trunk, twisted of four strands
    tips = ((-2.4, 0.7, 14.0), (1.95, -1.1, 13.6), (0.3, 1.9, 15.2), (-0.8, -1.7, 15.0), (0.4, 0.2, 16.9)); p0 = Vector((-0.1, 0.2, 10.4))
    for i, (x, y, z) in enumerate(tips):
        pipe(B, [p0, p0.lerp(Vector((x, y, z)), 0.45) + Vector((0.3 * (-1) ** i, 0.2, -0.3)), (x, y, z)], [0.42, 0.30, 0.14], BK, wd, 6, 2)
        foliage(B, (x, y, z + 0.4), (2.05, 1.95, 1.55) if i < 4 else (2.1, 2.0, 1.7), 62, cl, rnd, 0.60, 0.42, -0.65, OL)
        for k in range(4): a = rnd.uniform(0, tau); ball(B, (x + math.cos(a) * 1.75, y + math.sin(a) * 1.75, z - 0.3 + rnd.uniform(-0.6, 0.5)), (0.24, 0.24, 0.32), hx("#4B3F5A") if k % 2 else hx("#7C8A46"), cl, 5)
    for k in range(7): a = k * 0.9 + 0.3; leaf(B, pol(a, rnd.uniform(1.6, 3.4), 5.3), (math.cos(a * 3), math.sin(a * 3), 0.05), Z, 0.95, 0.42, OL[k % 3], cl, 0.1)          # fallen leaves, pebbles
    for k in range(4): rock(B, (*pol(k * 1.5 + 0.8, 2.7, 0)[:2], 5.45), (0.5, 0.42, 0.34), hx("#DAD0BC"), st, k + 7, 1)
    B.finish("lib_wt_planter_ms4", ao=0.22, top=0.22, bounce=0.14)

@model
def lib_dry_well_ms4():   # x -27.00 .. 13.86, y -19.00 .. 13.08, z 0 .. 26.00 (the well ring r 11, rim 9.6; the trough at (-23, -10))
    B = Builder(); st, wd, ru, cl = mats(B, "stone", "wood", "rusty", "cloth"); rnd = random.Random(SEED4 + 42); FS = (hx("#A3937C"), hx("#BBAA90"), hx("#85775F")); R, H = 11.0, 9.0
    def wedge(a0, a1, r0, r1, z0, z1, c, ch=0.35):                                                                                       # one stone of the ring, its face bulging a little
        rows = []
        for z, q in ((z0, ch), (z0 + ch, 0), ((z0 + z1) / 2, -0.12), (z1 - ch, 0), (z1, ch)):
            e = q / R; rows.append([pol(a, r, z) for a, r in ((a0 + e, r0 + q), (a0 + e, r1 - q), ((a0 + a1) / 2, r1 - q + 0.25), (a1 - e, r1 - q), (a1 - e, r0 + q), ((a0 + a1) / 2, r0 + q))])
        loft(B, rows, c, st, s=0.06, sharp=0.75)
    for c in range(3):
        n = 13 + (c == 0); off = c * 0.27; z0 = c * 2.95; cuts = sorted([(i + off + rnd.uniform(-0.16, 0.16)) / n * tau for i in range(n)])
        for i in range(n): a0 = cuts[i] + 0.012; a1 = (cuts[i + 1] if i < n - 1 else cuts[0] + tau) - 0.012; wedge(a0, a1, 8.4 + rnd.uniform(-0.2, 0.2), 13.0 - c * 0.30 + rnd.uniform(-0.45, 0.25), z0 - 0.05, z0 + 2.92, mul(FS[(i * 2 + c) % 3], rnd.uniform(0.88, 1.08)))
    n = 10
    for i in range(n):                                                                                                                 # the coping, one stone gone, one slipped
        if i != 6: wedge(i / n * tau + 0.02, (i + 1) / n * tau - 0.02, 8.3, 12.9 + (0.5 if i == 3 else 0), H - 0.2, H + 1.0, mul(hx("#CDBDA0"), rnd.uniform(0.88, 1.04)), 0.28)
    f0 = [[B.bm.verts.new(pol(k / 18 * tau, r, z)) for k in range(18)] for r, z in ((8.5, H + 0.1), (8.4, 5.0), (8.3, 0.5))]; fs = [B.bm.faces.new([a[(k + 1) % 18], a[k], b[k], b[(k + 1) % 18]]) for a, b in zip(f0, f0[1:]) for k in range(18)] + [B.bm.faces.new(f0[-1])]; paint(B, fs, WHITE, st, 0.06, 1.0)     # the shaft, dark towards its cracked dry floor
    for f in fs:
        f.normal_update()
        if f.normal.dot(Vector((0, 0, 6)) - f.calc_center_median()) < 0: f.normal_flip()
    run(B, fs, lambda c: mul(FS[2], 0.30 + 0.55 * c.z / H) if math.hypot(c.x, c.y) > 8.35 else hx("#6E5C46"))
    for k in range(9):
        a = k / 9 * tau; p = [Vector(pol(a + 0.25 * math.sin(k * 2 + j), 1.2 + j * 2.2, 0.56)) for j in range(4)]
        for q, w in zip(p, p[1:]): d = (w - q).normalized().cross(Z) * 0.13; B.quad([q + d, w + d, w - d, q - d], hx("#2E261E"), st)
    for k in range(3): rock(B, (*pol(k * 2.2 + 0.5, 4.2, 0)[:2], 0.9), (1.2, 0.9, 0.7), FS[k % 3], st, k + 60, 1)
    for s in (-1, 1):                                                                                                                  # the windlass: A frames, an axle worn thin, rope, crank, the bucket
        for q in (-1, 1): stave(B, (s * 12.0, q * 4.2, H + 0.2), (s * 10.1, -q * 0.35, H + 16.4), 0.8, 0.68, mul(OAKD, rnd.uniform(0.9, 1.15)), wd, 400 + s * 3 + q, 7)
        stave(B, (s * 11.2, -2.6, H + 6.2), (s * 11.2, 2.6, H + 6.4), 0.5, 0.45, OAK, wd, 410 + s, 6); lash(B, (s * 10.2, 0, H + 15.4), (0, 1, 0.0), 1.25, ROPEC, cl, 2.0, 3); lash(B, (s * 11.2, -2.4, H + 6.2), (0.1, 0.3, 1), 0.95, ROPEC, cl, 1.3, 2)
    stave(B, (-13.2, 0, H + 14.2), (13.2, 0, H + 14.2), 0.85, 0.8, OAK, wd, 420, 9); turned(B, [(0.9, -4.4)] + [(1.75 + 0.22 * (k % 2), -4.2 + k * 0.65) for k in range(14)] + [(0.9, 4.4)], 12, lambda i, k: mul(ROPEC, 0.95 if k % 2 else 0.72), cl, T(0, 0, H + 14.2) @ Ry(pi / 2))
    rail(B, [(12.6, 0, H + 14.2), (13.5, 0, H + 14.2), (13.5, 0.4, H + 12.0), (13.5, 0.8, H + 10.6)], 0.32, IRON, ru, 6); turned(B, [(0.35, 0), (0.45, 0.4), (0.4, 1.9), (0.001, 2.0)], 7, OAKL, wd, fr((13.4, 0.8, H + 10.8), (-1, 0, 0)))
    rope(B, [(1.6, -1.9, H + 14.0), (1.7, -1.95, H + 10), (1.5, -1.7, H + 6), (1.7, -1.8, H + 3.6)], 0.3, cl, sub=2); [rail(B, [(1.7, -1.8, H + 3.8), (1.7 + math.cos(k * 1.6) * 0.4, -1.8 + math.sin(k * 1.6) * 0.4, H + 2.6)], 0.09, ROPEC, cl, 3) for k in range(4)]                       # its end frayed and hanging short
    def bucket():
        for k in range(10): a0, a1 = k / 10 * tau, (k + 1) / 10 * tau; g = mul(OAKL, 0.82 + 0.22 * ((k * 3) % 5) / 4); loft(B, [[(math.cos(a) * r, math.sin(a) * r, z) for a, r in ((a0 + 0.02, r1), (a1 - 0.02, r1), (a1 - 0.02, r1 - 0.28), (a0 + 0.02, r1 - 0.28))] for z, r1 in ((0, 1.75), (3.7, 2.25))], g, wd, s=0.08, sharp=0.5)
        for z, r in ((0.7, 1.86), (2.9, 2.16)): turned(B, [(r, -0.22), (r + 0.1, -0.2), (r + 0.1, 0.2), (r, 0.22)], 12, IRON, ru, T(0, 0, z))
        turned(B, [(1.6, 0.35), (0.001, 0.35)], 10, mul(OAKD, 0.6), wd, ID); rail(B, [(-2.2, 0, 3.4), (-1.9, -1.2, 4.3), (0, -2.0, 4.6), (1.9, -1.2, 4.3), (2.2, 0, 3.4)], 0.13, IRON, ru, 5)
    grab(B, bucket, T(9.0, -5.6, H + 0.95) @ Rz(0.6) @ Rx(0.05))
    TX, TY = -23.0, -10.0; TS = hx("#B3A286")                                                                                          # the trough, hollowed from one stone, cracked across, sand in it; two sleepers under it
    loft(B, [[(TX + x * q, TY + y * w, z) for x, y in tube(1, 1, 0.22, 2)] for q, w, z in ((3.7, 8.6, 0.5), (3.95, 8.95, 1.2), (4.0, 9.0, 4.0), (3.8, 8.8, 4.45), (3.0, 7.9, 4.45), (2.8, 7.6, 4.0), (2.6, 7.2, 1.9))], TS, st, s=0.05, sharp=0.8)
    for y in (-5.5, 5.5): rbeam(B, (TX, TY + y, 0.35), (7.4, 1.6, 0.8), 0.2, FS[2], st, "x", 0.1)
    for s in (-1, 1): P = [Vector((TX + s * 4.04, TY + y, z)) for y, z in ((1.4, 4.0), (0.7, 3.0), (1.7, 2.1), (1.1, 1.2))]; [B.quad([a - Vector((0, 0.1, 0)), b - Vector((0, 0.1, 0)), b + Vector((0, 0.1, 0)), a + Vector((0, 0.1, 0))][::-s], hx("#4A3E30"), st) for a, b in zip(P, P[1:])]
    loft(B, [[(TX + x * 2.55, TY + y * 7.1, 1.95 + 0.5 * noise.noise(Vector((x * 2, y * 2, 5))) + e) for x, y in tube(1, 1, 0.3, 2)] for e in (0, 0.25)], hx("#D3B98C"), cl, sharp=1.5)
    for k in range(11): a = k * 2.4; r = 13.3 if k < 8 else 12; x, y = math.cos(a) * r * 0.98, math.sin(a) * r * 0.97; [leaf(B, (x, y, 0), (rnd.uniform(-0.5, 0.5), rnd.uniform(-0.5, 0.5), 1), (math.cos(a), math.sin(a), 0.2), rnd.uniform(1.8, 3.4), 0.42, (hx("#B7A45C"), hx("#CDB878"), hx("#9A8E50"))[(k + j) % 3], cl, 0.25) for j in range(4)]
    B.finish("lib_dry_well_ms4", ao=0.24, top=0.24, bounce=0.05)

@model
def lib_cr_vault_ring_ms4():   # x +-37.00, y -6.00 .. -1.20, z -1.00 .. 73.00 (lies on the vault's back wall, middle at z 36, faces -Y; the way through it stays free)
    B = Builder(); mt, ru = mats(B, "metal", "rusty"); M = T(0, -1.2, 36) @ Rx(pi / 2); GU, ST, GO, VI = hx("#50585F"), hx("#8B959D"), hx("#D6A840"), hx("#9A4CE8")          # (M: x = x, y = up, z = out of the wall)
    turned(B, [(26.6, 0.1), (26.6, 1.6), (27.2, 2.2), (28.2, 2.2), (28.5, 1.7), (32.6, 1.7), (32.9, 2.4), (34.4, 2.4), (34.8, 1.6), (36.6, 1.3), (37.0, 0.8), (37.0, 0.05)], 48, lambda i, k: mul(ST, 1.1) if k in (1, 2) else GO if k == 3 else GU if k == 4 else mul(ST, 0.9) if k in (6, 7) else mul(GU, 0.8), ru, M, uvu=14, uvv=0.03)
    at = lambda a, r, h: M @ Vector((math.cos(a) * r, math.sin(a) * r, h))
    for k in range(12):                                                                                                                # twelve locking bolts in their housings, lamps between
        a = k / 12 * tau; F = M @ Rz(a)
        def lock():
            rbeam(B, (30.6, 0, 2.3), (4.6, 3.0, 1.5), 0.4, GU, mt, "x", 0.25); rod(B, (27.6, 0, 2.6), (24.6 if k % 3 else 25.6, 0, 2.6), 0.85, 9, CHROME, mt, caps=True); turned(B, [(1.15, 0), (1.15, 0.5), (0.9, 0.7)], 9, GO, mt, T(28.2, 0, 2.6) @ Ry(-pi / 2)); [bolt(B, (30.6 + e * 1.6, q * 1.0, 3.05), (0, 0, 1), 0.34, ST, mt) for e in (-1, 1) for q in (-1, 1)]
        grab(B, lock, F); b = a + tau / 24; turned(B, [(0.95, 0), (0.95, 0.4), (0.7, 0.55), (0.5, 0.95), (0.001, 1.05)], 9, lambda i, q: GU if q < 2 else VI, mt, fr(at(b, 30.6, 1.68), (0, -1, 0)))
        for q in (-1, 1): bolt(B, at(b + q * 0.075, 33.65, 2.4), (0, -1, 0), 0.5, ST, mt)
    turned(B, [(9.2, 0.1), (9.2, 1.0), (8.6, 1.6), (6.8, 1.6), (6.4, 2.2), (5.2, 2.4)], 28, lambda i, k: mul(GU, 0.9) if k < 3 else GO if k == 3 else ST, ru, M, uvu=6)                       # the hub: a stepped boss, four curved handles with grips, the collector's gem
    for k in range(10): bolt(B, at(k / 10 * tau + 0.2, 7.7, 1.6), (0, -1, 0), 0.42, ST, mt)
    for k in range(4):
        a = k * pi / 2 + 0.4; pipe(B, [at(a - 0.2, 4.2, 2.6), at(a - 0.05, 7.5, 3.6), at(a + 0.06, 10.2, 3.7), at(a + 0.04, 12.4, 3.4)], [0.8, 0.66, 0.6, 0.6], GO, mt, 8, 3); turned(B, [(0.7, -1.6), (0.95, -1.2), (0.85, 0), (0.95, 1.2), (0.7, 1.6), (0.001, 1.75)], 9, mul(GU, 0.7), mt, fr(at(a + 0.04, 12.4, 3.4), Vector((math.cos(a + 0.04), 0, math.sin(a + 0.04)))))
    turned(B, [(5.0, 2.0), (5.0, 3.2), (4.5, 3.7), (3.9, 3.7), (3.6, 3.1), (0.001, 3.1)], 24, lambda i, k: GO if k < 4 else hx("#1C2026"), mt, M)
    P = [(0, 2.9), (1.45, 1.5), (1.9, 0), (1.45, -1.5), (0, -2.9), (-1.45, -1.5), (-1.9, 0), (-1.45, 1.5)]; fs = loft(B, [[M @ Vector((x * q, y * q, z)) for x, y in P] for q, z in ((1.0, 3.05), (1.0, 3.6), (0.42, 4.75))], VI, mt, (False, True), sharp=0.2)
    for j, f in enumerate(fs): B.facecol[f] = mul(hx("#C48CFF") if j in (1, 9, 10, 16) else VI, 0.72 + 0.10 * (j % 5))
    B.finish("lib_cr_vault_ring_ms4", ao=0.10, top=0.20, sun=(0.35, -0.75, 0.55), bounce=0.06)

# ==== batch 6: power pylon, search board, snares ========================================================================
@model
def lib_or1_pylon_ms4():   # x +-34.04, y +-18.25, z -0.60 .. 154.16 (24 stand along the roads, where the far versions are not used: kept light; the arms run along X)
    B = Builder(); mt, st, ru = mats(B, "metal", "stone", "rusty"); GA, GD = hx("#98A1A8"), hx("#727B83"); H = 150.0; C4 = ((-1, -1), (1, -1), (1, 1), (-1, 1))
    half = lambda z: 15.0 - 10.0 * z / 96.0 if z < 96 else 5.0 - 1.5 * (z - 96) / (H - 96); at = lambda i, z: Vector((C4[i % 4][0] * half(z), C4[i % 4][1] * half(z), z))
    for i in range(4):
        cx, cy = C4[i]
        for z0, z1, w in ((1.0, 50, 2.0), (50, 96, 1.6), (96, 142, 1.25)): a, b = at(i, z0), at(i, z1); P = [(0, 0), (-w, 0), (-w, 0.3), (-0.3, 0.3), (-0.3, w), (0, w)]; loft(B, [[p + Vector((cx * x, -cy * y, 0)) for x, y in P] for p in (a, b)], lambda c, n: mul(GA, 0.95 + 0.06 * n.z), ru, sharp=0.5)
        for z in (50, 96): turned(B, [(1.5, -1.6), (1.6, -1.4), (1.6, 1.4), (1.5, 1.6)], 6, GD, mt, T(*(at(i, z) + Vector((-cx * 0.5, -cy * 0.5, 0)))))                       # spliced legs
        stack(B, [(3.25, 3.25, 0.5, -0.6), (3.25, 3.25, 0.5, 2.2), (1.7, 1.7, 0.4, 3.9)], hx("#B5AC9C"), st, 1, 0.05, off=(cx * 15.0, cy * 15.0)); rbeam(B, (cx * 14.7, cy * 14.7, 4.0), (2.8, 2.8, 0.3), 0.1, GD, mt, "x", 0.05)
    lv = (2, 26, 48, 67, 83, 96, 108, 119, 130, 142)                                                                                       # crossed braces, taller panes below, a girt at each level
    for k, (z0, z1) in enumerate(zip(lv, lv[1:])):
        r = 0.44 - 0.02 * k
        for i in range(4):
            rod(B, at(i, z0), at(i + 1, z1), r * 1.1, 3, GD, mt); rod(B, at(i + 1, z0), at(i, z1), r * 1.1, 3, GD, mt); rod(B, at(i, z1), at(i + 1, z1), r * 1.2, 3, GA, mt)
            if k < 1: m = (at(i, z0) + at(i + 1, z1) + at(i + 1, z0) + at(i, z1)) / 4; rod(B, (at(i, z0) + at(i, z1)) / 2, m, r * 0.8, 3, GD, mt); rod(B, (at(i + 1, z0) + at(i + 1, z1)) / 2, m, r * 0.8, 3, GD, mt)
    for za, span in ((112.0, 34.0), (132.0, 26.0)):                                                                                       # the cross arms: tapered trusses, strings of glass discs, clamps
        for s in (-1, 1):
            h = half(za); tip = Vector((s * span, 0, za + 0.2)); lo = [Vector((s * h, q * h, za - 6)) for q in (-1, 1)]; hi = [Vector((s * h, q * h, za)) for q in (-1, 1)]
            for p in lo + hi: rod(B, p, tip, 0.45, 3, GA, mt)
            for t in (0.45,): a, b, c, d = [p.lerp(tip, t) for p in (lo[0], lo[1], hi[1], hi[0])]; [rod(B, p, q, 0.24, 3, GD, mt) for p, q in ((a, b), (b, c), (c, d), (d, a), (a, c))]
            x = s * (span - 1.5); turned(B, [(0.5, 0), (0.5, -1.0)], 6, GD, mt, T(x, 0, za)); turned(B, [(0.2, -1.0)] + [q for k in range(4) for q in ((0.35, -1.4 - k * 2.1), (1.4, -2.5 - k * 2.1), (0.35, -2.8 - k * 2.1))] + [(0.2, -10.0)], 6, lambda i, k: hx("#6FA3B8") if k % 3 == 1 else hx("#3E5E6C"), mt, T(x, 0, za)); rbeam(B, (x, 0, za - 10.3), (0.6, 2.6, 0.7), 0.15, GD, mt, "y", 0.1)
    for i in range(4): rod(B, at(i, 142), (0, 0, 153.2), 0.42, 4, GA, mt)
    turned(B, [(0.5, 151.5), (0.8, 152), (0.8, 152.8), (0.25, 153.2), (0.12, 154.1)], 7, GD, mt, ID)
    for k in range(3):                                                                                                                 # the red and white warning plates, hung on all four sides
        z = 99.0 + k * 2.9; h = half(z) + 0.35
        for a in range(4): grab(B, lambda: rbeam(B, (0, -h, z), (2 * h - 0.3, 0.28, 2.75), 0.08, (hx("#CC3E2E"), hx("#F0EEE6"))[k % 2], mt, "x", 0.03), Rz(a * pi / 2))
    for k in range(8): z = 9 + k * 5.0; p = at(1, z); rod(B, p, p + Vector((1.7 if k % 2 else -0.2, -0.2 if k % 2 else -1.7, 0)), 0.2, 3, GD, mt)                       # step bolts up one leg, a danger plate
    panel(B, (0, -half(14) - 0.1, 14.2), (1, 0, 0), (0, 0, 1), 4.2, 3.2, 0.3, 0.2, hx("#EFB02E"), mt); prism(B, [(0.5, 15.4), (-0.7, 14.1), (0.0, 14.1), (-0.4, 13.0), (0.8, 14.4), (0.1, 14.4)], -half(14) - 0.42, -half(14) - 0.28, 0.02, INK, mt); rod(B, (-half(14), -half(14), 14.2), (half(14), -half(14), 14.2), 0.3, 4, GD, mt)
    B.finish("lib_or1_pylon_ms4", ao=0.14, top=0.24, bounce=0.05)

@model
def lib_salv_board_ms4():   # x +-17.80, y -2.70 .. 9.89, z -0.24 .. 31.30 (six slots at x -10 0 10, z 24 and 16, a red lamp at the upper right of each; faces -Y)
    B = Builder(); wd, mt, cl = mats(B, "wood", "metal", "cloth"); rnd = random.Random(SEED4 + 51); PART = hx("#4A535B")
    for s in (-1, 1): strut(B, (s * 16.5, 3.5, 0), (s * 14.8, 0.9, 30.8), 1.7, 1.5, 0.3, OAKD, wd); stack(B, [(1.4, 1.4, 0.3, -0.24), (1.4, 1.4, 0.3, 0.5), (1.1, 1.1, 0.3, 0.8)], IRON, mt, 1, off=(s * 16.5, 3.5))
    strut(B, (0, 9.0, 0), (0, 1.4, 28.5), 1.5, 1.4, 0.3, OAKD, wd); rbeam(B, (0, 2.6, 8.0), (31.4, 0.8, 1.6), 0.2, OAK, wd, "x", 0.1); rail(B, [(0, 6.9, 7.6), (0, 5.0, 6.6), (0, 3.0, 7.6)], 0.2, ROPEC, cl, 5)
    for k in range(5): rbeam(B, (rnd.uniform(-0.2, 0.2), 0.05 * (k % 2), 13.4 + k * 3.6), (31.4, 0.9, 3.5), 0.14, mul((OAKL, hx("#B98A56"), hx("#C09468"))[k % 3], rnd.uniform(0.88, 1.03)), wd, "x", 0.06, 0.04)
    for s in (-1, 1):
        rbeam(B, (s * 16.4, -0.35, 21), (1.8, 1.9, 20.6), 0.3, OAKD, wd, "z", 0.2); rbeam(B, (0, -0.30, 21 + s * 9.7), (31.2, 1.7, 1.6), 0.25, mul(OAKD, 1.1), wd, "x", 0.05)
        for z in (11.4, 30.6): prism(B, [(s * 17.35, z - 0.9), (s * 14.0, z - 0.9), (s * 14.0, z + 0.7), (s * 17.35, z + 0.7)], -1.5, -1.3, 0.04, IRON, mt); [bolt(B, (s * x, -1.5, z - 0.1), (0, -1, 0), 0.24, STEEL, mt) for x in (14.7, 16.6)]
    rbeam(B, (0, 0.05, 30.1), (31.0, 0.8, 1.5), 0.1, OAKL, wd, "x", 0.05); rbeam(B, (0, -1.0, 28.9), (29.4, 0.4, 1.5), 0.1, hx("#2B2E33"), mt, "x", 0.05); [turned(B, [(0.42, 0), (0.42, 0.2), (0.3, 0.3), (0.001, 0.3)], 8, hx("#E9E3D2"), mt, fr((-12.8 + k * 3.2, -1.18, 28.9), (0, -1, 0))) for k in range(9)]
    for k in range(6):                                                                                                                 # canvas cards pinned up, a drawing of each part standing off it
        x, z = -10 + (k % 3) * 10, 24 - (k // 3) * 8; t = rnd.uniform(-0.03, 0.03); M = T(x, 0, z) @ Ry(t); panel(B, (x, -0.42, z), (1, 0, 0), (0, 0, 1), 8.0, 6.0, 0.4, 0.22, mul(OAKD, 0.8), wd)
        grab(B, lambda: sheet(B, lambda u, v: (-3.5 + 7.0 * u, -0.80 - 0.10 * math.sin(u * 6 + k) * math.sin(v * 5 + k), 2.45 - 4.9 * v), 5, 4, lambda c, n: mul(hx("#E2D3AC"), 0.94 + 0.08 * noise.noise(c * 0.5)), cl, flip=True), M)
        def part():
            y = -1.05
            if k == 0: loft(B, [[(a, y - 0.45 * math.cos(a * 0.6) + o, b) for a, o in ((-2.4, 0), (-1.2, 0), (0, 0), (1.2, 0), (2.0, 0), (2.0, 0.2), (0, 0.2), (-2.4, 0.2))] for b in (-1.5, 1.0)], PART, mt); [bolt(B, (a, y - 0.45 * math.cos(a * 0.6), b), (0, -1, 0), 0.22, CHROME, mt) for a in (-1.8, -0.6, 0.6, 1.5) for b in (-1.1, 0.6)]
            elif k == 1: prism(B, [(-2.6, -1.7), (0.4, -1.7), (1.9, 1.5), (0.2, 1.7), (-1.6, 0.0)], y - 0.35, y + 0.1, 0.14, PART, mt); rod(B, (-2.0, y - 0.4, -1.2), (0.8, y - 0.4, 1.2), 0.12, 4, CHROME, mt)
            elif k == 2: [turned(B, [(0.35, -1.6), (0.62, -1.5), (0.62, 1.1), (0.4, 1.25), (0.25, 1.3), (0.25, 1.55), (0.001, 1.55)], 8, lambda i, q: PART if q < 2 else BRASS, mt, T(-1.9 + a * 1.6, y - 0.2, 0)) for a in range(3)]
            elif k == 3: turned(B, [(0.3, 0.0), (0.9, 0.12), (1.8, 0.7), (1.7, 0.75), (0.8, 0.3), (0.001, 0.22)], 12, PART, mt, fr((-0.6, y + 0.1, 0.5), (0.25, -1, 0.35))); rod(B, (-0.6, y, 0.3), (-0.6, y, -2.0), 0.2, 5, PART, mt); rbeam(B, (-0.6, y, -1.9), (2.0, 0.4, 0.4), 0.08, PART, mt, "x", 0.05)
            elif k == 4: torus(B, (-0.5, y - 0.1, -0.1), 1.6, 0.36, 14, 5, PART, mt, axis=(0, 1, 0)); [turned(B, [(0.35, 0), (0.35, 0.5), (0.001, 0.55)], 6, BRASS, mt, fr((-0.5 + math.cos(a) * 1.6, y - 0.1, -0.1 + math.sin(a) * 1.6), (math.cos(a), 0, math.sin(a)))) for a in (0.8, 2.9, 5.0)]
            else: gear(B, T(-0.5, y - 0.1, -0.2) @ Rx(pi / 2), 2.0, 10, 0.4, PART, mt); turned(B, [(0.7, 0), (0.7, 0.15), (0.001, 0.4)], 9, hx("#7FD0D8"), mt, fr((-0.5, y - 0.45, -0.2), (0, -1, 0)))
        grab(B, part, M); [turned(B, [(0.24, 0), (0.24, 0.12), (0.001, 0.2)], 6, BRASS, mt, fr((x + a, -0.95, z + b), (0, -1, 0))) for a, b in ((-3.1, 2.1), (-3.1, -2.1), (3.1, -2.1))]
        turned(B, [(1.05, 0), (1.05, 0.55), (0.85, 0.75), (0.72, 0.6)], 10, IRON, mt, fr((x + 3, -0.62, z + 2), (0, -1, 0))); turned(B, [(0.74, 0), (0.74, 0.35), (0.45, 0.7), (0.001, 0.8)], 10, RED, mt, fr((x + 3, -1.05, z + 2), (0, -1, 0)))
    rbeam(B, (0, -1.6, 12.4), (18, 2.1, 0.6), 0.15, mul(OAK, 0.9), wd, "x", 0.1); rbeam(B, (0, -2.55, 12.8), (18, 0.28, 0.6), 0.06, OAK, wd, "x", 0.03)              # the shelf with chalks, a brush and a rag
    for q, c in enumerate((WHITE, hx("#F2D27A"), WHITE, hx("#E89080"))): a = rnd.uniform(-0.5, 0.5); p = Vector((-6 + q * 1.9, -1.7, 12.86)); rod(B, p, p + Vector((1.4, 0.4 * a, 0)), 0.17, 6, c, mt, caps=True)
    rbeam(B, (3.4, -1.7, 13.0), (2.4, 1.1, 0.7), 0.15, OAKL, wd, "x", 0.08)
    sheet(B, lambda u, v: (6.2 + 2.6 * u + 0.12 * math.sin(v * 5), -1.3 - 1.42 * min(1, v * 3) - 0.06 * math.sin(u * 9), 12.98 - max(0, v - 0.33) * (3.4 + 0.5 * math.sin(u * 4))), 6, 6, hx("#B4573A"), cl, hx("#93442C"), 0.07, flip=True)
    rbeam(B, (-15.6, -1.5, 17), (4.5, 0.25, 6.2), 0.1, OAKL, wd, "z", 0.04); [panel(B, (-15.6 + 0.08 * q, -1.62 - 0.05 * q, 16.8), (1, 0.0, 0.03 * q), (-0.03 * q, 0, 1), 3.7, 5.0, 0.1, 0.06, hx("#F3EEDF"), cl) for q in range(1)]; rbeam(B, (-15.6, -1.78, 19.7), (2.0, 0.4, 0.7), 0.12, STEEL, mt, "x", 0.05)
    for q in range(5): rbeam(B, (-15.6 - 0.25 * (q % 2), -1.75, 18.4 - q * 0.75), (2.6 - 0.5 * (q % 2), 0.03, 0.16), 0.01, hx("#5C6470"), cl, "x", 0.01)
    B.finish("lib_salv_board_ms4", ao=0.18, top=0.20, bounce=0.06)

def bell(B, p, r, mt, tilt=0.0): turned(B, [(0.001, 0.95), (0.3, 0.92), (0.55, 0.6), (0.66, 0.1), (0.95, -0.75), (1.0, -0.95), (0.86, -0.9), (0.55, 0.0), (0.001, 0.3)], 9, lambda i, k: hx("#D9C38A") if k < 5 else hx("#6A5C3C"), mt, T(*p) @ Rx(tilt) @ Matrix.Scale(r, 4)); ball(B, Vector(p) + Vector((0, 0.1, -0.85 * r)), 0.22 * r, IRON, mt, 5)
@model
def lib_snare_stake_ms4():   # x -3.82 .. 14.60, y -4.61 .. 3.72, z -1.04 .. 14.50 (the noose lies at (3.6, -2), the trip cord runs to a peg at x 14)
    B = Builder(); ru, cl, wd, mt = mats(B, "rusty", "cloth", "wood", "metal"); drift(B, 0, 0, 3.8, 3.6, 1.35, hx("#CDB382"), cl, 3, 14, 4)
    F = lambda t: Vector((0.6 * t, 0.4 * t, -1.0 + 14.4 * t)); d = F(1) - F(0)                                                              # a forged iron stake, twisted in the middle, its eye hammered round
    rows = [[F(t) + Vector((math.cos(a) * r, math.sin(a) * r, 0)) for a in [k * pi / 2 + tw for k in range(4)]] for t, r, tw in [(0, 0.45, 0.8), (0.2, 0.72, 0.8)] + [(0.30 + k * 0.05, 0.66, 0.8 + k * 0.55) for k in range(9)] + [(0.76, 0.70, 0.8 + 8 * 0.55), (0.93, 0.62, 0.8 + 8 * 0.55)]]; loft(B, rows, hx("#5A5450"), ru, sharp=0.5)
    ring(B, [(0.58 + math.cos(k / 14 * tau) * 0.95, 0.38, 13.35 + math.sin(k / 14 * tau) * 0.95) for k in range(14)], 0.30, hx("#6A625C"), ru, 6)
    swept(B, [(0.25 + math.cos(k * 0.85) * 0.86, 0.15 + math.sin(k * 0.85) * 0.86, 4.6 + k * 0.115) for k in range(32)], 0.15, hx("#A9B0B4"), mt, 4, 1)                                  # wire wound on it, then the noose with its running eye
    N_ = [(3.6 + math.cos(pi + k / 16 * tau) * 2.5, -2.0 + math.sin(pi + k / 16 * tau) * 2.45, 0.55 + 0.35 * math.sin(k * 0.7)) for k in range(17)]; swept(B, [(0.9, -0.6, 4.6), (1.3, -1.1, 2.6), (1.5, -1.3, 1.1)] + N_, 0.15, hx("#A9B0B4"), mt, 5, 2); torus(B, (1.2, -1.75, 0.75), 0.34, 0.12, 8, 4, CHROME, mt, axis=(0.3, 1, 0.2))
    rope(B, [(0.5, 0.3, 9.0), (3.2, 0.25, 7.1), (6.0, 0.15, 5.6), (10.0, 0.05, 3.7), (13.9, 0.0, 2.35)], 0.20, cl, sub=2); torus(B, (0.42, 0.28, 9.0), 0.78, 0.2, 9, 4, ROPEC, cl, axis=d); rail(B, [(6.0, 0.15, 5.5), (6.0, 0.15, 4.9)], 0.08, STEEL, mt, 4); bell(B, (6.0, 0.15, 4.15), 0.95, mt)
    pale(B, 14.1, 0.0, -1.0, 3.0, 0.48, (0.15, 0), 8, wd, OAKD, 6, 0.8); torus(B, (14.13, 0, 2.3), 0.55, 0.17, 8, 4, ROPEC, cl)
    sheet(B, lambda u, v: (0.95 + 0.25 * math.sin(v * 4) * v + 0.1 * u, -0.25 - 1.75 * u * (1 - 0.25 * v), 12.6 - 2.9 * v + 0.25 * math.sin(u * 3)), 4, 5, lambda c, n: hx("#E0B040") if 10.15 < c.z < 10.75 else hx("#8A4CC8"), cl, hx("#6A38A0"), 0.05); torus(B, (0.55, 0.35, 12.3), 0.78, 0.16, 8, 4, hx("#8A4CC8"), cl)
    for k in range(5): rock(B, (*pol(k * 1.35 + 0.4, 3.2, 0)[:2], 0.25), (0.55, 0.45, 0.4), hx("#B09A78"), wd, k + 5, 1)
    B.finish("lib_snare_stake_ms4", ao=0.24, top=0.24, bounce=0.05)

@model
def lib_snare_net_ms4():   # x +-35.55, y +-7.35, z -1.04 .. 24.80 (the net between x +-27; guys to pegs at x +-35, y +-7)
    B = Builder(); wd, cl, mt = mats(B, "wood", "cloth", "metal"); H = 22.0
    for s in (-1, 1):
        x = s * 28.0; stave(B, (x, 0, -1.0), (x + s * 1.4, 0, H + 2.2), 1.05, 0.85, mul(OAKD, 1.05), wd, 500 + s, 8); turned(B, [(1.0, -1.0), (1.12, -0.9), (1.12, 0.5), (0.8, 0.6)], 9, IRON, mt, T(x + s * 1.38, 0, H + 1.7)); drift(B, x, 0, 3.0, 3.0, 1.1, hx("#CDB382"), cl, 5 + s, 12, 3)
        for z, r in ((H - 0.2, 1.05), (1.8, 1.2)): tie(B, (x + s * 1.4 * z / H, 0, z), r, r, cl, int(z) + s, 1.5, 3)
        for q in (-1, 1): rope(B, [(x + s * 1.3, 0, H), (x + s * 4.4, q * 3.7, H * 0.48), (x + s * 7.0, q * 7.0, 0.9)], 0.19, cl, sub=2); pale(B, x + s * 7.1, q * 6.95, -1.0, 1.9, 0.42, (s * 0.3, q * 0.1), 30 + q, wd, OAKL, 5, 0.6)
    def P(u, v): return (-26.7 + 53.4 * u + 0.5 * math.sin(v * 5) * math.sin(u * 9), -0.2 - 1.3 * math.sin(u * pi) * math.sin(v * pi) + 0.25 * math.sin(u * 13), H - 1.0 - 19.6 * v - 2.0 * math.sin(pi * u) * (1 - v))
    netting(B, P, 14, 6, 0.17, ROPEC, cl)                                                                                                # the net hangs in slanted meshes, its edges bound with rope
    for v in (0.0, 1.0): rope(B, [P(k / 9, v) for k in range(10)], 0.28, cl, mul(ROPEC, 0.85), sub=1)
    for u in (0.0, 1.0): rope(B, [P(u, k / 4) for k in range(5)], 0.24, cl, mul(ROPEC, 0.85), sub=1); s = -1 if u == 0 else 1; [rail(B, [P(u, v), (s * (28.0 + 1.4 * P(u, v)[2] / H - 0.4), 0, P(u, v)[2] + 0.4)], 0.16, ROPEC, cl, 4) for v in (0.02, 0.5, 0.97)]
    for k in range(9): p = P((k + 0.5) / 9, 1.0); turned(B, [(0.3, -0.5), (0.5, -0.2), (0.5, 0.3), (0.3, 0.55)], 6, hx("#6C7076"), mt, T(p[0], p[1], p[2]) @ Ry(pi / 2))              # lead weights along the foot
    TL = lambda u: Vector((-28.9 + 57.8 * u, 0, H + 1.3 - 0.9 * math.sin(u * pi))); rope(B, [TL(k / 8) for k in range(9)], 0.2, cl, mul(ROPEC, 0.8), sub=1)                                    # the bell line with its rags
    for k in range(5):
        u = 0.13 + k * 0.185; p = TL(u); rail(B, [p, p - Z * 0.8], 0.09, STEEL, mt, 3); bell(B, p - Z * 1.65, 0.95, mt, 0.12 * (-1) ** k); q = TL(u + 0.04); c = hx("#8A4CC8") if k % 2 == 0 else hx("#E0B040")
        sheet(B, lambda a, b, q=q, k=k: (q.x + 1.3 * a - 0.25 * b, q.y + 0.35 * math.sin(b * 3 + k) * b, q.z - 0.1 - (2.5 + 0.5 * (a > 0.5)) * b), 2, 4, c, cl, mul(c, 0.75), 0.05)
    B.finish("lib_snare_net_ms4", ao=0.12, top=0.22, bounce=0.06)

# ==== more batches above this line ======================================================================================
for _n, _r in (("lib_wt_balcony_ms4", 0.35), ("lib_wt_flowerbox_ms4", 0.40), ("lib_wt_chimney_ms4", 0.40), ("lib_wt_awning_ms4", 0.40), ("lib_camp1_palisade_ms4", 0.40), ("lib_camp1_cage_wood_ms4", 0.40), ("lib_camp1_cage_wood_done_ms4", 0.40), ("lib_camp1_cage_ice_ms4", 0.33), ("lib_camp1_cage_ice_done_ms4", 0.40), ("lib_salv_tractorb_ms4", 0.35), ("lib_salv_crane_ms4", 0.35), ("lib_salv_craneb_ms4", 0.40), ("lib_cr_crane_ms4", 0.35), ("lib_cr_deck_crane_ms4", 0.35), ("lib_cr_stack_ms4", 0.40), ("lib_cr_catwalk_ms4", 0.44), ("lib_rail_trestle_ms4", 0.32), ("lib_tunnel_portal_ms4", 0.32), ("lib_wt_railing_ms4", 0.40), ("lib_wt_lamp2_ms4", 0.38), ("lib_wt_planter_ms4", 0.42), ("lib_dry_well_ms4", 0.32), ("lib_cr_vault_ring_ms4", 0.34), ("lib_or1_pylon_ms4", 0.55), ("lib_salv_board_ms4", 0.35), ("lib_snare_stake_ms4", 0.40), ("lib_snare_net_ms4", 0.45)): farther(_n, _r)
# ---- run ---------------------------------------------------------------------------------------------------------------
if __name__ == "__main__":
    for name, fn in MODELS.items():
        if ONLY and name not in ONLY: continue
        reset(); K[0] = 1.0; fn(); p, tris = export(name); print("TRIS", name, tris, os.path.getsize(p) // 1024)
    print("DONE")
