# COLOSSEUM+ asset library (CPLUS-CUTMODELS-2, 2026-12-29, "-- cpcmod2"): THE CUTSCENE KIT, PASS 10 - ORIGINAL models for the
# next worst-scoring pieces of the post-credits montage (scored in their real shots).
# USER 2026-12-29: "also lets make sure the models in the cutscene are revamped as well".
#   lib_perch / _snow / _storm / _ember   the legendary birds' perch rock (unit radius, rock top y 0.94, snow top y 1.345): bedded,
#                                         jointed, ledged; _storm / _ember = ready-coloured (the walkable THREE CROWNS)
#   lib_seastack_a, _b, _c                LUGIA's stacks: wave-cut foot, columnar beds, guano ledges (unit radius, y 0..1)
#   lib_mesa_a, _b                        the buttes round RAYQUAZA's spire (unit radius, y 0..1): talus, gullies, banded cap, scrub
#   lib_skycrown (+glow)                  the spire's crown (y 0 = the floor): paving, ring inlay, parapet, arches, winch shackles
#   lib_skytier                           one 90-unit tier of the pillar (r 30): pilasters, relief band, cornice
#   lib_skyserpent                        the carved serpent climbing the pillar (origin on the axis, world heights)
#   lib_meteor (+glow)                    DEOXYS' meteorite (unit, top 0.94): thumb-printed crust, split seams
#   lib_starshard_a, _b                   its violet crystals (unit height, facets shaded; drawn lit)
#   lib_obsdome (+glow)                   the observatory (r 96 drum, r 92 dome): ribs, open shutter, the great telescope, door
#   lib_obsrail                           28 units of its railing
#   lib_freighter_stern / _bow (+glow)    LATIOS' broken freighter: plated hull, torn decks, deckhouse, hatches, derricks
# Suffix _cpw8 = the montage kit's own naming rule (parts _b.., _glow, _lod: CpcWorld.libParts). Same origins and sizes as the pieces
# they stand in for. Vertex-coloured, seeded, original geometry, no disc data; montage units, +Y up.
#   blender.exe -b --factory-startup --python make_library_models_cpcmod2.py -- <outdir> [name,name,...]
import os, sys, json
_here = os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(_here, "make_library_models_cpcmod1.py"), encoding="utf-8").read().split("# ==== the hunters' net launcher")[0])
MODELS.clear()
SEED = 2922


def smooth01(e0, e1, x):
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3 - 2 * t)


def nz(x, y, z): return noise.noise(Vector((x, y, z)))
def fb(x, y, z): return nz(x, y, z) * 0.6 + nz(x * 2.1 + 5, y * 2.1, z * 2.1) * 0.28 + nz(x * 4.3, y * 4.3 + 9, z * 4.3) * 0.12
def cm(c, k): return (min(1, max(0, c[0] * k)), min(1, max(0, c[1] * k)), min(1, max(0, c[2] * k)), 1.0)
def cmix(a, b, t): t = max(0, min(1, t)); return tuple(a[i] + (b[i] - a[i]) * t for i in range(3)) + (1.0,)


class R8(B9):
    """per-vertex colours for sculpted shells (vcol) + crisp edges: smooth faces split where they fold harder than SHARP"""
    SHARP = math.radians(38)

    def finish(self, name, ao=0.45, top=0.25, sun=(0.35, -0.45, 0.82), bounce=0.0):
        bm = self.bm; vc = self.__dict__.setdefault("vcol", {}); known = getattr(self, "known", set())
        bmesh.ops.recalc_face_normals(bm, faces=[f for f in bm.faces if f not in known])
        bm.normal_update()
        sharp = set()
        for e in bm.edges:
            if len(e.link_faces) == 2 and e.link_faces[0].smooth and e.link_faces[1].smooth:
                if e.link_faces[0].normal.angle(e.link_faces[1].normal, 0) > self.SHARP:
                    e.smooth = False; sharp.update(e.verts)
        zs = [v.co.z for v in bm.verts]; z0, z1 = min(zs), max(zs); span = max(1e-3, z1 - z0)
        z0 = self.__dict__.get("aoz", z0); span = max(1e-3, z1 - z0)
        sv = Vector(sun).normalized()
        for f in bm.faces:
            base = self.facecol.get(f, (1, 1, 1, 1))
            for l in f.loops:
                v = l.vert; b = vc.get(v, base)
                h = max(0.0, min(1.0, (v.co.z - z0) / span)); occ = 1.0 - ao * (1.0 - h) ** 1.6
                n = f.normal if not f.smooth else ((f.normal * 0.75 + v.normal * 0.25).normalized() if v in sharp else v.normal)
                li = 0.62 + top * max(0.0, n.z) + 0.28 * max(0.0, n.dot(sv)) + bounce
                l[self.col] = tuple(max(0.0, min(1.0, b[k] * occ * li)) for k in range(3)) + (1.0,)
        me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
        o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
        for m in self.mats: me.materials.append(m)
        return o


def model8(stem, parts=("B",), lod=True, ao=0.4, top=0.28, aoz=None, bounce=0.0, low_only=None):
    suf = {"B": "", "T": "_trim", "E": "_glow"}
    def deco(fn):
        for low in ((False, True) if lod else (False,)):
            for w in parts:
                nm = stem + ("_lod" if low else "") + suf[w] + "_cpw8"
                def run(nm=nm, low=low, w=w):
                    P = Pair9(nm, low, w)
                    P.S = {k: R8() for k in ("B", "T", "E")}
                    for b in P.S.values(): b.mat(material(nm + "_vc"))
                    P.B, P.T, P.E = P.S["B"], P.S["T"], P.S["E"]
                    fn(P)
                    for k, b in P.S.items():
                        if k != w: b.bm.free()
                    if aoz is not None: P.S[w].aoz = aoz
                    if w == "E": P.S[w].finish(nm, ao=0.0, top=0.0, bounce=0.42)
                    else: P.S[w].finish(nm, ao=ao, top=top, bounce=bounce)
                MODELS[nm] = run
        return fn
    return deco


def shell(B, angs, rows, pos, col, smooth=True, centre=None, ccol=None, rings=2, bottom=False):
    """a closed skin round +Y: pos(k, a, i, row) -> montage point, col(same) -> colour; centre(x, z) -> y closes the top"""
    vc = B.__dict__.setdefault("vcol", {})
    def ringof(i, row):
        out = []
        for k, a in enumerate(angs):
            v = B.bm.verts.new(M(*pos(k, a, i, row))); vc[v] = col(k, a, i, row); out.append(v)
        return out
    V = [ringof(i, r) for i, r in enumerate(rows)]
    n = len(angs)
    def quad(q):
        try: f = B.bm.faces.new(q)
        except ValueError: return
        B.tag([f], (1, 1, 1, 1), 0); f.smooth = smooth
    for i in range(len(V) - 1):
        for k in range(n): quad((V[i][k], V[i][(k + 1) % n], V[i + 1][(k + 1) % n], V[i + 1][k]))
    if centre:
        last = [v.co.copy() for v in V[-1]]; cx = sum(c.x for c in last) / n; cy = sum(c.y for c in last) / n
        prev = V[-1]
        for j in range(1, rings):
            t = 1 - j / rings; cur = []
            for k in range(n):
                x, y = cx + (last[k].x - cx) * t, cy + (last[k].y - cy) * t
                v = B.bm.verts.new((x, y, centre(x, -y))); vc[v] = ccol(x, -y); cur.append(v)
            for k in range(n): quad((prev[k], prev[(k + 1) % n], cur[(k + 1) % n], cur[k]))
            prev = cur
        v = B.bm.verts.new((cx, cy, centre(cx, -cy))); vc[v] = ccol(cx, -cy)
        for k in range(n): quad((prev[k], prev[(k + 1) % n], v))
    if bottom:
        try: f = B.bm.faces.new(V[0]); B.tag([f], (0.2, 0.2, 0.2, 1), 0); f.smooth = False
        except ValueError: pass
    return V


class Rock:
    """bedded, jointed rock: cut planes for the outline, strata that step in and out, vertical joints, chips"""
    def __init__(self, seed, prof, planes=8, layers=5, y0=0.0, y1=1.0, joints=6, inset=0.05, jdepth=0.09, tones=None, lean=0.1, und=0.02, tight=(0.82, 1.0), big=0.14, dip=0.045):
        self.big, self.dip = big, dip
        r = self.r = random.Random(SEED * 7 + seed); self.k = r.uniform(0, 60); self.prof = prof; self.und = und
        self.pl = [(i / planes * TAU + r.uniform(-0.3, 0.3), r.uniform(*tight), r.uniform(-lean, lean)) for i in range(planes)]
        b = [y0]
        for i in range(layers): b.append(b[-1] + r.uniform(0.6, 1.4))
        s = (y1 - y0) / (b[-1] - y0); self.b = [y0 + (q - y0) * s for q in b]
        self.off = [r.uniform(-inset, inset * 0.5) for _ in range(layers)]
        self.jo = [(i / max(1, joints) * TAU + r.uniform(-0.35, 0.35), r.uniform(0.45, 1.0) * jdepth, r.uniform(y0, y0 + (y1 - y0) * 0.45), r.uniform(y0 + (y1 - y0) * 0.6, y1 + 0.1)) for i in range(joints)]
        self.tones = tones; self.pick = [r.randrange(len(tones)) for _ in range(layers)] if tones else []
        self.y0, self.y1 = y0, y1

    def angs(self, n, joints=True):
        A = [k / n * TAU for k in range(n)]
        if joints:
            w = TAU / n * 0.42
            for (a, _, _, _) in self.jo:
                A = [q for q in A if abs((q - a + math.pi) % TAU - math.pi) > w * 1.25] + [(a - w) % TAU, a % TAU, (a + w) % TAU]
        return sorted(A)

    def rows(self, per=3):
        """(y, layer, t in the layer); every bed: undercut foot, face, proud lip"""
        ts = {1: (0.0, 0.9), 2: (0.0, 0.2, 0.92), 3: (0.0, 0.12, 0.55, 0.93), 4: (0.0, 0.1, 0.4, 0.7, 0.94)}[per]
        out = []
        for i in range(len(self.b) - 1):
            for t in ts: out.append((self.b[i] + (self.b[i + 1] - self.b[i]) * t, i, t))
        out.append((self.b[-1], len(self.b) - 2, 1.0))
        return out

    def rad(self, a, y, i, t, bed=1.0, fine=1.0):
        c0 = 1.05
        for th, o, s in self.pl:
            c = math.cos(a - th)
            if c > 0.2: c0 = min(c0, (o - s * (y - self.y0)) / c)
        p = self.prof((y - self.y0) / (self.y1 - self.y0))
        # a bed only shows on part of the face: it fades out round the rock (full rings read as stacked barrels)
        s_ = self.bedk(a, i); d = (self.off[i] * 0.6 + (-0.05 if t < 0.05 else 0.03 if t > 0.85 else 0.0)) * bed * s_
        d += self.big * nz(math.cos(a) * 1.3 + self.k, (y - self.y0) / (self.y1 - self.y0) * 2.2, math.sin(a) * 1.3 + 7)
        ca, sa = math.cos(a), math.sin(a)
        d += fine * (0.05 * fb(ca * 2.2 + self.k, y * 3.0, sa * 2.2) + 0.02 * nz(ca * 7, y * 9 + self.k, sa * 7))
        for (ja, jd, j0, j1) in self.jo:
            if j0 <= y <= j1:
                q = abs((a - ja + math.pi) % TAU - math.pi)
                if q < 0.02: d -= jd
        return max(0.03, p * c0 + d * max(0.35, p))

    def bedk(self, a, i): return smooth01(-0.12, 0.3, nz(math.cos(a) * 1.4 + i * 3.7 + self.k, i * 1.9, math.sin(a) * 1.4))

    def yy(self, a, y):   # the beds dip across the rock and wander
        h = self.y1 - self.y0; f = min(1.0, (y - self.y0) / h * 5, (self.y1 - y) / h * 5)
        return y + max(0.0, f) * (self.dip * h * math.cos(a - self.k) + 2.2 * self.und * nz(math.cos(a) * 1.6 + self.k, y / h * 2, math.sin(a) * 1.6))

    def colour(self, a, y, i, t):
        c = self.tones[self.pick[i]]
        ca, sa = math.cos(a), math.sin(a)
        k = 1.0 + 0.16 * fb(ca * 3 + self.k, y * 5, sa * 3) + 0.07 * nz(ca * 9, y * 14, sa * 9)
        c = cmix(c, self.tones[0], 0.45); s_ = self.bedk(a, i)
        k *= 1.0 + s_ * (-0.4 if t < 0.05 else -0.14 if t < 0.16 else 0.18 if t > 0.85 else 0.0)
        for (ja, jd, j0, j1) in self.jo:
            if j0 <= y <= j1 and abs((a - ja + math.pi) % TAU - math.pi) < 0.02: k *= 0.5
        return cm(c, k)


def chunk(B, c, s, col, rnd, sub=1, sq=0.8, smooth=False):
    """a loose angular block: an icosphere cut by five planes"""
    ret = bmesh.ops.create_icosphere(B.bm, subdivisions=sub, radius=1.0); vs = ret["verts"]
    cuts = [(Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-0.6, 1))).normalized(), rnd.uniform(0.55, 0.85)) for _ in range(5)]
    vc = B.__dict__.setdefault("vcol", {}); o = M(*c)
    for v in vs:
        p = v.co.normalized()
        for n, q in cuts:
            h = p.dot(n)
            if h > q: p = p - n * (h - q)
        v.co = Vector((p.x * s, p.y * s, p.z * s * sq)) + o; vc[v] = cm(col, 1.0 + rnd.uniform(-0.12, 0.12))
    fs = list({f for v in vs for f in v.link_faces}); B.tag(fs, (1, 1, 1, 1), 0)
    for f in fs: f.smooth = smooth


# ==== the perches (unit: radius 1, rock top 0.94, snow cap top 1.345, buried foot y -1) ================================================
ROCKN = [hx("#A6A6AA"), hx("#8E8E94"), hx("#B8B8BC"), hx("#9A989C")]
ROCKS = [hx("#66758C"), hx("#55637A"), hx("#7586A0"), hx("#5E6C84")]
SNOWC, SNOWS = hx("#D9E3F0"), hx("#A9BCD6")


def perch8(P, snow=False, tint=None):
    B, low = P.B, P.low
    prof = lambda t: 0.42 + 0.56 * smooth01(0.0, 0.36, t) - 0.14 * smooth01(0.55, 0.86, t) - 0.17 * smooth01(0.8, 1.0, t)
    tones = ROCKS if snow else ROCKN
    if tint: tones = [(min(1, c[0] * tint[0]), min(1, c[1] * tint[1]), min(1, c[2] * tint[2]), 1) for c in tones]
    R = Rock(11 if snow else 12, prof, planes=8, layers=5 if (snow and not low) else 6, y0=-1.0, y1=0.94, joints=0 if low else (3 if snow else 5), inset=0.045, jdepth=0.1, tones=tones, und=0.03)
    A = R.angs((12 if snow else 16) if low else (10 if snow else 22))
    rows = [r for r in R.rows(1 if low else 2)]
    rows = [r for r in rows if r[0] > -0.5]; rows = [(-1.0, 0, 0.5)] + rows   # (under the ground: one plain row)
    pos = lambda k, a, i, r: (math.cos(a) * min(1.0, R.rad(a, *r)), min(0.94, R.yy(a, r[0])) if r[0] < 0.93 else 0.925 + 0.015 * math.cos(a * 3), math.sin(a) * min(1.0, R.rad(a, *r)))
    def col(k, a, i, r):
        c = R.colour(a, *r)
        if snow and r[2] > 0.85 and nz(math.cos(a) * 2.3, r[0] * 3, math.sin(a) * 2.3 + 4) > -0.15: c = cmix(c, SNOWS, 0.85)
        return c
    top = lambda x, z: 0.94 - 0.02 * abs(nz(x * 4, z * 4, 3)) if not (abs(x) < 0.02 and abs(z) < 0.02) else 0.94
    shell(B, A, rows, pos, col, centre=top, ccol=lambda x, z: cm(tones[2], 1.12 + 0.2 * nz(x * 5, z * 5, 1)), rings=1 if (low or snow) else 2)
    rnd = random.Random(SEED + 3)
    if not low:   # fallen blocks against the foot (inside the old radius)
        for a, y, s in ((0.5, 0.02, 0.17), (1.0, -0.02, 0.12), (2.7, 0.0, 0.16), (4.4, 0.02, 0.13), (4.75, -0.02, 0.18))[:1 if snow else 5]:
            chunk(B, (math.cos(a) * (0.98 - s), y, math.sin(a) * (0.98 - s)), s, tones[1], rnd)
    if snow:   # the cap: a deep drift with an overhanging lip, wind-shaped (lee side longer)
        n = 12 if low else 15   # (the snow perch stays small: its place is at the vertex cap)
        AA = [k / n * TAU for k in range(n)]
        lip = lambda a: 0.80 + 0.07 * math.sin(a * 2 + 0.6) + 0.05 * math.sin(a * 5 + 2)
        rs = ((0.86, 0.80), (1.0, 0.86), (0.97, 0.96), (0.80, 1.12), (0.52, 1.265)) if not low else ((0.9, 0.80), (1.0, 0.92), (0.62, 1.22))
        def ps(k, a, i, r):
            q = lip(a) * r[0]; yy = r[1] + (0.05 * math.sin(a * 3 + 1) + 0.035 * math.sin(a * 7)) * (1.0 if i < 2 else 0.4)
            return (math.cos(a) * q, yy, math.sin(a) * q)
        def cs(k, a, i, r): return cm(cmix(SNOWS, SNOWC, (r[1] - 0.8) / 0.45 + 0.9 * nz(math.cos(a) * 3, r[1] * 9, math.sin(a) * 3)), 0.86 + 0.1 * math.sin(a * 6 + r[1] * 14)) if i else cm(SNOWS, 0.6)   # wind ribs
        shell(B, AA, rs, ps, cs, centre=lambda x, z: 1.345 - 0.02 * abs(x), ccol=lambda x, z: SNOWC, rings=1)


model8("lib_perch", ao=0.35, top=0.3, aoz=-0.3)(lambda P: perch8(P))
model8("lib_perch_snow", ao=0.3, top=0.26, aoz=-0.3)(lambda P: perch8(P, True))
model8("lib_perch_storm", ao=0.35, top=0.3, aoz=-0.3)(lambda P: perch8(P, False, (0.72, 0.77, 0.95)))
model8("lib_perch_ember", ao=0.35, top=0.3, aoz=-0.3)(lambda P: perch8(P, False, (1.15, 0.72, 0.58)))


# ==== LUGIA's sea stacks (unit radius at the foot, y 0 = 30 under the water, 1 = the top; drawn x r, y x (h + 30)) =====================
SEA = [hx("#8E8C8A"), hx("#747374"), hx("#A09C96"), hx("#646468")]


def seastack(P, seed, twin):
    B, low = P.B, P.low
    def prof(t):   # a shelf at the water (t ~ .3), the wave-cut notch over it, a bulging head
        return 1.0 - 0.22 * smooth01(0.22, 0.34, t) - 0.2 * smooth01(0.3, 0.4, t) + 0.16 * smooth01(0.42, 0.56, t) - 0.26 * smooth01(0.6, 1.0, t)
    R = Rock(seed, prof, planes=7, layers=6, joints=0 if low else 4, inset=0.07, jdepth=0.13, tones=SEA, und=0.012, lean=0.12, tight=(0.72, 0.98), big=0.2)
    A = R.angs(9 if low else 13)
    lx = 0.16 if twin else -0.1
    def pos(k, a, i, r):
        q = R.rad(a, *r); return (math.cos(a) * q + lx * r[0], R.yy(a, r[0]) if r[0] < 0.99 else 0.985 + 0.015 * math.sin(a * 2 + seed), math.sin(a) * q * (0.8 if twin else 0.92))
    def col(k, a, i, r):
        c = R.colour(a, *r); y = r[0]
        if 0.2 < y < 0.37: c = cmix(c, hx("#2C3430"), 0.6)   # weed and wet rock at the tide line
        if y > 0.55 and r[2] > 0.85: c = cmix(c, hx("#D8D8CE"), 0.55 + 0.4 * nz(a * 3, y * 9, seed))   # guano on the ledges
        return c
    shell(B, A, R.rows(1 if low else 2), pos, col, centre=lambda x, z: 1.0 - 0.02 * abs(x), ccol=lambda x, z: cmix(hx("#B9BAAE"), hx("#6E7458"), 0.5 + nz(x * 5, z * 5, seed)), rings=1)
    if twin:   # the shorter neighbour, joined at the shelf
        R2 = Rock(seed + 40, lambda t: 0.5 - 0.16 * smooth01(0.4, 0.62, t) + 0.08 * smooth01(0.62, 0.8, t) - 0.16 * smooth01(0.8, 1, t), planes=6, layers=4, y0=0.0, y1=0.66, joints=0 if low else 2, inset=0.05, jdepth=0.09, tones=SEA, und=0.01)
        shell(B, R2.angs(7 if low else 12), R2.rows(1 if low else 2), lambda k, a, i, r: (-0.72 + math.cos(a) * R2.rad(a, *r) - 0.1 * r[0], r[0], 0.18 + math.sin(a) * R2.rad(a, *r)), lambda k, a, i, r: cmix(R2.colour(a, *r), hx("#2C3430"), 0.6 if 0.2 < r[0] < 0.37 else 0), centre=lambda x, z: 0.665, ccol=lambda x, z: hx("#B4B4A8"), rings=1)
    if not low:
        rnd = random.Random(SEED + seed)
        for k in range(5):   # blocks on the shelf
            a = rnd.uniform(0, TAU); chunk(B, (math.cos(a) * 0.86, 0.285, math.sin(a) * 0.76), rnd.uniform(0.07, 0.15), SEA[1], rnd, sq=0.45)


model8("lib_seastack_a", ao=0.2, top=0.3, aoz=0.2)(lambda P: seastack(P, 21, False))
model8("lib_seastack_b", ao=0.2, top=0.3, aoz=0.2)(lambda P: seastack(P, 22, True))
model8("lib_seastack_c", ao=0.2, top=0.3, aoz=0.2)(lambda P: seastack(P, 23, False))


# ==== the buttes round the spire (unit radius, y 0..1; drawn x w, y x (h + 6)) =========================================================
MESA = [hx("#A8684A"), hx("#8E5540"), hx("#C08660"), hx("#7A4A3C"), hx("#B67854")]


def mesa(P, seed, long):
    B, low = P.B, P.low
    prof = lambda t: 1.12 - 0.42 * smooth01(0.0, 0.5, t) - 0.03 * smooth01(0.5, 0.56, t) - 0.05 * t   # a wide apron under the cliff
    R = Rock(seed, prof, planes=9, layers=5, joints=0 if low else 6, inset=0.045, jdepth=0.13, tones=MESA, und=0.008, lean=0.03, tight=(0.7, 1.0), big=0.24, dip=0.02)
    A = R.angs(12 if low else 15)
    zf = 0.66 if long else 0.9
    def pos(k, a, i, r):
        q = R.rad(a, *r, bed=0.7); y = R.yy(a, r[0])
        if r[0] < 0.4: q += 0.07 * abs(math.sin(a * 7 + seed)) * (1 - r[0] / 0.4)   # talus fans
        return (math.cos(a) * q, y if r[0] < 0.99 else 0.965 + 0.012 * math.sin(a * 3), math.sin(a) * q * zf)
    def col(k, a, i, r):
        c = R.colour(a, *r)
        if r[0] < 0.36: c = cmix(c, hx("#9A6248"), 0.6)
        if r[0] > 0.96: c = cmix(c, hx("#8A9058"), 0.7)
        return c
    shell(B, A, R.rows(1 if low else 2), pos, col, centre=lambda x, z: 0.985 + 0.02 * nz(x * 3, z * 3, seed), ccol=lambda x, z: cmix(hx("#6E7A44"), hx("#A8875C"), 0.45 + 0.9 * nz(x * 4, z * 4, seed)), rings=1 if low else 2)
    if not low:
        rnd = random.Random(SEED + seed)
        for k in range(6):   # scrub and boulders along the rim
            a = rnd.uniform(0, TAU); q = rnd.uniform(0.2, 0.62); chunk(B, (math.cos(a) * q, 0.99, math.sin(a) * q * zf), rnd.uniform(0.025, 0.06), hx("#5E6E3A") if k % 3 else MESA[2], rnd, sq=0.55)


model8("lib_mesa_a", ao=0.25, top=0.3)(lambda P: mesa(P, 31, False))
model8("lib_mesa_b", ao=0.25, top=0.3)(lambda P: mesa(P, 32, True))


# ==== RAYQUAZA's spire ================================================================================================================
SK1, SK2, SK3, SK4, SKD = hx("#A98C74"), hx("#947862"), hx("#BFA389"), hx("#7C6452"), hx("#4A3B32")
JADE, JADE_LT, JADE_DK = hx("#4E8A66"), hx("#74B08A"), hx("#2F5A44")


def pol(r, a, y): return (math.cos(a) * r, y, math.sin(a) * r)


def arcblock(B, r0, r1, a0, a1, y0, y1, col, q=1, bv=0.25, bottom=False, flag=False):
    """a dressed block on a circle: chamfered top, inside / outside faces, ends (flag = a paving slab: its top and worn edges only)"""
    lt = cm(col, 1.16); A = [a0 + (a1 - a0) * k / q for k in range(q + 1)]
    if flag:
        loft(B, [[pol(r0, a, y0), pol(r0 + bv, a, y1), pol(r1 - bv, a, y1), pol(r1, a, y0)] for a in A], lambda i, j, c: col if j == 1 else lt, 0, closed=False, caps=(False, False)); return
    loft(B, [[pol(r0, a, y0), pol(r0, a, y1 - bv), pol(r0 + bv, a, y1), pol(r1 - bv, a, y1), pol(r1, a, y1 - bv), pol(r1, a, y0)] for a in A],
         lambda i, j, c: lt if j in (1, 3) else col, 0, closed=bottom)


@model8("lib_skycrown", ("B", "T", "E"), ao=0.0, top=0.3)
def skycrown(P):
    B, T, E, low = P.B, P.T, P.E, P.low
    rnd = random.Random(SEED + 41); Y = (0, 1, 0); sg = 16 if low else 26
    # the drum: corbel course, cornice, the floor bed
    turn(B, (0, 0, 0), Y, [(31.0, -16), (33.5, -14.5), (33.5, -12.5), (31.6, -11.8), (31.6, -9.5), (36.0, -7.2), (40.5, -6.2), (40.5, -4.9), (43.4, -4.4), (44.0, -3.6), (44.0, -1.0), (43.2, -0.35)], sg, SK1,
         colf=lambda i, k: cm((SK4, SK3, SK2, SKD, SK4, SK2, SK3, SK4, SK3, SK1 if k % 2 else SK2, SK3)[max(0, i) % 11], 1 + 0.06 * math.sin(k * 2.7)))
    turn(B, (0, 0, 0), Y, [(43.2, -0.35), (0, -0.35)], sg, SKD)
    # paving: ring-laid slabs round a jade dragon eye
    rows = ((8.6, 17.4, 8), (18.0, 27.6, 14), (32.6, 42.9, 22)) if not low else ((8.6, 27.6, 10), (32.6, 42.9, 14))
    for i, (r0, r1, n) in enumerate(rows):
        for s in range(n):
            if not low and i == 2 and s in (5, 6, 14): continue   # broken away: the dark bed shows
            g = 0.32 / r1; o = (i % 2) * 0.5; q = 1 if (low or i < 2) else 2
            c = var(rnd, (SK1, SK2, SK3, SK1)[rnd.randrange(4)], 0.08); y = rnd.uniform(-0.12, 0.0) if not low else 0.0
            arcblock(B, r0, r1, (s + o) / n * TAU + g, (s + 1 + o) / n * TAU - g, -0.35, y, c, q, 0.3, flag=True)
    n = 12 if low else 28
    for s in range(n): arcblock(B, 28.2, 32.0, s / n * TAU + 0.006, (s + 1) / n * TAU - 0.006, -0.35, 0.02, JADE_DK if s % 2 else JADE, 1, 0.25, flag=True)
    turn(T, (0, 0, 0), Y, [(8.2, -0.3), (8.2, 0.1), (6.9, 0.16), (6.7, 0.0), (3.6, 0.0), (3.2, 0.2), (0, 0.26)], 12 if low else 24, JADE, colf=lambda i, k: (JADE_DK, JADE_LT, JADE_DK, SK3 if k % 2 else JADE, JADE_LT, JADE_LT)[max(0, i) % 6])
    # the parapet: eight carved posts (two snapped), low walls between, gaps where the grapples tore it
    for k in range(1, 9):
        a = k / 8 * TAU; c = pol(40, a, 0); h = (13.5, 14.2, 7.0, 13.8, 14.0, 13.2, 8.8, 14.4)[k - 1]; snap = h < 10
        turn(B, (c[0], 0, c[2]), Y, [(3.3, -0.3), (3.3, 1.2), (2.45, 2.1), (2.3, h - 2.4 if not snap else h - 0.6)], 5 if low else 6, SK1, colf=lambda i, k: (SK2, SK3, SK1)[max(0, i) % 3], cap1=snap)
        if snap:
            chunk(B, pol(39.6, a, h - 0.2), 2.1, SK2, rnd, sq=0.55)
            if not low: chunk(B, pol(34.5, a + 0.12, 1.0), 2.3, SK3, rnd, sq=0.8); chunk(B, pol(36.0, a + 0.24, 0.6), 1.2, SK2, rnd)
        else:
            turn(B, (c[0], 0, c[2]), Y, [(2.3, h - 2.4), (2.9, h - 1.9), (2.9, h - 1.0), (3.4, h - 0.2), (3.4, h + 0.5), (1.6, h + 1.9), (0, h + 2.6)] if not low else [(2.3, h - 2.4), (3.4, h - 0.6), (3.4, h + 0.5), (0, h + 2.6)], 5 if low else 6, SK3, colf=lambda i, k: ((JADE_DK, JADE, SK3, SK2, SK3, SK1) if not low else (JADE, SK2, SK3))[max(0, i) % (3 if low else 6)])
        if k not in (2, 3, 6):   # the wall to the next post: moulded, pierced by slots
            a0, a1 = a + 0.075, a + TAU / 8 - 0.075; q = 2 if low else 3
            arcblock(B, 38.8, 41.2, a0, a1, -0.3, 1.3, SK2, q, 0.2)
            for j in range(2 if low else 5):
                b = a0 + (j + 0.5) / (2 if low else 5) * (a1 - a0); arcblock(B, 39.1, 40.9, b - 0.026, b + 0.026, 1.3, 4.6, SK1, 1, 0.05)
            arcblock(B, 38.6, 41.4, a0, a1, 4.6, 6.0, SK3, q, 0.35, bottom=True)
        elif not low:   # rubble where the wall fell
            for j in range(4): chunk(B, pol(rnd.uniform(38, 41.5), a + rnd.uniform(0.15, 0.65), 0.5), rnd.uniform(0.7, 1.9), (SK1, SK2, SK3)[j % 3], rnd)
    # the two arches (one whole, one broken): coursed legs, voussoirs, a jade keystone
    for m, a in enumerate((0.6, 3.2)):
        cx, cz = math.cos(a) * 38, math.sin(a) * 38; tx, tz = -math.sin(a), math.cos(a); nx, nz_ = math.cos(a), math.sin(a)
        def pt(s, y, d): return (cx + tx * s + nx * d, y, cz + tz * s + nz_ * d)
        def blk(s0, s1, y0, y1, d, col):
            hexa(B, [pt(s0, y0, -d), pt(s1, y0, -d), pt(s1, y0, d), pt(s0, y0, d), pt(s0, y1, -d), pt(s1, y1, -d), pt(s1, y1, d), pt(s0, y1, d)], col, 0)
        for sd in (-1, 1):
            hh = 17 if (m == 0 or sd < 0) else 9; ny = 3 if low else 5
            s0, s1 = sorted((sd * 6.2, sd * 10.0))
            blk(s0 - 0.6, s1 + 0.6, 0, 2.2, 2.9, SK2)
            for j in range(ny):
                y0 = 2.2 + (hh - 2.2) * j / ny; jj = 0.18 * ((j % 2) * 2 - 1); blk(s0 + jj, s1 + jj, y0 + 0.08, 2.2 + (hh - 2.2) * (j + 1) / ny, 2.2 + 0.12 * (j % 2), var(rnd, SK1 if j % 2 else SK3))
            if hh == 17: blk(s0 - 0.5, s1 + 0.5, 17, 18.4, 2.7, SK3)
            else: chunk(B, pt(sd * 8, 9.3, 0), 2.2, SK2, rnd, sq=0.6)
        nv = 5 if low else 9
        for j in range(nv):
            if m == 1 and j > nv * 0.38: break   # the broken one stops short
            b0, b1 = math.pi * j / nv + 0.012, math.pi * (j + 1) / nv - 0.012; key = j == nv // 2
            ri, ro = 6.4, 9.8 + (1.1 if key else 0.25 * (j % 2)); d = 2.7 if key else 2.2
            q = [(-math.cos(b) * r, 18.4 + math.sin(b) * r * 0.86) for b, r in ((b0, ri), (b1, ri), (b1, ro), (b0, ro))]
            hexa(T if key else B, [pt(s, y, -d) for s, y in q] + [pt(s, y, d) for s, y in q], JADE if key else var(rnd, SK1 if j % 2 else SK3), 0)
    # the hunters' winch shackles where their lines hook on
    for k in range(1, 5):
        a = k / 4 * TAU + 0.3; p = pol(43.2, a, 0); d = (math.cos(a), 0, math.sin(a))
        hexa(T, [tuple(Vector(pol(r, a + s, y))) for y in (-3.4, 1.2) for r, s in ((40.2, -0.045), (45.0, -0.045), (45.0, 0.045), (40.2, 0.045))], GUN_DK, 0)
        turn(T, (p[0], 1.2, p[2]), Y, [(1.7, 0), (1.7, 0.5), (1.1, 0.8), (1.1, 2.2), (1.7, 2.4), (1.7, 2.8)], 5 if low else 8, GUN, colf=lambda i, k: (GUN_LT, HAZ, STEEL, GUN, GUN_LT)[max(0, i) % 5], cap1=True)
        if not low: pipe(T, [pol(45, a, -0.5), pol(47.2, a, -1.2), pol(47.6, a, -2.6), pol(45, a, -2.8)], [0.35] * 4, 5, STEEL, 0)
    # the lit ring in the jade band + the eye
    turn(E, (0, 0, 0), Y, [(30.7, 0.06), (30.7, 0.5), (29.5, 0.5), (29.5, 0.06)], 24 if low else 32, (0.6, 1.0, 0.7, 1))
    turn(E, (0, 0, 0), Y, [(5.6, 0.02), (5.6, 0.12), (4.7, 0.12), (4.7, 0.02)], 12 if low else 24, (0.6, 1.0, 0.7, 1))


@model8("lib_skytier", ao=0.25, top=0.2)
def skytier(P):
    """one tier of the pillar, 90 tall: r 30 at the foot; the moulded cornice is the old 33-unit collar"""
    B, low = P.B, P.low
    Y = (0, 1, 0); np_ = 6 if low else 8; per = 3 if low else 4; sg = np_ * per
    pil = lambda k: 1.045 if (k % per) in ((0, 1, 2) if not low else (0, 1)) else 1.0   # broad pilasters
    c0 = lambda c: (lambda i, k: cm(c[max(0, i) % len(c)], (1.06 if pil(k) > 1 else 0.9) * (1 + 0.05 * math.sin(k * 5.1 + i))))
    turn(B, (0, 0, 0), Y, [(32.6, 0), (32.6, 4.5), (31.2, 6.5)], sg // 2, SK2, colf=lambda i, k: (SK2, SK3)[max(0, i) % 2])
    hs = [6.5, 22, 38, 54, 69] if not low else [6.5, 40, 69]
    for j in range(len(hs) - 1):   # courses: a dark joint between, each a hair off the next
        r = 29.8 - 0.25 * j
        turn(B, (0, 0, 0), Y, [(r - 0.7, hs[j]), (r, hs[j] + 0.9), (r - 0.15, hs[j + 1])], sg, SK1, colf=c0((SKD, SK1 if j % 2 else SK2)), rf=pil)
    turn(B, (0, 0, 0), Y, [(28.8, 69), (30.9, 70), (30.9, 71.2), (29.6, 71.8), (29.6, 80.0), (31.2, 80.8), (31.2, 82.0), (33.0, 84.0), (33.0, 90.0), (28, 90.0)], sg // 2, SK3, colf=lambda i, k: (SK4, SK3, SK4, JADE_DK if k % 2 else SKD, SK3, SK4, SK2, SK3 if k % 4 else SK1, SK2)[max(0, i) % 9])
    if not low:   # the band's cloud scrolls
        for k in range(8):
            a = (k + 0.25) / 8 * TAU
            turn(B, pol(29.4, a, 75.9), pol(1, a, 0), [(2.6, 0), (2.6, 0.9), (1.4, 1.2), (1.1, 0.6)], 8, SK3, colf=lambda i, k: (SK2, SK3, SKD)[max(0, i) % 3], cap1=True)


@model8("lib_skyserpent", ao=0.0, top=0.28)
def skyserpent(P):
    """the carved serpent: five half turns up the pillar (the old path), a ridge of plates, belly bands, the head under the crown"""
    B, low = P.B, P.low
    vc = B.__dict__.setdefault("vcol", {}); n = 34 if low else 72; m = 5 if low else 6
    t0 = 0.52   # (below that it is under the cloud sea)
    def path(t): r = 32.6 - t * 3.0; a = t * 5 * math.pi; return Vector((math.cos(a) * r, -120 + t * 322, math.sin(a) * r))
    prev = None
    for i in range(n + 1):
        t = t0 + (0.985 - t0) * i / n; p = path(t); f = (path(t + 0.004) - path(t - 0.004)).normalized()
        o = Vector((p.x, 0, p.z)).normalized(); s = f.cross(o).normalized(); o = s.cross(f)
        w = 3.7 * (0.5 + 0.5 * smooth01(t0 - 0.02, t0 + 0.1, t)) * (1 - 0.35 * smooth01(0.93, 0.985, t)) * (1 + (0.05 if i % 2 else -0.03))
        cur = []
        for k in range(m):
            b = -math.pi * 0.62 + k / (m - 1) * math.pi * 1.24
            v = B.bm.verts.new(M(*(p + o * (math.cos(b) * w - 1.0) + s * math.sin(b) * w)))
            kk = abs(b) / (math.pi * 0.62); vc[v] = cm(cmix(JADE_LT if i % 2 else JADE, SK3 if kk > 0.7 else JADE_DK, smooth01(0.35, 0.95, kk)), 1.05 if i % 2 else 0.78); cur.append(v)
        if prev:
            for k in range(m - 1):
                fc = B.bm.faces.new((prev[k], prev[k + 1], cur[k + 1], cur[k])); B.tag([fc], JADE, 0); fc.smooth = True
        prev = cur
        if not low and i % 3 == 1 and i < n - 5:   # dorsal plates
            q = p + o * (w - 1.2); triprism(B, tuple(q - f * 1.7), tuple(q + f * 1.5), tuple(q + o * 3.0 - f * 1.6), tuple(s * 0.7 - s * 0.35), JADE_LT if i % 2 else JADE, 0)
    # the head: skull wedge, brow horns, open jaw, whiskers
    t = 0.985; p = path(t); f = (path(t) - path(t - 0.01)).normalized(); o = Vector((p.x, 0, p.z)).normalized(); s = f.cross(o).normalized(); o = s.cross(f)
    def h(a, b, c): return tuple(p + f * a + o * b + s * c)
    loft(B, [[h(-2, -1, -2.6), h(-2, 3.4, -2.0), h(-2, 3.4, 2.0), h(-2, -1, 2.6)], [h(2.5, -0.8, -3.6), h(2.5, 4.6, -2.4), h(2.5, 4.6, 2.4), h(2.5, -0.8, 3.6)], [h(6.5, 1.0, -2.4), h(6.5, 4.0, -1.6), h(6.5, 4.0, 1.6), h(6.5, 1.0, 2.4)], [h(10.5, 1.4, -1.5), h(10.5, 3.2, -1.0), h(10.5, 3.2, 1.0), h(10.5, 1.4, 1.5)]], lambda i, j, c: (JADE_LT, JADE, JADE_LT, JADE_DK)[max(j, 0)], 0)
    loft(B, [[h(1.5, -1.6, -2.4), h(1.5, -0.4, -2.4), h(1.5, -0.4, 2.4), h(1.5, -1.6, 2.4)], [h(8.6, -1.0, -1.1), h(8.6, -0.2, -1.1), h(8.6, -0.2, 1.1), h(8.6, -1.0, 1.1)]], lambda i, j, c: JADE_DK, 0)
    for sd in (-1, 1):
        pipe(B, [h(0.5, 4.0, sd * 1.8), h(-3.0, 6.2, sd * 2.8), h(-6.5, 6.6, sd * 3.2)], [0.9, 0.6, 0.12], 4 if low else 6, SK3, 0)
        if not low:
            pipe(B, [h(9.0, 2.0, sd * 1.4), h(10.0, 3.6, sd * 4.0), h(7.0, 4.2, sd * 6.5)], [0.35, 0.28, 0.1], 5, SK3, 0)
            chunk(B, h(4.4, 4.2, sd * 1.9), 0.75, hx("#E8C060"), random.Random(5), sq=1.0, smooth=True)


# ==== DEOXYS' meteorite (unit: radius 1, top 0.94) and the violet crystals ============================================================
@model8("lib_meteor", ("B", "E"), ao=0.35, top=0.3, aoz=-0.4)
def meteor(P):
    B, E, low = P.B, P.E, P.low
    rnd = random.Random(SEED + 51); vc = B.__dict__.setdefault("vcol", {})
    C1, C2, C3 = hx("#6E5A72"), hx("#473A50"), hx("#94808E")
    ret = bmesh.ops.create_icosphere(B.bm, subdivisions=3 if low else 4, radius=1.0); vs = ret["verts"]
    pits = [(Vector((rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.uniform(-0.2, 1.0))).normalized(), rnd.uniform(0.16, 0.36)) for _ in range(12 if low else 34)]
    cuts = [(Vector((math.cos(a), math.sin(a), rnd.uniform(-0.1, 0.5))).normalized(), rnd.uniform(0.84, 0.95)) for a in [i / 5 * TAU + rnd.uniform(-0.4, 0.4) for i in range(5)]]
    cr = [(Vector((rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.gauss(0, 0.7))).normalized(), rnd.uniform(-0.3, 0.3)) for _ in range(4)]   # split planes (great cracks)
    def seam(d):
        q = 9.0
        for n, o in cr: q = min(q, abs(d.dot(n) - o + 0.10 * nz(d.x * 3, d.y * 3, d.z * 3 + n.x * 9)))
        return q
    for v in vs:
        d = v.co.normalized(); r = 1.0 + 0.07 * nz(d.x * 1.8 + 4, d.y * 1.8, d.z * 1.8); shade = 1.0; p = d * r
        for n, q in cuts:
            h = p.dot(n)
            if h > q: p = p - n * (h - q) * 0.9
        for n, w in pits:   # thumb prints: smooth scoops with raised rims
            a = d.angle(n, 0) / w
            if a < 1.25: dd = (-0.30 * w * (1 - a * a) if a < 1 else 0.05 * w * (1 - abs(a - 1.1) / 0.15 if abs(a - 1.1) < 0.15 else 0)); p += d * dd; shade *= 0.72 + 0.3 * min(1, a) if a < 1 else 1.12
        s = seam(d)
        if s < 0.05: p -= d * 0.055 * (1 - s / 0.05); shade *= 0.45
        if p.length > 1.0: p *= 1.0 / p.length
        if p.z > 0.94: p.z = 0.94
        v.co = p; vc[v] = cm(cmix(C2, C1, 0.5 + 0.9 * nz(d.x * 3, d.y * 3, d.z * 3)) if nz(d.x * 6, d.y * 6, d.z * 6) < 0.28 else C3, shade)
    fs = list({f for v in vs for f in v.link_faces}); B.tag(fs, C1, 0)
    for f in fs: f.smooth = True
    # the seams' glow: thin strips laid in the cracks (upper half)
    m = 14 if low else 40
    for n, o in cr:
        u = n.orthogonal().normalized(); w = n.cross(u); last = None
        for k in range(m + 1):
            a = k / m * TAU; d = (n * o + (u * math.cos(a) + w * math.sin(a)) * math.sqrt(1 - o * o)).normalized()
            for _ in range(2): d = (d - n * (d.dot(n) - o + 0.10 * nz(d.x * 3, d.y * 3, d.z * 3 + n.x * 9))).normalized()
            r = 0.955
            for nn, q in cuts:
                h = d.dot(nn) * r
                if h > q: r *= (q / h) ** 0.9
            wd = 0.012 * max(0.0, 0.4 + nz(k * 0.7, o * 9, 2) * 1.6) if d.z > -0.2 else 0
            cur = (d * r - n * wd, d * r + n * wd, wd)
            if last and (last[2] > 0.002 or cur[2] > 0.002):
                f = E.bm.faces.new([E.bm.verts.new(x) for x in (last[0], last[1], cur[1], cur[0])]); E.tag([f], (0.95, 0.42, 1.0, 1) if k % 3 else (1.0, 0.7, 1.0, 1), 0); f.smooth = False
            last = cur


def starshard(P, seed, count):
    B, low = P.B, P.low
    rnd = random.Random(SEED + seed)
    C = (hx("#C060F0"), hx("#8A34C8"), hx("#E29CFF"), hx("#6A249C"), hx("#A848E0"), hx("#F0C8FF"))
    def cry(base, d, L, r):
        d, u, w = basis(d); o = Vector(base); s = 5 if low else 6; tw = rnd.uniform(0, 1); tip = o + d * L + u * r * 0.25
        R0 = [o + (u * math.cos(k / s * TAU + tw) + w * math.sin(k / s * TAU + tw)) * r * 0.72 for k in range(s)]
        R1 = [o + d * L * rnd.uniform(0.5, 0.62) + (u * math.cos(k / s * TAU + tw) + w * math.sin(k / s * TAU + tw)) * r for k in range(s)]
        for k in range(s):
            k1 = (k + 1) % s; c = C[k % 6]
            for q, cc in (((R0[k], R0[k1], R1[k1], R1[k]), c), ((R1[k], R1[k1], tip), cm(C[(k + 2) % 6], 1.1))):
                f = B.bm.faces.new([B.bm.verts.new(M(*p)) for p in q]); f.normal_update(); cen = sum((Vector(p) for p in q), Vector()) / len(q) - (o + d * L * 0.4)
                if f.normal.dot(M(*cen)) < 0: f.normal_flip()
                B.tag([f], cc, 0); f.smooth = False; B.__dict__.setdefault("known", set()).add(f)
    cry((0, -0.08, 0), (0.05, 1, 0.03), 1.08, 0.135)
    for k in range(1 if low else count):
        a = k / count * TAU + rnd.uniform(-0.4, 0.4); cry((math.cos(a) * 0.09, -0.06, math.sin(a) * 0.09), (math.cos(a) * 0.55, 1, math.sin(a) * 0.55), rnd.uniform(0.32, 0.62), rnd.uniform(0.05, 0.085))


model8("lib_starshard_a", ao=0.35, top=0.1, bounce=0.3)(lambda P: starshard(P, 55, 3))
model8("lib_starshard_b", ao=0.35, top=0.1, bounce=0.3)(lambda P: starshard(P, 56, 4))


# ==== the observatory (origin on the drum's axis at the ground; the slot looks along -z) =================================================
OW, OW2, OW3, OWD, COP, COP2 = hx("#A8A8B4"), hx("#9494A2"), hx("#C0C0CA"), hx("#4C4C58"), hx("#8890A8"), hx("#747C96")


@model8("lib_obsdome", ("B", "T", "E"), ao=0.15, top=0.3)
def obsdome(P):
    B, T, E, low = P.B, P.T, P.E, P.low
    Y = (0, 1, 0); sg = 14 if low else 24
    dprof = [(97.5, 0), (97.5, 1.5), (93.6, 3.2), (93.6, 18.5), (95.2, 19.2), (95.2, 20.6), (97.6, 21.6), (97.6, 24.0), (92.5, 24.0)] if not low else [(97.5, 0), (94.0, 3.0), (94.0, 19.5), (97.6, 21.6), (97.6, 24.0), (92.5, 24.0)]
    turn(B, (0, 0, 0), Y, dprof, sg, OW, colf=lambda i, k: ((OW2, OW3, OW if k % 2 else OW2, OW3, OWD, OW3, OW, OW2) if not low else (OW3, OW if k % 2 else OW2, OWD, OW, OW2))[max(0, i) % (5 if low else 8)])
    if not low:
        for k in range(12):   # pilasters + round windows on the side that is seen (toward -z)
            a = -math.pi / 2 + (k - 5.5) * 0.17
            if abs(k - 5.5) < 0.8: continue
            arcblock(B, 93.0, 95.6, a - 0.014, a + 0.014, 3.1, 19.0, OW3, 1, 0.3)
            if k % 2: turn(E, pol(93.7, a + 0.085, 11.5), pol(1, a + 0.085, 0), [(3.0, 0), (0, 0.2)], 8, hx("#FFD890")); turn(B, pol(93.4, a + 0.085, 11.5), pol(1, a + 0.085, 0), [(4.0, 0), (4.0, 0.9), (3.0, 0.2)], 8, OWD, colf=lambda i, k: (OW2, OW3)[max(0, i) % 2])
    # the double door at the head of the steps
    mbox(B, -9, 0, -97.4, 9, 19, -92, OWD, 0); mbox(E, -7.2, 15.4, -97.6, 7.2, 17.4, -97.3, hx("#FFD890"), 0)
    for sd in (-1, 1): mbox(B, min(sd * 0.3, sd * 7.4), 0.4, -98.0, max(sd * 0.3, sd * 7.4), 14.6, -97.2, COP2, 0)
    # the dome: standing-seam panels between ribs, open from the rim to past the crown; the shutter halves drawn aside
    R = 92.0; half = 11.0; vc = B.__dict__.setdefault("vcol", {}); nr = 5 if low else 6
    def dp(phi, th, r=R): return (math.sin(th) * math.cos(phi) * r, 24 + math.sin(phi) * r, -math.cos(th) * math.cos(phi) * r)
    ns = 12 if low else 24
    phis = [k / nr * math.pi / 2 * 0.985 for k in range(nr + 1)]
    def edge(phi): c = math.cos(phi) * R; return math.asin(min(1.0, half / c)) if c > half else math.pi / 2
    vs = []
    for i, ph in enumerate(phis):
        e = edge(ph); row = []
        for k in range(ns + 1):
            u = k / ns; th = e + (TAU - 2 * e) * u; v = B.bm.verts.new(M(*dp(ph, th))); vc[v] = cm(COP if k % 2 else COP2, (1.06 if i % 2 else 0.94) * (1 + 0.05 * nz(k * 0.9, i * 1.3, 2))); row.append(v)
        vs.append(row)
    for i in range(nr):
        for k in range(ns): f = B.bm.faces.new((vs[i][k], vs[i][k + 1], vs[i + 1][k + 1], vs[i + 1][k])); B.tag([f], COP, 0); f.smooth = True
    ribs = 12
    for j in range(ribs):   # ribs: thin raised straps (the far side carries none)
        u = (j + 0.5) / ribs
        if abs(u - 0.5) < (0.3 if low else 0.17): continue
        P2 = [dp(ph, edge(ph) + (TAU - 2 * edge(ph)) * u, R + 0.5) for ph in phis[:-1]]
        pipe(T, P2, [1.0] * len(P2), 3, OW3, 0, cap=False)
    # the slot: cheeks, sill, the dark inside, the shutter halves on their rails
    q = 5 if low else 9; PH = [0.02 + k / q * 1.72 for k in range(q + 1)]
    def sp(ph, x, r): c = math.cos(ph); rr = math.sqrt(max(0.0, r * r - x * x)); return (x, 24 + math.sin(ph) * rr, -c * rr)
    for sd in (-1, 1):
        loft(T, [[sp(ph, sd * 11.0, R - 5), sp(ph, sd * 11.0, R + 2.4), sp(ph, sd * 13.4, R + 2.4), sp(ph, sd * 13.4, R - 0.6)] for ph in PH], lambda i, j, c: (OWD, OW3, OW, OW2)[max(j, 0)], 0, closed=False, caps=(True, True))
        loft(T, [[sp(ph, sd * 13.6, R + 0.8), sp(ph, sd * 14.6, R + 3.4), sp(ph, sd * 23.0, R + 3.0), sp(ph, sd * 24.0, R + 0.2)] for ph in PH], lambda i, j, c: (OW2, COP if i % 2 else OW, OWD)[max(j, 0) % 3], 0, closed=False, caps=(True, True))
    loft(T, [[sp(ph, -11, R - 5.5), sp(ph, 11, R - 5.5)] for ph in PH], lambda i, j, c: hx("#15151E"), 0, closed=False, caps=(False, False))
    # the great telescope looking out of the slot: fork, tube with rings, lens
    o, d = Vector((0, 46, -56)), Vector((0, 0.72, -0.69))
    turn(T, o, d, [(6.6, -8), (6.6, 34), (7.6, 34.5), (7.6, 37), (6.9, 37.4), (6.9, 47), (8.2, 47.5), (8.2, 51), (7.0, 51), (6.6, 48.5)], 7 if low else 11, OW3, colf=lambda i, k: (OW3, BRASS_DK, BRASS, BRASS_DK, OW3, BRASS_DK, BRASS, OWD, OWD)[max(0, i) % 9])
    turn(E, o, d, [(6.6, 48.6), (4.0, 49.4), (0, 49.7)], 9 if low else 18, hx("#3C5C9C"), colf=lambda i, k: (hx("#28407C"), hx("#6A90D8"))[max(0, i) % 2])
    # warm light from inside along the sill, the drum's lamp line
    mbox(E, -10.4, 25.2, -89.5, 10.4, 26.6, -88.9, hx("#FFC878"), 0)
    turn(E, (0, 0, 0), Y, [(97.75, 22.1), (97.75, 23.3)], sg, hx("#FFF0A8"))


@model8("lib_obsrail", ao=0.2, top=0.3)
def obsrail(P):
    """28 units of railing along x (posts at 0 and 14; y 0 .. 9.5): turned posts, two rails"""
    B, low = P.B, P.low; Y = (0, 1, 0)
    for x in (0.0, 14.0):
        turn(B, (x, 0, 0), Y, [(1.5, 0), (1.4, 1.0), (0.85, 1.4), (1.2, 4.4), (0.75, 5.0), (0.75, 8.1)] if not low else [(1.2, 0), (0.8, 8.1)], 3 if low else 4, OW2, colf=lambda i, k: (OW2, OW3, OW2, OW3, OW2)[max(0, i) % 5])
    prof = [(-1.1, 8.1), (-1.3, 8.7), (-0.8, 9.5), (0.8, 9.5), (1.3, 8.7), (1.1, 8.1)] if not low else [(-1.1, 8.1), (-1.0, 9.5), (1.0, 9.5), (1.1, 8.1)]
    loft(B, [[(x, y, z) for z, y in prof] for x in (0.0, 28.0)], lambda i, j, c: OW3 if (j == (2 if not low else 1)) else OW, 0, caps=(False, False))
    pipe(B, [(0, 4.6, 0), (28, 4.6, 0)], [0.42, 0.42], 3 if low else 4, OW2, 0, cap=False)


# ==== LATIOS' broken freighter (the old kit's frame: length 330 x 40, x along the hull, y 0 = the water line) ============================
HUL, HUL2, HUL3, BOOT, BOOT2, DKC, DK2 = hx("#5E4038"), hx("#4C342E"), hx("#6E4C40"), hx("#7A3226"), hx("#5E281F"), hx("#7A6E60"), hx("#665B50")
RU1, RU2, HW, HW2 = hx("#8A4A28"), hx("#A86034"), hx("#A8A094"), hx("#8E877C")


def pane(B, pts, n, col):
    """a window pane: one quad facing n"""
    f = B.bm.faces.new([B.bm.verts.new(M(*p)) for p in pts]); f.normal_update()
    if f.normal.dot(M(*n)) < 0: f.normal_flip()
    B.tag([f], col, 0); f.smooth = False; B.__dict__.setdefault("known", set()).add(f)


def freighter(P, part):
    B, T, E, low = P.B, P.T, P.E, P.low
    rnd = random.Random(SEED + (71 if part == "stern" else 72)); vc = B.__dict__.setdefault("vcol", {})
    L, W2, t0, t1 = 330.0, 20.0, (0.0 if part == "stern" else 0.55), (0.55 if part == "stern" else 1.0)
    X0 = -L / 2 + L * (t0 + t1) / 2   # the piece's own middle (the old recentring)
    ns = (7 if low else 20); cutend = part == "stern"
    lv = (0.0, 0.42, 0.52, 0.66, 0.82, 0.93, 1.0) if not low else (0.0, 0.45, 0.6, 1.0)   # keel .. sheer
    def beam(t): return W2 * (0.82 + 0.18 * smooth01(0, 0.28, t)) * (max(0.0, math.cos((t - 0.62) / 0.38 * math.pi / 2)) ** 0.7 if t > 0.62 else 1.0)
    def sheer(t): return 14 + 4 * t * t + (2.6 * smooth01(0.83, 0.86, t)) - 0.0
    def keel(t): return -12 * (1 - 0.8 * smooth01(0.74, 1.0, t)) * (1 - 0.35 * smooth01(0.1, 0.0, t))
    def sec(t, q):   # q 0..1 from keel to rail -> half width, height
        ky, sy = keel(t), sheer(t); y = ky + (sy - ky) * q; w = beam(t)
        bil = min(1.0, (q / 0.42)) ** 0.42 if q < 0.42 else 1.0
        fl = 1.0 - 0.5 * smooth01(0.72, 1.0, t) * (1 - q) - 0.25 * smooth01(0.08, 0, t) * max(0, 0.5 - q) * 2
        return max(0.25, w * bil * fl), y
    def jag(k, q):   # the torn edge
        return (6.5 * nz(q * 4.3 + k * 7, 3, part == "stern") + 3.2 * (1 if int(q * 9 + k * 3) % 2 else -1)) if True else 0
    rows = {}
    for sd in (-1, 1):
        prev = None
        for i in range(ns + 1):
            u = i / ns; t = t0 + (t1 - t0) * u; cur = []
            for j, q in enumerate(lv):
                w, y = sec(t, q); x = -L / 2 + L * t - X0
                torn = (cutend and i == ns) or (not cutend and i == 0)
                if torn: x += jag(sd, q); w *= 0.985;
                elif (cutend and i == ns - 1) or (not cutend and i == 1): w *= 1.01
                v = B.bm.verts.new(M(x, y, sd * w))
                c = (HUL if i % 2 else HUL2) if y > 0.6 else BOOT
                k = 1 + 0.12 * nz(x * 0.06, y * 0.35, sd * 3)
                st = nz(x * 0.23 + sd * 5, 0.4, y * 0.02)
                if y > 0.6 and st > 0.18: c = cmix(c, RU2, 0.75 * (0.35 + 0.65 * q))   # rust weeping from the scuppers
                if nz(x * 0.05, y * 0.12, 7 + sd) > 0.25: c = cmix(c, RU1, 0.55)
                if torn: c = cmix(c, RU2, 0.6); k *= 0.8
                if abs(y) < 0.8 and not low: c = cmix(c, hx("#3A4438"), 0.6)
                vc[v] = cm(c, k); cur.append(v)
            if prev:
                for j in range(len(lv) - 1):
                    f = B.bm.faces.new((prev[j], prev[j + 1], cur[j + 1], cur[j])); B.tag([f], HUL, 0); f.smooth = True
            prev = cur; rows[(sd, i)] = cur
    # the transom / the closed bow are the hull's own ends; the break: decks, ribs and bulkhead plates inside the tear
    xb = (-L / 2 + L * (t1 if cutend else t0)) - X0; dirx = -1 if cutend else 1; tb = t1 if cutend else t0
    def inside(xoff, q, s): w, y = sec(tb, q); return (xb + dirx * xoff, y, s * w * 0.95)
    f = B.bm.faces.new([B.bm.verts.new(M(*inside(9, q, s))) for s, qs in ((-1, lv), (1, tuple(reversed(lv)))) for q in qs if q > 0.02 or s < 0]); B.tag([f], hx("#231A18"), 0); f.smooth = False
    for q, c in ((0.98, DKC), (0.72, HUL3), (0.46, RU1)):   # three decks end in torn plate
        w, y = sec(tb, q); n = 4 if low else 7; w *= 0.96
        for k in range(n):
            z0, z1 = -w + 2 * w * k / n, -w + 2 * w * (k + 1) / n; r = rnd.uniform(-1.5, 5.5) if q < 0.9 else rnd.uniform(-0.5, 3.0)
            hexa(B, [(xb + dirx * 10, y - 0.35, z0), (xb - dirx * r, y - 0.35 - rnd.uniform(0, 1.2), z0 + 0.3), (xb - dirx * (r - rnd.uniform(0, 2)), y - 0.35, z1 - 0.3), (xb + dirx * 10, y - 0.35, z1), (xb + dirx * 10, y + 0.35, z0), (xb - dirx * r, y + 0.2, z0 + 0.3), (xb - dirx * r, y + 0.35, z1 - 0.3), (xb + dirx * 10, y + 0.35, z1)], var(rnd, c, 0.15), 0)
    if not low:
        for k in range(3):   # bare frames
            x = 1.0 + k * 2.4
            for s in (-1, 1): pipe(B, [inside(x, q, s * 0.985) for q in (0.12, 0.42, 0.7, 0.97)], [0.42] * 4, 4, RU1 if k % 2 else HUL3, 0, cap=False)
        for k in range(4):   # hanging pipes and cable
            z = rnd.uniform(-14, 14); y = sec(tb, rnd.choice((0.7, 0.45)))[1]; pipe(B, [(xb + dirx * 6, y - 0.8, z), (xb - dirx * 1.5, y - 1.0, z), (xb - dirx * rnd.uniform(3, 6), y - rnd.uniform(3, 7), z + rnd.uniform(-1, 1))], [0.3, 0.28, 0.22], 4, HW2 if k % 2 else GUN_DK, 0)
    # the deck, a little under the rail (the bulwark), caprail and plate strakes
    dk = []
    for i in range(ns + 1):
        t = t0 + (t1 - t0) * i / ns; w, y = sec(t, 1.0); x = -L / 2 + L * t - X0
        if (cutend and i == ns) or (not cutend and i == 0): x += dirx * 7
        dk.append([(x, y - 1.6, -w * 0.98), (x, y - 1.5, 0), (x, y - 1.6, w * 0.98)])
    loft(B, dk, lambda i, j, c: var(rnd, DKC if i % 2 else DK2, 0.05), 0, closed=False, caps=(False, False))
    for sd in (-1, 1):
        pts = [tuple(sec(t0 + (t1 - t0) * i / ns, 1.0)) for i in range(ns + 1)]
        q = [(-L / 2 + L * (t0 + (t1 - t0) * i / ns) - X0, y + 0.1, sd * w) for i, (w, y) in enumerate(pts)][(1 if not cutend else 0):(ns if cutend else ns + 1)]
        pipe(T, q, [0.55] * len(q), 3 if low else 4, HW2, 0, cap=False)
        if not low:   # a rubbing strake + portholes
            q2 = [(-L / 2 + L * (t0 + (t1 - t0) * i / ns) - X0, sec(t0 + (t1 - t0) * i / ns, 0.82)[1], sd * (sec(t0 + (t1 - t0) * i / ns, 0.82)[0] + 0.15)) for i in range(1 if not cutend else 0, ns if cutend else ns - 1)]
            pipe(T, q2, [0.5] * len(q2), 4, HUL3, 0, cap=False)
            for k in range(6 if cutend else 3):
                t = (0.03 + k * 0.026) if cutend else (0.85 + k * 0.026); w, y = sec(t, 0.9); turn(T, (-L / 2 + L * t - X0, y, sd * (w - 0.1)), (0, 0, sd), [(1.05, 0.05), (0.7, 0.35), (0.0, 0.2)], 7, HW2, colf=lambda i, k: (HW, hx("#141418"))[max(0, i) % 2])
    dy = lambda t: sheer(t) - 1.55
    def hatch(t, l, w, open_):
        x = -L / 2 + L * t - X0; y = dy(t)
        mbox(T, x - l, y, -w, x + l, y + 2.6, w, HUL3, 0)
        if open_: mbox(T, x - l + 1, y + 2.3, -w + 1, x + l - 1, y + 2.7, w - 1, hx("#17120F"), 0); slab(T, (x - l, y + 2.7, w), (x + l * 0.7, y + 2.7, w), (x + l * 0.6, y + 4.0, w + 9), (x - l * 0.9, y + 3.0, w + 9), (0, 1, 0.1), 0.6, DK2, 0)
        else:
            m = 2 if low else 5
            for k in range(m): mbox(T, x - l + 2 * l * k / m + 0.2, y + 2.6, -w + 0.4, x - l + 2 * l * (k + 1) / m - 0.2, y + 3.4, w - 0.4, DKC if k % 2 else DK2, 0)
    def derrick(t, side, broken):
        x = -L / 2 + L * t - X0; y = dy(t); H = 26
        turn(T, (x, y, 0), (0, 1, 0), [(2.4, 0), (2.4, 2.2), (1.3, 2.8), (1.0, H * (0.55 if broken else 1)), (0.0 if broken else 0.7, H * (0.55 if broken else 1) + 0.6)], 5 if low else 8, HAZ, colf=lambda i, k: (HUL3, HW2, cm(HAZ, 0.75), RU1)[max(0, i) % 4])
        if not broken:
            bm_ = (x + side * 24, y + 17, 7); pipe(T, [(x, y + 4, 0), bm_], [0.7, 0.45], 4 if low else 6, cm(HAZ, 0.8), 0)
            mbox(T, x - 0.8, y + H - 3, -5, x + 0.8, y + H - 1.8, 5, cm(HAZ, 0.7), 0)
            if not low:
                pipe(T, [(x, y + H - 2, 0), bm_], [0.14, 0.14], 3, GUN_DK, 0, cap=False); pipe(T, [bm_, (bm_[0], y + 7, bm_[2])], [0.14, 0.14], 3, GUN_DK, 0, cap=False); chunk(T, (bm_[0], y + 6.6, bm_[2]), 0.9, GUN, rnd)
        elif not low: pipe(T, [(x + 0.4, y + H * 0.55, 0), (x + 5, y + H * 0.5, 2), (x + 15, y + 1.5, 6)], [0.9, 0.8, 0.6], 6, cm(HAZ, 0.65), 0)
    if part == "stern":
        # the deckhouse: three tiers with rounded fronts, window rows (a few still lit), wings, funnel, mast, boats
        h0 = -L / 2 + L * 0.06 - X0; y = dy(0.1)
        for k, (a, b, w, x0, x1) in enumerate(((0, 11.5, 16.5, 0, 44), (12, 21.5, 14.5, 2, 40), (22, 31, 12.5, 6, 36))):
            q = 2.2; box = [(h0 + x0, -w), (h0 + x1 - q, -w), (h0 + x1, -w + q), (h0 + x1, w - q), (h0 + x1 - q, w), (h0 + x0, w)]
            loft(T, [[(x, yy, z) for x, z in box] for yy in (y + a, y + b)], lambda i, j, c: HW if j % 2 else HW2, 0)
            loft(T, [[(h0 + (x0 + x1) / 2 + (x - h0 - (x0 + x1) / 2) * s, yy, z * s) for x, z in box] for yy, s in ((y + b, 1.0), (y + b, 1.09), (y + b + 0.6, 1.09))], lambda i, j, c: HW2 if i else DK2, 0, caps=(False, True))
            if not low:
                for row in range(2 if k < 2 else 1):
                    yy = y + a + (2.6 + row * 4.4 if k < 2 else 4.0); nn = 7 - k
                    for j in range(nn):
                        xx = h0 + x0 + 4 + j * (x1 - x0 - 8) / nn
                        for sd in (-1, 1):
                            lit = rnd.random() < 0.34
                            pane(E if lit else T, [(xx, yy, sd * (w + 0.12)), (xx + 3.0, yy, sd * (w + 0.12)), (xx + 3.0, yy + 2.1, sd * (w + 0.12)), (xx, yy + 2.1, sd * (w + 0.12))], (0, 0, sd), hx("#FFC878") if lit else hx("#20222A"))
                    for j in range(5):
                        zz = -w + 3.4 + j * (2 * w - 6.8) / 5; lit = rnd.random() < 0.5 or k == 2
                        y9 = yy + (2.1 if k < 2 else 3.2); z9 = zz + (2 * w - 6.8) / 5 - 0.7; x9 = h0 + x1 + 0.12
                        pane(E if lit else T, [(x9, yy, zz), (x9, yy, z9), (x9, y9, z9), (x9, y9, zz)], (1, 0, 0), hx("#FFD08A") if lit else hx("#20222A"))
            else: mbox(E, h0 + x1 - 0.1, y + a + 4, -w + 3, h0 + x1 + 0.3, y + a + 6.4, w - 3, hx("#C89454"), 0)
        mbox(T, h0 + 27, y + 21.8, -19.4, h0 + 36, y + 23.0, 19.4, HW2, 0)   # bridge wings
        for sd in (-1, 1): mbox(T, h0 + 28, y + 23, sd * 18.2 - 1, h0 + 35, y + 26, sd * 18.2 + 1, HW, 0)
        turn(T, (h0 + 12, y + 31, 0), (0.12, 1, 0), [(5.6, -2), (5.6, 5.5), (5.7, 5.5), (5.6, 10), (5.4, 14), (5.7, 14.2), (5.7, 15.2), (4.6, 15.2), (4.4, 13)], 7 if low else 14, HUL, colf=lambda i, k: (HUL3, HAZ, cm(HAZ, 0.8), HUL2, GUN_DK, GUN_DK, GUN_DK, hx("#0E0E10"))[max(0, i) % 8])
        pipe(T, [(h0 + 28, y + 31, 0), (h0 + 28.6, y + 47, 0)], [0.7, 0.35], 4 if low else 6, HW2, 0); mbox(T, h0 + 27.6, y + 42, -5.5, h0 + 28.6, y + 42.7, 5.5, HW2, 0)
        mbox(E, h0 + 27.8, y + 47, -0.8, h0 + 29.4, y + 48.5, 0.8, REDL, 0)
        if not low:
            hexa(T, [(h0 + 25, y + 35, -4.5), (h0 + 26.4, y + 35, -4.5), (h0 + 26.4, y + 35, 4.5), (h0 + 25, y + 35, 4.5), (h0 + 25.4, y + 36.4, -4.2), (h0 + 26, y + 36.4, -4.2), (h0 + 26, y + 36.4, 4.2), (h0 + 25.4, y + 36.4, 4.2)], HW, 0)
            for sd in (-1, 1):   # a lifeboat in its davits (one side), empty falls (the other)
                for xx in (13, 25): pipe(T, [(h0 + xx, y + 12, sd * 15.8), (h0 + xx, y + 18, sd * 17.6), (h0 + xx, y + 19.6, sd * 19.4)], [0.4, 0.35, 0.3], 4, HW, 0)
                if sd > 0: loft(T, [[(h0 + x, y + 17.8 - d, 19.6 - w_), (h0 + x, y + 15.4 - d * 0.2, 19.6), (h0 + x, y + 17.8 - d, 19.6 + w_)] for x, w_, d in ((11, 0.2, -0.6), (14, 1.7, 0), (19, 2.1, 0), (24, 1.7, 0), (27, 0.2, -0.6))], lambda i, j, c: hx("#C86A2C") if j < 2 else HW, 0)
            for k in range(12):   # stern rail
                a = -math.pi / 2 + k / 11 * math.pi; xx = -L / 2 - X0 + 2 + 3 * (1 - math.cos(a)); zz = math.sin(a) * 15; pipe(T, [(xx, y - 0.2, zz), (xx, y + 3.6, zz)], [0.16, 0.16], 3, HW2, 0, cap=False)
        hatch(0.27, 14, 11, False); derrick(0.345, 1, False); hatch(0.42, 14, 11, True); derrick(0.5, -1, True)
    else:
        hatch(0.63, 14, 11, True); derrick(0.71, -1, True); hatch(0.775, 11, 8, False)
        t = 0.88; x = -L / 2 + L * t - X0; y = dy(t)   # forecastle: windlass, bitts, foremast; anchors in their hawses
        turn(T, (x, y + 2.2, -5), (0, 0, 1), [(1.4, 0), (2.4, 0.2), (2.4, 1), (1.5, 1.2), (1.5, 8.8), (2.4, 9), (2.4, 9.8), (1.4, 10)], 6 if low else 10, GUN, colf=lambda i, k: (GUN_LT, RU1, GUN, GUN_DK, GUN, RU1, GUN_LT)[max(0, i) % 7], cap0=True, cap1=True)
        pipe(T, [(x - 6, y, 0), (x - 6, y + 21, 0)], [0.9, 0.45], 4 if low else 6, HW2, 0); mbox(T, x - 7.2, y + 15, -3, x - 4.8, y + 15.8, 3, HW2, 0); mbox(E, x - 6.8, y + 21, -0.8, x - 5.2, y + 22.4, 0.8, WARM, 0)
        for sd in (-1, 1):
            w, yy = sec(0.9, 0.62); xx = -L / 2 + L * 0.9 - X0
            turn(T, (xx, yy, sd * (w - 0.6)), (-0.3, 0.1, sd), [(2.2, 0), (2.2, 1.0), (1.3, 1.1), (1.2, 0.5)], 6 if low else 10, HUL3, colf=lambda i, k: (HUL3, RU2, hx("#120E0C"))[max(0, i) % 3], cap1=True)
            if not low: hexa(T, [(xx - 0.6, yy - 6, sd * (w + 0.2)), (xx + 0.6, yy - 6, sd * (w + 0.2)), (xx + 0.6, yy - 6, sd * (w + 1.3)), (xx - 0.6, yy - 6, sd * (w + 1.3)), (xx - 0.5, yy, sd * (w + 0.4)), (xx + 0.5, yy, sd * (w + 0.4)), (xx + 0.5, yy, sd * (w + 1.3)), (xx - 0.5, yy, sd * (w + 1.3))], GUN_DK, 0); hexa(T, [(xx - 3.2, yy - 5.0, sd * (w + 0.1)), (xx, yy - 6.8, sd * (w + 0.1)), (xx, yy - 6.8, sd * (w + 1.5)), (xx - 3.2, yy - 5.0, sd * (w + 1.5)), (xx - 3.4, yy - 4.0, sd * (w + 0.1)), (xx, yy - 5.4, sd * (w + 0.1)), (xx, yy - 5.4, sd * (w + 1.5)), (xx - 3.4, yy - 4.0, sd * (w + 1.5))], GUN, 0); hexa(T, [(xx, yy - 6.8, sd * (w + 0.1)), (xx + 3.2, yy - 5.0, sd * (w + 0.1)), (xx + 3.2, yy - 5.0, sd * (w + 1.5)), (xx, yy - 6.8, sd * (w + 1.5)), (xx, yy - 5.4, sd * (w + 0.1)), (xx + 3.4, yy - 4.0, sd * (w + 0.1)), (xx + 3.4, yy - 4.0, sd * (w + 1.5)), (xx, yy - 5.4, sd * (w + 1.5))], GUN, 0)


model8("lib_freighter_stern", ("B", "T", "E"), ao=0.25, top=0.3)(lambda P: freighter(P, "stern"))
model8("lib_freighter_bow", ("B", "T", "E"), ao=0.25, top=0.3)(lambda P: freighter(P, "bow"))


# ==== the spilled containers (the old kit's frame: 25 x 11 x 11, y 0 at the bottom; light grey, tinted in code) =======================
def seacan(P, open_):
    B, low = P.B, P.low
    vc = B.__dict__.setdefault("vcol", {}); g1, g2, g3, dk = hx("#B8B4AE"), hx("#9C9892"), hx("#D0CCC6"), hx("#4A443E")
    rust = lambda x, y, z: cmix(g1, RU2, smooth01(0.05, 0.4, nz(x * 0.25, y * 0.4, z * 0.3) + 0.25 * (1 - y / 11)))
    n = 4 if low else 11
    for sd in (-1, 1):   # corrugated walls: a folded sheet between the posts
        prev = None
        for k in range(n * 2 + 1):
            x = -11.4 + 22.8 * k / (n * 2); d = 4.95 if (k // 1) % 2 else 5.35
            yl = (1.0, 10.1) if low else (1.0, 5.5, 10.1)
            cur = [B.bm.verts.new(M(x, y, sd * d)) for y in yl]
            for v, y in zip(cur, yl): vc[v] = cm(rust(x, y, sd * 9), 0.86 if k % 2 else 1.06)
            if prev:
                for j in range(len(yl) - 1): f = B.bm.faces.new((prev[j], prev[j + 1], cur[j + 1], cur[j])); B.tag([f], g1, 0); f.smooth = False
            prev = cur
    m = 4 if low else 8
    loft(B, [[(-11.4 + 22.8 * k / m, 10.45 + (0.22 if k % 2 else 0), -5.2), (-11.4 + 22.8 * k / m, 10.45 + (0.22 if k % 2 else 0), 5.2)] for k in range(m + 1)], lambda i, j, c: rust(c.x, 9, c.z), 0, closed=False, caps=(False, False))
    for x in (-12.0, 12.0):   # the corner posts and castings, end frames
        for z in (-5.0, 5.0):
            mbox(B, x - 0.55, 0.0, z - 0.55, x + 0.55, 11.0, z + 0.55, g2, 0)
        if not low:
            for y in (0.1, 10.1): mbox(B, x - 0.4, y, -4.5, x + 0.4, y + 0.8, 4.5, g2, 0)
    for z in (-5.05, 5.05):
        for y in (0.1, 10.05): mbox(B, -11.5, y, z - 0.35, 11.5, y + 0.85, z + 0.35, g3 if y > 5 else g2, 0)
    mbox(B, -12.1, 0.9, -4.5, -11.8, 10.1, 4.5, g2, 0)
    if open_:
        mbox(B, 7.0, 0.9, -4.6, 7.2, 10.1, 4.6, hx("#1A1614"), 0); mbox(B, 7.2, 0.8, -4.6, 12, 1.0, 4.6, dk, 0)
    def leaf(o, t):   # a door leaf: panel, two lock bars, hinges
        t = Vector(t); nn = Vector((t.z, 0, -t.x))
        def q(a, y, d): return tuple(Vector(o) + t * a + nn * d + Vector((0, y, 0)))
        hexa(B, [q(0, 1.0, 0), q(4.5, 1.0, 0), q(4.5, 1.0, 0.35), q(0, 1.0, 0.35), q(0, 10.0, 0), q(4.5, 10.0, 0), q(4.5, 10.0, 0.35), q(0, 10.0, 0.35)], g1, 0)
        if low: return
        for a in (1.5, 3.2): pipe(B, [q(a, 1.2, 0.55), q(a, 9.8, 0.55)], [0.16, 0.16], 4, g3, 0, cap=False); hexa(B, [q(a - 0.1, 4.4, 0.6), q(a + 1.1, 4.7, 0.6), q(a + 1.1, 4.7, 0.8), q(a - 0.1, 4.4, 0.8), q(a - 0.1, 4.8, 0.6), q(a + 1.1, 5.1, 0.6), q(a + 1.1, 5.1, 0.8), q(a - 0.1, 4.8, 0.8)], dk, 0)
        for y in (2.0, 5.5, 9.0): hexa(B, [q(-0.2, y, 0.3), q(0.5, y, 0.3), q(0.5, y, 0.6), q(-0.2, y, 0.6), q(-0.2, y + 0.5, 0.3), q(0.5, y + 0.5, 0.3), q(0.5, y + 0.5, 0.6), q(-0.2, y + 0.5, 0.6)], dk, 0)
    leaf((12.0, 0, 4.5), (0, 0, -1)); leaf((12.0, 0, -4.5), (0.86, 0, -0.5) if open_ else (0, 0, 1)) if open_ else leaf((12.0, 0, 0.0), (0, 0, -1))


model8("lib_seacan_a", ao=0.2, top=0.25)(lambda P: seacan(P, False))
model8("lib_seacan_b", ao=0.2, top=0.25)(lambda P: seacan(P, True))


# ==== the fire rim's vents (unit: foot radius 1, y 0..1) and their smoke (unit height) ================================================
@model8("lib_lavavent", ao=0.2, top=0.3)
def lavavent(P):
    B, low = P.B, P.low
    T = [hx("#5E4640"), hx("#4A3632"), hx("#70544A"), hx("#3E2C2A")]
    R = Rock(61, lambda t: 1.0 - 0.52 * smooth01(0.0, 0.75, t) - 0.12 * t, planes=9, layers=4, joints=0 if low else 4, inset=0.03, jdepth=0.08, tones=T, und=0.03, tight=(0.84, 1.0))
    A = R.angs(10 if low else 14); rows = R.rows(1 if low else 2)
    def pos(k, a, i, r):
        q = R.rad(a, *r); y = r[0] * (1 + (0.1 * math.sin(a * 2 + 1) + 0.06 * math.sin(a * 5)) * r[0])
        return (math.cos(a) * q, y - (0.12 if i == 0 else 0), math.sin(a) * q)
    def col(k, a, i, r):
        c = R.colour(a, *r); f = nz(math.cos(a) * 3.2, r[0] * 0.6, math.sin(a) * 3.2 + 8)
        if f > 0.22: c = cmix(c, hx("#C0481C"), 0.75 * r[0])   # crusted flows glowing down from the lip
        return c if r[0] < 0.95 else cmix(c, hx("#F08030"), 0.6)
    V = shell(B, A, rows, pos, col)
    n = len(A); vc = B.vcol; inn = []   # the throat
    for k in range(n): p = V[-1][k].co; v = B.bm.verts.new((p.x * 0.72, p.y * 0.72, p.z - 0.16)); vc[v] = hx("#E8651E"); inn.append(v)
    for k in range(n): f = B.bm.faces.new((V[-1][k], V[-1][(k + 1) % n], inn[(k + 1) % n], inn[k])); B.tag([f], T[0], 0); f.smooth = True


@model8("lib_ventplume", ao=0.0, top=0.35)
def ventplume(P):
    """one body of rolling smoke: billows that grow and lean with the height, frayed at the top"""
    B, low = P.B, P.low
    na, nr = (8, 8) if low else (16, 18)
    def bil(a, y):   # rounded cells with sharp valleys
        v = 0.0
        for f, w in ((3.0, 0.7), (6.3, 0.3)): v += w * (1 - abs(nz(math.cos(a) * f * 0.5 + 3, y * f * 1.5 - f, math.sin(a) * f * 0.5)) * 3.2)
        return max(-0.5, v)
    def ax(y): return 0.16 * y * y + 0.02 * math.sin(y * 7), 0.06 * y * y - 0.02 * math.sin(y * 5 + 1)
    def rb(y): return (0.10 + 0.32 * y ** 0.75) * math.sqrt(max(0.0, 1 - max(0.0, (y - 0.74) / 0.26) ** 2) + 0.004)   # a round head
    def pos(k, a, i, y): q = rb(y) * (0.72 + 0.46 * bil(a, y)); x, z = ax(y); return (x + math.cos(a) * q, y, z + math.sin(a) * q)
    def col(k, a, i, y):
        c = cmix(hx("#E08050"), hx("#8A7A78"), smooth01(0.0, 0.25, y)); c = cm(c, 0.62 + 0.46 * bil(a, y))
        return cmix(c, (1.0, 0.36, 0.16, 1), 0.9 * smooth01(0.35, 0.95, y))   # it thins into the red sky as it climbs
    ys = [math.sin(i / (nr - 1) * math.pi / 2) for i in range(nr)]   # closer rows toward the head
    shell(B, [k / na * TAU for k in range(na)], ys, pos, col, centre=lambda x, z: 1.0, ccol=lambda x, z: (1.0, 0.36, 0.16, 1), rings=1)


# ==== SUICUNE's spring stone (the old disc's frame: radius 30, top y 1.2) =============================================================
@model8("lib_springstone", ("B", "E"), ao=0.0, top=0.3)
def springstone(P):
    B, E, low = P.B, P.E, P.low
    rnd = random.Random(SEED + 81); vc = B.__dict__.setdefault("vcol", {}); Y = (0, 1, 0)
    S = [hx("#7C8894"), hx("#6A7682"), hx("#8E9AA6")]
    n = 24 if low else 54; rad = [28.4 + 1.5 * nz(math.cos(k / n * TAU) * 2, 1, math.sin(k / n * TAU) * 2) * 1.2 for k in range(n)]; rad = [min(30.0, r) for r in rad]
    # carved ripples: ring grooves cut between broad worn bands
    prof = [(1.0, -2.2), (1.02, -0.3), (0.985, 0.75), (0.94, 1.12), (0.80, 1.2), (0.785, 0.85), (0.765, 0.85), (0.75, 1.2), (0.56, 1.2), (0.545, 0.88), (0.525, 0.88), (0.51, 1.2), (0.30, 1.2), (0.285, 0.9), (0.27, 0.9), (0.255, 1.2)] if not low else [(1.0, -2.2), (0.985, 0.8), (0.92, 1.2), (0.78, 1.2), (0.77, 0.9), (0.75, 1.2), (0.54, 1.2), (0.53, 0.9), (0.51, 1.2)]
    def pos(k, a, i, r):
        q = r[0] * (rad[k] if r[0] > 0.9 else 29.2 + (rad[k] - 29.2) * smooth01(0.6, 0.9, r[0])); w = 1 + (0.012 * math.sin(a * 8) if 0.2 < r[0] < 0.82 else 0)   # the ripples waver
        return (math.cos(a) * q * w, r[1], math.sin(a) * q * w)
    def col(k, a, i, r):
        c = cm(S[(int(a / TAU * 9) + (1 if r[0] > 0.6 else 0)) % 3], 1 + 0.16 * fb(math.cos(a) * r[0] * 4, 2, math.sin(a) * r[0] * 4))
        if r[1] < 1.0 and r[0] < 0.9: c = cm(c, 0.45)
        if r[0] > 0.93 and nz(math.cos(a) * 3, 5, math.sin(a) * 3) > -0.1: c = cmix(c, hx("#4E7A5A"), 0.7)   # moss on the shoulder
        return c
    shell(B, [k / n * TAU for k in range(n)], prof, pos, col, centre=lambda x, z: 1.2, ccol=lambda x, z: S[2], rings=2)
    for k in range(6 if low else 12):   # the wind marks: slim lit strokes between the ripples
        a = k / (6 if low else 12) * TAU
        for r0, r1, w, da in ((16.4, 21.2, 0.42, 0.14),):
            q = [pol(r0, a, 1.24), pol((r0 + r1) / 2, a + da * 0.4 + 0.02, 1.24), pol(r1, a + da, 1.24), pol((r0 + r1) / 2, a + da * 0.4 - 0.02 - w * 0.03, 1.24)]
            f = E.bm.faces.new([E.bm.verts.new(M(*p)) for p in reversed(q)]); E.tag([f], (0.36, 0.72, 0.86, 1), 0); f.smooth = False
    if not low:   # small stones washed against it
        for k in range(16):
            a = rnd.uniform(0, TAU); chunk(B, pol(rnd.uniform(29.5, 33.5), a, -0.4), rnd.uniform(0.9, 2.4), S[k % 3], rnd, sq=0.6)


# ==== the AERIE wreck's loose pieces (opening cinematic + the walkable aerie rooms: same origin, footprint and height; ONE file each) ==
from contextlib import contextmanager
PEARL2, HULL2, GUNM, GUNL, GOLDT, SANDC, SANDL = hx("#C9C6BC"), hx("#8E939C"), hx("#454953"), hx("#6A707C"), hx("#B98E42"), hx("#A8875A"), hx("#BE9C6C")
GLS, GLS2, GLSE = hx("#6FA6B4"), hx("#477A8C"), hx("#CFEFF2")


@contextmanager
def moved(B, o, rot=0.0, tilt=0.0, roll=0.0):
    """everything built inside is turned (roll about x, tilt about z, rot about the vertical) and set down at o"""
    from mathutils import Matrix
    B.bm.verts.ensure_lookup_table(); n0 = len(B.bm.verts); known = B.__dict__.setdefault("known", set())
    yield
    B.bm.verts.ensure_lookup_table()
    m = Matrix.Translation(M(*o)) @ Matrix.Rotation(rot, 4, "Z") @ Matrix.Rotation(tilt, 4, "Y") @ Matrix.Rotation(roll, 4, "X")
    for v in B.bm.verts[n0:]: v.co = m @ v.co


def sanddrift(B, x, z, rx, rz, h, rnd, low, rot=0.0):
    """a low wind drift with ripple shading: long back, short lee, edge feathered into the ground"""
    n = 7 if low else 12; k0 = rnd.uniform(0, 50); cr, sr = math.cos(rot), math.sin(rot)
    rows = ((1.0, -0.35), (0.82, 0.18), (0.5, 0.68), (0.22, 0.96)) if not low else ((1.0, -0.35), (0.55, 0.62))
    def pos(k, a, i, r):
        q = r[0] * (1 + 0.16 * nz(math.cos(a) * 1.5 + k0, 0, math.sin(a) * 1.5)); u, w = math.cos(a) * q * rx + 0.22 * rx * r[1], math.sin(a) * q * rz
        return (x + u * cr - w * sr, h * r[1], z + u * sr + w * cr)
    shell(B, [k / n * TAU for k in range(n)], rows, pos, lambda k, a, i, r: cm(cmix(SANDC, SANDL, r[1]), 0.84 + 0.16 * r[1] + (0.09 if (k + i) % 2 else -0.05)), centre=lambda x_, z_: h, ccol=lambda x_, z_: SANDL, rings=1)


def aerie8(stem, ao, top):
    def deco(fn):
        for low in (False, True):
            nm = stem + ("_lod" if low else "") + "_cc2"
            def run(nm=nm, low=low):
                P = Pair9(nm, low, "B"); P.S = {"B": R8()}; P.B = P.S["B"]; P.B.mat(material(nm + "_vc")); fn(P); P.B.aoz = -1.0; P.B.finish(nm, ao=ao, top=top)
            MODELS[nm] = run
        return fn
    return deco


@aerie8("lib_aerie_crates", 0.3, 0.26)
def aerie_crates(P):
    B, low = P.B, P.low; rnd = random.Random(SEED + 101)
    def crate(w, d, h, base, open_):
        hb = h * 0.76; dk = cm(base, 0.62)
        box9 = bbox if not low else (lambda B, x0, y0, z0, x1, y1, z1, c, b: mbox(B, x0, y0, z0, x1, y1, z1, c, 0))
        mbox(B, -w / 2, 0, -d / 2, w / 2, hb, d / 2, base, 0)   # (guards and bands dress its edges)
        if not open_: box9(B, -w / 2 - 0.2, hb + 0.25, -d / 2 - 0.2, w / 2 + 0.2, h, d / 2 + 0.2, cm(base, 1.06), 0.5)
        else:
            mbox(B, -w / 2 + 0.7, hb - 0.1, -d / 2 + 0.7, w / 2 - 0.7, hb + 0.12, d / 2 - 0.7, hx("#24262C"), 0)   # the foam bed, its cut-outs
            if not low:
                for u in (-0.27, 0.05, 0.3): pane(B, [(u * w - 0.9, hb + 0.16, -1.6), (u * w + 0.9, hb + 0.16, -1.6), (u * w + 0.9, hb + 0.16, 1.6), (u * w - 0.9, hb + 0.16, 1.6)], (0, 1, 0), hx("#0C0D10"))
        for s in (-1, 1):
            mbox(B, s * w * 0.33 - 0.55, -0.12, -d / 2 - 0.16, s * w * 0.33 + 0.55, hb + 0.1, d / 2 + 0.16, GOLDT, 0)   # bands
            if low: continue
            for t in (-1, 1): mbox(B, s * (w / 2 - 0.5) - 0.72, hb - 2.0, t * (d / 2 - 0.5) - 0.72, s * (w / 2 - 0.5) + 0.72, hb + 0.15, t * (d / 2 - 0.5) + 0.72, GUNM, 0)   # corner guards
            x9 = s * (w / 2 + 0.06)
            for k in range(2): y = hb * 0.36 + k * 1.2; pane(B, [(x9, y, -d * 0.24), (x9, y, d * 0.24), (x9, y + 0.5, d * 0.24), (x9, y + 0.5, -d * 0.24)], (s, 0, 0), dk)   # end louvres
        for t in ((-1, 1) if not low else (1,)):   # long sides: the label plate, latches
            z = t * (d / 2 + 0.1)
            pane(B, [(-w * 0.2, hb * 0.28, z), (w * 0.2, hb * 0.28, z), (w * 0.2, hb * 0.8, z), (-w * 0.2, hb * 0.8, z)], (0, 0, t), hx("#2C3038"))
            z = t * (d / 2 + 0.16)
            pane(B, [(-w * 0.17, hb * 0.64, z), (w * 0.17, hb * 0.64, z), (w * 0.17, hb * 0.72, z), (-w * 0.17, hb * 0.72, z)], (0, 0, t), hx("#59C2CE"))
            if low: continue
            for k, (u0, u1) in enumerate(((-0.17, 0.06), (-0.17, 0.12), (-0.17, -0.02))): y = hb * (0.54 - k * 0.09); pane(B, [(w * u0, y, z), (w * u1, y, z), (w * u1, y + 0.28, z), (w * u0, y + 0.28, z)], (0, 0, t), hx("#B8BCC4"))
            for k in range(1): u = w * (0.075 + k * 0.035); pane(B, [(u, hb * 0.33, z), (u + 0.24, hb * 0.33, z), (u + 0.24, hb * 0.5, z), (u, hb * 0.5, z)], (0, 0, t), hx("#C8913A"))
            if not open_:
                for s in (-1, 1): mbox(B, s * w * 0.12 - 0.5, hb - 0.8, min(z, z + t * 0.4), s * w * 0.12 + 0.5, hb + 0.9, max(z, z + t * 0.4), GUNL, 0)
    with moved(B, (-11, -2.4, -2), 0.3): crate(14, 10, 9.4, PEARL2, False)
    with moved(B, (9, -2.2, 4), -0.5, 0.05, 0.25): crate(12, 9, 8.6, HULL2, False)
    with moved(B, (2, -1.6, -10), 1.2, 0.04, -0.3): crate(10, 8, 7.4, cm(PEARL2, 0.86), True)
    with moved(B, (4.4, 1.2, -13.6), 1.2, 0.0, -1.05):   # its lid, torn off and leaning
        bbox(B, -5.2, 0, -4.2, 5.2, 0.9, 4.2, PEARL2, 0.35)
        if not low:
            mbox(B, -4.2, -0.12, -3.2, 4.2, 0.02, 3.2, hx("#24262C"), 0)
            for s in (-1, 1): mbox(B, s * 3.4 - 0.5, -0.05, -4.35, s * 3.4 + 0.5, 1.02, 4.35, GOLDT, 0)
    for x, z, rx, rz, h, r in ((-10, 5.5, 9, 4.6, 2.6, 0.2), (9.5, 9.5, 8, 5, 2.4, -0.5), (-1, -12.5, 9, 3.6, 1.6, 0.3)): sanddrift(B, x, z, rx, rz, h, rnd, low, r)


@aerie8("lib_aerie_scatter", 0.25, 0.28)
def aerie_scatter(P):
    B, low = P.B, P.low; rnd = random.Random(SEED + 102)
    def plate(l, w, c, bend):   # a torn piece of hull skin: curved, framed on the back, bright torn rim
        nx, nw = (3, 2) if low else (6, 3); vc = B.__dict__.setdefault("vcol", {}); G = []
        for i in range(nx + 1):
            row = []
            for j in range(nw + 1):
                u, v = i / nx * 2 - 1, j / nw * 2 - 1; edge = abs(u) > 0.99 or abs(v) > 0.99
                q = B.bm.verts.new(M(u * l + (rnd.uniform(-0.7, 0.7) if abs(u) > 0.99 else 0), bend * (1 - u * u) + (rnd.uniform(-0.1, 0.5) if edge else 0), v * w + (rnd.uniform(-0.5, 0.5) if abs(v) > 0.99 else 0)))
                vc[q] = cm(cmix(c, RU1, 0.7) if (edge and rnd.random() < 0.6) else c, 1.15 if edge else 0.95 + 0.1 * ((i + j) % 2)); row.append(q)
            G.append(row)
        for i in range(nx):
            for j in range(nw): f = B.bm.faces.new((G[i][j], G[i + 1][j], G[i + 1][j + 1], G[i][j + 1])); B.tag([f], c, 0); f.smooth = True
        if low: return
        for u in (-0.45, 0.4): loft(B, [[(u * l - 0.25, bend * (1 - u * u) + 0.05, v * w * 0.92), (u * l - 0.25, bend * (1 - u * u) + 0.75, v * w * 0.92), (u * l + 0.25, bend * (1 - u * u) + 0.75, v * w * 0.92), (u * l + 0.25, bend * (1 - u * u) + 0.05, v * w * 0.92)] for v in (-1, 1)], lambda i, j, k: GUNL, 0)
    for x, y, z, r, t, l, w, c, b in ((-12, 1.0, -6, 0.5, 0.18, 6.6, 3.8, HULL2, 1.0), (4, 0.7, -9, 2.2, -0.14, 5.2, 3.2, PEARL2, 0.8), (13, 1.2, 5, 1.0, 0.24, 5.4, 3.0, GUNM, 0.9), (-6, 0.6, 9, 3.6, 0.1, 5.8, 3.4, cm(HULL2, 0.8), 0.7)):
        with moved(B, (x, y, z), r, t, 0.12): plate(l, w, c, b)
    sg = 6 if low else 8   # a flanged pipe run, snapped; its elbow
    o, d = Vector((-15, 1.5, 2)), Vector((20, 0.8, -4.6)); L = d.length
    turn(B, o, d, [(1.2, 0), (2.0, 0.05), (2.0, 0.7), (1.3, 0.75), (1.3, L * 0.46), (1.75, L * 0.47), (1.75, L * 0.55), (1.3, L * 0.56), (1.3, L), (0.9, L + 0.1), (0.9, L - 1.5)] if not low else [(1.9, 0), (1.3, 0.8), (1.3, L), (0.8, L - 1)], sg, HULL2, colf=lambda i, k: ((GUNL, GOLDT, GUNL, HULL2, GOLDT, GOLDT, GOLDT, cm(HULL2, 0.9), RU2, hx("#17181C")) if not low else (GOLDT, HULL2, hx("#17181C")))[max(0, i) % (3 if low else 10)], cap0=True)
    # an I-beam stub, bent, with bolt holes
    a, b = Vector((8, 0.4, 9)), Vector((19, 2.4, 4.5)); f = (b - a).normalized(); s = f.cross(Vector((0, 1, 0))).normalized(); up = s.cross(f)
    pr = [(-1.4, 0), (1.4, 0), (1.4, 0.4), (0.3, 0.55), (0.3, 2.1), (1.4, 2.25), (1.4, 2.65), (-1.4, 2.65), (-1.4, 2.25), (-0.3, 2.1), (-0.3, 0.55), (-1.4, 0.4)]
    loft(B, [[tuple(a + (b - a) * t + s * (u * (1 if t < 0.9 else 0.8)) + up * (v + 0.8 * t * t)) for u, v in pr] for t in ((0, 1) if low else (0, 0.35, 0.7, 1.0))], lambda i, j, c: GUNM if j % 3 else RU1, 0)
    if not low:
        with moved(B, (0.5, 0.35, 3.5), 0.9, 0.06):   # a vent grille
            mbox(B, -3.2, 0, -2.2, 3.2, 0.7, 2.2, GUNL, 0); pane(B, [(-2.7, 0.74, -1.8), (2.7, 0.74, -1.8), (2.7, 0.74, 1.8), (-2.7, 0.74, 1.8)], (0, 1, 0), hx("#1A1B20"))
            for k in range(5): z9 = -1.6 + k * 0.7; pane(B, [(-2.7, 0.76, z9), (2.7, 0.76, z9), (2.7, 1.1, z9 + 0.38), (-2.7, 1.1, z9 + 0.38)], (0, 1, -0.5), PEARL2)
        cable(B, [(-17, 0.5, 9), (-13, 1.4, 11), (-8, 0.4, 13), (-3, 0.7, 11.5), (-1, 0.4, 13.2)], 0.32, hx("#2A2C33"), 4, 2); cable(B, [(-16.5, 0.4, 10), (-12, 0.7, 12.4), (-6, 0.4, 12.4)], 0.24, hx("#8A3A30"), 3, 2)
        for k in range(6): a = rnd.uniform(0, TAU); turn(B, (rnd.uniform(-19, 17), 0.0, rnd.uniform(-13, 12)), (math.cos(a) * 0.5, 1, math.sin(a) * 0.5), [(0.66, 0), (0.6, 0.5), (0.3, 1.2)], 5, GUNL, colf=lambda i, k: (GUNL, GOLDT)[max(0, i) % 2], cap1=True)
        for k in range(6): x, z, q, a = rnd.uniform(-17, 15), rnd.uniform(-11, 11), rnd.uniform(0.7, 1.6), rnd.uniform(0, TAU); triprism(B, (x, 0.15, z), (x + math.cos(a) * q, 0.4, z + math.sin(a) * q), (x + math.cos(a + 0.9) * q * 1.2, 0.8, z + math.sin(a + 0.9) * q * 1.2), (0, 0.16, 0), GLS, 0)
    for x, z, rx, rz, h, r in ((-13, 1, 8, 4, 1.4, 0.3), (9, -3, 9, 4.5, 1.6, -0.4), (-2, -12, 8, 3, 1.1, 0.1)): sanddrift(B, x, z, rx, rz, h, rnd, low, r)


@aerie8("lib_aerie_shards", 0.2, 0.3)
def aerie_shards(P):
    B, low = P.B, P.low; rnd = random.Random(SEED + 103); vc = B.__dict__.setdefault("vcol", {})
    def glass(x, z, a0, arc, h, tilt):   # a curved piece of tank wall: two skins, a bright broken edge, crack lines
        n = 2 if low else 6; r = 10.0; F, K = [], []
        for q in range(n + 1):
            a = a0 + arc * (q / n - 0.5); hh = h * (0.45 + 0.55 * math.sin((q / n * 0.8 + 0.1) * math.pi)) + (rnd.uniform(-1.4, 1.4) if 0 < q < n else 0)
            for rr, S in ((r, F), (r - 0.55, K)):
                bx, bz = x + rr * math.cos(a) - r * math.cos(a0), z + rr * math.sin(a) - r * math.sin(a0); col = []
                for t in (0.0, 0.5, 1.0): col.append((bx + math.cos(a0) * tilt * hh * t, -1.0 + (hh + 1.0) * t, bz + math.sin(a0) * tilt * hh * t))
                S.append(col)
        for S, nn in ((F, 1), (K, -1)):
            V = [[B.bm.verts.new(M(*p)) for p in c] for c in S]
            for q in range(n + 1):
                for t in range(3): vc[V[q][t]] = cm(cmix(GLS2, GLS, t / 2), 0.9 + 0.22 * ((q * 3 + t) % 3) / 2)
            for q in range(n):
                for t in range(2):
                    f = B.bm.faces.new((V[q][t], V[q + 1][t], V[q + 1][t + 1], V[q][t + 1])); f.normal_update()
                    if f.normal.dot(M(math.cos(a0) * nn, 0, math.sin(a0) * nn)) < 0: f.normal_flip()
                    B.tag([f], GLS, 0); f.smooth = True; B.__dict__.setdefault("known", set()).add(f)
        loft(B, [[F[q][2], K[q][2]] for q in range(n + 1)], lambda i, j, c: GLSE, 0, closed=False, caps=(False, False))
        for q in (0, n): loft(B, [[F[q][t], K[q][t]] for t in range(3)], lambda i, j, c: cm(GLSE, 0.85), 0, closed=False, caps=(False, False))
        if not low and h > 8:   # a crack that runs down from the edge
            q = n // 2; p = [Vector(F[q][2]), Vector(F[q][1]) * 0.6 + Vector(F[q + 1][1]) * 0.4, Vector(F[q - 1][0]) * 0.5 + Vector(F[q][1]) * 0.5]; out = Vector((math.cos(a0), 0, math.sin(a0))) * 0.1
            pipe(B, [tuple(v + out) for v in p], [0.12, 0.1, 0.04], 3, GLSE, 0, cap=False)
    for x, z, a0, arc, h, tl in ((-15, -9, 0.6, 0.95, 11.0, 0.22), (4, -12, 2.4, 0.8, 8.5, -0.3), (15, -3, 4.0, 0.7, 6.5, 0.35), (-18, 7, 5.2, 0.6, 7.5, -0.2), (-4, 2, 1.4, 0.55, 5.5, 0.4), (12, 9, 3.2, 0.85, 9.5, 0.15)): glass(x, z, a0, arc, h, tl)
    # a broken piece of the dais ring: treads, gold nosing, the dead light strip, honeycomb showing at both ends
    R0 = 34.0; n = 5 if low else 12; A = [math.radians(-20 + 40 * k / n) for k in range(n + 1)]
    pt = lambda r, a, y: (r * math.cos(a) - R0 + 8, y, r * math.sin(a) - 10)
    prof = [(R0 - 6.6, -0.6), (R0 - 6.4, 2.4), (R0 - 3.4, 2.4), (R0 - 3.2, 1.5), (R0 - 0.3, 1.5), (R0, 1.2), (R0, -0.6)]
    cols = (cm(PEARL2, 0.7), PEARL2, GOLDT, cm(PEARL2, 0.92), GOLDT, hx("#3C4A58"), GUNM)
    loft(B, [[pt(r, a, y) for r, y in prof] for a in A], lambda i, j, c: cols[j] if j >= 0 and not (j in (1, 3) and i % 3 == 2) else (cm(PEARL2, 0.8) if j >= 0 else hx("#2A2C33")), 0)
    if not low:
        for a in (A[0], A[-1]):
            s = -1 if a == A[0] else 1
            for k in range(4): turn(B, pt(R0 - 5.6 + k * 1.4, a, 0.4 + 0.75 * (k % 2) * (1 if k < 2 else 0.4)), (-math.sin(a) * s, 0, math.cos(a) * s), [(0.62, -0.05), (0.62, 0.5 + 0.3 * (k % 2)), (0.4, 0.2)], 6, GUNL, colf=lambda i, k: (GUNL, hx("#141519"))[max(0, i) % 2])
        for k in range(6):
            x, z, q, a = rnd.uniform(-20, 18), rnd.uniform(-15, 13), rnd.uniform(0.6, 1.9), rnd.uniform(0, TAU)
            triprism(B, (x, 0.05, z), (x + math.cos(a) * q, 0.25, z + math.sin(a) * q), (x + math.cos(a + 0.8) * q, 0.05 + q * 0.4, z + math.sin(a + 0.8) * q), (0, 0.16, 0), (GLS, GLSE, GLS2)[k % 3], 0)
    for x, z, rx, rz, h, r in ((-14, -7, 7, 3.6, 1.5, 0.4), (12, 10, 7, 4, 1.7, -0.3), (2, 3, 8, 3.4, 1.0, 0.1)): sanddrift(B, x, z, rx, rz, h, rnd, low, r)


# ==== end of the models


manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_cpcmod2.py", "seed": SEED, "assets": {}}
for name, fn in MODELS.items():
    if ONLY and not any(name == q or (q.endswith("*") and name.startswith(q[:-1])) for q in ONLY): continue
    reset()
    try: fn()
    except Exception as ex:
        import traceback; traceback.print_exc(); print("FAILED", name, ex); continue
    if not any(o.type == "MESH" and len(o.data.polygons) for o in bpy.context.scene.objects): print("EMPTY", name); continue
    LIMIT = 63000 if name.endswith("_cc2") or name.startswith("lib_perch") else 48000   # (room pieces are one file each)
    for nm, p, tris in export_parts(name): manifest["assets"][nm] = {"faces": tris, "bytes": os.path.getsize(p)}
print("DONE", len(manifest["assets"]), "files,", sum(a["bytes"] for a in manifest["assets"].values()) // 1024, "KB")
