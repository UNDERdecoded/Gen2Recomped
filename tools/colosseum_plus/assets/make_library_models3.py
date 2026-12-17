# COLOSSEUM+ asset library (ROAD round 3): ORIGINAL models in Colosseum's style for the road BIOMES (forest,
# foothills, volcanic ground), the DESERT's detail and the SEABED (user requests 2026-12-16: "More DETAIL and
# DECORATIONS for the DESERT and UNDERWATER"; "near AGATE -> green FORESTS ... the VOLCANO area").
# Run (TEMP / config on a scratch drive, see ../run_blender.ps1):
#   blender.exe -b --factory-startup --python make_library_models3.py -- <outdir> [name,name,...]
# Helpers (palette, painted 64 x 64 textures, the bmesh Builder with the baked vertex light, the export) are round 1's,
# read from make_library_models.py (its model list is not run), with round 2's bevel fix. No disc data; seeded.
# Style rules: COLOSSEUM_PLUS.md 17.5 (GameCube budgets, chunky shapes, light baked into vertex colours).
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Every model's FRONT faces -Y in Blender (= the camera side in the field).
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])
MODELS.clear()
SEED3 = 331

_box1 = Builder.box
def _box2(self, c, s, color, mi=0, bevel=0.0, rot=0.0, uvmode="side", uvs=1.0):
    before = set(self.bm.faces)
    faces = _box1(self, c, s, color, mi, bevel, rot, uvmode, uvs)
    if bevel > 0:
        new = [f for f in self.bm.faces if f not in before]
        self.tag(new, color, mi, uvmode, uvs)
        return new
    return faces
Builder.box = _box2

PAL.update({
    "cactus": hx("#6E8A4A"), "cactus_dk": hx("#4E6A38"), "cactus_lt": hx("#94AE62"), "spine": hx("#E8DDB0"),
    "bone": hx("#E6DCC4"), "bone_dk": hx("#B8A88A"), "bark": hx("#6A5038"), "bark_dk": hx("#4A3626"),
    "leaf": hx("#4F7A3E"), "leaf_dk": hx("#3A5E30"), "leaf_lt": hx("#6E9650"), "pine": hx("#3E5E3A"), "pine_dk": hx("#2C4630"),
    "basalt": hx("#3E3A3C"), "basalt_lt": hx("#5A5456"), "ember": hx("#E0642A"),
    "kelp": hx("#5A7A3A"), "kelp_dk": hx("#3E5A2A"), "barnacle": hx("#D8D0BC"), "wet_rock": hx("#5E6A66"),
    "hull": hx("#5A4634"), "hull_dk": hx("#3E3024"), "grass_dry": hx("#C8B070"), "grass_dk": hx("#9C8650"),
    "sandstone": hx("#D2B486"), "sandstone_dk": hx("#A88A62"),
})

def ribbon(B, pts, widths, color_fn, mi, normal=(0, 1, 0)):
    """a strip along pts (list of (x, y, z)), half-width widths[i] across `normal` x tangent"""
    prev = None
    for i, p in enumerate(pts):
        q = pts[min(len(pts) - 1, i + 1)]; o = pts[max(0, i - 1)]
        t = Vector((q[0] - o[0], q[1] - o[1], q[2] - o[2]))
        if t.length < 1e-6: t = Vector((0, 0, 1))
        side = t.cross(Vector(normal))
        if side.length < 1e-6: side = Vector((1, 0, 0))
        side.normalize(); side *= widths[i]
        pair = (B.bm.verts.new((p[0] - side.x, p[1] - side.y, p[2] - side.z)), B.bm.verts.new((p[0] + side.x, p[1] + side.y, p[2] + side.z)))
        if prev:
            f = B.bm.faces.new([prev[0], prev[1], pair[1], pair[0]]); B.tag([f], color_fn(i), mi)
        prev = pair

# ---- desert ------------------------------------------------------------------------------------------
@model
def lib_cactus_saguaro():  # a tall ribbed column cactus with two up-turned arms, pale spine dots
    rnd = random.Random(SEED3 + 1)
    B = Builder(); mi = B.mat(material("saguaro"))
    H = 34
    B.cyl((0, 0, 0), 3.0, 2.6, H, 10, PAL["cactus"], mi)
    B.blob((0, 0, H - 2.2), (2.6, 2.6, 2.6), 1, 1.0, PAL["cactus_lt"], mi, rnd, amp=0.05, flat_bottom=False)
    for side, z0, up in ((1, 12, 11), (-1, 17, 8)):
        x = side * 2.4
        B.cyl((x, 0, z0), 1.6, 1.6, 6.0, 8, PAL["cactus_dk"], mi, rot=(0, side * math.pi / 2))
        B.cyl((side * 7.6, 0, z0 - 0.4), 1.7, 1.5, up, 8, PAL["cactus"], mi)
        B.blob((side * 7.6, 0, z0 + up - 1.5), (1.5, 1.5, 1.5), 1, 1.0, PAL["cactus_lt"], mi, rnd, amp=0.05, flat_bottom=False)
    for k in range(26):  # spine tufts
        a = rnd.uniform(0, math.tau); z = rnd.uniform(2, H - 3)
        B.box((math.cos(a) * 3.0, math.sin(a) * 3.0, z), (0.5, 0.5, 0.5), PAL["spine"], mi)
    B.finish("lib_cactus_saguaro", ao=0.4, top=0.25)

@model
def lib_cactus_barrel():  # a squat barrel cactus cluster with a red flower crown
    rnd = random.Random(SEED3 + 2)
    B = Builder(); mi = B.mat(material("barrel"))
    for k, (x, y, r, h) in enumerate(((0, 0, 4.2, 7.5), (5.4, 1.6, 2.6, 4.5), (-4.0, 2.4, 2.2, 3.8))):
        B.blob((x, y, 0), (r, r, h * 0.55), 1, 1.0, PAL["cactus"] if k % 2 == 0 else PAL["cactus_dk"], mi, rnd, amp=0.08)
        for j in range(5):
            a = j / 5 * math.tau
            B.box((x + math.cos(a) * r * 0.35, y + math.sin(a) * r * 0.35, h * 0.95), (0.9, 0.9, 0.7), hx("#D8584A"), mi)
    B.finish("lib_cactus_barrel", ao=0.45)

@model
def lib_prickly_pear():  # flat paddle cactus: oval pads stacked at angles
    rnd = random.Random(SEED3 + 3)
    B = Builder(); mi = B.mat(material("pear"))
    def pad(c, rx, rz, yaw, tilt, col):
        n = 10; vs = []
        for k in range(n):
            a = k / n * math.tau
            x, z = math.cos(a) * rx, math.sin(a) * rz + rz
            cx, cz = x * math.cos(tilt) - z * math.sin(tilt), x * math.sin(tilt) + z * math.cos(tilt)
            vs.append((c[0] + cx * math.cos(yaw), c[1] + cx * math.sin(yaw), c[2] + cz))
        for off in (-0.6, 0.6):
            ny, nx = math.cos(yaw) * off, -math.sin(yaw) * off
            f = B.quad([(v[0] + nx, v[1] + ny, v[2]) for v in (vs if off > 0 else vs[::-1])], col, mi)
    pad((0, 0, 0), 3.4, 4.2, 0.2, 0.0, PAL["cactus"])
    pad((1.5, 0.3, 7.0), 2.8, 3.4, 0.6, 0.5, PAL["cactus_lt"])
    pad((-1.8, -0.2, 6.2), 2.6, 3.2, -0.3, -0.6, PAL["cactus_dk"])
    pad((4.6, 1.0, 0), 2.4, 3.0, 1.2, 0.3, PAL["cactus"])
    B.finish("lib_prickly_pear", ao=0.3, top=0.2)

@model
def lib_dry_grass():  # a clump of dry desert grass: thin bent blades, straw coloured
    rnd = random.Random(SEED3 + 4)
    B = Builder(); mi = B.mat(material("drygrass"))
    for k in range(22):
        a = rnd.uniform(0, math.tau); r = rnd.uniform(0, 3.4)
        x, y = math.cos(a) * r, math.sin(a) * r
        h = rnd.uniform(5, 10); lean = rnd.uniform(0.3, 1.0)
        pts = [(x + math.cos(a) * lean * (s / 4) ** 2 * 3, y + math.sin(a) * lean * (s / 4) ** 2 * 3, h * s / 4) for s in range(5)]
        ribbon(B, pts, [0.45 * (1 - s / 5) + 0.05 for s in range(5)], lambda i: PAL["grass_dry"] if (i + k) % 2 else PAL["grass_dk"], mi,
               normal=(-math.sin(a), math.cos(a), 0))
    B.finish("lib_dry_grass", ao=0.5, top=0.2)

@model
def lib_bones():  # bleached bones of a large creature: a curved rib cage half sunk in sand and a long jaw
    rnd = random.Random(SEED3 + 5)
    B = Builder(); mi = B.mat(material("bones"))
    for k in range(6):  # ribs: arcs along the spine
        y = -10 + k * 4.2
        s = 1.0 - abs(k - 2.5) * 0.12
        for side in (-1, 1):
            pts = [(side * (2 + 8 * math.sin(t / 6 * math.pi * 0.9) * s), y + t * 0.2, 11 * s * math.cos(t / 6 * math.pi * 0.55)) for t in range(7)]
            ribbon(B, pts, [0.7] * 7, lambda i: PAL["bone"] if i % 3 else PAL["bone_dk"], mi, normal=(0, 1, 0))
    B.cyl((0, -12, 10.5), 1.2, 1.0, 26, 6, PAL["bone"], mi, rot=(math.pi / 2, 0))   # spine
    B.box((10, -14, 1.2), (3.0, 12.0, 2.0), PAL["bone_dk"], mi, bevel=0.6, rot=0.4)  # jaw
    B.blob((0, 16, 0), (14, 6, 1.2), 1, 1.0, PAL["sand_dk"], mi, rnd, amp=0.2)       # the sand drift over it
    B.finish("lib_bones", ao=0.35, top=0.3)

@model
def lib_ruin_column():  # a broken sandstone column on a cracked plinth, a fallen drum beside it
    rnd = random.Random(SEED3 + 6)
    img = tex_strata("ruin_strata", [PAL["sandstone"], PAL["sandstone_dk"], PAL["sandstone"], hx("#C0A070")], seed=36)
    B = Builder(); mt = B.mat(material("ruin", img))
    B.box((0, 0, 1.5), (12, 12, 3), (1, 1, 1, 1), mt, bevel=0.5)
    B.cyl((0, 0, 3), 4.0, 3.8, 16, 10, (1, 1, 1, 1), mt, uvs=0.7)
    B.cyl((0, 0, 19), 3.8, 3.4, 5, 10, (0.92, 0.9, 0.86, 1), mt, jitter=0.6, rnd=rnd)
    B.cyl((10, -6, 3.8), 3.8, 3.8, 7, 10, (0.95, 0.92, 0.88, 1), mt, rot=(math.pi / 2, 0.3))
    B.finish("lib_ruin_column", ao=0.4)

@model
def lib_signpost_old():  # a weathered two-board signpost (blank boards, no text), leaning
    B = Builder(); mi = B.mat(material("signold"))
    B.cyl((0, 0, 0), 0.8, 0.7, 22, 6, PAL["wood_dk"], mi, rot=(0.06, 0.04))
    B.box((4.5, -0.8, 18), (10, 0.8, 2.6), PAL["wood"], mi, bevel=0.2, rot=0.1)
    B.box((-4.0, -0.8, 14.4), (9, 0.8, 2.4), hx("#A07850"), mi, bevel=0.2, rot=-0.15)
    B.finish("lib_signpost_old", ao=0.3)

# ---- forest / foothills / volcanic --------------------------------------------------------------------
@model
def lib_orre_pine():  # a hardy conifer: a straight trunk, five stacked drooping tiers
    rnd = random.Random(SEED3 + 7)
    B = Builder(); mi = B.mat(material("pine"))
    B.cyl((0, 0, 0), 2.2, 1.2, 22, 7, PAL["bark"], mi)
    for k in range(5):
        z = 12 + k * 9.5; r = 13 - k * 2.3
        B.cyl((0, 0, z), r, 0.8, 13 - k * 1.2, 9, PAL["pine"] if k % 2 else PAL["pine_dk"], mi, jitter=0.9, rnd=rnd)
    B.finish("lib_orre_pine", ao=0.5, top=0.3)

@model
def lib_orre_oak():  # a broadleaf tree: a forked trunk and four leaf masses
    rnd = random.Random(SEED3 + 8)
    B = Builder(); mi = B.mat(material("oak"))
    B.cyl((0, 0, 0), 3.2, 2.0, 20, 8, PAL["bark"], mi)
    B.cyl((0, 0, 18), 1.8, 1.0, 12, 6, PAL["bark_dk"], mi, rot=(0.0, 0.5))
    B.cyl((0, 0, 18), 1.8, 1.0, 12, 6, PAL["bark_dk"], mi, rot=(0.0, -0.55))
    for (x, y, z, r, c) in ((0, 0, 32, 13, "leaf"), (8, 3, 27, 9, "leaf_dk"), (-8, -2, 28, 10, "leaf_lt"), (2, -6, 25, 8, "leaf_dk")):
        B.blob((x, y, z - r * 0.35), (r, r * 0.9, r * 0.75), 2, 1.0, PAL[c], mi, rnd, amp=0.22, flat_bottom=False)
    for k in range(5):  # roots
        a = k / 5 * math.tau
        B.cyl((math.cos(a) * 2.5, math.sin(a) * 2.5, 0), 1.0, 0.3, 4, 5, PAL["bark_dk"], mi, rot=(math.sin(a) * 1.1, -math.cos(a) * 1.1))
    B.finish("lib_orre_oak", ao=0.45, top=0.3)

@model
def lib_fallen_log():  # a mossy fallen trunk with a broken stub
    rnd = random.Random(SEED3 + 9)
    B = Builder(); mi = B.mat(material("log"))
    B.cyl((-14, 0, 2.4), 2.6, 2.3, 28, 8, PAL["bark"], mi, rot=(0, math.pi / 2))
    B.blob((-2, 0, 4.0), (6, 2.6, 1.0), 1, 1.0, PAL["leaf_dk"], mi, rnd, amp=0.2)
    B.cyl((14.5, 0, 2.4), 2.4, 2.5, 1.0, 8, hx("#C8A878"), mi, rot=(0, math.pi / 2))
    B.finish("lib_fallen_log", ao=0.4)

@model
def lib_basalt_rock():  # black volcanic rock: angular columns and a glassy edge
    rnd = random.Random(SEED3 + 10)
    B = Builder(); mi = B.mat(material("basalt"))
    for k in range(7):
        a = k / 7 * math.tau + rnd.uniform(-0.2, 0.2); r = rnd.uniform(0, 5)
        h = rnd.uniform(5, 15)
        B.cyl((math.cos(a) * r, math.sin(a) * r, 0), rnd.uniform(2.2, 3.4), rnd.uniform(1.8, 3.0), h, 6, PAL["basalt"] if k % 2 else PAL["basalt_lt"], mi,
              rot=(rnd.uniform(-0.15, 0.15), rnd.uniform(-0.15, 0.15)))
    B.finish("lib_basalt_rock", ao=0.5, top=0.35)

@model
def lib_lava_vent():  # a cinder cone vent: a black rim, a glowing throat
    rnd = random.Random(SEED3 + 11)
    B = Builder(); mi = B.mat(material("vent"))
    B.cyl((0, 0, 0), 10, 4.5, 7, 12, PAL["basalt"], mi, jitter=0.8, rnd=rnd)
    B.cyl((0, 0, 6.8), 4.4, 3.0, 0.6, 10, PAL["ember"], mi)
    B.cyl((0, 0, 6.6), 3.0, 0.5, 0.4, 8, hx("#FFC070"), mi)
    B.finish("lib_lava_vent", ao=0.3, top=0.2, bounce=0.1)

# ---- underwater ---------------------------------------------------------------------------------------
@model
def lib_kelp_tall():  # a tall kelp stand: long ribbons with float bladders, from a holdfast
    rnd = random.Random(SEED3 + 12)
    B = Builder(); mi = B.mat(material("kelp"))
    B.blob((0, 0, 0), (3.0, 3.0, 1.4), 1, 1.0, PAL["wet_rock"], mi, rnd, amp=0.25)
    for k in range(6):
        a = k / 6 * math.tau + rnd.uniform(-0.3, 0.3); r = rnd.uniform(0.5, 2.2)
        x, y = math.cos(a) * r, math.sin(a) * r
        H = rnd.uniform(48, 72); ph = rnd.uniform(0, math.tau)
        pts = [(x + math.sin(ph + t * 0.5) * 3 * (t / 12), y + math.cos(ph + t * 0.4) * 2 * (t / 12), 1 + H * t / 12) for t in range(13)]
        ribbon(B, pts, [1.6 * (0.6 + 0.4 * math.sin(t * 0.7 + ph) ** 2) for t in range(13)], lambda i: PAL["kelp"] if (i + k) % 3 else PAL["kelp_dk"], mi,
               normal=(-math.sin(a), math.cos(a), 0))
        for t in (4, 8, 11):
            p = pts[t]
            B.blob((p[0], p[1], p[2] - 0.6), (0.7, 0.7, 0.8), 0, 1.0, hx("#8A9A4A"), mi, rnd, amp=0.05, flat_bottom=False)
    B.finish("lib_kelp_tall", ao=0.55, top=0.15)

@model
def lib_barnacle_rock():  # a wet sea rock crusted with barnacle cones and a starfish
    rnd = random.Random(SEED3 + 13)
    B = Builder(); mi = B.mat(material("barnacle"))
    B.blob((0, 0, 0), (9, 7, 5), 2, 1.0, PAL["wet_rock"], mi, rnd, amp=0.3)
    for k in range(18):
        a = rnd.uniform(0, math.tau); r = rnd.uniform(2, 7)
        z = 5.2 - r * 0.45 + rnd.uniform(-0.5, 0.5)
        B.cyl((math.cos(a) * r, math.sin(a) * r * 0.8, z), 0.9, 0.35, 1.2, 6, PAL["barnacle"], mi)
    pts = []
    for k in range(10):
        a = k / 10 * math.tau; rr = 2.6 if k % 2 == 0 else 1.0
        pts.append((3 + math.cos(a) * rr, -5.6 + math.sin(a) * rr * 0.3, 3.4 + math.sin(a) * rr))
    B.quad(pts, hx("#D8784A"), mi)
    B.finish("lib_barnacle_rock", ao=0.5)

@model
def lib_ship_bow():  # the bow of a sunken wooden ship: curved planks, a broken mast stump, ribs showing
    rnd = random.Random(SEED3 + 14)
    B = Builder(); mi = B.mat(material("bow"))
    L = 60
    for side in (-1, 1):
        for k in range(5):
            z = 2 + k * 3.2
            pts = []
            for t in range(9):
                u = t / 8
                y = -L / 2 + u * L
                half = 13 * math.sin(min(1.0, (1 - u) * 1.6 + 0.08) * math.pi / 2) * (0.75 + 0.25 * k / 4)
                pts.append((side * half, y, z + (1 - u) ** 2 * 6))
            ribbon(B, pts, [1.5] * 9, lambda i: PAL["hull"] if (i + k) % 2 else PAL["hull_dk"], mi, normal=(side, 0, 0))
    for k in range(5):  # exposed ribs at the broken stern
        y = L / 2 - 4 - k * 3
        B.cyl((0, y, 0), 0.7, 0.7, 18, 5, PAL["hull_dk"], mi, rot=(0, math.pi / 2))
    B.cyl((0, -6, 0), 1.6, 1.2, 26, 7, PAL["hull_dk"], mi, rot=(0.25, 0.1))  # mast stump
    B.box((0, -L / 2 - 2, 8), (1.6, 8, 1.6), PAL["hull_dk"], mi, rot=0.0)
    B.finish("lib_ship_bow", ao=0.55, top=0.2)

# ---- run -----------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models3.py", "seed": SEED3,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library3_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
