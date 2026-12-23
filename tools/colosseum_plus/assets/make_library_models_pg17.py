# COLOSSEUM+ asset library (POSTGAME round 17, 2026-12-22): ORIGINAL pieces for R7's DRY GULCH - built headless from code (no disc
# data, no reference image; seeded):
#   * lib_gulch_bank_pg17   one 130 u run of an ERODED ROCK BANK: a sculpted face (shared-vertex sheet) leaning back as it rises,
#                           red-rock STRATA as real ledges in the geometry, an OVERHANGING lip at the top, its top surface running
#                           back into the land, TALUS and fallen blocks at the foot. Front (the face) = -Y; runs along X; base at Z 0.
#                           (rpol1: a closed rock body - lip, back down to the base, both ends capped; no baked shadow strip)
#   * lib_mud_cracks_pg17   a MUD CRACKLE decal (rpol1): thin cracks a little darker than the bed, ~5 u cells, dissolving at an
#                           irregular rim ~80 u across (it was a 100 u tile of pale plates)
#   * lib_dry_channel_pg17  a 140 u winding DRY CHANNEL: a darker scoured line with gravel and pebbles, along X
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up.
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])
MODELS.clear()
SEED17 = 1717

ROCK, ROCK_DK, ROCK_LT, ROCK_PALE = hx("#A2583E"), hx("#6E3A2A"), hx("#BE7A58"), hx("#C99A72")
BED, BED_DK = hx("#C7A27A"), hx("#8A7258")
SAND_TOP = hx("#D2AE80")   # postgame17: the bank's top surface in the plateau's own sand (it was a grey slab over the land)
MUD, MUD_LT, CRACK = hx("#BC9C74"), hx("#C8AA82"), hx("#9A8064")   # (muted: the plates read as tiles when pale)
CHAN, PEBBLE = hx("#A89878"), hx("#7E7262")


def sheet(B, P, colf, mi):
    """a shared-vertex grid of points P[i][j] (smooth shading); colf(i, j) -> the colour of cell (i, j)"""
    V = [[B.bm.verts.new(p) for p in row] for row in P]
    out = []
    for i in range(len(P) - 1):
        for j in range(len(P[0]) - 1):
            f = B.bm.faces.new((V[i][j], V[i + 1][j], V[i + 1][j + 1], V[i][j + 1]))
            B.tag([f], colf(i, j), mi)
            f.smooth = True
            out.append(f)
    return out


@model
def lib_gulch_bank_pg17():
    rnd = random.Random(SEED17 + 1)
    B = Builder(); mi = B.mat(material("gulch_bank_pg17_vc"))
    L, H = 130.0, 72.0
    xs = [-70 + 10 * i for i in range(15)]
    rows = [0, 9, 18, 21, 30, 39, 42, 51, 60, 63, 69, 72]        # strata: a ledge (a step out) at 18-21, 39-42, 60-63
    def top(x): return H + 6 * noise.noise(Vector((x * 0.04, 3.1, 0.7))) - 8 * (abs(x) / 70.0) ** 3
    P = []
    for x in xs:
        col = []
        th = top(x)
        for k, z0 in enumerate(rows):
            z = min(z0, th) if k < len(rows) - 1 else th
            y = 0.30 * z + 4.0 * noise.noise(Vector((x * 0.07, z * 0.09, 1.3)))
            if z0 in (21, 42, 63): y -= 4.0                      # the ledge's lip
            if k >= len(rows) - 2: y -= 7.0                      # the overhanging cap
            col.append((x, y, z))
        # the top: rpol1 (ROAD-POLISH r1) - a short rounded rock lip, then the BACK of the mass straight down to the base: a
        # closed rock body (it was a single sheet whose top ran 34 u back over the land - seen from the land side or from above
        # its pale back / top read as a curved sheet of folded paper, the road cut's walls worst)
        yl = col[-1][1]
        col.append((x, yl + 6, th + 0.4 * noise.noise(Vector((x * 0.05, 2.2, 0.2)))))
        col.append((x, yl + 12, th - 6))
        col.append((x, yl + 22 + 3 * noise.noise(Vector((x * 0.06, 5.5, 0.4))), -2.0))
        P.append(col)
    band = [ROCK_DK, ROCK, ROCK_LT, ROCK_PALE, ROCK, ROCK_DK, ROCK_LT, ROCK, ROCK_DK, ROCK_LT, ROCK, ROCK_LT, ROCK, ROCK_DK]
    sheet(B, P, lambda i, j: band[min(j, len(band) - 1)], mi)
    # the two ends closed (a fan from the section's middle): no open sheet edge where a run of banks stops
    for col, sgn in ((P[0], -1), (P[-1], 1)):
        cy = sum(p[1] for p in col) / len(col); cz = sum(p[2] for p in col) / len(col)
        cv = B.bm.verts.new((col[0][0], cy, cz))
        vs = [B.bm.verts.new(p) for p in col] + []
        ring = vs + [vs[0]]
        for a, b in zip(ring[:-1], ring[1:]):
            # (the fan triangle's normal x must point out of the end: flip the order when it does not)
            e1 = (a.co.y - cv.co.y, a.co.z - cv.co.z); e2 = (b.co.y - cv.co.y, b.co.z - cv.co.z)
            nx = e1[0] * e2[1] - e1[1] * e2[0]
            if abs(nx) < 1e-6: continue
            f = B.bm.faces.new((cv, a, b) if nx * sgn > 0 else (cv, b, a))
            B.tag([f], ROCK_DK, mi)
    # talus and fallen blocks at the foot
    for k in range(9):
        x = rnd.uniform(-60, 60)
        B.blob((x, -rnd.uniform(6, 16), 0), (rnd.uniform(4, 9), rnd.uniform(4, 8), rnd.uniform(3, 6)), 0, 1.0, (ROCK_DK, ROCK, ROCK_LT)[k % 3], mi, rnd, amp=0.3)
    for k in range(2):
        B.box((rnd.uniform(-45, 45), -rnd.uniform(18, 26), 4), (12, 9, 8), ROCK if k else ROCK_LT, mi, rot=rnd.uniform(-0.6, 0.6))
    # (rpol1: the baked shadow strip on the bed is gone - its graded quads read as dark grey slabs with hard ends on the bed)
    B.finish("lib_gulch_bank_pg17", ao=0.55)


@model
def lib_mud_cracks_pg17():
    # rpol1 (ROAD-POLISH r1): a subtle CRACKLE decal - only the cracks, thin and a little darker than the bed, over the bed
    # itself (no plates, no square patch: the old 100 u tile of pale 10 u plates read as big cartoon floor tiles), cells
    # ~5 u across (Wes ~17.5 u), the network thinning out to nothing at an irregular rim so the patch dissolves into the bed
    rnd = random.Random(SEED17 + 2)
    B = Builder(); mi = B.mat(material("mud_cracks_pg17_vc"))
    CR, CR_LT = hx("#977552"), hx("#A5835E")
    R0, cell = 42.0, 5.2
    n = int(2 * R0 / cell) + 1
    g = {}
    for i in range(n + 1):
        for j in range(n + 1):
            g[i, j] = (-R0 + i * cell + rnd.uniform(-1.9, 1.9), -R0 + j * cell + rnd.uniform(-1.9, 1.9))
    def rim(a): return R0 * (0.78 + 0.16 * noise.noise(Vector((math.cos(a) * 1.3, math.sin(a) * 1.3, 4.1))))
    def keep(p, q):
        mx, my = (p[0] + q[0]) / 2, (p[1] + q[1]) / 2
        d = math.hypot(mx, my) / max(1.0, rim(math.atan2(my, mx)))
        if d >= 1.0: return False
        return rnd.random() < (0.94 if d < 0.55 else 0.94 * (1.0 - (d - 0.55) / 0.45))
    for i in range(n + 1):
        for j in range(n + 1):
            for (di, dj) in ((1, 0), (0, 1)):
                if (i + di, j + dj) not in g: continue
                p, q = g[i, j], g[i + di, j + dj]
                if not keep(p, q): continue
                dx, dy = q[0] - p[0], q[1] - p[1]
                L = math.hypot(dx, dy) or 1.0
                w = rnd.uniform(0.28, 0.5)
                nx, ny = -dy / L * w, dx / L * w
                z = 0.22
                B.quad([(p[0] - nx, p[1] - ny, z), (q[0] - nx, q[1] - ny, z), (q[0] + nx, q[1] + ny, z), (p[0] + nx, p[1] + ny, z)], CR if rnd.random() < 0.7 else CR_LT, mi)
    B.finish("lib_mud_cracks_pg17", ao=0.0, top=0.25)


@model
def lib_dry_channel_pg17():
    rnd = random.Random(SEED17 + 3)
    B = Builder(); mi = B.mat(material("dry_channel_pg17_vc"))
    segs = 14
    P = []
    for i in range(segs + 1):
        x = -70 + 140 * i / segs
        y = 6 * math.sin(x * 0.045) + 2 * math.sin(x * 0.13)
        w = 6 + 2.5 * math.sin(x * 0.09 + 1.0)
        P.append([(x, y - w, 0.3), (x, y, 0.15), (x, y + w, 0.3)])
    sheet(B, P, lambda i, j: CHAN, mi)
    for k in range(16):
        x = rnd.uniform(-66, 66); y = 6 * math.sin(x * 0.045) + rnd.uniform(-5, 5)
        B.box((x, y, 0.6), (rnd.uniform(1.2, 2.6), rnd.uniform(1.0, 2.2), 1.0), PEBBLE, mi, rot=rnd.uniform(0, 3))
    B.finish("lib_dry_channel_pg17", ao=0.1)


manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_pg17.py", "seed": SEED17,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_pg17_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
