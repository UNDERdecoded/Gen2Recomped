# COLOSSEUM+ asset library (BUILD round 3, 2026-12-22): the EDITOR's MODULAR KIT for ORRE OUTPOSTS (COLOSSEUM_PLUS.md 43.21+)
# - foundations, floors, ceilings, framed / stone / brick walls, a doorway, a windowed wall, a stone arch, a door, a window,
# stairs, railings, a column, a beam, shingle roof panels and half-gable corners, a gable end, a chimney, a table, a chair,
# a shelf, a flower box, an awning - and the gathering nodes' new looks (a felling ribbon for the road's own trees, vein
# rocks: ore, diamond, emerald, star). Built headless from code (no disc data, no reference image; seeded). Run:
#   blender.exe -b --factory-startup --python make_library_models_ob3.py -- <outdir> [name,name,...]
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y (exported +Z). Every piece's origin is the
# middle of its footprint at its bottom; it runs w along X, d along Y (exported Z), h up (outpost/OutpostData3's table).
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models_ob2.py"), encoding="utf-8").read()
exec(_src.split("# ---- pieces")[0])
MODELS.clear()
SEED3 = 9393

PLASTER, PLASTER_DK = hx("#E6D9C0"), hx("#C8B89A")
SHINGLE, SHINGLE_DK = hx("#8A5A40"), hx("#5E3A2A")
CRYSTALS = {"diamond": hx("#BFE8F0"), "emerald": hx("#3FB070"), "star": hx("#C9A2E8")}

def tex_plaster(name, seed):
    w = h = 64
    img = bpy.data.images.new(name, w, h, alpha=False); px = [0.0] * (w * h * 4)
    for y in range(h):
        for x in range(w):
            n = 0.9 + 0.1 * noise.noise(Vector((x * 0.12, y * 0.12, seed))) + 0.04 * noise.noise(Vector((x * 0.5, y * 0.5, seed + 3)))
            c = (0.86 * n, 0.81 * n, 0.72 * n)
            i = (y * w + x) * 4
            px[i], px[i + 1], px[i + 2], px[i + 3] = c[0], c[1], c[2], 1.0
    img.pixels = px; img.pack(); return img

def tex_shingle(name, seed):
    w = h = 64
    img = bpy.data.images.new(name, w, h, alpha=False); px = [0.0] * (w * h * 4)
    for y in range(h):
        row = y // 8
        for x in range(w):
            xx = (x + (5 if row % 2 else 0)) % 10
            edge = (y % 8 == 7) or xx == 0
            n = 0.82 + 0.18 * noise.noise(Vector((x * 0.2, y * 0.35, seed))) - 0.12 * ((y % 8) / 8.0)
            c = (0.25, 0.16, 0.12) if edge else (0.56 * n, 0.36 * n, 0.25 * n)
            i = (y * w + x) * 4
            px[i], px[i + 1], px[i + 2], px[i + 3] = c[0], c[1], c[2], 1.0
    img.pixels = px; img.pack(); return img

_mat0 = mat_of
def mat3(kind):
    if kind in TEX: return TEX[kind]
    if kind == "plaster": m = material("ob3_mat_plaster", tex_plaster("ob3_stone_plaster", SEED3 + 1))
    elif kind == "shingle": m = material("ob3_mat_shingle", tex_shingle("ob3_wood_shingle", SEED3 + 2))
    else: return _mat0(kind)
    TEX[kind] = m
    return m

def tri_prism(B, pts, z0, z1, color, mi, uvscale=32.0):
    """a flat triangle (x, y points) from z0 to z1: top / bottom / sides, double sided, UVs from x / y"""
    uv = [(p[0] / uvscale, p[1] / uvscale) for p in pts]
    top = [(p[0], p[1], z1) for p in pts]; bot = [(p[0], p[1], z0) for p in pts]
    B.quad(top, color, mi, uvs=uv); B.quad(list(reversed(top)), color, mi, uvs=list(reversed(uv)))
    B.quad(list(reversed(bot)), color, mi, uvs=list(reversed(uv)))
    for k in range(3):
        a, b = pts[k], pts[(k + 1) % 3]
        q = [(a[0], a[1], z0), (b[0], b[1], z0), (b[0], b[1], z1), (a[0], a[1], z1)]
        dquad(B, q, color, mi)

# ---- STRUCTURE -------------------------------------------------------------------------------------------------------------
@model
def lib_foundation_ob3():
    rnd = random.Random(SEED3 + 10); B = Builder(); ms = B.mat(mat3("stone"))
    B.box((0, 0, -5), (32, 32, 18), W9, ms, bevel=0.6)                          # the block, its skirt down into the land
    for i in range(4):
        for j in range(4):
            c = W1 if (i + j) % 2 else (0.92, 0.9, 0.86, 1)
            B.box((-12 + i * 8 + rnd.uniform(-0.3, 0.3), -12 + j * 8 + rnd.uniform(-0.3, 0.3), 3.75), (7.5, 7.5, 0.6), c, ms)
    for s in (-1, 1):
        B.box((0, s * 15.6, 3.4), (32, 1.0, 1.2), STONE_DK, ms); B.box((s * 15.6, 0, 3.4), (1.0, 32, 1.2), STONE_DK, ms)
    B.finish("lib_foundation_ob3", ao=0.35)

@model
def lib_floor_ob3():
    rnd = random.Random(SEED3 + 11); B = Builder(); mw = B.mat(mat3("wood"))
    for k in range(8):
        B.box((rnd.uniform(-0.3, 0.3), -14 + k * 4, 1.0), (32, 3.8, 2.0), W1 if k % 2 else W9, mw)
    bolts(B, [(x, -14 + k * 4, 2.05) for k in range(8) for x in (-12, 4, 14)], mw, r=0.3, col=WOOD_DK)
    B.finish("lib_floor_ob3", ao=0.25)

@model
def lib_ceiling_ob3():
    B = Builder(); mw = B.mat(mat3("wood"))
    for k in range(8): B.box((0, -14 + k * 4, 2.5), (32, 3.8, 1.0), W1 if k % 2 else W9, mw)
    for x in (-12, 0, 12): B.box((x, 0, 1.0), (2.4, 32, 2.0), WOOD_DK, mw)              # joists under the boards
    B.finish("lib_ceiling_ob3", ao=0.3)

def frame_wall(B, mp, mw, opening=None, glass=False):
    """a framed plaster wall (32 x 3 x 26); opening = (x0, x1, z0, z1)"""
    def panel(x0, x1, z0, z1):
        if x1 - x0 > 0.2 and z1 - z0 > 0.2: B.box(((x0 + x1) / 2, 0, (z0 + z1) / 2), (x1 - x0, 2.2, z1 - z0), W1, mp)
    if opening:
        ox0, ox1, oz0, oz1 = opening
        panel(-16, ox0, 0, 26); panel(ox1, 16, 0, 26); panel(ox0, ox1, oz1, 26); panel(ox0, ox1, 0, oz0)
        for x in (ox0, ox1): B.box((x, 0, (oz0 + oz1) / 2), (1.4, 3.0, oz1 - oz0), WOOD_DK, mw)   # the opening's frame
        B.box(((ox0 + ox1) / 2, 0, oz1 + 0.7), (ox1 - ox0 + 2.8, 3.2, 1.4), WOOD_DK, mw)
        if oz0 > 0.5: B.box(((ox0 + ox1) / 2, -0.4, oz0 - 0.5), (ox1 - ox0 + 3.2, 3.8, 1.0), W9, mw)
        if glass:
            B.box(((ox0 + ox1) / 2, 0, (oz0 + oz1) / 2), (ox1 - ox0, 0.3, oz1 - oz0), GLASS, mw)
            B.box(((ox0 + ox1) / 2, 0, (oz0 + oz1) / 2), (0.6, 0.8, oz1 - oz0), WOOD_DK, mw)
            B.box(((ox0 + ox1) / 2, 0, (oz0 + oz1) / 2), (ox1 - ox0, 0.8, 0.6), WOOD_DK, mw)
    else:
        panel(-16, 16, 0, 26)
    for x in (-15, 15): B.box((x, 0, 13), (2.2, 3.0, 26), W9, mw)                            # posts
    B.box((0, 0, 25.2), (32, 3.0, 1.6), W9, mw); B.box((0, 0, 0.7), (32, 3.2, 1.4), WOOD_DK, mw)   # head / sill
    if not opening: bar(B, (-14, -1.2, 2), (-2, -1.2, 23.5), 1.4, WOOD_DK, mw, h=0.8); bar(B, (14, -1.2, 2), (2, -1.2, 23.5), 1.4, WOOD_DK, mw, h=0.8)

@model
def lib_wall_frame_ob3():
    B = Builder(); mp, mw = B.mat(mat3("plaster")), B.mat(mat3("wood")); frame_wall(B, mp, mw); B.finish("lib_wall_frame_ob3", ao=0.3)
@model
def lib_wall_doorway_ob3():
    B = Builder(); mp, mw = B.mat(mat3("plaster")), B.mat(mat3("wood")); frame_wall(B, mp, mw, (-6, 6, 0, 21)); B.finish("lib_wall_doorway_ob3", ao=0.3)
@model
def lib_wall_windowed_ob3():
    B = Builder(); mp, mw = B.mat(mat3("plaster")), B.mat(mat3("wood")); frame_wall(B, mp, mw, (-6, 6, 10, 20), glass=True); B.finish("lib_wall_windowed_ob3", ao=0.3)

@model
def lib_wall_stone_ob3():
    rnd = random.Random(SEED3 + 14); B = Builder(); ms = B.mat(mat3("stone"))
    B.box((0, 0, 12), (30, 3.4, 24), W1, ms, bevel=0.5)
    for s in (-1, 1):
        for k in range(5): B.box((s * (14.6 - (k % 2) * 0.8), 0, 2.4 + k * 4.8), (3.6 + (k % 2) * 1.6, 4.0, 4.6), W9, ms)   # quoins
    for k in range(8): B.box((-14 + k * 4 + rnd.uniform(-0.2, 0.2), 0, 25), (3.9, 4.2, 2.0), (0.9, 0.88, 0.84, 1), ms)    # coping
    B.finish("lib_wall_stone_ob3", ao=0.35)

@model
def lib_wall_brick_ob3():
    B = Builder(); mb, ms = B.mat(mat3("brick")), B.mat(mat3("stone"))
    B.box((0, 0, 12.5), (32, 3.4, 23), W1, mb, bevel=0.5)
    B.box((0, 0, 1.0), (32, 4.0, 2.0), W9, ms); B.box((0, 0, 25), (32, 4.2, 2.0), W9, ms)
    for k in range(4): B.box((-12 + k * 8, -1.8, 13), (0.6, 0.4, 20), (0.85, 0.8, 0.72, 1), mb)   # pilaster lines
    B.finish("lib_wall_brick_ob3", ao=0.3)

@model
def lib_column_ob3():
    B = Builder(); ms = B.mat(mat3("stone"))
    B.box((0, 0, 1), (5, 5, 2), W9, ms); B.box((0, 0, 2.4), (4.2, 4.2, 0.8), W1, ms)
    B.cyl((0, 0, 2.8), 1.7, 1.5, 20.4, 10, W1, ms)
    B.box((0, 0, 23.6), (4.2, 4.2, 0.8), W1, ms); B.box((0, 0, 25), (5, 5, 2), W9, ms)
    B.finish("lib_column_ob3", ao=0.3)

@model
def lib_beam_ob3():
    B = Builder(); mw = B.mat(mat3("wood"))
    B.box((0, 0, 1.5), (32, 3, 3), W9, mw, bevel=0.5)
    bolts(B, [(x, -1.6, 1.5) for x in (-12, 0, 12)], mw, r=0.4, col=IRON_DK)
    B.finish("lib_beam_ob3", ao=0.2)

# ---- OPENINGS -------------------------------------------------------------------------------------------------------------
@model
def lib_arch_ob3():
    B = Builder(); ms = B.mat(mat3("stone"))
    for s in (-1, 1):
        B.box((s * 12, 0, 13), (8, 4, 26), W1, ms, bevel=0.5)
        B.box((s * 12, 0, 1), (9, 4.6, 2), W9, ms)
    B.box((0, 0, 24), (16, 4, 4), W1, ms)
    for k in range(7):                                                            # the voussoirs: a round head over the opening
        a = math.pi * k / 6
        x, z = -math.cos(a) * 7.2, 14 + math.sin(a) * 7.2
        B.box((x, 0, z), (2.6, 4.4, 2.2), W9 if k % 2 else W1, ms, rot=0)
    for x in (-5.5, 5.5): B.box((x, 0, 19.5), (5, 4, 6), W1, ms)                   # the spandrels
    B.box((0, -2.3, 21.4), (2.6, 0.6, 2.6), (0.95, 0.93, 0.88, 1), ms)              # keystone face
    B.finish("lib_arch_ob3", ao=0.35)

@model
def lib_door_ob3():
    B = Builder(); mw, mm = B.mat(mat3("wood")), B.mat(mat3("metal"))
    for x in (-6.1, 6.1): B.box((x, 0, 10.5), (1.0, 3.0, 21), WOOD_DK, mw)
    B.box((0, 0, 20.6), (13.2, 3.0, 1.0), WOOD_DK, mw)
    # the leaf, hinged at the left, swung 70 degrees outward (toward the front)
    a = math.radians(-70)
    hx0, hy0 = -5.5, -0.6
    cx, cy = hx0 + math.cos(a) * 5.5, hy0 + math.sin(a) * 5.5
    for k in range(4):
        off = -4.1 + k * 2.75
        B.box((hx0 + math.cos(a) * (5.5 + off), hy0 + math.sin(a) * (5.5 + off), 10), (2.6, 1.0, 19.6), W1 if k % 2 else W9, mw, rot=a)
    for z in (4, 16): B.box((cx, cy - 0.6, z), (10.5, 0.4, 1.0), IRON_DK, mm, rot=a)
    B.box((hx0 + math.cos(a) * 9.6, hy0 + math.sin(a) * 9.6 - 0.8, 10), (0.8, 0.8, 0.8), IRON_DK, mm)
    B.finish("lib_door_ob3", ao=0.3)

@model
def lib_window_ob3():
    B = Builder(); mw = B.mat(mat3("wood"))
    B.box((0, 0, 5.5), (10, 0.4, 9), GLASS, mw)
    for x in (-5.4, 5.4): B.box((x, 0, 5.5), (1.2, 2.6, 11), WOOD_DK, mw)
    for z in (0.6, 10.4): B.box((0, -0.2, z), (12, 3.0, 1.2), WOOD_DK, mw)
    B.box((0, 0, 5.5), (0.6, 0.8, 9), WOOD_DK, mw); B.box((0, 0, 5.5), (10, 0.8, 0.6), WOOD_DK, mw)
    for s in (-1, 1):                                                              # open shutters
        B.box((s * 8.6, -1.0, 5.5), (5, 0.6, 9.6), CLOTH if s < 0 else CLOTH_DK, mw, rot=s * 0.35)
    B.finish("lib_window_ob3", ao=0.25)

# ---- STAIRS / RAILINGS ----------------------------------------------------------------------------------------------------
@model
def lib_stairs_ob3():
    B = Builder(); mw = B.mat(mat3("wood"))
    for i in range(8):                                                             # rises toward the front (-Y): 3.5 a step
        top = (i + 1) * 3.5
        y = 16 - 4 * i - 2
        B.box((0, y, top - 0.6), (14, 4.2, 1.2), W1, mw)                            # tread
        B.box((0, y + 1.6, top / 2 - 0.6), (13.6, 0.8, top - 1.2), W9, mw)          # riser / fill
    for s in (-1, 1):
        for i in range(8):
            top = (i + 1) * 3.5
            B.box((s * 7.4, 16 - 4 * i - 2, top / 2), (1.2, 4.0, top), WOOD_DK, mw)  # stringers
    B.finish("lib_stairs_ob3", ao=0.4)

@model
def lib_railing_ob3():
    B = Builder(); mw = B.mat(mat3("wood"))
    for x in (-15, 0, 15): B.box((x, 0, 5.5), (1.8, 1.8, 11), WOOD_DK, mw)
    B.box((0, 0, 10.4), (32, 2.0, 1.2), W9, mw); B.box((0, 0, 1.6), (32, 1.4, 1.0), W9, mw)
    for k in range(10):
        x = -13.5 + k * 3
        if abs(x) > 1.2: B.box((x, 0, 6), (0.8, 0.8, 8.4), W1, mw)
    B.finish("lib_railing_ob3", ao=0.25)

# ---- ROOF -----------------------------------------------------------------------------------------------------------------
@model
def lib_roof_panel_ob3():
    B = Builder(); msh, mw = B.mat(mat3("shingle")), B.mat(mat3("wood"))
    B.box((0, 0, 0.5), (32, 32, 1.0), WOOD_DK, mw)
    for k in range(8):                                                              # overlapping shingle courses, the low edge at +Y
        y = 14 - k * 4
        B.box((0, y, 1.2 + (k % 2) * 0.1), (32, 4.6, 0.8), W1 if k % 2 else W9, msh, uvmode="top")
    for s in (-1, 1): B.box((s * 15.6, 0, 1.4), (0.8, 32, 1.0), WOOD_DK, mw)
    B.finish("lib_roof_panel_ob3", ao=0.15)

def roof_tri(name, pts):
    B = Builder(); msh = B.mat(mat3("shingle"))
    tri_prism(B, pts, 0.0, 2.0, W1, msh)
    B.finish(name, ao=0.15)
@model
def lib_roof_tri_l_ob3(): roof_tri("lib_roof_tri_l_ob3", [(-16, 16), (16, 16), (16, -16)])
@model
def lib_roof_tri_r_ob3(): roof_tri("lib_roof_tri_r_ob3", [(-16, 16), (16, 16), (-16, -16)])

@model
def lib_gable_ob3():
    B = Builder(); mw = B.mat(mat3("wood"))
    pts = [(-16, 0), (16, 0), (0, 16)]
    # the triangle stands in X-Z (thickness along Y): its points' second value is the height
    uv = [(p[0] / 32, p[1] / 32) for p in pts]
    for yy in (-1.5, 1.5):
        q = [(p[0], yy, p[1]) for p in pts]
        B.quad(q, W9, mw, uvs=uv); B.quad(list(reversed(q)), W9, mw, uvs=list(reversed(uv)))
    for k in range(3):
        a, b = pts[k], pts[(k + 1) % 3]
        dquad(B, [(a[0], -1.5, a[1]), (b[0], -1.5, b[1]), (b[0], 1.5, b[1]), (a[0], 1.5, a[1])], WOOD_DK, mw)
    for k in range(5): B.box((-8 + k * 4, -1.7, 2.2 + (2 - abs(k - 2)) * 1.4), (0.5, 0.4, 3 + (2 - abs(k - 2)) * 2.6), WOOD_DK, mw)
    B.cyl((0, -1.8, 9.5), 1.6, 1.6, 0.6, 8, SOOT, mw, rot=(math.pi / 2, 0))        # a round vent
    B.finish("lib_gable_ob3", ao=0.2)

@model
def lib_chimney_ob3():
    B = Builder(); mb, ms = B.mat(mat3("brick")), B.mat(mat3("stone"))
    B.box((0, 0, 9), (7, 7, 18), W1, mb, bevel=0.5)
    B.box((0, 0, 18.5), (8.2, 8.2, 1.4), W9, ms)
    B.cyl((-1.5, 0, 19), 1.2, 1.0, 2.4, 8, (0.7, 0.4, 0.3, 1), mb); B.cyl((1.6, 0.5, 19), 1.1, 0.9, 1.8, 8, (0.7, 0.4, 0.3, 1), mb)
    B.finish("lib_chimney_ob3", ao=0.3)

# ---- DETAIL ---------------------------------------------------------------------------------------------------------------
@model
def lib_table_ob3():
    B = Builder(); mw = B.mat(mat3("wood"))
    for k in range(3): B.box((0, -3.3 + k * 3.3, 7.4), (18, 3.2, 1.2), W1 if k % 2 else W9, mw)
    for s in (-1, 1):
        bar(B, (s * 7, -4, 0), (s * 7, 0, 7), 1.0, WOOD_DK, mw); bar(B, (s * 7, 4, 0), (s * 7, 0, 7), 1.0, WOOD_DK, mw)
    B.box((0, 0, 2.5), (14, 1.0, 1.0), WOOD_DK, mw)
    B.cyl((4, -1, 8), 0.9, 0.8, 1.6, 8, (0.9, 0.88, 0.8, 1), mw); B.box((-4, 1, 8.3), (4, 3, 0.4), CLOTH, mw)
    B.finish("lib_table_ob3", ao=0.3)

@model
def lib_chair_ob3():
    B = Builder(); mw = B.mat(mat3("wood"))
    B.box((0, 0, 5), (5.6, 5.6, 0.8), W1, mw)
    for x in (-2.4, 2.4):
        for y in (-2.4, 2.4): B.box((x, y, 2.4), (0.8, 0.8, 4.8), WOOD_DK, mw)
    for x in (-2.4, 2.4): B.box((x, 2.4, 8), (0.8, 0.8, 6), WOOD_DK, mw)
    for z in (7.4, 10.2): B.box((0, 2.4, z), (5.2, 0.6, 1.0), W9, mw)
    B.finish("lib_chair_ob3", ao=0.3)

@model
def lib_shelf_ob3():
    rnd = random.Random(SEED3 + 30); B = Builder(); mw = B.mat(mat3("wood"))
    for z in (5, 11): B.box((0, 0.5, z), (14, 3.2, 0.8), W1, mw)
    for x in (-6, 6):
        for z in (5, 11): bar(B, (x, 1.8, z - 2.5), (x, -0.8, z - 0.4), 0.6, WOOD_DK, mw)
    for k in range(5):
        c = (CLOTH, GLASS, WHITE, COPPER, LEAF)[k]
        B.cyl((-5 + k * 2.4, 0.4, 5.4 + (k % 2) * 6), 0.8, 0.7, 1.6 + rnd.uniform(0, 1.2), 8, c, mw)
    B.finish("lib_shelf_ob3", ao=0.25)

@model
def lib_planter_ob3():
    rnd = random.Random(SEED3 + 31); B = Builder(); mw = B.mat(mat3("wood"))
    B.box((0, 0, 2.2), (14, 5, 4.4), W9, mw)
    B.box((0, 0, 4.3), (13, 4, 0.4), (0.35, 0.25, 0.18, 1), mw)
    for k in range(7):
        c = (BERRY, hx("#E0B040"), WHITE, hx("#C060A0"))[k % 4]
        x = -5.5 + k * 1.85 + rnd.uniform(-0.3, 0.3)
        B.cyl((x, 0, 4.4), 0.25, 0.2, 1.6, 4, LEAF_DK, mw)
        B.blob((x, rnd.uniform(-0.8, 0.8), 5.6), (1.0, 1.0, 0.8), 1, 1.0, c, mw, rnd, amp=0.2)
        B.blob((x + 0.6, 0.9, 4.6), (0.8, 0.8, 0.6), 1, 1.0, LEAF, mw, rnd, amp=0.2)
    B.finish("lib_planter_ob3", ao=0.3)

@model
def lib_awning_ob3():
    B = Builder(); mw = B.mat(mat3("wood"))
    # striped canvas from the wall (+Y, high) to the front (-Y, low), a scalloped edge, two rods
    n = 8
    for k in range(n):
        x0, x1 = -12 + k * 3, -12 + (k + 1) * 3
        c = CLOTH if k % 2 else WHITE
        dquad(B, [(x0, 5, 5), (x1, 5, 5), (x1, -5, 2.2), (x0, -5, 2.2)], c, mw)
        dquad(B, [(x0, -5, 2.2), (x1, -5, 2.2), ((x0 + x1) / 2, -5, 0.8)], c, mw)
    for s in (-1, 1): bar(B, (s * 11.5, 5, 0.6), (s * 11.5, -5, 2.0), 0.5, IRON_DK, mw)
    B.box((0, 5, 5), (24.4, 0.8, 0.8), WOOD_DK, mw)
    B.finish("lib_awning_ob3", ao=0.15, bounce=0.05)

# ---- the gathering nodes' looks -------------------------------------------------------------------------------------------
def mark(name, r, z):
    B = Builder(); mw = B.mat(mat3("wood"))
    B.cyl((0, 0, z), r, r * 0.97, 1.6, 12, CLOTH, mw, cap=False)                 # the red felling ribbon round the trunk
    B.box((0.6, -r - 0.2, z - 1.4), (0.9, 0.3, 2.8), CLOTH_DK, mw, rot=0.2)       # its two tails
    B.box((-0.4, -r - 0.2, z - 1.8), (0.9, 0.3, 3.2), CLOTH, mw, rot=-0.15)
    B.box((0, -r * 0.96, z + 3.2), (r * 0.9, 0.3, 2.0), (0.95, 0.95, 0.9, 1), mw)  # the painted blaze above it
    B.finish(name, ao=0.1, bounce=0.1)
@model
def lib_mark_oak_ob3(): mark("lib_mark_oak_ob3", 2.95, 8.0)
@model
def lib_mark_pine_ob3(): mark("lib_mark_pine_ob3", 2.0, 7.0)

@model
def lib_ore_rock_ob3():
    rnd = random.Random(SEED3 + 40); B = Builder(); ms, mm = B.mat(mat3("stone")), B.mat(mat3("metal"))
    for (x, y, r, h) in ((0, 0, 8.5, 9), (6.5, 3, 5.2, 6), (-5.5, 4.5, 4.6, 5), (3, -5, 3.6, 3.5)):
        B.blob((x, y, 0), (r, r * 0.9, h), 2 if r > 8 else 1, 1.0, (0.62, 0.56, 0.5, 1), ms, rnd, amp=0.16, smooth=False)
    for k in range(9):                                                             # rust-red veins across the faces
        a = rnd.uniform(0, math.tau); z = rnd.uniform(2.5, 9.5)
        r = 8.2 * math.cos((z - 3) / 12)
        bar(B, (math.cos(a) * r, math.sin(a) * r, z), (math.cos(a + 0.5) * r, math.sin(a + 0.5) * r, z + rnd.uniform(-2.5, 2.5)), 0.9, RUST, mm, h=0.6)
    for k in range(10):                                                            # glinting nuggets
        a = rnd.uniform(0, math.tau); z = rnd.uniform(2, 10); r = 8.0 * math.cos((z - 3) / 12)
        B.box((math.cos(a) * r, math.sin(a) * r, z), (1.1, 1.1, 0.9), COPPER if k % 3 else hx("#E8C060"), mm, rot=a)
    B.finish("lib_ore_rock_ob3", ao=0.45)

def vein(name, kind, seed):
    rnd = random.Random(seed); B = Builder(); ms = B.mat(mat3("stone")); mg = B.mat(material("ob3_mat_glass_" + kind))
    C = CRYSTALS[kind]
    for (x, y, r, h) in ((0, 0, 8, 8), (5.5, -2, 4.6, 5.5), (-5, 3, 4.2, 4.5)):
        B.blob((x, y, 0), (r, r * 0.9, h), 2, 1.0, (0.36, 0.34, 0.36, 1), ms, rnd, amp=0.18, smooth=False)
    for k in range(11):                                                            # crystal clusters breaking out at angles
        a = rnd.uniform(0, math.tau); z = rnd.uniform(3, 10); r = 6.4 * math.cos((z - 3) / 12)
        L = rnd.uniform(3, 6.5)
        B.cyl((math.cos(a) * r, math.sin(a) * r, z), rnd.uniform(0.8, 1.4), 0.08, L, 5, C, mg, rot=(math.sin(a) * 0.9, -math.cos(a) * 0.9))
    for k in range(4): B.cyl((rnd.uniform(-2, 2), rnd.uniform(-2, 2), 8), 1.0, 0.06, rnd.uniform(4, 7), 5, C, mg, rot=(rnd.uniform(-0.4, 0.4), rnd.uniform(-0.4, 0.4)))
    B.finish(name, ao=0.4, bounce=0.15)
@model
def lib_vein_diamond_ob3(): vein("lib_vein_diamond_ob3", "diamond", SEED3 + 41)
@model
def lib_vein_emerald_ob3(): vein("lib_vein_emerald_ob3", "emerald", SEED3 + 42)
@model
def lib_vein_star_ob3(): vein("lib_vein_star_ob3", "star", SEED3 + 43)

manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_ob3.py", "seed": SEED3,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    TEX.clear()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_ob3_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
