# COLOSSEUM+ asset library (CPLUS-WORLD-2, 2026-12-26, "-- cpworld2"): THE MONTAGE NATURE KIT - ORIGINAL trees, undergrowth
# and rocks for the post-credits montage's places (drawn through src/colosseum/plus/intro/CpcWorld.lua, W.lib*), replacing the
# code-built "ball on a stick" trees, stacked-cone pines and noisy-ball boulders. USER 2026-12-26: "In celebisbarea the trees
# are just sphere blobs on top of stick we need these models polished in these areas" + "Check other models in the areas for
# being too primitive as well add detail and polish".
#   * lib_tree_oak_{a,b}_cpw2      old forest trees: a gnarled, leaning trunk with flared roots, branching limbs, mossy bark on
#                                  the up-facing faces, hanging vines, layered leaf clusters (lobed leaf-cluster cards in four
#                                  greens + sun-tipped yellow-greens around a dark inner mass). Height 100.
#   * lib_tree_oak_lod_cpw2        the far-ring LOD (trunk + a few big clusters), same silhouette
#   * lib_tree_pine_{a,b}_cpw2     conifers: a straight tapering trunk, tiers of drooping branches carrying needle fans
#                                  (double-sided), a spire top; coastal pines for the isles / the far shore. Height 100.
#   * lib_tree_snowpine_{a,b}_cpw2 the same with snow loaded on every fan and a snow foot (the rime)
#   * lib_tree_pine_lod_cpw2 / lib_tree_snowpine_lod_cpw2   far-ring LODs
#   * lib_tree_dead_{a,b}_cpw2     dead / charred trees: split, burnt trunks, snapped limbs, char + ash grey (the caldera,
#                                  the ashen steppe). Height 100.
#   * lib_fern_cpw2 / lib_bush_cpw2 / lib_moss_cpw2   undergrowth: an arching fern crown, a leafy shrub, a moss mound
#   * lib_rock_{a,b,c}_cpw2        boulders with strata bands, chipped facets and a lighter cap (NEUTRAL grey: tinted to each
#                                  place's rock colour by the code); radius ~1 (scaled), base at y = -0.2
#   * lib_rock_moss_cpw2           a boulder with a baked moss cap (the grove / steppe / lake, drawn untinted)
#   * lib_rock_hero_cpw2           a finer boulder (4x the facets) for the big rocks near the camera
# Vertex-coloured (light + AO baked; the montage's lit renderer has no textures), flat-shaded facets. Seeded: a run rebuilds
# the same files. Units: code units of the montage, +Y up (Blender Z up). Original geometry from code; no disc data.
#   blender.exe -b --factory-startup --python make_library_models_cpworld2.py -- <outdir> [name,name,...]
import os, sys, json
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])   # PAL, hx, reset, material, Builder, export, model, MODELS, OUT, ONLY
import random
MODELS.clear()
SEED = 2622

BARK, BARK_DK, BARK_LT = hx("#4A3626"), hx("#33251A"), hx("#6A5038")
MOSS, MOSS_LT = hx("#4E6B2C"), hx("#6F8A3A")
LEAF = [hx("#2F5A22"), hx("#3B6E28"), hx("#467A2E"), hx("#2A4F25")]
LEAF_SUN = [hx("#6E9638"), hx("#86A646")]
LEAF_IN = hx("#1C3417")
VINE = hx("#3D5F26")
NEEDLE = [hx("#1F3D2C"), hx("#264A33"), hx("#2D5538")]
NEEDLE_LT = hx("#3E6A43")
PINE_BARK = hx("#5A3E2C")
SNOW, SNOW_SH = hx("#E8EEF6"), hx("#B9C6D8")
CHAR, CHAR_LT, ASH = hx("#1A1614"), hx("#2E2824"), hx("#5E5650")
EMBER = hx("#7A2A10")
ROCK_N, ROCK_N_DK, ROCK_N_LT = hx("#B4B4B4"), hx("#8E8E8E"), hx("#D2D2D2")


def tube(B, pts, rads, seg, colf, mi, rnd, cap_end=True):
    """a bent tube along points pts (Blender coords) with radii rads; colf(face_normal_z, i_along) -> colour"""
    rings = []
    n = len(pts)
    for i in range(n):
        p = Vector(pts[i])
        d = (Vector(pts[min(i + 1, n - 1)]) - Vector(pts[max(i - 1, 0)])).normalized()
        t = Vector((0, 0, 1)) if abs(d.z) < 0.95 else Vector((1, 0, 0))
        u = d.cross(t).normalized(); v = d.cross(u)
        ring = []
        for k in range(seg):
            a = k / seg * math.tau
            r = rads[i] * (1.0 + rnd.uniform(-0.08, 0.08))
            ring.append(B.bm.verts.new(p + (u * math.cos(a) + v * math.sin(a)) * r))
        rings.append(ring)
    faces = []
    for i in range(n - 1):
        for k in range(seg):
            k1 = (k + 1) % seg
            f = B.bm.faces.new((rings[i][k], rings[i][k1], rings[i + 1][k1], rings[i + 1][k]))
            faces.append((f, i))
    if cap_end and rads[-1] > 0.05:
        f = B.bm.faces.new(list(reversed(rings[-1]))); faces.append((f, n - 1))
    B.bm.normal_update()
    for f, i in faces:
        f.normal_update()
        B.tag([f], colf(f.normal.z, i), mi)
        f.smooth = False
    return faces


def bend_path(p0, d, L, steps, rnd, gnarl, droop=0.0):
    pts = [Vector(p0)]
    d = Vector(d).normalized()
    for s in range(steps):
        d = (d + Vector((rnd.uniform(-gnarl, gnarl), rnd.uniform(-gnarl, gnarl), rnd.uniform(-gnarl, gnarl) * 0.5 - droop))).normalized()
        pts.append(pts[-1] + d * (L / steps))
    return pts


def card(B, c, nrm, size, col, mi, rnd, lobes=7):
    """a lobed leaf-cluster card (a cut silhouette, double-sided) centred at c facing nrm"""
    nrm = Vector(nrm).normalized()
    t = Vector((0, 0, 1)) if abs(nrm.z) < 0.9 else Vector((1, 0, 0))
    u = nrm.cross(t).normalized(); v = nrm.cross(u)
    rot = rnd.uniform(0, math.tau)
    ring = []
    for k in range(lobes * 2):
        a = rot + k / (lobes * 2) * math.tau
        r = size * (1.0 if k % 2 == 0 else rnd.uniform(0.66, 0.84)) * rnd.uniform(0.9, 1.08)
        ring.append(Vector(c) + (u * math.cos(a) + v * math.sin(a)) * r + nrm * rnd.uniform(-0.12, 0.12) * size)
    cv = B.bm.verts.new(Vector(c) + nrm * size * 0.15)
    vs = [B.bm.verts.new(p) for p in ring]
    fs = []
    m = len(vs)
    for k in range(m):  # single-sided: the montage renderer draws with culling off
        fs.append(B.bm.faces.new((cv, vs[k], vs[(k + 1) % m])))
    B.tag(fs, col, mi)
    for f in fs: f.smooth = False
    return fs


def fan(B, base, d, L, w, col, mi, rnd, droop=0.35, n=3):
    """a needle fan: a drooping frond along d (pines, ferns); single-sided (culling is off)"""
    d = Vector(d).normalized()
    side = d.cross(Vector((0, 0, 1))).normalized()
    pts = []
    for i in range(n + 1):
        t = i / n
        p = Vector(base) + d * L * t + Vector((0, 0, -droop * L * t * t))
        ww = w * math.sin(min(1.0, t * 1.15) * math.pi * 0.95 + 0.05) * (1.0 - 0.2 * t)
        pts.append((p + side * ww, p - side * ww, p))
    fs = []
    for i in range(n):
        a0, b0, c0 = pts[i]; a1, b1, c1 = pts[i + 1]
        va = [B.bm.verts.new(x) for x in (a0, c0, c1, a1)]
        vb = [B.bm.verts.new(x) for x in (c0, b0, b1, c1)]
        fs.append(B.bm.faces.new(va)); fs.append(B.bm.faces.new(vb))
    B.tag(fs, col, mi)
    for f in fs: f.smooth = False
    return fs


def bark_col(rnd, moss=0.55):
    def f(nz, i):
        if nz > moss and rnd.random() < 0.75: return MOSS if rnd.random() < 0.6 else MOSS_LT
        return (BARK, BARK_DK, BARK_LT)[rnd.randrange(3)]
    return f


def oak(name, seed, lod=False):
    rnd = random.Random(SEED + seed)
    B = Builder(); mi = B.mat(material("cpworld2_vc_oak"))
    seg = 5 if lod else 7
    lean = Vector((rnd.uniform(-0.18, 0.18), rnd.uniform(-0.18, 0.18), 1.0))
    trunk = bend_path((0, 0, -1.5), lean, 52, 3 if lod else 6, rnd, 0.16)
    rads = [5.2 - 2.6 * (i / (len(trunk) - 1)) ** 0.8 for i in range(len(trunk))]
    tube(B, trunk, rads, seg, bark_col(rnd), mi, rnd)
    if not lod:  # flared roots
        for k in range(5):
            a = k / 5 * math.tau + rnd.uniform(-0.3, 0.3)
            d = Vector((math.cos(a), math.sin(a), -0.35))
            pts = bend_path((math.cos(a) * 2.5, math.sin(a) * 2.5, 6.0), d, 14, 3, rnd, 0.15, droop=0.12)
            tube(B, pts, [2.4, 1.6, 0.9, 0.35], 4, bark_col(rnd, 0.4), mi, rnd)
    tips = []
    nl = 4 if lod else 5
    for k in range(nl):  # limbs from the upper trunk, each forking once
        a = k / nl * math.tau + rnd.uniform(-0.4, 0.4)
        j = len(trunk) - 1 - (k % 3)
        p0 = trunk[max(1, j)]
        d = Vector((math.cos(a), math.sin(a), rnd.uniform(0.5, 1.0)))
        L = rnd.uniform(26, 38)
        limb = bend_path(p0, d, L, 2 if lod else 4, rnd, 0.22)
        tube(B, limb, [2.2, 1.6, 1.1, 0.7, 0.45][:len(limb)], 4 if lod else 5, bark_col(rnd), mi, rnd)
        tips.append(limb[-1])
        if not lod and k % 2 == 0:
            mid = limb[len(limb) // 2]
            d2 = Vector((math.cos(a + 0.9), math.sin(a + 0.9), 0.7))
            sub = bend_path(mid, d2, L * 0.55, 3, rnd, 0.25)
            tube(B, sub, [0.9, 0.6, 0.4, 0.25], 4, bark_col(rnd), mi, rnd)
            tips.append(sub[-1])
            if rnd.random() < 0.7:  # a hanging vine off the limb
                vp = Vector(mid) + Vector((rnd.uniform(-2, 2), rnd.uniform(-2, 2), 0))
                L2 = rnd.uniform(14, 26)
                pts = [vp + Vector((math.sin(t * 2.2) * 1.2, math.cos(t * 1.7) * 1.2, -L2 * t)) for t in (0, 0.33, 0.66, 1.0)]
                tube(B, pts, [0.35, 0.3, 0.25, 0.15], 3, lambda nz, i: VINE, mi, rnd)
                for t in (0.5, 1.0):
                    card(B, vp + Vector((0, 0, -L2 * t)), (rnd.uniform(-1, 1), rnd.uniform(-1, 1), 0.3), 1.6, LEAF[rnd.randrange(4)], mi, rnd, lobes=4)
    top = trunk[-1]
    tips.append(Vector(top) + Vector((0, 0, 8)))
    for tp in tips:  # the clusters: a dark inner mass + layered lobed cards, sunlit on top
        R = rnd.uniform(16, 21) * (1.2 if lod else 1.0)
        B.blob((tp.x, tp.y, tp.z - R * 0.35), (R * 0.85, R * 0.85, R * 0.6), 0, 1.0, LEAF_IN, mi, rnd, amp=0.35, smooth=False)
        nc = 4 if lod else 6
        for c in range(nc):
            dz = rnd.uniform(-0.5, 1.0)
            dv = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), dz)).normalized()
            p = Vector(tp) + dv * R * rnd.uniform(0.6, 0.95)
            col = LEAF_SUN[rnd.randrange(2)] if (dv.z > 0.45 and rnd.random() < 0.6) else LEAF[rnd.randrange(4)]
            card(B, p, dv + Vector((0, 0, 0.6)), rnd.uniform(8.5, 11.5) * (1.4 if lod else 1.0), col, mi, rnd, lobes=5)
    B.finish(name, ao=0.5, top=0.28)


def pine(name, seed, snow=False, lod=False):
    rnd = random.Random(SEED + seed)
    B = Builder(); mi = B.mat(material("cpworld2_vc_pine"))
    H = 100.0
    lean = Vector((rnd.uniform(-0.05, 0.05), rnd.uniform(-0.05, 0.05), 1))
    trunk = bend_path((0, 0, -1.5), lean, H * 0.92, 3 if lod else 5, rnd, 0.03)
    rads = [2.6 - 2.3 * i / (len(trunk) - 1) for i in range(len(trunk))]
    tube(B, trunk, rads, 4 if lod else 6, lambda nz, i: PINE_BARK if rnd.random() < 0.7 else BARK_DK, mi, rnd)
    tiers = 5 if lod else 8
    # the dark needle mass inside the fans (the tree reads full from any side; the fans give it its fronded edge)
    B.cyl((lean.x * H * 0.18, lean.y * H * 0.18, H * 0.18), H * 0.2, 0.6, H * 0.78, 6 if lod else 8, LEAF_IN if not snow else NEEDLE[0], mi, cap=False)
    for t in range(tiers):
        q = t / (tiers - 1)
        z = H * (0.22 + 0.72 * q)
        L = H * (0.34 - 0.27 * q) * rnd.uniform(0.9, 1.1)
        nb = (4 if lod else 5) if q < 0.8 else 3
        rot = rnd.uniform(0, math.tau)
        for b in range(nb):
            a = rot + b / nb * math.tau + rnd.uniform(-0.2, 0.2)
            d = Vector((math.cos(a), math.sin(a), 0.1))
            base = Vector((lean.x * z, lean.y * z, z))
            col = NEEDLE[rnd.randrange(3)] if rnd.random() < 0.8 else NEEDLE_LT
            fan(B, base, d, L, L * 0.55, col, mi, rnd, droop=0.32, n=2 if lod else 3)
        if snow:  # the snow load on the tier: a low drift ring over the fans, sagging with them
            B.cyl((lean.x * z, lean.y * z, z - L * 0.22), L * 0.78, L * 0.12, L * 0.3, 6 if lod else 8, SNOW if t % 2 == 0 else SNOW_SH, mi, cap=False)
    tip = Vector((lean.x * H, lean.y * H, H * 1.02))
    B.cyl((tip.x, tip.y, H * 0.9), 2.4, 0.1, H * 0.14, 5, NEEDLE[0], mi)
    if snow:
        B.cyl((tip.x, tip.y, H * 0.97), 1.2, 0.05, H * 0.07, 5, SNOW, mi)
        if not lod: B.blob((0, 0, -2.2), (9, 9, 2.5), 1, 1.0, SNOW, mi, rnd, amp=0.25)
    B.finish(name, ao=0.45, top=0.3)


def dead(name, seed):
    rnd = random.Random(SEED + seed)
    B = Builder(); mi = B.mat(material("cpworld2_vc_dead"))
    def cc(nz, i):
        r = rnd.random()
        if nz > 0.5 and r < 0.35: return ASH
        return CHAR if r < 0.6 else (CHAR_LT if r < 0.92 else EMBER)
    trunk = bend_path((0, 0, -1.5), (rnd.uniform(-0.2, 0.2), rnd.uniform(-0.2, 0.2), 1), 62, 5, rnd, 0.14)
    tube(B, trunk, [4.0, 3.4, 2.8, 2.1, 1.4, 0.9], 6, cc, mi, rnd)
    # the split, snapped top: two jagged shards
    top = trunk[-1]
    for s in (-1, 1):
        B.cyl((top.x + s * 0.5, top.y, top.z - 1), 0.8, 0.05, rnd.uniform(4, 9), 4, CHAR, mi)
    for k in range(5):  # snapped limbs
        a = rnd.uniform(0, math.tau); j = rnd.randrange(2, len(trunk) - 1)
        limb = bend_path(trunk[j], (math.cos(a), math.sin(a), rnd.uniform(0.2, 0.9)), rnd.uniform(10, 24), 3, rnd, 0.3)
        tube(B, limb, [1.2, 0.8, 0.5, 0.25], 4, cc, mi, rnd)
        if rnd.random() < 0.6:
            sub = bend_path(limb[2], (math.cos(a + 1), math.sin(a + 1), 0.6), 7, 2, rnd, 0.3)
            tube(B, sub, [0.4, 0.25, 0.1], 3, cc, mi, rnd)
    for k in range(4):  # charred roots
        a = k / 4 * math.tau + rnd.uniform(-0.3, 0.3)
        pts = bend_path((math.cos(a) * 2, math.sin(a) * 2, 3.5), (math.cos(a), math.sin(a), -0.5), 9, 2, rnd, 0.1)
        tube(B, pts, [1.8, 1.0, 0.3], 4, cc, mi, rnd)
    B.finish(name, ao=0.4, top=0.2)


@model
def lib_tree_oak_a_cpw2(): oak("lib_tree_oak_a_cpw2", 1)
@model
def lib_tree_oak_b_cpw2(): oak("lib_tree_oak_b_cpw2", 2)
@model
def lib_tree_oak_lod_cpw2(): oak("lib_tree_oak_lod_cpw2", 1, lod=True)
@model
def lib_tree_pine_a_cpw2(): pine("lib_tree_pine_a_cpw2", 11)
@model
def lib_tree_pine_b_cpw2(): pine("lib_tree_pine_b_cpw2", 12)
@model
def lib_tree_pine_lod_cpw2(): pine("lib_tree_pine_lod_cpw2", 11, lod=True)
@model
def lib_tree_snowpine_a_cpw2(): pine("lib_tree_snowpine_a_cpw2", 21, snow=True)
@model
def lib_tree_snowpine_b_cpw2(): pine("lib_tree_snowpine_b_cpw2", 22, snow=True)
@model
def lib_tree_snowpine_lod_cpw2(): pine("lib_tree_snowpine_lod_cpw2", 21, snow=True, lod=True)
@model
def lib_tree_dead_a_cpw2(): dead("lib_tree_dead_a_cpw2", 31)
@model
def lib_tree_dead_b_cpw2(): dead("lib_tree_dead_b_cpw2", 32)


@model
def lib_fern_cpw2():  # an arching fern crown: a dozen fronds from a fibrous heart (height ~8)
    rnd = random.Random(SEED + 41)
    B = Builder(); mi = B.mat(material("cpworld2_vc_fern"))
    B.blob((0, 0, -0.4), (1.2, 1.2, 0.8), 1, 1.0, BARK_DK, mi, rnd, amp=0.3)
    for k in range(12):
        a = k / 12 * math.tau + rnd.uniform(-0.2, 0.2)
        up = rnd.uniform(0.6, 1.3)
        fan(B, (0, 0, 0.4), (math.cos(a), math.sin(a), up), rnd.uniform(6, 9), rnd.uniform(1.0, 1.5), LEAF[rnd.randrange(4)] if rnd.random() < 0.8 else LEAF_SUN[0], mi, rnd, droop=0.9)
    B.finish("lib_fern_cpw2", ao=0.5, top=0.3)


@model
def lib_bush_cpw2():  # a leafy shrub: a few woody stems under layered lobed cards (height ~10)
    rnd = random.Random(SEED + 42)
    B = Builder(); mi = B.mat(material("cpworld2_vc_bush"))
    tips = []
    for k in range(5):
        a = rnd.uniform(0, math.tau)
        st = bend_path((0, 0, -0.5), (math.cos(a) * 0.5, math.sin(a) * 0.5, 1), rnd.uniform(5, 8), 2, rnd, 0.2)
        tube(B, st, [0.5, 0.35, 0.2], 4, lambda nz, i: BARK, mi, rnd)
        tips.append(st[-1])
    B.blob((0, 0, 2.5), (4.5, 4.5, 3.2), 1, 1.0, LEAF_IN, mi, rnd, amp=0.3, smooth=False)
    for tp in tips:
        for c in range(3):
            dv = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-0.2, 1))).normalized()
            col = LEAF_SUN[rnd.randrange(2)] if dv.z > 0.5 else LEAF[rnd.randrange(4)]
            card(B, Vector(tp) + dv * rnd.uniform(1.5, 3.0), dv + Vector((0, 0, 0.5)), rnd.uniform(2.6, 3.6), col, mi, rnd, lobes=5)
    B.finish("lib_bush_cpw2", ao=0.5, top=0.3)


@model
def lib_moss_cpw2():  # a moss mound with a few sprigs (radius ~4)
    rnd = random.Random(SEED + 43)
    B = Builder(); mi = B.mat(material("cpworld2_vc_moss"))
    B.blob((0, 0, -0.8), (4, 4, 1.6), 2, 1.0, MOSS, mi, rnd, amp=0.3, smooth=False)
    for k in range(6):
        a = rnd.uniform(0, math.tau); r = rnd.uniform(1, 3.2)
        card(B, (math.cos(a) * r, math.sin(a) * r, 1.0), (0, 0, 1), rnd.uniform(0.8, 1.3), MOSS_LT, mi, rnd, lobes=5)
    B.finish("lib_moss_cpw2", ao=0.4, top=0.3)


def rock(name, seed, moss=False, squash=0.75, sub=2):
    """a boulder: an icosphere carved by planes (chipped facets), strata bands by height, a lighter / mossy cap"""
    rnd = random.Random(SEED + seed)
    B = Builder(); mi = B.mat(material("cpworld2_vc_rock"))
    ret = bmesh.ops.create_icosphere(B.bm, subdivisions=sub, radius=1.0)
    vs = ret["verts"]
    k = rnd.uniform(0, 50)
    cuts = [(Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-0.3, 1))).normalized(), rnd.uniform(0.62, 0.85)) for _ in range(7)]
    for v in vs:
        d = v.co.normalized()
        r = 1.0 + 0.22 * noise.noise(Vector((d.x * 1.9 + k, d.y * 1.9, d.z * 1.9)))
        p = d * r
        for n, off in cuts:  # flatten against the cut planes (cleaved faces)
            h = p.dot(n)
            if h > off: p = p - n * (h - off)
        p.z = p.z * squash
        if p.z < -0.2: p.z = -0.2
        v.co = p
    faces = list({f for v in vs for f in v.link_faces})
    B.bm.normal_update()
    for f in faces:
        f.smooth = False
        f.normal_update()
        z = f.calc_center_median().z
        band = int((z + 1.0) * 7.0 + noise.noise(Vector((f.calc_center_median().x * 2, 0, k))) * 1.5) % 3
        col = (ROCK_N, ROCK_N_DK, ROCK_N_LT)[band]
        if f.normal.z > 0.6:
            col = (MOSS if rnd.random() < 0.6 else MOSS_LT) if moss else ROCK_N_LT
        B.tag([f], col, mi)
    B.finish(name, ao=0.5, top=0.25)


@model
def lib_rock_a_cpw2(): rock("lib_rock_a_cpw2", 51)
@model
def lib_rock_b_cpw2(): rock("lib_rock_b_cpw2", 52, squash=0.6)
@model
def lib_rock_c_cpw2(): rock("lib_rock_c_cpw2", 53, squash=0.95)
@model
def lib_rock_moss_cpw2(): rock("lib_rock_moss_cpw2", 54, moss=True, squash=0.7)
@model
def lib_rock_hero_cpw2(): rock("lib_rock_hero_cpw2", 55, squash=0.8, sub=3)  # the big ones near the camera (320 facets)


LIMIT = 60000   # each file under 64 KB: a bigger model is written as name, name_b, name_c ... at the same origin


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
        nm = name if i == 0 else name.replace("_cpw2", "_%s_cpw2" % "bcdefghijk"[i - 1])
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


manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_cpworld2.py", "seed": SEED,
            "units": "code units of the montage, +Y up", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    for nm, p, tris in export_parts(name):
        manifest["assets"][nm] = {"faces": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_cpworld2_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
