# COLOSSEUM+ asset library (CPLUS-LEAGUE-4, 2026-12-25, "-- league4"): ORIGINAL models for THE ORRE LEAGUE HALL on the
# mesa's crown (COLOSSEUM_PLUS.md 50.4) - the Elite Four's building, its plaza and its approach - built headless from code
# (no disc data, no reference image; seeded, so a run rebuilds the same file). Orre's look: sun-baked sandstone, pale
# marble trim, terracotta friezes, bronze and gold fittings, teal glass (the desert's colours with Realgam's glass).
#   * lib_league_hall_lg4    the HALL's body: a stepped plinth, a long sandstone block of marble pilasters and tall teal
#                            glass bays, a terracotta frieze, the cornice and attic; 196 u wide, 104 u deep, front at the
#                            origin, its middle 50 u left for the portal
#   * lib_league_portal_lg4  the raised marble FRONTISPIECE - the great portal (a 28 x 36 u opening for the door panel, a
#                            bronze arch, the gold League medallion, a stepped pediment, two lamps); set at the hall's origin
#   * lib_league_dome_lg4    the GLASS DOME on its colonnaded drum: teal glass rings banded in bronze, the lantern, a
#                            gold spire and the beacon (stands on the attic: y 84 in the field, 58 u back)
#   * lib_league_tower_lg4   a corner TOWER: a sandstone shaft with setbacks and slit windows, a glass lantern room, a
#                            pyramid cap and finial, the League banner hung down its front
#   * lib_league_stair_lg4   the GRAND STAIR up the podium: six marble steps (80 u wide, 12 u rise over 24 u), cheek
#                            walls with plinths and bronze braziers
#   * lib_league_pylon_lg4   a PROCESSIONAL PYLON for the way: a banded sandstone pillar on a stepped base, a bronze fire
#                            bowl burning on top, a red-and-gold banner
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y (faces the camera at f 0).
#   blender.exe -b --factory-startup --python make_library_models_league4.py -- <outdir> [name,name,...]
# then: python pack_glb.py <outdir>/<name>.glb  (each file < 64 KB)
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])   # PAL, hx, reset, material, Builder, export, model, MODELS, OUT, ONLY, tex_*
MODELS.clear()
SEEDL4 = 5004

SAND, SAND_DK, SAND_LT = hx("#D2AE7C"), hx("#A8835A"), hx("#E6C99C")
MARBLE, MARBLE_DK = hx("#EEE6D6"), hx("#C9BEA8")
TERRA, TERRA_DK = hx("#B0603E"), hx("#7E3E28")
BRONZE, BRONZE_DK, GOLD = hx("#8C6A38"), hx("#5E4422"), hx("#D8B050")
GLASS, GLASS_LT, GLASS_DK = hx("#3E8C98"), hx("#7CC4CC"), hx("#24545E")
SLATE = hx("#4E555C")
RED, RED_DK = hx("#A8302C"), hx("#6E1E1C")
FIRE, FIRE_HOT = hx("#F09A38"), hx("#FFE08A")
SHADOW = hx("#2E2620")


def stone_mats(B, key):
    """a speckled sandstone grain (multiplied by the vertex colour) + a plain vertex-colour material (glass, metal)"""
    img = tex_speckle("league4_stone_" + key, hx("#D8D0C4"), hx("#B8AE9E"), hx("#F2ECE2"), seed=SEEDL4 + len(key))
    ms = B.mat(material("league4_stone_" + key, img))
    mv = B.mat(material("league4_vc_" + key))
    return ms, mv


def medallion(B, mv, x, y, z, r):
    """the League medallion: a gold disc, a teal inner disc, a gold star-like boss (facing -Y)"""
    B.cyl((x, y, z), r, r, 1.2, 16, GOLD, mv, rot=(math.pi / 2, 0))
    B.cyl((x, y - 1.2, z), r * 0.72, r * 0.72, 0.6, 16, GLASS, mv, rot=(math.pi / 2, 0))
    B.cyl((x, y - 1.8, z), r * 0.34, r * 0.1, 1.6, 6, GOLD, mv, rot=(math.pi / 2, 0))


@model
def lib_league_hall_lg4():
    B = Builder(); ms, mv = stone_mats(B, "hall")
    W, D, H = 196.0, 104.0, 64.0
    # the stepped plinth and the main block (its front at y 6, behind the frontispiece)
    B.box((0, D / 2 + 4, 2.0), (W + 10, D + 12, 4.0), SAND_DK, ms, uvs=1.5)
    B.box((0, D / 2 + 5, 5.0), (W + 4, D + 6, 2.0), MARBLE_DK, ms, uvs=1.5)
    B.box((0, D / 2 + 6, 6 + H / 2), (W, D, H), SAND, ms, uvs=1.5)
    # the frieze (a terracotta band with a darker fillet), the cornice, the attic (stepped back)
    B.box((0, 5.2, 6 + H - 5), (W, 1.6, 6.0), TERRA, ms)
    B.box((0, 4.3, 6 + H - 7.2), (W, 0.6, 1.0), TERRA_DK, mv)
    B.box((0, D / 2 + 6, 6 + H + 1.5), (W + 6, D + 6, 3.0), MARBLE, ms)
    B.box((0, D / 2 + 10, 6 + H + 7.5), (W - 40, D - 20, 9.0), SAND_LT, ms)
    B.box((0, D / 2 + 10, 6 + H + 12.5), (W - 36, D - 16, 1.6), MARBLE, ms)
    # pilasters and the tall glass bays between them (both wings of the facade; the portal's 50 u in the middle)
    xs = [-94, -74, -54, -34, 34, 54, 74, 94]
    for x in xs:
        B.box((x, 4.6, 6 + 30), (5.2, 3.2, 58.0), MARBLE, ms)
        B.box((x, 4.2, 6 + 61), (7.0, 4.0, 2.6), MARBLE_DK, ms)
    for a, b in ((-94, -74), (-74, -54), (-54, -34), (34, 54), (54, 74), (74, 94)):
        cx = (a + b) / 2
        B.box((cx, 5.6, 6 + 27), (13.0, 0.8, 40.0), GLASS, mv)
        B.box((cx, 5.3, 6 + 27), (1.0, 0.6, 40.0), BRONZE, mv)             # the mullion
        B.box((cx, 5.3, 6 + 30), (13.0, 0.6, 1.0), BRONZE, mv)             # the transom
        B.box((cx, 5.0, 6 + 49), (13.0, 1.4, 2.4), MARBLE_DK, ms)          # the lintel
    # the corners: stepped buttresses
    for s in (-1, 1):
        B.box((s * (W / 2 + 2), 10, 6 + 26), (8.0, 14.0, 52.0), SAND_DK, ms)
        B.box((s * (W / 2 + 2), 10, 6 + 54), (6.0, 12.0, 4.0), MARBLE_DK, ms)
    # (the middle 50 u of the front: the separate PORTAL piece, lib_league_portal_lg4 - its back wall closes the gap)
    B.box((0, 7.0, 6 + H / 2), (50.0, 1.0, H), SAND_DK, ms)
    B.finish("lib_league_hall_lg4", ao=0.4, top=0.22)


@model
def lib_league_portal_lg4():
    B = Builder(); ms, mv = stone_mats(B, "portal")
    # THE FRONTISPIECE: raised marble, the great portal (opening x -14..14, z 0..36; the door panel stands at y 6)
    FW, FH = 50.0, 84.0
    for s in (-1, 1):
        B.box((s * 19.5, 2.5, FH / 2), (11.0, 7.0, FH), MARBLE, ms)          # the jambs / piers
        B.box((s * 19.5, -1.2, FH / 2), (13.0, 1.0, 4.0), MARBLE_DK, ms)     # a band
        B.box((s * 25.5, 2.0, 2.0), (2.0, 8.0, 4.0), SAND_DK, ms)
        B.box((s * 15.0, 3.0, 18), (2.0, 6.0, 36.0), BRONZE_DK, mv)          # the bronze door frame
    B.box((0, 2.5, 36 + (FH - 36) / 2), (28.0, 7.0, FH - 36), MARBLE, ms)    # over the opening
    B.box((0, 7.5, 18), (28.0, 1.0, 36.0), SHADOW, mv)                        # the recess behind the door panel
    B.box((0, 3.0, 0.3), (28.0, 9.0, 0.6), MARBLE_DK, ms)                     # the threshold
    # the bronze arch over the door (a half ring of voussoirs), the medallion, the pediment
    for k in range(9):
        a = math.pi * k / 8
        B.box((math.cos(a) * 15.5, -1.0, 37 + math.sin(a) * 9.0), (4.2, 2.0, 3.0), BRONZE if k % 2 else GOLD, mv, rot=0)
    medallion(B, mv, 0, -1.5, 60, 9.0)
    B.box((0, 1.8, FH + 1.5), (FW + 6, 8.0, 3.0), MARBLE_DK, ms)
    for k in range(4):
        B.box((0, 2.0, FH + 4.5 + k * 3.0), (FW - k * 12.0, 7.0, 3.0), MARBLE if k % 2 == 0 else MARBLE_DK, ms)
    B.box((0, 2.0, FH + 17.0), (6.0, 6.0, 4.0), GOLD, mv)
    # gold lamps either side of the portal
    for s in (-1, 1):
        B.box((s * 30, -0.5, 30), (1.4, 2.4, 1.4), BRONZE_DK, mv)
        B.cyl((s * 30, -2.0, 26), 2.2, 2.6, 6.0, 8, GLASS_LT, mv)
        B.cyl((s * 30, -2.0, 32), 2.8, 0.6, 2.6, 8, BRONZE, mv)
    B.finish("lib_league_portal_lg4", ao=0.4, top=0.22)


@model
def lib_league_dome_lg4():
    B = Builder(); mv = B.mat(material("league4_vc_dome")); ms = mv   # (vertex colour only: no uvs written - a small file)
    R = 40.0
    S = 20
    # the drum: a marble ring with a colonnade round it, a bronze band
    B.cyl((0, 0, 0), R + 4, R + 4, 3.0, S, MARBLE_DK, ms)
    B.cyl((0, 0, 3.0), R, R, 16.0, S, SAND_LT, ms, cap=False)
    for k in range(12):
        a = 2 * math.pi * k / 12
        B.cyl((math.cos(a) * (R + 2.5), math.sin(a) * (R + 2.5), 3.0), 1.4, 1.2, 16.0, 6, MARBLE, ms, cap=False)
    B.cyl((0, 0, 19.0), R + 4, R + 4, 2.4, S, MARBLE, ms)
    B.cyl((0, 0, 21.4), R + 1, R + 1, 1.2, S, BRONZE, mv, cap=False)
    # the dome: glass rings banded in bronze
    z = 22.6
    n = 5
    for k in range(n):
        a0, a1 = (math.pi / 2) * k / n, (math.pi / 2) * (k + 1) / n
        r0, r1 = R * math.cos(a0), R * math.cos(a1)
        dh = R * 0.82 * (math.sin(a1) - math.sin(a0))
        B.cyl((0, 0, z), r0, max(r1, 6.0), dh, S, GLASS if k % 2 == 0 else GLASS_LT, mv, cap=(k == n - 1))
        z += dh
        if k < n - 1:
            B.cyl((0, 0, z - 0.6), r1 + 0.5, r1 + 0.5, 1.2, S, BRONZE, mv, cap=False)
    # eight bronze ribs (thin slabs leaning in along the dome)
    for k in range(8):
        a = 2 * math.pi * k / 8
        for j in range(3):
            t0 = (math.pi / 2) * j / 3
            rr = R * math.cos(t0 + 0.2) + 0.4
            zz = 22.6 + R * 0.82 * math.sin(t0 + 0.2)
            B.box((math.cos(a) * rr, math.sin(a) * rr, zz), (1.2, 1.2, 9.0), BRONZE_DK, mv, rot=a)
    # the lantern, the spire, the beacon
    B.cyl((0, 0, z), 8.0, 8.0, 2.0, 12, MARBLE, ms)
    B.cyl((0, 0, z + 2.0), 6.5, 6.5, 9.0, 12, GLASS_LT, mv)
    for k in range(6):
        a = 2 * math.pi * k / 6
        B.box((math.cos(a) * 6.6, math.sin(a) * 6.6, z + 6.5), (1.2, 1.2, 9.0), BRONZE, mv, rot=a)
    B.cyl((0, 0, z + 11.0), 8.0, 1.0, 10.0, 12, BRONZE, mv)
    B.cyl((0, 0, z + 21.0), 1.0, 0.3, 16.0, 6, GOLD, mv)
    B.blob((0, 0, z + 36.0), (2.6, 2.6, 2.6), 1, 1.0, FIRE_HOT, mv, None, amp=0.0)
    B.finish("lib_league_dome_lg4", ao=0.3, top=0.3)


@model
def lib_league_tower_lg4():
    B = Builder(); ms, mv = stone_mats(B, "tower")
    # the shaft in three setbacks
    B.box((0, 0, 3.0), (30.0, 30.0, 6.0), SAND_DK, ms)
    B.box((0, 0, 6 + 30), (26.0, 26.0, 60.0), SAND, ms, uvs=1.5)
    B.box((0, 0, 66 + 1.5), (28.0, 28.0, 3.0), MARBLE, ms)
    B.box((0, 0, 69 + 15), (22.0, 22.0, 30.0), SAND_LT, ms)
    B.box((0, 0, 99 + 1.5), (25.0, 25.0, 3.0), MARBLE, ms)
    # slit windows on the four faces, corner quoins
    for (nx, ny, rot) in ((0, -1, 0.0), (0, 1, 0.0), (-1, 0, math.pi / 2), (1, 0, math.pi / 2)):
        for z in (24, 46):
            B.box((nx * 13.2, ny * 13.2, z), (3.0 if ny else 0.8, 0.8 if ny else 3.0, 12.0), GLASS_DK, mv)
        B.box((nx * 11.2, ny * 11.2, 84), (5.0 if ny else 0.8, 0.8 if ny else 5.0, 18.0), GLASS, mv)
    for sx in (-1, 1):
        for sy in (-1, 1):
            for z in range(10, 64, 12):
                B.box((sx * 12.6, sy * 12.6, z), (2.4, 2.4, 5.0), MARBLE_DK, ms)
    # the glass lantern room, its bronze corners, the pyramid cap and the finial
    B.box((0, 0, 102 + 7), (18.0, 18.0, 14.0), GLASS_LT, mv)
    for sx in (-1, 1):
        for sy in (-1, 1):
            B.box((sx * 9, sy * 9, 109), (1.6, 1.6, 14.0), BRONZE, mv)
    B.box((0, 0, 116.8), (22.0, 22.0, 1.6), MARBLE, ms)
    B.cyl((0, 0, 117.6), 15.0, 1.0, 16.0, 4, SLATE, mv, rot=(0, 0))
    B.cyl((0, 0, 133.0), 0.8, 0.3, 8.0, 6, GOLD, mv)
    # the banner down the front (red, a gold border, the medallion)
    B.box((0, -13.6, 46), (12.0, 0.5, 34.0), RED, mv)
    B.box((0, -13.9, 46), (12.6, 0.3, 1.2), GOLD, mv)
    B.box((0, -13.9, 63), (13.0, 0.6, 1.6), BRONZE, mv)
    B.box((0, -13.9, 30), (12.6, 0.3, 1.2), GOLD, mv)
    B.cyl((0, -14.2, 50), 4.0, 4.0, 0.5, 12, GOLD, mv, rot=(math.pi / 2, 0))
    B.finish("lib_league_tower_lg4", ao=0.42)


@model
def lib_league_stair_lg4():
    B = Builder(); ms, mv = stone_mats(B, "stair")
    W, RISE, RUN, N = 80.0, 12.0, 24.0, 6
    for k in range(N):
        y0 = -RUN + k * (RUN / N)
        z1 = (k + 1) * RISE / N
        d = -y0
        B.box((0, y0 + d / 2, z1 / 2), (W, d, z1), MARBLE if k % 2 == 0 else MARBLE_DK, ms)
    # cheek walls, plinths, braziers
    for s in (-1, 1):
        x = s * (W / 2 + 4)
        B.box((x, -RUN / 2, 8.0), (8.0, RUN + 2, 16.0), SAND_DK, ms)
        B.box((x, -RUN + 2, 18.0), (10.0, 6.0, 4.0), MARBLE, ms)
        B.cyl((x, -RUN + 2, 20.0), 2.0, 1.6, 4.0, 8, BRONZE_DK, mv)
        B.cyl((x, -RUN + 2, 24.0), 2.6, 5.0, 3.6, 10, BRONZE, mv)
        B.cyl((x, -RUN + 2, 27.2), 2.2, 2.2, 0.5, 10, FIRE, mv)   # (league4: coals; the flame is MOLTRES's, plus/fx/FlameFx kind "stair")
    B.finish("lib_league_stair_lg4", ao=0.35)


@model
def lib_league_pylon_lg4():
    B = Builder(); ms, mv = stone_mats(B, "pylon")
    B.box((0, 0, 1.5), (14.0, 14.0, 3.0), SAND_DK, ms)
    B.box((0, 0, 4.0), (11.0, 11.0, 2.0), MARBLE_DK, ms)
    B.box((0, 0, 5 + 15), (8.0, 8.0, 30.0), SAND, ms)
    for z in (12.0, 28.0):
        B.box((0, 0, z), (8.8, 8.8, 1.4), BRONZE, mv)
    B.box((0, 0, 36.0), (10.0, 10.0, 2.0), MARBLE, ms)
    B.cyl((0, 0, 37.0), 2.4, 2.0, 3.0, 8, BRONZE_DK, mv)
    B.cyl((0, 0, 40.0), 3.0, 6.0, 4.0, 10, BRONZE, mv)
    # (league4, user: "actual flames from moltres head instead of the primitive prisms": the bowl is left empty - the
    # flame is MOLTRES's own head particles, plus/fx/FlameFx kind "pylon", seated on the bowl at z 44)
    B.cyl((0, 0, 43.2), 2.8, 2.8, 0.6, 10, FIRE, mv)   # the coals' glow in the bowl (a flat disc, under the flame)
    # the banner on the front: red, gold border, a gold disc
    B.box((0, -4.4, 22.0), (7.0, 0.4, 16.0), RED, mv)
    B.box((0, -4.6, 30.0), (8.0, 0.4, 1.0), GOLD, mv)
    B.box((0, -4.6, 14.4), (7.0, 0.3, 0.8), GOLD, mv)
    B.cyl((0, -4.8, 24.0), 2.2, 2.2, 0.3, 10, GOLD, mv, rot=(math.pi / 2, 0))
    B.finish("lib_league_pylon_lg4", ao=0.4)


# ---- run -----------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_league4.py", "seed": SEEDL4,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_league4_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
