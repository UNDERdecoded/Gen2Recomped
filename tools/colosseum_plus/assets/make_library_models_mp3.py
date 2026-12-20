# COLOSSEUM+ asset library (MODELS+ round 3): the library's last UNTEXTURED low-detail pieces REBUILT (COLOSSEUM_PLUS.md
# 30.2's NEXT row: "lamp_post (156), orre_pine (184), palm_short (348), palm_short_v2, scrap_pile"). No disc data, no game
# art: every shape and every texture is generated here, seeded.
#   * lib_lamp_post_mp3     the street / harbour lamp post (6 placements): a stepped cast plinth with a bolted foot ring, a
#                           fluted post with collars, a scroll bracket, a four-pane lantern with a hipped cap and finial
#   * lib_orre_pine_mp3     the conifer (18): a tapering bark-textured trunk with root flares, seven drooping needle tiers
#                           (notched, two-tone, a needle texture), a leader at the top
#   * lib_palm_short_mp3    the short oasis palm (13; library v1): a ringed, leaning, bark-textured trunk with leaf-scar
#                           rings, a husk boss, ten fronds with a midrib and cut leaflets, a few dates
#   * lib_palm_short_v2_mp3 the lighter palm (9; library v2): the same build in v2's sun-lit colours
#   * lib_scrap_pile_mp3    the scrap heap (20): a rusty mound, bent corrugated sheets, a pipe with flanges, a gear, a tyre,
#                           a crushed drum, a girder stub
# Same footprint, origin and front (-Y = the field camera at f 0) as the originals, so a swap is one line in the library
# file (file = "models/<id>_mp3.glb"). Units: 1 BU = 1 field unit (Wes ~17.5 u).
# Run (TEMP / config on a scratch drive, see ../run_blender.ps1):
#   blender.exe -b --factory-startup --python make_library_models_mp3.py -- <outdir> [name,name,...]
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models_mp1.py"), encoding="utf-8").read()
exec(_src.split(chr(10) + "# ---- the models ---")[0])   # the base library's helpers + round 1's (bx, rod, bolt, torus, tex_planks, tex_panel)
MODELS.clear()
SEEDMP3 = 3301


def tex_bark(name, base, dark, seed=11, w=64, h=64):
    """bark: vertical furrows (stretched noise), darker cracks"""
    rnd = random.Random(seed)
    img = bpy.data.images.new(name, w, h, alpha=False)
    px = [0.0] * (w * h * 4)
    for y in range(h):
        for x in range(w):
            n = noise.noise(Vector((x * 0.32, y * 0.05, seed))) * 0.7 + noise.noise(Vector((x * 0.9, y * 0.2, seed + 5))) * 0.25
            t = max(0.0, min(1.0, 0.55 + n))
            c = [dark[k] * (1 - t) + base[k] * t for k in range(3)]
            if n < -0.32: c = [v * 0.6 for v in c]
            j = 0.95 + 0.1 * rnd.random()
            i = (y * w + x) * 4
            px[i], px[i + 1], px[i + 2], px[i + 3] = c[0] * j, c[1] * j, c[2] * j, 1.0
    img.pixels = px
    img.pack()
    return img


def tex_needles(name, base, dark, light, seed=13, w=64, h=64):
    """needle mass: fine diagonal strokes over a mottle"""
    rnd = random.Random(seed)
    img = bpy.data.images.new(name, w, h, alpha=False)
    px = [0.0] * (w * h * 4)
    for y in range(h):
        for x in range(w):
            n = noise.noise(Vector((x * 0.15, y * 0.15, seed))) * 0.5
            s = 0.5 + 0.5 * math.sin((x + y * 0.6) * 1.9 + noise.noise(Vector((x * 0.4, y * 0.4, seed + 1))) * 3)
            t = max(0.0, min(1.0, 0.45 + n + 0.25 * (s - 0.5)))
            c = [dark[k] * (1 - t) + base[k] * t for k in range(3)]
            if s > 0.93: c = [light[k] for k in range(3)]
            j = 0.95 + 0.1 * rnd.random()
            i = (y * w + x) * 4
            px[i], px[i + 1], px[i + 2], px[i + 3] = c[0] * j, c[1] * j, c[2] * j, 1.0
    img.pixels = px
    img.pack()
    return img


def frond(B, root, a, L, droop, width, col, col2, mi, rnd, nl=7):
    """a palm frond: a curved midrib (a thin rod chain) and cut leaflets either side (narrow quads, alternating shade)"""
    pts = []
    for s in range(nl + 1):
        t = s / nl
        pts.append(Vector((root[0] + math.cos(a) * L * t, root[1] + math.sin(a) * L * t,
                           root[2] + 2.6 * math.sin(t * math.pi * 0.6) - droop * t * t)))
    for i in range(nl): rod(B, pts[i], pts[i + 1], 0.22 * (1 - i / nl) + 0.06, 3, hx("#6E5A34"), mi)
    side = Vector((-math.sin(a), math.cos(a), 0))
    for i in range(1, nl):
        t0, t1 = i / nl, (i + 1) / nl
        w0 = width * math.sin(max(0.2, t0) * math.pi) + 0.5
        w1 = width * math.sin(max(0.2, t1) * math.pi) * 0.8 + 0.3
        p, q = pts[i], pts[i + 1]
        for sg in (-1, 1):
            tp = p + side * (sg * w0) + Vector((0, 0, -0.5 * w0)) + (q - p) * 0.5
            tq = q + side * (sg * w1) + Vector((0, 0, -0.5 * w1)) + (q - p) * 0.3
            B.quad([tuple(p), tuple(q), tuple(tq), tuple(tp)], col if (i + (sg > 0)) % 2 else col2, mi)


# ---- the models --------------------------------------------------------------------------------------------------------------
@model
def lib_lamp_post_mp3():
    rnd = random.Random(SEEDMP3 + 1)
    B = Builder()
    paint = B.mat(material("lamp_mp3_paint", tex_panel("lamp_paint", hx("#3C4450"), hx("#7A8696"), seed=51)))
    mi = B.mat(material("lamp_mp3_vc"))
    IRON, IRON_LT, BRASS, GLASS, GLOW = hx("#2E3238"), hx("#5A626C"), hx("#B08A48"), hx("#FFE2A0"), hx("#FFF4CC")
    # the plinth: a stepped cast base with a bolted foot ring (old footprint 4 x 4)
    bx(B, (0, 0, 0.35), (4.6, 4.6, 0.7), IRON, mi, bevel=0.2)
    bx(B, (0, 0, 1.3), (3.8, 3.8, 1.2), hx("#FFFFFF"), paint, bevel=0.25, uvs=0.5)
    B.cyl((0, 0, 1.9), 1.5, 1.1, 1.4, 12, IRON_LT, mi)
    for k in range(4):
        a = k / 4 * math.tau + math.pi / 4
        bolt(B, (math.cos(a) * 1.85, math.sin(a) * 1.85, 0.7), (0, 0, 1), 0.28, IRON_LT, mi)
    # the fluted post (8 flutes as thin rods round a core), collars
    B.cyl((0, 0, 3.3), 0.75, 0.6, 18.6, 10, hx("#FFFFFF"), paint, uvs=0.5)
    for k in range(8):
        a = k / 8 * math.tau
        rod(B, (math.cos(a) * 0.74, math.sin(a) * 0.74, 3.5), (math.cos(a) * 0.6, math.sin(a) * 0.6, 20.6), 0.13, 4, IRON, mi)
    for z in (3.4, 11.5, 20.8):
        B.cyl((0, 0, z - 0.35), 1.0, 1.0, 0.7, 12, IRON_LT, mi)
    # a scroll bracket under the lantern (two curls)
    for sg in (-1, 1):
        prev = None
        for i in range(7):
            t = i / 6
            p = Vector((sg * (0.6 + 1.6 * math.sin(t * math.pi * 0.9)), 0, 19.6 + 2.6 * t))
            if prev: rod(B, prev, p, 0.16, 4, IRON, mi)
            prev = p
    # the lantern: a base tray, four glass panes in a frame, a hipped cap, a finial (same height as the original: 28.6)
    B.cyl((0, 0, 21.8), 1.4, 2.0, 0.8, 8, IRON, mi)
    bx(B, (0, 0, 22.75), (3.6, 3.6, 0.5), IRON_LT, mi, bevel=0.12)
    B.cyl((0, 0, 23.0), 1.75, 1.95, 3.4, 8, GLASS, mi)                     # an octagonal lantern, warm glass
    B.cyl((0, 0, 23.4), 0.6, 0.45, 2.4, 8, GLOW, mi)
    for k in range(8):                                                     # the glazing bars at the corners
        a = (k + 0.5) / 8 * math.tau
        rod(B, (math.cos(a) * 1.8, math.sin(a) * 1.8, 23.0), (math.cos(a) * 2.0, math.sin(a) * 2.0, 26.4), 0.14, 4, IRON, mi)
    B.cyl((0, 0, 22.85), 2.1, 2.1, 0.3, 8, IRON, mi)
    B.cyl((0, 0, 26.3), 2.25, 2.25, 0.3, 8, IRON, mi)
    B.cyl((0, 0, 26.6), 2.6, 0.5, 1.6, 8, IRON, mi)
    B.cyl((0, 0, 28.1), 0.45, 0.1, 0.6, 6, BRASS, mi)
    B.blob((0, 0, 27.95), (0.42, 0.42, 0.42), 1, 1.0, BRASS, mi, rnd, amp=0.0, flat_bottom=False)
    B.finish("lib_lamp_post_mp3", ao=0.25, top=0.2, bounce=0.2)


@model
def lib_orre_pine_mp3():
    rnd = random.Random(SEEDMP3 + 2)
    B = Builder()
    bark = B.mat(material("pine_mp3_bark", tex_bark("pine_bark", hx("#7A5C40"), hx("#3E2C1E"), seed=61)))
    ndl = B.mat(material("pine_mp3_needles", tex_needles("pine_needles", hx("#4A7044"), hx("#22381F"), hx("#7CA060"), seed=63)))
    mi = B.mat(material("pine_mp3_vc"))
    # the trunk (old: r 2.2 -> 1.2 over 22) and root flares
    B.cyl((0, 0, 0), 2.3, 0.7, 58, 9, hx("#FFFFFF"), bark, uvs=0.4)
    for k in range(5):
        a = k / 5 * math.tau + rnd.uniform(-0.2, 0.2)
        rod(B, (math.cos(a) * 1.4, math.sin(a) * 1.4, 1.6), (math.cos(a) * 3.6, math.sin(a) * 3.6, 0.1), 0.7, 5, hx("#5A4230"), mi, caps=True)
    # seven drooping tiers: each a notched skirt (a cone whose rim dips between the notches), alternating shade
    tiers = 7
    for k in range(tiers):
        z = 11 + k * 6.6
        r = 15.0 - k * 1.8
        h = 11.0 - k * 0.6
        seg = 12
        rim = []
        for s in range(seg * 2):
            a = s / (seg * 2) * math.tau + k * 0.37
            rr = r * (1.0 if s % 2 == 0 else 0.84) * rnd.uniform(0.94, 1.06)
            dz = (-1.6 if s % 2 == 0 else 0.4) + rnd.uniform(-0.4, 0.4)
            rim.append(B.bm.verts.new((math.cos(a) * rr, math.sin(a) * rr, z + dz)))
        tip = B.bm.verts.new((rnd.uniform(-0.3, 0.3), rnd.uniform(-0.3, 0.3), z + h))
        under = B.bm.verts.new((0, 0, z + 1.6))
        faces = []
        for s in range(seg * 2):
            a_, b_ = rim[s], rim[(s + 1) % (seg * 2)]
            faces.append(B.bm.faces.new([a_, b_, tip]))
            faces.append(B.bm.faces.new([b_, a_, under]))
        col = hx("#FFFFFF") if k % 2 else hx("#D8E0D0")
        B.tag(faces, col, ndl, "side", 0.5)
        for f in faces: f.smooth = True
    # the leader
    B.cyl((0, 0, 11 + tiers * 6.6 - 1), 1.2, 0.05, 6, 6, hx("#4A7044"), mi)
    B.finish("lib_orre_pine_mp3", ao=0.5, top=0.3)


def palm(name, rnd, trunkA, trunkB, leafA, leafB, ao, top, bounce):
    B = Builder()
    bark = B.mat(material(name + "_bark", tex_bark(name + "_barktex", trunkA, trunkB, seed=71)))
    mi = B.mat(material(name + "_vc"))
    H, segs = 26, 7
    for s in range(segs):
        z = s * H / segs
        lean = (s / segs) ** 1.5 * 4.0
        r0, r1 = 1.75 - s * 0.08, 1.5 - s * 0.08
        B.cyl((lean, 0, z), r0, r1, H / segs + 0.15, 7, hx("#FFFFFF") if s % 2 else hx("#E4DCD0"), bark, uvs=0.4)
        # a leaf-scar ring (a slightly proud lip at each segment top)
        if s % 2 == 1: B.cyl((lean + 0.15, 0, z + H / segs - 0.4), r1 + 0.28, r1 + 0.05, 0.5, 7, trunkB, mi, cap=False)
    tx, tz = 4.0, H
    B.blob((tx, 0, tz - 1.8), (2.1, 2.1, 1.7), 1, 1.0, hx("#7A6A40"), mi, rnd, amp=0.15, flat_bottom=False)
    for k in range(10):
        a = k / 10 * math.tau + rnd.uniform(-0.12, 0.12)
        up = k % 3 == 0
        frond(B, (tx, 0, tz + (0.6 if up else 0)), a, rnd.uniform(10.5, 14.5), 4.2 if up else 6.5, 2.1, leafA, leafB, mi, rnd, nl=5)
    for k in range(3):  # dates under the crown
        a = rnd.uniform(0, math.tau)
        B.blob((tx + math.cos(a) * 1.6, math.sin(a) * 1.6, tz - 2.6), (0.55, 0.55, 0.6), 1, 1.0, hx("#B0702C"), mi, rnd, amp=0.1, flat_bottom=False)
    B.finish(name, ao=ao, top=top, bounce=bounce)


@model
def lib_palm_short_mp3():
    palm("lib_palm_short_mp3", random.Random(SEEDMP3 + 3), hx("#8A6A4C"), hx("#4E3A28"), hx("#5E8F4B"), hx("#3F6A35"), 0.4, 0.3, 0.05)


@model
def lib_palm_short_v2_mp3():
    palm("lib_palm_short_v2_mp3", random.Random(SEEDMP3 + 4), hx("#B8946A"), hx("#7C5E40"), hx("#86B05E"), hx("#6E9A4C"), 0.25, 0.35, 0.12)


@model
def lib_scrap_pile_mp3():
    rnd = random.Random(SEEDMP3 + 5)
    B = Builder()
    rust = B.mat(material("scrap_mp3_rust", tex_rust("scrap_mp3_rusttex", PAL["rust"], PAL["rust_lt"], seed=81)))
    mi = B.mat(material("scrap_mp3_vc"))
    # the mound (old footprint ~ 18 x 14)
    B.blob((0, 0, 0), (9, 7, 4.2), 2, 1.0, (0.72, 0.64, 0.56, 1), rust, rnd, amp=0.3, uvs=0.6)
    # bent corrugated sheets: strips of ridges leaning into the heap
    for i in range(4):
        a = rnd.uniform(0, math.tau); r = rnd.uniform(2, 5.5)
        cx, cy = math.cos(a) * r, math.sin(a) * r
        rot = rnd.uniform(0, math.pi)
        tilt = rnd.uniform(0.3, 0.8)
        for k in range(5):
            off = (k - 2) * 1.1
            ox, oy = math.cos(rot) * off, math.sin(rot) * off
            p0 = Vector((cx + ox - math.sin(rot) * 2.5, cy + oy + math.cos(rot) * 2.5, 2.4))
            p1 = Vector((cx + ox + math.sin(rot) * 2.5, cy + oy - math.cos(rot) * 2.5, 2.4 + 5.0 * tilt))
            rod(B, p0, p1, 0.42, 4, hx("#9C9488") if k % 2 else hx("#7A6A5C"), mi)
    # a pipe with flanges
    p0, p1 = Vector((-7, 3.5, 1.6)), Vector((1, 5, 6.2))
    rod(B, p0, p1, 1.0, 8, PAL["metal"], mi, caps=True)
    for t in (0.05, 0.95):
        c = p0 + (p1 - p0) * t
        torus(B, tuple(c), 1.25, 0.3, 10, 4, hx("#4A525C"), mi, axis=tuple((p1 - p0).normalized()))
    # a gear (a toothed disc)
    gc = Vector((-5.5, -3.2, 3.4)); ax = Vector((0.2, -0.9, 0.4)).normalized()
    torus(B, tuple(gc), 2.2, 0.55, 14, 5, PAL["metal"], mi, axis=tuple(ax))
    u = ax.orthogonal().normalized(); w = ax.cross(u)
    for k in range(10):
        t = k / 10 * math.tau
        d = u * math.cos(t) + w * math.sin(t)
        rod(B, gc + d * 2.5, gc + d * 3.3, 0.4, 4, hx("#6A727C"), mi, caps=True)
    rod(B, gc - ax * 0.4, gc + ax * 0.4, 0.8, 8, hx("#3E444C"), mi, caps=True)
    # a tyre (a fat torus) half-sunk on the camera side
    torus(B, (5, -3.2, 2.0), 2.6, 1.1, 14, 7, PAL["black"], mi, axis=(0.15, -0.95, 0.3))
    # a crushed drum
    B.cyl((6.5, 3.0, 0.4), 2.2, 1.8, 3.6, 10, hx("#4E7A8C"), mi, rot=(0.6, 0.9), jitter=0.4, rnd=rnd)
    # a girder stub (an I-section)
    g0 = Vector((-1.5, -1, 4.6)); rot = 0.7
    for dz in (-0.9, 0.9):
        bx(B, (g0.x, g0.y, g0.z + dz), (8, 1.8, 0.3), hx("#6E5C50"), mi, bevel=0.05, rot=rot)
    bx(B, (g0.x, g0.y, g0.z), (8, 0.3, 1.8), hx("#5E4E44"), mi, bevel=0.05, rot=rot)
    B.finish("lib_scrap_pile_mp3", ao=0.5)



# ---- KYOGRE r4's WHITE-TOWN kit (Hollowmere: "many white-stone houses, towers, domed roofs, balconies, chimneys, flower boxes";
# original buildings in the Colosseum style - the user's reference image is a layout guide only, nothing taken from it) ----------
WT = {"white": hx("#F4F0E6"), "shade": hx("#D8D2C4"), "stone": hx("#C8BEAA"), "blue": hx("#3C6E9E"), "blue_dk": hx("#2A4E74"),
      "dome": hx("#4A82B8"), "wood": hx("#7A5A3A"), "iron": hx("#3A3634"), "terra": hx("#B8674A"), "glass": hx("#2E3A48"),
      "leaf": hx("#4E7A3E"), "red": hx("#C83C3C"), "pink": hx("#E07AA0"), "yellow": hx("#E8C040")}


def window(B, x, y, z, w, h, mi, shutters=True):
    """a window on the -Y face at (x, y) centre (y = the wall plane), sill, lintel, dark glass, blue shutters"""
    bx(B, (x, y - 0.25, z), (w, 0.6, h), WT["glass"], mi, bevel=0)
    bx(B, (x, y - 0.9, z - h / 2 - 0.5), (w + 1.6, 1.4, 0.8), WT["stone"], mi, bevel=0)   # sill
    bx(B, (x, y - 0.5, z + h / 2 + 0.5), (w + 1.2, 0.8, 0.9), WT["shade"], mi, bevel=0)   # lintel
    bx(B, (x, y - 0.55, z), (0.3, 0.5, h), WT["white"], mi, bevel=0)                     # mullion
    if shutters:
        for sg in (-1, 1):
            bx(B, (x + sg * (w / 2 + 1.3), y - 0.6, z), (2.4, 0.5, h + 0.4), WT["blue"], mi, bevel=0)


def door(B, x, y, w, h, mi):
    bx(B, (x, y - 0.3, h / 2), (w, 0.8, h), WT["blue"], mi, bevel=0)
    for k in range(3):
        bx(B, (x, y - 0.75, 2 + k * (h - 4) / 2.0), (w - 1.2, 0.2, 0.3), WT["blue_dk"], mi)
    bx(B, (x, y - 0.8, h + 1.0), (w + 2.4, 1.2, 2.0), WT["stone"], mi, bevel=0)            # lintel
    bx(B, (x + w / 2 - 1.2, y - 1.0, h * 0.48), (0.6, 0.6, 0.6), WT["yellow"], mi)          # knob
    for k in range(2):
        bx(B, (x, y - 1.2 - k * 1.4, 0.35 + k * 0.0), (w + 2 - k * 0.6, 1.4, 0.7 - k * 0.0), WT["stone"], mi, bevel=0)  # step


@model
def lib_wt_house_mp3():
    """a two-storey whitewashed house (48 x 36, 52 tall): plinth, quoins, a cornice and a parapet round the flat roof,
    a door, windows with blue shutters, a roof-top hatch and water tank"""
    rnd = random.Random(SEEDMP3 + 11)
    B = Builder()
    mi = B.mat(material("wt_house_vc"))
    pl = mi
    W, D, H = 48, 36, 48
    bx(B, (0, 0, 1.2), (W + 2, D + 2, 2.4), WT["stone"], mi, bevel=0.4)                          # plinth
    bx(B, (0, 0, H / 2), (W, D, H), WT["white"], pl, bevel=0.6, uvs=0.6)
    bx(B, (0, 0, H / 2 + 0.2), (W - 6, D + 0.4, 0.9), WT["shade"], mi, bevel=0)                 # the storey band
    for sx in (-1, 1):                                                                           # quoins
        for k in range(5):
            ww = 3.4 if k % 2 == 0 else 2.4
            bx(B, (sx * (W / 2 - ww / 2 + 0.3), -D / 2 - 0.3, 5.2 + k * 9.2), (ww, 0.8, 8.4), WT["stone"], mi, bevel=0)
    bx(B, (0, 0, H + 0.6), (W + 1.6, D + 1.6, 1.2), WT["shade"], mi, bevel=0.3)                    # cornice
    for (cx, cy, sx, sy) in ((0, -D / 2, W, 1.6), (0, D / 2, W, 1.6), (-W / 2, 0, 1.6, D), (W / 2, 0, 1.6, D)):
        bx(B, (cx, cy, H + 3.4), (sx, sy, 4.4), WT["white"], pl, bevel=0.35, uvs=0.6)           # parapet
    door(B, -8, -D / 2, 10, 20, mi)
    window(B, 12, -D / 2, 12, 8, 10, mi)
    for x in (-13, 1.5, 15):
        window(B, x, -D / 2, 36, 7, 9, mi)
    # side windows (on +-X faces): small, no shutters
    for sx in (-1, 1):
        for y in (-6, 8):
            bx(B, (sx * (W / 2 + 0.2), y, 36), (0.6, 6, 8), WT["glass"], mi)
            bx(B, (sx * (W / 2 + 0.6), y, 31.4), (1.2, 7.4, 0.8), WT["stone"], mi)
    # roof furniture: a hatch box, a water tank on legs
    bx(B, (10, 6, H + 2.4), (8, 8, 4), WT["white"], pl, bevel=0.3)
    bx(B, (-12, 6, H + 3.6), (6, 6, 4.8), WT["iron"], mi, bevel=0)
    B.cyl((-12, 6, H + 6), 4.4, 4.4, 5, 10, WT["terra"], mi)
    B.finish("lib_wt_house_mp3", ao=0.3, top=0.18, bounce=0.18)


@model
def lib_wt_tower_mp3():
    """a round white tower (r 11, 58 tall to the dome's top): a stone foot, two string courses, arched slit windows, a
    door, a blue dome on a drum with a lantern finial"""
    B = Builder()
    mi = B.mat(material("wt_tower_vc"))
    pl = mi
    R, H = 11, 44
    B.cyl((0, 0, 0), R + 1.2, R + 1.0, 3, 12, WT["stone"], mi)
    B.cyl((0, 0, 3), R, R - 0.6, H - 3, 12, WT["white"], pl, uvs=0.6)
    for z in (18, 34):
        B.cyl((0, 0, z), R + 0.4, R + 0.2, 1.0, 12, WT["shade"], mi)
    B.cyl((0, 0, H), R + 1.4, R + 1.4, 1.4, 12, WT["shade"], mi)                                  # cornice
    for k in range(3):                                                                            # slit windows round the shaft
        a = -math.pi / 2 + (k - 1) * 0.9
        x, y = math.cos(a) * (R - 0.2), math.sin(a) * (R - 0.2)
        bx(B, (x, y, 27), (2.4, 1.2, 7), WT["glass"], mi, rot=a + math.pi / 2)
        bx(B, (math.cos(a) * (R + 0.3), math.sin(a) * (R + 0.3), 23), (3.6, 1.0, 0.7), WT["stone"], mi, rot=a + math.pi / 2)
    door(B, 0, -R + 0.6, 8, 16, mi)
    B.cyl((0, 0, H + 1.4), R - 1.5, R - 1.5, 3, 12, WT["white"], pl)                            # drum
    for i in range(5):                                                                            # the dome (stacked rings)
        a0, a1 = i / 5 * math.pi / 2, (i + 1) / 5 * math.pi / 2
        B.cyl((0, 0, H + 4.4 + math.sin(a0) * 9), (R - 1.5) * math.cos(a0) + 0.05, (R - 1.5) * math.cos(a1) + 0.05,
              (math.sin(a1) - math.sin(a0)) * 9, 12, WT["dome"], mi, cap=(i == 4))
    B.cyl((0, 0, H + 13.2), 1.2, 0.9, 2.4, 8, WT["white"], mi)
    B.blob((0, 0, H + 15.4), (0.9, 0.9, 0.9), 1, 1.0, WT["yellow"], mi, None, amp=0.0, flat_bottom=False)
    B.finish("lib_wt_tower_mp3", ao=0.3, top=0.2, bounce=0.18)


@model
def lib_wt_dome_mp3():
    """a domed roof cap to set on a house roof: a square plinth, an octagonal drum with arched lights, a blue dome, a cross-bar finial"""
    B = Builder()
    mi = B.mat(material("wt_dome_vc"))
    bx(B, (0, 0, 1.0), (20, 20, 2.0), WT["shade"], mi, bevel=0.3)
    B.cyl((0, 0, 2.0), 8.6, 8.4, 6, 8, WT["white"], mi)
    for k in range(8):
        a = k / 8 * math.tau + math.pi / 8
        bx(B, (math.cos(a) * 8.45, math.sin(a) * 8.45, 5), (2.2, 0.6, 3.4), WT["glass"], mi, rot=a + math.pi / 2)
    B.cyl((0, 0, 8.0), 9.2, 9.2, 0.8, 16, WT["shade"], mi)
    for i in range(6):
        a0, a1 = i / 6 * math.pi / 2, (i + 1) / 6 * math.pi / 2
        B.cyl((0, 0, 8.8 + math.sin(a0) * 8), 8.6 * math.cos(a0) + 0.05, 8.6 * math.cos(a1) + 0.05, (math.sin(a1) - math.sin(a0)) * 8, 16, WT["dome"], mi, cap=(i == 5))
    rod(B, (0, 0, 16.6), (0, 0, 21), 0.3, 5, WT["iron"], mi)
    rod(B, (-1.4, 0, 19.6), (1.4, 0, 19.6), 0.25, 5, WT["iron"], mi)
    B.finish("lib_wt_dome_mp3", ao=0.25, top=0.2, bounce=0.18)


@model
def lib_wt_balcony_mp3():
    """a balcony for a wall (24 wide, 7 deep; origin = the wall foot of its slab, front -Y): a slab on three corbels, a
    railing of balusters with a top rail, a potted plant"""
    B = Builder()
    mi = B.mat(material("wt_balcony_vc"))
    bx(B, (0, -3.5, 0.6), (24, 7, 1.2), WT["shade"], mi, bevel=0.3)
    for x in (-10, 0, 10):
        for k in range(3):
            bx(B, (x, -0.8 - k * 1.6, -1.0 - (2 - k) * 0.9), (1.8, 1.6, 1.0 + (2 - k) * 1.6), WT["stone"], mi, bevel=0.15)
    for (cx, cy, sx, sy) in ((0, -6.6, 24, 0.8), (-11.6, -3.5, 0.8, 7), (11.6, -3.5, 0.8, 7)):
        bx(B, (cx, cy, 8.2), (sx + 0.4, sy + 0.4, 0.8), WT["white"], mi, bevel=0.2)               # top rail
    for k in range(13):
        x = -11 + k * 22 / 12
        rod(B, (x, -6.6, 1.2), (x, -6.6, 7.8), 0.28, 5, WT["blue"], mi)
    for k in range(3):
        for sx in (-1, 1):
            y = -1.2 - k * 2.2
            rod(B, (sx * 11.6, y, 1.2), (sx * 11.6, y, 7.8), 0.28, 5, WT["blue"], mi)
    B.cyl((8, -3.2, 1.2), 1.6, 2.0, 2.6, 8, WT["terra"], mi)
    rnd = random.Random(SEEDMP3 + 15)
    B.blob((8, -3.2, 3.6), (2.4, 2.4, 2.0), 1, 1.0, WT["leaf"], mi, rnd, amp=0.25)
    B.finish("lib_wt_balcony_mp3", ao=0.25, top=0.2, bounce=0.18)


@model
def lib_wt_chimney_mp3():
    """a roof chimney (6 x 6, 15 tall): a stuccoed stack with a band, a cap slab on four little piers, a dark flue"""
    B = Builder()
    mi = B.mat(material("wt_chimney_vc"))
    bx(B, (0, 0, 5.5), (6, 6, 11), WT["white"], mi, bevel=0.3)
    bx(B, (0, 0, 9.5), (6.6, 6.6, 0.8), WT["shade"], mi, bevel=0.2)
    for sx in (-1, 1):
        for sy in (-1, 1):
            bx(B, (sx * 2.2, sy * 2.2, 12), (1.2, 1.2, 2), WT["white"], mi, bevel=0.1)
    bx(B, (0, 0, 13.4), (7.4, 7.4, 0.9), WT["shade"], mi, bevel=0.25)
    bx(B, (0, 0, 11.2), (3.0, 3.0, 0.6), hx("#1E1A18"), mi)
    B.finish("lib_wt_chimney_mp3", ao=0.3, top=0.2, bounce=0.15)


@model
def lib_wt_flowerbox_mp3():
    """a window flower box (14 wide, 3 deep; origin = its back top edge on the wall, front -Y): a planked terracotta box on
    two brackets, soil, flowers in three colours, trailing leaves"""
    rnd = random.Random(SEEDMP3 + 17)
    B = Builder()
    mi = B.mat(material("wt_flowerbox_vc"))
    bx(B, (0, -1.6, -1.4), (14, 3.2, 2.8), WT["terra"], mi, bevel=0.2)
    bx(B, (0, -1.6, -0.15), (13.2, 2.6, 0.3), hx("#4A3628"), mi)
    for x in (-5, 5):
        bx(B, (x, -0.8, -3.4), (0.6, 1.6, 1.6), WT["iron"], mi)
    cols = (WT["red"], WT["pink"], WT["yellow"], hx("#FFFFFF"))
    for k in range(9):
        x = -6 + k * 1.5 + rnd.uniform(-0.3, 0.3)
        B.blob((x, -1.6 + rnd.uniform(-0.6, 0.6), 0.2), (0.9, 0.9, 0.8), 1, 1.0, WT["leaf"], mi, rnd, amp=0.3)
        B.blob((x + rnd.uniform(-0.3, 0.3), -1.9, 1.2), (0.55, 0.55, 0.45), 1, 1.0, cols[k % 4], mi, rnd, amp=0.2, flat_bottom=False)
    for k in range(4):
        x = -5 + k * 3.3
        B.quad([(x - 0.6, -3.2, -0.2), (x + 0.6, -3.2, -0.2), (x + rnd.uniform(-0.5, 0.5), -3.6, -3.4)], WT["leaf"], mi)
    B.finish("lib_wt_flowerbox_mp3", ao=0.2, top=0.25, bounce=0.18)

# ---- run -------------------------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_mp3.py", "seed": SEEDMP3,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_mp3_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
