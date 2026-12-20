# COLOSSEUM+ asset library (LEGENDS round 14): ORIGINAL models for chapter E8 "Star Watch" and LQ13 "The Wishing Night"
# (the MESA OBSERVATORY and STARFALL BASIN) - built headless from code (no disc data; seeded, so a run rebuilds the same
# files):
#   * lib_obs_dome       the MESA OBSERVATORY: a sandstone drum with a band of windows, a white riveted DOME with its
#                        observing SLIT open to the south-up sky, the great telescope's tube showing in it, a porch
#                        frame round the door (front = the camera side), a weather vane
#   * lib_telescope      the GREAT TELESCOPE inside the dome: a stepped pier, a fork mount, a long tube tilted up to the
#                        north, a finder scope, a counterweight, an eyepiece cage
#   * lib_scope_small    an astronomer's field telescope on a wooden tripod
#   * lib_sighting_stone an old survey SIGHTING STONE: a weathered standing stone with a bronze ring sight on a swivel
#   * lib_meteorite      a fallen METEORITE: a dark pitted lump with a fused crust and pale blue glassy veins
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y (faces the field camera at f 0).
# Run (TEMP / config on a scratch drive, see ../run_blender.ps1):
#   blender.exe -b --factory-startup --python make_library_models_l14.py -- <outdir> [name,name,...]
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])   # PAL, hx, reset, tex_*, material, Builder, export, model, MODELS, OUT, ONLY
MODELS.clear()
SEED14 = 1414

SANDST = [hx("#C08A62"), hx("#D6A57A"), hx("#A66E4C"), hx("#CC9A70")]
WHITE, WHITE_DK, STEEL, STEEL_DK = hx("#E6E2D8"), hx("#B9B4AA"), hx("#8C949C"), hx("#4C5258")
BRASS, NIGHT = hx("#B8903E"), hx("#1C2230")


def ring_band(B, mi, r_in, r_out, z0, z1, seg, color, a0=0.0, a1=math.tau, xf=None):
    """an annular solid between two radii (a wall ring), optionally an arc; xf(x, y, z) -> (x, y, z) places it"""
    bm = B.bm
    xf = xf or (lambda x, y, z: (x, y, z))
    full = abs((a1 - a0) - math.tau) < 1e-6
    n = seg if full else seg + 1
    def ring(r, z):
        return [bm.verts.new(xf(math.cos(a0 + (a1 - a0) * i / seg) * r, math.sin(a0 + (a1 - a0) * i / seg) * r, z)) for i in range(n)]
    ob, ot, ib, it = ring(r_out, z0), ring(r_out, z1), ring(r_in, z0), ring(r_in, z1)
    faces = []
    for i in range(seg):
        j = (i + 1) % n if full else i + 1
        faces.append(bm.faces.new([ob[i], ob[j], ot[j], ot[i]]))
        faces.append(bm.faces.new([ib[j], ib[i], it[i], it[j]]))
        faces.append(bm.faces.new([ot[i], ot[j], it[j], it[i]]))
    B.tag(faces, color, mi, "cyl", 1.4)
    return faces


@model
def lib_obs_dome():
    rnd = random.Random(SEED14 + 1)
    B = Builder(); mi = B.mat(material("obs_dome_vc")); mt = mi   # (vertex colour only: the model stays under 64 KB)
    bm = B.bm
    R, H = 34.0, 30.0
    # the plinth and the sandstone drum
    B.cyl((0, 0, 0), R + 4, R + 3, 3, 12, SANDST[2], mt)
    B.cyl((0, 0, 3), R, R, H - 3, 12, SANDST[0], mt)
    B.cyl((0, 0, H - 1), R + 1.6, R + 1.6, 2.2, 12, SANDST[1], mi)            # the cornice under the dome
    # a band of dark windows round the drum (not over the door)
    for k in range(6):
        a = -math.pi / 2 + (k + 0.5) * math.tau / 6
        if abs(math.atan2(math.sin(a + math.pi / 2), math.cos(a + math.pi / 2))) < 0.5: continue
        x, y = math.cos(a) * (R + 0.2), math.sin(a) * (R + 0.2)
        B.box((x, y, 18), (5.0, 1.0, 7.0), NIGHT, mi, rot=a + math.pi / 2)
    # the porch frame round the door (front, -y): two piers, a lintel, the dark doorway
    B.box((-11, -R - 2.5, 10), (4, 6, 20), SANDST[2], mi, bevel=0.4)
    B.box((11, -R - 2.5, 10), (4, 6, 20), SANDST[2], mi, bevel=0.4)
    B.box((0, -R - 2.5, 21.5), (26, 7, 3.5), SANDST[1], mi, bevel=0.4)
    B.box((0, -R - 0.6, 9.5), (17, 1.2, 19), hx("#2A2320"), mi)
    B.box((0, -R - 5.6, 0.8), (22, 6, 1.6), SANDST[3], mi)                    # the step
    # THE DOME: a hemisphere of riveted white plates with the SLIT open from the crown down its south face
    SEG, RN = 14, 5
    RD = R + 0.5
    slit = 0.16                                     # half-width of the slit (radians of azimuth) round -y
    def P(k, s):
        el = (math.pi / 2) * k / RN
        az = -math.pi / 2 + slit + (math.tau - 2 * slit) * s / SEG
        return (math.cos(az) * math.cos(el) * RD, math.sin(az) * math.cos(el) * RD, H + math.sin(el) * RD)
    rows = [[bm.verts.new(P(k, s)) for s in range(SEG + 1)] for k in range(RN + 1)]
    for k in range(RN):
        for s in range(SEG):
            f = bm.faces.new([rows[k][s], rows[k][s + 1], rows[k + 1][s + 1], rows[k + 1][s]])
            B.tag([f], WHITE if (s + k) % 2 == 0 else hx("#DCD8CE"), mi); f.smooth = True
    # (the slit's dark inside: the back panel below - no inner shell, the model stays under 64 KB)
    # the slit's two steel shutter rails
    for sgn in (-1, 1):
        az = -math.pi / 2 + sgn * slit
        for k in range(0, RN, 2):
            el = (math.pi / 2) * (k + 0.5) / RN
            c = (math.cos(az) * math.cos(el) * (RD + 0.8), math.sin(az) * math.cos(el) * (RD + 0.8), H + math.sin(el) * (RD + 0.8))
            B.box(c, (2.0, 2.0, RD * 3.2 / RN + 0.6), STEEL, mi, rot=az)
    # the dark sky gap inside the slit: a back panel so the slit reads as open
    B.box((0, -2, H + 12), (2 * RD * math.sin(slit) * 0.9, 1.0, 26), NIGHT, mi)
    # the great telescope's tube in the slit, pointing up and south
    tilt = math.radians(48)
    B.cyl((0, -6, H + 6), 5.0, 4.4, 34, 12, hx("#ECE8E0"), mi, rot=(-tilt, 0))
    B.cyl((0, -6 - 34 * math.sin(tilt) * 0.98, H + 6 + 34 * math.cos(tilt) * 0.98), 5.6, 5.6, 3, 12, BRASS, mi, rot=(-tilt, 0))
    # the crown cap, a weather vane, a red aviation lamp
    B.cyl((0, 0, H + RD - 1), 5, 3, 3, 10, STEEL, mi)
    B.box((0, 0, H + RD + 7), (0.6, 0.6, 12), STEEL_DK, mi)
    B.box((2.5, 0, H + RD + 11), (6, 0.4, 2.2), STEEL_DK, mi)
    B.blob((0, 0, H + RD + 13), (0.9, 0.9, 0.9), 1, 1.0, hx("#E04030"), mi, rnd, amp=0.05, flat_bottom=False)
    # a ladder up the drum (east) and a cable box
    B.box((-R + 1, -8, 8), (4, 6, 8), STEEL, mi, bevel=0.3, rot=0.3)
    B.finish("lib_obs_dome", ao=0.35, top=0.25, bounce=0.06)


@model
def lib_telescope():
    B = Builder(); mi = B.mat(material("telescope_vc"))
    # the stepped pier
    B.cyl((0, 0, 0), 14, 13, 4, 16, hx("#8A847C"), mi)
    B.cyl((0, 0, 4), 9, 7.5, 20, 12, hx("#A39C93"), mi)
    B.cyl((0, 0, 24), 10, 10, 2, 12, STEEL_DK, mi)
    # the fork mount
    B.box((0, 0, 28), (18, 8, 4), STEEL, mi, bevel=0.5)
    for x in (-8, 8):
        B.box((x, 0, 37), (2.6, 6, 16), STEEL, mi, bevel=0.4)
    # the tube: long, white, tilted up to the north (+y); dew shield, end rings
    tilt = math.radians(52)
    c = Vector((0, 0, 42))
    L = 70.0
    d = Vector((0, math.sin(tilt), math.cos(tilt)))
    base = c - d * (L * 0.38)
    B.cyl(tuple(base), 6.4, 6.4, L, 16, WHITE, mi, rot=(-tilt, 0))
    top = base + d * L
    B.cyl(tuple(top - d * 6), 7.2, 7.2, 8, 16, hx("#2A2E36"), mi, rot=(-tilt, 0))     # the dew shield
    B.cyl(tuple(base + d * (L * 0.38) - d * 3), 7.0, 7.0, 6, 16, BRASS, mi, rot=(-tilt, 0))   # the trunnion ring
    B.cyl(tuple(base - d * 4), 4.4, 3.0, 6, 12, STEEL_DK, mi, rot=(-tilt, 0))         # the focuser / eyepiece cage
    # the finder scope and the counterweight bar
    fs = base + d * (L * 0.6) + Vector((7.5, 0, 0))
    B.cyl(tuple(fs), 1.6, 1.6, 18, 8, WHITE_DK, mi, rot=(-tilt, 0))
    B.box((0, -6, 30), (1.4, 1.4, 14), STEEL_DK, mi)
    B.cyl((0, -6, 22), 4, 4, 4, 10, hx("#3A3E44"), mi)
    B.finish("lib_telescope", ao=0.3, top=0.25, bounce=0.08)


@model
def lib_scope_small():
    B = Builder(); mi = B.mat(material("scope_small_vc"))
    for k in range(3):
        a = k * math.tau / 3 + 0.3
        p = Vector((math.cos(a) * 5, math.sin(a) * 5, 0))
        top = Vector((0, 0, 14))
        dd = top - p
        for s in range(3):
            cc = p + dd * ((s + 0.5) / 3)
            B.box(tuple(cc), (0.9, 0.9, dd.length / 3 + 0.4), PAL["wood"], mi)
    B.box((0, 0, 14.5), (3, 3, 1.4), STEEL_DK, mi)
    tilt = math.radians(55)
    B.cyl((0, -5, 13), 1.8, 1.6, 16, 10, WHITE, mi, rot=(-tilt, 0))
    B.cyl((0, -5 + 16 * math.sin(tilt) * 0.95, 13 + 16 * math.cos(tilt) * 0.95), 2.2, 2.2, 2, 10, BRASS, mi, rot=(-tilt, 0))
    B.finish("lib_scope_small", ao=0.3, top=0.25, bounce=0.1)


@model
def lib_sighting_stone():
    rnd = random.Random(SEED14 + 4)
    img = tex_strata("sighting_strata", [hx("#9A8E7E"), hx("#B0A592"), hx("#7E7364"), hx("#A69A88")], seed=41)
    B = Builder(); mt = B.mat(material("sighting_stone", img)); mi = B.mat(material("sighting_vc"))
    bm = B.bm
    SEG, NZ, H = 10, 6, 24.0
    rings = []
    for k in range(NZ + 1):
        z = H * k / NZ
        t = k / NZ
        row = []
        for s in range(SEG):
            a = s / SEG * math.tau
            r = (6.5 - 2.4 * t) * (1 + 0.16 * noise.noise(Vector((math.cos(a) * 1.4, math.sin(a) * 1.4, z * 0.08 + 4))))
            row.append(bm.verts.new((math.cos(a) * r * 1.25, math.sin(a) * r * 0.8, z)))
        rings.append(row)
    for k in range(NZ):
        for s in range(SEG):
            f = bm.faces.new([rings[k][s], rings[k][(s + 1) % SEG], rings[k + 1][(s + 1) % SEG], rings[k + 1][s]])
            B.tag([f], (1, 1, 1, 1), mt, "side", 1.2); f.smooth = True
    f = bm.faces.new(list(rings[NZ])); B.tag([f], hx("#8A8070"), mi)
    # carved star marks on the face (pale chips)
    for i in range(5):
        a = -math.pi / 2 + rnd.uniform(-0.5, 0.5)
        z = rnd.uniform(5, 18)
        r = 6.4 - 2.4 * z / H
        B.box((math.cos(a) * r * 1.25, math.sin(a) * r * 0.8 - 0.4, z), (1.4, 0.4, 1.4), hx("#E8DCC0"), mi, rot=0.785)
    # the bronze swivel and its RING SIGHT
    B.cyl((0, 0, H), 2.2, 2.2, 2.5, 8, BRASS, mi)
    B.box((0, 0, H + 4), (1.0, 1.0, 5), BRASS, mi)
    ring_band(B, mi, 3.2, 4.4, -0.6, 0.6, 14, BRASS, xf=lambda x, y, z: (x, z - 3.0, y + H + 10))   # upright, facing north-south
    B.box((0, 3.0, H + 10), (0.6, 0.4, 7), BRASS, mi)  # the far sight wire
    for s in range(4):
        a = rnd.uniform(0, math.tau)
        B.blob((math.cos(a) * 8, math.sin(a) * 6, 0), (rnd.uniform(1.4, 2.6),) * 2 + (1.4,), 1, 1.0, hx("#8E8474"), mi, rnd, amp=0.3)
    B.finish("lib_sighting_stone", ao=0.4, top=0.3, bounce=0.05)


@model
def lib_meteorite():
    rnd = random.Random(SEED14 + 5)
    B = Builder(); mi = B.mat(material("meteorite_vc"))
    B.blob((0, 0, 0), (9, 7.5, 6.5), 2, 1.0, hx("#3A3434"), mi, rnd, amp=0.32)
    for s in range(7):   # regmaglypts: shallow dark thumbprints in the crust
        a = rnd.uniform(0, math.tau); e = rnd.uniform(0.1, 1.1)
        B.blob((math.cos(a) * 7.6 * math.cos(e), math.sin(a) * 6.2 * math.cos(e), 2.2 + 5.6 * math.sin(e)), (1.8, 1.8, 0.8), 1, 1.0, hx("#26221F"), mi, rnd, amp=0.1)
    for s in range(5):   # pale blue glassy veins
        a = rnd.uniform(0, math.tau)
        B.box((math.cos(a) * 7.8, math.sin(a) * 6.4, rnd.uniform(2, 7)), (0.8, 4.5, 0.7), hx("#9FD8F0"), mi, rot=a)
    for s in range(6):   # scattered fusion crust chips
        a = rnd.uniform(0, math.tau); r = rnd.uniform(10, 15)
        B.blob((math.cos(a) * r, math.sin(a) * r * 0.8, 0), (1.2, 1.0, 0.8), 1, 1.0, hx("#4A4040"), mi, rnd, amp=0.3)
    B.finish("lib_meteorite", ao=0.3, top=0.35, bounce=0.04)


# ---- run -----------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_l14.py", "seed": SEED14,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_l14_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
