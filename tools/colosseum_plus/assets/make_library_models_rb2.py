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


def suitcase(B, c, s, color, dark, mi):
    B.box(c, s, color, mi)
    B.box((c[0], c[1], c[2] + s[2] / 2 + 0.3), (s[0] * 0.3, 0.5, 0.6), dark, mi)              # handle
    B.box((c[0], c[1] - s[1] / 2 - 0.05, c[2]), (s[0] * 1.02, 0.1, 0.5), dark, mi)          # strap


def wall_bay(name, mix):
    rnd = random.Random(SEED + mix)
    B = Builder(); mi = B.mat(material(name + "_vc"))
    W = 40.0
    # the wainscot (z 0..14): boards, a rail
    B.box((0, 1.0, 7), (W, 2.0, 14), WOOD_DK, mi)
    for k in range(8):
        B.box((-W / 2 + 2.5 + k * 5, -0.05, 7), (4.4, 0.2, 12), WOOD if k % 2 else WOOD_LT, mi)
    B.box((0, -0.3, 14.2), (W, 1.2, 1.0), WOOD_LT, mi)
    # the piers either side of the window, the sill, the head; the window is OPEN (frame only, a thin top light of glass)
    for s in (-1, 1):
        B.box((s * 16.5, 1.0, 24), (7, 2.0, 20), CREAM, mi)
        B.box((s * 16.5, -0.05, 24), (5.8, 0.2, 18.4), CREAM_DK, mi)
    B.box((0, 0.0, 14.9), (26, 3.0, 0.8), WOOD_LT, mi)                       # sill
    B.box((0, 1.0, 33), (W, 2.0, 2.4), WOOD_DK, mi)                         # head
    for s in (-1, 1):
        B.box((s * 12.6, 0.2, 24), (1.2, 2.4, 18), WOOD, mi)                 # window frame sides
    B.box((0, 0.2, 29.4), (25, 2.4, 1.0), WOOD, mi)                          # the sash's meeting rail (the lower sash is down)
    B.box((0, 0.6, 31.4), (24, 0.3, 3.2), GLASS, mi)                         # the top light
    B.box((0, 1.0, 37), (W, 2.0, 6), CREAM, mi)                              # the frieze
    B.box((0, -0.4, 34.6), (W, 1.0, 0.8), BRASS, mi)
    # the sconce on the left pier
    B.box((-16.5, -1.0, 26), (1.2, 1.6, 2.4), BRASS, mi)
    B.cyl((-16.5, -2.4, 27.2), 1.1, 0.8, 2.6, 8, LAMP, mi)
    # the luggage rack: brass brackets out of the head, a slatted shelf (y -2 .. -10) and bags on it
    for x in (-17, 0, 17):
        bar(B, (x, 0, 36), (x, -9.5, 34), 0.5, BRASS, mi)
        bar(B, (x, 0, 31), (x, -9.5, 34), 0.4, BRASS, mi)
    for k in range(5):
        B.box((0, -2.0 - k * 1.9, 34.2), (W - 1, 0.5, 0.35), BRASS, mi)
    if mix == 1:
        suitcase(B, (-11, -6.0, 36.8), (11, 6.5, 4.6), LEATHER, LEATHER_DK, mi)
        suitcase(B, (3, -5.6, 36.0), (7, 5.6, 3.2), CANVAS, CANVAS_DK, mi)
        B.blob((13, -5.8, 35.0), (4.2, 3.0, 2.8), 1, 1.0, CANVAS_DK, mi, rnd, amp=0.15)      # a duffel
    else:
        suitcase(B, (-6, -6.0, 36.4), (9, 6.0, 4.0), CANVAS, CANVAS_DK, mi)
        B.cyl((10, -5.6, 36.6), 2.6, 2.4, 9, 10, LEATHER_DK, mi, rot=(0, math.pi / 2))          # a rolled bedroll
        suitcase(B, (-15, -5.5, 35.6), (5, 5.0, 2.6), LEATHER, LEATHER_DK, mi)
    B.finish(name, ao=0.3)


@model
def lib_rb2_wall_a(): wall_bay("lib_rb2_wall_a", 1)


@model
def lib_rb2_wall_b(): wall_bay("lib_rb2_wall_b", 2)


@model
def lib_rb2_seats():
    B = Builder(); mi = B.mat(material("rb2_seats_vc"))
    D = 13.0   # across the car: the wall at +Y (y = 0), the aisle at -Y (y = -D)
    for s in (-1, 1):
        x = s * 12.0
        B.box((x, -D / 2, 3.5), (8, D, 7), WOOD_DK, mi)                      # the base
        B.box((x, -D / 2, 8.0), (8.4, D - 0.6, 2.2), VELVET, mi)             # the cushion
        B.box((x + s * 5.2, -D / 2, 14.5), (2.0, D - 0.6, 12), VELVET_DK, mi)  # the back (to the outside of the pair)
        B.box((x + s * 6.4, -D / 2, 21.0), (1.0, D, 1.2), WOOD_LT, mi)       # its top rail
        B.box((x, -D + 0.6, 10.4), (8.6, 1.2, 1.4), WOOD_LT, mi)             # the aisle arm
        B.box((x + s * 6.2, -D / 2, 3.0), (1.4, D, 6), WOOD, mi)
    # the fold-down table at the window, a bracket
    B.box((0, -3.0, 12.4), (8, 6, 0.8), WOOD_LT, mi)
    bar(B, (0, -0.2, 7), (0, -4.0, 12.0), 0.6, BRASS, mi)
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
    # the pendant lamp: a glass shade, its underside lit
    down(-3, 3, -3, 3, H - 6, LAMP)
    for a in range(6):
        t0, t1 = a / 6 * math.tau, (a + 1) / 6 * math.tau
        B.quad([(math.cos(t0) * 4, math.sin(t0) * 4, H - 6), (math.cos(t1) * 4, math.sin(t1) * 4, H - 6),
                (math.cos(t1) * 1.5, math.sin(t1) * 1.5, H - 3), (math.cos(t0) * 1.5, math.sin(t0) * 1.5, H - 3)], BRASS, mi)
    B.finish("lib_rb2_ceiling", ao=0.0, top=0.0, bounce=0.3)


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
        # a mesa: a stepped slab with a flat top, its foot widening (a silhouette facing -Y)
        B.box((x + w / 2, 0, h / 2), (w, 6, h), c, mi)
        B.box((x + w / 2, 2, h * 0.18), (w * 1.3, 8, h * 0.36), MESA_FAR2, mi)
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
            B.box((x, 0, 14), (rnd.uniform(20, 40), 10, rnd.uniform(16, 34)), RED_R, mi)          # a rock cut's face
            B.box((x + 6, -3, 6), (14, 8, 12), RED_RD, mi)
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
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_rb2_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
