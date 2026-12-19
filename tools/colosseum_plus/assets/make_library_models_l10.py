# COLOSSEUM+ asset library (LEGENDS round 10): ORIGINAL models for the legends rooms' look pass and chapter I6
# "Signal at the Mesa" - built headless from code (no disc data; seeded, so a run rebuilds the same files):
#   * lib_crag_wall   a MOUNTAIN CLIFF segment (Mt. Battle's grey granite): a face with real depth (buttress ribs, a
#                     calm noise, two broken ledges), a crest running back with grass tufts and a rubble foot. Placed
#                     along a room's flat box walls it turns them into a cliff (front = the camera side).
#   * lib_crag_spur   a rock BUTTRESS / spur: a tall rounded outcrop that breaks a long wall's straight line
#   * lib_mesa_wall   the same cliff in DESERT SANDSTONE (red / buff bands): the outskirts trail, the camp, the mesa
#   * lib_mesa_spur   its buttress
#   * lib_trail_box   the ORRE RANGERS' trail box: a green wooden chest on skids, a white cross panel, a lid
#   * lib_relay_dish  a relay DISH on a lattice stand (chapter I6's roof): bowl, feed arm, horn, cable
#   * lib_relay_rack  a signals equipment RACK: a steel cabinet, dials, lit screens, a cable bundle
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y (faces the field camera at f 0).
# Run (TEMP / config on a scratch drive, see ../run_blender.ps1):
#   blender.exe -b --factory-startup --python make_library_models_l10.py -- <outdir> [name,name,...]
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])   # PAL, hx, reset, tex_*, material, Builder, export, model, MODELS, OUT, ONLY
MODELS.clear()
SEED10 = 1010


def grid_face(B, mi, W, H, NX, NZ, depth_fn, color=(1, 1, 1, 1), uvs=1.4):
    bm = B.bm
    g = []
    for k in range(NZ + 1):
        row = []
        for i in range(NX + 1):
            x, z = -W / 2 + W * i / NX, H * k / NZ
            y, zz = depth_fn(x, z, i, k)
            row.append(bm.verts.new((x, y, zz)))
        g.append(row)
    for k in range(NZ):
        for i in range(NX):
            f = bm.faces.new([g[k][i], g[k][i + 1], g[k + 1][i + 1], g[k + 1][i]])
            B.tag([f], color, mi, "side", uvs)
            f.smooth = True
    return g


def _cliff(name, bands, crest, foot, tuft, seed, W=100.0, H=56.0, ribs=4, ledge=True, ao=0.38):
    """a cliff segment: the face (grid, y <= 0 is toward the camera), side caps, a crest back to y 26, tufts, rubble"""
    rnd = random.Random(SEED10 + seed)
    img = tex_strata(name + "_strata", bands, seed=seed)
    B = Builder(); mt = B.mat(material(name + "_rock", img)); ms = B.mat(material(name + "_vc"))
    NX, NZ = 20, 10
    rib_x = [(-W / 2) + W * (i + 0.5) / ribs + rnd.uniform(-6, 6) for i in range(ribs)]
    led = [rnd.uniform(0.3, 0.42) * H, rnd.uniform(0.62, 0.74) * H]
    def depth(x, z, i, k):
        # ribs (buttresses) stand out, the gaps between them are recessed; the face leans back with height
        rib = max(math.exp(-((x - rx) / 7.5) ** 2) for rx in rib_x)
        d = 7.0 * rib + 3.2 * noise.noise(Vector((x * 0.06, z * 0.06, seed))) + 1.1 * noise.noise(Vector((x * 0.21, z * 0.21, seed + 3)))
        lean = (z / H) * 4.0
        y = -d + lean - 2.0
        if ledge:
            for lz in led:  # a broken ledge: the face steps back above it
                if z > lz: y += 1.2
        y = min(y, 0.5)  # never behind the wall face it stands on (played r10: the wall showed through between the ribs)
        zz = z
        if k == NZ: zz = H + abs(noise.noise(Vector((x * 0.09, 4.4, seed)))) * 7.0 + 4.0 * rib  # a ragged crest line (never below the last row)
        if i in (0, NX): y = max(y, -1.0)                                                 # the ends meet the next segment flush
        return y, zz
    g = grid_face(B, mt, W, H, NX, NZ, depth)
    bm = B.bm
    # the crest: back to y 26 (over the wall box), uneven
    back = [bm.verts.new((g[NZ][i].co.x, 26.0 + rnd.uniform(-2, 2), g[NZ][i].co.z - rnd.uniform(1, 4))) for i in range(NX + 1)]
    for i in range(NX):
        f = bm.faces.new([g[NZ][i], g[NZ][i + 1], back[i + 1], back[i]]); B.tag([f], crest, ms); f.smooth = True
    # the crest again with the other winding on its own vertices (played r10: one side was culled - the crest must read
    # from the field camera whichever way the engine faces it)
    top2 = [bm.verts.new(v.co.copy()) for v in g[NZ]]
    back2 = [bm.verts.new(v.co.copy()) for v in back]
    for i in range(NX):
        f = bm.faces.new([back2[i], back2[i + 1], top2[i + 1], top2[i]]); B.tag([f], crest, ms); f.smooth = True
    # the two end caps (so a lone segment shows no hollow side)
    for i, sgn in ((0, -1), (NX, 1)):
        col = [g[k][i] for k in range(NZ + 1)]
        top = back[i]
        base = bm.verts.new((col[0].co.x, 26.0, 0.0))
        vs = col + [top, base]
        try:
            f = bm.faces.new(vs if sgn > 0 else list(reversed(vs))); B.tag([f], bands[2], ms)
        except ValueError:
            pass
    # ledges: worn shelves with grass along the broken steps
    if ledge:
        for lz in led:
            for s in range(3):
                x = rnd.uniform(-W / 2 + 10, W / 2 - 10)
                B.blob((x, -2.5, lz - 1.0), (rnd.uniform(7, 12), 3.0, 1.4), 1, 1.0, bands[1], ms, rnd, amp=0.25)
                B.blob((x + rnd.uniform(-3, 3), -2.0, lz + 0.4), (rnd.uniform(3, 6), 2.2, 1.2), 1, 1.0, tuft, ms, rnd, amp=0.35)
    # tufts on the crest
    for s in range(8):
        x = rnd.uniform(-W / 2 + 6, W / 2 - 6)
        B.blob((x, rnd.uniform(2, 18), H + rnd.uniform(0, 4)), (rnd.uniform(3, 5), rnd.uniform(3, 4), 2.2), 1, 1.0, tuft, ms, rnd, amp=0.35)
    # the rubble foot (in front of the face)
    for s in range(12):
        x = rnd.uniform(-W / 2 + 2, W / 2 - 2)
        r = rnd.uniform(1.8, 4.6)
        B.blob((x, rnd.uniform(-10, -4), 0), (r, r * rnd.uniform(0.7, 1.0), r * rnd.uniform(0.5, 0.8)), 1, 1.0, foot, ms, rnd, amp=0.3)
    B.finish(name, ao=ao, top=0.3, bounce=0.05)


def _spur(name, bands, tuft, foot, seed, H=64.0):
    """a buttress: a tall, slightly tapered outcrop with strata (front = -y), rubble at its foot"""
    rnd = random.Random(SEED10 + seed)
    img = tex_strata(name + "_strata", bands, seed=seed)
    B = Builder(); mt = B.mat(material(name + "_rock", img)); ms = B.mat(material(name + "_vc"))
    bm = B.bm
    SEG, NZ = 12, 8
    rings = []
    for k in range(NZ + 1):
        z = H * k / NZ
        t = k / NZ
        row = []
        for s in range(SEG):
            a = s / SEG * math.tau
            r = (20 - 7 * t) * (1 + 0.22 * noise.noise(Vector((math.cos(a) * 1.3, math.sin(a) * 1.3, z * 0.05 + seed))))
            rx, ry = r * 1.2, r * 0.85
            zz = z if k < NZ else z + noise.noise(Vector((a, 2.0, seed))) * 8
            row.append(bm.verts.new((math.cos(a) * rx, math.sin(a) * ry + 6, zz)))
        rings.append(row)
    for k in range(NZ):
        for s in range(SEG):
            f = bm.faces.new([rings[k][s], rings[k][(s + 1) % SEG], rings[k + 1][(s + 1) % SEG], rings[k + 1][s]])
            B.tag([f], (1, 1, 1, 1), mt, "side", 1.4); f.smooth = True
    f = bm.faces.new(list(rings[NZ])); B.tag([f], tuft, ms)
    for s in range(6):
        a = rnd.uniform(0, math.tau)
        B.blob((math.cos(a) * 20, math.sin(a) * 14 - 6, 0), (rnd.uniform(2, 4.5), rnd.uniform(2, 3.5), rnd.uniform(1.5, 3)), 1, 1.0, foot, ms, rnd, amp=0.3)
    for s in range(3):
        B.blob((rnd.uniform(-6, 6), rnd.uniform(0, 10), H + rnd.uniform(0, 4)), (4, 3.5, 2.2), 1, 1.0, tuft, ms, rnd, amp=0.35)
    B.finish(name, ao=0.4, top=0.3, bounce=0.05)


GRANITE = [hx("#8F8A84"), hx("#A39C93"), hx("#77716B"), hx("#9A948C")]
SANDST = [hx("#C08A62"), hx("#D6A57A"), hx("#A66E4C"), hx("#CC9A70")]

@model
def lib_crag_wall():
    _cliff("lib_crag_wall", GRANITE, hx("#7E8A5E"), hx("#8A847C"), hx("#6E9A4C"), 1)

@model
def lib_crag_spur():
    _spur("lib_crag_spur", GRANITE, hx("#6E9A4C"), hx("#8A847C"), 2)

@model
def lib_mesa_wall():
    _cliff("lib_mesa_wall", SANDST, hx("#B89A6A"), hx("#B98F66"), hx("#A49A5C"), 3)

@model
def lib_mesa_spur():
    _spur("lib_mesa_spur", SANDST, hx("#A49A5C"), hx("#B98F66"), 4)

@model
def lib_trail_box():  # the rangers' trail box: a green chest on skids, a white cross panel (front), a hinged lid, a latch
    B = Builder(); mi = B.mat(material("trail_box"))
    G, GD = hx("#4E7A4A"), hx("#365A34")
    for x in (-6.5, 6.5):
        B.box((x, 0, 0.6), (1.4, 10.0, 1.2), PAL["wood_dk"], mi, bevel=0.2)            # skids
    B.box((0, 0, 4.4), (16.0, 9.0, 6.4), G, mi, bevel=0.4)                              # the body
    B.box((0, 0, 8.2), (16.6, 9.6, 1.6), GD, mi, bevel=0.4)                             # the lid
    for x in (-7.4, 7.4):
        B.box((x, 0, 4.6), (1.0, 9.4, 7.4), GD, mi, bevel=0.1)                          # corner straps
    B.box((0, -4.6, 4.6), (6.0, 0.3, 4.4), hx("#ECE8DC"), mi)                           # the white panel
    B.box((0, -4.8, 4.6), (4.2, 0.3, 1.2), hx("#C8483A"), mi)                           # its cross
    B.box((0, -4.8, 4.6), (1.2, 0.3, 3.6), hx("#C8483A"), mi)
    B.box((0, -4.9, 7.4), (1.6, 0.4, 1.2), PAL["metal"], mi)                            # latch
    B.finish("lib_trail_box", ao=0.35, top=0.25, bounce=0.1)

@model
def lib_relay_dish():  # a relay dish on a lattice stand: four legs + braces, a yoke, the bowl tilted up to the north-east sky
    rnd = random.Random(SEED10 + 7)
    B = Builder(); mi = B.mat(material("relay_dish"))
    ST, STD, W = hx("#9AA0A6"), hx("#6E747A"), hx("#E4E6E2")
    for sx in (-1, 1):
        for sy in (-1, 1):
            B.box((sx * 5, sy * 5, 9), (1.0, 1.0, 18), STD, mi)
    for z in (4, 10, 16):
        B.box((0, -5, z), (11, 0.6, 0.6), ST, mi); B.box((0, 5, z), (11, 0.6, 0.6), ST, mi)
        B.box((-5, 0, z), (0.6, 11, 0.6), ST, mi); B.box((5, 0, z), (0.6, 11, 0.6), ST, mi)
    B.box((0, 0, 19), (8, 8, 2), STD, mi, bevel=0.3)
    B.cyl((0, 0, 20), 2.0, 2.0, 5, 8, ST, mi)
    # the bowl: a shallow paraboloid, rim radius 14, facing up-and-back (+y, toward the far sky), the front shows its back
    bm = B.bm
    SEG, RN = 16, 5
    tilt = math.radians(50)
    def P(r, a):
        x, y = math.cos(a) * r, math.sin(a) * r
        z = (r * r) / 40.0
        # tilt about the x axis (the bowl looks up and north)
        y2 = y * math.cos(tilt) - z * math.sin(tilt)
        z2 = y * math.sin(tilt) + z * math.cos(tilt)
        return (x, y2 + 2, z2 + 27)
    rings = [[bm.verts.new(P(14 * (k + 0.001) / RN, s / SEG * math.tau)) for s in range(SEG)] for k in range(RN + 1)]
    for k in range(RN):
        for s in range(SEG):
            f = bm.faces.new([rings[k][s], rings[k + 1][s], rings[k + 1][(s + 1) % SEG], rings[k][(s + 1) % SEG]])
            B.tag([f], W if k < RN - 1 else hx("#C8CCC8"), mi); f.smooth = True
    # the back of the bowl (a second shell 0.6 behind, reversed) so it reads from the camera side
    rings2 = [[bm.verts.new(Vector(P(14 * (k + 0.001) / RN, s / SEG * math.tau)) + Vector((0, 0.45, -0.55))) for s in range(SEG)] for k in range(RN + 1)]
    for k in range(RN):
        for s in range(SEG):
            f = bm.faces.new([rings2[k][(s + 1) % SEG], rings2[k + 1][(s + 1) % SEG], rings2[k + 1][s], rings2[k][s]])
            B.tag([f], hx("#B4B8B6"), mi); f.smooth = True
    # the feed arm + horn
    hub = Vector(P(0.01, 0))
    tip = hub + Vector((0, 11 * math.sin(tilt) * -1 + 0, 11 * math.cos(tilt)))
    tip = Vector((0, hub.y - 8 * math.sin(tilt), hub.z + 8 * math.cos(tilt)))
    B.cyl((tip.x, tip.y, tip.z - 1.5), 1.2, 0.8, 3, 6, hx("#3A3E44"), mi)
    for sx in (-1, 1):
        a = Vector(P(13, math.pi / 2 + sx * 0.9))
        d = tip - a
        n = 4
        for s in range(n):
            c = a + d * ((s + 0.5) / n)
            B.box((c.x, c.y, c.z), (0.5, 0.5, d.length / n + 0.3), STD, mi)
    # a red beacon on the yoke, a cable down a leg
    B.blob((0, -3, 25.2), (0.9, 0.9, 0.9), 1, 1.0, hx("#E04030"), mi, rnd, amp=0.05, flat_bottom=False)
    B.cyl((5.6, -5.6, 0), 0.4, 0.4, 19, 5, hx("#2A2A2A"), mi)
    B.finish("lib_relay_dish", ao=0.3, top=0.25, bounce=0.1)

@model
def lib_relay_rack():  # a signals rack: a steel cabinet (front = -y) with dials, two lit screens, switches; a cable bundle
    B = Builder(); mi = B.mat(material("relay_rack"))
    B.box((0, 0, 11), (14, 8, 22), hx("#5C646C"), mi, bevel=0.4)
    B.box((0, 0, 22.4), (14.6, 8.6, 1.0), hx("#3E444A"), mi, bevel=0.2)
    B.box((-3.2, -4.1, 16.5), (5.6, 0.3, 4.0), hx("#7CE0B0"), mi)          # screen 1 (green trace)
    B.box((3.2, -4.1, 16.5), (5.6, 0.3, 4.0), hx("#F0C860"), mi)           # screen 2 (amber)
    for i in range(5):
        B.cyl((-5 + i * 2.5, -4.2, 11.0), 0.8, 0.8, 0.6, 8, hx("#D8D8D0"), mi, rot=(math.pi / 2, 0))
    for i in range(6):
        B.box((-5.5 + i * 2.2, -4.15, 7.4), (1.2, 0.4, 1.8), hx("#C8483A") if i % 3 == 0 else hx("#2E3236"), mi)
    B.box((0, -4.1, 3.2), (12, 0.3, 4.0), hx("#4A5258"), mi)               # vent panel
    for i in range(4):
        B.box((0, -4.2, 1.8 + i * 0.9), (11, 0.2, 0.3), hx("#30363A"), mi)
    B.cyl((6, 3, 0), 1.6, 1.6, 23, 6, hx("#26282A"), mi)                    # the cable bundle up the back
    B.finish("lib_relay_rack", ao=0.3, top=0.2, bounce=0.1)

# ---- run -----------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_l10.py", "seed": SEED10,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_l10_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
