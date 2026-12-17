# COLOSSEUM+ asset library (assets round 4): the DETAIL PASS - every original library model that has no disc
# equivalent (COLOSSEUM_PLUS.md 17.16) rebuilt to the disc's level of detail, plus the plants re-made as alpha-cut
# cards like the disc's foliage. Same model names / files as rounds 1-3 (lib_*.glb), so every catalog id upgrades.
# Run (TEMP / config on a scratch drive, see ../run_blender.ps1):
#   blender.exe -b --factory-startup --python make_library_models4.py -- <outdir> [name,name,...]
#
# What the LoD study measured on the disc (assets round 4, 290 disc pieces vs 54 originals):
#   * the disc's props are NOT high-poly (crates 24-114 tris, barrels 24-86, rocks 60-400, the palm 416) - their detail is
#     the TEXTURE: every surface painted, ~5-30 texels per field unit (mean 12.3), on top of baked vertex light (luminance
#     spread sd ~59 of 255); foliage = alpha-cut cards (the palm's fronds, Mt. Battle's ferns / bushes).
#   * rounds 1-3's originals: 44 of 54 had NO texture (vertex colour only), the rest one 64 px map at ~2 texels/u
#     (mean 2.7), vertex light sd ~38, plants as solid ribbons.
# So this pass (seeded; no disc data - every texel below is painted here):
#   1. textures: the painted maps of rounds 1-3 at 128 px with 12.8 u tiles (10 texels/u), and every untextured face gets a
#      DETAIL MAP of its material class (stone / sand / wood / metal / leaf / cloth / bone), 128 px, 12.8 u tiles, box-
#      projected per face (the colour stays in the vertex colours: map x COLOR_0, like the disc's texture x vertex light);
#   2. light: real ambient occlusion (BVH ray casts, 20 rays per corner) baked into the vertex colours with the old sun /
#      top terms - the contact shadow and crevices the disc's rooms have;
#   3. silhouettes: rounder cylinders (x1.5 segments) and two-segment bevels;
#   4. plants (desert shrub, dry grass, reeds): crossed alpha-cut cards with painted blades / leaves.
# Images without alpha are written as JPEG (q 88), cards as PNG.
import os, sys, math, random, json
_here = os.path.dirname(os.path.abspath(__file__))
def _read(n): return open(os.path.join(_here, n), encoding="utf-8").read()
_s1 = _read("make_library_models.py")
exec(_s1.split("# ---- the models")[0], globals())
exec(_s1.split("# ---- the models")[1].split(chr(10), 1)[1].split("# ---- run")[0], globals())
ALL = dict(MODELS)
for _f in ("make_library_models2.py", "make_library_models3.py"):
    exec(_read(_f).split("# ---- run")[0], globals())
    ALL.update(MODELS)
MODELS.clear(); MODELS.update(ALL)
from mathutils import Vector, noise
from mathutils.bvhtree import BVHTree
SEED4 = 404

# the models whose catalog entries now cut the DISC's own model (17.16): their round 1-3 .glb stays as the fallback
SWAPPED = {"lib_palm_short", "lib_palm_short_v2", "lib_boulder", "lib_scrap_pile", "lib_scrap_fence", "lib_lamp_post",
           "lib_signpost_old", "lib_orre_pine", "lib_basalt_rock", "lib_lava_vent"}
for _n in SWAPPED: MODELS.pop(_n, None)

TEX = 128            # detail map side (px)
TILE = 12.8          # field units per texture tile -> 10 texels / u (the disc's mean is 12.3)
UVK = 32.0 / TILE    # rounds 1-3 tiled their maps every 32 u (uvs 1.0)

# ---- 1. textures ------------------------------------------------------------------------------------------------
_tex1 = {"strata": tex_strata, "speckle": tex_speckle, "canvas": tex_canvas, "rust": tex_rust}
def tex_strata(name, bands, w=64, h=64, seed=1, crack=None): return _tex1["strata"](name, bands, TEX, TEX, seed, crack)
def tex_speckle(name, base, dark, light, seed=4, w=64, h=64, lichen=None): return _tex1["speckle"](name, base, dark, light, seed, TEX, TEX, lichen)
def tex_canvas(name, base, dark, seed=2, w=64, h=64): return _tex1["canvas"](name, base, dark, seed, TEX, TEX)
def tex_rust(name, base, light, seed=3, w=64, h=64, stripe=None): return _tex1["rust"](name, base, light, seed, TEX, TEX, stripe)

def _tile_noise(x, y, w, h, sc, z):
    """seamless fbm-ish noise on a w x h tile (four corner samples blended)"""
    def f(px, py): return noise.noise(Vector((px * sc, py * sc, z)))
    a = f(x, y) * (w - x) * (h - y) + f(x - w, y) * x * (h - y) + f(x, y - h) * (w - x) * y + f(x - w, y - h) * x * y
    return a / (w * h)

_DCACHE = {}
def detail_pixels(kind, w=TEX):
    """a class detail map as a flat RGBA list (values ~0.65..1.0: it darkens the vertex colour by its grain)"""
    if kind in _DCACHE: return _DCACHE[kind]
    rnd = random.Random(SEED4 + hash(kind) % 997)
    h = w
    px = [1.0] * (w * h * 4)
    def put(x, y, c):
        i = ((y % h) * w + (x % w)) * 4
        px[i], px[i + 1], px[i + 2] = c
    for y in range(h):
        for x in range(w):
            n1 = _tile_noise(x, y, w, h, 0.045, 1.3)
            n2 = _tile_noise(x, y, w, h, 0.16, 7.1)
            n3 = _tile_noise(x, y, w, h, 0.5, 3.7)
            if kind == "stone":
                v = 0.78 + 0.22 * n1 + 0.13 * n2 + 0.08 * n3
                c = (v * (1.0 + 0.04 * n2), v * (1.0 - 0.01 * n2), v * (0.96 - 0.03 * n1))
            elif kind == "sand":
                v = 0.86 + 0.08 * n1 + 0.1 * n3
                c = (v, v * 0.98, v * 0.93)
            elif kind == "wood":
                g = math.sin((x + 9 * _tile_noise(x, y, w, h, 0.03, 5.0)) * (math.tau * 6 / w))
                v = 0.78 + 0.14 * g + 0.08 * n3 + 0.08 * n1
                if y % 32 == 0: v *= 0.6  # plank ends
                c = (v, v * 0.97, v * 0.93)
            elif kind == "metal":
                v = 0.8 + 0.15 * n1 + 0.07 * n3
                streak = max(0.0, _tile_noise(x, y, w, h * 8, 0.12, 9.0) * 2.6 - 0.2)
                c = (v * (1.0 + 0.04 * streak), v * (1.0 - 0.22 * streak), v * (1.0 - 0.36 * streak))
                if x % 64 in (0, 1) or y % 64 in (0, 1): c = tuple(k * 0.62 for k in c)  # panel seams
            elif kind == "leaf":
                vein = abs(math.sin((x + 4 * n2) * math.tau * 8 / w))
                v = 0.74 + 0.14 * n2 + 0.1 * (1 - vein) + 0.05 * n3
                c = (v * 0.96, v, v * 0.92)
            elif kind == "cloth":
                weave = 0.95 + 0.05 * ((x + y) % 2)
                v = (0.84 + 0.1 * n1 + 0.04 * n3) * weave
                if x % 32 == 0: v *= 0.85
                c = (v, v * 0.98, v * 0.95)
            elif kind == "bone":
                v = 0.86 + 0.08 * n1 + 0.06 * n3
                c = (v, v * 0.97, v * 0.92)
            else:
                v = 0.92 + 0.05 * n2
                c = (v, v, v)
            j = 0.97 + 0.06 * rnd.random()
            put(x, y, tuple(max(0.0, min(1.0, k * j)) for k in c))
    # small features per class
    if kind in ("stone", "sand"):
        for _ in range(10 if kind == "stone" else 3):  # hairline cracks
            x, y = rnd.uniform(0, w), rnd.uniform(0, h); a = rnd.uniform(0, math.tau)
            for s in range(rnd.randint(10, 26)):
                a += rnd.uniform(-0.5, 0.5); x += math.cos(a); y += math.sin(a)
                i = ((int(y) % h) * w + int(x) % w) * 4
                for k in range(3): px[i + k] *= 0.72
        for _ in range(140):  # pebbles / pits
            x, y = rnd.randrange(w), rnd.randrange(h); k = rnd.choice((0.8, 1.06))
            i = (y * w + x) * 4
            for q in range(3): px[i + q] = min(1.0, px[i + q] * k)
    if kind == "metal":
        for gy in range(8, h, 32):
            for gx in range(8, w, 32):  # rivets: a dark ring and a lit dot
                for dx, dy in ((0, 0), (1, 0), (0, 1), (1, 1)):
                    i = (((gy + dy) % h) * w + (gx + dx) % w) * 4
                    for q in range(3): px[i + q] *= 0.7
    if kind == "wood":
        for _ in range(5):  # knots
            cx, cy = rnd.randrange(w), rnd.randrange(h)
            for dy in range(-3, 4):
                for dx in range(-2, 3):
                    if dx * dx / 4 + dy * dy / 9 <= 1:
                        i = (((cy + dy) % h) * w + (cx + dx) % w) * 4
                        for q in range(3): px[i + q] *= 0.75
    _DCACHE[kind] = px
    return px

def detail_image(kind):
    img = bpy.data.images.get("detail_" + kind)
    if img: return img
    img = bpy.data.images.new("detail_" + kind, TEX, TEX, alpha=False)
    img.pixels = detail_pixels(kind)
    img.file_format = "JPEG"
    img.pack()
    return img

# palette name -> class (rounds 1-3's colours; the closest palette entry decides)
CLASS_WORDS = [("fire", None), ("ember", None), ("accent", None), ("gold", "metal"), ("stripe", "metal"), ("black", "metal"),
               ("rust", "metal"), ("metal", "metal"), ("wood", "wood"), ("bark", "wood"), ("hull", "wood"), ("canvas", "cloth"),
               ("bone", "bone"), ("barnacle", "bone"), ("spine", "bone"), ("sand", "sand"), ("dune", "sand"), ("green", "leaf"),
               ("scrub", "leaf"), ("reed", "leaf"), ("leaf", "leaf"), ("pine", "leaf"), ("kelp", "leaf"), ("sea", "leaf"), ("cactus", "leaf"),
               ("grass", "leaf"), ("lichen", "stone"), ("coral", "stone"), ("rock", "stone"), ("crack", "stone"), ("granite", "stone"),
               ("stone", "stone"), ("basalt", "stone"), ("ash", "stone"), ("wet", "stone")]
def class_of(col):
    best, bd = None, 1e9
    for name, c in PAL.items():
        d = sum((c[k] - col[k]) ** 2 for k in range(3))
        if d < bd: best, bd = name, d
    if bd > 0.02: return "plain" if max(col[:3]) > 0.97 and min(col[:3]) > 0.9 else "stone"
    for w_, k in CLASS_WORDS:
        if w_ in best: return k or "plain"
    return "stone"

# ---- 2.-3. the Builder: uv tiles, rounder shapes, detail materials, real AO ---------------------------------------
_tag1, _cyl1, _box1b, _finish1 = Builder.tag, Builder.cyl, Builder.box, Builder.finish
def _tag4(self, faces, color, mi=0, uvmode=None, uvs=1.0):
    return _tag1(self, faces, color, mi, uvmode, uvs / UVK)
def _cyl4(self, c, r1, r2, h, seg, color, mi=0, cap=True, rot=(0, 0), uvmode="cyl", uvs=1.0, jitter=0.0, rnd=None):
    seg2 = max(seg, int(round(seg * 1.5))) if seg >= 5 else seg
    return _cyl1(self, c, r1, r2, h, seg2, color, mi, cap, rot, uvmode, uvs, jitter, rnd)
Builder.tag, Builder.cyl = _tag4, _cyl4

def _textured(m):
    return m is not None and m.use_nodes and any(n.type == "TEX_IMAGE" for n in m.node_tree.nodes)

def _finish4(self, name, ao=0.45, top=0.25, sun=(0.35, -0.45, 0.82), bounce=0.0):
    bm = self.bm
    bm.normal_update()
    if not self.mats: self.mat(material(name + "_vc"))  # faces at index 0 keep the plain vertex-colour material
    # detail materials for the untextured, opaque faces (one material per class), box-projected uvs
    cls_mat = {}
    for f in bm.faces:
        m = self.mats[f.material_index] if f.material_index < len(self.mats) else None
        if _textured(m) or (m is not None and m.blend_method in ("BLEND", "CLIP")): continue
        k = class_of(self.facecol.get(f, (1, 1, 1, 1)))
        if k == "plain": continue
        if k not in cls_mat: cls_mat[k] = self.mat(material("detail_" + k + "_" + name, detail_image(k)))
        f.material_index = cls_mat[k]
        n = f.normal
        ax = max(range(3), key=lambda q: abs(n[q]))
        for l in f.loops:
            co = l.vert.co
            if ax == 2: u, v = co.x, co.y
            elif ax == 0: u, v = co.y, co.z
            else: u, v = co.x, co.z
            l[self.uv].uv = (u / TILE, v / TILE)
    # ambient occlusion by rays (the whole model occludes itself; the ground plane below it too)
    bvh = BVHTree.FromBMesh(bm)
    zs = [v.co.z for v in bm.verts]
    z0, z1 = min(zs), max(zs)
    xs = [v.co.x for v in bm.verts]; ys = [v.co.y for v in bm.verts]
    size = max(1.0, max(xs) - min(xs), max(ys) - min(ys), z1 - z0)
    reach = size * 0.45
    rnd = random.Random(SEED4)
    dirs = []
    for k in range(20):  # cosine-ish hemisphere set (z up), turned per vertex normal below
        u1, u2 = (k + 0.5) / 20, rnd.random()
        r = math.sqrt(u1); a = math.tau * (u2 + k * 0.618)
        dirs.append(Vector((r * math.cos(a), r * math.sin(a), math.sqrt(max(0.0, 1 - u1)))))
    occ_of = {}
    for v in bm.verts:
        nrm = v.normal if v.normal.length > 0.5 else Vector((0, 0, 1))
        t = nrm.orthogonal().normalized(); b = nrm.cross(t)
        hit = 0
        org = v.co + nrm * 0.05
        for d in dirs:
            w_ = t * d.x + b * d.y + nrm * d.z
            if w_.z < 0 and org.z + w_.z * reach < z0 - 0.01:  # the ground under the model
                hit += 1; continue
            loc, _, _, _ = bvh.ray_cast(org, w_, reach)
            if loc is not None: hit += 1
        occ_of[v] = hit / len(dirs)
    span = max(1e-3, z1 - z0)
    sv = Vector(sun).normalized()
    boost = 1.2  # the detail maps average ~0.82: the vertex colours carry that back
    for f in bm.faces:
        base = self.facecol.get(f, (1, 1, 1, 1))
        m = self.mats[f.material_index] if f.material_index < len(self.mats) else None
        tex = _textured(m)
        card = m is not None and m.blend_method == "CLIP"
        for l in f.loops:
            v = l.vert
            hgt = (v.co.z - z0) / span
            if card:  # alpha cards: the colour is painted; only a soft darkening toward the root
                k = 0.72 + 0.3 * hgt
                l[self.col] = (min(1.0, k * base[0]), min(1.0, k * base[1]), min(1.0, k * base[2]), 1.0)
                continue
            occ = (1.0 - ao * 1.25 * occ_of[v]) * (1.0 - 0.18 * (1.0 - hgt) ** 2)
            nrm = f.normal if f.smooth is False else v.normal
            light = 0.62 + top * max(0.0, nrm.z) + 0.3 * max(0.0, nrm.dot(sv)) + bounce
            k = boost if tex else 1.0
            c = [max(0.0, min(1.0, base[q] * occ * light * k)) for q in range(3)]
            l[self.col] = (c[0], c[1], c[2], base[3])
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(obj)
    for m in self.mats: me.materials.append(m)
    if not self.mats: me.materials.append(material(name + "_vc"))
    return obj
Builder.finish = _finish4

# rounder bevels: the shared box (with round 2's tagging fix) at two bevel segments
def _box4(self, c, s, color, mi=0, bevel=0.0, rot=0.0, uvmode="side", uvs=1.0):
    before = set(self.bm.faces)
    ret = bmesh.ops.create_cube(self.bm, size=1.0)
    vs = ret["verts"]
    for v in vs:
        x, y, z = v.co.x * s[0], v.co.y * s[1], v.co.z * s[2]
        if rot:
            cr, sr = math.cos(rot), math.sin(rot)
            x, y = cr * x - sr * y, sr * x + cr * y
        v.co = Vector((c[0] + x, c[1] + y, c[2] + z))
    if bevel > 0:
        edges = list({e for v in vs for e in v.link_edges})
        bmesh.ops.bevel(self.bm, geom=vs + edges, offset=bevel, segments=2, affect="EDGES", profile=0.5)
    new = [f for f in self.bm.faces if f not in before]
    self.tag(new, color, mi, uvmode, uvs)
    return new
Builder.box = _box4

# ---- 4. plants as alpha-cut cards ------------------------------------------------------------------------------
def card_image(name, painter, w=128, h=128):
    img = bpy.data.images.new(name, w, h, alpha=True)
    px = [0.0] * (w * h * 4)
    painter(px, w, h)
    img.pixels = px
    img.file_format = "PNG"
    img.alpha_mode = "STRAIGHT"
    img.pack()
    return img

def card_material(name, image):
    m = material(name, image)
    nt = m.node_tree
    tex = [n for n in nt.nodes if n.type == "TEX_IMAGE"][0]
    rnd_ = nt.nodes.new("ShaderNodeMath")  # Round = alpha clip at 0.5: the glTF exporter writes alphaMode MASK
    rnd_.operation = "ROUND"
    nt.links.new(tex.outputs["Alpha"], rnd_.inputs[0])
    nt.links.new(rnd_.outputs[0], nt.nodes["Principled BSDF"].inputs["Alpha"])
    m.blend_method = "CLIP"
    m.alpha_threshold = 0.4
    return m

def _blade(px, w, h, x0, y0, x1, y1, bend, wid, col, tip=None):
    """paint a tapering, bent blade from (x0, y0) (root, bottom) to (x1, y1) into an RGBA list"""
    steps = int(max(abs(x1 - x0), abs(y1 - y0)) * 1.5) + 2
    for s in range(steps + 1):
        t = s / steps
        cx = x0 + (x1 - x0) * t + bend * math.sin(t * math.pi * 0.8) * t
        cy = y0 + (y1 - y0) * t
        r = max(0.6, wid * (1 - t) ** 0.8)
        shade = min(1.0, (0.85 + 0.25 * t) * 1.1)
        c = tip if (tip and t > 0.82) else col
        for dx in range(int(-r - 1), int(r + 2)):
            xx, yy = int(cx + dx), int(cy)
            if 0 <= xx < w and 0 <= yy < h and abs(dx) <= r:
                i = (yy * w + xx) * 4
                edge = 0.88 if abs(dx) > r - 1 else 1.0
                px[i], px[i + 1], px[i + 2], px[i + 3] = c[0] * shade * edge, c[1] * shade * edge, c[2] * shade * edge, 1.0

def cross_cards(B, mi, cx, cy, wd, ht, n, rot0=0.0, lean=0.0, z0=0.0, uv=(0, 0, 1, 1), color=(1, 1, 1, 1)):
    """n vertical quads crossing at (cx, cy) - the disc's fern / bush cards"""
    u0, v0, u1, v1 = uv
    for k in range(n):
        a = rot0 + k * math.pi / n
        dx, dy = math.cos(a) * wd / 2, math.sin(a) * wd / 2
        lx, ly = -math.sin(a) * lean, math.cos(a) * lean
        q = [(cx - dx, cy - dy, z0), (cx + dx, cy + dy, z0), (cx + dx + lx, cy + dy + ly, z0 + ht), (cx - dx + lx, cy - dy + ly, z0 + ht)]
        f = B.quad(q, color, mi, uvs=[(u0, v0), (u1, v0), (u1, v1), (u0, v1)])

def paint_drygrass(px, w, h):
    rnd = random.Random(SEED4 + 11)
    for k in range(34):
        x0 = rnd.uniform(w * 0.3, w * 0.7)
        _blade(px, w, h, x0, 0, x0 + rnd.uniform(-w * 0.45, w * 0.45), rnd.uniform(h * 0.45, h * 0.98), rnd.uniform(-10, 10), rnd.uniform(2.2, 3.4),
               PAL["grass_dry"] if k % 3 else PAL["grass_dk"], tip=PAL["sand"])

def paint_reeds(px, w, h):
    rnd = random.Random(SEED4 + 12)
    for k in range(20):
        x0 = rnd.uniform(w * 0.3, w * 0.7)
        x1 = x0 + rnd.uniform(-w * 0.25, w * 0.25); y1 = rnd.uniform(h * 0.65, h * 0.99)
        _blade(px, w, h, x0, 0, x1, y1, rnd.uniform(-6, 6), rnd.uniform(2.6, 3.8), PAL["green"] if k % 3 else PAL["reed"])
        if k % 5 == 0:  # a cat-tail head
            for yy in range(int(y1 - 12), int(y1 - 2)):
                for xx in range(int(x1 - 2), int(x1 + 3)):
                    if 0 <= xx < w and 0 <= yy < h:
                        i = (yy * w + xx) * 4
                        c = PAL["wood_dk"]; px[i], px[i + 1], px[i + 2], px[i + 3] = c[0], c[1], c[2], 1.0

def paint_scrub(px, w, h):
    """dry scrub: twiggy stems + small grey-green leaves in clumps"""
    rnd = random.Random(SEED4 + 13)
    for k in range(14):
        x0 = rnd.uniform(w * 0.35, w * 0.65)
        x1, y1 = x0 + rnd.uniform(-w * 0.42, w * 0.42), rnd.uniform(h * 0.5, h * 0.9)
        _blade(px, w, h, x0, 0, x1, y1, rnd.uniform(-8, 8), 1.0, PAL["wood_dk"])
        for _ in range(26):  # leaves around the twig's upper half
            t = rnd.uniform(0.35, 1.0)
            cx, cy = x0 + (x1 - x0) * t + rnd.uniform(-7, 7), y1 * t + rnd.uniform(-6, 6)
            r = rnd.uniform(2.0, 3.6)
            col = PAL["scrub"] if rnd.random() < 0.6 else (PAL["scrub_lt"] if rnd.random() < 0.6 else PAL["green_dk"])
            for dy in range(int(-r), int(r) + 1):
                for dx in range(int(-r), int(r) + 1):
                    if dx * dx + dy * dy * 1.8 <= r * r:
                        xx, yy = int(cx + dx), int(cy + dy)
                        if 0 <= xx < w and 0 <= yy < h:
                            i = (yy * w + xx) * 4
                            s = 0.8 + 0.2 * (dy + r) / (2 * r)
                            px[i], px[i + 1], px[i + 2], px[i + 3] = col[0] * s, col[1] * s, col[2] * s, 1.0

@model
def lib_dry_grass():  # dry desert grass: 3 tufts of crossed cards with painted straw blades
    rnd = random.Random(SEED4 + 1)
    B = Builder(); mi = B.mat(card_material("drygrass_card", card_image("drygrass_card", paint_drygrass)))
    for k, (x, y, s) in enumerate(((0, 0, 1.0), (3.2, 1.6, 0.75), (-2.8, 2.2, 0.8))):
        cross_cards(B, mi, x, y, 9.0 * s, 9.5 * s, 3, rot0=rnd.uniform(0, math.pi), lean=0.6)
    B.finish("lib_dry_grass", ao=0.35, top=0.25)

@model
def lib_reeds():  # oasis reeds: 4 crossed cards of painted blades + cat-tails
    rnd = random.Random(SEED4 + 2)
    B = Builder(); mi = B.mat(card_material("reeds_card", card_image("reeds_card", paint_reeds)))
    for k, (x, y, s) in enumerate(((0, 0, 1.0), (2.6, -1.8, 0.85), (-2.4, 1.2, 0.9))):
        cross_cards(B, mi, x, y, 8.0 * s, 16.0 * s, 3, rot0=rnd.uniform(0, math.pi), lean=0.8)
    B.finish("lib_reeds", ao=0.4, top=0.2)

@model
def lib_desert_shrub():  # dry scrub: a woody base, then crossed cards of twigs and grey-green leaves
    rnd = random.Random(SEED4 + 3)
    B = Builder(); mi = B.mat(card_material("scrub_card", card_image("scrub_card", paint_scrub)))
    ms = B.mat(material("scrub_stems"))
    for i in range(5):
        a = i / 5 * math.tau
        B.cyl((math.cos(a) * 0.6, math.sin(a) * 0.6, 0), 0.4, 0.22, 2.2, 5, PAL["wood_dk"], ms, rot=(0.25 * math.sin(a), 0.25 * math.cos(a)))
    cross_cards(B, mi, 0, 0, 11.0, 7.0, 4, rot0=rnd.uniform(0, 1), lean=0.0)
    for k in range(3):
        a = k / 3 * math.tau + 0.4
        cross_cards(B, mi, math.cos(a) * 2.6, math.sin(a) * 2.6, 7.0, 5.0, 2, rot0=a, lean=0.4)
    B.finish("lib_desert_shrub", ao=0.45, top=0.25)

# ---- run --------------------------------------------------------------------------------------------------------
def export4(name):
    path = os.path.join(OUT, name + ".glb")
    for img in bpy.data.images:  # opaque maps as JPEG, the alpha-cut cards as PNG
        img.file_format = "PNG" if img.name.endswith("_card") else "JPEG"
    textured = len(bpy.data.images) > 0
    kw = dict(filepath=path, export_format="GLB", export_yup=True, export_apply=True, export_animations=False,
              export_skins=False, export_extras=False, export_cameras=False, export_lights=False, export_materials="EXPORT",
              export_texcoords=textured,
              export_image_format="AUTO" if any(i.name.endswith("_card") for i in bpy.data.images) else "JPEG")
    try:
        bpy.ops.export_scene.gltf(export_vertex_color="ACTIVE", export_jpeg_quality=88, **kw)
    except TypeError:
        bpy.ops.export_scene.gltf(export_colors=True, **kw)
    tris = sum(len(p.vertices) - 2 for o in bpy.context.scene.objects if o.type == "MESH" for p in o.data.polygons)
    print("EXPORTED", name, os.path.getsize(path), "bytes", tris, "tris", len(bpy.data.images), "images")
    return path, tris

manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models4.py", "seed": SEED4,
            "units": "1 BU = 1 field unit", "texture": TEX, "tile_u": TILE, "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export4(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library4_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
