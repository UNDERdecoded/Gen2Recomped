# HEART OF ORRE asset library (CPLUS-MODELS-2, 2026-12-29, tag "-- cpmodel2"): the next plain props RE-MADE (cliff walls, crawler
# fittings, the Glasslands pieces, the breeding rooms' racks, ranch and camp things) and NEW pieces the maps asked for (a steel lab
# sign, three lab landmarks, a lab crate, a sick bed). A re-made piece keeps its library id, its origin and the older file's bounds
# (fit()); files are lib_<name>_cpm2.glb and PlusModelImport.CPMODEL2 points back at the older ones. Pieces seen from afar also get
# lib_<name>_lod_cpm2.glb: the same shape thinned out, sharing the full model's pictures (assets/PieceLod swaps them by distance).
# Built headless from code: no disc data, no reference image; seeded. Run:
#   blender.exe -b --factory-startup --python make_library_models_cpmodel2.py -- <outdir> [name,name,...]
import os
_here2 = os.path.dirname(os.path.abspath(__file__))
_S1C = open(os.path.join(_here2, "make_library_models_cpmodel1.py"), encoding="utf-8").read()
exec(_S1C[:_S1C.index("# ---- the models ------")])     # MODELS-1's painted maps, shapes, fit(), bake and export
MODELS.clear()
SEED2 = 29121
GLASS, GLASS_DK, GLASS_LT = (0.42, 0.74, 0.84, 1), (0.16, 0.36, 0.46, 1), (0.92, 1.12, 1.16, 1)
OBS = (0.17, 0.20, 0.25, 1)                              # obsidian
RED, GREEN, AMBER, CYAN = (1.5, 0.30, 0.24, 1), (0.50, 1.7, 0.70, 1), (1.8, 1.2, 0.34, 1), (0.55, 1.7, 1.8, 1)      # (above 1: small lamps stay bright through the bake)
mul = lambda c, k: (c[0] * k, c[1] * k, c[2] * k, 1)

# ---- bevelled blocks on few vertices: baked with each big face's own light, then smooth with area-weighted normals (flat faces, soft edges) ----
_slab1 = slab
def slab(B, *a, **k):
    fs = _slab1(B, *a, **k)
    if not hasattr(B, "soft"): B.soft = []
    B.soft += fs
    return fs
def _finish2(self, name, **kw):
    bm = self.bm; bm.verts.ensure_lookup_table(); bm.faces.index_update(); soft = [f.index for f in getattr(self, "soft", []) if f.is_valid]
    o = _finC(self, name, **kw); me = o.data; ca = me.color_attributes["Col"]; acc = {}; uv = me.uv_layers["UVMap"].data
    for i in soft: me.polygons[i].use_smooth = True
    key = lambda l, p: (me.loops[l].vertex_index, p.material_index, round(uv[l].uv.x, 3), round(uv[l].uv.y, 3))
    lp = [(l, p, key(l, p)) for p in me.polygons if p.use_smooth for l in p.loop_indices]
    for l, p, k in lp:
        c = ca.data[l].color; w = p.area; a = acc.setdefault(k, [0, 0, 0, 0]); a[3] += w
        for j in range(3): a[j] += c[j] * w
    for l, p, k in lp:
        a = acc[k]
        if a[3] > 0: ca.data[l].color = (a[0] / a[3], a[1] / a[3], a[2] / a[3], 1)
    w = o.modifiers.new("wn", "WEIGHTED_NORMAL"); w.mode = "FACE_AREA"; w.weight = 100; w.keep_sharp = True
    return o
Builder.finish = _finish2

# ---- smaller files: parts without a picture carry no picture coordinates; fewer sides on small round things (the file budget is 64 KB) ----
def _strip_uv(path):
    b = open(path, "rb").read(); jl = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + jl].decode("utf-8")); binc = b[28 + jl:]
    for me in j["meshes"]:
        for p in me["primitives"]:
            mt = j["materials"][p["material"]] if "material" in p else {}
            if "baseColorTexture" not in mt.get("pbrMetallicRoughness", {}): p["attributes"].pop("TEXCOORD_0", None)
    used = sorted({a for me in j["meshes"] for p in me["primitives"] for a in list(p["attributes"].values()) + [p["indices"]]}); am = {a: i for i, a in enumerate(used)}
    j["accessors"] = [j["accessors"][a] for a in used]; bu = sorted({a["bufferView"] for a in j["accessors"]} | {i["bufferView"] for i in j.get("images", [])}); bm_ = {x: i for i, x in enumerate(bu)}; out = bytearray(); bvs = []
    for x in bu:
        bv = j["bufferViews"][x]; d = binc[bv.get("byteOffset", 0):bv.get("byteOffset", 0) + bv["byteLength"]]
        while len(out) % 4: out.append(0)
        bvs.append({**bv, "byteOffset": len(out)}); out += d
    while len(out) % 4: out.append(0)
    j["bufferViews"] = bvs; j["buffers"][0]["byteLength"] = len(out)
    for a in j["accessors"]: a["bufferView"] = bm_[a["bufferView"]]
    for i in j.get("images", []): i["bufferView"] = bm_[i["bufferView"]]
    for me in j["meshes"]:
        for p in me["primitives"]: p["attributes"] = {k: am[v] for k, v in p["attributes"].items()}; p["indices"] = am[p["indices"]]
    js = json.dumps(j, separators=(",", ":")).encode("utf-8")
    while len(js) % 4: js += b" "
    with open(path, "wb") as f: f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(out)) + struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(out), 0x004E4942) + bytes(out))
    return sum(j["accessors"][p["indices"]]["count"] // 3 for me in j["meshes"] for p in me["primitives"])
def export(name):
    path = os.path.join(OUT, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_apply=True, export_animations=False, export_skins=False, export_extras=False, export_cameras=False, export_lights=False,
                              export_materials="EXPORT", export_texcoords=True, export_image_format="JPEG", export_image_quality=76, export_vertex_color="ACTIVE")
    _pack_colors(path); _pack_u8(path); tris = _strip_uv(path); n = os.path.getsize(path); print("EXPORTED", name, n, "bytes", tris, "tris", "TOO BIG" if n >= 65536 or tris > 1500 else "")

# ---- painted maps ----------------------------------------------------------------------------------------------------------------
def tex_strata(name, seed, base):
    """bedded rock: fine uneven beds, a few hard dark partings, grit, short upright cracks (u along the bed)"""
    n = TEXN; w = fbm(n, seed, 3, 4); y = np.arange(n)[:, None] / n + 0.045 * (w - 0.5)
    b = 0.5 + 0.5 * np.sin(y * TAU * 7 + 1.6 * np.sin(y * TAU * 3)); f = fbm(n, seed + 1, 14, 3); g = fbm(n, seed + 2, 4, 4, (1, 5))
    k = 0.74 + 0.16 * b + 0.20 * (f - 0.5) + 0.22 * (g - 0.5)
    rgb = _col(base) * k[:, :, None]
    part = (np.abs(np.sin(y * TAU * 3.5)) < 0.055) & (g > 0.42); rgb[part] *= 0.62
    cr = (np.abs(fbm(n, seed + 5, 5, 3, (5, 1)) - 0.5) < 0.010) & (w > 0.44); rgb[cr] *= 0.60
    return _img(name, rgb)

def tex_crag(name, seed, base):
    """hard jointed rock: slanting joints, flat faces of slightly different grey, grit"""
    n = TEXN; yy, xx = np.mgrid[0:n, 0:n] / n; w = fbm(n, seed, 4, 4)
    a = np.floor(((xx * 3 + yy * 2) + 0.5 * (w - 0.5)) % 5); c = np.floor(((yy * 4 - xx) + 0.5 * (w - 0.5)) % 4)
    t = 0.84 + 0.030 * ((a * 7 + c * 3) % 5); f = fbm(n, seed + 1, 18, 3)
    e = np.minimum(np.abs(((xx * 3 + yy * 2) + 0.5 * (w - 0.5)) % 1 - 0.5), np.abs(((yy * 4 - xx) + 0.5 * (w - 0.5)) % 1 - 0.5))
    k = t + 0.26 * (f - 0.5) + 0.16 * (w - 0.5); k[(e < 0.024) & (w > 0.47)] *= 0.78
    return _img(name, _col(base) * k[:, :, None])

def tex_cloth(name, seed, base):
    """heavy canvas: a visible weave, stitched seams every half tile, sun-bleached and stained patches"""
    n = TEXN; yy, xx = np.mgrid[0:n, 0:n]; m = fbm(n, seed, 3, 4); f = fbm(n, seed + 1, 12, 3)
    k = 0.86 + 0.045 * np.where((xx // 2 + yy // 2) % 2 == 0, 1, -1) + 0.20 * (m - 0.5) + 0.10 * (f - 0.5)
    rgb = _col(base) * k[:, :, None]; s = xx % 64
    rgb[(s < 2)] *= 0.66; rgb[((s == 5) | (s == 61)) & (yy % 6 < 3)] *= 0.62
    st = np.clip((fbm(n, seed + 4, 3, 4) - 0.60) * 5, 0, 1)[:, :, None]
    return _img(name, rgb * (1 - 0.30 * st) + _col((0.46, 0.36, 0.24)) * 0.30 * st)

def tex_straw(name, seed):
    """pressed straw: stalks lying mostly along u, bright ends, dark gaps"""
    n = TEXN; rs = np.random.RandomState(seed); rgb = np.zeros((n, n, 3)) + _col((0.50, 0.36, 0.14))
    for i in range(900):
        x, y, L, a = rs.uniform(0, n), rs.uniform(0, n), rs.uniform(10, 30), rs.normal(0, 0.22); t = np.arange(0, L, 0.6)
        ix, iy = ((x + t * math.cos(a)) % n).astype(int), ((y + t * math.sin(a)) % n).astype(int)
        c = np.array((0.92, 0.74, 0.36)) * rs.uniform(0.66, 1.12); rgb[iy, ix] = c; rgb[(iy + 1) % n, ix] = c * 0.72
    return _img(name, rgb)

def tex_meteor(name, seed):
    """fusion crust: near-black iron with thumb-print pits, rust and bright metal where it is chipped"""
    n = TEXN; rs = np.random.RandomState(seed); yy, xx = np.mgrid[0:n, 0:n]; m = fbm(n, seed, 4, 5); k = 0.34 + 0.26 * (m - 0.4)
    for _ in range(60):
        cx, cy, r = rs.uniform(0, n), rs.uniform(0, n), rs.uniform(4, 11)
        dx, dy = (xx - cx + n / 2) % n - n / 2, (yy - cy + n / 2) % n - n / 2; d = np.sqrt(dx * dx + dy * dy) / r
        k = np.where(d < 1, k * (0.72 + 0.28 * d) + 0.05 * (dy / r) * (d < 1), k); k = np.where((d >= 1) & (d < 1.18), k + 0.05, k)
    rgb = _col((1.0, 0.95, 0.92)) * k[:, :, None]
    ru = np.clip((fbm(n, seed + 3, 4, 4) - 0.55) * 5, 0, 1)[:, :, None]; rgb = rgb * (1 - 0.6 * ru) + _col((0.50, 0.27, 0.15)) * 0.6 * ru
    rgb[fbm(n, seed + 7, 12, 3) > 0.735] = (0.74, 0.74, 0.76)
    return _img(name, rgb)

def tex_plate(name, seed, base=(0.86, 0.90, 0.94)):
    """lab enamel: large panels with recessed joints, screw heads, a warning stripe, scuffs and grime under the joints"""
    n = TEXN; yy, xx = np.mgrid[0:n, 0:n]; m = fbm(n, seed, 3, 4); b = fbm(n, seed + 1, 3, 4, (1, 8)); k = 0.86 + 0.16 * (m - 0.5) + 0.10 * (b - 0.5)
    rgb = _col(base) * k[:, :, None]; py = yy % 64; px = (xx + 32 * (yy // 64)) % 64
    rgb *= (1 - 0.30 * np.clip(1 - py / 16.0, 0, 1) * (0.5 + m))[:, :, None]
    for d in (py, px): rgb[d < 2] *= 0.42; rgb[(d >= 2) & (d < 4)] *= 1.12
    for cx in (8, 58):
        for cy in (8, 58):
            r = np.sqrt((px - cx) ** 2 + (py - cy) ** 2); rgb[r < 3.2] *= 0.62; rgb[r < 2.0] = (0.78, 0.80, 0.82)
    band = (yy >= 76) & (yy < 84); rgb[band] = np.where(((xx[band] + yy[band]) // 8 % 2 == 0)[:, None], (0.86, 0.66, 0.20), (0.20, 0.21, 0.24)) * k[band][:, None]
    sc = np.abs(fbm(n, seed + 5, 6, 3, (6, 1)) - 0.5) < 0.006; rgb[sc] *= 0.72
    return _img(name, rgb)

def tex_scope(name, seed):
    """a tracker's screen (mapped once): range rings, a sweep fading behind its arm, echoes, a level bar"""
    n = TEXN; c = 58.0; yy, xx = np.mgrid[0:n, 0:n]; dx, dy = (xx - c) / 54, (63.5 - yy) / 54; r = np.sqrt(dx * dx + dy * dy); a = np.degrees(np.arctan2(dy, dx))
    rgb = np.zeros((n, n, 3)) + _col((0.03, 0.15, 0.14)); t = np.clip(1 - ((38 - a) % 360) / 120.0, 0, 1) * (r < 1)
    rgb += _col((0.08, 0.52, 0.36)) * (t ** 1.6)[:, :, None]
    for q in (0.33, 0.66, 0.985): rgb[np.abs(r - q) < 0.014] = (0.16, 0.62, 0.48)
    rgb[((np.abs(dx) < 0.012) | (np.abs(dy) < 0.012)) & (r < 1)] = (0.12, 0.46, 0.38); rgb[(np.abs(((a - 38 + 180) % 360) - 180) * r < 1.1) & (r < 0.98)] = (0.62, 1.0, 0.80)
    for ex, ey, s in ((0.36, 0.12, 0.075), (-0.22, 0.46, 0.055), (0.10, -0.52, 0.05)): rgb[np.sqrt((dx - ex) ** 2 + (dy - ey) ** 2) < s] = (0.95, 1.0, 0.70)
    for i in range(9): rgb[(xx > 116) & (xx < 124) & (yy > 14 + i * 11) & (yy < 22 + i * 11)] = (0.20, 0.80, 0.55) if i > 3 else (0.10, 0.28, 0.24)
    return _img(name, np.clip(rgb, 0, 1))

_STROKE.update({"L": [(0.06, 0.02), (0.06, 0.96), (0.94, 0.96)], "A": [(0.02, 0.98), (0.50, 0.02), (0.98, 0.98), (0.80, 0.62), (0.20, 0.62)],
                "B": [(0.06, 0.02), (0.06, 0.98), (0.66, 0.96), (0.92, 0.78), (0.86, 0.56), (0.60, 0.48), (0.06, 0.48), (0.58, 0.48), (0.84, 0.36), (0.84, 0.16), (0.60, 0.03), (0.06, 0.02)]})
def tex_labsign(name, seed):
    """the lab's board (mapped once): white enamel, a flask in a dark roundel, LAB in brush letters, a striped foot"""
    n = TEXN; yy, xx = np.mgrid[0:n, 0:n].astype(float); m = fbm(n, seed, 4, 4); A = 2.1; INK = (0.10, 0.22, 0.30)
    rgb = _col((0.90, 0.93, 0.92)) * (0.88 + 0.20 * m)[:, :, None]
    def pen(p, r, col):
        cov = np.zeros((n, n))
        for (x0, y0), (x1, y1) in zip(p, p[1:]):
            dx, dy = x1 - x0, (y1 - y0) / A; t = np.clip(((xx - x0) * dx + (yy - y0) / A * dy) / (dx * dx + dy * dy + 1e-6), 0, 1)
            cov = np.maximum(cov, np.clip(r + 0.5 - np.sqrt((xx - x0 - t * dx) ** 2 + ((yy - y0) / A - t * dy) ** 2), 0, 1))
        rgb[:] = rgb * (1 - cov[:, :, None]) + _col(col) * cov[:, :, None]
    d = np.sqrt((xx - 27) ** 2 + ((yy - 52) / A) ** 2); rgb[d < 19] = INK; rgb[(d >= 16) & (d < 17.4)] = (0.90, 0.93, 0.92)
    pen([(24, 28), (30, 28)], 1.4, (0.95, 0.97, 0.96)); pen([(25, 30), (25, 46), (17, 72), (37, 72), (29, 46), (29, 30)], 1.3, (0.95, 0.97, 0.96)); pen([(20.5, 66), (33.5, 66)], 2.2, (0.36, 0.86, 0.78))
    for i, ch in enumerate("LAB"): pen([(54 + i * 23.5 + a * 15.5, 24 + b * 56) for a, b in _STROKE[ch]], 2.7, INK)
    s = yy > 104; rgb[s] = np.where(((xx[s] + yy[s] / A) // 7 % 2 == 0)[:, None], (0.90, 0.68, 0.18), (0.14, 0.16, 0.19)); rgb[(yy > 101) & (yy <= 104)] = INK
    rgb[fbm(n, seed + 3, 10, 3) > 0.71] = (0.52, 0.50, 0.46)
    return _img(name, rgb)

def mk2(kind):
    if kind in TEX: return TEX[kind]
    f = {"mesa": lambda: tex_strata("cpm2_stone_mesa", SEED2 + 1, (0.98, 0.72, 0.52)), "crag": lambda: tex_crag("cpm2_stone_crag", SEED2 + 2, (0.72, 0.72, 0.71)),
         "canvas": lambda: tex_cloth("cpm2_cloth_canvas", SEED2 + 3, (0.95, 0.89, 0.76)), "straw": lambda: tex_straw("cpm2_straw", SEED2 + 4),
         "meteor": lambda: tex_meteor("cpm2_metal_meteor", SEED2 + 5), "plate": lambda: tex_plate("cpm2_metal_plate", SEED2 + 6),
         "scope": lambda: tex_scope("cpm2_glass_scope", SEED2 + 7), "labsign": lambda: tex_labsign("cpm2_metal_labsign", SEED2 + 8)}.get(kind)
    if f is None: return matc(kind)
    TEX[kind] = material("cpm2_mat_" + kind, f()); return TEX[kind]

# ---- shapes ------------------------------------------------------------------------------------------------------------------------
def gem(B, base, d, L, r, mi, col, seg=6, a0=0.3, foot=0.42, tip=1.35, sharp=0.70):
    """a grown crystal: a waisted foot, long flat faces of different brightness, an off-centre point, light gathering in the tip"""
    fs, rg = lathe(B, [(r * 0.70, 0), (r, L * 0.14), (r * 0.90, L * sharp), (r * 0.02, L)], seg, mi, col, frame(base, d), smooth=False, caps=(False, False), a0=a0)
    for i, f in enumerate(fs): B.facecol[f] = mul(col, 0.74 + 0.11 * ((i * 5 + i // seg * 2) % 6))
    for i, k in enumerate((foot, 0.80, 1.08, tip)):
        for v in rg[i]: tint(B, v, (k, k, k))
    return fs

def pane(B, pts, mi, col=(0.80, 0.94, 1.0, 1)): return B.quad(pts, col, mi, uvs=[(0, 0), (1, 0), (1, 1), (0, 1)])

def bolt(B, c, d, mi, r=0.35, col=STEEL): lathe(B, [(r, 0), (r * 0.9, r * 0.6), (0, r * 0.8)], 6, mi, col, frame(c, d), caps=(False, False))

def egg(B, c, r, h, mi, col, spot, seed, seg=8):
    fs, rg = lathe(B, [(r * 0.45, 0), (r * 0.90, h * 0.16), (r, h * 0.38), (r * 0.78, h * 0.70), (r * 0.40, h * 0.92), (0.02, h)], seg, mi, col, Matrix.Translation(Vector(c)), caps=(False, False))
    for i, ring in enumerate(rg):
        for k, v in enumerate(ring):
            if noise.noise(Vector((k * 1.7 + seed, i * 1.9, seed))) > 0.12 and 0 < i < 5: tint(B, v, tuple(spot[j] / max(0.05, col[j]) for j in range(3)))

def cliff(name, kind, lo, hi, seed, LAY, topc, back, block, deep, dz, cols):
    """a cliff segment whose two ends share one profile (so segments join): bedded or jointed steps with sharp ledges, blocks standing
    out of line, gullies, a rim of loose rock, fallen blocks at the foot"""
    rnd = random.Random(seed); B = Builder(); m = B.mat(mk2(kind)); N = 23; X = [-50 + 100 * i / (N - 1) for i in range(N)]
    win = lambda x: max(0.0, min(1.0, (50 - abs(x)) / 7.0)); gul = [(rnd.uniform(-36, -18), 2.6), (rnd.uniform(4, 30), 3.4)]
    off = [rnd.uniform(0, block) for _ in LAY]; blk = {}
    def y_at(i, x, z):
        s = back * (z / 64.0) ** 1.25 + (1.7 if i % 2 else -1.1)                          # hard beds stand out, soft ones sit back
        q = blk.setdefault((i, int((x + 60 + off[i]) // block)), rnd.uniform(-1.0, 1.0)); w = win(x)
        g = sum(deep * math.exp(-((x + 0.10 * z - gx) / gw) ** 2) for gx, gw in gul); b2 = blk.setdefault(("b", int((x + 57 + seed % 7) // 17)), rnd.uniform(-1.0, 1.0))      # whole buttresses standing out or back
        s += 4.2 * min(1.0, z / 9.0) + (1 - w) * 6.5 * min(1.0, z / 9.0)                   # only the foot reaches the front line: the face stands as far back as the older file's
        return -11.0 + s + w * (2.3 * q + 2.6 * b2 + 1.4 * noise.noise(Vector((x * 0.055 + seed, z * 0.018, 0))) + 0.7 * noise.noise(Vector((x * 0.23, z * 0.2, seed))) + g)
    def jz(i, x):                                                     # a bed's edge steps up and down from block to block (no ruled courses)
        if i == 0 or i == len(LAY) - 1: return LAY[i]
        return LAY[i] + win(x) * (dz * blk.setdefault(("z", i, int((x + 60 + off[i] * 1.7) // (block * 1.4))), rnd.uniform(-1.0, 1.0)) + 0.7 * noise.noise(Vector((x * 0.13, LAY[i], seed))))
    prof = {-50: [], 50: []}
    def strip(a, b, col, ta, tb, sm=True):
        va = [B.bm.verts.new(p) for p in a]; vb = [B.bm.verts.new(p) for p in b]
        for k in range(len(a) - 1):
            f = B.bm.faces.new((va[k], va[k + 1], vb[k + 1], vb[k])); f.material_index = m; f.smooth = sm; B.facecol[f] = col
            for l in f.loops: c = l.vert.co; l[B.uv].uv = (c.x / 32, (c.z - c.y * 0.9) / 32)
        for vs, t in ((va, ta), (vb, tb)):
            for v in vs: n = 1 + 0.22 * noise.noise(Vector((v.co.x * 0.11, v.co.z * 0.2, seed + 3))); tint(B, v, tuple(c * n for c in t))
        return va, vb
    last = None
    for i in range(len(LAY) - 1):
        z0, z1 = LAY[i], LAY[i + 1]
        a = [(x, y_at(i, x, z0), jz(i, x)) for x in X]; b = [(x, y_at(i, x, z1) + 0.35, jz(i + 1, x)) for x in X]; c = cols[i % len(cols)]
        if last: strip(last, a, mul(c, 1.04) if a[N // 2][1] > last[N // 2][1] else mul(c, 0.5), (1.12, 1.10, 1.04), (0.62, 0.60, 0.58))     # the ledge (lit) or the overhang (dark)
        strip(a, b, c, (0.72, 0.70, 0.68), (1.06, 1.05, 1.02)); last = b
        for sx in (-50, 50): k = 0 if sx < 0 else N - 1; prof[sx] += [a[k], b[k]]
    rows = [last]                                                     # the top: a broken rim, then ground running back
    for j, (y, h) in enumerate(((-1.5 + back * 0.5, 0.4), (10, -0.5), (hi[2] * 0 - lo[2], -0.8))): rows.append([(x, y if j else max(y, last[k][1] + 2.0), 63.2 + h * 0.6 + win(x) * 1.1 * noise.noise(Vector((x * 0.12, y * 0.12, seed + 9)))) for k, x in enumerate(X)])
    for a, b in zip(rows, rows[1:]): strip(a, b, topc, (0.96, 0.96, 0.96), (1.06, 1.06, 1.06))
    yb = -lo[2]
    for sx in (-50, 50):
        P = prof[sx]
        for a, b in zip(P, P[1:]):
            if b[2] - a[2] > 0.05: q = [(sx, a[1], a[2]), (sx, yb, a[2]), (sx, yb, b[2]), (sx, b[1], b[2])]; B.quad(q if sx > 0 else q[::-1], mul(cols[0], 0.9), m)
    # (no back face, as the older file: a wall south of the player would hide him from the camera)
    for x, r in ((-33, 3.4), (-12.5, 2.4), (17, 3.8), (36, 2.6)): rock_mass(B, (x, -10.6 + r * 0.55, -r * 0.2), (r * 1.3, r * 0.85), r * 0.9, m, cols[1], rnd, sub=1, amp=0.34, facet=True)
    fit(B, lo, hi); B.finish(name, ao=0.22, reach=7.0, rays=0.75)

def wheel(B, c, r, m, spokes=10, side=(1, 0, 0), wd=(1.0, 0.95, 0.88, 1)):
    M = frame(c, side); lathe(B, [(r * 0.86, -0.32), (r, -0.38), (r, 0.38), (r * 0.86, 0.32), (r * 0.86, -0.32)], 13, m, wd, M, caps=(False, False))
    lathe(B, [(r * 1.02, -0.42), (r * 1.02, 0.42)], 13, m, (0.32, 0.31, 0.32, 1), M, caps=(False, False)); lathe(B, [(0.95, -0.7), (0.95, 0.5), (0.55, 0.95)], 6, m, mul(wd, 0.7), M, caps=(False, True))
    for k in range(spokes): a = k / spokes * TAU; o = Vector((math.cos(a), math.sin(a), 0)); tube(B, [M @ (o * 0.8), M @ (o * r * 0.9)], [0.32, 0.24], m, wd, seg=3, caps=False)

def tuft(B, p, h, m, col, rnd, n=4):
    for k in range(n): a = rnd.uniform(0, TAU); o = Vector((math.cos(a), math.sin(a), 0)); t = Vector((-o.y, o.x, 0)) * 0.10; q = Vector(p); tri_fan(B, [q - t, q + t, q + o * h * rnd.uniform(0.4, 0.8) + Vector((0, 0, h * rnd.uniform(0.3, 1.0)))], m, col)

# ---- cliffs --------------------------------------------------------------------------------------------------------------------------
@model
def lib_mesa_wall():
    cliff("lib_mesa_wall", "mesa", (-50, 0, -27.82), (50, 64.03, 12.71), SEED2 + 20, [0, 6, 13, 17, 26, 30, 39, 43, 52, 56, 63.2], (1.16, 1.10, 0.92, 1), 9.0, 11.0, 5.4, 0.9,
          [(0.86, 0.70, 0.62, 1), (1.22, 1.10, 0.96, 1), (0.74, 0.52, 0.46, 1), (1.10, 0.92, 0.76, 1), (0.92, 0.70, 0.60, 1)])

@model
def lib_crag_wall():
    cliff("lib_crag_wall", "crag", (-50, 0, -27.85), (50, 64.38, 10.72), SEED2 + 21, [0, 9, 16, 21, 32, 37, 47, 52, 63.2], (0.52, 0.72, 0.36, 1), 11.0, 8.5, 6.4, 3.0,
          [(0.92, 0.93, 0.96, 1), (1.06, 1.05, 1.02, 1), (0.80, 0.82, 0.86, 1), (0.98, 0.98, 0.96, 1)])

# ---- the crawler -----------------------------------------------------------------------------------------------------------------------
@model
def lib_cr_cable():
    B = Builder(); m = B.mat(mk2("steel")); mr = B.mat(mk2("rope")); YE, DK, CB = (0.86, 0.62, 0.20, 1), (0.26, 0.28, 0.31, 1), (0.26, 0.25, 0.27, 1); ax = Vector((0, 0, 7.0))
    for s in (-1, 1):                                                # A-frame cheeks, bearings, the drum's flanges with lightening holes
        for y in (-4.6, 4.6): tube(B, [(s * 6.9, y, 0.5), (s * 6.9, y * 0.12, 7.6)], 0.55, m, YE, seg=5, caps=False)
        B.box((s * 6.9, 0, 0.45), (1.6, 11.6, 0.9), YE, m, bevel=0.15); B.box((s * 6.9, 0, 3.0), (0.7, 6.6, 0.6), DK, m)
        lathe(B, [(1.5, -0.6), (1.5, 0.6)], 10, m, DK, frame((s * 6.9, 0, 7.0), (1, 0, 0)))
        M = frame((s * 5.5, 0, 7.0), (s, 0, 0)); lathe(B, [(5.9, -0.3), (6.0, 0.25), (5.2, 0.4), (4.9, 0.1), (2.2, 0.1), (1.9, 0.5), (0, 0.5)], 20, m, STEEL, M, caps=(False, False))
        for k in range(5): a = k / 5 * TAU; face_disc(B, M @ Vector((math.cos(a) * 3.6, math.sin(a) * 3.6, 0.16)), 0.72, m, (0.10, 0.10, 0.12, 1), 6, out=(s, 0, 0)); bolt(B, M @ Vector((math.cos(a + 0.5) * 5.5, math.sin(a + 0.5) * 5.5, 0.35)), (s, 0, 0), m, 0.3)
    prof = [(4.35 + (0.34 if k % 2 else -0.22), -5.1 + k * 10.2 / 18) for k in range(19)]              # the wound cable: laid turn by turn
    fs, _ = lathe(B, prof, 12, mr, CB, frame(ax, (1, 0, 0)), caps=(False, False), tile=8)
    tube(B, [(5.8, 0, 7.0), (10.6, 0, 7.0), (10.6, 0, 10.4), (16, 0, 10.4)], [0.5, 0.45, 0.45, 0.6], m, STEEL, seg=6); lathe(B, [(0.85, 0), (0.95, 0.8), (0.8, 3.4)], 8, m, (0.62, 0.18, 0.14, 1), frame((12.4, 0, 10.4), (1, 0, 0)))
    P = [(-2.4, -4.4, 6.0), (-2.6, -5.6, 3.0), (-3.0, -7.4, 0.8), (-2.0, -11, 0.45), (1.6, -13.5, 0.45), (3.6, -16.6, 0.45), (0.8, -19.6, 0.45), (-2.2, -21.6, 0.45)]
    tube(B, P, 0.46, mr, CB, seg=6, ulen=6); d = Vector((-0.83, -0.55, 0)); lathe(B, [(0.55, -0.2), (0.85, 0.2), (0.85, 1.5), (0.6, 1.6), (0.6, 2.0)], 8, m, YE, frame(P[-1], d))    # a plug on its end
    fit(B, (-7.70, -0.17, -6.0), (16.0, 13.0, 22.62)); B.finish("lib_cr_cable", ao=0.35, reach=4.0)

@model
def lib_cr_case():
    B = Builder(); mw = B.mat(mk2("wood_dark")); m = B.mat(mk2("steel")); ms = m; mg = B.mat(material("cpm2_glass_pane", alpha=0.16)); BR, VEL = (0.90, 0.68, 0.30, 1), (0.42, 0.10, 0.16, 1)
    slab(B, (0, 0, 0.7), (16, 16, 1.4), mw, W1, bev=0.3, segs=1); slab(B, (0, 0, 4.2), (14.4, 14.4, 5.8), mw, W1, bev=0.25, segs=1); slab(B, (0, 0, 7.5), (15.6, 15.6, 0.9), mw, G8, bev=0.25, segs=1)
    for k in range(4):                                                # raised panels in a brass bead
        R = Matrix.Rotation(k * math.pi / 2, 4, "Z"); slab(B, (0, -7.3, 4.2), (10.6, 0.5, 3.9), mw, (1.25, 1.2, 1.15, 1), bev=0.18, segs=1, M=R)
        for z in (2.0, 6.4): slab(B, (0, -7.45, z), (11.8, 0.35, 0.3), m, BR, bev=0, M=R)
        slab(B, (0, -7.35, 23.2), (14.8, 0.8, 0.9), m, BR, bev=0.15, segs=1, M=R); slab(B, (0, -7.35, 8.3), (14.8, 0.8, 0.8), m, BR, bev=0.15, segs=1, M=R)
        slab(B, (-7.35, -7.35, 15.8), (0.85, 0.85, 14.4), m, BR, bev=0.15, segs=1, M=R); pane(B, [R @ Vector(p) for p in ((-6.9, -7.3, 8.7), (6.9, -7.3, 8.7), (6.9, -7.3, 22.8), (-6.9, -7.3, 22.8))], mg)
        lathe(B, [(0.62, 23.6), (0.5, 24.4), (0, 24.7)], 5, m, BR, R @ Matrix.Translation(Vector((-7.35, -7.35, 0))), caps=(False, False))
    slab(B, (0, 0, 24.4), (14.0, 14.0, 1.4), mw, G8, bev=0.3, segs=1); lathe(B, [(4.6, 23.55), (4.2, 23.35), (0, 23.3)][::-1], 14, m, (2.0, 1.8, 1.3, 1), caps=(False, False)); lathe(B, [(3.0, 25.0), (2.2, 25.7), (0.5, 26.1)], 10, m, BR)
    slab(B, (0, 0, 8.5), (13.4, 13.4, 0.7), ms, VEL, bev=0.2, segs=1); slab(B, (0, 0.6, 10.3), (6.2, 5.2, 3.0), ms, VEL, bev=0.7, segs=2)
    P, R = [], []                                                     # the prize: a great spiral shell on a brass stand, a gem either side
    for i in range(26): t = i / 25; a = t * TAU * 2.1 + 0.9; q = 0.35 + 3.7 * t ** 1.35; P.append((math.cos(a) * q, 0.5, 16.4 + math.sin(a) * q)); R.append(0.24 + 1.36 * t ** 1.3)
    fs, rg = tube(B, P, R, ms, (1.7, 1.42, 1.12, 1), seg=6, ulen=5)
    for i, ring in enumerate(rg):
        if i % 3 == 0:
            for v in ring: tint(B, v, (0.66, 0.50, 0.42))
    tube(B, [(0, 0.5, 11.6), (0, 0.5, 12.8)], 0.5, m, BR, seg=6); lathe(B, [(1.4, 11.7), (0.6, 12.2)], 8, m, BR, Matrix.Translation(Vector((0, 0.5, 0))))
    for x, c in ((-4.9, (0.34, 0.90, 0.72, 1)), (4.9, (0.98, 0.52, 0.34, 1))): lathe(B, [(0.02, 8.9), (1.15, 10.2), (0.85, 10.8), (0, 10.85)], 6, m, mul(c, 1.3), Matrix.Translation(Vector((x, -3.8, 0))), smooth=False, caps=(False, False))
    slab(B, (0, -5.4, 9.2), (4.2, 0.3, 1.1), m, BR, bev=0.05, segs=1)
    fit(B, (-8, 0, -8), (8, 26.1, 8)); B.finish("lib_cr_case", ao=0.3, reach=3.5, rays=0.5, bounce=0.06)

@model
def lib_cr_racks():
    rnd = random.Random(SEED2 + 5); B = Builder(); m = B.mat(mk2("steel")); mw = B.mat(mk2("wood")); mc = m; DK, OL, RU = (0.34, 0.36, 0.40, 1), (0.44, 0.60, 0.40, 1), (0.72, 0.36, 0.24, 1)
    for y in (-50, -10, 30):                                          # a real rack: a floor grid, posts, two rails, a knee brace
        for k in (0, 16): B.box((51.6, y + k, 41.5), (1.2, 1.2, 18), STEEL, m); tube(B, [(51.4, y + k, 34), (45, y + k, 32.4)], 0.4, m, DK, seg=4)
        for z in (50, 42): B.box((51.6, y + 8, z), (0.8, 16.6, 0.8), STEEL if z == 50 else DK, m)
        B.box((38.4, y + 8, 35.6), (0.7, 16.6, 0.8), STEEL, m); B.box((44.8, y + 8, 32.6), (13.6, 16.4, 0.5), DK, m)
    for y in (-44, -4):
        crate(B, (44.4, y + 2, 33.2), (10, 10, 9), mw, slats=2, tone=(1.1, 1.0, 0.9, 1)); B.box((44.4, y + 2, 41.9), (9.8, 9.8, 0.6), W9, mw)
        for d in (-3, 3): B.box((44.4, y + 2 + d, 37.8), (11.3, 0.7, 9.6), (0.30, 0.27, 0.24, 1), mw)
    for y, c in ((34, OL), (41.5, RU)):                               # drums with rolled hoops and a bung
        lathe(B, [(3.2, 0), (3.1, 2.9), (3.4, 3.3), (3.1, 3.7), (3.1, 6.1), (3.4, 6.5), (3.1, 6.9), (3.25, 9.2), (2.8, 9.0)], 10, m, c, Matrix.Translation(Vector((44, y, 33)))); lathe(B, [(0.5, 0), (0.5, 0.5)], 6, m, STEEL, Matrix.Translation(Vector((45.2, y + 1, 42.0))))
    for k, (x, y, z, L) in enumerate(((42.4, 17, 34.4, 10), (46.6, 17, 34.4, 11), (44.5, 17, 37.0, 9))):                                                   # rolled tarpaulins, strapped
        lathe(B, [(0.9, 0), (1.55, 0.25), (1.6, L - 0.25), (0.9, L)], 7, mc, (0.62, 0.66, 0.46, 1) if k != 1 else (0.86, 0.74, 0.54, 1), frame((x, y - L / 2, z), (0, 1, 0)), tile=16)
        for s in (0.25, 0.75): lathe(B, [(1.72, 0), (1.72, 0.5)], 7, mc, (0.30, 0.20, 0.14, 1), frame((x, y - L / 2 + L * s, z), (0, 1, 0)), caps=(False, False))
    for s in (-4, 4): tube(B, [(51.6, 54.4 + s, 32), (51.0, 54.4 + s, 35), (38.4, 54.4 + s, 69.6), (37.4, 54.4 + s, 71)], 0.42, m, STEEL, seg=5)           # the hull ladder
    for k in range(9): t = (k + 0.4) / 9; tube(B, [(51.2 - 13.2 * t, 50.4, 33.5 + 36 * t), (51.2 - 13.2 * t, 58.4, 33.5 + 36 * t)], 0.30, m, STEEL, seg=3, caps=False)
    M = frame((44.2, 10, 58), (1, 0, 0)); lathe(B, [(5.5, 0), (5.5, 0.7), (4.6, 0.9), (4.3, 0.5), (1.9, 0.5), (1.7, 0.9), (0, 1.0)], 14, m, (0.86, 0.66, 0.30, 1), M)               # the crew's badge: a cogged ring and a pickaxe bar
    for k in range(9): a = k / 9 * TAU; B.box(M @ Vector((math.cos(a) * 5.3, math.sin(a) * 5.3, 0.4)), (0.9, 1.3, 1.3), (0.70, 0.52, 0.24, 1), m)
    for a in (0.8, -0.8): tube(B, [M @ Vector((math.cos(a) * -3.9, math.sin(a) * -3.9, 0.8)), M @ Vector((math.cos(a) * 3.9, math.sin(a) * 3.9, 0.8))], 0.4, m, (0.24, 0.25, 0.28, 1), seg=4)
    fit(B, (37.17, 31.88, -58.35), (52.5, 71.12, 50.5)); B.finish("lib_cr_racks", ao=0.2, reach=4.0, rays=0.5, ground=False)

@model
def lib_cr_vent():
    B = Builder(); m = B.mat(mk2("steel")); DK, YE = (0.26, 0.28, 0.31, 1), (0.86, 0.64, 0.22, 1)
    slab(B, (0, -0.2, 0.7), (20.9, 12.4, 1.4), m, (0.60, 0.63, 0.66, 1), bev=0.3, segs=1)
    for x in (-9.2, 9.2):
        for y in (-5.2, 4.8): bolt(B, (x, y, 1.4), (0, 0, 1), m, 0.5)
    for x, h, c, lit in ((-5.0, 13.0, (0.72, 0.66, 0.42, 1), 0), (5.0, 11.6, (0.76, 0.42, 0.28, 1), 1)):
        T = Matrix.Translation(Vector((x, 0, 0)))
        lathe(B, [(3.6, 1.4), (3.6, 2.1), (2.9, 2.4), (2.75, h * 0.62), (3.1, h * 0.64)], 14, m, c, T, caps=(False, False))
        lathe(B, [(2.0, h * 0.60), (2.0, h * 0.86)], 10, m, (0.08, 0.08, 0.09, 1), T, caps=(False, False))              # the dark throat behind louvres
        for k in range(3): z = h * (0.66 + 0.06 * k); lathe(B, [(2.3, z + 0.45), (3.2, z)], 14, m, mul(c, 0.8), T, caps=(False, False))
        lathe(B, [(4.4, h * 0.80), (4.75, h * 0.79), (4.7, h * 0.84), (3.4, h * 0.95), (1.2, h * 1.02), (0.0, h * 1.04)], 16, m, c, T, caps=(False, False)); lathe(B, [(4.4, h * 0.80), (2.0, h * 0.86)], 16, m, DK, T, caps=(False, False))
        for k in range(8): a = k / 8 * TAU; tube(B, [(x + math.cos(a) * 1.2, math.sin(a) * 1.2, h * 1.03), (x + math.cos(a) * 4.0, math.sin(a) * 4.0, h * 0.915)], 0.16, m, mul(c, 1.25), seg=4, caps=False)
        for k in range(6): a = k / 6 * TAU; bolt(B, (x + math.cos(a) * 3.25, math.sin(a) * 3.25, 2.1), (0, 0, 1), m, 0.28)
    B.box((5.0, -2.95, 4.6), (2.4, 0.3, 1.6), YE, m); B.box((5.0, -3.12, 4.6), (1.8, 0.1, 0.35), DK, m); tube(B, [(-1.9, 0, 3.6), (1.9, 0, 3.6)], 0.7, m, STEEL, seg=8)
    lathe(B, [(1.0, -0.4), (1.0, 0.4)], 8, m, DK, frame((0, 0, 3.6), (1, 0, 0))); tube(B, [(0, 0, 3.8), (0, 0, 5.4)], 0.2, m, STEEL, seg=5); tube(B, [(math.cos(k / 8 * TAU) * 1.3, math.sin(k / 8 * TAU) * 1.3, 5.4) for k in range(9)], 0.22, m, (0.76, 0.22, 0.18, 1), seg=4, caps=False); B.box((0, 0, 5.4), (2.5, 0.25, 0.25), (0.76, 0.22, 0.18, 1), m)
    fit(B, (-10.45, 0, -6.0), (10.45, 14.0, 6.4)); B.finish("lib_cr_vent", ao=0.35, reach=4.0)

# ---- the Glasslands ---------------------------------------------------------------------------------------------------------------------
def statue(name, lit):
    B = Builder(); ms = B.mat(mk2("menhir")); mg = B.mat(material("cpm2_glass_body", alpha=0.84)); G = (0.34, 0.92, 0.90, 1) if lit else (0.40, 0.64, 0.74, 1); k0 = 1.5 if lit else 1.0
    lathe(B, [(10.0, 0), (10.0, 1.4), (9.3, 2.0), (8.0, 2.4), (7.6, 6.2), (8.6, 7.0), (8.6, 8.2), (7.6, 8.6)], 8, ms, (0.62, 0.52, 0.44, 1), a0=math.pi / 8, smooth=False)
    for k in range(8): a = (k + 0.5) / 8 * TAU + math.pi / 8; o = Vector((math.cos(a), math.sin(a), 0)); lathe(B, [(1.25, 0), (0.9, 0.3), (0, 0.45)], 4, ms, mul(G, 1.4 if lit else 0.9), frame(o * 7.05 + Vector((0, 0, 4.4)), o), caps=(False, False), smooth=False)
    # a dancer in a long robe: the hem flares and folds, one hip out, both arms lifting the sun disc
    Z = [(5.6, 8.4), (5.2, 9.6), (3.9, 13.0), (3.0, 17.0), (2.35, 20.6), (1.75, 22.6), (2.3, 25.2), (2.75, 27.2), (2.0, 28.4), (0.85, 29.2), (0.8, 30.0)]
    fold = lambda k, i: 1 + (0.17 if k % 2 == 0 else -0.13) * max(0.0, 1 - i / 5.0)
    fs, rg = lathe(B, Z, 16, mg, G, caps=(True, True), rf=fold, sy=0.80)
    for i, ring in enumerate(rg):
        t = i / (len(rg) - 1); sx = 0.9 * math.sin(t * math.pi * 1.1); tw = 0.5 * t
        for k, v in enumerate(ring):
            v.co.x += sx; q = (1.25 if k % 2 == 0 else 0.62) if i < 5 else 1.0; q *= (0.72 + 0.55 * t) * k0; tint(B, v, (q, q, q))
    M = Matrix.Translation(Vector((0.35, -0.1, 31.9))); lathe(B, [(0.7, -2.2), (1.45, -1.2), (1.62, 0.1), (1.3, 1.3), (0.4, 1.95)], 10, mg, mul(G, 1.15 * k0), M)                       # head, hair drawn back in a fan of shards
    for k in range(5): a = -0.9 + k * 0.45; gem(B, (0.35, 0.5, 32.2), (math.sin(a) * 0.9, 0.9, math.cos(a) * 0.9), 3.4, 0.55, mg, mul(G, k0), seg=4)
    for s in (-1, 1):
        tube(B, [(s * 2.3 + 0.2, 0, 27.0), (s * 4.9, -0.5, 29.2), (s * 6.4, -0.6, 33.2), (s * 4.2, -0.5, 36.4)], [1.0, 0.85, 0.66, 0.42], mg, mul(G, 1.1 * k0), seg=7)
        for k in range(3): p = Vector((s * (5.0 + k * 0.6), -0.3, 29.6 + k * 1.5)); gem(B, p, (s * 0.75, 0.25, -0.9 + 0.2 * k), 5.6 - k * 1.1, 0.72, mg, mul(G, 0.9 * k0), seg=4, sharp=0.5)       # the sleeves hang as shards
    lathe(B, [(3.3, -0.4), (3.6, 0), (3.3, 0.4), (2.7, 0.25), (0, 0.7)], 16, mg, mul(G, 1.5 * k0), frame((0.1, -0.6, 36.4), (0, -1, 0)), caps=(False, False))
    fit(B, (-9.71, 0, -10), (9.71, 39.6, 10)); B.finish(name, ao=0.25, reach=4.0, rays=0.45, bounce=0.10)
@model
def lib_gl_statue(): statue("lib_gl_statue", False)
@model
def lib_gl_statue_lit(): statue("lib_gl_statue_lit", True)

@model
def lib_gl_console():
    B = Builder(); m = B.mat(mk2("steel")); ms = B.mat(mk2("scope")); OL, DK = (0.60, 0.64, 0.52, 1), (0.25, 0.27, 0.30, 1)
    slab(B, (0, 0, 13.0), (17.4, 8.4, 11.4), m, OL, bev=0.7, segs=1); B.quad([(-6.6, -4.4, 9.6), (3.8, -4.4, 9.6), (3.8, -4.4, 17.4), (-6.6, -4.4, 17.4)], (1.25, 1.25, 1.25, 1), ms, uvs=[(0, 0), (1, 0), (1, 1), (0, 1)])
    for c, s in (((-1.4, -4.6, 18.0), (12.0, 1.0, 1.0)), ((-1.4, -4.6, 9.0), (12.0, 1.0, 1.0)), ((-7.2, -4.6, 13.5), (1.0, 1.0, 9.6)), ((4.4, -4.6, 13.5), (1.0, 1.0, 9.6))): slab(B, c, s, m, DK, bev=0.25, segs=1)
    B.quad([(-7.8, -5.2, 19.3), (5.0, -5.2, 19.3), (4.4, -8.2, 18.6), (-7.2, -8.2, 18.6)], DK, m)                        # a sun hood over the glass
    for z, c in ((16.6, BRASS), (13.6, STEEL)): lathe(B, [(1.0, 0), (0.9, 0.9), (0.4, 1.0)], 9, m, c, frame((6.6, -4.1, z), (0, -1, 0)))
    for k in range(3): bolt(B, (5.8 + k * 0.9, -4.15, 10.4), (0, -1, 0), m, 0.42, (GREEN, AMBER, RED)[k])
    slab(B, (0, -6.0, 6.9), (17.0, 5.4, 1.6), m, OL, bev=0.35, segs=1)                                                   # the key shelf
    for j in range(2):
        for i in range(5): B.box((-5.6 + i * 2.8, -4.9 - j * 1.8, 7.95), (2.0, 1.2, 0.5), ((0.86, 0.84, 0.76, 1), (0.80, 0.42, 0.30, 1), (0.36, 0.66, 0.62, 1))[(i * 2 + j) % 5 % 3], m)
    for x, y in ((-7, -6), (7, -6), (-6, 3.4), (6, 3.4)): tube(B, [(x * 0.8, y * 0.8, 7.4), (x * 1.15, y * 1.1, 0.3)], [0.55, 0.42], m, DK, seg=5); lathe(B, [(0.9, 0), (0.7, 0.4)], 7, m, DK, Matrix.Translation(Vector((x * 1.16, y * 1.11, 0))))
    tube(B, [(3.0, 1.6, 18.4), (3.0, 1.6, 30.4)], [0.75, 0.55], m, STEEL, seg=7); lathe(B, [(1.3, 0), (1.3, 1.8)], 8, m, DK, Matrix.Translation(Vector((3.0, 1.6, 28.4))))
    D = Vector((0.30, -0.80, 0.52)).normalized(); M = frame((3.0, 1.0, 31.4), D); fs, rg = lathe(B, [(0.7, -0.6), (2.6, 0.0), (4.8, 1.2), (6.3, 2.9)], 15, m, (0.90, 0.92, 0.92, 1), M, caps=(True, False))         # the dish: ribbed, rimmed, a horn on three struts
    tube(B, [M @ Vector((math.cos(k / 15 * TAU) * 6.3, math.sin(k / 15 * TAU) * 6.3, 2.9)) for k in range(16)], 0.26, m, DK, seg=3, caps=False)
    for k in range(3): a = k / 3 * TAU + 0.4; tube(B, [M @ Vector((math.cos(a) * 5.0, math.sin(a) * 5.0, 1.6)), M @ Vector((0, 0, 6.2))], 0.15, m, STEEL, seg=4, caps=False)
    lathe(B, [(0.9, 5.4), (0.5, 6.4), (0.3, 6.8)], 8, m, (0.80, 0.30, 0.24, 1), M)
    tube(B, [(-6.6, 1.8, 18.4), (-6.7, 1.8, 36), (-7.0, 1.8, 51.8)], [0.34, 0.24, 0.12], m, STEEL, seg=5); ball(B, (-7.0, 1.8, 52.3), 0.6, m, RED, sub=1)
    for z in (28, 38): lathe(B, [(0.42, 0), (0.42, 0.7)], 6, m, DK, Matrix.Translation(Vector((-6.7, 1.8, z))))
    slab(B, (14.6, -1.2, 2.6), (6.6, 5.0, 5.0), m, (0.42, 0.46, 0.52, 1), bev=0.4, segs=1); tube(B, [(12.4, -1.2, 5.2), (13.0, -1.2, 6.4), (16.2, -1.2, 6.4), (16.8, -1.2, 5.2)], 0.25, m, DK, seg=4)
    for x, c in ((13.4, RED), (15.8, DK)): lathe(B, [(0.45, 0), (0.45, 0.6)], 6, m, c, frame((x, -3.7, 3.6), (0, -1, 0)))
    for q, c in ((0.0, (0.60, 0.20, 0.16, 1)), (0.9, (0.18, 0.18, 0.20, 1))): tube(B, [(13.4 + q * 2, -4.2, 3.5), (12.0 + q, -4.9, 0.6), (9.4, -4.2 + q, 0.35), (7.6, -1.0 + q, 0.6), (7.0, 1.0, 5.0), (7.2, 1.6, 8.0)], 0.26, m, c, seg=5)
    fit(B, (-9.0, -0.17, -9.0), (18.0, 53.0, 5.7)); B.finish("lib_gl_console", ao=0.3, reach=4.0, rays=0.5)

@model
def lib_gl_mirror():
    B = Builder(); m = B.mat(material("cpm2_obsidian_vc")); ms = m;                   # (one part for all that is solid: a room holds many mirrors)
    mg = B.mat(material("cpm2_glass_silver", alpha=0.42)); GO = (0.94, 0.72, 0.36, 1); rnd = random.Random(SEED2 + 9)
    slab(B, (0, 0, 1.3), (44, 8, 2.6), ms, (0.66, 0.60, 0.56, 1), bev=0.5, segs=1); slab(B, (0, 0, 3.3), (40, 5.6, 1.6), ms, (0.80, 0.74, 0.68, 1), bev=0.4, segs=1)
    for x in (-19.0, 19.0):                                           # fused-glass posts: twisted bundles of three rods, bound in gold
        for k in range(3): tube(B, [(x + math.cos(k / 3 * TAU + t * 3.6) * 0.95, math.sin(k / 3 * TAU + t * 3.6) * 0.95, 4 + t * 40) for t in [j / 7 for j in range(8)]], 1.05, m, (OBS, (0.20, 0.30, 0.38, 1), (0.28, 0.44, 0.52, 1))[k], seg=5, caps=False)
        for z in (5, 23.5, 43): lathe(B, [(2.1, 0), (2.4, 0.4), (2.4, 1.1), (2.1, 1.5)], 8, m, GO, Matrix.Translation(Vector((x, 0, z))))
        for k in range(5): a = k / 5 * TAU; gem(B, (x, 0, 44), (math.cos(a) * 0.55, math.sin(a) * 0.45, 1), (7.6, 5.0, 6.0, 4.4, 5.4)[k], 1.0, m, GLASS, seg=4)
    for z, s in ((5.0, 1), (44.0, -1)): slab(B, (0, 0, z), (36, 2.4, 2.0), m, OBS, bev=0.6, segs=1); slab(B, (0, -1.1, z + s * 1.1), (34.4, 0.7, 0.5), m, GO, bev=0.1, segs=1)
    for x in (-17.0, 17.0): slab(B, (x, -1.1, 24.5), (0.5, 0.7, 38), m, GO, bev=0.1, segs=1)
    for k in range(7): a = (k - 3) * 0.36; gem(B, (math.sin(a) * 2.4, 0, 44.8), (math.sin(a) * 1.3, 0, 1), 6.8 - abs(k - 3) * 1.1, 0.9, m, GLASS_LT if k == 3 else GLASS, seg=5)                     # a crest
    V = [[(-16.8 + 33.6 * i / 4, -0.2 - 0.25 * math.sin(i / 4 * math.pi), 6.2 + 37 * j / 5) for i in range(5)] for j in range(6)]      # the pane: silver, a sky sheen running across it, a dark foot
    vs = [[B.bm.verts.new(p) for p in r] for r in V]
    for j in range(5):
        for i in range(4):
            f = B.bm.faces.new((vs[j][i], vs[j][i + 1], vs[j + 1][i + 1], vs[j + 1][i])); f.material_index = mg; f.smooth = True; B.facecol[f] = (0.80, 0.94, 1.02, 1)
    for j in range(6):
        for i in range(5): t = math.exp(-((i - 0.4 - j * 0.55) / 0.75) ** 2); q = 0.66 + 0.09 * j + 0.75 * t; tint(B, vs[j][i], (q, q, q))
    fit(B, (-22, 0, -4), (22, 52, 4)); B.finish("lib_gl_mirror", ao=0.25, reach=4.0, rays=0.45, bounce=0.10)

@model
def lib_gl_arch():
    rnd = random.Random(SEED2 + 10); B = Builder(); ms = B.mat(mk2("menhir")); mg = B.mat(material("cpm2_glass_shard", alpha=0.86))
    for s in (-1, 1):                                                 # grown pillars: a main prism with lesser ones about its foot, all leaning in to carry the arch
        c = Vector((s * 34, 0, 0))
        for k, (dx, dy, lean, L, r) in enumerate(((0, 0, -0.10, 41, 3.2), (2.9, 1.2, 0.03, 30, 2.3), (-2.0, -2.2, -0.05, 24, 1.9), (3.6, -2.0, 0.22, 17, 1.7), (-2.6, 2.2, -0.20, 13, 1.4))):
            gem(B, c + Vector((s * dx, dy, -0.5)), (s * lean, dy * 0.02, 1), L, r, mg, GLASS if k % 2 == 0 else (0.52, 0.80, 0.86, 1), a0=k * 0.7, sharp=0.86 if k == 0 else 0.72)
        for k in range(5): a = k / 5 * TAU + 0.3; rock_mass(B, c + Vector((math.cos(a) * 4.6, math.sin(a) * 3.2, -0.4)), (2.1, 1.6), 1.8, ms, (0.62, 0.56, 0.52, 1), rnd, sub=1, amp=0.3) if k < 4 else None
    N = 11
    for i in range(N):                                                # the arch: wedge shards set side by side like voussoirs, the key one longest
        t = (i + 0.5) / N; a = math.pi * (0.93 - 0.86 * t); p = Vector((math.cos(a) * 32.5, 0.5 * math.sin(i * 2.1), 33 + math.sin(a) * 10.5)); o = Vector((math.cos(a) * 0.5, 0, 1)).normalized(); h = 5.4 + (3.4 if i == N // 2 else 0) + 0.8 * (i % 2)
        x = Vector((o.z, 0, -o.x)); w = 3.35; col = GLASS if i % 2 else (0.56, 0.86, 0.92, 1); y0 = 2.3 + 0.4 * (i % 3)
        vb = [B.bm.verts.new(p + x * sx * w * 0.80 + Vector((0, sy * y0 * 0.8, 0)) - o * (1.8 + (1.5 if i == N // 2 else 0.4 * (i % 2)))) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; vt = [B.bm.verts.new(p + x * sx * w + Vector((0, sy * y0, 0)) + o * (h - 1.8)) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        ap = B.bm.verts.new(p + o * (h + 0.6)); an = B.bm.verts.new(p - o * (3.4 + (2.5 if i == N // 2 else 0)))
        for v in vb: tint(B, v, (0.62, 0.62, 0.62))
        for v in vt: tint(B, v, (1.1, 1.1, 1.1))
        tint(B, ap, (1.6, 1.6, 1.6)); tint(B, an, (1.3, 1.3, 1.3))
        for k in range(4):
            k2 = (k + 1) % 4
            for q, g in (((vb[k], vb[k2], vt[k2], vt[k]), 0.80 + 0.12 * k), ((vt[k], vt[k2], ap), 1.2), ((vb[k2], vb[k], an), 0.7)): f = B.bm.faces.new(q); f.material_index = mg; B.facecol[f] = mul(col, g)
    for x, z, L in ((-22, 38.4, 5.6), (-13, 40.8, 4.2), (13.5, 40.6, 5.0), (23, 37.8, 3.8)): gem(B, (x, 0, z), (0.03, 0, -1), L, 0.8, mg, GLASS_LT, seg=5, foot=0.8)                                  # icicles of glass
    fit(B, (-40.87, -0.27, -5.66), (40.87, 51.73, 10.03 * 0 + 5.9)); B.finish("lib_gl_arch", ao=0.2, reach=5.0, rays=0.4, bounce=0.10)

def node(name, lit):
    B = Builder(); ms = B.mat(mk2("menhir")); m = ms; mg = B.mat(material(name + "_glass", alpha=0.90 if lit else 0.85)); G = (1.9, 1.35, 0.50, 1) if lit else (0.34, 0.54, 0.62, 1); BZ = (0.70, 0.52, 0.32, 1)
    lathe(B, [(9.0, 0), (9.0, 1.5), (8.2, 2.2), (7.0, 2.6), (6.6, 4.6), (7.2, 5.2), (6.4, 5.8)], 6, ms, (0.58, 0.50, 0.44, 1), smooth=False, a0=math.pi / 6 * 3)
    lathe(B, [(5.2, 5.4), (5.5, 6.0), (5.0, 6.6), (4.0, 6.4)], 14, m, BZ, caps=(False, False))
    for k in range(6): a = k / 6 * TAU + math.pi / 6; o = Vector((math.cos(a), math.sin(a), 0)); tube(B, [o * 5.2 + Vector((0, 0, 5.8)), o * 5.4 + Vector((0, 0, 8.4)), o * 3.6 + Vector((0, 0, 11.0))], [0.62, 0.50, 0.12], m, BZ, seg=5); ball(B, o * 7.3 + Vector((0, 0, 3.6)), 0.7, m, mul(G, 1.2) if lit else (0.20, 0.28, 0.32, 1), sub=1)     # bronze claws, a stud under each
    gem(B, (0, 0, 5.6), (0.04, 0.02, 1), 21, 3.3, mg, G, foot=0.55 if lit else 0.40, tip=1.7, sharp=0.74)
    for k, (a, L, r, t) in enumerate(((0.5, 12.5, 1.6, 0.42), (2.2, 10.0, 1.4, 0.55), (3.9, 13.5, 1.6, 0.36), (5.4, 9.0, 1.3, 0.62))): gem(B, (math.cos(a) * 1.8, math.sin(a) * 1.8, 5.6), (math.cos(a) * t, math.sin(a) * t, 1), L, r, mg, mul(G, 0.9 + 0.08 * k), a0=k, foot=0.55 if lit else 0.40)
    fit(B, (-7.79, 0, -9), (7.79, 26.5, 9)); B.finish(name, ao=0.25, reach=4.0, rays=0.4, bounce=0.18 if lit else 0.08)
@model
def lib_gl_node(): node("lib_gl_node", False)
@model
def lib_gl_node_lit(): node("lib_gl_node_lit", True)

@model
def lib_meteorite():
    rnd = random.Random(SEED2 + 11); B = Builder(); m = B.mat(mk2("meteor")); mc = B.mat(material("cpm2_star_vc")); CY = (0.42, 1.45, 1.6, 1)
    fs = rock_mass(B, (0, 0.2, 0), (7.2, 6.4), 6.8, m, (1.5, 1.45, 1.42, 1), rnd, sub=3, amp=0.34, facet=False, flat=0.06); vs = list({v for f in fs for v in f.verts}); D = [Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 0.6), rnd.uniform(-0.1, 1))).normalized() for _ in range(13)]
    for v in vs:                                                      # thumb-print dents pressed in by the fall
        c = Vector((0, 0.2, 2.4)); d = (v.co - c); n = d.normalized()
        for q in D:
            a = n.dot(q)
            if a > 0.90: k = (a - 0.90) / 0.10; v.co -= n * 1.15 * k; tint(B, v, (1 - 0.45 * k,) * 3)
    for p, d, L in (((-3.6, -4.6, 3.4), (-0.5, -0.8, 0.5), 3.0), ((-2.4, -5.0, 4.0), (-0.1, -0.8, 0.8), 2.2), ((-4.6, -4.0, 2.6), (-0.9, -0.5, 0.2), 2.0), ((4.6, -3.2, 3.6), (0.8, -0.5, 0.7), 2.6), ((5.0, -2.2, 2.6), (1.0, -0.2, 0.3), 1.7), ((1.0, 1.0, 7.0), (0.1, -0.1, 1), 1.9)): gem(B, p, d, L, 0.55, mc, CY, seg=5, foot=0.7)
    for P in (((-4.2, -4.9, 3.0), (-2.0, -6.1, 2.2), (0.2, -6.2, 2.8), (1.6, -6.0, 1.6)), ((0.2, -6.2, 2.8), (1.0, -5.9, 4.4), (2.6, -5.0, 5.2))): tube(B, [Vector(p) * 0.985 for p in P], [0.10, 0.26, 0.24, 0.06][:len(P)], mc, CY, seg=4, caps=False)      # a seam of the same light
    for k in range(11): a = k / 11 * TAU + rnd.uniform(-0.2, 0.2); q = rnd.uniform(8.0, 10.2); s = rnd.uniform(0.45, 1.15); rock_mass(B, (math.cos(a) * q, math.sin(a) * q, -0.15), (s, s * 0.8), s * 0.8, m, (1.3, 1.15, 1.0, 1), rnd, sub=1, amp=0.3) if k % 2 == 0 else tri_fan(B, [(math.cos(a) * q + dx, math.sin(a) * q + dy, z) for dx, dy, z in ((-0.6, -0.3, 0), (0.6, -0.4, 0), (0.1, 0.1, 0.8))], m, (1.2, 1.1, 1.0, 1))
    fit(B, (-10.43, 0, -9.62), (10.26, 8.51, 11.23)); B.finish("lib_meteorite", ao=0.45, reach=4.0)

# ---- the breeding rooms --------------------------------------------------------------------------------------------------------------------
@model
def lib_egg_crib():
    B = Builder(); m = B.mat(mk2("steel")); mc = B.mat(mk2("canvas")); mg = B.mat(material("cpm2_glass_bulb", alpha=0.80)); BL, DK, VI = (0.46, 0.52, 0.64, 1), (0.24, 0.26, 0.32, 1), (1.35, 0.72, 1.9, 1)
    for x in (-8.4, 8.4):
        for y in (-5.4, 5.4): tube(B, [(x, y, 1.0), (x, y, 11.4)], 0.55, m, BL, seg=6); ball(B, (x, y, 11.7), 0.75, m, STEEL, sub=1); lathe(B, [(0.8, -0.35), (0.8, 0.35)], 8, m, DK, frame((x, y, 0.8), (1, 0, 0)))    # castors
    for y in (-5.4, 5.4):
        for z in (7.0, 10.6): tube(B, [(-8.4, y, z), (8.4, y, z)], 0.38, m, BL, seg=5, caps=False)
        for k in range(7): x = -6.3 + k * 2.1; tube(B, [(x, y, 7.0), (x, y, 10.6)], 0.20, m, STEEL, seg=4, caps=False)
    for x in (-8.4, 8.4):
        for z in (7.0, 10.6): tube(B, [(x, -5.4, z), (x, 5.4, z)], 0.38, m, BL, seg=5, caps=False)
    slab(B, (0, 0, 4.6), (16.4, 10.4, 3.0), m, BL, bev=0.4, segs=1); B.box((0, -5.3, 4.6), (7.0, 0.3, 1.6), DK, m)                   # the heater tray, its little readout
    for k in range(4): B.box((-2.4 + k * 1.6, -5.5, 4.6), (0.9, 0.1, 0.7), (GREEN, GREEN, AMBER, (0.3, 0.3, 0.34, 1))[k], m)
    slab(B, (0, 0, 7.5), (15.4, 9.6, 2.4), mc, (0.92, 0.90, 0.98, 1), bev=0.8, segs=2)
    fs, rg = lathe(B, [(4.8, 8.4), (4.9, 9.6), (4.0, 10.3), (3.1, 9.8), (2.6, 9.0)], 14, mc, (0.80, 0.66, 0.96, 1), rf=lambda k, i: 1.05 if k % 2 else 0.95, caps=(False, False), tile=10)     # a nest of folded blanket
    egg(B, (0, 0, 8.8), 2.75, 7.2, mc, (1.15, 1.10, 0.98, 1), (0.52, 0.40, 0.70), 3.1, seg=12)
    tube(B, [(-7.6, 4.6, 6.0), (-7.6, 4.6, 21.0), (-6.6, 4.0, 23.6), (-3.4, 2.0, 24.8), (0, 0, 24.6)], 0.5, m, DK, seg=6); lathe(B, [(0.7, 24.8), (1.0, 24.2), (3.4, 21.6), (3.2, 21.6), (0.9, 23.8)], 12, m, DK, caps=(False, False))    # the lamp on its arm
    ball(B, (0, 0, 21.6), 1.55, mg, VI, sub=2, sq=1.1)
    fit(B, (-9.5, 0, -6.5), (9.5, 25.6, 6.5)); B.finish("lib_egg_crib", ao=0.32, reach=4.0, rays=0.5)

@model
def lib_incubator_rack():
    B = Builder(); m = B.mat(mk2("plate")); mg = B.mat(material("cpm2_glass_dome", alpha=0.26)); FR, DK, CO = (0.40, 0.46, 0.56, 1), (0.22, 0.24, 0.29, 1), (1.7, 0.72, 0.30, 1)
    for x in (-19.4, 19.4):
        for y in (-6.4, 6.4): B.box((x, y, 16.6), (2.0, 2.0, 33.0), FR, m, bevel=0.2)
        B.box((x, 0, 18), (0.7, 11, 29), (0.52, 0.58, 0.66, 1), m)
    B.quad([(-18.6, 6.6, 1), (18.6, 6.6, 1), (18.6, 6.6, 32), (-18.6, 6.6, 32)], (0.46, 0.52, 0.60, 1), m); slab(B, (0, 0, 33.2), (41, 15, 2.0), m, FR, bev=0.4, segs=1)
    COL = (((0.98, 0.92, 0.80, 1), (0.42, 0.60, 0.42)), ((0.80, 0.90, 1.0, 1), (0.36, 0.46, 0.78)), ((1.0, 0.82, 0.78, 1), (0.76, 0.34, 0.32)), ((0.96, 0.92, 0.70, 1), (0.62, 0.44, 0.24)), ((0.88, 0.80, 0.98, 1), (0.46, 0.30, 0.62)), ((0.92, 0.96, 0.90, 1), (0.30, 0.58, 0.58)))
    for j, z in enumerate((3.4, 18.2)):
        slab(B, (0, 0, z), (38, 13.6, 1.8), m, FR, bev=0.3, segs=1); B.box((0, -6.95, z), (36, 0.2, 1.0), DK, m)
        B.box((0, 0, z + 13.0), (37, 2.2, 0.5), (1.9, 1.75, 1.45, 1), m)                                                       # a warm strip light over each tier
        for i in range(3):
            x = (i - 1) * 12.2; T = Matrix.Translation(Vector((x, 0, z + 0.9))); c, sp = COL[j * 3 + i]
            lathe(B, [(5.0, 0), (4.9, 1.4), (4.5, 1.7), (3.0, 1.5)], 9, m, DK, T, caps=(False, False)); lathe(B, [(4.1, 1.62), (3.7, 2.1), (3.2, 1.6)], 9, m, CO, T, caps=(False, False))   # the glowing coil
            egg(B, (x, 0, z + 1.8), 2.7, 6.8, m, c, sp, j * 3 + i + 0.7, seg=7)
            lathe(B, [(4.5, 1.6), (4.6, 5.0), (3.7, 8.8), (0.5, 11.0)], 9, mg, (0.86, 0.96, 1.0, 1), T, caps=(False, False)); lathe(B, [(0.7, 10.8), (0.0, 11.7)], 5, m, STEEL, T, caps=(False, False))
            for k in range(3): B.box((x - 1.4 + k * 1.4, -7.1, z), (0.7, 0.12, 0.6), (GREEN, AMBER if (i + j) % 2 else GREEN, (0.34, 0.38, 0.40, 1))[k], m)
    tube(B, [(20.2, 2.0, 4.0), (22.6, 2.0, 4.0), (22.6, 2.0, 28.0), (20.2, 2.0, 28.0)], 0.9, m, (0.80, 0.52, 0.34, 1), seg=7); lathe(B, [(1.2, 0), (1.2, 1.0)], 8, m, DK, Matrix.Translation(Vector((22.6, 2.0, 15)))); lathe(B, [(1.5, 0), (1.5, 0.6)], 9, m, (1.2, 1.15, 1.0, 1), frame((22.6, 1.0, 20.5), (0, -1, 0)))
    fit(B, (-20.5, 0, -7.5), (23.64, 34.2, 7.5)); B.finish("lib_incubator_rack", ao=0.3, reach=4.0, rays=0.4, bounce=0.05)

# ---- ranch, road and camp --------------------------------------------------------------------------------------------------------------------
@model
def lib_mailbox_post():
    rnd = random.Random(SEED2 + 14); B = Builder(); mw = B.mat(matc("wood")); m = B.mat(matc("steel")); BL, RD = (0.34, 0.54, 0.72, 1), (0.86, 0.22, 0.18, 1)
    slab(B, (0, 0, 7.0), (1.3, 1.3, 14.4), mw, W9, bev=0.16, segs=1); lathe(B, [(1.05, 14.0), (0.0, 14.6)], 4, mw, G7, a0=math.pi / 4, caps=(False, False), smooth=False)
    slab(B, (3.4, 0.05, 12.8), (6.6, 0.5, 1.9), mw, W1, bev=0.12, segs=1); tri_fan(B, [(6.4, -0.2, 11.6), (7.4, -0.2, 12.8), (6.4, -0.2, 14.0)], mw, W1); tube(B, [(0.5, 0, 10.2), (2.6, 0, 11.8)], 0.2, m, STEEL_DK, seg=4)
    for k, (w, z) in enumerate(((3.6, 13.1), (2.6, 12.45))): B.box((3.2, -0.23, z), (w, 0.08, 0.24), (0.32, 0.20, 0.14, 1), mw)                                       # carved lines on the board
    prof = [(-1.45, 0.0), (-1.45, 1.5), (-1.12, 2.35), (-0.45, 2.8), (0.45, 2.8), (1.12, 2.35), (1.45, 1.5), (1.45, 0.0)]; rows = []
    for y in (0.5, -0.4, -3.5): rows.append([B.bm.verts.new((x, y, 8.1 + z)) for x, z in prof])
    for a, b in zip(rows, rows[1:]):
        for k in range(8): f = B.bm.faces.new((a[k], a[(k + 1) % 8], b[(k + 1) % 8], b[k])[::-1]); B.tag([f], BL, m, "side", 0.4); f.smooth = k in (1, 2, 3, 4, 5)
    for r, y, c in ((rows[0], 0.5, BL), (rows[2], -3.5, mul(BL, 1.15))): f = B.bm.faces.new(r if y < 0 else r[::-1]); B.tag([f], c, m, "side", 0.4)
    tube(B, [(x * 1.03, -3.5, 8.1 + z * 1.02) for x, z in prof] + [(-1.5, -3.5, 8.1)], 0.13, m, (0.86, 0.84, 0.78, 1), seg=4, caps=False); lathe(B, [(0.28, 0), (0.24, 0.35)], 6, m, BRASS, frame((0, -3.6, 10.3), (0, -1, 0))); B.box((0, -3.62, 9.2), (1.5, 0.08, 0.3), (0.10, 0.16, 0.22, 1), m)
    B.box((0, -1.5, 7.9), (1.6, 3.8, 0.4), G7, mw); tube(B, [(0, -0.6, 5.6), (0, -2.6, 7.8)], 0.22, m, STEEL_DK, seg=4)
    B.box((1.62, -2.6, 9.9), (0.16, 0.24, 2.2), RD, m); B.box((1.62, -2.1, 10.7), (0.16, 1.2, 0.7), RD, m); bolt(B, (1.6, -2.6, 9.0), (1, 0, 0), m, 0.2)
    for k in range(5): a = k / 5 * TAU + 0.4; rock_mass(B, (math.cos(a) * 1.1, 0.1 + math.sin(a) * 0.75, -0.05), (0.52, 0.42), 0.55, m, (0.80, 0.72, 0.62, 1), rnd, sub=1, amp=0.3)
    fit(B, (-2, 0, -1), (7, 14.6, 4)); B.finish("lib_mailbox_post", ao=0.3, reach=2.0)

@model
def lib_roof_tank():
    B = Builder(); mw = B.mat(mk2("wood")); m = B.mat(mk2("steel")); IR = (0.34, 0.32, 0.33, 1); S = 18
    for x in (-4.3, 4.3):
        for y in (-4.3, 4.3): slab(B, (x, y, 3.0), (1.0, 1.0, 6.0), mw, G7, bev=0.12, segs=1); B.box((x, y, 0.2), (1.7, 1.7, 0.4), IR, m)
    for y in (-4.3, 4.3): tube(B, [(-4.3, y, 0.8), (4.3, y, 5.2)], 0.24, mw, G8, seg=4); tube(B, [(4.3, y, 0.8), (-4.3, y, 5.2)], 0.24, mw, G8, seg=4)
    for x in (-4.3, 4.3): tube(B, [(x, -4.3, 0.8), (x, 4.3, 5.2)], 0.24, mw, G8, seg=4)
    for k in range(5): B.box((0, -4.6 + k * 2.3, 6.2), (11.4, 1.5, 0.55), W9 if k % 2 else W1, mw)
    fs, rg = lathe(B, [(5.15, 6.5), (5.3, 10.5), (5.15, 15.0)], S, mw, W1, caps=(False, False), smooth=False)                    # staves: each its own tone, gaps between
    for i, f in enumerate(fs):
        k = i % S; B.facecol[f] = mul((1.0, 0.92, 0.84, 1), 0.78 + 0.10 * ((k * 5) % 4))
        for l in f.loops: c = l.vert.co; l[B.uv].uv = (c.z / 26 + k * 0.37, (k * 0.31) % 1 + (0.13 if l.vert in (rg[0][(k + 1) % S], rg[1][(k + 1) % S], rg[2][(k + 1) % S]) else 0))
    for z, r in ((7.2, 5.32), (9.6, 5.42), (12.2, 5.38), (14.4, 5.30)): lathe(B, [(r, z), (r, z + 0.42)], S, m, IR, caps=(False, False))
    ms = B.mat(mk2("shingle")); fs, _ = lathe(B, [(6.0, 14.8), (6.1, 15.1), (3.2, 17.5), (0.7, 19.5)], 12, ms, (1.0, 0.86, 0.78, 1), caps=(True, True), tile=12, smooth=False)
    lathe(B, [(0.8, 19.3), (0.9, 19.7), (0.3, 20.0), (0.0, 20.4)], 7, m, IR, caps=(False, False)); slab(B, (2.4, -3.9, 16.5), (2.0, 0.4, 2.0), mw, G7, bev=0.1, segs=1, M=None)
    tube(B, [(0, -5.0, 7.8), (0, -5.7, 7.6), (0, -5.7, 0.6)], 0.42, m, (0.60, 0.42, 0.32, 1), seg=6); lathe(B, [(0.7, 0), (0.7, 0.4)], 7, m, RED, frame((0, -5.9, 5.0), (0, -1, 0)))
    for x in (-3.6, -2.0): tube(B, [(x, -5.6, 0.2), (x, -5.4, 15.4)], 0.17, m, STEEL, seg=4)
    for k in range(7): B.box((-2.8, -5.5, 1.6 + k * 2.0), (1.7, 0.22, 0.22), STEEL, m)
    fit(B, (-6.11, 0, -6.2), (6.11, 20.4, 6.2)); B.finish("lib_roof_tank", ao=0.35, reach=4.0)

@model
def lib_hay_bales():
    rnd = random.Random(SEED2 + 16); B = Builder(); m = B.mat(mk2("straw")); TW = (0.52, 0.30, 0.16, 1)
    def bale(c, rot, tone):
        R = Matrix.Translation(Vector(c)) @ Matrix.Rotation(rot, 4, "Z"); fs = slab(B, (0, 0, 2.95), (8.5, 6.2, 5.8), m, tone, bev=0.7, segs=2)
        for v in {v for f in fs for v in f.verts}:                    # squeezed where the twine bites, bulging between, never quite square
            q = 0.34 * math.cos(v.co.x * 2.05) - 0.10; v.co.y *= 1 + q * 0.10; v.co.z = 2.95 + (v.co.z - 2.95) * (1 + q * 0.09) + 0.14 * noise.noise(v.co * 0.6 + Vector((c[0], 0, 0))); v.co = R @ v.co
        for x in (-1.55, 1.55):
            P = [R @ Vector((x, y, z)) for y, z in ((-3.02, 0.7), (-3.02, 5.3), (-2.3, 5.80), (2.3, 5.80), (3.02, 5.3), (3.02, 0.7))]; tube(B, P, 0.13, m, TW, seg=4, caps=False)
        for k in range(5): p = R @ Vector((rnd.choice((-4.2, 4.2)), rnd.uniform(-2.6, 2.6), rnd.uniform(0.6, 5.2))); tuft(B, p, 0.9, m, (1.2, 1.12, 0.9, 1), rnd, 3)
    for k, x in enumerate((-9.0, 0.1, 9.0)): bale((x, 0.2 + 0.4 * (k % 2), 0), rnd.uniform(-0.05, 0.05), (W1, W9, (1.08, 1.04, 0.94, 1))[k])
    for k, x in enumerate((-4.6, 4.7)): bale((x, 0.5, 6.0), rnd.uniform(-0.08, 0.08), (W9, W1)[k])
    bale((0.4, 0.6, 12.0), 0.14, (1.08, 1.04, 0.94, 1))
    for k in range(9): a = rnd.uniform(-3.0, -0.1); tuft(B, (math.cos(a) * 11.0, math.sin(a) * 2.6 - 1.5, 0.05), 1.6, m, (1.15, 1.05, 0.8, 1), rnd, 4)
    fit(B, (-13.51, -0.10, -10.24), (13.73, 18.1, 4.0)) if False else fit(B, (-13.51, 0, -4.6), (13.73, 18.1, 4.0)); B.finish("lib_hay_bales", ao=0.4, reach=4.0)

@model
def lib_wagon():
    B = Builder(); mw = B.mat(mk2("wood")); mc = B.mat(mk2("canvas")); m = mw; PT, IR = (0.46, 0.66, 0.62, 1), (0.34, 0.32, 0.33, 1)
    for k in range(4): B.box((-4.0 + k * 2.7, 1.0, 6.4), (2.5, 25.0, 0.6), W9 if k % 2 else W1, mw)                              # bed, painted plank sides, ends
    for s in (-1, 1):
        for k in range(3): B.box((s * 5.5, 1.0, 7.7 + k * 1.5), (0.5, 25.4, 1.36), PT if k != 1 else mul(PT, 0.86), mw)
        for y in (-10, 1, 13): B.box((s * 5.9, y, 8.8), (0.5, 0.8, 5.6), G7, mw)
        for y, r in ((-7.2, 4.0), (9.0, 4.9)): wheel(B, (s * 7.4, y, r), r, mw, 8 if r < 4.5 else 10, side=(s, 0, 0))
    for y in (-11.6, 13.6):
        for k in range(3): B.box((0, y, 7.7 + k * 1.5), (10.8, 0.5, 1.36), PT, mw)
    for y, r in ((-7.2, 4.0), (9.0, 4.9)): B.box((0, y, r), (15.0, 1.0, 1.0), G7, mw); B.box((0, y, r + 1.4), (8.0, 1.6, 1.8), G7, mw)
    H = 11; ys = [-12.6, -11.2, -8.6, -6.2, -3.6, -1.1, 1.4, 4.0, 6.5, 9.0, 11.5, 14.0, 15.4]; rows = []                                     # the bonnet: canvas over six hoops, sagging between them, drawn in at the ends
    for i, y in enumerate(ys):
        e = 0.90 if i in (0, len(ys) - 1) else 1.0; sag = 0.955 if i % 2 == 0 and 0 < i < len(ys) - 1 else 1.0
        rows.append([B.bm.verts.new((math.cos(a) * 6.5 * e * (sag if 0 < k < H - 1 else 1), y, 11.0 + math.sin(a) ** 0.85 * 10.4 * e * sag if 0 < k < H - 1 else 10.6)) for k, a in enumerate([math.pi * j / (H - 1) for j in range(H)])])
    for i in range(len(ys) - 1):
        for k in range(H - 1):
            f = B.bm.faces.new((rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k])[::-1]); f.material_index = mc; f.smooth = True; B.facecol[f] = W1
            for l, (ii, kk) in zip(f.loops, ((i + 1, k), (i + 1, k + 1), (i, k + 1), (i, k))): l[B.uv].uv = (ys[ii] / 26, kk * 3.0 / 26)
    for i, r in enumerate(rows):
        for v in r: tint(B, v, (0.72, 0.70, 0.66) if i % 2 == 0 else (1.06, 1.05, 1.02))
    for y in (-11.2, 14.0): tube(B, [(math.cos(math.pi * j / 10) * 6.35, y, 10.6 + math.sin(math.pi * j / 10) ** 0.85 * 10.6) for j in range(11)], 0.30, mw, G8, seg=3, caps=False)
    B.box((0, -13.4, 9.4), (9.6, 2.2, 0.5), W1, mw); B.box((0, -13.9, 6.6), (9.6, 2.0, 0.4), G8, mw)                               # driver's seat and foot board
    tube(B, [(0, -9, 4.0), (0, -16, 3.0), (0, -31.6, 1.4)], [0.62, 0.55, 0.42], mw, W9, seg=6); B.box((0, -30.0, 1.9), (8.6, 0.8, 0.7), G8, mw); lathe(B, [(0.7, 0), (0.7, 0.8)], 7, m, IR, frame((0, -31.3, 1.4), (0, -1, 0)))
    for x in (-3.8, 3.8): lathe(B, [(0.5, -0.1), (0.75, 0.0), (0.5, 0.1)], 7, m, IR, frame((x, -30.0, 1.2), (0, 1, 0)), caps=(False, False))
    slab(B, (6.6, -2.0, 7.4), (1.8, 3.4, 4.4), mw, (0.74, 0.60, 0.46, 1), bev=0.4, segs=1); lathe(B, [(0.85, 0), (1.0, 0.4), (0.7, 1.6), (0.3, 2.2)], 7, m, BRASS, Matrix.Translation(Vector((-6.6, -12.4, 7.6))))                       # a water keg, a lantern
    fit(B, (-8.25, 0, -16), (9.0, 21.5, 32.1)); B.finish("lib_wagon", ao=0.35, reach=5.0)

@model
def lib_trough():
    B = Builder(); mw = B.mat(mk2("wood")); m = B.mat(mk2("steel")); mv = B.mat(material("cpm2_water_vc")); IR = (0.34, 0.32, 0.33, 1)
    for s in (-1, 1):
        for k in range(3): y0, z0 = 3.0 + 0.35 * k, 3.6 + k * 1.75; fs = B.box((0, s * y0, z0), (27.6, 0.55, 1.66), (W1, W9, (1.08, 1.0, 0.9, 1))[k], mw, bevel=0.10)
        for k in range(3): B.box((s * 13.4, 0, 3.6 + k * 1.75), (0.6, 5.9 + 0.7 * k, 1.66), (W9, W1, W9)[k], mw, bevel=0.10)
        B.box((0, s * 4.0, 8.35), (28.8, 0.8, 0.55), G8, mw, bevel=0.1); B.box((s * 14.0, 0, 8.35), (0.8, 8.0, 0.55), G8, mw, bevel=0.1)
        for y in (-3.0, 3.0): tube(B, [(s * 11.0, y * 1.25, 0), (s * 10.6, y * 0.95, 5.4)], [0.75, 0.68], mw, G7, seg=5)
        B.box((s * 11.0, 0, 1.9), (0.8, 6.4, 0.8), G7, mw)
        for x in (-6.4, 6.4): P = [(x, s * 0.2, 2.45), (x, s * 3.25, 2.5), (x, s * 4.15, 8.0)]; tube(B, P, 0.22, m, IR, seg=4)
    B.box((0, 0, 2.8), (27, 5.6, 0.5), G7, mw); N = 8; W = [[B.bm.verts.new((-13.1 + 26.2 * i / N, y, 7.35 + 0.10 * math.sin(i * 2.3 + j * 1.7))) for j, y in enumerate((-3.6, -1.2, 1.2, 3.6))] for i in range(N + 1)]
    for i in range(N):
        for j in range(3): f = B.bm.faces.new((W[i][j], W[i + 1][j], W[i + 1][j + 1], W[i][j + 1])); f.material_index = mv; f.smooth = True; B.facecol[f] = (0.42, 0.70, 0.80, 1)
    for i in range(N + 1):
        for j in range(4): t = noise.noise(Vector((i * 0.55, j * 0.8, 2.0))); q = 0.72 + 0.10 * (1.5 - abs(j - 1.5)) + (0.75 * t if t > 0 else 0.25 * t); tint(B, W[i][j], (q, q, q))
    tube(B, [(12.2, 4.6, 2.0), (12.2, 4.6, 8.8), (12.2, 3.4, 8.9), (12.2, 2.6, 8.3)], 0.36, m, (0.62, 0.46, 0.36, 1), seg=6)
    fit(B, (-14.4, 0, -4.4), (14.4, 8.9, 4.4)); B.finish("lib_trough", ao=0.35, reach=3.5, rays=0.55)

@model
def lib_camp_tent():
    rnd = random.Random(SEED2 + 18); B = Builder(); mc = B.mat(mk2("canvas")); mw = B.mat(mk2("wood")); OL = (0.72, 0.74, 0.50, 1); IN = (0.26, 0.24, 0.18, 1); y0, y1 = -11.5, 13.6; NY, NK = 7, 5
    def side(s, inn):
        g = []
        for i in range(NY + 1):
            t = i / NY; r = []
            for k in range(NK + 1):
                u = k / NK; sag = 0.9 * math.sin(u * math.pi) * (0.6 + 0.5 * math.sin(t * math.pi * 3) ** 2) + 0.5 * math.sin(t * math.pi) * (1 - u); w = 11.2 * u ** 0.96 + (0.45 if k == NK else 0)
                r.append(B.bm.verts.new((s * (w - sag * 0.55 - (0.25 if inn else 0)), y0 + (y1 - y0) * t, 15.4 * (1 - u) - sag * 0.8 + 0.1 - (0.3 if inn else 0))))
            g.append(r)
        for i in range(NY):
            for k in range(NK):
                q = (g[i][k], g[i][k + 1], g[i + 1][k + 1], g[i + 1][k]); f = B.bm.faces.new(q if (s > 0) == (not inn) else q[::-1]); f.material_index = mc; f.smooth = True; B.facecol[f] = IN if inn else OL
                for l in f.loops: c = l.vert.co; l[B.uv].uv = (c.y / 26, (c.z * 1.25) / 26)
        if not inn:
            for i in range(NY + 1):
                for k in range(NK + 1): q = (1.10 - 0.09 * k) * (0.90 if i % 2 else 1.05); tint(B, g[i][k], (q, q, q))
        return g
    for s in (-1, 1): side(s, False); side(s, True)
    f = B.quad([(11, y1, 0.1), (-11, y1, 0.1), (0, y1, 15.3), (0, y1, 15.3001)], mul(OL, 0.8), mc) if False else tri_fan(B, [(11, y1, 0.1), (-11, y1, 0.1), (0, y1, 15.3)], mc, mul(OL, 0.82), 26)
    for s in (-1, 1):                                                 # the front flaps rolled back and tied
        P = [Vector((0, y0, 15.2)), Vector((s * 4.2, y0 - 0.5, 9.0)), Vector((s * 7.4, y0 - 0.9, 4.0)), Vector((s * 9.4, y0 - 0.5, 0.4))]; tube(B, P, [0.35, 0.9, 1.05, 0.8], mc, mul(OL, 0.95), seg=7, ulen=12); tube(B, [P[2] + Vector((-1, -0.6, 0.6)), P[2] + Vector((1.1, -0.6, -0.4))], 0.2, mw, (0.4, 0.28, 0.2, 1), seg=4)
        f = tri_fan(B, [(0, y0 - 0.05, 15.2), (s * 11.1, y0, 0.1), (s * 7.2, y0 - 0.3, 0.2), (s * 3.2, y0 - 0.3, 8.6)][::(1 if s < 0 else -1)], mc, mul(OL, 0.9), 26)
    for y, h in ((y0 - 0.3, 17.0), (y1 + 0.3, 16.6)): tube(B, [(0, y, 0), (0, y, h)], [0.42, 0.34], mw, W1, seg=6, ulen=16)
    tube(B, [(0, y0 - 0.8, 15.6), (0, y1 + 0.8, 15.6)], 0.30, mw, W9, seg=5, ulen=16)
    RP = (0.86, 0.78, 0.60, 1)
    for a, b in (((0, y0 - 0.3, 16.4), (-5.4, -27.5, 0.6)), ((0, y0 - 0.3, 16.4), (5.4, -27.5, 0.6))) + tuple(((s * 10.8, y, 0.9), (s * 12.0, y, 0.2)) for s in (-1, 1) for y in (-8, 1, 10)): tube(B, [a, b], 0.13, mc, RP, seg=4, caps=False); d = Vector((b[0] - a[0], b[1] - a[1], 0)).normalized(); tube(B, [Vector(b) + d * 0.5 + Vector((0, 0, -0.5)), Vector(b) - d * 0.2 + Vector((0, 0, 0.9))], 0.24, mw, G7, seg=4)
    B.box((0, 1.5, 0.12), (19, 23, 0.24), (0.42, 0.36, 0.30, 1), mc); slab(B, (-4.4, 2.0, 0.9), (6.0, 15, 1.4), mc, (0.52, 0.62, 0.86, 1), bev=0.5, segs=2); slab(B, (-4.4, -4.2, 1.9), (4.6, 2.8, 1.2), mc, W1, bev=0.45, segs=2)        # ground sheet, bedroll, pillow
    slab(B, (4.6, -2.5, 1.7), (4.4, 3.4, 3.0), mw, W1, bev=0.2, segs=1); lathe(B, [(0.7, 3.2), (0.75, 3.5), (0.5, 3.7), (0.55, 4.9), (0.2, 5.5)], 7, mw, (2.4, 1.9, 0.9, 1), Matrix.Translation(Vector((4.6, -2.5, 0))))
    fit(B, (-12.35, 0, -14.95), (12.35, 17.0, 29.0)); B.finish("lib_camp_tent", ao=0.3, reach=5.0, rays=0.6)

@model
def lib_j1_marker():
    rnd = random.Random(SEED2 + 19); B = Builder(); m = B.mat(mk2("wood")); OC = (1.35, 0.72, 0.26, 1)
    fs, rg = tube(B, [(0, 0, 0), (0.03, 0, 2.2), (0.05, 0, 3.6), (0.05, 0, 4.4), (0.05, 0, 5.2), (0.02, 0, 6.0), (0, 0, 7.2)], [0.34, 0.32, 0.31, 0.31, 0.30, 0.29, 0.27], m, W1, seg=7, ulen=12)
    for i, f in enumerate(fs[:42]): B.facecol[f] = (W1, W1, OC, W1, OC, W1)[i // 7]
    lathe(B, [(0.34, 7.1), (0.40, 7.25), (0.0, 7.5)], 7, m, BRASS, caps=(False, False)); lathe(B, [(0.40, 0), (0.40, 0.22)], 7, m, (0.8, 0.7, 0.5, 1), Matrix.Translation(Vector((0, 0, 5.35)))); lathe(B, [(0.40, 0), (0.40, 0.22)], 7, m, (0.8, 0.7, 0.5, 1), Matrix.Translation(Vector((0, 0, 6.75))))
    N = 7; a = [B.bm.verts.new((0.3 + 2.9 * i / N, -0.34 * math.sin(i * 1.15) * i / N, 6.95 - 0.35 * i / N)) for i in range(N + 1)]; b = [B.bm.verts.new((0.3 + 2.9 * i / N, -0.34 * math.sin(i * 1.15 + 0.35) * i / N, 5.30 + 1.05 * i / N)) for i in range(N + 1)]      # a pennant rippling in the wind, a red edge
    for i in range(N): f = B.bm.faces.new((b[i], b[i + 1], a[i + 1], a[i])); f.material_index = m; f.smooth = True; B.facecol[f] = (1.7, 1.62, 1.5, 1) if i < 5 else (1.5, 0.42, 0.28, 1)
    for i in range(N + 1): q = 0.80 + 0.26 * math.cos(i * 1.15); tint(B, a[i], (q, q, q)); tint(B, b[i], (q * 0.94, q * 0.94, q * 0.94))
    for k in range(6): t = k / 6 * TAU + 0.3; rock_mass(B, (math.cos(t) * 1.1, math.sin(t) * 0.66, -0.08), (0.62, 0.46), 0.72 - 0.05 * k, m, (0.98, 0.94, 0.90, 1), rnd, sub=1, amp=0.3)
    fit(B, (-1.9, 0, -1.16), (3.2, 7.5, 1.36)); B.finish("lib_j1_marker", ao=0.35, reach=1.5)

# ---- a steel pedestal of its own look (the older picture was a plain grey the importer took for a disc one) -----------------------------------
@model
def lib_cps1_steel_tiered():
    B = Builder(); m = B.mat(mk2("plate")); ST, DK, LT = (0.66, 0.70, 0.76, 1), (0.34, 0.37, 0.42, 1), (0.92, 0.95, 1.0, 1)
    for s, z, h in ((22.0, 0, 3.4), (18.8, 3.9, 4.6), (15.2, 9.0, 9.4)):
        slab(B, (0, 0, z + h / 2), (s, s, h), m, ST, bev=0.7, segs=2); slab(B, (0, 0, z + h + 0.12), (s - 1.0, s - 1.0, 0.7), m, DK, bev=0.2, segs=1)
        for k in range(4):
            R = Matrix.Rotation(k * math.pi / 2, 4, "Z")
            for x in ((-0.38, 0.38) if s > 16 else (-0.40,)): bolt(B, R @ Vector((x * s, -s / 2, z + h * 0.5)), R.to_3x3() @ Vector((0, -1, 0)), m, 0.42, LT)
    slab(B, (0, 0, 19.2), (16.8, 16.8, 1.6), m, LT, bev=0.45, segs=2)
    for k in range(4): R = Matrix.Rotation(k * math.pi / 2, 4, "Z"); [slab(B, (x, -7.5, 13.6), (0.8, 0.6, 7.8), m, DK, bev=0.15, segs=1, M=R) for x in (-6.4, 6.4)]
    slab(B, (0, -7.75, 13.8), (7.6, 1.0, 4.4), m, LT, bev=0.25, segs=1); slab(B, (0, 7.75, 13.8), (7.6, 1.0, 4.4), m, LT, bev=0.25, segs=1)
    for z, w in ((14.7, 5.2), (13.0, 3.6)): B.box((0, -8.28, z), (w, 0.12, 0.5), (0.12, 0.13, 0.15, 1), m)
    fit(B, (-10.98, 0, -11.44 + 0.46), (10.98, 20, 11.44 - 0.46)) ; B.finish("lib_cps1_steel_tiered", ao=0.36, reach=4.0)

def steel_low(shape, lo, hi):
    """the round / square steel pedestals (same refused picture): a plinth, a bolted foot ring, a panelled drum, a lipped top 18 high"""
    B = Builder(); m = B.mat(mk2("plate")); ST, DK, LT = (0.66, 0.70, 0.76, 1), (0.34, 0.37, 0.42, 1), (0.92, 0.95, 1.0, 1); n = 26
    PR = [(10.5, 0), (10.5, 1.4), (9.9, 2.0), (9.5, 2.1), (9.5, 3.4), (8.7, 4.0), (7.3, 4.2), (7.1, 4.8), (7.1, 14.6), (7.5, 15.0), (8.7, 15.6), (9.4, 16.2), (9.4, 17.5), (9.0, 18.0)]
    if shape == "round":
        fs, rg = lathe(B, PR, n, m, ST)
        for i, ring in enumerate(rg):
            for v in ring: tint(B, v, (0.55,) * 3 if i in (3, 6, 9) else ((1.3,) * 3 if i in (1, 12, 13) else (1, 1, 1)))
    else:
        for s, z, h, c in ((21, 0, 1.9, ST), (19, 2.0, 1.9, ST), (14.2, 3.9, 11.4, ST), (16.6, 15.2, 0.9, DK), (18.8, 16.0, 2.0, LT)): slab(B, (0, 0, z + h / 2), (s, s, h), m, c, bev=0.45, segs=2)
    for k in range(12 if shape == "round" else 8):
        a = (k + 0.5) / (12 if shape == "round" else 8) * TAU; o = Vector((math.cos(a), math.sin(a), 0)); q = 9.1 if shape == "round" else 8.3 / max(abs(o.x), abs(o.y)); bolt(B, o * q + Vector((0, 0, 3.5 if shape == "round" else 3.9)), (0, 0, 1), m, 0.5, LT)
    for k in range(4 if shape == "round" else 0): a = (k + 0.5) / 4 * TAU; o = Vector((math.cos(a), math.sin(a), 0)); slab(B, o * 7.0 + Vector((0, 0, 9.6)), (0.9, 0.9, 9.8), m, DK, bev=0.15, segs=1, rot=a)
    slab(B, (0, -7.3, 9.4), (7.6, 1.0, 4.8), m, LT, bev=0.25, segs=1)
    for z, w in ((10.4, 5.2), (8.7, 3.6)): B.box((0, -7.85, z), (w, 0.12, 0.5), (0.12, 0.13, 0.15, 1), m)
    fit(B, lo, hi); B.finish("lib_cps1_steel_" + shape, ao=0.36, reach=4.0)
@model
def lib_cps1_steel_round(): steel_low("round", (-10.5, 0, -10.5), (10.5, 18, 10.5))
@model
def lib_cps1_steel_square(): steel_low("square", (-10.5, 0, -10.5), (10.5, 18, 10.5))

# ---- NEW pieces ------------------------------------------------------------------------------------------------------------------------------
@model
def lib_lab_sign():
    """a steel board on two posts for labs and research decks (the village sign's size: 22 wide, 20 high)"""
    B = Builder(); m = B.mat(mk2("steel")); ms = B.mat(mk2("labsign")); ST, DK = (0.72, 0.76, 0.80, 1), (0.28, 0.31, 0.35, 1)
    for x in (-8.6, 8.6):
        lathe(B, [(1.7, 0), (1.7, 0.6), (0.85, 1.0), (0.8, 18.6), (0.95, 18.8), (0.6, 19.4)], 9, m, ST, Matrix.Translation(Vector((x, 0.7, 0))))
        for k in range(4): a = k / 4 * TAU + 0.78; bolt(B, (x + math.cos(a) * 1.3, 0.7 + math.sin(a) * 1.3, 0.6), (0, 0, 1), m, 0.26)
        for z in (9.4, 16.4): B.box((x, 0.5, z), (2.4, 2.2, 0.8), DK, m)
    slab(B, (0, 0, 12.9), (22, 1.0, 10.6), m, DK, bev=0.35, segs=1); B.quad([(-10.2, -0.62, 8.4), (10.2, -0.62, 8.4), (10.2, -0.62, 17.4), (-10.2, -0.62, 17.4)], (1.12, 1.12, 1.12, 1), ms, uvs=[(0, 0), (1, 0), (1, 1), (0, 1)])
    for c, s in (((0, -0.6, 17.8), (21.6, 0.7, 0.7)), ((0, -0.6, 8.0), (21.6, 0.7, 0.7)), ((-10.5, -0.6, 12.9), (0.7, 0.7, 10.0)), ((10.5, -0.6, 12.9), (0.7, 0.7, 10.0))): slab(B, c, s, m, ST, bev=0.18, segs=1)
    for x in (-10.5, 10.5):
        for z in (8.0, 17.8): bolt(B, (x, -0.95, z), (0, -1, 0), m, 0.34)
    tube(B, [(0, 0.4, 18.2), (0, 0.4, 19.6), (0, -1.6, 20.0)], 0.22, m, DK, seg=5); B.box((0, -1.9, 19.8), (13, 1.2, 0.7), DK, m); B.box((0, -1.9, 19.4), (12.2, 0.8, 0.2), (2.0, 2.0, 1.8, 1), m)     # a strip lamp over the board
    B.finish("lib_lab_sign", ao=0.28, reach=3.0)

@model
def lib_lab_column():
    """landmark 1: a tall sample column - lit fluid in glass between two machine collars, rising bubbles, pipes to the floor (r 11, 46 high)"""
    rnd = random.Random(SEED2 + 31); B = Builder(); m = B.mat(mk2("plate")); mv = B.mat(material("cpm2_fluid_vc")); mg = B.mat(material("cpm2_glass_tube", alpha=0.26)); ST, DK = (0.78, 0.82, 0.88, 1), (0.30, 0.33, 0.38, 1)
    lathe(B, [(11, 0), (11, 1.6), (10.2, 2.4), (9.0, 2.6), (8.8, 7.4), (9.4, 8.2), (8.4, 9.0), (6.6, 9.2)], 20, m, ST, caps=(False, False)); lathe(B, [(6.6, 37.4), (8.6, 37.6), (9.2, 38.6), (8.8, 42.4), (7.4, 43.6), (3.4, 44.2), (3.0, 45.6), (0, 46)], 20, m, ST, caps=(False, False))
    for z in (9.2, 37.0): lathe(B, [(7.2, 0), (7.4, 0.3), (7.2, 0.6)], 20, m, (0.6, 1.8, 1.7, 1), Matrix.Translation(Vector((0, 0, z - 0.3))), caps=(False, False))
    fs, rg = lathe(B, [(5.4, 9.0), (5.5, 16), (5.5, 24), (5.4, 31.4), (4.6, 32.2)], 14, mv, (0.30, 1.05, 0.98, 1))
    for i, ring in enumerate(rg):
        for v in ring: q = (0.62, 0.95, 1.2, 1.5, 1.7)[i]; tint(B, v, (q, q, q))
    for k in range(5): a, z = -2.6 + k * 0.55, (13, 26, 18, 29, 21.5)[k]; ball(B, (math.cos(a) * 5.5, math.sin(a) * 5.5, z), rnd.uniform(0.35, 0.8), mv, (0.9, 2.0, 1.9, 1), sub=1)
    lathe(B, [(6.5, 9.0), (6.5, 37.6)], 16, mg, (0.84, 1.0, 1.0, 1), caps=(False, False))
    for k in range(4): a = (k + 0.5) / 4 * TAU; o = Vector((math.cos(a), math.sin(a), 0)); slab(B, o * 7.6 + Vector((0, 0, 23)), (1.1, 1.1, 29), m, DK, bev=0.2, segs=1); tube(B, [o * 8.2 + Vector((0, 0, 40)), o * 10.4 + Vector((0, 0, 39)), o * 10.4 + Vector((0, 0, 1))], 0.55, m, (0.74, 0.50, 0.34, 1) if k % 2 else STEEL, seg=6)
    for k in range(10): a = k / 10 * TAU; o = Vector((math.cos(a), math.sin(a), 0)); bolt(B, o * 9.15 + Vector((0, 0, 40.4)), o, m, 0.4)
    slab(B, (0, -9.2, 5.2), (6.4, 1.2, 3.6), m, DK, bev=0.25, segs=1)
    for k in range(4): B.box((-2.0 + k * 1.35, -9.9, 5.8), (0.9, 0.15, 0.9), (GREEN, CYAN, GREEN, AMBER)[k], m)
    B.box((0, -9.9, 4.4), (5.0, 0.15, 0.7), (0.5, 1.4, 1.5, 1), m); B.finish("lib_lab_column", ao=0.3, reach=5.0, rays=0.5)

@model
def lib_lab_scanner():
    """landmark 2: a ring scanner - a standing ring one can see through, lamps round its lip, a slide bed on a rail (30 wide, 32 high, 34 deep)"""
    B = Builder(); m = B.mat(mk2("plate")); mc = B.mat(mk2("canvas")); ST, DK = (0.84, 0.88, 0.92, 1), (0.28, 0.31, 0.36, 1); M = frame((0, 4, 17.4), (0, -1, 0))
    lathe(B, [(9.0, -3.4), (13.4, -3.4), (14.4, -2.4), (14.4, 2.4), (13.4, 3.4), (9.8, 3.4), (9.0, 2.4), (9.0, -3.4)], 24, m, ST, M, caps=(False, False)); lathe(B, [(9.7, 3.45), (10.6, 3.7), (11.2, 3.45)], 24, m, (0.55, 1.8, 1.9, 1), M, caps=(False, False))
    for k in range(12): a = k / 12 * TAU; B.box(M @ Vector((math.cos(a) * 12.5, math.sin(a) * 12.5, 3.45)), (1.3, 0.3, 1.3), DK if k % 3 else AMBER, m, rot=0)
    slab(B, (0, 4, 2.0), (26, 10, 4.0), m, DK, bev=0.5, segs=1); slab(B, (0, 4, 4.6), (20, 8.4, 2.4), m, ST, bev=0.4, segs=1)
    slab(B, (0, -9.0, 3.2), (6.4, 17, 6.4), m, ST, bev=0.5, segs=1); slab(B, (0, -4.0, 8.0), (8.0, 28, 1.0), m, DK, bev=0.3, segs=1); slab(B, (0, -4.0, 9.2), (7.0, 26, 1.6), mc, (0.52, 0.72, 0.78, 1), bev=0.55, segs=2); slab(B, (0, -14.4, 10.4), (5.6, 4.0, 1.5), mc, W1, bev=0.5, segs=2)
    for x in (-3.0, 3.0): B.box((x, -9, 6.6), (0.6, 16, 0.4), STEEL, m)
    slab(B, (12.6, -8.0, 5.2), (5.4, 4.2, 10.4), m, ST, bev=0.45, segs=1); slab(B, (12.6, -8.6, 12.2), (6.6, 1.0, 4.6), m, DK, bev=0.25, segs=1, M=None); B.box((12.6, -9.15, 12.3), (5.6, 0.12, 3.6), (0.16, 0.62, 0.60, 1), m)
    for k in range(5): B.box((10.7 + k * 0.95, -9.25, 11.3 + (0.4, 1.1, 0.7, 1.5, 0.9)[k] / 2), (0.55, 0.08, (0.4, 1.1, 0.7, 1.5, 0.9)[k]), CYAN, m)
    tube(B, [(12.6, -6.0, 1.0), (13.2, -2, 0.5), (11.0, 1.0, 1.6)], 0.45, m, DK, seg=5); B.finish("lib_lab_scanner", ao=0.3, reach=5.0, rays=0.55)

@model
def lib_lab_core():
    """landmark 3: a power core - three stacked field coils on a mast inside a cage of four ribs, a bright heart (r 12, 44 high)"""
    B = Builder(); m = B.mat(mk2("plate")); ms = m; mv = B.mat(material("cpm2_heart_vc")); ST, DK, CU = (0.72, 0.76, 0.82, 1), (0.28, 0.30, 0.35, 1), (0.92, 0.56, 0.34, 1)
    lathe(B, [(12, 0), (12, 1.4), (11.2, 2.2), (9.0, 2.4), (7.4, 4.6), (6.6, 7.0), (4.0, 7.6)], 16, m, ST, caps=(False, False)); lathe(B, [(4.0, 36.8), (6.8, 37.4), (7.6, 39.6), (6.4, 41.6), (2.2, 42.4), (1.4, 44)], 16, m, ST, caps=(False, True)); lathe(B, [(1.9, 7.0), (1.9, 37.4)], 10, ms, DK, caps=(False, False))
    for j, z in enumerate((12.5, 22.0, 31.5)):                        # wound copper coils between insulator discs
        R = 5.4 - 0.5 * abs(j - 1); T = Matrix.Translation(Vector((0, 0, z))); lathe(B, [(2.0, -2.5), (R + 0.7, -2.3), (R + 0.7, -1.8)], 14, ms, DK, T, caps=(False, False)); lathe(B, [(R + 0.7, 1.8), (R + 0.7, 2.3), (2.0, 2.5)], 14, ms, DK, T, caps=(False, False))
        lathe(B, [(R + (0.40 if k % 2 else -0.05), -1.8 + k * 0.60) for k in range(7)], 14, ms, CU, T, caps=(False, False), tile=12)
    for z in (17.25, 26.75): lathe(B, [(1.9, -2.2), (3.1, -1.2), (3.5, 0), (3.1, 1.2), (1.9, 2.2)], 12, mv, (0.66, 1.9, 2.2, 1), Matrix.Translation(Vector((0, 0, z))), caps=(False, False))
    for k in range(4):
        a = (k + 0.5) / 4 * TAU; o = Vector((math.cos(a), math.sin(a), 0)); tube(B, [o * 9.6 + Vector((0, 0, 2.0)), o * 10.6 + Vector((0, 0, 12)), o * 10.6 + Vector((0, 0, 30)), o * 8.6 + Vector((0, 0, 37)), o * 6.4 + Vector((0, 0, 39.4))], [1.0, 0.85, 0.85, 0.8, 0.8], m, (0.86, 0.68, 0.24, 1), seg=6)
        for z in (12, 21, 30): lathe(B, [(1.25, -0.5), (1.25, 0.5)], 8, ms, DK, Matrix.Translation(o * 10.6 + Vector((0, 0, z))));
        tube(B, [o * 10.4 + Vector((0, 0, 21)), o * 6.4 + Vector((0, 0, 22))], 0.4, ms, STEEL, seg=5)
    slab(B, (0, -10.6, 3.6), (7.0, 2.0, 4.0), m, DK, bev=0.35, segs=1)
    for k in range(3): B.box((-2.0 + k * 2.0, -11.7, 4.4), (1.2, 0.15, 1.2), (CYAN, AMBER, GREEN)[k], m)
    B.finish("lib_lab_core", ao=0.28, reach=5.0, rays=0.45)

@model
def lib_lab_crate():
    """a better box: a composite transit case - ribbed panels, steel corners, latches, handles, a stripe (11 x 11 x 10; stacks at 10)"""
    B = Builder(); m = B.mat(mk2("steel")); BODY, DK, YE = (0.42, 0.54, 0.58, 1), (0.24, 0.26, 0.29, 1), (0.90, 0.68, 0.22, 1)
    slab(B, (0, 0, 3.7), (10.4, 10.4, 6.4), m, BODY, bev=0.35, segs=1); slab(B, (0, 0, 8.4), (10.4, 10.4, 2.4), m, mul(BODY, 1.12), bev=0.45, segs=1); B.box((0, 0, 7.05), (9.9, 9.9, 0.4), DK, m)
    for k in range(4):
        R = Matrix.Rotation(k * math.pi / 2, 4, "Z")
        slab(B, (-4.9, -4.9, 5.0), (1.5, 1.5, 10), m, STEEL, bev=0.25, segs=1, M=R)
        for x in (-2.6, 2.6): slab(B, (x, -5.25, 3.5), (0.9, 0.5, 5.4), m, mul(BODY, 0.78), bev=0, M=R); slab(B, (x, -5.35, 7.1), (1.3, 0.5, 1.9), m, STEEL, bev=0, M=R)
        slab(B, (0, -5.24, 2.0), (3.4, 0.2, 0.9), m, YE, bev=0, M=R)
        if k % 2: tube(B, [R @ Vector(p) for p in ((-1.4, -5.2, 5.0), (-1.4, -5.6, 4.6), (1.4, -5.6, 4.6), (1.4, -5.2, 5.0))], 0.2, m, DK, seg=5)
        else: slab(B, (0, -5.28, 4.7), (3.2, 0.25, 1.9), m, (0.86, 0.88, 0.84, 1), bev=0, M=R); [slab(B, (0, -5.44, 5.1 - 0.55 * j), (2.4 - 0.6 * j, 0.1, 0.24), m, DK, bev=0, M=R) for j in range(2)]
        slab(B, (0, -3.2, 9.75), (7.6, 0.8, 0.5), m, mul(BODY, 0.8), bev=0.1, segs=1, M=R)
    for x in (-3.8, 3.8):
        for y in (-3.8, 3.8): B.box((x, y, 0.3), (1.8, 1.8, 0.6), DK, m)
    B.finish("lib_lab_crate", ao=0.38, reach=3.0)

@model
def lib_sick_bed():
    """a clinic bed: tubular frame on castors, a raised back, pillow, turned-down blanket, a side rail, a chart, a drip stand (15 x 30, 24 high)"""
    B = Builder(); m = B.mat(mk2("steel")); mc = B.mat(mk2("canvas")); mg = B.mat(material("cpm2_glass_bag", alpha=0.62)); WH, FR, BL = (1.10, 1.12, 1.16, 1), (0.88, 0.92, 0.94, 1), (0.46, 0.72, 0.80, 1)
    for y, h in ((14.2, 15.0), (-14.2, 10.6)):                        # head and foot: bent tubes with a board between
        tube(B, [(-6.6, y, 1.2), (-6.6, y, h - 1.4), (-5.4, y, h), (5.4, y, h), (6.6, y, h - 1.4), (6.6, y, 1.2)], 0.48, m, FR, seg=6); slab(B, (0, y, h - 3.6), (12.4, 0.6, 4.6), m, BL if y > 0 else (0.80, 0.86, 0.88, 1), bev=0.2, segs=1)
        for x in (-6.6, 6.6): lathe(B, [(1.0, -0.35), (1.0, 0.35)], 9, m, (0.18, 0.18, 0.20, 1), frame((x, y, 1.0), (1, 0, 0)))
    for x in (-6.6, 6.6): tube(B, [(x, -14.2, 5.4), (x, 14.2, 5.4)], 0.5, m, FR, seg=5, caps=False)
    slab(B, (0, -4.6, 7.0), (13.0, 18.6, 2.6), mc, WH, bev=0.7, segs=2); R = Matrix.Translation(Vector((0, 4.2, 5.8))) @ Matrix.Rotation(0.42, 4, "X"); slab(B, (0, 4.9, 1.3), (13.0, 10.4, 2.6), mc, WH, bev=0.7, segs=2, M=R)
    slab(B, (0, 7.2, 3.3), (9.4, 5.0, 2.0), mc, (1.2, 1.2, 1.18, 1), bev=0.85, segs=2, M=R)
    N, K = 7, 8; g = []                                               # the blanket: over the edge both sides, soft folds, the sheet turned down over it
    for i in range(N + 1):
        t = i / N; r = []
        for k in range(K + 1): u = k / K * 2 - 1; ax = abs(u); x = u * 7.3 if ax < 0.80 else math.copysign(7.05 + 0.15 * math.sin(i * 2), u); z = (8.75 if ax < 0.80 else 8.4 - (ax - 0.80) * 15) + 0.30 * noise.noise(Vector((u * 2.2, t * 3.1, 4))) + 0.5 * math.exp(-((u * 3.2) ** 2)) * math.sin(t * 2.4 + 0.4); r.append(B.bm.verts.new((x, -13.6 + 15.4 * t, z)))
        g.append(r)
    for i in range(N):
        for k in range(K):
            f = B.bm.faces.new((g[i][k], g[i][k + 1], g[i + 1][k + 1], g[i + 1][k])); f.material_index = mc; f.smooth = True; B.facecol[f] = BL if i < N - 1 else (1.2, 1.2, 1.2, 1)
            for l in f.loops: c = l.vert.co; l[B.uv].uv = ((c.x + (c.z if abs(c.x) > 6.5 else 0)) / 22, c.y / 22)
    for z in (9.4, 11.6): tube(B, [(7.2, -8, z), (7.2, 3, z)], 0.28, m, STEEL, seg=5)
    for y in (-8, -4.3, -0.7, 3): tube(B, [(7.2, y, 5.6), (7.2, y, 11.6)], 0.24, m, STEEL, seg=4, caps=False)
    slab(B, (0, -14.75, 7.4), (3.6, 0.25, 4.4), m, (0.62, 0.44, 0.30, 1), bev=0.05, segs=1); B.box((0, -14.95, 7.2), (3.0, 0.1, 3.5), (1.3, 1.3, 1.25, 1), m); [B.box((0, -15.02, 8.2 - j * 0.7), (2.2 - 0.4 * (j % 2), 0.05, 0.22), (0.3, 0.42, 0.5, 1), m) for j in range(4)]
    tube(B, [(-8.4, 12.4, 0.8), (-8.4, 12.4, 23.4)], 0.32, m, STEEL, seg=6); tube(B, [(-10.0, 12.4, 23.0), (-9.6, 12.4, 23.7), (-7.2, 12.4, 23.7), (-6.8, 12.4, 23.0)], 0.2, m, STEEL, seg=4)
    for a in (0.5, 2.1, 3.7, 5.3): tube(B, [(-8.4, 12.4, 1.4), (-8.4 + math.cos(a) * 2.3, 12.4 + math.sin(a) * 2.3, 0.35)], 0.26, m, (0.3, 0.32, 0.35, 1), seg=4)
    slab(B, (-6.8, 12.4, 20.8), (1.9, 0.8, 3.4), mg, (0.86, 1.05, 1.1, 1), bev=0.3, segs=1); tube(B, [(-6.8, 12.4, 19.1), (-6.6, 11.4, 14), (-6.9, 8.0, 11.0), (-4.6, 4.6, 10.6)], 0.10, m, (0.9, 1.0, 1.05, 1), seg=3)
    B.finish("lib_sick_bed", ao=0.3, reach=4.0, rays=0.55)

# ---- run ------------------------------------------------------------------------------------------------------------------------------------
LOD2 = {"lib_mesa_wall": 0.30, "lib_crag_wall": 0.30, "lib_gl_arch": 0.40, "lib_gl_statue": 0.35, "lib_gl_statue_lit": 0.35, "lib_gl_mirror": 0.40, "lib_gl_node": 0.45, "lib_gl_node_lit": 0.45, "lib_gl_console": 0.40, "lib_wagon": 0.35,
        "lib_roof_tank": 0.40, "lib_hay_bales": 0.35, "lib_camp_tent": 0.45, "lib_meteorite": 0.30, "lib_cr_racks": 0.35, "lib_trough": 0.45, "lib_cr_case": 0.35, "lib_incubator_rack": 0.35, "lib_lab_column": 0.35, "lib_lab_scanner": 0.40, "lib_lab_core": 0.35, "lib_sick_bed": 0.40}
# the busiest shapes lose their least-seen edges (hidden or almost flat) to stay under 64 KB / 1400 triangles
TRIM = {"lib_cr_cable": 0.86, "lib_cr_case": 0.63, "lib_cr_racks": 0.56, "lib_cr_vent": 0.88, "lib_gl_console": 0.86, "lib_gl_mirror": 0.81, "lib_incubator_rack": 0.68, "lib_wagon": 0.67, "lib_cps1_steel_tiered": 0.88, "lib_lab_column": 0.82, "lib_lab_core": 0.65}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset(); TEX.clear(); fn(); print("  for", name); D2 = []
    for o in [o for o in bpy.context.scene.objects if o.type == "MESH"]: d = o.modifiers.new("thin", "DECIMATE"); d.ratio = TRIM.get(name, 1.0); d.use_collapse_triangulate = True; o.modifiers.move(len(o.modifiers) - 1, 0); D2.append(d)
    export(name + "_cpm2")
    if name in LOD2:                                                   # the same mesh thinned by edge collapse: same pictures (same bytes), so a LOD costs no texture memory
        for d in D2: d.ratio = LOD2[name]
        export(name + "_lod_cpm2")
print("DONE")
