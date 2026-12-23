# COLOSSEUM+ asset library (ROAD-HM round 2, 2026-12-22): ORIGINAL per-biome CAVE MOUTHS for the roads' hidden rooms
# (road/RoadHm1.MOUTH). The POLISH A mouths (make_library_models_pola.py) are red rock / sand rock; on the FROSTLINE road
# (R15, snow), the VALLEY road (R5, grass) and the LAB TRACK (R6, white salt flats) they did not fit. Same build as the pola
# mouth (a rock outcrop round an arched opening, a mine-style timber frame, a tunnel receding into the dark), with:
#   * lib_cave_mouth_rh2_snow   blue-grey frost rock, SNOW lying on the hood and the cheeks' tops (flattened drifts), snow
#                               banked at the foot either side, ICICLES hanging from the lintel, frosted timber
#   * lib_cave_mouth_rh2_moss   grey-olive valley rock with MOSS cushions on the hood, FERN fronds and vines hanging over
#                               the lintel, grass tufts at the foot
#   * lib_cave_mouth_rh2_salt   pale salt-flat rock (cream / ash bands), a white SALT CRUST on the ledges, bleached timber
# No disc data, no game art: every shape and texture is generated here (seeded). Origin = the middle of the opening on the
# ground at its FRONT face; the opening faces -Y (the field's +z at f 0). 1 BU = 1 field unit (Wes ~17.5 u). Run headless:
#   tools/colosseum_plus/run_blender.ps1 -Scratch <kit>/blender -Script <this> -Out src/colosseum/plus/data/models
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models_mp1.py"), encoding="utf-8").read()
exec(_src.split(chr(10) + "# ---- the models ---")[0])   # the base library's helpers + mp1's (bx, rod, bolt, torus, tex_planks, tex_panel)
MODELS.clear()
SEEDRH = 7213

W, H = 26.0, 44.0          # half width / height of the opening (as the pola mouth: the same door spot fits every mouth)


def mouth(name, rockA, rockB, rockC, seed, woodA, woodB, extra=None, hood_top=True, scree=6):
    rnd = random.Random(seed)
    B = Builder()
    rock = B.mat(material(name + "_strata", tex_strata(name + "_strata", [rockA, rockB, rockC, rockB], w=32, h=32, seed=seed % 97)))
    wood = B.mat(material(name + "_planks", tex_planks(name + "_planks", woodA, woodB, seed=seed % 31, w=32, h=32, boards=3)))
    mi = B.mat(material(name + "_vc"))
    # the tunnel: an arched tube receding 46 u, walls shaded toward black, a black back wall, a dark floor
    seg, depth, rings = 10, 46.0, 4
    prev = None
    for k in range(rings + 1):
        y = 3.0 + depth * k / rings
        t = k / rings
        col = (0.20 * (1 - t) + 0.02 * t, 0.17 * (1 - t) + 0.015 * t, 0.15 * (1 - t) + 0.012 * t, 1.0)
        ring = []
        for i in range(seg + 1):
            a = math.pi * i / seg
            x = -math.cos(a) * (W - 1.5)
            z = min(H - 2.0, (H - 2.0) * 0.62 + math.sin(a) * (H - 2.0) * 0.38) if 0 < i < seg else 0.0
            ring.append(B.bm.verts.new((x, y, z)))
        if prev:
            for i in range(seg):
                B.tag([B.bm.faces.new([prev[i], prev[i + 1], ring[i + 1], ring[i]])], col, mi)
        prev = ring
    back = [B.bm.verts.new((-W, 3.0 + depth, 0)), B.bm.verts.new((W, 3.0 + depth, 0)), B.bm.verts.new((W, 3.0 + depth, H)), B.bm.verts.new((-W, 3.0 + depth, H))]
    B.tag([B.bm.faces.new(back)], (0.012, 0.01, 0.01, 1.0), mi)
    for k in range(rings):
        y0, y1 = 2.0 + depth * k / rings, 2.0 + depth * (k + 1) / rings
        t = (k + 0.5) / rings
        c = (0.24 * (1 - t) + 0.03 * t, 0.21 * (1 - t) + 0.025 * t, 0.18 * (1 - t) + 0.02 * t, 1.0)
        f = B.bm.faces.new([B.bm.verts.new((-W + 1, y0, 0.15)), B.bm.verts.new((W - 1, y0, 0.15)), B.bm.verts.new((W - 1, y1, 0.15)), B.bm.verts.new((-W + 1, y1, 0.15))])
        B.tag([f], c, mi)
    WHITE = hx("#FFFFFF")
    tops = []   # (x, y, z, rx, ry) of every lump's top: where snow / moss / salt lies

    def lump(c, r, sq=1.0, sub=1):
        B.blob(c, r, sub, sq, WHITE, rock, rnd, amp=0.34, uvs=0.35)
        tops.append((c[0], c[1], c[2] + r[2] * sq * 1.25, r[0], r[1]))
    for side in (-1, 1):
        for k in range(4):
            x = side * (W + 10 + rnd.uniform(-2, 4) + k * 3)
            lump((x, rnd.uniform(-2, 10) + k * 8, rnd.uniform(-2, 6) + k * 9), (rnd.uniform(12, 16), rnd.uniform(12, 18), rnd.uniform(14, 20)))
        lump((side * (W + 26), 24, 0), (16, 22, 30), 1.1, 1)
    for k in range(5):
        x = -W - 6 + k * (2 * W + 12) / 4 + rnd.uniform(-3, 3)
        lump((x, 8 + rnd.uniform(-2, 6), H + 2 + rnd.uniform(-1, 4)), (rnd.uniform(13, 17), rnd.uniform(14, 20), rnd.uniform(9, 13)))
    if hood_top:
        for k in range(3):
            x = -W + k * W + rnd.uniform(-4, 4)
            lump((x, 30 + rnd.uniform(0, 8), H + 14 + rnd.uniform(0, 6)), (rnd.uniform(17, 22), rnd.uniform(18, 24), rnd.uniform(12, 16)))
    lump((0, 46, H + 4), (W + 22, 22, 26), 1.0, 1)
    for k in range(scree):   # scree at the foot, off the walk-in line
        side = -1 if k % 2 else 1
        B.blob((side * rnd.uniform(W + 2, W + 22), rnd.uniform(-14, -2), 0), (rnd.uniform(1.6, 3.6), rnd.uniform(1.4, 3.0), rnd.uniform(1.2, 2.6)), 1, 1.0,
               WHITE, rock, rnd, amp=0.3, uvs=0.25)
    # the timber frame: posts, lintel, knee braces, iron straps
    IRON = hx("#3A3632")
    for side in (-1, 1):
        bx(B, (side * (W - 0.5), 0.5, H / 2), (3.4, 3.4, H), WHITE, wood, bevel=0.35, segs=1, rot=side * 0.015, uvs=0.5)
        rod(B, Vector((side * (W - 2), 0.2, H - 9)), Vector((side * (W - 10), 0.2, H - 1.5)), 0.9, 6, woodB, mi, caps=True)
        for zz in (8, 26):
            bx(B, (side * (W - 0.5), 0.3, zz), (3.8, 3.8, 0.8), IRON, mi, bevel=0.1)
    bx(B, (0, 0.5, H + 1.8), (2 * W + 8, 4.0, 3.6), WHITE, wood, bevel=0.35, segs=1, uvs=0.5)
    for xx in (-W + 4, 0, W - 4):
        bolt(B, (xx, -1.6, H + 1.8), (0, -1, 0), 0.5, IRON, mi)
    if extra:
        extra(B, rnd, mi, tops)
    B.finish(name, ao=0.5, top=0.3)


def cone(B, base, r, h, seg, col, mi, down=True):
    """an icicle / a fern tip: a cone from `base` (x, y, z) hanging down (or up) h u"""
    c = B.bm.verts.new((base[0], base[1], base[2] - h if down else base[2] + h))
    ring = [B.bm.verts.new((base[0] + math.cos(2 * math.pi * i / seg) * r, base[1] + math.sin(2 * math.pi * i / seg) * r, base[2])) for i in range(seg)]
    for i in range(seg):
        f = B.bm.faces.new([ring[i], ring[(i + 1) % seg], c] if down else [ring[(i + 1) % seg], ring[i], c])
        B.tag([f], col, mi)
    B.tag([B.bm.faces.new(ring[::-1] if down else ring)], col, mi)


def snow_extra(B, rnd, mi, tops):
    SNOW, SHADE = hx("#F2F6FA"), hx("#D4DEEA")
    # snow lying on every lump's top (flattened, slightly wider than the rock's crown), skipping the hidden back
    for (x, y, z, rx, ry) in tops:
        if y > 40 and abs(x) < 10: continue
        B.blob((x + rnd.uniform(-2, 2), y + rnd.uniform(-2, 2), z - 5), (rx * 0.72, ry * 0.7, 4.2), 1, 1.0, SNOW if rnd.random() < 0.6 else SHADE, mi, rnd, amp=0.22)
    # a snow lip along the lintel and drifts banked at the foot either side (off the walk-in line)
    B.blob((0, 0.6, H + 3.6), (W + 5, 3.4, 1.6), 1, 1.0, SNOW, mi, rnd, amp=0.15)
    for side in (-1, 1):
        B.blob((side * (W + 13), -6, 0), (14, 9, 5), 1, 1.0, SNOW, mi, rnd, amp=0.2)
        bx(B, (side * (W - 0.5), 0.5, H - 0.4), (3.8, 3.8, 0.9), SNOW, mi, bevel=0.2)       # frost on the post heads
    # icicles hanging from the lintel and the hood's lip
    ICE = hx("#BFE0F4")
    for k in range(9):   # (the converter's 1500-triangle budget: assets1)
        x = -W - 2 + k * (2 * W + 4) / 8 + rnd.uniform(-1.2, 1.2)
        cone(B, (x, -1.0, H + 0.2), rnd.uniform(0.7, 1.2), rnd.uniform(3.0, 8.5), 5, ICE, mi)


def moss_extra(B, rnd, mi, tops):
    MOSS, MOSS2, FERN = hx("#5E7A3A"), hx("#4A6630"), hx("#6E9440")
    for (x, y, z, rx, ry) in tops:
        if y > 40 and abs(x) < 10: continue
        if rnd.random() < 0.8:
            B.blob((x + rnd.uniform(-3, 3), y + rnd.uniform(-3, 1), z - 4.5), (rx * 0.6, ry * 0.55, 3.4), 1, 1.0, MOSS if rnd.random() < 0.5 else MOSS2, mi, rnd, amp=0.3)
    # fern fronds and vines hanging over the lintel (thin tapering strips), grass tufts at the foot
    for k in range(9):
        x = -W - 4 + k * (2 * W + 8) / 8 + rnd.uniform(-2, 2)
        L = rnd.uniform(6, 15)
        w0 = rnd.uniform(1.2, 2.0)
        sway = rnd.uniform(-2, 2)
        B.quad([(x - w0, -2.2, H + 4), (x + w0, -2.2, H + 4), (x + sway + 0.3, -2.8, H + 4 - L), (x + sway - 0.3, -2.8, H + 4 - L)], FERN if k % 2 else MOSS2, mi)
        B.quad([(x + sway - 0.3, -2.8, H + 4 - L), (x + sway + 0.3, -2.8, H + 4 - L), (x + w0, -2.2, H + 4), (x - w0, -2.2, H + 4)], FERN if k % 2 else MOSS2, mi)
    for side in (-1, 1):
        for k in range(4):
            gx, gy = side * rnd.uniform(W + 4, W + 26), rnd.uniform(-12, -2)
            for b in range(5):
                a = 2 * math.pi * b / 5 + rnd.uniform(-0.3, 0.3)
                tip = (gx + math.cos(a) * 3.2, gy + math.sin(a) * 2.0, rnd.uniform(4, 7))
                B.quad([(gx - 0.6, gy, 0), (gx + 0.6, gy, 0), tip], FERN, mi)
                B.quad([tip, (gx + 0.6, gy, 0), (gx - 0.6, gy, 0)], FERN, mi)


def salt_extra(B, rnd, mi, tops):
    SALT, SALT2 = hx("#F4F0E6"), hx("#E2DCCE")
    for (x, y, z, rx, ry) in tops:
        if y > 40 and abs(x) < 10: continue
        if rnd.random() < 0.7:
            B.blob((x + rnd.uniform(-3, 3), y + rnd.uniform(-3, 1), z - 4.8), (rx * 0.55, ry * 0.5, 2.6), 1, 1.0, SALT if rnd.random() < 0.5 else SALT2, mi, rnd, amp=0.25)
    for side in (-1, 1):   # a white crust drifted at the foot
        B.blob((side * (W + 14), -6, 0), (13, 8, 2.2), 1, 1.0, SALT, mi, rnd, amp=0.2)


@model
def lib_cave_mouth_rh2_snow():
    mouth("lib_cave_mouth_rh2_snow", hx("#8C96A4"), hx("#6C7684"), hx("#A8B2C0"), SEEDRH + 1, hx("#8A7A68"), hx("#4E443A"), snow_extra, scree=2)


@model
def lib_cave_mouth_rh2_moss():
    mouth("lib_cave_mouth_rh2_moss", hx("#8A8470"), hx("#6A6654"), hx("#A09A84"), SEEDRH + 2, hx("#7A5E40"), hx("#463424"), moss_extra)


@model
def lib_cave_mouth_rh2_salt():
    mouth("lib_cave_mouth_rh2_salt", hx("#D2CCBE"), hx("#B4AC9C"), hx("#E6E0D4"), SEEDRH + 3, hx("#A08A6C"), hx("#5E4E3C"), salt_extra)


# ---- run -------------------------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_rh2.py", "seed": SEEDRH,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_rh2_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
