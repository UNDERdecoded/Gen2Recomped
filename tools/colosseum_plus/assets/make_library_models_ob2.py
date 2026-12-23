# COLOSSEUM+ asset library (BUILD round 2, 2026-12-22): ORRE OUTPOSTS' pieces REBUILT with real shape detail (bevels, trims,
# planks, bricks, bolts, rivets, vents) and small painted TEXTURES (wood grain, coursed stone, brick, rusted iron, corrugated
# tin, adobe) whose names carry the GFX-PBR material kind (outpost/Outpost tags each part: wood / stone / metal / glass), +
# the round-2 TOOLS (axe / pickaxe / shovel / sickle x stone, iron, steel, diamond, emerald, starmetal: one head shape per
# kind, the head's material and colour per tier) and the DIAMOND / EMERALD / STAR VEINS. Built headless from code (no disc
# data, no reference image; seeded). Run:
#   blender.exe -b --factory-startup --python make_library_models_ob2.py -- <outdir> [name,name,...]
# The pieces keep round 1's names (lib_*_ob1, catalog theme outbuild1); tools and veins are lib_*_ob2 (theme outbuild2).
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y. Tools: the grip at the origin, the
# handle up +Z (exported +Y), the head at the top facing +X.
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])
MODELS.clear()
SEED2 = 8282

WOOD, WOOD_DK, WOOD_LT = hx("#9A7650"), hx("#5E4430"), hx("#C09A6C")
STONE, STONE_DK, STONE_LT = hx("#A69682"), hx("#6E6252"), hx("#C8B9A2")
ADOBE, ADOBE_DK = hx("#D2A274"), hx("#A07450")
IRON, IRON_DK, RUST = hx("#6A6E74"), hx("#3A3C42"), hx("#9A5230")
TIN = hx("#A2A6A2")
COPPER = hx("#C0783E")
SOOT = hx("#2A2422")
GLASS = hx("#7AA0AE")
CLOTH, CLOTH_DK = hx("#B85A3A"), hx("#7A3424")
FIBRE, FIBRE_DK = hx("#C8B27A"), hx("#9A8656")
LEAF, LEAF_DK, LEAF_LT = hx("#6E8A44"), hx("#4E6632"), hx("#94A85A")
BARK, BARK_DK = hx("#6A5038"), hx("#4A3626")
FIRE, FIRE_HOT = hx("#F08A30"), hx("#FFD070")
SCREEN, SCREEN_DK = hx("#2E5A60"), hx("#16282C")
BERRY = hx("#B03A4A")
WHITE = hx("#E8E4DA")

# ---- painted textures (64 x 64; names carry the material kind) ----------------------------------------------------------
def tex_wood(name, seed):
    rnd = random.Random(seed); w = h = 64
    img = bpy.data.images.new(name, w, h, alpha=False); px = [0.0] * (w * h * 4)
    for y in range(h):
        for x in range(w):
            ring = 0.5 + 0.5 * math.sin((x * 0.55 + noise.noise(Vector((x * 0.05, y * 0.2, seed))) * 6.0))
            k = 0.78 + 0.22 * ring
            if x % 16 == 0: k *= 0.7  # board seams
            if (y % 32 == 7 and x % 16 in (3, 12)): k *= 0.45  # nail holes
            k *= 0.95 + 0.08 * rnd.random()
            i = (y * w + x) * 4
            px[i], px[i + 1], px[i + 2], px[i + 3] = 0.62 * k, 0.46 * k, 0.30 * k, 1.0
    img.pixels = px; img.pack(); return img

def tex_brick(name, seed, base=(0.66, 0.38, 0.28)):
    rnd = random.Random(seed); w = h = 64
    img = bpy.data.images.new(name, w, h, alpha=False); px = [0.0] * (w * h * 4)
    for y in range(h):
        row = y // 8
        for x in range(w):
            xx = (x + (8 if row % 2 else 0)) % 16
            mortar = (y % 8 == 0) or (xx == 0)
            n = 0.85 + 0.15 * noise.noise(Vector((x * 0.3, y * 0.3, seed)))
            c = (0.78, 0.74, 0.66) if mortar else tuple(v * n * (0.92 + 0.1 * ((row * 7 + (x + (8 if row % 2 else 0)) // 16 * 3) % 5) / 5) for v in base)
            i = (y * w + x) * 4
            px[i], px[i + 1], px[i + 2], px[i + 3] = c[0], c[1], c[2], 1.0
    img.pixels = px; img.pack(); return img

def tex_stone(name, seed):
    rnd = random.Random(seed); w = h = 64
    img = bpy.data.images.new(name, w, h, alpha=False); px = [0.0] * (w * h * 4)
    for y in range(h):
        row = y // 16
        for x in range(w):
            xx = (x + (row * 11)) % 21
            joint = (y % 16 in (0, 1)) or xx in (0, 1)
            n = 0.82 + 0.18 * noise.noise(Vector((x * 0.18, y * 0.18, seed))) + 0.05 * rnd.random()
            c = (0.36, 0.33, 0.30) if joint else (0.66 * n, 0.61 * n, 0.53 * n)
            i = (y * w + x) * 4
            px[i], px[i + 1], px[i + 2], px[i + 3] = c[0], c[1], c[2], 1.0
    img.pixels = px; img.pack(); return img

def tex_tin(name, seed):
    w = h = 64
    img = bpy.data.images.new(name, w, h, alpha=False); px = [0.0] * (w * h * 4)
    for y in range(h):
        for x in range(w):
            k = 0.72 + 0.22 * math.cos(x / 64 * math.pi * 16)
            r = max(0.0, noise.noise(Vector((x * 0.07, y * 0.07, seed))))
            c = (0.62 * k * (1 - r) + 0.56 * r, 0.64 * k * (1 - r) + 0.32 * r, 0.62 * k * (1 - r) + 0.18 * r)
            i = (y * w + x) * 4
            px[i], px[i + 1], px[i + 2], px[i + 3] = c[0], c[1], c[2], 1.0
    img.pixels = px; img.pack(); return img

TEX = {}
def mat_of(kind):
    """one material per kind, its texture shared by name across models (ob2_<kind>)"""
    if kind in TEX: return TEX[kind]
    if kind == "wood": img = tex_wood("ob2_wood", SEED2 + 1)
    elif kind == "brick": img = tex_brick("ob2_stone_brick", SEED2 + 2)
    elif kind == "adobe": img = tex_brick("ob2_stone_adobe", SEED2 + 3, (0.80, 0.62, 0.45))
    elif kind == "stone": img = tex_stone("ob2_stone", SEED2 + 4)
    elif kind == "metal": img = tex_rust("ob2_metal", IRON, RUST, seed=SEED2 + 5)
    elif kind == "tin": img = tex_tin("ob2_metal_tin", SEED2 + 6)
    else: img = None
    m = material("ob2_mat_" + kind, img)
    TEX[kind] = m
    return m

def dquad(B, pts, color, mi):
    B.quad(list(pts), color, mi); B.quad(list(reversed(list(pts))), color, mi)

def bar(B, a, b, w, color, mi, h=None):
    a, b = Vector(a), Vector(b); d = b - a; L = d.length
    if L < 1e-4: return
    faces = B.box((0, 0, 0), (w, h or w, L), color, mi)
    q = Vector((0, 0, 1)).rotation_difference(d.normalized()); mid = (a + b) / 2
    for v in {v for f in faces for v in f.verts}: v.co = q @ v.co + mid

def bolts(B, pts, mi, r=0.45, col=IRON_DK):
    for p in pts: B.box(p, (r * 1.6, r * 1.2, r * 1.6), col, mi)

def planks_x(B, x0, x1, y, z0, z1, n, mi, t=1.2, rnd=None, col=(1, 1, 1, 1)):
    hh = (z1 - z0) / n
    for i in range(n):
        j = rnd.uniform(-0.25, 0.25) if rnd else 0
        B.box(((x0 + x1) / 2 + j, y, z0 + hh * (i + 0.5)), (x1 - x0, t, hh - 0.25), col, mi, bevel=0.15)

def planks_v(B, x0, x1, y, z0, z1, n, mi, t=1.2, rnd=None, col=(1, 1, 1, 1)):
    ww = (x1 - x0) / n
    for i in range(n):
        j = rnd.uniform(-0.4, 0.3) if rnd else 0
        B.box((x0 + ww * (i + 0.5), y, (z0 + z1) / 2 + j / 2), (ww - 0.25, t, z1 - z0 + j), col, mi, bevel=0.15)

# the < 64 KB budget: bevels only where asked big (>= 0.5); small bevels are dropped (each bevel triples a box's faces)
_box0 = Builder.box
def _box(self, c, s, color, mi=0, bevel=0.0, rot=0.0, uvmode="side", uvs=1.0):
    return _box0(self, c, s, color, mi, bevel=(bevel if bevel >= 0.5 and max(s) >= 8 else 0.0), rot=rot, uvmode=uvmode, uvs=uvs)
Builder.box = _box

W1 = (1, 1, 1, 1)
W9 = (0.9, 0.9, 0.9, 1)

# ---- pieces ----------------------------------------------------------------------------------------------------------------
@model
def lib_workbench_ob1():
    rnd = random.Random(SEED2 + 10); B = Builder(); mw, mm = B.mat(mat_of("wood")), B.mat(mat_of("metal"))
    for i in range(5): B.box((0, -5.6 + i * 2.8, 11.4), (30, 2.7, 1.6), W1 if i % 2 else W9, mw, bevel=0.2)
    for x in (-13, 13):
        for y in (-5.5, 5.5): B.box((x, y, 5.3), (2.0, 2.0, 10.6), W9, mw, bevel=0.3)
        B.box((x, 0, 2.2), (1.4, 11, 1.4), W9, mw)
    planks_x(B, -12, 12, 0, 2.6, 3.4, 1, mw, t=10)
    B.box((-11, -6, 12.8), (5, 2.5, 2.2), W1, mm, bevel=0.3)                   # vice
    B.cyl((-11, -8, 12.8), 0.35, 0.35, 4, 6, IRON_DK, mm, rot=(0, math.pi / 2))
    B.box((6, -2, 12.6), (8, 0.5, 2.2), W1, mm, rot=0.3)                       # saw
    B.box((1.2, -0.3, 12.6), (3, 1.2, 1.2), WOOD_DK, mw, rot=0.3)
    B.box((-3, 2.5, 12.6), (1.0, 5, 0.9), WOOD_DK, mw)                         # hammer
    B.box((-3, 0.2, 13.0), (2.8, 1.4, 1.4), W1, mm, bevel=0.2)
    B.box((0, 7.2, 8.6), (30, 0.8, 8.4), W9, mw)                               # back board + pegs + tools
    for k in range(5): B.box((-10 + k * 5, 7.9, 11), (0.6, 1.4, 0.6), IRON_DK, mm)
    bar(B, (-10, 6.9, 11), (-10, 6.9, 6.5), 0.6, WOOD_DK, mw); B.box((-10, 6.6, 6.2), (2.4, 0.4, 1.4), W1, mm)
    bolts(B, [(x, -7.6, 11.4) for x in (-13, -7, 7, 13)], mm)
    B.finish("lib_workbench_ob1", ao=0.4)

@model
def lib_furnace_ob1():
    rnd = random.Random(SEED2 + 11); B = Builder(); ms = B.mat(mat_of("stone")); mm = ms  # (one map: the iron parts wear the stone grain darkened)
    # coursed fieldstone stack (rings of blocks that taper), an arched firebox, an iron door on hinges, chimney with a cap
    for c in range(4):
        z = 1.8 + c * 5.0; r = 10.2 - c * 0.7; n = 6
        for k in range(n):
            a = (k + (0.5 if c % 2 else 0)) / n * math.pi * 2
            if c < 3 and abs(math.atan2(math.sin(a), math.cos(a)) + math.pi / 2) < 0.55: continue  # the mouth
            B.box((math.cos(a) * r, 2 + math.sin(a) * r, z), (9.8, 3.0, 4.7), W1 if (k + c) % 3 else W9, ms, rot=a + math.pi / 2)
    B.box((0, 2, 11), (14, 14, 22), STONE_DK, ms)
    for k in range(5):  # the arch
        a = math.pi * k / 4
        B.box((math.cos(a) * 4.6, -8.2, 8.3 + math.sin(a) * 2.2), (2.2, 2.6, 2.0), W1, ms, rot=0.0, bevel=0.3)
    B.box((0, -7.6, 4.2), (7.2, 2.4, 7.8), SOOT, ms)
    B.box((0, -8.9, 2.4), (5.4, 0.6, 2.6), FIRE, ms); B.box((0, -9.0, 3.4), (3.2, 0.6, 1.2), FIRE_HOT, ms)
    B.box((5.4, -9.6, 4.6), (4.4, 0.6, 6.4), W1, mm, rot=0.6, bevel=0.2)     # the open door
    bolts(B, [(4.4, -10.0, 2.6), (4.4, -10.0, 6.6)], mm)
    B.box((3.0, -9.0, 3.0), (0.8, 0.8, 1.2), IRON_DK, mm); B.box((3.0, -9.0, 6.2), (0.8, 0.8, 1.2), IRON_DK, mm)
    B.box((0, 2, 22.2), (8.8, 8.8, 1.2), W1, mm, bevel=0.3)                    # iron collar
    B.cyl((0, 2, 22.8), 3.4, 3.0, 11, 8, IRON, mm, cap=False)                    # chimney
    B.cyl((0, 2, 28), 3.7, 3.7, 0.7, 8, IRON_DK, mm, cap=False)
    B.cyl((0, 2, 33.8), 4.4, 3.4, 1.0, 8, IRON_DK, mm)                          # rain cap
    # bellows (boards + leather) and an anvil on a stump (the boards in the iron's texture: two maps keep it < 64 KB)
    mw = mm
    B.box((12.5, -3, 4.3), (5.5, 3.4, 2.4), CLOTH_DK, ms, rot=0.3)
    bar(B, (10.4, -2.2, 4.3), (8.2, 0.2, 5.6), 0.8, IRON_DK, mm)
    B.cyl((-13, -4, 0), 2.8, 2.6, 5, 6, BARK, mw)
    B.box((-13, -4, 6.0), (5.2, 2.4, 1.6), W1, mm, bevel=0.3); B.box((-10.4, -4, 6.4), (2.2, 1.4, 0.9), W1, mm, bevel=0.2)
    B.finish("lib_furnace_ob1", ao=0.45)

@model
def lib_kiln_ob1():
    rnd = random.Random(SEED2 + 12); B = Builder(); mb = B.mat(mat_of("adobe"))
    for c in range(5):
        z = 1.4 + c * 3.3; r = 11 * math.cos(c / 5 * math.pi / 2 * 0.95) + 0.5; n = max(5, int(r * 0.8))
        for k in range(n):
            a = (k + (0.5 if c % 2 else 0)) / n * math.pi * 2
            if c < 2 and abs(math.atan2(math.sin(a), math.cos(a)) + math.pi / 2) < 0.4: continue
            B.box((math.cos(a) * r, math.sin(a) * r, z), (r * 6.0 / n + 0.6, 2.4, 2.2), W1 if (k + c) % 2 else W9, mb, rot=a + math.pi / 2, bevel=0.25)
    B.blob((0, 0, 0), (10, 10, 14), 2, 1.0, ADOBE_DK, mb, rnd, amp=0.05)
    B.box((0, -10.2, 3.4), (5, 2.4, 5.6), SOOT, mb); B.box((0, -11.3, 2.2), (3.8, 0.6, 2.4), FIRE, mb)
    B.cyl((0, 0, 17), 2.3, 1.9, 5, 10, W1, mb)
    for k in range(6): B.box((8.5 + (k % 2) * 3.6, -8.5, 0.9 + (k // 2) * 1.8), (3.3, 1.8, 1.6), W9, mb, bevel=0.2)
    B.finish("lib_kiln_ob1", ao=0.4)

@model
def lib_dynamo_ob1():
    rnd = random.Random(SEED2 + 13); B = Builder(); mm = B.mat(mat_of("metal")); ms = mm; mw = mm
    B.box((0, 0, 1.4), (22, 16, 2.8), W1, ms, bevel=0.4)                       # plinth
    B.box((2, 0, 3.6), (17, 12, 1.4), W1, mm, bevel=0.3)                        # bed plate
    bolts(B, [(x, y, 4.4) for x in (-6, 10) for y in (-5, 5)], mm, r=0.6)
    for x in (-2.5, 6.5):                                                        # two field coils with copper windings
        B.cyl((x, 0, 7.4), 4.0, 4.0, 6.4, 8, IRON_DK, mm, rot=(0, math.pi / 2))
        for k in range(2): B.cyl((x - 1.6 + k * 3.2, 0, 7.4), 4.4, 4.4, 0.9, 8, COPPER if k % 2 else hx("#9A5A2C"), mm, rot=(0, math.pi / 2), cap=False)
        for s in (-1, 1): B.box((x, s * 4.6, 4.8), (5, 1.0, 3.4), W1, mm, bevel=0.2)   # feet
    bar(B, (-7, 0, 7.4), (13, 0, 7.4), 1.1, W1, mm)                             # shaft
    B.cyl((12, 0, 7.4), 5.4, 5.4, 1.0, 10, W1, mm, rot=(0, math.pi / 2), cap=False)  # flywheel rim + spokes + hub
    for k in range(4):
        a = k / 4 * math.pi * 2
        bar(B, (12, 0, 7.4), (12, math.cos(a) * 5, 7.4 + math.sin(a) * 5), 0.7, IRON_DK, mm)
    B.box((12, 0, 7.4), (1.6, 2.4, 2.4), IRON_DK, mm)
    for s in (-1, 1):                                                            # spark rods on insulators (the POKeMON's side)
        B.cyl((-9.5, s * 4.2, 7), 1.2, 1.2, 0.9, 6, WHITE, ms)
        bar(B, (-9.5, s * 4.2, 4.2), (-9.5, s * 4.2, 16), 0.7, W1, mm)
        B.cyl((-9.5, s * 4.2, 16), 1.5, 1.5, 1.4, 6, COPPER, mm)
    B.box((5, -7.6, 12), (5, 1.2, 5), W1, mm, bevel=0.4)                        # gauge
    B.box((5, -8.2, 12), (3, 0.2, 3), WHITE, ms); B.box((5, -8.45, 12.6), (0.3, 0.1, 1.6), CLOTH_DK, ms, rot=0.5)
    bar(B, (5, -7.2, 9.5), (5, -7.2, 4.4), 0.6, IRON_DK, mm)
    B.cyl((2, 7, 3.2), 3.0, 3.0, 4.4, 8, WOOD, mw, rot=(math.pi / 2, 0))          # cable reel
    B.finish("lib_dynamo_ob1", ao=0.4)

@model
def lib_pc_terminal_ob1():
    rnd = random.Random(SEED2 + 14); B = Builder(); mm = B.mat(mat_of("metal"))
    B.box((0, 0, 5), (12, 10, 10), W1, mm, bevel=0.5)                           # cabinet + vents + panel bolts
    for k in range(5): B.box((0, -5.1, 2 + k * 1.2), (8, 0.3, 0.4), IRON_DK, mm)
    bolts(B, [(x, -5.2, z) for x in (-5, 5) for z in (1, 9)], mm, r=0.35)
    B.box((0, 0.6, 14), (11.4, 8.6, 8), W1, mm, bevel=0.8)                      # the CRT hood
    B.box((0, -3.6, 14), (9.6, 1.4, 6.6), IRON_DK, mm, bevel=0.4)               # bezel
    B.box((0, -4.35, 14), (8, 0.3, 5.0), SCREEN_DK, mm)                          # screen (lit by power at run time)
    for k in range(3): B.cyl((3.6 - k * 1.4, -4.4, 10.4), 0.4, 0.4, 0.3, 6, COPPER, mm, rot=(math.pi / 2, 0))
    B.box((0, -6.2, 9.8), (11, 3.6, 0.8), IRON_DK, mm, rot=0.0, bevel=0.2)      # keyboard shelf + keys
    for r in range(2):
        for k in range(6): B.box((-4.2 + k * 1.7, -5.6 - r * 1.3, 10.35), (1.4, 1.0, 0.4), STONE_LT, mm, bevel=0.1)
    B.cyl((4.5, 3, 18), 0.25, 0.25, 8, 4, IRON_DK, mm); B.cyl((4.5, 3, 26), 0.6, 0.6, 0.6, 6, CLOTH, mm)   # antenna
    B.box((6.4, 0, 2), (0.6, 0.6, 4), SOOT, mm)
    B.finish("lib_pc_terminal_ob1", ao=0.35)

@model
def lib_chest_ob1():
    rnd = random.Random(SEED2 + 15); B = Builder(); mw, mm = B.mat(mat_of("wood")), B.mat(mat_of("metal"))
    planks_x(B, -7, 7, -4.4, 0.2, 6.8, 3, mw, t=0.8, rnd=rnd); planks_x(B, -7, 7, 4.4, 0.2, 6.8, 3, mw, t=0.8, rnd=rnd)
    B.box((0, 0, 3.4), (13.4, 8.4, 6.4), WOOD_DK, mw)
    B.cyl((0, 0, 6.8), 4.5, 4.5, 14.2, 10, W1, mw, rot=(0, math.pi / 2))
    for x in (-5.5, 0, 5.5): B.cyl((x, 0, 6.8), 4.75, 4.75, 1.0, 10, W1, mm, rot=(0, math.pi / 2), cap=False)
    for x in (-5.5, 0, 5.5): B.box((x, -4.5, 3.4), (1.0, 0.3, 6.6), W1, mm)
    bolts(B, [(x + s, -4.7, z) for x in (-5.5, 0, 5.5) for s in (0,) for z in (1, 3.4, 5.8)], mm, r=0.3)
    B.box((0, -4.9, 6.0), (2.2, 0.6, 2.6), hx("#C9A24A"), mm, bevel=0.2)
    B.finish("lib_chest_ob1", ao=0.35)

@model
def lib_cooler_ob1():
    rnd = random.Random(SEED2 + 16); B = Builder(); mm = B.mat(mat_of("metal"))
    B.box((0, 0, 10), (14, 12, 20), WHITE, mm, bevel=1.2)
    B.box((0, -6.1, 13.6), (12.4, 0.5, 10.6), hx("#D8D4C8"), mm, bevel=0.5); B.box((0, -6.1, 4.2), (12.4, 0.5, 6), hx("#D8D4C8"), mm, bevel=0.5)
    B.box((5, -6.8, 13.6), (0.9, 0.9, 5), W1, mm, bevel=0.3); B.box((5, -6.8, 4.6), (0.9, 0.9, 3), W1, mm, bevel=0.3)
    for s in (-1, 1): B.box((s * 4.6, -6.5, 18.6 - 0.1), (1.6, 0.5, 0.9), IRON_DK, mm)   # hinges
    B.box((0, 0, 20.8), (12, 10, 1.2), IRON_DK, mm)
    for k in range(5): B.cyl((-4.8 + k * 2.4, 0, 21.8), 0.45, 0.45, 9, 6, COPPER, mm, rot=(math.pi / 2, 0))
    for k in range(4): B.box((0, 6.1, 3 + k * 1.5), (9, 0.3, 0.5), IRON_DK, mm)   # rear vents
    B.box((-6, -6.6, 18.4), (1.2, 0.3, 1.2), hx("#2A4A2A"), mm)
    for k in range(4): B.box((rnd.uniform(-6, 6), -6.4, 0.7), (1.6, 0.2, 1.0), RUST, mm)
    B.finish("lib_cooler_ob1", ao=0.35)

@model
def lib_radio_ob1():
    rnd = random.Random(SEED2 + 17); B = Builder(); mw, mm = B.mat(mat_of("wood")), B.mat(mat_of("metal"))
    planks_x(B, -5, 5, -4, 0, 3, 2, mw, t=0.6); B.box((0, 0, 1.5), (10, 7.6, 3), WOOD_DK, mw)
    B.box((0, 0, 6.6), (8.4, 5.4, 7), W1, mw, bevel=0.6)
    for k in range(6): B.box((-1.2 + 0, -2.8, 5 + k * 0.6), (5.6, 0.3, 0.25), FIBRE_DK, mw)
    for x in (-2.6, 2.6): B.cyl((x, -2.9, 9.0), 0.8, 0.8, 0.5, 10, IRON_DK, mm, rot=(math.pi / 2, 0))
    B.box((0, -2.85, 10.4), (5, 0.3, 0.8), SCREEN_DK, mm)
    bar(B, (3, 1, 10), (5, 2, 18), 0.3, W1, mm); B.cyl((5, 2, 18), 0.4, 0.4, 0.4, 6, IRON_DK, mm)
    B.box((0, 0, 10.4), (3, 1, 0.6), IRON_DK, mm)
    B.finish("lib_radio_ob1", ao=0.3)

@model
def lib_wall_timber_ob1():
    rnd = random.Random(SEED2 + 18); B = Builder(); mw, mm = B.mat(mat_of("wood")), B.mat(mat_of("metal"))
    for x in (-15, 15): B.box((x, 0, 13), (2.4, 3.6, 26), W9, mw, bevel=0.3)
    B.box((0, 0, 25), (32, 3.6, 2.0), W9, mw, bevel=0.3); B.box((0, 0, 1), (32, 3.8, 2.0), W9, mw, bevel=0.3)
    planks_x(B, -14, 14, -0.9, 2, 24, 8, mw, rnd=rnd); planks_x(B, -14, 14, 0.9, 2, 24, 8, mw, rnd=rnd)
    bar(B, (-13, -1.8, 3), (13, -1.8, 23), 1.3, WOOD_DK, mw)
    bolts(B, [(x, -1.6, z) for x in (-13.5, 13.5) for z in (4, 13, 22)], mm, r=0.35)
    B.finish("lib_wall_timber_ob1", ao=0.35)

@model
def lib_wall_window_ob1():
    rnd = random.Random(SEED2 + 19); B = Builder(); mw, mm = B.mat(mat_of("wood")), B.mat(mat_of("metal"))
    for x in (-15, 15): B.box((x, 0, 13), (2.4, 3.6, 26), W9, mw, bevel=0.3)
    B.box((0, 0, 25), (32, 3.6, 2.0), W9, mw, bevel=0.3); B.box((0, 0, 1), (32, 3.8, 2.0), W9, mw, bevel=0.3)
    planks_x(B, -14, 14, -0.9, 2, 9, 3, mw, rnd=rnd); planks_x(B, -14, 14, -0.9, 19, 24, 2, mw, rnd=rnd)
    planks_v(B, -14, -7.5, -0.9, 9, 19, 3, mw, rnd=rnd); planks_v(B, 7.5, 14, -0.9, 9, 19, 3, mw, rnd=rnd)
    B.box((0, 0, 14), (14, 0.4, 10), GLASS, mm)
    B.box((0, -0.7, 14), (15, 0.9, 0.9), WOOD_DK, mw); B.box((0, -0.7, 14), (0.9, 0.9, 10.6), WOOD_DK, mw)
    for z in (8.8, 19.2): B.box((0, -0.9, z), (16, 1.6, 1.2), W1, mw, bevel=0.2)
    B.box((0, -2.4, 8.4), (17, 3.2, 0.9), W1, mw, bevel=0.2)
    for s in (-1, 1):
        B.box((s * 10.6, -1.8, 14), (5, 0.6, 10.2), hx("#4E7A6A"), mw, bevel=0.15)
        for z in (11, 17): B.box((s * 10.6, -2.2, z), (4.4, 0.3, 0.4), IRON_DK, mm)
    B.finish("lib_wall_window_ob1", ao=0.35)

@model
def lib_wall_door_ob1():
    rnd = random.Random(SEED2 + 20); B = Builder(); mw, mm = B.mat(mat_of("wood")), B.mat(mat_of("metal"))
    for x in (-15, 15): B.box((x, 0, 13), (2.4, 3.6, 26), W9, mw, bevel=0.3)
    B.box((0, 0, 25), (32, 3.6, 2.0), W9, mw, bevel=0.3); B.box((0, 0, 1), (32, 3.8, 2.0), W9, mw, bevel=0.3)
    planks_v(B, -14, -7.6, -0.9, 2, 24, 3, mw, rnd=rnd); planks_v(B, 7.6, 14, -0.9, 2, 24, 3, mw, rnd=rnd)
    planks_x(B, -7, 7, -0.9, 21, 24, 1, mw)
    B.box((0, 0, 20.6), (16, 4.0, 1.4), WOOD_DK, mw, bevel=0.2)
    for s in (-1, 1): B.box((s * 7.4, 0, 11), (1.4, 4.0, 20), WOOD_DK, mw, bevel=0.2)
    planks_v(B, -6.8, 5.6, 6.2, 1.5, 19.5, 4, mw, t=1.0)                         # the door, swung in (its own boards)
    for z in (5, 16): B.box((-0.6, 5.5, z), (12.6, 0.4, 1.0), W1, mm)
    B.cyl((4.6, 5.3, 10.5), 0.5, 0.5, 0.8, 8, hx("#C9A24A"), mm, rot=(math.pi / 2, 0))
    B.finish("lib_wall_door_ob1", ao=0.35)

@model
def lib_wall_adobe_ob1():
    rnd = random.Random(SEED2 + 21); B = Builder(); mb, mw = B.mat(mat_of("adobe")), B.mat(mat_of("wood"))
    B.box((0, 0, 12.5), (32, 5, 25), W1, mb, bevel=0.6)
    B.box((0, 0, 25.6), (33, 6, 1.4), W9, mb, bevel=0.3)
    for x in (-10, 0, 10): B.cyl((x, -3.2, 23), 0.9, 0.9, 4.4, 8, WOOD_DK, mw, rot=(math.pi / 2, 0))
    for k in range(6): B.box((rnd.uniform(-13, 13), -2.6, rnd.uniform(3, 20)), (3.4, 0.4, 1.6), ADOBE_DK, mb)
    B.finish("lib_wall_adobe_ob1", ao=0.35)

@model
def lib_roof_tin_ob1():
    rnd = random.Random(SEED2 + 22); B = Builder(); mt, mw = B.mat(mat_of("tin")), B.mat(mat_of("wood"))
    for x in (-14, 0, 14): bar(B, (x, -18, 0), (x, 18, 6), 1.8, W9, mw)
    bar(B, (-17, -17.6, 0.4), (17, -17.6, 0.4), 1.6, WOOD_DK, mw); bar(B, (-17, 17.6, 6.4), (17, 17.6, 6.4), 1.6, WOOD_DK, mw)
    for i in range(18):
        x0 = -18 + i * 2
        z = 0.9 + (0.35 if i % 2 else 0)
        dquad(B, [(x0, -18.5, z), (x0 + 2, -18.5, z + (0.35 if i % 2 == 0 else -0.35) + 0.0), (x0 + 2, 18, z + 6), (x0, 18, z + 6)], W1, mt)
    bolts(B, [(x, y, 1.6 + (y + 18) / 36 * 6) for x in (-14, 0, 14) for y in (-14, 0, 14)], B.mat(mat_of("metal")), r=0.3)
    B.finish("lib_roof_tin_ob1", ao=0.25)

@model
def lib_foundation_ob1():
    rnd = random.Random(SEED2 + 23); B = Builder(); ms = B.mat(mat_of("stone"))
    B.box((0, 0, -2), (32, 32, 6), STONE_DK, ms)
    for i in range(4):
        for j in range(4): B.box((-12 + i * 8, -12 + j * 8, 1.2), (7.5, 7.5, 0.5 + rnd.uniform(0, 0.2)), W1 if (i + j) % 2 else W9, ms, bevel=0.35)
    for s in (-1, 1):
        B.box((0, s * 16.2, 0.2), (33, 1, 2.2), W9, ms, bevel=0.3); B.box((s * 16.2, 0, 0.2), (1, 33, 2.2), W9, ms, bevel=0.3)
    B.finish("lib_foundation_ob1", ao=0.3)

@model
def lib_floor_plank_ob1():
    rnd = random.Random(SEED2 + 24); B = Builder(); mw, mm = B.mat(mat_of("wood")), B.mat(mat_of("metal"))
    for x in (-14, 0, 14): B.box((x, 0, -0.8), (2.6, 32, 2.6), WOOD_DK, mw)
    for i in range(8): B.box((rnd.uniform(-0.4, 0.4), -14 + i * 4, 0.9), (32, 3.8, 0.8), W1 if i % 2 else W9, mw, bevel=0.12)
    bolts(B, [(x, -14 + i * 8, 1.35) for x in (-14, 14) for i in range(4)], mm, r=0.22, col=IRON_DK)
    B.finish("lib_floor_plank_ob1", ao=0.25)

@model
def lib_fence_ob1():
    rnd = random.Random(SEED2 + 25); B = Builder(); mw, mm = B.mat(mat_of("wood")), B.mat(mat_of("metal"))
    for x in (-15, 0, 15):
        B.box((x, 0, 5.5), (1.8, 1.8, 11 + rnd.uniform(-0.6, 0.6)), W9, mw, bevel=0.3)
        B.cyl((x, 0, 11.2), 1.0, 0.2, 1.2, 6, WOOD_DK, mw)
    for z in (4, 8.5): B.box((0, -1.2, z), (32, 0.9, 1.6), W1, mw, bevel=0.15)
    bolts(B, [(x, -1.7, z) for x in (-15, 0, 15) for z in (4, 8.5)], mm, r=0.3)
    B.finish("lib_fence_ob1", ao=0.3)

@model
def lib_lamp_post_ob1():
    rnd = random.Random(SEED2 + 26); B = Builder(); mw, mm, ms = B.mat(mat_of("wood")), B.mat(mat_of("metal")), B.mat(mat_of("stone"))
    B.blob((0, 0, -0.5), (3.6, 3.6, 1.6), 1, 1.0, STONE, ms, rnd, amp=0.2)
    B.box((0, 0, 12), (1.6, 1.6, 24), W9, mw, bevel=0.25)
    B.box((3, 0, 23.4), (7, 1.2, 1.2), W9, mw, bevel=0.2); bar(B, (0.5, 0, 19), (4, 0, 23), 0.7, WOOD_DK, mw)
    B.box((6, 0, 21.4), (0.3, 0.3, 2.2), IRON_DK, mm)
    B.box((6, 0, 17.6), (3.6, 3.6, 4.2), GLASS, mm)
    for sx in (-1, 1):
        for sy in (-1, 1): B.box((6 + sx * 1.8, sy * 1.8, 17.6), (0.45, 0.45, 4.4), IRON_DK, mm)
    B.cyl((6, 0, 20.1), 2.8, 1.2, 1.2, 8, W1, mm); B.box((6, 0, 15.3), (4.0, 4.0, 0.5), W1, mm)
    B.box((6, 0, 17.2), (1.2, 1.2, 1.6), hx("#E8D8A8"), mm)
    B.box((0.95, -0.2, 9), (0.4, 0.4, 18), SOOT, mm)
    B.box((0, -0.9, 6), (1.2, 0.4, 1.6), W1, mm)  # the switch box
    B.finish("lib_lamp_post_ob1", ao=0.3)

@model
def lib_signboard_ob1():
    rnd = random.Random(SEED2 + 27); B = Builder(); mw, mm = B.mat(mat_of("wood")), B.mat(mat_of("metal"))
    for x in (-5, 5): B.box((x, 0, 8), (1.3, 1.3, 16), W9, mw, bevel=0.2)
    planks_x(B, -6.4, 6.4, -0.8, 8.5, 14.5, 3, mw, t=0.8, rnd=rnd)
    for k in range(3): B.box((-3.5 + k * 3.5, -1.3, 11.5 + (k % 2) * 0.6), (2.4, 0.2, 2.6), hx("#3A5A6A"), mw)
    B.box((0, -1.4, 15.3), (3, 0.6, 0.9), W1, mm); bar(B, (0, -0.8, 14.6), (0, -1.6, 15.4), 0.3, IRON_DK, mm)
    B.finish("lib_signboard_ob1", ao=0.3)

@model
def lib_cot_ob1():
    rnd = random.Random(SEED2 + 28); B = Builder(); mw = B.mat(mat_of("wood"))
    for x in (-5, 5): B.box((x, 0, 4.4), (1.3, 24, 1.3), W9, mw, bevel=0.2)
    for y in (-11, 11):
        bar(B, (-5, y - 1, 0), (5, y + 1, 4.4), 1.0, WOOD_DK, mw); bar(B, (5, y - 1, 0), (-5, y + 1, 4.4), 1.0, WOOD_DK, mw)
    B.box((0, 0, 5.2), (10.4, 23, 0.6), hx("#B8A880"), mw)
    B.box((0, 1.5, 6.2), (9.8, 14, 1.4), CLOTH, mw, bevel=0.4)
    for k in range(4): B.box((0, -4 + k * 3.4, 6.95), (9.9, 0.4, 0.1), CLOTH_DK, mw)
    B.box((0, -9, 6.4), (7, 3.6, 1.8), WHITE, mw, bevel=0.6)
    B.finish("lib_cot_ob1", ao=0.3)

@model
def lib_nest_ob1():
    rnd = random.Random(SEED2 + 29); B = Builder(); mw = B.mat(mat_of("wood"))
    n = 10
    for i in range(n):
        a = i / n * math.pi * 2
        B.cyl((math.cos(a) * 6.5, math.sin(a) * 6.5, 0), 2.4, 2.0, 4.2 + rnd.uniform(-0.4, 0.4), 6, FIBRE if i % 2 else FIBRE_DK, mw)
        if i % 2 == 0: bar(B, (math.cos(a) * 6.5, math.sin(a) * 6.5, 2.0), (math.cos(a + 0.4) * 6.5, math.sin(a + 0.4) * 6.5, 2.6), 0.5, FIBRE_DK, mw)
    B.cyl((0, 0, 0), 6.4, 6.4, 1.6, 12, hx("#C8B890"), mw)
    B.box((1, 1, 1.9), (6, 5, 0.6), CLOTH_DK, mw, rot=0.4, bevel=0.2)
    B.finish("lib_nest_ob1", ao=0.35)

@model
def lib_berry_plot_ob1():
    rnd = random.Random(SEED2 + 30); B = Builder(); mw = B.mat(mat_of("wood"))
    planks_x(B, -12, 12, -7.6, 0, 2.6, 1, mw, t=1.0); planks_x(B, -12, 12, 7.6, 0, 2.6, 1, mw, t=1.0)
    for s in (-1, 1): B.box((s * 11.6, 0, 1.3), (1.0, 15, 2.6), W9, mw)
    B.box((0, 0, 2.2), (22, 14, 0.6), hx("#6A4434"), mw)
    for i in range(3):
        for j in range(2):
            x, y = -7 + i * 7, -3.5 + j * 7
            B.blob((x, y, 2.4), (2.8, 2.8, 2.4), 1, 1.0, LEAF if (i + j) % 2 else LEAF_DK, mw, rnd, amp=0.3)
            bar(B, (x + 2.6, y, 2.4), (x + 2.6, y, 7.5), 0.3, WOOD_DK, mw)
            for k in range(3):
                a = rnd.uniform(0, 6.28)
                B.blob((x + math.cos(a) * 2, y + math.sin(a) * 2, 4.2), (0.7, 0.7, 0.7), 0, 1.0, BERRY, mw, rnd, amp=0.0)
    B.box((13, -6, 2.6), (3, 3, 5.2), W1, B.mat(mat_of("metal")), bevel=0.3)  # a watering can-ish tank
    B.finish("lib_berry_plot_ob1", ao=0.35)

@model
def lib_sawmill_ob1():
    rnd = random.Random(SEED2 + 31); B = Builder(); mw, mm = B.mat(mat_of("wood")), B.mat(mat_of("metal"))
    planks_x(B, -17, 17, 0, 7.6, 8.8, 1, mw, t=10)
    for x in (-15, -5, 5, 15):
        for y in (-4, 4): B.box((x, y, 3.8), (1.8, 1.8, 7.6), W9, mw, bevel=0.25)
    for y in (-4, 4): bar(B, (-15, y, 2), (15, y, 2), 1.2, WOOD_DK, mw)
    B.cyl((0, 0, 9), 6.4, 6.4, 0.4, 12, W1, mm, rot=(math.pi / 2, 0))

    B.cyl((0, 0, 9), 1.2, 1.2, 1.4, 8, IRON_DK, mm, rot=(math.pi / 2, 0))
    B.box((0, 0, 14.6), (9, 3, 1), W1, mm, bevel=0.3)   # blade guard
    B.cyl((-10, 0, 10.4), 2.6, 2.6, 12, 10, BARK, mw, rot=(0, math.pi / 2))
    B.cyl((-16, 0, 10.4), 2.4, 2.4, 0.3, 10, WOOD_LT, mw, rot=(0, math.pi / 2))
    for k in range(3): B.box((12, 0, 9.4 + k * 0.8), (8, 8, 0.7), W1 if k % 2 else W9, mw, bevel=0.1)
    B.box((0, 6.6, 6), (8, 3, 6), W1, mm, bevel=0.4); bar(B, (0, 6.2, 9), (0, 1, 9), 0.6, SOOT, mm)
    bolts(B, [(x, 8.2, z) for x in (-3, 3) for z in (4, 8)], mm, r=0.35)
    B.blob((0, -6, -0.2), (6, 4, 0.6), 1, 1.0, WOOD_LT, mw, rnd, amp=0.2)
    B.finish("lib_sawmill_ob1", ao=0.4)

@model
def lib_crusher_ob1():
    rnd = random.Random(SEED2 + 32); B = Builder(); mw, mm = B.mat(mat_of("wood")), B.mat(mat_of("metal")); ms = mm
    B.box((-24, 0, 2), (14, 18, 4), WOOD_DK, mw); B.box((-24, 0, 3.7), (12.6, 16.4, 0.6), hx("#4A7A9A"), mm)
    B.cyl((-24, 0, 14), 11, 11, 4, 12, W1, mw, rot=(math.pi / 2, 0), cap=False)
    
    for k in range(8):
        a = k / 8 * math.pi * 2
        B.box((-24 + math.cos(a) * 10.5, 0, 14 + math.sin(a) * 10.5), (3.6, 5, 0.8), W1, mw, rot=0)
    for k in range(4):
        a = k / 4 * math.pi
        bar(B, (-24 - math.cos(a) * 10, 0, 14 - math.sin(a) * 10), (-24 + math.cos(a) * 10, 0, 14 + math.sin(a) * 10), 1.0, WOOD_DK, mw)
    B.cyl((-24, 0, 14), 1.8, 1.8, 6, 8, W1, mm, rot=(math.pi / 2, 0))
    bar(B, (-24, 0, 14), (4, 0, 14), 1.6, W1, mm)
    for x in (-15, 15):
        for y in (-6, 6): B.box((x, y, 13), (2, 2, 26), W9, mw, bevel=0.3)
    B.box((5.5, 0, 26), (24, 14, 2), WOOD_DK, mw, bevel=0.3)
    for x in (-1, 5, 11):
        B.box((x, 0, 14), (2.4, 2.4, 18), W1, mw, bevel=0.2)
        B.box((x, 0, 5), (3.8, 3.8, 3), W1, mm, bevel=0.3)
        B.box((x, -1.6, 17), (3.2, 1, 1.2), IRON_DK, mm)   # tappets
    B.box((5, 0, 1.5), (20, 10, 3), W1, ms, bevel=0.4)
    for k in range(4): B.box((16 + k % 2 * 2.5, -8 + k // 2 * 2, 0.6), (2.2, 2.0, 1.2), STONE_LT, ms, rot=k * 0.7)
    bolts(B, [(x, -6.4, 2) for x in (-2, 5, 12)], mm, r=0.5)
    B.finish("lib_crusher_ob1", ao=0.45)

@model
def lib_claim_post_ob1():
    rnd = random.Random(SEED2 + 33); B = Builder(); mw, ms = B.mat(mat_of("wood")), B.mat(mat_of("stone"))
    for k in range(7):
        a = k / 7 * math.pi * 2
        B.blob((math.cos(a) * 3.2, math.sin(a) * 3.2, -0.4), (1.8, 1.6, 1.4), 0, 1.0, STONE if k % 2 else STONE_DK, ms, rnd, amp=0.2)
    B.box((0, 0, 15), (1.7, 1.7, 30), W9, mw, bevel=0.25)
    dquad(B, [(0.9, 0, 29), (12, 0, 26), (0.9, 0, 22)], CLOTH, mw)
    dquad(B, [(0.9, 0.05, 28.2), (9.4, 0.05, 26), (0.9, 0.05, 23.6)], CLOTH_DK, mw)
    B.cyl((4.5, -0.2, 26), 1.6, 1.6, 0.2, 10, hx("#E8D8A0"), mw, rot=(math.pi / 2, 0))
    for k in range(4): B.box((0, -1.0, 7 + k * 0.9), (2.2, 0.35, 0.55), FIBRE_DK, mw)
    B.finish("lib_claim_post_ob1", ao=0.3)

# nodes keep their round-1 look (they read well in the sheets): timber_tree, tree_stump, ore_rock, clay_bank, sand_sift are
# NOT rebuilt here (round 1's script makes them)

# ---- round 2: veins -------------------------------------------------------------------------------------------------------
def vein(name, crystal, seed):
    rnd = random.Random(seed); B = Builder(); ms = B.mat(mat_of("stone"))
    B.blob((0, 0, 0), (12, 10, 10), 2, 1.0, STONE_DK, ms, rnd, amp=0.3, smooth=False)
    B.blob((8, 5, 0), (6, 5, 6), 1, 1.0, STONE, ms, rnd, amp=0.3, smooth=False)
    mc = B.mat(material(name + "_glass"))
    for k in range(9):
        a = rnd.uniform(0, math.pi * 2); r = rnd.uniform(6, 10)
        c = Vector((math.cos(a) * r, math.sin(a) * r * 0.8, rnd.uniform(4, 12)))
        tip = c + Vector((math.cos(a) * 2.5, math.sin(a) * 2.5, rnd.uniform(2, 5)))
        B.cyl(tuple(c), 1.1, 0.1, (tip - c).length, 5, crystal if k % 3 else WHITE, mc, rot=(rnd.uniform(-0.4, 0.4), rnd.uniform(-0.4, 0.4)))
    B.finish(name, ao=0.45, bounce=0.05)

@model
def lib_diamond_vein_ob2(): vein("lib_diamond_vein_ob2", hx("#BFE8F0"), SEED2 + 40)
@model
def lib_emerald_vein_ob2(): vein("lib_emerald_vein_ob2", hx("#3FB070"), SEED2 + 41)
@model
def lib_star_vein_ob2(): vein("lib_star_vein_ob2", hx("#C9A2E8"), SEED2 + 42)

# ---- round 2: tools (grip at the origin, handle +Z, head at the top, its edge / point toward +X) ---------------------------
TIERS = [("stone", "#8A8378", False), ("iron", "#4A4E54", False), ("steel", "#B8C4CC", False), ("diamond", "#BFE8F0", True), ("emerald", "#3FB070", True), ("starmetal", "#C9A2E8", True)]

def tool(kind, tier, head, crystal):
    B = Builder(); mw = B.mat(mat_of("wood"))
    hm = B.mat(material("ob2_tool_%s_%s" % ("glass" if crystal else "metal", tier)))
    HC = hx(head)
    L = 10.0 if kind != "sickle" else 5.5
    B.cyl((0, 0, -1.5), 0.45, 0.4, L + 1.5, 8, WOOD, mw)                 # handle
    B.cyl((0, 0, -1.0), 0.6, 0.6, 2.2, 8, CLOTH_DK, mw)                  # grip wrap
    if kind == "axe":
        B.box((0.9, 0, L - 0.6), (1.6, 1.1, 2.8), HC, hm, bevel=0.15)
        dquad(B, [(1.6, -0.35, L - 1.9), (4.4, -0.2, L - 2.6), (4.4, -0.2, L + 1.4), (1.6, -0.35, L + 0.7)], HC, hm)
        dquad(B, [(1.6, 0.35, L - 1.9), (4.4, 0.2, L - 2.6), (4.4, 0.2, L + 1.4), (1.6, 0.35, L + 0.7)][::-1], HC, hm)
        B.box((4.4, 0, L - 0.6), (0.25, 0.45, 4.0), WHITE if not crystal else HC, hm)
    elif kind == "pickaxe":
        B.box((0, 0, L), (1.4, 1.2, 1.6), HC, hm, bevel=0.15)
        bar(B, (0, 0, L), (4.8, 0, L - 1.4), 0.9, HC, hm); bar(B, (0, 0, L), (-4.8, 0, L - 1.4), 0.9, HC, hm)
        B.cyl((4.8, 0, L - 1.4), 0.5, 0.05, 1.4, 5, HC, hm, rot=(0, math.pi / 2 + 0.3))
        B.cyl((-4.8, 0, L - 1.4), 0.5, 0.05, 1.4, 5, HC, hm, rot=(0, -math.pi / 2 - 0.3))
    elif kind == "shovel":
        B.box((0, 0, L + 0.2), (1.2, 0.8, 1.2), HC, hm)
        dquad(B, [(-1.8, 0, L + 0.6), (1.8, 0, L + 0.6), (1.4, 0.3, L + 4.4), (0, 0.4, L + 5.2)], HC, hm)
        dquad(B, [(-1.8, 0, L + 0.6), (0, 0.4, L + 5.2), (-1.4, 0.3, L + 4.4)], HC, hm)
    elif kind == "sickle":
        pts = []
        for k in range(9):
            a = math.pi * 0.95 * k / 8
            pts.append((math.cos(a) * 3.2 + 0.4, 0, L + math.sin(a) * 3.2))
        for k in range(8):
            a0, a1 = pts[k], pts[k + 1]
            bar(B, a0, a1, 0.6 - k * 0.05, HC, hm, h=0.25)
    if crystal:
        for k in range(3): B.cyl((0.2 * k, 0.45, L - 0.5 + k * 0.4), 0.25, 0.05, 0.6, 4, WHITE, hm, rot=(math.pi / 2, 0))
    B.finish("lib_tool_%s_%s_ob2" % (kind, tier), ao=0.2, bounce=0.1 if crystal else 0.0)

for _kind in ("axe", "pickaxe", "shovel", "sickle"):
    for _tier, _head, _cr in TIERS:
        def _mk(k=_kind, t=_tier, h=_head, c=_cr): tool(k, t, h, c)
        _mk.__name__ = "lib_tool_%s_%s_ob2" % (_kind, _tier)
        MODELS[_mk.__name__] = _mk

manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_ob2.py", "seed": SEED2,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    TEX.clear()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_ob2_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
