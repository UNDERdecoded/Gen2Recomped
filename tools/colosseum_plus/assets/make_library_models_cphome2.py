# COLOSSEUM+ asset library (CPLUS-HOMECOMING-2, 2026-12-27, "-- cphome2"): the EIGHTEEN LEGENDARY GEMS.
# USER (verbatim): "Make them all elemental and fitting in look to the pokemon themselves if possible and polished high
# detail meshes". One ORIGINAL faceted gem per legendary (LegendGems.GEMS order), shaped and coloured after it:
#   rime     ARTICUNO   ice-shard cluster on a six-armed snowflake, pale-blue core, frost veins
#   storm    ZAPDOS     jagged lightning-bolt gem, white-hot edge veins, spiky feather barbs
#   ember    MOLTRES    flame teardrop, five licking flame tongues, white-gold core
#   magma    GROUDON    basalt chunk split by glowing lava veins, a ruby heart on top
#   tide     KYOGRE     deep-blue water teardrop, swirling cyan water veins, glowing core
#   rose     LATIAS     red / white eon drop, blue triangle crest, pink core
#   azure    LATIOS     blue / white eon drop, red triangle crest, ice-blue core
#   silver   LUGIA      silver feather crystal, blue fin tip, glowing quill + barbs, a sapphire at the quill
#   sky      RAYQUAZA   twisted jade spiral crystal, glowing yellow ring bands, a wind ribbon
#   boulder  REGIROCK   rough boulder gem, seven amber Braille dots on its flat face
#   glacier  REGICE     clear ice brilliant, seven pale-yellow Braille dots on the table
#   iron     REGISTEEL  steel step-cut plate with rivets, seven red Braille dots
#   wish     JIRACHI    gold five-point pillow star, three blue wish tags, glowing rim
#   meteor   DEOXYS     violet crystal core inside an orange / teal DNA double helix, glowing rungs
#   time     CELEBI     curled green leaf crystal, glowing veins, a clear time-dew drop
#   rainbow  HO-OH      rainbow prism (red, orange, gold, green, white facets), gold core, flame crest
#   gene     MEW        pink gene bubble, soft core, floating gene motes, Mew's curling tail
#   psyche   MEWTWO     lavender shell around a dark violet core, psychic veins, Mewtwo's coiled tail
# Each gem: faceted body (flat facets with a baked two-light + specular glint + rim), an inner glow core and emissive veins
# as separate materials (name suffix _body / _shell (translucent) / _glow / _vein) so the game can draw them lit, see-through
# and unlit-bright (plus/legends/GemView). Two LODs: lib_cph2_<key> (high, <= ~1300 tris, < 64 KB) and lib_cph2_<key>_lo,
# plus lib_cph2_<key>_aura: a ring of glowing motes shaped by the element (flakes, sparks, flames, bubbles, leaves, stars).
# Units: 1 BU = 1 field unit; the gem is centred on the origin (it spins / bobs about it), ~6 u tall. FRONT = -Y.
# Original geometry and colours from code; no disc data, no reference image. Seeded: a run rebuilds the same files.
#   blender.exe -b --factory-startup --python make_library_models_cphome2.py -- <outdir> [name,name,...]
import os, sys, json
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])   # PAL, hx, reset, material, Builder, export, model, MODELS, OUT, ONLY
import random
MODELS.clear()
SEED = 2612 + 702
TAU = 2 * math.pi


def gmat(name, kind):
    m = material(name + "_" + kind, None, 0.6 if kind == "shell" else None)
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 0.12 if kind in ("body", "shell") else 0.5
    if kind in ("glow", "vein"):
        try:
            vc = [n for n in m.node_tree.nodes if n.type == "VERTEX_COLOR"][0]
            m.node_tree.links.new(vc.outputs["Color"], bsdf.inputs["Emission Color"])
            bsdf.inputs["Emission Strength"].default_value = 1.0
        except Exception:
            pass
    return m


def mix(a, b, t):
    t = max(0.0, min(1.0, t))
    return tuple(a[k] * (1 - t) + b[k] * t for k in range(4))


def ring(n, r, z, a0=0.0, sx=1.0, sy=1.0, rfn=None):
    pts = []
    for i in range(n):
        a = a0 + TAU * i / n
        rr = r * (rfn(a) if rfn else 1.0)
        pts.append((math.cos(a) * rr * sx, math.sin(a) * rr * sy, z))
    return pts


def lathe(prof, n, alt=False, sx=1.0, sy=1.0, twist=0.0, rfn=None):
    """prof = [(r, z)] bottom -> top; r == 0 is a pole. alt: every other ring offset half a step (triangle facets)."""
    rings = []
    for k, (r, z) in enumerate(prof):
        if r <= 0:
            rings.append([(0.0, 0.0, z)])
        else:
            a0 = (math.pi / n if (alt and k % 2) else 0.0) + twist * z
            rings.append(ring(n, r, z, a0, sx, sy, (lambda a, _z=z: rfn(a, _z)) if rfn else None))
    return rings


def xf(rings, fn):
    return [[fn(*p) for p in r] for r in rings]


def rotx90(x, y, z):  # +Z axis -> -Y (a table that faced up now faces the camera)
    return (x, -z, y)


def earclip(poly):
    """indices of triangles for a simple CCW polygon [(u, v)]"""
    idx = list(range(len(poly)))
    tris = []
    def area2(a, b, c):
        return (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    guard = 0
    while len(idx) > 3 and guard < 4000:
        guard += 1
        ok = False
        for j in range(len(idx)):
            i0, i1, i2 = idx[j - 1], idx[j], idx[(j + 1) % len(idx)]
            a, b, c = poly[i0], poly[i1], poly[i2]
            if area2(a, b, c) <= 1e-9:
                continue
            inside = False
            for k in idx:
                if k in (i0, i1, i2): continue
                p = poly[k]
                if area2(a, b, p) >= 0 and area2(b, c, p) >= 0 and area2(c, a, p) >= 0:
                    inside = True; break
            if not inside:
                tris.append((i0, i1, i2)); idx.pop(j); ok = True; break
        if not ok:
            break
    if len(idx) == 3: tris.append(tuple(idx))
    return tris


def ccw(poly):
    s = sum(poly[i][0] * poly[(i + 1) % len(poly)][1] - poly[(i + 1) % len(poly)][0] * poly[i][1] for i in range(len(poly)))
    return poly if s > 0 else list(reversed(poly))


def offset(poly, d):
    """miter offset of a CCW polygon (d > 0 outward)"""
    out = []
    n = len(poly)
    for i in range(n):
        p0, p1, p2 = poly[i - 1], poly[i], poly[(i + 1) % n]
        e1 = (p1[0] - p0[0], p1[1] - p0[1]); e2 = (p2[0] - p1[0], p2[1] - p1[1])
        l1 = math.hypot(*e1) or 1; l2 = math.hypot(*e2) or 1
        n1 = (e1[1] / l1, -e1[0] / l1); n2 = (e2[1] / l2, -e2[0] / l2)
        m = (n1[0] + n2[0], n1[1] + n2[1]); lm = math.hypot(*m) or 1
        m = (m[0] / lm, m[1] / lm)
        k = d / max(0.35, m[0] * n1[0] + m[1] * n1[1])
        out.append((p1[0] + m[0] * k, p1[1] + m[1] * k))
    return out


class G(Builder):
    def __init__(self, name):
        super().__init__()
        self.name = name
        self.M = {}
        self.kind = {}
        self.rnd = random.Random(SEED + sum(map(ord, name)))

    def m(self, kind):
        if kind not in self.M:
            mi = self.mat(gmat(self.name, kind)); self.M[kind] = mi; self.kind[mi] = kind
        return self.M[kind]

    def surf(self, rings, kind, colfn, smooth=False, tri=True, closed=True, recalc=True):
        """faces between consecutive rings (same count, or a 1-point pole); colfn(face centre Vector) -> rgba"""
        mi = self.m(kind)
        bm = self.bm
        vr = [[bm.verts.new(p) for p in r] for r in rings]
        faces = []
        def add(vs):
            try: faces.append(bm.faces.new(vs))
            except ValueError: pass
        for k in range(len(vr) - 1):
            a, b = vr[k], vr[k + 1]
            if len(a) == 1 and len(b) > 1:
                n = len(b)
                for i in range(n): add((a[0], b[(i + 1) % n], b[i]))
            elif len(b) == 1 and len(a) > 1:
                n = len(a)
                for i in range(n): add((a[i], a[(i + 1) % n], b[0]))
            else:
                n = len(a)
                rng = range(n) if closed else range(n - 1)
                for i in rng:
                    j = (i + 1) % n
                    if tri:
                        add((a[i], a[j], b[i])); add((a[j], b[j], b[i]))
                    else:
                        add((a[i], a[j], b[j], b[i]))
        return self._fin(faces, kind, mi, colfn, smooth, recalc)

    def _fin(self, faces, kind, mi, colfn, smooth, recalc=True):
        if recalc and faces:
            bmesh.ops.recalc_face_normals(self.bm, faces=faces)
        for f in faces:
            f.material_index = mi
            f.smooth = smooth
            self.facecol[f] = colfn(f.calc_center_median()) if callable(colfn) else colfn
        return faces

    def slab(self, outline, layers, mapf, kind, colfn, cap="flat", fan=None, smooth=False):
        """outline [(u, v)]; layers [(offset, w)] (offset < 0 = inset); mapf(u, v, w) -> xyz. Ends capped flat (ear clip)
        or as a fan to a raised centre: fan = (u, v, w_first, w_last)."""
        outline = ccw(outline)
        bm = self.bm
        mi = self.m(kind)
        rings2 = [offset(outline, o) if o else outline for o, _ in layers]
        vr = [[bm.verts.new(mapf(u, v, w)) for (u, v) in r2] for r2, (_, w) in zip(rings2, layers)]
        faces = []
        def add(vs):
            try: faces.append(bm.faces.new(vs))
            except ValueError: pass
        n = len(outline)
        for k in range(len(vr) - 1):
            a, b = vr[k], vr[k + 1]
            for i in range(n):
                j = (i + 1) % n
                add((a[i], a[j], b[i])); add((a[j], b[j], b[i]))
        for end, r2 in ((vr[0], rings2[0]), (vr[-1], rings2[-1])):
            if fan:
                w = fan[2] if end is vr[0] else fan[3]
                c = bm.verts.new(mapf(fan[0], fan[1], w))
                for i in range(n): add((end[i], end[(i + 1) % n], c))
            else:
                for t in earclip(r2): add((end[t[0]], end[t[1]], end[t[2]]))
        return self._fin(faces, kind, mi, colfn, smooth)

    def ball(self, c, r, sub, kind, colfn, smooth=True, squash=(1, 1, 1), noise_amp=0.0, flat=None):
        ret = bmesh.ops.create_icosphere(self.bm, subdivisions=sub, radius=1.0)
        k = self.rnd.uniform(0, 50)
        for v in ret["verts"]:
            d = v.co.normalized()
            s = 1.0 + (noise_amp * noise.noise(Vector((d.x * 1.9 + k, d.y * 1.9, d.z * 1.9))) if noise_amp else 0.0)
            p = Vector((d.x * r * squash[0] * s, d.y * r * squash[1] * s, d.z * r * squash[2] * s))
            if flat and p.y < -flat: p.y = -flat
            v.co = Vector(c) + p
        faces = list({f for v in ret["verts"] for f in v.link_faces})
        return self._fin(faces, kind, self.m(kind), colfn, smooth)

    def tube(self, pts, r, kind, col, sides=3, taper=0.6, tip=None):
        """a thin tube along pts (closed with poles); radius r * (1 - taper * |2t - 1|) or tapering to the end (tip='end')"""
        rings = [[tuple(pts[0])]]
        N = len(pts)
        for i, p in enumerate(pts):
            P = Vector(p)
            t = (Vector(pts[min(i + 1, N - 1)]) - Vector(pts[max(i - 1, 0)]))
            t = t.normalized() if t.length > 1e-6 else Vector((0, 0, 1))
            up = Vector((0, 0, 1)) if abs(t.z) < 0.9 else Vector((1, 0, 0))
            u = t.cross(up).normalized(); v = t.cross(u)
            s = i / max(1, N - 1)
            rr = r * (1.0 - taper * s) if tip == "end" else r * (1.0 - taper * abs(2 * s - 1))
            rr = max(rr, r * 0.12)
            rings.append([tuple(P + (u * math.cos(a) + v * math.sin(a)) * rr) for a in [TAU * q / sides for q in range(sides)]])
        rings.append([tuple(pts[-1])])
        return self.surf(rings, kind, col, smooth=(kind in ("body", "shell")), tri=False)

    def finish_gem(self, name):
        """centre on the bbox, then bake: facets lit by two lights + a specular glint + a rim term; glow / vein unshaded"""
        bm = self.bm
        if bm.verts:
            lo = Vector((min(v.co.x for v in bm.verts), min(v.co.y for v in bm.verts), min(v.co.z for v in bm.verts)))
            hi = Vector((max(v.co.x for v in bm.verts), max(v.co.y for v in bm.verts), max(v.co.z for v in bm.verts)))
            ctr = (lo + hi) / 2
            for v in bm.verts: v.co -= ctr
        bm.normal_update()
        L1 = Vector((0.45, -0.55, 0.70)).normalized(); L2 = Vector((-0.75, -0.25, 0.35)).normalized()
        V = Vector((0.0, -0.75, 0.66)).normalized(); H = (L1 + V).normalized(); H2 = (L2 + V).normalized()
        for fi, f in enumerate(bm.faces):
            base = self.facecol.get(f, (1, 1, 1, 1))
            kind = self.kind.get(f.material_index, "body")
            jit = 1.0 + 0.09 * math.sin(fi * 12.9898) if (kind in ("body", "shell") and not f.smooth) else 1.0
            for l in f.loops:
                if kind in ("glow", "vein"):
                    c = [min(1.0, base[q] * 1.0) for q in range(3)]
                else:
                    nrm = l.vert.normal if f.smooth else f.normal
                    d1 = max(0.0, nrm.dot(L1)); d2 = max(0.0, nrm.dot(L2))
                    sp = max(0.0, nrm.dot(H)) ** 28 + 0.5 * max(0.0, nrm.dot(H2)) ** 40
                    rim = (1.0 - abs(nrm.dot(V))) ** 2.2
                    k = (0.52 + 0.34 * d1 + 0.16 * d2 + 0.22 * rim) * jit
                    gl = 0.55 if kind == "body" else 0.7
                    c = [max(0.0, min(1.0, base[q] * k + sp * gl + rim * 0.08)) for q in range(3)]
                l[self.col] = (c[0], c[1], c[2], base[3])
        me = bpy.data.meshes.new(name)
        bm.to_mesh(me)
        bm.free()
        obj = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(obj)
        for mm in self.mats: me.materials.append(mm)
        return obj


def grad_z(c0, c1, z0, z1):
    return lambda p: mix(c0, c1, (p.z - z0) / (z1 - z0))


def brilliant(n, R, hc, hp, tab=0.55, sx=1.0, sy=1.0, z0=0.0, d=1):
    """a round brilliant: culet pole, pavilion mid ring, girdle (2 rings), crown mid ring, table ring, table pole"""
    if d:
        prof = [(0, z0 - hp), (R * 0.55, z0 - hp * 0.5), (R, z0 - 0.06 * R), (R, z0 + 0.06 * R), (R * (0.5 + tab / 2), z0 + hc * 0.55), (R * tab, z0 + hc), (0, z0 + hc)]
    else:
        prof = [(0, z0 - hp), (R, z0), (R * tab, z0 + hc), (0, z0 + hc)]
    return lathe(prof, n, alt=True, sx=sx, sy=sy)


# ---------------------------------------------------------------------------------------------------------------------
# the gems: g(B, d) with d = 1 (high LOD) or 0 (low LOD)
# ---------------------------------------------------------------------------------------------------------------------
GEMS = {}
def gem(key):
    def deco(fn):
        GEMS[key] = fn
        return fn
    return deco


def shard(B, d, base, top, r, h, kind, colfn, n=6, tilt=(0, 0), twist=0.0):
    """a pointed hexagonal crystal shard from `base` along its tilt"""
    if d:
        prof = [(0, -0.2 * h), (r * 0.85, 0.02 * h), (r, 0.12 * h), (r * 1.04, 0.72 * h), (r * 0.82, 0.84 * h), (0, h)]
    else:
        prof = [(0, -0.15 * h), (r, 0.1 * h), (r, 0.78 * h), (0, h)]
    rings = lathe(prof, n, twist=twist)
    tx, ty = tilt
    def f(x, y, z):
        if tx: y, z = y * math.cos(tx) - z * math.sin(tx), y * math.sin(tx) + z * math.cos(tx)
        if ty: x, z = x * math.cos(ty) + z * math.sin(ty), -x * math.sin(ty) + z * math.cos(ty)
        return (x + base[0], y + base[1], z + base[2])
    return B.surf(xf(rings, f), kind, colfn)


@gem("rime")
def g_rime(B, d):  # ARTICUNO: ice-shard cluster on a six-armed snowflake
    ice, ice2, deep = hx("#D6F4FF"), hx("#F4FCFF"), hx("#6FB4F0")
    col = lambda p: mix(mix(deep, ice, 0.55), ice2, (p.z + 1) / 5)
    shard(B, d, (0, 0, -2.6), None, 1.05, 6.2, "shell", col)
    sides = [(0.9, 0.0, 0.0), (-0.85, 0.3, 2.1), (0.2, -0.9, 4.2), (0.1, 0.95, 1.0), (-0.6, -0.6, 3.1)][: (5 if d else 2)]
    for i, (ox, oy, a) in enumerate(sides):
        tl = math.radians(28 + 6 * (i % 2))
        shard(B, d, (ox, oy, -2.4), None, 0.55 - 0.04 * i, 3.6 - 0.35 * i, "shell", col,
              tilt=(tl * math.sin(a + 1.0), tl * math.cos(a + 1.0)))
    B.ball((0, 0, 0.3), 0.42, 2 if d else 1, "glow", hx("#8EDCFF"), squash=(1, 1, 2.8))
    # the snowflake: six arms (12-point star) as a thin translucent plate round the cluster's waist
    arms = []
    for i in range(12):
        a = TAU * i / 12
        r = 2.55 if i % 2 == 0 else 0.95
        arms.append((math.cos(a) * r, math.sin(a) * r))
    B.slab(arms, [(0, -0.12), (-0.18, 0.0), (0, 0.12)] if d else [(0, -0.1), (0, 0.1)], lambda u, v, w: (u, v, -1.55 + w),
           "shell", lambda p: mix(ice2, deep, 0.25))
    if d:
        for i in range(6):   # frost veins along the arms + side barbs
            a = TAU * i / 6
            ca, sa = math.cos(a), math.sin(a)
            B.tube([(ca * 0.6, sa * 0.6, -1.42), (ca * 2.4, sa * 2.4, -1.42)], 0.07, "vein", hx("#E8FBFF"), sides=3, taper=0.5)
            for s in (-1, 1):
                b = a + s * 0.5
                B.tube([(ca * 1.5, sa * 1.5, -1.42), (ca * 1.5 + math.cos(b) * 0.6, sa * 1.5 + math.sin(b) * 0.6, -1.42)], 0.05, "vein", hx("#E8FBFF"), sides=3, taper=0.3)
        for i in range(3):   # deep-blue frost lines up the main shard (Articuno's blue)
            a = TAU * i / 3 + 0.4
            B.tube([(math.cos(a) * 1.08, math.sin(a) * 1.08, -1.8 + 0.2 * i), (math.cos(a) * 1.12, math.sin(a) * 1.12, 0.6),
                    (math.cos(a + 0.2) * 1.1, math.sin(a + 0.2) * 1.1, 2.0)], 0.06, "vein", hx("#7CC8FF"), sides=3)


@gem("storm")
def g_storm(B, d):  # ZAPDOS: a jagged lightning-bolt gem
    y1, y2, y3 = hx("#FFE04A"), hx("#FFF4A8"), hx("#E09A18")
    bolt = [(-0.2, 3.3), (1.7, 3.3), (0.55, 0.85), (1.75, 0.85), (-0.95, -3.4), (-0.05, -0.35), (-1.35, -0.35)]
    lay = [(-0.4, -0.85), (-0.12, -0.55), (0.0, -0.3), (0.0, 0.3), (-0.12, 0.55), (-0.4, 0.85)] if d else [(-0.3, -0.7), (0, -0.3), (0, 0.3), (-0.3, 0.7)]
    B.slab(bolt, lay, lambda u, v, w: (u, w, v), "body", lambda p: mix(y3, y2, (p.z + 3.4) / 6.7))
    if d:
        ins = ccw(offset(ccw(bolt), -0.42))
        for s in (-1, 1):   # white-hot edge veins on both faces
            pts = [(u, s * 0.87, v) for (u, v) in ins] + [(ins[0][0], s * 0.87, ins[0][1])]
            B.tube(pts, 0.07, "vein", hx("#FFFBE0"), sides=3, taper=0.0)
        for (u, v, a) in ((1.7, 3.3, 0.5), (1.75, 0.85, 0.2), (-1.35, -0.35, 2.9), (-0.2, 3.3, 2.4), (0.55, 0.85, -0.6)):
            ca, sa = math.cos(a), math.sin(a)   # Zapdos' spiky feather barbs: dark-tipped spikes off the bolt's corners
            B.tube([(u, 0, v), (u + ca * 0.9, 0, v + sa * 0.9)], 0.22, "body", hx("#3A3028"), sides=4, taper=0.9, tip="end")
        B.ball((0, 0, 0.2), 0.42, 1, "glow", hx("#FFFFFF"), squash=(1, 1.1, 1))
        for i in range(3):   # little crackle sparks round it
            a = TAU * i / 3 + 0.7
            p0 = Vector((math.cos(a) * 2.2, math.sin(a) * 1.0, -1.6 + 1.4 * i))
            B.tube([tuple(p0), tuple(p0 + Vector((0.3, 0, 0.35))), tuple(p0 + Vector((-0.1, 0, 0.6))), tuple(p0 + Vector((0.25, 0, 0.95)))], 0.06, "vein", hx("#FFF7B0"), sides=3)


@gem("ember")
def g_ember(B, d):  # MOLTRES: a flame teardrop with licking flame tongues
    red, org, gold, wht = hx("#F0361A"), hx("#FF8C1E"), hx("#FFC23A"), hx("#FFF0B0")   # -- cphome2 v2: brighter fire
    n = 18 if d else 8
    prof = [(0, -2.9), (0.95, -2.7), (1.5, -2.15), (1.7, -1.4), (1.6, -0.6), (1.25, 0.1), (0.7, 0.7), (0, 1.0)] if d else [(0, -2.9), (1.5, -2.0), (1.5, -0.6), (0.7, 0.5), (0, 1.0)]
    B.surf(lathe(prof, n, alt=True, twist=0.25), "shell", lambda p: mix(gold, org, (p.z + 2.9) / 3.9))
    B.ball((0, 0, -1.3), 0.85, 2 if d else 1, "glow", wht, squash=(1, 1, 1.25))
    tongues = 5 if d else 3
    for i in range(tongues + 1):   # five licking tongues round the rim + one tall centre flame
        a = TAU * i / tongues
        pts = []
        steps = 7 if d else 4
        for s in range(steps + 1):
            t = s / steps
            if i == tongues:
                rr, aa, z = 0.35 * math.sin(t * 3.0), 2.0 * t, 0.2 + 3.4 * t
            else:
                rr = 1.35 + 0.55 * math.sin(t * 2.2) - 1.2 * t * t
                aa = a + 0.9 * t
                z = -0.9 + (2.6 + 0.5 * (i % 2)) * t
            pts.append((math.cos(aa) * rr, math.sin(aa) * rr, z))
        if i == tongues and not d: break
        B.tube(pts, 0.62 if i == tongues else 0.5, "shell", lambda p: mix(org, red, (p.z - 0.2) / 2.6), sides=5 if d else 4, taper=0.95, tip="end")
    if d:
        for i in range(4):   # bright ember veins inside the drop
            a = TAU * i / 4 + 0.3
            B.tube([(math.cos(a) * 0.4, math.sin(a) * 0.4, -2.2), (math.cos(a + 0.6) * 1.2, math.sin(a + 0.6) * 1.2, -0.8),
                    (math.cos(a + 1.2) * 0.9, math.sin(a + 1.2) * 0.9, 0.8), (math.cos(a + 1.6) * 0.3, math.sin(a + 1.6) * 0.3, 1.9)], 0.07, "vein", hx("#FFE070"), sides=3)


@gem("magma")
def g_magma(B, d):  # GROUDON: a basalt chunk split by glowing lava veins, a ruby heart on top
    bas, red, dk = hx("#3A2622"), hx("#B42E24"), hx("#1E1412")
    def col(p):
        t = 0.5 + 0.5 * noise.noise(Vector((p.x * 0.7, p.y * 0.7, p.z * 0.7 + 5)))
        return mix(mix(dk, bas, t), red, max(0.0, (p.z + 1.0) / 4.0) * 0.55)
    B.ball((0, 0, -0.6), 2.3, 2 if d else 1, "body", col, smooth=False, squash=(1.05, 0.95, 0.9), noise_amp=0.28)
    # ruby heart (Groudon red) on top
    B.surf(xf(brilliant(10 if d else 6, 1.0, 0.55, 0.9, d=d), lambda x, y, z: (x, y, z + 1.55)), "shell",
           lambda p: mix(hx("#FF5A3A"), hx("#A01818"), (1.9 - p.z) / 1.6))
    nv = 7 if d else 3
    rnd = random.Random(SEED + 4)
    for i in range(nv):   # lava veins: random walks hugging the chunk's surface
        a = TAU * i / nv + rnd.uniform(-0.3, 0.3); e = rnd.uniform(-0.7, 0.5)
        pts = []
        for s in range(6 if d else 3):
            dirv = Vector((math.cos(a) * math.cos(e), math.sin(a) * math.cos(e) * 0.95, math.sin(e) * 0.9))
            pts.append(tuple(Vector((0, 0, -0.6)) + dirv * (2.3 * (1.0 + 0.28 * noise.noise(dirv * 1.9)) + 0.08) + Vector((0, 0, 0.0))))
            a += rnd.uniform(-0.45, 0.45); e += rnd.uniform(0.12, 0.3)
        B.tube(pts, 0.12 if d else 0.14, "vein", mix(hx("#FF7A22"), hx("#FFC24A"), i / nv), sides=3 if d else 3, taper=0.7)
    if d:
        B.ball((0, 0, -0.6), 1.4, 1, "glow", hx("#FF6A1A"), squash=(1, 1, 0.8))   # molten heart seen through the cracks


@gem("tide")
def g_tide(B, d):  # KYOGRE: a deep-blue water teardrop with swirling water veins
    deep, mid, light = hx("#1E44B0"), hx("#3C78E0"), hx("#9AD8FF")
    n = 22 if d else 8
    prof = ([(0, -2.6), (0.8, -2.45), (1.45, -2.0), (1.8, -1.25), (1.85, -0.4), (1.6, 0.5), (1.15, 1.35), (0.6, 2.25), (0.22, 2.9), (0, 3.25)]
            if d else [(0, -2.6), (1.6, -1.7), (1.7, -0.2), (0.9, 1.6), (0, 3.25)])
    B.surf(lathe(prof, n, alt=True), "shell", lambda p: mix(deep, light, (p.z + 2.6) / 5.9), smooth=bool(d))
    B.ball((0, 0, -0.7), 0.95, 2 if d else 1, "glow", hx("#8EE4FF"), squash=(1, 1, 1.5))
    if d:
        rad = lambda z: max(0.05, min(1.86, 1.85 - 0.18 * (z + 0.4) ** 2 if z < -0.4 else 1.85 - 0.62 * (z + 0.4)))
        for i in range(3):   # swirling cyan veins from the base up to the tip (Kyogre's glowing lines)
            pts = []
            for s in range(9):
                z = -2.3 + 5.0 * s / 8
                a = TAU * i / 3 + 1.6 * s / 8
                r = rad(z) + 0.04
                pts.append((math.cos(a) * r, math.sin(a) * r, z))
            B.tube(pts, 0.08, "vein", hx("#7AF0FF"), sides=3, taper=0.6)
        for s in (-1, 1):   # two red markings low on the drop (Kyogre's fin lines)
            B.tube([(s * 1.2, -1.36, -1.9), (s * 1.62, -0.98, -1.35), (s * 1.78, -0.55, -0.7)], 0.07, "vein", hx("#FF5A5A"), sides=3)


def eon(B, d, main, acc, coreC):
    """LATIAS / LATIOS: an eon drop (two-tone, swept tip) with a triangle crest on the front"""
    wht = hx("#F6F2F8")
    n = 20 if d else 8
    prof = ([(0, -2.4), (0.9, -2.25), (1.5, -1.75), (1.8, -1.0), (1.75, -0.2), (1.4, 0.7), (0.9, 1.6), (0.45, 2.45), (0, 3.1)]
            if d else [(0, -2.4), (1.6, -1.5), (1.6, 0.0), (0.7, 1.9), (0, 3.1)])
    def bend(x, y, z):   # the tip sweeps back like a jet's tail
        t = max(0.0, (z + 0.5) / 3.6)
        return (x, y + 0.9 * t * t, z)
    def col(p):
        edge = 0.2 * math.sin(math.atan2(p.y, p.x) * 2.0)   # a wavy, wing-like boundary between the two tones
        return main if p.z < -0.1 + edge else wht
    B.surf(xf(lathe(prof, n, alt=True), bend), "shell", col, smooth=bool(d))
    B.ball((0, 0.1, -0.5), 0.95, 2 if d else 1, "glow", coreC, squash=(1, 1, 1.4))
    # the triangle crest on the front (Latias: blue on red, Latios: red on blue)
    tri = [(-0.55, -0.55), (0.55, -0.55), (0.0, 0.45)]
    B.slab(tri, [(0, 0.0), (-0.12, -0.14)] if d else [(0, 0), (0, -0.1)], lambda u, v, w: (u, -1.79 + w, v - 0.55), "vein", acc)
    if d:
        for s in (-1, 1):   # soft white wing streaks
            B.tube([(s * 1.55, -0.6, -0.9), (s * 1.75, 0.1, -0.2), (s * 1.45, 0.8, 0.7)], 0.08, "vein", hx("#FFFFFF"), sides=3)


@gem("eon_rose")
def g_rose(B, d):
    eon(B, d, hx("#E2464E"), hx("#3E86F0"), hx("#FFA2B6"))


@gem("eon_azure")
def g_azure(B, d):
    eon(B, d, hx("#3A66D8"), hx("#F04646"), hx("#A8DCFF"))


@gem("silver")
def g_silver(B, d):  # LUGIA: a silver feather crystal
    sil, sil2, blu = hx("#E6ECF6"), hx("#FFFFFF"), hx("#4A5E9A")
    N = 9 if d else 5
    left, right = [], []
    for i in range(N + 1):
        t = i / N
        z = -3.0 + 6.4 * t
        w = 1.55 * math.sin(math.pi * min(1.0, t * 1.05)) ** 0.8 + 0.05
        left.append((-w * (1.0 + 0.15 * t), z)); right.append((w * (0.75 - 0.1 * t), z))
    outline = [(0.0, -3.4)] + right[1:-1] + [(0.0, 3.5)] + list(reversed(left[1:-1]))
    def mapf(u, v, w):
        return (u, w + 0.18 * (v / 3.4) ** 2 * 3.0 - 0.06 * u * u, v)   # bent along its length, slightly cupped
    lay = [(-0.25, -0.32), (0.0, -0.12), (0.0, 0.12), (-0.25, 0.32)] if d else [(0, -0.2), (0, 0.2)]
    B.slab(outline, lay, mapf, "body", lambda p: mix(blu, mix(sil, sil2, 0.5), (p.z + 3.4) / 2.6) if p.z < -0.8 else sil, fan=(0.0, 0.0, -0.45, 0.45) if d else None)
    if d:
        B.tube([mapf(0, -3.6, -0.42), mapf(0, 0, -0.5), mapf(0, 3.4, -0.4)], 0.11, "vein", hx("#CFE2FF"), sides=3, taper=0.5)
        for i in range(6):   # glowing barbs
            z = -2.2 + 0.85 * i
            for s, wmax in ((-1, 1.4), (1, 1.0)):
                B.tube([mapf(0, z, -0.42), mapf(s * wmax * 0.8, z + 0.55, -0.32)], 0.045, "vein", hx("#E4EEFF"), sides=3, taper=0.6)
    # a sapphire set at the quill (Lugia's blue)
    B.surf(xf(brilliant(8 if d else 6, 0.62, 0.35, 0.55, d=d), lambda x, y, z: (x, y + 0.05, -z - 3.45)), "shell", hx("#3C62D8"))
    B.ball((0, 0.0, -0.4), 0.5, 1, "glow", hx("#D8E8FF"), squash=(1.4, 0.5, 3.0))


@gem("sky")
def g_sky(B, d):  # RAYQUAZA: a twisted jade spiral crystal with glowing yellow ring bands
    jade, dk, lt = hx("#2EA864"), hx("#17683E"), hx("#7CE0A0")
    prof = ([(0, -3.4), (0.55, -3.0), (0.95, -2.3), (1.12, -1.2), (1.18, 0.0), (1.12, 1.2), (0.95, 2.3), (0.55, 3.0), (0, 3.4)]
            if d else [(0, -3.4), (1.0, -2.0), (1.0, 2.0), (0, 3.4)])
    B.surf(lathe(prof, 6, twist=0.42), "body", lambda p: mix(dk, lt, 0.5 + 0.5 * math.sin(math.atan2(p.y, p.x) * 3 + p.z * 1.26)))
    for z in ((-1.6, 0.0, 1.6) if d else (0.0,)):   # yellow ring bands (Rayquaza's markings)
        r = 1.2 - 0.03 * abs(z)
        pts = [(math.cos(TAU * k / 12) * r, math.sin(TAU * k / 12) * r, z + 0.1 * math.sin(TAU * k / 6)) for k in range(13)]
        B.tube(pts, 0.11, "vein", hx("#FFD83A"), sides=3 if d else 3, taper=0.0)
    if d:
        pts, prev = [], None   # the wind ribbon: a thin translucent band spiralling round the crystal
        rings = []
        for s in range(19):
            t = s / 18
            a = TAU * 1.4 * t
            z = -3.0 + 6.0 * t
            r = 1.75 - 0.25 * abs(2 * t - 1)
            c, sn = math.cos(a), math.sin(a)
            rings.append([(c * r, sn * r, z - 0.14), (c * r, sn * r, z + 0.14)])
        B.surf(rings, "shell", lambda p: mix(hx("#C8FFE0"), jade, 0.25), tri=True, closed=False, recalc=False)
        B.ball((0, 0, 0), 0.55, 1, "glow", hx("#B8FFC8"), squash=(1, 1, 3.6))


def regi_dots(B, pts, y, col, r=0.24, d=1):
    for (u, v) in pts:
        B.ball((u, y, v), r, 1, "vein", col, squash=(1, 0.5, 1))


@gem("boulder")
def g_boulder(B, d):  # REGIROCK: a rough boulder gem with seven amber Braille dots
    rock, dk, lt = hx("#B0683E"), hx("#6E3E26"), hx("#D8955E")
    def col(p):
        t = 0.5 + 0.5 * noise.noise(Vector((p.x * 0.9, p.y * 0.9, p.z * 0.9 + 2)))
        return mix(dk, lt, t * 0.8 + 0.1)
    B.ball((0, 0.2, 0), 2.6, 2 if d else 1, "body", col, smooth=False, squash=(1.0, 0.8, 1.15), noise_amp=0.2, flat=1.65)
    dots = [(-0.8, 0.9), (0.0, 0.9), (0.8, 0.9), (0.0, 0.0), (-0.8, -0.9), (0.0, -0.9), (0.8, -0.9)]   # an I (3 / 1 / 3)
    regi_dots(B, dots, -1.68, hx("#FFB04A"), 0.27)
    if d:
        for (u, v, w, z) in ((-1.6, -1.4, 0.9, 1.7), (1.5, -1.2, 1.1, -1.5), (0.4, -1.3, 1.6, 2.2)):
            B.tube([(u, v, z), (u + 0.4, v - 0.1, z - 0.6), (u + 0.1, v - 0.15, z - 1.1)], 0.05, "vein", hx("#E8A060"), sides=3)


@gem("glacier")
def g_glacier(B, d):  # REGICE: a clear ice brilliant with seven pale-yellow Braille dots on its table
    ice, deep = hx("#D4F2FF"), hx("#7EC4EE")
    rings = brilliant(12 if d else 6, 2.6, 1.0, 2.0, tab=0.62, sx=1.0, sy=1.22, d=d)
    B.surf(xf(rings, rotx90), "shell", lambda p: mix(ice, deep, (p.y + 1.0) / 3.0))
    B.ball((0, 0.4, 0), 0.6, 2 if d else 1, "glow", hx("#A8E6FF"), squash=(1, 0.8, 1.2))
    dots = [(math.cos(TAU * k / 6 + math.pi / 2) * 0.9, math.sin(TAU * k / 6 + math.pi / 2) * 0.9) for k in range(6)] + [(0.0, 0.0)]   # a hexagon + centre
    regi_dots(B, dots, -1.03, hx("#FFF4A0"), 0.22)
    if d:
        for k in range(6):   # frost lines across the crown
            a = TAU * k / 6 + math.pi / 6
            B.tube([(math.cos(a) * 1.55, -1.0, math.sin(a) * 1.9), (math.cos(a) * 2.45, -0.15, math.sin(a) * 3.0)], 0.05, "vein", hx("#F0FCFF"), sides=3, taper=0.3)


@gem("iron")
def g_iron(B, d):  # REGISTEEL: a steel step-cut plate with rivets and seven red Braille dots
    st, dk, lt = hx("#8C95A2"), hx("#4C535E"), hx("#DDE3EA")
    def octo(w, h, c):
        return [(w, h - c), (w - c, h), (-w + c, h), (-w, h - c), (-w, -h + c), (-w + c, -h), (w - c, -h), (w, -h + c)]
    if d:
        layers = [(2.2, 2.9, 0.8, 1.3), (2.5, 3.2, 0.9, 0.95), (2.55, 3.25, 0.92, 0.75), (2.55, 3.25, 0.92, 0.55),
                  (2.1, 2.8, 0.78, -0.3), (1.6, 2.3, 0.6, -0.9), (0.9, 1.6, 0.35, -1.25)]
    else:
        layers = [(2.0, 2.7, 0.7, 1.2), (2.5, 3.2, 0.9, 0.7), (1.0, 1.7, 0.4, -1.2)]
    rings = [[(x, -yy, z) for (x, z) in octo(w, h, c)] for (w, h, c, yy) in layers]
    rings = [[(0.0, -layers[0][3], 0.0)]] + rings + [[(0.0, -layers[-1][3], 0.0)]]
    B.surf(rings, "body", lambda p: mix(dk, lt, 0.5 + 0.5 * math.sin(p.x * 1.3 + p.z * 0.7)), tri=False)
    dots = [(0.0, 1.0), (0.0, 0.0), (0.0, -1.0), (-0.9, 0.5), (0.9, 0.5), (-0.9, -0.5), (0.9, -0.5)]   # a column + two pairs
    regi_dots(B, dots, -1.32, hx("#FF4A3A"), 0.23)
    if d:
        for k in range(12):   # rivets round the girdle
            a = TAU * k / 12
            B.ball((math.cos(a) * 2.45, -0.85, math.sin(a) * 3.1), 0.14, 1, "body", lt, smooth=True)
        B.tube([(x, -1.32, z) for (x, z) in octo(1.95, 2.65, 0.68)] + [(1.95, -1.32, 2.65 - 0.68)], 0.05, "vein", hx("#FF8A6A"), sides=3, taper=0.0)


@gem("wish")
def g_wish(B, d):  # JIRACHI: a gold five-point pillow star with three blue wish tags
    gold, pale, dk = hx("#FFD24A"), hx("#FFF2B0"), hx("#D89A20")
    star = []
    for i in range(10):
        a = math.pi / 2 + TAU * i / 10
        r = 3.0 if i % 2 == 0 else 1.25
        star.append((math.cos(a) * r, math.sin(a) * r))
    lay = [(-0.25, -0.5), (0.0, -0.22), (0.0, 0.22), (-0.25, 0.5)] if d else [(0, -0.25), (0, 0.25)]
    B.slab(star, lay, lambda u, v, w: (u, w, v), "body", lambda p: mix(dk, pale, min(1.0, math.hypot(p.x, p.z) / 3.0) * 0.8 + 0.1),
           fan=(0.0, 0.0, -1.05, 1.05))
    B.ball((0, -0.95, 0), 0.32, 1, "glow", hx("#FFFFFF"), squash=(1, 0.6, 1))
    for k in (0, 1, 4):   # wish tags hang from the top three points
        a = math.pi / 2 + TAU * k / 5
        px, pz = math.cos(a) * 2.7, math.sin(a) * 2.7
        B.slab([(-0.28, -1.1), (0.28, -1.1), (0.28, 0.0), (-0.28, 0.0)], [(0, -0.05), (0, 0.05)],
               lambda u, v, w, _x=px, _z=pz, _a=a: (_x + u * math.cos(_a - math.pi / 2) + 0.15 * v * math.cos(_a), w - 0.35, _z + v * 0.9 + 0.3 * math.sin(_a)),
               "body", hx("#5EC4EE"))
    if d:
        out = ccw(offset(ccw(star), -0.32))
        for s in (-1, 1):
            B.tube([(u, s * 0.27, v) for (u, v) in out] + [(out[0][0], s * 0.27, out[0][1])], 0.06, "vein", hx("#FFFBE0"), sides=3, taper=0.0)


@gem("meteor")
def g_meteor(B, d):  # DEOXYS: a violet crystal core inside an orange / teal DNA double helix
    vio, vlt = hx("#7A3CC0"), hx("#C890FF")
    B.surf(xf(brilliant(6 if d else 4, 1.05, 2.4, 2.4, tab=0.25, d=d), lambda x, y, z: (x, y, z * 1.05)), "shell", lambda p: mix(vio, vlt, (p.z + 2.5) / 5.0))
    B.ball((0, 0, 0), 0.6, 1, "glow", hx("#FFB0FF"), squash=(1, 1, 1.8))
    steps = 22 if d else 8
    for s, col in ((0, hx("#F07A2E")), (math.pi, hx("#36B4CC"))):
        pts = []
        for k in range(steps + 1):
            t = k / steps
            a = s + TAU * 1.25 * t
            pts.append((math.cos(a) * 1.75, math.sin(a) * 1.75, -3.0 + 6.0 * t))
        B.tube(pts, 0.2 if d else 0.22, "body", col, sides=5 if d else 3, taper=0.15)
    if d:
        for k in range(1, 10):   # glowing rungs
            t = k / 10
            a = TAU * 1.25 * t
            z = -3.0 + 6.0 * t
            B.tube([(math.cos(a) * 1.6, math.sin(a) * 1.6, z), (-math.cos(a) * 1.6, -math.sin(a) * 1.6, z)], 0.06, "vein", hx("#FFF0FF"), sides=3, taper=0.3)


@gem("time")
def g_time(B, d):  # CELEBI: a curled green leaf crystal with a clear time-dew drop
    g1, g2, g3 = hx("#4EAA38"), hx("#8ED860"), hx("#2E7A28")
    N = 10 if d else 5
    right, left = [], []
    for i in range(1, N):
        t = i / N
        z = -2.9 + 6.2 * t
        w = 2.0 * math.sin(math.pi * t ** 0.85) * (1.0 - 0.15 * t)
        ser = 0.12 * (i % 2) if d else 0.0   # a slightly serrated edge
        right.append((w + ser, z)); left.append((-w - ser, z))
    outline = [(0.0, -3.0)] + right + [(0.0, 3.4)] + list(reversed(left))
    def mapf(u, v, w):
        return (u, w + 0.12 * u * u - 0.35 * math.sin((v + 3.0) / 6.4 * math.pi), v)   # cupped and curled toward the camera
    lay = [(-0.2, -0.22), (0.0, -0.08), (0.0, 0.08), (-0.2, 0.22)] if d else [(0, -0.15), (0, 0.15)]
    B.slab(outline, lay, mapf, "body", lambda p: mix(g3, g2, 0.35 + 0.5 * min(1.0, abs(p.x) / 2.0)), fan=(0.0, 0.0, -0.36, 0.36) if d else None)
    if d:
        B.tube([mapf(0, -3.2, -0.34), mapf(0, 0.0, -0.4), mapf(0, 3.2, -0.3)], 0.1, "vein", hx("#E0FFA0"), sides=3, taper=0.5)
        for i in range(5):
            z = -1.9 + 1.05 * i
            for s in (-1, 1):
                B.tube([mapf(0, z, -0.36), mapf(s * 1.4, z + 0.8, -0.26)], 0.05, "vein", hx("#D0FF90"), sides=3, taper=0.6)
        B.tube([(0, 0.1, -3.0), (0.15, 0.3, -3.6), (0.5, 0.5, -3.85)], 0.14, "body", g3, sides=4, taper=0.5)   # the stem
    # the time-dew drop resting low on the leaf
    dp = mapf(0.45, -1.4, -0.62)
    B.surf(xf(lathe([(0, -0.55), (0.42, -0.4), (0.55, -0.05), (0.35, 0.35), (0, 0.75)] if d else [(0, -0.5), (0.5, -0.1), (0, 0.7)], 12 if d else 6, alt=True),
              lambda x, y, z: (x + dp[0], y + dp[1] - 0.1, z + dp[2])), "shell", hx("#E0FAFF"), smooth=True)
    B.ball((dp[0], dp[1] - 0.1, dp[2] - 0.05), 0.2, 1, "glow", hx("#C8FFF0"))


@gem("rainbow")
def g_rainbow(B, d):  # HO-OH: a rainbow prism with a gold core and a flame crest
    hues = [hx("#E8402E"), hx("#FF8A2A"), hx("#FFD040"), hx("#4CB850"), hx("#F4F4F0"), hx("#FFB030")]
    n = 12 if d else 6
    prof = [(0, -3.2), (1.0, -2.3), (1.7, -1.0), (1.75, -0.8), (1.75, 0.8), (1.7, 1.0), (1.0, 2.0), (0, 2.4)] if d else [(0, -3.2), (1.7, -0.9), (1.7, 0.9), (0, 2.4)]
    B.surf(lathe(prof, n, alt=True), "shell", lambda p: hues[(int(((math.atan2(p.y, p.x) / TAU) % 1.0) * 12) + int((p.z + 3.2) / 1.4)) % 6])
    B.ball((0, 0, -0.3), 0.85, 2 if d else 1, "glow", hx("#FFE8A0"), squash=(1, 1, 1.5))
    for k, (a, h) in enumerate(((0.0, 2.1), (-0.5, 1.6), (0.5, 1.6)) if d else ((0.0, 2.0),)):   # flame crest plumes
        pts = []
        for s in range(6):
            t = s / 5
            pts.append((math.sin(a) * 1.2 * t, -0.2 * t, 2.2 + h * t - 0.3 * t * t + (0.2 * math.sin(t * 4) if k else 0)))
        B.tube(pts, 0.36, "body", lambda p: mix(hx("#FFC23A"), hx("#E8402E"), (p.z - 2.2) / 2.0), sides=5 if d else 4, taper=0.9, tip="end")
    if d:
        for k in range(6):   # refraction streaks down the facets
            a = TAU * k / 6 + 0.26
            B.tube([(math.cos(a) * 1.0, math.sin(a) * 1.0, -2.3), (math.cos(a) * 1.78, math.sin(a) * 1.78, -0.6), (math.cos(a) * 1.78, math.sin(a) * 1.78, 0.6)], 0.045, "vein", hx("#FFFFFF"), sides=3)


@gem("gene")
def g_gene(B, d):  # MEW: a pink gene bubble with Mew's curling tail
    pink, lt = hx("#FFA8CC"), hx("#FFE0EE")
    B.ball((0, 0, 0), 2.3, 3 if d else 1, "shell", lambda p: mix(pink, lt, (p.z + 2.3) / 4.6), smooth=True)
    B.ball((0, 0, 0), 0.95, 2 if d else 1, "glow", hx("#FFD6EA"))
    if d:
        rnd = random.Random(SEED + 151)
        for i in range(6):   # floating gene motes
            v = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))).normalized() * rnd.uniform(1.25, 1.75)
            B.ball(tuple(v), 0.16, 0, "vein", hx("#FFF4FA"))
    pts = []   # the tail: a thin spiral round the bubble, curling at the end
    steps = 16 if d else 6
    for k in range(steps + 1):
        t = k / steps
        a = -0.4 + TAU * 0.85 * t
        r = 2.55 + 0.25 * math.sin(t * math.pi)
        pts.append((math.cos(a) * r, math.sin(a) * r, -1.9 + 3.2 * t))
    tip = Vector(pts[-1])
    for k in range(1, 5 if d else 2):   # the curl
        a = k * 1.3
        pts.append(tuple(tip + Vector((-0.35 * math.sin(a), 0.35 * (1 - math.cos(a)), 0.3 * math.sin(a)))))
    B.tube(pts, 0.16, "body", hx("#F48AB8"), sides=4 if d else 3, taper=0.0)
    B.ball(pts[-1], 0.3, 1, "body", hx("#F48AB8"), squash=(1, 1, 1.25))


@gem("psyche")
def g_psyche(B, d):  # MEWTWO: a lavender shell around a dark violet core, psychic veins, a coiled tail
    lav, lt, dk = hx("#C8B2EC"), hx("#EEE4FF"), hx("#2C1446")
    B.surf(xf(brilliant(8 if d else 6, 1.75, 2.9, 2.9, tab=0.3, sx=1.0, sy=0.9, d=d), lambda x, y, z: (x, y, z * 0.95)), "shell", lambda p: mix(lav, lt, (p.z + 2.8) / 5.6))
    B.surf(xf(brilliant(6 if d else 4, 0.85, 1.4, 1.4, tab=0.2, d=d), lambda x, y, z: (x, y, z)), "body", dk)   # the dark core
    B.ball((0, 0, 0), 0.4, 1, "glow", hx("#B464FF"))
    if d:
        rnd = random.Random(SEED + 150)
        for i in range(3):   # psychic veins crawling up the shell
            a = TAU * i / 3 + 0.5
            pts = []
            for s in range(7):
                z = -2.2 + 4.4 * s / 6
                r = 1.75 * (1 - abs(z) / 2.95) + 0.08
                aa = a + rnd.uniform(-0.25, 0.25)
                pts.append((math.cos(aa) * r, math.sin(aa) * r * 0.9, z))
            B.tube(pts, 0.065, "vein", hx("#C080FF"), sides=3)
    pts = []   # the tail coiled round the lower half, a bulb at its end (Mewtwo's)
    steps = 16 if d else 6
    for k in range(steps + 1):
        t = k / steps
        a = TAU * 1.1 * t
        pts.append((math.cos(a) * (2.1 - 0.3 * t), math.sin(a) * (2.0 - 0.3 * t), -2.4 + 1.6 * t))
    B.tube(pts, 0.22, "body", hx("#7A48B4"), sides=4 if d else 3, taper=0.0)
    B.ball(pts[-1], 0.42, 1, "body", hx("#7A48B4"), squash=(1, 1, 1.3))


# ---- the elemental AURA: a ring of glowing motes shaped by the gem's element (GemView spins it against the gem) ------------
AURA = {"rime": ("flake", "#BDEBFF"), "storm": ("spark", "#FFF28A"), "ember": ("flame", "#FF9A3A"), "magma": ("flame", "#FF6A22"),
        "tide": ("bubble", "#8EE6FF"), "eon_rose": ("diamond", "#FFA8C0"), "eon_azure": ("diamond", "#A8D8FF"), "silver": ("diamond", "#E4EEFF"),
        "sky": ("leaf", "#9CFFB8"), "boulder": ("diamond", "#FFB860"), "glacier": ("flake", "#E4F8FF"), "iron": ("diamond", "#FF7A6A"),
        "wish": ("star", "#FFF0A0"), "meteor": ("diamond", "#E8A8FF"), "time": ("leaf", "#C8FF90"), "rainbow": ("star", "#FFD27A"),
        "gene": ("bubble", "#FFC8E4"), "psyche": ("diamond", "#C890FF")}


def aura(B, key):
    style, colh = AURA[key]
    col = hx(colh)
    for i in range(10):
        a = TAU * i / 10
        r = 3.7 + 0.5 * math.sin(i * 2.3)
        c = Vector((math.cos(a) * r, math.sin(a) * r, -2.4 + 4.8 * ((i * 3) % 10) / 9.0))
        s = 0.28 + 0.08 * math.sin(i * 1.7)
        if style == "flake":
            pts = [(math.cos(TAU * k / 12) * (s * 1.4 if k % 2 == 0 else s * 0.45), math.sin(TAU * k / 12) * (s * 1.4 if k % 2 == 0 else s * 0.45)) for k in range(12)]
            B.slab(pts, [(0, -0.04), (0, 0.04)], lambda u, v, w, _c=c, _a=a: (_c.x + u * math.cos(_a + 1.57), _c.y + u * math.sin(_a + 1.57) + w, _c.z + v), "glow", col)
        elif style == "spark":
            B.tube([tuple(c + Vector((0, 0, -s * 1.6))), tuple(c + Vector((s * 0.6, 0, -s * 0.3))), tuple(c + Vector((-s * 0.5, 0, s * 0.3))), tuple(c + Vector((s * 0.2, 0, s * 1.6)))], s * 0.25, "glow", col, sides=3, taper=0.6)
        elif style == "flame":
            B.surf(xf(lathe([(0, -s), (s * 0.8, -s * 0.4), (s * 0.5, s * 0.6), (0, s * 2.0)], 5), lambda x, y, z, _c=c: (x + _c.x, y + _c.y, z + _c.z)), "glow", col)
        elif style == "bubble":
            B.ball(tuple(c), s * 0.9, 1, "glow", col)
        elif style == "leaf":
            B.slab([(0, -s * 1.4), (s * 0.6, 0), (0, s * 1.4), (-s * 0.6, 0)], [(0, -0.04), (0, 0.04)], lambda u, v, w, _c=c, _a=a: (_c.x + u * math.cos(_a) + w, _c.y + u * math.sin(_a), _c.z + v + 0.3 * u), "glow", col)
        elif style == "star":
            pts = [(math.cos(TAU * k / 8) * (s * 1.5 if k % 2 == 0 else s * 0.4), math.sin(TAU * k / 8) * (s * 1.5 if k % 2 == 0 else s * 0.4)) for k in range(8)]
            B.slab(pts, [(0, -0.05), (0, 0.05)], lambda u, v, w, _c=c, _a=a: (_c.x + u * math.cos(_a + 1.57), _c.y + u * math.sin(_a + 1.57) + w, _c.z + v), "glow", col)
        else:   # diamond: a small octahedron
            gird = [(x + c.x, y + c.y, z) for (x, y, z) in ring(4, s * 0.7, c.z, a)]
            B.surf([[tuple(c + Vector((0, 0, -s * 1.3)))], gird, [tuple(c + Vector((0, 0, s * 1.3)))]], "glow", col)


# one model per gem and LOD
for _key in GEMS:
    def _mk(_k=_key, _d=1):
        B = G("lib_cph2_" + _k)
        GEMS[_k](B, _d)
        B.finish_gem("lib_cph2_" + _k)
    def _mklo(_k=_key):
        B = G("lib_cph2_" + _k + "_lo")
        GEMS[_k](B, 0)
        B.finish_gem("lib_cph2_" + _k + "_lo")
    def _mkaura(_k=_key):
        B = G("lib_cph2_" + _k + "_aura")
        aura(B, _k)
        B.finish_gem("lib_cph2_" + _k + "_aura")
    MODELS["lib_cph2_" + _key] = _mk
    MODELS["lib_cph2_" + _key + "_lo"] = _mklo
    MODELS["lib_cph2_" + _key + "_aura"] = _mkaura


# ---- run -----------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_cphome2.py", "seed": SEED,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    try:
        fn()
        p, tris = export(name)
        manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
    except Exception as e:
        import traceback
        print("ERROR", name, e)
        traceback.print_exc()
with open(os.path.join(OUT, "library_cphome2_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
