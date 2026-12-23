# COLOSSEUM+ asset library (SUMMON round 1, 2026-12-22): ORIGINAL pieces for THE SUMMONING SIGNAL (COLOSSEUM_PLUS.md 45) -
# the signal an outpost builds on a road plot: a stepped octagonal stone dais with a gold rune ring, eight rune posts, four
# iron brazier bowls, a banded obelisk spire with a violet crystal at its tip (lit at run time), and a lectern in front where
# the TOME is laid. Desert-Orre stone and rust-iron to sit beside the outpost pieces (make_library_models_ob1.py). Built
# headless from code (no disc data, no reference image; seeded). Run:
#   blender.exe -b --factory-startup --python make_library_models_sm1.py -- <outdir> [name,name,...]
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y (faces the camera at f 0).
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])
MODELS.clear()
SEED_SM = 4343

STONE, STONE_DK, STONE_LT = hx("#9A8B78"), hx("#6E6252"), hx("#B8A994")
OBSID, OBSID_LT = hx("#3E3848"), hx("#5A5266")
GOLD, GOLD_DK = hx("#C8A050"), hx("#8E6E30")
IRON, IRON_DK, RUST = hx("#5A5E62"), hx("#3A3C40"), hx("#8C4A2C")
EMBER, EMBER_HOT = hx("#B04A20"), hx("#F0A040")
CRYSTAL, CRYSTAL_LT = hx("#8A60D0"), hx("#C8A8F8")
WOOD, WOOD_DK = hx("#8A6A4C"), hx("#5A4230")
PAGE, INK = hx("#E8DEC4"), hx("#5A3A6A")


def bar(B, a, b, w, color, mi, h=None):
    a, b = Vector(a), Vector(b)
    d = b - a
    L = d.length
    if L < 1e-4: return
    faces = B.box((0, 0, 0), (w, h or w, L), color, mi)
    q = Vector((0, 0, 1)).rotation_difference(d.normalized())
    mid = (a + b) / 2
    for v in {v for f in faces for v in f.verts}:
        v.co = q @ v.co + mid


@model
def lib_summon_signal_sm1():
    rnd = random.Random(SEED_SM + 1)
    B = Builder(); mi = B.mat(material("summon_signal_sm1_vc"))
    # the dais: two octagonal steps, chipped
    B.cyl((0, 0, 0), 13.0, 12.6, 2.0, 8, STONE_DK, mi, jitter=0.25, rnd=rnd, rot=(0, 0))
    B.cyl((0, 0, 2.0), 11.0, 10.6, 1.8, 8, STONE, mi, jitter=0.2, rnd=rnd)
    B.cyl((0, 0, 3.8), 7.0, 6.8, 0.6, 8, STONE_LT, mi)
    # the rune ring: gold segments set in the upper step
    for k in range(8):
        a = k / 8 * math.pi * 2
        B.box((math.cos(a) * 8.8, math.sin(a) * 8.8, 3.85), (4.4, 0.5, 0.15), GOLD, mi, rot=a + math.pi / 2)
    # eight rune posts on the lower rim
    for k in range(8):
        a = (k + 0.5) / 8 * math.pi * 2
        x, y = math.cos(a) * 11.8, math.sin(a) * 11.8
        B.box((x, y, 3.8), (1.5, 1.5, 3.6), OBSID if k % 2 else GOLD_DK, mi, rot=a)
    # four brazier bowls on iron tripods (the summon's fire burns in them)
    for k in range(4):
        a = k / 4 * math.pi * 2 + math.pi / 4
        x, y = math.cos(a) * 9.0, math.sin(a) * 9.0
        B.box((x, y, 6.0), (0.7, 0.7, 4.4), IRON_DK, mi, rot=a)
        B.cyl((x, y, 8.0), 1.0, 2.1, 1.6, 6, IRON, mi, cap=False)
        B.box((x, y, 9.2), (2.4, 2.4, 0.5), EMBER_HOT if k % 2 else EMBER, mi, rot=a)
    # summon2: the dais CENTRE is open - a gold rune circle where the summoned POKeMON takes shape
    B.cyl((0, 0, 4.4), 5.6, 5.6, 0.12, 8, GOLD_DK, mi)
    B.cyl((0, 0, 4.52), 4.6, 4.6, 0.1, 8, OBSID_LT, mi)
    # the spire (summon2: on the BACK rim, +Y, so the centre stays clear): a banded obsidian obelisk
    SY = 10.2
    B.cyl((0, SY, 2.0), 2.8, 2.3, 3.4, 4, STONE_DK, mi)
    B.cyl((0, SY, 5.4), 2.1, 1.2, 22.0, 4, OBSID, mi)
    for z in (10.0, 20.5):
        t = (z - 5.4) / 22.0
        r = 2.1 + (1.2 - 2.1) * t + 0.35
        B.cyl((0, SY, z), r, r, 0.8, 4, GOLD, mi)
    # rune channels down the spire's faces (light runs up them at run time)
    for k in range(4):
        a = k / 4 * math.pi * 2 + math.pi / 4
        r = (2.1 + (1.2 - 2.1) * 0.4) * 0.72
        B.box((math.cos(a) * r, SY + math.sin(a) * r, 15.0), (0.5, 0.5, 14.0), CRYSTAL, mi, rot=a)
    # the crystal: a double point at the spire's tip
    B.cyl((0, SY, 27.4), 0.6, 2.2, 3.4, 6, CRYSTAL, mi)
    B.cyl((0, SY, 30.8), 2.2, 0.2, 5.0, 6, CRYSTAL_LT, mi)    # the lectern in front (-Y): a carved post, a slanted desk, an open TOME on it
    B.box((0, -9.6, 5.8), (1.6, 1.6, 4.0), WOOD_DK, mi)
    B.box((0, -9.6, 4.0), (3.2, 2.6, 0.5), STONE_DK, mi)
    B.box((0, -9.7, 8.2), (6.4, 3.2, 0.6), WOOD, mi)
    B.quad([(-2.6, -10.8, 8.65), (-0.1, -10.8, 8.65), (-0.1, -8.6, 8.9), (-2.6, -8.6, 8.9)], PAGE, mi)
    B.quad([(0.1, -10.8, 8.65), (2.6, -10.8, 8.65), (2.6, -8.6, 8.9), (0.1, -8.6, 8.9)], PAGE, mi)
    B.box((-1.3, -9.7, 8.8), (1.8, 1.4, 0.06), INK, mi)
    B.box((1.3, -9.7, 8.8), (1.6, 1.4, 0.06), INK, mi)
    # chips and sand at the foot
    for k in range(3):
        a = rnd.uniform(0, math.pi * 2)
        B.box((math.cos(a) * rnd.uniform(12.5, 14.5), math.sin(a) * rnd.uniform(12.5, 14.5), 0.25), (1.4, 0.9, 0.5), STONE_LT, mi, rot=a)
    B.finish("lib_summon_signal_sm1", ao=0.4)


@model
def lib_summon_altar_sm1():
    """summon2: THE ROADSIDE ALTAR - an old summoning circle left by the road: a cracked round stone floor with a faded rune
    ring, two leaning standing stones at the back holding a cracked lintel, a violet crystal wedged in the lintel (lit at run
    time), a squat lectern stone in front, rubble and drifted sand. Centre open for the summoned POKeMON."""
    rnd = random.Random(SEED_SM + 2)
    B = Builder(); mi = B.mat(material("summon_altar_sm1_vc"))
    SAND = hx("#D9B98A")
    B.cyl((0, 0, 0), 14.5, 14.0, 1.6, 8, STONE_DK, mi, jitter=0.5, rnd=rnd)
    B.cyl((0, 0, 1.6), 12.0, 11.6, 1.2, 8, STONE, mi, jitter=0.4, rnd=rnd)
    for k in range(8):  # the faded rune ring (some segments missing)
        if k in (2, 5): continue
        a = k / 8 * math.pi * 2
        B.box((math.cos(a) * 8.2, math.sin(a) * 8.2, 2.85), (4.0, 0.5, 0.12), GOLD_DK, mi, rot=a + math.pi / 2)
    B.cyl((0, 0, 2.8), 4.6, 4.6, 0.1, 8, OBSID_LT, mi)
    # two standing stones at the back, leaning in, and a lintel across them (cracked: one end lower)
    for s in (-1, 1):
        bar(B, (s * 8.5, 8.5, 1.0), (s * 7.2, 8.8, 24.0), 4.2, STONE_LT if s > 0 else STONE, mi, h=3.2)
    bar(B, (-9.5, 8.8, 23.6), (9.5, 8.8, 25.4), 3.6, STONE, mi, h=3.0)
    # the crystal wedged in the lintel's middle
    B.cyl((0, 8.8, 20.2), 0.5, 1.8, 2.6, 6, CRYSTAL, mi)
    B.cyl((0, 8.8, 22.8), 1.8, 0.2, 3.6, 6, CRYSTAL_LT, mi)
    # the lectern stone in front, a worn book-rest top
    B.box((0, -10.0, 3.6), (3.4, 2.6, 4.4), STONE_DK, mi)
    B.box((0, -10.2, 6.2), (5.0, 3.0, 0.8), STONE_LT, mi, rot=0.05)
    B.box((0, -10.2, 6.7), (3.6, 2.0, 0.12), PAGE, mi)
    # rubble and sand drifts
    for k in range(5):
        a = rnd.uniform(0, math.pi * 2)
        d = rnd.uniform(13.5, 16.5)
        B.box((math.cos(a) * d, math.sin(a) * d, 0.5), (rnd.uniform(1.5, 3.0), rnd.uniform(1.2, 2.2), rnd.uniform(0.8, 1.6)), STONE if k % 2 else STONE_LT, mi, rot=a)
    B.blob((-11, -6, -0.6), (6, 4, 1.4), 1, 1.0, SAND, mi, rnd, amp=0.2)
    B.blob((10, -8, -0.6), (5, 3.5, 1.2), 1, 1.0, SAND, mi, rnd, amp=0.2)
    B.finish("lib_summon_altar_sm1", ao=0.45)

manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_sm1.py", "seed": SEED_SM,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_sm1_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
