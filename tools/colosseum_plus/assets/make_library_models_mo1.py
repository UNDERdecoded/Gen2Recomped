# COLOSSEUM+ asset library (MO1, 2026-12-30; user: "models composed of primitive objects still that look like squares put together"):
# OUTDOOR pieces RE-MADE - ORIGINAL models (no disc data, no game art; every shape and picture generated here, seeded). Each keeps the
# origin, footprint, height, doors and walked surface of the model it stands in for (BOUNDS; the script prints how far off it is).
#   * lib_rb1_station_mo1     ORRE RAIL's ticket office     * lib_signal_box_mo1   the signal box     * lib_halftrack_mo1   the half-track
#   * lib_gl_tent_mo1         the retrieval team's tent     * lib_pier_mo1         the wooden pier    * lib_wt_tower_mo1    the white tower
#   * lib_headframe_mo1       the mine's headframe          * lib_stranded_boat_mo1   the fishing boat on the sand
#   blender.exe -b --factory-startup --python make_library_models_mo1.py -- <outdir> [name,name,...]
import os, sys
_ho = os.path.dirname(os.path.abspath(__file__)); _rd = lambda n: open(os.path.join(_ho, n), encoding="utf-8").read()
_mv = _rd("make_library_models_mv1.py"); exec(_mv.split("\n@model\ndef lib_rb2_loco_mv1")[0]); exec("LOW = [False]\ndef far(fn):" + _mv.split("\ndef far(fn):")[1].split("\n@far\n@model\ndef lib_wagon_mv1")[0])
_mb = _rd("make_library_models_mb1.py"); exec("from mathutils import Quaternion\nSEEDMB = 9200\ndef image(" + _mb.split("\ndef image(")[1].split("\ndef tollhouse(")[0]); _jpg = "def export_jpg" + _mb.split("\ndef export_jpg")[1].split("\nmanifest = ")[0]
_fo = _rd("make_library_models_fos1.py"); SAND = hx("#DDBB88"); exec("def drift(" + _fo.split("\ndef drift(")[1].split("\n@model")[0])
exec("def preview" + _rd("make_library_models_rt1.py").split("def preview")[1].split("\nmanifest = ")[0]); exec(_jpg)
MODELS.clear(); SEEDMO = 9301
BOUNDS = {"lib_rb1_station_mo1": ((-22.73, -18, 0), (19, 13, 31)), "lib_signal_box_mo1": ((-17.01, -24, 0), (22.54, 11.01, 37)), "lib_halftrack_mo1": ((-30.31, -11.5, 0), (30.4, 11.5, 48.02)),
          "lib_gl_tent_mo1": ((-25.6, -20.6, -0.04), (25.6, 20.6, 25)), "lib_pier_mo1": ((-8, -85.85, -6), (8.8, 0, 7.4)), "lib_wt_tower_mo1": ((-12.4, -13.7, -0.08), (12.4, 12.4, 60.62)),
          "lib_headframe_mo1": ((-13, -41, -0.49), (13, 34.76, 61)), "lib_stranded_boat_mo1": ((-28.04, -23.28, -0.3), (34.09, 17.62, 27.61))}


_sbox = Side.box
def light_boxes(on):                                                       # small wall fittings without their bevels (a third of the triangles)
    Side.box = (lambda s, B, u, o, z, a, b, c, col, mi, bevel=0.15, **k: _sbox(s, B, u, o, z, a, b, c, col, mi, 0 if bevel < 0.16 else bevel, **k)) if on else _sbox

_rbeam = rbeam
def light_beams(on):                                                       # thin beams square in section (half the triangles)
    global rbeam
    rbeam = (lambda B, c, s, r, col, mi, axis='x', ch=0.3, uv=0.03, n=1, sharp=0.6: _rbeam(B, c, s, r, col, mi, axis, min(ch, 0.12), uv, 0 if min(s) < 1.3 else n, sharp)) if on else _rbeam

# ---- helpers of MO1 --------------------------------------------------------------------------------------------------------------
def gr(k): return (k, k, k, 1)

def corr(B, a, b, c, d, n, amp, col, mi, under=None, rows=2, seed=0, s=0.03):
    """a corrugated sheet: a, b = its low edge left to right (seen from above), c, d = its high edge right to left"""
    a, b, c, d = (Vector(p) for p in (a, b, c, d)); nn = (b - a).cross(d - a).normalized(); G = []
    for i in range(2 * n + 1):
        t = i / (2 * n); G.append([(a + (b - a) * t).lerp(d + (c - d) * t, r / rows) + nn * (amp * (1 if i % 2 else -1) + 0.12 * noise.noise(Vector((i * 0.3, r, seed + 5)))) for r in range(rows + 1)])
    for up in ((True, False) if under else (True,)):
        V = [[B.bm.verts.new(p - (Vector((0, 0, 0)) if up else nn * 0.22)) for p in r] for r in G]; fs = []
        for i in range(2 * n):
            for r in range(rows): q = [V[i][r], V[i + 1][r], V[i + 1][r + 1], V[i][r + 1]]; fs.append(B.bm.faces.new(q if up else q[::-1]))
        paint(B, fs, (lambda c_, n_: shade(col, 0.92 + 0.16 * hash1(int(c_.x * 0.31), seed, 3))) if up else under, mi, s, 3.0)

def ringx(x, hy, z0, z1, r, n=2): return [(x, y, (z0 + z1) / 2 + z) for y, z in tube(hy, (z1 - z0) / 2, r, n)]

def boards(B, S, u0, u1, z0, z1, bw, out, th, mi, cols, rnd, skip=()):
    n = max(1, round((u1 - u0) / bw)); w = (u1 - u0) / n
    for i in range(n):
        u = u0 + (i + 0.5) * w
        if any(p < u < q for p, q in skip): continue
        fs = S.box(B, u, out, (z0 + z1) / 2, w - 0.12, th, z1 - z0 + rnd.uniform(-0.15, 0.15), shade(rnd.choice(cols), rnd.uniform(0.86, 1.1)), mi, 0); boxuv(B, fs, 16, (rnd.random(), rnd.random())); grain(B, fs)

def clap(B, S, u0, u1, z0, z1, n, out, mi, col, rnd):
    """lapped boards along a wall"""
    h = (z1 - z0) / n
    for i in range(n):
        a = z0 + i * h; c = shade(col, rnd.uniform(0.92, 1.06)); q = rnd.random(); L = (u1 - u0) / 18
        face(B, [S.p(u0, out + 0.38, a), S.p(u1, out + 0.38, a), S.p(u1, out, a + h), S.p(u0, out, a + h)], S.n, c, mi, [(q, i * 0.2), (q + L, i * 0.2), (q + L, i * 0.2 + 0.2), (q, i * 0.2 + 0.2)])
        face(B, [S.p(u0, out + 0.38, a), S.p(u1, out + 0.38, a), S.p(u1, out, a), S.p(u0, out, a)], (0, 0, -1), shade(col, 0.45), mi)

UNIT = [(0, 0), (1, 0), (1, 1), (0, 1)]
def pane(B, S, u0, u1, z0, z1, o, col, mi, uv=None): return face(B, [S.p(u0, o, z0), S.p(u1, o, z0), S.p(u1, o, z1), S.p(u0, o, z1)], S.n, col, mi, uv)

def sash(B, S, u, a, b, w, dep, wd, gl, col, nx=2, nz=2, sill=True, fr=0.5):
    pane(B, S, u - w / 2, u + w / 2, a, b, -dep, WHITE, gl, UNIT); d = -dep + 0.25; m = (a + b) / 2
    for s in (-1, 1): S.box(B, u + s * (w / 2 - fr / 2), d, m, fr, 0.5, b - a, col, wd, 0); S.box(B, u, d, m + s * ((b - a) / 2 - fr / 2), w - 2 * fr, 0.5, fr, col, wd, 0)
    for i in range(1, nx): S.box(B, u - w / 2 + w * i / nx, d - 0.05, m, 0.3, 0.35, b - a - fr, col, wd, 0)
    for i in range(1, nz): S.box(B, u, d - 0.05, a + (b - a) * i / nz, w - fr, 0.35, 0.3, col, wd, 0)
    if sill: S.box(B, u, 0.4, a - 0.35, w + 1.6, 1.7, 0.7, shade(col, 0.95), wd, 0.15); S.box(B, u, 0.25, b + 0.5, w + 1.4, 0.9, 1.0, shade(col, 0.95), wd, 0.15)

def arch(B, M, w, h, fw, d, col, mi, gcol, gl, K=8, foot=0.0):
    """an arched opening on a wall: M puts x = right, -y = out, z = up from the sill; a frame standing out by d round a sunk pane"""
    R3 = M.to_3x3(); P = lambda x, z, o: M @ Vector((x, -o, z)); D = lambda x, z, o: R3 @ Vector((x, -o, z)); zc = h - w / 2
    def path(q): r = w / 2 + q; return [(-r, -foot), (-r, zc)] + [(-math.cos(pi * k / K) * r, zc + math.sin(pi * k / K) * r) for k in range(1, K)] + [(r, zc), (r, -foot)]
    I, O = path(0), path(fw)
    for k in range(len(I) - 1):
        a, b, e, g = I[k], I[k + 1], O[k], O[k + 1]; mx, mz = e[0] + g[0], (0 if k in (0, len(I) - 2) else e[1] + g[1] - 2 * zc); c = col(k) if callable(col) else col; u0, u1 = k * 0.3, k * 0.3 + 0.27
        face(B, [P(*a, d), P(*b, d), P(*g, d), P(*e, d)], D(0, 0, 1), c, mi, [(u0, 0), (u1, 0), (u1, 0.2), (u0, 0.2)]); face(B, [P(*e, d), P(*g, d), P(*g, -0.4), P(*e, -0.4)], D(mx, mz, 0), shade(c, 0.85), mi, [(u0, 0.2), (u1, 0.2), (u1, 0.35), (u0, 0.35)])
        face(B, [P(*a, d), P(*b, d), P(*b, 0.06), P(*a, 0.06)], D(-mx, -mz, 0), shade(c, 0.55), mi, [(u0, 0), (u1, 0), (u1, 0.1), (u0, 0.1)])
    face(B, [P(x, z, 0.06) for x, z in I], D(0, 0, 1), gcol, gl, [(x / w + 0.5, (z + foot) / (h + foot)) for x, z in I])

def wheelmark(B, c, R, mi, col, col2):
    c = Vector(c); torus(B, c, R, R * 0.13, 16, 5, col, mi, axis=(0, 1, 0)); torus(B, c, R * 0.3, R * 0.12, 8, 4, col2, mi, axis=(0, 1, 0))
    for k in range(8): a = k * tau / 8; v = Vector((math.cos(a), 0, math.sin(a))) * R; rod(B, c + v * 0.3, c + v * 0.95, R * 0.07, 5, col, mi)

def tex_slate(name, a, b, seed, rows=8, cols=8, w=128, h=128):
    """slates: staggered courses, a dark lower edge, each one its own tone, some lichen"""
    def fn(x, y):
        r = y * rows // h; fy = (y * rows / h) % 1; xx = x * cols / w + (0.5 if r % 2 else 0); c = int(xx) % cols; fx = xx % 1; t = hash1(r, c, seed); n = noise.noise(Vector((x * 0.09, y * 0.09, seed)))
        g = (0.84 + 0.26 * t + 0.10 * n) * (0.55 if min(fx, 1 - fx) < 0.05 else 1) * (0.62 if fy < 0.08 else 0.86 + 0.14 * min(1, fy * 2.4))
        m = mixc(a, b, t + n); m = mixc(m, (0.62, 0.52, 0.36), max(0, noise.noise(Vector((x * 0.05, y * 0.05, seed + 7))) - 0.15)); return [v * g for v in m]
    return image(name, w, h, fn)

def tex_paint(name, seed, w=128, h=128):
    """desert paint in near white: dust lying in soft clouds, faint wipes, a few chips down to the primer"""
    def fn(x, y):
        u, v = x / w * tau, y / h * tau; P = Vector((math.cos(u) * 1.6, math.sin(u) * 1.6, math.cos(v) * 1.6 + seed)); Q = Vector((math.sin(v) * 1.6, 0, seed)); P = P + Q; n1, n2, n3 = noise.noise(P * 0.9), noise.noise(P * 3.1), noise.noise(P * 9 + Vector((3, 1, 7)))
        g = 0.93 + 0.08 * n1 + 0.05 * n2; c = [g, g * (0.985 + 0.02 * n1), g * (0.96 + 0.05 * n1)]
        if n3 > 0.66: c = [k * m for k, m in zip(c, (0.72, 0.62, 0.55))]
        elif n3 > 0.61: c = [min(1, k * 1.07) for k in c]
        return c
    return image(name, w, h, fn)

def cowl(B, c, mi, col, k=1.0):
    """a stove pipe: flange, collar, rain cap (7.6 k tall)"""
    lathe(B, [(1.9, 0), (1.7, 0.6 * k), (1.1, 0.9 * k), (1.1, 5.6 * k), (1.35, 5.8 * k), (1.35, 6.2 * k)], 10, col, mi, c=c); lathe(B, [(1.9, 7.0 * k), (1.7, 7.2 * k), (0.5, 7.55 * k), (0.001, 7.6 * k)], 10, col, mi, c=c); lathe(B, [(0.8, 6.0 * k), (0.8, 7.1 * k)], 6, hx("#202020"), mi, c=c)

def bracket(B, S, u, w, prof, col, mi):
    """a cut bracket on a wall: prof = [(out, z)], its last two points lie on top"""
    n = len(prof); q = [S.p(u + s * w / 2, o, z) for s in (-1, 1) for o, z in prof]
    for s, r in ((-1, q[:n]), (1, q[n:])): face(B, r, S.t * s, col, mi)
    for j in range(n - 2): face(B, [q[j], q[j + 1], q[j + 1 + n], q[j + n]], S.n - Vector((0, 0, 0.6)), shade(col, 0.9), mi)


# ---- the models of MO1 -----------------------------------------------------------------------------------------------------------
@model
def lib_rb1_station_mo1():
    nm = "mo1_station"; light_boxes(True); rnd = random.Random(SEEDMO + 1); B = Builder(); W, D, H = 34.0, 18.0, 19.0; per = 104.0
    holes = {0: [(-6, 5.0, 13.0, 12.0), (9, 0.4, 13.2, 7.0)], 1: [(0, 7.0, 13.2, 8.0)], 3: [(0, 7.0, 13.2, 8.0)]}; hu = [(Side(k, W, D).u0 + Side(k, W, D).L + q[0], q[1], q[3]) for k, l in holes.items() for q in l if q[1] > 3]
    pla = B.mat(material(nm + "_plaster", tex_wall(nm + "_plaster", per, H, hu, hx("#E0BE8C"), hx("#A8835A"), [hx("#B4714E"), hx("#A05E40"), hx("#C4845C")], hx("#CDB58E"), 23, 0.02, side_len=[0, 34, 52, 86])))
    wd = B.mat(material(nm + "_wood", tex_grain(nm + "_grain", 5))); tin = B.mat(material(nm + "_tin", tex_neutral(nm + "_tin", 31, rust=0.12))); sto = B.mat(material(nm + "_stone", tex_stone(nm + "_stone", hx("#C9B08A"), hx("#A08660"), hx("#DCCBA8"), 5, 96, 96))); gl = B.mat(material(nm + "_glass", tex_glass(nm + "_glass"))); mi = B.mat(material(nm + "_vc"))
    TEAL, TEALD, CR, RD, W1, W2, W3, TN, IR = hx("#4F8C86"), hx("#35635F"), hx("#F0E4C6"), hx("#B8402E"), hx("#A5764A"), hx("#7E5636"), hx("#C2935E"), hx("#A9B4B4"), hx("#3E4448")
    # the platform: dressed stone edge, a boardwalk in front
    grab(B, lambda: band(B, 38, 22, [(0, 0), (0, 0.7), (-0.18, 0.8), (0, 0.9), (0, 1.6), (-0.35, 2.0), (-2.2, 2.0)], lambda k, i, j: gr(0.93 + 0.12 * hash1(k, i // 2, j // 3)), sto, 10, 0.12), T(0, 2, 0))
    f = B.quad([(-18.9, -8.9, 1.9), (18.9, -8.9, 1.9), (18.9, 12.9, 1.9), (-18.9, 12.9, 1.9)], WHITE, sto); boxuv(B, [f], 14)
    for i in range(17): fs = bx(B, (-17.7 + i * 2.21, -13.0, 0.85), (2.06, 9.6 - rnd.uniform(0, 0.35), 0.7), shade(rnd.choice((W1, W3, W1)), rnd.uniform(0.82, 1.05)), wd, bevel=0); boxuv(B, fs, 14, (rnd.random(), rnd.random())); grain(B, fs)
    for y in (-16.6, -9.6): bx(B, (0, y, 0.28), (36.6, 0.9, 0.6), W2, wd, bevel=0)
    bx(B, (0, -17.78, 0.55), (37.2, 0.44, 1.1), W2, wd, bevel=0.1)
    def booth():
        shell(B, W, D, H, holes, pla, 1.5, 6.0, 0.22, 0.0, 0.35, (0.70, 0.60, 0.46, 1)); S0 = Side(0, W, D)
        for k in range(4):                                                      # a board dado with its rail, corner posts, brackets under the eaves
            S = Side(k, W, D); L = S.L; boards(B, S, -L, L, 0, 4.2, 1.9, 0.16, 0.36, wd, (TEAL, TEAL, TEALD), rnd, [(5.2, 12.8)] if k == 0 else [])
            for a, b in ([(-L - 0.4, 5.3), (12.7, L + 0.4)] if k == 0 else [(-L - 0.4, L + 0.4)]): S.box(B, (a + b) / 2, 0.35, 4.45, b - a, 0.8, 0.6, CR, wd, 0.12)
            S.box(B, 0, 0.3, H - 0.9, 2 * L + 0.7, 0.65, 1.7, CR, wd, 0.12); n = 8 if k % 2 == 0 else 5
            for i in range(n): bracket(B, S, -L + (i + 0.5) * 2 * L / n, 0.7, [(0.6, H - 2.6), (1.0, H - 1.5), (2.0, H - 0.6), (2.0, H - 0.1), (0.6, H - 0.1)], W2, wd)
            for s in (-1, 1): S.box(B, s * (L - 0.25), 0.22, H / 2, 1.5, 0.55, H, shade(CR, 0.96), wd, 0.12)
        # the ticket window: a lit room behind brass bars, a moulded frame, a counter on two brackets
        u, a, b, w = holes[0][0]; pane(B, S0, u - 6, u + 6, a, b, -1.45, hx("#4A3A26"), mi)
        for z0, z1, x0, x1, c in ((a, a + 3.4, -5.4, -1.6, "#6A4A2A"), (a + 4.4, a + 7.0, -5.4, -1.2, "#8A6436"), (a, a + 2.6, 1.6, 5.4, "#5A6A60")): pane(B, S0, u + x0, u + x1, z0, z1, -1.3, hx(c), mi)
        for i in range(6): S0.box(B, u - 5.0 + i * 0.62, -1.2, a + 5.0, 0.42, 0.1, 1.0, hx(("#D8C48A", "#C85A40", "#5E9AA0")[i % 3]), mi, 0)
        lathe(B, [(1.7, 0), (0.7, 1.1), (0.001, 1.3)], 8, hx("#FFE6A0"), mi, c=tuple(S0.p(u + 1.5, -0.9, b - 1.9)))
        for s in (-1, 1): S0.box(B, u + s * 6.4, 0.3, (a + b) / 2 + 0.2, 1.0, 1.0, b - a + 1.6, RD, wd, 0.18)
        S0.box(B, u, 0.35, b + 0.7, 14.8, 1.2, 1.5, RD, wd, 0.25); S0.box(B, u, 0.55, b + 1.65, 15.6, 1.7, 0.5, CR, wd, 0.12)
        for k in range(7): p = S0.p(u - 4.8 + k * 1.6, -0.35, a); rod(B, p, p + Vector((0, 0, b - a)), 0.19, 6, BRASS, mi)
        rod(B, S0.p(u - 6, -0.35, a + 3.1), S0.p(u + 6, -0.35, a + 3.1), 0.16, 6, BRASS, mi); S0.box(B, u, 1.5, a - 0.4, 14.6, 3.5, 0.7, W3, wd, 0.2)
        for s in (-1, 1): bracket(B, S0, u + s * 5.2, 0.7, [(0.3, a - 4.2), (1.0, a - 3.4), (1.5, a - 1.8), (2.7, a - 0.8), (0.3, a - 0.8)], W2, wd)
        lathe(B, [(0.75, 0), (0.75, 0.15), (0.6, 0.5), (0.25, 0.8), (0.12, 1.0), (0.001, 1.05)], 8, BRASS, mi, c=tuple(S0.p(u + 4.6, 2.2, a - 0.05)))
        # the door: frame, a raised panel, a glazed top, a knob
        u, a, b, w = holes[0][1]; pane(B, S0, u - 3.5, u + 3.5, a, b, -1.0, TEALD, wd)
        for s in (-1, 1): S0.box(B, u + s * 3.9, 0.3, (a + b) / 2, 1.0, 0.9, b - a + 0.4, CR, wd, 0.15); S0.box(B, u + s * 2.9, -0.7, (a + b) / 2, 1.1, 0.5, b - a - 0.2, TEAL, wd, 0.1)
        S0.box(B, u, 0.35, b + 0.6, 9.4, 1.1, 1.2, CR, wd, 0.2)
        for z in (a + 0.8, a + 6.0, b - 0.6): S0.box(B, u, -0.7, z, 4.8, 0.5, 1.2, TEAL, wd, 0)
        S0.box(B, u, -0.8, a + 3.4, 3.4, 0.4, 3.2, TEAL, wd, 0.18); pane(B, S0, u - 2.3, u + 2.3, a + 6.6, b - 1.2, -0.92, WHITE, gl, UNIT); S0.box(B, u, -0.8, (a + 5.4 + b) / 2, 0.3, 0.3, 5, TEAL, wd, 0)
        B.blob(S0.p(u + 2.7, -0.2, a + 6.2), (0.42, 0.42, 0.42), 1, 1.0, BRASS, mi, None, amp=0, flat_bottom=False)
        for k in (1, 3):
            S = Side(k, W, D); sash(B, S, 0, 7.0, 13.2, 8.0, 1.2, wd, gl, CR, 3, 2)
            for s in (-1, 1):                                                    # louvred shutters folded back
                S.box(B, s * 6.0, 0.35, 10.1, 3.4, 0.3, 6.6, TEALD, wd, 0)
                for z in range(6): S.box(B, s * 6.0, 0.62, 7.6 + z * 1.0, 2.5, 0.35, 0.62, TEAL, wd, 0)
                for q in (-1, 1): S.box(B, s * 6.0 + q * 1.5, 0.62, 10.1, 0.45, 0.45, 6.6, TEAL, wd, 0)
        S = Side(2, W, D); S.box(B, 9, 0.5, 9.0, 1.3, 0.8, 1.3, hx("#6A6E70"), mi, 0.2); rod(B, S.p(9, 0.6, 9), S.p(9, 0.6, H - 1), 0.28, 6, hx("#6A6E70"), mi)
        for i, (x, h, z) in enumerate(((-9, 3.0, 1.5), (-5.5, 2.4, 1.2), (-7.4, 2.2, 4.1))): S.box(B, x, 1.3, z, 3.2, 1.3, h, shade(W1, 0.9 + 0.1 * i), wd, 0.2)
    grab(B, booth, T(0, 2, 2))
    # the roof: ribbed tin falling to the front, barge boards, the stove pipe with its cowl
    corr(B, (-18.6, -8.6, 22.3), (18.6, -8.6, 22.3), (18.6, 12.6, 24.5), (-18.6, 12.6, 24.5), 16, 0.22, TN, tin, hx("#6A5A48"), 1, 3)
    for s in (-1, 1): grab(B, lambda: prism(B, [(-8.6, 21.4), (12.6, 23.6), (12.6, 24.95), (-8.6, 22.75)], -0.2, 0.2, 0.08, CR, wd), T(s * 18.6, 0, 0) @ Rz(pi / 2))
    bx(B, (0, 12.4, 23.0), (37, 0.5, 3.4), CR, wd, bevel=0.1); cowl(B, (12, 7, 23.6), mi, IR, 0.965)
    # the awning: four turned posts on stone shoes with curved braces, a beam, rafters, ribbed tin, a scalloped valance
    ay = -16.0
    for x in (-15, -5, 5, 15):
        lathe(B, [(1.25, 0), (1.25, 0.9), (0.95, 1.3)], 8, gr(0.95), sto, c=(x, ay, 1.0)); lathe(B, [(0.72, 1.2), (0.72, 4.4), (0.95, 4.7), (0.95, 5.1), (0.6, 5.5), (0.66, 9), (0.58, 13.2), (0.9, 13.6), (0.9, 14.0), (0.7, 14.3), (0.7, 17.4)], 8, lambda i, k: CR if k in (2, 3, 7) else TEAL, wd, c=(x, ay, 1.0), uvu=1, uvv=0.05)
        for s in (-1, 1):
            if abs(x + s * 3) < 17.5: rail(B, [Vector((x + s * (0.4 + 3.4 * (1 - math.cos(t))), ay, 14.6 + 3.9 * math.sin(t))) for t in (0, 0.5, 1.0, pi / 2)], 0.38, CR, wd, 4)
        rbeam(B, (x, -12.0, 20.0), (0.9, 9.4, 0.9), 0.15, W2, wd, "y")
    rbeam(B, (0, ay, 19.0), (35.6, 1.5, 1.5), 0.25, W1, wd); n = 18
    for i in range(n):                                                          # the valance: cut boards, cream and red by turns
        x = -17.7 + (i + 0.5) * 35.4 / n; w = 35.4 / n / 2 - 0.07; c = CR if i % 2 else RD
        for y, sg in ((-17.75, -1), (-17.55, 1)): face(B, [(x - w, y, 19.7), (x - w, y, 18.3), (x - w * 0.7, y, 17.75), (x, y, 17.5), (x + w * 0.7, y, 17.75), (x + w, y, 18.3), (x + w, y, 19.7)], (0, sg, 0), c if sg < 0 else shade(c, 0.6), mi)
    corr(B, (-18.2, -17.95, 19.7), (18.2, -17.95, 19.7), (18.2, -7.3, 22.2), (-18.2, -7.3, 22.2), 15, 0.22, shade(TN, 1.05), tin, hx("#7A6A54"), 1, 8)
    # the name board: a shaped red board, a cream rule, the line's wheel, two lamps on swan necks
    out = [(-13.2, 24.4), (13.2, 24.4), (13.2, 28.2), (12.2, 28.6), (11.6, 29.5), (4.6, 29.6), (3.4, 30.4), (0, 30.85), (-3.4, 30.4), (-4.6, 29.6), (-11.6, 29.5), (-12.2, 28.6), (-13.2, 28.2)]
    prism(B, out, -9.0, -8.3, 0.16, CR, wd); prism(B, [(x * 0.95, 27.2 + (z - 27.2) * 0.86) for x, z in out], -9.35, -8.9, 0.14, RD, wd)
    for s in (-1, 1):
        rbeam(B, (s * 7.6, -9.5, 27.0), (7.4, 0.35, 1.5), 0.1, CR, wd, n=0); rbeam(B, (s * 10, -8.0, 25.0), (0.8, 0.6, 5.2), 0.1, W2, wd, "z"); rod(B, (s * 10, -8, 27.5), (s * 10, -2, 23.3), 0.25, 5, IR, mi)
        rail(B, [(s * 7.6, -8.6, 29.3), (s * 7.6, -8.8, 30.4), (s * 7.6, -10.0, 30.7), (s * 7.6, -10.9, 30.2)], 0.16, IR, mi, 4); lathe(B, [(1.0, 0), (0.5, 0.75), (0.2, 0.9)], 8, TEAL, mi, c=(s * 7.6, -10.9, 29.3)); lathe(B, [(0.001, 0.05), (0.8, 0.12)], 8, hx("#FFEFC0"), mi, c=(s * 7.6, -10.9, 29.2))
    turned(B, [(2.6, 0), (2.6, 0.3), (0.001, 0.3)], 16, hx("#7E2A20"), mi, T(0, -9.3, 27.2) @ Rx(pi / 2)); wheelmark(B, (0, -9.8, 27.2), 2.35, mi, CR, BRASS)
    # the platform clock on its scroll bracket
    cx, cy, cz = -19.9, -7.5, 19.0; FA = hx("#F6EFDC"); turned(B, [(2.45, -0.75), (2.8, -0.6), (2.8, 0.6), (2.45, 0.75), (2.3, 0.6), (0.001, 0.6)], 20, lambda i, k: FA if k == 4 else IR, mi, T(cx, cy, cz) @ Rx(pi / 2)); turned(B, [(2.5, 0.77), (0.001, 0.77)], 20, FA, mi, T(cx, cy, cz) @ Rx(-pi / 2))
    for k in range(12): a = k * tau / 12; r0 = 1.55 if k % 3 == 0 else 1.85; rod(B, (cx + math.cos(a) * r0, cy - 0.68, cz + math.sin(a) * r0), (cx + math.cos(a) * 2.1, cy - 0.68, cz + math.sin(a) * 2.1), 0.09, 4, SOOT, mi)
    for dx, dz, r in ((0, 1.75, 0.12), (1.15, 0.4, 0.14)): rod(B, (cx, cy - 0.75, cz), (cx + dx, cy - 0.75, cz + dz), r, 4, SOOT, mi)
    rod(B, (-17, cy + 0.2, 22.0), (cx - 0.3, cy, 22.0), 0.22, 6, IR, mi); rod(B, (cx, cy, 21.7), (cx, cy, 22.1), 0.2, 6, IR, mi); rail(B, [(-17, cy + 0.2, 17.5), (-17.4, cy + 0.2, 20.2), (-18.2, cy + 0.1, 21.6), (cx, cy, 22.0)], 0.18, IR, mi, 4)
    # a lantern by the door, a slatted bench, parcels, a milk can
    rail(B, [(14.7, -7.1, 16.4), (14.7, -8.4, 17.1), (14.7, -9.8, 16.6)], 0.17, IR, mi, 4); lathe(B, [(0.001, 0), (0.6, 0), (0.95, 0.35), (0.8, 2.0)], 6, lambda i, k: hx("#FFE2A0") if k == 2 else IR, mi, c=(14.7, -9.8, 13.9), smooth=False); lathe(B, [(1.15, 1.95), (0.35, 2.7), (0.001, 2.75)], 6, IR, mi, c=(14.7, -9.8, 13.9))
    for i in range(4): rbeam(B, (-12, -10.7 - i * 0.8, 4.4), (10.4, 0.62, 0.34), 0.05, W3, wd, n=0)
    for i in range(3): rbeam(B, (-12, -9.9 + i * 0.12, 5.6 + i * 1.0), (10.4, 0.34, 0.72), 0.05, W3, wd, n=0)
    for x in (-16.3, -7.7): rail(B, [(x, -13.3, 1.2), (x, -13.0, 4.1), (x, -10.4, 4.1), (x, -9.7, 7.9)], 0.24, IR, mi, 5); rail(B, [(x, -10.0, 1.2), (x, -10.5, 4.1)], 0.24, IR, mi, 5); rail(B, [(x, -13.0, 4.1), (x, -13.1, 5.7), (x, -10.2, 5.9)], 0.2, IR, mi, 4)
    bx(B, (13.2, -11.2, 3.0), (5.0, 3.6, 3.6), W1, wd, bevel=0.22)
    for s in (-1, 1): bx(B, (13.2 + s * 2.0, -11.2, 3.0), (0.6, 3.9, 3.9), W2, wd, bevel=0.1)
    bx(B, (13.0, -11.1, 5.7), (3.4, 2.6, 1.6), hx("#C9A876"), mi, bevel=0.2); rod(B, (11.2, -11.1, 6.55), (14.8, -11.1, 6.55), 0.1, 4, CR, mi); rod(B, (13.0, -12.45, 6.55), (13.0, -9.7, 6.55), 0.1, 4, CR, mi)
    lathe(B, [(1.1, 0), (1.25, 0.2), (1.25, 2.6), (0.75, 3.4), (0.75, 3.9), (0.95, 4.0), (0.9, 4.3), (0.001, 4.4)], 10, hx("#B4BEC0"), tin, c=(16.8, -13.2, 1.2))
    B.finish("lib_rb1_station_mo1", ao=0.24, top=0.20, bounce=0.12)


@model
def lib_signal_box_mo1():
    nm = "mo1_sigbox"; light_boxes(True); rnd = random.Random(SEEDMO + 2); B = Builder(); W, D, H = 30.0, 18.0, 12.0
    holes = {0: [(-8, 3.2, 9.0, 5.0), (8, 3.2, 9.0, 5.0)], 2: [(-7, 3.2, 9.0, 5.0), (7, 3.2, 9.0, 5.0)], 3: [(0, 3.2, 9.0, 4.0)]}
    bri = B.mat(material(nm + "_brick", tex_wall(nm + "_brick", 96.0, H, [], hx("#A4553E"), hx("#5E3428"), [hx("#A85640"), hx("#94463A"), hx("#B8684A"), hx("#8A4234")], hx("#C6A98C"), 29, 2.0, course=1.0, blen=2.6)))
    wd = B.mat(material(nm + "_wood", tex_grain(nm + "_grain", 7))); sl = B.mat(material(nm + "_slate", tex_slate(nm + "_slate", hx("#8C98A0"), hx("#76838C"), 5))); gl = B.mat(material(nm + "_glass", tex_glass(nm + "_glass", "#24363E", "#A8CCD0"))); sto = B.mat(material(nm + "_stone", tex_stone(nm + "_stone", hx("#CDBFA4"), hx("#A8977C"), hx("#DED4BE"), 6, 64, 64))); mi = B.mat(material(nm + "_vc"))
    CR, GN, GND, W1, W2, IR = hx("#EFE4C8"), hx("#2F7050"), hx("#1F4C38"), hx("#A5764A"), hx("#7A5436"), hx("#4A4E52")
    shell(B, W, D, H, holes, bri, 1.2, 6.0, 0.12, 0.0, 0.2, (0.62, 0.52, 0.46, 1)); band(B, W, D, [(0.55, 0), (0.55, 1.1), (0.0, 1.5)], WHITE, sto, 6, 0.1)
    for k, l in holes.items():
        S = Side(k, W, D)
        for u, a, b, w in l:
            sash(B, S, u, a, b, w, 1.0, wd, gl, GND, 3, 2, False, 0.4); S.box(B, u, 0.45, a - 0.3, w + 1.4, 1.5, 0.7, WHITE, sto, 0.15)
            for i in range(7): t = (i - 3) / 3; S.box(B, u + t * (w / 2 + 0.5), 0.15, b + 0.9 - 0.30 * t * t, 0.82, 0.5, 1.7, shade(hx("#B8684A"), 0.85 + 0.25 * hash1(i, u, k)), mi, 0.08, roll=t * 0.16)      # a flat arch of standing bricks
    # the cabin: lapped cream boards on a moulded sill, a band of sash windows all round, green posts
    W1_, D1_ = 31.0, 19.0; z0 = 12.0; band(B, W1_, D1_, [(-0.8, z0 - 0.3), (0.6, z0 - 0.1), (0.75, z0 + 0.5), (0.3, z0 + 0.9), (0.0, z0 + 1.0)], GN, wd, 2); C = lambda k: Side(k, W1_, D1_)
    for k in range(4):
        S = C(k); L = S.L; a, b = 18.6, 24.4; lim = (-L, L) if k != 1 else (-L, 4.4)
        clap(B, S, -L + 0.4, (L if k != 1 else 4.6) - 0.4, 13.0, 18.0, 6, 0.0, wd, CR, rnd); pane(B, S, -L, L, 24.6, 26.2, 0, CR, wd)
        S.box(B, (lim[0] + lim[1]) / 2, 0.35, 18.25, lim[1] - lim[0], 1.2, 0.55, GN, wd, 0.12); S.box(B, 0, 0.3, 24.75, 2 * L + 0.4, 0.8, 0.6, GN, wd, 0.12); n = (5, 2, 5, 3)[k]; w = (lim[1] - lim[0] - 0.8) / n
        for i in range(n): sash(B, S, lim[0] + 0.4 + (i + 0.5) * w, a, b, w - 0.6, 0.55, wd, gl, CR, 2, 2, False, 0.42)
        for i in range(1, n): S.box(B, lim[0] + 0.4 + i * w, 0.05, (a + b) / 2, 0.7, 1.3, b - a + 0.2, GN, wd, 0.1)
        for s in (-1, 1): S.box(B, s * (L - 0.3), 0.0, 19.0, 1.1, 1.3, 12.4, GN, wd, 0.12)
    S = C(1); u = 6.9; pane(B, S, 4.4, 9.4, 13.0, 24.6, 0, CR, wd); pane(B, S, u - 2, u + 2, 13.7, 22.0, 0.12, GND, wd)      # the door at the landing
    for s in (-1, 1): S.box(B, u + s * 2.2, 0.25, 18.0, 0.5, 0.6, 8.8, CR, wd, 0.08); S.box(B, u + s * 1.6, 0.3, 17.85, 0.75, 0.3, 8.2, GN, wd, 0)
    for z in (14.2, 17.6, 21.6): S.box(B, u, 0.3, z, 2.6, 0.3, 0.8, GN, wd, 0)
    S.box(B, u, 0.25, 22.4, 5.0, 0.8, 0.6, CR, wd, 0.1); pane(B, S, u - 1.2, u + 1.2, 18.0, 21.2, 0.18, WHITE, gl, UNIT); B.blob(S.p(u - 1.6, 0.6, 17.7), (0.28,) * 3, 0, 1.0, BRASS, mi, None, amp=0, flat_bottom=False)
    # the hipped slate roof, course by course, lead rolls and finials, boarded soffit, brackets, gutters
    ex, ey, ez, rx, rz, N = 17.0, 11.0, 26.0, 9.0, 33.0, 8
    for k in range(4):
        def P(s, t): x, y, z = ex + (rx - ex) * t, ey * (1 - t), ez + (rz - ez) * t - 0.35 * math.sin(pi * t); return Vector(((s * x, -y, z), (x, s * y, z), (-s * x, y, z), (-x, -s * y, z))[k])
        nn = (P(1, 0) - P(-1, 0)).cross(P(0, 0.5) - P(0, 0)).normalized()
        for j in range(N):
            t0, t1, v, o = j / N, (j + 1) / N, j * 0.25, (0.03 if j % 2 else 0); a, b, c, d = P(-1, t0) + nn * 0.42, P(1, t0) + nn * 0.42, P(1, t1) + nn * 0.1, P(-1, t1) + nn * 0.1; wa, wb = (b - a).length / 17.6, (c - d).length / 17.6; col = gr(rnd.uniform(0.9, 1.05))
            if wb > 0.001: B.quad([a, b, c, d], col, sl, [(o - wa, v), (o + wa, v), (o + wb, v + 0.25), (o - wb, v + 0.25)])
            else:
                f = B.bm.faces.new([B.bm.verts.new(p) for p in (a, b, c)]); f.material_index = sl; B.facecol[f] = col
                for l, q in zip(f.loops, ((o - wa, v), (o + wa, v), (o, v + 0.25))): l[B.uv].uv = q
            B.quad([P(-1, t0) + nn * 0.02, P(1, t0) + nn * 0.02, b, a], hx("#48525A"), mi)
        rod(B, P(1, 0) + Vector((0, 0, 0.45)), P(1, 1) + Vector((0, 0, 0.35)), 0.42, 6, hx("#A2ACB0"), mi)
        S = Side(k, 34.0, 22.0); face(B, [S.p(-S.L, 0, 26.0), S.p(S.L, 0, 26.0), S.p(S.L - 2, -2.2, 26.0), S.p(-S.L + 2, -2.2, 26.0)], (0, 0, -1), shade(CR, 0.7), wd); rod(B, S.p(-S.L, -0.2, 26.05), S.p(S.L, -0.2, 26.05), 0.38, 6, GN, mi)
        n = 6 if k % 2 == 0 else 4; S = C(k)
        for i in range(n): u = -S.L + 0.9 + i * (2 * S.L - 1.8) / (n - 1); rail(B, [S.p(u, 0.3, 23.6), S.p(u, 0.75, 24.9), S.p(u, 1.5, 25.8)], 0.26, GND, wd, 4)
    rod(B, (-9.3, 0, 33.4), (9.3, 0, 33.4), 0.5, 6, hx("#A2ACB0"), mi)
    for s in (-1, 1): lathe(B, [(0.7, 0), (0.7, 0.4), (0.3, 0.7), (0.3, 1.1), (0.62, 1.6), (0.3, 2.1), (0.08, 3.3), (0.001, 3.35)], 8, GN, mi, c=(s * 9.0, 0, 33.2))
    cowl(B, (8, 4, 29.4), mi, IR)
    for y in (-10.4, 10.4): rail(B, [(-16.0, y, 25.7), (-15.8, y * 0.95, 24.6), (-15.75, y * 0.945, 13.4), (-15.3, y * 0.9, 12.0), (-15.3, y * 0.9, 0.6)], 0.3, GND, mi, 5)
    prism(B, [(-8, 26.5), (8, 26.5), (8, 28.4), (7.4, 28.9), (-7.4, 28.9), (-8, 28.4)], -11.75, -11.2, 0.15, CR, wd); rbeam(B, (0, -11.8, 27.7), (13.6, 0.35, 0.5), 0.05, hx("#8A3A2C"), wd, n=0)
    for s in (-1, 1): rod(B, (s * 6, -11.3, 27.6), (s * 6, -9.6, 27.6), 0.2, 5, IR, mi)
    # the outside stair: two strings, eight treads, a landing on posts, hand rails
    X0, X1 = 16.3, 21.9; y0, y1 = -7.4, 5.0; zt = 13.4
    for x in (X0, X1): grab(B, lambda: prism(B, [(y0 - 1.0, 0), (y0 + 0.9, 0), (y1 + 0.6, zt - 1.6), (y1 + 0.6, zt - 0.2), (y1 - 0.6, zt - 0.2), (y0 - 1.0, 1.4)], -0.25, 0.25, 0.06, W2, wd), T(x, 0, 0) @ Rz(pi / 2))
    for i in range(8): t = (i + 0.7) / 8.4; bx(B, ((X0 + X1) / 2, y0 + (y1 - y0) * t, zt * t), (X1 - X0 + 0.7, 1.75, 0.5), shade(W1, rnd.uniform(0.85, 1.1)), wd, bevel=0.1)
    for i in range(3): bx(B, (19.1, 5.95 + i * 1.7, zt), (6.8, 1.6, 0.6), shade(W1, rnd.uniform(0.85, 1.1)), wd, bevel=0.1)
    for x in (X0 + 0.3, X1 + 0.1):
        for y in (5.6, 9.6): rbeam(B, (x, y, zt / 2 - 0.2), (0.9, 0.9, zt - 0.4), 0.15, W2, wd, "z")
    rod(B, (X1 + 0.1, 5.6, 1.5), (X1 + 0.1, 9.6, 10.5), 0.28, 5, W2, wd); hr = [Vector(p) for p in ((X1 + 0.25, y0 - 0.4, 4.4), (X1 + 0.25, y1 + 0.4, zt + 4.4), (X1 + 0.25, 10.2, zt + 4.4), (X0 + 0.4, 10.2, zt + 4.4))]; dn = Vector((0, 0, 2))
    for a, b in zip(hr, hr[1:]): rod(B, a, b, 0.3, 6, CR, wd); rod(B, a - dn, b - dn, 0.2, 5, CR, wd)
    for p in [hr[0].lerp(hr[1], t) for t in (0, 0.33, 0.66, 1)] + hr[2:]: rbeam(B, (p.x, p.y, p.z - 2.1), (0.65, 0.65, 4.9), 0.1, CR, wd, "z", n=0)
    # the point rods out of the locking room: a planked cover, four round rods on roller stands; two fire buckets
    for i in range(6): grain(B, bx(B, (-7.5 + i * 3.0, -11.0, 1.35), (2.8, 3.6, 0.4), shade(W1, rnd.uniform(0.8, 1.0)), wd, bevel=0.08))
    for s in (-1, 1): bx(B, (s * 8.7, -11.0, 0.6), (0.5, 3.4, 1.2), W2, wd, bevel=0)
    bx(B, (0, -12.7, 0.62), (17.4, 0.4, 1.0), W2, wd, bevel=0)
    for k in range(4): x = -6 + k * 4; rod(B, (x, -12.6, 0.95), (x, -23.8, 0.95), 0.28, 6, hx("#8E8478"), mi, True); torus(B, (x, -21.9, 0.95), 0.36, 0.14, 6, 4, IR, mi, axis=(0, 1, 0))
    for y in (-15.8, -20.4):
        bx(B, (0, y, 0.2), (15.4, 1.5, 0.4), W2, wd, bevel=0.08); rod(B, (-7.3, y, 0.62), (7.3, y, 0.62), 0.2, 5, IR, mi)
        for x in (-7.3, -4, 0, 4, 7.3): bx(B, (x, y, 0.8), (0.35, 0.8, 1.1), IR, mi, bevel=0)
    for x in (12.2, 14.0): lathe(B, [(0.001, 0), (0.55, 0), (0.85, 1.7), (0.7, 1.7), (0.6, 1.3), (0.001, 1.3)], 8, hx("#B8402E"), mi, c=(x, -9.9, 6.6)); rod(B, (x, -9.0, 8.9), (x, -10.1, 8.7), 0.12, 4, IR, mi); torus(B, (x, -9.9, 8.3), 0.62, 0.07, 8, 3, IR, mi, axis=(0, 1, 0))
    B.finish("lib_signal_box_mo1", ao=0.24, top=0.20, bounce=0.12)


@model
def lib_wt_tower_mo1():
    nm = "mo1_wtower"; rnd = random.Random(SEEDMO + 3); B = Builder(); R, H = 11.0, 44.0; per = tau * R; F = -pi / 2; SG = 20
    pla = B.mat(material(nm + "_plaster", tex_wall(nm + "_plaster", per, H, [(per * (0.75 + (k - 1) * 0.143), 23, 3.0) for k in range(3)], hx("#F4EFE2"), hx("#B9AE98"), [hx("#C8B594"), hx("#B5A284"), hx("#D6C6A6")], hx("#9C8E76"), 37, -0.05, 384, 192, 2.2, 4.4)))
    sto = B.mat(material(nm + "_stone", tex_stone(nm + "_stone", hx("#E2D6BC"), hx("#C6B698"), hx("#EEE6D0"), 5, 64, 64))); mi = B.mat(material(nm + "_vc")); BLU, BLD, CR, IR = hx("#4A84C4"), hx("#35659E"), hx("#EDE4D0"), hx("#3E4A54")
    lathe(B, [(12.25, 0), (12.25, 1.6), (11.9, 2.4), (11.2, 2.8)], SG, lambda i, k: gr(0.92 + 0.12 * hash1(i // 2, k, 4)), sto, uvu=6, uvv=0.05)
    for prof in ([(11.0 - 0.6 * z / H + 0.10 * math.sin(z * 0.6), z) for z in (2.4, 9, 17.6)], [(10.74 - 0.38 * (z - 18) / 26, z) for z in (18.8, 27, 34.2)], [(10.5, 35), (10.38, 41.0), (10.5, 43.9)]):
        for f in lathe(B, prof, SG, WHITE, pla, uvu=1.0):                         # (the picture's height = the wall's height)
            for l in f.loops: l[B.uv].uv.y = l.vert.co.z / H * 0.99
    for z, r in ((17.5, 10.75), (34.0, 10.5)): lathe(B, [(r, z), (r + 0.55, z + 0.25), (r + 0.55, z + 0.8), (r - 0.05, z + 1.3)], SG, CR, mi)
    for k in range(20):                                                           # corbels under the gallery
        a = k / 20 * tau; q = [pol(a + s * 0.055, r, z) for s in (-1, 1) for r, z in ((10.2, 41.6), (11.2, 42.4), (12.1, 43.4), (12.1, 44.0))]; n, t = pol(a, 1, 0), pol(a + pi / 2, 1, 0)
        face(B, q[:4], -t, shade(CR, 0.8), mi); face(B, q[4:], t, shade(CR, 0.8), mi); [face(B, [q[j], q[j + 1], q[j + 5], q[j + 4]], n - Vector((0, 0, 0.8)), CR, mi) for j in range(3)]
    lathe(B, [(10.3, 43.8), (12.3, 44.0), (12.4, 44.9), (12.1, 45.3), (9.8, 45.4)], SG, CR, mi); lathe(B, [(9.6, 45.3), (9.6, 48.0), (10.1, 48.3), (10.1, 48.7), (9.5, 48.8)], SG, lambda i, k: hx("#F4EFE2") if k == 0 else CR, mi)
    for k in range(6): arch(B, Rz(k / 6 * tau) @ T(0, -9.58, 45.6), 1.5, 2.2, 0.3, 0.25, CR, mi, BLD, mi, 4)
    K = 6; dr = lambda j, n=K: 9.5 * max(0, math.cos(j / n * pi / 2)) ** 0.9; lathe(B, [(dr(j) + (1.0 if j == K else 0), 48.8 + 9.0 * math.sin(j / K * pi / 2)) for j in range(K + 1)], SG, lambda i, k: BLU, mi)
    for k in range(8): a = k * tau / 8 + tau / 40; rail(B, [pol(a, dr(j, 5) + 0.1, 48.9 + 9.0 * math.sin(j / 5 * pi / 2)) for j in range(5)], 0.24, BLD, mi, 4)      # the dome's ribs
    lathe(B, [(1.5, 57.3), (1.5, 57.9), (1.05, 58.1), (1.05, 59.0), (1.5, 59.15), (1.3, 59.4), (0.4, 59.8), (0.001, 60.62)], 8, lambda i, k: BRASS if k > 4 else (hx("#FFE6A0") if k == 2 else CR), mi)
    for k in range(3):                                                            # three arched windows, each with a sill, shutters folded back
        M = Rz((k - 1) * 0.9) @ T(0, -10.62, 23.6); arch(B, M, 2.5, 7.0, 0.65, 0.5, lambda i: gr(0.98 if i % 2 else 0.88), sto, hx("#24384C"), mi, 6)
        grab(B, lambda: (bx(B, (0, -0.55, -0.35), (4.6, 1.6, 0.7), WHITE, sto, bevel=0.15), bx(B, (0, -0.12, 3.2), (0.3, 0.3, 6.6), CR, mi, bevel=0), bx(B, (0, -0.12, 3.4), (2.4, 0.3, 0.3), CR, mi, bevel=0), [bx(B, (s * 2.95, 0.1, 2.9), (1.5, 0.45, 5.8), BLU, mi, bevel=0.1) for s in (-1, 1)], [bx(B, (s * 2.95, -0.15, 1.0 + j * 1.25), (1.1, 0.2, 0.7), BLD, mi, bevel=0) for s in (-1, 1) for j in range(4)]), M)
    # the door: an arched stone surround, boards and strap hinges, two worn steps, a lantern
    arch(B, T(0, -10.9, 2.0), 7.2, 14.6, 1.25, 1.5, lambda i: gr(1.0 if i % 2 else 0.88), sto, BLD, mi, 8)
    for i in range(5): x = -2.88 + i * 1.44; h = 11.0 + math.sqrt(max(0, 3.6 ** 2 - (abs(x) + 0.7) ** 2)); bx(B, (x, -11.15, 2.0 + h / 2), (1.34, 0.35, h), shade(BLU, 0.92 + 0.14 * (i % 2)), mi, bevel=0.08)
    for z in (5.2, 11.6): bx(B, (0, -11.42, z), (6.6, 0.2, 0.8), IR, mi, bevel=0)
    torus(B, (2.3, -11.5, 8.6), 0.55, 0.14, 8, 4, BRASS, mi, axis=(0, 1, 0)); block(B, (0, -12.3, 0.6), (11.4, 2.7, 1.2), WHITE, sto, rnd, bevel=0.3, jit=0.05); block(B, (0, -11.9, 1.5), (9.2, 2.2, 0.9), WHITE, sto, rnd, bevel=0.25, jit=0.05)
    rod(B, (5.9, -9.0, 14.0), (5.9, -11.4, 14.3), 0.16, 5, IR, mi); lathe(B, [(0.001, 0), (0.5, 0), (0.75, 1.5), (0.95, 1.6), (0.2, 2.2), (0.001, 2.25)], 6, lambda i, k: hx("#FFE6A0") if k == 1 else IR, mi, c=(5.9, -11.4, 12.0), smooth=False)
    B.finish("lib_wt_tower_mo1", ao=0.24, top=0.14, bounce=0.20)


@model
def lib_pier_mo1():
    """the deck's top stays at 4.4 (walked on)"""
    nm = "mo1_pier"; rnd = random.Random(SEEDMO + 4); B = Builder(); wd = B.mat(material(nm + "_wood", tex_grain(nm + "_grain", 11, 96, 96))); mi = B.mat(material(nm + "_vc")); L = 85.6
    W1, W2, W3, DK, WET, IR, RP = hx("#A98A62"), hx("#947450"), hx("#BC9E74"), hx("#6A5038"), hx("#4C4434"), hx("#454A50"), hx("#D2BC8C"); y = 0.0
    while y > -L + 0.5:                                                           # weathered boards, no two the same
        w = min(rnd.uniform(2.1, 2.9), y + L); x0, x1 = -7.75 + rnd.uniform(-0.2, 0.3), 7.75 - rnd.uniform(-0.2, 0.3); a, b = y - w + 0.1, y - 0.1; t = 4.4 - rnd.uniform(0, 0.05)
        hexa8(B, [Vector(p) for p in ((x0, a, 3.68), (x1, a, 3.68), (x1, b, 3.68), (x0, b, 3.68), (x0, a, t), (x1, a, 4.4), (x1, b, 4.4), (x0, b, t))], shade(rnd.choice((W1, W2, W3, W1)), rnd.uniform(0.85, 1.08)), wd, rnd, bevel=0.14, jit=0.025, scale=20, chip=0.1)
        for s in (-1, 1): B.quad([(s * 5.6 + p, y - w / 2 + q, 4.43) for p, q in ((-0.2, -0.2), (0.2, -0.2), (0.2, 0.2), (-0.2, 0.2))], hx("#4A3A2C"), mi)
        y -= w
    for x in (-5.6, 0, 5.6): trunk(B, (x, -0.6, 2.9), (x, -L + 0.6, 2.9), 0.72, wd, rnd, W2)
    ys = [-1.6, -22, -42.5, -63, -84.0]
    for k, y in enumerate(ys):
        c = y - 1.2 if k < 4 else y + 1.3; trunk(B, (-7.4, c, 2.4), (7.6, c, 2.4), 0.6, wd, rnd, DK)
        for s in (-1, 1):
            hi = 7.0 if k == 4 else (6.3 if k % 2 == 0 else 3.4); xx = s * 7.0; trunk(B, (xx + s * 0.1, y, -6.0), (xx, y, hi), 0.86, wd, rnd, W2); lathe(B, [(1.02, -6), (1.04, -2.5), (0.92, -1.6)], 7, WET, mi, c=(xx + s * 0.05, y, 0))
            for _ in range(2): a = rnd.uniform(0, tau); B.blob((xx + math.cos(a) * 0.95, y + math.sin(a) * 1.0, rnd.uniform(-3, -1.6)), (0.28, 0.28, 0.3), 0, 1.0, hx("#B8B4A0"), mi, None, amp=0)
            if hi > 5: torus(B, (xx, y, 5.0), 0.86, 0.2, 9, 4, RP, mi); torus(B, (xx, y, 5.35), 0.86, 0.2, 9, 4, RP, mi); lathe(B, [(0.98, 0), (0.8, 0.28), (0.001, 0.4)], 7, IR, mi, c=(xx, y, hi - 0.05))
        q = 0.75 if k < 4 else -0.75; rod(B, (-7.0, y + q, -4.6), (6.6, y + q, 2.0), 0.36, 5, DK, wd); rod(B, (7.0, y - 0.75 * (k < 4), -4.6), (-6.6, y - 0.75 * (k < 4), 2.0), 0.36, 5, DK, wd)
    for a, b in ((0, 2), (2, 4)): rail(B, [Vector((-7.0, ys[a] + (ys[b] - ys[a]) * j / 7, 5.2 - 0.62 * math.sin(pi * j / 7))) for j in range(8)], 0.17, RP, mi, 4)      # a slack rope on one side
    for s in (-1, 1): lathe(B, [(1.5, 0), (1.5, 0.25), (0.95, 0.4), (0.85, 1.5), (1.25, 1.9), (1.3, 2.3), (0.8, 2.7), (0.001, 2.8)], 10, IR, mi, c=(s * 4.6, -81.0, 4.4))      # iron bollards at the head
    for j in range(3): torus(B, (4.6, -81, 5.0 + j * 0.3), 1.05, 0.17, 10, 4, RP, mi)
    rail(B, [(3.6, -80.8, 5.1), (2.4, -79.6, 4.62), (1.4, -78.2, 4.6), (0.9, -77.0, 4.6)], 0.17, RP, mi, 4)
    for j, r in enumerate((2.0, 1.6, 1.2, 0.8)): torus(B, (-0.9, -76.6, 4.6 + 0.12 * (j % 2)), r, 0.2, 14, 4, shade(RP, 0.92 + 0.08 * (j % 2)), mi)
    for s in (-1, 1): rail(B, [(8.45, -78 + s * 1.4, -4.4), (8.45, -78 + s * 1.4, 5.8), (8.1, -78 + s * 1.4, 6.3), (7.5, -78 + s * 1.4, 6.0), (7.2, -78 + s * 1.4, 4.5)], 0.24, IR, mi, 5)
    for k in range(6): rod(B, (8.45, -79.4, 3.4 - k * 1.45), (8.45, -76.6, 3.4 - k * 1.45), 0.2, 6, hx("#6A6258"), mi)
    for y in (-32, -53): torus(B, (-7.5, y, 1.4), 1.25, 0.45, 12, 6, hx("#2E2C2C"), mi, axis=(1, 0, 0)); rod(B, (-7.8, y, 2.6), (-7.6, y, 4.4), 0.14, 4, RP, mi)      # tyres for the boats
    B.finish("lib_pier_mo1", ao=0.32, top=0.26, bounce=0.05)


@model
def lib_gl_tent_mo1():
    nm = "mo1_tent"; rnd = random.Random(SEEDMO + 5); B = Builder(); W, D, H = 34.0, 28.0, 22.0
    def cv(x, y):                                                                 # near white canvas: weave, water marks, a sewn seam
        n = noise.noise(Vector((math.cos(x / 96 * tau) * 1.2, math.sin(x / 96 * tau) * 1.2, y * 0.03))); g = 0.90 + 0.10 * n + 0.035 * ((x + y) % 2) + 0.05 * noise.noise(Vector((x * 0.3, y * 0.3, 2)))
        if x % 48 in (0, 3): g *= 0.80
        elif x % 48 in (1, 2): g *= 0.93 if y % 4 else 0.7
        return [g, g, g * 0.985]
    can = B.mat(material(nm + "_canvas", image(nm + "_canvas", 96, 96, cv))); wd = B.mat(material(nm + "_wood", tex_grain(nm + "_grain", 13))); mi = B.mat(material(nm + "_vc"))
    C1, C2, TR, IR, RP, GO = hx("#5C5968"), hx("#474454"), hx("#6E5A96"), hx("#7A828A"), hx("#C9B48A"), hx("#D8A83C"); n, m = 12, 7; nn = Vector((-(H - 0.5), 0, -17.4)).normalized()
    def slope(s, i, j):                                                           # i along the ridge, j ridge -> foot; the cloth hangs between poles and pegs
        t, u = i / n, j / m; sag = 0.55 * math.sin(pi * t) * math.sin(pi * u) + 0.25 * noise.noise(Vector((t * 5, u * 2, s * 3))) * (0 < j)
        x = 17.4 * u + nn.x * sag + (0.5 * math.cos(t * 4 * pi) if j == m else 0); z = H - (H - 0.5) * u + nn.z * sag - 0.75 * math.sin(pi * t) * (1 - u) ** 2; return Vector((s * x, -D / 2 + D * t, max(0.35, z)))
    for s in (-1, 1):
        G = [[slope(s, i, j) for j in range(m + 1)] for i in range(n + 1)]; cloth(B, G if s < 0 else [r[::-1] for r in G], lambda i, j, s=s: TR if (j == m - 1 if s < 0 else j == 0) else shade(C1, 1.0 + 0.03 * noise.noise(Vector((i * 0.7, j * 0.9, s)))), can, 0.33, 0.33, 0.18)
    k = 6; G = []                                                                 # the back, laced shut
    for i in range(k + 1):
        t = i / k; x = -16.9 + 33.8 * t; h = max(0.6, H - (H - 0.5) * abs(x / 17.2)); G.append([Vector((x, D / 2 - 0.1 - 1.1 * math.sin(pi * j / 5) * math.sin(pi * t), 0.3 + (h - 0.5) * j / 5)) for j in range(6)])
    cloth(B, G[::-1], lambda i, j: C1 if j else TR, can, 0.33, 0.33, 0.16)
    for z in range(6):
        for s in (-1, 1): rod(B, (-0.7 * s, D / 2 + 0.25, 2.5 + z * 2.8), (0.7 * s, D / 2 + 0.25, 3.7 + z * 2.8), 0.12, 4, RP, mi)
    for s in (-1, 1):                                                             # the front: two flaps swept back and tied, folds in the cloth
        G = []
        for i in range(8):
            t = i / 7; row = []
            for j in range(8):
                u = j / 7; z = H - 0.6 - (H - 1.0) * u; edge = 0.3 + 16.9 * u; inn = 0.15 + 8.4 * min(1, u / 0.62) ** 1.7 if u < 0.62 else 8.55 - 1.6 * (u - 0.62) / 0.38
                x = inn + (edge - inn) * t; fold = 0.7 * math.sin(t * 5 * pi) * (1 - t) ** 0.5 * min(1, u * 2.0) * (0.3 if abs(u - 0.62) < 0.08 else 1); row.append(Vector((s * x, -D / 2 - 0.45 - fold - 0.5 * u * (1 - t), z)))
            G.append(row)
        cloth(B, G if s < 0 else G[::-1], lambda i, j, s=s: GO if i == (0 if s < 0 else 6) else shade(C2, 1.12 if i % 2 else 0.96), can, 0.2, 0.2, 0.15); torus(B, (s * 9.0, -D / 2 - 0.8, 8.4), 1.0, 0.2, 8, 4, GO, mi, axis=(1, 0, 0.2))
    # the ground sheet, the poles, the ridge
    B.quad([(-18.6, -15.6, 0.22), (18.6, -15.6, 0.22), (18.6, 15.6, 0.22), (-18.6, 15.6, 0.22)], hx("#4A4656"), can, [(0, 0), (4, 0), (4, 3.3), (0, 3.3)]); HM = hx("#2C2834")
    for s in (-1, 1): face(B, [(s * 18.6, -15.6, 0.22), (s * 18.6, 15.6, 0.22), (s * 19, 15.9, -0.04), (s * 19, -15.9, -0.04)], (s, 0, 1), HM, mi); face(B, [(-18.6, s * 15.6, 0.22), (18.6, s * 15.6, 0.22), (19, s * 15.9, -0.04), (-19, s * 15.9, -0.04)], (0, s, 1), HM, mi)
    for y in (-D / 2 - 0.9, D / 2 + 0.9): lathe(B, [(1.6, 0), (1.5, 0.35), (0.62, 0.5), (0.62, 11), (0.78, 11.1), (0.78, 12), (0.56, 12.1), (0.56, 22.6), (0.9, 22.8), (0.9, 23.5), (0.4, 23.8), (0.5, 24.4), (0.001, 25.0)], 8, lambda i, k: GO if k > 9 else IR, mi, c=(0, y, 0))
    rod(B, (0, -D / 2 - 1, H + 0.3), (0, D / 2 + 1, H + 0.3), 0.42, 7, IR, mi)
    for sx in (-1, 1):                                                            # guys with sliders, pegs, sand bags on the hem
        for sy in (-1, 1):
            p, q = Vector((sx * 25.0, sy * 20.0, 0.9)), Vector((0, sy * (D / 2 + 0.9), H + 1.0)); rail(B, [q, q.lerp(p, 0.5) - Vector((0, 0, 0.5)), p], 0.17, RP, mi, 4); r = q.lerp(p, 0.84); B.blob(r - Vector((0, 0, 0.2)), (0.34, 0.34, 0.6), 0, 1, GO, mi, None, amp=0, flat_bottom=False)
            rod(B, p + Vector((sx * 0.3, sy * 0.3, 1.0)), p - Vector((sx * 0.35, sy * 0.35, 0.9)), 0.28, 6, IR, mi, True); torus(B, p + Vector((0, 0, 0.1)), 0.36, 0.13, 6, 4, RP, mi)
        for y in (-9.5, -4.6, 0.4, 5.6, 10.2): B.blob((sx * 18.2, y, 0.0), (1.5, 2.5, 1.3), 1, 1.0, shade(hx("#A8946C"), rnd.uniform(0.88, 1.08)), can, rnd, amp=0.12, uvs=0.3)
        for t in (4, 8): p = Vector((sx * 22.6, -D / 2 + D * t / n, 0.5)); rail(B, [slope(sx, t, 4), p], 0.12, RP, mi, 4); rod(B, p + Vector((sx * 0.2, 0, 0.8)), p - Vector((sx * 0.2, 0, 0.5)), 0.24, 5, IR, mi, True)
    # the team's ring on the gable, a cot and a crate inside, a lamp and a field case at the door
    torus(B, (0, -D / 2 - 1.75, 13.4), 2.7, 0.42, 18, 6, GO, mi, axis=(0, 1, 0)); torus(B, (0, -D / 2 - 1.75, 13.4), 1.5, 0.22, 14, 5, hx("#9A78D0"), mi, axis=(0, 1, 0)); x, y = 13.0, -16.0
    for q in (-10.4, -5.6): rod(B, (q, -7, 3.6), (q, 9, 3.6), 0.35, 5, hx("#A5764A"), wd)
    for q in (-6, 1, 8): rod(B, (-10.4, q, 0.3), (-5.6, q, 3.5), 0.25, 4, hx("#7A5436"), wd); rod(B, (-5.6, q, 0.3), (-10.4, q, 3.5), 0.25, 4, hx("#7A5436"), wd)
    bx(B, (-8, 1, 3.8), (4.8, 15.6, 0.8), hx("#7E8A6A"), can, bevel=0.35); bx(B, (-8, 7.0, 4.6), (4.0, 3.0, 1.2), hx("#D8D0BC"), can, bevel=0.5, segs=2); bx(B, (7, 5, 2.4), (6, 5, 4.2), hx("#A5764A"), wd, bevel=0.2)
    bx(B, (x, y, 2.1), (5.4, 3.8, 3.4), hx("#8C949C"), mi, bevel=0.45, segs=2); bx(B, (x, y, 3.1), (5.6, 4.0, 0.35), hx("#5A626A"), mi, bevel=0.1); [bx(B, (x + s * 1.6, y - 1.95, 3.0), (0.6, 0.3, 0.8), GO, mi, bevel=0.06) for s in (-1, 1)]; rail(B, [(x - 0.9, y, 3.8), (x - 0.8, y, 4.4), (x + 0.8, y, 4.4), (x + 0.9, y, 3.8)], 0.14, hx("#3A4048"), mi, 4)
    lathe(B, [(0.001, 0), (0.9, 0), (0.95, 0.4), (0.7, 0.6), (0.85, 1.4), (0.7, 2.2), (0.9, 2.3), (0.5, 2.9), (0.001, 3.0)], 8, lambda i, k: hx("#FFE6A0") if k in (4, 5) else hx("#3A4048"), mi, c=(x + 4.6, y - 0.6, 0.2)); torus(B, (x + 4.6, y - 0.6, 3.4), 0.55, 0.08, 8, 3, hx("#3A4048"), mi, axis=(0, 1, 0))
    B.finish("lib_gl_tent_mo1", ao=0.22, top=0.24, bounce=0.08)


@model
def lib_halftrack_mo1():
    nm = "mo1_halftrack"; light_beams(True); rnd = random.Random(SEEDMO + 6); B = Builder(); pt = B.mat(material(nm + "_paint", tex_paint(nm + "_paint", 41))); wd = B.mat(material(nm + "_wood", tex_grain(nm + "_grain", 17))); gl = B.mat(material(nm + "_glass", tex_glass(nm + "_glass", "#2C3C44", "#9CC4CC"))); mi = B.mat(material(nm + "_vc"))
    SD, SDD, ST, STL, RB, RBL, VI, GO, OL, TP, W1 = hx("#CDA869"), hx("#A5834E"), hx("#4A4E54"), hx("#8E969C"), hx("#2C2A2A"), hx("#4A4644"), hx("#6A4AA0"), hx("#D8A83C"), hx("#6E7444"), hx("#8C8456"), hx("#A5764A")
    def wheel(x, y, z, r, w, s):                                                  # a road wheel: treaded tyre, dished steel, nuts
        def go():
            lathe(B, [(r * 0.62, w / 2), (r * 0.70, w / 2), (r * 0.95, w * 0.42), (r, w * 0.22), (r, -w * 0.22), (r * 0.95, -w * 0.42), (r * 0.70, -w / 2)], 14, lambda i, k: RB if k in (2, 3, 4) else RBL, mi); lathe(B, [(r * 0.62, w / 2 - 0.05), (r * 0.52, w * 0.22), (r * 0.3, w * 0.30), (r * 0.26, w * 0.52), (0.001, w * 0.56)], 12, SDD, pt)
            for k in range(14): a = (k + 0.5) / 14 * tau; p = pol(a, r * 0.99, 0); grab(B, lambda: bx(B, (0, 0, 0), (0.5, r * 0.16, w * 0.72), RB, mi, bevel=0), T(*p) @ Rz(a))
            for k in range(6): a = k * tau / 6; p = pol(a, r * 0.41, w * 0.26); lathe(B, [(0.34, 0), (0.001, 0.3)], 5, STL, mi, c=tuple(p))
        grab(B, go, T(x, y, z) @ Rx(pi / 2 if s < 0 else -pi / 2))
    def guard(cx, cz, r, a0, a1, y0, y1, n, col, tail=()):                        # a bent mudguard with a rolled lip
        P = [(cx + math.cos(a0 + (a1 - a0) * i / n) * r, cz + math.sin(a0 + (a1 - a0) * i / n) * r) for i in range(n + 1)]; P = list(tail[:1]) + P + list(tail[1:])
        rows = [[(x, y0, z), (x, y1, z), (x, y1, z - 0.55), (x, y0, z - 0.55)] for x, z in P]; loft(B, rows, col, pt, sharp=0.9); [rail(B, [(x, y, z - 0.25) for x, z in P], 0.28, SDD, pt, 5) for y in (y0, y1)]
    # the frame, axles, springs, bumper with a winch
    for s in (-1, 1): rbeam(B, (0, s * 5.6, 6.0), (54, 1.6, 2.2), 0.3, ST, mi)
    for x in (-24, -8, 4, 14, 26): rbeam(B, (x, 0, 6.0), (1.4, 11, 1.6), 0.2, ST, mi, "y")
    rod(B, (20, -8, 5.2), (20, 8, 5.2), 0.8, 8, ST, mi)
    for s in (-1, 1):
        for j in range(3): rail(B, [(20 - 5.5 + j * 1.2, s * 5.6, 5.4 - j * 0.1), (20, s * 5.6, 4.2 - j * 0.38 + 0.4), (20 + 5.5 - j * 1.2, s * 5.6, 5.4 - j * 0.1)], 0.28, ST, mi, 4)
        wheel(20.0, s * 9.4, 5.2, 5.2, 3.6, s); guard(20.0, 4.8, 6.6, pi * 1.02, 0.12, s * 7.2, s * 11.2, 9, SD)
        rail(B, [(13.6, s * 9.2, 5.0), (12.8, s * 9.2, 4.6), (4.2, s * 9.2, 4.6)], 0.01, SDD, pt, 3); rbeam(B, (8.8, s * 9.6, 5.4), (8.8, 3.0, 0.6), 0.1, SDD, pt); [rbeam(B, (6.2 + q * 2.6, s * 9.6, 5.78), (0.5, 2.6, 0.2), 0.05, ST, mi, "y", n=0) for q in range(3)]      # the running board
    rbeam(B, (28.9, 0, 5.8), (1.4, 20.4, 2.0), 0.35, ST, mi, "y"); grab(B, lambda: lathe(B, [(1.5, -4.2), (1.5, -3.8), (0.9, -3.8), (0.9, 3.8), (1.5, 3.8), (1.5, 4.2)], 10, lambda i, k: STL if k == 2 else ST, mi), T(28.2, 0, 8.0) @ Rx(pi / 2))
    for s in (-1, 1): torus(B, (29.75, s * 6.8, 5.6), 0.7, 0.2, 8, 4, GO, mi, axis=(0, 1, 0))
    # the bonnet: rounded, narrowing to the radiator; louvres, a grille, head lamps, a cap
    loft(B, [ringx(14.4, 7.6, 9.0, 18.0, 2.2, 2), ringx(18.0, 7.4, 9.0, 17.6, 2.3, 2), ringx(24.0, 6.6, 9.0, 16.4, 2.2, 2), ringx(28.2, 5.9, 9.0, 15.6, 1.9, 2), ringx(29.0, 5.4, 9.4, 15.1, 1.7, 2)], SD, pt, sharp=0.7)
    loft(B, [ringx(29.0, 4.9, 9.8, 14.8, 1.4, 2), ringx(29.5, 4.7, 10.0, 14.6, 1.3, 2)], ST, mi)
    for i in range(7): rod(B, (29.65, -3.9 + i * 1.3, 10.2), (29.65, -3.9 + i * 1.3, 14.4), 0.24, 5, STL, mi)
    rail(B, [(14.6, 0, 18.15), (18, 0, 17.8), (24, 0, 16.55), (28.4, 0, 15.75)], 0.22, SDD, pt, 4); lathe(B, [(0.7, 0), (0.7, 0.5), (0.3, 0.8), (0.001, 0.85)], 8, GO, mi, c=(27.6, 0, 15.6))
    for s in (-1, 1):
        for i in range(5): x = 17.6 + i * 1.5; y = 7.5 - (x - 17.6) * 0.115; grab(B, lambda: bx(B, (0, 0, 0), (0.55, 0.5, 3.6), SDD, pt, bevel=0.12), T(x, s * (y + 0.02), 13.0) @ Rz(-s * 0.12))
        grab(B, lambda: lathe(B, [(0.001, -1.5), (0.9, -1.2), (1.45, -0.2), (1.5, 0.35), (1.25, 0.4), (0.001, 0.55)], 12, lambda i, k: hx("#FFF0BC") if k > 3 else ST, mi), T(28.6, s * 7.6, 13.2) @ Ry(pi / 2)); rod(B, (28.2, s * 7.6, 12.0), (27.6, s * 7.0, 8.0), 0.3, 5, ST, mi)
    # the cab: rounded, a raked screen, doors with sunk panels, a roof hatch, the team's stripe
    loft(B, [ringx(2.4, 9.1, 8.6, 25.0, 1.6, 3), ringx(3.0, 9.5, 8.4, 25.6, 1.8, 3), ringx(12.6, 9.5, 8.4, 25.6, 1.8, 3)] + [[(x + (max(0, (z - 17.2)) * -0.30), y, z) for x, y, z in ringx(15.6, 9.2, 8.6, 24.9, 1.6, 3)]], SD, pt, sharp=0.75)
    loft(B, [ringx(1.6, 9.9, 25.3, 26.5, 0.55, 2), ringx(14.6, 9.9, 25.3, 26.5, 0.55, 2)], SDD, pt); lathe(B, [(2.6, 0), (2.6, 0.5), (2.2, 0.75), (0.001, 0.8)], 12, SDD, pt, c=(6.4, 3.0, 26.5)); torus(B, (6.4, 5.1, 27.3), 0.5, 0.13, 6, 4, ST, mi, axis=(1, 0, 0))
    up = Vector((-0.30, 0, 1)).normalized()
    for s in (-1, 1):
        panel(B, (15.62 - 0.30 * 4.2, s * 4.3, 21.4), (0, 1, 0), up, 7.2, 5.4, 0.8, 0.28, SDD, pt, gl, 0.45, n=1); rod(B, (15.4 - 0.3 * 1.6, s * 3.2, 18.8), (15.7 - 0.3 * 4.8, s * 5.2, 22.0), 0.12, 4, SOOT, mi)
        U = (1, 0, 0) if s < 0 else (-1, 0, 0); panel(B, (7.8, s * 9.5, 21.4), U, (0, 0, 1), 6.4, 4.6, 0.8, 0.22, SDD, pt, gl, 0.45, n=1); panel(B, (7.8, s * 9.5, 12.0), U, (0, 0, 1), 7.0, 5.0, 0.8, 0.25, shade(SD, 1.05), pt, n=1)
        rbeam(B, (7.8, s * 9.55, 17.3), (9.8, 0.34, 1.8), 0.08, VI, mi, n=0); rbeam(B, (7.8, s * 9.55, 15.9), (9.8, 0.34, 0.6), 0.08, GO, mi, n=0); rod(B, (4.8, s * 9.9, 15.0), (6.4, s * 9.9, 15.0), 0.24, 6, STL, mi)
        for z in (13.0, 23.0): grab(B, lambda: lathe(B, [(0.35, 0), (0.35, 1.2)], 6, SDD, pt), T(11.9, s * 9.55, z))
        rail(B, [(13.4, s * 9.4, 20.0), (14.2, s * 10.6, 20.4), (14.2, s * 10.7, 21.6)], 0.16, ST, mi, 4); rbeam(B, (14.2, s * 10.6, 22.4), (0.4, 1.5, 2.6), 0.1, ST, mi, "z", n=0)
    lathe(B, [(0.9, 0), (0.9, 0.5), (0.5, 0.6), (0.5, 1.6), (0.25, 1.9)], 8, ST, mi, c=(4.0, -7.0, 26.4)); rail(B, [(4, -7, 28), (3.7, -7.1, 34), (3.0, -7.3, 41), (1.9, -7.6, 47.6)], 0.17, ST, mi, 4); B.blob((1.9, -7.6, 47.5), (0.35, 0.35, 0.35), 0, 1, GO, mi, None, amp=0)
    rail(B, [(3.4, 10.0, 9.0), (2.2, 10.2, 10.6), (2.0, 10.1, 26.6), (1.4, 10.1, 27.8)], 0.55, hx("#6A5648"), pt, 7); [torus(B, (2.03, 10.1, z), 0.62, 0.16, 7, 4, ST, mi) for z in (14, 22)]
    # the tracks: a ribbed band round a toothed sprocket and an idler, three dished bogies in a frame
    for s in (-1, 1):
        y = s * 9.0; A, C, ra, rc = (-24.8, 4.9), (-0.6, 4.6), 4.55, 4.25; L = A[0] - C[0]; path = []
        for i in range(9): a = pi / 2 + pi * i / 8; path.append((A[0] + math.cos(a) * ra, A[1] + math.sin(a) * ra))
        path += [(x, 0.35) for x in (-20, -15, -10, -5)] + [(C[0] + math.cos(a) * rc, C[1] + math.sin(a) * rc) for a in [-pi / 2 + pi * i / 8 for i in range(9)]] + [(x, 8.9 - 0.45 * math.sin(pi * (x + 25) / 25)) for x in (-5, -10, -15, -20)]
        n = len(path); nm_ = []
        for i in range(n): d = Vector((path[(i + 1) % n][0] - path[i - 1][0], path[(i + 1) % n][1] - path[i - 1][1])).normalized(); nm_.append(Vector((d.y, -d.x)))
        rows = [[(p[0] + q.x * o, y + w, p[1] + q.y * o) for o, w in ((0.0, -1.9), (0.0, 1.9), (-0.7, 1.9), (-0.7, -1.9))] for p, q in zip(path, nm_)]; loft(B, rows + rows[:1], RB, mi, (False, False), sharp=0.9)
        seg = [(Vector(path[i]), Vector(path[(i + 1) % n])) for i in range(n)]; tot = sum((b - a).length for a, b in seg); N = 34; pos = 0.0; j = 0
        for k in range(N):                                                       # the track's grousers
            t = k / N * tot
            while pos + (seg[j][1] - seg[j][0]).length < t: pos += (seg[j][1] - seg[j][0]).length; j += 1
            a, b = seg[j]; d = (b - a).normalized(); p = a + d * (t - pos); nn = Vector((d.y, -d.x)); q = [(p + d * u + nn * o) for u, o in ((-0.55, -0.05), (0.55, -0.05), (0.38, 0.42), (-0.38, 0.42))]; f0 = [(v.x, y - 2.1, v.y) for v in q]; f1 = [(v.x, y + 2.1, v.y) for v in q]
            for i in (2,): g = [f0[i], f0[(i + 1) % 4], f1[(i + 1) % 4], f1[i]]; mid = sum((Vector(v) for v in g), Vector()) / 4 - Vector((p.x, y, p.y)); face(B, g, mid, RBL, mi)
            face(B, f0, (0, -1, 0), RBL, mi); face(B, f1, (0, 1, 0), RBL, mi)
        M = lambda x, z: T(x, y, z) @ Rx(pi / 2 if s < 0 else -pi / 2)
        for (x, z), r in ((A, ra - 0.8), (C, rc - 0.8)): grab(B, lambda: lathe(B, [(r, 1.5), (r, 2.0), (r * 0.78, 2.1), (r * 0.7, 1.5), (r * 0.35, 1.6), (r * 0.3, 2.5), (0.001, 2.6)], 12, lambda i, k: STL if k == 1 and i % 2 else (SDD if k > 2 else ST), pt), M(x, z))
        for x in (-19.0, -12.7, -6.4): grab(B, lambda: lathe(B, [(2.75, -1.6), (2.9, -1.4), (2.9, 1.5), (2.55, 1.8), (2.1, 1.2), (0.9, 1.3), (0.75, 2.2), (0.001, 2.3)], 10, lambda i, k: RBL if k < 3 else SDD, pt), M(x, 3.3))
        rbeam(B, (-12.7, y + s * 2.35, 4.3), (15.6, 0.6, 1.5), 0.15, SDD, pt); [grab(B, lambda: lathe(B, [(0.8, 0), (0.8, 0.5), (0.001, 0.7)], 8, ST, mi), T(x, y + s * 2.6, 4.3) @ Rx(-s * pi / 2)) for x in (-19, -12.7, -6.4)]
        rows = [[(x, s * 6.9, z), (x, s * 11.3, z), (x, s * 11.3, z - 0.5), (x, s * 6.9, z - 0.5)] for x, z in ((-29.4, 8.0), (-28.0, 10.0), (-25.5, 11.0), (-1.5, 11.0), (1.4, 10.0), (3.4, 7.2))]; loft(B, rows, SD, pt, sharp=0.5); rail(B, [r[1] for r in rows], 0.26, SDD, pt, 5)
    # the bed: planks, ribbed sides with stakes, a tail gate
    for i in range(9): bx(B, (-13.0, -8.9 + i * 2.22, 11.75), (30, 2.1, 0.7), shade(W1, rnd.uniform(0.72, 0.95)), wd, bevel=0)
    for s in (-1, 1):
        prism(B, [(-27.8, 11.4), (1.8, 11.4), (1.8, 16.0), (-27.8, 16.0)], s * 9.9, s * 10.4, 0.12, SD, pt); rbeam(B, (-13, s * 10.2, 16.1), (30.2, 0.95, 0.6), 0.15, SDD, pt); rbeam(B, (-13, s * 10.6, 13.6), (29.2, 0.4, 0.7), 0.08, SDD, pt, n=0)
        for x in (-26.8, -20, -13.0, -6, 0.8): rbeam(B, (x, s * 10.65, 13.8), (0.9, 0.55, 5.0), 0.1, SDD, pt, "z", n=0)
    grab(B, lambda: prism(B, [(-10, 11.4), (10, 11.4), (10, 16.0), (-10, 16.0)], -0.25, 0.25, 0.12, SD, pt), T(-28.1, 0, 0) @ Rz(pi / 2)); [rod(B, (-28.5, s * 8, 11.0), (-28.5, s * 8, 15.6), 0.22, 5, ST, mi) for s in (-1, 1)]
    # the capture cage: a bolted frame, round bars, a barred door with a brass lock, a canvas half drawn over it
    cx, cz, CW, CD, CH = -14.6, 12.2, 16.0, 14.0, 13.4
    for sx in (-1, 1):
        for sy in (-1, 1): rbeam(B, (cx + sx * CW / 2, sy * CD / 2, cz + CH / 2), (1.15, 1.15, CH), 0.25, ST, mi, "z")
        for z in (0.6, CH - 0.2): rbeam(B, (cx + sx * CW / 2, 0, cz + z), (1.0, CD, 1.0), 0.2, ST, mi, "y")
        for k in range(6): y = -CD / 2 + (k + 1) * CD / 7; rod(B, (cx + sx * CW / 2, y, cz + 0.8), (cx + sx * CW / 2, y, cz + CH - 0.4), 0.27, 4, STL, mi)
    for sy in (-1, 1):
        for z in (0.6, CH * 0.5, CH - 0.2): rbeam(B, (cx, sy * CD / 2, cz + z), (CW, 1.0 if z != CH * 0.5 else 0.7, 1.0 if z != CH * 0.5 else 0.7), 0.2, ST, mi)
        for k in range(7): x = cx - CW / 2 + (k + 1) * CW / 8; rod(B, (x, sy * CD / 2, cz + 0.8), (x, sy * CD / 2, cz + CH - 0.4), 0.27, 4, STL, mi)
    rbeam(B, (cx + CW / 2 + 0.7, 1.6, cz + 6.4), (0.8, 2.2, 2.4), 0.2, GO, mi, "z"); torus(B, (cx + CW / 2 + 0.7, 1.6, cz + 7.8), 0.7, 0.18, 8, 4, STL, mi, axis=(1, 0, 0)); G = []
    for i in range(7):                                                            # (the canvas: over the top, down both sides, a rolled edge)
        x = cx - CW / 2 - 0.9 + i * 1.75; row = []
        for y, z in ((-CD / 2 - 1.0, 4.8 + 0.8 * math.sin(i * 1.9)), (-CD / 2 - 1.05, 9.0), (-CD / 2 - 0.9, CH - 0.2), (-CD / 2 + 0.4, CH + 0.75), (-CD / 4, CH + 0.35), (0, CH + 0.15), (CD / 4, CH + 0.35), (CD / 2 - 0.4, CH + 0.75), (CD / 2 + 0.9, CH - 0.2), (CD / 2 + 1.05, 9.0), (CD / 2 + 1.0, 5.4 + 0.8 * math.cos(i * 1.7))): row.append(Vector((x, y + (0.3 * math.sin(i * 2.4) if z < 10 else 0), cz + z)))
        G.append(row)
    cloth(B, G, lambda i, j: shade(TP, 0.94 + 0.10 * ((i + j) % 2)), wd, 0.3, 0.3, 0.2); e = G[-1]; rail(B, [p + Vector((0.4, 0, 0)) for p in e[1:-1]], 0.75, shade(TP, 0.85), wd, 6); [rod(B, p + Vector((0.4, 0, 0)), p + Vector((0.4, 0, -3.0)), 0.13, 4, hx("#C9B48A"), mi) for p in (e[1], e[-2])]
    # kit on the bed: two jerry cans, the spare wheel on the tail gate, a coil of rope, a tool box
    for k, c in enumerate((OL, hx("#9C3A2C"))):
        y = -7.6 + k * 2.7; bx(B, (-25.6, y, 15.2), (3.4, 2.2, 5.6), c, pt, bevel=0.45); rail(B, [(-26.6, y, 18.0), (-26.4, y, 18.8), (-24.8, y, 18.8), (-24.6, y, 18.0)], 0.2, c, pt, 4)
        for q in (-1, 1): rod(B, (-27.35, y - q * 0.75, 13.4), (-27.35, y + q * 0.75, 17.0), 0.16, 4, shade(c, 0.8), pt)
    grab(B, lambda: (lathe(B, [(2.7, 0.9), (3.0, 0.9), (4.2, 0.75), (4.5, 0.3), (4.5, -0.6), (3.2, -0.8)], 18, RB, mi), lathe(B, [(2.7, 0.85), (2.3, 0.3), (1.2, 0.5), (1.0, 0.95), (0.001, 1.0)], 12, SDD, pt)), T(-29.3, 4.2, 13.4) @ Ry(-pi / 2))
    for j in range(2): torus(B, (-3.6, 5.8, 12.5 + j * 0.6), 2.2 - 0.15 * j, 0.4, 12, 4, shade(hx("#C9B48A"), 0.9 + 0.08 * j), mi)
    bx(B, (-3.4, -6.2, 13.6), (5.2, 3.2, 2.8), ST, pt, bevel=0.25); [bx(B, (-3.4 + s * 1.5, -7.9, 14.0), (0.6, 0.25, 0.9), GO, mi, bevel=0) for s in (-1, 1)]
    B.finish("lib_halftrack_mo1", ao=0.28, top=0.22, bounce=0.10)


@model
def lib_headframe_mo1():
    nm = "mo1_headframe"; light_beams(False); rnd = random.Random(SEEDMO + 7); B = Builder(); wd = B.mat(material(nm + "_wood", tex_grain(nm + "_grain", 19, 96, 96))); mi = B.mat(material(nm + "_vc")); H = 52.0
    W1, W2, W3, IR, IRL, RU = hx("#A87C50"), hx("#86603C"), hx("#C09462"), hx("#454A50"), hx("#878E94"), hx("#8A5238"); f = lambda z: 1 - 0.75 * z / H; leg = lambda x, y, z: Vector((x * f(z), y * f(z) + z / H, z))
    def bolted(p, r=0.7):
        for q in range(1): B.blob(tuple(Vector(p) - Vector((0, 0, 0.1))), (0.42, 0.42, 0.42), 0, 1, IRL, mi, None, amp=0, flat_bottom=False)
    def beam(a, b, w, col, h=None):                                              # a sawn, slightly worn baulk between two points
        a, b = Vector(a), Vector(b); d = b - a; L = d.length; q = d.to_track_quat("Z", "Y").to_matrix().to_4x4(); h = h or w; nb = 2; rows = []
        for i in range(nb + 1):
            t = i / nb; k = 1 + 0.06 * noise.noise(Vector((a.x + t * 5, a.y, a.z))); rows.append([(x * k, y * k, t * L) for x, y in tube(w / 2, h / 2, w * 0.18, 1)])
        def go(): fs = loft(B, rows, shade(col, rnd.uniform(0.88, 1.08)), wd, sharp=0.9); grain(B, fs)
        grab(B, go, T(*a) @ q)
    # the collar: two courses of notched logs round the shaft, a planked rim, the dark going down
    for z, o in ((0.75, 0), (1.9, 1)):
        for s in (-1, 1):
            trunk(B, (-12.9, s * 11.6, z + 0.35 * o), (12.9, s * 11.6, z + 0.35 * o), 1.0, wd, rnd, W2) if o == 0 else trunk(B, (s * 11.6, -12.9, z), (s * 11.6, 12.9, z), 1.0, wd, rnd, W2)
    for s in (-1, 1):
        for i in range(2): bx(B, (0, s * (9.9 + i * 1.75), 2.75), (22.6, 1.65, 0.55), shade(W1, rnd.uniform(0.8, 1.05)), wd, bevel=0.1); bx(B, (s * (9.9 + i * 1.75), 0, 2.74), (1.65, 18.0, 0.55), shade(W1, rnd.uniform(0.8, 1.05)), wd, bevel=0.1)
        face(B, [(-9.1, s * 9.1, 2.5), (9.1, s * 9.1, 2.5), (9.1, s * 9.1, 0.4), (-9.1, s * 9.1, 0.4)], (0, -s, 0), hx("#3A2C20"), mi); face(B, [(s * 9.1, -9.1, 2.5), (s * 9.1, 9.1, 2.5), (s * 9.1, 9.1, 0.4), (s * 9.1, -9.1, 0.4)], (-s, 0, 0), hx("#3A2C20"), mi)
    B.quad([(-9.2, -9.2, 0.45), (9.2, -9.2, 0.45), (9.2, 9.2, 0.45), (-9.2, 9.2, 0.45)], hx("#0A0807"), mi); f0 = hx("#1A130E"); B.quad([(-6, 9.0, 0.5), (6, 9.0, 0.5), (6, 6.5, 0.5), (-6, 6.5, 0.5)], f0, mi)
    # four raking legs on iron shoes, girts, crossed braces, bolts
    C = [(-11, -11), (11, -11), (11, 11), (-11, 11)]
    for x, y in C: beam(leg(x, y, 0.2), leg(x, y, H), 2.0, W1); lathe(B, [(1.75, 0), (1.75, 2.6), (1.5, 3.0)], 6, IR, mi, c=(x * 0.99, y * 0.99, 2.6), smooth=False)
    Z = (3.2, 15, 28.5, 40, 50.5)
    for k in range(4):
        (ax, ay), (cx, cy) = C[k], C[(k + 1) % 4]; o = Vector((0, -1, 0)) if k == 0 else Vector((1, 0, 0)) if k == 1 else Vector((0, 1, 0)) if k == 2 else Vector((-1, 0, 0))
        for z in Z[1:]:
            a, b = leg(ax, ay, z) + o * 0.9, leg(cx, cy, z) + o * 0.9; d = (b - a).normalized(); beam(a - d * 1.1, b + d * 1.1, 1.0, W3, 1.5); bolted(a + o * 0.62); bolted(b + o * 0.62)
        for z0, z1 in zip(Z, Z[1:4]):
            if k == 0 and z0 < 10: continue                                      # (the front bay stays open for the cage)
            beam(leg(ax, ay, z0 + 1) + o * 0.25, leg(cx, cy, z1 - 0.8) + o * 0.25, 0.75, W2, 1.1); beam(leg(cx, cy, z0 + 1) + o * 0.55, leg(ax, ay, z1 - 0.8) + o * 0.55, 0.75, W2, 1.1)
    # the back legs that take the winder's pull, tied to the tower
    for s in (-1, 1): beam((s * 4.2, 33.6, 0.0), (s * 2.0, 3.4, H - 3), 1.8, W1); block(B, (s * 4.2, 33.2, 0.6), (3.4, 3.0, 1.9), hx("#9A9184"), mi, rnd, bevel=0.3)
    for t in (0.22, 0.45, 0.68): a, b = [Vector((s * 4.2, 33.6, 0)).lerp(Vector((s * 2.0, 3.4, H - 3)), t) for s in (-1, 1)]; beam(a - Vector((1, 0, 0)), b + Vector((1, 0, 0)), 0.9, W3)
    for z, t in ((15, 0.36), (28.5, 0.62)): b = Vector((0, 33.6, 0)).lerp(Vector((0, 3.4, H - 3)), t); beam((0, 11 * f(z) + z / H, z), b + Vector((0, 0.3, 0)), 0.8, W2)
    # the ladder up the left face, a small stage at the top with a rail
    P, Q = leg(-11, -4, 3.0) + Vector((-1.3, 0, 0)), leg(-11, -4, 49) + Vector((-1.3, 0, 0)); u = Vector((0, 1.3, 0)); rod(B, P - u, Q - u, 0.3, 5, W2, wd); rod(B, P + u, Q + u, 0.3, 5, W2, wd)
    for i in range(1, 23): p = P.lerp(Q, i / 23); rod(B, p - u, p + u, 0.2, 4, W3, wd)
    for i in range(5): bx(B, (-4.4 + i * 2.2, 1.0, 51.4), (2.05, 9.4, 0.6), shade(W1, rnd.uniform(0.8, 1.05)), wd, bevel=0)
    # the sheave: a grooved iron wheel in plummer blocks, bent spokes; the rope down the shaft and away to the winder
    c = Vector((0, 0.6, 54.2)); torus(B, c, 6.3, 0.5, 26, 6, IR, mi, axis=(0, 1, 0)); [torus(B, c + Vector((0, s * 0.45, 0)), 6.65, 0.22, 26, 4, IRL, mi, axis=(0, 1, 0)) for s in (-1, 1)]; grab(B, lambda: lathe(B, [(0.001, -1.7), (0.9, -1.7), (0.9, -0.9), (1.3, -0.8), (1.3, 0.8), (0.9, 0.9), (0.9, 1.7), (0.001, 1.7)], 10, IR, mi), T(*c) @ Rx(pi / 2))
    for k in range(8): a = k * tau / 8 + 0.2; v = Vector((math.cos(a), 0, math.sin(a))); w = Vector((math.cos(a + 0.16), 0, math.sin(a + 0.16))); rail(B, [c + v * 1.1, c + w * 3.6, c + v * 6.1], 0.27, IR, mi, 5)
    for s in (-1, 1): beam((-3.6, 0.6 + s * 2.2, 51.9), (0, 0.6 + s * 2.2, 54.0), 0.9, W2); beam((3.6, 0.6 + s * 2.2, 51.9), (0, 0.6 + s * 2.2, 54.0), 0.9, W2); bx(B, (0, 0.6 + s * 2.0, 54.2), (2.6, 1.2, 1.6), IRL, mi, bevel=0.3)
    ROP = hx("#4A423A"); rod(B, (-0.2 - 6.2 * 0, 0.6, 47.7), (0, 0.6, 9.5), 0.2, 5, ROP, mi); rod(B, (0, 0.9, 60.4), (0, 33.0, 6.0), 0.2, 5, ROP, mi)
    # the cage hanging in the mouth, a bell at the front leg, a lantern
    for x in (-3.4, 3.4):
        for y in (-3.0, 4.2): rod(B, (x, y, 1.0), (x, y, 8.0), 0.3, 5, IR, mi)
    lathe(B, [(5.6, 0), (3.0, 1.1), (0.4, 1.7), (0.001, 1.7)], 4, RU, mi, c=(0, 0.6, 7.9), a0=pi / 4, a1=pi / 4 + tau, smooth=False); bx(B, (0, 0.6, 1.6), (7.4, 7.8, 0.5), W2, wd, bevel=0)
    for z in (3.6, 5.6): torus(B, (0, 0.6, z), 5.0, 0.16, 4, 4, IRL, mi); 
    p = leg(11, -11, 13) + Vector((0, -1.4, 0)); lathe(B, [(1.1, 0), (0.9, 0.6), (0.65, 1.5), (0.2, 1.9), (0.001, 1.95)], 10, BRASS, mi, c=(p.x, p.y - 0.6, p.z - 2.2)); rod(B, p + Vector((0, 1, 0)), p + Vector((0, -0.7, -0.2)), 0.2, 5, IR, mi)
    p = leg(-11, -11, 12) + Vector((0, -1.4, 0)); rod(B, p + Vector((0, 1, 0)), p + Vector((0, -0.8, 0)), 0.18, 5, IR, mi); lathe(B, [(0.6, 0), (0.8, 0.3), (0.65, 1.9), (0.95, 2.0), (0.2, 2.7), (0.001, 2.75)], 6, lambda i, k: hx("#FFE2A0") if k == 1 else IR, mi, c=(p.x, p.y - 0.8, p.z - 2.9), smooth=False)
    # rails out to the front on rough sleepers, ballast; the ore cart: a riveted, flared tub heaped with ore
    for i in range(7): y = -13.6 - i * 4.3; trunk(B, (-5.0 + rnd.uniform(-0.3, 0.3), y, 0.55), (5.0 + rnd.uniform(-0.3, 0.3), y + rnd.uniform(-0.3, 0.3), 0.55), 0.62, wd, rnd, W2)
    for s in (-1, 1): prism(B, [(s * 3 - 0.55, 1.1), (s * 3 + 0.55, 1.1), (s * 3 + 0.18, 1.4), (s * 3 + 0.18, 1.8), (s * 3 + 0.42, 2.1), (s * 3 - 0.42, 2.1), (s * 3 - 0.18, 1.8), (s * 3 - 0.18, 1.4)], -40.9, -12.6, 0.03, RU, mi)
    for i in range(9): B.blob((rnd.choice((-1, 1)) * rnd.uniform(4.2, 6.6), rnd.uniform(-40, -14), 0.0), (rnd.uniform(0.7, 1.3), rnd.uniform(0.7, 1.2), 0.7), 0, 1.0, shade(hx("#8E8478"), rnd.uniform(0.8, 1.1)), mi, rnd, amp=0.35)
    y0 = -30.0; tb = lambda z, a, b, r: [(x, y0 + y, z) for x, y in tube(a, b, r, 2)]
    loft(B, [tb(3.6, 2.6, 4.0, 0.6), tb(4.4, 3.1, 4.6, 0.8), tb(8.4, 4.1, 5.6, 0.9), tb(8.6, 4.5, 6.0, 1.0), tb(9.1, 4.5, 6.0, 1.0), tb(9.1, 3.9, 5.4, 0.8), tb(8.0, 3.7, 5.2, 0.8)], lambda c_, n_: IRL if c_.z > 8.45 and n_.z > -0.5 else shade(IR, 1.25), mi)
    for y in (-3.4, 0, 3.4): [rail(B, [(s * 2.9, y0 + y, 4.0), (s * 3.35, y0 + y, 4.9), (s * 4.25, y0 + y, 8.5)], 0.28, IR, mi, 4) for s in (-1, 1)]
    for i in range(16): B.blob((rnd.uniform(-2.7, 2.7), y0 + rnd.uniform(-4.2, 4.2), 7.9 + rnd.uniform(0, 0.8)), [rnd.uniform(0.9, 1.7) for _ in range(3)], 0, 1.0, hx(("#6A5A48", "#7E6C56", "#54483C", "#C08A3C")[i % 4 if i % 8 != 7 else 0]), mi, rnd, amp=0.4)
    for s in (-1, 1): rbeam(B, (s * 1.9, y0, 3.3), (0.9, 10.6, 0.9), 0.15, W2, wd, "y")
    for y in (-3.6, 3.6):
        rod(B, (-3.6, y0 + y, 3.6), (3.6, y0 + y, 3.6), 0.3, 6, IR, mi)
        for s in (-1, 1): grab(B, lambda: lathe(B, [(1.95, -0.5), (1.95, -0.25), (1.6, -0.2), (1.55, 0.45), (1.2, 0.35), (0.6, 0.3), (0.5, 0.75), (0.001, 0.8)], 12, lambda i, k: IRL if k in (1, 2) else IR, mi), T(s * 3.0, y0 + y, 3.65) @ Ry(s * pi / 2))
    B.finish("lib_headframe_mo1", ao=0.28, top=0.24, bounce=0.06)


@model
def lib_stranded_boat_mo1():
    """heeled a little on the sand, her port side stove in; bow +X"""
    nm = "mo1_boat"; rnd = random.Random(SEEDMO + 8); B = Builder(); wd = B.mat(material(nm + "_wood", tex_grain(nm + "_grain", 23, 96, 96)))
    def tn(x, y):                                                                # a net: knotted twine, dark between
        u, v = (x + y) % 16, (x - y) % 16; k = min(u, 16 - u, v, 16 - v); g = 1.0 if k < 1.6 else 0.30; g += 0.1 * (hash1(x // 3, y // 3, 2) - 0.5); return [g * 0.80, g * 0.74, g * 0.56]
    net = B.mat(material(nm + "_net", image(nm + "_net", 64, 64, tn))); sd = B.mat(material(nm + "_sand", tex_rock(nm + "_sand", hx("#D8C096"), hx("#C4A878"), hx("#E6D2AC"), 9, 64, 64))); gl = B.mat(material(nm + "_glass", tex_glass(nm + "_glass", "#2C4048", "#9CC4C8"))); mi = B.mat(material(nm + "_vc"))
    BL, WH, BOT, OLD, W1, W2, W3, RP, IR = hx("#3E7C8C"), hx("#E6DEC8"), hx("#8A4632"), hx("#6E4E38"), hx("#A5815A"), hx("#7C5C3E"), hx("#C0A074"), hx("#D0BA88"), hx("#4A4844"); x0, x1 = -27.4, 29.0; NS = 16
    def half(t): return 8.2 * (0.86 + 0.14 * math.sin(min(1, t / 0.45) * pi / 2)) * (max(0.0, 1 - max(0, (t - 0.42) / 0.58) ** 2.3)) ** 0.9 + 0.12
    def sheer(t): return 10.2 + 2.6 * max(0, t - 0.45) ** 1.5 * 2.2 + 0.7 * (1 - t) ** 2
    prof = [(0.0, 0.0), (0.42, 0.06), (0.74, 0.20), (0.90, 0.38), (0.97, 0.58), (1.0, 0.78), (1.02, 1.0)]        # (share of the half beam, share of the height)
    def hp(t, j, s, inn=0.0):
        w, h = prof[j]; X = x0 + (x1 - x0) * t; b = max(0.0, half(t) * w ** (1 + 1.2 * max(0, t - 0.6)) - inn * (w > 0)); keel = 0.6 + 1.6 * max(0, t - 0.72) ** 1.3 * 3; return Vector((X + 3.6 * max(0, t - 0.75) / 0.25 * h, s * b, keel + (sheer(t) - keel) * h + inn * 0.5 * (w == 0)))
    hole = lambda i, j, s: s < 0 and (i, j) in ((7, 3), (8, 3), (8, 2), (7, 4), (9, 3), (8, 4))
    def hull():
        for s in (-1, 1):                                                        # lapped strakes outside, boards and ribs inside
            for j in range(6):
                for i in range(NS):
                    if hole(i, j, s): continue
                    t0, t1 = i / NS, (i + 1) / NS; lip = lambda t: (hp(t, j + 1, s) - hp(t, j, s)).cross(Vector((1, 0, 0))).normalized() * (0.30 * (1 if s > 0 else -1)); q = [hp(t0, j, s), hp(t1, j, s), hp(t1, j + 1, s), hp(t0, j + 1, s)]; o0, o1 = lip(min(t0, 0.93)), lip(min(t1, 0.93)); o0, o1 = [v if v.y * s > 0 or abs(v.y) < 1e-6 and v.z < 0 else -v for v in (o0, o1)]
                    col = shade((BOT, BOT, BOT, W2, WH, BL)[j], 0.90 + 0.18 * hash1(i // 4, j, s)); f = face(B, [q[0] + o0, q[1] + o1, q[2], q[3]], (0, s, -0.2), col, wd, [(t0 * 3.2, j * 0.21), (t1 * 3.2, j * 0.21), (t1 * 3.2, j * 0.21 + 0.2), (t0 * 3.2, j * 0.21 + 0.2)]); f.smooth = True
                    if j: face(B, [q[0], q[1], q[1] + o1, q[0] + o0], (0, 0, -1), shade(col, 0.4), mi)
                    a = [hp(t0, j, s, 0.55), hp(t1, j, s, 0.55), hp(t1, j + 1, s, 0.55), hp(t0, j + 1, s, 0.55)]; face(B, a, (0, -s, 0.3), shade(OLD, 1.0 + 0.15 * hash1(i // 3, j, 4)), wd, [(t0 * 3, j * 0.2), (t1 * 3, j * 0.2), (t1 * 3, j * 0.2 + 0.2), (t0 * 3, j * 0.2 + 0.2)])
            for t in [k / 12 for k in range(1, 12)]: rail(B, [hp(t, j, s, 0.85) for j in range(1, 7)], 0.36, W2, wd, 4)                       # ribs (seen through the hole too)
            rail(B, [hp(i / 12, 6, s, 0.15) + Vector((0, 0, 0.25)) for i in range(13)], 0.62, W3, wd, 5); rail(B, [hp(i / 12, 5, s) + Vector((0, s * 0.25, 0)) for i in range(13)], 0.34, W1, wd, 4)
        P = [hp(0, j, 1) for j in range(7)]; tr = P + [hp(0, j, -1) for j in range(6, 0, -1)]; f = face(B, tr, (-1, 0, 0), BL, wd); boxuv(B, [f], 24); f = face(B, [p + Vector((0.6, 0, 0)) for p in tr], (1, 0, 0), OLD, wd); boxuv(B, [f], 24)      # the transom
        rail(B, [hp(0, j, 1) for j in range(6, -1, -1)] + [hp(0, j, -1) for j in range(1, 7)], 0.5, W3, wd, 5)
        rail(B, [(x0 - 0.3, 0, 0.4), (4, 0, 0.35), (14, 0, 0.7)] + [hp(t, 0, 1) for t in (0.86, 0.95)] + [hp(1, j, 1) for j in (0, 2, 4, 6)] + [hp(1, 6, 1) + Vector((0.6, 0, 1.6))], 0.75, W2, wd, 6)              # keel and stem in one sweep
        for i in range(8):                                                       # the bottom boards, some gone; the thwarts
            if i not in (3,): bx(B, (0.5, -3.8 + i * 1.1, 3.0), (38 - 7 * (i == 5), 1.0, 0.4), shade(W1, rnd.uniform(0.75, 1.0)), wd, bevel=0)
        for t in (0.42, 0.62, 0.78): b = half(t) * 0.97; bx(B, (x0 + (x1 - x0) * t, 0, 7.6), (2.2, 2 * b, 0.55), shade(W3, 0.92), wd, bevel=0.1)
        fd = [hp(t, 6, s, 0.7) - Vector((0, 0, 1.0)) for s in (-1, 1) for t in (0.84, 0.92, 0.99)]; f = face(B, [fd[0], fd[1], fd[2], fd[5], fd[4], fd[3]], (0, 0, 1), W1, wd); boxuv(B, [f], 16)                                # the fore deck
        # the wheelhouse: boarded sides, a cambered roof, framed windows, a door ajar
        cx, W, D, z0, H = -17.6, 10.0, 8.8, 3.0, 14.2
        for k in range(4):
            def wall():
                S = Side(k, W, D); L = S.L; clap(B, S, -L, L, 0, H - 5.0, 6, 0, wd, WH, rnd); pane(B, S, -L, L, H - 5.0, H, 0.02, WH, wd, [(0, 0), (0.6, 0), (0.6, 0.3), (0, 0.3)]); [S.box(B, s * (L - 0.2), 0.12, H / 2, 0.8, 0.6, H, BL, wd, 0) for s in (-1, 1)]
                if k == 3: S.box(B, 0, 0.3, 6.6, 4.2, 0.4, 12.0, BL, wd, 0); S.box(B, 0, 0.55, 9.6, 2.6, 0.3, 2.8, hx("#2C4048"), mi, 0)
                else: [sash(B, S, u, H - 4.6, H - 1.0, w, -0.12, wd, gl, BL, 1, 1, False, 0.5) for u, w in (((-2.3, 3.8), (2.3, 3.8)) if k % 2 == 0 else ((0, 5.6),))]
            grab(B, wall, T(cx, 0, z0))
        rows = [[(cx + s * (W / 2 + 0.9), y, z0 + H + 1.5 * math.cos(y / 5.6 * pi / 2) + dz) for y, dz in [(-5.4 + i * 1.8, 0.35) for i in range(7)] + [(5.4 - i * 1.8, -0.25) for i in range(7)]] for s in (-1, 1)]; loft(B, rows, lambda c_, n_: BL if n_.z > 0.3 else W2, wd, sharp=0.6)
        lathe(B, [(0.7, 0), (0.7, 3.0), (1.0, 3.1), (1.0, 3.5), (0.001, 3.6)], 8, IR, mi, c=(cx - 2.6, 2.2, z0 + H + 1.0)); torus(B, (cx + 0.4, -4.95, z0 + 6.0), 1.5, 0.45, 14, 6, lambda_ring, mi, axis=(0, 1, 0))
        # the mast, snapped, its head hanging by the stays; shrouds
        rail(B, [(4.6, 0, 1.5), (5.2, 0, 10), (6.0, 0, 19), (6.3, 0, 23.8)], 0.78, W1, wd, 7); [torus(B, (5.2 + (z - 10) * 0.085, 0, z), 0.92, 0.2, 8, 4, IR, mi) for z in (10.5, 21.5)]
        for i in range(5): a = i * 1.3; rod(B, (6.3 + math.cos(a) * 0.4, math.sin(a) * 0.4, 23.4), (6.45 + math.cos(a) * 0.5, math.sin(a) * 0.5, 25.0 + (i % 3) * 0.6), 0.2, 4, W3, wd)
        rail(B, [(6.6, 0.2, 24.2), (8.4, 1.6, 23.0), (11.4, 3.8, 17.2), (13.0, 5.0, 14.2)], 0.6, W1, wd, 6)
        for s in (-1, 1): rail(B, [(6.2, 0, 21.6), (3.4, s * 4.0, 15.0), (1.0, s * 7.9, 10.6)], 0.14, RP, mi, 4)
        rail(B, [(6.2, 0, 21.6), (19, 0.2, 15.4), (30.4, 0, 14.0)], 0.14, RP, mi, 4)
    lambda_ring = hx("#D0583E"); grab(B, hull, T(0, 0.6, 0.2) @ Rx(0.09))
    # the sand she lies in: heaped to the low side, blown round the stern; the net spilt over it with its floats
    fs0 = set(B.bm.faces); drift(B, -2, -7.8, 27, 7.2, 3.4, 3, sd, seg=24); drift(B, -22, 6.4, 8, 6.0, 2.6, 5, sd, seg=14); drift(B, 15, 6.8, 13, 5.2, 2.2, 8, sd, seg=16)
    G = [[Vector((-11 + i * 2.6, -7.6 - j * 1.75, 0)) for j in range(7)] for i in range(9)]
    for i, r in enumerate(G):
        for j, p in enumerate(r): p.x += 1.2 * noise.noise(Vector((i * 0.7, j * 0.6, 1))); p.y += 1.0 * noise.noise(Vector((i * 0.8, j * 0.5, 6))); p.z = max(0.45, 12.0 - 4.2 * j if j < 2 else 5.4 - 1.05 * j + 0.0) + 0.7 * abs(noise.noise(Vector((i * 0.9, j * 0.8, 4)))); p.y += 0.9 if j == 0 else 0
    cloth(B, G[::-1], lambda i, j: gr(1.0), net, 0.5, 0.5, 0.2)
    for i in range(9): p = G[i][6]; B.blob((p.x, p.y - 0.3, 0.55), (0.95, 0.85, 0.85), 1, 1.0, (hx("#E08A3C"), WH)[i % 2], mi, None, amp=0, flat_bottom=False)
    rail(B, [p[6] + Vector((0, 0, 0.35)) for p in G], 0.18, RP, mi, 4)
    # a fish crate, a wooden float, the snapped boom, the anchor on its rope
    def crate():
        for z in (0.5, 1.9, 3.3): [bx(B, (0, s * 2.4, z + 0.3), (5.2, 0.35, 1.15), shade(W3, rnd.uniform(0.85, 1.05)), wd, bevel=0) for s in (-1, 1)]; [bx(B, (s * 2.4, 0, z + 0.3), (0.35, 4.6, 1.15), shade(W3, rnd.uniform(0.85, 1.05)), wd, bevel=0) for s in (-1, 1)]
        [bx(B, (a * 2.35, b * 2.35, 2.2), (0.8, 0.8, 4.3), W2, wd, bevel=0) for a in (-1, 1) for b in (-1, 1)]; bx(B, (0, 0, 0.4), (4.8, 4.6, 0.4), W2, wd, bevel=0); [B.blob((rnd.uniform(-1.4, 1.4), rnd.uniform(-1.3, 1.3), 1.4 + i * 0.35), (0.8, 0.8, 0.8), 1, 1, hx(("#E08A3C", "#D8D0BC", "#4C8898")[i % 3]), mi, None, amp=0) for i in range(6)]
    grab(B, crate, T(-13.5, -19.6, 0.0) @ Rz(0.4) @ Rx(0.06)); trunk(B, (14, 13.2, 0.8), (33.8, 16.6, 0.9), 0.72, wd, rnd, W1); torus(B, (18, 13.9, 0.85), 0.86, 0.2, 8, 4, IR, mi, axis=(1, 0.17, 0))
    a = Vector((20.5, -11.5, 0.8)); rod(B, a, a + Vector((5.6, 1.2, 0.5)), 0.38, 6, IR, mi); rail(B, [a + Vector((1.6, -2.7, 1.5)), a + Vector((0.2, -1.6, 0.1)), a, a + Vector((-0.2, 1.7, 0.1)), a + Vector((0.8, 2.9, 1.4))], 0.4, IR, mi, 5); rod(B, a + Vector((4.4, -0.6, 0.4)), a + Vector((4.0, 2.4, 0.5)), 0.26, 5, IR, mi); torus(B, a + Vector((6.2, 1.3, 0.6)), 0.6, 0.18, 8, 4, IR, mi, axis=(0, 0.3, 1))
    rail(B, [a + Vector((6.2, 1.3, 0.8)), a + Vector((9.0, 3.4, 0.5)), a + Vector((9.6, 7.0, 0.6)), (29.6, -1.4, 7.0), (30.6, 0, 13.4)], 0.2, RP, mi, 5)
    B.finish("lib_stranded_boat_mo1", ao=0.30, top=0.22, bounce=0.08)


# ---- the second set ---------------------------------------------------------------------------------------------------------------
BOUNDS.update({"lib_wind_pump_mo1": ((-15, -11, -0.32), (15, 28.5, 82)), "lib_wt_dome_mo1": ((-10, -10, 0), (10, 10, 21)), "lib_wt_stairs_mo1": ((-9.6, -5.5, -0.2), (11.2, 26.15, 21.74)), "lib_wt_planterbed_mo1": ((-8.2, -3.1, 0), (8.2, 3.1, 7.39)),
               "lib_wt_stall_mo1": ((-11.5, -10.7, -0.03), (11.5, 6.3, 21.29)), "lib_smuggler_shack_mo1": ((-19.5, -20.55, -0.5), (24.1, 15.46, 35)), "lib_star_van_mo1": ((-27.5, -30.13, -0.5), (27, 11.7, 45.01)),
               "lib_league_hall_mo1": ((-104, -2, 0), (104, 114, 83.3)), "lib_league_tower_mo1": ((-15, -15, 0), (15, 15, 141))})
GREENS = (hx("#5C8C3E"), hx("#78A84C"), hx("#44702E")); PETALS = (hx("#E0507A"), hx("#F0C24A"), hx("#F4F0F0"), hx("#D8433C"))

def baulk(B, a, b, w, col, wd, rnd, h=None):
    """a sawn, slightly worn timber between two points"""
    a, b = Vector(a), Vector(b); d = b - a; L = d.length; h = h or w; rows = []
    for i in range(3): k = 1 + 0.06 * noise.noise(Vector((a.x + i * 2.5, a.y, a.z))); rows.append([(x * k, y * k, i / 2 * L) for x, y in tube(w / 2, h / 2, w * 0.18, 1)])
    grab(B, lambda: grain(B, loft(B, rows, shade(col, rnd.uniform(0.88, 1.08)), wd, sharp=0.9)), T(*a) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4())

def bush(B, c, r, n, mi, rnd, fl=0, cols=PETALS):
    """a leafy clump: a dark heart, leaves standing off it, open flowers on top"""
    c = Vector(c); B.blob(c, tuple(v * 0.8 for v in r), 1, 1.0, shade(GREENS[2], 0.7), mi, rnd, amp=0.2, flat_bottom=False); ctr = c + Vector((0, 0, r[2] * 0.35))
    def d_(): z = rnd.uniform(-0.25, 1); a = rnd.uniform(0, tau); q = math.sqrt(max(0, 1 - z * z)); return Vector((math.cos(a) * q, math.sin(a) * q, z))
    for i in range(n):
        d = d_(); p = ctr + Vector((d.x * r[0], d.y * r[1], d.z * r[2])) * rnd.uniform(0.82, 1.08); nn = (d + Vector((rnd.uniform(-0.5, 0.5), rnd.uniform(-0.5, 0.5), 0.35))).normalized(); t = (d - nn * d.dot(nn) + Vector((0, 0, 0.01))).normalized(); q = nn.cross(t); s = rnd.uniform(0.6, 1.0) * max(r) * 0.42
        B.quad([p - t * s, p + q * s * 0.5, p + t * s * 0.9 - nn * s * 0.25, p - q * s * 0.5], GREENS[i % 3], mi) if nn.cross(t).dot(q) > 0 and (q.cross(t)).dot(nn) < 0 else B.quad([p - q * s * 0.5, p + t * s * 0.9 - nn * s * 0.25, p + q * s * 0.5, p - t * s], GREENS[i % 3], mi)
    for i in range(fl): d = d_(); d.z = abs(d.z) * 0.8 + 0.4; d.normalize(); p = ctr + Vector((d.x * r[0], d.y * r[1], d.z * r[2])) * 1.08; k = max(r) * 0.24; turned(B, [(k * 1.1, 0), (k, k * 0.45), (0.001, k * 0.15)], 5, lambda a, b_, col=cols[(i + rnd.randrange(2)) % len(cols)]: col, mi, T(*p) @ Vector((0, 0, 1)).rotation_difference(d).to_matrix().to_4x4())

def roadwheel(B, x, y, z, r, w, s, col, pt, mi, treads=0):
    """a road wheel standing on the ground: a tyre, dished steel, a hub cap; s = which side faces out"""
    def go():
        lathe(B, [(r * 0.60, w / 2), (r * 0.72, w / 2), (r * 0.95, w * 0.40), (r, w * 0.2), (r, -w * 0.2), (r * 0.95, -w * 0.40), (r * 0.70, -w / 2)], 16, lambda i, k: hx("#2C2A2A") if k > 1 else hx("#4A4644"), mi)
        lathe(B, [(r * 0.60, w / 2 - 0.05), (r * 0.50, w * 0.24), (r * 0.30, w * 0.30), (r * 0.27, w * 0.50), (0.001, w * 0.55)], 12, col, pt)
        for k in range(treads): a = (k + 0.5) / treads * tau; grab(B, lambda: bx(B, (0, 0, 0), (0.5, r * 0.16, w * 0.72), hx("#2C2A2A"), mi, bevel=0), T(*pol(a, r * 0.98, 0)) @ Rz(a))
    grab(B, go, T(x, y, z) @ Rx(pi / 2 if s < 0 else -pi / 2))


@model
def lib_wind_pump_mo1():
    nm = "mo1_windpump"; rnd = random.Random(SEEDMO + 11); B = Builder(); wd = B.mat(material(nm + "_wood", tex_grain(nm + "_grain", 29))); tin = B.mat(material(nm + "_tin", tex_neutral(nm + "_tin", 33, 96, 96, rust=0.10))); mi = B.mat(material(nm + "_vc"))
    W1, W2, W3, IR, IRL, TN, RD, CR = hx("#A07A50"), hx("#7C5C3C"), hx("#BA9464"), hx("#454A50"), hx("#8A9298"), hx("#D2CEC2"), hx("#B8463A"), hx("#EADFC4"); H = 60.0; f = lambda z: 1 - (1 - 2.6 / 9) * z / H
    C = [(-9, -9), (9, -9), (9, 9), (-9, 9)]; leg = lambda k, z: Vector((C[k % 4][0] * f(z), C[k % 4][1] * f(z), z)); ZZ = (3, 18, 32, 45, 57)
    for k in range(4):
        block(B, (C[k][0], C[k][1], 0.6), (4.0, 4.0, 1.9), hx("#A89C8A"), mi, rnd, bevel=0.35); baulk(B, leg(k, 1.2), leg(k, H), 1.6, W1, wd, rnd); o = Vector(((0, -1, 0), (1, 0, 0), (0, 1, 0), (-1, 0, 0))[k])
        for z in ZZ[1:]:
            a, b = leg(k, z) + o * 0.8, leg(k + 1, z) + o * 0.8; d = (b - a).normalized(); baulk(B, a - d * 0.9, b + d * 0.9, 0.75, W3, wd, rnd, 1.2)
            for p in (a, b): turned(B, [(0.42, 0), (0.001, 0.3)], 5, IRL, mi, T(*(p + o * 0.45)) @ Vector((0, 0, 1)).rotation_difference(o).to_matrix().to_4x4())
        for z0, z1 in zip(ZZ, ZZ[1:]): rod(B, leg(k, z0) + o * 0.3, leg(k + 1, z1) + o * 0.3, 0.26, 5, IR, mi); rod(B, leg(k + 1, z0) + o * 0.6, leg(k, z1) + o * 0.6, 0.26, 5, IR, mi)
    # the ladder, the stage with its rail
    P, Q, u = leg(2, 2) * 1.0 + Vector((1.2, -3, 0)), Vector((3.9, 1.0, H)), Vector((0, 1.2, 0)); rod(B, P - u, Q - u, 0.25, 5, IR, mi); rod(B, P + u, Q + u, 0.25, 5, IR, mi)
    for i in range(1, 22): p = P.lerp(Q, i / 22); rod(B, p - u, p + u, 0.17, 4, IR, mi)
    for i in range(5): bx(B, (-4.2 + i * 2.1, 0, H + 0.4), (1.95, 9.4, 0.6), shade(W1, rnd.uniform(0.82, 1.05)), wd, bevel=0)
    R = [Vector((x, y, H + 4.2)) for x, y in ((5, -4.4), (5, 4.4), (-5, 4.4), (-5, -4.4))]
    for a, b in zip(R, R[1:]): rod(B, a, b, 0.2, 5, W2, wd); rod(B, a - Vector((0, 0, 1.8)), b - Vector((0, 0, 1.8)), 0.16, 4, W2, wd)
    for p in R: rod(B, p - Vector((0, 0, 3.6)), p, 0.26, 5, W2, wd)
    # the head: a mast pipe, a cast gear case, the shaft; the wheel of eighteen curved, twisted blades between two hoops
    hub = Vector((0, -5.6, 67.0)); lathe(B, [(1.5, 0.6), (1.1, 1.4), (0.9, 4.4), (1.5, 4.8), (1.5, 5.4)], 10, IR, mi, c=(0, 0, H)); loft(B, [[(x, y, 67 + z) for x, z in tube(1.5 * k, 1.7 * k, 0.6, 2)] for y, k in ((-3.4, 0.7), (-2.6, 1), (2.2, 1), (3.0, 0.7))], IRL, mi)
    rod(B, (0, -3.2, 67), (0, -7.4, 67), 0.7, 8, IR, mi); grab(B, lambda: lathe(B, [(0.001, 0), (0.8, 0.2), (2.2, 0.9), (2.4, 1.6), (2.2, 2.3), (0.9, 2.6)], 12, IR, mi), T(0, -7.6, 67) @ Rx(-pi / 2)); N = 18
    for k in range(N):
        a = k * tau / N; er = Vector((math.cos(a), 0, math.sin(a))); et = Vector((-math.sin(a), 0, math.cos(a))); ey = Vector((0, 1, 0)); G = []
        for i in range(3):
            r = 5.4 + 9.0 * i / 2; w = 0.75 + 1.45 * i / 2; tw = 0.75 - 0.30 * i / 2; row = []
            for j in (-1, 0, 1): row.append(hub + er * r + (et * math.cos(tw) + ey * math.sin(tw)) * (j * w) + (ey * math.cos(tw) - et * math.sin(tw)) * (0.35 * (j == 0)))
            G.append(row)
        cloth(B, G, lambda i, j, k=k: shade(TN, 0.94 + 0.10 * hash1(k, 3)), tin, 0.3, 0.2, 0.12); rod(B, hub + er * 2.2, hub + er * 5.6 + ey * 0.2, 0.2, 4, IR, mi)
    for r in (6.6, 13.0): torus(B, hub + Vector((0, 0.65, 0)), r, 0.2, 28 if r > 10 else 18, 4, IRL, mi, axis=(0, 1, 0))
    # the tail: a braced boom, a cut vane with a cream band
    rod(B, (0, 2.6, 67.2), (0, 22.0, 68.2), 0.42, 6, IR, mi); rod(B, (0, 3.0, 65.6), (0, 19.0, 67.0), 0.2, 4, IR, mi); V = [(17.6, 66.2), (20.2, 64.6), (27.2, 63.4), (28.4, 64.2), (26.8, 68.4), (28.4, 72.6), (27.2, 73.4), (20.2, 72.0), (17.6, 70.4)]
    grab(B, lambda: prism(B, V, -0.18, 0.18, 0.05, RD, tin), Rz(pi / 2)); [grab(B, lambda: prism(B, [(21.0, 64.9), (23.2, 64.5), (23.2, 72.3), (21.0, 71.9)], s * 0.18, s * 0.26, 0.02, CR, tin), Rz(pi / 2)) for s in (-1, 1)]
    # the pump rod in guides, the pump head, a bent spout into a staved, hooped tank
    rod(B, (0, 0, H), (0, 0, 8.0), 0.3, 6, W3, wd); [rod(B, (-9 * f(z) + 0.4, 0, z), (9 * f(z) - 0.4, 0, z), 0.3, 4, W2, wd) for z in ZZ[1:4]]
    lathe(B, [(2.0, 0), (2.0, 0.6), (1.1, 1.0), (1.1, 4.8), (1.5, 5.0), (1.5, 6.6), (0.7, 7.4), (0.45, 8.4), (0.001, 8.5)], 10, hx("#3E6E5E"), mi, c=(0, 0, 0)); rail(B, [(0.8, -0.6, 5.6), (2.6, -2.2, 6.6), (4.4, -3.8, 7.6), (5.4, -4.7, 7.4), (5.6, -4.9, 6.4)], 0.5, hx("#3E6E5E"), mi, 6)
    n = 16; c = (7.4, -6.0, 0)
    for k in range(n): a = k * tau / n; r = 4.75; grab(B, lambda: grain(B, bx(B, (0, 0, 3.1), (0.45, 2 * r * math.tan(pi / n) - 0.06, 6.2 + rnd.uniform(-0.12, 0.12)), shade(W1, rnd.uniform(0.75, 1.0)), wd, bevel=0)), T(c[0], c[1], 0) @ Rz(a) @ T(r - 0.2, 0, 0))
    for z in (1.2, 5.0): torus(B, (c[0], c[1], z), 4.92, 0.18, 16, 4, IR, mi)
    lathe(B, [(4.4, 5.3), (2.4, 5.36), (0.001, 5.3)], 16, lambda i, k: hx("#5E9EA8") if (i + k) % 3 else hx("#82BCC2"), mi, c=c)
    B.finish("lib_wind_pump_mo1", ao=0.26, top=0.24, bounce=0.06)


def plaster(B, nm, per, H, holes, seed, bare=-0.05, w=256, h=128): return B.mat(material(nm + "_plaster", tex_wall(nm + "_plaster", per, H, holes, hx("#F4EFE2"), hx("#B9AE98"), [hx("#C8B594"), hx("#B5A284"), hx("#D6C6A6")], hx("#9C8E76"), seed, bare, w, h, 2.2, 4.4)))

@model
def lib_wt_dome_mo1():
    nm = "mo1_wdome"; rnd = random.Random(SEEDMO + 12); B = Builder(); SG = 24; pla = plaster(B, nm, 54, 9, [], 51, -0.08, 256, 64); mi = B.mat(material(nm + "_vc")); BLU, BLD, CR, WH, IR = hx("#4A84C4"), hx("#35659E"), hx("#E4DAC4"), hx("#F2ECDE"), hx("#3E4A54")
    band(B, 20, 20, [(-0.1, 0), (0, 0.2), (0, 1.2), (-0.35, 1.6), (-1.0, 1.75)], WH, mi, 4); B.quad([(-9, -9, 1.74), (9, -9, 1.74), (9, 9, 1.74), (-9, 9, 1.74)], CR, mi)
    for sx in (-1, 1):                                                             # a small urn on each corner of the plinth
        for sy in (-1, 1): lathe(B, [(0.7, 0), (0.5, 0.3), (0.8, 0.9), (0.85, 1.3), (0.4, 1.7), (0.001, 1.9)], 6, CR, mi, c=(sx * 8.6, sy * 8.6, 1.7))
    lathe(B, [(9.0, 1.7), (9.0, 2.3), (8.6, 2.7)], SG, CR, mi)
    for f in lathe(B, [(8.55, 2.6), (8.5, 7.6)], SG, WHITE, pla, uvu=1.0):
        for l in f.loops: l[B.uv].uv.y = l.vert.co.z / 9.5
    for k in range(8): M = Rz(k * tau / 8) @ T(0, -8.62, 3.3); arch(B, M, 1.9, 3.5, 0.42, 0.42, CR, mi, hx("#24384C"), mi, 5); grab(B, lambda: (bx(B, (0, -0.12, 1.6), (0.2, 0.2, 3.2), WH, mi, bevel=0), bx(B, (0, -0.12, 1.9), (1.8, 0.2, 0.2), WH, mi, bevel=0)), M)
    for k in range(8): M = Rz((k + 0.5) * tau / 8); grab(B, lambda: lathe(B, [(0.55, 2.5), (0.42, 2.9), (0.42, 7.2), (0.6, 7.6)], 6, WH, mi, c=(0, -8.75, 0)), M)      # slim columns between them
    lathe(B, [(8.5, 7.4), (9.0, 7.7), (9.1, 8.2), (9.45, 8.4), (9.45, 8.8), (8.7, 9.0)], SG, CR, mi); K = 6; dr = lambda t: 8.7 * max(0, math.cos(t * pi / 2)) ** 0.88
    lathe(B, [(max(0.9, dr(j / K)), 8.9 + 7.9 * math.sin(j / K * pi / 2)) for j in range(K + 1)], SG, lambda i, k: shade(BLU, 1.0 + 0.05 * hash1(i, k, 2)), mi)
    for k in range(8): rail(B, [pol(k * tau / 8 + tau / 16, dr(j / 5) + 0.08, 9.0 + 7.9 * math.sin(j / 5 * pi / 2)) for j in range(5)], 0.22, BLD, mi, 4)
    lathe(B, [(1.4, 16.4), (1.4, 16.9), (0.9, 17.1), (0.9, 17.9), (1.35, 18.05), (0.3, 18.8), (0.2, 19.2), (0.45, 19.5), (0.2, 19.8), (0.08, 21.0), (0.001, 21.0)], 8, lambda i, k: hx("#FFE6A0") if k == 2 else (BRASS if k > 4 else CR), mi)
    B.finish("lib_wt_dome_mo1", ao=0.22, top=0.16, bounce=0.20)


@model
def lib_wt_stairs_mo1():
    """eight treads of 2.75, 2 u each, to a landing at 16 (walked on: kept exactly)"""
    nm = "mo1_wstairs"; rnd = random.Random(SEEDMO + 13); B = Builder()
    def tile(x, y):                                                                # painted tiles for the risers: blue stars and dots on white
        fx, fy = (x % 32) / 32 - 0.5, (y % 32) / 32 - 0.5; r = math.hypot(fx, fy); a = math.atan2(fy, fx); st = 0.30 + 0.09 * math.cos(8 * a); g = 0.95 + 0.05 * noise.noise(Vector((x * 0.1, y * 0.1, 3)))
        c = (0.96, 0.95, 0.90); blue = (0.20, 0.40, 0.66)
        if r < 0.10: c = (0.93, 0.74, 0.32)
        elif r < st and (r > st - 0.07 or r < 0.17): c = blue
        elif math.hypot(abs(fx) - 0.5, abs(fy) - 0.5) < 0.17: c = (0.32, 0.55, 0.78)
        if max(abs(fx), abs(fy)) > 0.475: c = (0.66, 0.62, 0.54)
        return [v * g for v in c]
    til = B.mat(material(nm + "_tiles", image(nm + "_tiles", 64, 32, tile))); sto = B.mat(material(nm + "_stone", tex_stone(nm + "_stone", hx("#E2D6BC"), hx("#C6B698"), hx("#EEE6D0"), 5, 64, 64))); pla = plaster(B, nm, 60, 22, [], 57, 0.0, 256, 96); mi = B.mat(material(nm + "_vc"))
    WH, BLU, BLD, TE = hx("#F2ECDE"), hx("#4A84C4"), hx("#35659E"), hx("#C0694A"); run = 2.75
    for k in range(8):
        y, z = k * run, (k + 1) * 2.0; B.quad([(-8, y + 0.2, z - 2.0), (8, y + 0.2, z - 2.0), (8, y + 0.2, z - 0.4), (-8, y + 0.2, z - 0.4)], WHITE, til, [(k * 0.5, 0.02), (k * 0.5 + 5, 0.02), (k * 0.5 + 5, 0.98), (k * 0.5, 0.98)])
        for i in range(3): w = 16.1 / 3; block(B, (-8.05 + (i + 0.5) * w, y + run / 2 - 0.12, z - 0.28), (w - 0.06, run + 0.42, 0.56), gr(rnd.uniform(0.92, 1.06)), sto, rnd, bevel=0.14, jit=0.0, chip=0.0)
    for i in range(3): w = 16.1 / 3; block(B, (-8.05 + (i + 0.5) * w, 24.0, 15.72), (w - 0.06, 4.2, 0.56), gr(rnd.uniform(0.92, 1.06)), sto, rnd, bevel=0.14, jit=0.0, chip=0.0)
    for k in range(8): y = k * run; face(B, [(-8, y + 0.2, 0), (-8, 25.9, 0), (-8, 25.9, 2 * k + 1.7), (-8, y + 0.2, 2 * k + 1.7)], (-1, 0, 0), WHITE, pla, [(y / 60, 0), (0.43, 0), (0.43, (2 * k + 1.7) / 22), (y / 60, (2 * k + 1.7) / 22)]) if k == 7 else face(B, [(-8, y + 0.2, 2 * k - 0.3 if k else 0), (-8, 25.9, 2 * k - 0.3 if k else 0), (-8, 25.9, 2 * k + 1.7), (-8, y + 0.2, 2 * k + 1.7)], (-1, 0, 0), WHITE, pla, [(y / 60, k / 11), (0.43, k / 11), (0.43, (k + 1) / 11), (y / 60, (k + 1) / 11)])
    face(B, [(-8, 25.95, 0), (8, 25.95, 0), (8, 25.95, 15.5), (-8, 25.95, 15.5)], (0, 1, 0), WHITE, pla, [(0, 0), (0.27, 0), (0.27, 0.7), (0, 0.7)])
    def wall(x0, x1, line, y0, y1):                                                # a plastered wall whose top follows a soft line
        ys = [y0 + (y1 - y0) * i / 13 for i in range(14)]
        for (ya, yb) in zip(ys, ys[1:]):
            za, zb = line(ya), line(yb)
            for x, s in ((x0, -1), (x1, 1)): f = face(B, [(x, ya, 0), (x, yb, 0), (x, yb, zb), (x, ya, za)], (s, 0, 0), WHITE, pla, [(ya / 60, 0), (yb / 60, 0), (yb / 60, zb / 22), (ya / 60, za / 22)])
        for y, s in ((y0, -1), (y1, 1)): face(B, [(x0, y, 0), (x1, y, 0), (x1, y, line(y)), (x0, y, line(y))], (0, s, 0), WHITE, pla, [(0.5, 0), (0.55, 0), (0.55, line(y) / 22), (0.5, line(y) / 22)])
    east = lambda y: 6.0 + min(1, max(0, y / 22.0)) * 15.0 + 0.6 * math.sin(min(1, max(0, y / 22.0)) * pi) - 0.0; west = lambda y: 3.2 + min(1, max(0, y / 22.0)) * 10.9
    wall(8.0, 10.6, east, 0.0, 26.0); wall(-9.4, -8.0, west, 0.4, 26.0)
    for i in range(12):                                                            # half-round blue tiles over the high wall
        ya, yb = i * 26 / 12, (i + 1) * 26 / 12 + 0.12; za, zb = east(ya) - 0.05, east(yb) - 0.05; rows = [[(9.3 + math.cos(a) * r, y, z + math.sin(a) * r * 0.55) for a in [pi * q / 4 for q in range(5)]] for y, z, r in ((ya, za + 0.18, 1.86), (yb, zb, 1.74))]; c = shade(BLU, rnd.uniform(0.9, 1.08))
        for q in range(4): f = face(B, [rows[0][q], rows[0][q + 1], rows[1][q + 1], rows[1][q]], (math.cos(pi * (q + 0.5) / 4), 0, 1), c, mi); f.smooth = True
        face(B, rows[0], (0, -1, 0), BLD, mi)
    rail(B, [(-8.7, y, west(y) + 0.05) for y in (0.3, 5, 11, 17, 22, 26.0)], 0.85, BLU, mi, 6)
    # the newel: a panelled pier, a moulded cap and a ball; a lantern on the wall's end
    bx(B, (9.3, -0.7, 4.4), (3.3, 3.3, 8.8), WH, mi, bevel=0.25); bx(B, (9.3, -2.42, 4.6), (1.9, 0.25, 5.4), shade(WH, 0.92), mi, bevel=0.1); q = bx(B, (9.3, -2.56, 4.6), (1.5, 0.1, 1.5), WHITE, til, bevel=0); [setattr(l[B.uv], "uv", ((l.vert.co.x - 8.55) / 3.0, (l.vert.co.z - 3.85) / 1.5)) for f in q for l in f.loops]
    lathe(B, [(2.2, 0), (2.7, 0.3), (2.7, 0.8), (1.8, 1.2), (0.9, 1.5)], 4, BLU, mi, c=(9.3, -0.7, 8.7), a0=pi / 4, a1=pi / 4 + tau, smooth=False); B.blob((9.3, -0.7, 10.5), (1.3, 1.3, 1.3), 2, 1.0, WH, mi, None, amp=0, flat_bottom=False)
    # a turned clay pot at the foot, geraniums; a creeper spilling over the low wall
    lathe(B, [(1.5, 0), (1.7, 0.2), (2.1, 2.3), (2.4, 2.9), (2.55, 3.0), (2.55, 3.7), (2.1, 3.7), (2.0, 3.2), (0.001, 3.2)], 12, lambda i, k: TE if k < 7 else hx("#4A3624"), mi, c=(-5.5, -2.9, -0.1)); bush(B, (-5.5, -2.9, 4.6), (2.3, 2.3, 1.9), 34, mi, rnd, 9, (PETALS[0], PETALS[3]))
    for i in range(46): y = rnd.uniform(3, 15); z = west(y) - abs(rnd.gauss(0, 2.0)) + 0.6; s = rnd.uniform(0.5, 0.8); a = rnd.uniform(0, tau); x = -9.45 - rnd.uniform(0, 0.1); face(B, [(x, y + math.cos(a + q) * s * (1 if n_ % 2 else 0.55), z + math.sin(a + q) * s * (1 if n_ % 2 else 0.55)) for n_, q in enumerate((0, pi / 2, pi, pi * 1.5))], (-1, 0, 0), PETALS[0] if i % 6 == 0 else GREENS[i % 3], mi)
    B.finish("lib_wt_stairs_mo1", ao=0.22, top=0.16, bounce=0.20)


@model
def lib_wt_planterbed_mo1():
    nm = "mo1_wplanter"; rnd = random.Random(SEEDMO + 14); B = Builder(); pla = plaster(B, nm, 43, 4.4, [], 61, -0.45, 256, 48); mi = B.mat(material(nm + "_vc")); BLU, CR = hx("#4A84C4"), hx("#E4DAC4"); L, D = 15.8, 5.6
    shell(B, L, D, 4.0, {}, pla, 1, 4.0, 0.08, 0.0, 0.35); band(B, L, D, [(0.18, 0), (0.2, 0.5), (0.0, 0.8)], CR, mi, 2); band(B, L, D, [(0.0, 3.6), (0.2, 3.9), (0.2, 4.3), (0.05, 4.5), (-0.75, 4.5), (-0.8, 4.0)], BLU, mi, 3)
    for i in range(6):                                                             # painted lozenges round the trough
        x = -6.0 + i * 2.4; [face(B, [(x - 0.75, s * (D / 2 + 0.12), 2.2), (x, s * (D / 2 + 0.12), 1.35), (x + 0.75, s * (D / 2 + 0.12), 2.2), (x, s * (D / 2 + 0.12), 3.05)], (0, s, 0), shade(BLU, 0.92 + 0.1 * (i % 2)), mi) for s in (-1, 1)]
    B.quad([(-7.2, -2.1, 4.05), (7.2, -2.1, 4.05), (7.2, 2.1, 4.05), (-7.2, 2.1, 4.05)], hx("#4A3624"), mi)
    for i in range(5): bush(B, (-5.9 + i * 2.95, rnd.uniform(-0.35, 0.35), 4.7), (1.75, 1.7, 1.45 + 0.25 * (i % 2)), 26, mi, rnd, 7, (PETALS[i % 4], PETALS[(i + 1) % 4]))
    for i in range(22): x = rnd.uniform(-7, 7); s = rnd.uniform(0.35, 0.55); z = rnd.uniform(3.0, 4.6); y = -D / 2 - 0.3; face(B, [(x - s, y, z), (x, y - 0.05, z - s * 0.6), (x + s, y, z), (x, y, z + s * 0.6)], (0, -1, 0), GREENS[i % 3], mi)
    B.finish("lib_wt_planterbed_mo1", ao=0.24, top=0.20, bounce=0.18)


@model
def lib_wt_stall_mo1():
    nm = "mo1_wstall"; rnd = random.Random(SEEDMO + 15); B = Builder(); wd = B.mat(material(nm + "_wood", tex_grain(nm + "_grain", 31)))
    def cv(x, y): g = 0.92 + 0.07 * noise.noise(Vector((x * 0.06, y * 0.06, 2))) + 0.03 * ((x + y) % 2); return [g, g, g * 0.98]
    def wk(x, y): a = ((x // 8 + y // 4) % 2); fx, fy = (x % 8) / 8, (y % 4) / 4; g = (0.95 if a else 0.74) * (0.75 + 0.35 * math.sin(fx * pi)) * (0.8 + 0.25 * math.sin(fy * pi)); return [g, g * 0.95, g * 0.85]
    can = B.mat(material(nm + "_canvas", image(nm + "_canvas", 64, 64, cv))); wi = B.mat(material(nm + "_wicker", image(nm + "_wicker", 64, 32, wk))); mi = B.mat(material(nm + "_vc"))
    W1, W2, W3, RD, WH, BLU, IR, WK = hx("#B08256"), hx("#86603C"), hx("#CCA270"), hx("#C8443A"), hx("#F4ECDC"), hx("#4A84C4"), hx("#3E4A54"), hx("#D8B070")
    # the counter: a panelled front of upright boards, painted rails, a thick worn top on brackets; the shelf behind
    for i in range(12): grain(B, bx(B, (-9.2 + i * 1.67, -5.35, 4.6), (1.58, 0.35, 8.4), shade((BLU, WH)[i % 2], rnd.uniform(0.86, 1.02)), wd, bevel=0))
    for z in (0.7, 8.3): bx(B, (0, -5.55, z), (20.6, 0.5, 1.0), W2, wd, bevel=0.1)
    for s in (-1, 1):
        bx(B, (s * 9.95, -3.0, 4.5), (0.5, 5.0, 8.9), W1, wd, bevel=0); [bx(B, (s * 9.95, y, 4.6), (0.9, 0.9, 9.0), W2, wd, bevel=0.12) for y in (-5.3, -0.7)]
    for i in range(3): bx(B, (0, -5.0 + i * 2.05, 9.25), (21.4, 1.98, 0.7), shade(W3, rnd.uniform(0.88, 1.05)), wd, bevel=0.14)
    for i in range(2): bx(B, (0, 3.2 + i * 1.6, 7.0), (20.2, 1.5, 0.45), shade(W1, rnd.uniform(0.85, 1.0)), wd, bevel=0.08)
    # four turned posts, crossed rails, the striped canopy sagging between its bars, a scalloped valance on both sides
    for sx in (-1, 1):
        for sy, h in ((-1, 18.2), (1, 20.5)):
            lathe(B, [(0.7, 0), (0.7, 0.8), (0.45, 1.0), (0.45, 9.0), (0.62, 9.3), (0.62, 9.9), (0.45, 10.2), (0.42, h)], 7, lambda i, k: BLU if k == 4 else W2, wd, c=(sx * 10.1, sy * 5.2 if sy > 0 else -6.3, 0), uvv=0.05)
        rod(B, (sx * 10.1, -6.3, 17.9), (sx * 10.1, 5.2, 20.3), 0.32, 6, W2, wd); rod(B, (sx * 10.1, 5.2, 7.0), (sx * 10.1, -0.8, 7.0), 0.3, 5, W2, wd); rail(B, [(sx * 10.0, -6.2, 14.6), (sx * 9.0, -6.3, 17.0), (sx * 7.2, -6.3, 18.0)], 0.26, W2, wd, 5)
    rod(B, (-11, -6.6, 18.2), (11, -6.6, 18.2), 0.34, 6, W2, wd, True); rod(B, (-11, 5.6, 20.8), (11, 5.6, 20.8), 0.34, 6, W2, wd, True); n = 11
    G = [[Vector((-11.4 + 22.8 * i / (2 * n), 5.9 - 13.0 * j / 4, 21.15 - 2.55 * j / 4 - 0.55 * math.sin(pi * j / 4) - 0.12 * (i % 2))) for j in range(5)] for i in range(2 * n + 1)]; cloth(B, G, lambda i, j: RD if (i // 2) % 2 == 0 else WH, can, 0.4, 0.4, 0.14)
    for i in range(n):
        w = 22.8 / n; x = -11.4 + (i + 0.5) * w; c = RD if i % 2 == 0 else WH
        for y, z, sg in ((-7.12, 18.6, -1), (-6.95, 18.6, 1), (5.98, 21.0, 1)): face(B, [(x - w / 2, y, z), (x - w / 2, y, z - 1.0), (x - w * 0.36, y, z - 1.7), (x, y, z - 2.0), (x + w * 0.36, y, z - 1.7), (x + w / 2, y, z - 1.0), (x + w / 2, y, z)], (0, sg, 0), shade(c, 1 if sg * y > 0 else 0.6), can, [(0, 1), (0, 0.8), (0.1, 0.6), (0.2, 0.5), (0.3, 0.6), (0.4, 0.8), (0.4, 1)])
    # the goods: fish on ice, oranges, lemons in slatted trays tipped to the front; a scale, paper bags
    def tray(cx, kind):
        def go():
            bx(B, (0, 0, 0.2), (5.8, 4.4, 0.35), W1, wd, bevel=0); [bx(B, (0, s * 2.2, 1.0), (6.0, 0.3, 1.8), shade(W3, 0.95), wd, bevel=0.06) for s in (-1, 1)]; [bx(B, (s * 2.95, 0, 1.0), (0.3, 4.3, 1.8), shade(W3, 0.88), wd, bevel=0.06) for s in (-1, 1)]
            if kind == "fish":
                B.quad([(-2.8, -2.05, 1.35), (2.8, -2.05, 1.35), (2.8, 2.05, 1.35), (-2.8, 2.05, 1.35)], hx("#DCEAF0"), mi); [B.blob((rnd.uniform(-2.5, 2.5), rnd.uniform(-1.8, 1.8), 1.2), (0.45, 0.45, 0.35), 0, 1, hx("#F4FAFC"), mi, rnd, amp=0.3) for _ in range(9)]
                for k in range(4):
                    y = -1.45 + k * 0.95; a = rnd.uniform(-0.15, 0.15); col = (hx("#8EA8BC"), hx("#C88A7A"))[k % 3 == 2]
                    grab(B, lambda: (loft(B, [[(x, math.cos(q) * w, math.sin(q) * w * 0.7) for q in [t * tau / 6 for t in range(6)]] for x, w in ((-2.1, 0.12), (-1.5, 0.40), (-0.4, 0.55), (0.8, 0.42), (1.7, 0.14))], lambda c_, n_: shade(col, 1.25 if n_.z < 0.2 else 0.95), mi), face(B, [(1.6, 0, 0.1), (2.5, 0.55, 0.1), (2.2, 0, 0.1), (2.5, -0.55, 0.1)], (0, 0, 1), shade(col, 0.8), mi), B.blob((-1.6, -0.3, 0.12), (0.12, 0.1, 0.12), 0, 1, SOOT, mi, None, amp=0)), T(0, y, 1.85) @ Rz(a))
            else:
                c0, c1 = (hx("#E88A2C"), hx("#F0A03C")) if kind == "orange" else (hx("#E8CC3C"), hx("#F4E060")) if kind == "lemon" else (hx("#C83A34"), hx("#D85A3C"))
                for r, m in enumerate(((4, 3), (3, 2))):
                    for i in range(m[0]):
                        for j in range(m[1]): B.blob((-2.1 + r * 0.7 + i * 1.4, -1.35 + r * 0.68 + j * 1.35, 0.9 + r * 0.85), (0.68, 0.62, 0.62), 1, 1.0, shade(c0 if (i + j) % 2 else c1, rnd.uniform(0.92, 1.05)), mi, rnd, amp=0.06, flat_bottom=False)
                for _ in range(2): p = Vector((rnd.uniform(-2, 2), rnd.uniform(-1.0, 0.6), 2.32)); B.quad([p + Vector(q) for q in ((-0.6, 0, 0), (0, -0.25, 0.1), (0.6, 0, 0), (0, 0.25, 0.1))], GREENS[0], mi)
        grab(B, go, T(cx, -3.1, 9.7) @ Rx(0.13))
    for x, k in ((-6.9, "fish"), (0.0, "orange"), (6.9, "lemon")): tray(x, k)
    for i, (x, k) in enumerate(((-6, 0), (-1, 1), (5.5, 2))): lathe(B, [(1.1, 0), (1.35, 0.8), (1.2, 2.2), (0.8, 2.7), (0.95, 3.1)], 8, (hx("#B8643E"), BLU, hx("#D8C8A4"))[k], mi, c=(x, 4.0, 7.2)); bx(B, (x + 2.8, 4.0, 8.0), (1.9, 1.5, 1.6), shade(W3, 1.0), wd, bevel=0.1)
    # the scale, a lantern, baskets of fruit at the foot, a slate with a chalked fish
    x = 7.6; rod(B, (x, -6.6, 18.0), (x, -6.6, 16.4), 0.12, 4, IR, mi); grab(B, lambda: lathe(B, [(0.001, -0.3), (0.9, -0.3), (0.9, 0.3), (0.001, 0.32)], 10, lambda i, k: BRASS if k == 1 else WH, mi), T(x, -6.6, 15.6) @ Rx(pi / 2)); [rod(B, (x, -6.6, 14.8), (x + 1.3 * math.cos(a), -6.6 + 1.3 * math.sin(a), 12.9), 0.07, 3, IR, mi) for a in (0.5, 2.6, 4.7)]; lathe(B, [(0.001, 0), (1.0, 0.1), (1.6, 0.6), (1.5, 0.62), (0.001, 0.25)], 10, BRASS, mi, c=(x, -6.6, 12.4))
    x = -8.0; rod(B, (x, -6.6, 18.0), (x, -6.6, 16.6), 0.1, 4, IR, mi); lathe(B, [(0.001, 0), (0.75, 0), (0.95, 0.3), (0.8, 2.0), (1.1, 2.1), (0.3, 2.9), (0.001, 3.0)], 6, lambda i, k: hx("#FFE2A0") if k == 2 else IR, mi, c=(x, -6.6, 13.7), smooth=False)
    for x, y, c in ((-8.2, -8.4, hx("#C83A34")), (8.4, -8.2, hx("#E88A2C"))):
        lathe(B, [(1.6, 0), (2.1, 1.5), (2.25, 2.8), (2.4, 2.9), (2.3, 3.2), (2.0, 3.0), (0.001, 2.6)], 12, WK, wi, c=(x, y, 0), uvu=6, uvv=0.22); [B.blob((x + math.cos(i * 1.25) * 1.15 * (i < 5), y + math.sin(i * 1.25) * 1.15 * (i < 5), 2.7 + 0.5 * (i == 5)), (0.68, 0.68, 0.62), 1, 1, shade(c, rnd.uniform(0.9, 1.08)), mi, rnd, amp=0.05, flat_bottom=False) for i in range(6)]; rail(B, [(x - 2.25, y, 3.0), (x - 1.6, y, 5.2), (x, y, 6.0), (x + 1.6, y, 5.2), (x + 2.25, y, 3.0)], 0.2, WK, mi, 4)
    B.finish("lib_wt_stall_mo1", ao=0.24, top=0.20, bounce=0.14)


@model
def lib_smuggler_shack_mo1():
    nm = "mo1_shack"; light_boxes(True); rnd = random.Random(SEEDMO + 16); B = Builder(); wd = B.mat(material(nm + "_wood", tex_grain(nm + "_grain", 37, 96, 96))); tr = B.mat(material(nm + "_tar", tex_neutral(nm + "_tar", 43, 96, 96, rust=0.14)))
    def tn(x, y): u, v = (x + y) % 16, (x - y) % 16; k = min(u, 16 - u, v, 16 - v); g = 1.0 if k < 1.5 else 0.26; return [g * 0.80, g * 0.74, g * 0.56]
    net = B.mat(material(nm + "_net", image(nm + "_net", 64, 64, tn))); mi = B.mat(material(nm + "_vc"))
    W1, W2, W3, WET, TAR, IR, ST = hx("#8E6E4C"), hx("#64492F"), hx("#A98B64"), hx("#5C5444"), hx("#5A544E"), hx("#454A50"), hx("#8A8478"); W, D, Hf, Hb = 34.0, 26.0, 22.0, 28.0; top = lambda y: Hf + (Hb - Hf) * (y + D / 2) / D
    # a dark inner box, so no gap between the boards shows the sky; corner posts on boulders, sills
    for k in range(4): S = Side(k, W - 1.4, D - 1.4); q = [S.p(-S.L, 0, 0), S.p(S.L, 0, 0), S.p(S.L, 0, 0), S.p(-S.L, 0, 0)]; q[2].z, q[3].z = top(q[2].y) - 0.3, top(q[3].y) - 0.3; face(B, q, S.n, hx("#1C1712"), mi)
    for sx in (-1, 1):
        for sy in (-1, 1): x, y = sx * W / 2, sy * D / 2; trunk(B, (x, y, 0.5), (x, y, top(y) + 0.4), 1.5, wd, rnd, W2); B.blob((x, y, -0.5), (2.6, 2.4, 1.8), 1, 1.0, ST, mi, rnd, amp=0.35)
    for s in (-1, 1): trunk(B, (-W / 2 - 1, s * D / 2, 1.6), (W / 2 + 1, s * D / 2, 1.6), 1.1, wd, rnd, W2)
    def boardwall(k, holes):                                                        # uneven driftwood boards, sawn ends, a few patched
        S = Side(k, W, D); L = S.L - 1.0; z = 2.4; i = 0
        while True:
            hh = rnd.uniform(2.5, 3.5); zt = z + hh
            segs = [(-L, L)]
            for a, b, za, zb in holes:
                if z < zb - 0.3 and zt > za + 0.3: segs = [q for (p, r) in segs for q in ((p, min(r, a)), (max(p, b), r)) if q[1] - q[0] > 0.4]
            n0 = 0
            for a, b in segs:
                cut = [a, b] if b - a < 14 or rnd.random() < 0.4 else [a, a + (b - a) * rnd.uniform(0.35, 0.65), b]
                for p, r in zip(cut, cut[1:]):
                    def lim(u): return top(S.p(u, 0, 0).y) - 0.2
                    if min(lim(p), lim(r)) <= z + 0.4 and max(lim(p), lim(r)) <= z + 0.4: continue
                    n0 += 1; o0, o1 = rnd.uniform(-0.1, 0.3), rnd.uniform(-0.1, 0.3); d0, d1 = rnd.uniform(-0.12, 0.12), rnd.uniform(-0.12, 0.12); g = 0.14; col = shade(rnd.choice((W1, W1, W3, WET)), rnd.uniform(0.82, 1.1)); v = rnd.random()
                    A = [S.p(p + 0.05, o0 + 0.5, z + g + d0), S.p(r - 0.05, o1 + 0.5, z + g + d1), S.p(r - 0.05, o1 + 0.34, min(zt + d1, lim(r))), S.p(p + 0.05, o0 + 0.34, min(zt + d0, lim(p)))]
                    if A[2].z - A[1].z < 0.1 and A[3].z - A[0].z < 0.1: continue
                    face(B, A, S.n, col, wd, [(v, 0.1 * i), (v + (r - p) / 24, 0.1 * i), (v + (r - p) / 24, 0.1 * i + 0.14), (v, 0.1 * i + 0.14)]); bk = [q_ - S.n * 0.6 for q_ in A]
                    face(B, [A[0], A[1], bk[1], bk[0]], (0, 0, -1), shade(col, 0.5), wd); face(B, [A[3], A[2], bk[2], bk[3]], (0, 0, 1), shade(col, 1.05), wd)
                    for q0, q1, t in ((0, 3, -1), (1, 2, 1)): face(B, [A[q0], A[q1], bk[q1], bk[q0]], S.t * t, shade(col, 0.7), wd)
                    if k == 0: [B.quad([A[0] + (A[1] - A[0]) * t + Vector((e - 0.12, -0.03, 1.0 + g_)) for e, g_ in ((0, 0), (0.24, 0), (0.24, 0.24), (0, 0.24))], hx("#2E2620"), mi) for t in (0.04, 0.96)]
            z = zt; i += 1
            if n0 == 0 or z > 29: break
    boardwall(0, [(-12, -2, 0, 18.6), (5, 12, 8, 15)]); boardwall(1, []); boardwall(2, []); boardwall(3, [])
    F = -D / 2
    # the doorway: rough posts and a driftwood lintel, the ledged door swung out on strap hinges; a light inside
    for x in (-12.5, -1.6): trunk(B, (x, F - 0.5, 0.4), (x + 0.1, F - 0.5, 18.8), 0.75, wd, rnd, W2)
    trunk(B, (-14.2, F - 0.7, 19.0), (0.2, F - 0.7, 19.3), 0.95, wd, rnd, W3); face(B, [(-12, F + 0.5, 0.8), (-2, F + 0.5, 0.8), (-2, F + 0.5, 18.4), (-12, F + 0.5, 18.4)], (0, -1, 0), hx("#0E0B09"), mi); B.quad([(-12, F + 0.6, 1.0), (-2, F + 0.6, 1.0), (-2, F - 1.6, 0.7), (-12, F - 1.6, 0.7)][::-1], hx("#4A3A28"), wd)
    def door():
        for i in range(5): grain(B, bx(B, (0.75 + i * 1.62, 0, 8.4 + rnd.uniform(-0.2, 0.2)), (1.54, 0.55, 16.6), shade((W1, WET)[i % 2], rnd.uniform(0.85, 1.1)), wd, bevel=0))
        for z in (3.4, 13.6): [bx(B, (4.0, s * 0.45, z), (7.9, 0.4, 1.4), W2, wd, bevel=0) for s in (-1, 1)]; bx(B, (2.0, -0.72, z), (4.4, 0.18, 0.7), IR, mi, bevel=0)
        torus(B, (7.3, -0.75, 8.6), 0.6, 0.16, 8, 4, IR, mi, axis=(0, 1, 0))
    grab(B, door, T(-12.4, F - 0.9, 0.3) @ Rz(-pi / 2 * 0.86))
    # the window: a frame, a cross bar, one shutter hanging, sacking half drawn
    S = Side(0, W, D); pane(B, S, 5, 12, 8, 15, -0.6, hx("#0E0B09"), mi); pane(B, S, 5.2, 8.0, 9.4, 15, -0.3, hx("#8A7650"), mi)
    for x in (4.7, 12.3): bx(B, (x, F - 0.7, 11.5), (0.9, 0.9, 8.6), W2, wd, bevel=0.1)
    for z in (7.6, 15.4): bx(B, (8.5, F - 0.8, z), (8.8, 1.1, 0.9), W2, wd, bevel=0.1)
    bx(B, (8.5, F - 0.3, 11.5), (0.6, 0.5, 7.0), W2, wd, bevel=0)
    def shut(): [grain(B, bx(B, (0.6 + i * 1.2, 0, 0), (1.12, 0.4, 7.4), shade(W3, rnd.uniform(0.85, 1.0)), wd, bevel=0)) for i in range(3)]; [bx(B, (1.8, -0.35, z), (3.4, 0.3, 0.8), W2, wd, bevel=0) for z in (-2.4, 2.4)]
    grab(B, shut, T(12.8, F - 0.9, 11.3) @ Rz(-0.95) @ Ry(0.07))
    # the roof: overlapping tarred sheets, battens, a lifted corner, stones and a rope holding it down; rafter ends; the stove pipe
    n = 7; y0, y1 = F - 4.0, D / 2 + 2.0; zr = lambda y: top(y) + 0.75
    for row in range(3):
        for i in range(n):
            x0 = -W / 2 - 2.4 + i * (W + 4.8) / n; x1 = x0 + (W + 4.8) / n + 0.35; ya, yb = y0 + row * (y1 - y0) / 3 - (0.5 if row else 0), y0 + (row + 1) * (y1 - y0) / 3; dz = 0.16 * (i % 2) + 0.14 * row * 0; lift = 0.9 if (row, i) == (0, 6) else 0; c = shade((TAR, hx("#6E5A48"), hx("#4C4A4C"))[(i + row * 2) % 3], rnd.uniform(0.88, 1.12)); q = [Vector((x0, ya, zr(ya) + dz + 0.28)), Vector((x1, ya, zr(ya) + dz + 0.28 + lift)), Vector((x1, yb, zr(yb) + dz)), Vector((x0, yb, zr(yb) + dz))]; m0, m1 = (q[0] + q[1]) / 2 + Vector((0, 0, 0.12)), (q[2] + q[3]) / 2 + Vector((0, 0, 0.12)); u = rnd.random()
            face(B, [q[0], m0, m1, q[3]], (0, 0, 1), c, tr, [(u, 0), (u + 0.12, 0), (u + 0.12, 0.35), (u, 0.35)]); face(B, [m0, q[1], q[2], m1], (0, 0, 1), c, tr, [(u + 0.12, 0), (u + 0.24, 0), (u + 0.24, 0.35), (u + 0.12, 0.35)]); face(B, [q[0], q[1], q[1] - Vector((0, 0, 0.4)), q[0] - Vector((0, 0, 0.4))], (0, -1, 0), shade(c, 0.6), mi)
    face(B, [(-W / 2 - 2.2, y0, zr(y0) - 0.15), (W / 2 + 2.2, y0, zr(y0) - 0.15), (W / 2 + 2.2, y1, zr(y1) - 0.15), (-W / 2 - 2.2, y1, zr(y1) - 0.15)], (0, 0, -1), shade(W2, 0.7), wd)
    for s in (-1, 1): baulk(B, (s * (W / 2 + 2.2), y0 - 0.2, zr(y0) - 0.2), (s * (W / 2 + 2.2), y1, zr(y1) - 0.2), 0.7, W2, wd, rnd, 1.3)
    for i in range(6): x = -15 + i * 6; baulk(B, (x, F - 3.6, zr(F - 3.6) - 0.8), (x, F + 1, zr(F + 1) - 0.8), 0.9, W2, wd, rnd)
    for y in (-7, 4): baulk(B, (-W / 2 - 2, y, zr(y) + 0.75), (W / 2 + 2, y + 0.4, zr(y) + 0.75), 0.6, W3, wd, rnd)
    for x, y in ((-13, -7.8), (-3, -7.9), (13.5, -7.6), (-9, 3.2), (2, 3.3)): B.blob((x, y, zr(y) + 0.7), (rnd.uniform(1.1, 1.6), rnd.uniform(0.9, 1.3), 0.9), 1, 1.0, shade(ST, rnd.uniform(0.85, 1.1)), mi, rnd, amp=0.3)
    cowl(B, (10, 6, 27.2), mi, IR, 1.02)
    # the lantern, the net on the west wall with its floats, barrels, a lashed chest and a coil of rope
    rail(B, [(-14.6, F - 0.4, 17.2), (-14.6, F - 2.4, 17.9), (-14.6, F - 4.0, 17.2)], 0.22, IR, mi, 5); lathe(B, [(0.001, 0), (0.9, 0), (1.2, 0.4), (1.0, 2.6), (1.35, 2.7), (0.4, 3.6), (0.001, 3.7)], 6, lambda i, k: hx("#FFD890") if k == 2 else IR, mi, c=(-14.6, F - 4.0, 13.2), smooth=False)
    G = [[Vector((-W / 2 - 1.3 - 0.5 * math.sin(j * 1.1 + i), -10.5 + i * 3.1, 20.5 - 0.9 * math.sin(pi * (i % 3) / 3) - j * 3.1)) for j in range(6)] for i in range(7)]; cloth(B, G, lambda i, j: WHITE, net, 0.55, 0.55, 0.1); rail(B, [r[0] for r in G], 0.2, hx("#C9B48A"), mi, 4); [B.blob(G[i][5] - Vector((0.2, 0, 0.5)), (0.75, 0.75, 0.75), 1, 1, (hx("#C8583A"), hx("#E0D8C4"))[i % 2], mi, None, amp=0, flat_bottom=False) for i in range(7)]
    for x, y, h in ((W / 2 + 3.7, -6.2, 7.0), (W / 2 + 3.4, 0.2, 6.6)):
        k = 12; lathe(B, [(2.5, 0), (2.9, 1.4), (3.1, h / 2), (2.9, h - 1.4), (2.5, h), (2.3, h), (2.3, h - 0.5), (0.001, h - 0.5)], k, lambda i, q: shade(W1, 0.82 + 0.28 * hash1(i, x)) if q < 6 else W3, wd, c=(x, y, 0), uvu=6, uvv=0.09); [torus(B, (x, y, z), r, 0.18, 12, 4, IR, mi) for z, r in ((1.2, 2.9), (h - 1.2, 2.9), (h * 0.5, 3.15))]
    def chest(): bx(B, (0, 0, 2.4), (6.2, 5.6, 4.8), W1, wd, bevel=0.2); loft(B, [[(x, math.cos(a) * 2.85, 4.8 + math.sin(a) * 1.4) for a in [pi * i / 6 for i in range(7)]] for x in (-3.15, 3.15)], W3, wd); [bx(B, (s * 2.0, 0, 2.5), (0.7, 5.9, 5.0), IR, mi, bevel=0.08) for s in (-1, 1)]; [rail(B, [(s * 2.0, math.cos(a) * 3.0, 4.8 + math.sin(a) * 1.5) for a in [pi * i / 6 for i in range(7)]], 0.3, IR, mi, 4) for s in (-1, 1)]; bx(B, (0, -2.95, 4.4), (1.2, 0.35, 1.5), BRASS, mi, bevel=0.1)
    grab(B, chest, T(W / 2 + 3.8, 7.4, 0) @ Rz(0.12)); [torus(B, (3.6, F - 3.8, 0.4 + 0.55 * j), 1.9 - 0.1 * j, 0.36, 14, 5, shade(hx("#C9B48A"), 0.9 + 0.08 * j), mi) for j in range(3)]
    B.finish("lib_smuggler_shack_mo1", ao=0.28, top=0.22, bounce=0.10)



@model
def lib_star_van_mo1():
    nm = "mo1_starvan"; light_beams(True); rnd = random.Random(SEEDMO + 17); B = Builder(); pt = B.mat(material(nm + "_paint", tex_paint(nm + "_paint", 47))); gl = B.mat(material(nm + "_glass", tex_glass(nm + "_glass", "#2C3C4C", "#A4CCD8"))); can = B.mat(material(nm + "_canvas", tex_grain(nm + "_canvas", 53))); mi = B.mat(material(nm + "_vc"))
    CR, CRD, SKY, SKYD, ST, STL, RD, YE, W1, SC = hx("#F0E6CC"), hx("#D6C8A4"), hx("#4C8CB4"), hx("#356A8E"), hx("#474C54"), hx("#A4ACB2"), hx("#D8583C"), hx("#F0C84C"), hx("#A5764A"), hx("#E8ECEE"); W = 9.9
    # the body: one rounded shell, tail to nose, sky blue below the belt; the raked screen between roof and nose
    R = [ringx(x, hy, z0, z1, r, 3) for x, hy, z0, z1, r in ((-25.9, 9.0, 6.0, 22.0, 2.6), (-25.2, 9.8, 5.4, 22.9, 2.8), (-10, 9.9, 5.2, 23.1, 2.6), (8, 9.9, 5.2, 23.1, 2.6), (15.4, 9.8, 5.2, 22.8, 2.8), (18.4, 9.6, 5.2, 21.6, 2.8), (22.0, 9.4, 5.2, 14.8, 1.8), (25.2, 8.8, 5.4, 13.6, 2.2), (26.2, 7.8, 6.2, 12.4, 2.2))]
    loft(B, R, CR, pt, sharp=0.8)
    for s in (-1, 1):                                                             # the blue lower half with a rolled cream belt moulding, the skirts, wheel arches with lips
        U = (1, 0, 0) if s < 0 else (-1, 0, 0)
        loft(B, [[(x, s * (y + d), z) for d, z in ((0.0, 5.0), (0.22, 5.2), (0.22, 11.9), (0.0, 12.1))] for x, y in ((-24.9, 9.75), (-10, 9.9), (8, 9.9), (15.4, 9.8), (21.6, 9.42), (24.6, 8.95))], SKY, pt, (True, True)); rail(B, [(x, s * (y + 0.2), 12.1) for x, y in ((-25.4, 9.5), (-10, 9.9), (8, 9.9), (15.4, 9.8), (21.6, 9.42), (25.0, 8.8), (26.3, 7.4))], 0.28, YE, mi, 5)
        for x in (17.0, -17.0):
            face(B, [(x + math.cos(a) * 5.5, s * 10.16, 4.7 + math.sin(a) * 5.5) for a in [pi * i / 10 for i in range(11)]], (0, s, 0), hx("#181A1E"), mi); rail(B, [(x + math.cos(a) * 5.6, s * 10.2, 4.7 + math.sin(a) * 5.6) for a in [pi * i / 8 for i in range(9)]], 0.42, SKYD, pt, 5); roadwheel(B, x, s * 8.9, 4.6, 4.6, 3.4, s, CR, pt, mi, 0)
        for x in ((-19.0, -7.0) if s < 0 else (-19.0, -7.0, 4.0)): panel(B, (x, s * 9.88, 17.2), U, (0, 0, 1), 8.6, 5.4, 1.2, 0.25, STL, mi, gl, 0.45, n=2); [face(B, [(x + q * 4.0, s * 10.0, 19.6), (x + q * 1.6, s * 10.0, 19.6), (x + q * 2.9, s * 10.0, 17.2), (x + q * 3.2, s * 10.0, 14.8), (x + q * 4.0, s * 10.0, 14.8)], (0, s, 0), hx("#C8583A"), mi) for q in (-1, 1)]
        panel(B, (18.2, s * 9.62, 16.8), U, (0, 0, 1), 5.0, 4.4, 1.0, 0.25, STL, mi, gl, 0.4, n=2); up = Vector((-3.6, 0, 6.8)).normalized(); panel(B, (20.2, s * 4.35, 18.15), (0, 1, 0), up, 8.0, 6.2, 1.1, 0.30, STL, mi, gl, 0.45, n=2)
        rail(B, [(21.6, s * 1.2, 15.6), (20.6, s * 3.0, 17.5), (19.9, s * 5.0, 18.8)], 0.12, SOOT, mi, 4); rail(B, [(20.8, s * 9.5, 15.2), (22.0, s * 10.7, 15.6), (22.0, s * 10.9, 16.6)], 0.17, ST, mi, 4); rbeam(B, (22.0, s * 10.9, 17.6), (0.5, 1.4, 2.6), 0.2, STL, mi, "z")
        grab(B, lambda: (lathe(B, [(0.001, -0.4), (1.5, -0.3), (1.75, 0.4), (1.5, 0.6), (0.001, 0.8)], 14, lambda i, k: hx("#FFF2C4") if k > 2 else STL, mi)), T(25.9, s * 5.6, 9.6) @ Ry(pi / 2 - 0.1)); turned(B, [(0.7, 0), (0.6, 0.4), (0.001, 0.5)], 8, hx("#F09A3C"), mi, T(25.7, s * 7.4, 12.0) @ Ry(pi / 2)); turned(B, [(1.0, 0), (0.9, 0.45), (0.001, 0.55)], 10, hx("#C83A34"), mi, T(-25.8, s * 7.4, 10.6) @ Ry(-pi / 2))
    grab(B, lambda: prism(B, [(-3.4, 8.2), (3.4, 8.2), (2.6, 11.2), (0, 12.0), (-2.6, 11.2)], -0.3, 0.3, 0.12, STL, mi), T(26.2, 0, 0) @ Rz(pi / 2)); [rod(B, (26.55, y, 8.6), (26.55, y, 11.0), 0.16, 4, ST, mi) for y in (-2, -1, 0, 1, 2)]
    for x, d in ((26.3, 1), (-26.4, -1)): loft(B, [[(x + d * (a - 0.5 * abs(y) / 9.4), y, 5.4 + z) for a, z in ((-0.4, -1.0), (0.45, -0.7), (0.45, 0.7), (-0.4, 1.0))] for y in (-9.6, -5, 0, 5, 9.6)], STL, mi)
    rbeam(B, (0, 0, 4.6), (46, 12, 1.8), 0.3, ST, mi); rod(B, (-17, -8, 4.6), (-17, 8, 4.6), 0.6, 6, ST, mi); rail(B, [(-22, 6.5, 4.0), (-25, 6.5, 3.6), (-27.2, 6.7, 3.4)], 0.5, ST, mi, 6)
    # the side door: round-cornered, a porthole, a painted star, a folding step, a grab bar
    dx = 8.0; panel(B, (dx, -9.95, 13.4), (1, 0, 0), (0, 0, 1), 7.4, 15.4, 1.6, 0.35, CR, pt, n=3); grab(B, lambda: (lathe(B, [(2.1, 0), (2.1, 0.35), (1.6, 0.4)], 16, STL, mi), lathe(B, [(1.65, 0.2), (0.001, 0.2)], 16, hx("#5C8494"), mi)), T(dx, -10.3, 17.4) @ Rx(pi / 2))
    st = [(math.cos(pi / 2 + k * pi / 5) * (2.2 if k % 2 == 0 else 0.95), math.sin(pi / 2 + k * pi / 5) * (2.2 if k % 2 == 0 else 0.95)) for k in range(10)]
    for k in range(10): a, b = st[k], st[(k + 1) % 10]; face(B, [(dx, -10.55, 11.0), (dx + a[0], -10.4, 11.0 + a[1]), (dx + b[0], -10.4, 11.0 + b[1])], (0, -1, 0), YE if k % 2 else shade(YE, 0.88), mi)
    rail(B, [(dx - 3.0, -10.3, 9.4), (dx - 3.0, -11.0, 9.8), (dx - 3.0, -11.0, 15.0), (dx - 3.0, -10.3, 15.4)], 0.2, STL, mi, 5); rbeam(B, (dx, -11.6, 3.2), (7.6, 2.8, 0.5), 0.12, ST, mi); [rod(B, (dx + s * 3, -10, 4.6), (dx + s * 3, -11.6, 3.3), 0.2, 4, ST, mi) for s in (-1, 1)]
    # the roof: a rail, a hatch rolled back, the telescope on its fork, a tilted solar panel, bags and a dish
    for s in (-1, 1): rail(B, [(-24, s * 7.6, 23.0), (-23.4, s * 8.0, 24.8), (-10, s * 8.0, 24.9), (10, s * 8.0, 24.9), (12.6, s * 7.6, 22.9)], 0.26, STL, mi, 5); [rod(B, (x, s * 8.0, 22.7), (x, s * 8.0, 24.9), 0.2, 4, STL, mi) for x in (-17, -10, -3, 4)]
    torus(B, (-4, 0, 23.2), 5.4, 0.45, 20, 5, ST, mi); lathe(B, [(5.2, 23.25), (0.001, 23.25)], 20, hx("#22262C"), mi, c=(-4, 0, 0)); lathe(B, [(2.6, 23.2), (2.4, 23.9), (1.3, 24.4), (1.2, 26.0), (1.7, 26.2), (0.001, 26.4)], 12, ST, mi, c=(-4, 0, 0))
    for s in (-1, 1): rail(B, [(-4, s * 0.6, 25.8), (-4, s * 2.6, 26.4), (-4, s * 2.95, 28.0), (-4, s * 2.95, 30.4)], 0.55, ST, mi, 6); turned(B, [(1.0, 0), (1.0, 0.5), (0.001, 0.7)], 8, YE, mi, T(-4, s * 3.1, 30.2) @ Rx(-s * pi / 2))
    q = Vector((0, 0, 1)).rotation_difference(Vector((0.62, 0, 0.78))).to_matrix().to_4x4(); grab(B, lambda: lathe(B, [(0.001, -6.4), (0.9, -6.4), (0.9, -5.0), (1.5, -4.8), (1.5, -3.4), (2.1, -2.8), (2.1, 2.0), (2.35, 2.2), (2.35, 3.0), (2.1, 3.2), (2.1, 7.2), (2.6, 7.6), (2.6, 9.0), (2.3, 9.0), (2.2, 8.0), (0.001, 7.9)], 16, lambda i, k: ST if k in (0, 1, 7) else (hx("#6FB6D8") if k == 14 else YE if k in (4, 11) else SC), mi), T(-4, 0, 30.2) @ q); grab(B, lambda: lathe(B, [(0.45, -3.6), (0.45, 0.4), (0.62, 0.6), (0.62, 1.4), (0.001, 1.4)], 7, ST, mi), T(-4, 0, 30.2) @ q @ T(-2.9, 0, 0))
    def sun():
        bx(B, (0, 0, 0), (12, 13, 0.6), STL, mi, bevel=0.12); [face(B, [(-5.6 + i * 2.8 + 0.12, -6.1 + j * 4.1 + 0.12, 0.34), (-5.6 + (i + 1) * 2.8 - 0.12, -6.1 + j * 4.1 + 0.12, 0.34), (-5.6 + (i + 1) * 2.8 - 0.12, -6.1 + (j + 1) * 4.1 - 0.12, 0.34), (-5.6 + i * 2.8 + 0.12, -6.1 + (j + 1) * 4.1 - 0.12, 0.34)], (0, 0, 1), hx("#2C4A7C") if (i + j) % 2 else hx("#38609A"), mi) for i in range(4) for j in range(3)]
    grab(B, sun, T(9.0, 0, 24.8) @ Rx(0.10)); [rod(B, (9 + a * 5, b * 5, 22.8), (9 + a * 5, b * 5, 24.7), 0.22, 4, ST, mi) for a in (-1, 1) for b in (-1, 1)]
    for x, y, c in ((-19.5, -3.4, hx("#8A9A6A")), (-19.8, 2.4, hx("#C8A060"))): grab(B, lambda: loft(B, [[(x_, math.cos(a) * r, 1.6 + math.sin(a) * r * 0.85) for a in [k * tau / 9 for k in range(9)]] for x_, r in ((-3.2, 0.9), (-2.8, 1.7), (0, 1.95), (2.8, 1.7), (3.2, 0.9))], c, can), T(x, y, 23.0) @ Rz(0.15 if y > 0 else -0.1)); [torus(B, (x + d, y, 24.6), 1.95, 0.14, 10, 3, ST, mi, axis=(1, 0, 0)) for d in (-1.4, 1.4)]
    lathe(B, [(0.7, 0), (0.7, 0.6), (0.35, 0.8), (0.35, 1.8)], 7, ST, mi, c=(11.0, 7.0, 22.6)); rail(B, [(11, 7, 24), (10.9, 7.1, 30), (10.6, 7.2, 38), (10.2, 7.4, 44.8)], 0.17, ST, mi, 4)
    # the back: a ladder, the spare wheel in a star cover
    for s in (-1, 1): rail(B, [(-26.3, 4.2 + s * 1.9, 6.0), (-26.9, 4.2 + s * 1.9, 7.0), (-26.9, 4.2 + s * 1.9, 22.8), (-26.0, 4.2 + s * 1.9, 24.6), (-24.0, 4.2 + s * 1.9, 24.9)], 0.24, STL, mi, 5)
    for k in range(6): rod(B, (-26.9, 2.3, 8.4 + k * 2.7), (-26.9, 6.1, 8.4 + k * 2.7), 0.2, 4, STL, mi)
    grab(B, lambda: (lathe(B, [(3.4, -0.6), (3.6, -0.2), (3.6, 0.9), (3.2, 1.3), (0.001, 1.45)], 18, lambda i, k: SKYD if k < 3 else SKY, pt), [face(B, [(0, 0, 1.66), (st[k][1] * 0.9, st[k][0] * 0.9, 1.52), (st[(k + 1) % 10][1] * 0.9, st[(k + 1) % 10][0] * 0.9, 1.52)], (0, 0, 1), YE, mi) for k in range(10)]), T(-25.9, -4.6, 12.0) @ Ry(-pi / 2))
    # the striped awning, its poles, guys and pegs
    G = [[Vector((-20.4 + 24.8 * i / 16, -9.9 - 14.1 * j / 4, 21.6 - 3.2 * j / 4 - 0.7 * math.sin(pi * j / 4) - 0.12 * (i % 2))) for j in range(5)] for i in range(17)]; cloth(B, G[::-1], lambda i, j: RD if (i // 2) % 2 == 0 else CR, can, 0.1, 0.4, 0.14); grab(B, lambda: lathe(B, [(0.001, -12.8), (0.9, -12.8), (0.9, 12.8), (0.001, 12.8)], 8, STL, mi), T(-8, -10.3, 21.9) @ Ry(pi / 2))
    for i in range(8):
        w = 24.8 / 8; x = -20.4 + (i + 0.5) * w; c = CR if i % 2 == 0 else RD
        for y, sg in ((-24.05, -1), (-23.9, 1)): face(B, [(x - w / 2, y, 18.4), (x - w / 2, y, 17.4), (x - w * 0.35, y, 16.8), (x, y, 16.5), (x + w * 0.35, y, 16.8), (x + w / 2, y, 17.4), (x + w / 2, y, 18.4)], (0, sg, 0), c if sg < 0 else shade(c, 0.6), mi)
    rod(B, (-20.6, -24, 18.5), (4.6, -24, 18.5), 0.26, 6, W1, can, True)
    for x, d in ((-20.0, -2.6), (4.0, 2.6)): lathe(B, [(0.7, -0.5), (0.36, 0), (0.36, 9), (0.5, 9.1), (0.5, 9.8), (0.32, 10), (0.32, 19.2)], 6, W1, can, c=(x, -24, 0)); rod(B, (x, -24, 18.6), (x + d, -29.6, 0.6), 0.12, 4, YE, mi); rod(B, (x + d * 1.02, -29.8, 1.2), (x + d * 0.9, -29.4, -0.4), 0.25, 5, ST, mi, True)
    # under it: a chart table with a star map, two folding stools, a small telescope on a tripod, a lamp
    tx, ty = -10.0, -18.0; bx(B, (tx, ty, 6.6), (9.6, 5.6, 0.5), W1, can, bevel=0.12); B.quad([(tx - 4.0, ty - 2.2, 6.9), (tx + 3.2, ty - 2.4, 6.9), (tx + 3.4, ty + 2.0, 6.9), (tx - 3.8, ty + 2.2, 6.9)], hx("#26406E"), mi)
    for i in range(9): p = Vector((tx - 3.2 + rnd.uniform(0, 5.8), ty - 1.8 + rnd.uniform(0, 3.4), 6.95)); s = rnd.uniform(0.12, 0.26); B.quad([p + Vector(v) * s for v in ((-1, 0, 0), (0, -1, 0), (1, 0, 0), (0, 1, 0))], hx("#FFF2C0"), mi)
    for s in (-1, 1): [rod(B, (tx + s * 4.0, ty + q * 2.4, 6.4), (tx + s * 4.0, ty - q * 2.4, 0.0), 0.28, 5, W1, can) for q in (-1, 1)]
    lathe(B, [(0.8, 0), (0.7, 0.3), (0.5, 1.6), (0.75, 1.7), (0.1, 2.3)], 7, lambda i, k: hx("#FFE6A0") if k == 1 else ST, mi, c=(tx + 4.0, ty + 1.8, 6.85))
    for x, y, c in ((-15.8, -21.4, SKY), (-4.2, -20.8, RD)):
        G = [[Vector((x - 1.7 + 3.4 * i / 3, y - 1.6 + 3.2 * j / 3, 3.6 - 0.45 * math.sin(pi * i / 3))) for j in range(4)] for i in range(4)]; cloth(B, G, lambda i, j: c, can, 0.3, 0.3, 0.14); [rod(B, (x + a * 1.7, y + b * 1.5, 3.7), (x - a * 1.7, y + b * 1.5, 0), 0.2, 4, W1, can) for a in (-1, 1) for b in (-1, 1)]
    c = Vector((1.0, -19.0, 8.0)); [rod(B, c, (c.x + math.cos(a) * 2.6, c.y + math.sin(a) * 2.6, 0), 0.24, 5, W1, can) for a in (0.4, 2.5, 4.6)]; grab(B, lambda: lathe(B, [(0.001, -3), (0.4, -3), (0.4, -1.8), (0.7, -1.6), (0.7, 2.6), (0.95, 2.8), (0.95, 3.8), (0.001, 3.7)], 10, lambda i, k: BRASS if k in (1, 2, 5) else SC, mi), T(*(c + Vector((0, 0, 0.5)))) @ Rz(-0.5) @ Rx(0.9))
    B.finish("lib_star_van_mo1", ao=0.26, top=0.20, bounce=0.12)


SST, SSTD, SSTL, MRB, MRBD, TCO, TCOD, BRZ, GLD = hx("#DDB986"), hx("#B8925F"), hx("#EBCFA2"), hx("#F2EADA"), hx("#CEC2AA"), hx("#B4623F"), hx("#7E3E28"), hx("#8C6A38"), hx("#E0B850")

exec("def tex_ashlar(" + _fo.split("\ndef tex_blocks(")[1].split("\n\n\n@model")[0].replace("g *= 0.52", "g *= 0.74").replace("g *= 0.78", "g *= 0.90"))      # the same courses with pale, tight joints

def tex_marble(name, seed, w=128, h=128):
    """cream marble: soft clouds, a few grey-gold veins"""
    def fn(x, y):
        u, v = x / w * tau, y / h * tau; P = Vector((math.cos(u) * 1.3, math.sin(u) * 1.3, math.cos(v) * 1.3 + seed)) + Vector((math.sin(v) * 1.3, 0, seed)); n1, n2 = noise.noise(P * 1.1), noise.noise(P * 3.2); vn = abs(noise.noise(P * 1.5 + Vector((n2 * 0.7, n1 * 0.7, 4)))); c = mixc((0.95, 0.925, 0.87), (0.86, 0.82, 0.74), 0.45 + 0.7 * n1 + 0.2 * n2)
        return mixc(c, (0.72, 0.66, 0.56), 0.75 * (1 - vn / 0.035)) if vn < 0.035 else c
    return image(name, w, h, fn)

def league_mats(B, nm):
    ash = B.mat(material(nm + "_ashlar", tex_ashlar(nm + "_ashlar", hx("#E0BD8C"), hx("#E0C090"), hx("#EBCFA2"), 71, 6, 4, 192, 192))); mar = B.mat(material(nm + "_marble", tex_marble(nm + "_marble", 73)))
    def win(x, y, w=96, h=192):                                                    # leaded glass: lozenges in sea greens, a gold sun above, a red border
        X, Y = x / w - 0.5, y / h; u, v = (x / 12 + y / 12) % 1, (x / 12 - y / 12) % 1; lead = min(u, 1 - u, v, 1 - v) < 0.09; t = hash1(math.floor(x / 12 + y / 12), math.floor(x / 12 - y / 12), 7); c = mixc((0.17, 0.42, 0.50), (0.52, 0.82, 0.84), t * 0.75 + 0.25 * Y)
        r = math.hypot(X * w, (Y - 0.74) * h)
        if r < 26: a = math.atan2((Y - 0.74) * h, X * w); c = (0.98, 0.78, 0.34) if r < 11 or (math.cos(a * 8) > 0 and r < 24) else (0.86, 0.36, 0.22); lead = 10 < r < 11.5
        if abs(X) > 0.42 or Y < 0.035: c = (0.70, 0.24, 0.18); lead = abs(abs(X) - 0.42) < 0.014
        g = 0.72 + 0.38 * Y; return (0.16, 0.14, 0.12) if lead else [k * g for k in c]
    return ash, mar, B.mat(material(nm + "_window", image(nm + "_window", 96, 192, win))), B.mat(material(nm + "_vc"))

def stone_faces(B, S, L, z0, z1, mi, scale=34.0, out=0.0, col=WHITE):
    f = face(B, [S.p(-L, out, z0), S.p(L, out, z0), S.p(L, out, z1), S.p(-L, out, z1)], S.n, col, mi, [((S.u0) / scale, z0 / scale), ((S.u0 + 2 * L) / scale, z0 / scale), ((S.u0 + 2 * L) / scale, z1 / scale), (S.u0 / scale, z1 / scale)]); return f

def baluster_run(B, a, b, n, h, col, mi):
    """a stone balustrade from a to b"""
    a, b = Vector(a), Vector(b); d = (b - a) / n
    for i in range(n): p = a + d * (i + 0.5); lathe(B, [(0.55, 0), (0.95, h * 0.28), (0.4, h * 0.72), (0.6, h)], 4, col, mi, c=(p.x, p.y, p.z))
    up = Vector((0, 0, 1)); w = d.normalized().cross(up) * 0.95
    for z0, z1 in ((-0.8, 0.0), (h, h + 1.1)): loft(B, [[tuple(p + w + up * z0), tuple(p + w + up * z1), tuple(p - w + up * z1), tuple(p - w + up * z0)] for p in (a, b)], col, mi)


@model
def lib_league_hall_mo1():
    """front at y 6 (the portal piece stands before x -25 .. 25), 196 x 104, the attic at 72 - 82"""
    nm = "mo1_lhall"; rnd = random.Random(SEEDMO + 18); B = Builder(); ash, mar, win, mi = league_mats(B, nm); W, D = 196.0, 104.0; YC = 58.0
    def go():
        band(B, W + 11, D + 11, [(0.0, 0), (0.0, 2.6), (-0.5, 3.2), (-1.8, 3.4), (-1.9, 5.2), (-2.6, 5.9), (-5.4, 6.2)], MRBD, mar, 5, 0.12, 18.0)
        for k in range(4):
            S = Side(k, W, D); L = S.L; stone_faces(B, S, L, 6, 52, ash); stone_faces(B, S, L, 52, 70, ash)
            # the entablature: an architrave, the painted terracotta frieze with gold suns, dentils, a deep cornice
        band(B, W, D, [(0.0, 55.4), (1.6, 55.6), (1.6, 57.2), (2.0, 57.4), (2.0, 58.8), (1.4, 59.2), (1.4, 59.4)], MRB, mar, 4, 0, 18.0); band(B, W, D, [(1.3, 59.3), (1.3, 65.0)], TCO, mi, 2); band(B, W, D, [(1.3, 65.0), (2.2, 65.2), (2.2, 66.2), (1.6, 66.4), (1.6, 67.6), (4.0, 68.4), (5.2, 69.6), (5.4, 71.2), (4.6, 71.6), (-6, 71.9)], MRB, mar, 2, 0, 18.0)
        for k in range(4):
            S = Side(k, W, D); L = S.L; n = int(2 * L // 9)
            for i in range(n):
                u = -L + (i + 0.5) * 2 * L / n
                if k != 2:
                    if k == 0 and abs(u) < 25: continue
                    for r, c, o in ((1.9, GLD, 0.35),): grab(B, lambda: lathe(B, [(r, 0), (0.001, 0.3)], 8, c, mi), Matrix.Translation(S.p(u, 1.3 + o - 0.35, 62.2)) @ Vector((0, 0, 1)).rotation_difference(S.n).to_matrix().to_4x4())
                S.box(B, u, 2.6, 67.0, 3.4, 2.4, 1.5, MRBD, mar, 0)
    grab(B, go, T(0, YC, 0)); S = Side(0, W, D); M0 = T(0, YC, 0)
    def column(x, y0=6.0, side=None):                                              # an engaged, fluted marble column: base, shaft, leafy capital
        def c(): lathe(B, [(3.7, 6.0), (3.7, 7.6), (3.2, 8.6), (2.65, 9.6), (2.75, 28), (2.3, 49.4), (2.6, 50.4), (3.9, 53.6), (3.9, 55.4)], 12, lambda i, k: gr(1.0 if i % 2 else 0.86) if k in (3, 4) else (hx("#E8D2A0") if k in (5, 6) else WHITE), mar, uvu=1.2, uvv=0.03)
        grab(B, c, Matrix.Translation((x, y0 - 0.6, 0)) if side is None else side)
    for x in (-94, -74, -54, -34, 34, 54, 74, 94): column(x); bx(B, (x, 5.4, 5.6), (8.4, 6.4, 3.4), MRBD, mar, bevel=0)
    for a in (-84, -64, -44, 44, 64, 84):                                          # tall leaded windows under a hood, a carved apron below each
        arch(B, T(a, 6.0, 13.5), 11.4, 38.0, 1.6, 1.7, lambda i: gr(1.0 if i % 2 else 0.88), mar, WHITE, win, 9); [bx(B, (a, 4.8, z), (13.4, 2.6, 1.4), MRB, mar, bevel=0.3) for z in (13.0,)]; bx(B, (a, 5.6, 9.8), (10.4, 1.0, 4.4), SSTL, ash, bevel=0.25)
        turned(B, [(1.7, 0), (1.4, 0.5), (0.001, 0.7)], 8, GLD, mi, T(a, 5.1, 9.8) @ Rx(pi / 2)); block(B, (a, 4.6, 52.7), (3.4, 3.0, 4.6), WHITE, mar, rnd, bevel=0.4, jit=0.05)
        for z in (24.0, 34.0): bx(B, (a, 5.6, z), (11.2, 0.5, 0.6), BRZ, mi, bevel=0)
        bx(B, (a, 5.6, 28), (0.6, 0.5, 28), BRZ, mi, bevel=0)
    for s in (-1, 1):                                                              # the sides: three windows between pilasters, a corner pier with a niche
        k = 1 if s > 0 else 3; Q = Side(k, W, D); tm = lambda u, z: M0 @ Matrix.Translation(Q.p(u, 0, z)) @ Rz(pi / 2 * s)
        for u in (-30, -10, 10, 30): arch(B, tm(u, 16), 9.0, 32.0, 1.4, 1.4, lambda i: gr(1.0 if i % 2 else 0.88), mar, WHITE, win, 7)
        for u in (-40, -20, 0, 20, 40):
            for z0, z1, w, o in ((6, 10, 6.2, 1.9), (10, 52, 4.8, 1.2), (52, 55.6, 6.2, 1.9)): grab(B, lambda: Q.box(B, u, o / 2, (z0 + z1) / 2, w, o, z1 - z0, WHITE, mar, 0.3 if z1 - z0 < 5 else 0), M0)
        for y in (10.0, 106.0):
            def pier(): bx(B, (0, 0, 24), (10.4, 14.5, 36.4), WHITE, ash, bevel=0.5); bx(B, (0, 0, 7.0), (11.6, 16, 3.4), MRBD, mar, bevel=0.5); bx(B, (0, 0, 43.2), (11.6, 15.6, 2.2), MRB, mar, bevel=0.4); lathe(B, [(6.4, 44.2), (5.0, 46), (4.2, 50), (1.6, 53), (1.2, 54.4), (1.8, 55.6), (0.001, 57.0)], 8, SSTL, mar)
            grab(B, pier, T(s * 98.6, y, 0))
    # behind the portal: a plain sunk wall; the roof: flags, the attic with a balustrade, stepped pedestals and gilded urns
    bx(B, (0, 6.6, 38), (50, 1.2, 64), SSTD, ash, bevel=0); f = B.quad([(-98, 8, 71.9), (98, 8, 71.9), (98, 108, 71.9), (-98, 108, 71.9)], gr(0.95), ash, [(0, 0), (5.6, 0), (5.6, 2.8), (0, 2.8)])
    def attic():
        for k in range(4): stone_faces(B, Side(k, 156, 82), Side(k, 156, 82).L, 71.8, 78.6, ash, 34)
        band(B, 156, 82, [(0, 78.2), (1.0, 78.8), (1.6, 79.6), (1.6, 80.6), (0.8, 81.0), (-3, 81.2)], MRB, mar, 4, 0, 18); B.quad([(-76, -39, 81.15), (76, -39, 81.15), (76, 39, 81.15), (-76, 39, 81.15)], WHITE, ash, [(0, 0), (4.4, 0), (4.4, 2.3), (0, 2.3)])
    grab(B, attic, T(0, 62, 0)); xs = (-97, -74, -51, -28, 28, 51, 74, 97)
    for x in xs: bx(B, (x, 4.8, 74.0), (4.6, 4.6, 4.6), MRB, mar, bevel=0.35); lathe(B, [(1.6, 76.2), (0.8, 77.0), (1.0, 77.6), (2.3, 79.2), (2.2, 80.4), (1.2, 80.9), (1.5, 81.4), (0.6, 82.6), (0.001, 83.3)], 8, lambda i, k: GLD if k in (3, 4, 7) else MRB, mi, c=(x, 4.8, 0))
    for a, b in zip(xs, xs[1:]):
        if b - a < 40: baluster_run(B, (a + 2.4, 4.8, 72.4), (b - 2.4, 4.8, 72.4), 7, 2.9, MRB, mi)
    B.finish("lib_league_hall_mo1", ao=0.26, top=0.18, bounce=0.12)


@model
def lib_league_tower_mo1():
    """30 u square at the foot, setbacks at 66 and 99, the lantern room 102 - 116, the finial to 141"""
    nm = "mo1_ltower"; rnd = random.Random(SEEDMO + 19); B = Builder(); ash, mar, win, mi = league_mats(B, nm); sl = B.mat(material(nm + "_slate", tex_slate(nm + "_slate", hx("#5A6E78"), hx("#44545E"), 9, 6, 8, 96, 96)))
    band(B, 30, 30, [(0.0, 0), (0.0, 3.4), (-0.6, 4.2), (-0.6, 5.4), (-1.2, 6.0), (-2.2, 6.4)], MRBD, mar, 4, 0.1, 18)
    for w, z0, z1 in ((26, 6, 64.6), (22, 69, 97.6)):
        for k in range(4): S = Side(k, w, w); stone_faces(B, S, S.L, z0, (z0 + z1) / 2, ash, 30); stone_faces(B, S, S.L, (z0 + z1) / 2, z1, ash, 30)
        for sx in (-1, 1):                                                        # long and short quoins up every corner
            for sy in (-1, 1):
                z = z0 + 0.2; i = 0
                while z + 5 < z1: lx, ly = (4.6, 3.0) if i % 2 else (3.0, 4.6); bx(B, (sx * (w / 2 + 0.35 - lx / 2), sy * (w / 2 + 0.35 - ly / 2), z + 2.4), (lx, ly, 4.7), gr(rnd.uniform(0.86, 1.0)), mar, bevel=0); z += 4.95; i += 1
    for w, z in ((26, 62.6), (22, 95.6)):                                          # corbel tables, cornices, a balustraded gallery at each setback
        band(B, w, w, [(0, z), (0.6, z + 0.3), (0.6, z + 1.2), (1.4, z + 2.4), (1.6, z + 4.6), (1.0, z + 5.2), (-3, z + 5.4)], MRB, mar, 2, 0, 18)
        for k in range(4):
            S = Side(k, w, w); n = 7
            for i in range(n): S.box(B, -S.L + (i + 0.5) * w / n, 0.8, z + 1.0, 1.7, 1.5, 1.6, MRBD, mar, 0)
            q = w / 2 + 0.2; a, b = S.t * -q + S.n * q, S.t * q + S.n * q; up = Vector((0, 0, z + 6.2)); baluster_run(B, a + up, b + up, 6, 2.3, MRB, mi); lathe(B, [(1.4, 0), (1.4, 3.8), (1.7, 4.0), (1.0, 4.8), (0.9, 5.4), (0.001, 6.6)], 6, lambda i, k: GLD if k > 3 else MRB, mi, c=(a.x, a.y, z + 5.2))
    for k in range(4):
        R4 = Rz(k * pi / 2)
        for z in ((20.0, 41.0) if k else ()): arch(B, R4 @ T(0, -13, z), 4.6, 14.0, 1.2, 1.1, lambda i: gr(1.0 if i % 2 else 0.88), mar, WHITE, win, 6); grab(B, lambda: bx(B, (0, -13.9, z - 0.5), (7.4, 2.0, 1.1), MRB, mar, bevel=0.25), R4)
        arch(B, R4 @ T(0, -11, 74.5), 7.0, 18.0, 1.3, 1.2, lambda i: gr(1.0 if i % 2 else 0.88), mar, WHITE, win, 7); grab(B, lambda: bx(B, (0, -11.9, 74.0), (10.0, 2.2, 1.2), MRB, mar, bevel=0.25), R4)
        # the lantern room: arched lights glowing between bronze columns
        arch(B, R4 @ T(0, -8.8, 102.6), 11.0, 12.0, 1.6, 0.9, BRZ, mi, hx("#FFE9B0"), win, 8); [grab(B, lambda: lathe(B, [(1.2, 101), (1.2, 102.2), (0.75, 102.8), (0.7, 112.6), (1.2, 113.6), (1.3, 114.8)], 8, lambda i, q: GLD if q in (1, 3) else BRZ, mi, c=(x, -9.3, 0)), R4) for x in (-7.6, 7.6)]
    for k in range(4): stone_faces(B, Side(k, 17.6, 17.6), 8.8, 101, 115.2, mar, 30)
    band(B, 19, 19, [(0, 114.4), (0.6, 114.8), (2.0, 116.0), (2.2, 117.2), (1.4, 117.8), (-1.5, 118)], MRB, mar, 2, 0, 18)
    # the roof: a swept square cap of slates with bronze hips, little gables, a gilded finial
    P = [(10.9, 117.6), (8.0, 121.2), (5.3, 125.2), (2.9, 129.6), (1.0, 133.4)]; K = pi / 4
    for f in lathe(B, [(r * math.sqrt(2), z) for r, z in P], 4, WHITE, sl, a0=K, a1=K + tau, smooth=False):
        f.normal_update(); t = Vector((0, 0, 1)).cross(f.normal).normalized()
        for l in f.loops: l[B.uv].uv = (l.vert.co.dot(t) / 14 + 0.5, l.vert.co.z / 10)
    for k in range(4): a = K + k * tau / 4; rail(B, [pol(a, r * math.sqrt(2) + 0.1, z + 0.1) for r, z in P], 0.45, BRZ, mi, 5)
    for k in range(4): grab(B, lambda: (prism(B, [(-2.4, 117.6), (2.4, 117.6), (2.4, 120.6), (0, 123.6), (-2.4, 120.6)], -10.9, -8.0, 0.2, MRB, mar), turned(B, [(1.2, 0), (0.9, 0.4), (0.001, 0.5)], 10, GLD, mi, T(0, -10.9, 120.2) @ Rx(pi / 2))), Rz(k * pi / 2))
    lathe(B, [(1.4, 132.8), (1.8, 133.6), (0.7, 134.4), (0.6, 135.2), (1.5, 136.4), (1.4, 137.2), (0.5, 137.8), (0.3, 139.2), (0.001, 141.0)], 10, GLD, mi)
    # the banner on the front: a bronze pole on brackets, a long red cloth with a gold edge, a fringe and the sun
    for s in (-1, 1): rail(B, [(s * 6.2, -12.8, 61.6), (s * 6.2, -14.0, 62.4), (s * 6.2, -14.5, 63.2)], 0.35, BRZ, mi, 5)
    rod(B, (-7.4, -14.4, 63.4), (7.4, -14.4, 63.4), 0.45, 7, BRZ, mi); [B.blob((s * 7.5, -14.4, 63.2), (0.5, 0.5, 0.5), 1, 1, GLD, mi, None, amp=0, flat_bottom=False) for s in (-1, 1)]; RD = hx("#B4342E")
    G = [[Vector((-5.9 + 11.8 * i / 8, -14.1 - 0.35 * math.sin(i * 1.5 + j * 0.45) * min(1, j / 3) , 63.2 - 33.4 * j / 9 - (2.4 * (1 - abs(i - 4) / 4) if j == 9 else 0))) for j in range(10)] for i in range(9)]; cloth(B, G, lambda i, j: GLD if i in (0, 7) or j in (0, 8) else shade(RD, 1.0 + 0.10 * math.sin(i * 1.5)), mi, 0.1, 0.1, 0.12)
    turned(B, [(3.6, 0), (3.6, 0.4), (2.6, 0.6), (2.5, 0.3), (0.001, 0.7)], 16, lambda i, k: GLD if k != 3 else hx("#F4D27A"), mi, T(0, -14.45, 48.5) @ Rx(pi / 2)); [face(B, [(math.cos(a - 0.14) * 3.9, -14.7, 48.5 + math.sin(a - 0.14) * 3.9), (math.cos(a + 0.14) * 3.9, -14.7, 48.5 + math.sin(a + 0.14) * 3.9), (math.cos(a) * 5.2, -14.7, 48.5 + math.sin(a) * 5.2)], (0, -1, 0), GLD, mi) for a in [k * tau / 12 for k in range(12)]]
    arch(B, T(0, -13, 8.5), 6.0, 16.0, 1.4, 1.2, lambda i: gr(1.0 if i % 2 else 0.88), mar, WHITE, win, 7)
    B.finish("lib_league_tower_mo1", ao=0.26, top=0.18, bounce=0.12)


BOUNDS.update({"lib_league_portal_mo1": ((-32.8, -4.9, -0.08), (32.8, 8.0, 103.0)), "lib_league_stair_mo1": ((-49, -27, 0), (49, 1, 27.7)), "lib_league_dome_mo1": ((-44, -44, 0), (44, 44, 94.91))})

def sunface(B, M, R, mi, n=16):
    """a gilded sun: a dished boss, long and short rays"""
    grab(B, lambda: (lathe(B, [(R * 0.52, 0), (R * 0.52, R * 0.08), (R * 0.40, R * 0.12), (R * 0.36, R * 0.07), (0.001, R * 0.20)], 16, lambda i, k: GLD if k != 3 else hx("#F6D888"), mi),
                     [[face(B, [pol(k * tau / n + s * 0.13, R * 0.54, 0.02), pol(k * tau / n, R * (1.0 if k % 2 == 0 else 0.80), 0.05), pol(k * tau / n, R * 0.54, R * 0.10)], (0, 0, 1), GLD if s > 0 else shade(GLD, 0.8), mi) for s in (-1, 1)] for k in range(n)]), M)

@model
def lib_league_portal_mo1():
    """the opening stays x -14 .. 14, z 0 .. 36 (the door panel stands at y 6)"""
    nm = "mo1_lportal"; rnd = random.Random(SEEDMO + 20); B = Builder(); ash, mar, win, mi = league_mats(B, nm); FX = lambda x, y, z: T(x, y, z) @ Rx(pi / 2)
    uvq = lambda pts, col=WHITE, m=ash, want=(0, -1, 0): face(B, pts, want, col, m, [(p[0] / 34, p[2] / 34) for p in pts])
    for s in (-1, 1): uvq([(s * 14, -1, 0), (s * 25, -1, 0), (s * 25, -1, 84), (s * 14, -1, 84)]); face(B, [(s * 25, -1, 0), (s * 25, 8, 0), (s * 25, 8, 84), (s * 25, -1, 84)], (s, 0, 0), WHITE, ash, [(0, 0), (0.27, 0), (0.27, 2.5), (0, 2.5)]); face(B, [(s * 14, -1, 0), (s * 14, 7.4, 0), (s * 14, 7.4, 36), (s * 14, -1, 36)], (-s, 0, 0), BRZ, mi); rbeam(B, (s * 13.6, 3.0, 18), (1.0, 5.6, 36), 0.2, shade(BRZ, 0.8), mi, "z"); [turned(B, [(0.55, 0), (0.001, 0.35)], 6, GLD, mi, T(s * 13.1, 1.0, 4 + i * 5.6) @ Ry(-s * pi / 2)) for i in range(6)]
    uvq([(-14, -1, 36), (14, -1, 36), (14, -1, 84), (-14, -1, 84)]); face(B, [(-14, 7.4, 0), (14, 7.4, 0), (14, 7.4, 36), (-14, 7.4, 36)], (0, -1, 0), hx("#241C18"), mi); face(B, [(-14, -1, 36), (14, -1, 36), (14, 7.4, 36), (-14, 7.4, 36)], (0, 0, -1), BRZ, mi); rbeam(B, (0, 3.0, 35.6), (28, 5.6, 1.0), 0.2, shade(BRZ, 0.8), mi)
    block(B, (0, 2.8, 0.28), (28.4, 9.4, 0.64), WHITE, mar, rnd, bevel=0.2, jit=0.0, chip=0); face(B, [(-25, 8, 84), (25, 8, 84), (25, 8, 0), (-25, 8, 0)], (0, 1, 0), SSTD, ash)
    # paired fluted columns on a shared pedestal, each side
    for s in (-1, 1):
        for z0, z1, w, d in ((0, 4.6, 12.4, 6.6), (4.6, 5.6, 11.4, 5.8), (0, 1.4, 13.2, 7.4)): bx(B, (s * 19.7, -1.4, (z0 + z1) / 2), (w, d, z1 - z0), MRBD, mar, bevel=0.3)
        for x in (17.0, 22.6): grab(B, lambda: lathe(B, [(2.5, 5.6), (2.5, 6.6), (2.05, 7.2), (2.2, 7.7), (1.75, 8.4), (1.8, 20), (1.55, 40.4), (1.8, 40.9), (1.7, 41.4), (2.5, 44.4), (2.5, 45.4)], 12, lambda i, k: gr(1.0 if i % 2 else 0.84) if k in (4, 5) else (GLD if k in (6,) else hx("#EAD8AC") if k in (7, 8) else WHITE), mar, uvu=1, uvv=0.03), T(s * x, -2.2, 0))
    # the tympanum over the door: a low arch of voussoirs round a sunburst of leaded glass
    K = 14; el = lambda a, q: (-math.cos(a) * (13.6 + q), 36.4 + math.sin(a) * (8.6 + q))
    face(B, [(el(pi * k / K, 0)[0], -1.25, el(pi * k / K, 0)[1]) for k in range(K + 1)], (0, -1, 0), hx("#2E6E7C"), mi)
    for k in range(9): a = pi * (k + 0.5) / 9; p, q0, q1 = el(a, -0.6), el(a - 0.13, -6.6), el(a + 0.13, -6.6); face(B, [(q0[0] * 0.9, -1.4, q0[1]), (el(a - 0.10, -0.8)[0], -1.4, el(a - 0.10, -0.8)[1]), (el(a + 0.10, -0.8)[0], -1.4, el(a + 0.10, -0.8)[1]), (q1[0] * 0.9, -1.4, q1[1])], (0, -1, 0), (hx("#E8B04A"), hx("#6FBCC4"), hx("#C8583A"))[k % 3], mi)
    grab(B, lambda: lathe(B, [(3.2, 0), (2.6, 0.7), (0.001, 1.0)], 14, GLD, mi, a0=0, a1=pi), T(0, -1.4, 36.6) @ Rx(pi / 2))
    for k in range(K):
        a0, a1 = pi * k / K + 0.012, pi * (k + 1) / K - 0.012; I0, I1, O0, O1 = el(a0, 0), el(a1, 0), el(a0, 2.3), el(a1, 2.3); c = GLD if k % 2 else BRZ
        f = [(I0[0], -2.6, I0[1]), (I1[0], -2.6, I1[1]), (O1[0], -2.6, O1[1]), (O0[0], -2.6, O0[1])]; face(B, f, (0, -1, 0), c, mi); mid = Vector((O0[0] + O1[0], 0, O0[1] + O1[1] - 72.8))
        for p, q, w in ((f[0], f[1], -mid), (f[2], f[3], mid)): face(B, [p, q, (q[0], -1.0, q[2]), (p[0], -1.0, p[2])], w, shade(c, 0.6), mi)
    rbeam(B, (0, -1.8, 36.4), (27.8, 1.8, 1.4), 0.3, MRB, mar); block(B, (0, -2.4, 47.0), (3.6, 3.2, 5.0), WHITE, mar, rnd, bevel=0.4, jit=0.04)
    def course(z, prof, col, m): fs = loft(B, [[(x + (o if x > 0 else -o), -1 - o, z + h) for o, h in prof] + [(x, 0.5, z + prof[-1][1]), (x, 0.5, z + prof[0][1])] for x in (-25, 25)], col, m); return fs      # a moulding across the front, returned at its ends
    course(45.2, [(2.2, 0), (2.2, 1.6), (2.7, 1.8), (2.7, 3.2)], WHITE, mar); course(48.4, [(2.1, 0), (2.1, 3.2)], TCO, mi); course(51.6, [(2.6, 0), (3.2, 0.7), (3.8, 1.6), (3.9, 2.6), (3.4, 3.0)], WHITE, mar)
    for i in range(9): grab(B, lambda: lathe(B, [(1.15, 0), (0.8, 0.3), (0.001, 0.4)], 8, GLD, mi), FX(-23 + i * 5.75, -3.1, 50.0))
    # the upper storey: the rose window in a deep marble ring, a pilaster and a small banner on each side
    grab(B, lambda: (lathe(B, [(12.4, 0), (12.4, 1.4), (11.4, 2.0), (10.4, 1.7), (9.9, 0.4)], 28, lambda i, k: gr(1.0 if (i // 2) % 2 else 0.90), mar, uvu=8, uvv=0.05), lathe(B, [(9.95, 0.35), (0.001, 0.35)], 28, hx("#245C6A"), mi)), FX(0, -1, 69.0))
    for k in range(12):
        a = k * tau / 12; P = lambda aa, r, o=1.5: Vector((math.cos(aa) * r, -o, 69.0 + math.sin(aa) * r)); w = 0.21; pts = [P(a, 3.6), P(a - w * 0.8, 5.6), P(a - w * 0.86, 7.8), P(a - w * 0.4, 9.1), P(a + w * 0.4, 9.1), P(a + w * 0.86, 7.8), P(a + w * 0.8, 5.6)]; face(B, pts, (0, -1, 0), (hx("#6FC2C8"), hx("#E8B04A"), hx("#C8583A"))[k % 3], mi); rod(B, P(a + pi / 12, 3.4), P(a + pi / 12, 9.8), 0.26, 4, BRZ, mi)
    torus(B, (0, -1.6, 69), 3.3, 0.32, 16, 4, BRZ, mi, axis=(0, 1, 0)); sunface(B, FX(0, -1.6, 69), 3.6, mi, 12)
    for s in (-1, 1):
        for z0, z1, w, o in ((54.6, 57.4, 5.4, 1.5), (57.4, 80.0, 4.2, 0.9), (80.0, 83.0, 5.4, 1.5)): bx(B, (s * 22.2, -1 - o / 2, (z0 + z1) / 2), (w, o, z1 - z0), WHITE, mar, bevel=0.2)
        sunface(B, FX(s * 22.2, -2.0, 70), 1.7, mi, 8)
    # the cornice with dentils, a pediment with a raking moulding and the league's sun, gilded finials
    course(83.0, [(0.6, 0), (0.6, 1.2), (1.6, 1.4), (1.6, 2.8), (3.2, 3.4), (3.7, 4.4), (3.7, 5.4), (3.0, 5.8)], WHITE, mar)
    for i in range(14): bx(B, (-24.4 + i * 3.754, -3.1, 85.0), (1.9, 1.3, 1.6), MRBD, mar, bevel=0)
    face(B, [(-25, -1.2, 88.6), (25, -1.2, 88.6), (0, -1.2, 99.6)], (0, -1, 0), WHITE, ash, [(0, 0), (1.5, 0), (0.75, 0.33)]); face(B, [(-25, 6, 88.6), (25, 6, 88.6), (0, 6, 99.6)], (0, 1, 0), WHITE, ash, [(0, 0), (1.5, 0), (0.75, 0.33)])
    for s in (-1, 1): loft(B, [[(s * x, -1 - o, z + h) for o, h in ((-0.6, -1.4), (1.4, -1.2), (2.6, -0.2), (2.9, 1.0), (2.2, 1.5), (-7, 1.5), (-7, -1.4))] for x, z in ((28.4, 88.4), (0, 100.2))], WHITE, mar)
    sunface(B, FX(0, -1.4, 92.6), 3.6, mi, 14); lathe(B, [(2.6, 100.8), (2.2, 101.2), (1.4, 101.5), (1.7, 102.0), (0.9, 102.6), (0.001, 103.0)], 8, GLD, mi, c=(0, 1.0, 0))
    for s in (-1, 1):
        lathe(B, [(2.0, 0), (1.2, 0.8), (1.6, 1.6), (2.2, 3.0), (1.4, 3.8), (0.5, 5.0), (0.001, 6.0)], 8, GLD, mi, c=(s * 26.2, 0.5, 89.6))
        # a great lantern on a scrolled bracket
        rail(B, [(s * 25.0, -1.4, 24.0), (s * 26.4, -1.8, 23.4), (s * 28.6, -2.2, 25.0), (s * 30.0, -2.2, 27.2)], 0.55, BRZ, mi, 6); rail(B, [(s * 25.0, -1.4, 33.0), (s * 26.0, -1.8, 30.0), (s * 27.6, -2.2, 27.6)], 0.4, BRZ, mi, 5)
        lathe(B, [(0.001, 26.6), (1.4, 26.8), (2.3, 27.8), (2.1, 28.2), (2.6, 33.0), (2.75, 33.4), (2.2, 34.4), (0.8, 35.6), (0.5, 36.4), (0.001, 37.0)], 8, lambda i, k: hx("#FFEBB4") if k == 3 else (GLD if k in (2, 4) else BRZ), mi, c=(s * 30.0, -2.2, 0), smooth=False)
    B.finish("lib_league_portal_mo1", ao=0.24, top=0.18, bounce=0.13)


@model
def lib_league_stair_mo1():
    """six steps of 4 u, 2 u each, 80 u wide, up to 12 at y 0 (walked on: kept exactly)"""
    nm = "mo1_lstair"; rnd = random.Random(SEEDMO + 21); B = Builder(); ash, mar, win, mi = league_mats(B, nm); W = 80.0
    for k in range(6):
        y, z = -24 + k * 4.0, (k + 1) * 2.0; n = 9
        for i in range(n): w = W / n; block(B, (-W / 2 + (i + 0.5) * w, y + 2.1, z - 0.45), (w - 0.08, 4.5, 0.9), gr(rnd.uniform(0.90, 1.05)), mar, rnd, bevel=0.2, jit=0.0, chip=0.0)
        f = face(B, [(-40, y + 0.25, z - 2), (40, y + 0.25, z - 2), (40, y + 0.25, z - 0.8), (-40, y + 0.25, z - 0.8)], (0, -1, 0), (TCO if k % 2 == 0 else MRBD), mi)
        for i in range(20 if k % 2 == 0 else 0): x = -38 + i * 4; face(B, [(x - 0.7, y + 0.1, z - 1.4), (x, y + 0.1, z - 1.85), (x + 0.7, y + 0.1, z - 1.4), (x, y + 0.1, z - 0.95)], (0, -1, 0), GLD, mi)
    for s in (-1, 1):                                                              # cheek walls: ashlar, a marble base and coping, a sunk panel with a sun
        x = s * 44.0; k = x - 4, x + 4
        for a, b, w in (((k[0], -25, 0), (k[1], -25, 0), (0, -1, 0)), ((k[0], -25, 0), (k[0], 1, 0), (-1, 0, 0)), ((k[1], -25, 0), (k[1], 1, 0), (1, 0, 0)), ((k[0], 1, 0), (k[1], 1, 0), (0, 1, 0))): L = (Vector(b) - Vector(a)).length / 34; face(B, [a, b, (b[0], b[1], 14.6), (a[0], a[1], 14.6)], w, WHITE, ash, [(0, 0), (L, 0), (L, 0.43), (0, 0.43)])
        bx(B, (x, -12, 1.2), (9.6, 27.2, 2.4), MRBD, mar, bevel=0.4); bx(B, (x, -8.6, 15.2), (9.8, 20.0, 1.7), MRB, mar, bevel=0.45, segs=2)
        for i in range(2): bx(B, (x + s * 4.1, -5.5 - i * 9.0, 8.4), (0.5, 6.6, 8.4), MRB, mar, bevel=0.15); sunface(B, T(x + s * 4.4, -5.5 - i * 9.0, 8.4) @ Ry(s * pi / 2), 2.6, mi, 12)
        # the plinth and the fire bowl on three lion feet (the flame is the game's own)
        bx(B, (x, -22, 8.6), (9.4, 8.6, 14.0), WHITE, ash, bevel=0.3); bx(B, (x, -22, 16.6), (10.0, 9.4, 2.2), MRB, mar, bevel=0.5, segs=2); bx(B, (x, -22, 18.6), (7.6, 7.0, 2.0), MRB, mar, bevel=0.4); sunface(B, T(x, -26.4, 9.2) @ Rx(pi / 2), 3.0, mi, 14)
        lathe(B, [(1.7, 19.6), (1.0, 20.6), (0.9, 21.6), (1.5, 22.2), (1.3, 22.8), (3.2, 23.6), (4.6, 25.4), (4.9, 26.8), (5.0, 27.4), (4.6, 27.7), (4.2, 27.2), (3.4, 26.6), (0.001, 26.4)], 16, lambda i, k: GLD if k in (3, 7, 8) else (hx("#3A2418") if k > 9 else (BRZ if i % 2 or k != 5 else shade(BRZ, 1.25))), mi, c=(x, -22, 0))
        for j in range(3): a = j * tau / 3 - pi / 2; rail(B, [Vector((x, -22, 0)) + pol(a, r, z) for r, z in ((3.2, 19.8), (3.4, 20.6), (2.2, 21.8), (2.6, 23.4))], 0.45, BRZ, mi, 5)
        for j in range(11): a = j * 2.4; r = 0.9 + 0.23 * j; B.blob((x + math.cos(a) * r, -22 + math.sin(a) * r, 26.4), (0.85, 0.8, 0.6), 0, 1, (hx("#FFC05A"), hx("#E8742C"), hx("#4A2A1C"))[j % 3], mi, rnd, amp=0.3)
    B.finish("lib_league_stair_mo1", ao=0.22, top=0.20, bounce=0.13)


@model
def lib_league_dome_mo1():
    nm = "mo1_ldome"; rnd = random.Random(SEEDMO + 22); B = Builder(); ash, mar, win, mi = league_mats(B, nm); R = 40.0; SG = 32
    lathe(B, [(44, 0), (44, 1.8), (43.2, 2.6), (42.4, 3.0), (39, 3.0)], SG, WHITE, mar, uvu=16, uvv=0.05); lathe(B, [(R, 2.6), (R, 19.6)], SG, WHITE, ash, uvu=8, uvv=1 / 34)
    for k in range(16):                                                            # sixteen lights between slim columns
        M = Rz(k * tau / 16); arch(B, M @ T(0, -R - 0.05, 4.4), 6.4, 12.4, 1.1, 1.0, lambda i: gr(1.0 if i % 2 else 0.88), mar, WHITE, win, 6)
        grab(B, lambda: lathe(B, [(1.7, 3.0), (1.7, 3.8), (1.2, 4.4), (1.05, 15.6), (1.3, 16.0), (1.8, 17.8), (1.8, 19.0)], 8, lambda i, q: GLD if q == 3 else WHITE, mar, c=(0, -R - 2.2, 0), uvu=1, uvv=0.04), Rz((k + 0.5) * tau / 16))
    lathe(B, [(R + 1.5, 18.6), (R + 2.8, 19.0), (R + 3.0, 20.0), (R + 4.0, 20.6), (R + 4.0, 21.6), (R + 3.2, 22.0), (R - 1, 22.2)], SG, WHITE, mar, uvu=16, uvv=0.05); lathe(B, [(R + 0.9, 22.0), (R + 0.9, 23.6), (R + 0.2, 24.0)], SG, lambda i, k: GLD if k == 0 and i % 2 else BRZ, mi)
    for k in range(16): p = pol((k + 0.5) * tau / 16 - pi / 2, R + 2.6, 22.0); lathe(B, [(1.0, 0), (0.7, 0.5), (1.1, 1.4), (0.5, 2.2), (0.001, 3.4)], 6, GLD, mi, c=tuple(p))
    N = 7; pr = lambda t: (max(8.2, R * math.cos(t * pi / 2) ** 0.92), 23.4 + 32.6 * math.sin(t * pi / 2)); PN = [pr(j / N * 0.90) for j in range(N + 1)]      # the glass: panes in sea greens, paler to the top, gilt suns in a ring
    A, C = hx("#2F7C8A"), hx("#93D6D8"); lathe(B, PN, SG, lambda i, k: tuple(mixc(A, C, 0.10 + 0.75 * k / N + 0.22 * (hash1(i, k, 5) - 0.5) + (0.10 if (i + k) % 2 else 0))) + (1,) if k != 2 else ((0.93, 0.76, 0.36, 1) if i % 4 in (1, 2) else tuple(mixc(A, C, 0.3)) + (1,)), mi)
    for j in range(1, N): torus(B, (0, 0, PN[j][1]), PN[j][0] + 0.15, 0.42 if j % 2 else 0.6, SG, 4, BRZ, mi)
    for k in range(16): a = k * tau / 16; rail(B, [pol(a, r + 0.25, z) for r, z in PN], 0.75 if k % 2 == 0 else 0.42, BRZ if k % 2 else GLD, mi, 5)
    zt = PN[-1][1]; lathe(B, [(9.6, zt - 0.8), (10.2, zt + 0.2), (10.2, zt + 1.4), (9.2, zt + 2.0), (6.6, zt + 2.0)], 16, MRB, mar, uvu=6, uvv=0.05); lathe(B, [(5.6, zt + 1.8), (5.6, zt + 12.4)], 16, hx("#FFE9B4"), mi)
    for k in range(8): a = k * tau / 8; p = pol(a, 6.6, 0); lathe(B, [(1.0, zt + 2), (0.7, zt + 2.8), (0.65, zt + 9.8), (1.1, zt + 10.8), (1.1, zt + 11.6)], 6, lambda i, q: GLD if q in (0, 2) else BRZ, mi, c=tuple(p)); torus(B, tuple(pol(a, 9.4, zt + 3.4)), 0.7, 0.2, 6, 4, GLD, mi)
    lathe(B, [(5.4, zt + 11.2), (8.0, zt + 11.6), (8.2, zt + 12.8), (7.0, zt + 13.4), (5.6, zt + 16.0), (3.0, zt + 18.6), (1.4, zt + 20.8), (1.8, zt + 21.6), (0.9, zt + 22.4), (0.7, 86.5)], 16, lambda i, k: GLD if k in (1, 2, 7) else (BRZ if i % 2 else shade(BRZ, 1.18)), mi)
    lathe(B, [(0.7, 86), (1.6, 87.0), (0.8, 88.0), (0.7, 89.4)], 8, GLD, mi); B.blob((0, 0, 91.4), (2.7, 2.7, 2.7), 2, 1.0, hx("#FFE29A"), mi, None, amp=0, flat_bottom=False)
    for k in range(8): a = k * tau / 8; d = pol(a, 1, 0); face(B, [Vector((0, 0, 92.3)) + d * 2.6 + pol(a + pi / 2, 0.5, 0), Vector((0, 0, 92.3)) + d * 4.2, Vector((0, 0, 92.3)) + d * 2.6 - pol(a + pi / 2, 0.5, 0)], (0, 0, 1), GLD, mi)
    B.finish("lib_league_dome_mo1", ao=0.20, top=0.18, bounce=0.16)


def farther(name, ratio):
    """the far version of a piece placed many times: the same pictures, a share of the triangles"""
    base = MODELS[name]
    def go():
        base(); ob = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]; bpy.context.view_layer.objects.active = ob; ob.select_set(True); m = ob.modifiers.new("far", "DECIMATE"); m.ratio = ratio; bpy.ops.object.modifier_apply(modifier="far")
    MODELS[name.replace("_mo1", "_lod_mo1")] = go; BOUNDS[name.replace("_mo1", "_lod_mo1")] = BOUNDS[name]
for _n, _r in (("lib_wt_tower_mo1", 0.30), ("lib_halftrack_mo1", 0.24), ("lib_gl_tent_mo1", 0.35)): farther(_n, _r)
exec("manifest = " + _mb.split("\nmanifest = ")[1].replace("_mb1", "_mo1").replace("SEEDMB", "SEEDMO"))
