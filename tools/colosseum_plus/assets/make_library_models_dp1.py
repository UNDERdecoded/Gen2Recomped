# COLOSSEUM+ asset library (DP1, 2026-12-31; user: "Make underwater caves, ravines, etc to explore add intems to find, ... underwater
# whirlpools that have to be cleared to pass through, think of some more fitting things to add too"): ORIGINAL models for the deep
# places under the SALTWIND SEA (no disc data, no game art; every shape and texture generated here):
#   * lib_cave_mouth_sea_dp1   a cave mouth in reef rock, grown over with coral     * lib_split_lip_dp1   the torn edge of the ravine, a black gap
#   * lib_split_bridge_dp1     a natural bridge of rock over the ravine
#   * lib_clam_base_dp1 / lib_clam_lid_dp1 / lib_clam_pearl_dp1   a giant clam in parts: the game swings the lid (its origin = the hinge)
#   * lib_lock_chest_dp1 / lib_lock_chest_open_dp1   an iron-bound chest, shut and open
#   * lib_sea_tablet_dp1       a leaning tablet of old Orre writing   * lib_survey_marker_dp1   the researcher's lamp stake
#   * lib_drowned_house_a_dp1 / _b_dp1   houses of the drowned village   * lib_tide_hall_dp1   the village's hall, columns and a stair
#   * lib_tide_column_dp1      a standing column of the hall, 62 u, wave bands and a shell capital
#   * lib_tide_well_dp1        the round well of the square             * lib_diving_bell_dp1   a brass diving bell on its chain
#   * lib_sea_container_dp1    a rusted cargo container, doors open     * lib_hull_tunnel_dp1   the freighter's side, a hold to swim through
#   * lib_glow_tree_dp1        a branching plant of light               * lib_swim_hoop_dp1     a ring of floats for the timed swim
#   * lib_dive_board_dp1       the divers' record board
#   * lib_painting_whale_dp1 / _school_dp1 / _village_dp1   rock faces with old paintings (white, ochre, red, blue)
#   * lib_dive_camp_dp1        COBB's camp: a tarp, a stove, a drying line, crates      * lib_foot_trail_dp1   footprints in the sand
#   * lib_sea_crate_dp1 / lib_sea_crate_open_dp1   a sunken freight crate, sealed / pried open     * lib_dive_sign_dp1   the divers' signboard on a weighted post
# Helpers = make_library_models_uw1.py's (its helper part: mix, mats, stem, tex_coral, wood, boulder, barnacles, moved) and what that one
# takes from fos1 / rt1 (carve, add, tube, lathe, tex_rock, tex_blocks, preview). Fronts face -Y.
#   blender.exe -b --factory-startup --python make_library_models_dp1.py -- <outdir> [name,name,...]
import os, sys
_h4 = os.path.dirname(os.path.abspath(__file__))
_s4 = open(os.path.join(_h4, "make_library_models_uw1.py"), encoding="utf-8").read()
exec(_s4.split("@model\ndef lib_kelp_short_uw1")[0])
_RUN = _RUN.replace("make_library_models_uw1.py", "make_library_models_dp1.py").replace("library_uw1_manifest", "library_dp1_manifest")
MODELS.clear()
SEEDP = 12510
REEF = (hx("#7C8C8E"), hx("#56666C"), hx("#A2ACA0"))
STONE = (hx("#C2B592"), hx("#8C8468"), hx("#D6CCAC"))
CORALS = [hx("#E07A6A"), hx("#E8A54E"), hx("#C86AA8"), hx("#7FB7A6"), hx("#E6D3A0")]
GRIME = lambda z, lo=0.0, hi=30.0: 0.62 + 0.38 * max(0.0, min(1.0, (z - lo) / (hi - lo)))


def crust(B, V, n, mi, rnd, zmin=3.0, s=(1.6, 3.4), front=False):
    """tufts of coral knobs growing on the rock's own points"""
    cand = [v for v in V if v.z > zmin and (not front or v.y < 8)]
    for _ in range(n if cand else 0):
        p = rnd.choice(cand); c = rnd.choice(CORALS); r = rnd.uniform(*s)
        for k in range(3):
            q = p + Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 0.4), rnd.uniform(0, 1))) * r
            B.blob(tuple(q), (r * 0.62, r * 0.62, r * rnd.uniform(0.7, 1.3)), 1, 1.0, mix(c, WHITE, 0.10 * k), mi, rnd, amp=0.25, uvs=0.5)


def weed(B, p, h, w, mi, col, lean=(0.2, 0.0)):
    pr = None
    for i in range(5):
        t = i / 4; ww = w * (1 - t * 0.85); c = Vector(p) + Vector((lean[0] * h * t * t + math.sin(t * 5) * 0.6, lean[1] * h * t, h * t)); cur = (c + Vector((-ww, 0, 0)), c + Vector((ww, 0.3, 0)))
        if pr:
            g = 0.55 + 0.45 * t
            for q in ([pr[0], pr[1], cur[1], cur[0]], [cur[0], cur[1], pr[1], pr[0]]): B.quad(q, (col[0] * g, col[1] * g, col[2] * g, 1), mi)
        pr = cur


@model
def lib_cave_mouth_sea_dp1():
    name = "lib_cave_mouth_sea_dp1"; rnd = random.Random(SEEDP); B = Builder(); rock, mi = mats(B, "dp1_mouth", *REEF, 11); W, H = 25.0, 40.0
    blobs = [((0, 42, 30), (W + 34, 32, 44)), ((8, 66, 20), (W + 20, 26, 40)), ((0, 24, H + 12), (W + 20, 26, 17)), ((-10, 40, H + 30), (W, 22, 16))]
    for s in (-1, 1): blobs += [((s * (W + 18), 14, 20), (19, 20, 30)), ((s * (W + 36), 26, 10), (22, 24, 26)), ((s * (W + 56), 40, 2), (20, 22, 16)), ((s * (W + 13), 2, 5), (12, 12, 12)), ((s * (W + 24), 32, 46), (17, 22, 17))]
    for _ in range(6): s = rnd.choice((-1, 1)); blobs.append(((s * rnd.uniform(W + 8, W + 46), rnd.uniform(4, 40), rnd.uniform(12, 54)), (rnd.uniform(9, 15), rnd.uniform(9, 15), rnd.uniform(8, 13))))
    def cut(cb):
        prev = None; seg = 14
        for k in range(8):
            y = -26 + k * 12.0; t = max(0.0, y / 70); ring = []
            for i in range(seg + 1):
                an = math.pi * i / seg; x = -math.cos(an) * (W - 1) * (1 - 0.22 * t); z = -8 if i in (0, seg) else (H - 2) * (0.45 + 0.55 * math.sin(an)) * (1 - 0.14 * t)
                j = 1 + 0.10 * noise.noise(Vector((x * 0.10, y * 0.09, z * 0.10))); ring.append(cb.verts.new((x * j - 8 * t * t, y, z * (j if z > 0 else 1))))
            if prev:
                for i in range(seg): cb.faces.new([prev[i], prev[i + 1], ring[i + 1], ring[i]])
                cb.faces.new([prev[seg], prev[0], ring[0], ring[seg]])
            else: cb.faces.new(ring)
            prev = ring
        cb.faces.new(prev[::-1]); bmesh.ops.recalc_face_normals(cb, faces=cb.faces[:])
    V, F = carve(blobs, 2.4, 5200, 1.0, cut, SEEDP % 97)
    def shade(p, n):
        if abs(p.x + 8 * max(0, p.y / 70) ** 2) < W + 2 and p.z < H + 1 and p.y > 3:
            g = (1 - min(1.0, (p.y - 3) / 42.0)) ** 1.5 * 0.60 + 0.012; return (g * 0.80, g * 0.95, g, 1)
        return (0.80, 1.0, 0.82, 1) if n.z > 0.45 else (1, 1, 1, 1)
    add(B, V, F, rock, shade); out = [v for v in V if not (abs(v.x) < W + 3 and v.z < H + 2 and v.y > 0)]
    for k in range(7): g = lambda j: max(0.010, 0.7 * (1 - j / 5.0) ** 1.6 if j < 5 else 0.010); B.quad([(-W, 0.5 + 10 * k, 0.35), (W, 0.5 + 10 * k, 0.35), (W, 10.5 + 10 * k, 0.35), (-W - 8, 10.5 + 10 * k, 0.35)], (0.60 * g(k), 0.68 * g(k), 0.62 * g(k), 1), mi)
    crust(B, out, 34, mi, rnd, 4.0, (1.8, 4.0), True); barnacles(B, [v for v in out if v.y < 10], 26, mi, rnd)
    for k in range(18): x = rnd.uniform(-W + 2, W - 2); weed(B, (x, -4 + rnd.uniform(-1, 3), H + 4), -rnd.uniform(6, 15), rnd.uniform(1.0, 1.9), mi, hx("#4F8A54"), (0.0, 0.05))
    for k in range(14): s = -1 if k % 2 else 1; weed(B, (s * rnd.uniform(W + 2, W + 50), rnd.uniform(-14, -5), -0.5), rnd.uniform(9, 22), rnd.uniform(1.0, 1.8), mi, hx("#5C9A5E"), (rnd.uniform(-0.3, 0.3), 0))
    B.finish(name, ao=0.34, top=0.3)


@model
def lib_split_lip_dp1():
    """the ravine seen from above the bed: two torn lips of rock along a black gap (the gap runs left - right, 220 u)"""
    name = "lib_split_lip_dp1"; rnd = random.Random(SEEDP + 1); B = Builder(); rock, mi = mats(B, "dp1_lip", *REEF, 23); blobs = []
    for k in range(13):
        t = k / 12 * 2 - 1; hw = 24 * math.sqrt(max(0.0, 1 - t * t)) + 9; x = t * 116
        blobs.append(((x, hw + 9, 6), (15, 13, 12 + 13 * (1 - t * t) * (0.6 + 0.4 * (k % 2)))))
        blobs.append(((x, -hw - 7, 1), (15, 10, 7 + 4 * (k % 3) * 0.5)))
    for s in (-1, 1): blobs.append(((s * 126, 0, 4), (16, 20, 12)))
    V, F = carve(blobs, 2.6, 5200, 0.9, None, 5)
    def shade(p, n):
        e = abs(p.y) / (24 * math.sqrt(max(0.02, 1 - (p.x / 122) ** 2)) + 9); g = max(0.03, min(1.0, (e - 0.72) * 3.2)); return (g * 0.92, g, g * 0.96, 1) if n.z < 0.6 or g < 1 else (0.80, 1.0, 0.84, 1)
    add(B, V, F, rock, shade); N = 30; ring = [(math.cos(k / N * tau) * 122, math.sin(k / N * tau) * 33) for k in range(N)]   # the gap: black, a blue breath along its rim
    for k in range(N):                                                # (the black floor runs on under both lips: no strip of the bright bed between them)
        a, b = ring[k], ring[(k + 1) % N]; Z = 2.2; R = lambda p, m: (p[0] * (1.06 if m > 1 else m), p[1] * m, Z)
        for m0, m1, c in ((1.45, 1.0, (0.006, 0.018, 0.028, 1)), (1.0, 0.62, (0.010, 0.034, 0.054, 1)), (0.62, 0.01, (0.003, 0.010, 0.018, 1))): B.quad([R(a, m0), R(b, m0), R(b, m1), R(a, m1)], c, mi)
    top = [v for v in V if v.z > 5]; crust(B, top, 24, mi, rnd, 5, (1.6, 3.6)); barnacles(B, top, 30, mi, rnd, 5)
    for k in range(20): x = rnd.uniform(-105, 105); weed(B, (x, -36 * math.sqrt(1 - (x / 124) ** 2) - 14 + rnd.uniform(-3, 3), 2), rnd.uniform(8, 20), rnd.uniform(0.9, 1.6), mi, hx("#4E8C66"), (rnd.uniform(-0.3, 0.3), 0))
    B.finish(name, ao=0.34, top=0.3)


@model
def lib_split_bridge_dp1():
    name = "lib_split_bridge_dp1"; rnd = random.Random(SEEDP + 2); B = Builder(); rock, mi = mats(B, "dp1_bridge", *REEF, 37); blobs = []
    for k in range(9): t = k / 8 * 2 - 1; blobs.append(((t * 74, 3 * math.sin(k * 1.7), 58 + 14 * (1 - t * t)), (15, 13 + 4 * abs(t), 9 + 7 * t * t)))
    for s in (-1, 1): blobs += [((s * 80, 0, 34), (19, 20, 34)), ((s * 92, 6, 12), (22, 24, 26)), ((s * 74, -8, 6), (14, 14, 12))]
    V, F = carve(blobs, 2.6, 5000, 0.95, None, 9); add(B, V, F, rock, lambda p, n: (0.78, 1.0, 0.82, 1) if n.z > 0.45 else (0.62, 0.72, 0.78, 1) if n.z < -0.3 else (1, 1, 1, 1))
    crust(B, V, 24, mi, rnd, 40, (1.6, 3.4)); barnacles(B, V, 24, mi, rnd, 10)
    for k in range(22): x = rnd.uniform(-60, 60); weed(B, (x, rnd.uniform(-8, 8), 50 + 13 * (1 - (x / 74) ** 2)), -rnd.uniform(8, 24), rnd.uniform(1, 2), mi, hx("#4C8456"), (0.05, 0))
    B.finish(name, ao=0.34, top=0.3)


def tex_shell(name):
    """a shell's skin: fine ribs running to the rim, soft growth bands"""
    w, h = 128, 128; img = bpy.data.images.new(name, w, h, alpha=False); px = [0.0] * (w * h * 4)
    for y in range(h):
        for x in range(w):
            u, v = x / w * tau, y / h; n = noise.noise(Vector((math.cos(u) * 2, math.sin(u) * 2, v * 3))); g = 0.90 + 0.06 * math.sin(u * 16) + 0.05 * math.sin(v * 60 + n * 3) + 0.05 * n; i = (y * w + x) * 4
            for k in range(3): px[i + k] = max(0.0, min(1.0, (0.93, 0.86, 0.74)[k] * g))
            px[i + 3] = 1.0
    img.pixels = px; img.pack(); return img


def valve(B, up, sh, mi, N=60, M=9, R=15.0):
    """one half shell, its hinge along x at y = 0, opening toward -y: five soft folds, fine ribs, a waving pearly rim"""
    def pt(i, j, dz=0.0):
        u = i / N * math.pi; t = j / M; e = math.sin(u) ** 0.5 if 0 < i < N else 0.0; fold = math.cos(u * 10); rr = R * (0.10 + 0.90 * t) * (1 + 0.045 * fold * t * e)
        z = -5.8 * math.sin(math.pi * min(1.0, 0.10 + t * 0.80)) * (0.40 + 0.60 * math.sin(u)) + 1.55 * fold * t * t * e
        return Vector((-math.cos(u) * rr * 1.12, -math.sin(u) * rr * 0.98, (z + dz) * up))
    def sheet(dz, front, col, mat, uvm):
        rows = [[B.bm.verts.new(pt(i, j, dz * (1 - 0.7 * j / M))) for i in range(N + 1)] for j in range(M + 1)]
        for j in range(M):
            for i in range(N):
                q = [rows[j][i], rows[j][i + 1], rows[j + 1][i + 1], rows[j + 1][i]]
                if (up > 0) == front: q = q[::-1]
                f = B.bm.faces.new(q); f.smooth = True; f.material_index = mat; B.facecol[f] = col((i + 0.5) / N, (j + 0.5) / M)
                for l, (a, b) in zip(f.loops, [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)] if not ((up > 0) == front) else [(i, j + 1), (i + 1, j + 1), (i + 1, j), (i, j)]): l[B.uv].uv = (a / N * 3, b / M) if uvm else (0.5, 0.5)
        return rows
    RIM, WARM, PALE = (0.62, 1.28, 1.26, 1), (0.82, 0.66, 0.54, 1), (1.22, 1.14, 1.02, 1)
    def outc(u, t):
        k = 0.5 + 0.5 * math.cos(u * math.pi * 10); c = mix(WARM, PALE, 0.15 + 0.55 * t + 0.30 * k * t); return mix(c, RIM, max(0.0, (t - 0.80) / 0.20) ** 1.2)
    sheet(-0.55, True, outc, sh, True)
    sheet(0.0, False, lambda u, t: mix(mix(hx("#FBE9EC"), hx("#BFE6EA"), 0.5 + 0.5 * math.sin(t * 4 + u * 5)), hx("#8DF2EC"), max(0.0, (t - 0.82) / 0.18)), mi, False)
    a, c = [pt(i, M) for i in range(N + 1)], [pt(i, M, -0.17) for i in range(N + 1)]
    for i in range(N): f = B.quad([a[i], a[i + 1], c[i + 1], c[i]] if up < 0 else [c[i], c[i + 1], a[i + 1], a[i]], hx("#A8FFF4"), mi); f.smooth = True
    return a


@model
def lib_clam_base_dp1():
    rnd = random.Random(SEEDP + 3); B = Builder(); sh, mi = B.mat(material("dp1_clam", tex_shell("dp1_clam"))), B.mat(material("dp1_clam_vc")); rk = B.mat(material("dp1_clam_rk", tex_rock("dp1_clam_rk", *REEF, 31))); n0 = set(B.bm.verts); rim = valve(B, 1, sh, mi)
    for i in range(len(rim) - 1):                                    # the mantle: a rolled lip of turquoise and violet round the rim
        a, b = rim[i], rim[i + 1]; w_ = 0.5 + 0.5 * math.sin(i / (len(rim) - 1) * math.pi * 10); c = mix(hx("#2FA4B4"), hx("#5E62C8"), w_); k = lambda p, s, z: Vector((p.x * s, p.y * s, p.z + z))
        for q, cc in (([a, b, k(b, 0.90, 1.7), k(a, 0.90, 1.7)], mix(c, WHITE, 0.30)), ([k(a, 0.90, 1.7), k(b, 0.90, 1.7), k(b, 0.70, 0.1), k(a, 0.70, 0.1)], c), ([k(a, 0.70, 0.1), k(b, 0.70, 0.1), k(b, 0.45, -1.8), k(a, 0.45, -1.8)], mix(c, (0.08, 0.06, 0.25, 1), 0.35))): f = B.quad(q, cc, mi); f.smooth = True
    B.blob((0, -6.6, -1.8), (6.5, 4.6, 1.5), 2, 1.0, hx("#E8A6B4"), mi, rnd, amp=0.12, uvs=0.5)   # the soft cushion the pearl lies on
    moved(B, n0, lambda p: p + Vector((0, 0, 6.6)))
    for k in range(9): a = rnd.uniform(0, tau); r = rnd.uniform(1.6, 3.6); B.blob((math.cos(a) * 14, -7 + math.sin(a) * 11, 0.2), (r, r, r * 0.8), 1, 1.0, WHITE, rk, rnd, amp=0.4, uvs=0.5)
    for k in range(8): weed(B, (rnd.uniform(-17, 17), rnd.uniform(3, 7), -0.5), rnd.uniform(6, 13), 1.0, mi, hx("#4F8E62"), (rnd.uniform(-0.3, 0.3), 0))
    B.finish("lib_clam_base_dp1", ao=0.35, top=0.3)


@model
def lib_clam_lid_dp1():
    rnd = random.Random(SEEDP + 4); B = Builder(); sh, mi = B.mat(material("dp1_clam", tex_shell("dp1_clam"))), B.mat(material("dp1_clam_vc")); valve(B, -1, sh, mi)
    B.finish("lib_clam_lid_dp1", ao=0.2, top=0.3)


@model
def lib_clam_pearl_dp1():
    B = Builder(); mi = B.mat(material("dp1_pearl_vc")); N = 8
    lathe(B, [(math.sin(k / N * math.pi) * 2.6, -math.cos(k / N * math.pi) * 2.6 + 2.6) for k in range(N + 1)], 14, lambda i, k: mix(hx("#F7EFF4"), mix(hx("#BFE4EE"), hx("#F6CFE0"), 0.5 + 0.5 * math.sin(i / 14 * tau)), 0.55 * (1 - k / N) + 0.10), mi)
    B.finish("lib_clam_pearl_dp1", ao=0.0, top=0.5)


def chest(name, opened):
    rnd = random.Random(SEEDP + 5); B = Builder(); wd = B.mat(material(name + "_wood", wood(name + "_wood", 5, "#7A5C3E", "#4C3826", "#6E8A6C"))); mi = B.mat(material(name + "_vc")); IR, BR = hx("#4E5A58"), hx("#C8A24A")
    bx(B, (0, 0, 6), (25, 16, 11), WHITE, wd, bevel=0.6, segs=2, uvs=0.06)
    for x in (-10.4, 0, 10.4): bx(B, (x, 0, 6.2), (2.2, 17, 11.8), IR, mi, bevel=0.3)
    for x in (-12.2, 12.2):
        for y in (-7.6, 7.6): bx(B, (x, y, 5.8), (2.0, 2.0, 12), IR, mi, bevel=0.4)
    n0 = set(B.bm.verts); K = 8; P = lambda a, x: Vector((x, -math.cos(a) * 8.2, 0.3 + math.sin(a) * 6.4))
    for i in range(K):
        a0, a1 = math.pi * i / K, math.pi * (i + 1) / K; f = B.quad([P(a0, -12.6), P(a0, 12.6), P(a1, 12.6), P(a1, -12.6)], WHITE, wd, [(0, i / K), (1, i / K), (1, (i + 1) / K), (0, (i + 1) / K)]); f.smooth = True; B.quad([P(a1, -12.5), P(a1, 12.5), P(a0, 12.5), P(a0, -12.5)], (0.35, 0.28, 0.22, 1), mi)
        for x in (-10.4, 0, 10.4): q = [P(a0, x - 1.2) * 1, P(a0, x + 1.2), P(a1, x + 1.2), P(a1, x - 1.2)]; B.quad([Vector((p.x, p.y * 1.05, 0.3 + (p.z - 0.3) * 1.07)) for p in q], IR, mi)
        for s in (-12.6, 12.6): B.quad([P(a0, s), P(a1, s), Vector((s, 0, 0.3)), Vector((s, 0, 0.3)) + Vector((0, 0.01, 0))][::1 if s < 0 else -1], (0.55, 0.42, 0.30, 1), mi)
    if opened: moved(B, n0, lambda p: Vector((p.x, 8.4 + (p.y - 8.4) * math.cos(1.95) - p.z * -math.sin(1.95) * 1.0, 12 + (p.y - 8.4) * -math.sin(1.95) + p.z * math.cos(1.95))) if False else Vector((p.x, 8.2 + (p.y - 8.2) * -0.32 + p.z * 0.95, 12 + (8.2 - p.y) * 0.95 + p.z * 0.32)))
    else: moved(B, n0, lambda p: p + Vector((0, 0, 11.6)))
    if opened:
        B.quad([(-11.0, -6.6, 12.2), (11.0, -6.6, 12.2), (11.0, 6.6, 12.2), (-11.0, 6.6, 12.2)], (0.10, 0.10, 0.10, 1), mi)
        for k in range(16): B.blob((rnd.uniform(-9, 9), rnd.uniform(-5, 5), 12.3), (1.7, 1.7, 0.9), 1, 1.0, BR if k % 3 else hx("#E9E4EC"), mi, rnd, amp=0.1, uvs=0.5)
    else: bx(B, (0, -8.9, 11.6), (5.0, 1.6, 5.6), BR, mi, bevel=0.6, segs=2); bx(B, (0, -9.8, 10.8), (1.0, 0.5, 2.2), hx("#2C2620"), mi, bevel=0.1)
    for k in range(6): r = rnd.uniform(1, 2.2); B.blob((rnd.uniform(-14, 14), rnd.choice((-9, 9)), 0.3), (r * 1.6, r, r * 0.7), 1, 1.0, hx("#C9BE98"), mi, rnd, amp=0.3, uvs=0.5)
    for k in range(9): a = rnd.uniform(-12, 12); lathe(B, [(1.0, 0), (0.55, 1.0), (0.3, 0.5)], 6, hx("#E6DFCB"), mi, c=(a, rnd.uniform(-7.5, 7.5), 11.2 if opened and False else 1.0 if k % 2 else 0.8))
    B.finish(name, ao=0.35, top=0.3)
@model
def lib_lock_chest_dp1(): chest("lib_lock_chest_dp1", False)
@model
def lib_lock_chest_open_dp1(): chest("lib_lock_chest_open_dp1", True)


@model
def lib_sea_tablet_dp1():
    rnd = random.Random(SEEDP + 7); B = Builder(); st, mi = mats(B, "dp1_tablet", *STONE, 43); W, H = 10.5, 30.0
    prof = [(-W, 0), (W, 0), (W, H * 0.72), (W * 0.80, H * 0.90), (W * 0.35, H * 1.0), (-W * 0.2, H * 0.985), (-W * 0.45, H * 0.90), (-W * 0.92, H * 0.80)]; n0 = set(B.bm.verts)
    F = [Vector((x, -2.6, z)) for x, z in prof]; K = [Vector((x, 2.6, z)) for x, z in prof]; n = len(prof)
    def poly(vs, col, m):
        f = B.bm.faces.new([B.bm.verts.new(v) for v in vs]); f.material_index = m; B.facecol[f] = col
        for l in f.loops: l[B.uv].uv = (l.vert.co.x * 0.03, l.vert.co.z * 0.03)
    poly(F, WHITE, st); poly(K[::-1], (0.8, 0.85, 0.8, 1), st)
    for i in range(n): j = (i + 1) % n; B.quad([F[j], F[i], K[i], K[j]], (0.86, 0.94, 0.84, 1), st)
    DK, LT = hx("#4A4A3C"), hx("#E6DCBC")
    for r in range(6):                                                # rows of worn signs: waves, eyes, steps - an alphabet of its own
        z = 21.5 - r * 3.2; x = -W + 2.2
        while x < W - 2.4:
            k = rnd.randrange(4); w = (2.0, 1.4, 2.6, 1.0)[k]
            if rnd.random() < 0.86:
                if k == 0: [B.quad([(x + o, -2.75, z + (o % 1.2) * 0.8), (x + o + 0.7, -2.75, z + 0.7 - (o % 1.2) * 0.8), (x + o + 0.7, -2.75, z + 1.2 - (o % 1.2) * 0.8), (x + o, -2.75, z + 0.5 + (o % 1.2) * 0.8)], DK, mi) for o in (0, 0.7, 1.4)]
                elif k == 1: B.quad([(x, -2.75, z), (x + 1.1, -2.75, z), (x + 1.1, -2.75, z + 1.5), (x, -2.75, z + 1.5)], DK, mi); B.quad([(x + 0.35, -2.85, z + 0.45), (x + 0.75, -2.85, z + 0.45), (x + 0.75, -2.85, z + 1.05), (x + 0.35, -2.85, z + 1.05)], LT, mi)
                elif k == 2: B.quad([(x, -2.75, z + 0.5), (x + 2.2, -2.75, z + 0.5), (x + 2.2, -2.75, z + 1.0), (x, -2.75, z + 1.0)], DK, mi)
                else: B.quad([(x, -2.75, z), (x + 0.5, -2.75, z), (x + 0.5, -2.75, z + 1.8), (x, -2.75, z + 1.8)], DK, mi)
            x += w + 0.7
    torus(B, (0.6, -2.8, 25.6), 1.9, 0.34, 12, 4, LT, mi, axis=(0, 1, 0))
    moved(B, n0, lambda p: Vector((p.x + 0.05 * p.z, p.y + 0.16 * p.z - 2, p.z)))
    for k in range(8): a = rnd.uniform(0, tau); r = rnd.uniform(1.6, 3.6); B.blob((math.cos(a) * 11, math.sin(a) * 5 - 1, 0.2), (r * 1.3, r, r * 0.8), 1, 1.0, (0.85, 0.92, 0.85, 1), st, rnd, amp=0.4, uvs=0.3)
    for k in range(5): weed(B, (rnd.uniform(-12, 12), 3.5, -0.4), rnd.uniform(8, 16), 1.0, mi, hx("#4F8E62"), (rnd.uniform(-0.2, 0.2), 0.1))
    B.finish("lib_sea_tablet_dp1", ao=0.3, top=0.3)


@model
def lib_survey_marker_dp1():
    B = Builder(); mi = B.mat(material("dp1_marker_vc")); Y, R = hx("#F0B83A"), hx("#D8533C")
    lathe(B, [(5.0, 0), (5.2, 1.0), (3.6, 2.0), (1.0, 2.4)], 12, hx("#58646A"), mi)
    for k in range(6): B.cyl((0, 0, 2.2 + k * 3.2), 0.85, 0.85, 3.2, 8, Y if k % 2 else R, mi)
    lathe(B, [(1.0, 21.4), (2.6, 22.0), (2.6, 23.0), (2.0, 23.2)], 12, hx("#58646A"), mi); lathe(B, [(2.0, 23.2), (2.3, 25.2), (1.8, 27.2), (0.001, 27.8)], 12, hx("#BFF7F2"), mi)
    for k in range(4): a = k * math.pi / 2; rod(B, pol(a, 2.5, 22.6), pol(a, 2.2, 27.6), 0.22, 4, hx("#58646A"), mi)
    torus(B, (0, 0, 27.8), 2.2, 0.3, 12, 4, hx("#58646A"), mi); B.quad([(0.9, 0, 15), (9, 0.4, 14.2), (8.2, 0.4, 18.4), (0.9, 0, 19)], hx("#EFE9D6"), mi); B.quad([(0.9, 0.1, 19), (8.2, 0.5, 18.4), (9, 0.5, 14.2), (0.9, 0.1, 15)], hx("#EFE9D6"), mi); B.quad([(2.4, -0.15, 16.2), (6.6, 0.1, 15.8), (6.4, 0.1, 17.2), (2.4, -0.15, 17.6)], hx("#3E88A8"), mi)
    B.finish("lib_survey_marker_dp1", ao=0.2, top=0.3)


def house(name, seed, W, D, H, brk, dome):
    """a house of the old coast: battered walls, a deep door and windows, one corner fallen, reef on its shoulders"""
    rnd = random.Random(seed); B = Builder(); st = B.mat(material(name + "_blk", tex_blocks(name + "_blk", hx("#C6BA96"), hx("#6E6A54"), hx("#B2B894"), seed % 97, rows=5, cols=4))); rk, mi = mats(B, name, *STONE, seed % 89)
    NX = 12; NZ = 7
    def hgt(u): return H * (1 - brk * max(0.0, 1 - abs(u - 0.86) / 0.30) - 0.10 * abs(noise.noise(Vector((u * 9, seed, 0)))))
    def P(face, u, z, d=0.0):
        k = 1 - 0.10 * z / H; w, dd = W / 2 * k - d, D / 2 * k - d
        if face == 0: return Vector((-w + 2 * w * u, -dd, z))
        if face == 1: return Vector((w, -dd + 2 * dd * u, z))
        if face == 2: return Vector((w - 2 * w * u, dd, z))
        return Vector((-w, dd - 2 * dd * u, z))
    glob = lambda face, u: (face + u) / 4 * 1.0
    holes = {0: [(0.36, 0.60, 0, 24), (0.10, 0.24, 13, 25), (0.74, 0.88, 13, 25)], 1: [(0.38, 0.60, 13, 26)], 3: [(0.38, 0.60, 13, 26)], 2: []}
    for face in range(4):
        us = sorted(set([i / NX for i in range(NX + 1)] + [h[k] for h in holes[face] for k in (0, 1)])); zs0 = sorted(set([H * j / NZ for j in range(NZ + 1)] + [h[k] for h in holes[face] for k in (2, 3)]))
        top = lambda u: hgt(((face + 0.5 + (u - 0.5)) / 4 + 0.10) % 1)
        for i in range(len(us) - 1):
            u0, u1 = us[i], us[i + 1]
            for j in range(len(zs0) - 1):
                z0, z1 = zs0[j], zs0[j + 1]; um, zm = (u0 + u1) / 2, (z0 + z1) / 2
                if any(h[0] < um < h[1] and h[2] < zm < h[3] for h in holes[face]): continue
                za0, za1 = min(z1, max(top(u0), 6)), min(z1, max(top(u1), 6))
                if z0 >= za0 and z0 >= za1: continue
                a0, a1 = min(z0, za0), min(z0, za1); g = GRIME(zm, 0, 22); c = (0.86 * g + 0.1, g, 0.9 * g + 0.05, 1); q = [P(face, u0, a0), P(face, u1, a1), P(face, u1, za1), P(face, u0, za0)]
                uv = [(((face * 1.7 + (u0, u1, u1, u0)[k]) * (W if face % 2 == 0 else D)) / 48, (a0, a1, za1, za0)[k] / 42) for k in range(4)]; B.quad(q, c, st, uv); qi = [P(face, (u0, u1, u1, u0)[k], (a0, a1, za1, za0)[k], 4.5) for k in range(4)][::-1]; B.quad(qi, (0.44, 0.52, 0.50, 1), st, uv[::-1])
                if za0 < z1 - 0.01 or za1 < z1 - 0.01 or j == len(zs0) - 2: B.quad([P(face, u0, za0), P(face, u1, za1), P(face, u1, za1, 4.5), P(face, u0, za0, 4.5)], (0.80, 1.0, 0.76, 1), rk)
        for u0, u1, z0, z1 in holes[face]:                            # deep reveals and a stone frame
            for a, b in (((u0, z0), (u0, z1)), ((u0, z1), (u1, z1)), ((u1, z1), (u1, z0)), ((u1, z0), (u0, z0))):
                if a[1] == 0 and b[1] == 0: continue
                B.quad([P(face, a[0], a[1]), P(face, b[0], b[1]), P(face, b[0], b[1], 4.5), P(face, a[0], a[1], 4.5)], (0.5, 0.56, 0.52, 1), rk)
            for (a, b) in (((u0, z0), (u0, z1)), ((u1, z0), (u1, z1)), ((u0, z1), (u1, z1))): rod(B, P(face, a[0], a[1], -0.6), P(face, b[0], b[1], -0.6), 1.35, 6, (0.88, 0.92, 0.80, 1), rk)
            if z0 > 0: B.quad([P(face, u0, z0, 5.2), P(face, u1, z0, 5.2), P(face, u1, z1, 5.2), P(face, u0, z1, 5.2)], (0.015, 0.03, 0.04, 1), mi)
    B.quad([(-W / 2 + 4, -D / 2 + 4, 0.6), (W / 2 - 4, -D / 2 + 4, 0.6), (W / 2 - 4, D / 2 - 4, 0.6), (-W / 2 + 4, D / 2 - 4, 0.6)], (0.10, 0.13, 0.13, 1), rk); u0, u1 = 0.36, 0.60; B.quad([P(0, u0, 0, 9), P(0, u1, 0, 9), P(0, u1, 24, 9), P(0, u0, 24, 9)], (0.012, 0.025, 0.035, 1), mi)
    if dome:
        lathe(B, [(W * 0.40, H - 4), (W * 0.40, H + 1), (W * 0.37, H + 2)] + [(math.cos(t * math.pi / 2) * W * 0.36, H + 2 + math.sin(t * math.pi / 2) * W * 0.27) for t in [k / 7 for k in range(1, 8)]], 20, lambda i, k: (0.62, 0.80, 0.76, 1) if k > 2 else (0.9, 0.95, 0.82, 1), rk, skip=lambda i, k: k > 2 and i in (2, 3, 4, 5) and k < 8 - (i % 2))
        lathe(B, [(W * 0.355, H + 2)] + [(math.cos(t * math.pi / 2) * W * 0.34, H + 1 + math.sin(t * math.pi / 2) * W * 0.25) for t in [k / 6 for k in range(1, 7)]][::1], 20, (0.10, 0.15, 0.16, 1), mi, skip=lambda i, k: i in (2, 3, 4, 5))
    else:
        for k in range(5): x = -W * 0.36 + k * W * 0.18; rod(B, (x, -D / 2 - 5, H * 0.86 - 1), (x + 1, -D / 2 + 6, H * 0.86), 1.5, 6, (0.50, 0.46, 0.36, 1), mi)
    for k in range(14): a = rnd.uniform(0, tau); r = rnd.uniform(2.0, 5.0); x, y = math.cos(a) * (W / 2 + 5), math.sin(a) * (D / 2 + 5); (abs(x) > W * 0.16 or y > 0) and bx(B, (x, y, r * 0.3), (r * 1.7, r * 1.3, r), (0.86, 0.94, 0.82, 1), rk, bevel=0.5, rot=rnd.uniform(0, 3), uvs=0.05)
    V = [P(f, rnd.random(), H * rnd.uniform(0.55, 0.80), -0.5) for f in (0, 1, 3) for _ in range(10)]; crust(B, V, 12, mi, rnd, 5, (1.4, 2.8)); barnacles(B, [P(f, rnd.choice((rnd.uniform(0, 0.32), rnd.uniform(0.66, 1))), rnd.uniform(2, 12), -0.2) for f in (0, 1, 3) for _ in range(12)], 22, mi, rnd, 1)
    for k in range(12): x = rnd.uniform(-W / 2, W / 2); weed(B, (x, -D / 2 - rnd.uniform(3, 7), -0.4) if abs(x) > W * 0.16 else (W / 2 + 5, x, -0.4), rnd.uniform(8, 20), 1.2, mi, hx("#4F8E62"), (rnd.uniform(-0.2, 0.2), 0))
    B.finish(name, ao=0.34, top=0.3)
@model
def lib_drowned_house_a_dp1(): house("lib_drowned_house_a_dp1", SEEDP + 21, 74, 56, 44, 0.42, True)
@model
def lib_drowned_house_b_dp1(): house("lib_drowned_house_b_dp1", SEEDP + 22, 62, 50, 36, 0.62, False)


@model
def lib_tide_hall_dp1():
    """the village's hall: a stair, six swelling columns (one broken), a carved lintel of waves, a dark door"""
    name = "lib_tide_hall_dp1"; rnd = random.Random(SEEDP + 23); B = Builder(); bl = B.mat(material(name + "_blk", tex_blocks(name + "_blk", hx("#CDC19C"), hx("#6E6A54"), hx("#B2B894"), 57, rows=5, cols=5))); rk, mi = mats(B, name, *STONE, 59); TEAL, SH = hx("#4E9C9C"), hx("#E8D9B4")
    for k in range(5): bx(B, (0, -2 + k * 3.2, 1.6 + k * 3.0), (170 - k * 7, 104 - k * 7, 3.4), (0.86, 0.95, 0.84, 1), bl, bevel=0.6, segs=1, uvs=1.0)
    F0 = 15.4; bx(B, (0, 26, F0 + 29), (138, 42, 58), WHITE, bl, bevel=1.2, segs=1, uvs=2.4)
    B.quad([(-15, 4.6, F0), (15, 4.6, F0), (15, 4.6, F0 + 36), (-15, 4.6, F0 + 36)], (0.010, 0.022, 0.03, 1), mi)
    for s in (-1, 1): bx(B, (s * 18, 3.6, F0 + 19), (6, 5, 40), SH, rk, bevel=0.8, uvs=0.03); bx(B, (s * 48, 4.2, F0 + 24), (20, 2, 22), (0.55, 0.66, 0.62, 1), rk, bevel=0.5, uvs=0.03); torus(B, (s * 48, 2.6, F0 + 24), 7.0, 1.1, 20, 6, TEAL, mi, axis=(0, 1, 0)); torus(B, (s * 48, 2.6, F0 + 24), 3.0, 0.9, 14, 6, SH, mi, axis=(0, 1, 0))
    bx(B, (0, 3.2, F0 + 41), (46, 6, 6), SH, rk, bevel=0.8, uvs=0.03)
    for k in range(6):
        x = -60 + k * 24; h = 50 if k != 4 else 24
        if abs(x) < 10: continue
        lathe(B, [(6.4, 0), (6.4, 2.6), (4.8, 4.2), (5.0, h * 0.35), (4.5, h * 0.75), (4.0, h - 6)] + ([(6.6, h - 2), (6.8, h), (0.001, h)] if k != 4 else [(3.0, h - 2), (0.001, h - 5)]), 14, lambda i, q: (0.96, 1, 0.9, 1) if i % 2 else (0.74, 0.84, 0.76, 1), rk, c=(x, -26, F0 - 3), uvu=2.0, uvv=0.03)
    for sx, L, rot in ((-38, 72, 0.0),): bx(B, (sx, -24, F0 + 51.5), (L, 13, 9), SH, rk, bevel=0.9, uvs=0.03)
    bx(B, (50, -40, F0 - 7), (40, 11, 8), SH, rk, bevel=0.9, rot=0.35, uvs=0.03); lathe(B, [(4.2, -14), (4.4, 0), (4.0, 14)], 12, (0.8, 0.9, 0.8, 1), rk, c=(0, 0, 0)) if False else None
    n0 = set(B.bm.verts); lathe(B, [(0.001, -13), (4.3, -13), (4.5, 0), (4.0, 13), (0.001, 13)], 12, (0.82, 0.92, 0.82, 1), rk, uvu=2.0, uvv=0.03); moved(B, n0, lambda p: Vector((66 + p.z * 0.8, -52 + p.z * 0.6, 4.2 + p.x)) + Vector((0, p.y, 0)))
    for k in range(22):                                               # a frieze of rolling waves along the wall's top
        x = -66 + k * 6.3; torus(B, (x, 4.4, F0 + 51), 2.2, 0.55, 10, 4, TEAL if k % 2 else SH, mi, axis=(0, 1, 0))
    bx(B, (0, 25, F0 + 59.5), (146, 48, 4.5), SH, rk, bevel=1.0, uvs=0.02); lathe(B, [(40, F0 + 61), (40, F0 + 66)] + [(math.cos(t * math.pi / 2) * 38, F0 + 66 + math.sin(t * math.pi / 2) * 24) for t in [k / 7 for k in range(8)]], 26, lambda i, k: (0.55, 0.78, 0.76, 1) if (i + k) % 6 else (0.86, 0.94, 0.84, 1), rk, c=(0, 26, 0), skip=lambda i, k: k > 2 and 17 <= i <= 19 and k < 8)
    V = [Vector((rnd.uniform(-68, 68), 4, F0 + rnd.uniform(30, 58))) for _ in range(30)] + [Vector((rnd.uniform(-80, 80), -52, rnd.uniform(3, 8))) for _ in range(30)]; crust(B, [v for v in V if abs(v.x) > 22], 22, mi, rnd, 1, (1.6, 3.2)); barnacles(B, [v for v in V if abs(v.x) > 22], 28, mi, rnd, 1)
    for k in range(18): x = rnd.choice((-1, 1)) * rnd.uniform(22, 92); weed(B, (x, -57 + rnd.uniform(-3, 2), -0.4), rnd.uniform(10, 28), 1.4, mi, hx("#4F8E62"), (rnd.uniform(-0.2, 0.2), 0))
    B.finish(name, ao=0.34, top=0.3)


@model
def lib_tide_well_dp1():
    rnd = random.Random(SEEDP + 24); B = Builder(); bl = B.mat(material("dp1_well_blk", tex_blocks("dp1_well_blk", hx("#CDC19C"), hx("#6E6A54"), hx("#B2B894"), 61, rows=3, cols=6))); rk, mi = mats(B, "dp1_well", *STONE, 67)
    lathe(B, [(26, -1), (26, 2.4), (22, 3.0), (22, 3.4), (18.5, 3.6)], 24, (0.86, 0.95, 0.84, 1), rk, uvu=6, uvv=0.04); lathe(B, [(18.5, 3.4), (17.8, 13), (18.8, 13.6), (18.8, 15.4), (15.2, 15.6), (14.8, 14), (14.6, 5)], 24, WHITE, bl, uvu=3, uvv=0.06); lathe(B, [(14.8, 6.5), (0.001, 6.5)], 24, (0.05, 0.42, 0.50, 1), mi)
    for k in range(3): a = k * tau / 3 + 0.5; lathe(B, [(2.6, 0), (2.2, 2), (2.0, 26 if k else 13), (2.8, 28 if k else 14)], 10, (0.92, 0.98, 0.86, 1), rk, c=(math.cos(a) * 17, math.sin(a) * 17, 14), uvu=1.5, uvv=0.04)
    torus(B, (0, 0, 43), 17, 2.0, 24, 6, (0.9, 0.96, 0.84, 1), rk) if False else [rod(B, pol(tau / 3 + 0.5 + i * tau / 21, 17, 43), pol(tau / 3 + 0.5 + (i + 1) * tau / 21, 17, 43), 2.0, 6, (0.9, 0.96, 0.84, 1), rk) for i in range(7)]
    barnacles(B, [pol(rnd.uniform(0, tau), 18.6, rnd.uniform(5, 13)) for _ in range(40)], 22, mi, rnd, 1); crust(B, [pol(rnd.uniform(0, tau), 22, 3) for _ in range(20)], 9, mi, rnd, 1, (1.4, 2.6))
    B.finish("lib_tide_well_dp1", ao=0.34, top=0.3)


@model
def lib_diving_bell_dp1():
    rnd = random.Random(SEEDP + 25); B = Builder(); met = B.mat(material("dp1_bell_met", tex_plate("dp1_bell_met", hx("#C79A4E"), hx("#7C5A2A"), 3, rust=hx("#5E9A88")))); mi = B.mat(material("dp1_bell_vc")); BR, IR = hx("#D8AE5C"), hx("#46525A"); R = 19
    lathe(B, [(R + 2.4, 3), (R + 2.4, 6.4), (R + 0.6, 7), (R, 10), (R - 0.6, 26), (R - 3.5, 34), (R - 9, 40), (5, 42.5), (5, 45), (0.001, 45.6)], 28, WHITE, met, uvu=5, uvv=0.03); lathe(B, [(R + 2.2, 3.1), (R - 2, 3.1), (R - 2, 24), (0.001, 30)], 28, (0.10, 0.12, 0.13, 1), mi)
    for z, r in ((13, R + 0.1), (27, R - 0.5)): torus(B, (0, 0, z), r, 0.9, 28, 5, BR, mi)
    for k in range(6): a = math.pi * 1.5 + k * tau / 6; n0 = set(B.bm.verts); torus(B, (0, 0, 0), 4.0, 1.0, 14, 5, BR, mi, axis=(0, 1, 0)); lathe(B, [(0.001, 0), (3.8, 0)], 14, (0.55, 0.95, 0.95, 1) if k % 2 == 0 else (1.0, 0.86, 0.5, 1), mi); vs = [v for v in B.bm.verts if v not in n0]; [setattr(v, "co", Vector((v.co.x, -v.co.z if abs(v.co.y) < 1e-6 and abs(v.co.z) < 1e-6 else v.co.y, v.co.z))) for v in []]; q = Vector((0, -1, 0)).rotation_difference(pol(a, 1, 0)); disc = vs[-28:]; [setattr(v, "co", Vector((v.co.x, -0.3, v.co.y))) for v in disc]; [setattr(v, "co", pol(a, R - 0.1, 20) + q @ v.co) for v in vs]
    for k in range(4): a = k * math.pi / 2 + 0.78; rod(B, pol(a, R + 1, 4), pol(a, R + 5, 0), 1.2, 6, IR, mi); lathe(B, [(2.6, -0.3), (2.6, 0.8), (0.001, 1.0)], 8, IR, mi, c=tuple(pol(a, R + 5, 0)))
    for k in range(9): torus(B, (0, 0, 47.5 + k * 3.6), 1.7, 0.5, 8, 4, IR, mi, axis=(1, 0, 0) if k % 2 else (0, 1, 0))
    for k in range(3): a = 0.4 + k * 0.5; lathe(B, [(2.2, 0), (2.2, 12), (1.2, 14), (0.001, 14.4)], 10, hx("#C8553E") if k % 2 else hx("#E2B23C"), mi, c=tuple(pol(a, R + 3.2, 2)))
    B.finish("lib_diving_bell_dp1", ao=0.3, top=0.3)


@model
def lib_sea_container_dp1():
    rnd = random.Random(SEEDP + 26); B = Builder(); met = B.mat(material("dp1_cont", tex_plate("dp1_cont", hx("#A85A3C"), hx("#5E3626"), 9, rows=1, cols=2, rust=hx("#6E9A84")))); mi = B.mat(material("dp1_cont_vc")); L, W, H = 66, 27, 29; FR = hx("#7A4430"); n0 = set(B.bm.verts)
    def wall(p, q, h0, h1, out, n):                                  # corrugated sheet from p to q
        pr = None
        for i in range(n * 4 + 1): t = i / (n * 4); d = (0, 0, 1.3, 1.3)[i % 4]; c = Vector(p).lerp(Vector(q), t) - Vector(out) * d; cur = (Vector((c.x, c.y, h0)), Vector((c.x, c.y, h1))); pr and B.quad([pr[0], cur[0], cur[1], pr[1]], WHITE if d == 0 else (0.70, 0.72, 0.72, 1), met, [(t * 3, 0), (t * 3 + 0.1, 0), (t * 3 + 0.1, 0.6), (t * 3, 0.6)]); pr and B.quad([k + Vector(out) * -0.5 for k in (pr[1], cur[1], cur[0], pr[0])], (0.20, 0.17, 0.15, 1), mi); pr = cur
    wall((-L / 2, -W / 2, 0), (L / 2, -W / 2, 0), 1.5, H, (0, -1, 0), 11); wall((L / 2, W / 2, 0), (-L / 2, W / 2, 0), 1.5, H, (0, 1, 0), 11); wall((-L / 2, W / 2, 0), (-L / 2, -W / 2, 0), 1.5, H, (-1, 0, 0), 5)
    B.quad([(-L / 2, -W / 2, H), (L / 2, -W / 2, H), (L / 2, W / 2, H), (-L / 2, W / 2, H)], (0.80, 0.92, 0.80, 1), met, [(0, 0), (4, 0), (4, 2), (0, 2)]); B.quad([(-L / 2, W / 2, H - 0.4), (L / 2, W / 2, H - 0.4), (L / 2, -W / 2, H - 0.4), (-L / 2, -W / 2, H - 0.4)], (0.12, 0.11, 0.10, 1), mi); B.quad([(-L / 2, -W / 2, 1.6), (L / 2, -W / 2, 1.6), (L / 2, W / 2, 1.6), (-L / 2, W / 2, 1.6)], (0.22, 0.20, 0.17, 1), mi)
    for x in (-L / 2, L / 2):
        for y in (-W / 2, W / 2): bx(B, (x, y, H / 2 + 0.5), (2.6, 2.6, H + 1), FR, mi, bevel=0.4)
        for z in (1.2, H): bx(B, (x, 0, z), (2.4, W, 2.2), FR, mi, bevel=0.3)
    for y in (-W / 2, W / 2):
        for z in (1.2, H): bx(B, (0, y, z), (L, 2.4, 2.2), FR, mi, bevel=0.3)
    for s, a in ((-1, 0.9), (1, 0.35)):                               # the two doors, swung wide
        dx, dy = math.sin(a) * 13, s * math.cos(a) * -13 * -1; c = Vector((L / 2 + math.cos(a) * 6.4 + 1, s * (W / 2 + math.sin(a) * 6.0), H / 2 + 0.6)); bx(B, tuple(c), (13, 1.4, H - 3), (0.85, 0.80, 0.76, 1), met, bevel=0.3, rot=s * a, uvs=0.04); [rod(B, tuple(c + Vector((o, s * 1.1, -H / 2 + 3))), tuple(c + Vector((o, s * 1.1, H / 2 - 3))), 0.5, 5, hx("#8E8A7C"), mi) for o in (-3, 2.5)]
    moved(B, n0, lambda p: Vector((p.x, p.y * 0.996 - p.z * 0.09, p.z * 0.996 + p.y * 0.09 - 1.0 + p.x * 0.04)))
    for k in range(3): bx(B, (14 - k * 13, rnd.uniform(-5, 5), 6), (9, 9, 9), hx("#8C6E48"), mi, bevel=0.6, rot=rnd.uniform(0, 1))
    for k in range(9): r = rnd.uniform(2, 5); B.blob((rnd.uniform(-36, 36), rnd.choice((-1, 1)) * 15, 0), (r * 1.8, r, r * 0.6), 1, 1.0, hx("#C9BE98"), mi, rnd, amp=0.3, uvs=0.5)
    barnacles(B, [Vector((rnd.uniform(-32, 32), -W / 2 - 1.6 - z * 0.09, z)) for z in [rnd.uniform(3, 26) for _ in range(50)]], 34, mi, rnd, 1); crust(B, [Vector((rnd.uniform(-30, 30), rnd.uniform(-10, 10), H + 0.6)) for _ in range(30)], 9, mi, rnd, 1, (1.4, 2.8))
    B.finish("lib_sea_container_dp1", ao=0.3, top=0.3)


@model
def lib_hull_tunnel_dp1():
    """a freighter's middle lying on the bed, both ends torn open: a hold to swim through (it runs left - right, 150 u, door height 44)"""
    rnd = random.Random(SEEDP + 27); B = Builder(); met = B.mat(material("dp1_hull", tex_plate("dp1_hull", hx("#7C4A3E"), hx("#3E2C2A"), 13, rust=hx("#7A9A80")))); mi = B.mat(material("dp1_hull_vc")); RIB = hx("#5A4440"); N, M = 20, 14; L = 150.0
    def P(i, j, off=0.0):
        t = i / N; a = math.pi * (j / M); r = 1.0; x = (t - 0.5) * L; tear = 7 * noise.noise(Vector((j * 0.9, 3 if i == 0 else 8, 0))) if i in (0, N) else 0; w, h = 40 - off, 52 - off; ca, sa = math.cos(a), math.sin(a); sq = lambda v, e: math.copysign(abs(v) ** e, v)
        return Vector((x + tear, sq(ca, 0.62) * w, sq(sa, 0.62) * h - 1.5))
    gone = lambda i, j: (2 <= i <= 17 and 3 + (i * 7 % 3 == 0) <= j <= 11 + (i % 5 in (1, 2, 3))) or (i in (0, 1, 18, 19) and 5 <= j <= 7 and i % 2 == 0)   # the deck and the near side are torn away: the hold lies open to the light
    for i in range(N):
        for j in range(M):
            if gone(i, j): continue
            g = GRIME(P(i, j).z, 0, 24); B.quad([P(i, j), P(i, j + 1), P(i + 1, j + 1), P(i + 1, j)], (g, g, g, 1), met, [(i / 5, j / 5), (i / 5, (j + 1) / 5), ((i + 1) / 5, (j + 1) / 5), ((i + 1) / 5, j / 5)]).smooth = True; B.quad([P(i + 1, j, 1.4), P(i + 1, j + 1, 1.4), P(i, j + 1, 1.4), P(i, j, 1.4)], (0.20, 0.20, 0.21, 1), mi).smooth = True
    for i in range(0, N + 1, 2): [rod(B, P(i, j, 2.2), P(i, j + 1, 2.2), 1.5, 5, RIB, mi) for j in range(M)]
    for j in (3, 7, 11): rod(B, P(0, j, 2.6), P(N, j, 2.6), 1.2, 5, RIB, mi)
    for z in (30, 41): [rod(B, P(i, 13, -0.6) * 1.0 + Vector((0, 0, 0)), P(i + 1, 13, -0.6), 0.4, 4, hx("#C9B27A"), mi) for i in range(0)]
    B.quad([(-L / 2, -34, 0.5), (L / 2, -34, 0.5), (L / 2, 34, 0.5), (-L / 2, 34, 0.5)], (0.42, 0.44, 0.38, 1), mi)
    out = [P(rnd.uniform(1, N - 1), rnd.uniform(0.5, M - 0.5), -0.3) for _ in range(120)]; out = [p for p in out if not gone(int((p.x / L + 0.5) * N), min(M - 1, max(0, int(M * math.acos(max(-1, min(1, (abs(p.y) / 40) ** 1.6 * (1 if p.y > 0 else -1)))) / math.pi))))]
    barnacles(B, out, 50, mi, rnd, 2); crust(B, out, 26, mi, rnd, 20, (1.6, 3.4)); [weed(B, tuple(rnd.choice(out)), -rnd.uniform(6, 14), 1.4, mi, hx("#4C8456")) for _ in range(12)]
    for k in range(16): r = rnd.uniform(3, 8); B.blob((rnd.uniform(-78, 78), rnd.choice((-1, 1)) * 42, 0), (r * 2, r, r * 0.6), 1, 1.0, hx("#C9BE98"), mi, rnd, amp=0.3, uvs=0.5)
    B.finish("lib_hull_tunnel_dp1", ao=0.3, top=0.3)


@model
def lib_glow_tree_dp1():
    rnd = random.Random(SEEDP + 28); B = Builder(); mi = B.mat(material("dp1_glowtree_vc")); TR, C = hx("#1F5A6E"), [hx("#7FFFE6"), hx("#9CF0FF"), hx("#F2B6FF")]
    def grow(p, d, L, r, lev):
        pts = [p + d * L * t + Vector((0, 0, 1)) * L * 0.18 * t * t for t in (0, 0.35, 0.7, 1.0)]; stem(B, pts, r, r * 0.55, 6 if lev < 2 else 4, lambda t: mix(TR, hx("#3FC4C0"), min(1, (lev + t) / 3.2)), mi, tip=False); e = pts[-1]
        if lev >= 3:
            c = C[rnd.randrange(3)]; B.blob(tuple(e), (2.1, 2.1, 2.5), 1, 1.0, c, mi, rnd, amp=0.1, uvs=0.5); return
        for k in range(3 if lev == 0 else 2): a = rnd.uniform(0, tau) if lev else k * tau / 3 + 0.4; nd = (d * 0.75 + Vector((math.cos(a), math.sin(a), 0.25)) * (0.62 if lev else 0.75)).normalized(); grow(e, nd, L * rnd.uniform(0.62, 0.8), r * 0.58, lev + 1)
    for k in range(3): a = k * 2.1; grow(Vector((math.cos(a) * 3, math.sin(a) * 3, -1)), Vector((math.cos(a) * 0.35, math.sin(a) * 0.35, 1)).normalized(), 19 - k * 3, 2.6 - k * 0.4, 0)
    for k in range(7): a = k / 7 * tau; r = rnd.uniform(2.4, 4.4); B.blob((math.cos(a) * 6.5, math.sin(a) * 6.5, 0.2), (r, r, r * 0.7), 1, 1.0, hx("#24434E"), mi, rnd, amp=0.35, uvs=0.5)
    for k in range(8): a = rnd.uniform(0, tau); q = pol(a, rnd.uniform(8, 13), 0); stem(B, [q, q + Vector((0, 0, 3)), q + Vector((0.6, 0, 6))], 0.5, 0.35, 4, hx("#3FC4C0"), mi); B.blob(tuple(q + Vector((0.6, 0, 6.8))), (1.1, 1.1, 1.2), 1, 1.0, C[k % 3], mi, rnd, amp=0.05, uvs=0.5)
    B.finish("lib_glow_tree_dp1", ao=0.0, top=0.35)


@model
def lib_swim_hoop_dp1():
    B = Builder(); mi = B.mat(material("dp1_hoop_vc")); R = 17; Z = 21
    for k in range(20): a0, a1 = k / 20 * tau, (k + 1) / 20 * tau; rod(B, (math.cos(a0) * R, 0, Z + math.sin(a0) * R), (math.cos(a1) * R, 0, Z + math.sin(a1) * R), 1.5, 6, hx("#F2EEE0") if (k // 2) % 2 else hx("#E0603C"), mi)
    for k in range(8): a = k / 8 * tau + 0.2; lathe(B, [(0.001, -2.6), (2.2, -1.4), (2.6, 0), (2.2, 1.4), (0.001, 2.6)], 8, hx("#F0C04A"), mi, c=(math.cos(a) * R, 0, Z + math.sin(a) * R))
    for s in (-1, 1): rod(B, (s * 9, 0, 6.6), (s * 11, 0, 0), 0.5, 5, hx("#5A666A"), mi); lathe(B, [(4, -0.4), (4, 1.6), (2, 2.4), (0.001, 2.4)], 10, hx("#5A666A"), mi, c=(s * 11, 0, 0))
    B.finish("lib_swim_hoop_dp1", ao=0.1, top=0.3)


@model
def lib_dive_board_dp1():
    rnd = random.Random(SEEDP + 29); B = Builder(); wd = B.mat(material("dp1_board_w", wood("dp1_board_w", 8, "#8A6A48", "#5A4430", "#6E7A5C"))); mi = B.mat(material("dp1_board_vc"))
    for s in (-1, 1): B.cyl((s * 15, 0, -1), 1.6, 1.3, 38, 8, hx("#6A5238"), mi); torus(B, (s * 15, 0, 6), 1.9, 0.5, 10, 4, hx("#C9B78A"), mi)
    bx(B, (0, 0, 23), (32, 2.2, 21), WHITE, wd, bevel=0.5, segs=2, uvs=0.05); bx(B, (0, -1.4, 23), (27, 0.6, 16), hx("#27484E"), mi, bevel=0.2); bx(B, (0, 0, 35.4), (36, 4.4, 2.0), hx("#6A5238"), mi, bevel=0.5)
    for r in range(5): z = 28.6 - r * 2.8; [B.quad([(x, -1.85, z), (x + w, -1.85, z), (x + w, -1.85, z + 0.9), (x, -1.85, z + 0.9)], hx("#E6EEDC") if r else hx("#F2C25A"), mi) for x, w in ((-12, 1.6), (-9, rnd.uniform(5, 9)), (6, 5))]
    torus(B, (0, -1.0, 36.8), 4.2, 0.9, 18, 5, hx("#C8A24A"), mi, axis=(0, 1, 0)); lathe(B, [(0.001, -0.6), (3.6, -0.6)], 16, hx("#8FD8DC"), mi, c=(0, 0, 0)) if False else B.quad([(-3, -1.0, 34.2), (3, -1.0, 34.2), (3, -1.0, 39.4), (-3, -1.0, 39.4)], hx("#8FD8DC"), mi)
    rod(B, (-14, -1.2, 12.4), (14, -1.2, 11.6), 0.5, 5, hx("#C9B78A"), mi); [B.blob((x, -1.6, 11), (1.4, 1.0, 1.4), 1, 1.0, hx("#F2D8C8"), mi, rnd, amp=0.2, uvs=0.5) for x in (-9, 0, 9)]
    B.finish("lib_dive_board_dp1", ao=0.2, top=0.3)


def crate(name, opened):
    rnd = random.Random(SEEDP + 31); B = Builder(); wd = B.mat(material(name + "_w", wood(name + "_w", 11, "#8A7250", "#55432E", "#6C8A6A"))); mi = B.mat(material(name + "_vc")); IR = hx("#6A5A4A"); S, H = 19.0, 17.0; n0 = set(B.bm.verts)
    def face(o, u, n):                                                # five boards with dark gaps, a frame and a brace
        o, u, n = Vector(o), Vector(u), Vector(n); up = Vector((0, 0, 1)); q = lambda a, b, c, d, off, col, m, uv: B.quad([o + u * a + up * b + n * off, o + u * c + up * b + n * off, o + u * c + up * d + n * off, o + u * a + up * d + n * off], col, m, uv)
        q(-S / 2, 0.6, S / 2, H, -0.5, (0.05, 0.05, 0.05, 1), mi, None)
        for k in range(5):
            if opened and k == 4 and n.y < -0.5: continue
            z = 0.8 + k * (H - 1) / 5; g = rnd.uniform(0.78, 1.05); q(-S / 2, z, S / 2, z + (H - 1) / 5 - 0.45, 0.0, (g, g, g, 1), wd, [(0, k / 6), (1, k / 6), (1, (k + 1) / 6), (0, (k + 1) / 6)])
        for a in (-S / 2 + 1.1, S / 2 - 1.1): rod(B, o + u * a + up * 0.6 + n * 0.5, o + u * a + up * H + n * 0.5, 1.15, 4, (0.52, 0.42, 0.30, 1), mi)
        rod(B, o + u * (-S / 2 + 1.5) + up * 1.6 + n * 0.5, o + u * (S / 2 - 1.5) + up * (H - 1.6) + n * 0.5, 0.95, 4, (0.46, 0.37, 0.26, 1), mi)
    for a in range(4): t = a * math.pi / 2; n = (round(math.sin(t)), -round(math.cos(t)), 0); face((n[0] * S / 2, n[1] * S / 2, 0), (round(math.cos(t)), round(math.sin(t)), 0), n)
    if not opened:
        for k in range(5): g = rnd.uniform(0.80, 1.05); y = -S / 2 + 0.2 + k * (S - 0.4) / 5; bx(B, (0, y + 1.75, H + 0.5), (S + 0.8, 3.4, 1.0), (g * 0.9, g, g * 0.86, 1), wd, bevel=0.2, uvs=0.5)
        for a in range(4): t = a * math.pi / 2 + math.pi / 4; bx(B, (math.cos(t) * S * 0.685, math.sin(t) * S * 0.685, H - 1.2), (3.4, 3.4, 3.4), IR, mi, bevel=0.3)
    else:
        B.quad([(-S / 2 + 1, -S / 2 + 1, H * 0.55), (S / 2 - 1, -S / 2 + 1, H * 0.55), (S / 2 - 1, S / 2 - 1, H * 0.55), (-S / 2 + 1, S / 2 - 1, H * 0.55)], (0.62, 0.56, 0.40, 1), mi)
        for k in range(3): n1 = set(B.bm.verts); bx(B, (0, 0, 0), (S, 3.4, 1.0), (0.9, 1, 0.86, 1), wd, bevel=0.2, uvs=0.5); a = 0.3 + k * 0.7; moved(B, n1, lambda p, a=a, k=k: Vector((p.x * math.cos(a) - p.y * math.sin(a) + 11 - k * 9, p.x * math.sin(a) + p.y * math.cos(a) - 14 + k * 1.5, p.z + 0.6 + k * 0.5)))
    if not opened: moved(B, n0, lambda p: Vector((p.x, p.y * 0.997 - p.z * 0.07, p.z * 0.997 + p.y * 0.07 - 0.9)))
    pts = [Vector((rnd.uniform(-S / 2, S / 2), -S / 2 - 0.4 - z * 0.05, z)) for z in [rnd.uniform(1, H - 2) for _ in range(20)]] + [Vector((sx * (S / 2 + 0.3), rnd.uniform(-8, 8), rnd.uniform(1, H - 2))) for sx in (-1, 1) for _ in range(8)]
    barnacles(B, pts, 12, mi, rnd, 0.5, (0.5, 1.0))
    if not opened: crust(B, [Vector((rnd.uniform(-7, 7), rnd.uniform(-7, 7), H - 1.4)) for _ in range(8)], 3, mi, rnd, 1, (1.1, 1.9))
    for k in range(6): r = rnd.uniform(1.2, 3.0); a = rnd.uniform(0, tau); B.blob((math.cos(a) * 11, math.sin(a) * 11, 0), (r * 1.7, r * 1.2, r * 0.55), 1, 1.0, hx("#C9BE98"), mi, rnd, amp=0.3, uvs=0.5)
    for k in range(4): weed(B, (rnd.uniform(-10, 10), S / 2 + 1.5, -0.4), rnd.uniform(6, 13), 0.9, mi, hx("#4F8E62"), (rnd.uniform(-0.3, 0.3), 0))
    B.finish(name, ao=0.32, top=0.3)
@model
def lib_sea_crate_dp1(): crate("lib_sea_crate_dp1", False)
@model
def lib_sea_crate_open_dp1(): crate("lib_sea_crate_open_dp1", True)


@model
def lib_dive_sign_dp1():
    rnd = random.Random(SEEDP + 33); B = Builder(); mi = B.mat(material("dp1_sign_vc")); wd = B.mat(material("dp1_sign_w", wood("dp1_sign_w", 13, "#9A7E58", "#5E4A34", "#6C8A6A"))); ST, YE = hx("#5A686C"), hx("#EDB43C")
    lathe(B, [(6.4, -0.4), (6.6, 1.6), (4.4, 3.0), (1.2, 3.6)], 12, hx("#6E7672"), mi); B.cyl((0, 0, 3), 1.05, 0.95, 27, 8, ST, mi)
    n0 = set(B.bm.verts); bx(B, (0, -1.6, 23), (24, 1.8, 12), WHITE, wd, bevel=0.5, segs=2, uvs=0.05); bx(B, (0, -2.7, 23), (21, 0.4, 9.4), hx("#2B4F58"), mi, bevel=0.1)
    B.quad([(-9.2, -3.0, 20.4), (-3.6, -3.0, 20.4), (-3.6, -3.0, 26.0), (-9.2, -3.0, 26.0)], hx("#D8533C"), mi); B.quad([(-9.2, -3.05, 25.2), (-8.4, -3.05, 26.0), (-3.6, -3.05, 21.2), (-4.4, -3.05, 20.4)], hx("#F4EFE2"), mi)   # the diver's flag
    for r in range(3): B.quad([(-1.6, -3.0, 25.2 - r * 2.2), (-1.6 + (10.4, 8.2, 9.4)[r], -3.0, 25.2 - r * 2.2), (-1.6 + (10.4, 8.2, 9.4)[r], -3.0, 26.0 - r * 2.2), (-1.6, -3.0, 26.0 - r * 2.2)], hx("#E6EEDC"), mi)
    moved(B, n0, lambda p: Vector((p.x * 0.998 + (p.z - 23) * 0.06, p.y, p.z - p.x * 0.06)))
    lathe(B, [(0.001, 29.4), (2.6, 30.2), (3.2, 32.4), (2.6, 34.6), (0.001, 35.4)], 12, lambda i, k: YE if k % 2 else hx("#F4EFE2"), mi); rod(B, (0, 0, 28), (0, 0, 30), 0.5, 5, ST, mi)
    for s in (-1, 1): torus(B, (s * 7, -1.6, 29.4), 1.0, 0.3, 8, 4, ST, mi, axis=(1, 0, 0))
    barnacles(B, [Vector((rnd.uniform(-5, 5), rnd.uniform(-5, 0), 2.2)) for _ in range(12)], 7, mi, rnd, 0.5, (0.4, 0.8)); [weed(B, (rnd.uniform(-7, 7), 4, -0.4), rnd.uniform(7, 14), 0.9, mi, hx("#4F8E62"), (rnd.uniform(-0.3, 0.3), 0)) for _ in range(4)]
    B.finish("lib_dive_sign_dp1", ao=0.25, top=0.3)


def paint(name, seed, draw):
    """a rock face leaning back, smoothed by hand, 104 x 66 u, with a painting on it: strips of colour laid on the stone"""
    rnd = random.Random(seed); B = Builder(); rock, mi = mats(B, name, hx("#B9A68A"), hx("#8A7A66"), hx("#CDBD9E"), seed % 97); W, H, NX, NZ = 104.0, 66.0, 26, 16; TILT = 0.62
    def bump(x, z): return 1.5 * noise.noise(Vector((x * 0.045, z * 0.045, seed))) + 0.35 * noise.noise(Vector((x * 0.2, z * 0.2, seed)))
    def S(x, z, off=0.0):                                             # a point of the face: x across, z up the slope
        d = bump(x, z) - off; return Vector((x, d * math.cos(TILT) + z * math.sin(TILT) - 14, z * math.cos(TILT) + 1 + -d * math.sin(TILT) * -1 * 0 + off * math.sin(TILT)))
    edge = lambda x: H * (0.90 + 0.10 * noise.noise(Vector((x * 0.05, seed, 2)))) * (1 - 0.30 * max(0, abs(x) / (W / 2) - 0.72) / 0.28)
    G = [[B.bm.verts.new(S((i / NX - 0.5) * W, edge((i / NX - 0.5) * W) * j / NZ)) for j in range(NZ + 1)] for i in range(NX + 1)]
    for i in range(NX):
        for j in range(NZ):
            f = B.bm.faces.new([G[i][j], G[i + 1][j], G[i + 1][j + 1], G[i][j + 1]]); f.smooth = True; f.material_index = rock; g = 0.94 + 0.10 * noise.noise(Vector((i * 0.4, j * 0.4, seed))); B.facecol[f] = (1.22 * g, 1.16 * g, 1.05 * g, 1)
            for l in f.loops: l[B.uv].uv = (l.vert.co.x * 0.02, l.vert.co.z * 0.02)
    blobs = []
    for k in range(7): x = (k / 6 - 0.5) * (W + 8); t = edge(max(-W / 2, min(W / 2, x))); p = S(x, t); blobs.append(((x, p.y + 11, p.z - 6), (13, 13, 11)))
    for s_ in (-1, 1): blobs += [((s_ * (W / 2 + 4), 6, 12), (10, 18, 18)), ((s_ * (W / 2 + 3), 20, 34), (10, 14, 20)), ((s_ * (W / 2 + 2), -8, 4), (9, 11, 8))]
    blobs += [((0, 40, 20), (W / 2 + 6, 13, 30))]
    V, F = carve(blobs, 2.8, 3200, 0.8, None, seed % 50); add(B, V, F, rock, lambda p, n: (0.60, 0.66, 0.58, 1) if n.z > 0.4 else (0.58, 0.60, 0.58, 1)); crust(B, [v for v in V if v.y < 16 and v.z > 6], 9, mi, rnd, 3, (1.4, 2.8))
    def poly(pts, col, off=0.35):                                     # a painted patch, cut small enough to follow the stone
        n = len(pts); cx, cz = sum(p[0] for p in pts) / n, sum(p[1] for p in pts) / n
        for i in range(n):
            a, b = pts[i], pts[(i + 1) % n]; L = 3
            for q in range(L):
                t0, t1 = q / L, (q + 1) / L; r = [(cx + (a[0] - cx) * t0, cz + (a[1] - cz) * t0), (cx + (a[0] - cx) * t1, cz + (a[1] - cz) * t1), (cx + (b[0] - cx) * t1, cz + (b[1] - cz) * t1), (cx + (b[0] - cx) * t0, cz + (b[1] - cz) * t0)]
                v3 = [S(x, z, off) for x, z in (r if q else [r[0], r[1], r[2]])]
                if (v3[1] - v3[0]).cross(v3[2] - v3[0]).y > 0: v3 = v3[::-1]
                w = 0.90 + 0.16 * rnd.random(); f = B.bm.faces.new([B.bm.verts.new(v) for v in v3]); f.material_index = mi; B.facecol[f] = (col[0] * w, col[1] * w, col[2] * w, 1)
                for l in f.loops: l[B.uv].uv = (0.5, 0.5)
    def line(pts, w, col, off=0.45):
        for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
            d = math.hypot(x1 - x0, z1 - z0) or 1; nx, nz = -(z1 - z0) / d * w / 2, (x1 - x0) / d * w / 2; ex, ez = (x1 - x0) / d * w * 0.25, (z1 - z0) / d * w * 0.25
            v3 = [S(x0 + nx - ex, z0 + nz - ez, off), S(x0 - nx - ex, z0 - nz - ez, off), S(x1 - nx + ex, z1 - nz + ez, off), S(x1 + nx + ex, z1 + nz + ez, off)]
            if (v3[1] - v3[0]).cross(v3[2] - v3[0]).y > 0: v3 = v3[::-1]
            w2 = 0.88 + 0.18 * rnd.random(); f = B.bm.faces.new([B.bm.verts.new(v) for v in v3]); f.material_index = mi; B.facecol[f] = (col[0] * w2, col[1] * w2, col[2] * w2, 1)
            for l in f.loops: l[B.uv].uv = (0.5, 0.5)
    def ring(x, z, r, w, col, n=16, a0=0.0, a1=tau): line([(x + math.cos(a0 + (a1 - a0) * k / n) * r, z + math.sin(a0 + (a1 - a0) * k / n) * r) for k in range(n + 1)], w, col)
    def hand(x, z, s_, col): poly([(x + math.cos(a) * 2.2 * s_, z + math.sin(a) * 2.5 * s_) for a in [k / 7 * tau for k in range(7)]], col); [line([(x + math.cos(a) * 1.8 * s_, z + math.sin(a) * 2.0 * s_), (x + math.cos(a) * 5.0 * s_, z + math.sin(a) * 5.2 * s_)], 1.1 * s_, col) for a in (0.35, 1.05, 1.45, 1.85, 2.3)]
    def fish(x, z, s_, col, d=1): poly([(x + math.cos(a) * 5 * s_ * d, z + math.sin(a) * 2.3 * s_) for a in [k / 10 * tau for k in range(10)]], col); poly([(x - 4.4 * s_ * d, z), (x - 8.2 * s_ * d, z + 2.8 * s_), (x - 7.0 * s_ * d, z), (x - 8.2 * s_ * d, z - 2.8 * s_)], col); poly([(x + 2.6 * s_ * d + math.cos(a) * 0.6 * s_, z + 0.6 * s_ + math.sin(a) * 0.6 * s_) for a in (0, 1.6, 3.1, 4.7)], hx("#2A2420"), 0.6)
    def man(x, z, s_, col, arms=0.8): ring(x, z + 10.5 * s_, 1.4 * s_, 1.4 * s_, col, 8); line([(x, z + 9 * s_), (x, z + 4 * s_)], 1.9 * s_, col); line([(x - 2.4 * s_, z), (x, z + 4.2 * s_), (x + 2.4 * s_, z)], 1.3 * s_, col); line([(x - 4 * s_, z + (7 + 3 * arms) * s_), (x, z + 7.6 * s_), (x + 4 * s_, z + (7 + 3 * arms) * s_)], 1.2 * s_, col)
    draw(poly, line, ring, hand, fish, man); B.finish(name, ao=0.22, top=0.3)
P_WH, P_OC, P_RD, P_BL, P_BK = hx("#FFF6E2"), hx("#E8962A"), hx("#C8402C"), hx("#2478A8"), hx("#2E2622")
@model
def lib_painting_whale_dp1():
    def d(poly, line, ring, hand, fish, man):                         # the great one, and the small boat above it
        body = [(-32, 25), (-26, 33), (-12, 38), (6, 38), (22, 33), (31, 26), (25, 21), (6, 17), (-12, 16), (-26, 19)]; poly(body, P_BL, 0.3); line(body + [body[0]], 1.3, P_WH, 0.5); poly([(29, 26), (40, 35), (43, 30), (38, 26), (43, 20), (39, 17)], P_BL, 0.32); poly([(-6, 18), (2, 8), (6, 17)], P_BL, 0.34)
        for k in range(6): line([(-20 + k * 7, 19), (-17 + k * 7, 23)], 1.0, P_WH, 0.55)
        ring(-22, 28, 1.5, 1.4, P_WH, 8); line([(-34, 47), (-28, 49), (-22, 47), (-16, 49), (-10, 47), (-4, 49), (2, 47), (8, 49), (14, 47), (20, 49), (26, 47), (32, 49)], 1.4, P_WH); poly([(8, 50), (12, 47.6), (24, 47.6), (28, 50.4)], P_RD, 0.6); man(18, 49.6, 0.62, P_RD); hand(-39, 12, 1.0, P_OC); hand(-29, 9, 0.85, P_RD); hand(38, 9, 0.95, P_OC)
    paint("lib_painting_whale_dp1", SEEDP + 41, d)
@model
def lib_painting_school_dp1():
    def d(poly, line, ring, hand, fish, man):                         # a school turning round a sun
        poly([(math.cos(a) * 7, 32 + math.sin(a) * 7) for a in [k / 14 * tau for k in range(14)]], P_OC); [line([(math.cos(a) * 9, 32 + math.sin(a) * 9), (math.cos(a) * 13, 32 + math.sin(a) * 13)], 1.6, P_OC) for a in [k / 10 * tau for k in range(10)]]
        for k in range(9): a = k / 9 * tau; fish(math.cos(a) * 31, 31 + math.sin(a) * 18, 0.95, (P_WH, P_RD, P_WH)[k % 3], 1 if math.sin(a) < 0 else -1)
        for k in range(5): man(-36 + k * 18, 3.5, 0.62, P_BK, 0.9)
    paint("lib_painting_school_dp1", SEEDP + 42, d)
@model
def lib_painting_village_dp1():
    def d(poly, line, ring, hand, fish, man):                         # the village with its well, the rain and the rising sea
        for k, x in enumerate((-34, -17, 17, 34)): poly([(x - 6, 24), (x + 6, 24), (x + 6, 33), (x - 6, 33)], P_OC); poly([(x + math.cos(a) * 6, 33 + math.sin(a) * 6) for a in [q / 6 * math.pi for q in range(7)]], P_RD); poly([(x - 1.6, 24), (x + 1.6, 24), (x + 1.6, 29.5), (x - 1.6, 29.5)], P_BK, 0.6)
        ring(0, 27, 5.5, 1.8, P_WH); ring(0, 27, 2.4, 1.4, P_BL, 10); man(-9, 21, 0.6, P_BK); man(9, 21, 0.6, P_BK)
        for r in range(3): line([(-44 + k * 5.5, 17 - r * 5 + (1.6 if k % 2 else -1.0)) for k in range(17)], 1.7, (P_BL, P_WH, P_BL)[r])
        for k in range(12): x = -40 + k * 7.3; line([(x, 54), (x - 1.8, 47)], 1.1, P_BL)
        ring(30, 50, 0.1, 0.2, P_WH, 3)
    paint("lib_painting_village_dp1", SEEDP + 43, d)


@model
def lib_dive_camp_dp1():
    """COBB's camp against the rock: a patched tarp on driftwood poles, a stove with a pot, a drying line with nets and a wet suit, boxes, a stool"""
    rnd = random.Random(SEEDP + 45); B = Builder(); wd = B.mat(material("dp1_camp_w", wood("dp1_camp_w", 17, "#A08058", "#66502F", "#8A8462"))); mi = B.mat(material("dp1_camp_vc")); POLE, CL, CL2, IR = hx("#9A7A52"), hx("#D9C9A2"), hx("#4C8A92"), hx("#4A5256")
    Pt = lambda u, v: Vector(((u - 0.5) * 62, 20 - v * 40, 33 - 11 * v - 4.5 * math.sin(math.pi * u) * math.sin(math.pi * v) + 1.0 * noise.noise(Vector((u * 5, v * 5, 1)))))
    for i in range(12):
        for j in range(7): q = [Pt(i / 12, j / 7), Pt((i + 1) / 12, j / 7), Pt((i + 1) / 12, (j + 1) / 7), Pt(i / 12, (j + 1) / 7)]; c = CL2 if (3 <= i <= 5 and 1 <= j <= 2) or (8 <= i <= 9 and 3 <= j <= 4) else CL; g = 0.92 + 0.10 * rnd.random(); f = B.quad(q[::-1], (c[0] * g, c[1] * g, c[2] * g, 1), mi); f.smooth = True; f = B.quad([p - Vector((0, 0, 0.3)) for p in q], (c[0] * 0.5, c[1] * 0.5, c[2] * 0.5, 1), mi); f.smooth = True
    for x, y, h in ((-30, 19, 34), (30, 19, 34), (-30, -19, 23), (30, -19, 23)): log(B, (x + 1, y, -2), (x, y, h), 1.2, wd, rnd, 7); rod(B, (x, y, h - 1), (x + (4 if x > 0 else -4) * 2, y + (6 if y > 0 else -8), 0), 0.25, 4, hx("#CFC09A"), mi)
    bx(B, (-16, 9, 3.4), (24, 11, 1.4), hx("#7E6A4A"), wd, bevel=0.3, uvs=0.3); bx(B, (-16, 9, 5.2), (23, 10, 2.4), hx("#4F7E9A"), mi, bevel=0.9, segs=2); bx(B, (-25, 9, 6.6), (5, 8, 1.8), hx("#EFE6D2"), mi, bevel=0.8, segs=2); [B.cyl((x, y, 0), 0.7, 0.7, 3, 6, POLE, mi) for x in (-27, -5) for y in (4, 14)]
    lathe(B, [(4.4, 0), (4.4, 6.6), (3.6, 7.2), (0.001, 7.2)], 12, IR, mi, c=(9, 8, 0)); lathe(B, [(3.0, 7.2), (3.4, 11), (3.2, 11.2), (2.8, 10.6), (0.001, 10.4)], 12, hx("#B4763A"), mi, c=(9, 8, 0)); B.quad([(7, 3.4, 1.6), (11, 3.4, 1.6), (11, 3.4, 4.4), (7, 3.4, 4.4)], (1.0, 0.55, 0.18, 1), mi); rod(B, (12.6, 8, 5), (12.6, 8, 22), 0.9, 6, IR, mi)
    lathe(B, [(3.4, 5.2), (3.6, 6.4), (0.001, 6.6)], 10, hx("#A8623C"), mi, c=(17, -4, 0)); [rod(B, (17 + math.cos(a) * 2.6, -4 + math.sin(a) * 2.6, 5.4), (17 + math.cos(a) * 3.6, -4 + math.sin(a) * 3.6, 0), 0.45, 5, POLE, mi) for a in (0.5, 2.6, 4.7)]
    for x, y, z, s_ in ((24, 12, 5, 10), (24, 11, 13.4, 7), (33, 6, 4, 8)): bx(B, (x, y, z), (s_ * 1.2, s_, s_), (0.95, 0.95, 0.9, 1), wd, bevel=0.4, rot=0.12 * x, uvs=0.4); bx(B, (x, y, z + s_ * 0.2), (s_ * 1.23, s_ * 1.03, 0.9), IR, mi, bevel=0.1, rot=0.12 * x)
    A, C = Vector((-30, -19, 22)), Vector((-68, -10, 24)); log(B, (-68, -10, -2), (-68, -10, 25), 1.1, wd, rnd, 7); L = [A.lerp(C, t) - Vector((0, 0, 3.2 * math.sin(math.pi * t))) for t in [k / 10 for k in range(11)]]; [rod(B, p, q, 0.22, 4, hx("#E2D6B4"), mi) for p, q in zip(L, L[1:])]
    p = L[3]; [B.quad(q, hx("#23333C"), mi) for q in ([p + Vector((-5, 0, 0)), p + Vector((-5, 0, -6)), p + Vector((-2.6, 0, -6)), p + Vector((-2.6, 0, 0))], [p + Vector((2.6, 0, 0)), p + Vector((2.6, 0, -6)), p + Vector((5, 0, -6)), p + Vector((5, 0, 0))])]; bx(B, tuple(p + Vector((0, 0, -5.5))), (5.4, 1.4, 11), hx("#23333C"), mi, bevel=0.5); [bx(B, tuple(p + Vector((x, 0, -14))), (2.2, 1.3, 7), hx("#2E4650"), mi, bevel=0.5) for x in (-1.5, 1.5)]
    for k in range(6):                                                # a net over the line
        q0, q1 = L[6].lerp(L[9], k / 5), L[6].lerp(L[9], k / 5) + Vector((1.5 * math.sin(k * 2), 1.0, -13 - 3 * (k % 2))); rod(B, q0, q1, 0.2, 4, hx("#5F8E86"), mi)
        if k < 5: [rod(B, q0.lerp(q1, t), L[6].lerp(L[9], (k + 1) / 5).lerp(L[6].lerp(L[9], (k + 1) / 5) + Vector((1.5 * math.sin((k + 1) * 2), 1.0, -13 - 3 * ((k + 1) % 2))), t + 0.08), 0.2, 4, hx("#5F8E86"), mi) for t in (0.12, 0.34, 0.56, 0.78)]
    for k in range(3): a = 0.5 + k; lathe(B, [(2.0, 0), (2.0, 11), (1.1, 12.6), (0.001, 13)], 10, hx("#D8A83C") if k % 2 else hx("#C8553E"), mi, c=(-38 - k * 4.4, 14, 0))
    lathe(B, [(5, 0.1), (5.6, 2.2), (4.2, 2.4), (3.8, 0.6), (0.001, 0.5)], 14, hx("#8E8A80"), mi, c=(-6, -24, 0)); [log(B, (-6 + math.cos(a) * 4, -24 + math.sin(a) * 4, 0.8), (-6 - math.cos(a) * 2, -24 - math.sin(a) * 2, 3.6), 0.8, wd, rnd, 6, (0.5, 0.42, 0.36, 1)) for a in (0.2, 2.2, 4.2)]
    B.finish("lib_dive_camp_dp1", ao=0.3, top=0.3)


@model
def lib_foot_trail_dp1():
    B = Builder(); mi = B.mat(material("dp1_foot_vc")); D, R = hx("#B49C72"), hx("#E6D2A6")
    for k in range(12):
        y = 55 - k * 10; s_ = -1 if k % 2 else 1; x = s_ * 3.0 + 7 * math.sin(k * 0.45); a = 0.45 * math.cos(k * 0.45) * 0.3 + s_ * 0.12
        for cx, cy, rx, ry in ((0, -1.6, 1.5, 2.3), (0, 2.6, 1.15, 1.4)):
            c = Vector((x + cx * math.cos(a) - cy * math.sin(a), y + cx * math.sin(a) + cy * math.cos(a), 0)); P = [Vector((math.cos(q / 8 * tau), math.sin(q / 8 * tau), 0)) for q in range(8)]
            for q in range(8): u, v = P[q], P[(q + 1) % 8]; e = lambda p, m, z: Vector((c.x + p.x * rx * m, c.y + p.y * ry * m, z)); B.quad([e(u, 1, 0.42), e(v, 1, 0.42), e(v, 0.05, 0.22), e(u, 0.05, 0.22)], D, mi); B.quad([e(u, 1.35, 0.12), e(v, 1.35, 0.12), e(v, 1, 0.42), e(u, 1, 0.42)], R, mi)
    B.finish("lib_foot_trail_dp1", ao=0.0, top=0.0)


@model
def lib_tide_column_dp1():
    rnd = random.Random(SEEDP + 51); B = Builder(); st, mi = mats(B, "dp1_col", *STONE, 71); TEAL = hx("#4E9C9C")
    bx(B, (0, 0, 1.4), (19, 19, 3.4), (0.84, 0.94, 0.82, 1), st, bevel=0.7, segs=2, uvs=0.5)
    lathe(B, [(8.2, 3), (8.4, 4.6), (7.0, 6.2), (6.2, 7.4), (6.4, 20), (6.0, 38), (5.2, 50), (5.6, 51), (5.6, 52.4), (6.6, 54), (8.8, 57), (9.0, 58.4), (0.001, 58.4)], 18, lambda i, k: (0.98, 1.02, 0.92, 1) if i % 2 else (0.72, 0.82, 0.74, 1), st, uvu=3.0, uvv=0.03)
    for z, r in ((9.5, 6.4), (50.4, 5.5)): torus(B, (0, 0, z), r, 0.8, 18, 5, TEAL, mi)
    for k in range(18): a0, a1 = k / 18 * tau, (k + 1) / 18 * tau; rod(B, pol(a0, 6.6, 29 + 1.6 * math.sin(k * 2.1)), pol(a1, 6.6, 29 + 1.6 * math.sin((k + 1) * 2.1)), 0.6, 4, TEAL, mi)
    bx(B, (0.6, -0.4, 60), (17, 17, 3.6), (0.80, 0.90, 0.78, 1), st, bevel=0.9, segs=2, rot=0.06, uvs=0.5)
    pts = [pol(rnd.uniform(0, tau), 6.7, rnd.uniform(4, 30)) for _ in range(50)]; barnacles(B, pts, 20, mi, rnd, 1, (0.5, 1.0)); crust(B, [pol(rnd.uniform(0, tau), 7, rnd.uniform(3, 56)) for _ in range(30)], 7, mi, rnd, 1, (1.1, 2.0))
    for k in range(6): a = rnd.uniform(0, tau); q = pol(a, 7.6, 57); weed(B, tuple(q), -rnd.uniform(7, 18), 1.0, mi, hx("#4C8456"), (0.05, 0))
    B.finish("lib_tide_column_dp1", ao=0.32, top=0.3)


exec(_RUN)
