# COLOSSEUM+ asset library (LEGENDS round 21): ORIGINAL models for THE BROOD WORKS (COLOSSEUM_PLUS.md 9 #28: "Cipher lab /
# garage kit + Mt. Battle rock walls; original incubator racks and the Shadow lamp") - built headless from code (no disc data;
# seeded, so a run rebuilds the same files):
#   * lib_incubator_rack  a steel rack of two shelves, three glass egg cradles on each under orange heat coils, a gauge
#   * lib_egg_crib        a nursery crib: a padded steel tub on legs, an egg in its blanket, a violet bulb on a hooked arm
#   * lib_shadow_lamp     THE SHADOW LAMP: a four-legged steel gantry, a ring truss, a faceted violet glass cage hanging from
#                         it on chains, cables down to the floor (the cradles under it: lib_egg_shells)
#   * lib_egg_shells      three opened eggshells (cracked halves) in a padded tray
#   * lib_vent_valve      a heat-vent valve: a pipe riser with a red hand wheel and a round gauge, a steam stack
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y.
#   blender.exe -b --factory-startup --python make_library_models_l21.py -- <outdir> [name,name,...]
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])
MODELS.clear()
SEED21 = 2121

def c255(t): return tuple(v / 255.0 for v in t)  # the texture makers take 0-1 colours (played: 0-255 tuples baked WHITE textures - the import guard refused them as a disc texture)

STEEL, STEEL_DK, STEEL_LT = hx("#8E969E"), hx("#5A6068"), hx("#BCC4CC")
WHITE = hx("#E4E8EC")
COIL = hx("#F08A3A")
COIL_DK = hx("#A8501E")
GLASS = hx("#BFE6F0")
VIOLET, VIOLET_DK, VIOLET_LT = hx("#7A3FD0"), hx("#3C1E70"), hx("#B890FF")
PAD, PAD_DK = hx("#6E7FA0"), hx("#465472")
EGG, EGG_SPOT = hx("#F2EAD6"), hx("#B9D47C")
SHELL_IN = hx("#D9CFB6")
RED = hx("#C8322C")
GAUGE = hx("#F4F1E6")


def ring(B, mi, c, r, tube, seg, color, z_axis=True):
    """a ring of short cylinders (a truss / a wheel rim) round c in the XY plane"""
    for k in range(seg):
        a0, a1 = k * math.tau / seg, (k + 1) * math.tau / seg
        x0, y0 = c[0] + math.cos(a0) * r, c[1] + math.sin(a0) * r
        x1, y1 = c[0] + math.cos(a1) * r, c[1] + math.sin(a1) * r
        mx, my = (x0 + x1) / 2, (y0 + y1) / 2
        ln = math.hypot(x1 - x0, y1 - y0)
        B.box((mx, my, c[2]), (ln * 1.05, tube, tube), color, mi, rot=math.atan2(y1 - y0, x1 - x0))


def egg(B, mi, c, s, rnd, color=EGG):
    B.blob((c[0], c[1], c[2] + s * 0.62), (s * 0.48, s * 0.48, s * 0.66), 1, 1.0, color, mi, rnd, amp=0.02, flat_bottom=False)


@model
def lib_incubator_rack():
    rnd = random.Random(SEED21 + 1)
    B = Builder(); mi = B.mat(material("incubator_rack_vc", tex_rust("incubator_steel", c255((142, 150, 158)), c255((190, 198, 206)), seed=21, w=36, h=36)))
    mg = B.mat(material("incubator_glass_vc", None, alpha=0.45))
    W, D = 40.0, 14.0
    for sx in (-1, 1):
        for sy in (-1, 1):
            B.box((sx * (W / 2 - 1), sy * (D / 2 - 1), 17), (2, 2, 34), STEEL_DK, mi)
    for z in (2.0, 14.0, 26.0):
        B.box((0, 0, z), (W, D, 1.4), STEEL, mi, bevel=0.2)
    B.box((0, 0, 33.6), (W + 1, D + 1, 1.2), STEEL_DK, mi)
    for z in (3.0, 15.0):
        for k in range(3):
            x = -W / 3 + k * W / 3
            B.cyl((x, 0, z), 5.2, 5.6, 1.6, 8, PAD_DK, mi)
            egg(B, mi, (x, 0, z + 1.2), 6.0, rnd, EGG if k != 1 else hx("#E8F0D0"))
            B.blob((x, 0, z + 4.6), (5.6, 5.6, 5.0), 1, 1.0, GLASS, mg, rnd, amp=0.0, flat_bottom=True)
            # the heat coil over the cradle
            B.box((x, 0, z + 10.6), (8.0, 0.8, 0.8), COIL, mi)
            B.box((x, 0, z + 10.6), (8.0, 0.8, 0.8), COIL_DK, mi, rot=0.9)
    # the gauge and the feed pipe
    B.cyl((W / 2 + 1.5, -D / 2 + 2, 28), 2.2, 2.2, 1.0, 14, GAUGE, mi, rot=(math.pi / 2, 0))
    B.cyl((W / 2 + 1.0, 0, 2), 0.9, 0.9, 30, 8, STEEL_LT, mi)
    B.finish("lib_incubator_rack", ao=0.35, top=0.3)


@model
def lib_egg_crib():
    rnd = random.Random(SEED21 + 2)
    B = Builder(); mi = B.mat(material("egg_crib_vc", tex_canvas("crib_pad", c255((110, 127, 160)), c255((70, 84, 114)), seed=22)))
    mg = B.mat(material("egg_crib_glow_vc", None, alpha=0.75))
    for sx in (-1, 1):
        for sy in (-1, 1):
            B.box((sx * 8, sy * 5, 4), (1.4, 1.4, 8), STEEL_DK, mi)
    B.box((0, 0, 9), (19, 13, 4), STEEL, mi, bevel=0.6)
    B.box((0, 0, 11.4), (16.5, 10.5, 1.6), PAD, mi, bevel=0.4)
    B.box((0, 0, 11.9), (13, 8, 1.2), PAD_DK, mi, bevel=0.4)
    egg(B, mi, (1, 0, 11.8), 7.0, rnd)
    for k in range(5):
        B.blob((rnd.uniform(-1, 3), rnd.uniform(-2, 2), 14.0 + rnd.uniform(0, 3)), (0.8, 0.8, 0.8), 1, 1.0, EGG_SPOT, mi, rnd, amp=0.0, flat_bottom=False)
    # the hooked arm and the violet bulb
    B.box((-8.5, 0, 17), (1.2, 1.2, 16), STEEL_DK, mi)
    B.box((-4.5, 0, 25), (8, 1.2, 1.2), STEEL_DK, mi)
    B.cyl((-0.5, 0, 22.2), 1.6, 2.6, 2.4, 10, STEEL_DK, mi)
    B.blob((-0.5, 0, 20.6), (1.8, 1.8, 1.8), 2, 1.0, VIOLET_LT, mg, rnd, amp=0.0, flat_bottom=False)
    B.finish("lib_egg_crib", ao=0.35, top=0.3)


@model
def lib_shadow_lamp():
    rnd = random.Random(SEED21 + 3)
    B = Builder(); mi = B.mat(material("shadow_lamp_vc", tex_rust("lamp_steel", c255((90, 96, 104)), c255((150, 158, 168)), seed=23)))
    mg = B.mat(material("shadow_lamp_glass_vc", None, alpha=0.7))
    R, H = 32.0, 70.0
    # four legs leaning in, the ring truss on top
    for k in range(4):
        a = k * math.tau / 4 + math.pi / 4
        bx, by = math.cos(a) * (R + 6), math.sin(a) * (R + 6)
        tx, ty = math.cos(a) * R, math.sin(a) * R
        B.cyl((tx, ty, 0), 1.8, 1.5, H, 6, STEEL_DK, mi)
        B.box((bx, by, 0.6), (8, 8, 1.2), STEEL_DK, mi)
        for z in (32,):
            x0, y0 = tx, ty
            a2 = a + math.tau / 4
            x1, y1 = math.cos(a2) * R, math.sin(a2) * R
            B.box(((x0 + x1) / 2, (y0 + y1) / 2, z), (math.hypot(x1 - x0, y1 - y0), 1.2, 1.2), STEEL, mi, rot=math.atan2(y1 - y0, x1 - x0))
    ring(B, mi, (0, 0, H), R, 2.6, 8, STEEL_DK)
    for k in range(4):
        a = k * math.tau / 4
        B.box((math.cos(a) * R / 2, math.sin(a) * R / 2, H), (R, 2, 2), STEEL_DK, mi, rot=a)
    # the chains and the faceted violet cage
    for k in range(3):
        a = k * math.tau / 3
        B.box((math.cos(a) * 5, math.sin(a) * 5, H - 9), (0.8, 0.8, 16), STEEL_LT, mi)
    cz = H - 30
    B.cyl((0, 0, cz + 10), 9, 4, 4, 8, STEEL_DK, mi)
    B.blob((0, 0, cz), (11, 11, 13), 1, 1.0, VIOLET, mg, rnd, amp=0.06, flat_bottom=False, smooth=False)
    B.blob((0, 0, cz), (6, 6, 7), 1, 1.0, VIOLET_LT, mi, rnd, amp=0.0, flat_bottom=False)
    for k in range(4):
        a = k * math.tau / 4
        B.box((math.cos(a) * 10.5, math.sin(a) * 10.5, cz), (1.0, 1.0, 26), STEEL_DK, mi)
    B.cyl((0, 0, cz - 15), 4, 9, 3, 8, STEEL_DK, mi)
    # cables snaking to the floor, the three cradles under the lamp
    for k in range(3):
        a = k * math.tau / 3 + 0.4
        for j in range(2):
            t = j
            x = math.cos(a) * (6 + 30 * t) + math.sin(t * 6) * 1.5
            y = math.sin(a) * (6 + 30 * t)
            z = (cz - 16) * (1 - t) ** 1.6 + 0.6
            B.box((x, y, z), (8.0, 1.2, 1.2), hx("#2A2A30"), mi, rot=a)
    # (the three cradles under it are lib_egg_shells' trays, placed beside the lamp in the room)
    B.finish("lib_shadow_lamp", ao=0.35, top=0.3)


@model
def lib_egg_shells():
    rnd = random.Random(SEED21 + 4)
    B = Builder(); mi = B.mat(material("egg_shells_vc"))
    B.box((0, 0, 1.0), (22, 10, 2.0), STEEL, mi, bevel=0.4)
    B.box((0, 0, 2.2), (20, 8.5, 0.8), PAD_DK, mi, bevel=0.3)
    for k in range(3):
        x = -6.5 + k * 6.5
        # a cracked lower half: a cup with a jagged rim
        n = 7
        for j in range(n):
            a = j * math.tau / n
            h = 2.6 + rnd.uniform(0, 2.2)
            B.box((x + math.cos(a) * 2.5, math.sin(a) * 2.5, 2.6 + h / 2), (1.7, 0.5, h), EGG if j % 2 == 0 else SHELL_IN, mi, rot=a + math.pi / 2)
        B.cyl((x, 0, 2.6), 2.6, 2.4, 0.6, 10, SHELL_IN, mi)
        # a broken cap lying beside it
        B.blob((x + 1.5, 3.2, 3.2), (1.8, 1.4, 0.9), 1, 1.0, EGG, mi, rnd, amp=0.15, flat_bottom=True)
    B.finish("lib_egg_shells", ao=0.4, top=0.3)


@model
def lib_vent_valve():
    rnd = random.Random(SEED21 + 5)
    B = Builder(); mi = B.mat(material("vent_valve_vc", tex_rust("valve_steel", c255((120, 126, 134)), c255((176, 182, 190)), seed=25)))
    B.box((0, 0, 0.6), (12, 8, 1.2), STEEL_DK, mi)
    B.cyl((0, 0, 0), 2.4, 2.4, 30, 10, STEEL, mi)
    B.cyl((0, 0, 30), 3.2, 2.2, 3, 10, STEEL_DK, mi)
    B.cyl((0, 0, 14), 3.6, 3.6, 4, 12, STEEL_DK, mi)
    # the hand wheel (red) facing front
    for k in range(10):
        a = k * math.tau / 10
        B.box((math.cos(a) * 5.0, -5.0, 16 + math.sin(a) * 5.0), (3.2, 1.2, 1.2), RED, mi, rot=0)
    for k in range(3):
        a = k * math.tau / 3
        B.box((math.cos(a) * 2.4, -4.6, 16 + math.sin(a) * 2.4), (5.0, 0.8, 0.8), RED, mi, rot=0)
    B.box((0, -3.0, 16), (1.6, 4.0, 1.6), STEEL_DK, mi)
    # the round gauge
    B.cyl((4.5, -1, 24), 2.6, 2.6, 1.0, 14, GAUGE, mi, rot=(math.pi / 2, 0))
    B.box((4.5, -1.6, 24.4), (0.3, 0.2, 2.0), RED, mi, rot=0)
    # the steam stack
    B.cyl((-4.5, 2, 0), 1.4, 1.4, 34, 8, STEEL_LT, mi)
    B.cyl((-4.5, 2, 34), 2.0, 1.4, 2.0, 8, STEEL_DK, mi)
    B.finish("lib_vent_valve", ao=0.35, top=0.3)


manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_l21.py", "seed": SEED21,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_l21_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
