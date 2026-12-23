# COLOSSEUM+ asset library (CPLUS-POLISH round 4, 2026-12-23, tag "-- cpol4"): ORIGINAL pieces for the Colosseum+ look / feel
# leftovers - built headless from code (no disc data, no reference image; seeded):
#   * lib_cpol4_cliff_stair   SALTWIND ISLES: THE CLIFF PATH's STAIR, beach (h 3) -> headland (h 24), 48 x 48 u - a timber stair
#                             of 12 real steps (two-board treads with a nosing, dark risers), closed stringers, a dressed-stone
#                             base under it (coursed blocks down into the water each side), newel and rail POSTS with ROPE
#                             RAILS sagging between them, lashings at the posts
#   * lib_cpol4_knoll_stair   SALTWIND ISLES: the headland (h 24) -> the lighthouse knoll (h 48), 32 x 32 u, 13 steps, same build
#   * lib_cpol4_net_shed      SALTWIND ISLES: the keeper's NET SHED on the headland - silvered board walls on a stone plinth, a
#                             rust shingle roof with gables, painted trim, open double doors onto a dark interior with a net heap,
#                             a shuttered window, a net hung under the eave with floats, a life ring, a stovepipe, a net DRYING
#                             RACK (trestles, a pole, a net draped over it), lobster pots and a barrel (reads light, not a box)
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y = the field's south (f 0).
# A stair's LOW end is at -Y (south), its foot at Z 0 (the model stands at the low tier's height).
# Run headless (TEMP / TMP / BLENDER_USER_* in a kit on D:):
#   blender -b --factory-startup --python make_library_models_cpol4.py -- <outdir> [name,name,...]
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])
MODELS.clear()
from mathutils import Euler
SEED = 2304

TIMBER, TIMBER_DK, TIMBER_LT = hx("#8E6E4E"), hx("#5C4632"), hx("#A8865E")
RISER = hx("#4E3C2C")
ROPE, ROPE_DK = hx("#CBB07A"), hx("#9A8256")
STONE = hx("#C8BCA6")
WALL = hx("#C2B8A4")
TRIM, TEAL, TEAL_DK = hx("#E8E2D4"), hx("#4E8296"), hx("#36606E")
ROOF = hx("#B4684A")
RED, WHITE, YEL = hx("#C0402E"), hx("#EEEAE0"), hx("#D8B040")
DARK = hx("#3E362E")


# ---- textures (64 x 64, procedural) -------------------------------------------------------------------------------------
def tex_px(name, fn, w=64, h=64):
    img = bpy.data.images.new(name, w, h, alpha=False)
    px = [0.0] * (w * h * 4)
    for y in range(h):
        for x in range(w):
            c = fn(x, y)
            i = (y * w + x) * 4
            px[i], px[i + 1], px[i + 2], px[i + 3] = c[0], c[1], c[2], 1.0
    img.pixels = px
    img.pack()
    return img


def tex_masonry(name, seed=5):
    rnd = random.Random(seed)
    jit = {}
    def f(x, y):
        row = y // 8
        off = 8 if row % 2 else 0
        bx = (x + off) // 16
        if (x + off) % 16 == 0 or y % 8 == 0: return (0.62, 0.6, 0.56)          # mortar (pale)
        k = jit.setdefault((row, bx % 4), 0.8 + 0.22 * rnd.random())
        n = 0.94 + 0.08 * noise.noise(Vector((x * 0.3, y * 0.3, seed)))
        e = 0.86 if (y % 8 == 7 or (x + off) % 16 == 15) else 1.0                # the block's lower / right arris in shade
        return (k * n * e, k * n * e * 0.97, k * n * e * 0.92)
    return tex_px(name, f)


def tex_boards(name, seed=6):
    rnd = random.Random(seed)
    tone = [0.86 + 0.16 * rnd.random() for _ in range(8)]
    def f(x, y):
        p = x // 8
        if x % 8 == 0: return (0.42, 0.4, 0.37)                                   # the gap between boards
        g = 0.93 + 0.07 * noise.noise(Vector((x * 0.9, y * 0.08, seed + p)))      # grain along the board
        k = tone[p] * g
        if x % 8 == 7: k *= 0.88
        return (k, k * 0.98, k * 0.94)
    return tex_px(name, f)


def tex_shingles(name, seed=7):
    rnd = random.Random(seed)
    tone = {}
    def f(x, y):
        row = y // 8
        off = 5 if row % 2 else 0
        t = (x + off) // 10
        if y % 8 == 0: return (0.45, 0.4, 0.38)                                    # the course's shadow line
        if (x + off) % 10 == 0: return (0.6, 0.55, 0.5)
        k = tone.setdefault((row, t % 7), 0.82 + 0.24 * rnd.random())
        k *= 0.9 + 0.1 * (y % 8) / 7
        return (k, k * 0.96, k * 0.92)
    return tex_px(name, f)


def tex_net(name, seed=8):
    def f(x, y):
        if (x + y) % 6 == 0 or (x - y) % 6 == 0: return (0.92, 0.86, 0.66)         # the cords
        return (0.36, 0.38, 0.28)
    return tex_px(name, f)


# ---- helpers -------------------------------------------------------------------------------------------------------------
def bar(B, a, b, w, color, mi, h=None, smooth=True):
    a, b = Vector(a), Vector(b)
    d = b - a
    if d.length < 1e-4: return []
    faces = B.box((0, 0, 0), (w, h or w, d.length), color, mi)
    q = Vector((0, 0, 1)).rotation_difference(d.normalized())
    mid = (a + b) / 2
    for v in {v for f in faces for v in f.verts}: v.co = q @ v.co + mid
    if smooth:
        for f in faces: f.smooth = True
    return faces


def boxf(B, c, s, color, mi, drop=("-z",), uvmode="side", uvs=1.0):
    faces = B.box(c, s, color, mi, uvmode=uvmode, uvs=uvs)
    gone = []
    for f in faces:
        n = f.calc_center_median() - Vector(c)
        for d in drop:
            ax = "xyz".index(d[1]); sg = 1 if d[0] == "+" else -1
            if n[ax] * sg > s[ax] * 0.49: gone.append(f); break
    if gone: bmesh.ops.delete(B.bm, geom=gone, context="FACES")
    return [f for f in faces if f.is_valid]


def rbox(B, c, s, color, mi, r=0.4, seg=1, rz=0.0):
    bm = B.bm
    f0, v0 = set(bm.faces), set(bm.verts)
    ret = bmesh.ops.create_cube(bm, size=1.0)
    vs = ret["verts"]
    for v in vs: v.co = Vector((v.co.x * s[0], v.co.y * s[1], v.co.z * s[2]))
    edges = list({e for v in vs for e in v.link_edges})
    bmesh.ops.bevel(bm, geom=vs + edges, offset=min(r, min(s) * 0.45), segments=seg, affect="EDGES", profile=0.5)
    faces = [f for f in bm.faces if f not in f0]
    M = Euler((0, 0, rz)).to_matrix()
    for v in [v for v in bm.verts if v not in v0]: v.co = M @ v.co + Vector(c)
    B.tag(faces, color, mi, "side")
    for f in faces: f.smooth = True
    return faces


def prism(B, pts, a0, a1, axis, color, mi, uvmode="side", uvs=1.0, caps=True):
    """a polygon in the plane across `axis` ("x": pts are (y, z); "y": pts are (x, z)) extruded from a0 to a1 along it"""
    bm = B.bm
    f0 = set(bm.faces)
    def P(p, a): return (a, p[0], p[1]) if axis == "x" else (p[0], a, p[1])
    A = [bm.verts.new(P(p, a0)) for p in pts]
    C = [bm.verts.new(P(p, a1)) for p in pts]
    if caps:
        bm.faces.new(A); bm.faces.new(list(reversed(C)))
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new([A[i], A[j], C[j], C[i]])
    faces = [f for f in bm.faces if f not in f0]
    bmesh.ops.recalc_face_normals(bm, faces=faces)
    B.tag(faces, color, mi, uvmode, uvs)
    return faces


def ball(B, c, r, color, mi, sub=1):
    f0 = set(B.bm.faces)
    ret = bmesh.ops.create_icosphere(B.bm, subdivisions=sub, radius=r)
    for v in ret["verts"]: v.co = v.co + Vector(c)
    faces = [f for f in B.bm.faces if f not in f0]
    B.tag(faces, color, mi)
    for f in faces: f.smooth = True
    return faces


def rope(B, a, b, sag, r, color, mi, n=4):
    a, b = Vector(a), Vector(b)
    prev = a
    for k in range(1, n + 1):
        t = k / n
        p = a.lerp(b, t) - Vector((0, 0, sag * 4 * t * (1 - t)))
        bar(B, tuple(prev), tuple(p), r, color, mi)
        prev = p


# ---- the stairs ----------------------------------------------------------------------------------------------------------
def stair(name, W, L, rise, n, base_z):
    B = Builder()
    mi = B.mat(material(name + "_vc"))
    ms = B.mat(material(name + "_stone", tex_masonry(name + "_masonry")))
    t = L / n
    y0 = -L / 2
    def walk(y): return rise * (y - y0) / L
    # the dressed-stone BASE under the treads: its sides coursed blocks, from below the water / ground up to the treads'
    # underside, the low end's face too (the top is hidden by the stair)
    prof = [(y0, base_z), (L / 2, base_z), (L / 2, rise - 1.6), (y0 + t * 0.5, -0.2), (y0, -0.2)]
    prism(B, prof, -W / 2 + 0.3, W / 2 - 0.3, "x", STONE, ms, "side", 0.5)
    # the closed STRINGERS each side, a cap board on each
    for s in (-1, 1):
        x = s * (W / 2 - 0.9)
        prism(B, [(y0 - 0.4, -0.2), (y0 - 0.4, 2.4), (L / 2, rise + 1.4), (L / 2, rise - 2.4)], x - 0.9, x + 0.9, "x", TIMBER_DK, mi)
        bar(B, (x, y0 - 0.4, 2.6), (x, L / 2, rise + 1.6), 2.2, TIMBER, mi, h=0.5, smooth=False)
    # the STEPS: each a two-board tread with a nosing over a dark riser
    for k in range(n):
        ya = y0 + k * t
        top = rise * (k + 0.5) / n + 0.35
        rz = top - (rise * (k - 0.5) / n + 0.35 if k > 0 else 0.0)
        # riser (its front only: the tread above and the base hide the rest)
        B.quad([(-W / 2 + 1.8, ya + 0.1, top - 0.7 - rz), (W / 2 - 1.8, ya + 0.1, top - 0.7 - rz), (W / 2 - 1.8, ya + 0.1, top - 0.7), (-W / 2 + 1.8, ya + 0.1, top - 0.7)], RISER, mi)
        d = t + 0.4
        boxf(B, (0, ya - 0.4 + d / 2, top - 0.35), (W - 3.6, d, 0.7), TIMBER_LT if k % 3 == 0 else (TIMBER if k % 3 == 1 else hx("#9A7A56")), mi, drop=("-z", "+y"))
        # the seam between the tread's two boards
        ym = ya - 0.4 + d / 2
        B.quad([(-W / 2 + 1.8, ym - 0.12, top + 0.02), (W / 2 - 1.8, ym - 0.12, top + 0.02), (W / 2 - 1.8, ym + 0.12, top + 0.02), (-W / 2 + 1.8, ym + 0.12, top + 0.02)], TIMBER_DK, mi)
    # POSTS (newels at the foot and the head, rail posts between) with ROPE RAILS sagging between their tops, lashings
    k_posts = [0, n // 3, 2 * n // 3, n - 1]
    for s in (-1, 1):
        x = s * (W / 2 - 0.9)
        tops = []
        for i, k in enumerate(k_posts):
            y = y0 + (k + 0.5) * t
            gz = walk(y) + 1.0
            big = i in (0, len(k_posts) - 1)
            w = 1.7 if big else 1.2
            hgt = 10.5 if big else 9.5
            boxf(B, (x, y, gz + hgt / 2 - 1.0), (w, w, hgt), TIMBER_DK if big else TIMBER, mi)
            rbox(B, (x, y, gz + hgt - 0.6), (w + 0.5, w + 0.5, 0.9), TIMBER_LT, mi, r=0.3)
            bar(B, (x - w * 0.6, y, gz + hgt - 2.6), (x + w * 0.6, y, gz + hgt - 2.6), 0.7, ROPE_DK, mi, h=w + 0.3)   # the lashing
            tops.append((x, y, gz + hgt - 2.6))
        for a, b in zip(tops, tops[1:]):
            rope(B, a, b, 1.1, 0.42, ROPE, mi, n=3)
            rope(B, (a[0], a[1], a[2] - 4.0), (b[0], b[1], b[2] - 4.0), 0.7, 0.34, ROPE_DK, mi, n=2)   # a lower rope
    B.finish(name, ao=0.35)


@model
def lib_cpol4_cliff_stair(): stair("lib_cpol4_cliff_stair", 48.0, 48.0, 21.0, 12, -3.6)


@model
def lib_cpol4_knoll_stair(): stair("lib_cpol4_knoll_stair", 32.0, 32.0, 24.0, 13, -1.6)


# ---- the net shed --------------------------------------------------------------------------------------------------------
@model
def lib_cpol4_net_shed():
    rnd = random.Random(SEED)
    B = Builder()
    mi = B.mat(material("cp4_shed_vc"))
    mb = B.mat(material("cp4_shed_boards", tex_boards("cp4_boards")))
    mr = B.mat(material("cp4_shed_roof", tex_shingles("cp4_shingles")))
    mn = B.mat(material("cp4_shed_net", tex_net("cp4_net")))
    X0, X1, Y0, Y1, EAVE = -17.0, 9.0, -9.0, 9.0, 14.0
    T = 0.8
    # the stone PLINTH, the floor
    boxf(B, ((X0 + X1) / 2, 0, 0.4), (X1 - X0 + 1.0, Y1 - Y0 + 1.0, 1.2), STONE, mi)
    B.quad([(X0 + T, Y0 + T, 1.02), (X1 - T, Y0 + T, 1.02), (X1 - T, Y1 - T, 1.02), (X0 + T, Y1 - T, 1.02)], hx("#6A5E50"), mi)
    # the WALLS (silvered boards): the back, the two ends, the front round the doorway (x -10 .. -1, 12 high)
    DX0, DX1, DH = -10.0, -1.0, 11.5
    boxf(B, ((X0 + X1) / 2, Y1 - T / 2, EAVE / 2 + 0.5), (X1 - X0, T, EAVE - 1.0), WALL, mb, uvs=0.5)
    for x in (X0 + T / 2, X1 - T / 2):
        boxf(B, (x, 0, EAVE / 2 + 0.5), (T, Y1 - Y0 - 2 * T, EAVE - 1.0), WALL, mb, uvs=0.5)
    boxf(B, ((X0 + DX0) / 2, Y0 + T / 2, EAVE / 2 + 0.5), (DX0 - X0, T, EAVE - 1.0), WALL, mb, uvs=0.5)
    boxf(B, ((DX1 + X1) / 2, Y0 + T / 2, EAVE / 2 + 0.5), (X1 - DX1, T, EAVE - 1.0), WALL, mb, uvs=0.5)
    boxf(B, ((DX0 + DX1) / 2, Y0 + T / 2, (DH + 1 + EAVE) / 2), (DX1 - DX0, T, EAVE - DH - 1), WALL, mb, uvs=0.5)
    # the dark INTERIOR seen through the doorway: the back wall's inside in shadow, a heap of nets, a hanging lamp
    B.quad([(X1 - T - 0.1, Y1 - T - 0.05, 1.0), (X1 - T - 0.1, Y1 - T - 0.05, EAVE), (X0 + T + 0.1, Y1 - T - 0.05, EAVE), (X0 + T + 0.1, Y1 - T - 0.05, 1.0)], DARK, mi)
    for x in (X0 + T + 0.05, X1 - T - 0.05):
        q = [(x, Y0 + T, 1.0), (x, Y1 - T, 1.0), (x, Y1 - T, EAVE), (x, Y0 + T, EAVE)]
        B.quad(q if x < 0 else q[::-1], hx("#4A4036"), mi)
    B.blob((-6.0, 4.0, 1.0), (4.5, 3.2, 2.4), 1, 1.0, hx("#4A5A3A"), mi, rnd, amp=0.25)
    B.blob((-2.0, 5.0, 1.0), (2.6, 2.2, 1.6), 1, 1.0, hx("#6A5A3E"), mi, rnd, amp=0.2)
    # TRIM (painted): corner boards, the door frame, fascias along the eaves and the gables
    for x, y in ((X0, Y0), (X1, Y0), (X0, Y1), (X1, Y1)):
        bar(B, (x, y, 1.0), (x, y, EAVE), 1.1, TRIM, mi)
    for x in (DX0 - 0.4, DX1 + 0.4):
        bar(B, (x, Y0 - 0.2, 1.0), (x, Y0 - 0.2, DH + 1.0), 0.9, TRIM, mi, h=1.0)
    bar(B, (DX0 - 1.0, Y0 - 0.2, DH + 1.4), (DX1 + 1.0, Y0 - 0.2, DH + 1.4), 0.9, TRIM, mi, h=1.0)
    # the open DOORS (teal ledged boards), swung out against the front
    for hx_, sgn in ((DX0, -1), (DX1, 1)):
        L = (DX1 - DX0) / 2 - 0.3
        a = math.radians(160 if sgn < 0 else 20)
        cx, cy = hx_ + math.cos(a) * L / 2 * (1 if sgn > 0 else 1), Y0 - 0.6 - math.sin(math.radians(20)) * L / 2
        cx = hx_ + sgn * math.cos(math.radians(20)) * L / 2
        rot = math.radians(-20) * sgn
        B.box((cx, cy, 0.9 + DH / 2), (L, 0.6, DH - 0.4), TEAL, mi, rot=rot)
    # the WINDOW on the front (x 2..7), its frame, an open shutter
    WX0, WX1, WZ0, WZ1 = 2.0, 7.0, 6.0, 11.0
    B.quad([(WX0, Y0 - 0.05, WZ0), (WX1, Y0 - 0.05, WZ0), (WX1, Y0 - 0.05, WZ1), (WX0, Y0 - 0.05, WZ1)], hx("#34464E"), mi)
    for x in (WX0 - 0.3, WX1 + 0.3, (WX0 + WX1) / 2):
        bar(B, (x, Y0 - 0.3, WZ0 - 0.6), (x, Y0 - 0.3, WZ1 + 0.6), 0.6 if x != (WX0 + WX1) / 2 else 0.3, TRIM, mi)
    for z in (WZ0 - 0.3, WZ1 + 0.3):
        bar(B, (WX0 - 0.6, Y0 - 0.3, z), (WX1 + 0.6, Y0 - 0.3, z), 0.6, TRIM, mi)
    boxf(B, (WX1 + 3.0, Y0 - 0.35, (WZ0 + WZ1) / 2), (4.6, 0.5, WZ1 - WZ0 + 0.4), TEAL, mi, drop=("+y",))
    # the ROOF: two shingled slopes (ridge along X), overhangs, a ridge cap, fascias; the GABLES in boards
    RIDGE = EAVE + (Y1 + 1.6) * math.tan(math.radians(34))
    OV = 1.6
    for s in (-1, 1):
        ye = s * (Y1 + OV)
        prism(B, [(ye, EAVE - 0.6), (0, RIDGE), (0, RIDGE + 0.8), (ye, EAVE + 0.2)], X0 - OV, X1 + OV, "x", ROOF, mr, "side", 0.5)
        bar(B, (X0 - OV, ye - s * 0.1, EAVE - 0.2), (X1 + OV, ye - s * 0.1, EAVE - 0.2), 0.7, TRIM, mi, h=1.0)
    bar(B, (X0 - OV - 0.2, 0, RIDGE + 0.9), (X1 + OV + 0.2, 0, RIDGE + 0.9), 1.3, hx("#7A4636"), mi)
    for x in (X0 + T / 2, X1 - T / 2):
        prism(B, [(Y0 + 0.4, EAVE), (Y1 - 0.4, EAVE), (0, RIDGE - 0.2)], x - T / 2, x + T / 2, "x", WALL, mb, "side", 0.5)
        for s in (-1, 1):   # the barge boards
            bar(B, (x + (-0.5 if x < 0 else 0.5), s * (Y1 + OV), EAVE - 0.1), (x + (-0.5 if x < 0 else 0.5), 0, RIDGE + 0.5), 0.5, TRIM, mi, h=1.0)
    # the STOVEPIPE
    cy = B.cyl((-12.0, 4.5, EAVE + 2.0), 0.7, 0.7, RIDGE - EAVE + 2.5, 8, hx("#3A3634"), mi, cap=False)
    for f in cy: f.smooth = True
    cy = B.cyl((-12.0, 4.5, RIDGE + 4.4), 1.3, 0.4, 0.9, 8, hx("#3A3634"), mi)
    for f in cy: f.smooth = True
    # a NET hung under the eave over the front's right part, FLOATS along its head rope; a LIFE RING on the left wall
    nx0, nx1 = -0.4, 8.4
    cols, rows = 6, 4
    V = []
    for r in range(rows + 1):
        v = r / rows
        row = []
        for c in range(cols + 1):
            u = c / cols
            x = nx0 + (nx1 - nx0) * u
            z = EAVE - 0.8 - v * (6.0 + 1.6 * math.sin(u * math.pi * 2.0 + 0.6)) - (0.9 * math.sin(u * math.pi) if r == 0 else 0)
            y = Y0 - 1.0 - 0.5 * math.sin(u * math.pi * 3) * v
            row.append(B.bm.verts.new((x, y, z)))
        V.append(row)
    for r in range(rows):
        for c in range(cols):
            for q in ([V[r][c], V[r][c + 1], V[r + 1][c + 1], V[r + 1][c]],):
                f = B.bm.faces.new(q); B.tag([f], (1, 1, 1, 1), mn, "side", 0.25); f.smooth = True
    # (its back: the same sheet's other side, so it reads from behind the eave too)
    V2 = [[B.bm.verts.new(v.co + Vector((0, 0.12, 0))) for v in row] for row in V]
    for r in range(rows):
        for c in range(cols):
            f = B.bm.faces.new([V2[r][c], V2[r + 1][c], V2[r + 1][c + 1], V2[r][c + 1]]); B.tag([f], (0.8, 0.8, 0.8, 1), mn, "side", 0.25); f.smooth = True
    for k in range(6):
        u = (k + 0.5) / 6
        x = nx0 + (nx1 - nx0) * u
        z = EAVE - 0.8 - 0.9 * math.sin(u * math.pi)
        ball(B, (x, Y0 - 1.4, z), 0.75, (RED, WHITE, YEL)[k % 3], mi)
    lx, lz = -14.0, 7.5
    prev = None
    for k in range(9):
        a = k / 8 * math.tau
        p = (lx + math.cos(a) * 1.9, Y0 - 0.9, lz + math.sin(a) * 1.9)
        if prev: bar(B, prev, p, 0.75, RED if k % 2 else WHITE, mi)
        prev = p
    # the net DRYING RACK east of the shed: two trestles, a pole, a net draped over it both ways
    for x in (11.0, 19.5):
        for s in (-1, 1):
            bar(B, (x, s * 4.2, 0.0), (x, 0, 9.4), 0.7, TIMBER, mi)
        bar(B, (x, -2.6, 3.2), (x, 2.6, 3.2), 0.5, TIMBER_DK, mi)
    bar(B, (10.0, 0, 9.6), (20.6, 0, 9.6), 0.7, TIMBER_LT, mi)
    for s in (-1, 1):
        cols = 5
        A, Cc = [], []
        for c in range(cols + 1):
            x = 10.6 + 9.4 * c / cols
            sag = 0.6 * math.sin(c / cols * math.pi)
            A.append(B.bm.verts.new((x, s * 0.4, 9.4 - sag)))
            Cc.append(B.bm.verts.new((x, s * 3.6, 2.2 + 0.8 * math.sin(c * 1.7))))
        for c in range(cols):
            q = [A[c], A[c + 1], Cc[c + 1], Cc[c]]
            f = B.bm.faces.new(q if s > 0 else q[::-1]); B.tag([f], (1, 1, 1, 1), mn, "side", 0.25)
            q2 = [B.bm.verts.new(v.co + Vector((0, -s * 0.1, 0))) for v in q]
            f2 = B.bm.faces.new(q2[::-1] if s > 0 else q2); B.tag([f2], (0.8, 0.8, 0.8, 1), mn, "side", 0.25)
    # LOBSTER POTS stacked at the front-left corner, a BARREL by the right, a coil of rope
    for (x, y, z) in ((-15.2, -11.6, 0.0), (-11.6, -11.8, 0.0), (-13.4, -11.6, 2.4)):
        rbox(B, (x, y, z + 1.1), (3.2, 2.4, 2.2), hx("#8A7452"), mi, r=0.35)
        B.quad([(x - 1.2, y - 1.25, z + 0.5), (x + 1.2, y - 1.25, z + 0.5), (x + 1.2, y - 1.25, z + 1.9), (x - 1.2, y - 1.25, z + 1.9)], hx("#4E4030"), mi)   # its mesh end
    cyb = B.cyl((7.0, -11.6, 0.0), 1.7, 1.7, 4.2, 10, hx("#7A5A3C"), mi, cap=True)
    for f in cyb: f.smooth = True
    for z in (0.8, 3.4):
        h = B.cyl((7.0, -11.6, z), 1.78, 1.78, 0.35, 10, hx("#3E3A36"), mi, cap=False)
        for f in h: f.smooth = True
    c = B.cyl((3.6, -11.4, 0.0), 1.6, 1.4, 0.9, 10, ROPE, mi)
    for f in c: f.smooth = True
    B.finish("lib_cpol4_net_shed", ao=0.35)


# ---- run ---
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_cpol4.py", "seed": SEED,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_cpol4_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
