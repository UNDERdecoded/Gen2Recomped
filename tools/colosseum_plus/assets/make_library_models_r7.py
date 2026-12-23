# COLOSSEUM+ asset library (RAYQUAZA round 7): ORIGINAL models for chapter E14 "The Glass Labyrinth" / LQ18 MEWTWO
# (COLOSSEUM_PLUS.md 3.5 E14, 8 LQ18, 9 #24, 31.18). Built headless from code (no disc data; seeded, so a run rebuilds the
# same files); light / AO baked into vertex colours; the glass parts are TRANSLUCENT materials (glTF alphaMode BLEND -
# plus/PlusModelImport draws them as the disc's XLU parts). Each glb packed by pack_glb.py under the 64 KB limit.
#   THE GLASS FLATS (R14) - desert where lightning fused the sand into glass:
#   * lib_gl_fulgurite   lightning glass: branching, knobbly tubes of fused sand standing out of a scorched crust
#   * lib_gl_shards      a shard field: thin glass sheets and splinters tilted out of the sand
#   * lib_gl_spire       a glass spire: a cluster of tall six-sided crystals leaning out of a fused-sand foot
#   * lib_gl_tent        the retrieval team's field tent: dark canvas on steel poles, guy lines, the Collector's mark
#   * lib_gl_console     the tracker's field console: a rugged terminal on legs, a lit screen, a radar dish, an antenna
#   * lib_gl_crates      the team's supply crates: steel-cornered cases, a strapped stack, the mark stencilled
#   THE GLASS LABYRINTH (5 rooms) - Mewtwo's power raised the glass into walls:
#   * lib_gl_wall        a maze wall: a thick slab of fused glass (48 long) with a broken, jagged crest and a sand foot
#   * lib_gl_mirror      a mirror pane: a silvered glass sheet (40 wide) in a frame of dark fused glass with crystal knobs
#   * lib_gl_arch        a doorway arch: two leaning crystal piers meeting over the way, a fused lintel (60 wide)
#   * lib_gl_lens        the STORM LENS: a great disc of clear glass in a fused-stone cradle (the light puzzles' source)
#   * lib_gl_statue      a glass statue: a twisted crystal figure on a six-sided plinth (the prism court's trial)
#   * lib_gl_dais        the heart's dais: a six-sided stepped platform of fused glass over sand stone
#   * lib_gl_cage        Captain VANE's PSI CAGE: six steel posts with emitter heads round a violet field, cables, a
#                        generator box (it holds MEWTWO until the battle)
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y (faces the field camera at f 0).
# Run (TEMP / config on a scratch drive, see the kit's run_blender.ps1):
#   blender.exe -b --factory-startup --python make_library_models_r7.py -- <outdir> [name,name,...]
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])   # PAL, hx, reset, tex_*, material, Builder, export, model, MODELS, OUT, ONLY
MODELS.clear()
SEED7 = 707

GLASS, GLASS_LT, GLASS_DK = hx("#BFE4EA"), hx("#E8FAFC"), hx("#6F9EA8")
SMOKE, SMOKE_DK = hx("#7C8C96"), hx("#3E4A52")
SILVER, SILVER_DK = hx("#D6E2EA"), hx("#8A9AA6")
FUSED, FUSED_DK, FUSED_LT = hx("#9C8A70"), hx("#5E5244"), hx("#C8B490")
SAND, SAND_DK = hx("#DCC59A"), hx("#B49A70")
SCORCH = hx("#4A4038")
STEEL, STEEL_DK, STEEL_LT = hx("#5A5E64"), hx("#30343A"), hx("#868C92")
CANVAS, CANVAS_DK = hx("#4C4E52"), hx("#33353A")
VIOLET, VIOLET_LT, GOLD = hx("#5E3880"), hx("#B07CE0"), hx("#D8A840")
SCREEN, LAMP, RED = hx("#58E0C8"), hx("#FFE6A8"), hx("#B83A2E")


def bar(B, a, b, w, color, mi):
    """a square bar from point a to point b, w thick"""
    a, b = Vector(a), Vector(b)
    d = b - a
    L = d.length
    if L < 1e-4: return
    faces = B.box((0, 0, 0), (w, w, L), color, mi)
    q = Vector((0, 0, 1)).rotation_difference(d.normalized())
    mid = (a + b) / 2
    for v in {v for f in faces for v in f.verts}:
        v.co = q @ v.co + mid


def crystal(B, base, r, h, tilt, yaw, color, mi, tip=0.32, seg=6):
    """a six-sided crystal: a prism of radius r and height h with a pointed tip, leaning `tilt` toward `yaw` (radians)"""
    bx, by, bz = base
    body = B.cyl((0, 0, 0), r, r * 0.92, h * (1 - tip), seg, color, mi)
    top = B.cyl((0, 0, h * (1 - tip)), r * 0.92, 0.0, h * tip, seg, color, mi, cap=False)
    ct, st, cy, sy = math.cos(tilt), math.sin(tilt), math.cos(yaw), math.sin(yaw)
    for v in {v for f in body + top for v in f.verts}:
        x, y, z = v.co.x, v.co.y, v.co.z
        # lean about the axis perpendicular to yaw
        x1, z1 = x * ct + z * st, -x * st + z * ct
        x2, y2 = x1 * cy - y * sy, x1 * sy + y * cy
        v.co = Vector((bx + x2, by + y2, bz + z1))


def crust(B, c, rx, ry, h, color, mi, rnd, n=7):
    """a low lumpy crust of fused sand (a few squashed blobs)"""
    for k in range(n):
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(0, 0.7)
        B.blob((c[0] + math.cos(a) * rx * d, c[1] + math.sin(a) * ry * d, c[2]), (rx * rnd.uniform(0.3, 0.5), ry * rnd.uniform(0.3, 0.5), h),
               2, 0.6, color, mi, rnd, amp=0.3)


def mark(B, c, r, mi, face="-y"):
    """the COLLECTOR's mark (the retrieval team serves him): a gold ring round a violet cut gem"""
    cx, cy, cz = c
    s = -1 if face == "-y" else 1
    B.cyl((cx, cy, cz), r, r, 0.5, 12, GOLD, mi, rot=(math.pi / 2, 0))
    B.cyl((cx, cy + s * 0.35, cz), r * 0.72, r * 0.72, 0.5, 12, CANVAS_DK, mi, rot=(math.pi / 2, 0))
    y = cy + s * 0.7
    pts = [(cx, y, cz + r * 0.6), (cx + r * 0.42, y, cz), (cx, y, cz - r * 0.6), (cx - r * 0.42, y, cz)]
    B.quad(pts if s < 0 else list(reversed(pts)), VIOLET, mi)


# ---------------------------------------------------------------------------------------------- THE GLASS FLATS
@model
def lib_gl_fulgurite():
    rnd = random.Random(SEED7 + 1)
    B = Builder(); mi = B.mat(material("gl_fulg_vc")); mg = B.mat(material("gl_fulg_glass", alpha=0.82))
    crust(B, (0, 0, 0), 14, 12, 2.4, SCORCH, mi, rnd, n=3)
    crust(B, (0, 0, 0.6), 10, 9, 2.0, FUSED_DK, mi, rnd, n=2)

    def branch(p, d, L, r, depth):
        if depth > 1 or r < 0.6: return
        n = 3
        for k in range(n):
            q = p + d * (L / n)
            q += Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-0.3, 0.3))) * (L * 0.08)
            bar(B, tuple(p), tuple(q), r * 2.0, FUSED if depth == 0 else FUSED_LT, mi)
            B.box(tuple(q), (r * 2.6, r * 2.6, r * 2.0), FUSED_DK, mi, rot=rnd.uniform(0, 1.5))
            if rnd.random() < 0.4:
                nd = (d + Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(0, 0.6)))).normalized()
                branch(q, nd, L * 0.55, r * 0.6, depth + 1)
            p = q
        # a glassy bead at each tip
        crystal(B, tuple(p), r * 1.3, r * 4.0, rnd.uniform(0, 0.4), rnd.uniform(0, 6), GLASS_DK, mg, tip=0.5)

    for k in range(3):
        a = k * math.tau / 3 + rnd.uniform(-0.4, 0.4)
        base = Vector((math.cos(a) * 4, math.sin(a) * 4, 1.0))
        d = Vector((math.cos(a) * 0.35, math.sin(a) * 0.35, 1)).normalized()
        branch(base, d, rnd.uniform(18, 30), rnd.uniform(1.4, 2.0), 0)
    B.finish("lib_gl_fulgurite", ao=0.4, top=0.3)


@model
def lib_gl_shards():
    rnd = random.Random(SEED7 + 2)
    B = Builder(); mi = B.mat(material("gl_shards_vc")); mg = B.mat(material("gl_shards_glass", alpha=0.6))
    crust(B, (0, 0, 0), 16, 12, 1.6, SAND_DK, mi, rnd, n=6)
    for k in range(11):
        x, y = rnd.uniform(-13, 13), rnd.uniform(-10, 10)
        w, h = rnd.uniform(3, 8), rnd.uniform(4, 13)
        a = rnd.uniform(0, math.tau)
        lean = rnd.uniform(-0.6, 0.6)
        ca, sa = math.cos(a), math.sin(a)
        top = (x + ca * lean * h * 0.4, y + sa * lean * h * 0.4, h)
        p0 = (x - sa * w / 2, y + ca * w / 2, 0.4)
        p1 = (x + sa * w / 2, y - ca * w / 2, 0.4)
        p2 = (top[0] + sa * w * 0.12, top[1] - ca * w * 0.12, top[2])
        p3 = (top[0] - sa * w * 0.2, top[1] + ca * w * 0.2, top[2] * 0.86)
        col = (GLASS, GLASS_LT, SMOKE, GLASS_DK)[k % 4]
        B.quad([p0, p1, p2, p3], col, mg)
        B.quad([p3, p2, p1, p0], col, mg)
    # splinters lying flat
    for k in range(8):
        x, y = rnd.uniform(-14, 14), rnd.uniform(-11, 11)
        a = rnd.uniform(0, math.tau)
        L = rnd.uniform(3, 7)
        B.quad([(x, y, 0.5), (x + math.cos(a) * L, y + math.sin(a) * L, 0.6), (x + math.cos(a + 0.4) * L * 0.6, y + math.sin(a + 0.4) * L * 0.6, 1.4), (x, y, 0.8)], GLASS_LT, mg)
    B.finish("lib_gl_shards", ao=0.3, top=0.35)


@model
def lib_gl_spire():
    rnd = random.Random(SEED7 + 3)
    B = Builder(); mi = B.mat(material("gl_spire_vc")); mg = B.mat(material("gl_spire_glass", alpha=0.72))
    crust(B, (0, 0, 0), 22, 20, 4.0, FUSED, mi, rnd, n=8)
    crust(B, (0, 0, 1.5), 16, 14, 3.0, FUSED_DK, mi, rnd, n=6)
    crystal(B, (0, 0, 1), 7.5, 78, 0.05, 0.3, GLASS, mg, tip=0.24)
    for k in range(7):
        a = k * math.tau / 7 + rnd.uniform(-0.3, 0.3)
        d = rnd.uniform(5, 13)
        crystal(B, (math.cos(a) * d, math.sin(a) * d, 0.5), rnd.uniform(2.6, 5.0), rnd.uniform(22, 50), rnd.uniform(0.18, 0.45), a,
                (GLASS_LT, GLASS, GLASS_DK, SMOKE)[k % 4], mg, tip=rnd.uniform(0.2, 0.34))
    B.finish("lib_gl_spire", ao=0.3, top=0.35)


@model
def lib_gl_tent():
    rnd = random.Random(SEED7 + 4)
    B = Builder(); mi = B.mat(material("gl_tent_vc"))
    W, D, H = 34.0, 28.0, 22.0
    # floor sheet, the ridge, two slopes, the back and the front flaps (open)
    B.box((0, 0, 0.3), (W + 4, D + 4, 0.6), CANVAS_DK, mi)
    for s in (-1, 1):
        B.quad([(s * W / 2, -D / 2, 0.6), (s * W / 2, D / 2, 0.6), (0, D / 2, H), (0, -D / 2, H)][::(1 if s < 0 else -1)], CANVAS, mi)
        B.quad([(s * W / 2, -D / 2, 0.6), (s * W / 2, D / 2, 0.6), (0, D / 2, H), (0, -D / 2, H)][::(-1 if s < 0 else 1)], CANVAS_DK, mi)
    for tri in ([(-W / 2, D / 2, 0.6), (W / 2, D / 2, 0.6), (0, D / 2, H)], [(0, D / 2, H), (W / 2, D / 2, 0.6), (-W / 2, D / 2, 0.6)]):
        B.tag([B.bm.faces.new([B.bm.verts.new(p) for p in tri])], CANVAS, mi)
    # front flaps tied back
    for s in (-1, 1):
        B.quad([(s * 2, -D / 2, 0.6), (s * W / 2.4, -D / 2 - 3, 0.6), (s * W / 5, -D / 2 - 1, H * 0.6), (s * 1, -D / 2, H * 0.95)], CANVAS_DK, mi)
    # poles, ridge bar, guy lines and pegs
    for y in (-D / 2 - 1, D / 2 + 1):
        bar(B, (0, y, 0), (0, y, H + 3), 1.2, STEEL, mi)
    bar(B, (0, -D / 2 - 1, H + 1), (0, D / 2 + 1, H + 1), 1.0, STEEL_LT, mi)
    for (x, y) in ((-W / 2 - 8, -D / 2 - 6), (W / 2 + 8, -D / 2 - 6), (-W / 2 - 8, D / 2 + 6), (W / 2 + 8, D / 2 + 6)):
        bar(B, (x, y, 0.5), (0, -D / 2 - 1 if y < 0 else D / 2 + 1, H + 2), 0.35, SAND_DK, mi)
        B.box((x, y, 1), (1.2, 1.2, 2), STEEL_DK, mi)
    # the mark on both slopes' ends (front gable) and a lamp
    mark(B, (0, -D / 2 - 0.5, H * 0.58), 3.0, mi)
    B.box((W / 2 - 4, -D / 2 - 2, 2), (5, 4, 4), STEEL_DK, mi, bevel=0.3)
    B.box((W / 2 - 4, -D / 2 - 2, 4.6), (2, 2, 1.2), LAMP, mi)
    B.finish("lib_gl_tent", ao=0.4, top=0.25)


@model
def lib_gl_console():
    B = Builder(); mi = B.mat(material("gl_console_vc"))
    for (x, y) in ((-7, -4), (7, -4), (-7, 4), (7, 4)):
        bar(B, (x * 1.2, y * 1.3, 0), (x * 0.8, y * 0.8, 14), 1.0, STEEL_DK, mi)
    B.box((0, 0, 15), (18, 11, 3), STEEL, mi, bevel=0.4)
    B.box((0, 1, 22), (17, 3, 12), STEEL_DK, mi, bevel=0.4)
    B.box((0, -0.6, 22.6), (14, 0.4, 9), SCREEN, mi)
    for k in range(5):
        B.box((-6 + k * 3, -3, 16.8), (2, 2, 0.8), (GOLD, RED, LAMP, SCREEN, STEEL_LT)[k], mi)
    # radar dish on a mast and a whip antenna
    bar(B, (7, 3, 28), (7, 3, 40), 1.0, STEEL, mi)
    B.cyl((7, 3, 40), 6.5, 1.0, 3.5, 10, STEEL_LT, mi, rot=(0.9, 0))
    bar(B, (-7, 3, 28), (-8, 4, 52), 0.4, STEEL_LT, mi)
    B.box((-8, 4, 52.5), (1, 1, 1), RED, mi)
    mark(B, (0, 2.6, 24), 2.2, mi, face="+y")
    # a cable to a battery case on the sand
    B.box((14, 6, 2.5), (8, 6, 5), STEEL_DK, mi, bevel=0.4)
    bar(B, (8, 3, 15), (14, 6, 5), 0.6, CANVAS_DK, mi)
    B.finish("lib_gl_console", ao=0.4, top=0.25)


@model
def lib_gl_crates():
    rnd = random.Random(SEED7 + 6)
    B = Builder(); mi = B.mat(material("gl_crates_vc"))
    for (x, y, z, w, d, h) in ((-6, 0, 0, 14, 12, 10), (8, 1, 0, 12, 11, 9), (-2, 0, 10, 12, 10, 8), (9, -8, 0, 8, 7, 6)):
        B.box((x, y, z + h / 2), (w, d, h), CANVAS_DK, mi, bevel=0.5)
        for cx in (-1, 1):
            for cz in (0, 1):
                B.box((x + cx * (w / 2 - 0.6), y - d / 2 - 0.1, z + 0.6 + cz * (h - 1.2)), (1.6, 0.6, 1.6), STEEL_LT, mi)
        B.box((x, y - d / 2 - 0.2, z + h * 0.55), (w * 0.35, 0.3, h * 0.2), GOLD, mi)
    # straps over the stack
    for x in (-8, -1):
        B.box((x, 0, 18.2), (1.2, 11, 0.4), SAND_DK, mi)
    mark(B, (-2, -5.4, 14), 2.0, mi)
    B.finish("lib_gl_crates", ao=0.45, top=0.25)


# ---------------------------------------------------------------------------------------------- THE GLASS LABYRINTH
@model
def lib_gl_wall():
    """a maze wall, 48 long (x) x 6 thick (y) x ~44 high: fused glass with a broken crest, streaks, a sand foot"""
    rnd = random.Random(SEED7 + 7)
    B = Builder(); mi = B.mat(material("gl_wall_vc")); mg = B.mat(material("gl_wall_glass", alpha=0.78))
    L, T = 48.0, 6.0
    n = 8
    tops = [44 + rnd.uniform(-7, 5) for _ in range(n + 1)]
    for k in range(n):
        x0, x1 = -L / 2 + k * L / n, -L / 2 + (k + 1) * L / n
        h0, h1 = tops[k], tops[k + 1]
        c = (GLASS, GLASS_DK, GLASS, SMOKE)[k % 4]
        for s in (-1, 1):
            y = s * T / 2 * (0.8 + 0.2 * math.sin(k))
            pts = [(x0, y, 3), (x1, y, 3), (x1, y * 0.7, h1), (x0, y * 0.7, h0)]
            B.quad(pts if s < 0 else pts[::-1], c, mg)
        # the crest (a sloped, cracked top)
        B.quad([(x0, -T / 2 * 0.7, tops[k]), (x1, -T / 2 * 0.7, tops[k + 1]), (x1, T / 2 * 0.7, tops[k + 1] - 1.5), (x0, T / 2 * 0.7, tops[k] - 1.5)], GLASS_LT, mg)
    for s in (-1, 1):   # the ends
        x = s * L / 2
        B.quad([(x, -T / 2, 3), (x, T / 2, 3), (x, T / 2 * 0.7, tops[0 if s < 0 else n] - 1.5), (x, -T / 2 * 0.7, tops[0 if s < 0 else n])][::(1 if s > 0 else -1)], GLASS_DK, mg)
    # crystal teeth on the crest
    for k in range(5):
        x = rnd.uniform(-L / 2 + 4, L / 2 - 4)
        crystal(B, (x, rnd.uniform(-1, 1), tops[int((x + L / 2) / L * n)] - 3), rnd.uniform(1.2, 2.4), rnd.uniform(6, 14), rnd.uniform(0.1, 0.5), rnd.uniform(0, math.tau), GLASS_LT, mg)
    # the sand foot (opaque) and fused streaks inside
    B.box((0, 0, 1.6), (L + 2, T + 4, 3.2), FUSED, mi, bevel=0.8)
    for k in range(6):
        x = rnd.uniform(-L / 2 + 3, L / 2 - 3)
        bar(B, (x, 0, 4), (x + rnd.uniform(-6, 6), 0, rnd.uniform(18, 36)), 0.7, FUSED_LT, mi)
    B.finish("lib_gl_wall", ao=0.25, top=0.3)


@model
def lib_gl_mirror():
    """a mirror pane, 40 wide x 46 high: a silvered (part see-through) sheet in a dark fused-glass frame with knobs"""
    rnd = random.Random(SEED7 + 8)
    B = Builder(); mi = B.mat(material("gl_mirror_vc")); ms = B.mat(material("gl_mirror_silver", alpha=0.34))
    W, H = 40.0, 46.0
    B.quad([(-W / 2 + 2, 0, 3), (W / 2 - 2, 0, 3), (W / 2 - 2, 0, H - 2), (-W / 2 + 2, 0, H - 2)], SILVER, ms)
    B.quad([(-W / 2 + 2, 0, H - 2), (W / 2 - 2, 0, H - 2), (W / 2 - 2, 0, 3), (-W / 2 + 2, 0, 3)], SILVER_DK, ms)
    # a faint sheen band across the face
    B.quad([(-W / 2 + 3, -0.3, 20), (-W / 2 + 13, -0.3, 30), (-W / 2 + 13, -0.3, 40), (-W / 2 + 3, -0.3, 30)], GLASS_LT, ms)
    # the frame: four fused-glass bars and knobs at the corners
    for (a, b) in (((-W / 2, 0, 2), (W / 2, 0, 2)), ((-W / 2, 0, H - 1), (W / 2, 0, H - 1)), ((-W / 2, 0, 2), (-W / 2, 0, H)), ((W / 2, 0, 2), (W / 2, 0, H))):
        bar(B, a, b, 3.0, SMOKE_DK, mi)
    for (x, z) in ((-W / 2, H), (W / 2, H), (-W / 2, 2), (W / 2, 2)):
        crystal(B, (x, 0, z - 1), 2.0, 7, 0.0, 0, GLASS_DK, mi)
    # the foot
    B.box((0, 0, 1), (W + 4, 8, 2), FUSED_DK, mi, bevel=0.5)
    B.finish("lib_gl_mirror", ao=0.2, top=0.3)


@model
def lib_gl_arch():
    """a doorway arch 60 wide x ~58 high: two leaning crystal piers and a fused lintel of glass"""
    rnd = random.Random(SEED7 + 9)
    B = Builder(); mi = B.mat(material("gl_arch_vc")); mg = B.mat(material("gl_arch_glass", alpha=0.75))
    for s in (-1, 1):
        x = s * 28
        crust(B, (x, 0, 0), 8, 6, 2.5, FUSED, mi, rnd, n=4)
        crystal(B, (x, 0, 0.5), 5.0, 50, 0.12, 0 if s < 0 else math.pi, GLASS, mg, tip=0.2)
        crystal(B, (x + s * 4, 2, 0.5), 3.0, 30, 0.3, 0 if s > 0 else math.pi, GLASS_DK, mg)
        crystal(B, (x - s * 2, -3, 0.5), 2.4, 22, 0.35, 1.2 * s, GLASS_LT, mg)
    # the lintel: a sagging band of fused glass with teeth hanging under it
    pts = [(-30 + k * 7.5, 0, 50 - 4 * math.sin(k / 8 * math.pi)) for k in range(9)]
    for k in range(8):
        a, b = pts[k], pts[k + 1]
        B.box(((a[0] + b[0]) / 2, 0, (a[2] + b[2]) / 2), (7.8, 6, 5), (SMOKE, GLASS_DK)[k % 2], mg)
        if k % 2 == 1:
            crystal(B, ((a[0] + b[0]) / 2, 0, (a[2] + b[2]) / 2 - 2.5), 1.4, 7, math.pi, 0, GLASS_LT, mg)
    B.finish("lib_gl_arch", ao=0.25, top=0.3)


@model
def lib_gl_lens():
    """the STORM LENS: a great disc of clear glass standing in a fused-stone cradle, lightning scars on the cradle"""
    rnd = random.Random(SEED7 + 10)
    B = Builder(); mi = B.mat(material("gl_lens_vc")); mg = B.mat(material("gl_lens_glass", alpha=0.55))
    B.box((0, 0, 3), (30, 14, 6), FUSED_DK, mi, bevel=1.2)
    for s in (-1, 1):
        B.box((s * 13, 0, 13), (5, 10, 18), FUSED, mi, bevel=1.0)
        B.box((s * 13, -5.2, 15), (1.2, 0.4, 12), SCORCH, mi)
    B.cyl((0, 2, 22), 13, 13, 3, 16, GLASS, mg, rot=(math.pi / 2, 0))
    B.cyl((0, 2.6, 22), 14.5, 14.5, 1.6, 16, SMOKE_DK, mi, rot=(math.pi / 2, 0), cap=False)
    B.cyl((0, -1.2, 22), 5, 5, 0.6, 10, GLASS_LT, mg, rot=(math.pi / 2, 0))
    for k in range(4):
        crystal(B, (rnd.uniform(-14, 14), rnd.uniform(-6, 6), 5.5), rnd.uniform(1, 1.8), rnd.uniform(4, 9), rnd.uniform(0, 0.5), rnd.uniform(0, 6), GLASS_DK, mg)
    B.finish("lib_gl_lens", ao=0.35, top=0.3)


def statue(name, lit):
    """a glass statue: a twisted crystal figure (body, arms swept up, an orb head) on a six-sided plinth (lit: glowing teal)"""
    rnd = random.Random(SEED7 + 11)
    G1, G2, G3 = (hx("#7CF0E0"), hx("#3CC8C0"), hx("#E0FFF8")) if lit else (GLASS, GLASS_DK, GLASS_LT)
    B = Builder(); mi = B.mat(material("gl_statue_vc")); mg = B.mat(material("gl_statue_glass", alpha=0.8))
    B.cyl((0, 0, 0), 10, 9, 5, 6, FUSED_DK, mi)
    B.cyl((0, 0, 5), 7.5, 7, 3, 6, FUSED, mi)
    # the body: stacked, turning six-sided segments narrowing upward
    z = 8.0
    for k in range(6):
        r = 4.6 - k * 0.45
        h = 4.2
        f = B.cyl((0, 0, z), r, r - 0.45, h, 6, (G1, G2)[k % 2], mg)
        a = k * 0.22
        for v in {v for fc in f for v in fc.verts}:
            x, y = v.co.x, v.co.y
            v.co.x, v.co.y = x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a)
        z += h
    for s in (-1, 1):
        crystal(B, (s * 3, 0, z - 6), 1.2, 14, 0.5, 0 if s > 0 else math.pi, G3, mg)
    B.blob((0, 0, z + 1), (3.6, 3.6, 4.0), 2, 1.0, G3, mg, rnd, amp=0.05, flat_bottom=False)
    B.finish(name, ao=0.3, top=0.35, bounce=0.25 if lit else 0.0)


@model
def lib_gl_statue(): statue("lib_gl_statue", False)


@model
def lib_gl_statue_lit(): statue("lib_gl_statue_lit", True)


def node(name, lit):
    """a CRYSTAL NODE (the light puzzles' receiver): a cluster of three cut crystals on a fused foot, a socket ring
    (lit: white-gold, glowing)"""
    rnd = random.Random(SEED7 + 14)
    B = Builder(); mi = B.mat(material(name + "_vc")); mg = B.mat(material(name + "_glass", alpha=0.85))
    G1, G2 = (hx("#FFF4C8"), hx("#FFD870")) if lit else (GLASS_DK, SMOKE)
    B.cyl((0, 0, 0), 9, 8, 3, 6, FUSED_DK, mi)
    B.cyl((0, 0, 3), 6.5, 6, 2, 6, STEEL_DK, mi)
    crystal(B, (0, 0, 4.5), 3.4, 22, 0.0, 0, G1, mg, tip=0.3)
    crystal(B, (3, 1, 4.5), 2.0, 13, 0.35, 0.3, G2, mg)
    crystal(B, (-2.6, -1.4, 4.5), 1.8, 11, 0.4, 3.4, G2, mg)
    B.finish(name, ao=0.3, top=0.35, bounce=0.3 if lit else 0.0)


@model
def lib_gl_node(): node("lib_gl_node", False)


@model
def lib_gl_node_lit(): node("lib_gl_node_lit", True)


@model
def lib_gl_dais():
    """the heart's dais, ~84 across: a six-sided platform in two steps, fused glass over sand stone, crystal studs"""
    rnd = random.Random(SEED7 + 12)
    B = Builder(); mi = B.mat(material("gl_dais_vc")); mg = B.mat(material("gl_dais_glass", alpha=0.85))
    B.cyl((0, 0, 0), 42, 41, 4, 6, FUSED_DK, mi, rot=(0, 0))
    B.cyl((0, 0, 4), 33, 32, 4, 6, FUSED, mi)
    B.cyl((0, 0, 7.9), 31, 31, 0.3, 6, GLASS, mg)
    for k in range(6):
        a = k * math.tau / 6 + math.pi / 6
        crystal(B, (math.cos(a) * 38, math.sin(a) * 38, 3.5), 2.2, 10, 0.2, a, GLASS_LT, mg)
        bar(B, (math.cos(a) * 8, math.sin(a) * 8, 8.3), (math.cos(a) * 30, math.sin(a) * 30, 8.3), 0.8, GLASS_DK, mg)
    B.finish("lib_gl_dais", ao=0.25, top=0.3)


@model
def lib_gl_cage():
    """Captain VANE's PSI CAGE: six steel posts with emitter heads round a violet field (translucent panels), top ring
    bars, cables to a generator box with the Collector's mark"""
    rnd = random.Random(SEED7 + 13)
    B = Builder(); mi = B.mat(material("gl_cage_vc")); mf = B.mat(material("gl_cage_field", alpha=0.3))
    R, H = 24.0, 46.0
    P = []
    for k in range(6):
        a = k * math.tau / 6
        x, y = math.cos(a) * R, math.sin(a) * R
        P.append((x, y))
        B.box((x, y, 1.5), (6, 6, 3), STEEL_DK, mi, bevel=0.5)
        bar(B, (x, y, 2), (x, y, H), 2.0, STEEL, mi)
        B.box((x, y, H + 1.5), (4.2, 4.2, 3), STEEL_DK, mi, bevel=0.4)
        B.blob((x * 0.94, y * 0.94, H - 2), (1.8, 1.8, 1.8), 1, 1.0, VIOLET_LT, mi, rnd, amp=0.0, flat_bottom=False)
    for k in range(6):
        (x0, y0), (x1, y1) = P[k], P[(k + 1) % 6]
        bar(B, (x0, y0, H), (x1, y1, H), 1.2, STEEL_DK, mi)
        bar(B, (x0, y0, 4), (x1, y1, 4), 1.2, STEEL_DK, mi)
        B.quad([(x0, y0, 4), (x1, y1, 4), (x1, y1, H), (x0, y0, H)], VIOLET, mf)
        B.quad([(x0, y0, H), (x1, y1, H), (x1, y1, 4), (x0, y0, 4)], VIOLET, mf)
    # the generator and its cables
    B.box((R + 16, 0, 6), (12, 16, 12), STEEL_DK, mi, bevel=0.8)
    B.box((R + 16, -8.2, 8), (8, 0.4, 5), VIOLET_LT, mi)
    mark(B, (R + 16, -8.4, 3.5), 2.0, mi)
    for k in (0, 1, 5):
        x, y = P[k]
        bar(B, (R + 10, 0, 2), (x, y, 1.0), 0.8, CANVAS_DK, mi)
    B.finish("lib_gl_cage", ao=0.3, top=0.3)


# ---- run -----------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_r7.py", "seed": SEED7,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_r7_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
