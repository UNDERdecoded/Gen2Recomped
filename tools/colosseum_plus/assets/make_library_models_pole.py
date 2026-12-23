# COLOSSEUM+ asset library (POLISH E, 2026-12-21; user: "the decorations make sense and fit the areas ... the models
# aren't primitive"): ORIGINAL models (no disc data, no game art; every shape and texture generated here, seeded).
#   * lib_shutter_pole  a steel BLAST SHUTTER for the station / lab / dome gates (hm gates were sandstone brick courses -
#                       a quarry wall standing in a space station): two channel-section posts with bolted feet, a roller
#                       housing on top with end caps, a curtain of ribbed steel slats (painted-steel texture), a bottom
#                       bar with yellow / black hazard chevrons, a status lamp box on the housing, cable conduit down one
#                       post. 60 u wide (posts outside), 30 u to the housing's top, 8 u deep.
# Origin = the middle of the shutter on the ground; the front faces -Y (the field's +z at f 0). A gate `piece` scales it
# by the gate's width (hm/HmObstacles: o.def.piece / o.def.scale).
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Run (TEMP / config on a scratch drive, see ../run_blender.ps1):
#   blender.exe -b --factory-startup --python make_library_models_pole.py -- <outdir> [name,name,...]
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models_mp1.py"), encoding="utf-8").read()
exec(_src.split(chr(10) + "# ---- the models ---")[0])   # the base library's helpers + round 1's (bx, rod, bolt, torus, tex_planks, tex_panel)
MODELS.clear()
SEEDPE = 7177


def tex_hazard(name, w=64, h=16):
    """yellow / black chevron stripes with a little grime"""
    rnd = random.Random(SEEDPE)
    img = bpy.data.images.new(name, w, h, alpha=False)
    px = [0.0] * (w * h * 4)
    Y, K = (0.86, 0.68, 0.12), (0.08, 0.07, 0.06)
    for y in range(h):
        for x in range(w):
            band = ((x + y) // 8) % 2
            c = Y if band == 0 else K
            g = 0.9 + 0.1 * noise.noise(Vector((x * 0.2, y * 0.2, 3.0)))
            j = 0.96 + 0.06 * rnd.random()
            i = (y * w + x) * 4
            px[i], px[i + 1], px[i + 2], px[i + 3] = c[0] * g * j, c[1] * g * j, c[2] * g * j, 1.0
    img.pixels = px
    img.pack()
    return img


@model
def lib_shutter_pole():
    B = Builder()
    steel = B.mat(material("pole_steel", tex_panel("pole_steel", hx("#7C8590"), hx("#B8C2CC"), seed=SEEDPE % 31)))
    dark = B.mat(material("pole_dark", tex_panel("pole_dark", hx("#3C424A"), hx("#6A727C"), seed=SEEDPE % 17)))
    haz = B.mat(material("pole_hazard", tex_hazard("pole_hazard")))
    mi = B.mat(material("pole_vc"))
    WHITE = hx("#FFFFFF")
    HW, TOP = 30.0, 30.0
    # the posts: channel sections (a web and two flanges), bolted foot plates
    for side in (-1, 1):
        x = side * (HW - 2.2)
        bx(B, (x, 0, TOP / 2 - 1), (1.4, 5.0, TOP - 2), WHITE, dark, bevel=0.2)          # web
        for fy in (-2.3, 2.3):
            bx(B, (x - side * 1.2, fy, TOP / 2 - 1), (3.6, 0.8, TOP - 2), WHITE, dark, bevel=0.15)  # flanges
        bx(B, (x, 0, 0.5), (7.0, 9.0, 1.0), hx("#4A5058"), mi, bevel=0.2)                # foot plate
        for q in ((-2.6, -3.4), (2.6, -3.4), (-2.6, 3.4), (2.6, 3.4)):
            bolt(B, (x + q[0], q[1], 1.0), (0, 0, 1), 0.55, hx("#9AA2AA"), mi)
    # the roller housing with end caps
    bx(B, (0, 0.4, TOP - 3.2), (2 * HW + 1.0, 7.2, 6.4), WHITE, steel, bevel=0.6, segs=2)
    for side in (-1, 1):
        rod(B, Vector((side * (HW + 0.2), 0.4, TOP - 3.2)), Vector((side * (HW + 1.4), 0.4, TOP - 3.2)), 3.0, 12, hx("#555C64"), mi, caps=True)
    # the slat curtain: ribbed slats between the posts, from the floor bar up into the housing
    n = 10
    y0, y1 = 3.2, TOP - 6.4
    for k in range(n):
        z0 = y0 + (y1 - y0) * k / n
        z1 = y0 + (y1 - y0) * (k + 1) / n
        bx(B, (0, -0.2, (z0 + z1) / 2), (2 * HW - 6.6, 1.6, (z1 - z0) - 0.35), WHITE, steel, bevel=0.3, segs=1)
        rod(B, Vector((-HW + 3.6, -1.05, z1 - 0.3)), Vector((HW - 3.6, -1.05, z1 - 0.3)), 0.32, 6, hx("#59616A"), mi)  # the rib
    # the bottom bar with hazard chevrons on its face
    bx(B, (0, -0.2, 1.6), (2 * HW - 6.2, 2.6, 3.2), WHITE, dark, bevel=0.3)
    hz = B.bm
    fv = [hz.verts.new((-HW + 3.4, -1.56, 0.4)), hz.verts.new((HW - 3.4, -1.56, 0.4)), hz.verts.new((HW - 3.4, -1.56, 2.9)), hz.verts.new((-HW + 3.4, -1.56, 2.9))]
    f = hz.faces.new(fv)
    B.tag([f], WHITE, haz, "side", 1.0)
    # the status lamp box on the housing, a cable conduit down the right post
    bx(B, (HW - 8, -3.4, TOP - 3.0), (5.0, 1.6, 3.0), hx("#2E3238"), mi, bevel=0.2)
    bx(B, (HW - 9.4, -4.3, TOP - 3.0), (1.4, 0.4, 1.4), hx("#E04030"), mi, bevel=0.1)
    bx(B, (HW - 6.6, -4.3, TOP - 3.0), (1.4, 0.4, 1.4), hx("#40D060"), mi, bevel=0.1)
    rod(B, Vector((HW - 1.0, -2.6, TOP - 5)), Vector((HW - 1.0, -2.6, 2.0)), 0.6, 8, hx("#30343A"), mi)
    B.finish("lib_shutter_pole", ao=0.5, top=0.25)


def star(B, c, R, r, arms, rot, color, mi, th=0.7):
    """a flat starfish: a fan of 2*arms points round a raised centre"""
    bm = B.bm
    top = bm.verts.new((c[0], c[1], c[2] + th * 1.6))
    ring = []
    for i in range(arms * 2):
        a = rot + math.pi * i / arms
        rr = R if i % 2 == 0 else r
        ring.append(bm.verts.new((c[0] + math.cos(a) * rr, c[1] + math.sin(a) * rr, c[2] + (0.15 if i % 2 == 0 else th))))
    faces = [bm.faces.new([top, ring[i], ring[(i + 1) % len(ring)]]) for i in range(len(ring))]
    B.tag(faces, color, mi, "top", 0.3)
    return faces


@model
def lib_shore_life_pole():
    """a cluster of shore life for the beaches, tide pools, reef flats and wreck holds: starfish, scallop and cone
    shells, sea anemones (a column with a ring of tentacles), a sea urchin, pebbles - about 34 x 26 u, flat on the sand"""
    rnd = random.Random(SEEDPE + 3)
    B = Builder()
    mi = B.mat(material("pole_life_vc"))
    pebble = B.mat(material("pole_pebble", tex_strata("pole_pebble", [hx("#9C9488"), hx("#7E766C"), hx("#B4AC9E"), hx("#8A8276")], seed=29)))
    STAR = [hx("#E2703A"), hx("#C8463A"), hx("#E8A040"), hx("#9A4AA0")]
    for k in range(5):
        star(B, (rnd.uniform(-15, 15), rnd.uniform(-11, 11), 0.05), rnd.uniform(2.6, 3.8), rnd.uniform(0.9, 1.2), 5, rnd.uniform(0, 6.28), STAR[k % len(STAR)], mi)
    # scallop shells: a ribbed fan (a flattened half cone), cone shells
    for k in range(5):
        cx, cy = rnd.uniform(-16, 16), rnd.uniform(-12, 12)
        a0 = rnd.uniform(0, 6.28)
        bm = B.bm
        hinge = bm.verts.new((cx, cy, 0.25))
        pts = []
        for i in range(9):
            a = a0 - 1.1 + 2.2 * i / 8
            rr = 2.2 * (1.0 + 0.08 * (i % 2))
            pts.append(bm.verts.new((cx + math.cos(a) * rr, cy + math.sin(a) * rr, 0.25 + 0.5 * math.sin(math.pi * i / 8))))
        fs = [bm.faces.new([hinge, pts[i], pts[i + 1]]) for i in range(8)]
        B.tag(fs, [hx("#F2E2C8"), hx("#E8C8A8"), hx("#F0D8D0")][k % 3], mi, "top", 0.3)
    for k in range(3):
        B.cyl((rnd.uniform(-14, 14), rnd.uniform(-10, 10), 0.6), 0.9, 0.05, 2.6, 7, hx("#D8C0A0"), mi, rot=(1.45, rnd.uniform(-0.4, 0.4)))
    # sea anemones: a squat column, a crown of tentacles round a disc
    for k in range(3):
        cx, cy = rnd.uniform(-12, 12), rnd.uniform(-8, 8)
        col = [hx("#3AA0A0"), hx("#D85A7A"), hx("#7AC060")][k]
        B.cyl((cx, cy, 0), 1.7, 1.3, 2.2, 10, hx("#6A4A50"), mi)
        for i in range(12):
            a = math.tau * i / 12
            rod(B, Vector((cx + math.cos(a) * 1.1, cy + math.sin(a) * 1.1, 2.2)), Vector((cx + math.cos(a) * 2.4, cy + math.sin(a) * 2.4, 3.4 + 0.5 * math.sin(i))), 0.28, 4, col, mi)
    # a sea urchin: a dark ball with spines
    ux, uy = rnd.uniform(-8, 8), rnd.uniform(-8, 8)
    B.blob((ux, uy, 0), (1.3, 1.3, 1.1), 1, 1.0, hx("#2A1E30"), mi, rnd, amp=0.1)
    for i in range(14):
        a, e = rnd.uniform(0, 6.28), rnd.uniform(0.2, 1.3)
        d = Vector((math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e)))
        o = Vector((ux, uy, 0.9))
        rod(B, o, o + d * 2.4, 0.09, 3, hx("#3A2A44"), mi)
    for k in range(10):
        B.blob((rnd.uniform(-17, 17), rnd.uniform(-13, 13), 0), (rnd.uniform(0.8, 1.8), rnd.uniform(0.7, 1.5), rnd.uniform(0.5, 1.0)), 1, 1.0, hx("#FFFFFF"), pebble, rnd, amp=0.25, uvs=0.2)
    B.finish("lib_shore_life_pole", ao=0.35, top=0.3)


# ---- run -------------------------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_pole.py", "seed": SEEDPE,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_pole_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
