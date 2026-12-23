# COLOSSEUM+ asset library (POSTGAME round 11, 2026-12-22): ORIGINAL pieces for R13's METEOR SCAR (E8's road segment) -
# built headless from code (no disc data, no reference image; seeded):
#   * lib_crater_rim_pg11    one ARC of a crater's raised rim: 60 degrees of a ring (inner radius 230, outer 300 u), a jagged
#                            crest of shattered red rock tipped outward, scorched dark on the inner face; five of them stand
#                            round the pit (a gap left toward the road)
#   * lib_crater_floor_pg11  the pit's SCORCHED FLOOR: a charcoal disc (r 140) fused to glass in patches (dark green-black
#                            sheen), eight debris RAYS of black ejecta streaking out from the centre, cracks
#   * lib_meteor_core_pg11   the FALLEN STONE half-buried: a dark pitted mass sunk in fused sand, glowing seams (pale
#                            cyan-gold) across it, glass splinters thrown up round it
# Units: 1 BU = 1 field unit. Blender Z up, exported Y up; FRONT = -Y. The rim arc is centred on -Y (its middle faces +Y of
# the crater centre at the origin: the piece's origin IS the crater's centre, so every arc is placed at the scar's centre
# and turned by its facing).
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])
MODELS.clear()
SEED11 = 1111

ROCK, ROCK_DK, ROCK_LT = hx("#8E4A34"), hx("#5A2E22"), hx("#B8704E")
SCORCH, SCORCH_DK = hx("#5A4234"), hx("#3A2C24")
GLASS, GLASS_LT = hx("#3A524A"), hx("#7A9C90")
EJECTA = hx("#2A2220")
SAND = hx("#B8946A")
GLOW, GLOW2 = hx("#BFF4FF"), hx("#FFE08A")
METEOR, METEOR_DK = hx("#3A3836"), hx("#1C1A1A")


def uquad(B, pts, color, mi):
    """a flat floor quad facing UP (the rings are wound clockwise seen from above)"""
    B.quad(list(reversed(pts)), color, mi)


def dquad(B, pts, color, mi):
    """a quad seen from both sides (the flat floor / rim sheets: lit whichever way they face)"""
    B.quad(pts, color, mi)
    B.quad(list(reversed(pts)), color, mi)


@model
def lib_crater_rim_pg11():
    rnd = random.Random(SEED11 + 1)
    B = Builder(); mi = B.mat(material("crater_rim_pg11_vc"))
    R0, R1 = 230.0, 300.0
    ZOFF = 40.0   # the piece stands on the PIT FLOOR (its origin = the crater centre, 40 u below the land round it)
    n = 16
    a0, a1 = math.radians(-30), math.radians(30)
    for i in range(n):
        u0 = a0 + (a1 - a0) * i / n; u1 = a0 + (a1 - a0) * (i + 1) / n
        h0 = rnd.uniform(6, 16); h1 = rnd.uniform(6, 16)
        def P(r, u, z): return (math.sin(u) * r, -math.cos(u) * r, z + ZOFF)
        rc = (R0 + R1) / 2 + rnd.uniform(-8, 8)
        # inner face (scorched), crest, outer slope (red rock)
        dquad(B, [P(R0, u0, -20), P(R0, u1, -20), P(rc, u1, h1), P(rc, u0, h0)], ROCK if i % 2 else ROCK_DK, mi)
        dquad(B, [P(rc, u0, h0), P(rc, u1, h1), P(R1, u1, -6), P(R1, u0, -6)], ROCK if i % 2 else ROCK_LT, mi)
        # a shattered slab tipped outward on the crest
        if True:
            um = (u0 + u1) / 2
            cx, cy, _ = P(rc + rnd.uniform(-6, 10), um, 0)
            for kk in range(2): B.blob(P(rc - 22 + kk * 18 + rnd.uniform(-4, 4), um + rnd.uniform(-0.03, 0.03), -6 + kk * 6), (rnd.uniform(8, 13), rnd.uniform(7, 11), rnd.uniform(5, 8)), 1, 1.0, ROCK_DK, mi, rnd, amp=0.35)
            B.blob((cx, cy, (h0 + h1) / 2 + ZOFF - 2), (rnd.uniform(10, 16), rnd.uniform(8, 12), rnd.uniform(6, 10)), 1, 1.0, ROCK_LT if i % 4 == 0 else ROCK, mi, rnd, amp=0.35)
    # the arc's two ends closed with broken rock
    for u in (a0, a1):
        B.blob((math.sin(u) * 265, -math.cos(u) * 265, ZOFF - 6), (22, 18, 12), 1, 1.0, ROCK, mi, rnd, amp=0.3)
    B.finish("lib_crater_rim_pg11", ao=0.45)


@model
def lib_crater_floor_pg11():
    rnd = random.Random(SEED11 + 2)
    B = Builder(); mi = B.mat(material("crater_floor_pg11_vc"))
    R = 128.0
    seg = 24
    z = 0.6
    # the scorched disc: rings of quads, darker toward the centre, glass patches
    rings = [0.0, 0.3, 0.6, 0.85, 1.0]
    for k in range(len(rings) - 1):
        for i in range(seg):
            u0 = i * math.tau / seg; u1 = (i + 1) * math.tau / seg
            r0, r1 = rings[k] * R, rings[k + 1] * R
            glass = rnd.random() < (0.45 if k < 2 else 0.2)
            col = (GLASS if glass else (SCORCH_DK if k < 2 else SCORCH))
            pts = [(math.cos(u0) * r0, math.sin(u0) * r0, z), (math.cos(u1) * r0, math.sin(u1) * r0, z),
                   (math.cos(u1) * r1, math.sin(u1) * r1, z), (math.cos(u0) * r1, math.sin(u0) * r1, z)]
            if r0 == 0: uquad(B, [(0, 0, z), pts[2], pts[3], (0.01, 0.01, z)], col, mi)
            else: uquad(B, pts, col, mi)
    # glassy sheen spots
    for i in range(10):
        a = rnd.uniform(0, math.tau); r = rnd.uniform(20, 110)
        B.box((math.cos(a) * r, math.sin(a) * r, z + 0.4), (rnd.uniform(8, 18), rnd.uniform(6, 14), 0.3), GLASS_LT, mi, rot=a)
    # eight black ejecta RAYS from the centre out over the floor
    for i in range(8):
        a = i * math.tau / 8 + rnd.uniform(-0.15, 0.15)
        L = rnd.uniform(110, 138); w0, w1 = 7.0, 2.0
        ca, sa = math.cos(a), math.sin(a)
        nx, ny = -sa, ca
        p0 = (ca * 30, sa * 30); p1 = (ca * L, sa * L)
        uquad(B, [(p0[0] + nx * w0, p0[1] + ny * w0, z + 0.8), (p1[0] + nx * w1, p1[1] + ny * w1, z + 0.8),
                (p1[0] - nx * w1, p1[1] - ny * w1, z + 0.8), (p0[0] - nx * w0, p0[1] - ny * w0, z + 0.8)], EJECTA, mi)
    B.finish("lib_crater_floor_pg11", ao=0.2)


@model
def lib_meteor_core_pg11():
    rnd = random.Random(SEED11 + 3)
    B = Builder(); mi = B.mat(material("meteor_core_pg11_vc"))
    # the fused sand collar it sank into
    B.blob((0, 0, -2), (40, 36, 6), 1, 1.0, SAND, mi, rnd, amp=0.2)
    B.blob((0, 0, 0), (32, 28, 5), 1, 1.0, GLASS, mi, rnd, amp=0.25)
    # the stone: a pitted mass, half under the floor
    B.blob((2, 0, -10), (26, 22, 24), 2, 1.0, METEOR, mi, rnd, amp=0.28)
    B.blob((-10, 6, -6), (14, 12, 14), 1, 1.0, METEOR_DK, mi, rnd, amp=0.3)
    # glowing seams across it
    for i in range(7):
        a = rnd.uniform(0, math.tau); el = rnd.uniform(0.2, 1.1)
        r = 23.0
        c = Vector((2 + math.cos(a) * math.cos(el) * r, math.sin(a) * math.cos(el) * r, -2 + math.sin(el) * r * 0.9))
        f = B.box((0, 0, 0), (rnd.uniform(8, 16), 1.2, 1.0), GLOW if i % 2 else GLOW2, mi)
        q = Vector((1, 0, 0)).rotation_difference(Vector((-math.sin(a), math.cos(a), rnd.uniform(-0.6, 0.6))).normalized())
        for v in {v for fc in f for v in fc.verts}: v.co = q @ v.co + c
    # glass splinters thrown up round it
    for i in range(9):
        a = i * math.tau / 9 + rnd.uniform(-0.2, 0.2); r = rnd.uniform(30, 44)
        f = B.cyl((math.cos(a) * r, math.sin(a) * r, -1), 2.2, 0.2, rnd.uniform(7, 14), 4, GLASS_LT, mi)
        lean = Vector((math.cos(a) * 0.5, math.sin(a) * 0.5, 1)).normalized()
        q = Vector((0, 0, 1)).rotation_difference(lean)
        base = Vector((math.cos(a) * r, math.sin(a) * r, -1))
        for v in {v for fc in f for v in fc.verts}: v.co = q @ (v.co - base) + base
    B.finish("lib_meteor_core_pg11", ao=0.35)


manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_pg11.py", "seed": SEED11,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_pg11_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
