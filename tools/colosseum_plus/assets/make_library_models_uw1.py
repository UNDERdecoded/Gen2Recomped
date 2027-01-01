# COLOSSEUM+ asset library (UW1, 2026-12-31; user: "revamp the underwater areas and the oceans to be more detailed and fitting for
# the game", "Make new models and revamp some of the ones we have already to go with the underwater and sea areas"): ORIGINAL models
# for the world below the water (no disc data, no game art; every shape and texture generated here).
#   NEW: coral_stag / coral_brain / coral_table / sea_fan / tube_sponge / anemone / giant_clam / kelp_short / kelp_mid / kelp_giant /
#        reef_arch / reef_head / vent_chimney / amphorae / anchor_chain / mast_broken / orre_guardian / orre_gate / sea_chest /
#        whale_bones / ship_ribs / glow_bulbs / glow_whips / shell_bed / basalt_columns / column_sunk / crate_sunk / planks_sunk
#   RE-MADE (same id, origin, footprint and height as the piece it replaces: fit()): seaweed, kelp_tall (+ far versions _lod), coral_rock,
#        barnacle_rock, anchor, ship_bow (rowboat, rope_coil were tried too: the older ones looked better and stay)
# Helpers = make_library_models_fos1.py's (carve, add, tube, shell, lathe, tex_rock, tex_blocks, preview). Fronts face -Y.
#   blender.exe -b --factory-startup --python make_library_models_uw1.py -- <outdir> [name,name,...]
import os, sys
_h3 = os.path.dirname(os.path.abspath(__file__))
_s3 = open(os.path.join(_h3, "make_library_models_fos1.py"), encoding="utf-8").read()
exec(_s3.split("@model\ndef lib_sand_tower_fos1")[0])
_RUN = _RUN.replace("make_library_models_fos1.py", "make_library_models_uw1.py").replace("library_fos1_manifest", "library_uw1_manifest")
MODELS.clear()
SEEDU = 12310


# colours held by the points: a blade or a branch runs softly from root to tip (the old way painted whole faces: hard patches)
_fin = "def finish" + _s2.__class__(open(os.path.join(_h3, "make_library_models.py"), encoding="utf-8").read()).split("    def finish", 1)[1].split("\ndef export", 1)[0]
_fin = _fin.replace("\n    ", "\n").replace("base[k] * occ", "(self.vcol.get(v) or base)[k] * occ"); assert "self.vcol" in _fin
exec(_fin.replace("def finish", "def _finish_v", 1)); Builder.finish = _finish_v
_binit = Builder.__init__
def _binit2(self): _binit(self); self.vcol = {}
Builder.__init__ = _binit2


# ---- helpers -----------------------------------------------------------------------------------------------------------
def mix(a, b, t): return tuple(a[k] * (1 - t) + b[k] * t for k in range(3)) + (1.0,)
def mats(B, name, a, b, c, seed, tex=None):
    return B.mat(material(name, tex or tex_rock(name, a, b, c, seed))), B.mat(material(name + "_vc"))


def stem(B, pts, r0, r1, seg, col, mi, tip=True, bump=0.0):
    """a smooth closed branch from pts[0] to a rounded tip; col(t) or a colour"""
    n = len(pts) - 1; rings = []; up0 = Vector((0.13, 0.31, 0.94)); a = None
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, n)] - pts[max(i - 1, 0)]).normalized()
        if a is None: a = d.cross(up0); a = a.normalized() if a.length > 0.05 else d.cross(Vector((1, 0, 0))).normalized()
        else: a = (a - d * a.dot(d)).normalized()
        b = d.cross(a); r = r0 + (r1 - r0) * i / n
        rings.append([B.bm.verts.new(p + (a * math.cos(k / seg * tau) + b * math.sin(k / seg * tau)) * r * (1 + bump * noise.noise(p * 0.9 + Vector((k * 1.7, 0, 0))))) for k in range(seg)])
    C = col if callable(col) else (lambda t: col)
    def put(vs, t):
        f = B.bm.faces.new(vs); f.smooth = True; f.material_index = mi; B.facecol[f] = C(t)
        for l in f.loops: l[B.uv].uv = (0.5, 0.5)
    for i in range(n + 1):
        for v in rings[i]: B.vcol[v] = C(i / n)
    for i in range(n):
        for k in range(seg): put([rings[i][k], rings[i][(k + 1) % seg], rings[i + 1][(k + 1) % seg], rings[i + 1][k]], (i + 0.5) / n)
    if tip:
        d = (pts[n] - pts[n - 1]).normalized(); e = B.bm.verts.new(pts[n] + d * r1 * 0.8); B.vcol[e] = C(1.0)
        for k in range(seg): put([rings[n][k], rings[n][(k + 1) % seg], e], 1.0)
    return rings


def blade(B, pts, wid, side, col, mi, fold=0.18):
    """a leaf ribbon with a midrib: pts along it, wid[i] half width, side(i) the direction across; col(t, edge)"""
    n = len(pts) - 1; rows = []
    for i, p in enumerate(pts):
        s = side(i).normalized(); d = (pts[min(i + 1, n)] - pts[max(i - 1, 0)]).normalized(); up = s.cross(d).normalized(); w = wid[i]
        row = [B.bm.verts.new(p - s * w), B.bm.verts.new(p - up * w * fold), B.bm.verts.new(p + s * w)]; rows.append(row); t = i / n
        c = col(t, 1); e = mix(c, (0.86, 0.95, 0.55, 1), 0.10 + 0.26 * t)                                     # (the thin edge lets the light through: paler than the rib)
        for v, q in zip(row, (e, mix(c, (0.05, 0.12, 0.06, 1), 0.14), e)): B.vcol[v] = q
    for i in range(n):
        for k in range(2):
            f = B.bm.faces.new([rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k]]); f.smooth = True; f.material_index = mi
            B.facecol[f] = col((i + 0.5) / n, k)
            for l in f.loops: l[B.uv].uv = (0.5, 0.5)


def fit(name, lo, hi):
    """scale the finished model into the old piece's box (game axes: x, y up, z = -Blender y): same origin, footprint and height"""
    ob = bpy.data.objects[name]; V = ob.data.vertices
    a = [min(v.co[k] for v in V) for k in range(3)]; b = [max(v.co[k] for v in V) for k in range(3)]
    L = (lo[0], -hi[2], lo[1]); H = (hi[0], -lo[2], hi[1])
    for v in V:
        for k in range(3): v.co[k] = L[k] + (v.co[k] - a[k]) / max(1e-6, b[k] - a[k]) * (H[k] - L[k])


def tex_coral(name, base, light, dark, seed, w=128, h=128, cell=9.0, groove=0.0):
    """a living skin: little cups all over it (groove 0) or a winding maze of ridges (groove 1)"""
    img = bpy.data.images.new(name, w, h, alpha=False); px = [0.0] * (w * h * 4)
    for y in range(h):
        for x in range(w):
            u, v = x / w * tau, y / h * tau; P = Vector((math.cos(u) * 1.5, math.sin(u) * 1.5, math.cos(v) * 1.5 + seed)); Q = Vector((math.sin(v) * 1.5, 0.3, 0))
            n1 = noise.noise((P + Q) * 1.4); n2 = noise.noise((P + Q) * cell * 0.45); n3 = noise.noise((P + Q) * cell)
            if groove: m = max(0.0, 1 - abs(n2) / 0.16); g = 1.08 - 0.52 * m
            else: m = max(0.0, n3 - 0.12) * 2.0; g = 1.0 - 0.55 * min(1, m)
            t = max(0.0, 0.5 + 0.7 * n1); col = [base[k] * (1 - t) + light[k] * t for k in range(3)]
            i = (y * w + x) * 4
            for k in range(3): px[i + k] = max(0.0, min(1.0, col[k] * g + dark[k] * (1 - g) * 0.35))
            px[i + 3] = 1.0
    img.pixels = px; img.pack(); return img


def wood(name, seed, a="#94795C", b="#6A5642", c="#94A07E"):
    """old ship's timber: long grain, dark seams, a green-grey bloom of weed"""
    w, h = 128, 128; img = bpy.data.images.new(name, w, h, alpha=False); px = [0.0] * (w * h * 4); a, b, c = hx(a), hx(b), hx(c); rnd = random.Random(seed); tone = [rnd.uniform(0.82, 1.12) for _ in range(6)]
    for y in range(h):
        for x in range(w):
            r = y * 6 // h; fy = (y * 6 / h) % 1; u = x / w * tau
            n1 = noise.noise(Vector((math.cos(u) * 1.2, math.sin(u) * 1.2, y * 0.16 + seed))); n2 = noise.noise(Vector((math.cos(u) * 3, math.sin(u) * 3, y * 0.05 + seed + 9)))
            t = 0.5 + 0.5 * n1; col = [a[k] * t + b[k] * (1 - t) for k in range(3)]; m = max(0.0, n2 * 1.5 - 0.1); col = [col[k] * (1 - m) + c[k] * m for k in range(3)]
            g = tone[r] * (0.94 + 0.12 * n1) * (0.42 if fy < 0.06 else 1.0); i = (y * w + x) * 4
            for k in range(3): px[i + k] = max(0.0, min(1.0, col[k] * g))
            px[i + 3] = 1.0
    img.pixels = px; img.pack(); return img


def boulder(B, blobs, vox, tris, mi, seed, col=WHITE, disp=0.45, cut=None, uvs=0.03):
    V, F = carve(blobs, vox, tris, disp, cut, seed); add(B, V, F, mi, col, uvs); return V


def barnacles(B, V, n, mi, rnd, zmin=2.0, size=(0.5, 1.1)):
    """clusters of little cones with dark mouths stuck on the rock's own points"""
    cand = [v for v in V if v.z > zmin]
    if not cand: return
    for _ in range(n):
        p = rnd.choice(cand); r = rnd.uniform(*size); up = (Vector((p.x, p.y, 0)).normalized() * 0.7 + Vector((0, 0, 0.7))).normalized()
        q = Vector((0, 0, 1)).rotation_difference(up); n0 = set(B.bm.verts)
        lathe(B, [(r, -0.3 * r), (r * 0.55, r * 0.9), (r * 0.3, r * 0.45)], 6, lambda i, k: hx("#E6DFCB") if k == 0 else hx("#4A4038"), mi)
        for v in B.bm.verts:
            if v not in n0: v.co = p + q @ v.co


def moved(B, n0, fn):
    for v in B.bm.verts:
        if v not in n0: v.co = fn(v.co)


def leaf_col(a, b, c):
    a, b, c = hx(a), hx(b), hx(c)
    return lambda t, k: mix(mix(a, b, min(1, t * 1.6) ** 0.8), c, max(0.0, t - 0.45) ** 1.5 * 1.9)


_drift0 = drift
def drift(B, cx, cy, rx, ry, h, k, mi, sand=SAND, seg=28, hole=None):   # (the sand heap in the sand's own colour: these stand without a picture)
    old = set(B.bm.faces); _drift0(B, cx, cy, rx, ry, h, k, mi, sand, seg, hole)
    for f in B.bm.faces:
        if f not in old: B.facecol[f] = mix(sand, hx("#A89A78"), 0.35 * abs(noise.noise(f.calc_center_median() * 0.13)))


# ---- plants --------------------------------------------------------------------------------------------------------------
def kelp(name, h, n, spread, blades, seed, seg=4, w=1.6, L=11, up=0.0):
    """a stand of kelp: ropes that wind up from a gripping root, long leaves with gas bulbs at their feet, a crown of leaves on top"""
    rnd = random.Random(seed); B = Builder(); mi = B.mat(material(name + "_vc")); rope = [hx("#6B6A2C"), hx("#9AA044")]; lc = leaf_col("#4F6A26", "#8FA63A", "#D2C65E")
    for k in range(9):
        a = k / 9 * tau; stem(B, [Vector((0, 0, 1.5)), pol(a, spread * 0.5, 0.9), pol(a + 0.4, spread * 0.95, -0.4)], 0.55, 0.2, 3, hx("#5A4A2A"), mi, tip=False)
    base0 = lambda o: o.cross(Vector((0, 0, 1)))
    for s in range(n):
        a = s / n * tau + rnd.uniform(-0.4, 0.4); hh = h * (1.0 if s == 0 else rnd.uniform(0.55, 0.92)); ph = rnd.uniform(0, tau); r0 = spread * (0.15 if s == 0 else 0.55)
        def P(t): return Vector((math.cos(a) * r0 + math.sin(ph + t * 5.0) * spread * 0.32 * t, math.sin(a) * r0 + math.cos(ph * 1.3 + t * 4.2) * spread * 0.32 * t, 0.6 + t * hh * 0.93))
        m = max(5, int(hh / 11)); stem(B, [P(i / m) for i in range(m + 1)], 0.42, 0.18, 3, lambda t: mix(rope[0], rope[1], t), mi)
        nb = max(4, int(blades * hh / h))
        for j in range(nb):
            t = 0.12 + 0.86 * j / max(1, nb - 1); p = P(t); aa = a + j * 2.4 + rnd.uniform(-0.3, 0.3); out = Vector((math.cos(aa), math.sin(aa), 0)); LL = L * rnd.uniform(0.75, 1.15) * (1.1 - 0.35 * abs(t - 0.5)); ww = w * rnd.uniform(0.8, 1.15); tw = rnd.uniform(0.6, 1.4)
            q = p + out * 1.1 + Vector((0, 0, 0.5))
            if j % 2 == 0: lathe(B, [(0.001, 0.8), (0.55, 0.0), (0.001, -0.8)], 4, rope[1], mi, c=tuple(q))
            pts = [q + out * LL * u * (0.73 - 0.45 * up) + Vector((0, 0, LL * ((0.95 + 0.55 * up) * u - (0.62 + 0.1 * up) * u * u) + math.sin(u * 6 + ph) * 0.5)) + base0(out) * math.sin(u * 5.5 + ph) * LL * 0.07 for u in [i / seg for i in range(seg + 1)]]
            base = out.cross(Vector((0, 0, 1)))
            blade(B, pts, [ww * v for v in ([0.35, 0.95, 1.0, 0.72, 0.06] if seg == 4 else [0.35, 1.0, 0.8, 0.06])], lambda i: base + Vector((0, 0, 0.5 * math.sin(i * tw + ph))), lc, mi)
    B.finish(name, ao=0.45, top=0.22)


@model
def lib_kelp_short_uw1(): kelp("lib_kelp_short_uw1", 42.0, 2, 4.5, 14, SEEDU + 1, seg=3, w=1.5, L=14)
@model
def lib_kelp_mid_uw1(): kelp("lib_kelp_mid_uw1", 78.0, 2, 5.0, 24, SEEDU + 2, seg=3, w=2.0, L=19)
@model
def lib_kelp_giant_uw1(): kelp("lib_kelp_giant_uw1", 128.0, 2, 6.5, 28, SEEDU + 3, seg=3, w=2.9, L=27)


# ---- corals and soft animals -------------------------------------------------------------------------------------------------
def grow(B, p, d, L, r, lev, rnd, col, mi, seg=5):
    """a branching coral arm: bends up, forks, ends in pale rounded tips"""
    n = 2 if lev else 3; pts = [p]; q = p; dd = d.normalized()
    for i in range(n):
        dd = (dd + Vector((rnd.uniform(-0.25, 0.25), rnd.uniform(-0.25, 0.25), 0.22))).normalized()
        q = q + dd * L / n; pts.append(q)
    r1 = r * (0.72 if lev else 0.5); stem(B, pts, r, r1, seg, (lambda t: col[0]) if lev else (lambda t: mix(col[0], col[1], t ** 1.5)), mi, tip=not lev, bump=0.12)
    if lev:
        a0 = rnd.uniform(0, tau)
        for j in range(2):
            a = a0 + j * math.pi; s = Vector((math.cos(a), math.sin(a), 0)); grow(B, q - dd * r1 * 0.4, dd + s * rnd.uniform(0.55, 0.85), L * rnd.uniform(0.66, 0.82), r1 * 0.95, lev - 1, rnd, col, mi, max(4, seg - 1))


@model
def lib_coral_stag_uw1():
    rnd = random.Random(SEEDU + 11); B = Builder(); rock, mi = mats(B, "uw1_stag", hx("#A79C88"), hx("#837862"), hx("#C4BAA2"), 5); boulder(B, [((0, 0, 0.0), (7.2, 6.2, 3.2)), ((3.6, -2.4, -0.3), (4.4, 3.8, 2.4)), ((-4, 2, -0.3), (4, 3.6, 2.6))], 0.7, 300, rock, 5, lambda c, n: mix(WHITE, hx("#C98F86"), max(0, n.z) * 0.4), 0.28, uvs=0.05)
    for k in range(6): a = k / 6 * tau + rnd.uniform(-0.3, 0.3); grow(B, pol(a, 2.6, 1.6), pol(a, 0.75, 1.0), 6.6, 1.15, 2 if k % 2 == 0 else 1, rnd, (hx("#D9603F"), hx("#FFE2B8")), mi, 5)
    B.finish("lib_coral_stag_uw1", ao=0.45, top=0.3)


@model
def lib_coral_brain_uw1():
    rnd = random.Random(SEEDU + 12); B = Builder(); m1 = B.mat(material("uw1_brain", tex_coral("uw1_brain", hx("#C79A4E"), hx("#E3C172"), hx("#5E3E22"), 3, cell=8, groove=1))); m2 = B.mat(material("uw1_brain2", tex_coral("uw1_brain2", hx("#7FA06A"), hx("#B6C98A"), hx("#33452E"), 8, cell=9, groove=1)))
    B.blob((0, 0, -2.0), (9.5, 8.8, 8.6), 3, 1.0, WHITE, m1, rnd, amp=0.12, uvs=0.55); B.blob((9.6, -4.2, -1.4), (5.0, 4.8, 4.6), 2, 1.0, WHITE, m2, rnd, amp=0.12, uvs=0.5); B.blob((-8.4, -6.4, -1.0), (3.6, 3.4, 3.2), 2, 1.0, WHITE, m1, rnd, amp=0.12, uvs=0.5)
    B.finish("lib_coral_brain_uw1", ao=0.42, top=0.32)


def plate(B, c, R, col, rim, mi, rnd, lean=0.0, seg=18):
    """a table coral's plate: thin, dished, its rim softly lobed; dark in the middle, pale at the growing edge, fine ribs only as colour"""
    k = rnd.uniform(0, 50); w = lambda a: 1 + 0.20 * noise.noise(Vector((math.cos(a) * 1.5 + k, math.sin(a) * 1.5, 0))) + 0.035 * math.sin(a * 5 + k); n0 = set(B.bm.verts); la = rnd.uniform(0, tau); dk = mix(col, (0.12, 0.09, 0.10, 1), 0.5); th = min(1.0, R / 7)
    prof = [(0.9, -R * 0.40), (R * 0.40, -1.0 * th), (R * 0.86, -0.25 * th), (R * 0.97, 0.05), (R, 0.40 * th), (R * 0.95, 0.72 * th), (R * 0.80, 0.62 * th), (R * 0.56, 0.34 * th), (R * 0.28, 0.20 * th), (0.001, 0.16 * th)]
    lathe(B, prof, seg, col, mi, smooth=True)
    def f(p): a = math.atan2(p.y, p.x); r = p.length; s = w(a) if r > 1 else 1; return Vector(c) + Vector((p.x * s, p.y * s, p.z + (p.x * math.cos(la) + p.y * math.sin(la)) * lean + 0.5 * th * noise.noise(Vector((p.x * 0.22 + k, p.y * 0.22, 0)))))
    new = [v for v in B.bm.verts if v not in n0]
    for v in new:
        p = v.co; r = Vector((p.x, p.y)).length / R; up = p.z > -0.1 * th; a = math.atan2(p.y, p.x); g = 0.5 + 0.5 * math.sin(a * seg * 0.5 + k)
        B.vcol[v] = mix(mix(mix(dk, col, 0.55 + 0.45 * r), rim, max(0.0, (r - 0.62) / 0.38) ** 2 * 0.95), dk, 0.10 * g) if up else mix(dk, col, 0.35 * r)
    moved(B, n0, f)
    for e in B.bm.edges:
        if e.verts[0] not in n0: e.smooth = True


@model
def lib_coral_table_uw1():
    rnd = random.Random(SEEDU + 13); B = Builder(); rock, mi = mats(B, "uw1_table", hx("#A79C88"), hx("#837862"), hx("#C4BAA2"), 9); boulder(B, [((0, 0, 1.0), (6.2, 5.4, 4.6)), ((2.8, -2, 0), (4.4, 3.6, 3.0)), ((-3.4, 1.6, 0), (3.6, 3.4, 3.0))], 0.7, 320, rock, 9, lambda c, n: mix(WHITE, hx("#C98F86"), max(0, n.z) * 0.4), 0.28, uvs=0.05)
    for (c, R, a, b, l) in (((0.5, 1, 13.5), 12.5, "#A8875A", "#E8D8B0", 0.06), ((-6.5, -3.5, 8.0), 8.0, "#8E6E8E", "#E4CBE0", -0.10), ((7.2, -4.4, 6.6), 6.8, "#A8875A", "#E8D8B0", 0.14)): plate(B, c, R, hx(a), hx(b), mi, rnd, l, 24)
    B.finish("lib_coral_table_uw1", ao=0.4, top=0.34)


@model
def lib_sea_fan_uw1():
    rnd = random.Random(SEEDU + 14); B = Builder(); mi = B.mat(material("uw1_fan_vc")); c0, c1 = hx("#7A2A66"), hx("#E88AB4"); B.blob((0, 0, -0.6), (3.2, 2.6, 2.0), 1, 1.0, hx("#8C826E"), mi, rnd, amp=0.35)
    def arm(p, a, L, r, lev):
        q = p; pts = [p]
        for i in range(2): a += rnd.uniform(-0.12, 0.12); q = q + Vector((math.sin(a) * L / 2, rnd.uniform(-0.25, 0.25), math.cos(a) * L / 2)); pts.append(q)
        t = 1 - lev / 5; stem(B, pts, r, r * 0.7, 3, lambda u: mix(c0, c1, min(1, t + u * 0.25)), mi, tip=False)
        if lev:
            for s in (-1, 1): arm(q, a + s * rnd.uniform(0.28, 0.46), L * rnd.uniform(0.70, 0.84), r * 0.68, lev - 1)
        else:                                                    # the lace between the last twigs: one thin leaf each
            w = 1.0; B.quad([q, q + Vector((math.sin(a - 0.3) * w * 1.5, 0.1, math.cos(a - 0.3) * w * 1.5)), q + Vector((math.sin(a) * w * 2.3, 0, math.cos(a) * w * 2.3)), q + Vector((math.sin(a + 0.3) * w * 1.5, -0.1, math.cos(a + 0.3) * w * 1.5))], c1, mi)
    for a in (-0.62, 0.05, 0.66): arm(Vector((a, 0, 0.8)), a * 1.1, 6.4, 0.6, 4)
    B.finish("lib_sea_fan_uw1", ao=0.35, top=0.2)


@model
def lib_tube_sponge_uw1():
    rnd = random.Random(SEEDU + 15); B = Builder(); m1 = B.mat(material("uw1_sponge", tex_coral("uw1_sponge", hx("#D9A03A"), hx("#F2CE6E"), hx("#6A3E1A"), 21, cell=12))); B.blob((0, 0, -1), (6, 5.4, 2.8), 2, 1.0, WHITE, m1, rnd, amp=0.35, uvs=0.5)
    for k, (a, r, h, w) in enumerate(((0.2, 0.5, 21, 2.7), (1.5, 3.4, 15, 2.3), (2.7, 3.6, 18, 2.4), (3.9, 3.5, 11, 2.0), (5.1, 3.6, 13.5, 2.2), (5.9, 6.0, 7, 1.6))):
        n0 = set(B.bm.verts); lean = 0.16 + 0.04 * k; ca, sa = math.cos(a), math.sin(a)
        lathe(B, [(w * 0.8, -1), (w * 0.95, h * 0.25), (w * 0.85, h * 0.5), (w * 1.05, h * 0.75), (w * 1.18, h * 0.97), (w * 1.02, h), (w * 0.78, h * 0.97), (w * 0.6, h * 0.80), (0.001, h * 0.74)], 8, lambda i, j: WHITE if j < 4 else hx("#F6E2A0") if j < 6 else hx("#5A2E14"), m1)
        moved(B, n0, lambda p: Vector((p.x + ca * (r + p.z * lean * (p.z / h)), p.y + sa * (r + p.z * lean * (p.z / h)), p.z + 0.4)) + Vector((noise.noise(p * 0.3 + Vector((k * 9, 0, 0))), noise.noise(p * 0.3 + Vector((0, k * 9, 0))), 0)) * 0.7)
    B.finish("lib_tube_sponge_uw1", ao=0.42, top=0.28)


@model
def lib_anemone_uw1():
    rnd = random.Random(SEEDU + 16); B = Builder(); mi = B.mat(material("uw1_anem_vc")); lathe(B, [(3.4, -0.6), (2.9, 1.2), (3.2, 3.0), (4.2, 4.4), (3.6, 5.0), (0.001, 4.5)], 12, lambda i, k: hx("#B4506E") if k < 2 else hx("#D87A8E") if k < 4 else hx("#6E2C4E"), mi)
    for ring, (n, r, L, up) in enumerate(((13, 3.6, 5.4, 0.25), (10, 2.4, 6.0, 0.75), (6, 1.0, 5.6, 1.6))):
        for k in range(n):
            a = k / n * tau + ring * 0.3; o = Vector((math.cos(a), math.sin(a), 0)); L2 = L * rnd.uniform(0.85, 1.15); b = Vector((-o.y, o.x, 0)) * rnd.uniform(-0.8, 0.8)
            stem(B, [o * r + Vector((0, 0, 4.5)), o * (r + L2 * 0.45) + b * 0.4 + Vector((0, 0, 4.5 + L2 * (0.30 + up * 0.35))), o * (r + L2 * 0.8) + b + Vector((0, 0, 4.4 + L2 * (0.2 + up * 0.6)))], 0.62, 0.34, 4, lambda t: mix(hx("#E48C8C"), hx("#FFF2C8"), t ** 2), mi)
    B.finish("lib_anemone_uw1", ao=0.4, top=0.25)


@model
def lib_giant_clam_uw1():
    rnd = random.Random(SEEDU + 17); B = Builder(); sh, mi = mats(B, "uw1_clam", hx("#E9DFC8"), hx("#CDBF9F"), hx("#F8F2E2"), 31); N, M = 40, 7; R = 13.0
    # each valve: a hinge line on the floor, five deep folds that fan out to a waving rim; the two lean apart
    def pt(sg, i, t):
        u = i / N * math.pi; fold = math.sin(u * 10 - 0.6); rr = R * (1 + 0.10 * fold * t) * (0.16 + 0.84 * math.sin(t * math.pi / 2)); belly = 5.2 * math.sin(math.pi * min(1, t * 0.86 + 0.06)) * (0.35 + 0.65 * math.sin(u))
        return Vector((math.cos(u) * rr, sg * (0.5 + belly + t * 1.4 * math.sin(u) + 1.7 * fold * t * math.sin(u) * sg), 0.2 + math.sin(u) * rr * 0.80))
    rims = []
    for sg in (-1, 1):
        rows = [[B.bm.verts.new(pt(sg, i, j / M)) for i in range(N + 1)] for j in range(M + 1)]; rims.append([v.co.copy() for v in rows[M]])
        for j in range(M):
            for i in range(N):
                f = B.bm.faces.new([rows[j][i], rows[j][i + 1], rows[j + 1][i + 1], rows[j + 1][i]] if sg > 0 else [rows[j + 1][i], rows[j + 1][i + 1], rows[j][i + 1], rows[j][i]]); f.smooth = True; f.material_index = sh; B.facecol[f] = mix(mix(hx("#FFFFFF"), hx("#B8A888"), 0.75 * (1 - j / M)), hx("#8A7C62"), 0.42 * max(0, -math.sin((i + 0.5) / N * math.pi * 10 - 0.6)))
                for l in f.loops: l[B.uv].uv = (l.vert.co.x * 0.06, l.vert.co.z * 0.08)
    for i in range(N):                                           # the mantle: a rolled, spotted lip of turquoise and violet between the shells
        A, D = rims[0][i], rims[0][i + 1]; E, G = rims[1][i], rims[1][i + 1]; c = [hx("#38B0CC"), hx("#7A6CE0"), hx("#4CD8C4"), hx("#38B0CC")][i % 4]; dn = Vector((0, 0, -1.7)); m0, m1 = (A + E) / 2 + dn, (D + G) / 2 + dn; a0, d0, e0, g0 = [A.lerp(m0, 0.16) + Vector((0, 0, 0.5)), D.lerp(m1, 0.16) + Vector((0, 0, 0.5)), E.lerp(m0, 0.16) + Vector((0, 0, 0.5)), G.lerp(m1, 0.16) + Vector((0, 0, 0.5))]
        for q, cc in (([A, D, d0, a0], mix(c, WHITE, 0.35)), ([a0, d0, m1, m0], c), ([m0, m1, g0, e0], mix(c, (0.1, 0.1, 0.3, 1), 0.2)), ([e0, g0, G, E], mix(c, WHITE, 0.35))): f = B.quad(q, cc, mi); f.smooth = True
    for k in range(5): a = rnd.uniform(0, tau); B.blob((math.cos(a) * 11, math.sin(a) * 7, -0.6), (rnd.uniform(1.5, 3),) * 2 + (1.4,), 1, 1.0, WHITE, sh, rnd, amp=0.4, uvs=0.5)
    R = Matrix.Rotation(0.62, 4, "X"); [setattr(v, "co", R @ v.co + Vector((0, 0, 1.2))) for v in B.bm.verts]                                                   # it lies open toward the front: the mantle shows
    B.finish("lib_giant_clam_uw1", ao=0.25, top=0.3, bounce=0.12)


@model
def lib_coral_rock_uw1():                                        # RE-MADE: original.coral_rock: a rock you can hardly see for coral: fire coral, brain coral, plates, violet tubes, a small fan
    rnd = random.Random(SEEDU + 18); B = Builder(); rock, mi = mats(B, "uw1_crock", hx("#8C8478"), hx("#6A645C"), hx("#ACA290"), 14); br = B.mat(material("uw1_crock2", tex_coral("uw1_crock2", hx("#E0A048"), hx("#F4C878"), hx("#6A3A18"), 5, cell=9, groove=1)))
    V0 = boulder(B, [((0, 0, 0.2), (5.8, 5.0, 2.6)), ((3.2, -1.8, -0.2), (3.4, 3.0, 2.0)), ((-3.8, 1.4, -0.2), (3.0, 2.8, 2.0)), ((0.8, 2.4, 0.8), (2.8, 2.4, 1.9))], 0.50, 420, rock, 14, lambda c, n: mix(WHITE, hx("#C98F86"), max(0, n.z) * 0.45), 0.24, uvs=0.07)
    B.blob((-3.6, -2.8, -0.2), (2.9, 2.7, 2.4), 2, 1.0, WHITE, br, rnd, amp=0.12, uvs=0.3); B.blob((0.4, -4.4, -0.3), (1.6, 1.5, 1.3), 1, 1.0, WHITE, br, rnd, amp=0.12, uvs=0.3)
    for k in range(5): a = k / 5 * tau + 0.4; grow(B, Vector((1.0, 1.4, 0.9)) + pol(a, 0.8, 0), pol(a, 0.62, 1.0), 3.4, 0.62, 1, rnd, (hx("#E4543C"), hx("#FFD9AE")), mi, 5)
    for (x, y, z, r, l) in ((4.7, -2.4, 2.3, 2.7, 0.1), (5.2, -0.4, 3.5, 2.1, -0.08), (-5.6, 1.4, 2.2, 1.9, 0.1)): plate(B, (x, y, z), r, hx("#A8875A"), hx("#E8D8B0"), mi, rnd, l, 9)
    for (x, y, h) in ((-3.0, 1.8, 4.6), (-1.8, 2.9, 3.6), (-3.9, 3.0, 3.0), (2.6, -3.6, 2.4)): m = set(B.bm.verts); lathe(B, [(0.55, 0), (0.6, h * 0.6), (0.85, h), (0.5, h * 0.94), (0.001, h * 0.8)], 6, lambda i, k: hx("#9A6CD8") if k < 2 else hx("#E2CCFF") if k == 2 else hx("#3A2456"), mi); moved(B, m, lambda p: Vector((x + p.x + p.z * 0.12 * (1 if x > 0 else -1), y + p.y, 0.7 + p.z)))
    B.finish("lib_coral_rock_uw1", ao=0.32, top=0.3, bounce=0.08); fit("lib_coral_rock_uw1", (-7.5, 0, -6.7), (7.1, 9.1, 6.1))


@model
def lib_barnacle_rock_uw1():                                     # RE-MADE: original3.barnacle_rock: a cracked sea boulder, barnacles in clumps, weed over its shoulders, a starfish
    rnd = random.Random(SEEDU + 19); B = Builder(); rock, mi = mats(B, "uw1_barn", hx("#8E938C"), hx("#6A7070"), hx("#B2B2A4"), 27); lc = leaf_col("#2F5A2E", "#6A9A3C", "#C6CE60")
    V = boulder(B, [((-1, 0, 1.6), (6.6, 5.4, 4.6)), ((5, -1.5, 0.6), (4.4, 4.2, 3.0)), ((-6, 2, 0.4), (3.4, 3.4, 2.6))], 0.6, 420, rock, 27, lambda c, n: mix(WHITE, hx("#7FA468"), max(0, n.z) * 0.5), 0.26, uvs=0.05)
    for (x, y, k) in ((-3.6, -3.4, 6), (4.8, -4.0, 5), (1.0, -3.6, 4), (6.4, 0.6, 3)):
        near = sorted(V, key=lambda v: (v.x - x) ** 2 + (v.y - y) ** 2 + (v.z - 3.4) ** 2)[:7]; barnacles(B, near, k, mi, rnd, -9, (0.32, 0.62))
    top = sorted(V, key=lambda v: -v.z)[:40]
    for k in range(9): p = rnd.choice(top); a = math.atan2(p.y, p.x) + rnd.uniform(-0.5, 0.5); o = pol(a, 1, 0); blade(B, [p - Vector((0, 0, 0.2)), p + o * 1.2 + Vector((0, 0, 0.5)), p + o * 2.6 + Vector((0, 0, -0.4)), p + o * 3.5 + Vector((0, 0, -1.9))], [0.35, 0.62, 0.5, 0.06], lambda i: Vector((-math.sin(a), math.cos(a), 0)), lc, mi)
    c = sorted(V, key=lambda v: (v.x + 0.5) ** 2 + (v.y + 5) ** 2 + (v.z - 3.6) ** 2)[0]; n = Vector((0, -1, 0.7)).normalized(); u = n.cross(Vector((0, 0, 1))).normalized(); w = n.cross(u); P = [B.bm.verts.new(c + n * 0.12 + (u * math.cos(k / 10 * tau) + w * math.sin(k / 10 * tau)) * (1.7 if k % 2 == 0 else 0.62)) for k in range(10)]; t = B.bm.verts.new(c + n * 0.7)
    for k in range(10): f = B.bm.faces.new([P[k], P[(k + 1) % 10], t]); f.material_index = mi; B.facecol[f] = hx("#F0782E") if k % 2 else hx("#FFA860")
    B.bm.normal_update(); B.finish("lib_barnacle_rock_uw1", ao=0.3, top=0.34, bounce=0.05); fit("lib_barnacle_rock_uw1", (-9.2, 0, -6.7), (9.0, 6.6, 7.7))


@model
def lib_basalt_columns_uw1():                                    # a sheaf of six-sided columns, broken at different heights
    rnd = random.Random(SEEDU + 20); B = Builder(); rock = B.mat(material("uw1_basalt", tex_rock("uw1_basalt", hx("#565A60"), hx("#3C4046"), hx("#787C80"), 41))); W = 2.15; H = {(0, 0): 13.4, (1, 0): 11.0, (0, 1): 9.6, (-1, 1): 12.0, (-1, 0): 8.2, (0, -1): 6.4, (1, -1): 7.6, (0, 2): 5.0, (1, 1): 4.6, (-1, 2): 6.8, (-1, -1): 2.4, (1, -2): 2.8}
    for (i, j), h in H.items():
        c = (i * W * 0.87, (j + i * 0.5) * W, 0); r = W * 0.585; n0 = set(B.bm.verts); tx, ty = rnd.uniform(-0.10, 0.10), rnd.uniform(-0.10, 0.10); br = rnd.uniform(-0.22, 0.22)
        prof = [(r * 1.02, -0.2)] + [(r * rnd.uniform(0.97, 1.03), h * t) for t in (0.3, 0.6)] + [(r, h - 0.35), (r * 0.82, h), (0.001, h + 0.12)]; lathe(B, prof, 6, lambda a, k: hx("#FFFFFF") if k > 2 else [WHITE, hx("#D8DCE0"), hx("#C2C6CC")][a % 3], rock, uvu=1.0, uvv=0.08, smooth=False)
        moved(B, n0, lambda p: Vector((c[0] + p.x + p.z * tx * 0.6, c[1] + p.y + p.z * ty * 0.6, p.z + (p.x * br if p.z > h * 0.7 else 0))))
    for k in range(8): a = rnd.uniform(0, tau); r = rnd.uniform(0.6, 1.4); B.blob((math.cos(a) * 4, math.sin(a) * 5.5, 0), (r, r, r * 0.8), 1, 1.0, WHITE, rock, rnd, amp=0.5, uvs=0.3, smooth=False)
    B.finish("lib_basalt_columns_uw1", ao=0.45, top=0.4); fit("lib_basalt_columns_uw1", (-5.3, -0.2, -7.2), (4.1, 13.2, 8.5))


# ---- part two: rocks, wrecks, old Orre, the deep ------------------------------------------------------------------------------
REEF = (hx("#A8927A"), hx("#7E6C5C"), hx("#C8B497"))
def crust(B, V, n, mi, rnd, zmin, cols=("#D9603F", "#E88AB4", "#D9A03A", "#8A6FB8"), r=(0.8, 2.2)):
    """living colour on a rock: small cushions, tubes and fans of coral sat on its own points"""
    cand = [v for v in V if v.z > zmin]
    for _ in range(n):
        p = rnd.choice(cand); s = rnd.uniform(*r); c = hx(rnd.choice(cols)); up = (Vector((p.x, p.y, 0)).normalized() * 0.5 + Vector((0, 0, 0.8))).normalized(); kind = rnd.random()
        if kind < 0.45: B.blob(tuple(p - Vector((0, 0, s * 0.35))), (s, s, s * 0.75), 1, 1.0, c, mi, rnd, amp=0.2)
        elif kind < 0.8:
            for k in range(3): a = rnd.uniform(0, tau); stem(B, [p, p + up * s * 1.6 + pol(a, s * 0.5, 0), p + up * s * 3.0 + pol(a, s * 1.1, 0)], s * 0.34, s * 0.2, 4, lambda t: mix(c, hx("#FFE8CC"), t * t), mi)
        else: plate(B, tuple(p + up * s * 0.6), s * 1.7, c, mix(c, WHITE, 0.6), mi, rnd, 0.1, 8)


def weeds(B, pts, h, mi, rnd, lc):
    for p in pts:
        for k in range(3):
            a = rnd.uniform(0, tau); hh = h * rnd.uniform(0.6, 1.1); q = Vector(p) + pol(a, 0.6, 0)
            blade(B, [q, q + pol(a, hh * 0.12, hh * 0.4), q + pol(a + 0.5, hh * 0.3, hh * 0.8), q + pol(a + 0.9, hh * 0.5, hh)], [0.35, 0.6, 0.45, 0.05], lambda i: Vector((-math.sin(a), math.cos(a), 0)), lc, mi)


@model
def lib_reef_arch_uw1():                                          # a rock bridge to swim under (the gap ~54 wide, 46 high), coral on its back
    rnd = random.Random(SEEDU + 31); B = Builder(); rock, mi = mats(B, "uw1_arch", *REEF, 33); bl = []
    for i in range(11):
        t = i / 10; a = math.pi * t; r = 15 + 7 * abs(math.cos(a)) + 2 * math.sin(i * 2.1); bl.append(((-math.cos(a) * 42, 3 * math.sin(i * 1.3), math.sin(a) * 58 - 4), (r, r * 0.95, r * 0.9)))
    bl += [((-50, -6, 2), (22, 20, 14)), ((52, 4, 1), (20, 18, 12)), ((-34, 14, -2), (12, 12, 9))]
    V = boulder(B, bl, 2.6, 2600, rock, 33, lambda c, n: mix(WHITE, hx("#C98F86"), max(0, n.z) * 0.55), 1.0, uvs=0.018); crust(B, V, 26, mi, rnd, 34, r=(1.6, 3.6)); crust(B, V, 10, mi, rnd, 6, r=(1.2, 2.6))
    weeds(B, [(-20, -4, 66), (4, 2, 72), (24, -2, 66), (-52, -12, 14)], 13, mi, rnd, leaf_col("#3E6B3A", "#6FA64C", "#C6D870")); B.finish("lib_reef_arch_uw1", ao=0.3, top=0.36)


@model
def lib_reef_head_uw1():                                          # a tall coral head: overhanging shelves, every kind of coral, a dark hole for eels
    rnd = random.Random(SEEDU + 32); B = Builder(); rock, mi = mats(B, "uw1_head", *REEF, 38); br = B.mat(material("uw1_head2", tex_coral("uw1_head2", hx("#C79A4E"), hx("#E3C172"), hx("#5E3E22"), 3, cell=8, groove=1)))
    def cut(cb): bmesh.ops.create_icosphere(cb, subdivisions=2, radius=6.5, matrix=Matrix.Translation((4, -19, 13)))
    V = boulder(B, [((0, 0, 4), (21, 19, 13)), ((-3, 2, 18), (17, 16, 9)), ((3, -1, 29), (22, 19, 6.5)), ((14, 9, 2), (13, 12, 9)), ((-17, -6, 1), (11, 10, 8))], 1.6, 1500, rock, 38, lambda c, n: mix(WHITE, hx("#C98F86"), max(0, n.z) * 0.5), 0.7, cut, uvs=0.026)
    for (x, y, z, r) in ((-9, -3, 33, 6.5), (13, 2, 32, 4.6), (-18, -10, 6, 4.4)): B.blob((x, y, z), (r, r, r * 0.8), 2, 1.0, WHITE, br, rnd, amp=0.14, uvs=0.5)
    for (x, y, z, r) in ((4, -14, 31, 9), (16, -10, 26, 7), (-14, -14, 22, 6.5)): plate(B, (x, y, z), r, hx("#A07E54"), hx("#E6D4AC"), mi, rnd, 0.08, 14)
    for k in range(4): a = k * 1.6; grow(B, Vector((3, 6, 33)) + pol(a, 2.4, 0), pol(a, 0.7, 1.0), 6.5, 1.1, 2, rnd, (hx("#D9603F"), hx("#FFE2B8")), mi, 5)
    crust(B, V, 20, mi, rnd, 8, r=(1.0, 2.4)); B.finish("lib_reef_head_uw1", ao=0.36, top=0.34)


@model
def lib_vent_chimney_uw1():                                       # three smoking stacks of black and rust mineral on a hot mound, lips crusted yellow (mouths at 47, 33, 21)
    rnd = random.Random(SEEDU + 33); B = Builder(); rock, mi = mats(B, "uw1_vent", hx("#4E4640"), hx("#2E2A2A"), hx("#8A5A3C"), 44); boulder(B, [((0, 0, -1), (19, 17, 8)), ((11, 6, -1), (10, 9, 6)), ((-12, -5, -1), (10, 9, 6))], 1.4, 700, rock, 44, lambda c, n: mix(WHITE, hx("#C08050"), max(0, 0.6 - c.z / 12) * 0.5), 0.6, uvs=0.03)
    for k, (x, y, h, w) in enumerate(((0, 1, 47, 6.2), (9.5, -3, 33, 4.8), (-8.5, -4, 21, 4.4))):
        n0 = set(B.bm.verts); prof = []; m = 11
        for i in range(m + 1): t = i / m; prof.append((w * (1.15 - 0.62 * t + 0.13 * math.sin(i * 2.4 + k) + (0.12 if i % 3 == 0 else 0)), t * h))
        prof += [(w * 0.40, h + 0.8), (w * 0.28, h - 1.5), (0.001, h - 5)]; lathe(B, prof, 11, lambda i, j: hx("#E8C860") if j in (m - 1, m) else hx("#2A1A14") if j > m else mix(WHITE, hx("#C88A5A"), 0.5 * (i * 7 % 3) / 2), rock, uvu=2.0, uvv=0.03)
        moved(B, n0, lambda p: Vector((x + p.x * (1 + 0.28 * noise.noise(p * 0.16 + Vector((k * 5, 0, 0)))) + math.sin(p.z * 0.13 + k) * 1.5, y + p.y * (1 + 0.28 * noise.noise(p * 0.16 + Vector((0, k * 5, 3)))) + math.cos(p.z * 0.11 + k) * 1.2, p.z)))
        for j in range(3): t = 0.3 + 0.2 * j; a = j * 2.3 + k; n0 = set(B.bm.verts); B.blob((x + math.cos(a) * w * 0.8, y + math.sin(a) * w * 0.8, t * h), (2.0, 2.0, 1.2), 1, 1.0, hx("#8A5A3A"), rock, rnd, amp=0.4)
    for k in range(15):                                          # tube worms: white pipes, red plumes
        a = rnd.uniform(-2.6, 0.4); r = rnd.uniform(14, 19); p = pol(a, r, 0.5); h = rnd.uniform(4, 8.5); q = p + Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), h)); stem(B, [p, (p + q) / 2 + pol(a, 0.5, 0), q], 0.5, 0.55, 4, hx("#E8E2D2"), mi, tip=False); B.blob(tuple(q), (0.95, 0.95, 1.5), 1, 1.0, hx("#D03A30"), mi, rnd, amp=0.2, flat_bottom=False)
    B.finish("lib_vent_chimney_uw1", ao=0.3, top=0.28)


def jar(B, mi, mi2, h, w, pose, c="#E09468", broken=False, band="#A8583C"):
    n0 = set(B.bm.verts); C, D = hx(c), hx(band)
    prof = [(0.001, 0), (w * 0.22, 0.1), (w * 0.4, h * 0.10), (w * 0.86, h * 0.38), (w, h * 0.56), (w * 0.88, h * 0.70)] + ([(w * 0.80, h * 0.70), (w * 0.8, h * 0.5), (0.001, h * 0.4)] if broken else [(w * 0.40, h * 0.80), (w * 0.33, h * 0.93), (w * 0.47, h), (w * 0.36, h * 0.99), (w * 0.28, h * 0.90), (0.001, h * 0.88)])
    lathe(B, prof, 14, lambda i, k: hx("#3A241C") if k >= (6 if broken else 9) else (D if k == 4 else mix(C, WHITE, 0.25)), mi, uvu=2, uvv=0.04)
    if not broken:
        for s in (-1, 1): stem(B, [Vector((s * w * 0.36, 0, h * 0.92)), Vector((s * w * 0.95, 0, h * 0.93)), Vector((s * w * 1.05, 0, h * 0.78)), Vector((s * w * 0.8, 0, h * 0.66))], w * 0.11, w * 0.10, 5, C, mi2, tip=False)
    M = Matrix.Translation(pose[0]) @ Matrix.Rotation(pose[3] if len(pose) > 3 else 0, 4, "Z") @ Matrix.Rotation(pose[1], 4, "Y") @ Matrix.Rotation(pose[2], 4, "X"); moved(B, n0, lambda p: M @ p)


@model
def lib_amphorae_uw1():                                           # old Orre's jars: two standing, three lying half in the sand, a broken one, potsherds
    rnd = random.Random(SEEDU + 34); B = Builder(); clay, mi = mats(B, "uw1_jar", hx("#F4ECE0"), hx("#DCCAB6"), hx("#FFFFFF"), 12); mi2 = clay
    jar(B, clay, clay, 17, 4.6, ((-2, 3, -1.5), 0.10, -0.12)); jar(B, clay, clay, 14, 4.2, ((6.5, 5, -1), -0.16, 0.1, 0.8), "#D08458"); jar(B, clay, clay, 16, 4.4, ((-13, -3, 2.0), 1.45, 0.0, 0.5), "#E6A474"); jar(B, clay, clay, 13, 4.0, ((4, -8, 1.8), 1.52, 0.0, -0.5)); jar(B, clay, clay, 14, 4.8, ((14, -3, -0.6), 0.32, 0.25), "#D08458", True)
    for k in range(9): a = rnd.uniform(0, tau); r = rnd.uniform(8, 17); p = pol(a, r, 0.3); s = rnd.uniform(0.9, 2.0); q = [p + pol(rnd.uniform(0, 1) + j * tau / 5, s * rnd.uniform(0.6, 1.1), 0.25 * math.sin(j)) for j in range(5)]; B.quad(q, hx(rnd.choice(("#C67A4E", "#D08458"))), clay)
    drift(B, -9, -3, 9, 6, 1.6, 2, mi, hx("#CDBE98"), 14); drift(B, 6, -8, 8, 5, 1.4, 5, mi, hx("#CDBE98"), 14); weeds(B, [(-6, 7, 0), (12, 8, 0)], 9, mi, rnd, leaf_col("#2F5A34", "#4E8E48", "#A6C65E")); B.finish("lib_amphorae_uw1", ao=0.36, top=0.3)


def link(B, p, d, up, s, mi, col):
    d = d.normalized(); u = (up - d * up.dot(d)).normalized(); pts = [p + d * math.cos(a) * s * 1.5 + u * math.sin(a) * s for a in [k / 8 * tau for k in range(9)]]; stem(B, pts, s * 0.32, s * 0.32, 4, col, mi, tip=False)


def anchor_body(B, mi, H, W, rnd, rust=("#D6A078", "#B88868", "#F0C498"), stock=True):
    c = lambda t: mix(hx(rust[0]), hx(rust[2] if t > 0.6 else rust[1]), 0.5); r = H * 0.028
    stem(B, [Vector((0, 0, H * t)) for t in (0.06, 0.35, 0.65, 0.93)], r * 1.7, r * 1.1, 8, c, mi, tip=False); 
    ring = [Vector((math.cos(a) * H * 0.055, 0, H * 0.955 + math.sin(a) * H * 0.045)) for a in [k / 12 * tau for k in range(13)]]; stem(B, ring, r * 0.55, r * 0.55, 5, hx(rust[2]), mi, tip=False)
    if stock: stem(B, [Vector((0, -W * 0.72, H * 0.84)), Vector((0, 0, H * 0.85)), Vector((0, W * 0.72, H * 0.84))], r * 0.95, r * 0.95, 6, c, mi); [B.blob((0, s * W * 0.74, H * 0.835), (r * 1.7,) * 3, 1, 1.0, hx(rust[0]), mi, rnd, amp=0.1, flat_bottom=False) for s in (-1, 1)]
    for s in (-1, 1):
        A = [Vector((s * W * math.sin(a), 0, H * 0.40 - H * 0.36 * math.cos(a))) for a in [k / 6 * 1.32 for k in range(7)]]; stem(B, A, r * 1.7, r * 0.9, 7, c, mi); e = A[-1]; d = (A[-1] - A[-2]).normalized(); sd = Vector((0, 1, 0)); inn = Vector((-s, 0, 0.25)).normalized()
        P = [e + d * H * 0.09, e + sd * H * 0.085 - d * H * 0.02 , e - d * H * 0.12 , e - sd * H * 0.085 - d * H * 0.02]; top = [p + inn * r * 1.5 for p in P]; bot = [p + inn * r * 0.2 for p in P]
        B.quad(top, hx(rust[2]), mi); B.quad(bot[::-1], hx(rust[1]), mi); [B.quad([bot[k], bot[(k + 1) % 4], top[(k + 1) % 4], top[k]], hx(rust[0]), mi) for k in range(4)]


@model
def lib_anchor_chain_uw1():                                       # a great ship's anchor leaning in the sand, its chain running off along the bed
    rnd = random.Random(SEEDU + 35); B = Builder(); rock, mi = mats(B, "uw1_anch", hx("#B07C58"), hx("#86583E"), hx("#CC9E74"), 19); n0 = set(B.bm.verts); anchor_body(B, rock, 58, 21, rnd); M = Matrix.Translation((0, 0, -5)) @ Matrix.Rotation(0.42, 4, "X") @ Matrix.Rotation(0.16, 4, "Y"); moved(B, n0, lambda p: M @ p); V = [v.co.copy() for v in B.bm.verts]; barnacles(B, V, 24, mi, rnd, 4, (0.5, 1.1))
    top = M @ Vector((0, 0, 58)); path = [top + Vector((0, 0, -1)), top + Vector((5, -2, -14)), top + Vector((9, -4, -30)), Vector((top.x + 14, top.y - 6, 2.0)), Vector((top.x + 26, top.y + 1, 1.2)), Vector((top.x + 40, top.y - 9, 1.2)), Vector((top.x + 55, top.y - 4, 0.4))]; acc = []
    for a, b in zip(path, path[1:]): n = max(1, int((b - a).length / 4.6)); acc += [(a.lerp(b, k / n), b - a) for k in range(n)]
    for i, (p, d) in enumerate(acc): link(B, p, d, Vector((0.2, 1, 0.1)) if i % 2 else Vector((0.1, 0.1, 1)) if abs(d.normalized().z) < 0.8 else Vector((1, 0, 0)), 1.9, rock, hx("#F0C8A0") if i % 3 else hx("#D09878"))
    drift(B, 2, 2, 22, 15, 4.0, 3, mi, hx("#CDBE98"), 18); weeds(B, [(-8, 6, 1), (9, 8, 1), (3, -8, 2)], 12, mi, rnd, leaf_col("#2F5A34", "#4E8E48", "#A6C65E")); B.finish("lib_anchor_chain_uw1", ao=0.3, top=0.3)


@model
def lib_mast_broken_uw1():                                        # a snapped mast leaning on its yard: the crow's nest, torn sail, ropes and a hanging block
    rnd = random.Random(SEEDU + 36); B = Builder(); wd, mi = mats(B, "uw1_mast", None, None, None, 0, wood("uw1_mast", 5)); a, b = Vector((-52, 6, -4)), Vector((40, -4, 62)); ax = (b - a).normalized(); log(B, a, b, 3.6, wd, rnd, 10); P = lambda t: a.lerp(b, t)
    for t in (0.25, 0.5, 0.74): n0 = set(B.bm.verts); lathe(B, [(3.9, -1.2), (4.5, -1.0), (4.5, 1.0), (3.9, 1.2)], 12, hx("#5E5148"), mi); q = Vector((0, 0, 1)).rotation_difference(ax); p = P(t); moved(B, n0, lambda v: p + q @ v)
    for k in range(5): d = ax + Vector((rnd.uniform(-0.4, 0.4), rnd.uniform(-0.4, 0.4), rnd.uniform(-0.3, 0.3))); stem(B, [b - ax * 2, b + d * rnd.uniform(4, 9)], 1.3, 0.2, 4, hx("#B79A72"), mi)
    c = P(0.80); q = Vector((0, 0, 1)).rotation_difference(ax); n0 = set(B.bm.verts); lathe(B, [(3.7, 0), (10.5, 0.4), (11, 1.6), (3.7, 2.0)], 16, WHITE, wd, uvu=6, uvv=0.06)
    for k in range(16):
        if k in (3, 4, 9): continue
        an = k / 16 * tau; stem(B, [pol(an, 10.2, 1), pol(an, 11.4, 9)], 0.7, 0.6, 4, hx("#86705A"), mi, tip=False)
    for k in range(16):
        if k in (3, 9): continue
        an, an2 = k / 16 * tau, (k + 1) / 16 * tau; stem(B, [pol(an, 11.5, 9), pol(an2, 11.5, 9)], 0.75, 0.75, 4, hx("#9C8466"), mi, tip=False)
    moved(B, n0, lambda v: c + q @ v)
    y = P(0.55); ya, yb = y + Vector((6, -40, -20)), y + Vector((-8, 38, 14)); log(B, ya, yb, 2.0, wd, rnd, 8); N, H = 12, 7; rows = []
    for j in range(H + 1):                                       # the sail hangs off the yard in rags
        row = []
        for i in range(N + 1):
            u, v = 0.08 + 0.80 * i / N, j / H; p = ya.lerp(yb, u); L = 34 * (0.6 + 0.4 * noise.noise(Vector((i * 0.8, 3, 0)))) * (1 if i not in (4, 9) else 0.35); row.append(B.bm.verts.new(p + Vector((5 * math.sin(v * 2.4 + i * 0.5) * v - 2, 2 * math.sin(v * 5 + i), -1.6 - L * v * min(1.0, max(0.2, (p.z - 3) / 34))))))
        rows.append(row)
    for j in range(H):
        for i in range(N):
            if rnd.random() < 0.10 + 0.05 * j: continue
            f = B.bm.faces.new([rows[j][i], rows[j][i + 1], rows[j + 1][i + 1], rows[j + 1][i]]); f.smooth = True; f.material_index = mi; B.facecol[f] = mix(hx("#C9BE9E"), hx("#7E8A6E"), min(1, j / H + 0.15 * (i % 3)))
            for l in f.loops: l[B.uv].uv = (0.5, 0.5)
    for (s, e, sg) in ((P(0.95), ya, 5), (P(0.95), yb, 6), (P(0.78), Vector((26, 26, 0)), 9), (P(0.78), Vector((8, -30, 0)), 8)): stem(B, [s.lerp(e, t) - Vector((0, 0, sg * math.sin(math.pi * t))) for t in [k / 6 for k in range(7)]], 0.4, 0.4, 4, hx("#8E7F5C"), mi, tip=False)
    drift(B, -48, 6, 16, 12, 4, 3, mi, hx("#CDBE98"), 16); B.finish("lib_mast_broken_uw1", ao=0.28, top=0.28)


@model
def lib_orre_guardian_uw1():                                      # old Orre's drowned guardian: a seated stone figure with a sun disc, one arm lost, tilted in the sand (~70 u)
    rnd = random.Random(SEEDU + 37); B = Builder(); st = B.mat(material("uw1_guard", tex_rock("uw1_guard", hx("#CDB488"), hx("#A98F68"), hx("#E4D2A8"), 52))); bk = B.mat(material("uw1_guard2", tex_blocks("uw1_guard2", hx("#C9AE80"), hx("#5E4E38"), hx("#DCC69A"), 4))); mi = B.mat(material("uw1_guard_vc")); n0 = set(B.bm.verts)
    moss = lambda c, n: mix(WHITE, hx("#8FAA74"), max(0, n.z) * 0.55)
    bx(B, (0, 2, 5), (46, 44, 12), WHITE, bk, bevel=1.6, segs=2, uvmode="top", uvs=0.9); bx(B, (0, 12, 26), (34, 16, 34), WHITE, bk, bevel=1.4, segs=2, uvs=0.8)
    def lathe2(prof, sx, sy, c, col=WHITE, seg=16): m = set(B.bm.verts); lathe(B, prof, seg, col, st, uvu=2, uvv=0.03); moved(B, m, lambda p: Vector((c[0] + p.x * sx, c[1] + p.y * sy, c[2] + p.z)))
    lathe2([(0.001, 0), (13, 0), (13.5, 5), (11.5, 14), (12.5, 24), (15, 31), (13, 35), (5, 37.5), (0.001, 38)], 1.0, 0.66, (0, 5, 14))
    for s in (-1, 1):
        lathe2([(0.001, 0), (4.8, 0), (4.4, 10), (5.4, 18), (4.8, 20.5), (0.001, 21)], 1.0, 1.1, (s * 7.2, -15, 9)); stem(B, [Vector((s * 6.5, 6, 21)), Vector((s * 7, -6, 24.5)), Vector((s * 7.2, -15, 24.5))], 7.0, 5.8, 12, WHITE, st); bx(B, (s * 7.2, -20, 12.4), (8.4, 11, 3.6), WHITE, st, bevel=1.3, segs=2, uvs=0.6)
    stem(B, [Vector((14.6, 4, 45)), Vector((17.5, 1, 36)), Vector((14.5, -8, 30.5)), Vector((8.5, -15, 31))], 4.6, 3.3, 10, WHITE, st); B.blob((8, -16.5, 30.2), (3.6, 4.4, 2.6), 2, 1.0, WHITE, st, rnd, amp=0.1)      # the arm that is left, its hand on the knee
    stem(B, [Vector((-14, 4, 45.5)), Vector((-17, 2.5, 41))], 4.6, 4.2, 9, hx("#E8DCC0"), st, bump=0.35)
    lathe2([(0.001, -3), (5.4, -2), (6.0, 2), (7.6, 6), (8.2, 12), (7.4, 17), (4.6, 20.5), (0.001, 21.5)], 1.0, 0.92, (0, 2.6, 52), seg=18)                       # the head: brow, nose, closed eyes, a braided band
    stem(B, [Vector((-5.6, -3.9, 65.2)), Vector((0, -5.9, 64.4)), Vector((5.6, -3.9, 65.2))], 1.0, 1.0, 6, WHITE, st); stem(B, [Vector((0, -5.4, 64.0)), Vector((0, -7.2, 59.4))], 0.9, 1.5, 6, WHITE, st)
    for s in (-1, 1): stem(B, [Vector((s * 1.8, -5.7, 62.2)), Vector((s * 3.3, -5.9, 61.7)), Vector((s * 4.9, -4.8, 62.3))], 0.62, 0.62, 5, hx("#D6C29A"), st); stem(B, [Vector((s * 8, 2.4, 68)), Vector((s * 9.4, 3.2, 58)), Vector((s * 9.4, 0, 49))], 2.0, 1.4, 7, hx("#E2CFA6"), st)
    stem(B, [Vector((-2.2, -5.4, 56.2)), Vector((0, -6.0, 55.9)), Vector((2.2, -5.4, 56.2))], 0.6, 0.6, 5, hx("#D6C29A"), st)
    m = set(B.bm.verts); lathe(B, [(12.5, -1.4), (14, -1.4), (14, 1.4), (12.5, 1.4), (8.4, 0.9), (0.001, 0.9)], 28, lambda i, k: hx("#E8C878") if k < 3 else (hx("#D2B070") if i % 4 < 2 else hx("#F0E0B0")), st, uvu=3, uvv=0.04, skip=lambda i, k: 3 <= i <= 6); moved(B, m, lambda p: Vector((p.x, 9.5 - p.z, 68 + p.y)))    # the sun disc behind the head, a bite gone
    R = Matrix.Translation((0, 0, -7)) @ Matrix.Rotation(0.13, 4, "Y") @ Matrix.Rotation(-0.10, 4, "X"); moved(B, n0, lambda p: R @ p)
    V = [v.co.copy() for v in B.bm.verts]; crust(B, V, 14, mi, rnd, 14, ("#D9603F", "#E88AB4", "#D9A03A"), (0.8, 1.8)); barnacles(B, V, 20, mi, rnd, 4, (0.5, 1.0)); drift(B, -4, -6, 40, 34, 7, 8, mi, hx("#CDBE98"), 22); weeds(B, [(-24, -12, 3), (22, -16, 3), (16, 18, 3)], 14, mi, rnd, leaf_col("#2F5A34", "#4E8E48", "#A6C65E")); B.finish("lib_orre_guardian_uw1", ao=0.3, top=0.3)


@model
def lib_orre_gate_uw1():                                          # a drowned gateway of old Orre: two carved piers, half its arch, steps, fallen stones (the way through ~34 wide)
    rnd = random.Random(SEEDU + 38); B = Builder(); bk = B.mat(material("uw1_gate", tex_blocks("uw1_gate", hx("#C9AE80"), hx("#5E4E38"), hx("#DCC69A"), 9))); st = B.mat(material("uw1_gate2", tex_rock("uw1_gate2", hx("#CDB488"), hx("#A98F68"), hx("#E4D2A8"), 57))); mi = B.mat(material("uw1_gate_vc"))
    for s, h in ((-1, 58), (1, 44)):
        for k in range(int(h / 9.6)): z = 4 + k * 9.6 + 4.8; bx(B, (s * 26 + rnd.uniform(-0.6, 0.6), rnd.uniform(-0.6, 0.6), z), (17 + (3 if k == 0 else 0), 17 + (3 if k == 0 else 0), 9.4), mix(WHITE, hx("#A8B88C"), 0.35 * rnd.random()), bk, bevel=0.9, segs=1, rot=rnd.uniform(-0.03, 0.03), uvs=0.55)
        bx(B, (s * 26, 0, 4 + int(h / 9.6) * 9.6 + 1.8), (21, 21, 3.6), WHITE, st, bevel=1.0, segs=2, uvs=0.5)
        for k in range(2): m = set(B.bm.verts); lathe(B, [(5.2, -0.8), (6, -0.8), (6, 0.8), (3.4, 0.9), (2.6, 0.2), (0.001, 0.3)], 16, lambda i, j: hx("#EAD9AE") if j < 3 else hx("#B89C6C"), mi); moved(B, m, lambda p: Vector((s * 26 + p.x, -8.9 - p.z, 19 + k * 17 + p.y)))
    cz = 4 + 6 * 9.6 + 3.6
    for k in range(6):                                            # the arch that still stands on the left pier: wedge stones reaching out
        a0, a1 = math.pi - k * 0.27, math.pi - (k + 1) * 0.27; r0, r1 = 21, 32; c = Vector((-26 + 21 + 5.5 - 5.5, 0, cz - 2)); q = []
        for y in (-8, 8): q.append([c + Vector((math.cos(a) * r, y, math.sin(a) * r * 0.9)) for a, r in ((a0, r0), (a1, r0), (a1, r1), (a0, r1))])
        F, K = q; col = mix(WHITE, hx("#A8B88C"), 0.3 * rnd.random()); [B.quad(v, col, st, uvs=((0, 0), (0.4, 0), (0.4, 0.4), (0, 0.4))) for v in (F[::-1], K, [F[0], F[1], K[1], K[0]], [F[1], F[2], K[2], K[1]], [F[2], F[3], K[3], K[2]], [F[3], F[0], K[0], K[3]])]
    for k, (w, d, z) in enumerate(((60, 40, 1.4), (52, 30, 4.0))): bx(B, (0, -2, z), (w + 22, d, 3), WHITE, bk, bevel=0.8, segs=1, uvmode="top", uvs=0.9)
    for (x, y, r, s) in ((12, -24, 0.5, 11), (25, -29, 1.2, 9), (-4, -31, 0.2, 8), (38, -18, 0.9, 10), (30, 20, 0.4, 9)): m = set(B.bm.verts); bx(B, (0, 0, 0), (s, s * 0.8, s * 0.7), WHITE, bk, bevel=0.9, segs=1, rot=r, uvs=0.55); M = Matrix.Translation((x, y, s * 0.24)) @ Matrix.Rotation(rnd.uniform(-0.4, 0.4), 4, "X") @ Matrix.Rotation(rnd.uniform(-0.3, 0.3), 4, "Y"); moved(B, m, lambda p: M @ p)
    V = [v.co.copy() for v in B.bm.verts]; crust(B, V, 14, mi, rnd, 20, ("#D9603F", "#E88AB4", "#D9A03A"), (0.9, 2.0)); barnacles(B, V, 14, mi, rnd, 6, (0.5, 1.0)); weeds(B, [(-36, -10, 2), (-26, 0, 64), (28, 2, 46), (36, 10, 2)], 13, mi, rnd, leaf_col("#2F5A34", "#4E8E48", "#A6C65E")); drift(B, -30, -8, 18, 14, 3, 2, mi, hx("#CDBE98"), 16); B.finish("lib_orre_gate_uw1", ao=0.28, top=0.3)


@model
def lib_sea_chest_uw1():                                          # an iron-bound chest, lid thrown back, coins and a crown spilling out
    rnd = random.Random(SEEDU + 39); B = Builder(); wd, mi = mats(B, "uw1_chest", None, None, None, 0, wood("uw1_chest", 9, "#93704C", "#6A4C34", "#8E986C")); IR, GO = hx("#4A4E50"), hx("#E8BE4A"); n0 = set(B.bm.verts)
    for (c, s) in (((0, -5.6, 5), (20, 1.4, 9)), ((0, 5.6, 5), (20, 1.4, 9)), ((-9.4, 0, 5), (1.4, 10, 9)), ((9.4, 0, 5), (1.4, 10, 9)), ((0, 0, 1), (19, 11, 1.4))): bx(B, c, s, WHITE, wd, bevel=0.35, segs=1, uvs=0.35)
    def lid(p): v = Matrix.Rotation(-1.75, 4, "X") @ Vector((p.x, p.y - 6.2, p.z)); return Vector((v.x, v.y + 6.4, v.z + 9.8))
    m = set(B.bm.verts); A = [k / 8 * math.pi for k in range(9)]
    for r, inner in ((6.3, False), (5.4, True)):
        for a, b in zip(A, A[1:]): q = [Vector((x, -math.cos(t) * r, math.sin(t) * r * 0.62)) for x, t in ((-10, a), (10, a), (10, b), (-10, b))]; B.quad(q[::-1] if inner else q, hx("#8A6A4E") if inner else WHITE, wd, uvs=((0, a / 3), (0.9, a / 3), (0.9, b / 3), (0, b / 3)))
    for s in (-1, 1): f = [Vector((s * 10, -math.cos(t) * 6.3, math.sin(t) * 3.9)) for t in A]; B.quad(f if s < 0 else f[::-1], WHITE, wd)
    for x in (-6.5, 6.5): 
        for a, b in zip(A, A[1:]): B.quad([Vector((x + o, -math.cos(t) * 6.7, math.sin(t) * 4.2)) for o, t in ((-0.9, a), (0.9, a), (0.9, b), (-0.9, b))], IR, mi)
    moved(B, m, lid)
    for x in (-6.5, 6.5): bx(B, (x, -6.4, 5), (1.8, 0.7, 9.4), IR, mi, bevel=0.2)
    for s in (-1, 1):
        for y in (-5.7, 5.7): bx(B, (s * 9.6, y, 5), (1.8, 1.8, 9.6), IR, mi, bevel=0.3)
        stem(B, [Vector((s * 10.2, -2.4, 6.5)), Vector((s * 11.6, -1.4, 4.6)), Vector((s * 11.6, 1.4, 4.6)), Vector((s * 10.2, 2.4, 6.5))], 0.35, 0.35, 5, IR, mi, tip=False)
    m = set(B.bm.verts); lathe(B, [(1.8, -0.4), (1.8, 0.4), (0.001, 0.5)], 12, hx("#B8903E"), mi); moved(B, m, lambda p: Vector((p.x, -6.8 - p.z, 7.4 + p.y)))
    B.blob((0, 0, 5.2), (8.4, 4.6, 3.6), 2, 1.0, hx("#C89A34"), mi, rnd, amp=0.35)
    def coin(p, tilt): m = set(B.bm.verts); lathe(B, [(0.85, 0), (0.85, 0.22), (0.001, 0.22)], 7, GO, mi); M = Matrix.Translation(p) @ Matrix.Rotation(tilt[0], 4, "X") @ Matrix.Rotation(tilt[1], 4, "Y"); moved(B, m, lambda v: M @ v)
    for k in range(20): coin((rnd.uniform(-7, 7), rnd.uniform(-3.6, 3.6), rnd.uniform(7.0, 8.6)), (rnd.uniform(-0.8, 0.8), rnd.uniform(-0.8, 0.8)))
    M = Matrix.Rotation(0.10, 4, "Y") @ Matrix.Rotation(-0.06, 4, "X"); moved(B, n0, lambda p: M @ p + Vector((0, 0, -0.6)))
    for k in range(12): a = rnd.uniform(-2.6, -0.6); coin(tuple(pol(a, rnd.uniform(9, 14), 0.4)), (rnd.uniform(-0.4, 0.4), rnd.uniform(-0.4, 0.4)))
    ring = [pol(k / 10 * tau, 2.0, 0) + Vector((7, -10.5, 1.0)) for k in range(11)]; stem(B, ring, 0.45, 0.45, 5, GO, mi, tip=False); [stem(B, [p, p + Vector((0, 0, 1.8))], 0.4, 0.12, 4, GO, mi) for p in ring[:-1:2]]
    drift(B, -5, 5, 15, 9, 2.6, 4, mi, hx("#CDBE98"), 16); weeds(B, [(-11, 6, 0), (12, 5, 0)], 7, mi, rnd, leaf_col("#2F5A34", "#4E8E48", "#A6C65E")); B.finish("lib_sea_chest_uw1", ao=0.36, top=0.3)


@model
def lib_whale_bones_uw1():                                        # a great whale's bones on the bed, ~190 u long: the skull, the ribs to swim between, the long back
    rnd = random.Random(SEEDU + 40); B = Builder(); bn, mi = mats(B, "uw1_whale", hx("#DDD3BC"), hx("#B6AA8E"), hx("#EFE8D6"), 61); C2 = hx("#D8CCB0")
    spine = lambda t: Vector((-58 + 150 * t, 7 * math.sin(t * 2.6), 15 + 13 * math.sin(math.pi * min(1, t * 1.25)) - 13 * t * t))
    for i in range(21):
        t = i / 20; p = spine(t); s = 6.2 * (1 - 0.72 * t); B.blob(tuple(p - Vector((0, 0, s * 0.35))), (3.3 * (1 - 0.35 * t), s, s), 1, 1.0, WHITE, bn, rnd, amp=0.16, uvs=0.6, flat_bottom=False)
        if t < 0.9: stem(B, [p + Vector((0, 0, s * 0.5)), p + Vector((1.6, 0, s * 1.75))], s * 0.36, s * 0.16, 5, C2, bn); [stem(B, [p, p + Vector((1, q * s * 1.9, -s * 0.1))], s * 0.32, s * 0.14, 5, C2, bn) for q in (-1, 1)]
    for i in range(9):
        t = 0.06 + i * 0.052; p = spine(t); W = 27 * math.sin(math.pi * min(1, 0.32 + i * 0.075)); 
        for s in (-1, 1):
            if (i, s) in ((3, 1), (6, -1)): stem(B, [Vector((p.x + 8, s * 34, 0.6)), Vector((p.x + 14, s * 46, 1.6)), Vector((p.x + 26, s * 52, 0.8))], 1.7, 0.7, 6, WHITE, bn); continue
            stem(B, [p + Vector((0, s * 3, 1)), p + Vector((3, s * W * 0.72, 4)), p + Vector((6, s * W, -p.z * 0.35)), p + Vector((7, s * W * 0.92, -p.z * 0.75)), Vector((p.x + 7, s * W * 0.72 + p.y, -1.5))], 2.0, 1.0, 6, WHITE, bn)
    h = Vector((-66, 0, 0)); B.blob((-68, 0, 5), (13, 14, 11), 2, 1.0, WHITE, bn, rnd, amp=0.14, uvs=0.6)          # the skull: a broad brain-case, long narrowing upper jaw, two bowed jawbones
    for s in (-1, 1):
        stem(B, [Vector((-74, s * 9, 14)), Vector((-92, s * 7, 13)), Vector((-112, s * 3.4, 6)), Vector((-122, s * 0.8, 2))], 5.4, 1.4, 8, WHITE, bn); stem(B, [Vector((-62, s * 14, 5)), Vector((-80, s * 24, 2.4)), Vector((-102, s * 20, 1.6)), Vector((-122, s * 7, 1))], 3.0, 1.5, 7, WHITE, bn)
        B.blob((-72, s * 13.2, 7.5), (4.4, 2.6, 4.0), 2, 1.0, hx("#5E5646"), mi, rnd, amp=0.1, flat_bottom=False); stem(B, [Vector((-66, s * 15.4, 13)), Vector((-74, s * 16.6, 13)), Vector((-80, s * 13, 10.6))], 1.9, 1.3, 6, WHITE, bn)
        stem(B, [Vector((-36, s * 24, 1)), Vector((-28, s * 33, 1)), Vector((-20, s * 39, 0.8))], 2.8, 1.6, 6, WHITE, bn); [stem(B, [Vector((-20, s * 39, 0.8)), Vector((-20 + 9 + k * 2, s * (48 - k * 4.5), 0.5))], 1.1, 0.5, 5, C2, bn) for k in range(4)]
    V = [v.co.copy() for v in B.bm.verts]; barnacles(B, V, 16, mi, rnd, 8, (0.6, 1.3)); crust(B, V, 9, mi, rnd, 12, ("#D9603F", "#8A6FB8", "#D9A03A"), (0.9, 1.7)); drift(B, 34, 6, 60, 20, 4, 5, mi, hx("#CDBE98"), 22); drift(B, -70, 0, 26, 24, 3.6, 9, mi, hx("#CDBE98"), 18); B.finish("lib_whale_bones_uw1", ao=0.26, top=0.3)


@model
def lib_ship_ribs_uw1():                                          # the ribs of a big old ship standing in the sand, ~150 u long: keel, curved frames, a few planks, the stern post
    rnd = random.Random(SEEDU + 41); B = Builder(); wd, mi = mats(B, "uw1_ribs", None, None, None, 0, wood("uw1_ribs", 13)); L = 75
    hw = lambda t: 34 * math.sin(math.pi * min(0.97, 0.10 + 0.86 * t)) ** 0.65; 
    def fr(t, u): w = hw(t); a = u * math.pi / 2; return Vector((-L + 2 * L * t, w * math.sin(a) ** 0.8, 2 + 34 * (1 - math.cos(a) ** 1.1) + 4 * abs(t - 0.5)))
    log(B, (-L - 4, 0, 1), (L + 2, 0, 1.6), 4.2, wd, rnd, 8)
    def beam(P, w, col): 
        rows = []
        for i, p in enumerate(P): d = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized(); s = Vector((1, 0, 0)); n = d.cross(s).normalized(); k = w * (1 - 0.35 * i / len(P)); rows.append([B.bm.verts.new(p + s * a * k + n * b * k) for a, b in ((-1, -0.8), (1, -0.8), (1, 0.8), (-1, 0.8))])
        for i in range(len(rows) - 1):
            for k in range(4):
                f = B.bm.faces.new([rows[i][k], rows[i][(k + 1) % 4], rows[i + 1][(k + 1) % 4], rows[i + 1][k]]); f.smooth = False; f.material_index = wd; B.facecol[f] = col
                for l, uv in zip(f.loops, ((i / 6, 0), (i / 6, 0.16), ((i + 1) / 6, 0.16), ((i + 1) / 6, 0))): l[B.uv].uv = uv
        f = B.bm.faces.new(rows[-1]); f.material_index = wd; B.facecol[f] = hx("#B79A72")
    for i in range(12):
        t = 0.05 + 0.90 * i / 11
        for s in (-1, 1):
            e = rnd.uniform(0.62, 1.0) if (i * 7 + (s > 0) * 3) % 5 else rnd.uniform(0.3, 0.45); P = [fr(t, u * e) for u in [k / 7 for k in range(8)]]; beam([Vector((p.x + 1.2 * noise.noise(p * 0.1), p.y * s, p.z)) for p in P], 2.3, mix(WHITE, hx("#B8C49A"), 0.4 * rnd.random()))
    for (s, u, a, b) in ((-1, 0.42, 0.12, 0.62), (-1, 0.56, 0.05, 0.40), (1, 0.44, 0.40, 0.92), (1, 0.30, 0.1, 0.55), (-1, 0.30, 0.45, 0.95), (1, 0.62, 0.62, 0.92)):
        n = 7; R = []
        for k in range(n + 1): t = a + (b - a) * k / n; p, q = fr(t, u), fr(t, u + 0.085); o = Vector((0, 1.8, 0)); R.append([Vector((v.x, v.y * s, v.z)) + o * s for v in (p, q)])
        for k in range(n): B.quad([R[k][0], R[k + 1][0], R[k + 1][1], R[k][1]], WHITE, wd, uvs=((k / 3, 0.18), ((k + 1) / 3, 0.18), ((k + 1) / 3, 0.32), (k / 3, 0.32)))
    beam([Vector((L, 0, 0)), Vector((L + 5, 0, 16)), Vector((L + 8, 0, 34)), Vector((L + 9, 0, 50))], 3.0, WHITE); beam([Vector((-L, 0, 0)), Vector((-L - 9, 0, 12)), Vector((-L - 15, 0, 27))], 3.0, WHITE)
    V = [v.co.copy() for v in B.bm.verts]; barnacles(B, V, 20, mi, rnd, 8, (0.6, 1.2)); crust(B, V, 12, mi, rnd, 14, r=(0.9, 2.0)); drift(B, 10, 0, 62, 26, 5, 5, mi, hx("#CDBE98"), 22); weeds(B, [(-40, 12, 2), (0, -14, 3), (30, 10, 3), (50, -8, 2)], 15, mi, rnd, leaf_col("#2F5A34", "#4E8E48", "#A6C65E")); B.finish("lib_ship_ribs_uw1", ao=0.28, top=0.28)


@model
def lib_glow_bulbs_uw1():                                         # a deep plant: dark arching stalks, lamps of cyan at their ends (the look's glow lights them)
    rnd = random.Random(SEEDU + 42); B = Builder(); mi = B.mat(material("uw1_glow_vc")); B.blob((0, 0, -0.6), (3.6, 3.2, 2.2), 1, 1.0, hx("#3A3E4C"), mi, rnd, amp=0.4)
    for k in range(8):
        a = k / 8 * tau + rnd.uniform(-0.3, 0.3); h = rnd.uniform(9, 19); r = rnd.uniform(4, 8.5); q = pol(a, r, h * 0.86); stem(B, [pol(a, 0.8, 0.8), pol(a, r * 0.25, h * 0.6), pol(a, r * 0.66, h), q], 0.5, 0.24, 4, lambda t: mix(hx("#27304A"), hx("#3E7A8E"), t), mi, tip=False)
        s = rnd.uniform(1.1, 1.8); m = set(B.bm.verts); lathe(B, [(s * 0.25, s * 0.9), (s * 0.85, s * 0.35), (s, -s * 0.3), (s * 0.6, -s * 1.1), (0.001, -s * 1.45)], 7, lambda i, j: hx("#8FF6EE") if j else hx("#2C5468"), mi); moved(B, m, lambda p: p + q)
    B.finish("lib_glow_bulbs_uw1", ao=0.2, top=0.1, bounce=0.25)


@model
def lib_glow_whips_uw1():                                         # tall whips that curl like a shepherd's crook, a row of violet beads up each
    rnd = random.Random(SEEDU + 43); B = Builder(); mi = B.mat(material("uw1_whip_vc")); B.blob((0, 0, -0.6), (3.2, 3.0, 1.9), 1, 1.0, hx("#3A3E4C"), mi, rnd, amp=0.4)
    for k in range(5):
        a = k / 5 * tau + rnd.uniform(-0.3, 0.3); h = rnd.uniform(16, 32); pts = [pol(a, 0.9 + 1.4 * t, h * t) for t in (0, 0.35, 0.7, 1.0)]; c = pts[-1]; R = 2.6 + h * 0.05
        for j in range(1, 7): an = j * 0.95; rr = R * (1 - j * 0.11); pts.append(c + pol(a, R - math.cos(an) * rr, 0) + Vector((0, 0, math.sin(an) * rr)))
        stem(B, pts, 0.46, 0.2, 4, lambda t: mix(hx("#3A2C52"), hx("#B87AE0"), t), mi)
        for j in range(4): p = pts[1].lerp(pts[3], j / 3); B.blob(tuple(p + pol(a + 1.4 + j * 2, 0.7, -0.3)), (0.62, 0.62, 0.72), 0, 1.0, hx("#F0B8FF"), mi, rnd, amp=0.0, flat_bottom=False)
    B.finish("lib_glow_whips_uw1", ao=0.2, top=0.1, bounce=0.25)


@model
def lib_shell_bed_uw1():                                          # a scatter of shells on the sand: scallops, a horn shell, a coiled one, a starfish, pebbles
    rnd = random.Random(SEEDU + 44); B = Builder(); mi = B.mat(material("uw1_shells_vc"))
    def scallop(c, R, yaw, tilt, col):
        n, rows = 12, []; 
        for j in range(4):
            t = [0.12, 0.45, 0.8, 1.0][j]; rows.append([B.bm.verts.new(Vector((math.sin(a) * R * t * (1 + 0.05 * (i % 2)), math.cos(a) * R * t, R * 0.42 * math.sin(math.pi * (0.10 + t * 0.62)) * (1.10 if i % 2 else 0.92) - 0.3 * R * t * t))) for i, a in enumerate([(-1.25 + 2.5 * k / n) for k in range(n + 1)])])
        for j in range(3):
            for i in range(n): f = B.bm.faces.new([rows[j][i], rows[j + 1][i], rows[j + 1][i + 1], rows[j][i + 1]]); f.material_index = mi; B.facecol[f] = mix(hx(col), hx("#FFF6E6"), 0.55 if j == 1 else 0.15); f.smooth = True
        M = Matrix.Translation(c) @ Matrix.Rotation(yaw, 4, "Z") @ Matrix.Rotation(tilt, 4, "X"); [setattr(v, "co", M @ v.co) for r in rows for v in r]
    for (c, R, y, t, col) in (((-6, -3, 0.4), 3.2, 0.4, 0.15, "#E08A6A"), ((5, -5, 0.4), 2.6, 2.2, -0.1, "#D9A0B8"), ((1, 5, 0.4), 2.9, -1.0, 0.2, "#E6B878"), ((-9, 4, 0.3), 2.0, 1.4, 0.1, "#C88AB0")): scallop(c, R, y, t, col)
    m = set(B.bm.verts); prof = []; 
    for i in range(9): t = i / 8; prof.append((1.9 * (1 - t) ** 0.9 * (1.12 if i % 2 else 0.88) + 0.05, t * 7.5))
    lathe(B, [(0.001, 0.4)] + prof, 9, lambda i, k: hx("#F0E2C4") if k % 2 else hx("#B87A50"), mi); M = Matrix.Translation((8, 2, 1.3)) @ Matrix.Rotation(2.2, 4, "Z") @ Matrix.Rotation(1.5, 4, "X"); moved(B, m, lambda p: M @ p)
    P = []                                              # the starfish
    for k in range(10): a = k / 10 * tau; r = 3.4 if k % 2 == 0 else 1.25; P.append(B.bm.verts.new(Vector((-1 + math.cos(a) * r, -7 + math.sin(a) * r, 0.12))))
    top = B.bm.verts.new(Vector((-1, -7, 1.1)))
    for k in range(10): f = B.bm.faces.new([P[k], P[(k + 1) % 10], top]); f.material_index = mi; f.smooth = True; B.facecol[f] = hx("#E07038") if k % 2 else hx("#F09A58")
    for k in range(9): a = rnd.uniform(0, tau); r = rnd.uniform(0.5, 1.1); B.blob(tuple(pol(a, rnd.uniform(3, 11), 0)), (r, r * 0.8, r * 0.6), 1, 1.0, hx(rnd.choice(("#A8A294", "#8C8478", "#C4B8A0"))), mi, rnd, amp=0.2)
    B.finish("lib_shell_bed_uw1", ao=0.2, top=0.3)


# the last re-made pieces
@model
def lib_anchor_uw1():                                             # RE-MADE: original2.anchor
    rnd = random.Random(SEEDU + 52); B = Builder(); rock, mi = mats(B, "uw1_anc2", hx("#A88670"), hx("#7C6454"), hx("#C8A282"), 23); n0 = set(B.bm.verts); anchor_body(B, rock, 21, 7.6, rnd); M = Matrix.Rotation(0.32, 4, "X"); moved(B, n0, lambda p: M @ p)
    p0 = M @ Vector((0, 0, 20)); acc = [(p0.lerp(Vector((3, -5.5, 0.6)), k / 8), Vector((3, 1, -18))) for k in range(8)] + [(Vector((3 - k * 1.4, -6 - 0.5 * math.sin(k), 0.5)), Vector((-1, 0.2, 0))) for k in range(6)]
    for i, (p, d) in enumerate(acc): link(B, p, d, Vector((0, 1, 0.1)) if i % 2 else Vector((1, 0.1, 0.4)), 0.7, rock, hx("#F0CCA8"))
    B.finish("lib_anchor_uw1", ao=0.3, top=0.3); fit("lib_anchor_uw1", (-7.7, 0, -0.7), (7.7, 19.8, 8.2))


def hull_quad(B, P, mi, col, uv): 
    f = B.quad(P, col, mi, uvs=uv); f.smooth = True; return f


@model
def lib_ship_bow_uw1():                                           # RE-MADE: original3.ship_bow: a planked bow lying over in the sand, a hole in its side showing the frames, rail and stem post
    rnd = random.Random(SEEDU + 53); B = Builder(); wd, mi = mats(B, "uw1_bow", None, None, None, 0, wood("uw1_bow", 17)); dk = B.mat(material("uw1_bow2", wood("uw1_bow2", 21, "#4C4034", "#33291F", "#5E6A50"))); N, M = 13, 8; n0 = set(B.bm.verts)
    def H(t, u, s, off=0.0): w = 15.5 * math.sin(min(1, 0.02 + t * 1.25) * math.pi / 2) ** 0.8; return Vector((s * (w * math.sin(u * math.pi / 2) ** 0.62 * (1 + 0.12 * u) - off), -34 + 64 * t + (1 - u) * 9 * (1 - t), 25 * u ** 1.25 + 3.4 * (1 - t) * u))
    hole = {(6, 4), (7, 4), (6, 5), (7, 5), (8, 5), (7, 6), (8, 4)}
    for s in (-1, 1):
        for i in range(N):
            for j in range(M):
                broken = (s < 0 and (i, j) in hole) or (i >= N - 1 and (j * 5 + (s > 0) * 2) % 3 == 0) or (i >= N - 2 and j == M - 1)
                if broken: continue
                q = [H((i + a) / N, (j + b) / M, s) for a, b in ((0, 0), (1, 0), (1, 1), (0, 1))]; q2 = [H((i + a) / N, (j + b) / M, s, 1.1) for a, b in ((0, 0), (1, 0), (1, 1), (0, 1))]; uv = [((i + a) / 4, (j + b) / 6) for a, b in ((0, 0), (1, 0), (1, 1), (0, 1))]; c = mix(WHITE, hx("#A8B88C"), 0.35 * (1 - j / M)); hull_quad(B, q if s > 0 else q[::-1], wd, c, uv if s > 0 else uv[::-1]); hull_quad(B, q2[::-1] if s > 0 else q2, dk, WHITE, uv[::-1] if s > 0 else uv)
        for i in range(2, N, 2): stem(B, [H(i / N, u, s, 1.5) for u in (0.02, 0.2, 0.4, 0.6, 0.8, 1.04)], 0.95, 0.75, 4, hx("#7E6A52"), mi)
        for u, r in ((1.0, 1.1), (0.66, 0.7)): stem(B, [H(i / 10 * 0.93, u, s, -0.4) for i in range(11)], r, r, 5, hx("#6A5642"), mi, tip=False)
        for i in range(1, 6): stem(B, [H(i / 7, 1.0, s, 0.6), H(i / 7, 1.0, s, 0.6) + Vector((0, 0, 4.4))], 0.5, 0.45, 4, hx("#8E7860"), mi, tip=False)
        stem(B, [H(i / 7, 1.0, s, 0.6) + Vector((0, 0, 4.4)) for i in range(0, 5)], 0.7, 0.7, 5, hx("#8E7860"), mi, tip=False); m = set(B.bm.verts); lathe(B, [(1.6, -0.4), (2.2, -0.2), (2.2, 0.6), (1.4, 0.8)], 10, hx("#8A5A3A"), mi); q = Vector((0, 0, 1)).rotation_difference(Vector((s, -0.5, 0.1)).normalized()); p = H(0.22, 0.86, s, -0.4); moved(B, m, lambda v: p + q @ v)
    for i in range(1, 9):                                         # the deck, holed
        if i in (4, 6): continue
        a, b = H(i / N, 0.9, -1, 0.6), H(i / N, 0.9, 1, 0.6); a2, b2 = H((i + 0.92) / N, 0.9, -1, 0.6), H((i + 0.92) / N, 0.9, 1, 0.6); hull_quad(B, [a, b, b2, a2], dk, hx("#D8D0BC"), ((0, 0), (1.4, 0), (1.4, 0.16), (0, 0.16))).smooth = False
    stem(B, [Vector((0, -25, -1)), Vector((0, -31, 8)), Vector((0, -35, 18)), Vector((0, -36, 31))], 1.9, 1.3, 6, hx("#6A5642"), mi); stem(B, [Vector((0, -33, 25)), Vector((0, -44, 31)), Vector((0, -54, 35))], 1.7, 1.0, 7, hx("#7E6A52"), mi); stem(B, [Vector((0, -25, 0)), Vector((0, 0, -0.6)), Vector((0, 30, -0.4))], 1.6, 1.6, 5, hx("#5A4838"), mi)
    R = Matrix.Rotation(0.24, 4, "Y") @ Matrix.Rotation(0.07, 4, "X"); moved(B, n0, lambda p: R @ p); V = [v.co.copy() for v in B.bm.verts]; barnacles(B, V, 24, mi, rnd, 4, (0.4, 0.9)); crust(B, V, 9, mi, rnd, 12, r=(0.6, 1.3))
    B.finish("lib_ship_bow_uw1", ao=0.28, top=0.28); fit("lib_ship_bow_uw1", (-13, -0.7, -30), (18, 25.4, 36))


# ---- the two sea plants of every water room, and what lies sunk there (coordinator 2026-12-31: every dive and sea area on new models) ----
def weed_tuft(name, count, n, seed, wide=1.0):                    # RE-MADE: original.seaweed: a tuft of thin blades that bow and curl, dark at the root, light at the tip
    rnd = random.Random(seed); B = Builder(); mi = B.mat(material("uw1_weed_vc")); K = (leaf_col("#0E3E2C", "#2A7E42", "#BFE27A"), leaf_col("#123F26", "#3F9440", "#DDEB8C"), leaf_col("#3E1430", "#8E3A54", "#E8A890"))
    B.blob((0, 0, -0.3), (2.2, 2.0, 0.9), 2, 1.0, hx("#8A806A"), mi, rnd, amp=0.3)
    for i in range(count):
        a = i * 2.39996; f = i / count; r = 0.15 + 1.1 * f ** 0.7; h = 28.4 if i == 0 else 26.5 - 15.0 * f + rnd.uniform(-1.8, 1.8); ph = rnd.uniform(0, tau); w = wide * rnd.uniform(0.30, 0.46) * (0.85 + 0.5 * f); lean = 0.5 + 2.3 * f; A = rnd.uniform(0.6, 1.15); tw = rnd.uniform(-1.3, 1.3)
        pts = [Vector((math.cos(a) * (r + lean * t ** 1.8) + math.sin(ph + t * 4.4) * A * t, math.sin(a) * (r + lean * t ** 1.8) + math.cos(ph + t * 3.9) * A * t, 0.1 + h * (t - 0.10 * f * t ** 3))) for t in [k / n for k in range(n + 1)]]
        blade(B, pts, [w * max(0.05, (0.55 + 0.6 * math.sin(math.pi * min(1.0, 0.10 + 0.62 * k / n))) * (1 - (k / n) ** 5)) for k in range(n + 1)], lambda k: Vector((-math.sin(a + tw * k / n), math.cos(a + tw * k / n), 0)), K[2 if i % 9 == 7 else i % 2], mi, fold=0.12)
    B.finish(name, ao=0.22, top=0.10, bounce=0.16); fit(name, (-3.7, 0, -3.1), (3.3, 29.2, 2.7))


def tall_kelp(name, stalks, leaves, n, bulbs, seed):              # RE-MADE: original3.kelp_tall: ropes with long ruffled leaves that stream up along them, gas bulbs, a golden crown
    rnd = random.Random(seed); B = Builder(); mi = B.mat(material("uw1_tall_vc")); K = (leaf_col("#16402A", "#3C8238", "#D2D472"), leaf_col("#1C4A28", "#5C9A3C", "#E6E086"))
    for k in range(7): a = k / 7 * tau; stem(B, [Vector((0, 0, 1.6)), pol(a, 1.7, 0.9), pol(a + 0.4, 3.2, 0.0)], 0.5, 0.2, 3, hx("#6A5630"), mi, tip=False)
    for s in range(stalks):
        a = s / stalks * tau + 0.5; hh = (66.0, 54.0, 45.0)[s]; ph = s * 2.1; P = lambda t: Vector((math.cos(a) * 0.7 + math.sin(ph + t * 6) * 0.9 * t, math.sin(a) * 0.7 + math.cos(ph + t * 5) * 0.9 * t, 0.6 + t * hh)); m = 6 if n > 3 else 3
        stem(B, [P(i / m) for i in range(m + 1)], 0.40, 0.16, 3, lambda t: mix(hx("#7A6E2A"), hx("#B8B84A"), t), mi)
        for j in range(leaves - s * (leaves // 5)):
            t = 0.05 + 0.85 * j / leaves; p = P(t); aa = a + j * 2.4; o = Vector((math.cos(aa), math.sin(aa), 0)); sd = o.cross(Vector((0, 0, 1))); L = (15 + 5 * math.sin(math.pi * t)) * rnd.uniform(0.85, 1.12); w = rnd.uniform(0.85, 1.15); f2 = rnd.uniform(0, tau)
            pts = [p + o * (0.4 + 2.6 * math.sin(u * 2.1)) + sd * math.sin(f2 + u * 4.2) * 0.75 * u + Vector((0, 0, L * u - 1.2 * u ** 4)) for u in [i / n for i in range(n + 1)]]; tw = rnd.uniform(-0.9, 0.9)
            blade(B, pts, [w * 0.80 * max(0.05, math.sin(math.pi * min(1, 0.10 + 0.88 * (i / n) ** 0.85)) ** 0.75) for i in range(n + 1)], lambda i: sd * math.cos(tw * i / n) + o * math.sin(tw * i / n), K[j % 2], mi, fold=0.12)
            if bulbs and j % 2 == 0: lathe(B, [(0.001, 0.8), (0.5, 0.0), (0.001, -0.8)], 4, hx("#D8C850"), mi, c=tuple(p + o * 0.6))
    B.finish(name, ao=0.22, top=0.10, bounce=0.16); fit(name, (-3.9, 0, -3.9), (4.0, 69.9, 3.8))


@model
def lib_seaweed_uw1(): weed_tuft("lib_seaweed_uw1", 21, 8, SEEDU + 61)
@model
def lib_seaweed_lod_uw1(): weed_tuft("lib_seaweed_lod_uw1", 10, 5, SEEDU + 61, 1.3)
@model
def lib_kelp_tall_uw1(): tall_kelp("lib_kelp_tall_uw1", 3, 13, 6, True, SEEDU + 62)
@model
def lib_kelp_tall_lod_uw1(): tall_kelp("lib_kelp_tall_lod_uw1", 2, 9, 3, False, SEEDU + 62)


@model
def lib_column_sunk_uw1():                                        # a column of old Orre long under water: broken drums, slipped, fluted, weed and barnacles, coral on the break (stands where ruin_column stood)
    rnd = random.Random(SEEDU + 63); B = Builder(); st = B.mat(material("uw1_sunkcol", tex_rock("uw1_sunkcol", hx("#C2B48E"), hx("#8E9276"), hx("#DCD0AA"), 73))); mi = B.mat(material("uw1_sunkcol_vc")); seg = 20; moss = lambda i, k: mix(WHITE, hx("#8FB07A"), (i * 7 % 5) / 7)
    bx(B, (0, 0, 1.0), (11.4, 11.4, 2.6), hx("#DDE4C8"), st, bevel=0.7, segs=2, rot=0.06, uvs=0.6); lathe(B, [(5.5, 2.2), (5.6, 3.2), (4.6, 3.8), (5.0, 4.4), (4.3, 5.2)], seg, moss, st, uvu=2, uvv=0.05)
    def drum(z0, z1, r0, r1, rough, M=None):
        m = set(B.bm.verts); lathe(B, [(r0, z0), (r0 * 1.02, (z0 * 2 + z1) / 3), (r1 * 1.01, (z0 + z1 * 2) / 3), (r1, z1 - 0.35), (r1 * 0.86, z1), (0.001, z1)], seg, moss, st, uvu=2, uvv=0.04)
        def f(p):
            q = round(math.atan2(p.y, p.x) / tau * seg); r = Vector((p.x, p.y)).length; g = (0.90 if q % 2 == 0 else 1.02) if r > r1 * 0.8 else 1; bite = 1 - max(0, noise.noise(p * 0.30 + Vector((z0, 3, 0))) - 0.12) * 0.7
            v = Vector((p.x * g * bite, p.y * g * bite, p.z + (rough * (0.5 * p.x / r0 + noise.noise(Vector((p.x * 0.5, p.y * 0.5, 7)))) if p.z > z1 - 0.5 else 0))); return M @ v if M else v
        moved(B, m, f)
    drum(5.0, 11.2, 4.2, 4.1, 0.0); drum(11.2, 17.2, 4.1, 4.0, 0.0, Matrix.Translation((0.7, -0.4, 0)) @ Matrix.Rotation(0.03, 4, "Y")); drum(17.2, 22.2, 4.0, 3.8, 3.2, Matrix.Translation((1.5, -0.2, -0.5)) @ Matrix.Rotation(0.05, 4, "Y"))
    drum(-2.8, 2.8, 4.0, 3.9, 0.6, Matrix.Translation((8.6, -8.4, 2.2)) @ Matrix.Rotation(0.7, 4, "Z") @ Matrix.Rotation(1.45, 4, "X")); V = [v.co.copy() for v in B.bm.verts]; barnacles(B, V, 18, mi, rnd, 2.5, (0.35, 0.7)); crust(B, V, 7, mi, rnd, 9, ("#D9603F", "#E88AB4", "#D9A03A"), (0.5, 0.95))
    for (x, y, z, h) in ((-3.6, -2.4, 11, 6), (3.2, -3.6, 5, 7), (2.4, 1.5, 20, 6), (-5, -5, 1, 9), (6, 4, 1, 8), (9, -11, 1, 6)): weeds(B, [(x, y, z)], h, mi, rnd, leaf_col("#1F5A34", "#48A044", "#C8E066"))
    drift(B, -3, -5, 9, 5, 1.6, 4, mi, hx("#CDBE98"), 14); B.finish("lib_column_sunk_uw1", ao=0.32, top=0.3)


@model
def lib_crate_sunk_uw1():                                         # a crate long on the bed (16 x 16 x 13): sprung boards, one side fallen out, iron corners, weed and barnacles, sand run in
    rnd = random.Random(SEEDU + 64); B = Builder(); wd, mi = mats(B, "uw1_scrate", None, None, None, 0, wood("uw1_scrate", 31, "#94765A", "#62503E", "#86A074")); n0 = set(B.bm.verts); S, H = 7.6, 12.5
    def board(c, s, rot=0.0, tilt=(0, 0), col=WHITE):
        m = set(B.bm.verts); bx(B, (0, 0, 0), s, col, wd, bevel=0.22, uvs=0.42); M = Matrix.Translation(c) @ Matrix.Rotation(rot, 4, "Z") @ Matrix.Rotation(tilt[0], 4, "X") @ Matrix.Rotation(tilt[1], 4, "Y"); moved(B, m, lambda p: M @ p)
    for x in (-1, 1):
        for y in (-1, 1): board((x * S, y * S, H / 2), (1.7, 1.7, H + 0.4 * x), col=hx("#C8C0A8"))
    for z in (1.3, 4.5, 7.7, 10.9):
        t = lambda: rnd.uniform(-0.05, 0.05); board((0, S - 0.2, z), (15.2, 0.9, 2.8), tilt=(0, t())); board((-S + 0.2, 0, z), (0.9, 15.2, 2.8), tilt=(t(), 0))
        if z < 9: board((S - 0.2, 0, z), (0.9, 15.2, 2.8), tilt=(t(), 0))
        if z < 6: board((0, -S + 0.2, z), (15.2 if z < 3 else 9.0, 0.9, 2.8), tilt=(0, t()))
    board((1.5, -S - 5.0, 0.6), (14, 2.8, 0.9), rot=0.2, tilt=(0.1, 0.03)); board((-3, -S - 8.6, 0.6), (11, 2.8, 0.9), rot=-0.35, tilt=(-0.05, 0)); board((-2, 3, H + 0.1), (15.6, 2.8, 0.9), rot=0.03); board((0, 6.3, H + 0.2), (15.6, 2.8, 0.9)); board((2, -1.6, H - 1.6), (15, 2.8, 0.9), rot=0.25, tilt=(0, 0.24))
    for x in (-1, 1):
        for z in (1.4, H - 1.2): bx(B, (x * (S + 0.2), S + 0.2, z), (2.6, 2.6, 2.2), hx("#7A6A58"), mi, bevel=0.2)
    drift(B, 0, -1, 7.0, 7.0, 4.2, 6, mi, hx("#CDBE98"), 14); R = Matrix.Translation((0, 0, -1.2)) @ Matrix.Rotation(0.10, 4, "Y") @ Matrix.Rotation(-0.07, 4, "X"); moved(B, n0, lambda p: R @ p); V = [v.co.copy() for v in B.bm.verts]; barnacles(B, V, 14, mi, rnd, 3, (0.35, 0.7)); weeds(B, [(-7, 6, 11), (6, 7, 11), (-9, -6, 0), (9, -4, 0)], 8, mi, rnd, leaf_col("#1F5A34", "#48A044", "#C8E066")); drift(B, -3, 8, 12, 6, 2.2, 3, mi, hx("#CDBE98"), 14); B.finish("lib_crate_sunk_uw1", ao=0.32, top=0.3)


@model
def lib_planks_sunk_uw1():                                        # what is left of a gangway (34 x 14): planks on two beams, gaps, one sprung up, nails, weed (stands where the mossy planks lay)
    rnd = random.Random(SEEDU + 65); B = Builder(); wd, mi = mats(B, "uw1_plank", None, None, None, 0, wood("uw1_plank", 37, "#94765A", "#62503E", "#86A074"))
    for y in (-4.6, 4.6): log(B, (-17, y, 0.7), (17, y + rnd.uniform(-0.6, 0.6), 0.8), 1.0, wd, rnd, 7, hx("#B8AC90"))
    for k in range(11):
        if k in (4, 8): continue
        x = -15 + k * 3.0; L = rnd.uniform(12.4, 14.6) if k != 6 else 7.5; m = set(B.bm.verts); bx(B, (0, 0, 0), (2.6, L, 0.8), mix(WHITE, hx("#A8C08C"), 0.5 * rnd.random()), wd, bevel=0.2, uvs=0.42); M = Matrix.Translation((x, rnd.uniform(-0.8, 0.8) if k != 6 else 3, 2.0 if k != 9 else 3.4)) @ Matrix.Rotation(rnd.uniform(-0.06, 0.06) if k != 9 else 0.25, 4, "Z") @ Matrix.Rotation(0.0 if k != 9 else 0.22, 4, "X"); moved(B, m, lambda p: M @ p)
        for y in (-4.6, 4.6):
            if k != 9 and not (k == 6 and y < 0): B.blob((x, y, 2.35), (0.32, 0.32, 0.25), 0, 1.0, hx("#8A5A3E"), mi, rnd, amp=0.0)
    V = [v.co.copy() for v in B.bm.verts]; barnacles(B, V, 12, mi, rnd, 1.6, (0.3, 0.6)); weeds(B, [(-14, 5, 1.6), (-3, -5, 1.6), (12, 4, 1.6), (3, 6, 0.4)], 7, mi, rnd, leaf_col("#1F5A34", "#48A044", "#C8E066")); drift(B, 10, -5, 9, 5, 2.4, 3, mi, hx("#CDBE98"), 14); B.finish("lib_planks_sunk_uw1", ao=0.28, top=0.32)


exec(_RUN)
