# COLOSSEUM+ asset library (BUILD round 9, 2026-12-23, tag "-- build9"): ORRE OUTPOSTS' placeable pieces and gathering nodes
# RE-MADE to sit beside the game's own props (user: "the models for base building placeable objects and mineable objects
# need to be improved, they're too primitive and don't match the game quality"). Same names, same footprints / pivots /
# heights (the BUILD rows' w / d / h, boxes, walk and snap points are untouched; tests/colosseum_build9_test.lua checks the
# bounds against the round 1-4 files), new look:
#   * PAINTED 128 px TEXTURES, tileable, written as JPEG (small): weathered sun-bleached timber grain with knots, coursed
#     ashlar with painted bevels and mortar, brick, mottled plaster, staggered shingles, rusted iron, corrugated tin, adobe,
#     and the nodes' own maps (granular rock with strata, wet clay, rippled sand, bark, end-grain rings). Names keep the
#     GFX-PBR kind word (b9_wood*, b9_stone*, b9_metal*: outpost/Outpost.KIND_OF_TEX).
#   * BOX-MAPPED UVs: every face projects along its own axis (round 1-4 smeared one texel row across every top face);
#     wood grain follows each part's long axis.
#   * RAY-TRACED AMBIENT OCCLUSION baked into COLOR_0 (contact shadows under trims, treads, crystals and in the joints)
#     on top of the old height / sun terms; COLOR_0 written as normalized u16 (half the bytes of floats).
#   * NEW SHAPES for the gathering nodes (ore rock, gem veins, clay bank, sand sift, felled stump, the old marked tree) and
#     the claim post; chamfered foundations with plinth and quoins.
# Built headless from code: no disc data, no reference image; seeded. Run:
#   blender.exe -b --factory-startup --python make_library_models_b9.py -- <outdir> [name,name,...]
# (rounds 2-4's scripts stay as they were; this one execs their pieces and replaces the look.)
import os, sys, json, struct
_here = os.path.dirname(os.path.abspath(__file__))
def _read(n): return open(os.path.join(_here, n), encoding="utf-8").read()
def _after(src, marker):
    i = src.index(marker); return src[src.index("\n", i) + 1:]
def _before(src, marker): return src[:src.index(marker)]

_S2 = _read("make_library_models_ob2.py")
exec(_before(_S2, "# ---- pieces"))          # the base Builder + round 2's helpers / colours
import numpy as np
from mathutils.bvhtree import BVHTree
SEED9 = 9909
TEXN = 128

# ---- tileable painting helpers (numpy) ---------------------------------------------------------------------------------------
def _vn(n, gx, gy, seed):
    """tileable value noise n x n, a gx x gy lattice, smooth (cosine) interpolation, 0..1"""
    r = np.random.RandomState(seed).rand(gy, gx)
    u = np.arange(n) / n * gx; v = np.arange(n) / n * gy
    x0 = np.floor(u).astype(int); y0 = np.floor(v).astype(int)
    fx = (1 - np.cos((u - x0) * np.pi)) / 2; fy = (1 - np.cos((v - y0) * np.pi)) / 2
    x1 = (x0 + 1) % gx; y1 = (y0 + 1) % gy; x0 %= gx; y0 %= gy
    a = r[np.ix_(y0, x0)]; b = r[np.ix_(y0, x1)]; c = r[np.ix_(y1, x0)]; d = r[np.ix_(y1, x1)]
    FX = fx[None, :]; FY = fy[:, None]
    return (a * (1 - FX) + b * FX) * (1 - FY) + (c * (1 - FX) + d * FX) * FY

def fbm(n, seed, base=4, oct=4, aniso=(1, 1)):
    out = np.zeros((n, n)); amp = 1.0; tot = 0.0; g = base
    for k in range(oct):
        out += amp * _vn(n, max(1, int(g * aniso[0])), max(1, int(g * aniso[1])), seed + k * 17); tot += amp; amp *= 0.5; g *= 2
    return out / tot

def _img(name, rgb):
    """rgb: (n, n, 3) 0..1, row 0 = the texture's top (v = 1)"""
    n = rgb.shape[0]
    img = bpy.data.images.new(name, n, n, alpha=False)
    a = np.ones((n, n, 4)); a[:, :, :3] = np.clip(rgb, 0, 1)
    img.pixels = a[::-1].ravel().tolist()        # Blender rows go bottom-up
    img.pack(); return img

def _col(c): return np.array(c, dtype=float)[None, None, :]

def blocks(n, rows, seed, wmin, wmax, mortar=2, stagger=True, hjit=0.0):
    """a coursed block layout: returns (block id map, distance-to-edge map (px), row index map)"""
    rnd = random.Random(seed)
    bid = np.zeros((n, n), dtype=int); dist = np.zeros((n, n)); rowi = np.zeros((n, n), dtype=int)
    # course heights (sum = n)
    hs = [n / rows * (1 + rnd.uniform(-hjit, hjit)) for _ in range(rows)]
    k = n / sum(hs); hs = [h * k for h in hs]
    y0 = 0.0; idc = 0
    for r, h in enumerate(hs):
        ya, yb = int(round(y0)), int(round(y0 + h)); y0 += h
        # widths along the row, wrapping (tileable)
        xs = [0.0]; off = rnd.uniform(0, n)
        while xs[-1] < n - wmin: xs.append(xs[-1] + rnd.uniform(wmin, wmax))
        xs[-1] = n
        for i in range(len(xs) - 1):
            idc += 1
            xa, xb = xs[i], xs[i + 1]
            for x in range(int(round(xa)), int(round(xb))):
                xx = int(x + off) % n
                for y in range(ya, min(yb, n)):
                    bid[y, xx] = idc; rowi[y, xx] = r
                    dist[y, xx] = min(x - xa + 0.5, xb - x - 0.5, y - ya + 0.5, yb - y - 0.5)
    return bid, dist, rowi

def bevel_shade(bid, dist, mortar, bw=2.5):
    """painted bevel: light on the top / left edge of each block, dark on the bottom / right"""
    n = bid.shape[0]
    up = np.roll(bid, 1, axis=0) != bid; up = up.astype(float)
    sh = np.zeros((n, n))
    for s in range(1, int(bw) + 2):
        top = (np.roll(bid, s, axis=0) != bid) & (dist > mortar - 0.5)
        left = (np.roll(bid, s, axis=1) != bid) & (dist > mortar - 0.5)
        bot = (np.roll(bid, -s, axis=0) != bid) & (dist > mortar - 0.5)
        right = (np.roll(bid, -s, axis=1) != bid) & (dist > mortar - 0.5)
        w = 1.0 - (s - 1) / (bw + 1)
        sh += w * (0.10 * top + 0.06 * left - 0.14 * bot - 0.08 * right)
    return sh

# ---- the painted maps -----------------------------------------------------------------------------------------------------
def tex_wood9(name, seed, base=(0.60, 0.45, 0.30), bleach=0.35):
    n = TEXN; rnd = random.Random(seed)
    v = np.arange(n)[:, None] / n; u = np.arange(n)[None, :] / n
    warp = fbm(n, seed, 2, 3, (1, 4)) - 0.5
    grain = 0.5 + 0.5 * np.sin((v * 22 + warp * 3.0) * np.pi * 2)
    streak = fbm(n, seed + 5, 2, 4, (1, 10))
    k = 0.80 + 0.12 * grain + 0.22 * (streak - 0.5)
    fine = fbm(n, seed + 9, 16, 2, (1, 8)); k *= 0.95 + 0.1 * fine
    rgb = _col(base) * k[:, :, None]
    for _ in range(3):                                                    # knots
        cx, cy = rnd.uniform(0, n), rnd.uniform(0, n); rx, ry = rnd.uniform(3, 6), rnd.uniform(1.8, 3)
        dx = (np.arange(n)[None, :] - cx + n / 2) % n - n / 2; dy = (np.arange(n)[:, None] - cy + n / 2) % n - n / 2
        d = np.sqrt((dx / rx) ** 2 + (dy / ry) ** 2)
        ring = np.clip(1.2 - d, 0, 1) * (0.55 + 0.25 * np.sin(d * 9))
        rgb *= (1 - 0.45 * ring)[:, :, None]
    # sun-bleached silver patches (desert timber) and darker weather streaks
    b = np.clip((fbm(n, seed + 21, 3, 3) - 0.45) * 3, 0, 1) * bleach
    grey = rgb.mean(axis=2, keepdims=True) * np.array([1.05, 1.03, 1.0])[None, None, :] + 0.06
    rgb = rgb * (1 - b[:, :, None]) + grey * b[:, :, None]
    return _img(name, rgb)

def tex_rock9(name, seed, base=(0.58, 0.53, 0.47), strata=0.12, dark=0.0):
    n = TEXN; rnd = random.Random(seed)
    m = fbm(n, seed, 4, 5)
    st = 0.5 + 0.5 * np.sin((np.arange(n)[:, None] / n * 6 + (fbm(n, seed + 3, 2, 3) - 0.5) * 1.6) * np.pi * 2)
    speck = np.random.RandomState(seed).rand(n, n)
    k = 0.78 + 0.34 * (m - 0.5) * 2 * 0.5 + strata * (st - 0.5) + 0.10 * (speck - 0.5)
    k -= dark
    rgb = _col(base) * k[:, :, None]
    # warm / cool mottling
    t = fbm(n, seed + 7, 3, 3) - 0.5
    rgb[:, :, 0] *= 1 + 0.10 * t; rgb[:, :, 2] *= 1 - 0.10 * t
    # cracks: thin dark meandering lines
    for _ in range(5):
        x, y = rnd.uniform(0, n), rnd.uniform(0, n); a = rnd.uniform(0, math.tau)
        for s in range(rnd.randint(18, 40)):
            a += rnd.uniform(-0.5, 0.5); x = (x + math.cos(a)) % n; y = (y + math.sin(a)) % n
            rgb[int(y), int(x)] *= 0.55; rgb[int(y + 1) % n, int(x)] *= 1.08
    return _img(name, rgb)

def tex_ashlar9(name, seed, base=(0.74, 0.68, 0.59), rows=4, wmin=28, wmax=56, mortar_c=(0.42, 0.39, 0.35), mortar=2):
    n = TEXN
    bid, dist, rowi = blocks(n, rows, seed, wmin, wmax, hjit=0.15)
    rs = np.random.RandomState(seed); tint = rs.uniform(0.86, 1.08, bid.max() + 1)
    hue = rs.uniform(-0.04, 0.04, bid.max() + 1)
    m = fbm(n, seed + 1, 8, 4); speck = rs.rand(n, n)
    k = tint[bid] * (0.86 + 0.22 * m + 0.08 * (speck - 0.5))
    rgb = _col(base) * k[:, :, None]
    rgb[:, :, 0] *= 1 + hue[bid]; rgb[:, :, 2] *= 1 - hue[bid]
    rgb += bevel_shade(bid, dist, mortar)[:, :, None]
    # chipped arrises: random darker nicks near block edges
    nick = (dist < mortar + 2.5) & (fbm(n, seed + 4, 16, 2) > 0.66)
    rgb[nick] *= 0.8
    mo = dist < mortar
    mnoise = 0.9 + 0.2 * fbm(n, seed + 6, 16, 2)
    rgb[mo] = (_col(mortar_c)[0, 0] * mnoise[mo][:, None])
    return _img(name, rgb)

def tex_brick9(name, seed, base=(0.64, 0.36, 0.26)):
    n = TEXN
    bid, dist, rowi = blocks(n, 10, seed, 24, 30, hjit=0.0)
    rs = np.random.RandomState(seed); tint = rs.uniform(0.8, 1.1, bid.max() + 1); burn = rs.rand(bid.max() + 1) < 0.15
    m = fbm(n, seed + 1, 8, 3)
    k = tint[bid] * (0.88 + 0.2 * m) * np.where(burn[bid], 0.72, 1.0)
    rgb = _col(base) * k[:, :, None]
    rgb += bevel_shade(bid, dist, 1.4, 2)[:, :, None] * 0.8
    mo = dist < 1.4
    rgb[mo] = np.array([0.74, 0.70, 0.62]) * (0.85 + 0.2 * fbm(n, seed + 3, 16, 2)[mo])[:, None]
    return _img(name, rgb)

def tex_adobe9(name, seed):
    n = TEXN
    bid, dist, rowi = blocks(n, 4, seed, 40, 64, hjit=0.1)
    rs = np.random.RandomState(seed); tint = rs.uniform(0.9, 1.06, bid.max() + 1)
    m = fbm(n, seed + 1, 4, 5)
    soft = np.clip(dist / 4.0, 0, 1)
    k = tint[bid] * (0.84 + 0.25 * m) * (0.86 + 0.14 * soft)
    rgb = _col((0.80, 0.62, 0.45)) * k[:, :, None]
    sp = rs.rand(n, n) > 0.985                                               # straw flecks
    rgb[sp] = np.array([0.88, 0.78, 0.52])
    return _img(name, rgb)

def tex_plaster9(name, seed):
    n = TEXN
    m = fbm(n, seed, 3, 5); f = fbm(n, seed + 2, 16, 2)
    k = 0.84 + 0.16 * m + 0.05 * (f - 0.5)
    streak = fbm(n, seed + 4, 6, 3, (1, 0.15))                               # faint vertical rain streaks
    k -= 0.07 * np.clip((streak - 0.55) * 4, 0, 1)
    rgb = _col((0.96, 0.91, 0.81)) * k[:, :, None]
    rnd = random.Random(seed)
    for _ in range(3):                                                      # hairline cracks
        x, y = rnd.uniform(0, n), rnd.uniform(0, n); a = rnd.uniform(0, math.tau)
        for s in range(rnd.randint(10, 26)):
            a += rnd.uniform(-0.6, 0.6); x = (x + math.cos(a)) % n; y = (y + math.sin(a)) % n
            rgb[int(y), int(x)] *= 0.72
    return _img(name, rgb)

def tex_shingle9(name, seed):
    n = TEXN; rnd = random.Random(seed)
    rows = 8; h = n // rows
    rgb = np.zeros((n, n, 3))
    g = fbm(n, seed, 2, 4, (1, 8))
    for r in range(rows):
        xs = [0]; off = rnd.uniform(0, n)
        while xs[-1] < n - 10: xs.append(xs[-1] + rnd.randint(10, 22))
        xs[-1] = n
        for i in range(len(xs) - 1):
            t = rnd.uniform(0.78, 1.1); hue = rnd.uniform(-0.05, 0.05)
            for x in range(xs[i], xs[i + 1]):
                xx = int(x + off) % n
                for y in range(r * h, r * h + h):
                    fy = (y - r * h) / h
                    k = t * (0.72 + 0.32 * fy) * (0.85 + 0.25 * g[y, xx])      # each course darker under the one above
                    if x == xs[i] or x == xs[i + 1] - 1: k *= 0.55
                    if fy > 0.86: k *= 1.12
                    rgb[y, xx] = (0.56 * k * (1 + hue), 0.36 * k, 0.25 * k * (1 - hue))
    rgb[(np.arange(n) % h == 0)] *= 0.45
    return _img(name, rgb)

def tex_metal9(name, seed, base=(0.42, 0.44, 0.47), rust=(0.56, 0.30, 0.17), amount=0.5):
    n = TEXN
    m = fbm(n, seed, 4, 5)
    r = np.clip((fbm(n, seed + 3, 3, 4) - (0.62 - amount * 0.25)) * 3.5, 0, 1)
    streak = fbm(n, seed + 5, 8, 3, (1, 0.2))
    r = np.clip(r + 0.4 * np.clip((streak - 0.6) * 3, 0, 1), 0, 1)
    k = 0.85 + 0.25 * m
    rgb = _col(base) * k[:, :, None] * (1 - r[:, :, None]) + _col(rust) * (0.8 + 0.4 * m)[:, :, None] * r[:, :, None]
    sc = np.random.RandomState(seed).rand(n, n) > 0.992
    rgb[sc] *= 1.35
    return _img(name, rgb)

def tex_tin9(name, seed):
    n = TEXN
    u = np.arange(n)[None, :] / n
    k = 0.70 + 0.26 * np.cos(u * np.pi * 2 * 16)
    k = np.repeat(k, n, axis=0)
    r = np.clip((fbm(n, seed, 3, 4) - 0.52) * 3, 0, 1)
    streak = fbm(n, seed + 2, 16, 2, (1, 0.12)); r = np.clip(r + 0.5 * np.clip((streak - 0.62) * 3, 0, 1), 0, 1)
    rgb = _col((0.64, 0.66, 0.64)) * k[:, :, None] * (1 - r[:, :, None]) + _col((0.58, 0.33, 0.18)) * (0.7 + 0.3 * k)[:, :, None] * r[:, :, None]
    return _img(name, rgb)

def tex_clay9(name, seed):
    n = TEXN
    m = fbm(n, seed, 4, 5)
    st = 0.5 + 0.5 * np.sin((np.arange(n)[:, None] / n * 5 + (fbm(n, seed + 3, 2, 3) - 0.5)) * np.pi * 2)
    k = 0.78 + 0.25 * m + 0.10 * (st - 0.5)
    rgb = _col((0.70, 0.46, 0.32)) * k[:, :, None]
    wet = np.clip((fbm(n, seed + 5, 3, 3) - 0.55) * 3, 0, 1)
    rgb *= (1 - 0.3 * wet)[:, :, None]
    sp = np.random.RandomState(seed).rand(n, n) > 0.99
    rgb[sp] *= 1.25
    return _img(name, rgb)

def tex_sand9(name, seed):
    n = TEXN
    v = np.arange(n)[:, None] / n
    warp = fbm(n, seed, 2, 3) - 0.5
    rip = 0.5 + 0.5 * np.sin((v * 12 + warp * 2.2) * np.pi * 2)
    g = np.random.RandomState(seed).rand(n, n)
    k = 0.86 + 0.10 * rip + 0.08 * (g - 0.5) + 0.08 * (fbm(n, seed + 2, 4, 3) - 0.5)
    rgb = _col((0.88, 0.76, 0.56)) * k[:, :, None]
    return _img(name, rgb)

def tex_bark9(name, seed):
    n = TEXN
    u = np.arange(n)[None, :] / n
    ridges = fbm(n, seed, 8, 4, (1, 0.25))
    k = 0.55 + 0.6 * ridges ** 1.4
    rgb = _col((0.45, 0.34, 0.25)) * k[:, :, None]
    lich = np.clip((fbm(n, seed + 3, 4, 3) - 0.66) * 4, 0, 1)
    rgb = rgb * (1 - 0.6 * lich[:, :, None]) + _col((0.55, 0.58, 0.42)) * 0.6 * lich[:, :, None]
    return _img(name, rgb)

def tex_rings9(name, seed):
    """end grain (not tiled: mapped once across the cut face, centre at 0.5, 0.5)"""
    n = TEXN
    x = (np.arange(n)[None, :] - n / 2 + 0.5) / (n / 2); y = (np.arange(n)[:, None] - n / 2 + 0.5) / (n / 2)
    r = np.sqrt(x ** 2 + y ** 2) * (1 + 0.08 * (fbm(n, seed, 3, 3) - 0.5))
    ring = 0.5 + 0.5 * np.sin(r * 34)
    k = 0.82 + 0.14 * ring
    rgb = _col((0.86, 0.68, 0.46)) * k[:, :, None]
    rgb[r > 0.88] = np.array([0.42, 0.31, 0.22])                       # bark rim
    ang = np.arctan2(y, x)
    for a0 in (0.6, 2.4, 4.4):                                           # radial checks
        d = np.abs(((ang - a0 + np.pi) % (2 * np.pi)) - np.pi)
        rgb[(d < 0.025) & (r > 0.2) & (r < 0.85)] *= 0.6
    return _img(name, rgb)

TEX = {}
def mat_of(kind):
    """one material per kind; its image name carries the GFX-PBR kind (b9_wood / b9_stone* / b9_metal*)"""
    if kind in TEX: return TEX[kind]
    mk = {
        "wood": lambda: tex_wood9("b9_wood", SEED9 + 1),
        "wood_dark": lambda: tex_wood9("b9_wood_dark", SEED9 + 11, base=(0.44, 0.32, 0.22), bleach=0.15),
        "brick": lambda: tex_brick9("b9_stone_brick", SEED9 + 2),
        "adobe": lambda: tex_adobe9("b9_stone_adobe", SEED9 + 3),
        "stone": lambda: tex_ashlar9("b9_stone", SEED9 + 4),
        "metal": lambda: tex_metal9("b9_metal", SEED9 + 5),
        "tin": lambda: tex_tin9("b9_metal_tin", SEED9 + 6),
        "plaster": lambda: tex_plaster9("b9_stone_plaster", SEED9 + 7),
        "shingle": lambda: tex_shingle9("b9_wood_shingle", SEED9 + 8),
        "rock": lambda: tex_rock9("b9_stone_rock", SEED9 + 12, base=(0.56, 0.48, 0.41)),
        "rock_dark": lambda: tex_rock9("b9_stone_rockdk", SEED9 + 13, base=(0.40, 0.38, 0.40), strata=0.08),
        "clay": lambda: tex_clay9("b9_stone_clay", SEED9 + 14),
        "sand": lambda: tex_sand9("b9_stone_sand", SEED9 + 15),
        "bark": lambda: tex_bark9("b9_wood_bark", SEED9 + 16),
        "rings": lambda: tex_rings9("b9_wood_rings", SEED9 + 17),
    }.get(kind)
    m = material("b9_mat_" + kind, mk() if mk else None)
    TEX[kind] = m
    return m

# ---- box-mapped UVs (each face along its own axis; wood grain along the part's long axis) -------------------------------------
_tag0 = Builder.tag
def _tag(self, faces, color, mi=0, uvmode=None, uvs=1.0, axis=None):
    if uvmode not in ("side", "top", None):
        return _tag0(self, faces, color, mi, uvmode, uvs)
    mat = self.mats[mi] if mi < len(self.mats) else None
    woody = mat is not None and ("wood" in mat.name and "shingle" not in mat.name or "bark" in mat.name)
    for f in faces:
        f.material_index = mi
        self.facecol[f] = color
        if uvmode is None: continue
        f.normal_update(); nx, ny, nz = abs(f.normal.x), abs(f.normal.y), abs(f.normal.z)
        dom = 2 if nz >= nx and nz >= ny else (0 if nx >= ny else 1)
        for l in f.loops:
            co = l.vert.co
            if uvmode == "top" or dom == 2: a, b = co.x, co.y
            elif dom == 0: a, b = co.y, co.z
            else: a, b = co.x, co.z
            if woody and axis is not None:
                # grain (texture u) along the long axis when this face contains it
                comp = (co.x, co.y, co.z)
                inplane = [k for k in range(3) if k != dom]
                if axis in inplane:
                    other = [k for k in inplane if k != axis][0]
                    a, b = comp[axis], comp[other]
            l[self.uv].uv = (a / (32.0 * uvs), b / (32.0 * uvs))
Builder.tag = _tag

_box1 = Builder.box   # round 2's (drops small bevels)
def _box9(self, c, s, color, mi=0, bevel=0.0, rot=0.0, uvmode="side", uvs=1.0):
    before = set(self.bm.faces)
    faces = _box1(self, c, s, color, mi, bevel=bevel, rot=rot, uvmode=None if uvmode in ("side", "top") else uvmode, uvs=uvs)
    # (a bevel replaces the box's faces: take every face the call made, not the list it returns)
    faces = [f for f in self.bm.faces if f not in before]
    if uvmode not in ("side", "top"): self.tag(faces, color, mi, uvmode, uvs)
    if uvmode in ("side", "top"):
        axis = max(range(3), key=lambda k: s[k])
        if rot:  # the long axis turned with the box: project in the box's own frame
            cr, sr = math.cos(-rot), math.sin(-rot)
            saved = {}
            for f in faces:
                for v in f.verts:
                    if v not in saved:
                        saved[v] = v.co.copy()
                        x, y = v.co.x - c[0], v.co.y - c[1]
                        v.co = Vector((cr * x - sr * y, sr * x + cr * y, v.co.z))
            _tag(self, faces, color, mi, uvmode, uvs, axis)
            for v, co in saved.items(): v.co = co
            for f in faces: f.normal_update()
        else:
            _tag(self, faces, color, mi, uvmode, uvs, axis)
    return faces
Builder.box = _box9

_quad0 = Builder.quad
def _quad9(self, pts, color, mi=0, uvs=None):
    f = _quad0(self, pts, color, mi, uvs)
    if not uvs: _tag(self, [f], color, mi, "side")
    return f
Builder.quad = _quad9

# ---- the bake: ray-traced occlusion + the old height / sky / sun terms ----------------------------------------------------------
def _hemi(nr):
    out = []
    for i in range(nr):
        z = 1 - (i + 0.5) / nr * 0.92; r = math.sqrt(max(0.0, 1 - z * z)); a = i * 2.39996
        out.append(Vector((math.cos(a) * r, math.sin(a) * r, z)))
    return out
_HEMI = _hemi(24)

# (pieces whose parts overlap by design - shingle courses - take a lighter ray term)
RAYS = {"lib_roof_panel_ob3": 0.18, "lib_roof_tin_ob1": 0.3, "lib_wall_stone_ob3": 0.3, "lib_wall_brick_ob3": 0.4, "lib_arch_ob3": 0.4,
        "lib_wall_frame_ob3": 0.3, "lib_wall_doorway_ob3": 0.3, "lib_wall_windowed_ob3": 0.3}
def _finish9(self, name, ao=0.45, top=0.25, sun=(0.35, -0.45, 0.82), bounce=0.0, reach=6.0, rays=0.62, ground=True):
    rays = RAYS.get(name, rays)
    bm = self.bm
    bm.normal_update()
    zs = [v.co.z for v in bm.verts]
    z0, z1 = min(zs), max(zs)
    span = max(1e-3, z1 - z0)
    sv = Vector(sun).normalized()
    tree = BVHTree.FromBMesh(bm)
    cache = {}
    def occl(p, n):
        key = (round(p.x, 2), round(p.y, 2), round(p.z, 2), round(n.x, 2), round(n.y, 2), round(n.z, 2))
        if key in cache: return cache[key]
        t = n.orthogonal().normalized(); bt = n.cross(t)
        acc = 0.0; wsum = 0.0
        for d in _HEMI:
            w = n * d.z + t * d.x + bt * d.y
            wt = d.z
            hit = tree.ray_cast(p, w, reach)
            o = 0.0
            if hit[0] is not None: o = 1.0 - 0.6 * (hit[3] / reach)
            elif ground and w.z < -0.05 and p.z > z0 - 0.01:
                tg = (p.z - z0 + 0.02) / -w.z
                if tg < reach: o = 0.7 * (1.0 - tg / reach)
            acc += o * wt; wsum += wt
        r = acc / wsum
        cache[key] = r
        return r
    for f in bm.faces:
        base = self.facecol.get(f, (1, 1, 1, 1))
        ctr = f.calc_center_median()
        fn = f.normal
        vt = getattr(self, "vtint", None)
        for l in f.loops:
            v = l.vert
            if vt and v in vt: base_l = tuple(base[k] * vt[v][k] for k in range(3)) + (base[3],)
            else: base_l = base
            nrm = fn if f.smooth is False else v.normal
            p = v.co + (ctr - v.co) * 0.06 + nrm * 0.04
            h = (v.co.z - z0) / span
            occ = 1.0 - ao * 0.45 * (1.0 - h) ** 1.6
            occ *= 1.0 - rays * occl(p, nrm)
            light = 0.66 + top * max(0.0, nrm.z) + 0.26 * max(0.0, nrm.dot(sv)) + bounce
            c = [max(0.0, min(1.0, base_l[k] * occ * light)) for k in range(3)]
            l[self.col] = (c[0], c[1], c[2], base[3])
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(obj)
    for m in self.mats: me.materials.append(m)
    if not self.mats: me.materials.append(material(name + "_vc"))
    return obj
Builder.finish = _finish9

# ---- export: JPEG maps, COLOR_0 as normalized u16 -------------------------------------------------------------------------------
def _pack_colors(path):
    b = open(path, "rb").read()
    jl = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + jl].decode("utf-8"))
    bo = 20 + jl
    bl = struct.unpack("<I", b[bo:bo + 4])[0]
    binc = b[bo + 8:bo + 8 + bl]
    colviews = {}
    for m in j["meshes"]:
        for pr in m["primitives"]:
            ai = pr["attributes"].get("COLOR_0")
            if ai is None: continue
            a = j["accessors"][ai]
            if a["componentType"] == 5126 and a.get("byteOffset", 0) == 0: colviews[a["bufferView"]] = ai
    # a view shared by another accessor is left alone
    for k, a in enumerate(j["accessors"]):
        if a.get("bufferView") in colviews and colviews[a["bufferView"]] != k: del colviews[a["bufferView"]]
    out = bytearray()
    for vi, bv in enumerate(j["bufferViews"]):
        data = binc[bv.get("byteOffset", 0):bv.get("byteOffset", 0) + bv["byteLength"]]
        if vi in colviews:
            fl = struct.unpack("<%df" % (len(data) // 4), data)
            data = struct.pack("<%dH" % len(fl), *[max(0, min(65535, int(round(x * 65535)))) for x in fl])
            a = j["accessors"][colviews[vi]]; a["componentType"] = 5123; a["normalized"] = True
            bv.pop("byteStride", None)
        while len(out) % 4: out.append(0)
        bv["byteOffset"] = len(out); bv["byteLength"] = len(data)
        out += data
    while len(out) % 4: out.append(0)
    j["buffers"][0]["byteLength"] = len(out)
    js = json.dumps(j, separators=(",", ":")).encode("utf-8")
    while len(js) % 4: js += b" "
    total = 12 + 8 + len(js) + 8 + len(out)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, total))
        f.write(struct.pack("<II", len(js), 0x4E4F534A)); f.write(js)
        f.write(struct.pack("<II", len(out), 0x004E4942)); f.write(bytes(out))

def export(name):
    path = os.path.join(OUT, name + ".glb")
    textured = len(bpy.data.images) > 0
    kw = dict(filepath=path, export_format="GLB", export_yup=True, export_apply=True, export_animations=False,
              export_skins=False, export_extras=False, export_cameras=False, export_lights=False, export_materials="EXPORT",
              export_texcoords=textured, export_image_format="JPEG", export_vertex_color="ACTIVE")
    try:
        bpy.ops.export_scene.gltf(export_image_quality=86, **kw)
    except TypeError:
        bpy.ops.export_scene.gltf(**kw)
    _pack_colors(path)
    tris = sum(len(p.vertices) - 2 for o in bpy.context.scene.objects if o.type == "MESH" for p in o.data.polygons)
    print("EXPORTED", name, os.path.getsize(path), "bytes", tris, "tris")
    return path, tris

# ---- rounds 2-4's pieces (their shapes), drawn with the new look --------------------------------------------------------------
exec(_before(_after(_S2, "# ---- pieces"), "manifest = {"))
_S3 = _read("make_library_models_ob3.py")
exec(_before(_S3[_S3.index("SEED3 = 9393"):], "manifest = {"))
_S4 = _read("make_library_models_ob4.py")
exec(_before(_S4[_S4.index("SEED4 = 4404"):], "manifest = {") if "manifest = {" in _S4 else _S4[_S4.index("SEED4 = 4404"):])
def mat3(kind):
    return mat_of(kind)
for _k in [k for k in MODELS if k.startswith("lib_tool_")]: del MODELS[_k]   # (the held tools are not this round's)

# ---- NEW SHAPES ---------------------------------------------------------------------------------------------------------------
def rock_mass(B, c, r, h, mi, color, rnd, sub=2, amp=0.22, facet=True, flat=0.0):
    """a faceted rock: an icosphere pushed by noise, its top a little flattened, the bottom on the ground"""
    ret = bmesh.ops.create_icosphere(B.bm, subdivisions=sub, radius=1.0)
    vs = ret["verts"]; k = rnd.uniform(0, 100)
    for v in vs:
        d = v.co.normalized()
        s = 1.0 + amp * noise.noise(Vector((d.x * 1.6 + k, d.y * 1.6, d.z * 1.6))) + 0.5 * amp * noise.noise(Vector((d.x * 3.4, d.y * 3.4 + k, d.z * 3.4)))
        p = Vector((d.x * r[0] * s, d.y * r[1] * s, d.z * h * s))
        if p.z < -h * 0.25: p.z = -h * 0.25
        if flat and p.z > h * (1 - flat): p.z = h * (1 - flat) + (p.z - h * (1 - flat)) * 0.3
        v.co = Vector((c[0] + p.x, c[1] + p.y, c[2] + p.z + h * 0.25))
    faces = list({f for v in vs for f in v.link_faces})
    B.tag(faces, color, mi, "side")
    for f in faces: f.smooth = not facet
    return faces

def paint_veins(B, faces, mi, color, seed, width=0.16, freq=0.22, zmin=1.0):
    """ore seams: a band of noise through the rock tints its vertices (blended across the faces: streaks set in the rock,
    not stuck on); `mi` is kept for the call's shape (the seams stay the rock's material)"""
    if not hasattr(B, "vtint"): B.vtint = {}
    for v in {v for f in faces for v in f.verts}:
        p = v.co
        if p.z < zmin: continue
        n = abs(noise.noise(Vector((p.x * freq + seed, p.y * freq, p.z * freq * 1.6))))
        if n < width:
            t = 1.0 - n / width
            B.vtint[v] = tuple(1.0 + (color[k] * 1.9 - 1.0) * min(1.0, t * 1.4) for k in range(3))
    return []

def disc_grid(B, nr, ns):
    """a flat disc of nr rings x ns spokes (radius 1) - a mound's skin without the square corners of a grid"""
    bm = B.bm
    ctr = bm.verts.new((0, 0, 0)); rings = []
    for i in range(1, nr + 1):
        rings.append([bm.verts.new((math.cos(a) * i / nr, math.sin(a) * i / nr, 0)) for a in (k / ns * math.tau for k in range(ns))])
    faces = []
    for k in range(ns): faces.append(bm.faces.new((ctr, rings[0][k], rings[0][(k + 1) % ns])))
    for i in range(nr - 1):
        a, b = rings[i], rings[i + 1]
        for k in range(ns): faces.append(bm.faces.new((a[k], b[k], b[(k + 1) % ns], a[(k + 1) % ns])))
    return [ctr] + [v for r in rings for v in r], faces

def crystal(B, base, dirv, L, r, mi, color, seg=6):
    """a hexagonal prism with a pointed tip, from base along dirv"""
    d = Vector(dirv).normalized()
    f1 = B.cyl((0, 0, 0), r, r * 0.92, L * 0.72, seg, color, mi, cap=False)
    f2 = B.cyl((0, 0, L * 0.72), r * 0.92, 0.0, L * 0.28, seg, tuple(min(1.0, x * 1.18) for x in color[:3]) + (1,), mi, cap=False)
    q = Vector((0, 0, 1)).rotation_difference(d)
    for v in {v for f in f1 + f2 for v in f.verts}: v.co = q @ v.co + Vector(base)
    for f in f1 + f2: f.normal_update()
    return f1 + f2

ROCK = (0.98, 0.96, 0.94, 1)
ROCK_DK = (0.84, 0.82, 0.80, 1)
CLAY, CLAY_DK, SAND = (1, 1, 1, 1), (0.78, 0.72, 0.70, 1), (1, 1, 1, 1)   # (the maps carry the colour)

def grid(B, nx, ny):
    """a flat nx x ny grid spanning -1..1 (whatever create_grid's size means in this Blender)"""
    ret = bmesh.ops.create_grid(B.bm, x_segments=nx, y_segments=ny, size=1.0)
    vs = ret["verts"]; m = max(max(abs(v.co.x), abs(v.co.y)) for v in vs) or 1.0
    for v in vs: v.co = Vector((v.co.x / m, v.co.y / m, 0.0))
    return vs

@model
def lib_ore_rock_ob3():
    rnd = random.Random(SEED9 + 40); B = Builder(); mr, mm = B.mat(mat_of("rock")), B.mat(mat_of("metal"))
    allf = []
    allf += rock_mass(B, (0.5, 0, 0), (8.6, 7.6), 9.0, mr, ROCK, rnd, sub=2, amp=0.2, flat=0.12)
    allf += rock_mass(B, (6.8, 2.8, 0), (4.2, 4.2), 6.2, mr, ROCK_DK, rnd, sub=1, amp=0.25)
    allf += rock_mass(B, (-5.4, 4.2, 0), (3.8, 3.6), 5.0, mr, ROCK, rnd, sub=1, amp=0.25)
    rock_mass(B, (2.8, -5.6, 0), (3.0, 2.4), 3.2, mr, ROCK_DK, rnd, sub=1, amp=0.3)
    for k in range(3): rock_mass(B, (rnd.uniform(-9, 10), rnd.uniform(-7.5, 7.5), 0), (1.2, 1.0), 0.9, mr, ROCK_DK, rnd, sub=0, amp=0.3)
    paint_veins(B, allf, mm, RUST, 3.1, width=0.21)                                   # rust-red seams through the rock
    for k in range(8):                                                               # glinting nuggets set in the faces
        a = rnd.uniform(0, math.tau); z = rnd.uniform(2.5, 9.0); rr = 7.6 * math.cos((z - 3.5) / 11.5)
        rock_mass(B, (0.5 + math.cos(a) * rr, math.sin(a) * rr * 0.9, z - 0.7), (1.2, 1.1), 1.1, mm, COPPER if k % 3 else hx("#F0C860"), rnd, sub=0, amp=0.12)
    B.finish("lib_ore_rock_ob3", ao=0.4, reach=7.0)

@model
def lib_ore_rock_ob1():   # (the round-1 name: the same rock, a little bigger, as round 1's bounds)
    rnd = random.Random(SEED9 + 44); B = Builder(); mr, mm = B.mat(mat_of("rock")), B.mat(mat_of("metal"))
    allf = rock_mass(B, (0, 0, 0), (10.4, 8.4), 9.6, mr, ROCK, rnd, sub=2, amp=0.2, flat=0.1)
    allf += rock_mass(B, (7.0, 4.0, 0), (5.0, 4.4), 5.4, mr, ROCK_DK, rnd, sub=1, amp=0.25)
    paint_veins(B, allf, mm, RUST, 5.3, width=0.21)
    for k in range(8):
        a = rnd.uniform(0, math.tau); z = rnd.uniform(3, 9.5); rr = 9.2 * math.cos((z - 3.5) / 12)
        rock_mass(B, (math.cos(a) * rr, math.sin(a) * rr * 0.82, z - 0.7), (1.3, 1.2), 1.1, mm, COPPER if k % 3 else hx("#F0C860"), rnd, sub=0, amp=0.12)
    B.finish("lib_ore_rock_ob1", ao=0.4, reach=7.0)

def vein9(name, kind, seed, scale=1.0):
    rnd = random.Random(seed); B = Builder(); mr = B.mat(mat_of("rock_dark")); mg = B.mat(material("b9_mat_glass_" + kind))
    C = CRYSTALS[kind]
    s = scale
    allf = rock_mass(B, (0, 0, 0), (7.6 * s, 6.6 * s), 7.0 * s, mr, ROCK, rnd, sub=2, amp=0.22, flat=0.15)
    allf += rock_mass(B, (5.6 * s, -2.0 * s, 0), (4.2 * s, 3.8 * s), 5.0 * s, mr, ROCK_DK, rnd, sub=1, amp=0.25)
    allf += rock_mass(B, (-5.0 * s, 3.0 * s, 0), (3.8 * s, 3.4 * s), 4.2 * s, mr, ROCK, rnd, sub=1, amp=0.25)
    for k in range(3): rock_mass(B, (rnd.uniform(-8, 9) * s, rnd.uniform(-6, 6) * s, 0), (1.1 * s, 0.9 * s), 0.8 * s, mr, ROCK_DK, rnd, sub=0)
    paint_veins(B, allf, mg, tuple(x * 0.75 for x in C[:3]) + (1,), seed * 0.01, width=0.08)   # the crystal's glints in the seams
    # crystal clusters breaking out of the rock (a big crown on top), points angled away from it
    clusters = [((0.4, -0.4, 6.6), (0.1, -0.15, 1), 8.0, 1.45, 5), ((4.8, -4.4, 3.2), (0.55, -0.8, 0.5), 5.6, 1.1, 3),
                ((-5.6, -1.2, 3.6), (-0.85, -0.4, 0.55), 5.2, 1.0, 3), ((-1.4, 5.4, 3.4), (-0.2, 0.9, 0.55), 4.6, 0.9, 2),
                ((6.4, 1.2, 4.2), (0.9, 0.2, 0.6), 4.2, 0.85, 2)]
    for (p, d, L, r, n) in clusters:
        d = Vector(d).normalized()
        for i in range(n):
            j = Vector((rnd.uniform(-0.45, 0.45), rnd.uniform(-0.45, 0.45), rnd.uniform(-0.2, 0.3))) if i else Vector((0, 0, 0))
            dd = (d + j).normalized()
            off = Vector((rnd.uniform(-1.2, 1.2), rnd.uniform(-1.2, 1.2), rnd.uniform(-0.4, 0.2))) if i else Vector((0, 0, 0))
            crystal(B, Vector(p) * s + off * s - dd * 0.6 * s, dd, L * s * (1.0 if i == 0 else rnd.uniform(0.45, 0.75)), r * s * (1.0 if i == 0 else 0.68), mg, C)
    B.finish(name, ao=0.35, bounce=0.12, reach=6.0)
@model
def lib_vein_diamond_ob3(): vein9("lib_vein_diamond_ob3", "diamond", SEED9 + 41)
@model
def lib_vein_emerald_ob3(): vein9("lib_vein_emerald_ob3", "emerald", SEED9 + 42)
@model
def lib_vein_star_ob3(): vein9("lib_vein_star_ob3", "star", SEED9 + 43)
@model
def lib_diamond_vein_ob2(): vein9("lib_diamond_vein_ob2", "diamond", SEED9 + 45, 1.35)
@model
def lib_emerald_vein_ob2(): vein9("lib_emerald_vein_ob2", "emerald", SEED9 + 46, 1.35)
@model
def lib_star_vein_ob2(): vein9("lib_star_vein_ob2", "star", SEED9 + 47, 1.35)

def mound(B, rx, ry, h, mi, color, seed, cut=None, rough=0.18, nr=5, ns=14):
    """a low mound on a disc skin (no square corners): rx x ry, h high; cut = y below which the front is dug back steeply"""
    vs, faces = disc_grid(B, nr, ns)
    for v in vs:
        x, y = v.co.x * rx, v.co.y * ry
        e = max(0.0, 1.0 - v.co.length ** 2)
        hgt = h * e ** 0.7 * (1 + rough * noise.noise(Vector((x * 0.2, y * 0.2, seed))))
        if cut is not None and y < cut: hgt *= max(0.2, 1 - (cut - y) * 0.35)
        rr = 1 + 0.08 * noise.noise(Vector((x * 0.15 + seed, y * 0.15, 1.0)))     # a ragged outline
        v.co = Vector((x * rr, y * rr, hgt - 0.5))
    B.tag(faces, color, mi, "side")
    for f in faces: f.smooth = False
    return faces

@model
def lib_clay_bank_ob1():
    rnd = random.Random(SEED9 + 50); B = Builder(); mc, mw, mm = B.mat(mat_of("clay")), B.mat(mat_of("wood")), B.mat(mat_of("metal"))
    mound(B, 13.6, 9.6, 4.4, mc, CLAY, 3.0, cut=-2.5)
    mound(B, 6.0, 4.4, 2.2, mc, CLAY_DK, 7.0, nr=3, ns=10)
    for k in range(4):                                                               # dug clods at the foot of the cut
        rock_mass(B, (rnd.uniform(-9, 9), rnd.uniform(-8.8, -6.0), -0.5), (1.3, 1.0), 1.0, mc, CLAY_DK, rnd, sub=0, amp=0.25)
    B.cyl((-4.5, -7.0, -0.42), 2.6, 2.6, 0.06, 12, hx("#3E5A60"), mm)               # a pool of water in the dug hollow
    a = Vector((5.0, -2.6, 1.6)); b = Vector((6.4, -1.4, 8.4))                       # a shovel stuck in the bank
    bar(B, a, b, 0.55, WOOD_DK, mw)
    bar(B, b - Vector((0.7, 0.35, 0)), b + Vector((0.7, 0.35, 0)), 0.45, WOOD_DK, mw)
    B.box((4.85, -2.75, 0.8), (2.2, 0.25, 2.4), IRON_DK, mm, rot=0.45)
    B.finish("lib_clay_bank_ob1", ao=0.35, reach=6.0)

@model
def lib_sand_sift_ob1():
    rnd = random.Random(SEED9 + 51); B = Builder(); ms, mw, mm = B.mat(mat_of("sand")), B.mat(mat_of("wood")), B.mat(mat_of("metal"))
    mound(B, 10.4, 8.8, 3.6, ms, SAND, 7.0, rough=0.1)
    sx = [(-4.6, -6.2, 0.4), (4.6, -6.2, 0.4), (4.6, -2.4, 6.6), (-4.6, -2.4, 6.6)]
    for s in (-1, 1): bar(B, (s * 4.9, -6.3, 0.3), (s * 4.9, -2.3, 6.9), 1.0, WOOD, mw, h=1.6)
    bar(B, (-4.9, -6.3, 0.3), (4.9, -6.3, 0.3), 1.0, WOOD, mw, h=1.6)
    bar(B, (-4.9, -2.3, 6.9), (4.9, -2.3, 6.9), 1.0, WOOD, mw, h=1.6)
    dquad(B, sx, IRON_DK, mm)
    for k in range(4):
        t = (k + 1) / 5
        bar(B, (-4.4, -6.2 + 3.8 * t, 0.4 + 6.2 * t), (4.4, -6.2 + 3.8 * t, 0.4 + 6.2 * t), 0.25, IRON, mm)
    B.blob((7.0, -3.8, -0.4), (2.0, 1.8, 2.6), 1, 1.0, hx("#C8B088"), mw, rnd, amp=0.12)   # a sack of sifted sand
    B.cyl((7.0, -3.8, 4.2), 0.9, 0.6, 0.9, 6, hx("#A89068"), mw)
    mound(B, 3.0, 1.8, 1.1, ms, SAND, 11.0, rough=0.1, nr=2, ns=8)                                  # a little heap under the sieve
    B.finish("lib_sand_sift_ob1", ao=0.3, reach=6.0)

@model
def lib_tree_stump_ob1():
    rnd = random.Random(SEED9 + 52); B = Builder(); mb, mr, mw = B.mat(mat_of("bark")), B.mat(mat_of("rings")), B.mat(mat_of("wood"))
    B.cyl((0, 0, -0.4), 3.7, 3.1, 4.2, 12, (0.95, 0.95, 0.95, 1), mb, cap=False, jitter=0.25, rnd=rnd)
    # the cut face: a slanted fan, end grain mapped once across it
    top = []
    for k in range(12):
        a = k / 12 * math.tau
        top.append((math.cos(a) * 3.15, math.sin(a) * 3.15, 3.8 + 0.35 * math.cos(a - 0.6)))
    f = B.quad(top, (1, 1, 1, 1), mr)
    for l in f.loops: l[B.uv].uv = (0.5 + l.vert.co.x / 6.6, 0.5 + l.vert.co.y / 6.6)
    B.cyl((0.6, 0.4, 3.9), 0.9, 0.7, 0.9, 5, (0.98, 0.92, 0.84, 1), mw)            # a split-off sliver left standing
    for k in range(5):                                                               # flared roots
        a = k / 5 * math.tau + 0.3
        B.cyl((math.cos(a) * 2.6, math.sin(a) * 2.6, -0.6), 1.5, 0.3, 1.6, 5, (0.9, 0.9, 0.9, 1), mb, rot=(math.sin(a) * 1.1, -math.cos(a) * 1.1))
    for k in range(7):                                                               # chips (the first two at round 1's spread)
        px, py = ((-5.6, 1.4), (6.8, -1.0))[k] if k < 2 else (rnd.uniform(-6, 6.5), rnd.uniform(-5.5, 5.5))
        B.box((px, py, 0.15), (1.3, 0.7, 0.25), WOOD_LT, mw, rot=rnd.uniform(0, 3))
    B.finish("lib_tree_stump_ob1", ao=0.35, reach=5.0)

@model
def lib_timber_tree_ob1():   # (round 1's name; the road's own trees + a felling ribbon are drawn in play now: OutpostData3)
    rnd = random.Random(SEED9 + 53); B = Builder(); mb = B.mat(mat_of("bark")); ml = B.mat(material("b9_mat_leaf"))
    B.cyl((0, 0, 0), 3.2, 2.0, 30, 10, (1, 1, 1, 1), mb, cap=False, jitter=0.25, rnd=rnd)
    for k in range(5):
        a = k / 5 * math.tau + 0.4
        B.cyl((math.cos(a) * 2.4, math.sin(a) * 2.4, -0.8), 1.6, 0.3, 2.2, 5, (0.9, 0.9, 0.9, 1), mb, rot=(math.sin(a) * 1.0, -math.cos(a) * 1.0))
    for (h, a, L) in ((17, 0.3, 9), (22, 2.4, 8), (26, 4.3, 7)):
        bar(B, (0, 0, h), (math.cos(a) * L, math.sin(a) * L, h + 6), 1.2, BARK, mb)
    for k in range(7):
        a = k / 7 * math.tau
        rock_mass(B, (math.cos(a) * 7.5, math.sin(a) * 7.0, 25 + rnd.uniform(-2, 3)), (6.2, 6.0), 5.2, ml, LEAF if k % 2 else LEAF_DK, rnd, sub=1, amp=0.3)
    rock_mass(B, (0, 0, 31), (7.4, 7.4), 6.4, ml, LEAF_LT, rnd, sub=1, amp=0.3)
    B.cyl((0, 0, 7.6), 3.0, 2.95, 1.6, 10, CLOTH, mb, cap=False)
    B.box((0, -2.9, 10.2), (2.6, 0.4, 2.0), hx("#E8E0D0"), mb)
    B.finish("lib_timber_tree_ob1", ao=0.4, reach=8.0)

@model
def lib_claim_post_ob1():
    rnd = random.Random(SEED9 + 54); B = Builder(); mw, ms, mm = B.mat(mat_of("wood")), B.mat(mat_of("rock")), B.mat(mat_of("metal"))
    for k in range(7):                                                               # a cairn of fitted stones round the foot
        a = k / 7 * math.tau; r = 2.8
        rock_mass(B, (math.cos(a) * r, math.sin(a) * r, 0), (1.7, 1.4), 1.5, ms, ROCK if k % 2 else ROCK_DK, rnd, sub=1, amp=0.2)
    for k in range(4):
        a = k / 4 * math.tau + 0.4
        rock_mass(B, (math.cos(a) * 1.6, math.sin(a) * 1.6, 1.8), (1.4, 1.2), 1.2, ms, ROCK, rnd, sub=1, amp=0.2)
    B.box((0, 0, 14), (1.8, 1.8, 28), W9, mw, bevel=0.5)                              # the post
    B.cyl((0, 0, 28), 1.25, 0.2, 2.0, 4, WOOD_DK, mw)                                 # its cap
    for z in (8, 20): B.box((0, 0, z), (2.1, 2.1, 0.6), IRON_DK, mm)                   # iron bands
    B.box((0, -0.95, 14.5), (1.2, 0.2, 5.5), hx("#E8E0D0"), mw)                        # a painted survey blaze
    # the pennant: a tapering two-panel flag on a cross-arm
    bar(B, (0, 0, 26.4), (11.6, 0, 26.4), 0.6, WOOD_DK, mw)
    dquad(B, [(0.8, 0, 26.0), (11.6, 0, 26.0), (11.0, 0, 21.6), (0.8, 0, 19.8)], CLOTH, mw)
    dquad(B, [(0.8, -0.05, 23.6), (11.3, -0.05, 23.8), (11.1, -0.05, 22.6), (0.8, -0.05, 22.0)], hx("#E8D890"), mw)
    B.finish("lib_claim_post_ob1", ao=0.35, reach=6.0)

def foundation9(name, top_z, bot_z, half, seed):
    rnd = random.Random(seed); B = Builder(); ms = B.mat(mat_of("stone"))
    hgt = top_z - bot_z
    B.box((0, 0, bot_z + hgt / 2 - 0.6), (half * 2 - 1.2, half * 2 - 1.2, hgt - 1.2), W9, ms)       # the core
    B.box((0, 0, top_z - 0.6), (half * 2 - 0.4, half * 2 - 0.4, 1.2), W1, ms, bevel=0.5)            # the chamfered cap course
    B.box((0, 0, bot_z + 1.6), (half * 2, half * 2, 3.2), STONE_DK, ms, bevel=0.5)                   # a plinth at the land
    for sx in (-1, 1):
        for sy in (-1, 1):
            for k in range(2):                                                                      # proud quoins
                z = bot_z + 3.4 + k * (hgt - 5) / 2 + (hgt - 5) / 4
                w = 3.6 if k % 2 == 0 else 2.6
                B.box((sx * (half - w / 2 + 0.05), sy * (half - 1.3 + 0.05), z), (w, 2.6, (hgt - 5) / 2 - 0.4), W1, ms)
                B.box((sx * (half - 1.3 + 0.05), sy * (half - w / 2 + 0.05), z), (2.6, w, (hgt - 5) / 2 - 0.4), W1, ms)
    B.finish(name, ao=0.3, reach=6.0)

@model
def lib_foundation_ob3(): foundation9("lib_foundation_ob3", 4.05, -14.0, 16.1, SEED9 + 60)
@model
def lib_foundation_ob1(): foundation9("lib_foundation_ob1", 1.54, -5.0, 16.7, SEED9 + 61)

manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_b9.py", "seed": SEED9,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    TEX.clear()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_b9_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
