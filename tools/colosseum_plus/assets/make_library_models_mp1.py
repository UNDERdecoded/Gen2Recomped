# COLOSSEUM+ asset library (MODELS+ round 1): the roughest ORIGINAL library models of the + areas REBUILT - real
# silhouettes and sub-parts, two-segment bevels, procedural textures painted here (no disc data, no game art, seeded):
#   * lib_trail_box_mp1   the ORRE RANGERS' trail box: a plank chest (wood texture) with iron corner caps, nailed
#                         strap bands, rope handles, a domed lid with a hasp + padlock, skids, the white cross panel
#   * lib_relay_dish_mp1  a relay DISH: a tapered lattice tower (legs, girts, X-braces, a ladder), a slewing ring, the
#                         yoke, a ribbed paraboloid bowl with a rim, its back truss, a quad-pod feed with a horn, a
#                         beacon, a cable run down a leg
#   * lib_relay_rack_mp1  a signals equipment RACK: a cabinet on a plinth (panel texture), a door frame with hinges,
#                         two bezelled screens (green trace / amber), dial gauges, toggle rows, a patch panel with
#                         cables, a vent grille, side handles, a cable bundle into the top
# Same footprint, origin and front (-Y = the field camera at f 0) as the LEGENDS r10 originals, so a swap is one line
# (library_l10.lua: file = "models/<id>_mp1.glb"). Units: 1 BU = 1 field unit (Wes ~17.5 u).
# Run (TEMP / config on a scratch drive, see ../run_blender.ps1):
#   blender.exe -b --factory-startup --python make_library_models_mp1.py -- <outdir> [name,name,...]
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])   # PAL, hx, reset, tex_*, material, Builder, export, model, MODELS, OUT, ONLY
MODELS.clear()
SEEDMP = 1901


# ---- textures (procedural, 64 x 64) --------------------------------------------------------------------------------------
def tex_planks(name, base, dark, seed=5, w=64, h=64, boards=4):
    rnd = random.Random(seed)
    img = bpy.data.images.new(name, w, h, alpha=False)
    px = [0.0] * (w * h * 4)
    offs = [rnd.uniform(0, 50) for _ in range(boards)]
    for y in range(h):
        b = y * boards // h
        edge = (y % (h // boards)) in (0, h // boards - 1)
        for x in range(w):
            g = noise.noise(Vector((x * 0.05 + offs[b], y * 0.9, seed))) * 0.5 + noise.noise(Vector((x * 0.21, y * 0.3, seed + b))) * 0.25
            t = max(0.0, min(1.0, 0.55 + g))
            c = [dark[k] * (1 - t) + base[k] * t for k in range(3)]
            if edge: c = [v * 0.55 for v in c]
            if (x % 21 in (3, 4)) and (y % (h // boards)) in (3, 4): c = [v * 0.5 for v in c]  # nail heads
            j = 0.96 + 0.08 * rnd.random()
            i = (y * w + x) * 4
            px[i], px[i + 1], px[i + 2], px[i + 3] = c[0] * j, c[1] * j, c[2] * j, 1.0
    img.pixels = px
    img.pack()
    return img


def tex_panel(name, base, light, seed=7, w=64, h=64):
    """painted steel: a soft mottle, panel seams every 32 px, rivets at the seams' corners, a little edge wear"""
    rnd = random.Random(seed)
    img = bpy.data.images.new(name, w, h, alpha=False)
    px = [0.0] * (w * h * 4)
    for y in range(h):
        for x in range(w):
            n = noise.noise(Vector((x * 0.09, y * 0.09, seed))) * 0.6 + noise.noise(Vector((x * 0.37, y * 0.37, seed + 2))) * 0.2
            t = max(0.0, min(1.0, 0.5 + n))
            c = [base[k] * (1 - t * 0.35) + light[k] * t * 0.35 for k in range(3)]
            if x % 32 == 0 or y % 32 == 0: c = [v * 0.62 for v in c]
            if x % 32 == 1 or y % 32 == 1: c = [min(1.0, v * 1.12) for v in c]
            if (x % 32 in (4, 28)) and (y % 32 in (4, 28)): c = [v * 0.55 for v in c]
            j = 0.97 + 0.06 * rnd.random()
            i = (y * w + x) * 4
            px[i], px[i + 1], px[i + 2], px[i + 3] = c[0] * j, c[1] * j, c[2] * j, 1.0
    img.pixels = px
    img.pack()
    return img


# ---- geometry helpers --------------------------------------------------------------------------------------------------------
def bx(B, c, s, color, mi, bevel=0.3, segs=1, rot=0.0, uvmode="side", uvs=1.0):
    """a box with a rounded (2-segment) bevel"""
    before = set(B.bm.faces)  # modelsplus4: every face the call adds is the box's (the bevel rebuilds the main faces)
    ret = bmesh.ops.create_cube(B.bm, size=1.0)
    vs = ret["verts"]
    for v in vs:
        x, y, z = v.co.x * s[0], v.co.y * s[1], v.co.z * s[2]
        if rot:
            cr, sr = math.cos(rot), math.sin(rot)
            x, y = cr * x - sr * y, sr * x + cr * y
        v.co = Vector((c[0] + x, c[1] + y, c[2] + z))
    faces = list({f for v in vs for f in v.link_faces})
    if bevel > 0:
        edges = list({e for v in vs for e in v.link_edges})
        res = bmesh.ops.bevel(B.bm, geom=vs + edges, offset=min(bevel, min(s) * 0.45), segments=segs, affect="EDGES", profile=0.5)
        faces = [f for f in set(faces) | set(res.get("faces", [])) if f.is_valid]
        faces = list(set(faces) | {f for v in vs if v.is_valid for f in v.link_faces})
        faces = [f for f in B.bm.faces if f not in before]  # modelsplus4: the main faces were left untagged (white / a stale colour)
    B.tag(faces, color, mi, uvmode, uvs)
    for f in faces: f.smooth = True
    return faces


def rod(B, a, b, r, seg, color, mi, caps=False):
    """a cylinder from point a to point b (radius r); open ends unless caps (thin rods never show them)"""
    a, b = Vector(a), Vector(b)
    d = b - a
    L = d.length
    if L < 1e-6: return []
    ret = bmesh.ops.create_cone(B.bm, cap_ends=caps, cap_tris=False, segments=seg, radius1=r, radius2=r, depth=L)
    vs = ret["verts"]
    q = Vector((0, 0, 1)).rotation_difference(d.normalized())
    for v in vs:
        p = Vector((v.co.x, v.co.y, v.co.z + L / 2))
        v.co = a + q @ p
    faces = list({f for v in vs for f in v.link_faces})
    B.tag(faces, color, mi, "cyl")
    for f in faces: f.smooth = True
    return faces


def bolt(B, c, axis, r, color, mi):
    """a hex bolt head standing out along axis (unit vector)"""
    ax = Vector(axis).normalized()
    return rod(B, Vector(c), Vector(c) + ax * (r * 0.55), r, 6, color, mi, caps=True)


def torus(B, c, R, r, seg, side, color, mi, axis=(0, 0, 1)):
    ret = bmesh.ops.create_circle(B.bm, cap_ends=False, segments=side, radius=r)
    # build manually: rings of `side` verts round a circle of radius R in the plane normal to axis
    for v in ret["verts"]: B.bm.verts.remove(v)
    ax = Vector(axis).normalized()
    u = ax.orthogonal().normalized(); w = ax.cross(u)
    rings = []
    for i in range(seg):
        t = i / seg * math.tau
        cdir = u * math.cos(t) + w * math.sin(t)
        ctr = Vector(c) + cdir * R
        ring = []
        for k in range(side):
            s = k / side * math.tau
            ring.append(B.bm.verts.new(ctr + cdir * (math.cos(s) * r) + ax * (math.sin(s) * r)))
        rings.append(ring)
    faces = []
    for i in range(seg):
        A, Bn = rings[i], rings[(i + 1) % seg]
        for k in range(side):
            f = B.bm.faces.new([A[k], A[(k + 1) % side], Bn[(k + 1) % side], Bn[k]])
            f.smooth = True; faces.append(f)
    B.tag(faces, color, mi, "cyl")
    return faces


# ---- the models --------------------------------------------------------------------------------------------------------------
@model
def lib_trail_box_mp1():
    rnd = random.Random(SEEDMP + 1)
    B = Builder()
    wood = B.mat(material("trail_box_mp1_wood", tex_planks("trail_planks", hx("#5E8C56"), hx("#2E4A2C"), seed=11, boards=4)))
    mi = B.mat(material("trail_box_mp1_vc"))
    IRON, IRON_D, RED, WHITE, ROPE = hx("#4C5258"), hx("#30343A"), hx("#C8483A"), hx("#ECE8DC"), hx("#B49A68")
    # skids (bevelled, a little rounded at the ends) + the body in planks
    for x in (-6.4, 6.4):
        bx(B, (x, 0, 0.6), (1.5, 10.4, 1.2), PAL["wood_dk"], mi, bevel=0.35)
    bx(B, (0, 0, 4.4), (16.0, 9.0, 6.6), hx("#FFFFFF"), wood, bevel=0.35, segs=2, uvs=0.5)
    # the domed lid: a low barrel (half cylinder along x) over a lid frame
    bx(B, (0, 0, 7.95), (16.4, 9.4, 0.9), hx("#FFFFFF"), wood, bevel=0.25, uvs=0.5)
    ret = bmesh.ops.create_cone(B.bm, cap_ends=True, cap_tris=False, segments=10, radius1=4.6, radius2=4.6, depth=16.2)
    vs = ret["verts"]
    for v in vs:
        p = Vector((v.co.z, v.co.x, v.co.y))  # axis along x
        if p.z < 0: p.z = 0.0
        p.z *= 0.42
        v.co = Vector((p.x, p.y, p.z + 8.4))
    lf = list({f for v in vs for f in v.link_faces})
    B.tag(lf, hx("#FFFFFF"), wood, "side", 0.5)
    for f in lf: f.smooth = True
    # iron corner caps (8) and nailed strap bands (two around the body + over the lid)
    for sx in (-1, 1):
        for sy in (-1, 1):
            for z in (1.6, 7.2):
                bx(B, (sx * 7.6, sy * 4.1, z), (1.4, 1.4, 1.6), IRON, mi, bevel=0.0)
    for x in (-4.6, 4.6):
        bx(B, (x, 0, 4.4), (1.3, 9.35, 6.7), IRON_D, mi, bevel=0.15)
        for k in range(7):
            a = k / 6 * math.pi
            y, z = math.cos(a) * 4.75, math.sin(a) * 4.75 * 0.42 + 8.4
            bx(B, (x, y, z), (1.3, 0.9, 0.35), IRON_D, mi, bevel=0.0, rot=0.0)
        for z in (2.0, 6.8):
            bolt(B, (x, -4.7, z), (0, -1, 0), 0.32, hx("#7A8088"), mi)
    # rope handles on the ends
    for sx in (-1, 1):
        for y in (-2.2, 2.2):
            rod(B, (sx * 8.0, y, 5.6), (sx * 8.9, y * 0.8, 4.8), 0.35, 5, ROPE, mi)
        rod(B, (sx * 8.9, -1.8, 4.8), (sx * 8.9, 1.8, 4.8), 0.35, 6, ROPE, mi)
    # the white panel with its red cross (proud, bevelled), the hasp + padlock
    bx(B, (0, -4.62, 4.2), (6.2, 0.4, 4.6), WHITE, mi, bevel=0.2)
    bx(B, (0, -4.86, 4.2), (4.2, 0.25, 1.2), RED, mi, bevel=0.08)
    bx(B, (0, -4.86, 4.2), (1.2, 0.25, 3.6), RED, mi, bevel=0.08)
    bx(B, (0, -4.85, 7.8), (1.8, 0.4, 2.2), hx("#7A8088"), mi, bevel=0.15)
    bx(B, (0, -5.2, 6.6), (1.4, 0.7, 1.2), hx("#B89A44"), mi, bevel=0.25)
    torus(B, (0, -5.2, 7.35), 0.45, 0.14, 8, 4, hx("#8A8E94"), mi, axis=(0, 1, 0))
    B.finish("lib_trail_box_mp1", ao=0.38, top=0.25, bounce=0.1)


@model
def lib_relay_dish_mp1():
    rnd = random.Random(SEEDMP + 7)
    B = Builder()
    paint = B.mat(material("relay_dish_mp1_panel", tex_panel("relay_panel", hx("#C4C8CC"), hx("#F2F4F4"), seed=17)))
    mi = B.mat(material("relay_dish_mp1_vc"))
    ST, STD, W, RED = hx("#9AA0A6"), hx("#5E646A"), hx("#E4E6E2"), hx("#E04030")
    # the tower: four tapered legs, girts at three levels, X-braces on every face, foot plates with bolts
    base, top = 5.6, 3.8
    for sx in (-1, 1):
        for sy in (-1, 1):
            rod(B, (sx * base, sy * base, 0), (sx * top, sy * top, 18), 0.55, 5, STD, mi)
            bx(B, (sx * base, sy * base, 0.2), (2.4, 2.4, 0.4), STD, mi, bevel=0.0)
    levels = [0.6, 6.4, 12.2, 18.0]
    def half(z): return base + (top - base) * z / 18.0
    for z in levels[1:]:
        hz = half(z)
        for (a, b) in (((-1, -1), (1, -1)), ((1, -1), (1, 1)), ((1, 1), (-1, 1)), ((-1, 1), (-1, -1))):
            rod(B, (a[0] * hz, a[1] * hz, z), (b[0] * hz, b[1] * hz, z), 0.3, 4, ST, mi)
    for i in range(3):
        z0, z1 = levels[i], levels[i + 1]
        h0, h1 = half(z0), half(z1)
        for (a, b) in (((-1, -1), (1, -1)), ((1, -1), (1, 1)), ((1, 1), (-1, 1)), ((-1, 1), (-1, -1))):
            if i % 2 == 0: rod(B, (a[0] * h0, a[1] * h0, z0), (b[0] * h1, b[1] * h1, z1), 0.22, 3, ST, mi)
            else: rod(B, (b[0] * h0, b[1] * h0, z0), (a[0] * h1, a[1] * h1, z1), 0.22, 3, ST, mi)
    # a ladder up the front-left leg
    for sx in (-0.9, 0.9):
        rod(B, (-2 + sx, -base - 0.9, 0), (-2 + sx, -top - 0.9, 18), 0.16, 4, hx("#C8B040"), mi)
    for k in range(1, 7):
        z = k * 2.6
        hz = half(z)
        rod(B, (-2.9, -hz - 0.9, z), (-1.1, -hz - 0.9, z), 0.12, 4, hx("#C8B040"), mi)
    # the platform + slewing ring + yoke
    bx(B, (0, 0, 18.6), (9.2, 9.2, 1.2), STD, paint, bevel=0.3)
    torus(B, (0, 0, 19.4), 3.2, 0.5, 12, 4, hx("#4A5056"), mi)
    B.cyl((0, 0, 19.2), 2.8, 2.6, 3.2, 10, ST, paint)
    for sx in (-1, 1):
        bx(B, (sx * 3.2, 0, 23.2), (0.9, 2.6, 6.0), ST, paint, bevel=0.25)
    rod(B, (-3.8, 0, 25.4), (3.8, 0, 25.4), 0.7, 10, STD, mi)
    # the bowl: a ribbed paraboloid tilted 50 deg up to the north, a rim torus, the back truss
    bm = B.bm
    SEG, RN = 16, 4
    tilt = math.radians(50)
    Rr = 14.0
    def P(r, a, off=0.0):
        x, y = math.cos(a) * r, math.sin(a) * r
        z = (r * r) / 40.0 - off
        y2 = y * math.cos(tilt) - z * math.sin(tilt)
        z2 = y * math.sin(tilt) + z * math.cos(tilt)
        return Vector((x, y2 + 2, z2 + 27))
    def shell(off, flip, col):
        rings = [[bm.verts.new(P(Rr * max(0.001, k / RN), s / SEG * math.tau, off)) for s in range(SEG)] for k in range(RN + 1)]
        fs = []
        for k in range(RN):
            for s in range(SEG):
                q = [rings[k][s], rings[k + 1][s], rings[k + 1][(s + 1) % SEG], rings[k][(s + 1) % SEG]]
                if flip: q.reverse()
                f = bm.faces.new(q); f.smooth = True; fs.append(f)
        B.tag(fs, col, paint, "side", 0.6)
        return rings
    shell(0.0, False, W)
    shell(0.6, True, hx("#B8BCBA"))
    # the rim (a torus following the bowl's lip)
    lip = [P(Rr, s / 16 * math.tau, 0.3) for s in range(16)]
    for s in range(16):
        rod(B, lip[s], lip[(s + 1) % 16], 0.45, 4, hx("#C8CCC8"), mi)
    # ribs on the back + a truss to the yoke
    hub = P(0.001, 0, 0.6)
    for s in range(6):
        a = s / 6 * math.tau
        rod(B, P(2.5, a, 0.9), P(Rr - 0.5, a, 0.9), 0.28, 3, STD, mi)
        if s % 2 == 0: rod(B, P(Rr * 0.6, a, 0.9), Vector((0, 0, 25.4)), 0.3, 4, STD, mi)
    rod(B, hub, Vector((0, 0, 25.4)), 0.9, 8, STD, mi)
    # the feed: a quad-pod of struts from the rim to the horn
    feed = P(0.001, 0, -10.0)
    for s in range(4):
        a = s / 4 * math.tau + math.pi / 4
        rod(B, P(Rr * 0.92, a, 0.1), feed, 0.22, 4, STD, mi)
    rod(B, feed, feed + (feed - hub).normalized() * -2.2, 1.0, 8, hx("#3A3E44"), mi)
    B.cyl((feed.x, feed.y, feed.z - 0.2), 1.4, 0.7, 1.4, 8, hx("#2E3236"), mi)
    # the beacon (lens + cage) on the yoke, a cable down a leg
    B.cyl((0, -2.6, 26.2), 0.7, 0.7, 0.4, 8, STD, mi)
    B.blob((0, -2.6, 26.4), (0.75, 0.75, 0.85), 1, 1.0, RED, mi, rnd, amp=0.03, flat_bottom=False)
    rod(B, (5.9, -5.9, 0.3), (top + 0.4, -top - 0.4, 18), 0.35, 5, hx("#2A2A2A"), mi)
    B.finish("lib_relay_dish_mp1", ao=0.3, top=0.25, bounce=0.1)


@model
def lib_relay_rack_mp1():
    B = Builder()
    paint = B.mat(material("relay_rack_mp1_panel", tex_panel("rack_panel", hx("#A4ACB4"), hx("#D8DEE2"), seed=23)))
    mi = B.mat(material("relay_rack_mp1_vc"))
    D, DD, SC1, SC2 = hx("#3E444A"), hx("#25292D"), hx("#7CE0B0"), hx("#F0C860")
    # plinth, cabinet, top cap, side handles
    bx(B, (0, 0, 0.6), (13.2, 7.4, 1.2), DD, mi, bevel=0.2)
    bx(B, (0, 0, 11.6), (14, 8, 21), hx("#FFFFFF"), paint, bevel=0.5, segs=2, uvs=0.5)
    bx(B, (0, 0, 22.5), (14.8, 8.8, 1.2), D, mi, bevel=0.35)
    for sx in (-1, 1):
        for z in (12.0,):
            rod(B, (sx * 7.0, -2.2, z), (sx * 7.9, -2.2, z), 0.25, 4, hx("#A8ACB0"), mi)
            rod(B, (sx * 7.0, 2.2, z), (sx * 7.9, 2.2, z), 0.25, 4, hx("#A8ACB0"), mi)
            rod(B, (sx * 7.9, -2.2, z), (sx * 7.9, 2.2, z), 0.25, 4, hx("#A8ACB0"), mi)
    # the door frame + hinges on the front (-y)
    for x in (-6.4, 6.4):
        bx(B, (x, -4.1, 11.6), (0.8, 0.5, 20.0), D, mi, bevel=0.0)
    for z in (1.9, 21.3):
        bx(B, (0, -4.1, z), (13.6, 0.5, 0.8), D, mi, bevel=0.0)
    for z in (4.0, 19.0):
        rod(B, (-6.9, -4.3, z - 1.0), (-6.9, -4.3, z + 1.0), 0.35, 4, hx("#8A9096"), mi)
    # two screens in bezels (lit faces), a trace on each (lighter strokes)
    for x, col in ((-3.2, SC1), (3.2, SC2)):
        bx(B, (x, -4.25, 16.6), (6.0, 0.5, 4.6), DD, mi, bevel=0.2)
        bx(B, (x, -4.45, 16.6), (5.0, 0.2, 3.6), col, mi, bevel=0.0)
        for k in range(2):
            bx(B, (x - 1.8 + k * 1.2, -4.58, 16.2 + (0.6 if k % 2 else -0.3)), (0.9, 0.08, 0.25), hx("#FFFFFF"), mi, bevel=0.0)
    # dial gauges (bezel + face + needle) and toggle rows
    for i in range(3):
        x = -4.0 + i * 4.0
        B.cyl((x, -4.15, 12.2), 1.1, 1.1, 0.5, 8, hx("#30363A"), mi, rot=(math.pi / 2, 0))
        B.cyl((x, -4.45, 12.2), 0.85, 0.85, 0.2, 6, hx("#E8E4D4"), mi, rot=(math.pi / 2, 0))
        bx(B, (x + 0.2, -4.62, 12.4), (0.12, 0.06, 0.8), hx("#C83A2A"), mi, bevel=0.0, rot=0.0)
    for i in range(5):
        x = -4.8 + i * 2.4
        bx(B, (x, -4.25, 9.0), (1.2, 0.4, 1.0), DD, mi, bevel=0.0)
        rod(B, (x, -4.45, 9.0), (x, -5.2, 9.6 if i % 2 else 8.4), 0.14, 3, hx("#D0D2D4"), mi)
    # a patch panel with jacks and two looping cables
    bx(B, (0, -4.25, 6.0), (11.6, 0.4, 2.0), D, mi, bevel=0.0)
    for i in range(4):
        B.cyl((-4.5 + i * 3.0, -4.45, 6.0), 0.25, 0.25, 0.2, 4, hx("#101214"), mi, rot=(math.pi / 2, 0))
    for a, b, col in ((-4.5, 1.5, hx("#D84A2A")),):
        pts = [Vector((a, -4.6, 6.0)), Vector((a, -5.6, 4.6)), Vector(((a + b) / 2, -6.0, 3.6)), Vector((b, -5.6, 4.6)), Vector((b, -4.6, 6.0))]
        for k in range(len(pts) - 1): rod(B, pts[k], pts[k + 1], 0.2, 4, col, mi)
    # the vent grille (slats) and kick plate
    bx(B, (0, -4.15, 3.4), (11.6, 0.3, 2.8), DD, mi, bevel=0.0)
    for i in range(3):
        bx(B, (0, -4.35, 2.5 + i * 0.85), (11.0, 0.35, 0.22), hx("#525A60"), mi, bevel=0.0)
    # the cable bundle into the top (three cables bending over the back)
    for i, col in enumerate((hx("#26282A"), hx("#3A2A22"))):
        x = 4.0 + i * 1.1
        rod(B, (x, 3.0, 0.0), (x, 3.6, 18.0), 0.5, 4, col, mi)
        rod(B, (x, 3.6, 18.0), (x, 2.4, 23.4), 0.5, 4, col, mi)
        rod(B, (x, 2.4, 23.4), (x, 1.0, 23.4), 0.5, 4, col, mi)
    B.finish("lib_relay_rack_mp1", ao=0.3, top=0.2, bounce=0.1)


# ---- run -------------------------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_mp1.py", "seed": SEEDMP,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_mp1_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
