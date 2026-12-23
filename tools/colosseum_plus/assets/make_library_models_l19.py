# COLOSSEUM+ asset library (LEGENDS round 19): ORIGINAL models for DRAGONSPINE RIFT (COLOSSEUM_PLUS.md 9 #32: "crystal fault
# terrain") - built headless from code (no disc data; seeded, so a run rebuilds the same files):
#   * lib_crystal_spine   a tall fault crystal: a leaning hexagonal prism with a faceted point, two smaller prisms out of its
#                         foot, a broken rock collar (the rift's pale violet quartz)
#   * lib_crystal_cluster a low cluster of seven prisms of mixed height round a rock nub
#   * lib_dragon_spine    the DRAGON'S SPINE: a row of giant fossil vertebrae arching out of the rock - each a body with two
#                         wing-like processes and a tall spine, the row bending down into the ground at both ends
#   * lib_roost_nest      a dragon roost: a ring of piled rock slabs and bleached branches round a shallow scoop
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y.
#   blender.exe -b --factory-startup --python make_library_models_l19.py -- <outdir> [name,name,...]
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])
MODELS.clear()
SEED19 = 1919

QZ = [hx("#B9A6E6"), hx("#D6C8F5"), hx("#9C86D6"), hx("#E8E0FF")]
QZ_DK = hx("#6E5AA6")
ROCK, ROCK_DK = hx("#7E7468"), hx("#544C44")
BONE, BONE_DK = hx("#E6DCC4"), hx("#B8AA8C")


def prism(B, mi, base, axis, r, h, col, tip=0.35, seg=6, rnd=None):
    """a hexagonal crystal prism from `base` along `axis` (unit Vector), radius r, length h, a faceted point"""
    bm = B.bm
    z = Vector((0, 0, 1))
    q = z.rotation_difference(axis.normalized())
    def P(x, y, zz): return q @ Vector((x, y, zz)) + base
    ring0 = [bm.verts.new(P(math.cos(k * math.tau / seg) * r, math.sin(k * math.tau / seg) * r, 0)) for k in range(seg)]
    ring1 = [bm.verts.new(P(math.cos(k * math.tau / seg) * r * 0.92, math.sin(k * math.tau / seg) * r * 0.92, h * (1 - tip))) for k in range(seg)]
    apex = bm.verts.new(P((rnd.uniform(-0.2, 0.2) * r) if rnd else 0, 0, h))
    faces = []
    for k in range(seg):
        j = (k + 1) % seg
        faces.append(bm.faces.new([ring0[k], ring0[j], ring1[j], ring1[k]]))
        faces.append(bm.faces.new([ring1[k], ring1[j], apex]))
    B.tag(faces, col, mi)


@model
def lib_crystal_spine():
    rnd = random.Random(SEED19 + 1)
    B = Builder(); mi = B.mat(material("crystal_spine_vc"))
    prism(B, mi, Vector((0, 0, -2)), Vector((0.12, 0.08, 1)), 7.0, 58, QZ[0], tip=0.22, rnd=rnd)
    prism(B, mi, Vector((6, -3, -1)), Vector((0.6, -0.2, 1)), 3.6, 26, QZ[1], rnd=rnd)
    prism(B, mi, Vector((-6, 2, -1)), Vector((-0.5, 0.3, 1)), 3.2, 22, QZ[2], rnd=rnd)
    prism(B, mi, Vector((2, 6, -1)), Vector((0.2, 0.7, 1)), 2.4, 14, QZ[3], rnd=rnd)
    for k in range(5):
        a = k * math.tau / 5 + 0.4
        B.blob((math.cos(a) * 9, math.sin(a) * 8, 0), (5, 4, 3), 1, 1.0, ROCK if k % 2 else ROCK_DK, mi, rnd, amp=0.25)
    B.finish("lib_crystal_spine", ao=0.25, top=0.4, bounce=0.1)


@model
def lib_crystal_cluster():
    rnd = random.Random(SEED19 + 2)
    B = Builder(); mi = B.mat(material("crystal_cluster_vc"))
    B.blob((0, 0, 0), (7, 6, 3), 1, 1.0, ROCK_DK, mi, rnd, amp=0.25)
    for k in range(7):
        a = k * math.tau / 7 + rnd.uniform(-0.3, 0.3)
        d = Vector((math.cos(a) * 0.6, math.sin(a) * 0.6, 1))
        prism(B, mi, Vector((math.cos(a) * 3, math.sin(a) * 3, 1)), d, rnd.uniform(1.4, 2.6), rnd.uniform(8, 18), QZ[k % 4], rnd=rnd)
    prism(B, mi, Vector((0, 0, 1)), Vector((0, 0, 1)), 2.8, 22, QZ[3], rnd=rnd)
    B.finish("lib_crystal_cluster", ao=0.25, top=0.4, bounce=0.1)


@model
def lib_dragon_spine():
    rnd = random.Random(SEED19 + 3)
    B = Builder(); mi = B.mat(material("dragon_spine_vc"))
    N = 9
    for k in range(N):
        t = k / (N - 1)
        x = -70 + 140 * t
        zc = math.sin(t * math.pi) * 34 - 6
        tilt = math.cos(t * math.pi) * 0.6
        col = BONE if k % 2 == 0 else BONE_DK
        B.blob((x, 0, zc - 4), (5.5, 6.5, 5.0), 1, 1.0, col, mi, rnd, amp=0.12, flat_bottom=False)
        # the two transverse processes and the tall spinous process
        for s in (-1, 1):
            B.box((x, s * 8, zc), (3, 9, 2.2), col, mi, rot=0)
        top = Vector((x - tilt * 6, 0, zc + 16 + 6 * math.sin(t * math.pi)))
        prism(B, mi, Vector((x, 0, zc)), (top - Vector((x, 0, zc))), 2.0, (top - Vector((x, 0, zc))).length, BONE, tip=0.3, seg=5)
    # the ends sink into heaps of rock
    for x in (-74, 74):
        B.blob((x, 0, -2), (14, 12, 6), 1, 1.0, ROCK_DK, mi, rnd, amp=0.3)
    B.finish("lib_dragon_spine", ao=0.3, top=0.35, bounce=0.06)


@model
def lib_roost_nest():
    rnd = random.Random(SEED19 + 4)
    B = Builder(); mi = B.mat(material("roost_nest_vc"))
    for k in range(10):
        a = k * math.tau / 10
        B.box((math.cos(a) * 16, math.sin(a) * 16, 2.5 + (k % 3)), (10, 4, 5), ROCK if k % 2 else ROCK_DK, mi, rot=a + math.pi / 2)
    for k in range(9):
        a = rnd.uniform(0, math.tau)
        p0 = Vector((math.cos(a) * 12, math.sin(a) * 12, 5))
        p1 = Vector((math.cos(a + 0.8) * 20, math.sin(a + 0.8) * 20, 3))
        d = p1 - p0
        prism(B, mi, p0, d, 0.9, d.length, BONE_DK, tip=0.1, seg=4)
    B.blob((0, 0, -1), (12, 12, 2), 1, 1.0, hx("#5C5046"), mi, rnd, amp=0.1)
    B.finish("lib_roost_nest", ao=0.35, top=0.3)


manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_l19.py", "seed": SEED19,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_l19_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
