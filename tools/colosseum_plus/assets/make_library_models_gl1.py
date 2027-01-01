# COLOSSEUM+ asset library (GL1, 2026-12-30; user: "add in a glider for Wes to use ... make a few variants that have more stamina
# before dropping and glide at less of an angle etc"): ORIGINAL models (no disc data, no game art; every shape and texture made here):
#   canvas   a patched tent-cloth delta on lashed poles           reed   a broad rounded wing of split reeds on bent cane
#   storm    a swept dark kite on steel spars, a tail fin         sky    a long slim sail, brass ribs, turned-up tips
# Each in three parts that share one origin = the middle of the hand bar (x across, front -Y, z up): lib_glider_<v>_frame_gl1 (bar,
# uprights, keel, tail), ..._l_gl1 and ..._r_gl1 (one wing each; the game turns them about the keel: HINGE[v] u over the bar).
#   blender.exe -b --factory-startup --python make_library_models_gl1.py -- <outdir> [name,name,...]
import os, sys
_h3 = os.path.dirname(os.path.abspath(__file__))
_s3 = open(os.path.join(_h3, "make_library_models_fos1.py"), encoding="utf-8").read()
exec(_s3.split("def shell(", 1)[0].replace("os.path.abspath(__file__)", "os.path.abspath(__file__)"))
_RUN = _RUN.replace("make_library_models_fos1.py", "make_library_models_gl1.py").replace("library_fos1_manifest", "library_gl1_manifest")
MODELS.clear()
SEEDGL = 9301; SEEDRT = SEEDGL
HINGE = {"canvas": 10.5, "reed": 10.5, "storm": 11.0, "sky": 11.5}


def tex_cloth(name, a, b, seed, seams=4, w=128, h=128, weave=0.05, streak=0.0):
    """woven cloth: a fine weave, worn patches, stitched seams along v; streak > 0 = split reeds / drawn fibres along v"""
    rnd = random.Random(seed); img = bpy.data.images.new(name, w, h, alpha=False); px = [0.0] * (w * h * 4); tone = [rnd.uniform(0.80, 1.10) for _ in range(w)]
    for y in range(h):
        for x in range(w):
            P = Vector((math.cos(x / w * tau) * 1.6, math.sin(x / w * tau) * 1.6, math.cos(y / h * tau) * 1.6 + seed)); Q = Vector((math.sin(y / h * tau) * 1.6, 0, 0))
            n1, n2 = noise.noise((P + Q) * 1.3), noise.noise((P + Q) * 6.0); g = 0.97 + 0.10 * n1 + 0.06 * n2 + weave * (1 if (x // 2 + y // 2) % 2 else -1)
            if streak: g *= 1 - streak + streak * tone[(x // 4) * 4 % w] * (1.0 if x % 4 else 0.62)
            fx = (x * seams / w) % 1 if seams else 0.5; d = min(fx, 1 - fx) * w / max(1, seams)
            if seams and d < 1.2: g *= 0.72
            elif seams and 3 <= d < 4 and (y // 3) % 2: g *= 0.70
            m = max(0, min(1, 0.35 + 0.9 * n1)); i = (y * w + x) * 4
            for k in range(3): px[i + k] = max(0.0, min(1.0, (a[k] * (1 - m) + b[k] * m) * g))
            px[i + 3] = 1.0
    img.pixels = px; img.pack(); return img


def sheet(B, S, nu, nv, col, mi, us=1.0, vs=1.0, thick=0.35):
    """a cloth panel: S(u, v) -> point; both sides, a small thickness, smooth; col(u, v)"""
    fs = []
    for side in (0, 1):
        G = [[B.bm.verts.new(S(i / nu, j / nv) - Vector((0, 0, thick * side))) for j in range(nv + 1)] for i in range(nu + 1)]
        for i in range(nu):
            for j in range(nv):
                q = [G[i][j], G[i + 1][j], G[i + 1][j + 1], G[i][j + 1]]; uv = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
                n = (q[1].co - q[0].co).cross(q[3].co - q[0].co)
                if (n.z < 0) == (side == 0): q.reverse(); uv.reverse()
                f = B.bm.faces.new(q); f.smooth = True; f.material_index = mi; c = col((i + 0.5) / nu, (j + 0.5) / nv); B.facecol[f] = tuple(k * (1.0 if side == 0 else 0.80) for k in c[:3]) + (1,)
                for l, (a, b) in zip(f.loops, uv): l[B.uv].uv = (a / nu * us, b / nv * vs)
        fs.append(G)
    T, U = fs
    for a, b, c, d in [(T[i][nv], T[i + 1][nv], U[i + 1][nv], U[i][nv]) for i in range(nu)] + [(T[i][0], T[i + 1][0], U[i + 1][0], U[i][0]) for i in range(nu)] + [(T[nu][j], T[nu][j + 1], U[nu][j + 1], U[nu][j]) for j in range(nv)]:
        for q in ((a, b, c, d),):
            f = B.bm.faces.new(q); f.material_index = mi; B.facecol[f] = tuple(k * 0.7 for k in col(0.5, 0.5)[:3]) + (1,)
            for l in f.loops: l[B.uv].uv = (0.02, 0.02)
    # (the thin edges are seen from outside only)


def lash(B, p, r, axis, col, mi, n=3):
    a = Vector(axis).normalized()
    for k in range(n): torus(B, tuple(Vector(p) + a * (k - (n - 1) / 2) * r * 0.75), r, r * 0.34, 6, 3, col, mi, axis=tuple(a))


def spar(B, pts, r0, r1, col, mi, seg=6):
    n = len(pts); tube(B, [Vector(p) for p in pts], [r0 + (r1 - r0) * i / (n - 1) for i in range(n)], seg, col, mi)


def sweep(P, n): return [P(i / n) for i in range(n + 1)]


def wing_parts(v):
    """the planform of a variant: LE(u), chord(u), rise(u) with u = 0 at the keel, 1 at the tip (x > 0 side)"""
    if v == "canvas": return dict(span=23, le=lambda u: -13 + 17.5 * u, ch=lambda u: 22.0 * (1 - u) + 2.5 * u, z=lambda u: 1.6 * u, bill=2.2, ribs=2)
    if v == "reed":   return dict(span=28, le=lambda u: -9 + 9.0 * u ** 2.6, ch=lambda u: 17.0 * math.sqrt(max(0.02, 1 - (u * 0.97) ** 3.2)), z=lambda u: 3.6 * math.sin(u * 2.3), bill=1.1, ribs=6)
    if v == "storm":  return dict(span=31, le=lambda u: (-15 + 9 * u) if u < 0.34 else (-11.94 + (u - 0.34) * 29.0), ch=lambda u: (15.5 + 6.0 * u) if u < 0.34 else (17.54 - (u - 0.34) * 23.5), z=lambda u: 4.4 * min(1, u / 0.34) - 4.0 * max(0, u - 0.34), bill=1.3, ribs=3)
    return dict(span=41, le=lambda u: -8.5 + 7.5 * u ** 1.9, ch=lambda u: 13.0 * math.sqrt(max(0.03, 1 - (u * 0.985) ** 2.4)), z=lambda u: 1.2 * u + (7.5 * ((u - 0.86) / 0.14) ** 1.7 if u > 0.86 else 0), bill=0.9, ribs=7)


STY = {
    "canvas": dict(a="#D9C49A", b="#B99B68", cloth=dict(seams=3, weave=0.07), wood="#8A6238", tie="#C9A66A"),
    "reed": dict(a="#B9BE6A", b="#8E9A48", cloth=dict(seams=0, weave=0.02, streak=0.55), wood="#C8A050", tie="#7A4A2C"),
    "storm": dict(a="#F2F2F4", b="#D2D6DE", cloth=dict(seams=4, weave=0.03), wood="#8E98A4", tie="#E0B23A"),
    "sky": dict(a="#EAF2F2", b="#BFE0E2", cloth=dict(seams=0, weave=0.015, streak=0.12), wood="#D8AE50", tie="#2E8C94"),
}


def wing(v, sd):
    W = wing_parts(v); S0 = STY[v]; B = Builder(); hz = HINGE[v]; name = "gl1_%s_%s" % (v, "l" if sd > 0 else "r")
    cl = B.mat(material(name + "_cloth", tex_cloth("gl1_%s_cloth" % v, hx(S0["a"]), hx(S0["b"]), 31, **S0["cloth"]))); mi = B.mat(material(name + "_vc"))
    WOOD, TIE = hx(S0["wood"]), hx(S0["tie"]); X = lambda u: 0.5 + (W["span"] - 0.5) * u; NR = W["ribs"]
    def S(u, t, off=0.0):
        rib = abs(math.sin(math.pi * u * NR)) ** 0.7; full = math.sin(math.pi * min(1, max(0, t)) ** 0.75)
        scal = (0.0 if v == "sky" else {"canvas": 2.6, "reed": 0.0, "storm": 3.4}[v]) * rib * t ** 3
        ch = W["ch"](u); y = W["le"](u) + t * (ch - scal)
        z = hz + W["z"](u) + full * (W["bill"] * (0.45 + 0.75 * rib)) - 0.9 * t * t + off
        return Vector((sd * X(u), y, z))
    if v == "canvas":
        def col(u, t):
            if 0.36 < u < 0.64 and 0.30 < t < 0.62: return (0.94, 0.52, 0.26, 1)          # a sewn-on patch
            if 0.10 < u < 0.26 and t > 0.62: return (0.55, 0.66, 0.60, 1)
            if u > 0.80: return (0.86, 0.42, 0.24, 1)
            return WHITE
    elif v == "reed":
        def col(u, t):
            k = 0.86 + 0.20 * ((int(u * 24) * 7) % 5) / 4
            if t < 0.12 or 0.46 < t < 0.54: return (0.62, 0.36, 0.22, 1)                       # woven bands
            return (k, k, k * 0.95, 1) if t < 0.86 else (k * 1.06, k * 0.92, k * 0.62, 1)
    elif v == "storm":
        def col(u, t):
            base = 3 + (0, 1, 2, 3, 2, 1)[int(u * 18) % 6]; row = int(t * 11)
            if base <= row <= base + 1: return (0.92, 0.66, 0.16, 1)                              # a jagged gold bolt from keel to tip
            return (0.42, 0.50, 0.68, 1) if t < 0.1 else ((0.20, 0.26, 0.42, 1) if u < 0.72 else (0.14, 0.18, 0.32, 1))
    else:
        def col(u, t):
            if u > 0.86: return (0.22, 0.66, 0.70, 1)
            if t > 0.80: return (0.30, 0.74, 0.78, 1)
            if 0.40 < u < 0.46: return (0.95, 0.74, 0.36, 1)
            return WHITE
    nu = {"canvas": 14, "reed": 18, "storm": 18, "sky": 21}[v]; nv = {"canvas": 7, "reed": 7, "storm": 11, "sky": 5}[v]
    sheet(B, S, nu, nv, col, cl, us={"canvas": 2, "reed": 3, "storm": 2, "sky": 3}[v], vs=1.0)
    # the leading edge's pole, the ribs under the cloth, their lashings
    r = {"canvas": 0.62, "reed": 0.50, "storm": 0.52, "sky": 0.48}[v]
    spar(B, sweep(lambda u: S(u, 0.0, -0.35), 10), r, r * 0.55, WOOD, mi)
    ribn = {"canvas": [0.5], "reed": [1 / 6, 2 / 6, 3 / 6, 4 / 6, 5 / 6], "storm": [1 / 3, 2 / 3], "sky": [1 / 7, 2 / 7, 3 / 7, 4 / 7, 5 / 7, 6 / 7]}[v]
    for u in ribn:
        spar(B, sweep(lambda t: S(u, 0.02 + 0.95 * t, -0.55), 4), r * 0.62, r * 0.38, WOOD, mi, seg=4); d = S(u + 0.03, 0) - S(u - 0.03, 0)
        lash(B, S(u, 0.0, -0.4), r * 1.35, d, TIE, mi, n=2 if v in ("reed", "sky") else 3)
    if v == "canvas":                                          # a cross pole, tied at both ends
        a, b = S(0.02, 0.45, -1.3), S(0.70, 0.02, -0.5); spar(B, [a, (a + b) / 2, b], 0.55, 0.45, WOOD, mi); lash(B, b, 0.9, b - a, TIE, mi)
    if v == "reed":                                            # loose reed ends along the back
        for k in range(14):
            u = (k + 0.5) / 14; p = S(u, 0.99); spar(B, [p, p + Vector((sd * 0.3, 1.5 + (k * 5 % 4) * 0.5, -0.5))], 0.28, 0.08, hx("#C9B45E"), mi, seg=3)
    if v == "storm":                                           # a claw-like tip, a cloth streamer
        p = S(1.0, 0.0, -0.3); spar(B, [p, p + Vector((sd * 2.4, 3.0, -0.6)), p + Vector((sd * 3.0, 7.0, -1.6))], 0.5, 0.1, WOOD, mi)
        q = S(1.0, 1.0); B.quad([q, q + Vector((0, 0, -0.9)), q + Vector((sd * 1.0, 9, -2.2)), q + Vector((sd * 1.0, 9, -1.5))], TIE, mi); B.quad([q + Vector((sd * 1.0, 9, -1.5)), q + Vector((sd * 1.0, 9, -2.2)), q + Vector((0, 0, -0.9)), q], TIE, mi)
    # a stay from the wing down to the bar's end
    e = Vector((sd * 7.4, 0, 0.3)); rod(B, tuple(S({"canvas": 0.62, "reed": 0.5, "storm": 0.52, "sky": 0.44}[v], 0.08, -0.5)), tuple(e), 0.13, 4, hx("#5A5248"), mi)
    B.finish("lib_glider_%s_%s_gl1" % (v, "l" if sd > 0 else "r"), ao=0.16, top=0.10)


def frame(v):
    S0 = STY[v]; W = wing_parts(v); B = Builder(); hz = HINGE[v]; mi = B.mat(material("gl1_%s_frame_vc" % v)); WOOD, TIE = hx(S0["wood"]), hx(S0["tie"]); GRIP = {"canvas": hx("#6A4A34"), "reed": hx("#5E7A3C"), "storm": hx("#C2902E"), "sky": hx("#2E6E78")}[v]
    r = 0.55
    spar(B, [(-8, 0, 0), (0, 0, 0), (8, 0, 0)], r, r, WOOD, mi, seg=8)                      # the hand bar and its wrapped grips
    for s in (-1, 1):
        spar(B, [(s * 2.2, 0, 0), (s * 3.6, 0, 0), (s * 5.0, 0, 0)], 0.80, 0.80, GRIP, mi, seg=8); lash(B, (s * 7.6, 0, 0), 0.95, (1, 0, 0), TIE, mi)
        spar(B, [(s * 7.6, 0, 0), (s * 4.4, 0.4, hz * 0.52), (s * 0.7, 0.9, hz - 0.3)], 0.48, 0.42, WOOD, mi, seg=6)
    y0, y1 = W["le"](0) - 1.2, W["le"](0) + W["ch"](0) + {"canvas": 2.0, "reed": 4.0, "storm": 9.0, "sky": 12.0}[v]
    spar(B, [(0, y0, hz + 0.1), (0, (y0 + y1) / 2, hz + 0.3), (0, y1, hz + (1.4 if v in ("storm", "sky") else 0.0))], 0.66, 0.50, WOOD, mi, seg=7)
    lash(B, (0, 0.9, hz - 0.1), 1.0, (0, 1, 0), TIE, mi, n=4)
    rod(B, (0, y1 - 3, hz), (-3.0, 0, 0.2), 0.13, 4, hx("#5A5248"), mi); rod(B, (0, y1 - 3, hz), (3.0, 0, 0.2), 0.13, 4, hx("#5A5248"), mi)
    def fin(pts, c, o=0.12):
        B.quad([Vector(p) + Vector((o, 0, 0)) for p in pts], c, mi); B.quad([Vector(p) - Vector((o, 0, 0)) for p in pts][::-1], c, mi)
    if v == "canvas":                                          # a knotted rag and a rolled spare cloth on the nose
        spar(B, [(-1.9, y0 + 2.6, hz + 1.3), (1.9, y0 + 2.6, hz + 1.3)], 0.9, 0.9, hx("#C46A3C"), mi, seg=8); lash(B, (0, y1 - 0.6, hz), 0.8, (0, 1, 0), hx("#C46A3C"), mi)
        for k in (-1, 1): fin([(k * 0.5, y1, hz), (k * 0.8, y1 + 4, hz - 1.6), (k * 1.1, y1 + 4.4, hz - 2.6), (k * 0.5, y1, hz - 0.8)], hx("#C46A3C"))
    if v == "reed":                                            # a fan tail of reeds
        for k in range(9):
            a = (k - 4) * 0.17; p = Vector((0, y1 - 3.5, hz)); q = p + Vector((math.sin(a) * 9.5, math.cos(a) * 9.5, 0.6)); spar(B, [p, (p + q) / 2 + Vector((0, 0, 0.5)), q], 0.35, 0.60, hx("#C2B45C") if k % 2 else hx("#8E9A48"), mi, seg=5)
        torus(B, (0, y1 - 1.8, hz + 0.1), 0.9, 0.3, 8, 4, TIE, mi, axis=(0, 1, 0))
    if v == "storm":                                           # an upright fin and a split tail
        fin([(0, y1 - 8, hz + 1.0), (0, y1 + 1, hz + 1.4), (0, y1 + 3.5, hz + 8.0), (0, y1 - 1.5, hz + 5.5)], hx("#46567C")); fin([(0, y1 - 4.5, hz + 3.0), (0, y1 + 1.2, hz + 3.6), (0, y1 + 1.8, hz + 5.0), (0, y1 - 3.4, hz + 4.2)], hx("#E0B23A"), 0.22)
        for s in (-1, 1):
            P = [Vector((0, y1 - 5, hz + 1.2)), Vector((s * 6.5, y1 + 2.5, hz + 1.8)), Vector((s * 5.0, y1 + 3.6, hz + 1.7)), Vector((0, y1 + 0.5, hz + 1.3))]
            B.quad(P if s > 0 else P[::-1], hx("#46567C"), mi); Q = [p - Vector((0, 0, 0.25)) for p in P]; B.quad(Q[::-1] if s > 0 else Q, hx("#323E5C"), mi)
        B.blob((0, y0 - 0.2, hz + 0.1), (1.1, 1.7, 1.0), 1, 1.0, hx("#E0B23A"), mi, random.Random(3), amp=0.02, uvs=0.5)
    if v == "sky":                                             # a slim tail plane and fin, a brass nose with a blue glass
        for s in (-1, 1):
            P = [Vector((0, y1 - 4, hz + 1.3)), Vector((s * 8, y1 - 2.4, hz + 1.9)), Vector((s * 8, y1 - 0.2, hz + 1.8)), Vector((0, y1 + 0.6, hz + 1.4))]
            B.quad(P if s > 0 else P[::-1], hx("#DDEEEE"), mi); Q = [p - Vector((0, 0, 0.25)) for p in P]; B.quad(Q[::-1] if s > 0 else Q, hx("#A9CFD2"), mi)
        fin([(0, y1 - 4, hz + 1.4), (0, y1 + 0.4, hz + 1.5), (0, y1 + 1.6, hz + 6.0), (0, y1 - 0.8, hz + 5.4)], hx("#2E8C94"))
        B.blob((0, y0 - 0.4, hz + 0.1), (1.1, 2.0, 1.1), 2, 1.0, hx("#D8AE50"), mi, random.Random(4), amp=0.0, uvs=0.5); B.blob((0, y0 - 2.0, hz + 0.2), (0.7, 0.8, 0.7), 1, 1.0, hx("#58B8D8"), mi, random.Random(5), amp=0.0, uvs=0.5)
    B.finish("lib_glider_%s_frame_gl1" % v, ao=0.16, top=0.10)


for _v in ("canvas", "reed", "storm", "sky"):
    MODELS["lib_glider_%s_frame_gl1" % _v] = (lambda v=_v: frame(v))
    MODELS["lib_glider_%s_l_gl1" % _v] = (lambda v=_v: wing(v, 1))
    MODELS["lib_glider_%s_r_gl1" % _v] = (lambda v=_v: wing(v, -1))
    MODELS["pv_%s" % _v] = (lambda v=_v: None)       # (the maker's preview: the three parts together, never shipped)
_all = dict(MODELS)
if os.environ.get("GL1_WHOLE"):                       # GL1_WHOLE=canvas: one picture of the whole glider
    _v = os.environ["GL1_WHOLE"]; MODELS.clear()
    def _whole():
        global Builder
        shared = Builder(); real = Builder; fin0 = shared.finish; Builder = lambda: shared; shared.finish = lambda *a, **k: None
        frame(_v); wing(_v, 1); wing(_v, -1); Builder = real; fin0("lib_whole_gl1", ao=0.16, top=0.10)
    MODELS["lib_whole_gl1"] = _whole; ONLY = None
else:
    for k in [k for k in MODELS if k.startswith("pv_")]: del MODELS[k]
exec(_RUN)
