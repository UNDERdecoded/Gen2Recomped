# COLOSSEUM+ asset library (CPLUS-POLISH round 2, 2026-12-23, tag "-- cpol2"): ORIGINAL pieces for the Colosseum+ look / feel
# leftovers - built headless from code (no disc data, no reference image; seeded):
#   * lib_cpol2_q_spur       SPRINGSTONE QUARRY: a STEPPED CORNER SPUR of cut stone - three benches stepping down and out round a
#                            terrace's corner (an L in plan: the terrace stands in the -x / -z quadrant at f 0, i.e. the piece
#                            hugs its SOUTH-EAST corner), each bench laid in courses of separate blocks (varied length, height,
#                            standing out by its own amount, chipped arrises, dark joints), ragged ends, offcuts at the foot
#   * lib_cpol2_q_collapse   SPRINGSTONE QUARRY: a PARTIAL COLLAPSE - a scree cone of broken stone heaped against a face (the face
#                            at z 0, the heap spilling south), tumbled cut blocks lying at every angle on it
#   * lib_cpol2_sunk_skiff   BARNACLE BAR: a HALF-SUNK SKIFF - a clinker-planked hull listing and down by the stern, its bow up
#                            out of the water, gunwales, a thwart, the hold packed with grey silt, a snapped oar, weed on the
#                            planks (reads as a boat from above, not as a ladder of ribs)
#   * lib_cpol2_bar_spine    BARNACLE BAR: a low REEF SPINE - a run of layered, sea-worn rock ledges (wet dark foot, barnacle
#                            crust, pale crowns, tide-pool hollows with water in them) that breaks the bar's flat sand
#                            (cpol3: a broken chain of pale flat reef shelves, not one dark ridge)
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y = the field's south (f 0).
# Run headless (TEMP / TMP / BLENDER_USER_* in a kit on D:):
#   blender -b --factory-startup --python make_library_models_cpol2.py -- <outdir> [name,name,...]
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models_j1.py"), encoding="utf-8").read()
exec(_src.split(chr(10) + "# ---- run ---")[0])   # j1's helpers (and mp1's / the base library's): tex_cutstone, prism, OCHRE ...
MODELS.clear()
SEEDC = 2323

QUARRY_BANDS = [hx("#E6CDA0"), hx("#D8B989"), hx("#E0C496"), hx("#CBA77A")]
TINTS = [(1.0, 1.0, 1.0, 1), (0.95, 0.93, 0.89, 1), (1.0, 0.97, 0.91, 1), (0.9, 0.86, 0.8, 1), (0.97, 0.95, 0.93, 1), (0.86, 0.82, 0.76, 1)]
CORE, JOINT = hx("#5E4A36"), hx("#7A6248")
S_TEX = 22.0


def F(x, z, y):
    """field-local (x east, z south, y up) -> Blender (X, Y = -z, Z = y)"""
    return (x, -z, y)


def lay_side(B, st, a, b, nrm, zs, rnd, lens=(7.0, 15.0), out=(0.3, 2.2), back_d=2.6):
    """courses of separate cut blocks along a -> b (Blender XY), outward normal nrm; zs = the course heights. The last course's
    top is exactly zs[-1]. Each block: a front face standing out by its own amount, its chipped top sloping back."""
    L = math.hypot(b[0] - a[0], b[1] - a[1])
    if L < 1.0: return 0
    tx, ty = (b[0] - a[0]) / L, (b[1] - a[1]) / L
    n = 0
    for k in range(len(zs) - 1):
        z0, z1 = zs[k], zs[k + 1]
        top = (k == len(zs) - 2)
        t = -rnd.uniform(0, 3.0)
        while t < L:
            ln = rnd.uniform(*lens)
            t0, t1 = max(-0.6, t + 0.3), min(L + 0.6, t + ln - 0.3)
            t += ln
            if t1 - t0 < 2.0: continue
            o = rnd.uniform(*out)
            zb, zt = z0 + 0.15, z1 - (0.0 if top else 0.3)
            chip = rnd.uniform(0.15, 0.5) if top else rnd.uniform(0.4, 1.5)
            def P(tt, d, z): return (a[0] + tx * tt + nrm[0] * d, a[1] + ty * tt + nrm[1] * d, z)
            v = [B.bm.verts.new(P(t0, o, zb)), B.bm.verts.new(P(t1, o, zb)), B.bm.verts.new(P(t1, o, zt - chip)), B.bm.verts.new(P(t0, o, zt - chip)),
                 B.bm.verts.new(P(t1, -back_d, zt)), B.bm.verts.new(P(t0, -back_d, zt))]
            f1 = B.bm.faces.new((v[0], v[1], v[2], v[3]))
            f2 = B.bm.faces.new((v[3], v[2], v[4], v[5]))
            B.tag([f1, f2], TINTS[rnd.randrange(len(TINTS))], st)
            f1.smooth = f2.smooth = True
            ou, ov = rnd.uniform(0, 1), rnd.uniform(0, 1)
            for l in f1.loops:
                tt = (l.vert.co.x - a[0]) * tx + (l.vert.co.y - a[1]) * ty
                l[B.uv].uv = (ou + tt / S_TEX, ov + l.vert.co.z / S_TEX)
            for l in f2.loops:
                tt = (l.vert.co.x - a[0]) * tx + (l.vert.co.y - a[1]) * ty
                dd = (l.vert.co.x - a[0]) * nrm[0] + (l.vert.co.y - a[1]) * nrm[1]
                l[B.uv].uv = (ou + tt / S_TEX, ov + (zt - chip + (o - dd)) / S_TEX)
            n += 1
    return n


def courses(h, rnd, lo=5.5, hi=10.0):
    zs = [0.0]
    while zs[-1] < h - 0.5:
        zs.append(min(h, zs[-1] + rnd.uniform(lo, hi)))
    if len(zs) > 2 and h - zs[-2] < 3.0: zs.pop(-2)
    zs[-1] = h
    return zs


def bench(B, st, vc, x0, z0, x1, z1, h, sides, rnd):
    """one cut-stone bench (field-local rect, top h): its dark core, block courses on the listed open sides ('s' 'n' 'e' 'w'),
    its top in slabs with dark joints"""
    X0, X1, Y0, Y1 = x0, x1, -z1, -z0          # (Blender: Y = -z)
    prism(B, [(X0 + 0.2, Y0 + 0.2), (X1 - 0.2, Y0 + 0.2), (X1 - 0.2, Y1 - 0.2), (X0 + 0.2, Y1 - 0.2)], 0, h - 0.3, CORE, vc, cap=True)
    zs = courses(h, rnd)
    n = 0
    SIDE = {"s": ((X0, Y0), (X1, Y0), (0, -1)), "e": ((X1, Y0), (X1, Y1), (1, 0)), "n": ((X1, Y1), (X0, Y1), (0, 1)), "w": ((X0, Y1), (X0, Y0), (-1, 0))}
    for s in sides:
        a, b, nrm = SIDE[s]
        n += lay_side(B, st, a, b, nrm, zs, rnd)
    # the top: slabs a little worn (each its own tilt of a few tenths), dark joints between them
    y = Y0
    while y < Y1 - 0.5:
        dy = min(Y1 - y, rnd.uniform(6.0, 12.0))
        if Y1 - (y + dy) < 3.0: dy = Y1 - y
        x = X0
        while x < X1 - 0.5:
            dx = min(X1 - x, rnd.uniform(7.0, 16.0))
            if X1 - (x + dx) < 3.0: dx = X1 - x
            g = 0.25
            hz = [h - rnd.uniform(0.0, 0.35) for _ in range(4)]
            q = [(x + g, y + g, hz[0]), (x + dx - g, y + g, hz[1]), (x + dx - g, y + dy - g, hz[2]), (x + g, y + dy - g, hz[3])]
            fq = B.quad(q, TINTS[rnd.randrange(len(TINTS))], st)
            ou, ov = rnd.uniform(0, 1), rnd.uniform(0, 1)
            for l in fq.loops: l[B.uv].uv = (ou + l.vert.co.x / S_TEX, ov + l.vert.co.y / S_TEX)
            x += dx
        y += dy
    return n


def tbox(B, c, s, yaw, pitch, roll, color, mi):
    """a box turned about all three axes (a tumbled block), its UVs from its own faces"""
    cy, sy, cp, sp, cr, sr = math.cos(yaw), math.sin(yaw), math.cos(pitch), math.sin(pitch), math.cos(roll), math.sin(roll)
    def rot(p):
        x, y, z = p
        y, z = y * cr - z * sr, y * sr + z * cr          # roll about X
        x, z = x * cp + z * sp, -x * sp + z * cp         # pitch about Y
        x, y = x * cy - y * sy, x * sy + y * cy          # yaw about Z
        return (c[0] + x, c[1] + y, c[2] + z)
    hx_, hy_, hz_ = s[0] / 2, s[1] / 2, s[2] / 2
    P = [rot((sx * hx_, sy_ * hy_, sz * hz_)) for sz in (-1, 1) for sy_ in (-1, 1) for sx in (-1, 1)]
    V = [B.bm.verts.new(p) for p in P]
    idx = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    faces = []
    for q in idx:
        try: faces.append(B.bm.faces.new([V[i] for i in q]))
        except ValueError: pass
    B.tag(faces, color, mi)
    ou, ov = random.random(), random.random()
    for f in faces:
        nrm = f.normal if f.normal.length > 0 else Vector((0, 0, 1))
        for l in f.loops:
            co = l.vert.co
            if abs(nrm.z) > 0.6: l[B.uv].uv = (ou + co.x / S_TEX, ov + co.y / S_TEX)
            elif abs(nrm.x) > abs(nrm.y): l[B.uv].uv = (ou + co.y / S_TEX, ov + co.z / S_TEX)
            else: l[B.uv].uv = (ou + co.x / S_TEX, ov + co.z / S_TEX)
    return faces


# ---- SPRINGSTONE QUARRY: the stepped corner spur ---------------------------------------------------------------------
# (field-local at f 0: the terrace's corner at the origin, the terrace in x <= 0, z <= 0; three benches stepping down and out)
SPUR_TIERS = [  # h, [ (x0, z0, x1, z1, open sides) ... ]  - the south arm and the east arm of each bench
    (32.0, [(-22.0, 0.0, 0.0, 8.0, "sw"), (0.0, -16.0, 7.0, 8.0, "esn")]),
    (20.0, [(-31.0, 8.0, 0.0, 15.0, "sw"), (7.0, -24.0, 13.0, 15.0, "esn"), (0.0, 8.0, 7.0, 15.0, "s")]),
    (9.0, [(-15.0, 15.0, 0.0, 21.0, "sw"), (13.0, -10.0, 19.0, 21.0, "esn"), (0.0, 15.0, 13.0, 21.0, "s")]),
]
SPUR_FOOT = [(-31.0, 0.0, 19.0, 21.0), (0.0, -24.0, 19.0, 21.0)]   # (the collision: plus/jump/JumpSites' quarry outworks)


@model
def lib_cpol2_q_spur():
    name = "lib_cpol2_q_spur"
    rnd = random.Random(SEEDC + 1)
    B = Builder()
    st = B.mat(material(name + "_stone", tex_cutstone(name + "_cut", QUARRY_BANDS, seed=31)))
    vc = B.mat(material(name + "_vc"))
    n = 0
    for h, rects in SPUR_TIERS:
        for (x0, z0, x1, z1, sides) in rects:
            # ragged: each bench a little shorter / longer than its neighbour's line (no straight stair)
            j = rnd.uniform(-1.5, 1.5)
            n += bench(B, st, vc, x0 + (j if "w" in sides else 0), z0 + (j if "n" in sides else 0), x1, z1, h + rnd.uniform(-1.2, 0.6), sides, rnd)
    # offcuts and spalls at the foot of the benches (outside the footprint's edge)
    for _ in range(9):
        if rnd.random() < 0.6: x, z = rnd.uniform(-30, 18), rnd.uniform(21.5, 26)
        else: x, z = rnd.uniform(19.5, 24), rnd.uniform(-20, 20)
        s0 = rnd.uniform(1.6, 3.8)
        tbox(B, F(x, z, s0 * 0.3), (s0 * rnd.uniform(1.0, 1.7), s0, s0 * 0.7), rnd.uniform(0, 3.1), rnd.uniform(-0.3, 0.3), rnd.uniform(-0.3, 0.3), TINTS[rnd.randrange(6)], st)
    print("QUARRY spur blocks", n)
    B.finish(name, ao=0.3, top=0.32, bounce=0.08)


# ---- SPRINGSTONE QUARRY: a partial collapse -------------------------------------------------------------------------
COLLAPSE_FOOT = (-13.0, 0.0, 13.0, 15.0)   # field-local rect (the face at z 0)


@model
def lib_cpol2_q_collapse():
    name = "lib_cpol2_q_collapse"
    rnd = random.Random(SEEDC + 2)
    B = Builder()
    st = B.mat(material(name + "_stone", tex_cutstone(name + "_cut", QUARRY_BANDS, seed=37)))
    vc = B.mat(material(name + "_vc"))
    # the scree cone: a heightfield over the footprint, highest against the face, falling away south and to the sides
    NX, NZ = 9, 6
    x0, z0, x1, z1 = COLLAPSE_FOOT
    H = 15.0
    def hgt(x, z):
        u = (z - z0) / (z1 - z0)
        w = 1.0 - min(1.0, abs(x) / (x1 - 1.0)) ** 2
        return max(0.0, H * (1.0 - u) ** 1.25 * (0.35 + 0.65 * w) + 1.6 * noise.noise(Vector((x * 0.21, z * 0.27, 3.3))) * (1.0 - u))
    G = []
    for j in range(NZ + 1):
        row = []
        for i in range(NX + 1):
            x = x0 + (x1 - x0) * i / NX
            z = z0 + (z1 - z0) * j / NZ
            if j == 0: z -= 1.2          # (tucked into the face)
            yy = hgt(x, z) if (0 < i < NX and j < NZ) else 0.0
            row.append(B.bm.verts.new(F(x, z, yy)))
        G.append(row)
    SCREE = hx("#CDB088")
    for j in range(NZ):
        for i in range(NX):
            f = B.bm.faces.new((G[j][i], G[j + 1][i], G[j + 1][i + 1], G[j][i + 1]))
            B.tag([f], SCREE if (i + j) % 3 else hx("#BFA27A"), st)
            f.smooth = True
            for l in f.loops: l[B.uv].uv = (l.vert.co.x / 14.0, l.vert.co.y / 14.0)
    # tumbled cut blocks on the heap (bigger ones near the foot - they rolled furthest), a few standing on end at the face
    for k in range(17):
        x = rnd.uniform(x0 + 2, x1 - 2)
        z = rnd.uniform(z0 + 1, z1 - 1)
        big = rnd.random() < 0.35
        L, W, Hh = (rnd.uniform(6, 10), rnd.uniform(4, 6), rnd.uniform(4, 6.5)) if big else (rnd.uniform(3, 6), rnd.uniform(2.4, 4), rnd.uniform(2, 3.6))
        yb = hgt(x, z) + Hh * 0.25
        tbox(B, F(x, z, yb), (L, W, Hh), rnd.uniform(0, 3.14), rnd.uniform(-0.6, 0.6), rnd.uniform(-0.5, 0.5), TINTS[rnd.randrange(6)], st)
    for k in range(3):   # slabs leaning on the face
        x = rnd.uniform(-9, 9)
        tbox(B, F(x, 2.4, 6.5), (rnd.uniform(5, 8), 1.8, rnd.uniform(9, 13)), rnd.uniform(-0.3, 0.3), 0.0, rnd.uniform(0.25, 0.45), TINTS[rnd.randrange(6)], st)
    for _ in range(6):
        B.blob(F(rnd.uniform(x0, x1), rnd.uniform(z1 - 2, z1 + 3), 0), (rnd.uniform(1.0, 2.2), rnd.uniform(0.9, 1.8), rnd.uniform(0.6, 1.2)), 1, 1.0, hx("#D8B989"), vc, rnd, amp=0.3)
    B.finish(name, ao=0.38, top=0.32, bounce=0.08)


# ---- BARNACLE BAR: the half-sunk skiff ---------------------------------------------------------------------------------
@model
def lib_cpol2_sunk_skiff():
    name = "lib_cpol2_sunk_skiff"
    rnd = random.Random(SEEDC + 3)
    B = Builder()
    wood = B.mat(material(name + "_planks", tex_planks(name + "_planks", hx("#8A6E50"), hx("#5A4430"), seed=23, w=32, h=32, boards=4)))
    vc = B.mat(material(name + "_vc"))
    W = hx("#FFFFFF")
    HULL_IN, SILT, WEED, PAINT = hx("#6E5640"), hx("#8E8A7E"), hx("#4E5A2E"), hx("#B8C8C0")
    LEN, BEAM, DEPTH = 34.0, 11.0, 6.0
    # the hull: stations along X (bow at +X), each a U of points; the boat lists (roll) and is down by the stern (pitch),
    # so the stern half lies under the water (the water at z ~0.8: the room's lake)
    NS, NU = 10, 7
    roll, pitch = 0.22, 0.12
    def place(p):
        x, y, z = p
        y, z = y * math.cos(roll) - z * math.sin(roll), y * math.sin(roll) + z * math.cos(roll)
        x, z = x * math.cos(pitch) - z * math.sin(pitch), x * math.sin(pitch) + z * math.cos(pitch)
        return (x, y, z - 2.6)
    def sec(t):   # half-beam and the sheer (gunwale height) at t in 0..1 (0 = stern, 1 = bow)
        hb = BEAM / 2 * (math.sin(math.pi * min(1.0, 0.15 + t * 0.95)) ** 0.7) * (0.92 if t < 0.1 else 1.0)
        sheer = DEPTH + 1.6 * (t - 0.4) ** 2 * 3.0
        return max(0.4, hb), sheer
    outer, inner = [], []
    for i in range(NS + 1):
        t = i / NS
        x = -LEN / 2 + LEN * t
        hb, sh = sec(t)
        ro, ri = [], []
        for j in range(NU + 1):
            a = math.pi * j / NU            # 0 = port gunwale, pi = starboard gunwale, the keel at pi/2
            y = -math.cos(a) * hb
            z = sh - math.sin(a) * sh
            # clinker: each strake's lower edge steps out a little
            lap = 0.25 if j % 2 else 0.0
            ro.append(B.bm.verts.new(place((x, y * (1.0 + lap / max(1.0, hb)), z))))
            ri.append(B.bm.verts.new(place((x, y * 0.88, z + 0.5 if 0 < j < NU else z))))
        outer.append(ro); inner.append(ri)
    for i in range(NS):
        for j in range(NU):
            f = B.bm.faces.new((outer[i][j], outer[i + 1][j], outer[i + 1][j + 1], outer[i][j + 1]))
            B.tag([f], W if j % 2 else hx("#E8E0D0"), wood)
            for l in f.loops: l[B.uv].uv = (l.vert.co.x / 12.0, (j + (0.5 if l.vert in (outer[i][j + 1], outer[i + 1][j + 1]) else 0.0)) / NU)
            g = B.bm.faces.new((inner[i][j + 1], inner[i + 1][j + 1], inner[i + 1][j], inner[i][j]))
            B.tag([g], HULL_IN, wood)
            for l in g.loops: l[B.uv].uv = (l.vert.co.x / 12.0, j / NU)
    # the gunwales (cap rails joining outer and inner) and a paint band
    for i in range(NS):
        for j in (0, NU):
            f = B.bm.faces.new((outer[i][j], inner[i][j], inner[i + 1][j], outer[i + 1][j]) if j == 0 else (inner[i][j], outer[i][j], outer[i + 1][j], inner[i + 1][j]))
            B.tag([f], PAINT, vc)
    # the transom (stern) and the stem (bow post)
    tr = [outer[0][j] for j in range(NU + 1)]
    try:
        f = B.bm.faces.new(tr); B.tag([f], hx("#7A6046"), wood)
    except ValueError: pass
    bow = place((LEN / 2 + 1.2, 0, sec(1.0)[1] + 0.8))
    bot = place((LEN / 2 - 0.5, 0, 0.0))
    B.box(((bow[0] + bot[0]) / 2, 0, (bow[2] + bot[2]) / 2), (1.2, 1.0, max(1.0, bow[2] - bot[2])), hx("#6A5038"), vc, rot=0.0)
    # the silted hold: a grey mound inside, lumpy, filling the stern half up past the water
    for k in range(5):
        t = 0.12 + k * 0.15
        x = -LEN / 2 + LEN * t
        hb, sh = sec(t)
        B.blob(place((x, 0, sh * 0.35)), (LEN * 0.09, hb * 0.75, 1.9), 1, 1.0, SILT, vc, rnd, amp=0.25)
    # a thwart (seat) across, a snapped oar lying over the gunwale, weed on the planks at the waterline
    for t in (0.42, 0.7):
        x = -LEN / 2 + LEN * t
        hb, sh = sec(t)
        p0 = place((x, 0, sh - 1.4))
        B.box(p0, (2.2, hb * 1.75, 0.6), hx("#8A6E50"), vc, rot=0.0)
    o0, o1 = place((4.0, -BEAM / 2 - 3.5, DEPTH - 0.6)), place((15.0, BEAM / 2 - 1.0, DEPTH + 0.2))
    bar = Vector(o1) - Vector(o0)
    B.cyl(((o0[0] + o1[0]) / 2, (o0[1] + o1[1]) / 2, (o0[2] + o1[2]) / 2), 0.35, 0.35, bar.length, 6, hx("#9A7A56"), vc, rot=(0, math.pi / 2))
    B.box(place((3.0, -BEAM / 2 - 4.2, DEPTH - 0.8)), (3.2, 1.6, 0.3), hx("#9A7A56"), vc, rot=0.3)
    for k in range(9):
        x = rnd.uniform(-LEN / 2 + 2, LEN / 2 - 4)
        side = rnd.choice((-1, 1))
        t = (x + LEN / 2) / LEN
        hb, sh = sec(t)
        B.blob(place((x, side * (hb + 0.2), 2.2)), (rnd.uniform(1.2, 2.4), 0.4, rnd.uniform(0.6, 1.2)), 1, 1.0, WEED, vc, rnd, amp=0.3, flat_bottom=False)
    B.finish(name, ao=0.3, top=0.3, bounce=0.06)


# ---- BARNACLE BAR: a low reef spine ----------------------------------------------------------------------------------
# (cpol2 by eye: a first try of stacked polygon slabs read as a ring of stepping-stone pucks) - one continuous RIDGE of
# sea-worn rock: a heightfield strip ~90 u long, its crest wandering and rising / falling along its length, its flanks
# sinking under the sand, coloured by height (wet dark foot, grey flanks, pale salt-crusted crest), flat-shaded facets;
# barnacle crusts at the foot and tide-pool hollows with water on the crest
#
# cpol3 (coordinator: "the bar spine still reads as a dark log"): the one continuous ridge (a long even tube, grey-dark
# flanks) is gone - the reef is now a BROKEN CHAIN OF FLAT REEF SHELVES: five separate pads with ragged outlines and sand
# between them, each a low wave-cut table (a wide lower shelf ~1-2.5 u and a smaller upper cap ~3-4.5 u, battered sides),
# their tops pale and salt-crusted (they catch the light from above - the camera's view), the wet band only a thin dark
# foot, pink coralline crust and barnacle clusters on the shelf edges, tide pools sunk in the lower shelves, weed at the
# foot. The texture is a PALE speckle (the vertex colours multiply it: the old mid-grey speckle darkened every face).
def _pad_ring(cx, cy, a, b, rot, n, seed, rag=0.22):
    """a ragged closed outline (Blender XY) round (cx, cy): an ellipse a x b turned by rot, radius wobbled by noise"""
    pts = []
    for k in range(n):
        t = k / n * math.tau
        r = 1.0 + rag * noise.noise(Vector((math.cos(t) * 1.3, math.sin(t) * 1.3, seed))) + 0.08 * noise.noise(Vector((math.cos(t) * 4.0, math.sin(t) * 4.0, seed + 7)))
        x, y = math.cos(t) * a * r, math.sin(t) * b * r
        pts.append((cx + x * math.cos(rot) - y * math.sin(rot), cy + x * math.sin(rot) + y * math.cos(rot)))
    return pts


def _pad_layer(B, mi, ring, z0, z1, batter, top_col, side_cols, rnd, seed):
    """one wave-cut layer: battered sides from the ring at z0 up to the ring pulled in by `batter` at ~z1, a faceted top (a
    fan to a raised centre, each rim vertex its own height) - returns the top ring (for the layer above / the details)"""
    n = len(ring)
    cx = sum(p[0] for p in ring) / n; cy = sum(p[1] for p in ring) / n
    lo = [B.bm.verts.new((p[0], p[1], z0)) for p in ring]
    top = []
    for k, p in enumerate(ring):
        dx, dy = p[0] - cx, p[1] - cy
        L = max(0.01, math.hypot(dx, dy))
        zz = z1 + 0.45 * noise.noise(Vector((p[0] * 0.3, p[1] * 0.3, seed)))
        top.append(B.bm.verts.new((p[0] - dx / L * batter, p[1] - dy / L * batter, zz)))
    for k in range(n):
        j = (k + 1) % n
        f = B.bm.faces.new((lo[k], lo[j], top[j], top[k]))
        zc = (z0 + z1) / 2
        B.tag([f], side_cols[0] if z0 < 0.2 else side_cols[1], mi)
        f.smooth = False
        for l in f.loops: l[B.uv].uv = ((l.vert.co.x + l.vert.co.y) / 12.0, l.vert.co.z / 12.0)
    c = B.bm.verts.new((cx, cy, z1 + 0.35))
    for k in range(n):
        j = (k + 1) % n
        f = B.bm.faces.new((top[k], top[j], c))
        B.tag([f], top_col[(k // 2) % len(top_col)], mi)
        f.smooth = False
        for l in f.loops: l[B.uv].uv = (l.vert.co.x / 12.0, l.vert.co.y / 12.0)
    return [(v.co.x, v.co.y, v.co.z) for v in top], (cx, cy)


@model
def lib_cpol2_bar_spine():
    name = "lib_cpol2_bar_spine"
    rnd = random.Random(SEEDC + 14)
    B = Builder()
    rock = B.mat(material(name + "_rock", tex_speckle(name + "_speckle", hx("#ECE6DA"), hx("#C2BAAA"), hx("#FAF7F0"), seed=9, w=32, h=32, lichen=hx("#D8CFA0"))))
    vc = B.mat(material(name + "_vc"))
    WETF, SIDE, SIDE2 = hx("#7E776C"), hx("#B4AA9A"), hx("#C4BAA8")
    TOPS = [hx("#DCD4C4"), hx("#E6DFD0"), hx("#D2C9B6")]
    CAPS = [hx("#EEE8DC"), hx("#E4DCCB"), hx("#F2EEE4")]
    BARN, CORAL, POOL, WEEDC = hx("#F4F0E6"), hx("#D69A94"), hx("#4E98A2"), hx("#6E7E38")
    # the chain along X (its middle pads biggest - the catalog's collision box sits on them), the line wandering in Y
    # (cpol3 by eye: five round pads in a row read as stepping stones - now long ragged ledges that OVERLAP into one broken
    # reef, two spurs off its sides, one sand gap)
    PADS = [(-33.0, 2.0, 13.0, 5.0, 0.22, 1.3, 2.8), (-14.0, -0.5, 15.0, 6.5, -0.12, 2.0, 4.2), (6.0, 1.5, 14.0, 6.0, 0.18, 2.3, 4.4),
            (27.0, -1.0, 11.0, 5.0, -0.28, 1.6, 3.0), (-22.0, -7.0, 7.0, 3.5, 0.9, 1.0, 0.0), (14.0, 8.0, 6.5, 3.2, -0.7, 0.9, 0.0),
            (41.0, 1.5, 5.0, 3.0, 0.4, 0.8, 0.0)]
    for n, (px, py, a, b, rot, h1, h2) in enumerate(PADS):
        seed = 3.1 + n * 1.7
        ring = _pad_ring(px, py, a, b, rot, 10, seed, rag=0.34)
        top1, c1 = _pad_layer(B, rock, ring, -0.8, h1, 0.9, TOPS, (WETF, SIDE), rnd, seed)
        if h2 > 0:
            # the upper cap: off-centre on the lower shelf, smaller, ragged
            ox, oy = rnd.uniform(-a * 0.2, a * 0.2), rnd.uniform(-b * 0.15, b * 0.15)
            ring2 = _pad_ring(px + ox, py + oy, a * 0.5, b * 0.5, rot + rnd.uniform(-0.3, 0.3), 7, seed + 11, rag=0.4)
            _pad_layer(B, rock, ring2, h1 - 0.3, h2, 0.7, CAPS, (SIDE2, SIDE2), rnd, seed + 5)
        # coralline crust and barnacles on the lower shelf's rim, a tide pool sunk in it, weed at its foot
        for k in range(2 if h2 > 0 else 1):
            q = top1[rnd.randrange(len(top1))]
            B.blob((q[0] * 0.92 + c1[0] * 0.08, q[1] * 0.92 + c1[1] * 0.08, q[2] - 0.1), (rnd.uniform(1.0, 1.8), rnd.uniform(0.8, 1.4), 0.3), 0, 1.0,
                   CORAL if k % 2 == 0 else BARN, vc, rnd, amp=0.25)
        if h2 > 0:
            q = top1[rnd.randrange(len(top1))]
            B.cyl((q[0] * 0.55 + c1[0] * 0.45, q[1] * 0.55 + c1[1] * 0.45, q[2] + 0.05), rnd.uniform(1.4, 2.0), rnd.uniform(1.0, 1.6), 0.25, 9, POOL, vc, cap=True)
        for k in range(2):
            q = ring[rnd.randrange(len(ring))]
            B.blob((q[0] + rnd.uniform(-0.5, 0.5), q[1] + rnd.uniform(-0.5, 0.5), 0.0), (rnd.uniform(1.4, 2.4), rnd.uniform(0.7, 1.2), 0.3), 0, 1.0, WEEDC, vc, rnd, amp=0.3)
    # a few loose boulders between the pads (broken off, rounded by the surf)
    for x in (-4.0, 34.0):
        s = rnd.uniform(1.4, 2.4)
        B.blob((x + rnd.uniform(-1.5, 1.5), rnd.uniform(-3.5, 3.5), s * 0.3), (s, s * 0.8, s * 0.6), 0, 1.0, SIDE2, vc, rnd, amp=0.2)
    B.finish(name, ao=0.25, top=0.38, bounce=0.08)

# ---- THE SAND-CRAWLER's HOLD: stowed cargo (exact footprints: rooms/e13_hold's collision blocks) and a stanchion ----------
def cargo(name, W, D, seed):
    """a block of stowed cargo on pallets, footprint W (x) by D (z) centred, f 0: plank crates stacked one or two high, metal
    transport crates with rows of air holes, a barred captive crate (the Collector's), drums, a tarp over one stack, straps.
    Top ~9 .. 17 u (Wes 17.5: he shows over it)."""
    rnd = random.Random(SEEDC + seed)
    B = Builder()
    wood = B.mat(material(name + "_planks", tex_planks(name + "_planks", hx("#9A7A54"), hx("#6A5038"), seed=seed % 31, w=32, h=32, boards=4)))
    vc = B.mat(material(name + "_vc"))
    W_, PAL, STEEL, STEEL_DK, HOLE, BAR, DRUM, DRUM2, TARP, STRAP = (hx("#FFFFFF"), hx("#7A6046"), hx("#5E7070"), hx("#3E4A4A"), hx("#1A1C1C"),
        hx("#2E2A26"), hx("#8A4A2C"), hx("#4E6A5A"), hx("#B8A47A"), hx("#3A2E22"))
    # pallets under everything (low slatted platforms)
    nx = max(1, int(round(W / 17.0))); nz = max(1, int(round(D / 17.0)))
    cw, cd = W / nx, D / nz
    for i in range(nx):
        for j in range(nz):
            x0 = -W / 2 + i * cw; z0 = -D / 2 + j * cd
            cx, cz = x0 + cw / 2, z0 + cd / 2
            B.box(F(cx, cz, 1.3), (cw - 0.8, cd - 0.8, 0.5), PAL, vc)                       # the pallet's deck
            B.box(F(cx, cz, 0.5), (cw - 2.4, cd - 2.4, 1.0), hx("#4E3C2C"), vc)               # its runners (the dark gap under)
            # the load of this pallet
            kind = rnd.random()
            top = 1.6
            if kind < 0.38:      # plank crates, one or two high
                n1 = 1 if rnd.random() < 0.4 else 2
                for lv in range(n1):
                    s = rnd.uniform(0.82, 0.95) - lv * 0.12
                    h = rnd.uniform(6.5, 8.0)
                    bx(B, F(cx + rnd.uniform(-0.8, 0.8), cz + rnd.uniform(-0.8, 0.8), top + h / 2), (cw * s, cd * s, h), W_, wood, bevel=0.3, uvs=0.5)
                    yy = -(cz + cd * s / 2 + 0.06)
                    B.quad([(cx - cw * s * 0.45, yy, top + h / 2 - 0.45), (cx + cw * s * 0.45, yy, top + h / 2 - 0.45), (cx + cw * s * 0.45, yy, top + h / 2 + 0.45), (cx - cw * s * 0.45, yy, top + h / 2 + 0.45)], STRAP, vc)   # a stencil band
                    top += h
                B.box(F(cx, cz, top / 2 + 0.2), (0.6, cd * 0.97, top + 0.4), STRAP, vc)                    # a strap over the stack
            elif kind < 0.62:    # a metal transport crate with air holes (two rows on each long face)
                h = rnd.uniform(8.5, 10.5)
                B.box(F(cx, cz, top + h / 2), (cw * 0.9, cd * 0.9, h), STEEL, vc)
                B.box(F(cx, cz, top + h + 0.3), (cw * 0.94, cd * 0.94, 0.6), STEEL_DK, vc)
                for side in (-1, 1):
                    for r_ in range(2):
                        for q in range(4):
                            hx_ = cx - cw * 0.3 + q * cw * 0.2
                            yy = -(cz + side * (cd * 0.45 + 0.08)); zz = top + h * (0.45 + 0.25 * r_)
                            pts = [(hx_ - 0.55, yy, zz - 0.55), (hx_ + 0.55, yy, zz - 0.55), (hx_ + 0.55, yy, zz + 0.55), (hx_ - 0.55, yy, zz + 0.55)]
                            B.quad(pts if side < 0 else list(reversed(pts)), HOLE, vc)   # an air hole (a dark quad on the face)
                top += h + 0.6
            elif kind < 0.76:    # the Collector's barred captive crate: a frame, bars on the front, a dark inside
                h = rnd.uniform(10, 12)
                B.box(F(cx, cz, top + h / 2), (cw * 0.8, cd * 0.8, h - 0.4), hx("#262220"), vc)
                for sx in (-1, 1):
                    for sz in (-1, 1):
                        B.box(F(cx + sx * cw * 0.42, cz + sz * cd * 0.42, top + h / 2), (1.2, 1.2, h), BAR, vc)
                B.box(F(cx, cz, top + h - 0.5), (cw * 0.88, cd * 0.88, 1.0), BAR, vc)
                for q in range(5):
                    rod(B, F(cx - cw * 0.34 + q * cw * 0.17, cz + cd * 0.42, top + 0.5), F(cx - cw * 0.34 + q * cw * 0.17, cz + cd * 0.42, top + h - 1), 0.25, 4, hx("#7A7470"), vc)
                top += h
            elif kind < 0.9:     # drums, a cluster of four
                for q in range(4):
                    dx = (q % 2 - 0.5) * cw * 0.46; dz = (q // 2 - 0.5) * cd * 0.46
                    r = min(cw, cd) * 0.22
                    B.cyl(F(cx + dx, cz + dz, top), r, r, 9.0, 8, DRUM if q % 3 else DRUM2, vc)
                top += 9.3
            else:                # a stack under a lashed tarp
                h = rnd.uniform(10, 13)
                bx(B, F(cx, cz, top + h / 2), (cw * 0.86, cd * 0.86, h), W_, wood, bevel=0.3, uvs=0.5)
                B.blob(F(cx, cz, top + h - 1.0), (cw * 0.5, cd * 0.5, 1.6), 1, 1.0, TARP, vc, rnd, amp=0.12)
                for sx in (-1, 1):
                    B.box(F(cx + sx * cw * 0.3, cz, top + h / 2), (0.5, cd * 0.9, h + 0.6), STRAP, vc)
                top += h + 1.0
    print("CARGO", name, W, D)
    B.finish(name, ao=0.35, top=0.3, bounce=0.06)


MODELS["lib_cpol2_cargo_52"] = lambda: cargo("lib_cpol2_cargo_52", 34, 52, 11)
MODELS["lib_cpol2_cargo_42"] = lambda: cargo("lib_cpol2_cargo_42", 34, 42, 12)
MODELS["lib_cpol2_cargo_26"] = lambda: cargo("lib_cpol2_cargo_26", 34, 26, 13)


@model
def lib_cpol2_stanchion():
    """a hold STANCHION: a riveted steel I-beam column (40 u) on a base plate, a cap plate with two knee braces, a hazard band"""
    name = "lib_cpol2_stanchion"
    B = Builder()
    vc = B.mat(material(name + "_vc"))
    ST, ST_DK, ST_LT, YEL, BLK, RIV = hx("#5A5E5A"), hx("#3A3E3C"), hx("#7A7E78"), hx("#D8A830"), hx("#262422"), hx("#8A8C84")
    H = 40.0
    B.box((0, 0, 0.5), (8, 8, 1.0), ST_DK, vc)                                   # the base plate
    for sx in (-1, 1):
        for sy in (-1, 1): B.box((sx * 3.0, sy * 3.0, 1.15), (0.7, 0.7, 0.4), RIV, vc)
    for sy in (-1, 1): B.box((0, sy * 2.2, H / 2), (4.6, 0.6, H), ST, vc)          # the flanges
    B.box((0, 0, H / 2), (0.6, 3.8, H), ST_DK, vc)                               # the web
    for k in range(4):                                                           # the hazard band (yellow / black)
        B.box((0, 0, 3.0 + k * 1.5), (4.8, 4.8, 1.5), YEL if k % 2 == 0 else BLK, vc)
    B.box((0, 0, H + 0.5), (7, 7, 1.0), ST_DK, vc)                               # the cap plate
    for sy in (-1, 1):                                                           # knee braces up to the deck beam
        rod(B, (0, sy * 1.0, H - 8), (0, sy * 7.0, H + 0.2), 0.45, 5, ST_LT, vc)
    for k in range(9):                                                           # rivet lines on a flange
        B.box((1.6, -2.55, 6 + k * 3.8), (0.5, 0.2, 0.5), RIV, vc)
    B.finish(name, ao=0.3, top=0.3, bounce=0.05)


# ---- run -------------------------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_cpol2.py", "seed": SEEDC,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_cpol2_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
