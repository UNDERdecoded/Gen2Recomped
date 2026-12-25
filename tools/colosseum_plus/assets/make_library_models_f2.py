# COLOSSEUM+ asset library (CPLUS-FOLIAGE-2, 2026-12-24, tag "-- foliage2"): the roadside / room PLANTS re-made at BUILD-9 / 13
# quality (user: "the bushes and grass in the road areas are very primitive and rough; please make them more realistic and
# fitting to the game"). Rounds 1-4 drew them as 2-3 crossed flat cards (dry grass / reeds: 18 tris) or plain solid ovals
# (paddle cactus) that read as flat sheets up close. Same names, same footprints / heights / pivots (every catalog row,
# RoadBiomeDecor / RoadDecor pick and room placement upgrades as it is), new build:
#   * DRY GRASS: a bunchgrass tussock - 22 arching blade strips (each a bent 4-segment ribbon carrying a painted bundle of
#     blades) fanned round a tight crown, the outer ones curving down, seed stalks standing out of it; reads round from
#     every side.
#   * DESERT SHRUB: a woody crown (forked, tapering bark limbs) under ~40 small leaf-spray cards set over a lumpy dome, each
#     facing outward with a random tilt, + a dark core; the twigs show at the edges.
#   * PADDLE CACTUS: real thick pads (flattened, obovate, 10 x 6 rings), chained and branching from pad rims, a painted skin
#     (mottled green, areoles with spine tufts on a staggered grid, a paler rim), red-violet fruit on the top rims.
#   * REEDS: 18 tall bending reed strips (painted long blades) in two clumps, cattail heads as real geometry on stalks.
#   Cards are alpha-cut (alphaMode MASK, PNG; transparent texels carry the card's mean colour so mips don't fringe dark),
#   painted anti-aliased at 2x and filtered; ray-traced AO + height shade baked into COLOR_0 (BUILD-9's bake, u16), and the
#   cards' NORMALS point up / outward (the plant is lit as one mass like the field cover, not card by card).
# Built headless from code: no disc data, no reference image; seeded. Run:
#   blender.exe -b --factory-startup --python make_library_models_f2.py -- <outdir> [name,name,...]
import os
_heref2 = os.path.dirname(os.path.abspath(__file__))
_S9 = open(os.path.join(_heref2, "make_library_models_b9.py"), encoding="utf-8").read()
exec(_S9[:_S9.rindex("\nmanifest = {")])   # BUILD-9's Builder / painting / AO / export helpers (its MODELS cleared below)
MODELS.clear()
from mathutils import Matrix
SEEDF2 = 2424

# ---- anti-aliased card painting (numpy, 2x supersampled) ----------------------------------------------------------------------
class Card:
    def __init__(self, w, h, ss=2):
        self.w, self.h, self.ss = w, h, ss
        W, H = w * ss, h * ss
        self.rgb = np.zeros((H, W, 3)); self.cov = np.zeros((H, W))

    def disc(self, x, y, r, col):
        """a hard disc at (x, y) px (y up from the card's bottom), radius r px, in output pixels"""
        s = self.ss; H, W = self.cov.shape
        X, Y, R = x * s, (self.h - y) * s, max(0.55, r * s)
        x0, x1 = max(0, int(X - R - 1)), min(W, int(X + R + 2)); y0, y1 = max(0, int(Y - R - 1)), min(H, int(Y + R + 2))
        if x0 >= x1 or y0 >= y1: return
        yy, xx = np.mgrid[y0:y1, x0:x1]
        m = (xx + 0.5 - X) ** 2 + (yy + 0.5 - Y) ** 2 <= R * R
        self.rgb[y0:y1, x0:x1][m] = col; self.cov[y0:y1, x0:x1][m] = 1.0

    def blade(self, x0, y0, x1, y1, bend, wid, colfn, steps=None):
        """a tapering bent blade root (x0, y0) -> tip (x1, y1); colfn(t, side) -> rgb (side -1 shaded .. +1 lit)"""
        L = math.hypot(x1 - x0, y1 - y0)
        steps = steps or int(L * 2.2) + 4
        dx, dy = (x1 - x0) / max(L, 1e-6), (y1 - y0) / max(L, 1e-6)
        px_, py_ = -dy, dx
        for i in range(steps + 1):
            t = i / steps
            b = bend * math.sin(t * math.pi * 0.9) * t
            cx, cy = x0 + (x1 - x0) * t + px_ * b, y0 + (y1 - y0) * t + py_ * b
            r = max(0.35, wid * (1 - t) ** 0.75)
            for side in (-1, 1):   # two half-discs: the lit and the shaded side of the blade's fold
                o = side * r * 0.45
                self.disc(cx + px_ * o, cy + py_ * o, r * 0.62, colfn(t, side))

    def ellipse(self, cx, cy, rx, ry, ang, col, rib=None):
        """a leaf: a filled ellipse turned by ang, lit toward its upper side, an optional darker midrib"""
        s = self.ss; H, W = self.cov.shape
        X, Y = cx * s, (self.h - cy) * s; R = max(rx, ry) * s + 2
        x0, x1 = max(0, int(X - R)), min(W, int(X + R)); y0, y1 = max(0, int(Y - R)), min(H, int(Y + R))
        if x0 >= x1 or y0 >= y1: return
        yy, xx = np.mgrid[y0:y1, x0:x1]
        u = (xx + 0.5 - X) / s; v = -(yy + 0.5 - Y) / s
        ca, sa = math.cos(ang), math.sin(ang)
        a = u * ca + v * sa; b = -u * sa + v * ca
        d = (a / rx) ** 2 + (b / max(ry, 0.3)) ** 2
        m = d <= 1.0
        shade = (0.82 + 0.28 * (b / max(ry, 0.3)))[:, :, None] * (1.0 - 0.18 * d)[:, :, None]
        c = np.array(col)[None, None, :] * shade
        if rib is not None:
            rm = (np.abs(b) < 0.28) & (a > -rx * 0.9)
            c[rm] = np.array(rib)
        self.rgb[y0:y1, x0:x1][m] = c[m]; self.cov[y0:y1, x0:x1][m] = 1.0

    def image(self, name):
        s = self.ss; H, W = self.cov.shape
        cov = self.cov.reshape(self.h, s, self.w, s).mean(axis=(1, 3))
        pre = (self.rgb * self.cov[:, :, None]).reshape(self.h, s, self.w, s, 3).sum(axis=(1, 3))
        cnt = self.cov.reshape(self.h, s, self.w, s).sum(axis=(1, 3))
        rgb = pre / np.maximum(cnt, 1e-6)[:, :, None]
        mean = (pre.sum(axis=(0, 1)) / max(cnt.sum(), 1e-6))
        rgb[cnt < 1e-6] = mean                      # transparent texels take the card's mean colour (no dark mip fringe)
        img = bpy.data.images.new(name, self.w, self.h, alpha=True)
        a = np.ones((self.h, self.w, 4)); a[:, :, :3] = np.clip(rgb, 0, 1); a[:, :, 3] = np.clip(cov * 1.15, 0, 1)
        img.pixels = a[::-1].ravel().tolist()
        img.file_format = "PNG"; img.alpha_mode = "STRAIGHT"; img.pack()
        return img

def card_mat(name, image):
    """texture x COLOR_0, alpha cut (Round -> the glTF exporter writes alphaMode MASK)"""
    m = material(name, image)
    nt = m.node_tree
    tex = [n for n in nt.nodes if n.type == "TEX_IMAGE"][0]
    rn = nt.nodes.new("ShaderNodeMath"); rn.operation = "ROUND"
    nt.links.new(tex.outputs["Alpha"], rn.inputs[0])
    nt.links.new(rn.outputs[0], nt.nodes["Principled BSDF"].inputs["Alpha"])
    m.blend_method = "CLIP"; m.alpha_threshold = 0.5
    return m

def lerp3(a, b, t): return tuple(a[k] + (b[k] - a[k]) * t for k in range(3))

# ---- painted maps --------------------------------------------------------------------------------------------------------------
def paint_bunch(name, seed, n=14, base=(0.82, 0.72, 0.48), root=(0.64, 0.56, 0.38), tip=(0.93, 0.87, 0.66), green=0.0, heads=3):
    """a bundle of blades rising from the card's bottom middle (dry bunchgrass); a few seed stalks with heads"""
    rs = random.Random(seed); C = Card(128, 128)
    for k in range(n):
        x0 = 64 + rs.uniform(-14, 14); tx = 64 + rs.uniform(-58, 58); ty = rs.uniform(70, 126)
        hue = rs.uniform(-0.07, 0.07); g = green * rs.uniform(0.3, 1.0)
        b0 = (base[0] * (1 + hue) - 0.10 * g, base[1] * (1 + hue * 0.6) + 0.04 * g, base[2] * (1 - hue) - 0.06 * g)
        def cf(t, side, b0=b0):
            c = lerp3(root, b0, min(1.0, t * 2.2)) if t < 0.45 else lerp3(b0, tip, (t - 0.45) / 0.55)
            k = 1.06 if side > 0 else 0.80
            return tuple(c[i] * k for i in range(3))
        C.blade(x0, 0, tx, ty, rs.uniform(-12, 12), rs.uniform(2.4, 3.8), cf)
    for k in range(heads):   # seed stalks: thin straight stems, an oat-like head of little ovals
        x0 = 64 + rs.uniform(-8, 8); tx = x0 + rs.uniform(-24, 24); ty = rs.uniform(112, 127)
        C.blade(x0, 0, tx, ty - 18, rs.uniform(-3, 3), 1.1, lambda t, s: (0.74 * (1.05 if s > 0 else 0.85), 0.66 * (1.05 if s > 0 else 0.85), 0.44 * (1.05 if s > 0 else 0.85)))
        for j in range(6):
            t = j / 6.0
            hx_ = tx + (tx - x0) * 0.04 * j + rs.uniform(-2, 2); hy = ty - 18 + 3 * j
            C.ellipse(hx_ + (2.2 if j % 2 else -2.2), hy, 2.3, 1.1, (0.9 if j % 2 else -0.9) + math.pi / 2 * 0.0, (0.88, 0.80, 0.58))
    return C.image(name)

def paint_reedcard(name, seed):
    """long reed blades: green with yellowing tips, a darker midline"""
    rs = random.Random(seed); C = Card(64, 256)
    for k in range(9):
        x0 = 32 + rs.uniform(-8, 8); tx = 32 + rs.uniform(-28, 28); ty = rs.uniform(170, 254)
        g0 = (0.36 + rs.uniform(-0.04, 0.04), 0.50 + rs.uniform(-0.05, 0.05), 0.26)
        def cf(t, side, g0=g0):
            c = lerp3((0.22, 0.30, 0.16), g0, min(1, t * 3)) if t < 0.7 else lerp3(g0, (0.72, 0.68, 0.42), (t - 0.7) / 0.3)
            return tuple(c[i] * (1.08 if side > 0 else 0.78) for i in range(3))
        C.blade(x0, 0, tx, ty, rs.uniform(-10, 10), rs.uniform(2.6, 3.6), cf)
    return C.image(name)

def paint_spray(name, seed, leaf=(0.62, 0.68, 0.48), dark=(0.40, 0.45, 0.31), twig=(0.40, 0.32, 0.24), n=58, rx=(6.0, 9.5), ry=(2.6, 4.0)):
    """a leaf spray: a forked twig from the bottom middle with small sage leaves along it"""
    rs = random.Random(seed); C = Card(128, 128)
    tw = lambda t, s: tuple(twig[i] * (1.05 if s > 0 else 0.8) for i in range(3))
    branches = []
    for k in range(5):
        tx = 64 + rs.uniform(-50, 50); ty = rs.uniform(70, 122)
        C.blade(64 + rs.uniform(-4, 4), 22, tx, ty, rs.uniform(-8, 8), 1.5 if k < 2 else 1.1, tw)   # (no bare stem at the card's foot)
        branches.append((tx, ty))
    for j in range(n):
        bx, by = branches[j % len(branches)]
        t = rs.uniform(0.2, 1.0)
        cx = 64 + (bx - 64) * t + rs.uniform(-9, 9); cy = 22 + (by - 22) * t + rs.uniform(-8, 9)
        tone = rs.uniform(0.82, 1.12)
        col = tuple(lerp3(dark, leaf, min(1, t * 1.3))[i] * tone for i in range(3))
        C.ellipse(cx, cy, rs.uniform(*rx), rs.uniform(*ry), rs.uniform(0, math.pi), col, rib=tuple(c * 0.78 for c in col))
    return C.image(name)

def tex_padskin(name, seed):
    """paddle-cactus skin: mottled green, paler toward v=1 (the rim), areoles (tan tuft, dark pit, white spines) on a staggered grid"""
    n = TEXN; rs = np.random.RandomState(seed)
    m = fbm(n, seed, 3, 4); s = fbm(n, seed + 5, 10, 2)
    v = (np.arange(n)[::-1] / n)[:, None]
    k = 0.78 + 0.22 * m + 0.06 * (s - 0.5)
    rgb = _col((0.34, 0.52, 0.28)) * k[:, :, None]
    rgb = rgb * (1 - 0.25 * v[:, :, None] ** 3) + _col((0.62, 0.66, 0.38)) * (0.25 * v[:, :, None] ** 3)
    yy, xx = np.mgrid[0:n, 0:n]
    for row in range(8):
        for col in range(8):
            cx = (col + 0.5 * (row % 2)) * n / 8 + rs.uniform(-2, 2); cy = row * n / 8 + n / 16 + rs.uniform(-2, 2)
            dx = (xx - cx + n / 2) % n - n / 2; dy = (yy - cy + n / 2) % n - n / 2
            d = np.sqrt(dx * dx + dy * dy)
            rgb[d < 2.1] = rgb[d < 2.1] * 0.6 + np.array([0.66, 0.60, 0.42]) * 0.4       # the tan tuft (glochids)
            rgb[d < 0.9] = np.array([0.34, 0.30, 0.20])                                       # the pit
            for a in rs.uniform(0, math.tau, 2):                                              # spines
                for r in np.arange(1.5, 4.5, 0.5):
                    px_, py_ = int(cx + math.cos(a) * r) % n, int(cy + math.sin(a) * r) % n
                    rgb[py_, px_] = rgb[py_, px_] * 0.4 + np.array([0.86, 0.84, 0.72]) * 0.6
    return _img(name, rgb)

def tex_fruit(name, seed, base=(0.62, 0.16, 0.30)):
    n = 16; m = fbm(n, seed, 2, 2)
    rgb = _col(base) * (0.8 + 0.3 * m)[:, :, None]
    return _img(name, rgb)

# ---- geometry helpers ----------------------------------------------------------------------------------------------------------
def strip(B, mi, pts, widths, side, uv=(0.0, 1.0), color=(1, 1, 1, 1), v1=1.0):
    """a ribbon through pts (root first) of the given widths across the horizontal direction side; UV v 0 at the root -> v1"""
    bm = B.bm; sv = Vector(side).normalized(); rows = []
    N = len(pts)
    for i, p in enumerate(pts):
        p = Vector(p); w = widths[i] / 2
        rows.append((bm.verts.new(p - sv * w), bm.verts.new(p + sv * w)))
    faces = []
    for i in range(N - 1):
        a, b = rows[i], rows[i + 1]
        f = bm.faces.new((a[0], a[1], b[1], b[0]))
        B.tag([f], color, mi, None)
        va, vb = v1 * i / (N - 1), v1 * (i + 1) / (N - 1)
        for l, (uu, vv) in zip(f.loops, ((uv[0], va), (uv[1], va), (uv[1], vb), (uv[0], vb))):
            l[B.uv].uv = (uu, vv)
        faces.append(f)
    return faces

def arch(root, d, h, reach, droop, n=4):
    """points of a blade that rises h and leans out reach along the horizontal unit d, its tip drooping by droop"""
    out = []
    for i in range(n + 1):
        t = i / n
        r = reach * t ** 1.5
        z = h * (math.sin(t * math.pi / 2) ** 0.9) - droop * t ** 3
        out.append((root[0] + d[0] * r, root[1] + d[1] * r, root[2] + z))
    return out

def quad_card(B, mi, c, nrm, up, w, h, uv=(0, 0, 1, 1), color=(1, 1, 1, 1)):
    """a card centred at c, its plane facing nrm, its up as up (both unit), w x h"""
    c, nrm, up = Vector(c), Vector(nrm).normalized(), Vector(up)
    rt = up.cross(nrm).normalized(); up = nrm.cross(rt).normalized()
    u0, v0, u1, v1 = uv
    pts = [c - rt * w / 2 - up * h / 2, c + rt * w / 2 - up * h / 2, c + rt * w / 2 + up * h / 2, c - rt * w / 2 + up * h / 2]
    vs = [B.bm.verts.new(p) for p in pts]
    f = B.bm.faces.new(vs)
    B.tag([f], color, mi, None)
    for l, uvp in zip(f.loops, ((u0, v0), (u1, v0), (u1, v1), (u0, v1))): l[B.uv].uv = uvp
    return f

def mass_normals(obj, card_mis, centre, up=1.0, out=0.55):
    """the cards' normals up / outward from the plant's centre (lit as one mass); other faces keep theirs"""
    me = obj.data
    cn = [cv.vector.copy() for cv in me.corner_normals]
    c = Vector(centre)
    nl = []
    for p in me.polygons:
        for li in p.loop_indices:
            if p.material_index in card_mis:
                v = me.vertices[me.loops[li].vertex_index].co
                d = Vector((v.x - c.x, v.y - c.y, 0.0))
                d = d.normalized() if d.length > 1e-4 else Vector((0, 0, 0))
                nl.append((d * out + Vector((0, 0, up))).normalized())
            else:
                nl.append(cn[li])
    me.normals_split_custom_set(nl)

def export_f2(name):
    """BUILD-9's export but the alpha cards as PNG (the opaque maps stay JPEG); COLOR_0 packed as u16"""
    path = os.path.join(OUT, name + ".glb")
    for img in bpy.data.images: img.file_format = "PNG" if img.name.endswith("_card") else "JPEG"
    kw = dict(filepath=path, export_format="GLB", export_yup=True, export_apply=True, export_animations=False,
              export_skins=False, export_extras=False, export_cameras=False, export_lights=False, export_materials="EXPORT",
              export_texcoords=True, export_image_format="AUTO", export_vertex_color="ACTIVE")
    try:
        bpy.ops.export_scene.gltf(export_image_quality=86, **kw)
    except TypeError:
        bpy.ops.export_scene.gltf(**kw)
    _pack_colors(path)
    tris = sum(len(p.vertices) - 2 for o in bpy.context.scene.objects if o.type == "MESH" for p in o.data.polygons)
    print("EXPORTED", name, os.path.getsize(path), "bytes", tris, "tris")
    return path, tris

def twist_bar(B, pts, r0, r1, mi, color, seg=6, rnd=None):
    """a tapering bent limb through pts (rings, no caps; BUILD-17's helper)"""
    bm = B.bm; rings = []; N = len(pts)
    for i, p in enumerate(pts):
        p = Vector(p)
        d = (Vector(pts[min(N - 1, i + 1)]) - Vector(pts[max(0, i - 1)])).normalized()
        t = d.orthogonal().normalized(); bt = d.cross(t)
        r = r0 + (r1 - r0) * i / max(1, N - 1)
        ring = []
        for k in range(seg):
            a = k / seg * math.tau
            j = 1 + (rnd.uniform(-0.12, 0.12) if rnd else 0)
            ring.append(bm.verts.new(p + (t * math.cos(a) + bt * math.sin(a)) * r * j))
        rings.append(ring)
    faces = []
    for i in range(N - 1):
        a, b = rings[i], rings[i + 1]
        for k in range(seg): faces.append(bm.faces.new((a[k], a[(k + 1) % seg], b[(k + 1) % seg], b[k])))
    B.tag(faces, color, mi, "side")
    for f in faces: f.smooth = True
    return faces, rings

def height_tint(B, faces, z0, z1, lo=0.62, hi=1.05, warm=0.0):
    """darker toward the root, a touch lighter / warmer at the tips (through the vertex colours)"""
    if not hasattr(B, "vtint"): B.vtint = {}
    for v in {v for f in faces for v in f.verts}:
        t = max(0.0, min(1.0, (v.co.z - z0) / max(1e-3, z1 - z0)))
        k = lo + (hi - lo) * t ** 0.8
        B.vtint[v] = (k * (1 + warm * t), k, k * (1 - warm * t))

# ---- the models ----------------------------------------------------------------------------------------------------------------
@model
def lib_dry_grass():   # DRY BUNCHGRASS tussock: 22 arching blade strips round a tight crown + seed stalks (~ +-6.4 x 9.5 u)
    rnd = random.Random(SEEDF2 + 1); B = Builder()
    mi = B.mat(card_mat("f2_drygrass_mat", paint_bunch("f2_drygrass_card", SEEDF2 + 11)))
    faces = []
    for k in range(22):
        outer = k >= 8
        a = k / 22 * math.tau * 3.0 + rnd.uniform(-0.3, 0.3)
        d = (math.cos(a), math.sin(a))
        rr = rnd.uniform(0.2, 1.4)
        root = (d[0] * rr, d[1] * rr, -0.6)
        h = rnd.uniform(6.0, 8.4) if outer else rnd.uniform(8.4, 10.2)
        reach = rnd.uniform(4.2, 5.8) if outer else rnd.uniform(0.8, 2.6)
        droop = rnd.uniform(1.0, 2.6) if outer else rnd.uniform(0.0, 0.6)
        pts = arch(root, d, h, reach, droop)
        w0 = rnd.uniform(3.4, 4.6)
        side = (-d[1] + rnd.uniform(-0.3, 0.3), d[0], 0.0)
        u0 = rnd.choice((0.0, 0.5)); flip = rnd.random() < 0.5
        uv = (u0 + 0.5, u0) if flip else (u0, u0 + 0.5)
        faces += strip(B, mi, pts, [w0 * 0.75, w0, w0 * 0.95, w0 * 0.8, w0 * 0.6], side, uv=uv)
    height_tint(B, faces, -0.6, 9.5, lo=0.86, hi=1.08, warm=0.04)
    obj = B.finish("lib_dry_grass", ao=0.2, top=0.2, reach=4.0, rays=0.12)
    mass_normals(obj, {0}, (0, 0, 0), out=0.45)

@model
def lib_reeds():   # OASIS REEDS: two clumps of tall bending reed strips + cattail heads on stalks (~ +-6 x 16 u)
    rnd = random.Random(SEEDF2 + 2); B = Builder()
    mi = B.mat(card_mat("f2_reed_mat", paint_reedcard("f2_reed_card", SEEDF2 + 12)))
    mc = B.mat(material("f2_cattail", tex_fruit("f2_cattail_tex", SEEDF2 + 13, base=(0.42, 0.28, 0.18))))
    mst = B.mat(material("f2_stalk"))
    faces = []
    for (cx, cy, s, n) in ((-0.8, 0.4, 1.0, 11), (2.6, -1.6, 0.8, 7)):
        for k in range(n):
            a = rnd.uniform(0, math.tau); d = (math.cos(a), math.sin(a)); rr = rnd.uniform(0, 1.2)
            root = (cx + d[0] * rr, cy + d[1] * rr, -0.5)
            h = rnd.uniform(10.5, 16.0) * s; reach = rnd.uniform(1.0, 4.5) * s
            pts = arch(root, d, h, reach, rnd.uniform(0.0, 1.6) * s, n=5)
            w0 = rnd.uniform(2.6, 3.4)
            faces += strip(B, mi, pts, [w0 * 0.8, w0, w0, w0 * 0.9, w0 * 0.75, w0 * 0.55], (-d[1], d[0], 0.0),
                           uv=(0.0, 1.0) if k % 2 else (1.0, 0.0))
    height_tint(B, faces, -0.5, 16.0, lo=0.62, hi=1.04)
    for (x, y, h) in ((-0.4, 0.8, 13.6), (0.9, -0.2, 12.2), (2.9, -1.2, 10.4), (-1.6, -0.6, 11.0)):   # cattails
        twist_bar(B, [(x, y, -0.3), (x + 0.15, y, h * 0.5), (x + 0.3, y + 0.1, h)], 0.22, 0.16, mst, (0.48, 0.56, 0.32, 1), seg=4)
        f, ring = twist_bar(B, [(x + 0.3, y + 0.1, h - 2.4), (x + 0.32, y + 0.1, h - 1.2), (x + 0.33, y + 0.1, h - 0.1)], 0.40, 0.36, mc, (1, 1, 1, 1), seg=6)
        twist_bar(B, [(x + 0.33, y + 0.1, h - 0.1), (x + 0.34, y + 0.1, h + 1.3)], 0.12, 0.06, mst, (0.6, 0.55, 0.35, 1), seg=3)
    obj = B.finish("lib_reeds", ao=0.4, top=0.2, reach=5.0, rays=0.3)
    mass_normals(obj, {0}, (0.6, -0.4, 0), out=0.4)

@model
def lib_desert_shrub():   # DESERT SCRUB: forked bark limbs under ~40 sage leaf sprays over a lumpy dome, a dark core (~ +-5.5 x 7 u)
    rnd = random.Random(SEEDF2 + 3); B = Builder()
    ml = B.mat(card_mat("f2_scrub_mat", paint_spray("f2_scrub_card", SEEDF2 + 14)))
    mb = B.mat(mat_of("bark"))
    tips = []
    for k in range(6):   # the woody crown: limbs fork once, lean out
        a = k / 6 * math.tau + rnd.uniform(-0.3, 0.3); d = Vector((math.cos(a), math.sin(a), 0))
        p0 = Vector((d.x * 0.3, d.y * 0.3, -0.4)); p1 = p0 + d * rnd.uniform(0.8, 1.3) + Vector((0, 0, rnd.uniform(1.4, 2.0)))
        twist_bar(B, [tuple(p0), tuple((p0 + p1) / 2 + Vector((0, 0, 0.2))), tuple(p1)], 0.55, 0.32, mb, (0.8, 0.8, 0.8, 1), seg=5, rnd=rnd)
        for j in range(2):
            b = a + (j - 0.5) * rnd.uniform(0.5, 0.9); e = Vector((math.cos(b), math.sin(b), 0))
            p2 = p1 + e * rnd.uniform(1.0, 1.8) + Vector((0, 0, rnd.uniform(0.8, 1.6)))
            twist_bar(B, [tuple(p1), tuple(p2)], 0.3, 0.14, mb, (0.85, 0.85, 0.85, 1), seg=4, rnd=rnd)
            tips.append(p2)
    faces = []
    for k in range(58):   # leaf sprays over a lumpy dome (rx 4.6, h 5.6), facing out, random roll
        u = rnd.random(); th = rnd.uniform(0, math.tau)
        el = math.acos(1 - u * 0.95)            # 0 = top .. ~pi/2 = the rim
        lump = 1.0 + 0.18 * noise.noise(Vector((math.cos(th) * 1.7, math.sin(th) * 1.7, el * 1.3)))
        nrm = Vector((math.sin(el) * math.cos(th), math.sin(el) * math.sin(th), math.cos(el)))
        c = Vector((nrm.x * 3.8 * lump, nrm.y * 3.8 * lump, 1.4 + nrm.z * 3.8 * lump))
        sz = rnd.uniform(4.0, 5.4)
        c.z = max(c.z, sz * 0.32)                # (no spray sunk past a third under the ground)
        tilt = Vector((rnd.uniform(-0.5, 0.5), rnd.uniform(-0.5, 0.5), rnd.uniform(-0.2, 0.4)))
        up = (Vector((0, 0, 1)) + nrm * 0.8 + Vector((rnd.uniform(-0.6, 0.6), rnd.uniform(-0.6, 0.6), 0))).normalized()
        faces.append(quad_card(B, ml, c, (nrm + tilt).normalized(), up, sz, sz))
    for k in range(4):   # the dark core: crossed sprays through the middle
        a = k / 4 * math.pi + rnd.uniform(0, 0.4)
        faces.append(quad_card(B, ml, (0, 0, 3.0), (math.cos(a), math.sin(a), 0.15), (0, 0, 1), 7.2, 5.8, color=(0.62, 0.62, 0.6, 1)))
    height_tint(B, faces, 0.0, 6.8, lo=0.74, hi=1.08)
    obj = B.finish("lib_desert_shrub", ao=0.35, top=0.22, reach=4.0, rays=0.26)
    mass_normals(obj, {0}, (0, 0, 0), out=0.75)

def pad(B, mi, base, yaw, tilt, rx, rz, th, color=(1, 1, 1, 1)):
    """one thick obovate pad standing on base (its bottom point), turned yaw about Z, leaned tilt in its own plane;
    returns the pad's top-rim points (to hang the next pads / fruit on)"""
    lx = B.bm.verts.layers.float.get("lx") or B.bm.verts.layers.float.new("lx")   # (layers first: a new layer drops vert refs)
    lz = B.bm.verts.layers.float.get("lz") or B.bm.verts.layers.float.new("lz")
    ret = bmesh.ops.create_uvsphere(B.bm, u_segments=9, v_segments=5, radius=1.0)
    vs = ret["verts"]
    R = Matrix.Rotation(yaw, 3, "Z") @ Matrix.Rotation(tilt, 3, "Y")
    for v in vs:
        x, y, z = v.co.x, v.co.y, v.co.z           # x across the pad, y = thickness, z up the pad
        w = 1.0 + 0.16 * z                          # obovate: wider toward the top
        lp = Vector((x * rx * w, y * th * (0.55 + 0.45 * (1 - abs(z)) ** 0.5), (z + 1) * rz))
        v.co = Vector(base) + R @ lp
        v.tag = True
        v[lx] = 0.5 + x * 0.5
        v[lz] = (z + 1) * 0.5
    faces = list({f for v in vs for f in v.link_faces})
    for f in faces:
        f.smooth = True
        B.tag([f], color, mi, None)
        for l in f.loops:
            l[B.uv].uv = (l.vert[lx] * rx / 6.0, l.vert[lz] * rz / 6.0 * 1.0)
    rim = []
    for zz, xx in ((0.95, 0.0), (0.7, 0.75), (0.7, -0.75), (0.85, 0.45), (0.85, -0.45)):
        w = 1.0 + 0.16 * (zz * 2 - 1)
        rim.append(Vector(base) + R @ Vector((xx * rx * w, 0, zz * 2 * rz)))
    return rim, R

@model
def lib_prickly_pear():   # PADDLE CACTUS: thick obovate pads chained / branching from rims, areoles, red fruit (~ x -3.5..5.7, 13.2 u)
    rnd = random.Random(SEEDF2 + 4); B = Builder()
    B.bm.verts.layers.float.new("lx"); B.bm.verts.layers.float.new("lz")   # before any geometry (pad's UV frame)
    mp = B.mat(material("f2_pad_mat", tex_padskin("f2_padskin", SEEDF2 + 15)))
    mf = B.mat(material("f2_fruit_mat", tex_fruit("f2_fruit", SEEDF2 + 16)))
    ms = B.mat(material("f2_sand_vc"))
    mound(B, 4.6, 3.2, 0.6, ms, (0.72, 0.62, 0.46, 1), 2.0, rough=0.12, nr=2, ns=10)
    # trunk pads (old, woody-grey at the foot) -> 2 more levels
    plan = [((0.0, 0.0, -0.3), 0.15, -0.10, 2.1, 3.1, 0.0), ((1.8, 0.4, -0.3), 1.25, 0.35, 1.8, 2.6, 1.0)]
    tops = []
    lv1 = []
    for (b, yaw, tilt, rx, rz, w) in plan:
        rim, R = pad(B, mp, b, yaw, tilt, rx, rz, 0.85, color=(0.92, 0.9, 0.84, 1) if w == 0 else (1, 1, 1, 1))
        lv1.append((rim, yaw))
    lv2 = []
    for (rim, yaw) in lv1:
        for j, idx in enumerate((1, 2) if len(lv2) == 0 else (0, 1)):
            p = rim[idx]
            tl = (-0.45 if idx == 2 else 0.45) + rnd.uniform(-0.15, 0.15)
            r2, R2 = pad(B, mp, p - Vector((0, 0, 0.5)), yaw + rnd.uniform(-1.2, 1.2), tl, rnd.uniform(1.6, 1.9), rnd.uniform(2.4, 2.8), 0.7)
            lv2.append((r2, yaw))
    for (rim, yaw) in lv2[:3]:
        p = rim[0]
        r3, R3 = pad(B, mp, p - Vector((0, 0, 0.4)), yaw + rnd.uniform(-1.3, 1.3), rnd.uniform(-0.3, 0.3), rnd.uniform(1.2, 1.45), rnd.uniform(1.8, 2.2), 0.55,
                     color=(1.06, 1.08, 0.98, 1))
        tops.append(r3)
    for rim in tops + [r for r, _ in lv2[3:]]:   # fruit on the top rims
        for idx in (3, 4):
            if rnd.random() < 0.7:
                p = rim[idx]
                ret = bmesh.ops.create_uvsphere(B.bm, u_segments=5, v_segments=4, radius=1.0)
                fs = list({f for v in ret["verts"] for f in v.link_faces})
                for v in ret["verts"]: v.co = p + Vector((v.co.x * 0.42, v.co.y * 0.42, 0.25 + v.co.z * 0.58))
                for f in fs: f.smooth = True
                B.tag(fs, (1, 1, 1, 1), mf, "side")
    obj = B.finish("lib_prickly_pear", ao=0.45, top=0.25, reach=6.0, rays=0.5)

# ---- run -----------------------------------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_f2.py", "seed": SEEDF2,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    TEX.clear()
    fn()
    p, tris = export_f2(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_f2_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
