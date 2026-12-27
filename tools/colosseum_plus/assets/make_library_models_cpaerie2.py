# COLOSSEUM+ asset library (CPLUS-AERIE2-1, 2026-12-26, "-- cpaerie2"): ORIGINAL models for THE AERIE II as a place - the
# backers' hunter carrier from the post-credits montage (CpcShots "manifest" / "aerie2"), moored over the NORTHREACH's great
# glacier (docs/colosseum/COLOSSEUM_PLUS.md "cpaerie2"). The ship / ship_det pair now follow CpcWorld.W.SHIP (cpwreck4's
# exported carrier look) so the playable ship matches the montage. The montage draws the ship from CpiSet's procedural sets; the field
# needs .glb pieces, so the same look is rebuilt here: a lens hull (gunmetal-violet upper, pearl panels, a gold rim band,
# a dark belly with cargo doors), two rotor rings, cyan running lights and the procedure's violet glow.
#   * lib_aerie2_ship_cpa2    the hull: lens, rim band, bridge dome, belly hatch over the lift, engine pods (origin = the
#                             ground under the belly hatch; the hull's centre lies 170 u north (+Y), its rim ~95 u up)
#   * lib_aerie2_shipdet_cpa2 the ship's detail at the same spot: two rotor rings, running lights, the boarding cable,
#                             four mooring lines down to ice bollards, antenna masts, cargo-door seams
#   * lib_aerie2_lift_cpa2    THE BOARDING TETHER's lift: an octagonal deck, a cage frame, the winch drum, a control post
#   * lib_aerie2_cradle_cpa2  an EMPTY stasis-pod cradle from the cargo hold (the pod's shell halves open, clamps sprung)
#   * lib_aerie2_holo_cpa2    THE MANIFEST's holo table (sixteen pod marks round a turning projection)
#   * lib_aerie2_terminal_cpa2 a record terminal of the research deck (a tilted lit screen on a pedestal)
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y (faces the camera at f 0).
# Original geometry from code; no disc data, no reference image. Seeded: a run rebuilds the same files.
#   blender.exe -b --factory-startup --python make_library_models_cpaerie2.py -- <outdir> [name,name,...]
import os, sys, json
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])   # PAL, hx, reset, material, Builder, export, model, MODELS, OUT, ONLY
import random
MODELS.clear()
SEED = 2602

HULL, HULL_DK = hx("#4C4860"), hx("#353247")
PEARL, PEARL_LT = hx("#B8B3C6"), hx("#D6D2E0")
BELLY, BELLY_DK = hx("#2A2933"), hx("#1B1A22")
STEEL, STEEL_DK = hx("#6E737C"), hx("#3E424A")
GOLD, GOLD_DK = hx("#BE9850"), hx("#806535")
LIT, LIT_DIM = hx("#7FEAF4"), hx("#3E9EAA")
VIOLET, VIOLET_DK = hx("#B46AF2"), hx("#5E3486")
GLASS, GLASS_DK = hx("#8FB8D0"), hx("#2C3E52")
ICE, ICE_DK = hx("#D8E6F2"), hx("#9FB6CC")
RED = hx("#D04A3A")
CABLE = hx("#2E2F36")


def vc(B, key):
    return B.mat(material("cpaerie2_vc_" + key))


def tube(B, a, b, r, sides, col, mi=0):
    """a straight tube from a to b (open ends)"""
    a, b = Vector(a), Vector(b)
    d = b - a
    if d.length < 1e-6: return []
    w = d.normalized()
    up = Vector((0, 0, 1)) if abs(w.z) < 0.9 else Vector((1, 0, 0))
    u = w.cross(up).normalized(); v = w.cross(u).normalized()
    ra, rb = [], []
    for k in range(sides):
        t = 2 * math.pi * k / sides
        o = u * (math.cos(t) * r) + v * (math.sin(t) * r)
        ra.append(B.bm.verts.new(a + o)); rb.append(B.bm.verts.new(b + o))
    fs = []
    for k in range(sides):
        k2 = (k + 1) % sides
        fs.append(B.bm.faces.new([ra[k], ra[k2], rb[k2], rb[k]]))
    B.tag(fs, col, mi)
    return fs


def torus(B, c, R, r, nu, nv, col, mi=0, colfn=None):
    vs = []
    for i in range(nu):
        a = 2 * math.pi * i / nu
        row = []
        for j in range(nv):
            b = 2 * math.pi * j / nv
            rr = R + r * math.cos(b)
            row.append(B.bm.verts.new((c[0] + rr * math.cos(a), c[1] + rr * math.sin(a), c[2] + r * math.sin(b))))
        vs.append(row)
    for i in range(nu):
        i2 = (i + 1) % nu
        for j in range(nv):
            j2 = (j + 1) % nv
            f = B.bm.faces.new([vs[i][j], vs[i2][j], vs[i2][j2], vs[i][j2]])
            B.tag([f], colfn(i, j) if colfn else col, mi)


def lens(B, mi, c, R, sy, top_h, bot_h, nlon, ntop, nbot, topcol, botcol):
    """a lens hull: ring k of the top / bottom dome at radius R cos t, height +-h sin t; sy squashes Y (an oval)"""
    rings = []
    for k in range(ntop, 0, -1):
        t = (math.pi / 2) * k / (ntop + 0.0001)
        rings.append((R * math.cos(t), top_h * math.sin(t), "top", k))
    rings.append((R, 0.0, "rim", 0))
    for k in range(1, nbot + 1):
        t = (math.pi / 2) * k / (nbot + 0.0001)
        rings.append((R * math.cos(t), -bot_h * math.sin(t), "bot", k))
    V = []
    for (r, z, kind, k) in rings:
        row = [B.bm.verts.new((c[0] + r * math.cos(2 * math.pi * i / nlon), c[1] + sy * r * math.sin(2 * math.pi * i / nlon), c[2] + z)) for i in range(nlon)]
        V.append((row, kind, k))
    for n in range(len(V) - 1):
        ra, ka, kk = V[n]; rb, kb, _ = V[n + 1]
        for i in range(nlon):
            i2 = (i + 1) % nlon
            f = B.bm.faces.new([ra[i], ra[i2], rb[i2], rb[i]])
            if ka == "top": col = topcol(i, kk)
            else: col = botcol(i, n)
            B.tag([f], col, mi)
    # caps: the top and bottom pole fans
    for row, sign in ((V[0][0], 1), (V[-1][0], -1)):
        p = B.bm.verts.new((c[0], c[1], c[2] + (top_h if sign > 0 else -bot_h)))
        for i in range(nlon):
            i2 = (i + 1) % nlon
            f = B.bm.faces.new([row[i], row[i2], p] if sign > 0 else [row[i2], row[i], p])
            B.tag([f], HULL_DK if sign > 0 else BELLY_DK, mi)


# THE CARRIER as the montage draws it (CPLUS-WRECK-4's export plus/intro/CpcWorld.lua W.SHIP: a saucer hull - white upper,
# gunmetal belly, squash 0.22 / 0.30 -, the raised upper deck and its glass bridge, the gold rim, the violet under-ring, four
# engine pods at 45 deg with cyan nozzles, twin tail fins, the belly bay's cyan ring, the forward cannon, red / green rim
# lamps; front = -z there = -Y here). Montage units x K; the BELLY BAY is right over the origin (the lift).
K = 230.0 / 44.0                      # W.SHIP.radius 44 -> 230 field units
RIM = 115.0                           # the rim plane's height over the snow (r4: 150 sat above the road camera's frame)
W_WHITE, W_GUN, W_DARK = hx("#DBDDE5"), hx("#33363F"), hx("#1A1A21")
W_GOLD, W_VIOLET, W_CYAN, W_GLASS = hx("#CC9E47"), hx("#6B3399"), hx("#66F2FF"), hx("#80CCFF")
W_GREEN = hx("#4DFF66")


def mz(x, y, z):
    """montage (x, y up, z back) -> Blender (x, y back, z up), scaled, rim at RIM"""
    return (x * K, z * K, RIM + y * K)


@model
def lib_aerie2_ship_cpa2():
    B = Builder(); mv = vc(B, "ship")
    def topcol(i, k): return W_WHITE if (i + k) % 5 else hx("#C4C7D0")       # white plates, a few greyer panels
    def botcol(i, n): return W_GUN if (i // 2) % 2 else W_DARK
    lens(B, mv, (0, 0, RIM), 44 * K, 1.0, 0.22 * 44 * K, 0.30 * 44 * K, 24, 3, 3, topcol, botcol)
    # the raised upper deck (montage sphere (0, 8, 6) r 22, squash 0.45)
    lens(B, mv, mz(0, 8, 6), 22 * K, 1.0, 0.45 * 22 * K, 2.0, 16, 3, 1, lambda i, k: W_WHITE if i % 4 else hx("#C4C7D0"), lambda i, n: W_GUN)
    # the glass bridge (montage (0, 15, -6) r 8, squash 0.6)
    lens(B, mv, mz(0, 15, -6), 8 * K, 1.0, 0.6 * 8 * K, 2.0, 12, 2, 1, lambda i, k: W_GLASS, lambda i, n: W_DARK)
    # the gold rim
    torus(B, (0, 0, RIM), 44 * K, 2.6 * K, 20, 4, W_GOLD, mv)
    # the forward cannon: barrel, gold collar, cyan muzzle
    tube(B, mz(0, -4, -38), mz(0, -5, -64), 2.8 * K, 8, W_DARK, mv)
    tube(B, mz(0, -4, -40), mz(0, -4.2, -46), 4.6 * K, 8, W_GOLD, mv)
    B.box(mz(0, -5, -64.5), (3.6 * K, 3.6 * K, 3.6 * K), W_CYAN, mv)
    B.finish("lib_aerie2_ship_cpa2", ao=0.22, top=0.22, bounce=0.06)


@model
def lib_aerie2_shipdet_cpa2():
    B = Builder(); mv = vc(B, "shipdet")
    # the violet under-ring (montage torus y -4, R 36)
    torus(B, mz(0, -4, 0), 36 * K, 1.2 * K, 16, 3, W_VIOLET, mv)
    # four engine pods at 45 deg (montage r 36, y -9 .. 5), gold nozzle collars, cyan nozzles pointing down
    for i in range(4):
        a = i * math.pi / 2 + math.pi / 4
        x, z = math.cos(a) * 36, math.sin(a) * 36
        cx, cy, _ = mz(x, 0, z)
        B.cyl((cx, cy, RIM - 9 * K), 7 * K, 6 * K, 14 * K, 8, W_DARK, mv)
        B.cyl((cx, cy, RIM - 10.6 * K), 6.6 * K, 6.6 * K, 1.6 * K, 8, W_GOLD, mv, cap=False)
        B.cyl((cx, cy, RIM - 10.8 * K), 5.0 * K, 5.0 * K, 0.4 * K, 8, W_CYAN, mv)
    # twin tail fins (montage boxes x +-8, y 10 .. 22, z 22 .. 38)
    for s in (-1, 1):
        x0, y0, z0 = mz(s * 8, 10, 22); x1, y1, z1 = mz(s * 8, 22, 38)
        B.box((x0, (y0 + y1) / 2, (z0 + z1) / 2), (2 * K, abs(y1 - y0), abs(z1 - z0)), W_GUN, mv)
    # the belly bay over the lift: a dark well and its cyan ring (montage y -14 .. -8, r 9 / ring r 10 at y -12)
    B.cyl((0, 0, RIM - 14 * K), 9 * K, 9 * K, 6 * K, 12, W_DARK, mv, cap=False)
    torus(B, mz(0, -12, 0), 10 * K, 1.1 * K, 12, 3, W_CYAN, mv)
    # rim lamps, red / green alternating
    for k in range(8):
        a = 2 * math.pi * k / 8
        B.box(mz(math.cos(a) * 46.6, 0, math.sin(a) * 46.6), (6, 6, 6), RED if k % 2 == 0 else W_GREEN, mv, rot=a)
    # THE BOARDING CABLE from the lift's cage top up into the bay
    zb = RIM - 14 * K
    tube(B, (0, 0, 30), (0, 0, zb), 1.4, 6, CABLE, mv)
    tube(B, (-6, 0, 30), (-6, 0, zb), 0.8, 4, STEEL, mv)
    tube(B, (6, 0, 30), (6, 0, zb), 0.8, 4, STEEL, mv)
    # four MOORING LINES from the rim down to ice bollards (the ship rides tethered over the glacier)
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4 + 0.35
        top = (math.cos(a) * 44 * K, math.sin(a) * 44 * K, RIM - 6)
        gx, gy = math.cos(a) * 310, math.sin(a) * 310
        tube(B, top, (gx, gy, 10), 1.6, 4, CABLE, mv)
        B.cyl((gx, gy, 0), 9, 6, 13, 6, STEEL_DK, mv)
        B.cyl((gx, gy, -1), 17, 10, 5, 6, ICE, mv, cap=True)   # the ice heaped round the bollard
    B.finish("lib_aerie2_shipdet_cpa2", ao=0.15, top=0.2, bounce=0.1)


@model
def lib_aerie2_lift_cpa2():
    B = Builder(); mv = vc(B, "lift")
    rnd = random.Random(SEED + 3)
    # the octagonal deck on a short ice-bolted plinth
    B.cyl((0, 0, 0), 20, 19, 2.5, 8, STEEL_DK, mv)
    B.cyl((0, 0, 2.5), 17, 17, 0.8, 8, STEEL, mv)
    B.cyl((0, 0, 3.3), 17.2, 17.2, 0.4, 8, LIT_DIM, mv, cap=False)
    for k in range(4):   # deck tread plates
        B.box((0, -9 + k * 6, 3.4), (22, 1.0, 0.3), STEEL_DK, mv)
    # the cage frame: four posts and a top ring (open on the south, the way on)
    for (x, y) in ((-15, -15), (15, -15), (-15, 15), (15, 15)):
        B.box((x, y, 16), (2.4, 2.4, 28), GOLD_DK if y > 0 else STEEL, mv)
    B.box((0, 15, 30), (32, 2.4, 2.4), STEEL, mv)
    B.box((0, -15, 30), (32, 2.4, 2.4), STEEL, mv)
    B.box((15, 0, 30), (2.4, 32, 2.4), STEEL, mv)
    B.box((-15, 0, 30), (2.4, 32, 2.4), STEEL, mv)
    B.box((0, 0, 30.5), (6, 32, 1.6), STEEL_DK, mv)
    B.cyl((0, 0, 29), 5, 5, 4, 10, GOLD, mv, rot=(0, math.pi / 2))   # the winch drum
    for (x, y) in ((-15, -15), (15, -15)):
        B.box((x, -16.5, 22), (2.8, 0.4, 3), LIT, mv)                # the gate lamps
    # side rails (east / west) and the back mesh
    for x in (-15, 15):
        B.box((x, 0, 10), (0.8, 28, 1.2), STEEL, mv)
        B.box((x, 0, 6), (0.8, 28, 1.0), STEEL_DK, mv)
    B.box((0, 15, 10), (28, 0.8, 1.2), STEEL, mv)
    # the control post (south-east), its lit panel to the camera
    B.box((24, -10, 6), (5, 4, 12), STEEL_DK, mv)
    B.box((24, -12.2, 10), (4, 0.4, 3.5), LIT, mv)
    B.box((24, -12.3, 7), (1.2, 0.3, 1.2), RED, mv)
    # snow drifted against the plinth
    B.blob((-12, 18, -1), (14, 8, 4), 1, 1.0, ICE, mv, rnd=rnd, amp=0.2)
    B.blob((18, 14, -1), (10, 7, 3), 1, 1.0, ICE_DK, mv, rnd=rnd, amp=0.2)
    B.finish("lib_aerie2_lift_cpa2", ao=0.3, top=0.22, bounce=0.04)


@model
def lib_aerie2_cradle_cpa2():
    B = Builder(); mv = vc(B, "cradle")
    rnd = random.Random(SEED + 4)
    B.cyl((0, 0, 0), 15, 14, 3.0, 12, STEEL_DK, mv)
    B.cyl((0, 0, 3.0), 12, 12, 0.6, 12, VIOLET_DK, mv)
    B.cyl((0, 0, 3.6), 10.5, 10.5, 0.3, 12, LIT_DIM, mv, cap=False)
    # six clamp arms sprung open outward
    for k in range(6):
        a = 2 * math.pi * k / 6
        p0 = (11 * math.cos(a), 11 * math.sin(a), 3)
        p1 = (16 * math.cos(a), 16 * math.sin(a), 13)
        tube(B, p0, p1, 1.2, 4, STEEL, mv)
        B.box(p1, (3, 3, 2), GOLD_DK, mv, rot=a)
    # the pod's two shell halves lying open (east and west), glass panels dark
    for s in (-1, 1):
        B.cyl((s * 12, 0, 6), 7, 7, 20, 8, PEARL, mv, rot=(math.pi / 2, s * 0.9))
        B.cyl((s * 12.5, 0, 6.5), 5.6, 5.6, 18, 8, GLASS_DK, mv, rot=(math.pi / 2, s * 0.9))
    # the manifest tag plate on the south rim (blank: the entry was struck off) and a cable bundle
    B.box((0, -14.5, 2.5), (8, 0.6, 3), GOLD, mv)
    B.box((0, -14.9, 2.5), (6, 0.3, 1.6), BELLY_DK, mv)
    tube(B, (6, 12, 1), (14, 22, 1), 1.0, 4, CABLE, mv)
    tube(B, (-6, 12, 1), (-12, 24, 1), 1.0, 4, CABLE, mv)
    B.finish("lib_aerie2_cradle_cpa2", ao=0.3, top=0.22, bounce=0.05)


@model
def lib_aerie2_holo_cpa2():
    B = Builder(); mv = vc(B, "holo")
    B.cyl((0, 0, 0), 30, 26, 10, 16, STEEL_DK, mv)
    B.cyl((0, 0, 10), 28, 28, 1.6, 16, GOLD_DK, mv)
    B.cyl((0, 0, 11.6), 25, 25, 0.4, 16, GLASS_DK, mv)
    # sixteen pod marks round the rim (lit: the cargo list), the emitter in the middle
    for k in range(16):
        a = 2 * math.pi * k / 16
        B.box((22 * math.cos(a), 22 * math.sin(a), 12.4), (2.6, 2.6, 1.2), LIT if k % 2 else VIOLET, mv, rot=a)
    B.cyl((0, 0, 12), 6, 3, 5, 10, STEEL, mv)
    B.cyl((0, 0, 17), 2.2, 2.2, 1.0, 10, LIT, mv)
    # the projection: two crossed light rings and a pale globe (drawn lit; the room's glow pulses on it)
    torus(B, (0, 0, 30), 12, 0.5, 24, 3, LIT, mv)
    torus(B, (0, 0, 30), 9, 0.5, 20, 3, VIOLET, mv)
    B.blob((0, 0, 24), (6, 6, 6), 1, 1.0, LIT_DIM, mv, amp=0.0, flat_bottom=False)
    # console wings on the south side (to the camera) with lit keys
    for s in (-1, 1):
        B.box((s * 20, -24, 8), (14, 7, 3), STEEL, mv, rot=s * 0.5)
        B.box((s * 20, -24.5, 9.8), (11, 4.5, 0.4), LIT_DIM, mv, rot=s * 0.5)
    B.finish("lib_aerie2_holo_cpa2", ao=0.25, top=0.22, bounce=0.08)


@model
def lib_aerie2_terminal_cpa2():
    B = Builder(); mv = vc(B, "terminal")
    B.box((0, 0, 7), (12, 8, 14), STEEL_DK, mv, bevel=0.6)
    B.box((0, 0, 0.6), (14, 10, 1.2), BELLY_DK, mv)
    # the tilted screen head facing the camera (-Y)
    B.box((0, -1.5, 16.5), (13, 3, 9), HULL, mv, bevel=0.5)
    B.box((0, -3.1, 16.8), (10.5, 0.3, 6.8), LIT, mv)
    B.box((0, -3.3, 18.6), (9, 0.2, 0.6), PEARL_LT, mv)
    B.box((0, -3.3, 15.2), (6, 0.2, 0.5), VIOLET, mv)
    # the key shelf and a gold species plate
    B.box((0, -5.5, 11), (11, 3.6, 1.0), STEEL, mv)
    for k in range(5):
        B.box((-4 + k * 2, -6.4, 11.6), (1.4, 1.2, 0.4), LIT_DIM if k % 2 else GOLD_DK, mv)
    B.box((0, -4.1, 5), (7, 0.4, 2.4), GOLD, mv)
    tube(B, (4, 3, 1), (5, 10, 0.6), 0.8, 4, CABLE, mv)
    B.finish("lib_aerie2_terminal_cpa2", ao=0.25, top=0.22, bounce=0.06)


# ---- run -----------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_cpaerie2.py", "seed": SEED,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_cpaerie2_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
