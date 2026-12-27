# COLOSSEUM+ asset library (CPLUS-AERIE2-2, 2026-12-26, "-- cpaerie2b"): ORIGINAL models for RIMEWATCH STATION - the hunters'
# ground laboratory at THE BOARDING TETHER (the Frostline Road's end, under the moored AERIE II; docs/colosseum/COLOSSEUM_PLUS.md
# "cpaerie2"), and the research pieces of its rooms (plus:aerie2_lab_hall / plus:aerie2_lab_main / plus:aerie2_lab_wing).
#   * lib_aerie2b_station_cpa2b  the station's exterior: an armoured two-storey block, a lower west wing, the observatory dome,
#                                the lit entrance portal (origin = the ground at the door; the block lies north, +Y), the
#                                tether mast with its power line up toward the ship, floodlights, heat vents, frost and drifts
#   * lib_aerie2b_stationdet_cpa2b  its dressing at the SAME spot (two files under 64 KB each, as ship / ship_det): window
#                                panes, ribs, hazard chevrons, the mast + dish + power line, floodlights, pipes, roof clutter,
#                                icicles, drifts, the supply sled
#   * lib_aerie2b_tank_cpa2b     a containment tank (lit cyan column in a ribbed glass tube, frosted base, pipes)
#   * lib_aerie2b_server_cpa2b   a server cabinet pair (rows of status lights, cable trays)
#   * lib_aerie2b_board_cpa2b    the TRACKING BOARD: a wall screen (the region map, sixteen marks, side read-outs)
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y (faces the camera at f 0).
# Original geometry from code; no disc data, no reference image. Seeded: a run rebuilds the same files.
#   blender.exe -b --factory-startup --python make_library_models_cpaerie2b.py -- <outdir> [name,name,...]
import os, sys, json
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])   # PAL, hx, reset, material, Builder, export, model, MODELS, OUT, ONLY
import random
MODELS.clear()
SEED = 2612

ARMOR, ARMOR_DK = hx("#5A6170"), hx("#3A3F4B")
PANEL, PANEL_LT = hx("#B9C1CC"), hx("#D9DEE6")
STEEL, STEEL_DK = hx("#6E737C"), hx("#30333A")
GOLD = hx("#BE9850")
LIT, LIT_DIM = hx("#7FEAF4"), hx("#3E9EAA")
VIOLET = hx("#B46AF2")
GLASS, GLASS_DK = hx("#9CC8DE"), hx("#24384C")
ICE, ICE_DK = hx("#DCE9F4"), hx("#A6BCD2")
RED, AMBER, GREEN = hx("#D04A3A"), hx("#F0B040"), hx("#5BE07A")
HAZ_Y, HAZ_K = hx("#E8C23A"), hx("#202024")
CABLE = hx("#2E2F36")
WARM = hx("#FFD9A0")


def vc(B, key):
    return B.mat(material("cpaerie2b_vc_" + key))


def tube(B, a, b, r, sides, col, mi=0):
    """a straight tube from a to b (open ends)"""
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


def icicles(B, x0, x1, y, z, rnd, mv, n):
    for k in range(n):
        x = x0 + (x1 - x0) * (k + rnd.uniform(0.2, 0.8)) / n
        B.cyl((x, y, z), rnd.uniform(0.8, 1.5), 0.0, rnd.uniform(4, 8), 3, ICE, mv, rot=(math.pi, 0))   # (flipped: wide at the eave, the tip down)


def _station(name, part):
    """the station in two files under 64 KB each (as ship / ship_det): part "main" = the shell, "det" = the dressing;
    each section draws into the real builder when it belongs to `part`, else into a scratch one that is never exported"""
    Bk = Builder(); mv = vc(Bk, "station")
    Bx = Builder()
    Bm, Bd = (Bk, Bx) if part == "main" else (Bx, Bk)
    rnd = random.Random(SEED + 1)
    B = Bm
    # the foundation slab (ice-bolted) and the main block: x -80..80, y 6..96, 50 tall; armour bands, a window band
    B.box((0, 51, 1.5), (176, 104, 3), STEEL_DK, mv)
    B.box((0, 51, 27), (160, 90, 48), ARMOR, mv, bevel=1.2)
    B.box((0, 51, 52.5), (166, 96, 3), STEEL_DK, mv)                       # the roof slab's lip
    B.box((0, 5.6, 10), (161, 0.8, 4), ARMOR_DK, mv)                      # the plinth band
    B.box((0, 5.5, 33), (150, 0.6, 9), GLASS_DK, mv)                      # the upper window band (dark glass)
    B = Bm   # (r3: the panes + ribs ride in the shell file too - the dressing file was 84 KB)
    for k in range(10):                                                    # its lit panes
        x = -66 + k * 14.6
        if abs(x) > 22:
            B.box((x, 5.1, 33), (10, 0.4, 6.4), LIT_DIM if k % 3 else WARM, mv)
    for x in (-80, -40, 40, 80):                                           # armour ribs on the front
        B.box((x, 5, 26), (5, 3, 50), STEEL, mv)
    B = Bm
    B.box((0, 5.4, 46), (160, 1.2, 2.4), PANEL_LT, mv)                    # the parapet trim
    # the lower west wing (x -128..-80): generators; vents on its roof
    B.box((-104, 46, 17), (48, 70, 34), ARMOR_DK, mv, bevel=1.0)
    B.box((-104, 46, 35), (52, 74, 2.4), STEEL_DK, mv)
    B = Bd
    for k in range(3):
        cx = -116 + k * 12
        B.cyl((cx, 40, 36), 4, 3.2, 8, 6, STEEL, mv, cap=False)
        B.cyl((cx, 40, 44), 3.3, 3.3, 0.6, 6, STEEL_DK, mv)
    B = Bm
    B.box((-104, 10.6, 14), (30, 0.6, 14), STEEL, mv)                     # the wing's service shutter
    B = Bd
    for k in range(3):
        B.box((-104, 10.2, 9 + k * 4), (28, 0.4, 0.6), STEEL_DK, mv)
    # the east annexe (x 80..118, a lab block with a long window) and the OBSERVATORY DOME on the main roof
    B = Bm
    B.box((99, 56, 20), (38, 64, 40), ARMOR, mv, bevel=1.0)
    B.box((99, 23.6, 24), (30, 0.5, 8), GLASS_DK, mv)
    B.box((99, 23.3, 24), (26, 0.4, 5), LIT, mv)
    B.box((99, 56, 41), (42, 68, 2.4), STEEL_DK, mv)
    B.cyl((40, 60, 54), 26, 26, 6, 20, STEEL, mv)
    B.blob((40, 60, 58), (24, 24, 20), 2, 1.0, PANEL_LT, mv, amp=0.0)
    B.box((40, 37.5, 66), (8, 2, 18), GLASS_DK, mv, rot=0.0)              # the dome's slit
    B.box((40, 37.0, 66), (5, 1, 14), LIT_DIM, mv)
    # the ENTRANCE PORTAL: a protruding armoured frame round the door (x -20..20, y -10..6), hazard edges, lit frame
    B.box((-17, -2, 18), (6, 16, 36), ARMOR_DK, mv)
    B.box((17, -2, 18), (6, 16, 36), ARMOR_DK, mv)
    B.box((0, -2, 38.5), (40, 16, 5), ARMOR_DK, mv)
    B.box((0, -10.3, 40), (30, 0.6, 3.2), PANEL_LT, mv)                   # the station's name plate
    B.box((0, -10.6, 40), (22, 0.3, 1.4), LIT, mv)
    B.box((0, 4.6, 16), (28, 1.2, 32), STEEL_DK, mv)                      # the door leaf (set back)
    B.box((0, 3.9, 16), (0.6, 0.4, 30), LIT, mv)                          # its centre seam (lit)
    B.box((-13.8, -10, 16), (0.8, 0.6, 32), LIT, mv)                      # the lit door frame
    B.box((13.8, -10, 16), (0.8, 0.6, 32), LIT, mv)
    B.box((0, -10, 32.4), (28.4, 0.6, 0.8), LIT, mv)
    B = Bd
    for k in range(4):                                                     # hazard bands on the jambs (yellow; the dark jamb between)
        B.box((-17, -10.4, 3 + k * 8), (5.6, 0.3, 4), HAZ_Y if k % 2 == 0 else AMBER, mv)
        B.box((17, -10.4, 3 + k * 8), (5.6, 0.3, 4), HAZ_Y if k % 2 == 0 else AMBER, mv)
    B = Bm
    B.box((0, -16, 0.6), (44, 14, 1.2), STEEL_DK, mv)                     # the grated threshold
    B = Bd
    for k in range(3):
        B.box((0, -20 + k * 4, 1.3), (40, 0.6, 0.3), STEEL, mv)
    B.box((24, -11, 12), (4, 2, 6), STEEL, mv)                            # the keypad
    B.box((24, -12.1, 13), (2.6, 0.3, 3), GREEN, mv)
    # the TETHER MAST (north-east roof corner): a lattice tower, a dish, the power line up toward the ship (north, high)
    for (x, y) in ((58, 82), (70, 82), (58, 94), (70, 94)):
        tube(B, (x, y, 54), (64 + (x - 64) * 0.35, 88 + (y - 88) * 0.35, 112), 0.9, 4, STEEL, mv)
    for zz in (68, 84, 100):
        B.box((64, 88, zz), (10 - (zz - 54) * 0.1, 10 - (zz - 54) * 0.1, 0.8), STEEL_DK, mv)
    B.cyl((64, 88, 112), 2.2, 1.4, 4, 8, STEEL_DK, mv)
    B.box((64, 88, 117), (1.2, 1.2, 2), RED, mv)
    B.cyl((52, 78, 98), 9, 1.5, 4, 8, PANEL_LT, mv, rot=(1.0, -0.6))     # the uplink dish (tilted up at the ship)
    tube(B, (64, 88, 114), (40, 236, 120), 1.1, 5, CABLE, mv)             # the power line north to the hull's south rim (placed 320 u south of the ship's centre)
    # floodlight posts at the front corners, lit heads aimed at the door
    for s in (-1, 1):
        x = s * 66
        B.cyl((x, -18, 0), 1.4, 1.1, 40, 5, STEEL_DK, mv, cap=False)
        B.box((x - s * 2.5, -19, 40), (7, 4, 3.6), STEEL, mv, rot=s * 0.5)
        B.box((x - s * 3.2, -21.2, 39.6), (5.2, 0.4, 2.4), WARM, mv, rot=s * 0.5)
    # heat-exchanger pipes along the west wing's front, a steam stack
    for k in range(3):
        tube(B, (-126, 10 - k * 0.0, 4 + k * 5), (-84, 10, 4 + k * 5), 1.4, 6, STEEL, mv)
    B.cyl((-136, 30, 0), 5, 4, 46, 8, ARMOR_DK, mv)
    B.cyl((-136, 30, 46), 4.4, 4.4, 2, 8, RED, mv, cap=False)
    # roof clutter: AC units, the hatch, a railing line
    for (x, y) in ((-50, 30), (-30, 70), (0, 80)):
        B.box((x, y, 57), (14, 10, 6), STEEL, mv)
        B.box((x, y - 5.3, 57), (10, 0.4, 3), STEEL_DK, mv)               # the intake grille
    for x in (-76, 0, 76):
        B.box((x, 8, 58), (0.8, 0.8, 8), STEEL, mv)
    B.box((0, 8, 61.5), (152, 0.7, 0.7), STEEL, mv)
    # frost on the roofs, icicles on the eaves, drifts against the walls
    B = Bm
    B.box((0, 51, 54.3), (160, 90, 0.6), ICE, mv)
    B.box((-104, 46, 36.4), (48, 70, 0.5), ICE, mv)
    B = Bd
    icicles(B, -78, 78, 2.6, 51, rnd, mv, 14)
    icicles(B, -126, -82, 10.4, 34, rnd, mv, 4)
    B = Bm   # (r2: the drifts ride in the shell file - the dressing file was 120 KB)
    for (x, y, sx) in ((-60, 4, 30), (52, 4, 34), (-112, 10, 22)):
        B.blob((x, y, -1.5), (sx, 7, 5), 1, 1.0, ICE if x < 0 else ICE_DK, mv, rnd=rnd, amp=0.25)
    # a supply sled and crates by the west wing
    B.box((-100, -14, 4), (26, 12, 6), STEEL_DK, mv)
    B.box((-104, -14, 10.5), (10, 9, 7), GOLD, mv)
    B.box((-93, -15, 9.5), (8, 8, 5), ARMOR, mv)
    Bx.bm.free()
    Bk.finish(name, ao=0.32, top=0.24, bounce=0.05)


@model
def lib_aerie2b_station_cpa2b():
    _station("lib_aerie2b_station_cpa2b", "main")


@model
def lib_aerie2b_stationdet_cpa2b():
    _station("lib_aerie2b_stationdet_cpa2b", "det")


@model
def lib_aerie2b_tank_cpa2b():
    B = Builder(); mv = vc(B, "tank")
    rnd = random.Random(SEED + 2)
    B.cyl((0, 0, 0), 13, 12, 6, 12, STEEL_DK, mv)
    B.cyl((0, 0, 6), 11, 11, 1.0, 12, GOLD, mv)
    B.cyl((0, 0, 7), 9.5, 9.5, 34, 12, GLASS, mv, cap=False)              # the glass tube
    B.cyl((0, 0, 8), 6.5, 6.5, 31, 10, LIT, mv)                           # the lit column inside
    for zz in (14, 24, 34):                                                # ribs
        B.cyl((0, 0, zz), 10.0, 10.0, 1.0, 12, STEEL, mv, cap=False)
    B.cyl((0, 0, 41), 11, 12, 5, 12, STEEL_DK, mv)
    B.cyl((0, 0, 46), 7, 5, 3, 10, STEEL, mv)
    tube(B, (4, 0, 48), (4, 8, 54), 1.1, 5, CABLE, mv)
    tube(B, (-4, 0, 48), (-6, 10, 52), 1.1, 5, STEEL, mv)
    B.box((0, -12.6, 3), (8, 0.5, 3), LIT_DIM, mv)                        # the read-out on the base
    B.box((-2.4, -12.9, 3), (1.4, 0.3, 1.4), GREEN, mv)
    B.blob((0, 0, 0), (15, 15, 3), 1, 1.0, ICE, mv, rnd=rnd, amp=0.25)    # frost on the base
    B.finish("lib_aerie2b_tank_cpa2b", ao=0.25, top=0.22, bounce=0.1)


@model
def lib_aerie2b_server_cpa2b():
    B = Builder(); mv = vc(B, "server")
    rnd = random.Random(SEED + 3)
    for s in (-1, 1):
        x = s * 9.5
        B.box((x, 0, 19), (18, 12, 38), STEEL_DK, mv, bevel=0.5)
        B.box((x, -6.2, 19), (15, 0.4, 34), ARMOR_DK, mv)
        for r in range(7):   # (r1: 9 rows -> 64.4 KB, over the budget)
            for c in range(3):
                col = rnd.choice((LIT, LIT, GREEN, AMBER, LIT_DIM, RED))
                B.box((x - 5 + c * 5, -6.6, 6 + r * 4.4), (3.4, 0.3, 1.0), col, mv)
    B.box((0, 0, 38.8), (40, 14, 1.6), STEEL, mv)                         # the cable tray
    for k in range(4):
        tube(B, (-15 + k * 10, 2, 39.6), (-15 + k * 10, 8, 44), 0.9, 4, CABLE, mv)
    B.finish("lib_aerie2b_server_cpa2b", ao=0.25, top=0.2, bounce=0.06)


@model
def lib_aerie2b_board_cpa2b():
    B = Builder(); mv = vc(B, "board")
    rnd = random.Random(SEED + 4)
    B.box((0, 0, 26), (84, 5, 44), STEEL_DK, mv, bevel=0.8)               # the frame
    B.box((0, -2.7, 27), (76, 0.4, 36), GLASS_DK, mv)                     # the screen
    # the region map: land masses (dim) and the sixteen marks (lit, a few violet = recovered)
    for (x, z, w, h) in ((-22, 30, 26, 16), (8, 22, 22, 12), (20, 36, 16, 10), (-6, 38, 12, 6), (-28, 16, 12, 6)):
        B.box((x, -3.0, z), (w, 0.2, h), LIT_DIM, mv)
    for k in range(16):
        x, z = rnd.uniform(-34, 34), rnd.uniform(12, 42)
        B.box((x, -3.3, z), (2.0, 0.2, 2.0), VIOLET if k % 5 == 0 else LIT, mv)
    B.box((0, -3.2, 44), (70, 0.2, 1.0), PANEL_LT, mv)                    # the title strip
    for s in (-1, 1):                                                      # side read-out columns
        for r in range(5):
            B.box((s * 36, -3.3, 14 + r * 6), (2.4, 0.2, 3.8), AMBER if r == 2 else LIT_DIM, mv)
    B.box((0, -1, 2.5), (60, 8, 5), ARMOR_DK, mv)                         # the console sill
    for k in range(8):
        B.box((-21 + k * 6, -5.2, 5.2), (4, 0.4, 0.8), LIT if k % 2 else GOLD, mv)
    B.finish("lib_aerie2b_board_cpa2b", ao=0.25, top=0.22, bounce=0.06)


@model
def lib_aerie2b_blocker_cpa2b():
    """a tiny dark plinth: worn by the station's hidden ROAD COLLIDERS (catalog aerie2b.blocker; road decor draws an original
    model at its own size, and a model's collision is cached with the first catalog piece that loads it - so the colliders
    get their own files)"""
    B = Builder(); mv = vc(B, "blocker")
    B.box((0, 0, 0.5), (3, 3, 1), STEEL_DK, mv)
    B.finish("lib_aerie2b_blocker_cpa2b", ao=0.1, top=0.1)


@model
def lib_aerie2b_blockers_cpa2b():
    B = Builder(); mv = vc(B, "blockers")
    B.box((0, 0, 0.5), (2, 2, 1), STEEL_DK, mv)
    B.finish("lib_aerie2b_blockers_cpa2b", ao=0.1, top=0.1)


# ---- run -----------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_cpaerie2b.py", "seed": SEED,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_cpaerie2b_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
