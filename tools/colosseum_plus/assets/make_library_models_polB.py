# COLOSSEUM+ asset library (POLISH B, 2026-12-21; user: "make sure ... the models aren't primitive"): ORIGINAL models for
# polish B's rooms, built headless from code (no disc data, no reference image; seeded).
#   * lib_handcar_polB   the ore line's RAIL HANDCAR (I7 Under B4's siding: it stood as a scaled metal box on two wagon
#                        wheels): a plank deck on a riveted steel frame, four flanged spoked wheels on axles, the pump stand
#                        (an A-frame), the see-saw walking beam with a T-handle at each end, a brake lever, a tool box, a lamp
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y (faces the field camera at f 0); the
# handcar runs along X (its rails), so a room turns it with f to lie along its track.
# Run (TEMP / config on a scratch drive, see the kit's run_blender.ps1):
#   blender.exe -b --factory-startup --python make_library_models_polB.py -- <outdir> [name,name,...]
# then: python pack_glb.py <outdir>/lib_handcar_polB.glb  (each file < 64 KB)
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])   # PAL, hx, reset, material, Builder, export, model, MODELS, OUT, ONLY
MODELS.clear()
SEEDB = 2112

WOOD, WOOD_DK, WOOD_LT = hx("#7E5C3E"), hx("#553C28"), hx("#9C7A56")
STEEL, STEEL_DK, STEEL_LT = hx("#55595E"), hx("#303236"), hx("#80858A")
RUST, RUST_DK = hx("#8A4C2E"), hx("#5C3220")
LAMP, RED, BRASS = hx("#FFE0A0"), hx("#A83A2C"), hx("#B89048")


def beam(B, a, b, w, color, mi, h=None):
    """a square bar from point a to point b, w thick (h tall: a flat bar)"""
    a, b = Vector(a), Vector(b)
    d = b - a
    L = d.length
    if L < 1e-4: return
    faces = B.box((0, 0, 0), (w, h or w, L), color, mi)
    q = Vector((0, 0, 1)).rotation_difference(d.normalized())
    mid = (a + b) / 2
    for v in {v for f in faces for v in f.verts}:
        v.co = q @ v.co + mid


def wheel(B, x, y, r, mi, side):
    """a flanged rail wheel in the XZ plane at (x, y): rim, flange, hub, six spokes"""
    zc = r
    B.cyl((x, y, zc), r, r, 1.6, 9, STEEL, mi, rot=(math.pi / 2, 0))
    B.cyl((x, y + side * 1.0, zc), r + 0.9, r + 0.9, 0.6, 9, STEEL_DK, mi, rot=(math.pi / 2, 0))
    B.cyl((x, y - side * 0.9, zc), 1.1, 1.1, 1.0, 6, STEEL_LT, mi, rot=(math.pi / 2, 0))
    for k in range(4):
        a = k * math.pi / 2 + 0.3
        beam(B, (x, y - side * 0.85, zc), (x + math.cos(a) * (r - 0.6), y - side * 0.85, zc + math.sin(a) * (r - 0.6)), 0.7, STEEL_DK, mi)


@model
def lib_handcar_polB():
    rnd = random.Random(SEEDB)
    B = Builder(); mi = B.mat(material("handcar_polB_vc"))
    L, W, R = 34.0, 16.0, 3.6          # deck length (X), width (Y), wheel radius
    dz = R * 2 + 1.0                    # deck underside
    # the steel frame: two side channels, cross members, the axle boxes
    for s in (-1, 1):
        B.box((0, s * (W / 2 - 1.5), dz - 0.6), (L - 2, 1.4, 1.6), STEEL_DK, mi)
        for x in (-11, 11):
            B.box((x, s * (W / 2 - 1.5), R), (2.6, 1.8, 2.4), STEEL, mi)
    for x in (-15, -5, 5, 15):
        B.box((x, 0, dz - 0.6), (1.2, W - 2, 1.2), STEEL_DK, mi)
    # axles + four wheels
    for x in (-11, 11):
        B.cyl((x, 0, R), 0.7, 0.7, W - 1, 5, STEEL_LT, mi, rot=(math.pi / 2, 0))
        for s in (-1, 1):
            wheel(B, x, s * (W / 2 - 0.3), R, mi, s)
    # the plank deck: boards across, each a touch different, a kick rail round the edge
    n = 7
    for k in range(n):
        x0 = -L / 2 + k * (L / n)
        c = (WOOD, WOOD_DK, WOOD_LT)[rnd.randrange(3)]
        B.box((x0 + L / n / 2, 0, dz + 0.6), (L / n - 0.35, W, 1.1 + rnd.uniform(-0.1, 0.1)), c, mi)
    for s in (-1, 1):
        B.box((0, s * (W / 2 - 0.4), dz + 1.6), (L, 0.8, 0.9), WOOD_DK, mi)
    for x in (-L / 2 + 0.4, L / 2 - 0.4):
        B.box((x, 0, dz + 1.6), (0.8, W, 0.9), WOOD_DK, mi)
    # the pump stand: an A-frame at mid-deck, its bearing on top
    top = dz + 11.0
    for s in (-1, 1):
        beam(B, (-4.5, s * 3.0, dz + 1.1), (0, s * 1.4, top), 1.3, STEEL, mi)
        beam(B, (4.5, s * 3.0, dz + 1.1), (0, s * 1.4, top), 1.3, STEEL, mi)
    B.box((0, 0, dz + 2.0), (10, 7, 1.0), STEEL_DK, mi)            # its foot plate
    B.cyl((0, 0, top), 1.3, 1.3, 4.0, 8, STEEL_LT, mi, rot=(math.pi / 2, 0))
    # the walking beam (tilted a little: someone left it mid-stroke) and its T-handles
    tilt = math.radians(9)
    half = 15.0
    ax, az = math.cos(tilt) * half, math.sin(tilt) * half
    beam(B, (-ax, 0, top - az), (ax, 0, top + az), 1.5, WOOD_DK, mi, h=2.0)
    for sx, sz in ((-ax, top - az), (ax, top + az)):
        B.cyl((sx, 0, sz + 0.2), 0.7, 0.7, 10.0, 6, WOOD_LT, mi, rot=(math.pi / 2, 0))
        B.cyl((sx, 0, sz + 0.2), 0.9, 0.9, 1.4, 6, STEEL_DK, mi, rot=(math.pi / 2, 0))
    # the drive rod down to a crank on the front axle
    beam(B, (4.0, 0, top - 0.2), (10.0, 0, R + 1.5), 0.8, STEEL_DK, mi)
    B.cyl((11, 0, R), 2.2, 2.2, 1.0, 10, RUST, mi, rot=(math.pi / 2, 0))
    # a brake lever at the back corner, a tool box, a lamp on a short post at the front
    beam(B, (-15.0, W / 2 - 2.5, dz + 1.1), (-17.5, W / 2 - 2.5, dz + 9.0), 0.8, RED, mi)
    B.box((-17.6, W / 2 - 2.5, dz + 9.2), (1.6, 1.6, 1.0), STEEL_DK, mi)
    B.box((-11, -(W / 2 - 3.2), dz + 2.6), (6.0, 3.2, 3.0), RUST, mi, bevel=0.3)
    B.box((-11, -(W / 2 - 3.2), dz + 4.2), (6.4, 3.6, 0.4), RUST_DK, mi)
    beam(B, (15.5, -(W / 2 - 2.0), dz + 1.1), (15.5, -(W / 2 - 2.0), dz + 7.0), 0.7, STEEL_DK, mi)
    B.box((15.5, -(W / 2 - 2.0), dz + 8.2), (2.2, 2.2, 2.4), BRASS, mi)
    B.box((15.5, -(W / 2 - 3.2), dz + 8.2), (1.4, 0.3, 1.6), LAMP, mi)
    B.finish("lib_handcar_polB", ao=0.42)


# ---- run -----------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_polB.py", "seed": SEEDB,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_polB_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
