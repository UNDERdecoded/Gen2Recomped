# COLOSSEUM+ asset library (CPLUS-LEAGUE-6, 2026-12-25, "-- league6"): ORIGINAL models for THE HALL OF FAME, the great
# computer room beyond the CHAMPION's chamber (COLOSSEUM_PLUS.md 50.4 / 50.9) - built headless from code (no disc data, no
# reference image; seeded, so a run rebuilds the same file). The League's look (league4): pale marble, bronze and gold
# fittings, teal glass, with dark slate machine cabinets and their lit panels.
#   * lib_fame_mainframe_lg6  THE HALL OF FAME MAINFRAME: a curved wall of slate server cabinets (lit panel rows) either
#                             side of the great record screen (a bronze frame, six record tiles, the gold medallion over
#                             it), the operator's console in front, a marble plinth and crown; 156 u wide, 80 u tall,
#                             front at the origin's -Y (the console reaches 16 u toward the camera)
#   * lib_fame_healer_lg6     THE HEALING MACHINE: a marble pedestal, the white machine body, six ball cradles on the
#                             tray (six balls lying in them), a bronze arch over the tray, the back panel's screen and
#                             lights, two glass coils; 32 u wide, 34 u tall
#   * lib_fame_databank_lg6   a DATA BANK column for the room's sides: a slate tower of lit panel strips, a marble cap
#                             and a glass ring; 16 x 14 u, 68 u tall
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y (faces the camera at f 0).
#   blender.exe -b --factory-startup --python make_library_models_league6.py -- <outdir> [name,name,...]
# then: python pack_glb.py <outdir>/<name>.glb  (each file < 64 KB)
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])   # PAL, hx, reset, material, Builder, export, model, MODELS, OUT, ONLY, tex_*
import random
MODELS.clear()
SEEDL6 = 5006

MARBLE, MARBLE_DK, WHITE = hx("#EEE6D6"), hx("#C9BEA8"), hx("#F4F2EE")
BRONZE, BRONZE_DK, GOLD = hx("#8C6A38"), hx("#5E4422"), hx("#D8B050")
GLASS, GLASS_LT, GLASS_DK = hx("#3E8C98"), hx("#8AD8E0"), hx("#1E4A54")
SLATE, SLATE_DK, SLATE_LT = hx("#3E454C"), hx("#262B30"), hx("#5A636C")
LIT_T, LIT_G, LIT_A, LIT_R = hx("#9CF0F4"), hx("#9CF0A8"), hx("#FFD27A"), hx("#F07A6A")
RED, BALL_W = hx("#C8342E"), hx("#F2F0EA")
SCREEN, SCREEN_LT = hx("#2E7C8C"), hx("#B8F4F8")


def vc(B, key):
    return B.mat(material("league6_vc_" + key))


def lights(B, mv, rnd, x0, x1, z0, z1, y, rows, cols, rot=0.0, cx=0.0, cy=0.0):
    """a cabinet face's lit panel rows: small boxes in a grid (seeded colours, some dark), on the face plane y"""
    cr, sr = math.cos(rot), math.sin(rot)
    for r in range(rows):
        for c in range(cols):
            u = x0 + (x1 - x0) * (c + 0.5) / cols
            v = z0 + (z1 - z0) * (r + 0.5) / rows
            k = rnd.random()
            col = LIT_T if k < 0.42 else (LIT_G if k < 0.62 else (LIT_A if k < 0.78 else (LIT_R if k < 0.84 else SLATE_LT)))
            hw, hh = (x1 - x0) / cols * 0.31, (z1 - z0) / rows * 0.21
            pts = []
            for (lx, lz) in ((u - hw, v - hh), (u + hw, v - hh), (u + hw, v + hh), (u - hw, v + hh)):   # one front quad (faces -Y): small files
                pts.append((cx + cr * lx - sr * y, cy + sr * lx + cr * y, lz))
            B.quad(pts, col, mv)


def fquad(B, mv, cx, cz, w, h, y, col):
    """one flat panel facing -Y (centre cx / cz, size w x h, on the plane y) - 4 vertices instead of a box's 24"""
    B.quad([(cx - w / 2, y, cz - h / 2), (cx + w / 2, y, cz - h / 2), (cx + w / 2, y, cz + h / 2), (cx - w / 2, y, cz + h / 2)], col, mv)


def tquad(B, mv, cx, cy, w, d, z, col):
    """one flat panel facing up (centre cx / cy, size w x d, at height z)"""
    B.quad([(cx - w / 2, cy - d / 2, z), (cx + w / 2, cy - d / 2, z), (cx + w / 2, cy + d / 2, z), (cx - w / 2, cy + d / 2, z)], col, mv)


def medallion(B, mv, x, y, z, r):
    """the League medallion (league4's): a gold disc, a teal inner disc, a gold boss (facing -Y)"""
    B.cyl((x, y, z), r, r, 1.2, 16, GOLD, mv, rot=(math.pi / 2, 0))
    B.cyl((x, y - 1.2, z), r * 0.72, r * 0.72, 0.6, 16, GLASS, mv, rot=(math.pi / 2, 0))
    B.cyl((x, y - 1.8, z), r * 0.34, r * 0.1, 1.6, 6, GOLD, mv, rot=(math.pi / 2, 0))


@model
def lib_fame_mainframe_lg6():
    B = Builder(); mv = vc(B, "mainframe")
    rnd = random.Random(SEEDL6 + 1)
    # the marble plinth (the whole wall stands on it) and the crown over the screen
    B.box((0, 14, 2.0), (156, 30, 4.0), MARBLE_DK, mv)
    B.box((0, 15, 4.6), (150, 26, 1.2), MARBLE, mv)
    # THE GREAT RECORD SCREEN: a bronze frame, the glass face, six record tiles (two rows of three) with gold frames
    B.box((0, 10, 44), (72, 5, 48), BRONZE_DK, mv)
    B.box((0, 7.3, 44), (66, 0.8, 42), SCREEN, mv)
    for r in range(2):
        for c in range(3):
            tx, tz = -21 + c * 21, 54 - r * 20
            fquad(B, mv, tx, tz, 17, 15, 6.8, GOLD)
            fquad(B, mv, tx, tz, 15.4, 13.4, 6.5, SCREEN_LT if (r + c) % 2 == 0 else LIT_T)
            fquad(B, mv, tx, tz - 4.6, 11, 1.4, 6.2, SCREEN)          # the tile's name bar
    fquad(B, mv, 0, 21.2, 60, 2.6, 6.8, GOLD)                         # the gold rule under the tiles
    # the frame's piers and the crown: marble, a gold band, the League medallion over the screen
    for s in (-1, 1):
        B.box((s * 38.5, 9, 40), (5, 8, 72), MARBLE, mv)
        B.box((s * 38.5, 4.6, 40), (6, 1, 3), GOLD, mv)
    B.box((0, 10, 74), (82, 12, 4), MARBLE, mv)
    B.box((0, 3.8, 74), (82, 0.6, 1.4), GOLD, mv)
    B.box((0, 11, 78), (70, 10, 4), MARBLE_DK, mv)
    medallion(B, mv, 0, 3.2, 74, 7.0)
    # THE SERVER BANKS: four slate cabinets each side, stepping toward the camera round a curve (the wall wraps the dais)
    for s in (-1, 1):
        for k in range(4):
            a = s * (0.16 + 0.17 * k)                 # the turn toward the middle
            cx = s * (52 + k * 17.0)
            cy = 12 - k * 6.0 - (k * k) * 0.8
            B.box((cx, cy, 4 + 30), (16.4, 14, 60), SLATE, mv, rot=a)
            B.box((cx, cy, 4 + 61), (17.4, 15, 2.4), SLATE_LT, mv, rot=a)            # the cabinet's cap
            # the face (the cabinet's -Y side turned by a): the lit panel rows and the vent grille, flat panels
            cr, sr = math.cos(a), math.sin(a)
            fx, fy = cx + sr * 7.0, cy - cr * 7.0
            lights(B, mv, rnd, -5.4, 5.4, 4 + 14, 4 + 54, -0.3, 8, 3, rot=a, cx=fx, cy=fy)
            pts = []
            for (lx, lz) in ((-5.5, 4 + 5), (5.5, 4 + 5), (5.5, 4 + 10), (-5.5, 4 + 10)):
                pts.append((fx + cr * lx + sr * 0.3, fy + sr * lx - cr * 0.3, lz))
            B.quad(pts, GLASS_DK, mv)                                                 # the vent grille
    # THE OPERATOR'S CONSOLE before the screen: a marble desk, its slate top, key rows, two small screens
    B.box((0, -8, 6.5), (54, 10, 13), MARBLE_DK, mv)
    B.box((0, -8.6, 13.4), (56, 12, 0.8), SLATE, mv)
    for s in (-1, 1):
        B.box((s * 30, -6, 6.5), (6, 8, 13), MARBLE, mv, rot=s * 0.5)
    for r in range(2):                                                   # the key rows lying on the desk's top
        for c in range(8):
            tquad(B, mv, -21 + c * 6, -11 + r * 3.2, 4.4, 2.2, 13.9, LIT_T if (r + c) % 3 else LIT_A)
    for s in (-1, 1):
        B.box((s * 14, -4.6, 18.5), (14, 1.2, 9), SLATE_DK, mv)
        B.box((s * 14, -5.3, 18.5), (12, 0.4, 7.4), SCREEN_LT, mv)
        B.box((s * 14, -4.0, 14.2), (2, 2, 1.4), SLATE, mv)
    B.finish("lib_fame_mainframe_lg6", ao=0.35, top=0.2)


@model
def lib_fame_healer_lg6():
    B = Builder(); mv = vc(B, "healer")
    rnd = random.Random(SEEDL6 + 2)
    # the marble pedestal and the white body (the tray's top at z 18)
    B.box((0, 1, 2.0), (32, 20, 4.0), MARBLE_DK, mv)
    B.box((0, 1, 4.6), (30, 18, 1.2), GOLD, mv)
    B.box((0, 1, 11.5), (28, 16, 12.6), WHITE, mv)
    B.box((0, -7.2, 11.5), (24, 0.6, 8), SLATE_LT, mv)                   # the front panel
    B.box((0, -7.6, 11.5), (18, 0.4, 3), LIT_T, mv)                      # its lit strip
    B.box((0, 0, 18.2), (24, 11, 0.8), SLATE, mv)                        # the tray
    # six ball cradles (two rows of three) with six balls lying in them (red over white)
    for r in range(2):
        for c in range(3):
            x, y = -7.6 + c * 7.6, -2.6 + r * 5.2
            B.cyl((x, y, 18.4), 3.0, 3.0, 0.8, 8, SLATE_DK, mv)
            B.cyl((x, y, 19.0), 2.4, 2.4, 1.3, 8, BALL_W, mv, cap=False)
            B.cyl((x, y, 20.3), 2.4, 1.0, 1.5, 8, RED, mv)
            B.cyl((x, y - 2.0, 20.0), 0.7, 0.7, 0.5, 8, SLATE_DK, mv, rot=(math.pi / 2, 0))  # the button
    # the back panel: a slate screen board with its screen and a row of lights
    B.box((0, 8.6, 25), (28, 3, 26), SLATE, mv)
    B.box((0, 6.9, 27), (20, 0.5, 12), SCREEN, mv)
    B.box((0, 6.6, 27), (16, 0.4, 8.6), SCREEN_LT, mv)
    lights(B, mv, rnd, -11, 11, 15.6, 18.2, 6.9, 1, 8)
    B.box((0, 8.6, 38.6), (30, 4, 1.6), MARBLE, mv)
    # the bronze arch over the tray (voussoirs on a half ring) and the two glass coils at the sides
    for k in range(9):
        a = math.pi * k / 8
        B.box((math.cos(a) * 14.0, 0.5, 19 + math.sin(a) * 11.0), (3.2, 2.0, 2.6), GOLD if k % 2 else BRONZE, mv)
    for s in (-1, 1):
        B.cyl((s * 15.6, 1, 4.6), 2.4, 2.4, 1.6, 10, BRONZE_DK, mv)
        B.cyl((s * 15.6, 1, 6.2), 1.7, 1.7, 12.0, 10, GLASS_LT, mv)
        for z in (8.5, 12.0, 15.5):
            B.cyl((s * 15.6, 1, z), 2.0, 2.0, 0.7, 8, BRONZE, mv, cap=False)
        B.cyl((s * 15.6, 1, 18.2), 2.4, 1.2, 1.6, 10, BRONZE_DK, mv)
    B.finish("lib_fame_healer_lg6", ao=0.3, top=0.22)


@model
def lib_fame_databank_lg6():
    B = Builder(); mv = vc(B, "databank")
    rnd = random.Random(SEEDL6 + 3)
    B.box((0, 0, 2.0), (16, 14, 4.0), MARBLE_DK, mv)
    B.box((0, 0, 4 + 29), (14, 12, 58), SLATE, mv)
    B.box((0, -6.1, 4 + 29), (11.6, 0.4, 52), SLATE_DK, mv)
    lights(B, mv, rnd, -4.6, 4.6, 4 + 6, 4 + 52, -6.4, 12, 3)
    for s in (-1, 1):
        B.box((s * 7.1, -5.9, 4 + 29), (0.8, 0.8, 56), BRONZE, mv)
    B.box((0, 0, 63.0), (16, 14, 2.0), MARBLE, mv)
    B.cyl((0, 0, 64.0), 5.0, 5.0, 2.6, 12, GLASS_LT, mv)
    B.cyl((0, 0, 66.6), 5.6, 3.0, 1.4, 12, BRONZE, mv)
    B.finish("lib_fame_databank_lg6", ao=0.35, top=0.2)


# ---- run -----------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_league6.py", "seed": SEEDL6,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_league6_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
