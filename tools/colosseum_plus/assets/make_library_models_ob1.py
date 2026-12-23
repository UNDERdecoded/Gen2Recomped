# COLOSSEUM+ asset library (BUILD round 1, 2026-12-22): ORIGINAL pieces for ORRE OUTPOSTS (COLOSSEUM_PLUS.md 43) - the
# gathering nodes, the buildables and the machines, rustic desert-Orre style (weathered timber, adobe, tin, rust-iron),
# built headless from code (no disc data, no reference image; seeded). Run:
#   blender.exe -b --factory-startup --python make_library_models_ob1.py -- <outdir> [name,name,...]
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y (faces the camera at f 0).
# A wall piece runs along X (32 u), centred on its cell edge; floors / roofs are 32 x 32 centred.
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])
MODELS.clear()
SEED_OB = 4242

WOOD, WOOD_DK, WOOD_LT = hx("#8A6A4C"), hx("#5A4230"), hx("#B08A62")
BARK, BARK_DK = hx("#6A5038"), hx("#4A3626")
LEAF, LEAF_DK, LEAF_LT = hx("#6E8A44"), hx("#4E6632"), hx("#94A85A")
ADOBE, ADOBE_DK, ADOBE_LT = hx("#C99A6E"), hx("#9E7250"), hx("#DDB68A")
STONE, STONE_DK, STONE_LT = hx("#9A8B78"), hx("#6E6252"), hx("#B8A994")
IRON, IRON_DK, RUST = hx("#5A5E62"), hx("#3A3C40"), hx("#8C4A2C")
TIN, TIN_DK = hx("#8E928E"), hx("#626660")
ORE, ORE_GLINT = hx("#7A4A3A"), hx("#D08A50")
CLAY, CLAY_DK = hx("#A8604A"), hx("#7A4434")
SAND, SAND_DK = hx("#D9B98A"), hx("#B8946A")
FIBRE, FIBRE_DK = hx("#C2AC72"), hx("#9A8656")
FIRE, FIRE_HOT, SOOT = hx("#F08A30"), hx("#FFD070"), hx("#2A2422")
GLASS, SCREEN = hx("#6A8A96"), hx("#3AA0A8")
CLOTH, CLOTH_DK = hx("#B85A3A"), hx("#8A3E28")
COPPER, SPARK = hx("#B86A3A"), hx("#F4E060")
WATER = hx("#4A7A9A")
BERRY = hx("#B03A4A")


def dquad(B, pts, color, mi):
    B.quad(list(pts), color, mi)
    B.quad(list(reversed(list(pts))), color, mi)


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


def planks(B, x0, x1, y, z0, z1, n, mi, thick=1.2, col=WOOD, alt=WOOD_LT, vertical=False, rnd=None):
    """boards along X (horizontal) or standing (vertical) filling x0..x1 by z0..z1 at depth y"""
    if vertical:
        w = (x1 - x0) / n
        for i in range(n):
            j = rnd.uniform(-0.6, 0.4) if rnd else 0
            B.box((x0 + w * (i + 0.5), y, (z0 + z1) / 2 + j / 2), (w - 0.25, thick, z1 - z0 + j), col if i % 2 else alt, mi)
    else:
        h = (z1 - z0) / n
        for i in range(n):
            j = rnd.uniform(-0.5, 0.5) if rnd else 0
            B.box(((x0 + x1) / 2 + j, y, z0 + h * (i + 0.5)), (x1 - x0, thick, h - 0.3), col if i % 2 else alt, mi)


# ---- gathering nodes --------------------------------------------------------------------------------------------------
@model
def lib_timber_tree_ob1():
    rnd = random.Random(SEED_OB + 1)
    B = Builder(); mi = B.mat(material("timber_tree_ob1_vc"))
    B.cyl((0, 0, 0), 3.4, 2.2, 30, 8, BARK, mi, jitter=0.3, rnd=rnd)
    for k in range(4):  # roots
        a = k * math.pi / 2 + 0.4
        bar(B, (math.cos(a) * 2, math.sin(a) * 2, 2.5), (math.cos(a) * 6, math.sin(a) * 6, -0.3), 1.6, BARK_DK, mi)
    for k, (h, a) in enumerate(((18, 0.3), (23, 2.4), (27, 4.3))):  # boughs
        bar(B, (0, 0, h), (math.cos(a) * 9, math.sin(a) * 9, h + 6), 1.3, BARK, mi)
    for k in range(6):  # crown: lumpy leaf blobs
        a = k / 6 * math.pi * 2
        B.blob((math.cos(a) * 7, math.sin(a) * 7, 29 + rnd.uniform(-2, 3)), (7, 7, 5), 1, 1.0, LEAF if k % 2 else LEAF_DK, mi, rnd, amp=0.3)
    B.blob((0, 0, 34), (8, 8, 6), 1, 1.0, LEAF_LT, mi, rnd, amp=0.3)
    # the surveyor's mark: a white-and-red painted band on the trunk (camera side) - "this one may be felled"
    B.box((0, -2.9, 9), (4.4, 0.6, 1.6), hx("#E8E0D0"), mi)
    B.box((0, -3.0, 7.4), (4.4, 0.6, 1.4), CLOTH, mi)
    B.finish("lib_timber_tree_ob1", ao=0.45)


@model
def lib_tree_stump_ob1():
    rnd = random.Random(SEED_OB + 2)
    B = Builder(); mi = B.mat(material("tree_stump_ob1_vc"))
    B.cyl((0, 0, 0), 3.6, 3.2, 3.6, 8, BARK, mi, jitter=0.3, rnd=rnd)
    B.cyl((0, 0, 3.6), 3.0, 2.8, 0.3, 8, WOOD_LT, mi)
    for k in range(4):
        a = k * math.pi / 2 + 0.4
        bar(B, (math.cos(a) * 2, math.sin(a) * 2, 2), (math.cos(a) * 6, math.sin(a) * 6, -0.3), 1.6, BARK_DK, mi)
    for k in range(5):  # chips
        B.box((rnd.uniform(-7, 7), rnd.uniform(-7, 7), 0.2), (1.4, 0.8, 0.3), WOOD_LT, mi, rot=rnd.uniform(0, 3))
    B.finish("lib_tree_stump_ob1", ao=0.3)


@model
def lib_ore_rock_ob1():
    rnd = random.Random(SEED_OB + 3)
    B = Builder(); mi = B.mat(material("ore_rock_ob1_vc"))
    B.blob((0, 0, 0), (11, 9, 9), 2, 1.0, ORE, mi, rnd, amp=0.25, smooth=False)
    B.blob((7, 4, 0), (6, 5, 5), 1, 1.0, STONE_DK, mi, rnd, amp=0.3, smooth=False)
    for k in range(9):  # glinting ore seams
        a = rnd.uniform(0, math.pi * 2)
        B.box((math.cos(a) * 8.5, math.sin(a) * 7, rnd.uniform(3, 10)), (2.2, 1.0, 0.9), ORE_GLINT, mi, rot=a)
    B.finish("lib_ore_rock_ob1", ao=0.5)


@model
def lib_clay_bank_ob1():
    rnd = random.Random(SEED_OB + 4)
    B = Builder(); mi = B.mat(material("clay_bank_ob1_vc"))
    B.blob((0, 0, -1), (14, 10, 4), 2, 1.0, CLAY, mi, rnd, amp=0.2)
    B.blob((-6, 3, -1), (7, 6, 3), 1, 1.0, CLAY_DK, mi, rnd, amp=0.2)
    for k in range(3):  # a worn dug face and lumps
        B.blob((rnd.uniform(-10, 10), rnd.uniform(-9, -6), -0.5), (2.4, 2, 1.6), 1, 1.0, CLAY_DK, mi, rnd, amp=0.2)
    B.finish("lib_clay_bank_ob1", ao=0.35)


@model
def lib_sand_sift_ob1():
    rnd = random.Random(SEED_OB + 5)
    B = Builder(); mi = B.mat(material("sand_sift_ob1_vc"))
    B.blob((0, 0, -1), (11, 9, 3), 2, 1.0, SAND, mi, rnd, amp=0.15)
    # an abandoned sieve frame leaning on the mound
    for s in (-1, 1):
        bar(B, (s * 5, -6, 0.5), (s * 5, -2, 7), 0.7, WOOD_DK, mi)
    bar(B, (-5, -6, 0.5), (5, -6, 0.5), 0.7, WOOD_DK, mi)
    bar(B, (-5, -2, 7), (5, -2, 7), 0.7, WOOD_DK, mi)
    dquad(B, [(-4.6, -5.8, 0.9), (4.6, -5.8, 0.9), (4.6, -2.2, 6.6), (-4.6, -2.2, 6.6)], IRON_DK, mi)
    B.finish("lib_sand_sift_ob1", ao=0.3)


# ---- base pieces -------------------------------------------------------------------------------------------------------
@model
def lib_claim_post_ob1():
    rnd = random.Random(SEED_OB + 6)
    B = Builder(); mi = B.mat(material("claim_post_ob1_vc"))
    B.blob((0, 0, -0.5), (5, 5, 2.5), 1, 1.0, STONE_DK, mi, rnd, amp=0.3)  # cairn
    B.box((0, 0, 15), (1.6, 1.6, 30), WOOD_DK, mi)
    # a pennant: a cloth triangle (both sides) with a pale sun disc
    dquad(B, [(0.8, 0, 29), (12, 0, 26), (0.8, 0, 22)], CLOTH, mi)
    B.cyl((4.5, -0.15, 26), 1.6, 1.6, 0.2, 8, hx("#E8D8A0"), mi, rot=(math.pi / 2, 0))
    B.cyl((4.5, 0.15, 26), 1.6, 1.6, 0.2, 8, hx("#E8D8A0"), mi, rot=(math.pi / 2, 0))
    for k in range(3):
        B.box((0, -1.0, 8 + k * 0.9), (2.0, 0.3, 0.5), FIBRE_DK, mi)  # rope lashing
    B.finish("lib_claim_post_ob1", ao=0.3)


@model
def lib_workbench_ob1():
    rnd = random.Random(SEED_OB + 7)
    B = Builder(); mi = B.mat(material("workbench_ob1_vc"))
    B.box((0, 0, 11.4), (30, 14, 1.6), WOOD_LT, mi)  # top
    for x in (-13, 13):
        for y in (-5.5, 5.5):
            B.box((x, y, 5.3), (1.8, 1.8, 10.6), WOOD_DK, mi)
    B.box((0, 0, 3), (26, 11, 0.8), WOOD, mi)  # shelf
    B.box((-12, 5, 13), (6, 3, 2), STONE, mi)  # a whetstone
    B.box((6, -2, 12.6), (8, 0.6, 0.6), IRON, mi, rot=0.3)  # saw blade
    B.box((2, -2, 12.6), (3, 1.2, 0.8), WOOD_DK, mi, rot=0.3)
    B.box((-4, 2, 12.6), (1.0, 5, 0.8), WOOD_DK, mi)  # hammer
    B.box((-4, -0.8, 12.9), (2.6, 1.4, 1.4), IRON_DK, mi)
    B.box((10, 5, 4), (5, 3, 1.4), FIBRE_DK, mi)  # rope coil on the shelf
    B.box((0, 7.4, 8), (30, 0.6, 8), WOOD, mi)  # back board with pegs
    for k in range(5):
        B.box((-10 + k * 5, 8, 10), (0.6, 1.4, 0.6), IRON_DK, mi)
    B.finish("lib_workbench_ob1", ao=0.4)


@model
def lib_foundation_ob1():
    rnd = random.Random(SEED_OB + 8)
    B = Builder(); mi = B.mat(material("foundation_ob1_vc"))
    B.box((0, 0, -2), (32, 32, 6), STONE_DK, mi)
    for i in range(4):  # flagstones on top
        for j in range(4):
            c = [STONE, STONE_LT, STONE][((i * 3 + j) + rnd.randint(0, 1)) % 3]
            B.box((-12 + i * 8, -12 + j * 8, 1.15), (7.6, 7.6, 0.3 + rnd.uniform(0, 0.15)), c, mi)
    B.finish("lib_foundation_ob1", ao=0.3)


@model
def lib_floor_plank_ob1():
    rnd = random.Random(SEED_OB + 9)
    B = Builder(); mi = B.mat(material("floor_plank_ob1_vc"))
    for x in (-14, 0, 14):
        B.box((x, 0, -0.8), (2.4, 32, 2.6), WOOD_DK, mi)  # joists
    for i in range(8):
        B.box((0, -14 + i * 4, 0.9), (32, 3.8, 0.8), WOOD if i % 2 else WOOD_LT, mi)
    B.finish("lib_floor_plank_ob1", ao=0.25)


def wall_frame(B, mi):
    for x in (-15, 15):
        B.box((x, 0, 13), (2.2, 3.4, 26), WOOD_DK, mi)  # posts
    B.box((0, 0, 25), (32, 3.4, 2.0), WOOD_DK, mi)  # top plate
    B.box((0, 0, 1), (32, 3.6, 2.0), WOOD_DK, mi)  # sill


@model
def lib_wall_timber_ob1():
    rnd = random.Random(SEED_OB + 10)
    B = Builder(); mi = B.mat(material("wall_timber_ob1_vc"))
    wall_frame(B, mi)
    planks(B, -14, 14, -0.8, 2, 24, 8, mi, rnd=rnd)
    planks(B, -14, 14, 0.8, 2, 24, 8, mi, col=WOOD_LT, alt=WOOD, rnd=rnd)
    bar(B, (-13, -1.6, 3), (13, -1.6, 23), 1.2, WOOD_DK, mi)  # brace
    B.finish("lib_wall_timber_ob1", ao=0.35)


@model
def lib_wall_adobe_ob1():
    rnd = random.Random(SEED_OB + 11)
    B = Builder(); mi = B.mat(material("wall_adobe_ob1_vc"))
    B.box((0, 0, 12.5), (32, 5, 25), ADOBE, mi)
    for k in range(10):  # exposed bricks where the render fell off
        B.box((rnd.uniform(-13, 13), -2.6, rnd.uniform(3, 22)), (3.4, 0.5, 1.6), ADOBE_DK, mi)
    B.box((0, 0, 25.5), (33, 6, 1.4), ADOBE_LT, mi)  # cap
    for x in (-10, 0, 10):  # vigas (roof beam ends)
        B.cyl((x, -3, 23), 0.9, 0.9, 4, 6, WOOD_DK, mi, rot=(math.pi / 2, 0))
    B.finish("lib_wall_adobe_ob1", ao=0.35)


@model
def lib_wall_window_ob1():
    rnd = random.Random(SEED_OB + 12)
    B = Builder(); mi = B.mat(material("wall_window_ob1_vc"))
    wall_frame(B, mi)
    planks(B, -14, 14, -0.8, 2, 9, 3, mi, rnd=rnd)
    planks(B, -14, 14, -0.8, 19, 24, 2, mi, rnd=rnd)
    planks(B, -14, -7, -0.8, 9, 19, 3, mi, vertical=True, rnd=rnd)
    planks(B, 7, 14, -0.8, 9, 19, 3, mi, vertical=True, rnd=rnd)
    B.box((0, 0, 14), (14, 0.4, 10), GLASS, mi)  # pane
    B.box((0, -0.6, 14), (14.4, 0.8, 0.8), WOOD_DK, mi)  # glazing bars
    B.box((0, -0.6, 14), (0.8, 0.8, 10.4), WOOD_DK, mi)
    B.box((0, -2.2, 8.6), (16, 3, 0.8), WOOD_LT, mi)  # sill
    for s in (-1, 1):
        B.box((s * 10.4, -1.6, 14), (5, 0.6, 10), hx("#4E7A6A"), mi)  # shutters
    B.finish("lib_wall_window_ob1", ao=0.35)


@model
def lib_wall_door_ob1():
    rnd = random.Random(SEED_OB + 13)
    B = Builder(); mi = B.mat(material("wall_door_ob1_vc"))
    wall_frame(B, mi)
    planks(B, -14, -7, -0.8, 2, 24, 3, mi, vertical=True, rnd=rnd)
    planks(B, 7, 14, -0.8, 2, 24, 3, mi, vertical=True, rnd=rnd)
    planks(B, -7, 7, -0.8, 21, 24, 1, mi, rnd=rnd)
    B.box((0, 0, 20.6), (15, 3.6, 1.2), WOOD_DK, mi)  # lintel
    for s in (-1, 1):
        B.box((s * 7.2, 0, 11), (1.2, 3.6, 20), WOOD_DK, mi)  # jambs
    # the door stands OPEN inward (swung 80 deg on its left hinge): Wes walks through
    B.box((-6.6, 5.8, 10.5), (1.0, 12.4, 19), WOOD, mi)
    B.box((-5.8, 5.8, 15), (0.4, 11, 1.0), IRON_DK, mi)
    B.box((-5.8, 5.8, 6), (0.4, 11, 1.0), IRON_DK, mi)
    B.finish("lib_wall_door_ob1", ao=0.35)


@model
def lib_roof_tin_ob1():
    rnd = random.Random(SEED_OB + 14)
    B = Builder(); mi = B.mat(material("roof_tin_ob1_vc"))
    # a lean-to of corrugated tin on two rafters: high at the back (+Y), low at the front, overhanging 2 u
    for x in (-14, 0, 14):
        bar(B, (x, -18, 0), (x, 18, 6), 1.6, WOOD_DK, mi)
    for i in range(9):
        x0 = -18 + i * 4
        c = TIN if i % 2 else TIN_DK
        dquad(B, [(x0, -18, 0.9), (x0 + 4, -18, 0.9), (x0 + 4, 18, 6.9), (x0, 18, 6.9)], c, mi)
    for k in range(3):  # rust patches
        x = rnd.uniform(-14, 14); y = rnd.uniform(-14, 14)
        B.box((x, y, 1 + (y + 18) / 36 * 6 + 0.15), (3, 3, 0.1), RUST, mi, rot=0.17)
    B.finish("lib_roof_tin_ob1", ao=0.25)


@model
def lib_fence_ob1():
    rnd = random.Random(SEED_OB + 15)
    B = Builder(); mi = B.mat(material("fence_ob1_vc"))
    for x in (-15, 0, 15):
        B.box((x, 0, 5.5), (1.6, 1.6, 11 + rnd.uniform(-0.6, 0.6)), WOOD_DK, mi)
    for z in (4, 8.5):
        B.box((0, -1.1, z), (32, 0.9, 1.5), WOOD, mi, rot=rnd.uniform(-0.01, 0.01))
    B.finish("lib_fence_ob1", ao=0.3)


@model
def lib_lamp_post_ob1():
    rnd = random.Random(SEED_OB + 16)
    B = Builder(); mi = B.mat(material("lamp_post_ob1_vc"))
    B.blob((0, 0, -0.5), (3.5, 3.5, 1.5), 1, 1.0, STONE_DK, mi, rnd, amp=0.2)
    B.box((0, 0, 12), (1.4, 1.4, 24), WOOD_DK, mi)
    B.box((3, 0, 23.4), (7, 1, 1), WOOD_DK, mi)  # arm
    bar(B, (0.4, 0, 19), (4, 0, 23), 0.6, WOOD_DK, mi)
    # the lantern hangs from the arm: iron frame, glass sides, a lamp inside (lit at run time by the power state)
    B.box((6, 0, 21.4), (0.3, 0.3, 2.2), IRON_DK, mi)
    B.box((6, 0, 17.6), (3.6, 3.6, 4.2), GLASS, mi)
    for sx in (-1, 1):
        for sy in (-1, 1):
            B.box((6 + sx * 1.8, sy * 1.8, 17.6), (0.4, 0.4, 4.4), IRON_DK, mi)
    B.box((6, 0, 20.1), (4.2, 4.2, 0.6), IRON_DK, mi)
    B.box((6, 0, 15.3), (4.0, 4.0, 0.5), IRON_DK, mi)
    B.box((6, 0, 17.2), (1.2, 1.2, 1.6), hx("#E8D8A8"), mi)  # the bulb (cold)
    # the cable down the post to the ground (it needs power)
    B.box((0.9, -0.2, 9), (0.4, 0.4, 18), SOOT, mi)
    B.finish("lib_lamp_post_ob1", ao=0.3)


@model
def lib_chest_ob1():
    rnd = random.Random(SEED_OB + 17)
    B = Builder(); mi = B.mat(material("chest_ob1_vc"))
    B.box((0, 0, 3.4), (14, 9, 6.8), WOOD, mi)
    B.cyl((0, 0, 6.8), 4.5, 4.5, 14, 8, WOOD_LT, mi, rot=(0, math.pi / 2))  # domed lid
    B.box((0, 0, 6.8), (14.2, 9.2, 0.8), IRON_DK, mi)
    for x in (-5, 5):
        B.box((x, 0, 6), (1.2, 9.4, 12), IRON_DK, mi)  # straps (clipped by the dome visually)
    B.box((0, -4.8, 6.2), (2, 0.6, 2.4), hx("#C9A24A"), mi)  # hasp
    B.finish("lib_chest_ob1", ao=0.35)


@model
def lib_cot_ob1():
    rnd = random.Random(SEED_OB + 18)
    B = Builder(); mi = B.mat(material("cot_ob1_vc"))
    for x in (-5, 5):
        B.box((x, 0, 4.4), (1.2, 24, 1.2), WOOD_DK, mi)
    for y in (-11, 11):
        bar(B, (-5, y - 1, 0), (5, y + 1, 4.4), 0.9, WOOD_DK, mi)
        bar(B, (5, y - 1, 0), (-5, y + 1, 4.4), 0.9, WOOD_DK, mi)
    B.box((0, 0, 5.2), (10.4, 23, 0.6), hx("#B8A880"), mi)  # canvas
    B.box((0, 1, 6.2), (9.6, 14, 1.4), CLOTH, mi)  # blanket
    B.box((0, -9, 6.3), (7, 3.6, 1.8), hx("#E0D8C0"), mi)  # pillow
    B.finish("lib_cot_ob1", ao=0.3)


@model
def lib_nest_ob1():
    rnd = random.Random(SEED_OB + 19)
    B = Builder(); mi = B.mat(material("nest_ob1_vc"))
    n = 14
    for i in range(n):  # a woven ring of fibre bundles
        a = i / n * math.pi * 2
        B.cyl((math.cos(a) * 6.5, math.sin(a) * 6.5, 0), 1.9, 1.6, 4.2 + rnd.uniform(-0.4, 0.4), 6, FIBRE if i % 2 else FIBRE_DK, mi)
    B.cyl((0, 0, 0), 6.4, 6.4, 1.6, 12, hx("#C8B890"), mi)  # straw bed
    B.box((1, 1, 1.9), (6, 5, 0.6), CLOTH_DK, mi, rot=0.4)  # a blanket
    B.finish("lib_nest_ob1", ao=0.35)


@model
def lib_signboard_ob1():
    rnd = random.Random(SEED_OB + 20)
    B = Builder(); mi = B.mat(material("signboard_ob1_vc"))
    for x in (-5, 5):
        B.box((x, 0, 8), (1.2, 1.2, 16), WOOD_DK, mi)
    B.box((0, -0.8, 11.5), (12, 0.8, 6), WOOD_LT, mi)
    for k in range(3):  # painted letters (bars)
        B.box((-3.5 + k * 3.5, -1.3, 11.5 + (k % 2) * 0.6), (2.4, 0.2, 2.6), hx("#3A5A6A"), mi)
    B.box((0, -1.4, 15.3), (3, 0.4, 0.8), IRON_DK, mi)  # the little sign light on top (powered)
    B.finish("lib_signboard_ob1", ao=0.3)


@model
def lib_berry_plot_ob1():
    rnd = random.Random(SEED_OB + 21)
    B = Builder(); mi = B.mat(material("berry_plot_ob1_vc"))
    B.box((0, 0, 1.2), (24, 16, 2.4), WOOD_DK, mi)  # frame
    B.box((0, 0, 2.3), (22, 14, 0.6), CLAY_DK, mi)  # soil
    for i in range(3):
        for j in range(2):
            x, y = -7 + i * 7, -3.5 + j * 7
            B.blob((x, y, 2.4), (2.8, 2.8, 2.4), 1, 1.0, LEAF if (i + j) % 2 else LEAF_DK, mi, rnd, amp=0.3)
            for k in range(3):
                a = rnd.uniform(0, 6.28)
                B.blob((x + math.cos(a) * 2, y + math.sin(a) * 2, 4.2), (0.7, 0.7, 0.7), 0, 1.0, BERRY, mi, rnd, amp=0.0)
    B.finish("lib_berry_plot_ob1", ao=0.35)


@model
def lib_pc_terminal_ob1():
    rnd = random.Random(SEED_OB + 22)
    B = Builder(); mi = B.mat(material("pc_terminal_ob1_vc"))
    B.box((0, 0, 5), (12, 10, 10), IRON, mi)  # cabinet
    B.box((0, -0.6, 13), (11, 8, 7), IRON_DK, mi)  # monitor hood
    B.box((0, -4.7, 13.2), (8.6, 0.4, 5.2), hx("#1E2A2E"), mi)  # screen (dark: lit at run time)
    B.box((0, -5.6, 9.4), (10, 3, 0.8), IRON_DK, mi, rot=0.0)  # keyboard shelf
    for k in range(4):
        B.box((-3.6 + k * 2.4, -5.6, 9.9), (1.8, 2.2, 0.3), STONE_LT, mi)
    B.box((0, 0, 17.2), (4, 4, 1), RUST, mi)
    B.cyl((4.5, 3, 17), 0.3, 0.3, 7, 4, IRON_DK, mi)  # antenna
    B.box((5.8, 0, 2), (0.6, 0.6, 4), SOOT, mi)  # cable
    B.finish("lib_pc_terminal_ob1", ao=0.35)


@model
def lib_furnace_ob1():
    rnd = random.Random(SEED_OB + 23)
    B = Builder(); mi = B.mat(material("furnace_ob1_vc"))
    # a stone bloomery: a squat tapered stack of fieldstone, a firebox arch on the front (-Y), a chimney, bellows, an anvil
    B.cyl((0, 2, 0), 10, 7, 22, 10, STONE, mi, jitter=0.4, rnd=rnd)
    for k in range(14):  # proud stones
        a = rnd.uniform(0, 6.28); z = rnd.uniform(2, 20); r = 10 - z * 0.13
        B.blob((math.cos(a) * r, 2 + math.sin(a) * r, z - 1), (2.2, 1.8, 1.4), 0, 1.0, STONE_DK if k % 2 else STONE_LT, mi, rnd, amp=0.1, flat_bottom=False)
    B.cyl((0, 2, 22), 4, 3.4, 12, 8, STONE_DK, mi)  # chimney
    B.cyl((0, 2, 33.8), 3.6, 3.6, 0.6, 8, SOOT, mi)
    B.box((0, -7.2, 5), (7.6, 3, 8), SOOT, mi)  # the firebox mouth
    B.box((0, -8.4, 3.2), (5.6, 0.6, 3.2), FIRE, mi)  # embers (cold-ish: the fire effect is drawn at run time)
    B.box((0, -8.5, 4.4), (3.4, 0.6, 1.4), FIRE_HOT, mi)
    for k in range(5):  # arch stones
        a = math.pi * k / 4
        B.box((math.cos(a) * 4.6, -8.0, 9 + math.sin(a) * 1.6), (2.2, 2.2, 1.8), STONE_LT, mi)
    # bellows on the right, an anvil on a stump on the left
    B.box((12, -3, 4), (5, 3, 2.4), CLOTH_DK, mi, rot=0.3)
    bar(B, (10.5, -2.4, 4), (8, 0, 6), 0.8, IRON_DK, mi)
    B.cyl((-13, -4, 0), 2.6, 2.6, 5, 8, BARK, mi)
    B.box((-13, -4, 6), (5, 2.4, 2), IRON_DK, mi)
    B.box((-10.6, -4, 6.4), (2, 1.4, 1), IRON_DK, mi)
    B.finish("lib_furnace_ob1", ao=0.45)


@model
def lib_kiln_ob1():
    rnd = random.Random(SEED_OB + 24)
    B = Builder(); mi = B.mat(material("kiln_ob1_vc"))
    B.blob((0, 0, 0), (11, 11, 16), 2, 1.0, ADOBE, mi, rnd, amp=0.08)  # beehive dome
    B.box((0, -9.5, 4.5), (6, 4, 7), SOOT, mi)
    B.box((0, -11.2, 2.6), (4.4, 0.6, 2.4), FIRE, mi)
    B.cyl((0, 0, 21), 2.2, 1.8, 4, 8, ADOBE_DK, mi)
    for k in range(4):  # stacked bricks waiting by the door
        B.box((8 + (k % 2) * 3.4, -8, 0.9 + (k // 2) * 1.8), (3.2, 1.8, 1.6), CLAY, mi)
    B.finish("lib_kiln_ob1", ao=0.4)


@model
def lib_sawmill_ob1():
    rnd = random.Random(SEED_OB + 25)
    B = Builder(); mi = B.mat(material("sawmill_ob1_vc"))
    B.box((0, 0, 8.2), (34, 10, 1.4), WOOD_LT, mi)  # bed
    for x in (-15, -5, 5, 15):
        for y in (-4, 4):
            B.box((x, y, 3.8), (1.6, 1.6, 7.6), WOOD_DK, mi)
    B.cyl((0, 0, 9), 6.0, 6.0, 0.5, 16, IRON, mi, rot=(math.pi / 2, 0))  # the round blade, standing in the slot
    for k in range(8):  # teeth
        a = k / 8 * math.pi * 2
        B.box((math.cos(a) * 6.4, 0, 9 + math.sin(a) * 6.4), (1, 0.5, 1), IRON_DK, mi, rot=0)
    B.cyl((-10, 0, 9), 2.6, 2.6, 12, 8, BARK, mi, rot=(0, math.pi / 2))  # a log on the bed
    B.box((12, 0, 9.4), (8, 8, 0.8), WOOD, mi)  # sawn boards
    B.box((12, 0, 10.2), (8, 8, 0.8), WOOD_LT, mi)
    B.box((0, 6.4, 6), (8, 3, 6), IRON_DK, mi)  # the drive box and belt
    bar(B, (0, 6.2, 9), (0, 1, 9), 0.6, SOOT, mi)
    B.blob((0, -6, -0.2), (6, 4, 0.6), 1, 1.0, WOOD_LT, mi, rnd, amp=0.2)  # sawdust
    B.finish("lib_sawmill_ob1", ao=0.4)


@model
def lib_crusher_ob1():
    rnd = random.Random(SEED_OB + 26)
    B = Builder(); mi = B.mat(material("crusher_ob1_vc"))
    # a timber stamp mill (right) driven through an axle by a WATERWHEEL in a trough (left, -X): a Water POKeMON fills the
    # trough and turns the wheel (the spray is drawn at run time)
    B.box((-24, 0, 2), (14, 18, 4), WOOD_DK, mi)  # trough
    B.box((-24, 0, 3.6), (12, 16, 1), WATER, mi)
    B.cyl((-24, 0, 14), 11, 11, 4, 12, WOOD, mi, rot=(math.pi / 2, 0), cap=False)  # wheel rim
    for k in range(12):  # paddles
        a = k / 12 * math.pi * 2
        B.box((-24 + math.cos(a) * 10, 0, 14 + math.sin(a) * 10), (4, 5, 1), WOOD_LT, mi, rot=0)
    for k in range(4):  # spokes
        a = k / 4 * math.pi
        bar(B, (-24 - math.cos(a) * 10, 0, 14 - math.sin(a) * 10), (-24 + math.cos(a) * 10, 0, 14 + math.sin(a) * 10), 0.9, WOOD_DK, mi)
    bar(B, (-24, 0, 14), (4, 0, 14), 1.6, IRON_DK, mi)  # axle
    for x in (-15, -4, 4, 15):  # stamp frame
        B.box((x, 6, 13), (2, 2, 26), WOOD_DK, mi)
        B.box((x, -6, 13), (2, 2, 26), WOOD_DK, mi)
    B.box((5.5, 0, 26), (24, 14, 2), WOOD_DK, mi)
    for x in (-1, 5, 11):  # three stamps
        B.box((x, 0, 14), (2.4, 2.4, 18), WOOD_LT, mi)
        B.box((x, 0, 5), (3.6, 3.6, 3), IRON, mi)
    B.box((5, 0, 1.5), (20, 10, 3), STONE_DK, mi)  # mortar box
    B.blob((18, -8, -0.3), (5, 4, 2), 1, 1.0, STONE_LT, mi, rnd, amp=0.3)  # gravel heap
    B.finish("lib_crusher_ob1", ao=0.45)


@model
def lib_dynamo_ob1():
    rnd = random.Random(SEED_OB + 27)
    B = Builder(); mi = B.mat(material("dynamo_ob1_vc"))
    # the SPARK DYNAMO: two copper-wound coils on an iron bed, a crank wheel, a pair of spark rods an Electric POKeMON
    # charges (left, -X: its spot), a gauge, and a cable reel feeding the base
    B.box((0, 0, 1.5), (22, 16, 3), STONE_DK, mi)
    B.box((2, 0, 4), (16, 12, 2), IRON_DK, mi)
    for x in (-2, 6):
        B.cyl((x, 0, 6), 4.2, 4.2, 7, 12, COPPER, mi, rot=(0, math.pi / 2))
        for k in range(4):
            B.cyl((x - 3 + k * 2, 0, 6), 4.5, 4.5, 0.5, 12, hx("#8A4A28"), mi, rot=(0, math.pi / 2))
    bar(B, (-6, 0, 10), (12, 0, 10), 1.0, IRON, mi)  # shaft
    B.cyl((11, 0, 10), 5, 5, 1.2, 12, IRON_DK, mi, rot=(0, math.pi / 2), cap=True)  # flywheel
    for s in (-1, 1):  # the spark rods (the POKeMON's side)
        B.box((-9, s * 4, 9), (1.0, 1.0, 14), IRON_DK, mi)
        B.cyl((-9, s * 4, 16), 1.6, 1.6, 1.6, 8, SPARK, mi)
    B.box((6, -7, 12), (5, 1, 5), STONE_LT, mi)  # gauge
    B.box((6, -7.6, 12), (0.4, 0.2, 2.4), CLOTH, mi, rot=0.6)
    B.cyl((2, 7, 3), 3, 3, 4, 10, WOOD, mi, rot=(math.pi / 2, 0))  # cable reel
    B.box((2, 9.6, 3), (1, 2, 1), SOOT, mi)
    B.finish("lib_dynamo_ob1", ao=0.4)


@model
def lib_radio_ob1():
    rnd = random.Random(SEED_OB + 28)
    B = Builder(); mi = B.mat(material("radio_ob1_vc"))
    B.box((0, 0, 1.5), (10, 8, 3), WOOD_DK, mi)  # crate it sits on
    B.box((0, 0, 6.5), (8, 5, 7), WOOD, mi)
    B.box((0, -2.6, 7.4), (6, 0.3, 3.4), FIBRE_DK, mi)  # speaker cloth
    B.box((-2, -2.7, 4.2), (1.4, 0.4, 1.4), IRON_DK, mi)
    B.box((2, -2.7, 4.2), (1.4, 0.4, 1.4), IRON_DK, mi)
    B.box((0, -2.75, 10.2), (5, 0.3, 0.8), hx("#2A3A2A"), mi)  # dial (lit at run time)
    bar(B, (3, 1, 10), (5, 2, 17), 0.3, IRON, mi)  # aerial
    B.finish("lib_radio_ob1", ao=0.3)


@model
def lib_cooler_ob1():
    rnd = random.Random(SEED_OB + 29)
    B = Builder(); mi = B.mat(material("cooler_ob1_vc"))
    B.box((0, 0, 10), (14, 12, 20), hx("#C8C8B8"), mi)  # an enamelled ice box
    B.box((0, -6.1, 13.5), (12.6, 0.4, 11), hx("#B8B8A8"), mi)  # upper door
    B.box((0, -6.1, 4), (12.6, 0.4, 6), hx("#B8B8A8"), mi)
    B.box((5, -6.6, 13.5), (0.8, 0.8, 5), IRON, mi)  # handles
    B.box((5, -6.6, 4.5), (0.8, 0.8, 3), IRON, mi)
    B.box((0, 0, 20.6), (12, 10, 1.2), IRON_DK, mi)  # the cooling coil on top
    for k in range(4):
        B.box((-4.5 + k * 3, 0, 21.6), (0.8, 9, 0.8), COPPER, mi)
    B.box((-6, -6.4, 18.5), (1.2, 0.3, 1.2), hx("#3A5A3A"), mi)  # the power lamp (lit at run time)
    for k in range(5):  # rust at the feet
        B.box((rnd.uniform(-6, 6), -6.3, 0.6), (1.6, 0.2, 1.0), RUST, mi)
    B.finish("lib_cooler_ob1", ao=0.35)


manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_ob1.py", "seed": SEED_OB,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_ob1_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
