# COLOSSEUM+ asset library (POLISH A, 2026-12-21; user: "the doorways are proper doorways ... the models aren't primitive"):
# ORIGINAL models (no disc data, no game art; every shape and texture generated here, seeded) for the open road's
# roadside CAVE MOUTHS, which were flat-coloured boxes (road/RoadEntrances: a rock hood + cheeks + a timber frame):
#   * lib_cave_mouth_pola   a red-rock outcrop with a tunnel cut into it: rock cheeks and a heavy hood of noise-displaced,
#                           strata-textured lumps round an arched opening (52 u wide, 44 u to the lintel), a mine-style
#                           timber frame (two posts, a lintel, knee braces, plank texture, iron straps), a TUNNEL that
#                           recedes into the dark (walls shaded from rock brown to black, a black back), scree at the foot
#   * lib_cave_mouth_pola_sand  the same mouth in the pale sand rock of the dunes / salt flats
# Origin = the middle of the opening on the ground at its FRONT face; the opening faces -Y (the field's +z at f 0).
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Run (TEMP / config on a scratch drive, see ../run_blender.ps1):
#   blender.exe -b --factory-startup --python make_library_models_pola.py -- <outdir> [name,name,...]
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models_mp1.py"), encoding="utf-8").read()
exec(_src.split(chr(10) + "# ---- the models ---")[0])   # the base library's helpers + round 1's (bx, rod, bolt, torus, tex_planks, tex_panel)
MODELS.clear()
SEEDPA = 6131

W, H = 26.0, 44.0          # half width / height of the opening


def mouth(name, rockA, rockB, rockC, seed):
    rnd = random.Random(seed)
    B = Builder()
    rock = B.mat(material(name + "_strata", tex_strata(name + "_strata", [rockA, rockB, rockC, rockB], seed=seed % 97)))
    wood = B.mat(material(name + "_planks", tex_planks(name + "_planks", hx("#8A6A48"), hx("#4A3626"), seed=seed % 31, boards=3)))
    mi = B.mat(material(name + "_vc"))
    # the tunnel: an arched tube receding 46 u, its walls shaded toward black, a black back wall
    seg, depth, rings = 10, 46.0, 5
    prev = None
    for k in range(rings + 1):
        y = 3.0 + depth * k / rings
        t = k / rings
        col = (0.20 * (1 - t) + 0.02 * t, 0.15 * (1 - t) + 0.015 * t, 0.11 * (1 - t) + 0.012 * t, 1.0)
        ring = []
        for i in range(seg + 1):
            a = math.pi * i / seg                        # 0..pi: the arch (posts straight below 60 %)
            x = -math.cos(a) * (W - 1.5)
            z = min(H - 2.0, (H - 2.0) * 0.62 + math.sin(a) * (H - 2.0) * 0.38) if 0 < i < seg else 0.0
            if i in (0, seg): z = 0.0
            ring.append(B.bm.verts.new((x, y, z)))
        # the side walls' foot points and the arch
        if prev:
            for i in range(seg):
                f = B.bm.faces.new([prev[i], prev[i + 1], ring[i + 1], ring[i]])
                B.tag([f], col, mi)
        prev = ring
    back = [B.bm.verts.new((-W, 3.0 + depth, 0)), B.bm.verts.new((W, 3.0 + depth, 0)), B.bm.verts.new((W, 3.0 + depth, H)), B.bm.verts.new((-W, 3.0 + depth, H))]
    B.tag([B.bm.faces.new(back)], (0.012, 0.01, 0.008, 1.0), mi)
    # a dark floor inside (packed earth fading out)
    for k in range(rings):
        y0, y1 = 2.0 + depth * k / rings, 2.0 + depth * (k + 1) / rings
        t = (k + 0.5) / rings
        c = (0.26 * (1 - t) + 0.03 * t, 0.2 * (1 - t) + 0.025 * t, 0.15 * (1 - t) + 0.02 * t, 1.0)
        f = B.bm.faces.new([B.bm.verts.new((-W + 1, y0, 0.15)), B.bm.verts.new((W - 1, y0, 0.15)), B.bm.verts.new((W - 1, y1, 0.15)), B.bm.verts.new((-W + 1, y1, 0.15))])
        B.tag([f], c, mi)
    # the rock: cheeks either side, the hood over the opening, a shoulder behind; lumps stay off the opening
    WHITE = hx("#FFFFFF")
    def lump(c, r, sq=1.0, sub=1):
        B.blob(c, r, sub, sq, WHITE, rock, rnd, amp=0.34, uvs=0.35)
    for side in (-1, 1):
        for k in range(4):
            x = side * (W + 10 + rnd.uniform(-2, 4) + k * 3)
            lump((x, rnd.uniform(-2, 10) + k * 8, rnd.uniform(-2, 6) + k * 9), (rnd.uniform(12, 16), rnd.uniform(12, 18), rnd.uniform(14, 20)))
        lump((side * (W + 26), 24, 0), (16, 22, 30), 1.1, 2)
    for k in range(5):
        x = -W - 6 + k * (2 * W + 12) / 4 + rnd.uniform(-3, 3)
        lump((x, 8 + rnd.uniform(-2, 6), H + 2 + rnd.uniform(-1, 4)), (rnd.uniform(13, 17), rnd.uniform(14, 20), rnd.uniform(9, 13)))
    for k in range(4):
        x = -W + k * (2 * W) / 3 + rnd.uniform(-4, 4)
        lump((x, 28 + rnd.uniform(0, 10), H + 14 + rnd.uniform(0, 8)), (rnd.uniform(16, 22), rnd.uniform(18, 24), rnd.uniform(12, 16)))
    lump((0, 46, H + 4), (W + 22, 22, 26), 1.0, 2)
    # scree at the foot, off the walk-in line
    for k in range(9):
        side = -1 if k % 2 else 1
        B.blob((side * rnd.uniform(W + 2, W + 22), rnd.uniform(-14, -2), 0), (rnd.uniform(1.6, 3.6), rnd.uniform(1.4, 3.0), rnd.uniform(1.2, 2.6)), 1, 1.0,
               hx("#FFFFFF"), rock, rnd, amp=0.3, uvs=0.25)
    # the timber frame: posts, lintel, knee braces, iron straps
    IRON = hx("#3A3632")
    for side in (-1, 1):
        bx(B, (side * (W - 0.5), 0.5, H / 2), (3.4, 3.4, H), WHITE, wood, bevel=0.35, segs=1, rot=side * 0.015, uvs=0.5)
        rod(B, Vector((side * (W - 2), 0.2, H - 9)), Vector((side * (W - 10), 0.2, H - 1.5)), 0.9, 6, hx("#6A4E34"), mi, caps=True)
        for zz in (8, 26):
            bx(B, (side * (W - 0.5), 0.3, zz), (3.8, 3.8, 0.8), IRON, mi, bevel=0.1)
    bx(B, (0, 0.5, H + 1.8), (2 * W + 8, 4.0, 3.6), WHITE, wood, bevel=0.35, segs=1, uvs=0.5)
    for xx in (-W + 4, 0, W - 4):
        bolt(B, (xx, -1.6, H + 1.8), (0, -1, 0), 0.5, IRON, mi)
    B.finish(name, ao=0.55, top=0.3)


@model
def lib_cave_mouth_pola():
    mouth("lib_cave_mouth_pola", hx("#A8664A"), hx("#8A4E38"), hx("#C07E5C"), SEEDPA + 1)


@model
def lib_cave_mouth_pola_sand():
    mouth("lib_cave_mouth_pola_sand", hx("#C8A47A"), hx("#A8845C"), hx("#DCC09A"), SEEDPA + 2)


@model
def lib_road_gate_pola():
    """a road's town gate (polishA round 2; was RoadGate's flat-coloured boxes): two sandstone pillars on footings with
    capped tops and flag poles, a timber beam across the road (192 u between the pillars' centres), a hanging sign board,
    pennants. Origin = the road's centre on the ground; the beam runs along X; the road passes along Y."""
    rnd = random.Random(SEEDPA + 7)
    B = Builder()
    stone = B.mat(material("gate_pola_stone", tex_strata("gate_pola_stone", [hx("#D8C49C"), hx("#C4AC80"), hx("#E4D4B0"), hx("#B89C70")], seed=17)))
    wood = B.mat(material("gate_pola_planks", tex_planks("gate_pola_planks", hx("#8A6440"), hx("#503826"), seed=23, boards=3)))
    mi = B.mat(material("gate_pola_vc"))
    WHITE = hx("#FFFFFF")
    HALF = 96.0
    for side in (-1, 1):
        x = side * HALF
        bx(B, (x, 0, 3.0), (40, 40, 6), WHITE, stone, bevel=1.2, segs=1, uvs=0.25)            # footing
        bx(B, (x, 0, 42.0), (28, 28, 74), WHITE, stone, bevel=1.5, segs=2, uvs=0.25)          # pillar
        bx(B, (x, 0, 81.0), (34, 34, 6), WHITE, stone, bevel=1.0, segs=1, uvs=0.25)           # cap
        B.cyl((x, 0, 84), 9, 3, 6, 8, hx("#B8A07C"), mi)                                      # cap's crown
        rod(B, Vector((x, 0, 88)), Vector((x, 0, 106)), 0.8, 6, hx("#3A3430"), mi, caps=True) # flag pole
        B.quad([(x + 0.5, 0, 104), (x + 13, 0, 100.5), (x + 0.5, 0, 97)], hx("#C0503C"), mi)  # pennant
        B.quad([(x + 0.5, 0, 97), (x + 13, 0, 100.5), (x + 0.5, 0, 104)], hx("#C0503C"), mi)
        for k in range(3):                                                                    # weathering stones at the foot
            B.blob((x + rnd.uniform(-22, 22), rnd.uniform(-24, -18), 0), (3, 2.5, 2), 1, 1.0, hx("#B8A07C"), stone, rnd, amp=0.3, uvs=0.3)
    bx(B, (0, 0, 71.0), (2 * HALF + 20, 12, 10), WHITE, wood, bevel=0.8, segs=1, uvs=0.4)    # beam
    for side in (-1, 1):
        rod(B, Vector((side * 30, -6.5, 66)), Vector((side * 30, -6.5, 58)), 0.4, 6, hx("#2E2A26"), mi)   # sign chains
    bx(B, (0, -6.5, 54.0), (84, 3, 14), WHITE, wood, bevel=0.6, segs=1, uvs=0.4)            # sign board
    bx(B, (0, -8.2, 54.0), (72, 0.6, 9), hx("#E8E0C8"), mi, bevel=0.1)                       # its plate
    B.finish("lib_road_gate_pola", ao=0.45, top=0.3)


# ---- run -------------------------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_pola.py", "seed": SEEDPA,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_pola_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
