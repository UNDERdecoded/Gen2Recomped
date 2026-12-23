# COLOSSEUM+ asset library (POSTGAME round 13, 2026-12-22): ORIGINAL pieces for R7 THE RAIL LINE (Pyrite -> Ironhollow Rail
# Depot; COLOSSEUM_PLUS.md 15.3 "rail embankment, trestle, tunnel - a signal box, the depot yard") - built headless from code
# (no disc data, no reference image; seeded):
#   * lib_rail_bank_pg13      128 u of the freight line on its EMBANKMENT: a ballast bank (sloped sides), sleepers, two steel
#                             rails on chairs, a few loose stones - laid end to end along the road
#   * lib_rail_trestle_pg13   one 96 u span of a timber TRESTLE: deck, rails and sleepers 30 u up on three bents (posts,
#                             cross braces, sway braces) on stone footings, a walkway rail on one side
#   * lib_tunnel_portal_pg13  the line's TUNNEL PORTAL: a cut-stone arch face set in rock, a dark bore, a date stone, the
#                             track running in
#   * lib_signal_box_pg13     the SIGNAL BOX: a timber cabin with a band of windows on a brick base, a hipped tin roof with a
#                             stove pipe, an outside stair and landing, a name board, the lever frame's rodding out front
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y (faces the camera at f 0); the line pieces
# run along X.
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])
MODELS.clear()
SEED13 = 1313

BALLAST, BALLAST_DK = hx("#8A8276"), hx("#5E584F")
SLEEPER = hx("#5A4430")
RAIL, RAIL_LT = hx("#4A4B4E"), hx("#9A9CA0")
TIMBER, TIMBER_DK, TIMBER_LT = hx("#7A5A3C"), hx("#4E3A28"), hx("#9C7A54")
STONE, STONE_DK, STONE_LT = hx("#9A7E66"), hx("#6A5444"), hx("#B89C80")
BRICK, BRICK_DK = hx("#9A4A36"), hx("#6E3426")
CREAM, GREEN = hx("#D8CCA8"), hx("#3E6A48")
TIN, TIN_DK = hx("#8A8E8C"), hx("#5A5E5C")
GLASS = hx("#5A7A86")
BORE = hx("#141210")


def dquad(B, pts, color, mi):
    """a quad seen from both sides"""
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


def track(B, x0, x1, z, mi, step=8.0):
    """sleepers every `step` u and two rails along X at height z (gauge 10 u)"""
    n = int((x1 - x0) / step)
    for i in range(n + 1):
        B.box((x0 + i * step, 0, z + 0.5), (2.2, 16.0, 1.0), SLEEPER, mi)
    for s in (-1, 1):
        B.box(((x0 + x1) / 2, s * 5.0, z + 1.6), (x1 - x0, 0.9, 1.4), RAIL, mi)
        B.box(((x0 + x1) / 2, s * 5.0, z + 2.35), (x1 - x0, 1.0, 0.2), RAIL_LT, mi)


@model
def lib_rail_bank_pg13():
    rnd = random.Random(SEED13 + 1)
    B = Builder(); mi = B.mat(material("rail_bank_pg13_vc"))
    L = 128.0
    # the ballast bank: a trapezoid (top 22 wide at z 4, foot 40 wide at z -2)
    for s in (-1, 1):
        dquad(B, [(-L / 2, s * 20, -2), (L / 2, s * 20, -2), (L / 2, s * 11, 4), (-L / 2, s * 11, 4)][::(1 if s < 0 else -1)], BALLAST_DK, mi)
    dquad(B, [(-L / 2, -11, 4), (L / 2, -11, 4), (L / 2, 11, 4), (-L / 2, 11, 4)], BALLAST, mi)
    track(B, -L / 2 + 4, L / 2 - 4, 4.0, mi)
    for k in range(6):
        B.blob((rnd.uniform(-L / 2, L / 2), rnd.choice((-1, 1)) * rnd.uniform(14, 19), 0.5), (2.2, 1.8, 1.2), 0, 1.0, STONE_DK, mi, rnd, amp=0.2)
    B.finish("lib_rail_bank_pg13", ao=0.35)


@model
def lib_rail_trestle_pg13():
    rnd = random.Random(SEED13 + 2)
    B = Builder(); mi = B.mat(material("rail_trestle_pg13_vc"))
    L, H = 96.0, 30.0
    # the deck: two stringers, the sleepers and rails on top, a walkway rail on -Y
    for s in (-1, 1):
        B.box((0, s * 6.0, H - 1.5), (L, 2.4, 3.0), TIMBER_DK, mi)
    track(B, -L / 2 + 2, L / 2 - 2, H, mi, step=6.0)
    for k in range(7):
        x = -L / 2 + k * L / 6
        bar(B, (x, -10.5, H), (x, -10.5, H + 7), 0.8, TIMBER, mi)
    B.box((0, -10.5, H + 7), (L, 0.8, 0.8), TIMBER_LT, mi)
    # three bents (the span's ends and middle): four battered posts, a cap, two cross braces, a sill on a footing
    for x in (-L / 2 + 4, 0.0, L / 2 - 4):
        B.box((x, 0, H - 4), (3.4, 20.0, 2.0), TIMBER_DK, mi)                 # cap
        B.box((x, 0, 1.0), (4.0, 26.0, 2.0), TIMBER_DK, mi)                   # sill
        B.box((x, 0, -2.0), (7.0, 28.0, 4.0), STONE, mi)                       # footing
        for yb, yt in ((-12, -8), (-4, -3), (4, 3), (12, 8)):
            bar(B, (x, yb, 1.5), (x, yt, H - 4.5), 1.6, TIMBER, mi)
        bar(B, (x - 0.4, -11, 4), (x - 0.4, 9, H - 6), 0.7, TIMBER_LT, mi)
        bar(B, (x + 0.4, 11, 4), (x + 0.4, -9, H - 6), 0.7, TIMBER_LT, mi)
    # sway braces between the bents (along X, each side)
    for s in (-1, 1):
        bar(B, (-L / 2 + 4, s * 9, 6), (0, s * 7, H - 6), 0.7, TIMBER_LT, mi)
        bar(B, (0, s * 7, 6), (L / 2 - 4, s * 9, H - 6), 0.7, TIMBER_LT, mi)
    B.finish("lib_rail_trestle_pg13", ao=0.4)


@model
def lib_tunnel_portal_pg13():
    rnd = random.Random(SEED13 + 3)
    B = Builder(); mi = B.mat(material("tunnel_portal_pg13_vc"))
    W, H = 70.0, 48.0          # the portal face: across Y (the track runs along X into it at +X)
    R = 14.0                   # the bore's radius (its arch)
    # the rock the portal is set in: lumps round the face
    for k in range(9):
        a = k / 8 * math.pi
        B.blob((8, math.cos(a) * 34, 6 + math.sin(a) * 34), (14, 14, 12), 1, 1.0, STONE_DK, mi, rnd, amp=0.35)
    # the face: cut-stone blocks round an arched opening (wall pieces left / right, the arch ring, a parapet)
    for s in (-1, 1):
        B.box((2, s * (R + 9), H / 2 - 6), (6, 18, H - 12), STONE, mi)
    n = 9
    for i in range(n):
        a0 = math.pi * i / n; a1 = math.pi * (i + 1) / n
        am = (a0 + a1) / 2
        B.box((1.6, math.cos(am) * (R + 3), 14 + math.sin(am) * (R + 3)), (6.6, 6.2, 4.2), STONE_LT if i % 2 else STONE, mi, rot=0.0)
    B.box((2, 0, 14 + R + 9), (6, 2 * (R + 18), 6), STONE, mi)               # spandrel over the arch
    B.box((1, 0, H - 4), (8, 2 * (R + 22), 3), STONE_DK, mi)                  # parapet
    B.box((-1.4, 0, 14 + R + 7), (0.6, 10, 4), STONE_LT, mi)                  # date stone
    # the dark bore: a box going in (+X) under the arch, its vault a half cylinder
    B.box((22, 0, 7), (40, 2 * R, 14), BORE, mi)
    B.cyl((2, 0, 14), R, R, 40, 10, BORE, mi, rot=(0, math.pi / 2))
    track(B, -20, 40, 0.0, mi, step=7.0)
    B.finish("lib_tunnel_portal_pg13", ao=0.45)


@model
def lib_signal_box_pg13():
    rnd = random.Random(SEED13 + 4)
    B = Builder(); mi = B.mat(material("signal_box_pg13_vc"))
    Wx, Dy = 30.0, 18.0
    # the brick base (the locking room) and its little windows
    B.box((0, 0, 6), (Wx, Dy, 12), BRICK, mi)
    for x in (-8, 8):
        B.box((x, -Dy / 2 - 0.1, 6), (5, 0.4, 5), BRICK_DK, mi)
    # the timber cabin: cream boards, a green band, the window band all round
    B.box((0, 0, 19), (Wx + 1, Dy + 1, 14), CREAM, mi)
    for s in (-1, 1):
        B.box((0, s * (Dy / 2 + 0.6), 21.5), (Wx - 2, 0.3, 6.0), GLASS, mi)
        for k in range(6):
            B.box((-Wx / 2 + 1 + k * (Wx - 2) / 5, s * (Dy / 2 + 0.7), 21.5), (0.8, 0.3, 6.4), GREEN, mi)
    for s in (-1, 1):
        B.box((s * (Wx / 2 + 0.6), 0, 21.5), (0.3, Dy - 2, 6.0), GLASS, mi)
    B.box((0, 0, 12.4), (Wx + 2, Dy + 2, 0.8), GREEN, mi)
    # the hipped tin roof (two sloped planes + two hips) and a stove pipe
    rz = 26.0
    dquad(B, [(-Wx / 2 - 2, -Dy / 2 - 2, rz), (Wx / 2 + 2, -Dy / 2 - 2, rz), (Wx / 2 - 6, 0, rz + 7), (-Wx / 2 + 6, 0, rz + 7)], TIN, mi)
    dquad(B, [(Wx / 2 + 2, Dy / 2 + 2, rz), (-Wx / 2 - 2, Dy / 2 + 2, rz), (-Wx / 2 + 6, 0, rz + 7), (Wx / 2 - 6, 0, rz + 7)], TIN, mi)
    dquad(B, [(-Wx / 2 - 2, Dy / 2 + 2, rz), (-Wx / 2 - 2, -Dy / 2 - 2, rz), (-Wx / 2 + 6, 0, rz + 7), (-Wx / 2 + 6, 0, rz + 7.01)], TIN_DK, mi)
    dquad(B, [(Wx / 2 + 2, -Dy / 2 - 2, rz), (Wx / 2 + 2, Dy / 2 + 2, rz), (Wx / 2 - 6, 0, rz + 7.01), (Wx / 2 - 6, 0, rz + 7)], TIN_DK, mi)
    B.cyl((8, 4, rz + 2), 1.2, 1.2, 9, 6, TIN_DK, mi)
    # the outside stair up the +X end to a landing and the door
    for k in range(6):
        B.box((Wx / 2 + 4, -Dy / 2 + 3 + k * 2.4, 1 + k * 2.2), (6, 2.4, 1.0), TIMBER, mi)
    B.box((Wx / 2 + 4, Dy / 2 - 1, 13.2), (7, 6, 1.0), TIMBER_DK, mi)
    bar(B, (Wx / 2 + 7.2, -Dy / 2 + 2, 4), (Wx / 2 + 7.2, Dy / 2 + 1, 17), 0.6, TIMBER_DK, mi)
    B.box((Wx / 2 + 0.7, Dy / 2 - 1, 18), (0.4, 4, 8), TIMBER_DK, mi)         # the door
    # the name board on the camera side, the rodding run out of the base toward the line
    B.box((0, -Dy / 2 - 0.9, 27.6), (16, 0.6, 2.6), CREAM, mi)
    B.box((0, -Dy / 2 - 1.2, 27.6), (14, 0.4, 0.6), BRICK_DK, mi)
    for k in range(4):
        B.box((-6 + k * 4, -Dy / 2 - 8, 0.6), (0.8, 14, 0.8), RAIL, mi)
    B.finish("lib_signal_box_pg13", ao=0.4)


manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_pg13.py", "seed": SEED13,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_pg13_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
