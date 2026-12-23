# COLOSSEUM+ asset library (RAILBIKE round 2, 2026-12-22): ORIGINAL pieces for the ORRE RAIL's PASSENGER CAR (a real narrow car,
# built from bays) and the train seen from outside - headless from code (no disc data, no reference image; seeded):
#   * lib_rb2_wall_a / _b   one 40 u WINDOW BAY of the car's side: wood wainscot, cream piers, an OPEN sash window (the scenery
#                           outside shows through), a frieze, a sconce, the overhead LUGGAGE RACK with bags / suitcases (two mixes)
#   * lib_rb2_seats         a SEAT BAY: two padded benches facing each other across the bay, a fold-down table by the wall
#   * lib_rb2_floor         40 x 44 u of the car's floor: varnished planks and a runner down the aisle
#   * lib_rb2_ceiling       40 x 44 u of the car's ceiling, faces pointing DOWN only (seen from inside), a pendant lamp
#   * lib_rb2_end           the car's END WALL across its width: a vestibule door with a window, panelled sides
#   * lib_rb2_nook          the CONDUCTOR'S NOOK: a desk, a ticket rack, a punch, a lamp, a stool
#   * lib_rb2_far / _mid / _near   the scenery outside (strips along X): far mesas, a rock cut with dunes, telegraph poles,
#                           wires and scrub - laid in layers and scrolled at different speeds (parallax) by plus/railbike/RailCar
#   * lib_rb2_ground        the land under and round the car: sand, the ballast bed and the track
#   * lib_rb2_loco / lib_rb2_coach   the train from outside: a desert diesel in red and cream, a passenger coach
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y (faces the camera at f 0).
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])
MODELS.clear()
from mathutils import Euler  # cpol4
SEED = 2202

WOOD, WOOD_DK, WOOD_LT = hx("#7A4E2E"), hx("#4E3020"), hx("#9C6A40")
CREAM, CREAM_DK = hx("#E4D6B2"), hx("#BBA882")
BRASS = hx("#C8A040")
IRON = hx("#3A3C40")
VELVET, VELVET_DK = hx("#2E6A52"), hx("#1E4838")
LEATHER, LEATHER_DK = hx("#8A4A2A"), hx("#5A2E1A")
CANVAS, CANVAS_DK = hx("#B8A47A"), hx("#8A7652")
RUNNER, RUNNER_DK = hx("#8E2A24"), hx("#6A1E1A")
GLASS = hx("#9CC2D2")
LAMP = hx("#FFE6A0")
SAND, SAND_DK, SAND_LT = hx("#D8B07A"), hx("#B08452"), hx("#E8C894")
RED_R, RED_RD, RED_LT = hx("#A85A3A"), hx("#7E3E28"), hx("#C47A52")
MESA_FAR, MESA_FAR2 = hx("#C48A72"), hx("#B07A66")
BALLAST, SLEEPER, RAIL = hx("#8A8276"), hx("#5A4430"), hx("#5A5C60")
SCRUB, SCRUB_DK = hx("#7A8A4A"), hx("#5A6A36")
LIV_RED, LIV_CREAM, ROOF = hx("#B03A2E"), hx("#E8DCC0"), hx("#5A5E60")
BLACK = hx("#202022")


def dquad(B, pts, color, mi):
    B.quad(list(pts), color, mi)
    B.quad(list(reversed(list(pts))), color, mi)


BAR_SMOOTH = [False]   # cpol4: set by the rebuilt car pieces (their many brass rods / cords / net cords)


def bar(B, a, b, w, color, mi, h=None, smooth=False):
    smooth = smooth or BAR_SMOOTH[0]
    a, b = Vector(a), Vector(b)
    d = b - a
    L = d.length
    if L < 1e-4: return
    faces = B.box((0, 0, 0), (w, h or w, L), color, mi)
    q = Vector((0, 0, 1)).rotation_difference(d.normalized())
    mid = (a + b) / 2
    for v in {v for f in faces for v in f.verts}:
        v.co = q @ v.co + mid
    if smooth:   # cpol4: a smooth-shaded bar reads as a tube and exports 8 shared vertices, not 24
        for f in faces: f.smooth = True
    return faces


def sm(faces):  # cpol4: smooth-shade (shared vertices: a third of the flat export's size)
    for f in faces or []: f.smooth = True
    return faces


# cpol4: helpers - a ROUNDED box (bevelled, smooth-shaded: cushions, mouldings), a prism from an XZ profile (carved end
# frames), soft GLOW shells (translucent, for the lamps)
def rbox(B, c, s, color, mi, r=0.5, seg=2, rx=0.0, ry=0.0, rz=0.0, smooth=True):
    bm = B.bm
    f0, v0 = set(bm.faces), set(bm.verts)
    ret = bmesh.ops.create_cube(bm, size=1.0)
    vs = ret["verts"]
    for v in vs:
        v.co = Vector((v.co.x * s[0], v.co.y * s[1], v.co.z * s[2]))
    edges = list({e for v in vs for e in v.link_edges})
    off = min(r, min(s) * 0.48)
    if off > 0.02:
        bmesh.ops.bevel(bm, geom=vs + edges, offset=off, segments=seg, affect="EDGES", profile=0.5)
    faces = [f for f in bm.faces if f not in f0]
    verts = [v for v in bm.verts if v not in v0]
    M = Euler((rx, ry, rz)).to_matrix()
    for v in verts:
        v.co = M @ v.co + Vector(c)
    B.tag(faces, color, mi, "side")
    for f in faces: f.smooth = smooth
    return faces


def prism_xz(B, pts, y0, y1, color, mi):
    bm = B.bm
    f0 = set(bm.faces)
    a = [bm.verts.new((p[0], y0, p[1])) for p in pts]
    b = [bm.verts.new((p[0], y1, p[1])) for p in pts]
    bm.faces.new(a)
    bm.faces.new(list(reversed(b)))
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new([a[i], a[j], b[j], b[i]])
    faces = [f for f in bm.faces if f not in f0]
    bmesh.ops.recalc_face_normals(bm, faces=faces)
    B.tag(faces, color, mi, "side")
    return faces


def glow(B, c, radii, color, mats):
    """soft light round a lamp: nested translucent spheres (each its own alpha material), smooth"""
    for r, m in zip(radii, mats):
        f0 = set(B.bm.faces)
        ret = bmesh.ops.create_icosphere(B.bm, subdivisions=2, radius=r)
        for v in ret["verts"]: v.co = v.co + Vector(c)
        faces = [f for f in B.bm.faces if f not in f0]
        B.tag(faces, color, m)
        for f in faces: f.smooth = True


def suitcase(B, c, s, color, dark, mi):
    B.box(c, s, color, mi)
    B.box((c[0], c[1], c[2] + s[2] / 2 + 0.3), (s[0] * 0.3, 0.5, 0.6), dark, mi)              # handle
    B.box((c[0], c[1] - s[1] / 2 - 0.05, c[2]), (s[0] * 1.02, 0.1, 0.5), dark, mi)          # strap


def boxf(B, c, s, color, mi, drop=("+y", "-z")):
    """cpol4: a wall-mounted box without its hidden faces (the back into the wall, the underside): 16 vertices, not 24"""
    faces = B.box(c, s, color, mi)
    gone = []
    for f in faces:
        n = f.calc_center_median() - Vector(c)
        if "+y" in drop and n.y > s[1] * 0.49: gone.append(f)
        elif "-z" in drop and n.z < -s[2] * 0.49: gone.append(f)
    if gone: bmesh.ops.delete(B.bm, geom=gone, context="FACES")
    return [f for f in faces if f.is_valid]


def rack(B, mi, oy=0.0):
    """cpol4: the LUGGAGE RACK over a window bay (wall-bay coordinates shifted by oy along Y: the ceiling tile draws it at
    oy 20): scrolled brass brackets out of the wall, a back and a front tube rail, a guard rail on posts, a diamond net"""
    W = 40.0
    for x in (-18, 0, 18):
        prev = None
        for j in range(4):                                                                     # the bracket's sweep: down the wall, out to the front rail
            a = j / 3 * (math.pi / 2)
            p = (x, oy - 0.4 - 9.4 * math.sin(a), 30.6 + 3.6 * (1 - math.cos(a)))
            if prev: bar(B, prev, p, 0.55, BRASS, mi)
            prev = p
        bar(B, (x, oy - 0.4, 34.6), (x, oy - 9.8, 34.2), 0.5, BRASS, mi)                       # the top arm
    for y in (-1.5, -9.8):
        bar(B, (-W / 2 + 0.6, oy + y, 34.2), (W / 2 - 0.6, oy + y, 34.2), 0.55, BRASS, mi)      # the tube rails
    bar(B, (-W / 2 + 0.6, oy - 9.8, 35.6), (W / 2 - 0.6, oy - 9.8, 35.6), 0.4, BRASS, mi)      # the front guard rail
    for x in (-18, -9, 0, 9, 18):
        bar(B, (x, oy - 9.8, 34.2), (x, oy - 9.8, 35.6), 0.3, BRASS, mi)
    NET = hx("#6A5A3A")
    n = 10
    for k in range(n + 1):                                                                     # the net's diagonals both ways
        x0 = -W / 2 + 1 + k * (W - 2) / n
        for d in (-1, 1):
            xb = x0 + d * 8.3
            if xb < -W / 2 + 1 or xb > W / 2 - 1: continue
            bar(B, (x0, oy - 1.5, 33.9), (xb, oy - 9.8, 33.9), 0.18, NET, mi)


def wall_bay(name, mix):
    rnd = random.Random(SEED + mix)
    B = Builder(); mi = B.mat(material(name + "_vc"))
    W = 40.0
    # cpol4 (coordinator: "the car interior reads plain"): RAISED-PANEL wainscot, a moulded window CASING with a sill on
    # brackets, a glazed upper sash with glazing bars, CURTAINS (pleated drapes tied back with cords, a pelmet with a
    # scalloped valance on a brass rod), a brass SCONCE with a glass chimney and a soft GLOW, and the LUGGAGE RACK as a real
    # rack (scrolled brass brackets, front / back tube rails, a diamond net under the bags)
    BAR_SMOOTH[0] = True
    mg1 = B.mat(material(name + "_glow1", alpha=0.32))
    mg2 = B.mat(material(name + "_glow2", alpha=0.12))
    CUR, CUR_DK, CORD = hx("#8E3A2E"), hx("#6A2620"), hx("#D0B060")
    # the wainscot (z 0..14): a backing board, four raised panels each in its frame, a base board, a chair rail
    boxf(B, (0, 1.0, 7), (W, 2.0, 14), WOOD_DK, mi)
    boxf(B, (0, -0.15, 0.9), (W, 0.5, 1.8), WOOD_DK, mi)                                       # base board
    for k in range(4):
        x = -W / 2 + 5 + k * 10
        rbox(B, (x, -0.35, 7.6), (6.6, 0.5, 7.8), WOOD_LT if k % 2 else hx("#8C5C36"), mi, r=0.35, seg=1)   # the raised panel
    for x in (-W / 2 + 0.4, -10, 0, 10, W / 2 - 0.4):
        boxf(B, (x, -0.2, 7.6), (1.0, 0.5, 11.0), WOOD_DK, mi)                                 # stiles
    rbox(B, (0, -0.4, 14.2), (W, 1.3, 1.0), WOOD_LT, mi, r=0.4, seg=1)                          # chair rail
    # the piers either side of the window (cream, a sunk panel, a moulded edge)
    for s in (-1, 1):
        boxf(B, (s * 16.5, 1.0, 24), (7, 2.0, 20), CREAM, mi)
        boxf(B, (s * 16.5, -0.05, 24), (5.0, 0.2, 16.4), CREAM_DK, mi)
    # the window CASING: an architrave round the opening, a deep sill with an apron and two brackets
    for s in (-1, 1):
        rbox(B, (s * 13.4, -0.3, 24.2), (1.8, 1.4, 19.0), WOOD, mi, r=0.4, seg=1)              # casing sides
        boxf(B, (s * 12.3, 0.6, 24), (0.6, 2.0, 18), WOOD_DK, mi)                              # reveal
    rbox(B, (0, -0.3, 33.4), (28.6, 1.4, 1.8), WOOD, mi, r=0.4, seg=1)                          # casing head
    rbox(B, (0, -0.9, 15.0), (28.0, 3.4, 0.8), WOOD_LT, mi, r=0.3, seg=1)                       # sill
    boxf(B, (0, -0.2, 14.0), (24, 0.6, 1.4), WOOD, mi)                                         # apron
    for s in (-1, 1):
        prism_xz(B, [(s * 9.2, 14.6), (s * 10.6, 14.6), (s * 10.6, 12.6)], -2.2, -1.4, WOOD_DK, mi)  # brackets
    # the upper sash (glazed, glazing bars); the lower sash is down (the scenery outside shows through the open half)
    boxf(B, (0, 0.3, 29.4), (24.6, 2.0, 1.0), WOOD, mi)                                        # meeting rail
    boxf(B, (0, 0.7, 31.4), (24, 0.3, 3.2), GLASS, mi)                                         # glass
    for x in (-6, 0, 6):
        boxf(B, (x, 0.4, 31.4), (0.5, 0.5, 3.2), WOOD, mi)                                     # glazing bars
    boxf(B, (0, 0.3, 32.9), (24.6, 1.0, 0.6), WOOD, mi)
    # the CURTAINS: a brass rod, a pelmet, a scalloped valance; a pleated drape each side, tied back with a cord
    boxf(B, (0, 1.0, 37.5), (W, 2.0, 5.0), CREAM, mi)                                         # the frieze over the window
    boxf(B, (0, -0.1, 40.2), (W, 0.6, 0.6), BRASS, mi)                                         # its brass cornice line
    bar(B, (-16.0, -2.6, 33.0), (16.0, -2.6, 33.0), 0.4, BRASS, mi)
    rbox(B, (0, -2.9, 34.6), (32.0, 1.2, 2.2), WOOD, mi, r=0.35, seg=1)                         # pelmet
    for k in range(5):                                                                         # valance swags
        x = -12.8 + k * 6.4
        prev = None
        for j in range(4):
            t = j / 3
            p = (x - 3.2 + 6.4 * t, -3.4, 33.4 - 1.5 * math.sin(t * math.pi))
            if prev: bar(B, prev, p, 0.5, CUR if k % 2 else CUR_DK, mi, h=1.6)
            prev = p
    for s in (-1, 1):
        cols, rows = 6, 9
        V = []
        for r in range(rows + 1):
            v = r / rows                                                                       # 0 at the rod .. 1 at the floor of the drape
            z = 32.8 - v * 17.6
            # the inner edge: just over the window corner at the rod, pulled back to the tie at v 0.55, a flare below it
            tie = 0.55
            if v <= tie: inner = 11.2 + (14.4 - 11.2) * (v / tie) ** 1.4
            else: inner = 14.4 - 1.6 * ((v - tie) / (1 - tie)) ** 0.8
            outer = 16.4
            row = []
            for c in range(cols + 1):
                u = c / cols
                x = inner + (outer - inner) * u
                y = -1.6 - 0.75 * (0.5 + 0.5 * math.cos(u * math.pi * cols)) * (1.0 - 0.5 * math.exp(-((v - tie) / 0.1) ** 2))
                row.append(B.bm.verts.new((s * x, y, z)))
            V.append(row)
        fs = []
        for r in range(rows):
            for c in range(cols):
                q = [V[r][c], V[r + 1][c], V[r + 1][c + 1], V[r][c + 1]]
                if s < 0: q = list(reversed(q))
                f = B.bm.faces.new(q); fs.append(f)
                B.tag([f], CUR if c % 2 == 0 else CUR_DK, mi)
                f.smooth = True
        # the back of the drape (the side toward the window, seen through the open sash) - a flat lining
        B.quad([(s * 11.2, -1.3, 32.8), (s * 16.4, -1.3, 32.8), (s * 16.4, -1.3, 15.2), (s * 12.8, -1.3, 15.2)][::(1 if s > 0 else -1)], CUR_DK, mi)
        # the tie-back: a gold cord round the gathered drape, a brass hook on the pier
        sm(B.cyl((s * 15.2, -2.0, 23.1), 1.5, 1.5, 0.5, 8, CORD, mi, cap=False))
        sm(B.box((s * 14.0, -3.0, 21.6), (0.4, 0.4, 2.4), CORD, mi))                           # the tassel
    # the SCONCE on a pier (mix 1 the left, mix 2 the right): a backplate, an arm, a glass chimney with a lit mantle, a glow
    sx = -16.5 if mix == 1 else 16.5
    rbox(B, (sx, -0.4, 26.0), (2.0, 0.8, 3.4), BRASS, mi, r=0.3, seg=1)
    bar(B, (sx, -0.6, 25.0), (sx, -3.2, 26.2), 0.45, BRASS, mi)
    sm(B.cyl((sx, -3.4, 26.0), 1.1, 0.8, 0.8, 8, BRASS, mi))                                    # the cup
    sm(B.cyl((sx, -3.4, 26.8), 0.55, 0.55, 1.6, 6, LAMP, mi, cap=False))                        # the mantle
    sm(B.cyl((sx, -3.4, 26.8), 1.0, 0.75, 3.0, 10, hx("#FFF2C8"), mg1, cap=False))               # the chimney glass
    glow(B, (sx, -3.4, 28.0), (2.6, 4.6), hx("#FFD890"), (mg1, mg2))
    # (the LUGGAGE RACK itself is drawn by the ceiling tile over each bay - rack() - the bags stay here, two mixes)
    if mix == 1:
        suitcase(B, (-11, -6.0, 36.8), (11, 6.5, 4.6), LEATHER, LEATHER_DK, mi)
        suitcase(B, (3, -5.6, 36.0), (7, 5.6, 3.2), CANVAS, CANVAS_DK, mi)
        B.blob((13, -5.8, 35.0), (4.2, 3.0, 2.8), 1, 1.0, CANVAS_DK, mi, rnd, amp=0.15)      # a duffel
    else:
        suitcase(B, (-6, -6.0, 36.4), (9, 6.0, 4.0), CANVAS, CANVAS_DK, mi)
        sm(B.cyl((10, -5.6, 36.6), 2.6, 2.4, 9, 10, LEATHER_DK, mi, rot=(0, math.pi / 2)))      # a rolled bedroll
        suitcase(B, (-15, -5.5, 35.6), (5, 5.0, 2.6), LEATHER, LEATHER_DK, mi)
    B.finish(name, ao=0.3)


@model
def lib_rb2_wall_a(): wall_bay("lib_rb2_wall_a", 1)


@model
def lib_rb2_wall_b(): wall_bay("lib_rb2_wall_b", 2)


@model
def lib_rb2_seats():
    # cpol2 (coordinator: "blocky green benches"): upholstered benches - a cushion with a rolled front edge and button-tufted
    # seams, a raked back with a rolled top, carved wooden end frames with curved arms, a recessed kick panel, brass grab
    # handles; the fold-down table with its bracket
    # cpol4 (coordinator: "still huge blocky slabs ... seat back about shoulder height of a seated person"): REBUILT TO SCALE
    # (Wes 17.5 u): the seat at 4.8 u (a knee's height), the back's top 12 u (a seated passenger's shoulder ~10.5 u), the
    # bench 5.7 u deep. Each bench: two ROUNDED seat cushions and two raked back cushions (bevelled, smooth), button-tufted,
    # gold PIPING along the seat fronts and the backs' tops; a varnished frame - a moulded seat rail over a recessed kick
    # panel, a panelled back frame with a rounded top rail, carved END FRAMES with a scrolled ARMREST at the aisle and the
    # wall; brass grab handle, seat-number plates and foot caps. The fold-down table at the window, at a seated elbow's height.
    B = Builder(); mi = B.mat(material("rb2_seats_vc"))
    BAR_SMOOTH[0] = True
    D = 13.0   # across the car: the wall at +Y (y = 0), the aisle at -Y (y = -D)
    VEL, VEL_DK, VEL_LT, SEAM = hx("#3C6A50"), hx("#2C5240"), hx("#4E7E62"), hx("#1E3A2C")
    PIPE = hx("#C9B072")
    rot_y = (math.pi / 2, 0)                                                    # a cylinder lying along Y
    SEAT_Z, FRONT, BACK_U, TOP = 4.8, 10.5, 16.2, 12.0
    rake = math.atan2(1.3, 6.6)
    places = (-3.55, -9.45)                                                     # two places a bench (y centres)
    for s in (-1, 1):
        # the frame: a plinth, a recessed dark KICK PANEL, a moulded seat rail under the cushions
        B.box((s * 13.6, -D / 2, 0.35), (6.4, D - 1.4, 0.7), WOOD, mi)
        B.box((s * (FRONT + 0.9), -D / 2, 1.9), (0.5, D - 1.6, 2.6), WOOD_DK, mi)
        rbox(B, (s * 13.4, -D / 2, 3.45), (6.2, D - 1.2, 0.9), WOOD_LT, mi, r=0.3, seg=1)
        # the seat CUSHIONS (rounded, a little domed by the bevel), tufted, the gold piping along the front edge
        for yc in places:
            rbox(B, (s * 13.3, yc, 4.3), (5.8, 5.6, 1.3), VEL, mi, r=0.55, seg=2)
            sm(B.cyl((s * (FRONT + 0.15), yc + 2.6, 4.32), 0.16, 0.16, 5.2, 6, PIPE, mi, rot=rot_y, cap=False))   # (rot_y runs toward -Y)
        # the BACK: a panelled wooden frame behind, two raked back cushions, gold piping along their tops
        rbox(B, (s * 18.2, -D / 2, 6.4), (1.0, D - 0.6, 12.4), WOOD, mi, r=0.3, seg=1)
        rbox(B, (s * 18.1, -D / 2, TOP + 0.4), (1.6, D - 0.2, 1.1), WOOD_LT, mi, r=0.5, seg=1)  # the rounded top rail
        for yc in places:
            c = Vector((s * 17.0, yc, SEAT_Z + 3.4))
            rbox(B, tuple(c), (1.4, 5.6, 6.6), VEL_DK if yc < -6 else VEL, mi, r=0.6, seg=1, ry=s * rake)   # (seg 1: the 1500-triangle budget, assets1)
            M = Euler((0, s * rake, 0)).to_matrix()
            for dz in (-1.6, 1.4):
                for dy in (-1.3, 1.3):                                                         # buttons (a dark tuft on the face)
                    q = [M @ Vector((-s * 0.74, dy + a, dz + b)) + c for a, b in ((-0.22, -0.22), (0.22, -0.22), (0.22, 0.22), (-0.22, 0.22))]
                    B.quad([tuple(v) for v in (q[::-1] if s > 0 else q)], SEAM, mi)   # (facing the bench's front)
            ptop = M @ Vector((0, 0, 3.3)) + c
            sm(B.cyl((ptop.x, yc + 2.6, ptop.z), 0.2, 0.2, 5.2, 6, PIPE, mi, rot=rot_y, cap=False))   # piping
        # the END FRAMES (the wall end and the aisle end): a carved profile - the arm, the scroll, the back post
        for y0, y1 in ((-D + 0.1, -D + 0.9), (-0.9, -0.1)):
            pts = [(FRONT - 0.2, 0.0), (18.8, 0.0), (18.8, TOP + 0.3), (17.9, TOP + 0.9), (16.9, 8.0), (16.0, 7.2),
                   (11.6, 7.0), (10.6, 6.7), (FRONT - 0.2, 5.8), (FRONT + 0.3, 3.0)]
            prism_xz(B, [(s * u, z) for u, z in pts], y0, y1, WOOD, mi)
            ym = (y0 + y1) / 2
            sm(B.cyl((s * 13.5 - 2.9, ym, 7.35), 0.62, 0.62, 5.8, 8, WOOD_LT, mi, rot=(0, math.pi / 2), cap=False))   # the armrest (rounded; runs toward +X)
            sm(B.cyl((s * (FRONT + 0.4), y1 + 0.15, 6.7), 0.95, 0.95, (y1 - y0) + 0.3, 6, WOOD_LT, mi, rot=rot_y))  # its scroll
        # brass: a grab handle on the back's aisle corner, a seat-number plate on the top rail
        prev = None
        for j in range(4):
            a = j / 3 * math.pi
            p = (s * (18.1 - 0.9 * math.sin(a)), -D - 0.15, TOP - 2.2 + 2.0 * (1 - math.cos(a)) / 2)
            if prev: bar(B, prev, p, 0.3, BRASS, mi)
            prev = p
        B.quad([(s * 17.2, -D + 0.8, TOP + 0.05), (s * 17.2, -D + 2.4, TOP + 0.05), (s * 17.2, -D + 2.4, TOP + 0.75), (s * 17.2, -D + 0.8, TOP + 0.75)][::(-1 if s > 0 else 1)], BRASS, mi)
    # the fold-down table at the window (a seated elbow's height), its brass bracket, a cloth runner
    rbox(B, (0, -3.0, 7.6), (7.6, 5.6, 0.6), WOOD_LT, mi, r=0.25, seg=1)
    B.quad([(-1.3, -5.85, 7.95), (1.3, -5.85, 7.95), (1.3, -0.2, 7.95), (-1.3, -0.2, 7.95)], CREAM, mi)   # (facing up)
    bar(B, (0, -0.3, 3.2), (0, -3.6, 7.2), 0.5, BRASS, mi)
    B.finish("lib_rb2_seats", ao=0.3)


@model
def lib_rb2_floor():
    B = Builder(); mi = B.mat(material("rb2_floor_vc"))
    W, D = 40.0, 44.0
    n = 11
    for k in range(n):
        y = -D / 2 + (k + 0.5) * D / n
        col = WOOD_LT if k % 3 == 0 else (WOOD if k % 3 == 1 else hx("#8A5A36"))
        B.box((0, y, 0.25), (W, D / n - 0.25, 0.5), col, mi)
    B.box((0, 0, 0.62), (W, 12, 0.24), RUNNER, mi)                            # the runner down the aisle
    for s in (-1, 1):
        B.box((0, s * 5.6, 0.66), (W, 0.8, 0.26), RUNNER_DK, mi)
    B.finish("lib_rb2_floor", ao=0.1, top=0.2)


@model
def lib_rb2_ceiling():
    B = Builder(); mi = B.mat(material("rb2_ceiling_vc"))
    W, D, H = 40.0, 44.0, 42.0
    # down-facing faces only (seen from the car; from above there is nothing to draw)
    def down(x0, x1, y0, y1, z, col):
        B.quad([(x0, y0, z), (x0, y1, z), (x1, y1, z), (x1, y0, z)], col, mi)
    down(-W / 2, W / 2, -D / 2, D / 2, H, CREAM)
    for x in (-W / 2 + 1, W / 2 - 1):
        down(x - 1, x + 1, -D / 2, D / 2, H - 1.2, WOOD)                       # the ribs
        B.quad([(x - 1, -D / 2, H - 1.2), (x - 1, D / 2, H - 1.2), (x - 1, D / 2, H), (x - 1, -D / 2, H)], WOOD_DK, mi)
    # cpol4 (coordinator: "lamps with glow"): the clerestory strip down the middle (a raised panel, brass edging, vent
    # slats), a ceiling rose, the pendant on a brass rod - a gallery, a fluted frosted-glass bell with its lit bulb, and a
    # soft GLOW round it (two translucent shells)
    BAR_SMOOTH[0] = True
    mg1 = B.mat(material("rb2_ceiling_glow1", alpha=0.30))
    mg2 = B.mat(material("rb2_ceiling_glow2", alpha=0.11))
    down(-W / 2, W / 2, -6, 6, H - 0.3, hx("#EFE4C6"))
    for y in (-6, 6):
        down(-W / 2, W / 2, y - 0.4, y + 0.4, H - 0.6, BRASS)
    for k in range(6):
        x = -W / 2 + 4 + k * 6.4
        if abs(x) < 5: continue
        down(x - 1.2, x + 1.2, -4.5, 4.5, H - 0.5, WOOD_DK)                              # the vent grilles
        for j in range(4): down(x - 1.2, x + 1.2, -4.0 + j * 2.6, -3.4 + j * 2.6, H - 0.7, BRASS)
    B.cyl((0, 0, H - 1.0), 2.2, 1.4, 0.7, 12, BRASS, mi)                                   # the ceiling rose
    bar(B, (0, 0, H - 0.6), (0, 0, H - 4.0), 0.35, BRASS, mi)                              # the rod
    B.cyl((0, 0, H - 4.6), 1.1, 1.6, 0.8, 10, BRASS, mi)                                   # the gallery
    seg = 12
    rows = [(1.6, H - 4.6), (2.6, H - 5.6), (3.4, H - 6.8), (3.9, H - 7.6), (3.6, H - 7.9)]
    for a in range(seg):                                                                   # the fluted bell
        t0, t1 = a / seg * math.tau, (a + 1) / seg * math.tau
        fl = 1.0 if a % 2 == 0 else 0.93
        for r in range(len(rows) - 1):
            (ra, za), (rb, zb) = rows[r], rows[r + 1]
            dquad(B, [(math.cos(t0) * ra, math.sin(t0) * ra, za), (math.cos(t0) * rb * fl, math.sin(t0) * rb * fl, zb),
                      (math.cos(t1) * rb * fl, math.sin(t1) * rb * fl, zb), (math.cos(t1) * ra, math.sin(t1) * ra, za)],
                  hx("#FFF0C8") if r < 3 else BRASS, mi)
    f0 = set(B.bm.faces)
    ret = bmesh.ops.create_icosphere(B.bm, subdivisions=1, radius=1.3)                    # the bulb
    for v in ret["verts"]: v.co = v.co + Vector((0, 0, H - 7.4))
    fb = [f for f in B.bm.faces if f not in f0]; B.tag(fb, hx("#FFF6D8"), mi)
    for f in fb: f.smooth = True
    glow(B, (0, 0, H - 6.8), (4.4, 7.6), hx("#FFD890"), (mg1, mg2))
    rack(B, mi, 20.0)   # the luggage rack over the window bay (the north wall: wall-bay y + 20)
    B.finish("lib_rb2_ceiling", ao=0.0, top=0.0, bounce=0.38)


@model
def lib_rb2_end():
    B = Builder(); mi = B.mat(material("rb2_end_vc"))
    D, H = 44.0, 40.0   # across the car along Y; its face toward -X? no: toward -Y (placed turned)
    for s in (-1, 1):
        B.box((s * 14.5, 1.0, H / 2), (15, 2.0, H), WOOD_DK, mi)
        B.box((s * 14.5, -0.05, 9), (13, 0.2, 14), WOOD, mi)
        B.box((s * 14.5, -0.05, 27), (13, 0.2, 18), CREAM, mi)
    B.box((0, 1.0, H - 2.5), (14, 2.0, 5), WOOD_DK, mi)                       # over the door
    # the door: panels below, a window above, a brass handle, the frame
    B.box((0, 1.2, 17.5), (13, 1.2, 35), WOOD, mi)
    B.box((0, 0.4, 9), (10, 0.4, 13), WOOD_LT, mi)
    B.box((0, 0.4, 26), (9, 0.3, 12), GLASS, mi)
    B.box((0, 0.3, 26), (10.4, 0.3, 0.8), WOOD_DK, mi)
    B.box((4.4, -0.4, 17), (0.8, 1.0, 2.4), BRASS, mi)
    for s in (-1, 1):
        B.box((s * 7, 0.0, 18), (1.2, 2.6, 36), WOOD_DK, mi)
    B.box((0, -0.3, H - 0.5), (D, 1.0, 1.0), BRASS, mi)
    B.finish("lib_rb2_end", ao=0.3)


@model
def lib_rb2_nook():
    B = Builder(); mi = B.mat(material("rb2_nook_vc"))
    B.box((0, 2, 5), (16, 6, 10), WOOD_DK, mi)                                 # the desk's cupboard
    B.box((0, 1, 10.4), (17, 8, 0.8), WOOD_LT, mi)                             # the desk top
    B.box((0, 5.4, 22), (16, 1.2, 22), WOOD, mi)                               # the back board
    for k in range(4):
        B.box((-5 + k * 3.4, 4.4, 20), (2.6, 1.4, 4), CREAM if k % 2 else LEATHER, mi)   # the ticket rack's pigeonholes
    B.box((0, 4.6, 24.0), (15, 1.6, 0.6), WOOD_DK, mi)
    B.box((4, 0, 11.6), (3, 2, 1.6), IRON, mi)                                 # the ticket punch
    B.box((-4, 0, 11.0), (5, 3.5, 0.4), CREAM, mi)                             # a ledger
    B.cyl((6, 3, 11), 1.0, 0.8, 5, 8, BRASS, mi)                               # the desk lamp's stem
    B.cyl((6, 2, 16.4), 2.4, 0.8, 2, 8, LAMP, mi)
    B.cyl((0, -8, 0), 2.8, 2.8, 8, 10, WOOD, mi)                              # the stool
    B.cyl((0, -8, 8), 3.4, 3.4, 1.2, 10, LEATHER, mi)
    B.finish("lib_rb2_nook", ao=0.3)


@model
def lib_rb2_far():
    rnd = random.Random(SEED + 11)
    B = Builder(); mi = B.mat(material("rb2_far_vc"))
    L = 800.0
    x = -L / 2
    while x < L / 2:
        w = rnd.uniform(60, 140); h = rnd.uniform(40, 120)
        c = rnd.choice((MESA_FAR, MESA_FAR2))
        # cpol2 (coordinator: "the parallax strip uses cube rocks"): a mesa's SILHOUETTE (a flat sheet facing -Y): a caprock
        # with a ragged rim, sheer upper walls with a ledge or two, a talus apron spreading to the plain; buttes now and then
        pts = []
        foot = w * 0.28
        pts.append((x - foot, 0.0))
        pts.append((x - foot * 0.35, h * 0.22 + rnd.uniform(-3, 3)))                 # the talus' top
        pts.append((x + rnd.uniform(-2, 2), h * 0.55))                               # a ledge
        pts.append((x + w * 0.04, h * 0.58))
        pts.append((x + w * 0.02, h * 0.93))
        n = int(w / 14) + 2
        for k in range(n + 1):                                                       # the caprock's ragged rim
            pts.append((x + w * 0.04 + (w * 0.92) * k / n, h + rnd.uniform(-2.5, 1.5)))
        pts.append((x + w * 0.98, h * 0.9))
        pts.append((x + w * 0.95 + rnd.uniform(-2, 2), h * 0.5))
        pts.append((x + w + foot * 0.4, h * 0.2 + rnd.uniform(-3, 3)))
        pts.append((x + w + foot, 0.0))
        def sheet(P, y, col):   # both windings (seen from either side)
            for seq in (P, list(reversed(P))):
                f0 = B.bm.faces.new([B.bm.verts.new((px, y, pz)) for (px, pz) in seq])
                B.tag([f0], col, mi)
        sheet(pts, 0.0, c)
        # the darker band of the upper walls (the shade side of the cliff) as a second sheet just in front
        band = [(x + w * 0.04, 0.6 * h), (x + w * 0.96, 0.52 * h), (x + w * 0.96, 0.86 * h), (x + w * 0.04, 0.9 * h)]
        sheet(band, -0.5, MESA_FAR2 if c == MESA_FAR else hx("#A06E5C"))
        x += w + rnd.uniform(10, 70)
    B.box((0, 6, 4), (L, 8, 8), SAND_DK, mi)
    B.finish("lib_rb2_far", ao=0.0, top=0.15, bounce=0.2)


@model
def lib_rb2_mid():
    rnd = random.Random(SEED + 12)
    B = Builder(); mi = B.mat(material("rb2_mid_vc"))
    L = 600.0
    x = -L / 2
    while x < L / 2:
        kind = rnd.random()
        if kind < 0.45:
            B.blob((x, rnd.uniform(-10, 10), 0), (rnd.uniform(30, 60), 18, rnd.uniform(10, 22)), 1, 1.0, SAND, mi, rnd, amp=0.12)
        elif kind < 0.8:
            # cpol2 (coordinator: "cube rocks"): a weathered red OUTCROP - a lumpy body, a paler caprock lump, a fallen block
            ww, hh = rnd.uniform(18, 34), rnd.uniform(14, 28)
            B.blob((x, 0, 0), (ww / 2, 8, hh * 0.62), 1, 1.0, RED_R, mi, rnd, amp=0.28)
            B.blob((x + rnd.uniform(-4, 4), 0, hh * 0.55), (ww * 0.36, 6.5, hh * 0.28), 1, 1.0, RED_LT, mi, rnd, amp=0.22)
            B.blob((x + ww * 0.55, -4, 0), (5, 4.5, 4), 0, 1.0, RED_RD, mi, rnd, amp=0.3)
        else:
            B.blob((x, -6, 0), (10, 8, 8), 0, 1.0, RED_LT, mi, rnd, amp=0.25)
        x += rnd.uniform(40, 80)
    B.finish("lib_rb2_mid", ao=0.25)


@model
def lib_rb2_near():
    rnd = random.Random(SEED + 13)
    B = Builder(); mi = B.mat(material("rb2_near_vc"))
    L = 400.0
    for k in range(4):
        x = -L / 2 + 50 + k * 100
        B.box((x, 0, 22), (1.8, 1.8, 44), WOOD_DK, mi)                        # the telegraph pole
        B.box((x, 0, 40), (12, 1.4, 1.2), WOOD_DK, mi)                        # its crossarm, insulators
        for ix in (-5, -2, 2, 5):
            B.box((x + ix, 0, 41), (0.8, 0.8, 1.4), CREAM, mi)
    for wy in (-5, -2, 2, 5):
        B.box((0, 0, 41.6 - abs(wy) * 0.1), (L, 0.25, 0.25), BLACK, mi)       # the wires (straight: the sag is lost at speed)
    for k in range(14):
        B.blob((rnd.uniform(-L / 2, L / 2), rnd.uniform(-12, 12), 0), (rnd.uniform(3, 6), rnd.uniform(3, 5), rnd.uniform(2, 4)), 0, 1.0,
               rnd.choice((SCRUB, SCRUB_DK)), mi, rnd, amp=0.3)
    for k in range(8):
        x = rnd.uniform(-L / 2, L / 2)
        B.box((x, 10, 4), (1.0, 1.0, 8), WOOD, mi)                             # fence posts
    B.finish("lib_rb2_near", ao=0.2)


@model
def lib_rb2_ground():
    rnd = random.Random(SEED + 14)
    B = Builder(); mi = B.mat(material("rb2_ground_vc"))
    L, Wd = 1600.0, 1600.0
    B.quad([(-L / 2, -Wd / 2, -16), (L / 2, -Wd / 2, -16), (L / 2, Wd / 2, -16), (-L / 2, Wd / 2, -16)], SAND, mi)
    # the ballast bed and the track the car stands on (along X), the bed rising to just under the car
    B.box((0, 0, -12), (L, 40, 8), BALLAST, mi)
    for k in range(int(L / 24)):
        B.box((-L / 2 + 12 + k * 24, 0, -7.6), (3.0, 30, 0.8), SLEEPER, mi)
    for s in (-1, 1):
        B.box((0, s * 9, -6.6), (L, 1.2, 1.4), RAIL, mi)
    # the car's underframe and bogies seen under the floor
    B.box((0, 0, -3.5), (400, 40, 3), IRON, mi)
    for x in (-150, 150):
        B.box((x, 0, -6), (30, 30, 3), BLACK, mi)
    for k in range(12):
        B.blob((rnd.uniform(-L / 2, L / 2), rnd.choice((-1, 1)) * rnd.uniform(60, 700), -16), (rnd.uniform(6, 20), rnd.uniform(6, 20), rnd.uniform(3, 8)), 0, 1.0,
               rnd.choice((SAND_DK, SAND_LT, RED_LT)), mi, rnd, amp=0.25)
    B.finish("lib_rb2_ground", ao=0.05, top=0.25)


@model
def lib_rb2_loco():
    B = Builder(); mi = B.mat(material("rb2_loco_vc"))
    L, Wd = 64.0, 20.0
    B.box((0, 0, 5), (L, Wd - 2, 4), IRON, mi)                                   # the frame
    for x in (-20, 20):                                                         # the bogies + wheels
        B.box((x, 0, 2.6), (18, Wd - 4, 3), BLACK, mi)
        for wx in (-5, 5):
            for s in (-1, 1):
                B.cyl((x + wx, s * (Wd / 2 - 2.5), 3), 3.0, 3.0, 1.2, 10, IRON, mi, rot=(math.pi / 2, 0))
    B.box((-6, 0, 15), (L - 18, Wd - 4, 16), LIV_RED, mi)                        # the long hood
    B.box((-6, 0, 11), (L - 17, Wd - 3.6, 3), LIV_CREAM, mi)                     # the cream band
    B.box((L / 2 - 8, 0, 18), (14, Wd - 1, 22), LIV_RED, mi)                      # the cab
    B.box((L / 2 - 8, 0, 23), (14.4, Wd - 0.6, 6), GLASS, mi)                     # its windows
    B.box((L / 2 - 8, 0, 29.6), (16, Wd + 0.6, 1.6), ROOF, mi)                    # the cab roof
    B.box((-6, 0, 23.4), (L - 20, Wd - 6, 1.4), ROOF, mi)                         # the hood's top
    for x in (-24, -10, 4):
        B.box((x, 0, 25), (6, 6, 2), IRON, mi)                                  # fans / exhaust
    B.cyl((L / 2 + 0.4, 0, 21), 1.6, 1.6, 1.0, 10, LAMP, mi, rot=(0, math.pi / 2))   # the headlamp
    B.box((L / 2 + 0.2, 0, 7), (1.2, Wd, 3), LIV_CREAM, mi)                       # the pilot
    for s in (-1, 1):
        B.box((L / 2 - 1, s * 7, 9), (2, 2, 2), BRASS, mi)                      # buffers / lights
    B.finish("lib_rb2_loco", ao=0.3)


@model
def lib_rb2_coach():
    B = Builder(); mi = B.mat(material("rb2_coach_vc"))
    L, Wd = 80.0, 20.0
    B.box((0, 0, 5), (L, Wd - 2, 3), IRON, mi)
    for x in (-28, 28):
        B.box((x, 0, 2.6), (16, Wd - 4, 3), BLACK, mi)
        for wx in (-4.5, 4.5):
            for s in (-1, 1):
                B.cyl((x + wx, s * (Wd / 2 - 2.5), 3), 2.8, 2.8, 1.2, 10, IRON, mi, rot=(math.pi / 2, 0))
    B.box((0, 0, 15), (L - 2, Wd, 16), LIV_CREAM, mi)                            # the body
    B.box((0, 0, 9), (L - 1.6, Wd + 0.3, 4), LIV_RED, mi)                         # the red skirt
    for k in range(8):
        x = -L / 2 + 8 + k * 9.2
        for s in (-1, 1):
            B.box((x, s * (Wd / 2 + 0.1), 17.5), (6, 0.3, 6), GLASS, mi)          # the windows
    for s in (-1, 1):
        for ex in (-L / 2 + 2.5, L / 2 - 2.5):
            B.box((ex, s * (Wd / 2 + 0.15), 15), (3, 0.3, 12), LIV_RED, mi)       # the doors
    B.box((0, 0, 23.6), (L - 1, Wd - 1, 1.4), ROOF, mi)                            # the roof (stepped: a clerestory)
    B.box((0, 0, 25.4), (L - 8, Wd - 9, 2.2), ROOF, mi)
    B.box((0, 0, 24.6), (L - 6, Wd - 6, 0.6), BLACK, mi)
    B.finish("lib_rb2_coach", ao=0.3)


manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_rb2.py", "seed": SEED,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    BAR_SMOOTH[0] = False   # cpol4: only the pieces that ask for it
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_rb2_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
