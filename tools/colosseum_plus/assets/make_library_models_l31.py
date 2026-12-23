# COLOSSEUM+ asset library (LEGENDS round 31, 2026-12-22): ORIGINAL pieces for PROF. HALDANE's FIELD RESEARCH camp on
# CINDERSTEP (COLOSSEUM_PLUS.md 19.42m) - built headless from code (no disc data, no reference image; seeded):
#   * lib_rs_scope   a field refractor on an equatorial mount: a green-enamel tube with brass bands, a dew shield and
#                    objective cell, a finder scope, a focuser and eyepiece, the mount head with its counterweight bar, a
#                    wooden tripod with brass feet and a spreader tray holding eyepiece cases
#   * lib_rs_tent    a canvas WALL TENT (field-research style): straight side walls, a ridge roof with a fly sheet, a front
#                    porch on poles with a scalloped valance, the door flaps rolled and tied, a window with a mesh panel,
#                    guy ropes to pegs, a hanging lantern, a camp stool and a specimen trunk under the porch
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y (faces the camera at f 0).
# Run: blender -b --factory-startup --python make_library_models_l31.py -- <outdir> [name,...]; then pack_glb.py.
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])
MODELS.clear()
SEEDR = 3101

ENAMEL, ENAMEL_DK = hx("#2E5A48"), hx("#1C3A2E")
BRASS, BRASS_DK, BRASS_LT = hx("#C29A48"), hx("#8A6A2C"), hx("#E6C878")
GLASS = hx("#5E8CA8")
BLACK = hx("#1C1C1E")
WOOD, WOOD_DK, WOOD_LT = hx("#8A6440"), hx("#5C412A"), hx("#B08458")
STEEL, STEEL_DK = hx("#8A9298"), hx("#545A60")
CANVAS, CANVAS_DK, CANVAS_LT = hx("#D2C29C"), hx("#A08E68"), hx("#E6DAB8")
FLY = hx("#6E7A58")
ROPE = hx("#C8B080")
MESH = hx("#3A3A34")
LAMP, LAMP_GLOW = hx("#3A3430"), hx("#FFD27A")
LEATHER = hx("#6A4030")
TRIM = hx("#9C3A2A")


def rod(B, a, b, r1, r2, seg, color, mi):
    """a cylinder (radius r1 at a, r2 at b) from a to b"""
    a, b = Vector(a), Vector(b)
    d = b - a
    L = d.length
    if L < 1e-4: return []
    faces = B.cyl((0, 0, 0), r1, r2, L, seg, color, mi)
    q = Vector((0, 0, 1)).rotation_difference(d.normalized())
    for v in {v for f in faces for v in f.verts}:
        v.co = q @ v.co + a
    return faces


def slab(B, a, b, w, h, color, mi):
    """a square-section bar (w x h) from a to b"""
    a, b = Vector(a), Vector(b)
    d = b - a
    L = d.length
    if L < 1e-4: return []
    faces = B.box((0, 0, 0), (w, h, L), color, mi)
    q = Vector((0, 0, 1)).rotation_difference(d.normalized())
    mid = (a + b) / 2
    for v in {v for f in faces for v in f.verts}:
        v.co = q @ v.co + mid
    return faces


def tint(B, idx, color):
    """the faces of material slot idx take color x their own shade (vertex colours only: no texture, no UVs - the repo's 64 KB cap)"""
    for f in list(B.facecol.keys()):
        if f.is_valid and f.material_index == idx:
            c = B.facecol[f]
            B.facecol[f] = (c[0] * color[0], c[1] * color[1], c[2] * color[2], c[3])

# ---- the pieces -------------------------------------------------------------------------------------------------------
@model
def lib_rs_scope():
    rnd = random.Random(SEEDR + 1)
    B = Builder(); mi = B.mat(material("rs_scope_vc")); mw = mi
    head = Vector((0, 0, 19.0))
    # the tripod: three splayed wooden legs (two-part, a brass clamp at the joint), brass feet, a spreader + tray
    feet = []
    for k in range(3):
        a = math.radians(90 + k * 120)
        foot = Vector((math.cos(a) * 11.5, math.sin(a) * 11.5, 0.0))
        top = Vector((math.cos(a) * 2.2, math.sin(a) * 2.2, head.z - 1.6))
        mid = top.lerp(foot, 0.48)
        slab(B, top, mid, 1.3, 0.9, WOOD, mw)
        slab(B, mid, foot + Vector((0, 0, 0.9)), 1.0, 0.7, WOOD_DK, mw)
        rod(B, mid - Vector((0, 0, 0.7)), mid + Vector((0, 0, 0.7)), 0.95, 0.95, 8, BRASS, mi)
        rod(B, foot, foot + Vector((0, 0, 1.1)), 0.6, 0.45, 6, BRASS_DK, mi)
        feet.append((top, foot, mid))
    # spreader chains to a triangular tray with eyepiece cases
    tz = head.z * 0.42
    tri = []
    for top, foot, mid in feet:
        p = top.lerp(foot, 0.62)
        tri.append(Vector((p.x * 0.55, p.y * 0.55, tz)))
        slab(B, p, Vector((p.x * 0.55, p.y * 0.55, tz)), 0.35, 0.35, BRASS_DK, mi)
    B.quad([tri[0], tri[1], tri[2]], WOOD_DK, mi)
    B.quad([tri[2] - Vector((0, 0, 0.4)), tri[1] - Vector((0, 0, 0.4)), tri[0] - Vector((0, 0, 0.4))], WOOD_DK, mi)
    for k in range(3):
        c = tri[k].lerp(Vector((0, 0, tz)), 0.55)
        B.cyl((c.x, c.y, tz), 0.7, 0.7, 1.6, 8, (BLACK, BRASS, LEATHER)[k], mi)
    # the mount head: a brass hub, the polar axis block tilted, the declination housing, the counterweight bar
    B.cyl((0, 0, head.z - 2.2), 3.0, 2.6, 1.8, 8, BRASS, mi)
    B.cyl((0, 0, head.z - 0.6), 2.0, 2.0, 1.6, 8, ENAMEL_DK, mi)
    polar = math.radians(40)
    ax = Vector((0, math.cos(polar), math.sin(polar)))  # the polar axis leans to +Y (the "north" of the mount)
    p0 = head + Vector((0, -1.2, 0.6))
    p1 = p0 + ax * 5.5
    rod(B, p0, p1, 1.5, 1.5, 10, ENAMEL, mi)
    rod(B, p0 - ax * 0.6, p0, 1.7, 1.7, 8, BRASS, mi)
    # the declination axis: perpendicular, through the top of the polar axis
    dax = Vector((1, 0, 0))
    d0 = p1 - dax * 2.5
    d1 = p1 + dax * 3.0
    rod(B, d0, d1, 1.2, 1.2, 8, ENAMEL_DK, mi)
    rod(B, p1 - dax * 0.8, p1 + dax * 0.8, 1.65, 1.65, 8, BRASS, mi)
    # counterweight shaft and weight (out to -X, sloping down)
    cw0 = d0
    cw1 = d0 + Vector((-7.0, 0, -3.5))
    rod(B, cw0, cw1, 0.35, 0.35, 6, STEEL, mi)
    cwc = cw0.lerp(cw1, 0.78)
    rod(B, cwc - (cw1 - cw0).normalized() * 1.4, cwc + (cw1 - cw0).normalized() * 1.4, 1.9, 1.9, 8, STEEL_DK, mi)
    rod(B, cw1, cw1 + (cw1 - cw0).normalized() * 0.4, 0.6, 0.6, 6, BRASS, mi)
    # the tube cradle (two rings) on the +X end of the declination axis, the tube pointing up the slope (-Y, raised)
    tc = d1 + Vector((1.6, 0, 0))
    elev = math.radians(28)
    td = Vector((0.15, -math.cos(elev), math.sin(elev))).normalized()
    t0 = tc - td * 11.0   # the eyepiece end
    t1 = tc + td * 15.0   # the objective end
    rod(B, t0, t1, 1.75, 1.75, 10, ENAMEL, mi)
    for s in (-3.0, 3.0):  # cradle rings and the saddle
        c = tc + td * s
        rod(B, c - td * 0.45, c + td * 0.45, 2.05, 2.05, 8, BRASS, mi)
    slab(B, d1, tc + td * -3.0 + Vector((0, 0, -1.6)), 0.8, 0.8, BRASS_DK, mi)
    slab(B, d1, tc + td * 3.0 + Vector((0, 0, -1.6)), 0.8, 0.8, BRASS_DK, mi)
    # brass bands along the tube, the objective cell, the dew shield (wider, flared), the glass
    for s in (-8.0, 8.0):
        c = tc + td * s
        rod(B, c - td * 0.25, c + td * 0.25, 1.9, 1.9, 8, BRASS_LT, mi)
    rod(B, t1, t1 + td * 1.2, 2.0, 2.0, 8, BRASS, mi)
    rod(B, t1 + td * 1.2, t1 + td * 5.8, 2.15, 2.4, 8, ENAMEL_DK, mi)
    rod(B, t1 + td * 5.8, t1 + td * 6.1, 2.55, 2.55, 8, BRASS, mi)
    rod(B, t1 + td * 1.0, t1 + td * 1.15, 1.85, 1.85, 10, GLASS, mi)
    # the back: the focuser drawtube, knobs, a star diagonal and the eyepiece
    rod(B, t0 - td * 0.3, t0, 1.9, 1.9, 8, BRASS, mi)
    rod(B, t0 - td * 3.2, t0 - td * 0.3, 1.0, 1.0, 8, BRASS_LT, mi)
    fk = t0 - td * 1.6
    rod(B, fk - dax * 2.2, fk + dax * 2.2, 0.35, 0.35, 6, STEEL, mi)
    for s in (-1, 1):
        rod(B, fk + dax * (2.2 * s), fk + dax * (2.9 * s), 0.75, 0.75, 8, BLACK, mi)
    dg = t0 - td * 3.2
    up = Vector((0, 0, 1))
    rod(B, dg, dg - td * 1.0, 1.05, 1.05, 8, BLACK, mi)
    ep = dg - td * 0.5
    rod(B, ep, ep + up * 2.6, 0.75, 0.75, 8, BLACK, mi)
    rod(B, ep + up * 2.6, ep + up * 3.2, 0.9, 0.9, 8, BRASS, mi)
    # the finder scope on two brackets (above the tube, to -X)
    fo = tc + Vector((-1.3, 0, 2.6))
    for s in (-2.5, 2.5):
        c = tc + td * s
        slab(B, c + Vector((-0.5, 0, 1.6)), fo + td * s, 0.35, 0.35, BRASS_DK, mi)
        rod(B, fo + td * (s - 0.25), fo + td * (s + 0.25), 0.75, 0.75, 8, BRASS, mi)
    rod(B, fo - td * 4.5, fo + td * 5.0, 0.55, 0.55, 8, ENAMEL_DK, mi)
    rod(B, fo + td * 5.0, fo + td * 6.0, 0.7, 0.75, 8, BRASS, mi)
    rod(B, fo - td * 5.2, fo - td * 4.5, 0.4, 0.4, 8, BLACK, mi)
    # a slow-motion cable hanging from the declination axis
    rod(B, d1 + Vector((0, -0.6, -0.6)), d1 + Vector((0.4, -1.6, -6.0)), 0.18, 0.18, 5, STEEL_DK, mi)
    rod(B, d1 + Vector((0.4, -1.6, -6.0)), d1 + Vector((0.4, -1.6, -6.8)), 0.45, 0.45, 6, BLACK, mi)
    B.finish("lib_rs_scope", ao=0.35, top=0.3)


@model
def lib_rs_tent():
    rnd = random.Random(SEEDR + 2)
    B = Builder(); mi = B.mat(material("rs_tent_vc")); mc, mf, mw = 101, 102, 103  # (tinted into mi below)
    W, D, WH, RH = 26.0, 30.0, 10.0, 19.0   # width (x), depth (y), wall height, ridge height
    x0, x1, y0, y1 = -W / 2, W / 2, -D / 2, D / 2
    sag = 0.5
    # side walls (with a slight sag between the poles), the back wall + gable, the front gable around the door
    for (xa, sgn) in ((x0, -1), (x1, 1)):
        for k in range(3):
            ya, yb = y0 + D * k / 3, y0 + D * (k + 1) / 3
            pts = [(xa, ya, 0), (xa, yb, 0), (xa + sgn * sag * 0.3, yb, WH), (xa + sgn * sag * 0.3, ya, WH)]
            if sgn < 0: pts = [pts[1], pts[0], pts[3], pts[2]]
            B.quad(pts, (1, 1, 1, 1), mc)
            B.quad(list(reversed(pts)), CANVAS_DK, mi)
    back = [(x1, y1, 0), (x0, y1, 0), (x0, y1, WH), (0, y1, RH), (x1, y1, WH)]
    B.quad(back, (0.92, 0.92, 0.92, 1), mc)
    B.quad(list(reversed(back)), CANVAS_DK, mi)
    # the front: the gable over the door, walls either side of the door opening (door 9 wide, 13 high)
    dw, dh = 4.5, 13.0
    B.quad([(x0, y0, 0), (-dw, y0, 0), (-dw, y0, WH), (x0, y0, WH)], (0.96, 0.96, 0.96, 1), mc)
    B.quad([(dw, y0, 0), (x1, y0, 0), (x1, y0, WH), (dw, y0, WH)], (0.96, 0.96, 0.96, 1), mc)
    B.quad([(x0, y0, WH), (-dw, y0, WH), (-dw, y0, dh), (0, y0, RH)], (0.96, 0.96, 0.96, 1), mc)
    B.quad([(dw, y0, WH), (x1, y0, WH), (0, y0, RH), (dw, y0, dh)], (0.96, 0.96, 0.96, 1), mc)
    B.quad([(-dw, y0, dh), (dw, y0, dh), (0, y0, RH)], (0.96, 0.96, 0.96, 1), mc)
    # the dark inside seen through the door + a floor
    B.quad([(-dw, y0 + 0.4, 0.05), (dw, y0 + 0.4, 0.05), (dw, y0 + 0.4, dh), (-dw, y0 + 0.4, dh)], hx("#2A2620"), mi)
    B.quad([(x0, y0, 0.08), (x1, y0, 0.08), (x1, y1, 0.08), (x0, y1, 0.08)], hx("#6E6048"), mi)
    # door flaps rolled up and tied either side
    for s in (-1, 1):
        B.cyl((s * (dw + 0.9), y0 - 0.9, dh * 0.5 + 1.5), 0.9, 0.9, dh - 3, 8, CANVAS_LT, mi)
        for z in (dh * 0.3, dh * 0.75):
            rod(B, (s * (dw + 0.9), y0 - 2.0, z), (s * (dw + 0.9), y0 + 0.1, z), 0.22, 0.22, 5, ROPE, mi)
    # the roof: canvas under, an olive FLY sheet over it reaching past the walls, ridge pole ends, eaves trim
    ov = 2.5
    for sgn in (-1, 1):
        xe = sgn * (W / 2 + ov)
        pts = [(sgn * (W / 2) * 0.98, y0 - 1.0, WH + 0.2), (sgn * (W / 2) * 0.98, y1 + 1.0, WH + 0.2), (0, y1 + 1.0, RH + 0.2), (0, y0 - 1.0, RH + 0.2)]
        if sgn > 0: pts = [pts[1], pts[0], pts[3], pts[2]]
        B.quad(pts, (1, 1, 1, 1), mc)
        fly = [(xe, y0 - 2.5, WH - 1.4), (xe, y1 + 2.5, WH - 1.4), (0, y1 + 2.5, RH + 1.3), (0, y0 - 2.5, RH + 1.3)]
        if sgn > 0: fly = [fly[1], fly[0], fly[3], fly[2]]
        B.quad(fly, (1, 1, 1, 1), mf)
        B.quad(list(reversed(fly)), hx("#3E4632"), mi)
        slab(B, (xe, y0 - 2.5, WH - 1.6), (xe, y1 + 2.5, WH - 1.6), 0.5, 0.5, TRIM, mi)
    rod(B, (0, y0 - 3.4, RH + 1.4), (0, y1 + 3.4, RH + 1.4), 0.45, 0.45, 6, WOOD_DK, mi)
    for y in (y0 - 0.6, y1 + 0.6):
        rod(B, (0, y, 0), (0, y, RH + 2.4), 0.55, 0.5, 6, WOOD_DK, mi)
        B.cyl((0, y, RH + 2.4), 0.6, 0.1, 1.0, 6, BRASS, mi)
    # a window in each side wall: a frame and a dark mesh panel with a rolled storm flap above
    for sgn in (-1, 1):
        xw = sgn * (W / 2 + 0.25)
        for yc in (-3.0, 6.0):
            pts = [(xw, yc - 2.6, 4.2), (xw, yc + 2.6, 4.2), (xw, yc + 2.6, 7.8), (xw, yc - 2.6, 7.8)]
            if sgn < 0: pts = [pts[1], pts[0], pts[3], pts[2]]
            B.quad(pts, MESH, mi)
            B.cyl((xw + sgn * 0.5, yc, 8.4), 0.55, 0.55, 5.8, 8, CANVAS_LT, mi, rot=(math.pi / 2, 0))
    # the porch: a fly extension on two front poles, a scalloped valance with a red trim
    py = y0 - 11.0
    pz = 11.5
    for s in (-1, 1):
        rod(B, (s * 10.0, py, 0), (s * 10.0, py, pz + 1.0), 0.45, 0.4, 6, WOOD_DK, mi)
        B.cyl((s * 10.0, py, pz + 1.0), 0.55, 0.1, 0.9, 6, BRASS, mi)
        rod(B, (s * 10.0, py, pz + 0.9), (s * 15.5, py - 6.5, 0.2), 0.14, 0.14, 4, ROPE, mi)
        B.box((s * 15.5, py - 6.5, 0.5), (0.5, 0.5, 1.4), WOOD_DK, mi)
    porch = [(-11.0, py, pz), (11.0, py, pz), (8.0, y0 - 2.5, RH - 3.2), (-8.0, y0 - 2.5, RH - 3.2)]
    B.quad(porch, (1, 1, 1, 1), mf)
    B.quad(list(reversed(porch)), hx("#3E4632"), mi)
    n = 9
    for k in range(n):
        xa, xb = -11.0 + 22.0 * k / n, -11.0 + 22.0 * (k + 1) / n
        B.quad([(xa, py - 0.05, pz), (xb, py - 0.05, pz), (xb, py - 0.05, pz - 1.0), ((xa + xb) / 2, py - 0.05, pz - 2.1), (xa, py - 0.05, pz - 1.0)], TRIM, mi)
    # guy ropes from the eaves to pegs, both sides, three each
    for sgn in (-1, 1):
        for y in (y0 + 3.0, 0.0, y1 - 3.0):
            a = (sgn * (W / 2 + ov), y, WH - 1.4)
            b = (sgn * (W / 2 + ov + 7.0), y, 0.3)
            rod(B, a, b, 0.13, 0.13, 4, ROPE, mi)
            B.box(b, (0.55, 0.55, 1.5), WOOD_DK, mi)
    # a lantern hanging from the porch's ridge, a camp stool, a strapped specimen trunk
    lz = pz + 1.6
    rod(B, (0, py + 3.0, lz + 1.2), (0, py + 3.0, lz - 1.2), 0.08, 0.08, 4, STEEL_DK, mi)
    B.cyl((0, py + 3.0, lz - 2.8), 0.9, 0.9, 1.6, 8, LAMP_GLOW, mi)
    B.cyl((0, py + 3.0, lz - 1.2), 0.5, 1.0, 0.7, 8, LAMP, mi)
    B.cyl((0, py + 3.0, lz - 3.3), 1.0, 1.0, 0.45, 8, LAMP, mi)
    for s in (-1, 1):  # the stool: crossed legs, a canvas seat
        rod(B, (5.5 + s * 1.6, py + 4.0, 0), (5.5 - s * 1.6, py + 4.0, 4.2), 0.2, 0.2, 5, WOOD, mi)
        rod(B, (5.5 + s * 1.6, py + 6.2, 0), (5.5 - s * 1.6, py + 6.2, 4.2), 0.2, 0.2, 5, WOOD, mi)
    B.quad([(3.9, py + 3.9, 4.2), (7.1, py + 3.9, 4.2), (7.1, py + 6.3, 4.1), (3.9, py + 6.3, 4.1)], TRIM, mi)
    B.box((-6.0, py + 5.0, 2.3), (7.0, 4.4, 4.6), (1, 1, 1, 1), mw, bevel=0.25)
    B.box((-6.0, py + 5.0, 4.75), (7.2, 4.6, 0.5), WOOD_DK, mi, bevel=0.15)
    for s in (-1, 1):
        B.box((-6.0 + s * 2.3, py + 5.0, 2.4), (0.7, 4.6, 4.9), LEATHER, mi)
    B.box((-6.0, py + 2.75, 3.6), (1.0, 0.2, 1.0), BRASS, mi)
    tint(B, mc, CANVAS); tint(B, mf, FLY); tint(B, mw, WOOD)
    for f in B.bm.faces:
        if f.material_index in (mc, mf, mw): f.material_index = mi
    B.finish("lib_rs_tent", ao=0.38, top=0.28)


@model
def lib_raid_beacon():
    rnd = random.Random(SEEDR + 3)
    B = Builder(); mi = B.mat(material("raid_vc")); ms = 101  # (basalt: tinted into mi below)
    VIO, VIO_HI, VIO_DK = hx("#9B4DFF"), hx("#E2C8FF"), hx("#4A1E7A")
    IRON, IRON_DK = hx("#4A4C52"), hx("#2C2E32")
    # a stepped hexagonal plinth of basalt, rune strips on each step
    for k, (r, hgt) in enumerate(((13.0, 1.6), (10.5, 1.6), (8.2, 1.4))):
        z0 = sum(hh for _, hh in ((13.0, 1.6), (10.5, 1.6), (8.2, 1.4))[:k])
        B.cyl((0, 0, z0), r, r * 0.97, hgt, 6, (1, 1, 1, 1), ms, uvmode="side")
        for j in range(6):
            a = math.radians(30 + j * 60)
            ca, sa = math.cos(a), math.sin(a)
            rr = r * 0.9
            B.box((ca * rr, sa * rr, z0 + hgt * 0.5), (r * 0.42, 0.25, hgt * 0.28), VIO, mi, rot=a + math.pi / 2)
    zb = 4.6
    # the obelisk: a tapering four-sided shaft, chamfered, a violet seam up each face
    H = 22.0
    for j in range(4):
        a0, a1 = math.radians(45 + j * 90), math.radians(45 + (j + 1) * 90)
        r0, r1 = 4.2, 2.6
        p = [(math.cos(a0) * r0, math.sin(a0) * r0, zb), (math.cos(a1) * r0, math.sin(a1) * r0, zb),
             (math.cos(a1) * r1, math.sin(a1) * r1, zb + H), (math.cos(a0) * r1, math.sin(a0) * r1, zb + H)]
        B.quad(p, (0.95, 0.95, 0.95, 1), ms)
        am = (a0 + a1) / 2
        for t in range(5):
            z = zb + 2.0 + t * 3.8
            rr = r0 + (r1 - r0) * (z - zb) / H
            B.box((math.cos(am) * (rr * 0.72 + 0.05), math.sin(am) * (rr * 0.72 + 0.05), z), (0.35, 0.35, 2.2), VIO_HI if t % 2 == 0 else VIO, mi, rot=am)
    B.quad([(1.84, 1.84, zb + H), (-1.84, 1.84, zb + H), (-1.84, -1.84, zb + H), (1.84, -1.84, zb + H)], hx("#2A2630"), mi)
    # the iron cradle: four prongs curling up from the top, a ring holding the crystal
    zt = zb + H
    for j in range(4):
        a = math.radians(45 + j * 90)
        ca, sa = math.cos(a), math.sin(a)
        p0 = (ca * 1.8, sa * 1.8, zt)
        p1 = (ca * 4.2, sa * 4.2, zt + 4.0)
        p2 = (ca * 3.4, sa * 3.4, zt + 9.0)
        p3 = (ca * 1.9, sa * 1.9, zt + 11.0)
        for a_, b_ in ((p0, p1), (p1, p2), (p2, p3)):
            ad, bd = Vector(a_), Vector(b_)
            d = bd - ad
            fs = B.cyl((0, 0, 0), 0.45, 0.4, d.length, 6, IRON, mi)
            q = Vector((0, 0, 1)).rotation_difference(d.normalized())
            for v in {v for f in fs for v in f.verts}: v.co = q @ v.co + ad
        B.cyl(p3, 0.55, 0.15, 1.2, 6, IRON_DK, mi)
    B.cyl((0, 0, zt + 5.6), 3.9, 3.9, 0.6, 12, IRON_DK, mi, cap=False)
    B.cyl((0, 0, zt + 5.8), 3.6, 3.6, 0.25, 12, VIO, mi, cap=False)
    # the crystal: a long hexagonal bipyramid, two smaller shards orbiting
    cz = zt + 6.2
    for (cx, cy, cz2, sc, rot) in ((0, 0, cz, 1.0, 0.0), (2.6, -0.6, cz + 1.5, 0.35, 0.7), (-2.2, 1.1, cz + 4.5, 0.3, 1.9)):
        B.cyl((cx, cy, cz2), 0.2 * sc, 1.9 * sc, 3.2 * sc, 6, VIO, mi, rot=(0, rot * 0.1))
        B.cyl((cx, cy, cz2 + 3.2 * sc), 1.9 * sc, 0.15 * sc, 4.4 * sc, 6, VIO_HI, mi, rot=(0, rot * 0.1))
    # dark ash and scattered crystal grit around the foot
    for k in range(10):
        a = rnd.uniform(0, math.pi * 2)
        r = rnd.uniform(13.5, 17)
        B.cyl((math.cos(a) * r, math.sin(a) * r, 0), rnd.uniform(0.4, 0.9), 0.1, rnd.uniform(0.8, 2.0), 5, VIO_DK if k % 3 else VIO, mi, rot=(rnd.uniform(-0.4, 0.4), rnd.uniform(-0.4, 0.4)))
    tint(B, ms, hx("#3A343E"))
    for f in B.bm.faces:
        if f.material_index == ms: f.material_index = mi
    B.finish("lib_raid_beacon", ao=0.32, top=0.3)

manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_l31.py", "seed": SEEDR,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_l31_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
