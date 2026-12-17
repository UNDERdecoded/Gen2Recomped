# COLOSSEUM+ asset library (assets round 1): ORIGINAL models in Colosseum's style, built headless from code.
# Run (TEMP / config on a scratch drive, see ../run_blender.ps1):
#   blender.exe -b --factory-startup --python make_library_models.py -- <outdir> [name,name,...]
# No disc data: every shape and every texture below is generated here (seeded), in the style guide of
# COLOSSEUM_PLUS.md 17.5: GameCube-era budgets (80-900 triangles), chunky bevelled shapes, Orre's
# rust / sandstone / desert palette, light and ambient occlusion BAKED into vertex colours (the disc's
# rooms are vertex-lit the same way), at most one small painted texture (64 x 64) per model.
# Units: 1 Blender unit = 1 field unit (Wes ~17.5 u). Blender Z-up, exported Y-up.
import bpy, bmesh, math, random, sys, os, json
from mathutils import Vector, noise

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = argv[0] if argv else os.path.join(os.path.dirname(__file__), "out")
ONLY = set(argv[1].split(",")) if len(argv) > 1 and argv[1] else None
os.makedirs(OUT, exist_ok=True)
SEED = 117

# ---- the palette (sRGB 0..1), from the style guide ------------------------------------------------
def hx(h, a=1.0):
    h = h.lstrip("#")
    return (int(h[0:2], 16) / 255, int(h[2:4], 16) / 255, int(h[4:6], 16) / 255, a)
PAL = {
    "sand": hx("#D9B98A"), "sand_dk": hx("#B98F66"), "rock": hx("#B2603E"), "rock_lt": hx("#C9805A"), "rock_dk": hx("#8E4A33"),
    "crack": hx("#E8C9A0"), "crack_sh": hx("#6E3826"), "granite": hx("#8E7F72"), "lichen": hx("#9C9A5A"),
    "scrub": hx("#8E8C52"), "scrub_lt": hx("#B8AC6E"), "green": hx("#5E8F4B"), "green_dk": hx("#3F6A35"), "reed": hx("#A99A5C"),
    "sea": hx("#2F6B4E"), "sea_lt": hx("#5E9A62"), "coral": hx("#C77A5E"), "coral_lt": hx("#E0A584"),
    "wood": hx("#8A6A4C"), "wood_dk": hx("#5E4632"), "metal": hx("#5A6470"), "rust": hx("#8C4A2C"), "rust_lt": hx("#B0683E"),
    "stone": hx("#CDBB9B"), "stone_dk": hx("#A8957A"), "canvas": hx("#C8B48A"), "canvas_dk": hx("#9E8862"),
    "fire": hx("#F0A040"), "fire_hot": hx("#FFE08A"), "ash": hx("#4A403A"), "accent": hx("#4FA3C8"), "gold": hx("#C9A24A"),
    "stripe": hx("#D8B040"), "black": hx("#2A2624"),
}

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)

# ---- textures: small, painted procedurally --------------------------------------------------------
def tex_strata(name, bands, w=64, h=64, seed=1, crack=None):
    rnd = random.Random(seed)
    img = bpy.data.images.new(name, w, h, alpha=False)
    px = [0.0] * (w * h * 4)
    for y in range(h):
        b = bands[(y * len(bands) // h + (1 if (y // 5) % 3 == 0 else 0)) % len(bands)]
        for x in range(w):
            n = 0.88 + 0.12 * noise.noise(Vector((x * 0.21, y * 0.53, seed)))
            n += 0.05 * (rnd.random() - 0.5)
            i = (y * w + x) * 4
            px[i], px[i + 1], px[i + 2], px[i + 3] = b[0] * n, b[1] * n, b[2] * n, 1.0
    if crack:
        # a Y crack: pale lines with a dark lip, painted into the texture
        lit, sh = crack
        def line(x0, y0, x1, y1, wdt):
            steps = int(max(abs(x1 - x0), abs(y1 - y0)) * 2) + 1
            for s in range(steps + 1):
                t = s / steps
                cx, cy = x0 + (x1 - x0) * t + rnd.uniform(-0.8, 0.8), y0 + (y1 - y0) * t
                for dx in range(-wdt - 1, wdt + 2):
                    xx, yy = int(cx + dx) % w, int(cy) % h
                    i = (yy * w + xx) * 4
                    c = lit if abs(dx) <= wdt else sh
                    px[i], px[i + 1], px[i + 2] = c[0], c[1], c[2]
        S = w / 64.0  # (assets round 4: the crack keeps its place on bigger maps; 64 px draws exactly as before)
        W1 = int(round(1 * S))
        line(32 * S, 6 * S, 31 * S, 34 * S, W1); line(31 * S, 34 * S, 14 * S, 58 * S, W1); line(31 * S, 34 * S, 50 * S, 60 * S, W1); line(31 * S, 20 * S, 44 * S, 12 * S, W1 - 1 if W1 > 1 else 0)
    img.pixels = px
    img.pack()
    return img

def tex_speckle(name, base, dark, light, seed=4, w=64, h=64, lichen=None):
    rnd = random.Random(seed)
    img = bpy.data.images.new(name, w, h, alpha=False)
    px = [0.0] * (w * h * 4)
    for y in range(h):
        for x in range(w):
            n = noise.noise(Vector((x * 0.15, y * 0.15, seed))) * 0.5 + noise.noise(Vector((x * 0.45, y * 0.45, seed + 3))) * 0.25
            c = list(base[:3])
            r = rnd.random()
            if r < 0.08: c = list(dark[:3])
            elif r < 0.14: c = list(light[:3])
            if lichen and noise.noise(Vector((x * 0.09, y * 0.09, seed + 7))) > 0.35: c = list(lichen[:3])
            k = 0.9 + n * 0.2
            i = (y * w + x) * 4
            px[i], px[i + 1], px[i + 2], px[i + 3] = c[0] * k, c[1] * k, c[2] * k, 1.0
    img.pixels = px
    img.pack()
    return img

def tex_canvas(name, base, dark, seed=2, w=64, h=64):
    rnd = random.Random(seed)
    img = bpy.data.images.new(name, w, h, alpha=False)
    px = [0.0] * (w * h * 4)
    for y in range(h):
        for x in range(w):
            weave = 0.94 + 0.06 * ((x + y) % 2)
            seam = 0.86 if x % 16 == 0 else 1.0
            stain = 0.9 + 0.1 * noise.noise(Vector((x * 0.08, y * 0.08, seed)))
            c = base if (y // 8) % 2 == 0 else (base[0] * 0.97, base[1] * 0.97, base[2] * 0.96)
            n = weave * seam * stain * (0.98 + 0.04 * rnd.random())
            i = (y * w + x) * 4
            px[i], px[i + 1], px[i + 2], px[i + 3] = c[0] * n, c[1] * n, c[2] * n, 1.0
    img.pixels = px
    img.pack()
    return img

def tex_rust(name, base, light, seed=3, w=64, h=64, stripe=None):
    rnd = random.Random(seed)
    img = bpy.data.images.new(name, w, h, alpha=False)
    px = [0.0] * (w * h * 4)
    for y in range(h):
        for x in range(w):
            n = noise.noise(Vector((x * 0.12, y * 0.12, seed)))
            t = max(0.0, min(1.0, 0.5 + n * 0.9))
            c = [base[k] * (1 - t) + light[k] * t for k in range(3)]
            if stripe and ((x + y) // 8) % 2 == 0 and 20 <= y <= 44:
                c = [stripe[k] * (0.85 + 0.15 * t) for k in range(3)]
            if (x % 32 in (2, 29)) and (y % 32 in (2, 29)):  # rivets
                c = [v * 0.6 for v in c]
            j = 0.95 + 0.1 * rnd.random()
            i = (y * w + x) * 4
            px[i], px[i + 1], px[i + 2], px[i + 3] = c[0] * j, c[1] * j, c[2] * j, 1.0
    img.pixels = px
    img.pack()
    return img

# ---- materials: base colour (x texture) x COLOR_0 (the baked light) -------------------------------
def material(name, image=None, alpha=None):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 0.85
    attr = nt.nodes.new("ShaderNodeVertexColor")
    attr.layer_name = "Col"
    if image is not None:
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = image
        tex.interpolation = "Linear"
        mix = nt.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        mix.blend_type = "MULTIPLY"
        mix.inputs["Factor"].default_value = 1.0
        nt.links.new(tex.outputs["Color"], mix.inputs[6])
        nt.links.new(attr.outputs["Color"], mix.inputs[7])
        nt.links.new(mix.outputs[2], bsdf.inputs["Base Color"])
    else:
        nt.links.new(attr.outputs["Color"], bsdf.inputs["Base Color"])
    if alpha is not None:
        bsdf.inputs["Alpha"].default_value = alpha
        m.blend_method = "BLEND"
    return m

# ---- geometry helpers (bmesh, Z up) ----------------------------------------------------------------
class Builder:
    def __init__(self):
        self.bm = bmesh.new()
        self.col = self.bm.loops.layers.color.new("Col")
        self.uv = self.bm.loops.layers.uv.new("UVMap")
        self.facecol = {}
        self.mats = []

    def mat(self, m):
        if m not in self.mats: self.mats.append(m)
        return self.mats.index(m)

    def tag(self, faces, color, mi=0, uvmode=None, uvs=1.0):
        for f in faces:
            f.material_index = mi
            self.facecol[f] = color
            for l in f.loops:
                co = l.vert.co
                if uvmode == "side":
                    l[self.uv].uv = ((co.x + co.y) / (32.0 * uvs), co.z / (32.0 * uvs))
                elif uvmode == "top":
                    l[self.uv].uv = (co.x / (32.0 * uvs), co.y / (32.0 * uvs))
                elif uvmode == "cyl":
                    a = math.atan2(co.y, co.x)
                    l[self.uv].uv = (a / (2 * math.pi) * 2, co.z / (32.0 * uvs))

    def box(self, c, s, color, mi=0, bevel=0.0, rot=0.0, uvmode="side", uvs=1.0):
        ret = bmesh.ops.create_cube(self.bm, size=1.0)
        vs = ret["verts"]
        for v in vs:
            x, y, z = v.co.x * s[0], v.co.y * s[1], v.co.z * s[2]
            if rot:
                cr, sr = math.cos(rot), math.sin(rot)
                x, y = cr * x - sr * y, sr * x + cr * y
            v.co = Vector((c[0] + x, c[1] + y, c[2] + z))
        faces = list({f for v in vs for f in v.link_faces})
        if bevel > 0:
            edges = list({e for v in vs for e in v.link_edges})
            res = bmesh.ops.bevel(self.bm, geom=vs + edges, offset=bevel, segments=1, affect="EDGES", profile=0.5)
            faces = list(set(faces) | set(res.get("faces", [])))
            faces = [f for f in faces if f.is_valid]
            faces = list({f for f in faces} | {f for v in vs if v.is_valid for f in v.link_faces})
        self.tag(faces, color, mi, uvmode, uvs)
        return faces

    def cyl(self, c, r1, r2, h, seg, color, mi=0, cap=True, rot=(0, 0), uvmode="cyl", uvs=1.0, jitter=0.0, rnd=None):
        ret = bmesh.ops.create_cone(self.bm, cap_ends=cap, cap_tris=False, segments=seg, radius1=r1, radius2=r2, depth=h)
        vs = ret["verts"]
        rx, ry = rot
        for v in vs:
            p = Vector((v.co.x, v.co.y, v.co.z + h / 2))
            if jitter and rnd:
                p.x += rnd.uniform(-jitter, jitter); p.y += rnd.uniform(-jitter, jitter)
            if rx: p = Vector((p.x, p.y * math.cos(rx) - p.z * math.sin(rx), p.y * math.sin(rx) + p.z * math.cos(rx)))
            if ry: p = Vector((p.x * math.cos(ry) + p.z * math.sin(ry), p.y, -p.x * math.sin(ry) + p.z * math.cos(ry)))
            v.co = Vector((c[0] + p.x, c[1] + p.y, c[2] + p.z))
        faces = list({f for v in vs for f in v.link_faces})
        self.tag(faces, color, mi, uvmode, uvs)
        return faces

    def blob(self, c, r, sub, squash, color, mi=0, rnd=None, amp=0.18, uvmode="side", uvs=1.0, flat_bottom=True, smooth=True):
        ret = bmesh.ops.create_icosphere(self.bm, subdivisions=sub, radius=1.0)
        vs = ret["verts"]
        k = rnd.uniform(0, 100) if rnd else 0
        for v in vs:
            d = v.co.normalized()
            n = noise.noise(Vector((d.x * 1.7 + k, d.y * 1.7, d.z * 1.7)))
            s = 1.0 + amp * n
            p = Vector((d.x * r[0] * s, d.y * r[1] * s, d.z * r[2] * s * squash))
            if flat_bottom and p.z < -r[2] * 0.35: p.z = -r[2] * 0.35
            v.co = Vector((c[0] + p.x, c[1] + p.y, c[2] + p.z + r[2] * 0.35))
        faces = list({f for v in vs for f in v.link_faces})
        self.tag(faces, color, mi, uvmode, uvs)
        for f in faces: f.smooth = smooth
        return faces

    def quad(self, pts, color, mi=0, uvs=None):
        vs = [self.bm.verts.new(p) for p in pts]
        f = self.bm.faces.new(vs)
        self.tag([f], color, mi)
        if uvs:
            for l, uv in zip(f.loops, uvs): l[self.uv].uv = uv
        return f

    def finish(self, name, ao=0.45, top=0.25, sun=(0.35, -0.45, 0.82), bounce=0.0):
        """bake: face colour x (ambient occlusion by height + a soft top light + a sun term) into COLOR_0"""
        bm = self.bm
        bm.normal_update()
        zs = [v.co.z for v in bm.verts]
        z0, z1 = min(zs), max(zs)
        span = max(1e-3, z1 - z0)
        sv = Vector(sun).normalized()
        # crevice term: vertices whose neighbours lie above their normal plane are darker
        crev = {}
        for v in bm.verts:
            acc, n = 0.0, 0
            for e in v.link_edges:
                o = e.other_vert(v)
                d = o.co - v.co
                if d.length > 1e-6:
                    acc += max(0.0, d.normalized().dot(v.normal)); n += 1
            crev[v] = (acc / n) if n else 0.0
        for f in bm.faces:
            base = self.facecol.get(f, (1, 1, 1, 1))
            for l in f.loops:
                v = l.vert
                h = (v.co.z - z0) / span
                occ = 1.0 - ao * (1.0 - h) ** 1.6
                occ *= 1.0 - 0.35 * crev[v]
                nrm = f.normal if f.smooth is False else v.normal
                light = 0.62 + top * max(0.0, nrm.z) + 0.28 * max(0.0, nrm.dot(sv)) + bounce
                c = [max(0.0, min(1.0, base[k] * occ * light)) for k in range(3)]
                l[self.col] = (c[0], c[1], c[2], base[3])
        me = bpy.data.meshes.new(name)
        bm.to_mesh(me)
        bm.free()
        obj = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(obj)
        for m in self.mats: me.materials.append(m)
        if not self.mats: me.materials.append(material(name + "_vc"))
        return obj

def export(name):
    path = os.path.join(OUT, name + ".glb")
    textured = len(bpy.data.images) > 0  # no texture: no UVs written (smaller files)
    kw = dict(filepath=path, export_format="GLB", export_yup=True, export_apply=True, export_animations=False,
              export_skins=False, export_extras=False, export_cameras=False, export_lights=False, export_materials="EXPORT",
              export_texcoords=textured)
    try:
        bpy.ops.export_scene.gltf(export_vertex_color="ACTIVE", **kw)
    except TypeError:
        bpy.ops.export_scene.gltf(export_colors=True, **kw)
    tris = sum(len(p.vertices) - 2 for o in bpy.context.scene.objects if o.type == "MESH" for p in o.data.polygons)
    print("EXPORTED", name, os.path.getsize(path), "bytes", tris, "tris")
    return path, tris

MODELS = {}
def model(fn):
    MODELS[fn.__name__] = fn
    return fn

# ---- the models ----------------------------------------------------------------------------------------
@model
def lib_reeds():  # oasis reeds: a clump of tapering, once-bent blades and a few cat-tail heads
    rnd = random.Random(SEED + 1)
    B = Builder(); mi = B.mat(material("reeds"))
    for i in range(11):
        a = rnd.uniform(0, math.tau); r = rnd.uniform(0, 3.2)
        x, y = math.cos(a) * r, math.sin(a) * r
        h = rnd.uniform(10, 17); lean = rnd.uniform(-0.25, 0.25); w = rnd.uniform(0.35, 0.55)
        tx, ty = x + math.cos(a) * h * lean, y + math.sin(a) * h * lean
        col = PAL["green"] if i % 3 else PAL["reed"]
        sx, sy = -math.sin(a) * w, math.cos(a) * w
        mx, my, mz = (x + tx) / 2 + sx * 0.2, (y + ty) / 2 + sy * 0.2, h * 0.55
        v0, v1 = B.bm.verts.new((x - sx, y - sy, 0)), B.bm.verts.new((x + sx, y + sy, 0))
        v2, v3 = B.bm.verts.new((mx + sx * 0.7, my + sy * 0.7, mz)), B.bm.verts.new((mx - sx * 0.7, my - sy * 0.7, mz))
        v4 = B.bm.verts.new((tx, ty, h))
        B.tag([B.bm.faces.new([v0, v1, v2, v3]), B.bm.faces.new([v3, v2, v4])], col, mi)
        if i % 4 == 0:  # a cat-tail head
            B.cyl((tx, ty, h - 0.5), 0.55, 0.45, 2.6, 5, PAL["wood_dk"], mi)
    B.finish("lib_reeds", ao=0.55, top=0.2)

@model
def lib_desert_shrub():  # dry scrub: a low clump of faceted leaf masses on twiggy stems
    rnd = random.Random(SEED + 2)
    img = tex_speckle("scrub_leaves", PAL["scrub"], PAL["green_dk"], PAL["scrub_lt"], seed=2)
    B = Builder(); mt = B.mat(material("scrub_leaves", img)); mi = B.mat(material("scrub"))
    for i in range(6):
        a = i / 6 * math.tau + rnd.uniform(-0.3, 0.3); r = rnd.uniform(1.5, 4.0)
        B.cyl((math.cos(a) * r * 0.4, math.sin(a) * r * 0.4, 0), 0.35, 0.2, 3.0, 4, PAL["wood_dk"], mi)
        B.blob((math.cos(a) * r, math.sin(a) * r, rnd.uniform(1.5, 3.0)), (rnd.uniform(2.4, 3.4), rnd.uniform(2.2, 3.0), rnd.uniform(1.6, 2.4)), 1, 1.0,
               (1, 1, 1, 1) if i % 2 else (0.92, 0.95, 0.85, 1), mt, rnd, amp=0.35, flat_bottom=False, uvs=0.3)
    B.blob((0, 0, 3.2), (3.0, 3.0, 2.4), 1, 1.0, (1, 1, 1, 1), mt, rnd, amp=0.3, flat_bottom=False, uvs=0.3)
    B.finish("lib_desert_shrub", ao=0.5)

@model
def lib_seaweed():  # seaweed fronds: wavy ribbons from a rock foot (the underwater spring)
    rnd = random.Random(SEED + 3)
    B = Builder(); mi = B.mat(material("seaweed"))
    B.blob((0, 0, 0), (3.0, 2.6, 1.6), 1, 1.0, PAL["granite"], mi, rnd, amp=0.25)
    for i in range(7):
        a = i / 7 * math.tau + rnd.uniform(-0.4, 0.4); r = rnd.uniform(0.6, 2.2)
        x, y = math.cos(a) * r, math.sin(a) * r
        h = rnd.uniform(16, 30); segs = 7; w = rnd.uniform(0.9, 1.4)
        ph = rnd.uniform(0, math.tau)
        prev = None
        for s in range(segs + 1):
            t = s / segs
            z = 1.5 + t * h
            sway = math.sin(ph + t * 4.2) * 2.2 * t
            cx, cy = x + math.cos(a) * sway, y + math.sin(a) * sway
            ww = w * (1 - 0.65 * t) * (0.8 + 0.4 * math.sin(t * 9 + ph) ** 2)
            sx, sy = -math.sin(a + 0.6 * math.sin(t * 5 + ph)) * ww, math.cos(a + 0.6 * math.sin(t * 5 + ph)) * ww
            pair = (B.bm.verts.new((cx - sx, cy - sy, z)), B.bm.verts.new((cx + sx, cy + sy, z)))
            if prev:
                f = B.bm.faces.new([prev[0], prev[1], pair[1], pair[0]])
                B.tag([f], PAL["sea"] if (s + i) % 3 else PAL["sea_lt"], mi)
            prev = pair
    B.finish("lib_seaweed", ao=0.6, top=0.15)

@model
def lib_coral_rock():  # coral-like rock: a knobbly mound with branching nubs (warm sandstone-pink)
    rnd = random.Random(SEED + 4)
    img = tex_strata("coral_strata", [PAL["coral"], PAL["coral_lt"], PAL["coral"], hx("#A8604A")], seed=4)
    B = Builder(); mt = B.mat(material("coral_rock", img)); mi = B.mat(material("coral"))
    B.blob((0, 0, 0), (7.0, 6.0, 4.0), 2, 1.0, (1, 1, 1, 1), mt, rnd, amp=0.3, uvs=0.6)
    for i in range(9):
        a = rnd.uniform(0, math.tau); r = rnd.uniform(1.5, 5.0)
        x, y = math.cos(a) * r, math.sin(a) * r
        z = 3.5 - r * 0.35
        tilt = (rnd.uniform(-0.5, 0.5), rnd.uniform(-0.5, 0.5))
        h = rnd.uniform(3.0, 7.0)
        B.cyl((x, y, z), rnd.uniform(0.7, 1.1), 0.35, h, 5, PAL["coral_lt"], mi, rot=tilt)
        B.blob((x + math.sin(tilt[1]) * h, y - math.sin(tilt[0]) * h, z + h * 0.85), (0.9, 0.9, 0.8), 0, 1.0, PAL["coral_lt"], mi, rnd, amp=0.1, flat_bottom=False)
    B.finish("lib_coral_rock", ao=0.5)

@model
def lib_climb_face():  # ROCK CLIMB: a strata rock face (displaced slab) with carved zig-zag ledges and round holds
    img = tex_strata("climb_strata", [PAL["rock"], PAL["rock_lt"], PAL["rock_dk"], PAL["rock_lt"]], seed=5)
    rnd = random.Random(SEED + 5)
    B = Builder(); mt = B.mat(material("climb_rock", img)); ms = B.mat(material("climb_vc"))
    W, H, D, NX, NZ = 52, 46, 10, 9, 9
    bm = B.bm
    def face_grid(y0, sign):
        g = []
        for k in range(NZ + 1):
            row = []
            for i in range(NX + 1):
                x, z = -W / 2 + W * i / NX, H * k / NZ
                edge = i in (0, NX)
                band = 1.2 * (k % 2)  # strata steps in and out
                d = 0 if edge else noise.noise(Vector((x * 0.09, z * 0.09, 5))) * 2.4 + band
                zz = z
                if k == NZ: zz = z + noise.noise(Vector((x * 0.21, 3.3, 9))) * 7.0 - 3.0  # a jagged crest
                row.append(bm.verts.new((x * (1 - 0.12 * (z / H)), y0 - sign * d, zz)))
            g.append(row)
        for k in range(NZ):
            for i in range(NX):
                q = [g[k][i], g[k][i + 1], g[k + 1][i + 1], g[k + 1][i]]
                f = bm.faces.new(q if sign > 0 else list(reversed(q)))
                B.tag([f], (1, 1, 1, 1), mt, "side", 1.4)
                f.smooth = True
        return g
    front = face_grid(0, 1)
    back = face_grid(D, -1)
    for k in range(NZ):  # the two side edges
        for i in (0, NX):
            f = bm.faces.new([front[k][i], back[k][i], back[k + 1][i], front[k + 1][i]] if i == 0 else [back[k][i], front[k][i], front[k + 1][i], back[k + 1][i]])
            B.tag([f], (1, 1, 1, 1), mt, "side", 1.4)
    top = [front[NZ][i] for i in range(NX + 1)] + [back[NZ][i] for i in range(NX, -1, -1)]
    f = bm.faces.new(top); B.tag([f], PAL["rock_dk"], ms)
    # carved steps: a light ledge over a dark riser, zig-zag up the face, a round hold beside each
    for st in range(7):
        z = 2.5 + st * 6.2
        x = -10 + (st % 2) * 16 + rnd.uniform(-3, 3)
        w = rnd.uniform(7, 11)
        B.blob((x, -5.0, z - 1.2), (w / 2, 3.4, 1.0), 1, 1.0, PAL["sand"], ms, rnd, amp=0.2)            # the worn ledge (light)
        B.blob((x, -4.2, z - 2.8), (w / 2 - 0.6, 2.6, 1.1), 1, 1.0, PAL["rock_dk"], ms, rnd, amp=0.2)   # its dark riser
        B.blob((x + (w / 2 + 2) * (1 if st % 2 == 0 else -1), -3.6, z + 2.2), (1.1, 1.0, 1.0), 0, 1.0, PAL["rock_lt"], ms, rnd, amp=0.1, flat_bottom=False)
    B.finish("lib_climb_face", ao=0.4)

@model
def lib_cracked_rock():  # ROCK SMASH: a chamfered red-rock lump with a pale Y crack and chips at its foot
    img = tex_strata("crack_rock", [PAL["rock"], PAL["rock_lt"], PAL["rock"], PAL["rock_dk"]], seed=6, crack=(PAL["crack"], PAL["crack_sh"]))
    rnd = random.Random(SEED + 6)
    B = Builder(); mt = B.mat(material("crack_rock", img)); ms = B.mat(material("crack_vc"))
    faces = B.blob((0, 0, 0), (10.0, 8.5, 9.5), 2, 1.0, (1, 1, 1, 1), mt, rnd, amp=0.16)
    for f in faces:  # planar UVs from the front so the crack reads at the field camera
        for l in f.loops:
            co = l.vert.co
            l[B.uv].uv = (co.x / 22.0 + 0.5, co.z / 18.0)
    for i in range(6):
        a = rnd.uniform(0, math.tau); r = rnd.uniform(9.5, 12.0)
        B.blob((math.cos(a) * r, math.sin(a) * r, -0.6), (1.2, 1.0, 0.9), 0, 1.0, PAL["rock_lt"], ms, rnd, amp=0.15)
    B.finish("lib_cracked_rock", ao=0.45)

@model
def lib_boulder():  # STRENGTH: a round grey granite boulder with lichen flecks
    rnd = random.Random(SEED + 7)
    img = tex_speckle("granite", PAL["granite"], hx("#5E544C"), hx("#B8AEA2"), seed=7, lichen=PAL["lichen"])
    B = Builder(); mi = B.mat(material("boulder", img))
    B.blob((0, 0, 0), (11.0, 10.0, 11.5), 2, 1.0, (1, 1, 1, 1), mi, rnd, amp=0.12, uvs=0.7)
    B.finish("lib_boulder", ao=0.5)

@model
def lib_fog_vent():  # DEFOG source: a rock ring around a dark vent, a pale mineral crust on the rim
    rnd = random.Random(SEED + 8)
    img = tex_speckle("vent_stone", PAL["stone_dk"], hx("#6E604E"), PAL["crack"], seed=8)
    B = Builder(); mt = B.mat(material("vent_stone", img)); mi = B.mat(material("vent"))
    for i in range(10):
        a = i / 10 * math.tau
        B.blob((math.cos(a) * 7.5, math.sin(a) * 7.5, 0), (2.8, 2.4, 2.2 + rnd.uniform(0, 1.2)), 1, 1.0, (1, 1, 1, 1) if i % 2 else (0.85, 0.82, 0.8, 1), mt, rnd, amp=0.2, uvs=0.4)
    B.cyl((0, 0, 0.3), 6.0, 6.4, 0.6, 12, PAL["crack"], mi, cap=True)
    B.cyl((0, 0, 0.4), 3.6, 3.6, 0.7, 10, PAL["black"], mi, cap=True)
    B.finish("lib_fog_vent", ao=0.45)

@model
def lib_gym_sign():  # gym signage: a framed board on two posts, a blank panel and a badge disc (no text)
    img = tex_rust("sign_metal", PAL["metal"], PAL["rust_lt"], seed=9)
    B = Builder(); mt = B.mat(material("sign_metal", img)); ms = B.mat(material("sign_vc"))
    for x in (-9, 9):
        B.box((x, 0, 8), (1.6, 1.6, 16), PAL["wood_dk"], ms, bevel=0.3)
    B.box((0, 0, 14), (22, 1.4, 9), (1, 1, 1, 1), mt, bevel=0.5, uvmode="side", uvs=0.8)
    B.box((0, -0.8, 14), (19, 0.4, 6.6), PAL["stone"], ms, bevel=0.2)
    B.cyl((-6, -1.1, 14), 2.2, 2.2, 0.6, 8, PAL["gold"], ms, rot=(math.pi / 2, 0))
    B.box((3, -1.1, 15.2), (9, 0.3, 0.9), PAL["accent"], ms)
    B.box((3, -1.1, 12.8), (7, 0.3, 0.9), PAL["accent"], ms)
    B.finish("lib_gym_sign", ao=0.35)

@model
def lib_badge_plinth():  # a badge plinth: a stepped stone base, a metal octagon top with an inset ring
    B = Builder(); mi = B.mat(material("plinth"))
    B.box((0, 0, 1.2), (16, 16, 2.4), PAL["stone_dk"], mi, bevel=0.5)
    B.box((0, 0, 5.4), (11, 11, 6.0), PAL["stone"], mi, bevel=0.6)
    B.cyl((0, 0, 8.4), 5.6, 5.0, 1.6, 8, PAL["metal"], mi)
    B.cyl((0, 0, 10.0), 3.4, 3.4, 0.5, 8, PAL["accent"], mi)
    B.cyl((0, 0, 10.5), 2.0, 2.0, 0.6, 8, PAL["gold"], mi)
    B.finish("lib_badge_plinth", ao=0.35)

@model
def lib_road_gate_post():  # road gate: a rust post with a hazard band, a lamp housing and a boom arm
    img = tex_rust("gate_rust", PAL["rust"], PAL["rust_lt"], seed=10, stripe=PAL["stripe"])
    B = Builder(); mt = B.mat(material("gate_rust", img)); ms = B.mat(material("gate_vc"))
    B.box((0, 0, 1), (7, 7, 2), PAL["stone_dk"], ms, bevel=0.5)
    B.box((0, 0, 11), (4, 4, 18), (1, 1, 1, 1), mt, bevel=0.5, uvmode="side", uvs=0.7)
    B.box((0, 0, 20.6), (5, 5, 1.4), PAL["metal"], ms, bevel=0.3)
    B.cyl((0, 0, 21.3), 1.1, 1.1, 1.4, 6, PAL["fire"], ms)
    # the boom: striped bars along +x
    for k in range(6):
        B.box((4 + k * 4.4, 0, 15), (4.4, 1.2, 1.2), PAL["stripe"] if k % 2 == 0 else PAL["black"], ms)
    B.finish("lib_road_gate_post", ao=0.35)

@model
def lib_road_barrier():  # a striped road barricade on rust legs
    img = tex_rust("barrier_rust", PAL["rust"], PAL["rust_lt"], seed=11, stripe=PAL["stripe"])
    B = Builder(); mt = B.mat(material("barrier_rust", img)); ms = B.mat(material("barrier_vc"))
    for x in (-9, 9):
        B.box((x, 0, 4.5), (1.4, 1.4, 9), PAL["rust"], ms, bevel=0.2)
        B.box((x, 0, 0.5), (2.2, 5.0, 1.0), PAL["metal"], ms, bevel=0.2)
    B.box((0, 0, 8), (22, 1.0, 3.2), (1, 1, 1, 1), mt, bevel=0.3, uvmode="side", uvs=0.5)
    B.box((0, 0, 4), (20, 0.8, 1.6), PAL["metal"], ms, bevel=0.2)
    B.finish("lib_road_barrier", ao=0.3)

@model
def lib_camp_tent():  # a canvas A-frame tent with a ridge pole and stakes
    img = tex_canvas("tent_canvas", PAL["canvas"], PAL["canvas_dk"], seed=12)
    B = Builder(); mt = B.mat(material("tent_canvas", img)); ms = B.mat(material("tent_vc"))
    L, Wd, H = 26, 20, 16
    pts = lambda y: [(-Wd / 2, y, 0), (Wd / 2, y, 0), (0, y, H)]
    a0, a1 = pts(-L / 2), pts(L / 2)
    # two roof planes (both sides drawn), a back wall, the front flaps half open
    B.quad([a0[0], a1[0], a1[2], a0[2]], (1, 1, 1, 1), mt, uvs=[(0, 0), (2, 0), (2, 1), (0, 1)])
    B.quad([a1[1], a0[1], a0[2], a1[2]], (1, 1, 1, 1), mt, uvs=[(0, 0), (2, 0), (2, 1), (0, 1)])
    v = [B.bm.verts.new(p) for p in a1]
    f = B.bm.faces.new(v); B.tag([f], PAL["canvas_dk"], ms)
    v = [B.bm.verts.new(p) for p in [a0[0], (-Wd * 0.18, -L / 2 - 2.5, 0), a0[2]]]
    f = B.bm.faces.new(v); B.tag([f], PAL["canvas"], ms)
    v = [B.bm.verts.new(p) for p in [(Wd * 0.18, -L / 2 - 2.5, 0), a0[1], a0[2]]]
    f = B.bm.faces.new(v); B.tag([f], PAL["canvas"], ms)
    B.cyl((0, 0, H + 0.2), 0.45, 0.45, L + 3, 5, PAL["wood_dk"], ms, rot=(math.pi / 2, 0))
    for y in (-L / 2 - 1.5, L / 2 + 1.5):
        B.cyl((0, y, 0), 0.45, 0.4, H + 1, 5, PAL["wood"], ms)
    for p in [(-Wd / 2 - 2, -L / 2, 0), (Wd / 2 + 2, -L / 2, 0), (-Wd / 2 - 2, L / 2, 0), (Wd / 2 + 2, L / 2, 0)]:
        B.cyl(p, 0.35, 0.2, 2.0, 4, PAL["wood_dk"], ms)
    B.quad([(-Wd / 2 + 1, -L / 2 + 1, 0.05), (Wd / 2 - 1, -L / 2 + 1, 0.05), (Wd / 2 - 1, L / 2 - 1, 0.05), (-Wd / 2 + 1, L / 2 - 1, 0.05)], PAL["wood"], ms)
    B.finish("lib_camp_tent", ao=0.5, top=0.2)

@model
def lib_campfire():  # a campfire: a stone ring, crossed logs, a cone of flame, ash
    rnd = random.Random(SEED + 13)
    B = Builder(); mi = B.mat(material("fire"))
    for i in range(9):
        a = i / 9 * math.tau
        B.blob((math.cos(a) * 5.2, math.sin(a) * 5.2, 0), (1.6, 1.4, 1.2), 1, 1.0, PAL["granite"] if i % 2 else PAL["stone_dk"], mi, rnd, amp=0.2)
    B.cyl((0, 0, 0.1), 4.2, 4.2, 0.3, 10, PAL["ash"], mi)
    for k in range(4):
        a = k / 4 * math.pi
        B.cyl((math.cos(a) * -3.5, math.sin(a) * -3.5, 0.9), 0.6, 0.5, 7.0, 6, PAL["wood_dk"], mi, rot=(math.sin(a) * 1.25, -math.cos(a) * 1.25))
    B.cyl((0, 0, 0.6), 2.6, 0.2, 7.5, 7, PAL["fire"], mi, jitter=0.3, rnd=rnd)
    B.cyl((0, 0, 0.6), 1.5, 0.1, 5.0, 6, PAL["fire_hot"], mi, jitter=0.2, rnd=rnd)
    B.finish("lib_campfire", ao=0.3, top=0.15, bounce=0.25)

@model
def lib_lily_pads():  # lily pads for the oasis pool: flat notched discs, one small flower
    rnd = random.Random(SEED + 14)
    B = Builder(); mi = B.mat(material("lily"))
    for i in range(6):
        cx, cy = rnd.uniform(-9, 9), rnd.uniform(-9, 9)
        r = rnd.uniform(2.0, 3.6); a0 = rnd.uniform(0, math.tau)
        seg = 9
        center = B.bm.verts.new((cx, cy, 0.25))
        ring = []
        for s in range(seg):
            a = a0 + 0.5 + s / seg * (math.tau - 1.0)
            ring.append(B.bm.verts.new((cx + math.cos(a) * r, cy + math.sin(a) * r, 0.2)))
        for s in range(seg - 1):
            f = B.bm.faces.new([center, ring[s], ring[s + 1]])
            B.tag([f], PAL["green"] if s % 2 else PAL["green_dk"], mi)
        if i == 2:
            B.cyl((cx, cy, 0.2), 0.9, 0.3, 1.2, 6, hx("#E8C8D8"), mi)
    B.finish("lib_lily_pads", ao=0.0, top=0.25)

@model
def lib_palm_short():  # a short oasis palm: a ringed, leaning trunk and a crown of drooping fronds
    rnd = random.Random(SEED + 15)
    B = Builder(); mi = B.mat(material("palm"))
    H, segs = 26, 7
    x = y = 0.0
    for s in range(segs):
        z = s * H / segs
        lean = (s / segs) ** 1.5 * 4.0
        B.cyl((lean, 0, z), 1.6 - s * 0.08, 1.45 - s * 0.08, H / segs + 0.2, 7, PAL["wood"] if s % 2 else PAL["wood_dk"], mi)
    tx, tz = 4.0, H
    for k in range(9):
        a = k / 9 * math.tau + rnd.uniform(-0.15, 0.15)
        L = rnd.uniform(11, 15); prev = None
        for s in range(6):
            t = s / 5
            px_ = tx + math.cos(a) * L * t
            py_ = math.sin(a) * L * t
            pz = tz + 2.5 * math.sin(t * math.pi * 0.7) - 6.0 * t * t
            w = 2.2 * math.sin(max(0.15, t) * math.pi) + 0.2
            sx, sy = -math.sin(a) * w, math.cos(a) * w
            pair = (B.bm.verts.new((px_ - sx, py_ - sy, pz - 0.6 * w)), B.bm.verts.new((px_, py_, pz)), B.bm.verts.new((px_ + sx, py_ + sy, pz - 0.6 * w)))
            if prev:
                for q in ((prev[0], prev[1], pair[1], pair[0]), (prev[1], prev[2], pair[2], pair[1])):
                    f = B.bm.faces.new(q); B.tag([f], PAL["green"] if k % 2 else PAL["green_dk"], mi)
            prev = pair
    B.finish("lib_palm_short", ao=0.45)

# ---- run -----------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models.py", "seed": SEED,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
