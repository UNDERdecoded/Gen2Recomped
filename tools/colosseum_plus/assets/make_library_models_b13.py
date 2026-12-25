# COLOSSEUM+ asset library (BUILD round 13, 2026-12-23, tag "-- build13"): MORE ORIGINAL PIECES for ORRE OUTPOSTS (user: "add
# more models for bases, make original ... high quality, match the game art, not primitive"). Whole HOUSE KITS (adobe cottage,
# timber workshop, market stall, watchtower, greenhouse, bike garage) and yard / town pieces in Orre's styles (desert town,
# rail / industrial, Phenac stone): ranch gate, adobe garden wall, twin street lamp, direction signpost, stone planter with
# desert plants, stave water tank, market canopy, plank deck, rail buffer stop, Phenac fountain, stone bench, clay pots.
# Same look as round 9 (make_library_models_b9.py, exec'd for its helpers): painted 128 px tileable JPEG maps (names carry the
# GFX-PBR kind: b9_* / b13_wood* / b13_stone* / b13_metal* / b13_glass*), box-mapped UVs, ray-traced AO in COLOR_0 (u16).
# New maps here: striped awning canvas, terracotta barrel tiles, glazing, water, leaves, glazed pottery.
# Built headless from code: no disc data, no reference image; seeded. Run:
#   blender.exe -b --factory-startup --python make_library_models_b13.py -- <outdir> [name,name,...]
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y (the game's +Z). Origin = the middle of
# the footprint at the bottom. The BUILD rows (outpost/OutpostData13.lua) carry the footprints, collision boxes and the
# house kits' DOOR spots (for BUILD-14's warp / open doors).
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_S9 = open(os.path.join(_here, "make_library_models_b9.py"), encoding="utf-8").read()
exec(_S9[:_S9.rindex("\nmanifest = {")])          # round 9's helpers, look and export (its own models are dropped below)
MODELS.clear()
SEED13 = 1313

# ---- new painted maps -------------------------------------------------------------------------------------------------------
def tex_canvas13(name, seed, a=(0.74, 0.22, 0.16), b=(0.93, 0.87, 0.72), stripes=4):
    n = TEXN
    u = np.arange(n)[None, :] / n
    band = (np.floor(u * stripes * 2) % 2)                                   # stripes along U
    band = np.repeat(band, n, axis=0)
    weave = 0.92 + 0.08 * ((np.arange(n)[:, None] + np.arange(n)[None, :]) % 2)
    m = fbm(n, seed, 3, 4)
    fade = 0.86 + 0.18 * m
    streak = np.clip((fbm(n, seed + 3, 10, 2, (1, 0.15)) - 0.55) * 2.5, 0, 1) * 0.12
    rgb = (_col(a) * band[:, :, None] + _col(b) * (1 - band[:, :, None])) * (fade * weave - streak)[:, :, None]
    return _img(name, rgb)

def tex_tile13(name, seed):
    """terracotta barrel tiles in courses (rows along V), sun-faded"""
    n = TEXN; rows = 6; h = n // rows; cols = 8; w = n // cols
    rgb = np.zeros((n, n, 3)); g = fbm(n, seed, 4, 4)
    rnd = random.Random(seed)
    for r in range(rows):
        for c in range(cols):
            t = rnd.uniform(0.82, 1.08); hue = rnd.uniform(-0.04, 0.05)
            for x in range(c * w, c * w + w):
                fx = (x - c * w) / w
                curve = 0.62 + 0.45 * math.sin(fx * math.pi)                  # the barrel's round
                for y in range(r * h, r * h + h):
                    fy = (y - r * h) / h
                    k = t * curve * (0.80 + 0.26 * fy) * (0.85 + 0.25 * g[y, x])
                    if fy > 0.9: k *= 0.62                                   # the course's shadow line
                    rgb[y, x] = (0.74 * k * (1 + hue), 0.40 * k, 0.26 * k * (1 - hue))
    return _img(name, rgb)

def tex_glass13(name, seed):
    n = TEXN
    v = np.arange(n)[:, None] / n; u = np.arange(n)[None, :] / n
    sheen = np.clip(1 - np.abs((u + v * 0.6) % 1.0 - 0.35) * 5, 0, 1) ** 2   # a diagonal sky reflection
    m = fbm(n, seed, 3, 4)
    dirt = np.clip((fbm(n, seed + 4, 6, 3, (1, 0.3)) - 0.5) * 2, 0, 1) * (v ** 2)
    k = 0.70 + 0.15 * m
    rgb = _col((0.50, 0.70, 0.74)) * k[:, :, None] + _col((0.85, 0.95, 0.96)) * (0.45 * sheen)[:, :, None]
    rgb = rgb * (1 - 0.35 * dirt[:, :, None]) + _col((0.55, 0.48, 0.36)) * (0.35 * dirt)[:, :, None]
    return _img(name, rgb)

def tex_water13(name, seed):
    n = TEXN
    m = fbm(n, seed, 4, 4); r = fbm(n, seed + 2, 8, 3, (1, 0.5))
    k = 0.75 + 0.3 * m
    glint = np.clip((r - 0.68) * 6, 0, 1)
    rgb = _col((0.20, 0.46, 0.58)) * k[:, :, None] + _col((0.80, 0.94, 0.98)) * (0.6 * glint)[:, :, None]
    return _img(name, rgb)

def tex_leaf13(name, seed, base=(0.36, 0.50, 0.26)):
    n = TEXN
    m = fbm(n, seed, 6, 4); f = fbm(n, seed + 5, 18, 2)
    veins = np.clip(1 - np.abs(((np.arange(n)[None, :] / n * 6) % 1.0) - 0.5) * 18, 0, 1) * 0.12
    k = 0.72 + 0.35 * m + 0.10 * (f - 0.5) + veins
    rgb = _col(base) * k[:, :, None]
    return _img(name, rgb)

def tex_pottery13(name, seed):
    n = TEXN
    m = fbm(n, seed, 3, 5); v = np.arange(n)[:, None] / n
    bands = (np.abs(((v * 5) % 1.0) - 0.5) < 0.06).astype(float)            # painted rings
    k = 0.82 + 0.22 * m
    rgb = _col((0.72, 0.42, 0.26)) * k[:, :, None]
    rgb = rgb * (1 - bands[:, :, None]) + _col((0.30, 0.20, 0.16)) * bands[:, :, None]
    return _img(name, np.repeat(rgb, 1, axis=1))

def tex_iron13(name, seed):
    return tex_metal9(name, seed, base=(0.26, 0.27, 0.30), amount=0.25)

SMALL13 = {"glass", "leaf", "pottery", "iron", "plain", "water", "canvas_b", "brick", "rock", "sand", "tile"}   # (secondary maps: 64 px)
def mat13(kind):
    global TEXN
    if kind in TEX: return TEX[kind]
    if kind == "plain":                                                             # vertex colour only (no map)
        m = material("b13_mat_plain"); TEX[kind] = m; return m
    TEXN = 64 if kind in SMALL13 else 128
    try:
        return _mat13(kind)
    finally:
        TEXN = 128

def _mat13(kind):
    mk = {
        "canvas": lambda: tex_canvas13("b13_wood_canvas", SEED13 + 1),
        "canvas_b": lambda: tex_canvas13("b13_wood_canvasb", SEED13 + 2, a=(0.20, 0.42, 0.52), b=(0.92, 0.88, 0.76), stripes=3),
        "tile": lambda: tex_tile13("b13_stone_tile", SEED13 + 3),
        "glass": lambda: tex_glass13("b13_glass", SEED13 + 4),
        "water": lambda: tex_water13("b13_glass_water", SEED13 + 5),
        "leaf": lambda: tex_leaf13("b13_wood_leaf", SEED13 + 6),
        "pottery": lambda: tex_pottery13("b13_stone_pot", SEED13 + 7),
        "iron": lambda: tex_iron13("b13_metal_iron", SEED13 + 8),
        "sandstone": lambda: tex_ashlar9("b13_stone_sand", SEED13 + 9, base=(0.86, 0.76, 0.60), rows=5, wmin=22, wmax=44, mortar_c=(0.62, 0.54, 0.42)),
    }.get(kind)
    if not mk: return mat_of(kind)
    m = material("b13_mat_" + kind, mk())
    TEX[kind] = m
    return m

_finish13_0 = Builder.finish
def _finish13(self, name, **kw):
    down = [f for f in self.bm.faces if (f.normal_update() or True) and f.normal.z < -0.95]
    for f in down:
        if f in self.facecol: del self.facecol[f]
    bmesh.ops.delete(self.bm, geom=down, context="FACES_ONLY")
    return _finish13_0(self, name, **kw)
Builder.finish = _finish13

# ---- shape helpers --------------------------------------------------------------------------------------------------------
def slab(B, top, thick, color, mi):
    """a slab whose TOP is the quad `top` (4 points, counter-clockwise from above), `thick` deep straight down"""
    bot = [(p[0], p[1], p[2] - thick) for p in top]
    B.quad(top, color, mi)
    B.quad(list(reversed(bot)), color, mi)
    for i in range(4):
        j = (i + 1) % 4
        B.quad([bot[i], bot[j], top[j], top[i]], color, mi)

def gable(B, cx, cy, z0, w, d, rise, over, mi, color, thick=1.6, ridge_mi=None, ridge_col=None):
    """a gable roof over a w (X) x d (Y) box at eave height z0, ridge along X, `over` overhang"""
    hw, hd = w / 2 + over, d / 2 + over
    zr = z0 + rise; ze = z0 - over * rise / (d / 2)
    # front slope (-Y) and back slope (+Y)
    slab(B, [(cx - hw, cy - hd, ze), (cx + hw, cy - hd, ze), (cx + hw, cy, zr), (cx - hw, cy, zr)], thick, color, mi)
    slab(B, [(cx - hw, cy, zr), (cx + hw, cy, zr), (cx + hw, cy + hd, ze), (cx - hw, cy + hd, ze)], thick, color, mi)
    if ridge_mi is not None:
        B.box((cx, cy, zr + 0.4), (w + over * 2 + 0.4, 2.2, 1.6), ridge_col or W9, ridge_mi, bevel=0.4)

def gable_end(B, cx, y, z0, w, rise, color, mi, inset=0.0):
    """the triangle wall under a gable (both faces)"""
    pts = [(cx - w / 2, y, z0), (cx + w / 2, y, z0), (cx, y, z0 + rise)]
    B.quad(pts, color, mi); B.quad(list(reversed(pts)), color, mi)

def window(B, x, y, z, w, h, mg, mw, face=-1, shutters=None, ms=None):
    """a framed glazed window on a wall face at y (face -1 = front -Y, +1 = back), centre (x, z)"""
    dy = face * 0.55
    B.box((x, y + dy, z), (w + 1.6, 0.8, h + 1.6), WOOD_DK, mw)                       # frame
    B.box((x, y + dy * 1.6, z), (w, 0.3, h), W1, mg)                                  # the glass
    B.box((x, y + dy * 2.0, z), (0.6, 0.5, h), WOOD_DK, mw)                           # mullion
    B.box((x, y + dy * 2.0, z), (w, 0.5, 0.6), WOOD_DK, mw)                           # transom
    B.box((x, y + dy * 2.2, z - h / 2 - 1.2), (w + 2.6, 1.6, 0.9), WOOD_LT, mw)        # the sill
    if shutters is not None:
        for s in (-1, 1):
            B.box((x + s * (w / 2 + 2.4), y + dy * 1.8, z), (3.0, 0.5, h + 1.0), shutters, ms or mw)

def door(B, x, y, z0, w, h, mw, mm, face=-1, col=None):
    """a closed plank door in a frame, on a wall face at y; its leaf is a separate part BUILD-14 can swap"""
    dy = face * 0.6
    B.box((x, y + dy, z0 + h / 2 + 0.6), (w + 2.4, 1.0, h + 1.2), WOOD_DK, mw)       # frame
    B.box((x, y + dy * 1.5, z0 + h / 2), (w, 0.8, h), col or WOOD, mw)              # the leaf
    for k in range(3):
        B.box((x - w / 2 + w / 3 * (k + 0.5), y + dy * 2.2, z0 + h / 2), (0.4, 0.3, h - 1.0), WOOD_DK, mw)
    for zz in (z0 + 3.0, z0 + h - 3.0):
        B.box((x, y + dy * 2.4, zz), (w - 0.6, 0.4, 1.0), IRON_DK, mm)                # iron straps
    B.box((x + w / 2 - 1.6, y + dy * 2.8, z0 + h * 0.5), (0.9, 0.9, 0.9), hx("#C8A050"), mm)  # the latch

def flower_box(B, x, y, z, w, mw, ml, face=-1):
    B.box((x, y + face * 2.0, z), (w, 3.0, 2.4), WOOD_DK, mw)
    rnd = random.Random(int(x * 13 + z * 7))
    for k in range(int(w // 3.2)):
        px = x - w / 2 + 1.6 + k * 3.2
        B.blob((px, y + face * 2.0, z + 1.0), (1.4, 1.3, 1.5), 1, 1.0, LEAF if k % 2 else LEAF_DK, ml, rnd=rnd, amp=0.25)
        if k % 2 == 0: B.box((px, y + face * 2.6, z + 2.6), (0.9, 0.9, 0.9), BERRY if k % 4 == 0 else hx("#E8D070"), ml)

def plant_agave(B, c, s, ml, rnd):
    for k in range(9):
        a = k / 9 * math.tau + rnd.uniform(-0.2, 0.2)
        L = s * rnd.uniform(0.8, 1.1)
        tip = (c[0] + math.cos(a) * L * 0.75, c[1] + math.sin(a) * L * 0.75, c[2] + L * (0.55 + 0.35 * (k % 3) / 2))
        bar(B, c, tip, 0.9 * s / 6, LEAF if k % 2 else LEAF_LT, ml, h=0.35 * s / 6)

def cactus(B, c, h, ml):
    B.cyl(c, 1.6, 1.4, h, 8, LEAF_DK, ml)
    B.cyl((c[0], c[1], c[2] + h), 1.4, 0.4, 0.8, 8, LEAF_DK, ml)
    for s, zz in ((1, h * 0.45), (-1, h * 0.6)):
        bar(B, (c[0], c[1], c[2] + zz), (c[0] + s * 3.0, c[1], c[2] + zz), 1.8, LEAF_DK, ml)
        B.cyl((c[0] + s * 3.0, c[1], c[2] + zz - 0.6), 0.9, 0.8, h * 0.3, 6, LEAF_DK, ml)

# ---- HOUSE KITS ----------------------------------------------------------------------------------------------------------
@model
def lib_cottage_b13():
    """adobe cottage 48 x 40: plinth, adobe walls with timber lintels, shingle gable roof, chimney, porch, door, windows, boxes"""
    B = Builder(); ma, mw, ms, mg, mm, mt = (B.mat(mat13(k)) for k in ("adobe", "wood", "shingle", "glass", "plain", "stone")); mb, ml = mt, mm
    W, D, H = 46.0, 34.0, 24.0
    B.box((0, 2, 1.2), (W + 2, D + 2, 2.4), STONE_DK, mt)                 # plinth
    B.box((0, 2, 2.4 + H / 2), (W, D, H), W1, ma, bevel=0.6)                          # the walls
    for sx in (-1, 1):                                                                # corner buttresses
        for sy in (-1, 1):
            B.box((sx * (W / 2 - 1.0), 2 + sy * (D / 2 - 1.0), 2.4 + H * 0.4), (3.6, 3.6, H * 0.8), ADOBE_DK, ma)
    B.box((0, 2, 2.4 + H + 0.6), (W + 1.0, D + 1.0, 1.2), WOOD_DK, mw)                 # top beam
    for k in range(3):                                                                # vigas poking out under the eave
        x = -W / 2 + 8 + k * (W - 16) / 2
        for sy in (-1, 1): B.box((x, 2 + sy * (D / 2 + 1.0), 2.4 + H - 1.2), (1.6, 2.6, 1.6), WOOD_DK, mw)
    gable(B, 0, 2, 2.4 + H + 1.2, W, D, 14.0, 3.0, ms, W1, ridge_mi=mw, ridge_col=WOOD_DK)
    for sy in (-1, 1): gable_end(B, 0, 2 + sy * D / 2, 2.4 + H + 1.2, W, 14.0 * (D / 2) / (D / 2 + 0.01), ADOBE, ma)
    B.box((13, 6, 2.4 + H + 10), (6, 6, 16), W9, mb)                        # chimney
    B.box((13, 6, 2.4 + H + 18.4), (7.2, 7.2, 1.2), STONE_LT, mt)
    for dx in (-1.4, 1.4): B.cyl((13 + dx, 6, 2.4 + H + 19), 0.9, 0.8, 2.2, 6, hx("#A0583A"), mb)
    # front (-Y): porch deck, two posts, a little shed roof, the door, two windows with boxes
    yf = 2 - D / 2
    B.box((0, yf - 4.5, 1.4), (22, 9, 2.8), WOOD, mw)                                 # porch deck
    B.box((0, yf - 9.2, 0.7), (22, 0.6, 0.6), WOOD_DK, mw)
    B.box((0, yf - 10.2, 0.6), (12, 2.4, 1.2), STONE, mt)                             # a step
    for sx in (-1, 1):
        B.box((sx * 10, yf - 8.2, 2.8 + 8.5), (1.8, 1.8, 17), WOOD_DK, mw)
    slab(B, [(-12.5, yf - 10.0, 2.8 + 17.5), (12.5, yf - 10.0, 2.8 + 17.5), (12.5, yf, 2.8 + 21), (-12.5, yf, 2.8 + 21)], 1.2, W1, ms)
    door(B, 0, yf, 2.8, 9.0, 16.0, mw, mm)
    for sx in (-1, 1):
        window(B, sx * 15.5, yf, 2.4 + 13, 7.0, 7.0, mg, mw, shutters=hx("#4E7A8A"))
        flower_box(B, sx * 15.5, yf, 2.4 + 7.2, 9.0, mw, ml)
    for sx in (-1, 1):                                                                # side windows
        x = sx * (W / 2 + 0.01)
        B.box((x + sx * 0.5, 2, 2.4 + 13), (0.8, 7.6, 8.6), WOOD_DK, mw)
        B.box((x + sx * 0.8, 2, 2.4 + 13), (0.3, 6.0, 7.0), W1, mg)
    B.box((-W / 2 - 2.6, 10, 4.5), (3.4, 3.4, 9), hx("#9A7650"), mw)                  # a rain barrel
    B.cyl((-W / 2 - 2.6, 10, 9.0), 1.9, 1.9, 0.5, 8, IRON_DK, mm)
    B.finish("lib_cottage_b13", ao=0.4, reach=8.0, rays=0.5)

@model
def lib_workshop_b13():
    """timber-frame workshop 56 x 44: stone foot, plank walls with dark frame, tin shed roof, double doors, lean-to, vent stack"""
    B = Builder(); mw, mk, mt, mn, mm, mg = (B.mat(mat13(k)) for k in ("wood", "wood_dark", "stone", "tin", "plain", "glass"))
    W, D, H = 50.0, 36.0, 26.0
    B.box((0, 0, 2.0), (W + 1.5, D + 1.5, 4.0), W9, mt)                   # stone foot
    B.box((0, 0, 4 + H / 2), (W, D, H), W1, mw)                                       # plank walls
    for k in range(6):                                                                # the dark timber frame: posts
        x = -W / 2 + k * W / 5
        for sy in (-1, 1): B.box((x, sy * (D / 2 + 0.5), 4 + H / 2), (2.2, 1.2, H), W9, mk)
    for sx in (-1, 1):
        for k in range(1, 4): B.box((sx * (W / 2 + 0.5), -D / 2 + k * D / 4, 4 + H / 2), (1.2, 2.2, H), W9, mk)
    for zz in (4 + H * 0.55, 4 + H - 0.6):                                           # rails
        for sy in (-1, 1): B.box((0, sy * (D / 2 + 0.6), zz), (W + 1.4, 1.2, 1.4), W9, mk)
    # tin shed roof, high at the back, with a fascia
    zf, zb = 4 + H + 1.0, 4 + H + 9.0
    slab(B, [(-W / 2 - 3, -D / 2 - 5, zf), (W / 2 + 3, -D / 2 - 5, zf), (W / 2 + 3, D / 2 + 3, zb), (-W / 2 - 3, D / 2 + 3, zb)], 1.0, W1, mn)
    B.box((0, -D / 2 - 5, zf - 0.8), (W + 6.4, 0.8, 2.0), WOOD_DK, mw)
    for sx in (-1, 1):                                                                # the sides under the slope
        pts = [(sx * W / 2, -D / 2, 4 + H), (sx * W / 2, D / 2, 4 + H), (sx * W / 2, D / 2, zb - 0.8)]
        B.quad(pts if sx > 0 else list(reversed(pts)), W1, mw)
        B.quad(list(reversed(pts)) if sx > 0 else pts, W1, mw)
    # big double doors (front), a window each side
    yf = -D / 2
    B.box((-6, yf - 0.8, 4 + 10), (12, 1.0, 20), WOOD_DK, mw)                         # the door frame
    for s in (-1, 1):
        B.box((-6 + s * 2.8, yf - 1.3, 4 + 9.5), (5.4, 0.8, 19), WOOD, mw)
        bar(B, (-6 + s * 0.5, yf - 1.9, 5.5), (-6 + s * 5.0, yf - 1.9, 21), 0.9, WOOD_DK, mw)   # Z braces
        for zz in (7, 20): B.box((-6 + s * 2.8, yf - 1.9, zz), (5.0, 0.4, 0.9), IRON_DK, mm)
    for x in (12.0, -19.5):
        window(B, x, yf, 4 + 15, 7.0, 6.0, mg, mw)
    B.box((12.0, yf - 2.6, 4 + 21.5), (12, 3.0, 0.8), hx("#C8A050"), mm)              # the shop board
    # lean-to on the right (+X): an anvil, a quench barrel, a grindstone
    lx = W / 2 + 7
    for sy in (-1, 1): B.box((lx + 5, sy * 12, 4 + 8), (1.8, 1.8, 16), WOOD_DK, mw)
    slab(B, [(W / 2, -14, 4 + 18), (lx + 7, -14, 4 + 15), (lx + 7, 14, 4 + 15), (W / 2, 14, 4 + 18)], 0.8, W1, mn)
    B.box((lx, -4, 2.0), (12, 22, 4), STONE_DK, mt)
    B.box((lx, -6, 4 + 2.5), (2.8, 2.8, 5), WOOD_DK, mw)                              # anvil stump + anvil
    B.box((lx, -6, 4 + 5.6), (5.2, 2.2, 1.4), IRON_DK, mm, bevel=0.3)
    B.cyl((lx, 4, 4), 2.6, 2.4, 6, 10, WOOD, mw)                                      # quench barrel
    B.cyl((lx, 4, 9.6), 2.5, 2.5, 0.2, 10, hx("#2E4A58"), mm)
    for zz in (5.2, 8.6): B.cyl((lx, 4, zz), 2.7, 2.7, 0.4, 10, IRON_DK, mm)
    # vent stack through the roof
    B.cyl((-14, 8, zf + 4), 1.8, 1.8, 12, 8, IRON, mm)
    B.cyl((-14, 8, zf + 15.6), 3.0, 0.6, 2.2, 8, IRON_DK, mm)
    for v in B.bm.verts: v.co.x -= 7                                                  # centre the footprint (the lean-to is on +X): OutpostData13 boxes
    B.finish("lib_workshop_b13", ao=0.4, reach=8.0, rays=0.5)

@model
def lib_market_stall_b13():
    """market stall 32 x 20: counter with crates of produce, striped canvas awning on four posts, a price board"""
    B = Builder(); mw, mk, mc, mm, ml, mp = (B.mat(mat13(k)) for k in ("wood", "wood_dark", "canvas", "plain", "leaf", "pottery"))
    rnd = random.Random(SEED13 + 21)
    for sx in (-1, 1):
        for sy in (-1, 1):
            B.box((sx * 14.5, sy * 8.5, 11.5 if sy > 0 else 10.5), (1.6, 1.6, 23 if sy > 0 else 21), WOOD_DK, mk)
    B.box((0, -6.0, 4.5), (28, 5, 9), W1, mw)                                         # the counter
    B.box((0, -6.0, 9.4), (30, 6.4, 0.9), WOOD_DK, mk, bevel=0.3)
    for k in range(5): B.box((-11.2 + k * 5.6, -8.6, 4.5), (0.4, 0.4, 8.4), WOOD_DK, mk)
    B.box((0, 7.0, 6.0), (28, 3, 12), W1, mw)                                         # back shelf
    for k in range(3): B.box((0, 7.0, 4 + k * 3.6), (28.4, 3.6, 0.6), WOOD_DK, mk)
    cols = (BERRY, hx("#E8A040"), hx("#88B048"), hx("#E8D070"))
    for k in range(4):                                                                # produce crates on the counter
        x = -10.5 + k * 7
        B.box((x, -6.0, 11.2), (6.2, 4.6, 2.6), WOOD_LT, mw)
        for j in range(3):
            B.cyl((x - 1.8 + j * 1.8 + rnd.uniform(-0.2, 0.2), -6.0 + rnd.uniform(-0.8, 0.8), 12.4), 1.1, 0.5, 1.1, 5, cols[k], ml)
    for k in range(4):                                                                # jars on the back shelf
        B.cyl((-9 + k * 6, 7.0, 11.0), 1.3, 1.0, 3.0, 8, W9, mp)
    # the awning: a pitched striped canvas with a scalloped valance
    slab(B, [(-16.5, -12.5, 19.5), (16.5, -12.5, 19.5), (16.5, 9.5, 24.5), (-16.5, 9.5, 24.5)], 0.5, W1, mc)
    for k in range(11):
        x = -15 + k * 3.0
        B.quad([(x - 1.5, -12.6, 19.4), (x + 1.5, -12.6, 19.4), (x, -12.6, 17.2)], W1, mc)
        B.quad([(x, -12.6, 17.2), (x + 1.5, -12.6, 19.4), (x - 1.5, -12.6, 19.4)], W1, mc)
    B.box((0, -12.8, 15.0), (9, 0.6, 3.2), hx("#2A3A30"), mk)                         # hanging price board
    for sx in (-3.8, 3.8): bar(B, (sx, -12.7, 16.6), (sx, -12.7, 19.4), 0.3, IRON_DK, mm)
    B.finish("lib_market_stall_b13", ao=0.35, reach=6.0)

@model
def lib_watchtower_b13():
    """timber watchtower 24 x 24: four splayed legs with X bracing, a railed platform at 30, a pyramid tin roof, a ladder"""
    B = Builder(); mw, mk, mn, mm, mt = (B.mat(mat13(k)) for k in ("wood", "wood_dark", "tin", "plain", "stone"))
    P = 30.0
    for sx in (-1, 1):
        for sy in (-1, 1):
            B.box((sx * 10.5, sy * 10.5, 1.2), (4.4, 4.4, 2.4), STONE, mt)  # pier stones
            bar(B, (sx * 10.5, sy * 10.5, 2.0), (sx * 8.0, sy * 8.0, P + 13), 2.0, WOOD_DK, mk)
    for zz, f in ((P - 14, 0.95),):                                         # X bracing on each side
        for s in (-1, 1):
            a = 10.5 - (zz - 2) / (P + 11) * 2.5; b = 10.5 - (zz + 10 - 2) / (P + 11) * 2.5
            bar(B, (-a, s * a, zz), (b, s * b, zz + 10), 0.9, WOOD, mw); bar(B, (a, s * a, zz), (-b, s * b, zz + 10), 0.9, WOOD, mw)
            bar(B, (s * a, -a, zz), (s * b, b, zz + 10), 0.9, WOOD, mw); bar(B, (s * a, a, zz), (s * b, -b, zz + 10), 0.9, WOOD, mw)
    B.box((0, 0, P), (22, 22, 1.4), W1, mw)                                           # platform deck
    for k in range(7): B.box((-9 + k * 3, 0, P - 1.1), (1.0, 22.4, 0.9), WOOD_DK, mk)  # joists
    for s in (-1, 1):                                                                 # railings
        B.box((0, s * 10.6, P + 6.4), (21.6, 1.0, 1.0), WOOD_DK, mk); B.box((s * 10.6, 0, P + 6.4), (1.0, 21.6, 1.0), WOOD_DK, mk)
        B.box((0, s * 10.6, P + 3.0), (21.0, 0.6, 0.6), WOOD, mw); B.box((s * 10.6, 0, P + 3.0), (0.6, 21.0, 0.6), WOOD, mw)
        for k in range(4):
            B.box((-6.0 + k * 4.0, s * 10.6, P + 3.6), (0.5, 0.5, 5.6), WOOD, mw); B.box((s * 10.6, -6.0 + k * 4.0, P + 3.6), (0.5, 0.5, 5.6), WOOD, mw)
    # pyramid roof on the leg tops
    zr = P + 13; tip = P + 22
    for (a, b) in (((-12.5, -12.5), (12.5, -12.5)), ((12.5, -12.5), (12.5, 12.5)), ((12.5, 12.5), (-12.5, 12.5)), ((-12.5, 12.5), (-12.5, -12.5))):
        pts = [(a[0], a[1], zr), (b[0], b[1], zr), (0, 0, tip)]
        B.quad(pts, W1, mn); B.quad(list(reversed(pts)), W9, mn)
    B.cyl((0, 0, tip - 0.4), 0.5, 0.3, 4.0, 6, IRON_DK, mm)                           # a weather vane rod
    B.box((1.4, 0, tip + 3.0), (3.2, 0.3, 1.4), IRON_DK, mm)
    B.cyl((0, 0, P + 13), 1.6, 1.6, 1.0, 8, hx("#C8A050"), mm)                         # a hanging bell under the roof
    B.cyl((0, 0, P + 10.6), 1.6, 0.9, 2.4, 8, hx("#C8A050"), mm)
    # the ladder up the front (-Y)
    for sx in (-2.4, 2.4): bar(B, (sx, -12.6, 0), (sx, -10.0, P + 1), 0.8, WOOD_DK, mk)
    for k in range(11):
        t = (k + 0.5) / 11
        B.box((0, -12.6 + 2.6 * t, P * t), (4.8, 0.6, 0.6), WOOD, mw)
    B.finish("lib_watchtower_b13", ao=0.35, reach=7.0)

@model
def lib_greenhouse_b13():
    """greenhouse 40 x 28: brick knee wall, iron frame with glazing, a glass gable roof with a ridge vent, planting beds, door"""
    B = Builder(); mb, mi, mg, mw = (B.mat(mat13(k)) for k in ("brick", "iron", "glass", "wood")); ml = mp = B.mat(mat13("plain"))
    W, D, K, H = 38.0, 26.0, 5.0, 18.0
    B.box((0, 0, K / 2), (W, D, K), W1, mb)                                # knee wall
    B.box((0, 0, K + 0.3), (W + 0.8, D + 0.8, 0.6), STONE_LT, mb)
    B.box((0, 0, K + H / 2 + 0.6), (W - 0.6, D - 0.6, H), W1, mg)                      # the glazing (one shell)
    for k in range(7):                                                                # iron mullions, front / back
        x = -W / 2 + k * W / 6
        for sy in (-1, 1): B.box((x, sy * (D / 2), K + H / 2 + 0.6), (0.8, 0.8, H), W1, mi)
    for k in range(5):
        y = -D / 2 + k * D / 4
        for sx in (-1, 1): B.box((sx * (W / 2), y, K + H / 2 + 0.6), (0.8, 0.8, H), W1, mi)
    for zz in (K + H * 0.5, K + H + 0.6):
        for sy in (-1, 1): B.box((0, sy * D / 2, zz), (W + 0.6, 0.9, 0.7), W1, mi)
        for sx in (-1, 1): B.box((sx * W / 2, 0, zz), (0.9, D + 0.6, 0.7), W1, mi)
    z0 = K + H + 1.0; rise = 9.0
    gable(B, 0, 0, z0, W, D, rise, 0.8, mg, W1, thick=0.5)
    for k in range(7):                                                                # roof glazing bars
        x = -W / 2 + k * W / 6
        bar(B, (x, -D / 2 - 0.8, z0 - 0.3), (x, 0, z0 + rise + 0.2), 0.7, W1, mi); bar(B, (x, D / 2 + 0.8, z0 - 0.3), (x, 0, z0 + rise + 0.2), 0.7, W1, mi)
    B.box((0, 0, z0 + rise + 0.6), (W + 1.6, 1.6, 1.0), W1, mi)
    slab(B, [(-8, -2.5, z0 + rise + 2.6), (8, -2.5, z0 + rise + 2.6), (8, 0.3, z0 + rise + 1.4), (-8, 0.3, z0 + rise + 1.4)], 0.4, W1, mg)  # the ridge vent, propped open
    for sy in (-1, 1): gable_end(B, 0, sy * D / 2, z0, W, rise, W1, mg)
    # the door (front) and the plants pressing on the glass
    door(B, 0, -D / 2, K - 4.2, 8.0, 17.0, mw, mi, col=hx("#5E8A6A"))
    rnd = random.Random(SEED13 + 31)
    for k in range(6):
        x = -W / 2 + 3 + k * (W - 6) / 5
        for sy in (-1,):
            if abs(x) < 5 and sy < 0: continue
            B.blob((x, sy * (D / 2 - 3.0), K + 1.0), (2.6, 2.2, 3.4 + rnd.uniform(0, 2)), 1, 1.0, LEAF if k % 2 else LEAF_LT, ml, rnd=rnd, amp=0.3)
    for k in range(3): B.cyl((-W / 2 - 2.0, -8 + k * 6, 0), 1.6, 2.0, 3.0, 8, W9, mp)  # pots by the wall
    for k in range(3): B.blob((-W / 2 - 2.0, -8 + k * 6, 2.6), (1.8, 1.8, 2.0), 1, 1.0, LEAF_DK, ml, rnd=rnd, amp=0.3)
    B.finish("lib_greenhouse_b13", ao=0.35, reach=7.0, rays=0.45)

@model
def lib_bike_garage_b13():
    """bike garage 40 x 44: block foot, corrugated tin walls, a barrel-vault roof, a half-raised roller door, drums, tyres, sign"""
    B = Builder(); mn, mt, mm, mw, mi, mc = (B.mat(mat13(k)) for k in ("tin", "stone", "plain", "wood", "iron", "canvas_b"))
    W, D, H = 36.0, 40.0, 20.0
    B.box((0, 0, 2.0), (W + 1.2, D + 1.2, 4.0), W9, mt, bevel=0.4)
    B.box((0, 0, 4 + H / 2), (W, D, H), W1, mn)                                       # tin walls
    for sx in (-1, 1):
        for k in range(5): B.box((sx * (W / 2 + 0.4), -D / 2 + k * D / 4, 4 + H / 2), (0.9, 1.6, H), IRON_DK, mi)   # posts
    # barrel-vault roof (along Y)
    seg = 8; R = W / 2 + 1.5; zc = 4 + H - 3.0
    for k in range(seg):
        a0 = math.pi * k / seg; a1 = math.pi * (k + 1) / seg
        x0, z0 = math.cos(a0) * R, zc + math.sin(a0) * R * 0.55; x1, z1 = math.cos(a1) * R, zc + math.sin(a1) * R * 0.55
        slab(B, [(x1, -D / 2 - 2, z1), (x0, -D / 2 - 2, z0), (x0, D / 2 + 2, z0), (x1, D / 2 + 2, z1)], 0.8, W1, mn)
    for y in (-D / 2, D / 2):                                                         # the vault's end walls
        pts = [(math.cos(math.pi * k / seg) * (W / 2), y, zc + math.sin(math.pi * k / seg) * (W / 2) * 0.55) for k in range(seg + 1)]
        pts = [(W / 2, y, 4 + H)] + pts[1:-1] + [(-W / 2, y, 4 + H)]
        B.quad(pts if y > 0 else list(reversed(pts)), W1, mn)
        for k in range(seg + 1):
            a = math.pi * k / seg
            if 0 < k < seg: pass
        B.box((0, y + (1 if y > 0 else -1) * 0.5, 4 + H + 0.2), (W + 1.4, 1.0, 1.2), IRON_DK, mi)
    # the roller door: a frame, the rolled drum, the curtain half down, the dark bay under it
    yf = -D / 2
    B.box((0, yf - 0.3, 4 + 7), (22, 0.4, 14), hx("#1A1A1E"), mi)                     # the dark bay
    for sx in (-1, 1): B.box((sx * 11.8, yf - 1.0, 4 + 8.5), (1.8, 1.8, 17), IRON_DK, mi)
    B.cyl((-11, yf - 2.0, 4 + 17.2), 1.6, 1.6, 22, 10, IRON, mm, rot=(0, math.pi / 2))
    B.box((0, yf - 1.2, 4 + 13.0), (21.6, 0.6, 8.0), W1, mn)                           # the curtain, half up
    B.box((0, yf - 1.6, 4 + 9.0), (21.6, 0.8, 0.8), IRON_DK, mi)
    B.box((0, yf - 2.5, 4 + 20.6), (16, 1.0, 3.4), W1, mc)                            # a painted sign board
    # drums, a tyre stack, a tool rack by the door
    for k, (x, y) in enumerate(((-W / 2 - 4, -12), (-W / 2 - 4, -6.5), (-W / 2 - 8.5, -9))):
        B.cyl((x, y, 0), 2.4, 2.4, 7.0, 8, (hx("#4E7A4A") if k != 1 else hx("#A04A30")), mm)
        for zz in (1.5, 5.5): B.cyl((x, y, zz), 2.55, 2.55, 0.4, 8, IRON_DK, mi, cap=False)
    for k in range(3):
        B.cyl((W / 2 + 4.5, -14, k * 2.2), 3.4, 3.4, 2.0, 8, hx("#26262A"), mi)
        B.cyl((W / 2 + 4.5, -14, k * 2.2 + 2.0), 1.8, 1.8, 0.1, 10, hx("#141416"), mi)
    B.finish("lib_bike_garage_b13", ao=0.4, reach=8.0, rays=0.5)

# ---- YARD / TOWN PIECES --------------------------------------------------------------------------------------------------
@model
def lib_ranch_gate_b13():
    """ranch gate 32 x 4: two stout posts with caps, a braced plank gate (passable), iron hinges, a sign plank"""
    B = Builder(); mw, mk, mm = (B.mat(mat13(k)) for k in ("wood", "wood_dark", "plain"))
    for sx in (-1, 1):
        B.box((sx * 15, 0, 8), (2.8, 2.8, 16), WOOD_DK, mk, bevel=0.4)
        B.cyl((sx * 15, 0, 16), 2.0, 0.4, 1.6, 4, WOOD_DK, mk)
    for zz in (3.0, 7.0, 11.0):
        B.box((0, 0, zz), (27.4, 1.0, 2.2), W1, mw)
    for s in (-1, 1): B.box((s * 13.2, 0, 7), (1.6, 1.2, 11.6), W1, mw)
    bar(B, (-12.4, -0.2, 2.6), (12.4, -0.2, 11.4), 1.4, WOOD_LT, mw)                  # the brace
    for zz in (3.0, 11.0): B.box((-12.6, -0.7, zz), (3.4, 0.4, 1.0), IRON_DK, mm)
    B.box((0, -0.9, 14.6), (12, 0.6, 3.0), WOOD_LT, mw)                               # a name plank over the gate
    for sx in (-5, 5): bar(B, (sx, -0.9, 16.1), (sx, -0.9, 17.5), 0.3, IRON_DK, mm)
    B.box((0, -0.9, 17.6), (28, 0.8, 0.8), WOOD_DK, mk)
    B.finish("lib_ranch_gate_b13", ao=0.3, reach=5.0)

@model
def lib_garden_wall_b13():
    """adobe garden wall 32 x 6, 14 tall: a stone foot, rendered adobe with a terracotta tile cap and a pierced vent"""
    B = Builder(); ma, mt, ml, mr = (B.mat(mat13(k)) for k in ("adobe", "stone", "tile", "rock"))
    B.box((0, 0, 1.2), (32, 6, 2.4), W9, mt, bevel=0.4)
    B.box((0, 0, 2.4 + 5.2), (31.4, 4.6, 10.4), W1, ma, bevel=0.5)
    slab(B, [(-16.4, -3.4, 13.4), (16.4, -3.4, 13.4), (16.4, 0, 14.8), (-16.4, 0, 14.8)], 1.0, W1, ml)
    slab(B, [(-16.4, 0, 14.8), (16.4, 0, 14.8), (16.4, 3.4, 13.4), (-16.4, 3.4, 13.4)], 1.0, W1, ml)
    for k in range(3):                                                                # a row of tile vents
        x = -4 + k * 4
        for s in (-1, 1): B.box((x, s * 2.35, 9.0), (2.6, 0.3, 2.6), hx("#5A3A2A"), ml)
    for sx in (-1, 1): B.box((sx * 15.2, 0, 7.4), (2.6, 5.4, 12.6), ADOBE_DK, ma, bevel=0.4)
    B.finish("lib_garden_wall_b13", ao=0.35, reach=5.0)

@model
def lib_street_lamp_b13():
    """twin iron street lamp (Pyrite style): stone base, fluted post, a scrolled cross-arm, two glass lanterns"""
    B = Builder(); mi, mt, mg = (B.mat(mat13(k)) for k in ("iron", "stone", "plain"))
    B.box((0, 0, 1.4), (6.4, 6.4, 2.8), W9, mt, bevel=0.5)
    B.cyl((0, 0, 2.8), 2.2, 1.6, 3.0, 8, IRON_DK, mi)
    B.cyl((0, 0, 5.8), 1.0, 0.8, 26, 8, W1, mi)
    for zz in (10, 22): B.cyl((0, 0, zz), 1.3, 1.3, 0.8, 8, IRON_DK, mi)
    B.box((0, 0, 32.4), (16, 1.0, 1.0), W1, mi)
    for s in (-1, 1):
        bar(B, (0, 0, 28), (s * 5.0, 0, 32.2), 0.6, W1, mi)                           # the scrolls
        x = s * 7.4
        B.cyl((x, 0, 29.0), 0.5, 0.5, 3.2, 6, W1, mi)
        B.cyl((x, 0, 25.0), 1.0, 1.9, 1.0, 6, IRON_DK, mi)
        B.cyl((x, 0, 26.0), 1.9, 2.3, 4.2, 6, hx("#FFE8A0"), mg)                     # the lit glass
        B.cyl((x, 0, 30.2), 2.6, 0.5, 1.8, 6, IRON_DK, mi)
    B.cyl((0, 0, 32.9), 0.9, 0.2, 2.6, 8, IRON_DK, mi)
    B.finish("lib_street_lamp_b13", ao=0.3, reach=5.0)

@model
def lib_signpost_b13():
    """direction signpost: a stone-footed post with three painted arrow boards and a little cap roof"""
    B = Builder(); mw, mk, mt, mm = (B.mat(mat13(k)) for k in ("wood", "wood_dark", "rock", "plain"))
    rnd = random.Random(SEED13 + 41)
    for k in range(5):
        a = k / 5 * math.tau
        rock_mass(B, (math.cos(a) * 2.6, math.sin(a) * 2.6, 0), (1.7, 1.5), 1.4, mt, ROCK if k % 2 else ROCK_DK, rnd, sub=1, amp=0.2)
    B.box((0, 0, 13), (2.0, 2.0, 26), W1, mk, bevel=0.4)
    slab(B, [(-2.8, -2.8, 27.0), (2.8, -2.8, 27.0), (0.0, 0.0, 29.2), (0.0, 0.0, 29.2)], 0.4, WOOD_DK, mk)
    cols = (hx("#E8DCC0"), hx("#C8603A"), hx("#5A8AA0"))
    for k, (zz, a) in enumerate(((22.5, 0.2), (18.5, 2.6), (14.5, -0.9))):
        L = 10.0; c, s = math.cos(a), math.sin(a)
        def P(u, v, z): return (c * u - s * v, s * u + c * v, z)
        for v in (-0.45, 0.45):                                                       # the arrow's pointed tip
            tri = [P(L - 2.0, v, zz - 1.9), P(L + 0.4, v, zz), P(L - 2.0, v, zz + 1.9)]
            B.quad(tri if v < 0 else list(reversed(tri)), cols[k], mw)
        for (u0, z0_), (u1, z1_) in (((L - 2.0, zz - 1.9), (L + 0.4, zz)), ((L + 0.4, zz), (L - 2.0, zz + 1.9))):
            B.quad([P(u0, -0.45, z0_), P(u0, 0.45, z0_), P(u1, 0.45, z1_), P(u1, -0.45, z1_)][::-1 if z1_ > z0_ else 1], cols[k], mw)
        B.box(P((L - 2.0) / 2 + 0.6, 0, zz), (L - 3.2, 0.9, 3.8), cols[k], mw, rot=a)
        B.box(P(L * 0.45, -0.7, zz), (L * 0.55, 0.2, 0.5), hx("#3A2A20"), mk, rot=a)   # painted lettering stroke
    B.box((0, -1.1, 9), (0.6, 0.3, 0.6), IRON_DK, mm)
    B.finish("lib_signpost_b13", ao=0.3, reach=5.0)

@model
def lib_stone_planter_b13():
    """sandstone planter 20 x 20: a stepped, carved box of desert plants (agave, barrel cactus, a flowering shrub)"""
    B = Builder(); ms, ml, mr = (B.mat(mat13(k)) for k in ("sandstone", "leaf", "sand"))
    rnd = random.Random(SEED13 + 51)
    B.box((0, 0, 0.9), (20, 20, 1.8), STONE_DK, ms, bevel=0.4)
    B.box((0, 0, 1.8 + 3.4), (18.4, 18.4, 6.8), W1, ms, bevel=0.5)
    B.box((0, 0, 8.9), (19.6, 19.6, 1.2), STONE_LT, ms, bevel=0.4)
    for s in (-1, 1):                                                                 # carved panels
        B.box((0, s * 9.3, 5.2), (12, 0.4, 3.6), STONE_DK, ms); B.box((s * 9.3, 0, 5.2), (0.4, 12, 3.6), STONE_DK, ms)
    B.box((0, 0, 9.2), (16.6, 16.6, 0.6), hx("#8A6A4A"), mr)                          # soil
    plant_agave(B, (-3.5, -2.5, 9.4), 7.0, ml, rnd)
    cactus(B, (4.0, 3.0, 9.4), 8.5, ml)
    B.blob((4.5, -4.5, 9.4), (2.6, 2.4, 2.4), 1, 1.0, LEAF_LT, ml, rnd=rnd, amp=0.3)
    for k in range(4): B.box((4.5 + rnd.uniform(-2, 2), -4.5 + rnd.uniform(-2, 2), 12.0 + rnd.uniform(0, 1)), (0.9, 0.9, 0.9), hx("#E87A9A"), ml)
    B.box((-4.0, 4.5, 9.6), (2.2, 1.8, 0.8), STONE, ms)
    B.finish("lib_stone_planter_b13", ao=0.35, reach=5.0)

@model
def lib_water_tank_b13():
    """stave water tank on timber stilts 28 x 28: braced legs, iron hoops, a conical lid, a ladder, a spout and pipe"""
    B = Builder(); mw, mk, mm, mi, mt = (B.mat(mat13(k)) for k in ("wood", "wood_dark", "plain", "iron", "stone"))
    Z = 22.0
    for sx in (-1, 1):
        for sy in (-1, 1):
            B.box((sx * 10, sy * 10, 1.0), (4, 4, 2), STONE, mt, bevel=0.3)
            B.box((sx * 10, sy * 10, Z / 2 + 1), (2.4, 2.4, Z), WOOD_DK, mk)
    for s in (-1, 1):
        bar(B, (-10, s * 10, 3), (10, s * 10, Z - 2), 0.9, WOOD, mw); bar(B, (s * 10, -10, 3), (s * 10, 10, Z - 2), 0.9, WOOD, mw)
    B.box((0, 0, Z + 0.8), (24, 24, 1.6), W1, mw)                                     # the deck
    B.cyl((0, 0, Z + 1.6), 11.0, 11.0, 20.0, 12, W1, mw)                              # the staves
    for k in range(12):
        a = (k + 0.5) / 12 * math.tau
        B.box((math.cos(a) * 11.05, math.sin(a) * 11.05, Z + 11.6), (0.5, 0.5, 20), WOOD_DK, mk, rot=a)
    for zz in (Z + 3.5, Z + 9.5, Z + 15.5, Z + 20.6): B.cyl((0, 0, zz), 11.3, 11.3, 0.8, 12, IRON_DK, mi, cap=False)
    B.cyl((0, 0, Z + 21.6), 12.2, 1.0, 6.0, 12, hx("#7E8684"), mm)                               # the lid
    B.cyl((0, 0, Z + 27.4), 1.2, 0.4, 1.4, 8, IRON_DK, mi)
    for sx in (-2.0, 2.0): bar(B, (sx, -14.0, 0), (sx, -11.4, Z + 20), 0.7, WOOD_DK, mk)   # the ladder
    for k in range(10):
        t = (k + 0.5) / 10
        B.box((0, -14.0 + 2.6 * t, (Z + 20) * t), (4.0, 0.5, 0.5), WOOD, mw)
    B.cyl((8, -8, 0.0), 1.0, 1.0, Z + 2, 8, IRON, mm)                                 # the down pipe and spout
    bar(B, (8, -8, 6), (12, -12, 5), 1.0, IRON, mm)
    B.cyl((12.6, -12.6, 2.0), 2.2, 2.4, 3.0, 10, WOOD, mw)                            # the trough
    B.finish("lib_water_tank_b13", ao=0.35, reach=7.0)

@model
def lib_market_canopy_b13():
    """freestanding market canopy 32 x 24: four turned posts, a hipped striped canvas, scalloped valances, bunting"""
    B = Builder(); mw, mk, mc, mm, mt = (B.mat(mat13(k)) for k in ("wood", "wood_dark", "canvas_b", "plain", "stone"))
    for sx in (-1, 1):
        for sy in (-1, 1):
            B.box((sx * 14.5, sy * 10.5, 1.0), (3.2, 3.2, 2.0), STONE, mt, bevel=0.3)
            B.cyl((sx * 14.5, sy * 10.5, 2.0), 0.9, 0.8, 18.5, 8, WOOD_DK, mk)
    for s in (-1, 1):
        B.box((0, s * 10.5, 20.6), (30, 1.0, 1.2), WOOD_DK, mk); B.box((s * 14.5, 0, 20.6), (1.0, 22, 1.2), WOOD_DK, mk)
    a, b, z0, z1 = 16.5, 12.5, 21.2, 27.0
    e = a - b
    faces = [[(-a, -b, z0), (a, -b, z0), (e, 0, z1), (-e, 0, z1)], [(a, b, z0), (-a, b, z0), (-e, 0, z1), (e, 0, z1)],
             [(a, -b, z0), (a, b, z0), (e, 0, z1)], [(-a, b, z0), (-a, -b, z0), (-e, 0, z1)]]
    for pts in faces:
        B.quad(pts, W1, mc); B.quad(list(reversed(pts)), W9, mc)
    for s in (-1, 1):                                                                 # valances
        for k in range(11):
            x = -15 + k * 3.0
            tri = [(x - 1.5, s * (b + 0.05), z0), (x + 1.5, s * (b + 0.05), z0), (x, s * (b + 0.05), z0 - 2.2)]
            B.quad(tri, W1, mc); B.quad(list(reversed(tri)), W1, mc)
    for k in range(9):                                                                # bunting between the front posts
        x = -12 + k * 3.0; z = 17.0 - 1.4 * math.sin((k + 0.5) / 9 * math.pi)
        tri = [(x - 1.1, -10.6, z), (x + 1.1, -10.6, z), (x, -10.6, z - 2.0)]
        col = (BERRY, hx("#E8D070"), hx("#5A8AA0"))[k % 3]
        B.quad(tri, col, mk); B.quad(list(reversed(tri)), col, mk)
    B.finish("lib_market_canopy_b13", ao=0.3, reach=6.0)

@model
def lib_plank_deck_b13():
    """plank deck 32 x 32 (walkable): boards on joists over stone piers, edge boards, a short post at each corner"""
    B = Builder(); mw, mk, mt = (B.mat(mat13(k)) for k in ("wood", "wood_dark", "stone"))
    rnd = random.Random(SEED13 + 61)
    for sx in (-1, 0, 1):
        for sy in (-1, 1): B.box((sx * 13, sy * 13, -1.0), (3.6, 3.6, 4.0), STONE_DK, mt, bevel=0.3)
    for s in (-1, 1): B.box((0, s * 13, 1.6), (32, 2.0, 2.0), WOOD_DK, mk)
    for k in range(10):
        y = -14.4 + k * 3.2
        B.box((rnd.uniform(-0.4, 0.4), y, 3.3), (32, 3.0, 1.0), (0.9 + rnd.uniform(0, 0.12),) * 3 + (1,), mw)
    for s in (-1, 1): B.box((s * 15.6, 0, 3.4), (1.2, 32, 1.4), WOOD_DK, mk)
    for sx in (-1, 1):
        for sy in (-1, 1):
            B.box((sx * 15.2, sy * 15.2, 5.4), (1.8, 1.8, 4.6), WOOD_DK, mk, bevel=0.3)
            B.cyl((sx * 15.2, sy * 15.2, 7.7), 1.2, 0.4, 0.8, 4, WOOD_DK, mk)
    B.finish("lib_plank_deck_b13", ao=0.3, reach=5.0)

@model
def lib_rail_buffer_b13():
    """rail buffer stop 20 x 12 (rail / industrial): two rail stubs on sleepers, a timber buffer beam on iron struts, a red lamp"""
    B = Builder(); mw, mk, mm, mi, mr = (B.mat(mat13(k)) for k in ("wood", "wood_dark", "plain", "iron", "rock"))
    for k in range(4): B.box((0, -4.5 + k * 3.0, 0.6), (18, 2.2, 1.2), WOOD_DK, mk)    # sleepers
    for sx in (-4.8, 4.8):
        B.box((sx, 0, 1.6), (1.0, 12, 0.8), IRON, mm)                                 # rails
        B.box((sx, 0, 2.2), (0.6, 12, 0.4), hx("#B0B4B8"), mm)
    B.box((0, 4.6, 6.2), (16, 2.4, 3.4), hx("#C83A2A"), mw, bevel=0.3)                 # buffer beam, painted
    for k in range(4): B.box((-6 + k * 4, 3.3, 6.2), (2.0, 0.2, 3.2), hx("#E8E0D0") if k % 2 else hx("#C83A2A"), mw)  # hazard stripes
    for sx in (-4.8, 4.8):
        B.cyl((sx, 3.2, 6.2), 1.1, 1.1, 2.4, 8, IRON_DK, mi, rot=(math.pi / 2, 0))     # buffers
        B.cyl((sx, 2.0, 6.2), 1.6, 1.6, 0.5, 8, IRON, mm, rot=(math.pi / 2, 0))
        bar(B, (sx, 5.6, 6.0), (sx, 8.0, 1.2), 1.0, IRON_DK, mi)                     # struts
    B.box((0, 5.8, 9.6), (0.8, 0.8, 4.0), IRON_DK, mi)
    B.cyl((0, 5.8, 11.6), 1.2, 1.2, 1.8, 8, hx("#E84030"), mm)                         # the lamp
    B.cyl((0, 5.8, 13.4), 1.5, 0.3, 0.8, 8, IRON_DK, mi)
    rnd = random.Random(SEED13 + 71)
    for k in range(4): rock_mass(B, (rnd.uniform(-8, 8), 7.6 + rnd.uniform(-0.6, 0.6), 0), (1.4, 1.0), 0.9, mr, ROCK_DK, rnd, sub=1, amp=0.3)
    B.finish("lib_rail_buffer_b13", ao=0.35, reach=5.0)

@model
def lib_fountain_b13():
    """Phenac-style stone fountain 28 x 28: an octagonal basin with water, a fluted column, a shell bowl spilling water"""
    B = Builder(); ms, mx, mq = (B.mat(mat13(k)) for k in ("sandstone", "water", "stone"))
    B.cyl((0, 0, 0), 14.0, 14.0, 1.4, 8, STONE_DK, mq)                                 # step
    B.cyl((0, 0, 1.4), 12.6, 12.6, 4.4, 8, W1, ms)                                    # basin wall
    B.cyl((0, 0, 5.8), 13.2, 13.2, 0.9, 8, STONE_LT, ms)                              # the lip
    B.cyl((0, 0, 4.6), 11.4, 11.4, 0.3, 16, W1, mx)                                   # the water
    B.cyl((0, 0, 4.0), 2.6, 2.2, 2.0, 8, STONE, ms)
    B.cyl((0, 0, 6.0), 1.8, 1.5, 7.0, 8, W1, ms)                                      # fluted column
    for k in range(8):
        a = k / 8 * math.tau
        B.box((math.cos(a) * 1.7, math.sin(a) * 1.7, 9.5), (0.4, 0.4, 6.6), STONE_DK, ms, rot=a)
    B.cyl((0, 0, 13.0), 1.6, 5.4, 1.8, 12, W1, ms)                                    # the bowl
    B.cyl((0, 0, 14.6), 5.0, 5.0, 0.2, 12, W1, mx)
    B.cyl((0, 0, 14.8), 1.0, 0.5, 2.6, 8, STONE_LT, ms)                               # finial
    for k in range(6):                                                                # water spilling from the bowl
        a = k / 6 * math.tau
        p0 = (math.cos(a) * 5.2, math.sin(a) * 5.2, 14.6); p1 = (math.cos(a) * 6.6, math.sin(a) * 6.6, 5.0)
        bar(B, p0, p1, 0.8, hx("#CFEFF8"), mx, h=0.3)
    for k in range(8):                                                                # basin wall panels
        a = (k + 0.5) / 8 * math.tau
        B.box((math.cos(a) * 12.4, math.sin(a) * 12.4, 3.6), (5.6, 0.4, 2.4), STONE_DK, ms, rot=a + math.pi / 2)
    B.finish("lib_fountain_b13", ao=0.35, reach=6.0)

@model
def lib_stone_bench_b13():
    """Phenac stone bench 20 x 8: a thick seat slab on two scrolled supports, a back rail"""
    B = Builder(); ms, mq = (B.mat(mat13(k)) for k in ("sandstone", "stone"))
    for sx in (-1, 1):
        B.box((sx * 7.0, 0, 2.4), (3.0, 6.6, 4.8), W1, ms, bevel=0.5)
        B.box((sx * 7.0, -3.0, 0.5), (3.6, 1.4, 1.0), STONE_DK, mq)
        B.box((sx * 7.0, 2.6, 7.2), (2.4, 1.6, 6.0), W1, ms, bevel=0.4)
    B.box((0, 0, 5.4), (20, 7.0, 1.6), STONE_LT, ms, bevel=0.5)                       # seat
    B.box((0, 2.9, 9.4), (19, 1.4, 2.6), STONE_LT, ms, bevel=0.5)                     # back rail
    B.box((0, -3.6, 4.4), (14, 0.4, 0.6), STONE_DK, ms)
    B.finish("lib_stone_bench_b13", ao=0.35, reach=4.0)

@model
def lib_clay_pots_b13():
    """a cluster of desert clay pots 16 x 14: a tall amphora, two jars (one tipped), a dish, a woven lid"""
    B = Builder(); mp, mw, ml = (B.mat(mat13(k)) for k in ("pottery", "wood", "leaf"))
    def pot(c, r, h, neck=0.55, tilt=(0, 0)):
        B.cyl(c, r * 0.6, r, h * 0.45, 10, W1, mp, rot=tilt)
        z = c[2] + h * 0.45
        if tilt == (0, 0):
            B.cyl((c[0], c[1], z), r, r * neck, h * 0.45, 10, W1, mp)
            B.cyl((c[0], c[1], z + h * 0.45), r * neck, r * neck * 1.15, h * 0.1, 10, W9, mp)
    pot((-3.5, 1.5, 0), 3.4, 12.0)
    pot((2.5, -1.0, 0), 2.8, 8.0, neck=0.6)
    pot((5.5, 3.5, 0), 2.2, 6.0, neck=0.7)
    B.cyl((-1.0, -4.0, 0), 1.6, 3.0, 1.2, 10, W9, mp)                                 # a dish
    B.cyl((-5.5, -3.8, 1.4), 2.0, 2.4, 4.4, 10, W1, mp, rot=(0, math.pi / 2 - 0.15))  # a tipped jar
    B.cyl((2.5, -1.0, 8.0), 1.9, 0.6, 1.0, 10, hx("#C8A060"), mw)                     # woven lid
    B.blob((5.5, 3.5, 6.0), (1.6, 1.6, 1.4), 1, 1.0, LEAF, ml, rnd=random.Random(5), amp=0.3)
    B.finish("lib_clay_pots_b13", ao=0.35, reach=4.0)

def _pack13(path):
    """COLOR_0 -> u8 normalized, NORMAL -> s8 normalized (stride 4): the phone budget (PlusModelImport reads both)"""
    b = open(path, "rb").read()
    jl = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + jl].decode("utf-8"))
    bo = 20 + jl
    bl = struct.unpack("<I", b[bo:bo + 4])[0]
    binc = b[bo + 8:bo + 8 + bl]
    conv = {}
    for m in j["meshes"]:
        for pr in m["primitives"]:
            for key in ("COLOR_0", "NORMAL"):
                ai = pr["attributes"].get(key)
                if ai is None: continue
                a = j["accessors"][ai]
                if a["componentType"] == 5126 and a.get("byteOffset", 0) == 0: conv[a["bufferView"]] = (ai, key)
    for k, a in enumerate(j["accessors"]):
        if a.get("bufferView") in conv and conv[a["bufferView"]][0] != k: del conv[a["bufferView"]]
    out = bytearray()
    for vi, bv in enumerate(j["bufferViews"]):
        data = binc[bv.get("byteOffset", 0):bv.get("byteOffset", 0) + bv["byteLength"]]
        if vi in conv:
            ai, key = conv[vi]; a = j["accessors"][ai]
            fl = struct.unpack("<%df" % (len(data) // 4), data)
            if key == "COLOR_0":
                q = [max(0, min(255, int(round(x * 255)))) for x in fl]
                if a["type"] == "VEC3":
                    data = b"".join(struct.pack("<4B", q[i], q[i + 1], q[i + 2], 255) for i in range(0, len(q), 3)); bv["byteStride"] = 4
                else:
                    data = struct.pack("<%dB" % len(q), *q); bv.pop("byteStride", None)
                a["componentType"] = 5121; a["normalized"] = True
            else:
                q = [max(-127, min(127, int(round(x * 127)))) for x in fl]
                data = b"".join(struct.pack("<3bx", q[i], q[i + 1], q[i + 2]) for i in range(0, len(q), 3))
                a["componentType"] = 5120; a["normalized"] = True; bv["byteStride"] = 4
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

def export13(name):
    path = os.path.join(OUT, name + ".glb")
    textured = len(bpy.data.images) > 0
    kw = dict(filepath=path, export_format="GLB", export_yup=True, export_apply=True, export_animations=False,
              export_skins=False, export_extras=False, export_cameras=False, export_lights=False, export_materials="EXPORT",
              export_texcoords=textured, export_image_format="JPEG", export_vertex_color="ACTIVE")
    try:
        bpy.ops.export_scene.gltf(export_image_quality=78, **kw)
    except TypeError:
        bpy.ops.export_scene.gltf(**kw)
    _pack13(path)
    tris = sum(len(p.vertices) - 2 for o in bpy.context.scene.objects if o.type == "MESH" for p in o.data.polygons)
    print("EXPORTED", name, os.path.getsize(path), "bytes", tris, "tris")
    return path, tris

manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_b13.py", "seed": SEED13,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    TEX.clear()
    fn()
    p, tris = export13(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_b13_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
