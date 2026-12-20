# COLOSSEUM+ asset library (MODELS+ round 2): three more of the roughest ORIGINAL library models REBUILT - the library's
# untextured, lowest-detail pieces that the + areas place most (no disc data, no game art; every shape and every texture is
# generated here, seeded):
#   * lib_signpost_old_mp2  the weathered signpost (47 placements): a squared timber post with a cap and a stone-packed
#                           foot, two ARROW boards (cut points, plank texture, nail heads), iron straps round the post
#   * lib_lava_vent_mp2     the cinder-cone vent (15): a lumpy layered cone of cinders, glowing fissures down its flanks,
#                           a crusted lip, the glowing throat, loose cinders at its foot
#   * lib_basalt_rock_mp2   the basalt outcrop (33): six-sided columns of varied height with chamfered tops (speckled
#                           basalt texture), a broken column lying at the foot, a glassy edge
# Same footprint, origin and front (-Y = the field camera at f 0) as the library3 originals, so a swap is one line
# (library3.lua: file = "models/<id>_mp2.glb"). Units: 1 BU = 1 field unit (Wes ~17.5 u).
# Run (TEMP / config on a scratch drive, see ../run_blender.ps1):
#   blender.exe -b --factory-startup --python make_library_models_mp2.py -- <outdir> [name,name,...]
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models_mp1.py"), encoding="utf-8").read()
exec(_src.split(chr(10) + "# ---- the models ---")[0])   # the base library's helpers + round 1's (bx, rod, bolt, torus, tex_planks, tex_panel)
MODELS.clear()
SEEDMP2 = 2219


def prism_xz(B, pts, y0, y1, color, mi, uvs=1.0):
    """a flat outline (x, z points, counter-clockwise seen from -Y) extruded from y0 to y1 (a board cut to a shape)"""
    front = [B.bm.verts.new((p[0], y0, p[1])) for p in pts]
    back = [B.bm.verts.new((p[0], y1, p[1])) for p in pts]
    faces = [B.bm.faces.new(front), B.bm.faces.new(list(reversed(back)))]
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        faces.append(B.bm.faces.new([front[j], front[i], back[i], back[j]]))
    B.tag(faces, color, mi, "side", uvs)
    for f in faces:
        for l in f.loops:
            co = l.vert.co
            l[B.uv].uv = (co.x / (16.0 * uvs), co.z / (16.0 * uvs))
    return faces


def tex_cinder(name, base, dark, glow, seed=9, w=64, h=64):
    """cinders: a dark granular mottle with a few warm specks"""
    rnd = random.Random(seed)
    img = bpy.data.images.new(name, w, h, alpha=False)
    px = [0.0] * (w * h * 4)
    for y in range(h):
        for x in range(w):
            n = noise.noise(Vector((x * 0.21, y * 0.21, seed))) * 0.6 + noise.noise(Vector((x * 0.7, y * 0.7, seed + 3))) * 0.35
            t = max(0.0, min(1.0, 0.5 + n))
            c = [dark[k] * (1 - t) + base[k] * t for k in range(3)]
            if rnd.random() < 0.012: c = list(glow)
            j = 0.94 + 0.12 * rnd.random()
            i = (y * w + x) * 4
            px[i], px[i + 1], px[i + 2], px[i + 3] = c[0] * j, c[1] * j, c[2] * j, 1.0
    img.pixels = px
    img.pack()
    return img


# ---- the models --------------------------------------------------------------------------------------------------------------
@model
def lib_signpost_old_mp2():
    rnd = random.Random(SEEDMP2 + 1)
    B = Builder()
    wood = B.mat(material("signpost_mp2_planks", tex_planks("signpost_planks", hx("#9A7650"), hx("#5A4030"), seed=21, boards=4)))
    mi = B.mat(material("signpost_mp2_vc"))
    IRON, NAIL, STONE = hx("#3E3A38"), hx("#6E6A66"), hx("#9C8E7C")
    # the foot: a few packed stones round the post
    for k in range(5):
        a = k / 5 * math.tau + rnd.uniform(-0.3, 0.3)
        B.blob((math.cos(a) * 2.2, math.sin(a) * 2.2, 0), (1.3, 1.1, 0.8), 1, 1.0, STONE if k % 2 else hx("#857868"), mi, rnd, amp=0.3)
    # the post: a squared, chamfered timber, a little out of true; a pitched cap
    bx(B, (0, 0, 11.6), (1.9, 1.9, 23.2), hx("#FFFFFF"), wood, bevel=0.3, segs=1, rot=0.05, uvs=0.5)
    B.cyl((0, 0, 23.2), 1.7, 0.25, 1.6, 4, hx("#4E3828"), mi, rot=(0, 0))
    # two arrow boards (pointed ends), plank texture, nail heads, an iron strap round the post at each
    def arrow(xc, zc, w, h, dirn, col):
        x0, x1 = xc - w / 2, xc + w / 2
        tip = 1.6
        if dirn > 0:
            pts = [(x0, zc - h / 2), (x1 - tip, zc - h / 2), (x1, zc), (x1 - tip, zc + h / 2), (x0, zc + h / 2)]
        else:
            pts = [(x0 + tip, zc - h / 2), (x1, zc - h / 2), (x1, zc + h / 2), (x0 + tip, zc + h / 2), (x0, zc)]
        prism_xz(B, pts, -1.25, -0.4, col, wood, 0.5)
        for xx in (xc - dirn * (w / 2 - 1.0), xc - dirn * (w / 2 - 2.6)):
            for zz in (zc - h * 0.25, zc + h * 0.25):
                bolt(B, (xx, -1.25, zz), (0, -1, 0), 0.18, NAIL, mi)
    arrow(4.6, 18.0, 10.0, 2.6, 1, hx("#FFFFFF"))
    arrow(-4.1, 14.4, 9.0, 2.4, -1, hx("#E8D8C0"))
    for z in (18.0, 14.4):
        bx(B, (0, 0, z), (2.3, 2.3, 0.6), IRON, mi, bevel=0.08)
        bolt(B, (0, -1.16, z), (0, -1, 0), 0.25, NAIL, mi)
    # a tuft of dry grass at the foot (crossed blades)
    for k in range(5):
        a = rnd.uniform(0, math.tau)
        x, y = math.cos(a) * 1.6, math.sin(a) * 1.6
        tx, ty = x + rnd.uniform(-1.2, 1.2), y + rnd.uniform(-1.2, 1.2)
        B.quad([(x - 0.3, y, 0.2), (x + 0.3, y, 0.2), (tx, ty, rnd.uniform(2.4, 3.6))], hx("#B8A46A"), mi)
    B.finish("lib_signpost_old_mp2", ao=0.32, top=0.22)


@model
def lib_lava_vent_mp2():
    rnd = random.Random(SEEDMP2 + 2)
    B = Builder()
    cind = B.mat(material("vent_mp2_cinder", tex_cinder("vent_cinder", hx("#4A3E3A"), hx("#1C1816"), hx("#FF8A30"), seed=31)))
    mi = B.mat(material("vent_mp2_vc"))
    BAS, BAS_LT, EMBER, HOT = hx("#3A3230"), hx("#5A4E48"), hx("#E05A1C"), hx("#FFC070")
    # the cone in three lumpy layers (cinder texture), wider at the foot
    B.cyl((0, 0, 0), 10.2, 7.6, 2.6, 14, hx("#FFFFFF"), cind, jitter=0.7, rnd=rnd, uvs=0.5)
    B.cyl((0, 0, 2.5), 7.7, 5.6, 2.6, 13, hx("#E8E0DC"), cind, jitter=0.6, rnd=rnd, uvs=0.5)
    B.cyl((0, 0, 5.0), 5.7, 4.4, 1.9, 12, hx("#D8D0CC"), cind, jitter=0.4, rnd=rnd, uvs=0.5)
    # the crusted lip: lumps round the rim
    for k in range(9):
        a = k / 9 * math.tau + rnd.uniform(-0.15, 0.15)
        B.blob((math.cos(a) * 4.6, math.sin(a) * 4.6, 6.2), (1.2, 1.0, 0.7), 1, 1.0, BAS_LT if k % 2 else BAS, mi, rnd, amp=0.3)
    # glowing fissures down the flanks (thin rods hugging the slope)
    for k in range(4):
        a = k / 4 * math.tau + rnd.uniform(-0.3, 0.3)
        pts = []
        for i in range(5):
            t = i / 4
            r = 4.8 + t * 5.2
            aa = a + rnd.uniform(-0.12, 0.12)
            pts.append(Vector((math.cos(aa) * r, math.sin(aa) * r, 6.6 - t * 6.4 + 0.25)))
        for i in range(len(pts) - 1): rod(B, pts[i], pts[i + 1], 0.32 - 0.05 * i, 4, EMBER, mi)
    # the throat: a glowing disc in a dark collar
    B.cyl((0, 0, 6.0), 4.2, 3.4, 0.9, 12, hx("#241C1A"), mi)
    B.cyl((0, 0, 6.7), 3.3, 1.2, 0.35, 12, EMBER, mi)
    B.cyl((0, 0, 6.85), 1.6, 0.2, 0.25, 10, HOT, mi)
    # loose cinders at the foot
    for k in range(8):
        a = rnd.uniform(0, math.tau); r = rnd.uniform(10.5, 12.5)
        B.blob((math.cos(a) * r, math.sin(a) * r, 0), (rnd.uniform(0.6, 1.1), rnd.uniform(0.5, 0.9), 0.5), 1, 1.0, BAS, mi, rnd, amp=0.35)
    B.finish("lib_lava_vent_mp2", ao=0.3, top=0.2, bounce=0.12)


@model
def lib_basalt_rock_mp2():
    rnd = random.Random(SEEDMP2 + 3)
    B = Builder()
    bas = B.mat(material("basalt_mp2_speckle", tex_speckle("basalt_speckle", hx("#3E3A3C"), hx("#24222A"), hx("#5C5860"), seed=41)))
    mi = B.mat(material("basalt_mp2_vc"))
    GLASS = hx("#1A1A24")
    cols = []
    for k in range(9):
        a = k / 9 * math.tau + rnd.uniform(-0.25, 0.25)
        r = 0 if k == 0 else rnd.uniform(2.6, 5.4)
        h = rnd.uniform(7, 15) if r < 4 else rnd.uniform(4, 9)
        rad = rnd.uniform(1.7, 2.5)
        cols.append((math.cos(a) * r, math.sin(a) * r, h, rad))
    for (x, y, h, rad) in cols:
        tilt = (rnd.uniform(-0.08, 0.08), rnd.uniform(-0.08, 0.08))
        B.cyl((x, y, 0), rad, rad * 0.97, h - 0.5, 6, hx("#FFFFFF"), bas, rot=tilt, uvs=0.5)
        # the chamfered top (a low six-sided frustum) - glassy on a few
        B.cyl((x + tilt[1] * (h - 0.5), y - tilt[0] * (h - 0.5), h - 0.55), rad * 0.97, rad * 0.72, 0.6, 6, GLASS if rnd.random() < 0.35 else hx("#4A4650"), mi, rot=tilt)
    # a broken column lying at the foot (on the camera side) and two chunks
    a = rnd.uniform(-0.4, 0.4)
    p0 = Vector((-3.0, -5.6, 1.6)); p1 = Vector((3.2, -6.4 + a, 1.4))
    rod(B, p0, p1, 1.6, 6, hx("#4A464E"), mi, caps=True)
    for k in range(2):
        B.blob((rnd.uniform(-5, 5), rnd.uniform(-8, -6.5), 0), (1.0, 0.9, 0.7), 1, 1.0, hx("#3A363E"), mi, rnd, amp=0.25)
    B.finish("lib_basalt_rock_mp2", ao=0.5, top=0.32)


# ---- run -------------------------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_mp2.py", "seed": SEEDMP2,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_mp2_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
