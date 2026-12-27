# COLOSSEUM+ asset library (CPLUS-SALVAGE-2, 2026-12-26, "-- cpsalv2"): ORIGINAL models for chapter SV "SKYFALL" (quests/salv.lua;
# docs/colosseum/COLOSSEUM_PLUS.md "SV Skyfall") - SKYFALL CAMP's DRY DOCK with the AERIE's forward lens-hull and its rebuild
# stages, the camp kit, and THE LONG FURROW's puzzle pieces. The hull follows the opening's AERIE (make_library_models_cpintro4.py
# palette: pearl hull, gunmetal, gold trim, cyan running lights; round lens lines, torn edges, scorch).
#   DRY DOCK (all at ONE origin: the dock's centre on the ground; the hull lies along X, nose west (-X), torn aft east (+X)):
#   * lib_salv_hull_cps2        the scorched forward lens-hull section (start state), torn aft edge with teeth, the dark interior
#   * lib_salv_hulldet_cps2     its dressing: window band + gold frames, seams, vents, antenna stubs, soot streaks, the tarp
#   * lib_salv_cradle_cps2      the timber-and-steel cradle: sleepers, saddles, I-beam rails, screw jacks, chocks
#   * lib_salv_scaffold_cps2    the start scaffold: bare poles and a few planks
#   * lib_salv_stplating_cps2   STAGE 1 HULL PLATING: fresh plate patches conforming to the hull, rivet lines, the trimmed aft lip
#   * lib_salv_scaffoldb_cps2   STAGE 1's full scaffold: more bays, three lifts of planks, bracing, two ladders
#   * lib_salv_stfins_cps2      STAGE 2 STABILIZER FINS: dorsal + two side fins on the aft, root fairings, a walkway rail
#   CAMP: lib_salv_crane_cps2 (rail gantry crane, hook, cable), lib_salv_board_cps2 (the PARTS BOARD, six slots + lamps),
#   lib_salv_lamp_cps2 (one green board lamp, placed per fitted part), lib_salv_mast_cps2 (radio mast, dish, guys, generator),
#   lib_salv_tent_cps2 / lib_salv_tentb_cps2 (ridge tent, patched; the mess tent with awning), lib_salv_tractor_cps2 (tracked
#   tractor + winch drum).
#   FURROW: lib_salv_winch_cps2 (portable winch on a skid), lib_salv_rib_cps2 (a fallen curved hull rib), lib_salv_cage_cps2
#   (a counterweight cage), lib_salv_stack_cps2 (the HULL PLATING stack, strapped), lib_salv_shelter_cps2 (a half-buried curved
#   hull plate), lib_salv_fin_cps2 (one loose STABILIZER FIN), lib_salv_nest_cps2 (the SKARMORY nest of torn plates).
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y (faces the camera at f 0). Each file < 64 KB.
# Original geometry from code; no disc data, no reference image. Seeded: a run rebuilds the same files.
#   blender.exe -b --factory-startup --python make_library_models_salv.py -- <outdir> [name,name,...]
import os, sys, json
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])   # PAL, hx, reset, material, Builder, export, model, MODELS, OUT, ONLY
import random
MODELS.clear()
SEED = 2612 + 77

HULL, HULL_LT, PEARL = hx("#CFC9BC"), hx("#E2DDD0"), hx("#B9B4AA")
FRESH, FRESH_LT = hx("#E8E6DE"), hx("#F4F2EC")
GUN, GUN_DK, STEEL = hx("#3C4148"), hx("#24272C"), hx("#6E737A")
GOLD, GOLD_DK = hx("#B8924A"), hx("#7E6232")
BURN, ASH, SOOT = hx("#3A332E"), hx("#5E544C"), hx("#2A2522")
RUST = hx("#7A4A30")
LIT, LIT_DIM = hx("#7FE8F0"), hx("#3E9CA8")
WIN = hx("#1C2024")
TIMBER, TIMBER_DK, TIMBER_LT = hx("#8A6A48"), hx("#5E4630"), hx("#A88760")
CANVAS, CANVAS_DK, PATCH = hx("#C9B48E"), hx("#9C8A68"), hx("#8E9A78")
HAZ_Y, HAZ_K = hx("#E8C23A"), hx("#202024")
CABLE = hx("#2E2F36")
GREEN, RED, AMBER = hx("#5BE07A"), hx("#D04A3A"), hx("#F0B040")
SANDC = hx("#D8BC8E")

# the hull frame (shared by the hull, its dressing and the stages): axis along X, x = U * HL, nose at U = -1, torn at U = UT
HL, HW, HH, HZ = 80.0, 32.0, 23.0, 14.0      # half length, half width, half height, the keel's height on the cradle
UT = 0.78


def vc(B, key):
    return B.mat(material("cpsalv2_vc_" + key))


def prof(u):
    return max(0.0, 1.0 - abs(u) ** 2.3) ** 0.5


def surf(u, a, off=0.0):
    """a point on the lens hull: u along (-1 nose .. UT), a round the section (0 = +Y back, pi/2 = top, pi = -Y front)"""
    p = prof(u)
    y = math.cos(a) * (HW * p + off)
    zr = math.sin(a) * (HH * p + off)
    if zr < 0: zr *= 0.82                      # a flatter keel
    return (u * HL, y, HZ + HH + zr)


def lens(B, mv, nu, nv, colfn, rnd):
    rings = []
    for i in range(nu + 1):
        u = -0.985 + (UT + 0.985) * i / nu
        rings.append([B.bm.verts.new(surf(u, 2 * math.pi * j / nv)) for j in range(nv)])
    tip = B.bm.verts.new((-HL, 0, HZ + HH))
    for j in range(nv):
        j2 = (j + 1) % nv
        B.tag([B.bm.faces.new([tip, rings[0][j2], rings[0][j]])], colfn(-1.0, 2 * math.pi * j / nv, rnd), mv)
    for i in range(nu):
        u = -0.985 + (UT + 0.985) * (i + 0.5) / nu
        for j in range(nv):
            j2 = (j + 1) % nv
            a = 2 * math.pi * (j + 0.5) / nv
            B.tag([B.bm.faces.new([rings[i][j], rings[i][j2], rings[i + 1][j2], rings[i + 1][j]])], colfn(u, a, rnd), mv)
    return rings


def patch(B, mv, u0, u1, a0, a1, col, off=0.5, nu=2, na=2):
    """a curved plate patch that hugs the hull (its own quads, `off` proud of the skin)"""
    g = [[B.bm.verts.new(surf(u0 + (u1 - u0) * i / nu, a0 + (a1 - a0) * j / na, off)) for j in range(na + 1)] for i in range(nu + 1)]
    fs = []
    for i in range(nu):
        for j in range(na):
            fs.append(B.bm.faces.new([g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1]]))
    B.tag(fs, col, mv)
    return fs


def tube(B, a, b, r, sides, col, mi=0):
    a, b = Vector(a), Vector(b)
    d = b - a
    if d.length < 1e-6: return []
    w = d.normalized()
    up = Vector((0, 0, 1)) if abs(w.z) < 0.9 else Vector((1, 0, 0))
    u = w.cross(up).normalized(); v = w.cross(u).normalized()
    ra, rb = [], []
    for k in range(sides):
        t = 2 * math.pi * k / sides
        o = u * (math.cos(t) * r) + v * (math.sin(t) * r)
        ra.append(B.bm.verts.new(a + o)); rb.append(B.bm.verts.new(b + o))
    fs = []
    for k in range(sides):
        k2 = (k + 1) % sides
        fs.append(B.bm.faces.new([ra[k], ra[k2], rb[k2], rb[k]]))
    B.tag(fs, col, mi)
    return fs


def slab(B, pts2, thick, place, col, edge, mi):
    """an extruded flat outline (fins, plates): pts2 in the shape's (s, t) plane, place(s, t, n) -> world point (n = across)"""
    f0 = [B.bm.verts.new(place(s, t, -thick / 2)) for (s, t) in pts2]
    f1 = [B.bm.verts.new(place(s, t, thick / 2)) for (s, t) in pts2]
    B.tag([B.bm.faces.new(f0[::-1]), B.bm.faces.new(f1)], col, mi)
    n = len(pts2)
    side = [B.bm.faces.new([f0[k], f0[(k + 1) % n], f1[(k + 1) % n], f1[k]]) for k in range(n)]
    B.tag(side, edge, mi)


def box_y(B, c, s, col, mv, ay):
    """a box turned about Y by ay (x toward z): the rib's arc segments"""
    fs = B.box((0, 0, 0), s, col, mv)
    ca, sa = math.cos(ay), math.sin(ay)
    for v in {v for f in fs for v in f.verts}:
        x, y, z = v.co.x, v.co.y, v.co.z
        v.co = Vector((c[0] + x * ca - z * sa, c[1] + y, c[2] + x * sa + z * ca))
    return fs


def ladder(B, mv, x, y, z0, h, col, rot=0.0):
    cr, sr = math.cos(rot), math.sin(rot)
    for s in (-1, 1):
        B.box((x + cr * s * 3, y + sr * s * 3, z0 + h / 2), (0.8, 0.8, h), col, mv, rot=rot)
    for k in range(int(h / 7)):
        B.box((x, y, z0 + 3 + k * 7), (6, 0.6, 0.6), col, mv, rot=rot)


def hull_col(u, a, rnd):
    s = math.sin(a)
    if u > UT - 0.08: return BURN if rnd.random() < 0.6 else SOOT        # the torn edge's burnt lip
    if abs(s) < 0.12 and -0.55 < u < 0.45: return GUN_DK                  # (the window band sits on this dark strip)
    burn = (u + 0.2) * 0.9 + (0.35 if s > 0.3 else 0.0) + rnd.uniform(-0.35, 0.35)
    if burn > 1.0: return BURN
    if burn > 0.7: return ASH
    if s < -0.55: return PEARL                                            # the keel
    return HULL_LT if (int((u + 1) * 9) % 3 == 0) else HULL


# ---- the dry dock --------------------------------------------------------------------------------------------------------
@model
def lib_salv_hull_cps2():
    B = Builder(); mv = vc(B, "hull")
    rnd = random.Random(SEED + 1)
    rings = lens(B, mv, 16, 16, hull_col, rnd)
    # the torn aft edge: jagged teeth bent outward, and the dark interior (a cap set just inside the tear)
    last = rings[-1]
    for j in range(len(last)):
        if rnd.random() < 0.75:
            a, b = last[j].co.copy(), last[(j + 1) % len(last)].co.copy()
            m = (a + b) / 2
            out = Vector((rnd.uniform(3, 9), (m.y) * rnd.uniform(0.02, 0.12), (m.z - HZ - HH) * rnd.uniform(0.02, 0.12)))
            v0, v1, v2 = B.bm.verts.new(a), B.bm.verts.new(b), B.bm.verts.new(m + out)
            B.tag([B.bm.faces.new([v0, v1, v2])], SOOT if j % 2 else BURN, mv)
    cx = UT * HL - 2.5
    p = prof(UT) * 0.93
    ring = [B.bm.verts.new((cx, math.cos(2 * math.pi * j / 12) * HW * p, HZ + HH + math.sin(2 * math.pi * j / 12) * HH * p * (0.82 if j > 6 else 1.0))) for j in range(12)]
    B.tag([B.bm.faces.new(ring)], WIN, mv)
    # two torn deck beams sticking out of the tear, a cable bundle hanging
    for (y, z) in ((-12, HZ + 30), (10, HZ + 18)):
        B.box((cx + 6, y, z), (14, 2.2, 3.2), GUN, mv, rot=0.08)
    tube(B, (cx + 1, 4, HZ + 26), (cx + 10, 8, HZ + 6), 1.0, 5, CABLE, mv)
    B.finish("lib_salv_hull_cps2", ao=0.3, top=0.26, bounce=0.06)


@model
def lib_salv_hulldet_cps2():
    B = Builder(); mv = vc(B, "hulldet")
    rnd = random.Random(SEED + 2)
    # the window band on the camera side (a = pi): framed dark panes, a few dimly lit (emergency power)
    for k in range(9):
        u = -0.5 + k * 0.105
        patch(B, mv, u, u + 0.07, math.pi - 0.11, math.pi + 0.11, GOLD, off=0.35, nu=1, na=1)
        patch(B, mv, u + 0.008, u + 0.062, math.pi - 0.085, math.pi + 0.085, LIT_DIM if k in (2, 6) else WIN, off=0.6, nu=1, na=1)
    # the far side's band (a = 0), plain
    for k in range(4):
        u = -0.45 + k * 0.22
        patch(B, mv, u, u + 0.12, -0.08, 0.08, WIN, off=0.5, nu=1, na=1)
    # seams: gold trim rings round the lens at three stations
    for u in (-0.72, -0.2, 0.32):
        patch(B, mv, u, u + 0.012, 0.35, math.pi - 0.15, GOLD_DK, off=0.45, nu=1, na=6)
        patch(B, mv, u, u + 0.012, math.pi + 0.15, 2 * math.pi + 0.35 - 0.7, GOLD_DK, off=0.45, nu=1, na=4)
    # dorsal vents + antenna stubs (one bent), the nose sensor
    for k in range(3):
        x, y, z = surf(-0.35 + k * 0.18, math.pi / 2, 0.6)
        B.box((x, y, z + 0.6), (7, 4, 1.4), GUN, mv)
        for s in range(3): B.box((x - 2.2 + s * 2.2, y - 2.3, z + 1.3), (0.6, 0.4, 0.8), GUN_DK, mv)
    x, y, z = surf(0.1, math.pi / 2)
    B.cyl((x, y, z), 0.8, 0.5, 12, 5, STEEL, mv, rot=(0.0, 0.25))
    x, y, z = surf(-0.6, math.pi / 2)
    B.cyl((x, y, z), 0.8, 0.5, 9, 5, STEEL, mv)
    B.box((x, y, z + 9), (3, 0.5, 0.5), RED, mv)
    B.cyl((-HL - 1, 0, HZ + HH), 2.6, 1.2, 3, 8, GUN_DK, mv, rot=(0.0, -math.pi / 2))
    # soot streaks running back from the burns (dark strips on the upper flank)
    for k in range(7):
        u = rnd.uniform(-0.1, 0.65); a = math.pi - rnd.uniform(0.3, 1.1)
        patch(B, mv, u, u + rnd.uniform(0.08, 0.16), a, a + 0.06, SOOT, off=0.3, nu=1, na=1)
    # the crew's tarp over the torn aft (a draped sheet, tied down)
    for k in range(4):
        y = -26 + k * 17
        B.box((UT * HL + 4, y, HZ + HH * 0.9), (12, 16.5, 0.8), CANVAS if k % 2 == 0 else CANVAS_DK, mv, rot=0.0)
    for y in (-30, 30):
        tube(B, (UT * HL + 9, y, HZ + HH * 0.9), (UT * HL + 18, y * 1.25, 0.5), 0.35, 3, CABLE, mv)
    B.finish("lib_salv_hulldet_cps2", ao=0.25, top=0.22, bounce=0.05)


@model
def lib_salv_cradle_cps2():
    B = Builder(); mv = vc(B, "cradle")
    rnd = random.Random(SEED + 3)
    # sleepers in the sand, two I-beam rails along them
    for k in range(6):
        x = -70 + k * 27
        B.box((x, 0, 1.2), (8, 84, 2.4), TIMBER_DK if k % 2 else TIMBER, mv)
    for y in (-18, 18):
        B.box((0, y, 4.4), (170, 1.2, 3.6), STEEL, mv)       # (r2: one web box + the flange; 67.7 KB -> under 64)
        B.box((0, y, 6.8), (170, 3, 1.0), STEEL, mv)
    # four saddles: stacked timbers stepped to the hull's belly, steel side clamps, screw jacks
    for x in (-50, -15, 20, 50):
        u = x / HL
        p = prof(u)
        top = HZ + HH - HH * p * 0.82
        for s in (-1, 1):
            for r in range(2):
                yy = s * (6 + r * 9)
                zz = top + (r * r) * 2.6 - 1.2
                B.box((x, yy, (7.8 + zz) / 2), (7, 6.2, max(1.0, zz - 7.8)), TIMBER if (r + s) % 2 else TIMBER_LT, mv)
            B.box((x, s * 27 * max(0.55, p), top + 7), (3, 1.4, 16), GUN, mv)                  # the clamp post
            B.cyl((x + 5, s * 24, 7.8), 1.4, 1.4, 5, 6, STEEL, mv)                              # the jack
            B.box((x + 5, s * 24, 13.3), (3.4, 3.4, 0.8), GUN_DK, mv)
        B.box((x, 0, 8.6), (7, 12, 1.6), HAZ_Y, mv)                                             # the keel block's hazard face
    # chocks and a few spare timbers at the ends
    for (x, y, r) in ((-84, -14, 0.3), (-86, 10, -0.2), (86, -6, 0.5)):
        B.box((x, y, 2), (10, 4, 4), TIMBER_DK, mv, rot=r)
    B.finish("lib_salv_cradle_cps2", ao=0.32, top=0.24, bounce=0.05)


def _scaffold(B, mv, full, rnd):
    # standards along the camera side and the far side, ledgers at two lifts, planks; full = more bays + ladders + a top deck
    xs = [-56, -28, 0, 28, 56] if full else [-40, 0, 40]
    for side in (-1, 1):
        y = side * (HW + 7)
        for x in xs:
            B.cyl((x, y, 0), 0.7, 0.7, 62 if full else 48, 5, STEEL, mv, cap=False)
            if not full: B.box((x, y, 0.4), (3, 3, 0.8), GUN_DK, mv)   # (r3: base plates on the bare set only - scaffoldb was 70 KB)
        for z in ((20, 40, 58) if full else (24,)):
            B.box(((xs[0] + xs[-1]) / 2, y, z), (xs[-1] - xs[0] + 4, 0.9, 0.9), STEEL, mv)
            if full or side == -1:
                for k in range(len(xs) - 1):
                    B.box(((xs[k] + xs[k + 1]) / 2, y - side * 3, z + 0.8), (xs[k + 1] - xs[k] - 1, 6, 0.8), TIMBER_LT if k % 2 else TIMBER, mv)
        if full:
            for k in range(len(xs) - 1):   # bracing
                tube(B, (xs[k], y, 2), (xs[k + 1], y, 38), 0.45, 4, STEEL, mv)
    if full:
        ladder(B, mv, -42, -(HW + 10), 0, 40, TIMBER_DK)
        ladder(B, mv, 42, HW + 10, 0, 40, TIMBER_DK)


@model
def lib_salv_scaffold_cps2():
    B = Builder(); mv = vc(B, "scaffold")
    _scaffold(B, mv, False, random.Random(SEED + 4))
    B.finish("lib_salv_scaffold_cps2", ao=0.2, top=0.2, bounce=0.05)


@model
def lib_salv_stplating_cps2():
    B = Builder(); mv = vc(B, "stplating")
    rnd = random.Random(SEED + 5)
    # fresh plates over the scorch (they hug the lens), each with a darker rivet line along its leading edge
    for (u0, u1, a0, a1) in ((0.05, 0.3, 1.9, 2.7), (0.3, 0.6, 1.6, 2.5), (0.38, 0.7, 2.5, 3.0), (-0.2, 0.08, 1.2, 1.9),
                             (0.15, 0.45, 0.9, 1.5), (0.5, 0.74, 0.7, 1.4), (0.45, 0.72, 3.4, 4.0), (-0.05, 0.25, 3.3, 3.8)):
        patch(B, mv, u0, u1, a0, a1, FRESH if rnd.random() < 0.6 else FRESH_LT, off=0.7, nu=2, na=2)
        patch(B, mv, u0, u0 + 0.012, a0, a1, STEEL, off=0.9, nu=1, na=2)
    # the torn lip trimmed and capped: a bright closing frame round the aft
    for j in range(10):
        a0 = 2 * math.pi * j / 10
        patch(B, mv, UT - 0.05, UT - 0.005, a0, a0 + 2 * math.pi / 10, GOLD if j % 2 else FRESH, off=0.8, nu=1, na=1)
    B.finish("lib_salv_stplating_cps2", ao=0.26, top=0.24, bounce=0.06)


@model
def lib_salv_scaffoldb_cps2():
    """the full scaffold that goes up with the plating (r2: its own file - the stage was 79 KB with it)"""
    B = Builder(); mv = vc(B, "scaffoldb")
    _scaffold(B, mv, True, random.Random(SEED + 12))
    B.finish("lib_salv_scaffoldb_cps2", ao=0.2, top=0.2, bounce=0.05)


FIN = [(0, 0), (18, 0), (30, 26), (24, 30), (8, 12), (0, 9)]   # a swept fin outline (s along the hull, t up the fin)


@model
def lib_salv_stfins_cps2():
    B = Builder(); mv = vc(B, "stfins")
    # three fins on the aft quarter: dorsal (up), port + starboard (out and down), with root fairings and running lights
    x0 = 30.0
    for (a, name) in ((math.pi / 2, "dorsal"), (math.pi * 1.0 + 0.55, "front"), (-0.55, "back")):
        base = Vector(surf(x0 / HL, a, -0.5))
        n = Vector((0, math.cos(a), math.sin(a))).normalized()
        def place(s, t, w, base=base, n=n):
            side = Vector((0, -n.z, n.y))
            return base + Vector((s, 0, 0)) + n * t + side * w
        slab(B, FIN, 2.2, place, HULL_LT, GOLD, mv)
        tip = place(27, 28, 0)
        B.box((tip.x, tip.y, tip.z), (2.4, 2.4, 2.4), LIT, mv)
        root = place(12, 1.0, 0)
        B.box((root.x, root.y, root.z), (22, 6, 3), GUN, mv)                                  # the root fairing
    # the walkway rail along the fins (crew access), stanchions
    for x in (24, 38, 52):
        B.box((x, -(HW + 7), 44), (0.8, 0.8, 10), HAZ_Y, mv)
    B.box((38, -(HW + 7), 49), (30, 0.8, 0.8), HAZ_Y, mv)
    B.finish("lib_salv_stfins_cps2", ao=0.24, top=0.24, bounce=0.06)


# ---- the camp --------------------------------------------------------------------------------------------------------------
@model
def lib_salv_crane_cps2():
    B = Builder(); mv = vc(B, "crane")
    # a rail gantry: two A-frame legs on bogies, the top beam (hazard striped), the trolley, cable and hook
    for x in (-30, 30):
        for s in (-1, 1):
            tube(B, (x, s * 14, 2), (x, 0, 70), 1.3, 5, HAZ_Y, mv)
        B.box((x, 0, 1.6), (8, 34, 3.2), GUN, mv)
        for s in (-1, 1): B.cyl((x, s * 13, 0), 2.4, 2.4, 2.4, 8, GUN_DK, mv, rot=(0.0, math.pi / 2))
        tube(B, (x, -10, 24), (x, 10, 24), 0.7, 4, STEEL, mv)
    for k in range(8):
        B.box((-31.5 + k * 9, 0, 72), (9, 4, 4), HAZ_Y if k % 2 == 0 else HAZ_K, mv)
    B.box((8, 0, 76), (8, 7, 4), GUN, mv)                                                     # the trolley
    tube(B, (8, 0, 74), (8, 0, 34), 0.4, 4, CABLE, mv)
    B.box((8, 0, 32), (4, 4, 3), HAZ_Y, mv)
    tube(B, (8, 0, 30.5), (8, 2.4, 27), 0.6, 4, STEEL, mv); tube(B, (8, 2.4, 27), (8, 0, 25), 0.6, 4, STEEL, mv)   # the hook
    B.box((-36, 6, 10), (6, 6, 8), GUN, mv)                                                   # the motor box
    B.box((-39.2, 6, 11), (0.4, 4, 2.4), AMBER, mv)
    B.finish("lib_salv_crane_cps2", ao=0.28, top=0.24, bounce=0.05)


@model
def lib_salv_board_cps2():
    B = Builder(); mv = vc(B, "board")
    # the PARTS BOARD: a timber easel, a painted panel with six silhouettes (plating, fins, cells, nav, capsule, core), lamps off
    for s in (-1, 1): tube(B, (s * 16, 3, 0), (s * 14, 0, 30), 0.8, 4, TIMBER_DK, mv)
    tube(B, (0, 8, 0), (0, 1, 28), 0.7, 4, TIMBER_DK, mv)
    B.box((0, 0, 21), (32, 1.2, 18), TIMBER_LT, mv)
    B.box((0, -0.7, 29.2), (30, 0.3, 1.6), HAZ_K, mv)                                         # the header strip
    for k in range(6):
        x, z = -10 + (k % 3) * 10, 24 - (k // 3) * 8
        B.box((x, -0.7, z), (7, 0.3, 5), CANVAS, mv)
        B.box((x, -0.85, z), (4, 0.2, 2.2), GUN_DK, mv)                                       # the part's silhouette
        B.box((x + 3, -0.9, z + 2), (1.2, 0.3, 1.2), RED, mv)                                 # its lamp (off: red)
    B.box((0, -1.2, 12.5), (16, 1.6, 1), TIMBER_DK, mv)                                       # the chalk shelf
    B.finish("lib_salv_board_cps2", ao=0.22, top=0.2, bounce=0.05)


@model
def lib_salv_lamp_cps2():
    B = Builder(); mv = vc(B, "lamp")
    B.box((0, 0, 0.6), (1.6, 0.5, 1.6), GREEN, mv)
    B.box((0, 0.3, 0.6), (2.2, 0.3, 2.2), GUN_DK, mv)
    B.finish("lib_salv_lamp_cps2", ao=0.05, top=0.1)


@model
def lib_salv_mast_cps2():
    B = Builder(); mv = vc(B, "mast")
    # a lattice radio mast, a dish, a whip, guy wires to stakes, the generator at its foot
    pts = ((-3, -3), (3, -3), (3, 3), (-3, 3))
    for (x, y) in pts:
        tube(B, (x * 1.6, y * 1.6, 0), (x * 0.4, y * 0.4, 86), 0.6, 4, STEEL, mv)
    for z in (20, 42, 64):
        w = 9.6 - z * 0.085
        B.box((0, 0, z), (w, w, 0.6), STEEL, mv)
    B.cyl((0, 0, 86), 1.0, 0.4, 16, 5, STEEL, mv)
    B.box((0, 0, 102), (1.2, 1.2, 1.2), RED, mv)
    B.cyl((2, -4, 70), 7, 1.2, 3, 10, HULL_LT, mv, rot=(1.1, 0.2))                            # the dish
    for (x, y) in ((-34, -30), (34, -26), (0, 38)):
        tube(B, (0, 0, 60), (x, y, 0.5), 0.2, 3, CABLE, mv)
        B.box((x, y, 1), (1.6, 1.6, 2), GUN_DK, mv)
    B.box((10, 10, 5), (14, 9, 10), GUN, mv)                                                  # the generator
    B.box((10, 5.4, 6), (10, 0.3, 4), GUN_DK, mv)
    B.box((14, 5.3, 9), (2, 0.3, 1.2), GREEN, mv)
    B.cyl((5, 12, 10), 1.2, 1.2, 6, 6, STEEL, mv)
    B.finish("lib_salv_mast_cps2", ao=0.25, top=0.22, bounce=0.05)


def _tent(B, mv, L, W, H, rnd, awning):
    # a ridge tent: two sloped canvas sides (panelled, a few patches), gable ends, poles, guy lines and pegs
    for s in (-1, 1):
        for k in range(4):
            x = -L / 2 + (k + 0.5) * L / 4
            col = PATCH if rnd.random() < 0.18 else (CANVAS if k % 2 == 0 else CANVAS_DK)
            v = [B.bm.verts.new(p) for p in ((x - L / 8, s * W / 2, 0.5), (x + L / 8, s * W / 2, 0.5), (x + L / 8, 0, H), (x - L / 8, 0, H))]
            B.tag([B.bm.faces.new(v if s < 0 else v[::-1])], col, mv)
        tri = [B.bm.verts.new(p) for p in ((s * L / 2, -W / 2, 0.5), (s * L / 2, W / 2, 0.5), (s * L / 2, 0, H))]
        B.tag([B.bm.faces.new(tri if s > 0 else tri[::-1])], CANVAS_DK, mv)
        B.cyl((s * L / 2, 0, 0), 0.5, 0.5, H + 3, 4, TIMBER_DK, mv, cap=False)
        for t in (-1, 1):
            tube(B, (s * L / 2, 0, H), (s * (L / 2 + 10), t * (W / 2 + 6), 0.3), 0.15, 3, CABLE, mv)
            B.box((s * (L / 2 + 10), t * (W / 2 + 6), 0.8), (0.8, 0.8, 1.6), TIMBER_DK, mv)
    B.box((-L / 2 - 0.2, 0, H * 0.32), (0.3, W * 0.4, H * 0.55), SOOT, mv)                   # the door flap's shadow
    if awning:
        B.box((0, -W / 2 - 8, H * 0.78), (L * 0.8, 14, 0.6), CANVAS, mv, rot=0.0)
        for x in (-L * 0.38, L * 0.38):
            B.cyl((x, -W / 2 - 14, 0), 0.5, 0.5, H * 0.78, 4, TIMBER_DK, mv, cap=False)
        B.box((0, -W / 2 - 8, 5), (16, 7, 1), TIMBER, mv)                                     # a trestle table under it
        for (x, y) in ((-7, -2.5), (7, -2.5), (-7, 2.5), (7, 2.5)): B.box((x, -W / 2 - 8 + y, 2.2), (0.8, 0.8, 4.4), TIMBER_DK, mv)


@model
def lib_salv_tent_cps2():
    B = Builder(); mv = vc(B, "tent")
    _tent(B, mv, 34, 26, 20, random.Random(SEED + 6), False)
    B.finish("lib_salv_tent_cps2", ao=0.22, top=0.24, bounce=0.06)


@model
def lib_salv_tentb_cps2():
    B = Builder(); mv = vc(B, "tentb")
    _tent(B, mv, 48, 32, 25, random.Random(SEED + 7), True)
    B.finish("lib_salv_tentb_cps2", ao=0.22, top=0.24, bounce=0.06)


@model
def lib_salv_tractor_cps2():
    B = Builder(); mv = vc(B, "tractor")
    # a tracked desert tractor: two tracks (links), the engine hood, an open cab with roll bars, the winch drum behind
    for s in (-1, 1):
        y = s * 11
        B.box((0, y, 4.5), (40, 7, 7), GUN_DK, mv)
        for k in range(9): B.box((-17 + k * 4.25, y - s * 0.2, 0.7), (2.6, 7.6, 1.4), STEEL, mv)
        for x in (-16, 16): B.cyl((x, y, 4.5), 4.2, 4.2, 7.4, 8, GUN, mv, rot=(math.pi / 2, 0))
    B.box((-6, 0, 12), (24, 16, 8), AMBER, mv)                                                # the body (crew-painted amber)
    B.box((-14, 0, 17.5), (8, 12, 3), AMBER, mv)
    for k in range(4): B.box((-18.2, -4.5 + k * 3, 15), (0.3, 1.6, 5), GUN_DK, mv)           # the grille
    B.cyl((-10, 5, 16), 1.0, 1.0, 9, 5, GUN_DK, mv)                                           # the exhaust
    B.box((8, 0, 18), (10, 14, 4), GUN, mv)                                                   # the seat block
    for s in (-1, 1): tube(B, (4, s * 7, 20), (12, s * 7, 32), 0.6, 4, GUN, mv)
    B.box((8, 0, 32), (12, 15, 0.8), CANVAS, mv)                                              # the sun canopy
    B.cyl((22, 0, 12), 4, 4, 14, 8, STEEL, mv, rot=(math.pi / 2, 0))                         # the winch drum
    B.cyl((22, 0, 12), 4.4, 4.4, 1.2, 8, GUN, mv, rot=(math.pi / 2, 0))
    B.finish("lib_salv_tractor_cps2", ao=0.28, top=0.24, bounce=0.05)


# ---- the furrow ------------------------------------------------------------------------------------------------------------
@model
def lib_salv_winch_cps2():
    B = Builder(); mv = vc(B, "winch")
    B.box((0, 0, 1.2), (24, 14, 2.4), GUN_DK, mv)                                             # the skid
    for s in (-1, 1): B.box((0, s * 6.5, 2.8), (24, 1.2, 1.2), HAZ_Y, mv)
    B.cyl((0, 0, 9), 4.5, 4.5, 14, 10, STEEL, mv, rot=(math.pi / 2, 0))                      # the drum
    for s in (-1, 1): B.box((0, s * 7.6, 8), (12, 1.4, 13), GUN, mv)                          # its cheeks
    B.cyl((0, 0, 9), 4.8, 4.8, 9, 10, CABLE, mv, rot=(math.pi / 2, 0))                       # cable wound on
    B.box((-10, 0, 6), (6, 8, 7), GUN, mv)                                                    # the motor
    B.box((-13.2, 0, 7), (0.3, 4, 2), GREEN, mv)
    tube(B, (9, 0, 2), (16, 0, 9), 1.0, 5, GUN, mv)                                           # the crank arm
    B.box((16, 0, 9), (3, 6, 1.4), HAZ_Y, mv)
    for (x, y) in ((-12, -9), (-12, 9), (12, -9), (12, 9)): B.cyl((x, y, -2), 0.8, 0.5, 6, 4, STEEL, mv)   # the anchor stakes
    tube(B, (0, 0, 13.5), (0, -40, 26), 0.35, 4, CABLE, mv)                                   # the line out to the rib
    B.finish("lib_salv_winch_cps2", ao=0.26, top=0.24, bounce=0.05)


@model
def lib_salv_rib_cps2():
    B = Builder(); mv = vc(B, "rib")
    rnd = random.Random(SEED + 8)
    # a fallen hull rib: a curved I-section arch (pearl flanges, gunmetal web), lying across the bay; one end in the sand
    prev = None
    n = 9
    for k in range(n + 1):
        t = k / n
        x = -46 + 92 * t
        z = 4 + math.sin(t * math.pi) * 22 - t * 6
        if prev:
            px, pz = prev
            mx, mz = (x + px) / 2, (z + pz) / 2
            ang = math.atan2(z - pz, x - px)
            L = math.hypot(x - px, z - pz) + 0.6
            for (dz, col, w) in ((3.2, HULL_LT, 7), (-3.2, HULL_LT, 7), (0, GUN, 1.4)):
                c = (mx - math.sin(ang) * dz, 0, mz + math.cos(ang) * dz)
                box_y(B, c, (L, w, 1.4 if dz else 6.4), col if rnd.random() > 0.2 else ASH, mv, ang)   # (each segment tilted along the arc)
        prev = (x, z)
    # lightening holes in the web (dark discs), gold seam plates, the torn end's teeth
    for k in range(5):
        t = (k + 0.5) / 5
        x = -46 + 92 * t; z = 4 + math.sin(t * math.pi) * 22 - t * 6
        B.cyl((x, 0, z), 1.8, 1.8, 1.8, 8, WIN, mv, rot=(math.pi / 2, 0))
    for k in range(4):
        B.box((46 + rnd.uniform(0, 4), rnd.uniform(-3, 3), -2 + k * 1.6), (4, 1.2, 1.2), BURN, mv, rot=rnd.uniform(-0.6, 0.6))
    B.blob((-46, 0, -1), (14, 10, 4), 1, 1.0, SANDC, mv, rnd=rnd, amp=0.2)                    # the sand drift over its foot
    B.finish("lib_salv_rib_cps2", ao=0.28, top=0.24, bounce=0.05)


@model
def lib_salv_cage_cps2():
    B = Builder(); mv = vc(B, "cage")
    # a counterweight cage: a steel base plate (hazard border), four corner posts, top frame, the chain to the rib
    B.box((0, 0, 0.6), (26, 26, 1.2), GUN, mv)
    for k in range(4):
        a = k * math.pi / 2
        B.box((math.cos(a) * 12.4, math.sin(a) * 12.4, 1.3), (26 if k % 2 == 0 else 1.6, 1.6 if k % 2 == 0 else 26, 0.4), HAZ_Y, mv)
    for (x, y) in ((-12, -12), (12, -12), (12, 12), (-12, 12)):
        B.box((x, y, 11), (1.6, 1.6, 20), STEEL, mv)
    for s in (-1, 1):
        B.box((0, s * 12, 21), (26, 1.4, 1.4), STEEL, mv)
        B.box((s * 12, 0, 21), (1.4, 26, 1.4), STEEL, mv)
    tube(B, (0, 0, 21), (0, -30, 40), 0.45, 4, CABLE, mv)
    B.finish("lib_salv_cage_cps2", ao=0.22, top=0.22, bounce=0.05)


@model
def lib_salv_stack_cps2():
    B = Builder(); mv = vc(B, "stack")
    rnd = random.Random(SEED + 9)
    # the HULL PLATING stack: curved plates nested (offset boxes), two cargo straps, a tag
    for k in range(7):
        B.box((rnd.uniform(-1.5, 1.5), rnd.uniform(-1, 1), 1 + k * 1.7), (30 - k * 0.6, 18 - k * 0.3, 1.4), HULL_LT if k % 2 else PEARL, mv, rot=rnd.uniform(-0.05, 0.05))
        B.box((15 - k * 0.3, 0, 1 + k * 1.7), (0.6, 18 - k * 0.3, 1.5), GOLD_DK, mv)
    for x in (-8, 8):
        B.box((x, 0, 7), (2.4, 19.4, 13), HAZ_K, mv)
    B.box((0, -9.9, 8), (6, 0.3, 4), AMBER, mv)
    B.finish("lib_salv_stack_cps2", ao=0.24, top=0.24, bounce=0.06)


@model
def lib_salv_shelter_cps2():
    B = Builder(); mv = vc(B, "shelter")
    rnd = random.Random(SEED + 10)
    # a half-buried curved hull plate standing up out of the sand (the gust shelter), ribs behind, a drift on its windward face
    n = 6
    for k in range(n):
        a0, a1 = -0.6 + 1.2 * k / n, -0.6 + 1.2 * (k + 1) / n
        r = 30
        p = [(math.sin(a0) * r, math.cos(a0) * r - r, 0), (math.sin(a1) * r, math.cos(a1) * r - r, 0),
             (math.sin(a1) * r, math.cos(a1) * r - r, 26 - abs(k - 2.5) * 2.5), (math.sin(a0) * r, math.cos(a0) * r - r, 26 - abs(k - 2.5) * 2.5)]
        v0 = [B.bm.verts.new(q) for q in p]
        v1 = [B.bm.verts.new((q[0] * 0.95, q[1] * 0.95 + 1.6, q[2])) for q in p]
        col = HULL if k % 2 else HULL_LT
        if rnd.random() < 0.35: col = ASH
        B.tag([B.bm.faces.new(v0), B.bm.faces.new(v1[::-1])], col, mv)
        B.tag([B.bm.faces.new([v0[3], v0[2], v1[2], v1[3]])], BURN, mv)
    for x in (-9, 9): B.box((x, 3, 11), (1.6, 2, 22), GUN, mv)
    B.box((0, 1.2, 14), (24, 0.4, 1.2), GOLD_DK, mv)
    B.blob((0, -6, -2), (20, 8, 6), 1, 1.0, SANDC, mv, rnd=rnd, amp=0.25)
    B.finish("lib_salv_shelter_cps2", ao=0.26, top=0.24, bounce=0.06)


@model
def lib_salv_fin_cps2():
    B = Builder(); mv = vc(B, "fin")
    # one loose STABILIZER FIN on its side, root bracket torn, the running light dead
    def place(s, t, w):
        return Vector((s - 15, w, 3 + t * 0.55))
    slab(B, FIN, 2.2, place, HULL_LT, GOLD, mv)
    B.box((-6, 0, 3.4), (20, 6, 3), GUN, mv)
    for k in range(3): B.box((-14 + k * 3, rnd_s(k), 2), (2, 1.2, 1.2), BURN, mv)
    B.box((13, 0, 18.6), (2.4, 2.4, 2.4), LIT_DIM, mv)
    B.finish("lib_salv_fin_cps2", ao=0.24, top=0.24, bounce=0.06)


def rnd_s(k):
    return (-1.5, 0.8, 2.0)[k % 3]


@model
def lib_salv_nest_cps2():
    B = Builder(); mv = vc(B, "nest")
    rnd = random.Random(SEED + 11)
    # the SKARMORY nest: a ring of torn plates and steel scraps leaning in round a bowl of sand and down
    for k in range(16):
        a = 2 * math.pi * k / 16 + rnd.uniform(-0.1, 0.1)
        r = rnd.uniform(26, 32)
        x, y = math.cos(a) * r, math.sin(a) * r
        h = rnd.uniform(10, 20)
        col = rnd.choice((HULL, HULL_LT, ASH, STEEL, RUST))
        B.box((x, y, h / 2 - 1), (rnd.uniform(8, 14), 1.2, h), col, mv, rot=a + math.pi / 2 + rnd.uniform(-0.4, 0.4))
    for k in range(10):
        a = rnd.uniform(0, 2 * math.pi); r = rnd.uniform(18, 26)
        tube(B, (math.cos(a) * r, math.sin(a) * r, 1), (math.cos(a + 0.5) * (r + 6), math.sin(a + 0.5) * (r + 6), rnd.uniform(4, 12)), 0.6, 4, STEEL, mv)
    B.blob((0, 0, -3), (28, 28, 6), 1, 1.0, SANDC, mv, rnd=rnd, amp=0.2)
    B.blob((0, 0, 0), (14, 14, 3), 1, 1.0, hx("#8C8478"), mv, rnd=rnd, amp=0.3)              # the grey down in the bowl
    B.finish("lib_salv_nest_cps2", ao=0.3, top=0.24, bounce=0.05)


# ---- run -----------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_salv.py", "seed": SEED,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_salv_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
