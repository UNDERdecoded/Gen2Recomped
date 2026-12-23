# COLOSSEUM+ asset library (POSTGAME round 7, 2026-12-22): ORIGINAL models for SQ56 HUNTER'S BOUNTY's SCORCH WASH (E14's
# side quests) - built headless from code (no disc data, no reference image; seeded, so a run rebuilds the same files):
#   * lib_halftrack_pg7   the RETRIEVAL TEAM's desert HALF-TRACK: a boxy cab with a slit windscreen on two front wheels,
#                         a rear track unit (bogie wheels in a rubber band), a flatbed with a barred CAPTURE CRATE under a
#                         tied-back tarp, jerrycans, a spare wheel, a whip antenna, the team's violet / gold stripe
#   * lib_snare_stake_pg7 a hunter's SNARE STAKE: an iron stake hammered into the sand, a wire noose coiled on it, a trip
#                         cord running off, a tin bell and a violet rag tag
#   * lib_snare_net_pg7   the SNARE NET strung across a way up: two leaning posts with guy ropes and stakes, a sagging
#                         rope net between them (knotted grid), a bell line along the top
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y (faces the field camera at f 0); the
# half-track and the net run along X.
#   blender.exe -b --factory-startup --python make_library_models_pg7.py -- <outdir> [name,name,...]
# then: python pack_glb.py <outdir>/<name>.glb  (each file < 64 KB)
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])   # PAL, hx, reset, material, Builder, export, model, MODELS, OUT, ONLY
MODELS.clear()
SEED7 = 7707

SAND, SAND_DK, SAND_LT = hx("#B89A6A"), hx("#7E6646"), hx("#D8C090")
STEEL, STEEL_DK, STEEL_LT = hx("#5E6266"), hx("#33363A"), hx("#8C9196")
RUBBER, RUBBER_LT = hx("#2A2826"), hx("#45423E")
VIOLET, GOLD = hx("#5A3482"), hx("#D8A840")
GLASS = hx("#9CC4D0")
TARP, TARP_DK = hx("#8C7A56"), hx("#5E5038")
WOOD, WOOD_DK = hx("#7E5C3E"), hx("#553C28")
ROPE, ROPE_DK = hx("#C4A070"), hx("#8E7048")
RED, OLIVE, TIN = hx("#A83A2C"), hx("#5E6A3A"), hx("#B8B4A8")
IRON, IRON_DK = hx("#4A4440"), hx("#2C2826")


def bar(B, a, b, w, color, mi, h=None):
    """a square bar from point a to point b, w thick (h tall: a flat bar)"""
    a, b = Vector(a), Vector(b)
    d = b - a
    L = d.length
    if L < 1e-4: return
    faces = B.box((0, 0, 0), (w, h or w, L), color, mi)
    q = Vector((0, 0, 1)).rotation_difference(d.normalized())
    mid = (a + b) / 2
    for v in {v for f in faces for v in f.verts}:
        v.co = q @ v.co + mid


def wheel(B, x, y, z, r, w, mi):
    """a road wheel turned to roll along X: tyre, rim, hub (centred on y: a cyl turned by rot x runs from c.y down h)"""
    y = y + w / 2
    B.cyl((x, y, z), r, r, w, 8, RUBBER, mi, rot=(math.pi / 2, 0))
    B.cyl((x, y - math.copysign(0.3, y), z), r * 0.62, r * 0.62, w + 0.2, 6, SAND_DK, mi, rot=(math.pi / 2, 0))


@model
def lib_halftrack_pg7():
    rnd = random.Random(SEED7 + 1)
    B = Builder(); mi = B.mat(material("halftrack_pg7_vc"))
    L, W = 60.0, 22.0                      # length (X: the cab at +X), width (Y)
    # the chassis rails
    for s in (-1, 1):
        B.box((0, s * 7.0, 6.0), (L - 6, 2.2, 2.4), STEEL_DK, mi)
    # FRONT: two road wheels under the engine, the mudguards
    for s in (-1, 1):
        wheel(B, 20.0, s * (W / 2 - 1.6), 5.2, 5.2, 3.2, mi)
        B.box((20.0, s * (W / 2 - 1.6), 10.8), (12.0, 4.2, 0.8), SAND_DK, mi)
    # REAR: the track units - bogie wheels in a rubber band, a drive sprocket and an idler
    for s in (-1, 1):
        y = s * (W / 2 - 2.0)
        for k, x in enumerate((-20.0, -12.5, -5.0)):
            B.cyl((x, y + 1.8, 3.6), 3.0, 3.0, 3.6, 6, STEEL_DK, mi, rot=(math.pi / 2, 0))
        B.cyl((-26.5, y + 2.2, 4.6), 4.4, 4.4, 4.4, 6, RUBBER, mi, rot=(math.pi / 2, 0))   # sprocket
        B.cyl((0.8, y + 2.2, 4.6), 4.2, 4.2, 4.4, 6, RUBBER, mi, rot=(math.pi / 2, 0))     # idler
        B.box((-12.8, y, 0.5), (27.0, 4.2, 1.0), RUBBER, mi)                       # the band: bottom run
        B.box((-12.8, y, 8.4), (28.0, 4.2, 0.9), RUBBER, mi)                       # top run
        B.box((-12.8, y, 11.0), (34.0, 4.6, 0.8), SAND_DK, mi)          # the track guard
    # the ENGINE hood and grille, the CAB with a slit windscreen
    B.box((22.0, 0, 13.0), (14.0, 14.0, 6.0), SAND, mi)
    B.box((29.4, 0, 12.0), (1.0, 12.0, 6.6), STEEL_DK, mi)
    for k in range(3):
        B.box((29.95, -3.6 + k * 3.6, 12.0), (0.4, 1.0, 5.6), STEEL_LT, mi)
    B.box((30.0, 0, 15.8), (0.8, 16.0, 1.4), hx("#F2E2A0"), mi)                 # the lamp bar
    B.box((9.0, 0, 18.0), (13.0, W - 3, 15.0), SAND, mi)              # the cab
    B.box((9.0, 0, 26.0), (14.0, W - 2, 1.2), SAND_DK, mi)             # its roof
    B.box((15.6, 0, 21.5), (0.4, W - 6, 3.2), GLASS, mi)                          # windscreen slit
    for s in (-1, 1):
        B.box((9.5, s * (W / 2 - 1.4), 21.0), (6.0, 0.4, 3.6), GLASS, mi)         # side slits
        B.box((9.0, s * (W / 2 - 1.2), 17.0), (13.2, 0.3, 1.8), VIOLET, mi)       # the team's stripe
        B.box((9.0, s * (W / 2 - 1.2), 15.4), (13.2, 0.3, 0.7), GOLD, mi)
    bar(B, (4.0, -7.0, 26.6), (2.0, -7.6, 48.0), 0.35, STEEL_DK, mi)              # whip antenna
    B.cyl((4.0, -7.0, 27.0), 0.8, 0.8, 1.2, 6, STEEL, mi)
    # the FLATBED: plank floor, low steel sides
    B.box((-13.0, 0, 11.6), (30.0, W - 2, 1.0), WOOD_DK, mi)
    for k in range(3):
        B.box((-24.0 + k * 10.4, 0, 12.2), (4.6, W - 3, 0.3), WOOD, mi)
    for s in (-1, 1):
        B.box((-13.0, s * (W / 2 - 1.0), 14.0), (30.0, 0.8, 4.0), SAND_DK, mi)
    B.box((-28.2, 0, 14.0), (0.8, W - 2, 4.0), SAND_DK, mi)
    # the CAPTURE CRATE: a steel frame with bars, a padlocked door, the tarp tied back over half of it
    cx, cz = -15.0, 12.6
    CW, CD, CH = 16.0, 14.0, 13.0
    for sx in (-1, 1):
        for sy in (-1, 1):
            B.box((cx + sx * CW / 2, sy * CD / 2, cz + CH / 2), (1.2, 1.2, CH), STEEL_DK, mi)
    for sy in (-1, 1):
        B.box((cx, sy * CD / 2, cz + CH), (CW + 1.2, 1.2, 1.2), STEEL_DK, mi)
        B.box((cx, sy * CD / 2, cz + 0.6), (CW + 1.2, 1.2, 1.2), STEEL_DK, mi)
    for k in range(3):
        x = cx - CW / 2 + 4.0 + k * 4.0
        for sy in (-1, 1):
            B.box((x, sy * CD / 2, cz + CH / 2), (0.45, 0.45, CH - 1.0), STEEL, mi)
    for k in range(2):
        y = -CD / 2 + 4.7 + k * 4.6
        B.box((cx - CW / 2, y, cz + CH / 2), (0.45, 0.45, CH - 1.0), STEEL, mi)
    B.box((cx + CW / 2 + 0.8, 1.5, cz + 6.0), (0.6, 2.0, 2.4), GOLD, mi)          # padlock
    B.box((cx - 3.0, 0, cz + CH + 1.0), (CW * 0.55, CD + 2.4, 1.0), TARP, mi)     # tarp (rolled back half)
    B.cyl((cx + 2.0, (CD + 2.6) / 2, cz + CH + 1.4), 1.6, 1.6, CD + 2.6, 6, TARP_DK, mi, rot=(math.pi / 2, 0))
    for sy in (-1, 1):
        bar(B, (cx - 3.0 - CW * 0.27, sy * (CD / 2 + 1.2), cz + CH + 0.6), (cx - 3.0 - CW * 0.27, sy * (CD / 2 + 1.2), cz + CH - 5.0), 0.8, TARP_DK, mi, h=3.0)
    # the kit on the bed: jerrycans, a spare wheel on the tailgate, a coil of rope
    for k in range(2):
        B.box((-25.6, -5.0 + k * 3.4, 15.4), (2.6, 3.0, 5.4), (OLIVE, RED)[k], mi)
    B.cyl((-29.4, 4.0, 13.0), 4.6, 4.6, 1.8, 8, RUBBER, mi, rot=(0, math.pi / 2))
    B.cyl((-29.9, 4.0, 13.0), 2.6, 2.6, 2.2, 6, SAND_DK, mi, rot=(0, math.pi / 2))
    # dents and sand on the paint (small dark patches along the lower panels)
    for k in range(0):
        x = rnd.uniform(-26, 26); s = rnd.choice((-1, 1))
        B.box((x, s * (W / 2 - 0.9), rnd.uniform(9.5, 12.5)), (rnd.uniform(1.5, 4.0), 0.3, rnd.uniform(0.6, 1.4)), SAND_DK, mi)
    B.finish("lib_halftrack_pg7", ao=0.42)


@model
def lib_snare_stake_pg7():
    rnd = random.Random(SEED7 + 2)
    B = Builder(); mi = B.mat(material("snare_stake_pg7_vc"))
    # the sand mound it is hammered into
    B.blob((0, 0, 0.0), (4.2, 4.2, 1.4), 1, 1.0, SAND_LT, mi, rnd, amp=0.12)
    # the iron stake (square, a ring at the head), a little lean
    bar(B, (0, 0, -1.0), (0.6, 0.4, 13.0), 1.0, IRON, mi)
    B.cyl((0.6, 0.4, 13.4), 1.1, 1.1, 0.5, 8, IRON_DK, mi, rot=(math.pi / 2, 0))
    # the wire noose: a coil wound on the stake + its open loop lying on the sand
    for k in range(4):
        B.cyl((0.25, 0.15, 5.0 + k * 0.9), 1.0, 1.0, 0.25, 8, STEEL_LT, mi)
    seg = 10
    for k in range(seg):
        a0, a1 = k * math.tau / seg, (k + 1) * math.tau / seg
        bar(B, (3.6 + math.cos(a0) * 2.6, -2.0 + math.sin(a0) * 2.6, 0.9), (3.6 + math.cos(a1) * 2.6, -2.0 + math.sin(a1) * 2.6, 0.9), 0.25, STEEL_LT, mi)
    bar(B, (0.3, 0.1, 5.0), (1.2, -1.2, 0.9), 0.25, STEEL_LT, mi)
    # the trip cord running off along X to a peg, a tin bell hanging from it
    bar(B, (0.5, 0.3, 9.0), (14.0, 0.0, 2.2), 0.3, ROPE, mi)
    bar(B, (14.0, 0.0, 2.6), (14.3, 0.0, -0.8), 0.6, WOOD_DK, mi)
    B.cyl((6.0, 0.15, 5.4), 0.9, 0.5, 1.6, 8, TIN, mi)
    bar(B, (6.0, 0.15, 6.2), (6.0, 0.15, 7.3), 0.15, STEEL_DK, mi)
    # the violet rag tag (the retrieval team's mark)
    B.box((0.7, -0.6, 11.4), (0.2, 1.8, 2.6), VIOLET, mi)
    B.box((0.7, -0.6, 10.0), (0.2, 1.6, 0.4), GOLD, mi)
    B.finish("lib_snare_stake_pg7", ao=0.4)


@model
def lib_snare_net_pg7():
    rnd = random.Random(SEED7 + 3)
    B = Builder(); mi = B.mat(material("snare_net_pg7_vc"))
    W, H = 56.0, 22.0
    # the posts (leaning out a little), their guy ropes to stakes
    for s in (-1, 1):
        x = s * W / 2
        bar(B, (x, 0, -1.0), (x + s * 1.4, 0, H + 2.0), 1.6, WOOD_DK, mi)
        B.box((x + s * 1.4, 0, H + 2.4), (2.2, 2.2, 0.8), IRON_DK, mi)
        for sy in (-1, 1):
            bar(B, (x + s * 1.2, 0, H), (x + s * 7.0, sy * 7.0, 0.4), 0.3, ROPE, mi)
            bar(B, (x + s * 7.0, sy * 7.0, 1.6), (x + s * 7.2, sy * 7.0, -0.6), 0.7, IRON, mi)
        B.blob((x, 0, 0.0), (3.2, 3.2, 1.0), 1, 1.0, SAND_LT, mi, rnd, amp=0.12)
    # the net: a rope grid sagging in the middle - flat ribbons facing the camera (-Y), a knot quad at every other crossing
    nx, nz = 8, 5
    def p(i, k):
        u = i / nx
        sag = 2.2 * math.sin(math.pi * u)
        return (-W / 2 + 1.2 + (W - 2.4) * u, -0.2, 1.2 + (H - 2.4) * (k / nz) - sag * (k / nz))
    def ribbon(a, b, w, color):
        ax, ay, az = a; bx, by, bz = b
        dx, dz = bx - ax, bz - az
        L = math.hypot(dx, dz) or 1.0
        nx_, nz_ = -dz / L * w / 2, dx / L * w / 2
        B.quad([(ax - nx_, ay, az - nz_), (bx - nx_, by, bz - nz_), (bx + nx_, by, bz + nz_), (ax + nx_, ay, az + nz_)], color, mi)
    for i in range(nx + 1):
        for k in range(nz):
            ribbon(p(i, k), p(i, k + 1), 0.45, ROPE if (i + k) % 2 else ROPE_DK)
    for k in range(nz + 1):
        for i in range(nx):
            ribbon(p(i, k), p(i + 1, k), 0.45, ROPE if (i + k) % 2 else ROPE_DK)
    # the top bell line with tin bells and violet rags
    bar(B, (-W / 2 + 1.4, 0, H + 1.4), (W / 2 - 1.4, 0, H + 1.4), 0.4, ROPE_DK, mi)
    for k in range(5):
        x = -W / 2 + 8.0 + k * (W - 16.0) / 4
        B.cyl((x, 0, H - 0.2), 0.9, 0.5, 1.6, 8, TIN, mi)
        B.box((x + 2.0, 0, H + 0.0), (0.2, 1.2, 2.2), VIOLET if k % 2 == 0 else GOLD, mi)
    B.finish("lib_snare_net_pg7", ao=0.4)


# ---- run -----------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_pg7.py", "seed": SEED7,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_pg7_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
