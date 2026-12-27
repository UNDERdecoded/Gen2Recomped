# COLOSSEUM+ asset library (CPLUS-LEAGUE-3, 2026-12-25, "-- league3"): ORIGINAL models for VICTORY ROAD's BLIND DEEP
# (COLOSSEUM_PLUS.md 50.3) - the rangers' TIMBER SHORING across the way down to the UNDERLAKE (round 1 stood a flat grey
# crag wall there) - built headless from code (no disc data, no reference image; seeded, so a run rebuilds the same file):
#   * lib_shoring_frame_lg3   a mine SHORING SET: two adzed timber posts on stone footings, a cap beam with corbel blocks,
#                             a sill log, driven wedges, a cross-strut high up, iron straps and spikes, a lantern hook;
#                             70 u clear between the posts, 44 u tall - it stays when the way is open
#   * lib_shoring_boards_lg3  the LAGGING the crew still has nailed across the set: eight rough planks of uneven length,
#                             two X braces, rubble and dust piled against the foot (the gate: sinks away once opened)
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y (faces the camera at f 0).
#   blender.exe -b --factory-startup --python make_library_models_league3.py -- <outdir> [name,name,...]
# then: python pack_glb.py <outdir>/<name>.glb  (each file < 64 KB)
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])   # PAL, hx, reset, material, Builder, export, model, MODELS, OUT, ONLY
MODELS.clear()
SEEDL3 = 5003

WOOD, WOOD_DK, WOOD_LT = hx("#7A5A3A"), hx("#4E3824"), hx("#9C7A52")
PLANK, PLANK_DK, PLANK_LT = hx("#8A6A44"), hx("#5E462E"), hx("#AA8A60")
IRON, IRON_DK = hx("#5A5C60"), hx("#36383C")
STONE, STONE_DK, STONE_LT = hx("#7E7870"), hx("#55504A"), hx("#9C968C")
DUST, DUST_DK = hx("#7A6A58"), hx("#5A4C3E")
LAMP = hx("#E8B860")

HALF = 35.0      # half the clear span between the posts
POST_H = 42.0


def along(B, mi, p, d, L, r1, r2, col, seg=6):
    """a log from p along unit d (length L): cyl's +Z axis -> d (rx about X, then ry about Y), as ranger2's stems"""
    rx = -math.asin(max(-1.0, min(1.0, d[1])))
    ry = math.atan2(d[0], d[2])
    B.cyl(p, r1, r2, L, seg, col, mi, rot=(rx, ry))


def unit(a, b):
    d = (b[0] - a[0], b[1] - a[1], b[2] - a[2])
    L = math.sqrt(d[0] ** 2 + d[1] ** 2 + d[2] ** 2)
    return (d[0] / L, d[1] / L, d[2] / L), L


@model
def lib_shoring_frame_lg3():
    rnd = random.Random(SEEDL3 + 1)
    B = Builder(); mi = B.mat(material("shoring_frame_lg3_vc"))
    for s in (-1, 1):
        x = s * (HALF + 2.6)
        # the stone footing, the post (squared timber: an 8-sided log with adze facets), its foot wedge
        B.blob((x, 0.4, 0.0), (5.2, 4.6, 2.4), 1, 1.0, STONE, mi, rnd, amp=0.18)
        B.cyl((x, 0, 1.6), 2.5, 2.3, POST_H - 1.6, 8, WOOD if s < 0 else WOOD_DK, mi)
        B.box((x - s * 3.0, -0.2, 2.4), (1.4, 3.4, 2.2), WOOD_LT, mi, rot=0.1 * s)
        # iron straps round the post, spikes
        for z in (10.0, 26.0, POST_H - 4.0):
            B.cyl((x, 0, z), 2.65, 2.65, 0.8, 8, IRON_DK, mi)
        # the corbel block under the cap
        B.box((x - s * 1.5, 0, POST_H + 0.9), (7.0, 5.0, 1.8), WOOD_LT, mi, bevel=0.2)
    # the CAP BEAM across the top, wedges driven over it into the rock
    B.box((0, 0, POST_H + 3.6), (2 * HALF + 14.0, 5.0, 3.8), WOOD_DK, mi, bevel=0.3)
    for k in range(5):
        x = -HALF + 6 + k * (2 * HALF - 12) / 4 + rnd.uniform(-2, 2)
        B.box((x, 0.2, POST_H + 6.2), (3.4, 4.2, 1.4), WOOD_LT, mi, rot=rnd.uniform(-0.15, 0.15))
    # the cross-strut (a lighter log) a third of the way down, with a lantern hook and its hanging lantern
    B.box((0, -0.6, POST_H - 9.0), (2 * HALF + 4.0, 2.6, 2.4), WOOD, mi)
    B.box((-HALF * 0.45, -2.2, POST_H - 11.5), (0.5, 0.5, 4.0), IRON, mi)
    B.box((-HALF * 0.45, -2.2, POST_H - 14.3), (2.0, 2.0, 2.6), LAMP, mi)
    B.box((-HALF * 0.45, -2.2, POST_H - 12.7), (2.6, 2.6, 0.5), IRON_DK, mi)
    # the SILL log along the floor between the footings (low: walked over)
    B.cyl((-HALF - 1.0, 1.6, 0.9), 1.1, 1.1, 2 * HALF + 2.0, 6, WOOD_DK, mi, rot=(0, math.pi / 2))
    # rubble against the outside of each post (the rock the set holds back)
    for s in (-1, 1):
        for k in range(3):
            B.blob((s * (HALF + 7 + rnd.uniform(0, 4)), rnd.uniform(-1, 3), 0.2), (rnd.uniform(2.4, 3.8), rnd.uniform(2.0, 3.0), rnd.uniform(1.4, 2.6)), 1, 1.0,
                   STONE_DK if k % 2 else STONE_LT, mi, rnd, amp=0.25)
    B.finish("lib_shoring_frame_lg3", ao=0.5)


@model
def lib_shoring_boards_lg3():
    rnd = random.Random(SEEDL3 + 2)
    B = Builder(); mi = B.mat(material("shoring_boards_lg3_vc"))
    # the LAGGING: rough planks nailed across the set's front, uneven ends, small gaps
    z = 2.0
    for k in range(8):
        h = rnd.uniform(3.6, 4.6)
        L = 2 * HALF + rnd.uniform(1.0, 6.0)
        x0 = rnd.uniform(-2.0, 2.0)
        col = (PLANK, PLANK_DK, PLANK_LT)[k % 3]
        B.box((x0, -2.6, z + h / 2), (L, 1.0, h), col, mi, rot=rnd.uniform(-0.03, 0.03))
        for s in (-1, 1):  # the nail heads at the posts
            B.box((s * (HALF + 1.5), -3.2, z + h / 2), (0.6, 0.4, 0.6), IRON_DK, mi)
        z += h + rnd.uniform(0.3, 0.9)
        if z > POST_H - 4: break
    # two X braces over the lagging
    for a, b in (((-HALF, -4.0, 3.0), (HALF, -4.0, POST_H - 6.0)), ((HALF, -4.4, 3.0), (-HALF, -4.4, POST_H - 6.0))):
        d, L = unit(a, b)
        along(B, mi, a, d, L, 1.2, 1.1, WOOD_DK, seg=6)
    # a painted ranger warning board on the middle
    B.box((0, -5.4, POST_H * 0.55), (12.0, 0.4, 6.0), hx("#C8B080"), mi)
    B.box((0, -5.7, POST_H * 0.55), (9.0, 0.3, 1.4), hx("#A8402A"), mi)
    # rubble and dust drifted against the foot
    for k in range(7):
        B.blob((rnd.uniform(-HALF + 4, HALF - 4), rnd.uniform(-6.5, -4.0), 0.1), (rnd.uniform(2.6, 4.4), rnd.uniform(1.8, 2.8), rnd.uniform(1.0, 2.2)), 1, 1.0,
               DUST if k % 2 else DUST_DK, mi, rnd, amp=0.25)
    B.finish("lib_shoring_boards_lg3", ao=0.45)


# ---- run -----------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_league3.py", "seed": SEEDL3,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_league3_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
