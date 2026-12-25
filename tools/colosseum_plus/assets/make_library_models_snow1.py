# COLOSSEUM+ asset library (CPLUS-SNOWSTAGE, 2026-12-23, tag "-- snow1"): ORIGINAL BATTLE STAGES - built headless from code
# (no disc data, no reference image; seeded). Two stage sets drawn by plus/stage/PlusStage (one composite per battle):
#   THE NORTHREACH SNOWFIELD (R15 THE FROSTLINE ROAD, the ice road):
#     lib_bst1_snow_floor   the battle floor: a snowfield disc (r 720) - flat inside r 235 at y 0 (the disc stages' floor height,
#                           the battlers' feet), a TRODDEN RING of packed snow with footprints round the middle (r 66-144),
#                           soft sparkling snow outside, rising into drifts toward the rim
#     lib_bst1_snow_drifts  wind-sculpted DRIFTS (crescent banks) and FROST SHRUBS round the floor's rim (r 300-700)
#     lib_bst1_snow_ice     ICE ROCKS: clusters of pale blue faceted ice shards (r 320-620)
#     lib_bst1_snow_peaks   the far range: faceted blue-grey peaks with snow caps and a dark pine band at their foot, hazed
#                           toward the sky (r 1,700-2,950)
#     lib_bst1_snow_sky     a pale overcast sky dome (r 3,400; the battle camera's far plane is 4,000)
#   THE SABLE FLATS (R1 THE LONG ROAD - the desert / rail road out of Outskirt Stand):
#     lib_bst1_sable_floor  the battle floor in sand: rippled sand, a ring of hard-packed earth with wheel ruts round the middle
#     lib_bst1_sable_grass  the same floor where R1 starts green (the grass by Outskirt Stand): dry meadow grass, worn earth ring
#     lib_bst1_sable_dunes  low dune crests and sandstone ledges round the rim (r 300-760)
#     lib_bst1_sable_rail   THE RAILWAY across the far side (Blender +y 560 = behind the foe): a ballast bank with sleepers and two
#                           steel rails, telegraph poles with wires, a signal post and a water tower
#     lib_bst1_sable_mesas  the far mesas / buttes in banded sandstone, hazed (r 1,800-2,900)
#     lib_bst1_sable_sky    a hot clear sky dome
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up: Blender -Y = the port's +z = the PLAYER's side,
# Blender +Y = the FOE's side (BattleApp: the player's POKeMON at +z). The stage's centre = the disc stages' centre (0, 0, 0).
# Run headless (TEMP / TMP / BLENDER_USER_* in a kit on D:):
#   blender -b --factory-startup --python make_library_models_snow1.py -- <outdir> [name,name,...]
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])
MODELS.clear()
SEED = 2312


def smooth(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def mixc(a, b, t):
    t = max(0.0, min(1.0, t))
    return tuple(a[k] * (1 - t) + b[k] * t for k in range(3)) + (1.0,)


def mulc(a, k):
    return (min(1.0, a[0] * k), min(1.0, a[1] * k), min(1.0, a[2] * k), 1.0)


# ---- textures (64 x 64, procedural) -------------------------------------------------------------------------------------
def tex_px(name, fn, w=64, h=64):
    img = bpy.data.images.new(name, w, h, alpha=False)
    px = [0.0] * (w * h * 4)
    for y in range(h):
        for x in range(w):
            c = fn(x, y)
            i = (y * w + x) * 4
            px[i], px[i + 1], px[i + 2], px[i + 3] = min(1.0, c[0]), min(1.0, c[1]), min(1.0, c[2]), 1.0
    img.pixels = px
    img.pack()
    return img


def tn(x, y, f, s):
    # tileable-ish noise: sample on a torus so the 64 px tile repeats without a seam
    a, b = x / 64.0 * math.tau, y / 64.0 * math.tau
    return noise.noise(Vector((math.cos(a) * f, math.sin(a) * f, math.cos(b) * f + math.sin(b) * 0.7 * f + s)))


def tex_snow_soft(name, seed=11):
    # snow2: WIND RIPPLES (sastrugi crests, their troughs a touch bluer) and sparkle grains, so the field is not a flat sheet
    rnd = random.Random(seed)
    def f(x, y):
        n = 0.5 * tn(x, y, 1.6, seed) + 0.25 * tn(x, y, 4.0, seed + 3)
        w = tn(x, y, 0.9, seed + 7) * 9.0
        rip = math.sin((y + w) / 64.0 * math.tau * 5)
        k = 0.94 + 0.035 * n + 0.04 * rip
        b = 1.0 + 0.05 * max(0.0, -rip)
        r = rnd.random()
        if r < 0.028: return (1.0, 1.0, 1.0)                      # a sparkle
        if r < 0.07: k *= 0.91                                     # a grain in shade
        return (k * 0.95, k * 0.975, min(1.0, k * b))
    return tex_px(name, f)


def tex_snow_packed(name, seed=12):
    # snow2: the trodden ring reads - greyer packed snow, more and deeper prints, scuffs
    rnd = random.Random(seed)
    prints = []
    for i in range(11):
        prints.append((rnd.uniform(0, 64), rnd.uniform(0, 64), rnd.uniform(0, math.pi)))
    def f(x, y):
        n = tn(x, y, 1.2, seed) * 0.4 + tn(x * 0.3, y * 3.0, 2.5, seed + 1) * 0.35   # compaction streaks
        k = 0.86 + 0.08 * n
        for (px_, py_, a) in prints:
            for side in (-1, 1):                                      # a pair of prints
                cx = px_ + math.cos(a + math.pi / 2) * 3.2 * side
                cy = py_ + math.sin(a + math.pi / 2) * 3.2 * side
                dx, dy = (x - cx + 32) % 64 - 32, (y - cy + 32) % 64 - 32
                u = dx * math.cos(a) + dy * math.sin(a)
                v = -dx * math.sin(a) + dy * math.cos(a)
                d = (u / 3.6) ** 2 + (v / 1.9) ** 2
                if d < 1.0: k *= 0.72 + 0.14 * d
                elif d < 1.5: k *= 1.05                                # the pressed rim
        if rnd.random() < 0.012: k = 1.0
        return (k * 0.93, k * 0.96, k * 1.0)
    return tex_px(name, f)


def tex_sand(name, seed=21):
    # snow2: sand with detail - wind ripples, dark grains and small pebbles, bright quartz grains
    rnd = random.Random(seed)
    peb = [(rnd.uniform(0, 64), rnd.uniform(0, 64), rnd.uniform(0.8, 1.7)) for _ in range(9)]
    def f(x, y):
        w = tn(x, y, 1.1, seed) * 6.0
        rip = math.sin((y + w) / 64.0 * math.tau * 6)              # wind ripples, 6 a tile
        n = tn(x, y, 3.0, seed + 2) * 0.06
        k = 0.9 + 0.07 * rip + n + 0.06 * (rnd.random() - 0.5)
        for (px_, py_, pr) in peb:
            dx, dy = (x - px_ + 32) % 64 - 32, (y - py_ + 32) % 64 - 32
            d = math.hypot(dx, dy)
            if d < pr: return (0.6 + 0.12 * (dy > 0), 0.5 + 0.1 * (dy > 0), 0.4)   # a pebble, lit on top
            if d < pr + 0.9 and dy < 0: k *= 0.82                                      # its shadow
        r = rnd.random()
        if r < 0.03: return (0.66 * k, 0.56 * k, 0.45 * k)          # a dark grain
        if r < 0.045: return (1.0, 0.97, 0.9)                        # a quartz grain
        return (k, k * 0.95, k * 0.86)
    return tex_px(name, f)


def tex_hardpan(name, seed=22):
    rnd = random.Random(seed)
    def f(x, y):
        n = tn(x, y, 1.5, seed) * 0.06 + tn(x, y, 5.0, seed + 4) * 0.04
        k = 0.9 + n + 0.05 * (rnd.random() - 0.5)
        # two wheel ruts along u (x), a few cracks
        for c in (18, 46):
            d = abs(((y - c + 32) % 64) - 32)
            if d < 3: k *= 0.86 + 0.04 * d
        if abs(tn(x, y, 2.2, seed + 9)) < 0.03: k *= 0.8
        return (k, k * 0.95, k * 0.89)
    return tex_px(name, f)


def tex_grass(name, seed=23):
    rnd = random.Random(seed)
    def f(x, y):
        n = tn(x, y, 1.3, seed) * 0.5 + 0.5
        blade = 0.85 + 0.25 * rnd.random()
        g = (0.62, 0.74, 0.40) if n > 0.42 else (0.80, 0.78, 0.48)  # green patches, dry patches
        if rnd.random() < 0.04: g = (0.9, 0.86, 0.55)               # a dry stalk
        if (x * 7 + y * 3) % 11 == 0 and rnd.random() < 0.5: g = (g[0] * 0.7, g[1] * 0.72, g[2] * 0.6)   # snow2: blade shadows (a stroke grain)
        if rnd.random() < 0.015: g = (0.55, 0.45, 0.34)              # snow2: bare soil showing through
        k = blade * (0.92 + 0.08 * tn(x, y, 4.0, seed + 1))
        return (g[0] * k, g[1] * k, g[2] * k)
    return tex_px(name, f)


# snow2: ICE (patches on the snowfield): pale, near-white so the vertex colour carries the blue; white cracks
def tex_ice(name, seed=31):
    rnd = random.Random(seed)
    lines = [(rnd.uniform(0, 64), rnd.uniform(0, 64), rnd.uniform(0, math.pi), rnd.uniform(8, 26)) for _ in range(8)]
    def f(x, y):
        n = tn(x, y, 1.4, seed) * 0.5 + 0.5
        k = 0.8 + 0.14 * n
        for (lx, ly, a, ln) in lines:
            dx, dy = (x - lx + 32) % 64 - 32, (y - ly + 32) % 64 - 32
            u = dx * math.cos(a) + dy * math.sin(a)
            v = -dx * math.sin(a) + dy * math.cos(a)
            if abs(u) < ln and abs(v + 1.4 * math.sin(u * 0.45)) < 0.55: return (1.0, 1.0, 1.0)   # a white crack
        if rnd.random() < 0.02: return (1.0, 1.0, 1.0)
        return (k * 0.95, k * 0.98, k)
    return tex_px(name, f)


# snow2: CRAGS - dark rock with vertical fissures and SNOW lying on its ledges (pale bands that thin and break); the lowest
# rows are plain snow (the range's snow faces sample them: one texture for the whole range)
CRAG_SNOW_V = 0.86
def tex_crag(name, seed=41):
    rnd = random.Random(seed)
    def f(x, y):
        if y >= 50:                                                 # the snow rows (v ~ 0.8 - 0.98)
            k = 0.93 + 0.05 * tn(x, y, 2.0, seed + 11)
            if rnd.random() < 0.03: k = 1.0
            return (k * 0.96, k * 0.98, k)
        n = tn(x, y, 2.0, seed) * 0.5 + 0.5
        k = 0.42 + 0.18 * n
        if abs(tn(x, y, 2.6, seed + 2)) < 0.035: k *= 0.7          # a fissure (snow2 g1: no regular vertical stripes)
        led = (y + int(10 * tn(x, y, 1.3, seed + 5))) % 14          # (g2: warped, broken ledges - no terrace stripes)
        cover = tn(x, y, 3.0, seed + 9)
        if led < 3 and cover > 0.05: return (0.96, 0.97, 1.0)       # snow lying on a ledge
        if led == 3 and cover > 0.05: k *= 0.7                      # the ledge's shadow under it
        if rnd.random() < 0.05: k *= 1.25
        return (k, k * 1.02, k * 1.1)
    return tex_px(name, f)


def tex_ballast(name, seed=24):
    rnd = random.Random(seed)
    def f(x, y):
        if (x % 16) in (2, 3, 4, 5, 6, 7, 8):                       # a sleeper every 16 px across the track
            k = 0.85 + 0.1 * tn(x * 0.2, y * 2.0, 3.0, seed)
            if (x % 16) in (2, 8): k *= 0.75
            return (0.42 * k, 0.32 * k, 0.24 * k)
        k = 0.55 + 0.3 * rnd.random()                                  # gravel
        return (k * 0.72, k * 0.68, k * 0.62)
    return tex_px(name, f)


# ---- helpers ---------------------------------------------------------------------------------------------------------------
def bake_plain(B, name, light=None):
    """vertex colours = the face / vertex colour as given (light=None: no lighting term, for skies and hazed backdrops),
    or a soft top light (light = (top, side))"""
    bm = B.bm
    bm.normal_update()
    sv = Vector((0.35, -0.45, 0.82)).normalized()
    for f in bm.faces:
        base = B.facecol.get(f, (1, 1, 1, 1))
        for l in f.loops:
            c = B.vcol.get(l.vert, base) if hasattr(B, "vcol") else base
            if light:
                n = l.vert.normal if f.smooth else f.normal
                k = light[0] + light[1] * max(0.0, n.z) + light[2] * max(0.0, n.dot(sv))
                c = mulc(c, k)
            l[B.col] = (max(0.0, min(1.0, c[0])), max(0.0, min(1.0, c[1])), max(0.0, min(1.0, c[2])), 1.0)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(obj)
    for m in B.mats: me.materials.append(m)
    if not B.mats: me.materials.append(material(name + "_vc"))
    return obj


def polar(B, radii, segs, hfn, colfn, matfn, uvs=1.0, a0=0.0):
    """a disc of rings: radii[0] == 0 (a fan) ; hfn(x, y, r, a) -> z ; colfn(x, y, r, a, z) -> rgba ; matfn(r_mid) -> mi"""
    bm = B.bm
    B.vcol = getattr(B, "vcol", {})
    rows = []
    for i, r in enumerate(radii):
        row = []
        n = 1 if r == 0 else segs
        for j in range(n):
            a = a0 + j / segs * math.tau
            x, y = r * math.cos(a), r * math.sin(a)
            z = hfn(x, y, r, a)
            v = bm.verts.new((x, y, z))
            B.vcol[v] = colfn(x, y, r, a, z)
            row.append(v)
        rows.append(row)
    for i in range(len(radii) - 1):
        rm = (radii[i] + radii[i + 1]) / 2
        mi = matfn(rm)
        for j in range(segs):
            j2 = (j + 1) % segs
            if len(rows[i]) == 1:
                f = bm.faces.new([rows[i][0], rows[i + 1][j], rows[i + 1][j2]])
            else:
                f = bm.faces.new([rows[i][j], rows[i + 1][j], rows[i + 1][j2], rows[i][j2]])
            B.tag([f], (1, 1, 1, 1), mi, "top", uvs)
            f.smooth = True
    return rows


def dome(B, R, rings, segs, colfn, mi, below=-0.12):
    """a sky dome round the origin, faces turned inward; colfn(el, az) -> rgba (el in radians)"""
    bm = B.bm
    B.vcol = getattr(B, "vcol", {})
    els = [below] + [i / rings * (math.pi / 2) for i in range(rings)]
    rows = []
    for el in els:
        row = []
        for j in range(segs):
            az = j / segs * math.tau
            v = bm.verts.new((R * math.cos(el) * math.cos(az), R * math.cos(el) * math.sin(az), R * math.sin(el)))
            B.vcol[v] = colfn(el, az)
            row.append(v)
        rows.append(row)
    top = bm.verts.new((0, 0, R))
    B.vcol[top] = colfn(math.pi / 2, 0)
    for i in range(len(rows) - 1):
        for j in range(segs):
            j2 = (j + 1) % segs
            f = bm.faces.new([rows[i][j], rows[i][j2], rows[i + 1][j2], rows[i + 1][j]])
            B.tag([f], (1, 1, 1, 1), mi); f.smooth = True
    for j in range(segs):
        f = bm.faces.new([rows[-1][j], rows[-1][(j + 1) % segs], top])
        B.tag([f], (1, 1, 1, 1), mi); f.smooth = True


def ridge_band(B, radii, segs, hfn, colfn, mi, seed, flat=False):
    """the far range: rings of a band (radii inner -> outer), z by hfn(r_index, a); flat-ish facets"""
    bm = B.bm
    B.vcol = getattr(B, "vcol", {})
    rows = []
    for i, r in enumerate(radii):
        row = []
        for j in range(segs):
            a = j / segs * math.tau
            z = hfn(i, a)
            rr = r + (noise.noise(Vector((math.cos(a) * 3, math.sin(a) * 3, seed + i))) * 90 if 0 < i < len(radii) - 1 else 0)
            v = bm.verts.new((rr * math.cos(a), rr * math.sin(a), z))
            B.vcol[v] = colfn(i, a, z)
            row.append(v)
        rows.append(row)
    for i in range(len(rows) - 1):
        for j in range(segs):
            j2 = (j + 1) % segs
            f = bm.faces.new([rows[i][j], rows[i + 1][j], rows[i + 1][j2], rows[i][j2]])
            B.tag([f], (1, 1, 1, 1), mi); f.smooth = not flat


def vcol_faces(B, faces, fn, smooth_=None):
    B.vcol = getattr(B, "vcol", {})
    if smooth_ is not None:
        for f in faces: f.smooth = smooth_
    for f in faces:
        for v in f.verts:
            B.vcol[v] = fn(v.co)


# ---- THE NORTHREACH SNOWFIELD ----------------------------------------------------------------------------------------------
SNOW = hx("#F2F5FA")
SNOW_SH = hx("#C9D6E6")
PACK = hx("#D3DAE4")
PACK_DK = hx("#AEB9C8")
ICE = hx("#BFE0F2")
ICE_DK = hx("#6E9DBE")
ROCK_C = hx("#6F7A8A")
ROCK_DK = hx("#4C5564")
PINE = hx("#2E4A3C")
SKY_TOP = hx("#9FB6CE")
SKY_HOR = hx("#E6ECF2")

FLOOR_R = [0, 14, 30, 48, 66, 82, 96, 110, 126, 144, 165, 190, 220, 260, 310, 370, 440, 520, 610, 720]
FLAT_R = 235.0
RIM_R = 720.0


# snow2: the ground is ANALYTIC (sines, no Blender noise) so plus/stage/PlusStage.groundY can stand the pieces (pines, rocks,
# the wind pump, the freight cars...) on it exactly; KEEP THE TWO IN STEP (PlusStage.GROUND)
def wav(x, y, k):
    return math.sin(x * 0.011 * k + 1.3) * math.cos(y * 0.009 * k + 0.4) * 0.6 + math.sin((x + y) * 0.006 * k + 0.8) * 0.4


def snow_h(x, y, r, a):
    if r <= FLAT_R - 35: return 0.0
    t = smooth((r - (FLAT_R - 35)) / (RIM_R - FLAT_R + 35))
    u = wav(x, y, 1.0) * 7.0
    crest = 8.0 * max(0.0, math.sin(a * 3 + 0.7)) * smooth((r - 380) / 300)
    return t ** 1.4 * 28.0 + u * t + crest


# snow2: past the floor's rim (r 720) the FOOTHILLS rise to the range (r 1,650): rolling, never below the rim
def snow_hills(a):
    return 38 + 16 * math.sin(3 * a + 1.1) + 12 * math.sin(7 * a + 0.3) + 6 * math.sin(13 * a + 2.0)


def snow_ground(x, y):
    r, a = math.hypot(x, y), math.atan2(y, x)
    if r <= RIM_R: return snow_h(x, y, r, a)
    rim = snow_h(RIM_R * math.cos(a), RIM_R * math.sin(a), RIM_R, a)
    return rim + smooth((r - RIM_R) / 930.0) * snow_hills(a)


def ring_band(r):
    return 66 <= r <= 144


RING = hx("#C2CBD8")      # snow2: the trodden ring - packed, greyer, its edges darker, a bright berm of thrown snow outside it
RING_DK = hx("#97A3B6")


@model
def lib_bst1_snow_floor():
    B = Builder()
    ms = B.mat(material("bst1_snow_soft", tex_snow_soft("bst1_snow_soft_t")))
    mp = B.mat(material("bst1_snow_pack", tex_snow_packed("bst1_snow_pack_t")))
    def col(x, y, r, a, z):
        n = 0.6 * wav(x, y, 1.7) + 0.4 * math.sin(y * 0.045 + 2.0 * wav(x, y, 0.6))   # wind streaks across the field
        if 60 <= r <= 150:                                        # the trodden ring: darker at its edges
            e = 1.0 - abs((r - 105) / 45.0)
            return mixc(RING_DK, RING, smooth(e * 1.6))
        c = mixc(SNOW, SNOW_SH, 0.2 + 0.3 * (0.5 + 0.5 * n))      # soft snow, blue in its hollows / streaks
        if 150 < r <= 190: c = mixc(c, SNOW, 0.85)                 # the berm the trodden snow was thrown on
        if r > FLAT_R: c = mixc(c, SNOW, smooth(z / 22.0))         # the drifts' tops catch the light
        if r < 60: c = mixc(c, RING, 0.45)                         # the middle scuffed
        return c
    def h(x, y, r, a):
        return snow_h(x, y, r, a) - (0.3 if 66 <= r <= 144 else 0.0)   # the ring pressed down a little
    polar(B, FLOOR_R, 38, h, col, lambda rm: mp if ring_band(rm) else ms, uvs=1.25)
    bake_plain(B, "lib_bst1_snow_floor", light=(0.86, 0.1, 0.06))


# snow2: ICE PATCHES on the field (r 195-360, off the battle axis): frozen puddles, deep blue in the middle, frosted rims
@model
def lib_bst1_snow_icepatch():
    rnd = random.Random(SEED + 7)
    B = Builder()
    mi = B.mat(material("bst1_icepatch", tex_ice("bst1_icepatch_t")))
    B.vcol = {}
    bm = B.bm
    spots = [(0.25, 230, 30), (0.9, 300, 22), (1.35, 215, 16), (2.2, 250, 34), (2.75, 330, 24), (3.3, 205, 20),
             (3.85, 280, 28), (4.4, 345, 18), (4.95, 240, 26), (5.6, 300, 32), (6.05, 210, 18), (1.8, 355, 20)]
    N = 14
    for (a, r, s) in spots:
        cx, cy = r * math.cos(a), r * math.sin(a)
        ph = rnd.uniform(0, math.tau)
        def pt(t, k):
            rr = s * k * (1 + 0.28 * math.sin(3 * t + ph) + 0.12 * math.sin(5 * t + ph * 2))
            x, y = cx + rr * math.cos(t) * 1.3, cy + rr * math.sin(t)
            return (x, y, snow_ground(x, y) + 0.45)
        c = bm.verts.new((cx, cy, snow_ground(cx, cy) + 0.45))
        B.vcol[c] = hx("#7FAFD2")
        mid = [bm.verts.new(pt(j / N * math.tau, 0.62)) for j in range(N)]
        rim = [bm.verts.new(pt(j / N * math.tau, 1.0)) for j in range(N)]
        for v in mid: B.vcol[v] = hx("#A9CDE6")
        for v in rim: B.vcol[v] = hx("#EAF2F9")
        for j in range(N):
            j2 = (j + 1) % N
            f1 = bm.faces.new([c, mid[j], mid[j2]])
            f2 = bm.faces.new([mid[j], rim[j], rim[j2], mid[j2]])
            for f in (f1, f2):
                f.normal_update()
                if f.normal.z < 0: f.normal_flip()
            B.tag([f1, f2], (1, 1, 1, 1), mi, "top", 1.0)
            f1.smooth = f2.smooth = True
    bake_plain(B, "lib_bst1_snow_icepatch", light=(0.9, 0.08, 0.06))


@model
def lib_bst1_snow_drifts():
    rnd = random.Random(SEED + 1)
    B = Builder()
    mi = B.mat(material("bst1_drift_vc"))
    B.vcol = {}
    # crescent DRIFTS: squashed blobs in a ring, longer across the wind (the wind from +x)
    for k in range(14):
        a = k / 14 * math.tau + rnd.uniform(-0.15, 0.15)
        r = rnd.uniform(300, 640)
        if abs(math.cos(a)) < 0.2 and r < 360: r += 80               # keep the battle axis (port z) open near the floor
        s = (rnd.uniform(45, 75), rnd.uniform(26, 40), rnd.uniform(14, 24))
        c = (r * math.cos(a), r * math.sin(a), snow_h(r * math.cos(a), r * math.sin(a), r, a) - s[2] * 0.7)   # half buried: a mound, not a slab
        faces = B.blob(c, s, 1, 1.0, SNOW, mi, rnd, amp=0.22, flat_bottom=False)
        ca, sa = math.cos(a + math.pi / 2), math.sin(a + math.pi / 2)
        for v in {v for f in faces for v in f.verts}:
            dx, dy = v.co.x - c[0], v.co.y - c[1]
            if dy > 0: v.co.z = c[2] + (v.co.z - c[2]) * (1 - 0.45 * dy / s[1])   # the windward side long and low, the lee steep
            v.co.x, v.co.y = c[0] + dx * ca - dy * sa, c[1] + dx * sa + dy * ca
        g0 = c[2] + s[2] * 0.6
        vcol_faces(B, faces, lambda p, g0=g0, s=s: mixc(mixc(SNOW, SNOW_SH, 0.3), SNOW, smooth((p.z - g0) / (s[2] * 0.7))))
    # FROST SHRUBS: bare twigs with white rime tips
    for k in range(9):
        a = rnd.uniform(0, math.tau)
        r = rnd.uniform(270, 520)
        if abs(math.cos(a)) < 0.25: a += 0.5
        bx, by = r * math.cos(a), r * math.sin(a)
        bz = snow_h(bx, by, r, a) - 1.0
        for t in range(6):
            ang = t / 6 * math.tau + rnd.uniform(-0.3, 0.3)
            ln = rnd.uniform(7, 13)
            tip = (bx + math.cos(ang) * ln * 0.5, by + math.sin(ang) * ln * 0.5, bz + ln)
            faces = B.cyl((bx, by, bz), 0.7, 0.2, 1.0, 4, hx("#5A4A40"), mi, cap=False)
            vs = {v for f in faces for v in f.verts}
            for v in vs:
                if v.co.z > bz + 0.5:
                    v.co.x, v.co.y, v.co.z = tip[0] + (v.co.x - bx) * 0.3, tip[1] + (v.co.y - by) * 0.3, tip[2]
            vcol_faces(B, faces, lambda p, bz=bz, ln=ln: mixc(hx("#5A4A40"), hx("#F4F8FC"), smooth((p.z - bz) / ln * 1.4 - 0.4)))
    bake_plain(B, "lib_bst1_snow_drifts", light=(0.72, 0.22, 0.12))


@model
def lib_bst1_snow_ice():
    rnd = random.Random(SEED + 2)
    B = Builder()
    mi = B.mat(material("bst1_ice_vc"))
    B.vcol = {}
    spots = [(-0.55, 360), (0.35, 430), (1.2, 520), (2.0, 400), (2.6, 560), (3.5, 470), (4.25, 380), (5.1, 600), (5.7, 340)]
    for (a, r) in spots:
        bx, by = r * math.cos(a), r * math.sin(a)
        bz = snow_h(bx, by, r, a) - 2.0
        for s in range(rnd.randint(3, 5)):
            h = rnd.uniform(14, 38) * (1.0 if s == 0 else 0.6)
            w = rnd.uniform(4, 8)
            ox, oy = rnd.uniform(-10, 10), rnd.uniform(-10, 10)
            tilt = (rnd.uniform(-0.35, 0.35), rnd.uniform(-0.35, 0.35))
            bm = B.bm
            f0 = set(bm.faces)
            n = 5
            base = [bm.verts.new((ox + w * math.cos(t / n * math.tau), oy + w * math.sin(t / n * math.tau), 0)) for t in range(n)]
            mid = [bm.verts.new((ox + w * 0.9 * math.cos(t / n * math.tau + 0.2), oy + w * 0.9 * math.sin(t / n * math.tau + 0.2), h * 0.72)) for t in range(n)]
            top = bm.verts.new((ox, oy, h))
            for t in range(n):
                t2 = (t + 1) % n
                bm.faces.new([base[t], base[t2], mid[t2], mid[t]])
                bm.faces.new([mid[t], mid[t2], top])
            faces = [f for f in bm.faces if f not in f0]
            for v in base + mid + [top]:
                x, y, z = v.co.x, v.co.y, v.co.z
                x, y = x + z * tilt[0], y + z * tilt[1]
                v.co = Vector((bx + x, by + y, bz + z))
            B.tag(faces, ICE, mi); [setattr(f, "smooth", False) for f in faces]
            vcol_faces(B, faces, lambda p, bz=bz, h=h: mixc(ICE_DK, hx("#E8F6FF"), smooth((p.z - bz) / h * 1.1)))
        # the snow heaped round the cluster's foot
        faces = B.blob((bx, by, bz - 1), (16, 14, 5), 1, 1.0, SNOW, mi, rnd, amp=0.25)
        vcol_faces(B, faces, lambda p: SNOW)
    bake_plain(B, "lib_bst1_snow_ice", light=(0.66, 0.24, 0.2))


def grid_band(B, radii, segs, zfn, jitter=0.0, seed=0.0):
    """snow2: a ring band as a (segs + 1)-column grid (the seam column doubled so a texture can run round), faces up;
    zfn(i, a, r) -> z. -> rows (each a list of (vert, a)), faces [(i, j, face)]"""
    bm = B.bm
    rows = []
    for i, r in enumerate(radii):
        row = []
        for j in range(segs + 1):
            a = j / segs * math.tau
            rr = r
            if jitter and 0 < i < len(radii) - 1:
                rr += noise.noise(Vector((math.cos(a) * 3, math.sin(a) * 3, seed + i))) * jitter
            row.append((bm.verts.new((rr * math.cos(a), rr * math.sin(a), zfn(i, a, rr))), a))
        rows.append(row)
    faces = []
    for i in range(len(rows) - 1):
        for j in range(segs):
            f = bm.faces.new([rows[i][j][0], rows[i][j + 1][0], rows[i + 1][j + 1][0], rows[i + 1][j][0]])
            f.normal_update()
            if f.normal.z < 0: f.normal_flip()
            f.smooth = True
            faces.append((i, j, f))
    return rows, faces


# snow2: THE RANGE (r 1,560 - 2,480), rebuilt: the old one was five tall rings (peaks to 1,080 u, white above 330) that read as
# flat white wall slabs. Now: lower, separate CRAGGY peaks (ridged noise round the ring, spurs from ring to ring), rock faces
# with snow on their ledges (tex_crag) where the slope is steep, snowfields where it is gentle, mist at the feet, hazed with
# distance. One texture: the rock / ledge rows for steep faces, its snow rows for the gentle ones.
CRAG_R = [1560, 1700, 1850, 2000, 2150, 2300, 2480]
CRAG_P = [0.0, 0.45, 0.85, 1.0, 0.85, 0.6, 0.35]


def crag_z(i, a, r):
    c, s = math.cos(a), math.sin(a)
    n1 = 1 - abs(noise.noise(Vector((c * 2.4, s * 2.4, 41.0 + i * 0.3))))
    n2 = 1 - abs(noise.noise(Vector((c * 12.0, s * 12.0, 47.0 + i * 0.45))))
    n3 = noise.noise(Vector((c * 23, s * 23, 53.0 + i * 0.7)))
    peak = n1 ** 2.0 * 0.55 + n2 ** 2.6 * 0.62 + 0.1 * n3         # (g2: sharper, separate summits - not a mesa wall)
    return 25 + CRAG_P[i] * (20 + 175 * peak)   # (snow2 run g1: 60 + 360 still walled the frame - the battle camera's horizon sits high)


@model
def lib_bst1_snow_peaks():
    B = Builder()
    mi = B.mat(material("bst1_crag", tex_crag("bst1_crag_t")))
    B.vcol = {}
    segs = 96
    rows, faces = grid_band(B, CRAG_R, segs, crag_z, jitter=70, seed=SEED + 3)
    ang = {}
    for i, row in enumerate(rows):
        for v, a in row:
            ang[v] = a
            z = v.co.z
            base = mixc(hx("#D9E1EC"), hx("#F6F8FC"), smooth((z - 80) / 120))
            hz = 0.08 + 0.045 * i + 0.2 * smooth((90 - z) / 70)             # the haze with distance, the mist at the feet
            B.vcol[v] = mixc(base, SKY_HOR, hz)
    nsnow = 0
    for (i, j, f) in faces:
        zc = sum(v.co.z for v in f.verts) / 4
        ac = (j + 0.5) / segs * math.tau
        thr = 0.975 - 0.07 * smooth((zc - 120) / 90) + 0.025 * noise.noise(Vector((math.cos(ac) * 6, math.sin(ac) * 6, 71.0 + i)))
        snowy = f.normal.z > thr
        nsnow += snowy
        B.tag([f], (1, 1, 1, 1), mi)
        for l in f.loops:
            a = ang[l.vert]
            if snowy: l[B.uv].uv = (a * 2000 / 260.0, CRAG_SNOW_V)
            else: l[B.uv].uv = (a * 2000 / 110.0, l.vert.co.z / 110.0)
    print("CRAGS faces", len(faces), "snowy", nsnow)
    bake_plain(B, "lib_bst1_snow_peaks", light=(0.56, 0.16, 0.48))


# snow2: THE FAR SIDE in one part - the FOOTHILLS from the floor's rim to the range (r 700 - 1,660, the analytic ground the
# pines stand on), a PINE BAND on them (clumps, snow-dusted tips), and the FAR PEAKS behind the range (r 2,650 - 3,200):
# taller, sharper, blue with distance - the range's second ridgeline
FAR_R = [2650, 2820, 3000, 3200]
FAR_P = [0.0, 0.85, 1.0, 0.55]


@model
def lib_bst1_snow_far():
    B = Builder()
    mi = B.mat(material("bst1_far_vc"))
    B.vcol = {}
    bm = B.bm
    FH_R = [700, 770, 880, 1030, 1220, 1440, 1660]
    def fz(i, a, r):
        x, y = r * math.cos(a), r * math.sin(a)
        return snow_ground(x, y) - (4.0 if i == 0 else 0.0)
    rows, _ = grid_band(B, FH_R, 56, fz)
    for i, row in enumerate(rows):
        for v, a in row:
            x, y = v.co.x, v.co.y
            n = 0.5 + 0.5 * wav(x, y, 0.5)
            c = mixc(SNOW, SNOW_SH, 0.15 + 0.3 * n)
            B.vcol[v] = mixc(c, SKY_HOR, 0.04 + 0.16 * (FH_R[i] - 700) / 960.0)
    # the PINE BAND (r ~1,250 on the foothills): saw-tooth teeth in clumps, faces turned to the centre
    segs, R = 144, 1250
    base = []
    for j in range(segs + 1):
        a = j / segs * math.tau
        x, y = R * math.cos(a), R * math.sin(a)
        v = bm.verts.new((x, y, snow_ground(x, y) - 5))
        B.vcol[v] = mixc(PINE, SKY_HOR, 0.3)
        base.append(v)
    for j in range(segs):
        am = (j + 0.5) / segs * math.tau
        clump = noise.noise(Vector((math.cos(am) * 5, math.sin(am) * 5, 77.0)))
        if clump < -0.18: continue                                   # a gap between the clumps
        x, y = R * math.cos(am), R * math.sin(am)
        th = 34 + 46 * abs(noise.noise(Vector((math.cos(am) * 13, math.sin(am) * 13, 7.0))))
        tip = bm.verts.new((x, y, snow_ground(x, y) + th))
        B.vcol[tip] = mixc(hx("#E4ECF2"), SKY_HOR, 0.25)
        f = bm.faces.new([base[j], base[j + 1], tip])
        f.normal_update()
        if f.normal.x * x + f.normal.y * y > 0: f.normal_flip()    # facing the centre
        B.tag([f], PINE, mi)
    # the FAR PEAKS
    def farz(i, a, r):
        c, s = math.cos(a), math.sin(a)
        n1 = 1 - abs(noise.noise(Vector((c * 3.1, s * 3.1, 61.0 + i * 0.25))))
        n2 = 1 - abs(noise.noise(Vector((c * 9.0, s * 9.0, 67.0 + i * 0.4))))
        peak = n1 ** 2.0 * 0.85 + n2 ** 2.5 * 0.3
        return 40 + FAR_P[i] * (90 + 320 * peak)   # (g2: the far summits show over the range)
    frows, ffaces = grid_band(B, FAR_R, 80, farz, jitter=60, seed=SEED + 9)
    bm.normal_update()
    for i, row in enumerate(frows):
        for v, a in row:
            nz, z = v.normal.z, v.co.z
            snowy = nz > 0.72 - 0.25 * smooth((z - 200) / 150) + 0.1 * noise.noise(Vector((math.cos(a) * 8, math.sin(a) * 8, 83.0)))
            c = hx("#EEF2F8") if snowy else mixc(hx("#6F7C90"), hx("#8D99AB"), smooth(z / 600))
            B.vcol[v] = mixc(c, hx("#D5DFEB"), 0.4 + 0.06 * i)
    for f in bm.faces:
        if f not in B.facecol: B.tag([f], (1, 1, 1, 1), mi)
    bake_plain(B, "lib_bst1_snow_far", light=(0.66, 0.12, 0.36))


@model
def lib_bst1_snow_sky():
    B = Builder()
    mi = B.mat(material("bst1_sky_vc"))
    def col(el, az):
        t = smooth(el / (math.pi / 2) * 1.6)
        c = mixc(SKY_HOR, SKY_TOP, t)
        cl = noise.noise(Vector((math.cos(az) * 3, math.sin(az) * 3, el * 6)))   # soft cloud banks
        if cl > 0.1 and el > 0.04: c = mixc(c, hx("#EEF2F6"), min(0.55, (cl - 0.1) * 2.2))
        if el < 0: c = SKY_HOR
        return c
    dome(B, 3400, 7, 32, col, mi)
    bake_plain(B, "lib_bst1_snow_sky", light=None)


# ---- THE SABLE FLATS (R1) --------------------------------------------------------------------------------------------------
SAND = hx("#DDBF90")
SAND_SH = hx("#BE9A6C")
EARTH = hx("#B48C62")
EARTH_DK = hx("#8E6A48")
GRASS = hx("#B5BE72")
GRASS_DK = hx("#7E8E4A")
STONE_A, STONE_B, STONE_C = hx("#C77E54"), hx("#DDA470"), hx("#A8613E")
SKY2_TOP = hx("#4A84C4")
SKY2_HOR = hx("#CFDEE8")
SKY2_DUST = hx("#EADCC2")
SKY2_HAZE = hx("#C9D8E4")   # snow3: a blue distance haze for the mesas (the dust one washed them out)


def sable_h(x, y, r, a):
    if r <= FLAT_R - 35: return 0.0
    t = smooth((r - (FLAT_R - 35)) / (RIM_R - FLAT_R + 35))
    u = wav(x, y, 0.75) * 10.0   # snow3: analytic (PlusStage.GROUND.sable)
    return t ** 1.6 * 22.0 + u * t


# snow3: the Flats' ground past the floor's rim: low swells out to the mesas (PlusStage.GROUND.sable: keep in step)
def sable_hills(a):
    return 30 + 14 * math.sin(2 * a + 0.4) + 9 * math.sin(5 * a + 1.7) + 5 * math.sin(11 * a + 0.2)


def sable_ground(x, y):
    r, a = math.hypot(x, y), math.atan2(y, x)
    if r <= RIM_R: return sable_h(x, y, r, a)
    rim = sable_h(RIM_R * math.cos(a), RIM_R * math.sin(a), RIM_R, a)
    return rim + smooth((r - RIM_R) / 1000.0) * sable_hills(a)


RAIL_Y, RAIL_TOP = 560.0, 32.0   # snow3: the railway's line (Blender +Y = behind the foe, port z -560) and its level bank top


def sable_floor(name, grass):
    B = Builder()
    if grass:
        ms = B.mat(material(name + "_g", tex_grass(name + "_gt")))
    else:
        ms = B.mat(material(name + "_s", tex_sand(name + "_st")))
    mp = B.mat(material(name + "_p", tex_hardpan(name + "_pt")))
    def col(x, y, r, a, z):
        n = 0.6 * wav(x, y, 1.6) + 0.4 * math.sin(y * 0.04 + 2.0 * wav(x, y, 0.6))   # snow3: scoured / drifted streaks
        if 60 <= r <= 150:
            e = 1.0 - abs((r - 105) / 45.0)
            return mixc(EARTH_DK, EARTH, smooth(e * 1.5))
        if grass:
            c = mixc(GRASS_DK, GRASS, 0.55 + 0.4 * n)
            if r < 60: c = mixc(c, EARTH, 0.45)
            return c
        c = mixc(SAND_SH, SAND, 0.5 + 0.45 * n)
        if r < 60: c = mixc(c, EARTH, 0.3)
        return c
    polar(B, FLOOR_R, 38, sable_h, col, lambda rm: mp if ring_band(rm) else ms, uvs=1.5)
    bake_plain(B, name, light=(0.84, 0.1, 0.1))


@model
def lib_bst1_sable_floor(): sable_floor("lib_bst1_sable_floor", False)


@model
def lib_bst1_sable_grass(): sable_floor("lib_bst1_sable_grass", True)


@model
def lib_bst1_sable_dunes():
    rnd = random.Random(SEED + 4)
    B = Builder()
    mi = B.mat(material("bst1_dunes_vc"))
    B.vcol = {}
    for k in range(13):
        a = k / 13 * math.tau + rnd.uniform(-0.2, 0.2)
        r = rnd.uniform(330, 680)
        if abs(math.cos(a)) < 0.2 and r < 380: r += 90
        if math.sin(a) > 0.6 and abs(math.cos(a)) < 0.6: continue   # snow3: the railway's sightline behind the foe stays open
        c = (r * math.cos(a), r * math.sin(a), sable_h(r * math.cos(a), r * math.sin(a), r, a) - 4.0)
        s = (rnd.uniform(60, 110), rnd.uniform(22, 36), rnd.uniform(12, 26))
        faces = B.blob(c, s, 1, 1.0, SAND, mi, rnd, amp=0.2)
        ca, sa = math.cos(a + math.pi / 2), math.sin(a + math.pi / 2)
        for v in {v for f in faces for v in f.verts}:
            dx, dy = v.co.x - c[0], v.co.y - c[1]
            v.co.x, v.co.y = c[0] + dx * ca - dy * sa, c[1] + dx * sa + dy * ca
        vcol_faces(B, faces, lambda p, c=c, s=s: mixc(SAND_SH, SAND, smooth((p.z - c[2]) / (s[2] * 0.9))))
    # SANDSTONE LEDGES: low banded slabs half buried
    for k in range(6):
        a = rnd.uniform(0, math.tau)
        if abs(math.cos(a)) < 0.3: a += 0.6
        r = rnd.uniform(380, 640)
        bx, by = r * math.cos(a), r * math.sin(a)
        bz = sable_h(bx, by, r, a) - 3
        for s in range(3):
            w, d, hh = rnd.uniform(26, 48), rnd.uniform(16, 26), rnd.uniform(6, 11)
            faces = B.box((bx + rnd.uniform(-14, 14), by + rnd.uniform(-10, 10), bz + hh / 2 + s * hh * 0.7), (w * (1 - 0.22 * s), d * (1 - 0.2 * s), hh), STONE_A, mi, rot=rnd.uniform(0, math.pi))
            vcol_faces(B, faces, lambda p, bz=bz: (STONE_A, STONE_B, STONE_C)[int((p.z - bz) / 4.0) % 3])
    # snow3: the GROUND past the floor's rim (r 700 - 1,850): low swells of sand out to the mesas' feet (the rail, the water
    # tower, the wind pump and the mesa spurs stand on it)
    AP_R = [700, 770, 900, 1100, 1350, 1600, 1850]
    def az(i, a, r):
        x, y = r * math.cos(a), r * math.sin(a)
        return sable_ground(x, y) - (4.0 if i == 0 else 0.0)
    rows, _ = grid_band(B, AP_R, 48, az)
    for i, row in enumerate(rows):
        for v, a in row:
            n = 0.5 + 0.5 * wav(v.co.x, v.co.y, 0.5)
            B.vcol[v] = mixc(mixc(SAND_SH, SAND, 0.45 + 0.45 * n), SKY2_DUST, 0.04 + 0.14 * (AP_R[i] - 700) / 1150.0)
    for f in B.bm.faces:
        if f not in B.facecol: B.tag([f], SAND, mi)
    bake_plain(B, "lib_bst1_sable_dunes", light=(0.66, 0.2, 0.22))


@model
def lib_bst1_sable_rail():
    rnd = random.Random(SEED + 5)
    B = Builder()
    mi = B.mat(material("bst1_rail_vc"))
    mb = B.mat(material("bst1_rail_ballast", tex_ballast("bst1_ballast_t")))
    B.vcol = {}
    Y, X0, X1 = RAIL_Y, -1500.0, 1500.0
    # the BALLAST BANK: a trapezoid along x; its top carries the sleepers (texture), the sides plain gravel
    # snow3: the bank is LEVEL (top RAIL_TOP) and its sides run down to the GROUND (sable_ground) - it was buried in the floor's
    # slope; where the ground rises over it at the far ends the line runs into a cutting
    prof = [(Y - 34, None), (Y - 14, RAIL_TOP), (Y + 14, RAIL_TOP), (Y + 34, None)]
    bm = B.bm
    def zat(x, yy, z): return z if z is not None else sable_ground(x, yy) - 3.0
    def strip(p, q, mat, color, top):
        n = 24
        prev = None
        for i in range(n + 1):
            x = X0 + (X1 - X0) * i / n
            a = bm.verts.new((x, p[0], zat(x, p[0], p[1]))); b = bm.verts.new((x, q[0], zat(x, q[0], q[1])))
            B.vcol[a] = color; B.vcol[b] = color
            if prev:
                f = bm.faces.new([prev[0], a, b, prev[1]] if p[0] < q[0] else [prev[1], b, a, prev[0]])
                B.tag([f], color, mat)
                for l in f.loops:
                    if top: l[B.uv].uv = (l.vert.co.x / 16.0, (l.vert.co.y - (Y - 14)) / 28.0)
                    else: l[B.uv].uv = (l.vert.co.x / 32.0, l.vert.co.z / 32.0)
            prev = (a, b)
    strip(prof[0], prof[1], mb, hx("#B8A890"), False)
    strip(prof[1], prof[2], mb, (1, 1, 1, 1), True)
    strip(prof[2], prof[3], mb, hx("#B8A890"), False)
    # the two RAILS (steel, a bright running top)
    for yy in (Y - 6, Y + 6):
        faces = B.box((0, yy, RAIL_TOP + 1.4), (X1 - X0, 1.1, 1.6), hx("#5A5E64"), mi)
        vcol_faces(B, faces, lambda p: hx("#C8CCD2") if p.z > RAIL_TOP + 2.0 else hx("#5A5048"))
    # TELEGRAPH POLES on the bank's near side, wires between their crossarm ends
    tops = []
    for k in range(-10, 11):
        x = k * 150.0 + rnd.uniform(-4, 4)
        y = Y - 44
        g0 = sable_ground(x, y) - 4.0                                   # snow3: the pole on the ground, its top over the bank
        hgt = RAIL_TOP + 58 + rnd.uniform(-3, 3)
        faces = B.cyl((x, y, g0), 1.6, 1.2, hgt - g0, 5, hx("#6E5440"), mi, cap=False)
        vcol_faces(B, faces, lambda p: hx("#6E5440"))
        faces = B.box((x, y, hgt - 6), (1.4, 18, 1.4), hx("#5E4836"), mi)
        vcol_faces(B, faces, lambda p: hx("#5E4836"))
        tops.append((x, y, hgt - 5.2))
    for a, b in zip(tops, tops[1:]):
        for dy in (-7.5, 7.5):
            p, q = Vector((a[0], a[1] + dy, a[2])), Vector((b[0], b[1] + dy, b[2]))
            for u, w in ((p, q),):
                d = w - u
                faces = B.cyl((0, 0, 0), 0.32, 0.32, d.length, 3, hx("#2E2A28"), mi, cap=False)
                qrot = Vector((0, 0, 1)).rotation_difference(d.normalized())
                for v in {v for f in faces for v in f.verts}: v.co = qrot @ v.co + u
                vcol_faces(B, faces, lambda pp: hx("#2E2A28"))
    # a SIGNAL POST by the line (a semaphore arm) and a WATER TOWER beyond it
    sx, sy = -260.0, Y - 30
    s0 = min(RAIL_TOP, sable_ground(sx, sy)) - 4.0                       # snow3: on the bank's shoulder
    faces = B.cyl((sx, sy, s0), 1.4, 1.1, RAIL_TOP + 70 - s0, 6, hx("#3E3E42"), mi, cap=True)
    vcol_faces(B, faces, lambda p: hx("#3E3E42"))
    faces = B.box((sx + 9, sy, RAIL_TOP + 58), (18, 1.2, 4), hx("#B03A2E"), mi)
    vcol_faces(B, faces, lambda p: hx("#B03A2E") if abs(p.x - (sx + 12)) > 2 else hx("#F0EAE0"))
    faces = B.box((sx, sy - 1, RAIL_TOP + 62), (5, 1.8, 5), hx("#2A2A2C"), mi)
    vcol_faces(B, faces, lambda p: hx("#2A2A2C"))
    tx, ty = 330.0, Y + 110                                               # snow3: in the command shot's view, beside the line
    t0 = sable_ground(tx, ty) - 4.0
    for (dx, dy) in ((-14, -14), (14, -14), (-14, 14), (14, 14)):
        faces = B.cyl((tx + dx, ty + dy, t0), 1.6, 1.3, 70, 5, hx("#6A5038"), mi, cap=False)
        vcol_faces(B, faces, lambda p: hx("#6A5038"))
    faces = B.cyl((tx, ty, t0 + 64), 24, 24, 34, 14, hx("#8A6A48"), mi, cap=True)
    vcol_faces(B, faces, lambda p, t0=t0: hx("#9A7854") if int((p.z - t0) / 5) % 2 else hx("#7A5C3E"))
    faces = B.cyl((tx, ty, t0 + 98), 27, 3, 14, 14, hx("#5C4E46"), mi, cap=False)
    vcol_faces(B, faces, lambda p: hx("#6A5A50"))
    faces = B.cyl((tx + 22, ty - 10, t0 + 74), 1.6, 1.6, 40, 5, hx("#4A4644"), mi, cap=False, rot=(0, 0.9))
    vcol_faces(B, faces, lambda p: hx("#4A4644"))
    for f in B.bm.faces: f.smooth = True   # (shared vertices: the poles / wires / tower in < 64 KB)
    bake_plain(B, "lib_bst1_sable_rail", light=(0.66, 0.22, 0.24))


@model
def lib_bst1_sable_mesas():
    B = Builder()
    mi = B.mat(material("bst1_mesas_vc"))
    B.vcol = {}
    radii = [1750, 2000, 2350, 2600, 2900]
    seed = SEED + 6
    def h(i, a):
        if i == 0: return -8.0
        if i == 4: return 120.0
        # flat-topped mesas: a plateau where the noise is high, else low ground
        m = noise.noise(Vector((math.cos(a) * 3.6, math.sin(a) * 3.6, seed)))      # separate buttes, not one long wall
        top = 220 + 220 * abs(noise.noise(Vector((math.cos(a) * 1.6, math.sin(a) * 1.6, seed + 2))))
        if m > 0.16: return top * (0.35 if i == 1 else 1.0)                            # a talus, then a FLAT top across two rings
        return 40.0 + 60.0 * (i / 4)
    def col(i, a, z):
        band = (STONE_A, STONE_B, STONE_C, STONE_B)[int(z / 34.0) % 4]
        c = mixc(band, SAND, 0.05 if z > 60 else 0.5)
        if z > 200 and int(z / 34.0) % 4 == 2: c = mulc(c, 0.82)              # a dark band of harder rock
        hz = [0.06, 0.1, 0.15, 0.2, 0.26][i]                       # snow3: clearer air (was 0.16-0.46: the Flats read hazy)
        return mixc(c, SKY2_HAZE, hz)
    ridge_band(B, radii, 88, h, col, mi, seed, flat=True)
    bake_plain(B, "lib_bst1_sable_mesas", light=(0.74, 0.12, 0.3))


@model
def lib_bst1_sable_sky():
    # snow3: a CLEAR sky - the blue reached only high up (the battle camera sees the low band: it read hazy); rows packed near
    # the horizon so the gradient is clean, and real FAIR-WEATHER CLOUDS (lumpy cumulus cards facing the middle, white tops,
    # blue-grey flat bases) instead of vertex-colour smudges
    B = Builder()
    mi = B.mat(material("bst1_sky2_vc"))
    B.vcol = {}
    bm = B.bm
    R, segs = 3400, 40
    stops = [(-0.12, hx("#E2D6C0")), (0.0, hx("#D9E5EE")), (0.025, hx("#BCD6EC")), (0.06, hx("#9CC4E8")), (0.11, hx("#80B2E2")),
             (0.18, hx("#68A0D8")), (0.28, hx("#5690CE")), (0.42, hx("#4A84C6")), (0.62, hx("#4079BE")), (0.9, hx("#3A72B8")), (1.25, hx("#376EB4"))]
    rows = []
    for el, c in stops:
        row = []
        for j in range(segs):
            az = j / segs * math.tau
            v = bm.verts.new((R * math.cos(el) * math.cos(az), R * math.cos(el) * math.sin(az), R * math.sin(el)))
            B.vcol[v] = c
            row.append(v)
        rows.append(row)
    top = bm.verts.new((0, 0, R)); B.vcol[top] = hx("#356BB0")
    for i in range(len(rows) - 1):
        for j in range(segs):
            j2 = (j + 1) % segs
            f = bm.faces.new([rows[i][j], rows[i][j2], rows[i + 1][j2], rows[i + 1][j]]); B.tag([f], (1, 1, 1, 1), mi); f.smooth = True
    for j in range(segs):
        f = bm.faces.new([rows[-1][j], rows[-1][(j + 1) % segs], top]); B.tag([f], (1, 1, 1, 1), mi); f.smooth = True
    # the CLOUDS
    rnd = random.Random(SEED + 11)
    N = 10
    for k in range(13):
        az = k / 13 * math.tau + rnd.uniform(-0.15, 0.15)
        el = rnd.uniform(0.05, 0.2)
        w, h = rnd.uniform(380, 760), rnd.uniform(110, 210)
        Rc = 3150.0
        cx, cy, cz = Rc * math.cos(el) * math.cos(az), Rc * math.cos(el) * math.sin(az), Rc * math.sin(el)
        rx, ry = -math.sin(az), math.cos(az)
        lobes = [(rnd.uniform(0.15, 0.85), rnd.uniform(0.5, 1.0), rnd.uniform(0.12, 0.22)) for _ in range(4)]
        def top_h(t):
            b = 0.25 * math.sin(math.pi * t) ** 0.6
            for (c0, hh, wd) in lobes: b = max(b, hh * math.sqrt(max(0.0, 1 - ((t - c0) / wd) ** 2)))
            return b
        ring = []
        for q in range(N + 1):
            t = q / N
            x = (t - 0.5) * w
            base = -h * 0.06 * math.sin(math.pi * t)
            pts = [(base, hx("#C8D4E2")), (base + h * 0.35 * top_h(t), hx("#EEF2F6")), (base + h * top_h(t) + 0.01, hx("#FFFFFF"))]
            col = []
            for (zz, c) in pts:
                v = bm.verts.new((cx + rx * x, cy + ry * x, cz + zz)); B.vcol[v] = c; col.append(v)
            ring.append(col)
        for q in range(N):
            for s in range(2):
                f = bm.faces.new([ring[q][s], ring[q + 1][s], ring[q + 1][s + 1], ring[q][s + 1]])
                B.tag([f], (1, 1, 1, 1), mi); f.smooth = True
    bake_plain(B, "lib_bst1_sable_sky", light=None)


# snow3: ROCKS AND SCRUB NEAR THE RING (r 165-360): banded sandstone boulders, pebble clusters, dry grass tufts; the battle
# axis' middle kept clear (|cos a| > 0.35 inside r 300), all low (under ~13 u) so no battle camera is blocked
@model
def lib_bst1_sable_rocks():
    rnd = random.Random(SEED + 12)
    B = Builder()
    mi = B.mat(material("bst1_rocks_vc"))
    B.vcol = {}
    def spot(rmin, rmax):
        while True:
            a = rnd.uniform(0, math.tau)
            r = rnd.uniform(rmin, rmax)
            if r > 300 or abs(math.cos(a)) > 0.35: return r * math.cos(a), r * math.sin(a)
    for k in range(6):                                                 # boulders
        x, y = spot(180, 360)
        s = rnd.uniform(7, 12)
        z0 = sable_ground(x, y) - s * 0.35
        faces = B.blob((x, y, z0), (s * 1.3, s, s * 0.8), 2, 1.0, STONE_A, mi, rnd, amp=0.28)
        vcol_faces(B, faces, lambda p, z0=z0: (STONE_B, STONE_A, STONE_C, STONE_A)[int((p.z - z0) / 2.6) % 4])
    for k in range(6):                                                 # pebble clusters (snow3 h1: trimmed for the budget)
        x0, y0 = spot(165, 340)
        for q in range(2):
            x, y = x0 + rnd.uniform(-9, 9), y0 + rnd.uniform(-9, 9)
            s = rnd.uniform(1.6, 3.4)
            faces = B.blob((x, y, sable_ground(x, y) - s * 0.4), (s * 1.2, s, s * 0.7), 1, 1.0, STONE_B, mi, rnd, amp=0.2)
            c = mixc(STONE_C, STONE_B, rnd.random())
            vcol_faces(B, faces, lambda p, c=c: c)
    for k in range(8):                                                 # dry grass tufts
        x0, y0 = spot(170, 360)
        g = sable_ground(x0, y0) - 0.5
        for q in range(4):
            ang = q / 4 * math.tau + rnd.uniform(-0.3, 0.3)
            ln = rnd.uniform(5, 9)
            faces = B.cyl((x0, y0, g), 0.6, 0.15, ln, 3, GRASS, mi, cap=False, rot=(math.cos(ang) * 0.45, math.sin(ang) * 0.45))
            vcol_faces(B, faces, lambda p, g=g, ln=ln: mixc(hx("#8E7A48"), hx("#D8C890"), smooth((p.z - g) / ln)))
    bake_plain(B, "lib_bst1_sable_rocks", light=(0.62, 0.2, 0.3))


# ---- run ---
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_snow1.py", "seed": SEED,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_snow1_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
