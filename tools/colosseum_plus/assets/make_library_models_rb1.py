# COLOSSEUM+ asset library (RAILBIKE round 1, 2026-12-22): ORIGINAL pieces for THE ORRE RAIL LINE (stations, the passenger
# car) and BIKE TUNING (the workshop, the jump gaps) - built headless from code (no disc data, no reference image; seeded):
#   * lib_rb1_station     an ORRE RAIL ticket office: a stucco booth on a stone plinth, a ticket window with bars and a
#                         counter ledge, a timber awning on posts with a tin roof, a name board with the line's wheel
#                         emblem, a round clock, a lamp bracket, a stove pipe
#   * lib_rb1_board       the TIMETABLE BOARD: a green board ruled with cream lines on two posts under a little tin roof
#   * lib_rb1_seat        a passenger car's SEAT BAY: two padded benches facing each other, a little table between
#   * lib_rb1_window      a passenger car's WINDOW BAY (wall section): wood panelling, a sash window showing the desert
#                         (sky / sand bands in vertex colour), a brass luggage rail
#   * lib_rb1_gap         a JUMP GAP: a dry crack in the ground - a dark cleft with broken, raised lips (lies on the land)
#   * lib_rb1_ramp        a timber KICKER RAMP in front of a gap
#   * lib_rb1_bike_stand  the workshop's BIKE STAND: a work stand with a spare wheel, a parts rack, a tool board
#   * lib_rb1_trial_post  a TIME TRIAL post: a striped pole with a chequered flag board and a lamp
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y (faces the camera at f 0).
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])
MODELS.clear()
SEEDR = 2201

STUCCO, STUCCO_DK, STUCCO_LT = hx("#C9A47A"), hx("#9C7C58"), hx("#E0C49C")
STONE, STONE_DK = hx("#8E7A66"), hx("#5E4E40")
TIMBER, TIMBER_DK, TIMBER_LT = hx("#7A5A3C"), hx("#4A3624"), hx("#A07C56")
TIN, TIN_DK = hx("#8C918E"), hx("#5C605E")
RED, RED_DK = hx("#A8402E"), hx("#6E2A20")
CREAM = hx("#E2D6B0")
GREEN, GREEN_DK = hx("#2F5A44"), hx("#1E3A2C")
GLASS_DK = hx("#22303A")
BRASS = hx("#C49A3C")
IRON = hx("#3C3E42")
CUSH, CUSH_DK = hx("#8A3A30"), hx("#5E2620")
SKY, SKY_LO, SAND, SAND_DK = hx("#9CC4DE"), hx("#E6CFA4"), hx("#D2A46A"), hx("#A8784A")
EARTH, EARTH_DK, VOID = hx("#A07850"), hx("#6E5036"), hx("#0E0B09")
BLACK, WHITE, YELLOW = hx("#1C1C1E"), hx("#EDEDE6"), hx("#E0B830")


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


def wheel(B, c, r, mi, axis="y", spokes=8, col=IRON, rim=TIMBER_DK):
    """a spoked wheel standing in the XZ plane (axis y) at c"""
    n = 10
    for i in range(n):
        a0, a1 = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
        p0 = (c[0] + math.cos(a0) * r, c[1], c[2] + math.sin(a0) * r)
        p1 = (c[0] + math.cos(a1) * r, c[1], c[2] + math.sin(a1) * r)
        bar(B, p0, p1, 1.0, rim, mi)
    for i in range(spokes):
        a = 2 * math.pi * i / spokes
        bar(B, c, (c[0] + math.cos(a) * r, c[1], c[2] + math.sin(a) * r), 0.35, col, mi)
    B.cyl((c[0], c[1] - 0.8, c[2]), 1.0, 1.0, 1.6, 8, col, mi, rot=(math.pi / 2, 0))


@model
def lib_rb1_station():
    rnd = random.Random(SEEDR + 1)
    B = Builder(); mi = B.mat(material("rb1_station_vc"))
    W, D, H = 34.0, 18.0, 19.0
    B.box((0, 2, 1.0), (W + 4, D + 4, 2.0), STONE, mi)                        # the plinth
    B.box((0, 2, 2 + H / 2), (W, D, H), STUCCO, mi)                           # the booth
    B.box((0, 2, 2 + 1.2), (W + 0.6, D + 0.6, 2.4), STUCCO_DK, mi)            # a dado band
    B.box((0, 2, 2 + H + 0.8), (W + 1.6, D + 1.6, 1.6), STUCCO_LT, mi)        # a cornice
    # the ticket window (front, -Y): a dark opening, bars, a counter ledge, a little hood
    fy = 2 - D / 2 - 0.2
    B.box((-6, fy, 11), (12, 0.4, 8), GLASS_DK, mi)
    for k in range(5):
        B.box((-11 + k * 2.5, fy - 0.3, 11), (0.35, 0.3, 8), BRASS, mi)
    B.box((-6, fy - 1.6, 6.8), (14, 3.2, 0.8), TIMBER, mi)
    B.box((-6, fy - 0.6, 15.6), (14, 1.2, 0.6), TIMBER_DK, mi)
    # the door (front right) and a poster frame
    B.box((9, fy, 9), (7, 0.4, 13), TIMBER_DK, mi)
    B.box((9, fy - 0.3, 9), (5.6, 0.3, 11.6), TIMBER, mi)
    B.box((11.2, fy - 0.6, 9), (0.6, 0.4, 0.6), BRASS, mi)
    # windows on the sides
    for s in (-1, 1):
        B.box((s * (W / 2 + 0.2), 2, 12), (0.4, 8, 6), GLASS_DK, mi)
        B.box((s * (W / 2 + 0.4), 2, 12), (0.3, 8.8, 0.6), TIMBER, mi)
    # the awning over the front: four posts, beams, a sloped tin roof
    ay = 2 - D / 2 - 9
    for x in (-15, -5, 5, 15):
        B.box((x, ay, 1 + 9), (1.4, 1.4, 18), TIMBER, mi)
    B.box((0, ay, 19.2), (34, 1.6, 1.4), TIMBER_DK, mi)
    dquad(B, [(-18, ay - 2, 19.8), (18, ay - 2, 19.8), (18, 2 - D / 2, 22.4), (-18, 2 - D / 2, 22.4)], TIN, mi)
    for k in range(9):
        B.box((-16 + k * 4, ay + 3.5, 21.2), (0.4, 9, 0.3), TIN_DK, mi, rot=0.0)
    # the roof of the booth (low, tin) and a stove pipe
    dquad(B, [(-W / 2 - 1, 2 - D / 2 - 1, 2 + H + 1.6), (W / 2 + 1, 2 - D / 2 - 1, 2 + H + 1.6), (W / 2 + 1, 2 + D / 2 + 1, 2 + H + 3.6), (-W / 2 - 1, 2 + D / 2 + 1, 2 + H + 3.6)], TIN_DK, mi)
    B.cyl((12, 7, 2 + H + 2), 1.1, 1.1, 8, 8, IRON, mi)
    # the name board on the roof edge: a red board with a cream band and the line's wheel emblem (no letters)
    B.box((0, 2 - D / 2 - 1.6, 2 + H + 5.5), (26, 0.8, 6), RED, mi)
    B.box((0, 2 - D / 2 - 2.1, 2 + H + 5.5), (22, 0.3, 1.6), CREAM, mi)
    for x in (-11, 11):
        B.box((x, 2 - D / 2 - 1.4, 2 + H + 2), (0.8, 0.8, 4), TIMBER_DK, mi)
    wheel(B, (0, 2 - D / 2 - 2.6, 2 + H + 5.5), 2.6, mi, spokes=6, col=CREAM, rim=CREAM)
    # the clock on a bracket (front left corner)
    B.box((-W / 2 - 1.5, 2 - D / 2, 19), (3, 0.8, 0.8), IRON, mi)
    B.cyl((-W / 2 - 3, 2 - D / 2 - 0.4, 19), 2.4, 2.4, 1.0, 14, CREAM, mi, rot=(math.pi / 2, 0))
    B.cyl((-W / 2 - 3, 2 - D / 2 - 0.4, 19), 2.8, 2.8, 0.8, 14, IRON, mi, rot=(math.pi / 2, 0))
    bar(B, (-W / 2 - 3, 2 - D / 2 - 1.1, 19), (-W / 2 - 3, 2 - D / 2 - 1.1, 20.8), 0.3, BLACK, mi)
    bar(B, (-W / 2 - 3, 2 - D / 2 - 1.1, 19), (-W / 2 - 1.8, 2 - D / 2 - 1.1, 19.4), 0.3, BLACK, mi)
    # a lamp on a bracket by the door
    B.box((15, fy - 1.5, 16), (0.6, 3, 0.6), IRON, mi)
    B.cyl((15, fy - 3, 14.4), 1.0, 1.4, 2.4, 6, BRASS, mi)
    # a bench under the awning and a crate of parcels
    B.box((-12, ay + 4, 4.2), (10, 3, 0.8), TIMBER_LT, mi)
    for x in (-16, -8): B.box((x, ay + 4, 2), (1, 2.6, 4), TIMBER_DK, mi)
    B.box((13, ay + 5, 3), (5, 4, 4), TIMBER, mi)
    B.box((13, ay + 5, 5.4), (3.6, 3, 1.0), STUCCO_LT, mi)
    B.finish("lib_rb1_station", ao=0.38)


@model
def lib_rb1_board():
    B = Builder(); mi = B.mat(material("rb1_board_vc"))
    for x in (-9, 9):
        B.box((x, 0, 9), (1.4, 1.4, 18), TIMBER, mi)
    B.box((0, -0.2, 13), (17, 0.8, 10), GREEN, mi)
    B.box((0, 0.3, 13), (18.4, 0.6, 11.4), TIMBER_DK, mi)
    for k in range(6):
        y = 16.6 - k * 1.5
        B.box((-3, -0.7, y), (9, 0.2, 0.45), CREAM, mi)
        B.box((5.5, -0.7, y), (4, 0.2, 0.45), YELLOW if k == 0 else CREAM, mi)
    B.box((0, -0.7, 17.8), (14, 0.2, 0.6), RED, mi)
    dquad(B, [(-10.5, -3, 19.4), (10.5, -3, 19.4), (10.5, 2, 20.6), (-10.5, 2, 20.6)], TIN_DK, mi)
    B.box((0, 0, 0.5), (22, 4, 1.0), STONE, mi)
    B.finish("lib_rb1_board", ao=0.3)


@model
def lib_rb1_seat():
    B = Builder(); mi = B.mat(material("rb1_seat_vc"))
    for s in (-1, 1):
        y = s * 9
        B.box((0, y, 3), (22, 6, 6), TIMBER_DK, mi)                           # the base
        B.box((0, y, 7), (21, 6.4, 2.4), CUSH, mi)                 # the seat cushion
        B.box((0, y + s * 3.6, 12), (21, 2.0, 10), CUSH_DK, mi)    # the back
        B.box((0, y + s * 4.8, 17.4), (22, 1.2, 1.2), TIMBER, mi)             # the back's top rail
        for x in (-11.2, 11.2):
            B.box((x, y, 9), (1.2, 7, 2), TIMBER, mi)                         # arm rests
    B.box((0, 0, 9.6), (8, 6, 0.8), TIMBER_LT, mi)                            # the little table
    bar(B, (0, 0, 9.2), (0, 0, 0.5), 0.9, IRON, mi)
    B.finish("lib_rb1_seat", ao=0.35)


@model
def lib_rb1_window():
    B = Builder(); mi = B.mat(material("rb1_window_vc"))
    W = 40.0
    B.box((0, 0.6, 7), (W, 1.2, 14), TIMBER_DK, mi)                           # the panelling (wall at +Y)
    for k in range(4):
        B.box((-15 + k * 10, -0.1, 7), (8, 0.3, 10), TIMBER, mi)
    B.box((0, -0.2, 14.4), (W, 0.8, 0.9), BRASS, mi)                          # sill rail
    # the window: a frame round a view of the desert (sky bands over sand bands)
    B.box((0, 0.6, 24), (W, 1.2, 20), TIMBER_DK, mi)
    bands = [(SKY, 31.5, 5), (SKY_LO, 27.0, 4), (SAND, 22.5, 5), (SAND_DK, 18.5, 3)]
    for col, z, h in bands:
        B.box((0, -0.1, z), (30, 0.2, h), col, mi)
    B.box((-8, -0.25, 24.8), (6, 0.2, 2.6), SAND_DK, mi)                      # a far mesa on the horizon
    B.box((9, -0.25, 25.4), (4, 0.2, 3.8), SAND_DK, mi)
    for x in (-15.5, 0, 15.5):
        B.box((x, -0.4, 24.5), (1.2, 0.6, 17), TIMBER, mi)                     # mullions
    for z in (16, 33):
        B.box((0, -0.4, z), (32, 0.6, 1.2), TIMBER, mi)
    B.box((0, 0.6, 36), (W, 1.2, 4), CREAM, mi)                               # the frieze
    B.box((0, -3.0, 37.5), (W - 2, 6, 0.5), BRASS, mi)                         # the luggage rack
    for x in (-18, 0, 18):
        bar(B, (x, 0, 39), (x, -5.5, 37.5), 0.4, BRASS, mi)
    B.box((6, -3.0, 39.2), (8, 4, 3), TIMBER_LT, mi)                          # a case on the rack
    B.finish("lib_rb1_window", ao=0.3)


@model
def lib_rb1_gap():
    rnd = random.Random(SEEDR + 5)
    B = Builder(); mi = B.mat(material("rb1_gap_vc"))
    L, Wd = 120.0, 22.0
    n = 16
    # the cleft: a dark trough (its floor below the land) whose walls slope out to jagged lips at the land's height
    prev = None
    for i in range(n + 1):
        x = -L / 2 + i * L / n
        taper = 1.0 - (abs(x) / (L / 2)) ** 3
        w = Wd / 2 * (0.45 + 0.55 * taper) + rnd.uniform(-1.2, 1.2)
        lipA, lipB = -w + rnd.uniform(-1, 1), w + rnd.uniform(-1, 1)
        cur = (x, lipA, lipB, -14 * taper - 0.5)
        if prev:
            px, pa, pb, pz = prev
            x2, a2, b2, z2 = cur
            dquad(B, [(px, pa, 0.4), (x2, a2, 0.4), (x2, a2 * 0.3, z2), (px, pa * 0.3, pz)], VOID, mi)
            dquad(B, [(px, pb * 0.3, pz), (x2, b2 * 0.3, z2), (x2, b2, 0.4), (px, pb, 0.4)], VOID, mi)
            dquad(B, [(px, pa * 0.3, pz), (x2, a2 * 0.3, z2), (x2, b2 * 0.3, z2), (px, pb * 0.3, pz)], VOID, mi)
            # the broken lips: a raised rim of cracked earth either side
            for s, l0, l1 in ((-1, pa, a2), (1, pb, b2)):
                o = s * 4.5
                dquad(B, [(px, l0, 0.4), (x2, l1, 0.4), (x2, l1 + o, 1.2), (px, l0 + o, 1.2)], EARTH_DK, mi)
                dquad(B, [(px, l0 + o, 1.2), (x2, l1 + o, 1.2), (x2, l1 + o * 2.2, 0.0), (px, l0 + o * 2.2, 0.0)], EARTH, mi)
        prev = cur
    for k in range(10):
        x = rnd.uniform(-L / 2 + 6, L / 2 - 6); s = rnd.choice((-1, 1))
        B.blob((x, s * rnd.uniform(Wd / 2 + 3, Wd / 2 + 9), 0.0), (2.4, 2.0, 1.2), 0, 1.0, EARTH_DK, mi, rnd, amp=0.25)
    B.finish("lib_rb1_gap", ao=0.2, top=0.3)


@model
def lib_rb1_ramp():
    B = Builder(); mi = B.mat(material("rb1_ramp_vc"))
    W, Dp, H = 22.0, 18.0, 6.0     # rises toward +Y (the jump runs +Y)
    for k in range(7):
        x = -W / 2 + 1.5 + k * (W - 3) / 6
        y0, y1 = -Dp / 2, Dp / 2
        bar(B, (x, y0, 0.3), (x, y1, H), 1.8, TIMBER if k % 2 else TIMBER_LT, mi, h=0.8)
    for s in (-1, 1):
        dquad(B, [(s * W / 2, -Dp / 2, 0), (s * W / 2, Dp / 2, 0), (s * W / 2, Dp / 2, H), (s * W / 2, Dp / 2, H)], TIMBER_DK, mi)
        B.box((s * (W / 2 - 0.6), Dp / 2 - 1, H / 2), (1.2, 1.2, H), TIMBER_DK, mi)
    B.box((0, Dp / 2 - 1, H / 2), (W - 2, 1.0, H), TIMBER_DK, mi)
    for x in (-W / 2 + 3, W / 2 - 3):
        B.box((x, Dp / 2 + 0.2, H - 0.6), (3, 0.3, 1.2), YELLOW, mi)
    B.finish("lib_rb1_ramp", ao=0.3)


@model
def lib_rb1_bike_stand():
    B = Builder(); mi = B.mat(material("rb1_bike_stand_vc"))
    # the work stand: a steel A-frame with a clamp arm, a spare wheel clamped up
    for s in (-1, 1):
        bar(B, (-8, s * 5, 0), (-6, 0, 18), 1.0, IRON, mi)
        bar(B, (8, s * 5, 0), (6, 0, 18), 1.0, IRON, mi)
    B.box((0, 0, 18), (14, 1.4, 1.4), IRON, mi)
    wheel(B, (0, -2, 11), 7.0, mi, spokes=10, col=hx("#9A9C9E"), rim=BLACK)
    # the parts rack behind: shelves of boxes, springs, a sprocket
    B.box((0, 9, 12), (26, 4, 24), TIMBER_DK, mi)
    for z in (6, 13, 20):
        B.box((0, 7.4, z), (25, 3.4, 0.7), TIMBER_LT, mi)
    for i, x in enumerate((-9, -3, 4, 9)):
        B.box((x, 7.2, 8.2), (4, 3, 3.6), RED if i % 2 else TIMBER, mi)
    for x in (-8, -5, -2):
        B.cyl((x, 7.0, 13.4), 1.0, 1.0, 4.0, 8, BRASS, mi)
    wheel(B, (6, 7.0, 16.5), 2.6, mi, spokes=6, col=IRON, rim=IRON)
    # the tool board on the rack's top
    B.box((0, 10.6, 28), (24, 0.8, 8), hx("#6A8A6A"), mi)
    for x in (-8, -3, 2, 7):
        B.box((x, 10.0, 28), (0.8, 0.4, 5), IRON, mi)
    # a tyre leaning on the stand
    wheel(B, (-12, -4, 6), 5.6, mi, spokes=0, col=BLACK, rim=BLACK)
    B.finish("lib_rb1_bike_stand", ao=0.35)


@model
def lib_rb1_trial_post():
    B = Builder(); mi = B.mat(material("rb1_trial_post_vc"))
    for k in range(8):
        B.box((0, 0, 1.5 + k * 3), (1.6, 1.6, 3), RED if k % 2 else WHITE, mi)
    B.box((0, 0, 0.5), (5, 5, 1.0), STONE_DK, mi)
    # the chequered board
    for i in range(6):
        for j in range(3):
            B.box((2.2 + i * 1.6, -0.3, 22 + j * 1.6), (1.6, 0.4, 1.6), BLACK if (i + j) % 2 else WHITE, mi)
    B.box((6.2, 0.1, 23.6), (10.4, 0.4, 5.6), TIMBER_DK, mi)
    B.cyl((0, 0, 25), 1.2, 1.6, 2.4, 8, BRASS, mi)
    B.finish("lib_rb1_trial_post", ao=0.3)


manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_rb1.py", "seed": SEEDR,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_rb1_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
