# COLOSSEUM+ asset library (CPLUS-MINE-4, 2026-12-26, "-- cpmine4"): ORIGINAL models for the deep levels of chapter I9 THE
# BRIGHTVEIN (docs/colosseum/COLOSSEUM_PLUS.md "I9 The Brightvein"; quests/i9.lua) - B4 THE WORKS and B5 THE HEARTVEIN.
# USER 2026-12-26: "make sure it's highly detailed, polished and not cluttered":
#   * lib_i9_shadow_s / _m   SHADOW CRYSTAL clusters: black-violet hex prisms with a red ember core (the press's output)
#   * lib_i9_press           the INVERSION PRESS: twin columns + crosshead, the ram, a violet field ring, red core, the intake chute
#   * lib_i9_conveyor        a CONVEYOR run (frame, rollers, belt, gold crystal riding it) 60 u long
#   * lib_i9_vat             a CONCENTRATE VAT: a riveted tank with a violet sight glass, a gauge, pipe stubs, a catwalk ring
#   * lib_i9_cradle          a DOSING CRADLE: a tilted bed under a glass canopy, a violet feed line, a status lamp
#   * lib_i9_emitter         an INVERSION EMITTER: a strut tripod, a dish, a violet lens, coils, a cable
#   * lib_i9_heartstone      THE HEARTSTONE: the mother crystal, gold at the root and two-thirds violet above (~70 u tall)
#   * lib_i9_heartstone_gold the same, relit - gold all the way up
# Units: 1 BU = 1 field unit. Blender Z up, exported Y up; FRONT = -Y. Original geometry from code; no disc data. Seeded.
#   blender.exe -b --factory-startup --python make_library_models_i9b.py -- <outdir> [name,name,...]
import os, sys, json
_here = os.path.dirname(os.path.abspath(__file__))
_src9 = open(os.path.join(_here, "make_library_models_i9.py"), encoding="utf-8").read()
exec(_src9.split("# ---- run")[0])   # the base kit + the i9 palette and helpers (tube, prism, wheel, cluster, ...)
MODELS.clear()
SEED = 919

VIOLET, VIOLET_DK, VIOLET_LT = hx("#5B2A86"), hx("#2A1240"), hx("#9A5CD0")
EMBER, EMBER_HOT = hx("#D2344A"), hx("#FF8A7A")
INK = hx("#16101E")
PANEL, PANEL_DK = hx("#6C6E78"), hx("#44464E")
GLASS_V = hx("#B48AE8")
SCREEN = hx("#7FD8E8")


def shadow_cluster(B, mi, rnd, n, scale):
    for k in range(3):
        r = scale * rnd.uniform(3.0, 4.4)
        B.blob((rnd.uniform(-1, 1) * scale * 2.0, rnd.uniform(-1, 1) * scale * 1.5, -0.6), (r, r * 0.8, r * 0.5), 1, 0.8,
               [ROCK_DK, ROCKC, ROCK_DK][k], mi, rnd=rnd, amp=0.3, smooth=False)
    cols = [VIOLET, VIOLET_DK, INK, VIOLET, VIOLET_LT, VIOLET_DK]
    for k in range(n):
        a = rnd.uniform(0, 2 * math.pi)
        lean = rnd.uniform(0.15, 0.7) if k else 0.06
        d = Vector((math.cos(a) * lean, math.sin(a) * lean, 1.0))
        off = scale * rnd.uniform(0.0, 2.5) if k else 0.0
        base = (math.cos(a) * off, math.sin(a) * off, scale * 0.6)
        r = scale * (rnd.uniform(0.9, 1.25) if k else 1.5)
        ln = scale * (rnd.uniform(3.6, 7.4) if k else 9.0) * (1.0 - 0.35 * off / (scale * 2.5 + 1e-6))
        sh = cols[k % len(cols)]
        # a red ember tip on every third prism: the core light showing through
        prism(B, base, d, r, ln, sh, EMBER_HOT if k % 3 == 0 else VIOLET_LT, mi, twist=rnd.uniform(0, 1),
              facecols=[sh, VIOLET_DK, sh, EMBER if k % 3 == 0 else INK, sh, VIOLET_LT])


@model
def lib_i9_shadow_s():
    B = Builder(); mi = vc(B, "shadow"); shadow_cluster(B, mi, random.Random(SEED + 1), 6, 1.0)
    B.finish("lib_i9_shadow_s", ao=0.2, top=0.12, bounce=0.1)


@model
def lib_i9_shadow_m():
    B = Builder(); mi = vc(B, "shadow"); shadow_cluster(B, mi, random.Random(SEED + 2), 10, 1.7)
    B.finish("lib_i9_shadow_m", ao=0.2, top=0.12, bounce=0.1)


@model
def lib_i9_press():
    B = Builder(); mi = vc(B, "press")
    # the bed plate, hazard bands, the anvil block with the red core window
    B.box((0, 0, 1.5), (40.0, 22.0, 3.0), PANEL_DK, mi)
    for sgn in (-1, 1):
        B.box((sgn * 19.4, 0, 3.2), (1.2, 22.4, 0.6), HAZ, mi)
    B.box((0, 0, 5.5), (18.0, 14.0, 5.0), STEEL_DK, mi)
    B.box((0, -7.1, 5.5), (8.0, 0.4, 2.6), EMBER, mi)
    B.box((0, -7.3, 5.5), (5.0, 0.3, 1.4), EMBER_HOT, mi)
    # twin columns + crosshead (riveted bands)
    for sgn in (-1, 1):
        B.box((sgn * 13.0, 0, 21.0), (5.0, 8.0, 36.0), CIPHER, mi)
        for n in range(3):
            B.box((sgn * 13.0, -4.1, 8.0 + n * 11.0), (5.4, 0.3, 0.8), STEEL_LT, mi)
    B.box((0, 0, 41.0), (32.0, 10.0, 6.0), CIPHER_DK, mi)
    B.box((0, -5.1, 41.0), (20.0, 0.3, 2.0), HAZ, mi)
    # the hydraulic cylinder + the ram (half down), the die
    B.cyl((0, 0, 30.0), 4.2, 4.2, 8.0, 12, STEEL, mi)
    B.cyl((0, 0, 16.0), 2.6, 2.6, 14.0, 12, STEEL_LT, mi)
    B.box((0, 0, 14.0), (14.0, 10.0, 3.0), STEEL_DK, mi)
    # the violet inversion field ring round the die (two thin rings) + its coil pods
    for z, r in ((11.0, 10.6),):  # (cpmine4: one ring of 12 - the 64 KB budget)
        for k in range(12):
            a0 = 2 * math.pi * k / 12; a1 = 2 * math.pi * (k + 1) / 12
            tube(B, (math.cos(a0) * r, math.sin(a0) * r * 0.75, z), (math.cos(a1) * r, math.sin(a1) * r * 0.75, z), 0.6, 4, GLASS_V, mi)
    for sgn in (-1, 1):
        B.cyl((sgn * 9.0, -6.0, 8.0), 1.6, 1.6, 6.0, 8, VIOLET, mi)
        B.cyl((sgn * 9.0, -6.0, 14.0), 1.0, 0.4, 1.6, 8, VIOLET_LT, mi)
    # the intake chute from the conveyor side (+X) with gold crystal in it, the output chute (-X) with black crystal
    B.box((24.0, 0, 9.0), (10.0, 8.0, 1.2), STEEL, mi, rot=-0.25)
    rnd = random.Random(SEED + 3)
    for k in range(3):
        prism(B, (21.0 + k * 2.4, rnd.uniform(-2.5, 2.5), 9.8 + k * 0.6), (0.3, 0, 1), 0.9, 2.8, GOLD, GOLD_HOT, mi)
    B.box((-24.0, 0, 5.0), (10.0, 8.0, 1.2), STEEL, mi, rot=0.25)
    for k in range(3):
        prism(B, (-21.0 - k * 1.6, rnd.uniform(-2.5, 2.5), 5.6 - k * 0.3), (-0.3, 0, 1), 0.8, 2.4, VIOLET_DK, EMBER_HOT, mi)
    # pipes up the back, a gauge panel on the front column
    for sgn in (-1, 1):
        tube(B, (sgn * 6.0, 6.0, 3.0), (sgn * 6.0, 6.0, 38.0), 0.9, 6, HOSE, mi)
    B.box((-13.0, -4.3, 18.0), (3.6, 0.4, 5.0), PANEL, mi)
    B.box((-13.0, -4.6, 19.0), (2.6, 0.2, 2.0), SCREEN, mi)
    B.finish("lib_i9_press", ao=0.35, top=0.25, bounce=0.06)


@model
def lib_i9_conveyor():
    B = Builder(); mi = vc(B, "conveyor")
    L = 60.0
    for sgn in (-1, 1):
        B.box((0, sgn * 5.2, 6.4), (L, 0.8, 2.0), CIPHER_DK, mi)
    for n in range(7):
        x = -L / 2 + 4 + n * (L - 8) / 6
        for sgn in (-1, 1):
            B.box((x, sgn * 5.0, 2.8), (1.2, 1.2, 5.6), STEEL_DK, mi)
        B.box((x, 0, 1.0), (1.4, 11.0, 0.8), STEEL_DK, mi)
    for n in range(9):  # (cpmine4: 9 rollers, 6 sides - the 64 KB budget)
        x = -L / 2 + 3 + n * (L - 6) / 8
        B.cyl((x, -4.6, 6.4), 0.9, 0.9, 9.2, 6, STEEL_LT, mi, rot=(math.pi / 2, 0))
    B.box((0, 0, 7.5), (L, 9.0, 0.4), HOSE, mi)
    rnd = random.Random(SEED + 4)
    for k in range(7):
        x = -L / 2 + 6 + k * (L - 12) / 6 + rnd.uniform(-1.5, 1.5)
        prism(B, (x, rnd.uniform(-2.5, 2.5), 8.0), (rnd.uniform(-0.4, 0.4), rnd.uniform(-0.3, 0.3), 1), rnd.uniform(0.9, 1.3),
              rnd.uniform(2.4, 4.0), GOLD if k % 2 else GOLD_LT, GOLD_HOT, mi, twist=rnd.uniform(0, 1))
    B.box((L / 2 - 1.0, -5.8, 9.0), (1.0, 0.4, 3.0), HAZ, mi)
    B.box((-L / 2 + 1.0, -5.8, 9.0), (1.0, 0.4, 3.0), HAZ, mi)
    B.finish("lib_i9_conveyor", ao=0.3, top=0.2, bounce=0.06)


@model
def lib_i9_vat():
    B = Builder(); mi = vc(B, "vat")
    B.cyl((0, 0, 0), 9.0, 9.0, 1.6, 14, PANEL_DK, mi)
    B.cyl((0, 0, 1.6), 8.0, 8.0, 22.0, 14, STEEL, mi)
    B.cyl((0, 0, 23.6), 8.0, 3.0, 4.0, 14, STEEL_DK, mi)
    for z in (4.0, 12.0, 20.0):
        B.cyl((0, 0, z), 8.3, 8.3, 0.7, 14, STEEL_LT, mi)
    B.box((0, -7.9, 12.0), (3.6, 0.8, 14.0), INK, mi)
    B.box((0, -8.2, 10.0), (2.6, 0.4, 9.0), GLASS_V, mi)
    B.box((0, -8.3, 15.5), (2.6, 0.3, 1.4), VIOLET_LT, mi)
    B.cyl((5.0, -7.0, 17.0), 1.6, 1.6, 0.6, 10, WHITE, mi, rot=(math.pi / 2, 0))
    tube(B, (0, 0, 27.0), (0, 0, 34.0), 1.2, 8, HOSE, mi)
    tube(B, (0, 0, 34.0), (12.0, 0, 34.0), 1.2, 8, HOSE, mi)
    tube(B, (7.4, 2.0, 3.0), (14.0, 2.0, 3.0), 1.0, 8, CIPHER_DK, mi)
    B.box((0, 0, 26.0), (20.0, 20.0, 0.5), STEEL_DK, mi)
    for sgn in (-1, 1):
        B.box((sgn * 9.8, 0, 27.6), (0.4, 20.0, 3.0), HAZ, mi)
    B.finish("lib_i9_vat", ao=0.35, top=0.25, bounce=0.06)


@model
def lib_i9_cradle():
    B = Builder(); mi = vc(B, "cradle")
    B.box((0, 0, 1.5), (14.0, 26.0, 3.0), PANEL_DK, mi)
    B.box((0, 0, 4.5), (12.0, 22.0, 3.0), CIPHER, mi, rot=0.0)
    B.box((0, 1.0, 6.4), (10.0, 18.0, 0.8), hx("#3C3A50"), mi)
    # the glass canopy: a half tube along Y
    for k in range(8):
        a0 = math.pi * k / 8; a1 = math.pi * (k + 1) / 8
        p0 = (math.cos(a0) * 5.6, 0, 6.8 + math.sin(a0) * 6.0); p1 = (math.cos(a1) * 5.6, 0, 6.8 + math.sin(a1) * 6.0)
        B.quad([(p0[0], -10.0, p0[2]), (p1[0], -10.0, p1[2]), (p1[0], 11.0, p1[2]), (p0[0], 11.0, p0[2])], GLASS_V, mi)
    for y in (-10.0, 0.5, 11.0):
        for k in range(8):
            a0 = math.pi * k / 8; a1 = math.pi * (k + 1) / 8
            tube(B, (math.cos(a0) * 5.8, y, 6.8 + math.sin(a0) * 6.2), (math.cos(a1) * 5.8, y, 6.8 + math.sin(a1) * 6.2), 0.4, 4, STEEL_LT, mi)
    # the feed column at the head, its violet line into the canopy, the status lamp
    B.box((0, 13.0, 9.0), (8.0, 3.0, 18.0), CIPHER_DK, mi)
    B.box((0, 11.4, 12.0), (4.0, 0.3, 3.0), SCREEN, mi)
    tube(B, (2.0, 12.0, 16.0), (2.0, 6.0, 12.0), 0.6, 6, VIOLET_LT, mi)
    B.cyl((-2.6, 12.0, 18.0), 1.0, 1.0, 1.4, 8, EMBER, mi)
    B.finish("lib_i9_cradle", ao=0.3, top=0.2, bounce=0.12)


@model
def lib_i9_emitter():
    B = Builder(); mi = vc(B, "emitter")
    for k in range(3):
        a = 2 * math.pi * k / 3 + 0.3
        tube(B, (math.cos(a) * 9.0, math.sin(a) * 9.0, 0), (0, 0, 26.0), 0.8, 6, CIPHER_DK, mi)
        B.cyl((math.cos(a) * 9.0, math.sin(a) * 9.0, 0), 1.6, 1.6, 1.0, 8, STEEL_DK, mi)
    B.cyl((0, 0, 24.0), 2.0, 2.0, 6.0, 10, STEEL, mi)
    # the dish (tilted toward the heart = -Y) and its violet lens + coils
    B.cyl((0, -1.0, 30.0), 7.0, 3.0, 3.0, 14, CIPHER, mi, rot=(-0.6, 0))
    B.cyl((0, -2.6, 32.0), 3.2, 3.2, 1.0, 12, GLASS_V, mi, rot=(-0.6, 0))
    B.cyl((0, -3.4, 33.0), 1.6, 0.4, 2.0, 10, VIOLET_LT, mi, rot=(-0.6, 0))
    for n in range(3):
        B.cyl((0, 0, 20.0 - n * 2.4), 2.8, 2.8, 1.2, 10, BRASS if n % 2 else VIOLET, mi)
    tube(B, (0, 2.0, 22.0), (2.0, 12.0, 0.5), 0.6, 5, HOSE, mi)
    B.box((0, 1.6, 26.0), (3.0, 0.4, 1.6), HAZ, mi)
    B.finish("lib_i9_emitter", ao=0.3, top=0.22, bounce=0.1)


def heart(B, mi, rnd, relit):
    for k in range(5):
        r = rnd.uniform(14, 22)
        B.blob((rnd.uniform(-14, 14), rnd.uniform(-10, 10), -2.0), (r, r * 0.8, r * 0.45), 1, 0.8, [ROCKC, ROCK_DK][k % 2], mi, rnd=rnd, amp=0.3, smooth=False)
    def col(z):
        if relit or z < 24.0: return [GOLD, GOLD_LT, GOLD_DK][int(z) % 3]
        return [VIOLET, VIOLET_DK, INK][int(z) % 3]
    # the great central prism, then a crown of lesser ones; each is split into a gold root + its upper colour
    specs = [(0, 0, 0.0, 9.0, 70.0)]
    for k in range(9):
        a = 2 * math.pi * k / 9 + rnd.uniform(-0.2, 0.2)
        specs.append((math.cos(a) * rnd.uniform(9, 16), math.sin(a) * rnd.uniform(7, 12), rnd.uniform(0.25, 0.6), rnd.uniform(3.5, 6.0), rnd.uniform(26, 48)))
    for x, y, lean, r, ln in specs:
        a = math.atan2(y, x)
        d = Vector((math.cos(a) * lean, math.sin(a) * lean, 1.0)).normalized()
        root = min(24.0, ln * 0.4)
        prism(B, (x, y, 0.5), d, r, root + 1.0, GOLD, GOLD_HOT, mi, tipk=0.001, twist=rnd.uniform(0, 1), facecols=[GOLD, GOLD_LT, GOLD, GOLD_DK, GOLD, GOLD_LT])
        top = (x + d.x * root, y + d.y * root, 0.5 + d.z * root)
        up = col(30.0)
        tip = GOLD_HOT if relit else EMBER_HOT
        prism(B, top, d, r * 0.98, ln - root, up, tip, mi, twist=rnd.uniform(0, 1),
              facecols=[up, GOLD_LT if relit else VIOLET_LT, up, GOLD_DK if relit else INK, up, GOLD_LT if relit else VIOLET])


@model
def lib_i9_heartstone():
    B = Builder(); mi = vc(B, "heart"); heart(B, mi, random.Random(SEED + 5), False)
    B.finish("lib_i9_heartstone", ao=0.12, top=0.12, bounce=0.25)


@model
def lib_i9_heartstone_gold():
    B = Builder(); mi = vc(B, "heart"); heart(B, mi, random.Random(SEED + 5), True)
    B.finish("lib_i9_heartstone_gold", ao=0.08, top=0.12, bounce=0.34)


# ---- run -----------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_i9b.py", "seed": SEED,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_i9b_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
