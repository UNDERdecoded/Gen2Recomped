# COLOSSEUM+ asset library (POLISH round 2, COLOSSEUM_PLUS.md 17.18): town furniture at the disc's level of detail -
# the harbour pieces rebuilt (mooring bollard, channel buoy, admiralty anchor) and three new village pieces: a
# BOARD-ON-POSTS village signpost (blank boards, a little shingled roof), a wooden LANTERN POST for Agate's
# meadow (instead of the Under's industrial street lamp) and an iron HARBOUR LAMP for the coast towns.
# Same machinery as round 4 (make_library_models4.py: detail maps per material class at ~10 texels / u, real AO in
# the vertex colours, rounder cylinders, two-segment bevels); no disc data - every shape and texel is made here.
# Run (TEMP / config on a scratch drive, see ../run_blender.ps1):
#   blender.exe -b --factory-startup --python make_library_models5.py -- <outdir> [name,name,...]
# then tools/colosseum_plus/assets/pack_glb.py <outdir>/*.glb (smaller vertex data; see that file).
import os, sys, math, random, json
_here = os.path.dirname(os.path.abspath(__file__))
_s4 = open(os.path.join(_here, "make_library_models4.py"), encoding="utf-8").read()
__file__ = os.path.join(_here, "make_library_models4.py")  # (round 4's script reads its siblings next to itself)
exec(_s4.split("manifest = {")[0], globals())
import bmesh
from mathutils import Vector, Matrix
MODELS.clear()
SEED5 = 505

# ---- helpers: a ring (torus), a cylinder between two points, a sloped plank ------------------------------------
def ring(B, c, R, r, seg, color, mi=0, rings=6, axis="z", arc=1.0):
    """a torus of major radius R, minor r round centre c (axis z: lies flat; x / y: stands up); arc < 1 = part"""
    bm = B.bm
    vs = []
    n_ = seg if arc >= 1 else seg + 1
    for i in range(n_):
        a = i / seg * math.tau * arc
        row = []
        for j in range(rings):
            b = j / rings * math.tau
            x, y, z = (R + r * math.cos(b)) * math.cos(a), (R + r * math.cos(b)) * math.sin(a), r * math.sin(b)
            if axis == "x": x, y, z = z, y, x
            elif axis == "y": x, y, z = x, z, y
            row.append(bm.verts.new((c[0] + x, c[1] + y, c[2] + z)))
        vs.append(row)
    faces = []
    for i in range(seg if arc >= 1 else seg):
        i2 = (i + 1) % n_ if arc >= 1 else i + 1
        if i2 >= len(vs): break
        for j in range(rings):
            j2 = (j + 1) % rings
            faces.append(bm.faces.new((vs[i][j], vs[i2][j], vs[i2][j2], vs[i][j2])))
    B.tag(faces, color, mi, "side", 1.0)
    for f in faces: f.smooth = True
    return faces

def rod(B, p0, p1, r0, r1, seg, color, mi=0, cap=True):
    """a (tapered) cylinder from p0 to p1"""
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    L = d.length
    ret = bmesh.ops.create_cone(B.bm, cap_ends=cap, cap_tris=False, segments=seg, radius1=r0, radius2=r1, depth=L)
    q = d.normalized().to_track_quat("Z", "Y")
    M = Matrix.Translation(p0) @ q.to_matrix().to_4x4() @ Matrix.Translation((0, 0, L / 2))
    for v in ret["verts"]: v.co = M @ v.co
    faces = list({f for v in ret["verts"] for f in v.link_faces})
    B.tag(faces, color, mi, "cyl", 1.0)
    return faces

def polyrod(B, pts, r0, r1, seg, color, mi=0):
    n = len(pts) - 1
    for i in range(n):
        a, b = r0 + (r1 - r0) * i / n, r0 + (r1 - r0) * (i + 1) / n
        rod(B, pts[i], pts[i + 1], a, b, seg, color, mi, cap=(i == n - 1))  # (the joints overlap: no balls - the budget)

def plank(B, c, s, color, mi, rnd, rot=0.0, tilt=0.0):
    """a board with a slightly irregular length and a two-step bevel"""
    s2 = (s[0] * rnd.uniform(0.96, 1.04), s[1], s[2])
    f = B.box(c, s2, color, mi, bevel=min(0.18, s[1] * 0.25), rot=rot)
    return f

WOOD, WOOD_DK, WOOD_LT = PAL["wood"], PAL["wood_dk"], hx("#A88462")
IRON, IRON_DK = hx("#3C4046"), hx("#26282C")
STONE, STONE_DK = PAL["stone"], PAL["stone_dk"]
GLASS = hx("#FFD890")
WHITE, RED = hx("#E6DED0"), hx("#B8443A")
ROPE = hx("#B49A6A")

# ---- the harbour pieces ---------------------------------------------------------------------------------------------
@model
def lib_bollard():  # a cast-iron mooring bollard on a stone footing: flared foot, waisted barrel, mushroom cap, rope turns
    B = Builder(); mi = B.mat(material("bollard5"))
    B.box((0, 0, 0.6), (6.8, 6.8, 1.2), STONE, mi, bevel=0.4)                 # the footing block
    for k in range(4):
        a = k / 4 * math.tau + math.pi / 4
        B.cyl((math.cos(a) * 2.6, math.sin(a) * 2.6, 1.2), 0.35, 0.3, 0.5, 6, IRON_DK, mi)   # bolt heads
    B.cyl((0, 0, 1.2), 2.7, 2.2, 1.0, 12, IRON_DK, mi)                        # flared foot
    B.cyl((0, 0, 2.2), 2.2, 1.85, 2.0, 12, IRON, mi, cap=False)              # the barrel, waisted
    B.cyl((0, 0, 4.2), 1.85, 2.1, 1.0, 12, IRON, mi, cap=False)
    ring(B, (0, 0, 3.3), 2.05, 0.32, 14, ROPE, mi, rings=6)                   # rope turns
    ring(B, (0, 0, 2.7), 2.15, 0.32, 14, ROPE, mi, rings=6)
    rod(B, (2.0, 0.4, 2.7), (5.2, 1.4, 1.3), 0.3, 0.3, 6, ROPE, mi)           # the rope running off
    B.cyl((0, 0, 5.2), 2.1, 2.9, 0.7, 12, IRON, mi)                           # the mushroom cap
    B.cyl((0, 0, 5.9), 2.9, 2.2, 0.6, 12, IRON_DK, mi)
    ring(B, (0, 0, 5.55), 2.9, 0.18, 16, IRON_DK, mi, rings=4)                # cap rim
    B.finish("lib_bollard", ao=0.4, top=0.25)

@model
def lib_buoy():  # a channel buoy: a red float with a white band, a lattice tower, a lamp housing, barnacles at the waterline
    rnd = random.Random(SEED5 + 2)
    B = Builder(); mi = B.mat(material("buoy5"))
    B.cyl((0, 0, -2.0), 3.6, 4.6, 2.2, 10, RED, mi)                           # the hull below the band
    B.cyl((0, 0, 0.2), 4.6, 4.4, 1.6, 10, WHITE, mi, cap=False)               # white band
    B.cyl((0, 0, 1.8), 4.4, 3.2, 1.6, 10, RED, mi)                            # shoulder
    ring(B, (0, 0, 1.8), 4.45, 0.25, 12, IRON_DK, mi, rings=4)                # fender ring
    for i in range(6):                                                        # barnacles at the waterline
        a = rnd.uniform(0, math.tau)
        B.blob((math.cos(a) * 4.4, math.sin(a) * 4.4, -0.6 + rnd.uniform(-0.4, 0.4)), (0.45, 0.45, 0.35), 1, 1.0, hx("#D8D0C0"), mi, rnd, amp=0.2)
    for k in range(4):                                                        # the lattice tower
        a = k / 4 * math.tau + math.pi / 4
        rod(B, (math.cos(a) * 2.6, math.sin(a) * 2.6, 3.4), (math.cos(a) * 0.9, math.sin(a) * 0.9, 10.4), 0.22, 0.18, 5, IRON, mi)
    for z, rr in ((5.2, 2.1), (7.6, 1.45), (10.0, 1.0)):
        ring(B, (0, 0, z), rr, 0.14, 8, IRON, mi, rings=3)
    for k in range(4):                                                        # cross braces
        a0, a1 = k / 4 * math.tau + math.pi / 4, (k + 1) / 4 * math.tau + math.pi / 4
        rod(B, (math.cos(a0) * 2.1, math.sin(a0) * 2.1, 5.2), (math.cos(a1) * 1.45, math.sin(a1) * 1.45, 7.6), 0.12, 0.12, 4, IRON, mi)
    B.box((0, 0, 4.0), (2.6, 0.3, 2.0), RED, mi, bevel=0.1)                   # the day mark (a red plate)
    B.cyl((0, 0, 10.4), 1.2, 1.2, 0.4, 10, IRON_DK, mi)                       # lamp housing
    B.cyl((0, 0, 10.8), 0.8, 0.8, 1.3, 10, GLASS, mi)
    for k in range(4):
        a = k / 4 * math.tau
        rod(B, (math.cos(a) * 0.85, math.sin(a) * 0.85, 10.8), (math.cos(a) * 0.85, math.sin(a) * 0.85, 12.1), 0.1, 0.1, 4, IRON_DK, mi)
    B.cyl((0, 0, 12.1), 1.1, 0.3, 0.9, 10, IRON_DK, mi)
    rod(B, (0, 0, -2.0), (0.6, 0.4, -4.5), 0.2, 0.2, 5, IRON_DK, mi)           # mooring chain stub
    B.finish("lib_buoy", ao=0.3, top=0.3)

@model
def lib_anchor():  # an admiralty anchor leaning on the boards: tapered shank, stock with ball ends, curved arms, flukes, ring + rope
    B = Builder(); mi = B.mat(material("anchor5"))
    # (built standing in its own frame, then the whole thing leans back ~22 deg onto its stock)
    rod(B, (0, 0, 1.2), (0, 0, 17.5), 0.9, 0.65, 10, IRON, mi)                # shank
    rod(B, (-6.5, 0, 15.6), (6.5, 0, 15.6), 0.55, 0.55, 8, WOOD_DK, mi)       # the stock (timber, iron-banded)
    for sx in (-1, 1):
        B.blob((sx * 6.7, 0, 15.2), (0.8, 0.8, 0.8), 1, 1.0, IRON_DK, mi, None, amp=0.0, flat_bottom=False)
        ring(B, (sx * 2.0, 0, 15.6), 0.62, 0.14, 10, IRON_DK, mi, rings=4, axis="x")
    ring(B, (0, 0, 19.0), 1.6, 0.32, 16, IRON_DK, mi, rings=6, axis="y")      # the ring
    ring(B, (0, 0, 19.0), 1.75, 0.38, 12, ROPE, mi, rings=5, axis="y", arc=0.35)
    B.blob((0, 0, 0.4), (1.3, 1.0, 1.0), 1, 1.0, IRON, mi, None, amp=0.0, flat_bottom=False)   # the crown
    for sx in (-1, 1):                                                        # arms: an arc of segments
        pts = []
        for i in range(6):
            th = math.radians(70 * i / 5)
            pts.append((sx * 7.2 * math.sin(th), 0, 1.0 + 7.2 * (1 - math.cos(th))))
        polyrod(B, pts, 0.75, 0.5, 8, IRON, mi)
        tip = pts[-1]
        # the fluke: a spade plate near the tip
        B.box((tip[0] - sx * 0.9, 0, tip[2] - 1.6), (1.0, 3.2, 3.6), IRON, mi, bevel=0.25)
        B.cyl((tip[0] + sx * 0.2, 0, tip[2] + 0.2), 0.45, 0.05, 1.4, 6, IRON, mi, rot=(0, sx * 0.5))  # the bill
    bm = B.bm
    rot = Matrix.Rotation(math.radians(22), 4, "X")
    for v in bm.verts: v.co = rot @ v.co
    lo = min(v.co.z for v in bm.verts)
    for v in bm.verts: v.co.z -= lo
    B.finish("lib_anchor", ao=0.4)

# ---- village pieces -------------------------------------------------------------------------------------------------
@model
def lib_village_sign():  # a village signpost: two posts on stone feet, a board of three planks in a frame, a shingled cap
    rnd = random.Random(SEED5 + 5)
    B = Builder(); mi = B.mat(material("vsign5"))
    for sx in (-1, 1):
        x = sx * 9.0
        B.blob((x, 0, 0), (2.0, 1.8, 1.1), 1, 1.0, STONE_DK, mi, rnd, amp=0.25)          # foot stones
        B.box((x, 0, 9.5), (1.5, 1.5, 19), WOOD_DK, mi, bevel=0.25)                       # the post
        B.cyl((x, 0, 19.0), 1.05, 0.2, 1.4, 4, WOOD_DK, mi, rot=(0, 0))                   # pointed top
        rod(B, (x, -0.4, 6.0), (x - sx * 3.5, -0.4, 9.0), 0.35, 0.35, 5, WOOD, mi)        # knee brace
    B.box((0, 0, 9.0), (19.6, 0.9, 1.2), WOOD, mi, bevel=0.2)                             # frame: bottom rail
    B.box((0, 0, 16.6), (19.6, 0.9, 1.2), WOOD, mi, bevel=0.2)                            # top rail
    for k, z in enumerate((10.7, 12.8, 14.9)):                                            # three boards
        col = (WOOD_LT, hx("#9C7A56"), WOOD_LT)[k]
        plank(B, (rnd.uniform(-0.2, 0.2), -0.15, z), (16.6, 0.6, 2.0), col, mi, rnd)
    for x in (-4.0, 4.0):                                                                 # battens behind
        B.box((x, 0.55, 12.8), (1.0, 0.4, 7.0), WOOD_DK, mi)
    for x in (-7.2, 7.2):                                                                 # nail heads
        for z in (10.7, 12.8, 14.9):
            B.box((x, -0.55, z), (0.4, 0.2, 0.4), IRON_DK, mi)
    # the little roof over the board (two shingled slopes)
    for sy in (-1, 1):
        for row in range(3):
            y = sy * (0.9 + row * 1.0)
            z = 19.2 - row * 0.55
            B.box((0, y, z), (22.0, 1.25, 0.32), hx("#6E5A48") if row % 2 else hx("#7E6650"), mi, bevel=0.0, rot=0)
    B.box((0, 0, 19.6), (22.4, 0.7, 0.6), WOOD_DK, mi, bevel=0.1)                         # ridge
    B.finish("lib_village_sign", ao=0.45, top=0.25)

@model
def lib_lantern_post():  # Agate's meadow lamp: a squared timber post on a stone footing, an iron bracket, a hanging lantern
    rnd = random.Random(SEED5 + 6)
    B = Builder(); mi = B.mat(material("lantern5"))
    B.blob((0, 0, 0), (2.6, 2.4, 1.4), 1, 1.0, STONE_DK, mi, rnd, amp=0.22)               # footing stones
    B.blob((1.8, -1.2, 0), (1.2, 1.0, 0.7), 1, 1.0, STONE, mi, rnd, amp=0.3)
    B.box((0, 0, 12.0), (1.6, 1.6, 24.0), WOOD_DK, mi, bevel=0.3)                         # the post
    B.box((0, 0, 24.3), (2.2, 2.2, 0.6), WOOD, mi, bevel=0.15)                            # cap
    B.cyl((0, 0, 24.6), 0.9, 0.2, 1.0, 6, IRON_DK, mi)
    for z in (6.0, 18.0):                                                                 # iron straps
        B.box((0, 0, z), (1.8, 1.8, 0.5), IRON_DK, mi)
    # the bracket: a curled arm toward the camera side (+y is away; the lantern hangs at -y... front = -y)
    pts = [(0, -0.8, 21.5), (0, -3.0, 22.3), (0, -5.2, 22.0), (0, -6.2, 21.0)]
    polyrod(B, pts, 0.28, 0.22, 6, IRON_DK, mi)
    rod(B, (0, -0.8, 19.0), (0, -3.6, 22.2), 0.2, 0.2, 5, IRON_DK, mi)                     # the arm's stay
    ring(B, (0, -6.2, 20.4), 0.5, 0.12, 8, IRON_DK, mi, rings=4, axis="x")                # hook
    # the lantern: a cap, four glass panes in a frame, a base
    cx, cy, top = 0, -6.2, 19.8
    B.cyl((cx, cy, top - 1.2), 1.7, 0.5, 1.2, 8, IRON_DK, mi)                             # roof
    B.cyl((cx, cy, top - 4.6), 1.2, 1.2, 3.4, 8, GLASS, mi)                               # glass
    for k in range(4):
        a = k / 4 * math.tau + math.pi / 4
        rod(B, (cx + math.cos(a) * 1.3, cy + math.sin(a) * 1.3, top - 4.7), (cx + math.cos(a) * 1.3, cy + math.sin(a) * 1.3, top - 1.1), 0.14, 0.14, 4, IRON_DK, mi)
    B.cyl((cx, cy, top - 5.4), 0.9, 1.4, 0.8, 8, IRON_DK, mi)                             # base
    B.cyl((cx, cy, top - 6.0), 0.3, 0.6, 0.6, 6, IRON_DK, mi)
    B.finish("lib_lantern_post", ao=0.35, top=0.25, bounce=0.15)

@model
def lib_harbour_lamp():  # the coast towns' lamp: a cast-iron post (fluted foot, rings), a ladder bar, a glazed lantern, a rope cleat
    B = Builder(); mi = B.mat(material("hlamp5"))
    B.box((0, 0, 0.5), (4.6, 4.6, 1.0), STONE, mi, bevel=0.3)                             # plinth
    B.cyl((0, 0, 1.0), 1.9, 1.4, 1.2, 10, IRON_DK, mi)                                    # fluted foot
    for k in range(8):
        a = k / 8 * math.tau
        B.box((math.cos(a) * 1.5, math.sin(a) * 1.5, 2.6), (0.4, 0.4, 2.4), IRON, mi, rot=a)
    B.cyl((0, 0, 2.2), 1.3, 0.75, 2.6, 10, IRON, mi, cap=False)
    ring(B, (0, 0, 4.8), 0.95, 0.22, 12, IRON_DK, mi, rings=4)
    B.cyl((0, 0, 4.8), 0.7, 0.55, 17.0, 10, IRON, mi, cap=False)                          # the shaft
    ring(B, (0, 0, 21.8), 0.75, 0.2, 12, IRON_DK, mi, rings=4)
    rod(B, (-1.6, 0, 18.6), (1.6, 0, 18.6), 0.2, 0.2, 5, IRON_DK, mi)                      # ladder bar
    for sx in (-1, 1): B.blob((sx * 1.7, 0, 18.6), (0.3, 0.3, 0.3), 1, 1.0, IRON_DK, mi, None, amp=0.0, flat_bottom=False)
    B.box((0, -0.9, 9.0), (2.2, 0.5, 0.6), IRON_DK, mi, bevel=0.1)                        # a rope cleat
    # the lantern: a base cup, six-sided glazing with a frame, a domed cap with a finial
    B.cyl((0, 0, 21.8), 0.7, 1.7, 1.0, 6, IRON_DK, mi)
    B.cyl((0, 0, 22.8), 1.6, 1.9, 3.6, 6, GLASS, mi)
    for k in range(6):
        a = k / 6 * math.tau
        rod(B, (math.cos(a) * 1.75, math.sin(a) * 1.75, 22.8), (math.cos(a) * 1.95, math.sin(a) * 1.95, 26.4), 0.14, 0.14, 4, IRON_DK, mi)
    B.cyl((0, 0, 26.4), 2.4, 2.4, 0.4, 6, IRON_DK, mi)
    B.cyl((0, 0, 26.8), 2.2, 0.5, 1.8, 6, IRON, mi)
    B.blob((0, 0, 28.5), (0.4, 0.4, 0.5), 1, 1.0, IRON_DK, mi, None, amp=0.0, flat_bottom=False)
    B.finish("lib_harbour_lamp", ao=0.35, top=0.25, bounce=0.15)

manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models5.py", "seed": SEED5,
            "units": "1 BU = 1 field unit", "texture": TEX, "tile_u": TILE, "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export4(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library5_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
