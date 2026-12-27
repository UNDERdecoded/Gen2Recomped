# COLOSSEUM+ asset library (CPLUS-SALVAGE-3, 2026-12-26, "-- cpsalv3"): SKYFALL's polish pass. USER (verbatim): "Skyfall needs a
# lot more polish as well no low poly models" + "It should look like our crashed ship from the cutscene".
# THE DRY DOCK now holds a true piece of THE AERIE as the cutscenes draw it (src/colosseum/plus/intro/CpiSet.lua M.aerie: a round
# LENS - white upper shell squashed 0.2, gunmetal belly squashed 0.34, a pearl rim band between two gold rim rings, gold panel
# rings + radial seams on the shell, gold observation-window slots under the rim, red / cyan running lights round the rim, pearl
# pylons out to the white ROTOR RING with gold light blocks, gunmetal engine pods with gold collars and cyan nozzles) - the same
# shapes, proportions (R 260, here at 0.75) and colours (CpiSet.C), cut as a RIM SECTOR: the forward rim faces the camera
# (south), the torn break faces (inner edge, both sides) face back. On top of it the rebuild stages put back THAT ship's parts.
#   DOCK (one origin, the dock's centre on the ground; rim chord along X, rim to the front -Y):
#   * lib_salv_dockhull_cps3   the lens sector: smooth white shell + gunmetal belly, pearl rim band, jagged break faces
#   * lib_salv_docktrim_cps3   gold rim rings, gold panel ring + radial seams, rivet rows, window slots, running lights, vents
#   * lib_salv_dockdmg_cps3    the crash damage (until the plating): scorch, punched holes, torn teeth, buckled plates
#   * lib_salv_dockribs_cps3   the break faces' insides: ring frames, radial ribs, deck slabs, cable bundles, conduits
#   * lib_salv_dockcradle_cps3 the cradle under the belly: sleepers, I-beam rails, stepped timber saddles, jacks, chocks
#   * lib_salv_dockscaf_cps3 / lib_salv_dockscafb_cps3  bare poles / the full curved scaffold with planks, ladders, work lights
#   * stages: lib_salv_dockplate_cps3 (HULL PLATING), lib_salv_dockfins_cps3 (STABILIZER FINS: the pylon + pod fins),
#     lib_salv_dockcells_cps3 (POWER CELLS: open cell bay, lit running lights, feed cables), lib_salv_docknav_cps3 (NAV ARRAY:
#     sensor mast + dish), lib_salv_dockcaps_cps3 (CAPSULE UNIT: the stasis bay ring under the belly), lib_salv_dockcore_cps3
#     (FLIGHT CORE: the rotor ring segment back on its pylon)
#   CAMP: lib_salv_crates_cps3, lib_salv_worklight_cps3, lib_salv_bench_cps3, lib_salv_barrels_cps3, lib_salv_lanterns_cps3,
#     lib_salv_tarp_cps3.  CAVES: lib_salv_strata_cps3, lib_salv_crystal_cps3, lib_salv_drift_cps3, lib_salv_nestb_cps3,
#     lib_salv_scrap_cps3.
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y. Each file < 64 KB (big pieces split).
# Original geometry from code; no disc data, no reference image. Seeded.
#   blender.exe -b --factory-startup --python make_library_models_salv3.py -- <outdir> [name,name,...]
import os, sys, math, random
_here = os.path.dirname(os.path.abspath(__file__))
_s2 = open(os.path.join(_here, "make_library_models_salv.py"), encoding="utf-8").read()
exec(_s2.split("# ---- the dry dock")[0])   # make_library_models' Builder/export + salv2's palette, tube, slab, ladder
from mathutils import Vector, noise
MODELS.clear()
SEED = 2612 + 303

# CpiSet.C (the cutscene AERIE's colours)
A_WHITE, A_PEARL, A_GUN, A_DARK = hx("#E0E6F0"), hx("#C7CCDB"), hx("#383F4C"), hx("#14171F")
A_GOLD, A_CYAN, A_RED, A_STEEL = hx("#D9A345"), hx("#59D9FF"), hx("#FF2E1F"), hx("#737A8A")
A_WHITE2, A_GUN2, A_GOLD2 = hx("#D2D8E4"), hx("#2C323D"), hx("#9C7430")
INSIDE = hx("#1E2128")

SC = 0.75
R = 260.0 * SC          # the lens radius
AH = math.radians(30)   # the sector's half angle (wide and shallow: reads as a slice of the saucer, not a block)
RIN = 0.72 * R          # the torn inner edge (mean)
YC = R - 30.0           # the ship's centre (behind, +Y): the rim's front at y -30
Z0 = 74.0               # the rim's height on the cradle
BAND_T, BAND_B = 4 * SC, -6 * SC


def jag_in(th):
    return 10.0 * noise.noise(Vector((th * 9.0, 0.3, 1.7))) + 6.0 * math.sin(th * 23.0)


def jag_side(r, s):
    return math.radians(2.2) * noise.noise(Vector((r * 0.06, s * 3.1, 2.9))) + math.radians(1.0) * math.sin(r * 0.21)


def lensP(r, th, upper=True, off=0.0):
    h = math.sqrt(max(0.0, R * R - r * r))
    z = (Z0 + BAND_T + 0.2 * h + off) if upper else (Z0 + BAND_B - 0.34 * h - off)
    rr = r + (off * 0.15 if r > R - 2 else 0.0)
    return Vector((rr * math.sin(th), YC - rr * math.cos(th), z))


def grid_rt(i, j, nr, nt):
    """the sector's grid: (i over r, j over th) with jagged inner / side edges"""
    th0 = -1.0 + 2.0 * j / nt
    rin = RIN + jag_in(th0 * AH)
    u = (i / nr) ** 0.75
    r = rin + (R - rin) * u
    side = AH + jag_side(r, 1 if th0 > 0 else -1)
    return r, th0 * side


def shell(B, mi, upper, col, nr=11, nt=26, off=0.0):   # (assets1: a model <= 1500 tris)
    vs = [[B.bm.verts.new(lensP(*grid_rt(i, j, nr, nt), upper=upper, off=off)) for j in range(nt + 1)] for i in range(nr + 1)]
    fs = []
    for i in range(nr):
        for j in range(nt):
            q = [vs[i][j], vs[i][j + 1], vs[i + 1][j + 1], vs[i + 1][j]]
            fs.append(B.bm.faces.new(q if upper else q[::-1]))
    B.tag(fs, col, mi)
    for f in fs: f.smooth = True
    return vs


def sbox(B, mi, r, th, upper, size, col, off=0.3, lift=0.0, bevel=0.0):
    """a box sitting on the shell at (r, th), long side along the rim's tangent"""
    p = lensP(r, th, upper, off + size[2] / 2 + lift)
    return B.box((p.x, p.y, p.z), size, col, mi, bevel=bevel, rot=th)


def light(B, mi, p, rad, col, seg=8):
    return B.cyl((p.x, p.y, p.z - rad), rad, rad * 0.55, rad * 2, seg, col, mi)


def ptube(B, mi, pts, rad, sides, col):
    """a smooth tube along a polyline with SHARED rings (one vertex ring per point: small files)"""
    pts = [Vector(p) for p in pts]
    rings = []
    for k, p in enumerate(pts):
        d = (pts[min(k + 1, len(pts) - 1)] - pts[max(k - 1, 0)])
        if d.length < 1e-6: d = Vector((1, 0, 0))
        w = d.normalized()
        up = Vector((0, 0, 1)) if abs(w.z) < 0.9 else Vector((1, 0, 0))
        u = w.cross(up).normalized(); v = w.cross(u).normalized()
        rings.append([B.bm.verts.new(p + u * (math.cos(2 * math.pi * s / sides) * rad) + v * (math.sin(2 * math.pi * s / sides) * rad)) for s in range(sides)])
    fs = []
    for k in range(len(rings) - 1):
        for s in range(sides):
            s2 = (s + 1) % sides
            fs.append(B.bm.faces.new([rings[k][s], rings[k][s2], rings[k + 1][s2], rings[k + 1][s]]))
    B.tag(fs, col, mi)
    for f in fs: f.smooth = True
    return fs


def arc_tube(B, mi, rr, z, a0, a1, rad, n, col, sides=6):
    pts = [Vector((rr * math.sin(a0 + (a1 - a0) * k / n), YC - rr * math.cos(a0 + (a1 - a0) * k / n), z)) for k in range(n + 1)]
    ptube(B, mi, pts, rad, sides, col)


def rivet(B, mi, r, th, upper=True, s=0.45, off=0.55, col=None):
    """one rivet head as a single proud quad on the shell (2 tris)"""
    dt = s / max(1.0, r)
    curve_patch(B, mi, r - s, r + s, th - dt, th + dt, col or A_STEEL, upper, off, 1, 1)


def smooth(fs):
    for f in fs: f.smooth = True
    return fs


def curve_patch(B, mi, r0, r1, t0, t1, col, upper=True, off=0.5, nr=2, nt=3):
    g = [[B.bm.verts.new(lensP(r0 + (r1 - r0) * i / nr, t0 + (t1 - t0) * j / nt, upper, off)) for j in range(nt + 1)] for i in range(nr + 1)]
    fs = []
    for i in range(nr):
        for j in range(nt):
            q = [g[i][j], g[i][j + 1], g[i + 1][j + 1], g[i + 1][j]]
            fs.append(B.bm.faces.new(q if upper else q[::-1]))
    B.tag(fs, col, mi)
    return fs


def sag(B, mi, a, b, droop, rad, col, n=5):
    a, b = Vector(a), Vector(b)
    pts = []
    for k in range(n + 1):
        t = k / n
        p = a.lerp(b, t)
        p.z -= droop * 4 * t * (1 - t)
        pts.append(p)
    ptube(B, mi, pts, rad, 5, col)


# ---- THE DOCK: the AERIE's rim sector --------------------------------------------------------------------------------------
@model
def lib_salv_dockhull_cps3():
    B = Builder(); mi = vc(B, "dockhull3")
    up = shell(B, mi, True, A_WHITE)
    lo = shell(B, mi, False, A_GUN)
    nr, nt = len(up) - 1, len(up[0]) - 1
    # the pearl rim band (r R + 2, from BAND_B to BAND_T) joining the shells
    band = []
    for j in range(nt + 1):
        r, th = grid_rt(nr, j, nr, nt)
        band.append((B.bm.verts.new((math.sin(th) * (R + 2), YC - math.cos(th) * (R + 2), Z0 + BAND_T)),
                     B.bm.verts.new((math.sin(th) * (R + 2), YC - math.cos(th) * (R + 2), Z0 + BAND_B))))
    fs = []
    for j in range(nt):
        fs.append(B.bm.faces.new([up[nr][j + 1], up[nr][j], band[j][0], band[j + 1][0]]))
        fs.append(B.bm.faces.new([band[j + 1][0], band[j][0], band[j][1], band[j + 1][1]]))
        fs.append(B.bm.faces.new([band[j + 1][1], band[j][1], lo[nr][j], lo[nr][j + 1]]))
    B.tag(fs, A_PEARL, mi)
    # the break faces: inner edge (i = 0) and both sides (j = 0, nt), dark inside, stepped in a little (a torn lip)
    brk = []
    for j in range(nt):
        brk.append(B.bm.faces.new([up[0][j], up[0][j + 1], lo[0][j + 1], lo[0][j]]))
    for i in range(nr):
        brk.append(B.bm.faces.new([up[i + 1][0], up[i][0], lo[i][0], lo[i + 1][0]]))
        brk.append(B.bm.faces.new([up[i][nt], up[i + 1][nt], lo[i + 1][nt], lo[i][nt]]))
    B.tag(brk, INSIDE, mi)
    B.finish("lib_salv_dockhull_cps3", ao=0.22, top=0.24, bounce=0.07)


@model
def lib_salv_docktrim_cps3():
    B = Builder(); mi = vc(B, "docktrim3")
    rnd = random.Random(SEED + 2)
    a0, a1 = -AH + 0.01, AH - 0.01
    # the two gold rim rings (CpiSet: tori at R - 2, y +4 / -7)
    arc_tube(B, mi, R + 0.5, Z0 + 4 * SC + 0.8, a0, a1, 2.4 * SC, 40, A_GOLD, 7)
    arc_tube(B, mi, R + 1.5, Z0 - 7 * SC, a0, a1, 1.8 * SC, 40, A_GOLD, 7)
    # the gold panel ring at 0.88 R + a second at 0.72 R (partly), radial seams every 6 degrees
    for rr, n in ((0.88 * R, 36), (0.8 * R, 30)):
        h = math.sqrt(R * R - rr * rr)
        th_e = AH - 0.03
        arc_tube(B, mi, rr, Z0 + BAND_T + 0.2 * h + 0.6, -th_e, th_e, 0.85 * SC, n, A_GOLD2 if rr < 0.8 * R else A_GOLD, 5)
    k = -4
    while k <= 4:
        th = math.radians(k * 5.5)
        curve_patch(B, mi, RIN + 14, R - 1, th - 0.0035, th + 0.0035, A_GOLD2, True, 0.45, 6, 1)
        k += 1
    # panel lines (thin darker strips) between the seams, and rivet rows along the rim ring
    for k in range(-8, 9):
        th = math.radians(k * 2.75 + 1.37)
        curve_patch(B, mi, 0.8 * R, R - 3, th - 0.0018, th + 0.0018, A_WHITE2, True, 0.3, 3, 1)
    for k in range(60):
        th = a0 + (a1 - a0) * (k + 0.5) / 60
        rivet(B, mi, R - 5, th)
        rivet(B, mi, 0.88 * R + 3, th * 0.97, s=0.4)
    # the belly's seams and plates (visible from the low camera)
    for k in range(-3, 4):
        th = math.radians(k * 6.5)
        curve_patch(B, mi, 0.75 * R, R - 4, th - 0.003, th + 0.003, A_GUN2, False, 0.4, 4, 1)
    arc_tube(B, mi, 0.86 * R, Z0 + BAND_B - 0.34 * math.sqrt(R * R - (0.86 * R) ** 2) - 0.5, -AH + 0.04, AH - 0.04, 0.9, 28, A_GOLD2, 5)
    B.finish("lib_salv_docktrim_cps3", ao=0.18, top=0.22, bounce=0.08)


@model
def lib_salv_docklite_cps3():
    B = Builder(); mi = vc(B, "docklite3")
    # the observation windows under the rim (gold frames, dark panes, every other faintly lit)
    nwin = 9
    for k in range(nwin):
        th = -AH * 0.86 + (2 * AH * 0.86) * k / (nwin - 1)
        r = R - 5
        for (dz, col, s) in ((0, A_GOLD, 1.0), (0.4, A_CYAN if k % 3 == 1 else A_DARK, 0.78)):
            p = Vector((math.sin(th) * (r + 0.6 + dz), YC - math.cos(th) * (r + 0.6 + dz), Z0 - 17 * SC))
            B.box((p.x, p.y, p.z), (13 * SC * s, 1.2, 5.5 * SC * s), col, mi, rot=th)
    # running lights round the rim (alternate red / cyan, CpiSet every 7.5 degrees; here 3.75)
    for k in range(13):
        th = -AH + 0.03 + (2 * AH - 0.06) * k / 12
        p = Vector((math.sin(th) * (R + 3), YC - math.cos(th) * (R + 3), Z0 - 1))
        smooth(light(B, mi, p, 1.9, A_RED if k % 4 == 0 else A_CYAN, 8))
        B.box((p.x, p.y + 0.4, p.z - 2.4), (2.6, 1.4, 1.0), A_GUN, mi, rot=th)
    # vents and access hatches on the upper shell, an antenna stub (sheared), a hatch ring
    for (r, th) in ((0.82 * R, -0.3), (0.82 * R, 0.05), (0.8 * R, 0.33), (0.93 * R, -0.12)):
        sbox(B, mi, r, th, True, (12, 6, 1.4), A_GUN, bevel=0.3)
        for s in range(4):
            sbox(B, mi, r, th + (s - 1.5) * 0.012, True, (0.7, 5, 0.8), A_DARK, lift=1.2)
    for (r, th) in ((0.85 * R, 0.2), (0.8 * R, -0.16)):
        p = lensP(r, th, True, 0.2)
        B.cyl((p.x, p.y, p.z), 5.5, 5.5, 1.2, 16, A_GUN, mi)
        B.cyl((p.x, p.y, p.z + 1.2), 4.2, 4.2, 0.5, 16, A_PEARL, mi)
        for s in range(6):
            a = s / 6 * math.tau
            B.box((p.x + math.cos(a) * 4.8, p.y + math.sin(a) * 4.8, p.z + 1.4), (0.8, 0.8, 0.6), A_STEEL, mi)
    p = lensP(0.8 * R, 0.0, True)
    B.cyl((p.x, p.y, p.z), 1.4, 1.0, 16, 8, A_STEEL, mi, rot=(0.0, 0.3))
    B.finish("lib_salv_docklite_cps3", ao=0.18, top=0.22, bounce=0.08)


@model
def lib_salv_dockdmg_cps3():
    B = Builder(); mi = vc(B, "dockdmg3")
    rnd = random.Random(SEED + 3)
    # scorch fans running back from the break (soot / burn / ash in layers), punched holes with bent-in petals
    for k in range(14):   # scorch fans: narrow tapering streaks from the tear toward the rim (ash over burn, not black slabs)
        th = rnd.uniform(-AH * 0.9, AH * 0.9)
        r0 = RIN + rnd.uniform(1, 12)
        r1 = r0 + rnd.uniform(14, 34)
        w = rnd.uniform(0.012, 0.03)
        curve_patch(B, mi, r0, min(R - 8, r1), th - w, th + w, (ASH, BURN, hx("#7A6E66"))[k % 3], True, 0.25 + 0.04 * (k % 3), 3, 1)
    for (r, th, s) in ((0.8 * R, -0.2, 8), (0.86 * R, 0.24, 6), (0.78 * R, 0.08, 9), (0.92 * R, -0.36, 5)):
        curve_patch(B, mi, r - s * 0.5, r + s * 0.5, th - s / r * 0.5, th + s / r * 0.5, A_DARK, True, 0.35, 1, 1)
        c = lensP(r, th, True, 0.5)
        for q in range(7):
            a = q / 7 * math.tau + rnd.uniform(-0.2, 0.2)
            e = Vector((math.cos(a) * s * 0.55, math.sin(a) * s * 0.55, 0))
            tip = c + e * 0.35 + Vector((0, 0, -3.5))
            v0, v1, v2 = B.bm.verts.new(c + e), B.bm.verts.new(c + e * 0.8 + Vector((-e.y, e.x, 0)) * 0.35), B.bm.verts.new(tip)
            B.tag([B.bm.faces.new([v0, v1, v2])], A_WHITE2 if q % 2 else BURN, mi)
    # torn teeth along the break edges, bent outward and up
    nt = 34
    for j in range(nt):
        th = -AH + 2 * AH * (j + 0.5) / nt
        r = RIN + jag_in(th / AH * AH)
        if rnd.random() < 0.8:
            for upper in (True, False):
                a = lensP(r + 1, th - 0.012, upper); b = lensP(r + 1, th + 0.012, upper)
                m = (a + b) / 2
                out = Vector((math.sin(th) * -rnd.uniform(3, 10), math.cos(th) * rnd.uniform(3, 10), rnd.uniform(-2, 4) if upper else rnd.uniform(-4, 1)))
                v0, v1, v2 = B.bm.verts.new(a), B.bm.verts.new(b), B.bm.verts.new(m + out)
                B.tag([B.bm.faces.new([v0, v1, v2])], SOOT if j % 2 else (A_WHITE2 if upper else A_GUN2), mi)
    for s in (-1, 1):
        for k in range(10):
            r = RIN + (R - RIN) * (k + 0.5) / 10
            th = s * (AH + jag_side(r, s))
            if rnd.random() < 0.75:
                a = lensP(r - 3, th, True); b = lensP(r + 3, th, True)
                tip = (a + b) / 2 + Vector((s * rnd.uniform(3, 8), rnd.uniform(-2, 2), rnd.uniform(-1, 5)))
                B.tag([B.bm.faces.new([B.bm.verts.new(a), B.bm.verts.new(b), B.bm.verts.new(tip)])], SOOT, mi)
    # buckled plates lifted off the shell, hanging by a corner
    for (r, th, ang) in ((0.79 * R, -0.05, 0.5), (0.82 * R, 0.34, -0.4), (0.77 * R, 0.2, 0.7)):
        p = lensP(r, th, True, 2.5)
        B.box((p.x, p.y, p.z), (14, 9, 0.7), A_WHITE2, mi, rot=th + ang)
    B.finish("lib_salv_dockdmg_cps3", ao=0.2, top=0.2, bounce=0.05)


@model
def lib_salv_dockribs_cps3():
    B = Builder(); mi = vc(B, "dockribs3")
    rnd = random.Random(SEED + 4)
    # ring frames (I-section arcs) just inside the inner break, two decks, radial ribs poking out of the tear
    for (rr, depth) in ((RIN + 4, 0), (RIN + 22, 0)):
        h = math.sqrt(R * R - rr * rr)
        for zf, col in ((Z0 + BAND_T + 0.2 * h - 3, A_GUN), (Z0 + BAND_B - 0.34 * h + 3, A_GUN)):
            arc_tube(B, mi, rr, zf, -AH + 0.03, AH - 0.03, 1.6, 18, col, 5)
    for zd in (Z0 - 10, Z0 + 12):
        for k in range(8):
            th = -AH * 0.85 + 2 * AH * 0.85 * k / 7
            r = RIN + jag_in(th) - 2
            p = Vector((math.sin(th) * (r + 9), YC - math.cos(th) * (r + 9), zd))
            B.box((p.x, p.y, p.z), (2 * r * math.sin(AH * 0.85 / 7) + 1, 18, 1.6), A_GUN2 if k % 2 else A_STEEL, mi, rot=th)
    for k in range(11):
        th = -AH * 0.92 + 2 * AH * 0.92 * k / 10
        r = RIN + jag_in(th)
        ext = rnd.uniform(6, 16)
        for (zz, hh) in ((Z0 + 22, 5), (Z0 - 24, 6)):
            p = Vector((math.sin(th) * (r - ext / 2 + 4), YC - math.cos(th) * (r - ext / 2 + 4), zz + rnd.uniform(-6, 6)))
            B.box((p.x, p.y, p.z), (1.6, ext, hh), A_GUN, mi, rot=th + rnd.uniform(-0.15, 0.15))
            B.box((p.x, p.y, p.z + hh / 2), (4, ext, 0.8), A_STEEL, mi, rot=th)
    # the side breaks: frames along the cut, conduits
    for s in (-1, 1):
        for k in range(6):
            r = RIN + 6 + (R - RIN - 12) * k / 5
            th = s * (AH + jag_side(r, s) - 0.012)
            a = lensP(r, th, True, -2); b = lensP(r, th, False, -2)
            tube(B, a, b, 1.2, 5, A_GUN, mi)
        a = lensP(RIN + 10, s * (AH - 0.02), True, -6); b = lensP(R - 8, s * (AH - 0.02), True, -6)
        tube(B, a, b, 1.6, 6, CABLE, mi)
    # cable bundles hanging out of the tear (catenaries to the sand), a few loose ends
    for k in range(6):
        th = -AH * 0.75 + 2 * AH * 0.75 * (k + rnd.uniform(0.2, 0.8)) / 6   # (spread over both halves)
        r = RIN + jag_in(th) - 1
        a = Vector((math.sin(th) * r, YC - math.cos(th) * r, Z0 + rnd.uniform(-20, 10)))
        b = a + Vector((rnd.uniform(-10, 10), rnd.uniform(14, 30), 0))
        b.z = rnd.uniform(1, 12)
        for q in range(2):
            o = Vector((q * 1.4 - 0.7, 0, q * 0.6))
            sag(B, mi, a + o, b + o, rnd.uniform(4, 12), 0.55, (CABLE, A_RED if k % 2 else A_GOLD2)[q], 5)
    B.finish("lib_salv_dockribs_cps3", ao=0.3, top=0.2, bounce=0.05)


def belly_z(x, y):
    """the belly's height above the cradle at a world point (None outside the sector)"""
    dx, dy = x, YC - y
    r = math.hypot(dx, dy)
    if r > R or r < RIN - 10: return None
    return Z0 + BAND_B - 0.34 * math.sqrt(max(0.0, R * R - r * r))


@model
def lib_salv_dockcradle_cps3():
    B = Builder(); mi = vc(B, "dockcradle3")
    rnd = random.Random(SEED + 5)
    for k in range(7):
        x = -78 + k * 26
        B.box((x, 6, 1.2), (8, 96, 2.4), TIMBER_DK if k % 2 else TIMBER, mi)
    for y in (-14, 22):
        B.box((0, y, 4.4), (176, 1.2, 3.6), STEEL, mi)
        B.box((0, y, 6.8), (176, 3.2, 1.0), STEEL, mi)
        for k in range(6): B.box((-75 + k * 30, y, 7.4), (0.8, 3.6, 0.4), GUN_DK, mi)  # bolt plates
    # stepped saddles to the belly (two rows: front under the rim, back under the inner hull)
    for x in (-60, -22, 22, 60):
        for (y, w) in ((-8, 10), (14, 12)):
            top = belly_z(x, y)
            if top is None: continue
            h = top - 7.8
            n = max(1, min(6, int(h / 7.0)))
            for q in range(n):
                hz = 7.8 + q * (h / n)
                B.box((x, y, hz + h / n / 2), (8 - q * 0.3, w - q * 0.4, h / n - 0.3), TIMBER if (q + x) % 2 else TIMBER_LT, mi)
            B.box((x, y, top - 0.6), (9, w + 1, 1.0), HAZ_Y, mi)
            for s in (-1, 1):
                B.cyl((x + s * 6, y, 7.8), 1.5, 1.5, 5, 6, STEEL, mi)
                B.box((x + s * 6, y, 13.3), (3.6, 3.6, 0.8), GUN_DK, mi)
        B.box((x, 10, 8.6), (7, 40, 1.4), HAZ_K, mi)
        for q in range(3): B.box((x, -6 + q * 14, 9.4), (7.2, 4, 0.3), HAZ_Y, mi)
    for (x, y, r) in ((-92, -10, 0.3), (-94, 14, -0.2), (92, -4, 0.5), (94, 24, -0.4)):
        B.box((x, y, 2.2), (11, 4.5, 4.4), TIMBER_DK, mi, rot=r)
    B.finish("lib_salv_dockcradle_cps3", ao=0.32, top=0.24, bounce=0.05)


def _scaf(B, mi, full, rnd):
    ths = [math.radians(a) for a in ((-20, -10, 0, 10, 20) if full else (-16, 0, 16))]
    rr = R + 12
    lifts = (24, 48, 72) if full else (30,)
    hmax = 96 if full else 60
    pts = []
    for th in ths:
        x, y = math.sin(th) * rr, YC - math.cos(th) * rr
        pts.append((x, y, th))
        B.box((x, y, hmax / 2), (1.1, 1.1, hmax), STEEL, mi)
        B.box((x, y, 0.4), (3.4, 3.4, 0.8), TIMBER_DK, mi)
        x2, y2 = math.sin(th) * (rr - 8), YC - math.cos(th) * (rr - 8)
        B.box((x2, y2, min(hmax, Z0 + 20) / 2), (1.0, 1.0, min(hmax, Z0 + 20)), STEEL, mi)
    for z in lifts:
        for k in range(len(pts) - 1):
            a, b = pts[k], pts[k + 1]
            tube(B, (a[0], a[1], z), (b[0], b[1], z), 0.5, 5, STEEL, mi)
            if full or z == lifts[-1]:
                m = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
                L = math.hypot(b[0] - a[0], b[1] - a[1])
                ang = math.atan2(b[1] - a[1], b[0] - a[0])
                for q in range(2):
                    o = (q - 0.5) * 2.6
                    B.box((m[0] - math.sin(ang) * o, m[1] + math.cos(ang) * o, z + 0.6), (L - 1, 2.3, 0.6), TIMBER_LT if q % 2 else TIMBER, mi, rot=ang)
                if full:
                    tube(B, (a[0], a[1], z - 24 if z > 24 else 0.5), (b[0], b[1], z), 0.35, 4, STEEL, mi)   # a brace
    if full:
        for (x, y, th) in (pts[1], pts[3]):
            ladder(B, mi, x + 3, y - 2, 0, 72, TIMBER_DK, rot=th)
        for (x, y, th) in (pts[0], pts[2], pts[4]):   # clamp-on work lights aimed at the hull
            B.box((x, y - 1.5, 76), (4, 2.4, 3), GUN, mi, rot=th)
            B.box((x, y - 2.8, 76), (3.4, 0.4, 2.4), hx("#FFF2C8"), mi, rot=th)


@model
def lib_salv_dockscaf_cps3():
    B = Builder(); mi = vc(B, "dockscaf3")
    _scaf(B, mi, False, random.Random(SEED + 6))
    B.finish("lib_salv_dockscaf_cps3", ao=0.3, top=0.22, bounce=0.05)


@model
def lib_salv_dockscafb_cps3():
    B = Builder(); mi = vc(B, "dockscafb3")
    _scaf(B, mi, True, random.Random(SEED + 7))
    B.finish("lib_salv_dockscafb_cps3", ao=0.3, top=0.22, bounce=0.05)


# ---- the rebuild stages (each on THAT ship) ----------------------------------------------------------------------------------
@model
def lib_salv_dockplate_cps3():
    B = Builder(); mi = vc(B, "dockplate3")
    rnd = random.Random(SEED + 8)
    # fresh white plates over the scorched shell (a little proud), rivet rows on every plate edge, weld seams
    k = 0
    for i in range(5):
        r0 = RIN + 6 + i * (R - RIN - 14) / 5
        r1 = r0 + (R - RIN - 14) / 5 - 1.2
        for j in range(8):
            t0 = -AH * 0.92 + j * (2 * AH * 0.92) / 8 + 0.004
            t1 = t0 + (2 * AH * 0.92) / 8 - 0.008
            k += 1
            curve_patch(B, mi, r0, r1, t0, t1, FRESH if k % 3 else FRESH_LT, True, 0.9, 2, 2)
            for q in range(3):
                th = t0 + (t1 - t0) * (q + 0.5) / 3
                rivet(B, mi, r0 + 1.4, th, off=1.15)
    # the trimmed break lip: a new gold edge rail along the inner edge
    pts = []
    for j in range(25):
        th = -AH * 0.97 + 2 * AH * 0.97 * j / 24
        pts.append(lensP(RIN + jag_in(th) + 3, th, True, 1.2))
    ptube(B, mi, pts, 0.9, 5, A_GOLD)
    B.finish("lib_salv_dockplate_cps3", ao=0.15, top=0.22, bounce=0.08)


@model
def lib_salv_dockfins_cps3():
    B = Builder(); mi = vc(B, "dockfins3")
    # the PYLON back on the rim (CpiSet: pearl arm R-10..R+70 with a gunmetal end block) at th = 0, shortened to the dock
    th = 0.0
    for (r0, r1, z, w, hgt, col) in ((R - 10, R + 46, Z0, 14, 8, A_PEARL), (R + 40, R + 52, Z0, 18, 26, A_GUN)):
        L = r1 - r0
        c = Vector((math.sin(th) * (r0 + L / 2), YC - math.cos(th) * (r0 + L / 2), z))
        B.box((c.x, c.y, c.z), (w * SC, L, hgt * SC), col, mi, bevel=0.6, rot=th)
    for s in (-1, 1):
        B.box((s * 5.5, YC - (R + 20), Z0 + 3.5), (0.6, 50, 1.0), A_GOLD, mi)
    # two stabilizer fins on the belly near the rim (swept, gunmetal with gold edging), and their fairings
    for th in (math.radians(-15), math.radians(15)):
        base = lensP(R - 18, th, False, 0.0)
        def place(s, t, n, base=base, th=th):
            return Vector((base.x + math.cos(th) * n + math.sin(th) * -s, base.y + math.sin(th) * n - math.cos(th) * -s, base.z - t))
        slab(B, [(-12, 0), (14, 0), (22, 16), (4, 18)], 1.6, place, A_GUN, A_GOLD, mi)
        B.box((base.x, base.y, base.z - 1.0), (6, 22, 2.4), A_PEARL, mi, rot=th, bevel=0.4)
        light(B, mi, place(20, 16, 0), 1.2, A_RED)
    B.finish("lib_salv_dockfins_cps3", ao=0.18, top=0.22, bounce=0.07)


@model
def lib_salv_dockcells_cps3():
    B = Builder(); mi = vc(B, "dockcells3")
    rnd = random.Random(SEED + 10)
    # the cell bay: an open hatch on the upper shell, four glowing cells in a rack, hatch lid propped open
    r, th = 0.8 * R, -0.14
    p = lensP(r, th, True, 0.3)
    B.box((p.x, p.y, p.z + 0.5), (22, 14, 1.4), A_GUN, mi, rot=th, bevel=0.3)
    for q in range(4):
        o = (q - 1.5) * 5
        c = Vector((p.x + math.cos(th) * o, p.y + math.sin(th) * o, p.z + 3.4))
        B.cyl((c.x, c.y, p.z + 1.2), 1.9, 1.9, 6, 10, A_CYAN, mi)
        B.cyl((c.x, c.y, p.z + 7.2), 2.2, 2.2, 0.9, 10, A_STEEL, mi)
    B.box((p.x, p.y + 9, p.z + 7), (22, 1.0, 14), A_WHITE2, mi, rot=th)
    # the running lights now LIT (bright halo caps over every rim light)
    for k in range(13):
        t = -AH + 0.03 + (2 * AH - 0.06) * k / 12
        q = Vector((math.sin(t) * (R + 4), YC - math.cos(t) * (R + 4), Z0 - 1))
        light(B, mi, q, 2.4, hx("#FF8070") if k % 4 == 0 else hx("#B8F2FF"), 8)
    # feed cables from the bay down to the camp generator (on the sand, front-left)
    a = Vector((p.x - 8, p.y - 4, p.z + 1))
    for q in range(3):
        sag(B, mi, a + Vector((q * 1.3, 0, 0)), (-96 + q * 1.5, -40, 1.0), 10 + q * 2, 0.6, (CABLE, AMBER, CABLE)[q], 7)
    g = Vector((-100, -44, 0))
    B.box((g.x, g.y, 6), (16, 10, 12), HAZ_Y, mi, bevel=0.6)
    B.box((g.x, g.y, 12.6), (14, 8.4, 1.2), GUN, mi)
    B.box((g.x + 8.4, g.y, 5), (0.8, 7, 8), GUN_DK, mi)
    for q in range(5): B.box((g.x - 4 + q * 2, g.y - 5.2, 8), (0.6, 0.4, 5), GUN_DK, mi)
    B.cyl((g.x - 5, g.y + 2, 13.2), 1.2, 1.0, 6, 8, GUN_DK, mi)
    B.finish("lib_salv_dockcells_cps3", ao=0.2, top=0.22, bounce=0.08)


@model
def lib_salv_docknav_cps3():
    B = Builder(); mi = vc(B, "docknav3")
    p = lensP(0.8 * R, 0.2, True, 0.2)
    B.cyl((p.x, p.y, p.z), 4.2, 3.4, 3, 12, A_GUN, mi)
    B.cyl((p.x, p.y, p.z + 3), 1.4, 1.0, 34, 8, A_STEEL, mi)
    for k in range(4):
        a = k * math.pi / 2
        tube(B, (p.x + math.cos(a) * 3.6, p.y + math.sin(a) * 3.6, p.z + 2.5), (p.x, p.y, p.z + 20), 0.35, 4, A_STEEL, mi)
    for z in (14, 22, 30):
        B.box((p.x, p.y, p.z + z), (8, 0.6, 0.6), A_GOLD, mi)
    light(B, mi, Vector((p.x, p.y, p.z + 38)), 1.4, A_RED)
    # the dish (a shallow cone) on a yoke, tilted to the sky, and a sensor bar array
    d = Vector((p.x + 10, p.y + 6, p.z + 26))
    B.cyl((d.x, d.y, d.z), 2, 9, 3, 18, A_WHITE2, mi, rot=(0.6, 0.3))
    B.cyl((d.x, d.y, d.z + 1), 0.6, 0.6, 8, 6, A_STEEL, mi, rot=(0.6, 0.3))
    tube(B, (p.x, p.y, p.z + 24), (d.x, d.y, d.z - 1), 0.7, 5, A_GUN, mi)
    q = lensP(0.86 * R, -0.05, True, 0.2)
    for k in range(5):
        B.box((q.x + (k - 2) * 3.2, q.y, q.z + 3), (1.8, 1.2, 6), A_GUN, mi, bevel=0.2)
        B.box((q.x + (k - 2) * 3.2, q.y - 0.7, q.z + 4.6), (1.4, 0.3, 1.6), A_CYAN, mi)
    B.finish("lib_salv_docknav_cps3", ao=0.18, top=0.22, bounce=0.08)


@model
def lib_salv_dockcaps_cps3():
    B = Builder(); mi = vc(B, "dockcaps3")
    # the stasis bay ring under the belly (CpiSet ring2: a gunmetal torus with cyan inlays), front arc visible past the cradle
    rr = 0.84 * R
    zb = Z0 + BAND_B - 0.34 * math.sqrt(R * R - rr * rr) - 3
    arc_tube(B, mi, rr, zb, -AH * 0.8, AH * 0.8, 3.0, 26, A_GUN, 8)
    for k in range(7):
        th = -AH * 0.7 + 2 * AH * 0.7 * k / 6
        c = Vector((math.sin(th) * rr, YC - math.cos(th) * rr, zb - 3.2))
        B.box((c.x, c.y, c.z), (7, 3.4, 2.4), A_CYAN, mi, rot=th)
    for k in range(5):     # capsule cradles hanging off the ring
        th = -AH * 0.6 + 2 * AH * 0.6 * k / 4
        c = Vector((math.sin(th) * (rr - 6), YC - math.cos(th) * (rr - 6), zb - 9))
        B.cyl((c.x, c.y, c.z - 4), 3.2, 3.2, 9, 12, A_PEARL, mi)
        B.cyl((c.x, c.y, c.z - 3), 2.4, 2.4, 7, 12, hx("#9EE8F4"), mi)
        B.cyl((c.x, c.y, c.z + 5), 3.6, 2.6, 1.2, 12, A_GOLD, mi)
    B.finish("lib_salv_dockcaps_cps3", ao=0.15, top=0.2, bounce=0.1)


@model
def lib_salv_dockcore_cps3():
    B = Builder(); mi = vc(B, "dockcore3")
    # the ROTOR RING segment re-hung on the pylon's block (CpiSet: white torus R + 70, gold light blocks), at dock scale
    rr = R + 50
    arc_tube(B, mi, rr, Z0, -0.22, 0.22, 6.5 * SC, 26, A_WHITE, 10)
    for k in range(5):
        th = -0.18 + 0.36 * k / 4
        c = Vector((math.sin(th) * rr, YC - math.cos(th) * rr, Z0))
        B.box((c.x, c.y, c.z), (14 * SC, 9, 12 * SC), A_GOLD, mi, rot=th, bevel=0.4)
    # the core's glow seen through the inner break (a cyan drum behind the frames)
    c = Vector((0, YC - RIN + 12, Z0 - 6))   # just behind the inner break face, seen from the back / through the tear
    B.cyl((c.x, c.y, c.z - 10), 12, 12, 20, 20, A_CYAN, mi)
    for z in (-10, 0, 10): B.cyl((c.x, c.y, c.z + z - 0.6), 12.6, 12.6, 1.2, 20, A_GOLD, mi)
    B.finish("lib_salv_dockcore_cps3", ao=0.15, top=0.22, bounce=0.1)


# ---- the camp kit (lived-in, tasteful) ----------------------------------------------------------------------------------------
def crate(B, mi, c, s, col, rot=0.0, strap=True):
    B.box(c, s, col, mi, bevel=0.5, rot=rot)
    cr, sr = math.cos(rot), math.sin(rot)
    for k in (-1, 1):   # corner battens
        for q in (-1, 1):
            B.box((c[0] + cr * k * s[0] * 0.46 - sr * q * s[1] * 0.46, c[1] + sr * k * s[0] * 0.46 + cr * q * s[1] * 0.46, c[2]), (1.0, 1.0, s[2] + 0.2), TIMBER_DK, mi, rot=rot)
    if strap:
        for k in (-0.25, 0.25):
            B.box((c[0] + cr * k * s[0], c[1] + sr * k * s[0], c[2]), (0.9, s[1] + 0.5, s[2] + 0.5), HAZ_K, mi, rot=rot)
    B.box((c[0] - sr * (s[1] / 2 + 0.3), c[1] + cr * (s[1] / 2 + 0.3), c[2]), (s[0] * 0.3, 0.2, s[2] * 0.25), HAZ_Y, mi, rot=rot)  # stencil plate


@model
def lib_salv_crates_cps3():
    B = Builder(); mi = vc(B, "crates3")
    crate(B, mi, (0, 0, 5), (14, 10, 10), TIMBER, 0.05)
    crate(B, mi, (13, 2, 4), (10, 9, 8), TIMBER_LT, -0.2)
    crate(B, mi, (3, 1, 14), (10, 8, 8), TIMBER_DK, 0.3)
    B.box((-10, -3, 3), (6, 6, 6), STEEL, mi, bevel=0.6)                       # a steel ammo-box style case
    B.box((-10, -3, 6.3), (6.4, 6.4, 0.6), GUN_DK, mi)
    tube(B, (-12, -6.5, 6), (-8, -6.5, 6), 0.35, 4, GUN_DK, mi)
    B.box((6, -9, 0.4), (16, 4, 0.8), CANVAS_DK, mi, rot=0.1)                   # a tarp edge on the sand
    B.finish("lib_salv_crates_cps3", ao=0.38, top=0.22, bounce=0.04)


@model
def lib_salv_worklight_cps3():
    B = Builder(); mi = vc(B, "worklight3")
    for k in range(3):
        a = k / 3 * math.tau + 0.3
        tube(B, (math.cos(a) * 7, math.sin(a) * 7, 0), (0, 0, 22), 0.45, 5, STEEL, mi)
        B.box((math.cos(a) * 7, math.sin(a) * 7, 0.3), (1.6, 1.6, 0.6), GUN_DK, mi)
    B.cyl((0, 0, 22), 0.6, 0.6, 10, 6, STEEL, mi)
    B.box((0, 0, 32), (14, 2, 1.0), GUN, mi)
    for s in (-1, 1):
        B.box((s * 4.5, -1.2, 34), (6, 3.6, 4.6), GUN_DK, mi, bevel=0.4)
        B.box((s * 4.5, -3.1, 34), (5, 0.3, 3.8), hx("#FFF4D0"), mi)
        for q in range(4): B.box((s * 4.5 - 1.8 + q * 1.2, 0.8, 34), (0.3, 0.6, 4), GUN, mi)
    sag(B, mi, (0, 0, 22), (10, 12, 0.5), 6, 0.4, CABLE, 6)
    B.finish("lib_salv_worklight_cps3", ao=0.3, top=0.22, bounce=0.05)


@model
def lib_salv_bench_cps3():
    B = Builder(); mi = vc(B, "bench3")
    B.box((0, 0, 9.5), (28, 11, 1.4), TIMBER, mi, bevel=0.3)
    for (x, y) in ((-13, -4.5), (13, -4.5), (-13, 4.5), (13, 4.5)): B.box((x, y, 4.4), (1.4, 1.4, 8.8), TIMBER_DK, mi)
    B.box((0, 0, 3), (26, 9, 0.8), TIMBER_DK, mi)
    B.box((0, 5, 16), (28, 0.8, 12), TIMBER_LT, mi)                              # the tool board
    for k in range(7):
        B.box((-11 + k * 3.6, 4.4, 17 + (k % 3)), (0.5, 0.4, 4 + (k % 2) * 2), STEEL if k % 2 else GUN, mi)
    B.box((-9, -1, 11.6), (4, 3, 2.8), GUN, mi, bevel=0.3)                       # a vise
    B.box((-9, -3, 12), (1.0, 1.2, 1.0), STEEL, mi)
    B.box((6, 0, 10.6), (8, 5, 0.8), A_WHITE2, mi, rot=0.2)                      # a hull plate being trued
    for k in range(6): B.box((3 + k * 1.2, -1.5, 11.1), (0.4, 0.4, 0.3), A_STEEL, mi)
    # the welder cart: gas bottles, the set, hoses
    for (x, c) in ((19, hx("#4A7A5A")), (22, hx("#B84A3A"))):
        B.cyl((x, 2, 0), 1.6, 1.6, 15, 10, c, mi)
        B.cyl((x, 2, 15), 1.6, 0.6, 1.6, 10, c, mi)
    B.box((20.5, -3, 4), (7, 5, 8), GUN, mi, bevel=0.4)
    B.box((20.5, -5.6, 5), (5, 0.3, 3), AMBER, mi)
    sag(B, mi, (19, 2, 16), (8, -2, 10), 4, 0.35, CABLE, 6)
    B.finish("lib_salv_bench_cps3", ao=0.34, top=0.22, bounce=0.05)


@model
def lib_salv_barrels_cps3():
    B = Builder(); mi = vc(B, "barrels3")
    rnd = random.Random(SEED + 14)
    for (x, y, z, c, tip) in ((0, 0, 0, RUST, 0), (7.2, 1, 0, hx("#4E6A84"), 0), (3.5, 6.4, 0, HAZ_Y, 0), (-7, -2, 3.2, RUST, 1)):
        rot = (math.pi / 2, 0.4) if tip else (0, 0)
        B.cyl((x, y, z), 3.2, 3.2, 10, 14, c, mi, rot=rot)
        if not tip:
            for zz in (2.5, 7.5): B.cyl((x, y, zz - 0.4), 3.35, 3.35, 0.8, 14, GUN_DK, mi)
            B.cyl((x + 1.2, y, 10), 0.6, 0.6, 0.6, 6, GUN_DK, mi)
    B.box((3, 3, 0.15), (18, 14, 0.3), hx("#3A332E"), mi, rot=0.2)              # an oil stain
    B.finish("lib_salv_barrels_cps3", ao=0.36, top=0.22, bounce=0.04)


@model
def lib_salv_lanterns_cps3():
    B = Builder(); mi = vc(B, "lanterns3")
    poles = [(-30, 0), (0, 4), (30, 0)]
    for (x, y) in poles:
        B.cyl((x, y, 0), 0.7, 0.5, 26, 8, TIMBER_DK, mi)
        B.box((x, y, 25.6), (3, 0.8, 0.8), TIMBER_DK, mi)
    for k in range(2):
        a, b = poles[k], poles[k + 1]
        n = 6
        sag(B, mi, (a[0], a[1], 25), (b[0], b[1], 25), 5, 0.18, CABLE, n)
        for q in range(1, n):
            t = q / n
            x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
            z = 25 - 5 * 4 * t * (1 - t)
            smooth(B.cyl((x, y, z - 3.6), 1.1, 1.1, 2.8, 7, hx("#FFD890"), mi))
            B.cyl((x, y, z - 0.9), 1.3, 0.5, 0.9, 7, GUN_DK, mi)
            B.cyl((x, y, z - 4.1), 1.3, 1.3, 0.5, 7, GUN_DK, mi)
    B.finish("lib_salv_lanterns_cps3", ao=0.2, top=0.2, bounce=0.08)


@model
def lib_salv_tarp_cps3():
    B = Builder(); mi = vc(B, "tarp3")
    rnd = random.Random(SEED + 16)
    crate(B, mi, (0, 0, 4.5), (16, 12, 9), TIMBER, 0.0, strap=False)
    crate(B, mi, (-3, 1, 12), (10, 9, 6), TIMBER_DK, 0.1, strap=False)
    # the tarp: a draped sheet with folds (a displaced grid over the stack), tied down with ropes to pegs
    nx, ny = 14, 10
    def hgt(u, v):
        x, y = -14 + 28 * u, -11 + 22 * v
        top = 15.5 if (abs(x + 3) < 6 and abs(y - 1) < 5) else (9.5 if abs(x) < 8.5 and abs(y) < 6.5 else 0.6)
        return x, y, top + 0.6 * math.sin(u * 19) * math.sin(v * 7) + 0.8 * noise.noise(Vector((u * 4, v * 4, 3.3)))
    vs = [[None] * (ny + 1) for _ in range(nx + 1)]
    raw = [[hgt(i / nx, j / ny) for j in range(ny + 1)] for i in range(nx + 1)]
    for i in range(nx + 1):
        for j in range(ny + 1):   # relax the drape (sheets sag between supports)
            x, y, z = raw[i][j]
            acc, n = 0.0, 0
            for (di, dj) in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if 0 <= i + di <= nx and 0 <= j + dj <= ny: acc += raw[i + di][j + dj][2]; n += 1
            vs[i][j] = B.bm.verts.new((x, y, max(0.5, z * 0.55 + acc / n * 0.45)))
    fs = []
    for i in range(nx):
        for j in range(ny):
            fs.append(B.bm.faces.new([vs[i][j], vs[i + 1][j], vs[i + 1][j + 1], vs[i][j + 1]]))
    B.tag(fs, hx("#7E8A68"), mi)
    for f in fs: f.smooth = True
    for (a, b) in (((-9, -7, 9), (-16, -13, 0.4)), ((9, -7, 9), (16, -13, 0.4)), ((9, 7, 9), (16, 13, 0.4)), ((-9, 7, 9), (-16, 13, 0.4))):
        tube(B, a, b, 0.2, 4, CANVAS_DK, mi)
        B.cyl(b, 0.5, 0.3, 2, 5, TIMBER_DK, mi)
    B.finish("lib_salv_tarp_cps3", ao=0.32, top=0.24, bounce=0.04)


# ---- the caves: strata, glass, drifts, the nest, scrap -------------------------------------------------------------------------
ROCK_A, ROCK_B, ROCK_C, ROCK_D = hx("#C08A62"), hx("#A8704C"), hx("#D6A57A"), hx("#8A5A3C")


@model
def lib_salv_strata_cps3():
    B = Builder(); mi = vc(B, "strata3")
    rnd = random.Random(SEED + 20)
    # an overhanging strata ledge: stacked, offset slabs with eroded edges, rubble at the foot
    z = 0.0
    for k in range(7):
        h = rnd.uniform(4.5, 8.5)
        over = (k / 6.0) ** 1.6 * 10.0
        col = (ROCK_A, ROCK_B, ROCK_C, ROCK_D)[k % 4]
        B.blob((rnd.uniform(-1.5, 1.5), -over, z), (30 - k * 0.8, 12 + over * 0.4, h / 2 + 0.6), 2, 1.0, col, mi, rnd=rnd, amp=0.14)
        z += h * 0.82
    for k in range(9):
        B.blob((rnd.uniform(-24, 24), rnd.uniform(-20, -10), 0), (rnd.uniform(1.5, 4), rnd.uniform(1.5, 3.5), rnd.uniform(1.2, 2.6)), 1, 1.0, rnd.choice((ROCK_B, ROCK_D)), mi, rnd=rnd, amp=0.3)
    B.finish("lib_salv_strata_cps3", ao=0.42, top=0.3, bounce=0.03)


@model
def lib_salv_crystal_cps3():
    B = Builder(); mi = vc(B, "crystal3")
    rnd = random.Random(SEED + 21)
    GL, GL2, GL3 = hx("#BFE6F0"), hx("#8FD0E8"), hx("#E8FAFF")
    B.blob((0, 0, 0), (12, 10, 3.5), 2, 1.0, hx("#6E6A68"), mi, rnd=rnd, amp=0.25)   # the fused-glass clinker base
    for k in range(13):
        a = rnd.uniform(0, math.tau); r = rnd.uniform(0, 7)
        h = rnd.uniform(8, 26) * (1.0 - r / 12)
        tx, ty = rnd.uniform(-0.35, 0.35), rnd.uniform(-0.35, 0.35)
        x, y = math.cos(a) * r, math.sin(a) * r
        rad = rnd.uniform(1.2, 2.6)
        B.cyl((x, y, 1.5), rad, rad * 0.75, h * 0.8, 6, rnd.choice((GL, GL2)), mi, rot=(tx, ty))
        tip = Vector((x + math.sin(ty) * h, y - math.sin(tx) * h, 1.5 + h))
        B.cyl((x + math.sin(ty) * h * 0.8, y - math.sin(tx) * h * 0.8, 1.5 + h * 0.8), rad * 0.75, 0.05, h * 0.25, 6, GL3, mi, rot=(tx, ty))
    B.finish("lib_salv_crystal_cps3", ao=0.2, top=0.35, bounce=0.12)


@model
def lib_salv_drift_cps3():
    B = Builder(); mi = vc(B, "drift3")
    # a wind-sculpted sand drift: a smooth crescent with ripples (a displaced grid), feathered to the floor
    nx, ny = 18, 10
    vs = [[None] * (ny + 1) for _ in range(nx + 1)]
    for i in range(nx + 1):
        for j in range(ny + 1):
            u, v = i / nx, j / ny
            x, y = -40 + 80 * u, -18 + 36 * v
            crest = math.exp(-((y - 8 * math.sin(u * math.pi) + 2) ** 2) / 70.0) * math.sin(u * math.pi) ** 1.3
            z = 10 * crest + 0.5 * math.sin(x * 0.7 + y * 0.2) * crest
            vs[i][j] = B.bm.verts.new((x, y, max(0.05, z - 0.4 * (1 - crest))))
    fs = []
    for i in range(nx):
        for j in range(ny):
            fs.append(B.bm.faces.new([vs[i][j], vs[i + 1][j], vs[i + 1][j + 1], vs[i][j + 1]]))
    B.tag(fs, SANDC, mi)
    for f in fs: f.smooth = True
    B.finish("lib_salv_drift_cps3", ao=0.25, top=0.3, bounce=0.06)


@model
def lib_salv_nestb_cps3():
    B = Builder(); mi = vc(B, "nestb3")
    rnd = random.Random(SEED + 23)
    # a SKARMORY nest woven of torn Aerie plates, rib strips, cable and bent rods round a scrap bowl, two metallic eggs
    for k in range(30):
        a = k / 30 * math.tau + rnd.uniform(-0.1, 0.1)
        r = rnd.uniform(16, 24)
        lift = rnd.uniform(2, 10)
        c = (math.cos(a) * r, math.sin(a) * r, lift)
        col = rnd.choice((A_WHITE2, A_PEARL, A_GUN, RUST, STEEL, A_GOLD2))
        B.box(c, (rnd.uniform(8, 15), rnd.uniform(2, 5), 0.7), col, mi, rot=a + math.pi / 2 + rnd.uniform(-0.5, 0.5))
    for k in range(14):
        a0 = rnd.uniform(0, math.tau)
        p0 = (math.cos(a0) * 20, math.sin(a0) * 20, rnd.uniform(1, 8))
        a1 = a0 + rnd.uniform(0.6, 1.4)
        p1 = (math.cos(a1) * 21, math.sin(a1) * 21, rnd.uniform(3, 11))
        tube(B, p0, p1, rnd.uniform(0.3, 0.6), 4, rnd.choice((CABLE, RUST, STEEL)), mi)
    B.blob((0, 0, 0), (17, 17, 3.0), 2, 1.0, hx("#6A625A"), mi, rnd=rnd, amp=0.2)
    for (x, y) in ((-3, 1), (2.5, -1.5)):
        B.blob((x, y, 2.4), (2.6, 2.2, 3.2), 2, 1.0, hx("#A8B0BC"), mi, rnd=rnd, amp=0.03)
    B.finish("lib_salv_nestb_cps3", ao=0.34, top=0.26, bounce=0.06)


@model
def lib_salv_scrap_cps3():
    B = Builder(); mi = vc(B, "scrap3")
    rnd = random.Random(SEED + 24)
    # a metal debris pile from the AERIE: bent white plates, a rib girder, a gold trim strip, a cracked running light
    for k in range(9):
        c = (rnd.uniform(-12, 12), rnd.uniform(-8, 8), rnd.uniform(0.5, 5))
        B.box(c, (rnd.uniform(6, 13), rnd.uniform(4, 9), 0.6), rnd.choice((A_WHITE2, A_PEARL, A_GUN, BURN)), mi, rot=rnd.uniform(0, 3))
    B.box((0, 2, 3), (26, 1.4, 4.4), A_GUN, mi, rot=0.4)
    B.box((0, 2, 5.4), (26, 4, 0.7), A_STEEL, mi, rot=0.4)
    for k in range(5): B.cyl((-9 + k * 4.5 * math.cos(0.4), 2 + k * 4.5 * math.sin(0.4) - 1, 3), 1.1, 1.1, 1.6, 8, A_DARK, mi, rot=(math.pi / 2, 0.4))
    tube(B, (-10, -6, 1), (8, -9, 2.5), 0.8, 5, A_GOLD, mi)
    light(B, mi, Vector((9, 6, 1.4)), 1.6, A_CYAN)
    B.blob((0, 0, 0), (16, 12, 1.4), 1, 1.0, SANDC, mi, rnd=rnd, amp=0.2)
    B.finish("lib_salv_scrap_cps3", ao=0.36, top=0.24, bounce=0.05)


# the big dock pieces export as two files each (west half "a" x < 0, east half "b"), so every file stays < 64 KB: the halves sit
# at the same origin and are placed together (catalog salvage.*_a / *_b)
SPLIT = {"lib_salv_docktrim_cps3", "lib_salv_docklite_cps3", "lib_salv_dockribs_cps3", "lib_salv_dockcradle_cps3",
         "lib_salv_dockscafb_cps3", "lib_salv_dockcells_cps3"}
HALF = [0]
_finish = Builder.finish


def _finish_half(self, name, **kw):
    if HALF[0]:
        dels = [f for f in self.bm.faces if (f.calc_center_median().x >= 0) != (HALF[0] > 0)]
        bmesh.ops.delete(self.bm, geom=dels, context="FACES")
    return _finish(self, name, **kw)


Builder.finish = _finish_half
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    if name in SPLIT:
        for h, sfx in ((-1, "a"), (1, "b")):
            reset(); HALF[0] = h
            fn()
            for o in bpy.context.scene.objects: o.name = name.replace("_cps3", sfx + "_cps3")
            export(name.replace("_cps3", sfx + "_cps3"))
        HALF[0] = 0
        continue
    reset()
    fn()
    export(name)
