# COLOSSEUM+ asset library (ENEMY CAMP round 1, 2026-12-22): ORIGINAL pieces for the RUSTFANG RING's poacher camps on the open
# roads (COLOSSEUM_PLUS.md 47) - built headless from code (no disc data, no reference image; seeded):
#   * lib_camp1_watchtower      a timber lookout tower: four splayed legs, X-braces, a ladder, a railed platform under a
#                               peaked canvas roof, the alarm bell, a rust-red pennant
#   * lib_camp1_palisade        a 48 u run of sharpened, lashed logs of uneven height on two back rails
#   * lib_camp1_gate            the camp gate: two tall posts, a lintel with the RING's iron fang plate, both leaves swung in
#   * lib_camp1_banner          the RING's banner: a pole and crossbar, a rust-red cloth with the black fang mark, base stones
#   * lib_camp1_tent            a poachers' ridge tent with a front awning on poles, guy ropes, crates under the awning
#   * lib_camp1_cargo           transport crates with air holes, strapped, a coiled net on top
#   * lib_camp1_rack            a gear rack: capture poles, nets and ropes hung on a timber frame
#   * lib_camp1_cage_wood       a lashed timber PEN (straw floor), its door roped shut
#   * lib_camp1_cage_wood_done  the pen broken open: poles snapped / charred, splinters, the rope on the ground
#   * lib_camp1_cage_iron       an IRON CAGE on a plank skid: riveted frame, bars, a heavy padlock
#   * lib_camp1_cage_iron_done  the cage burst: the door torn off, bars bent out
#   * lib_camp1_cage_energy     an ENERGY LOCK: a steel base, four emitter posts with lit coils, glowing field bars, a panel
#   * lib_camp1_cage_energy_done the lock overloaded: coils burnt dark, one post toppled, the panel scorched
#   * lib_camp1_cage_ice        an ICE SEAL: ice columns frozen round a stone plinth, a frozen chain, frost
#   * lib_camp1_cage_ice_done   the seal melted: a meltwater puddle, broken ice shards, the slack chain
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y (faces the camera at f 0).
# Run: blender -b --factory-startup --python make_library_models_camp1.py -- <outdir> [name,...]; then pack_glb.py.
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])
MODELS.clear()
SEEDC = 4701

LOG, LOG_DK, LOG_LT = hx("#7C5C3E"), hx("#523C28"), hx("#A07C56")
BARK = hx("#5E4430")
CHAR = hx("#2E2622")
ROPE = hx("#BFA674")
CANVAS, CANVAS_DK = hx("#B8A47E"), hx("#8C7A5A")
RUST, RUST_DK = hx("#9A4A2A"), hx("#5E2E1C")
IRON, IRON_DK, IRON_LT = hx("#55585E"), hx("#33363A"), hx("#80848A")
FANG = hx("#1E1B1A")
STRAW = hx("#C9AE62")
STONE, STONE_DK = hx("#9C9284"), hx("#6E665C")
STEEL, STEEL_DK = hx("#7E8890"), hx("#4C545A")
COIL, COIL_HOT = hx("#3AA6C8"), hx("#B8F4FF")
FIELDGLOW = hx("#8FE6FF")
PANEL = hx("#3E4A44")
LAMP_R, LAMP_G = hx("#D84030"), hx("#50D060")
ICE, ICE_DK, ICE_HI = hx("#A8D4EA"), hx("#6EA2C4"), hx("#E8F6FF")
WATER = hx("#5C8EA6")
NET = hx("#6E6A50")
CRATE, CRATE_DK = hx("#9C7650"), hx("#6A4E34")
BELL = hx("#B08A3A")


def bar(B, a, b, w, color, mi, h=None, uvmode="side"):
    a, b = Vector(a), Vector(b)
    d = b - a
    L = d.length
    if L < 1e-4: return []
    faces = B.box((0, 0, 0), (w, h or w, L), color, mi, uvmode=uvmode)
    q = Vector((0, 0, 1)).rotation_difference(d.normalized())
    mid = (a + b) / 2
    for v in {v for f in faces for v in f.verts}:
        v.co = q @ v.co + mid
    return faces


def log_(B, a, b, r, color, mi, seg=6, point=False):
    """a round log from a to b (radius r), optionally sharpened at b"""
    a, b = Vector(a), Vector(b)
    d = b - a
    L = d.length
    if L < 1e-4: return []
    tip = min(L * 0.25, r * 2.2) if point else 0
    faces = B.cyl((0, 0, 0), r, r, L - tip, seg, color, mi)
    if point:
        faces += B.cyl((0, 0, L - tip), r, 0.15, tip, seg, LOG_LT, mi)
    q = Vector((0, 0, 1)).rotation_difference(d.normalized())
    for v in {v for f in faces for v in f.verts}:
        v.co = q @ v.co + a
    return faces


# ---- textures (original, painted here) --------------------------------------------------------------------------------
def wood_tex(name, seed):
    return tex_speckle(name, LOG, LOG_DK, LOG_LT, seed=seed)


def banner_tex(name):
    """the RING's banner: rust red cloth, a black fang mark (two curved teeth) and a frayed hem"""
    rnd = random.Random(SEEDC + 77)
    w = h = 64
    img = bpy.data.images.new(name, w, h, alpha=False)
    px = [0.0] * (w * h * 4)
    for y in range(h):
        for x in range(w):
            u, v = (x + 0.5) / w, (y + 0.5) / h
            c = list(RUST[:3])
            n = 0.9 + 0.1 * noise.noise(Vector((x * 0.11, y * 0.11, 3.0))) + 0.04 * (rnd.random() - 0.5)
            # two fangs: curved tapering wedges
            for cx in (0.38, 0.62):
                t = (0.78 - v) / 0.5
                if 0 <= t <= 1:
                    half = 0.085 * (1 - t) + 0.006
                    bend = 0.05 * t * t * (1 if cx < 0.5 else -1)
                    if abs(u - (cx + bend)) < half: c = list(FANG[:3])
            if v > 0.86 or v < 0.06: c = [k * 0.75 for k in RUST_DK[:3]]  # hem bands
            i = (y * w + x) * 4
            px[i], px[i + 1], px[i + 2], px[i + 3] = c[0] * n, c[1] * n, c[2] * n, 1.0
    img.pixels = px
    img.pack()
    return img


# ---- the pieces -------------------------------------------------------------------------------------------------------
@model
def lib_camp1_watchtower():
    rnd = random.Random(SEEDC + 1)
    wt = wood_tex("camp1_tower_wood", 11)
    cv = tex_canvas("camp1_tower_canvas", CANVAS, CANVAS_DK, seed=12)
    B = Builder(); mw = B.mat(material("camp1_tower_wood", wt)); mc = B.mat(material("camp1_tower_canvas", cv)); mi = B.mat(material("camp1_tower_vc"))
    H, base, top = 34.0, 9.0, 6.0
    legs = []
    for sx in (-1, 1):
        for sy in (-1, 1):
            a, b = (sx * base, sy * base, 0), (sx * top, sy * top, H + 2)
            legs.append((a, b))
            log_(B, a, b, 1.3, (1, 1, 1, 1), mw, seg=5)
    # X-braces on every side, two tiers
    for tier in (1,):
        z0, z1 = 4, 30
        def at(sx, sy, z):
            k = z / (H + 2)
            r = base + (top - base) * k
            return (sx * r, sy * r, z)
        for (s1, s2) in (((-1, -1), (1, -1)), ((1, -1), (1, 1)), ((1, 1), (-1, 1)), ((-1, 1), (-1, -1))):
            bar(B, at(s1[0], s1[1], z0), at(s2[0], s2[1], z1), 0.7, LOG_DK, mi)
            bar(B, at(s2[0], s2[1], z0), at(s1[0], s1[1], z1), 0.7, LOG_DK, mi)
    # the platform: plank deck, joists, a railing
    B.box((0, 0, H), (17, 17, 1.2), LOG_LT, mi, uvmode="top")
    for k in range(-2, 2):
        B.box((k * 4.2 + 2.1, 0, H + 0.7), (3.8, 16.4, 0.3), (LOG, LOG_LT)[k % 2], mi)
    for sx in (-1, 1):
        for sy in (-1, 1):
            log_(B, (sx * 8, sy * 8, H), (sx * 8, sy * 8, H + 14), 0.7, (1, 1, 1, 1), mw, seg=4)
    for side in range(4):
        for z in (H + 4, H + 7.5):
            if side == 0: a, b = (-8, -8, z), (8, -8, z)
            elif side == 1: a, b = (8, -8, z), (8, 8, z)
            elif side == 2: a, b = (8, 8, z), (-8, 8, z)
            else: a, b = (-8, 8, z), (-8, -8, z)
            if side == 0 and z == H + 4: continue  # the ladder's gap at the front
            bar(B, a, b, 0.6, LOG_DK, mi)
    # the peaked canvas roof
    rz = H + 14
    B.quad([(-10, -10, rz), (10, -10, rz), (0, 0, rz + 7)], (1, 1, 1, 1), mc)
    B.quad([(10, -10, rz), (10, 10, rz), (0, 0, rz + 7)], (0.92, 0.92, 0.92, 1), mc)
    B.quad([(10, 10, rz), (-10, 10, rz), (0, 0, rz + 7)], (0.85, 0.85, 0.85, 1), mc)
    B.quad([(-10, 10, rz), (-10, -10, rz), (0, 0, rz + 7)], (0.92, 0.92, 0.92, 1), mc)
    B.quad([(-10, -10, rz - 0.2), (0, 0, rz + 6.8), (10, -10, rz - 0.2)], CANVAS_DK, mi)  # (the roof's underside)
    B.quad([(10, -10, rz - 0.2), (0, 0, rz + 6.8), (10, 10, rz - 0.2)], CANVAS_DK, mi)
    B.quad([(10, 10, rz - 0.2), (0, 0, rz + 6.8), (-10, 10, rz - 0.2)], CANVAS_DK, mi)
    B.quad([(-10, 10, rz - 0.2), (0, 0, rz + 6.8), (-10, -10, rz - 0.2)], CANVAS_DK, mi)
    # the alarm bell under the roof, its pull rope
    B.cyl((3, 3, rz - 5), 1.8, 1.1, 3, 10, BELL, mi)
    bar(B, (3, 3, rz - 2), (3, 3, rz), 0.3, IRON_DK, mi)
    bar(B, (3, 3, rz - 5), (2, 2, H + 2), 0.2, ROPE, mi)
    # the ladder up the front
    for s in (-1, 1):
        bar(B, (s * 2.4, -base - 3, 0), (s * 2.4, -top - 0.6, H + 1), 0.6, LOG_LT, mi)
    for k in range(1, 9):
        t = k / 9
        y = (-base - 3) + ((-top - 0.6) - (-base - 3)) * t
        bar(B, (-2.4, y, t * (H + 1)), (2.4, y, t * (H + 1)), 0.4, LOG_DK, mi)
    # the pennant on the roof's peak
    bar(B, (0, 0, rz + 6), (0, 0, rz + 14), 0.35, IRON_DK, mi)
    B.quad([(0, 0, rz + 13.6), (7, -0.8, rz + 12.2), (0, 0, rz + 10.8)], RUST, mi)
    B.quad([(0, 0, rz + 10.8), (7, -0.8, rz + 12.2), (0, 0, rz + 13.6)], RUST_DK, mi)
    # sandbags / stones round the feet
    for sx in (-1, 1):
        for sy in (-1, 1):
            B.blob((sx * base, sy * base, 0), (2.4, 2.4, 1.2), 0, 1.0, STONE_DK, mi, rnd, amp=0.2)
    B.finish("lib_camp1_watchtower", ao=0.4)


@model
def lib_camp1_palisade():
    rnd = random.Random(SEEDC + 2)
    wt = wood_tex("camp1_pal_wood", 21)
    B = Builder(); mw = B.mat(material("camp1_pal_wood", wt)); mi = B.mat(material("camp1_pal_vc"))
    W = 48.0
    n = 13
    for k in range(n):
        x = -W / 2 + (k + 0.5) * W / n + rnd.uniform(-0.4, 0.4)
        h = rnd.uniform(20, 26)
        lean = rnd.uniform(-0.6, 0.6)
        col = (1, 1, 1, 1) if k % 3 else (0.86, 0.84, 0.8, 1)
        log_(B, (x, 0, -1), (x + lean * 0.3, lean * 0.2, h), 1.75, col, mw, seg=6, point=True)
    for z in (6, 15):
        bar(B, (-W / 2, 2.4, z), (W / 2, 2.4, z), 1.4, LOG_DK, mi, h=1.2)
        for k in range(0, n, 2):  # lashings
            x = -W / 2 + (k + 0.5) * W / n
            B.box((x, 0.2, z), (3.8, 4.6, 0.8), ROPE, mi)
    for s in (-1, 1):  # props behind
        bar(B, (s * (W / 2 - 4), 2.6, 16), (s * (W / 2 - 6), 12, 0), 1.0, LOG_DK, mi)
    B.blob((0, 0, -0.4), (W * 0.52, 3.4, 1.0), 1, 1.0, hx("#8C7A5E"), mi, rnd, amp=0.15)  # the earth bank at the foot
    B.finish("lib_camp1_palisade", ao=0.45)


@model
def lib_camp1_gate():
    rnd = random.Random(SEEDC + 3)
    wt = wood_tex("camp1_gate_wood", 31)
    rs = tex_rust("camp1_gate_rust", RUST_DK, RUST, seed=32)
    B = Builder(); mw = B.mat(material("camp1_gate_wood", wt)); mr = B.mat(material("camp1_gate_rust", rs)); mi = B.mat(material("camp1_gate_vc"))
    O = 19.0  # half the opening
    for s in (-1, 1):
        log_(B, (s * O, 0, -1), (s * O, 0, 34), 2.6, (1, 1, 1, 1), mw, seg=8, point=True)
        log_(B, (s * (O + 5), 0.6, -1), (s * (O + 5), 0.6, 27), 1.9, (0.9, 0.9, 0.9, 1), mw, seg=6, point=True)
        B.blob((s * O, -1, 0), (4, 4, 1.4), 0, 1.0, STONE_DK, mi, rnd, amp=0.2)
    log_(B, (-O - 4, 0, 30), (O + 4, 0, 30), 1.8, (0.95, 0.95, 0.95, 1), mw, seg=6)
    bar(B, (-O, -1.2, 25), (O, -1.2, 25), 1.0, LOG_DK, mi, h=0.8)
    # the RING's fang plate on the lintel
    B.box((0, -2.6, 30), (12, 0.8, 8), (1, 1, 1, 1), mr)
    for s in (-1, 1):
        B.cyl((s * 2.2, -3.2, 31.2), 1.4, 0.15, 6.0, 6, FANG, mi, rot=(math.pi, 0))
    for s in (-1, 1):
        for z in (27, 33):
            B.cyl((s * 5.2, -3.1, z), 0.5, 0.5, 0.6, 6, IRON_LT, mi, rot=(math.pi / 2, 0))
    # both leaves swung in (open), plank leaves on a Z brace
    for s in (-1, 1):
        hx0 = s * (O - 1)
        ang = s * 1.15
        L = O - 1.5
        def P(u, z):
            return (hx0 - s * u * math.cos(ang), u * math.sin(abs(ang)), z)
        for k in range(5):
            u0, u1 = k * L / 5, (k + 1) * L / 5 - 0.3
            a, b, c, d = P(u0, 1), P(u1, 1), P(u1, 22), P(u0, 22)
            B.quad([a, b, c, d], (LOG, LOG_LT)[k % 2], mi)
            B.quad([d, c, b, a], LOG_DK, mi)
        bar(B, P(0.5, 4), P(L - 0.5, 4), 0.9, LOG_DK, mi)
        bar(B, P(0.5, 18), P(L - 0.5, 18), 0.9, LOG_DK, mi)
        bar(B, P(0.5, 4), P(L - 0.5, 18), 0.8, LOG_DK, mi)
    B.finish("lib_camp1_gate", ao=0.42)


@model
def lib_camp1_banner():
    rnd = random.Random(SEEDC + 4)
    bt = banner_tex("camp1_banner_cloth")
    B = Builder(); mb = B.mat(material("camp1_banner_cloth", bt)); mi = B.mat(material("camp1_banner_vc"))
    log_(B, (0, 0, -1), (0, 0, 38), 0.9, LOG_DK, mi, seg=6)
    bar(B, (-7, 0, 35), (7, 0, 35), 0.7, LOG_DK, mi)
    B.cyl((0, 0, 38), 1.2, 0.2, 2.4, 6, IRON_DK, mi)
    for k in range(5):
        a = k / 5 * math.tau
        B.blob((math.cos(a) * 2.6, math.sin(a) * 2.6, 0), (1.8, 1.6, 1.2), 0, 1.0, (STONE, STONE_DK)[k % 2], mi, rnd, amp=0.25)
    for s_ in (-1, 1):
        B.box((s_ * 5.8, -0.3, 34.6), (1.0, 1.0, 1.0), ROPE, mi)   # the cloth's lashings on the crossbar
    B.finish("lib_camp1_banner", ao=0.35)


@model
def lib_camp1_banner_cloth():  # camp2: the banner's cloth alone (top at y 34.4; EnemyCamp sways it in the wind)
    bt = banner_tex("camp1_banner_cloth2")
    B = Builder(); mb = B.mat(material("camp1_banner_cloth2", bt))
    cols, rows = 4, 6
    pts = {}
    for j in range(rows + 1):
        for i in range(cols + 1):
            u, v = i / cols, j / rows
            x = -6.4 + 12.8 * u
            z = 34.4 - 22 * v - (2.2 * v if i in (0, cols) else 0) + (3.0 * v * v if i == cols // 2 else 0)
            y = -0.4 - 1.2 * math.sin(v * math.pi) * (0.6 + 0.4 * math.sin(u * 5))
            pts[(i, j)] = (x, y, z)
    for j in range(rows):
        for i in range(cols):
            a, b, c, d = pts[(i, j)], pts[(i + 1, j)], pts[(i + 1, j + 1)], pts[(i, j + 1)]
            uv = [(i / cols, 1 - j / rows), ((i + 1) / cols, 1 - j / rows), ((i + 1) / cols, 1 - (j + 1) / rows), (i / cols, 1 - (j + 1) / rows)]
            B.quad([d, c, b, a], (1, 1, 1, 1), mb, uvs=list(reversed(uv)))
            B.quad([a, b, c, d], (0.7, 0.7, 0.7, 1), mb, uvs=uv)
    B.finish("lib_camp1_banner_cloth", ao=0.2)


@model
def lib_camp1_tent():
    rnd = random.Random(SEEDC + 5)
    cv = tex_canvas("camp1_tent_canvas", hx("#A89470"), hx("#7C6A4C"), seed=51)
    B = Builder(); mc = B.mat(material("camp1_tent_canvas", cv)); mi = B.mat(material("camp1_tent_vc"))
    L, W, H = 34.0, 22.0, 17.0
    y0, y1 = -L / 2, L / 2
    # the ridge tent: two sloped sides, gable ends (the front one with an open flap)
    B.quad([(-W / 2, y0, 0), (-W / 2, y1, 0), (0, y1, H), (0, y0, H)], (1, 1, 1, 1), mc)
    B.quad([(W / 2, y1, 0), (W / 2, y0, 0), (0, y0, H), (0, y1, H)], (0.86, 0.86, 0.86, 1), mc)
    B.quad([(0, y0, H), (-W / 2, y0, 0), (-W / 2, y1, 0), (0, y1, H)], CANVAS_DK, mi)  # (the inside)
    B.quad([(0, y1, H), (W / 2, y1, 0), (W / 2, y0, 0), (0, y0, H)], CANVAS_DK, mi)
    B.quad([(-W / 2, y1, 0), (W / 2, y1, 0), (0, y1, H)], (0.9, 0.9, 0.9, 1), mc)
    B.quad([(0, y1, H), (W / 2, y1, 0), (-W / 2, y1, 0)], CANVAS_DK, mi)
    B.quad([(-W / 2, y0, 0), (-2.5, y0, 0), (-1.2, y0, H * 0.86), (0, y0, H)], (0.95, 0.95, 0.95, 1), mc)
    B.quad([(2.5, y0, 0), (W / 2, y0, 0), (0, y0, H), (1.2, y0, H * 0.86)], (0.95, 0.95, 0.95, 1), mc)
    B.quad([(-2.5, y0, 0), (-W / 2 + 2, y0 - 4, 0.5), (-1.2, y0, H * 0.86)], CANVAS_DK, mi)  # the flap tied back
    B.quad([(-2.6, y0 + 0.3, 0.1), (2.6, y0 + 0.3, 0.1), (0, y0 + 0.3, H * 0.84)], hx("#2C2620"), mi)  # the dark doorway
    log_(B, (0, y0 - 0.5, 0), (0, y0 - 0.5, H + 2), 0.6, LOG_DK, mi, seg=5)
    log_(B, (0, y1 + 0.5, 0), (0, y1 + 0.5, H + 2), 0.6, LOG_DK, mi, seg=5)
    bar(B, (0, y0 - 0.5, H + 0.4), (0, y1 + 0.5, H + 0.4), 0.6, LOG_DK, mi)
    # the front awning on two poles
    aw = -12.0
    for s in (-1, 1):
        log_(B, (s * 9, y0 + aw, 0), (s * 9, y0 + aw, 11), 0.5, LOG, mi, seg=5)
        bar(B, (s * 9, y0 + aw, 11), (s * 14, y0 + aw - 5, 0), 0.15, ROPE, mi)
    B.quad([(-9.5, y0 + aw, 11), (9.5, y0 + aw, 11), (6, y0, H * 0.72), (-6, y0, H * 0.72)], (1, 1, 1, 1), mc)
    B.quad([(-6, y0, H * 0.72 - 0.2), (6, y0, H * 0.72 - 0.2), (9.5, y0 + aw, 10.8), (-9.5, y0 + aw, 10.8)], CANVAS_DK, mi)
    # guy ropes and pegs
    for s in (-1, 1):
        for y in (y0 + 4, y1 - 4):
            bar(B, (s * W * 0.3, y, H * 0.42), (s * (W / 2 + 7), y, 0), 0.15, ROPE, mi)
            B.box((s * (W / 2 + 7), y, 0.6), (0.6, 0.6, 1.6), LOG_DK, mi)
    # crates and a bedroll under the awning
    B.box((-6.5, y0 - 6, 2.4), (5, 5, 4.8), CRATE, mi, bevel=0.2)
    B.box((-6.5, y0 - 6, 5.4), (4.8, 4.8, 0.3), CRATE_DK, mi)
    B.cyl((5, y0 - 5, 1.1), 1.2, 1.2, 7, 8, hx("#6E5E46"), mi, rot=(0, math.pi / 2))
    B.finish("lib_camp1_tent", ao=0.4)


@model
def lib_camp1_cargo():
    rnd = random.Random(SEEDC + 6)
    wt = tex_speckle("camp1_crate_wood", CRATE, CRATE_DK, hx("#B8925E"), seed=61)
    B = Builder(); mw = B.mat(material("camp1_crate_wood", wt)); mi = B.mat(material("camp1_cargo_vc"))
    spots = [(-7, 0, 0, 12, 10, 10, 0.05), (6, 1, 0, 11, 10, 9, -0.12), (-1, 0.5, 10, 10, 9, 8, 0.2)]
    for (x, y, z, w, d, h, r) in spots:
        B.box((x, y, z + h / 2), (w, d, h), (1, 1, 1, 1), mw, bevel=0.25, rot=r)
        for k in (-1, 1):  # straps
            B.box((x + k * w * 0.28, y, z + h / 2), (1.0, d + 0.3, h + 0.3), RUST_DK, mi, rot=r)
        for k in range(3):  # air holes (the crates hold POKeMON)
            cx = x - w * 0.25 + k * w * 0.25
            B.cyl((cx * math.cos(r) - 0 * math.sin(r), y - d / 2 - 0.05, z + h * 0.62), 0.8, 0.8, 0.2, 8, FANG, mi, rot=(math.pi / 2, 0))
    B.blob((-1, 0.5, 18.6), (5, 4, 1.6), 1, 1.0, NET, mi, rnd, amp=0.35)
    B.finish("lib_camp1_cargo", ao=0.45)


@model
def lib_camp1_rack():
    rnd = random.Random(SEEDC + 7)
    B = Builder(); mi = B.mat(material("camp1_rack_vc"))
    for s in (-1, 1):
        log_(B, (s * 12, 0, 0), (s * 12, 0, 20), 0.8, LOG_DK, mi, seg=6)
        bar(B, (s * 12, 0, 0), (s * 12, 5, 0), 1.0, LOG_DK, mi)
    log_(B, (-13, 0, 18), (13, 0, 18), 0.6, LOG, mi, seg=6)
    log_(B, (-13, 0, 10), (13, 0, 10), 0.5, LOG, mi, seg=6)
    # capture poles leaning on it, loops at their tips
    for k in range(3):
        x = -8 + k * 5
        bar(B, (x, 3.4, 0), (x + 1.2, -0.6, 22), 0.6, IRON_LT, mi)
        B.cyl((x + 1.3, -1.0, 22.4), 1.6, 1.6, 0.3, 8, ROPE, mi, rot=(math.pi / 2, 0))
    # nets hung over the top rail, coiled ropes on pegs
    B.blob((6, -0.6, 13), (4.5, 1.0, 5.5), 1, 1.0, NET, mi, rnd, amp=0.3, flat_bottom=False)
    B.blob((-2, -0.6, 14), (3, 0.9, 4), 1, 1.0, NET, mi, rnd, amp=0.3, flat_bottom=False)
    for x in (-10, 10):
        B.cyl((x, -1.2, 7), 2.0, 2.0, 1.0, 10, ROPE, mi, rot=(math.pi / 2, 0))
    B.finish("lib_camp1_rack", ao=0.4)


# ---- the cages (a POKeMON stands inside: every side keeps gaps so it is seen; the opening / front at -Y) -----------------
CW, CD, CH = 30.0, 26.0, 22.0


@model
def lib_camp1_cage_wood():
    rnd = random.Random(SEEDC + 11)
    wt = wood_tex("camp1_pen_wood", 111)
    B = Builder(); mw = B.mat(material("camp1_pen_wood", wt)); mi = B.mat(material("camp1_pen_vc"))
    hw, hd = CW / 2, CD / 2
    for (x, y) in ((-hw, -hd), (hw, -hd), (hw, hd), (-hw, hd)):
        log_(B, (x, y, -1), (x, y, CH + 2), 1.5, (1, 1, 1, 1), mw, seg=6, point=True)
    # upright poles on each side, gaps between
    def side(a, b, n):
        for k in range(1, n):
            t = k / n
            x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
            log_(B, (x, y, 0), (x + rnd.uniform(-0.3, 0.3), y, CH - rnd.uniform(0, 1.5)), 0.9, (0.94, 0.94, 0.94, 1), mw, seg=4)
    side((-hw, -hd), (hw, -hd), 6); side((hw, -hd), (hw, hd), 4); side((hw, hd), (-hw, hd), 6); side((-hw, hd), (-hw, -hd), 4)
    # rails, the roof grid, rope lashings
    for z in (3, CH - 2):
        for (a, b) in (((-hw, -hd), (hw, -hd)), ((hw, -hd), (hw, hd)), ((hw, hd), (-hw, hd)), ((-hw, hd), (-hw, -hd))):
            log_(B, (a[0], a[1], z), (b[0], b[1], z), 0.9, LOG_DK, mi, seg=5)
    for k in range(-2, 3):
        log_(B, (k * hw / 2.5, -hd, CH), (k * hw / 2.5, hd, CH), 0.7, LOG, mi, seg=5)
    for (x, y) in ((-hw, -hd), (hw, -hd), (hw, hd), (-hw, hd)):
        for z in (3, CH - 2):
            B.box((x, y, z), (3.6, 3.6, 1.0), ROPE, mi)
    # the door roped shut (front, centre), a knot and a hanging tag
    B.box((0, -hd - 0.6, 11), (2.8, 1.2, 4), ROPE, mi)
    bar(B, (0.6, -hd - 1.2, 9), (1.6, -hd - 1.6, 4.5), 0.25, ROPE, mi)
    B.box((1.6, -hd - 1.7, 4.2), (2.4, 0.2, 1.8), CANVAS, mi)
    # the straw floor
    B.blob((0, 0, 0), (hw - 1.5, hd - 1.5, 0.8), 1, 1.0, STRAW, mi, rnd, amp=0.3)
    B.box((-hw + 4, hd - 4, 1.2), (5, 3, 2.2), hx("#6C5A44"), mi)  # a water trough
    B.finish("lib_camp1_cage_wood", ao=0.4)


@model
def lib_camp1_cage_wood_done():
    rnd = random.Random(SEEDC + 12)
    wt = wood_tex("camp1_pen_wood_b", 112)
    B = Builder(); mw = B.mat(material("camp1_pen_wood_b", wt)); mi = B.mat(material("camp1_pen_b_vc"))
    hw, hd = CW / 2, CD / 2
    # the corner posts stand, snapped short and blackened at the front
    for (x, y, h, ch) in ((-hw, -hd, 7, True), (hw, -hd, 9, True), (hw, hd, CH, False), (-hw, hd, CH - 3, False)):
        log_(B, (x, y, -1), (x, y, h), 1.5, CHAR if ch else (1, 1, 1, 1), mi if ch else mw, seg=6)
    # the back wall still up, the sides half gone, the front scattered on the ground
    for k in range(1, 6):
        t = k / 6
        log_(B, (-hw + CW * t, hd, 0), (-hw + CW * t, hd, CH - 2 - 4 * (k % 2)), 0.85, (0.94, 0.94, 0.94, 1), mw, seg=5)
    for k in range(1, 4):
        y = -hd + CD * k / 5
        log_(B, (hw, y, 0), (hw, y, 6 + k * 3), 0.85, CHAR, mi, seg=5)
    for k in range(9):
        a = rnd.uniform(-0.9, 0.9)
        x0, y0 = rnd.uniform(-hw - 6, hw + 6), -hd - rnd.uniform(2, 14)
        L = rnd.uniform(8, 18)
        log_(B, (x0, y0, 0.8), (x0 + math.sin(a) * L, y0 - math.cos(a) * L * 0.4, 0.8 + rnd.uniform(0, 1.2)), 0.8, (CHAR if k % 3 == 0 else (0.9, 0.9, 0.9, 1)), mi if k % 3 == 0 else mw, seg=5)
    for k in range(14):  # splinters
        x, y = rnd.uniform(-hw - 8, hw + 8), -hd - rnd.uniform(0, 12)
        bar(B, (x, y, 0.3), (x + rnd.uniform(-2, 2), y + rnd.uniform(-1, 1), 0.3), 0.35, LOG_LT, mi, h=0.2)
    log_(B, (-hw, hd, CH - 2), (hw, hd, CH - 2), 0.9, LOG_DK, mi, seg=5)
    bar(B, (-3, -hd - 5, 0.3), (4, -hd - 3, 0.3), 0.3, ROPE, mi)
    B.blob((0, 0, 0), (hw - 1.5, hd - 1.5, 0.7), 1, 1.0, STRAW, mi, rnd, amp=0.35)
    B.blob((-4, -hd - 4, 0), (7, 4, 0.4), 1, 1.0, CHAR, mi, rnd, amp=0.3)  # the scorch on the ground
    B.finish("lib_camp1_cage_wood_done", ao=0.4)


def iron_frame(B, mr, mi, rnd, open_=False):
    hw, hd = CW / 2, CD / 2
    B.box((0, 0, 1.0), (CW + 6, CD + 4, 2.0), CRATE_DK, mi)  # the plank skid
    for k in range(-2, 3):
        B.box((k * 6.0, 0, 2.2), (5.4, CD + 3, 0.5), (CRATE, CRATE_DK)[k % 2], mi)
    for (x, y) in ((-hw, -hd), (hw, -hd), (hw, hd), (-hw, hd)):
        B.box((x, y, CH / 2 + 2), (2.2, 2.2, CH), (1, 1, 1, 1), mr)
    for z in (3.2, CH + 2):
        for (a, b) in (((-hw, -hd), (hw, -hd)), ((hw, -hd), (hw, hd)), ((hw, hd), (-hw, hd)), ((-hw, hd), (-hw, -hd))):
            if open_ and z == CH + 2 and a == (-hw, -hd): continue
            bar(B, (a[0], a[1], z), (b[0], b[1], z), 1.6, (0.9, 0.9, 0.9, 1), mr)
    for k in range(-2, 3):  # the roof bars
        bar(B, (k * hw / 2.5, -hd, CH + 2.6), (k * hw / 2.5, hd, CH + 2.6), 0.8, IRON_DK, mi)


@model
def lib_camp1_cage_iron():
    rnd = random.Random(SEEDC + 21)
    rs = tex_rust("camp1_cage_rust", RUST_DK, IRON_LT, seed=211)
    B = Builder(); mr = B.mat(material("camp1_cage_rust", rs)); mi = B.mat(material("camp1_cage_vc"))
    hw, hd = CW / 2, CD / 2
    iron_frame(B, mr, mi, rnd)
    def bars(a, b, n):
        for k in range(1, n):
            t = k / n
            x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
            B.cyl((x, y, 3), 0.6, 0.6, CH - 1, 4, IRON, mi)
    bars((-hw, -hd), (hw, -hd), 7); bars((hw, -hd), (hw, hd), 6); bars((hw, hd), (-hw, hd), 7); bars((-hw, hd), (-hw, -hd), 6)
    # the door frame + a heavy padlock and chain
    bar(B, (-5, -hd - 0.8, 3), (-5, -hd - 0.8, CH + 1), 1.0, IRON_DK, mi)
    bar(B, (5, -hd - 0.8, 3), (5, -hd - 0.8, CH + 1), 1.0, IRON_DK, mi)
    B.box((4.4, -hd - 2.2, 11), (3.6, 1.6, 4.2), BELL, mi)
    B.cyl((4.4, -hd - 2.2, 13.4), 1.2, 1.2, 1.6, 8, IRON_LT, mi, rot=(math.pi / 2, 0))
    for k in range(3):
        B.cyl((4.4 + (k - 1) * 1.6, -hd - 1.6, 15 + (k % 2) * 0.6), 0.7, 0.7, 0.4, 5, IRON_LT, mi, rot=(math.pi / 2, 0))
    B.blob((0, 0, 2.4), (hw - 2, hd - 2, 0.6), 1, 1.0, STRAW, mi, rnd, amp=0.3)
    B.finish("lib_camp1_cage_iron", ao=0.4)


@model
def lib_camp1_cage_iron_done():
    rnd = random.Random(SEEDC + 22)
    rs = tex_rust("camp1_cage_rust_b", RUST_DK, IRON_LT, seed=212)
    B = Builder(); mr = B.mat(material("camp1_cage_rust_b", rs)); mi = B.mat(material("camp1_cage_b_vc"))
    hw, hd = CW / 2, CD / 2
    iron_frame(B, mr, mi, rnd, open_=True)
    # the side / back bars stand; the front bars are bent outward, the door torn off on the ground
    def bars(a, b, n):
        for k in range(1, n):
            t = k / n
            x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
            B.cyl((x, y, 3), 0.6, 0.6, CH - 1, 4, IRON, mi)
    bars((hw, -hd), (hw, hd), 6); bars((hw, hd), (-hw, hd), 7); bars((-hw, hd), (-hw, -hd), 6)
    for k in range(1, 9):
        t = k / 9
        x = -hw + CW * t
        if abs(x) < 6: continue
        bulge = 6 * (1 - abs(x) / hw) + 1.5
        bar(B, (x, -hd, 3), (x * 1.15, -hd - bulge, 3 + CH * 0.5), 1.1, IRON, mi)
        bar(B, (x * 1.15, -hd - bulge, 3 + CH * 0.5), (x, -hd, CH + 2), 1.1, IRON, mi)
    # the door on the ground in front, its padlock burst
    B.box((1, -hd - 14, 0.6), (11, 18, 1.0), IRON_DK, mi, rot=0.3)
    for k in range(-2, 3):
        bar(B, (k * 2.2 - 3, -hd - 5, 1.2), (k * 2.2 + 3, -hd - 22, 1.2), 0.6, IRON, mi)
    B.box((9, -hd - 6, 0.8), (3.6, 1.6, 1.6), BELL, mi, rot=0.9)
    for k in range(6):
        B.blob((rnd.uniform(-hw, hw), -hd - rnd.uniform(2, 12), 0), (1.2, 1.0, 0.5), 0, 1.0, IRON_LT, mi, rnd, amp=0.3)
    B.blob((0, 0, 2.4), (hw - 2, hd - 2, 0.6), 1, 1.0, STRAW, mi, rnd, amp=0.3)
    B.finish("lib_camp1_cage_iron_done", ao=0.4)


def energy_base(B, mi, ms):
    hw, hd = CW / 2, CD / 2
    B.box((0, 0, 1.0), (CW + 4, CD + 4, 2.0), STEEL if ms == mi else (1, 1, 1, 1), ms)
    B.box((0, 0, 2.2), (CW - 2, CD - 2, 0.4), STEEL_DK, mi)
    for k in range(-3, 4):
        B.box((k * 4.2, 0, 2.5), (0.4, CD - 3, 0.2), hx("#C8B030"), mi)  # warning stripes
    # the control panel at the front right
    B.box((hw + 6, -hd + 2, 7), (6, 5, 14), PANEL, mi, bevel=0.3)
    B.box((hw + 6, -hd - 0.6, 10), (4.4, 0.3, 4.4), FANG, mi)


@model
def lib_camp1_cage_energy():
    rnd = random.Random(SEEDC + 31)
    B = Builder(); mi = B.mat(material("camp1_energy_vc")); ms = mi  # (untextured: the UVs pushed it past 64 KB; the steel is in the vertex colours)
    hw, hd = CW / 2, CD / 2
    energy_base(B, mi, ms)
    for (x, y) in ((-hw, -hd), (hw, -hd), (hw, hd), (-hw, hd)):
        B.cyl((x, y, 2), 1.8, 1.4, CH + 2, 6, STEEL, mi)
        for k in range(3):
            B.cyl((x, y, 6 + k * 6.0), 2.3, 2.3, 1.8, 6, COIL if k % 2 else COIL_HOT, mi)
        B.cyl((x, y, CH + 4), 2.4, 0.6, 2.4, 6, COIL_HOT, mi)
    # the field: glowing bars between the posts (gaps between them)
    def field(a, b, n):
        for k in range(1, n):
            t = k / n
            x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
            B.box((x, y, 3 + (CH - 1) / 2), (0.5, 0.5, CH - 1), FIELDGLOW, mi)
        bar(B, (a[0], a[1], CH), (b[0], b[1], CH), 0.35, FIELDGLOW, mi)
    field((-hw, -hd), (hw, -hd), 5); field((hw, -hd), (hw, hd), 4); field((hw, hd), (-hw, hd), 5); field((-hw, hd), (-hw, -hd), 4)
    # lamps on the panel (lit), cables to the posts
    for k, c in enumerate((LAMP_G, LAMP_G, LAMP_R)):
        B.box((hw + 4.6 + k * 1.4, -hd - 0.7, 13), (0.9, 0.3, 0.9), c, mi)
    for (x, y) in ((hw, -hd), (hw, hd)):
        bar(B, (hw + 6, -hd + 2, 1.2), (x, y, 1.2), 0.6, FANG, mi)
    B.finish("lib_camp1_cage_energy", ao=0.35, bounce=0.05)


@model
def lib_camp1_cage_energy_done():
    rnd = random.Random(SEEDC + 32)
    sm = tex_rust("camp1_energy_steel_b", STEEL_DK, STEEL, seed=312, stripe=hx("#C8B030"))
    B = Builder(); ms = B.mat(material("camp1_energy_steel_b", sm)); mi = B.mat(material("camp1_energy_b_vc"))
    hw, hd = CW / 2, CD / 2
    energy_base(B, mi, ms)
    for i, (x, y) in enumerate(((hw, -hd), (hw, hd), (-hw, hd))):
        B.cyl((x, y, 2), 1.8, 1.4, CH + 2, 6, STEEL_DK, mi)
        for k in range(3):
            B.cyl((x, y, 6 + k * 6.0), 2.3, 2.3, 1.8, 6, CHAR, mi)
    # the front-left post toppled, its coils cracked
    bar(B, (-hw, -hd, 2), (-hw - 12, -hd - 18, 2.0), 3.2, STEEL_DK, mi)
    for k in range(3):
        B.cyl((-hw - 3 - k * 3.4, -hd - 4.5 - k * 5, 2.2), 2.2, 2.2, 1.4, 10, CHAR, mi)
    # the panel scorched, lamps dark, a black burst on the deck
    for k in range(3):
        B.box((hw + 4.6 + k * 1.4, -hd - 0.7, 13), (0.9, 0.3, 0.9), FANG, mi)
    B.box((hw + 6, -hd - 0.5, 16), (5.6, 0.4, 3), CHAR, mi)
    B.blob((0, -2, 2.2), (9, 7, 0.3), 1, 1.0, CHAR, mi, rnd, amp=0.35)
    B.finish("lib_camp1_cage_energy_done", ao=0.35)


def ice_base(B, mi, rnd):
    hw, hd = CW / 2, CD / 2
    B.box((0, 0, 1.6), (CW + 2, CD + 2, 3.2), STONE, mi, bevel=0.6)
    B.box((0, 0, 3.4), (CW - 1, CD - 1, 0.4), STONE_DK, mi)
    for (x, y) in ((-hw, -hd), (hw, -hd), (hw, hd), (-hw, hd)):
        B.box((x, y, 3.6), (3.2, 3.2, 2.4), STONE_DK, mi)


@model
def lib_camp1_cage_ice():
    rnd = random.Random(SEEDC + 41)
    B = Builder(); mi = B.mat(material("camp1_ice_vc"))
    hw, hd = CW / 2, CD / 2
    ice_base(B, mi, rnd)
    # ice columns frozen round the plinth (faceted, tapered, uneven), gaps between them
    def cols(a, b, n):
        for k in range(n + 1):
            t = k / n
            x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
            h = CH * rnd.uniform(0.85, 1.12)
            r = rnd.uniform(1.4, 2.4)
            B.cyl((x, y, 3.4), r, r * 0.45, h, 6, (ICE, ICE_DK, ICE_HI)[k % 3], mi, jitter=0.4, rnd=rnd)
    cols((-hw, -hd), (hw, -hd), 6); cols((hw, -hd), (hw, hd), 5); cols((hw, hd), (-hw, hd), 6); cols((-hw, hd), (-hw, -hd), 5)
    # the frozen cap (a broken sheet of ice over the top) and the chain frozen into it
    for k in range(5):
        B.blob((rnd.uniform(-hw + 3, hw - 3), rnd.uniform(-hd + 3, hd - 3), CH + 3), (6, 5, 1.2), 1, 1.0, ICE_HI, mi, rnd, amp=0.3, flat_bottom=False)
    for k in range(8):
        B.cyl((-hw + 2 + k * 3.2, -hd - 1.4, 8 + (k % 2) * 0.8), 0.9, 0.9, 0.5, 6, IRON_LT, mi, rot=(math.pi / 2, 0))
    # icicles and frost drifts at the foot
    for k in range(10):
        a = k / 10 * math.tau
        B.blob((math.cos(a) * (hw + 2), math.sin(a) * (hd + 2), 0), (3.4, 2.6, 1.4), 0, 1.0, ICE_HI, mi, rnd, amp=0.3)
    B.finish("lib_camp1_cage_ice", ao=0.3, top=0.35, bounce=0.06)


@model
def lib_camp1_cage_ice_done():  # camp2: melted down to stumps; the plinth wet (darker stone), thin puddle films, shards, the chain
    rnd = random.Random(SEEDC + 42)
    B = Builder(); mi = B.mat(material("camp1_ice_b_vc"))
    hw, hd = CW / 2, CD / 2
    B.box((0, 0, 1.6), (CW + 2, CD + 2, 3.2), STONE, mi, bevel=0.6)
    B.box((0, 0, 3.32), (CW - 1, CD - 1, 0.08), hx("#5E5A56"), mi)     # the wet top: dark stone, no lens
    for (x, y) in ((-hw, -hd), (hw, -hd), (hw, hd), (-hw, hd)):
        B.box((x, y, 3.6), (3.2, 3.2, 2.4), STONE_DK, mi)
    def film(cx, cy, z, r, n, col):                                     # a thin irregular puddle film (one flat fan)
        vs = []
        for k in range(n):
            a = k / n * math.tau
            rr = r * rnd.uniform(0.6, 1.1)
            vs.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr * 0.8, z))
        c = (cx, cy, z)
        for k in range(n):
            B.quad([c, vs[k], vs[(k + 1) % n]], col, mi)
    film(-4, -2, 3.40, 7, 9, hx("#4E6A78")); film(6, 4, 3.40, 5, 8, hx("#4E6A78"))
    film(-2, -hd - 7, 0.06, 9, 10, hx("#46606C")); film(8, -hd - 12, 0.06, 5, 8, hx("#46606C"))
    def stumps(a, b, n):                                                 # every column melted to a stump (1.5-6 u)
        for k in range(n + 1):
            t = k / n
            x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
            B.cyl((x, y, 3.4), rnd.uniform(1.2, 2.0), 0.5, rnd.uniform(1.5, 6), 6, (ICE, ICE_HI)[k % 2], mi, jitter=0.4, rnd=rnd)
    stumps((-hw, -hd), (hw, -hd), 5); stumps((hw, -hd), (hw, hd), 4); stumps((hw, hd), (-hw, hd), 5); stumps((-hw, hd), (-hw, -hd), 4)
    for k in range(14):
        x, y = rnd.uniform(-hw - 8, hw + 8), -hd - rnd.uniform(-2, 14)
        B.cyl((x, y, 0.2), rnd.uniform(0.8, 1.4), 0.2, rnd.uniform(1.0, 2.6), 5, (ICE, ICE_HI)[k % 2], mi, rot=(rnd.uniform(1.0, 1.5), rnd.uniform(0, 3)), jitter=0.3, rnd=rnd)
    for k in range(9):
        B.cyl((-8 + k * 2.4, -hd + 2 + math.sin(k) * 1.5, 3.5), 0.9, 0.9, 0.5, 6, IRON_LT, mi)
    B.finish("lib_camp1_cage_ice_done", ao=0.3, top=0.35)


manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_camp1.py", "seed": SEEDC,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_camp1_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
