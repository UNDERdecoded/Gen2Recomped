# COLOSSEUM+ asset library (BUILD round 14, 2026-12-23, tag "-- build14"): DOORS AND INTERIORS for ORRE OUTPOSTS (user: "make
# some doors warp doors and others not warp doors"; "doors that open to indoor warps"). Original, built headless from code:
#   * the WARP DOOR's frame (an arched sandstone surround with a lantern and a house plaque round round 4's plank-door opening,
#     so round 4's hinged leaf swings in it);
#   * the INTERIOR ROOMS behind the house kits' doors (BUILD-13's cottage / workshop / greenhouse / bike garage) and behind a
#     free-standing WARP DOOR (a plain room): per room a FLOOR (with its fixed furnishings) and three WALL models - the back
#     wall, a side wall (used left and right) and the front wall with the way out (a closed inner door) - so the field can
#     lower the walls between the camera and Wes (the game's own cut-wall rule for interiors);
#   * the VOID: an inward-facing black box drawn round the room while Wes is inside (the game's interiors float in black).
# Same look as rounds 9 / 13 (exec'd for their helpers): painted 128 px tileable JPEG maps, box-mapped UVs, ray-traced AO in
# COLOR_0. No disc data, no reference image; seeded. Run:
#   blender.exe -b --factory-startup --python make_library_models_b14.py -- <outdir> [name,name,...]
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y (the game's +Z).
#   floor: origin = the room's middle at the floor; walls: origin = the wall's middle at its bottom, the wall along X, its INNER
#   face toward the game's +Z (Blender -Y). The ROOMS table below is mirrored by outpost/OutpostData14.lua (sizes, doorways,
#   the furnishings' collision boxes) - keep them in step.
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_S13 = open(os.path.join(_here, "make_library_models_b13.py"), encoding="utf-8").read()
exec(_S13[:_S13.rindex("\nmanifest = {")])        # rounds 9 / 13: helpers, maps, look, export13 (their models dropped below)
MODELS.clear()
SEED14 = 1414
for _n, _h in (("ADOBE", "#C99A6E"), ("ADOBE_DK", "#9E7250"), ("ADOBE_LT", "#DDB68A"), ("BARK", "#6A5038"), ("SOOT", "#2A2422"),
               ("FIRE", "#F08A30"), ("FIRE_HOT", "#FFD070"), ("FIBRE", "#C2AC72"), ("FIBRE_DK", "#9A8656"), ("SAND", "#D9B98A"),
               ("LEAF", "#6E8A44"), ("LEAF_DK", "#4E6632"), ("LEAF_LT", "#94A85A"), ("BERRY", "#B03A4A"), ("STONE", "#9A8B78"),
               ("STONE_DK", "#6E6252"), ("STONE_LT", "#B8A994"), ("IRON", "#5A5E62"), ("IRON_DK", "#3A3C40"), ("WOOD", "#8A6A4C"),
               ("WOOD_DK", "#5A4230"), ("WOOD_LT", "#B08A62")):
    if _n not in globals(): globals()[_n] = hx(_h)                            # (round 1's palette, where rounds 9 / 13 lack it)

def tex_boards14(name, seed, base=(0.56, 0.40, 0.27)):
    """floor boards: rows along U, staggered butt joints, nail dots, worn middle"""
    n = TEXN; rows = 8; h = n // rows
    rgb = np.zeros((n, n, 3)); g = fbm(n, seed, 4, 4); grain = fbm(n, seed + 1, 3, 3, (1, 0.08))
    rnd = random.Random(seed)
    for r in range(rows):
        t = rnd.uniform(0.84, 1.1); cut = rnd.randint(0, n - 1)
        for y in range(r * h, r * h + h):
            fy = (y - r * h) / h
            for x in range(n):
                k = t * (0.82 + 0.22 * g[y, x] + 0.18 * (grain[y, x] - 0.5))
                if fy < 0.07 or abs(x - cut) < 1: k *= 0.55
                rgb[y, x] = (base[0] * k, base[1] * k, base[2] * k)
        for xx in ((cut + 3) % n, (cut - 4) % n):
            for yy in (r * h + 2, r * h + h - 3): rgb[yy, xx] *= 0.5
    wear = np.clip(1 - np.abs(np.arange(n)[None, :] / n - 0.5) * 2.2, 0, 1) * 0.10
    return _img(name, rgb * (1 + wear[:, :, None]))

def tex_concrete14(name, seed):
    n = TEXN
    m = fbm(n, seed, 3, 5); f = fbm(n, seed + 3, 20, 2)
    k = 0.78 + 0.16 * m + 0.08 * (f - 0.5)
    rgb = _col((0.70, 0.68, 0.64)) * k[:, :, None]
    v = np.arange(n)
    rgb[:, (v % (n // 2)) == 0] *= 0.7                                          # the slab joints
    rgb[(v % (n // 2)) == 0, :] *= 0.7
    oil = np.clip((fbm(n, seed + 7, 2, 3) - 0.62) * 3, 0, 1)                    # an old oil stain
    return _img(name, rgb * (1 - 0.35 * oil[:, :, None]))

def tex_rug14(name, seed, a=(0.62, 0.20, 0.16), b=(0.90, 0.78, 0.52), c=(0.18, 0.30, 0.42)):
    """a woven Orre rug: border bands, a stepped diamond, fringe-ready edges"""
    n = TEXN
    u = np.abs(np.arange(n)[None, :] / n - 0.5) * 2; v = np.abs(np.arange(n)[:, None] / n - 0.5) * 2
    e = np.maximum(u, v)
    dia = (np.floor((u + v) * 6) % 2)
    rgb = np.where((e > 0.86)[:, :, None], _col(c), np.where((e > 0.74)[:, :, None], _col(b), np.where((dia > 0)[:, :, None], _col(a), _col(b) * 0.92)))
    weave = 0.9 + 0.1 * ((np.arange(n)[:, None] + np.arange(n)[None, :]) % 2)
    return _img(name, rgb * (weave * (0.9 + 0.12 * fbm(n, seed, 4, 3)))[:, :, None])

def tex_quilt14(name, seed):
    n = TEXN; q = n // 4
    rgb = np.zeros((n, n, 3)); rnd = random.Random(seed)
    pal = [(0.70, 0.30, 0.24), (0.88, 0.80, 0.60), (0.32, 0.48, 0.56), (0.80, 0.58, 0.30)]
    for i in range(4):
        for j in range(4):
            col = pal[rnd.randrange(4)]
            rgb[j * q:(j + 1) * q, i * q:(i + 1) * q] = col
    v = np.arange(n)
    rgb[(v % q) < 2, :] *= 0.6; rgb[:, (v % q) < 2] *= 0.6                    # the stitched seams
    return _img(name, rgb * (0.85 + 0.2 * fbm(n, seed + 1, 4, 3))[:, :, None])

SMALL13.update({"rug", "rug_b", "quilt", "soil"})
_mat13_0 = _mat13
def _mat14(kind):
    mk = {
        "boards": lambda: tex_boards14("b14_wood_boards", SEED14 + 1),
        "boards_dk": lambda: tex_boards14("b14_wood_boardsdk", SEED14 + 2, base=(0.40, 0.29, 0.20)),
        "concrete": lambda: tex_concrete14("b14_stone_concrete", SEED14 + 3),
        "rug": lambda: tex_rug14("b14_wood_rug", SEED14 + 4),
        "rug_b": lambda: tex_rug14("b14_wood_rugb", SEED14 + 5, a=(0.24, 0.40, 0.30), b=(0.86, 0.80, 0.62), c=(0.50, 0.24, 0.16)),
        "quilt": lambda: tex_quilt14("b14_wood_quilt", SEED14 + 6),
        "soil": lambda: tex_rock9("b14_stone_soil", SEED14 + 7, base=(0.34, 0.25, 0.18), strata=0.02),
    }.get(kind)
    if not mk: return _mat13_0(kind)
    m = material("b14_mat_" + kind, mk())
    TEX[kind] = m
    return m
_mat13 = _mat14

# ---- the rooms (mirrored by OutpostData14.ROOMS) ----------------------------------------------------------------------------
# W x D floor, H wall height, door = the way out in the front wall (x along the front, w, h), wall / floor / trim maps
ROOMS = {
    "cottage":    dict(W=52, D=46, H=30, door=(0, 10, 19), wall="plaster", floor="tile", trim="wood", base=ADOBE_DK),
    "workshop":   dict(W=62, D=44, H=30, door=(-13, 12, 20), wall="wood", floor="boards_dk", trim="wood_dark", base=WOOD_DK),
    "greenhouse": dict(W=42, D=24, H=30, door=(0, 9, 18), wall="glass", floor="stone", trim="iron", base=STONE_DK),
    "garage":     dict(W=54, D=40, H=28, door=(0, 20, 16), wall="tin", floor="concrete", trim="iron", base=IRON_DK),
    "room":       dict(W=64, D=48, H=30, door=(0, 12, 20), wall="plaster", floor="boards", trim="wood", base=WOOD_DK),
}
T = 2.0   # wall thickness

def gz(z): return -z   # the game's local z -> Blender y

def wall_body(B, L, H, R, mw, mt, holes=()):
    """a wall along X (-L/2..L/2), T thick, inner face at -Y: split round door holes (x, w, h); baseboard, dado rail, crown"""
    xs = [-L / 2]
    for (hx0, hw, hh) in holes: xs += [hx0 - hw / 2, hx0 + hw / 2]
    xs.append(L / 2)
    for i in range(0, len(xs), 2):
        a, b = xs[i], xs[i + 1]
        if b - a > 0.05: B.box(((a + b) / 2, 0, H / 2), (b - a, T, H), W1, mw)
    for (hx0, hw, hh) in holes:                                                 # the lintel over each hole
        B.box((hx0, 0, hh + (H - hh) / 2), (hw, T, H - hh), W1, mw)
    trim = R["trim"]; tc = WOOD_DK if trim != "iron" else IRON_DK
    for (z, hz, dy) in ((1.2, 2.4, 0.5), (11.0, 1.0, 0.35), (H - 1.0, 2.0, 0.6)):  # baseboard, dado rail, crown moulding
        segs = [(xs[i], xs[i + 1]) for i in range(0, len(xs), 2)]
        for (a, b) in segs:
            if b - a > 0.05: B.box(((a + b) / 2, -T / 2 - dy / 2, z), (b - a, dy, hz), tc, mt)

def window_in(B, x, z, w, h, mw, mg, R):
    """an inside window on the -Y face: deep reveal, glazing with a bright sky pane, a sill with a pot"""
    y = -T / 2
    B.box((x, y - 0.4, z), (w + 2.4, 0.8, h + 2.4), WOOD_DK, mw)
    B.box((x, y - 0.1, z), (w, 0.3, h), hx("#BFDDE6"), mg)
    B.box((x, y - 0.7, z), (0.6, 0.4, h), WOOD_DK, mw)
    B.box((x, y - 0.7, z), (w, 0.4, 0.6), WOOD_DK, mw)
    B.box((x, y - 1.4, z - h / 2 - 0.9), (w + 3.0, 2.6, 0.8), WOOD_LT, mw)

def sconce(B, x, z, mm):
    y = -T / 2
    B.box((x, y - 0.4, z), (1.6, 0.8, 2.4), IRON_DK, mm)
    bar(B, (x, y - 0.6, z), (x, y - 2.6, z + 1.0), 0.4, IRON_DK, mm)
    B.cyl((x, y - 2.8, z + 0.6), 1.0, 0.8, 2.0, 6, hx("#FFE6A0"), mm)
    B.cyl((x, y - 2.8, z + 2.6), 1.2, 0.3, 0.8, 6, IRON_DK, mm)

def glass_wall(B, L, H, mg, mm, holes=()):
    """the greenhouse's glazing: iron mullions / transoms round glass panes, a low brick plinth"""
    xs = [-L / 2]
    for (hx0, hw, hh) in holes: xs += [hx0 - hw / 2, hx0 + hw / 2]
    xs.append(L / 2)
    mb = B.mat(mat13("stone"))
    for i in range(0, len(xs), 2):
        a, b = xs[i], xs[i + 1]
        if b - a < 0.05: continue
        B.box(((a + b) / 2, 0, 3.0), (b - a, T + 0.6, 6.0), STONE, mb)          # plinth
        B.box(((a + b) / 2, 0, 6 + (H - 6) / 2), (b - a, 0.4, H - 6), W1, mg)   # glass
        n = max(1, int(round((b - a) / 7)))
        for k in range(n + 1):
            x = a + (b - a) * k / n
            B.box((x, 0, 6 + (H - 6) / 2), (0.7, T * 0.6, H - 6), IRON_DK, mm)
        for z in (6.3, 17, H - 0.6): B.box(((a + b) / 2, 0, z), (b - a, T * 0.6, 0.7), IRON_DK, mm)
    for (hx0, hw, hh) in holes:
        B.box((hx0, 0, hh + (H - hh) / 2), (hw, 0.4, H - hh), W1, mg)
        B.box((hx0, 0, hh), (hw, T * 0.6, 0.8), IRON_DK, mm)

def wall_model(kind, side):
    R = ROOMS[kind]; W, D, H = R["W"], R["D"], R["H"]
    L = W if side in ("back", "front") else D
    B = Builder()
    mw = B.mat(mat13(R["wall"])); mt = B.mat(mat13(R["trim"] if R["trim"] != "iron" else "iron")); mm = B.mat(mat13("iron"))
    mg = B.mat(mat13("glass")); mwood = B.mat(mat13("wood"))
    holes = ()
    if side == "front":
        dx, dw, dh = R["door"]
        holes = ((-dx, dw, dh),)                                              # (the front wall stands turned 180: its x flips)
    if R["wall"] == "glass": glass_wall(B, L, H, mg, mm, holes)
    else: wall_body(B, L, H, R, mw, mt, holes)
    rnd = random.Random(SEED14 + len(kind) * 7 + len(side))
    if side == "front":
        dx, dw, dh = R["door"]; x = -dx
        # the way out: a framed CLOSED inner door (walking into it takes Wes back outside) + a lit EXIT lamp over it
        B.box((x, -T / 2 - 0.5, dh / 2 + 0.6), (dw + 2.6, 1.0, dh + 1.2), WOOD_DK, mwood)
        if kind == "garage":
            for k in range(int(dh // 1.6)):                                   # the roller door's slats, seen from inside
                B.box((x, -0.2, 0.8 + k * 1.6), (dw, 0.5, 1.4), hx("#8E928E") if k % 2 else hx("#7A7E7A"), mm)
        else:
            B.box((x, -0.3, dh / 2), (dw, 0.8, dh), WOOD, mwood)
            for k in range(3): B.box((x - dw / 2 + dw / 3 * (k + 0.5), -0.9, dh / 2), (0.4, 0.3, dh - 1.2), WOOD_DK, mwood)
            for zz in (3.0, dh - 3.0): B.box((x, -1.0, zz), (dw - 0.8, 0.3, 1.0), IRON_DK, mm)
            B.box((x + dw / 2 - 1.6, -1.2, dh * 0.5), (0.9, 0.9, 0.9), hx("#C8A050"), mm)
        sconce(B, x + dw / 2 + 3.5, dh - 2, mm)
        sconce(B, x - dw / 2 - 3.5, dh - 2, mm)
        if R["wall"] != "glass":
            for s in (-1, 1):
                wx = x + s * (dw / 2 + (L / 2 - abs(x) - dw / 2) / 2)
                if abs(wx) < L / 2 - 8: window_in(B, wx, 16, 8, 8, mwood, mg, R)
    elif side == "back":
        if R["wall"] != "glass":
            for wx in (-L / 4, L / 4): window_in(B, wx, 17, 9, 9, mwood, mg, R)
            sconce(B, 0, 20, mm)
        if kind == "cottage":                                                 # an adobe fireplace with a hood and a fire
            ma = B.mat(mat13("adobe"))
            B.box((0, -T / 2 - 3, 6), (14, 6, 12), ADOBE, ma, bevel=0.5)
            B.box((0, -T / 2 - 3.4, 4.5), (8, 5, 7), SOOT, mm)
            B.box((0, -T / 2 - 2.5, 12 + 6), (10, 5, 12), ADOBE_LT, ma)
            B.box((0, -T / 2 - 6.1, 12.4), (16, 1.4, 1.2), WOOD_DK, mwood)    # the mantel
            for k in range(3): B.box((-3 + k * 3, -T / 2 - 4.5, 2.2), (2.4, 3.2, 1.2), BARK, mwood, rot=0.3 * k)
            B.blob((0, -T / 2 - 4.6, 2.6), (2.6, 1.6, 2.0), 1, 1.3, FIRE, mm, rnd=rnd, amp=0.3)
            B.blob((0, -T / 2 - 4.6, 3.0), (1.4, 1.0, 1.6), 1, 1.3, FIRE_HOT, mm, rnd=rnd, amp=0.3)
            for k in range(3): B.cyl((-4 + k * 4, -T / 2 - 6.4, 13.6), 0.9, 0.8, 2.0, 8, hx("#A0583A"), mm)  # pots on the mantel
        elif kind == "workshop":                                              # a tool board: saws, hammers, coils of rope
            B.box((0, -T / 2 - 0.3, 17), (26, 0.6, 12), WOOD_LT, mwood)
            for k in range(6):
                x = -11 + k * 4.4
                bar(B, (x, -T / 2 - 0.9, 21), (x, -T / 2 - 0.9, 13 + (k % 2) * 2), 0.5, WOOD_DK, mwood)
                B.box((x, -T / 2 - 1.0, 21.2), (2.4, 0.8, 1.0), IRON, mm)
            B.cyl((10, -T / 2 - 1.2, 15), 2.2, 2.2, 1.0, 10, FIBRE, mwood, rot=(math.pi / 2, 0))
        elif kind == "garage":                                                # a pegboard with spanners, a tyre on a hook
            B.box((-8, -T / 2 - 0.3, 15), (20, 0.6, 10), hx("#B89A70"), mwood)
            for k in range(7): bar(B, (-16 + k * 2.6, -T / 2 - 0.8, 18), (-16 + k * 2.6, -T / 2 - 0.8, 13), 0.5, IRON, mm)
            B.cyl((14, -T / 2 - 1.8, 15), 4.2, 4.2, 2.4, 14, hx("#2A2828"), mm, rot=(math.pi / 2, 0))
            B.cyl((14, -T / 2 - 1.8, 15), 2.0, 2.0, 2.6, 10, IRON, mm, rot=(math.pi / 2, 0))
        elif kind == "room":
            B.box((0, -T / 2 - 0.4, 17), (14, 0.8, 9), WOOD_DK, mwood)            # a framed map of Orre
            B.box((0, -T / 2 - 0.7, 17), (12, 0.4, 7), SAND, mwood)
            for k in range(5): B.box((-4 + k * 2, -T / 2 - 0.95, 16 + (k % 2)), (1.0, 0.2, 0.6), hx("#B03A4A"), mm)
    else:   # side
        if R["wall"] != "glass":
            window_in(B, 0, 17, 8, 8, mwood, mg, R)
            for sx in (-L / 3, L / 3): sconce(B, sx, 20, mm)
    B.finish("lib_i14_%s_%s" % (kind, side), ao=0.35, reach=6.0, rays=0.5, ground=False)

# furnishings: (x, z (game local), w, d, h, kind); collision = the same box (OutpostData14 mirrors it)
FURN = {
    "cottage": [(-17, -14, 14, 22, 8, "bed"), (12, -2, 14, 10, 9, "table"), (20, 12, 8, 14, 22, "dresser"), (-19, 12, 8, 8, 6, "chest")],
    "workshop": [(6, -15, 30, 10, 10, "bench"), (-22, -12, 10, 14, 12, "lumber"), (22, 10, 8, 8, 10, "barrel"), (-4, 4, 6, 6, 8, "anvil")],
    "greenhouse": [(-13, -2, 12, 14, 6, "bed_plants"), (13, -2, 12, 14, 6, "bed_plants"), (0, -8, 12, 6, 9, "potting")],
    "garage": [(-19, -12, 12, 10, 18, "cabinet"), (14, -14, 22, 8, 9, "bench"), (21, 8, 8, 8, 10, "tyres")],
    "room": [(-20, -14, 14, 10, 9, "table"), (22, -16, 12, 8, 7, "chest"), (22, 10, 8, 12, 20, "dresser")],
}

def furnish(B, kind, f, m):
    x, z, w, d, h, k = f; y = gz(z)
    rnd = random.Random(int(x * 31 + z * 17 + SEED14))
    if k == "bed":
        for sx in (-1, 1):
            for sy in (-1, 1): B.box((x + sx * (w / 2 - 0.8), y + sy * (d / 2 - 0.8), 4), (1.6, 1.6, 8), WOOD_DK, m["wood"])
        B.box((x, y + d / 2 - 0.8, 7), (w, 1.4, 6), WOOD_DK, m["wood"])                  # the headboard (toward the back wall)
        B.box((x, y, 3.6), (w - 0.6, d - 0.6, 1.6), WOOD, m["wood"])
        B.box((x, y - 1.5, 5.4), (w - 1.0, d - 4.0, 2.4), W1, m["quilt"], bevel=0.6)     # the quilt
        B.box((x, y + d / 2 - 3.2, 5.6), (w - 4, 3.2, 2.0), hx("#EFE6D6"), m["plain"], bevel=0.6)   # the pillow
    elif k == "table":
        B.box((x, y, h - 0.6), (w, d, 1.2), WOOD, m["wood"], bevel=0.3)
        for sx in (-1, 1):
            for sy in (-1, 1): B.box((x + sx * (w / 2 - 1.2), y + sy * (d / 2 - 1.2), (h - 1.2) / 2), (1.2, 1.2, h - 1.2), WOOD_DK, m["wood"])
        for sx in (-1, 1): B.cyl((x + sx * (w / 2 + 3), y, 0), 1.8, 1.6, 5.4, 8, WOOD_DK, m["wood"])   # two stools
        B.cyl((x - 2, y + 1, h), 1.6, 1.3, 2.4, 8, hx("#C46A42"), m["pot"])                           # a jug, a bowl of berries
        B.cyl((x + 3, y - 1, h), 2.0, 1.2, 1.0, 10, hx("#D8C8A0"), m["pot"])
        for j in range(4): B.blob((x + 2.4 + (j % 2), y - 1.4 + j * 0.3, h + 0.8), (0.6, 0.6, 0.6), 1, 1.0, BERRY, m["leaf"], rnd=rnd)
    elif k == "dresser":
        B.box((x, y, h / 2), (w, d, h), WOOD, m["wood"], bevel=0.3)
        for j in range(3):
            B.box((x - w / 2 - 0.2, y, 3 + j * 6), (0.4, d - 1.6, 5), WOOD_DK, m["wood"])
            B.box((x - w / 2 - 0.6, y, 3 + j * 6), (0.6, 1.6, 0.8), hx("#C8A050"), m["iron"])
        B.cyl((x, y + 2, h), 1.4, 1.0, 3.0, 8, hx("#4E7A8A"), m["pot"])
        B.blob((x, y + 2, h + 3), (2.0, 2.0, 2.0), 1, 1.0, LEAF, m["leaf"], rnd=rnd)
    elif k == "chest":
        B.box((x, y, h / 2 - 0.5), (w, d, h - 1), WOOD, m["wood"], bevel=0.3)
        B.box((x, y, h - 0.6), (w + 0.4, d + 0.4, 1.4), WOOD_DK, m["wood"], bevel=0.4)
        for sx in (-1, 1): B.box((x + sx * (w / 2 - 1.5), y, h / 2), (0.8, d + 0.3, h + 0.2), IRON_DK, m["iron"])
        B.box((x, y - d / 2 - 0.3, h - 2), (1.2, 0.5, 1.6), hx("#C8A050"), m["iron"])
    elif k == "bench":
        B.box((x, y, h - 0.8), (w, d, 1.6), WOOD_LT, m["wood"], bevel=0.3)
        for sx in (-1, 1):
            B.box((x + sx * (w / 2 - 1.5), y, (h - 1.6) / 2), (1.6, d - 1.0, h - 1.6), WOOD_DK, m["wood"])
        B.box((x, y, 2.5), (w - 3, d - 1.5, 0.8), WOOD_DK, m["wood"])                    # the low shelf
        for j in range(4): B.box((x - w / 2 + 4 + j * 2.6, y, 3.4), (2.0, 2.0, 1.6), STONE if j % 2 else hx("#9A7650"), m["wood"])
        B.box((x - 6, y - 1, h + 0.6), (6, 1.0, 1.0), IRON, m["iron"])                   # a vice, a plane, a hammer
        B.box((x - 6, y - 1, h + 1.4), (2.0, 2.0, 1.6), IRON_DK, m["iron"])
        B.box((x + 2, y + 1, h + 0.5), (4, 1.6, 1.0), WOOD_DK, m["wood"])
        bar(B, (x + 7, y - 2, h + 0.4), (x + 11, y - 1, h + 0.4), 0.5, WOOD_DK, m["wood"])
        B.box((x + 11, y - 1, h + 0.6), (1.0, 2.2, 1.0), IRON_DK, m["iron"])
    elif k == "lumber":
        for j in range(5):
            for i in range(2): B.box((x - 2.5 + i * 5, y, 1 + j * 2.2), (4.4, d, 2.0), WOOD if (i + j) % 2 else WOOD_LT, m["wood"])
        B.box((x, y - d / 2 + 1, 6), (w + 0.4, 0.8, 0.8), IRON_DK, m["iron"])
    elif k == "barrel":
        B.cyl((x, y, 0), w / 2 - 0.4, w / 2 - 0.4, h, 12, hx("#9A7650"), m["wood"])
        for zz in (1.5, h - 1.5): B.cyl((x, y, zz - 0.4), w / 2 - 0.1, w / 2 - 0.1, 0.8, 12, IRON_DK, m["iron"])
        B.cyl((x, y, h), w / 2 - 0.8, w / 2 - 0.8, 0.3, 12, WOOD_DK, m["wood"])
    elif k == "anvil":
        B.cyl((x, y, 0), 2.6, 2.2, 5.0, 10, BARK, m["wood"])
        B.box((x, y, 6.0), (5.4, 2.6, 2.0), IRON_DK, m["iron"], bevel=0.3)
        B.box((x + 3.6, y, 6.4), (2.4, 1.6, 1.2), IRON_DK, m["iron"])
    elif k == "bed_plants":
        B.box((x, y, h / 2), (w, d, h), hx("#9A7650"), m["wood"], bevel=0.3)
        B.box((x, y, h - 0.2), (w - 1.6, d - 1.6, 0.6), hx("#4A3626"), m["plain"])
        for i in range(2):
            for j in range(2):
                px, py = x - w / 2 + 3 + i * (w - 6), y - d / 2 + 3.5 + j * (d - 7)
                if (i + j) % 2: cactus(B, (px, py, h), 4.0, m["leaf"])
                else: B.blob((px, py, h), (1.8, 1.8, 2.2), 1, 1.0, LEAF_DK if j % 2 else LEAF, m["leaf"], rnd=rnd, amp=0.3)
                if (i * 3 + j) % 4 == 0: B.blob((px + 0.6, py, h + 2.4), (0.6, 0.6, 0.6), 1, 1.0, BERRY, m["leaf"], rnd=rnd)
    elif k == "potting":
        B.box((x, y, h - 0.6), (w, d, 1.2), WOOD_LT, m["wood"])
        for sx in (-1, 1): B.box((x + sx * (w / 2 - 1), y, (h - 1.2) / 2), (1.2, d - 1, h - 1.2), WOOD_DK, m["wood"])
        for j in range(4):
            B.cyl((x - 4.5 + j * 3, y, h), 1.2, 0.9, 2.0, 8, hx("#C46A42"), m["plain"])
            B.blob((x - 4.5 + j * 3, y, h + 2.0), (1.0, 1.0, 1.2), 1, 1.0, LEAF_LT, m["leaf"], rnd=rnd)
        B.cyl((x + 3, y - 3, 0), 1.6, 1.6, 4.4, 10, IRON, m["iron"])                     # a watering can
        bar(B, (x + 4.4, y - 3, 3.6), (x + 6.4, y - 3, 5.0), 0.5, IRON, m["iron"])
    elif k == "cabinet":
        B.box((x, y, h / 2), (w, d, h), hx("#A23A2E"), m["iron"], bevel=0.3)
        for j in range(4): B.box((x, y - d / 2 - 0.2, 2.4 + j * 4.2), (w - 1.4, 0.4, 3.6), hx("#B8483A"), m["iron"])
        for j in range(4): B.box((x, y - d / 2 - 0.5, 3.6 + j * 4.2), (3.0, 0.4, 0.6), IRON, m["iron"])
    elif k == "tyres":
        for j in range(3): B.cyl((x, y, j * 3.2), 3.8, 3.8, 3.0, 14, hx("#2A2828"), m["iron"])
        B.cyl((x, y, 9.6), 1.8, 1.8, 0.4, 10, IRON, m["iron"])

def floor_model(kind):
    R = ROOMS[kind]; W, D = R["W"], R["D"]
    B = Builder()
    mf = B.mat(mat13(R["floor"]))
    class Lazy(dict):                                                         # (only the maps a room uses go in its file)
        KIND = {"wood": "wood", "iron": "iron", "quilt": "quilt", "leaf": "leaf", "pot": "pottery", "soil": "soil", "plain": "plain"}
        def __missing__(self, key):
            v = B.mat(mat13(self.KIND[key])); self[key] = v; return v
    m = Lazy()
    B.box((0, 0, -1.0), (W + T * 2, D + T * 2, 2.0), W1, mf)                  # the floor (its top at 0)
    if kind in ("cottage", "room"):                                           # a rug in the middle, a doormat at the door
        mr = B.mat(mat13("rug" if kind == "cottage" else "rug_b"))
        B.box((0, gz(2), 0.15), (W * 0.42, D * 0.36, 0.3), W1, mr)
    dx, dw, dh = R["door"]
    B.box((dx, gz(D / 2 - 3.2), 0.2), (dw * 0.9, 4.2, 0.4), FIBRE_DK, m["wood"])
    if kind == "garage":                                                      # painted bay lines for the bike
        for s in (-1, 1): B.box((s * 9, gz(2), 0.08), (0.8, D * 0.62, 0.16), hx("#E8C040"), m["plain"])
    if kind == "greenhouse":                                                  # a flagstone path down the middle
        rnd = random.Random(SEED14 + 9)
        for j in range(6): B.box((rnd.uniform(-1, 1), gz(-D / 2 + 3 + j * (D - 6) / 5), 0.15), (5.4, 3.0, 0.3), STONE_LT, B.mat(mat13("stone")), rot=rnd.uniform(-0.2, 0.2))
    for f in FURN[kind]: furnish(B, kind, f, m)
    B.finish("lib_i14_%s_floor" % kind, ao=0.45, reach=7.0, rays=0.55)

# RESIZING (user 2026-12-23: "allow them to resize the interior"; bigger rooms behind higher-tier warp doors): a room grows by
# 32 u wall SEGMENTS (each side / backward) and 32 x 32 floor TILES round the furnished floor (OutpostData14.layout)
def seg_model(kind):
    R = ROOMS[kind]; H = R["H"]; L = 32.0
    B = Builder()
    mw = B.mat(mat13(R["wall"])); mt = B.mat(mat13(R["trim"] if R["trim"] != "iron" else "iron")); mm = B.mat(mat13("iron"))
    mg = B.mat(mat13("glass")); mwood = B.mat(mat13("wood"))
    if R["wall"] == "glass": glass_wall(B, L, H, mg, mm)
    else:
        wall_body(B, L, H, R, mw, mt)
        window_in(B, 0, 17, 8, 8, mwood, mg, R)
        sconce(B, 12, 20, mm)
    B.finish("lib_i14_%s_seg" % kind, ao=0.35, reach=6.0, rays=0.5, ground=False)

def tile_model(kind):
    R = ROOMS[kind]
    B = Builder(); mf = B.mat(mat13(R["floor"]))
    B.box((0, 0, -1.0), (32.0, 32.0, 2.0), W1, mf)
    B.finish("lib_i14_%s_tile" % kind, ao=0.2, reach=4.0, rays=0.3)

for _k in ROOMS:
    MODELS["lib_i14_%s_floor" % _k] = (lambda k: (lambda: floor_model(k)))(_k)
    for _s in ("back", "side", "front"):
        MODELS["lib_i14_%s_%s" % (_k, _s)] = (lambda k, s: (lambda: wall_model(k, s)))(_k, _s)
    MODELS["lib_i14_%s_seg" % _k] = (lambda k: (lambda: seg_model(k)))(_k)
    MODELS["lib_i14_%s_tile" % _k] = (lambda k: (lambda: tile_model(k)))(_k)

@model
def lib_void_b14():
    """an inward-facing black box, 1 u half-size (scaled in the field)"""
    B = Builder(); mp = B.mat(mat13("plain"))
    P = [(-1, -1, -1), (1, -1, -1), (1, 1, -1), (-1, 1, -1), (-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)]
    k = (0.0, 0.0, 0.0, 1.0)
    for f in ((0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)):   # (wound to face INWARD)
        B.quad([P[i] for i in f], k, mp)
    _finish13_0(B, "lib_void_b14", ao=0.0, rays=0.0, ground=False)

@model
def lib_warp_frame_b14():
    """the WARP DOOR's frame: round 4's opening (jambs at x = +-6.1) in an arched sandstone surround, keystone, lantern, plaque"""
    B = Builder(); ms, mw, mm = B.mat(mat13("sandstone")), B.mat(mat13("wood")), B.mat(mat13("iron"))
    for x in (-6.1, 6.1):
        B.box((x, 0, 10.5), (1.0, 3.0, 21), WOOD_DK, mw)                           # round 4's jambs (the leaf's stops)
    for s in (-1, 1):
        B.box((s * 8.0, 0, 10.5), (3.0, 4.0, 21), W1, ms, bevel=0.4)               # sandstone pilasters
        B.box((s * 8.0, 0, 0.8), (3.8, 4.6, 1.6), STONE_DK, ms)
        B.box((s * 8.0, 0, 20.8), (3.8, 4.6, 1.0), STONE_LT, ms)
    for k in range(9):                                                         # the arch's voussoirs over the lintel
        a = math.pi * (k + 0.5) / 9
        cx, cz = math.cos(a) * 8.0, 21.3 + math.sin(a) * 4.2
        B.box((cx, 0, cz), (2.8, 4.0, 2.0), W1 if k != 4 else STONE_LT, ms, rot=0)
    B.box((0, 0, 20.6), (13.2, 3.0, 1.0), WOOD_DK, mw)                            # the lintel
    B.box((0, -0.2, 0.2), (12.6, 3.4, 0.4), STONE_DK, ms)                         # threshold
    B.box((0, -2.2, 23.0), (5.0, 0.6, 3.0), WOOD_DK, mw)                          # the house plaque: a little roof over a door
    B.quad([(-1.6, -2.6, 22.0), (1.6, -2.6, 22.0), (1.6, -2.6, 23.4), (-1.6, -2.6, 23.4)], hx("#E8D8A8"), mw)
    B.quad([(-2.0, -2.62, 23.4), (2.0, -2.62, 23.4), (0, -2.62, 24.4)], hx("#B03A2A"), mw)
    B.quad([(-0.4, -2.64, 22.0), (0.4, -2.64, 22.0), (0.4, -2.64, 23.0), (-0.4, -2.64, 23.0)], WOOD_DK, mw)
    bar(B, (8.0, -2.0, 18.0), (8.0, -4.2, 18.0), 0.5, IRON_DK, mm)                # the lantern on its bracket
    B.box((8.0, -4.4, 16.2), (2.2, 2.2, 3.0), hx("#FFE0A0"), mm)
    B.cyl((8.0, -4.4, 17.7), 1.7, 0.3, 1.2, 4, IRON_DK, mm)
    for z in (3.5, 16.5): B.box((-5.75, 0.0, z), (0.5, 1.2, 2.2), IRON_DK, mm)    # hinge pins
    B.finish("lib_warp_frame_b14", ao=0.3)

manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_b14.py", "seed": SEED14,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    TEX.clear()
    fn()
    p, tris = export13(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_b14_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
