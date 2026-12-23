# COLOSSEUM+ asset library (OFFROAD round 1, 2026-12-22; user: "the roads areas outside the roads need more work as well",
# "generate models for new assets needed, reuse models where they fit well"): ORIGINAL models (no disc data, no game art;
# every shape and texture generated here, seeded) for what the roads' land beside and beyond the ribbon was missing:
#   * lib_or1_pylon        a steel lattice POWER PYLON (tapered legs, girts, X bracing, two cross arms, insulator strings,
#                          a red-white warning band) - a line of them strides along the industrial roads (R6 / R8)
#   * lib_or1_dead_tree    a gnarled DEAD DESERT TREE: a split, twisting trunk, bare forked branches, a root flare
#   * lib_or1_scrub_patch  a low GROUND PATCH (~56 u across): small scrub clumps, dry grass tufts and pebbles - breaks the
#                          flat ground beside the road without a tall silhouette
#   * lib_or1_rock_scatter a scatter of 9 half-buried strata rocks and chips (~64 u across), the desert's broken ground
#   * lib_or1_snow_rock    a granite boulder group with snow caps and a drift at its foot (the Northreach)
#   * lib_or1_snow_pine    a snow-laden conifer: tiered drooping boughs with snow on their tops (the Northreach)
#   * lib_or1_ruin_arch    a broken sandstone ARCH and wall stub with fallen blocks (a mid-distance landmark)
#   * lib_or1_fence_posts  a run of leaning weathered fence posts with a sagging wire and a fallen post (ranch land)
# Origin = the model's foot on the ground at its centre; front (-Y) = the field camera at f 0. 1 BU = 1 field unit
# (Wes ~17.5 u). Light and AO baked into vertex colours (the library's style guide, COLOSSEUM_PLUS.md 17.5).
# Run (TEMP / config on a scratch drive, see ../run_blender.ps1):
#   blender.exe -b --factory-startup --python make_library_models_or1.py -- <outdir> [name,name,...]
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models_mp1.py"), encoding="utf-8").read()
exec(_src.split(chr(10) + "# ---- the models ---")[0])   # the base library's helpers + round 1's (bx, rod, bolt, torus, tex_planks, tex_panel)
MODELS.clear()
SEEDOR = 22122
WHITE = (1.0, 1.0, 1.0, 1.0)


def lerp(a, b, t): return tuple(a[k] + (b[k] - a[k]) * t for k in range(4))


@model
def lib_or1_pylon():
    """a lattice power pylon, 150 u tall: four tapered angle-iron legs, girts every level, X braces, a waist, two cross
    arms with insulator strings and a peak; footings in concrete; a red / white band near the top."""
    rnd = random.Random(SEEDOR + 1)
    B = Builder()
    mi = B.mat(material("or1_pylon_vc"))
    STEEL, STEEL_DK = hx("#8A9096"), hx("#5E646A")
    H = 150.0
    def half(z):  # half width of the tower at height z
        if z < 96: return 15.0 - (15.0 - 5.0) * z / 96.0
        return 5.0 - 1.5 * (z - 96) / (H - 96)
    levels = [0, 16, 32, 48, 64, 80, 96, 112, 128, 142]
    corners = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    for k in range(len(levels) - 1):
        z0, z1 = levels[k], levels[k + 1]
        h0, h1 = half(z0), half(z1)
        for cx, cy in corners:
            rod(B, Vector((cx * h0, cy * h0, z0)), Vector((cx * h1, cy * h1, z1)), 0.9 if z0 < 60 else 0.7, 3, STEEL, mi)
        for i in range(4):
            a, b = corners[i], corners[(i + 1) % 4]
            rod(B, Vector((a[0] * h1, a[1] * h1, z1)), Vector((b[0] * h1, b[1] * h1, z1)), 0.45, 3, STEEL_DK, mi)  # girt
            if (k + i) % 2 == 0:  # one diagonal per face, alternating (a zig-zag lattice; keeps the file under 64 KB)
                rod(B, Vector((a[0] * h0, a[1] * h0, z0)), Vector((b[0] * h1, b[1] * h1, z1)), 0.32, 3, STEEL_DK, mi)  # brace
            else:
                rod(B, Vector((b[0] * h0, b[1] * h0, z0)), Vector((a[0] * h1, a[1] * h1, z1)), 0.32, 3, STEEL_DK, mi)
    # the cross arms (along X: the line runs along X) with insulator strings
    for za, span in ((112.0, 34.0), (132.0, 26.0)):
        for s in (-1, 1):
            rod(B, Vector((s * half(za), -2.0, za)), Vector((s * span, 0, za)), 0.6, 4, STEEL, mi)
            rod(B, Vector((s * half(za), 2.0, za)), Vector((s * span, 0, za)), 0.6, 4, STEEL, mi)
            rod(B, Vector((s * half(za - 8), 0, za - 8)), Vector((s * span * 0.8, 0, za)), 0.4, 3, STEEL_DK, mi)
            for k in range(4):
                B.cyl((s * (span - 1.5), 0, za - 3.0 - k * 2.0), 1.3, 1.3, 0.9, 6, hx("#3E5868") if k % 2 else hx("#4E7088"), mi)
            rod(B, Vector((s * (span - 1.5), 0, za)), Vector((s * (span - 1.5), 0, za - 10.5)), 0.25, 3, hx("#30343A"), mi)
    # the peak
    rod(B, Vector((0, 0, 142)), Vector((0, 0, H + 4)), 0.6, 4, STEEL, mi)
    for cx, cy in corners:
        rod(B, Vector((cx * half(142), cy * half(142), 142)), Vector((0, 0, H + 4)), 0.4, 3, STEEL_DK, mi)
    # a red / white warning band
    for k, col in enumerate((hx("#C8382A"), hx("#EDEDE6"), hx("#C8382A"))):
        z = 98 + k * 3.0
        h = half(z) + 0.6
        bx(B, (0, 0, z), (2 * h, 2 * h, 2.6), col, mi, bevel=0.0)
    # concrete footings
    for cx, cy in corners:
        bx(B, (cx * 15.0, cy * 15.0, 1.6), (6.5, 6.5, 4.4), hx("#A49C90"), mi, bevel=0.4)
    B.finish("lib_or1_pylon", ao=0.35, top=0.25)


@model
def lib_or1_dead_tree():
    """a dead desert tree, ~64 u: a root flare, a split trunk twisting up, forked bare branches tapering to twigs."""
    rnd = random.Random(SEEDOR + 2)
    img = tex_strata("or1_bark", [hx("#7A6650"), hx("#5E4C3C"), hx("#8E7A62"), hx("#6A5644")], seed=11)
    B = Builder()
    bark = B.mat(material("or1_bark", img))
    BARK = WHITE
    def branch(p, d, length, r, depth):
        q = p + d * length
        rod(B, p, q, r, 5 if r > 1.2 else 4, BARK, bark, caps=True)
        if depth <= 0 or r < 0.35:
            return
        n = 2 if depth > 1 else rnd.choice((1, 2, 2))
        for i in range(n):
            ax = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(0.15, 0.9))).normalized()
            nd = (d * 0.55 + ax * 0.75).normalized()
            branch(q, nd, length * rnd.uniform(0.55, 0.78), r * 0.62, depth - 1)
    # root flare
    for k in range(5):
        a = k / 5 * math.tau + rnd.uniform(-0.3, 0.3)
        rod(B, Vector((0, 0, 3.5)), Vector((math.cos(a) * 9, math.sin(a) * 9, 0.2)), 1.6, 4, BARK, bark, caps=True)
    # the trunk: two leaders twisting
    base = Vector((0, 0, 0))
    mid = Vector((1.5, -0.8, 22.0))
    rod(B, base, mid, 3.0, 6, BARK, bark, caps=True)
    for s in (-1, 1):
        d = Vector((s * 0.55, rnd.uniform(-0.3, 0.3), 1.0)).normalized()
        branch(mid, d, 18.0, 2.0, 3)
    # a broken-off stub
    rod(B, Vector((0.6, 0, 12)), Vector((-7, 1.5, 17)), 1.2, 4, BARK, bark, caps=True)
    B.finish("lib_or1_dead_tree", ao=0.4, top=0.2)


@model
def lib_or1_scrub_patch():
    """a low patch ~56 u across: 5 scrub clumps, 14 dry grass tufts, 12 pebbles (all under 9 u tall)."""
    rnd = random.Random(SEEDOR + 3)
    img = tex_speckle("or1_scrub", PAL["scrub"], PAL["green_dk"], PAL["scrub_lt"], seed=5)
    B = Builder()
    mt = B.mat(material("or1_scrub", img))
    mi = B.mat(material("or1_scrub_vc"))
    for i in range(5):
        a = rnd.uniform(0, math.tau); r = rnd.uniform(4, 22)
        cx, cy = math.cos(a) * r, math.sin(a) * r
        for k in range(3):
            B.blob((cx + rnd.uniform(-2.5, 2.5), cy + rnd.uniform(-2.5, 2.5), rnd.uniform(0.4, 1.6)),
                   (rnd.uniform(2.2, 3.6), rnd.uniform(2.0, 3.2), rnd.uniform(1.4, 2.4)), 1, 1.0,
                   WHITE if k % 2 else (0.9, 0.94, 0.82, 1), mt, rnd, amp=0.38, flat_bottom=True, uvs=0.3)
    GR = [hx("#B8A868"), hx("#A39257"), hx("#C6B67A"), hx("#8E8A4E")]
    for i in range(14):
        a = rnd.uniform(0, math.tau); r = rnd.uniform(2, 27)
        cx, cy = math.cos(a) * r, math.sin(a) * r
        col = GR[i % len(GR)]
        for k in range(5):
            b = rnd.uniform(0, math.tau); h = rnd.uniform(3.5, 7.5); w = rnd.uniform(0.3, 0.5)
            lean = rnd.uniform(0.2, 0.55)
            tx, ty = cx + math.cos(b) * h * lean, cy + math.sin(b) * h * lean
            sx, sy = -math.sin(b) * w, math.cos(b) * w
            v0, v1, v2 = B.bm.verts.new((cx - sx, cy - sy, 0)), B.bm.verts.new((cx + sx, cy + sy, 0)), B.bm.verts.new((tx, ty, h))
            B.tag([B.bm.faces.new([v0, v1, v2])], col, mi)
    PEB = [hx("#B49A78"), hx("#9C826A"), hx("#C8B496")]
    for i in range(12):
        a = rnd.uniform(0, math.tau); r = rnd.uniform(0, 28)
        B.blob((math.cos(a) * r, math.sin(a) * r, -0.4), (rnd.uniform(0.8, 2.0), rnd.uniform(0.7, 1.8), rnd.uniform(0.5, 1.1)), 1, 1.0,
               PEB[i % 3], mi, rnd, amp=0.3)
    B.finish("lib_or1_scrub_patch", ao=0.45, top=0.25)


@model
def lib_or1_rock_scatter():
    """9 half-buried strata rocks (2-9 u tall) and chips over ~64 u: broken desert ground."""
    rnd = random.Random(SEEDOR + 4)
    img = tex_strata("or1_scatter", [hx("#B87050"), hx("#9A5A40"), hx("#CC8A64"), hx("#A86448")], seed=19)
    B = Builder()
    rock = B.mat(material("or1_scatter", img))
    mi = B.mat(material("or1_scatter_vc"))
    for i in range(9):
        a = rnd.uniform(0, math.tau); r = rnd.uniform(0, 26) if i else 0
        s = rnd.uniform(3.5, 9.0) if i else 10.0
        B.blob((math.cos(a) * r, math.sin(a) * r, -s * 0.35), (s * rnd.uniform(1.0, 1.5), s * rnd.uniform(0.8, 1.2), s * rnd.uniform(0.6, 0.9)), 1, 1.0,
               WHITE, rock, rnd, amp=0.32, uvs=0.3)
    for i in range(16):
        a = rnd.uniform(0, math.tau); r = rnd.uniform(6, 32)
        B.blob((math.cos(a) * r, math.sin(a) * r, -0.3), (rnd.uniform(0.7, 1.6),) * 2 + (rnd.uniform(0.4, 0.9),), 1, 1.0,
               hx("#A86A4C") if i % 2 else hx("#C49070"), mi, rnd, amp=0.25)
    B.finish("lib_or1_rock_scatter", ao=0.5, top=0.3)


@model
def lib_or1_snow_rock():
    """a granite boulder group (to ~22 u) with snow caps on the tops and a drift banked at the foot."""
    rnd = random.Random(SEEDOR + 5)
    img = tex_speckle("or1_granite", hx("#8A8E96"), hx("#60646C"), hx("#A8ACB4"), seed=7)
    B = Builder()
    rock = B.mat(material("or1_granite", img))
    mi = B.mat(material("or1_snow_vc"))
    SNOW = hx("#F2F6FC")
    rocks = [((0, 0, 0), (16, 13, 14)), ((15, 6, 0), (9, 8, 9)), ((-13, 5, 0), (8, 7, 7)), ((5, -11, 0), (6, 5, 5))]
    for c, r in rocks:
        B.blob(c, r, 2, 1.0, WHITE, rock, rnd, amp=0.22, uvs=0.4)
        # the snow cap: a squashed, slightly larger blob riding the top
        B.blob((c[0], c[1], c[2] + r[2] * 0.95), (r[0] * 0.86, r[1] * 0.86, r[2] * 0.42), 1, 1.0, SNOW, mi, rnd, amp=0.18)
    # the drift at the foot (windward side)
    B.blob((-4, -14, -1.5), (26, 10, 4.5), 1, 1.0, SNOW, mi, rnd, amp=0.15)
    B.finish("lib_or1_snow_rock", ao=0.35, top=0.35)


@model
def lib_or1_snow_pine():
    """a snow-laden conifer ~86 u: a dark trunk, six tiers of drooping boughs (dark green), snow on each tier's top."""
    rnd = random.Random(SEEDOR + 6)
    img = tex_speckle("or1_needles", hx("#2E4A34"), hx("#1E3424"), hx("#46664A"), seed=9)
    B = Builder()
    nd = B.mat(material("or1_needles", img))
    mi = B.mat(material("or1_pine_vc"))
    SNOW = hx("#EEF3FA")
    B.cyl((0, 0, 0), 2.6, 1.4, 22, 6, hx("#4A3A2C"), mi)
    tiers = 6
    for k in range(tiers):
        t = k / (tiers - 1)
        z = 12 + k * 12.5
        r = 26 * (1 - t) + 6
        h = 18 - 6 * t
        seg = 9
        # a drooping cone tier (rim below its base)
        B.cyl((rnd.uniform(-0.6, 0.6), rnd.uniform(-0.6, 0.6), z - 3), r, r * 0.12, h, seg, WHITE, nd, uvs=0.4, jitter=1.2, rnd=rnd)
        # snow riding the upper half of the tier
        B.cyl((0, 0, z + h * 0.32), r * 0.62, r * 0.08, h * 0.5, seg, SNOW, mi, jitter=0.8, rnd=rnd)
    B.cyl((0, 0, 12 + tiers * 12.5 - 4), 3.0, 0.2, 10, 6, SNOW, mi)
    B.finish("lib_or1_snow_pine", ao=0.45, top=0.4)


@model
def lib_or1_ruin_arch():
    """a broken sandstone arch (~58 u tall, 70 u wide) on two piers, one side's springing gone; a wall stub; fallen blocks."""
    rnd = random.Random(SEEDOR + 7)
    img = tex_strata("or1_sandstone", [hx("#D8C098"), hx("#C4A87C"), hx("#E6D2AE"), hx("#B8996C")], seed=23)
    B = Builder()
    st = B.mat(material("or1_sandstone", img))
    W = WHITE
    for s in (-1, 1):
        bx(B, (s * 28, 0, 2.5), (18, 18, 5), W, st, bevel=0.8, uvs=0.4)                    # plinth
        h = 40 if s < 0 else 30
        bx(B, (s * 28, 0, 5 + h / 2), (13, 13, h), W, st, bevel=0.8, segs=1, uvs=0.4, rot=0.02 * s)   # pier
    # the arch voussoirs: a half-arch springing from the left pier, broken off past the crown
    R, cx, cz = 28.0, 0.0, 45.0
    n = 9
    for k in range(n):
        a0 = math.pi - k * (math.pi / 12.0)
        a1 = a0 - math.pi / 12.0
        if k > 6: break
        am = (a0 + a1) / 2
        x, z = cx + math.cos(am) * R, cz + math.sin(am) * R * 0.55
        bx(B, (x, 0, z), (9.5, 12, 7.5), W, st, bevel=0.6, uvs=0.4, rot=0.0)
    # a wall stub to the right
    bx(B, (52, 4, 9), (24, 8, 18), W, st, bevel=0.7, uvs=0.4)
    bx(B, (60, 4, 20), (10, 8, 6), W, st, bevel=0.7, uvs=0.4)
    # fallen blocks and rubble
    for i in range(7):
        x = rnd.uniform(-10, 40); y = rnd.uniform(-22, -8)
        s = rnd.uniform(4, 8)
        bx(B, (x, y, s * 0.4), (s * 1.2, s, s * 0.8), W, st, bevel=0.5, uvs=0.4, rot=rnd.uniform(-0.6, 0.6))
    for i in range(10):
        a = rnd.uniform(0, math.tau); r = rnd.uniform(8, 40)
        B.blob((math.cos(a) * r, math.sin(a) * r - 6, -0.3), (rnd.uniform(1.2, 2.6),) * 2 + (rnd.uniform(0.8, 1.6),), 1, 1.0, hx("#CDB48C"), st, rnd, amp=0.3, uvs=0.3)
    B.finish("lib_or1_ruin_arch", ao=0.45, top=0.3)


@model
def lib_or1_fence_posts():
    """ranch fence along X, 96 u: six leaning weathered posts, two sagging wires, one post fallen in the sand."""
    rnd = random.Random(SEEDOR + 8)
    img = tex_planks("or1_post", hx("#8E7456"), hx("#544232"), seed=29, boards=1)
    B = Builder()
    wd = B.mat(material("or1_post", img))
    mi = B.mat(material("or1_wire_vc"))
    tops = []
    for k in range(6):
        x = -48 + k * 19.2
        if k == 4:  # the fallen one
            bx(B, (x, -4, 1.2), (2.4, 14, 2.2), WHITE, wd, bevel=0.3, uvs=0.5, rot=0.3)
            tops.append(None)
            continue
        lean = rnd.uniform(-0.08, 0.08)
        h = rnd.uniform(13, 16)
        top = Vector((x + lean * h, rnd.uniform(-0.6, 0.6), h))
        rod(B, Vector((x, 0, -1.5)), top, 1.2, 5, WHITE, wd, caps=True)
        tops.append(top)
    WIRE = hx("#5C5650")
    for zf in (0.92, 0.6):
        prev = None
        for t in tops:
            if t is None:
                prev = None; continue
            p = Vector((t.x, t.y, t.z * zf))
            if prev is not None:
                mid = (prev + p) / 2; mid.z -= 1.6
                rod(B, prev, mid, 0.12, 3, WIRE, mi); rod(B, mid, p, 0.12, 3, WIRE, mi)
            prev = p
    B.finish("lib_or1_fence_posts", ao=0.4, top=0.25)


# ---- run -------------------------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_or1.py", "seed": SEEDOR,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_or1_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
