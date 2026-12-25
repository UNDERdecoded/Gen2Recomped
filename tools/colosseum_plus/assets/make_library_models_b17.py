# COLOSSEUM+ asset library (BUILD round 17, 2026-12-24, tag "-- build17"): NEW GATHERING NODES for ORRE OUTPOSTS' route
# resources (user: "continue adding more resources for building materials like rocks, trees, ores and others throughout all
# of the road areas"). Same look as BUILD-9's nodes (painted 128 px tileable JPEG maps, box-mapped UVs, ray-traced AO baked
# into COLOR_0 as normalized u16) - this script execs make_library_models_b9.py's helpers and adds:
#   granite boulder, rich iron seam, coal seam, gravel bed, barrel cactus cluster, fallen log, driftwood tangle, frost quartz,
#   scrap heap.
# Origin = the footprint's middle at the BOTTOM; 1 BU = 1 field unit; footprints ~18-30 u (a node's r is 9-16 u).
# Built headless from code: no disc data, no reference image; seeded. Run:
#   blender.exe -b --factory-startup --python make_library_models_b17.py -- <outdir> [name,name,...]
import os
_here17 = os.path.dirname(os.path.abspath(__file__))
_S9 = open(os.path.join(_here17, "make_library_models_b9.py"), encoding="utf-8").read()
exec(_S9[:_S9.rindex("\nmanifest = {")])   # BUILD-9's Builder / painting / AO / export (and its MODELS, cleared below)
MODELS.clear()
SEED17 = 1717

# ---- this round's painted maps ------------------------------------------------------------------------------------------------
def tex_cactus17(name, seed):
    """ribbed cactus skin: vertical ribs (u), lighter rib crests, areoles (pale spine dots) along the crests"""
    n = TEXN; rs = np.random.RandomState(seed)
    u = np.arange(n)[None, :] / n
    ribs = 0.5 + 0.5 * np.cos(u * 8 * math.tau)
    m = fbm(n, seed, 3, 4, (1, 3))
    k = 0.70 + 0.30 * ribs ** 1.5 + 0.18 * (m - 0.5)
    rgb = _col((0.36, 0.50, 0.30)) * k[:, :, None]
    t = fbm(n, seed + 4, 2, 3) - 0.5
    rgb[:, :, 0] *= 1 + 0.25 * t; rgb[:, :, 2] *= 1 - 0.15 * t
    for col in range(8):                                                   # areoles: dots on each crest every ~10 px
        cx = int(col / 8 * n) % n
        for y in range(rs.randint(0, 6), n, 10):
            for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
                rgb[(y + dy) % n, (cx + dx) % n] = (0.86, 0.82, 0.68)
    return _img(name, rgb)

def tex_coal17(name, seed):
    """black coal with a faint sheen and grey ash dust"""
    n = TEXN
    m = fbm(n, seed, 6, 4); sp = np.random.RandomState(seed).rand(n, n)
    k = 0.14 + 0.10 * m + 0.20 * (sp > 0.965)
    rgb = np.repeat(k[:, :, None], 3, axis=2) * np.array([1.0, 0.98, 1.04])[None, None, :]
    dust = np.clip((fbm(n, seed + 3, 3, 3) - 0.55) * 3, 0, 1)[:, :, None]
    return _img(name, rgb * (1 - 0.5 * dust) + 0.42 * dust)

def tex_gravel17(name, seed):
    """packed gravel: rounded pebbles of mixed tone with dark gaps"""
    n = TEXN; rs = np.random.RandomState(seed)
    rgb = np.zeros((n, n, 3)) + _col((0.30, 0.27, 0.24))
    yy, xx = np.mgrid[0:n, 0:n]
    for _ in range(260):
        cx, cy, r = rs.uniform(0, n), rs.uniform(0, n), rs.uniform(2.0, 5.0)
        tone = rs.uniform(0.45, 0.85); warm = rs.uniform(-0.06, 0.08)
        dx = (xx - cx + n / 2) % n - n / 2; dy = (yy - cy + n / 2) % n - n / 2
        d = np.sqrt(dx * dx + dy * dy * 1.3) / r
        msk = d < 1
        sh = (1.0 - 0.35 * d - 0.25 * (dy / r)) * tone
        rgb[msk] = np.stack([sh * (1 + warm), sh, sh * (1 - warm)], axis=2)[msk]
    return _img(name, rgb)

def tex_drift17(name, seed):
    return tex_wood9(name, seed, base=(0.66, 0.64, 0.60), bleach=0.85)

def tex_ice17(name, seed):
    """frost: snow-white with blue-grey cold rock showing through"""
    n = TEXN
    m = fbm(n, seed, 4, 5); s = fbm(n, seed + 2, 8, 3)
    snow = np.clip((m - 0.38) * 3.0, 0, 1)[:, :, None]
    rock = _col((0.44, 0.47, 0.52)) * (0.8 + 0.3 * s)[:, :, None]
    white = _col((0.92, 0.95, 0.98)) * (0.94 + 0.06 * s)[:, :, None]
    return _img(name, rock * (1 - snow) + white * snow)

def mat17(kind):
    if kind in TEX: return TEX[kind]
    mk = {"cactus": lambda: tex_cactus17("b17_cactus", SEED17 + 1), "coal": lambda: tex_coal17("b17_stone_coal", SEED17 + 2),
          "gravel": lambda: tex_gravel17("b17_stone_gravel", SEED17 + 3), "drift": lambda: tex_drift17("b17_wood_drift", SEED17 + 4),
          "ice": lambda: tex_ice17("b17_stone_ice", SEED17 + 5),
          "granite": lambda: tex_rock9("b17_stone_granite", SEED17 + 6, base=(0.62, 0.60, 0.57), strata=0.03)}.get(kind)
    if mk is None: return mat_of(kind)
    m = material("b17_mat_" + kind, mk()); TEX[kind] = m
    return m

def lichen(B, faces, seed, col=(0.86, 0.92, 0.62), zmin=0.4, amount=0.28):
    """lichen / dust flecks: noise patches on the up-facing upper verts (blended through the vertex colours)"""
    if not hasattr(B, "vtint"): B.vtint = {}
    for v in {v for f in faces for v in f.verts}:
        if v.co.z < zmin: continue
        n = noise.noise(Vector((v.co.x * 0.35 + seed, v.co.y * 0.35, v.co.z * 0.35)))
        if n > 0.8 - amount * 2 and v.normal.z > 0.2:
            B.vtint[v] = col

def twist_bar(B, pts, r0, r1, mi, color, seg=6, rnd=None):
    """a tapering bent limb through pts (a tube of rings, no caps), for logs / driftwood / roots / pipes"""
    bm = B.bm; rings = []
    N = len(pts)
    for i, p in enumerate(pts):
        p = Vector(p)
        d = (Vector(pts[min(N - 1, i + 1)]) - Vector(pts[max(0, i - 1)])).normalized()
        t = d.orthogonal().normalized(); bt = d.cross(t)
        r = r0 + (r1 - r0) * i / max(1, N - 1)
        ring = []
        for k in range(seg):
            a = k / seg * math.tau
            j = 1 + (rnd.uniform(-0.12, 0.12) if rnd else 0)
            ring.append(bm.verts.new(p + (t * math.cos(a) + bt * math.sin(a)) * r * j))
        rings.append(ring)
    faces = []
    for i in range(N - 1):
        a, b = rings[i], rings[i + 1]
        for k in range(seg): faces.append(bm.faces.new((a[k], a[(k + 1) % seg], b[(k + 1) % seg], b[k])))
    B.tag(faces, color, mi, "side")
    for f in faces: f.smooth = True
    return faces, rings

def cap(B, ring, mi, color, scale):
    """an end-grain cap over a ring (the rings map once across it)"""
    f = B.bm.faces.new(list(ring))
    B.tag([f], color, mi, None)
    c = f.calc_center_median()
    for l in f.loops:
        d = l.vert.co - c
        l[B.uv].uv = (0.5 + d.y / scale, 0.5 + d.z / scale)
    return f

# ---- the models -----------------------------------------------------------------------------------------------------------------
@model
def lib_boulder_big_b17():   # GRANITE BOULDER: a big split granite boulder, lichen on top, a spall of shards at the foot
    rnd = random.Random(SEED17 + 10); B = Builder(); mg = B.mat(mat17("granite"))
    f1 = rock_mass(B, (-2.2, 0, 0), (9.8, 9.0), 12.5, mg, ROCK, rnd, sub=2, amp=0.16, facet=False, flat=0.05)
    f2 = rock_mass(B, (7.2, -1.4, 0), (5.6, 6.8), 9.6, mg, ROCK_DK, rnd, sub=2, amp=0.18, facet=False)   # the split-off half
    f3 = rock_mass(B, (-9.6, 5.8, 0), (4.0, 3.6), 4.0, mg, ROCK, rnd, sub=1, amp=0.25)
    lichen(B, f1 + f2 + f3, 3.3, amount=0.3)
    for k in range(6):
        rock_mass(B, (rnd.uniform(-12, 13), rnd.uniform(-11, -5) if k % 2 else rnd.uniform(6, 11), 0), (1.4, 1.1), 1.0, mg, ROCK_DK, rnd, sub=0, amp=0.3)
    B.finish("lib_boulder_big_b17", ao=0.45, reach=8.0)

@model
def lib_ore_rich_b17():      # RICH IRON SEAM: a tall rust-banded outcrop, thick seams and many nuggets, a fallen chunk
    rnd = random.Random(SEED17 + 11); B = Builder(); mr, mm = B.mat(mat_of("rock")), B.mat(mat_of("metal"))
    allf = rock_mass(B, (0, 0, 0), (9.0, 7.6), 13.5, mr, ROCK, rnd, sub=2, amp=0.2, flat=0.1)
    allf += rock_mass(B, (7.6, 3.0, 0), (5.2, 4.6), 8.0, mr, ROCK_DK, rnd, sub=1, amp=0.25)
    allf += rock_mass(B, (-7.2, -3.6, 0), (4.6, 4.2), 6.4, mr, ROCK, rnd, sub=1, amp=0.25)
    paint_veins(B, allf, mm, RUST, 7.7, width=0.20, freq=0.3)
    for k in range(12):
        a = rnd.uniform(0, math.tau); z = rnd.uniform(2.5, 12.0); rr = 8.2 * math.cos((z - 4) / 16)
        rock_mass(B, (math.cos(a) * rr, math.sin(a) * rr * 0.86, z - 0.8), (1.4, 1.2), 1.2, mm, COPPER if k % 3 else hx("#F0C860"), rnd, sub=0, amp=0.12)
    rock_mass(B, (2.0, -9.4, 0), (2.6, 2.2), 2.4, mr, ROCK_DK, rnd, sub=1, amp=0.3)
    B.finish("lib_ore_rich_b17", ao=0.4, reach=7.0)

@model
def lib_coal_seam_b17():     # COAL SEAM: a weathered outcrop banded with black coal, coal lumps heaped at its foot
    rnd = random.Random(SEED17 + 12); B = Builder(); mr, mc = B.mat(mat_of("rock")), B.mat(mat17("coal"))
    allf = rock_mass(B, (0, 1.0, 0), (10.5, 7.4), 10.0, mr, ROCK, rnd, sub=2, amp=0.18, flat=0.2)
    allf += rock_mass(B, (-8.0, 3.0, 0), (4.8, 4.4), 6.0, mr, ROCK_DK, rnd, sub=1, amp=0.22)
    paint_veins(B, allf, mr, (0.20, 0.19, 0.20, 1), 2.2, width=0.22, freq=0.16, zmin=0.5)   # dark bands through the rock
    for k in range(10):                                                                    # coal lumps (their own map)
        rock_mass(B, (rnd.uniform(-7, 9), rnd.uniform(-9.5, -4.5), 0), (1.7, 1.4), rnd.uniform(1.0, 2.0), mc, (1, 1, 1, 1), rnd, sub=0, amp=0.25)
    for k in range(4):                                                                     # coal faces showing in the rock
        a = rnd.uniform(-2.4, -0.7)
        rock_mass(B, (math.cos(a) * 8.3, math.sin(a) * 6.4 + 1.0, rnd.uniform(2, 6)), (2.6, 1.3), 1.6, mc, (1, 1, 1, 1), rnd, sub=1, amp=0.2)
    B.finish("lib_coal_seam_b17", ao=0.4, reach=7.0)

@model
def lib_gravel_bed_b17():    # GRAVEL BED: a washed gravel bank with cobbles, a timber riddle screen leaning on it
    rnd = random.Random(SEED17 + 13); B = Builder()
    mg, mr, mw = B.mat(mat17("gravel")), B.mat(mat_of("rock")), B.mat(mat_of("wood")); mm = mw   # (the mesh: dark-tinted, no metal map: < 64 KB)
    mound(B, 12.0, 9.0, 6.4, mg, (1.0, 0.96, 0.9, 1), 5.0, rough=0.2, nr=5, ns=14)         # a heaped gravel bank
    crown = mound(B, 5.4, 4.2, 2.6, mg, (0.92, 0.9, 0.86, 1), 9.0, rough=0.16, nr=3, ns=10)   # a lumpier crown on top
    for v in {v for f in crown for v in f.verts}: v.co.z += 5.2 * max(0.0, 1.0 - (v.co.x / 12.0) ** 2 - (v.co.y / 9.0) ** 2) ** 0.7
    for k in range(10):                                                                    # cobbles on and round the bank
        a = rnd.uniform(0, math.tau); r = rnd.uniform(6, 13.5)
        rock_mass(B, (math.cos(a) * r, math.sin(a) * r * 0.75, -0.3), (rnd.uniform(1.0, 2.0), rnd.uniform(0.9, 1.5)),
                  rnd.uniform(0.7, 1.3), mr, ROCK if k % 2 else ROCK_DK, rnd, sub=0, amp=0.18)
    bar(B, (7.0, -6.5, 0.6), (9.6, -3.4, 7.8), 0.6, WOOD_DK, mw)                          # a shovel left stuck in the spill
    B.box((6.85, -6.7, 0.2), (2.0, 0.25, 2.2), IRON_DK, mw, rot=0.9)
    B.finish("lib_gravel_bed_b17", ao=0.35, reach=6.0)

def barrel(B, c, r, h, mi, color, ribs=12):
    """a ribbed barrel cactus: rings of verts pushed in and out per rib, a rounded crown"""
    bm = B.bm; rings = []; NR = 5
    for i in range(NR + 1):
        t = i / NR
        z = c[2] + h * (t if t < 0.8 else 0.8 + (1 - math.cos((t - 0.8) / 0.2 * math.pi / 2)) * 0.2)
        rr = r * (1.0 - 0.12 * t if t < 0.75 else math.cos((t - 0.75) / 0.25 * math.pi / 2) * 0.88 + 0.05)
        ring = []
        for k in range(ribs * 2):
            a = k / (ribs * 2) * math.tau
            rk = rr * (1.0 if k % 2 == 0 else 0.86)
            ring.append(bm.verts.new((c[0] + math.cos(a) * rk, c[1] + math.sin(a) * rk, z)))
        rings.append(ring)
    faces = []
    M = ribs * 2
    for i in range(NR):
        a, b = rings[i], rings[i + 1]
        for k in range(M): faces.append(bm.faces.new((a[k], a[(k + 1) % M], b[(k + 1) % M], b[k])))
    top = bm.verts.new((c[0], c[1], c[2] + h + r * 0.04))
    for k in range(M): faces.append(bm.faces.new((rings[-1][k], rings[-1][(k + 1) % M], top)))
    for f in faces:
        f.material_index = mi; B.facecol[f] = color; f.smooth = True
        for l in f.loops:
            co = l.vert.co; a = (math.atan2(co.y - c[1], co.x - c[0]) / math.tau) % 1.0
            l[B.uv].uv = (a * ribs / 8.0, (co.z - c[2]) / 32.0)
    return faces

@model
def lib_cactus_b17():        # BARREL CACTUS: three ribbed barrels, yellow flowers and red fruit on the crowns, a stone or two
    rnd = random.Random(SEED17 + 14); B = Builder(); mc, mr, mw = B.mat(mat17("cactus")), B.mat(mat_of("rock")), B.mat(material("b17_mat_bloom"))   # (flowers: vertex colour only)
    for (x, y, r, h) in ((0, 0, 4.6, 9.5), (6.2, 2.4, 3.2, 6.0), (-4.8, 4.0, 2.6, 4.4)):
        barrel(B, (x, y, -0.3), r, h, mc, (1, 1, 1, 1), ribs=8 if r > 3 else 6)
        for k in range(3 if r > 3 else 2):                                             # flowers / fruit round the crown
            a = k / 4 * math.tau + rnd.uniform(0, 1); rr = r * 0.35
            col = hx("#E8C040") if k % 2 else BERRY
            rock_mass(B, (x + math.cos(a) * rr, y + math.sin(a) * rr, h - 0.85), (0.75, 0.75), 0.9, mw, col, rnd, sub=0, amp=0.1)
    for k in range(3):
        rock_mass(B, (rnd.uniform(-8, 8), rnd.uniform(-7, -3), 0), (1.8, 1.4), 1.3, mr, ROCK, rnd, sub=0, amp=0.25)
    B.finish("lib_cactus_b17", ao=0.35, reach=6.0)

@model
def lib_log_b17():           # FALLEN LOG: a weathered trunk lying in the dust, a snapped end, branch stubs, the root plate
    rnd = random.Random(SEED17 + 15); B = Builder(); mb, mr, mw = B.mat(mat_of("bark")), B.mat(mat_of("rings")), B.mat(mat_of("wood"))
    pts = [(-13, 0.4, 2.6), (-6, -0.2, 2.5), (1, 0.3, 2.3), (8, -0.4, 2.0), (12.5, 0.2, 1.8)]
    faces, rings = twist_bar(B, pts, 2.7, 1.9, mb, (1, 1, 1, 1), seg=10, rnd=rnd)
    cap(B, rings[-1], mr, (1, 1, 1, 1), 4.2)                                             # the snapped end's end grain
    cap(B, list(reversed(rings[0])), mr, (0.9, 0.9, 0.9, 1), 5.6)
    for k in range(6):                                                                   # the root plate at the butt
        a = k / 6 * math.tau + 0.3
        twist_bar(B, [(-13, 0.4, 2.6), (-14.2, math.cos(a) * 2.8, 2.6 + math.sin(a) * 2.6), (-14.8, math.cos(a) * 4.6, max(0.2, 2.6 + math.sin(a) * 4.0))],
                  1.0, 0.35, mb, (0.85, 0.85, 0.85, 1), seg=5)
    for (x, a, L) in ((-3, 0.9, 4.0), (4.5, -1.1, 3.4), (9, 1.4, 2.6)):                 # broken branch stubs
        twist_bar(B, [(x, 0, 3.6), (x + 1.0, math.cos(a) * L * 0.6, 3.6 + math.sin(abs(a)) * L)], 0.75, 0.4, mb, (0.95, 0.95, 0.95, 1), seg=5)
    for k in range(5):                                                                   # bark flakes / chips in the dust
        B.box((rnd.uniform(-12, 12), rnd.uniform(-5.5, 5.5), 0.12), (1.4, 0.8, 0.22), WOOD_LT, mw, rot=rnd.uniform(0, 3))
    B.finish("lib_log_b17", ao=0.4, reach=6.0)

@model
def lib_driftwood_b17():     # DRIFTWOOD: a tangle of bleached, twisted limbs and a root ball washed up among pebbles
    rnd = random.Random(SEED17 + 16); B = Builder(); md, mr = B.mat(mat17("drift")), B.mat(mat_of("rock"))
    limbs = [[(-11, -2, 1.4), (-4, -1, 2.0), (3, -2.5, 1.6), (10, -1, 1.2)],
             [(-8, 4, 1.0), (-2, 1.5, 2.8), (5, 3.5, 3.6), (11, 6, 2.2)],
             [(-3, -6, 0.9), (1, -3, 1.9), (6, 1, 2.6)]]
    for i, L in enumerate(limbs):
        twist_bar(B, L, (2.4, 1.6, 1.3)[i], 0.7, md, (1, 1, 1, 1), seg=7, rnd=rnd)
    for k in range(7):                                                                   # the root ball's knotted roots
        a = k / 7 * math.tau
        twist_bar(B, [(-11, -2, 1.4), (-12.5 + math.cos(a) * 1.5, -2 + math.sin(a) * 2.2, 1.6 + math.sin(a) * 1.2),
                      (-13.5 + math.cos(a) * 3, -2 + math.sin(a) * 4.2, max(0.3, 1.4 + math.sin(a) * 2.4))], 0.7, 0.2, md, (0.92, 0.92, 0.92, 1), seg=4)
    for k in range(9):
        rock_mass(B, (rnd.uniform(-12, 12), rnd.uniform(-8, 8), 0), (rnd.uniform(0.7, 1.3), rnd.uniform(0.6, 1.0)), 0.6, mr, ROCK if k % 2 else ROCK_DK, rnd, sub=0, amp=0.15)
    B.finish("lib_driftwood_b17", ao=0.35, reach=6.0)

@model
def lib_quartz_b17():        # FROST QUARTZ: a snow-capped rock with clear ice-blue quartz crowns breaking out of it
    rnd = random.Random(SEED17 + 17); B = Builder(); mi_ = B.mat(mat17("ice")); mg = B.mat(material("b17_mat_glass_quartz"))
    C = hx("#D8F0FF")
    rock_mass(B, (0, 0, 0), (8.0, 7.0), 7.4, mi_, ROCK, rnd, sub=2, amp=0.22, flat=0.18)
    rock_mass(B, (6.0, -2.2, 0), (4.2, 3.8), 5.0, mi_, ROCK_DK, rnd, sub=1, amp=0.25)
    clusters = [((0.2, -0.3, 6.8), (0.05, -0.1, 1), 9.0, 1.5, 5), ((5.4, -4.0, 3.6), (0.6, -0.7, 0.5), 5.8, 1.1, 3),
                ((-5.8, -1.6, 3.4), (-0.85, -0.4, 0.5), 5.2, 1.0, 3), ((-1.0, 5.4, 3.4), (-0.2, 0.9, 0.5), 4.4, 0.9, 2)]
    for (p, d, L, r, n) in clusters:
        d = Vector(d).normalized()
        for i in range(n):
            j = Vector((rnd.uniform(-0.45, 0.45), rnd.uniform(-0.45, 0.45), rnd.uniform(-0.2, 0.3))) if i else Vector((0, 0, 0))
            dd = (d + j).normalized()
            off = Vector((rnd.uniform(-1.2, 1.2), rnd.uniform(-1.2, 1.2), rnd.uniform(-0.4, 0.2))) if i else Vector((0, 0, 0))
            crystal(B, Vector(p) + off - dd * 0.6, dd, L * (1.0 if i == 0 else rnd.uniform(0.45, 0.75)), r * (1.0 if i == 0 else 0.68), mg, C)
    B.finish("lib_quartz_b17", ao=0.3, bounce=0.14, reach=6.0)

@model
def lib_scrap_b17():         # SCRAP HEAP: rusted plates, a bent pipe, a wheel rim and a crate's ribs, half sunk in sand
    rnd = random.Random(SEED17 + 18); B = Builder()
    mm, mt, mw, ms = B.mat(mat_of("metal")), B.mat(mat_of("tin")), B.mat(mat_of("wood_dark")), B.mat(mat_of("sand"))
    mound(B, 11.5, 9.0, 2.2, ms, (1, 1, 1, 1), 4.0, rough=0.1, nr=3, ns=12)
    for (c, s, r) in (((-2, 0, 2.6), (12, 0.6, 7), 0.4), ((4, 2, 2.0), (9, 0.5, 6), -0.7), ((-5, -3, 1.4), (7, 0.5, 4.5), 1.3)):
        B.box(c, s, (1, 1, 1, 1), mt if r > 0 else mm, rot=r)
    twist_bar(B, [(-9, 4, 0.8), (-4, 5, 2.4), (1, 6.5, 2.0), (4, 8, 0.6)], 0.9, 0.9, mm, (0.9, 0.9, 0.9, 1), seg=8)   # a bent pipe
    ring = [(math.cos(a) * 4.2, 0, 4.4 + math.sin(a) * 4.2) for a in (k / 12 * math.tau for k in range(13))]          # a wheel rim on edge
    twist_bar(B, [(7 + p[0] * 0.3, -4 + p[0], p[2]) for p in ring], 0.55, 0.55, mm, IRON_DK, seg=5)
    for k in range(3):                                                                   # a broken crate's ribs
        B.box((-7 + k * 1.6, -6, 1.6), (0.6, 4.6, 3.2), WOOD_DK, mw, rot=0.2)
    for k in range(6):
        B.box((rnd.uniform(-10, 10), rnd.uniform(-8, 8), 0.3), (rnd.uniform(1, 2.2), 0.3, rnd.uniform(0.8, 1.6)), (1, 1, 1, 1), mm, rot=rnd.uniform(0, 3))
    B.finish("lib_scrap_b17", ao=0.4, reach=6.0)

manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_b17.py", "seed": SEED17,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    TEX.clear()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_b17_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
