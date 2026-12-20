# COLOSSEUM+ asset library (RAYQUAZA round 6): ORIGINAL models for chapter E13 "The Collector" - THE SAND-CRAWLER, outside
# and in (COLOSSEUM_PLUS.md 31.16). Built headless from code (no disc data; seeded, so a run rebuilds the same files). The
# crawler is cut into pieces (each glb under the 64 KB limit after tools/colosseum_plus/assets/pack_glb.py) that
# plus/spire/CrawlerField moves together every frame:
#   * lib_cr_track       one TRACK UNIT: skirt armour, seven road wheels, the drive sprocket (bow) and the idler (stern), the
#                        tread band round them with its link grousers, return rollers, sand caked on (placed twice)
#   * lib_cr_hull_bow    the bow: the long sloped glacis in three plated slopes with seams and rivet rows, a dozer blade, the
#                        headlamps, tow hooks, the COLLECTOR's INSIGNIA (a gold ring round a cut gem) on the glacis
#   * lib_cr_hull_mid    the waist: sloped flank armour over the sponsons, plating seams, rivet lines, CARGO RACKS on both
#                        flanks (frames, lashed crates, drums), a hull LADDER, side insignia
#   * lib_cr_hull_stern  the stern: the ramp bay (a dark door frame with hinge knuckles and chain fairleads), rear lamps, two
#                        EXHAUST STACKS with heat rings, spare track links, a stern rail
#   * lib_cr_bridge      the BRIDGE CAB on the roof: angled armoured sides, a band of slit windows, a roof with two
#                        SEARCHLIGHTS, a mast with ANTENNAE and a radar bar, a railed walkway, the access hatch
#   * lib_cr_crane       the DECK CRANE: a turret ring, a lattice BOOM raised over the cargo deck, its cable and hook, a
#                        second short boom aft, roof hatches and mushroom vents
# The TOP DECK and the decks below (the crawler's own interior scale):
#   * lib_cr_deck_rail   a section of deck railing: stanchions, two rails, a toe plate (24 long)
#   * lib_cr_hatch       a raised deck hatch: coaming, a dogged lid, hinges, a wheel
#   * lib_cr_vent        a mushroom vent cluster with a grille
#   * lib_cr_cable       a coil of heavy cable on a reel stand
#   * lib_cr_deck_crane  the top deck's crane: pedestal, slewing house, jib, hook block
#   * lib_cr_windsock    a wind sock on a mast (striped, filled out)
#   * lib_cr_bridge_wall the bridge house's rear wall: plated, a door, windows over, ladders, pipes, a lamp
#   * lib_cr_catwalk     a catwalk truss over the cargo well: the deck grating, side trusses, handrails, hangers (64 long)
#   * lib_cr_pipe_run    a wall run of pipes with flanges, valves and gauges (60 long)
#   * lib_cr_gauge_panel a panel of dials and levers on a stand
#   * lib_cr_piston      the engine: a V-block with cylinder heads, rocker covers, a flywheel, exhaust manifolds
#   * lib_cr_case        a collector's display case: a plinth, glass sides, a brass frame, a lit top
#   * lib_cr_vault_ring  the vault door's round frame: a thick ring with bolts and a hub (wall dressing)
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y (faces the field camera at f 0) - the
# crawler's BOW is its front (-Y).
# Run (TEMP / config on a scratch drive, see the kit's run_blender.ps1):
#   blender.exe -b --factory-startup --python make_library_models_r6.py -- <outdir> [name,name,...]
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])   # PAL, hx, reset, tex_*, material, Builder, export, model, MODELS, OUT, ONLY
MODELS.clear()
SEED6 = 606

RUST, RUST_DK, RUST_LT = hx("#8C4E30"), hx("#5E3420"), hx("#B07048")
OCHRE, OCHRE_DK = hx("#A88452"), hx("#7C6038")
STEEL, STEEL_DK, STEEL_LT = hx("#5C5E62"), hx("#34363A"), hx("#82868A")
SAND, SAND_DK = hx("#D2B486"), hx("#A88C66")
TREAD, TREAD_LT = hx("#2E2A26"), hx("#4A433C")
VIOLET, GOLD, GOLD_DK = hx("#5A3478"), hx("#D8A840"), hx("#9C7428")
GLASS, LAMP, RED = hx("#1C2630"), hx("#FFE6A8"), hx("#B83A2E")
CANVAS, WOOD = hx("#C8B48C"), hx("#7A5A3C")


def beam(B, a, b, w, color, mi, h=None):
    """a square bar from point a to point b, w thick (h tall: a flat bar)"""
    a, b = Vector(a), Vector(b)
    d = b - a
    L = d.length
    if L < 1e-4: return
    faces = B.box((0, 0, 0), (w, h or w, L), color, mi)
    z = Vector((0, 0, 1))
    q = z.rotation_difference(d.normalized())
    mid = (a + b) / 2
    for v in {v for f in faces for v in f.verts}:
        v.co = q @ v.co + mid


def slab(B, pts, th, color, mi):
    """a thick plate from a 4-point outline (in order) offset `th` along its normal (a sloped armour plate)"""
    p = [Vector(x) for x in pts]
    n = (p[1] - p[0]).cross(p[3] - p[0]).normalized() * th
    q = [x - n for x in p]
    B.quad([tuple(x) for x in p], color, mi)
    B.quad([tuple(x) for x in reversed(q)], color, mi)
    for i in range(4):
        a, b = p[i], p[(i + 1) % 4]
        B.quad([tuple(a), tuple(q[i]), tuple(q[(i + 1) % 4]), tuple(b)], color, mi)


def rivets(B, a, b, n, color, mi, s=0.9):
    a, b = Vector(a), Vector(b)
    for k in range(n):
        p = a + (b - a) * ((k + 0.5) / n)
        B.box(tuple(p), (s, s, s), color, mi)


def insignia(B, c, r, mi, face="-y"):
    """the COLLECTOR's mark: a gold ring round a cut gem (a violet diamond), on a dark plate"""
    cx, cy, cz = c
    if face == "-y":
        B.cyl((cx, cy, cz), r * 1.25, r * 1.25, 0.5, 12, STEEL_DK, mi, rot=(math.pi / 2, 0))
        B.cyl((cx, cy - 0.5, cz), r, r, 0.6, 12, GOLD, mi, rot=(math.pi / 2, 0))
        B.cyl((cx, cy - 0.9, cz), r * 0.72, r * 0.72, 0.5, 12, STEEL_DK, mi, rot=(math.pi / 2, 0))
        B.quad([(cx, cy - 1.3, cz + r * 0.6), (cx + r * 0.42, cy - 1.3, cz), (cx, cy - 1.3, cz - r * 0.6), (cx - r * 0.42, cy - 1.3, cz)], VIOLET, mi)
    else:   # on a flank: face = "+x" or "-x"
        s = 1 if face == "+x" else -1
        B.cyl((cx, cy, cz), r * 1.25, r * 1.25, 0.5, 12, STEEL_DK, mi, rot=(0, math.pi / 2))
        B.cyl((cx + s * 0.5, cy, cz), r, r, 0.6, 12, GOLD, mi, rot=(0, math.pi / 2))
        B.cyl((cx + s * 0.9, cy, cz), r * 0.72, r * 0.72, 0.5, 12, STEEL_DK, mi, rot=(0, math.pi / 2))
        x = cx + s * 1.3
        pts = [(x, cy, cz + r * 0.6), (x, cy + r * 0.42, cz), (x, cy, cz - r * 0.6), (x, cy - r * 0.42, cz)]
        B.quad(pts if s > 0 else list(reversed(pts)), VIOLET, mi)


# ---------------------------------------------------------------------------------------------- the crawler (outside)
# Every crawler piece is modelled in the crawler's own frame (origin = the crawler's centre on the ground, bow at -Y, stern
# at +Y, hull 220 long x 100 wide); CrawlerField places each at the centre plus its offset along / across the drive.
@model
def lib_cr_track_wheels():
    """one track unit's running gear (208 long, centred): seven paired road wheels, the toothed drive sprocket at the bow, the
    idler at the stern, three return rollers"""
    B = Builder(); mi = B.mat(material("cr_wheels_vc"))
    L, W = 208.0, 24.0
    hl = L / 2
    for k in range(7):
        y = -hl + 30 + k * (L - 60) / 6
        for x in (-6.5, 6.5):
            B.cyl((x - 2.1, y, 9), 8.4, 8.4, 4.2, 8, STEEL_DK, mi, rot=(0, math.pi / 2))
        B.cyl((12.6, y, 9), 3.0, 3.0, 1.0, 6, STEEL_LT, mi, rot=(0, math.pi / 2))
    for k in range(3):
        B.cyl((-(W - 6) / 2, -hl + 50 + k * 54, 24.5), 2.6, 2.6, W - 6, 6, STEEL, mi, rot=(0, math.pi / 2))
    B.cyl((-(W - 4) / 2, -hl + 13, 14), 12.5, 12.5, W - 4, 10, STEEL_DK, mi, rot=(0, math.pi / 2))
    for k in range(10):
        a = k * math.tau / 10
        B.box((0, -hl + 13 + math.cos(a) * 13.0, 14 + math.sin(a) * 13.0), (W - 6, 2.4, 2.4), STEEL, mi)
    B.cyl((-(W - 4) / 2, hl - 13, 13), 11.5, 11.5, W - 4, 10, STEEL_DK, mi, rot=(0, math.pi / 2))
    B.cyl((W / 2 - 1, hl - 13, 13), 4.0, 4.0, 1.4, 6, STEEL_LT, mi, rot=(0, math.pi / 2))
    B.finish("lib_cr_track_wheels", ao=0.45, top=0.2)


@model
def lib_cr_track_band():
    """one track unit's band and armour: the tread runs (top / bottom, round both ends), the outer skirt with its seams, a
    mud flap, sand caked on (the moving link bars are drawn over the runs by plus/spire/CrawlerLook)"""
    rnd = random.Random(SEED6 + 1)
    img = tex_rust("cr_track_rust", RUST_DK, RUST, seed=61)
    B = Builder(); mt = B.mat(material("cr_track_rust", img)); mi = B.mat(material("cr_band_vc"))
    L, W = 208.0, 24.0
    hl = L / 2
    for (z, c) in ((1.1, TREAD), (28.2, TREAD)):
        B.box((0, 0, z), (W, L - 26, 2.2), c, mi)
    for end, yc in ((-1, -hl + 13), (1, hl - 13)):
        for k in range(1, 8):
            a = k * math.pi / 8
            y = yc + end * math.sin(a) * 14.2
            z = 14 - math.cos(a) * 14.2
            B.box((0, y, z), (W, 2.6, 5.6), TREAD_LT if k % 2 else TREAD, mi)
    # the skirt armour on the outer face (+x) with its foot rail, seams and a few rivets
    B.box((W / 2 + 1.2, 0, 21), (1.6, L - 20, 14), (1, 1, 1, 1), mt, bevel=0.3, uvmode="side", uvs=0.35)
    B.box((W / 2 + 1.4, 0, 14.2), (2.0, L - 22, 1.4), RUST, mi)
    for k in range(6):
        y = -hl + 14 + k * (L - 28) / 5
        B.box((W / 2 + 2.2, y, 21), (0.6, 1.0, 14.4), RUST_DK, mi)
        rivets(B, (W / 2 + 2.2, y + 4, 27.2), (W / 2 + 2.2, y + 16, 27.2), 3, STEEL_LT, mi, s=0.8)
    for y in (-hl + 4, hl - 4):
        B.box((W / 2 - 2, y, 20), (W - 2, 1.0, 12), RUST_DK, mi)          # the mud flaps at both ends
    for k in range(5):
        B.blob((rnd.uniform(-W / 2, W / 2), rnd.uniform(-hl + 14, hl - 14), 2.6), (rnd.uniform(4, 7), rnd.uniform(6, 10), 1.4), 1, 1.0,
               SAND if k % 2 else SAND_DK, mi, rnd, amp=0.25)
    B.finish("lib_cr_track_band", ao=0.4, top=0.25)


@model
def lib_cr_hull_section():
    """a 35-long slice of the hull's waist (placed four times): the lower hull, the sponson shelves, the sloped flank armour
    with its plating seams and rivet lines, the violet stripe, the rusted roof deck with sand on it"""
    rnd = random.Random(SEED6 + 3)
    img = tex_rust("cr_hull_rust", RUST, RUST_LT, seed=63)
    B = Builder(); mt = B.mat(material("cr_hull_rust", img)); mi = B.mat(material("cr_section_vc"))
    y0, y1 = -17.5, 17.5
    B.box((0, 0, 18), (52, y1 - y0, 20), RUST_DK, mi)
    for s in (-1, 1):
        B.box((s * 40, 0, 31), (24, y1 - y0, 3), RUST, mi)
        pts = [(s * 50, y0, 32), (s * 50, y1, 32), (s * 36, y1, 70), (s * 36, y0, 70)]
        slab(B, pts if s > 0 else list(reversed(pts)), 2.0, OCHRE, mi)
        beam(B, (s * 50.8, y0 + 0.5, 32.5), (s * 36.8, y0 + 0.5, 69.5), 0.9, RUST_DK, mi)
        rivets(B, (s * 37.4, y0 + 3, 67.5), (s * 37.4, y1 - 3, 67.5), 4, STEEL_LT, mi, s=0.9)
        rivets(B, (s * 50.6, y0 + 3, 34), (s * 50.6, y1 - 3, 34), 4, STEEL_LT, mi, s=0.9)
        beam(B, (s * 44.2, y0, 48), (s * 44.2, y1, 48), 1.2, VIOLET, mi, h=3.0)
        # weathering: a darker rust streak down the flank, sand on the shelf
        beam(B, (s * 47, rnd.uniform(-8, 8), 40), (s * 49.6, rnd.uniform(-8, 8), 33), 1.6, RUST_DK, mi, h=0.4)
    B.box((0, 0, 71), (74, y1 - y0, 2.4), (1, 1, 1, 1), mt, uvmode="top", uvs=0.3)
    B.blob((rnd.uniform(-20, 20), rnd.uniform(-8, 8), 72.4), (rnd.uniform(5, 8), rnd.uniform(5, 8), 0.8), 1, 1.0, SAND, mi, rnd, amp=0.2)
    B.finish("lib_cr_hull_section", ao=0.4, top=0.25)


@model
def lib_cr_hull_bow():
    rnd = random.Random(SEED6 + 2)
    B = Builder(); mi = B.mat(material("cr_bow_vc"))
    # the glacis: three plated slopes from the roof down to the nose, seams between, rivet rows
    slab(B, [(-36, -40, 70), (36, -40, 70), (40, -78, 52), (-40, -78, 52)], 2.2, OCHRE, mi)
    slab(B, [(-40, -78, 52), (40, -78, 52), (44, -100, 30), (-44, -100, 30)], 2.2, OCHRE_DK, mi)
    slab(B, [(-44, -100, 30), (44, -100, 30), (40, -106, 14), (-40, -106, 14)], 2.2, RUST, mi)
    for (a, b) in (((-38, -78.6, 52.6), (38, -78.6, 52.6)), ((-42, -100.6, 30.6), (42, -100.6, 30.6))):
        beam(B, a, b, 1.4, RUST_DK, mi)
        rivets(B, (a[0] + 2, a[1] - 0.8, a[2] + 1.4), (b[0] - 2, b[1] - 0.8, b[2] + 1.4), 10, STEEL_LT, mi)
    for x in (-20, 20):
        beam(B, (x, -40.8, 70.6), (x * 1.1, -78.8, 52.8), 0.9, RUST_DK, mi)
        beam(B, (x * 1.1, -78.8, 52.8), (x * 1.15, -100.8, 30.8), 0.9, RUST_DK, mi)
    # the cheeks of the nose over the track fronts
    for s in (-1, 1):
        pts = [(s * 36, -40, 70), (s * 40, -78, 52), (s * 44, -100, 30), (s * 44, -40, 30)]
        B.quad(pts if s > 0 else list(reversed(pts)), OCHRE_DK, mi)
        B.quad(list(reversed(pts)) if s > 0 else pts, OCHRE_DK, mi)
    # the dozer blade on push arms, worn bright at its edge, sand heaped on it
    for s in (-1, 1):
        beam(B, (s * 30, -96, 16), (s * 34, -116, 10), 3.0, STEEL_DK, mi)
    for k in range(5):
        a = -0.5 + k * 0.25
        B.box((0, -118 - math.cos(a) * 2, 6 + k * 3.2), (104, 2.4, 3.4), RUST if k % 2 else RUST_DK, mi)
    B.box((0, -121, 2.4), (104, 1.2, 1.6), STEEL_LT, mi)
    for k in range(3):
        B.blob((rnd.uniform(-40, 40), -116.5, 19), (rnd.uniform(6, 10), 2.4, 2.0), 1, 1.0, SAND, mi, rnd, amp=0.25)
    for s in (-1, 1):
        B.box((s * 30, -101.4, 40), (9, 3, 6), STEEL_DK, mi, bevel=0.4)
        B.cyl((s * 30, -103.2, 40), 2.6, 2.6, 0.8, 8, LAMP, mi, rot=(math.pi / 2, 0))
        B.cyl((s * 16, -107, 9), 2.2, 2.2, 5, 6, STEEL, mi, rot=(math.pi / 2, 0))
    insignia(B, (0, -60.8, 62.6), 7.5, mi)
    B.finish("lib_cr_hull_bow", ao=0.4, top=0.25)


@model
def lib_cr_racks():
    """one flank's CARGO RACKS on the sponson shelf (+x side; placed turned for the other flank) and the hull ladder"""
    rnd = random.Random(SEED6 + 5)
    B = Builder(); mi = B.mat(material("cr_racks_vc"))
    for y in (-50, -10, 30):
        for k in range(2):
            beam(B, (52, y + k * 16, 33), (52, y + k * 16, 50), 1.0, STEEL, mi)
        beam(B, (52, y, 50), (52, y + 16, 50), 1.0, STEEL, mi)
        beam(B, (52, y, 42), (52, y + 16, 42), 0.6, STEEL_DK, mi)
    for y in (-44, -4):
        B.box((44, y + 4, 38), (10, 10, 9), WOOD, mi, bevel=0.4)
        B.box((44, y + 4, 38), (10.4, 1.0, 9.4), STEEL_DK, mi)
        B.box((44, y + 4, 43.4), (10.4, 10.4, 0.6), STEEL_DK, mi)
    for y in (34, 40):
        B.cyl((44, y, 33), 3.2, 3.2, 9, 8, hx("#4E6A48") if y == 34 else hx("#6A3E2E"), mi)
    B.blob((44, 18, 35.5), (5.5, 6.5, 3.2), 1, 1.0, CANVAS, mi, rnd, amp=0.2)
    for x in (-4, 4):
        beam(B, (51.5, 54 + x, 32), (37.5, 54 + x, 71), 0.7, STEEL_LT, mi)
    for k in range(7):
        t = (k + 0.5) / 7
        B.box((51.5 - 14 * t, 54, 32 + 39 * t), (0.6, 8, 0.6), STEEL_LT, mi)
    insignia(B, (44.6, 10, 58), 5.5, mi, face="+x")
    B.finish("lib_cr_racks", ao=0.4, top=0.25)


@model
def lib_cr_hull_stern():
    """the stern (+Y): the square stern wall, the RAMP BAY (a dark door in a heavy frame, hinge knuckles at its foot, chain
    fairleads over it), rear lamps, ladders, a stern rail, spare track links on the roof"""
    B = Builder(); mi = B.mat(material("cr_stern_vc"))
    B.box((0, 101, 46), (84, 2.4, 50), RUST_DK, mi)
    B.box((0, 102.6, 42), (46, 1.0, 40), hx("#0E0C0C"), mi)
    for s in (-1, 1):
        B.box((s * 24.5, 103, 42), (3.0, 2.6, 42), STEEL_DK, mi, bevel=0.3)
        B.box((s * 30, 103.4, 66), (4, 3, 4), STEEL, mi, bevel=0.3)
        B.cyl((s * 30, 103.5, 66), 1.4, 1.4, 3, 6, STEEL_LT, mi, rot=(math.pi / 2, 0))
        for k in range(3):
            B.cyl((s * (4 + k * 7) - 2.3, 103.6, 22.5), 2.0, 2.0, 4.6, 8, STEEL, mi, rot=(0, math.pi / 2))
        B.box((s * 34, 103, 56), (4, 1.4, 3), RED, mi)
        for x in (-3, 3):
            beam(B, (s * 37 + x, 103.6, 24), (s * 37 + x, 103.6, 70), 0.6, STEEL_LT, mi)
        for k in range(8):
            B.box((s * 37, 103.6, 27 + k * 5.6), (6, 0.6, 0.6), STEEL_LT, mi)
    B.box((0, 103.2, 63.5), (50, 1.6, 2.4), STEEL, mi)
    rivets(B, (-38, 102.6, 70), (38, 102.6, 70), 12, STEEL_LT, mi)
    for k in range(5):
        B.box((0, 64 + k * 3.4, 73.6), (22, 3.0, 1.6), TREAD if k % 2 else TREAD_LT, mi)
    for x in (-36, -18, 0, 18, 36):
        beam(B, (x, 99, 72), (x, 99, 80), 0.8, STEEL_LT, mi)
    beam(B, (-36, 99, 80), (36, 99, 80), 0.8, STEEL_LT, mi)
    B.finish("lib_cr_hull_stern", ao=0.4, top=0.25)


@model
def lib_cr_stack():
    """an EXHAUST STACK, heat-stained, with rings and a cap (placed twice aft of the bridge; CrawlerLook smokes it)"""
    B = Builder(); mi = B.mat(material("cr_stack_vc"))
    B.cyl((0, 0, 72), 6.5, 6.0, 44, 10, STEEL_DK, mi)
    for z in (82, 98, 112):
        B.cyl((0, 0, z), 7.2, 7.2, 1.6, 10, RUST_LT, mi)
    B.cyl((0, 0, 116), 7.0, 8.2, 3.0, 10, hx("#1A1818"), mi)
    B.cyl((0, 0, 72), 9.0, 9.0, 3.0, 10, RUST, mi)
    for k in range(3):
        beam(B, (0, 0, 112 - k * 2), (0, 0, 112 - k * 2), 0.1, STEEL, mi)
    B.finish("lib_cr_stack", ao=0.35, top=0.25)


@model
def lib_cr_bridge():
    rnd = random.Random(SEED6 + 5)
    img = tex_rust("cr_bridge_rust", OCHRE_DK, OCHRE, seed=65)
    B = Builder(); mt = B.mat(material("cr_bridge_rust", img)); mi = B.mat(material("cr_bridge_vc"))
    # the cab: an armoured box with sloped sides, the window band, an overhanging roof
    B.box((0, 0, 14), (62, 40, 26), (1, 1, 1, 1), mt, uvmode="side", uvs=0.4)
    for s in (-1, 1):
        slab(B, [(s * 31, -20, 27), (s * 31, 20, 27), (s * 27, 20, 40), (s * 27, -20, 40)][::s], 1.4, OCHRE, mi)
    slab(B, [(-27, -20, 40), (27, -20, 40), (31, -20, 27), (-31, -20, 27)], 1.4, OCHRE, mi)
    slab(B, [(-27, 20, 40), (27, 20, 40), (27, -20, 40), (-27, -20, 40)], 1.6, RUST, mi)
    # the slit windows: front, sides (dark glass, a lit glint)
    for k in range(5):
        x = -20 + k * 10
        B.box((x, -20.9, 33), (7, 0.6, 4.2), GLASS if k % 2 else hx("#2A3A48"), mi)
    for s in (-1, 1):
        for k in range(3):
            B.box((s * 29.6, -10 + k * 10, 33), (0.6, 7, 4.2), GLASS, mi)
    B.box((0, -21.6, 30.4), (58, 1.4, 1.0), STEEL_DK, mi)                 # the visor ledge
    # two SEARCHLIGHTS on the roof's front corners, a MAST with antennae and a radar bar
    for s in (-1, 1):
        B.cyl((s * 20, -12, 40.5), 2.2, 2.2, 3, 8, STEEL_DK, mi)
        B.cyl((s * 20, -14, 46), 4.6, 4.0, 7, 10, STEEL, mi, rot=(math.pi / 2, 0))
        B.cyl((s * 20, -17.6, 46), 3.6, 3.6, 0.6, 10, LAMP, mi, rot=(math.pi / 2, 0))
    B.cyl((6, 8, 41), 2.0, 1.4, 34, 6, STEEL_DK, mi)
    B.box((6, 8, 66), (18, 2, 1.6), STEEL_LT, mi)
    for k, (dx, h) in enumerate(((-3, 22), (3, 16), (0, 28))):
        B.cyl((6 + dx, 8, 75), 0.35, 0.2, h, 4, STEEL_LT, mi)
    B.cyl((-12, 10, 41), 0.4, 0.25, 26, 4, STEEL_LT, mi)
    B.box((6, 8, 58), (4, 4, 3), RED, mi)                                  # the mast lamp
    # the railed walkway round the cab, the access hatch behind it
    for (a, b) in (((-34, -24, 9), (34, -24, 9)), ((-34, -24, 9), (-34, 24, 9)), ((34, -24, 9), (34, 24, 9))):
        beam(B, a, b, 0.7, STEEL_LT, mi)
    for x in (-34, 0, 34):
        beam(B, (x, -24, 0), (x, -24, 9), 0.6, STEEL_LT, mi)
    B.box((0, 26, 2), (14, 10, 4), STEEL_DK, mi, bevel=0.5)
    B.cyl((0, 26, 4), 4.0, 4.0, 1.2, 8, STEEL, mi)
    insignia(B, (0, -21.4, 18), 5.0, mi)
    B.finish("lib_cr_bridge", ao=0.35, top=0.3)


@model
def lib_cr_crane():
    B = Builder(); mi = B.mat(material("cr_crane_vc"))
    # the turret ring and slewing house
    B.cyl((0, 0, 0), 10, 10, 3, 12, STEEL_DK, mi)
    B.box((0, 2, 8), (14, 16, 10), OCHRE, mi, bevel=0.6)
    B.box((0, -6.2, 9), (8, 0.6, 4), GLASS, mi)
    # the lattice BOOM raised forward over the deck: two chords, zigzag lacing
    base, tip = Vector((0, -4, 12)), Vector((0, -58, 58))
    side = Vector((3.2, 0, 0))
    for s in (-1, 1):
        beam(B, tuple(base + side * s), tuple(tip + side * s * 0.5), 1.4, RUST_LT, mi)
    beam(B, tuple(base + Vector((0, 0, 3.5))), tuple(tip + Vector((0, 0, 1.5))), 1.2, RUST_LT, mi)
    for k in range(9):
        t0, t1 = k / 9, (k + 1) / 9
        p0 = base.lerp(tip, t0); p1 = base.lerp(tip, t1)
        s = 1 if k % 2 == 0 else -1
        beam(B, tuple(p0 + side * s * (1 - 0.5 * t0)), tuple(p1 - side * s * (1 - 0.5 * t1)), 0.6, RUST, mi)
        beam(B, tuple(p0 + side * s * (1 - 0.5 * t0)), tuple(p1 + Vector((0, 0, 3.5 - 2 * t1))), 0.5, RUST, mi)
    # the cable down to the hook block
    beam(B, tuple(tip), (0, -58, 24), 0.35, hx("#222222"), mi)
    B.box((0, -58, 22), (3.4, 3.4, 4), hx("#D8B030"), mi, bevel=0.3)
    beam(B, (0, -58, 20), (0, -58, 16), 0.8, STEEL_DK, mi)
    # the A-frame stay and its cables back to the house
    beam(B, (0, 8, 12), (0, 6, 26), 1.2, STEEL, mi)
    beam(B, (0, 6, 26), tuple(tip), 0.3, hx("#222222"), mi)
    beam(B, (0, 6, 26), (0, 12, 13), 0.3, hx("#222222"), mi)
    B.finish("lib_cr_crane", ao=0.35, top=0.25)


# ---------------------------------------------------------------------------------------------- the decks (inside scale)
@model
def lib_cr_deck_rail():
    B = Builder(); mi = B.mat(material("cr_rail_vc"))
    for y in (-12, -4, 4, 12):
        beam(B, (0, y, 0), (0, y, 11), 0.8, STEEL_LT, mi)
    beam(B, (0, -12, 11), (0, 12, 11), 0.9, STEEL_LT, mi)
    beam(B, (0, -12, 6), (0, 12, 6), 0.6, STEEL, mi)
    B.box((0, 0, 0.9), (0.8, 24, 1.8), RUST, mi)
    B.box((0, 0, 11.6), (0.5, 24, 0.4), hx("#D8B030"), mi)
    B.finish("lib_cr_deck_rail", ao=0.3)


@model
def lib_cr_hatch():
    B = Builder(); mi = B.mat(material("cr_hatch_vc"))
    B.box((0, 0, 2), (22, 18, 4), RUST_DK, mi, bevel=0.5)
    B.box((0, 0, 4.6), (19, 15, 1.4), OCHRE_DK, mi, bevel=0.4)
    for x in (-6, 0, 6):
        B.box((x, 0, 5.5), (1.0, 14, 0.5), RUST, mi)
    for s in (-1, 1):
        B.box((s * 10.5, 0, 4.6), (1.6, 5, 1.6), STEEL, mi)   # dogs
        B.cyl((s * 6, 8.2, 4.4), 1.0, 1.0, 4, 6, STEEL_DK, mi, rot=(0, math.pi / 2))   # hinges
    B.cyl((0, 0, 6.2), 3.2, 3.2, 0.6, 10, STEEL_LT, mi)
    B.cyl((0, 0, 6.0), 0.8, 0.8, 1.2, 6, STEEL_DK, mi)
    B.finish("lib_cr_hatch", ao=0.35)


@model
def lib_cr_vent():
    B = Builder(); mi = B.mat(material("cr_vent_vc"))
    B.box((0, 0, 1), (20, 12, 2), STEEL_DK, mi, bevel=0.3)
    for k, x in enumerate((-5.5, 5.5)):
        B.cyl((x, 0, 2), 3.0, 3.0, 9, 10, RUST if k else OCHRE_DK, mi)
        B.cyl((x, 0, 11), 5.2, 1.0, 3.0, 10, RUST_LT if k else OCHRE, mi)
        B.cyl((x, 0, 10.4), 4.0, 4.0, 0.8, 10, hx("#141210"), mi)
    for k in range(5):
        B.box((0, -6.2, 1.6), (6, 0.4, 0.5 + k * 0.0), STEEL, mi)
    B.finish("lib_cr_vent", ao=0.35)


@model
def lib_cr_cable():
    B = Builder(); mi = B.mat(material("cr_cable_vc"))
    for s in (-1, 1):
        B.box((s * 7, 0, 5), (1.4, 10, 10), STEEL, mi, bevel=0.3)
    B.cyl((0, 0, 7), 1.4, 1.4, 16, 8, STEEL_DK, mi, rot=(0, math.pi / 2))
    for k in range(5):
        B.cyl((-5 + k * 2.5, 0, 7), 6.0 - abs(k - 2) * 0.3, 6.0 - abs(k - 2) * 0.3, 2.3, 12, hx("#2A2826") if k % 2 else hx("#3A3632"), mi, rot=(0, math.pi / 2))
    beam(B, (0, -6, 4), (0, -16, 0.6), 1.1, hx("#2A2826"), mi)
    beam(B, (0, -16, 0.6), (8, -22, 0.6), 1.1, hx("#2A2826"), mi)
    B.finish("lib_cr_cable", ao=0.4)


@model
def lib_cr_deck_crane():
    B = Builder(); mi = B.mat(material("cr_dcrane_vc"))
    B.cyl((0, 0, 0), 7, 8, 16, 10, OCHRE_DK, mi)
    B.box((0, 2, 20), (14, 18, 9), OCHRE, mi, bevel=0.6)
    B.box((0, -7.2, 21), (9, 0.6, 4), GLASS, mi)
    B.box((0, -2, 26), (3, 3, 4), hx("#D8B030"), mi)
    base, tip = Vector((0, -6, 24)), Vector((0, -54, 50))
    for s in (-1, 1):
        beam(B, (s * 2.6, -6, 24), (s * 1.2, -54, 50), 1.4, hx("#D8B030"), mi)
    for k in range(7):
        t0, t1 = k / 7, (k + 1) / 7
        p0 = base.lerp(tip, t0); p1 = base.lerp(tip, t1)
        beam(B, tuple(p0 + Vector((2.6 - 1.4 * t0, 0, 0))), tuple(p1 - Vector((2.6 - 1.4 * t1, 0, 0))), 0.5, hx("#B08A20"), mi)
    beam(B, tuple(tip), (0, -54, 14), 0.3, hx("#222222"), mi)
    B.box((0, -54, 12), (3, 3, 4), hx("#B83A2E"), mi, bevel=0.3)
    beam(B, (0, 10, 24), (0, 8, 36), 1.0, STEEL, mi)
    beam(B, (0, 8, 36), tuple(tip), 0.3, hx("#222222"), mi)
    B.finish("lib_cr_deck_crane", ao=0.35)


@model
def lib_cr_windsock():
    B = Builder(); mi = B.mat(material("cr_windsock_vc"))
    B.cyl((0, 0, 0), 1.0, 0.7, 34, 6, STEEL_LT, mi)
    B.cyl((0, 0, 0), 3.0, 3.0, 1.2, 8, STEEL_DK, mi)
    beam(B, (0, 0, 33), (0, -3, 33), 0.4, STEEL, mi)
    for k in range(5):   # the sock: five cone bands, red / white, filled out and drooping a little to +x
        r0 = 3.2 - k * 0.45
        r1 = 3.2 - (k + 1) * 0.45
        B.cyl((k * 3.6, -3, 33 - k * 0.5), r0, r1, 3.6, 10, RED if k % 2 == 0 else hx("#EEEAE0"), mi, rot=(0, math.pi / 2), cap=False)
    B.finish("lib_cr_windsock", ao=0.25)


@model
def lib_cr_bridge_wall():
    img = tex_rust("cr_wall_rust", OCHRE_DK, OCHRE, seed=66)
    B = Builder(); mt = B.mat(material("cr_wall_rust", img)); mi = B.mat(material("cr_wall_vc"))
    W, H = 200.0, 60.0
    B.box((0, 0, H / 2), (W, 6, H), (1, 1, 1, 1), mt, uvmode="side", uvs=0.3)
    for x in (-80, -40, 40, 80):   # plating seams, a rivet line
        B.box((x, -3.2, H / 2), (1.0, 0.6, H), RUST_DK, mi)
    rivets(B, (-98, -3.4, H - 4), (98, -3.4, H - 4), 10, STEEL_LT, mi)
    # the door with its frame and lamp, windows over it, a ladder each side, pipes along the wall
    B.box((0, -3.4, 14), (20, 1.0, 28), hx("#2C2624"), mi)
    B.box((0, -3.8, 14), (24, 0.6, 30), STEEL_DK, mi)
    B.box((0, -3.6, 31), (6, 2, 3), LAMP, mi)
    for x in (-60, -30, 30, 60):
        B.box((x, -3.4, 44), (16, 0.8, 8), GLASS, mi)
    for s in (-1, 1):
        for x in (-3, 3):
            beam(B, (s * 92 + x, -5, 0), (s * 92 + x, -5, H), 0.7, STEEL_LT, mi)
        for k in range(6):
            B.box((s * 92, -5, 5 + k * 9), (6, 0.6, 0.6), STEEL_LT, mi)
    for z, c in ((8, RUST), (11, STEEL)):
        beam(B, (-86, -4.6, z), (-16, -4.6, z), 1.6, c, mi)
        beam(B, (16, -4.6, z), (86, -4.6, z), 1.6, c, mi)
    for x in (-50, 50):
        B.cyl((x, -6, 18), 2.6, 2.6, 0.6, 10, hx("#EEEAE0"), mi, rot=(math.pi / 2, 0))   # gauges
        B.cyl((x, -6.4, 18), 2.0, 2.0, 0.3, 10, hx("#2A2826"), mi, rot=(math.pi / 2, 0))
    insignia(B, (0, -4.2, 52), 4.5, mi)
    B.finish("lib_cr_bridge_wall", ao=0.35)


@model
def lib_cr_catwalk():
    B = Builder(); mi = B.mat(material("cr_catwalk_vc"))
    L, W = 64.0, 30.0
    # the grating deck: slats over two stringers
    for s in (-1, 1):
        B.box((s * (W / 2 - 1), 0, -1.5), (2, L, 3), STEEL_DK, mi)
    for k in range(int(L / 3)):
        B.box((0, -L / 2 + 1.5 + k * 3, 0.2), (W - 2, 1.6, 0.4), STEEL if k % 2 else STEEL_LT, mi)
    # the side trusses below the deck (a Warren truss), the handrails above
    for s in (-1, 1):
        x = s * (W / 2 - 1)
        beam(B, (x, -L / 2, -12), (x, L / 2, -12), 1.2, RUST, mi)
        for k in range(8):
            y0, y1 = -L / 2 + k * L / 8, -L / 2 + (k + 1) * L / 8
            if k % 2 == 0: beam(B, (x, y0, -1.5), (x, y1, -12), 0.8, RUST_LT, mi)
            else: beam(B, (x, y0, -12), (x, y1, -1.5), 0.8, RUST_LT, mi)
        for k in range(5):
            y = -L / 2 + k * L / 4
            beam(B, (x, y, 0), (x, y, 11), 0.7, STEEL_LT, mi)
        beam(B, (x, -L / 2, 11), (x, L / 2, 11), 0.8, hx("#D8B030"), mi)
        beam(B, (x, -L / 2, 6), (x, L / 2, 6), 0.6, STEEL, mi)
    for k in range(3):   # hangers / cross-bracing under
        y = -L / 2 + 8 + k * 24
        beam(B, (-(W / 2 - 1), y, -12), ((W / 2 - 1), y, -1.5), 0.6, RUST_DK, mi)
    B.finish("lib_cr_catwalk", ao=0.35)


@model
def lib_cr_pipe_run():
    B = Builder(); mi = B.mat(material("cr_pipe_vc"))
    L = 60.0
    for (z, r, c) in ((8, 2.2, RUST), (14, 1.6, STEEL), (19, 2.8, OCHRE_DK), (25, 1.2, hx("#4E6A48"))):
        B.cyl((-L / 2, 0, z), r, r, L, 8, c, mi, rot=(0, math.pi / 2))
        for x in (-L / 2 + 4, 0, L / 2 - 4):
            B.cyl((x - 0.6, 0, z), r + 0.8, r + 0.8, 1.2, 8, STEEL_LT, mi, rot=(0, math.pi / 2))   # flanges
    for x in (-18, 18):   # brackets to the wall
        B.box((x, 2.5, 16), (1.6, 2, 22), STEEL_DK, mi)
    # two valve wheels and three gauges
    for x in (-8, 12):
        B.cyl((x, -3.4, 19), 0.6, 0.6, 3, 6, STEEL_DK, mi, rot=(math.pi / 2, 0))
        B.cyl((x, -5.2, 19), 3.4, 3.4, 0.8, 10, RED, mi, rot=(math.pi / 2, 0))
    for x in (-22, 4, 24):
        B.cyl((x, -2.2, 14), 0.5, 0.5, 2.0, 6, STEEL_DK, mi, rot=(math.pi / 2, 0))
        B.cyl((x, -3.4, 14), 2.0, 2.0, 0.8, 10, hx("#EEEAE0"), mi, rot=(math.pi / 2, 0))
        B.box((x + 0.5, -3.9, 14.4), (0.3, 0.2, 1.6), RED, mi)
    B.finish("lib_cr_pipe_run", ao=0.35)


@model
def lib_cr_gauge_panel():
    B = Builder(); mi = B.mat(material("cr_panel_vc"))
    for s in (-1, 1):
        B.box((s * 8, 0, 8), (2, 2, 16), STEEL_DK, mi)
    B.box((0, 0, 20), (22, 3, 12), STEEL, mi, bevel=0.4)
    B.box((0, -1.6, 20), (20, 0.4, 10), hx("#2A2C30"), mi)
    for k in range(6):
        x, z = -7 + (k % 3) * 7, 23 - (k // 3) * 6
        B.cyl((x, -2.0, z), 2.0, 2.0, 0.6, 10, hx("#EEEAE0"), mi, rot=(math.pi / 2, 0))
        B.box((x + 0.4, -2.4, z + 0.5), (0.3, 0.2, 1.4), RED, mi)
    for k in range(4):
        beam(B, (-6 + k * 4, -2, 13.5), (-6 + k * 4, -4.5, 16), 0.5, STEEL_LT, mi)
        B.box((-6 + k * 4, -4.6, 16.2), (1.2, 1.2, 1.2), RED if k % 2 else hx("#D8B030"), mi)
    B.box((8, -2.2, 14), (2, 0.4, 1.4), hx("#40C060"), mi)
    B.finish("lib_cr_gauge_panel", ao=0.3)


@model
def lib_cr_piston():
    rnd = random.Random(SEED6 + 9)
    B = Builder(); mi = B.mat(material("cr_piston_vc"))
    # the crankcase, a V of cylinders with heads and rocker covers, the flywheel, exhaust manifolds
    B.box((0, 0, 8), (30, 56, 16), STEEL_DK, mi, bevel=0.8)
    for s in (-1, 1):
        for k in range(4):
            y = -18 + k * 12
            B.cyl((s * 8, y, 16), 4.6, 4.6, 14, 10, STEEL, mi, rot=(0, s * 0.5))
            B.box((s * 13.5, y, 27), (7, 10, 3), OCHRE_DK, mi, bevel=0.4)
        B.box((s * 13.5, 0, 30), (6, 50, 2.4), RUST, mi, bevel=0.3)
        beam(B, (s * 17, -24, 24), (s * 17, 24, 24), 2.4, RUST_DK, mi)      # exhaust manifold
        for k in range(4):
            beam(B, (s * 15, -18 + k * 12, 26), (s * 17, -18 + k * 12, 24), 1.6, RUST_DK, mi)
    B.cyl((0, 30, 12), 13, 13, 4, 16, STEEL_LT, mi, rot=(math.pi / 2, 0))
    B.cyl((0, 32.4, 12), 4, 4, 1.4, 8, STEEL_DK, mi, rot=(math.pi / 2, 0))
    for k in range(6):
        a = k * math.tau / 6
        B.box((math.cos(a) * 8, 32.8, 12 + math.sin(a) * 8), (1.2, 0.6, 1.2), RED, mi)
    B.box((0, -30, 10), (18, 4, 14), STEEL, mi, bevel=0.5)
    B.cyl((0, -33, 18), 3, 3, 10, 8, RUST, mi, rot=(math.pi / 2, 0))
    for k in range(5):
        B.blob((rnd.uniform(-14, 14), rnd.uniform(-26, 26), 0.4), (rnd.uniform(3, 6), rnd.uniform(3, 6), 0.3), 1, 1.0, hx("#1A1612"), mi, rnd, amp=0.2)
    B.finish("lib_cr_piston", ao=0.45, top=0.25)


@model
def lib_cr_case():
    B = Builder(); mi = B.mat(material("cr_case_vc"))
    B.box((0, 0, 3), (16, 16, 6), hx("#3A2E3A"), mi, bevel=0.6)
    B.box((0, 0, 6.6), (14, 14, 1.2), GOLD_DK, mi)
    for x in (-6.6, 6.6):
        for y in (-6.6, 6.6):
            beam(B, (x, y, 7), (x, y, 24), 0.7, GOLD, mi)
    for (a, b) in (((-6.6, -6.6, 24), (6.6, -6.6, 24)), ((6.6, -6.6, 24), (6.6, 6.6, 24)), ((6.6, 6.6, 24), (-6.6, 6.6, 24)), ((-6.6, 6.6, 24), (-6.6, -6.6, 24))):
        beam(B, a, b, 0.7, GOLD, mi)
    # glass sides (pale, see-through looking by colour) and a cushion with a trophy egg / a gem
    for (p) in ([(-6.4, -6.4, 7), (6.4, -6.4, 7), (6.4, -6.4, 23.6), (-6.4, -6.4, 23.6)],):
        B.quad(p, hx("#A8C8D8"), mi)
    B.box((0, 0, 8.4), (9, 9, 1.6), hx("#6A2440"), mi, bevel=0.4)
    B.blob((0, 0, 9.4), (2.6, 2.6, 3.4), 2, 1.0, hx("#E8D8A8"), mi, None, amp=0.0)
    B.box((0, 0, 25), (15, 15, 1.4), GOLD_DK, mi)
    B.box((0, 0, 25.9), (10, 10, 0.4), LAMP, mi)
    B.finish("lib_cr_case", ao=0.3, top=0.3)


@model
def lib_cr_vault_ring():
    B = Builder(); mi = B.mat(material("cr_vring_vc"))
    R = 34.0
    n = 24
    for k in range(n):
        a0, a1 = k * math.tau / n, (k + 1) * math.tau / n
        for (r0, r1, y, c) in ((R, R - 7, 0, STEEL), (R + 3, R, 0.8, STEEL_DK)):
            B.quad([(math.cos(a0) * r0, y - 2, math.sin(a0) * r0 + R + 2), (math.cos(a1) * r0, y - 2, math.sin(a1) * r0 + R + 2),
                    (math.cos(a1) * r1, y - 2, math.sin(a1) * r1 + R + 2), (math.cos(a0) * r1, y - 2, math.sin(a0) * r1 + R + 2)], c, mi)
        if k % 2 == 0:
            B.cyl((math.cos(a0) * (R - 3.5), -3, math.sin(a0) * (R - 3.5) + R + 2), 1.4, 1.4, 2.4, 6, STEEL_LT, mi, rot=(math.pi / 2, 0))
    B.cyl((0, -2.6, R + 2), 8, 8, 2, 12, STEEL_DK, mi, rot=(math.pi / 2, 0))
    for k in range(4):
        a = k * math.pi / 2 + 0.4
        beam(B, (0, -4.4, R + 2), (math.cos(a) * 12, -4.4, math.sin(a) * 12 + R + 2), 1.4, GOLD_DK, mi)
    insignia(B, (0, -4.6, R + 2), 4.0, mi)
    B.finish("lib_cr_vault_ring", ao=0.3)


# ---- run -----------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_r6.py", "seed": SEED6,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_r6_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
