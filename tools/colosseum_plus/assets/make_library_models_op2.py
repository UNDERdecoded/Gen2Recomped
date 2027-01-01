# COLOSSEUM+ asset library (round op2, 2026-12-31): ORRE OUTPOSTS' buildable pieces polished, PART 2 (user: "Also polish the
# outpost buildable models as well"): the older HOUSE KITS and YARD pieces of make_library_models_b13.py (cottage, workshop,
# market stall, watchtower, greenhouse, bike garage, ranch gate, ... ), which round op1 only gave new pictures. Each is re-made
# at the same origin, footprint, height, door spot and collision posts (outpost/OutpostData13.lua).
#   * PLAIN PYTHON (numpy + PIL), no Blender. Run:   python make_library_models_op2.py <outdir> [name,name,...]
#   * The builder, its light and the shared pictures are round op1's (imported); the small b13 pictures these kits already used
#     (canvas, glass, water, leaf, tile) are taken byte for byte from the kit's old files, so nothing new is loaded.
# Units: 1 = 1 field unit (Wes ~17.5). Authored Z up, FRONT = -Y; written Y up. No disc data, no reference picture; seeded.
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import make_library_models_op1 as O
from make_library_models_op1 import A, W1, W9, WL, DK, IRON, STEEL, BLACK, BRASS, COPPER, RUST, I3, YF, YB, rot, norm, mul, frame, shingles, rubble, shutter
hx = O.hx; tau = math.tau; MODELS = {}
SEAL = lambda m: (0.30 * m, 0.27 * m, 0.25 * m)                             # a dark inside (on any map)
RED, BLUE, CREAM, OCHRE, GREEN = (1.35, 0.50, 0.38), (0.55, 0.82, 1.08), (1.42, 1.42, 1.40), (1.50, 1.10, 0.52), (0.62, 0.98, 0.70)   # paint on the wood map
def borrow(kind, name, src):
    """a small picture of the old kit, its bytes unchanged"""
    j, b = O.read_glb(os.path.join(O.DATA, src)); im = [i for i in j["images"] if i["name"] == name][0]; v = j["bufferViews"][im["bufferView"]]
    O.MAPS[kind] = (name, None); O._JPG[kind] = bytes(b[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]])
for a in (("glass", "b13_glass", "lib_cottage_b13.glb"), ("canvas", "b13_wood_canvas", "lib_market_stall_b13.glb"), ("canvasb", "b13_wood_canvasb", "lib_market_canopy_b13.glb"),
          ("leaf", "b13_wood_leaf", "lib_stone_planter_b13.glb"), ("tile", "b13_stone_tile", "lib_garden_wall_b13.glb"), ("water", "b13_glass_water", "lib_fountain_b13.glb"),
          ("pot", "b13_stone_pot", "lib_clay_pots_b13.glb")): borrow(*a)

def mend_tile():
    """the terracotta picture ended in black rows (a black strip across every floor laid with it): those rows cut off"""
    im = O.Image.open(O.io.BytesIO(O._JPG["tile"])).convert("RGB"); g = np.asarray(im).astype(float).mean((1, 2)); n = len(g)
    while g[n - 1] < 45: n -= 1
    f = O.io.BytesIO(); im.crop((0, 0, im.width, n - 1)).resize((64, 64), O.Image.LANCZOS).save(f, "JPEG", quality=80, optimize=True); O._JPG["tile"] = f.getvalue(); print("tile rows kept", n, "of", len(g)) if __name__ == "__main__" else None
mend_tile()

def model(base, **o):
    def d(fn): MODELS[base] = (fn, o); return fn
    return d
def build(base):
    fn, o = MODELS[base]; K = O.Kit(sum(map(ord, base)) + o.get("seed", 0)); fn(K); K.x = None
    lo, hi = O.bounds(os.path.join(O.DATA, "lib_" + base + ".glb")) if not o.get("new") else (A(o["new"][:3], float), A(o["new"][3:], float)); tl, th = A((lo[0], -hi[2], lo[1])), A((hi[0], -lo[2], hi[1]))
    P = np.concatenate([p for k in K.order for p in K.m[k][0]]); a, b = P.min(0), P.max(0); off = np.concatenate([a - tl, b - th])
    for ax in range(3):
        if "xyz"[ax] in o.get("fit", ""):
            f = (th[ax] - tl[ax]) / (b[ax] - a[ax])
            for k in K.order:
                for p in K.m[k][0]: p[:, ax] = (p[:, ax] - a[ax]) * f + tl[ax]
    for k in K.order:                                                          # a skin's folded tip has no normal of its own; `warm` = Phenac's sandstone out of the shared stone picture
        for n_ in K.m[k][1]: n_[np.linalg.norm(n_, axis=1) < 1e-6] = (0, 0, 1)
        if k == "stone" and "warm" in o: K.m[k][3] = [c * A(o["warm"]) for c in K.m[k][3]]
    M = K.bake(o.get("ao", 0.3), o.get("rays", 0.5), o.get("reach", 6.0), o.get("soft", {}), bounce=o.get("bounce", 0.05), sun=o.get("sun", (0.35, -0.45, 0.82)))
    if o.get("even"):                                                          # (hung twice, the second one turned round: up-normals light both halves alike)
        for k in K.order: M[k][1] = np.broadcast_to(A((0.0, 0, 1)), M[k][1].shape).copy()
    out = os.path.join(O.OUT, "lib_%s_op2.glb" % base.replace("_cpm6", "")); t, v = O.write_glb(out, "lib_" + base, M, K.order)
    print("%-16s %4d tris %4d verts %6d bytes  maps %d  off lo %s hi %s" % (base, t, v, os.path.getsize(out), len(K.order), " ".join("%+.1f" % x for x in off[:3]), " ".join("%+.1f" % x for x in off[3:])))

# ---- shared parts --------------------------------------------------------------------------------------------------------------
def side(K, a, x=0, y=0, z=0): K.x = (rot("z", a), A((x, y, z), float))        # work on a wall as if it faced the front: x along it, its face at y = 0
FACES = ((0, 0, -1), (math.pi / 2, 1, 0), (math.pi, 0, 1), (-math.pi / 2, -1, 0))   # front, right, back, left
def plank(K, c, w, h, d, col=W1, R=None, b=0.14, kind="wood", tone=0.13, jit=0.04):
    """a proud board: 8 vertices, its own strip of the picture"""
    K.tile(c, w, h, d, kind, col, b, YF if R is None else R, jit, tone); U = K.m[kind][2]; U[-1] = U[-1] + A((K.r.uniform(0, 1), K.r.randrange(8) / 8.0))
def clad(K, x0, x1, z0, z1, n, d=0.4, col=W1, y=0.0, cuts=(), kind="wood", up=False):
    """a wall of lapped boards (up = upright ones), butted at random; cuts = openings (x0, x1, z0, z1) that boards stop at"""
    r = K.r; L0, L1, M0, M1 = (z0, z1, x0, x1) if up else (x0, x1, z0, z1); w = [r.uniform(0.85, 1.15) for _ in range(n)]; k = (M1 - M0) / sum(w); m = M0
    for q in w:
        q *= k; mc = m + q / 2; sp = [(L0, L1)]
        for cx0, cx1, cz0, cz1 in cuts:
            a, b, lo, hi = (cz0, cz1, cx0, cx1) if up else (cx0, cx1, cz0, cz1)
            if lo < mc < hi: sp = [t for s, e in sp for t in ((s, min(e, a)), (max(s, b), e)) if t[1] - t[0] > 0.6]
        for s, e in sp:
            bits = [s, e]
            if e - s > 24: bits.insert(1, s + (e - s) * r.uniform(0.32, 0.68))
            for s_, e_ in zip(bits, bits[1:]):
                c = ((s_ + e_) / 2, y + 0.05, mc); c = (mc, c[1], c[0]) if up else c; plank(K, c, *((q - 0.06, e_ - s_ - 0.06) if up else (e_ - s_ - 0.06, q - 0.06)), d * r.uniform(0.8, 1.25), col, b=0.12, kind=kind)
        m += q
def win(K, x, z, w, h, y=0.0, frame_=DK, shut=None, sill=True, bars=(1, 1), R=None):
    """a glazed window on the wall's face: lintel, jambs, glass, bars, sill, louvred shutters"""
    K.poly([(x - w / 2, y - 0.25, z - h / 2), (x + w / 2, y - 0.25, z - h / 2), (x + w / 2, y - 0.25, z + h / 2), (x - w / 2, y - 0.25, z + h / 2)], (0, -1, 0), "glass", W1, uv=[(0.1, 0.9), (0.8, 0.9), (0.8, 0.1), (0.1, 0.1)])
    for s in (-1, 1): K.box((x + s * (w / 2 + 0.3), y - 0.5, z), (1.0, 1.3, h + 0.8), "wood", frame_, 0.15, skip="y+ z- z+", grain=2)
    K.box((x, y - 0.6, z + h / 2 + 0.75), (w + 3.0, 1.6, 1.3), "wood", frame_, 0.2, skip="y+", jit=0.05)
    for q in range(bars[0]): K.box((x - w / 2 + w * (q + 1) / (bars[0] + 1), y - 0.42, z), (0.5, 0.5, h), "wood", frame_, 0, skip="y+ z- z+", grain=2)
    for q in range(bars[1]): K.box((x, y - 0.45, z - h / 2 + h * (q + 1) / (bars[1] + 1)), (w, 0.5, 0.5), "wood", frame_, 0, skip="y+ x- x+", grain=0)
    if sill: K.box((x, y - 0.95, z - h / 2 - 0.5), (w + 2.8, 2.2, 0.9), "wood", WL, 0.2, skip="y+", jit=0.04)
    if shut:
        for s in (-1, 1): shutter(K, x + s * (w / 2 + 2.5), z, 3.2, h + 0.8, y - 0.75, rot("z", s * 0.16), shut, 2)
def strap(K, x0, x1, z, y, h=0.8, col=IRON):
    K.tile(((x0 + x1) / 2, y, z), abs(x1 - x0), h, 0.22, "metal", col, 0.1, YF)
    for x in (x0 + (x1 - x0) * 0.15, x1 - (x1 - x0) * 0.15): K.stud((x, y - 0.2, z), (0, -1, 0), 0.24, STEEL)
def door(K, x, z0, w, h, col=W1, y=0.0, n=4, ring=True):
    """a plank door in a heavy frame on the wall's face (the same spot, height and depth as the old one)"""
    K.poly([(x - w / 2, y - 0.1, z0), (x + w / 2, y - 0.1, z0), (x + w / 2, y - 0.1, z0 + h), (x - w / 2, y - 0.1, z0 + h)], (0, -1, 0), "wood", SEAL(1))
    for q in range(n): plank(K, (x - w / 2 + w * (q + 0.5) / n, y - 0.2, z0 + h / 2), w / n - 0.1, h - 0.1, 0.75 + K.r.uniform(-0.08, 0.08), col, tone=0.1, jit=0.02)
    for s in (-1, 1): K.box((x + s * (w / 2 + 0.75), y - 0.7, z0 + h / 2), (1.5, 1.9, h), "wood", DK, 0.25, skip="y+ z- z+", jit=0.04, grain=2)
    K.box((x, y - 0.8, z0 + h + 0.8), (w + 4.2, 2.3, 1.7), "wood", DK, 0.3, skip="y+", jit=0.06)
    for zz in (z0 + h * 0.18, z0 + h * 0.82): strap(K, x - w / 2 + 0.2, x + w * 0.30, zz, y - 0.95, 0.9)
    if ring:
        c = A((x + w / 2 - 1.5, y - 1.0, z0 + h * 0.5)); K.tile(c, 1.2, 2.2, 0.18, "metal", IRON, 0.12, YF); K.tube([c + A((math.sin(a) * 0.6, -0.3 - 0.1 * (1 - math.cos(a)), math.cos(a) * 0.6 - 0.2)) for a in [t / 5 * tau for t in range(6)]], 0.14, 3, "metal", BRASS)
def slope(K, x, y, z, ang, sg):
    """a roof side: local y runs down it from (x, y, z), local z is out of it; sg = the way it falls (-1 front, +1 back)"""
    c, s = math.cos(ang), math.sin(ang); dn, nn = A((0, sg * c, -s)), A((0, sg * s, c)); K.x = (np.stack([np.cross(dn, nn), dn, nn], 1), A((x, y, z), float))
def corr(K, x0, x1, y0, y1, pitch=2.7, amp=0.32, z=0.0, rows=2, col=W1, seg=3, lift=0.0, rust=True, v0=0.0):
    """corrugated sheet on a slope(): waves across x, rust from its edges"""
    n = max(seg, int(round((x1 - x0) / pitch)) * seg); ph = K.r.uniform(0, 6); L = y1 - y0; pit = (x1 - x0) / (n / seg)
    def f(u, v): x = x0 + (x1 - x0) * u; return (x, y0 + L * v, z + amp * math.cos((x - x0) / pit * tau) + lift * v + 0.10 * math.sin(v * 5 + u * 9 + ph))
    def c(u, v): e = max(0, 1 - min(v, 1 - v) * 7) * 0.45 + max(0, 0.5 + 0.5 * math.sin(u * 23 + ph) - 0.7) * 0.9; e = min(0.8, e) if rust else 0; return tuple(A(col) * (1 - e) + A((1.02, 0.66, 0.46)) * e)
    K.skin(f, n, rows, "tin", W1, uvf=lambda u, v, p: ((p[0] - x0) / pit / 16 + 0.03, v0 + v * min(1, L / 32)), colf=c)
def gem(K, c, s, col, kind="wood", sub=0): K.rock(c, s if isinstance(s, tuple) else (s, s, s), kind, col, 0.08, sub, None)
def bud(K, c, s, col, kind="wood"):
    """a flower head / small fruit: 8 triangles"""
    s = s if isinstance(s, tuple) else (s, s, s); D_ = [A(v, float) for v in ((1, 0, 0), (0, 1, 0), (-1, 0, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1))]; a = K.r.uniform(0, 1.5); Rz = rot("z", a); D_ = [Rz @ d for d in D_]
    K.add(kind, [A(c, float) + d * A(s) for d in D_], D_, [((4 + d[0]) / 32, (2 + d[1]) / 32) for d in D_], [mul(col, 0.85 + 0.25 * d[2]) for d in D_], [t for q in range(4) for t in (q, (q + 1) % 4, 4, q, (q + 1) % 4, 5)])
def fruit(K, c, s, col, kind="wood"):
    """a round fruit in a heap: only the half that shows (15 triangles)"""
    P = [(0, 0, 1)]; a0 = K.r.uniform(0, 2)
    for z, rr in ((0.45, 0.88), (-0.5, 0.9)): P += [(math.cos(a0 + q / 5 * tau) * rr, math.sin(a0 + q / 5 * tau) * rr, z) for q in range(5)]
    I = [t for q in range(5) for t in (0, 1 + q, 1 + (q + 1) % 5, 1 + q, 6 + q, 6 + (q + 1) % 5, 1 + q, 6 + (q + 1) % 5, 1 + (q + 1) % 5)]; K.add(kind, [A(c, float) + A(p) * A(s) for p in P], [norm(p) for p in P], [((4 + p[0]) / 32, (2 + p[1]) / 32) for p in P], [mul(col, 1.05 if p[2] > 0 else 0.72) for p in P], I)
def barrel(K, x, y, z, r, h, col=W1, hoop=IRON, lid=None, seg=8, kind="wood"):
    K.lathe((x, y, z), [(r * 0.84, 0), (r, h * 0.3), (r, h * 0.7), (r * 0.86, h)] + ([(r * 0.72, h), (r * 0.70, h - 0.6), (0, h - 0.6)] if lid else [(0, h)]), seg, kind, col, jit=0.02, sharp=(3, 4) if lid else (3,), cols=[col] * 4 + ([mul(col, 0.8)] + [lid] * 2 if lid else [mul(col, 0.9)]))
    for f in (0.14, 0.5, 0.86): rr = r * (0.84 + 0.16 * min(1, min(f, 1 - f) / 0.3)); K.lathe((x, y, z + h * f), [(rr + 0.12, -0.38), (rr + 0.12, 0.38)], seg, "metal", hoop)
def leaves(K, c, n, L, w, col, up=0.5, droop=0.6, seg=3, kind="leaf", tipz=0.0):
    """curved, folded leaves round a stem (agave, pot plants)"""
    r = K.r
    for q in range(n):
        a = q / n * tau + r.uniform(-0.25, 0.25); l = L * r.uniform(0.8, 1.12); d = A((math.cos(a), math.sin(a), 0)); t = A((-math.sin(a), math.cos(a), 0)); u0 = up * r.uniform(0.8, 1.2); P, C = [], []
        for i in range(seg + 1):
            f = i / seg; o = A(c, float) + d * l * (f * math.cos(u0) + 0.15 * f * f) + A((0, 0, 1)) * l * (f * math.sin(u0) * 1.25 - droop * f * f); ww = w * (0.45 + 1.1 * f) * (1 - f) ** 0.6 if i < seg else 0
            P += [o - t * ww + (0, 0, 0.22 * w), o - (0, 0, 0.18 * w), o + t * ww + (0, 0, 0.22 * w)]; k = 0.7 + 0.45 * f; C += [mul(col, k), mul(col, k * 0.72), mul(col, k)]
        I = [t_ for i in range(seg) for j in (0, 1) for t_ in (i * 3 + j, i * 3 + j + 1, i * 3 + j + 4, i * 3 + j, i * 3 + j + 4, i * 3 + j + 3)]
        K.add(kind, P, [norm(d * -0.25 + (0, 0, 1))] * len(P), [(j % 3 * 0.2 + 0.1, j // 3 * 0.25) for j in range(len(P))], C, I)
def lantern(K, c, s=1.0, hang=1.5):
    """a small hanging lantern, its glass lit"""
    c = A(c, float); K.rod(c + (0, 0, 2.6 * s), c + (0, 0, 2.6 * s + hang), 0.12, None, 4, "metal", IRON, (0, 0))
    K.lathe(c, [(0, 0), (0.75 * s, 0), (0.75 * s, 0.35 * s), (0.62 * s, 0.4 * s), (0.72 * s, 1.8 * s), (1.05 * s, 1.85 * s), (0.25 * s, 2.7 * s), (0, 2.7 * s)], 6, "metal", IRON, sharp=(1, 3, 4, 5), cols=[IRON] * 3 + [(3.4, 2.6, 1.2)] * 2 + [IRON] * 3)
def mudwall(K, hx_, hy, cy, z0, z1, rc=1.6, batter=0.5, rows=3, col=W1, kind="adobe", soft=0.22):
    """four hand-smoothed walls in one skin: rounded corners, a slight batter, soft waves"""
    P = []; L = 0
    for a, sx, sy in ((0, 1, 1), (1, -1, 1), (2, -1, -1), (3, 1, -1)):
        for q in range(4): t = (a + q / 3) * math.pi / 2; P.append((sx * (hx_ - rc) + rc * math.cos(t), sy * (hy - rc) + rc * math.sin(t), math.cos(t), math.sin(t)))
        nsx, nsy = {(1, 1): (-1, 1), (-1, 1): (-1, -1), (-1, -1): (1, -1), (1, -1): (1, 1)}[sx, sy]; t = (a + 1) * math.pi / 2; m = 4 if a % 2 == 0 else 3; p0 = A((sx * (hx_ - rc) + rc * math.cos(t), sy * (hy - rc) + rc * math.sin(t))); p1 = A((nsx * (hx_ - rc) + rc * math.cos(t), nsy * (hy - rc) + rc * math.sin(t)))
        for q in range(1, m): p = p0 + (p1 - p0) * q / m; P.append((p[0], p[1], math.cos(t), math.sin(t)))
    P.append(P[0]); n = len(P); V, Nn, U, C = [], [], [], []; ph = K.r.uniform(0, 6)
    ac = [0]
    for i in range(1, n): ac.append(ac[-1] + math.hypot(P[i][0] - P[i - 1][0], P[i][1] - P[i - 1][1]))
    tot = round(ac[-1] / 32) or 1
    for j in range(rows + 1):
        v = j / rows
        for i in range(n):
            x, y, nx, ny = P[i]; o = batter * (1 - v) + soft * math.sin(ac[i] * tau * 3 / ac[-1] + v * 4 + ph) * (0.4 + 0.6 * math.sin(v * math.pi)); V.append((x + nx * o, cy + y + ny * o, z0 + (z1 - z0) * v)); Nn.append(norm((nx, ny, batter / (z1 - z0)))); U.append((ac[i] / ac[-1] * tot, -(z0 + (z1 - z0) * v) / 32)); g = 1 - 0.20 * (1 - v) ** 3; C.append((col[0] * g, col[1] * g * (0.97 + 0.03 * v), col[2] * g * (0.94 + 0.06 * v)))
    K.add(kind, V, Nn, U, C, [t for j in range(rows) for i in range(n - 1) for t in (j * n + i, j * n + i + 1, (j + 1) * n + i + 1, j * n + i, (j + 1) * n + i + 1, (j + 1) * n + i)])

# ==== THE HOUSE KITS ================================================================================================================
@model("cottage_b13", ao=0.35, reach=7.0, soft={"adobe": 0.35})
def cottage(K):
    r = K.r; K.minb = 1.55; W, D, H, Y = 23.0, 17.0, 24.0, 2.0; zt = 26.4
    K.box((0, Y, 1.1), (47.6, 35.6, 2.4), "stone", (0.55, 0.50, 0.44), 0, skip="z-")                                                          # the stone foot
    for a, sx, sy in FACES:
        h = 24.0 if sx == 0 else 18.0; side(K, a, sx * 23.9, Y + sy * 17.9); rubble(K, -h, h, 0.0, 2.5, 1, 0, -1, 0.5, *((4.5, 8.0) if sy < 0 or sx > 0 else (8.0, 12.0)))
    K.x = None; mudwall(K, W, D, Y, 2.2, zt + 0.6)
    for sx in (-1, 1):                                                         # mud buttresses that lean on the corners
        for sy in (-1, 1): K.lathe((sx * (W - 0.6), Y + sy * (D - 0.6), 2.2), [(2.9, 0), (2.6, 7), (1.9, 15), (0, 19)], 5, "adobe", (0.90, 0.84, 0.78), jit=0.04)
    for sy in (-1, 1):
        for q in range(4): x = -18.5 + q * 12.33; K.rod((x, Y + sy * D, zt - 2.6), (x + r.uniform(-0.2, 0.2), Y + sy * (D + 2.4), zt - 2.7), 0.85, 0.8, 5, "wood", DK, (0, 1), end=WL)      # vigas: round poles through the wall
    ang = math.atan2(16.5, 20.0); zr = 41.4; L = math.hypot(16.5, 20.0)
    for sg in (-1, 1):
        slope(K, 0, Y, zr, ang, sg); K.box((0, L / 2, -0.55), (51.0, L - 0.2, 0.8), "wood", DK, 0, skip="z+ y-")
        shingles(K, 6, 8, -0.2, 0, L + 0.3, -25.4, 25.4)
        for s in (-1, 1): K.box((s * 25.7, L / 2 + 0.2, -0.2), (0.9, L + 0.6, 2.2), "wood", W9, 0.22, jit=0.05, grain=1)                       # barge boards
        K.box((0, 0.75, 0.55), (52.2, 2.0, 0.5), "wood", DK, 0.15, skip="z-", grain=0)
    K.x = None; K.rod((-26.2, Y, zr + 0.8), (26.2, Y, zr + 0.8), 0.6, None, 6, "wood", W9)
    for sx in (-1, 1):                                                         # the gable walls (left, right): mud, a tie, a king post, a loft vent
        side(K, sx * math.pi / 2, sx * (W + 0.15), Y); K.poly([(-17.2, 0, zt + 0.4), (17.2, 0, zt + 0.4), (0, 0, zr - 0.4)], (0, -1, 0), "adobe", W9)
        K.box((0, -0.35, zt + 0.9), (35.6, 1.3, 1.5), "wood", DK, 0.25, skip="y+", jit=0.05); K.box((0, -0.3, 34.2), (1.4, 1.1, 14.0), "wood", DK, 0.2, skip="y+ z- z+", grain=2)
        for s in (-1, 1): K.beam((s * 0.7, -0.3, 29.0), (s * 7.6, -0.3, 34.2), 1.1, 1.0, col=DK, bev=0.15)
        win(K, 0, 15.4, 6.2, 7.2, 0.0)
    side(K, 0, 0, Y - D - 0.15)
    door(K, 0, 2.8, 9.0, 16.0, (1.08, 0.86, 0.62))
    K.box((0, -0.75, 15.4), (3.0, 0.9, 2.6), "wood", DK, 0.15, skip="y+"); K.poly([(-1.1, -1.25, 14.5), (1.1, -1.25, 14.5), (1.1, -1.25, 16.3), (-1.1, -1.25, 16.3)], (0, -1, 0), "glass", W1, uv=[(0.1, 0.9), (0.6, 0.9), (0.6, 0.4), (0.1, 0.4)])      # the door's little window
    for sx in (-1, 1):
        win(K, sx * 15.5, 15.6, 6.8, 7.2, shut=(0.42, 0.72, 0.80)); x = sx * 15.5
        K.box((x, -2.4, 9.4), (9.6, 2.6, 2.3), "wood", W9, 0.25, jit=0.05)                                                                     # flower boxes on two brackets
        for s in (-1, 1): K.beam((x + s * 3, -0.2, 6.6), (x + s * 3, -2.8, 8.3), 0.6, 0.6, col=DK, bev=0.1)
        for q in range(5): xx = x - 3.7 + q * 1.85; bud(K, (xx, -2.5 + r.uniform(-0.5, 0.5), 10.9), (1.25, 1.2, r.uniform(0.9, 1.3)), (0.50, 0.80, 0.42)); bud(K, (xx + 0.2, -3.0 + r.uniform(-0.4, 0.4), 11.9 + r.uniform(0, 0.4)), 0.5, ((1.6, 0.5, 0.5), (1.6, 1.35, 0.5), (1.5, 1.0, 1.25))[q % 3])
    # the porch: boards, two turned posts with braces, a shingled roof, two stones to step on
    K.x = None; y0 = Y - D; K.box((0, y0 - 4.6, 1.0), (21.4, 8.8, 1.8), "wood", SEAL(1.1), 0, skip="z- z+")
    for q in range(9): K.box((-9.8 + q * 2.45, y0 - 4.55, 2.35), (2.35, 9.3 + r.uniform(-0.2, 0.2), 0.9), "wood", W1, 0.15, skip="z-", jit=0.04, grain=1, tone=0.12)
    K.box((0, y0 - 9.0, 1.2), (22.2, 0.8, 1.5), "wood", DK, 0.2, skip="y+ z-", jit=0.04)
    for x, w in ((-2.9, 5.6), (2.9, 5.9)): K.box((x, y0 - 10.35, 0.55), (w, 2.4, 1.2), "stone", W1, 0.35, skip="z-", jit=0.12)
    for sx in (-1, 1):
        x, y = sx * 10, y0 - 8.2; K.lathe((x, y, 2.8), [(1.25, 0), (1.25, 1.6), (0.85, 2.0), (1.05, 4.6), (0.75, 13.4), (1.2, 14.4), (1.2, 17.2)], 7, "wood", DK, sharp=(1,)); K.beam((x, y, 16.0), (x - sx * 4.0, y, 19.4), 0.8, 0.9, col=DK, bev=0.15); K.beam((x, y + 0.6, 16.0), (x, y0 - 3.4, 20.2), 0.8, 0.9, col=DK, bev=0.15)
    K.box((0, y0 - 8.2, 20.0), (24.0, 1.5, 1.5), "wood", DK, 0.25, jit=0.05)
    pa = math.atan2(3.4, 10.0); slope(K, 0, y0, 24.2, pa, -1); K.box((0, 5.2, -0.45), (24.6, 10.4, 0.6), "wood", W9, 0, skip="z+ y-"); shingles(K, 3, 5, -0.15, 0, 10.9, -12.5, 12.5); K.x = None
    lantern(K, (-6.4, y0 - 6.6, 14.2), 1.0, 3.6)
    # chimney: brick on a stone foot, a dripstone, two pots
    K.box((13, 6, 38.4), (6.0, 6.0, 9.6), "brick", W1, 0.12, skip="z- z+", plain=False, tone=0); K.box((13, 6, 43.7), (7.0, 7.0, 1.2), "brick", W9, 0.2, plain=False); K.box((13, 6, 45.0), (7.6, 7.6, 1.3), "stone", W1, 0.35, jit=0.06)
    K.box((13, 6, 37.4), (7.4, 7.6, 1.0), "stone", W9, 0.25, rot("x", -ang), jit=0.05)
    for dx in (-1.5, 1.5): K.lathe((13 + dx, 6, 45.5), [(1.05, 0), (0.85, 1.4), (1.1, 1.6), (1.1, 2.05), (0.7, 2.05), (0, 1.4)], 6, "brick", (1.1, 0.8, 0.7), sharp=(3, 4), cols=[(1.1, 0.8, 0.7)] * 4 + [(0.2, 0.17, 0.16)] * 2)
    barrel(K, -25.6, 10, 0, 1.9, 9.0, lid=(0.30, 0.46, 0.52)); K.tube([(-24.6, 20.6, 25.2), (-25.4, 14, 25.0), (-25.5, 10.4, 24.0), (-25.3, 10, 9.8)], 0.4, 4, "metal", RUST)      # the rain pipe that fills the barrel

@model("workshop_b13", ao=0.35, reach=7.0, seed=1)
def workshop(K):
    r = K.r; K.minb = 1.65; W, D = 25.0, 18.0; ox = -7.0; z0, zt = 4.0, 30.0; ang = math.atan2(8.0, 44.0)
    ztop = lambda y: 31.0 + (y + D + 5) * 8.0 / 44.0                            # the underside of the shed roof
    K.box((ox, 0, 2.0), (50.4, 36.4, 4.0), "stone", (0.52, 0.48, 0.43), 0, skip="z-")
    K.box((ox, 0, 17), (49.2, 35.2, 27.0), "wood", SEAL(1.2), 0, skip="z- z+", tone=0)
    for i, (a, sx, sy) in enumerate(FACES):
        h = W if sx == 0 else D; side(K, a, ox + sx * (W + 0.25), sy * (D + 0.25)); rubble(K, -h - 0.4, h + 0.4, 0, 4.0, 2, 0, -1, 0.5, 5.0, 9.0) if i < 2 else rubble(K, -h - 0.4, h + 0.4, 0, 4.0, 1, 0, -1, 0.5, 7.0, 11.0)
        side(K, a, ox + sx * (W - 0.25), sy * (D - 0.25)); cuts = [(-5.2, 7.2, 4, 24.2), (15.4, 22.6, 15.6, 22.6), (-16.1, -8.9, 15.6, 22.6)] if i == 0 else [(-3.4, 3.4, 15, 22)] if i in (1, 3) else []
        clad(K, -h, h, z0, zt if i != 2 else 36.6, 8 if i != 2 else 7, 0.5, W1, 0, cuts)
        xs = [-h + 0.4, h - 0.4] + ([-7.0, 9.6] if i == 0 else [-8.2, 8.2] if i in (1, 3) else [-8.2, 8.2])
        for x in xs: K.box((x, -0.75, (z0 + zt) / 2), (2.1, 1.5, zt - z0), "wood", DK, 0.25, skip="y+ z- z+", jit=0.05, grain=2)              # the dark timber frame
        for z in ((zt - 0.5,) if i in (0, 2) else (zt - 0.5, 14.0)): K.box((0, -0.8, z), (2 * h + 1.4, 1.5, 1.6), "wood", DK, 0.25, skip="y+", jit=0.05)
        if i in (1, 3): 
            for s in (-1, 1): K.beam((s * (h - 1.5), -0.7, 14.8), (s * 9.2, -0.7, 28.8), 1.0, 1.3, col=DK, bev=0.18)                          # wind braces
            for q in range(9):                                                 # upright boards under the roof's slope
                u0, u1 = -h + 2 * h * q / 9, -h + 2 * h * (q + 1) / 9; yy = lambda u: u if sx > 0 else -u; u_ = K.r.uniform(0, 1); t0, t1 = ztop(yy(u0)), ztop(yy(u1)); m = r.uniform(0.86, 1.08); bd = r.randrange(8) / 8
                if max(t0, t1) - 30 > 0.5: K.poly([(u0, 0, 30), (u1, 0, 30), (u1, 0, t1), (u0, 0, t0)], (0, -1, 0), "wood", (m, m, m), uv=[(u_, bd + 0.01), (u_, bd + 0.11), (u_ + (t1 - 30) / 32, bd + 0.11), (u_ + (t0 - 30) / 32, bd + 0.01)])
            if i == 3: win(K, 0, 18.6, 6.6, 6.8)
        if i == 0:
            for x in (19.0, -12.5): win(K, x, 19.0, 6.6, 6.4, bars=(2, 1))
    side(K, 0, ox, -D + 0.1)                                                   # the double doors
    K.box((0.9, -0.35, 14), (12.6, 0.5, 20), "wood", SEAL(1), 0, skip="y+ z-"); 
    for x in (-5.8, 7.6): K.box((x, -0.95, 14.1), (1.6, 2.2, 20.4), "wood", DK, 0.25, skip="y+ z-", jit=0.04, grain=2)
    K.box((0.9, -1.1, 24.9), (16.4, 2.6, 1.9), "wood", DK, 0.3, skip="y+", jit=0.06)
    for s in (-1, 1):
        cx = 0.9 + s * 3.0
        for q in range(3): plank(K, (cx + (q - 1) * 1.9, -0.5, 13.9), 1.8, 19.4, 0.7, (1.06, 0.84, 0.62), tone=0.1, jit=0.02)
        for z in (6.6, 21.2): plank(K, (cx, -1.1, z), 5.6, 1.5, 0.45, W9)
        K.beam((cx - s * 2.2, -1.35, 7.5), (cx + s * 2.2, -1.35, 20.3), 0.5, 1.3, col=W9, bev=0.12)
        for z in (6.6, 21.2): strap(K, cx + s * 2.7, cx - s * 1.0, z, -1.5, 0.7)
        K.tube([(0.9 + s * 0.8 + 0.1 * s, -1.4 - 0.45 * math.sin(t * math.pi), 12.4 + 2.6 * t) for t in (0, 0.25, 0.75, 1)], 0.2, 4, "metal", STEEL)
    # the shop board over the right window: a hammer and tongs painted on it, on two irons
    K.box((13 + 6, -2.9, 26.8), (12.4, 0.8, 4.0), "wood", OCHRE, 0.25, jit=0.05, grain=0); K.box((19, -3.35, 26.8), (6.0, 0.15, 0.7), "wood", (0.35, 0.26, 0.2), 0, rot("y", 0.5)); K.box((16.6, -3.4, 25.7 + 2.6), (1.6, 0.2, 2.2), "wood", (0.42, 0.42, 0.46), 0, rot("y", 0.5)); K.box((19, -3.35, 26.8), (6.0, 0.15, 0.6), "wood", (0.35, 0.26, 0.2), 0, rot("y", -0.5))
    for s in (-1, 1): K.beam((19 + s * 4.6, -0.8, 29.4), (19 + s * 4.6, -2.8, 28.9), 0.35, 0.35, "metal", IRON, 0)
    # the shed roof: three wide sheets, purlins and rafters under it, a fascia
    L = math.hypot(44, 8); slope(K, ox, D + 3, 39.4, ang, -1)
    for q, (a, b) in enumerate(((-28.1, -9.0), (-9.8, 9.8), (9.0, 28.1))): corr(K, a, b, 0, L, 3.2, 0.36, 0.75 + (0.22 if q == 1 else 0), 2)
    for y in (0.4, 15, 30, L - 0.5): K.box((0, y, 0.0), (55.6, 1.4, 1.2), "wood", DK, 0.2, skip="", grain=0)
    for q in range(7): x = -24.5 + q * 8.17; K.box((x, L - 3.0, -0.9), (1.3, 6.4, 1.3), "wood", W9, 0.2, grain=1, jit=0.04)                   # rafter tails over the front
    for s in (-1, 1): K.box((s * 28.0, L / 2, 0.1), (0.8, L + 0.4, 2.0), "wood", W9, 0.2, grain=1, jit=0.04)
    K.tile((14, 20, 1.2), 8.0, 7.0, 0.2, "metal", RUST, 0.15, rot("z", 0.05)); [K.stud((14 + a * 3.4, 20 + b * 2.9, 1.4), (0, 0, 1), 0.3, STEEL) for a in (-1, 1) for b in (-1, 1)]
    K.x = None
    # the lean-to forge on the right
    lx = ox + W + 7
    for sy in (-1, 1):
        K.box((lx + 5, sy * 12, 8), (1.9, 1.9, 16), "wood", DK, 0.3, skip="z- z+", jit=0.06); K.box((lx + 5, sy * 12, 0.5), (3.2, 3.2, 1.4), "stone", W1, 0.35, skip="z-", jit=0.06); K.beam((lx + 5, sy * 11.6, 12.0), (lx + 5, sy * 7.6, 16.4), 0.9, 1.0, col=DK, bev=0.15)
    K.box((lx + 5, 0, 17.0), (1.7, 28.4, 1.7), "wood", DK, 0.25, jit=0.05)
    la = math.atan2(3.0, 14.0); c_, s_ = math.cos(la), math.sin(la); K.x = (np.stack([np.cross(A((c_, 0, -s_)), A((s_, 0, c_))), A((c_, 0, -s_)), A((s_, 0, c_))], 1), A((ox + W, 0, 21.6)))
    corr(K, -14.2, 14.2, 0, 14.6, 3.2, 0.34, 0.3, 1); [K.box((x, 7.2, -0.6), (1.1, 14.4, 1.1), "wood", W9, 0.15, grain=1) for x in (-12, -4, 4, 12)]
    K.x = None; K.box((lx, -4, 1.8), (12.0, 22.0, 3.6), "stone", (0.6, 0.56, 0.50), 0.3, skip="z- x-")
    for cx, cy, w, h in ((-3.2, -11.4, 5.0, 6.4), (2.8, -11.0, 5.6, 7.4), (-2.6, -4.4, 6.2, 6.6), (3.6, -4.0, 4.4, 5.6), (-3.4, 3.0, 4.8, 7.0), (2.4, 3.2, 6.6, 7.6)): K.tile((lx + cx, cy, 3.5), w - 0.3, h - 0.3, 0.5, "stone", W1, 0.3, I3, 0.12, 0.13)
    K.lathe((lx, -6, 4.0), [(2.1, 0), (1.7, 1.0), (1.75, 4.6), (0, 4.6)], 8, "wood", W9, sharp=(2,), jit=0.05, cols=[W9] * 3 + [WL])                                   # the anvil on its stump
    K.box((lx, -6, 8.95), (3.0, 2.2, 0.8), "metal", BLACK, 0.2); K.box((lx, -6, 9.7), (1.7, 1.2, 1.0), "metal", BLACK, 0.1, skip="z- z+"); K.box((lx + 0.3, -6, 10.7), (4.2, 2.0, 1.3), "metal", IRON, 0.2); K.lathe((lx - 1.7, -6, 10.85), [(0.6, 0), (0, 2.0)], 6, "metal", IRON, rot("y", -math.pi / 2))
    barrel(K, lx, 4.0, 3.8, 2.6, 6.2, lid=(0.30, 0.46, 0.52))
    side(K, math.pi / 2, ox + W + 0.1, 0)                                      # tools on the wall
    K.box((-6, -1.0, 15.2), (9.0, 0.7, 1.2), "wood", W9, 0.12, skip="y+")
    for q, (l, w, h) in enumerate(((5.0, 2.0, 1.1), (6.2, 0.7, 2.0), (4.6, 2.4, 0.8), (5.6, 0.8, 0.8))): x = -9.2 + q * 2.1; K.box((x, -1.5, 14.8 - l / 2), (0.4, 0.4, l), "wood", W1, 0.05, grain=2); K.box((x, -1.5, 14.6 - l), (w, 0.7, h), "metal", IRON, 0.12)
    K.x = None                                                                 # the vent stack, its cowl and stays
    K.lathe((-21, 8, 35.4), [(3.0, 0), (1.75, 1.2), (1.75, 11.0), (2.1, 11.1), (2.1, 11.6)], 8, "metal", IRON); K.lathe((-21, 8, 47.0), [(1.1, -0.8), (1.1, 0.2), (3.0, 0.1), (0.5, 1.8), (0, 1.8)], 9, "metal", RUST, sharp=(1, 2))
    for a in (0.6, 2.7, 4.8): K.rod((-21 + math.cos(a) * 1.7, 8 + math.sin(a) * 1.7, 44.0), (-21 + math.cos(a) * 6.5, 8 + math.sin(a) * 6.5, 36.6 + math.sin(a) * 1.2), 0.12, None, 3, "metal", STEEL, (0, 0))

@model("market_stall_b13", ao=0.3)
def market_stall(K):
    r = K.r; K.minb = 1.5
    for sx in (-1, 1):
        for sy in (-1, 1):
            h = 23.4 if sy > 0 else 19.0; x, y = sx * 14.5, sy * 8.5; K.lathe((x, y, 0), [(1.25, 0), (1.15, 1.6), (0.88, 2.2), (0.82, h)], 6, "wood", DK, jit=0.06); K.beam((x, y - sy * 0.4, h - 5), (x, y - sy * 4.6, h - 1.2 + sy * 0.0), 0.7, 0.8, col=DK, bev=0.12)
    for y, z in ((-8.5, 18.6), (8.5, 22.8)): K.box((0, y, z), (30.8, 1.1, 1.3), "wood", DK, 0.2, jit=0.06, grain=0)
    K.box((0, -6.0, 4.5), (27.8, 4.4, 8.8), "wood", W9, 0, skip="z- z+")                                                             # the counter: upright boards, a kick rail, a worn top
    side(K, 0, 0, -8.35); clad(K, -14, 14, 0.4, 8.9, 9, 0.45, up=True); K.box((0, -0.6, 1.2), (28.6, 0.7, 1.5), "wood", DK, 0.15, skip="y+", jit=0.05); K.box((0, -0.6, 8.2), (28.6, 0.6, 1.1), "wood", DK, 0.15, skip="y+", jit=0.05)
    side(K, math.pi, 0, -3.7); clad(K, -14, 14, 0.4, 8.9, 3, 0.4)
    K.x = None
    for y, w in ((-7.7, 2.9), (-4.9, 2.7)): K.box((0, y, 9.4), (30.2 + r.uniform(-0.3, 0.3), w, 1.0), "wood", W1, 0.25, jit=0.06, grain=0)
    K.box((0, 8.0, 6.2), (28.0, 0.8, 12.4), "wood", W9, 0, skip="z-"); [K.box((s * 13.8, 6.9, 6.2), (0.9, 3.2, 12.4), "wood", DK, 0.15, skip="z-", grain=2) for s in (-1, 1)]      # the back shelves
    for z in (3.6, 7.6, 12.0): K.box((0, 6.8, z), (28.4, 3.4, 0.7), "wood", W1, 0.15, jit=0.05, grain=0)
    for q in range(5):
        x, z = (-10.4 + q * 9.4 if q < 3 else -9 + (q - 3) * 15) + r.uniform(-0.6, 0.6), 7.95 if q > 3 else 12.35; w = r.uniform(1.0, 1.4); h = r.uniform(2.3, 3.2) if z > 9 else 2.6; c = ((1.15, 0.78, 0.58), (0.62, 0.86, 0.92), (1.3, 1.16, 0.90), (0.72, 0.95, 0.66))[(q * 3 + 1) % 4]
        K.lathe((x, 6.6, z), [(w * 0.7, 0), (w, h * 0.45), (w * 0.55, h * 0.82), (w * 0.7, h), (0, h - 0.3)], 6, "wood", c, uv=0.5)
    for q in range(2): K.rock((-6 + q * 11.0, 6.7, 4.6), (2.2, 1.3, 1.1), "cloth", (1, 0.88, 0.66), 0.16, 0, -0.55)                              # flour sacks
    cols = ((1.5, 0.42, 0.34), (1.6, 0.98, 0.42), (0.70, 1.08, 0.46), (1.55, 1.36, 0.56))
    for k in range(4):                                                        # four slatted crates, tipped to the buyer, heaped with fruit
        x = -10.5 + k * 7; K.x = (rot("x", 0.20), A((x, -6.2, 10.4))); K.box((0, 0, 0.35), (6.0, 4.6, 0.5), "wood", W9, 0, skip="z-")
        for s in (-1, 1):
            K.box((0, s * 2.3, 1.2), (6.3, 0.35, 1.5), "wood", WL, 0.08, jit=0.05, grain=0); K.box((s * 3.05, 0, 1.2), (0.35, 4.4, 1.5), "wood", WL, 0.08, jit=0.05, skip="y- y+")
        for q in range(6): fruit(K, (-1.9 + (q % 3) * 1.9 + r.uniform(-0.15, 0.15), -1.1 + (q // 3) * 2.1 + r.uniform(-0.2, 0.2), 1.7 + r.uniform(0, 0.4)), (1.1, 1.1, 1.0) if k != 3 else (0.75, 1.35, 0.7), mul(cols[k], r.uniform(0.85, 1.1)))
    K.x = None                                                                # the awning: a striped canvas that sags between its rails, a scalloped edge
    n = 11; zf = lambda v, u: 24.4 - 5.0 * v - 0.75 * math.sin(v * math.pi) + 0.25 * math.cos(u * tau * 3)
    P = lambda u, v: (-16.5 + 33 * u, 9.5 - 22.0 * v, zf(v, u)); uv = lambda u, v, p: (0.03 + u * 1.375, v)
    K.skin(P, 12, 5, "canvas", W1, uvf=uv, side=-1)
    for q in range(n):
        x0 = -16.5 + q * 3.0; u = lambda x: 0.03 + (x + 16.5) / 33 * 1.375; pts = [(x0, -12.55, zf(1, (x0 + 16.5) / 33)), (x0 + 3, -12.55, zf(1, (x0 + 19.5) / 33))] + [(x0 + 1.5 + 1.5 * math.cos(t), -12.75, 18.3 - 1.4 * math.sin(t)) for t in (0, 0.9, 1.57, 2.24, math.pi)]; K.poly(pts, (0, -1, 0.1), "canvas", W9, uv=[(u(p[0]), 0.3 + p[2] / 40) for p in pts])
    K.rod((-16.4, -12.4, 19.3), (16.4, -12.4, 19.3), 0.3, None, 5, "wood", DK)
    for s in (-1, 1): K.beam((s * 14.5, -8.5, 16.4), (s * 14.5, -12.2, 19.0), 0.6, 0.6, col=DK, bev=0.1)
    K.box((0, -12.6, 14.6), (9.0, 0.7, 3.8), "wood", DK, 0.2); K.box((0, -13.0, 14.6), (7.8, 0.2, 2.8), "wood", (0.30, 0.42, 0.38), 0)            # the price board, chalked
    for z, a, w in ((15.4, -0.6, 5.0), (14.6, 0.4, 5.6), (13.8, -1.2, 3.4)): K.box((a, -13.12, z), (w, 0.06, 0.22), "wood", CREAM, 0)
    for s in (-3.8, 3.8): K.rod((s, -12.6, 16.4), (s, -12.45, 19.2), 0.12, None, 4, "wood", (0.4, 0.38, 0.36), (0, 0))

@model("watchtower_b13", ao=0.3, reach=6.0)
def watchtower(K):
    r = K.r; K.minb = 1.35; P = 30.0; leg = lambda z: 10.5 - (z - 2) / 41.0 * 2.5
    for sx in (-1, 1):
        for sy in (-1, 1):
            K.box((sx * 10.5, sy * 10.5, 0.7), (4.4, 4.4, 1.7), "stone", W9, 0.35, skip="z-", jit=0.10); K.box((sx * 10.5, sy * 10.5, 2.0), (3.5, 3.5, 1.2), "stone", W1, 0.35, jit=0.10)
            K.beam((sx * 10.5, sy * 10.5, 2.0), (sx * 8.0, sy * 8.0, 43.4), 2.1, 2.1, col=DK, bev=0.35, up=(sx, sy, 0.0))
            for z in (4.0, 27.8): c = leg(z); K.box((sx * c, sy * c, z), (2.7, 2.7, 1.0), "metal", IRON, 0.12, skip="z- z+")
    for (z0, z1) in ((4.5, 14.5), (16.0, 27.0)):                               # two storeys of braces, bolted where they cross, a girt between
        a, b = leg(z0), leg(z1)
        for i, (rz, sx, sy) in enumerate(FACES):
            K.x = (rot("z", rz), A((0, 0, 0.0))); y0, y1 = -a, -b
            if not (i == 0 and z0 < 5): K.beam((-a, y0 - 0.5, z0), (b, y1 - 0.5, z1), 0.8, 1.2, col=W1, bev=0.15); K.beam((a, y0 + 0.4, z0), (-b, y1 + 0.4, z1), 0.8, 1.2, col=W1, bev=0.15); K.stud((0, -(a + b) / 2 - 0.95, (z0 + z1) / 2), (0, -1, 0), 0.5, IRON)
            c = leg(15.2)
            if z0 < 5: K.box((0, -c, 15.2), (2 * c, 1.2, 1.4), "wood", DK, 0.2, skip="x- x+", jit=0.04)
    K.x = None                                                                # the platform: joists, boards of their own length
    for y in (-8.2, 0, 8.2): K.box((0, y, P - 1.7), (22.8, 1.4, 1.6), "wood", DK, 0.2, jit=0.04)
    for q in range(8): K.box((-9.7 + q * 2.77, 0, P - 0.1), (2.66, 22.6 + r.uniform(-0.5, 0.3), 1.4), "wood", W1, 0.2, jit=0.05, grain=1, tone=0.13)
    for i, (rz, sx, sy) in enumerate(FACES):                                  # the railing; the front has the hatch the ladder comes through
        K.x = (rot("z", rz), A((0, 0, 0.0))); xs = ((-10.6, -3.2), (3.2, 10.6)) if i == 0 else ((-10.6, 10.6),)
        for a, b in xs:
            K.box(((a + b) / 2, -10.6, P + 6.5), (b - a, 1.3, 0.9), "wood", W1, 0.2, jit=0.05, grain=0); K.box(((a + b) / 2, -10.6, P + 2.2), (b - a, 0.7, 0.8), "wood", DK, 0.12, skip="x- x+", grain=0); n = 2 if i == 0 else 6
            for q in range(n): x = a + (b - a) * (q + 1) / (n + 1); K.box((x, -10.6, P + 4.2), (0.7, 0.55, 3.8), "wood", W1, 0.1, skip="z- z+", grain=2, jit=0.03)
            for x in ((a, b) if i == 0 else (a,)): K.box((x, -10.6, P + 3.8), (1.2, 1.2, 6.8), "wood", DK, 0.2, skip="z-", jit=0.03, grain=2)
    K.x = None; zr, tip = P + 13.0, P + 22.0                                  # the tin hat: four sheets on rafters, hips capped
    for i, (rz, sx, sy) in enumerate(FACES):
        K.x = (rot("z", rz), A((0, 0, 0.0))); n = 10; a = 12.6; X, U, C, I = [], [], [], []
        for q in range(n * 2 + 1): u = -1 + q / n; w = 0.22 * math.cos(q * math.pi); d = abs(u); X += [(u * a, -a - w * 0.7, zr - 0.2 + w), (u * a, -a * d - 0.02, zr + (tip - zr) * (1 - d) + w * (0.8 if 0 < d < 1 else 0))]; e = 0.6 + 0.4 * r.random(); U += [(u * a / 16 * 0.5 + 0.5, 0.98), (u * a / 16 * 0.5 + 0.5, 0.98 - 0.45 * (1 - d))]; C += [(1.0 * e, 0.70 * e, 0.52 * e) if q % 3 == 0 else W9, W1]
        for q in range(n * 2): I += [q * 2, q * 2 + 2, q * 2 + 3, q * 2, q * 2 + 3, q * 2 + 1]
        K.add("tin", X, [norm((0, -(tip - zr), a))] * len(X), U, C, I); K.poly([(-a, -a, zr - 0.5), (a, -a, zr - 0.5), (0, 0, tip - 0.6)], (0, 0.5, -1), "wood", SEAL(1.7))
        K.box((0, -8.0, 42.6), (17.4, 1.3, 1.4), "wood", DK, 0.2, skip="x- x+"); K.beam((-a - 0.05, -a - 0.05, zr + 0.25), (0, 0, tip + 0.35), 0.9, 0.5, "metal", RUST, 0.12, up=(0, 0, 1))
        if i % 2 == 0: K.beam((-7.7, -8, 38.4), (-3.6, -8, 42.2), 0.8, 0.8, col=DK, bev=0.12); K.beam((7.7, -8, 38.4), (3.6, -8, 42.2), 0.8, 0.8, col=DK, bev=0.12)
    K.x = None; K.lathe((0, 0, tip - 0.4), [(1.3, 0), (0.9, 0.7), (0.3, 1.0), (0.22, 4.1), (0, 4.1)], 6, "metal", IRON); K.lathe((0, 0, tip + 1.2), [(0, -0.5), (0.5, 0), (0, 0.5)], 6, "metal", BRASS)
    K.box((0.5, 0, tip + 3.0), (4.6, 0.2, 0.3), "metal", IRON, 0); K.poly([(2.6, 0, tip + 2.2), (4.0, 0, tip + 3.0), (2.6, 0, tip + 3.7)], (0, -1, 0), "metal", IRON); K.poly([(-3.2, 0, tip + 2.1), (-1.6, 0, tip + 2.8), (-1.6, 0, tip + 3.2), (-3.2, 0, tip + 3.7), (-2.6, 0, tip + 3.0)], (0, -1, 0), "metal", RUST)      # the vane
    K.box((0, 0, 41.7), (1.6, 17.0, 1.4), "wood", DK, 0.2, skip="y- y+", grain=1); K.lathe((0, 0, P + 7.2), [(1.9, 0), (1.55, 0.5), (1.2, 2.2), (0.7, 3.2), (0.25, 3.4), (0.25, 4.4)], 9, "metal", BRASS, cols=[mul(BRASS, 1.1)] + [BRASS] * 5); K.rod((0, 0, P + 5.6), (0, 0, P + 8), 0.2, None, 4, "metal", IRON); gem(K, (0, 0, P + 6.9), 0.5, IRON, "metal")
    for s in (-1, 1): K.beam((s * 2.4, -12.7, 0), (s * 2.4, -10.3, P + 5.4), 0.9, 0.9, col=DK, bev=0.15)                                          # the ladder, its rails tall enough to hold on to
    for q in range(11): t = (q + 0.5) / 11; K.rod((-2.8, -12.7 + 2.1 * t, P * t), (2.8, -12.7 + 2.1 * t, P * t), 0.36, None, 5, "wood", WL)
    K.box((6.6, 6.2, P + 2.1), (4.6, 4.2, 3.0), "wood", W1, 0.2, rot("z", 0.2), jit=0.06); K.box((6.6, 6.2, P + 3.8), (5.0, 4.6, 0.5), "wood", DK, 0.12, rot("z", 0.2)); lantern(K, (-5.6, -8.0, P + 7.6), 1.0, 1.4)

@model("greenhouse_b13", ao=0.3, rays=0.4)
def greenhouse(K):
    r = K.r; K.minb = 1.5; W, D, k0, z1 = 19.0, 13.0, 5.0, 24.0; zr = 33.4; F = "metal"; FC = (0.86, 0.98, 0.92)      # the frame: painted iron
    K.box((0, 0, 2.4), (38, 26, 4.8), "brick", W1, 0.1, skip="z- z+", plain=False, tone=0)
    for a, sx, sy in FACES:                                                    # coping stones on the knee wall
        h = W if sx == 0 else D; side(K, a, sx * W, sy * D); n = 5 if sx == 0 else 3; w = 2 * (h + 0.4) / n
        for q in range(n):
            x = -h - 0.4 + (q + 0.5) * w
            if not (sy < 0 and abs(x) < 4.4): K.box((x, 0, 5.1), (w - 0.12, 1.9, 1.0), "stone", W1, 0.2, jit=0.05)
        m = 6 if sx == 0 else 4; pw = 2 * h / m
        for q in range(m):                                                     # panes: two rows, each with its own tone, the plants' green behind the lower one
            x0 = -h + q * pw
            for z0, zz, lo in ((5.5, 14.4, 1), (14.4, 24.0, 0)):
                if sy < 0 and q in (2, 3) and lo: continue
                t = r.uniform(0.86, 1.1); g = r.uniform(0.35, 1.0) if lo else 0; o = r.uniform(-0.06, 0.06); base = A((t, t, t)); lf = A((0.62, 0.95, 0.42)) * t; low = base * (1 - g) + lf * g; u = r.uniform(0, 0.4)
                K.add("glass", [(x0, o, z0), (x0 + pw, -o, z0), (x0 + pw, -o, zz), (x0, o, zz)], [(0, -1, 0)] * 4, [(u, 0.95), (u + 0.6, 0.95), (u + 0.6, 0.1), (u, 0.1)], [low, low, base, base], [0, 1, 2, 0, 2, 3])
        for q in range(m + 1): K.box((-h + q * pw, -0.1, 14.6), (0.8, 0.9, 18.6) if 0 < q < m else (1.3, 1.3, 18.8), F, FC, 0.15, skip="z- z+", grain=2)
        for z in (14.4, 24.1): K.box((0, -0.15, z), (2 * h + 1.0, 1.1, 0.8 if z < 20 else 1.3), F, FC, 0.15, grain=0)
        for q in range(m):
            for g in (-1, 1): xa, xb = -h + (q + 0.5) * pw + g * pw * 0.46, -h + (q + 0.5) * pw; K.poly([(xa, -0.3, 23.6), (xb, -0.3, 23.6), (xa, -0.3, 20.8)], (0, -1, 0), F, FC)      # the little arches of a Victorian house
        if sx:                                                                 # the glazed gable ends (left, right), a sunburst of bars
            K.poly([(-h, 0, 24.2), (h, 0, 24.2), (0, 0, zr)], (0, -1, 0), "glass", W1, uv=[(0.0, 0.9), (0.9, 0.9), (0.45, 0.1)])
            for t in (0.6, 1.1, math.pi / 2, math.pi - 1.1, math.pi - 0.6): l = {0: 9.2}.get(round(abs(t - math.pi / 2) * 10), 8.4 if abs(t - math.pi / 2) < 0.6 else 8.6); K.beam((0, -0.15, 24.4), (math.cos(t) * l, -0.15, 24.4 + min(math.sin(t) * l, (h - abs(math.cos(t) * l)) * (zr - 24.2) / h)), 0.5, 0.5, F, FC, 0)
    ang = math.atan2(zr - 23.7, D + 0.9); L = math.hypot(zr - 23.7, D + 0.9)
    for sg in (-1, 1):
        slope(K, 0, 0, zr + 0.2, ang, sg)
        for q in range(6):
            for j in range(2):
                t = r.uniform(0.9, 1.12); x0 = -19.6 + q * 6.533; y0 = j * L / 2; lf = 0.18 * j; u = r.uniform(0, 0.4); K.add("glass", [(x0, y0, lf), (x0 + 6.53, y0, lf), (x0 + 6.53, y0 + L / 2 + 0.3, lf + 0.05), (x0, y0 + L / 2 + 0.3, lf + 0.05)], [(0, 0, 1)] * 4, [(u, 0.1), (u + 0.5, 0.1), (u + 0.5, 0.9), (u, 0.9)], [mul(W1, t)] * 4, [0, 1, 2, 0, 2, 3])
        for q in range(7): K.box((-19.6 + q * 6.533, L / 2, 0.25), (0.8 if 0 < q < 6 else 1.2, L, 0.9), F, FC, 0.15, skip="z- y- y+", grain=1)
        K.box((0, L + 0.1, 0.0), (40.4, 0.9, 1.2), F, FC, 0.15, grain=0)
        if sg > 0: K.box((0, 2.9, 1.9), (12.6, 5.4, 0.3), "glass", (1.1, 1.1, 1.1), 0, rot("x", 0.34)); [K.box((x, 2.9, 2.0), (0.7, 5.8, 0.6), F, FC, 0, rot("x", 0.34)) for x in (-6.4, 0, 6.4)]; K.rod((0, 5.0, 0.2), (0, 5.2, 3.0), 0.2, None, 4, F, STEEL, (0, 0))      # the vent, propped open
    K.x = None; K.box((0, 0, zr + 0.6), (40.6, 1.5, 1.1), F, FC, 0.25, grain=0)
    for x in (-19.8, 19.8): K.lathe((x, 0, zr + 1.0), [(0.7, 0), (0.35, 0.4), (0.55, 0.9), (0, 1.2)], 6, F, BRASS)
    side(K, 0, 0, -D + 0.3); door(K, 0, 0.8, 8.0, 17.0, (0.60, 1.0, 0.72), n=3); K.poly([(-2.4, -1.15, 10.6), (2.4, -1.15, 10.6), (2.4, -1.15, 16.2), (-2.4, -1.15, 16.2)], (0, -1, 0), "glass", W1, uv=[(0.1, 0.9), (0.8, 0.9), (0.8, 0.1), (0.1, 0.1)])
    for x, w, h in ((0, 0.4, 5.6), (-2.6, 0.5, 6.2), (2.6, 0.5, 6.2)): K.box((x, -1.25, 13.4), (w, 0.4, h), "wood", (0.5, 0.86, 0.62), 0, skip="y+")
    for z in (10.4, 16.4): K.box((0, -1.25, z), (5.6, 0.4, 0.5), "wood", (0.5, 0.86, 0.62), 0, skip="y+")
    K.x = None; K.box((0, -13.9, 0.4), (9.5, 1.6, 0.9), "stone", W1, 0.3, skip="z-", jit=0.06)
    for q in range(3):                                                         # pots along the left wall
        y = -8 + q * 8.0; x = -20.9; s = (1.0, 0.86, 1.05)[q]; K.lathe((x, y, 0), [(1.35 * s, 0), (1.75 * s, 2.5 * s), (2.0 * s, 2.5 * s), (2.0 * s, 3.2 * s), (1.6 * s, 3.2 * s), (0, 2.9 * s)], 7, "brick", (1.1, 0.80, 0.66), cols=[(1.1, 0.8, 0.66)] * 5 + [(0.35, 0.26, 0.2)]); leaves(K, (x, y, 2.9 * s), 6, 2.4 if q != 1 else 1.9, 0.62, (0.62, 1.0, 0.5) if q != 1 else (0.9, 1.25, 0.6), 1.0, 0.35, 2, "wood")

@model("bike_garage_b13", ao=0.35, reach=7.0, rays=0.45)
def bike_garage(K):
    r = K.r; K.minb = 1.5; W, D, z0, zt = 18.0, 20.0, 4.0, 24.0; R = W + 1.4; zc = 21.0; e = 0.56
    K.box((0, 0, 2.0), (36.8, 40.8, 4.0), "stone", (0.6, 0.56, 0.5), 0, skip="z- z+")
    for a, sx, sy in FACES:
        h = W if sx == 0 else D; side(K, a, sx * (W + 0.35), sy * (D + 0.35)); rubble(K, -h - 0.5, h + 0.5, 0, 4.0, 1, 0, -1, 0.5, 6.5, 10.0)
        side(K, a, sx * W, sy * D); n = 3 if sx == 0 else 4; w = 2 * h / n                                                                     # overlapped wall sheets, each a little different
        for q in range(n):
            x0, x1 = -h + q * w - 0.4, -h + (q + 1) * w + 0.4; t = r.uniform(0.86, 1.08); y = -0.05 - 0.22 * (q % 2); u = r.uniform(0, 1)
            K.add("tin", [(x0, y, z0 - 0.3), (x1, y, z0 - 0.3), (x1, y, zt), (x0, y, zt)], [(0, -1, 0)] * 4, [(u, 0.98), (u + w / 32, 0.98), (u + w / 32, 0.40), (u, 0.40)], [(0.86 * t, 0.70 * t, 0.58 * t)] * 2 + [(t, t, t)] * 2, [0, 1, 2, 0, 2, 3])
        for q in range(n + 1):
            x = -h + q * w; 
            if sy < 0 and 0 < q < n: continue
            K.box((x, -0.55, 14), (1.5, 1.3, 20.0), "metal", IRON, 0.2, skip="y+ z- z+", grain=2); [K.stud((x, -1.2, z), (0, -1, 0), 0.34, STEEL) for z in (6, 22)]
    K.x = None; n = 9; m = 24                                                 # the vault: one bent, corrugated skin, straps round it, end ribs
    arc = lambda u, o=0: (-math.cos(u * math.pi) * (R + o), zc + math.sin(u * math.pi) * (R + o) * e - 0.6 * (abs(2 * u - 1) ** 6))
    def f(u, v): o = 0.34 * math.cos(v * m / 2 * tau); x, z = arc(u, o); return (x, 22.2 - 44.0 * v, z)
    def c(u, v): t = abs(2 * u - 1); k = 0.9 + 0.12 * math.sin(v * 31) * math.sin(u * 9 + 2); s = max(0, t - 0.72) * 2.6; return tuple(A((k, k, k)) * (1 - s) + A((0.98, 0.66, 0.48)) * s)
    K.skin(f, n, m, "tin", W1, uvf=lambda u, v, p: (v * 44 / 32 * 1.0, u * 1.2), colf=c, side=-1)
    for y in (22.2, 21.4, 7.2, -7.2, -21.4, -22.2):
        if abs(y) in (21.4,): continue
        P = [arc(q / 10, 0.45) for q in range(11)]; Q = [arc(q / 10, -1.0) for q in range(11)]; s = 1.0
        for a_, b_, nn in ((-s / 2, s / 2, None),): K.add("metal", [(x, y + a_, z) for x, z in P] + [(x, y + b_, z) for x, z in P], [norm((x, 0, z - zc)) for x, z in P] * 2, [(q * 0.12, 0.3) for q in range(11)] + [(q * 0.12, 0.33) for q in range(11)], IRON, [t for q in range(10) for t in (q, q + 1, q + 12, q, q + 12, q + 11)])
        if abs(y) > 20: g = 1 if y > 0 else -1; K.add("metal", [(x, y + g * s / 2, z) for x, z in P] + [(x, y + g * s / 2, z) for x, z in Q], [(0, g, 0)] * 22, [(q * 0.12, 0.3) for q in range(11)] + [(q * 0.12, 0.33) for q in range(11)], IRON, [t for q in range(10) for t in (q, q + 1, q + 12, q, q + 12, q + 11)])
    for g in (-1, 1):
        K.x = None                                                            # the end walls under it, a round louvred vent at the back
        P = [(max(-W, min(W, math.cos(q / 18 * math.pi) * (R - 0.1))), g * D, zc + math.sin(q / 18 * math.pi) * (R - 0.1) * e) for q in range(19)]; P = [p for p in P if p[2] >= 23.6]; P = [(W, g * D, 23.6)] + P + [(-W, g * D, 23.6)]; K.poly(P, (0, g, 0), "tin", (0.9, 0.88, 0.86)); side(K, 0 if g < 0 else math.pi, 0, g * D); K.box((0, -0.6, 24.0), (37.4, 1.3, 1.4), "metal", IRON, 0.2, skip="y+")
        K.lathe((0, -0.1, 28.4), [(2.6, 0), (2.6, 0.6), (2.1, 0.6), (2.1, 0.2), (0, 0.2)], 10, "metal", STEEL, np.stack([A((1, 0, 0)), A((0, 0, 1)), A((0, -1, 0))], 1), cols=[STEEL] * 3 + [SEAL(1)] * 2) if g > 0 else None
    side(K, 0, 0, -D)                                                         # the roller door: rails, its drum box, the curtain half up, dark inside
    K.poly([(-11, -0.45, 4), (11, -0.45, 4), (11, -0.45, 18), (-11, -0.45, 18)], (0, -1, 0), "metal", (0.12, 0.12, 0.14)); K.box((0, -1.4, 3.9), (22.6, 3.0, 0.5), "metal", IRON, 0.1, skip="y+ z-")
    for s in (-1, 1): K.box((s * 11.8, -1.1, 12.4), (1.9, 2.2, 17.0), "metal", IRON, 0.2, skip="y+ z-", grain=2); K.box((s * 11.8, -2.35, 5.4), (2.0, 0.3, 2.6), "metal", (1.8, 1.4, 0.4), 0, skip="y+")
    for q in range(6): K.box((0, -1.2 + 0.05 * (q % 2), 10.1 + q * 1.38), (21.6, 0.6, 1.34), "metal", (1.0, 1.04, 1.1) if q else (0.7, 0.7, 0.75), 0.25, skip="x- x+ y+", grain=0, tone=0.05)
    K.box((0, -1.5, 9.1), (21.8, 1.1, 0.8), "metal", (1.6, 1.25, 0.4), 0.15, skip="y+"); K.lathe((-11.6, -2.1, 20.0), [(0, 0), (1.9, 0), (1.9, 23.2), (0, 23.2)], 9, "metal", STEEL, rot("y", math.pi / 2), sharp=(1, 2)); K.tube([(-3, -1.9, 9.1), (-2.6, -2.7, 9.1), (2.6, -2.7, 9.1), (3, -1.9, 9.1)], 0.22, 4, "metal", STEEL)
    K.box((0, -2.6, 25.9), (17.0, 1.0, 4.4), "cloth", (0.32, 0.54, 0.70), 0.25, jit=0.04, grain=0)                                                               # the sign: a wheel with a wing on each side
    Rz = np.stack([A((1, 0, 0)), A((0, 0, 1)), A((0, -1, 0))], 1); K.lathe((0, -3.12, 25.9), [(1.7, 0), (1.7, 0.2), (1.1, 0.2), (1.1, 0)], 10, "cloth", W1, Rz); K.lathe((0, -3.12, 25.9), [(0.4, 0), (0.4, 0.2), (0, 0.2)], 6, "cloth", W1, Rz)
    for s in (-1, 1): [K.box((s * (4.4 + 0.5 * q), -3.18, 26.9 - q * 0.95), (4.6 - q * 1.1, 0.12, 0.5), "cloth", W1, 0, skip="y+") for q in range(3)]
    K.x = None
    for q, (x, y, h, col) in enumerate(((-22, -12, 7.0, (0.62, 0.98, 0.66)), (-22, -6.5, 7.0, (1.4, 0.6, 0.42)), (-26.5, -9, 7.0, (0.62, 0.98, 0.66)))):
        K.lathe((x, y, 0), [(2.3, 0), (2.3, 2.2), (2.5, 2.45), (2.3, 2.7), (2.3, 4.4), (2.5, 4.65), (2.3, 4.9), (2.35, h), (2.0, h - 0.2), (0, h - 0.2)], 8, "metal", col, cols=[mul(col, 0.8)] + [col] * 6 + [mul(col, 1.1)] + [mul(col, 0.7)] * 2); K.lathe((x + 1.0, y + 0.4, h - 0.2), [(0.4, 0), (0.4, 0.3), (0, 0.3)], 5, "metal", STEEL)
    for q in range(3): dx, dy = r.uniform(-0.3, 0.3), r.uniform(-0.3, 0.3); K.lathe((22.5 + dx, -14 + dy, q * 2.15 - 0.05), [(3.1, 0), (3.45, 1.05), (3.1, 2.1), (1.9, 2.05), (1.8, 0.4)], 10, "metal", (0.36, 0.36, 0.39))
    K.x = (rot("x", -0.22), A((22.6, -9.4, 0))); Ry = rot("x", -math.pi / 2); K.lathe((0, 1.0, 3.3), [(2.2, 0), (3.3, 0.1), (3.4, 0.9), (2.4, 1.1), (2.2, 0.0)], 12, "metal", (0.36, 0.36, 0.39), Ry); K.lathe((0, 1.2, 3.3), [(2.3, 0), (2.3, 0.7), (2.05, 0.7), (2.05, 0), (2.3, 0)], 12, "metal", STEEL, Ry); K.x = None      # a wheel against the wall

@model("ranch_gate_b13", ao=0.3, fit="x")
def ranch_gate(K):
    r = K.r; K.minb = 1.3
    for s in (-1, 1):
        K.lathe((s * 15, 0, 0), [(1.55, 0), (1.42, 8), (1.32, 16.4), (0.7, 17.4), (0, 17.6)], 8, "wood", DK, jit=0.07, sharp=(2,)); K.lathe((s * 15, 0, 12.6), [(1.42, -0.4), (1.7, 0), (1.42, 0.4)], 8, "wood", (1.2, 1.0, 0.66))
        for q in range(4): a = q / 4 * tau + 0.3; K.rock((s * 15 + math.cos(a) * 1.35, math.sin(a) * 1.3, 0.4), (0.95, 0.9, 1.0), "stone", W1 if q % 2 else W9, 0.2, 0, -0.4)
    K.rod((-17.0, 0, 16.9), (17.0, 0, 17.2), 0.62, 0.5, 7, "wood", W1, end=WL)                                                                  # the pole across the top
    x0, x1 = -13.0, 13.2
    for i, (z, w) in enumerate(((2.7, 2.0), (5.5, 1.9), (8.2, 1.8), (10.9, 2.0))): K.box(((x0 + x1) / 2, 0.15, z + r.uniform(-0.1, 0.1)), (x1 - x0, 0.9, w), "wood", W1, 0.2, rot("y", r.uniform(-0.006, 0.006)), jit=0.08, grain=0, tone=0.12)
    for x, w in ((x0 + 0.7, 1.8), (x1 - 0.7, 1.7), (0.1, 1.6)): K.box((x, -0.35, 6.9), (w, 0.9, 11.4), "wood", W9, 0.2, jit=0.06, grain=2)
    for a, b in (((-11.8, 2.0), (-0.6, 11.2)), ((0.8, 2.0), (12.0, 11.2))): K.beam((a[0], -0.4, a[1]), (b[0], -0.4, b[1]), 0.7, 1.5, col=WL, bev=0.15)
    for z in (2.7, 10.9): strap(K, x0 - 1.2, x0 + 6.0, z, -0.85, 0.9); K.lathe((x0 - 0.9, -0.5, z), [(0.45, -0.8), (0.45, 0.8), (0, 0.8)], 6, "metal", IRON)
    K.box((x1 - 0.2, -0.95, 7.4), (3.4, 0.5, 0.7), "metal", IRON, 0.1); K.tube([(x1 - 1.4, -1.0, 7.4), (x1 - 1.4, -1.7, 7.2), (x1 - 1.4, -1.8, 6.2)], 0.2, 4, "metal", STEEL)
    K.box((0, -0.55, 14.0), (13.0, 0.9, 3.4), "wood", (1.12, 0.92, 0.68), 0.25, jit=0.08, grain=0); K.box((0, -1.05, 14.0), (8.4, 0.12, 0.5), "wood", (0.36, 0.26, 0.2), 0, skip="y+")            # the name board
    for s in (-1, 1): K.tube([(s * 4.8, -0.55, 15.5), (s * 4.8, -0.3, 16.6)], 0.16, 4, "metal", IRON); K.box((s * 4.9, -1.05, 14.0), (0.9, 0.12, 0.9), "wood", (0.36, 0.26, 0.2), 0, rot("y", math.pi / 4), skip="y+")

@model("garden_wall_b13", ao=0.3, fit="xz", soft={"adobe": 0.3})
def garden_wall(K):
    r = K.r; K.minb = 1.3; ph = [r.uniform(0, 6) for _ in range(3)]; K.box((0, 0, 1.2), (32.0, 5.4, 2.5), "stone", (0.55, 0.50, 0.44), 0, skip="z-")
    for s in (-1, 1):
        rubble(K, -16.0, 16.0, 0.0, 2.6, 1, s * 2.65, s, 0.55, 4.0, 7.0)
        def f(u, v, s=s): x = -16.3 + 32.6 * u; b = math.sin(min(u, 1 - u) * math.pi) ** 0.3; return (x, s * (2.45 - 0.35 * v + b * (0.16 * math.sin(x * 0.55 + ph[0] + v * 3) + 0.10 * math.sin(x * 1.3 + ph[1]))), 2.4 + 10.8 * v)
        K.skin(f, 8, 3, "adobe", W1, uvf=lambda u, v, p: (p[0] / 32 * s, -p[2] / 32), colf=lambda u, v: tuple(A((1, 0.98, 0.96)) * (0.80 + 0.2 * min(1, v * 2.2))), side=-s * -1 if s < 0 else -1)
        F = YF if s < 0 else YB
        for q in range(3):                                                    # pierced lights: a tile frame, dark within, a cross of tile
            x = -4.6 + q * 4.6; K.tile((x, s * 2.2, 8.8), 3.3, 3.3, 0.55, "tile", (0.95, 0.80, 0.70), 0.35, F); K.poly([(x - 1.1, s * 2.82, 7.7), (x + 1.1, s * 2.82, 7.7), (x + 1.1, s * 2.82, 9.9), (x - 1.1, s * 2.82, 9.9)], (0, s, 0), "tile", SEAL(0.7)); K.tile((x, s * 2.84, 8.8), 1.15, 1.15, 0.1, "tile", W1, 0.2, F @ rot("z", math.pi / 4))
    for sx in (-1, 1): K.box((sx * 14.9, 0, 7.7), (3.0, 5.9, 11.4), "adobe", (0.92, 0.86, 0.80), 0.6, skip="z- z+", jit=0.12)                       # the end piers
    n = 14; w = 33.0 / n                                                      # the cap: laid barrel tiles, each its own height, a ridge of half pipes
    for s in (-1, 1):
        for q in range(n):
            x = -16.5 + (q + 0.5) * w; l = r.uniform(-0.15, 0.15); t = r.uniform(0.86, 1.08); P, Nn = [], []
            for y, z, k in ((0.2, 14.0, 0.92), (3.45 + l, 12.75, 1.0)):
                for j in range(4): a = math.pi * j / 3; P.append((x - math.cos(a) * w / 2 * k, s * y, z + math.sin(a) * 0.85 * k)); Nn.append(norm((-math.cos(a), s * 0.3, math.sin(a) + 0.2)))
            K.add("tile", P, Nn, [(j % 4 * 0.05 + 0.02 + (q % 7) * 0.14, 0.1 + 0.7 * (j // 4)) for j in range(8)], [mul((t, t, t), 0.70 if j % 4 in (0, 3) else 1.0) for j in range(8)], [v for j in range(3) for v in (j, j + 1, j + 5, j, j + 5, j + 4)]); K.poly([P[4], P[5], P[6], P[7]], (0, s, 0), "tile", SEAL(1.2))
    K.box((0, 0, 13.2), (32.6, 5.6, 0.9), "adobe", (0.8, 0.7, 0.62), 0, skip="z+")
    for q in range(8): K.lathe((-16.5 + q * 4.125, 0, 13.9), [(0.95, 0), (1.05, 4.2)], 4, "tile", mul(W1, r.uniform(0.88, 1.05)), np.stack([A((0, 1, 0)), A((0, 0, 1)), A((1, 0, 0))], 1), arc=(0, math.pi)); U = K.m["tile"][2]; U[-1] = U[-1] * (1, 1.5) + (0.12 * (q % 7), 0.75)

@model("street_lamp_b13", ao=0.3)
def street_lamp(K):
    K.box((0, 0, 0.7), (6.4, 6.4, 1.5), "stone", W9, 0.35, skip="z-", jit=0.05); K.box((0, 0, 2.1), (5.2, 5.2, 1.5), "stone", W1, 0.4, jit=0.05); M, C = "metal", (0.62, 0.72, 0.70)
    K.lathe((0, 0, 2.8), [(2.3, 0), (2.3, 0.6), (1.6, 1.4), (1.2, 3.4), (0.95, 4.2)], 7, M, C, sharp=(1,)); K.lathe((0, 0, 7.0), [(1.3, 0), (1.3, 0.6), (0.85, 0.9), (0.68, 22.8), (1.15, 23.5), (0.65, 24.2), (0.6, 26.2), (0.9, 26.7), (0, 28.5)], 7, M, C)
    for z in (15.0,): K.lathe((0, 0, z), [(0.8, -0.6), (1.2, 0), (0.8, 0.6)], 8, M, C)
    for s in (-1, 1):
        K.tube([(0, 0, 25.5), (s * 2.4, 0, 27.0), (s * 4.0, 0, 30.2), (s * 6.2, 0, 32.4), (s * 7.4, 0, 31.6)], [0.5, 0.45, 0.42, 0.4, 0.36], 5, M, C)                                    # a swan neck
        K.tube([(s * 1.0, 0, 32.2), (s * 2.6, 0, 33.0), (s * 3.6, 0, 32.2), (s * 3.2, 0, 31.2), (s * 2.4, 0, 31.6)], 0.24, 4, M, C)               # its scroll
        x = s * 7.4; K.lathe((x, 0, 24.6), [(0, 0), (0.7, 0.3), (0.5, 0.7), (1.7, 1.3), (1.75, 1.6)], 6, M, C); K.lathe((x, 0, 26.1), [(1.55, 0), (2.1, 3.9)], 6, "plaster", (1.6, 1.28, 0.62), flat=False)            # the lit glass
        K.lathe((x, 0, 29.8), [(2.3, 0), (2.4, 0.3), (1.4, 1.2), (0.6, 1.7), (0, 2.2)], 6, M, C, sharp=(1,))
        for q in range(6): a = q / 6 * tau; ca, sa = math.cos(a), math.sin(a); K.rod((x + ca * 1.66, sa * 1.66, 26.0), (x + ca * 2.2, sa * 2.2, 30.0), 0.2, None, 3, M, C, (0, 0))

@model("signpost_b13", ao=0.3)
def signpost(K):
    r = K.r; K.minb = 1.0
    for q in range(6): a = q / 6 * tau; K.rock((math.cos(a) * 2.5, math.sin(a) * 2.4, 0.5), (r.uniform(1.2, 1.6), 1.3, r.uniform(0.9, 1.4)), "stone", W1 if q % 2 else W9, 0.2, 0, -0.5)
    K.lathe((0, 0, 0), [(1.3, 0), (1.12, 10), (1.0, 26.8)], 7, "wood", DK, jit=0.08)
    for sg in (-1, 1): slope(K, 0, 0, 29.2, 0.62, sg); K.box((0, 1.9, -0.2), (6.4, 3.9, 0.5), "wood", (1.25, 0.72, 0.52), 0, tone=0.05, grain=0)
    K.x = None; K.box((0, 0, 26.9), (4.6, 0.8, 0.8), "wood", DK, 0.1); K.box((0, 0, 28.0), (0.9, 0.7, 2.0), "wood", DK, 0.1)
    for k, (z, a, L, col) in enumerate(((23.0, 0.2, 10.4, (0.94, 0.88, 0.76)), (18.6, 2.6, 10.4, (0.86, 0.36, 0.24)), (14.2, -0.9, 10.4, (0.34, 0.56, 0.70)))):       # three arrow boards, cut and painted, a dark edge, their words carved in
        K.x = (rot("z", a) @ rot("y", (0.03, -0.05, 0.04)[k]), A((0, 0, z))); u = r.uniform(0, 1); O_ = [(-1.6, -1.8), (L - 2.6, -1.95), (L, 0.05), (L - 2.4, 1.95), (-1.9, 1.85), (-1.1, 0.2)]; bd = 0.0625 + 0.125 * k
        for s in (-1, 1):
            y = s * 0.5; yy = -1.35 + y; K.poly([(p[0], yy, p[1]) for p in O_], (0, s, 0), "cloth", col, uv=[(u + p[0] / 32, bd + p[1] / 36) for p in O_])
        for m in range(6): p, q = O_[m], O_[(m + 1) % 6]; n = (q[1] - p[1], 0, p[0] - q[0]); K.add("cloth", [(p[0], -1.85, p[1]), (q[0], -1.85, q[1]), (q[0], -0.85, q[1]), (p[0], -0.85, p[1])], [norm(n)] * 4, [(u, bd), (u + 0.2, bd), (u + 0.2, bd + 0.03), (u, bd + 0.03)], mul(col, 0.6), [0, 1, 2, 0, 2, 3])
        x = 1.6
        for w in ((1.0, 1.4, 0.7), (1.5, 0.8, 1.0), (0.8, 1.0, 1.4))[k]: K.box((x + w / 2, -1.88, 0.1), (w, 0.1, 0.8), "wood", (0.30, 0.22, 0.18), 0, skip="y+"); x += w + 0.45
        for xx in (-0.5, 0.6): K.stud((xx, -1.85, 0.9 - (xx > 0) * 1.7), (0, -1, 0), 0.28, STEEL)
    K.x = None; K.tube([(1.3, 0.3, 9.6), (0.2, 1.4, 9.9), (-1.3, 0, 10.2), (0, -1.3, 10.0), (1.3, 0.3, 9.6)], 0.32, 4, "wood", (1.2, 1.0, 0.66))

@model("water_tank_b13_cpm6", ao=0.3)
def water_tank(K):
    r = K.r; K.minb = 1.4; Z = 22.0; lg = lambda z: 10.6 - 0.05 * z
    for sx in (-1, 1):
        for sy in (-1, 1): K.box((sx * 10.6, sy * 10.6, 0.8), (3.2, 3.2, 1.9), "stone", W1, 0.35, skip="z-", jit=0.08); K.beam((sx * 10.5, sy * 10.5, 1.6), (sx * lg(Z), sy * lg(Z), Z - 0.4), 2.1, 2.1, col=DK, bev=0.3, up=(sx, sy, 0))
    for a, sx, sy in FACES:
        K.x = (rot("z", a), A((0, 0, 0.0))); y = lambda z: -lg(z); K.box((0, y(11.4), 11.4), (2 * lg(11), 1.2, 1.5), "wood", DK, 0.2, skip="x- x+", jit=0.05)
        for z0, z1 in ((2.6, 10.8), (12.2, 20.8)): K.beam((-lg(z0), y(z0) - 0.3, z0), (lg(z1), y(z1) - 0.3, z1), 0.7, 1.1, col=W1, bev=0, skip="x- x+"); K.beam((lg(z0), y(z0) + 0.4, z0), (-lg(z1), y(z1) + 0.4, z1), 0.7, 1.1, col=W1, bev=0, skip="x- x+")
    K.x = None
    for y in (-8.0, 0, 8.0): K.box((0, y, Z - 0.4), (24.0, 1.5, 1.6), "wood", DK, 0.2, jit=0.05, grain=0)
    for q in range(8): K.box((-10.3 + q * 2.95, 0, Z + 0.85), (2.85, 23.6 + r.uniform(-0.6, 0.4), 1.0), "wood", W1, 0.18, jit=0.05, grain=1, tone=0.12, skip="z-")
    n = 18; pr = [(10.6, 0), (11.05, 6), (11.0, 14), (10.5, 20.2)]               # the staves: each its own plane and tone, bellied, a dark joint between
    for q in range(n):
        a0, a1 = (q + 0.04) / n * tau, (q + 0.96) / n * tau; t = r.uniform(0.80, 1.1); u = r.uniform(0, 1); bd = r.randrange(8) / 8; am = (a0 + a1) / 2; P = [(math.cos(a) * rr, math.sin(a) * rr, Z + 1.3 + z) for rr, z in pr for a in (a0, a1)]; K.add("wood", P, [(math.cos(am), math.sin(am), 0)] * 8, [(u + z / 32, bd + (0.012 if j == 0 else 0.112)) for rr, z in pr for j in (0, 1)], [mul((t, t * 0.97, t * 0.92), k) for k in (0.62, 0.62, 0.9, 0.9, 1, 1, 0.95, 0.95)], [v for j in range(3) for v in (j * 2, j * 2 + 1, j * 2 + 3, j * 2, j * 2 + 3, j * 2 + 2)])
    K.lathe((0, 0, Z + 1.3), [(10.4, 0), (10.4, 20)], n, "wood", SEAL(0.7))
    for z, rr in ((1.2, 10.85), (5.0, 11.15), (10.2, 11.25), (15.6, 11.1), (19.4, 10.75)): K.lathe((0, 0, Z + 1.3 + z), [(rr, -0.42), (rr + 0.06, 0.42)], n, "metal", RUST if z in (5.0, 15.6) else IRON, uv=0.6); K.box((-rr * 0.707 - 0.1, -rr * 0.707 - 0.1, Z + 1.3 + z), (1.1, 1.3, 1.1), "metal", IRON, 0, rot("z", math.pi / 4))
    m = 12; ze = Z + 21.2                                                     # the lid: twelve tin leaves with standing seams, a hatch, a finial
    for q in range(m):
        a0, a1 = q / m * tau, (q + 1) / m * tau; t = r.uniform(0.84, 1.08); P = [(math.cos(a0) * 12.1, math.sin(a0) * 12.1, ze), (math.cos(a1) * 12.1, math.sin(a1) * 12.1, ze), (math.cos(a1) * 0.8, math.sin(a1) * 0.8, ze + 6.4), (math.cos(a0) * 0.8, math.sin(a0) * 0.8, ze + 6.4)]; am = (a0 + a1) / 2; K.add("metal", P, [norm((math.cos(am) * 0.5, math.sin(am) * 0.5, 1))] * 4, [(0.05, 0.95), (0.25, 0.95), (0.18, 0.55), (0.12, 0.55)], [mul((1.15, 1.18, 1.16), t * 0.88), mul((1.15, 1.18, 1.16), t * 0.88), mul((1.15, 1.18, 1.16), t), mul((1.15, 1.18, 1.16), t)], [0, 1, 2, 0, 2, 3])
        K.beam(A(P[0]) + (0, 0, 0.12), A(P[3]) + (0, 0, 0.12), 0.35, 0.35, "metal", IRON, 0, skip="x- x+ z-")
    K.lathe((0, 0, ze - 0.6), [(10.2, 0.6), (12.2, 0.1), (12.2, 0.7)], m, "metal", IRON); K.lathe((0, 0, ze + 6.0), [(1.4, 0), (1.2, 0.8), (0.4, 1.0), (0.5, 1.5), (0, 1.9)], 7, "metal", IRON)
    K.x = (rot("z", 0.5) @ rot("y", 0.0), A((0, 0, 0))); K.box((0, -6.6, ze + 3.5), (3.6, 3.4, 0.7), "metal", RUST, 0.15, rot("x", 0.49)); K.x = None
    for sx in (-2.0, 2.0): K.beam((sx, -14.2, 0), (sx, -11.6, Z + 20.5), 0.9, 0.7, col=DK, bev=0)
    for q in range(10): t = (q + 0.5) / 10; K.rod((-2.4, -14.2 + 2.6 * t, (Z + 20) * t), (2.4, -14.2 + 2.6 * t, (Z + 20) * t), 0.32, None, 4, "wood", WL, (0, 0))
    K.tube([(8, -8, Z + 1.0), (8, -8, 7.2), (8.8, -8.8, 6.2), (12.0, -12.0, 5.6), (12.5, -12.5, 4.8)], [0.9, 0.9, 0.9, 0.8, 0.8], 6, "metal", IRON); K.lathe((8, -9.6, 13.0), [(0, 0), (1.3, 0), (1.3, 0.3), (0, 0.3)], 8, "metal", (1.5, 0.6, 0.4), rot("x", math.pi / 2))      # the down pipe, its valve wheel and spout
    barrel(K, 12.6, -12.6, 0.0, 2.35, 4.6, lid=(0.30, 0.50, 0.60))

@model("market_canopy_b13", ao=0.25)
def market_canopy(K):
    r = K.r; K.minb = 1.4; a, b, z0, z1 = 16.5, 12.5, 21.4, 27.0; e = a - b
    for sx in (-1, 1):
        for sy in (-1, 1): x, y = sx * 14.5, sy * 10.5; K.box((x, y, 0.8), (3.4, 3.4, 1.7), "stone", W1, 0.4, skip="z-", jit=0.10); K.lathe((x, y, 1.6), [(1.15, 0), (1.15, 1.0), (0.75, 1.5), (0.95, 3.6), (0.72, 5.4), (0.68, 16.6), (1.0, 17.2), (0.75, 17.8), (0.8, 19.4)], 6, "wood", DK); K.beam((x, y, 16.0), (x - sx * 3.4, y, 20.2), 0.7, 0.8, col=DK, bev=0); K.beam((x, y, 16.0), (x, y - sy * 3.4, 20.2), 0.7, 0.8, col=DK, bev=0)
    for s in (-1, 1): K.box((0, s * 10.5, 20.6), (30.4, 1.1, 1.3), "wood", DK, 0.2, skip="", jit=0.04, grain=0); K.box((s * 14.5, 0, 20.6), (1.1, 20, 1.3), "wood", DK, 0.2, skip="y- y+", grain=1)
    sag = lambda u, v: -0.9 * math.sin(v * math.pi) * (1 - 0.25 * math.cos(u * tau * 2))
    for s in (-1, 1):                                                         # hipped canvas that hangs between ridge and rail
        K.skin(lambda u, v, s=s: ((-a + 2 * a * u) * (1 - v) + (-e + 2 * e * u) * v, s * b * (1 - v), z0 + (z1 - z0) * v + sag(u, v)), 8, 4, "canvasb", W1, uvf=lambda u, v, p: (p[0] / 24, 0.5 * v), side=1 if s < 0 else -1)
        K.skin(lambda u, v, s=s: (s * (a * (1 - v) + e * v), (-b + 2 * b * u) * (1 - v), z0 + (z1 - z0) * v + sag(u, v) * 0.8), 6, 4, "canvasb", W1, uvf=lambda u, v, p: (p[1] / 24 + 0.02, 0.5 * v), side=1 if s > 0 else -1)
        for n, w, L, ax in ((11, a, 3.0, 0), (8, b, 3.125, 1)):                # scallops all round
            for q in range(n):
                c0 = -w + q * L; P = [(c0, 0.0), (c0 + L, 0.0)] + [(c0 + L / 2 + L / 2 * math.cos(t), -1.2 - 1.2 * math.sin(t)) for t in (0, 1.0, math.pi - 1.0, math.pi)]; o = (b if ax == 0 else a) + 0.05; K.poly([(p[0], s * o, z0 + 0.1 + p[1]) if ax == 0 else (s * o, p[0], z0 + 0.1 + p[1]) for p in P], (0, s, 0) if ax == 0 else (s, 0, 0), "canvasb", W9, uv=[((c0 + L / 2) / 24 + (p[0] - c0 - L / 2) / 60 + 0.01, 0.1 - p[1] / 32) for p in P])
    K.rod((-e - 0.5, 0, z1 - 0.1), (e + 0.5, 0, z1 - 0.1), 0.35, None, 5, "wood", DK); K.tube([(-14, -10.6, 18.6), (-7, -10.7, 17.0), (0, -10.7, 16.4), (7, -10.7, 17.0), (14, -10.6, 18.6)], 0.10, 3, "wood", (1.1, 0.95, 0.7))
    for q in range(11): x = -12.5 + q * 2.5; z = 16.4 + 2.2 * (x / 14) ** 2; c = ((0.95, 0.36, 0.28), (1, 1, 1), (1.0, 0.80, 0.36), (0.48, 0.78, 0.52))[q % 4]; K.poly([(x - 0.95, -10.72, z), (x + 0.95, -10.72, z), (x + 0.1, -10.95, z - 2.0)], (0, -1, 0), "canvasb", c, uv=[(0.05, 0.05), (0.07, 0.05), (0.06, 0.1)])

@model("plank_deck_b13", ao=0.25, fit="xyz")
def plank_deck(K):
    r = K.r; K.minb = 1.3
    for sx in (-1, 0, 1):
        for sy in (-1, 1): K.box((sx * 13, sy * 13, -1.6), (3.7, 3.7, 2.8), "stone", W9, 0.35, skip="z-", jit=0.08); K.box((sx * 13, sy * 13, 0.2), (3.0, 3.0, 1.2), "stone", W1, 0, skip="z- z+", jit=0.08)
    for s in (-1, 1): K.box((0, s * 13, 1.7), (32, 1.7, 2.2), "wood", DK, 0.25, jit=0.04, grain=0); K.box((s * 15.9, 0, 2.3), (0.9, 32.2, 2.6), "wood", DK, 0.2, jit=0.03, grain=1)
    K.box((0, 0, 1.7), (30, 1.5, 2.0), "wood", DK, 0, skip="z+ x- x+", grain=0); y = -16.2; w = [r.uniform(0.85, 1.15) for _ in range(10)]; k = 32.4 / sum(w)
    for q, v in enumerate(w):                                                 # ten boards of their own width, two of them butted; nails over the joists
        v *= k; yc = y + v / 2; y += v; cut = {2: 5.0, 7: -6.0}.get(q); ends = ((-15.6, 15.6),) if cut is None else ((-15.6, cut - 0.05), (cut + 0.05, 15.6))
        for a, b in ends: K.box(((a + b) / 2, yc, 3.3), (b - a, v - 0.14, 1.0), "wood", mul(W1, r.uniform(0.86, 1.06)), 0.16, skip="z- x- x+", jit=0.03, grain=0, tone=0.08)
        for x in (-14.2, 0, 14.2) if q in (1, 5, 8) else (): K.stud((x, yc, 3.78), (0, 0, 1), 0.26, IRON, 0.14)
    for sx in (-1, 1):
        for sy in (-1, 1): K.box((sx * 15.3, sy * 15.3, 4.9), (1.9, 1.9, 5.2), "wood", DK, 0.3, skip="z-", jit=0.04, grain=2); K.lathe((sx * 15.3, sy * 15.3, 7.4), [(1.3, 0), (1.3, 0.35), (0, 1.1)], 4, "wood", W1, rot("z", math.pi / 4), flat=True)

@model("rail_buffer_b13", ao=0.35, fit="xz")
def rail_buffer(K):
    r = K.r; K.minb = 1.0
    for q in range(4): K.box((r.uniform(-0.2, 0.2), -4.7 + q * 3.3, 0.7), (17.6, 2.3, 1.4), "wood", DK, 0.25, rot("z", r.uniform(-0.03, 0.03)), skip="z-", jit=0.10, grain=0, tone=0.12)
    for q in range(12): K.rock((r.uniform(-7.6, 7.6), -3.0 + (q % 4) * 3.3 - (0.2 if q % 4 == 3 else 0), 0.25), (r.uniform(0.7, 1.2), 0.7, r.uniform(0.5, 0.8)), "stone", mul(W9, r.uniform(0.75, 1.0)), 0.2, 0, -0.4)      # ballast
    for s in (-4.8, 4.8):
        P = [(-0.95, 1.4), (-0.95, 1.65), (-0.2, 1.85), (-0.2, 2.5), (-0.55, 2.6), (-0.55, 3.0), (0.55, 3.0), (0.55, 2.6), (0.2, 2.5), (0.2, 1.85), (0.95, 1.65), (0.95, 1.4)]     # a true rail: foot, web, head
        for m in range(11): p, q_ = P[m], P[m + 1]; n = (p[1] - q_[1], 0, q_[0] - p[0]); K.add("metal", [(s + p[0], -6, p[1]), (s + q_[0], -6, q_[1]), (s + q_[0], 5.4, q_[1]), (s + p[0], 5.4, p[1])], [norm(mul(n, 1))] * 4, [(0.1, 0.1), (0.12, 0.1), (0.12, 0.45), (0.1, 0.45)], (1.5, 1.52, 1.58) if m == 5 else (0.85, 0.66, 0.54), [0, 1, 2, 0, 2, 3])
        [K.poly([(s - a, -6, b), (s + a, -6, b), (s + a, -6, c_), (s - a, -6, c_)], (0, -1, 0), "metal", (1.1, 0.95, 0.85)) for a, b, c_ in ((0.95, 1.4, 1.7), (0.2, 1.7, 2.6), (0.55, 2.55, 3.0))]
        K.beam((s, 5.2, 7.6), (s, 8.2, 1.2), 1.1, 1.3, "metal", IRON, 0.15); K.beam((s, 4.6, 5.0), (s, 4.9, 1.4), 1.5, 1.5, "metal", IRON, 0.15); K.box((s, 5.9, 1.5), (2.2, 6.4, 0.5), "metal", IRON, 0.1)
        F = np.stack([A((1, 0, 0)), A((0, 0, 1)), A((0, -1, 0))], 1); K.lathe((s, 3.3, 6.3), [(1.5, 0), (1.5, 0.5), (0.9, 0.6), (0.9, 1.0), (1.9, 1.15), (1.9, 1.5), (1.0, 1.8), (0, 1.85)], 9, "metal", IRON, F, cols=[IRON] * 4 + [STEEL] * 4)      # the sprung buffers
    K.box((0, 4.5, 6.3), (17.4, 2.2, 3.8), "wood", (1.45, 0.42, 0.32), 0.35, jit=0.08, grain=0)
    for q in range(3): x = -5.6 + q * 5.6 + (0.0); K.add("wood", [(x - 1.6, 3.33, 4.6), (x - 0.2, 3.33, 4.6), (x + 1.6, 3.33, 8.0), (x + 0.2, 3.33, 8.0)], [(0, -1, 0)] * 4, [(0.1, 0.02), (0.14, 0.02), (0.14, 0.1), (0.1, 0.1)], CREAM, [0, 1, 2, 0, 2, 3])                                         # hazard stripes
    for s in (-1, 1): K.box((s * 8.3, 4.5, 6.3), (0.9, 2.6, 4.2), "metal", IRON, 0.12)
    K.rod((0, 5.4, 8.0), (0, 5.4, 11.2), 0.35, None, 6, "metal", IRON, (0, 0)); K.lathe((0, 5.4, 11.0), [(1.2, 0), (1.2, 0.4), (1.0, 0.5), (1.1, 2.0), (1.45, 2.1), (0.5, 2.8), (0.3, 3.2), (0, 3.2)], 8, "metal", IRON, sharp=(1, 4), cols=[IRON] * 2 + [(3.2, 0.62, 0.42)] * 2 + [IRON] * 4)

@model("fountain_b13", ao=0.3, warm=(1.16, 1.06, 0.88), rays=0.5)
def fountain(K):
    r = K.r; n = 16
    K.lathe((0, 0, 0), [(14.0, 0), (14.0, 1.0), (13.6, 1.4), (12.2, 1.4)], n, "stone", W9, sharp=(1, 2)); K.lathe((0, 0, 1.4), [(12.5, 0), (12.5, 0.7), (11.9, 1.0), (12.0, 3.2), (12.9, 3.8), (13.2, 4.3), (13.1, 5.1), (12.6, 5.4), (11.4, 5.4), (11.1, 5.0), (11.1, 1.5)], n, "stone", W1, sharp=(1, 7, 8), uv=1.0)
    for q in range(8): a = (q + 0.5) / 8 * tau; o = A((math.cos(a), math.sin(a), 0)); K.tile(o * 11.75 + (0, 0, 3.5), 5.4, 2.0, 0.5, "stone", (0.86, 0.80, 0.74), 0.4, np.stack([A((-o[1], o[0], 0)), A((0, 0, 1.0)), o], 1)); K.lathe(o * 12.1 + (0, 0, 3.5), [(0.75, 0), (0.6, 0.4), (0, 0.5)], 6, "stone", (0.9, 0.85, 0.8), np.stack([A((-o[1], o[0], 0)), A((0, 0, 1.0)), o], 1))      # carved panels, a boss in each
    def pool(rad, z, amp, rings, seg, k0):
        P = [(0, 0, z)]; U = [(0.5, 0.5)]; C = [(1.25, 1.3, 1.3)]
        for j in range(1, rings + 1):
            for q in range(seg): a = q / seg * tau; rr = rad * j / rings; P.append((math.cos(a) * rr, math.sin(a) * rr, z + amp * math.cos(j * 2.6 + q * 0.9))); U.append((0.5 + math.cos(a) * rr / 18, 0.5 + math.sin(a) * rr / 18)); C.append((1.0, 1.05, 1.05) if j < rings else (0.72, 0.84, 0.88))
        I = [t for q in range(seg) for t in (0, 1 + q, 1 + (q + 1) % seg)] + [t for j in range(rings - 1) for q in range(seg) for t in (1 + j * seg + q, 1 + j * seg + (q + 1) % seg, 1 + (j + 1) * seg + (q + 1) % seg, 1 + j * seg + q, 1 + (j + 1) * seg + (q + 1) % seg, 1 + (j + 1) * seg + q)]; K.add("water", P, [(0, 0, 1)] * len(P), U, C, I)
    pool(11.2, 5.3, 0.10, 3, n, 0); K.lathe((0, 0, 3.0), [(3.0, 0), (3.0, 2.8), (2.4, 3.2), (1.7, 3.8), (1.45, 5.0), (1.5, 8.6), (2.1, 9.4), (1.5, 9.9)], 10, "stone", W1, sharp=(1,))
    K.lathe((0, 0, 12.6), [(1.4, 0), (3.2, 0.4), (4.9, 1.3), (5.7, 2.3), (5.5, 2.6), (5.0, 2.5), (4.6, 2.1)], 14, "stone", (1.0, 0.97, 0.92), jit=0.0)
    for q in range(14): a = (q + 0.5) / 14 * tau; o = A((math.cos(a), math.sin(a), 0)); K.beam(o * 1.8 + (0, 0, 12.75), o * 5.5 + (0, 0, 14.65), 0.45, 0.8, "stone", (0.9, 0.85, 0.8), 0, skip="x- x+ z+")                                      # the shell's ribs
    pool(4.9, 14.95, 0.06, 2, 14, 0); K.lathe((0, 0, 14.6), [(1.3, 0), (0.8, 0.8), (1.0, 1.4), (0.35, 2.2), (0.5, 2.5), (0, 2.8)], 8, "stone", (1.0, 0.96, 0.9))
    for q in range(7):                                                        # sheets of water that bend out of the bowl and break in the basin
        a = q / 7 * tau + 0.2; o = A((math.cos(a), math.sin(a), 0)); t = A((-math.sin(a), math.cos(a), 0)); P, U, C = [], [], []
        for j, (rr, z, w) in enumerate(((5.3, 15.1, 0.75), (6.1, 14.9, 0.7), (6.8, 12.6, 0.55), (7.2, 9.2, 0.5), (7.4, 5.4, 0.8))): P += [o * rr - t * w + (0, 0, z), o * (rr + 0.18) + (0, 0, z), o * rr + t * w + (0, 0, z)]; U += [(0.1 + i * 0.1, j * 0.22) for i in range(3)]; C += [(1.5, 1.75, 1.75), (1.8, 2.0, 2.0), (1.5, 1.75, 1.75)]
        K.add("water", P, [o] * 15, U, C, [v for j in range(4) for i in range(2) for v in (j * 3 + i, j * 3 + i + 1, j * 3 + i + 4, j * 3 + i, j * 3 + i + 4, j * 3 + i + 3)])
        for m in range(3): b = a + (m - 1) * 0.12; K.add("water", [A((math.cos(b) * (7.4 + 0.3 * m), math.sin(b) * (7.4 + 0.3 * m), 5.35)) + d for d in ((0.55, 0, 0), (-0.3, 0.5, 0), (-0.3, -0.5, 0), (0, 0, 0.8))], [(0, 0, 1)] * 4, [(0.3, 0.3)] * 4, (2.0, 2.1, 2.1), [0, 1, 3, 1, 2, 3, 2, 0, 3])

@model("stone_bench_b13", ao=0.3, warm=(1.16, 1.06, 0.88))
def stone_bench(K):
    r = K.r; S_ = "stone"
    for s in (-1, 1):                                                         # scrolled ends: a side cut from one slab, rolled at the arm and the foot
        x = s * 7.6; O_ = [(-3.5, 0), (-3.3, 1.0), (-2.4, 1.6), (-2.0, 2.8), (-2.7, 4.4), (-2.9, 4.8), (2.0, 4.8), (2.3, 7.4), (2.0, 10.2), (3.7, 10.6), (3.8, 0)]; O_ = [(p[0], p[1]) for p in O_]; core = (2.9, 2.5)
        for f in (-1, 1): X = x + f * 1.25; K.add("stone", [(X, core[0], core[1])] + [(X, p[0], p[1]) for p in O_], [(f, 0, 0)] * 12, [(core[0] / 32, -core[1] / 32)] + [(p[0] / 32, -p[1] / 32) for p in O_], [W1] + [mul(W1, 0.86)] * 11, [t for m in range(11) for t in (0, 1 + m, 1 + (m + 1) % 11)])
        for m in range(10): p, q = O_[m], O_[m + 1]; nn = norm((0, -(q[1] - p[1]) , q[0] - p[0])); nn = nn if np.dot(nn[1:], A(p) - A(core)) > 0 else -nn; K.add("stone", [(x - 1.25, *p), (x + 1.25, *p), (x + 1.25, *q), (x - 1.25, *q)], [nn] * 4, [(0, 0), (0.08, 0), (0.08, 0.1), (0, 0.1)], (0.95, 0.92, 0.88), [0, 1, 2, 0, 2, 3])
        K.lathe((x, -2.6, 0.95), [(0, -1.45), (0.95, -1.45), (0.95, 1.45), (0, 1.45)], 8, "stone", (0.98, 0.94, 0.9), rot("y", math.pi / 2), sharp=(1, 2)); K.box((x, 0.1, 0.35), (3.4, 7.4, 0.8), "stone", W9, 0.2, skip="z-", jit=0.04)
    P = [(-3.7, 4.9), (-3.95, 5.5), (-3.6, 6.1), (-3.0, 6.25), (3.2, 6.1)]                                                                                      # the seat: a rolled front edge, a hollow worn in it
    K.skin(lambda u, v: (-10 + 20 * u, P[int(round(v * 4))][0], P[int(round(v * 4))][1] - (0.18 * math.sin(u * math.pi) if v > 0.6 else 0)), 6, 4, "stone", (1.0, 0.97, 0.92), uvf=lambda u, v, p: (p[0] / 32, (p[1] + p[2]) / 32)); K.poly([(-10, -3.7, 4.9), (10, -3.7, 4.9), (10, 3.2, 4.6), (-10, 3.2, 4.6)], (0, 0, -1), "stone", W9)
    for s in (-1, 1): K.poly([(s * 10, p[0], p[1]) for p in P] + [(s * 10, 3.2, 4.6)], (s, 0, 0), "stone", W9)
    K.box((0, 3.1, 8.1), (12.8, 1.0, 3.6), "stone", W1, 0.25, skip="x- x+", jit=0.03); K.box((0, 3.2, 10.0), (19.6, 1.5, 1.4), "stone", (1.0, 0.97, 0.92), 0.4, jit=0.04); F = YF
    for q in range(3): K.tile((-4.1 + q * 4.1, 2.55, 7.9), 3.5, 2.2, 0.28, "stone", (0.84, 0.78, 0.72), 0.3, F); K.tile((-4.1 + q * 4.1, 2.3, 7.9), 1.1, 1.1, 0.22, "stone", W1, 0.25, F @ rot("z", math.pi / 4))
    K.box((0, 0.2, 3.9), (13.0, 1.6, 1.4), "stone", W9, 0.25, skip="x- x+ z+", jit=0.03)

@model("clay_pots_b13", ao=0.35, reach=4.0)
def clay_pots(K):
    r = K.r; T = (1.05, 0.98, 0.94); D_ = (0.52, 0.42, 0.38); G = (0.60, 0.92, 0.95)
    def pot(x, y, h, w, prof, seg=12, bands=(), R=None, z=0.0):
        P = [(a * w, b * h) for a, b in prof]; K.lathe((x, y, z), P, seg, "pot", T, R, cols=[mul(T, (0.72 if b < 0.1 else 1.0)) if (i not in bands) else (G if i % 2 else D_) for i, (a, b) in enumerate(prof[:-2])] + [SEAL(0.9)] * 2, uv=0.9, jit=0.012)
    A1 = [(0.55, 0), (0.62, 0.03), (0.90, 0.24), (1.0, 0.44), (0.96, 0.56), (0.70, 0.74), (0.45, 0.84), (0.44, 0.92), (0.60, 0.98), (0.62, 1.0), (0.46, 1.0), (0.40, 0.86), (0, 0.80)]
    pot(-3.5, 1.5, 12.0, 3.4, A1, 12, (3, 4))
    for s in (-1, 1): K.tube([(-3.5 + s * 1.5, 1.5, 10.6), (-3.5 + s * 3.2, 1.5, 10.4), (-3.5 + s * 3.4, 1.5, 8.6), (-3.5 + s * 2.6, 1.5, 7.6)], [0.36, 0.42, 0.40, 0.34], 5, "pot", T)                  # the amphora's ears
    pot(2.5, -1.0, 8.0, 2.8, [(0.6, 0), (0.88, 0.2), (1.0, 0.42), (0.98, 0.6), (0.78, 0.80), (0.66, 0.90), (0.76, 1.0), (0.62, 1.0), (0, 0.92)], 11, (3,)); K.lathe((2.5, -1.0, 7.8), [(2.15, 0), (2.35, 0.35), (1.9, 0.9), (0.9, 1.5), (0.35, 1.7), (0.5, 2.1), (0, 2.4)], 9, "wood", (1.45, 1.15, 0.66)); K.lathe((2.5, -1.0, 7.4), [(2.0, -0.2), (2.2, 0), (2.0, 0.2)], 9, "wood", (1.2, 0.95, 0.6))
    pot(5.4, 3.5, 5.6, 2.15, [(0.62, 0), (0.92, 0.25), (1.0, 0.5), (0.86, 0.74), (0.72, 0.86), (0.86, 1.0), (0.70, 1.0), (0, 0.9)], 10, (2,)); leaves(K, (5.4, 3.5, 5.0), 7, 3.0, 0.62, (0.75, 1.05, 0.55), 1.15, 0.45, 2, "leaf")
    K.lathe((-1.0, -4.0, 0), [(1.3, 0), (1.3, 0.3), (2.6, 0.8), (3.0, 1.35), (2.8, 1.4), (1.2, 0.6), (0, 0.6)], 11, "pot", T, cols=[mul(T, 0.7)] * 2 + [T] * 2 + [G, D_, D_])
    for x, y, c in ((-1.8, -4.1, OCHRE), (-0.4, -4.6, RED), (-0.7, -3.3, OCHRE)): fruit(K, (x, y, 1.2), 0.75, c)
    K.x = (rot("z", 0.35) @ rot("y", math.pi / 2 - 0.12), A((-6.3, -4.4, 2.05))); K.lathe((0, 0, 0), [(0, -0.1), (1.2, 0), (2.0, 1.2), (2.1, 2.4), (1.5, 3.8), (1.2, 4.3), (1.45, 4.8), (1.15, 4.8), (0.9, 4.0), (0, 3.6)], 10, "pot", mul(T, 0.95), cols=[mul(T, 0.9)] * 3 + [D_] + [T] * 4 + [SEAL(0.8)] * 2); K.x = None      # the tipped jar
    for q in range(4): K.rock((-3.2 + r.uniform(0, 1.4), -2.8 - r.uniform(0, 1.0), 0.05), (0.7, 0.5, 0.3), "pot", (0.85, 0.7, 0.6), 0.2, 0, -0.2) if q < 2 else None

@model("stone_planter_b13", ao=0.3, warm=(1.16, 1.06, 0.88), reach=5.0)
def stone_planter(K):
    r = K.r; K.minb = 1.0; K.box((0, 0, 0.8), (20.0, 20.0, 1.6), "stone", W9, 0.4, skip="z-", jit=0.05); K.box((0, 0, 5.0), (17.4, 17.4, 7.0), "stone", W1, 0.3, skip="z- z+", tone=0)
    for a, sx, sy in FACES:                                                   # carved panels between corner posts, a rolled rim of four stones
        side(K, a, sx * 8.7, sy * 8.7); K.tile((0, 0, 5.1), 12.6, 5.0, 0.45, "stone", (0.80, 0.74, 0.68), 0.5, YF)
        for q in range(3): K.tile((-4.0 + q * 4.0, -0.4, 5.1), 2.5, 2.5, 0.4, "stone", W1, 0.4, YF @ rot("z", math.pi / 4))
        K.box((0, 0.1, 9.0), (15.8, 2.4, 1.6), "stone", (1.0, 0.97, 0.92), 0.4, jit=0.04, skip="x- x+")
    K.x = None
    for sx in (-1, 1):
        for sy in (-1, 1): K.box((sx * 8.4, sy * 8.4, 4.9), (2.8, 2.8, 6.8), "stone", W1, 0.35, skip="z- z+", jit=0.04); K.box((sx * 8.4, sy * 8.4, 9.1), (3.2, 3.2, 2.0), "stone", (1.0, 0.97, 0.92), 0.4, jit=0.04)
    K.skin(lambda u, v: (-7.8 + 15.6 * u, -7.8 + 15.6 * v, 9.0 + 0.5 * math.sin(u * math.pi) * math.sin(v * math.pi) + 0.2 * math.sin(u * 17 + v * 9)), 4, 4, "stone", (0.46, 0.33, 0.24), uvf=lambda u, v, p: (0.03 + 0.1 * u, 0.03 + 0.08 * v))
    L_ = (0.95, 1.3, 1.1); leaves(K, (-3.6, -2.6, 9.0), 11, 6.8, 0.85, L_, 0.75, 0.38, 3); leaves(K, (-3.6, -2.6, 9.3), 7, 6.0, 0.75, mul(L_, 1.1), 1.3, 0.12, 3)                                                                        # agave
    def ribbed(c, prof, ribs, col, R=None):
        n = ribs * 2; P, Nn, U, C = [], [], [], []
        for rr, z in prof:
            for q in range(n + 1): a = q / n * tau; k = 1.0 if q % 2 else 0.80; P.append((math.cos(a) * rr * k, math.sin(a) * rr * k, z)); Nn.append(norm((math.cos(a), math.sin(a), 0.35 if z > prof[-1][1] * 0.7 else 0))); U.append((q / n * 2, z / 8)); C.append(mul(col, 1.15 if q % 2 else 0.62))
        P = A(P) @ (I3 if R is None else R).T + A(c, float); K.add("leaf", P, Nn, U, C, [t for j in range(len(prof) - 1) for q in range(n) for t in (j * (n + 1) + q, j * (n + 1) + q + 1, (j + 1) * (n + 1) + q + 1, j * (n + 1) + q, (j + 1) * (n + 1) + q + 1, (j + 1) * (n + 1) + q)])
    G = (0.85, 1.12, 0.75); ribbed((4.0, 3.2, 9.0), [(1.35, 0), (1.6, 2.5), (1.55, 7.6), (1.05, 9.0), (0, 9.6)], 6, G)                             # the saguaro and its two arms
    for s, z, h in ((1, 3.2, 4.4), (-1, 4.6, 3.6)): K.tube([(4.0 + s * 1.0, 3.2, 9 + z), (4.0 + s * 2.7, 3.2, 9 + z + 0.1), (4.0 + s * 3.2, 3.2, 9 + z + 1.0)], [0.85, 0.9, 0.95], 6, "leaf", mul(G, 0.85)); ribbed((4.0 + s * 3.2, 3.2, 9 + z + 0.8), [(1.0, 0), (0.98, h - 1.2), (0.6, h - 0.5), (0, h - 0.2)], 4, G)
    ribbed((4.6, -4.6, 8.9), [(1.7, 0), (2.5, 1.0), (2.4, 2.2), (1.5, 3.0), (0, 3.2)], 7, (0.80, 1.05, 0.62))                                    # the barrel cactus and its flowers
    for q in range(5): a = q / 5 * tau; bud(K, (4.6 + math.cos(a) * 1.1, -4.6 + math.sin(a) * 1.1, 12.1), (0.6, 0.6, 0.7), (2.6, 0.75, 1.5) if q % 2 else (2.8, 1.3, 0.6), "stone")
    for x, y, s in ((-4.6, 5.0, 1.5), (-2.6, 5.9, 0.9), (0.6, -6.2, 0.9)): K.rock((x, y, 9.2), (s, s * 0.8, s * 0.6), "stone", (0.8, 0.76, 0.7), 0.2, 0, -0.4)
    leaves(K, (-6.0, 1.8, 9.1), 5, 2.0, 0.4, (1.2, 1.45, 0.8), 0.9, 0.3, 2)


# ==== THE ROOMS INSIDE: each floor with its furniture (the collision boxes of OutpostData14.ROOMS.furn: same spots, same sizes) ==========
for a in (("rug", "b14_wood_rug", "lib_i14_cottage_floor.glb"), ("quilt", "b14_wood_quilt", "lib_i14_cottage_floor.glb"), ("boardsdk", "b14_wood_boardsdk", "lib_i14_workshop_floor.glb"),
          ("concrete", "b14_stone_concrete", "lib_i14_garage_floor.glb"), ("boards", "b14_wood_boards", "lib_i14_room_floor.glb"), ("rugb", "b14_wood_rugb", "lib_i14_room_floor.glb")): borrow(*a)
def at(K, x, y, a=0.0, z=0.0): K.x = (rot("z", a), A((x, y, z), float))        # a piece of furniture in its own frame: its front = -y
def room_floor(K, W, D, kind, mat, dw, dx=0.0):
    """the slab (its top at 0, the picture laid as on the room's extra floor tiles) and the doormat"""
    X, Y = W / 2 + 2, D / 2 + 2; nx, ny = 8, 6
    K.skin(lambda u, v: (-X + 2 * X * u, -Y + 2 * Y * v, 0.0), nx, ny, kind, (0.86, 0.86, 0.86), uvf=lambda u, v, p: (p[0] / 32, -p[1] / 32)); [K.poly(q, n, kind, W9) for q, n in (([(-X, -Y, -2), (X, -Y, -2), (X, -Y, 0), (-X, -Y, 0)], (0, -1, 0)), ([(-X, Y, -2), (X, Y, -2), (X, Y, 0), (-X, Y, 0)], (0, 1, 0)), ([(-X, -Y, -2), (-X, Y, -2), (-X, Y, 0), (-X, -Y, 0)], (-1, 0, 0)), ([(X, -Y, -2), (X, Y, -2), (X, Y, 0), (X, -Y, 0)], (1, 0, 0)))]
    w = dw * 0.9; yc = -(D / 2 - 3.2); K.box((dx, yc, 0.18), (w, 4.2, 0.36), "wood", mul(mat, 1.0), 0.12, skip="z-", grain=0, tone=0); [K.box((dx, yc + s * 1.5, 0.38), (w - 0.6, 0.35, 0.05), "wood", mul(mat, 1.6), 0, skip="z-") for s in (-1, 1)]
def rug(K, w, d, y, kind):
    """a woven rug, a little rumpled, with a fringe at both ends"""
    r = K.r; K.skin(lambda u, v: (-w / 2 + w * u, y - d / 2 + d * v, 0.22 + 0.07 * math.sin(u * 9 + v * 4)), 5, 3, kind, W1, uvf=lambda u, v, p: (0.01 + 0.98 * u, 0.99 - 0.98 * v))
    for s in (-1, 1):
        for q in range(9): yy = y - d / 2 + (q + 0.5) * d / 9; K.poly([(s * w / 2, yy - 0.5, 0.2), (s * w / 2, yy + 0.5, 0.2), (s * (w / 2 + 1.2), yy + 0.25 + r.uniform(-0.3, 0.3), 0.08), (s * (w / 2 + 1.2), yy - 0.25, 0.08)], (0, 0, 1), "wood", (1.45, 1.3, 0.95), uv=[(0.1, 0.05)] * 4)
def bed(K, w, d, h):
    """a turned-post bed: head against the back wall (+y), a tucked quilt that hangs over its sides, two pillows"""
    r = K.r
    for sx in (-1, 1):
        for sy, hh in ((1, h + 2.6), (-1, h - 0.6)): K.lathe((sx * (w / 2 - 0.8), sy * (d / 2 - 0.8), 0), [(0.6, 0), (0.85, 0.6), (0.85, hh - 2.0), (0.55, hh - 1.6), (1.0, hh - 0.8), (0, hh)], 7, "wood", DK)
        K.box((sx * (w / 2 - 0.7), 0, 3.4), (1.1, d - 2.0, 2.2), "wood", W1, 0.2, skip="y- y+", grain=1, jit=0.03)
    for q in range(5): plank(K, (-w / 2 + 2.6 + q * (w - 5.2) / 4, d / 2 - 0.4, 6.1), (w - 4) / 5, 5.4 + (1.2, 2.0, 2.4, 2.0, 1.2)[q], 0.8, (1.05, 0.86, 0.64))
    K.box((0, d / 2 - 0.8, 3.6), (w - 2.6, 1.0, 2.0), "wood", W1, 0.15, skip="x- x+", grain=0); K.box((0, -d / 2 + 0.8, 4.2), (w - 2.4, 1.0, 3.6), "wood", W1, 0.2, skip="x- x+", grain=0, jit=0.04)
    K.box((0, 0.2, 5.0), (w - 2.4, d - 3.2, 2.2), "cloth", (0.98, 0.95, 0.88), 0.5, jit=0.04)
    pr = [(-1.04, 3.4), (-1.02, 5.2), (-0.93, 6.35), (-0.45, 6.75), (0, 6.6), (0.45, 6.8), (0.93, 6.35), (1.02, 5.2), (1.04, 3.1)]; y0, y1 = -d / 2 + 1.6, d / 2 - 7.2
    K.skin(lambda u, v: (pr[int(round(u * 8))][0] * (w / 2 - 0.55) + 0.12 * math.sin(v * 13 + u * 5) * (abs(u - 0.5) > 0.4), y0 + (y1 - y0) * v, pr[int(round(u * 8))][1] + 0.18 * math.sin(v * 8 + u * 4) - (0.35 * (0 if v else 1))), 8, 5, "quilt", W1, uvf=lambda u, v, p: (u * 1.0, 1 - v * 0.95))
    K.skin(lambda u, v: (pr[int(round(u * 8))][0] * (w / 2 - 0.45), y1 - 0.4 + 2.2 * v, pr[int(round(u * 8))][1] + 0.28 + 0.25 * math.sin(v * math.pi)), 8, 2, "cloth", (1.0, 0.98, 0.94), uvf=lambda u, v, p: (u * 0.4, v * 0.1))                                                   # the turned-down sheet
    for s in (-1, 1): K.lathe((s * (w / 4 - 0.5), d / 2 - 3.6, 6.7), [(0, -1.0), (1.0, -0.8), (1.35, -0.1), (1.1, 0.7), (0, 1.05)], 8, "cloth", (1.02, 0.99, 0.94), sq=((w / 4 - 0.9) / 1.35, 1.55 / 1.35), R=rot("x", -0.18))
def table(K, w, d, h, stools=True):
    r = K.r
    for q in range(3): K.box((0, (q - 1) * d / 3, h - 0.55), (w + r.uniform(-0.2, 0.1), d / 3 - 0.06, 1.1), "wood", W1, 0.22, jit=0.05, grain=0, tone=0.1)
    for sx in (-1, 1):
        for sy in (-1, 1): K.lathe((sx * (w / 2 - 1.3), sy * (d / 2 - 1.3), 0), [(0.55, 0), (0.75, 0.5), (0.5, 1.2), (0.85, h * 0.45), (0.55, h * 0.6), (0.8, h * 0.7), (0.8, h - 1.1)], 6, "wood", DK)
        K.box((sx * (w / 2 - 1.3), 0, h - 1.9), (0.7, d - 3.6, 1.5), "wood", DK, 0, skip="y- y+ z+", grain=1)
    for sy in (-1, 1): K.box((0, sy * (d / 2 - 1.3), h - 1.9), (w - 3.6, 0.7, 1.5), "wood", DK, 0, skip="x- x+ z+", grain=0)
    if stools:
        for sx in (-1, 1):
            x = sx * (w / 2 + 3); K.lathe((x, 0, 4.6), [(1.7, 0), (1.95, 0.3), (1.95, 0.8), (1.6, 1.0), (0, 0.9)], 9, "wood", WL)
            for q in range(3): a = q / 3 * tau + 0.4; K.rod((x + math.cos(a) * 1.7, math.sin(a) * 1.7, 0), (x + math.cos(a) * 1.0, math.sin(a) * 1.0, 4.7), 0.38, 0.32, 5, "wood", DK, (0, 0))
    K.lathe((-2.4, 1.0, h), [(0.9, 0), (1.45, 0.9), (1.2, 1.9), (0.75, 2.4), (0.95, 2.9), (0.75, 2.9), (0, 2.3)], 9, "wood", (0.62, 0.92, 1.0), cols=[(0.62, 0.92, 1.0)] * 2 + [CREAM] + [(0.62, 0.92, 1.0)] * 2 + [SEAL(1)] * 2); K.tube([(-3.2, 1.0, h + 2.6), (-4.3, 1.0, h + 2.3), (-4.2, 1.0, h + 1.2), (-3.6, 1.0, h + 0.8)], 0.2, 4, "wood", (0.62, 0.92, 1.0))      # a jug
    K.lathe((2.8, -0.9, h), [(0.8, 0), (1.9, 0.9), (2.0, 1.1), (1.7, 1.0), (0, 0.5)], 9, "wood", WL)
    for q in range(5): a = q / 4 * tau; fruit(K, (2.8 + (math.cos(a) * 0.95 if q < 4 else 0), -0.9 + (math.sin(a) * 0.95 if q < 4 else 0), h + (1.0 if q < 4 else 1.7)), 0.75, ((1.5, 0.45, 0.36), (1.55, 1.2, 0.45))[q % 2])
def dresser(K, w, d, h):
    """a cupboard: cornice, two panelled doors over three drawers; w = along the wall, d = out of it"""
    K.box((0, 0.2, h / 2), (w - 0.8, d - 0.8, h - 1.6), "wood", (0.92, 0.80, 0.66), 0.2, skip="z- z+", grain=2, tone=0); K.box((0, 0, h - 0.5), (w + 0.5, d + 0.4, 1.1), "wood", DK, 0.35, jit=0.03, grain=0); K.box((0, 0.05, h - 1.4), (w - 0.1, d - 0.3, 0.8), "wood", W1, 0.2, skip="z- z+", grain=0); K.box((0, 0, 0.9), (w, d, 1.5), "wood", DK, 0.25, skip="z-", grain=0, jit=0.03)
    F = YF; y = -d / 2 + 0.55
    for s in (-1, 1):
        K.tile((s * (w / 4 - 0.25), y, h * 0.68), w / 2 - 0.9, h * 0.46, 0.45, "wood", (1.1, 0.88, 0.64), 0.12, F, 0.02); K.tile((s * (w / 4 - 0.25), y - 0.4, h * 0.68), w / 2 - 2.4, h * 0.46 - 1.8, 0.3, "wood", W9, 0.35, F, 0.02); K.lathe((s * 0.9, y - 0.4, h * 0.66), [(0.2, 0), (0.42, 0.4), (0, 0.7)], 6, "metal", BRASS, np.stack([A((1, 0, 0)), A((0, 0, 1)), A((0, -1, 0))], 1))
    for q in range(2):
        z = h * (0.16 + 0.16 * q) + 0.3; K.tile((0, y, z), w - 1.6, h * 0.145, 0.5, "wood", (1.1, 0.88, 0.64), 0.2, F, 0.02)
        for s in (-1, 1): K.lathe((s * w * 0.22, y - 0.5, z), [(0.2, 0), (0.42, 0.4), (0, 0.7)], 6, "metal", BRASS, np.stack([A((1, 0, 0)), A((0, 0, 1)), A((0, -1, 0))], 1))
    K.lathe((-w * 0.2, 0, h), [(0.8, 0), (1.35, 1.6), (1.55, 1.7), (1.5, 2.3), (0, 2.1)], 8, "wood", (0.60, 0.85, 1.0), cols=[(0.60, 0.85, 1.0)] * 4 + [SEAL(1.3)]); leaves(K, (-w * 0.2, 0, h + 1.9), 8, 3.0, 0.6, (0.62, 1.0, 0.5), 0.95, 0.5, 2, "wood")
    for q in range(3): K.box((w * 0.16 + q * 0.75, 0.3, h + 1.2), (0.62, 1.9, 2.4 - 0.3 * (q == 1)), "wood", (RED, OCHRE, BLUE)[q], 0.08, rot("y", 0.12 * (q == 2)))
def chest(K, w, d, h):
    r = K.r; hb = h * 0.58
    for s in (-1, 1):
        for q in range(2): z = 0.4 + hb * (q + 0.5) / 2; K.box((0, s * (d / 2 - 0.4), z), (w - 0.4, 0.8, hb / 2 - 0.06), "wood", W1, 0.16, skip="y%s" % ("-" if s > 0 else "+"), grain=0, tone=0.12)
        K.box((s * (w / 2 - 0.4), 0, 0.4 + hb / 2), (0.8, d - 1.4, hb), "wood", W9, 0.12, skip="y- y+ x%s" % ("-" if s > 0 else "+"), grain=1)
        for sy in (-1, 1): K.box((s * (w / 2 - 0.5), sy * (d / 2 - 0.5), hb / 2 + 0.1), (1.3, 1.3, hb + 0.3), "wood", DK, 0.2, skip="z+", grain=2)
    n = 5; pt = lambda q, k=0.0: ((d / 2 + 0.1 + k) * math.cos(math.pi * q / n), hb + 0.5 + (h - hb - 0.7 + k) * math.sin(math.pi * q / n))
    K.skin(lambda u, v: (-w / 2 + w * u, *pt(v * n)), 1, n, "wood", W1, uvf=lambda u, v, p: (u * w / 32, 0.0625 + v * 0.5), side=-1)
    for s in (-1, 1): K.poly([(s * w / 2, *pt(q)) for q in range(n + 1)], (s, 0, 0), "wood", W9)
    for x in (-w * 0.30, w * 0.30):
        K.skin(lambda u, v, x=x: (x - 0.5 + u, *pt(v * n, 0.18)), 1, n, "metal", IRON, uvf=lambda u, v, p: (0.27 + u * 0.03, 0.27 + v * 0.1), side=-1)
        for s in (-1, 1): K.box((x, s * (d / 2 + 0.05), 0.4 + hb / 2), (1.0, 0.3, hb), "metal", IRON, 0, skip="y%s" % ("-" if s > 0 else "+"))
    K.tile((0, -d / 2 - 0.05, hb + 0.4), 1.7, 2.0, 0.35, "metal", BRASS, 0.2, YF); K.box((0, -d / 2 - 0.45, hb + 0.1), (0.35, 0.1, 0.7), "metal", SEAL(1), 0, skip="y+")
def bench(K, w, d, h):
    """a workbench: thick top, A-legs, a low shelf with tins and a crate, a vice, a plane, a hammer, a saw"""
    r = K.r
    for q in range(3): K.box((0, (q - 1) * d / 3, h - 0.8), (w + r.uniform(-0.3, 0.2), d / 3 - 0.06, 1.6), "wood", W1, 0.25, jit=0.06, grain=0, tone=0.12)
    for sx in (-1, 1):
        for sy in (-1, 1): K.beam((sx * (w / 2 - 1.4), sy * (d / 2 - 0.7), 0), (sx * (w / 2 - 2.0), sy * (d / 2 - 1.5), h - 1.5), 1.5, 1.5, col=DK, bev=0.2)
        K.box((sx * (w / 2 - 1.8), 0, h - 2.3), (1.3, d - 2.6, 1.4), "wood", DK, 0, skip="y- y+ z+", grain=1); K.box((sx * (w / 2 - 1.6), 0, 2.0), (1.2, d - 2.0, 1.2), "wood", DK, 0, skip="y- y+", grain=1)
    for q in (-1, 1): K.box((0, q * d * 0.18, 2.8), (w - 2.4, d * 0.34, 0.6), "wood", W9, 0.1, grain=0)
    K.box((-w / 2 + 6.0, 0, 4.4), (4.6, d - 4.0, 2.6), "wood", WL, 0.15, skip="z- z+", grain=0); K.box((-w / 2 + 6.0, 0, 4.9), (4.0, d - 4.6, 0.4), "wood", SEAL(1.1), 0, skip="z-")
    for q in range(3): x = 0.6 + q * 2.5; K.lathe((x, r.uniform(-0.5, 0.5), 3.1), [(0.95, 0), (0.95, 2.0), (1.05, 2.05), (1.05, 2.3), (0, 2.3)], 8, "metal", ((1.4, 0.6, 0.42), (0.7, 1.0, 1.2), (1.6, 1.3, 0.5))[q])
    x = -w / 2 + 3.0; K.box((x, -d / 2 + 0.3, h + 0.9), (2.6, 1.4, 1.9), "metal", IRON, 0.2); K.box((x, -d / 2 - 0.9, h + 1.1), (2.4, 0.8, 1.6), "metal", IRON, 0.2); K.rod((x, -d / 2 - 2.0, h + 0.8), (x, -d / 2 + 0.2, h + 0.8), 0.3, None, 6, "metal", STEEL); K.rod((x - 1.2, -d / 2 - 1.9, h + 0.8), (x + 1.2, -d / 2 - 1.9, h + 0.8), 0.16, None, 4, "metal", STEEL)      # the vice
    x = -w / 2 + 9.0; K.box((x, 0.6, h + 0.55), (4.2, 1.5, 1.1), "wood", WL, 0.2, rot("z", 0.3)); K.box((x - 0.3, 0.6, h + 1.4), (0.7, 0.9, 1.4), "wood", DK, 0.1, rot("z", 0.3) @ rot("y", -0.3)); K.box((x + 0.4, 0.8, h + 1.3), (1.4, 0.8, 0.25), "metal", STEEL, 0, rot("z", 0.3) @ rot("y", 0.6))                                                                       # the plane
    x = w / 2 - 7.0; K.rod((x - 2.2, -1.4, h + 0.4), (x + 2.0, -0.6, h + 0.4), 0.28, 0.34, 5, "wood", (1.3, 0.8, 0.5)); K.box((x + 2.4, -0.55, h + 0.65), (1.0, 2.6, 1.1), "metal", IRON, 0.15, rot("z", 0.19))
    K.poly([(x - 1.5, 1.2, h + 0.12), (x + 4.5, 0.9, h + 0.12), (x + 4.5, 2.4, h + 0.12), (x - 1.5, 1.9, h + 0.12)], (0, 0, 1), "metal", STEEL); K.box((x + 5.0, 1.7, h + 0.3), (1.4, 2.0, 0.5), "wood", (1.3, 0.8, 0.5), 0.12)
    for q in range(5): a = r.uniform(0, 6); xx, yy = r.uniform(-w / 4, w / 6), r.uniform(-d / 2 + 1.0, d / 2 - 1.2); K.poly([(xx, yy, h + 0.05), (xx + math.cos(a), yy + math.sin(a), h + 0.35), (xx + math.cos(a) * 0.8 - math.sin(a) * 0.5, yy + math.sin(a) * 0.8 + math.cos(a) * 0.5, h + 0.05)], (0, 0, 1), "wood", CREAM)      # shavings

@model("i14_cottage_floor", ao=0.25, reach=7.0, seed=0)
def i14_cottage(K):
    K.minb = 1.0; room_floor(K, 52, 46, "tile", (0.9, 0.74, 0.5), 10); rug(K, 21.8, 16.6, -2, "rug")
    at(K, -17, 14); bed(K, 14, 22, 8); at(K, 12, 2); table(K, 14, 10, 9); at(K, 20, -12, -math.pi / 2); dresser(K, 14, 8, 22); at(K, -19, -12, math.pi / 2); chest(K, 8, 8, 6)
@model("i14_room_floor", ao=0.25, reach=7.0)
def i14_room(K):
    K.minb = 1.0; room_floor(K, 64, 48, "boards", (0.9, 0.74, 0.5), 12); rug(K, 26.9, 17.3, -2, "rugb")
    at(K, -20, 14); table(K, 14, 10, 9); at(K, 22, 16); chest(K, 12, 8, 7); at(K, 22, -10, -math.pi / 2); dresser(K, 12, 8, 20)
@model("i14_workshop_floor", ao=0.25, reach=7.0)
def i14_workshop(K):
    r = K.r; K.minb = 1.0; room_floor(K, 62, 44, "boardsdk", (0.9, 0.74, 0.5), 12, -13)
    at(K, 6, 15); bench(K, 30, 10, 10); at(K, -22, 12)                             # the timber stack: sawn boards on bearers, strapped
    for y in (-4.5, 4.5): K.box((0, y, 0.5), (10, 1.4, 1.0), "wood", DK, 0.1, grain=0)
    for j in range(5):
        n = 3 if j % 2 else 2
        for i in range(n): w = 9.6 / n; K.box((-4.8 + (i + 0.5) * w + r.uniform(-0.15, 0.15), r.uniform(-0.6, 0.6), 2.0 + j * 2.05), (w - 0.15, 13.2 + r.uniform(-0.8, 0.6), 1.95), "wood", WL if (i + j) % 2 else W1, 0.2, jit=0.05, grain=1, tone=0.14)
    for y in (-3.6, 3.6): [K.box((s * 5.05, y, 6.0), (0.25, 0.8, 10.4), "metal", IRON, 0, skip="z-") for s in (-1, 1)] + [K.box((0, y, 11.25), (10.2, 0.8, 0.25), "metal", IRON, 0, skip="z-")]
    at(K, 22, -10); barrel(K, 0, 0, 0, 3.8, 10.0, lid=WL, seg=11); K.rod((-1.4, 0.8, 9.0), (-2.6, 1.4, 14.0), 0.3, None, 5, "wood", W1); K.box((-2.7, 1.45, 14.0), (2.6, 0.9, 1.0), "wood", DK, 0.15, rot("z", 0.4))                                                                                     # scrap barrel, a mallet stuck in it
    at(K, -4, -4); K.lathe((0, 0, 0), [(2.9, 0), (2.4, 0.9), (2.3, 4.6), (2.4, 5.0), (0, 5.0)], 9, "wood", W9, jit=0.05, sharp=(3,), cols=[W9] * 4 + [WL]); K.lathe((0, 0, 4.0), [(2.42, -0.35), (2.42, 0.35)], 9, "metal", IRON)
    K.box((0, 0, 5.4), (3.2, 2.4, 0.8), "metal", IRON, 0.2); K.box((0, 0, 6.2), (1.8, 1.3, 1.0), "metal", IRON, 0.1, skip="z- z+"); K.box((0.2, 0, 7.2), (4.6, 2.2, 1.3), "metal", STEEL, 0.2); K.lathe((-2.0, 0, 7.35), [(0.65, 0), (0, 2.2)], 7, "metal", STEEL, rot("y", -math.pi / 2)); K.rod((1.0, -0.9, 8.1), (3.6, -1.8, 8.2), 0.25, None, 5, "wood", W1); K.box((0.7, -0.8, 8.4), (1.0, 2.0, 1.0), "metal", IRON, 0.12, rot("z", -0.33))
@model("i14_garage_floor", ao=0.25, reach=7.0)
def i14_garage(K):
    r = K.r; K.minb = 1.0; room_floor(K, 54, 40, "concrete", (0.45, 0.42, 0.40), 20)
    for s in (-1, 1): K.poly([(s * 9 - 0.4, -14.4, 0.06), (s * 9 + 0.4, -14.4, 0.06), (s * 9 + 0.4, 10.4, 0.06), (s * 9 - 0.4, 10.4, 0.06)], (0, 0, 1), "wood", OCHRE)
    P = [(math.cos(a) * (2.6 + 0.6 * math.sin(a * 3)) + 1.5, math.sin(a) * (1.8 + 0.4 * math.cos(a * 2)) + 1.0, 0.05) for a in [q / 9 * tau for q in range(9)]]; K.poly(P, (0, 0, 1), "concrete", (0.36, 0.34, 0.33))                   # an oil stain
    at(K, -19, 12); w, d, h = 12, 10, 18; C = (1.55, 0.52, 0.40); K.box((0, 0.2, h / 2 + 0.4), (w - 0.4, d - 0.6, h - 1.4), "metal", C, 0.3, tone=0)     # the tool cabinet on castors, one drawer pulled out
    K.box((0, 0, h - 0.4), (w + 0.2, d + 0.2, 0.9), "metal", BLACK, 0.25)
    for sx in (-1, 1):
        for sy in (-1, 1): K.lathe((sx * 4.6 - 0.4, sy * 3.6, 0.6), [(0, 0), (0.6, 0), (0.6, 0.8), (0, 0.8)], 7, "metal", BLACK, rot("y", math.pi / 2))
    z = 2.2
    for q, hh in enumerate((4.4, 3.4, 2.7, 2.7, 2.2)):
        o = 1.8 if q == 3 else 0.0; y = -d / 2 + 0.5; K.box((0, y - o / 2, z + hh / 2), (w - 1.6, 0.8 + o, hh - 0.3), "metal", mul(C, 1.12), 0.18, skip="y+" if not o else "", tone=0.03); K.rod((-2.6, y - o - 0.8, z + hh * 0.66), (2.6, y - o - 0.8, z + hh * 0.66), 0.24, None, 5, "metal", STEEL); z += hh
    K.box((-2.0, 0.6, h + 0.9), (5.2, 3.0, 1.8), "metal", (0.6, 0.95, 1.2), 0.25); K.tube([(-3.4, 0.6, h + 1.8), (-3.2, 0.6, h + 2.7), (-0.8, 0.6, h + 2.7), (-0.6, 0.6, h + 1.8)], 0.22, 4, "metal", STEEL); K.lathe((3.4, 0, h), [(0.9, 0), (0.9, 2.0), (0.35, 2.4), (0.3, 3.4), (0, 3.4)], 8, "metal", (1.6, 1.3, 0.45))      # a toolbox, an oil can
    at(K, 14, 14); bench(K, 22, 8, 9); at(K, 21, -8)
    for q in range(3): K.lathe((r.uniform(-0.25, 0.25), r.uniform(-0.25, 0.25), q * 2.75), [(2.2, 0.1), (3.5, 0.1), (3.95, 0.8), (3.95, 2.0), (3.5, 2.7), (2.3, 2.65), (2.1, 1.4), (2.2, 0.1)], 12, "metal", (0.34, 0.34, 0.37))
    K.lathe((0, 0, 8.2), [(0, 0.1), (1.9, 0.1), (2.2, 0.6), (2.0, 1.0), (1.2, 0.9), (0.7, 1.3), (0, 1.3)], 10, "metal", STEEL)
@model("i14_greenhouse_floor", ao=0.25, reach=6.0)
def i14_greenhouse(K):
    r = K.r; K.minb = 1.0; room_floor(K, 42, 24, "stone", (0.9, 0.74, 0.5), 9)
    for q in range(6): K.rock((r.uniform(-0.8, 0.8), -9 + q * 3.6 if q < 5 else 8.2, 0.05), (2.9, 1.6, 0.4), "stone", mul(W1, r.uniform(0.9, 1.05)), 0.12, 0, -0.1) if q != 5 else None
    for side_, x in enumerate((-13, 13)):                                      # raised beds: boards between posts, dark soil, rows of plants tied to canes
        at(K, x, 2); w, d, h = 12, 14, 6
        for s in (-1, 1):
            for z in (1.5, 4.3): K.box((0, s * (d / 2 - 0.4), z), (w - 0.4, 0.8, 2.7), "wood", W1, 0.18, skip="y%s z-" % ("-" if s > 0 else "+"), jit=0.05, grain=0, tone=0.12); K.box((s * (w / 2 - 0.4), 0, z), (0.8, d - 1.4, 2.7), "wood", W9, 0.18, skip="y- y+ z- x%s" % ("-" if s > 0 else "+"), jit=0.05, grain=1, tone=0.12)
            for sy in (-1, 1): K.box((s * (w / 2 - 0.5), sy * (d / 2 - 0.5), 3.1), (1.4, 1.4, 6.3), "wood", DK, 0.2, skip="z-", grain=2)
        K.skin(lambda u, v: (-5.4 + 10.8 * u, -6.4 + 12.8 * v, 5.1 + 0.35 * abs(math.sin(u * math.pi * 2))), 4, 2, "wood", (0.44, 0.31, 0.24), uvf=lambda u, v, p: (p[1] / 32, 0.02 + 0.09 * u))
        for i in range(2):
            for j in range(3):
                px, py = -2.7 + i * 5.4, -4.3 + j * 4.3
                if side_ == 0:                                                 # tomatoes
                    K.rod((px, py, 5), (px, py, 11.6), 0.14, None, 4, "wood", WL, (0, 0)); leaves(K, (px, py, 5.4), 5, 2.4, 0.7, (0.75, 1.05, 0.55), 0.9, 0.5, 2); leaves(K, (px, py, 7.8), 5, 1.9, 0.6, (0.85, 1.2, 0.6), 0.9, 0.5, 2); [bud(K, (px + math.cos(a) * 1.0, py + math.sin(a) * 1.0, z), 0.55, (1.6, 0.42, 0.32)) for a, z in ((0.5 + j, 7.0), (3.4 + i, 8.6))]
                else: leaves(K, (px, py, 5.2), 7, 2.7, 0.85, (0.85, 1.25, 0.65) if (i + j) % 2 else (0.70, 0.95, 0.75), 0.8, 0.35, 2); leaves(K, (px, py, 5.5), 4, 1.7, 0.6, (1.0, 1.4, 0.75), 1.3, 0.2, 2)      # lettuces
    at(K, 0, 8); w, d, h = 12, 6, 9                                              # the potting table
    for q in (-1, 1): K.box((0, q * 1.5, h - 0.5), (w, 2.9, 1.0), "wood", W1, 0.2, jit=0.05, grain=0); [K.beam((q * 5.0, s * 2.2, 0), (q * 4.8, s * 2.0, h - 0.8), 1.1, 1.1, col=DK, bev=0.12) for s in (-1, 1)]
    K.box((0, 0, 2.6), (9.6, 4.2, 0.6), "wood", W9, 0.1, grain=0); K.box((0, 2.8, h + 1.2), (w, 0.6, 2.4), "wood", W9, 0.12, skip="z-", grain=0)
    for q in range(4): x = -4.4 + q * 2.6; s = (1.0, 0.85, 1.05, 0.8)[q]; K.lathe((x, 0.6, h), [(0.7 * s, 0), (1.0 * s, 1.5 * s), (1.2 * s, 1.5 * s), (1.2 * s, 2.0 * s), (0, 1.8 * s)], 7, "wood", (1.45, 0.72, 0.48), cols=[(1.45, 0.72, 0.48)] * 4 + [SEAL(1.3)]); leaves(K, (x, 0.6, h + 1.8 * s), 5, 1.7, 0.42, (0.9, 1.3, 0.65), 1.0, 0.4, 2)
    K.lathe((-2.6, 0, 2.9), [(0.9, 0), (1.5, 2.4), (1.2, 2.4), (0, 2.2)], 7, "wood", (1.45, 0.72, 0.48)); K.rock((2.4, 0.2, 3.8), (1.9, 1.3, 1.2), "wood", (1.25, 1.05, 0.7), 0.15, 0, -0.7)
    K.x = (I3, A((3.4, 3.2, 0))); K.lathe((0, 0, 0), [(1.5, 0), (1.5, 2.6), (1.2, 3.1), (0.9, 3.1), (0, 2.8)], 9, "metal", (0.75, 1.05, 1.1)); K.tube([(1.3, 0, 0.9), (2.6, 0, 2.6), (3.3, 0, 3.7)], [0.35, 0.28, 0.24], 5, "metal", (0.75, 1.05, 1.1)); K.lathe((3.25, 0, 3.6), [(0.25, 0), (0.7, 0.6), (0, 0.6)], 6, "metal", BRASS, rot("y", 0.7)); K.tube([(-1.4, 0, 0.8), (-2.6, 0, 1.6), (-2.2, 0, 3.2), (-0.8, 0, 3.4)], 0.2, 4, "metal", (0.75, 1.05, 1.1))      # the watering can

# ==== THE LAST FLAT ONES ============================================================================================================
@model("door_ob3", ao=0.3, fit="xyz")
def door_ajar(K):                                                              # (the OPEN DOOR's picture on its card: round op1's frame and leaf, ajar)
    O.door_frame(K); K.x = (rot("z", math.radians(-70)), A((-5.5, -0.6, 0))); O.door_leaf(K); K.x = None
@model("leaf_roller", even=True, ao=0.15, sun=(0, 0, 1.0), bounce=0.12, new=(0, 0, -0.6, 10.5, 14, 0.6))
def leaf_roller(K):                                                            # half of the bike garage's roller curtain, both faces alike: polish/DoorHall hangs two of them and folds them up over the bay
    K.minb = 0.9
    for q in range(9): K.box((5.25, 0, 1.75 + q * 1.4), (10.5, 0.7 if q % 2 else 0.86, 1.36), "metal", (1.0, 1.04, 1.1), 0.24, skip="x- x+", grain=0, tone=0.05)
    K.box((5.25, 0, 0.55), (10.5, 1.2, 1.1), "metal", (1.6, 1.25, 0.4), 0.2, skip="x-", grain=0)
    for q in range(3): x = 1.6 + q * 3.4; [K.poly([(x, s * 0.61, 0.05), (x + 1.2, s * 0.61, 0.05), (x + 2.0, s * 0.61, 1.05), (x + 0.8, s * 0.61, 1.05)], (0, s, 0), "metal", (0.3, 0.3, 0.33)) for s in (-1, 1)]
    for s in (-1, 1): K.tube([(1.0, s * 0.5, 3.0), (1.0, s * 1.0, 3.2), (3.4, s * 1.0, 3.2), (3.4, s * 0.5, 3.0)], 0.18, 4, "metal", STEEL)
    K.box((10.1, 0, 7.0), (0.5, 1.0, 13.0), "metal", IRON, 0, grain=2)
@model("scrap_fence", ao=0.3, fit="xz")
def scrap_fence(K):
    r = K.r; K.minb = 1.0
    for x in (-20.0, -6.2, 8.2, 22.4): K.lathe((x, 0.9, 0), [(0.95, 0), (0.85, 9), (0.8, 14.6), (0, 15.1)], 6, "wood", DK, jit=0.08, sharp=(2,))
    for z in (3.6, 10.2): K.box((1.2, 0.35, z), (44.8, 0.6, 1.3), "wood", W9, 0.12, rot("y", r.uniform(-0.008, 0.008)), grain=0, jit=0.05)
    x = -20.6; top = 14.4                                                      # sheets nailed on as they were found: ribbed tin, flat plate, a car door's red, planks where the tin ran out
    for q, (w, h, k) in enumerate(((7.4, 13.4, "tin"), (6.2, 11.6, "metal"), (7.8, 14.6, "tin"), (3.4, 12.6, "wood"), (3.2, 13.6, "wood"), (6.4, 12.2, "red"), (7.6, 14.0, "tin"), (6.6, 12.8, "metal"))):
        a = r.uniform(-0.03, 0.03); c = x + w / 2; y = -0.25 - 0.28 * (q % 2); R_ = rot("y", a); K.x = (R_, A((c, y, 0)))
        if k == "tin": n = int(w / 1.3) * 2; t = r.uniform(0.85, 1.05); K.skin(lambda u, v: (-w / 2 + w * u, 0.24 * math.cos(u * n * math.pi) - 0.2, 0.2 + (h - 0.2 + 0.25 * math.sin(u * 7 + q)) * v), n, 2, "tin", W1, uvf=lambda u, v, p: (u * n / 32 + 0.1 * q, 1 - v * 0.44), colf=lambda u, v: tuple(A((1, 1, 1)) * t * (0.75 + 0.25 * v) - A((0.0, 0.26, 0.40)) * max(0, 0.7 - v * 1.2)))
        elif k == "wood": K.box((0, -0.3, h / 2), (w - 0.15, 0.7, h), "wood", WL if q % 2 else W1, 0.15, jit=0.12, grain=2, skip="z-")
        else: K.box((0, -0.2, h / 2 + 0.1), (w, 0.35, h - 0.2), "metal", (1.35, 0.55, 0.42) if k == "red" else RUST, 0.12, jit=0.15, tone=0.1)
        for sx in (-1, 1):
            for z in (3.6, 10.2): K.stud((sx * (w / 2 - 0.7), -0.55, z), (0, -1, 0), 0.32, STEEL)
        K.x = None; x += w - 0.45
    K.tile((-9.0, -0.95, 7.6), 5.4, 3.4, 0.25, "metal", STEEL, 0.12, YF @ rot("z", 0.12)); [K.stud((-9 + a * 2.2, -1.2, 7.6 + b * 1.2 + a * 0.26), (0, -1, 0), 0.28, IRON) for a in (-1, 1) for b in (-1, 1)]
    K.tube([(-20, -0.2, 14.2), (-13, -0.9, 13.4), (-6.2, -0.2, 14.4), (1, -0.9, 13.6), (8.2, -0.2, 14.5), (15, -0.9, 13.7), (22.4, -0.2, 14.4)], 0.13, 3, "metal", STEEL)                                                                                # wire along the top


if __name__ == "__main__":
    os.makedirs(O.OUT, exist_ok=True)
    for q in MODELS:
        if not O.ONLY or q in O.ONLY: build(q)
    if not O.ONLY or "i14_cottage_tile" in O.ONLY: O.retex(os.path.join(O.DATA, "lib_i14_cottage_tile.glb"), os.path.join(O.OUT, "lib_i14_cottage_tile_op2.glb"))      # the cottage's extra floor (a grown room): the mended picture
    print("DONE")
