# COLOSSEUM+ asset library (MB1, 2026-12-30; user: "models composed of primitive objects still that look like squares put together",
# "fixing models and buildings polishing and making them more detailed"): the BUILDINGS re-made, ORIGINAL (no disc data, no game
# art; every shape and picture generated here, seeded). Each keeps the origin, size, doors and standing surfaces of the model it
# replaces (measured: see the BOUNDS table at the end; the script prints how far off each one is).
#   * lib_j1_house_20/36/50_mb1   the runners' ruined tollhouses: worn plaster over mud brick, real reveals, timber lintels, a hanging
#                                 door, broken shutters, a jagged parapet; the flat roof stays EXACTLY at 20 / 36 / 50 over 40 x 40
#   * lib_wt_house_mb1            Hollowmere's white house: quoins, louvred shutters, framed windows, a tiled parapet, a roof hutch
#   * lib_adobe_wall_mb1          the half-built adobe wall: bonded mud bricks in mortar, the mason's line, trough, stack and sand
#   * lib_ruinwall_a/b_mb1        burnt masonry: worn ashlar, a rubble core, a true voussoir arch
#   * lib_rock_steps_mb1          steps cut in a flank of rock
#   blender.exe -b --factory-startup --python make_library_models_mb1.py -- <outdir> [name,name,...]
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_rt1 = open(os.path.join(_here, "make_library_models_rt1.py"), encoding="utf-8").read()
exec(_rt1.split(chr(10) + "# ---- the cave mouths ---")[0].replace("rings, n = [], 6", "rings, n = [], 3"))   # (short timbers: 3 lengths are enough)
exec("def tex_plate" + _rt1.split("def tex_plate")[1].split(chr(10) + "# ---- the radio tower ---")[0])
_prev = "def preview" + _rt1.split("def preview")[1].split(chr(10) + "manifest = ")[0]; exec(_prev)
MODELS.clear()
from mathutils import Quaternion
SEEDMB = 9200


def image(name, w, h, fn):
    img = bpy.data.images.new(name, w, h, alpha=False); px = [1.0] * (w * h * 4)
    for y in range(h):
        for x in range(w):
            c = fn(x, y); i = (y * w + x) * 4
            for k in range(3): px[i + k] = max(0.0, min(1.0, c[k]))
    img.pixels = px; img.pack(); return img


def mixc(a, b, t): t = max(0.0, min(1.0, t)); return [a[k] * (1 - t) + b[k] * t for k in range(3)]
def hash1(*a): return (math.sin(sum(v * k for v, k in zip(a, (12.9898, 78.233, 37.719)))) * 43758.5453) % 1.0


def tex_wall(name, per, H, holes, base, damp, bricks, mortar, seed, bare=0.0, w=512, h=128, course=2.0, blen=4.6, side_len=None):
    """the plaster of a whole building, unrolled once round it: stains under the openings, damp at the foot, cracks, and patches where
    it has fallen off the masonry (bare: how much); holes = [(U centre, z0, width)] along the unrolled wall"""
    R = per / tau
    corners = side_len or []
    def fn(x, y):
        X, Z = (x + 0.5) / w * per, (y + 0.5) / h * H; a = X / R; P = Vector((math.cos(a) * R, math.sin(a) * R, Z)); S = Vector((seed, seed * 0.3, 0))
        n1 = noise.noise(P * 0.10 + S); n2 = noise.noise(P * 0.33 + S); n3 = noise.noise(P * 1.3 + S)
        cd = min([abs((X - c + per / 2) % per - per / 2) for c in corners] or [99])
        e = 0.62 * n1 + 0.30 * n2 + 0.12 * n3 + bare + 0.26 * max(0, 1 - Z / 7.0) + 0.20 * max(0, 1 - cd / 4.0)
        c = [v * (1.0 + 0.10 * n1 + 0.09 * n2 + 0.05 * n3) for v in base]
        c = mixc(c, damp, 0.75 * (1 - Z / 6.5 + 0.7 * n2))
        for (u, z0, hw) in holes:
            d = abs((X - u + per / 2) % per - per / 2)
            if d < hw / 2 + 0.6 and Z < z0:
                run = max(0.0, noise.noise(Vector((X * 1.5, seed, Z * 0.05))) + 0.35)
                c = mixc(c, damp, 0.6 * run * max(0.0, 1 - (z0 - Z) / 11.0))
        top = max(0.0, noise.noise(Vector((X * 0.9, seed + 4, Z * 0.04))) + 0.1) * max(0.0, 1 - (H - Z) / 9.0); c = mixc(c, damp, 0.7 * top)
        cr = abs(noise.noise(P * 0.17 + S * 2)) / 0.012
        if cr < 1 and n2 > -0.05: c = [v * (0.80 + 0.2 * cr) for v in c]
        th = 0.44
        if e > th:
            r = math.floor(Z / course); xx = X / blen + (0.5 if r % 2 else 0); b = math.floor(xx); fx = (xx % 1) * blen; fz = Z % course
            t = hash1(b, r, seed); c = [v * (0.82 + 0.3 * t + 0.14 * n3) for v in bricks[int(t * 97) % len(bricks)]]
            if fx < 0.36 or fz < 0.34: c = [v * (0.9 + 0.2 * n3) for v in mortar]
            if e < th + 0.035: c = [v * 0.62 for v in c]                    # the plaster's edge throws a shadow on the bricks
        elif e > th - 0.03: c = [v * 1.10 for v in c]
        return c
    return image(name, w, h, fn)


def tex_stone(name, base, dark, pale, seed, w=128, h=128):
    """dressed stone: pits, soft veins, a few pale lichens"""
    def fn(x, y):
        u, v = x / w * tau, y / h * tau; P = Vector((math.cos(u) * 1.5, math.sin(u) * 1.5, math.cos(v) * 1.5 + seed)); Q = Vector((math.sin(v) * 1.5, 0, seed)); P = P + Q
        n1, n2, n3, n4 = noise.noise(P * 1.3), noise.noise(P * 4), noise.noise(P * 11), noise.noise(P * 2.6 + Vector((9, 2, 5)))
        c = mixc(base, dark, 0.45 + 0.7 * n1 + 0.4 * n2); g = 1 + 0.20 * n3 + 0.1 * n2
        if n3 < -0.34: g *= 0.72
        if n4 > 0.36: c = mixc(c, pale, (n4 - 0.36) * 5 * (0.6 + n3))
        return [k * g for k in c]
    return image(name, w, h, fn)


def tex_mud(name, base, dark, straw, seed, w=128, h=128):
    """mud brick: a chalky grain with chopped straw in it"""
    rnd = random.Random(seed); px = {}
    for _ in range(150):
        x, y, a, L = rnd.uniform(0, w), rnd.uniform(0, h), rnd.uniform(-0.6, 0.6) + (math.pi / 2 if rnd.random() < 0.3 else 0), rnd.randint(4, 11); g = rnd.uniform(0.5, 1)
        for k in range(L): px[(int(x + math.cos(a) * k) % w, int(y + math.sin(a) * k) % h)] = g
    def fn(x, y):
        u, v = x / w * tau, y / h * tau; P = Vector((math.cos(u) * 1.5, math.sin(u) * 1.5, math.cos(v) * 1.5 + seed)) + Vector((math.sin(v) * 1.5, 0, 0))
        n1, n2, n3 = noise.noise(P * 1.2), noise.noise(P * 5), noise.noise(P * 13); c = mixc(base, dark, 0.4 + 0.6 * n1 + 0.35 * n2)
        c = [k * (1 + 0.13 * n3) for k in c]; s = px.get((x, y)); return mixc(c, straw, s * 0.7) if s else c
    return image(name, w, h, fn)


def newfaces(B, before): return [f for f in B.bm.faces if f not in before]


def boxuv(B, fs, scale, off=(0, 0)):
    for f in fs:
        f.normal_update(); n = f.normal; a = (abs(n.x), abs(n.y), abs(n.z))
        for l in f.loops:
            p = l.vert.co
            if a[2] >= a[0] and a[2] >= a[1]: q = (p.x, p.y)
            elif a[0] > a[1]: q = (p.y, p.z)
            else: q = (p.x, p.z)
            l[B.uv].uv = (q[0] / scale + off[0], q[1] / scale + off[1])


def hexa8(B, P, color, mi, rnd, bevel=0.3, jit=0.12, scale=14.0, chip=0.25):
    """a worn block from its 8 corners (bottom 4 then top 4, counter-clockwise): chamfered, uneven, some corners knocked off"""
    before = set(B.bm.faces); bv = set(B.bm.verts); vs = [B.bm.verts.new(p) for p in P]; ctr = sum((Vector(p) for p in P), Vector()) / 8
    for q in ((3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)): B.bm.faces.new([vs[i] for i in q])
    m = min((Vector(P[1]) - Vector(P[0])).length, (Vector(P[3]) - Vector(P[0])).length, (Vector(P[4]) - Vector(P[0])).length)
    for i, v in enumerate(vs):
        if rnd.random() < chip: v.co = v.co + (ctr - v.co).normalized() * m * rnd.uniform(0.07, 0.2)
    bmesh.ops.bevel(B.bm, geom=vs + list({e for v in vs for e in v.link_edges}), offset=min(bevel, m * 0.3), segments=1, affect="EDGES", profile=0.5)
    nv = [v for v in B.bm.verts if v not in bv]
    for v in nv: v.co += Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))) * jit
    fs = newfaces(B, before); B.tag(fs, color, mi)
    for f in fs: f.smooth = True
    boxuv(B, fs, scale, (rnd.random(), rnd.random())); return fs


def block(B, c, s, color, mi, rnd, yaw=0.0, pitch=0.0, **kw):
    P = []
    for z in (-0.5, 0.5):
        for x, y in ((-0.5, -0.5), (0.5, -0.5), (0.5, 0.5), (-0.5, 0.5)):
            p = Vector((x * s[0], y * s[1], z * s[2])); p = Vector((p.x * math.cos(pitch) + p.z * math.sin(pitch), p.y, p.z * math.cos(pitch) - p.x * math.sin(pitch)))
            P.append(Vector((c[0] + p.x * math.cos(yaw) - p.y * math.sin(yaw), c[1] + p.x * math.sin(yaw) + p.y * math.cos(yaw), c[2] + p.z)))
    return hexa8(B, P, color, mi, rnd, **kw)


class Side:
    """one wall of a W x D building: u along it (left to right seen from outside), out = away from the wall"""
    def __init__(s, k, W, D):
        s.k, s.W, s.D, s.L = k, W, D, (W if k % 2 == 0 else D) / 2; s.n = Vector(((0, -1, 0), (1, 0, 0), (0, 1, 0), (-1, 0, 0))[k]); s.t = Vector(((1, 0, 0), (0, 1, 0), (-1, 0, 0), (0, -1, 0))[k])
        s.o = s.n * ((D if k % 2 == 0 else W) / 2)
        s.u0 = (0, W, W + D, 2 * W + D)[k]                                  # where it starts on the unrolled wall
    def p(s, u, out, z): return s.o + s.t * u + s.n * out + Vector((0, 0, z))
    def box(s, B, u, out, z, su, so, sz, color, mi, bevel=0.15, uvs=0.6, roll=0.0):
        n0 = set(B.bm.verts); before = set(B.bm.faces); c = s.p(u, out, z); bx(B, c, (su, so, sz) if s.k % 2 == 0 else (so, su, sz), color, mi, bevel=bevel, uvs=uvs)
        if roll:
            q = Quaternion(s.n, roll)
            for v in B.bm.verts:
                if v not in n0: v.co = c + q @ (v.co - c)
        if bevel == 0:                                                           # nobody sees the side against the wall
            for f in newfaces(B, before):
                f.normal_update()
                if f.normal.dot(s.n) < -0.99: B.facecol.pop(f, None); B.bm.faces.remove(f)
        return newfaces(B, before)


def face(B, pts, want, color, mi, uvs=None):
    pts = [Vector(p) for p in pts]; n = (pts[1] - pts[0]).cross(pts[2] - pts[0])
    if n.dot(Vector(want)) < 0: pts = pts[::-1]; uvs = uvs[::-1] if uvs else None
    return B.quad(pts, color, mi, uvs)


def shell(B, W, D, H, holes, mi, depth, step=5.0, bulge=0.35, z0=-1.0, rnd_r=0.5, reveal=(0.72, 0.70, 0.68, 1)):
    """the four walls in one skin: uneven plaster, worn round corners, real openings with reveals; holes = {side: [(u, z0, z1, w)]}"""
    per = 2 * (W + D); weld = {}
    for k in range(4):
        S = Side(k, W, D); L = S.L; hs = holes.get(k, [])
        def lines(a, b, must):
            xs = sorted({round(v, 3) for v in must} | {a, b}); out = []
            for p, q in zip(xs, xs[1:]):
                n = max(1, math.ceil((q - p) / step - 0.2)); out += [p + (q - p) * i / n for i in range(n)]
            return out + [b]
        us = lines(-L, L, [-L + 1.3, L - 1.3] + [v for h in hs for v in (h[0] - h[3] / 2, h[0] + h[3] / 2)]); zs = lines(z0, H, [v for h in hs for v in h[1:3]])
        inh = lambda u, z: any(abs(u - h[0]) < h[3] / 2 - 1e-3 and h[1] + 1e-3 < z < h[2] - 1e-3 for h in hs)
        def at(u, z):
            key = (k, round(u, 3), round(z, 3))
            if abs(abs(u) - L) < 1e-6: key = ("c", (k + (1 if u > 0 else 0)) % 4, round(z, 3))
            if key not in weld:
                q = S.p(u, 0, z); fade = min(1.0, (L - abs(u)) / 5.0); near = 0.25 if any(abs(u - h[0]) < h[3] / 2 + 0.1 and h[1] - 0.1 < z < h[2] + 0.1 for h in hs) else 1.0
                o = bulge * fade * near * (noise.noise(q * 0.13) * 1.6 + 0.4 * noise.noise(q * 0.5))
                if abs(abs(u) - L) < 1e-6: q = q - (S.n + S.t * (1 if u > 0 else -1)) * (rnd_r * (1 + 0.5 * hash1(key[1], W)))      # (a straight arris: the two sides' rows differ, a wavy one would open cracks)
                weld[key] = B.bm.verts.new(q + S.n * o)
            return weld[key]
        U = lambda u: (S.u0 + u + L) / per
        for i in range(len(us) - 1):
            for j in range(len(zs) - 1):
                if inh((us[i] + us[i + 1]) / 2, (zs[j] + zs[j + 1]) / 2): continue
                q = [(us[i], zs[j]), (us[i + 1], zs[j]), (us[i + 1], zs[j + 1]), (us[i], zs[j + 1])]
                f = B.bm.faces.new([at(*p) for p in q]); f.smooth = True; f.material_index = mi; B.facecol[f] = WHITE
                for l, p in zip(f.loops, q): l[B.uv].uv = (U(p[0]), max(0.004, p[1] / H * 0.996))
        for (u, a, b, w) in hs:                                             # the reveals, on the wall's own picture
            for x, sg in ((u - w / 2, 1), (u + w / 2, -1)):
                r = [z for z in zs if a - 1e-3 <= z <= b + 1e-3]
                for p, q in zip(r, r[1:]): face(B, [at(x, p).co, at(x, q).co, S.p(x, -depth, q), S.p(x, -depth, p)], S.t * sg, reveal, mi, [(U(x), p / H), (U(x), q / H), (U(x) + depth / per, q / H), (U(x) + depth / per, p / H)])
            r = [x for x in us if u - w / 2 - 1e-3 <= x <= u + w / 2 + 1e-3]
            for z, sg, dk in ((a, 1, 1.15), (b, -1, 0.6)):
                for p, q in zip(r, r[1:]): face(B, [at(p, z).co, at(q, z).co, S.p(q, -depth, z), S.p(p, -depth, z)], (0, 0, sg), tuple(v * dk for v in reveal[:3]) + (1,), mi, [(U(p), z / H), (U(q), z / H), (U(q), z / H + 0.02), (U(p), z / H + 0.02)])


def band(B, W, D, prof, color, mi, seg=8, wob=0.0, scale=14.0, closed=False):
    """a moulding run round a rectangle: prof = [(out, z)] bottom to top on the outside, mitred at the corners"""
    ring = []
    for k in range(4):
        S = Side(k, W, D)
        for i in range(seg):
            t = i / seg * 2 - 1
            ring.append([S.o + S.t * (t * (S.L + o)) + S.n * o + Vector((0, 0, z)) + S.n * (wob * noise.noise(Vector((k * 9 + t * S.L * 0.4, o, z * 0.7))) if i else 0) for o, z in prof])
    V = [[B.bm.verts.new(p) for p in r] for r in ring]; n = len(V); fs = []; run = [0.0]
    for a, b in zip(prof, prof[1:]): run.append(run[-1] + math.hypot(b[0] - a[0], b[1] - a[1]))
    m = len(prof); pr = [(j, j + 1) for j in range(m - 1)] + ([(m - 1, 0)] if closed else [])
    for i in range(n):
        for j, jj in pr:
            f = B.bm.faces.new([V[i][j], V[(i + 1) % n][j], V[(i + 1) % n][jj], V[i][jj]]); f.smooth = True; f.material_index = mi; B.facecol[f] = color(i // seg, i % seg, j) if callable(color) else color; fs.append(f)
            L = 2 * (W if (i // seg) % 2 == 0 else D) / seg / 2 / scale; a = (i % seg) * L
            for l, uv in zip(f.loops, ((a, run[j] / scale), (a + L, run[j] / scale), (a + L, run[max(jj, j)] / scale), (a, run[max(jj, j)] / scale))): l[B.uv].uv = uv
    for e in {e for f in fs for e in f.edges}:
        if len(e.link_faces) == 2 and e.calc_face_angle(0) > 0.75: e.smooth = False
    return fs


def rubble(B, spots, color, mi, rnd):
    for x, y, r in spots: B.blob((x, y, -r * 0.2), (r, r * rnd.uniform(0.7, 1.0), r * rnd.uniform(0.5, 0.75)), 1, 1.0, color, mi, rnd, amp=0.5, uvs=0.45)


# ---- the models of MB1 ------------------------------------------------------------------------------------------------------------
ADOBE_C, OCHRE = hx("#E2C9A2"), hx("#D08A2E")


def tollhouse(name, h, seed):
    rnd = random.Random(SEEDMB + seed); B = Builder(); S0 = 40.0; per = 160.0
    dh = min(11.0, h - 5.0); rows = [z for z in range(8, int(h) - 4, 12) if z + 5.4 < h - 4]
    holes = {0: [(-8, 0.0, dh, 7.0)] + [(x, z, z + 5.0, 4.6) for z in rows for x in (4, 13)], 1: [(rnd.choice((-9, -2, 6)), z, z + 5.0, 4.6) for z in rows],
             3: [(rnd.choice((-7, 5)), z, z + 5.0, 4.6) for z in rows[1:]], 2: [(rnd.choice((-10, 0, 9)), z, z + 5.0, 4.6) for z in rows[-1:]]}
    hu = [(Side(k, S0, S0).u0 + 20 + q[0], q[1], q[3]) for k, l in holes.items() for q in l if q[1] > 1]
    pla = B.mat(material(name + "_plaster", tex_wall(name + "_plaster", per, h, hu, hx("#E0C8A2"), hx("#9A7A55"), [hx("#B98D62"), hx("#A87C54"), hx("#C79C70")], hx("#8A6A48"), seed % 53, 0.13, h=64 if h < 30 else 128, side_len=[0, 40, 80, 120])))
    mud = B.mat(material(name + "_mud", tex_mud(name + "_mud", hx("#D8BA8E"), hx("#AE885E"), hx("#EAD49C"), seed % 31)))
    wood = B.mat(material(name + "_wood", tex_planks(name + "_wood", hx("#9A7650"), hx("#4E3824"), seed=seed % 29, boards=4))); mi = B.mat(material(name + "_vc"))
    shell(B, S0, S0, h - 1.0, holes, pla, 2.4, 5.0 if h < 40 else 7.6, z0=-0.4)
    for k, l in holes.items():
        S = Side(k, S0, S0)
        for (u, a, b, w) in l:
            door = a < 1; g = 0.055                                          # the dark inside, a little lighter toward its foot
            for z0, z1, gg in ((a, a + (b - a) * 0.35, g * 1.9), (a + (b - a) * 0.35, b, g)): face(B, [S.p(u - w / 2, -2.4, z0), S.p(u + w / 2, -2.4, z0), S.p(u + w / 2, -2.4, z1), S.p(u - w / 2, -2.4, z1)], S.n, (gg * 1.1, gg, gg * 0.85, 1), mi)
            log(B, S.p(u - w / 2 - 1.7, -0.25, b + 0.55), S.p(u + w / 2 + 1.7, -0.2, b + 0.45 + rnd.uniform(-0.2, 0.2)), 0.85, wood, rnd, 7)     # the lintel
            if door:
                for s in (-1, 1): S.box(B, u + s * (w / 2 - 0.35), -1.2, b / 2, 0.7, 1.0, b, WHITE, wood, 0.12)
                n0 = set(B.bm.verts); x0 = u - w / 2 + 0.7                       # a plank leaf, hanging ajar into the room
                for q in range(4): S.box(B, x0 + 0.65 + q * 1.38, -1.5, dh / 2 + (0.35 if q == 2 else 0), 1.28, 0.35, dh - (1.6 if q == 2 else 0.5), (0.92 - 0.1 * (q % 2),) * 3 + (1,), wood, 0.08)
                for z in (2.2, dh - 2.4): S.box(B, x0 + 2.7, -1.22, z, 5.2, 0.3, 0.7, hx("#6A5038"), wood, 0.06)
                piv = S.p(x0, -1.5, 0); q = Quaternion((0, 0, 1), 0.42)
                for v in B.bm.verts:
                    if v not in n0: v.co = piv + q @ (v.co - piv)
                block(B, S.p(u, 0.9, 0.35), (w + 2.6, 2.6, 1.1), hx("#E6D6BA"), mud, rnd, bevel=0.35)                                      # the worn doorstep
            else:
                S.box(B, u, 0.25, a - 0.3, w + 1.5, 1.3, 0.6, WHITE, mud, 0.2); r = rnd.random()
                if r < 0.45:                                                      # a shutter leaf, swung back; some hang by one hinge
                    sd = (-1 if u < 8 else 1) if k == 0 else rnd.choice((-1, 1)); roll = rnd.choice((0, 0, 0.22)) * sd
                    for q in range(3): S.box(B, u + sd * (w / 2 + 0.55 + q * 0.92), 0.42, (a + b) / 2 - abs(roll) * 2.5, 0.84, 0.28, b - a - 0.2, hx("#9FB0A0") if q % 2 else hx("#8C9E90"), wood, 0.06, roll=roll)
                    for z in (-1.5, 1.5): S.box(B, u + sd * (w / 2 + 1.5), 0.62, (a + b) / 2 + z - abs(roll) * 2.5, 2.6, 0.2, 0.5, hx("#5C4A38"), wood, 0.05, roll=roll)
                elif r < 0.75:                                                    # wooden bars
                    for q in range(3): rod(B, S.p(u - 1.15 + q * 1.15, -0.9, a), S.p(u - 1.15 + q * 1.15 + rnd.uniform(-0.1, 0.1), -0.9, b), 0.2, 5, hx("#5A4230"), mi)
                else:                                                             # boarded over
                    for q in range(2): S.box(B, u, -0.1, a + 1.3 + q * 2.2, w + 0.8, 0.3, 1.1, WHITE, wood, 0.06, roll=rnd.uniform(-0.18, 0.18))
    # THE ROOF: flat at h over 40 x 40 (stood on: exact); a worn clay lip outside it, the runners' ochre marks on the front lip
    n = 8; deck = B.mat(material(name + "_deck", tex_planks(name + "_deck", hx("#E8D2A8"), hx("#B08E62"), seed=seed % 23, boards=4)))
    for i in range(n):
        for j in range(n):
            x0, y0 = -20 + i * 5, -20 + j * 5; t = 0.92 + 0.10 * hash1(i, j, seed)
            B.quad([(x0, y0, h), (x0 + 5, y0, h), (x0 + 5, y0 + 5, h), (x0, y0 + 5, h)], (t, t, t, 1), deck, [(x0 / 24, y0 / 12), (x0 / 24 + 5 / 24, y0 / 12), (x0 / 24 + 5 / 24, y0 / 12 + 5 / 12), (x0 / 24, y0 / 12 + 5 / 12)])
    def lip(k, i, j): return OCHRE if k == 0 and i % 4 in (1, 2) and j in (1, 2) else hx("#EAD8B6")
    band(B, S0, S0, [(-0.6, h - 2.3), (0.55, h - 1.6), (0.75, h - 0.8), (0.5, h - 0.12), (0.0, h)], lip, mud, 16, 0.0)
    for k in (1, 3):                                                         # the roof beams' ends
        S = Side(k, S0, S0)
        for q in range(4): log(B, S.p(-13.5 + q * 9, -1.0, h - 3.0), S.p(-13.5 + q * 9 + rnd.uniform(-0.3, 0.3), rnd.uniform(2.6, 4.0), h - 3.2), 0.8, wood, rnd, 7)
    S = Side(0, S0, S0)                                                      # clay water spouts between the front windows
    for u in (-15.5, 17.5): log(B, S.p(u, -1, h - 3.2), S.p(u, 1.0, h - 3.6), 0.55, mud, rnd, 6)
    # the parapet left standing along the back: one jagged run of wall, its top broken in steps of brick
    N = 34; tops = []; cap = 3.55
    for i in range(N + 1):
        x = -20 + 40 * i / N; q_ = i // 3; v = 1.9 + 3.6 * noise.noise(Vector((q_ * 0.62, seed, 0))) + 1.5 * (hash1(q_, seed) - 0.4) + 0.55 * hash1(i, seed); tops.append(max(0.0, min(cap, v)) if 0 < i < N else 0.8)
    for i in range(N):
        a, b = tops[i], tops[i + 1]
        if max(a, b) < 0.5: continue
        x0, x1 = -20 + 40 * i / N, -20 + 40 * (i + 1) / N; y0, y1 = 18.8, 20.35; w = lambda x, z: 0.22 * noise.noise(Vector((x * 0.5, z, seed)))
        q = [Vector((x0, y0 + w(x0, 0), h)), Vector((x1, y0 + w(x1, 0), h)), Vector((x1, y0 + 0.22 + w(x1, b), h + b)), Vector((x0, y0 + 0.22 + w(x0, a), h + a))]
        r = [Vector((x0, y1 + w(x0, 5), h - 0.4)), Vector((x1, y1 + w(x1, 5), h - 0.4)), Vector((x1, y1 - 0.2 + w(x1, b + 5), h + b)), Vector((x0, y1 - 0.2 + w(x0, a + 5), h + a))]
        fs = [face(B, q, (0, -1, 0), WHITE, mud), face(B, r, (0, 1, 0), WHITE, mud), face(B, [q[3], q[2], r[2], r[3]], (0, 0, 1), hx("#F2DDB6"), mud)]
        if i == 0 or max(tops[max(0, i - 1)], a) < 0.5: fs.append(face(B, [q[0], q[3], r[3], r[0]], (-1, 0, 0), WHITE, mud))
        if i == N - 1 or max(b, tops[min(N, i + 2)]) < 0.5: fs.append(face(B, [q[1], q[2], r[2], r[1]], (1, 0, 0), WHITE, mud))
        boxuv(B, fs, 12.0)
    for q in range(5): i = rnd.randint(2, N - 3); block(B, (-20 + 40 * i / N, 19.5, h + min(tops[i], 2.6) + 0.45), (3.0, 1.35, 1.0), WHITE, mud, rnd, yaw=rnd.uniform(-0.25, 0.25), bevel=0.2)
    # at the foot: fallen bricks and plaster along the back and the sides, a leaning jar
    for q in range(12):
        k = rnd.choice((1, 2, 2, 3)); Sd = Side(k, S0, S0); p = Sd.p(rnd.uniform(-18, 18), rnd.uniform(0.8, 3.6), 0.4); block(B, p, (2.8, 1.6, 1.1), WHITE, mud, rnd, yaw=rnd.uniform(0, 3), pitch=rnd.uniform(-0.35, 0.35), bevel=0.25)
    rubble(B, [tuple(Side(k, S0, S0).p(rnd.uniform(-19, 19), rnd.uniform(0.6, 3.0), 0))[:2] + (rnd.uniform(1.0, 2.6),) for k in (1, 1, 2, 2, 2, 3, 3)], WHITE, mud, rnd)
    lathe(B, [(0.001, 0), (1.1, 0), (1.9, 1.6), (1.9, 2.8), (1.0, 4.0), (0.95, 4.5), (1.3, 4.9), (0.8, 4.6), (0.7, 3.4)], 12, hx("#C07A50"), mi, c=(-15.2, -21.9, -0.1))
    B.finish(name, ao=0.24, top=0.30, bounce=0.10)


for _h, _s in ((20, 131), (36, 132), (50, 133)): MODELS["lib_j1_house_%d_mb1" % _h] = (lambda h=_h, s=_s: tollhouse("lib_j1_house_%d_mb1" % h, h, s))


@model
def lib_wt_house_mb1():
    name = "lib_wt_house_mb1"; rnd = random.Random(SEEDMB + 11); B = Builder(); W0, D0, H0 = 48.0, 36.0, 48.0; per = 168.0
    holes = {0: [(-8, 2.4, 22.4, 10.0), (12, 7.0, 17.0, 8.0)] + [(x, 31.5, 40.5, 7.0) for x in (-13, 1.5, 15)], 1: [(-6, 32.0, 40.0, 6.0), (8, 32.0, 40.0, 6.0)], 3: [(6, 32.0, 40.0, 6.0), (-8, 32.0, 40.0, 6.0)], 2: [(-10, 32.0, 40.0, 6.0), (9, 9.0, 16.0, 5.0)]}
    hu = [(Side(k, W0, D0).u0 + Side(k, W0, D0).L + q[0], q[1], q[3]) for k, l in holes.items() for q in l if q[1] > 3]
    pla = B.mat(material(name + "_plaster", tex_wall(name + "_plaster", per, H0, hu, hx("#F4EFE2"), hx("#B9AE98"), [hx("#C8B594"), hx("#B5A284"), hx("#D6C6A6")], hx("#9C8E76"), 17, -0.07, course=2.6, blen=5.0, side_len=[0, 48, 84, 132])))
    sto = B.mat(material(name + "_stone", tex_stone(name + "_stone", hx("#E2D6BC"), hx("#C6B698"), hx("#EEE6D0"), 5))); wood = B.mat(material(name + "_paint", tex_planks(name + "_paint", hx("#F0F0F0"), hx("#9C9C9C"), seed=8, boards=4)))
    til = B.mat(material(name + "_clay", tex_stone(name + "_clay", hx("#D2795A"), hx("#A65238"), hx("#E8AC86"), 11, 64, 64))); mi = B.mat(material(name + "_vc"))
    BLUE, BLUE2, CREAM = hx("#4E86C2"), hx("#3B6CA4"), hx("#E9E2D0")
    shell(B, W0, D0, H0, holes, pla, 1.9, 9.0, 0.22, 0.0, 0.3, (0.86, 0.85, 0.82, 1))
    band(B, W0, D0, [(1.0, -0.08), (1.1, 1.7), (0.8, 2.3), (0.0, 2.6)], WHITE, sto, 5, 0.25)                                                    # the plinth
    band(B, W0, D0, [(0.0, 23.6), (0.45, 23.9), (0.55, 24.6), (0.0, 24.9)], hx("#E6DCC6"), mi, 1)                                              # the storey band
    band(B, W0, D0, [(0.0, 46.2), (0.35, 46.6), (0.45, 47.4), (0.95, 48.0), (1.05, 48.9), (0.55, 49.3), (0.3, 49.4)], hx("#EDE4D0"), mi, 2)          # the cornice
    band(B, W0, D0, [(0.3, 49.3), (0.25, 52.4), (-1.5, 52.4), (-1.5, 47.9)], hx("#D9D3C6"), mi, 2, 0.0)                                         # the parapet
    for k in range(4):                                                         # dentils under the cornice, half-round tiles over the parapet
        S = Side(k, W0, D0); n = int(2 * S.L // 5.4)
        if k != 2:
            for i in range(n): S.box(B, -S.L + (i + 0.5) * 2 * S.L / n, 0.5, 46.9, 1.5, 0.9, 0.9, hx("#E2D8C0"), mi, 0)
        n = int(2 * S.L // 2.7)
        for i in range(n):
            u = -S.L + (i + 0.5) * 2 * S.L / n; R = 1.48; r = rnd.uniform(0.9, 1.05); rows = []
            for o, z in ((1.15, 52.1), (-0.6, 53.15), (-2.2, 52.2)):
                rows.append([S.p(u + math.cos(a) * R, o + rnd.uniform(-0.08, 0.08), z + math.sin(a) * R * 0.62) for a in (math.pi, math.pi * 0.72, math.pi * 0.28, 0)])
            for a, b in zip(rows, rows[1:]):
                for q in range(3): f = face(B, [a[q], a[q + 1], b[q + 1], b[q]], (0, 0, 1), (r, r, r, 1), til); f.smooth = True; boxuv(B, [f], 9.0, (r * 7, 0))
            face(B, rows[0], S.n, hx("#7A3A28"), mi)
    for k in (0, 1, 2, 3):                                                      # quoins: long and short worn stones, wrapping every corner
        c = Vector(((-1, -1), (1, -1), (1, 1), (-1, 1))[k] + (0,)); z = 2.7
        for i in range(12):
            hh = rnd.uniform(4.6, 5.3)
            if z + hh > 46.2: break
            lx, ly = ((4.6, 2.8) if i % 2 else (2.8, 4.6))
            if k > 1: fs = bx(B, (c.x * (24.28 - lx / 2), c.y * (18.28 - ly / 2), z + hh / 2), (lx, ly, hh - 0.16), (rnd.uniform(0.92, 1.05),) * 3 + (1,), sto, bevel=0); boxuv(B, fs, 14, (rnd.random(), rnd.random()))      # (the back: plain)
            else: block(B, (c.x * (24.28 - lx / 2), c.y * (18.28 - ly / 2), z + hh / 2), (lx, ly, hh - 0.16), (rnd.uniform(0.92, 1.05),) * 3 + (1,), sto, rnd, bevel=0.28, jit=0.05, chip=0.12)
            z += hh
    def window(S, u, a, b, w, shut):
        d = -1.55; m = (a + b) / 2; g = [hx("#1C2A38"), hx("#30465A"), hx("#5A7890")]
        face(B, [S.p(u - w / 2, d - 0.3, a), S.p(u + w / 2, d - 0.3, a), S.p(u + w / 2, d - 0.3, m), S.p(u - w / 2, d - 0.3, m)], S.n, g[0], mi); face(B, [S.p(u - w / 2, d - 0.3, m), S.p(u + w / 2, d - 0.3, m), S.p(u + w / 2, d - 0.3, b), S.p(u - w / 2, d - 0.3, b)], S.n, g[1], mi)
        for s in (-1, 1):                                                      # drawn-back curtains, a slant of sky in the glass
            P = [S.p(u + s * w / 2, d - 0.2, b), S.p(u + s * w * 0.16, d - 0.2, b), S.p(u + s * w * 0.32, d - 0.2, m), S.p(u + s * w * 0.36, d - 0.2, a), S.p(u + s * w / 2, d - 0.2, a)]
            face(B, P, S.n, (0.62, 0.60, 0.55, 1), mi)
        for s in (-1, 1): S.box(B, u + s * (w / 2 - 0.3), d, m, 0.6, 0.6, b - a, CREAM, wood, 0); S.box(B, u, d, m + s * ((b - a) / 2 - 0.3), w, 0.6, 0.6, CREAM, wood, 0)
        S.box(B, u, d, m, 0.5, 0.5, b - a, CREAM, wood, 0); S.box(B, u, d - 0.05, m + (b - a) * 0.12, w, 0.35, 0.35, CREAM, wood, 0)
        fs = S.box(B, u, 0.45, a - 0.45, w + 1.8, 1.9, 0.9, WHITE, sto, 0); boxuv(B, fs, 14); fs = S.box(B, u, 0.15, b + 0.6, w + 1.6, 0.8, 1.2, WHITE, sto, 0); boxuv(B, fs, 14)
        if shut:
            for s in (-1, 1):
                ang = shut * (0.10 if s < 0 else 0.34); sw = w * 0.40; h0, h1 = a + 0.1, b - 0.1; hinge = S.p(u + s * (w / 2 + 0.1), 0.35, 0); n0 = set(B.bm.verts); c = u + s * (w / 2 + 0.1 + sw / 2)
                for q in (-1, 1): S.box(B, c + q * (sw / 2 - 0.22), 0.35, (h0 + h1) / 2, 0.44, 0.42, h1 - h0, BLUE, wood, 0)
                for z in (h0 + 0.3, m, h1 - 0.3): S.box(B, c, 0.35, z, sw - 0.8, 0.38, 0.6, BLUE, wood, 0)
                for z0, z1 in ((h0 + 0.6, m - 0.3), (m + 0.3, h1 - 0.6)):
                    N = 3 if z1 - z0 > 3.6 else 2
                    for q in range(N):
                        za, zb = z0 + (z1 - z0) * q / N, z0 + (z1 - z0) * (q + 1) / N; l, r = c - sw / 2 + 0.4, c + sw / 2 - 0.4
                        face(B, [S.p(l, 0.48, za), S.p(r, 0.48, za), S.p(r, 0.22, zb), S.p(l, 0.22, zb)], S.n, BLUE2, wood); face(B, [S.p(l, 0.22, zb), S.p(r, 0.22, zb), S.p(r, 0.48, zb), S.p(l, 0.48, zb)], (0, 0, -1), hx("#1E3A5C"), mi)
                q = Quaternion((0, 0, 1), -s * ang)
                for v in B.bm.verts:
                    if v not in n0: v.co = hinge + q @ (v.co - Vector((hinge.x, hinge.y, 0))) - Vector((0, 0, 0))
    for k, l in holes.items():
        S = Side(k, W0, D0)
        for (u, a, b, w) in l:
            if a > 3: window(S, u, a, b, w, 1 if k == 0 else 0)
    # the front door: a stone surround, a fan light, six raised panels, a ring knocker, two worn steps
    S = Side(0, W0, D0); u, a, b = -8.0, 2.4, 22.4
    for s in (-1, 1):
        z = a
        for i in range(4): block(B, S.p(u + s * 5.9, 0.15, z + 2.5), (1.9 if i % 2 else 2.4, 1.3, 4.85), WHITE, sto, rnd, bevel=0.22, jit=0.04, chip=0.1); z += 5.0
    block(B, S.p(u, 0.35, b + 1.1), (15.2, 1.7, 2.2), WHITE, sto, rnd, bevel=0.35, jit=0.05, chip=0.1); block(B, S.p(u, 0.55, b + 1.2), (2.4, 1.9, 2.9), hx("#FFFFFF"), sto, rnd, bevel=0.3, jit=0.04, chip=0)
    face(B, [S.p(u - 5, -1.8, a), S.p(u + 5, -1.8, a), S.p(u + 5, -1.8, b), S.p(u - 5, -1.8, b)], S.n, (0.05, 0.06, 0.08, 1), mi)
    for s in (-1, 1): S.box(B, u + s * 4.6, -1.0, (a + b) / 2, 0.8, 1.0, b - a, CREAM, wood, 0)
    S.box(B, u, -1.0, 18.9, 8.8, 0.9, 0.7, CREAM, wood, 0); S.box(B, u, -1.0, b - 0.35, 8.8, 0.9, 0.7, CREAM, wood, 0)
    face(B, [S.p(u - 4.2, -1.45, 19.2), S.p(u + 4.2, -1.45, 19.2), S.p(u + 4.2, -1.45, 21.8), S.p(u - 4.2, -1.45, 21.8)], S.n, hx("#D8B870"), mi)
    for q in (-2, 0, 2): S.box(B, u + q, -1.25, 20.5, 0.3, 0.3, 2.6, CREAM, wood, 0)
    S.box(B, u, -1.35, 10.5, 8.6, 0.6, 16.2, BLUE2, wood, 0)
    for s in (-1, 1):
        for z, hh in ((5.4, 4.0), (11.0, 5.0), (16.2, 3.2)): S.box(B, u + s * 2.05, -0.98, z, 3.0, 0.34, hh, BLUE, wood, 0)
    torus(B, S.p(u, -0.62, 13.8), 0.62, 0.16, 8, 3, BRASS, mi, axis=(0, 1, 0)); B.blob(S.p(u + 3.7, -0.75, 9.8), (0.42, 0.42, 0.42), 0, 1.0, BRASS, mi, None, amp=0, flat_bottom=False)
    block(B, S.p(u, 1.9, 0.6), (13.4, 2.4, 1.35), WHITE, sto, rnd, bevel=0.35, jit=0.06, chip=0.1); block(B, S.p(u, 0.7, 1.55), (11.6, 2.4, 1.6), WHITE, sto, rnd, bevel=0.35, jit=0.06, chip=0.1)
    # a wall lantern, the rain pipe, flower boxes under the upper windows, a climbing vine on the right corner
    p = S.p(u + 9.0, 0.2, 18.5); rod(B, p, p + Vector((0, -1.7, 0.6)), 0.18, 6, DARK, mi); lathe(B, [(0.001, 0), (0.6, 0), (0.85, 1.8), (0.001, 1.8)], 6, (1.0, 0.86, 0.52, 1), mi, c=tuple(p + Vector((0, -1.7, -1.6))), smooth=False); lathe(B, [(1.15, 1.75), (0.3, 2.6), (0.001, 2.7)], 6, DARK, mi, c=tuple(p + Vector((0, -1.7, -1.6))), smooth=False)
    rod(B, S.p(-20.1, 0.75, 2.4), S.p(-20.1, 0.75, 45.5), 0.55, 8, hx("#7E9098"), mi); rod(B, S.p(-20.1, 0.75, 2.6), S.p(-20.1, 2.1, 1.4), 0.55, 8, hx("#7E9098"), mi)
    for z in (9, 21, 33, 43): torus(B, S.p(-20.1, 0.75, z), 0.62, 0.2, 6, 3, hx("#55646C"), mi)
    lathe(B, [(0.6, 0), (1.3, 1.4), (1.3, 1.9), (0.2, 1.9)], 8, hx("#7E9098"), mi, c=tuple(S.p(-20.1, 0.95, 44.4)))
    GR = (hx("#5C8C3E"), hx("#78A84C"), hx("#44702E")); FL = (hx("#E0507A"), hx("#F0C24A"), hx("#F4F0F0"))
    def leaf(c, n, r, col):
        n = Vector(n).normalized(); t = n.orthogonal().normalized(); t = Quaternion(n, rnd.uniform(0, tau)) @ t; q = n.cross(t); c = Vector(c); B.quad([c - t * r, c - q * r * 0.6, c + t * r, c + q * r * 0.6], col, mi)
    for x in (-13, 1.5, 15):
        S.box(B, x, 1.75, 30.2, 6.6, 1.5, 1.5, (1.1, 1.1, 1.1, 1), til, 0.2)
        for i in range(14): r = rnd.uniform(-3.1, 3.1); leaf(S.p(x + r, 1.8 + rnd.uniform(-0.6, 0.8), 31.1 + rnd.uniform(0, 1.0)), (rnd.uniform(-0.6, 0.6), -1, rnd.uniform(0.1, 1)), rnd.uniform(0.55, 0.85), FL[(i // 2 + int(x)) % 3] if i % 2 else GR[i % 3])
    V = [Vector((22.6 + 0.8 * math.sin(z * 0.35), 0, z)) for z in range(0, 31, 3)]
    for p_, q_ in zip(V, V[1:]): rod(B, S.p(p_.x, 0.55, p_.z), S.p(q_.x, 0.55, q_.z), 0.26, 5, hx("#6A5038"), mi)
    for i in range(100):
        z = rnd.uniform(1.5, 32); sp = 1.4 + 2.0 * math.sin(z * 0.21) ** 2; x = 22.4 + rnd.gauss(0, sp * 0.6)
        if x > 23.9: Sr = Side(1, W0, D0); c = Sr.p(-18 + (x - 23.9) + 0.2, 0.7 + rnd.uniform(0, 0.5), z); nn = (1, rnd.uniform(-0.5, 0.5), rnd.uniform(0, 0.7))
        else: c = S.p(x, 0.75 + rnd.uniform(0, 0.8), z); nn = (rnd.uniform(-0.5, 0.5), -1, rnd.uniform(0, 0.7))
        leaf(c, nn, rnd.uniform(0.8, 1.3), FL[0] if i % 7 == 0 and z > 12 else GR[i % 3])
    def ftex(x, y):                                                             # four pale clay flags with sunk joints
        fx, fy = (x % 32) / 32, (y % 32) / 32; t = hash1(x // 32, y // 32, 2); n1 = noise.noise(Vector((x * 0.13, y * 0.13, 3))); g = (0.9 + 0.16 * t + 0.12 * n1) * (0.62 if min(fx, fy) < 0.06 else 1)
        return [v * g for v in (0.86, 0.66, 0.50)]
    flag = B.mat(material(name + "_flags", image(name + "_flags", 64, 64, ftex)))
    # the roof: clay flags, a plastered stair hutch with its own tiled lid, a hooped water butt on a frame
    B.quad([(-22.5, -16.5, 48.6), (22.5, -16.5, 48.6), (22.5, 16.5, 48.6), (-22.5, 16.5, 48.6)], (0.96, 0.96, 0.95, 1), flag, [(0, 0), (9, 0), (9, 6), (0, 6)])
    fs = bx(B, (10, 6, 51.6), (8, 8, 6), WHITE, sto, bevel=0.5); bx(B, (10, 1.9, 51.2), (4, 0.5, 5), BLUE, wood, bevel=0)
    for i in range(4): t = rnd.uniform(0.9, 1.05); block(B, (6.7 + i * 2.2, 6, 55.0), (2.1, 9.4, 0.9), (t, t, t, 1), til, rnd, bevel=0.3, jit=0.06)
    for x in (-15, -9):
        for y in (3, 9): rod(B, (x, y, 48.4), (x * 0.8 - 2.4, y * 0.8 + 1.2, 53.6), 0.4, 6, hx("#5A6268"), mi)
    lathe(B, [(0.001, 53.4), (4.0, 53.5), (4.4, 55.6), (4.1, 57.8), (3.9, 57.9), (2.0, 58.7), (0.001, 59.0)], 12, lambda i, k: (0.92 + 0.1 * (i % 2),) * 3 + (1,), til, c=(-12, 6, 0), uvu=3, uvv=0.08)
    for z, r in ((54.0, 4.12), (57.3, 4.2)): torus(B, (-12, 6, z), r, 0.16, 12, 3, DARK, mi)
    for f in list(B.bm.faces):                                                  # stone faces buried in the walls: never seen
        if f.material_index == sto and all(abs(v.co.x) < 23.95 and abs(v.co.y) < 17.95 and v.co.z < 47 for v in f.verts) and not (abs(f.calc_center_median().x + 8) < 6 and f.calc_center_median().y < 0): B.facecol.pop(f, None); B.bm.faces.remove(f)
    if os.environ.get('TALLY'): print('error tally', {B.mats[m].name: sum(len(f.verts) - 2 for f in B.bm.faces if f.material_index == m) for m in range(len(B.mats))})
    B.finish(name, ao=0.26, top=0.16, bounce=0.20)


@model
def lib_adobe_wall_mb1():
    name = "lib_adobe_wall_mb1"; rnd = random.Random(SEEDMB + 6); B = Builder()
    mud = B.mat(material(name + "_mud", tex_mud(name + "_mud", hx("#D49E6C"), hx("#A06C44"), hx("#EFCB8E"), 6))); mor = B.mat(material(name + "_mortar", tex_mud(name + "_mortar", hx("#C4A484"), hx("#94765A"), hx("#D8C09A"), 14, 64, 64)))
    wood = B.mat(material(name + "_wood", tex_planks(name + "_wood", hx("#9A7248"), hx("#50361F"), seed=4, boards=3))); mi = B.mat(material(name + "_vc"))
    BH = 2.55; ends = [24.0, 23.4, 17.6, 13.6, 7.0, 2.2, -13.0]
    TONE = [(1.0, 1.0, 1.0, 1), (0.86, 0.83, 0.82, 1), (1.12, 1.07, 1.0, 1), (0.94, 0.9, 0.86, 1)]
    for c, x1 in enumerate(ends):
        z = c * BH; head = c % 2 == 1; bw = 3.0 if head else 6.0; x = -23.8 + (1.5 if head else 0)
        if head: block(B, (-23.05, 0, z + BH / 2), (1.4, 4.7, BH - 0.3), rnd.choice(TONE), mud, rnd, bevel=0.3, jit=0.08)
        xs = []
        while x + bw * 0.6 < x1: xs.append(x); x += bw
        for x in xs:
            for w_ in ((0,) if head else (-1, 1)):
                block(B, (x + bw / 2, w_ * 1.22 + rnd.uniform(-0.12, 0.12), z + BH / 2 + rnd.uniform(-0.05, 0.05)), (bw - 0.32, 4.75 if head else 2.3, BH - 0.32), rnd.choice(TONE), mud, rnd, yaw=rnd.uniform(-0.02, 0.02), bevel=0.32, jit=0.08, chip=0.3)
        xe = xs[-1] + bw; fs = bx(B, ((-23.6 + xe - 0.3) / 2, 0, z + BH / 2), (xe - 0.3 + 23.6, 4.25, BH + 0.05), (0.80, 0.76, 0.72, 1), mor, bevel=0); boxuv(B, fs, 9)
        nx = ends[c + 1] if c + 1 < len(ends) else -24                            # fresh mortar spread where the next course will sit
        if xe - nx > 3 and c < 6: B.blob(((nx + xe) / 2 - 0.5, 0, z + BH - 0.12), ((xe - nx) / 2 - 0.5, 1.7, 0.34), 2, 1.0, (1.05, 1.02, 0.98, 1), mor, rnd, amp=0.4, uvs=0.3)
    # the rough foot of rubble it stands on
    for i in range(15): x = -23 + i * 3.3 + rnd.uniform(-0.8, 0.8); s = rnd.choice((-1, 1)); B.blob((x, s * rnd.uniform(2.6, 3.4), -0.25), (rnd.uniform(1.1, 1.9), rnd.uniform(0.9, 1.4), rnd.uniform(0.7, 1.2)), 1, 1.0, hx("#C9B49A"), mor, rnd, amp=0.4, uvs=0.3)
    # the mason's line: two stakes, a string at the next course
    for x in (-21.5, 25.6): log(B, (x, -4.1, -0.3), (x + 0.2, -4.0, 11.6), 0.42, wood, rnd, 6)
    rod(B, (-21.4, -4.0, 10.9), (25.7, -4.0, 10.7), 0.09, 4, hx("#F2E8CC"), mi)
    # a neat stack of bricks still to lay, two that slid off
    for c in range(3):
        for i in range(3 - (c == 2)):
            if c % 2: block(B, (32.2, -1.6 + i * 2.7, 1.3 + c * 2.35), (6.0, 2.4, 2.2), rnd.choice(TONE), mud, rnd, bevel=0.3, jit=0.08, yaw=rnd.uniform(-0.05, 0.05))
            else: block(B, (29.9 + i * 2.7 - (0 if c == 0 else 0.6), 1.2, 1.2 + c * 2.35), (2.4, 6.4, 2.2), rnd.choice(TONE), mud, rnd, bevel=0.3, jit=0.08, yaw=rnd.uniform(-0.05, 0.05))
    block(B, (26.2, 5.6, 1.1), (6.0, 2.4, 2.2), TONE[2], mud, rnd, yaw=0.5); block(B, (22.2, -7.4, 1.0), (6.0, 2.4, 2.2), TONE[1], mud, rnd, yaw=-0.7, pitch=0.05); block(B, (18.4, 5.2, 0.9), (3.4, 2.4, 2.0), TONE[0], mud, rnd, yaw=1.2, pitch=0.2)
    # the mixing tub (a hooped half barrel), a hoe across it, a heap of sand
    c = (34.0, -12.0, 0); lathe(B, [(3.35, 0), (3.85, 1.6), (4.0, 3.2), (3.55, 3.2), (3.4, 2.4)], 18, lambda i, k: (0.95 - 0.12 * (i % 2),) * 3 + (1,), wood, c=c, uvu=6, uvv=0.12)
    for z, r in ((0.8, 3.68), (2.5, 4.0)): torus(B, (c[0], c[1], z), r, 0.17, 18, 4, DARK, mi)
    B.blob((c[0], c[1], 2.1), (3.4, 3.4, 0.7), 2, 1.0, (0.9, 0.84, 0.78, 1), mor, rnd, amp=0.5, uvs=0.25)
    log(B, (28.6, -13.4, 3.9), (37.3, -10.6, 3.5), 0.3, wood, rnd, 6); block(B, (28.6, -13.4, 3.3), (0.35, 2.0, 1.8), hx("#6A6E72"), mi, rnd, yaw=0.3, bevel=0.08, jit=0.02)
    rings, seg = 6, 20; prev = None; fs = []; cx, cy = 18.2, -11.2
    for a in range(rings + 1):
        t = a / rings; ring = []
        for q in range(1 if a == 0 else seg):
            an = q / seg * tau; w_ = 1 + 0.2 * noise.noise(Vector((math.cos(an) * 1.3, math.sin(an) * 1.3, 7))); ring.append(B.bm.verts.new((cx + math.cos(an) * 6.4 * t * w_, cy + math.sin(an) * 4.4 * t * w_, 3.3 * (0.5 + 0.5 * math.cos(math.pi * t)) - 0.28 * t ** 4)))
        if prev:
            for q in range(seg): fs.append(B.bm.faces.new([prev[0] if len(prev) == 1 else prev[q], ring[q], ring[(q + 1) % seg]] + ([] if len(prev) == 1 else [prev[(q + 1) % seg]])))
        prev = ring
    B.tag(fs, hx("#FFF0D4"), mor); boxuv(B, fs, 9)
    for f in fs: f.smooth = True
    B.finish(name, ao=0.28, top=0.26, bounce=0.08)


def ruinwall(name, tall):
    rnd = random.Random(SEEDMB + (41 if tall else 40)); B = Builder(); H0 = 26.0 if tall else 14.0
    st = B.mat(material(name + "_stone", tex_stone(name + "_stone", hx("#8C8076"), hx("#4C443E"), hx("#B4AC98"), 21 if tall else 20))); wood = B.mat(material(name + "_char", tex_planks(name + "_char", hx("#4A3E36"), hx("#181412"), seed=3, boards=3))); mi = B.mat(material(name + "_vc"))
    def top(x): return H0 * (1.0 - 0.42 * (x / 16) ** 1.4) + 2.4 * math.sin(x * 0.9 + (3 if tall else 0))
    TONE = [(1.0, 0.97, 0.93, 1), (0.82, 0.79, 0.76, 1), (1.14, 1.08, 1.0, 1), (0.66, 0.63, 0.61, 1)]
    cx, cz, R, sill = 8.0, 15.0, 3.6, 8.0; hw = R
    z = 0.0; rows = []; tops = []; Hm = 23.9 if tall else 13.9
    while z < H0: h = rnd.choice((1.75, 2.0, 2.3)); rows.append((z, h)); z += h
    for c, (z, h) in enumerate(rows):
        x = 0.0; seg = []
        while x < 15.99:
            w = rnd.uniform(2.4, 4.8) * (0.62 if x == 0 and c % 2 else 1); b = x + w
            if 16 - b < 1.5: b = 16.0
            seg.append((x, b)); x = b
        run = []
        for a, b in seg:
            parts = [(a, b)]
            if tall and z + h > sill - 0.9 and z < cz + R + 1.4:                 # cut round the window and the arch's ring
                zz = z + h / 2; half = hw if zz < cz else math.sqrt(max(0, (R + 1.7) ** 2 - (zz - cz) ** 2)); half = 4.3 if zz < sill else half; lo, hi = cx - half, cx + half
                parts = [p for p in ((a, min(b, lo)), (max(a, hi), b)) if p[1] - p[0] > 0.7]
            for p, q in parts:
                if z + h > Hm or z + h > top((p + q) / 2) + 0.3 and not (z < 0.1): continue
                tops.append((p, q, z + h)); run.append((p, q))
                d = 4.0 + rnd.uniform(-0.12, 0.22); d2 = 4.0 + rnd.uniform(-0.12, 0.22); lean = 0.0
                hexa8(B, [(p + 0.09, -d, z + 0.07), (q - 0.09, -d, z + 0.07), (q - 0.09, d2, z + 0.07), (p + 0.09, d2, z + 0.07), (p + 0.09, -d, z + h - 0.07), (q - 0.09, -d, z + h - 0.07), (q - 0.09, d2, z + h - 0.07), (p + 0.09, d2, z + h - 0.07)], TONE[3] if rnd.random() < 0.18 else rnd.choice(TONE[:3]), st, rnd, bevel=0.3, jit=0.07, scale=11.0, chip=0.4)
        i = 0
        while i < len(run):                                                       # the mortar behind the joints: one bed a run, set back at its ends
            j = i
            while j + 1 < len(run) and run[j + 1][0] - run[j][1] < 0.1: j += 1
            p, q = run[i][0] + 0.55, run[j][1] - 0.55; i = j + 1
            if q > p: fs = bx(B, ((p + q) / 2, 0, z + h / 2 - 0.3), (q - p, 7.2, h - 0.2), (0.62, 0.57, 0.52, 1), st, bevel=0); boxuv(B, fs, 11)
    for i in range(9 if tall else 11):                                           # the rubble core showing along the broken top
        x = rnd.uniform(1, 15)
        if tall and abs(x - cx) < 5.6: continue
        zt = max([t for p, q, t in tops if p + 0.5 < x < q - 0.5] or [0.4]); B.blob((x, rnd.uniform(-2.4, 2.4), zt - 0.35), (rnd.uniform(0.9, 1.5), rnd.uniform(0.8, 1.4), rnd.uniform(0.6, 0.95)), 1, 1.0, rnd.choice(TONE), st, rnd, amp=0.5, uvs=0.35)
    if tall:
        n = 9
        for k in range(n):                                                         # the arch: wedge stones, a deeper keystone, the last two slipping
            a0, a1 = k / n * math.pi + 0.012, (k + 1) / n * math.pi - 0.012; key = k == n // 2; r1 = R + (2.5 if key else 1.75); y = 4.45 if key else 4.2; dz = 0.0
            P = lambda a, r, yy: (cx + math.cos(a) * r, yy, cz + math.sin(a) * r + dz)
            hexa8(B, [P(a0, R, -y), P(a0, r1, -y), P(a0, r1, y), P(a0, R, y), P(a1, R, -y), P(a1, r1, -y), P(a1, r1, y), P(a1, R, y)], TONE[2] if k % 2 else TONE[0], st, rnd, bevel=0.24, jit=0.05, scale=11.0, chip=0.15)
        block(B, (cx, 0, sill - 0.95), (8.4, 9.1, 1.9), TONE[2], st, rnd, bevel=0.3, jit=0.06, scale=11.0, chip=0.5)
        for q, zt in ((-1.8, 17.5), (0.1, 11.0), (1.9, 12.6)): rod(B, (cx + q, 0.4, sill - 0.2), (cx + q + (0.5 if zt < 14 else 0), 0.4 - (0.7 if zt < 14 else 0), zt), 0.24, 6, hx("#5A3A2A"), mi, caps=True)       # what is left of the bars
        rod(B, (cx - 3.4, 0.4, 11.6), (cx - 0.2, 0.4, 11.9), 0.2, 6, hx("#5A3A2A"), mi, caps=True)
    log(B, (10.8 if not tall else 13.2, 3.2, 3.4 if not tall else 4.4), (12.6 if not tall else 14.6, 7.6, 0.4), 0.62, wood, rnd, 7)                         # a charred beam fallen against the back
    # fallen blocks and a skirt of rubble, front and back
    for k in range(5): s = 1 if k % 2 else -1; block(B, (rnd.uniform(1.8, 14.2), s * rnd.uniform(5.4, 7.0) if (s > 0 or tall) else -3.6, 0.75), (rnd.uniform(2.2, 3.4), rnd.uniform(1.4, 2.0) if not tall else rnd.uniform(1.8, 2.6), 1.6), rnd.choice(TONE), st, rnd, yaw=rnd.uniform(-0.05, 0.05) if (s < 0 and not tall) else rnd.uniform(0, 3), pitch=rnd.uniform(-0.3, 0.3), bevel=0.3, scale=11.0)
    if tall: block(B, (4.6, -8.4, 0.8), (3.0, 2.2, 1.7), TONE[1], st, rnd, yaw=0.5, pitch=0.2)
    block(B, (9.8 if tall else 5.2, 6.4 if tall else 9.0, 0.8), (3.2, 2.2, 1.7), TONE[0], st, rnd, yaw=2.4, pitch=-0.15)
    for k in range(16): s = 1 if k % 2 else -1; B.blob((0.9 + k * 0.94, s * rnd.uniform(3.9, 5.4 if s > 0 or tall else 4.0), -0.12), (rnd.uniform(0.6, 1.2), rnd.uniform(0.5, 1.0) if s > 0 or tall else 0.5, rnd.uniform(0.45, 0.8)), 1, 1.0, rnd.choice(TONE), st, rnd, amp=0.45, uvs=0.35)
    B.finish(name, ao=0.36, top=0.26, bounce=0.02)


@model
def lib_ruinwall_a_mb1(): ruinwall("lib_ruinwall_a_mb1", False)
@model
def lib_ruinwall_b_mb1(): ruinwall("lib_ruinwall_b_mb1", True)


@model
def lib_rock_steps_mb1():
    name = "lib_rock_steps_mb1"; rnd = random.Random(SEEDMB + 9); B = Builder()
    rock = B.mat(material(name + "_rock", tex_rock(name + "_rock", hx("#978C80"), hx("#6C645C"), hx("#B4AA9A"), 31))); st = B.mat(material(name + "_tread", tex_stone(name + "_tread", hx("#C2B8A8"), hx("#8E8478"), hx("#D8D2BE"), 32))); mi = B.mat(material(name + "_vc"))
    n = 9; blobs = []
    for k in range(n):                                                             # the flank under and beside the flight, rising with it
        y = -22.0 + k * 44.0 / n + 2.4; z = 20.0 * k / (n - 1)
        blobs.append(((0, y, z / 2 - 4.2), (9.0, 4.2, z / 2 + 3.0)))
        blobs.append(((-9.0, y, z / 2 - 1.4), (2.0, 3.6, z / 2 + 1.6)))
        if k % 2 == 0: blobs.append(((8.6, y, z / 2 - 3.4), (1.8, 4.4, z / 2 + 2.0)))
    blobs += [((0, 19.2, 8.4), (10.2, 3.2, 12.4)), ((0, 14.6, 6.0), (9.6, 3.2, 12.0))]                   # right up under the top treads
    V, F = carve(blobs, 0.95, 2300, 0.34, None, 5, floor=3.0)
    V = [Vector((max(-11.6, min(10.7, v.x)), max(-22.1, min(22.0, v.y)), v.z)) for v in V]
    def under(v):                                                                # never up through a tread
        k = max(0, min(n - 1, int((v.y + 22.0 - 0.5) / (44.0 / n)))); return Vector((v.x, v.y, min(v.z, 20.0 * k / (n - 1) - 0.9))) if abs(v.x) < 9.5 else v
    V = [under(v) for v in V]
    add(B, V, F, rock, lambda c, nn: (0.80, 0.78, 0.76, 1), 0.045)
    for k in range(n):                                                             # the treads: long worn slabs, some in two, a hollow trodden in the middle
        y = -22.0 + k * 44.0 / n; z = 20.0 * k / (n - 1); j = rnd.uniform(-0.3, 0.3); xa, xb = -9.6 + j, 9.6 + j; cut = [xa, xb] if k % 3 else [xa, rnd.uniform(-3, 3), xb]
        for a, b in zip(cut, cut[1:]):
            m = max(2, round((b - a) / 4.0)); t = rnd.uniform(0.92, 1.08); pr = [(-0.05, -3.4 if k else -2.1), (-0.2, -0.55), (0.12, -0.05), (5.1, 0.06), (5.2, -2.2)]; R = []
            for i in range(m + 1):
                x = a + 0.02 + (b - a - 0.04) * i / m; wear = -0.26 * math.exp(-(x / 4.2) ** 2); e = 0.14 * noise.noise(Vector((x * 0.6, k * 3, 0)))
                R.append([B.bm.verts.new((x, y + yy + (e if q < 3 else 0) - (wear * 0.8 if q in (1, 2) else 0), z + zz + (wear * (1 if q == 2 else 0.5) if q in (2, 3) else 0))) for q, (yy, zz) in enumerate(pr)])
            fs = [B.bm.faces.new([R[i][q], R[i + 1][q], R[i + 1][q + 1], R[i][q + 1]]) for i in range(m) for q in range(4)] + [B.bm.faces.new(R[0][::1]), B.bm.faces.new(R[-1][::-1])]
            B.tag(fs, (t, t, t, 1), st); boxuv(B, fs, 13.0, (rnd.random(), rnd.random()))
            for f in fs[:-2]: f.smooth = True
            for f in fs[:-2]:
                for e_ in f.edges:
                    if len(e_.link_faces) == 2 and e_.calc_face_angle(0) > 0.9: e_.smooth = False
    for k in range(12): i = rnd.randint(0, 8); y = -22 + i * 44 / n + rnd.uniform(1.5, 4); z = 20.0 * i / 8; s = rnd.choice((-1, 1)); r = rnd.uniform(0.5, 1.1); B.blob((s * rnd.uniform(8.0, 9.2), y, z - 0.1), (r, r * 0.8, r * 0.7), 1, 1.0, WHITE, rock, rnd, amp=0.4, uvs=0.5)
    B.finish(name, ao=0.24, top=0.26, bounce=0.06)


# ---- run: export with JPEG pictures, hold every model to the old one's bounds --------------------------------------------------------
BOUNDS = {   # the models these replace: (lo, hi) in Blender axes
    "lib_j1_house_20_mb1": ((-24.84, -21.00, -0.08), (27.77, 24.56, 23.87)), "lib_j1_house_36_mb1": ((-25.22, -25.17, -0.04), (24.03, 28.43, 40.57)), "lib_j1_house_50_mb1": ((-24.03, -22.00, -0.08), (27.32, 23.27, 54.17)),
    "lib_wt_house_mb1": ((-25.20, -21.30, -0.08), (25.20, 19.00, 59.00)), "lib_adobe_wall_mb1": ((-23.83, -16.00, -0.29), (38.00, 7.76, 17.85)), "lib_ruinwall_a_mb1": ((0, -4.18, -0.20), (16.00, 10.71, 13.95)),
    "lib_ruinwall_b_mb1": ((-0.09, -10.60, -0.20), (16.00, 7.83, 23.95)), "lib_rock_steps_mb1": ((-11.72, -22.20, -2.10), (10.80, 22.11, 20.50))}


def export_jpg(name):
    path = os.path.join(OUT, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_apply=True, export_animations=False, export_skins=False, export_extras=False, export_cameras=False, export_lights=False,
                              export_materials="EXPORT", export_texcoords=True, export_image_format="JPEG", export_jpeg_quality=88, export_vertex_color="ACTIVE")
    ob = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]; me = ob.data; tris = sum(len(p.vertices) - 2 for p in me.polygons)
    lo = [min(v.co[k] for v in me.vertices) for k in range(3)]; hi = [max(v.co[k] for v in me.vertices) for k in range(3)]; a, b = BOUNDS[name]
    off = [max(abs(lo[k] - a[k]), abs(hi[k] - b[k])) / (b[k] - a[k]) for k in range(3)]
    thin = sum(1 for p in me.polygons if len(p.vertices) == 3 and p.area > 0.5 and max((me.vertices[p.vertices[i]].co - me.vertices[p.vertices[(i + 1) % 3]].co).length for i in range(3)) ** 2 > 60 * p.area)
    print("EXPORTED", name, os.path.getsize(path), "bytes", tris, "tris lo", [round(v, 2) for v in lo], "hi", [round(v, 2) for v in hi], "off %", [round(v * 100, 1) for v in off], "slivers", thin)
    return path, tris


manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_mb1.py", "seed": SEEDMB, "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset(); fn(); p, tris = export_jpg(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
    preview(name)
if not ONLY:
    with open(os.path.join(OUT, "library_mb1_manifest.json"), "w") as f: json.dump(manifest, f, indent=1)
print("DONE")
