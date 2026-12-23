# COLOSSEUM+ asset library (JUMP round 1, 2026-12-22): ORIGINAL models for WES's JUMP AREAS (plus/jump, COLOSSEUM_PLUS.md 42).
# Every piece's TOP is a walkable jump surface whose height and footprint match its collider exactly (plus/jump/JumpBlocks
# on the roads: a pillar = a circle of radius R, a block = an axis-aligned box), so the model must not grow past it:
#   * lib_j1_pillar_18 / _36 / _54   a weathered sandstone RUNNING PILLAR, radius 12 at the top (a slight batter to 12.8
#                                    at the foot), a flat capstone with an OCHRE-PAINTED RIM band and white chevrons - the
#                                    runners' "jump here" mark - rubble round the foot
#   * lib_j1_lookout_72              the RUNNERS' LOOKOUT: a broad column (radius 22) with a slab top, the ochre rim, a
#                                    pennant pole (a red-and-ochre runner's flag), a little stone cairn
#   * lib_j1_step_22                 a cut-stone STEP BLOCK 32 x 32 x 22 (ochre rim marks on its top edge)
#   * lib_j1_abut_40                 a BRIDGE ABUTMENT 40 x 40 x 40 of dressed stone with a BROKEN TIMBER FOOTBRIDGE stub
#                                    hanging off its +Y side (the gap side): two stringers and three snapped planks
#   * lib_j1_pier_40                 an AQUEDUCT PIER 40 x 60 x 40 (old ruin: a channel along the top, arch springers on
#                                    both long faces, moss in the joints)
#   * lib_j1_marker                  a TAKE-OFF MARKER: a short stake with an ochre band and a white chevron pennant
#   * lib_j1_planks                  BROKEN PLANKS: two snapped stringers and planks hanging into a gap (decor at an edge)
# No disc data, no game art: every shape and texture is generated here (seeded). Origin = the ground under the piece's
# middle; f 0 = the piece's -Y face toward the field camera (south). 1 BU = 1 field unit (Wes ~13.4 u tall in the field).
# Run headless:
#   tools/colosseum_plus/run_blender.ps1 -Scratch <kit>/blender -Script <this> -Out src/colosseum/plus/data/models
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models_mp1.py"), encoding="utf-8").read()
exec(_src.split(chr(10) + "# ---- the models ---")[0])   # the base library's helpers + mp1's (bx, rod, bolt, torus, tex_planks, tex_panel)
MODELS.clear()
SEEDJ = 4242

OCHRE, OCHRE_DK, WHITE = hx("#D8963A"), hx("#A86A24"), hx("#F2EEE4")
SAND_A, SAND_B, SAND_C = hx("#EAD3AA"), hx("#DDBF92"), hx("#CFAE80")   # jump2: a lighter stone (the pillars read too dark at dusk)


def stone_mats(B, name, seed, bands=None):
    img = tex_strata(name + "_strata", bands or [SAND_A, SAND_B, SAND_C, SAND_B], w=32, h=32, seed=seed % 97)
    return B.mat(material(name + "_stone", img))


def ring_band(B, r, z0, z1, seg, color, mi):
    """a painted band round a column: a short cylinder 0.15 u proud of the stone"""
    return B.cyl((0, 0, z0), r + 0.15, r + 0.15, z1 - z0, seg, color, mi, cap=False)


def chevrons(B, r, z, n, mi, rnd):
    """white chevron paint marks on the column's face just under the rim (thin quads, 0.2 u proud)"""
    for k in range(n):
        a = (k + 0.5) / n * math.tau + rnd.uniform(-0.1, 0.1)
        cx, cy = math.cos(a) * (r + 0.22), math.sin(a) * (r + 0.22)
        tx, ty = -math.sin(a), math.cos(a)
        for side in (-1, 1):
            p0 = (cx, cy, z)
            p1 = (cx + tx * 2.2 * side, cy + ty * 2.2 * side, z + 2.0)
            p2 = (cx + tx * 2.2 * side, cy + ty * 2.2 * side, z + 2.9)
            p3 = (cx, cy, z + 0.9)
            B.quad([p0, p1, p2, p3] if side > 0 else [p3, p2, p1, p0], WHITE, mi)


def rubble(B, r, n, mi, rnd, color=None):
    for k in range(n):
        a = rnd.uniform(0, math.tau)
        d = r + rnd.uniform(0.5, 5.0)
        B.blob((math.cos(a) * d, math.sin(a) * d, 0), (rnd.uniform(1.2, 2.8), rnd.uniform(1.0, 2.4), rnd.uniform(0.8, 1.8)), 1, 1.0,
               color or hx("#FFFFFF"), mi, rnd, amp=0.3)


def pillar(name, h, r=12.0, seed=1):
    rnd = random.Random(SEEDJ + seed)
    B = Builder()
    st = stone_mats(B, name, SEEDJ + seed)
    vc = B.mat(material(name + "_vc"))
    W = hx("#FFFFFF")
    seg = 12
    # the shaft in drums (a slight batter, each drum a little off-centre: weathered stacked stone)
    drums = max(2, int(round(h / 9.0)))
    for k in range(drums):
        z0 = h * k / drums
        z1 = h * (k + 1) / drums - (0.25 if k < drums - 1 else 0.0)
        t0, t1 = k / drums, (k + 1) / drums
        r0 = r + 0.8 * (1 - t0) - 0.0
        r1 = r + 0.8 * (1 - t1) - 0.0
        if k == drums - 1: r1 = r
        B.cyl((rnd.uniform(-0.2, 0.2), rnd.uniform(-0.2, 0.2), z0), r0, r1 - 0.35, z1 - z0, seg, W, st, cap=False, uvs=0.6)
    # the capstone: flat top at exactly h, radius r
    B.cyl((0, 0, h - 1.6), r - 0.1, r, 1.6, seg, W, st, cap=True, uvs=0.6)
    ring_band(B, r, h - 3.0, h - 1.7, seg, OCHRE, vc)
    chevrons(B, r, h - 6.2, 4, vc, rnd)
    rubble(B, r + 0.6, 6, st, rnd)
    B.finish(name, ao=0.26, top=0.34, bounce=0.08)


@model
def lib_j1_pillar_18(): pillar("lib_j1_pillar_18", 18.0, seed=18)


@model
def lib_j1_pillar_36(): pillar("lib_j1_pillar_36", 36.0, seed=36)


@model
def lib_j1_pillar_54(): pillar("lib_j1_pillar_54", 54.0, seed=54)


@model
def lib_j1_lookout_72():
    name, h, r = "lib_j1_lookout_72", 72.0, 22.0
    rnd = random.Random(SEEDJ + 72)
    B = Builder()
    st = stone_mats(B, name, SEEDJ + 72)
    vc = B.mat(material(name + "_vc"))
    W = hx("#FFFFFF")
    seg = 16
    drums = 7
    for k in range(drums):
        z0 = h * k / drums
        z1 = h * (k + 1) / drums - (0.3 if k < drums - 1 else 0.0)
        r0 = r + 1.4 * (1 - k / drums)
        r1 = r + 1.4 * (1 - (k + 1) / drums)
        B.cyl((rnd.uniform(-0.3, 0.3), rnd.uniform(-0.3, 0.3), z0), r0, r1 - 0.3, z1 - z0, seg, W, st, cap=False, uvs=0.7)
    B.cyl((0, 0, h - 2.0), r - 0.2, r, 2.0, seg, W, st, cap=True, uvs=0.7)
    ring_band(B, r, h - 3.6, h - 2.1, seg, OCHRE, vc)
    chevrons(B, r, h - 7.0, 6, vc, rnd)
    # the pennant pole (off-centre, toward the back) and its flag; a cairn beside it
    pole = (-9.0, 8.0)
    rod(B, (pole[0], pole[1], h), (pole[0], pole[1], h + 22.0), 0.45, 6, hx("#6A5038"), vc, caps=True)
    flag = [(pole[0], pole[1], h + 21.5), (pole[0] + 9.5, pole[1] + 0.8, h + 18.8), (pole[0], pole[1], h + 15.5)]
    B.tag([B.bm.faces.new([B.bm.verts.new(p) for p in flag])], hx("#C8402E"), vc)
    B.tag([B.bm.faces.new([B.bm.verts.new(p) for p in reversed(flag)])], hx("#C8402E"), vc)
    band = [(pole[0], pole[1], h + 19.2), (pole[0] + 5.0, pole[1] + 0.4, h + 18.1), (pole[0] + 5.0, pole[1] + 0.4, h + 17.2), (pole[0], pole[1], h + 17.8)]
    B.quad(band, OCHRE, vc); B.quad(list(reversed(band)), OCHRE, vc)
    for k in range(4):
        B.blob((7.0 + rnd.uniform(-1, 1), 9.0 + rnd.uniform(-1, 1), h + k * 1.4), (2.4 - k * 0.45, 2.1 - k * 0.4, 0.9), 1, 1.0, W, st, rnd, amp=0.2)
    rubble(B, r + 1.2, 9, st, rnd)
    B.finish(name, ao=0.26, top=0.34, bounce=0.08)


def block(B, st, sx, sy, h, rnd, rim=True, vc=None):
    """a stack of dressed stone courses, top at h, footprint exactly sx x sy (centred)"""
    W = hx("#FFFFFF")
    courses = max(2, int(round(h / 7.0)))
    for k in range(courses):
        z0, z1 = h * k / courses, h * (k + 1) / courses
        inset = 0.0 if k == courses - 1 else rnd.uniform(0.2, 0.7)
        bx(B, (rnd.uniform(-0.2, 0.2) * (k < courses - 1), 0, (z0 + z1) / 2), (sx - inset * 2, sy - inset * 2, z1 - z0 - 0.2), W, st, bevel=0.5, segs=1, uvs=0.6)
    if rim and vc is not None:
        for (cx, cy, lx, ly) in ((0, -sy / 2, sx, 0.3), (0, sy / 2, sx, 0.3), (-sx / 2, 0, 0.3, sy), (sx / 2, 0, 0.3, sy)):
            bx(B, (cx, cy, h - 1.6), (lx + 0.4, ly + 0.4, 1.1), OCHRE, vc, bevel=0.1)


@model
def lib_j1_step_22():
    name = "lib_j1_step_22"
    rnd = random.Random(SEEDJ + 22)
    B = Builder()
    st = stone_mats(B, name, SEEDJ + 22)
    vc = B.mat(material(name + "_vc"))
    block(B, st, 32, 32, 22, rnd, True, vc)
    rubble(B, 17, 5, st, rnd)
    B.finish(name, ao=0.4, top=0.3)


@model
def lib_j1_abut_40():
    name = "lib_j1_abut_40"
    rnd = random.Random(SEEDJ + 40)
    B = Builder()
    st = stone_mats(B, name, SEEDJ + 40, [hx("#C9A57C"), hx("#B48E66"), hx("#A47E58"), hx("#B48E66")])
    wood = B.mat(material(name + "_planks", tex_planks(name + "_planks", hx("#8A6A4C"), hx("#5E4632"), seed=11, w=32, h=32, boards=3)))
    vc = B.mat(material(name + "_vc"))
    block(B, st, 40, 40, 40, rnd, True, vc)
    W = hx("#FFFFFF")
    # the broken footbridge on the +Y face: two stringers jutting out, snapped; planks hanging at angles
    for sx in (-7.0, 7.0):
        bx(B, (sx, 20 + 5.5, 39.2), (1.8, 11.0, 2.0), W, wood, bevel=0.2, uvs=0.5, rot=0.0)
    for k in range(3):
        y = 21.5 + k * 3.4
        tilt = 0.12 + 0.18 * k
        L = 15.5 - k * 2.0
        cx = rnd.uniform(-1.2, 1.2)
        vs = []
        for (dx, dy, dz) in ((-L / 2, -1.4, 0), (L / 2, -1.4, 0), (L / 2, 1.4, 0), (-L / 2, 1.4, 0)):
            z = 40.6 - (dy + 1.4) * math.sin(tilt) * 2.5 - k * 0.6
            vs.append((cx + dx, y + dy, z))
        top = B.quad(vs, W, wood)
        B.quad(list(reversed([(v[0], v[1], v[2] - 0.7) for v in vs])), W, wood)
    # an iron hook ring on the face, rope ends
    torus(B, (0, 20.3, 34), 1.2, 0.3, 8, 4, hx("#3A3632"), vc, axis=(0, 1, 0))
    rubble(B, 21, 6, st, rnd)
    B.finish(name, ao=0.26, top=0.34, bounce=0.08)


@model
def lib_j1_pier_40():
    name = "lib_j1_pier_40"
    rnd = random.Random(SEEDJ + 41)
    B = Builder()
    st = stone_mats(B, name, SEEDJ + 41, [hx("#CDBB9B"), hx("#B8A584"), hx("#A8957A"), hx("#B8A584")])
    vc = B.mat(material(name + "_vc"))
    block(B, st, 40, 60, 40, rnd, True, vc)
    W = hx("#FFFFFF")
    # arch springers on both long faces (the aqueduct's arches broke away) and the channel along the top
    for sx in (-1, 1):
        for sy in (-1, 1):
            bx(B, (sx * 20.8, sy * 22.0, 31.0), (2.0, 10.0, 6.0), W, st, bevel=0.4, uvs=0.6, rot=0.0)
    for sx in (-1, 1):
        bx(B, (sx * 8.0, 0, 40.9), (2.4, 58.0, 1.8), W, st, bevel=0.3, uvs=0.6)
    MOSS = hx("#7E8A4A")
    for k in range(7):
        B.blob((rnd.uniform(-19, 19), rnd.choice((-30.3, 30.3)), rnd.uniform(4, 30)), (rnd.uniform(1.2, 2.6), 0.5, rnd.uniform(0.8, 1.6)), 1, 1.0, MOSS, vc, rnd, amp=0.25, flat_bottom=False)
    rubble(B, 24, 7, st, rnd)
    B.finish(name, ao=0.26, top=0.34, bounce=0.08)


@model
def lib_j1_marker():
    name = "lib_j1_marker"
    rnd = random.Random(SEEDJ + 7)
    B = Builder()
    vc = B.mat(material(name + "_vc"))
    WOOD = hx("#7A5A3E")
    rod(B, (0, 0, 0), (0, 0, 7.5), 0.35, 6, WOOD, vc, caps=True)
    B.cyl((0, 0, 4.6), 0.42, 0.42, 1.2, 6, OCHRE, vc, cap=False)
    pen = [(0, 0, 7.3), (3.2, 0.2, 6.4), (0, 0, 5.4)]
    B.tag([B.bm.faces.new([B.bm.verts.new(p) for p in pen])], WHITE, vc)
    B.tag([B.bm.faces.new([B.bm.verts.new(p) for p in reversed(pen)])], WHITE, vc)
    for k in range(3):
        B.blob((rnd.uniform(-1.4, 1.4), rnd.uniform(-1.4, 1.4), 0), (1.2, 1.0, 0.7), 1, 1.0, hx("#B8A584"), vc, rnd, amp=0.3)
    B.finish(name, ao=0.35, top=0.3)


@model
def lib_j1_planks():
    name = "lib_j1_planks"
    rnd = random.Random(SEEDJ + 9)
    B = Builder()
    wood = B.mat(material(name + "_planks", tex_planks(name + "_planks", hx("#8A6A4C"), hx("#5E4632"), seed=19, w=32, h=32, boards=3)))
    W = hx("#FFFFFF")
    # origin = the edge's middle at the top surface; the planks hang out over +Y and droop down
    for sx in (-6.5, 6.5):
        L = rnd.uniform(9, 13)
        a = rnd.uniform(0.25, 0.45)
        vs = []
        for (dx, dy, dz) in ((-0.9, 0, 0), (0.9, 0, 0), (0.9, L * math.cos(a), -L * math.sin(a)), (-0.9, L * math.cos(a), -L * math.sin(a))):
            vs.append((sx + dx, dy, dz - 0.4))
        B.quad(vs, W, wood); B.quad(list(reversed([(v[0], v[1], v[2] - 0.9) for v in vs])), W, wood)
    for k in range(4):
        y = 1.5 + k * 2.6
        drop = 0.8 + k * k * 0.55
        tw = rnd.uniform(-0.2, 0.2)
        vs = [(-8.0, y - 1.1, -drop + tw * 8), (8.0, y - 1.1, -drop - tw * 8), (8.0, y + 1.1, -drop - tw * 8 - 0.3), (-8.0, y + 1.1, -drop + tw * 8 - 0.3)]
        B.quad(vs, W, wood); B.quad(list(reversed([(v[0], v[1], v[2] - 0.6) for v in vs])), W, wood)
    B.finish(name, ao=0.3, top=0.3)


# ---- JUMP round 2: the rooms' tops as real stone (quarry terraces / ruin plinths) + the quarry's working pieces --------
# Each level model's TOP is flat at exactly h over its whole collider rectangle (sx x sy, centred; X = the field's x,
# -Y = the field's +z at f 0); the faces bulge OUTWARD up to ~2 u in rough courses (never inward: the walkable top is
# always under the model), so the HmGround box drawing of those levels is switched off (ground.noLevelDraw).
def tex_chisel(name, bands, seed=3, w=48, h=48):
    """cut stone: soft bands, the quarrymen's pick strokes (short diagonal grooves), a few drill-hole lines"""
    rnd = random.Random(seed)
    img = bpy.data.images.new(name, w, h, alpha=False)
    px = [0.0] * (w * h * 4)
    for y in range(h):
        b = bands[(y * len(bands) // h) % len(bands)]
        for x in range(w):
            n = 0.9 + 0.1 * noise.noise(Vector((x * 0.17, y * 0.31, seed)))
            if ((x + y * 2) % 9 == 0 or (x - y + 40) % 13 == 0) and rnd.random() < 0.55: n *= 0.8   # pick strokes
            if x % 16 == 7 and (y // 3) % 2 == 0: n *= 0.72                                        # a drill-hole line
            i = (y * w + x) * 4
            px[i], px[i + 1], px[i + 2], px[i + 3] = b[0] * n, b[1] * n, b[2] * n, 1.0
    img.pixels = px
    img.pack()
    return img


def ring_pts(sx, sy, step, rnd, out_max, corner=3.0):
    """points round the rectangle (centred), each pushed OUTWARD by 0..out_max (corners cut a little)"""
    hx_, hy_ = sx / 2.0, sy / 2.0
    pts = []
    def edge(a, b, nrm):
        L = (Vector(b) - Vector(a)).length
        n = max(1, int(L / step))
        for i in range(n):
            t = i / n
            p = Vector(a).lerp(Vector(b), t)
            o = rnd.uniform(0.2, out_max)
            pts.append((p.x + nrm[0] * o, p.y + nrm[1] * o))
    edge((-hx_ + corner, -hy_), (hx_ - corner, -hy_), (0, -1))
    edge((hx_, -hy_ + corner), (hx_, hy_ - corner), (1, 0))
    edge((hx_ - corner, hy_), (-hx_ + corner, hy_), (0, 1))
    edge((-hx_, hy_ - corner), (-hx_, -hy_ + corner), (-1, 0))
    return pts


def prism(B, pts, z0, z1, color, mi, cap=True):
    lo = [B.bm.verts.new((p[0], p[1], z0)) for p in pts]
    hi = [B.bm.verts.new((p[0], p[1], z1)) for p in pts]
    n = len(pts)
    faces = []
    for i in range(n):
        j = (i + 1) % n
        faces.append(B.bm.faces.new([lo[i], lo[j], hi[j], hi[i]]))
    B.tag(faces, color, mi, "side", 0.7)
    if cap:
        top = B.bm.faces.new(hi)
        B.tag([top], color, mi, "top", 0.7)
        faces.append(top)
    return faces


def stone_block(name, sx, sy, h, seed, style):
    rnd = random.Random(SEEDJ + seed)
    B = Builder()
    if style == "quarry" or style == "block":
        bands = [hx("#E6CDA0"), hx("#D8B989"), hx("#E0C496"), hx("#CBA77A")]
    elif style == "ledge":
        bands = [hx("#A65A3C"), hx("#954E33"), hx("#B06446"), hx("#8A472F")]   # rpol1: Orre's red canyon rock (was salmon-pink in daylight)
    else:
        bands = [hx("#E2D6BE"), hx("#D2C4A8"), hx("#DCCFB4"), hx("#C8B898")]
    st = B.mat(material(name + "_stone", tex_chisel(name + "_chisel", bands, seed=seed % 89)))
    vc = B.mat(material(name + "_vc"))
    W = hx("#FFFFFF")
    courses = max(2, int(round(h / (9.5 if style == "quarry" else 9.0))))
    for k in range(courses):
        z0, z1 = h * k / courses, h * (k + 1) / courses
        top = (k == courses - 1)
        out = 2.2 if k == 0 else (1.6 if not top else 1.0)
        pts = ring_pts(sx, sy, 10.0 if style == "quarry" else 7.0, rnd, out, corner=2.5 + rnd.uniform(0, 3))
        prism(B, pts, z0, z1 - (0.0 if top else 0.25), W, st, cap=top)
    if style == "ledge":
        # a canyon slot's natural ledge: red rock, the runners' ochre rim marks, scree at the foot
        for k in range(int(sx / 10) + 1):
            x = -sx / 2 + 4 + k * 10
            if x < sx / 2 - 3: bx(B, (x, -sy / 2 - 1.0, h - 1.2), (5.0, 0.4, 1.0), OCHRE, vc, bevel=0.1)
        for _ in range(int((sx + sy) / 9)):
            x, y = rnd.uniform(-sx / 2 - 3, sx / 2 + 3), -sy / 2 - rnd.uniform(3, 9)
            B.blob((x, y, 0), (rnd.uniform(1.4, 3.4), rnd.uniform(1.2, 2.8), rnd.uniform(0.9, 2.2)), 1, 1.0, W, st, rnd, amp=0.32)
    elif style == "plinth":
        # a weathered cornice under the top and a plinth band at the foot; moss in the joints
        prism(B, ring_pts(sx, sy, 8.0, rnd, 2.4, corner=1.5), h - 2.6, h - 1.2, hx("#D6C8AC"), vc, cap=False)
        prism(B, ring_pts(sx, sy, 8.0, rnd, 3.0, corner=1.5), 0, 2.2, hx("#C0B090"), vc, cap=False)
        MOSS = hx("#7E8A4A")
        for _ in range(int(sx * sy / 260) + 4):
            side = rnd.choice((-1, 1))
            if rnd.random() < 0.5: x, y = rnd.uniform(-sx / 2, sx / 2), side * (sy / 2 + 0.9)
            else: x, y = side * (sx / 2 + 0.9), rnd.uniform(-sy / 2, sy / 2)
            B.blob((x, y, rnd.uniform(1, h - 4)), (rnd.uniform(1.0, 2.2), 0.6, rnd.uniform(0.6, 1.4)), 1, 1.0, MOSS, vc, rnd, amp=0.25, flat_bottom=False)
        for _ in range(int(sx / 8) + 3):   # fallen drum fragments at the foot
            x = rnd.uniform(-sx / 2 - 4, sx / 2 + 4); y = -sy / 2 - rnd.uniform(2, 7)
            B.blob((x, y, 0), (rnd.uniform(1.5, 3.2), rnd.uniform(1.2, 2.6), rnd.uniform(1.0, 2.0)), 1, 1.0, W, st, rnd, amp=0.28)
    else:
        # the ochre jumpers' paint on the front rim, timber shoring on the front face, rubble and spoil at the foot
        for k in range(int(sx / 10) + 1):
            x = -sx / 2 + 4 + k * 10
            if x < sx / 2 - 3:
                bx(B, (x, -sy / 2 - 0.9, h - 1.2), (5.0, 0.4, 1.0), OCHRE, vc, bevel=0.1)
        WOOD, WOOD_DK = hx("#8A6A4C"), hx("#5E4632")
        nposts = max(2, int(sx / 26) + 1)
        for k in range(nposts):
            x = -sx / 2 + 6 + k * (sx - 12) / max(1, nposts - 1)
            bx(B, (x, -sy / 2 - 2.6, min(h, 30) / 2), (2.2, 2.2, min(h, 30)), WOOD, vc, bevel=0.25)
        bx(B, (0, -sy / 2 - 2.6, min(h, 30) - 1.0), (sx - 8, 2.0, 1.8), WOOD_DK, vc, bevel=0.2)
        for _ in range(int((sx + sy) / 10)):
            side = rnd.random()
            if side < 0.5: x, y = rnd.uniform(-sx / 2 - 3, sx / 2 + 3), -sy / 2 - rnd.uniform(4, 10)
            elif side < 0.75: x, y = -sx / 2 - rnd.uniform(3, 9), rnd.uniform(-sy / 2, sy / 2)
            else: x, y = sx / 2 + rnd.uniform(3, 9), rnd.uniform(-sy / 2, sy / 2)
            B.blob((x, y, 0), (rnd.uniform(1.4, 3.6), rnd.uniform(1.2, 3.0), rnd.uniform(0.9, 2.4)), 1, 1.0, W, st, rnd, amp=0.3)
    B.finish(name, ao=0.24, top=0.34, bounce=0.1)


# ---- rpol1 (ROAD-POLISH r1, 2026-12-22): SPRINGSTONE QUARRY's terraces as CUT STONE --------------------------------------
# (coordinator: "still reads as stacked rectangular blocks with a tiled texture"). Each face is laid in COURSES of separate
# cut blocks of varied length and height, each standing out from the face by its own amount (0.3 .. 2.4 u; the foot course
# a stepped bench in places), its top arris CHIPPED (the block's top slopes down to its face) and rounded (shared vertices),
# the joints recessed into a dark core; DRILL-HOLE lines (the quarrymen's half-round feather holes) down some faces; the top
# laid in irregular SLABS with dark joints; every block and slab its own tint and its own patch of the chisel texture (a
# random UV offset: no repeat across a face); angular offcuts and rubble at the foot. The walkable top is the slabs at exactly
# h over the whole collider (sx x sy, centred); nothing grows inward. `back` = the face against the room's back rock (-Y in
# the model = the field's north) is left out (never seen: the levels there are cut back to the rock).
def tex_cutstone(name, bands, seed=3, w=48, h=48):
    """cut sandstone: soft bedding bands, mottling, scattered pick strokes (no periodic marks: nothing repeats in a grid)"""
    rnd = random.Random(seed)
    img = bpy.data.images.new(name, w, h, alpha=False)
    px = [0.0] * (w * h * 4)
    for y in range(h):
        for x in range(w):
            b = bands[int((y + 3 * noise.noise(Vector((x * 0.08, y * 0.05, seed)))) * len(bands) // h) % len(bands)]
            n = 0.9 + 0.08 * noise.noise(Vector((x * 0.19, y * 0.23, seed + 1))) + 0.05 * noise.noise(Vector((x * 0.6, y * 0.6, seed + 2)))
            i = (y * w + x) * 4
            px[i], px[i + 1], px[i + 2], px[i + 3] = b[0] * n, b[1] * n, b[2] * n, 1.0
    for _ in range(70):   # pick strokes: short diagonal grooves at random
        x0, y0 = rnd.randrange(w), rnd.randrange(h)
        d = rnd.choice((1, -1))
        for k in range(rnd.randint(2, 4)):
            xx, yy = (x0 + k) % w, (y0 + d * k) % h
            i = (yy * w + xx) * 4
            for c in range(3): px[i + c] *= 0.8
    img.pixels = px
    img.pack()
    return img


QUARRY_SCARS = {  # cpol2: where a face's blocks fell out (the collapse heaps below them): south face, model x range, the courses
    "lib_j1_q_t1": [(0.0, 18.0, (0, 1))], "lib_j1_q_t2": [(-40.0, -14.0, (1, 2))], "lib_j1_q_m": [(-9.0, 7.0, (1, 2))], "lib_j1_q_g": [(-22.0, -2.0, (1, 2))],
}


def quarry_level(name, sx, sy, h, seed, back=False):
    rnd = random.Random(SEEDJ + seed * 7)
    scars = QUARRY_SCARS.get(name, [])   # cpol2
    B = Builder()
    st = B.mat(material(name + "_stone", tex_cutstone(name + "_cut", [hx("#E6CDA0"), hx("#D8B989"), hx("#E0C496"), hx("#CBA77A")], seed=seed % 89)))
    vc = B.mat(material(name + "_vc"))
    S = 22.0                                   # u per texture repeat
    TINTS = [(1.0, 1.0, 1.0, 1), (0.95, 0.93, 0.89, 1), (1.0, 0.97, 0.91, 1), (0.9, 0.86, 0.8, 1), (0.97, 0.95, 0.93, 1), (0.86, 0.82, 0.76, 1)]
    CORE, JOINT = hx("#5E4A36"), hx("#7A6248")
    hx_, hy_ = sx / 2.0, sy / 2.0

    def uvset(face, fn):
        for l in face.loops: l[B.uv].uv = fn(l.vert.co)

    # the dark core: the joints between the blocks show it
    core = prism(B, [(-hx_ + 0.2, -hy_ + 0.2), (hx_ - 0.2, -hy_ + 0.2), (hx_ - 0.2, hy_ - 0.2), (-hx_ + 0.2, hy_ - 0.2)], 0, h - 0.3, CORE, vc, cap=True)
    # the courses
    zs = [0.0]
    while zs[-1] < h - 0.5:
        zs.append(min(h, zs[-1] + (rnd.uniform(6.0, 12.5) if h <= 30 else rnd.uniform(8.0, 14.5))))
    if h - zs[-2] < 4.0 and len(zs) > 2: zs.pop(-2)
    zs[-1] = h
    # (the model's -Y is the field's south: the camera side; each side runs a -> b with its outward normal on the right)
    sides = [((-hx_, -hy_), (hx_, -hy_), (0, -1), "s"), ((hx_, -hy_), (hx_, hy_), (1, 0), "e"), ((hx_, hy_), (-hx_, hy_), (0, 1), "n"), ((-hx_, hy_), (-hx_, -hy_), (-1, 0), "w")]
    nblocks = 0
    for (a, b, nrm, tag) in sides:
        if back and tag == "n": continue
        L = math.hypot(b[0] - a[0], b[1] - a[1])
        tx, ty = (b[0] - a[0]) / L, (b[1] - a[1]) / L
        for k in range(len(zs) - 1):
            z0, z1 = zs[k], zs[k + 1]
            top = (k == len(zs) - 2)
            t = -rnd.uniform(0, 4.0)
            while t < L:
                ln = rnd.uniform(7.0, 15.0) if h <= 30 else rnd.uniform(12.0, 26.0)
                t0, t1 = max(-1.0, t + 0.3), min(L + 1.0, t + ln - 0.3)
                t = t + ln
                if t1 - t0 < 2.5: continue
                o = rnd.uniform(0.3, 2.4)
                if tag == "s" and not top and any(sc[0] <= a[0] + tx * (t0 + t1) / 2 <= sc[1] and k in sc[2] for sc in scars): continue   # cpol2: a fallen block (the core shows)
                zb, zt = z0 + 0.15, z1 - (0.0 if top else 0.3)
                if k == 0 and rnd.random() < 0.45: o = rnd.uniform(2.8, 4.2); zt = z0 + min(z1 - z0, rnd.uniform(3.5, 5.5))   # a stepped bench at the foot
                chip = rnd.uniform(0.15, 0.55) if top else rnd.uniform(0.4, 1.8)
                back_d = 3.0
                def P(tt, d, z): return (a[0] + tx * tt + nrm[0] * d, a[1] + ty * tt + nrm[1] * d, z)
                # a block: front face + its chipped top sloping back to the core, shared verts (the arris reads rounded)
                v = [B.bm.verts.new(P(t0, o, zb)), B.bm.verts.new(P(t1, o, zb)), B.bm.verts.new(P(t1, o, zt - chip)), B.bm.verts.new(P(t0, o, zt - chip)),
                     B.bm.verts.new(P(t1, -back_d, zt)), B.bm.verts.new(P(t0, -back_d, zt))]
                f1 = B.bm.faces.new((v[0], v[1], v[2], v[3]))
                f2 = B.bm.faces.new((v[3], v[2], v[4], v[5]))
                tint = TINTS[rnd.randrange(len(TINTS))]
                B.tag([f1, f2], tint, st)
                f1.smooth = f2.smooth = True
                ou, ov = rnd.uniform(0, 1), rnd.uniform(0, 1)
                for l in f1.loops:
                    tt = (l.vert.co.x - a[0]) * tx + (l.vert.co.y - a[1]) * ty
                    l[B.uv].uv = (ou + tt / S, ov + l.vert.co.z / S)
                for l in f2.loops:
                    tt = (l.vert.co.x - a[0]) * tx + (l.vert.co.y - a[1]) * ty
                    dd = (l.vert.co.x - a[0]) * nrm[0] + (l.vert.co.y - a[1]) * nrm[1]
                    l[B.uv].uv = (ou + tt / S, ov + (zt - chip + (o - dd)) / S)
                nblocks += 1
                # drill-hole lines down some faces (feather holes: dark half-round grooves)
                if k > 0 and not top and (zt - zb) > 6 and rnd.random() < 0.3:
                    for gi in range(rnd.randint(2, 3)):
                        gt = t0 + (t1 - t0) * (0.25 + 0.25 * gi) + rnd.uniform(-0.6, 0.6)
                        if gt + 0.35 > t1 - 0.5: break
                        B.quad([P(gt - 0.35, o + 0.05, zb + 0.6), P(gt + 0.35, o + 0.05, zb + 0.6), P(gt + 0.35, o + 0.05, zt - chip - 0.4), P(gt - 0.35, o + 0.05, zt - chip - 0.4)], JOINT, vc)
    # the top: irregular slabs at exactly h with dark joints (the core's lid shows between them)
    y = -hy_
    while y < hy_ - 0.5:
        dy = min(hy_ - y, rnd.uniform(14.0, 26.0))
        if hy_ - (y + dy) < 6.0: dy = hy_ - y
        x = -hx_
        while x < hx_ - 0.5:
            dx = min(hx_ - x, rnd.uniform(14.0, 30.0))
            if hx_ - (x + dx) < 6.0: dx = hx_ - x
            g = 0.25
            q = [(x + g, y + g, h), (x + dx - g, y + g, h), (x + dx - g, y + dy - g, h), (x + g, y + dy - g, h)]
            fq = B.quad(q, TINTS[rnd.randrange(len(TINTS))], st)
            ou, ov, rot = rnd.uniform(0, 1), rnd.uniform(0, 1), rnd.random() < 0.5
            for l in fq.loops:
                cx_, cy_ = l.vert.co.x / S, l.vert.co.y / S
                l[B.uv].uv = (ou + (cy_ if rot else cx_), ov + (cx_ if rot else cy_))
            x += dx
        y += dy
    # the jumpers' ochre marks painted on the front rim of the top (the camera side)
    for k in range(int(sx / 20) + 1):
        xm = -hx_ + 6 + k * 20
        if xm < hx_ - 4:
            B.quad([(xm, -hy_ + 0.6, h + 0.04), (xm + 5, -hy_ + 0.6, h + 0.04), (xm + 5, -hy_ + 1.7, h + 0.04), (xm, -hy_ + 1.7, h + 0.04)], OCHRE, vc)
    # timber shoring against the front: two posts and a beam
    WOOD, WOOD_DK = hx("#8A6A4C"), hx("#5E4632")
    ph = min(h, 26.0)
    for xp in (-hx_ + 7, hx_ - 7):
        B.box((xp, -hy_ - 5.4, ph / 2), (2.2, 2.2, ph), WOOD, vc)
    B.box((0, -hy_ - 5.4, ph - 1.0), (sx - 10, 1.8, 1.8), WOOD_DK, vc)
    # offcuts and rubble at the foot (angular cut chunks, a few small stones)
    for _ in range(int((sx + sy) / 40) + 3):
        side = rnd.random()
        if side < 0.6: xr, yr = rnd.uniform(-hx_, hx_), -hy_ - rnd.uniform(6, 13)
        elif side < 0.8: xr, yr = -hx_ - rnd.uniform(6, 12), rnd.uniform(-hy_, hy_ * 0.5)
        else: xr, yr = hx_ + rnd.uniform(6, 12), rnd.uniform(-hy_, hy_ * 0.5)
        s0 = rnd.uniform(2.0, 4.6)
        B.box((xr, yr, s0 * 0.35), (s0 * rnd.uniform(1.0, 1.8), s0, s0 * 0.7), TINTS[rnd.randrange(len(TINTS))], st, rot=rnd.uniform(0, 3.1), uvs=0.5)   # (the cut stone's own texture: untextured they read as white sugar cubes)
    for _ in range(2):
        B.blob((rnd.uniform(-hx_, hx_), -hy_ - rnd.uniform(4, 10), 0), (rnd.uniform(1.2, 2.4), rnd.uniform(1.0, 2.0), rnd.uniform(0.7, 1.4)), 1, 1.0, hx("#D8B989"), vc, rnd, amp=0.3)
    print("QUARRY", name, "blocks", nblocks)
    B.finish(name, ao=0.3, top=0.32, bounce=0.08)


LEVELS = {  # name: (sx, sy, h, seed, style) - plus/jump/JumpSites' level rectangles
    "lib_j1_q_t1": (80, 80, 22, 101, "quarry"), "lib_j1_q_t2": (80, 60, 44, 102, "quarry"), "lib_j1_q_t3": (50, 44, 66, 103, "quarry"),
    "lib_j1_q_m": (32, 112, 44, 104, "quarry"), "lib_j1_q_g": (62, 128, 44, 105, "quarry"),
    "lib_j1_c_c1": (32, 62, 20, 111, "plinth"), "lib_j1_c_c2": (32, 62, 40, 112, "plinth"), "lib_j1_c_c3": (32, 62, 40, 113, "plinth"),
    "lib_j1_c_dais": (50, 66, 58, 114, "plinth"),
    # jump2 round 2b: ECHO LEDGES (the slot canyon off R9) and the crumbling run's goal block (R12)
    "lib_j1_e_l1": (32, 62, 22, 121, "ledge"), "lib_j1_e_l2": (32, 62, 44, 122, "ledge"), "lib_j1_e_l3": (32, 62, 44, 123, "ledge"),
    "lib_j1_e_l4": (48, 72, 66, 124, "ledge"), "lib_j1_block_52": (40, 40, 52, 125, "block"),
}


def ruin_house(name, h, seed):
    """a RUINED TOLLHOUSE shell 40 x 40: adobe walls with a door gap and window holes (dark insets), a FLAT roof at exactly h
    with a broken parapet on two sides, roof beams poking out, rubble at the foot"""
    rnd = random.Random(SEEDJ + seed)
    B = Builder()
    adobe = B.mat(material(name + "_adobe", tex_chisel(name + "_chisel", [hx("#E8D2B0"), hx("#DCC4A0"), hx("#E2CAA8")], seed=seed % 83)))
    vc = B.mat(material(name + "_vc"))
    W, DARK, WOOD = hx("#FFFFFF"), hx("#2E2620"), hx("#7A5A3E")
    S = 40.0
    bx(B, (0, 0, h / 2), (S, S, h), W, adobe, bevel=0.6, uvs=0.6)
    # door gap and windows: dark insets proud of the front (-Y) and side faces
    bx(B, (-8, -S / 2 - 0.15, min(11, h - 4) / 2), (7, 0.3, min(11, h - 4)), DARK, vc, bevel=0.05)
    for z in range(8, int(h) - 4, 12):
        for x in (4, 13):
            bx(B, (x, -S / 2 - 0.15, z + 2.5), (4.5, 0.3, 4.5), DARK, vc, bevel=0.05)
        bx(B, (S / 2 + 0.15, rnd.uniform(-10, 10), z + 2.5), (0.3, 4.5, 4.5), DARK, vc, bevel=0.05)
    # the roof: a slab at h (top flat), a broken parapet on the back and one side (never over the front / jump sides)
    bx(B, (0, 0, h - 0.8), (S + 1.2, S + 1.2, 1.6), hx("#D6BE98"), vc, bevel=0.2)
    for k in range(5):
        x = -S / 2 + 4 + k * 8
        bx(B, (x, S / 2 - 0.4, h + 1.2 + rnd.uniform(0, 1.5)), (6.5, 1.2, 2.4 + rnd.uniform(0, 2)), hx("#E2CAA8"), vc, bevel=0.2)
    for sx in (-1, 1):
        for k in range(3):
            rod(B, (sx * (S / 2 - 2), -S / 2 + 8 + k * 11, h - 2.5), (sx * (S / 2 + 4), -S / 2 + 8 + k * 11, h - 2.8), 0.7, 6, WOOD, vc, caps=True)
    # ochre runners' marks on the front rim
    for k in range(4):
        bx(B, (-S / 2 + 5 + k * 10, -S / 2 - 0.8, h - 1.0), (5.0, 0.4, 1.0), OCHRE, vc, bevel=0.1)
    for _ in range(9):
        a = rnd.uniform(0, math.tau)
        B.blob((math.cos(a) * rnd.uniform(22, 27), math.sin(a) * rnd.uniform(22, 27), 0), (rnd.uniform(1.4, 3), rnd.uniform(1.2, 2.5), rnd.uniform(1, 2)), 1, 1.0, W, adobe, rnd, amp=0.3)
    B.finish(name, ao=0.26, top=0.34, bounce=0.08)


for _nm, _h, _s in (("lib_j1_house_20", 20, 131), ("lib_j1_house_36", 36, 132), ("lib_j1_house_50", 50, 133)):
    MODELS[_nm] = (lambda nm=_nm, h=_h, s=_s: ruin_house(nm, h, s))


@model
def lib_j1_crumble_34():
    """a CRUMBLING SLAB on a rubble post (the timed run): a cracked slab 30 x 30 with its top at 34, a heap of loose stone
    under it, cracks painted pale"""
    name = "lib_j1_crumble_34"
    rnd = random.Random(SEEDJ + 140)
    B = Builder()
    st = B.mat(material(name + "_stone", tex_strata(name + "_strata", [hx("#DCC4A0"), hx("#C8AA80"), hx("#D2B68E")], w=32, h=32, seed=17,
                                                    crack=(hx("#F4E6CC"), hx("#7A5A40")))))
    vc = B.mat(material(name + "_vc"))
    W = hx("#FFFFFF")
    # the post: stacked loose blocks, narrower than the slab
    for k in range(5):
        z0 = k * 6.0
        bx(B, (rnd.uniform(-1.5, 1.5), rnd.uniform(-1.5, 1.5), z0 + 3.0), (16 - k * 0.8, 16 - k * 0.8, 6.0), W, st, bevel=0.6, rot=rnd.uniform(-0.2, 0.2), uvs=0.6)
    bx(B, (0, 0, 32.0), (30, 30, 4.0), W, st, bevel=0.5, uvs=0.5)
    for _ in range(8):
        a = rnd.uniform(0, math.tau)
        B.blob((math.cos(a) * rnd.uniform(10, 16), math.sin(a) * rnd.uniform(10, 16), 0), (rnd.uniform(1.2, 2.6), rnd.uniform(1, 2.2), rnd.uniform(0.8, 1.8)), 1, 1.0, W, st, rnd, amp=0.3)
    B.finish(name, ao=0.26, top=0.34, bounce=0.08)
QUARRY_BACK = {"lib_j1_q_t3", "lib_j1_q_m", "lib_j1_q_g"}   # rpol1: cut back to the room's back rock (their north face unseen)
for _nm, _a in LEVELS.items():
    if _a[4] == "quarry":   # rpol1: the quarry's terraces as cut stone (quarry_level)
        MODELS[_nm] = (lambda nm=_nm, a=_a: quarry_level(nm, a[0], a[1], a[2], a[3], nm in QUARRY_BACK))
    else:
        MODELS[_nm] = (lambda nm=_nm, a=_a: stone_block(nm, a[0], a[1], a[2], a[3], a[4]))


@model
def lib_j1_winch():
    """a timber quarry DERRICK: two A-frame legs, the cross beam, a winch drum with its crank, the rope, a hook with a cut block"""
    name = "lib_j1_winch"
    rnd = random.Random(SEEDJ + 201)
    B = Builder()
    wood = B.mat(material(name + "_planks", tex_planks(name + "_planks", hx("#8A6A4C"), hx("#5E4632"), seed=5, w=32, h=32, boards=3)))
    vc = B.mat(material(name + "_vc"))
    W, IRON, ROPE = hx("#FFFFFF"), hx("#3A3632"), hx("#B49A6A")
    for sx in (-12, 12):
        rod(B, (sx - 4, -5, 0), (sx, 0, 34), 0.9, 6, hx("#7A5A3E"), vc, caps=True)
        rod(B, (sx + 4, 5, 0), (sx, 0, 34), 0.9, 6, hx("#7A5A3E"), vc, caps=True)
        rod(B, (sx - 2.5, -3, 12), (sx + 2.5, 3, 12), 0.5, 5, hx("#6A4E36"), vc)
    bx(B, (0, 0, 34.5), (28, 2.2, 2.2), W, wood, bevel=0.3, uvs=0.5)
    # the winch drum low between the legs, its crank
    B.cyl((-6, -6, 6), 2.2, 2.2, 1, 10, hx("#6A4E36"), vc, rot=(0, math.pi / 2))
    rod(B, (-8, -6, 7.5), (8, -6, 7.5), 2.0, 10, hx("#7A5A3E"), vc, caps=True)
    rod(B, (8.5, -6, 7.5), (8.5, -6, 11), 0.35, 5, IRON, vc)
    rod(B, (8.5, -6, 11), (10.5, -6, 11), 0.35, 5, IRON, vc)
    rod(B, (0, -6, 9), (0, 0, 33.5), 0.25, 4, ROPE, vc)
    rod(B, (0, 0, 33.5), (0, 0, 20), 0.25, 4, ROPE, vc)
    torus(B, (0, 0, 19), 1.0, 0.25, 8, 4, IRON, vc, axis=(1, 0, 0))
    bx(B, (0, 0, 15.5), (6, 4, 5), hx("#E0C496"), vc, bevel=0.4)
    for k in range(3):
        bx(B, (rnd.uniform(-10, 10), rnd.uniform(6, 10), 1.2), (4 + rnd.uniform(0, 2), 3, 2.4), hx("#D8B989"), vc, bevel=0.3, rot=rnd.uniform(0, 1))
    B.finish(name, ao=0.3, top=0.34, bounce=0.08)


@model
def lib_j1_cart():
    """an ore CART on a short run of rails, loaded with broken stone"""
    name = "lib_j1_cart"
    rnd = random.Random(SEEDJ + 202)
    B = Builder()
    vc = B.mat(material(name + "_vc"))
    IRON, RUST, WOOD = hx("#3A3632"), hx("#8C4A2C"), hx("#7A5A3E")
    for y in range(-14, 15, 4):
        bx(B, (0, y, 0.4), (11, 1.4, 0.8), WOOD, vc, bevel=0.1)
    for sx in (-3.5, 3.5):
        bx(B, (sx, 0, 1.1), (0.6, 32, 0.6), IRON, vc, bevel=0.05)
    # the tub
    bx(B, (0, 0, 5.2), (8.5, 11, 5.2), RUST, vc, bevel=0.4)
    for sy in (-4, 4):
        for sx in (-4.4, 4.4):
            B.cyl((sx, sy, 2.2), 1.8, 1.8, 0.8, 10, IRON, vc, rot=(0, math.pi / 2))
    for _ in range(7):
        B.blob((rnd.uniform(-3, 3), rnd.uniform(-4, 4), 7.6), (rnd.uniform(1.2, 2.0), rnd.uniform(1.1, 1.8), rnd.uniform(0.8, 1.4)), 1, 1.0, hx("#D8B989"), vc, rnd, amp=0.3)
    B.finish(name, ao=0.3, top=0.34, bounce=0.06)


@model
def lib_j1_spoil():
    """a SPOIL HEAP: a low mound of broken quarry stone with a few big cut offcuts"""
    name = "lib_j1_spoil"
    rnd = random.Random(SEEDJ + 203)
    B = Builder()
    st = B.mat(material(name + "_stone", tex_chisel(name + "_chisel", [hx("#E0C496"), hx("#CBA77A"), hx("#D8B989")], seed=7)))
    vc = B.mat(material(name + "_vc"))
    W = hx("#FFFFFF")
    B.blob((0, 0, 0), (14, 10, 5.5), 2, 1.0, W, st, rnd, amp=0.22)
    for _ in range(12):
        a = rnd.uniform(0, math.tau); d = rnd.uniform(4, 15)
        B.blob((math.cos(a) * d, math.sin(a) * d * 0.7, rnd.uniform(0, 3)), (rnd.uniform(1.2, 3), rnd.uniform(1, 2.6), rnd.uniform(0.8, 2)), 1, 1.0, W, st, rnd, amp=0.3)
    for _ in range(3):
        bx(B, (rnd.uniform(-10, 10), rnd.uniform(-8, 8), 2.0), (rnd.uniform(4, 7), rnd.uniform(3, 5), 3.2), hx("#E6CDA0"), vc, bevel=0.3, rot=rnd.uniform(0, 3))
    B.finish(name, ao=0.3, top=0.34, bounce=0.08)


@model
def lib_j1_ladder():
    """a BROKEN LADDER leaning on a terrace face (rungs missing - "no ladders past the first cut"): leans toward +Y, 24 u"""
    name = "lib_j1_ladder"
    rnd = random.Random(SEEDJ + 204)
    B = Builder()
    vc = B.mat(material(name + "_vc"))
    WOOD = hx("#7A5A3E")
    for sx in (-3.2, 3.2):
        rod(B, (sx, -5.5, 0), (sx, 1.0, 21.0 if sx < 0 else 15.5), 0.45, 6, WOOD, vc, caps=True)
    for k in range(9):
        t = (k + 0.5) / 9
        if k in (4, 6): continue   # missing rungs
        z = t * 15.0
        y = -5.5 + 6.5 * (z / 21.0)
        rod(B, (-3.2, y, z), (3.2, y, z), 0.28, 5, hx("#8A6A4C"), vc)
    rod(B, (3.2, 1.0, 15.5), (4.4, 2.6, 17.0), 0.4, 5, WOOD, vc)   # the snapped stile's splinter
    B.finish(name, ao=0.3, top=0.34, bounce=0.06)


# ---- run -------------------------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_j1.py", "seed": SEEDJ,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_j1_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
