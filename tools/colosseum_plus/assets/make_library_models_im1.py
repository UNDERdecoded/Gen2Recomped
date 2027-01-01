# COLOSSEUM+ asset library (IM1, 2026-12-31; user: "Make sure indoors of the buildings match the outdoor shapes and styles etc"):
# the INSIDES of buildings whose room did not look like the building. ORIGINAL models (no disc data, no game art; seeded).
#   * lib_obs_hall_im1      the GREAT DOME inside: round ashlar drum, book galleries, catwalks, dome ribs, the slit open to the night
#   * lib_league_*_im1      the ORRE LEAGUE inside: marble columns, leaded sun windows, the red and gold frieze
#   * lib_sigbox_hall_im1   the SIGNAL BOX inside: the patched orange tower, its gallery and ladder
# A hall model is floor and walls together (low on the camera's side, z+); the room's ground record keeps the collision, so every level,
# ramp and block below repeats the numbers of data/rooms/<room>.lua. Game x, y (up), z = Blender X, Z, -Y.
#   blender.exe -b --factory-startup --python make_library_models_im1.py -- <outdir> [name,name,...]
import os, sys
_hi = os.path.dirname(os.path.abspath(__file__)); _ri = lambda n: open(os.path.join(_hi, n), encoding="utf-8").read()
_mo = _ri("make_library_models_mo1.py"); exec(_mo.split('\nexec("manifest = "')[0])
MODELS.clear(); SEEDIM = 9401

_fin = Builder.finish
def _finish(B, name, **k):                                                 # plain-colour faces share one texture point (their corners merge: a third of the file)
    for f in B.bm.faces:
        if f.material_index < len(B.mats) and B.mats[f.material_index].name.endswith('_vc'):
            for l in f.loops: l[B.uv].uv = (0.5, 0.5)
    return _fin(B, name, **k)
Builder.finish = _finish

# ---- helpers in game space ------------------------------------------------------------------------------------------------------
def G(x, y, z): return Vector((x, -z, y))
def gn(x, y, z): return (x, -z, y)
def gface(B, pts, want, col, mi, s=0.02, uvs=None):
    P = [G(*p) for p in pts]; w = Vector(gn(*want))
    if uvs is None:
        ax = max(range(3), key=lambda k: abs(w[k])); uvs = [((p.x, p.y) if ax == 2 else (p.y, p.z) if ax == 0 else (p.x, p.z)) for p in P]; uvs = [(u * s, v * s) for u, v in uvs]
    return face(B, P, w, col, mi, uvs)
def gbox(B, x0, z0, x1, z1, y0, y1, col, mi, s=0.02, top=None, tmi=None, sides="nsew", ts=None):
    """an upright box: side faces + top (its own colour / material)"""
    if "s" in sides: gface(B, [(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], (0, 0, 1), col, mi, s)
    if "n" in sides: gface(B, [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)], (0, 0, -1), col, mi, s)
    if "e" in sides: gface(B, [(x1, y0, z0), (x1, y0, z1), (x1, y1, z1), (x1, y1, z0)], (1, 0, 0), col, mi, s)
    if "w" in sides: gface(B, [(x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0)], (-1, 0, 0), col, mi, s)
    if top is not False: gface(B, [(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)], (0, 1, 0), top or col, tmi if tmi is not None else mi, ts or s)
def gbev(B, x0, z0, x1, z1, y0, y1, col, mi, bevel=0.6, uvs=0.4): return bx(B, ((x0 + x1) / 2, -(z0 + z1) / 2, (y0 + y1) / 2), (x1 - x0, z1 - z0, y1 - y0), col, mi, bevel=bevel, segs=1, uvs=uvs)
def wallM(x, y, z, nx, nz):
    """a frame on a wall: x = right, -y = out of the wall, z = up; (nx, nz) = the wall's normal in game space"""
    out = Vector((nx, -nz, 0)).normalized(); r = Vector((0, 0, 1)).cross(-out).normalized() * -1; m = Matrix((r, -out, Vector((0, 0, 1)))).transposed()
    if m.determinant() < 0: r = -r; m = Matrix((r, -out, Vector((0, 0, 1)))).transposed()
    return Matrix.Translation(G(x, y, z)) @ m.to_4x4()

def tex_books(name, seed, w=192, h=128):
    """three shelves of bound books: leather spines of many heights, gilt bands, a leaning one here and there, dark behind"""
    rnd = random.Random(seed); C = [hx(c) for c in ("#7E2F2A", "#2F4A66", "#3E5C40", "#8A6A34", "#5A3A5C", "#B79A62", "#4A3024", "#2C5C60", "#A0502E")]; rows = []
    for r in range(3):
        x, L = 0, []
        while x < w - 3: bw = rnd.randint(5, 11); L.append((x, bw, rnd.uniform(0.62, 0.9), rnd.choice(C), rnd.random(), rnd.uniform(0.8, 1.12))); x += bw
        rows.append(L)
    def fn(x, y):
        r = min(2, y * 3 // h); fy = (y * 3 / h) % 1
        if fy < 0.09 or fy > 0.97: g = 0.8 if fy < 0.06 else 0.45; return (0.46 * g, 0.31 * g, 0.19 * g)
        for a, bw, hh, c, t, g in rows[r]:
            if a <= x < a + bw:
                if t < 0.05 or fy > 0.09 + hh * 0.9: return (0.10, 0.07, 0.06)
                e = min(x - a, a + bw - 1 - x); k = g * (0.62 if e == 0 else 0.9 if e == 1 else 1.06); q = (fy - 0.09) / (hh * 0.9)
                if (0.76 < q < 0.80 or 0.16 < q < 0.20) and t < 0.7: return (0.80 * k, 0.64 * k, 0.32 * k)
                return [min(1, v * k * 1.25) for v in c[:3]]
        return (0.08, 0.06, 0.05)
    return image(name, w, h, fn)

def tex_boards(name, a, b, seed, n=6, w=128, h=128):
    def fn(x, y):
        r = y * n // h; fy = (y * n / h) % 1; t = hash1(r, seed, 1); q = (x / w + t) % 1; j = abs(q - 0.5) < 0.008; g = 0.86 + 0.24 * t + 0.10 * noise.noise(Vector((math.cos(x / w * tau) * 0.8 + r * 3, math.sin(x / w * tau) * 0.8, y * 0.35)))
        if fy < 0.07 or j: g *= 0.5
        return [v * g for v in mixc(a, b, t * 0.8)]
    return image(name, w, h, fn)

def tex_flags(name, a, b, seed, n=4, w=160, h=160):
    """worn stone flags, tight dark joints"""
    def fn(x, y):
        r = y * n // h; xx = x * n / w + (0.5 if r % 2 else 0); c = int(xx) % n; fx, fy = xx % 1, (y * n / h) % 1; t = hash1(r, c, seed); u, v = x / w * tau, y / h * tau; P = Vector((math.cos(u), math.sin(u), math.cos(v) + seed)) * 1.7 + Vector((math.sin(v) * 1.7, 0, 0)); n1, n2 = noise.noise(P), noise.noise(P * 5); e = min(fx, 1 - fx, fy, 1 - fy) + 0.012 * n2
        g = 0.90 + 0.14 * t + 0.10 * n1 + 0.07 * n2
        if e < 0.025: g *= 0.55
        elif e < 0.05: g *= 0.88
        return [k * g for k in mixc(a, b, 0.5 + 0.6 * n1 + 0.3 * (t - 0.5))]
    return image(name, w, h, fn)

def tex_night(name, seed, w=64, h=128):
    """old leaded panes with the night behind them: deep blue, a few stars"""
    def fn(x, y):
        X, Y = x / w, y / h; lead = min((X * 4) % 1, 1 - (X * 4) % 1) < 0.07 or min((Y * 7) % 1, 1 - (Y * 7) % 1) < 0.05
        if lead: return (0.12, 0.11, 0.12)
        t = hash1(int(X * 4), int(Y * 7), seed); c = mixc((0.10, 0.16, 0.36), (0.26, 0.40, 0.72), Y * 0.7 + t * 0.35); return (1, 1, 0.92) if hash1(x, y, seed) > 0.985 else c
    return image(name, w, h, fn)

# ---- the Great Dome's inside ----------------------------------------------------------------------------------------------------
@model
def lib_obs_hall_im1():
    """data/rooms/lq13_dome.lua: centre (0, -10) = the telescope's pier, inner radius 212; catwalks 26, dais 6, shelf 36, drum 96"""
    nm = "im1_obs"; rnd = random.Random(SEEDIM); B = Builder(); R, HH, LOW, CZ = 212.0, 96.0, 12.0, -10.0; N = 96
    ash = B.mat(material(nm + "_ashlar", tex_ashlar(nm + "_ashlar", hx("#E6DAC4"), hx("#C8B698"), hx("#F2EADA"), 31, 6, 4, 192, 192))); flo = B.mat(material(nm + "_flags", tex_flags(nm + "_flags", hx("#A9A79F"), hx("#8C8E92"), 12)))
    oak = B.mat(material(nm + "_oak", tex_boards(nm + "_oak", hx("#A9774A"), hx("#7C5232"), 4))); pla = B.mat(material(nm + "_shell", tex_paint(nm + "_shell", 9))); boo = B.mat(material(nm + "_books", tex_books(nm + "_books", 3))); nig = B.mat(material(nm + "_night", tex_night(nm + "_night", 8))); mi = B.mat(material(nm + "_vc"))
    ST, STD, STL, BRS, BRSD, NAV, STE, STED = hx("#E9DEC8"), hx("#B9A98C"), hx("#F6F0E2"), hx("#C8963E"), hx("#7E5A26"), hx("#24355E"), hx("#8E98A6"), hx("#4A525E")
    def P(a, r, y): return (math.cos(a) * r, y, CZ + math.sin(a) * r)          # a = pi / 2 is the camera's side (south), -pi / 2 the slit (north)
    def h(a): t = max(0.0, min(1.0, (math.sin(a) + 0.05) / 0.5)); t = t * t * (3 - 2 * t); return HH + (LOW - HH) * t
    def xw(z, r=R): q = r * r - (z - CZ) ** 2; return math.sqrt(q) if q > 0 else 0.0
    south = math.pi / 2; doorA = 17.0 / R
    # the floor: flags in rings round the pier, a night-blue ring with the brass stars of the sky, a sixteen-point star
    rr = [0.001, 40, 74, 77, 101, 104, 140, 176, 216]
    for k in range(8):
        for i in range(48):
            a0, a1 = i / 48 * tau, (i + 1) / 48 * tau; Q = [P(a0, rr[k], 0), P(a0, rr[k + 1], 0), P(a1, rr[k + 1], 0), P(a1, rr[k], 0)]
            m, c = (mi, BRS) if k in (2, 4) else (mi, NAV) if k == 3 else (flo, gr(1.0 if k % 2 else 0.92)); uv = [(i * 0.25 * (1 + k // 5), rr[k] * 0.016), (i * 0.25 * (1 + k // 5), rr[k + 1] * 0.016), ((i + 1) * 0.25 * (1 + k // 5), rr[k + 1] * 0.016), ((i + 1) * 0.25 * (1 + k // 5), rr[k] * 0.016)]
            gface(B, Q, (0, 1, 0), c, m, 0.016, uv if k else None)
    for k in range(16):
        a = k * tau / 16; r1 = 72 if k % 4 == 0 else 66 if k % 2 == 0 else 58; w = 0.085
        for s in (-1, 1): gface(B, [P(a, 40, 0.12), P(a, r1, 0.12), P(a + s * w, 44, 0.12)], (0, 1, 0), BRS if (s > 0) == (k % 2 == 0) else (NAV if k % 2 == 0 else STD), mi)
    for k in range(44):
        a = k / 44 * tau + rnd.uniform(-0.04, 0.04); r = rnd.uniform(81, 97); q = rnd.uniform(0.9, 2.3); L = [P(a, r, 0.12)]; c = P(a, r, 0.12); pts = [(c[0] + math.cos(j * tau / 8) * (q if j % 2 == 0 else q * 0.36), 0.12, c[2] + math.sin(j * tau / 8) * (q if j % 2 == 0 else q * 0.36)) for j in range(8)]
        for j in range(8): gface(B, [c, pts[j], pts[(j + 1) % 8]], (0, 1, 0), hx("#F2D88E"), mi)
    # the way in through the thick wall: flags fading to the dark
    for k in range(5): z0, z1 = 148 + k * 13, 161 + k * 13; v = (0.95, 0.72, 0.46, 0.24, 0.08)[k]; gface(B, [(-16, 0.05, z0), (16, 0.05, z0), (16, 0.05, z1), (-16, 0.05, z1)], (0, 1, 0), gr(v), flo)
    # the dais round the pier: two courses, a brass edge, three steps
    gbox(B, -46, -58, 46, 32, 0, 4.6, STD, ash, 0.024); gbox(B, -47, -59, 47, 33, 4.6, 6.0, ST, ash, 0.024, gr(1.02), flo)
    for x0, z0, x1, z1 in ((-45, -57, 45, -55.4), (-45, 29.4, 45, 31), (-45, -57, -43.4, 31), (43.4, -57, 45, 31)): gface(B, [(x0, 6.08, z0), (x1, 6.08, z0), (x1, 6.08, z1), (x0, 6.08, z1)], (0, 1, 0), BRS, mi)
    for i in range(40):
        a0, a1 = i / 40 * tau, (i + 1) / 40 * tau
        for r0, r1, c in ((29, 31, BRS), (31, 38, NAV), (38, 39.5, BRS)): gface(B, [P(a0, r0, 6.1), P(a0, r1, 6.1), P(a1, r1, 6.1), P(a1, r0, 6.1)], (0, 1, 0), c, mi)
    for k in range(3): gbox(B, -18, 32 + k * 5.33, 18, 37.33 + k * 5.33, 0, 6 - k * 2 - 0.6, ST, ash, 0.024, gr(1.05), flo)
    # the catwalks: oak boards on an ashlar arcade, a brass nosing
    LV = [(-150, -150, -112, 96, "e"), (-112, -150, -96, -122, "es"), (-96, -150, -80, -136, "es"), (96, -150, 112, -122, "ws"), (80, -150, 96, -136, "ws"), (-112, 24, -96, 58, "ens"), (112, -150, 150, 96, "ws")]
    for x0, z0, x1, z1, sd in LV:
        gbox(B, x0, z0, x1, z1, 0, 23.6, WHITE, ash, 0.024, False, None, sd); gbox(B, x0 - (0.8 if "w" in sd else 0), z0 - (0.8 if "n" in sd else 0), x1 + (0.8 if "e" in sd else 0), z1 + (0.8 if "s" in sd else 0), 23.4, 26, ST, ash, 0.03, WHITE, oak, sd, 0.03)
    gbox(B, -150, -192, 150, -150, 0, 23.6, WHITE, ash, 0.024, False, None, "s"); gbox(B, -xw(-190) - 40, -192, xw(-190) + 40, -149.2, 23.4, 26, ST, ash, 0.03, WHITE, oak, "s", 0.03)
    def edge(a, b, n):                                                         # brass nosing along a catwalk's edge
        gface(B, [(a[0], 26.08, a[1]), (b[0], 26.08, b[1]), (b[0] - n[0] * 1.6, 26.08, b[1] - n[1] * 1.6), (a[0] - n[0] * 1.6, 26.08, a[1] - n[1] * 1.6)], (0, 1, 0), BRS, mi)
    edge((-111.2, -122), (-111.2, 24), (1, 0)); edge((-111.2, 58), (-111.2, 96), (1, 0)); edge((111.2, -122), (111.2, 96), (-1, 0)); edge((-80, -149.2), (80, -149.2), (0, 1)); edge((112, 96.8), (150, 96.8), (0, 1)); edge((-95.2, 24), (-95.2, 58), (1, 0))
    def arcade(x, z, nx, nz):
        M = wallM(x, 3.0, z, nx, nz); arch(B, M, 11.0, 17.0, 1.7, 1.1, lambda i: gr(1.0 if i % 2 else 0.86), ash, NAV, mi, 7); c = G(x + nx * 0.5, 15.4, z + nz * 0.5); turned(B, [(1.7, 0), (1.2, 0.5), (0.001, 0.6)], 8, BRS, mi, Matrix.Translation(c) @ Vector((0, 0, 1)).rotation_difference(Vector(gn(nx, 0, nz))).to_matrix().to_4x4())
        gbev(B, x + (nx * 0.9 if nx else 0) - (0.9 if nx else 7.6), z + (nz * 0.9 if nz else 0) - (0.9 if nz else 7.6), x + (nx * 0.9 if nx else 0) + (0.9 if nx else 7.6), z + (nz * 0.9 if nz else 0) + (0.9 if nz else 7.6), 0, 2.6, STD, ash, 0.4)
    for z in (-110, -92, -74, -56, -38, -20, -2, 14, 68, 86): arcade(-112, z, 1, 0)
    for z in (-110, -92, -74, -56, -38, -20, -2, 16, 34, 52, 70, 88): arcade(112, z, -1, 0)
    for x in (-70, -52, -34, 34, 52, 70): arcade(x, -150, 0, 1)
    for s in (-1, 1): gbev(B, s * 18 - 2.4, -150.6, s * 18 + 2.4, -147.6, 0, 26, ST, ash, 0.6)
    arch(B, wallM(0, 0, -150, 0, 1), 20, 21.5, 2.2, 1.4, lambda i: gr(1.0 if i % 2 else 0.86), ash, WHITE, nig, 9)
    # the stair up to the west catwalk: stone treads, a stringer with a brass rail
    for k in range(9): z1 = 140 - k * 44 / 9; gbox(B, -150, z1 - 44 / 9, -112, z1, 0, 26 * (k + 0.5) / 9, ST if k % 2 else STL, ash, 0.03, WHITE, oak, "es", 0.03)
    rail(B, [G(-112.6, 5 + 26 * (140 - z) / 44, z) for z in (138, 118, 97)], 0.8, BRS, mi, 6); [rod(B, G(-112.6, 26 * (140 - z) / 44, z), G(-112.6, 5.2 + 26 * (140 - z) / 44, z), 0.55, 6, BRSD, mi) for z in (138, 128, 118, 108, 98)]
    # the deep shelf between the walks and the round wall, its bookcases, the low one on the camera's side
    SH = 36.0; RB = 201.0
    def crescent(zs, sx, y0, y1):
        for z0, z1 in zip(zs, zs[1:]):
            a, b = max(150.0, xw(z0) + 1), max(150.0, xw(z1) + 1)
            gface(B, [(sx * 150, y1, z0), (sx * a, y1, z0), (sx * b, y1, z1), (sx * 150, y1, z1)], (0, 1, 0), gr(0.92), flo)
            gface(B, [(sx * 150, y0(z0), z0), (sx * 150, y0(z1), z1), (sx * 150, y1, z1), (sx * 150, y1, z0)], (-sx, 0, 0), WHITE, ash, 0.024); gface(B, [(sx * 149.4, y1 - 2.2, z0), (sx * 149.4, y1 - 2.2, z1), (sx * 149.4, y1 + 0.5, z1), (sx * 149.4, y1 + 0.5, z0)], (-sx, 0, 0), ST, ash); gface(B, [(sx * 149.4, y1 + 0.5, z0), (sx * 152.4, y1 + 0.5, z0), (sx * 152.4, y1 + 0.5, z1), (sx * 149.4, y1 + 0.5, z1)], (0, 1, 0), ST, ash); gface(B, [(sx * 152.4, y1, z0), (sx * 152.4, y1, z1), (sx * 152.4, y1 + 0.5, z1), (sx * 152.4, y1 + 0.5, z0)], (sx, 0, 0), ST, ash)
    zs = [-159.8] + [-150 + 15 * i for i in range(20)] + [139.8]
    crescent(zs, -1, lambda z: 26 if z < 96 else 0, SH); crescent(zs, 1, lambda z: 26 if z < 96 else 0, SH)
    xs = [-112, -96, -80, -60, -40, -20, 0, 20, 40, 60, 80, 96, 112]
    for x0, x1 in zip(xs, xs[1:]):
        z0, z1 = CZ - math.sqrt(R * R - x0 * x0) - 1, CZ - math.sqrt(R * R - x1 * x1) - 1; gface(B, [(x0, SH, -190), (x1, SH, -190), (x1, SH, min(-190, z1)), (x0, SH, min(-190, z0))], (0, 1, 0), gr(0.92), flo); gface(B, [(x0, 26, -190), (x1, 26, -190), (x1, SH, -190), (x0, SH, -190)], (0, 0, 1), WHITE, ash, 0.024); gbox(B, x0, -192.4, x1, -189.4, SH - 2.2, SH + 0.5, ST, ash, 0.02, None, None, "s")
    zz = [-xw(150, R), -120, -90, -60, -40, -17]
    for s in (-1, 1):                                                          # the camera's side: a low ledge, 9 high
        for x0, x1 in zip(zz, zz[1:]):
            a, b = s * x0, s * x1; za, zb = CZ + math.sqrt(R * R - x0 * x0) + 1, CZ + math.sqrt(R * R - x1 * x1) + 1; gface(B, [(a, 9, 150), (b, 9, 150), (b, 9, zb), (a, 9, za)], (0, 1, 0), gr(0.86), flo); gface(B, [(a, 0, 150), (b, 0, 150), (b, 9, 150), (a, 9, 150)], (0, 0, -1), WHITE, ash, 0.024); gface(B, [(a, 9.05, 149.4), (b, 9.05, 149.4), (b, 9.05, 153), (a, 9.05, 153)], (0, 1, 0), ST, ash)
        gface(B, [(s * 17, 0, 150), (s * 17, 0, 204), (s * 17, 9, 204), (s * 17, 9, 150)], (-s, 0, 0), WHITE, ash, 0.024)
        for y0, y1, w in ((0, 3, 5.2), (3, 15, 4.2), (15, 17.4, 5.4)): gbev(B, s * 21 - w / 1.6, 150 - w / 1.6, s * 21 + w / 1.6, 150 + w / 1.6, y0, y1, ST, ash, 0.5)
        B.blob(tuple(G(s * 21, 20, 150)), (3.0, 3.0, 3.0), 2, 1.0, BRS, mi, None, amp=0, flat_bottom=False)
    SA = lambda z: math.asin((z - CZ) / R)                                     # the wall's angle at a depth z (east; the west mirrors it)
    for s in (0, 1):                                                           # bookcases round both shelves, broken by the wall's piers
        for k in range(16):
            b0, b1 = SA(-128) + k * (SA(112) - SA(-128)) / 16, SA(-128) + (k + 1) * (SA(112) - SA(-128)) / 16; e = 0.003; b0, b1 = b0 + e, b1 - e; A = lambda b: (math.pi - b) if s else b; top = 58.0 if k % 4 != 1 else 52.0
            if xw(CZ + math.sin((b0 + b1) / 2) * R, RB) < 156 or h(A(b1)) < 70: continue
            q = lambda b, r, y: P(A(b), r, y); inn = (-math.cos(A((b0 + b1) / 2)), 0, -math.sin(A((b0 + b1) / 2))); u = k * 0.37
            gface(B, [q(b0, RB, SH), q(b1, RB, SH), q(b1, RB, top), q(b0, RB, top)], inn, WHITE, boo, 0, [(u, 0), (u + 0.62, 0), (u + 0.62, 1), (u, 1)])
            for b, bb in ((b0, b0 + 0.012), (b1 - 0.012, b1)): gface(B, [q(b, RB - 1, SH), q(bb, RB - 1, SH), q(bb, RB - 1, top + 1.5), q(b, RB - 1, top + 1.5)], inn, hx("#8A5C36"), oak)
            gface(B, [q(b0, RB - 1.6, top), q(b1, RB - 1.6, top), q(b1, RB - 1.6, top + 2.2), q(b0, RB - 1.6, top + 2.2)], inn, hx("#9A6A40"), oak); gface(B, [q(b0, RB - 1.6, top + 2.2), q(b1, RB - 1.6, top + 2.2), q(b1, R, top + 2.2), q(b0, R, top + 2.2)], (0, 1, 0), hx("#9A6A40"), oak)
            for b, o in ((b0, b0 - 1), (b1, b1 + 1)): gface(B, [q(b, RB - 1, SH), q(b, R, SH), q(b, R, top + 2.2), q(b, RB - 1, top + 2.2)], (0, 0, -1 if o < b else 1), hx("#7A5030"), oak)
    # the drum: ashlar, a moulded belt, a crown course with the steel ring and rack the dome turns on; the slit's side
    slit = 0.105
    prof = [(0, 40, 0, WHITE, ash), (40, 60, 0, WHITE, ash), (60, 63, 1.8, ST, ash), (63, 86, 0, WHITE, ash), (86, 89, 2.0, ST, ash), (89, 92, 1.0, STED, mi), (92, 96, 3.0, STE, mi)]
    for i in range(N):
        a0, a1 = i / N * tau, (i + 1) / N * tau; am = (a0 + a1) / 2
        if abs(am - south) < doorA + 0.01: continue
        h0, h1 = h(a0), h(a1); inn = (-math.cos(am), 0, -math.sin(am)); us = tau * R / N * 0.0125
        for y0, y1, d, c, m in prof:
            if y0 >= max(h0, h1): break
            gface(B, [P(a0, R - d, min(y0, h0)), P(a1, R - d, min(y0, h1)), P(a1, R - d, min(y1, h1)), P(a0, R - d, min(y1, h0))], inn, c, m, 0, [(i * us, min(y0, h0) * 0.0125), (i * us + us, min(y0, h1) * 0.0125), (i * us + us, min(y1, h1) * 0.0125), (i * us, min(y1, h0) * 0.0125)])
            if d and min(h0, h1) > y1: gface(B, [P(a0, R - d, y1), P(a1, R - d, y1), P(a1, R, y1), P(a0, R, y1)], (0, 1, 0), c, m)
            if d and min(h0, h1) > y1: gface(B, [P(a0, R - d, y0), P(a1, R - d, y0), P(a1, R, y0), P(a0, R, y0)], (0, -1, 0), shade(c, 0.6), m)
        if min(h0, h1) >= 95:
            for j in (0.25, 0.75): a = a0 + (a1 - a0) * j; grab(B, lambda: bx(B, (0, 0, 0), (3.0, 1.6, 1.8), STED, mi, bevel=0), Matrix.Translation(G(*P(a, R - 3.4, 90.6))) @ Rz(-a + pi / 2))
        O = R + 20; gface(B, [P(a0, R - 2.4, h0), P(a1, R - 2.4, h1), P(a1, O, h1), P(a0, O, h0)], (0, 1, 0), ST, ash); gface(B, [P(a0, R - 2.4, h0 - 3.4), P(a1, R - 2.4, h1 - 3.4), P(a1, R - 2.4, h1), P(a0, R - 2.4, h0)], inn, ST, ash); gface(B, [P(a0, O, h0), P(a1, O, h1), P(a1, O, -8), P(a0, O, -8)], (math.cos(am), 0, math.sin(am)), (0.10, 0.10, 0.13, 1), mi)
    for k in range(16):                                                        # sixteen piers; a deep window in every bay between them, as outside
        a = -math.pi / 2 + (k + 0.5) / 16 * tau; H = h(a); inn = (-math.cos(a), -math.sin(a)); M = lambda y: wallM(P(a, R, 0)[0], y, P(a, R, 0)[2], *inn)
        if H > 30:
            for y0, y1, w, d in ((0, 40, 9, 5), (40, min(H, 84), 7, 3.6), (min(H, 84), min(H, 90), 10, 6)):
                if y1 - y0 > 1: grab(B, lambda: bx(B, (0, -d / 2, (y0 + y1) / 2), (w, d, y1 - y0), ST, ash, bevel=0.5, segs=1, uvs=0.4), wallM(P(a, R, 0)[0], 0, P(a, R, 0)[2], *inn))
        b = -math.pi / 2 + k / 16 * tau; w = wallM(P(b, R - 0.7, 0)[0], 64.5, P(b, R - 0.7, 0)[2], -math.cos(b), -math.sin(b))
        if k and h(b) > 90: arch(B, w, 15.0, 20.0, 2.2, 1.8, lambda i: gr(1.0 if i % 2 else 0.86), ash, WHITE, nig, 8); grab(B, lambda: bx(B, (0, -1.6, -0.9), (21, 3.6, 1.8), ST, ash, bevel=0.4, segs=1), w)
    # the dome: white riveted plates between steel ribs, hoops, the open slit in the north with its two rails; cut away over the camera's side
    E = [k * 0.155 for k in range(8)]; RD = R - 3; DY = 96.0
    def D(a, e, o=0.0): return P(a, math.cos(e) * (RD - o), DY + math.sin(e) * (150.0 - o))
    A0, A1 = -math.pi + 0.16, -0.16; NR = 22; an = [A0 + (A1 - A0) * i / NR for i in range(NR + 1)]; mid = -math.pi / 2; hw = 24.0
    sl = lambda e: math.asin(min(0.95, hw / (math.cos(e) * RD)))
    def clampA(a, e, side): return min(a, mid - sl(e)) if side < 0 else max(a, mid + sl(e))
    for i in range(NR):
        side = -1 if (an[i] + an[i + 1]) / 2 < mid else 1
        for k in range(7):
            q = [(clampA(an[i], E[k], side), E[k]), (clampA(an[i + 1], E[k], side), E[k]), (clampA(an[i + 1], E[k + 1], side), E[k + 1]), (clampA(an[i], E[k + 1], side), E[k + 1])]
            if abs(q[0][0] - q[1][0]) < 1e-4 and abs(q[2][0] - q[3][0]) < 1e-4: continue
            c = D((q[0][0] + q[1][0]) / 2, (E[k] + E[k + 1]) / 2); P4 = [G(*D(*w)) for w in q]
            fs = face(B, P4, Vector((0, -CZ, 60)) - G(*c), gr(1.0 if (i + k) % 2 else 1.06), pla, [(i * 0.25, k * 0.2), (i * 0.25 + 0.25, k * 0.2), (i * 0.25 + 0.25, k * 0.2 + 0.2), (i * 0.25, k * 0.2 + 0.2)])
    for i in range(0, NR + 1, 2):
        if abs(an[i] - mid) < 0.02: continue
        side = -1 if an[i] < mid else 1; pts = [G(*D(an[i], e, 1.6)) for e in E if (abs(an[i] - mid) > sl(e))]
        if len(pts) > 1: rail(B, pts, 2.1, STE, mi, 6)
        c = G(*P(an[i], R - 5, 88)); B.blob(tuple(c), (3.4, 3.4, 3.4), 1, 1.0, STED, mi, None, amp=0, flat_bottom=False)
    for k in (2, 4, 6):
        for lo, hi in ((A0, mid - sl(E[k])), (mid + sl(E[k]), A1)): rail(B, [G(*D(lo + (hi - lo) * j / 9, E[k], 0.8)) for j in range(10)], 1.2, STE, mi, 5)
    for s in (-1, 1):                                                          # the slit's curbs down through the drum's crown, brass runners on them
        pts = [G(*D(mid + s * (sl(e) + 0.004), e, 2.6)) for e in E]; rail(B, pts, 3.0, STED, mi, 6); rail(B, [p + Vector((-s * 2.4, 0, 0)) for p in pts], 1.0, BRS, mi, 6)
    for e in (E[2], E[4], E[6]): rod(B, G(*D(mid - sl(e), e, 1)), G(*D(mid + sl(e), e, 1)), 0.7, 6, STED, mi)
    # the night behind the slit: deep blue, the river of stars, a few bright ones
    F_ = lambda u, e, o: G(*D(mid, e, -14 - o)) + Vector((u, 0, 0))
    for k in range(7):
        for j in range(4): u0, u1 = -34 + j * 17, -17 + j * 17; c = mixc((0.10, 0.13, 0.34), (0.26, 0.26, 0.58), max(0, 1 - abs(j - 1.5 - (k - 3) * 0.35) * 0.8)) + [1]; face(B, [F_(u0, E[k], 0), F_(u1, E[k], 0), F_(u1, E[k + 1], 0), F_(u0, E[k + 1], 0)], Vector((0, -CZ, 60)) - F_(0, E[k], 0), c, mi)
    for k in range(120):
        u, e, q = rnd.uniform(-30, 30), rnd.uniform(0.01, 1.07), rnd.choice((0.5, 0.6, 0.7, 0.9, 1.5)); a, b = F_(u, e, -1.2), F_(u, e + q / 170, -1.2); up = (b - a).normalized() * q; w = Vector((q, 0, 0)); a = F_(u, e, -1.2)
        for A_, B_ in ((up, w * 0.35), (up * 0.35, w)): face(B, [a - A_, a + B_, a + A_, a - B_], Vector((0, -CZ, 60)) - a, (1, 1, 0.92, 1), mi)
    # the shelf's instruments: two celestial globes, a ring sphere, chart rolls, a small brass spyglass, hanging lamps on the piers
    def globe(x, y, z, r, c, c2):
        lathe(B, [(r * 0.8, 0), (r * 0.8, r * 0.15), (r * 0.25, r * 0.3), (r * 0.18, r * 0.8), (r * 0.5, r * 0.95)], 12, hx("#7A5030"), mi, c=tuple(G(x, y, z))); q = G(x, y + r * 1.95, z); B.blob(tuple(q), (r, r, r), 3, 1.0, c, mi, None, amp=0, flat_bottom=False); torus(B, tuple(q), r * 1.14, r * 0.07, 24, 5, BRS, mi, axis=(0.36, 0, 0.93)); torus(B, tuple(q), r * 1.14, r * 0.07, 24, 5, BRS, mi, axis=(1, 0.2, 0))
        for k in range(14): v = Vector((rnd.uniform(-1, 1), -abs(rnd.uniform(0.2, 1)), rnd.uniform(-0.3, 1))).normalized(); B.blob(tuple(q + v * r * 0.985), (r * 0.07,) * 3, 0, 1.0, c2, mi, None, amp=0, flat_bottom=False)
    globe(-172, SH, -52, 11, hx("#2C4C82"), hx("#F2E2A0")); globe(172, SH, 30, 11, hx("#8E5A34"), hx("#F0DCA8"))
    q = G(174, SH + 17, -58); lathe(B, [(8, 0), (8, 1.6), (2, 3), (1.6, 6)], 12, BRSD, mi, c=tuple(G(174, SH, -58)))
    for ax in ((0, 0, 1), (1, 0, 0.2), (0, 1, 0.1), (0.7, 0.2, 0.7), (-0.6, 0.5, 0.6)): torus(B, tuple(q), 11, 0.55, 26, 5, BRS, mi, axis=ax)
    B.blob(tuple(q), (2.6, 2.6, 2.6), 2, 1.0, hx("#F4C860"), mi, None, amp=0, flat_bottom=False)
    for i, (x, z, n) in enumerate(((-170, 24, 5), (-168, -96, 4), (166, -104, 5), (170, 84, 4))):
        for j in range(n): c = G(x + rnd.uniform(-4, 4), SH + 1.4 + (j // 3) * 2.4, z + j % 3 * 3.2 - 3); v = Vector((rnd.uniform(-0.12, 0.12), 0.1, 0)) + Vector((1, 0, 0)) * 7; rod(B, c - v, c + v, 1.3, 8, hx(("#EADFC2", "#DCCBA2", "#F2EAD4")[j % 3]), mi, True)
    M = T(*G(-172, SH + 13, 62)) @ Rz(0.5) @ Rx(0.95); turned(B, [(2.0, -9), (2.0, 0), (2.4, 0.4), (2.4, 9), (3.0, 9.6), (3.0, 11), (0.001, 10.4)], 12, lambda i, k: BRS if k in (1, 4, 5) else hx("#5A3A24"), mi, M); [rod(B, G(-172, SH + 12, 62), G(-172 + math.cos(a) * 6, SH, 62 + math.sin(a) * 6), 0.6, 5, BRSD, mi) for a in (0.4, 2.5, 4.6)]
    for x in (-60, 60):                                                        # the frames the tracking screens hang in (SpaceLook draws the screens at z -188)
        gbev(B, x - 40, -194, x + 40, -189.2, 30, 34, STED, mi, 0.5); gbev(B, x - 40, -194, x + 40, -189.2, 74, 78, STED, mi, 0.5); [gbev(B, x + s * 38 - 2, -194, x + s * 38 + 2, -189.2, 26, 80, STED, mi, 0.5) for s in (-1, 1)]; gface(B, [(x - 38, 34, -190), (x + 38, 34, -190), (x + 38, 74, -190), (x - 38, 74, -190)], (0, 0, 1), (0.05, 0.05, 0.09, 1), mi); gface(B, [(x - 40, 28, -194), (x + 40, 28, -194), (x + 40, 80, -194), (x - 40, 80, -194)], (0, 0, -1), STED, mi)
    # the motor's bay in the south-east: a riveted steel housing with louvres, two flywheels, a cable drum; the vestibule's plinths
    gbev(B, 112, 100, 150, 150, 0, 27, hx("#6E7A8A"), mi, 1.2); gbev(B, 110.6, 98.6, 151, 151, 26, 30, STED, mi, 0.8)
    for k in range(6): gbev(B, 119, 99.0, 143, 100.4, 6 + k * 2.6, 7.4 + k * 2.6, STED, mi, 0)
    for k in range(5): B.blob(tuple(G(114 + k * 8.5, 24, 99.8)), (0.6,) * 3, 0, 1.0, hx("#B8C0CA"), mi, None, amp=0, flat_bottom=False)
    for z in (112, 134): torus(B, tuple(G(111, 14, z)), 8.0, 1.3, 20, 6, BRSD, mi, axis=(1, 0, 0)); [rod(B, G(111, 14, z), G(111, 14 + math.sin(a) * 8, z + math.cos(a) * 8), 0.6, 5, BRSD, mi) for a in [k * tau / 6 for k in range(6)]]
    gbev(B, -104, 100, -84, 120, 0, 2.2, STD, ash, 0.5); gbev(B, 64, 118, 84, 134, 0, 2.2, STD, ash, 0.5)
    B.finish("lib_obs_hall_im1", ao=0.24, top=0.14)

# ---- the Orre League's inside ---------------------------------------------------------------------------------------------------
def league_walls(name, x0, z0, x1, z1, H, nw, ns, door=True):
    """the four walls of a League room (its polished floor stays the room's own): nw bays each side of the north door, ns bays along each side
    wall; the outside's ashlar, fluted marble columns, leaded sun windows, terracotta frieze with gilded suns; a balustrade on the camera's side"""
    nm = "im1_" + name[4:-4]; rnd = random.Random(SEEDIM + 7); B = Builder(); ash, mar, win, mi = league_mats(B, nm); FZ = H - 24
    def wall(M, L, cols, wins, top=True):
        """M: x = right, -y = into the room, z = up, origin at the wall's left foot"""
        def q(a, b, z0_, z1_, o, col, m, s=0.03): p = [(a, -o, z0_), (b, -o, z0_), (b, -o, z1_), (a, -o, z1_)]; face(B, [M @ Vector(v) for v in p], M.to_3x3() @ Vector((0, -1, 0)), col, m, [(v[0] * s, v[2] * s) for v in p])
        def ledge(a, b, z, o, col, m, up=1): face(B, [M @ Vector(v) for v in ((a, -o, z), (b, -o, z), (b, 0, z), (a, 0, z))], (0, 0, up), col, m, [(a * 0.05, 0), (b * 0.05, 0), (b * 0.05, 0.2), (a * 0.05, 0.2)])
        n = max(1, round(L / 40))
        for i in range(n):
            a, b = L * i / n, L * (i + 1) / n
            q(a, b, 0, 4, 2.2, MRBD, mar); ledge(a, b, 4, 2.2, MRB, mar); q(a, b, 4, 15, 0.8, MRB, mar); q(a, b, 15, 17.4, 2.0, MRB, mar); ledge(a, b, 17.4, 2.0, MRB, mar)
            q(a, b, 17.4, FZ - 4, 0, WHITE, ash, 0.029); q(a, b, FZ - 4, FZ, 2.0, MRB, mar); ledge(a, b, FZ - 4, 2.0, MRBD, mar, -1); q(a, b, FZ, FZ + 9, 1.2, TCO, mi); q(a, b, FZ + 9, FZ + 11, 2.6, MRB, mar); ledge(a, b, FZ + 9, 2.6, MRBD, mar, -1)
            q(a, b, FZ + 11, FZ + 14, 1.8, MRB, mar); q(a, b, FZ + 14, FZ + 17, 5.0, MRB, mar); ledge(a, b, FZ + 14, 5.0, MRBD, mar, -1); q(a, b, FZ + 17, FZ + 20, 6.4, MRB, mar); ledge(a, b, FZ + 17, 6.4, MRBD, mar, -1); q(a, b, FZ + 20, H, 5.4, MRB, mar)
            face(B, [M @ Vector(v) for v in ((a, -5.4, H), (b, -5.4, H), (b, 12, H), (a, 12, H))], (0, 0, 1), MRB, mar, [(a * 0.03, 0), (b * 0.03, 0), (b * 0.03, 0.5), (a * 0.03, 0.5)]); face(B, [M @ Vector(v) for v in ((a, 12, H), (b, 12, H), (b, 12, -4), (a, 12, -4))], M.to_3x3() @ Vector((0, 1, 0)), hx("#3A3226"), mi)
        k = int(L // 9)
        for i in range(k):                                                     # gilded suns on the frieze, dentils under the cornice
            x = (i + 0.5) * L / k; turned(B, [(2.7, 0), (2.4, 0.5), (1.4, 0.4), (0.001, 1.0)], 8, GLD, mi, M @ T(x, -1.2, FZ + 4.5) @ Rx(pi / 2))
            for j in (-0.25, 0.25): grab(B, lambda: bx(B, (x + j * L / k, -3.0, FZ + 12.7), (2.4, 2.6, 2.4), MRBD, mar, bevel=0), M)
        for x in cols:
            def c(): lathe(B, [(4.6, 0), (4.6, 2.4), (3.9, 3.4), (3.3, 4.6), (3.5, FZ * 0.45), (2.9, FZ - 12), (3.2, FZ - 11), (4.9, FZ - 6.5), (4.9, FZ - 4)], 14, lambda i, k_: gr(1.0 if i % 2 else 0.84) if k_ in (3, 4) else (hx("#E8D2A0") if k_ in (5, 6) else WHITE), mar, uvu=1.2, uvv=0.03)
            grab(B, c, M @ T(x, -1.6, 0)); grab(B, lambda: bx(B, (x, -2.6, FZ - 2.8), (11.5, 8.4, 2.6), MRB, mar, bevel=0.4, segs=1), M); grab(B, lambda: bx(B, (x, -2.4, 1.2), (11.5, 8.4, 2.4), MRBD, mar, bevel=0.4, segs=1), M)
        for x, w in wins:
            h = FZ - 28; arch(B, M @ T(x, 0, 21), w, h, 1.9, 2.2, lambda i: gr(1.0 if i % 2 else 0.88), mar, (1, 1, 1, 1), win, 9); grab(B, lambda: bx(B, (x, -2.0, 19.6), (w + 6, 4.4, 1.8), MRB, mar, bevel=0.4, segs=1), M); grab(B, lambda: bx(B, (x, -1.6, 21 + h + 1.4), (3.6, 3.6, 5.0), WHITE, mar, bevel=0.4, segs=1), M)
            for z in (0.33, 0.62): grab(B, lambda: bx(B, (x, -0.7, 21 + h * z), (w, 0.8, 0.8), BRZ, mi, bevel=0), M)
            grab(B, lambda: bx(B, (x, -0.7, 21 + h * 0.36), (0.8, 0.8, h * 0.72), BRZ, mi, bevel=0), M)
    def bays(L, n, skip=None):
        w = L / n; return [w * i for i in range(1, n)], [(w * (i + 0.5), min(17.0, w * 0.46)) for i in range(n)]
    W, D = x1 - x0, z1 - z0; dw = 23.0
    if door: s = (W / 2 - dw) / nw; cols = [s * i for i in range(1, nw + 1)] + [W - s * i for i in range(1, nw + 1)]; wins = [(s * (i + 0.5), min(17.0, s * 0.5)) for i in range(nw)] + [(W - s * (i + 0.5), min(17.0, s * 0.5)) for i in range(nw)]
    else: cols, wins = bays(W, 2 * nw + 1)
    wall(T(x0, -z0, 0), W, cols, wins)
    if door:                                                                   # over the great door: a rayed sun in a marble lunette
        M = T(0, -z0, 0); grab(B, lambda: bx(B, (0, -1.8, 38.6), (35, 5.0, 3.6), MRB, mar, bevel=0.5, segs=1), M); [grab(B, lambda: bx(B, (sx * 15.6, -1.3, 18.5), (4.4, 3.4, 37), MRB, mar, bevel=0.5, segs=1), M) for sx in (-1, 1)]
        for k in range(12): a0, a1 = pi * k / 12, pi * (k + 1) / 12; face(B, [M @ Vector((0, -0.7, 40.6)), M @ Vector((math.cos(a0) * 15, -0.7, 40.6 + math.sin(a0) * 15)), M @ Vector((math.cos(a1) * 15, -0.7, 40.6 + math.sin(a1) * 15))], (0, -1, 0), (GLD, hx("#D8663A"))[k % 2], mi)
        for k in range(12): a0, a1 = pi * k / 12, pi * (k + 1) / 12; Q = lambda a, r, o: M @ Vector((math.cos(a) * r, -o, 40.6 + math.sin(a) * r)); face(B, [Q(a0, 14.4, 2), Q(a1, 14.4, 2), Q(a1, 17, 2), Q(a0, 17, 2)], (0, -1, 0), MRB, mar); face(B, [Q(a0, 17, 2), Q(a1, 17, 2), Q(a1, 17, 0), Q(a0, 17, 0)], (math.cos(a0), 0, math.sin(a0)), MRB, mar); face(B, [Q(a0, 14.4, 2), Q(a1, 14.4, 2), Q(a1, 14.4, 0), Q(a0, 14.4, 0)], (-math.cos(a0), 0, -math.sin(a0)), MRBD, mar)
        turned(B, [(5.4, 0), (5.2, 1.2), (3.6, 1.8), (0.001, 2.4)], 16, GLD, mi, M @ T(0, -0.7, 42) @ Rx(pi / 2))
    c2, w2 = bays(D, ns); wall(T(x1, -z0, 0) @ Rz(-pi / 2), D, c2, w2); wall(T(x0, -z1, 0) @ Rz(pi / 2), D, c2, w2)
    for sx, X in ((-1, x0), (1, x1)):                                          # the corners
        grab(B, lambda: lathe(B, [(5.6, 0), (5.6, 3), (4.4, 5), (4.2, FZ - 11), (6, FZ - 6), (6, FZ - 4)], 12, WHITE, mar, uvu=1.2, uvv=0.03), T(X - sx * 1, -z0 - 1, 0))
        gbev(B, X - 4 if sx > 0 else X - 7, z1 - 4, X + 7 if sx > 0 else X + 4, z1 + 7, 0, 26, MRB, mar, 0.8); lathe(B, [(5.6, 26), (6.4, 27.5), (3.0, 29), (4.6, 33), (5.4, 36), (3.6, 39), (1.4, 41), (0.001, 42.6)], 12, lambda i, k: GLD if k > 4 else MRB, mi, c=tuple(G(X + sx * 1.5, 0, z1 + 1.5)))
        gface(B, [(X, 26, z1 + 0.1), (X + sx * 12, 26, z1 + 0.1), (X + sx * 12, H, z1 + 0.1), (X, H, z1 + 0.1)], (0, 0, 1), MRBD, mar, 0.03); gface(B, [(X - sx * 5.4, FZ, z1 + 0.12), (X, FZ, z1 + 0.12), (X, H, z1 + 0.12), (X - sx * 5.4, H, z1 + 0.12)], (0, 0, 1), MRBD, mar, 0.03)
        a, b = (x0 + 4, -22) if sx < 0 else (22, x1 - 4); gbev(B, a, z1 + 0.4, b, z1 + 5.6, 0, 3, MRBD, mar, 0.3); baluster_run(B, (a, -(z1 + 3), 3.8), (b, -(z1 + 3), 3.8), max(4, int((b - a) / 5)), 4.6, MRB, mi)
        gbev(B, sx * 20 - 4, z1 - 1, sx * 20 + 4, z1 + 7, 0, 13, MRB, mar, 0.6); lathe(B, [(3.2, 13), (3.4, 14), (1.4, 15), (2.6, 17.4), (2.6, 18.6), (1.2, 20.2), (0.001, 21)], 10, lambda i, k: GLD if k > 2 else MRB, mi, c=tuple(G(sx * 20, 0, z1 + 3)))
    B.finish(name, ao=0.22, top=0.14)
@model
def lib_league_lobby_im1(): league_walls("lib_league_lobby_im1", -160, -130, 160, 150, 96, 3, 6)
@model
def lib_league_long_im1(): league_walls("lib_league_long_im1", -58, -190, 58, 190, 90, 1, 9)
@model
def lib_league_mid_im1(): league_walls("lib_league_mid_im1", -58, -150, 58, 150, 90, 1, 7)
@model
def lib_league_champ_im1(): league_walls("lib_league_champ_im1", -90, -170, 90, 150, 110, 1, 7)
@model
def lib_league_fame_im1(): league_walls("lib_league_fame_im1", -130, -200, 130, 130, 110, 3, 7, False)

# ---- the ore line's buildings inside: patched plate on a riveted frame ------------------------------------------------------------
def tex_corr(name, a, b, seed, w=128, h=128):
    """corrugated sheet: upright ribs, rust running down from the top edge"""
    def fn(x, y):
        g = 0.80 + 0.24 * math.sin(x / w * tau * 12); n = noise.noise(Vector((math.cos(x / w * tau) * 2, math.sin(x / w * tau) * 2, y * 0.03 + seed))); n2 = noise.noise(Vector((x * 0.21, y * 0.05, seed)))
        return [v * g for v in mixc(a, b, max(0, 0.35 + 0.8 * n + 0.35 * n2 + 0.3 * (y / h - 0.5)))]
    return image(name, w, h, fn)
def patch_walls(name, x0, z0, x1, z1, H, storeys, pal, seed, extra=None, ndoors=()):
    """four walls of patched plates between riveted beams, shuttered windows with the dusk behind them, a green board belt between the storeys
    (the outside of the i7 / i6 buildings); low plates on the camera's side"""
    nm = "im1_" + name[4:-4]; rnd = random.Random(seed); B = Builder(); org = B.mat(material(nm + "_paint", tex_plate(nm + "_paint", hx("#D8622C"), hx("#7E3216"), 3, 3, 3, rust=hx("#8E4A28")))) if pal == "orange" else B.mat(material(nm + "_paint", tex_plate(nm + "_paint", hx("#6E767C"), hx("#3E4448"), 3, 3, 3, rust=hx("#7A6048"))))
    rus = B.mat(material(nm + "_rust", tex_plate(nm + "_rust", hx("#8A7B68"), hx("#4A3C30"), 8, 4, 4, rust=hx("#7E5236")))); cor = B.mat(material(nm + "_corr", tex_corr(nm + "_corr", hx("#8E8C86"), hx("#7C5438"), 5))); brd = B.mat(material(nm + "_boards", tex_boards(nm + "_boards", hx("#8E8C4C"), hx("#5E6034"), 6, 5))); bea = B.mat(material(nm + "_beam", tex_plate(nm + "_beam", hx("#B8AC9E"), hx("#6E6054"), 12, 2, 6, rust=hx("#8A5A3C")))); mi = B.mat(material(nm + "_vc"))
    SH, DK, BE = H / storeys, hx("#2A2420"), gr(1.0)
    def wall(M, L, side):
        n = max(3, round(L / 44)); w = L / n; N = M.to_3x3() @ Vector((0, -1, 0))
        def q(a, b, c, d, o, col, m, s=0.022): p = [(a, -o, c), (b, -o, c), (b, -o, d), (a, -o, d)]; face(B, [M @ Vector(v) for v in p], N, col, m, [(v[0] * s, v[2] * s) for v in p])
        def b3(c, sz, col, m, bev=0.4): grab(B, lambda: bx(B, c, sz, col, m, bevel=bev, segs=1, uvs=0.35), M)
        for st in range(storeys):
            zb, zt = st * SH, (st + 1) * SH
            for i in range(n):
                a, b = i * w, (i + 1) * w; t = hash1(i + 1, st + 2, side * 3 + seed); m, c = (org, WHITE) if t < 0.42 else (cor, WHITE) if t < 0.66 else (rus, gr(0.95))
                if st == 0 and any(side == 0 and abs(x0 + (a + b) / 2 - dx) < w * 0.6 for dx in ndoors): q(a, b, zb, zt, 0, c, m); continue
                sp = zb + SH * (0.42 if (i + st) % 3 == 0 else 1.0); q(a, b, zb, sp, 0, c, m)
                if sp < zt: m2 = rus if m != rus else cor; q(a, b, sp, zt, 0, WHITE, m2); b3((a + w / 2, -0.7, sp), (w, 1.4, 1.6), BE, bea, 0.2)
                if (i + st + side) % 2 == 0:                                   # a shuttered window: a steel frame, two leaves, dusk between
                    x, z, ww, hh = a + w / 2, zb + SH * 0.56, min(17.0, w * 0.42), SH * 0.42; q(x - ww / 2, x + ww / 2, z - hh / 2, z + hh / 2, 0.3, hx("#F2A25C") if pal == "orange" else hx("#CFE0E4"), mi)
                    for dx, dz, sx, sz in ((0, hh / 2 + 1, ww + 5, 2.4), (0, -hh / 2 - 1, ww + 6, 2.8), (-ww / 2 - 1.2, 0, 2.6, hh), (ww / 2 + 1.2, 0, 2.6, hh)): b3((x + dx, -1.3, z + dz), (sx, 2.6, sz), BE, bea)
                    b3((x, -0.7, z), (0.9, 0.9, hh), DK, mi, 0); b3((x, -0.7, z), (ww, 0.9, 0.9), DK, mi, 0)
                    for sx in (-1, 1): b3((x + sx * (ww * 0.5 + 5.0), -0.8, z), (6.4, 1.2, hh + 1), gr(0.9), rus, 0.2)
                else:                                                          # a patch bolted on askew
                    px, pz, pw, ph = a + w * rnd.uniform(0.35, 0.65), zb + SH * rnd.uniform(0.35, 0.62), rnd.uniform(10, 17), rnd.uniform(9, 15); r = rnd.uniform(-0.12, 0.12); mm = rnd.choice((rus, cor, org))
                    grab(B, lambda: bx(B, (0, -0.4, 0), (pw, 0.8, ph), gr(rnd.uniform(0.85, 1)), mm, bevel=0.15, segs=1, uvs=0.5), M @ T(px, 0, pz) @ Ry(r))
                    for sx in (-1, 1):
                        for sz in (-1, 1): v = Ry(r) @ Vector((sx * (pw / 2 - 1.2), -1.0, sz * (ph / 2 - 1.2))); B.blob(tuple(M @ (Vector((px, 0, pz)) + v)), (0.5,) * 3, 0, 1.0, DK, mi, None, amp=0, flat_bottom=False)
            if st: q(0, L, zb - 5.5, zb + 0.5, 1.0, WHITE, brd, 0.03); b3((L / 2, -2.0, zb + 2.0), (L, 4.0, 3.6), BE, bea); b3((L / 2, -1.4, zb - 6.6), (L, 2.8, 2.2), BE, bea)
        b3((L / 2, -1.6, 2.2), (L, 3.2, 4.4), gr(0.8), bea); b3((L / 2, -2.4, H - 1.8), (L, 5.4, 4.2), BE, bea)
        for i in range(n + 1):
            x = min(max(i * w, 1.8), L - 1.8); b3((x, -1.9, H / 2), (4.6, 3.8, H), BE, bea)
            for k in range(int(H // 11)):
                for sx in (-1, 1): B.blob(tuple(M @ Vector((x + sx * 1.3, -3.9, 6 + k * 11))), (0.42,) * 3, 0, 1.0, gr(0.62), mi, None, amp=0, flat_bottom=False)
        face(B, [M @ Vector(v) for v in ((-14, -3, H + 0.3), (L + 14, -3, H + 0.3), (L + 14, 16, H + 0.3), (-14, 16, H + 0.3))], (0, 0, 1), gr(0.6), rus, [(0, 0), (L * 0.02, 0), (L * 0.02, 0.4), (0, 0.4)]); face(B, [M @ Vector(v) for v in ((-14, 16, H + 0.3), (L + 14, 16, H + 0.3), (L + 14, 16, -4), (-14, 16, -4))], -N, DK, mi)
    W, D = x1 - x0, z1 - z0; wall(T(x0, -z0, 0), W, 0); wall(T(x1, -z0, 0) @ Rz(-pi / 2), D, 1); wall(T(x0, -z1, 0) @ Rz(pi / 2), D, 2)
    for s, X in ((-1, x0), (1, x1)):                                           # the cut ends of the side walls, the low plates and gate posts of the camera's side
        a, b = min(X, X + s * 16), max(X, X + s * 16); gbox(B, a, z1 - 1, b, z1 + 1, 0, H, gr(0.9), bea, 0.03); gbev(B, X - 4, z1 - 4, X + 4, z1 + 4, 0, H + 1, BE, bea, 0.5)
        a, b = (x0, -17) if s < 0 else (17, x1); k = max(2, round((b - a) / 34))
        for i in range(k): u0, u1 = a + (b - a) * i / k, a + (b - a) * (i + 1) / k; m = (org, rus, cor)[(i + (s > 0)) % 3]; gbev(B, u0 + 0.4, z1, u1 - 0.4, z1 + 5, 0, 7.6, WHITE, m, 0.3, 0.4)
        gbev(B, a, z1 - 0.8, b, z1 + 5.8, 7.4, 9.4, BE, bea, 0.4); gbev(B, s * 20 - 3.4, z1 - 1.4, s * 20 + 3.4, z1 + 6.4, 0, 17, BE, bea, 0.5); B.blob(tuple(G(s * 20, 19.6, z1 + 2.5)), (2.4, 2.4, 2.6), 1, 1.0, hx("#F0A848"), mi, None, amp=0, flat_bottom=False)
    if extra: extra(B, dict(org=org, rus=rus, cor=cor, brd=brd, bea=bea, mi=mi), BE, DK)
    B.finish(name, ao=0.24, top=0.14)
@model
def lib_sigbox_hall_im1():
    """data/rooms/i7_box.lua 260 x 260: the three-storey tower from inside: the upper gallery on brackets, the ladder, the signal lamps"""
    def extra(B, m, BE, DK):
        y = 42.0; PL = hx("#A9774A")
        def deck(xa, za, xb, zb, n, ax):
            for i in range(n):
                if ax == "x": u0, u1 = xa + (xb - xa) * i / n, xa + (xb - xa) * (i + 1) / n; gbev(B, u0 + 0.2, za, u1 - 0.2, zb, y, y + 1.4, gr(0.85 + 0.2 * hash1(i, 2, 5)), m["brd"], 0.1, 0.5)
                else: u0, u1 = za + (zb - za) * i / n, za + (zb - za) * (i + 1) / n; gbev(B, xa, u0 + 0.2, xb, u1 - 0.2, y, y + 1.4, gr(0.85 + 0.2 * hash1(i, 3, 5)), m["brd"], 0.1, 0.5)
        deck(-126, -127, 126, -114, 26, "x"); deck(-127, -114, -112, 60, 18, "z"); gbev(B, -126, -115, 126, -113, y - 2.4, y + 0.4, BE, m["bea"], 0.3); gbev(B, -113, -114, -111, 60, y - 2.4, y + 0.4, BE, m["bea"], 0.3)
        def railing(pts):
            for (ax, az), (bx_, bz) in zip(pts, pts[1:]):
                L = math.hypot(bx_ - ax, bz - az); n = max(2, round(L / 21))
                for h in (6, 11): rod(B, G(ax, y + h, az), G(bx_, y + h, bz), 0.55, 4, hx("#D8622C"), m["mi"])
                for i in range(n + 1): t = i / n; rod(B, G(ax + (bx_ - ax) * t, y, az + (bz - az) * t), G(ax + (bx_ - ax) * t, y + 11.4, az + (bz - az) * t), 0.7, 4, DK, m["mi"])
        railing([(125, -114), (-112, -114), (-112, 38)]); railing([(-112, 52), (-112, 60), (-126, 60)])
        for x in range(-108, 120, 36): rail(B, [G(x, y - 1, -114), G(x, y - 9, -121), G(x, y - 16, -127)], 1.0, DK, m["mi"], 5)
        for z in range(-90, 60, 36): rail(B, [G(-112, y - 1, z), G(-119, y - 9, z), G(-127, y - 16, z)], 1.0, DK, m["mi"], 5)
        for z in (40, 50): rod(B, G(-110, 0, z), G(-111.4, y + 12, z), 0.95, 6, hx("#D8622C"), m["mi"])       # the ladder up to the gallery, on to the lamp room
        for k in range(11): rod(B, G(-110.1, 3.4 + k * 3.7, 40), G(-110.1, 3.4 + k * 3.7, 50), 0.6, 4, hx("#C8BEB0"), m["mi"])
        for z in (-60, -50): rod(B, G(-121, y, z), G(-122, 92, z), 0.95, 6, hx("#D8622C"), m["mi"])
        for k in range(12): rod(B, G(-121.5, y + 4 + k * 4, -60), G(-121.5, y + 4 + k * 4, -50), 0.6, 4, hx("#C8BEB0"), m["mi"])
        for x, c in ((-90, "#E04030"), (-30, "#F0B040"), (30, "#50C878"), (90, "#E04030")):                       # spare signal lamps on the gallery; coils of wire
            q = G(x, y + 1.4, -121); lathe(B, [(2.4, 0), (2.4, 5.6), (1.4, 7), (1.4, 8), (0.001, 8.4)], 10, DK, m["mi"], c=tuple(q)); B.blob((q.x, q.y - 2.2, q.z + 3), (1.7, 1.0, 1.7), 1, 1.0, hx(c), m["mi"], None, amp=0, flat_bottom=False)
        for z in (-80, 10): torus(B, tuple(G(-121, y + 3, z)), 4.6, 1.3, 16, 6, hx("#5A3A28"), m["mi"])
    patch_walls("lib_sigbox_hall_im1", -130, -130, 130, 130, 92.0, 2, "orange", 9421, extra)
@model
def lib_shed_hall_im1(): patch_walls("lib_shed_hall_im1", -150, -150, 150, 150, 84.0, 2, "orange", 9427)
@model
def lib_signals_hall_im1(): patch_walls("lib_signals_hall_im1", -150, -150, 150, 150, 90.0, 2, "grey", 9433, None, (110,))

# ---- the glass annex's inside: the white faceted dome ----------------------------------------------------------------------------
@model
def lib_facet_hall_im1():
    """data/rooms/annex_slides.lua, 320 x 440: white three-cornered panels on grey struts, leaning in as they rise, round windows; open to the camera"""
    nm = "im1_facet"; rnd = random.Random(SEEDIM + 40); B = Builder(); pla = B.mat(material(nm + "_shell", image(nm + "_shell", 96, 96, lambda x, y: [0.95 + 0.04 * noise.noise(Vector((math.cos(x / 96 * tau), math.sin(x / 96 * tau), math.cos(y / 96 * tau) * 1.3 + math.sin(y / 96 * tau)))) - (0.10 if hash1(x // 3, y // 3, 4) > 0.985 else 0) + k for k in (0, 0.004, 0.012)]))); stl = B.mat(material(nm + "_steel", tex_plate(nm + "_steel", hx("#A8AEB4"), hx("#5E666E"), 8, 2, 6, rust=hx("#8E9298")))); mi = B.mat(material(nm + "_vc"))
    A, C, NN = 172.0, 232.0, 60; ST, SD, GLS = hx("#8C96A0"), hx("#4E5862"), hx("#9FD4E6"); LV = [(0, 1.0), (12, 1.0), (40, 0.985), (68, 0.945), (96, 0.88)]
    f_ = lambda v: math.copysign(abs(v) ** (1 / 3), v); PT = [(f_(math.cos(i / 4000 * tau)) * A, f_(math.sin(i / 4000 * tau)) * C) for i in range(4001)]; AC = [0.0]
    for u, v in zip(PT, PT[1:]): AC.append(AC[-1] + math.hypot(u[0] - v[0], u[1] - v[1]))
    import bisect
    def E(t, y, s): x, z = PT[min(4000, bisect.bisect_left(AC, (t % tau) / tau * AC[-1]))]; return (x * s, y, z * s)          # even steps along the rounded oblong
    KS = dict(LV)
    def ok(z, y=0): return z < (214 if y < 13 else 214 * KS.get(y, 1))
    def tri(a, b, c, col, m): ce = [sum(v[k] for v in (a, b, c)) / 3 for k in range(3)]; gface(B, [a, b, c], (-ce[0] / A, 0.25, -ce[2] / C), col, m, 0.012)
    ts = [k * tau / NN for k in range(NN)]
    for k in range(NN):                                                        # the steel kerb
        t0, t1 = ts[k], ts[k] + tau / NN; a, b, c, d = E(t0, 0, 1), E(t1, 0, 1), E(t1, 12, 1), E(t0, 12, 1)
        if ok(max(a[2], b[2])): ce = E((t0 + t1) / 2, 0, 1); gface(B, [a, b, c, d], (-ce[0] / A, 0, -ce[2] / C), WHITE, stl, 0.02); e, f = E(t0, 12, 0.985), E(t1, 12, 0.985); gface(B, [d, c, f, e], (0, 1, 0), WHITE, stl, 0.02); g_, h_ = E(t0, 8, 0.985), E(t1, 8, 0.985); gface(B, [e, f, h_, g_], (-ce[0] / A, 0, -ce[2] / C), ST, stl, 0.02)
    for i in range(1, len(LV) - 1):
        (y0, s0), (y1, s1) = LV[i], LV[i + 1]; o0, o1 = (i % 2) * 0.5, ((i + 1) % 2) * 0.5; step = tau / (NN / 2)
        for k in range(NN // 2):
            a, b, c, d = E((k + o0) * step, y0, s0), E((k + 1 + o0) * step, y0, s0), E((k + 0.5 + o0) * step, y1, s1), E((k + 1.5 + o0) * step, y1, s1)
            for T3, up in (((a, b, c), 1), ((b, d, c), 0)):
                if not all(ok(v[2], v[1]) for v in T3): continue
                h = hash1(k, i, up + 3); col = gr(0.90 + 0.12 * h); tri(*T3, GLS if h > 0.90 and i > 1 else col, mi if h > 0.90 and i > 1 else pla); ce = Vector([sum(v[j] for v in T3) / 3 for j in range(3)]); n = (G(*T3[1]) - G(*T3[0])).cross(G(*T3[2]) - G(*T3[0])).normalized(); n = n if n.dot(G(0, 40, 0) - G(*ce)) > 0 else -n
                if up and i == 2 and k % 3 == 0:                               # a round window in a steel ring
                    M = Matrix.Translation(G(*ce) + n * 0.3) @ Vector((0, 0, 1)).rotation_difference(n).to_matrix().to_4x4(); grab(B, lambda: lathe(B, [(0.001, 0.3), (7.4, 0.3)], 18, GLS, mi), M); grab(B, lambda: lathe(B, [(7.4, 0.3), (7.8, 2.2), (9.8, 2.2), (10.4, 0)], 18, ST, mi), M); [grab(B, lambda: bx(B, (0, 0, 0.8), (14.6, 0.8, 0.8) if j else (0.8, 14.6, 0.8), SD, mi, bevel=0), M) for j in (0, 1)]
                for u, v in ((T3[0], T3[1]), (T3[1], T3[2]), (T3[2], T3[0])):
                    if up or i == len(LV) - 2: rod(B, G(*u) + n * 0.3, G(*v) + n * 0.3, 1.0, 5, ST, mi)
            if ok(a[2], y0): v = G(*a); w = (G(0, y0, 0) - v).normalized(); turned(B, [(3.4, 0), (3.2, 1.6), (1.2, 2.2), (0.001, 2.4)], 8, SD, mi, Matrix.Translation(v) @ Vector((0, 0, 1)).rotation_difference(w).to_matrix().to_4x4())
    y, s = LV[-1]                                                              # the ring at the cut, dark behind it
    for k in range(NN):
        t0, t1 = ts[k], ts[k] + tau / NN; a, b = E(t0, y, s), E(t1, y, s)
        if ok(max(a[2], b[2]), y): c, d = E(t1, y + 1, s * 1.09), E(t0, y + 1, s * 1.09); gface(B, [a, b, c, d], (0, 1, 0), ST, stl, 0.02); e, f = E(t1, -6, 1.12), E(t0, -6, 1.12); gface(B, [d, c, e, f], (d[0], 0, d[2]), (0.12, 0.13, 0.15, 1), mi); rod(B, G(*a), G(*b), 2.2, 6, ST, mi)
    for sx in (-1, 1):                                                         # the camera's side: a low steel kerb with a rail, two round posts at the way in
        x0, x1 = (-158, -17) if sx < 0 else (17, 158); gbev(B, x0, 220, x1, 225, 0, 8, WHITE, stl, 0.6, 0.3); rod(B, G(x0, 12, 222.5), G(x1, 12, 222.5), 1.1, 6, ST, mi); [rod(B, G(x0 + (x1 - x0) * k / 7, 8, 222.5), G(x0 + (x1 - x0) * k / 7, 12, 222.5), 0.8, 5, SD, mi) for k in range(8)]
        lathe(B, [(5, 0), (5, 3), (3.8, 4), (3.8, 15), (5, 16), (5, 18), (0.001, 20)], 14, ST, mi, c=tuple(G(sx * 21, 0, 222))); lathe(B, [(8, 0), (8, 4), (6, 5), (6, 22), (7.4, 24), (0.001, 28)], 14, ST, mi, c=tuple(G(sx * 160, 0, 219)))
    B.finish("lib_facet_hall_im1", ao=0.22, top=0.10)

class _Any(dict):
    def __missing__(s, k): return ((-1, -1, -1), (1, 1, 1))
BOUNDS = _Any()
VIEWS = {"lib_facet_hall_im1": [((0, 330, 480), (0, 10, 0), 50), ((0, 60, 200), (0, 50, -200), 75)], "lib_sigbox_hall_im1": [((0, 250, 310), (0, 10, -10), 50), ((0, 110, 160), (0, 25, -60), 65)], "lib_shed_hall_im1": [((0, 60, 130), (40, 45, -150), 70)], "lib_signals_hall_im1": [((0, 60, 130), (40, 45, -150), 70)], "lib_league_lobby_im1": [((0, 250, 330), (0, 10, -10), 50), ((0, 60, 140), (0, 50, -130), 70), ((40, 50, 60), (-160, 45, -20), 70), ((60, 60, -20), (0, 45, -130), 60)], "lib_league_long_im1": [((0, 250, 330), (0, 10, -10), 50), ((0, 60, 180), (0, 50, -130), 70)], "lib_obs_hall_im1": [((0, 330, 440), (0, 20, -40), 50), ((0, 150, 215), (0, 20, -30), 60), ((-60, 60, 130), (30, 90, -200), 80), ((60, 110, 60), (-190, 40, -10), 70)]}
def preview(name):
    """pictures from inside (never shipped): PREVIEW=<dir>; VIEWS = eye, target in game space, lens angle"""
    d = os.environ.get("PREVIEW")
    if not d: return
    sc = bpy.context.scene; ob = [o for o in sc.objects if o.type == "MESH"][0]; cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.clip_end = 5000; sc.render.engine = "BLENDER_EEVEE_NEXT"
    for m in ob.data.materials:
        nt = m.node_tree; bs = nt.nodes.get("Principled BSDF"); out = [n for n in nt.nodes if n.type == "OUTPUT_MATERIAL"][0]; em = nt.nodes.new("ShaderNodeEmission"); nt.links.new(bs.inputs["Base Color"].links[0].from_socket, em.inputs[0]); nt.links.new(em.outputs[0], out.inputs[0])
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (0.02, 0.02, 0.06, 1); sc.view_settings.view_transform = "Standard"; sc.eevee.taa_render_samples = 8; sc.render.resolution_x = 800; sc.render.resolution_y = 450
    for i, (e, t, fov) in enumerate(VIEWS.get(name, [((0, 300, 400), (0, 10, 0), 50)])):
        cam.location = G(*e); cam.rotation_euler = (G(*t) - G(*e)).to_track_quat("-Z", "Y").to_euler(); cam.data.angle = math.radians(fov); sc.render.filepath = os.path.join(d, name + "_" + "abcdef"[i] + ".png"); bpy.ops.render.render(write_still=True)
_run = "manifest = " + _mb.split("\nmanifest = ")[1].replace("_mb1", "_im1").replace("SEEDMB", "SEEDIM")
exec(_run)
