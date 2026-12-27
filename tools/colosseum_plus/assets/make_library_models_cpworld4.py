# COLOSSEUM+ asset library (CPLUS-WORLD-4, 2026-12-26, "-- cpworld4"): THE MONTAGE SET-PIECE KIT, PART 2 - ORIGINAL detailed
# props for the post-credits montage's places (drawn through src/colosseum/plus/intro/CpcWorld.lua's cpworld4 layer), replacing
# the LAST code-built primitive props the CPLUS-WORLD-3 pass left (posts made of one prism + a ball, prism tents, a cylinder
# buoy, single-prism masts). USER 2026-12-26: "Check other models in the areas for being too primitive as well add detail and
# polish" + "Polish and add more detail to all of the post game legendary cutscene areas".
#   lights      : lib_lamppost (+glow)  cast-iron post: plinth, fluted shaft, collars, scrolls, four-pane lantern (lantern y ~30)
#                 lib_fencepost / lib_fencelamp (+glow)  containment post: hazard bands, base plate, chain eyes (+ amber beacon)
#   sea         : lib_buoy_a / _b (+glow)  tracking buoy (orange / yellow): turned float, bands, fender, lattice tower, radar
#                 reflector, solar panel, lit lens, mooring eye + chain, waterline grime
#   camp        : lib_ridgetent_a / _b   ridge tent (tan / green): sagging flysheet, poles, open door flap, guys + pegs, a pack
#                 lib_scope              survey tripod scope (aims +x, 37 deg up), a case at its feet
#   observatory : lib_telescope          pier telescope (flared pier, equatorial head, counterweights, banded tube; aims +x 42 deg)
#                 lib_dish (+glow)       radio dish: pedestal, azimuth ring, yoke, paneled paraboloid, back ribs, feed + red lamp
#                 lib_weathermast        pole, crossarm, cup anemometer, vane, instrument screen, solar panel, logger box
#   masts       : lib_mast (+glow, +lod) lightning mast: tapering square lattice, platform + insulators (y 60), rod + glowing tip
#                 lib_maststub (+glow)   the toppled mast's torn base section with a sparking end
#                 lib_radiomast (+glow, +lod)  triangular lattice bent near the top, antenna panels, small dish, red lamps (0..160)
# Same rules as cpworld3: vertex-coloured, flat facets, seeded, original geometry, no disc data; montage units, +Y up.
#   blender.exe -b --factory-startup --python make_library_models_cpworld4.py -- <outdir> [name,name,...]
import os, sys, json
_here = os.path.dirname(os.path.abspath(__file__))
_src3 = open(os.path.join(_here, "make_library_models_cpworld3.py"), encoding="utf-8").read()
exec(_src3.split("# ==== houses / lights")[0])   # cpworld2 + cpworld3 helpers (M, mbox, mcyl, pipe, ring, loft, slab, Pair) + palette
import random
MODELS.clear()
SEED = 2641


def pmodel4(name, glow=False, lod=False, ao=0.45, top=0.28):
    def deco(fn):
        def reg(nm, low, glowpart):
            def run():
                P = Pair(nm, low)
                fn(P)
                if glowpart:
                    P.B.bm.free(); P.E.finish(nm, ao=0.0, top=0.0, bounce=0.42)
                else:
                    P.E.bm.free(); P.B.finish(nm, ao=ao, top=top)
            MODELS[nm] = run
        stem = name[:-5]
        reg(name, False, False)
        if glow: reg(stem + "_glow_cpw4", False, True)
        if lod:
            reg(stem + "_lod_cpw4", True, False)
            if glow: reg(stem + "_lod_glow_cpw4", True, True)
        return fn
    return deco


IRON, IRON_LT = hx("#2E3236"), hx("#4A5056")
CONC, CONC_DK = hx("#A6A29A"), hx("#7E7A72")
SCOPE_W = hx("#DCDCD6")
LATT, LATT_DK = hx("#9A9EA4"), hx("#6E7278")
REDW = hx("#B8342A")


def lattice_sq(B, mi, y0, y1, w0, w1, nsec, col, col2, rl, rb, low):
    def hw(y): return w0 + (w1 - w0) * (y - y0) / (y1 - y0)
    for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        pipe(B, [(sx * w0, y0, sz * w0), (sx * w1, y1, sz * w1)], [rl, rl * 0.8], 4, col, mi)
    for k in range(nsec + 1):
        y = y0 + (y1 - y0) * k / nsec
        h = hw(y)
        pipe(B, [(-h, y, -h), (h, y, -h), (h, y, h), (-h, y, h), (-h, y, -h)], [rb] * 5, 3, col2, mi, cap=False)
        if k < nsec and not (low and k % 2):
            ya = y + (y1 - y0) / nsec
            ha = hw(ya)
            for (a0, a1) in (((-h, -h), (ha, -ha)), ((h, -h), (ha, ha)), ((h, h), (-ha, ha)), ((-h, h), (-ha, -ha))):
                pipe(B, [(a0[0], y, a0[1]), (a1[0], ya, a1[1])], [rb, rb], 3, col2, mi, cap=False)
            if not low:
                for (a0, a1) in (((h, -h), (-ha, -ha)), ((h, h), (ha, -ha)), ((-h, h), (ha, ha)), ((-h, -h), (-ha, ha))):
                    pipe(B, [(a0[0], y, a0[1]), (a1[0], ya, a1[1])], [rb * 0.8, rb * 0.8], 3, col2, mi, cap=False)


def lattice_tri(B, mi, pts_fn, ys, col, col2, rl, rb, low):
    for leg in range(3):
        pipe(B, [pts_fn(y)[leg] for y in ys], [rl] * len(ys), 4, col, mi)
    for i, y in enumerate(ys):
        P = pts_fn(y)
        pipe(B, P + [P[0]], [rb] * 4, 3, col2, mi, cap=False)
        if i + 1 < len(ys) and not (low and i % 2):
            Q = pts_fn(ys[i + 1])
            for leg in range(3):
                pipe(B, [P[leg], Q[(leg + 1) % 3]], [rb, rb], 3, col2, mi, cap=False)


def tri(B, pts, col, mi):
    vv = [B.bm.verts.new(M(*p)) for p in pts]
    f = B.bm.faces.new(vv); B.tag([f], col, mi); f.smooth = False


# ==== lights =====================================================================================================
@pmodel4("lib_lamppost_cpw4", glow=True)
def lamppost(P):
    B, mi, E, me = P.B, P.mi, P.E, P.me
    mcyl(B, 0, 0, 0, 2.2, 2.0, 0.8, 8, IRON, mi)
    mcyl(B, 0, 0.8, 0, 1.7, 1.5, 1.4, 8, IRON_LT, mi)
    mcyl(B, 0, 2.2, 0, 1.5, 1.1, 1.2, 8, IRON, mi)
    for k in range(8):
        a = k / 8 * math.tau
        pipe(B, [(math.cos(a) * 0.9, 3.4, math.sin(a) * 0.9), (math.cos(a) * 0.62, 25.5, math.sin(a) * 0.62)], [0.16, 0.12], 3, IRON_LT, mi, cap=False)
    mcyl(B, 0, 3.4, 0, 0.85, 0.58, 22.6, 8, IRON, mi)
    for y in (3.4, 12.0, 25.6): mcyl(B, 0, y, 0, 1.05, 1.05, 0.6, 8, IRON_LT, mi)
    for s in (-1, 1): pipe(B, [(0, 22.0, 0), (s * 1.2, 23.5, 0), (s * 1.4, 25.2, 0), (s * 0.6, 26.2, 0)], [0.18] * 4, 3, IRON_LT, mi, cap=False)
    mcyl(B, 0, 26.2, 0, 1.2, 1.7, 1.0, 8, IRON, mi)
    for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        pipe(B, [(sx * 1.6, 27.2, sz * 1.6), (sx * 2.0, 32.6, sz * 2.0)], [0.16, 0.16], 3, IRON, mi)
    for s in (-1, 1):
        slab(E, (-1.5, 27.4, s * 1.55), (1.5, 27.4, s * 1.55), (1.9, 32.4, s * 1.95), (-1.9, 32.4, s * 1.95), (0, 0.15, s), 0.05, WARM, me)
        slab(E, (s * 1.55, 27.4, -1.5), (s * 1.55, 27.4, 1.5), (s * 1.95, 32.4, 1.9), (s * 1.95, 32.4, -1.9), (s, 0.15, 0), 0.05, WARM, me)
    mcyl(E, 0, 28.0, 0, 0.7, 0.5, 3.4, 6, hx("#FFF0C8"), me)
    mcyl(B, 0, 32.6, 0, 2.6, 2.4, 0.4, 8, IRON, mi)
    mcyl(B, 0, 33.0, 0, 2.4, 0.5, 2.0, 8, IRON_LT, mi)
    mcyl(B, 0, 35.0, 0, 0.5, 0.25, 0.6, 6, IRON, mi)
    mcyl(B, 0, 35.6, 0, 0.35, 0.0, 1.2, 6, hx("#8A7A40"), mi)


def fencepost(P, lamp):
    B, mi, E, me = P.B, P.mi, P.E, P.me
    mbox(B, -1.3, -0.6, -1.3, 1.3, 0.0, 1.3, METAL_DK, mi)
    for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1)): mcyl(B, sx * 0.95, 0.0, sz * 0.95, 0.18, 0.18, 0.25, 6, METAL_LT, mi)
    for k in range(5): mbox(B, -0.55, k * 1.8, -0.55, 0.55, k * 1.8 + 1.8, 0.55, YELLOW if k % 2 == 0 else BLACK, mi)
    mbox(B, -0.62, 9.0, -0.62, 0.62, 10.0, 0.62, METAL, mi)
    for y in (3.0, 7.0):
        for s in (-1, 1): ring(B, (s * 0.85, y, 0), 0.32, 0.08, 6, 3, METAL_LT, mi, axis="z")
    if lamp:
        mcyl(B, 0, 10.0, 0, 0.75, 0.75, 0.35, 8, METAL_DK, mi)
        mcyl(E, 0, 10.35, 0, 0.62, 0.55, 1.3, 8, AMBER, me)
        mcyl(B, 0, 11.65, 0, 0.7, 0.3, 0.4, 8, METAL_DK, mi)
        for k in range(4):
            a = k / 4 * math.tau + math.pi / 4
            pipe(B, [(math.cos(a) * 0.7, 10.3, math.sin(a) * 0.7), (math.cos(a) * 0.7, 11.7, math.sin(a) * 0.7)], [0.06, 0.06], 3, METAL_DK, mi, cap=False)
    else:
        mcyl(B, 0, 10.0, 0, 0.5, 0.2, 0.6, 4, METAL_DK, mi)


@pmodel4("lib_fencepost_cpw4")
def fencepost_a(P): fencepost(P, False)
@pmodel4("lib_fencelamp_cpw4", glow=True)
def fencelamp(P): fencepost(P, True)


# ==== sea ========================================================================================================
def buoy(P, body, body_dk):
    B, mi, E, me = P.B, P.mi, P.E, P.me
    prof = [(0.9, -3.2), (2.4, -2.6), (3.1, -1.6), (3.3, -0.2), (3.3, 1.2), (3.0, 2.2), (2.2, 2.7), (1.2, 2.9)]
    seg = 14
    secs = [[(math.cos(k / seg * math.tau) * r, y, math.sin(k / seg * math.tau) * r) for k in range(seg)] for r, y in prof]
    def colf(i, j, c):
        y = c[1]
        if y < -0.9: return hx("#3A3428")
        if y < -0.3: return hx("#5A4A34")
        if 0.6 < y < 1.4: return WHITE
        return body if j % 7 else body_dk
    loft(B, secs, colf, mi)
    ring(B, (0, 0.2, 0), 3.45, 0.32, 18, 4, BLACK, mi)
    ring(B, (0, -3.3, 0), 0.55, 0.16, 8, 3, METAL_DK, mi, axis="x")
    for k in range(4): pipe(B, [(0.2 + k * 0.5, -3.8 - k * 0.9, 0.0), (0.4 + k * 0.5, -4.6 - k * 0.9, 0.0)], [0.14, 0.14], 3, METAL_DK, mi)
    for k in range(3):
        a = k / 3 * math.tau + 0.3
        pipe(B, [(math.cos(a) * 1.9, 2.7, math.sin(a) * 1.9), (math.cos(a) * 0.75, 8.6, math.sin(a) * 0.75)], [0.22, 0.18], 4, body_dk, mi)
    for y, r in ((4.6, 1.5), (6.8, 1.05)): ring(B, (0, y, 0), r, 0.12, 9, 3, body_dk, mi)
    for k in range(3):
        a0 = k / 3 * math.tau + 0.3; a1 = a0 + math.tau / 3
        pipe(B, [(math.cos(a0) * 1.9, 2.8, math.sin(a0) * 1.9), (math.cos(a1) * 1.5, 4.6, math.sin(a1) * 1.5)], [0.1, 0.1], 3, body_dk, mi, cap=False)
        pipe(B, [(math.cos(a0) * 1.5, 4.6, math.sin(a0) * 1.5), (math.cos(a1) * 1.05, 6.8, math.sin(a1) * 1.05)], [0.1, 0.1], 3, body_dk, mi, cap=False)
    slab(B, (-1.2, 5.2, 1.1), (1.2, 5.2, 1.1), (1.2, 6.6, 0.4), (-1.2, 6.6, 0.4), (0, 0.45, 1), 0.08, hx("#1E2A44"), mi)
    mbox(B, -0.5, 3.0, -0.5, 0.5, 4.0, 0.5, METAL, mi)
    mcyl(B, 0, 8.6, 0, 0.8, 0.8, 0.3, 8, METAL_DK, mi)
    mcyl(E, 0, 8.9, 0, 0.55, 0.5, 0.9, 8, REDL, me)
    mcyl(B, 0, 9.8, 0, 0.7, 0.3, 0.3, 8, METAL_DK, mi)
    pipe(B, [(0, 10.1, 0), (0, 11.0, 0)], [0.08, 0.08], 3, METAL_LT, mi)
    v = [(0, 12.8, 0), (0.7, 11.9, 0), (0, 11.9, 0.7), (-0.7, 11.9, 0), (0, 11.9, -0.7), (0, 11.0, 0)]
    for (a, b, c) in ((0, 1, 2), (0, 2, 3), (0, 3, 4), (0, 4, 1), (5, 2, 1), (5, 3, 2), (5, 4, 3), (5, 1, 4)):
        tri(B, [v[a], v[b], v[c]], METAL_LT, mi)


@pmodel4("lib_buoy_a_cpw4", glow=True)
def buoy_a(P): buoy(P, hx("#D9561C"), hx("#A8401A"))
@pmodel4("lib_buoy_b_cpw4", glow=True)
def buoy_b(P): buoy(P, hx("#D8B42C"), hx("#A88A22"))


# ==== camp =======================================================================================================
def ridgetent(P, fab, fab_dk):
    B, mi = P.B, P.mi
    rnd = random.Random(SEED + 11)
    L, Wd, H = 12.0, 9.5, 10.6
    n = 6
    for s in (-1, 1):
        secs = []
        for i in range(n + 1):
            x = -L + 2 * L * i / n
            sag = 0.55 * math.sin(math.pi * i / n)
            secs.append([(x, H * (1 - j / 4) - sag * math.sin(math.pi * j / 4), s * (Wd * j / 4 - sag * 0.4 * math.sin(math.pi * j / 4))) for j in range(5)])
        loft(B, secs, lambda i, j, c: fab if (i + j) % 2 else fab_dk, mi, closed=False, caps=(False, False))
    tri(B, [(-L, 0, -Wd), (-L, 0, Wd), (-L, H, 0)], fab_dk, mi)
    tri(B, [(L, 0, -Wd), (L, 0, -0.3), (L, H, 0)], fab_dk, mi)
    tri(B, [(L, 0, 0.3), (L + 2.6, 0, Wd * 0.8), (L + 0.4, H * 0.95, 0.4)], fab, mi)
    tri(B, [(L - 0.2, 0.05, -0.2), (L - 0.2, 0.05, 0.2), (L - 0.2, H * 0.9, 0)], hx("#1A1A1C"), mi)
    pipe(B, [(L + 0.3, H * 0.55, 0.6), (L + 2.2, H * 0.4, Wd * 0.55)], [0.18, 0.18], 4, fab_dk, mi)
    mbox(B, -L - 0.4, 0.0, -Wd - 0.4, L + 0.4, 0.15, Wd + 0.4, hx("#2E3A30"), mi)
    for x in (-L - 0.3, L + 0.3):
        sx = 1 if x > 0 else -1
        pipe(B, [(x, 0, 0), (x, H + 1.4, 0)], [0.16, 0.14], 4, METAL_LT, mi)
        pipe(B, [(x, H + 1.2, 0), (x + sx * 7.5, 0.05, 0)], [0.03, 0.03], 3, hx("#D0CCB8"), mi, cap=False)
        mbox_c(B, x + sx * 7.6, 0.25, 0, 0.18, 0.6, 0.18, METAL_DK, mi)
    pipe(B, [(-L - 0.6, H + 0.05, 0), (L + 0.6, H + 0.05, 0)], [0.12, 0.12], 4, METAL_LT, mi)
    for i in range(n + 1):
        x = -L + 2 * L * i / n
        for s in (-1, 1):
            mbox_c(B, x, 0.2, s * (Wd + 0.9), 0.14, 0.5, 0.14, METAL_DK, mi)
            if i in (1, n - 1): pipe(B, [(x, H * 0.55, s * Wd * 0.47), (x, 0.05, s * (Wd + 4.5))], [0.03, 0.03], 3, hx("#D0CCB8"), mi, cap=False)
    c = M(L + 3.4, 1.6, -4.0)
    B.blob((c.x, c.y, c.z), (1.3, 1.0, 1.7), 1, 1.0, hx("#3E4A5E"), mi, rnd=rnd, amp=0.12, smooth=False)
    mcyl(B, L + 2.0, 0.6, -6.2, 0.6, 0.6, 3.0, 8, hx("#6A2E24"), mi, axis="x")


@pmodel4("lib_ridgetent_a_cpw4")
def ridgetent_a(P): ridgetent(P, hx("#A68A52"), hx("#8A7244"))
@pmodel4("lib_ridgetent_b_cpw4")
def ridgetent_b(P): ridgetent(P, hx("#5E6E4C"), hx("#4C5A3E"))


@pmodel4("lib_scope_cpw4")
def scope(P):
    B, mi = P.B, P.mi
    for k in range(3):
        a = k / 3 * math.tau + math.pi / 6
        foot = (math.cos(a) * 6.0, 0.0, math.sin(a) * 6.0)
        knee = (math.cos(a) * 3.0, 7.5, math.sin(a) * 3.0)
        pipe(B, [foot, knee], [0.32, 0.36], 4, WOOD, mi)
        pipe(B, [knee, (math.cos(a) * 0.9, 13.4, math.sin(a) * 0.9)], [0.36, 0.4], 4, WOOD_LT, mi)
        mcyl(B, foot[0], -0.1, foot[2], 0.25, 0.05, 0.5, 4, METAL_DK, mi)
        mbox_c(B, knee[0], 7.5, knee[2], 0.9, 0.5, 0.9, METAL_DK, mi)
        b = a + math.tau / 3
        pipe(B, [(math.cos(a) * 3.4, 6.2, math.sin(a) * 3.4), (0, 5.6, 0), (math.cos(b) * 3.4, 6.2, math.sin(b) * 3.4)], [0.1] * 3, 3, METAL_LT, mi, cap=False)
    mcyl(B, 0, 13.3, 0, 1.6, 1.6, 0.6, 10, METAL_DK, mi)
    mcyl(B, 0, 13.9, 0, 0.8, 0.8, 1.2, 8, METAL, mi)
    for s in (-1, 1): mbox(B, -0.4, 14.6, s * 1.5 - 0.25, 0.4, 17.4, s * 1.5 + 0.25, METAL_DK, mi)
    el = math.radians(37.0)
    d = Vector((math.cos(el), math.sin(el), 0.0))
    back = Vector((0, 17.0, 0)) - d * 4.0
    pipe(B, [tuple(back), tuple(back + d * 11.0)], [1.15, 1.15], 12, SCOPE_W, mi)
    pipe(B, [tuple(back + d * 11.0), tuple(back + d * 14.0)], [1.35, 1.35], 12, BLACK, mi)
    for t in (2.0, 6.0): pipe(B, [tuple(back + d * t), tuple(back + d * (t + 0.5))], [1.25, 1.25], 12, BLACK, mi)
    eye = back - d * 1.6
    pipe(B, [tuple(back), tuple(eye)], [0.5, 0.4], 8, METAL_DK, mi)
    pipe(B, [tuple(eye), tuple(eye + Vector((0, -1.0, 0)))], [0.3, 0.38], 8, BLACK, mi)
    fb = back + d * 2.0 + Vector((0, 1.5, 0.6))
    pipe(B, [tuple(fb), tuple(fb + d * 3.0)], [0.35, 0.35], 6, METAL_DK, mi)
    mbox(B, 1.0, 0.0, 2.5, 4.6, 1.8, 4.6, hx("#2E3A2E"), mi)
    mbox(B, 2.4, 1.8, 3.3, 3.2, 2.1, 3.8, METAL_LT, mi)


# ==== observatory ================================================================================================
@pmodel4("lib_telescope_cpw4")
def telescope(P):
    B, mi = P.B, P.mi
    mcyl(B, 0, 0, 0, 2.6, 2.0, 1.2, 10, CONC_DK, mi)
    mcyl(B, 0, 1.2, 0, 1.5, 1.2, 7.4, 10, CONC, mi)
    mcyl(B, 0, 8.6, 0, 1.6, 1.6, 0.5, 10, METAL_DK, mi)
    for k in range(4): mcyl(B, math.cos(k * math.pi / 2) * 1.3, 0.9, math.sin(k * math.pi / 2) * 1.3, 0.18, 0.18, 0.4, 6, METAL_LT, mi)
    lat = math.radians(38.0)
    ax = Vector((-math.cos(lat), math.sin(lat), 0))
    base = Vector((0, 9.6, 0))
    pipe(B, [tuple(base - ax * 1.0), tuple(base + ax * 2.2)], [1.0, 1.0], 8, hx("#3A3E46"), mi)
    pivot = base + ax * 2.2
    dec = Vector((0, 0, 1))
    pipe(B, [tuple(pivot - dec * 1.0), tuple(pivot + dec * 1.4)], [0.7, 0.7], 8, METAL_DK, mi)
    cw0 = pivot - dec * 1.0
    pipe(B, [tuple(cw0), tuple(cw0 - dec * 4.5)], [0.22, 0.22], 6, METAL_LT, mi)
    for t in (2.6, 3.7): pipe(B, [tuple(cw0 - dec * t), tuple(cw0 - dec * (t + 0.9))], [1.0, 1.0], 10, METAL_DK, mi)
    el = math.radians(42.0)
    d = Vector((math.cos(el), math.sin(el), 0))
    back = pivot + dec * 2.0 - d * 5.0
    pipe(B, [tuple(back), tuple(back + d * 12.0)], [1.9, 1.7], 14, SCOPE_W, mi)
    pipe(B, [tuple(back + d * 12.0), tuple(back + d * 14.6)], [1.95, 1.95], 14, BLACK, mi)
    for t in (1.0, 4.4, 7.8): pipe(B, [tuple(back + d * t), tuple(back + d * (t + 0.6))], [1.98, 1.95], 14, hx("#3A3C42"), mi)
    pipe(B, [tuple(back - d * 0.6), tuple(back)], [1.7, 1.85], 14, METAL_DK, mi)
    pipe(B, [tuple(back - d * 0.6), tuple(back - d * 2.2)], [0.55, 0.45], 8, METAL_DK, mi)
    pipe(B, [tuple(back - d * 2.2), tuple(back - d * 2.2 + Vector((0, -1.0, 0)))], [0.32, 0.4], 8, BLACK, mi)
    fb = back + d * 3.0 + Vector((0, 2.3, 0.8))
    pipe(B, [tuple(fb), tuple(fb + d * 4.0)], [0.45, 0.45], 8, METAL_DK, mi)
    mbox(B, 1.2, 4.0, -1.6, 2.4, 6.4, -1.0, hx("#2A2C30"), mi)


@pmodel4("lib_dish_cpw4", glow=True)
def dish(P):
    B, mi, E, me = P.B, P.mi, P.E, P.me
    seg = 20
    mcyl(B, 0, 0, 0, 6.0, 5.0, 1.5, 10, CONC_DK, mi)
    mcyl(B, 0, 1.5, 0, 4.6, 3.6, 22.5, 10, hx("#9A9CA0"), mi)
    mbox(B, -1.4, 1.5, 4.25, 1.4, 6.8, 4.55, METAL_DK, mi)
    for k in range(3): mbox(B, -1.6, 12 + k * 1.2, -4.0, 1.6, 12.5 + k * 1.2, -3.8, METAL_DK, mi)
    mcyl(B, 0, 24.0, 0, 4.4, 4.4, 1.0, 16, METAL_DK, mi)
    mcyl(B, 0, 25.0, 0, 3.6, 3.6, 2.0, 12, hx("#B0B2B6"), mi)
    for s in (-1, 1):
        hexa(B, [(-2.0, 27.0, s * 3.0), (2.0, 27.0, s * 3.0), (2.0, 27.0, s * 4.2), (-2.0, 27.0, s * 4.2),
                 (-1.0, 40.0, s * 3.0), (1.0, 40.0, s * 3.0), (1.0, 40.0, s * 4.2), (-1.0, 40.0, s * 4.2)], hx("#B0B2B6"), mi)
    pipe(B, [(0, 40.0, -4.6), (0, 40.0, 4.6)], [1.0, 1.0], 8, METAL_DK, mi)
    tilt = math.radians(20.0)
    up = Vector((math.sin(tilt), math.cos(tilt), 0)); xx = Vector((math.cos(tilt), -math.sin(tilt), 0)); zz = Vector((0, 0, 1))
    O = Vector((0, 41.5, 0))
    R, F = 30.0, 26.0
    def P3(r, a, off=0.0):
        return tuple(O + xx * (math.cos(a) * r) + zz * (math.sin(a) * r) + up * (r * r / (4 * F) + off))
    rings_r = [2.5, 8, 14, 20, 25.5, 30]
    loft(B, [[P3(r, k / seg * math.tau) for k in range(seg)] for r in rings_r], lambda i, j, c: hx("#E2E2E0") if (i + j) % 2 else hx("#CFCFCC"), mi, closed=True, caps=(True, False))
    loft(B, [[P3(r, k / seg * math.tau, -0.7) for k in range(seg)] for r in rings_r], lambda i, j, c: hx("#8E9094"), mi, closed=True, caps=(True, False))
    for k in range(seg):
        a0, a1 = k / seg * math.tau, (k + 1) / seg * math.tau
        slab(B, P3(R, a0), P3(R, a1), P3(R, a1, -0.7), P3(R, a0, -0.7), tuple(xx), 0.01, hx("#A8AAAE"), mi)
        if k % 2 == 0: pipe(B, [P3(3, a0, -0.8), P3(16, a0, -1.6), P3(29, a0, -0.9)], [0.35, 0.3, 0.25], 3, METAL, mi, cap=False)
    for k in range(4):
        a = k / 4 * math.tau + math.pi / 4
        pipe(B, [P3(14, a, -1.2), (0, 40.0, 0)], [0.3, 0.3], 3, METAL_DK, mi, cap=False)
    focus = O + up * F
    for k in range(4):
        pipe(B, [P3(24, k / 4 * math.tau, 0.2), tuple(focus - up * 1.5)], [0.35, 0.25], 4, hx("#B8BABE"), mi)
    pipe(B, [tuple(focus - up * 2.5), tuple(focus + up * 0.8)], [1.4, 1.1], 10, hx("#D8D8D4"), mi)
    pipe(B, [tuple(focus + up * 0.8), tuple(focus + up * 1.6)], [0.4, 0.4], 6, METAL_DK, mi)
    c = focus + up * 2.2
    mcyl(E, c.x, c.y - 0.6, c.z, 0.7, 0.6, 1.2, 8, REDL, me)


@pmodel4("lib_weathermast_cpw4")
def weathermast(P):
    B, mi = P.B, P.mi
    mbox(B, -2.4, 0, -2.4, 2.4, 0.8, 2.4, CONC, mi)
    mcyl(B, 0, 0.8, 0, 1.2, 0.6, 62.0, 8, hx("#B4B6BA"), mi)
    for y in (14, 30, 46, 58): mcyl(B, 0, y, 0, 0.95 - y * 0.005, 0.95 - y * 0.005, 0.8, 8, METAL_DK, mi)
    mbox(B, -8.0, 60.0, -0.4, 8.0, 61.0, 0.4, METAL, mi)
    mcyl(B, -7.4, 61.0, 0, 0.2, 0.2, 2.2, 6, METAL_DK, mi)
    for k in range(3):
        a = k / 3 * math.tau
        e = (-7.4 + math.cos(a) * 1.8, 63.2, math.sin(a) * 1.8)
        pipe(B, [(-7.4, 63.2, 0), e], [0.08, 0.08], 3, METAL_DK, mi, cap=False)
        c = M(*e)
        B.blob((c.x, c.y, c.z), (0.55, 0.55, 0.45), 1, 1.0, hx("#2A2A2C"), mi, smooth=False)
    mcyl(B, 7.4, 61.0, 0, 0.2, 0.2, 1.6, 6, METAL_DK, mi)
    pipe(B, [(4.8, 62.8, 0), (10.4, 62.8, 0)], [0.12, 0.12], 4, METAL_DK, mi)
    tri(B, [(4.6, 62.8, 0), (3.2, 64.2, 0), (3.2, 61.4, 0)], REDW, mi)
    for k in range(5): mbox(B, 1.0, 22.0 + k * 0.8, -1.6, 5.0, 22.5 + k * 0.8, 1.6, WHITE if k % 2 else hx("#C8C6BE"), mi)
    mbox(B, 0.8, 26.0, -1.8, 5.2, 26.5, 1.8, WHITE, mi)
    slab(B, (-4.5, 34.0, 0.5), (-1.2, 34.0, 0.5), (-1.2, 36.5, 2.2), (-4.5, 36.5, 2.2), (0, 0.6, 1), 0.08, hx("#1E2A44"), mi)
    mbox(B, -1.0, 10.0, 0.9, 1.0, 13.0, 2.0, hx("#5A6068"), mi)


# ==== masts ======================================================================================================
@pmodel4("lib_mast_cpw4", glow=True, lod=True)
def mast(P):
    B, mi, E, me = P.B, P.mi, P.E, P.me
    low = P.low
    lattice_sq(B, mi, 0.0, 84.0, 3.4, 1.0, 7 if low else 14, LATT, LATT_DK, 0.32, 0.12, low)
    for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1)): mbox_c(B, sx * 3.4, 0.0, sz * 3.4, 1.6, 1.6, 1.6, CONC_DK, mi)
    mbox(B, -3.6, 59.6, -3.6, 3.6, 60.2, 3.6, METAL_DK, mi)
    if not low:
        for s in (-1, 1):
            pipe(B, [(-3.6, 61.6, s * 3.6), (3.6, 61.6, s * 3.6)], [0.08, 0.08], 3, YELLOW, mi, cap=False)
            pipe(B, [(s * 3.6, 61.6, -3.6), (s * 3.6, 61.6, 3.6)], [0.08, 0.08], 3, YELLOW, mi, cap=False)
        for k in range(28): pipe(B, [(3.0 - k * 0.07, 2 + k * 2, -3.4 + k * 0.07), (3.0 - k * 0.07, 2 + k * 2, -2.6 + k * 0.07)], [0.06, 0.06], 3, LATT_DK, mi, cap=False)
    for sx in (-1, 1):
        pipe(B, [(sx * 1.0, 60.2, 0), (sx * 7.0, 60.2, 0)], [0.25, 0.25], 4, METAL_DK, mi)
        for k in range(1 if low else 5): mcyl(B, sx * 6.4, 57.2 + k * 0.55, 0, 0.6, 0.6, 0.3, 8, hx("#8A7A5C"), mi)
        pipe(B, [(sx * 6.4, 57.0, 0), (sx * 6.4, 60.2, 0)], [0.12, 0.12], 3, METAL_DK, mi, cap=False)
    pipe(B, [(0, 84.0, 0), (0, 92.0, 0)], [0.35, 0.12], 6, hx("#B48A4A"), mi)
    mcyl(B, 0, 84.0, 0, 1.2, 1.0, 0.6, 8, METAL_DK, mi)
    mcyl(E, 0, 92.0, 0, 0.6, 0.0, 1.4, 6, hx("#FFF2A0"), me)
    for y in (44.0, 82.0): mcyl(E, 0, y, 3.0 - y * 0.024, 0.5, 0.5, 0.9, 6, REDL, me)


@pmodel4("lib_maststub_cpw4", glow=True)
def maststub(P):
    B, mi, E, me = P.B, P.mi, P.E, P.me
    lattice_sq(B, mi, 0.0, 11.0, 3.4, 3.1, 2, LATT, LATT_DK, 0.34, 0.12, False)
    for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        mbox_c(B, sx * 3.4, 0.0, sz * 3.4, 1.6, 1.6, 1.6, CONC_DK, mi)
        pipe(B, [(sx * 3.1, 11.0, sz * 3.1), (sx * 3.6, 13.2, sz * 2.6), (sx * 4.6, 14.0, sz * 1.6)], [0.3, 0.26, 0.16], 4, LATT_DK, mi)
    for k in range(4):
        a = k * 1.7
        pipe(B, [(math.cos(a) * 3.0, 13.5, math.sin(a) * 3.0), (math.cos(a) * 4.0, 15.0 + k * 0.4, math.sin(a) * 3.6)], [0.08, 0.04], 3, hx("#1A1A1C"), mi, cap=False)
    mcyl(E, 4.6, 14.0, 1.6, 0.5, 0.0, 0.8, 6, hx("#BFE0FF"), me)


@pmodel4("lib_radiomast_cpw4", glow=True, lod=True)
def radiomast(P):
    B, mi, E, me = P.B, P.mi, P.E, P.me
    low = P.low
    kink, bend = 112.0, math.radians(16.0)
    def axis(y):
        if y <= kink: return Vector((0, y, 0))
        t = y - kink
        return Vector((math.sin(bend) * t, kink + math.cos(bend) * t, 0))
    def pts(y):
        c = axis(y)
        r = 4.2 - y * 0.014
        return [tuple(c + Vector((math.cos(a) * r, 0, math.sin(a) * r))) for a in (0.0, math.tau / 3, 2 * math.tau / 3)]
    step = 16.0 if low else 8.0
    ys = [i * step for i in range(int(kink / step) + 1)]
    if ys[-1] < kink: ys.append(kink)
    lattice_tri(B, mi, pts, ys, REDW, LATT, 0.3, 0.1, low)
    lattice_tri(B, mi, pts, [kink + i * step for i in range(int(48 / step) + 1)], WHITE, LATT, 0.26, 0.09, low)
    for y in ys[:: (2 if low else 4)]:
        for p in pts(y): mcyl(B, p[0], y, p[2], 0.42, 0.42, 2.0, 6, REDW if int(y / 16) % 2 == 0 else WHITE, mi)
    for sx in (0, 1, 2):
        p = pts(0)[sx]; mbox_c(B, p[0], 0.0, p[2], 2.0, 1.6, 2.0, CONC_DK, mi)
    for k in range(3):
        a = k / 3 * math.tau + math.pi / 3
        mbox_c(B, math.cos(a) * 4.2, 96.0, math.sin(a) * 4.2, 1.2, 7.0, 1.2, hx("#D8D8D4"), mi, yaw=a)
    if not low:
        pipe(B, [(0, 72.0, 0), (6.5, 72.0, 0)], [0.25, 0.25], 4, METAL_DK, mi)
        secs = [[(6.6 + (r * r) / 9.0, 72.0 + math.cos(k / 10 * math.tau) * r, math.sin(k / 10 * math.tau) * r) for k in range(10)] for r in (0.4, 1.6, 2.8)]
        loft(B, secs, lambda i, j, c: hx("#DCDCD8"), mi, closed=True, caps=(True, False))
    top = axis(160.0)
    pipe(B, [tuple(top), tuple(top + Vector((math.sin(bend), math.cos(bend), 0)) * 6.0)], [0.3, 0.1], 5, METAL_LT, mi)
    for y in (40.0, 80.0, 120.0):
        for p in pts(y)[:2]: mcyl(E, p[0], y + 0.6, p[2], 0.55, 0.55, 0.9, 6, REDL, me)
    mcyl(E, top.x, top.y + 0.4, top.z, 0.9, 0.8, 1.6, 8, REDL, me)


LIMIT = 60000


def export_parts(name):
    p, tris = export(name)
    size = os.path.getsize(p)
    if size <= LIMIT:
        return [(name, p, tris)]
    os.remove(p)
    src = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]
    n = len(src.data.polygons)
    k = int(math.ceil(size / (LIMIT * 0.85)))
    out = []
    for i in range(k):
        a, b = n * i // k, n * (i + 1) // k
        bm = bmesh.new(); bm.from_mesh(src.data); bm.faces.ensure_lookup_table()
        bmesh.ops.delete(bm, geom=[f for j, f in enumerate(bm.faces) if j < a or j >= b], context="FACES_ONLY")
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
        nm = name if i == 0 else name[:-5] + "_" + "bcdefghijk"[i - 1] + name[-5:]
        me = bpy.data.meshes.new(nm); bm.to_mesh(me); bm.free()
        for m in src.data.materials: me.materials.append(m)
        ob = bpy.data.objects.new(nm, me); bpy.context.scene.collection.objects.link(ob)
        for o in bpy.context.scene.objects: o.select_set(o == ob)
        path = os.path.join(OUT, nm + ".glb")
        kw = dict(filepath=path, export_format="GLB", export_yup=True, export_apply=True, export_animations=False, export_skins=False,
                  export_extras=False, export_cameras=False, export_lights=False, export_materials="EXPORT", export_texcoords=False, use_selection=True)
        try:
            bpy.ops.export_scene.gltf(export_vertex_color="ACTIVE", **kw)
        except TypeError:
            bpy.ops.export_scene.gltf(export_colors=True, **kw)
        print("EXPORTED", nm, os.path.getsize(path), "bytes", b - a, "faces (part)")
        out.append((nm, path, b - a))
    return out


manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_cpworld4.py", "seed": SEED,
            "units": "code units of the montage, +Y up", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    try:
        fn()
    except Exception as ex:
        import traceback; traceback.print_exc(); print("FAILED", name, ex); continue
    for nm, p, tris in export_parts(name):
        manifest["assets"][nm] = {"faces": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_cpworld4_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
