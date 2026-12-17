# COLOSSEUM+ asset library (assets round 2): more ORIGINAL models in Colosseum's style, built headless from code -
# the pieces the new towns need that the disc lacks (harbour, market, gym facades) and round 1's two fixes
# (the climb face's layered-cake look, the short palm's darkness).
# Run (TEMP / config on a scratch drive, see ../run_blender.ps1):
#   blender.exe -b --factory-startup --python make_library_models2.py -- <outdir> [name,name,...]
# The helpers (palette, painted 64 x 64 textures, the bmesh Builder with the baked vertex light, the export) are
# round 1's, read from make_library_models.py (its model list is not run). No disc data; seeded, so a run rebuilds
# the same files. Style rules: COLOSSEUM_PLUS.md 17.5.
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])   # PAL, hx, reset, tex_*, material, Builder, export, model, MODELS, OUT, ONLY
MODELS.clear()
SEED2 = 223

# round 2 fix of the shared helper: a BEVELLED box rebuilds its faces, so round 1's tagging missed the rebuilt main
# faces (they came out white: the badge plinth). Here every face the call created is tagged with the box's colour.
_box1 = Builder.box
def _box2(self, c, s, color, mi=0, bevel=0.0, rot=0.0, uvmode="side", uvs=1.0):
    before = set(self.bm.faces)
    faces = _box1(self, c, s, color, mi, bevel, rot, uvmode, uvs)
    if bevel > 0:
        new = [f for f in self.bm.faces if f not in before]
        self.tag(new, color, mi, uvmode, uvs)
        return new
    return faces
Builder.box = _box2

@model
def lib_gym_emblem():  # a gym emblem for a facade: a bevelled gold ring round a blue disc with a stylised badge star
    B = Builder(); mi = B.mat(material("emblem"))
    rx = math.pi / 2
    B.cyl((0, 0, 0), 7.5, 7.5, 1.4, 16, PAL["gold"], mi, rot=(rx, 0))
    B.cyl((0, -0.9, 0), 6.0, 6.0, 0.6, 16, PAL["accent"], mi, rot=(rx, 0))
    pts = []
    for k in range(10):  # a five-point star (flat, slightly proud)
        a = math.pi / 2 + k * math.pi / 5
        r = 4.4 if k % 2 == 0 else 1.9
        pts.append((math.cos(a) * r, -1.4, math.sin(a) * r))
    c = B.bm.verts.new((0, -1.5, 0))
    vs = [B.bm.verts.new(p) for p in pts]
    for k in range(10):
        f = B.bm.faces.new([c, vs[(k + 1) % 10], vs[k]]); B.tag([f], hx("#F3E3A0"), mi)
    B.box((0, 0.4, 0), (17, 1.0, 17), PAL["stone_dk"], mi, bevel=0.4)
    B.finish("lib_gym_emblem", ao=0.1, top=0.2, bounce=0.15)

@model
def lib_stone_bench():  # a Phenac-style stone bench: two blocky legs and a slab with a chamfer
    B = Builder(); mi = B.mat(material("bench"))
    for x in (-7, 7):
        B.box((x, 0, 2.2), (3.0, 5.0, 4.4), PAL["stone_dk"], mi, bevel=0.4)
    B.box((0, 0, 5.0), (20, 6.4, 1.6), PAL["stone"], mi, bevel=0.5)
    B.finish("lib_stone_bench", ao=0.35)

@model
def lib_market_stall():  # a market stall: a plank counter, four poles, a striped canvas roof, goods on the counter
    img = tex_canvas("stall_canvas", hx("#C9785A"), hx("#A65A40"), seed=31)
    rnd = random.Random(SEED2 + 1)
    B = Builder(); mt = B.mat(material("stall_canvas", img)); ms = B.mat(material("stall_vc"))
    W, D = 26, 14
    for x in (-W / 2 + 1, W / 2 - 1):
        for y in (-D / 2 + 1, D / 2 - 1):
            B.cyl((x, y, 0), 0.6, 0.55, 19 if y > 0 else 17, 5, PAL["wood_dk"], ms)
    B.box((0, -D / 2 + 3, 4.6), (W - 2, 5.0, 1.2), PAL["wood"], ms, bevel=0.3)        # counter top
    B.box((0, -D / 2 + 3, 2.0), (W - 3, 4.4, 4.0), PAL["wood_dk"], ms, bevel=0.2)     # counter front
    # the roof: a sloped canvas sheet, a scalloped front valance
    B.quad([(-W / 2 - 1.5, -D / 2 - 2.5, 16.5), (W / 2 + 1.5, -D / 2 - 2.5, 16.5), (W / 2 + 1.5, D / 2 + 1, 19.5), (-W / 2 - 1.5, D / 2 + 1, 19.5)],
           (1, 1, 1, 1), mt, uvs=[(0, 0), (2, 0), (2, 1), (0, 1)])
    for k in range(6):
        x0 = -W / 2 - 1.5 + k * (W + 3) / 6
        B.quad([(x0, -D / 2 - 2.5, 16.5), (x0 + (W + 3) / 6, -D / 2 - 2.5, 16.5), (x0 + (W + 3) / 12, -D / 2 - 2.6, 14.6)], hx("#E8D8B0") if k % 2 else hx("#C9785A"), ms)
    for i in range(7):  # goods: crates of fruit / scrap
        x = -W / 2 + 3 + i * 3.4
        B.box((x, -D / 2 + 3, 6.2), (2.6, 2.6, 2.0), [PAL["rust_lt"], PAL["green"], PAL["stripe"], PAL["metal"]][i % 4], ms, bevel=0.2)
    B.finish("lib_market_stall", ao=0.35)

@model
def lib_scrap_pile():  # a heap of scrap: bent plates, a pipe, a gear and a tyre, rusty
    img = tex_rust("scrap_rust", PAL["rust"], PAL["rust_lt"], seed=32)
    rnd = random.Random(SEED2 + 2)
    B = Builder(); mt = B.mat(material("scrap_rust", img)); ms = B.mat(material("scrap_vc"))
    B.blob((0, 0, 0), (9, 7, 4.5), 1, 1.0, (0.75, 0.68, 0.6, 1), mt, rnd, amp=0.35, uvs=0.6)
    for i in range(6):
        a = rnd.uniform(0, math.tau); r = rnd.uniform(1, 6)
        B.box((math.cos(a) * r, math.sin(a) * r, rnd.uniform(3, 6)), (rnd.uniform(4, 8), 0.5, rnd.uniform(3, 5)), (1, 1, 1, 1), mt,
              rot=rnd.uniform(0, math.pi), uvmode="side", uvs=0.5)
    B.cyl((-3, 3, 5.5), 1.0, 1.0, 12, 6, PAL["metal"], ms, rot=(1.2, 0.4))
    B.cyl((5, -2, 2), 3.2, 3.2, 1.4, 8, PAL["black"], ms, rot=(0.9, 0))
    B.cyl((-6, -3, 3), 2.6, 2.6, 0.8, 10, PAL["metal"], ms, rot=(1.4, 0.3))
    B.finish("lib_scrap_pile", ao=0.5)

@model
def lib_scrap_fence():  # a scrap fence run: corrugated sheets of different heights nailed to posts
    img = tex_rust("fence_rust", PAL["metal"], PAL["rust_lt"], seed=33)
    rnd = random.Random(SEED2 + 3)
    B = Builder(); mt = B.mat(material("fence_rust", img)); ms = B.mat(material("fence_vc"))
    x = -20.0
    while x < 20:
        w = rnd.uniform(6, 9); h = rnd.uniform(11, 15)
        B.box((x + w / 2, rnd.uniform(-0.4, 0.4), h / 2), (w, 0.6, h), (1, 1, 1, 1), mt, rot=rnd.uniform(-0.05, 0.05), uvmode="side", uvs=0.5)
        x += w - 0.6
    for px_ in (-20, -6, 8, 20):
        B.box((px_, 0.8, 7.5), (1.2, 1.2, 15), PAL["wood_dk"], ms)
    B.finish("lib_scrap_fence", ao=0.4)

@model
def lib_lamp_post():  # a harbour / street lamp post: a cast base, a fluted post, a lantern with a warm glass
    B = Builder(); mi = B.mat(material("lamp"))
    B.box((0, 0, 1.0), (4.0, 4.0, 2.0), PAL["metal"], mi, bevel=0.4)
    B.cyl((0, 0, 2.0), 0.9, 0.7, 20, 8, PAL["metal"], mi)
    B.box((0, 0, 22.4), (3.4, 3.4, 0.8), PAL["black"], mi, bevel=0.2)
    B.cyl((0, 0, 22.8), 1.6, 1.9, 3.6, 6, hx("#FFD890"), mi)
    B.cyl((0, 0, 26.4), 2.4, 0.4, 2.2, 6, PAL["black"], mi)
    B.finish("lib_lamp_post", ao=0.25, top=0.2, bounce=0.2)

@model
def lib_fish_crates():  # a stack of fish crates: slatted wooden boxes, silver fish heaped in the top one, ice
    rnd = random.Random(SEED2 + 4)
    B = Builder(); mi = B.mat(material("fish"))
    for (x, y, z) in ((-4, 0, 0), (4, 0, 0), (0, 0.5, 4.2)):
        B.box((x, y, z + 2), (7.6, 6, 4), PAL["wood"], mi, bevel=0.3)
        for k in range(3):
            B.box((x, y - 3.05, z + 0.8 + k * 1.3), (7.2, 0.2, 0.5), PAL["wood_dk"], mi)
    for i in range(8):
        B.blob((rnd.uniform(-3, 3), rnd.uniform(-2, 2.5) + 0.5, 8.4), (1.8, 0.6, 0.5), 1, 1.0, hx("#B8C4C8"), mi, rnd, amp=0.1, flat_bottom=False)
    B.finish("lib_fish_crates", ao=0.4)

@model
def lib_net_rack():  # a net drying rack: two posts, a rail, a draped net (a sagging grid of ropes), floats
    B = Builder(); mi = B.mat(material("net"))
    for x in (-10, 10):
        B.cyl((x, 0, 0), 0.6, 0.5, 15, 5, PAL["wood_dk"], mi)
    B.cyl((-11, 0, 14.4), 0.5, 0.5, 22, 5, PAL["wood"], mi, rot=(0, math.pi / 2))
    rows, cols = 6, 10
    for r in range(rows):
        for c in range(cols):
            x0 = -10 + 20 * c / cols; x1 = -10 + 20 * (c + 1) / cols
            sag = lambda x: 2.5 * math.cos((x / 10) * math.pi / 2)
            z0 = 14 - r * 2.0 - sag(x0) * (r / rows); z1 = 14 - (r + 1) * 2.0 - sag(x0) * ((r + 1) / rows)
            z2 = 14 - (r + 1) * 2.0 - sag(x1) * ((r + 1) / rows); z3 = 14 - r * 2.0 - sag(x1) * (r / rows)
            col = hx("#8C7A5A") if (r + c) % 2 else hx("#6E604A")
            B.quad([(x0, 0.1, z0), (x0, 0.1, z1), (x1, 0.1, z2), (x1, 0.1, z3)], col, mi)
    for x in (-6, 0, 6):
        B.blob((x, 0.6, 2.6), (0.9, 0.9, 0.9), 0, 1.0, PAL["stripe"], mi, None, amp=0, flat_bottom=False)
    B.finish("lib_net_rack", ao=0.3)

@model
def lib_rope_coil():  # a coil of rope on the boards
    B = Builder(); mi = B.mat(material("rope"))
    for k in range(4):
        B.cyl((0, 0, k * 0.9), 4.0 - k * 0.5, 4.0 - k * 0.5, 0.9, 12, hx("#B49A6A") if k % 2 else hx("#9C8458"), mi, cap=(k == 3))
    B.cyl((0, 0, 0), 1.4, 1.4, 3.8, 8, hx("#5E4C34"), mi)
    B.finish("lib_rope_coil", ao=0.4)

@model
def lib_rowboat():  # a wooden rowboat: a tapered hull of planks, two thwarts, oars
    rnd = random.Random(SEED2 + 5)
    B = Builder(); mi = B.mat(material("boat"))
    L, W, H = 28, 10, 5
    n = 7
    bm = B.bm
    prev = None
    for i in range(n + 1):
        t = i / n
        x = -L / 2 + L * t
        w = W / 2 * math.sin(math.pi * (0.08 + 0.84 * t)) ** 0.7
        ring = [bm.verts.new((x, -w, H)), bm.verts.new((x, -w * 0.7, H * 0.35)), bm.verts.new((x, 0, 0)), bm.verts.new((x, w * 0.7, H * 0.35)), bm.verts.new((x, w, H))]
        if prev:
            for k in range(4):
                f = bm.faces.new([prev[k], ring[k], ring[k + 1], prev[k + 1]])
                B.tag([f], PAL["wood"] if (k + i) % 2 else hx("#A07850"), mi)
        prev = ring
    for x in (-5, 5):
        B.box((x, 0, H - 1.2), (2.2, W * 0.8, 0.6), PAL["wood_dk"], mi)
    B.box((0, 0, 0.8), (L * 0.75, 1.2, 0.4), PAL["wood_dk"], mi)
    for s in (-1, 1):
        B.cyl((-2, s * 5.5, H - 0.6), 0.35, 0.35, 16, 4, PAL["wood"], mi, rot=(0, math.pi / 2 - 0.15))
    B.finish("lib_rowboat", ao=0.35, top=0.3)

@model
def lib_bollard():  # a mooring bollard: an iron post with a cap and a rope turn
    B = Builder(); mi = B.mat(material("bollard"))
    B.cyl((0, 0, 0), 2.4, 2.0, 5.0, 8, PAL["black"], mi)
    B.cyl((0, 0, 5.0), 2.9, 2.9, 1.0, 8, PAL["metal"], mi)
    B.cyl((0, 0, 2.2), 2.5, 2.5, 1.0, 10, hx("#B49A6A"), mi, cap=False)
    B.finish("lib_bollard", ao=0.3)

@model
def lib_buoy():  # a channel buoy: a red / white float with a cage and a lamp
    B = Builder(); mi = B.mat(material("buoy"))
    B.cyl((0, 0, -1.0), 4.2, 3.4, 3.0, 10, hx("#C84A3A"), mi)
    B.cyl((0, 0, 2.0), 3.4, 1.6, 4.0, 10, hx("#E8E0D0"), mi)
    for k in range(4):
        a = k / 4 * math.tau
        B.cyl((math.cos(a) * 1.4, math.sin(a) * 1.4, 6), 0.25, 0.25, 4.0, 4, PAL["metal"], mi)
    B.cyl((0, 0, 10), 0.9, 0.9, 1.4, 6, hx("#FFD890"), mi)
    B.finish("lib_buoy", ao=0.2, top=0.3)

@model
def lib_anchor():  # a big anchor leaning on the boards (harbour decor)
    B = Builder(); mi = B.mat(material("anchor"))
    B.box((0, 0, 8), (1.8, 1.8, 16), PAL["metal"], mi, bevel=0.3)
    B.box((0, 0, 14.5), (8, 1.4, 1.4), PAL["metal"], mi, bevel=0.3)
    B.cyl((0, 0, 17), 1.8, 1.8, 0.8, 8, PAL["metal"], mi, rot=(math.pi / 2, 0), cap=False)
    for s in (-1, 1):
        B.box((s * 4.5, 0, 2.5), (8, 1.6, 1.6), PAL["metal"], mi, rot=0, bevel=0.3)
        B.cyl((s * 8.2, 0, 2.5), 1.6, 0.3, 4.0, 5, PAL["metal"], mi)
    B.finish("lib_anchor", ao=0.3)

@model
def lib_produce_crates():  # market produce: three open crates of fruit / roots on a pallet
    rnd = random.Random(SEED2 + 6)
    B = Builder(); mi = B.mat(material("produce"))
    B.box((0, 0, 0.5), (20, 9, 1.0), PAL["wood_dk"], mi)
    for i, col in enumerate((hx("#D07A3A"), hx("#8FA84A"), hx("#B8443A"))):
        x = -6.5 + i * 6.5
        B.box((x, 0, 3.0), (6, 7.5, 4), PAL["wood"], mi, bevel=0.3)
        for k in range(6):
            B.blob((x + rnd.uniform(-2, 2), rnd.uniform(-2.5, 2.5), 4.6), (1.0, 1.0, 0.9), 0, 1.0, col, mi, rnd, amp=0.05, flat_bottom=False)
    B.finish("lib_produce_crates", ao=0.4)

@model
def lib_canvas_awning():  # a striped canvas awning on a rail (to hang on a wall), scalloped front
    img = tex_canvas("awning_canvas", hx("#D8C49A"), hx("#B49E74"), seed=34)
    B = Builder(); mt = B.mat(material("awning_canvas", img)); ms = B.mat(material("awning_vc"))
    W = 32
    B.quad([(-W / 2, 0, 20), (W / 2, 0, 20), (W / 2, -12, 15), (-W / 2, -12, 15)], (1, 1, 1, 1), mt, uvs=[(0, 0), (3, 0), (3, 1), (0, 1)])
    for k in range(8):
        x0 = -W / 2 + k * W / 8
        B.quad([(x0, -12, 15), (x0 + W / 8, -12, 15), (x0 + W / 16, -12.1, 13)], hx("#4FA3C8") if k % 2 else hx("#E8D8B0"), ms)
    B.cyl((-W / 2, 0, 20), 0.4, 0.4, W, 5, PAL["metal"], ms, rot=(0, math.pi / 2))
    for s in (-1, 1):
        B.cyl((s * (W / 2 - 0.5), -6, 17.5), 0.3, 0.3, 7, 4, PAL["metal"], ms, rot=(1.15, 0))
    B.finish("lib_canvas_awning", ao=0.2, top=0.3)

@model
def lib_roof_tank():  # a rooftop water tank on a steel frame (Pyrite / port roofs)
    img = tex_rust("tank_rust", PAL["metal"], PAL["rust_lt"], seed=35)
    B = Builder(); mt = B.mat(material("tank_rust", img)); ms = B.mat(material("tank_vc"))
    for x in (-5, 5):
        for y in (-5, 5):
            B.box((x, y, 4), (1.0, 1.0, 8), PAL["metal"], ms)
    B.box((0, 0, 8.4), (12, 12, 0.8), PAL["metal"], ms)
    B.cyl((0, 0, 8.8), 6.0, 6.0, 9.0, 12, (1, 1, 1, 1), mt, uvs=0.5)
    B.cyl((0, 0, 17.8), 6.2, 1.0, 2.6, 12, PAL["rust"], ms)
    B.finish("lib_roof_tank", ao=0.4)

@model
def lib_neon_frame():  # an Under neon sign frame: a dark box with a glowing magenta / cyan tube outline (no text)
    B = Builder(); mi = B.mat(material("neon"))
    B.box((0, 0, 0), (24, 2.0, 10), PAL["black"], mi, bevel=0.4)
    for (x, z, w, h, col) in ((0, 4.2, 21, 0.7, hx("#FF5AC8")), (0, -4.2, 21, 0.7, hx("#FF5AC8")), (-10.3, 0, 0.7, 8.4, hx("#5AE8FF")), (10.3, 0, 0.7, 8.4, hx("#5AE8FF")),
                           (-4, 0, 7, 0.7, hx("#5AE8FF")), (5, 1.4, 6, 0.7, hx("#FF5AC8")), (5, -1.4, 6, 0.7, hx("#FF5AC8"))):
        B.box((x, -1.2, z), (w, 0.6, h), col, mi)
    B.finish("lib_neon_frame", ao=0.0, top=0.0, bounce=0.45)

@model
def lib_mailbox_post():  # a signpost with a mailbox: a wooden post, a tin box, a little pointer board (no text)
    B = Builder(); mi = B.mat(material("mailbox"))
    B.box((0, 0, 7), (1.4, 1.4, 14), PAL["wood_dk"], mi, bevel=0.2)
    B.box((0, -1.5, 11), (4, 5, 3.2), PAL["metal"], mi, bevel=0.6)
    B.box((3.5, 0, 13.6), (7, 0.6, 2.0), PAL["wood"], mi, bevel=0.2)
    B.box((2.0, -1.5, 13.2), (0.4, 0.4, 2.6), hx("#C84A3A"), mi)
    B.finish("lib_mailbox_post", ao=0.3)

@model
def lib_climb_face_v2():  # ROCK CLIMB, round 2 (fix of round 1's "layered cake"): a weathered face - one calm noise
    # relief (no alternating bands), strata only as faint, noise-warped colour drifts in the texture, a jagged crest,
    # worn ledges set INTO the face in a zig-zag, a few round holds
    rnd = random.Random(SEED2 + 7)
    w, h = 64, 64
    img = bpy.data.images.new("climb2_rock", w, h, alpha=False)
    px = [0.0] * (w * h * 4)
    for y in range(h):
        for x in range(w):
            warp = noise.noise(Vector((x * 0.07, y * 0.07, 11))) * 6.0
            band = 0.5 + 0.5 * math.sin((y + warp) * 0.35)
            c = [PAL["rock"][k] * (1 - band * 0.35) + PAL["rock_lt"][k] * band * 0.35 for k in range(3)]
            g = 0.9 + 0.12 * noise.noise(Vector((x * 0.3, y * 0.3, 4))) + 0.04 * (rnd.random() - 0.5)
            i = (y * w + x) * 4
            px[i], px[i + 1], px[i + 2], px[i + 3] = c[0] * g, c[1] * g, c[2] * g, 1.0
    img.pixels = px; img.pack()
    B = Builder(); mt = B.mat(material("climb2_rock", img)); ms = B.mat(material("climb2_vc"))
    W, H, D, NX, NZ = 52, 46, 10, 9, 8
    bm = B.bm
    def grid(y0, sign):
        g = []
        for k in range(NZ + 1):
            row = []
            for i in range(NX + 1):
                x, z = -W / 2 + W * i / NX, H * k / NZ
                edge = i in (0, NX)
                d = 0 if edge else noise.noise(Vector((x * 0.06, z * 0.06, 21))) * 3.2 + noise.noise(Vector((x * 0.2, z * 0.2, 5))) * 0.8
                zz = z
                if k == NZ: zz = z + noise.noise(Vector((x * 0.18, 3.3, 9))) * 6.0 - 2.0
                row.append(bm.verts.new((x * (1 - 0.1 * (z / H)), y0 - sign * d, zz)))
            g.append(row)
        for k in range(NZ):
            for i in range(NX):
                q = [g[k][i], g[k][i + 1], g[k + 1][i + 1], g[k + 1][i]]
                f = bm.faces.new(q if sign > 0 else list(reversed(q)))
                B.tag([f], (1, 1, 1, 1), mt, "side", 1.6)
                f.smooth = True
        return g
    front = grid(0, 1); back = grid(D, -1)
    for k in range(NZ):
        for i in (0, NX):
            f = bm.faces.new([front[k][i], back[k][i], back[k + 1][i], front[k + 1][i]] if i == 0 else [back[k][i], front[k][i], front[k + 1][i], back[k + 1][i]])
            B.tag([f], (1, 1, 1, 1), mt, "side", 1.6)
    top = [front[NZ][i] for i in range(NX + 1)] + [back[NZ][i] for i in range(NX, -1, -1)]
    f = bm.faces.new(top); B.tag([f], PAL["rock_dk"], ms)
    for st in range(7):
        z = 2.5 + st * 6.2
        x = -9 + (st % 2) * 15 + rnd.uniform(-2, 2)
        wd = rnd.uniform(8, 11)
        B.box((x, -1.6, z), (wd, 4.4, 1.3), PAL["sand_dk"], ms, bevel=0.5)            # a worn ledge, set into the face
        B.blob((x + (wd / 2 + 2) * (1 if st % 2 == 0 else -1), -2.4, z + 2.4), (1.0, 0.9, 0.9), 0, 1.0, PAL["rock_lt"], ms, rnd, amp=0.1, flat_bottom=False)
    B.finish("lib_climb_face_v2", ao=0.3, top=0.3)

@model
def lib_palm_short_v2():  # the short oasis palm, round 2 (fix of round 1's darkness): a lighter trunk, sun-lit fronds
    rnd = random.Random(SEED2 + 8)
    B = Builder(); mi = B.mat(material("palm2"))
    H, segs = 26, 7
    for s in range(segs):
        z = s * H / segs
        lean = (s / segs) ** 1.5 * 4.0
        B.cyl((lean, 0, z), 1.6 - s * 0.08, 1.45 - s * 0.08, H / segs + 0.2, 7, hx("#B8946A") if s % 2 else hx("#9C7A56"), mi)
    tx, tz = 4.0, H
    for k in range(9):
        a = k / 9 * math.tau + rnd.uniform(-0.15, 0.15)
        L = rnd.uniform(11, 15); prev = None
        for s in range(6):
            t = s / 5
            px_ = tx + math.cos(a) * L * t
            py_ = math.sin(a) * L * t
            pz = tz + 2.5 * math.sin(t * math.pi * 0.7) - 6.0 * t * t
            wd = 2.2 * math.sin(max(0.15, t) * math.pi) + 0.2
            sx, sy = -math.sin(a) * wd, math.cos(a) * wd
            pair = (B.bm.verts.new((px_ - sx, py_ - sy, pz - 0.6 * wd)), B.bm.verts.new((px_, py_, pz)), B.bm.verts.new((px_ + sx, py_ + sy, pz - 0.6 * wd)))
            if prev:
                for q in ((prev[0], prev[1], pair[1], pair[0]), (prev[1], prev[2], pair[2], pair[1])):
                    f = B.bm.faces.new(q); B.tag([f], hx("#86B05E") if k % 2 else hx("#6E9A4C"), mi)
            prev = pair
    B.blob((tx, 0, tz - 1.5), (2.0, 2.0, 1.6), 1, 1.0, hx("#7A6A40"), mi, rnd, amp=0.15, flat_bottom=False)
    B.finish("lib_palm_short_v2", ao=0.25, top=0.35, bounce=0.12)

# ---- round 2b: Saltwind's coast (open sea instead of a walled box) -------------------------------------------
def _grid_face(B, mi, W, H, NX, NZ, depth_fn, color=(1, 1, 1, 1), uvs=1.6):
    bm = B.bm
    g = []
    for k in range(NZ + 1):
        row = []
        for i in range(NX + 1):
            x, z = -W / 2 + W * i / NX, H * k / NZ
            y, zz = depth_fn(x, z, i, k)
            row.append(bm.verts.new((x, y, zz)))
        g.append(row)
    for k in range(NZ):
        for i in range(NX):
            f = bm.faces.new([g[k][i], g[k][i + 1], g[k + 1][i + 1], g[k + 1][i]])
            B.tag([f], color, mi, "side", uvs)
            f.smooth = True
    return g

@model
def lib_coast_cliff():  # a coastal cliff segment: a weathered sandstone face, a scrubby crest, a rubble foot
    rnd = random.Random(SEED2 + 9)
    img = tex_strata("coast_strata", [hx("#C9A27A"), hx("#D9B98A"), hx("#B98F66"), hx("#D2AE80")], seed=19)
    B = Builder(); mt = B.mat(material("coast_rock", img)); ms = B.mat(material("coast_vc"))
    W, H, NX, NZ = 120, 52, 12, 7
    def front(x, z, i, k):
        d = noise.noise(Vector((x * 0.05, z * 0.05, 31))) * 5.0 + noise.noise(Vector((x * 0.18, z * 0.18, 7))) * 1.2
        lean = (z / H) * 6.0  # the face leans back a little
        zz = z + (noise.noise(Vector((x * 0.11, 2.2, 13))) * 6.0 if k == NZ else 0)
        return -d + lean, zz
    g = _grid_face(B, mt, W, H, NX, NZ, front)
    # the crest: a flat-ish top running back, scrub tufts
    bm = B.bm
    back = [bm.verts.new((g[NZ][i].co.x, 30.0, g[NZ][i].co.z + rnd.uniform(-1, 1))) for i in range(NX + 1)]
    for i in range(NX):
        f = bm.faces.new([g[NZ][i], g[NZ][i + 1], back[i + 1], back[i]]); B.tag([f], hx("#B8A06A"), ms)
    for i in range(9):
        x = rnd.uniform(-W / 2 + 6, W / 2 - 6)
        B.blob((x, rnd.uniform(6, 24), H + rnd.uniform(-1, 3)), (3.2, 3.0, 2.0), 1, 1.0, PAL["scrub"], ms, rnd, amp=0.3)
    for i in range(10):  # rubble at the foot
        x = rnd.uniform(-W / 2, W / 2)
        B.blob((x, rnd.uniform(-9, -4), 0), (rnd.uniform(2, 5), rnd.uniform(2, 4), rnd.uniform(1.5, 3.5)), 1, 1.0, hx("#B98F66"), ms, rnd, amp=0.25)
    B.finish("lib_coast_cliff", ao=0.35, top=0.3)

@model
def lib_dune_skirt():  # a sand skirt: a wide, low dune apron that rolls away from the hamlet (fills the edge of the world)
    rnd = random.Random(SEED2 + 10)
    img = tex_speckle("dune_sand", PAL["sand"], PAL["sand_dk"], hx("#E6CFA4"), seed=21)
    B = Builder(); mt = B.mat(material("dune_sand", img))
    W, D, NX, NZ = 200, 120, 10, 6
    bm = B.bm
    g = []
    for k in range(NZ + 1):
        row = []
        for i in range(NX + 1):
            x, y = -W / 2 + W * i / NX, D * k / NZ
            h = 18.0 * (y / D) ** 1.4 + noise.noise(Vector((x * 0.03, y * 0.04, 3))) * 6.0 * (y / D)
            row.append(bm.verts.new((x, y, h - 0.5)))
        g.append(row)
    for k in range(NZ):
        for i in range(NX):
            f = bm.faces.new([g[k][i], g[k][i + 1], g[k + 1][i + 1], g[k + 1][i]])
            B.tag([f], (1, 1, 1, 1), mt, "top", 1.5); f.smooth = True
    for i in range(6):
        B.blob((rnd.uniform(-W / 2, W / 2), rnd.uniform(D * 0.3, D * 0.9), 6), (3.0, 3.0, 2.0), 1, 1.0, PAL["scrub_lt"], mt, rnd, amp=0.3)
    B.finish("lib_dune_skirt", ao=0.15, top=0.35)

@model
def lib_pier():  # a wooden pier: a plank deck on posts, cross-bracing, a ladder, two bollards at the end
    B = Builder(); mi = B.mat(material("pier"))
    L, Wd, H = 84, 16, 4.0
    for k in range(14):
        y = -k * L / 14
        B.box((0, y - L / 28, H), (Wd, L / 14 - 0.5, 0.8), PAL["wood"] if k % 2 else hx("#A07850"), mi)
    for k in range(5):
        y = -k * L / 4 - 1
        for x in (-Wd / 2 + 1, Wd / 2 - 1):
            B.cyl((x, y, -6), 0.9, 0.9, H + 6, 6, PAL["wood_dk"], mi)
    B.box((0, -L / 2, H - 1.6), (Wd - 2, L, 0.6), PAL["wood_dk"], mi)
    for x in (-Wd / 2 + 2, Wd / 2 - 2):
        B.cyl((x, -L + 2, H + 0.4), 1.4, 1.2, 3.0, 8, PAL["black"], mi)
    for k in range(4):
        B.box((Wd / 2 + 0.6, -L + 6, H - k * 2.2), (0.4, 3.0, 0.4), PAL["metal"], mi)
    B.finish("lib_pier", ao=0.3, top=0.3)

# ---- run -----------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models2.py", "seed": SEED2,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library2_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
