# COLOSSEUM+ asset library (FOS1, 2026-12-30; user: "In the sandstorm area add a sand tower with fossils in it that can be turned
# back into real pokemon at a laboratory"): ORIGINAL models (no disc data, no game art; every shape and texture generated here):
#   * lib_sand_tower_fos1    a tower of dressed sandstone, seven tiers, ~470 u: arched windows, pillars, carved bands, a broken crown,
#                            great coiled shells and a backbone weathering out of its sides, sand heaped round its foot
#   * lib_sand_ruin_fos1     the same tower fallen: a ring of broken wall, toppled pillars, a hill of blocks and sand
#   * lib_fossil_shell_fos1  a split boulder with a coiled shell in it     * lib_fossil_ribs_fos1  a slab with a backbone and ribs
#   * lib_fossil_<helix|dome|amber|root|claw|horn|shell2>_fos1   the crown's seven, each shaped after the POKeMON asleep in it
#   * lib_reviver_fos1       the lab's reviver: a glass tank between ring coils on a stepped base, tanks, pipes, a console
#   * lib_fossil_lab_fos1    the laboratory by the road: a plastered round hall under a ribbed glass dome, a side wing, a porch
# Helpers = make_library_models_rt1.py's (carve, tex_rock, tex_plate, lathe, pol, preview). Fronts face -Y.
#   blender.exe -b --factory-startup --python make_library_models_fos1.py -- <outdir> [name,name,...]
import os, sys
_h2 = os.path.dirname(os.path.abspath(__file__))
_s2 = open(os.path.join(_h2, "make_library_models_rt1.py"), encoding="utf-8").read()
exec(_s2.split("# ---- the cave mouths ---")[0])
exec("def tex_plate" + _s2.split("def tex_plate", 1)[1].split("# ---- the radio tower ---")[0])
_RUN = _s2.split("# ---- run ---", 1)[1].split("\n", 1)[1].replace("make_library_models_rt1.py", "make_library_models_fos1.py").replace("library_rt1_manifest", "library_fos1_manifest")
MODELS.clear()
from mathutils import Matrix
SEEDF = 9101; SEEDRT = SEEDF
BONE, BONE2, SAND = hx("#EADFC6"), hx("#C9B68F"), hx("#DDBB88")


def tube(B, pts, rad, seg, color, mi):
    """a closed tube along pts with radius rad[i]"""
    rings = []; up0 = Vector((0.13, 0.31, 0.94))
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized(); a = d.cross(up0)
        a = a.normalized() if a.length > 0.05 else d.cross(Vector((1, 0, 0))).normalized()
        b = d.cross(a).normalized(); rings.append([B.bm.verts.new(p + (a * math.cos(k / seg * tau) + b * math.sin(k / seg * tau)) * rad[i]) for k in range(seg)])
    for i in range(len(rings) - 1):
        for k in range(seg):
            f = B.bm.faces.new([rings[i][k], rings[i][(k + 1) % seg], rings[i + 1][(k + 1) % seg], rings[i + 1][k]]); f.smooth = True; f.material_index = mi
            B.facecol[f] = color(i) if callable(color) else color
            for l in f.loops: l[B.uv].uv = (0.5, 0.5)
    for r in (rings[0][::-1], rings[-1]):
        f = B.bm.faces.new(r); f.material_index = mi; B.facecol[f] = BONE2
        for l in f.loops: l[B.uv].uv = (0.5, 0.5)


def shell(B, c, nrm, R, mi, turns=2.6, seg=7):
    """a coiled shell lying on a face whose normal is nrm: a spiral tube that thickens outward, ribbed"""
    c, nrm = Vector(c), Vector(nrm).normalized(); q = Vector((0, 0, 1)).rotation_difference(nrm); N = int(turns * 26); pts, rad = [], []
    for i in range(N + 1):
        t = i / N; a = t * turns * tau; r = R * (0.05 + 0.80 * t ** 1.35); w = R * (0.03 + 0.21 * t ** 1.2)
        pts.append(c + q @ Vector((math.cos(a) * r, math.sin(a) * r, w * 0.25))); rad.append(w * (1.10 if i % 2 else 0.90))
    tube(B, pts, rad, seg, lambda i: BONE if i % 2 else BONE2, mi)


def ribs(B, P, nrm, n, size, mi):
    """a backbone along P(t) with paired curved ribs; nrm(t) = away from the rock"""
    for i in range(n):
        t = i / (n - 1); p = P(t); s = size * (0.45 + 0.55 * math.sin(math.pi * min(1, t * 0.85 + 0.12))); nn = nrm(t).normalized(); d = (P(min(1, t + 0.02)) - P(max(0, t - 0.02))).normalized(); side = d.cross(nn).normalized()
        B.blob(tuple(p + nn * s * 0.05), (s * 0.17, s * 0.17, s * 0.17), 1, 1.0, BONE, mi, random.Random(i), amp=0.25, uvs=0.5)
        if 0.12 < t < 0.88:
            for sd in (-1, 1):
                pts = [p + side * sd * s * u + nn * s * (0.30 * math.sin(math.pi * min(1, u * 1.05))) - d * s * 0.28 * u * u for u in (0.08, 0.3, 0.55, 0.8, 1.0)]
                tube(B, pts, [s * 0.065, s * 0.07, s * 0.062, s * 0.05, s * 0.025], 5, BONE, mi)


def drift(B, cx, cy, rx, ry, h, k, mi, sand=SAND, seg=28, hole=None):
    fs = []; prev = None; n = 8
    for a in range(n + 1):
        t = a / n; ring = []
        for q in range(1 if a == 0 else seg):
            an = q / seg * tau; w = 1 + 0.18 * noise.noise(Vector((math.cos(an) * 1.2 + k, math.sin(an) * 1.2, 0)))
            x, y = cx + math.cos(an) * rx * t * w, cy + math.sin(an) * ry * t * w
            z = h * (0.5 + 0.5 * math.cos(math.pi * t)) * (1 + 0.15 * noise.noise(Vector((x * 0.05, y * 0.05, k)))) - 2.0 * t ** 6
            ring.append(B.bm.verts.new((x, y, z)))
        if prev:
            for q in range(seg):
                fs.append(B.bm.faces.new([prev[0], ring[q], ring[(q + 1) % seg]] if len(prev) == 1 else [prev[q], ring[q], ring[(q + 1) % seg], prev[(q + 1) % seg]]))
        prev = ring
    B.tag(fs, WHITE, mi, "top", 1.0)
    for f in fs: f.smooth = True


def tex_blocks(name, a, b, c, seed, rows=6, cols=5, w=192, h=192):
    """dressed sandstone in staggered courses: worn arrises, dark joints, chips, a fine bedding in every block"""
    rnd = random.Random(seed); img = bpy.data.images.new(name, w, h, alpha=False); px = [0.0] * (w * h * 4)
    tone = [[rnd.uniform(0.88, 1.08) for _ in range(cols)] for _ in range(rows)]; warm = [[rnd.random() for _ in range(cols)] for _ in range(rows)]
    for y in range(h):
        r = y * rows // h; fy = (y * rows / h) % 1
        for x in range(w):
            xx = x * cols / w + (0.5 if r % 2 else 0.0); ci = int(xx) % cols; fx = xx % 1; g = tone[r][ci]; m = warm[r][ci] * 0.6
            u, v = x / w * tau, y / h * tau; P = Vector((math.cos(u) * 2.2, math.sin(u) * 2.2, math.cos(v) * 2.2 + seed)); Q = Vector((math.sin(v) * 2.2, 0, 0))
            n1, n2 = noise.noise((P + Q) * 1.6), noise.noise((P + Q) * 7.0); e = min(fx * 1.25, (1 - fx) * 1.25, fy, 1 - fy) + 0.03 * n2 + 0.02 * n1
            g *= 0.95 + 0.10 * n1 + 0.10 * n2 + 0.035 * math.sin(fy * 22 + n1 * 3)
            if e < 0.035: g *= 0.52
            elif e < 0.075: g *= 0.86
            elif e < 0.12 and fy > 0.5: g *= 1.10
            if n1 * n2 > 0.16: g *= 0.78
            i = (y * w + x) * 4
            for k in range(3): px[i + k] = max(0.0, min(1.0, (a[k] * (1 - m) + c[k] * m) * g * (1 if e > 0.035 else 0.5 + 0.5 * b[k])))
            px[i + 3] = 1.0
    img.pixels = px; img.pack(); return img


@model
def lib_sand_tower_fos1():
    """seven tiers of dressed sandstone, ~470 u, drawing in as it climbs"""
    rnd = random.Random(SEEDF); B = Builder(); name = "fos1_tower"
    blk = B.mat(material(name + "_blocks", tex_blocks(name + "_blocks", hx("#DDBB88"), hx("#8A6238"), hx("#E8CB9A"), 41)))
    rock = B.mat(material(name + "_rock", tex_rock(name + "_rock", hx("#DDBB88"), hx("#B98F5E"), hx("#EED9B0"), 41))); mi = B.mat(material(name + "_vc"))
    SEG = 28; T = 7; FL = 60.0; R = [92 - 6.6 * i for i in range(T + 1)]; DK = lambda g: (0.40 * g, 0.30 * g, 0.20 * g, 1); TRIM = hx("#F0D8AC"); FR = math.pi * 1.5
    def ring(prof, col=WHITE, m=None): return lathe(B, prof, SEG, col, blk if m is None else m, uvu=10.0, uvv=0.0125)
    ring([(R[0] + 20, -10), (R[0] + 20, 4), (R[0] + 16, 6), (R[0] + 13, 6), (R[0] + 13, 12), (R[0] + 9, 14), (R[0] + 4, 14)])
    for t in range(T):
        z0 = 14 + t * FL; r, r1 = R[t], R[t] - 3.4; nw = 12
        def rat(z): return r + (r1 - r) * (z - z0) / FL
        a_of = lambda w: FR + w / nw * tau
        ring([(r + 4, z0), (r + 4, z0 + 5), (r + 1.8, z0 + 7), (rat(z0 + 10), z0 + 8)], TRIM, rock)
        ring([(rat(z0 + 10), z0 + 8), (rat(z0 + 15), z0 + 15)])
        wz0, wz1 = z0 + 15, z0 + 44; hw = 0.42 * math.pi / nw
        for w in range(nw):                                   # a deep round-headed window in every bay, a pillar between
            am = a_of(w); a0, a1 = am - math.pi / nw, am + math.pi / nw; dr = t == 0 and w == 0; K = 6; dep = 9.0; zs = wz0 + 17
            if dr: wz, hh = z0, 0.62 * math.pi / nw
            else: wz, hh = wz0 + 2, hw
            arc = [(am - math.cos(math.pi * k / K) * hh, zs + (3 if dr else 0) + math.sin(math.pi * k / K) * 9) for k in range(K + 1)]
            P = lambda a, z, d=0.0: pol(a, rat(z) - d, z); uv = lambda a, z: (a / tau * 10.0, z * 0.0125)
            def q(pts, d=0.0, col=WHITE, m=blk): return B.quad([P(a, z, d) for a, z in pts], col, m, [uv(a, z) for a, z in pts])
            q([(a0, wz0), (am - hh, wz0), (am - hh, wz1), (a0, wz1)]); q([(am + hh, wz0), (a1, wz0), (a1, wz1), (am + hh, wz1)])
            if not dr: q([(am - hh, wz0), (am + hh, wz0), (am + hh, wz), (am - hh, wz)])
            else: pass
            for k in range(K): q([arc[k], arc[k + 1], (arc[k + 1][0], wz1), (arc[k][0], wz1)])
            edge = [(am - hh, wz)] + arc + [(am + hh, wz)]
            for k in range(len(edge) - 1):
                (aa, za), (ab, zb) = edge[k], edge[k + 1]; B.quad([P(aa, za), P(aa, za, dep), P(ab, zb, dep), P(ab, zb)], DK(1.45), rock)
                if math.sin(am) > 0.3: continue                # (the lee side keeps plain openings)
                B.quad([P(aa, za, -1.5), P(ab, zb, -1.5), P(ab + (ab - am) * 0.20, zb + (2.2 if zb > zs - 1 else 0), -1.5), P(aa + (aa - am) * 0.20, za + (2.2 if za > zs - 1 else 0), -1.5)], TRIM, rock)
            B.quad([P(am - hh, wz), P(am + hh, wz), P(am + hh, wz, dep), P(am - hh, wz, dep)], DK(1.7), rock)
            back = DK(0.10) if dr else DK(0.34)
            for k in range(K): B.quad([P(arc[k][0], wz, dep), P(arc[k + 1][0], wz, dep), P(arc[k + 1][0], arc[k + 1][1], dep), P(arc[k][0], arc[k][1], dep)], back, mi)
            if not dr and math.sin(am) <= 0.3:                # a pierced stone screen in the window
                for o in (-0.45, 0.0, 0.45): rod(B, P(am + hh * o, wz, 5), P(am + hh * o, zs + 9 * math.sqrt(1 - o * o), 5), 0.95, 4, hx("#C49E68"), mi)
                for zz in (wz + 7, wz + 14): rod(B, P(am - hh, zz, 5), P(am + hh, zz, 5), 0.8, 4, hx("#C49E68"), mi)
            # the pillar: base, a swelling shaft, a leaf capital
            c = pol(a1, rat(z0 + 28) + 1.0, 0)
            if not (t == 0 and w in (0, nw - 1)) or True: lathe(B, [(5.2, z0 + 8), (5.2, z0 + 11), (3.8, z0 + 13), (3.4, z0 + 39), (5.8, z0 + 45), (5.8, z0 + 47)], 6, TRIM, rock, c=(c.x, c.y, 0), uvu=1.0, uvv=0.02)
        # the carved frieze: a band of coiled shells and lozenges, then the cornice on dentils
        ring([(rat(wz1), wz1), (rat(z0 + 47), z0 + 47), (rat(z0 + 47) + 1.8, z0 + 47.6), (rat(z0 + 47) + 1.8, z0 + 49)]); ring([(rat(z0 + 49) + 0.2, z0 + 49), (rat(z0 + 55), z0 + 55)], hx("#C79F69"), rock)
        for k in range(24):
            if math.sin(FR + (k + 0.5) / 24 * tau) > 0.5: continue      # (none on the lee side)
            a = FR + (k + 0.5) / 24 * tau; p = pol(a, rat(z0 + 52) + 0.4, z0 + 52)
            if k % 2 == 0: torus(B, tuple(p), 2.0, 0.6, 6, 3, TRIM, mi, axis=tuple(pol(a, 1, 0)))
            else: B.cyl((p.x, p.y, p.z - 2.4), 1.5, 1.5, 4.8, 4, TRIM, mi)
        nx = R[t + 1]; gap = lambda i, k: False
        ring([(rat(z0 + 55), z0 + 55), (r1 + 4.8, z0 + 57), (r1 + 6.0, z0 + 57.5), (r1 + 6.0, z0 + 60), (nx + 3.5, z0 + 60.2)], TRIM, rock)
    top = 14 + T * FL; rt = R[T]                              # the broken crown: a parapet of worn teeth round an open terrace
    ring([(rt + 4, top), (rt - 8, top + 0.2), (0.001, top + 0.2)], hx("#CFA770"), rock)
    for k in range(12):
        a = FR + (k + 0.5) / 12 * tau; hgt = (26, 13, 31, 20, 8, 28, 34, 17, 10, 30, 22, 14)[k]; n0 = set(B.bm.verts)
        bx(B, (0, 0, hgt / 2), (17, 7, hgt), WHITE, blk, bevel=1.6, segs=2, uvs=0.5); bx(B, (0, 0, 3), (21, 9, 6), TRIM, rock, bevel=1.2, segs=2, uvs=0.5)
        for v in B.bm.verts:
            if v not in n0:
                x, y, z = v.co; lean = 0.03 * z * noise.noise(Vector((k, 0.5, 0))); ca, sa = math.cos(a - math.pi / 2), math.sin(a - math.pi / 2); y += rt - 1 + lean * 3
                if z > hgt * 0.75: z -= 5 * abs(noise.noise(Vector((x * 0.2, k, 0))))
                v.co = Vector((x * ca - y * sa, x * sa + y * ca, top + z))
    # weather it: one coherent field moves every stone (no seams open), the lee side is worn deeper
    for v in B.bm.verts:
        p = v.co.copy(); rr = math.hypot(p.x, p.y)
        if rr < 1: continue
        u = Vector((p.x / rr, p.y / rr, 0)); f = 2.6 * noise.noise(p * 0.018 + Vector((3, 0, 0))) + 0.9 * noise.noise(p * 0.07); lee = max(0, u.x * 0.8 + u.y * 0.35)
        f -= lee * 3.2 * max(0, noise.noise(p * 0.03 + Vector((0, 9, 0))) + 0.15); lean = 9 * (max(0, p.z) / top) ** 2
        v.co = p + u * f + Vector((lean, 0, 0.8 * noise.noise(Vector((p.x * 0.02, p.y * 0.02, 5)))))
    # what the wind has laid bare: great shells, a long backbone climbing round the west side
    def out(a, z, off=0.0):
        t = min(T - 1, max(0, int((z - 14) / FL))); r = R[t] - 3.4 * ((z - 14 - t * FL) / FL) + off; return pol(a, r, z) + Vector((9 * (z / top) ** 2, 0, 0)), pol(a, 1, 0)
    for a, z, rr in ((FR - 0.27, 105, 13), (FR + 0.80, 226, 12), (FR + 1.35, 92, 15), (FR - 1.6, 286, 13), (FR + 0.27, 345, 10)): p, n = out(a, z, 3.5); shell(B, p, n, rr, mi, turns=2.3, seg=6)
    ribs(B, lambda t: out(FR - 1.75 + 1.35 * t, 118 + 100 * t, 6.5)[0], lambda t: pol(FR - 1.75 + 1.35 * t, 1, 0), 19, 15, mi)
    # the way in: a flight of worn steps between two low walls; the sand has taken the rest
    sand = B.mat(material(name + "_sand", tex_rock(name + "_sand", hx("#E2C392"), hx("#D6B27E"), hx("#EACFA2"), 12)))
    for i in range(6): bx(B, (0, -R[0] - 6 - i * 6.5, 13 - i * 2.6 - 6), (44, 8, 13), WHITE, blk, bevel=0.9, segs=2, uvs=0.5)
    for s in (-1, 1):
        bx(B, (s * 27, -R[0] - 22, 8), (9, 44, 20), WHITE, blk, bevel=1.6, segs=2, uvs=0.5); bx(B, (s * 27, -R[0] - 46, 13), (12, 12, 30), WHITE, blk, bevel=1.6, segs=2, uvs=0.5); shell(B, (s * 27, -R[0] - 52.4, 19), (0, -1, 0), 4.6, mi, turns=2.0, seg=6)
    for x, y, a, b, h, k in ((-104, -40, 74, 60, 26, 1), (108, -26, 72, 78, 34, 2), (14, 112, 130, 60, 38, 3), (-112, 56, 70, 76, 28, 4), (78, -122, 46, 30, 12, 5), (-80, -128, 42, 28, 10, 6)): drift(B, x, y, a, b, h, k, sand)
    for k in range(14):
        a = rnd.uniform(0, tau); r = rnd.uniform(128, 176); s = rnd.uniform(4, 11)
        if abs(math.cos(a) * r) < 40 and math.sin(a) < 0: continue
        bx(B, (math.cos(a) * r, math.sin(a) * r, s * 0.35), (s * 1.6, s * 1.1, s), WHITE, blk, bevel=s * 0.14, segs=2, rot=rnd.uniform(0, 3), uvs=0.4)
    B.finish("lib_sand_tower_fos1", ao=0.30, top=0.28)


@model
def lib_sand_ruin_fos1():
    """what the fall leaves: the stepped base, a jagged ring of first-floor wall, toppled drums and pillars, a hill of rubble"""
    rnd = random.Random(SEEDF + 9); B = Builder(); name = "fos1_ruin"
    blk = B.mat(material(name + "_blocks", tex_blocks(name + "_blocks", hx("#DDBB88"), hx("#8A6238"), hx("#E8CB9A"), 41))); rock = B.mat(material(name + "_rock", tex_rock(name + "_rock", hx("#DDBB88"), hx("#B98F5E"), hx("#EED9B0"), 41)))
    mi = B.mat(material(name + "_vc")); sand = B.mat(material(name + "_sand", tex_rock(name + "_sand", hx("#E2C392"), hx("#D6B27E"), hx("#EACFA2"), 12))); TRIM = hx("#F0D8AC"); R0 = 92; FR = math.pi * 1.5; SEG = 48
    lathe(B, [(R0 + 20, -10), (R0 + 20, 4), (R0 + 16, 6), (R0 + 13, 6), (R0 + 13, 12), (R0 + 9, 14), (0.001, 14)], SEG, WHITE, blk, uvu=10.0, uvv=0.0125)
    def top(i):                                                # the broken edge: high at the back, gone at the front-left
        a = i / SEG * tau; back = 0.5 - 0.5 * math.sin(a); h = 10 + 62 * (1 - back) + 26 * noise.noise(Vector((math.cos(a) * 2.2, math.sin(a) * 2.2, 4))) + 9 * noise.noise(Vector((i * 0.9, 2, 0)))
        d = abs(((a - FR + math.pi) % tau) - math.pi); return 14 + (max(3, h) if d > 0.24 else 1.0)
    H = [top(i) for i in range(SEG)]
    for i in range(SEG):
        j = (i + 1) % SEG; a0, a1 = i / SEG * tau, (i + 1) / SEG * tau; z0, z1 = H[i], H[j]; uv = lambda a, z: (a / tau * 10, z * 0.0125)
        for r, fl in ((R0, False), (R0 - 11, True)):
            P = [pol(a0, r, 14), pol(a1, r, 14), pol(a1, r, z1), pol(a0, r, z0)]; U = [uv(a0, 14), uv(a1, 14), uv(a1, z1), uv(a0, z0)]
            B.quad(P[::-1] if fl else P, WHITE if not fl else (0.78, 0.72, 0.66, 1), blk, U[::-1] if fl else U)
        B.quad([pol(a0, R0, z0), pol(a1, R0, z1), pol(a1, R0 - 11, z1), pol(a0, R0 - 11, z0)], TRIM, rock)
        if i % 4 == 2 and min(z0, z1) > 34: c = pol(a0, R0 + 1.5, 0); zt = min(z0, 58); lathe(B, [(5.2, 14), (5.2, 18), (3.8, 21), (3.5, zt), (0.001, zt + 1)], 8, TRIM, rock, c=(c.x, c.y, 0), uvu=1.0, uvv=0.02)
    drift(B, 6, 12, 82, 74, 44, 3.0, sand); drift(B, -34, -20, 44, 40, 20, 5.0, sand)
    for x, y, a, b, h, k in ((-104, -40, 74, 60, 26, 1), (108, -26, 72, 78, 34, 2), (14, 112, 130, 60, 38, 3), (-112, 56, 70, 76, 28, 4), (78, -122, 46, 30, 12, 5), (-80, -128, 42, 28, 10, 6)): drift(B, x, y, a, b, h, k, sand)
    def tumble(n0, c, rx, ry, rz):                             # turn everything made since n0 and set it down at c
        q = Matrix.Rotation(rz, 3, "Z") @ Matrix.Rotation(ry, 3, "Y") @ Matrix.Rotation(rx, 3, "X")
        for v in B.bm.verts:
            if v not in n0: v.co = q @ v.co + Vector(c)
    for k in range(46):                                        # fallen blocks, thick on the hill, thinning outward
        r = 118 * math.sqrt(rnd.random()) if k < 30 else rnd.uniform(110, 190); a = rnd.uniform(0, tau); x, y = math.cos(a) * r, math.sin(a) * r
        if abs(x) < 26 and y < -50: continue
        z = 14 + 34 * max(0, 1 - r / 84) if r < 90 else 1; s = rnd.uniform(6, 15); n0 = set(B.bm.verts); bx(B, (0, 0, 0), (s * 1.7, s * 1.1, s), WHITE, blk, bevel=s * 0.12, segs=1, uvs=0.4); tumble(n0, (x, y, z + s * 0.2), rnd.uniform(-0.6, 0.6), rnd.uniform(-0.6, 0.6), rnd.uniform(0, 3))
    for x, y, z, L, ry, rz in ((-40, -46, 26, 46, 1.45, 0.5), (46, -30, 30, 52, 1.35, 2.4), (-140, -70, 6, 44, 1.5, 0.9), (150, 40, 8, 48, 1.5, 2.0), (10, 60, 48, 40, 0.9, 1.2)):   # toppled pillars
        n0 = set(B.bm.verts); lathe(B, [(0.001, -L / 2), (6.4, -L / 2), (6.4, -L / 2 + 4), (4.6, -L / 2 + 7), (4.2, L / 2 - 8), (6.8, L / 2 - 3), (6.8, L / 2), (0.001, L / 2)], 10, TRIM, rock, uvu=1.0, uvv=0.02); tumble(n0, (x, y, z), 0, ry, rz)
    for x, y, z, w, rz in ((-8, 26, 46, 60, 0.3), (118, -92, 10, 46, 2.2)):   # pieces of cornice, curved
        n0 = set(B.bm.verts); lathe(B, [(56, -5), (62, -3), (63, 3), (56, 5), (56, -5)], 10, TRIM, rock, a0=-0.4, a1=0.4, uvu=2.0, uvv=0.02)
        for v in B.bm.verts:
            if v not in n0: v.co.x -= 58
        tumble(n0, (x, y, z), 0.3, 0.25, rz)
    shell(B, (30, -60, 33), (0.3, -0.75, 0.6), 15, mi); shell(B, (-128, -96, 9), (0.1, -0.5, 0.85), 12, mi); ribs(B, lambda t: Vector((60 + 74 * t, 66 - 30 * t, 40 - 26 * t)), lambda t: Vector((0.3, 0.2, 0.9)), 13, 13, mi)
    for i in range(6): bx(B, (0, -R0 - 6 - i * 6.5, 13 - i * 2.6 - 6), (44, 8, 13), WHITE, blk, bevel=0.9, segs=2, uvs=0.5)
    for s in (-1, 1): bx(B, (s * 27, -R0 - 22, 8), (9, 44, 20), WHITE, blk, bevel=1.6, segs=2, uvs=0.5)
    bx(B, (27, -R0 - 46, 13), (12, 12, 30), WHITE, blk, bevel=1.6, segs=2, uvs=0.5); shell(B, (27, -R0 - 52.4, 19), (0, -1, 0), 4.6, mi, turns=2.0, seg=6)
    B.finish("lib_sand_ruin_fos1", ao=0.30, top=0.28)


@model
def lib_stone_stair_fos1():
    """a sandstone winding stair round a newel, 1 1/4 turns, 74 u up; the foot opens at -Y (as lib_spiral_stair_rt1)"""
    B = Builder(); name = "fos1_stair"; blk = B.mat(material(name + "_blocks", tex_blocks(name + "_blocks", hx("#DDBB88"), hx("#8A6238"), hx("#E8CB9A"), 43, 4, 4, 128, 128))); mi = B.mat(material(name + "_vc")); TRIM = hx("#F0D8AC")
    lathe(B, [(38, 0), (38, 1.2), (36, 2), (0.001, 2)], 28, WHITE, blk, uvu=8.0, uvv=0.03); lathe(B, [(8, 2), (8, 6), (6, 8), (6, 72), (7.5, 75), (7.5, 78), (0.001, 80)], 14, TRIM, blk, uvu=2.0, uvv=0.02); N = 20
    for i in range(N):
        a0 = -math.pi / 2 + 0.22 + i / N * tau * 1.25; a1 = a0 + tau * 1.25 / N * 1.06; z = 2 + (i + 1) * 72 / N; zb = max(1.5, z - 11 - (3 if i > 14 else 0)); r = 31
        A = [pol(a0, 5, 0), pol(a0, r, 0), pol((a0 + a1) / 2, r + 0.4, 0), pol(a1, r, 0), pol(a1, 5, 0)]; up = [p + Vector((0, 0, z)) for p in A]; dn = [p + Vector((0, 0, zb)) for p in A]
        for ring, col in ((up, TRIM), (dn[::-1], (0.4, 0.32, 0.24, 1))):
            f = B.bm.faces.new([B.bm.verts.new(p) for p in ring]); f.material_index = blk; B.facecol[f] = col
            for l in f.loops: l[B.uv].uv = (l.vert.co.x * 0.03, l.vert.co.y * 0.03)
        for k in range(5):
            m = (k + 1) % 5; B.quad([dn[k], dn[m], up[m], up[k]], (0.92, 0.88, 0.82, 1), blk, [(k * 0.4, zb * 0.03), (k * 0.4 + 0.4, zb * 0.03), (k * 0.4 + 0.4, z * 0.03), (k * 0.4, z * 0.03)])
        if i > 1: c = pol((a0 + a1) / 2, r - 1.6, 0); lathe(B, [(1.9, z), (1.3, z + 1.5), (1.3, z + 8), (1.9, z + 9.5)], 6, TRIM, mi, c=(c.x, c.y, 0))
    rail = [pol(-math.pi / 2 + 0.22 + (i + 0.5) / N * tau * 1.25, 29.4, 2 + (i + 1) * 72 / N + 10.4) for i in range(2, N)]; tube(B, rail, [1.9] * len(rail), 6, TRIM, mi)
    B.finish("lib_stone_stair_fos1", ao=0.28, top=0.25)


@model
def lib_stone_well_fos1():
    """the way down: a round shaft with a worn stone parapet, treads sinking into the dark, open at -Y"""
    B = Builder(); name = "fos1_well"; blk = B.mat(material(name + "_blocks", tex_blocks(name + "_blocks", hx("#DDBB88"), hx("#8A6238"), hx("#E8CB9A"), 45, 3, 8, 128, 128))); mi = B.mat(material(name + "_vc")); TRIM = hx("#F0D8AC"); g = 0.55; a0, a1 = -math.pi / 2 + g, -math.pi / 2 + tau - g
    lathe(B, [(37, 0), (37, 1.0), (35, 1.6), (29, 1.6)], 32, WHITE, blk, uvu=6.0, uvv=0.03); lathe(B, [(29, 0.55), (0.001, 0.5)], 32, (0.035, 0.026, 0.02, 1), mi)
    lathe(B, [(29, 1.0), (29, 12), (28, 13), (28, 15), (35, 15), (35, 13), (34, 12), (34, 1.0)][::-1], 26, TRIM, blk, a0=a0, a1=a1, uvu=6.0, uvv=0.03)
    for a in (a0, a1): c = pol(a, 31.5, 0); lathe(B, [(5, 0), (5, 3), (4, 4), (4, 17), (5.4, 19), (5.4, 21), (0.001, 24)], 10, TRIM, blk, c=(c.x, c.y, 0), uvu=1.0, uvv=0.03); shell(B, (c.x, c.y - 4.2, 11), (0, -1, 0), 2.6, mi, turns=1.6, seg=5)
    N = 9
    for i in range(N):
        b0 = -math.pi / 2 - 0.35 + i / N * 4.2; b1 = b0 + 4.2 / N * 1.03; k = max(0.03, 1 - i / 6.5) ** 1.4; P = [pol(b0, 6, 1.5 - i * 0.09), pol(b0, 28.6, 1.5 - i * 0.09), pol(b1, 28.6, 1.5 - i * 0.09), pol(b1, 6, 1.5 - i * 0.09)]
        B.quad(P, (0.94 * k, 0.84 * k, 0.68 * k, 1), blk, [(0, 0), (0.8, 0), (0.8, 0.3), (0, 0.3)])
    lathe(B, [(6, 0.6), (6, 12), (7.4, 14), (7.4, 16), (0.001, 18)], 14, TRIM, blk, uvu=2.0, uvv=0.03)
    B.finish("lib_stone_well_fos1", ao=0.26, top=0.25)


@model
def lib_fossil_shell_fos1():
    rnd = random.Random(SEEDF + 1); B = Builder(); name = "fos1_shell"; rock = B.mat(material(name, tex_rock(name, hx("#B99B74"), hx("#8E7352"), hx("#D8BE94"), 17))); mi = B.mat(material(name + "_vc"))
    def cut(cb):
        vs = [cb.verts.new(p) for p in ((-40, -30, -10), (40, -30, -10), (40, -5, -10), (-40, -5, -10), (-40, -30, 40), (40, -30, 40), (40, 5, 40), (-40, 5, 40))]
        for f in ((0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)): cb.faces.new([vs[i] for i in f])
        bmesh.ops.recalc_face_normals(cb, faces=cb.faces[:])
    V, F = carve([((0, 3, 9), (17, 12, 15)), ((-9, 6, 5), (11, 9, 10)), ((11, 6, 4), (10, 9, 9))], 1.0, 1500, 0.45, cut, 17); add(B, V, F, rock, WHITE, 0.03)
    shell(B, (0, -4.0, 11.5), (0, -1, 0.2), 9.5, mi, seg=8)
    for k in range(7): r = rnd.uniform(1, 3); B.blob((rnd.uniform(-19, 19), rnd.uniform(-14, -7), 0), (r, r, r * 0.8), 2, 1.0, WHITE, rock, rnd, amp=0.4, uvs=0.5)
    B.finish("lib_fossil_shell_fos1", ao=0.3, top=0.3)


@model
def lib_fossil_ribs_fos1():
    rnd = random.Random(SEEDF + 2); B = Builder(); name = "fos1_ribs"; rock = B.mat(material(name, tex_rock(name, hx("#C2A47C"), hx("#947A58"), hx("#DDC59C"), 23))); mi = B.mat(material(name + "_vc"))
    V, F = carve([((0, 0, 1), (30, 18, 7)), ((-20, 2, 1), (19, 14, 7)), ((18, -3, 1), (15, 13, 6))], 1.2, 1300, 0.4, None, 23); add(B, V, F, rock, WHITE, 0.03)
    ribs(B, lambda t: Vector((-21 + 44 * t, 5 * math.sin(t * 3.6) - 2, 9.0 + 0.8 * math.sin(t * 3))), lambda t: Vector((0, -0.2, 1)), 13, 10, mi)
    B.blob((-26, -3, 9.0), (6.5, 4.4, 4.0), 2, 1.0, BONE, mi, rnd, amp=0.25, uvs=0.5); tube(B, [Vector((-28, -4, 8.4)), Vector((-33, -4.5, 6.4)), Vector((-36, -4.5, 5))], [2.6, 2.0, 0.7], 6, BONE, mi)
    for s in (-1, 1): B.blob((-28, -3 + s * 3.2 - 0.4, 10.9), (1.3, 1.1, 1.1), 1, 1.0, hx("#3A2E22"), mi, rnd, amp=0.1, uvs=0.5)
    B.finish("lib_fossil_ribs_fos1", ao=0.3, top=0.3)


# ---- the seven at the crown: a boulder split open, the creature in relief on its face (x across, z up, y = -4 the face) ----------------
def split(name, seed, wide=1.0, tall=1.0, tone=0):
    rnd = random.Random(seed); B = Builder(); a, b, c = ((hx("#B99B74"), hx("#8E7352"), hx("#D8BE94")), (hx("#A89882"), hx("#7C6E5C"), hx("#C8B89E")), (hx("#B48A66"), hx("#86624A"), hx("#D2AC84")))[tone]
    rock = B.mat(material(name, tex_rock(name, a, b, c, seed % 50))); mi = B.mat(material(name + "_vc"))
    def cut(cb):
        vs = [cb.verts.new(p) for p in ((-60, -40, -10), (60, -40, -10), (60, -5, -10), (-60, -5, -10), (-60, -40, 60), (60, -40, 60), (60, 1, 60), (-60, 1, 60))]
        for f in ((0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)): cb.faces.new([vs[i] for i in f])
        bmesh.ops.recalc_face_normals(cb, faces=cb.faces[:])
    V, F = carve([((0, 4, 12 * tall), (19 * wide, 13, 17 * tall)), ((-11 * wide, 7, 6), (12, 10, 11)), ((13 * wide, 7, 5), (11, 10, 10))], 1.1, 1500, 0.45, cut, seed % 50); add(B, V, F, rock, WHITE, 0.03)
    for k in range(7): r = rnd.uniform(1, 3); B.blob((rnd.uniform(-21, 21) * wide, rnd.uniform(-14, -8), 0), (r, r, r * 0.8), 2, 1.0, WHITE, rock, rnd, amp=0.4, uvs=0.5)
    return B, rock, mi, rnd
def fy(z): return -4.6 + z * 0.075                              # the split face leans back a little
def at(x, z, d=0.0): return Vector((x, fy(z) - d, z))
def lump(B, x, z, r, mi, col, d=0.3, seg=2): B.blob(tuple(at(x, z, d)), r, seg, 1.0, col, mi, random.Random(int(x * 7 + z * 3)), amp=0.0, uvs=0.5)
def limb(B, pts, r0, r1, mi, col=BONE, seg=7, d=0.4): n = len(pts) - 1; tube(B, [at(x, z, d) for x, z in pts], [r0 + (r1 - r0) * i / n for i in range(n + 1)], seg, col if callable(col) else (lambda i: col), mi)
INK = hx("#5A4430")


@model
def lib_fossil_helix_fos1():                                    # the spiral shell, two round eyes under its lip, a fan of curling arms
    B, rock, mi, rnd = split("fos1_helix", 9111, 1.05, 1.1); shell(B, at(3, 17, 0.4), (0, -1, 0.08), 11.5, mi, turns=2.7, seg=8)
    for i in range(7):
        a = math.radians(196 + i * 17); L = 8.5 + (i % 2) * 2; x0, z0 = -3.5 + math.cos(a) * 3, 9.5 + math.sin(a) * 2; limb(B, [(x0 + math.cos(a + u * 0.9) * L * u, max(1.5, z0 + math.sin(a + u * 0.9) * L * u * 0.75)) for u in (0, .25, .5, .75, 1)], 1.35, 0.35, mi, BONE2)
    for x in (-7.5, -1.5): lump(B, x, 11, (2.0, 1.3, 2.0), mi, BONE, 1.2); lump(B, x, 11, (0.9, 0.8, 1.0), mi, INK, 2.3, 1)
    B.finish("lib_fossil_helix_fos1", ao=0.3, top=0.3)


@model
def lib_fossil_dome_fos1():                                     # a wide domed carapace with a rim, two small eyes on top, two under it, four little legs
    B, rock, mi, rnd = split("fos1_dome", 9112, 1.1, 1.0, 2); prof = []
    n0 = set(B.bm.verts); lathe(B, [(12.6, 0), (13.4, 0.8), (13.0, 1.8), (11.4, 2.4), (9.6, 4.6), (6.6, 6.4), (3.0, 7.3), (0.001, 7.5)], 26, lambda i, k: BONE2 if k < 2 else BONE, mi, uvu=1, uvv=0.02)
    for v in B.bm.verts:
        if v not in n0:
            x, y, z = v.co; y = y * (0.92 if y > 0 else 0.50); v.co = Vector((x, fy(14 + y) - z * 0.72, 14 + y))
    for x in (-4.4, 4.4): lump(B, x, 20.2, (1.3, 1.0, 1.0), mi, INK, 4.4, 1); lump(B, x * 0.8, 7.0, (1.5, 1.2, 1.4), mi, INK, 1.8, 1)
    limb(B, [(0, 24.5), (0, 20), (0, 15.5)], 0.6, 0.9, mi, BONE2, 6, 4.2)
    for s in (-1, 1):
        for x, L in ((9, 6.5), (4.5, 5.4)): limb(B, [(s * x, 8), (s * (x + 1.6), 5.4), (s * (x + 0.6), 8 - L)], 1.5, 0.5, mi, BONE2, 7, 1.0)
    B.finish("lib_fossil_dome_fos1", ao=0.3, top=0.3)


@model
def lib_fossil_amber_fos1():                                    # a great drop of amber in the rock, a winged shape with a long jaw asleep in the gold
    B, rock, mi, rnd = split("fos1_amber", 9113, 1.0, 1.15, 1); G0, G1, GD = (1.0, 0.70, 0.20, 1), (1.0, 0.84, 0.42, 1), (0.42, 0.20, 0.06, 1); n0 = set(B.bm.verts)
    lathe(B, [(14.0, -1.2), (13.6, 1.0), (11.6, 2.8), (8.0, 4.0), (0.001, 4.7)], 22, lambda i, k: G1 if (i + k * 3) % 7 == 0 else G0, mi)
    for v in B.bm.verts:
        if v not in n0: x, y, z = v.co; q = 1 + 0.10 * noise.noise(Vector((x * 0.12, y * 0.12, 3))); yy = y * q * (1.12 + 0.10 * (y < 0)); xx = x * q * (1 - max(0, y) * 0.022); v.co = Vector((xx, fy(17 + yy) - z, 17 + yy))
    D = 4.3
    limb(B, [(0, 22), (0.4, 18), (0.2, 13), (-1.0, 9.0), (-3.0, 6.6)], 2.0, 0.5, mi, GD, 7, D)       # body, tail
    limb(B, [(0, 22), (-1.6, 25.0), (-4.6, 26.0), (-8.0, 25.2)], 1.6, 0.6, mi, GD, 7, D); limb(B, [(-3.0, 24.8), (-6.0, 23.8), (-7.6, 23.6)], 0.8, 0.35, mi, GD, 6, D); limb(B, [(-1.4, 25.6), (1.8, 27.6)], 1.0, 0.25, mi, GD, 6, D)
    for s in (-1, 1):
        arm = [(0, 20.6), (s * 4.6, 23.4), (s * 8.6, 21.6), (s * 10.6, 15.0)]; limb(B, arm, 0.9, 0.35, mi, GD, 6, D)
        for a, b in (((s * 0.6, 14.6), (s * 5.2, 13.2)), ((s * 5.2, 13.2), (s * 10.6, 15.0))):
            top_ = [(s * 0.5, 19.6), (s * 4.6, 23.0)] if a[0] == s * 0.6 else [(s * 4.6, 23.0), (s * 8.8, 21.0)]; P = [at(*a, D - 0.1), at(*b, D - 0.3), at(*top_[1], D), at(*top_[0], D)]; B.quad(P if s > 0 else P[::-1], (0.66, 0.36, 0.10, 1), mi)
        limb(B, [(s * 0.9, 12.6), (s * 2.4, 9.8), (s * 2.0, 7.8)], 0.8, 0.35, mi, GD, 6, D)
    for x, z, r in ((8, 8, 0.8), (-9, 11, 0.6), (5.5, 27.5, 0.7), (-6, 29, 0.5)): lump(B, x, z, (r, r * 0.6, r), mi, (1.0, 0.95, 0.72, 1), 3.4, 1)
    B.finish("lib_fossil_amber_fos1", ao=0.24, top=0.3)


@model
def lib_fossil_root_fos1():                                     # a sea lily: a gripping root, a ringed stalk, a round head with eyes and a crown of petal arms
    B, rock, mi, rnd = split("fos1_root", 9114, 1.0, 1.25); limb(B, [(0, 4.5), (0.8, 9), (-0.4, 13.5), (0.1, 19)], 3.0, 2.4, mi, lambda i: BONE if i % 2 else BONE2, 9)
    for k in range(4): torus(B, tuple(at(0.3, 6.5 + k * 2.8, 0.4)), 2.9 - k * 0.2, 0.45, 12, 5, BONE2, mi)
    for i in range(6): s = -1 if i < 3 else 1; j = i % 3; limb(B, [(s * 1.5, 5), (s * (5 + j * 1.8), 4.2 - j * 0.6), (s * (8 + j * 3.0), 2.4 + j * 0.7), (s * (9 + j * 3.4), 1.6 + j * 1.8)], 1.6, 0.4, mi, BONE2)
    lump(B, 0, 20.5, (5.0, 3.0, 4.4), mi, BONE, 0.6)
    for x in (-2.0, 2.0): lump(B, x, 20.4, (1.0, 0.8, 1.2), mi, INK, 3.4, 1)
    for i in range(8):
        a = math.radians(12 + i * 22.3); limb(B, [(math.cos(a) * 3.6, 21.5 + math.sin(a) * 3), (math.cos(a) * 8.0, 22 + math.sin(a) * 6.6), (math.cos(a) * 12.0, 22 + math.sin(a) * 9.6), (math.cos(a + 0.12) * 14.2, 21.4 + math.sin(a) * 9.8)], 1.7, 1.0, mi, BONE if i % 2 else BONE2); lump(B, math.cos(a + 0.12) * 14.2, 21.4 + math.sin(a) * 9.8, (1.7, 1.1, 1.7), mi, BONE)
    B.finish("lib_fossil_root_fos1", ao=0.3, top=0.3)


@model
def lib_fossil_claw_fos1():                                     # an armoured swimmer seen from above: plated back, wing-like side fins, two great barbed claws
    B, rock, mi, rnd = split("fos1_claw", 9115, 1.05, 1.2, 1)
    for i in range(6): z = 18.5 - i * 2.7; w = 5.6 - i * 0.72; lump(B, 0, z, (w, 2.0, 1.75), mi, BONE if i % 2 else BONE2, 0.8)
    lump(B, 0, 21.6, (5.2, 2.6, 3.4), mi, BONE, 0.9)
    for s in (-1, 1):
        lump(B, s * 4.8, 22.4, (1.7, 1.5, 1.7), mi, INK, 1.8, 1)
        for i in range(4): z = 18.0 - i * 3.1; L = 10.5 - i * 1.7; limb(B, [(s * 4, z), (s * (4 + L * 0.5), z + 0.3), (s * (4 + L), z - 2.2)], 1.9, 0.7, mi, BONE2 if i % 2 else BONE, 7, 0.2)
        limb(B, [(s * 3.0, 24), (s * 6.4, 27.2), (s * 10.6, 27.6), (s * 12.8, 24.4), (s * 11.4, 21.6)], 1.9, 0.45, mi, BONE, 8, 1.0)
        for x, z, dx, dz in ((8.0, 27.2, -0.2, -2.8), (10.6, 26.6, -1.4, -2.6), (12.0, 24.8, -2.4, -1.2)): limb(B, [(s * x, z), (s * (x + dx * 0.55), z + dz * 0.55), (s * (x + dx), z + dz)], 0.8, 0.15, mi, BONE2, 5, 1.0)
        limb(B, [(s * 0.8, 4.4), (s * 2.6, 2.6), (s * 4.8, 2.2)], 1.0, 0.25, mi, BONE2)
    B.finish("lib_fossil_claw_fos1", ao=0.3, top=0.3)


@model
def lib_fossil_horn_fos1():                                     # a young rock-hide: a big blunt skull with a brow horn, plates down the back, a stub tail, vents in the hide
    B, rock, mi, rnd = split("fos1_horn", 9116, 1.1, 1.2, 2); G, GD2 = hx("#D6D6B4"), hx("#A6AA86")
    lump(B, -4.5, 20.5, (6.4, 3.0, 5.6), mi, G, 0.6); limb(B, [(-7.5, 24.0), (-9.4, 27.4), (-9.6, 31.0), (-8.2, 34.0)], 2.7, 0.25, mi, lambda i: BONE if i % 2 else BONE2, 9, 1.2)
    lump(B, -10.2, 17.8, (2.8, 2.2, 2.2), mi, G, 0.8); limb(B, [(-12.2, 16.4), (-8.5, 15.6), (-4.6, 16.6)], 0.45, 0.45, mi, INK, 5, 2.6)
    lump(B, -6.8, 21.0, (1.5, 1.0, 1.9), mi, INK, 3.2, 1); limb(B, [(-9.0, 23.6), (-5.0, 22.8)], 0.8, 0.5, mi, GD2, 6, 3.2)
    lump(B, 2.2, 10.6, (7.6, 3.4, 8.8), mi, G, 0.2, 3); limb(B, [(-3.6, 18.5), (-0.6, 15.5), (1.6, 12.0)], 4.6, 5.6, mi, G, 10, 0.0); lump(B, 0.6, 8.6, (5.0, 2.6, 5.4), mi, hx("#C8705A"), 1.5, 2)
    for x, z, r in ((3.6, 15.2, 1.3), (6.2, 11.6, 1.1)): lump(B, x, z, (r, 0.8, r * 0.8), mi, INK, 2.9, 1)
    for i in range(5): a = i / 4; x, z = 0.6 + 8.6 * a, 23.0 - 14.5 * a; limb(B, [(x, z), (x + 2.2, z + 1.8), (x + 3.6, z + 3.8)], 2.1 - a * 0.6, 0.2, mi, BONE if i % 2 else BONE2, 6, 0.6)
    limb(B, [(5.0, 6.5), (10.0, 4.2), (15.0, 4.6), (17.6, 7.4)], 2.8, 0.5, mi, G)
    for x, z in ((-2.4, 13.6),): limb(B, [(x, z), (x - 4.4, z - 1.8), (x - 6.8, z - 0.4)], 1.9, 0.9, mi, GD2, 7, 1.6)
    for x in (-1.6, 5.0): limb(B, [(x, 6.5), (x, 3.6), (x - 3.0, 2.0)], 2.9, 1.5, mi, GD2, 8, 1.4)
    B.finish("lib_fossil_horn_fos1", ao=0.3, top=0.3)


@model
def lib_fossil_shell2_fos1():                                   # the LARGE SHELL: a broad knobbed shell, a long curved neck with a small horned head, four paddles
    B, rock, mi, rnd = split("fos1_shell2", 9117, 1.35, 1.25, 1); SL, SL2, BL = hx("#C2BCA8"), hx("#8E8878"), hx("#D2DAD8"); n0 = set(B.bm.verts)
    lathe(B, [(13.4, 0), (14.0, 1.0), (12.8, 2.2), (9.8, 4.6), (5.4, 6.2), (0.001, 6.8)], 26, lambda i, k: SL2 if k < 2 else SL, mi)
    for v in B.bm.verts:
        if v not in n0: x, y, z = v.co; y *= 0.66; v.co = Vector((5 + x, fy(13 + y) - z * 0.8, 13 + y))
    for x, z, r in ((5, 13.4, 2.6), (0.2, 15.2, 2.0), (9.8, 15.2, 2.0), (0.6, 10.6, 1.8), (9.6, 10.6, 1.8), (5, 18.4, 1.7), (-3.6, 12.6, 1.5), (13.6, 12.6, 1.5)):
        e = 5.0 * max(0, 1 - ((x - 5) / 14) ** 2 - ((z - 13) / 9.4) ** 2) ** 0.5; tube(B, [at(x, z, e - 0.4), at(x, z, e + 1.6), at(x, z, e + 3.0)], [r, r * 0.62, r * 0.16], 8, lambda i: SL if i else SL2, mi)
    limb(B, [(-7, 13), (-12.0, 15.6), (-14.6, 20.4), (-14.0, 25.6), (-15.4, 28.4)], 3.2, 1.9, mi, lambda i: BL if i % 2 else BONE, 9, 0.6)
    lump(B, -17.2, 28.8, (4.2, 2.5, 2.8), mi, BL, 0.8); limb(B, [(-15.6, 31.0), (-15.0, 34.6)], 1.0, 0.15, mi, BONE, 6, 1.0); lump(B, -17.4, 29.6, (0.9, 0.7, 1.0), mi, INK, 3.0, 1)
    limb(B, [(-13.2, 30.4), (-11.4, 31.8), (-10.8, 30.4), (-12.0, 29.6)], 0.8, 0.4, mi, BONE2, 6, 1.0)
    for x, dx in ((-6, -8), (-1, -5), (10, 5), (16, 8)): limb(B, [(x, 8.0), (x + dx * 0.6, 5.0), (x + dx, 2.6)], 2.6, 0.9, mi, BL, 8, 0.8)
    B.finish("lib_fossil_shell2_fos1", ao=0.3, top=0.3)


@model
def lib_reviver_fos1():
    B = Builder(); name = "fos1_rev"; met = B.mat(material(name, tex_plate(name, hx("#DDE2E0"), hx("#7C8688"), 9, 3, 6))); mi = B.mat(material(name + "_vc")); GL, TEAL = (0.50, 0.92, 0.82, 1), hx("#2E8C84")
    lathe(B, [(27, 0), (27, 3), (25, 4.5), (22, 4.5), (22, 7.5), (20, 9), (0.001, 9)], 28, WHITE, met); torus(B, (0, 0, 4.6), 24.6, 0.8, 32, 6, TEAL, mi)
    lathe(B, [(14, 9), (14, 13), (12.5, 14)], 24, hx("#A8B2B2"), met); lathe(B, [(12, 14), (12.6, 20), (12.6, 42), (11.6, 47)], 24, lambda i, k: (0.42, 0.84, 0.76, 1) if i % 6 else (0.72, 1.0, 0.94, 1), mi)
    lathe(B, [(12.5, 47), (14.5, 48.5), (14.5, 54), (11, 58), (6, 60), (6, 64), (0.001, 65)], 24, WHITE, met)
    shell(B, (0, -12.2, 30), (0, -1, 0), 6.5, mi, seg=6)
    for z in (20, 30.5, 41): torus(B, (0, 0, z), 13.6, 1.0, 28, 7, BRASS if z != 30.5 else TEAL, mi)
    for k in range(6):
        a = (k + 0.5) / 6 * tau; rod(B, pol(a, 14.3, 12), pol(a, 14.3, 49), 0.8, 7, STEEL, mi)
    for s in (-1, 1):       # side tanks with gauges and arched pipes into the head
        n0 = set(B.bm.verts); lathe(B, [(0.001, 0), (7.5, 0), (7.5, 2), (6.5, 3), (6.5, 27), (4.5, 31), (0.001, 32.5)], 18, hx("#C6D0D0"), met)
        for v in B.bm.verts:
            if v not in n0: v.co += Vector((s * 34, 3, 0))
        torus(B, (s * 34, 3, 9), 6.7, 0.6, 18, 5, TEAL, mi); torus(B, (s * 34, 3, 22), 6.7, 0.6, 18, 5, TEAL, mi)
        tube(B, [Vector((s * (34 - 23 * t), 3 - 3 * t, 31 + 25 * t + 16 * math.sin(math.pi * t))) for t in [i / 9 for i in range(10)]], [1.6] * 10, 8, hx("#58666A"), mi)
        tube(B, [Vector((s * (28 - 8 * t), 1, 6 - 2 * math.sin(math.pi * t))) for t in [i / 5 for i in range(6)]], [1.3] * 6, 7, DARK, mi)
    bx(B, (0, -31, 7), (24, 9, 14), WHITE, met, bevel=2.0, segs=3, uvs=0.6)     # the console
    B.quad([(-10, -34.6, 14.3), (10, -34.6, 14.3), (10, -27.5, 17.4), (-10, -27.5, 17.4)], hx("#263238"), mi); B.quad([(-10, -27.5, 17.4), (10, -27.5, 17.4), (10, -27.5, 14), (-10, -27.5, 14)][::-1], hx("#263238"), mi)
    for k in range(8): B.blob((-8 + k * 2.3, -32.6 + (k % 2) * 2.6, 15.3 + (k % 2) * 1.1), (0.7, 0.7, 0.6), 1, 1.0, (RED, BRASS, TEAL, hx("#F0F0E8"))[k % 4], mi, random.Random(k), amp=0.0, uvs=0.5)
    B.finish("lib_reviver_fos1", ao=0.24, top=0.25)


@model
def lib_lab_hall_fos1():
    """the laboratory's round inside: ring floor, curved plaster walls with portholes and pillars (low on the camera side), the reviver's dais in the middle, a doorway south"""
    B = Builder(); name = "fos1_hall"; pla = B.mat(material(name + "_plaster", tex_plate(name + "_plaster", hx("#E6DAC2"), hx("#A08A6A"), 5, 3, 5, rust=hx("#CDB892")))); til = B.mat(material(name + "_tiles", tex_blocks(name + "_tiles", hx("#B9C4BE"), hx("#66746E"), hx("#D2D8CE"), 52, 4, 4, 128, 128))); mi = B.mat(material(name + "_vc"))
    TEAL, CREAM, WOOD = hx("#2E8C84"), hx("#EFE6D0"), hx("#8A5E3C"); R, HH, LOW, N = 134.0, 78.0, 11.0, 72; GAP = 0.125
    def off(a): return abs(((a - math.pi * 1.5 + math.pi) % tau) - math.pi)            # angle from the south doorway
    def h(a): t = max(0.0, min(1.0, (-math.sin(a) - 0.05) / 0.5)); t = t * t * (3 - 2 * t); return HH + (LOW - HH) * t
    # the floor: rings of tiles, two teal inlays, a cream ring round the dais
    rr = [0.001, 44, 47, 70, 96, 99, 118, R + 2]; col = [WHITE, TEAL, WHITE, (0.88, 0.9, 0.9, 1), TEAL, WHITE, (0.80, 0.84, 0.84, 1)]
    for k in range(len(rr) - 1):
        n = 48
        for i in range(n):
            a0, a1 = i / n * tau, (i + 1) / n * tau; P = [pol(a0, rr[k], 0), pol(a0, rr[k + 1], 0), pol(a1, rr[k + 1], 0), pol(a1, rr[k], 0)]; m = mi if col[k] == TEAL else til
            U = [(i * 0.25, rr[k] * 0.022), (i * 0.25, rr[k + 1] * 0.022), (i * 0.25 + 0.25, rr[k + 1] * 0.022), (i * 0.25 + 0.25, rr[k] * 0.022)]
            if k == 0: B.quad([P[0], P[1], P[2], P[3]], col[k], m, [(p.x * 0.022, p.y * 0.022) for p in P])
            else: B.quad(P, col[k], m, U)
    lathe(B, [(46, 0.05), (46, 1.2), (44.5, 1.7), (40, 1.7)], 40, CREAM, mi); lathe(B, [(40, 1.7), (0.001, 1.7)], 40, hx("#D6DED8"), til)
    B.quad([(-17, -R + 1, 0.02), (-17, -R - 34, 0.02), (17, -R - 34, 0.02), (17, -R + 1, 0.02)], hx("#CDBF9F"), pla, [(0, 0), (0, 1), (1, 1), (1, 0)])
    # the wall: skirting, plaster, a teal belt, the coping; it sinks to a parapet on the camera side
    for i in range(N):
        a0, a1 = i / N * tau, (i + 1) / N * tau; am = (a0 + a1) / 2
        if off(am) < GAP: continue
        h0, h1 = h(a0), h(a1)
        def band(z0, z1, r0, r1, c, m, us=0.6):                # inner face, seen from the middle
            A = [pol(a0, r0, min(z0, h0)), pol(a0, r1, min(z1, h0)), pol(a1, r1, min(z1, h1)), pol(a1, r0, min(z0, h1))]
            if (A[0] - A[1]).length + (A[2] - A[3]).length > 0.02: B.quad(A, c, m, [(i * us, min(z0, h0) * 0.03), (i * us, min(z1, h0) * 0.03), (i * us + us, min(z1, h1) * 0.03), (i * us + us, min(z0, h1) * 0.03)])
        band(0, 6, R - 1.6, R - 1.6, WOOD, mi); band(6, 7, R - 1.6, R, WOOD, mi); band(7, 26, R, R, (0.84, 0.92, 0.90, 1), pla); band(26, 29, R - 0.7, R - 0.7, TEAL, mi); band(29, 200, R, R, WHITE, pla)
        B.quad([pol(a0, R - 2.4, h0), pol(a0, R + 9, h0), pol(a1, R + 9, h1), pol(a1, R - 2.4, h1)], CREAM, mi); B.quad([pol(a0, R - 2.4, h0 - 3), pol(a0, R - 2.4, h0), pol(a1, R - 2.4, h1), pol(a1, R - 2.4, h1 - 3)], CREAM, mi); B.quad([pol(a0, R + 9, h0), pol(a0, R + 9, -8), pol(a1, R + 9, -8), pol(a1, R + 9, h1)], (0.30, 0.28, 0.25, 1), mi)
    for s in (-1, 1): a = math.pi * 1.5 + s * GAP * 1.12; c = pol(a, R + 1, 0); lathe(B, [(5, 0), (5, 3), (3.8, 4), (3.8, 12), (4.8, 14), (4.8, 15.5), (0.001, 17)], 12, CREAM, mi, c=(c.x, c.y, 0))
    # pillars and portholes round the tall side, ribs of the dome springing from the pillars
    for k in range(9):
        a = math.radians(-10 + k * 25); H = h(a)
        if H < 50: continue
        c = pol(a, R - 2.5, 0); lathe(B, [(5.4, 0), (5.4, 6), (3.8, 8), (3.6, H - 12), (5.2, H - 9), (6.4, H - 3), (6.4, H + 1), (0.001, H + 1)], 12, CREAM, mi, c=(c.x, c.y, 0))
        d = -pol(a, 1, 0); tube(B, [pol(a, R - 2, H) + d * (26 * t * t) + Vector((0, 0, 17 * t)) for t in (0, .25, .5, .75, 1)], [2.2, 2.1, 2.0, 1.8, 1.5], 7, hx("#E8EEEA"), mi)
        a2 = a + math.radians(12.5)
        if k == 8 or h(a2) < 60: continue
        u = -pol(a2, 1, 0); q = Vector((0, 0, 1)).rotation_difference(u); n0 = set(B.bm.verts)
        lathe(B, [(0.001, 0.4), (10, 0.4)], 22, (0.62, 0.86, 0.96, 1), mi); lathe(B, [(10, 0.4), (10.4, 2.6), (12.6, 2.6), (13.4, -1)], 22, hx("#C2B290"), mi)
        for b in range(2): rod(B, pol(b * math.pi / 2, 10, 1.2), pol(b * math.pi / 2 + math.pi, 10, 1.2), 0.6, 5, hx("#7A8A84"), mi)
        for v in B.bm.verts:
            if v not in n0: v.co = pol(a2, R - 0.2, 50) + q @ v.co
        for z in (16.5,):                                      # a shelf of small finds under each window
            P0 = [pol(a2 + t, R - 9, z) for t in (-0.085, 0, 0.085)]; P1 = [pol(a2 + t, R, z) for t in (-0.085, 0, 0.085)]
            for j in range(2): B.quad([P0[j], P0[j + 1], P1[j + 1], P1[j]], WOOD, mi); B.quad([P0[j] - Vector((0, 0, 1.4)), P0[j + 1] - Vector((0, 0, 1.4)), P0[j + 1], P0[j]], hx("#6E4830"), mi)
            c0 = pol(a2 - 0.045, R - 5, z + 3.4); shell(B, c0, u + Vector((0, 0, 0.3)), 3.2, mi, turns=1.8, seg=5); c1 = pol(a2 + 0.045, R - 5, z + 1.6); B.blob(tuple(c1), (2.6, 2.2, 1.9), 2, 1.0, hx("#B08C62") if k % 2 else hx("#C8963C"), mi, random.Random(k), amp=0.3, uvs=0.5)
    B.finish("lib_lab_hall_fos1", ao=0.22, top=0.12)


def round_hall(name, R, HH, LOW, look, gap=0.0, crown=False):
    """a round inside for a round tower: ring floor, curved wall with the outside's windows / pillars / bands, low on the camera side (user: "indoors ... match the outdoor shapes and styles")"""
    B = Builder(); st = look == "sand"; bays = 12 if st else 16; N = bays * 6
    if st: wal = B.mat(material(name + "_blocks", tex_blocks(name + "_blocks", hx("#DDBB88"), hx("#8A6238"), hx("#E8CB9A"), 41))); flo = B.mat(material(name + "_floor", tex_blocks(name + "_floor", hx("#D2AC78"), hx("#8A6238"), hx("#E2C692"), 58, 4, 4, 128, 128))); trm = B.mat(material(name + "_rock", tex_rock(name + "_rock", hx("#DDBB88"), hx("#B98F5E"), hx("#EED9B0"), 41)))
    else: wal = B.mat(material(name + "_plaster", tex_plate(name + "_plaster", hx("#D9CDB4"), hx("#8C7A60"), 5, 3, 5, rust=hx("#B9A078")))); flo = B.mat(material(name + "_floor", tex_planks(name + "_floor", hx("#9A7450"), hx("#5E4430"), seed=9, boards=6))); trm = B.mat(material(name + "_steel", tex_plate(name + "_steel", hx("#8C9AA2"), hx("#4A5258"), 8, 4, 4, rust=hx("#8A5234"))))
    mi = B.mat(material(name + "_vc")); TR = hx("#F0D8AC") if st else hx("#CFC2A8"); BELT = hx("#C79F69") if st else hx("#B8503C"); FR = math.pi * 1.5
    def off(a): return abs(((a - FR + math.pi) % tau) - math.pi)
    def h(a): t = max(0.0, min(1.0, (-math.sin(a) - 0.05) / 0.5)); t = t * t * (3 - 2 * t); return HH + (LOW - HH) * t
    q0 = [0.001, 0.2, 0.36, 0.385, 0.6, 0.625, 0.84, 1.02]; rr = [x * R for x in q0]
    for k in range(7):
        for i in range(48):
            a0, a1 = i / 48 * tau, (i + 1) / 48 * tau; P = [pol(a0, rr[k], 0), pol(a0, rr[k + 1], 0), pol(a1, rr[k + 1], 0), pol(a1, rr[k], 0)]; inl = k in (2, 4)
            U = [(p.x * 0.02, p.y * 0.02) for p in P] if k == 0 else [(i * 0.25, rr[k] * 0.02), (i * 0.25, rr[k + 1] * 0.02), (i * 0.25 + 0.25, rr[k + 1] * 0.02), (i * 0.25 + 0.25, rr[k] * 0.02)]
            B.quad(P, (BELT if not st else hx("#A9793F")) if inl else (WHITE if k % 2 else (0.90, 0.88, 0.85, 1)), mi if inl else flo, U)
    if gap: B.quad([(-18, -R + 1, 0.02), (-18, -R - 46, 0.02), (18, -R - 46, 0.02), (18, -R + 1, 0.02)], (0.9, 0.88, 0.84, 1), flo, [(0, 0), (0, 1), (0.8, 1), (0.8, 0)])
    zs = [(0, 7, 2.0, TR, trm), (7, 14, 0.0, WHITE, wal), (14, 52, 0.0, WHITE, wal), (52, 55, 1.4, TR, trm), (55, 63, 0.4, BELT, mi if not st else trm), (63, 66, 1.4, TR, trm), (66, 300, 0.0, WHITE, wal)]
    win = lambda i: not crown and (i % 6) in (2, 3)
    for i in range(N):
        a0, a1 = (i - 3) / N * tau + FR, (i - 2) / N * tau + FR; am = (a0 + a1) / 2          # bay 0 centred on the south
        if gap and off(am) < gap: continue
        h0, h1 = h(a0), h(a1); hm = min(h0, h1); open_ = win(i) and hm > 62; us = tau * R / N * 0.0125
        for z0, z1, d, c, m in zs:
            if open_ and z0 == 14: continue
            if z0 >= max(h0, h1): break
            A = [pol(a0, R - d, min(z0, h0)), pol(a0, R - d, min(z1, h0)), pol(a1, R - d, min(z1, h1)), pol(a1, R - d, min(z0, h1))]; B.quad(A, c, m, [(i * us, min(z0, h0) * 0.0125), (i * us, min(z1, h0) * 0.0125), (i * us + us, min(z1, h1) * 0.0125), (i * us + us, min(z0, h1) * 0.0125)])
            if d > 0.5 and hm > z1: B.quad([pol(a0, R - d, z1), pol(a0, R, z1), pol(a1, R, z1), pol(a1, R - d, z1)], TR, trm)
        if open_:                                              # the window: a deep reveal, daylight behind, a screen as outside
            left = i % 6 == 2; w0, w1 = 20, 44; D = 9.0; top_ = (lambda a: 44 + (6.5 * math.sqrt(max(0, 1 - ((a - (a1 if left else a0)) / (a1 - a0)) ** 2)) if st else 0)); K = 4
            sky = (1.0, 0.90, 0.66, 1) if st else (0.66, 0.80, 0.92, 1)
            B.quad([pol(a0, R, 14), pol(a0, R, w0), pol(a1, R, w0), pol(a1, R, 14)], WHITE, wal, [(i * us, 0.175), (i * us, 0.25), (i * us + us, 0.25), (i * us + us, 0.175)])
            for k in range(K):
                b0, b1 = a0 + (a1 - a0) * k / K, a0 + (a1 - a0) * (k + 1) / K; t0, t1 = top_(b0), top_(b1)
                B.quad([pol(b0, R, t0), pol(b0, R, 52), pol(b1, R, 52), pol(b1, R, t1)], WHITE, wal, [(i * us, t0 * 0.0125), (i * us, 0.65), (i * us + us, 0.65), (i * us + us, t1 * 0.0125)])
                B.quad([pol(b0, R + D, w0), pol(b0, R + D, t0), pol(b1, R + D, t1), pol(b1, R + D, w0)], sky, mi); B.quad([pol(b0, R, t0), pol(b1, R, t1), pol(b1, R + D, t1), pol(b0, R + D, t0)], (0.55, 0.46, 0.34, 1), trm)
            B.quad([pol(a0, R - 2, w0), pol(a0, R + D, w0), pol(a1, R + D, w0), pol(a1, R - 2, w0)], TR, trm); B.quad([pol(a0, R - 2, w0 - 2.4), pol(a0, R - 2, w0), pol(a1, R - 2, w0), pol(a1, R - 2, w0 - 2.4)], TR, trm)
            e = a0 if left else a1; Q = [pol(e, R, w0), pol(e, R, top_(e)), pol(e, R + D, top_(e)), pol(e, R + D, w0)]; B.quad(Q[::-1] if left else Q, (0.70, 0.58, 0.42, 1), trm); bc = hx("#A97C4A") if st else DARK
            m_ = a1 if left else a0; rod(B, pol((a0 + a1) / 2, R + 4, w0), pol((a0 + a1) / 2, R + 4, top_((a0 + a1) / 2)), 0.9, 5, bc, mi)
            if left: rod(B, pol(a1, R + 4, w0), pol(a1, R + 4, top_(a1)), 1.0, 5, bc, mi)
            for zz in (28, 36): rod(B, pol(a0, R + 4, zz), pol(a1, R + 4, zz), 0.8, 5, bc, mi)
        O = R + 24; B.quad([pol(a0, R - 2.6, h0), pol(a0, O, h0), pol(a1, O, h1), pol(a1, R - 2.6, h1)], TR, trm, [(i * 0.3, 0), (i * 0.3, 0.4), (i * 0.3 + 0.3, 0.4), (i * 0.3 + 0.3, 0)]); B.quad([pol(a0, R - 2.6, h0 - 4), pol(a0, R - 2.6, h0), pol(a1, R - 2.6, h1), pol(a1, R - 2.6, h1 - 4)], TR, trm); B.quad([pol(a0, O, h0), pol(a0, O, -8), pol(a1, O, -8), pol(a1, O, h1)], (0.26, 0.21, 0.15, 1), mi)
        if crown and i % 3 == 0 and off(am) > 0.7:             # the open crown's broken teeth
            n0 = set(B.bm.verts); hg = (24, 12, 30, 18, 8, 27, 15, 33)[i // 3 % 8]; bx(B, (0, 0, hg / 2), (19, 13, hg), WHITE, wal, bevel=1.5, segs=2, uvs=0.5)
            for v in B.bm.verts:
                if v not in n0: x, y, z = v.co; ca, sa = math.cos(am - math.pi / 2), math.sin(am - math.pi / 2); y += R + 9; v.co = Vector((x * ca - y * sa, x * sa + y * ca, h(am) + z - 0.5))
    for k in range(bays):                                      # the pillars between the bays
        a = FR + (k + 0.5) / bays * tau; H = h(a)
        if H < 30: continue
        c = pol(a, R - 3, 0)
        if st: lathe(B, [(8, 0), (8, 5), (5.4, 8), (5.8, H * 0.4), (4.8, H - 14), (7.6, H - 9), (9.4, H - 3), (9.4, H + 0.5), (0.001, H + 0.5)], 12, TR, trm, c=(c.x, c.y, 0), uvu=2.0, uvv=0.02); shell(B, c - pol(a, 9.0, 0) + Vector((0, 0, H - 6)), -pol(a, 1, 0), 3.0, mi, turns=1.6, seg=5)
        else: lathe(B, [(5, 0), (5, 6), (3.4, 7), (3.2, H - 6), (5, H - 4), (5, H + 0.4), (0.001, H + 0.4)], 10, hx("#B7BEC2"), trm, c=(c.x, c.y, 0), uvu=1.0, uvv=0.02)
    if gap:
        for s in (-1, 1): a = FR + s * gap * 1.1; c = pol(a, R + 3, 0); lathe(B, [(6, 0), (6, 3), (4.6, 4.5), (4.6, 13), (5.8, 15), (5.8, 17), (0.001, 19)], 12, TR, trm, c=(c.x, c.y, 0), uvu=1.0, uvv=0.03)
    B.finish(name, ao=0.24, top=0.14)


@model
def lib_sand_hall_fos1(): round_hall("lib_sand_hall_fos1", 186.0, 92.0, 11.0, "sand")
@model
def lib_sand_hall_door_fos1(): round_hall("lib_sand_hall_door_fos1", 186.0, 92.0, 11.0, "sand", gap=0.095)
@model
def lib_sand_crown_fos1(): round_hall("lib_sand_crown_fos1", 186.0, 34.0, 9.0, "sand", crown=True)
@model
def lib_radio_hall_fos1(): round_hall("lib_radio_hall_fos1", 160.0, 86.0, 11.0, "radio")
@model
def lib_radio_hall_door_fos1(): round_hall("lib_radio_hall_door_fos1", 160.0, 86.0, 11.0, "radio", gap=0.11)


def low_walls(name, runs):
    """dressed low walls with a coping and end posts; runs = [((x0, y0), (x1, y1), thick, high)]"""
    B = Builder(); blk = B.mat(material(name + "_blocks", tex_blocks(name + "_blocks", hx("#DDBB88"), hx("#8A6238"), hx("#E8CB9A"), 41))); rk = B.mat(material(name + "_rock", tex_rock(name + "_rock", hx("#DDBB88"), hx("#B98F5E"), hx("#EED9B0"), 41))); TR = hx("#F0D8AC")
    for (x0, y0), (x1, y1), t, hgt in runs:
        cx, cy = (x0 + x1) / 2, (y0 + y1) / 2; lx, ly = max(abs(x1 - x0), t), max(abs(y1 - y0), t); L = max(lx, ly); n = max(1, int(L / 40))
        for i in range(n):
            f = (i + 0.5) / n - 0.5; px, py = cx + (lx * f if lx > ly else 0), cy + (ly * f if ly >= lx else 0); sx, sy = (lx / n if lx > ly else t), (ly / n if ly >= lx else t)
            bx(B, (px, py, hgt / 2), (sx, sy, hgt), WHITE, blk, bevel=0.4, segs=1, uvs=0.5)
        bx(B, (cx, cy, hgt + 1.2), (lx + 3, ly + 3, 3.4), TR, rk, bevel=0.9, segs=2, uvs=0.4); bx(B, (cx, cy, 2), (lx + 2, ly + 2, 4), TR, rk, bevel=0.7, segs=1, uvs=0.4)
        for ex, ey in ((x0, y0), (x1, y1)):
            if math.hypot(ex, ey) < 170: lathe(B, [(7, 0), (7, 5), (5.4, 7), (5.4, hgt), (7.4, hgt + 3), (7.4, hgt + 6), (3, hgt + 10), (0.001, hgt + 11)], 12, TR, rk, c=(ex, ey, 0), uvu=1.0, uvv=0.03)
    B.finish(name, ao=0.3, top=0.28)
PEN = lambda s: [((s * 40, 186), (s * 40, 34), 8, 36), ((s * 40, 34), (s * 64, 34), 8, 36), ((s * 120, 34), (s * 182, 34), 8, 36)]
@model
def lib_sand_pen_e_fos1(): low_walls("lib_sand_pen_e_fos1", PEN(1))
@model
def lib_sand_pen_w_fos1(): low_walls("lib_sand_pen_w_fos1", PEN(-1))
@model
def lib_sand_split_fos1(): low_walls("lib_sand_split_fos1", [((0, 186), (0, 22), 12, 44)])


@model
def lib_fossil_lab_fos1():
    rnd = random.Random(SEEDF + 5); B = Builder(); name = "fos1_lab"; pla = B.mat(material(name + "_plaster", tex_plate(name + "_plaster", hx("#E6DAC2"), hx("#A08A6A"), 5, 3, 5, rust=hx("#C2A47C")))); met = B.mat(material(name + "_steel", tex_plate(name + "_steel", hx("#7FA6A0"), hx("#3E5A56"), 8, 4, 4, rust=hx("#8A6A4A")))); mi = B.mat(material(name + "_vc")); TEAL = hx("#2E8C84")
    R, H1 = 62, 52; door = lambda i, k: False
    lathe(B, [(72, -8), (72, 2), (69, 3.5), (R + 3, 3.5)], 40, hx("#CDBF9F"), pla); lathe(B, [(R + 3, 3.5), (R + 3, 9), (R, 11), (R - 1, H1 - 7), (R + 4, H1 - 4), (R + 4, H1), (R - 4, H1 + 2)], 40, WHITE, pla)
    lathe(B, [(R + 0.4, 13), (R + 0.2, 17)], 40, TEAL, mi)
    for k in range(10):     # round windows in deep rims
        a = -math.pi / 2 + (k + 0.5) / 10 * tau
        if abs(math.cos(a)) < 0.35 and math.sin(a) < 0: continue
        u = Vector((math.cos(a), math.sin(a), 0)); n0 = set(B.bm.verts); lit = k % 3 != 1
        lathe(B, [(0.001, 0.2), (7, 0.2)], 18, (1.0, 0.88, 0.58, 1) if lit else (0.2, 0.34, 0.38, 1), mi); lathe(B, [(7, 0.2), (7.4, 2.4), (9.4, 2.4), (10, -2)], 18, hx("#C2B290"), mi)
        for b in range(2): rod(B, pol(b * math.pi / 2, 7.2, 0.9), pol(b * math.pi / 2 + math.pi, 7.2, 0.9), 0.5, 5, DARK, mi)
        q = Vector((0, 0, 1)).rotation_difference(u)
        for v in B.bm.verts:
            if v not in n0: v.co = u * (R - 0.4) + Vector((0, 0, 31)) + q @ v.co
    dome = [(R - 6, H1 + 1), (R - 6, H1 + 5)] + [(math.cos(t * math.pi / 2) * (R - 8), H1 + 5 + math.sin(t * math.pi / 2) * 44) for t in [i / 8 for i in range(8)]] + [(7, H1 + 48.6), (7, H1 + 53), (0.001, H1 + 56)]
    lathe(B, dome, 32, lambda i, k: (0.62, 0.86, 0.86, 1) if (i // 1 + k) % 5 else (0.86, 0.98, 0.95, 1), mi)
    for k in range(16):
        a = k / 16 * tau; tube(B, [pol(a, math.cos(t * math.pi / 2) * (R - 7.4), H1 + 5 + math.sin(t * math.pi / 2) * 44.6) for t in [i / 8 for i in range(8)]] + [pol(a, 7, H1 + 49)], [1.1] * 9, 5, hx("#E8EEEA"), mi)
    torus(B, (0, 0, H1 + 27), 47.6, 0.9, 32, 5, hx("#E8EEEA"), mi); torus(B, (0, 0, H1 + 5), R - 6, 1.6, 40, 6, TEAL, mi)
    # the porch: a barrel canopy on round posts, double doors with glass, a shell over the door
    bx(B, (0, -R + 1, 21), (34, 8, 42), WHITE, pla, bevel=1.5, segs=2, uvs=0.6); B.quad([(-12, -R - 3.3, 3.6), (12, -R - 3.3, 3.6), (12, -R - 3.3, 33), (-12, -R - 3.3, 33)], hx("#2C3A3C"), mi)
    for s in (-1, 1):
        bx(B, (s * 6.1, -R - 3.8, 18), (11.0, 1.2, 28), hx("#C6D8D2"), met, bevel=0.5, segs=2, uvs=0.5); B.quad([(s * 6.1 - 3.6, -R - 4.6, 16), (s * 6.1 + 3.6, -R - 4.6, 16), (s * 6.1 + 3.6, -R - 4.6, 29), (s * 6.1 - 3.6, -R - 4.6, 29)], (1.0, 0.9, 0.62, 1), mi)
        rod(B, (s * 1.8, -R - 5.4, 13), (s * 1.8, -R - 5.4, 20), 0.5, 6, BRASS, mi)
        lathe(B, [(3.6, 2), (3.6, 5), (2.4, 6), (2.1, 34), (3.4, 36), (3.4, 38)], 12, hx("#EFE6D0"), mi, c=(s * 20, -R - 25, 0))
    for i in range(10):
        a0, a1 = math.pi * i / 10, math.pi * (i + 1) / 10; P = lambda a, y, r: (-math.cos(a) * r, y, 38 + math.sin(a) * r * 0.42)
        B.quad([P(a0, -R - 29, 24), P(a1, -R - 29, 24), P(a1, -R + 2, 24), P(a0, -R + 2, 24)][::-1], WHITE, met); B.quad([P(a0, -R - 29, 22.6), P(a1, -R - 29, 22.6), P(a1, -R + 2, 22.6), P(a0, -R + 2, 22.6)], hx("#5C7672"), mi); B.quad([P(a0, -R - 29, 24), P(a0, -R - 29, 22.6), P(a1, -R - 29, 22.6), P(a1, -R - 29, 24)][::-1], hx("#E8EEEA"), mi)
    bx(B, (0, -R - 14, 1.4), (52, 34, 3.4), hx("#CDBF9F"), pla, bevel=1.0, segs=2, uvs=0.5); shell(B, (0, -R - 30.4, 41.5), (0, -1, 0), 6.5, mi, seg=7)
    # the side wing: a rounded store with a rolling door, vats and pipes, a dish on the roof
    bx(B, (78, 6, 19), (56, 62, 38), WHITE, pla, bevel=6.0, segs=4, uvs=0.4); bx(B, (78, 6, 39.4), (50, 56, 2.6), hx("#C9BD9E"), pla, bevel=1.0, segs=2, uvs=0.4)
    for k in range(9): rod(B, (62, -25.6, 5 + k * 3.0), (94, -25.6, 5 + k * 3.0), 1.45, 6, hx("#8FA8A2"), mi)
    for s in (62, 94): rod(B, (s, -26, 2), (s, -26, 33), 1.3, 6, TEAL, mi)
    rod(B, (61, -26, 33), (95, -26, 33), 1.6, 6, TEAL, mi); dish(B, (84, 14, 52), (0.3, -0.5, 0.8), 11, mi)
    for i, (x, y) in enumerate(((-72, -20), (-78, 2))): lathe(B, [(0.001, 2), (9.5, 2), (9.5, 4), (8.6, 5), (8.6, 30), (6, 35), (0.001, 37)], 18, hx("#BFD0CA"), met, c=(x, y, 0)); torus(B, (x, y, 12), 8.8, 0.7, 18, 5, TEAL, mi); torus(B, (x, y, 25), 8.8, 0.7, 18, 5, TEAL, mi); tube(B, [Vector((x, y, 36)), Vector((x + 3, y, 42)), Vector((x + 10, y, 45)), Vector((x + 20, y, 45))], [1.5] * 4, 7, hx("#58666A"), mi)
    B.finish("lib_fossil_lab_fos1", ao=0.28, top=0.28)

exec(_RUN)
