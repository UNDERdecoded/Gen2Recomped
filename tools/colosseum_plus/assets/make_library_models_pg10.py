# COLOSSEUM+ asset library (POSTGAME round 10, 2026-12-22): an ORIGINAL model for R13 THE STAR TRAIL (E8's road segment,
# Watchtower Mesa -> Starfall Basin; COLOSSEUM_PLUS.md 15.3 "the meteor scar, an astronomer's van") - built headless from
# code (no disc data, no reference image; seeded, so a run rebuilds the same file):
#   * lib_star_van_pg10   the STARGAZERS' VAN: a high-roofed camper van in faded cream with a sky-blue band, a cab with a
#                         windscreen and side windows, four wheels with hub caps, a roof deck with a rolled-back hatch and a
#                         short reflector telescope on a fork mount, a ladder up the back, a solar panel, a whip antenna,
#                         a striped side awning on two poles over a folding chart table with a lamp, and a step at the
#                         side door
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y (the van's door side faces the field
# camera at f 0); the van runs along X (the cab at +X).
#   blender.exe -b --factory-startup --python make_library_models_pg10.py -- <outdir> [name,name,...]
# then: python pack_glb.py <outdir>/<name>.glb  (each file < 64 KB)
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])   # PAL, hx, reset, material, Builder, export, model, MODELS, OUT, ONLY
MODELS.clear()
SEED10 = 1013

CREAM, CREAM_DK, CREAM_LT = hx("#D8CCB0"), hx("#A89A7C"), hx("#EEE4CC")
SKY, SKY_DK = hx("#4C86A8"), hx("#2E5670")
STEEL, STEEL_DK, STEEL_LT = hx("#5E6266"), hx("#33363A"), hx("#9CA1A6")
RUBBER = hx("#262422")
GLASS, GLASS_DK = hx("#8EB8C8"), hx("#4A6A78")
CANVAS, CANVAS_B = hx("#E2D6B6"), hx("#C0583C")
WOOD, WOOD_DK = hx("#86623E"), hx("#5A4028")
SCOPE, SCOPE_DK = hx("#E8E8E2"), hx("#3A3E44")
SOLAR = hx("#23324A")
LAMP = hx("#F4D890")
RUST = hx("#8A5A3A")


def bar(B, a, b, w, color, mi, h=None):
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


def wheel(B, x, y, z, r, w, mi):
    """a road wheel rolling along X (y = the outer face's side sign * offset)"""
    yy = y + math.copysign(w / 2, y)
    B.cyl((x, yy, z), r, r, w, 8, RUBBER, mi, rot=(math.pi / 2, 0))
    B.cyl((x, yy + math.copysign(0.25, y), z), r * 0.55, r * 0.55, w + 0.5, 6, STEEL_LT, mi, rot=(math.pi / 2, 0))


@model
def lib_star_van_pg10():
    rnd = random.Random(SEED10 + 1)
    B = Builder(); mi = B.mat(material("star_van_pg10_vc"))
    L, W = 52.0, 20.0          # length (X: the cab at +X), width (Y)
    Z0 = 5.0                   # the body's floor over the ground
    # the chassis and the bumpers
    B.box((0, 0, Z0 - 1.0), (L - 4, W - 4, 2.0), STEEL_DK, mi)
    B.box((L / 2 + 0.2, 0, Z0 + 0.6), (1.6, W - 1, 2.4), STEEL, mi)       # front bumper
    B.box((-L / 2 - 0.2, 0, Z0 + 0.6), (1.6, W - 1, 2.4), STEEL, mi)      # rear bumper
    # the wheels (four) under arches
    for x in (L / 2 - 9.0, -L / 2 + 9.0):
        for s in (-1, 1):
            wheel(B, x, s * (W / 2 - 2.6), 4.6, 4.6, 3.0, mi)
    # the BODY: the living box (rear two thirds) and the lower cab nose
    BX0, BX1 = -L / 2 + 0.5, L / 2 - 12.0
    B.box(((BX0 + BX1) / 2, 0, Z0 + 9.5), (BX1 - BX0, W, 17.0), CREAM, mi)
    B.box((L / 2 - 6.0, 0, Z0 + 4.5), (12.0, W - 0.4, 9.0), CREAM, mi)  # the cab's lower nose
    B.box((L / 2 - 7.5, 0, Z0 + 12.0), (9.0, W - 0.8, 6.0), CREAM, mi)            # the cab's upper part
    # the slanted windscreen (a sloped quad strip) and the cab's side windows
    wx0, wx1 = L / 2 - 3.0, L / 2 - 6.0
    B.quad([(wx0, -W / 2 + 1.2, Z0 + 9.2), (wx0, W / 2 - 1.2, Z0 + 9.2), (wx1, W / 2 - 1.2, Z0 + 14.6), (wx1, -W / 2 + 1.2, Z0 + 14.6)], GLASS, mi)
    B.quad([(wx0 + 0.3, -W / 2 + 0.6, Z0 + 8.8), (wx0 + 0.3, W / 2 - 0.6, Z0 + 8.8), (wx0, W / 2 - 0.6, Z0 + 9.2), (wx0, -W / 2 + 0.6, Z0 + 9.2)], STEEL_DK, mi)
    for s in (-1, 1):
        B.box((L / 2 - 8.0, s * (W / 2 - 0.25), Z0 + 12.2), (6.0, 0.4, 4.2), GLASS, mi)
        B.box((L / 2 - 1.0, s * (W / 2 - 2.6), Z0 + 5.6), (0.6, 3.0, 1.6), LAMP, mi)   # headlamps
        B.box((L / 2 - 11.0, s * (W / 2 + 1.0), Z0 + 11.6), (0.6, 1.4, 2.4), STEEL_DK, mi)  # mirror
    B.box((L / 2 - 0.2, 0, Z0 + 5.0), (0.6, 8.0, 3.0), STEEL_DK, mi)                   # the grille
    # the SKY-BLUE band round the body, a thin cream pin line, the side windows of the living box
    for s in (-1, 1):
        B.box(((BX0 + BX1) / 2, s * (W / 2 + 0.05), Z0 + 6.0), (BX1 - BX0 - 0.6, 0.3, 2.6), SKY, mi)
        B.box((L / 2 - 6.0, s * (W / 2 - 0.15), Z0 + 6.0), (11.6, 0.3, 2.6), SKY, mi)
        for x in (-14.0, -2.0):
            B.box((x, s * (W / 2 + 0.08), Z0 + 12.4), (7.0, 0.3, 4.4), GLASS_DK, mi)
    B.box(((BX0 + BX1) / 2 - 2.0, W / 2 + 0.08, Z0 + 13.0), (6.0, 0.3, 4.0), GLASS_DK, mi)
    # the SIDE DOOR on the camera side (-Y), its step and grab bar; a star painted on the door
    dx = 8.0
    B.box((dx, -W / 2 - 0.1, Z0 + 7.5), (7.2, 0.3, 13.6), CREAM_LT, mi)
    B.box((dx, -W / 2 - 0.25, Z0 + 11.4), (5.0, 0.3, 3.2), GLASS_DK, mi)
    B.box((dx, -W / 2 - 1.8, Z0 - 0.6), (8.0, 3.2, 0.8), STEEL, mi)                      # the step
    bar(B, (dx - 3.2, -W / 2 - 0.8, Z0 + 3.0), (dx - 3.2, -W / 2 - 0.8, Z0 + 11.0), 0.5, STEEL_LT, mi)
    for k in range(5):                                                                    # a five-point star (two quads a point)
        a = math.pi / 2 + k * math.tau / 5
        cx, cz = dx, Z0 + 5.2
        p0 = (cx + math.cos(a) * 2.4, -W / 2 - 0.3, cz + math.sin(a) * 2.4)
        pl = (cx + math.cos(a - 0.63) * 0.95, -W / 2 - 0.3, cz + math.sin(a - 0.63) * 0.95)
        pr = (cx + math.cos(a + 0.63) * 0.95, -W / 2 - 0.3, cz + math.sin(a + 0.63) * 0.95)
        B.quad([(cx, -W / 2 - 0.3, cz), pl, p0, pr], LAMP, mi)
    # the ROOF DECK over the living box: a rail, the rolled-back hatch, the telescope on its fork, a solar panel
    RZ = Z0 + 18.0
    B.box(((BX0 + BX1) / 2, 0, RZ + 0.4), (BX1 - BX0 - 2.0, W - 2.0, 0.8), CREAM_DK, mi)
    for s in (-1, 1):
        bar(B, (BX0 + 1.5, s * (W / 2 - 1.2), RZ + 2.6), (BX1 - 1.5, s * (W / 2 - 1.2), RZ + 2.6), 0.5, STEEL, mi)
    B.box((-4.0, 0, RZ + 1.0), (10.0, 10.0, 0.6), STEEL_DK, mi)                           # the hatch opening's rim
    B.cyl((-10.6, 5.6, RZ + 2.0), 1.6, 1.6, 11.2, 8, CREAM_LT, mi, rot=(math.pi / 2, 0))   # the hatch cover rolled up
    # the fork mount and the telescope tube (aimed up toward the sky, along +X)
    B.cyl((-4.0, 0, RZ + 1.2), 1.6, 1.4, 2.4, 8, STEEL_DK, mi)
    for s in (-1, 1):
        bar(B, (-4.0, s * 2.4, RZ + 3.2), (-4.0, s * 2.4, RZ + 7.4), 0.8, STEEL_DK, mi)
    B.box((-4.0, 0, RZ + 3.2), (2.0, 5.6, 0.8), STEEL_DK, mi)
    tube = B.cyl((0, 0, 0), 2.1, 2.1, 13.0, 8, SCOPE, mi)
    q = Vector((0, 0, 1)).rotation_difference(Vector((0.62, 0.0, 0.78)).normalized())
    for v in {v for f in tube for v in f.verts}:
        v.co = q @ (v.co - Vector((0, 0, 4.0))) + Vector((-4.0, 0, RZ + 7.0))
    cap = B.cyl((0, 0, 0), 2.3, 2.3, 1.4, 8, SCOPE_DK, mi)
    for v in {v for f in cap for v in f.verts}:
        v.co = q @ (v.co + Vector((0, 0, 8.6))) + Vector((-4.0, 0, RZ + 7.0))
    B.box((12.0, 0, RZ + 1.2), (12.0, 13.0, 0.4), SOLAR, mi)                                 # the solar panel
    bar(B, (BX1 - 3.0, 7.0, RZ + 0.8), (BX1 - 3.6, 7.4, RZ + 22.0), 0.3, STEEL_DK, mi)      # whip antenna
    # the LADDER up the back
    for s in (-1, 1):
        bar(B, (BX0 - 0.8, s * 2.2, Z0 + 1.0), (BX0 - 0.8, s * 2.2, RZ + 2.6), 0.5, STEEL, mi)
    for k in range(4):
        B.box((BX0 - 0.8, 0, Z0 + 3.0 + k * 4.0), (0.4, 4.4, 0.4), STEEL_LT, mi)
    for s in (-1, 1):
        B.box((BX0 - 0.1, s * (W / 2 - 1.4), Z0 + 9.0), (0.4, 1.8, 2.4), CANVAS_B, mi)   # tail lamps
    # the spare wheel on the back
    B.cyl((BX0 - 0.4, -5.6, Z0 + 6.0), 3.4, 3.4, 1.6, 8, RUBBER, mi, rot=(0, -math.pi / 2))
    # the STRIPED AWNING out over the camera side, on two poles, guy lines to pegs
    AZ = RZ - 1.0
    ax0, ax1 = -20.0, 4.0
    out = 14.0
    nst = 4
    for k in range(nst):
        x0 = ax0 + (ax1 - ax0) * k / nst; x1 = ax0 + (ax1 - ax0) * (k + 1) / nst
        col = CANVAS if k % 2 == 0 else CANVAS_B
        B.quad([(x0, -W / 2 - 0.4, AZ), (x1, -W / 2 - 0.4, AZ), (x1, -W / 2 - out, AZ - 3.4), (x0, -W / 2 - out, AZ - 3.4)], col, mi)
        B.quad([(x0, -W / 2 - out, AZ - 3.4), (x1, -W / 2 - out, AZ - 3.4), (x1, -W / 2 - out, AZ - 5.0), (x0, -W / 2 - out, AZ - 5.0)], col, mi)
    B.cyl((ax0 - 0.6, -W / 2 - 0.2, AZ - 0.6), 0.9, 0.9, ax1 - ax0 + 1.2, 8, CANVAS_B, mi, rot=(0, math.pi / 2))
    for x in (ax0 + 0.5, ax1 - 0.5):
        bar(B, (x, -W / 2 - out, -0.5), (x, -W / 2 - out, AZ - 3.2), 0.6, STEEL, mi)
        bar(B, (x, -W / 2 - out, AZ - 3.4), (x + (2.5 if x > 0 else -2.5), -W / 2 - out - 6.0, 0.2), 0.2, CANVAS_B, mi)
    # under the awning: a folding CHART TABLE with a star chart, a small tripod scope
    tx, ty = -9.0, -W / 2 - 7.5
    B.box((tx, ty, 7.0), (10.0, 6.0, 0.6), WOOD, mi)
    for sx in (-1, 1):
        B.box((tx + sx * 4.0, ty, 3.4), (0.5, 5.0, 6.8), STEEL_DK, mi)   # trestle legs
    B.box((tx - 1.0, ty, 7.4), (6.0, 4.2, 0.15), hx("#1E2A48"), mi)                       # the chart (night blue)
    for sx in ():
        sxp = tx + sx * 7.0
        B.cyl((sxp, ty, 4.2), 1.6, 1.6, 0.6, 8, CANVAS_B, mi)
        for k in range(3):
            a = k * math.tau / 3
            bar(B, (sxp + math.cos(a) * 1.2, ty + math.sin(a) * 1.2, 0.0), (sxp, ty, 4.2), 0.3, STEEL_DK, mi)
    px, py = 2.0, -W / 2 - 10.0
    for k in range(3):
        a = k * math.tau / 3 + 0.4
        bar(B, (px + math.cos(a) * 2.6, py + math.sin(a) * 2.6, 0.0), (px, py, 8.0), 0.35, STEEL_DK, mi)
    st = B.cyl((0, 0, 0), 0.9, 0.9, 6.0, 8, SCOPE, mi)
    q2 = Vector((0, 0, 1)).rotation_difference(Vector((0.5, -0.3, 0.8)).normalized())
    for v in {v for f in st for v in f.verts}:
        v.co = q2 @ (v.co - Vector((0, 0, 2.0))) + Vector((px, py, 8.6))
    # dust on the lower panels, a dent of rust at the rear arch
    for k in range(0):
        x = rnd.uniform(-L / 2 + 3, L / 2 - 14); s = rnd.choice((-1, 1))
        B.box((x, s * (W / 2 + 0.06), Z0 + rnd.uniform(1.2, 2.6)), (rnd.uniform(2.0, 5.0), 0.3, rnd.uniform(0.8, 1.6)), CREAM_DK, mi)
    B.finish("lib_star_van_pg10", ao=0.42)


# ---- run -----------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_pg10.py", "seed": SEED10,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_pg10_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
