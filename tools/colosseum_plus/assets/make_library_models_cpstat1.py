# COLOSSEUM+ asset library (CPLUS-STATUES-1, 2026-12-26, "-- cpstat1"): ORIGINAL statue PEDESTALS in eleven material families
# x four shapes, plus two dressing pieces. The Pokemon statue on top is NOT here: it is the player's own disc model, drawn at
# run time with a statue material (src/colosseum/plus/statue/StatueMat.lua); without the disc cache only the pedestal shows.
#   families: stone (carved granite), marble (polished, gold line), bronze (patina, bolts), steel (brushed, bolts),
#             gold (gilded, crown trim), sand (Orre sandstone strata, eroded), ice (frosted, icicles, frost crystals),
#             crystal (faceted violet, shards), obsidian (volcanic glass, lava seams, embers), wood (planked, iron bands),
#             alloy (Cipher sci-fi gunmetal, cyan light ring, hex vents)
#   shapes:   round (moulded column drum), square (rounded-square plinth), tiered (three stepped tiers), ruin (broken corner,
#             cracks, fallen chunk, rubble)
#   every pedestal: base trim, cornice, a front (-Y) PLAQUE (framed plate, engraved lines) - the species name is the A text
#   top heights (the statue stands there): round 18, square 18, tiered 20, ruin 18; footprint ~21 u (Wes ~17.5 u tall)
#   (the ruin shape only for the carved / volcanic families: stone, marble, sand, crystal, obsidian - 40 pedestals + 2 extras)
#   extras: lib_cps1_brazier (bronze tripod fire bowl), lib_cps1_lightpost (crystal lantern post)
# Units: 1 BU = 1 field unit. Blender Z up, exported Y up; FRONT = -Y (faces the camera at f 0). Each file < 64 KB.
# Original geometry and textures from code; no disc data, no reference image. Seeded: a run rebuilds the same files.
#   blender.exe -b --factory-startup --python make_library_models_cpstat1.py -- <outdir> [name,name,...]
import os, sys, json
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])   # PAL, hx, reset, material, Builder, export, model, MODELS, OUT, ONLY
import random
MODELS.clear()
SEED = 2612 + 501

# ---- family palettes: base, dark, light, trim, accent (accent = lights / lava / patina / frost) ----------------------------
FAM = {
    "stone":    dict(base=hx("#A39C92"), dark=hx("#6B665F"), light=hx("#C9C3B8"), trim=hx("#8E877D"), acc=hx("#7E8A5A"), seg=28),
    "marble":   dict(base=hx("#E9E5DD"), dark=hx("#A8A298"), light=hx("#F7F5F0"), trim=hx("#C9A24A"), acc=hx("#C9A24A"), seg=28),
    "bronze":   dict(base=hx("#8E5C30"), dark=hx("#5A3A1E"), light=hx("#C38E52"), trim=hx("#B07A40"), acc=hx("#4F8C72"), seg=28),
    "steel":    dict(base=hx("#8C949E"), dark=hx("#4E555E"), light=hx("#C4CBD3"), trim=hx("#6C737C"), acc=hx("#D8DEE4"), seg=28),
    "gold":     dict(base=hx("#D2A838"), dark=hx("#8C681C"), light=hx("#F4D67E"), trim=hx("#F0CC60"), acc=hx("#B8323A"), seg=28),
    "sand":     dict(base=hx("#D6B486"), dark=hx("#A8845A"), light=hx("#E8CFA4"), trim=hx("#C49A6A"), acc=hx("#B9764C"), seg=24),
    "ice":      dict(base=hx("#C8E6F4"), dark=hx("#8EBEDC"), light=hx("#F2FAFF"), trim=hx("#A6D2EC"), acc=hx("#FFFFFF"), seg=28),
    "crystal":  dict(base=hx("#AE94DC"), dark=hx("#6A56A4"), light=hx("#E2D4FF"), trim=hx("#8A74C4"), acc=hx("#F0E6FF"), seg=8),
    "obsidian": dict(base=hx("#2C2832"), dark=hx("#18161C"), light=hx("#4A4456"), trim=hx("#3A3442"), acc=hx("#FF7A2A"), seg=24),
    "wood":     dict(base=hx("#8A6A4C"), dark=hx("#5A4430"), light=hx("#A88760"), trim=hx("#4A4C52"), acc=hx("#6E7076"), seg=24),
    "alloy":    dict(base=hx("#4C545E"), dark=hx("#2A2F36"), light=hx("#8A939E"), trim=hx("#D8DEE4"), acc=hx("#5FE6F0"), seg=28),
}
SHAPES = ("round", "square", "tiered", "ruin")
TOP = {"round": 18.0, "square": 18.0, "tiered": 20.0, "ruin": 18.0}


def fam_texture(fam):
    """one 64 x 64 painted texture per family (multiplied by the baked vertex colour)"""
    F = FAM[fam]
    w = h = 64
    rnd = random.Random(SEED + 17 * list(FAM).index(fam))
    img = bpy.data.images.new("cps1_tex_" + fam, w, h, alpha=False)
    px = [0.0] * (w * h * 4)
    for y in range(h):
        for x in range(w):
            if fam in ("stone", "obsidian"):          # granite / glassy speckle
                n = 0.9 + 0.16 * noise.noise(Vector((x * 0.3, y * 0.3, 3.1))) + (0.12 if rnd.random() < 0.06 else 0) - (0.12 if rnd.random() < 0.06 else 0)
                c = (n, n, n)
            elif fam == "marble":                       # soft veins
                v = abs(math.sin(x * 0.12 + y * 0.05 + 3.0 * noise.noise(Vector((x * 0.06, y * 0.06, 1.7)))))
                n = 0.82 + 0.18 * min(1.0, v * 3.0)
                c = (n, n, n * 0.99)
            elif fam == "bronze":                       # patina blotches (green-tinted) on warm metal
                p = noise.noise(Vector((x * 0.11, y * 0.11, 5.2)))
                if p > 0.25: c = (0.62, 0.95, 0.85)
                else:
                    n = 0.9 + 0.1 * noise.noise(Vector((x * 0.5, y * 0.08, 2.0))); c = (n, n, n)
            elif fam in ("steel", "alloy"):             # brushed lines + panel seams
                n = 0.9 + 0.08 * noise.noise(Vector((x * 0.04, y * 1.3, 7.0)))
                if fam == "alloy" and (x % 32 == 0 or y % 32 == 0): n *= 0.7
                c = (n, n, n)
            elif fam == "gold":
                n = 0.92 + 0.08 * noise.noise(Vector((x * 0.4, y * 0.4, 9.0))); c = (n, n, n * 0.96)
            elif fam == "sand":                         # strata bands
                b = 0.86 + 0.1 * math.sin(y * 0.55 + 2.0 * noise.noise(Vector((x * 0.05, y * 0.1, 4.0)))) + 0.04 * rnd.random()
                c = (b, b * 0.98, b * 0.95)
            elif fam == "ice":                          # frost streaks
                n = 0.88 + 0.12 * abs(noise.noise(Vector((x * 0.2, y * 0.05, 6.0)))) + (0.08 if rnd.random() < 0.05 else 0)
                c = (min(1, n), min(1, n), 1.0)
            elif fam == "crystal":
                n = 0.85 + 0.15 * abs(math.sin((x + y) * 0.2)); c = (n, n * 0.96, 1.0)
            elif fam == "wood":                         # grain along V (the side uv's z)
                n = 0.84 + 0.12 * math.sin(x * 0.9 + 4.0 * noise.noise(Vector((x * 0.1, y * 0.02, 8.0)))) + 0.04 * rnd.random()
                if x % 16 == 0: n *= 0.7                 # plank seams
                c = (n, n, n)
            else:
                c = (1, 1, 1)
            i = (y * w + x) * 4
            px[i], px[i + 1], px[i + 2], px[i + 3] = c[0], c[1], c[2], 1.0
    img.pixels = px
    img.pack()
    return img


def ring(shape, r, seg, a0=0.0):
    """the cross-section points of one ring: round = circle, square = rounded square (superellipse n 8), oct = octagon-ish"""
    pts = []
    for i in range(seg):
        a = a0 + i / seg * 2 * math.pi
        c, s = math.cos(a), math.sin(a)
        if shape == "square":
            e = 2.0 / 8.0
            x = r * math.copysign(abs(c) ** e, c); y = r * math.copysign(abs(s) ** e, s)
        else:
            x, y = r * c, r * s
        pts.append((x, y))
    return pts


def lathe(B, prof, shape, seg, cols, mi, mod=None, cap=True, top_col=None, jit=None):
    """rings of `prof` = [(r, z, colkey)], faces between consecutive rings coloured by the lower ring's key;
    mod(ring_index, vert_index, x, y, z) -> (x, y, z) shapes a ring (flutes, breaks); a triangle fan caps the top"""
    a0 = math.pi / seg if (shape == "square" or seg <= 8) else 0.0   # a flat face to the front (the plaque)
    rings = []
    for k, (r, z, ck) in enumerate(prof):
        vs = []
        for i, (x, y) in enumerate(ring(shape, r, seg, a0)):
            p = (x, y, z)
            if mod: p = mod(k, i, x, y, z)
            if jit: p = (p[0] + jit.uniform(-0.12, 0.12), p[1] + jit.uniform(-0.12, 0.12), p[2])
            vs.append(B.bm.verts.new(p))
        rings.append(vs)
    for k in range(len(rings) - 1):
        lo, hi = rings[k], rings[k + 1]
        col = cols[prof[k][2]]
        fs = []
        for i in range(seg):
            j = (i + 1) % seg
            fs.append(B.bm.faces.new((lo[i], lo[j], hi[j], hi[i])))
        B.tag(fs, col, mi, "cyl")
        for f_ in fs: f_.smooth = not (seg <= 8)                # smooth mouldings (shared vertices: small files); the crystal stays faceted
    if cap:
        top = rings[-1]
        zc = sum(v.co.z for v in top) / seg
        c = B.bm.verts.new((0, 0, max(v.co.z for v in top) if mod is None else prof[-1][1]))
        fs = [B.bm.faces.new((top[i], top[(i + 1) % seg], c)) for i in range(seg)]
        B.tag(fs, top_col or cols[prof[-1][2]], mi, "top")
    return rings


def profile(shape):
    """(r, z, colour key) bottom to top; keys: b base, d dark (grooves / shadow lines), l light (polished edges), t trim"""
    # (13 rings each: the 64 KB file budget; smooth shading rounds the mouldings between them)
    if shape == "tiered":
        return [(11.0, 0, "b"), (11.0, 3.2, "l"), (10.4, 3.9, "d"), (9.4, 4.2, "b"), (9.4, 8.2, "l"), (8.7, 8.9, "d"),
                (7.8, 9.2, "t"), (7.5, 9.9, "b"), (7.5, 18.4, "l"), (8.0, 18.8, "t"), (8.4, 19.3, "b"), (8.4, 19.8, "l"), (8.0, 20.0, "b")]
    # round / square / ruin: plinth, base mouldings, shaft (drum, rings 6-7), cornice, top slab
    return [(10.5, 0, "b"), (10.5, 1.4, "l"), (9.8, 2.0, "d"), (9.6, 3.0, "b"), (8.6, 3.7, "t"), (7.6, 4.3, "d"), (7.0, 5.0, "b"),
            (7.0, 14.8, "d"), (7.6, 15.4, "t"), (8.6, 16.1, "b"), (9.4, 16.8, "l"), (9.4, 17.6, "b"), (9.0, 18.0, "l")]


def plaque(B, fam, F, mi, y_face, z0, z1, w):
    """the front plaque: a framed plate with engraved lines (the name is shown as the A text in game)"""
    metal = fam in ("bronze", "steel", "gold", "alloy")
    plate = hx("#B89A58") if not metal else F["light"]
    if fam == "alloy": plate = hx("#1E2328")
    frame = F["trim"] if fam != "alloy" else F["acc"]
    zc, hh = (z0 + z1) / 2, (z1 - z0)
    B.box((0, y_face - 0.2, zc), (w + 1.2, 2.4, hh + 1.2), frame, mi)   # deep enough to meet a round drum at its edges
    B.box((0, y_face - 1.5, zc), (w, 0.4, hh), plate, mi)
    eng = hx("#3A2E22") if fam != "alloy" else F["acc"]
    for k, lw in enumerate((0.75, 0.5)):                       # two engraved lines: the name and a smaller line
        B.box((0, y_face - 1.72, zc + hh * (0.18 - 0.36 * k)), (w * lw, 0.1, hh * 0.13), eng, mi)
    for sx in (-1, 1):                                          # corner pegs (4-sided, capless: small files)
        for sz in (-1, 1):
            B.cyl((sx * (w / 2 - 0.5), y_face - 1.75, zc + sz * (hh / 2 - 0.5)), 0.28, 0.28, 0.3, 4, frame, mi, cap=False, rot=(math.pi / 2, 0))


def sm(faces):
    """shared-vertex (smooth) faces: a ring / band costs one vertex per corner, not four"""
    for f_ in faces: f_.smooth = True
    return faces


def decorate(B, fam, F, cols, mi, shape, rnd):
    top = TOP[shape]
    shaft_r = 7.5 if shape == "tiered" else 7.0
    cz0, cz1 = (10.0, 18.4) if shape == "tiered" else (5.2, 14.6)
    if fam in ("marble", "gold"):                               # gilded line rings round the cornice and base
        for z, r in ((top - 1.6, 9.45 if shape != "tiered" else 8.45), (3.0, 9.65 if shape != "tiered" else 11.05)):
            sm(B.cyl((0, 0, z - 0.15), r, r, 0.3, FAM[fam]["seg"], F["trim"], mi, cap=False))
    if fam == "gold":                                           # a crown trim of small points on the top rim
        n = 10
        rr = 8.6 if shape != "tiered" else 7.6
        for i in range(n):
            a = i / n * 2 * math.pi
            B.cyl((math.cos(a) * rr, math.sin(a) * rr, top - 0.2), 0.45, 0.05, 1.1, 4, F["light"], mi, cap=False)
        for i in range(4):                                       # rubies at the quarters of the base
            a = i / 4 * 2 * math.pi + math.pi / 4
            B.blob((math.cos(a) * 9.9, math.sin(a) * 9.9, 1.8), (0.7, 0.7, 0.7), 1, 1.0, F["acc"], mi, rnd=rnd, amp=0.05, flat_bottom=False)
    if fam in ("bronze", "steel"):                              # bolt rings (4-sided capless studs)
        n = 10
        for z, r in ((3.3, 9.7), (top - 1.0, 9.5)):
            if shape == "tiered": r = 11.1 if z < 5 else 8.5
            for i in range(n):
                a = (i + 0.5) / n * 2 * math.pi
                B.cyl((math.cos(a) * r, math.sin(a) * r, z - 0.3), 0.34, 0.34, 0.6, 4, F["light"], mi, cap=False)
    if fam == "alloy":                                          # cyan light rings + vents on the shaft
        sm(B.cyl((0, 0, 4.35), shaft_r + 0.35, shaft_r + 0.35, 0.45, 24, F["acc"], mi, cap=False))
        sm(B.cyl((0, 0, top - 2.55), 9.5 if shape != "tiered" else 8.5, 9.5 if shape != "tiered" else 8.5, 0.35, 24, F["acc"], mi, cap=False))
        for i in range(3):
            a = math.pi / 2 + (i - 1) * 0.9 + math.pi                   # on the back and sides (the front has the plaque)
            x, y = math.cos(a) * (shaft_r + 0.15), math.sin(a) * (shaft_r + 0.15)
            B.box((x, y, (cz0 + cz1) / 2 - 1.2), (1.8, 1.8, 0.5), F["acc"], mi, rot=a)
            B.box((x, y, (cz0 + cz1) / 2 + 1.0), (1.6, 1.6, 2.4), F["dark"], mi, rot=a)
    if fam == "ice":                                            # icicles under the cornice + frost crystals at the foot
        rr = 9.2 if shape != "tiered" else 8.2
        zt = top - 1.4
        for i in range(12):
            a = i / 12 * 2 * math.pi + rnd.uniform(-0.05, 0.05)
            L = rnd.uniform(1.2, 3.4)
            B.cyl((math.cos(a) * rr, math.sin(a) * rr, zt - L), 0.05, rnd.uniform(0.35, 0.6), L, 4, F["light"], mi, cap=False)
        for i in range(3):
            a = rnd.uniform(0, 2 * math.pi); r = rnd.uniform(10.2, 11.4)
            for k in range(3):
                h = rnd.uniform(1.5, 3.8)
                B.cyl((math.cos(a) * r + rnd.uniform(-0.6, 0.6), math.sin(a) * r + rnd.uniform(-0.6, 0.6), 0), rnd.uniform(0.4, 0.7), 0.05, h, 4, F["acc"] if k == 0 else F["base"], mi,
                      cap=False, rot=(rnd.uniform(-0.4, 0.4), rnd.uniform(-0.4, 0.4)))
        B.blob((0, 0, -0.6), (11.6, 11.6, 1.2), 2, 1.0, F["light"], mi, rnd=rnd, amp=0.15)
    if fam == "crystal":                                        # shard clusters at the four corners
        for i in range(4):
            a = i / 4 * 2 * math.pi + math.pi / 4
            cx, cy = math.cos(a) * 10.6, math.sin(a) * 10.6
            for k in range(3):
                h = rnd.uniform(3.0, 7.0)
                B.cyl((cx + rnd.uniform(-1, 1), cy + rnd.uniform(-1, 1), -0.3), rnd.uniform(0.7, 1.2), 0.1, h, 5,
                      (F["light"], F["base"], F["acc"])[k], mi, cap=False, rot=(rnd.uniform(-0.45, 0.45), rnd.uniform(-0.45, 0.45)))
    if fam == "obsidian":                                       # glowing lava seams + ember rocks
        for i in range(3 if shape != "ruin" else 2):
            a = rnd.uniform(0, 2 * math.pi)
            z0 = rnd.uniform(0.5, 4.0)
            rr = 9.9 if z0 < 2.0 else 8.9
            for k in range(3):
                z = z0 + k * 1.6
                r2 = shaft_r + 0.08 if z > 4.4 else rr
                B.box((math.cos(a) * r2, math.sin(a) * r2, z), (0.35, 0.35, 1.7), F["acc"], mi, rot=a + 0.3 * k)
                a += rnd.uniform(-0.2, 0.2)
        for i in range(6 if shape != "ruin" else 0):            # (the ruin has its own rubble)
            a = rnd.uniform(0, 2 * math.pi); r = rnd.uniform(11.0, 12.5)
            B.blob((math.cos(a) * r, math.sin(a) * r, -0.3), (1.1, 1.0, 0.8), 1, 1.0, F["dark"] if i % 2 else F["light"], mi, rnd=rnd, amp=0.3)
        sm(B.cyl((0, 0, top - 1.9), 9.45 if shape != "tiered" else 8.45, 9.45 if shape != "tiered" else 8.45, 0.2, 24, F["acc"], mi, cap=False))
    if fam == "wood":                                           # iron bands + plank grooves + a top lip
        for z in (2.2, 5.6, 14.2, top - 1.2):
            r = (9.65 if z < 3 else (shaft_r + 0.12 if z < 15 else 9.45))
            if shape == "tiered": r = 11.1 if z < 3.5 else (9.5 if z < 8.5 else 8.45 if z > 18 else 7.62)
            sm(B.cyl((0, 0, z - 0.3), r, r, 0.6, 24, F["trim"], mi, cap=False))
    if fam == "sand":                                           # a sand drift at the foot
        B.blob((rnd.uniform(-2, 2), rnd.uniform(-2, 2), -0.8), (12.2, 11.4, 1.4), 2, 1.0, hx("#E2C394"), mi, rnd=rnd, amp=0.25)
    if fam == "stone":                                          # moss tufts on the foot + a carved band of lozenges
        for i in range(5):
            a = rnd.uniform(0.3 * math.pi, 1.7 * math.pi) + math.pi / 2
            B.blob((math.cos(a) * 10.2, math.sin(a) * 10.2, 0.2), (1.6, 1.2, 0.6), 1, 1.0, F["acc"], mi, rnd=rnd, amp=0.3)
        if shape not in ("tiered", "ruin"):                    # (the ruin's carving is worn away)
            for i in range(8):
                a = i / 8 * 2 * math.pi + math.pi / 8
                if abs(math.sin(a) + 1) < 0.35: continue                       # leave the plaque clear
                B.box((math.cos(a) * 7.05, math.sin(a) * 7.05, 13.4), (1.0, 0.35, 1.0), F["dark"], mi, rot=a + math.pi / 2)


def pedestal(fam, shape):
    F = FAM[fam]
    rnd = random.Random(SEED + SHAPES.index(shape) * 31 + list(FAM).index(fam) * 7)
    img = fam_texture(fam)
    B = Builder(); mi = B.mat(material("cps1_" + fam, img))
    cols = {"b": F["base"], "d": F["dark"], "l": F["light"], "t": F["trim"]}
    seg = F["seg"]
    sec = "round" if shape == "round" else "square"
    if fam == "crystal": sec = "round"                          # the faceted crystal reads as an octagon in every shape
    prof = profile(shape)
    mod = None
    fluted = fam in ("stone", "marble") and shape == "round"
    if fluted: seg = 32
    if fluted:
        def mod(k, i, x, y, z):
            if 6 <= k <= 7 and i % 2 == 1:
                return (x * 0.94, y * 0.94, z)
            return (x, y, z)
    if shape == "ruin":                                          # a broken back-right corner: the cornice and slab drop, chipped
        def mod(k, i, x, y, z, _r=rnd):
            a = math.atan2(y, x)
            d = abs(((a - 0.75) + math.pi) % (2 * math.pi) - math.pi)
            if k >= 8 and d < 0.75:
                drop = (0.75 - d) / 0.75
                return (x * (1 - 0.22 * drop), y * (1 - 0.22 * drop), z - drop * (3.4 if k >= 10 else 1.8) - _r.uniform(0, 0.5))
            if k >= 9 and _r.random() < 0.2:
                return (x * 0.96, y * 0.96, z - _r.uniform(0, 0.4))
            return (x, y, z)
    jit = rnd if fam in ("sand", "stone") and shape != "square" else None
    lathe(B, prof, sec, seg, cols, mi, mod=mod, top_col=F["light"] if fam != "obsidian" else F["base"], jit=jit)
    # the plaque on the front (-Y) face of the shaft
    if shape == "tiered": plaque(B, fam, F, mi, -7.5 if sec == "square" else -7.3, 12.0, 16.0, 6.5)
    else: plaque(B, fam, F, mi, -7.0 if sec == "square" else -6.6, 6.6, 11.4, 7.0)
    decorate(B, fam, F, cols, mi, shape, rnd)
    if shape == "ruin":                                          # the fallen corner chunk, rubble, two cracks
        B.box((9.0, 10.5, 1.3), (4.2, 3.4, 2.6), F["base"], mi, rot=0.6)
        for i in range(4):
            a = rnd.uniform(0, 2 * math.pi); r = rnd.uniform(10.5, 12.8)
            B.blob((math.cos(a) * r, math.sin(a) * r, -0.3), (rnd.uniform(0.6, 1.3),) * 2 + (0.7,), 1, 1.0, F["trim"], mi, rnd=rnd, amp=0.35)
        for sx in (-1, 1):                                       # a zig-zag crack down the front either side of the plaque
            for k in range(2):
                B.box((sx * (4.6 + k * 0.7), -6.95, 5.6 + k * 2.0), (0.25, 0.3, 2.2), F["dark"], mi, rot=0.0)
    B.finish("lib_cps1_%s_%s" % (fam, shape), ao=0.42, top=0.24, bounce=0.04 if fam in ("ice", "marble", "gold") else 0.0)


RUINS = ("stone", "marble", "sand", "crystal", "obsidian")     # the broken-ruin shape: the old carved / volcanic families only
for _fam in FAM:
    for _shape in SHAPES:
        if _shape == "ruin" and _fam not in RUINS: continue
        def _mk(_f=_fam, _s=_shape):
            pedestal(_f, _s)
        _mk.__name__ = "lib_cps1_%s_%s" % (_fam, _shape)
        MODELS[_mk.__name__] = _mk


@model
def lib_cps1_brazier():  # a bronze tripod fire bowl with flame (stands beside a pedestal)
    rnd = random.Random(SEED + 900)
    B = Builder(); mi = B.mat(material("cps1_brazier"))
    BR, BRD, BRL = hx("#8E5C30"), hx("#5A3A1E"), hx("#C38E52")
    for i in range(3):
        a = i / 3 * 2 * math.pi
        B.cyl((math.cos(a) * 3.2, math.sin(a) * 3.2, 0), 0.45, 0.35, 11.5, 6, BRD, mi, rot=(math.sin(a) * 0.22, -math.cos(a) * 0.22))
        B.blob((math.cos(a) * 3.4, math.sin(a) * 3.4, -0.2), (0.8, 0.8, 0.5), 1, 1.0, BR, mi, rnd=rnd, amp=0.05)
    B.cyl((0, 0, 6.0), 2.6, 2.6, 0.5, 12, BR, mi, cap=False)
    B.cyl((0, 0, 10.4), 2.0, 4.4, 2.6, 16, BR, mi)
    B.cyl((0, 0, 12.9), 4.6, 4.6, 0.45, 16, BRL, mi, cap=False)
    B.blob((0, 0, 12.4), (3.6, 3.6, 0.7), 1, 1.0, hx("#3A2A22"), mi, rnd=rnd, amp=0.2)
    for k, (r, h, c) in enumerate(((2.8, 5.5, hx("#F07A28")), (2.0, 6.8, hx("#F8B040")), (1.1, 7.4, hx("#FFE8A0")))):
        B.cyl((rnd.uniform(-0.3, 0.3), rnd.uniform(-0.3, 0.3), 12.8), r, 0.08, h, 7, c, mi, rot=(rnd.uniform(-0.1, 0.1), rnd.uniform(-0.1, 0.1)))
    B.finish("lib_cps1_brazier", ao=0.35, top=0.2, bounce=0.1)


@model
def lib_cps1_lightpost():  # a slim stone post with a glowing crystal lantern
    rnd = random.Random(SEED + 901)
    B = Builder(); mi = B.mat(material("cps1_lightpost"))
    ST, STD, GL, GLL = hx("#A39C92"), hx("#6B665F"), hx("#9FE6F4"), hx("#E8FCFF")
    B.cyl((0, 0, 0), 2.6, 2.4, 1.2, 8, STD, mi)
    B.cyl((0, 0, 1.2), 1.6, 1.2, 18.0, 8, ST, mi)
    B.cyl((0, 0, 19.2), 2.4, 2.4, 0.8, 8, STD, mi)
    for i in range(4):
        a = i / 4 * 2 * math.pi + math.pi / 4
        B.box((math.cos(a) * 1.8, math.sin(a) * 1.8, 22.2), (0.4, 0.4, 5.2), STD, mi)
    B.cyl((0, 0, 20.0), 1.4, 1.4, 4.4, 6, GL, mi)
    B.cyl((0, 0, 21.0), 0.8, 0.8, 2.4, 6, GLL, mi)
    B.cyl((0, 0, 24.6), 2.8, 0.3, 2.2, 8, STD, mi)
    B.finish("lib_cps1_lightpost", ao=0.3, top=0.2, bounce=0.08)


# ---- run -----------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_cpstat1.py", "seed": SEED,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_cpstat1_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
