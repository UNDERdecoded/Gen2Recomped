# COLOSSEUM+ asset library (DA1, 2026-12-30; user: "add some more special areas in the deserts storm area, buildings, ruins, quests ...
# special caves"): ORIGINAL models (no disc data, no game art; every shape and texture generated here):
#   * lib_buried_inn_da1    a mud-brick caravan inn the storm has half swallowed: leaning walls, round towers with timber ends,
#                           a deep pointed gate with lit doors, two domes, an awning, a sea of sand against its back
#   * lib_wind_temple_da1   the wind temple: tall curved stone blades round a drum of open arches, a split dome, a stepped foot
#   * lib_sand_ship_da1     a great timber ship aground in the salt: lofted hull, bare ribs at the break, a torn sail
#   * lib_salt_organ_da1    a fan of fluted salt pipes grown together, crystals at the foot
#   * lib_salt_column_da1   a flowstone column of salt          * lib_salt_bell_da1   an old bronze bell in a salt-crusted arch
# Helpers = make_library_models_fos1.py's (carve, tex_rock, tex_blocks, lathe, tube, shell, drift). Fronts face -Y.
#   blender.exe -b --factory-startup --python make_library_models_da1.py -- <outdir> [name,name,...]
# then: python tools/colosseum_plus/fixglb.py <fixdir> <outdir>/*.glb (faces that share a plane set a hair apart), then data/models.
import os, sys
_h3 = os.path.dirname(os.path.abspath(__file__))
_s3 = open(os.path.join(_h3, "make_library_models_fos1.py"), encoding="utf-8").read()
exec(_s3.split("@model\ndef lib_sand_tower_fos1")[0])
_RUN = _RUN.replace("make_library_models_fos1.py", "make_library_models_da1.py").replace("library_fos1_manifest", "library_da1_manifest")
MODELS.clear()
SEEDD = 7301; SEEDRT = SEEDD
DARKW, WOOD, LIT = hx("#2A1C12"), hx("#8A5E38"), (1.0, 0.82, 0.46, 1)


def tube(B, pts, rad, seg, color, mi, uv=0.02):
    """fos1's tube with real uvs (grain along it) and caps in its own colour"""
    rings = []; up0 = Vector((0.13, 0.31, 0.94)); run = 0.0; vv = []
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized(); a = d.cross(up0)
        a = a.normalized() if a.length > 0.05 else d.cross(Vector((1, 0, 0))).normalized()
        b = d.cross(a).normalized(); rings.append([B.bm.verts.new(p + (a * math.cos(k / seg * tau) + b * math.sin(k / seg * tau)) * rad[i]) for k in range(seg)])
        run += (p - pts[i - 1]).length if i else 0; vv.append(run * uv)
    for i in range(len(rings) - 1):
        for k in range(seg):
            f = B.bm.faces.new([rings[i][k], rings[i][(k + 1) % seg], rings[i + 1][(k + 1) % seg], rings[i + 1][k]]); f.smooth = True; f.material_index = mi; B.facecol[f] = color(i) if callable(color) else color
            for l, (u, v) in zip(f.loops, ((k, i), (k + 1, i), (k + 1, i + 1), (k, i + 1))): l[B.uv].uv = (vv[v], 0.105 + 0.06 * u / seg)
    for q, r in ((0, rings[0][::-1]), (len(pts) - 2, rings[-1])):
        f = B.bm.faces.new(r); f.material_index = mi; B.facecol[f] = color(q) if callable(color) else color
        for l in f.loops: l[B.uv].uv = (0.4, 0.14)


def loft(B, rings, mi, color=WHITE, closed=True, uvu=1.0, uvv=1.0, smooth=True, flip=False, cap0=None, cap1=None, swap=False):
    """skin a list of rings (equal counts of points); uvs run round (u) and along (v); caps = a colour"""
    R = [[B.bm.verts.new(p) for p in r] for r in rings]; n = len(R[0]); m = n if closed else n - 1; fs = []
    for i in range(len(R) - 1):
        for k in range(m):
            q = [R[i][k], R[i][(k + 1) % n], R[i + 1][(k + 1) % n], R[i + 1][k]]; uv = [(k / m * uvu, i / (len(R) - 1) * uvv), ((k + 1) / m * uvu, i / (len(R) - 1) * uvv), ((k + 1) / m * uvu, (i + 1) / (len(R) - 1) * uvv), (k / m * uvu, (i + 1) / (len(R) - 1) * uvv)]
            if swap: uv = [(b, a) for a, b in uv]
            if flip: q, uv = q[::-1], uv[::-1]
            try: f = B.bm.faces.new(q)
            except ValueError: continue
            f.smooth = smooth; f.material_index = mi; B.facecol[f] = color(i, k) if callable(color) else color
            for l, c in zip(f.loops, uv): l[B.uv].uv = c
            fs.append(f)
    for c, r in ((cap0, R[0][::-1]), (cap1, R[-1])):
        if c is None: continue
        f = B.bm.faces.new(r[::-1] if flip else r); f.material_index = mi; B.facecol[f] = c
        for l in f.loops: l[B.uv].uv = (l.vert.co.x * 0.02, l.vert.co.z * 0.02)
    return fs


def img_new(name, w, h, fn):
    img = bpy.data.images.new(name, w, h, alpha=False); px = [0.0] * (w * h * 4)
    for y in range(h):
        for x in range(w):
            u, v = x / w * tau, y / h * tau; P = Vector((math.cos(u) * 1.8, math.sin(u) * 1.8, math.cos(v) * 1.8)) + Vector((math.sin(v) * 1.8, 0, 0))
            c = fn(x / w, y / h, P); i = (y * w + x) * 4
            for k in range(3): px[i + k] = max(0.0, min(1.0, c[k]))
            px[i + 3] = 1.0
    img.pixels = px; img.pack(); return img


def tex_adobe(name, a, b, seed):
    """hand-smoothed mud plaster: broad trowel sweeps, straw flecks, a few patches fallen to the brick"""
    S = Vector((seed, seed * 0.3, 0)); rnd = random.Random(seed)
    def fn(x, y, P):
        n1, n2, n3 = noise.noise((P + S) * 1.3), noise.noise((P + S) * 4.5), noise.noise((P + S) * 15.0); m = max(0, min(1, 0.45 + n1 * 0.9)); g = 0.96 + 0.09 * n2 + 0.07 * n3
        c = [a[k] * (1 - m) + b[k] * m for k in range(3)]
        if n1 + 0.4 * n2 > 0.52:                                # the bricks under it
            r = int(y * 22); fx = (x * 11 + 0.5 * (r % 2)) % 1; fy = (y * 22) % 1; j = min(fx * 2, (1 - fx) * 2, fy, 1 - fy); g *= 0.88 if j > 0.16 else 0.62
        if n3 > 0.42: g *= 1.10
        return [t * g for t in c]
    return img_new(name, 192, 192, fn)


def tex_planks(name, a, b, seed, rows=12):
    """bleached ship's planking: long strakes, butts, grain, nail heads, silvered edges"""
    rnd = random.Random(seed); tone = [[rnd.uniform(0.74, 1.12) for _ in range(3)] for _ in range(rows)]; off = [rnd.random() for _ in range(rows)]
    def fn(x, y, P):
        r = int(y * rows) % rows; fy = (y * rows) % 1; xx = (x * 3 + off[r]) % 3; c = int(xx) % 3; fx = xx % 1; g = tone[r][c]
        gr = noise.noise(Vector((math.cos(x * tau) * 1.5, math.sin(x * tau) * 1.5, y * rows * 5 + seed))); gr2 = noise.noise(P * 7); m = max(0, min(1, 0.5 + noise.noise(P * 1.4) * 1.1))
        g *= 0.95 + 0.20 * gr + 0.08 * gr2
        if min(fy, 1 - fy) < 0.07: g *= 0.42
        elif fy > 0.85: g *= 1.12
        if min(fx, 1 - fx) < 0.012: g *= 0.5
        if 0.02 < fx < 0.045 and (abs(fy - 0.28) < 0.07 or abs(fy - 0.72) < 0.07): g *= 0.45
        return [(a[k] * (1 - m) + b[k] * m) * g for k in range(3)]
    return img_new(name, 192, 192, fn)


def tex_salt(name, a, b, seed):
    """salt flowstone: soft vertical flutes, milky bands, a crystal sparkle"""
    S = Vector((seed, 1, 0))
    def fn(x, y, P):
        n1, n2, n3 = noise.noise((P + S) * 1.4), noise.noise((P + S) * 5), noise.noise((P + S) * 18); fl = 0.5 + 0.5 * math.sin(x * tau * 9 + n1 * 1.2); bd = 0.5 + 0.5 * math.sin(y * tau * 4 + n1 * 3); m = max(0, min(1, 0.25 * fl + 0.45 * bd + 0.3 * n2)); g = 0.93 + 0.08 * fl + 0.06 * n2
        if n3 > 0.38: g *= 1.13
        if fl < 0.05: g *= 0.93
        return [(a[k] * (1 - m) + b[k] * m) * g for k in range(3)]
    return img_new(name, 160, 160, fn)


def xform(B, n0, M, t=(0, 0, 0)):
    for v in B.bm.verts:
        if v not in n0: v.co = M @ v.co + Vector(t)


def arch(w, h, n=9, point=0.35):
    """a pointed arch's outline from the left foot over the top to the right foot (x, z)"""
    out = [(-w, 0.0)]; s = h - w * (1 + point)
    for i in range(n + 1):
        t = i / n; a = math.pi * (1 - t); out.append((math.cos(a) * w, s + math.sin(a) * w * (1 + point * (1 - abs(2 * t - 1)) ** 0.8)))
    return out + [(w, 0.0)]


def archway(B, w, h, depth, mw, mi, col, inner, back, y0=0.0, n=9, bmi=None):
    """a deep arched opening facing -Y: a rounded moulding round it, the reveal, the dark (or lit) back"""
    A = arch(w, h, n); O = arch(w + mw, h + mw, n)
    pr = [(O, y0 + 1.0), (O, y0 - 1.6), ([((a[0] + b[0]) / 2, (a[1] + b[1]) / 2) for a, b in zip(A, O)], y0 - 2.8), (A, y0 - 1.8), (A, y0 + depth)]
    loft(B, [[(p[0], y, p[1]) for p in P] for P, y in pr], mi, lambda i, k: col if i < 3 else inner, closed=False, uvu=2.0, uvv=0.6, flip=True)
    f = B.bm.faces.new([B.bm.verts.new((p[0], y0 + depth, p[1])) for p in A][::-1]); f.material_index = mi if bmi is None else bmi; B.facecol[f] = back
    for l in f.loops: l[B.uv].uv = (0.5, 0.5)


def drift(B, cx, cy, rx, ry, h, k, mi, sand=SAND, seg=22, lee=0.30):
    """a wind-made dune: a long back, a crest pushed to the lee side, a skirt that feathers out"""
    prev = None; fs = []; n = 7; a0 = 0.6 + k * 0.9
    for a in range(n + 1):
        t = a / n; ring = []
        for q in range(1 if a == 0 else seg):
            an = q / seg * tau; w = 1 + 0.20 * noise.noise(Vector((math.cos(an) * 1.2 + k, math.sin(an) * 1.2, 0))); sh = lee * (1 - t) ** 1.3
            x, y = cx + (math.cos(an) * t * w + math.cos(a0) * sh) * rx, cy + (math.sin(an) * t * w + math.sin(a0) * sh) * ry
            z = h * max(0, 1 - t * t) ** 1.7 * (1 + 0.16 * noise.noise(Vector((x * 0.03, y * 0.03, k)))) - 2.5 * t ** 6; ring.append(B.bm.verts.new((x, y, z)))
        if prev:
            for q in range(seg): fs.append(B.bm.faces.new([prev[0], ring[q], ring[(q + 1) % seg]] if len(prev) == 1 else [prev[q], ring[q], ring[(q + 1) % seg], prev[(q + 1) % seg]]))
        prev = ring
    B.tag(fs, WHITE, mi, "top", 0.6)
    for f in fs: f.smooth = True


def merlon(B, c, a, w, d, h, mi, col):
    """a hand-shaped battlement: a stepped, rounded tooth standing at c, its broad side along a"""
    ca, sa = math.cos(a), math.sin(a); R = []
    for z, k in ((-2, 1.0), (h * 0.45, 0.94), (h * 0.55, 0.66), (h * 0.9, 0.56), (h, 0.30)):
        R.append([Vector((c[0] + ca * x - sa * y, c[1] + sa * x + ca * y, c[2] + z)) for x, y in [(math.copysign(abs(math.cos(b)) ** 0.5, math.cos(b)) * w * k, math.copysign(abs(math.sin(b)) ** 0.5, math.sin(b)) * d * (0.6 + 0.4 * k)) for b in [j / 6 * tau + 0.3 for j in range(6)]]])
    loft(B, R, mi, col, uvu=0.4, uvv=0.12, cap1=col)


def finial(B, c, s, mi, col):
    lathe(B, [(2.2 * s, 0), (0.7 * s, 1.5 * s), (0.7 * s, 3 * s), (1.9 * s, 4.6 * s), (0.6 * s, 6.4 * s), (0.5 * s, 8 * s), (1.1 * s, 9.2 * s), (0.001, 13 * s)], 8, col, mi, c=c)


@model
def lib_buried_inn_da1():
    rnd = random.Random(SEEDD); B = Builder(); name = "da1_inn"
    ad = B.mat(material(name + "_adobe", tex_adobe(name + "_adobe", hx("#DDA873"), hx("#C98C58"), 5))); sand = B.mat(material(name + "_sand", tex_rock(name + "_sand", hx("#DFAE70"), hx("#D29C5E"), hx("#E8BC82"), 12))); mi = B.mat(material(name + "_vc")); wd = B.mat(material(name + "_wood", tex_planks(name + "_wood", hx("#8A6038"), hx("#6E4A2C"), 8, 6)))
    TRIM, TEAL = hx("#FFF0D8"), hx("#3FA8A0"); HX, HY, RC = 100, 72, 26
    def loop(off, z, k=0.0):                                    # a rounded rectangle, leaning and swelling like hand-built mud
        out = []
        for i in range(48):
            t = i / 48 * tau; c, s = math.cos(t), math.sin(t); e = 0.42; x = math.copysign(abs(c) ** e, c) * (HX + off); y = math.copysign(abs(s) ** e, s) * (HY + off)
            b = 1.8 * noise.noise(Vector((x * 0.03, y * 0.03, z * 0.05 + k))); out.append((x + c * b, y + s * b, z + 1.6 * noise.noise(Vector((x * 0.04, y * 0.04, 7))) * (z > 40)))
        return out
    loft(B, [loop(6, -8), loop(5, 6), loop(3, 14), loop(1, 30), loop(-1, 48), loop(-2, 58), loop(1.5, 60), loop(1.5, 65), loop(-8, 66), loop(-8, 52)], ad, lambda i, k: WHITE if i not in (6, 7) else TRIM, uvu=9, uvv=1.4)
    loft(B, [loop(-8, 53), [(0, 0, 55)] * 48], ad, hx("#D9B48A"), uvu=3, uvv=1)
    for i in range(34):                                         # rounded merlons, worn, some gone
        if rnd.random() < 0.16: continue
        t = (i + 0.5) / 34 * tau; c, s = math.cos(t), math.sin(t); x, y = math.copysign(abs(c) ** 0.42, c) * (HX - 3), math.copysign(abs(s) ** 0.42, s) * (HY - 3); h = rnd.uniform(8, 11)
        if abs(x) < 34 and y < 0: continue
        merlon(B, (x, y, 65), 0 if abs(y) >= HY - 5 else math.pi / 2, 5.2, 3.0, h, ad, TRIM)
    for sx, sy, r, h in ((-1, -1, 21, 92), (1, -1, 19, 80), (1, 1, 21, 84), (-1, 1, 17, 72)):   # corner towers, a bulge and a waist, timber ends
        cx, cy = sx * (HX - 6), sy * (HY - 6); lx, ly = sx * 1.5, sy * 1.0; n0 = set(B.bm.verts)
        prof = [(r + 5, -8), (r + 4, 4), (r + 1.5, 18), (r, h * 0.45), (r - 2, h * 0.7), (r - 2.6, h * 0.82), (r + 1.4, h * 0.86), (r + 1.4, h * 0.93), (r - 3, h * 0.94), (r - 3, h * 0.88), (0.001, h * 0.88)]
        lathe(B, prof, 18, lambda i, k: TRIM if i in (6, 7) else WHITE, ad, uvu=4.0, uvv=0.018)
        for v in B.bm.verts:
            if v not in n0: a = math.atan2(v.co.y, v.co.x); g = 1 + 0.045 * noise.noise(Vector((math.cos(a) * 1.4 + sx, math.sin(a) * 1.4 + sy, v.co.z * 0.04))); v.co = Vector((v.co.x * g + cx + lx * v.co.z * 0.04, v.co.y * g + cy + ly * v.co.z * 0.03, v.co.z))
        for k in range(8): a = k / 8 * tau; merlon(B, (cx + lx * h * 0.036 + math.cos(a) * (r - 0.8), cy + math.sin(a) * (r - 0.8), h * 0.93), a + math.pi / 2, 4.4, 2.4, 9.5, ad, TRIM)
        for z in (h * 0.42, h * 0.68):
            for k in range(6): a = k / 6 * tau + z; d = Vector((math.cos(a), math.sin(a), 0.12)); p = Vector((cx + lx * z * 0.04, cy, z)); rod(B, p + d * (r - 5), p + d * (r + rnd.uniform(4.5, 7)), 1.0, 5, WOOD, mi)
    # the gate house: a tall front with a deep pointed gate, lit doors behind it, carved bands, lanterns
    n0 = set(B.bm.verts); G = []
    for z, w, d in ((-8, 36, 20), (4, 35, 19), (30, 33.5, 17.5), (62, 32, 16), (78, 31.5, 15.5), (80, 34, 18), (86, 34, 18), (87, 30, 14)):
        ring = []
        for i in range(28): t = i / 28 * tau; c, s = math.cos(t), math.sin(t); ring.append((math.copysign(abs(c) ** 0.24, c) * w, -HY - 6 + math.copysign(abs(s) ** 0.24, s) * d, z))
        G.append(ring)
    loft(B, G, ad, lambda i, k: TRIM if i in (4, 5, 6) else WHITE, uvu=5, uvv=1.5, cap1=hx("#D9B48A"))
    for k in range(5): merlon(B, (-26 + k * 13, -HY - 20, 87), 0, 5.4, 3.0, 10 if k != 2 else 15, ad, TRIM)
    YF = -HY - 33.4; archway(B, 19, 58, 6.2, 5, ad, TRIM, hx("#B98556"), hx("#2A1A10"), y0=YF, n=12); archway(B, 12, 37, 3.0, 2.4, ad, TEAL, hx("#7A4E30"), LIT, y0=YF + 2.7, n=8)
    A = arch(11.6, 36.4, 8)
    for s in (-1, 1):                                           # one leaf shut, one ajar
        half = [p for p in A if p[0] * s >= -0.01]; half = half if s > 0 else half[::-1]; half = [(0, 0), (0, half[0][1] if abs(half[0][0]) < 1 else 36.4)] + [p for p in (half if s > 0 else half) if abs(p[0]) > 0.5]
        if s < 0: continue
        vs = [B.bm.verts.new((p[0] * 0.98, YF + 5.2, p[1])) for p in half]; f = B.bm.faces.new(vs); f.normal_update()
        if f.normal.y > 0: f.normal_flip()
        f.material_index = wd; B.facecol[f] = WHITE
        for l in f.loops: l[B.uv].uv = (l.vert.co.z * 0.03, l.vert.co.x * 0.04)
        for z in (9, 24): rod(B, (0.8, YF + 4.8, z), (10.8, YF + 4.8, z), 0.7, 5, hx("#4A3A2C"), mi)
    for s in (-1, 1):
        tube(B, [Vector((s * 27, YF + 9, 46)), Vector((s * 27, YF - 5, 48)), Vector((s * 27, YF - 8, 45))], [0.8] * 3, 5, hx("#3A2E26"), mi); lathe(B, [(0.001, 0), (2.2, 1), (3.0, 4), (2.6, 8), (1.0, 10), (0.001, 11)], 8, lambda i, k: LIT if 0 < i < 3 else hx("#3A2E26"), mi, c=(s * 27, YF - 8, 33.5))
        for z in (12, 22): n1 = set(B.bm.verts); torus(B, (0, 0, 0), 3.4, 0.8, 14, 5, TEAL, mi); xform(B, n1, Matrix.Rotation(math.pi / 2, 3, "X"), (s * 28.5, YF + 8, z)); 
    for k in range(13): B.blob((-24 + k * 4, YF + 10.4, 69 + 1.5 * (k % 2)), (1.5, 1.2, 2.4), 1, 1.0, TEAL if k % 2 else hx("#D86F3C"), mi, rnd, amp=0.05, uvs=0.5)
    for x, z in ((-62, 36), (-46, 38), (58, 35), (44, 38)): n1 = set(B.bm.verts); archway(B, 4.2, 14, 1.6, 1.8, ad, TRIM, hx("#8A5C38"), LIT if x != 58 else hx("#22170F"), n=6); xform(B, n1, Matrix.Identity(3), (x, -HY - 5.2, z - 7))
    for cx, cy, r, z in ((-36, 14, 27, 54), (40, 20, 20, 54)):    # ribbed domes on drums
        pr = [(r + 1, z - 4), (r + 1, z + 8), (r + 2.6, z + 9), (r + 2.6, z + 12), (r, z + 13)] + [(max(0.001, r * math.cos(t * math.pi / 2) ** 0.8 * (1 + 0.10 * math.sin(t * math.pi))), z + 13 + r * 1.15 * math.sin(t * math.pi / 2)) for t in [i / 9 for i in range(1, 10)]]
        lathe(B, pr, 24, lambda i, k: (TEAL if k % 4 else hx("#59B3A6")) if i > 4 else TRIM, mi, c=(cx, cy, 0), uvu=6, uvv=0.03); finial(B, (cx, cy, z + 12 + r * 1.15), 1.1, mi, hx("#C9A050"))
    # a patched awning by the gate, its poles leaning, jars under it
    P = lambda u, v: (38 + u * 44, -HY - 4 - v * 38, 34 - v * 9 - 5 * math.sin(math.pi * u) * v + 1.2 * math.sin(u * 14))
    for flip in (False, True): loft(B, [[P(u / 12, v / 5) for u in range(13)] for v in range(6)], mi, lambda i, k: (hx("#C2512E") if (k // 2) % 2 else hx("#F0DDB4")) if not flip else hx("#7E3A22"), closed=False, flip=flip)
    for u in (0, 1): p = P(u, 1); rod(B, (p[0] + (u - 0.5) * 6, p[1] - 3, -3), (p[0], p[1], p[2] + 2), 1.1, 6, WOOD, mi)
    for x, y, s in ((50, -92, 1.0), (59, -88, 0.8), (72, -94, 1.15)): lathe(B, [(0.001, 0), (3.4, 0), (5.6, 5), (5.2, 9), (2.8, 12), (3.4, 14), (2.6, 14), (2.2, 11)], 12, hx("#B4623A"), mi, c=(x, y, 0))
    # the storm's work: dunes to the wall tops behind and on the west, tongues by the gate
    for x, y, a, b, h, k in ((-20, 118, 176, 86, 66, 1), (-128, 30, 74, 104, 60, 2), (118, 60, 66, 80, 40, 3), (-92, -92, 48, 32, 17, 4), (104, -70, 44, 34, 14, 5), (0, 60, 120, 50, 60, 6)): drift(B, x, y, a, b, h, k, sand)
    B.finish("lib_buried_inn_da1", ao=0.30, top=0.24)


@model
def lib_wind_temple_da1():
    rnd = random.Random(SEEDD + 1); B = Builder(); name = "da1_wind"
    blk = B.mat(material(name + "_blocks", tex_blocks(name + "_blocks", hx("#D9BC98"), hx("#7E5F45"), hx("#C79A78"), 61))); rock = B.mat(material(name + "_rock", tex_rock(name + "_rock", hx("#D8B490"), hx("#B0805C"), hx("#EACDA8"), 61))); mi = B.mat(material(name + "_vc")); sand = B.mat(material(name + "_sand", tex_rock(name + "_sand", hx("#DFAE70"), hx("#D29C5E"), hx("#E8BC82"), 12)))
    TRIM, BLUE, R = hx("#FFF2DC"), hx("#5FB0D0"), 58; bl = B.mat(material(name + "_blade", tex_salt(name + "_blade", hx("#EBCFA6"), hx("#D0A67A"), 9))); FR = -math.pi / 2
    lathe(B, [(122, -10), (121, 3), (117, 5), (108, 5), (107, 10), (103, 12), (94, 12), (93, 17), (89, 19), (0.001, 19)], 44, lambda i, k: WHITE if i % 3 else TRIM, blk, uvu=12, uvv=0.0125)
    lathe(B, [(R, 18), (R, 24), (R - 2, 26), (R - 2, 84), (R + 3, 88), (R + 3, 94), (R - 2, 96), (R - 3, 108), (R + 1, 111), (R + 1, 116), (R - 5, 117)], 40, lambda i, k: TRIM if i in (4, 5, 8, 9) else WHITE, blk, uvu=8, uvv=0.0125)
    for k in range(8):                                          # arched windows between the blades, the front one the way in
        a = FR + k / 8 * tau; n0 = set(B.bm.verts); front = k == 0; archway(B, 14 if front else 9, 56 if front else 40, 5, 4, rock, TRIM, hx("#8E6A4C"), hx("#1C1410") if k != 3 else (0.55, 0.80, 0.92, 1), n=10)
        if front:
            for q in range(2): archway(B, 10.5, 42, 2, 2, rock, BLUE, hx("#6A4A36"), hx("#150F0C"), y0=2.2, n=8); break
        q = Matrix.Rotation(a - FR, 3, "Z"); u = pol(a, R + 5.6, 0); xform(B, n0, q, (u.x, u.y, 19 if front else 30))
    dome = [(R - 6, 112)] + [((R - 7) * math.cos(t * math.pi / 2) ** 0.85, 114 + 52 * math.sin(t * math.pi / 2)) for t in [i / 9 for i in range(9)]]
    def dcol(i, k): return hx("#E8D4B0") if k % 6 == 0 else (hx("#4688A6") if (i + k) % 7 else hx("#62A2BA"))
    n0 = set(B.bm.verts); lathe(B, dome, 48, dcol, mi, uvu=6, uvv=0.02)
    kill = [f for f in B.bm.faces if all(v not in n0 for v in f.verts) and f.calc_center_median().z > 120 + 9 * noise.noise(f.calc_center_median() * 0.06) and (lambda c: math.cos(math.atan2(c.y, c.x) - 0.35) > 0.42 + 0.3 * noise.noise(c * 0.09))(f.calc_center_median())]
    for f in kill: B.facecol.pop(f, None)
    bmesh.ops.delete(B.bm, geom=kill, context="FACES")
    inn = [(r - 3.5, z - 1) for r, z in dome]; n0 = set(B.bm.verts); lathe(B, inn[::-1], 48, hx("#6A5444"), mi)
    kill = [f for f in B.bm.faces if all(v not in n0 for v in f.verts) and f.calc_center_median().z > 118 + 9 * noise.noise(f.calc_center_median() * 0.06) and (lambda c: math.cos(math.atan2(c.y, c.x) - 0.35) > 0.36 + 0.3 * noise.noise(c * 0.09))(f.calc_center_median())]
    for f in kill: B.facecol.pop(f, None)
    bmesh.ops.delete(B.bm, geom=kill, context="FACES")
    # the blades: eight tall curved sails of stone that lean out and hook over, fluted, each with a slot the wind sings through
    for k in range(8):
        a = FR + (k + 0.5) / 8 * tau; er, et = Vector((math.cos(a), math.sin(a), 0)), Vector((-math.sin(a), math.cos(a), 0)); H = (212, 196, 188, 120, 204, 214, 172, 208)[k]; broken = k == 3; rings = []; N = 14
        for i in range(N + 1):
            t = i / N; z = 12 + (H - 12) * t; tt = t * (H / 212.0)
            rad = 80 + 20 * math.sin(tt * 2.6) - 34 * max(0, tt - 0.55) ** 1.5 * 3.0; ch = (24 - 15 * tt ** 1.6) * (1 if t < 0.97 or broken else 0.55); th = 7.5 - 4.2 * tt; tw = 0.30 * tt
            e2, r2 = (et * math.cos(tw) + er * math.sin(tw)), (er * math.cos(tw) - et * math.sin(tw)); c = er * rad + Vector((0, 0, z)); ring = []
            for q in range(14):
                b = q / 14 * tau; w = math.cos(b); s = math.sin(b); ring.append(c + e2 * ch * w * (1 + 0.02 * noise.noise(Vector((z * 0.08, q, k)))) + r2 * th * s * (1 - 0.35 * w) * (1 + (0.16 if q % 2 else -0.05)))
            if broken and i == N: ring = [p + Vector((0, 0, 9 * noise.noise(p * 0.11) + (6 if q % 3 else -5))) for q, p in enumerate(ring)]
            rings.append(ring)
        loft(B, rings, bl, lambda i, q: TRIM if q in (0, 13, 6, 7) else WHITE, uvu=1.0, uvv=1.3 * H / 212, cap1=hx("#C8A888"))
        zs = 62; tt = zs / 212; c = er * (80 + 20 * math.sin(tt * 2.6)); 
        for s in (-1, 1):                                       # the slot, on both faces: a dark almond in a pale rim
            for ww, hh, col, o in ((6.0, 27, BLUE, 5.6), (4.0, 23, hx("#1E1612"), 7.0)):
                P = [c + er * s * (o + 0.9) + et * math.cos(b) * ww + Vector((0, 0, zs + 20 + math.sin(b) * hh)) for b in [j / 18 * tau for j in range(18)]]; f = B.bm.faces.new([B.bm.verts.new(p) for p in P]); f.normal_update()
                if f.normal.dot(er * s) < 0: f.normal_flip()
                f.material_index = mi; B.facecol[f] = col
                for l in f.loops: l[B.uv].uv = (0.5, 0.5)
        lathe(B, [(30, 10), (30, 17), (26, 20), (24, 21)], 18, TRIM, blk, c=tuple(er * 80), uvu=3, uvv=0.02)
        lathe(B, [(0.001, 0), (30, 0)][::-1], 18, WHITE, blk, c=tuple(er * 80 + Vector((0, 0, 20.6))), uvu=3, uvv=0.5)
    for i in range(5): n0 = set(B.bm.verts); lathe(B, [(46 - i * 3, 0), (46 - i * 3, 4.6), (44 - i * 3, 5.2), (0.001, 5.2)], 24, TRIM if i % 2 else WHITE, blk, a0=math.pi, a1=tau, c=(0, -92 + i * 1.5, -1 + i * 4.6), uvu=3, uvv=0.03)
    for x, y, a, b, h, k in ((60, 92, 100, 66, 44, 1), (-86, 78, 84, 70, 38, 2), (122, -20, 52, 70, 24, 3), (-124, -30, 48, 62, 20, 4), (-60, -120, 46, 26, 9, 5)): drift(B, x, y, a, b, h, k, sand)
    for k in range(12): a = rnd.uniform(0, tau); r = rnd.uniform(104, 150); s = rnd.uniform(4, 9); B.blob((math.cos(a) * r, math.sin(a) * r, 1), (s * 1.3, s, s * 0.8), 2, 1.0, WHITE, rock, rnd, amp=0.35, uvs=0.03) if not (abs(math.cos(a)) < 0.35 and math.sin(a) < 0) else None
    B.finish("lib_wind_temple_da1", ao=0.30, top=0.26)

def crystal(B, c, d, r, L, mi, col):
    """a six-sided salt spar"""
    c, d = Vector(c), Vector(d).normalized(); q = Vector((0, 0, 1)).rotation_difference(d)
    ring = lambda k, z: [c + q @ Vector((math.cos(j / 6 * tau) * r * k, math.sin(j / 6 * tau) * r * k, z)) for j in range(6)]
    loft(B, [ring(1.0, -1), ring(0.92, L * 0.72), ring(0.10, L)], mi, lambda i, k: col if k % 2 else tuple(min(1, x * 1.12) for x in col[:3]) + (1,), uvu=0.3, uvv=0.3, smooth=False, cap1=col)


@model
def lib_salt_column_da1():
    rnd = random.Random(SEEDD + 2); B = Builder(); name = "da1_col"; salt = B.mat(material(name, tex_salt(name, hx("#F4EEE6"), hx("#D9C4C0"), 3))); mi = B.mat(material(name + "_vc")); R = []; N = 18; seg = 18; H = 96
    for i in range(N + 1):
        t = i / N; w = (6.4 + 11 * (1 - t) ** 3.2 + 1.5 * math.sin(t * 17) * (0.4 + 0.6 * abs(t - 0.5))) * max(0.04, 1 - max(0, t - 0.42) / 0.58) ** 0.62; cx, cy = 2.4 * math.sin(t * 4.0), 1.8 * math.sin(t * 3 + 1)
        R.append([Vector((cx + math.cos(a) * w * f, cy + math.sin(a) * w * f, H * t - 1.5)) for a, f in [(k / seg * tau, 1 + 0.12 * math.cos(k * tau / 3) + 0.16 * noise.noise(Vector((math.cos(k / seg * tau) * 1.6, math.sin(k / seg * tau) * 1.6, t * 5)))) for k in range(seg)]])
    loft(B, R, salt, WHITE, uvu=2.0, uvv=2.2, cap1=WHITE)
    for k in range(12):                                        # drips and flutes hung round the shoulders
        a = rnd.uniform(0, tau); z = rnd.choice((22, 34, 46)) + rnd.uniform(-3, 3); r = 7.4 + (2.0 if z < 28 else 0); L = rnd.uniform(6, 14); c = Vector((math.cos(a) * r, math.sin(a) * r, 0)); tube(B, [c + Vector((0, 0, z)), c * 1.12 + Vector((0, 0, z - L * 0.4)), c * 1.10 + Vector((0, 0, z - L))], [1.9, 1.5, 0.3], 6, WHITE, salt)
    for k in range(13): a = rnd.uniform(0, tau); r = rnd.uniform(11, 19); crystal(B, (math.cos(a) * r, math.sin(a) * r, -1), (math.cos(a) * 0.6, math.sin(a) * 0.6, 1), rnd.uniform(1.2, 2.6), rnd.uniform(5, 13), mi, hx("#EAC9D2") if k % 3 else hx("#F6F0EC"))
    for k in range(6): a = rnd.uniform(0, tau); s = rnd.uniform(3, 6); B.blob((math.cos(a) * 15, math.sin(a) * 15, 0), (s, s, s * 0.5), 1, 1.0, WHITE, salt, rnd, amp=0.3, uvs=0.05)
    B.finish("lib_salt_column_da1", ao=0.22, top=0.2)


@model
def lib_salt_organ_da1():
    """the salt organ: thirty pipes grown side by side in a fan, tall at the heart, a frozen fall between them"""
    rnd = random.Random(SEEDD + 3); B = Builder(); name = "da1_organ"; salt = B.mat(material(name, tex_salt(name, hx("#FBF6F0"), hx("#E6D2D2"), 13))); mi = B.mat(material(name + "_vc"))
    for row, (yy, n, sp, hh) in enumerate(((16, 13, 13.5, 156), (3, 16, 10.6, 112), (-9, 17, 9.0, 60))):
        for i in range(n):
            u = (i - (n - 1) / 2) / ((n - 1) / 2); x = u * sp * (n - 1) / 2; H = hh * (1 - 0.62 * abs(u) ** 1.5) * rnd.uniform(0.86, 1.08); r = (8.0 - row * 1.5) * rnd.uniform(0.8, 1.2); y = yy - 12 * u * u + rnd.uniform(-2, 2); R = []; N = 8; lean = u * 0.10 * H
            for j in range(N + 1):
                t = j / N; w = r * (1.45 - 0.75 * t ** 0.5) * max(0.05, 1 - max(0, t - 0.55) / 0.45) ** 0.6 * (1 + 0.05 * math.sin(t * 21 + i)); R.append([Vector((x + lean * t * t + math.cos(a) * w * (1 + 0.16 * math.cos(5 * a)), y + math.sin(a) * w * (1 + 0.16 * math.cos(5 * a)), H * t - 2)) for a in [k / 10 * tau for k in range(10)]])
            loft(B, R, salt, (1, 0.98, 0.97, 1) if (i + row) % 3 else (0.96, 0.90, 0.91, 1), uvu=0.8, uvv=H / 60, cap1=hx("#FFF8F2"))
    for k in range(26): u = rnd.uniform(-1, 1); crystal(B, (u * 84, -20 - 6 * rnd.random() + 10 * u * u, -1), (u * 0.5, -0.5, 1), rnd.uniform(1.8, 4.2), rnd.uniform(8, 24), mi, (hx("#EFC4CF"), hx("#F7EFEA"), hx("#D7DDEB"))[k % 3])
    for k in range(9): u = rnd.uniform(-1, 1); s = rnd.uniform(6, 12); B.blob((u * 86, -14, -1), (s * 1.4, s, s * 0.45), 1, 1.0, WHITE, salt, rnd, amp=0.3, uvs=0.04)
    B.finish("lib_salt_organ_da1", ao=0.26, top=0.2)


@model
def lib_salt_bell_da1():
    rnd = random.Random(SEEDD + 4); B = Builder(); name = "da1_bell"; salt = B.mat(material(name, tex_salt(name, hx("#F4EEE6"), hx("#D9C4C0"), 23))); mi = B.mat(material(name + "_vc")); BZ, BZ2 = hx("#B98A48"), hx("#5F9C88")
    P = [Vector((math.cos(t) * 19 * (1 + 0.05 * math.sin(t * 7)), 1.5 * math.sin(t * 3), math.sin(t) ** 0.7 * 44 if 0 < t < math.pi else 0)) for t in [math.pi * i / 18 for i in range(19)]]; P[0].z = P[-1].z = -2
    tube(B, P, [6.2 - 2.6 * math.sin(math.pi * i / 18) + 0.5 * math.sin(i * 2.3) for i in range(19)], 10, WHITE, salt)
    for i in range(3, 16): c = P[i]; L = rnd.uniform(3, 8); r = 0.9; tube(B, [c + Vector((0, -2, -2)), c + Vector((0, -2.2, -4 - L * 0.5)), c + Vector((0, -2.2, -4 - L))], [r, r * 0.7, 0.15], 5, WHITE, salt) if i not in (8, 9, 10) else None
    brz = B.mat(material(name + "_bronze", tex_rock(name + "_bronze", hx("#C79A54"), hx("#A87C3E"), hx("#6FB09A"), 5))); lathe(B, [(0.001, 30), (6, 20), (8.6, 13.6), (10.2, 13.4), (10.2, 14.5), (8.4, 16.5), (6.6, 21), (5.8, 27), (5.2, 32), (3.6, 34), (0.001, 34.5)], 22, lambda i, k: WHITE if i > 2 else (0.3, 0.24, 0.18, 1), brz, uvu=2, uvv=0.04)
    for z, r in ((17.6, 8.2), (29, 5.9)): torus(B, (0, 0, z), r, 0.55, 22, 5, hx("#E0B868"), mi)
    rod(B, (0, 0, 34), (0, 0, 40), 1.2, 7, hx("#4A3A2C"), mi); rod(B, (0, 0, 24), (0, 0, 13), 0.7, 6, hx("#3A2A1C"), mi); B.blob((0, 0, 12.4), (2.1, 2.1, 2.3), 2, 1.0, hx("#6A4C2C"), mi, rnd, amp=0.0, uvs=0.5)
    for s in (-1, 1):
        for k in range(5): a = rnd.uniform(0, tau); crystal(B, (s * 20 + math.cos(a) * 6, math.sin(a) * 6, -1), (math.cos(a) * 0.6, math.sin(a) * 0.6, 1), rnd.uniform(1.0, 2.0), rnd.uniform(4, 10), mi, hx("#EAC9D2") if k % 2 else hx("#F6F0EC"))
    B.finish("lib_salt_bell_da1", ao=0.24, top=0.2)


@model
def lib_sand_ship_da1():
    """a great timber ship aground: bow to +x and high, heeled over, the after part broken open to its ribs, sand up her far side"""
    rnd = random.Random(SEEDD + 5); B = Builder(); name = "da1_ship"; pl = B.mat(material(name + "_planks", tex_planks(name + "_planks", hx("#C2A07A"), hx("#8C6C50"), 31, 10))); mi = B.mat(material(name + "_vc")); sand = B.mat(material(name + "_sand", tex_rock(name + "_sand", hx("#E8CFA2"), hx("#D9BA88"), hx("#F0DDB8"), 12)))
    L = 330; n0 = set(B.bm.verts)
    def sec(t, off=0.0, m=13):                                  # one frame: stern (0) to stem (1): points from the port rail under the keel to starboard
        x = (t - 0.5) * L; bw = 44 * math.sin(math.pi * min(1, 0.16 + t * 0.70)) ** 0.55 * (1 if t < 0.72 else max(0.03, 1 - ((t - 0.72) / 0.28) ** 1.7)); dp = 62 + 26 * abs(t - 0.42) ** 1.7 * 3.0; keel = 16 * max(0, (t - 0.80) / 0.2) ** 2 + 8 * max(0, 0.12 - t) / 0.12
        out = []
        for j in range(m):
            a = math.pi * j / (m - 1); c, s = math.cos(a), math.sin(a); y = math.copysign(abs(c) ** 0.62, c) * (bw + off); z = dp - (dp - keel + off) * abs(s) ** (0.78 if t < 0.8 else 1.1); out.append(Vector((x + (z * 0.30 if t > 0.9 else 0) * ((t - 0.9) / 0.1 if t > 0.9 else 0), y, z)))
        return out
    T = [0.0] + [0.30 + 0.70 * i / 20 for i in range(21)]
    def edge(t): return 0.36 + 0.05 * math.sin(t * 9)
    N = 26; fsA = []
    for off, col, fl in ((0.0, WHITE, False), (-3.0, (0.52, 0.42, 0.34, 1), True)):
        rings = [sec(0.36 + 0.64 * i / N, off, 17) for i in range(N + 1)]; fs = loft(B, rings, pl, col, closed=False, uvu=2.6, uvv=2.2, flip=not fl, swap=True)
        kill = [f for f in fs if f.calc_center_median().x < (-0.10 + 0.05 * noise.noise(Vector((0, f.calc_center_median().y * 0.08, f.calc_center_median().z * 0.08))) + 0.06 * math.sin(f.calc_center_median().z * 0.35)) * L]
        for f in kill: B.facecol.pop(f, None)
        bmesh.ops.delete(B.bm, geom=kill, context="FACES")
        # a stove-in hole low on the near side: the way in
        hole = [f for f in B.bm.faces if f in set(fs) - set(kill) and f.calc_center_median().y < -8 and abs(f.calc_center_median().x - 34) < 17 and f.calc_center_median().z < 40]
        for f in hole: B.facecol.pop(f, None)
        bmesh.ops.delete(B.bm, geom=hole, context="FACES")
    rib = lambda t, r, col=WHITE: tube(B, sec(t, 1.5, 15), [r * (0.7 + 0.5 * math.sin(math.pi * j / 14)) for j in range(15)], 6, col, pl)
    for i in range(9): t = 0.04 + i * 0.044; P = sec(t, -1, 15); k0 = rnd.randint(0, 3) if i < 6 else 0; k1 = 15 - (rnd.randint(1, 5) if i % 2 else 0); Q = P[k0:k1]; tube(B, Q, [3.4 * (0.7 + 0.4 * math.sin(math.pi * j / len(Q))) for j in range(len(Q))], 6, hx("#E8DAC6"), pl)
    tube(B, [Vector(((t - 0.5) * L, 0, (sec(t)[6].z - 1))) for t in [i / 24 for i in range(25)]], [5.0] * 25, 7, hx("#C8B49A"), pl)             # keel
    for s in (0, 12):                                           # rails and two wales along the strakes
        tube(B, [sec(0.42 + 0.575 * i / 16)[s] + Vector((0, 0, 2)) for i in range(17)], [2.6] * 17, 6, hx("#D8C2A2"), pl)
    for j in (2, 3, 9, 10): tube(B, [sec(0.42 + 0.56 * i / 16, 1.0)[j] for i in range(17)], [1.7] * 17, 5, hx("#A98A68"), pl)
    st = sec(0.999); tube(B, [Vector((L * 0.40, 0, 14)), Vector((L * 0.47, 0, 28)), Vector((L * 0.52, 0, 62)), Vector((L * 0.545, 0, 92)), Vector((L * 0.60, 0, 112)), Vector((L * 0.585, 0, 126)), Vector((L * 0.555, 0, 122))], [5, 5.5, 5.5, 5, 4.4, 3.6, 2.4], 8, hx("#E0CDB0"), pl)   # the stem, curling to a scroll
    dk = [[Vector((p[0].x, p[0].y * u * 0.97, p[0].z - 9 + 1.6 * (1 - u * u))) for u in (-1, -0.5, 0, 0.5, 1)] for p in [sec(0.44 + 0.53 * i / 10) for i in range(11)]]
    loft(B, dk, pl, WHITE, closed=False, uvu=1.4, uvv=2, flip=True, swap=True); loft(B, [[p - Vector((0, 0, 1.5)) for p in r] for r in dk], pl, (0.4, 0.32, 0.26, 1), closed=False, uvu=1.4, uvv=3)
    m0 = Vector((10, 0, 50)); tube(B, [m0, m0 + Vector((-3, 0, 60)), m0 + Vector((-9, 1, 128))], [5.2, 4.4, 2.8], 9, hx("#D8C2A2"), pl); tube(B, [Vector((96, 0, 60)), Vector((99, 0, 98)), Vector((97, 2, 112))], [4.4, 3.8, 3.0], 8, hx("#D8C2A2"), pl)   # main mast; the fore mast snapped
    tube(B, [Vector((97, 2, 110)), Vector((78, 26, 74)), Vector((66, 48, 48))], [2.8, 2.2, 1.6], 7, hx("#C8B090"), pl); tube(B, [Vector((-4, -58, 143)), Vector((0, 0, 149)), Vector((4, 54, 158))], [1.6, 2.5, 1.6], 7, hx("#C8B090"), pl)
    def sail(u, v):                                             # the torn main sail, bellied by a wind that never stops
        y = -52 + u * 100; z = 147 + (u - 0.5) * 13 - v * 66 * (1 - 0.34 * abs(math.sin(u * 8.5)) - 0.18 * math.sin(u * 23)); return Vector((3 - 20 * math.sin(math.pi * min(1, v * 0.9)) * math.sin(math.pi * u) ** 0.6 - 3 * v, y, z))
    for fl in (False, True): loft(B, [[sail(u / 18, v / 8) for u in range(19)] for v in range(9)], mi, lambda i, k: hx("#EDE0C6") if (k // 3) % 2 else hx("#D9B98A"), closed=False, flip=fl)
    for a, b in (((-2, -56, 143), (10, -40, 62)), ((4, 52, 157), (10, 40, 62)), ((1, 1, 176), (150, 0, 104)), ((1, 1, 172), (96, 1, 100))): a, b = Vector(a), Vector(b); tube(B, [a.lerp(b, i / 7) - Vector((0, 0, 7 * math.sin(math.pi * i / 7))) for i in range(8)], [0.55] * 8, 4, hx("#4E4236"), mi)
    for k in range(4): x = 46 + k * 26; p = sec(0.5 + x / L, 0.6, 17)[13]; q = p + Vector((0, -0.6, 0)); 
    for t, j in ((0.66, 14), (0.74, 14), (0.82, 14)): p = sec(t, 0.5, 17)[j]; n1 = set(B.bm.verts); lathe(B, [(0.001, 0.4), (4.0, 0.4)], 12, hx("#1B130D"), mi); torus(B, (0, 0, 0.6), 4.6, 1.0, 14, 5, hx("#C9A050"), mi); q = Vector((0, 0, 1)).rotation_difference(Vector((0.05, -1, -0.25)).normalized()); xform(B, n1, q.to_matrix(), p + Vector((0, -1, 0)))
    ROT = Matrix.Rotation(math.radians(-13), 3, "X") @ Matrix.Rotation(math.radians(-5), 3, "Y"); xform(B, n0, ROT, (0, 6, -13))
    # the way in: a frame of broken timbers round the hole, dark behind it, a gangplank
    f = B.quad([(16, -31, -2), (52, -31, -2), (52, -26, 40), (16, -26, 40)], hx("#140E0A"), mi)
    for a, b, r in (((14, -44, -3), (17, -38, 39), 2.6), ((54, -44, -3), (51, -38, 41), 2.4), ((10, -40, 38), (58, -38, 40), 2.6)): log(B, a, b, r, pl, rnd, 7, hx("#C8AE8C"))
    for k in range(5): n1 = set(B.bm.verts); bx(B, (0, 0, 0), (7.0, 34, 1.4), (0.86, 0.78, 0.68, 1) if k % 2 else WHITE, pl, bevel=0.4, segs=1, uvs=0.06); xform(B, n1, Matrix.Rotation(rnd.uniform(-0.03, 0.03), 3, "Z") @ Matrix.Rotation(0.10, 3, "X"), (20 + k * 7.4, -57, 0.8))
    for x, y, r, s in ((-70, -52, 0.5, 1.2), (-104, -40, 1.4, 1.0), (-30, -60, 2.2, 0.9), (-128, 6, 0.2, 1.3)): log(B, (x, y, 1), (x + math.cos(r) * 40 * s, y + math.sin(r) * 22 * s, 4), 2.6, pl, rnd, 7, WHITE)
    for s, y in ((-1, -34),): lathe(B, [(0.001, 0), (1.8, 0.6), (2.6, 3), (2.2, 6.4), (0.001, 8.4)], 8, lambda i, k: LIT if 0 < i < 3 else hx("#3A2E26"), mi, c=(56, -43, 27))
    for x, y, a, b, h, k in ((30, 62, 176, 70, 46, 1), (-116, 34, 90, 72, 30, 2), (122, -14, 66, 58, 26, 3), (-60, -30, 60, 36, 14, 4), (-150, -30, 50, 40, 10, 5)): drift(B, x, y, a, b, h, k, sand)
    B.finish("lib_sand_ship_da1", ao=0.28, top=0.22)

# ---- the insides (user 2026-12-31: "make sure indoors of the buildings match the outdoor shapes and styles") ------------------------
def low(t, hh, lo): t = max(0.0, min(1.0, t)); t = t * t * (3 - 2 * t); return hh + (lo - hh) * t


def ray_plan(a, HX, HY, corners, rc, e=0.30):
    """how far the inn's wall is from the middle at angle a: a rounded box with a round tower in every corner"""
    c, s = math.cos(a), math.sin(a); r = 1.0 / ((abs(c) / HX) ** (2 / e) + (abs(s) / HY) ** (2 / e)) ** (e / 2)
    for x, y in corners:
        b = c * x + s * y; d = b * b - (x * x + y * y - rc * rc)
        if b > 0 and d > 0: r = max(r, b + math.sqrt(d))
    return r


def shell_wall(B, rf, hf, N, bands, cope, mi, gap, out=9, crown=None):
    """an inner wall along the plan rf(a), hf(p) tall, in stacked bands (z0, z1, inset, colour, material, uv scale)"""
    P = [pol(i / N * tau, rf(i / N * tau), 0) for i in range(N + 1)]; run = 0.0
    for i in range(N):
        a, b = P[i], P[i + 1]; m = (a + b) / 2; L = (b - a).length; u0, u1 = run, run + L; run += L
        if gap(m): continue
        ha, hb = hf(a), hf(b); na, nb = -a.normalized(), -b.normalized(); up = lambda p, z, k, n: Vector((p.x + n.x * k, p.y + n.y * k, z))
        for z0, z1, k, col, mat, us in bands:
            q = [up(a, min(z0, ha), k, na), up(a, min(z1, ha), k, na), up(b, min(z1, hb), k, nb), up(b, min(z0, hb), k, nb)]
            if (q[0] - q[1]).length + (q[2] - q[3]).length > 0.05: B.quad(q, col, mat, [(u0 * us, min(z0, ha) * us), (u0 * us, min(z1, ha) * us), (u1 * us, min(z1, hb) * us), (u1 * us, min(z0, hb) * us)])
        for q, c in (([up(a, ha, 2.4, na), up(a, ha, -out, na), up(b, hb, -out, nb), up(b, hb, 2.4, nb)], cope), ([up(a, ha - 3, 2.4, na), up(a, ha, 2.4, na), up(b, hb, 2.4, nb), up(b, hb - 3, 2.4, nb)], cope), ([up(a, ha, -out, na), up(a, -8, -out, na), up(b, -8, -out, nb), up(b, hb, -out, nb)], (0.62, 0.55, 0.48, 1))): B.quad(q, c, bands[-1][4], [(u0 * 0.02, 0), (u0 * 0.02, 0.1), (u1 * 0.02, 0.1), (u1 * 0.02, 0)])


def on_wall(B, n0, rf, a, z, off=0.0, n=None):
    """stand what was made since n0 (facing -Y at the origin) on the wall at angle a"""
    p = pol(a, rf(a) - off, z)
    if n is None: d = pol(a + 0.01, rf(a + 0.01), 0) - pol(a - 0.01, rf(a - 0.01), 0); n = Vector((-d.y, d.x, 0)).normalized()
    if n.dot(-pol(a, 1, 0)) < 0: n = -n
    xform(B, n0, Matrix.Rotation(math.atan2(n.y, n.x) + math.pi / 2, 3, "Z"), p)


def fan(B, rf, r0, r1, N, col, mat, us, z=0.0):
    """floor between two fractions of the plan"""
    for i in range(N):
        a, b = i / N * tau, (i + 1) / N * tau; q = [pol(a, rf(a) * r0, z), pol(a, rf(a) * r1, z), pol(b, rf(b) * r1, z), pol(b, rf(b) * r0, z)]
        if r0 < 1e-3: q[0] = q[3] = Vector((0, 0, z))
        vs = [B.bm.verts.new(p) for p in (q if r0 >= 1e-3 else q[:3])]; f = B.bm.faces.new(vs); f.material_index = mat; B.facecol[f] = col
        for l in f.loops: l[B.uv].uv = (l.vert.co.x * us, l.vert.co.y * us)


INN = dict(HX=138.0, HY=112.0, corners=[(sx * 114, sy * 88) for sx in (-1, 1) for sy in (-1, 1)], rc=42.0)


@model
def lib_inn_hall_da1():
    """THE LANTERN REST inside: the same rounded mud-brick walls and four round corner towers, arched windows, turquoise trim, battlements, tiled floor"""
    rnd = random.Random(SEEDD + 11); B = Builder(); name = "da1_innhall"
    ad = B.mat(material(name + "_adobe", tex_adobe(name + "_adobe", hx("#DDA873"), hx("#C98C58"), 5))); til = B.mat(material(name + "_tile", tex_blocks(name + "_tile", hx("#C98A5C"), hx("#7A4A30"), hx("#DDA679"), 71, 8, 8, 192, 192))); mi = B.mat(material(name + "_vc")); wd = B.mat(material(name + "_wood", tex_planks(name + "_wood", hx("#8A6038"), hx("#6E4A2C"), 8, 6)))
    TRIM, TEAL, TEAL2, RED = hx("#FFF0D8"), hx("#3FA8A0"), hx("#23706C"), hx("#B4482E"); rf = lambda a: ray_plan(a, **INN); hf = lambda p: low((-p.y / 112 - 0.02) / 0.5, 80, 11); gap = lambda m: m.y < -80 and abs(m.x) < 19
    fan(B, rf, 0, 0.62, 72, WHITE, til, 0.017); fan(B, rf, 0.62, 0.645, 72, TEAL, mi, 1); fan(B, rf, 0.645, 0.90, 72, (0.94, 0.90, 0.86, 1), til, 0.017); fan(B, rf, 0.90, 0.92, 72, TEAL, mi, 1); fan(B, rf, 0.92, 1.01, 72, (0.80, 0.74, 0.70, 1), til, 0.017)
    B.quad([(-18, -110, 0.02), (-18, -150, 0.02), (18, -150, 0.02), (18, -110, 0.02)], (0.9, 0.86, 0.8, 1), til, [(0, 0), (0, 0.6), (0.6, 0.6), (0.6, 0)])
    shell_wall(B, rf, hf, 132, [(0, 5, 1.6, hx("#A8744C"), ad, 0.014), (5, 22, 0.8, (0.92, 0.80, 0.70, 1), ad, 0.014), (22, 25, 1.5, TEAL, mi, 1), (25, 60, 0, WHITE, ad, 0.014), (60, 62.5, 1.2, TEAL, mi, 1), (62.5, 200, 0, TRIM, ad, 0.014)], TRIM, mi, gap)
    for i in range(46):                                         # the battlements go round the tall side, as outside
        a = (i + 0.5) / 46 * tau; p = pol(a, rf(a) + 3, 0)
        if hf(p) > 40: d = pol(a + 0.02, rf(a + 0.02), 0) - pol(a - 0.02, rf(a - 0.02), 0); merlon(B, (p.x, p.y, hf(p)), math.atan2(d.y, d.x), 5.4, 3.0, 11, ad, TRIM)
    for a in [math.radians(x) for x in (8, 172, 70, 90, 110, 33, 41, 139, 147)]:                  # the small arched windows, lit by the storm outside
        n0 = set(B.bm.verts); archway(B, 6.0, 20, 2.2, 2.6, ad, TRIM, hx("#8A5C38"), (1.0, 0.84, 0.56, 1), n=7, bmi=mi); on_wall(B, n0, rf, a, 32, 2.6)
    for a in [math.radians(x) for x in (0, 20, 160, 180, 60, 80, 100, 120)]:                      # round half-pillars with timber ends over them
        c = pol(a, rf(a) - 1.5, 0); H = hf(c)
        if H < 50: continue
        lathe(B, [(6.4, 0), (6.4, 5), (4.4, 8), (4.0, H - 16), (6.0, H - 11), (7.0, H - 5), (7.0, H), (0.001, H)], 12, lambda i, k: TRIM if i in (0, 4, 5) else WHITE, ad, c=(c.x, c.y, 0), uvu=1.4, uvv=0.018); d = -pol(a, 1, 0)
        for s in (-1, 1): t = Vector((-d.y, d.x, 0)) * s * 3.2; rod(B, c + t + d * 2 + Vector((0, 0, H - 19)), c + t + d * 12 + Vector((0, 0, H - 18)), 1.0, 5, WOOD, mi)
    for sx, sy in ((-1, 1), (1, 1)):                            # an arch leads into each back tower
        c = Vector((sx * 86, sy * 62, 0)); q = Matrix.Rotation(math.atan2(-sy, -sx) + math.pi / 2, 3, "Z"); n0 = set(B.bm.verts); O, A = arch(39, 66, 12), arch(33, 60, 12)
        loft(B, [[(p[0], y, p[1]) for p in L] for L, y in ((O, 3), (O, -3), (A, -3), (A, 3), (O, 3))], ad, lambda i, k: TRIM if i != 2 else TEAL, closed=False, uvu=3, uvv=0.5, flip=True); xform(B, n0, q, c)
    for x0, y0, w, h, C in ((0, -14, 46, 38, (RED, hx("#E8C98A"), TEAL2, RED)),):                  # the great rug, bordered, fringed
        for k, col in enumerate(C): f = 1 - k * 0.13; z = 0.3 + k * 0.05; B.quad([(x0 - w * f, y0 - h + (1 - f) * w, z), (x0 + w * f, y0 - h + (1 - f) * w, z), (x0 + w * f, y0 + h - (1 - f) * w, z), (x0 - w * f, y0 + h - (1 - f) * w, z)], col, mi)
        for i in range(5): d = 5.0; cx = x0 - 28 + i * 14; B.quad([(cx - d, y0, 0.52), (cx, y0 - d * 1.5, 0.52), (cx + d, y0, 0.52), (cx, y0 + d * 1.5, 0.52)], hx("#E8C98A") if i % 2 == 0 else TEAL, mi)
        for i in range(24): y = y0 - h + (i + 0.5) / 24 * 2 * h; [B.quad([(x0 + s * w, y - 0.6, 0.3), (x0 + s * (w + 3), y - 0.6, 0.15), (x0 + s * (w + 3), y + 0.4, 0.15), (x0 + s * w, y + 0.4, 0.3)][::s], hx("#E8C98A"), mi) for s in (-1, 1)]
    a = math.pi / 2; n0 = set(B.bm.verts); archway(B, 15, 34, 5, 4, ad, TRIM, hx("#5A3A28"), hx("#1C100A"), n=10); on_wall(B, n0, rf, a, 0, 5.4)   # the hearth
    for k in range(5): f = rnd.uniform(-7, 7); B.blob((f, 104 + rnd.uniform(-1, 1), 3), (3, 2.0, rnd.uniform(4, 8)), 1, 1.0, (1.0, 0.55 + 0.08 * k, 0.16, 1), mi, rnd, amp=0.3, uvs=0.5)
    for s in (-1, 1): log(B, (-9, 102, 1.6 + s), (9, 104, 1.6 + s), 1.8, wd, rnd, 7)
    B.finish("lib_inn_hall_da1", ao=0.22, top=0.10)


def sector(B, xs, y0, R, z, blk, mi, top, side, trim, n=14):
    """a gallery that fills the round wall's corner: x beyond xs (its sign picks the side), y beyond y0, up at z"""
    s = 1 if xs > 0 else -1; a0 = math.asin(y0 / R); a1 = math.acos(abs(xs) / R); P = [Vector((s * math.cos(a0 + (a1 - a0) * i / n) * R, math.sin(a0 + (a1 - a0) * i / n) * R, z)) for i in range(n + 1)]; C = Vector((xs, y0, z))
    for i in range(n):
        q = [C, P[i], P[i + 1]] if s > 0 else [C, P[i + 1], P[i]]; f = B.bm.faces.new([B.bm.verts.new(p) for p in q]); f.material_index = blk; B.facecol[f] = top
        for l in f.loops: l[B.uv].uv = (l.vert.co.x * 0.0125, l.vert.co.y * 0.0125)
    for a, b in ((C, P[0]), (C, P[-1])):
        n1 = 8; d = (b - a) / n1; nr = Vector((0, -1, 0)) if a.y == b.y or abs(a.y - b.y) < 1e-3 else Vector((-s, 0, 0))
        for i in range(n1):
            p, q = a + d * i, a + d * (i + 1); Q = [Vector((p.x, p.y, 0)), Vector((q.x, q.y, 0)), q, p]; f = B.bm.faces.new([B.bm.verts.new(v) for v in Q]); f.normal_update()
            if f.normal.dot(nr) < 0: f.normal_flip()
            f.material_index = blk; B.facecol[f] = side
            for l in f.loops: l[B.uv].uv = ((l.vert.co.x + l.vert.co.y) * 0.0125, l.vert.co.z * 0.0125)
        for z0, w, h in ((z - 1.6, 3.4, 4.4), (z * 0.5, 2.0, 2.6)): m = (a + b) / 2; L = (b - a).length; bx(B, (m.x + nr.x * w * 0.3, m.y + nr.y * w * 0.3, z0), (L if nr.x == 0 else w, w if nr.x == 0 else L, h), trim, blk, bevel=0.7, segs=2, uvs=0.02)


@model
def lib_wind_hall_da1():
    """THE HOWLING TEMPLE inside: the round drum, eight stone blades leaning in overhead, tall arched windows, two galleries, a compass in the floor"""
    rnd = random.Random(SEEDD + 12); B = Builder(); name = "da1_windhall"
    blk = B.mat(material(name + "_blocks", tex_blocks(name + "_blocks", hx("#D9BC98"), hx("#7E5F45"), hx("#C79A78"), 61))); mi = B.mat(material(name + "_vc")); bl = B.mat(material(name + "_blade", tex_salt(name + "_blade", hx("#EBCFA6"), hx("#D0A67A"), 9))); rock = B.mat(material(name + "_rock", tex_rock(name + "_rock", hx("#D8B490"), hx("#B0805C"), hx("#EACDA8"), 61)))
    TRIM, BLUE, PALE, R = hx("#FFF2DC"), hx("#4688A6"), hx("#8CC4D8"), 182.0; rf = lambda a: R; hf = lambda p: low((-p.y / R - 0.05) / 0.5, 124, 11); gap = lambda m: m.y < -100 and abs(m.x) < 19
    for r0, r1, col, m in ((0, 0.10, BLUE, mi), (0.10, 0.12, TRIM, mi), (0.12, 0.40, WHITE, blk), (0.40, 0.425, BLUE, mi), (0.425, 0.72, (0.90, 0.88, 0.86, 1), blk), (0.72, 0.74, BLUE, mi), (0.74, 1.01, WHITE, blk)): fan(B, rf, r0, r1, 64, col, m, 0.0125)
    for k in range(8):                                          # the wind rose laid into the floor
        a = k / 8 * tau + math.pi / 2; L = 62 if k % 2 == 0 else 42; w = 8 if k % 2 == 0 else 6; t = pol(a, L, 0.12)
        for s, c in ((-1, BLUE), (1, PALE)): q = [Vector((0, 0, 0.12)), pol(a + s * math.pi / 8, w * 1.7, 0.12), t]; q = q if s < 0 else q[::-1]; f = B.bm.faces.new([B.bm.verts.new(p) for p in q]); f.normal_update(); (f.normal_flip() if f.normal.z < 0 else None); f.material_index = mi; B.facecol[f] = c; [setattr(l[B.uv], "uv", (0.5, 0.5)) for l in f.loops]
    B.quad([(-18, -178, 0.02), (-18, -222, 0.02), (18, -222, 0.02), (18, -178, 0.02)], WHITE, blk, [(0, 0), (0, 0.6), (0.6, 0.6), (0.6, 0)])
    shell_wall(B, rf, hf, 88, [(0, 8, 1.8, TRIM, blk, 0.0125), (8, 74, 0, WHITE, blk, 0.0125), (74, 78, 1.6, BLUE, mi, 1), (78, 200, 0, (0.95, 0.93, 0.90, 1), blk, 0.0125)], TRIM, mi, gap)
    sector(B, -58, 30, R - 0.5, 40, blk, mi, WHITE, (0.86, 0.82, 0.78, 1), TRIM); sector(B, 58, 30, R - 0.5, 40, blk, mi, WHITE, (0.86, 0.82, 0.78, 1), TRIM)
    for x in range(-52, 53, 13): lathe(B, [(3.0, 0), (3.0, 2), (1.6, 4), (2.6, 9), (1.4, 14), (2.8, 17), (2.8, 18)], 10, TRIM, rock, c=(x, 35, 0), uvu=0.6, uvv=0.03)      # the balustrade before the fallen well of the temple
    bx(B, (0, 35, 19.6), (114, 8, 3.6), TRIM, blk, bevel=1.0, segs=2, uvs=0.02)
    for k in range(10):                                         # the blades: they grow from the wall and lean in, as they do outside
        a = math.radians(-22 + k * 22.5 + 11); c0 = pol(a, R - 3, 0)
        if hf(c0) < 70 : continue
        er = -pol(a, 1, 0); et = Vector((-er.y, er.x, 0)); rings = []; N = 12; H = 168 + 14 * math.sin(k * 2.1); z0 = 40 if (abs(c0.x) > 58 and c0.y > 30) else 0
        for i in range(N + 1):
            t = i / N; z = z0 + (H - z0) * t; q = z / H; c = c0 + er * (3 + 44 * max(0, q - 0.35) ** 1.7) + Vector((0, 0, z)); ch = 11 - 7.5 * q; th = 6.5 - 4 * q; ring = [c + et * ch * math.cos(b) + er * th * math.sin(b) * (1.14 if j % 2 else 0.95) for j, b in [(j, j / 12 * tau) for j in range(12)]]; rings.append(ring if et.cross(er).z > 0 else ring[::-1])
        loft(B, rings, bl, lambda i, q: TRIM if q in (0, 11, 5, 6) else WHITE, uvu=1.0, uvv=1.5, cap1=TRIM, flip=False)
    for k in range(9):                                          # windows full of sky between them
        a = math.radians(-22 + k * 22.5 + 22.25); c = pol(a, R, 0)
        if hf(c) < 100: continue
        up = abs(c.x) > 58 and c.y > 30; n0 = set(B.bm.verts); archway(B, 10, 38 if up else 58, 3, 4, rock, TRIM, hx("#7A5C44"), (0.98, 0.86, 0.62, 1), n=9, bmi=mi); on_wall(B, n0, rf, a, 50 if up else 14, 3.4)
    for k in range(16): a = rnd.uniform(0.75, 2.4); r = rnd.uniform(60, 165); x, y = math.cos(a) * r, math.sin(a) * r; s = rnd.uniform(3, 8); (B.blob((x, y, 1), (s * 1.3, s, s * 0.7), 1, 1.0, WHITE, rock, rnd, amp=0.35, uvs=0.03) if abs(x) < 50 and y > 50 else None)
    B.finish("lib_wind_hall_da1", ao=0.24, top=0.12)


@model
def lib_wind_crown_da1():
    """the temple's open crown: a round terrace inside the eight blades, the broken edge of the blue dome behind it"""
    rnd = random.Random(SEEDD + 13); B = Builder(); name = "da1_crown"
    blk = B.mat(material(name + "_blocks", tex_blocks(name + "_blocks", hx("#D9BC98"), hx("#7E5F45"), hx("#C79A78"), 61))); mi = B.mat(material(name + "_vc")); bl = B.mat(material(name + "_blade", tex_salt(name + "_blade", hx("#EBCFA6"), hx("#D0A67A"), 9))); rock = B.mat(material(name + "_rock", tex_rock(name + "_rock", hx("#D8B490"), hx("#B0805C"), hx("#EACDA8"), 61)))
    TRIM, BLUE, PALE, R = hx("#FFF2DC"), hx("#4688A6"), hx("#62A2BA"), 150.0; rf = lambda a: R; hf = lambda p: low((-p.y / R + 0.1) / 0.6, 30, 10) + (6 * noise.noise(p * 0.04) if p.y > 0 else 0)
    for r0, r1, col, m in ((0, 0.34, WHITE, blk), (0.34, 0.37, BLUE, mi), (0.37, 0.70, (0.92, 0.88, 0.84, 1), blk), (0.70, 0.72, TRIM, mi), (0.72, 0.745, BLUE, mi), (0.745, 1.01, WHITE, blk)): fan(B, rf, r0, r1, 64, col, m, 0.0125)
    shell_wall(B, rf, hf, 80, [(0, 6, 1.8, TRIM, blk, 0.0125), (6, 200, 0, WHITE, blk, 0.0125)], TRIM, mi, lambda m: False)
    N = 30                                                      # what is left of the dome: a torn shell of blue tile leaning over the nest
    for i in range(N):
        a0, a1 = math.radians(48 + i * 2.8), math.radians(48 + (i + 1) * 2.8); top = 7 - int(3.4 * abs(i - N / 2) / (N / 2) + 1.6 * noise.noise(Vector((i * 0.33, 3, 1))) + 0.6)
        for j in range(max(1, top)):
            t0, t1 = j / 9 * math.pi / 2, (j + 1) / 9 * math.pi / 2; q = lambda a, t, k: pol(a, (R - 6 - k) * math.cos(t) ** 0.85, 28 + (72 - k) * math.sin(t)); P = [q(a0, t0, 0), q(a1, t0, 0), q(a1, t1, 0), q(a0, t1, 0)]; I = [q(a0, t0, 4), q(a1, t0, 4), q(a1, t1, 4), q(a0, t1, 4)]
            B.quad(P, BLUE if (i + j) % 6 else PALE, mi); B.quad(I[::-1], (hx("#3F7C98") if (i + j) % 4 else hx("#5C9CB4")) if i % 5 else hx("#E8D4B0"), mi)
            if j == top - 1: B.quad([P[3], P[2], I[2], I[3]], hx("#A88A6A"), mi)
    for k in range(8):
        a = math.radians(-6 + k * 27.5); H = (150, 176, 190, 172, 184, 192, 168, 96)[k]; er = pol(a, 1, 0); et = Vector((-er.y, er.x, 0)); rings = []; NN = 13
        for i in range(NN + 1):
            t = i / NN; z = -30 + (H + 30) * t; tt = max(0, z) / 212; c = er * (R + 20 + 12 * math.sin(tt * 2.6) - 90 * max(0, tt - 0.30) ** 1.6) + Vector((0, 0, z)); ch = 25 - 17 * tt ** 1.2; th = 8 - 4.5 * tt
            rings.append([c + et * ch * math.cos(b) + er * th * math.sin(b) * (1.14 if j % 2 else 0.95) for j, b in [(j, j / 12 * tau) for j in range(12)]][::-1])
        if k == 7: rings[-1] = [p + Vector((0, 0, 9 * noise.noise(p * 0.12) + (5 if j % 3 else -5))) for j, p in enumerate(rings[-1])]
        loft(B, rings, bl, lambda i, q: TRIM if q in (0, 11, 5, 6) else WHITE, uvu=1.0, uvv=1.6, cap1=TRIM)
    for k in range(9): a = rnd.uniform(0.2, 2.9); r = rnd.uniform(126, 140); s = rnd.uniform(3, 7); B.blob((math.cos(a) * r, math.sin(a) * r, 0), (s * 1.3, s, s * 0.7), 1, 1.0, WHITE, rock, rnd, amp=0.35, uvs=0.03)
    B.finish("lib_wind_crown_da1", ao=0.22, top=0.12)

exec(_RUN)
