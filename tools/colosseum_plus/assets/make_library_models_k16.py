# COLOSSEUM+ asset library (KYOGRE round 16, 2026-12-22; the build-right bar for the Saltwind Isles' sea expansion):
# ORIGINAL sea-coast pieces, built headless from code (no disc data, no reference image; seeded; vertex-coloured).
#   * lib_rock_stack_k16      a tall weathered SEA STACK (~86 u): an irregular column of layered rock - dark wet rock and a
#                             barnacle band at the waterline, grey-brown strata above, paler weathered rock at the top -
#                             ledges with twig nests and nesting gulls (white, blue-grey wings, yellow bills), guano streaks.
#   * lib_rock_arch_k16       a SEA ARCH: two weathered legs and a rough lintel of rock, the same banding, a nest and a gull.
#   * lib_smuggler_shack_k16  a smugglers' TIMBER SHACK: plank walls on corner posts, a tarred lean-to roof, a door ajar,
#                             a shuttered window, a lantern by the door, a net hung on the side, barrels and a crate.
#   * lib_cave_mouth_rock_k16 a rock outcrop with a HIDDEN CAVE MOUTH: a dark opening propped with timbers, plank steps,
#                             a lantern hook.
#   * lib_sea_chest_k16       a small SEA CHEST: planked, iron-banded, a brass hasp.
#   * lib_tide_pool_rock_k16  a TIDE POOL: a ring of wet rocks round shallow clear water, a starfish, anemones, shells.
#   * lib_shells_k16          a scatter of SHELLS on sand: scallops, a conch, a starfish (flat; walk over).
#   * lib_rope_rail_k16       a ROPE RAILING: three timber posts, two sagging ropes (40 u along +X).
#   * lib_rock_steps_k16      ROCK STEPS cut in a sea stack's flank: flat slabs climbing 20 u over 44 u (along +Y = north).
#   * lib_reef_rock_k16       a REEF ROCK: a barnacled mound with branching coral (pink / orange), anemones, a sea urchin.
#   * lib_driftwood_k16       bleached DRIFTWOOD: a silvered trunk with its root plate and a broken branch.
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y (faces the field camera at f 0).
# Run (the kit's run_blender.ps1): blender.exe -b --factory-startup --python make_library_models_k16.py -- <outdir> [names]
# then: python pack_glb.py <outdir>/<name>.glb  (each file < 64 KB)
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])   # PAL, hx, reset, material, Builder, export, model, MODELS, OUT, ONLY
MODELS.clear()
SEEDK = 1616

WET, WET_GR = hx("#34383A"), hx("#3A4636")
BARN, BARN_LT = hx("#9A968A"), hx("#C8C2B0")
ROCK_A, ROCK_B, ROCK_C = hx("#7A6E64"), hx("#8C8074"), hx("#6E645C")
ROCK_TOP, ROCK_PALE = hx("#A89E90"), hx("#BDB4A6")
SEAM = hx("#4E4640")
GUANO = hx("#E8E6DE")
TWIG, TWIG_DK = hx("#8A7452"), hx("#5E4C34")
GULL, GULL_WING, GULL_TIP, BILL = hx("#F2F2EE"), hx("#8A9AAE"), hx("#2E3C58"), hx("#E0B030")
WOOD, WOOD_DK, WOOD_LT, WOOD_WET = hx("#7A5A3C"), hx("#4E3826"), hx("#9A7852"), hx("#5A4634")
TAR, IRON, BRASS, LAMP = hx("#2A2622"), hx("#3C3E42"), hx("#B08A40"), hx("#FFD890")
ROPE, ROPE_DK = hx("#B49A6A"), hx("#8C7650")
NET = hx("#6E6A58")
VOID = hx("#08090A")
POOL, POOL_DK = hx("#5EC8C0"), hx("#2E8A90")
STAR, ANEM, ANEM2 = hx("#E07A3A"), hx("#D86A9A"), hx("#E8A040")
CORAL1, CORAL2, URCHIN = hx("#E07A8A"), hx("#E89A50"), hx("#3A2A4A")
SHELL1, SHELL2, SHELL3 = hx("#F0E0C8"), hx("#E8B8A0"), hx("#D8C8B8")
DRIFT, DRIFT_DK = hx("#C8BEAE"), hx("#9A9084")
SAND = hx("#D9C49A")


def beam(B, a, b, w, color, mi, h=None):
    a, b = Vector(a), Vector(b)
    d = b - a
    L = d.length
    if L < 1e-4: return []
    faces = B.box((0, 0, 0), (w, h or w, L), color, mi)
    q = Vector((0, 0, 1)).rotation_difference(d.normalized())
    mid = (a + b) / 2
    for v in {v for f in faces for v in f.verts}:
        v.co = q @ v.co + mid
    return faces


def rope(B, a, b, r, color, mi, seg=5):
    a, b = Vector(a), Vector(b)
    d = b - a
    L = d.length
    if L < 1e-4: return
    faces = B.cyl((0, 0, 0), r, r, L, seg, color, mi, cap=False)
    q = Vector((0, 0, 1)).rotation_difference(d.normalized())
    for v in {v for f in faces for v in f.verts}:
        v.co = q @ v.co + a


def sag(B, a, b, drop, r, color, mi, n=4):
    pts = []
    for k in range(n + 1):
        t = k / n
        pts.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t - drop * 4 * t * (1 - t)))
    for p, q in zip(pts, pts[1:]): rope(B, p, q, r, color, mi, seg=4)


def rock_color(z, H, rnd, wet=7.0):
    """the banding of a sea rock: wet dark foot (algae green just at the water), barnacles, strata, a pale weathered top"""
    if z < 2.0: return WET_GR
    if z < wet * 0.6: return WET
    if z < wet: return BARN if rnd.random() < 0.7 else BARN_LT
    t = z / H
    if t > 0.86: return ROCK_PALE if rnd.random() < 0.6 else ROCK_TOP
    if t > 0.7: return ROCK_TOP if rnd.random() < 0.6 else ROCK_B
    band = int((z + rnd.uniform(-1.2, 1.2)) / 7.0) % 3
    return (ROCK_A, ROCK_B, ROCK_C)[band]


def rock_column(B, rings, seg, mi, rnd, H=None, wet=7.0, cap=True):
    """an irregular rock column through rings [(z, rx, ry, cx, cy)]: each ring jittered, faces coloured by height"""
    H = H or rings[-1][0]
    bm = B.bm
    loops = []
    ph = rnd.uniform(0, 6.28)
    for (z, rx, ry, cx, cy) in rings:
        ring = []
        for i in range(seg):
            a = i / seg * 2 * math.pi
            n = 1.0 + 0.16 * noise.noise(Vector((math.cos(a) * 1.3 + ph, math.sin(a) * 1.3, z * 0.07))) + rnd.uniform(-0.06, 0.06)
            ring.append(bm.verts.new((cx + math.cos(a) * rx * n, cy + math.sin(a) * ry * n, z + rnd.uniform(-0.6, 0.6))))
        loops.append(ring)
    faces = []
    for r0, r1 in zip(loops, loops[1:]):
        for i in range(seg):
            j = (i + 1) % seg
            f = bm.faces.new((r0[i], r0[j], r1[j], r1[i]))
            zc = (r0[i].co.z + r1[i].co.z) / 2
            B.tag([f], rock_color(zc, H, rnd, wet), mi, "side")
            faces.append(f)
    if cap:
        top = loops[-1]
        c = bm.verts.new((sum(v.co.x for v in top) / seg, sum(v.co.y for v in top) / seg, max(v.co.z for v in top) + rnd.uniform(0.5, 2.5)))
        for i in range(seg):
            f = bm.faces.new((top[i], top[(i + 1) % seg], c))
            B.tag([f], ROCK_PALE if rnd.random() < 0.5 else ROCK_TOP, mi, "top")
    return loops


def streak(B, x, y, z, L, w, mi, nx, ny):
    """a guano streak running down a face (a thin quad stood just off the rock, facing (nx, ny))"""
    ox, oy = nx * 0.35, ny * 0.35
    tx, ty = -ny, nx
    B.quad([(x + ox - tx * w, y + oy - ty * w, z), (x + ox + tx * w, y + oy + ty * w, z),
            (x + ox + tx * w * 0.4, y + oy + ty * w * 0.4, z - L), (x + ox - tx * w * 0.4, y + oy - ty * w * 0.4, z - L)], GUANO, mi)


def gull(B, x, y, z, ang, mi, rnd):
    """a sitting gull: a white body, folded blue-grey wings with dark tips, a head, a yellow bill"""
    ca, sa = math.cos(ang), math.sin(ang)
    def P(fx, fy, fz): return (x + ca * fx - sa * fy, y + sa * fx + ca * fy, z + fz)
    B.blob(P(0, 0, 0), (2.4, 1.5, 1.5), 1, 1.0, GULL, mi, rnd, amp=0.05)
    B.blob(P(2.2, 0, 1.9), (1.1, 1.0, 1.0), 1, 1.0, GULL, mi, rnd, amp=0.04)
    for s in (-1, 1):
        beam(B, P(1.2, s * 1.35, 1.6), P(-3.2, s * 1.1, 1.0), 0.7, GULL_WING, mi, h=1.6)
        beam(B, P(-2.6, s * 1.0, 1.1), P(-4.0, s * 0.7, 0.9), 0.6, GULL_TIP, mi, h=1.2)
    beam(B, P(3.0, 0, 2.2), P(4.6, 0, 2.0), 0.5, BILL, mi)


def nest(B, x, y, z, r, mi, rnd):
    for k in range(9):
        a = k / 9 * 2 * math.pi + rnd.uniform(-0.2, 0.2)
        beam(B, (x + math.cos(a) * r, y + math.sin(a) * r, z + 0.6), (x + math.cos(a + 1.2) * r, y + math.sin(a + 1.2) * r, z + 0.9), 0.5, TWIG if k % 2 else TWIG_DK, mi)
    B.cyl((x, y, z), r * 0.9, r * 0.7, 0.8, 8, TWIG_DK, mi)


@model
def lib_rock_stack_k16():
    rnd = random.Random(SEEDK + 1)
    B = Builder(); mi = B.mat(material("rock_stack_k16_vc"))
    H = 86.0
    rings = []
    cx, cy = 0.0, 0.0
    prof = [(0, 19, 16), (4, 18, 15), (10, 15, 13), (18, 14.5, 12), (26, 15.5, 12.5), (34, 13, 11), (42, 12.5, 10.5), (50, 13.5, 11),
            (58, 11, 9.5), (66, 10.5, 9), (74, 11.5, 9.5), (80, 9, 8), (H, 7.5, 7)]
    for z, rx, ry in prof:
        cx += rnd.uniform(-0.9, 0.9); cy += rnd.uniform(-0.7, 0.7)
        rings.append((z, rx, ry, cx, cy))
    rock_column(B, rings, 11, mi, rnd, H)
    # a shelf (the nesting ledge) on the south-east flank and the crown's nests
    B.blob((8.0, -8.0, 48.0), (8.5, 5.5, 3.0), 1, 0.7, ROCK_TOP, mi, rnd, amp=0.15)
    nest(B, 9.0, -9.0, 50.5, 2.8, mi, rnd); gull(B, 9.0, -9.0, 51.5, -0.6, mi, rnd)
    nest(B, cx + 1.5, cy, H + 1.0, 3.0, mi, rnd); gull(B, cx + 1.5, cy, H + 2.0, 0.4, mi, rnd)
    nest(B, cx - 3.5, cy + 2.0, H - 0.5, 2.6, mi, rnd); gull(B, cx - 3.5, cy + 2.0, H + 0.5, 2.6, mi, rnd)
    # guano streaks down the faces under the ledges
    for (x, y, z, L, nx, ny) in [(5.0, -12.6, 47.0, 14.0, 0.3, -1.0), (12.0, -9.0, 47.5, 10.0, 0.9, -0.5), (cx + 2.0, cy - 7.6, H - 2.0, 18.0, 0.1, -1.0),
                                 (cx - 6.0, cy - 6.0, H - 2.5, 12.0, -0.6, -0.8), (cx + 7.0, cy - 3.0, H - 3.0, 9.0, 1.0, -0.3), (-3.0, -12.4, 40.0, 8.0, -0.2, -1.0)]:
        streak(B, x, y, z, L, 1.1, mi, nx, ny)
    # boulders and barnacled rocks at the foot
    for k in range(6):
        a = k / 6 * 2 * math.pi + rnd.uniform(-0.3, 0.3)
        r = rnd.uniform(3.0, 5.5)
        B.blob((math.cos(a) * 20.0, math.sin(a) * 17.0, -1.0), (r, r * 0.9, r * 0.7), 1, 0.8, (WET, BARN, WET_GR)[k % 3], mi, rnd, amp=0.2)
    B.finish("lib_rock_stack_k16", ao=0.4)


@model
def lib_rock_arch_k16():
    rnd = random.Random(SEEDK + 2)
    B = Builder(); mi = B.mat(material("rock_arch_k16_vc"))
    H = 56.0
    for sx in (-22.0, 22.0):
        rings = []
        cx = sx
        for z, r in [(0, 12), (6, 11), (16, 9.5), (28, 9), (38, 9.5), (46, 10.5), (52, 11)]:
            cx += rnd.uniform(-0.6, 0.6)
            rings.append((z, r, r * 0.85, cx, rnd.uniform(-0.6, 0.6)))
        rock_column(B, rings, 9, mi, rnd, H, cap=False)
    # the lintel: rough blocks along a low arc from leg to leg
    for k in range(9):
        t = k / 8
        x = -24.0 + 48.0 * t
        z = 46.0 + 8.0 * math.sin(t * math.pi) + rnd.uniform(-1, 1)
        c = ROCK_TOP if z > 50 else ROCK_B
        B.blob((x, rnd.uniform(-1, 1), z - 2.0), (8.0, 8.5, 5.5), 1, 0.9, c, mi, rnd, amp=0.2)
    nest(B, 4.0, 0.0, 58.5, 2.6, mi, rnd); gull(B, 4.0, 0.0, 59.5, 0.5, mi, rnd)
    for (x, z, L) in [(2.0, 55.0, 10.0), (-14.0, 52.0, 8.0), (16.0, 52.0, 12.0)]:
        streak(B, x, -8.2, z, L, 1.0, mi, 0.0, -1.0)
    B.finish("lib_rock_arch_k16", ao=0.4)


@model
def lib_smuggler_shack_k16():
    rnd = random.Random(SEEDK + 3)
    B = Builder(); mi = B.mat(material("smuggler_shack_k16_vc"))
    W, D, Hf, Hb = 34.0, 26.0, 22.0, 28.0     # front (south, -Y) lower than the back: a lean-to roof
    # sill timbers on stones, corner posts
    for y in (-D / 2, D / 2):
        B.box((0, y, 1.2), (W + 2, 2.4, 2.4), WOOD_DK, mi)
    for (x, y) in [(-W / 2, -D / 2), (W / 2, -D / 2), (-W / 2, D / 2), (W / 2, D / 2)]:
        h = Hf if y < 0 else Hb
        B.box((x, y, h / 2), (2.6, 2.6, h), WOOD_DK, mi)
        B.blob((x, y, -0.5), (2.6, 2.6, 1.4), 1, 0.8, ROCK_C, mi, rnd)
    # plank walls: horizontal boards, each its own shade (the front has a door and a window)
    def wall_x(y, h0, h1, skip=None):
        z = 2.4
        k = 0
        while z < h1 - 0.5:
            hh = rnd.uniform(2.6, 3.4)
            c = (WOOD, WOOD_LT, WOOD_WET, WOOD)[k % 4]
            segs = [(-W / 2 + 1.3, W / 2 - 1.3)]
            if skip:
                segs = []
                x0 = -W / 2 + 1.3
                for (a, b, za, zb) in skip:
                    if za <= z <= zb: segs.append((x0, a)); x0 = b
                segs.append((x0, W / 2 - 1.3))
            for (a, b) in segs:
                if b - a > 0.5: B.box(((a + b) / 2, y + rnd.uniform(-0.15, 0.15), z + hh / 2), (b - a, 1.2, hh - 0.25), c, mi)
            z += hh; k += 1
    wall_x(-D / 2, 2.4, Hf, skip=[(-12.0, -2.0, 0, 18.5), (5.0, 12.0, 8.0, 15.0)])
    wall_x(D / 2, 2.4, Hb)
    for x in (-W / 2, W / 2):
        z = 2.4; k = 0
        while z < Hf - 0.5:
            hh = rnd.uniform(2.6, 3.4)
            B.box((x, 0, z + hh / 2), (1.2, D - 2.6, hh - 0.25), (WOOD, WOOD_WET, WOOD_LT)[k % 3], mi)
            z += hh; k += 1
        # the gable between front and back heights
        B.quad([(x, -D / 2, Hf), (x, D / 2, Hf), (x, D / 2, Hb)], WOOD_LT, mi)
        B.quad([(x, D / 2, Hb), (x, D / 2, Hf), (x, -D / 2, Hf)], WOOD_LT, mi)
    # the door (ajar, dark inside), its frame; the window with a shutter hanging open
    B.box((-7.0, -D / 2 - 0.2, 9.0), (10.0, 0.6, 18.0), VOID, mi)
    B.box((-12.4, -D / 2 - 3.8, 9.0), (0.9, 7.5, 17.0), WOOD_DK, mi)          # the door leaf, swung out
    for x in (-12.6, -1.6): B.box((x, -D / 2 - 0.8, 9.5), (1.2, 1.4, 19.0), WOOD_DK, mi)
    B.box((-7.0, -D / 2 - 0.8, 18.8), (12.4, 1.4, 1.2), WOOD_DK, mi)
    B.box((8.5, -D / 2 - 0.2, 11.5), (7.0, 0.6, 7.0), VOID, mi)
    B.box((8.5, -D / 2 - 0.8, 11.5), (0.6, 0.8, 7.0), WOOD_DK, mi)
    B.box((13.6, -D / 2 - 2.4, 11.5), (0.8, 4.0, 7.6), WOOD_LT, mi)           # the shutter
    # the roof: tarred planks with an overhang, batten strips, a stovepipe
    n = 8
    for k in range(n):
        x0 = -W / 2 - 2.5 + k * (W + 5.0) / n
        x1 = x0 + (W + 5.0) / n - 0.3
        c = (TAR, WOOD_DK)[k % 2]
        B.quad([(x0, -D / 2 - 4.0, Hf - 0.8), (x1, -D / 2 - 4.0, Hf - 0.8), (x1, D / 2 + 2.0, Hb + 0.9), (x0, D / 2 + 2.0, Hb + 0.9)], c, mi)
        B.quad([(x0, D / 2 + 2.0, Hb + 0.5), (x1, D / 2 + 2.0, Hb + 0.5), (x1, -D / 2 - 4.0, Hf - 1.2), (x0, -D / 2 - 4.0, Hf - 1.2)], WOOD_DK, mi)
    B.cyl((10.0, 6.0, Hb - 2.0), 1.4, 1.4, 9.0, 8, IRON, mi)
    # the lantern by the door, the net hung on the west wall (rope mesh), barrels and a crate
    beam(B, (-14.5, -D / 2 - 0.6, 17.0), (-14.5, -D / 2 - 4.0, 17.0), 0.5, IRON, mi)
    B.cyl((-14.5, -D / 2 - 4.0, 13.5), 1.3, 1.1, 3.2, 8, BRASS, mi)
    B.cyl((-14.5, -D / 2 - 4.0, 13.9), 0.9, 0.9, 2.4, 8, LAMP, mi)
    for i in range(6):
        beam(B, (-W / 2 - 0.9, -D / 2 + 3 + i * 3.6, 20.0), (-W / 2 - 0.9, -D / 2 + 1.5 + i * 3.6, 4.0), 0.35, NET, mi)
    for j in range(5):
        beam(B, (-W / 2 - 0.9, -D / 2 + 2.0, 6.0 + j * 3.2), (-W / 2 - 0.9, D / 2 - 6.0, 7.0 + j * 3.0), 0.35, NET, mi)
    for (x, y) in [(W / 2 + 3.5, -6.0), (W / 2 + 3.0, -0.5)]:
        B.cyl((x, y, 0), 2.8, 3.1, 7.0, 10, WOOD, mi)
        for z in (1.4, 5.4): B.cyl((x, y, z), 3.15, 3.15, 0.5, 10, IRON, mi, cap=False)
    B.box((W / 2 + 4.0, 7.0, 3.0), (6.0, 6.0, 6.0), WOOD_LT, mi)
    B.box((W / 2 + 4.0, 7.0, 3.0), (6.2, 0.6, 6.2), WOOD_DK, mi)
    B.finish("lib_smuggler_shack_k16", ao=0.4)


@model
def lib_cave_mouth_rock_k16():
    rnd = random.Random(SEEDK + 4)
    B = Builder(); mi = B.mat(material("cave_mouth_rock_k16_vc"))
    # the outcrop: overlapping rock masses, the mouth between them facing -Y
    for (x, y, z, r) in [(-14.0, 4.0, 0, (13, 11, 16)), (14.0, 4.0, 0, (13, 12, 15)), (0.0, 9.0, 12.0, (20, 11, 11)), (-6.0, 12.0, 0, (12, 10, 12)),
                         (8.0, 12.0, 0, (12, 9, 13)), (0.0, 6.0, 22.0, (14, 9, 7))]:
        B.blob((x, y, z), r, 2, 1.0, ROCK_B if z > 10 else ROCK_A, mi, rnd, amp=0.22)
    # the dark mouth
    B.quad([(-6.5, -3.0, 0.2), (6.5, -3.0, 0.2), (5.5, -3.0, 14.0), (-5.5, -3.0, 14.0)], VOID, mi)
    B.box((0, 1.0, 7.0), (12.0, 7.0, 14.0), VOID, mi)
    # timber props framing it, plank steps down, a lantern hook
    for x in (-7.0, 7.0): B.box((x, -3.6, 7.5), (1.8, 1.8, 15.0), WOOD_DK, mi)
    B.box((0, -3.6, 15.4), (16.5, 2.0, 1.8), WOOD_DK, mi)
    for k in range(3):
        B.box((0, -6.0 - k * 3.2, 0.5 + (2 - k) * 0.6), (12.0, 3.0, 0.8), (WOOD, WOOD_LT)[k % 2], mi)
    beam(B, (7.0, -3.6, 13.0), (9.5, -6.5, 13.0), 0.5, IRON, mi)
    B.cyl((9.5, -6.5, 9.8), 1.2, 1.0, 3.0, 8, BRASS, mi)
    B.cyl((9.5, -6.5, 10.2), 0.8, 0.8, 2.2, 8, LAMP, mi)
    B.finish("lib_cave_mouth_rock_k16", ao=0.45)


@model
def lib_sea_chest_k16():
    rnd = random.Random(SEEDK + 5)
    B = Builder(); mi = B.mat(material("sea_chest_k16_vc"))
    W, D, H = 11.0, 7.0, 6.0
    for k in range(3):
        B.box((0, 0, 0.9 + k * 1.75), (W, D, 1.6), (WOOD, WOOD_LT, WOOD_WET)[k], mi)
    B.box((0, 0, H + 0.8), (W + 0.4, D + 0.4, 1.8), WOOD_DK, mi)            # the lid
    B.cyl((0, 0, H + 1.7), D / 2 + 0.2, D / 2 + 0.2, W, 8, WOOD, mi, rot=(0, math.pi / 2))
    for x in (-3.8, 3.8): B.box((x, 0, H / 2 + 1.0), (0.8, D + 0.5, H + 2.4), IRON, mi)
    B.box((0, -D / 2 - 0.4, H - 0.2), (1.8, 0.6, 2.2), BRASS, mi)
    B.finish("lib_sea_chest_k16", ao=0.35)


@model
def lib_tide_pool_rock_k16():
    rnd = random.Random(SEEDK + 6)
    B = Builder(); mi = B.mat(material("tide_pool_rock_k16_vc"))
    B.cyl((0, 0, 0.2), 9.5, 9.0, 0.6, 14, POOL_DK, mi)
    B.cyl((0, 0, 0.9), 8.6, 8.6, 0.2, 14, POOL, mi)
    for k in range(10):
        a = k / 10 * 2 * math.pi + rnd.uniform(-0.15, 0.15)
        r = rnd.uniform(2.6, 4.4)
        B.blob((math.cos(a) * 11.0, math.sin(a) * 10.0, -0.6), (r, r * 0.9, r * 0.6), 1, 0.9, (WET, BARN, ROCK_C, WET_GR)[k % 4], mi, rnd, amp=0.2)
    # a starfish, anemones, a shell in the pool
    for i in range(5):
        a = i / 5 * 2 * math.pi
        beam(B, (2.0, 1.0, 1.2), (2.0 + math.cos(a) * 2.6, 1.0 + math.sin(a) * 2.6, 1.15), 0.9, STAR, mi, h=0.5)
    for (x, y, c) in [(-3.0, -2.0, ANEM), (-4.5, 2.5, ANEM2), (4.0, -3.5, ANEM)]:
        B.cyl((x, y, 0.6), 0.9, 0.6, 1.6, 6, c, mi)
        B.cyl((x, y, 2.1), 0.6, 1.3, 0.7, 8, c, mi)
    B.cyl((-1.0, 4.0, 0.9), 1.3, 0.3, 1.2, 8, SHELL2, mi)
    B.finish("lib_tide_pool_rock_k16", ao=0.3)


@model
def lib_shells_k16():
    rnd = random.Random(SEEDK + 7)
    B = Builder(); mi = B.mat(material("shells_k16_vc"))
    for k in range(7):
        x, y = rnd.uniform(-6, 6), rnd.uniform(-5, 5)
        a = rnd.uniform(0, 6.28)
        c = (SHELL1, SHELL2, SHELL3)[k % 3]
        # a scallop: a fan of ribs
        for j in range(5):
            t = (j - 2) * 0.32 + a
            beam(B, (x, y, 0.25), (x + math.cos(t) * 1.8, y + math.sin(t) * 1.8, 0.35), 0.7, c, mi, h=0.4)
    B.cyl((3.5, -3.0, 0.2), 1.4, 0.2, 3.4, 8, SHELL1, mi, rot=(0, math.pi / 2.2))   # a conch on its side
    for i in range(5):
        a = i / 5 * 2 * math.pi
        beam(B, (-4.0, 3.0, 0.3), (-4.0 + math.cos(a) * 2.2, 3.0 + math.sin(a) * 2.2, 0.3), 0.8, STAR, mi, h=0.45)
    B.finish("lib_shells_k16", ao=0.15)


@model
def lib_rope_rail_k16():
    rnd = random.Random(SEEDK + 8)
    B = Builder(); mi = B.mat(material("rope_rail_k16_vc"))
    xs = (-20.0, 0.0, 20.0)
    for x in xs:
        B.box((x + rnd.uniform(-0.3, 0.3), 0, 6.0), (1.8, 1.8, 12.0), (WOOD_DK, WOOD)[int(x) % 2], mi)
        B.box((x, 0, 12.2), (2.2, 2.2, 0.6), WOOD_LT, mi)
    for z in (11.0, 6.5):
        for a, b in zip(xs, xs[1:]):
            sag(B, (a, 0, z), (b, 0, z), 1.6, 0.4, ROPE, mi)
    B.finish("lib_rope_rail_k16", ao=0.2)


@model
def lib_rock_steps_k16():
    rnd = random.Random(SEEDK + 9)
    B = Builder(); mi = B.mat(material("rock_steps_k16_vc"))
    n = 9
    for k in range(n):
        y = -22.0 + k * 44.0 / n
        z = 20.0 * k / (n - 1)
        B.box((rnd.uniform(-0.6, 0.6), y + 2.4, z - 1.0), (20.0 + rnd.uniform(-1.5, 1.5), 5.2, 2.2), (ROCK_TOP, ROCK_B, ROCK_PALE)[k % 3], mi)
        B.box((-10.6, y + 2.4, z / 2), (1.6, 5.0, z + 1.0), ROCK_C, mi)
    B.finish("lib_rock_steps_k16", ao=0.35)


@model
def lib_reef_rock_k16():
    rnd = random.Random(SEEDK + 10)
    B = Builder(); mi = B.mat(material("reef_rock_k16_vc"))
    B.blob((0, 0, -2.0), (10.0, 8.0, 6.0), 2, 0.9, WET, mi, rnd, amp=0.25)
    for k in range(14):   # barnacles
        a = rnd.uniform(0, 6.28); r = rnd.uniform(4, 9)
        B.cyl((math.cos(a) * r, math.sin(a) * r * 0.8, rnd.uniform(0.5, 3.0)), 0.8, 0.4, 0.8, 6, BARN_LT, mi)
    def branch(x, y, z, L, a, up, c, depth):
        ex, ey, ez = x + math.cos(a) * L * 0.4, y + math.sin(a) * L * 0.4, z + L * up
        beam(B, (x, y, z), (ex, ey, ez), 0.9 * (depth + 1) * 0.6, c, mi)
        if depth > 0:
            for s in (-0.6, 0.7): branch(ex, ey, ez, L * 0.7, a + s, up, c, depth - 1)
    for (x, y, c) in [(-4.0, -2.0, CORAL1), (3.0, -3.0, CORAL2), (1.0, 3.0, CORAL1)]:
        branch(x, y, 2.5, 6.0, rnd.uniform(0, 6.28), 0.9, c, 2)
    for (x, y, c) in [(6.0, 1.0, ANEM), (-6.5, 2.0, ANEM2)]:
        B.cyl((x, y, 1.5), 1.0, 0.7, 1.6, 6, c, mi); B.cyl((x, y, 3.0), 0.7, 1.4, 0.7, 8, c, mi)
    B.blob((-1.0, -6.0, 0.5), (1.6, 1.6, 1.4), 1, 1.0, URCHIN, mi, rnd, amp=0.3)
    B.finish("lib_reef_rock_k16", ao=0.35)


@model
def lib_driftwood_k16():
    rnd = random.Random(SEEDK + 11)
    B = Builder(); mi = B.mat(material("driftwood_k16_vc"))
    pts = [(-18.0, 0, 1.6), (-8.0, 0.8, 1.9), (2.0, -0.4, 1.7), (12.0, 0.6, 1.4), (18.0, 0.2, 1.1)]
    for (a, b), r in zip(zip(pts, pts[1:]), (2.0, 1.8, 1.5, 1.1)):
        rope(B, a, b, r, DRIFT if rnd.random() < 0.6 else DRIFT_DK, mi, seg=7)
    for k in range(6):   # the root plate
        a = k / 6 * 2 * math.pi
        beam(B, (-18.0, 0, 2.0), (-21.0 + math.cos(a) * 0.5, math.cos(a) * 5.5, 2.0 + math.sin(a) * 4.5), 0.9, DRIFT_DK, mi)
    beam(B, (4.0, 0.0, 2.2), (9.0, -6.0, 4.5), 0.9, DRIFT, mi)
    B.blob((0, 0, -0.6), (14.0, 4.0, 0.8), 1, 1.0, SAND, mi, rnd, amp=0.1)
    B.finish("lib_driftwood_k16", ao=0.25)


# ---- run -----------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_k16.py", "seed": SEEDK,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_k16_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
