# COLOSSEUM+ asset library (CPLUS-CUTMODELS-3, 2026-12-29, "-- cpcmod3"): THE CUTSCENE KIT, PASS 11 - ORIGINAL models for the last
# plain pieces of the post-credits montage (scored in their real shots).
# USER 2026-12-29: "also lets make sure the models in the cutscene are revamped as well".
#   lib_basalt_a, _b      GROUDON's basalt: clusters of jointed six-sided columns, broken tops (radius 1, y 0..1)
#   lib_firecone (+glow)  the smoking mountain behind the caldera (r 300, h 430): gullies, ash bands, a torn crater, lava runnels
#   lib_seaarch           KYOGRE's drowned rock arch (legs at x -40 / 40, y 0 = its old centre): beds, sponges, hanging weed
#   lib_kelp_a, _b        kelp: stipes with alternating blades (unit height, blades in the same unit)
#   lib_drowncol_a, _b, _c  the drowned colonnade: a broken fluted column, one with its capital (h 50), fallen drums (lying along +x)
#   lib_seacrystal        the sea bed's light: a cut crystal cluster (drawn lit, y 0..1)
#   lib_seafan            a sea fan: ribs and web, scalloped (unit)
#   lib_seacan_c, _d      LATIOS' containers: dented corrugation, rust runs, painted band, door gear (25 x 11 x 11)
#   lib_henge_a, _b       RAIKOU's standing stones: hewn slabs, tooled faces, a cut sign, lichen (h 20)
#   lib_obsannex (+glow)  the observatory's annex: moulded block, windows, small ribbed dome on its drum
#   lib_icefall_c, _d     REGICE's walls: frozen falls (w 32, unit height); lib_icecrate = a crate caught in ice
#   lib_cavecol_a, _b     the vaults' pillars: flowstone columns (foot radius 1, unit height)
#   lib_rubble_a, _b      REGIROCK's rockfall: heaps of split blocks (unit)
#   lib_steelpanel        REGISTEEL's wall: a framed, ribbed, riveted panel (26 x 90, front face at z 4)
# Suffix _cpw7 = the montage kit's own naming rule (parts _b.., _glow, _lod: CpcWorld.libParts). Same origins and sizes as the pieces
# they stand in for. Vertex-coloured, seeded, original geometry, no disc data; montage units, +Y up.
#   blender.exe -b --factory-startup --python make_library_models_cpcmod3.py -- <outdir> [name,name,...]
import os, sys, json
_here = os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(_here, "make_library_models_cpcmod2.py"), encoding="utf-8").read().split("# ==== the perches")[0])
MODELS.clear()
SEED = 2932


def model7(stem, parts=("B",), **kw):
    """model8 under this pass's suffix"""
    deco8 = model8(stem, parts, **kw)
    def deco(fn):
        before = set(MODELS); deco8(fn)
        for nm in [n for n in MODELS if n not in before]:
            f = MODELS.pop(nm); n7 = nm.replace("_cpw8", "_cpw7")
            MODELS[n7] = (lambda f=f, n7=n7: f(nm=n7))
        return fn
    return deco


def face(B, pts, col, smooth=False, cols=None):
    """one face from montage points (cols = a colour per corner)"""
    vs = [B.bm.verts.new(M(*p)) for p in pts]
    f = B.bm.faces.new(vs); B.tag([f], col, 0); f.smooth = smooth
    if cols:
        vc = B.__dict__.setdefault("vcol", {})
        for v, c in zip(vs, cols): vc[v] = c
    return f


def outward(B, f, d):
    """keep a single face looking along d"""
    f.normal_update()
    if f.normal.dot(M(*d)) < 0: f.normal_flip()
    B.__dict__.setdefault("known", set()).add(f)


# ==== GROUDON's basalt ================================================================================================================
BAS = [hx("#4A3E3E"), hx("#3A3032"), hx("#5A4B48"), hx("#332B2E")]


def basalt(P, seed):
    B, low = P.B, P.low
    rnd = random.Random(SEED + seed); R = 0.33
    cells = [(0, 0)] + [(math.cos(k * math.pi / 3 + 0.52) * R * 1.76, math.sin(k * math.pi / 3 + 0.52) * R * 1.76) for k in range(6)]
    keep = cells[:6] if not low else [cells[i] for i in (0, 1, 3, 5)]
    for i, (cx, cz) in enumerate(keep):
        h = 1.0 if i == 0 else rnd.uniform(0.28, 0.9); r = R * rnd.uniform(0.94, 1.02); c0 = BAS[rnd.randrange(4)]
        lean = (cx * 0.10, cz * 0.10); nb = 1 if low else max(2, int(h * 3.2))
        ys = [-0.04] + [h * (j + rnd.uniform(-0.18, 0.18)) / nb for j in range(1, nb)] + [h]
        for j in range(nb):
            y0, y1 = ys[j], ys[j + 1]; ox, oz = rnd.uniform(-0.012, 0.012), rnd.uniform(-0.012, 0.012); q = r * rnd.uniform(0.95, 1.0)
            def ring(y, k, tip=0.0):
                return [(cx + lean[0] * y + ox + math.cos(a) * q * k, y + tip * math.sin(a * 1.0 + i), cz + lean[1] * y + oz + math.sin(a) * q * k) for a in [n / 6 * TAU for n in range(6)]]
            last = j == nb - 1; tip = 0.035 if last else 0.0
            secs = [ring(y0, 0.92), ring(y0 + 0.014, 1.0), ring(y1 - 0.02 * last, 1.0, tip)] + ([ring(y1, 0.86, tip)] if last else []) if not low else [ring(y0, 1.0), ring(y1 - 0.02, 1.0, tip), ring(y1, 0.82, tip)]
            cc = var(rnd, c0, 0.1)
            loft(B, secs, lambda a, b, c, cc=cc, last=last: cm(cc, 1.5 if (a == len(secs) - 2 and last) or a == -1 or b < 0 else (0.55 if a == 0 and not low else 0.86 + 0.09 * ((b * 5 + i) % 4))), 0, caps=(False, last))
    if not low:   # broken drums at the foot
        for k in range(2):
            a = rnd.uniform(0, TAU); d = rnd.uniform(0.98, 1.15); s = rnd.uniform(0.12, 0.2)
            chunk(B, (math.cos(a) * d, 0.0, math.sin(a) * d), s, BAS[2], rnd, sq=0.5)


model7("lib_basalt_a", ao=0.35, top=0.35)(lambda P: basalt(P, 11))
model7("lib_basalt_b", ao=0.35, top=0.35)(lambda P: basalt(P, 12))


CONE_G = [(i / 11 * TAU + 0.21 * math.sin(i * 7.7), 0.6 + 0.4 * abs(math.sin(i * 3.1))) for i in range(11)]
CONE_L = (2.45, 3.35, 4.1, 5.2)


def cone_r(a, t):
    """the mountain's radius at height share t: concave, gullied, a little lopsided"""
    r = 300 * (0.17 + 0.83 * (1 - t) ** 1.5) * (1 + 0.07 * math.sin(a + 1) * (1 - t))
    g = 0.0
    for ga, gd in CONE_G:
        q = abs((a - ga - 0.18 * math.sin(t * 5 + ga) + math.pi) % TAU - math.pi)
        if q < 0.22: g += gd * (1 - q / 0.22)
    return r * (1 - 0.16 * g * smooth01(0.02, 0.3, t) * (1 - 0.6 * t)) + 10 * fb(math.cos(a) * 2, t * 3, math.sin(a) * 2) * (1 - t * 0.6)


@model7("lib_firecone", ("B", "E"), ao=0.0, top=0.35)
def firecone(P):
    B, E, low = P.B, P.E, P.low
    n = 20 if low else 44; ts = (0.0, 0.2, 0.45, 0.75, 1.0) if low else (0.0, 0.07, 0.16, 0.27, 0.4, 0.55, 0.72, 0.88, 1.0)
    C1, C2, C3 = hx("#4C3230"), hx("#33262A"), hx("#6A4A42")
    rim = lambda a: 1 + 0.045 * math.sin(a * 2 + 0.7) + 0.03 * math.sin(a * 5 + 2) - 0.07 * max(0, 1 - abs((a - 2.6 + math.pi) % TAU - math.pi) / 0.5)
    pos = lambda k, a, i, t: (math.cos(a) * cone_r(a, t), 430 * t * (1 + (rim(a) - 1) * t), math.sin(a) * cone_r(a, t))
    def col(k, a, i, t):
        f = fb(math.cos(a) * 5, t * 4, math.sin(a) * 5); c = cmix(C1, C2, 0.5 + 1.2 * f); c = cmix(c, C3, smooth01(0.1, 0.4, nz(a * 4, t * 1.5, 3)))
        if t > 0.82: c = cmix(c, hx("#B0482A"), 0.55)
        return cm(c, 1.0 + 0.25 * f)
    V = shell(B, [k / n * TAU for k in range(n)], ts, pos, col)
    inn = []   # the crater's inside, lit from below
    for k in range(n): p = V[-1][k].co; v = B.bm.verts.new((p.x * 0.6, p.y * 0.6, p.z - 34)); B.vcol[v] = hx("#E0602A"); inn.append(v)
    for k in range(n): f = B.bm.faces.new((V[-1][k], V[-1][(k + 1) % n], inn[(k + 1) % n], inn[k])); B.tag([f], C1, 0); f.smooth = True
    a = [k / 12 * TAU for k in range(12)]   # the lake of fire
    face(E, [(math.cos(q) * 34, 402, math.sin(q) * 34) for q in a], hx("#FFA040"))
    for m, a0 in enumerate(CONE_L):   # lava runnels down the gullies, breaking up and thinning out
        end = (0.12, 0.3, 0.2, 0.42)[m]; ns = 7 if low else 16; pr = None
        for i in range(ns + 1):
            t = 1.0 - (1.0 - end) * i / ns; aa = a0 + 0.10 * math.sin(t * 9 + m) + 0.05 * math.sin(t * 23); r = cone_r(aa, t) + 2.5
            w = (5.5 * (1 - 0.5 * i / ns) * (0.7 + 0.5 * abs(math.sin(i * 2.3 + m)))) * (0.12 if i == ns else 1) / max(60, r); y = 430 * t * (1 + (rim(aa) - 1) * t) + 2
            cur = [(math.cos(aa - w) * r, y, math.sin(aa - w) * r), (math.cos(aa + w) * r, y, math.sin(aa + w) * r)]
            if pr and not (i % 5 == 4 and not low):   # (a crust gap now and then)
                face(E, [pr[0], pr[1], cur[1], cur[0]], cmix(hx("#FF9030"), hx("#B02A10"), i / ns + 0.2 * math.sin(i * 1.7)))
            pr = cur


# ==== KYOGRE's sea bed ================================================================================================================
SEAR = [hx("#5E7C86"), hx("#4A6670"), hx("#74929A"), hx("#3E5660")]
GROW = [hx("#C0607A"), hx("#D08A4A"), hx("#8A6AB0"), hx("#5AA890")]


@model7("lib_seaarch", ao=0.15, top=0.45)
def seaarch(P):
    B, low = P.B, P.low
    rnd = random.Random(SEED + 21); vc = B.__dict__.setdefault("vcol", {})
    m = 7 if low else 11; n = 12 if low else 25; b0, b1 = -0.22, math.pi + 0.22; prev = None
    beds = [rnd.uniform(-0.12, 0.12) for _ in range(40)]
    for i in range(n + 1):
        t = i / n; b = b0 + (b1 - b0) * t; s = abs(math.cos(b))
        R = 40 + 2.5 * math.sin(b * 2 + 0.6); cx, cy = math.cos(b) * R, math.sin(b) * R * 0.98
        w = 5.0 + 5.0 * s ** 4 + 1.2 * math.sin(b * 3 + 1); er, eu = Vector((math.cos(b), math.sin(b), 0)), Vector((0, 0, 1))
        cur = []
        for k in range(m):
            a = k / m * TAU; d = er * math.cos(a) + eu * math.sin(a) * (1.25 + 0.35 * s); p = Vector((cx, cy, 0)) + d * w
            q = 1 + 0.28 * nz(p.x * 0.05 + 3, p.y * 0.05, p.z * 0.07) + 0.14 * fb(p.x * 0.12, p.y * 0.12 + 5, p.z * 0.12)
            bed = int((p.y + 30) / 3.3); q += beds[bed % 40] * 0.8   # flat sea-cut beds step in and out
            p = Vector((cx, cy, 0)) + d * w * q
            if math.cos(a) > 0.8 and s < 0.7: p.y = min(p.y, cy + w * 0.86)   # a worn flat back
            v = B.bm.verts.new(M(*p)); cur.append(v)
            c = cm(SEAR[bed % 4], 1.0 + 0.5 * fb(p.x * 0.1, p.y * 0.2, p.z * 0.1))
            g = nz(p.x * 0.09 + 11, p.y * 0.09, p.z * 0.09 + 2)
            if g > 0.2: c = cmix(c, GROW[int(abs(p.x * 0.07 + 9)) % 4], 0.75 * smooth01(0.2, 0.42, g))
            if d.y > 0.55: c = cmix(c, hx("#A8B8A8"), 0.5)   # silt lies on top
            vc[v] = c
        if prev:
            for k in range(m):
                f = B.bm.faces.new((prev[k], prev[(k + 1) % m], cur[(k + 1) % m], cur[k])); B.tag([f], SEAR[0], 0); f.smooth = True
        prev = cur
    if low: return
    for k in range(6):   # sponges and coral knobs, weed hanging from the span
        b = rnd.uniform(0.35, 2.8); w = 4.6; p = (math.cos(b) * (40 + w), math.sin(b) * (40 + w), rnd.uniform(-7, 7)); chunk(B, p, rnd.uniform(1.0, 2.6), GROW[k % 4], rnd, sq=0.8, smooth=True)
    for k in range(12):
        b = (0.45 if k % 2 else 2.05) + rnd.uniform(0, 0.65); x, z = math.cos(b) * 35, rnd.uniform(-4, 4); y = math.sin(b) * 35; L = rnd.uniform(3, 7.5); sw = rnd.uniform(-2, 2)   # (short, off the middle: the lens looks through)
        g1, g2 = hx("#5E8A4E"), hx("#8AB060")
        face(B, [(x - 0.8, y + 3, z), (x + 0.8, y + 3, z), (x + 0.9 + sw * 0.4, y - L * 0.5, z + 1), (x - 0.6 + sw * 0.4, y - L * 0.5, z + 1)], g1); face(B, [(x - 0.6 + sw * 0.4, y - L * 0.5, z + 1), (x + 0.9 + sw * 0.4, y - L * 0.5, z + 1), (x + sw, y - L, z)], g2)


def kelp(P, seed, stems):
    B, low = P.B, P.low
    rnd = random.Random(SEED + seed); G1, G2, G3 = hx("#4E7A38"), hx("#7CA04A"), hx("#3A5E34")
    for s in range(1 if low else stems):
        h = (1.0, 0.78, 0.6)[s]; a0 = rnd.uniform(0, TAU); bx, bz = math.cos(a0) * 0.03 * s, math.sin(a0) * 0.03 * s; f1, f2 = rnd.uniform(0, 6), rnd.uniform(0, 6)
        def ax(t): return Vector((bx + 0.055 * math.sin(t * 5 + f1) * t + 0.05 * t * t, h * t, bz + 0.05 * math.sin(t * 4 + f2) * t))
        n = 3 if low else 6
        pipe(B, [tuple(ax(i / n)) for i in range(n + 1)], [0.0085 * (1.3 - 0.8 * i / n) for i in range(n + 1)], 3, G3, 0, cap=False)
        nb = 7 if low else 12
        for k in range(nb):   # blades: wide at a third, folded on the rib, trailing upward in the current
            t = 0.12 + 0.88 * (k + 0.5) / nb; o = ax(t); a = a0 + k * 2.4; L = (0.15 if low else 0.13) * (1.15 - 0.45 * t) * rnd.uniform(0.8, 1.2); d = Vector((math.cos(a) + 0.5, 0, math.sin(a))).normalized(); sd = Vector((-d.z, 0, d.x)) * L * 0.17
            up = rnd.uniform(0.25, 0.8); p1 = o + d * L * 0.4 + Vector((0, L * up * 0.55, 0)); p2 = o + d * L * 0.95 + Vector((0, L * up * 0.8, 0)); c = cmix(G1, G2, rnd.random())
            f = face(B, [tuple(o), tuple(p1 + sd), tuple(p1)], cm(c, 0.85)); f = face(B, [tuple(o), tuple(p1), tuple(p1 - sd)], cm(c, 1.1))
            face(B, [tuple(p1), tuple(p1 + sd), tuple(p2)], c); face(B, [tuple(p1), tuple(p2), tuple(p1 - sd)], cm(c, 1.25))


model7("lib_kelp_a", ao=0.35, top=0.2)(lambda P: kelp(P, 31, 2))
model7("lib_kelp_b", ao=0.35, top=0.2)(lambda P: kelp(P, 32, 2))

DC1, DC2, DC3, DC4 = hx("#8E9C98"), hx("#74847F"), hx("#A8B4AC"), hx("#4C5C5A")


def shaft(B, o, d, r0, r1, y0, y1, sg, low, colf):
    fl = lambda k: (1.0 if k % 2 else 0.88)
    turn(B, o, d, [(r0, y0), ((r0 + r1) / 2 * 1.02, (y0 + y1) / 2), (r1, y1)], sg, DC1, colf=colf, rf=fl)


def drowncol(P, kind):
    B, low = P.B, P.low
    rnd = random.Random(SEED + {"a": 41, "b": 42, "c": 43}[kind]); Y = (0, 1, 0); sg = 10 if low else 20
    cf = lambda i, k: cm((DC2 if k % 2 else DC1), 1 + 0.12 * math.sin(k * 2.3 + i * 1.7))
    if kind == "c" and low:
        for x, L, z, r in ((6, 11, 0, 6.4), (20, 10, 1.4, 6.3)): turn(B, (x - L / 2, r * 0.82, z), (1, 0, 0.12 * z), [(0, 0.4), (r, 0), (r, L), (0, L - 0.4)], 8, DC1, colf=lambda i, k: cm((DC4, DC2 if k % 2 else DC1, DC4)[max(0, i) % 3], 1))
        return
    if kind == "c":   # three drums where they rolled apart, lying along +x
        for x, L, z, r in ((6, 11, 0, 6.4), (18.5, 9, 1.4, 6.3), (30, 8, -1.8, 6.0)):
            d = (1, 0, 0.12 * z); turn(B, (x - L / 2, r * 0.82, z), d, [(r * 0.86, 0), (r, 0.5)], sg, DC3); shaft(B, (x - L / 2, r * 0.82, z), d, r, r * 0.98, 0.5, L - 0.5, sg, low, cf); turn(B, (x - L / 2, r * 0.82, z), d, [(r * 0.98, L - 0.5), (r * 0.86, L)], sg, DC3)
            for e, s in ((0, -1), (L, 1)): turn(B, (x - L / 2 + e, r * 0.82, z), (s, 0, 0.12 * z * s), [(r * 0.87, 0), (1.2, 0.05), (0, -0.6)], 6 if low else 10, DC4)
    else:
        top = 50 if kind == "b" else 41
        turn(B, (0, 0, 0), Y, [(9.4, -3), (9.4, 1.6), (7.4, 4.6)] if low else [(9.4, -3), (9.4, 1.6), (8.8, 2.0), (8.4, 3.4), (7.6, 4.0), (7.4, 4.6)], 8 if low else 12, DC2, colf=lambda i, k: (DC2, DC3, DC1)[max(0, i) % 3])
        js = [4.6, top] if low else [4.6, 17, 29, top]
        for j in range(len(js) - 1):
            ox, oz = rnd.uniform(-0.35, 0.35), rnd.uniform(-0.35, 0.35); r = 7.0 - 0.02 * js[j]
            shaft(B, (ox, 0, oz), Y, r, r - 0.25, js[j] + 0.25, js[j + 1] - 0.25, sg, low, cf)
            if not low: turn(B, (ox, 0, oz), Y, [(r * 0.86, js[j] - 0.1), (r, js[j] + 0.25)], sg, DC4)
        if kind == "b":
            turn(B, (0, 0, 0), Y, [(6.6, 50), (9.8, 54.6)] if low else [(6.4, 49.6), (7.2, 50.2), (7.2, 51.2), (6.6, 51.6), (9.8, 54.6)], 8 if low else 14, DC3, colf=lambda i, k: (DC4, DC3, DC2, DC1)[max(0, i) % 4]); mbox(B, -10.4, 54.6, -10.4, 10.4, 57.4, 10.4, DC3, 0)
        else:   # snapped: a jagged stump
            ring = [B.bm.verts.new(M(math.cos(k / sg * TAU) * 6.1, 40.5 + rnd.uniform(0, 8) * (0.5 + 0.5 * math.cos(k / sg * TAU)), math.sin(k / sg * TAU) * 6.1)) for k in range(sg)]
            c0 = B.bm.verts.new(M(1.2, 41.5, 0)); lo = [B.bm.verts.new(M(math.cos(k / sg * TAU) * 6.2, 40.2, math.sin(k / sg * TAU) * 6.2)) for k in range(sg)]
            for k in range(sg):
                f = B.bm.faces.new((lo[k], lo[(k + 1) % sg], ring[(k + 1) % sg], ring[k])); B.tag([f], cf(0, k), 0); f = B.bm.faces.new((ring[k], ring[(k + 1) % sg], c0)); B.tag([f], DC3, 0)
    if not low:   # what grew on it since
        for k in range(8):
            a = rnd.uniform(0, TAU); y = rnd.uniform(0, 38); p = (math.cos(a) * 6.6, y, math.sin(a) * 6.6) if kind != "c" else (rnd.uniform(3, 32), 10.8, rnd.uniform(-3, 3)); chunk(B, p, rnd.uniform(0.7, 1.9), GROW[k % 4], rnd, sq=0.7, smooth=True)


for _k in "abc": model7("lib_drowncol_" + _k, ao=0.25, top=0.35, aoz=0)(lambda P, _k=_k: drowncol(P, _k))


@model7("lib_seacrystal", ao=0.3, top=0.0, bounce=0.38)
def seacrystal(P):
    B, low = P.B, P.low
    rnd = random.Random(SEED + 51); L = Vector((0.35, 0.8, 0.45)).normalized()
    for k in range(4 if low else 8):
        a = k * 2.4 + 0.4; q = 0 if k == 0 else rnd.uniform(0.12, 0.3); h = 1.0 if k == 0 else rnd.uniform(0.35, 0.8); r = rnd.uniform(0.07, 0.11) * (0.6 + 0.5 * h)
        d = Vector((math.cos(a) * q * 1.3, 1, math.sin(a) * q * 1.3)).normalized(); o = Vector((math.cos(a) * q, -0.08, math.sin(a) * q)); u = d.cross(Vector((0, 0, 1))).normalized(); w = d.cross(u); n = 5 if low else 6
        ring = lambda t, s, ph=0: [o + d * (h * t) + (u * math.cos(j / n * TAU + ph) + w * math.sin(j / n * TAU + ph)) * r * s for j in range(n)]
        A, C = ring(0, 0.72), ring(rnd.uniform(0.66, 0.8), 1.0); tip = o + d * h + u * r * 0.3
        for j in range(n):
            j1 = (j + 1) % n; nn = ((A[j] + A[j1]) * 0.5 - o).normalized(); s = 0.62 + 0.6 * max(0, nn.dot(L)) + 0.12 * (j % 2)
            face(B, [tuple(A[j]), tuple(A[j1]), tuple(C[j1]), tuple(C[j])], hx("#58C8E8"), cols=[cm(hx("#3AA6D8"), s), cm(hx("#3AA6D8"), s), cm(hx("#78E8FF"), s * 1.25), cm(hx("#78E8FF"), s * 1.25)])
            face(B, [tuple(C[j]), tuple(C[j1]), tuple(tip)], hx("#B0F0FF"), cols=[cm(hx("#70DCF4"), s), cm(hx("#70DCF4"), s), cm(hx("#E0FCFF"), min(1.1, s * 1.3))])


@model7("lib_seafan", ao=0.3, top=0.1)
def seafan(P):
    B, low = P.B, P.low
    n = 6 if low else 12; W1, W2 = hx("#D8D0D0"), hx("#8C8488")   # (tinted in code)
    def pt(k, r):   # a fan of ribs, cupped, its edge scalloped
        a = -1.15 + 2.3 * k / n; q = r * (0.86 + 0.14 * math.cos(k * math.pi) + 0.06 * math.sin(k * 2.1)) if r > 0.9 else r; return (math.sin(a) * q * 0.95, 0.06 + math.cos(a) * q * 0.94, 0.16 * r * r + 0.03 * math.sin(a * 5))
    for k in range(n):
        rs = (0.05, 0.55, 1.0) if low else (0.05, 0.4, 0.72, 1.0)
        for i in range(len(rs) - 1):
            c = lambda kk, r: cm(W1 if kk % 2 else W2, 0.75 + 0.45 * r)
            face(B, [pt(k, rs[i]), pt(k + 1, rs[i]), pt(k + 1, rs[i + 1]), pt(k, rs[i + 1])], W1, smooth=False, cols=[c(k, rs[i]), c(k + 1, rs[i]), c(k + 1, rs[i + 1]), c(k, rs[i + 1])])
    if not low: pipe(B, [(0, -0.05, 0), (0, 0.12, 0.01)], [0.05, 0.03], 5, W2, 0, cap=False)


# ==== LATIOS' containers (25 x 11 x 11, y 0 at the bottom; light, tinted in code) =====================================================
RUST1, RUST2 = hx("#8A5030"), hx("#5E3420")


def seacan3(P, open_):
    B, low = P.B, P.low
    rnd = random.Random(SEED + (62 if open_ else 61)); G1, G2, G3, DK = hx("#C4C0BA"), hx("#A09A92"), hx("#E4E0DA"), hx("#3E3832"); vc = B.__dict__.setdefault("vcol", {})
    dents = [(rnd.uniform(-8, 8), rnd.uniform(2, 9), rnd.uniform(1.6, 3.2), s) for s in (-1, 1, 1, -1)]
    def paint(x, y, sd, k):
        c = cm(G1, 0.66 if k % 2 else 1.1)
        if 6.6 < y < 9 and abs(x) < 10: c = cm(G3, 0.8 if k % 2 else 1.15)   # the line's painted band
        s = 0.6 * nz(x * 0.55 + sd, 3.1, 0) + 0.35 * (1 - y / 11) + 0.3 * nz(x * 0.3, y * 0.4, sd)   # rust runs down from the roof rail and up from the foot
        return cmix(c, RUST1 if k % 2 == 0 else RUST2, 0.95 * smooth01(0.16, 0.42, s))
    n = 5 if low else 11; yl = (0.7, 10.3) if low else (0.7, 6.0, 10.3)
    for sd in (-1, 1):
        prev = None
        for k in range(n * 2 + 1):
            q4, inn = (0.0, 0.40, 0.55, 0.88)[k % 4], k % 4 > 1; x = -11.4 + 22.8 * min(n * 2, (k // 4 + q4) * 4) / (n * 2) if not low else -11.4 + 22.8 * k / (n * 2); cur = []   # (mo1: pressed ribs - flat, slope, flat - on the same vertices)
            if low: inn = k % 2 == 1
            for y in yl:
                d = 4.75 if inn else 5.4
                for dx, dy, dr, ds in dents:
                    q = math.hypot(x - dx, y - dy) / dr
                    if ds == sd and q < 1.3 and not low: d -= 0.9 * (1 - q / 1.3)
                v = B.bm.verts.new(M(x, y, sd * d)); vc[v] = paint(x, y, sd * 4, 1 if inn else 0); cur.append(v)
            if prev:
                for j in range(len(yl) - 1): f = B.bm.faces.new((prev[j], prev[j + 1], cur[j + 1], cur[j])); B.tag([f], G1, 0); f.smooth = False; outward(B, f, (0, 0, sd))   # (mo1: one wall looked inwards)
            prev = cur
    m = 6 if low else 14; pr = None   # the roof: cross ribs, a sag, rust pools
    for k in range(m + 1):
        x = -11.4 + 22.8 * k / m; cur = []
        for z in ((-5.2, 5.2) if low else (-5.2, 0, 5.2)):
            v = B.bm.verts.new(M(x, 10.5 + (0.3 if k % 2 else -0.05) - (0.5 * math.exp(-(x - 3) ** 2 / 14) if z == 0 else 0), z)); r_ = nz(x * 0.22 + 7, z * 0.25, 1)
            vc[v] = cmix(cm(G1, 1.1 if k % 2 else 0.72), RUST1, 0.9 * smooth01(0.0, 0.32, r_)); cur.append(v)
        if pr:
            for j in range(len(cur) - 1): f = B.bm.faces.new((pr[j], pr[j + 1], cur[j + 1], cur[j])); B.tag([f], G1, 0); f.smooth = False; outward(B, f, (0, 1, 0))
        pr = cur
    for x in (-12.0, 12.0):   # posts with their castings
        for z in (-5.0, 5.0):
            mbox(B, x - 0.5, 0.8, z - 0.5, x + 0.5, 10.3, z + 0.5, G2, 0)
    for z in (-5.05, 5.05):
        for y in (0.1, 10.05): mbox(B, -11.5, y, z - 0.4, 11.5, y + 0.85, z + 0.4, G3 if y > 5 else RUST2, 0)
    if low: mbox(B, -12.1, 0.9, -4.5, -11.8, 10.1, 4.5, G2, 0)
    else:   # the blind end (it lies right at the lens): folded sheet, the painted band, rust from the foot
        prev = None
        for k in range(9):
            z = -4.5 + 9.0 * k / 8; cur = []
            for y in (0.9, 5.6, 10.1):
                v = B.bm.verts.new(M(-11.75 if k % 2 else -12.35, y, z)); s = 0.7 * nz(z * 0.5 + 3, y * 0.12, 5) + 0.4 * (1 - y / 10)
                vc[v] = cmix(cm(G3 if y > 5 and y < 6 else G1, 0.6 if k % 2 else 1.15), RUST1 if k % 2 == 0 else RUST2, 0.95 * smooth01(0.15, 0.45, s)); cur.append(v)
            if prev:
                for j in range(2): f = B.bm.faces.new((prev[j], prev[j + 1], cur[j + 1], cur[j])); B.tag([f], G1, 0); f.smooth = False; outward(B, f, (-1, 0, 0))
            prev = cur
    if open_: mbox(B, 7.0, 0.9, -4.6, 7.2, 10.1, 4.6, hx("#14110F"), 0); mbox(B, 7.2, 0.8, -4.6, 12, 1.0, 4.6, DK, 0)
    def leaf(o, t):   # a door leaf: pressed panel, lock bars with cams and handles, a placard
        t = Vector(t); nn = Vector((t.z, 0, -t.x))
        def q(a, y, d): return tuple(Vector(o) + t * a + nn * d + Vector((0, y, 0)))
        def bx(a0, a1, y0, y1, d0, d1, c): hexa(B, [q(a0, y0, d0), q(a1, y0, d0), q(a1, y0, d1), q(a0, y0, d1), q(a0, y1, d0), q(a1, y1, d0), q(a1, y1, d1), q(a0, y1, d1)], c, 0)
        bx(0, 4.5, 0.8, 10.4, 0, 0.35, G1)
        if low: return
        for y0, y1 in ((1.8, 4.6), (6.4, 9.2)): bx(0.35, 4.1, y0, y1, 0.35, 0.5, cm(RUST1, 1.1) if y0 < 3 else G3)
        for a in (1.2, 3.3): bx(a - 0.13, a + 0.13, 1.1, 9.9, 0.5, 0.78, DK); bx(a - 0.1, a + 1.0, 4.9, 5.25, 0.78, 1.0, G3)
    leaf((12.0, 0, 4.5), (0, 0, -1))
    leaf((12.0, 0, -4.5), (0.86, 0, -0.5)) if open_ else leaf((12.0, 0, 0.0), (0, 0, -1))


model7("lib_seacan_c", ao=0.2, top=0.28)(lambda P: seacan3(P, False))
model7("lib_seacan_d", ao=0.2, top=0.28)(lambda P: seacan3(P, True))


# ==== RAIKOU's standing stones (y -1..20, half width 3 at the foot, 1.8 deep; the tooled face looks along +z and -z) ====================
HW = [hx("#A29E96"), hx("#8A867E"), hx("#B8B4AA"), hx("#767268")]


def henge(P, seed, broken):
    """a split slab: four flat sides dressed in big tooled facets, arrises knocked off, a slanting head"""
    B, low = P.B, P.low
    rnd = random.Random(SEED + seed); vc = B.__dict__.setdefault("vcol", {}); H = 20.0
    nx, ny, nd = (2, 4, 1) if low else (3, 6, 2)
    wid = lambda t: 3.05 * (1 - 0.16 * t - 0.10 * math.sin(t * 3 + seed)); dep = lambda t: 1.75 * (1 - 0.2 * t)
    head = lambda x: H - (5.2 * smooth01(-0.7, 0.9, x) if broken else 1.7 * smooth01(-0.2, 1.0, x))   # the head: split on a slant
    lean = 0.5 if broken else -0.25
    per = [(-1 + 2 * i / nx, 1) for i in range(nx)] + [(1, 1 - 2 * i / nd) for i in range(nd)] + [(1 - 2 * i / nx, -1) for i in range(nx)] + [(-1, -1 + 2 * i / nd) for i in range(nd)]
    n = len(per); K = rnd.uniform(0, 50); V = []
    J = {}
    for j in range(ny + 1):
        t = j / ny; row = []
        for k, (u, w) in enumerate(per):
            corner = abs(u) > 0.99 and abs(w) > 0.99
            q = 0.94 if corner else 1.0
            jj = 0 if low else rnd.uniform(-0.09, 0.09)   # each blow took a different bite (more reads as speckle at this size)
            x = u * wid(t) * q + (jj if abs(u) > 0.99 else rnd.uniform(-0.18, 0.18)); z = w * dep(t) * q * (1.0 if abs(w) > 0.99 else 1.08) + (jj * 1.3 if abs(w) > 0.99 else 0)
            y = -1 + (head(u) + 1) * t + (0 if j in (0, ny) else rnd.uniform(-0.4, 0.4))
            v = B.bm.verts.new(M(x + lean * t * t * 1.6, y, z)); row.append(v)
        V.append(row)
    def tone(p, k, j):
        c = cmix(HW[1], HW[(k * 7 + j * 3 + seed) % 4], 0.35); c = cm(c, 0.98 + rnd.uniform(-0.035, 0.035)); y = p.z; g = nz(p.x * 0.35 + K, y * 0.16, p.y * 0.35)   # (one stone: the facets' own light tells them apart)
        if y < 3.4 and g > -0.1: c = cmix(c, hx("#6A7440"), 0.6 * (1 - y / 3.6))
        c = cmix(c, hx("#A8A070"), 0.4 * smooth01(0.2, 0.45, g))   # lichen
        c = cm(c, 1 - 0.2 * smooth01(0.05, 0.4, nz(p.x * 0.9 + K, y * 0.06, p.y * 0.9)))   # rain runs
        return c
    for j in range(ny):
        for k in range(n):
            q = (V[j][k], V[j][(k + 1) % n], V[j + 1][(k + 1) % n], V[j + 1][k])
            for tri in (((q[0], q[1], q[2]), (q[0], q[2], q[3])) if (j + k) % 2 else ((q[0], q[1], q[3]), (q[1], q[2], q[3]))):
                f = B.bm.faces.new(tri); B.tag([f], tone(f.calc_center_median(), k, j), 0); f.smooth = False
    top = V[-1]; c0 = sum((v.co for v in top), Vector()) / n; cv = B.bm.verts.new(c0 + Vector((0, 0, 0.25)))
    for k in range(n): f = B.bm.faces.new((top[k], top[(k + 1) % n], cv)); B.tag([f], cm(HW[2], 1.05 + 0.1 * (k % 2)), 0); f.smooth = False
    if low: return
    for s in (1, -1):   # the cut sign: a ring over a three-tined bolt, sunk (dark) with a worn lip
        yy = 12.4 if not broken else 9.6; z = s * (dep(yy / H) + 0.16); ox = lean * (yy / H) ** 2 * 1.6; cut, lip = hx("#4A463E"), hx("#C8C4B8")
        for i in range(8):
            a0, a1 = i / 8 * TAU, (i + 1) / 8 * TAU
            for r0, r1, c, dz in ((0.95, 1.3, cut, 0.02), (1.3, 1.42, lip, 0.05)): outward(B, face(B, [(ox + math.cos(a) * r, yy + math.sin(a) * r, z + s * dz) for a, r in ((a0, r0), (a1, r0), (a1, r1), (a0, r1))], c), (0, 0, s))
        for pts in (((-0.35, -1.6), (0.25, -1.6), (-0.15, -3.6), (-0.6, -3.4)), ((-0.6, -3.3), (0.75, -3.3), (0.7, -3.75), (-0.5, -3.75)), ((0.75, -3.3), (0.35, -3.6), (-0.25, -5.9), (-0.1, -5.9))):
            outward(B, face(B, [(ox + x, yy + y, z + s * 0.03) for x, y in pts], cut), (0, 0, s))
    for k in range(6):   # packing stones round the foot
        a = k / 6 * TAU + 0.4; chunk(B, (math.cos(a) * 3.3, 1.55, math.sin(a) * 2.3), rnd.uniform(0.45, 0.85), HW[k % 4], rnd, sq=0.7)


model7("lib_henge_a", ao=0.3, top=0.3)(lambda P: henge(P, 71, False))
model7("lib_henge_b", ao=0.3, top=0.3)(lambda P: henge(P, 72, True))


# ==== the observatory's annex (origin = the block's centre at the floor; 80 x 30 x 52, dome at x +14; its lit face looks along +z) =====
@model7("lib_obsannex", ("B", "E"), lod=True, ao=0.2, top=0.3)
def obsannex(P):
    B, E, low = P.B, P.E, P.low
    W1, W2, W3, DKK = hx("#8E90A0"), hx("#747686"), hx("#A8AAB8"), hx("#2A2C36"); Y = (0, 1, 0)
    rect = lambda y, i: [(-40 + i, y, -26 + i), (40 - i, y, -26 + i), (40 - i, y, 26 - i), (-40 + i, y, 26 - i)]
    loft(B, [rect(-0.5, -1.2), rect(3, -1.2), rect(3.6, 0), rect(25.4, 0), rect(26.2, -1.4), rect(28.6, -1.4), rect(30, 0)], lambda i, j, c: (W2, W3, W1, W3, W2, W3)[i] if i < 6 else W2, 0, caps=(False, True))
    for k in range(-3, 3 if not low else -3):   # pilasters between the windows: a face and two cheeks
        x0, x1 = k * 14 + 5.4, k * 14 + 8.6; A = [(x0, 26), (x0 + 0.5, 27.4), (x1 - 0.5, 27.4), (x1, 26)]
        for (xa, za), (xb, zb), d in zip(A, A[1:], ((-1, 0, 0.4), (0, 0, 1), (1, 0, 0.4))): outward(B, face(B, [(xa, 3.4, za), (xb, 3.4, zb), (xb, 25.6, zb), (xa, 25.6, za)], W3 if d[0] == 0 else W2), d)
    sg = 8 if low else 10
    turn(B, (14, 0, 0), Y, [(21.6, 30), (20, 34.6)] if low else [(21.6, 30), (21.4, 33.6), (20, 34.6)], sg, W2, colf=lambda i, k: (W1, W3, W2)[max(0, i) % 3])
    dome = [(20 * math.cos(q), 34.6 + 18.5 * math.sin(q)) for q in ([0, 0.55, 1.05, math.pi / 2] if low else [0, 0.4, 0.8, 1.2, math.pi / 2])]
    turn(B, (14, 0, 0), Y, dome, sg, W1, a0=math.pi / sg, colf=lambda i, k: cm(W3 if k % 2 else W1, 0.95))
    for s in (() if low else (-1, 1)): pipe(   # the shutter: a dark band up the front with raised cheeks
B, [(14 + s * 3.4, 34.6 + 18.9 * math.sin(q), 20.3 * math.cos(q)) for q in (0.05, 0.6, 1.1, 1.5)], [0.7] * 4, 3, W2, 0, cap=False)
    pr = None
    for q in (0.05, 0.6, 1.1, 1.5):
        cur = [(14 - 3, 34.6 + 18.9 * math.sin(q), 20.3 * math.cos(q)), (14 + 3, 34.6 + 18.9 * math.sin(q), 20.3 * math.cos(q))]
        if pr: outward(B, face(B, [pr[0], pr[1], cur[1], cur[0]], DKK), (0, 0.6, 1))
        pr = cur
    for k in range(-2, 3):   # the windows: sill, mullioned light
        x = k * 14; outward(B, face(B, [(x - 4.8, 10.8, 26.15), (x + 4.8, 10.8, 26.15), (x + 4.8, 21.2, 26.15), (x - 4.8, 21.2, 26.15)], DKK), (0, 0, 1))
        for s in (-1, 1): outward(E, face(E, [(x + (0.25 if s > 0 else -4), 12, 26.4), (x + (4 if s > 0 else -0.25), 12, 26.4), (x + (4 if s > 0 else -0.25), 20, 26.4), (x + (0.25 if s > 0 else -4), 20, 26.4)], hx("#FFD48A")), (0, 0, 1))


# ==== the vaults ======================================================================================================================
def icefall(P, seed):
    """a frozen fall down the wall (32 wide, y 0..1, bulging toward +z): ropes of ice, ledges, a splashed foot, hanging points"""
    B, low = P.B, P.low
    rnd = random.Random(SEED + seed); vc = B.__dict__.setdefault("vcol", {}); nx, ny = (4, 3) if low else (15, 6); K = rnd.uniform(0, 40)
    rope = [rnd.uniform(0.3, 1.0) for _ in range(nx + 1)]; hang = [0.95 + 0.05 * math.sin(i * 0.9 + K) for i in range(nx + 1)]
    I1, I2, I3 = hx("#5E8CB4"), hx("#A8CCE4"), hx("#E8F4FC"); V = []
    for j in range(ny + 1):
        t = j / ny; row = []
        for i in range(nx + 1):
            u = -1 + 2 * i / nx; e = 1 - abs(u) ** 6; rp = rope[i] * (1.0 if i % 2 else 0.35)
            z = (3.6 + 3.2 * rp * (0.75 + 0.25 * math.sin(t * 3 + i * 1.3 + K)) + 6.5 * (1 - t) ** 3 + 2.6 * nz(u * 1.6 + K, t * 1.6, 1)) * (0.25 + 0.75 * e)   # (never pressed flat: a clamped cell showed as a dark square)
            x = u * 16 * (1 + 0.14 * (1 - t) ** 3) + 0.8 * nz(u * 5, t * 3 + K, 2); y = t * (hang[i] if j == ny else 1.0)
            v = B.bm.verts.new(M(x, y, max(0, z))); c = cmix(I1, I2, 0.2 + rp * 0.75 + 0.35 * nz(u * 4, t * 1.5, K)); c = cmix(c, I3, 0.8 * (1 - t) ** 2 + (0.3 if i % 4 == 1 else 0)); vc[v] = c; row.append(v)
        V.append(row)
    for j in range(ny):
        for i in range(nx): f = B.bm.faces.new((V[j][i], V[j][i + 1], V[j + 1][i + 1], V[j + 1][i])); B.tag([f], I1, 0); f.smooth = True; outward(B, f, (0, 0.1, 1))


model7("lib_icefall_c", ao=0.2, top=0.2)(lambda P: icefall(P, 81))   # (_a / _b = the first try, not used)
model7("lib_icefall_d", ao=0.2, top=0.2)(lambda P: icefall(P, 82))


@model7("lib_icecrate", ao=0.25, top=0.3)
def icecrate(P):
    """a hunters' crate half out of the ice that took it (20 x 16 x 20 about the origin)"""
    B, low = P.B, P.low
    rnd = random.Random(SEED + 83); vc = B.__dict__.setdefault("vcol", {}); WD, WD2, IR = hx("#8A6A44"), hx("#6A4E30"), hx("#5A6068")
    def q(x, y, z): a = 0.5; return (x * math.cos(a) + z * math.sin(a), y + 0.16 * x + 1.5, z * math.cos(a) - x * math.sin(a))
    def bx(x0, y0, z0, x1, y1, z1, c): hexa(B, [q(x0, y0, z0), q(x1, y0, z0), q(x1, y0, z1), q(x0, y0, z1), q(x0, y1, z0), q(x1, y1, z0), q(x1, y1, z1), q(x0, y1, z1)], c, 0)
    for k in range(1 if low else 4): w = 12 if low else 3; bx(-6 + k * w, 1, -6, -6.2 + (k + 1) * w, 13, 6, WD if k % 2 else WD2)
    for y in (() if low else (1.5, 10.5)): bx(-6.4, y, -6.4, 6.4, y + 1.6, 6.4, IR)
    R = Rock(84, lambda t: 1.0 - 0.45 * t * t, planes=7, layers=3, y0=0.0, y1=1.0, joints=0, inset=0.05, tones=[hx("#A8CCE4"), hx("#88B4D4"), hx("#C8E2F2")], und=0.03)
    shell(B, R.angs(6 if low else 11), [R.rows(1)[0], R.rows(1)[-1]] if low else R.rows(1), lambda k, a, i, r: (math.cos(a) * R.rad(a, *r) * 11.5 - 1.5, r[0] * (9.5 + 3.5 * math.sin(a + 2)) - 0.6, math.sin(a) * R.rad(a, *r) * 11.5), lambda k, a, i, r: cmix(R.colour(a, *r), hx("#F0F8FF"), 0.5 * r[0]), centre=lambda x, z: 8.0, ccol=lambda x, z: hx("#E0F0FA"), rings=1, smooth=False)


def cavecol(P, seed):
    """a flowstone pillar: spread foot, waist, flaring into the roof; curtains, drip ledges (foot radius 1, y 0..1)"""
    B, low = P.B, P.low
    n = 7 if low else 17; K = seed * 3.1; T1, T2, T3 = hx("#8E8074"), hx("#6E6258"), hx("#ACA092")
    ts = (0.0, 0.05, 0.16, 0.6, 1.0) if low else (0.0, 0.03, 0.075, 0.14, 0.24, 0.4, 1.0)
    def rad(a, t):
        r = 0.66 + 0.4 * (1 - smooth01(0, 0.13, t)) + 0.3 * smooth01(0.62, 1.0, t)
        fl = abs(math.sin(a * 5 + K + 1.4 * math.sin(t * 9))); r *= 0.9 + 0.17 * fl + 0.16 * nz(math.cos(a) * 1.5 + K, t * 5, math.sin(a) * 1.5)
        return r + 0.05 * (1 if int(t * 60 + 2 * nz(a, t * 9, K)) % 3 == 0 else 0)
    def col(k, a, i, t): fl = abs(math.sin(a * 5 + K + 1.4 * math.sin(t * 9))); c = cmix(T2, T3 if fl > 0.7 else T1, fl); return cm(c, 0.95 + 0.4 * fb(math.cos(a) * 3, t * 14, math.sin(a) * 3))
    shell(B, [k / n * TAU for k in range(n)], ts, lambda k, a, i, t: (math.cos(a) * rad(a, t), t, math.sin(a) * rad(a, t)), col)


model7("lib_cavecol_a", ao=0.25, top=0.2)(lambda P: cavecol(P, 1))
model7("lib_cavecol_b", ao=0.25, top=0.2)(lambda P: cavecol(P, 2))


@model7("lib_frostdrift", ao=0.15, top=0.25)
def frostdrift(P):
    """wind-packed frost on the vault's floor (radius 1, y 0..~0.3, long lee side): ribbed back, a broken crust lip"""
    B, low = P.B, P.low
    n = 8 if low else 15; F1, F2, F3 = hx("#E6F0F8"), hx("#A6C2D8"), hx("#6E94B4")
    ed = lambda a: 0.82 + 0.14 * math.sin(a * 2 + 1) + 0.08 * math.sin(a * 5) + 0.05 * math.sin(a * 11)
    rows = ((1.0, 0.0), (0.72, 0.12)) if low else ((1.0, 0.0), (0.93, 0.07), (0.62, 0.17))
    pos = lambda k, a, i, r: (math.cos(a) * ed(a) * r[0], r[1] * (1 + 0.45 * math.sin(a + 0.6)) + (0.03 * math.sin(k * 2.4) if i else -0.02), math.sin(a) * ed(a) * r[0] * 0.78)
    shell(B, [k / n * TAU for k in range(n)], rows, pos, lambda k, a, i, r: cmix(F3 if i == 0 else F2, F1, 0.35 * i + 0.3 * (k % 2)), centre=lambda x, z: 0.24, ccol=lambda x, z: F1, rings=1, smooth=True)


def rubble(P, seed):
    """a heap of split blocks: a big bedded one, others lodged against it (unit radius, y 0..~1)"""
    B, low = P.B, P.low
    rnd = random.Random(SEED + seed); T = [hx("#8E8478"), hx("#746A60"), hx("#A89C8E"), hx("#665C54")]
    def block(c, sx, sy, sz, yaw, tilt, col):   # a wedge-split block: chamfered, each side its own shade
        ca, sa, ct, st = math.cos(yaw), math.sin(yaw), math.cos(tilt), math.sin(tilt); j = [[rnd.uniform(-0.16, 0.16) for _ in range(3)] for _ in range(8)]
        def w(p): x, y, z = p[0] * sx, p[1] * sy, p[2] * sz; x, y = x * ct - y * st, x * st + y * ct; return (c[0] + x * ca + z * sa, max(-0.12, c[1] + y), c[2] - x * sa + z * ca)
        co = lambda i, k: [(-1 + j[i * 4][0]) * k, (1 + j[i * 4 + 1][0]) * k, 0]
        def ring(y, k, i): return [w((sx_ * k + j[i * 4 + n][0], y + j[i * 4 + n][1], sz_ * k + j[i * 4 + n][2])) for n, (sx_, sz_) in enumerate(((-1, -1), (1, -1), (1, 1), (-1, 1)))]
        R0, R1, R2 = ring(-1, 1, 0), ring(0.72, 1, 1), ring(1, 0.74, 1)
        loft(B, [R0, R1, R2], lambda i, jx, cc: cm(col, 1.22 if i < 0 or jx < 0 else (1.12 if i == 1 else (0.72, 0.95, 1.05, 0.82)[jx % 4])), 0, caps=(False, True))
    block((0.05, 0.36, -0.05), 0.5, 0.5, 0.42, rnd.uniform(0, 3), 0.32, T[0]); block((-0.42, 0.2, 0.3), 0.36, 0.3, 0.3, rnd.uniform(0, 3), -0.4, T[1]); block((0.45, 0.16, 0.38), 0.3, 0.26, 0.34, rnd.uniform(0, 3), 0.2, T[2])
    if low: return
    block((0.4, 0.2, -0.42), 0.32, 0.28, 0.26, rnd.uniform(0, 3), -0.25, T[3]); block((-0.3, 0.62, -0.2), 0.26, 0.2, 0.3, rnd.uniform(0, 3), 0.55, T[2]); block((-0.55, 0.1, -0.4), 0.26, 0.2, 0.22, rnd.uniform(0, 3), 0.1, T[0])
    for k in range(5): a = rnd.uniform(0, TAU); d = rnd.uniform(0.75, 1.0); chunk(B, (math.cos(a) * d, 0.02, math.sin(a) * d), rnd.uniform(0.07, 0.15), T[k % 4], rnd)


model7("lib_rubble_a", ao=0.4, top=0.3)(lambda P: rubble(P, 91))
model7("lib_rubble_b", ao=0.4, top=0.3)(lambda P: rubble(P, 92))


@model7("lib_steelpanel", ao=0.0, top=0.25)
def steelpanel(P):
    """a wall bay of the deep lab, x -13..13, y 0..90, back at z 0, face at z 4 (frame at 5): plates, ribs, a louvre, bolts, a hazard foot"""
    B, low = P.B, P.low
    S1, S2, S3, SD, RS = hx("#8E929C"), hx("#747882"), hx("#A8ACB4"), hx("#30333A"), hx("#8A5A3C"); vc = B.__dict__.setdefault("vcol", {})
    def bar(x0, y0, x1, y1, z0, z1, c, tall):   # a proud bar: its face and the two long cheeks
        lt, dk = cm(c, 1.1), cm(c, 0.66)
        outward(B, face(B, [(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], lt), (0, 0, 1))
        for s in (-1, 1):
            if tall: x = x0 if s < 0 else x1; outward(B, face(B, [(x, y0, z0), (x, y0, z1), (x, y1, z1), (x, y1, z0)], dk), (s, 0, 0))
            else: y = y0 if s < 0 else y1; outward(B, face(B, [(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], cm(c, 1.3) if s > 0 else dk), (0, s, 0))
    for s in (-1, 1):   # the frame's stanchions: a proud flange on a deeper web (seen from the side too)
        x0, x1 = min(s * 13, s * 10.6), max(s * 13, s * 10.6)
        mbox(B, x0, 0, 0, x1, 90, 5, S2, 0)
    # its back (the chase runs behind the wall): the bare plate and its cross ribs
    outward(B, face(B, [(-10.6, 0, 0.8), (10.6, 0, 0.8), (10.6, 90, 0.8), (-10.6, 90, 0.8)], S1, cols=[cm(RS, 0.8), cm(S1, 0.6), cm(S1, 0.75), cm(S1, 0.5)]), (0, 0, -1))
    if not low:
        for y in (14, 44, 74):
            outward(B, face(B, [(-10.6, y, -0.6), (10.6, y, -0.6), (10.6, y + 4, -0.6), (-10.6, y + 4, -0.6)], cm(S3, 1.25)), (0, 0, -1))
            for yy_, s in ((y, -1), (y + 4, 1)): outward(B, face(B, [(-10.6, yy_, 0.8), (10.6, yy_, 0.8), (10.6, yy_, -0.6), (-10.6, yy_, -0.6)], S3 if s > 0 else SD), (0, s, 0))
    for y in ((3,) if low else (3, 31, 60, 88)): bar(-10.6, y - 1.6, 10.6, y + 1.6, 3.2, 4.8, S3, False)
    bays = ((5, 86),) if low else ((5, 29), (33, 58), (62, 86))
    for i, (y0, y1) in enumerate(bays):   # the plates: streaked, each with its own stiffening
        yy = [y0, (y0 + y1) / 2, y1]; xs = (-10.6, 0, 10.6) if low else (-10.6, -5.3, 0, 5.3, 10.6)
        G = [[B.bm.verts.new(M(x, y, 3.2)) for x in xs] for y in yy]
        for r, y in zip(G, yy):
            for v, x in zip(r, xs): vc[v] = cmix(cm(S1, 0.8 + 0.5 * nz(x * 0.3, y * 0.05, 2)), RS, 0.8 * smooth01(0.05, 0.4, nz(x * 0.35, y * 0.04, 9)))
        for a in range(2):
            for b in range(len(xs) - 1): f = B.bm.faces.new((G[a][b], G[a][b + 1], G[a + 1][b + 1], G[a + 1][b])); B.tag([f], S1, 0); f.smooth = False; outward(B, f, (0, 0, 1))
        if low: continue
        if i == 1:   # louvres
            outward(B, face(B, [(-8, y0 + 4, 3.3), (8, y0 + 4, 3.3), (8, y1 - 4, 3.3), (-8, y1 - 4, 3.3)], SD), (0, 0, 1))
            for k in range(5): y = y0 + 5.4 + k * 3; outward(B, face(B, [(-7.4, y, 4.7), (7.4, y, 4.7), (7.4, y + 1.9, 3.5), (-7.4, y + 1.9, 3.5)], S3), (0, 0.5, 1))
        else:
            for x in (-5.3, 5.3): bar(x - 0.8, y0 + 1, x + 0.8, y1 - 1, 3.2, 4.6, S2, True)
            if i == 0:
                for k in range(5): x = -9.5 + k * 4; outward(B, face(B, [(x, 6, 3.35), (x + 2, 6, 3.35), (x + 3.6, 11, 3.35), (x + 1.6, 11, 3.35)], HAZ), (0, 0, 1))
            else: bar(-3.6, y0 + 8, 3.6, y0 + 15, 3.2, 4.0, S3, False)


# ==== end of the models


manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_cpcmod3.py", "seed": SEED, "assets": {}}
for name, fn in MODELS.items():
    if ONLY and not any(name == q or (q.endswith("*") and name.startswith(q[:-1])) for q in ONLY): continue
    reset()
    try: fn()
    except Exception as ex:
        import traceback; traceback.print_exc(); print("FAILED", name, ex); continue
    if not any(o.type == "MESH" and len(o.data.polygons) for o in bpy.context.scene.objects): print("EMPTY", name); continue
    LIMIT = 60000
    for nm, p, tris in export_parts(name): manifest["assets"][nm] = {"faces": tris, "bytes": os.path.getsize(p)}
print("DONE", len(manifest["assets"]), "files,", sum(a["bytes"] for a in manifest["assets"].values()) // 1024, "KB")
