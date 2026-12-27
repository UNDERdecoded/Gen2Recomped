# COLOSSEUM+ asset library (CPLUS-INTRO-5, 2026-12-26, "-- cpintro5"): THE DETAIL PASS over THE AERIE'S WRECK. The user
# (2026-12-26): "Also polish the crash site and cutscenes and models in it some more make it more detailed".
# Runs CPLUS-INTRO-4's six model builders (make_library_models_cpintro4.py, read and executed here unchanged: same seeds,
# same footprints, same walk-in opening) and adds, per model, before the bake:
#   * panel seams, rivets, vents, framed windows on the hull plates; jagged torn-metal teeth along every torn edge (bent
#     out, two-sided); exposed I-beam girders bent out of the breaks; dangling cables; extra sand drifts;
#   * the rotor ring's segment collars, seams, radial fins, dead light ports, teeth round the sheared end;
#   * broken tube glass on the dais, cracks, bolts, conduits, a curved glass fragment; I-beam braces / pod fins on the
#     debris; keys, a cracked screen, vents and a cable bundle on the console; frames, a grating, cable trays and lights
#     inside the breach's passage (all clear of the walk-in opening: x -12..12, z 6..29 stays empty);
#   * a vertex-colour weathering bake (subdivided plates so the gradients read): soot / burn, rust streaks running down,
#     fine wear, sand dust toward the ground; LIT parts bake unshaded (they read as glowing; CpiWreckLayout.FX places the
#     cinematic's flicker / sparks on them).
# and four NEW set-dressing models (same palette): lib_aerie_crater_ci5 (the scorched impact trench with sand berms),
# lib_aerie_scatter_ci5 (a small debris scatter), lib_aerie_crates_ci5 (half-buried lab crates), lib_aerie_shards_ci5
# (tube-glass fragments and dais ring pieces stuck in the sand).
# The six keep their file names (lib_aerie_*_ci4.glb: the catalog ids, the field room and the cinematic stay as they are).
# Original geometry from code; no disc data, no reference image. Seeded: a run rebuilds the same files.
#   blender.exe -b --factory-startup --python make_library_models_cpintro5.py -- <outdir> [name,name,...]
import os, sys, json
_here5 = os.path.dirname(os.path.abspath(__file__))
_src4 = open(os.path.join(_here5, "make_library_models_cpintro4.py"), encoding="utf-8").read()
__file__ = os.path.join(_here5, "make_library_models_cpintro4.py")   # (its own exec of make_library_models.py)
exec(_src4.split("# ---- run")[0])
import random

SEED5 = 5150
FX = {}       # model -> list of {kind, pos (glTF y-up, model space)}


def fx(model, kind, p):
    FX.setdefault(model, []).append({"kind": kind, "pos": [round(p[0], 2), round(p[2], 2), round(-p[1], 2)]})


# ---- shell capture (the hull / breach builders call shell(); its P / lo / la / cells are needed for the seams) ----
_shell4 = shell


def shell(B, mv, rnd, R, flat, lon0, lon1, lat0, lat1, nlon, nlat, thick, xf, outer_col, inner_col, edge_col, keep):
    before = set(B.bm.faces)
    res = _shell4(B, mv, rnd, R, flat, lon0, lon1, lat0, lat1, nlon, nlat, thick, xf, outer_col, inner_col, edge_col, keep)
    B._shell = dict(edge=res[0], P=res[1], lo=res[2], la=res[3], R=R, thick=thick, nlon=nlon, nlat=nlat, keep=keep,
                    faces=set(B.bm.faces) - before)
    return res


# ---- geometry helpers ----------------------------------------------------------------------------------------
def V(p):
    return p if isinstance(p, Vector) else Vector(p)


def basis(axis):
    a = V(axis).normalized()
    ref = Vector((0, 0, 1)) if abs(a.z) < 0.9 else Vector((1, 0, 0))
    u = a.cross(ref).normalized()
    v = a.cross(u).normalized()
    return a, u, v


def tube(B, a, b, r, sides, col, mi=0, r2=None):
    a, b = V(a), V(b)
    if (b - a).length < 1e-4:
        return []
    ax, u, v = basis(b - a)
    r2 = r if r2 is None else r2
    ra = [B.bm.verts.new(a + (u * math.cos(2 * math.pi * s / sides) + v * math.sin(2 * math.pi * s / sides)) * r) for s in range(sides)]
    rb = [B.bm.verts.new(b + (u * math.cos(2 * math.pi * s / sides) + v * math.sin(2 * math.pi * s / sides)) * r2) for s in range(sides)]
    fs = [B.bm.faces.new([ra[s], ra[(s + 1) % sides], rb[(s + 1) % sides], rb[s]]) for s in range(sides)]
    B.tag(fs, col, mi)
    return fs


def obox(B, c, ax, ay, az, hx_, hy_, hz_, col, mi=0):
    """an oriented box: centre c, unit axes ax / ay / az, half sizes"""
    c, ax, ay, az = V(c), V(ax), V(ay), V(az)
    vs = []
    for sz in (-1, 1):
        for sy in (-1, 1):
            for sx in (-1, 1):
                vs.append(B.bm.verts.new(c + ax * (sx * hx_) + ay * (sy * hy_) + az * (sz * hz_)))
    idx = [(0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5)]
    fs = []
    for q in idx:
        try:
            fs.append(B.bm.faces.new([vs[k] for k in q]))
        except ValueError:
            pass
    bmesh.ops.recalc_face_normals(B.bm, faces=fs)
    B.tag(fs, col, mi)
    return fs


def ibeam(B, a, b, w, h, col, mi=0, up=(0, 0, 1)):
    """an I-beam from a to b: web + two flanges"""
    a, b = V(a), V(b)
    L = (b - a).length
    if L < 0.1:
        return
    ax = (b - a).normalized()
    upv = V(up)
    side = ax.cross(upv)
    if side.length < 1e-3:
        side = ax.cross(Vector((1, 0, 0)))
    side.normalize()
    nrm = side.cross(ax).normalized()
    c = (a + b) / 2
    obox(B, c, ax, side, nrm, L / 2, w * 0.12, h * 0.42, col, mi)                      # web
    obox(B, c + nrm * (h * 0.45), ax, side, nrm, L / 2, w / 2, h * 0.07, col, mi)     # flanges
    obox(B, c - nrm * (h * 0.45), ax, side, nrm, L / 2, w / 2, h * 0.07, col, mi)


def tri2(B, p0, p1, p2, cf, cb, mi=0):
    """a two-sided triangle (front cf, back cb)"""
    p0, p1, p2 = V(p0), V(p1), V(p2)
    f = B.bm.faces.new([B.bm.verts.new(p0), B.bm.verts.new(p1), B.bm.verts.new(p2)])
    g = B.bm.faces.new([B.bm.verts.new(p2), B.bm.verts.new(p1), B.bm.verts.new(p0)])
    B.tag([f], cf, mi); B.tag([g], cb, mi)


def hang(B, rnd, top, length, r, col, segs=5, swing=(0.0, 0.0), mi=0):
    """a cable hanging from top (a slight curl + swing), free end; returns the end point"""
    top = V(top)
    pts = [top]
    sx, sy = swing
    for k in range(1, segs + 1):
        t = k / segs
        pts.append(top + Vector((sx * t * t + math.sin(t * 3.0 + rnd.uniform(0, 1)) * 0.6, sy * t * t, -length * t)))
    for k in range(segs):
        tube(B, pts[k], pts[k + 1], r, 4, col, mi)
    return pts[-1]


def drape(B, rnd, a, b, sag, r, col, segs=6, mi=0):
    """a cable slung from a to b, sagging by sag"""
    a, b = V(a), V(b)
    prev = a
    for k in range(1, segs + 1):
        t = k / segs
        p = a.lerp(b, t) + Vector((0, 0, -sag * 4 * t * (1 - t)))
        tube(B, prev, p, r, 4, col, mi)
        prev = p


def lerpv(a, b, t):
    return V(a).lerp(V(b), t)


SEAM = mixc(HULL, GUN_DK, 0.72)
RIVET = mixc(STEEL, HULL_LT, 0.35)
TORN_F, TORN_B = mixc(HULL, BURN, 0.55), GUN_DK


def shell_detail(B, rnd, model, seams=True, rivets=True, vents=0.10, windows=0.0, teeth=True, girders=0.45, cables=4,
                 tooth_ok=None, skip_bottom=True):
    """seams / rivets / vents / windows / torn teeth / girders / cables on the captured shell"""
    sh = B._shell
    P, lo, la, R, keep, NL, NA, thick = sh["P"], sh["lo"], sh["la"], sh["R"], sh["keep"], sh["nlon"], sh["nlat"], sh["thick"]
    cells = [(i, j) for i in range(NL) for j in range(NA) if keep(i, j)]
    cs = set(cells)
    dlo, dla = lo(1) - lo(0), la(1) - la(0)
    def quad_ll(lo0, la0, lo1, la1, r, col):
        B.quad([P(lo0, la0, r), P(lo1, la0, r), P(lo1, la1, r), P(lo0, la1, r)], col, 0)
    for (i, j) in cells:
        if seams:
            if j > 0:
                quad_ll(lo(i), la(j) - 0.18, lo(i + 1), la(j) + 0.18, R + 0.18, SEAM)
            if i % 2 == 0:
                quad_ll(lo(i) - 0.16, la(j), lo(i) + 0.16, la(j + 1), R + 0.18, SEAM)
        if rivets:
            for (fa, fb) in ((0.08, 0.1),):
                a0, b0 = lo(i) + dlo * fa, la(j) + dla * fb
                quad_ll(a0 - 0.22, b0 - 0.22, a0 + 0.22, b0 + 0.22, R + 0.3, RIVET)
        if vents and j >= 1 and rnd.random() < vents:
            a0, a1 = lo(i) + dlo * 0.25, lo(i) + dlo * 0.75
            b0 = la(j) + dla * 0.35
            quad_ll(a0 - 0.3, b0 - 0.3, a1 + 0.3, b0 + dla * 0.32 + 0.3, R + 0.2, GUN)
            for k in range(4):
                bb = b0 + dla * 0.08 * k
                quad_ll(a0, bb, a1, bb + dla * 0.045, R + 0.32, WIN)
        if windows and j in (1, 2) and rnd.random() < windows:
            a0, a1 = lo(i) + dlo * 0.2, lo(i) + dlo * 0.8
            b0, b1 = la(j) + dla * 0.3, la(j) + dla * 0.7
            quad_ll(a0 - 0.35, b0 - 0.35, a1 + 0.35, b1 + 0.35, R + 0.22, GOLD_DK)
            quad_ll(a0, b0, a1, b1, R + 0.34, WIN if rnd.random() < 0.8 else mixc(GLASS_DK, WIN, 0.5))
    # torn teeth along every edge with no neighbour
    if teeth:
        for (i, j) in cells:
            for (n, side) in (((i, j + 1), "top"), ((i, j - 1), "bot"), ((i + 1, j), "right"), ((i - 1, j), "left")):
                if n in cs:
                    continue
                if side == "bot" and (j == 0 and skip_bottom):
                    continue
                for k in range(1):   # (one tooth per torn cell edge: the 64 KB budget)
                    if rnd.random() < 0.2:
                        continue
                    t0, t1 = rnd.uniform(0.0, 0.15), rnd.uniform(0.85, 1.0)
                    tm = (t0 + t1) / 2 + rnd.uniform(-0.15, 0.15)
                    L = rnd.uniform(1.8, 5.0)
                    rr = R + rnd.uniform(-1.0, 2.8)
                    if tooth_ok:
                        L, rr = tooth_ok(i, j, side, L, rr)
                    if L <= 0.05:
                        continue
                    if side in ("top", "bot"):
                        lv = la(j + 1) if side == "top" else la(j)
                        d = L if side == "top" else -L
                        a, b = P(lo(i) + dlo * t0, lv, R), P(lo(i) + dlo * t1, lv, R)
                        c = P(lo(i) + dlo * tm, lv + d, rr)
                    else:
                        lv = lo(i + 1) if side == "right" else lo(i)
                        d = L if side == "right" else -L
                        a, b = P(lv, la(j) + dla * t0, R), P(lv, la(j) + dla * t1, R)
                        c = P(lv + d, la(j) + dla * tm, rr)
                    tri2(B, a, b, c, TORN_F if rnd.random() < 0.7 else RUST, TORN_B)
    # bent girders out of the top break
    tops = [(i, j) for (i, j) in cells if (i, j + 1) not in cs]
    for (i, j) in tops:
        if rnd.random() < girders:
            m = lo(i) + dlo * rnd.uniform(0.3, 0.7)
            a = P(m, la(j + 1) - dla * 0.6, R - thick - 1.4)
            b = P(m, la(j + 1) + rnd.uniform(2.0, 5.0), R - thick - 1.0 + rnd.uniform(-2, 2))
            c = b + (b - a).normalized() * rnd.uniform(4, 8) + Vector((rnd.uniform(-3, 3), rnd.uniform(-3, 3), rnd.uniform(-5, 1)))
            ibeam(B, a, b, 2.6, 3.2, GUN)
            ax_, u_, v_ = basis(c - b)
            obox(B, (b + c) / 2, ax_, u_, v_, (c - b).length / 2, 1.1, 1.4, mixc(GUN, RUST, 0.4))   # the bent-off stub
    # dangling cables off the top break
    for k in range(min(cables, len(tops))):
        (i, j) = tops[rnd.randrange(len(tops))]
        p = P(lo(i) + dlo * rnd.uniform(0.2, 0.8), la(j + 1), R - thick * 0.5)
        L = rnd.uniform(8, 22)
        e = hang(B, rnd, p, L, rnd.uniform(0.35, 0.6), GUN_DK if k % 3 else RUST, segs=4, swing=(rnd.uniform(-3, 3), rnd.uniform(-4, -1)))
        if k == 0:
            fx(model, "spark", e)


# ---- the per-model additions (called by the patched finish, before the bake) -------------------------------------
def d_hull(B):
    rnd = random.Random(SEED5 + 1)
    shell_detail(B, rnd, "lib_aerie_hull_ci4", rivets=False, vents=0.12, windows=0.0, girders=0.5, cables=3)
    sh = B._shell
    P, lo, la, R = sh["P"], sh["lo"], sh["la"], sh["R"]
    # inner ribs visible behind the torn top: frames on the inner face every 4th seam
    for i in range(1, sh["nlon"], 4):
        js = [j for j in range(sh["nlat"]) if sh["keep"](i, j)]
        if len(js) < 2:
            continue
        a, b = P(lo(i), la(js[0]) + 2, R - sh["thick"] - 1.2), P(lo(i), la(js[-1] + 1) - 1, R - sh["thick"] - 1.2)
        ax_, u_, v_ = basis(b - a)
        obox(B, (a + b) / 2, ax_, u_, v_, (b - a).length / 2, 1.2, 1.2, GUN_DK)
    # a light port still faintly lit, low on the face
    p = P(lo(6) + 2, la(3) + 4, R + 0.5)   # (row 1 lies under the sand)
    B.box((p.x, p.y, p.z), (3.0, 0.6, 1.6), LIT, 0)
    fx("lib_aerie_hull_ci4", "flicker", p)
    # sand piled against the foot and drifted into the lowest panels
    for k in range(3):
        sand_mound(B, 0, rnd, -100 + k * 95 + rnd.uniform(-8, 8), -18 + rnd.uniform(-6, 6), rnd.uniform(18, 30), rnd.uniform(10, 16), rnd.uniform(6, 11), SAND_LT if k % 2 else SAND)


def d_breach(B):
    rnd = random.Random(SEED5 + 6)
    def tooth_ok(i, j, side, L, rr):
        # round the walk-in hole (cells 3..8, rows 0..4): short, bent OUT (never into the clear opening)
        if 3 <= i <= 8 and j <= 4:
            return min(L, 0.35 if side == "bot" else 0.7), max(rr, 120.0 + 1.5)
        return L, rr
    shell_detail(B, rnd, "lib_aerie_breach_ci4", rivets=False, vents=0.10, windows=0.15, girders=0.3, cables=0, tooth_ok=tooth_ok)
    sh = B._shell
    P, lo, la, R = sh["P"], sh["lo"], sh["la"], sh["R"]
    # cables over the hole: high on the wall, ends above z 31 or beside the opening (|x| > 14)
    for k, (fl, L) in enumerate(((-0.2, 6), (0.3, 4), (0.75, 7))):
        i = 4 + int(fl * 4 + 1)
        p = P(lo(i) + 1.5, la(5) + 2, R - 1)
        e = hang(B, rnd, p, min(L, max(0.0, p.z - 33)), 0.45, GUN_DK if k else RUST, segs=4)
        if k == 1:
            fx("lib_aerie_breach_ci4", "spark", e)
    # the passage: frames, roof beams, a floor grating, cable trays, emergency lights (x -21.5..21.5, y 6..46)
    for y in (12.0, 24.0, 36.0):
        B.box((-21.6, y, 22), (1.6, 2.2, 42), GUN, 0); B.box((21.6, y, 22), (1.6, 2.2, 42), GUN, 0)
        B.box((0, y, 42.2), (43, 2.2, 1.6), GUN, 0)
    for k in range(6):
        B.quad([(-15, 9 + k * 6.0, 1.04), (15, 9 + k * 6.0, 1.04), (15, 9.6 + k * 6.0, 1.04), (-15, 9.6 + k * 6.0, 1.04)], STEEL, 0)   # the grating bars
    B.quad([(-15, 7, 1.05), (-14, 7, 1.05), (-14, 45, 1.05), (-15, 45, 1.05)], GOLD_DK, 0); B.quad([(14, 7, 1.05), (15, 7, 1.05), (15, 45, 1.05), (14, 45, 1.05)], GOLD_DK, 0)
    for s in (-1, 1):
        B.box((s * 21.0, 26, 34.5), (1.4, 38, 1.0), GUN_DK, 0)           # cable trays
        for k in range(2):
            drape(B, rnd, (s * 20.6, 10 + k * 16, 34.0), (s * 20.6, 22 + k * 16, 34.0), 1.6, 0.3, RUST if k == 1 else GUN_DK, segs=3)
    for k, y in enumerate((16.0, 28.0, 40.0)):   # (dim: bright strips bloomed the whole passage into a white haze)
        B.box((0, y, 41.2), (6.0, 1.2, 0.4), LIT_DIM, 0)
        if k == 1:
            fx("lib_aerie_breach_ci4", "flicker", (0, y, 41.0))
    for k in range(2):   # cables from the roof (ends at z >= 33)
        hang(B, rnd, (rnd.choice((-1, 1)) * rnd.uniform(4, 11), 14 + k * 16, 43.0), rnd.uniform(4, 8), 0.35, GUN_DK, segs=4)
    # the ramp: low debris (under 1.6 u, walkable), sand drift edges
    for k in range(7):
        x, y = rnd.uniform(-28, 28), rnd.uniform(-34, -8)
        if abs(x) < 6 and y > -20:
            continue
        B.box((x, y, 0.7), (rnd.uniform(1.5, 4), rnd.uniform(1, 3), rnd.uniform(0.4, 1.2)), GUN if k % 2 else mixc(HULL, BURN, 0.5), 0, rot=rnd.uniform(0, 3))
    sand_mound(B, 0, rnd, -30, -4, 12, 8, 6, SAND); sand_mound(B, 0, rnd, 31, -6, 12, 8, 7, SAND_LT)


def ring_band(B, R, cz, a_deg0, a_deg1, rw, rh, scale, col, sides=8, segs=1, caps=True):
    rings = []
    for k in range(segs + 1):
        a = math.radians(a_deg0 + (a_deg1 - a_deg0) * k / segs)
        cx, cz2 = R * math.cos(a), cz + R * math.sin(a)
        ring = []
        for s in range(sides):
            t = 2 * math.pi * s / sides
            u, v = rw * scale * math.cos(t), rh * scale * math.sin(t)
            ring.append(B.bm.verts.new((cx + v * math.cos(a), u, cz2 + v * math.sin(a))))
        rings.append(ring)
    fs = []
    for k in range(segs):
        for s in range(sides):
            fs.append(B.bm.faces.new([rings[k][s], rings[k][(s + 1) % sides], rings[k + 1][(s + 1) % sides], rings[k + 1][s]]))
    # end caps (the collar's flat sides)
    for ring in ((rings[0], rings[-1]) if caps else ()):
        try:
            fs.append(B.bm.faces.new(ring if ring is rings[-1] else list(reversed(ring))))
        except ValueError:
            pass
    B.tag(fs, col, 0)
    for f in fs:
        f.smooth = False
    return fs


def d_ring(B):
    rnd = random.Random(SEED5 + 2)
    R, cz, a0, a1, NS, rw, rh = 150.0, -52.0, 16.0, 128.0, 28, 7.0, 10.0
    step = (a1 - a0) / NS
    for k in range(1, NS):
        a = a0 + step * k
        if k % 4 == 0:
            ring_band(B, R, cz, a - 1.0, a + 1.0, rw, rh, 1.14, GUN, segs=1)               # segment collars
        elif k % 2 == 0:
            ring_band(B, R, cz, a - 0.12, a + 0.12, rw, rh, 1.015, SEAM, segs=1, caps=False)   # seams
    for k in range(NS):
        a = math.radians(a0 + step * (k + 0.5))
        rad_ = Vector((math.cos(a), 0, math.sin(a)))
        tan = Vector((-math.sin(a), 0, math.cos(a)))
        cpt = Vector((R * math.cos(a), 0, cz + R * math.sin(a)))
        if k % 2 == 1:    # radial fins on the outside, alternating sides
            for s in ((-1,) if k % 4 == 1 else (1,)):
                obox(B, cpt + rad_ * (rh + 4.0) + Vector((0, s * 4.2, 0)), rad_, tan, Vector((0, 1, 0)), 4.5, 2.4, 0.45, GOLD_DK if k % 4 == 1 else PEARL)
        if k % 3 == 0:    # dead light ports on the inner side
            p = cpt - rad_ * (rh + 0.3)
            obox(B, p, rad_, tan, Vector((0, 1, 0)), 0.4, 1.6, 2.6, LIT_DIM if k != 9 else LIT)
            if k == 9:
                fx("lib_aerie_ring_ci4", "flicker", p)
        for s in ():  # (rivets dropped: the 64 KB budget)
            for t in (0.5,):
                aa = math.radians(a0 + step * (k + t))
                p = Vector((R * math.cos(aa), s * (rw + 0.15), cz + R * math.sin(aa)))
                B.box((p.x, p.y, p.z), (0.7, 0.3, 0.7), RIVET, 0)
    # teeth round the sheared end + a torn cable bundle
    a = math.radians(a1)
    c = Vector((R * math.cos(a), 0, cz + R * math.sin(a)))
    tan = Vector((-math.sin(a), 0, math.cos(a)))
    for s in range(8):
        t0, t1 = 2 * math.pi * s / 8, 2 * math.pi * (s + 1) / 8
        def rp(t, k=1.0):
            return c + Vector((math.cos(a) * rh * math.sin(t) * k, rw * math.cos(t) * k, math.sin(a) * rh * math.sin(t) * k))
        tip = (rp(t0) + rp(t1)) / 2 + tan * rnd.uniform(1.5, 5.0) + Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1)))
        tri2(B, rp(t0), rp(t1), tip, TORN_F, TORN_B)
    for k in range(5):
        p = c + Vector((rnd.uniform(-4, 4), rnd.uniform(-4, 4), rnd.uniform(-3, 2)))
        e = hang(B, rnd, p, rnd.uniform(10, 30), rnd.uniform(0.4, 0.8), (GUN_DK, RUST, GOLD_DK)[k % 3], segs=4, swing=(rnd.uniform(-4, 4), rnd.uniform(-4, 4)))
        if k == 2:
            fx("lib_aerie_ring_ci4", "spark", e)
    for k in range(3):
        sand_mound(B, 0, rnd, R * math.cos(math.radians(a0)) + rnd.uniform(-30, 30), rnd.uniform(-25, 25), rnd.uniform(10, 18), rnd.uniform(8, 14), rnd.uniform(4, 8), SAND_LT)


def d_dais(B):
    rnd = random.Random(SEED5 + 3)
    # bolts round the step, cracks across it
    for k in range(24):
        a = 2 * math.pi * k / 24
        B.box((34.0 * math.cos(a), 34.0 * math.sin(a), 3.05), (0.9, 0.9, 0.25), RIVET, 0)
    for k in range(5):
        a = rnd.uniform(0, 2 * math.pi)
        r0 = rnd.uniform(14, 22)
        p0 = Vector((r0 * math.cos(a), r0 * math.sin(a), 5.62))
        for s in range(3):
            a += rnd.uniform(-0.25, 0.25)
            p1 = p0 + Vector((math.cos(a), math.sin(a), 0)) * rnd.uniform(3, 5)
            d = (p1 - p0).normalized()
            n = Vector((-d.y, d.x, 0)) * 0.22
            B.quad([p0 - n, p1 - n * 0.4, p1 + n * 0.4, p0 + n], BURN, 0)
            p0 = p1
    # broken tube glass across the dais top and the sand
    for k in range(34):
        r0, a = rnd.uniform(4, 40), rnd.uniform(0, 2 * math.pi)
        x, y = r0 * math.cos(a), r0 * math.sin(a)
        z = 5.65 if r0 < 31 else (3.05 if r0 < 36 else 0.2)
        s = rnd.uniform(0.8, 2.6)
        b = rnd.uniform(0, 6.28)
        pts = [(x + s * math.cos(b + q * 2.1 + rnd.uniform(-0.4, 0.4)), y + s * math.sin(b + q * 2.1 + rnd.uniform(-0.4, 0.4)), z + rnd.uniform(0, 0.3)) for q in range(3)]
        tri2(B, pts[0], pts[1], pts[2], GLASS if k % 3 else LIT_DIM, GLASS_DK)
    # a curved glass fragment lying on the dais (a 70 degree piece of the tube wall)
    seg, h, r = 6, 11.0, 10.0
    cx, cy, rot = -3.0, -16.0, 0.4
    vs = []
    for k in range(seg + 1):
        t = math.radians(-35 + 70 * k / seg)
        row = []
        for zz in (0.0, h):
            lx, ly = r * math.cos(t) - r, r * math.sin(t)
            # lying on its side: the tube's axis along x, bowl up
            px_, py_, pz_ = zz, ly, 5.7 + 1.5 + lx * 0.6
            row.append(Vector((cx + px_ * math.cos(rot) - py_ * math.sin(rot), cy + px_ * math.sin(rot) + py_ * math.cos(rot), pz_ + 1.2)))
        vs.append(row)
    for k in range(seg):
        a_, b_, c_, d_ = vs[k][0], vs[k + 1][0], vs[k + 1][1], vs[k][1]
        tri2(B, a_, b_, c_, GLASS, GLASS_DK); tri2(B, a_, c_, d_, GLASS, GLASS_DK)
    # conduits from the tube bases over the step into the sand
    for x in (-15.0, 15.0):
        for k in range(2):
            a = math.radians(200 + k * 50 if x < 0 else -20 - k * 50)
            p0 = Vector((x + 10.6 * math.cos(a), 10.6 * math.sin(a), 7.0))
            p1 = Vector((x + 19 * math.cos(a), 19 * math.sin(a), 6.0))
            p2 = Vector((x + 33 * math.cos(a), 33 * math.sin(a), 3.4))
            p3 = Vector((x + 44 * math.cos(a), 44 * math.sin(a), -0.5))
            for (u, v) in ((p0, p1), (p1, p2), (p2, p3)):
                tube(B, u, v, 0.9, 6, GUN_DK if k else RUST)
    # the dais control stub (front), its screen still lit
    B.box((0, -29.5, 7.0), (8, 3, 4), GUN, 0, rot=0.0)
    B.box((0, -30.9, 7.8), (6, 0.4, 2.2), LIT, 0)
    fx("lib_aerie_dais_ci4", "flicker", (0, -31.2, 7.8))
    for k in range(4):
        sand_mound(B, 0, rnd, rnd.uniform(-40, 40), rnd.uniform(18, 34), rnd.uniform(8, 14), rnd.uniform(6, 10), rnd.uniform(3, 6), SAND)


def d_debris(B):
    rnd = random.Random(SEED5 + 4)
    # the snapped girder: I-beam halves with cross braces
    ibeam(B, (-14, -22, 1.6), (-2, -22, 3.0), 3.0, 3.6, GUN)
    ibeam(B, (-2, -22, 3.0), (20, -22, 17.0), 3.0, 3.6, GUN)
    for k in range(4):
        p = lerpv((-2, -22, 3.0), (20, -22, 17.0), 0.15 + 0.22 * k)
        ibeam(B, p + Vector((0, -2.5, 0)), p + Vector((3, 2.5, -2.5)), 1.2, 1.4, GUN_DK)
    e = hang(B, rnd, (20, -22, 17.5), 9, 0.4, RUST, segs=4, swing=(2, -1))
    fx("lib_aerie_debris_ci4", "spark", e)
    # the engine pod: fins, nozzle rings, intake grille
    for k in range(4):
        a = k * math.pi / 2 + 0.3
        obox(B, (48 + 6 * math.cos(a), 16 + 3 * math.sin(a), 8 + 9 * math.sin(a)), (0.25, 0.97, 0), (math.cos(a), 0, math.sin(a)), (0, 0, 1), 6, 4.5, 0.4, GOLD_DK if k % 2 else GUN_DK)
    for k in range(3):
        B.cyl((40 - k * 1.6, 24 + k * 1.6, 2.6), 9.4 - k * 1.1, 9.4 - k * 1.1, 0.6, 12, GUN_DK if k % 2 else STEEL, 0, rot=(math.pi / 2 - 0.25, 0.9), cap=False)
    # bolts, rods, cable tangle, glass
    for k in range(14):
        x, y = rnd.uniform(-52, 52), rnd.uniform(-30, 30)
        B.box((x, y, 0.4), (0.9, 0.9, 0.8), RIVET, 0, rot=rnd.uniform(0, 3))
    for k in range(5):
        a = Vector((rnd.uniform(-50, 50), rnd.uniform(-30, 30), 0.6))
        b = a + Vector((rnd.uniform(-12, 12), rnd.uniform(-8, 8), rnd.uniform(0, 5)))
        tube(B, a, b, 0.7, 5, STEEL if k % 2 else RUST)
    for k in range(3):
        drape(B, rnd, (rnd.uniform(-40, 0), rnd.uniform(-20, 20), 0.6), (rnd.uniform(0, 40), rnd.uniform(-20, 20), 0.6), -1.0, 0.35, GUN_DK, segs=5)
    for k in range(8):
        x, y, s = rnd.uniform(-45, 45), rnd.uniform(-25, 25), rnd.uniform(0.8, 2.0)
        tri2(B, (x, y, 0.25), (x + s, y + 0.4, 0.3), (x + 0.3, y + s, 0.28), GLASS, GLASS_DK)


def d_console(B):
    rnd = random.Random(SEED5 + 5)
    # the screen cracked: dark lines across the lit panel
    for k in range(4):
        x0, y0 = rnd.uniform(-5, 5), rnd.uniform(-5.2, -0.8)
        x1, y1 = x0 + rnd.uniform(-5, 5), y0 + rnd.uniform(-2, 2)
        x1, y1 = max(-6.3, min(6.3, x1)), max(-5.6, min(-0.4, y1))
        B.quad([(x0, y0 - 0.12, 8.58), (x1, y1 - 0.12, 8.58), (x1, y1 + 0.12, 8.58), (x0, y0 + 0.12, 8.58)], WIN, 0)
    fx("lib_aerie_console_ci4", "flicker", (0, -3.0, 8.6))
    # key rows on the deck
    for r in range(3):
        for k in range(9):
            B.box((-8.0 + k * 2.0, 3.2 + r * 1.3, 7.45 + r * 0.05), (1.4, 0.9, 0.35), STEEL if (k + r) % 4 else GOLD_DK, 0)
    # side vents, a torn side panel, the cable bundle out of the back into the sand
    for s in (-1, 1):
        for k in range(5):
            B.box((s * 10.05, 1 + k * 1.4, 3.5), (0.2, 0.8, 4.0), WIN, 0)
    tri2(B, (-10.1, -2, 6.5), (-10.1, 4, 6.8), (-13.5, 1.5, 8.5), TORN_F, TORN_B)
    for k in range(4):
        a = Vector((rnd.uniform(-6, 6), 7.2, 3 + k * 0.8))
        b = Vector((a.x + rnd.uniform(-6, 6), 15 + k * 2, 0.3))
        drape(B, rnd, a, b, -1.0, 0.45, (GUN_DK, RUST, GOLD_DK, GUN)[k], segs=4)
        if k == 1:
            fx("lib_aerie_console_ci4", "spark", b)
    B.box((-12, -6, 0.6), (5, 3.5, 1.2), mixc(PEARL, BURN, 0.4), 0, rot=0.8)


DETAIL = {"lib_aerie_hull_ci4": d_hull, "lib_aerie_breach_ci4": d_breach, "lib_aerie_ring_ci4": d_ring,
          "lib_aerie_dais_ci4": d_dais, "lib_aerie_debris_ci4": d_debris, "lib_aerie_console_ci4": d_console}
# weathering per model: (subdivide plates longer than, soot, rust, wear)
WEATHER = {"lib_aerie_hull_ci4": (19.0, 0.85, 0.55, 1.0),   # (the library budget: <= 1500 triangles a model) "lib_aerie_breach_ci4": (11.0, 0.8, 0.5, 1.0), "lib_aerie_ring_ci4": (0.0, 0.7, 0.45, 1.0),
           "lib_aerie_dais_ci4": (8.0, 0.55, 0.35, 1.0), "lib_aerie_debris_ci4": (9.0, 0.9, 0.6, 1.0), "lib_aerie_console_ci4": (0.0, 0.45, 0.3, 1.0),
           "lib_aerie_crater_ci5": (0.0, 0.0, 0.0, 1.0), "lib_aerie_scatter_ci5": (0.0, 0.8, 0.5, 1.0), "lib_aerie_crates_ci5": (8.0, 0.4, 0.35, 1.0),
           "lib_aerie_shards_ci5": (0.0, 0.3, 0.2, 1.0)}


def near(c, ref, tol=0.06):
    return all(abs(c[k] - ref[k]) < tol for k in range(3))


def is_sand(c):
    return near(c, SAND, 0.04) or near(c, SAND_LT, 0.04) or near(c, SAND_DK, 0.04)


def is_lit(c):
    return near(c, LIT, 0.04) or near(c, LIT_DIM, 0.04)


def is_glass(c):
    return near(c, GLASS, 0.04) or near(c, GLASS_DK, 0.04)


def smoothstep(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


_finish4 = Builder.finish


MODE = {"m": "base"}   # the six are built twice: "base" (CPLUS-INTRO-4's shape, weathered) and "det" (the detail alone)


def finish5(self, name, ao=0.45, top=0.25, sun=(0.35, -0.45, 0.82), bounce=0.0):
    bm = self.bm
    zr = None
    if name in DETAIL:
        if MODE["m"] == "det":
            # the companion model (each library model stays < 64 KB packed): the detail geometry only, baked with the
            # base model's height range so the two shade as one
            zs0 = [v.co.z for v in bm.verts]
            zr = (min(zs0), max(zs0))
            old = list(bm.faces)
            DETAIL[name](self)
            bmesh.ops.delete(bm, geom=old, context="FACES_ONLY")
            bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
            name = DET_NAME(name)
    sub, sootK, rustK, wearK = WEATHER.get(name, WEATHER.get(name.replace("_det_ci5", "_ci4"), (0.0, 0.0, 0.0, 0.0)))
    if MODE["m"] == "det":
        sub = 0.0
    # subdivide long edges of metal plates (a colour id layer carries the face colours over the split)
    if sub > 0:
        # (colours read BEFORE the layer is added: adding a layer re-creates the face wrappers, and the dict lookups by
        # face then all missed - every face went white, the breach passage's black walls included)
        table, ids = [], []
        shell_ids = set()
        shellf0 = getattr(self, "_shell", {}).get("faces", set())
        for n_, f in enumerate(bm.faces):
            c = self.facecol.get(f, (1, 1, 1, 1))
            if c not in table:
                table.append(c)
            ids.append(table.index(c))
            if f in shellf0:
                shell_ids.add(n_)
        lay = bm.faces.layers.int.get("cid") or bm.faces.layers.int.new("cid")
        lay2 = bm.faces.layers.int.get("shl") or bm.faces.layers.int.new("shl")
        for n_, f in enumerate(bm.faces):
            f[lay] = ids[n_]
            f[lay2] = 1 if n_ in shell_ids else 0
        for _ in range(1):   # (one pass: two took the hull to 10k triangles)
            # only the curved shell plates (subdividing the boxes' faces flipped / dropped the breach passage walls)
            edges = [e for e in bm.edges if e.calc_length() > sub and len(e.link_faces) > 0 and all(f[lay2] == 1 for f in e.link_faces)]
            if not edges:
                break
            bmesh.ops.subdivide_edges(bm, edges=edges, cuts=1, use_grid_fill=True)
            self.facecol = {f: table[f[lay]] for f in bm.faces}
    bm.normal_update()
    zs = [v.co.z for v in bm.verts]
    z0, z1 = zr if zr else (min(zs), max(zs))
    span = max(1e-3, z1 - z0)
    sv = Vector(sun).normalized()
    crev = {}
    for v in bm.verts:
        acc, n = 0.0, 0
        for e in v.link_edges:
            d = e.other_vert(v).co - v.co
            if d.length > 1e-6:
                acc += max(0.0, d.normalized().dot(v.normal)); n += 1
        crev[v] = (acc / n) if n else 0.0
    soot = mixc(BURN, (0.08, 0.07, 0.07, 1), 0.5)
    for f in bm.faces:
        base = self.facecol.get(f, (1, 1, 1, 1))
        lit, sand, glass = is_lit(base), is_sand(base), is_glass(base)
        for l in f.loops:
            v = l.vert
            co = v.co
            if lit:   # glowing parts: unshaded, a touch over-bright
                c = [min(1.0, base[k] * 1.25) for k in range(3)]
                l[self.col] = (c[0], c[1], c[2], base[3])
                continue
            h = max(0.0, min(1.0, (co.z - z0) / span))   # (detail parts may stand above the base's range)
            occ = 1.0 - ao * (1.0 - h) ** 1.6
            occ *= 1.0 - 0.35 * crev[v]
            nrm = f.normal if f.smooth is False else v.normal
            light = 0.62 + top * max(0.0, nrm.z) + 0.28 * max(0.0, nrm.dot(sv)) + bounce
            c = [base[k] for k in range(3)]
            if sand:
                rip = noise.noise(Vector((co.x * 0.16, co.y * 0.05, 3.3))) * 0.06
                c = [x * (1.0 + rip) for x in c]
            elif not glass:
                # (dark parts - the passage's black interior, window glass - only take a share of the rust / dust, so
                # they stay dark: the first pass lit the breach's passage up like an open hole)
                lum = 0.3 * base[0] + 0.59 * base[1] + 0.11 * base[2]
                dk = smoothstep(0.16, 0.36, lum)   # (sRGB-ish values: WIN / GUN_DK -> 0, GUN half, the white hull 1)
                n1 = noise.noise(Vector((co.x * 0.035, co.y * 0.035, co.z * 0.05 + 11)))
                s = smoothstep(-0.05, -0.5, n1) * sootK
                c = [c[k] * (1 - s) + min(c[k], soot[k]) * s for k in range(3)]   # (soot only darkens)
                n2 = noise.noise(Vector((co.x * 0.11, co.y * 0.11, co.z * 0.014 + 5)))
                r = smoothstep(0.22, 0.55, n2) * rustK * (0.5 + 0.5 * (1 - h)) * dk
                c = [c[k] * (1 - r) + RUST[k] * r for k in range(3)]
                n3 = noise.noise(Vector((co.x * 0.4, co.y * 0.4, co.z * 0.4 + 2)))
                c = [x * (1.0 + 0.07 * n3 * wearK) for x in c]
                if co.z < 9:
                    k_ = (9 - co.z) / 9 * 0.35 * dk
                    c = [c[k] * (1 - k_) + SAND_DK[k] * k_ for k in range(3)]
            c = [max(0.0, min(1.0, c[k] * occ * light)) for k in range(3)]
            l[self.col] = (c[0], c[1], c[2], base[3])
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(obj)
    for m in self.mats: me.materials.append(m)
    if not self.mats: me.materials.append(material(name + "_vc"))
    return obj


Builder.finish = finish5


def DET_NAME(name):
    return name.replace("_ci4", "_det_ci5")


# ---- the new set dressing --------------------------------------------------------------------------------------
@model
def lib_aerie_crater_ci5():
    """THE IMPACT TRENCH: a long scorched scar (~180 x 70 u) - a flat burnt floor with fused-glass patches, ringed by
    low sand berms (<= 6 u: walkable over, no collision). Long axis = x; the Aerie ploughed in from -x."""
    B = Builder(); vc(B, "crater")
    rnd = random.Random(SEED5 + 11)
    RX, RY, NS, NR = 92.0, 34.0, 32, 6
    def pt(a, t, z):
        w = 1.0 + 0.08 * math.sin(a * 3 + 1.3) + 0.05 * math.sin(a * 7)
        squeeze = 0.75 if math.cos(a) < 0 else 1.0       # narrower where it started (-x)
        return Vector((RX * t * w * math.cos(a), RY * t * w * math.sin(a) * squeeze, z))
    rings = []
    for r in range(NR + 1):
        t = r / NR
        ring = []
        for s in range(NS):
            a = 2 * math.pi * s / NS
            z = 0.12 + (0.0 if t < 0.8 else (t - 0.8) / 0.2 * rnd.uniform(0.5, 1.2))
            ring.append(B.bm.verts.new(pt(a, max(t, 0.02), z)))
        rings.append(ring)
    for r in range(NR):
        t = (r + 0.5) / NR
        soot5 = mixc(BURN, (0.07, 0.06, 0.06, 1), 0.4)
        col = mixc(soot5, SAND_DK, smoothstep(0.25, 1.0, t))
        fs = []
        for s in range(NS):
            f = B.bm.faces.new([rings[r][s], rings[r][(s + 1) % NS], rings[r + 1][(s + 1) % NS], rings[r + 1][s]])
            fs.append(f)
        B.tag(fs, col, 0)
    # the berms: noisy sand mounds round the rim, heavier at the far (+x) end where the hull stopped
    for s in range(9):   # (the library budget: <= 1500 triangles)
        a = 2 * math.pi * s / 9 + rnd.uniform(-0.15, 0.15)
        p = pt(a, 1.08, 0)
        hgt = rnd.uniform(2.5, 4.0) + (2.0 if math.cos(a) > 0.5 else 0.0)
        sand_mound(B, 0, rnd, p.x, p.y, rnd.uniform(20, 30), rnd.uniform(9, 13), hgt, SAND_LT if s % 3 else SAND)
    # fused glass patches and furrow streaks on the floor
    for k in range(9):
        x, y = rnd.uniform(-70, 70), rnd.uniform(-20, 20)
        r0 = rnd.uniform(3, 7)
        ring = [B.bm.verts.new((x + r0 * math.cos(2 * math.pi * q / 7) * rnd.uniform(0.7, 1.2), y + r0 * 0.6 * math.sin(2 * math.pi * q / 7), 0.22)) for q in range(7)]
        f = B.bm.faces.new(ring)
        B.tag([f], mixc(GLASS_DK, BURN, 0.55), 0)
    for k in range(7):
        y = rnd.uniform(-22, 22)
        B.quad([(-80, y - 0.6, 0.18), (70, y + rnd.uniform(-4, 4) - 0.6, 0.18), (70, y + 0.6, 0.18), (-80, y + 0.6, 0.18)], mixc(BURN, (0, 0, 0, 1), 0.3), 0)
    for k in range(10):   # burnt fragments in the trench
        B.box((rnd.uniform(-75, 75), rnd.uniform(-22, 22), 0.5), (rnd.uniform(1.5, 4), rnd.uniform(1, 3), 0.8), GUN if k % 2 else RUST, 0, rot=rnd.uniform(0, 3))
    B.finish("lib_aerie_crater_ci5", ao=0.25, top=0.2)


@model
def lib_aerie_scatter_ci5():
    """a small debris scatter (~44 x 30 u, low): plate shards, a pipe, rods, an I-beam stub, bolts, glass, a cable"""
    B = Builder(); vc(B, "scatter")
    rnd = random.Random(SEED5 + 12)
    for k in range(5):
        c = Vector((rnd.uniform(-18, 18), rnd.uniform(-12, 12), 1.2))
        a = rnd.uniform(0, 6.28)
        ax = Vector((math.cos(a), math.sin(a), rnd.uniform(-0.25, 0.25))).normalized()
        ay = Vector((-math.sin(a), math.cos(a), rnd.uniform(-0.3, 0.3))).normalized()
        az = ax.cross(ay).normalized()
        obox(B, c, ax, ay, az, rnd.uniform(3, 7), rnd.uniform(2, 4), 0.5, (HULL, mixc(HULL, BURN, 0.6), PEARL, GUN)[k % 4])
    tube(B, (-14, 8, 1.3), (6, 13, 2.2), 1.3, 8, STEEL)
    tube(B, (6, 13, 2.2), (9, 14, 2.6), 1.6, 8, GOLD_DK)
    ibeam(B, (8, -8, 1.0), (19, -3, 4.5), 2.2, 2.6, GUN)
    for k in range(4):
        a = Vector((rnd.uniform(-20, 20), rnd.uniform(-14, 14), 0.5))
        tube(B, a, a + Vector((rnd.uniform(-8, 8), rnd.uniform(-6, 6), rnd.uniform(0, 3))), 0.45, 5, RUST if k % 2 else STEEL)
    for k in range(10):
        B.box((rnd.uniform(-20, 20), rnd.uniform(-14, 14), 0.35), (0.8, 0.8, 0.7), RIVET, 0, rot=rnd.uniform(0, 3))
    for k in range(6):
        x, y, s = rnd.uniform(-18, 18), rnd.uniform(-12, 12), rnd.uniform(0.8, 1.8)
        tri2(B, (x, y, 0.25), (x + s, y + 0.3, 0.3), (x + 0.2, y + s, 0.28), GLASS, GLASS_DK)
    drape(B, rnd, (-18, -10, 0.6), (4, -12, 0.6), -1.2, 0.35, GUN_DK, segs=5)
    for k in range(3):
        sand_mound(B, 0, rnd, rnd.uniform(-18, 18), rnd.uniform(-12, 12), rnd.uniform(6, 10), rnd.uniform(4, 7), rnd.uniform(1.5, 3), SAND_LT if k % 2 else SAND)
    B.finish("lib_aerie_scatter_ci5", ao=0.35, top=0.24)


@model
def lib_aerie_crates_ci5():
    """three lab cargo crates thrown out of the hold, half buried (~40 x 26 u): bevelled shells, gold bands, stencil
    plates, one lid torn open (an empty foam bed)"""
    B = Builder(); vc(B, "crates")
    rnd = random.Random(SEED5 + 13)
    spots = [(-11, 2, 0.3, 0.0, 14, 10, 9), (9, -4, -0.5, 0.25, 12, 9, 8), (2, 10, 1.2, -0.35, 10, 8, 7)]
    for n, (x, y, rot, tilt, w, d, h) in enumerate(spots):
        ax = Vector((math.cos(rot), math.sin(rot), 0))
        ay = Vector((-math.sin(rot), math.cos(rot), 0))
        az = Vector((0, 0, 1))
        ay2 = (ay * math.cos(tilt) + az * math.sin(tilt)).normalized()
        az2 = ax.cross(ay2).normalized()
        c = Vector((x, y, h * 0.25))
        obox(B, c, ax, ay2, az2, w / 2, d / 2, h / 2, PEARL if n != 1 else HULL)
        for s in (-1, 1):   # gold bands round the ends
            obox(B, c + ax * (s * w * 0.36), ax, ay2, az2, 0.6, d / 2 + 0.15, h / 2 + 0.15, GOLD_DK)
        obox(B, c - ay2 * (d / 2 + 0.12), ax, ay2, az2, w * 0.18, 0.06, h * 0.18, WIN)      # the stencil plate
        obox(B, c - ay2 * (d / 2 + 0.16), ax, ay2, az2, w * 0.13, 0.06, h * 0.05, LIT_DIM if n == 0 else GOLD)
        if n == 2:   # the torn-open lid, propped against the crate
            obox(B, c + az2 * (h / 2 + 1.5) + ay2 * (d * 0.6), ax, (ay2 + az2).normalized(), (az2 - ay2).normalized(), w / 2, 0.4, d / 2, PEARL)
            obox(B, c + az2 * (h / 2 - 0.5), ax, ay2, az2, w / 2 - 0.8, d / 2 - 0.8, 0.4, mixc(GUN_DK, BURN, 0.5))
        sand_mound(B, 0, rnd, x + rnd.uniform(-2, 2), y + d * 0.4, w * 0.7, d * 0.6, h * 0.45, SAND_LT)
    sand_mound(B, 0, rnd, -2, -8, 16, 8, 3, SAND)
    B.finish("lib_aerie_crates_ci5", ao=0.35, top=0.24)


@model
def lib_aerie_shards_ci5():
    """tube glass and dais pieces flung across the sand (~50 x 36 u): curved glass wall fragments standing in the sand,
    a broken dais ring segment, glass grit"""
    B = Builder(); vc(B, "shards")
    rnd = random.Random(SEED5 + 14)
    for k in range(6):
        cx, cy = rnd.uniform(-20, 20), rnd.uniform(-14, 14)
        r, h = 10.0, rnd.uniform(5, 12)
        arc = math.radians(rnd.uniform(25, 55))
        a0 = rnd.uniform(0, 6.28)
        tiltv = rnd.uniform(-0.4, 0.4)
        seg = 4
        rows = []
        for q in range(seg + 1):
            a = a0 + arc * (q / seg - 0.5)
            hh = h * (0.6 + 0.4 * math.sin(q / seg * math.pi)) + rnd.uniform(-1, 1)
            base = Vector((cx + r * math.cos(a) - r * math.cos(a0), cy + r * math.sin(a) - r * math.sin(a0), -1.0))
            topp = base + Vector((math.cos(a0) * tiltv * hh, math.sin(a0) * tiltv * hh, hh))
            rows.append((base, topp))
        for q in range(seg):
            a_, b_, c_, d_ = rows[q][0], rows[q + 1][0], rows[q + 1][1], rows[q][1]
            tri2(B, a_, b_, c_, GLASS, GLASS_DK); tri2(B, a_, c_, d_, GLASS if k % 2 else mixc(GLASS, LIT_DIM, 0.4), GLASS_DK)
    # a broken dais ring segment (the gold-trimmed step edge) lying in the sand
    R0, segs = 34.0, 6
    for q in range(segs):
        a0, a1 = math.radians(-20 + 40 * q / segs), math.radians(-20 + 40 * (q + 1) / segs)
        for (rin, rout, z0, z1, col) in ((R0 - 5, R0, 0.0, 2.6, PEARL), (R0 - 0.4, R0 + 0.1, 2.0, 2.7, GOLD_DK)):
            p = [Vector((rr * math.cos(a) - R0 + 8, rr * math.sin(a) + 10, zz)) for (rr, a, zz) in
                 ((rin, a0, z1), (rout, a0, z1), (rout, a1, z1), (rin, a1, z1))]
            B.quad(p, col, 0)
            B.quad([Vector((rout * math.cos(a0) - R0 + 8, rout * math.sin(a0) + 10, z0)), Vector((rout * math.cos(a1) - R0 + 8, rout * math.sin(a1) + 10, z0)),
                    Vector((rout * math.cos(a1) - R0 + 8, rout * math.sin(a1) + 10, z1)), Vector((rout * math.cos(a0) - R0 + 8, rout * math.sin(a0) + 10, z1))], GUN, 0)
    for k in range(24):
        x, y, s = rnd.uniform(-24, 24), rnd.uniform(-17, 17), rnd.uniform(0.5, 1.6)
        tri2(B, (x, y, 0.22), (x + s, y + 0.3, 0.28), (x + 0.3, y + s, 0.25), GLASS if k % 3 else LIT_DIM, GLASS_DK)
    for k in range(3):
        sand_mound(B, 0, rnd, rnd.uniform(-20, 20), rnd.uniform(-14, 14), rnd.uniform(6, 10), rnd.uniform(4, 7), rnd.uniform(1.5, 3), SAND_LT)
    B.finish("lib_aerie_shards_ci5", ao=0.3, top=0.24)


# ---- run -----------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_cpintro5.py",
            "seed": [SEEDC4, SEED5], "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    for mode in (("base", "det") if name in DETAIL else ("base",)):
        MODE["m"] = mode
        FX.pop(name, None)
        reset()
        fn()
        nm = DET_NAME(name) if mode == "det" else name
        p, tris = export(nm)
        manifest["assets"][nm] = {"tris": tris, "bytes": os.path.getsize(p), "fx": FX.get(name, []) if mode == "det" else []}
MODE["m"] = "base"
with open(os.path.join(OUT, "library_cpintro5_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
