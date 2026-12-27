# COLOSSEUM+ asset library (CPLUS-MINE-3, 2026-12-26, "-- cpmine3"): ORIGINAL models for chapter I9 THE BRIGHTVEIN - Cipher's
# light-crystal mine under the Mine Road (docs/colosseum/COLOSSEUM_PLUS.md "I9 The Brightvein"; quests/i9.lua). USER 2026-12-26:
# "make sure it's highly detailed, polished and not cluttered" -> purposeful mine pieces instead of borrowed placeholders
# (the covered legends.wagon stood in for the ore cart, lamp stands for the points levers):
#   * lib_i9_orecart        a riveted steel ore tub on a four-wheel bogie, heaped with red ore and gold crystal chunks
#   * lib_i9_orecart_empty  the same tub, empty (a dusting of ore in the bottom)
#   * lib_i9_points         a rail POINTS lever: timber sleeper bed, cast quadrant, lever + counterweight, red / white target
#   * lib_i9_timberset      a mine SHORING SET: two splayed log posts, the cap log, wedges, lagging boards over the cap
#   * lib_i9_lantern        a miner's lantern hung from a timber post on an iron bracket (warm lit glass)
#   * lib_i9_crystal_s/m/l  gold LIGHT CRYSTAL clusters on a rock foot (6 / 10 / 15 hex prisms; baked bright = their glow)
#   * lib_i9_spire          a tall gold floor spire with its brood of small prisms
#   * lib_i9_scar           a harvested spot: dull grey crystal stumps cut flat, drill holes, chips
#   * lib_i9_prism          a rotatable PRISM MOUNT (iron tripod, turntable, a framed crystal pane facing the camera)
#   * lib_i9_sunlens        the SUNSHAFT LENS: a stone collar, a brass ring holding a great lens tilted to the beam
#   * lib_i9_seal / _lit    the crystal SEAL on the deep door (an iron disc door; its socket crystal dark / blazing gold)
#   * lib_i9_rig            a Cipher HARVEST RIG: rail bogie, column, clamp arm with a drill head, hoses, hazard bands
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y (faces the camera at f 0).
# Original geometry from code; no disc data, no reference image. Seeded: a run rebuilds the same files.
#   blender.exe -b --factory-startup --python make_library_models_i9.py -- <outdir> [name,name,...]
import os, sys, json
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])   # PAL, hx, reset, material, Builder, export, model, MODELS, OUT, ONLY
import random
MODELS.clear()
SEED = 909

STEEL, STEEL_DK, STEEL_LT = hx("#5E636B"), hx("#3A3D43"), hx("#868B92")
RUST, RUST_LT = hx("#7E4A30"), hx("#A8663E")
IRON = hx("#2E2C2C")
WOOD, WOOD_DK, WOOD_LT, WOOD_END = hx("#86643F"), hx("#5A4129"), hx("#A47E52"), hx("#C29A68")
ORE, ORE_DK, ORE_LT = hx("#8C4632"), hx("#5E2E22"), hx("#B0623F")
ROCKC, ROCK_DK = hx("#7A5546"), hx("#4E3730")
GOLD, GOLD_LT, GOLD_HOT, GOLD_DK = hx("#F2C04E"), hx("#FFE08C"), hx("#FFF6CF"), hx("#C98E2A")
DULL, DULL_DK, DULL_LT = hx("#8A8780"), hx("#5F5C57"), hx("#A9A59C")
BRASS, BRASS_DK = hx("#C49A4A"), hx("#80602C")
STONE, STONE_DK = hx("#9C8A76"), hx("#6E604F")
RED, WHITE = hx("#C23A2C"), hx("#E8E2D4")
GLASS_WARM = hx("#FFD58A")
CIPHER, CIPHER_DK = hx("#5C5870"), hx("#3A3748")
HAZ = hx("#D8B040")
HOSE = hx("#2A2A2E")


def vc(B, key):
    return B.mat(material("i9_vc_" + key))


def frame_of(d):
    w = d.normalized()
    up = Vector((0, 0, 1)) if abs(w.z) < 0.9 else Vector((1, 0, 0))
    u = w.cross(up).normalized(); v = w.cross(u).normalized()
    return w, u, v


def tube(B, a, b, r, sides, col, mi=0, r2=None):
    """a straight (tapered) tube from a to b with end caps"""
    a, b = Vector(a), Vector(b)
    d = b - a
    if d.length < 1e-6: return []
    w, u, v = frame_of(d)
    r2 = r if r2 is None else r2
    ra, rb = [], []
    for k in range(sides):
        t = 2 * math.pi * k / sides
        ra.append(B.bm.verts.new(a + u * (math.cos(t) * r) + v * (math.sin(t) * r)))
        rb.append(B.bm.verts.new(b + u * (math.cos(t) * r2) + v * (math.sin(t) * r2)))
    fs = []
    for k in range(sides):
        k2 = (k + 1) % sides
        fs.append(B.bm.faces.new([ra[k], ra[k2], rb[k2], rb[k]]))
    fs.append(B.bm.faces.new(list(reversed(ra))))
    fs.append(B.bm.faces.new(rb))
    B.tag(fs, col, mi)
    return fs


def prism(B, base, d, r, length, side, tip, mi, sides=6, tipk=0.28, twist=0.0, facecols=None):
    """a crystal: a hex prism from `base` along unit-ish `d`, `length` long, closed by a pointed tip (tipk of the length)"""
    base = Vector(base); w, u, v = frame_of(Vector(d))
    body = length * (1 - tipk)
    ra, rb = [], []
    for k in range(sides):
        t = 2 * math.pi * k / sides + twist
        o = u * (math.cos(t) * r) + v * (math.sin(t) * r)
        ra.append(B.bm.verts.new(base + o * 0.92 - w * 1.0))
        rb.append(B.bm.verts.new(base + w * body + o))
    apex = B.bm.verts.new(base + w * length)
    for k in range(sides):
        k2 = (k + 1) % sides
        f = B.bm.faces.new([ra[k], ra[k2], rb[k2], rb[k]])
        B.tag([f], facecols[k % len(facecols)] if facecols else side, mi)
        f2 = B.bm.faces.new([rb[k], rb[k2], apex])
        B.tag([f2], tip, mi)
    f = B.bm.faces.new(list(reversed(ra))); B.tag([f], side, mi)


def wheel(B, c, r, w, mi, axis="y", sides=8, flange=True):
    """a flanged cast wheel at c, its axle along Y (cpmine3: 8 sides - the 64 KB budget)"""
    a = Vector(c) + Vector((0, -w / 2, 0)); b = Vector(c) + Vector((0, w / 2, 0))
    tube(B, a, b, r, sides, IRON, mi)
    if flange: tube(B, a - Vector((0, 0.3, 0)), a + Vector((0, 0.5, 0)), r * 1.18, sides, STEEL_DK, mi)    # the flange
    B.box((b.x, b.y + 0.1, b.z), (r * 0.7, 0.4, r * 0.7), STEEL_LT, mi, rot=0.785)              # the hub


def ore_heap(B, rnd, cx, cy, cz, sx, sy, mi, crystals=4):
    # (cpmine3: lumps as tumbled boxes - a sub-1 blob each cost 80 tris)
    for k in range(10):
        x = cx + rnd.uniform(-sx, sx) * 0.85; y = cy + rnd.uniform(-sy, sy) * 0.85
        r = rnd.uniform(1.4, 2.6)
        mound = 1.0 - 0.5 * ((x - cx) ** 2 / (sx * sx) + (y - cy) ** 2 / (sy * sy))
        B.box((x, y, cz - 0.4 + mound * 1.4), (r * 1.3, r, r * 0.8), [ORE, ORE_DK, ORE_LT][k % 3], mi, rot=rnd.uniform(0, 3.1))
    for k in range(crystals):
        x = cx + rnd.uniform(-sx, sx) * 0.6; y = cy + rnd.uniform(-sy, sy) * 0.6
        d = Vector((rnd.uniform(-0.6, 0.6), rnd.uniform(-0.6, 0.6), 1.0))
        prism(B, (x, y, cz + 0.6), d, rnd.uniform(0.7, 1.1), rnd.uniform(3.0, 4.6), GOLD, GOLD_LT, mi)


def cart(B, mi, rnd, full):
    L, W, H = 16.0, 10.0, 7.5          # the tub: its top 16 x 10, its floor narrower
    z0 = 4.6
    # the tapered tub: four sloping side plates + the floor (open top), a rolled rim band
    tb = [(-L / 2, -W / 2), (L / 2, -W / 2), (L / 2, W / 2), (-L / 2, W / 2)]
    k = 0.82
    bot = [B.bm.verts.new((x * k, y * k, z0)) for x, y in tb]
    top = [B.bm.verts.new((x, y, z0 + H)) for x, y in tb]
    inb = [B.bm.verts.new((x * k * 0.9, y * k * 0.9, z0 + 0.8)) for x, y in tb]
    intp = [B.bm.verts.new((x * 0.92, y * 0.92, z0 + H)) for x, y in tb]
    for i in range(4):
        j = (i + 1) % 4
        B.tag([B.bm.faces.new([bot[i], bot[j], top[j], top[i]])], RUST if i % 2 else STEEL, mi)
        B.tag([B.bm.faces.new([inb[j], inb[i], intp[i], intp[j]])], STEEL_DK, mi)
        B.tag([B.bm.faces.new([top[i], top[j], intp[j], intp[i]])], STEEL_LT, mi)
    B.tag([B.bm.faces.new(list(reversed(bot)))], IRON, mi)
    B.tag([B.bm.faces.new(inb)], ORE_DK, mi)
    # the rim band and the corner straps, rivet rows on the long sides
    for sgn in (-1, 1):   # (cpmine3: rim band + mid band + one rivet strip a side - the 64 KB budget)
        B.box((0, sgn * (W / 2 + 0.15), z0 + H - 0.3), (L + 0.4, 0.5, 0.9), STEEL_DK, mi)
        B.box((0, sgn * (W / 2 * 0.91 + 0.1), z0 + H * 0.45), (L * 0.88, 0.4, 0.7), STEEL_DK, mi)
        B.box((0, sgn * (W / 2 * 0.95 + 0.3), z0 + H - 1.2), (L * 0.84, 0.3, 0.4), STEEL_LT, mi)
        B.box((sgn * (L / 2 * 0.91 + 0.3), 0, z0 + H * 0.5), (0.5, W * 0.6, 0.7), STEEL_DK, mi)
    # a painted lot number on the front plate (faces the camera)
    B.box((-3.2, -W / 2 * 0.95 - 0.35, z0 + H * 0.52), (2.8, 0.2, 2.4), WHITE, mi)
    B.box((-3.2, -W / 2 * 0.95 - 0.45, z0 + H * 0.52), (1.6, 0.2, 1.4), RED, mi)
    # the bogie: two side frames, axle boxes, four wheels, couplers and the brake block
    for sgn in (-1, 1):
        B.box((0, sgn * 3.6, 3.4), (L * 0.86, 0.9, 1.6), IRON, mi)
        for ax in (-5.0, 5.0):
            B.box((ax, sgn * 4.3, 2.6), (1.8, 0.8, 1.8), STEEL_DK, mi)
    for ax in (-5.0, 5.0):
        tube(B, (ax, -4.6, 2.5), (ax, 4.6, 2.5), 0.45, 6, STEEL_DK, mi)
        for sgn in (-1, 1):
            wheel(B, (ax, sgn * 3.9, 2.5), 2.5, 1.2, mi, flange=False)
    for sgn in (-1, 1):
        B.box((sgn * (L / 2 + 0.8), 0, 3.6), (1.6, 1.4, 1.0), IRON, mi)
        tube(B, (sgn * (L / 2 + 1.5), 0, 3.6), (sgn * (L / 2 + 2.6), 0, 3.6), 0.4, 6, STEEL_LT, mi)
        tube(B, (sgn * (L / 2 + 2.6), -0.9, 3.6), (sgn * (L / 2 + 2.6), 0.9, 3.6), 0.35, 6, STEEL_LT, mi)
    B.box((0, -4.9, 2.8), (1.0, 0.6, 2.2), WOOD_DK, mi)            # the brake block
    tube(B, (0.0, -5.2, 3.8), (2.2, -6.0, 9.5), 0.35, 5, STEEL_DK, mi)  # the brake handle
    B.box((2.3, -6.05, 9.8), (0.8, 0.8, 1.2), RED, mi)
    if full:
        ore_heap(B, rnd, 0, 0, z0 + H - 0.2, L * 0.4, W * 0.36, mi, crystals=5)
    else:
        for n in range(5):
            B.box((rnd.uniform(-5, 5), rnd.uniform(-2.5, 2.5), z0 + 1.1), (1.8, 1.3, 0.7), [ORE, ORE_DK][n % 2], mi, rot=rnd.uniform(0, 3.1))


@model
def lib_i9_orecart():
    B = Builder(); mi = vc(B, "cart"); rnd = random.Random(SEED + 1)
    cart(B, mi, rnd, True)
    B.finish("lib_i9_orecart", ao=0.35, top=0.25, bounce=0.04)


@model
def lib_i9_orecart_empty():
    B = Builder(); mi = vc(B, "cart"); rnd = random.Random(SEED + 2)
    cart(B, mi, rnd, False)
    B.finish("lib_i9_orecart_empty", ao=0.35, top=0.25, bounce=0.04)


@model
def lib_i9_points():
    B = Builder(); mi = vc(B, "points")
    # two sleepers + the cast bed plate
    for y in (-2.6, 2.6):
        B.box((0, y, 0.7), (10.0, 2.2, 1.4), WOOD_DK if y < 0 else WOOD, mi, bevel=0.2)
    B.box((0, 0, 1.7), (6.0, 5.4, 0.7), IRON, mi, bevel=0.15)
    for x in (-2.4, 2.4):
        for y in (-2.0, 2.0):
            B.cyl((x, y, 2.05), 0.35, 0.35, 0.5, 6, STEEL_LT, mi)
    # the quadrant (a notched arc) the lever rides in
    for n in range(7):
        a = math.radians(-50 + n * (100 / 6))
        B.box((math.sin(a) * 4.2, 0.0, 2.0 + math.cos(a) * 4.2), (0.9, 1.4, 0.9), STEEL_DK, mi, rot=0)
    B.box((0, 0, 3.0), (1.8, 2.2, 2.4), IRON, mi)
    # the lever, thrown "split" to the right, its handle grip and the latch
    tube(B, (0, 0, 3.0), (5.4, 0, 12.0), 0.5, 6, STEEL, mi)
    tube(B, (5.4, 0, 12.0), (6.0, 0, 13.4), 0.7, 6, RED, mi)
    tube(B, (0.6, -0.9, 4.0), (3.0, -0.9, 7.4), 0.28, 4, STEEL_LT, mi)
    # the counterweight ball on its stub
    tube(B, (0, 0, 3.0), (-3.0, 0, 4.4), 0.4, 6, STEEL_DK, mi)
    B.blob((-3.6, 0, 3.4), (1.6, 1.6, 1.6), 2, 1.0, IRON, mi, flat_bottom=False)
    # the target post: a red disc with a white bar, readable from the camera
    tube(B, (3.6, 3.0, 1.4), (3.6, 3.0, 14.0), 0.35, 6, STEEL_DK, mi)
    B.cyl((3.6, 2.8, 15.6), 2.2, 2.2, 0.4, 14, RED, mi, rot=(math.pi / 2, 0))
    B.box((3.6, 2.55, 15.6), (3.4, 0.3, 0.8), WHITE, mi)
    B.finish("lib_i9_points", ao=0.3, top=0.25, bounce=0.05)


def log(B, a, b, r, mi, col=WOOD, endcol=WOOD_END, sides=8):
    fs = tube(B, a, b, r, sides, col, mi)
    if fs: B.tag(fs[-2:], endcol, mi)


@model
def lib_i9_timberset():
    B = Builder(); mi = vc(B, "timber"); rnd = random.Random(SEED + 3)
    H, HW = 36.0, 25.0
    # two posts splayed in at the top on sill blocks, the cap log across, hitch notches
    for sgn in (-1, 1):
        B.box((sgn * (HW + 0.5), 0, 0.8), (5.5, 5.0, 1.6), WOOD_DK, mi, bevel=0.3)
        log(B, (sgn * (HW + 0.5), 0, 1.4), (sgn * (HW - 2.0), 0, H), 1.9, mi, col=WOOD if sgn < 0 else hx("#7E5E3B"))
        # the wedge blocks between post and cap
        B.box((sgn * (HW - 2.0), 0, H + 0.6), (4.4, 4.4, 1.4), WOOD_LT, mi, bevel=0.2)
        # a lagging board nailed on the outside of the post
        B.box((sgn * (HW + 1.8), 0, H * 0.5), (0.7, 6.0, H * 0.75), WOOD_DK, mi)
    log(B, (-HW - 4.0, 0, H + 3.0), (HW + 4.0, 0, H + 3.0), 2.2, mi, col=hx("#7A5A38"))
    # lagging boards laid across the cap (the roof's split planks), uneven
    for n in range(7):
        y = -6.6 + n * 2.2
        z = H + 5.4 + rnd.uniform(-0.2, 0.3)
        B.box((rnd.uniform(-1.5, 1.5), y, z), (HW * 2 + rnd.uniform(2, 8), 2.0, 0.8), [WOOD, WOOD_DK, WOOD_LT][n % 3], mi)
    # the iron hook and a coil of fuse wire hung off the cap, the tally plate
    tube(B, (HW - 9, -1.8, H + 1.0), (HW - 9, -1.8, H - 3.5), 0.25, 4, IRON, mi)
    B.box((-HW + 3.0, -2.4, H * 0.62), (3.4, 0.3, 2.2), BRASS, mi)
    B.box((-HW + 3.0, -2.6, H * 0.62), (2.4, 0.2, 0.6), BRASS_DK, mi)
    B.finish("lib_i9_timberset", ao=0.4, top=0.2, bounce=0.03)


@model
def lib_i9_lantern():
    B = Builder(); mi = vc(B, "lantern")
    log(B, (0, 2.0, 0), (0, 2.0, 24.0), 1.3, mi, col=WOOD_DK)
    B.box((0, 2.0, 0.6), (4.0, 4.0, 1.2), STONE_DK, mi)
    # the bracket and the hung lantern (cage, lit glass, cap, ring)
    tube(B, (0, 1.0, 21.5), (0, -4.5, 21.5), 0.35, 4, IRON, mi)
    tube(B, (0, 1.0, 18.5), (0, -4.0, 21.5), 0.3, 4, IRON, mi)
    tube(B, (0, -4.5, 21.5), (0, -4.5, 19.6), 0.18, 4, IRON, mi)
    B.cyl((0, -4.5, 13.2), 1.9, 1.9, 1.0, 8, IRON, mi)
    B.cyl((0, -4.5, 14.2), 1.5, 1.5, 3.8, 8, GLASS_WARM, mi)
    B.cyl((0, -4.5, 15.2), 0.6, 0.4, 1.6, 6, GOLD_HOT, mi)
    for n in range(4):
        a = n * math.pi / 2 + math.pi / 4
        tube(B, (math.cos(a) * 1.7, -4.5 + math.sin(a) * 1.7, 14.0), (math.cos(a) * 1.7, -4.5 + math.sin(a) * 1.7, 18.2), 0.2, 4, IRON, mi)
    B.cyl((0, -4.5, 18.0), 2.0, 0.8, 1.4, 8, IRON, mi)
    tube(B, (0, -4.5, 19.4), (0, -4.5, 19.8), 0.6, 6, STEEL_DK, mi)
    B.finish("lib_i9_lantern", ao=0.25, top=0.15, bounce=0.12)


def cluster(B, mi, rnd, n, scale, foot=True):
    if foot:
        for k in range(3):
            r = scale * rnd.uniform(3.2, 4.6)
            B.blob((rnd.uniform(-1, 1) * scale * 2.0, rnd.uniform(-1, 1) * scale * 1.5, -0.6), (r, r * 0.8, r * 0.55), 1, 0.8,
                   [ROCKC, ROCK_DK, ROCKC][k], mi, rnd=rnd, amp=0.32, smooth=False)
    cols = [GOLD, GOLD_LT, GOLD_DK, GOLD, GOLD_LT, GOLD_HOT]
    for k in range(n):
        a = rnd.uniform(0, 2 * math.pi)
        lean = rnd.uniform(0.15, 0.75) if k else 0.08
        d = Vector((math.cos(a) * lean, math.sin(a) * lean, 1.0))
        off = scale * rnd.uniform(0.0, 2.6) if k else 0.0
        base = (math.cos(a) * off, math.sin(a) * off, scale * 0.6)
        r = scale * (rnd.uniform(0.9, 1.3) if k else 1.6)
        ln = scale * (rnd.uniform(4.0, 8.0) if k else 10.0) * (1.0 - 0.35 * off / (scale * 2.6 + 1e-6))
        sh = cols[k % len(cols)]
        prism(B, base, d, r, ln, sh, GOLD_HOT, mi, twist=rnd.uniform(0, 1), facecols=[sh, GOLD_LT, sh, GOLD_DK, sh, GOLD_LT])


@model
def lib_i9_crystal_s():
    B = Builder(); mi = vc(B, "crystal"); cluster(B, mi, random.Random(SEED + 11), 6, 1.0)
    B.finish("lib_i9_crystal_s", ao=0.08, top=0.12, bounce=0.34)


@model
def lib_i9_crystal_m():
    B = Builder(); mi = vc(B, "crystal"); cluster(B, mi, random.Random(SEED + 12), 10, 1.7)
    B.finish("lib_i9_crystal_m", ao=0.08, top=0.12, bounce=0.34)


@model
def lib_i9_crystal_l():
    B = Builder(); mi = vc(B, "crystal"); cluster(B, mi, random.Random(SEED + 13), 15, 2.8)
    B.finish("lib_i9_crystal_l", ao=0.08, top=0.12, bounce=0.34)


@model
def lib_i9_spire():
    B = Builder(); mi = vc(B, "crystal"); rnd = random.Random(SEED + 14)
    for k in range(3):
        r = rnd.uniform(5, 7)
        B.blob((rnd.uniform(-3, 3), rnd.uniform(-3, 3), -0.8), (r, r * 0.9, r * 0.5), 1, 0.8, [ROCKC, ROCK_DK, ROCKC][k], mi, rnd=rnd, amp=0.3, smooth=False)
    prism(B, (0, 0, 1), (0.05, 0.08, 1), 4.2, 44, GOLD, GOLD_HOT, mi, tipk=0.18, facecols=[GOLD, GOLD_LT, GOLD_DK, GOLD, GOLD_LT, GOLD_HOT])
    for k in range(7):
        a = k * (2 * math.pi / 7) + rnd.uniform(-0.3, 0.3)
        d = Vector((math.cos(a) * 0.6, math.sin(a) * 0.6, 1.0))
        prism(B, (math.cos(a) * 4.5, math.sin(a) * 4.5, 1.0), d, rnd.uniform(1.2, 2.0), rnd.uniform(8, 18), [GOLD, GOLD_LT, GOLD_DK][k % 3], GOLD_HOT, mi)
    B.finish("lib_i9_spire", ao=0.06, top=0.12, bounce=0.34)


@model
def lib_i9_scar():
    B = Builder(); mi = vc(B, "scar"); rnd = random.Random(SEED + 15)
    for k in range(3):
        r = rnd.uniform(3.6, 5.0)
        B.blob((rnd.uniform(-2, 2), rnd.uniform(-2, 2), -0.6), (r, r * 0.8, r * 0.5), 1, 0.8, [ROCKC, ROCK_DK, ROCKC][k], mi, rnd=rnd, amp=0.3, smooth=False)
    # stumps cut flat (the drill's clean cut), grey and lightless
    for k in range(7):
        a = rnd.uniform(0, 2 * math.pi); off = rnd.uniform(0, 3.4)
        h = rnd.uniform(1.2, 3.6)
        B.cyl((math.cos(a) * off, math.sin(a) * off, 1.0), rnd.uniform(0.8, 1.4), rnd.uniform(0.7, 1.2), h, 6, [DULL, DULL_DK, DULL_LT][k % 3], mi)
    # drill holes (dark bores) and chips on the ground
    for k in range(4):
        a = rnd.uniform(0, 2 * math.pi)
        B.cyl((math.cos(a) * 5.4, math.sin(a) * 5.4, 0.2), 0.7, 0.7, 0.4, 8, IRON, mi)
    for k in range(6):
        B.box((rnd.uniform(-7, 7), rnd.uniform(-6, 6), 0.3), (rnd.uniform(0.6, 1.4), rnd.uniform(0.4, 1.0), 0.5), DULL_LT, mi, rot=rnd.uniform(0, 3))
    B.finish("lib_i9_scar", ao=0.35, top=0.2, bounce=0.0)


@model
def lib_i9_prism():
    B = Builder(); mi = vc(B, "prism")
    # the tripod, its feet, the turntable ring with its turning handles
    for n in range(3):
        a = n * 2 * math.pi / 3 + math.pi / 2
        tube(B, (math.cos(a) * 5.5, math.sin(a) * 5.5, 0.2), (0, 0, 7.0), 0.4, 5, IRON, mi)
        B.box((math.cos(a) * 5.6, math.sin(a) * 5.6, 0.3), (1.4, 1.4, 0.6), STEEL_DK, mi)
    B.cyl((0, 0, 6.8), 2.8, 2.8, 1.0, 14, BRASS_DK, mi)
    B.cyl((0, 0, 7.6), 2.4, 2.4, 0.6, 14, BRASS, mi)
    for n in range(4):
        a = n * math.pi / 2
        tube(B, (math.cos(a) * 2.6, math.sin(a) * 2.6, 7.2), (math.cos(a) * 4.2, math.sin(a) * 4.2, 7.4), 0.25, 4, BRASS, mi)
        B.blob((math.cos(a) * 4.4, math.sin(a) * 4.4, 7.0), (0.5, 0.5, 0.5), 1, 1.0, RED, mi, flat_bottom=False)
    # the yoke and the crystal pane (its face along X, facing -Y: GlassPieces turns it +-45)
    for sgn in (-1, 1):
        tube(B, (sgn * 5.2, 0, 8.0), (sgn * 5.2, 0, 17.0), 0.45, 6, BRASS_DK, mi)
    tube(B, (-5.2, 0, 8.0), (5.2, 0, 8.0), 0.45, 6, BRASS_DK, mi)
    B.box((0, 0, 12.6), (9.6, 0.9, 8.2), BRASS, mi, bevel=0.2)
    B.box((0, -0.35, 12.6), (8.4, 0.6, 7.0), GOLD_LT, mi)
    B.box((0, 0.35, 12.6), (8.4, 0.6, 7.0), GOLD_DK, mi)
    B.box((-1.6, -0.7, 14.2), (2.6, 0.2, 1.6), GOLD_HOT, mi)      # the pane's highlight
    B.finish("lib_i9_prism", ao=0.2, top=0.2, bounce=0.12)


@model
def lib_i9_sunlens():
    B = Builder(); mi = vc(B, "lens"); rnd = random.Random(SEED + 16)
    # a ring of fitted stones (the collar under the shaft)
    for n in range(10):
        a = n * 2 * math.pi / 10
        B.box((math.cos(a) * 8.5, math.sin(a) * 8.5, 1.6), (5.6, 3.6, 3.2), [STONE, STONE_DK][n % 2], mi, bevel=0.5, rot=a)
    # the brass ring on two posts, the great lens (a flattened disc) tilted toward the beam's line (-Y)
    for sgn in (-1, 1):
        tube(B, (sgn * 7.0, 0, 2.0), (sgn * 7.0, 0, 15.0), 0.6, 6, BRASS_DK, mi)
    tilt = math.radians(70)
    B.cyl((0, 0, 14.0), 6.4, 6.4, 1.0, 18, BRASS, mi, rot=(tilt, 0))
    B.cyl((0, -0.2, 14.0), 5.4, 5.4, 1.4, 18, GOLD_LT, mi, rot=(tilt, 0))
    B.cyl((0, -0.6, 14.4), 2.4, 2.4, 1.5, 12, GOLD_HOT, mi, rot=(tilt, 0))
    tube(B, (-7.0, 0, 14.0), (7.0, 0, 14.0), 0.5, 6, BRASS_DK, mi)
    B.finish("lib_i9_sunlens", ao=0.2, top=0.2, bounce=0.16)


def seal(B, mi, lit):
    # the iron disc door set in a stone arch frame (front -Y), with its crystal socket in the middle
    for n in range(9):   # (cpmine3: unbevelled voussoirs, 16-sided disc - the 64 KB budget)
        a = math.pi * n / 8
        B.box((math.cos(a) * 21.0, 0, 3.0 + math.sin(a) * 21.0), (6.6, 6.0, 5.6), [STONE, STONE_DK][n % 2], mi, rot=0)
    for sgn in (-1, 1):
        B.box((sgn * 21.0, 0, 1.5), (6.6, 6.0, 3.0), STONE_DK, mi)
    B.cyl((0, -0.5, 12.0), 17.5, 17.5, 2.4, 16, IRON, mi, rot=(math.pi / 2, 0))
    B.cyl((0, -1.8, 12.0), 15.0, 15.0, 0.8, 16, STEEL_DK, mi, rot=(math.pi / 2, 0))
    for n in range(8):
        a = n * math.pi / 4
        tube(B, (math.cos(a) * 4.5, -2.4, 12.0 + math.sin(a) * 4.5), (math.cos(a) * 14.0, -2.4, 12.0 + math.sin(a) * 14.0), 0.7, 4, STEEL, mi)
        B.box((math.cos(a) * 16.4, -2.2, 12.0 + math.sin(a) * 16.4), (1.2, 0.8, 1.2), BRASS, mi)
    B.cyl((0, -2.6, 12.0), 6.4, 6.4, 1.2, 12, GOLD_LT if lit else BRASS_DK, mi, rot=(math.pi / 2, 0))   # cpmine3: a bigger socket that reads lit / dark
    c1, c2 = (GOLD, GOLD_HOT) if lit else (DULL_DK, DULL)
    for n in range(6):
        a = n * 2 * math.pi / 6
        d = Vector((math.cos(a) * 0.6, -1.0, math.sin(a) * 0.6))
        prism(B, (math.cos(a) * 2.6, -3.0, 12.0 + math.sin(a) * 2.6), d, 1.5, 6.0, c1, c2, mi)
    prism(B, (0, -3.0, 12.0), (0, -1, 0), 2.6, 8.0, c1, c2, mi)


@model
def lib_i9_seal():
    B = Builder(); mi = vc(B, "seal"); seal(B, mi, False)
    B.finish("lib_i9_seal", ao=0.3, top=0.2, bounce=0.02)


@model
def lib_i9_seal_lit():
    B = Builder(); mi = vc(B, "seal"); seal(B, mi, True)
    B.finish("lib_i9_seal_lit", ao=0.2, top=0.2, bounce=0.14)


@model
def lib_i9_rig():
    B = Builder(); mi = vc(B, "rig")
    # the bogie on rails (long axis X), four wheels, the deck, hazard bands on its ends
    B.box((0, 0, 4.4), (30.0, 12.0, 2.6), CIPHER_DK, mi)
    for sgn in (-1, 1):
        B.box((sgn * 14.6, 0, 4.4), (1.0, 12.4, 2.8), HAZ, mi)
        B.box((sgn * 14.7, 0, 4.4), (1.0, 12.6, 0.9), IRON, mi)
    for ax in (-10.0, 10.0):
        for sgn in (-1, 1):
            wheel(B, (ax, sgn * 5.2, 2.6), 2.6, 1.4, mi)
    # the turret column, the slewing ring, the operator's seat and console
    B.cyl((-6.0, 0, 5.8), 5.0, 5.0, 1.4, 10, STEEL_DK, mi)
    B.cyl((-6.0, 0, 7.2), 3.0, 2.6, 10.0, 8, CIPHER, mi)
    B.box((6.0, 2.0, 8.0), (7.0, 6.0, 6.0), CIPHER, mi)
    B.box((6.0, -1.2, 9.4), (5.0, 0.3, 2.6), hx("#9AD8E6"), mi)       # the console screen (to the camera)
    B.box((10.0, 2.0, 11.4), (2.0, 5.0, 1.0), HAZ, mi)
    # the clamp arm: a boom up and out over the -X end, the drill head, the clamp jaws
    tube(B, (-6.0, 0, 15.0), (-15.0, 0, 24.0), 1.2, 6, CIPHER, mi)
    tube(B, (-6.0, 1.8, 12.0), (-12.0, 1.8, 19.0), 0.6, 6, STEEL_LT, mi)        # the ram
    tube(B, (-15.0, 0, 24.0), (-21.0, 0, 18.0), 1.0, 6, CIPHER_DK, mi)
    B.box((-21.0, 0, 17.0), (3.6, 3.6, 3.2), STEEL_DK, mi)
    B.cyl((-21.0, 0, 11.2), 0.4, 1.6, 4.6, 10, STEEL_LT, mi)                       # the drill bit (tip down)
    for n in range(4):
        B.cyl((-21.0, 0, 12.0 + n * 1.1), 1.9 - n * 0.25, 1.9 - n * 0.25, 0.35, 10, STEEL, mi)
    for sgn in (-1, 1):
        tube(B, (-21.0, sgn * 1.8, 16.0), (-21.0 + sgn * 0.0, sgn * 3.6, 12.0), 0.5, 4, HAZ, mi)
    # hoses from the column to the head, a violet sample tank
    tube(B, (-4.0, 2.6, 14.0), (-12.0, 3.0, 22.6), 0.45, 5, HOSE, mi)
    tube(B, (-12.0, 3.0, 22.6), (-20.0, 2.4, 18.6), 0.45, 5, HOSE, mi)
    B.cyl((2.0, -4.0, 5.6), 2.0, 2.0, 6.0, 10, hx("#7A4CA8"), mi)
    B.cyl((2.0, -4.0, 11.6), 2.2, 1.0, 1.0, 10, STEEL_DK, mi)
    B.finish("lib_i9_rig", ao=0.35, top=0.25, bounce=0.04)


# ---- run -----------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_i9.py", "seed": SEED,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_i9_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
