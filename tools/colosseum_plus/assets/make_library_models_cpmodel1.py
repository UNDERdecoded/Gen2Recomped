# HEART OF ORRE asset library (CPLUS-MODELS-1, 2026-12-28, tag "-- cpmodel1"): the most-seen plain props of the first asset
# rounds RE-MADE (user: "go through ... all of our original models and make them as polished and detailed as possible").
# Each one keeps its library id, its origin and EXACTLY the old file's bounds (fit() below), so pieces, collision boxes, lights
# and placements do not change; the new files are lib_<name>_cpm1.glb and PlusModelImport.CPMODEL1 points at them.
# Look: BUILD-9's painted 128 px tileable JPEG maps + ray-traced AO in COLOR_0 (u16), with real silhouettes: lathed and
# fluted stone, lofted hulls, rope that is a coiled rope, slatted crates, dials with faces.
# Built headless from code: no disc data, no reference image; seeded. Run:
#   blender.exe -b --factory-startup --python make_library_models_cpmodel1.py -- <outdir> [name,name,...]
import os
_hereC = os.path.dirname(os.path.abspath(__file__))
_S17 = open(os.path.join(_hereC, "make_library_models_b17.py"), encoding="utf-8").read()
exec(_S17[:_S17.index("# ---- the models ---")])   # BUILD-9's + BUILD-17's Builder / painting / AO / export
MODELS.clear()
from mathutils import Matrix
SEEDC = 28121
TAU = math.tau
BRASS, BRASS_DK = hx("#C9A24A"), hx("#8A6A2C")
STEEL, STEEL_DK = hx("#8C959E"), hx("#4A525A")
G8, G7, G6 = (0.8, 0.8, 0.8, 1), (0.7, 0.7, 0.7, 1), (0.6, 0.6, 0.6, 1)

# ---- painted maps ----------------------------------------------------------------------------------------------------------------
def tex_rope(name, seed):
    """a laid rope: three strands winding round (u along the rope, v around), fibres and dirt in the grooves"""
    n = TEXN; u = np.arange(n)[None, :] / n; v = np.arange(n)[:, None] / n
    s = 0.5 + 0.5 * np.cos((u * 8 + v * 3) * TAU)
    fib = fbm(n, seed, 16, 3); m = fbm(n, seed + 2, 3, 3)
    k = 0.42 + 0.58 * s ** 0.6
    rgb = _col((0.86, 0.72, 0.48)) * (k * (0.84 + 0.22 * fib) * (0.86 + 0.24 * m))[:, :, None]
    return _img(name, rgb)

def tex_limestone(name, seed, base=(0.95, 0.86, 0.70)):
    """dressed pale stone: soft clouding, pitting, a few chips and rain streaks, no joints"""
    n = TEXN; rs = np.random.RandomState(seed)
    m = fbm(n, seed, 3, 5); f = fbm(n, seed + 1, 16, 3); st = fbm(n, seed + 4, 8, 3, (1, 0.2))
    k = 0.80 + 0.22 * (m - 0.3) + 0.10 * (f - 0.5) - 0.12 * np.clip((st - 0.56) * 4, 0, 1)
    rgb = _col(base) * k[:, :, None]
    pit = f < 0.30; rgb[pit] *= 0.80
    sp = rs.rand(n, n); rgb[sp > 0.985] *= 1.10
    t = fbm(n, seed + 7, 2, 3) - 0.5; rgb[:, :, 0] *= 1 + 0.10 * t; rgb[:, :, 2] *= 1 - 0.14 * t
    return _img(name, rgb)

def tex_bone(name, seed):
    n = TEXN; g = fbm(n, seed, 3, 4, (1, 6)); m = fbm(n, seed + 3, 3, 4)
    k = 0.82 + 0.16 * (g - 0.4) + 0.12 * (m - 0.5)
    rgb = _col((0.94, 0.89, 0.77)) * k[:, :, None]
    cr = np.abs(fbm(n, seed + 5, 3, 3, (1, 3)) - 0.5) < 0.008; rgb[cr] *= 0.62
    st = np.clip((m - 0.56) * 4, 0, 1)[:, :, None]
    return _img(name, rgb * (1 - 0.35 * st) + _col((0.66, 0.52, 0.36)) * 0.35 * st)

def tex_coral(name, seed):
    """coral skin: closely packed polyps (pale cups with a dark middle)"""
    n = TEXN; rs = np.random.RandomState(seed); yy, xx = np.mgrid[0:n, 0:n]
    rgb = np.zeros((n, n, 3)) + 0.66 * (0.9 + 0.2 * fbm(n, seed, 4, 4))[:, :, None]
    for _ in range(330):
        cx, cy, r = rs.uniform(0, n), rs.uniform(0, n), rs.uniform(2.2, 4.0)
        d = np.sqrt(((xx - cx + n / 2) % n - n / 2) ** 2 + ((yy - cy + n / 2) % n - n / 2) ** 2) / r
        rgb[d < 1] = 0.94; rgb[d < 0.62] = 0.78; rgb[d < 0.34] = 0.46
    return _img(name, rgb)

def tex_steel(name, seed):
    """painted machine steel: brushed, scuffed, a little rust creeping from below"""
    n = TEXN; b = fbm(n, seed, 2, 4, (1, 12)); m = fbm(n, seed + 2, 3, 4); rs = np.random.RandomState(seed)
    k = 0.86 + 0.12 * (b - 0.5) + 0.14 * (m - 0.5)
    rgb = np.repeat(k[:, :, None], 3, axis=2)
    r = np.clip((fbm(n, seed + 5, 4, 4) - 0.63) * 5, 0, 1)[:, :, None]
    rgb = rgb * (1 - r) + _col((0.60, 0.36, 0.22)) * r
    rgb[rs.rand(n, n) > 0.994] *= 1.12
    return _img(name, rgb)

def tex_dial(name, seed):
    """one instrument face (mapped once): ticks, a green / amber / red arc, a needle, a hub"""
    n = TEXN; c = (n - 1) / 2; yy, xx = np.mgrid[0:n, 0:n]; dx = (xx - c) / c; dy = (c - yy) / c
    r = np.sqrt(dx * dx + dy * dy); a = np.degrees(np.arctan2(dx, dy))            # 0 = up, clockwise
    rgb = np.zeros((n, n, 3)) + _col((0.93, 0.91, 0.83)) * (0.95 + 0.06 * fbm(n, seed, 4, 3))[:, :, None]
    ring = (r > 0.66) & (r < 0.80)
    rgb[ring & (a > -130) & (a < 40)] = (0.36, 0.62, 0.40); rgb[ring & (a >= 40) & (a < 90)] = (0.90, 0.68, 0.24); rgb[ring & (a >= 90) & (a < 130)] = (0.78, 0.24, 0.20)
    for k in range(11):
        t = -130 + k * 26; w = 2.6 if k % 2 == 0 else 1.5
        rgb[(np.abs(a - t) * r < w * 1.0) & (r > (0.52 if k % 2 == 0 else 0.60)) & (r < 0.86)] = (0.14, 0.14, 0.16)
    t = math.radians(28); nx, ny = math.sin(t), math.cos(t)
    al = dx * nx + dy * ny; pe = np.abs(dx * ny - dy * nx)
    rgb[(al > -0.2) & (al < 0.70) & (pe < 0.05 * (1.15 - al))] = (0.70, 0.12, 0.10)
    rgb[r < 0.13] = (0.16, 0.16, 0.18); rgb[r > 0.93] = (0.20, 0.20, 0.22)
    return _img(name, rgb)

# brush strokes of the three letters (unit cells, y down): drawn as round strokes, so the board reads as sign-painted, not pixelled
_STROKE = {"G": [(0.92, 0.22), (0.72, 0.04), (0.38, 0.02), (0.10, 0.22), (0.02, 0.50), (0.10, 0.78), (0.38, 0.98), (0.70, 0.96), (0.94, 0.80), (0.94, 0.54), (0.60, 0.54)],
           "Y": [(0.02, 0.02), (0.50, 0.50), (0.98, 0.02), (0.50, 0.50), (0.50, 0.98)], "M": [(0.04, 0.98), (0.10, 0.02), (0.50, 0.62), (0.90, 0.02), (0.96, 0.98)]}
def tex_gymboard(name, seed):
    """the painted face of a gym's board (mapped once): teal enamel, a cream band, GYM in raised-looking letters, a laurel line"""
    n = TEXN; m = fbm(n, seed, 4, 4)
    rgb = _col((0.16, 0.37, 0.43)) * (0.86 + 0.28 * m)[:, :, None]
    e = np.minimum.reduce([np.arange(n)[None, :].repeat(n, 0), n - 1 - np.arange(n)[None, :].repeat(n, 0), np.arange(n)[:, None].repeat(n, 1), n - 1 - np.arange(n)[:, None].repeat(n, 1)])
    rgb[(e >= 5) & (e < 8)] = (0.86, 0.70, 0.36)
    def letters(ox, oy, w, h, gap, r, col):
        Y, X = np.mgrid[0:n, 0:n].astype(float); cov = np.zeros((n, n))
        for i, ch in enumerate("GYM"):
            p = [(ox + i * (w + gap) + a * w, oy + b * h) for a, b in _STROKE[ch]]
            for (x0, y0), (x1, y1) in zip(p, p[1:]):                    # (the board is 2.4 x as wide as tall: the pen is an upright oval in the map, round on the board)
                dx, dy = x1 - x0, (y1 - y0) / 2.1; t = np.clip(((X - x0) * dx + (Y - y0) / 2.1 * dy) / (dx * dx + dy * dy + 1e-6), 0, 1)
                d = np.sqrt((X - x0 - t * dx) ** 2 + ((Y - y0) / 2.1 - t * dy) ** 2); cov = np.maximum(cov, np.clip(r + 0.5 - d, 0, 1))
        rgb[:] = rgb * (1 - cov[:, :, None]) + _col(col) * cov[:, :, None]
    letters(51.5, 34, 15, 44, 7.5, 2.5, (0.05, 0.13, 0.17)); letters(50, 31, 15, 44, 7.5, 2.3, (0.97, 0.92, 0.79))
    yy = np.arange(n)[:, None]; xx = np.arange(n)[None, :]
    rgb[(np.abs(yy - 92) < 1.4) & (xx > 48) & (xx < 114)] = (0.86, 0.70, 0.36)
    for k in range(5):
        cx = 54 + k * 13.6; rgb[(np.abs(xx - cx) + np.abs(yy - 101) * 1.0) < 4] = (0.86, 0.70, 0.36)
    chip = fbm(n, seed + 3, 10, 3) > 0.70; rgb[chip] = (0.46, 0.46, 0.44)
    return _img(name, rgb)

def tex_scales(name, seed):
    """fish flank: overlapping scales, blue-grey back at v = 1 to a silver belly at v = 0"""
    n = TEXN; yy, xx = np.mgrid[0:n, 0:n]; s = 10.67
    row = (yy // (s / 2)).astype(int); ox = (row % 2) * s / 2; d = np.sqrt((((xx + ox) % s) - s / 2) ** 2 + ((yy % (s / 2)) * 1.4) ** 2) / (s / 2)
    k = 0.78 + 0.24 * np.clip(1.1 - d, 0, 1); v = 1 - yy / n
    back = np.clip((v - 0.35) * 2.2, 0, 1)[:, :, None]
    return _img(name, (_col((0.90, 0.92, 0.94)) * (1 - back) + _col((0.38, 0.50, 0.60)) * back) * k[:, :, None])

def matc(kind):
    if kind in TEX: return TEX[kind]
    mk = {"rope": lambda: tex_rope("cpm1_wood_rope", SEEDC + 1), "lime": lambda: tex_limestone("cpm1_stone_lime", SEEDC + 2),
          "sandst": lambda: tex_rock9("cpm1_stone_sand", SEEDC + 3, base=(0.96, 0.84, 0.66), strata=0.04),
          "bone": lambda: tex_bone("cpm1_stone_bone", SEEDC + 4), "coral": lambda: tex_coral("cpm1_stone_coral", SEEDC + 5),
          "steel": lambda: tex_steel("cpm1_metal_steel", SEEDC + 6), "dial": lambda: tex_dial("cpm1_glass_dial", SEEDC + 7),
          "gymboard": lambda: tex_gymboard("cpm1_metal_gymboard", SEEDC + 8), "scales": lambda: tex_scales("cpm1_metal_scales", SEEDC + 9),
          "searock": lambda: tex_rock9("cpm1_stone_sea", SEEDC + 10, base=(0.50, 0.55, 0.56), strata=0.04),
          "menhir": lambda: tex_rock9("cpm1_stone_menhir", SEEDC + 11, base=(0.90, 0.86, 0.78), strata=0.05)}.get(kind)
    if mk is None: return mat17(kind)
    m = material("cpm1_mat_" + kind, mk()); TEX[kind] = m
    return m

# ---- export: < 64 KB a file (JPEG 80, COLOR_0 as normalized u8) ----------------------------------------------------------------------
def _pack_u8(path):
    b = open(path, "rb").read(); jl = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + jl].decode("utf-8")); binc = b[28 + jl:]
    cols = {a["bufferView"]: a for a in j["accessors"] if a.get("normalized") and a["componentType"] == 5123}; out = bytearray()
    for vi, bv in enumerate(j["bufferViews"]):
        d = binc[bv.get("byteOffset", 0):bv.get("byteOffset", 0) + bv["byteLength"]]
        if vi in cols: d = bytes(min(255, (x + 128) // 257) for x in struct.unpack("<%dH" % (len(d) // 2), d)); cols[vi]["componentType"] = 5121
        while len(out) % 4: out.append(0)
        bv["byteOffset"] = len(out); bv["byteLength"] = len(d); out += d
    while len(out) % 4: out.append(0)
    j["buffers"][0]["byteLength"] = len(out); js = json.dumps(j, separators=(",", ":")).encode("utf-8")
    while len(js) % 4: js += b" "
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(out)) + struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(out), 0x004E4942) + bytes(out))

def export(name):
    path = os.path.join(OUT, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_apply=True, export_animations=False, export_skins=False, export_extras=False,
                              export_cameras=False, export_lights=False, export_materials="EXPORT", export_texcoords=True, export_image_format="JPEG", export_image_quality=80, export_vertex_color="ACTIVE")
    _pack_colors(path); _pack_u8(path)
    tris = sum(len(p.vertices) - 2 for o in bpy.context.scene.objects if o.type == "MESH" for p in o.data.polygons); n = os.path.getsize(path)
    print("EXPORTED", name, n, "bytes", tris, "tris", "TOO BIG" if n >= 65536 else "")

_finC = Builder.finish
def _finish_shared(self, name, **kw):
    """the bake samples each corner a little inside its own face; on a smooth surface one vertex keeps ONE shade (the mean of
    its corners), so the exporter shares it: softer shading and about half the vertices"""
    o = _finC(self, name, **kw); me = o.data; ca = me.color_attributes["Col"]; acc = {}; uv = me.uv_layers["UVMap"].data
    key = lambda l, p: (me.loops[l].vertex_index, p.material_index, round(uv[l].uv.x, 3), round(uv[l].uv.y, 3))
    lp = [(l, p) for p in me.polygons if p.use_smooth for l in p.loop_indices]
    for l, p in lp:
        k = key(l, p); c = ca.data[l].color; a = acc.setdefault(k, [0, 0, 0, 0]); a[3] += 1
        for j in range(3): a[j] += c[j]
    for l, p in lp: a = acc[key(l, p)]; ca.data[l].color = (a[0] / a[3], a[1] / a[3], a[2] / a[3], 1)
    return o
Builder.finish = _finish_shared

# ---- shapes ------------------------------------------------------------------------------------------------------------------------
def tint(B, v, c):
    if not hasattr(B, "vtint"): B.vtint = {}
    B.vtint[v] = c

def frame(p, d, up=(0, 0, 1)):
    """a matrix whose z runs along d at p"""
    z = Vector(d).normalized(); u = Vector(up)
    if abs(z.dot(u)) > 0.98: u = Vector((0, 1, 0))
    x = u.cross(z).normalized(); y = z.cross(x)
    return Matrix(((x.x, y.x, z.x, p[0]), (x.y, y.y, z.y, p[1]), (x.z, y.z, z.z, p[2]), (0, 0, 0, 1)))

def lathe(B, prof, seg, mi, color, M=None, smooth=True, caps=(True, True), rf=None, tile=32.0, a0=0.0, sy=1.0):
    """a turned shape: prof = [(radius, z), ...]; rf(k, i) scales a radius (flutes, ribs, breaks); UVs wrap whole tiles"""
    bm = B.bm; rings = []; M = M or Matrix.Identity(4)
    rm = max(p[0] for p in prof); nu = max(1, round(TAU * rm / tile)); L = [0.0]
    for i in range(1, len(prof)): L.append(L[-1] + math.hypot(prof[i][0] - prof[i - 1][0], prof[i][1] - prof[i - 1][1]))
    for i, (r, z) in enumerate(prof):
        ring = []
        for k in range(seg):
            a = a0 + k / seg * TAU; q = r * (rf(k, i) if rf else 1.0)
            ring.append(bm.verts.new(M @ Vector((math.cos(a) * q, math.sin(a) * q * sy, z))))
        rings.append(ring)
    faces = []
    for i in range(len(prof) - 1):
        for k in range(seg):
            k2 = (k + 1) % seg; f = bm.faces.new((rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k])); faces.append(f)
            f.material_index = mi; B.facecol[f] = color; f.smooth = smooth
            for l, (kk, ii) in zip(f.loops, ((k, i), (k + 1, i), (k + 1, i + 1), (k, i + 1))): l[B.uv].uv = (kk / seg * nu, L[ii] / tile)
    for e, on, ring in ((0, caps[0], rings[0]), (1, caps[1], rings[-1])):
        if on:
            f = bm.faces.new(ring if e else ring[::-1]); f.material_index = mi; B.facecol[f] = color; faces.append(f)
            r = prof[-1 if e else 0][0]
            for l in f.loops:
                p = M.inverted() @ l.vert.co; l[B.uv].uv = (p.x / tile + 0.5, p.y / tile + 0.5)
    return faces, rings

def tube(B, pts, rad, mi, color, seg=6, ulen=8.0, caps=True, smooth=True, nv=1, swap=False):
    """a round bar / rope through pts; rad = number or list; u along the length, v round it (swap: the bark's upright ridges run along it)"""
    bm = B.bm; N = len(pts); P = [Vector(p) for p in pts]; R = rad if isinstance(rad, (list, tuple)) else [rad] * N
    rings = []; L = [0.0]; t = None
    for i in range(N):
        if i: L.append(L[-1] + (P[i] - P[i - 1]).length)
        d = (P[min(N - 1, i + 1)] - P[max(0, i - 1)]).normalized()
        t = d.orthogonal().normalized() if t is None else (t - d * t.dot(d)).normalized()
        b = d.cross(t); rings.append([bm.verts.new(P[i] + (t * math.cos(k / seg * TAU) + b * math.sin(k / seg * TAU)) * R[i]) for k in range(seg)])
    faces = []
    for i in range(N - 1):
        for k in range(seg):
            k2 = (k + 1) % seg; f = bm.faces.new((rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k])); faces.append(f)
            f.material_index = mi; B.facecol[f] = color; f.smooth = smooth
            for l, (kk, ii) in zip(f.loops, ((k, i), (k + 1, i), (k + 1, i + 1), (k, i + 1))): l[B.uv].uv = (kk / seg * nv, L[ii] / ulen) if swap else (L[ii] / ulen, kk / seg * nv)
    if caps:
        for ring in (rings[0][::-1], rings[-1]):
            f = bm.faces.new(ring); f.material_index = mi; B.facecol[f] = color; faces.append(f)
            for k, l in enumerate(f.loops): l[B.uv].uv = (0.05 * math.cos(k / seg * TAU), 0.05 * math.sin(k / seg * TAU))
    return faces, rings

def face_disc(B, c, r, mi, color, seg=12, out=(0, -1, 0)):
    """a round face mapped once (a dial, a lens), looking along out"""
    M = frame(c, out); vs = [B.bm.verts.new(M @ Vector((math.cos(k / seg * TAU) * r, math.sin(k / seg * TAU) * r, 0))) for k in range(seg)]
    f = B.bm.faces.new(vs); f.material_index = mi; B.facecol[f] = color
    f.normal_update()
    for k, l in enumerate(f.loops): l[B.uv].uv = (0.5 - 0.5 * math.cos(k / seg * TAU) * 0.98, 0.5 + 0.5 * math.sin(k / seg * TAU) * 0.98)
    return f

def slab(B, c, s, mi, color, bev=0.4, segs=2, rot=0.0, jit=0.0, rnd=None, M=None):
    """a dressed block: a cube with a rounded arris (segs), its corners a little worn"""
    before = set(B.bm.faces); vs = bmesh.ops.create_cube(B.bm, size=1.0)["verts"]
    for v in vs:
        v.co = Vector((v.co.x * s[0], v.co.y * s[1], v.co.z * s[2]))
        if jit and rnd: v.co += Vector((rnd.uniform(-jit, jit), rnd.uniform(-jit, jit), rnd.uniform(-jit, jit) * 0.6))
    if bev: bmesh.ops.bevel(B.bm, geom=vs + list({e for v in vs for e in v.link_edges}), offset=bev, segments=segs, affect="EDGES", profile=0.5)
    fs = [f for f in B.bm.faces if f not in before]; R = Matrix.Translation(Vector(c)) @ Matrix.Rotation(rot, 4, "Z")
    if M: R = M @ R
    B.bm.normal_update(); B.tag(fs, color, mi, "side")
    big = sorted(fs, key=lambda f: -f.calc_area())[:6]
    for f in fs: f.smooth = segs > 1 and f not in big
    for v in {v for f in fs for v in f.verts}: v.co = R @ v.co
    return fs

def ball(B, c, r, mi, color, sub=1, sq=1.0):
    vs = bmesh.ops.create_icosphere(B.bm, subdivisions=sub, radius=r)["verts"]
    fs = list({f for v in vs for f in v.link_faces}); B.tag(fs, color, mi, "side")
    for f in fs:
        f.smooth = True
        for l in f.loops: q = l.vert.co; l[B.uv].uv = ((q.x + q.z * 0.6) / 9, (q.y + q.z * 0.8) / 9)
    for v in vs: v.co = Vector((v.co.x + c[0], v.co.y + c[1], v.co.z * sq + c[2]))
    return fs

def tri_fan(B, pts, mi, color, uv=8.0):
    f = B.bm.faces.new([B.bm.verts.new(p) for p in pts]); f.material_index = mi; B.facecol[f] = color
    for l in f.loops: l[B.uv].uv = (l.vert.co.x / uv, l.vert.co.z / uv)
    return f

def fit(B, lo, hi):
    """the old file's exact bounds (glTF space lo / hi: x, y up, z = -Blender y); prints how far the shape was stretched"""
    a = Vector((lo[0], -hi[2], lo[1])); b = Vector((hi[0], -lo[2], hi[1])); vs = B.bm.verts
    p = [min(v.co[k] for v in vs) for k in range(3)]; q = [max(v.co[k] for v in vs) for k in range(3)]
    s = [(b[k] - a[k]) / (q[k] - p[k]) for k in range(3)]
    for v in vs: v.co = Vector([a[k] + (v.co[k] - p[k]) * s[k] for k in range(3)])
    print("FITTED scale %.2f %.2f %.2f" % tuple(s))

def crate(B, c, s, mw, rot=0.0, tilt=0.0, slats=2, lid=False, tone=W1, post=0.55, th=0.3):
    """an open slatted crate, its base at c"""
    before = set(B.bm.verts); w, d, h = s
    for x in (-1, 1):
        for y in (-1, 1): tube(B, [(x * (w / 2 - post / 2), y * (d / 2 - post / 2), 0), (x * (w / 2 - post / 2), y * (d / 2 - post / 2), h)], post * 0.72, mw, G8, seg=4, ulen=16, caps=False)
    sh = h / slats
    for k in range(slats):
        z = sh * (k + 0.5)
        for y in (-1, 1): B.box((0, y * (d / 2 + th * 0.3), z), (w + 0.1, th, sh * 0.80), tone if (k + (y > 0)) % 2 else W9, mw, uvs=0.6)
        for x in (-1, 1):
            fs = B.box((x * (w / 2 + th * 0.3), 0, z), (th, d - 0.1, sh * 0.80), W9 if k % 2 else tone, mw, uvs=0.6); B.bm.normal_update()
            bmesh.ops.delete(B.bm, geom=[f for f in fs if abs(f.normal.y) > 0.9], context="FACES")         # (their ends sit inside the long slats)
    M = Matrix.Translation(Vector(c)) @ Matrix.Rotation(rot, 4, "Z") @ Matrix.Rotation(tilt, 4, "X")
    for v in B.bm.verts:
        if v not in before: v.co = M @ v.co
    return M

def fish(B, M, L, mi, rnd):
    """a small fish on its side: a lofted body, a tail, an eye"""
    st = [(0.0, 0.03), (0.16, 0.115), (0.42, 0.15), (0.70, 0.085), (0.86, 0.03)]; rings = []
    for x, r in st: rings.append([B.bm.verts.new(M @ Vector(((x - 0.5) * L, math.cos(k / 6 * TAU) * r * L, math.sin(k / 6 * TAU) * r * L * 0.62))) for k in range(6)])
    t = rnd.uniform(1.25, 1.6)
    for i in range(4):
        for k in range(6):
            f = B.bm.faces.new((rings[i][k], rings[i + 1][k], rings[i + 1][(k + 1) % 6], rings[i][(k + 1) % 6])); f.material_index = mi; f.smooth = True; B.facecol[f] = (t, t, t, 1)
            for l, (ii, kk) in zip(f.loops, ((i, k), (i + 1, k), (i + 1, k + 1), (i, k + 1))): l[B.uv].uv = (st[ii][0], 0.5 + 0.45 * math.cos(kk / 6 * TAU))
    p = [M @ Vector((x * L, y * L, 0)) for x, y in ((0.34, 0.0), (0.54, 0.15), (0.47, 0.0), (0.54, -0.15))]
    f = tri_fan(B, p, mi, (0.62, 0.68, 0.74, 1))
    e = [M @ Vector((x * L, y * L, 0.068 * L)) for x, y in ((-0.385, 0.01), (-0.345, 0.04), (-0.385, 0.07), (-0.425, 0.04))]; tri_fan(B, e, mi, (0.08, 0.08, 0.1, 1))

def moss(B, faces, amount, seed, col=(0.62, 0.86, 0.36), zmin=-9):
    for v in {v for f in faces for v in f.verts}:
        nz = max(0.0, sum(f.normal.z for f in v.link_faces) / max(1, len(v.link_faces)))
        n = noise.noise(Vector((v.co.x * 0.3 + seed, v.co.y * 0.3, v.co.z * 0.3))) * 0.5 + 0.5
        k = max(0.0, min(1.0, (nz * 0.8 + n - 1.25 + amount) * 3))
        if k > 0 and v.co.z > zmin: tint(B, v, tuple(1 + (col[j] - 1) * k for j in range(3)))

def sand_skirt(B, c, r, h, mi, rnd, seg=12, sy=1.0):
    lathe(B, [(r * 1.04, -2.0), (r, 0.0), (r * 0.72, h * 0.55), (r * 0.36, h)], seg, mi, W1, Matrix.Translation(Vector(c)), rf=lambda k, i: 1 + 0.16 * math.sin(k * 2.1 + c[0]) + 0.08 * math.sin(k * 4.3), caps=(False, True), sy=sy)

# ---- the models ----------------------------------------------------------------------------------------------------------------
@model
def lib_rope_coil():
    B = Builder(); m = B.mat(matc("rope")); r = 0.62; pts = []
    for i in range(53):                                              # three turns stacked, each lying a little off the last
        t = i / 17.0; a = t * TAU; q = 3.15 + 0.12 * math.sin(t * 2.4 + 1); pts.append((math.cos(a) * q, math.sin(a) * q, 0.62 + t * 1.02 + 0.10 * math.sin(a * 2)))
    for i in range(1, 26):                                           # then in over the top, sinking into the middle
        t = i / 12.0; a = (52 / 17.0 + t) * TAU; q = 3.15 - 0.80 * t; pts.append((math.cos(a) * q, math.sin(a) * q, 3.68 - 0.72 * t))
    tube(B, pts, r, m, W1, seg=5, ulen=7.0)
    tube(B, [(3.1, 0.2, 0.62), (3.6, -1.0, 0.5), (3.7, -2.4, 0.45), (3.0, -3.5, 0.45), (1.8, -4.0, 0.45)], [0.6, 0.58, 0.56, 0.56, 0.62], m, W1, seg=6, ulen=7.0)
    for a in (0.7, 2.8, 4.9):                                        # three lashings
        c, s = math.cos(a), math.sin(a)
        tube(B, [(c * 3.9, s * 3.9, 0.3), (c * 4.0, s * 4.0, 2.2), (c * 3.4, s * 3.4, 4.2), (c * 2.5, s * 2.5, 3.6)], 0.2, m, (0.62, 0.5, 0.36, 1), seg=4, ulen=4.0)
    fit(B, (-3.94, 0, -4), (3.94, 3.8, 4)); B.finish("lib_rope_coil", ao=0.3, reach=2.5, rays=0.7)

@model
def lib_stone_bench():
    rnd = random.Random(SEEDC + 20); B = Builder(); m = B.mat(matc("lime"))
    fs = slab(B, (0, 0, 5.15), (20, 6.4, 1.3), m, W1, bev=0.42, segs=2, jit=0.05, rnd=rnd)
    B.box((0, 0, 4.25), (17.6, 5.0, 0.6), G8, m)
    prof = [(2.5, 0), (2.5, 0.7), (1.95, 0.95), (1.45, 1.6), (1.35, 2.5), (1.6, 3.2), (2.25, 3.6), (2.35, 4.1)]      # a scrolled leg, seen from the end
    for sx in (-1, 1):
        x0, x1 = sx * 7.6 - 1.25, sx * 7.6 + 1.25
        for i in range(len(prof) - 1):
            (a, z), (b, y) = prof[i], prof[i + 1]
            for q in ([(x0, -a, z), (x1, -a, z), (x1, -b, y), (x0, -b, y)], [(x1, a, z), (x0, a, z), (x0, b, y), (x1, b, y)], [(x1, -a, z), (x1, a, z), (x1, b, y), (x1, -b, y)], [(x0, a, z), (x0, -a, z), (x0, -b, y), (x0, b, y)]): B.quad(q, W1, m)
        for f in (sx,):                                              # a carved boss on each leg's outer face
            lathe(B, [(0.95, 0), (0.95, 0.2), (0.55, 0.42), (0.0, 0.42)], 10, m, W9, frame((sx * 7.6 + f * 1.22, 0, 2.2), (f, 0, 0)), caps=(False, False))
    # the seat is seen from above: a raised border round a sunk panel, a carved sun in the middle and a lozenge either side
    RM, IN, MK = (1.0, 0.96, 0.88, 1), (0.60, 0.52, 0.42, 1), (1.12, 1.06, 0.94, 1); zt = 5.83
    B.quad([(-8.9, -2.25, zt), (8.9, -2.25, zt), (8.9, 2.25, zt), (-8.9, 2.25, zt)], IN, m)
    for c, s in (((0, -2.45, zt), (18.6, 0.5, 0.3)), ((0, 2.45, zt), (18.6, 0.5, 0.3)), ((-9.1, 0, zt), (0.5, 4.6, 0.3)), ((9.1, 0, zt), (0.5, 4.6, 0.3)), ((-3.1, 0, zt), (0.4, 4.4, 0.24)), ((3.1, 0, zt), (0.4, 4.4, 0.24))):
        fs = B.box(c, s, RM, m); B.bm.normal_update(); bmesh.ops.delete(B.bm, geom=[f for f in fs if f.normal.z < -0.9], context="FACES")
    lathe(B, [(0.8, zt), (0.65, zt + 0.16), (0, zt + 0.2)], 10, m, MK, caps=(False, False))
    for k in range(8):
        a = k / 8 * TAU; o = Vector((math.cos(a), math.sin(a), 0)); t = Vector((-o.y, o.x, 0)); z = Vector((0, 0, zt + 0.05)); tri_fan(B, [z + o * 1.0 - t * 0.32, z + o * 1.9, z + o * 1.0 + t * 0.32], m, MK)
    for x in (-6.1, 6.1): tri_fan(B, [(x - 2.1, 0, zt + 0.06), (x, -1.2, zt + 0.06), (x + 2.1, 0, zt + 0.06), (x, 1.2, zt + 0.06)], m, MK); tri_fan(B, [(x - 1.1, 0, zt + 0.1), (x, -0.62, zt + 0.1), (x + 1.1, 0, zt + 0.1), (x, 0.62, zt + 0.1)], m, IN)
    B.box((0, 0, 1.9), (13.4, 1.1, 1.0), W9, m)                       # stretcher
    fit(B, (-10, 0, -3.2), (10, 5.8, 3.2)); B.finish("lib_stone_bench", ao=0.42, reach=5.0)

@model
def lib_ruin_column():
    rnd = random.Random(SEEDC + 21); B = Builder(); m = B.mat(matc("sandst")); S = 20
    fl = lambda k, i: 1.0 if k % 2 else 0.86
    slab(B, (0, 0, 1.0), (12, 12, 2.0), m, W1, bev=0.45, segs=2, jit=0.12, rnd=rnd)
    lathe(B, [(5.2, 2.0), (5.6, 2.7), (4.7, 3.5), (4.95, 4.1), (4.2, 4.7)], 14, m, W1, caps=(False, False))
    z = 4.6; r = 4.15
    for d, h in enumerate((6.6, 6.2, 6.6)):                          # three fluted drums, each a hair off the last
        M = Matrix.Translation(Vector((rnd.uniform(-0.22, 0.22), rnd.uniform(-0.22, 0.22), 0))) @ Matrix.Rotation(d * 0.05, 4, "Z")
        if d < 2:
            fs, rg = lathe(B, [(r * 0.90, z), (r, z + 0.4), (r * 0.985, z + h - 0.4), (r * 0.90, z + h)], S, m, W1, M, rf=fl)
            for i, ring in enumerate(rg):                            # shaded flutes, a dark joint between the drums
                for k, v in enumerate(ring): tint(B, v, ((0.45, 0.40, 0.36) if i in (0, 3) else ((1.12, 1.08, 1.0) if k % 2 else (0.52, 0.47, 0.42))))
        else:                                                        # the broken top: a jagged slope with the core showing
            fs, rg = lathe(B, [(r * 0.95, z), (r * 0.98, z + 0.3), (r * 0.97, z + h * 0.55), (r * 0.80, z + h * 0.8), (r * 0.42, z + h * 0.72)], S, m, W1, M, rf=fl, smooth=False)
            for i in (2, 3, 4):
                for k, v in enumerate(rg[i]):
                    a = k / S * TAU; v.co.z += (2.6 * math.cos(a - 0.6) + rnd.uniform(-0.8, 0.8)) * (0.5 if i == 2 else 1.0)
                    tint(B, v, (1.2, 1.16, 1.08) if i > 2 else ((1.12, 1.08, 1.0) if k % 2 else (0.52, 0.47, 0.42)))
        z += h; r *= 0.975
    for s0, h0, tw in ((-2.2, 15.5, 1.5), (-0.7, 9.0, -1.1)):         # a dry vine climbing the near side, leaves both ways
        P = [Vector((math.cos(s0 + tw * t) * 4.35, math.sin(s0 + tw * t) * 4.35, 4.2 + h0 * t)) for t in [k / 7 for k in range(8)]]; tube(B, P, 0.16, m, (0.44, 0.36, 0.26, 1), seg=4, caps=False)
        for k, p in enumerate(P):
            o = Vector((p.x, p.y, 0)).normalized(); t = Vector((-o.y, o.x, 0))
            for s in (-1, 1): tri_fan(B, [p + o * 0.1, p + t * s * 0.6 + o * 0.35 + Vector((0, 0, 0.55)), p + t * s * 1.45 + o * 0.3 + Vector((0, 0, 0.1)), p + t * s * 0.7 + o * 0.35 - Vector((0, 0, 0.45))], m, (0.46, 0.62, 0.30, 1) if (k + s) % 3 else (0.62, 0.70, 0.34, 1))
    M = frame((10.2, -7.2, 3.6), (-0.42, -0.90, 0.02))                # the fallen drum, a little sunk
    lathe(B, [(3.95, 0), (3.9, 6.9)], S, m, W1, M, rf=fl, smooth=False)
    for k in range(5):
        a = rnd.uniform(-1.9, 0.5); q = rnd.uniform(6.5, 11); rock_mass(B, (math.cos(a) * q, math.sin(a) * q, 0), (rnd.uniform(0.6, 1.5), rnd.uniform(0.6, 1.2)), rnd.uniform(0.5, 1.2), m, W9, rnd, sub=1, amp=0.3, facet=False)
    fit(B, (-6, 0, -6), (13.8, 24, 13)); B.finish("lib_ruin_column", ao=0.4, reach=5.0)

@model
def lib_barnacle_rock():
    rnd = random.Random(SEEDC + 22); B = Builder(); m = B.mat(matc("searock")); mb = B.mat(matc("coral"))
    fs = rock_mass(B, (0, 0, 0), (8.0, 5.6), 4.6, m, W1, rnd, sub=3, amp=0.26, facet=False, flat=0.08)
    fs2 = rock_mass(B, (5.4, -2.6, 0), (3.8, 3.2), 2.9, m, W9, rnd, sub=2, amp=0.28, facet=False)
    for v in {v for f in fs + fs2 for v in f.verts}:                  # a weed line at the foot, dry pale crown
        k = max(0.0, 1 - v.co.z / 2.4); n = noise.noise(v.co * 0.5) * 0.25
        tint(B, v, (1.08 - 0.62 * k + n, 1.06 - 0.36 * k + n, 1.02 - 0.66 * k + n))
    B.bm.normal_update(); vs = [v for f in fs for v in f.verts if v.normal.z > 0.1 and v.co.z > 1.4]; got = []
    for _ in range(400):
        v = rnd.choice(vs)
        if len(got) >= 12: break
        if (v.co - Vector((-3, -3, 3))).length > 5.2 and (v.co - Vector((3.5, 1, 4))).length > 3.4: continue
        if any((v.co - g).length < 0.95 for g in got): continue
        got.append(v.co.copy()); s = rnd.uniform(0.5, 0.95)
        lathe(B, [(s, -0.25), (s * 0.55, s * 1.05), (s * 0.28, s * 0.5)], 6, mb, (1.0, 0.96, 0.88, 1), frame(v.co, v.normal), caps=(False, True), rf=lambda k, i: 1.0 if k % 2 else 0.86, smooth=False)
    v = max(vs, key=lambda v: v.normal.dot(Vector((-0.25, -0.75, 0.6)))); M = frame(v.co + v.normal * 0.12, v.normal)       # a starfish
    ps = [M @ Vector((math.cos(k / 10 * TAU) * (1.7 if k % 2 == 0 else 0.62), math.sin(k / 10 * TAU) * (1.7 if k % 2 == 0 else 0.62), 0.0)) for k in range(10)]; c = M @ Vector((0, 0, 0.5))
    for k in range(10): tri_fan(B, [ps[k], ps[(k + 1) % 10], c], mb, (0.95, 0.46, 0.22, 1) if k % 2 else (1.0, 0.56, 0.30, 1), 4)
    fit(B, (-9.25, 0, -6.67), (9, 6.58, 7.67)); B.finish("lib_barnacle_rock", ao=0.4, reach=4.0)

@model
def lib_coral_rock():
    rnd = random.Random(SEEDC + 23); B = Builder(); m = B.mat(matc("searock")); mc = B.mat(matc("coral"))
    rk = rock_mass(B, (0, 0, 0), (6.2, 5.4), 2.7, m, W1, rnd, sub=2, amp=0.24, facet=False, flat=0.1)
    for v in {v for f in rk for v in f.verts}: k = 0.5 + 0.9 * noise.noise(v.co * 0.45); tint(B, v, (1.0 + 0.45 * k, 1.0 - 0.12 * k, 1.0 - 0.05 * k))      # pink algae in patches
    def branch(p, d, L, r, dep, col):
        d = d.normalized(); q = p + d * L; q2 = (p + q) / 2 + Vector((rnd.uniform(-0.2, 0.2), rnd.uniform(-0.2, 0.2), 0.1))
        fs, rg = tube(B, [p, q2, q] + ([] if dep else [q + d * r * 0.8]), [r, r * 0.86, r * 0.76] + ([] if dep else [r * 0.35]), mc, col, seg=5, ulen=6.0, caps=dep == 0)
        for ring in rg[2:]:
            for v in ring: tint(B, v, (1.22, 1.22, 1.22) if dep else (1.5, 1.45, 1.4))
        if dep:
            a0 = rnd.uniform(0, TAU)
            for k in range(2 if dep > 1 else 2):
                a = a0 + k * math.pi + rnd.uniform(-0.4, 0.4); branch(q, d + Vector((math.cos(a), math.sin(a), 0.25)) * 0.62, L * 0.78, r * 0.74, dep - 1, col)
    PK, OR, VI = (0.94, 0.44, 0.42, 1), (0.98, 0.62, 0.30, 1), (0.66, 0.46, 0.78, 1)
    branch(Vector((-2.2, 0.8, 2.0)), Vector((-0.25, 0.0, 1)), 2.7, 0.95, 2, PK)
    branch(Vector((2.4, 1.2, 2.0)), Vector((0.3, 0.1, 1)), 2.4, 0.85, 2, OR)
    branch(Vector((3.6, -2.2, 1.3)), Vector((0.35, -0.35, 1)), 1.8, 0.66, 1, VI)
    branch(Vector((-4.2, -2.2, 1.1)), Vector((-0.35, -0.3, 1)), 1.7, 0.62, 1, OR)
    branch(Vector((0.4, 2.8, 1.8)), Vector((0.0, 0.3, 1)), 2.0, 0.6, 1, VI)
    ball(B, (0.4, -2.6, 2.4), 1.75, mc, (0.92, 0.80, 0.46, 1), sub=2, sq=0.72)                  # a brain coral, a tube sponge trio
    for k, (x, y, h) in enumerate(((-1.6, -4.2, 1.6), (-0.7, -4.7, 1.1), (-2.3, -4.9, 0.9))):
        lathe(B, [(0.42, 0), (0.5, h), (0.36, h + 0.05), (0.26, h - 0.4)], 7, mc, VI if k != 1 else PK, Matrix.Translation(Vector((x, y, 0.9))), caps=(False, True))
    fit(B, (-7.52, 0, -6.67), (7.07, 9.1, 6.06)); B.finish("lib_coral_rock", ao=0.4, reach=3.0, rays=0.5)

@model
def lib_net_rack():
    rnd = random.Random(SEEDC + 24); B = Builder(); mw = B.mat(matc("wood")); mr = B.mat(matc("rope"))
    for x in (-9.8, 9.8):
        tube(B, [(x, 0.0, -0.5), (x + 0.12, 0, 6), (x, 0, 14.4)], [0.72, 0.62, 0.55], mw, W9, seg=7, ulen=16)
        tube(B, [(x, 1.3, 0.0), (x, 0.1, 9.6)], 0.38, mw, G7, seg=5, ulen=16)                    # a raking strut
        for z in (9.4, 13.5): lathe(B, [(0.78, 0), (0.86, 0.25), (0.78, 0.5)], 7, mr, W1, Matrix.Translation(Vector((x, 0, z))), caps=(False, False), tile=6)
    tube(B, [(-11, 0, 14.0), (0, -0.05, 13.75), (11, 0, 14.05)], [0.55, 0.5, 0.48], mw, W1, seg=7, ulen=16)
    tube(B, [(-10.4, 0.1, 4.0), (10.4, 0.1, 3.8)], 0.34, mw, W9, seg=5, ulen=16)
    top = lambda x: 13.35 - 0.35 * math.cos(x * 0.9)
    bot = lambda x: 2.6 + 1.5 * math.cos((x + 1.5) * 0.36) - 0.8 * math.cos(x * 0.13)
    def at(u, v):                                                     # the hung net: gathered at the bar, bellied, a sagging foot
        x = -8.9 + 17.8 * u; z = top(x) + (bot(x) - top(x)) * v
        return Vector((x + 0.35 * math.sin(v * 5 + u * 9) * v, -0.55 - 0.45 * math.sin(v * math.pi) - 0.25 * math.sin(u * 14) * v, z))
    N, R, w = 15, 7, 0.17; GR = (0.50, 0.66, 0.54, 1)
    for s in (0, 1):
        for i in range(-R, N):                                        # diagonals both ways: a real mesh with holes (one ribbon a strand)
            st = [(i + j if s == 0 else N - 1 - i - j, j) for j in range(R + 1)]; P = [at(a / (N - 1), j / R) for a, j in st if 0 <= a <= N - 1]
            if len(P) < 2: continue
            vs = []
            for k, p in enumerate(P):
                t = (P[min(len(P) - 1, k + 1)] - P[max(0, k - 1)]).cross(Vector((0, 1, 0))).normalized() * w; vs.append((B.bm.verts.new(p - t), B.bm.verts.new(p + t)))
            for k in range(len(P) - 1):
                f = B.bm.faces.new((vs[k][0], vs[k + 1][0], vs[k + 1][1], vs[k][1])); f.material_index = mr; B.facecol[f] = GR; f.smooth = True
                for l, uv in zip(f.loops, ((k * 0.4, 0), (k * 0.4 + 0.4, 0), (k * 0.4 + 0.4, 0.2), (k * 0.4, 0.2))): l[B.uv].uv = uv
    for v0, r in ((0.0, 0.24), (1.0, 0.26)): tube(B, [at(k / 10, v0) for k in range(11)], r, mr, W1, seg=4, ulen=6)
    for k in range(7):                                                # cork floats on the head rope, two weights and a glass ball at the foot
        p = at((k + 0.5) / 7, 0.0); lathe(B, [(0.34, -0.5), (0.54, 0.0), (0.34, 0.5)], 5, mw, (1.25, 0.72, 0.42, 1) if k % 3 else (1.3, 1.2, 1.0, 1), frame(p, (1, 0, 0)))
    ball(B, at(0.3, 1.0) + Vector((0, 0.1, -0.5)), 0.72, mr, (0.36, 0.72, 0.70, 1), sub=1)
    fit(B, (-11, -0.5, -1.37), (11, 15, 0.6)); B.finish("lib_net_rack", ao=0.25, reach=3.0, rays=0.4)

@model
def lib_cr_gauge_panel():
    B = Builder(); m = B.mat(matc("steel")); md = B.mat(matc("dial")); BODY = (0.44, 0.50, 0.54, 1); DK = (0.24, 0.26, 0.29, 1)
    for x in (-8, 8):
        slab(B, (x, 0, 6.6), (1.9, 1.9, 13), m, DK, bev=0.3, segs=1); slab(B, (x, 0, 0.35), (4.2, 3.0, 0.7), m, DK, bev=0.2, segs=1)
    slab(B, (0, 0, 17.8), (22, 2.6, 16.4), m, BODY, bev=0.6, segs=1)
    B.box((0, -1.25, 19.6), (19.8, 0.5, 11.4), DK, m)
    for j in range(2):
        for i in range(3):
            c = (-6.4 + i * 6.4, -1.5, 22.3 - j * 5.6); big = 2.45
            lathe(B, [(big, 0), (big * 0.94, 0.85), (big * 0.82, 0.45)], 12, m, BRASS if j == 0 else STEEL, frame(c, (0, -1, 0)), caps=(False, False))
            f = face_disc(B, (c[0], c[1] - 0.45, c[2]), big * 0.84, md, W1, 12)
            rot = (0.0, 0.8, -1.3, 0.5, -0.6, 1.2)[j * 3 + i]
            tri_fan(B, [(c[0] + math.sin(rot) * 1.5, c[1] - 0.6, c[2] + math.cos(rot) * 1.5), (c[0] - math.cos(rot) * 0.16, c[1] - 0.6, c[2] + math.sin(rot) * 0.16), (c[0] + math.cos(rot) * 0.16, c[1] - 0.6, c[2] - math.sin(rot) * 0.16)], m, DK)
    slab(B, (0, -2.0, 11.9), (20.6, 2.6, 2.6), m, BODY, bev=0.4, segs=1)                       # the lever desk
    cols = (hx("#D8B040"), hx("#B83A30"), hx("#D8B040"), hx("#B83A30"), hx("#3E9A58"))
    for k, c in enumerate(cols):
        x = -8 + k * 4; t = (0.5, 0.2, 0.75, 0.4, 0.1)[k]
        B.box((x, -3.3, 12.2), (0.9, 0.12, 2.0), DK, m)
        e = (x, -3.4 - 1.5, 12.0 + t * 1.6 - 0.3); tube(B, [(x, -3.2, 12.0), e], 0.2, m, STEEL, seg=4, caps=False); ball(B, e, 0.6, m, c, sub=1)
    for k in range(5): lathe(B, [(0.42, 0), (0.3, 0.4)], 6, m, (hx("#5AD07A"), hx("#5AD07A"), hx("#E8B040"), hx("#5AD07A"), hx("#D04038"))[k], frame((-6.4 + k * 3.2, -1.45, 14.6), (0, -1, 0)))
    for x, r in ((-4.0, 0.55), (-2.4, 0.4), (4.6, 0.55)): tube(B, [(x, 0.3, 0.0), (x, 0.3, 9.8)], r, m, (0.62, 0.36, 0.24, 1), seg=7)     # conduits to the deck
    fit(B, (-11, 0, -1.5), (11, 26, 5.2)); B.finish("lib_cr_gauge_panel", ao=0.35, reach=4.0)

@model
def lib_gym_emblem():
    B = Builder(); ms = B.mat(matc("lime")); m = B.mat(matc("steel")); BR, TE = (0.86, 0.64, 0.30, 1), (0.18, 0.46, 0.56, 1)
    slab(B, (0, 0.15, 0), (17, 1.5, 17), ms, W1, bev=0.45, segs=2)
    M = frame((0, -0.55, 0), (0, -1, 0))
    lathe(B, [(8.0, 0), (7.8, 0.6), (6.9, 0.8), (6.4, 0.3)], 24, m, BR, M, caps=(False, False))
    lathe(B, [(6.45, 0.28), (0.0, 0.5)], 24, m, TE, M, caps=(False, False), smooth=True)
    for k in range(8):                                                # the sunburst of Orre: eight ridged rays round a domed boss
        a = k / 8 * TAU + math.pi / 8 * 0; L = 5.7 if k % 2 == 0 else 4.3; w = 0.30
        tip = M @ Vector((math.cos(a) * L, math.sin(a) * L, 0.36)); c0 = M @ Vector((math.cos(a) * 1.5, math.sin(a) * 1.5, 1.05))
        for s in (-1, 1):
            b = M @ Vector((math.cos(a + s * w) * 2.3, math.sin(a + s * w) * 2.3, 0.38)); tri_fan(B, [c0, b, tip] if s < 0 else [b, c0, tip], m, BR if s < 0 else (0.62, 0.44, 0.20, 1))
    lathe(B, [(1.9, 0.4), (1.8, 0.95), (1.1, 1.25), (0.0, 1.35)], 14, m, BR, M, caps=(False, False))
    for k in range(8):
        a = (k + 0.5) / 8 * TAU; lathe(B, [(0.32, 0), (0.16, 0.22)], 6, m, (0.95, 0.78, 0.46, 1), frame((math.cos(a) * 7.3, -1.3, math.sin(a) * 7.3), (0, -1, 0)))
    for x in (-1, 1):
        for z in (-1, 1): lathe(B, [(0.6, 0), (0.55, 0.3), (0.25, 0.45)], 8, m, STEEL, frame((x * 6.65, -0.55, z * 6.65), (0, -1, 0)))   # (clear of the plate's corners: the baked shade there is the plate's)
    fit(B, (-8.5, -8.5, -0.9), (8.5, 8.5, 1.5)); B.finish("lib_gym_emblem", ao=0.2, reach=2.5, ground=False)

@model
def lib_scope_small():
    B = Builder(); m = B.mat(matc("steel")); mw = B.mat(matc("wood")); WH, DK = (0.93, 0.92, 0.88, 1), (0.22, 0.24, 0.28, 1)
    hub = Vector((0.2, 0.4, 13.2))
    for k, a in enumerate((-2.0, 0.35, 2.25)):                        # a real tripod: three jointed legs meeting under the head
        foot = Vector((0.2 + math.cos(a) * 4.4, 0.4 + math.sin(a) * 5.0, 0)); hip = hub + Vector((math.cos(a) * 0.9, math.sin(a) * 0.9, -0.2)); mid = hip.lerp(foot, 0.55)
        for s in (-0.34, 0.34):
            o = Vector((-math.sin(a) * s, math.cos(a) * s, 0)); tube(B, [hip + o, mid + o], 0.24, mw, W1, seg=5, ulen=10)
        tube(B, [hip.lerp(foot, 0.45), foot + Vector((0, 0, 0.35))], [0.3, 0.24], mw, W9, seg=5, ulen=10); tube(B, [foot + Vector((0, 0, 0.5)), foot], [0.3, 0.12], m, DK, seg=5)
        lathe(B, [(0.55, -0.35), (0.55, 0.35)], 6, m, BRASS, frame(mid, foot - hip))
        tube(B, [Vector((0.2, 0.4, 6.4)), hip.lerp(foot, 0.52)], 0.12, m, STEEL, seg=4)
    lathe(B, [(0.5, 6.0), (0.5, 6.7)], 7, m, BRASS, Matrix.Translation(Vector((0.2, 0.4, 0)))); lathe(B, [(1.3, 12.6), (1.45, 13.2), (0.7, 13.9), (0.7, 15.0)], 10, m, DK, Matrix.Translation(Vector((0.2, 0.4, 0))))
    for s in (-1, 1): B.box((0.2 + s * 1.55, 0.7, 16.0), (0.4, 1.3, 3.0), DK, m)
    a, b = Vector((0.2, -5.6, 12.2)), Vector((0.2, 9.2, 22.4)); d = b - a; L = d.length; M = frame(a, d)
    lathe(B, [(0.55, 0), (0.62, 1.1), (0.45, 1.3), (0.45, 2.4), (0.95, 2.6), (1.0, 4.4), (1.25, 4.7), (1.25, L - 3.3), (1.62, L - 2.9), (1.62, L), (1.4, L - 0.02), (1.4, L - 0.6)], 11, m, WH, M, caps=(True, False))
    for z0, z1, r in ((0, 1.1, 0.7), (4.6, 5.4, 1.42), (L - 3.8, L - 3.1, 1.46), (L - 0.7, L + 0.02, 1.72)): lathe(B, [(r, z0), (r, z1)], 11, m, BRASS, M, caps=(z0 == 0, False))
    lathe(B, [(1.4, L - 0.55), (0.0, L - 0.35)], 11, m, (0.30, 0.52, 0.68, 1), M, caps=(False, False))
    F = frame(a + (M.to_3x3() @ Vector((0, 1.95, 5.4))), d); lathe(B, [(0.3, 0), (0.42, 0.3), (0.38, 3.4), (0.52, 3.6), (0.52, 4.3)], 8, m, DK, F)     # the finder
    for z in (6.4, 8.6): tube(B, [M @ Vector((0, 1.1, z)), M @ Vector((0, 1.7, z))], 0.18, m, BRASS, seg=4)
    lathe(B, [(0.5, 0), (0.5, 0.7)], 8, m, BRASS, frame((1.8, 0.7, 16.4), (1, 0, 0))); tube(B, [(0.8, -3.2, 13.6), (1.9, -3.2, 13.6)], [0.3, 0.42], m, BRASS, seg=7)
    tube(B, [(0.2, 0.9, 15), (0.2, 3.2, 12.6), (0.2, 4.0, 11.8)], 0.2, m, STEEL, seg=5); lathe(B, [(0.8, 0), (0.8, 1.0)], 8, m, DK, frame((0.2, 3.7, 12.1), (0, 0.7, -0.7)))
    fit(B, (-3.51, -0.34, -10.35), (4.43, 24.67, 6.03)); B.finish("lib_scope_small", ao=0.3, reach=3.0, rays=0.45)

@model
def lib_cactus_barrel():
    rnd = random.Random(SEEDC + 25); B = Builder(); m = B.mat(matc("cactus")); ms = B.mat(matc("sandst"))
    def barrel(x, y, r, h, tone):
        ribs = 10 if r > 3 else 8; seg = ribs * 2; prof = [(0.80, 0), (0.97, 0.20), (1.0, 0.45), (0.90, 0.72), (0.62, 0.92), (0.20, 0.96)]
        a0 = rnd.uniform(0, 1); fs, rg = lathe(B, [(q * r, z * h) for q, z in prof], seg, m, tone, Matrix.Translation(Vector((x, y, 0))) @ Matrix.Rotation(rnd.uniform(-0.08, 0.08), 4, "X"), rf=lambda k, i: 1.0 if k % 2 == 0 else 0.84, a0=a0, caps=(False, True))
        for f in fs:                                                  # one rib crest of the map per rib
            for l in f.loops: l[B.uv].uv = (l[B.uv].uv.x * 0 + (math.atan2(l.vert.co.y - y, l.vert.co.x - x) - a0) / TAU * ribs / 8 + 0.0, l.vert.co.z / 9)
        for f in fs:
            us = [l[B.uv].uv.x for l in f.loops]
            if max(us) - min(us) > 0.7:
                for l in f.loops:
                    if l[B.uv].uv.x < 0: l[B.uv].uv.x += ribs / 8
        for i, ring in enumerate(rg):
            for k, v in enumerate(ring): tint(B, v, ((1.25, 1.22, 0.95) if k % 2 == 0 else (0.62, 0.66, 0.62)) if i < 5 else (1.5, 1.35, 0.9))
        return Vector((x, y, h * 0.96))
    def flower(p, a, r, col):
        p = p + Vector((math.cos(a) * r, math.sin(a) * r, -r * 0.22))
        for lay, (n, ln, up) in enumerate(((6, 0.95, 0.35), (5, 0.62, 0.62))):
            for k in range(n):
                b = k / n * TAU + lay * 0.5; o = Vector((math.cos(b), math.sin(b), 0)); t = Vector((-math.sin(b), math.cos(b), 0))
                f = tri_fan(B, [p, p + o * ln * 0.6 - t * ln * 0.32 + Vector((0, 0, up * 0.7)), p + o * ln + Vector((0, 0, up)), p + o * ln * 0.6 + t * ln * 0.32 + Vector((0, 0, up * 0.7))], ms, col if lay == 0 else tuple(min(1.6, c * 1.35) for c in col[:3]) + (1,))
        B.box(p + Vector((0, 0, 0.4)), (0.36, 0.36, 0.3), (1.3, 1.1, 0.35, 1), ms, rot=0.7)
    PK, YE = (1.25, 0.42, 0.46, 1), (1.25, 0.92, 0.30, 1)
    t = barrel(-1.7, 0.2, 4.1, 6.9, W1); [flower(t, a, 1.5, PK) for a in (0.4, 1.9, 3.4, 5.0)]
    t = barrel(4.8, -1.2, 2.7, 4.3, W9); [flower(t, a, 1.0, PK) for a in (0.2, 2.4, 4.4)]
    t = barrel(2.3, 2.6, 1.7, 2.6, W1); flower(t, 1, 0.2, YE)
    for k in range(6): a = k * 1.1 + 3.4; rock_mass(B, (0.8 + math.cos(a) * 5.4, math.sin(a) * 3.2, -0.1), (rnd.uniform(0.6, 1.2), rnd.uniform(0.5, 0.9)), rnd.uniform(0.5, 0.8), ms, W9, rnd, sub=1, amp=0.25)
    fit(B, (-5.98, 0, -4.33), (7.69, 7.47, 3.68)); B.finish("lib_cactus_barrel", ao=0.42, reach=3.0, rays=0.5)

@model
def lib_fallen_log():
    rnd = random.Random(SEEDC + 26); B = Builder(); mb = B.mat(matc("bark")); mr = B.mat(matc("rings")); N = 13; S = 12
    pts = [(-13.6 + 27.6 * i / (N - 1), 0.25 * math.sin(i * 0.7), 2.45 + 0.12 * math.sin(i * 1.3)) for i in range(N)]
    fs, rg = tube(B, pts, [2.45 - 0.35 * i / (N - 1) for i in range(N)], mb, (1.0, 0.90, 0.82, 1), seg=S, ulen=9, caps=False, nv=1, swap=True)
    for i, ring in enumerate(rg):
        for k, v in enumerate(ring):
            c = Vector(pts[i]); v.co = c + (v.co - c) * (1 + 0.10 * noise.noise(Vector((i * 0.8, k * 0.9, 3))) + (0.10 if i == 0 else 0))
            if (k + i // 3) % 2 and 0 < i < N - 1: v.co = c + (v.co - c) * 0.90; tint(B, v, (0.62, 0.60, 0.58))     # deep furrows in the bark
            if v.co.z < 0: v.co.z = 0
    for i, s, R in ((0, -1, 2.45), (N - 1, 1, 2.10)):                # both ends sawn: a round collar of pale bare wood past the bark, the year rings on its face
        c = Vector(pts[i]); M = frame(c, (s, 0, 0)); SAP = (1.0, 0.94, 0.80, 1)
        lathe(B, [(R * 1.07, -0.5), (R * 1.09, 0.1), (R * 0.93, 0.16)], 16, mb, (0.70, 0.62, 0.56, 1), M, caps=(False, False))      # the thick lip of the bark
        fc, _ = lathe(B, [(R * 0.93, 0.1), (R * 0.93, 1.25), (R * 0.86, 1.4)], 16, mr, SAP, M, caps=(False, False))
        for f in fc:
            for l in f.loops: l[B.uv].uv = (0.5 + 0.55 * (l[B.uv].uv.x % 1.0 - 0.5), 0.62)                                     # (plain sapwood: one ring of the map)
        face_disc(B, c + Vector((s * 1.4, 0, 0)), R * 0.87, mr, W1, 16, out=(s, 0, 0))
    B.bm.normal_update(); moss(B, fs, 0.30, 7.0, col=(0.52, 0.94, 0.34))
    for x, a, L in ((-7.5, 0.7, 0.9), (1.5, -1.0, 0.7), (8.2, 0.9, 1.1)):       # snapped branch stubs
        d = Vector((0.35, math.sin(a), math.cos(a))); p = Vector((x, 0, 2.4)); tube(B, [p + d * 1.6, p + d * (2.0 + L * 0.5), p + d * (1.9 + L)], [0.75, 0.5, 0.34], mb, W1, seg=6, ulen=12);
    for x, z, r in ((-10.4, 2.9, 1.0), (-9.3, 2.1, 0.8), (-10.9, 1.9, 0.62), (4.0, 2.6, 0.9), (5.0, 1.9, 0.7)):                             # shelf fungus on the near side
        lathe(B, [(r * 0.5, -0.16), (r, 0.0), (r * 0.7, 0.2), (0.0, 0.3)], 9, mr, (1.0, 0.72, 0.46, 1), Matrix.Translation(Vector((x, -2.15, z))), caps=(False, False), sy=0.75)
    for k in range(3): x = 10.4 + k * 0.8; y = 2.5 + 0.3 * (k % 2); lathe(B, [(0.16, 0), (0.14, 0.7 + 0.2 * k), (0.62, 0.75 + 0.2 * k), (0.4, 1.1 + 0.2 * k), (0, 1.25 + 0.2 * k)], 8, mr, (1.0, 0.50, 0.34, 1), Matrix.Translation(Vector((x, -y, 0))), caps=(False, False))
    fit(B, (-14, -0.2, -2.6), (15.5, 5.32, 2.6)); B.finish("lib_fallen_log", ao=0.42, reach=4.0)

@model
def lib_campfire():
    rnd = random.Random(SEEDC + 27); B = Builder(); mf = B.mat(material("fire")); ms = B.mat(matc("rock")); mb = B.mat(matc("bark")); mr = B.mat(matc("rings"))
    # ("fire" stays the FIRST part and holds only the flame: fx/FlameFx leaves that part out and burns its own flame there)
    for k in range(11):
        a = k / 11 * TAU + rnd.uniform(-0.08, 0.08); s = rnd.uniform(1.25, 1.75)
        fs = rock_mass(B, (math.cos(a) * 5.2, math.sin(a) * 5.2, -0.1), (s, s * rnd.uniform(0.8, 1.1)), rnd.uniform(1.2, 1.7), ms, W1 if k % 3 else W9, rnd, sub=1, amp=0.2, facet=False)
        for v in {v for f in fs for v in f.verts}:                     # sooty on the fire's side
            k2 = max(0.0, min(1.0, (5.0 - math.hypot(v.co.x, v.co.y)) / 1.6)); tint(B, v, (1 - 0.66 * k2, 1 - 0.70 * k2, 1 - 0.72 * k2))
    lathe(B, [(4.7, 0.05), (3.2, 0.45), (1.4, 0.8), (0, 0.9)], 14, ms, (0.40, 0.37, 0.35, 1), caps=(False, False), rf=lambda k, i: 1 + 0.08 * math.sin(k * 2.3))
    for k in range(6):
        a = rnd.uniform(0, TAU); q = rnd.uniform(1.2, 2.9); rock_mass(B, (math.cos(a) * q, math.sin(a) * q, 0.5), (0.42, 0.36), 0.42, mr, (2.6, 1.0, 0.3, 1) if k % 3 else (2.6, 1.9, 0.7, 1), rnd, sub=1, amp=0.3)
    for k in range(5):                                                # split logs leaning in, charred where they meet
        a = k / 5 * TAU + 0.35; p = Vector((math.cos(a) * 4.0, math.sin(a) * 4.0, 0.7)); q = Vector((math.cos(a + 0.5) * 0.7, math.sin(a + 0.5) * 0.7, 4.6))
        fs, rg = tube(B, [p, p.lerp(q, 0.5), q], [0.62, 0.58, 0.46], mb, (1.4, 1.3, 1.15, 1), seg=6, ulen=10, swap=True)
        for v in rg[1]: tint(B, v, (0.55, 0.5, 0.48))
        for v in rg[2]: tint(B, v, (0.16, 0.14, 0.14))
    for (p, q) in (((-10.0, 1.6, 0.62), (-4.8, 5.4, 0.62)), ((-9.6, 3.2, 0.60), (-5.4, 7.0, 0.62)), ((-9.4, 2.9, 1.65), (-4.9, 6.0, 1.7))):     # the spare wood, stacked beside it
        fs, rg = tube(B, [p, q], 0.62, mb, (1.4, 1.3, 1.15, 1), seg=7, ulen=10, caps=False, swap=True)
        for ring in (rg[0][::-1], rg[-1]): cap(B, ring, mr, W1, 1.7)
    def tongue(x, y, r, h, lean, tw, hot):                            # flame: nested curling tongues, yellow at the heart, red at the tips
        fs, rg = lathe(B, [(r * 0.55, 0), (r, h * 0.20), (r * 0.80, h * 0.45), (r * 0.42, h * 0.74), (r * 0.03, h)], 6, mf, W1, Matrix.Translation(Vector((x, y, 0.8))), caps=(False, False), sy=0.8)
        for i, ring in enumerate(rg):
            t = i / 4
            for v in ring: v.co.x += lean[0] * t * t + 0.35 * math.sin(t * 4 + tw) * t; v.co.y += lean[1] * t * t
            c = (1.0, 0.90 - 0.10 * t, 0.50 - 0.20 * t) if hot else (1.0, 0.66 - 0.40 * t, 0.20 - 0.08 * t)
            for v in ring: tint(B, v, c)
    tongue(0, 0, 1.6, 6.9, (0.3, 0.2), 0, False); tongue(0.1, -0.5, 1.05, 4.4, (0.2, -0.3), 1, True)
    for k, (r, h) in enumerate(((0.95, 4.9), (0.85, 4.2), (0.9, 5.2), (0.7, 3.6))):
        a = k / 4 * TAU + 0.6; tongue(math.cos(a) * 1.35, math.sin(a) * 1.35, r, h, (math.cos(a) * 0.6, math.sin(a) * 0.6), k * 1.7, k % 2 == 1)
    fit(B, (-10.3, 0, -6.36), (6.51, 8.1, 10.29)); B.finish("lib_campfire", ao=0.3, reach=3.0, rays=0.4)

@model
def lib_rowboat():
    rnd = random.Random(SEEDC + 28); B = Builder(); m = B.mat(matc("wood")); mr = B.mat(matc("rope")); PAINT, INN = (0.50, 0.82, 0.86, 1), (1.18, 1.08, 0.96, 1)
    X = [-13.4, -11.0, -7.0, -2.0, 3.0, 7.5, 11.0, 13.2, 13.9]; Wd = [3.0, 4.1, 5.1, 5.6, 5.3, 4.3, 2.7, 1.0, 0.18]; H = [5.0, 4.7, 4.45, 4.35, 4.45, 4.8, 5.4, 6.1, 6.5]; K = [0.9, 0.45, 0.15, 0, 0, 0.12, 0.7, 2.0, 3.4]
    P = [(0.0, 0.0), (0.42, 0.04), (0.72, 0.20), (0.90, 0.48), (0.985, 0.74), (1.0, 1.0)]      # half a section: keel to gunwale
    def sect(i, inset, lift):
        hs = [(w * max(0.05, Wd[i] - inset), K[i] + lift + z * (H[i] - K[i] - lift)) for w, z in P]
        return [(-w, z) for w, z in hs[::-1]] + [(w, z) for w, z in hs[1:]]
    for inset, lift, flip in ((0, 0, False), (0.32, 0.45, True)):
        rows = [[B.bm.verts.new((X[i], y, z)) for y, z in sect(i, inset, lift)] for i in range(len(X))]
        for i in range(len(X) - 1):
            for k in range(10):
                q = (rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k]); q = q[::-1] if flip else q
                f = B.bm.faces.new(q); f.material_index = m; st = min(k, 9 - k)                 # strake 0 = the top one
                B.facecol[f] = (INN if st % 2 else (1.02, 0.94, 0.84, 1)) if flip else (PAINT if st == 0 else ((1.2, 1.15, 1.05, 1) if st == 1 else ((0.92, 0.86, 0.80, 1) if st % 2 else (0.74, 0.68, 0.62, 1))))
                for l in f.loops: l[B.uv].uv = (l.vert.co.x / 30, (k + (1 if l.vert in (rows[i][k + 1], rows[i + 1][k + 1]) else 0)) * 0.21 + (k % 2) * 0.37); f.smooth = True   # (each strake its own strip of the map: its colour stays its own)
        f = B.bm.faces.new(rows[0] if flip else rows[0][::-1]); B.tag([f], PAINT if not flip else INN, m, "side")
    for s in (-1, 1): tube(B, [(X[i], s * (Wd[i] - 0.12), H[i] + 0.05) for i in range(len(X))], 0.30, m, (0.62, 0.46, 0.34, 1), seg=5, ulen=30)      # rubbing strake
    B.box((-13.5, 0, 4.9), (0.7, 6.4, 0.7), (0.62, 0.46, 0.34, 1), m)
    for x, w, z in ((-9.6, 7.8, 3.3), (-1.0, 10.2, 3.1), (6.6, 8.2, 3.5)): B.box((x, 0, z), (2.2, w, 0.42), W1, m, uvs=0.7)                    # thwarts
    for x, i in ((-5.2, 2), (2.6, 4), (9.0, 5)):                       # ribs
        yz = sect(i, 0.45 if i != 5 else 1.0, 0.6); tube(B, [(x, y, z - 0.2) for y, z in yz[::2]], 0.24, m, (0.74, 0.62, 0.50, 1), seg=4, ulen=20, caps=False)
    tube(B, [(-13.6, 0, 0.6), (-6, 0, 0.0), (4, 0, 0.0), (10.5, 0, 0.3), (13.4, 0, 2.4), (14.0, 0, 6.9)], 0.30, m, (0.56, 0.44, 0.34, 1), seg=4, ulen=30)                # keel and stem
    for s in (-1, 1):                                                 # oars shipped across the thwarts, rowlocks
        a, b = Vector((-9.0, s * 1.8, 4.0)), Vector((9.6, s * 2.1, 4.35)); tube(B, [a, b], [0.26, 0.2], m, W1, seg=5, ulen=20); bl = b
        slab(B, bl + Vector((1.6, 0, 0.02)), (3.8, 1.25, 0.2), m, (1.2, 0.62, 0.48, 1), bev=0.09, segs=1)
        lathe(B, [(0.34, 0), (0.34, 0.6)], 6, m, STEEL_DK, Matrix.Translation(Vector((1.2, s * 5.35, 4.4))))
    tube(B, [(12.4, 0, 6.0), (11.2, 0.7, 4.6), (10.0, -0.6, 3.0), (9.2, 0.8, 2.4), (10.4, 1.1, 2.4), (10.8, -0.6, 2.5), (9.4, -1.0, 2.5)], 0.22, mr, W1, seg=5, ulen=4)   # the painter
    fit(B, (-14, 0, -5.85), (14, 7.14, 5.85)); B.finish("lib_rowboat", ao=0.35, reach=4.0, rays=0.5)

@model
def lib_fish_crates():
    rnd = random.Random(SEEDC + 29); B = Builder(); m = B.mat(matc("wood")); mf = B.mat(matc("scales")); ICE = (0.80, 0.92, 1.0, 1)
    def fill(M, w, d, z, n, seed):
        vs = [[B.bm.verts.new(M @ Vector(((i / 5 - 0.5) * w, (j / 3 - 0.5) * d, z + 0.45 * noise.noise(Vector((i * 0.9 + seed, j * 0.9, 1))) - (0.35 if i in (0, 5) or j in (0, 3) else 0)))) for j in range(4)] for i in range(6)]
        uvi = {v: (0.05 + rnd.uniform(0, 0.3), 0.03 + rnd.uniform(0, 0.1)) for r in vs for v in r}
        for i in range(5):
            for j in range(3):
                f = B.bm.faces.new((vs[i][j], vs[i + 1][j], vs[i + 1][j + 1], vs[i][j + 1])); f.material_index = mf; B.facecol[f] = ICE; f.smooth = True
                for l in f.loops: l[B.uv].uv = uvi[l.vert]
        for k in range(n):
            x = (k - (n - 1) / 2) * w / (n + 0.6); fish(B, M @ Matrix.Translation(Vector((x, rnd.uniform(-0.2, 0.2), z + 0.42))) @ Matrix.Rotation(math.pi / 2 + rnd.uniform(-0.3, 0.3) + (math.pi if k % 2 else 0), 4, "Z") @ Matrix.Rotation(rnd.uniform(-0.15, 0.15), 4, "Y"), rnd.uniform(4.6, 5.4), mf, rnd)
    fill(crate(B, (-4.0, 0.1, 0), (7.4, 6.0, 4.1), m, rot=0.02), 6.4, 5.0, 3.5, 0, 1)
    fill(crate(B, (4.0, -0.1, 0), (7.4, 6.0, 4.1), m, rot=-0.03), 6.4, 5.0, 3.5, 4, 2)
    fill(crate(B, (-2.6, 0.2, 4.15), (7.4, 6.0, 4.1), m, rot=0.07, tone=(1.1, 1.05, 0.98, 1)), 6.4, 5.0, 3.6, 4, 3)
    fit(B, (-7.8, 0, -3.5), (7.8, 9.1, 3.15)); B.finish("lib_fish_crates", ao=0.4, reach=3.0, rays=0.55)

@model
def lib_produce_crates():
    rnd = random.Random(SEEDC + 30); B = Builder(); m = B.mat(matc("wood")); OR, AP, GR, LE = (1.5, 0.78, 0.24, 1), (1.3, 0.34, 0.28, 1), (0.66, 1.15, 0.36, 1), (0.42, 0.80, 0.30, 1)
    B.box((0, -1.0, 0.45), (20, 7.0, 0.7), G7, m); B.box((0, 3.4, 1.0), (20, 1.0, 2.0), G7, m)        # a sloping rack
    for c in range(3):
        M = crate(B, (-6.6 + c * 6.6, -0.2, 1.05), (6.2, 7.6, 2.7), m, rot=rnd.uniform(-0.03, 0.03), tilt=0.16, slats=2, tone=(1.12, 1.05, 0.95, 1))
        B.box(M @ Vector((0, 0, 1.6)), (5.4, 6.8, 0.6), (0.30, 0.24, 0.18, 1), m)
        for i in range(3):
            for j in range(4 if c != 2 else 3):
                p = M @ Vector(((i - 1) * 1.8 + (0.35 if j % 2 else -0.2), (j - (1.5 if c != 2 else 1)) * (1.75 if c != 2 else 2.1), 2.35 + rnd.uniform(-0.1, 0.25)))
                if c == 0: ball(B, p, 0.98, m, tuple(x * rnd.uniform(0.88, 1.08) for x in OR[:3]) + (1,), sub=1)
                elif c == 1: ball(B, p, 0.95, m, tuple(x * rnd.uniform(0.85, 1.1) for x in (AP if rnd.random() < 0.7 else (1.1, 1.0, 0.32))[:3]) + (1,), sub=1, sq=0.92)
                else:                                                  # lettuces: a ball in a ruff of leaves
                    ball(B, p, 0.85, m, GR, sub=1, sq=0.9)
                    for k in range(4): a = k / 4 * TAU + i; o = Vector((math.cos(a), math.sin(a), 0)); t = Vector((-o.y, o.x, 0)); tri_fan(B, [p + o * 0.4 - Vector((0, 0, 0.5)), p + o * 1.25 - t * 0.55 + Vector((0, 0, 0.1)), p + o * 1.4 + Vector((0, 0, 0.45)), p + o * 1.25 + t * 0.55 + Vector((0, 0, 0.1))], m, LE)
    fit(B, (-10, 0, -4.5), (10, 5.83, 4.5)); B.finish("lib_produce_crates", ao=0.35, reach=2.5, rays=0.5)

@model
def lib_standing_stone():
    rnd = random.Random(SEEDC + 31); B = Builder(); m = B.mat(matc("menhir")); LT, GO = (1.35, 1.30, 1.18, 1), (0.46, 0.44, 0.42, 1); S = 14
    # a tall leaning slab: a rounded-rectangle section lofted upward, shoulders worn, the crown chipped
    HT = [(-1.5, 1.12), (0, 1.10), (4, 1.02), (10, 1.0), (16, 0.98), (22, 0.93), (28, 0.86), (33, 0.74), (36, 0.55), (37.9, 0.28)]; rows = []
    for i, (z, w) in enumerate(HT):
        ring = []
        for k in range(S):
            a = k / S * TAU; c, s = math.cos(a), math.sin(a); e = 0.62
            x = math.copysign(abs(c) ** e, c) * 7.0 * w; y = math.copysign(abs(s) ** e, s) * 3.9 * (0.35 + 0.65 * w)
            n = 1 + 0.10 * noise.noise(Vector((c * 1.6, s * 1.6, z * 0.12))); front = s < -0.5 and 8 < z < 30
            ring.append(B.bm.verts.new((x * (n if not front else 1 + (n - 1) * 0.4) + z * 0.02, y * (n if not front else 1.0), z + (rnd.uniform(-0.6, 0.6) if i > 6 else 0))))
        rows.append(ring)
    fs = []
    for i in range(len(HT) - 1):
        for k in range(S): fs.append(B.bm.faces.new((rows[i][k], rows[i][(k + 1) % S], rows[i + 1][(k + 1) % S], rows[i + 1][k])))
    fs.append(B.bm.faces.new(rows[-1])); B.bm.normal_update(); B.tag(fs, W1, m, "side", 0.8)
    for f in fs: f.smooth = True
    moss(B, fs, 0.30, 9.0, col=(0.66, 0.84, 0.42)); lichen(B, fs, 5.0, col=(1.12, 1.08, 0.72), amount=0.24)
    yf = -4.02; cz = 20.0; M = frame((0.4, yf, cz), (0, -1, 0))                                     # the carved ring of leaves on its face
    lathe(B, [(4.55, -0.3), (4.4, 0.12), (4.15, 0.12), (4.0, -0.3)], 22, m, LT, M, caps=(False, False))      # the stem
    LV = [(k / 11 * TAU + (0.14 if sd else 0), sd) for k in range(11) for sd in (0, 1)]
    for a, inn in LV + [(None, k) for k in range(3)]:                # leaves springing out and in along it, a three-leaf sprig in the middle
        z = Vector((0, 0, 1))
        if a is None: g = math.pi / 2 + (inn - 1) * 0.95; bs = Vector((0, -1.6, 0)); tip = bs + Vector((math.cos(g), math.sin(g), 0)) * (3.4 if inn == 1 else 2.6)
        else: o = Vector((math.cos(a), math.sin(a), 0)); t = Vector((-o.y, o.x, 0)); bs = o * 4.25; tip = bs + (o * (-0.75 if inn else 0.85) + t).normalized() * 2.1
        ax = (tip - bs).normalized(); sd = Vector((-ax.y, ax.x, 0)) * 0.62; md = bs.lerp(tip, 0.42)
        for s in (-1, 1):
            q = [M @ v for v in (bs - z * 0.1, md + sd * s * 0.95 - z * 0.1, tip - z * 0.1, md + z * 0.5)]; tri_fan(B, q if s < 0 else q[::-1], m, LT if s < 0 else (0.90, 0.88, 0.80, 1))
    for z in (9.2, 11.0):
        for k in range(5): B.box((-3.6 + k * 1.9 + 0.3, yf + 0.02, z), (1.1 if (k + int(z)) % 3 else 0.5, 0.24, 0.8), GO, m)     # a worn line of marks under it
    for k in range(9):                                                # the stones that wedge it and the ring about its foot
        a = k / 9 * TAU + 0.2; q = 10.8 + rnd.uniform(-1.0, 1.6); fs2 = rock_mass(B, (math.cos(a) * q * 1.05, math.sin(a) * q * 0.86, -0.4), (rnd.uniform(1.3, 2.2), rnd.uniform(1.2, 1.8)), rnd.uniform(1.4, 2.6), m, W9 if k % 2 else W1, rnd, sub=1, amp=0.25, facet=False)
    for k in range(6): a = k / 6 * TAU + 0.5; rock_mass(B, (math.cos(a) * 7.0, math.sin(a) * 4.4, -0.8), (2.3, 1.7), 2.6, m, W9, rnd, sub=1, amp=0.3, facet=False)
    fit(B, (-14.42, -1.5, -11.58), (14.02, 37.96, 11.21)); B.finish("lib_standing_stone", ao=0.4, reach=6.0)

@model
def lib_bones():
    rnd = random.Random(SEEDC + 32); B = Builder(); m = B.mat(matc("bone")); DK = (0.20, 0.15, 0.11, 1)
    spine = [Vector((1.6 * math.sin(i * 0.33), -16 + i * 3.5, 5.6 + 2.4 * math.sin((i + 0.8) / 11.5 * math.pi) - 0.55 * max(0, i - 7) ** 2)) for i in range(11)]   # a great beast's back, half in the sand
    for i in range(10):
        a, b = spine[i], spine[i + 1]; r = 0.95 - 0.045 * i; M = frame(a, b - a); L = (b - a).length
        lathe(B, [(r, 0.2), (r * 0.62, L * 0.5), (r, L - 0.2)], 6, m, W1 if i % 2 else W9, M)
        p = a.lerp(b, 0.5); h = 2.5 - 0.18 * i; q = [p + Vector((0, -0.6, 0.4)), p + Vector((0, 0.7, 0.4)), p + Vector((0, 1.2, h)), p + Vector((0, 0.5, h))]
        for s in (-0.16, 0.16): tri_fan(B, [v + Vector((s, 0, 0)) for v in (q if s < 0 else q[::-1])], m, W9)
    for i in range(1, 8):                                             # the ribs sweep out and down into the sand
        p = spine[i].lerp(spine[i + 1], 0.45); k = 1.0 - 0.055 * abs(i - 3) ** 1.5
        for s in (-1, 1):
            if (i, s) in ((5, 1), (2, -1)): e = 3                      # two are snapped short
            else: e = 6
            pts = [p + Vector((s * x * k * 1.0, y, -z * k * p.z / 7.4)) for x, y, z in ((0.5, 0, 0), (4.4, 0.4, -0.6), (8.2, 1.0, 1.6), (9.3, 1.6, 4.8), (7.8, 2.0, 8.6))][:e]
            tube(B, pts, [0.60, 0.58, 0.52, 0.44, 0.24][:e], m, W1 if (i + s) % 2 else W9, seg=4, ulen=14, caps=e == 3)
    # the skull, forward of the ribs: a lofted snout, brow, sunken sockets, two horns, teeth
    st = [(-36.6, 0.9, 0.7, 2.2), (-34.0, 1.8, 1.5, 2.7), (-31.0, 2.3, 2.1, 3.2), (-28.0, 3.4, 3.0, 4.1), (-25.2, 3.7, 3.3, 4.5), (-22.8, 2.2, 2.1, 4.4)]; rows = []
    for y, w, h, z in st: rows.append([B.bm.verts.new((math.cos(k / 10 * TAU) * w, y, z + math.sin(k / 10 * TAU) * h * (1.0 if math.sin(k / 10 * TAU) > 0 else 0.7))) for k in range(10)])
    fs = [B.bm.faces.new((rows[i][k], rows[i + 1][k], rows[i + 1][(k + 1) % 10], rows[i][(k + 1) % 10])) for i in range(5) for k in range(10)] + [B.bm.faces.new(rows[0]), B.bm.faces.new(rows[-1][::-1])]; B.bm.normal_update()
    B.tag(fs, W1, m, "side")
    for f in fs: f.smooth = True
    for s in (-1, 1):
        face_disc(B, (s * 3.0, -27.9, 5.7), 1.15, m, DK, 8, out=(s * 0.8, -0.35, 0.45)); tube(B, [(s * 3.3, -29.6, 5.9), (s * 3.2, -28.2, 6.9), (s * 3.4, -26.4, 6.8)], [0.3, 0.5, 0.3], m, W1, seg=5, ulen=12)     # empty sockets under a brow ridge
        face_disc(B, (s * 0.75, -35.6, 3.3), 0.36, m, DK, 6, out=(s * 0.4, -0.7, 0.6))
        tube(B, [(s * 2.6, -24.6, 6.6), (s * 5.4, -23.6, 8.8), (s * 7.8, -25.4, 10.2), (s * 8.6, -28.6, 10.0), (s * 8.0, -31.0, 8.8)], [1.0, 0.86, 0.64, 0.40, 0.08], m, (0.86, 0.78, 0.66, 1), seg=6, ulen=12)
        for k in range(5): lathe(B, [(0.28, 0), (0.05, -1.0)], 4, m, W1, Matrix.Translation(Vector((s * (1.1 + 0.28 * k), -35.2 + k * 1.3, 1.9 + 0.12 * k))), caps=(False, False))
    tube(B, [(-6, -17, 1.0), (-9.4, -11, 1.0), (-11, -8.6, 0.9)], [0.7, 0.5, 0.8], m, W9, seg=6, ulen=14)                    # a loose leg bone
    for v in B.bm.verts:                                              # the skull lies on the ground (no sand patch: the bones also lie on rock and in caves)
        if v.co.y < -21: v.co.z -= 1.7 * min(1.0, (-21 - v.co.y) / 2)
    tube(B, [(0.4, -21.8, 2.7), (0.8, -19.4, 3.6), (1.0, -17.0, 5.0)], [0.9, 0.8, 0.85], m, W9, seg=6, ulen=14)
    fit(B, (-12.13, -2.11, -21.5), (13.49, 11.7, 38)); B.finish("lib_bones", ao=0.25, reach=2.5, rays=0.25, bounce=0.16)

@model
def lib_gym_sign():
    rnd = random.Random(SEEDC + 33); B = Builder(); mw = B.mat(matc("wood")); mg = B.mat(matc("gymboard")); m = B.mat(matc("steel")); ms = m; BR = (0.86, 0.64, 0.30, 1)
    for x in (-8.6, 8.6):
        slab(B, (x, 0.55, 8.6), (1.5, 1.2, 16.4), mw, G7, bev=0.22, segs=1); slab(B, (x, 0, 0.8), (3.2, 1.6, 1.6), ms, (0.82, 0.76, 0.64, 1), bev=0.3, segs=1, jit=0.06, rnd=rnd); lathe(B, [(0.95, 0), (1.05, 0.3), (0.55, 0.9), (0, 1.2)], 8, m, BR, Matrix.Translation(Vector((x, 0, 16.6))), caps=(False, False))
        for z in (8.0, 15.4): B.box((x, 0.6, z), (1.8, 1.4, 0.5), STEEL_DK, m)
    slab(B, (0, 0, 11.6), (22, 0.9, 10.2), mw, W9, bev=0.25, segs=1)
    f = B.quad([(-10.2, -0.62, 7.3), (10.2, -0.62, 7.3), (10.2, -0.62, 15.9), (-10.2, -0.62, 15.9)], W1, mg, uvs=[(0, 0), (1, 0), (1, 1), (0, 1)])
    for (c, s) in (((0, -0.62, 16.2), (21.6, 0.7, 0.8)), ((0, -0.62, 7.0), (21.6, 0.7, 0.8)), ((-10.4, -0.62, 11.6), (0.8, 0.7, 9.4)), ((10.4, -0.62, 11.6), (0.8, 0.7, 9.4))): slab(B, c, s, m, BR, bev=0.2, segs=1)
    M = frame((-6.6, -0.66, 11.6), (0, -1, 0)); lathe(B, [(2.75, 0), (2.7, 0.35), (2.2, 0.15)], 14, m, BR, M, caps=(False, False)); lathe(B, [(2.25, 0.12), (0, 0.2)], 14, m, (0.92, 0.88, 0.76, 1), M, caps=(False, False))
    for k in range(8):
        a = k / 8 * TAU; L = 1.95 if k % 2 == 0 else 1.45; c0, tip = M @ Vector((0, 0, 0.62)), M @ Vector((math.cos(a) * L, math.sin(a) * L, 0.18))
        for s in (-1, 1): b = M @ Vector((math.cos(a + s * 0.39) * 0.8, math.sin(a + s * 0.39) * 0.8, 0.2)); tri_fan(B, [c0, b, tip] if s < 0 else [b, c0, tip], m, (0.80, 0.36, 0.22, 1) if s < 0 else (0.58, 0.24, 0.16, 1))
    for x in (-5, 5):                                                 # two hooded lamps over the board
        tube(B, [(x, 0.2, 16.6), (x, 0.1, 17.9), (x, -0.9, 18.2)], 0.17, m, STEEL_DK, seg=5); lathe(B, [(0.25, 0), (0.8, 0.8), (0.74, 0.8), (0.0, 0.5)], 9, m, STEEL_DK, frame((x, -0.8, 18.2), (0, -0.55, -0.8)), caps=(False, False))
    fit(B, (-11, 0, -0.8), (11, 18.5, 1.7)); B.finish("lib_gym_sign", ao=0.3, reach=3.0, rays=0.5)

@model
def lib_badge_plinth():
    rnd = random.Random(SEEDC + 34); B = Builder(); ms = B.mat(matc("lime")); m = B.mat(matc("steel")); BR, TE = (0.86, 0.64, 0.30, 1), (0.18, 0.46, 0.56, 1)
    slab(B, (0, 0, 0.8), (16, 16, 1.6), ms, W1, bev=0.4, segs=2, jit=0.08, rnd=rnd); slab(B, (0, 0, 2.1), (13.6, 13.6, 1.1), ms, W9, bev=0.35, segs=2)
    slab(B, (0, 0, 4.9), (11, 11, 5.0), ms, W1, bev=0.3, segs=1); slab(B, (0, 0, 7.7), (13, 13, 0.9), ms, W1, bev=0.35, segs=2)
    for k in range(4):                                                # a sunk panel with a bronze star on each side
        R = Matrix.Rotation(k * math.pi / 2, 4, "Z")
        for (c, s) in (((0, -5.62, 6.75), (8.6, 0.35, 0.5)), ((0, -5.62, 3.1), (8.6, 0.35, 0.5)), ((-4.2, -5.62, 4.9), (0.5, 0.35, 3.3)), ((4.2, -5.62, 4.9), (0.5, 0.35, 3.3))): slab(B, c, s, ms, W9, bev=0.0, M=R)
        M = R @ frame((0, -5.52, 4.9), (0, -1, 0)); c0 = M @ Vector((0, 0, 0.45))
        ps = [M @ Vector((math.cos(j / 8 * TAU) * (1.5 if j % 2 == 0 else 0.6), math.sin(j / 8 * TAU) * (1.5 if j % 2 == 0 else 0.6), 0.02)) for j in range(8)]
        for j in range(8): tri_fan(B, [ps[j], ps[(j + 1) % 8], c0], m, BR if j % 2 else (0.64, 0.46, 0.22, 1))
    lathe(B, [(5.6, 8.1), (5.7, 8.7), (5.2, 9.2), (4.7, 9.35), (4.5, 9.1)], 24, m, BR, caps=(False, False)); lathe(B, [(4.55, 9.1), (2.6, 9.3)], 24, m, TE, caps=(False, False))
    for k in range(8):
        a = (k + 0.5) / 8 * TAU; o = Vector((math.cos(a), math.sin(a), 0)); t = Vector((-o.y, o.x, 0)); b = Vector((0, 0, 9.24))
        for s in (-1, 1): q = [b + o * 2.7, b + o * 3.5 + t * s * 0.5, b + o * 4.4, b + o * 3.5 + Vector((0, 0, 0.3))]; tri_fan(B, q if s > 0 else q[::-1], m, BR)
    lathe(B, [(2.7, 9.2), (2.7, 9.9), (2.2, 10.4), (1.9, 10.4), (1.7, 10.2), (0.9, 10.6), (0, 11.1)], 18, m, (0.96, 0.76, 0.38, 1), caps=(False, False))
    fit(B, (-8, 0, -8), (8, 11.1, 8)); B.finish("lib_badge_plinth", ao=0.42, reach=4.0)

@model
def lib_vent_valve():
    B = Builder(); m = B.mat(matc("steel")); md = B.mat(matc("dial")); BL, DK, RD, CU = (0.42, 0.50, 0.56, 1), (0.24, 0.27, 0.30, 1), (0.80, 0.22, 0.18, 1), (0.74, 0.48, 0.32, 1)
    B.box((0, 0.4, 0.6), (13.2, 7.6, 1.2), DK, m)
    def pipe(x, y, r, prof, col): lathe(B, [(r * q, z) for q, z in prof], 12, m, col, Matrix.Translation(Vector((x, y, 0))))
    pipe(1.0, 0.8, 2.3, ((1, 1.2), (1, 31.8), (0.86, 33.0), (1.36, 33.5), (1.3, 34.6), (0.3, 36.0)), BL)       # the riser with its rain cap
    pipe(-4.2, 1.4, 1.35, ((1, 1.2), (1, 26.8), (0.7, 27.6)), CU)
    for (x, y, r, zs) in ((1.0, 0.8, 2.3, (2.0, 9.4, 21.6, 30.0)), (-4.2, 1.4, 1.35, (2.0, 20.6))):                                      # bolted flanges
        for z in zs:
            lathe(B, [(r * 1.42, z), (r * 1.42, z + 0.9)], 11, m, DK, Matrix.Translation(Vector((x, y, 0))))
            for k in range(3 if z in (9.4, 21.6) else 0): a = -math.pi / 2 + (k - 1) * 0.9; B.box((x + math.cos(a) * r * 1.22, y + math.sin(a) * r * 1.22, z + 1.05), (0.44, 0.44, 0.34), STEEL, m, rot=a)       # (the near half's bolts)
    tube(B, [(-4.2, 1.4, 24.0), (-2.2, 1.2, 25.4), (1.0, 0.8, 25.8)], 0.9, m, CU, seg=8)
    lathe(B, [(2.9, 12.2), (3.5, 13.2), (3.5, 17.6), (2.9, 18.6)], 12, m, BL, Matrix.Translation(Vector((1.0, 0.8, 0))))                  # the valve body, its bonnet and stem
    lathe(B, [(2.0, 2.4), (2.0, 3.3), (1.3, 3.6), (1.0, 4.6), (0.42, 4.7), (0.42, 5.9)], 10, m, DK, frame((1.0, 0.8, 15.4), (0, -1, 0)))
    c = Vector((1.0, -5.0, 15.4)); R = 4.1; ring = [c + Vector((math.cos(k / 16 * TAU) * R, 0, math.sin(k / 16 * TAU) * R)) for k in range(17)]
    tube(B, ring, 0.42, m, RD, seg=5, caps=False)                   # a real handwheel: rim, five spokes, hub
    for k in range(5): a = k / 5 * TAU + 0.3; tube(B, [c, c + Vector((math.cos(a) * R, 0, math.sin(a) * R))], [0.36, 0.26], m, RD, seg=5, caps=False)
    lathe(B, [(0.9, -0.4), (0.9, 0.35), (0.5, 0.6)], 8, m, DK, frame(c, (0, -1, 0)))
    g = (-4.2, -1.0, 22.8); tube(B, [(-4.2, 1.2, 22.8), (-4.2, -0.8, 22.8)], 0.4, m, STEEL, seg=6); lathe(B, [(1.9, 0), (1.9, 0.7), (1.65, 0.9), (1.6, 0.6)], 14, m, BRASS, frame(g, (0, -1, 0)), caps=(True, False)); face_disc(B, (g[0], g[1] - 0.62, g[2]), 1.62, md, W1, 14)
    B.box((4.9, 0.4, 5.6), (3.0, 2.4, 5.6), (0.80, 0.66, 0.26, 1), m); B.box((4.9, -0.9, 7.0), (1.8, 0.2, 1.2), DK, m); tube(B, [(4.9, 0.4, 8.4), (4.9, 0.4, 11.5), (3.0, 0.6, 12.8)], 0.3, m, DK, seg=5)
    B.box((4.9, -0.85, 4.8), (0.7, 0.3, 0.7), hx("#5AD07A"), m)
    fit(B, (-6.6, 0, -4), (7.03, 36, 5.6)); B.finish("lib_vent_valve", ao=0.35, reach=4.0, rays=0.5)

for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset(); TEX.clear(); fn()
    print("  for", name); export(name + "_cpm1")
print("DONE")
