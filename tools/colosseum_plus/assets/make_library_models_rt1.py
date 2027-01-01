# COLOSSEUM+ asset library (RT1, 2026-12-30; user: "make the cave entrances look better for sure remodeled", "newly modeled radio
# tower ... spiral staircases", "models composed of primitive objects ... look like squares put together"): ORIGINAL models (no disc
# data, no game art; every shape and texture generated here, seeded):
#   * lib_cave_mouth_<look>_rt1   the roadside cave mouths carved out of ONE mass of rock: a voxel-joined outcrop, bedded ledges and
#                                 weathered noise, an arched tunnel cut through it that runs into the dark, props and a lintel of round
#                                 timber, a plank header, rubble at the foot (sand / red / salt / moss / snow)
#   * lib_radio_tower_rt1         ORRE RADIO: a banded drum tower on a stepped base, four rings of windows, a gallery with a rail, a
#                                 lattice mast with dishes, drums and a beacon on its roof, a porch with a canopy
#   * lib_spiral_stair_rt1        an iron spiral stair, one and a quarter turns, 74 u to the next floor, with its round landing
#   * lib_transmitter_rt1, lib_radio_desk_rt1, lib_tape_rack_rt1   the tower's machines
#   * lib_hauler_wreck_rt1        a desert hauler, half buried: rounded cab, bonnet, wheels, a torn canvas body on hoops
# Origin / size of the mouths = make_library_models_pola.py's (opening 52 x 44 u, its front on the origin, facing -Y).
#   blender.exe -b --factory-startup --python make_library_models_rt1.py -- <outdir> [name,name,...]
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models_mp1.py"), encoding="utf-8").read()
exec(_src.split(chr(10) + "# ---- the models ---")[0])
MODELS.clear()
SEEDRT = 8101
WHITE = hx("#FFFFFF")
W, H = 26.0, 44.0
tau = math.tau


# ---- rock from one mass: blobs -> voxel union -> ledges + noise -> cut -> decimate -------------------------------------------
def tex_rock(name, a, b, c, seed, w=128, h=128):
    """bedded rock: soft bands, a grain, cracks along the beds"""
    img = bpy.data.images.new(name, w, h, alpha=False)
    px = [0.0] * (w * h * 4)
    for y in range(h):
        for x in range(w):
            u, v = x / w * tau, y / h * tau
            P = Vector((math.cos(u) * 1.6, math.sin(u) * 1.6, math.cos(v) * 1.6 + seed)); Q = Vector((math.sin(v) * 1.6, 0, 0))
            n1 = noise.noise(P + Q); n2 = noise.noise((P + Q) * 4.0); n3 = noise.noise((P + Q) * 11.0)
            t = 0.5 + 0.5 * math.sin(v * 5 + n1 * 2.6)
            col = [a[k] * (1 - t) + b[k] * t for k in range(3)]
            m = max(0.0, n1) * 0.9
            col = [col[k] * (1 - m) + c[k] * m for k in range(3)]
            g = 0.92 + 0.16 * n2 + 0.12 * n3
            bed = abs(math.sin(v * 5 + n1 * 2.6 + 0.8))
            if bed < 0.09: g *= 0.72 + bed * 2
            i = (y * w + x) * 4
            for k in range(3): px[i + k] = max(0.0, min(1.0, col[k] * g))
            px[i + 3] = 1.0
    img.pixels = px; img.pack()
    return img


def carve(blobs, voxel, tris, disp, cut=None, seed=0, floor=0.0):
    """-> [(verts, faces)] world mesh of the joined, weathered, cut rock"""
    rnd = random.Random(seed)
    bm = bmesh.new()
    for c, r in blobs:
        ret = bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1.0)
        rz = rnd.uniform(0, tau); k = rnd.uniform(0, 90)
        for v in ret["verts"]:
            d = v.co.normalized()
            # squarish lumps: weathered blocks, not balls
            q = Vector([math.copysign(abs(t) ** 0.62, t) for t in d]) * 0.86
            s = 1 + 0.16 * noise.noise(d * 1.5 + Vector((k, 0, 0)))
            p = Vector((q.x * r[0] * s, q.y * r[1] * s, q.z * r[2] * s))
            p = Vector((p.x * math.cos(rz * 0.12) - p.y * math.sin(rz * 0.12), p.x * math.sin(rz * 0.12) + p.y * math.cos(rz * 0.12), p.z))
            v.co = Vector(c) + p
    me = bpy.data.meshes.new("carve"); bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new("carve", me); bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob; ob.select_set(True)
    def mod(kind, **kw):
        m = ob.modifiers.new("m", kind)
        for k, v in kw.items(): setattr(m, k, v)
        bpy.ops.object.modifier_apply(modifier=m.name)
    mod("REMESH", mode="VOXEL", voxel_size=voxel)
    me = ob.data
    nrm = [v.normal.copy() for v in me.vertices]
    for v, n in zip(me.vertices, nrm):
        p = v.co
        side = max(0.0, 1 - abs(n.z))
        w = noise.noise(p * 0.035 + Vector((seed, 0, 0))) * 5
        bed = (p.z + w) / 8.5
        fr = bed - math.floor(bed)
        ledge = (0.5 - fr) * 2.0 if fr > 0.12 else 1.4 * fr / 0.12 - 0.4       # each bed leans out toward its top, a groove under it
        big = noise.noise(p * 0.055 + Vector((0, seed * 0.7, 0))) * 3.2
        crack = noise.noise(Vector((p.x * 0.11, p.y * 0.11, p.z * 0.02 + seed)))
        cr = -2.2 * max(0.0, 1 - abs(crack) / 0.07)                            # upright cracks
        fine = noise.noise(p * 0.21) * 0.7
        v.co = p + n * ((big + ledge * 1.7 * side + cr * side + fine) * disp)
    if cut:
        cb = bmesh.new(); cut(cb); cm = bpy.data.meshes.new("cut"); cb.to_mesh(cm); cb.free()
        co = bpy.data.objects.new("cut", cm); bpy.context.scene.collection.objects.link(co)
        m = ob.modifiers.new("b", "BOOLEAN"); m.object = co; m.operation = "DIFFERENCE"; m.solver = "EXACT"
        bpy.ops.object.modifier_apply(modifier=m.name)
        bpy.data.objects.remove(co)
    # nothing under the ground
    bm = bmesh.new(); bm.from_mesh(ob.data)
    geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
    bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(0, 0, floor - 5), plane_no=(0, 0, 1), clear_inner=True)
    bm.to_mesh(ob.data); bm.free()
    n = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    if n > tris: mod("DECIMATE", ratio=tris / n)
    bm = bmesh.new(); bm.from_mesh(ob.data); bmesh.ops.triangulate(bm, faces=bm.faces[:]); bm.verts.index_update()
    V = [v.co.copy() for v in bm.verts]; F = [[v.index for v in f.verts] for f in bm.faces]
    bm.free(); bpy.data.objects.remove(ob)
    return V, F


def add(B, V, F, mi, color, uvs=0.016):
    vs = [B.bm.verts.new(v) for v in V]
    fs = []
    for f in F:
        try: fs.append(B.bm.faces.new([vs[i] for i in f]))
        except ValueError: pass
    for f in fs:
        f.material_index = mi; f.smooth = True; f.normal_update()
        n = f.normal; a = (abs(n.x), abs(n.y), abs(n.z))
        c = f.calc_center_median()
        B.facecol[f] = color(c, n) if callable(color) else color
        for l in f.loops:
            p = l.vert.co
            if a[2] > 0.72: l[B.uv].uv = (p.x * uvs, p.y * uvs)
            elif a[0] > a[1]: l[B.uv].uv = (p.y * uvs, p.z * uvs)
            else: l[B.uv].uv = (p.x * uvs, p.z * uvs)
    for e in B.bm.edges:
        if len(e.link_faces) == 2 and e.link_faces[0].smooth and e.calc_face_angle(0) > 0.75: e.smooth = False
    return fs


def log(B, a, b, r, mi, rnd, seg=9, color=WHITE):
    """a round timber: a slightly bent, tapering, knotted trunk with sawn ends"""
    a, b = Vector(a), Vector(b); d = b - a; q = Vector((0, 0, 1)).rotation_difference(d.normalized()); L = d.length
    rings, n = [], 6; k = rnd.uniform(0, 50); bend = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), 0)) * r * 0.35
    for i in range(n + 1):
        t = i / n; ring = []
        for j in range(seg):
            an = j / seg * tau
            rr = r * (1.06 - 0.12 * t) * (1 + 0.10 * noise.noise(Vector((math.cos(an) * 1.3 + k, math.sin(an) * 1.3, t * 4))))
            p = Vector((math.cos(an) * rr, math.sin(an) * rr, t * L)) + bend * math.sin(math.pi * t)
            ring.append(B.bm.verts.new(a + q @ p))
        rings.append(ring)
    fs = []
    for i in range(n):
        for j in range(seg):
            f = B.bm.faces.new([rings[i][j], rings[i][(j + 1) % seg], rings[i + 1][(j + 1) % seg], rings[i + 1][j]]); f.smooth = True
            f.material_index = mi; B.facecol[f] = color
            for l, (u, v) in zip(f.loops, ((j, i), (j + 1, i), (j + 1, i + 1), (j, i + 1))): l[B.uv].uv = (u / seg * 1.5, v / n * L / 40)
            fs.append(f)
    for ring, rev in ((rings[0], True), (rings[-1], False)):
        f = B.bm.faces.new(ring[::-1] if rev else ring); f.material_index = mi; B.facecol[f] = hx("#D8B98A")
        for l in f.loops: l[B.uv].uv = (0.5, 0.5)
    return fs


# ---- the cave mouths -----------------------------------------------------------------------------------------------------------
def mouth(name, a, b, c, seed, look=None):
    rnd = random.Random(seed)
    B = Builder()
    rock = B.mat(material(name + "_rock", tex_rock(name + "_rock", a, b, c, seed % 97)))
    wood = B.mat(material(name + "_bark", tex_planks(name + "_bark", hx("#8E6C4A"), hx("#463222"), seed=seed % 31, boards=5)))
    mi = B.mat(material(name + "_vc"))
    blobs = [((0, 40, 30), (W + 34, 34, 42)), ((6, 70, 20), (W + 22, 26, 38)), ((0, 26, H + 12), (W + 22, 26, 17)), ((6, 44, H + 26), (W + 6, 24, 15))]
    for s in (-1, 1):
        blobs += [((s * (W + 18), 14, 20), (19, 20, 30)), ((s * (W + 36), 26, 10), (20, 24, 24)), ((s * (W + 54), 38, 2), (18, 22, 16)),
                  ((s * (W + 14), 4, 6), (12, 11, 13)), ((s * (W + 26), 34, 44), (17, 22, 15))]
    for _ in range(5):
        s = rnd.choice((-1, 1)); blobs.append(((s * rnd.uniform(W + 6, W + 44), rnd.uniform(6, 40), rnd.uniform(14, 50)), (rnd.uniform(9, 15), rnd.uniform(9, 15), rnd.uniform(8, 13))))
    def cut(cb):   # an arched tunnel, uneven, turning a little as it goes in
        prev = None; seg = 14
        for k in range(8):
            y = -24 + k * 12.0; t = max(0.0, y / 70); ring = []
            for i in range(seg + 1):
                an = math.pi * i / seg
                x = -math.cos(an) * (W - 1.0) * (1 - 0.22 * t); z = -8 if i in (0, seg) else (H - 2) * (0.52 + 0.48 * math.sin(an)) * (1 - 0.14 * t)
                j = 1 + 0.05 * noise.noise(Vector((x * 0.12, y * 0.09, z * 0.12 + seed)))
                ring.append(cb.verts.new((x * j + 9 * t * t, y, z * (j if z > 0 else 1))))
            if prev:
                for i in range(seg): cb.faces.new([prev[i], prev[i + 1], ring[i + 1], ring[i]])
                cb.faces.new([prev[seg], prev[0], ring[0], ring[seg]])
            else: cb.faces.new(ring)
            prev = ring
        cb.faces.new(prev[::-1]); bmesh.ops.recalc_face_normals(cb, faces=cb.faces[:])
    V, F = carve(blobs, 2.3, 4600, 1.0, cut, seed)
    def shade(p, n):
        inside = abs(p.x - 9 * max(0, p.y / 70) ** 2) < W + 1 and p.z < H + 1 and p.y > 3
        if inside:
            t = min(1.0, (p.y - 3) / 40.0); g = (1 - t) ** 1.5 * 0.62 + 0.012
            return (g, g * 0.94, g * 0.88, 1.0)
        if look == "snow" and n.z > 0.45: return (1.5, 1.55, 1.65, 1.0)
        if look == "moss" and n.z > 0.35: return (0.62, 0.80, 0.42, 1.0)
        return (1.0, 1.0, 1.0, 1.0)
    for f in add(B, V, F, rock, shade):
        if look == "snow" and f.normal.z > 0.5 and f.calc_center_median().z > 3 and not (abs(f.calc_center_median().x) < W + 1 and f.calc_center_median().z < H + 1): f.material_index = mi; B.facecol[f] = (0.93, 0.96, 1.0, 1)
    # the floor going in: packed earth that loses the light
    for k in range(7):
        y0, y1 = 0.5 + 10 * k, 0.5 + 10 * (k + 1); g = max(0.012, 0.8 * (1 - k / 5.0) ** 1.6 if k < 5 else 0.012)
        B.quad([(-W, y0, 0.35), (W, y0, 0.35), (W + 9, y1, 0.35), (-W, y1, 0.35)], (a[0] * g, a[1] * g, a[2] * g, 1), mi)
    # round timber: two sets of props, caps, a brace, a plank header, wedges
    for y, s in ((1.5, 1.0), (21.0, 0.92)):
        w, h = (W - 3.0) * s, (H - 5.0) * s; g = 1.0 if y < 5 else 0.34; col = (g, g, g, 1)
        for sd in (-1, 1):
            log(B, (sd * (w + 1.2), y, -2), (sd * (w - 1.6), y, h + 1), 2.5, wood, rnd, color=col)
            log(B, (sd * (w - 1), y - 0.4, h - 12), (sd * (w - 11), y - 0.4, h + 0.5), 1.4, wood, rnd, 7, col)
        log(B, (-w - 5, y, h + 2.6), (w + 5, y, h + 2.2), 2.9, wood, rnd, color=col)
    for i in range(9):   # the planks over the cap
        x = -W + 3 + i * (2 * W - 6) / 8
        bx(B, (x, 4.0, H + 0.6 + rnd.uniform(-0.4, 0.4)), (5.4, 11, 1.0), (0.9, 0.9, 0.9, 1), wood, bevel=0.25, rot=rnd.uniform(-0.05, 0.05), uvs=0.6)
    for sd in (-1, 1):
        torus(B, (sd * (W - 1.9), 1.5, 9), 2.75, 0.45, 12, 5, hx("#4A423C"), mi); torus(B, (sd * (W - 2.6), 1.5, 27), 2.7, 0.45, 12, 5, hx("#4A423C"), mi)
    # rubble at the foot
    for k in range(16):
        s = -1 if k % 2 else 1; r = rnd.uniform(1.6, 5.2)
        x = s * rnd.uniform(W + 3, W + 52); y = rnd.uniform(-15, -3) + abs(x) * 0.12
        B.blob((x, y, -0.4), (r, r * rnd.uniform(0.7, 1.1), r * rnd.uniform(0.6, 0.9)), 2, 1.0, WHITE, rock, rnd, amp=0.45, uvs=0.5)
    if look == "snow":
        for k in range(17):
            x = -W + 2 + k * (2 * W - 4) / 16; L = rnd.uniform(3, 9)
            B.cyl((x, -1.5 + rnd.uniform(0, 3), H + 1 - L), 0.05, 0.9, L, 6, hx("#DDF0FF"), mi)
    if look == "moss":
        for k in range(26):
            x = rnd.uniform(-W, W); y = -2 + rnd.uniform(-1, 3); z = H + rnd.uniform(2, 9); L = rnd.uniform(5, 13); w = rnd.uniform(1.0, 2.0); g = rnd.uniform(0.6, 1.0)
            B.quad([(x - w, y, z), (x + w, y, z), (x + w * 0.3, y - 1.6, z - L), (x - w * 0.3, y - 1.6, z - L)], (0.30 * g, 0.52 * g, 0.22 * g, 1), mi)
            B.quad([(x - w * 0.3, y - 1.6, z - L), (x + w * 0.3, y - 1.6, z - L), (x + w, y, z), (x - w, y, z)], (0.24 * g, 0.42 * g, 0.18 * g, 1), mi)
    B.finish(name, ao=0.34, top=0.3)


@model
def lib_cave_mouth_sand_rt1(): mouth("lib_cave_mouth_sand_rt1", hx("#D2AE82"), hx("#B08C62"), hx("#E2C8A2"), SEEDRT + 1)
@model
def lib_cave_mouth_red_rt1(): mouth("lib_cave_mouth_red_rt1", hx("#B4694A"), hx("#8C4C36"), hx("#CC8A64"), SEEDRT + 2)
@model
def lib_cave_mouth_salt_rt1(): mouth("lib_cave_mouth_salt_rt1", hx("#D8D0C2"), hx("#B4A898"), hx("#EEE8DC"), SEEDRT + 3)
@model
def lib_cave_mouth_moss_rt1(): mouth("lib_cave_mouth_moss_rt1", hx("#8E8A78"), hx("#6A6858"), hx("#A8A48C"), SEEDRT + 4, "moss")
@model
def lib_cave_mouth_snow_rt1(): mouth("lib_cave_mouth_snow_rt1", hx("#8C98A8"), hx("#68747F"), hx("#AEBAC8"), SEEDRT + 5, "snow")


# ---- shared: metal / plaster pictures, lathe, ring helpers ------------------------------------------------------------------------
def tex_plate(name, base, dark, seed, rows=4, cols=4, w=128, h=128, rust=None):
    """riveted plates with worn edges, streaks and rust at the seams"""
    rnd = random.Random(seed); img = bpy.data.images.new(name, w, h, alpha=False); px = [0.0] * (w * h * 4)
    tone = [[rnd.uniform(0.93, 1.05) for _ in range(cols)] for _ in range(rows)]
    for y in range(h):
        r = y * rows // h; fy = (y * rows / h) % 1
        for x in range(w):
            c = x * cols // w; fx = (x * cols / w) % 1
            g = tone[r][c]; n = noise.noise(Vector((x * 0.09, y * 0.03, seed))); g *= 0.95 + 0.1 * n
            e = min(fx, 1 - fx, fy, 1 - fy); mixr = 0.0
            if e < 0.035: g *= 0.62
            elif e < 0.07: g *= 1.12
            if rust: mixr = max(0.0, 0.55 - e * 3.2 + 0.6 * noise.noise(Vector((x * 0.14, y * 0.05, seed + 9)))) * 0.8
            if abs(fx % 0.25 - 0.125) < 0.018 and (abs(fy - 0.11) < 0.02 or abs(fy - 0.89) < 0.02): g *= 0.6
            st = max(0.0, noise.noise(Vector((x * 0.3, seed, 3)))) * (1 - fy) * 0.25; i = (y * w + x) * 4
            for k in range(3):
                v = base[k] * (1 - st) + dark[k] * st
                if rust: v = v * (1 - min(1, mixr)) + rust[k] * min(1, mixr)
                px[i + k] = max(0.0, min(1.0, v * g))
            px[i + 3] = 1.0
    img.pixels = px; img.pack(); return img


def lathe(B, prof, seg, color, mi, c=(0, 0, 0), a0=0.0, a1=tau, uvu=4.0, uvv=0.02, smooth=True, skip=None):
    """prof = [(r, z)] turned round z; skip(i, k) leaves a face out"""
    full = abs(a1 - a0 - tau) < 1e-6; n = seg if full else seg + 1; rings = []
    for r, z in prof:
        rings.append([B.bm.verts.new((c[0] + math.cos(a0 + (a1 - a0) * i / seg) * r, c[1] + math.sin(a0 + (a1 - a0) * i / seg) * r, c[2] + z)) for i in range(n)])
    out = []; run = [0.0]
    for k in range(1, len(prof)): run.append(run[-1] + math.hypot(prof[k][0] - prof[k - 1][0], prof[k][1] - prof[k - 1][1]))
    for k in range(len(prof) - 1):
        for i in range(seg):
            if skip and skip(i, k): continue
            j = (i + 1) % n
            if prof[k][0] < 1e-6 and prof[k + 1][0] < 1e-6: continue
            f = B.bm.faces.new([rings[k][i], rings[k][j], rings[k + 1][j], rings[k + 1][i]]); f.smooth = smooth; f.material_index = mi
            B.facecol[f] = color(i, k) if callable(color) else color
            for l, (u, v) in zip(f.loops, ((i, k), (i + 1, k), (i + 1, k + 1), (i, k + 1))): l[B.uv].uv = (u / seg * uvu, run[v] * uvv)
            out.append(f)
    for e in B.bm.edges:
        if len(e.link_faces) == 2 and e.calc_face_angle(0) > 0.7: e.smooth = False
    return out


def pol(a, r, z): return Vector((math.cos(a) * r, math.sin(a) * r, z))
STEEL, DARK, BRASS, RED = hx("#8A929A"), hx("#33383E"), hx("#C8A050"), hx("#B8402E")


def dish(B, c, axis, R, mi, col=hx("#D8DCDC")):
    """a ribbed bowl on a yoke, its feed horn on three legs"""
    ax = Vector(axis).normalized(); q = Vector((0, 0, 1)).rotation_difference(ax); c = Vector(c); before = set(B.bm.verts)
    prof = [(0.001, 0)] + [(R * t, R * 0.42 * t * t) for t in (0.25, 0.5, 0.75, 1.0)] + [(R * 1.03, R * 0.43), (R * 1.0, R * 0.36), (R * 0.6, R * 0.05), (R * 0.2, -R * 0.10), (0.001, -R * 0.12)]
    lathe(B, prof, 18, lambda i, k: (col[0] * (0.9 if i % 3 == 0 else 1), col[1] * (0.9 if i % 3 == 0 else 1), col[2] * (0.9 if i % 3 == 0 else 1), 1), mi)
    for k in range(3): rod(B, pol(k * tau / 3, R * 0.8, R * 0.3), (0, 0, R * 0.8), R * 0.025, 5, DARK, mi)
    lathe(B, [(0.001, R * 0.86), (R * 0.09, R * 0.84), (R * 0.11, R * 0.72), (R * 0.05, R * 0.7), (0.001, R * 0.7)], 8, STEEL, mi)
    B.cyl((0, 0, -R * 0.42), R * 0.12, R * 0.12, R * 0.32, 8, DARK, mi)
    for v in B.bm.verts:
        if v not in before: v.co = c + q @ v.co


# ---- the radio tower ----------------------------------------------------------------------------------------------------------------
@model
def lib_radio_tower_rt1():
    rnd = random.Random(SEEDRT + 20); B = Builder(); name = "rt1_tower"
    pla = B.mat(material(name + "_plaster", tex_plate(name + "_plaster", hx("#D9CDB4"), hx("#8C7A60"), 5, 3, 5, rust=hx("#A98E6C"))))
    met = B.mat(material(name + "_steel", tex_plate(name + "_steel", hx("#8C9AA2"), hx("#4A5258"), 8, 4, 4, rust=hx("#8A5234"))))
    mi = B.mat(material(name + "_vc"))
    # a stepped round base, the drum in four floors that draw in a little, belts between them
    lathe(B, [(78, -6), (78, 3), (74, 5), (70, 5), (70, 9), (66, 11), (60, 11)], 40, hx("#CFC2A8"), pla)
    R = [56, 52, 48.5, 45.5]; z = 11.0; FL = 58.0
    for fl in range(4):
        r = R[fl]; z0, z1 = z, z + FL; r1 = R[fl] - 1.6; wz0, wz1 = z0 + 24, z0 + 42; nw = 20
        door = fl == 0
        def rat(zz): return r + (r1 - r) * (zz - z0) / FL
        lathe(B, [(r + 3.5, z0), (r + 3.5, z0 + 5), (rat(z0 + 7), z0 + 7), (rat(z0 + 14), z0 + 14)], 40, WHITE, pla)
        lathe(B, [(rat(z0 + 14), z0 + 14), (rat(wz0 - 2), wz0 - 2)], 40, WHITE, pla)
        # window ring: each opening a deep reveal with a steel frame, lit or dark glass
        for w in range(nw):
            a0, a1 = w / nw * tau, (w + 1) / nw * tau; am, pad = (a0 + a1) / 2, (a1 - a0) * 0.2
            for lo, hi in ((a0, a0 + pad), (a1 - pad, a1)):
                f = B.quad([pol(lo, rat(wz0 - 2), wz0 - 2), pol(hi, rat(wz0 - 2), wz0 - 2), pol(hi, rat(wz1 + 2), wz1 + 2), pol(lo, rat(wz1 + 2), wz1 + 2)], WHITE, pla, [(w * 0.2, 0.2), (w * 0.2 + 0.04, 0.2), (w * 0.2 + 0.04, 0.6), (w * 0.2, 0.6)])
            lo, hi = a0 + pad, a1 - pad; rr = rat(wz0) - 4.0
            for za, zb in ((wz0 - 2, wz0), (wz1, wz1 + 2)): B.quad([pol(lo, rat(za), za), pol(hi, rat(za), za), pol(hi, rat(zb), zb), pol(lo, rat(zb), zb)], WHITE, pla)
            lit = rnd.random() < 0.55; gl = (1.0, 0.86, 0.52, 1) if lit else (0.16, 0.24, 0.32, 1)
            B.quad([pol(lo, rr, wz0), pol(hi, rr, wz0), pol(hi, rr, wz1), pol(lo, rr, wz1)], gl, mi)
            for P in ([pol(lo, rat(wz0), wz0), pol(lo, rat(wz1), wz1), pol(lo, rr, wz1), pol(lo, rr, wz0)], [pol(hi, rr, wz0), pol(hi, rr, wz1), pol(hi, rat(wz1), wz1), pol(hi, rat(wz0), wz0)],
                      [pol(lo, rr, wz0), pol(hi, rr, wz0), pol(hi, rat(wz0), wz0), pol(lo, rat(wz0), wz0)][::-1], [pol(lo, rat(wz1), wz1), pol(hi, rat(wz1), wz1), pol(hi, rr, wz1), pol(lo, rr, wz1)][::-1]):
                B.quad(P, hx("#8E8068"), mi)
            rod(B, pol(am, rr + 0.5, wz0), pol(am, rr + 0.5, wz1), 0.55, 5, DARK, mi)
            rod(B, pol(lo, rr + 0.5, (wz0 + wz1) / 2), pol(hi, rr + 0.5, (wz0 + wz1) / 2), 0.45, 5, DARK, mi)
            lathe(B, [(rat(wz0) + 1.6, wz0 - 2.2), (rat(wz0) + 1.6, wz0 - 0.4), (rat(wz0) - 1, wz0 + 0.1)], 2, hx("#C8BA9C"), mi, a0=lo - pad * 0.3, a1=hi + pad * 0.3)
        lathe(B, [(rat(wz1 + 2), wz1 + 2), (rat(z1 - 5), z1 - 5), (r1 + 4.5, z1 - 3), (r1 + 4.5, z1), (R[min(3, fl + 1)], z1)], 40, WHITE, pla)
        if fl == 2: lathe(B, [(r + 0.35, z0 + 15), (r + 0.35, wz0 - 3)], 40, hx("#B8503C"), mi)
        z = z1
    top = z
    # the gallery: a deck on brackets, posts and rails
    lathe(B, [(R[3], top - 2), (62, top + 1), (62, top + 3.5), (0.001, top + 3.6)], 40, hx("#A8AEB2"), met)
    for k in range(20):
        a = k / 20 * tau; rod(B, pol(a, R[3] + 0.5, top - 14), pol(a, 60, top + 1), 1.1, 6, STEEL, mi)
        rod(B, pol(a, 60, top + 3), pol(a, 60, top + 14), 0.6, 6, STEEL, mi)
    for zz, rr in ((top + 14, 0.75), (top + 8.5, 0.4)): torus(B, (0, 0, zz), 60, rr, 40, 6, STEEL, mi)
    # the lantern house + domed roof
    lathe(B, [(30, top + 3.5), (30, top + 8), (28, top + 9), (28, top + 26), (32, top + 27), (32, top + 30)], 24, hx("#C6CCCE"), met)
    lathe(B, [(28.4, top + 13), (28.4, top + 23)], 24, lambda i, k: DARK if i % 3 == 0 else (0.95, 0.8, 0.5, 1), mi, smooth=False)
    lathe(B, [(33, top + 30), (31, top + 34), (24, top + 40), (13, top + 44), (8, top + 45)], 24, hx("#7C4A3C"), met)
    # the lattice mast: three legs drawing in, girts and braces, a ladder
    mz0, mz1 = top + 42, top + 190; N = 9
    def leg(k, t): return pol(k * tau / 3 + 0.4, 11 * (1 - t) + 2.2 * t, mz0 + (mz1 - mz0) * t)
    for k in range(3): rod(B, leg(k, 0), leg(k, 1), 0.95, 6, RED, mi)
    for j in range(N + 1):
        t = j / N; col = RED if j % 2 else hx("#E8E2D6")
        for k in range(3):
            rod(B, leg(k, t), leg((k + 1) % 3, t), 0.5, 5, col, mi)
            if j < N: rod(B, leg(k, t), leg((k + 1) % 3, t + 1 / N), 0.4, 4, col, mi)
    rod(B, (0, 0, mz1), (0, 0, mz1 + 34), 0.8, 6, STEEL, mi)
    for zz in (mz1 + 8, mz1 + 15, mz1 + 22): rod(B, (-7, 0, zz), (7, 0, zz), 0.35, 5, STEEL, mi); rod(B, (0, -7, zz), (0, 7, zz), 0.35, 5, STEEL, mi)
    B.blob((0, 0, mz1 + 33), (2.2, 2.2, 2.2), 2, 1.0, (1.0, 0.25, 0.18, 1), mi, None, amp=0, flat_bottom=False)
    dish(B, pol(-1.2, 15, mz0 + 40), (0.45, -1, 0.25), 13, mi); dish(B, pol(2.4, 14, mz0 + 70), (-0.9, 0.5, 0.2), 10, mi); dish(B, pol(0.4, 12, mz0 + 98), (1, 0.4, 0.1), 7.5, mi)
    dish(B, (40, -28, top + 18), (0.7, -0.7, 0.8), 11, mi); rod(B, (40, -28, top + 3), (40, -28, top + 14), 1.4, 8, DARK, mi)
    dish(B, (-42, 22, top + 17), (-0.8, 0.3, 0.9), 9, mi); rod(B, (-42, 22, top + 3), (-42, 22, top + 14), 1.3, 8, DARK, mi)
    # the porch (facing -Y): steps, a deep doorway with a fan light, a curved canopy on struts, the call letters' board
    for k in range(4): lathe(B, [(26 - k * 4, 2.6 * k), (26 - k * 4, 2.6 * (k + 1)), (0.001, 2.6 * (k + 1))], 18, hx("#C4B698"), mi, c=(0, -62, 0), a0=math.pi, a1=tau)
    for sd in (-1, 1): bx(B, (sd * 16, -61, 34), (7, 13, 46), WHITE, pla, bevel=1.4, segs=2, uvs=0.5); rod(B, (sd * 14, -68, 48), (sd * 14, -80, 60), 0.8, 6, STEEL, mi)
    bx(B, (0, -60, 60), (42, 14, 8), WHITE, pla, bevel=1.6, segs=2, uvs=0.5)
    B.quad([(-12.5, -56.5, 11), (12.5, -56.5, 11), (12.5, -56.5, 57), (-12.5, -56.5, 57)], (0.05, 0.05, 0.06, 1), mi)
    for sd in (-1, 1): bx(B, (sd * 9.6, -58, 30), (5.8, 1.6, 38), hx("#5A6E72"), met, bevel=0.4, segs=1); B.quad([(sd * 9.6 - 2, -59, 32), (sd * 9.6 + 2, -59, 32), (sd * 9.6 + 2, -59, 45), (sd * 9.6 - 2, -59, 45)], (1, 0.88, 0.58, 1), mi)
    lathe(B, [(30, 0), (30, 2.4), (22, 5), (0.001, 6)], 16, hx("#7C4A3C"), met, c=(0, -60, 61), a0=math.pi, a1=tau)
    bx(B, (0, -66, 72), (46, 2.5, 11), hx("#2E3E46"), mi, bevel=0.6)
    for k in range(5): torus(B, (0, -67.6, 72), 1.6 + k * 0.0 + 2.6 * k * 0.55, 0.32, 14, 4, (1.0, 0.78, 0.35, 1), mi, axis=(0, 1, 0)) if k < 3 else None
    for sd in (-1, 1):
        for k in range(3): rod(B, (sd * (10 + k * 4), -67.4, 69), (sd * (10 + k * 4), -67.4, 75), 0.5, 5, (1.0, 0.78, 0.35, 1), mi)
    # cable runs, a drain, conduits up the drum's side; crates of batteries at the back
    for a in (0.6, 0.72, 2.7): rod(B, pol(a, 57.5, 12), pol(a, 49, top - 2), 0.9, 6, DARK, mi)
    B.finish("lib_radio_tower_rt1", ao=0.22, top=0.24)


# ---- the spiral stair: 1 1/4 turns up 74 u; its foot opens at -Y, the landing above at +X ----------------------------------------------
@model
def lib_spiral_stair_rt1():
    B = Builder(); name = "rt1_stair"
    met = B.mat(material(name + "_steel", tex_plate(name + "_steel", hx("#7E8A90"), hx("#3E464C"), 4, 4, 4, rust=hx("#86583C"))))
    mi = B.mat(material(name + "_vc")); H2, N, TURN, R1, R0 = 74.0, 20, tau * 1.25, 31.0, 4.4; a00 = -math.pi / 2 - 0.2
    lathe(B, [(9, 0), (9, 1.5), (6.5, 3), (R0, 5), (R0, H2 + 22), (R0 + 1.4, H2 + 23), (R0 + 1.4, H2 + 25), (2, H2 + 27), (0.001, H2 + 28)], 16, hx("#A8B0B4"), met)
    for k in range(5): torus(B, (0, 0, 12 + k * 17), R0 + 0.5, 0.8, 16, 6, BRASS, mi)
    da = TURN / N; rise = H2 / N; rail = []
    for k in range(N):
        a0, a1 = a00 + k * da, a00 + (k + 1) * da + 0.05; z = (k + 1) * rise
        P = lambda a, r, zz: pol(a, r, zz)
        top = [P(a0, R0 - 0.4, z), P(a0, R1, z), P((a0 + a1) / 2, R1 + 0.6, z), P(a1, R1, z), P(a1, R0 - 0.4, z)]; bot = [p - Vector((0, 0, 1.2)) for p in top]
        B.tag([B.bm.faces.new([B.bm.verts.new(p) for p in top])], hx("#C4CCD0"), met, "top", 0.6); B.tag([B.bm.faces.new([B.bm.verts.new(p) for p in bot[::-1]])], hx("#6A7278"), mi)
        for i in range(5): B.quad([bot[i], bot[(i + 1) % 5], top[(i + 1) % 5], top[i]], hx("#D8B45A") if i in (0,) else hx("#7A8288"), mi)
        # a curved bracket under each tread, a scrolled baluster
        am = (a0 + a1) / 2; pts = [P(am, R0, z - 7), P(am, R0 + 8, z - 4.2), P(am, R0 + 17, z - 2.2), P(am, R1 - 2, z - 1.2)]
        for p, q in zip(pts, pts[1:]): rod(B, p, q, 0.7, 5, hx("#5A6268"), mi)
        rod(B, P(am, R1 - 0.6, z), P(am, R1 - 0.6, z + 15), 0.5, 6, hx("#4E565C"), mi); torus(B, P(am, R1 - 0.6, z + 8), 1.5, 0.28, 8, 4, BRASS, mi, axis=(math.cos(am), math.sin(am), 0))
        rail.append(P(am, R1 - 0.6, z + 15))
    rail = [P(a00, R1 - 0.6, 15)] + rail + [P(a00 + TURN + 0.1, R1 - 0.6, H2 + 15)]
    for p, q in zip(rail, rail[1:]): rod(B, p, q, 1.0, 7, hx("#8A5A3A"), mi)
    lathe(B, [(5, 0), (R1 + 9, 0), (R1 + 9, 1.0), (5, 1.0)], 24, hx("#8A9298"), met, uvu=6)
    B.finish("lib_spiral_stair_rt1", ao=0.2, top=0.3)


@model
def lib_transmitter_rt1():
    """the main transmitter: a glass valve column between two rounded cabinets"""
    B = Builder(); name = "rt1_tx"; met = B.mat(material(name, tex_plate(name, hx("#6E8078"), hx("#33403A"), 6, 3, 3))); mi = B.mat(material(name + "_vc"))
    bx(B, (0, 0, 2.5), (74, 30, 5), hx("#7A8284"), met, bevel=1.6, segs=2)
    for s in (-1, 1):
        bx(B, (s * 25, 0, 25), (22, 24, 40), WHITE, met, bevel=4.0, segs=3, uvs=0.5)
        for r in range(2):
            for c in range(2):
                x, z = s * 25 + (c - 0.5) * 9.5, 35 - r * 10; n0 = set(B.bm.verts); lathe(B, [(0.001, 0), (3.6, 0), (3.6, 1.2), (4.2, 1.2), (4.2, 0)], 14, hx("#E8E0C4"), mi)
                for v in [v for v in B.bm.verts if v not in n0]: v.co = Vector((x + v.co.x, -12.2 - v.co.z, z + v.co.y))
                rod(B, (x, -13.0, z), (x + 1.9, -13.0, z + 1.9), 0.25, 4, RED, mi)
        for k in range(5): rod(B, (s * 25 - 7 + k * 3.5, -12.4, 15), (s * 25 - 7 + k * 3.5, -14.6, 16), 0.7, 6, BRASS if k % 2 else DARK, mi)
        for k in range(6): bx(B, (s * 25, -12.3, 7.5 + k * 1.1), (15, 0.5, 0.45), DARK, mi, bevel=0.1)
    lathe(B, [(12, 5), (12, 10), (9, 11), (9, 12)], 20, hx("#A8B0B0"), met); lathe(B, [(8.4, 12), (9.6, 22), (9.6, 40), (6, 50), (4, 52)], 20, (0.55, 0.85, 0.9, 1), mi)
    lathe(B, [(3.4, 12), (3.4, 40), (1.5, 44)], 12, (1.0, 0.72, 0.32, 1), mi); lathe(B, [(5.4, 52), (5.4, 56), (2, 59), (0.001, 60)], 16, BRASS, mi)
    for k in range(4): torus(B, (0, 0, 17 + k * 7), 9.9, 0.7, 20, 5, BRASS, mi)
    for s in (-1, 1):
        pts = [Vector((s * 4, 0, 56)), Vector((s * 12, 0, 60)), Vector((s * 20, 0, 55)), Vector((s * 25, 0, 45))]
        for p, q in zip(pts, pts[1:]): rod(B, p, q, 1.1, 7, DARK, mi)
    B.finish("lib_transmitter_rt1", ao=0.25, top=0.25)


@model
def lib_radio_desk_rt1():
    """the broadcast desk: a curved console with faders, dials, a lamp, a microphone on a sprung arm, headphones"""
    B = Builder(); name = "rt1_desk"; wood = B.mat(material(name, tex_planks(name, hx("#9A6A42"), hx("#5E3C24"), seed=6, boards=5))); mi = B.mat(material(name + "_vc"))
    a0, a1 = math.pi * 1.18, math.pi * 1.82; c = (0, 34, 0)
    lathe(B, [(30, 0), (30, 14), (28, 15.5)], 14, WHITE, wood, c=c, a0=a0, a1=a1); lathe(B, [(48, 15.5), (48.5, 14), (46, 12), (45, 0)], 14, WHITE, wood, c=c, a0=a0, a1=a1)
    lathe(B, [(28, 15.5), (48, 15.5)], 14, hx("#C89A6C"), wood, c=c, a0=a0, a1=a1)
    lathe(B, [(43.5, 15.5), (43.5, 24), (40, 25), (33, 18), (32, 15.5)][::-1], 14, hx("#3C464C"), mi, c=c, a0=a0 + 0.12, a1=a1 - 0.12)
    for e in (a0, a1): B.tag([B.bm.faces.new([B.bm.verts.new(Vector(c) + pol(e, r, z)) for r, z in ((30, 0), (45, 0), (48, 15.5), (28, 15.5))])], hx("#7A5236"), wood)
    for k in range(16):
        a = a0 + 0.2 + (a1 - a0 - 0.4) * k / 15; p = Vector(c) + pol(a, 36.5, 21.9); d = pol(a, 1, 0)
        if k % 4 == 1: rod(B, p, p + Vector((d.x * -0.7, d.y * -0.7, 0.9)), 1.3, 10, hx("#E8E0C4"), mi, caps=True)
        else: rod(B, p - d * 1.8 + Vector((0, 0, -1.6)), p + d * 1.8 + Vector((0, 0, 1.6)), 0.25, 4, STEEL, mi); rod(B, p, p + Vector((-d.x * 0.8, -d.y * 0.8, 0.8)), 0.6, 6, RED if k % 3 else BRASS, mi, caps=True)
    pts = [Vector((14, -2, 15.5)), Vector((16, 0, 27)), Vector((7, 3, 34)), Vector((2, 6, 28))]
    for p, q in zip(pts, pts[1:]): rod(B, p, q, 0.45, 6, STEEL, mi)
    B.blob((2, 6.4, 24.6), (1.7, 1.7, 2.6), 2, 1.0, DARK, mi, None, amp=0, flat_bottom=False); torus(B, (2, 6.4, 27), 2.0, 0.35, 12, 5, STEEL, mi)
    torus(B, (-13, 2, 17.6), 3.2, 0.55, 14, 5, DARK, mi, axis=(0.2, 0.3, 1)); 
    for s in (-1, 1): B.blob((-13 + s * 3.2, 2, 16.4), (1.7, 1.7, 1.4), 2, 1.0, hx("#7A2E24"), mi, None, amp=0)
    rod(B, (-22, 6, 15.5), (-20, 7, 27), 0.5, 6, BRASS, mi); lathe(B, [(5, 0), (4.4, 2.4), (1.4, 4), (0.001, 4.2)], 12, hx("#3E7A5A"), mi, c=(-19, 8, 26))
    B.finish("lib_radio_desk_rt1", ao=0.25, top=0.25)


@model
def lib_tape_rack_rt1():
    """a tall machine rack: two tape reels, a round scope, meters, patch leads"""
    B = Builder(); name = "rt1_rack"; met = B.mat(material(name, tex_plate(name, hx("#5C6A72"), hx("#2A3238"), 9, 5, 2))); mi = B.mat(material(name + "_vc"))
    bx(B, (0, 0, 24), (22, 14, 46), WHITE, met, bevel=2.2, segs=3, uvs=0.5); bx(B, (0, 0, 1.4), (24, 16, 2.8), DARK, mi, bevel=0.6)
    for s in (-1, 1):
        c = Vector((s * 5, -7.3, 38)); torus(B, c, 4.1, 0.4, 18, 5, STEEL, mi, axis=(0, 1, 0)); torus(B, c, 2.6, 1.1, 18, 5, hx("#4A3226"), mi, axis=(0, 1, 0)); rod(B, c, c + Vector((0, -1.2, 0)), 0.9, 8, STEEL, mi, caps=True)
        for k in range(3): d = pol(k * tau / 3 + s, 4, 0); rod(B, c, c + Vector((d.x, 0, d.y)), 0.35, 5, STEEL, mi)
    c = Vector((-4.6, -7.2, 26)); rod(B, c, c + Vector((0, -0.8, 0)), 4.2, 18, (0.1, 0.32, 0.2, 1), mi, caps=True); torus(B, c + Vector((0, -0.8, 0)), 4.3, 0.55, 18, 5, STEEL, mi, axis=(0, 1, 0))
    P = [c + Vector((-3.4 + k * 0.62, -1.0, 1.9 * math.sin(k * 1.15))) for k in range(12)]
    for p, q in zip(P, P[1:]): rod(B, p, q, 0.16, 3, (0.55, 1.0, 0.6, 1), mi)
    for k in range(6):
        p = Vector((3 + (k % 3) * 2.6, -7.1, 28 - (k // 3) * 4)); rod(B, p, p + Vector((0, -1.1, 0)), 0.8, 8, (BRASS, RED, hx("#E8E0C4"))[k % 3], mi, caps=True)
    for k in range(4):
        a, b = Vector((-7 + k * 3, -7.2, 17)), Vector((-4 + k * 3.2, -7.2, 10)); m = (a + b) / 2 + Vector((0, -2.6, -2.5)); col = (hx("#C84C38"), hx("#3E6EA8"), hx("#D8B040"), DARK)[k]
        rod(B, a, m, 0.4, 5, col, mi); rod(B, m, b, 0.4, 5, col, mi)
    B.finish("lib_tape_rack_rt1", ao=0.25, top=0.22)


@model
def lib_stair_well_rt1():
    """the way DOWN in a floor: a round well with a curb, its rail (open at -Y), the top treads going down into the dark"""
    B = Builder(); name = "rt1_well"; met = B.mat(material(name, tex_plate(name, hx("#7E8A90"), hx("#3E464C"), 4, 4, 4, rust=hx("#86583C")))); mi = B.mat(material(name + "_vc")); R = 32.0
    lathe(B, [(R + 5, 0.1), (R + 4.4, 1.8), (R, 1.8), (R - 0.4, 0.4)], 36, hx("#9AA4A8"), met, uvu=8)
    for k in range(9):   # rings of shadow: the drum of the well seen from above
        r0, r1 = R - 0.4 - k * 3.1, R - 0.4 - (k + 1) * 3.1; g = 0.16 * (1 - k / 9.0) ** 2 + 0.008; lathe(B, [(max(0.001, r1), 0.30), (r0, 0.32)], 36, (g, g * 1.05, g * 1.12, 1), mi)
    for k in range(7):   # the first treads, each deeper in shadow
        a0, a1 = -math.pi / 2 - 0.28 + k * 0.36, -math.pi / 2 - 0.28 + (k + 1) * 0.36; g = 0.95 * (1 - k / 7.5) ** 1.5; zz = 0.95 - k * 0.075
        B.quad([pol(a0, 5, zz), pol(a0, R - 1, zz), pol(a1, R - 1, zz), pol(a1, 5, zz)], (0.62 * g, 0.68 * g, 0.72 * g, 1), mi); B.quad([pol(a0, 5, zz + 0.05), pol(a0, R - 1, zz + 0.05), pol(a0 + 0.05, R - 1, zz + 0.05), pol(a0 + 0.05, 5, zz + 0.05)], (0.9 * g, 0.74 * g, 0.36 * g, 1), mi)
    lathe(B, [(0.001, 0.22), (R - 0.2, 0.22)], 36, (0.006, 0.007, 0.008, 1), mi)
    lathe(B, [(4.4, 0.3), (4.4, 21), (5.6, 22), (5.6, 24), (2, 26), (0.001, 27)], 14, hx("#A8B0B4"), met)
    n = 22; g0 = 0.42; pts = []
    for k in range(n + 1):
        a = -math.pi / 2 + g0 + (tau - 2 * g0) * k / n; p = pol(a, R + 2.4, 1.8); rod(B, p, p + Vector((0, 0, 14)), 0.5, 6, hx("#4E565C"), mi); pts.append(p + Vector((0, 0, 14)))
        if k < n: torus(B, pol(a + 0.12, R + 2.4, 9.5), 1.7, 0.28, 8, 4, BRASS, mi, axis=(math.cos(a), math.sin(a), 0))
    for p, q in zip(pts, pts[1:]): rod(B, p, q, 1.0, 7, hx("#8A5A3A"), mi)
    B.finish("lib_stair_well_rt1", ao=0.12, top=0.3)


# ---- the desert hauler, half buried ----------------------------------------------------------------------------------------------------
@model
def lib_hauler_wreck_rt1():
    rnd = random.Random(SEEDRT + 40); B = Builder(); name = "rt1_hauler"
    pnt = B.mat(material(name + "_paint", tex_plate(name + "_paint", hx("#7E9A8C"), hx("#46564E"), 12, 3, 3, rust=hx("#94532E")))); can = B.mat(material(name + "_canvas", tex_canvas(name + "_canvas", hx("#C8B088"), hx("#8E7650"), seed=4))); mi = B.mat(material(name + "_vc"))
    RUST, RUB = hx("#7A482C"), hx("#2C2A28")
    def hull(sec, col, m, ends=(True, True)):   # sections along x: [(x, [(y, z)...])]
        rg = [[B.bm.verts.new((x, y, z)) for y, z in p] for x, p in sec]; fs = []
        for i in range(len(rg) - 1):
            n = len(rg[i])
            for j in range(n): fs.append(B.bm.faces.new([rg[i][j], rg[i][(j + 1) % n], rg[i + 1][(j + 1) % n], rg[i + 1][j]]))
        if ends[0]: fs.append(B.bm.faces.new(rg[0][::-1]))
        if ends[1]: fs.append(B.bm.faces.new(rg[-1]))
        B.tag(fs, col, m, "side", 1.4)
        for f in fs: f.smooth = True
        return fs
    def sec(hw, z0, z1, r, n=4):   # a rounded box section
        P = []
        for cy, cz, a in ((hw - r, z0 + r * 0.4, -math.pi / 2), (hw - r, z1 - r, 0), (-hw + r, z1 - r, math.pi / 2), (-hw + r, z0 + r * 0.4, math.pi)):
            for k in range(n + 1): t = a + k / n * math.pi / 2; P.append((cy + math.cos(t) * r, cz + math.sin(t) * (r if cz > z0 + r else r * 0.4)))
        return P
    # frame rails, bonnet with a rounded nose, cab with a raked screen
    for s in (-1, 1): bx(B, (8, s * 6, 9), (92, 2.4, 3.4), RUST, mi, bevel=0.5)
    hull([(-49, sec(8, 12, 22, 3)), (-47.5, sec(9.6, 11, 25, 4)), (-40, sec(10.5, 11, 27.5, 5)), (-26, sec(11, 11, 29.5, 5))], WHITE, pnt)
    hull([(-26, sec(12.6, 10, 31, 4)), (-23, sec(13, 9.5, 41, 5)), (-17, sec(13, 9.5, 45, 6)), (-6, sec(13, 9.5, 45.5, 6)), (-4, sec(12.4, 10, 43, 6))], WHITE, pnt)
    for k in range(6): rod(B, (-49.4, -5.5 + k * 2.2, 13.5), (-49.0, -5.5 + k * 2.2, 22), 0.5, 5, STEEL, mi)
    for s in (-1, 1):
        n0 = set(B.bm.verts); lathe(B, [(0.001, 0), (2.6, 0.2), (3.0, 1.2), (3.0, 3.6), (1.8, 5)], 12, STEEL if s > 0 else RUST, mi)
        for v in [v for v in B.bm.verts if v not in n0]: v.co = Vector((-48.8 + v.co.z, s * 9.2 + v.co.x, 20 + v.co.y))
        B.quad([(-21.5, s * 13.3, 28), (-8, s * 13.3, 28), (-8.6, s * 13.2, 38.5), (-19.0, s * 13.2, 38.5)][::s], (0.12, 0.15, 0.17, 1), mi)       # side windows
        rod(B, (-24, s * 14.5, 34), (-24, s * 17.6, 36), 0.4, 5, STEEL, mi); bx(B, (-24, s * 18.2, 37), (0.8, 3, 5), DARK, mi, bevel=0.3)
        # wings over the front wheels
        n0 = set(B.bm.verts); lathe(B, [(10.6, -3.4), (11.4, -3.4), (11.4, 3.4), (10.6, 3.4)], 10, hx("#8FA89C"), pnt, a0=0.1, a1=math.pi - 0.1)
        for v in [v for v in B.bm.verts if v not in n0]: v.co = Vector((-37 + v.co.x, s * 12 + v.co.z, 7 + v.co.y))
    B.quad([(-26.4, 9.6, 31.4), (-26.4, -9.6, 31.4), (-23.5, -9.0, 40.6), (-23.5, 9.0, 40.6)], (0.10, 0.13, 0.15, 1), mi); rod(B, (-26.6, 0, 31.4), (-23.7, 0, 40.8), 0.4, 5, DARK, mi)
    rod(B, (-3, 11, 14), (-3, 11, 55), 1.3, 8, RUST, mi); rod(B, (-3, 11, 55), (-1, 11, 58), 1.4, 8, DARK, mi)
    # wheels: tread, hub, lugs; the far rear one lies loose
    def wheel(x, y, z, r, tilt=0.0, flat=False):
        n0 = set(B.bm.verts); t = r * 0.42
        lathe(B, [(r * 0.55, -t), (r * 0.9, -t), (r, -t * 0.6), (r, t * 0.6), (r * 0.9, t), (r * 0.55, t), (r * 0.5, t * 0.5), (r * 0.18, t * 0.6), (0.001, t * 0.7)], 16, lambda i, k: RUST if k > 4 else ((RUB[0] * (1.35 if i % 2 else 0.9),) * 3 + (1,)), mi)
        lathe(B, [(r * 0.55, -t), (r * 0.4, -t * 0.6), (0.001, -t * 0.6)], 16, RUST, mi)
        for v in [v for v in B.bm.verts if v not in n0]:
            p = v.co.copy()
            if not flat: p = Vector((p.x, p.z * math.cos(tilt) - p.y * math.sin(tilt), p.y * math.cos(tilt) + p.z * math.sin(tilt)))
            v.co = Vector((x, y, z)) + p
    for s in (-1, 1): wheel(-37, s * 12, 6.5, 9, 0.06 * s); wheel(26, s * 11.5, 7, 9.5, -0.05 * s)
    wheel(44, -11.5, 6, 9.5, 0.12); wheel(58, 19, 3, 9.5, flat=True)
    # the load bed: planks, stakes, hoops, canvas that has torn back off half of them
    wood = B.mat(material(name + "_bed", tex_planks(name + "_bed", hx("#A2835E"), hx("#584430"), seed=9, boards=6)))
    bx(B, (25, 0, 13.4), (58, 27, 2.2), WHITE, wood, bevel=0.4, uvmode="top", uvs=0.6)
    for s in (-1, 1):
        for k in range(3):
            if not (s > 0 and k == 2): bx(B, (25 + rnd.uniform(-1, 1), s * 13, 17.5 + k * 4.6), (57 - k * 2, 1.0, 3.7), (0.9, 0.9, 0.9, 1), wood, bevel=0.25, uvs=0.6)
        for x in (-2, 12, 26, 40, 52): bx(B, (x, s * 13.9, 20), (1.8, 1.2, 15), RUST, mi, bevel=0.3)
    hoops = [-2, 12, 26, 40, 52]
    def arc(x, sag=0.0, n=10): return [Vector((x, math.cos(t * math.pi) * 13.4, 27 + math.sin(t * math.pi) ** 0.8 * (17 - sag))) for t in [k / n for k in range(n + 1)]]
    for i, x in enumerate(hoops):
        P = arc(x + (3 if i == 4 else 0), 2.5 if i == 4 else 0)
        for p, q in zip(P, P[1:]): rod(B, p, q, 0.55, 6, RUST, mi)
    rows = [arc(-3), arc(4.5, 1.8), arc(12), arc(19, 2.4), arc(26), arc(31.5, 4.0)]
    vs = [[B.bm.verts.new(p + Vector((0, 0, 0.7)) + (Vector((rnd.uniform(-3, 4), 0, rnd.uniform(-3, 0))) if r == 5 else Vector((0, 0, 0)))) for p in row] for r, row in enumerate(rows)]
    fs = []
    for r in range(5):
        for k in range(10):
            if r == 4 and k in (2, 6, 7) or r == 3 and k == 7: continue
            fs.append(B.bm.faces.new([vs[r][k], vs[r + 1][k], vs[r + 1][k + 1], vs[r][k + 1]]))
    dup = bmesh.ops.duplicate(B.bm, geom=fs)["geom"]; back = [g for g in dup if isinstance(g, bmesh.types.BMFace)]
    for v in {v for f in back for v in f.verts}: v.co.z -= 0.25
    bmesh.ops.reverse_faces(B.bm, faces=back); B.tag(fs, hx("#F0E4CC"), can, "side", 0.8); B.tag(back, hx("#8A7A60"), can, "side", 0.8)
    for f in fs + back: f.smooth = True
    for c, r in (((14, -5, 14.5), 4.5), ((22, 4, 14.5), 4.0)): B.cyl(c, r * 0.9, r * 0.9, 11, 14, hx("#B8643C"), pnt); [torus(B, (c[0], c[1], c[2] + z), r * 0.92, 0.4, 14, 5, RUST, mi) for z in (0.6, 5.5, 10.4)]
    # nose down in the sand: the whole wreck turned (a rigid turn: nothing is stretched) and sunk a little
    from mathutils import Matrix
    M = Matrix.Translation((0, 0, -3.2)) @ Matrix.Rotation(-0.07, 4, "Y") @ Matrix.Rotation(-0.05, 4, "X")
    for v in B.bm.verts: v.co = M @ v.co
    # drifts: heaped mounds with their own rounded foot (finer where they rise), one over the nose and the near wheel, two small ones
    sand = B.mat(material(name + "_sand", tex_speckle(name + "_sand", hx("#D8B98C"), hx("#B8946A"), hx("#EAD4AE"), seed=3)))
    def drift(cx, cy, rx, ry, h, k):
        rings, seg = 9, 28; prev = None; fs = []
        for a in range(rings + 1):
            t = a / rings; ring = []
            for q in range(1 if a == 0 else seg):
                an = q / seg * tau; w = 1 + 0.16 * noise.noise(Vector((math.cos(an) * 1.2 + k, math.sin(an) * 1.2, 0)))
                x, y = cx + math.cos(an) * rx * t * w, cy + math.sin(an) * ry * t * w
                z = h * (0.5 + 0.5 * math.cos(math.pi * t)) * (1 + 0.12 * noise.noise(Vector((x * 0.09, y * 0.09, k)))) - 1.4 * t ** 6
                ring.append(B.bm.verts.new((x, y, z)))
            if prev:
                for q in range(seg):
                    if len(prev) == 1: fs.append(B.bm.faces.new([prev[0], ring[q], ring[(q + 1) % seg]]))
                    else: fs.append(B.bm.faces.new([prev[q], ring[q], ring[(q + 1) % seg], prev[(q + 1) % seg]]))
            prev = ring
        B.tag(fs, WHITE, sand, "top", 1.0)
        for f in fs: f.smooth = True
    drift(-44, -9, 26, 17, 10.5, 1.0); drift(-18, 15, 40, 13, 8.5, 2.0); drift(35, -15, 24, 9, 4.5, 3.0); drift(60, 17, 17, 14, 4.0, 4.0)
    B.finish("lib_hauler_wreck_rt1", ao=0.28, top=0.28)

# ---- run -------------------------------------------------------------------------------------------------------------
def preview(name):
    """a small picture of the model for the maker (never shipped): PREVIEW=<dir>"""
    d = os.environ.get("PREVIEW")
    if not d: return
    sc = bpy.context.scene; ob = [o for o in sc.objects if o.type == "MESH"][0]
    lo = Vector([min(v.co[k] for v in ob.data.vertices) for k in range(3)]); hi = Vector([max(v.co[k] for v in ob.data.vertices) for k in range(3)])
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
    c = (lo + hi) / 2; r = (hi - lo).length * 1.05
    cam.location = c + Vector((0.42, -1, 0.34)).normalized() * r * 1.35; cam.rotation_euler = (c - cam.location).to_track_quat("-Z", "Y").to_euler(); cam.data.clip_end = 5000
    sc.render.engine = "BLENDER_EEVEE_NEXT"
    for m in ob.data.materials:   # (as the game shows it: picture x baked colour, no light of its own)
        nt = m.node_tree; bs = nt.nodes.get("Principled BSDF"); out = [n for n in nt.nodes if n.type == "OUTPUT_MATERIAL"][0]
        src = bs.inputs["Base Color"].links[0].from_socket; em = nt.nodes.new("ShaderNodeEmission"); nt.links.new(src, em.inputs[0]); nt.links.new(em.outputs[0], out.inputs[0])
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (0.35, 0.5, 0.7, 1)
    sc.view_settings.view_transform = "Standard"; sc.eevee.taa_render_samples = 8
    sc.render.resolution_x = 640; sc.render.resolution_y = 480
    for tag, v in (("a", (0.42, -1, 0.30)), ("b", (0.0, -1, 0.10)), ("c", (-0.9, -0.7, 0.08)), ("d", (0.8, 0.8, 0.14))):
        cam.location = c + Vector(v).normalized() * r * 1.3; cam.rotation_euler = (c - cam.location).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = os.path.join(d, name + "_" + tag + ".png"); bpy.ops.render.render(write_still=True)

manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_rt1.py", "seed": SEEDRT, "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset(); fn(); p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
    preview(name)
if not ONLY:
    with open(os.path.join(OUT, "library_rt1_manifest.json"), "w") as f: json.dump(manifest, f, indent=1)
print("DONE")
