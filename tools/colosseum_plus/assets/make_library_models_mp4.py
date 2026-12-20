# COLOSSEUM+ asset library (MODELS+ round 4): more of the WHITE-TOWN kit for HOLLOWMERE (KYOGRE r5's round-4 town: "stairs,
# terrace railings, awnings, market stalls, planters, lamp variants"). No disc data, no game art, no reference image: every
# shape is built here, seeded; vertex-coloured whitewash like round 3's kit (make_library_models_mp3.py, catalog mp_town).
#   * lib_wt_stairs_mp4      an outdoor stair flight (16 wide, 26 deep, rising 16 to a landing): nosed whitewashed steps,
#                            a stepped side wall with a blue-tiled cap, a newel post, a pot at the foot
#   * lib_wt_railing_mp4     a terrace railing section (24 long): a low whitewashed base, blue iron balusters with a
#                            scroll mid-band, a white top rail, capped end piers
#   * lib_wt_awning_mp4      a wall awning (20 wide, 9 out; origin = its back top edge on the wall): blue / white striped
#                            canvas on a rolled bar, a scalloped valance, two iron arms and a wall batten
#   * lib_wt_stall_mp4       a market stall (22 x 12, 24 tall): a planked counter, four posts, a striped canopy with a
#                            valance, crates of fish and fruit, baskets, a scale and a hanging lantern
#   * lib_wt_planter_mp4     a big terracotta pot with a small olive tree (r 4.5, 19 tall)
#   * lib_wt_planterbed_mp4  a whitewashed planter bed (16 x 6, 4 tall) with a blue-tiled rim, shrubs and flowers
#   * lib_wt_walllamp_mp4    a wall lantern (origin = its wall plate, front -Y): a scroll bracket, a four-pane lantern
#   * lib_wt_lamp2_mp4       a white-painted twin harbour lamp post (30 tall): a stepped plinth, a fluted post, a cross-arm
#                            with two hanging lanterns, a finial
# Front = -Y (the field camera at f 0), 1 BU = 1 field unit (Wes ~17.5 u). Each < 64 KB, 200-1500 triangles.
# Run (TEMP / config on a scratch drive, see ../run_blender.ps1):
#   blender.exe -b --factory-startup --python make_library_models_mp4.py -- <outdir> [name,name,...]
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models_mp3.py"), encoding="utf-8").read()
exec(_src.split(chr(10) + "# ---- the models ---")[0])   # the base library's + round 1's + round 3's helpers (bx, rod, bolt, torus ...)
MODELS.clear()
SEEDMP4 = 4401

WT = {"white": hx("#F4F0E6"), "shade": hx("#D8D2C4"), "stone": hx("#C8BEAA"), "blue": hx("#3C6E9E"), "blue_dk": hx("#2A4E74"),
      "tile": hx("#2F64A0"), "dome": hx("#4A82B8"), "wood": hx("#7A5A3A"), "wood_lt": hx("#9C7650"), "iron": hx("#3A3634"),
      "terra": hx("#B8674A"), "terra_dk": hx("#8E4A34"), "glass": hx("#FFE2A0"), "glow": hx("#FFF4CC"), "leaf": hx("#4E7A3E"),
      "olive": hx("#7A8E5A"), "red": hx("#C83C3C"), "pink": hx("#E07AA0"), "yellow": hx("#E8C040"), "soil": hx("#4A3628"),
      "fish": hx("#A8B4C0"), "orange": hx("#E88A2C"), "lemon": hx("#E8D040"), "ice": hx("#E8F2F8"), "wicker": hx("#B89460")}


def lantern(B, c, mi, s=1.0):
    """a small four-pane lantern hanging from its ring at c (top), warm glass"""
    x, y, z = c
    torus(B, (x, y, z - 0.4 * s), 0.5 * s, 0.12 * s, 8, 4, WT["iron"], mi, axis=(1, 0, 0))
    B.cyl((x, y, z - 1.6 * s), 1.6 * s, 0.4 * s, 0.9 * s, 4, WT["iron"], mi)
    B.cyl((x, y, z - 4.6 * s), 1.1 * s, 1.3 * s, 3.0 * s, 4, WT["glass"], mi)
    B.cyl((x, y, z - 4.3 * s), 0.4 * s, 0.3 * s, 2.0 * s, 6, WT["glow"], mi)
    for k in range(4):
        a = k / 4 * math.tau + math.pi / 4
        rod(B, (x + math.cos(a) * 1.25 * s, y + math.sin(a) * 1.25 * s, z - 4.6 * s), (x + math.cos(a) * 1.1 * s, y + math.sin(a) * 1.1 * s, z - 1.6 * s), 0.1 * s, 3, WT["iron"], mi)
    B.cyl((x, y, z - 5.2 * s), 1.0 * s, 1.4 * s, 0.6 * s, 4, WT["iron"], mi)


def stripes(B, p0, p1, p2, p3, n, ca, cb, mi):
    """a striped quad strip from edge p0-p1 (back) to p3-p2 (front), n stripes across"""
    P0, P1, P2, P3 = Vector(p0), Vector(p1), Vector(p2), Vector(p3)
    for i in range(n):
        t0, t1 = i / n, (i + 1) / n
        a, b = P0.lerp(P1, t0), P0.lerp(P1, t1)
        c, d = P3.lerp(P2, t1), P3.lerp(P2, t0)
        B.quad([tuple(a), tuple(b), tuple(c), tuple(d)], ca if i % 2 == 0 else cb, mi)


# ---- the models --------------------------------------------------------------------------------------------------------------
@model
def lib_wt_stairs_mp4():
    B = Builder()
    mi = B.mat(material("wt_stairs_vc"))
    W, D, H, N = 16, 26, 16, 8
    run = 22 / N
    for k in range(N):
        y0 = k * run
        top = (k + 1) * H / N
        bx(B, (0, y0 + run / 2, top / 2), (W, run + 0.02, top), WT["white"] if k % 2 == 0 else WT["shade"], mi, bevel=0.25)
        bx(B, (0, y0 + 0.4, top - 0.25), (W + 0.2, 1.0, 0.5), WT["stone"], mi, bevel=0)              # the nosing
    # the stepped side wall (east) with a blue-tiled cap, a plain low wall west
    for k in range(N):
        y0 = k * run
        top = (k + 1) * H / N + 5
        bx(B, (W / 2 + 1.2, y0 + run / 2, top / 2), (2.4, run + 0.05, top), WT["white"], mi, bevel=0)
        bx(B, (W / 2 + 1.2, y0 + run / 2, top + 0.35), (3.0, run + 0.3, 0.7), WT["tile"], mi, bevel=0)
    bx(B, (0, 22 + 2, H / 2), (W, 4, H), WT["white"], mi, bevel=0.25)                              # the landing
    bx(B, (W / 2 + 1.2, 22 + 2, (H + 5) / 2), (2.4, 4, H + 5), WT["white"], mi, bevel=0)
    bx(B, (W / 2 + 1.2, 22 + 2, H + 5.35), (3.0, 4.3, 0.7), WT["tile"], mi, bevel=0.15)
    bx(B, (-W / 2 - 0.8, D / 2, H / 2 - 1), (1.6, D, H - 2), WT["shade"], mi, bevel=0.2)
    # a newel post at the foot (east), a ball cap
    bx(B, (W / 2 + 1.2, -0.6, 4.5), (3.4, 3.4, 9), WT["white"], mi, bevel=0.3)
    bx(B, (W / 2 + 1.2, -0.6, 9.3), (4.0, 4.0, 0.8), WT["tile"], mi, bevel=0.2)
    B.blob((W / 2 + 1.2, -0.6, 9.7), (1.3, 1.3, 1.3), 1, 1.0, WT["white"], mi, None, amp=0.0, flat_bottom=False)
    # a pot at the foot (west)
    B.cyl((-W / 2 + 2.5, -3, 0), 1.8, 2.3, 3.4, 10, WT["terra"], mi)
    B.cyl((-W / 2 + 2.5, -3, 3.3), 2.4, 2.4, 0.5, 10, WT["terra_dk"], mi)
    rnd = random.Random(SEEDMP4 + 1)
    B.blob((-W / 2 + 2.5, -3, 3.6), (2.6, 2.6, 2.4), 1, 1.0, WT["leaf"], mi, rnd, amp=0.25)
    for k in range(3):
        B.blob((-W / 2 + 1.5 + k, -4.4 + k * 0.6, 6.2 + (k % 2) * 0.5), (0.55, 0.55, 0.45), 1, 1.0, (WT["red"], WT["pink"], WT["white"])[k], mi, rnd, amp=0.2, flat_bottom=False)
    B.finish("lib_wt_stairs_mp4", ao=0.3, top=0.2, bounce=0.18)


@model
def lib_wt_railing_mp4():
    B = Builder()
    mi = B.mat(material("wt_railing_vc"))
    L = 24
    bx(B, (0, 0, 1.5), (L, 3, 3), WT["white"], mi, bevel=0.3)
    bx(B, (0, 0, 3.1), (L + 0.4, 3.4, 0.3), WT["stone"], mi, bevel=0.1)
    for sx in (-1, 1):
        bx(B, (sx * (L / 2 - 1.2), 0, 5), (2.8, 3.4, 10), WT["white"], mi, bevel=0.3)
        bx(B, (sx * (L / 2 - 1.2), 0, 10.3), (3.4, 4.0, 0.7), WT["tile"], mi, bevel=0.2)
        B.cyl((sx * (L / 2 - 1.2), 0, 10.6), 0.9, 0.3, 1.2, 8, WT["white"], mi)
    n = 13
    for k in range(n):
        x = -L / 2 + 3 + k * (L - 6) / (n - 1)
        rod(B, (x, 0, 3.2), (x, 0, 9.2), 0.22, 5, WT["blue"], mi)
    rod(B, (-L / 2 + 2.6, 0, 6.2), (L / 2 - 2.6, 0, 6.2), 0.2, 5, WT["blue_dk"], mi)
    for k in range(n - 1):   # little scrolls in the mid band
        x = -L / 2 + 3 + (k + 0.5) * (L - 6) / (n - 1)
        torus(B, (x, 0, 6.9), 0.45, 0.1, 8, 3, WT["blue"], mi, axis=(0, 1, 0))
    bx(B, (0, 0, 9.5), (L - 4.6, 1.6, 0.6), WT["white"], mi, bevel=0.2)
    B.finish("lib_wt_railing_mp4", ao=0.25, top=0.2, bounce=0.18)


@model
def lib_wt_awning_mp4():
    B = Builder()
    mi = B.mat(material("wt_awning_vc"))
    W, OUTD, DROP = 20, 9, 5
    bx(B, (0, -0.4, 0.2), (W + 1, 0.8, 1.2), WT["wood"], mi, bevel=0.2)                    # wall batten
    # the canvas: stripes running out from the wall, a slight belly (two rows)
    n = 10
    mid = (0, -OUTD * 0.5, -DROP * 0.45)
    for i in range(n):
        x0, x1 = -W / 2 + i * W / n, -W / 2 + (i + 1) * W / n
        col = WT["blue"] if i % 2 == 0 else WT["white"]
        B.quad([(x0, -0.6, 0), (x1, -0.6, 0), (x1, -OUTD * 0.5, -DROP * 0.47), (x0, -OUTD * 0.5, -DROP * 0.47)], col, mi)
        B.quad([(x0, -OUTD * 0.5, -DROP * 0.47), (x1, -OUTD * 0.5, -DROP * 0.47), (x1, -OUTD, -DROP), (x0, -OUTD, -DROP)], col, mi)
        # the scalloped valance hanging from the front bar
        xm = (x0 + x1) / 2
        B.quad([(x0, -OUTD - 0.05, -DROP), (x1, -OUTD - 0.05, -DROP), (x1, -OUTD - 0.05, -DROP - 1.4), (xm, -OUTD - 0.05, -DROP - 2.2)], col, mi)
        B.quad([(x0, -OUTD - 0.05, -DROP), (xm, -OUTD - 0.05, -DROP - 2.2), (x0, -OUTD - 0.05, -DROP - 1.4)], col, mi)
    rod(B, (-W / 2 - 0.3, -OUTD, -DROP), (W / 2 + 0.3, -OUTD, -DROP), 0.45, 8, WT["blue_dk"], mi, caps=True)
    for sx in (-1, 1):
        rod(B, (sx * (W / 2 - 1), -0.3, -DROP - 3.5), (sx * (W / 2 - 1), -OUTD + 0.3, -DROP + 0.1), 0.25, 5, WT["iron"], mi)
        bx(B, (sx * (W / 2 - 1), -0.3, -DROP - 3.5), (1.2, 0.6, 1.6), WT["iron"], mi, bevel=0.1)
    B.finish("lib_wt_awning_mp4", ao=0.15, top=0.25, bounce=0.2)


@model
def lib_wt_stall_mp4():
    rnd = random.Random(SEEDMP4 + 4)
    B = Builder()
    mi = B.mat(material("wt_stall_vc"))
    W, D = 22, 12
    # the counter: a plank front, a top board, an awning shelf
    bx(B, (0, -D / 2 + 3, 4.5), (W - 2, 5, 9), WT["wood"], mi, bevel=0.3)
    for k in range(6):
        x = -W / 2 + 2.6 + k * (W - 5.2) / 5
        bx(B, (x, -D / 2 + 0.45, 4.5), (0.4, 0.3, 8.6), WT["wood_lt"], mi, bevel=0)
    bx(B, (0, -D / 2 + 3, 9.2), (W - 1, 6, 0.6), WT["wood_lt"], mi, bevel=0.2)
    bx(B, (0, D / 2 - 2, 7), (W - 2, 3, 0.5), WT["wood"], mi, bevel=0.1)                          # the back shelf
    # four posts, the striped canopy (pitched to the front), a valance
    for sx in (-1, 1):
        for sy in (-1, 1):
            rod(B, (sx * (W / 2 - 1), sy * (D / 2 - 1), 0), (sx * (W / 2 - 1), sy * (D / 2 - 1), 20.5 if sy > 0 else 18.5), 0.45, 6, WT["wood"], mi, caps=True)
    n = 11
    for i in range(n):
        x0, x1 = -W / 2 - 0.5 + i * (W + 1) / n, -W / 2 - 0.5 + (i + 1) * (W + 1) / n
        col = WT["red"] if i % 2 == 0 else WT["white"]
        B.quad([(x0, D / 2, 21), (x1, D / 2, 21), (x1, -D / 2 - 1, 18.6), (x0, -D / 2 - 1, 18.6)], col, mi)
        xm = (x0 + x1) / 2
        B.quad([(x0, -D / 2 - 1.05, 18.6), (x1, -D / 2 - 1.05, 18.6), (x1, -D / 2 - 1.05, 17.4), (xm, -D / 2 - 1.05, 16.8)], col, mi)
        B.quad([(x0, -D / 2 - 1.05, 18.6), (xm, -D / 2 - 1.05, 16.8), (x0, -D / 2 - 1.05, 17.4)], col, mi)
    rod(B, (-W / 2 - 0.5, D / 2, 21), (W / 2 + 0.5, D / 2, 21), 0.3, 5, WT["wood"], mi)
    # crates on the counter: fish on ice, oranges, lemons
    for (cx, fill) in ((-6.5, "fish"), (0.5, "orange"), (6.5, "lemon")):
        bx(B, (cx, -D / 2 + 3, 10.6), (5.6, 4.2, 2.2), WT["wood_lt"], mi, bevel=0.15)
        if fill == "fish":
            bx(B, (cx, -D / 2 + 3, 11.75), (5.0, 3.6, 0.3), WT["ice"], mi, bevel=0)
            for k in range(4):
                y = -D / 2 + 1.6 + k * 0.95
                B.blob((cx + rnd.uniform(-0.4, 0.4), y, 11.9), (2.2, 0.45, 0.35), 1, 1.0, WT["fish"], mi, rnd, amp=0.1, flat_bottom=False)
        else:
            for k in range(8):
                B.blob((cx - 1.8 + (k % 4) * 1.2, -D / 2 + 2.3 + (k // 4) * 1.3, 11.9 + (k % 2) * 0.2), (0.65, 0.65, 0.6), 1, 1.0, WT[fill], mi, rnd, amp=0.08, flat_bottom=False)
    # a hanging scale, baskets at the foot, a lantern on the canopy bar
    rod(B, (W / 2 - 4, -D / 2 + 1, 18.4), (W / 2 - 4, -D / 2 + 1, 14), 0.1, 3, WT["iron"], mi)
    B.cyl((W / 2 - 4, -D / 2 + 1, 13.4), 1.6, 1.0, 0.6, 10, WT["stone"], mi)
    for (cx, cy) in ((-W / 2 + 2.5, -D / 2 - 2.5), (W / 2 - 3, -D / 2 - 2.2)):
        B.cyl((cx, cy, 0), 1.6, 2.2, 2.8, 10, WT["wicker"], mi)
        for k in range(4):
            B.blob((cx - 0.8 + (k % 2) * 1.4, cy - 0.4 + (k // 2) * 0.9, 2.8), (0.6, 0.6, 0.55), 1, 1.0, WT["orange"] if k % 2 == 0 else WT["red"], mi, rnd, amp=0.1, flat_bottom=False)
    lantern(B, (-W / 2 + 3, -D / 2 - 0.5, 18.5), mi, 0.8)
    B.finish("lib_wt_stall_mp4", ao=0.3, top=0.2, bounce=0.18)


@model
def lib_wt_planter_mp4():
    rnd = random.Random(SEEDMP4 + 5)
    B = Builder()
    mi = B.mat(material("wt_planter_vc"))
    # the pot: a turned terracotta urn with a rolled lip and a foot
    B.cyl((0, 0, 0), 2.8, 3.2, 0.8, 12, WT["terra_dk"], mi)
    B.cyl((0, 0, 0.8), 3.0, 4.4, 4.4, 12, WT["terra"], mi, cap=False)
    B.cyl((0, 0, 5.2), 4.4, 4.6, 0.4, 12, WT["terra_dk"], mi, cap=False)
    torus(B, (0, 0, 5.7), 4.4, 0.45, 14, 5, WT["terra"], mi)
    B.cyl((0, 0, 5.3), 4.1, 4.1, 0.2, 12, WT["soil"], mi)
    torus(B, (0, 0, 2.8), 3.75, 0.18, 14, 3, WT["white"], mi)
    # the olive: a twisted trunk forking into three limbs, grey-green leaf masses
    pts = [Vector((0, 0, 5.4)), Vector((0.4, -0.2, 8.5)), Vector((-0.2, 0.3, 10.8))]
    for a, b in zip(pts, pts[1:]): rod(B, a, b, 0.6, 6, WT["wood"], mi, caps=True)
    limbs = [((-2.6, 0.6, 14.2)), ((2.4, -1.0, 13.8)), ((0.3, 1.6, 15.6))]
    for L in limbs:
        rod(B, pts[-1], Vector(L), 0.38, 5, WT["wood"], mi, caps=True)
        B.blob(L, (3.0, 2.8, 2.2), 1, 1.0, WT["olive"], mi, rnd, amp=0.3)
    B.blob((0, 0.2, 16.6), (3.2, 3.0, 2.0), 1, 1.0, WT["olive"], mi, rnd, amp=0.3)
    B.finish("lib_wt_planter_mp4", ao=0.3, top=0.22, bounce=0.18)


@model
def lib_wt_planterbed_mp4():
    rnd = random.Random(SEEDMP4 + 6)
    B = Builder()
    mi = B.mat(material("wt_planterbed_vc"))
    L, D, H = 16, 6, 4
    bx(B, (0, 0, H / 2), (L, D, H), WT["white"], mi, bevel=0.3)
    for (cx, cy, sx, sy) in ((0, -D / 2 + 0.4, L + 0.4, 1.0), (0, D / 2 - 0.4, L + 0.4, 1.0), (-L / 2 + 0.4, 0, 1.0, D), (L / 2 - 0.4, 0, 1.0, D)):
        bx(B, (cx, cy, H + 0.25), (sx, sy, 0.5), WT["tile"], mi, bevel=0.12)
    bx(B, (0, 0, H - 0.2), (L - 1.6, D - 1.6, 0.3), WT["soil"], mi, bevel=0)
    for k in range(5):
        x = -L / 2 + 2 + k * (L - 4) / 4
        B.blob((x, rnd.uniform(-0.5, 0.5), H + 0.2), (1.8, 1.6, 1.5), 1, 1.0, WT["leaf"], mi, rnd, amp=0.28)
    cols = (WT["red"], WT["pink"], WT["yellow"], WT["white"])
    for k in range(10):
        x = -L / 2 + 1.5 + k * (L - 3) / 9
        B.blob((x + rnd.uniform(-0.3, 0.3), -D / 2 + 1.4 + rnd.uniform(0, 1.5), H + 2.2 + rnd.uniform(0, 0.8)), (0.5, 0.5, 0.42), 1, 1.0, cols[k % 4], mi, rnd, amp=0.2, flat_bottom=False)
    B.finish("lib_wt_planterbed_mp4", ao=0.25, top=0.22, bounce=0.18)


@model
def lib_wt_walllamp_mp4():
    B = Builder()
    mi = B.mat(material("wt_walllamp_vc"))
    bx(B, (0, -0.25, 0), (2.4, 0.5, 3.6), WT["iron"], mi, bevel=0.15)                         # the wall plate
    rod(B, (0, -0.4, 0.6), (0, -4.2, 0.6), 0.22, 5, WT["iron"], mi)
    prev = None
    for i in range(7):                                                                            # a scroll under the arm
        t = i / 6
        p = Vector((0, -0.4 - 3.2 * t, 0.4 - 2.4 * math.sin(t * math.pi * 0.8)))
        if prev: rod(B, prev, p, 0.14, 4, WT["iron"], mi)
        prev = p
    lantern(B, (0, -4.2, 0.4), mi, 1.0)
    B.finish("lib_wt_walllamp_mp4", ao=0.1, top=0.25, bounce=0.2)


@model
def lib_wt_lamp2_mp4():
    B = Builder()
    mi = B.mat(material("wt_lamp2_vc"))
    bx(B, (0, 0, 0.4), (4.8, 4.8, 0.8), WT["stone"], mi, bevel=0.2)
    bx(B, (0, 0, 1.6), (3.8, 3.8, 1.6), WT["white"], mi, bevel=0.25)
    B.cyl((0, 0, 2.4), 1.5, 1.1, 1.2, 12, WT["shade"], mi)
    B.cyl((0, 0, 3.6), 0.8, 0.6, 20.4, 10, WT["white"], mi)
    for k in range(8):
        a = k / 8 * math.tau
        rod(B, (math.cos(a) * 0.78, math.sin(a) * 0.78, 3.8), (math.cos(a) * 0.6, math.sin(a) * 0.6, 23.6), 0.12, 4, WT["shade"], mi)
    for z in (3.6, 12.5, 24.0):
        B.cyl((0, 0, z - 0.35), 1.05, 1.05, 0.7, 12, WT["blue"], mi)
    # the cross-arm with scrolls and two hanging lanterns
    rod(B, (-6.2, 0, 24.6), (6.2, 0, 24.6), 0.3, 6, WT["iron"], mi, caps=True)
    for sx in (-1, 1):
        prev = None
        for i in range(7):
            t = i / 6
            p = Vector((sx * (0.6 + 4.6 * t), 0, 24.4 - 2.6 * math.sin(t * math.pi)))
            if prev: rod(B, prev, p, 0.14, 4, WT["iron"], mi)
            prev = p
        lantern(B, (sx * 5.8, 0, 24.2), mi, 1.0)
    B.cyl((0, 0, 24.9), 0.8, 0.2, 2.2, 8, WT["iron"], mi)
    B.blob((0, 0, 26.9), (0.5, 0.5, 0.5), 1, 1.0, WT["yellow"], mi, None, amp=0.0, flat_bottom=False)
    B.finish("lib_wt_lamp2_mp4", ao=0.25, top=0.2, bounce=0.2)


# ---- run -------------------------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_mp4.py", "seed": SEEDMP4,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_mp4_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
