# COLOSSEUM+ asset library (POSTGAME round 16, 2026-12-22): an ORIGINAL piece for R7 THE RAIL LINE's tunnel - built headless from code
# (no disc data, no reference image; seeded):
#   * lib_tunnel_cliff_pg16   the IRONHOLLOW TUNNEL's portal as a CLIFF FACE: a mass of red rock the line runs into, a cut-stone
#                             portal (pilasters, an arch ring of voussoirs, a keystone, a parapet with a date stone), two splayed
#                             WING WALLS stepping down into the slope, a DEEP dark bore (lighter jambs at its mouth fading to black,
#                             a vault, the track running in), a ballast apron in front
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; the line runs along X INTO the cliff at +X (the face at X 0).
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])
MODELS.clear()
SEED16 = 1616

ROCK, ROCK_DK, ROCK_LT = hx("#A2583E"), hx("#6E3A2A"), hx("#BE7A58")
STONE, STONE_DK, STONE_LT = hx("#A08A70"), hx("#6E5C4A"), hx("#C0A888")
BORE, BORE_MID = hx("#100C0A"), hx("#2A221C")
SLEEPER = hx("#5A4430")
RAIL, RAIL_LT = hx("#4A4B4E"), hx("#9A9CA0")
BALLAST = hx("#8A8276")


@model
def lib_tunnel_cliff_pg16():
    rnd = random.Random(SEED16 + 1)
    B = Builder(); mi = B.mat(material("tunnel_cliff_pg16_vc"))
    R = 15.0                      # the bore's arch radius (the opening 30 wide, 32 high)
    # postgame17: the CLIFF as a SCULPTED MASS (was a slab with painted stripes): a shared-vertex sheet leaning back as it rises, its
    # silhouette irregular and falling away at the sides, red-rock STRATA as real ledges in the geometry, the top running back over the
    # ridge (no box top), the arch's window left open for the masonry, TALUS at the foot
    ys = [-120 + 20 * i for i in range(13)]   # (rpol1: 20 u columns - the back rows' budget)
    rows = [0, 10, 20, 23, 34, 45, 48, 60, 72, 75, 86]
    # rpol1 (ROAD-POLISH r1): the mass falls to the ground at both ends and its back runs DOWN into the ridge (the top used to run
    # 90 u back level and stop in the air: where the ridge falls away it showed as a thin curled sheet over the north portal)
    def htop(y): return max(4.0, 100 - 92 * (abs(y) / 120.0) ** 2.4 + 8 * noise.noise(Vector((y * 0.035, 4.2, 0.3))) * (1 - abs(y) / 140.0))
    P = []
    for y in ys:
        col = []
        th = htop(y)
        for k, z0 in enumerate(rows + [999]):
            z = min(z0, th)
            x = 6 + 0.32 * z + 5.0 * noise.noise(Vector((y * 0.06, z * 0.08, 2.1)))
            if z0 in (23, 48, 75) and z0 < th: x -= 4.0          # a stratum's ledge (rpol1: not on rows folded into the top)
            col.append((x, y, z))
        xt = 6 + 0.32 * th
        col.append((xt + 12, y, th + 1 + 3 * noise.noise(Vector((y * 0.05, 1.1, 0.0)))))   # the top, rounded over
        # cpol2 (coordinator: "the tunnel cliff's back is one flat slab from the side"): the back is a broken, stepped rock
        # slope spreading into a ridge - ledges every ~third of the drop (a flat shelf, then a short steep riser), each
        # column's back wandering in and out (gullies and buttresses), down to the ground ~120 u behind the face
        for k, (dx, fz) in enumerate(((30, 0.84), (54, 0.58), (64, 0.50), (84, 0.30), (96, 0.23), (118, -0.06))):
            nb = noise.noise(Vector((y * 0.045, k * 0.7, 5.3)))
            col.append((xt + dx + 9.0 * nb, y, th * fz + (3.5 * noise.noise(Vector((y * 0.08, k * 1.3, 7.1))) if 0 < k < 5 else 0) - (6 if k == 5 else 0)))
        P.append(col)
    band = [ROCK_DK, ROCK, ROCK_LT, ROCK, ROCK_DK, ROCK_LT, ROCK, ROCK_DK, ROCK_LT, ROCK, ROCK, ROCK,
            ROCK_LT, ROCK, ROCK_LT, ROCK_DK, ROCK, ROCK_LT, ROCK_DK, ROCK_DK]   # cpol2: the back's shelves pale, its risers darker
    V = [[B.bm.verts.new(q) for q in row] for row in P]
    for i in range(len(P) - 1):
        for j in range(len(P[0]) - 1):
            yc = (ys[i] + ys[i + 1]) / 2; zc = (P[i][j][2] + P[i][j + 1][2]) / 2
            if abs(P[i][j][2] - P[i][j + 1][2]) < 0.01 and abs(P[i + 1][j][2] - P[i + 1][j + 1][2]) < 0.01 and abs(P[i][j][0] - P[i][j + 1][0]) < 0.01: continue   # rpol1: a row folded into the top (no area)
            if j <= len(rows) and abs(yc) < R + 20 and zc < 17 + R + 14: continue      # the portal's masonry stands here (rpol1: the face only, not the back)
            f = B.bm.faces.new((V[i][j], V[i + 1][j], V[i + 1][j + 1], V[i][j + 1]))
            B.tag([f], band[min(j, len(band) - 1)], mi); f.smooth = j <= len(rows)   # cpol2: the back faceted (no single smooth sheet)
    # behind the masonry: rock filling up to the face over the arch
    B.box((10, 0, (17 + R + 14 + 60) / 2), (10, 2 * (R + 20), 60 - (17 + R + 14)), ROCK_DK, mi)
    for k in range(3):                                            # talus at the foot, beyond the wing walls (rpol1: 6; cpol2: 3 - the back's budget)
        s = 1 if k % 2 else -1
        B.blob((rnd.uniform(-14, 4), s * rnd.uniform(R + 44, 110), 0), (rnd.uniform(5, 10), rnd.uniform(5, 10), rnd.uniform(3, 7)), 0, 1.0, (ROCK_DK, ROCK, ROCK_LT)[k % 3], mi, rnd, amp=0.3)    # the cut-stone face: two pilaster walls beside the arch, the arch ring, a spandrel and a parapet with a date stone
    for s in (-1, 1):
        B.box((2, s * (R + 10), 16), (6, 20, 32), STONE, mi)
        B.box((1.5, s * (R + 21), 18), (7, 3, 36), STONE_LT, mi)              # the pilaster's quoins
    n = 9
    for i in range(n):
        a = math.pi * (i + 0.5) / n
        B.box((1.6, math.cos(a) * (R + 3), 17 + math.sin(a) * (R + 3)), (6.8, 6.4, 4.4), STONE_LT if i % 2 else STONE, mi, rot=0.0)
    B.box((1.2, 0, 17 + R + 4.5), (7.6, 5, 7), STONE_DK, mi)                   # the keystone
    B.box((2, 0, 17 + R + 10), (6, 2 * (R + 22), 10), STONE, mi)               # the spandrel
    B.box((0.5, 0, 17 + R + 17), (9, 2 * (R + 25), 4), STONE_DK, mi)            # the parapet
    B.box((-1.4, 0, 17 + R + 10), (0.6, 12, 5), STONE_LT, mi)                  # the date stone
    # the WING WALLS: splayed out from the face toward the approach (-X), stepping down into the slope
    for s in (-1, 1):
        for k in range(3):
            L = 14.0
            ang = s * 0.55
            cx = -6 - k * L * math.cos(0.55)
            cy = s * (R + 30) + s * k * L * math.sin(0.55)
            B.box((cx, cy, (34 - k * 9) / 2), (L, 5, 34 - k * 9), STONE if k % 2 else STONE_DK, mi, rot=-ang)
            if k < 1: B.box((cx, cy, 34 - k * 9 + 0.8), (L + 1, 6, 1.6), STONE_LT, mi, rot=-ang)   # (rpol1: the low step without its cap)
    # the BORE: lighter jambs and vault at its mouth fading to black inside - its depth reads from outside
    for k, (x0, x1, c) in enumerate(((2, 18, BORE_MID), (18, 90, BORE))):
        L = x1 - x0
        for s in (-1, 1):
            B.box(((x0 + x1) / 2, s * (R - 0.5), 8.5), (L, 1.0, 17), c, mi)      # side walls
        B.cyl(((x0 + x1) / 2, 0, 17), R - 0.5, R - 0.5, L, 10 if k == 0 else 6, c, mi, cap=False, rot=(0, math.pi / 2))   # (rpol1: no end caps, 6 sides in the black)
        B.box(((x0 + x1) / 2, 0, -0.2), (L, 2 * R, 0.4), c, mi)                   # the floor
    B.box((90, 0, 16), (1, 2 * R, 32), BORE, mi)                                   # the far end (black)
    # the track running in, a ballast apron in front (rpol1: sleepers only where the light reaches, one rail box each)
    for i in range(4):   # cpol2: 4 sleepers (the back's rows took the budget; the road's own track runs up to the apron)
        x = -16 + i * 6.5
        B.box((x, 0, 0.5), (2.2, 16.0, 1.0), SLEEPER, mi)
    for s in (-1, 1):
        B.box((34, s * 5.0, 1.7), (100, 1.0, 1.6), RAIL, mi)
    B.box((-12, 0, -0.2), (28, 34, 0.6), BALLAST, mi)
    B.finish("lib_tunnel_cliff_pg16", ao=0.45)


manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_pg16.py", "seed": SEED16,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_pg16_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
