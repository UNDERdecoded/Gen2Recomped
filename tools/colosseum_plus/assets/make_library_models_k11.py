# COLOSSEUM+ asset library (KYOGRE round 11, 2026-12-22; the build-right bar: "generate models for new assets needed"):
# ORIGINAL ship pieces for LQ07 (the wreck) and LQ08 (MORROW's storm-ship), built headless from code (no disc data, no
# reference image; seeded).
#   * lib_ship_ladder_k11  a ship's COMPANION LADDER: a steep wooden stair (two stringers, treads), a hand-rope on iron
#                          stanchions, and the open HATCH it climbs to (a coaming on two posts, the hatch lid thrown back),
#                          the way between a hold and the deck above (the wreck's hold / cabin). Runs along +X (climbs east);
#                          front (-Y) = the side the field camera sees at f 0 (a room turns it with f).
#   * lib_rope_ladder_k11  a ROPE LADDER hanging from a BREACH IN A KEEL: splintered keel timbers and plank ends round a
#                          dark gap overhead, the ladder (two ropes, lashed rungs, a slight sway) down to the floor, its foot
#                          weighted by a coil (the air cave under MORROW's ship).
#   * lib_keel_breach_k11  the same breach seen from INSIDE the hold: a ragged hole in the floor planks, splintered ends
#                          bent down, a dark pit, the rope ladder's top lashed to a pair of bitts beside it.
# (no bevels: bmesh bevel faces lose the vertex colour and drew white)
#   * lib_mast_foot_k11    a MAST FOOT inside a hold: the octagonal mast (iron bands, a tarred step block), a FIFE RAIL on
#                          four turned posts round it with belaying pins and coiled lines, a lantern hook (MORROW's hold:
#                          it stood as a stone ruin column).
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y (faces the field camera at f 0).
# Run (TEMP / config on a scratch drive, the kit's run_blender.ps1):
#   blender.exe -b --factory-startup --python make_library_models_k11.py -- <outdir> [name,name,...]
# then: python pack_glb.py <outdir>/<name>.glb  (each file < 64 KB)
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])   # PAL, hx, reset, material, Builder, export, model, MODELS, OUT, ONLY
MODELS.clear()
SEEDK = 1122

WOOD, WOOD_DK, WOOD_LT, WOOD_WET = hx("#7A5A3C"), hx("#4E3826"), hx("#9A7852"), hx("#5A4634")
TAR, IRON, IRON_LT, RUST = hx("#2C2620"), hx("#3C3E42"), hx("#6E7278"), hx("#7E4A2C")
ROPE, ROPE_DK = hx("#B49A6A"), hx("#8C7650")
VOID = hx("#0A0C0E")
BRASS, LAMP = hx("#B08A40"), hx("#FFD890")


def beam(B, a, b, w, color, mi, h=None):
    """a square bar from point a to point b, w thick (h: a flat bar)"""
    a, b = Vector(a), Vector(b)
    d = b - a
    L = d.length
    if L < 1e-4: return []
    faces = B.box((0, 0, 0), (w, h or w, L), color, mi)
    q = Vector((0, 0, 1)).rotation_difference(d.normalized())
    mid = (a + b) / 2
    for v in {v for f in faces for v in f.verts}:
        v.co = q @ v.co + mid
    return faces


def rope(B, a, b, r, color, mi, seg=5):
    """a round line from a to b"""
    a, b = Vector(a), Vector(b)
    d = b - a
    L = d.length
    if L < 1e-4: return
    faces = B.cyl((0, 0, 0), r, r, L, seg, color, mi, cap=False)
    q = Vector((0, 0, 1)).rotation_difference(d.normalized())
    for v in {v for f in faces for v in f.verts}:
        v.co = q @ v.co + a


def coil(B, c, r, turns, color, mi, rnd):
    """a coiled line lying flat: stacked flattened rings"""
    for k in range(turns):
        rr = r - k * 0.5
        B.cyl((c[0] + rnd.uniform(-0.3, 0.3), c[1] + rnd.uniform(-0.3, 0.3), c[2] + k * 0.55), rr, rr, 0.6, 10, color if k % 2 == 0 else ROPE_DK, mi, cap=(k == turns - 1))


def splinters(B, c, ang, n, L, color, mi, rnd, down=0.0):
    """jagged plank ends: thin wedges pointing along `ang` (radians, in XY), bent `down`"""
    for k in range(n):
        a = ang + rnd.uniform(-0.25, 0.25)
        l = L * rnd.uniform(0.5, 1.0)
        x0, y0 = c[0] + rnd.uniform(-1.2, 1.2), c[1] + rnd.uniform(-1.2, 1.2)
        beam(B, (x0, y0, c[2]), (x0 + math.cos(a) * l, y0 + math.sin(a) * l, c[2] - down * l + rnd.uniform(-0.5, 0.5)), rnd.uniform(0.5, 1.1), color, mi, h=0.5)


@model
def lib_ship_ladder_k11():
    rnd = random.Random(SEEDK + 1)
    B = Builder(); mi = B.mat(material("ship_ladder_k11_vc"))
    run, rise, W = 30.0, 34.0, 13.0          # climbs along +X from x = -run/2 (foot) to +run/2 (top)
    x0, x1 = -run / 2, run / 2
    # the stringers (heavy planks), wet and dark at the foot
    for s in (-1, 1):
        beam(B, (x0 - 1.5, s * W / 2, 0.0), (x1, s * W / 2, rise), 1.4, WOOD_DK, mi, h=3.2)
    # treads (each a little worn and different)
    n = 9
    for k in range(n):
        t = (k + 0.6) / n
        x, z = x0 + run * t, rise * t
        c = (WOOD, WOOD_LT, WOOD)[k % 3]
        B.box((x, 0, z - 0.4), (3.0, W - 1.6, 0.9 + rnd.uniform(-0.1, 0.1)), c, mi)
        B.box((x - 1.3, 0, z - 1.2), (0.5, W - 1.6, 1.0), WOOD_DK, mi)   # a riser lip
    # hand-ropes on iron stanchions, both sides
    for s in (-1, 1):
        pts = []
        for k in (0, 3, 6, 9):
            t = k / 9
            x, z = x0 + run * t, rise * t
            beam(B, (x, s * (W / 2 + 0.6), z), (x, s * (W / 2 + 0.6), z + 11), 0.6, IRON, mi)
            B.box((x, s * (W / 2 + 0.6), z + 11.2), (1.0, 1.0, 0.6), IRON_LT, mi)
            pts.append((x, s * (W / 2 + 0.6), z + 10.6))
        for a, b in zip(pts, pts[1:]):
            mid = ((a[0] + b[0]) / 2, a[1], (a[2] + b[2]) / 2 - 1.2)
            rope(B, a, mid, 0.45, ROPE, mi); rope(B, mid, b, 0.45, ROPE, mi)
    # the hatch it climbs to: a coaming frame on two posts at the top, the lid thrown back, light falling in
    hz = rise + 1.0
    cx = x1 + 6.0
    for s in (-1, 1):
        B.box((cx, s * (W / 2 + 2.5), hz), (16.0, 2.0, 3.0), WOOD_DK, mi)
        beam(B, (x1 + 0.5, s * (W / 2 + 2.5), 0.0), (x1 + 0.5, s * (W / 2 + 2.5), hz - 1.5), 2.4, WOOD_DK, mi)
    for xx in (cx - 8.0, cx + 8.0):
        B.box((xx, 0, hz), (2.0, W + 7.0, 3.0), WOOD_DK, mi)
    # the lid, hinged on the far side and thrown back past upright (planks + battens + an iron ring)
    lid = []
    for k in range(5):
        y = -W / 2 - 1.5 + k * (W + 3.0) / 5 + (W + 3.0) / 10
        lid.extend(B.box((0, y, 0), (16.0, (W + 3.0) / 5 - 0.3, 1.2), (WOOD, WOOD_LT)[k % 2], mi))
    lid.extend(B.box((-5.0, 0, 0.9), (1.4, W + 2.0, 0.8), WOOD_DK, mi))
    lid.extend(B.box((5.0, 0, 0.9), (1.4, W + 2.0, 0.8), WOOD_DK, mi))
    lid.extend(B.cyl((0, 0, 1.0), 1.6, 1.6, 0.5, 8, IRON, mi))
    ang = math.radians(108)
    for v in {v for f in lid for v in f.verts}:
        x, z = v.co.x, v.co.z
        xr = x * math.cos(ang) - z * math.sin(ang)
        zr = x * math.sin(ang) + z * math.cos(ang)
        v.co = Vector((cx + 8.0 + xr + 0.6, v.co.y, hz + 1.5 + zr))
    # the beam the ladder hangs on (a deck beam across overhead) and a lantern on its hook
    B.box((x1 + 1.0, 0, hz + 3.0), (3.0, W + 14.0, 3.2), WOOD_DK, mi)
    beam(B, (x1 - 3.0, -W / 2 - 4.0, hz + 1.4), (x1 - 3.0, -W / 2 - 4.0, hz - 4.0), 0.4, IRON, mi)
    B.cyl((x1 - 3.0, -W / 2 - 4.0, hz - 8.0), 1.6, 1.4, 4.0, 8, BRASS, mi)
    B.cyl((x1 - 3.0, -W / 2 - 4.0, hz - 7.6), 1.1, 1.1, 3.0, 8, LAMP, mi)
    # a coil of line and a bucket at the foot
    coil(B, (x0 - 5.0, -W / 2 - 3.0, 0.0), 3.2, 4, ROPE, mi, rnd)
    B.cyl((x0 - 4.0, W / 2 + 4.0, 0.0), 2.4, 2.8, 4.4, 10, WOOD, mi)
    B.cyl((x0 - 4.0, W / 2 + 4.0, 1.2), 2.9, 2.9, 0.5, 10, IRON, mi, cap=False)
    B.cyl((x0 - 4.0, W / 2 + 4.0, 3.4), 2.6, 2.6, 0.5, 10, IRON, mi, cap=False)
    B.finish("lib_ship_ladder_k11", ao=0.42)


def ladder(B, mi, rnd, top, foot, W, n, sway=0.0):
    """a rope ladder from z = top down to z = foot, centred on x = 0, y = 0: two ropes, lashed wooden rungs"""
    ropes = {-1: [], 1: []}
    for k in range(n + 1):
        t = k / n
        z = top + (foot - top) * t
        dx = sway * math.sin(t * math.pi)
        for s in (-1, 1):
            ropes[s].append((dx + s * W / 2, 0.4 * math.sin(t * 3.0), z))
    for s in (-1, 1):
        for a, b in zip(ropes[s], ropes[s][1:]):
            rope(B, a, b, 0.42, ROPE, mi, seg=4)
    for k in range(1, n):
        a, b = ropes[-1][k], ropes[1][k]
        y = a[1]
        B.box(((a[0] + b[0]) / 2, y, a[2]), (W + 1.2, 1.2, 0.9), (WOOD, WOOD_LT, WOOD_WET)[k % 3], mi)
        for p in (a, b):
            B.cyl((p[0], y, p[2] - 0.9), 0.75, 0.75, 1.8, 4, ROPE_DK, mi, cap=False)   # the lashing


@model
def lib_rope_ladder_k11():
    rnd = random.Random(SEEDK + 2)
    B = Builder(); mi = B.mat(material("rope_ladder_k11_vc"))
    top = 74.0
    # the breach overhead: keel timbers (a heavy keel beam and frames) with a dark gap between broken planks
    B.box((0, 6.0, top + 4.0), (46.0, 10.0, 5.0), WOOD_DK, mi)            # the keel beam (behind)
    for x in (-18.0, -6.0, 6.0, 18.0):
        B.box((x, -2.0, top + 1.5), (3.4, 20.0, 3.2), WOOD_DK, mi)          # frames across
    B.box((0, -2.0, top + 3.0), (14.0, 12.0, 1.0), VOID, mi)                           # the gap's dark
    for x, y in ((-12.0, -8.0), (-11.0, 4.0), (12.0, -6.0), (11.0, 5.0)):
        B.box((x, y, top + 2.2), (10.0, 5.0, 1.2), WOOD_WET, mi)                       # plank stubs
    splinters(B, (-7.0, -2.0, top + 2.0), 0.0, 4, 7.0, WOOD_LT, mi, rnd, down=0.5)
    splinters(B, (7.0, -2.0, top + 2.0), math.pi, 4, 7.0, WOOD_LT, mi, rnd, down=0.5)
    splinters(B, (0.0, -9.0, top + 2.0), math.pi / 2, 4, 5.0, WOOD_LT, mi, rnd, down=0.6)
    # barnacles and weed on the keel's outside
    for k in range(4):
        B.blob((rnd.uniform(-20, 20), rnd.uniform(1.0, 10.0), top + 1.2), (1.1, 1.1, 0.8), 1, 1.0, (hx("#8A8C80"), hx("#4E6A48"))[k % 2], mi, rnd=rnd, amp=0.3)
    # the ladder, lashed to the frames, down to the floor
    ladder(B, mi, rnd, top + 1.0, 0.8, 11.0, 12, sway=1.4)
    rope(B, (-5.5, 0.4, top + 1.0), (-6.0, -2.0, top + 1.6), 0.5, ROPE_DK, mi)
    rope(B, (5.5, 0.4, top + 1.0), (6.0, -2.0, top + 1.6), 0.5, ROPE_DK, mi)
    coil(B, (8.0, -5.0, 0.0), 3.0, 4, ROPE, mi, rnd)
    B.finish("lib_rope_ladder_k11", ao=0.4)


@model
def lib_keel_breach_k11():
    rnd = random.Random(SEEDK + 3)
    B = Builder(); mi = B.mat(material("keel_breach_k11_vc"))
    # the hole: a dark pit under the floor line, its ragged rim of plank ends bent down into it
    B.cyl((0, 0, -10.0), 11.0, 13.0, 10.0, 12, VOID, mi, cap=True)
    for k in range(14):
        a = k / 14 * 2 * math.pi
        r0 = 12.5 + rnd.uniform(-1.0, 1.0)
        x, y = math.cos(a) * r0, math.sin(a) * r0
        beam(B, (x, y, 0.15), (x * 0.62, y * 0.62, -3.0 - rnd.uniform(0, 3.0)), rnd.uniform(1.4, 2.4), (WOOD, WOOD_LT, WOOD_WET)[k % 3], mi, h=0.6)
    # loose planks round it, one prised up on its end
    for k, (x, y, rz) in enumerate(((-20.0, 6.0, 0.3), (18.0, -8.0, -0.2), (4.0, 18.0, 1.4))):
        B.box((x, y, 0.5), (16.0, 3.2, 0.9), (WOOD_LT, WOOD, WOOD_WET)[k], mi, rot=rz)
    pl = B.box((0, 0, 0), (3.2, 14.0, 0.9), WOOD, mi)
    for v in {v for f in pl for v in f.verts}:
        y, z = v.co.y, v.co.z
        v.co = Vector((v.co.x - 15.0, -14.0 + y * 0.35, 5.0 + y * 0.92 + z))
    # a pair of bitts the ladder is lashed to, and the ladder's top going down into the hole
    for x in (-4.0, 4.0):
        B.cyl((x, 16.0, 0.0), 2.0, 2.0, 9.0, 8, WOOD_DK, mi)
        B.cyl((x, 16.0, 9.0), 2.3, 2.3, 0.8, 8, IRON, mi)
    B.box((0, 16.0, 6.0), (10.0, 2.0, 1.6), WOOD_DK, mi)
    for s in (-1, 1):
        rope(B, (s * 3.5, 15.0, 6.0), (s * 5.0, 3.0, 0.6), 0.5, ROPE, mi)
        rope(B, (s * 5.0, 3.0, 0.6), (s * 5.0, 0.5, -14.0), 0.45, ROPE, mi)
    for k in range(3):
        z = -1.5 - k * 4.0
        B.box((0, 0.6, z), (11.0, 1.2, 0.9), (WOOD, WOOD_LT)[k % 2], mi)
    coil(B, (12.0, 14.0, 0.0), 3.0, 3, ROPE, mi, rnd)
    B.finish("lib_keel_breach_k11", ao=0.5)


@model
def lib_mast_foot_k11():
    rnd = random.Random(SEEDK + 4)
    B = Builder(); mi = B.mat(material("mast_foot_k11_vc"))
    H = 96.0
    # the mast: an eight-sided spar on a tarred step block, iron bands up it
    B.box((0, 0, 2.0), (16.0, 16.0, 4.0), TAR, mi)
    B.cyl((0, 0, 4.0), 5.6, 4.6, H - 4.0, 8, WOOD, mi)
    for z in (10.0, 34.0, 66.0):
        B.cyl((0, 0, z), 5.7 - z * 0.011, 5.7 - z * 0.011, 1.6, 8, IRON, mi, cap=False)
    # the wedges at the deck partners (overhead) where the mast goes up through the deck
    B.box((0, 0, H - 6.0), (18.0, 18.0, 3.0), WOOD_DK, mi)
    # the fife rail on four turned posts, belaying pins along it, lines made fast and coiled
    R = 13.0
    for sx in (-1, 1):
        for sy in (-1, 1):
            B.cyl((sx * R, sy * R, 0.0), 1.5, 1.2, 12.0, 6, WOOD_DK, mi)
            B.cyl((sx * R, sy * R, 6.0), 1.8, 1.8, 1.2, 6, WOOD_LT, mi)
    for sy in (-1, 1):
        B.box((0, sy * R, 12.6), (2 * R + 4.0, 3.0, 1.6), WOOD_LT, mi)
    for sx in (-1, 1):
        B.box((sx * R, 0, 12.6), (3.0, 2 * R + 4.0, 1.6), WOOD_LT, mi)
    pins = []
    for k in range(-2, 3):
        for sy in (-1, 1):
            pins.append((k * 4.5, sy * R))
        for sx in (-1, 1):
            pins.append((sx * R, k * 4.5))
    for i, (x, y) in enumerate(pins):
        B.cyl((x, y, 10.0), 0.55, 0.7, 7.0, 4, (WOOD, BRASS)[i % 5 == 0 and 1 or 0], mi)
    # lines from the mast down to the rail, made fast, a coil hanging from some pins
    for i, (x, y) in enumerate(pins[::4]):
        a = math.atan2(y, x)
        rope(B, (math.cos(a) * 4.6, math.sin(a) * 4.6, H - 10.0), (x, y, 14.0), 0.35, ROPE, mi, seg=4)
        if i % 2 == 0:
            for k in range(3):
                B.cyl((x, y, 9.0 - k * 1.6), 2.2 - k * 0.3, 2.2 - k * 0.3, 0.6, 7, ROPE if k % 2 == 0 else ROPE_DK, mi, cap=False, rot=(0.25, 0))
    # a lantern on an iron arm, a bucket and a coil on the floor
    beam(B, (0, -5.0, 44.0), (0, -12.0, 44.0), 0.6, IRON, mi)
    B.cyl((0, -12.0, 38.0), 1.8, 1.5, 5.0, 8, BRASS, mi)
    B.cyl((0, -12.0, 38.6), 1.2, 1.2, 3.6, 8, LAMP, mi)
    coil(B, (-19.0, -10.0, 0.0), 3.4, 3, ROPE, mi, rnd)
    B.cyl((18.0, 8.0, 0.0), 2.5, 2.9, 4.6, 8, WOOD, mi)
    B.cyl((18.0, 8.0, 1.3), 3.0, 3.0, 0.5, 8, IRON, mi, cap=False)
    B.finish("lib_mast_foot_k11", ao=0.45)


# ---- run -----------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_k11.py", "seed": SEEDK,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_k11_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
