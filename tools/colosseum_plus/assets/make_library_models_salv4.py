# COLOSSEUM+ asset library (CPLUS-SALVAGE-4, 2026-12-27, "-- cpsalv4"): SKYFALL's last 14 old low-detail camp / furrow models
# rebuilt as polished high-detail pieces. USER (verbatim): "Skyfall needs a lot more polish as well no low poly models".
# Same footprints, origins, heights and facing as the cpsalv2 pieces they replace (catalog assets/catalog/salvage.lua keeps its
# ids, collision boxes and every room placement), so nothing in the rooms moves:
#   CAMP:   lib_salv_crane_cps4 (rail gantry: box-section legs + lattice bracing, rails on sleepers, wheeled bogies, truss girder
#           with hazard bands, trolley, twin-fall hook block, operator cab, ladder, beacon), lib_salv_board_cps4 (THE PARTS BOARD:
#           planked panel in a frame, six recessed slots with relief part silhouettes, lamp housings, chalk shelf, clipboard),
#           lib_salv_lamp_cps4 (a lit lens in its housing ring), lib_salv_mast_cps4 (lattice mast with zig-zag bracing, rest
#           platform + rail, dish with feed, yagi array, beacon, guy wires with turnbuckles, footing, the generator with louvres,
#           fuel tank and exhaust), lib_salv_tent_cps4 / lib_salv_tentb_cps4 (wall tents: sagging panelled canvas over a frame,
#           rolled door flap, patches, guy lines + pegs; the mess tent's scalloped awning, trestle table with mugs and pot,
#           benches, lantern), lib_salv_tractor_cps4 (track loops of link plates round sprocket / idler / road wheels, fenders,
#           louvred hood, grille, headlights, roll cage + seat + levers, canopy, winch drum with cable + hook, jerrycans).
#   FURROW: lib_salv_winch_cps4 (channel skid, flanged drum with cable wraps, gearbox, finned motor, crank, control box, staked
#           chains; the line out to the rib unchanged), lib_salv_rib_cps4 (a smooth swept I-section arch, flanged lightening
#           holes, rivet rows, seam plates, a torn bent end, the sand drift), lib_salv_cage_cps4 (angle-iron posts, mesh sides,
#           hazard-banded base, lifting eye, a chain to the rib; the centre stays clear for the STRENGTH plate),
#           lib_salv_stack_cps4 (curved plates with gold edges on a pallet, ratchet straps, corner guards, a tag),
#           lib_salv_shelter_cps4 (a thick curved hull plate, seams + rivets, torn top, ribs + gussets behind, drift),
#           lib_salv_fin_cps4 (a tapered swept fin with a gold leading edge, torn root bracket, bolts, light housing, scorch,
#           sand), lib_salv_nest_cps4 (jagged torn plates leaning in, rods + cable woven through, sand bowl, down, steel feathers).
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y. Each file < 64 KB, <= 1500 triangles.
# Original geometry from code; no disc data, no reference image. Seeded.
#   blender.exe -b --factory-startup --python make_library_models_salv4.py -- <outdir> [name,name,...]
import os, sys, math, random
_here = os.path.dirname(os.path.abspath(__file__))
_s3 = open(os.path.join(_here, "make_library_models_salv3.py"), encoding="utf-8").read()
exec(_s3.split("# ---- THE DOCK")[0])   # salv3's prelude: Builder/export, salv2 palettes, tube, slab, ladder, ptube, sag, light
MODELS.clear()
SEED = 2612 + 4404

CONC = hx("#9A958C")
CHALK = hx("#ECE8DC")
GLASS = hx("#3A5A66")
MUG = hx("#B44A3A")
SKAR_R, SKAR_S = hx("#B8403A"), hx("#A8AEB8")


def beam(B, mi, a, b, w, col):
    """a square beam from a to b (4 sides)"""
    return tube(B, a, b, w * 0.7071, 4, col, mi)


def grid(B, mi, fn, nu, nv, colfn, flip=False, smooth_=False):
    """a quad grid of fn(u, v) -> point (u, v in 0..1); colfn(i, j) -> colour"""
    vs = [[B.bm.verts.new(fn(i / nu, j / nv)) for j in range(nv + 1)] for i in range(nu + 1)]
    fs = []
    for i in range(nu):
        for j in range(nv):
            q = [vs[i][j], vs[i + 1][j], vs[i + 1][j + 1], vs[i][j + 1]]
            f = B.bm.faces.new(q[::-1] if flip else q)
            B.tag([f], colfn(i, j), mi)
            f.smooth = smooth_
            fs.append(f)
    return fs


def ring(B, mi, c, r, tr, seg, col, axis="y", sides=4):
    """a closed ring (chain link / flange lip) of radius r, tube tr, round the given axis"""
    pts = []
    for k in range(seg + 1):
        a = 2 * math.pi * k / seg
        ca, sa = math.cos(a) * r, math.sin(a) * r
        if axis == "y": pts.append((c[0] + ca, c[1], c[2] + sa))
        elif axis == "x": pts.append((c[0], c[1] + ca, c[2] + sa))
        else: pts.append((c[0] + ca, c[1] + sa, c[2]))
    return ptube(B, mi, pts, tr, sides, col)


def wheel(B, mi, c, r, w, col, hub, seg=10, axis="y"):
    """a wheel: tyre / rim cylinder + hub cap, axle along y (or x)"""
    rot = (math.pi / 2, 0) if axis == "y" else (0, math.pi / 2)
    if axis == "y":   # (Builder.cyl with rot x 90 runs from c toward -y)
        B.cyl((c[0], c[1] + w / 2, c[2]), r, r, w, seg, col, mi, rot=rot)
        if hub: B.cyl((c[0], c[1] + w / 2 + 0.3, c[2]), r * 0.45, r * 0.45, w + 0.6, 6, hub, mi, rot=rot)
    else:
        B.cyl((c[0] - w / 2, c[1], c[2]), r, r, w, seg, col, mi, rot=rot)
        if hub: B.cyl((c[0] - w / 2 - 0.3, c[1], c[2]), r * 0.45, r * 0.45, w + 0.6, 6, hub, mi, rot=rot)


def stripes(B, mi, x0, x1, y, z, h, d, n, ca, cb):
    """hazard bands along x on a face (single quads facing out of the face: -y when y < 0, +y when y > 0)"""
    for k in range(n):
        xa = x0 + (x1 - x0) * k / n
        xb = x0 + (x1 - x0) * (k + 1) / n
        q = [(xa, y, z - h / 2), (xb, y, z - h / 2), (xb, y, z + h / 2), (xa, y, z + h / 2)]
        B.quad(q if y < 0 else q[::-1], ca if k % 2 == 0 else cb, mi)


def disc(B, mi, c, r, n, col, face="-y"):
    """a flat n-gon (n - 2 tris) facing -y / +y / +z"""
    pts = []
    for k in range(n):
        a = 2 * math.pi * k / n
        if face in ("-y", "+y"): pts.append((c[0] + math.cos(a) * r, c[1], c[2] + math.sin(a) * r))
        else: pts.append((c[0] + math.cos(a) * r, c[1] + math.sin(a) * r, c[2]))
    return B.quad(pts if face != "+y" else pts[::-1], col, mi)


def annulus(B, mi, c, r0, r1, n, col):
    """a flat ring facing -y (a flange lip): n quads"""
    for k in range(n):
        a0, a1 = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        B.quad([(c[0] + math.cos(a0) * r0, c[1], c[2] + math.sin(a0) * r0), (c[0] + math.cos(a0) * r1, c[1], c[2] + math.sin(a0) * r1),
                (c[0] + math.cos(a1) * r1, c[1], c[2] + math.sin(a1) * r1), (c[0] + math.cos(a1) * r0, c[1], c[2] + math.sin(a1) * r0)], col, mi)


def slab4(B, pts2, thick, place, col, edge, mi):
    """salv2's slab (an extruded outline) with its normals made consistent and outward (salv2's could face inward: dark)"""
    f0 = [B.bm.verts.new(place(s, t, -thick / 2)) for (s, t) in pts2]
    f1 = [B.bm.verts.new(place(s, t, thick / 2)) for (s, t) in pts2]
    caps = [B.bm.faces.new(f0[::-1]), B.bm.faces.new(f1)]
    n = len(pts2)
    side = [B.bm.faces.new([f0[k], f0[(k + 1) % n], f1[(k + 1) % n], f1[k]]) for k in range(n)]
    bmesh.ops.recalc_face_normals(B.bm, faces=caps + side)
    B.tag(caps, col, mi)
    B.tag(side, edge, mi)


def link_plate(B, mi, a, b, y, w, t, col):
    """a track link between profile points a=(x, z) and b: the outer face + two side faces (6 tris)"""
    dx, dz = b[0] - a[0], b[1] - a[1]
    L = math.hypot(dx, dz) or 1.0
    nx, nz = -dz / L, dx / L          # outward (the loop runs clockwise seen from -y: top run +x)
    o = lambda p, s: (p[0] + nx * s, p[1] + nz * s)
    A, Bq = o(a, t), o(b, t)
    B.quad([(A[0], y - w / 2, A[1]), (Bq[0], y - w / 2, Bq[1]), (Bq[0], y + w / 2, Bq[1]), (A[0], y + w / 2, A[1])], col, mi)
    for s in (-1, 1):
        yy = y + s * w / 2
        q = [(a[0], yy, a[1]), (b[0], yy, b[1]), (Bq[0], yy, Bq[1]), (A[0], yy, A[1])]
        B.quad(q if s < 0 else q[::-1], col, mi)


# ---- THE CAMP ------------------------------------------------------------------------------------------------------------------
@model
def lib_salv_crane_cps4():
    B = Builder(); mi = vc(B, "crane4")
    # the two rails on sleepers (along y, under each leg pair) - 34 u long like the old bogie footprint
    for x in (-30, 30):
        for s in (-1.4, 1.4):
            B.box((x + s, 0, 0.5), (0.8, 40, 1.0), STEEL, mi)
        for k in range(3):
            B.box((x, -16 + k * 16, 0.2), (7, 2.2, 0.4), TIMBER_DK, mi)
        # the bogie: a beam with two wheels each end, buffers
        B.box((x, 0, 2.6), (5, 34, 2.4), GUN, mi)
        for s in (-1, 1):
            for dy in (0, 4.5):
                wheel(B, mi, (x, s * (13 - dy), 1.8), 1.8, 1.6, GUN_DK, None, 8, axis="x")
            B.box((x, s * 17.4, 2.6), (3, 1.0, 1.6), HAZ_Y, mi)
        # the A-frame: two box-section legs, a cross tie, lattice diagonals, a gusset at the top
        for s in (-1, 1):
            beam(B, mi, (x, s * 14, 4), (x, s * 1.6, 70), 2.6, HAZ_Y)
            B.box((x, s * 14, 4.4), (3.6, 3.6, 1.0), GUN_DK, mi)
        for z, half in ((22, 10.2), (44, 6.2)):
            B.box((x, 0, z), (1.4, 2 * half, 1.4), STEEL, mi)
        for (za, ya, zb, yb) in ((6, -12.6, 22, 10.0), (6, 12.6, 22, -10.0), (22, -10.0, 44, 6.0), (22, 10.0, 44, -6.0), (44, -6.0, 66, 2.6), (44, 6.0, 66, -2.6)):
            tube(B, (x, ya, za), (x, yb, zb), 0.45, 3, STEEL, mi)
        B.box((x, 0, 68.5), (3.4, 6, 3.6), HAZ_Y, mi)
    B.finish("lib_salv_crane_cps4", ao=0.3, top=0.24, bounce=0.05)


@model
def lib_salv_craneb_cps4():
    # the crane's top half (same origin; split for the 64 KB cap): girder, trolley, hook, cab, motor box, beacon
    B = Builder(); mi = vc(B, "craneb4")
    # the girder: a box beam with chamfered ends, hazard bands near the ends, side trusses
    B.box((0, 0, 72), (70, 4.4, 4.4), GUN, mi, bevel=0.35)
    for e in (-1, 1):
        stripes(B, mi, e * 35 - (8 if e > 0 else 0), e * 35 + (8 if e < 0 else 0), -2.3, 72, 4.0, 0.2, 4, HAZ_Y, HAZ_K)
        stripes(B, mi, e * 35 - (8 if e > 0 else 0), e * 35 + (8 if e < 0 else 0), 2.3, 72, 4.0, 0.2, 4, HAZ_Y, HAZ_K)
    for s in (-1, 1):
        B.box((0, s * 2.8, 77.6), (66, 0.8, 0.8), STEEL, mi)
        for k in range(8):
            xa = -24 + k * 6
            tube(B, (xa, s * 2.8, 74.2), (xa + 6, s * 2.8, 77.6), 0.3, 3, STEEL, mi)
            tube(B, (xa + 6, s * 2.8, 74.2), (xa + 6, s * 2.8, 77.6), 0.3, 3, STEEL, mi)
    # the trolley riding the girder: a carriage, four wheels, the hoist drum + motor
    B.box((8, 0, 75.6), (9, 7.6, 2.4), GUN_DK, mi)
    for (dx, s) in ((-3, -1), (3, -1), (-3, 1), (3, 1)):
        wheel(B, mi, (8 + dx, s * 3.4, 74.6), 1.1, 0.8, STEEL, None, 6)
    B.cyl((8, 3.2, 78.4), 1.8, 1.8, 6.4, 10, STEEL, mi, rot=(math.pi / 2, 0))
    B.box((8, 3.6, 78.4), (3.4, 2.4, 3.0), AMBER, mi)
    # twin falls down to the hook block, the block, the hook
    for dx in (-1.2, 1.2):
        tube(B, (8 + dx, 0, 76), (8 + dx, 0, 35), 0.25, 4, CABLE, mi)
    B.box((8, 0, 33.4), (4.4, 2.6, 4.2), HAZ_Y, mi)
    B.cyl((8, 1.4, 34.4), 1.6, 1.6, 2.8, 8, STEEL, mi, rot=(math.pi / 2, 0))
    ptube(B, mi, [(8, 0, 31.2), (8, 0, 29.6), (8.4, 0, 28.0), (9.8, 0, 26.6), (11.4, 0, 27.0), (12.0, 0, 28.6), (11.4, 0, 29.6)], 0.55, 5, STEEL)
    # the operator cab on the west leg, ladder up the leg, the motor box, the beacon on the girder
    B.box((-36, -6, 22), (7, 7, 7.6), HAZ_Y, mi)
    B.quad([(-38.8, -9.6, 21.1), (-33.2, -9.6, 21.1), (-33.2, -9.6, 24.9), (-38.8, -9.6, 24.9)], GLASS, mi)
    B.quad([(-39.6, -3.2, 21.1), (-39.6, -8.8, 21.1), (-39.6, -8.8, 24.9), (-39.6, -3.2, 24.9)], GLASS, mi)
    B.box((-36, -6, 26.2), (8.2, 8.2, 0.6), GUN_DK, mi)
    B.box((-36, -6, 17.6), (7.4, 7.4, 1.0), GUN, mi)
    ladder(B, mi, -33, 3, 4, 14, STEEL)
    B.box((-36, 6, 10), (6, 6, 8), GUN, mi)
    for k in range(4): B.quad([(-39.05, 3.95 + k * 1.2, 7), (-39.05, 4.45 + k * 1.2, 7), (-39.05, 4.45 + k * 1.2, 12.4), (-39.05, 3.95 + k * 1.2, 12.4)][::-1], GUN_DK, mi)
    B.box((-39.2, 6, 13.2), (0.4, 4, 1.2), AMBER, mi)
    tube(B, (-36, 6, 14), (-36, 2, 22), 0.3, 4, CABLE, mi)
    B.cyl((0, 0, 74.2), 1.0, 0.8, 1.6, 8, AMBER, mi)
    B.cyl((0, 0, 75.8), 0.5, 0.5, 0.4, 8, GUN_DK, mi)
    B.finish("lib_salv_craneb_cps4", ao=0.3, top=0.24, bounce=0.05)


@model
def lib_salv_board_cps4():
    B = Builder(); mi = vc(B, "board4")
    # the easel: three bevelled legs, a cross brace, feet
    for s in (-1, 1):
        beam(B, mi, (s * 16.5, 3.5, 0), (s * 14.6, 0.6, 31), 1.5, TIMBER_DK)
        B.box((s * 16.5, 3.5, 0.4), (2.6, 2.6, 0.8), GUN_DK, mi)
    beam(B, mi, (0, 9, 0), (0, 1.4, 28.5), 1.3, TIMBER_DK)
    beam(B, mi, (-15.6, 2, 8), (15.6, 2, 8), 1.0, TIMBER)
    tube(B, (0, 6.2, 9), (0, 2.2, 8.4), 0.4, 4, CABLE, mi)
    # the panel: five planks (slightly uneven), a frame round them, the header strip with a stencil band
    for k in range(5):
        B.box((0, 0.05 * (k % 2), 13.4 + k * 3.6), (31, 1.0, 3.4), TIMBER_LT if k % 2 else TIMBER, mi)
    for s in (-1, 1):
        B.box((s * 16.2, -0.3, 21), (1.6, 1.8, 19.4), TIMBER_DK, mi)
        B.box((0, -0.3, 21 + s * 9.6), (34, 1.8, 1.4), TIMBER_DK, mi)
    B.box((0, -1.25, 29.2), (30, 0.3, 1.6), HAZ_K, mi)
    for k in range(9): B.quad([(-12.7 + k * 3, -1.42, 28.85), (-11.3 + k * 3, -1.42, 28.85), (-11.3 + k * 3, -1.42, 29.55), (-12.7 + k * 3, -1.42, 29.55)], CHALK, mi)
    # six slots: a recessed canvas card each, a relief silhouette of its part, a lamp housing + the red lamp (off)
    for k in range(6):
        x, z = -10 + (k % 3) * 10, 24 - (k // 3) * 8
        B.quad([(x - 3.7, -0.55, z - 2.7), (x + 3.7, -0.55, z - 2.7), (x + 3.7, -0.55, z + 2.7), (x - 3.7, -0.55, z + 2.7)], GUN_DK, mi)
        B.quad([(x - 3.3, -0.7, z - 2.3), (x + 3.3, -0.7, z - 2.3), (x + 3.3, -0.7, z + 2.3), (x - 3.3, -0.7, z + 2.3)], CANVAS, mi)
        y = -1.05
        if k == 0:   # plating: a curved plate with rivets
            B.box((x - 0.6, y, z), (3.6, 0.3, 2.2), GUN_DK, mi, rot=0.0)
            for q in range(3): B.box((x - 1.8 + q * 1.2, y - 0.2, z + 0.7), (0.4, 0.2, 0.4), STEEL, mi)
        elif k == 1:   # fins: a swept fin
            B.quad([(x - 2.2, y, z - 1.4), (x + 0.6, y, z - 1.4), (x + 1.6, y, z + 1.4), (x - 0.4, y, z + 1.4)], GUN_DK, mi)
        elif k == 2:   # cells: three cells
            for q in range(3): B.cyl((x - 1.6 + q * 1.4, y + 0.1, z - 1.2), 0.5, 0.5, 2.4, 6, GUN_DK, mi)
        elif k == 3:   # nav: a dish on a mast
            B.cyl((x - 0.5, y, z + 0.4), 1.6, 0.5, 0.4, 8, GUN_DK, mi, rot=(math.pi / 2, 0))
            B.box((x - 0.5, y, z - 1.0), (0.4, 0.3, 2.0), GUN_DK, mi)
        elif k == 4:   # capsule: a ring
            ring(B, mi, (x - 0.5, y, z), 1.4, 0.3, 10, GUN_DK, axis="y", sides=3)
        else:   # core: a rotor disc with a glow eye
            B.cyl((x - 0.5, y + 0.15, z), 1.8, 1.8, 0.3, 10, GUN_DK, mi, rot=(math.pi / 2, 0))
            B.cyl((x - 0.5, y - 0.1, z), 0.6, 0.6, 0.3, 6, STEEL, mi, rot=(math.pi / 2, 0))
        B.cyl((x + 3, -0.95, z + 2), 1.0, 1.0, 0.5, 6, GUN_DK, mi, rot=(math.pi / 2, 0), cap=False)   # the housing
        B.cyl((x + 3, -1.25, z + 2), 0.7, 0.7, 0.4, 6, RED, mi, rot=(math.pi / 2, 0))                 # the lamp (off: red)
    # the chalk shelf + chalk, a clipboard hung on the west leg, a rag
    B.box((0, -1.6, 12.4), (18, 2.2, 0.8), TIMBER_DK, mi)
    for q in range(3): B.box((-4 + q * 2.6, -1.8, 13.0), (1.6, 0.4, 0.4), CHALK, mi, rot=0.2 * q)
    B.box((-15.6, -1.4, 17), (4.4, 0.3, 6), TIMBER_LT, mi)
    B.box((-15.6, -1.6, 17), (3.6, 0.2, 4.8), CHALK, mi)
    B.box((-15.6, -1.7, 19.8), (1.8, 0.4, 0.8), STEEL, mi)
    B.box((6, -1.8, 12.0), (3, 0.5, 1.6), RUST, mi, rot=0.3)
    B.finish("lib_salv_board_cps4", ao=0.22, top=0.2, bounce=0.05)


@model
def lib_salv_lamp_cps4():
    B = Builder(); mi = vc(B, "lamp4")
    # a lit board lamp: a housing ring round a domed green lens (sits over the slot's red lamp)
    # (centred on the prop's y = the red lamp's centre, so it covers it; cpsalv2's box sat 0.6 high)
    B.cyl((0, 0.3, 0.0), 1.25, 1.25, 0.5, 10, GUN_DK, mi, rot=(math.pi / 2, 0))
    B.cyl((0, -0.1, 0.0), 0.95, 0.7, 0.45, 10, GREEN, mi, rot=(math.pi / 2, 0))
    B.box((0, -0.15, 1.1), (2.4, 0.9, 0.25), GUN_DK, mi)   # the hood
    B.finish("lib_salv_lamp_cps4", ao=0.05, top=0.1)


@model
def lib_salv_mast_cps4():
    B = Builder(); mi = vc(B, "mast4")
    # the concrete footing, four legs tapering up, zig-zag bracing per section, the rest platform with a rail
    B.box((0, 0, 0.8), (14, 14, 1.6), CONC, mi, bevel=0.4)
    H = 86.0
    def leg(x, y, z):
        k = 1.6 - 1.2 * z / H
        return (x * k, y * k, z)
    corners = ((-3, -3), (3, -3), (3, 3), (-3, 3))
    for (x, y) in corners:
        tube(B, leg(x, y, 1.6), leg(x, y, H), 0.6, 4, STEEL, mi)
    levels = [1.6, 20, 40, 58, 74, H]
    for i in range(len(levels) - 1):
        za, zb = levels[i], levels[i + 1]
        for c in range(4):
            (x0, y0), (x1, y1) = corners[c], corners[(c + 1) % 4]
            pa, pb = leg(x0, y0, za), leg(x1, y1, zb)
            tube(B, pa, pb, 0.22, 3, STEEL, mi)
            if i % 2 == 1: tube(B, leg(x0, y0, zb), leg(x1, y1, zb), 0.22, 3, STEEL, mi)
    zP = 40
    w = 3 * (1.6 - 1.2 * zP / H) + 3
    B.box((0, 0, zP), (2 * w, 2 * w, 0.5), GUN, mi)
    for s in (-1, 1):
        B.box((0, s * w, zP + 3), (2 * w, 0.3, 0.3), HAZ_Y, mi)
        B.box((s * w, 0, zP + 3), (0.3, 2 * w, 0.3), HAZ_Y, mi)
    ladder(B, mi, 0, -5.6, 1.6, zP - 1.6, STEEL)
    # the whip + beacon, the yagi array, the dish with its feed arm and struts
    B.cyl((0, 0, H), 1.0, 0.25, 16, 6, STEEL, mi)
    B.cyl((0, 0, H + 15.2), 0.9, 0.7, 1.4, 8, RED, mi)
    B.box((0, 0, 80), (0.6, 18, 0.6), STEEL, mi)
    for k in range(3):
        B.box((0, -6 + k * 6, 80), (6 - k * 0.8, 0.3, 0.3), STEEL, mi)
    dish_c = (3.4, -5.2, 66)
    B.cyl(dish_c, 7.5, 1.4, 2.6, 12, HULL_LT, mi, rot=(1.15, 0.25))
    B.cyl((3.2, -4.6, 66.4), 1.6, 1.6, 1.0, 8, GUN, mi, rot=(1.15, 0.25))
    tube(B, (3.4, -5.2, 67), (5.0, -10.6, 69.2), 0.25, 4, STEEL, mi)
    B.box((5.0, -10.8, 69.3), (1.0, 1.0, 1.0), GUN_DK, mi)
    tube(B, (1.0, -1.0, 66), (3.4, -4.6, 66.4), 0.5, 4, GUN, mi)
    # the guy wires with turnbuckles to staked anchor plates
    for (x, y) in ((-34, -30), (34, -26), (0, 38)):
        tube(B, (0, 0, 60), (x, y, 1.2), 0.18, 3, CABLE, mi)
        tb = (x * 0.92, y * 0.92, 1.2 + 58.8 * 0.08)
        B.box(tb, (0.8, 0.8, 1.8), STEEL, mi)
        B.box((x, y, 0.4), (2.4, 2.4, 0.8), GUN_DK, mi)
    # the generator at its foot: a bevelled housing, louvres, a fuel tank, exhaust + rain cap, panel, cable to the mast
    B.box((10, 10, 5.4), (14, 9, 8.8), GUN, mi)
    B.box((10, 10, 0.6), (15, 10, 1.2), GUN_DK, mi)
    for k in range(5): B.quad([(4.9 + k * 2.2, 5.45, 4.2), (6.3 + k * 2.2, 5.45, 4.2), (6.3 + k * 2.2, 5.45, 8.6), (4.9 + k * 2.2, 5.45, 8.6)], GUN_DK, mi)
    B.box((14.6, 5.35, 8.4), (2.2, 0.3, 1.2), GREEN, mi)
    B.box((14.6, 5.35, 6.6), (2.2, 0.3, 1.0), AMBER, mi)
    B.cyl((4.6, 16.2, 3.2), 2.6, 2.6, 11, 8, HAZ_Y, mi, rot=(0, math.pi / 2))
    B.cyl((15.4, 16.2, 3.2), 2.7, 2.7, 0.4, 8, GUN_DK, mi, rot=(0, math.pi / 2), cap=False)
    B.cyl((6, 12.6, 9.8), 0.8, 0.8, 7, 6, STEEL, mi)
    B.cyl((6, 12.6, 16.8), 1.3, 0.2, 0.9, 6, GUN_DK, mi)
    sag(B, mi, (3, 8, 2), (1.2, 1.2, 4), 1.0, 0.35, CABLE, 4)
    B.finish("lib_salv_mast_cps4", ao=0.26, top=0.22, bounce=0.05)


def _tent4(B, mi, L, W, H, rnd, awning):
    """a wall tent: low side walls, a ridge roof that sags between the frame bows, panels + patches, gable ends, a rolled door
    flap at the west gable, the frame poles, guy lines + pegs. Footprint L x W (x by y), ridge H."""
    HW = H * 0.32                     # the side walls' height
    nb = 4                            # frame bays
    jit = {}
    def J(i, j):
        k = (i, j)
        if k not in jit: jit[k] = rnd.uniform(-0.35, 0.35)
        return jit[k]
    def roof(s):
        def fn(u, v):
            x = -L / 2 + L * u
            bay = (u * nb) % 1.0
            sagz = 1.1 * math.sin(bay * math.pi)          # the canvas sags between the bows
            y = s * (W / 2) * (1 - v)
            z = HW + (H - HW) * v - sagz * math.sin(v * math.pi) * 0.9 - sagz * 0.25 * v
            return (x, y + s * 0.0, z + J(round(u * 16), round(v * 4)) * (0 if v in (0.0, 1.0) else 1))
        return fn
    def roofcol(i, j):
        r = rnd.random()
        return PATCH if r < 0.08 else (CANVAS if (i // 2) % 2 == 0 else CANVAS_DK)
    nu, nv = (12, 3) if awning else (16, 4)   # (the mess tent's extras need the bytes: 64 KB cap)
    for s in (-1, 1):
        grid(B, mi, roof(s), nu, nv, roofcol, flip=(s > 0), smooth_=True)
        # the side wall (slightly bellied) and its sod skirt
        grid(B, mi, lambda u, v, s=s: (-L / 2 + L * u, s * (W / 2 + 0.6 * math.sin(v * math.pi) * 0.5), 0.3 + (HW - 0.3) * v), 6 if awning else 8, 1 if awning else 2,
             lambda i, j: CANVAS_DK if j == 0 else CANVAS, flip=(s < 0))
        B.box((0, s * (W / 2 + 0.2), 0.3), (L, 1.0, 0.6), SANDC, mi)
    # gable ends: a pentagon each (the west one has the door: dark opening + rolled flap)
    for e in (-1, 1):
        pts = [(e * L / 2, -W / 2, 0.3), (e * L / 2, W / 2, 0.3), (e * L / 2, W / 2, HW), (e * L / 2, 0, H), (e * L / 2, -W / 2, HW)]
        v = [B.bm.verts.new(p) for p in pts]
        B.tag([B.bm.faces.new(v if e > 0 else v[::-1])], CANVAS_DK, mi)
    B.quad([(-L / 2 - 0.15, -W * 0.18, 0.3), (-L / 2 - 0.15, W * 0.18, 0.3), (-L / 2 - 0.15, W * 0.12, H * 0.72), (-L / 2 - 0.15, -W * 0.12, H * 0.72)], SOOT, mi)
    B.cyl((-L / 2 - 0.9, -W * 0.2, H * 0.74), 1.0, 1.0, W * 0.4, 8, CANVAS, mi, rot=(-math.pi / 2, 0))
    for q in (-1, 1): tube(B, (-L / 2 - 0.9, q * W * 0.12, H * 0.8), (-L / 2 - 0.9, q * W * 0.12, H * 0.62), 0.12, 3, CABLE, mi)
    # the frame: ridge pole, bows at each bay, gable poles; guy lines from each bow eave to pegs
    tube(B, (-L / 2 - 1, 0, H + 0.4), (L / 2 + 1, 0, H + 0.4), 0.45, 4, TIMBER_DK, mi)
    for e in (-1, 1):
        B.cyl((e * L / 2, 0, 0), 0.55, 0.55, H + 2.6, 6, TIMBER_DK, mi, cap=False)
    for b in range(0, nb + 1, 2 if awning else 1):
        x = -L / 2 + L * b / nb
        for s in ((1,) if awning else (-1, 1)):   # (the mess tent's south side is the awning + table)
            tube(B, (x, s * W / 2, HW + 0.2), (x, s * (W / 2 + 9), 0.3), 0.12, 3, CABLE, mi)
            tube(B, (x, s * (W / 2 + 9), -0.5), (x, s * (W / 2 + 8.6), 1.6), 0.35, 4, TIMBER_DK, mi)
            if not awning: B.box((x, s * (W / 2 + 0.25), HW * 0.5), (0.6, 0.5, HW), TIMBER_DK, mi)
    for e in (-1, 1):
        for t in (-1, 1):
            tube(B, (e * L / 2, 0, H + 1.5), (e * (L / 2 + 10), t * (W / 2 + 4), 0.3), 0.14, 3, CABLE, mi)
            B.box((e * (L / 2 + 10), t * (W / 2 + 4), 0.7), (0.7, 0.7, 1.6), TIMBER_DK, mi)
    # a patch or two sewn on (proud quads) and a bedroll at the door
    for k in range(2):
        x = rnd.uniform(-L * 0.3, L * 0.3); v = rnd.uniform(0.25, 0.6)
        p = roof(-1)
        a, b2, c, d = p((x + L / 2 - 2.5) / L, v - 0.1), p((x + L / 2 + 2.5) / L, v - 0.1), p((x + L / 2 + 2.5) / L, v + 0.1), p((x + L / 2 - 2.5) / L, v + 0.1)
        B.quad([(a[0], a[1] - 0.25, a[2] + 0.1), (b2[0], b2[1] - 0.25, b2[2] + 0.1), (c[0], c[1] - 0.25, c[2] + 0.1), (d[0], d[1] - 0.25, d[2] + 0.1)], PATCH, mi)
    B.cyl((-L / 2 - 4, W * 0.3, 1.2), 1.2, 1.2, 7, 8, hx("#6A7A5A"), mi, rot=(math.pi / 2, 0))
    if awning:
        # the awning: a sloped canvas on two poles off the south side, a scalloped valance, guy lines
        y0, y1, zh, zl = -W / 2, -W / 2 - 15, H * 0.8, H * 0.66
        grid(B, mi, lambda u, v: (-L * 0.42 + L * 0.84 * u, y0 + (y1 - y0) * v, zh + (zl - zh) * v - 0.8 * math.sin(u * math.pi * 3 % math.pi) * v), 9, 2,
             lambda i, j: CANVAS if i % 2 == 0 else hx("#B8534A"), smooth_=True)
        for k in range(9):
            xa = -L * 0.42 + L * 0.84 * k / 9; xb = xa + L * 0.84 / 9
            B.quad([(xa, y1, zl), (xb, y1, zl), ((xa + xb) / 2, y1, zl - 1.8)], hx("#B8534A") if k % 2 else CANVAS, mi)
        for x in (-L * 0.42, L * 0.42):
            B.cyl((x, y1, 0), 0.5, 0.5, zl, 6, TIMBER_DK, mi, cap=False)
            tube(B, (x, y1, zl), (x * 1.15, y1 - 8, 0.3), 0.12, 3, CABLE, mi)
            B.box((x * 1.15, y1 - 8, 0.7), (0.7, 0.7, 1.6), TIMBER_DK, mi)
        # the trestle table with a cloth, mugs and a pot; two benches; a lantern hung under the awning
        ty = -W / 2 - 8
        B.box((0, ty, 5.6), (18, 7, 0.8), TIMBER, mi, bevel=0.15)
        for x in (-7, 7):
            for s in (-1, 1): tube(B, (x - 1.6 * s, ty - 2.6, 0), (x + 1.6 * s, ty + 2.6, 5.2), 0.35, 4, TIMBER_DK, mi)
        B.box((-2, ty, 6.05), (8, 6, 0.1), hx("#D8D0BC"), mi)
        for (x, y) in ((-6, -1.6), (-3.5, 1.2), (4, -1.0), (6.2, 1.6)):
            B.cyl((x, ty + y, 6.0), 0.55, 0.5, 1.2, 6, MUG, mi)
        B.cyl((2, ty + 0.6, 6.0), 1.4, 1.2, 1.8, 8, GUN_DK, mi)
        for s in (-1, 1):
            B.box((0, ty + s * 6.4, 3.2), (16, 2.0, 0.6), TIMBER_DK, mi)
            for x in (-6.5, 6.5): B.box((x, ty + s * 6.4, 1.5), (0.6, 1.6, 3.0), TIMBER_DK, mi)
        tube(B, (0, y1 * 0.5 + y0 * 0.5, zh - 0.6), (0, y1 * 0.5 + y0 * 0.5, zh - 3.2), 0.08, 3, CABLE, mi)
        B.cyl((0, y1 * 0.5 + y0 * 0.5, zh - 5.2), 0.8, 0.8, 2.0, 6, AMBER, mi)
        B.cyl((0, y1 * 0.5 + y0 * 0.5, zh - 3.2), 1.0, 0.3, 0.5, 6, GUN_DK, mi)


@model
def lib_salv_tent_cps4():
    B = Builder(); mi = vc(B, "tent4")
    _tent4(B, mi, 34, 26, 20, random.Random(SEED + 6), False)
    B.finish("lib_salv_tent_cps4", ao=0.24, top=0.24, bounce=0.06)


@model
def lib_salv_tentb_cps4():
    B = Builder(); mi = vc(B, "tentb4")
    _tent4(B, mi, 48, 32, 25, random.Random(SEED + 7), True)
    B.finish("lib_salv_tentb_cps4", ao=0.24, top=0.24, bounce=0.06)


@model
def lib_salv_tractor_cps4():
    B = Builder(); mi = vc(B, "tractor4")
    # the track loops: link plates round a rear sprocket, a front idler and five road wheels; a fender over each
    for s in (-1, 1):
        y = s * 11
        xs, xi, rr, zc = 16.0, -17.0, 3.9, 4.9
        loop = []
        n_top, n_bot = 8, 7
        for k in range(n_top): loop.append((xi + (xs - xi) * k / (n_top - 1), zc + rr))
        for k in range(1, 6): a = math.pi / 2 - math.pi * k / 6; loop.append((xs + math.cos(a) * rr, zc + math.sin(a) * rr))
        for k in range(n_bot): loop.append((xs - (xs - xi) * k / (n_bot - 1), zc - rr))
        for k in range(1, 6): a = -math.pi / 2 - math.pi * k / 6; loop.append((xi + math.cos(a) * rr, zc + math.sin(a) * rr))
        for k, p in enumerate(loop):
            link_plate(B, mi, p, loop[(k + 1) % len(loop)], y, 7.6, 1.0, STEEL if k % 2 else GUN_DK)
        wheel(B, mi, (xs, y, zc), 3.6, 6.4, GUN, STEEL, 10)
        wheel(B, mi, (xi, y, zc), 3.4, 6.4, GUN, STEEL, 10)
        for k in range(4): wheel(B, mi, (-9 + k * 6, y, 3.2), 2.2, 6.0, GUN_DK, None, 8)
        B.box((0, y, 10.4), (40, 8.4, 0.6), AMBER, mi)
        B.box((-19.6, y, 9.4), (1.0, 8.4, 2.4), AMBER, mi, rot=0.0)
        B.box((0, y + s * 4.0, 9.4), (40, 0.4, 2.0), GUN_DK, mi)
    B.finish("lib_salv_tractor_cps4", ao=0.3, top=0.24, bounce=0.05)


@model
def lib_salv_tractorb_cps4():
    # the tractor's body + cab + winch (same origin; split for the 64 KB cap)
    B = Builder(); mi = vc(B, "tractorb4")
    # the body: chassis, louvred hood, grille + headlights, engine side panels, exhaust stack with a rain cap
    B.box((0, 0, 7.6), (36, 14, 3.4), GUN_DK, mi)
    B.box((-8, 0, 13.4), (22, 15, 8.0), AMBER, mi, bevel=0.6)
    for k in range(6): B.quad([(-14.6 + k * 2.4, -5, 17.45), (-13.4 + k * 2.4, -5, 17.45), (-13.4 + k * 2.4, 5, 17.45), (-14.6 + k * 2.4, 5, 17.45)][::-1], GUN_DK, mi)
    for s in (-1, 1):
        for k in range(4):
            q = [(-13 + k * 3.2, s * 7.55, 11.1), (-11 + k * 3.2, s * 7.55, 11.1), (-11 + k * 3.2, s * 7.55, 15.7), (-13 + k * 3.2, s * 7.55, 15.7)]
            B.quad(q if s < 0 else q[::-1], GUN_DK, mi)
    B.box((-19.2, 0, 13.2), (0.6, 12, 6.4), GUN_DK, mi)
    for k in range(6): B.quad([(-19.55, -5.3 + k * 2, 10.5), (-19.55, -4.7 + k * 2, 10.5), (-19.55, -4.7 + k * 2, 15.9), (-19.55, -5.3 + k * 2, 15.9)][::-1], STEEL, mi)
    for s in (-1, 1):
        B.cyl((-20.4, s * 5.6, 17.4), 1.2, 1.2, 1.2, 6, GUN, mi, rot=(0, math.pi / 2), cap=False)
        B.cyl((-20.7, s * 5.6, 17.4), 0.9, 0.9, 0.3, 6, hx("#FFF2C0"), mi, rot=(0, math.pi / 2))
    B.cyl((-10, 5, 17), 0.9, 0.9, 10, 6, GUN_DK, mi)
    B.cyl((-10, 5, 27.2), 1.4, 0.4, 0.8, 6, GUN_DK, mi)
    # the cab: deck, seat with back, two steering levers, roll cage (tubes), the sun canopy with a fringe
    B.box((8, 0, 10.6), (14, 15, 1.2), GUN, mi)
    B.box((10, 0, 13.2), (5, 7, 2.4), hx("#4A3A2E"), mi)
    B.box((12.6, 0, 16.8), (1.2, 7, 5.4), hx("#4A3A2E"), mi)
    for s in (-1, 1):
        tube(B, (4.6, s * 2.2, 11.2), (5.6, s * 2.0, 16.4), 0.3, 4, STEEL, mi)
        B.cyl((5.6, s * 2.0, 16.4), 0.55, 0.55, 1.0, 6, HAZ_K, mi)
    for (x0, x1) in ((2.4, 3.2), (14.2, 13.4)):
        for s in (-1, 1):
            tube(B, (x0, s * 7, 11.2), (x1, s * 7, 30.4), 0.5, 5, GUN, mi)
    for s in (-1, 1): tube(B, (3.2, s * 7, 30.4), (13.4, s * 7, 30.4), 0.5, 5, GUN, mi)
    tube(B, (3.2, -7, 30.4), (3.2, 7, 30.4), 0.5, 5, GUN, mi)
    tube(B, (13.4, -7, 30.4), (13.4, 7, 30.4), 0.5, 5, GUN, mi)
    grid(B, mi, lambda u, v: (2.4 + 12 * u, -8 + 16 * v, 31.0 - 0.5 * math.sin(v * math.pi)), 3, 4, lambda i, j: CANVAS if j % 2 == 0 else CANVAS_DK, flip=True)
    for k in range(8): B.quad([(2.4 + k * 1.5, -8, 31.0), (3.9 + k * 1.5, -8, 31.0), (3.15 + k * 1.5, -8, 29.8)], CANVAS_DK, mi)
    # the winch drum behind (cable wound on, a hook out), its frame; jerrycans + a toolbox on the rear deck
    B.cyl((22, 7.4, 12), 4, 4, 14.8, 12, STEEL, mi, rot=(math.pi / 2, 0))
    for yy in (-7.1, 8.1): B.cyl((22, yy, 12), 5.2, 5.2, 1.0, 12, GUN, mi, rot=(math.pi / 2, 0))
    B.cyl((22, 6.2, 12), 4.5, 4.5, 12.4, 12, CABLE, mi, rot=(math.pi / 2, 0))
    for s in (-1, 1): B.box((19, s * 8.0, 10.4), (8, 1.2, 8), GUN_DK, mi)
    tube(B, (25.6, 0, 9.6), (27.4, 0, 3.6), 0.3, 4, CABLE, mi)
    ptube(B, mi, [(27.4, 0, 3.6), (27.4, 0, 2.6), (28.0, 0, 1.6), (29.0, 0, 1.8), (29.2, 0, 2.8)], 0.5, 5, STEEL)
    for k in range(2):
        B.box((15.2, -5 + k * 3.4, 13.6), (2.4, 3.0, 4.4), RED if k == 0 else hx("#5A6A3A"), mi)
    B.box((15.4, 5, 12.6), (3.0, 4.4, 2.6), GUN, mi)
    B.finish("lib_salv_tractorb_cps4", ao=0.3, top=0.24, bounce=0.05)


# ---- THE FURROW ----------------------------------------------------------------------------------------------------------------
@model
def lib_salv_winch_cps4():
    B = Builder(); mi = vc(B, "winch4")
    # the skid: two channel runners with turned-up ends, cross members, hazard edge strips, a deck plate
    for s in (-1, 1):
        B.box((0, s * 6, 1.2), (22, 2.0, 2.4), GUN_DK, mi)
        B.box((-11.6, s * 6, 2.2), (2.4, 2.0, 2.0), GUN_DK, mi, rot=0.0)
        B.box((0, s * 7.1, 2.6), (22, 0.3, 0.8), HAZ_Y, mi)
    for x in (-8, 0, 8): B.box((x, 0, 2.0), (2.0, 12, 1.0), GUN, mi)
    B.box((-2, 0, 2.7), (16, 11, 0.4), STEEL, mi)
    # the drum: flanges, the barrel, cable wraps (rings), cheeks with bearings
    B.cyl((0, 7.0, 9), 4.5, 4.5, 14, 12, STEEL, mi, rot=(math.pi / 2, 0))
    for yy in (-6.6, 7.6): B.cyl((0, yy, 9), 6.0, 6.0, 1.0, 14, GUN, mi, rot=(math.pi / 2, 0))
    B.cyl((0, 5.8, 9), 4.9, 4.9, 11.6, 12, CABLE, mi, rot=(math.pi / 2, 0), cap=False)          # the cable wound on
    for k in range(3): B.cyl((0, -3.4 + k * 4.0, 9), 5.2, 5.2, 0.7, 12, CABLE, mi, rot=(math.pi / 2, 0), cap=False)   # proud wraps
    for s in (-1, 1):
        B.box((0, s * 7.6, 7.2), (11, 1.4, 9.4), GUN, mi)
        B.cyl((0, 8.6 if s > 0 else -7.6, 9), 1.6, 1.6, 1.0, 8, GUN_DK, mi, rot=(math.pi / 2, 0))
    # the gearbox + finned motor, the control box with its green lamp + a red stop button, the hand crank
    B.box((-6.6, 0, 6.2), (4.4, 9, 7), GUN, mi, bevel=0.4)
    B.cyl((-15.4, 0, 6.8), 3.2, 3.2, 6.6, 10, GUN_DK, mi, rot=(0, math.pi / 2))
    for k in range(3): B.cyl((-14.0 + k * 1.8, 0, 6.8), 3.6, 3.6, 0.5, 10, GUN, mi, rot=(0, math.pi / 2), cap=False)
    B.box((-12.1, 0, 10.4), (3, 3, 1.2), GUN_DK, mi)
    B.box((-10, 6.8, 9.4), (4, 1.6, 4.6), HAZ_Y, mi)
    B.box((-10, 7.7, 10.6), (1.2, 0.3, 1.2), GREEN, mi)
    B.cyl((-10, 7.6, 8.4), 0.6, 0.6, 0.6, 6, RED, mi, rot=(math.pi / 2, 0))
    tube(B, (9, 0, 2.6), (15.4, 0, 9), 0.9, 5, GUN, mi)
    B.box((15.6, 0, 9.2), (3, 6, 1.4), HAZ_Y, mi)
    # the anchor stakes, each with a ring head and a short tie to the skid
    for (x, y) in ((-12, -9), (-12, 9), (12, -9), (12, 9)):
        B.cyl((x, y, -2), 0.8, 0.5, 6, 6, STEEL, mi)
        B.cyl((x, y, 3.6), 1.1, 1.1, 0.6, 6, STEEL, mi)
        tube(B, (x, y, 3.9), (x * 0.92, y * 0.75, 2.4), 0.2, 3, STEEL, mi)
    tube(B, (0, 0, 13.5), (0, -40, 26), 0.35, 4, CABLE, mi)   # the line out to the rib (unchanged)
    B.finish("lib_salv_winch_cps4", ao=0.28, top=0.24, bounce=0.05)


@model
def lib_salv_rib_cps4():
    B = Builder(); mi = vc(B, "rib4")
    rnd = random.Random(SEED + 8)
    # a smooth swept I-section arch: shared rings of a 12-point I profile (flanges 7 wide, web 1.4), 14 stations
    n = 14
    def C(t):
        return (-46 + 92 * t, 4 + math.sin(t * math.pi) * 22 - t * 6)
    prof = [(-3.5, 3.9), (3.5, 3.9), (3.5, 2.5), (0.7, 2.5), (0.7, -2.5), (3.5, -2.5), (3.5, -3.9), (-3.5, -3.9), (-3.5, -2.5), (-0.7, -2.5), (-0.7, 2.5), (-3.5, 2.5)]
    rings = []
    for k in range(n + 1):
        t = k / n
        x, z = C(t)
        x2, z2 = C(min(1, t + 0.01)); x1, z1 = C(max(0, t - 0.01))
        ang = math.atan2(z2 - z1, x2 - x1)
        nx, nz = -math.sin(ang), math.cos(ang)
        rings.append([B.bm.verts.new((x + nx * d, w, z + nz * d)) for (w, d) in prof])
    for k in range(n):
        for j in range(12):
            j2 = (j + 1) % 12
            f = B.bm.faces.new([rings[k][j], rings[k][j2], rings[k + 1][j2], rings[k + 1][j]])
            outer = j in (0, 6)
            col = (HULL_LT if (k % 5) else ASH) if (j in (0, 1, 5, 6, 7, 11)) else GUN
            if rnd.random() < 0.08: col = BURN
            B.tag([f], col, mi)
    for end in (0, n):
        v = rings[end]
        B.tag([B.bm.faces.new(v if end == n else v[::-1])], BURN, mi)
    # flanged lightening holes in the web (dark disc + lip, both faces), gold seam plates, rivet rows on the top flange
    for k in range(5):
        t = (k + 0.5) / 5
        x, z = C(t)
        disc(B, mi, (x, -0.76, z), 1.7, 10, WIN, "-y")             # (proud of the web faces at y -0.7 / +0.7)
        annulus(B, mi, (x, -0.78, z), 1.7, 2.2, 10, PEARL)
        disc(B, mi, (x, 0.76, z), 1.7, 10, WIN, "+y")
    for t in (0.33, 0.66):
        x, z = C(t)
        B.box((x, 0, z), (2.4, 7.4, 8.2), GOLD_DK, mi, rot=0.0)
    for k in range(14):
        t = 0.04 + 0.9 * k / 13
        x, z = C(t)
        x2, z2 = C(t + 0.01)
        ang = math.atan2(z2 - z, x2 - x)
        for s in (-1, 1):   # (a rivet head = one proud quad on the top flange)
            cx, cz = x - math.sin(ang) * 3.96, z + math.cos(ang) * 3.96
            ux, uz = math.cos(ang) * 0.3, math.sin(ang) * 0.3
            B.quad([(cx - ux, s * 2.6 - 0.3, cz - uz), (cx + ux, s * 2.6 - 0.3, cz + uz), (cx + ux, s * 2.6 + 0.3, cz + uz), (cx - ux, s * 2.6 + 0.3, cz - uz)], STEEL, mi)
    # the torn end: teeth bent out, a curled flange strip, scattered fragments; the drift over its foot
    xe, ze = C(1.0)
    for k in range(5):
        box_y(B, (xe + 1 + rnd.uniform(0, 3), rnd.uniform(-3, 3), ze - 3 + k * 1.6), (rnd.uniform(3, 5), 1.0, 1.0), BURN, mi, rnd.uniform(-0.7, 0.7))
    ptube(B, mi, [(xe, 3.5, ze + 3.9), (xe + 3, 4.6, ze + 4.6), (xe + 5, 6.4, ze + 3.2), (xe + 5.4, 7.8, ze + 1.0)], 0.5, 4, HULL_LT)
    for k in range(5):
        B.box((xe + rnd.uniform(4, 14), rnd.uniform(-8, 8), 0.3), (rnd.uniform(1.5, 3.5), rnd.uniform(1, 2.5), 0.5), rnd.choice((HULL_LT, ASH, BURN)), mi, rot=rnd.uniform(0, 3))
    B.blob((-46, 0, -1), (15, 11, 4.5), 1, 1.0, SANDC, mi, rnd=rnd, amp=0.22)
    B.finish("lib_salv_rib_cps4", ao=0.3, top=0.24, bounce=0.05)


@model
def lib_salv_cage_cps4():
    B = Builder(); mi = vc(B, "cage4")
    # the base plate (chequer strips), a hazard band border, angle-iron corner posts, top + mid frames, mesh sides (open front)
    B.box((0, 0, 0.6), (26, 26, 1.2), GUN, mi, bevel=0.25)
    for k in range(5): B.quad([(-8.25 + k * 4, -10, 1.24), (-7.75 + k * 4, -10, 1.24), (-7.75 + k * 4, 10, 1.24), (-8.25 + k * 4, 10, 1.24)], GUN_DK, mi)
    for k in range(4):   # the hazard band: single top quads
        a = k * math.pi / 2
        cx, cy = math.cos(a) * 12.0, math.sin(a) * 12.0
        n = 8
        for q in range(n):
            u0, u1 = -12.8 + 25.6 * q / n, -12.8 + 25.6 * (q + 1) / n
            if k % 2 == 0: pts = [(cx - 0.8, u0, 1.26), (cx + 0.8, u0, 1.26), (cx + 0.8, u1, 1.26), (cx - 0.8, u1, 1.26)]
            else: pts = [(u0, cy - 0.8, 1.26), (u1, cy - 0.8, 1.26), (u1, cy + 0.8, 1.26), (u0, cy + 0.8, 1.26)]
            B.quad(pts, HAZ_Y if q % 2 == 0 else HAZ_K, mi)
    for (x, y) in ((-12, -12), (12, -12), (12, 12), (-12, 12)):
        sx, sy = (1 if x < 0 else -1), (1 if y < 0 else -1)
        B.box((x, y + sy * 0.6, 11.2), (1.6, 0.4, 20), STEEL, mi)
        B.box((x + sx * 0.6, y, 11.2), (0.4, 1.6, 20), STEEL, mi)
        B.box((x, y, 1.6), (3.0, 3.0, 0.6), GUN_DK, mi)
    for z in (11.0, 21.0):
        for s in (-1, 1):
            B.box((0, s * 12, z), (26, 1.4, 1.4), STEEL, mi)
            B.box((s * 12, 0, z), (1.4, 26, 1.4), STEEL, mi)
    # mesh on the back and the sides (thin bars), the front left open (the plate sits inside)
    for k in range(5):
        u = -9 + 18 * k / 4
        tube(B, (u, 12.2, 1.4), (u, 12.2, 20.4), 0.16, 4, STEEL, mi)
        for s in (-1, 1): tube(B, (s * 12.2, u, 1.4), (s * 12.2, u, 20.4), 0.16, 4, STEEL, mi)
    for z in (5.5, 16.0):
        tube(B, (-11.6, 12.2, z), (11.6, 12.2, z), 0.16, 4, STEEL, mi)
        for s in (-1, 1): tube(B, (s * 12.2, -11.6, z), (s * 12.2, 11.6, z), 0.16, 4, STEEL, mi)
    # the lifting eye over the top cross, a chain of links up to the rib (the old line's path)
    B.box((0, 0, 21.0), (1.4, 24, 1.4), STEEL, mi)
    ring(B, mi, (0, 0, 23.0), 1.4, 0.4, 8, GUN_DK, axis="y", sides=4)
    a, b = Vector((0, 0, 24.4)), Vector((0, -30, 40))
    nL = 8
    for k in range(nL):
        t = (k + 0.5) / nL
        p = a.lerp(b, t)
        p.z -= 3.0 * 4 * t * (1 - t)
        ring(B, mi, (p.x, p.y, p.z), 1.0, 0.24, 5, STEEL, axis="x" if k % 2 else "z", sides=3)
    B.finish("lib_salv_cage_cps4", ao=0.24, top=0.22, bounce=0.05)


@model
def lib_salv_stack_cps4():
    B = Builder(); mi = vc(B, "stack4")
    rnd = random.Random(SEED + 9)
    # the pallet: three skids, top slats
    for y in (-7, 0, 7): B.box((0, y, 0.9), (30, 2.6, 1.8), TIMBER_DK, mi)
    for k in range(7): B.box((-13 + k * 4.33, 0, 2.1), (3.2, 19, 0.6), TIMBER if k % 2 else TIMBER_LT, mi)
    # seven curved plates (each a bent grid sheet with a gold edge on the long sides), nested
    for k in range(7):
        z0 = 2.6 + k * 1.55
        dx, dy, rot = rnd.uniform(-1.2, 1.2), rnd.uniform(-0.8, 0.8), rnd.uniform(-0.04, 0.04)
        Lp, Wp = 29 - k * 0.5, 17.5 - k * 0.3
        cr, sr = math.cos(rot), math.sin(rot)
        def P(u, v, top, Lp=Lp, Wp=Wp, z0=z0, dx=dx, dy=dy, cr=cr, sr=sr):
            x = -Lp / 2 + Lp * u; y = -Wp / 2 + Wp * v
            z = z0 + 1.6 * math.sin(u * math.pi) + (0.9 if top else 0.0)
            return (dx + cr * x - sr * y, dy + sr * x + cr * y, z)
        col = HULL_LT if k % 2 else PEARL
        grid(B, mi, lambda u, v: P(u, v, True), 6, 1, lambda i, j: col, smooth_=True)
        grid(B, mi, lambda u, v: P(u, v, False), 6, 1, lambda i, j: col, flip=True)
        for v in (0.0, 1.0):
            pts = [P(u / 6, v, True) for u in range(7)]
            for q in range(6):
                a, b = pts[q], pts[q + 1]
                B.quad([a, b, (b[0], b[1], b[2] - 0.9), (a[0], a[1], a[2] - 0.9)], GOLD_DK if v == 0 else GOLD, mi)
        for u in (0.0, 1.0):
            a, b = P(u, 0, True), P(u, 1, True)
            B.quad([a, b, (b[0], b[1], b[2] - 0.9), (a[0], a[1], a[2] - 0.9)], GUN_DK, mi)
    # two ratchet straps over the top, their buckles; corner guards; the tag on a string
    top = 2.6 + 6 * 1.55 + 0.9 + 1.6
    for x in (-8, 8):
        zt = top * 0.9 + 1.6 * math.sin((x + 14.5) / 29 * math.pi) * 0.4
        B.box((x, 0, zt + 0.15), (2.2, 19.6, 0.25), HAZ_K, mi)
        for s in (-1, 1): B.box((x, s * 9.9, zt / 2 + 0.6), (2.2, 0.25, zt), HAZ_K, mi)
        B.box((x, -10.1, zt * 0.55), (2.8, 0.8, 2.2), STEEL, mi, bevel=0.2)
    for (x, y) in ((-14.6, -9), (14.6, -9), (-14.6, 9), (14.6, 9)):
        B.box((x, y, 8), (1.4, 1.4, 11), AMBER, mi)
    B.box((0, -10.3, 7.4), (5, 0.25, 3.6), AMBER, mi)
    B.box((0, -10.45, 7.8), (3.6, 0.1, 0.5), GUN_DK, mi)
    tube(B, (0, -10.2, 9.2), (-8, -10.0, zt * 0.9), 0.08, 3, CABLE, mi)
    B.finish("lib_salv_stack_cps4", ao=0.26, top=0.24, bounce=0.06)


@model
def lib_salv_shelter_cps4():
    B = Builder(); mi = vc(B, "shelter4")
    rnd = random.Random(SEED + 10)
    # a thick curved hull plate: front skin (panels), back skin, a torn jagged top edge; seams, rivets; ribs + gussets behind
    r, a0, a1, n = 30.0, -0.6, 0.6, 12
    tops = [26 - abs(k - n / 2) * 1.2 + rnd.uniform(-2.5, 2.5) * (1 if 0 < k < n else 0) for k in range(n + 1)]
    def F(k, z, off=0.0):
        a = a0 + (a1 - a0) * k / n
        rr = r + off                        # (off > 0: behind the front skin, toward +y)
        return (math.sin(a) * rr, math.cos(a) * rr - r, z)
    for k in range(n):
        for (z0, z1, i) in ((0, 9, 0), (9, 18, 1)):
            col = HULL if (k // 2 + i) % 2 else HULL_LT
            if rnd.random() < 0.2: col = ASH
            B.quad([F(k, z0), F(k + 1, z0), F(k + 1, z1), F(k, z1)], col, mi)
            B.quad([F(k, z1, 1.6), F(k + 1, z1, 1.6), F(k + 1, z0, 1.6), F(k, z0, 1.6)], GUN, mi)
        # the upper band runs up to the torn edge
        B.quad([F(k, 18), F(k + 1, 18), F(k + 1, tops[k + 1]), F(k, tops[k])], BURN if rnd.random() < 0.35 else HULL_LT, mi)
        B.quad([F(k, tops[k], 1.6), F(k + 1, tops[k + 1], 1.6), F(k + 1, 18, 1.6), F(k, 18, 1.6)], GUN, mi)
        B.quad([F(k, tops[k]), F(k + 1, tops[k + 1]), F(k + 1, tops[k + 1], 1.6), F(k, tops[k], 1.6)], SOOT, mi)
    for e in (0, n):
        B.quad([F(e, 0), F(e, tops[e]), F(e, tops[e], 1.6), F(e, 0, 1.6)], BURN, mi)
    for z in (9, 18):
        for k in range(n):
            a, b = F(k, z, -0.15), F(k + 1, z, -0.15)
            B.quad([(a[0], a[1], z - 0.35), (b[0], b[1], z - 0.35), (b[0], b[1], z + 0.35), (a[0], a[1], z + 0.35)], GOLD_DK, mi)
        for k in range(0, n + 1, 2):
            p = F(k, z + 1.6, -0.2)
            B.box(p, (0.6, 0.3, 0.6), STEEL, mi)
    for k in (3, 9):
        a = a0 + (a1 - a0) * k / n
        bx, by = math.sin(a) * (r + 2.6), math.cos(a) * (r + 2.6) - r
        B.box((bx, by, 11), (1.8, 2.0, 22), GUN, mi, rot=-a)
        B.quad([(bx, by + 0.6, 0.2), (bx, by + 7.0, 0.2), (bx, by + 0.6, 7)], GUN_DK, mi)
        B.box((bx, by + 4.6, 0.6), (3, 6, 1.2), GUN_DK, mi)
    # the drift banked against the windward face, a torn strip of tarp tied to a rib
    B.blob((0, -6, -2), (21, 8.5, 6.5), 2, 1.0, SANDC, mi, rnd=rnd, amp=0.25)
    B.blob((15, -3, -1.5), (7, 5, 3), 1, 1.0, SANDC, mi, rnd=rnd, amp=0.25)
    B.quad([(-9, 3.2, 20), (-2, 3.0, 19.0), (-3, 4.5, 12), (-9.6, 4.0, 13)], hx("#6A7A5A"), mi)
    B.finish("lib_salv_shelter_cps4", ao=0.28, top=0.24, bounce=0.06)


FIN4 = [(0, 0), (18, 0), (30, 26), (24, 30), (8, 12), (0, 9)]


@model
def lib_salv_fin_cps4():
    B = Builder(); mi = vc(B, "fin4")
    rnd = random.Random(SEED + 12)
    # a tapered fin lying on its side: a thick core slab + thinner edge bevel band (the outline offset), a gold leading edge
    def place(s, t, w):
        return Vector((s - 15, w, 3 + t * 0.55))
    slab4(B, FIN4, 2.4, place, HULL_LT, GOLD, mi)
    inner = [(3, 2), (16.5, 2), (26, 23), (23, 26), (8.6, 10), (3, 8)]
    slab4(B, inner, 3.4, place, HULL, HULL_LT, mi)
    ptube(B, mi, [place(18, 0, 0), place(30, 26, 0), place(24, 30, 0)], 1.5, 5, GOLD)   # the rounded leading edge
    for k in range(5):
        s, t = rnd.uniform(6, 22), rnd.uniform(3, 18)
        B.box(place(s, t, -1.85), (rnd.uniform(2, 5), 0.2, rnd.uniform(0.5, 1.2)), rnd.choice((BURN, SOOT, ASH)), mi, rot=0.0)
    # the root: a fairing block with a torn bracket, bolts, bent tabs; the dead running-light housing at the tip
    B.box((-6, 0, 3.4), (20, 6.4, 3.4), GUN, mi, bevel=0.4)
    for k in range(6): B.cyl((-14 + k * 3.2, -3.3, 3.4), 0.55, 0.55, 0.5, 6, STEEL, mi, rot=(math.pi / 2, 0))
    for k in range(4):
        box_y(B, (-16.6 - rnd.uniform(0, 2), (-1.5, 0.8, 2.0, -0.4)[k], 2.4 + k * 0.8), (2.6, 1.2, 0.9), BURN, mi, rnd.uniform(-0.8, 0.8))
    B.cyl((13, 1.2, 19.6), 1.6, 1.6, 2.4, 8, GUN_DK, mi, rot=(math.pi / 2, 0))
    B.cyl((13, -1.6, 19.6), 1.1, 1.1, 0.6, 8, LIT_DIM, mi, rot=(math.pi / 2, 0))
    # half-sunk in sand: a drift on its root side, a few scattered bolts
    B.blob((-12, 0, -1), (12, 9, 3.6), 2, 1.0, SANDC, mi, rnd=rnd, amp=0.22)
    for k in range(3): B.cyl((-2 + k * 6, -8 + k, 0.3), 0.5, 0.5, 0.6, 6, STEEL, mi)
    B.finish("lib_salv_fin_cps4", ao=0.26, top=0.24, bounce=0.06)


@model
def lib_salv_nest_cps4():
    B = Builder(); mi = vc(B, "nest4")
    rnd = random.Random(SEED + 11)
    # the bowl: a sand mound with a dished top, grey down in the hollow
    B.blob((0, 0, -3), (29, 29, 6.5), 2, 1.0, SANDC, mi, rnd=rnd, amp=0.18)
    B.blob((0, 0, 0.2), (15, 15, 3), 2, 1.0, hx("#8C8478"), mi, rnd=rnd, amp=0.3)
    # torn plates leaning in round it: each a jagged-topped slab, tilted toward the centre
    for k in range(16):
        a = 2 * math.pi * k / 16 + rnd.uniform(-0.1, 0.1)
        r = rnd.uniform(26, 31)
        h = rnd.uniform(10, 20)
        w = rnd.uniform(8, 14)
        lean = rnd.uniform(0.2, 0.45)
        col = rnd.choice((HULL, HULL_LT, ASH, STEEL, RUST))
        cx, cy = math.cos(a) * r, math.sin(a) * r
        tx, ty = -math.sin(a), math.cos(a)
        top = [(-w / 2, h * rnd.uniform(0.7, 0.9)), (-w / 6, h * rnd.uniform(0.85, 1.0)), (w / 8, h * rnd.uniform(0.6, 0.8)), (w / 2, h * rnd.uniform(0.75, 1.0))]
        pts2 = [(-w / 2, 0), (w / 2, 0)] + top[::-1]
        def place(s, t, n_, cx=cx, cy=cy, tx=tx, ty=ty, a=a, lean=lean):
            inward = t * math.sin(lean)
            z = t * math.cos(lean) - 1.5
            rx, ry = math.cos(a), math.sin(a)
            return Vector((cx + tx * s - rx * (inward + n_), cy + ty * s - ry * (inward + n_), z))
        slab4(B, pts2, 1.0, place, col, BURN, mi)
    # steel rods and cable woven through the plates, three steel feathers stuck in the rim
    for k in range(10):
        a = rnd.uniform(0, 2 * math.pi); r = rnd.uniform(18, 26)
        ptube(B, mi, [(math.cos(a) * r, math.sin(a) * r, 1), (math.cos(a + 0.3) * (r + 3), math.sin(a + 0.3) * (r + 3), rnd.uniform(4, 8)),
                      (math.cos(a + 0.6) * (r + 6), math.sin(a + 0.6) * (r + 6), rnd.uniform(6, 12))], 0.55, 4, STEEL if k % 3 else CABLE)
    for k in range(3):
        a = rnd.uniform(0, 2 * math.pi); r = rnd.uniform(14, 22)
        x, y = math.cos(a) * r, math.sin(a) * r
        B.quad([(x, y, 1), (x + math.cos(a + 1.4) * 1.6, y + math.sin(a + 1.4) * 1.6, 5), (x + math.cos(a) * 2, y + math.sin(a) * 2, 14), (x - math.cos(a + 1.4) * 1.0, y - math.sin(a + 1.4) * 1.0, 6)], SKAR_S, mi)
        B.quad([(x, y, 1.1), (x - math.cos(a + 1.4) * 1.0, y - math.sin(a + 1.4) * 1.0, 6.1), (x + math.cos(a) * 1.0, y + math.sin(a) * 1.0, 8)], SKAR_R, mi)
    B.finish("lib_salv_nest_cps4", ao=0.3, top=0.24, bounce=0.05)


for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    export(name)
