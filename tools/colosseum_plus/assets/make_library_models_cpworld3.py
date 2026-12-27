# COLOSSEUM+ asset library (CPLUS-WORLD-3, 2026-12-26, "-- cpworld3"): THE MONTAGE SET-PIECE KIT - ORIGINAL detailed props for
# the post-credits montage's places (drawn through src/colosseum/plus/intro/CpcWorld.lua, W.lib* / cpworld3 layer), replacing
# the last code-built "primitive" props of the CPLUS-WORLD-2 audit (boxes, prisms, half spheres, plain cones).
# USER 2026-12-26: "Check other models in the areas for being too primitive as well add detail and polish" (+ "In celebisbarea
# the trees are just sphere blobs on top of stick we need these models polished in these areas" - the trees were cpworld2).
#   houses / lights : lib_cottage (+glow)    keeper's cottage: stone plinth + quoins, whitewash, timber bands, slate courses,
#                                             chimney + pots, shuttered lit windows, side door + porch lamp, woodshed, barrel
#                     lib_lighthouse (+glow, +lod)  banded tapering tower, plinth, portico door, spiral windows, gallery with
#                                             railing + brackets, lantern room (lit glass, mullions), verdigris cap, vent ball
#   sea             : lib_boat (+glow)        motor launch: lofted hull (sheer, keel, antifoul, rub strake), wheelhouse with lit
#                                             windows, mast + radar bar, bow rail, fenders, life ring
#                     lib_lifeboat            enclosed orange lifeboat: lofted hull + white canopy, hatches, window strip
#                     lib_container_a/b       corrugated shipping container (ribs, frame, corner castings, door bars; b: a door
#                                             swung open + dented ribs) - neutral, tinted per box by the code
#                     lib_tanker (+glow, +lod) wrecked tanker: lofted hull, boot topping, deck pipe runs, catwalk, cranes,
#                                             tiered bridge (lit window rows), funnel, masts, rust + a breach
#                     lib_wreck_stern / lib_wreck_bow (+lod)  the reef freighter broken in two: jagged break, exposed frames
#                     lib_sub (+glow, +lod)   hunters' submersible: body of revolution with plate bands, sail with planes + a dead
#                                             searchlight, viewport, cruciform fins, prop shroud + blades, a torn breach, portholes
#   hunters' kit    : lib_crawler (+glow, +lod) tracked crawler: belts with cleats, road wheels + sprockets, glacis hull, violet
#                                             band, cab with lit windscreen, crane boom + piston + hook, work lamp, stack, rails
#                     lib_dometent_a/b        geodesic dome tent (orange / white): panels, pole arcs, vestibule, snow skirt, guys
#                     lib_sled                cargo sled: upturned runners, stanchions, slats, lashed tarp bundle, handlebar
#                     lib_crate_a/b           plank crate (braces, brackets, violet band) / ribbed metal case (latches, stencil)
#                     lib_generator (+glow)   skid generator: louvres, radiator fan, fuel tank, exhaust + rain cap, status strip
#                     lib_desk (+glow)        control desk: sloped console with live screens + keys, screen bank, cabinets
#                     lib_gantry (+glow, +lod) the steel vault's overhead crane: I-beam rails, truss bridge with hazard plates,
#                                             end trucks on wheels, trolley + drum, amber lamps
#                     lib_floodrig (+glow)    tripod floodlight: legs, mast collars, yoke, 2x2 lamp head, fins, sandbags, cable
#   ruins / relics  : lib_shrine (+glow)      the grove's relic shrine: stepped platform + stair, round pillars, lacquered lintels,
#                                             a curved mossy tile roof with upturned eaves, relic niche, two stone lanterns
#                     lib_ruinwall_a/b        coursed masonry with staggered joints, broken top, fallen blocks, soot (b: tall, an
#                                             arched window)
#                     lib_standing_a/b        weathered monoliths: irregular section, chamfered top, carved grooves, lichen (b:
#                                             broken + leaning)
#                     lib_carvedface          the rock vault's carved stone face: framed tablet, socket rings, brow ridge, nose,
#                                             barred mouth slot, carved dot columns, cracks
#   nature          : lib_coral_brain / _branch / _table   meandering dome, staghorn branches, plate coral (neutral, tinted)
#                     lib_icespire_a/b        hexagonal ice crystal clusters with secondary shards and a frost foot
#                     lib_thunderspike_a/b    kinked, fractured storm-rock spikes with scorched tips and side shards
#                     lib_obsidian_a/b        glassy black blade clusters with a violet sheen
#                     lib_drift_a/b           wind-sculpted snow drifts (lee face, cornice lip, sastrugi ripples)
#                     lib_plume (+lod) / lib_smoke   layered soft billow volumes (ash plume / vent smoke; neutral, tinted)
#                     lib_perch / lib_perch_snow   the legendaries' perch rocks: same unit footprint (r 1) and top (0.94; the snow
#                                             cap 1.13) as the old shapes, sculpted (cleaved sides, strata, cracks)
# A model with lit parts is written twice: <name> (opaque) and <name>_glow (the lit faces only, baked flat-bright; the code
# bakes it emissive). Vertex-coloured (light + AO baked), flat facets, seeded, original geometry; no disc data. Units: code
# units of the montage, +Y up (helpers below take montage x, y, z and write Blender x, -z, y).
#   blender.exe -b --factory-startup --python make_library_models_cpworld3.py -- <outdir> [name,name,...]
import os, sys, json
_here = os.path.dirname(os.path.abspath(__file__))
_src2 = open(os.path.join(_here, "make_library_models_cpworld2.py"), encoding="utf-8").read()
exec(_src2.split("@model")[0])   # (runs the base preamble) + cpworld2's tube / bend_path / card / fan + its palette
import random
MODELS.clear()
SEED = 2633

STONE, STONE_DK, STONE_LT = hx("#8A8378"), hx("#625D55"), hx("#A39C90")
PLASTER, PLASTER_SH = hx("#D6D0C2"), hx("#BBB4A4")
TIMBER, TIMBER_DK = hx("#5A4030"), hx("#3A2A1E")
SLATE, SLATE_DK, SLATE_LT, LICHEN = hx("#4A4E58"), hx("#383B44"), hx("#5E636E"), hx("#66704E")
BRICK, BRICK_DK = hx("#8A4A38"), hx("#643426")
SHUTTER = hx("#3E6A5A")
WARM, WARM_LO, AMBER, REDL = hx("#FFD08A"), hx("#E8C08A"), hx("#FFB040"), hx("#FF4030")
CYAN, GREEN_G = hx("#7AE6FF"), hx("#70FF90")
WHITE, RED, RED_DK = hx("#E4E2DA"), hx("#AE2A26"), hx("#7E1E1C")
METAL, METAL_DK, METAL_LT = hx("#5A6068"), hx("#383C42"), hx("#8A9098")
VERDI = hx("#2F4C46")
HULL_W, ANTIF, HULL_BLK, RUSTC, RUST_LT = hx("#D6D4CC"), hx("#7E2A22"), hx("#2A2C30"), hx("#6E3A24"), hx("#94552E")
ORANGE, VIOLET = hx("#E0661C"), hx("#6A3488")
WOOD, WOOD_DK, WOOD_LT = hx("#8A6A4C"), hx("#5A4430"), hx("#A88A64")
YELLOW, BLACK, GLASS_DK = hx("#C49A30"), hx("#222224"), hx("#24323E")
FAB_O, FAB_O2, FAB_W, FAB_W2 = hx("#D8691E"), hx("#B8561A"), hx("#D2D2CE"), hx("#AEAEAA")
SNOW_D, SNOW_DS = hx("#B4BED0"), hx("#94A0B8")
NEU, NEU_DK, NEU_LT, NEU_RU = hx("#A0A0A0"), hx("#848484"), hx("#B8B8B8"), hx("#6E625A")
ICE, ICE_LT, ICE_DK, ICE_FR = hx("#6B99C2"), hx("#9EC2E0"), hx("#4C7698"), hx("#BCCADC")
STORM, STORM_DK, STORM_LT, SCORCH = hx("#3C3C44"), hx("#2A2A32"), hx("#575862"), hx("#1A181A")
OBS, OBS_SH, OBS_VI = hx("#0E0C10"), hx("#332A38"), hx("#4A3458")
ASHST, ASHST_DK, ASHST_LT, SOOT = hx("#5E544A"), hx("#4A423A"), hx("#72675A"), hx("#2C2824")
FACE, FACE_DK, FACE_LT = hx("#6E5A46"), hx("#3E3226"), hx("#88725C")
LACQ = hx("#7A2E20")


def M(x, y, z): return Vector((x, -z, y))


class B3(Builder):
    def finish(self, name, ao=0.45, top=0.25, sun=(0.35, -0.45, 0.82), bounce=0.0):
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces[:])   # closed parts face out (lighting bake + normals)
        for f in self.bm.faces: f.smooth = getattr(f, "smooth", False) and f.smooth
        return Builder.finish(self, name, ao=ao, top=top, sun=sun, bounce=bounce)


def flat(fs):
    for f in fs: f.smooth = False
    return fs


def mbox(B, x0, y0, z0, x1, y1, z1, col, mi, yaw=0.0, bevel=0.0):
    c = M((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
    return flat(B.box((c.x, c.y, c.z), (abs(x1 - x0), abs(z1 - z0), abs(y1 - y0)), col, mi, bevel=bevel, rot=yaw, uvmode=None))


def mbox_c(B, cx, cy, cz, sx, sy, sz, col, mi, yaw=0.0):  # centred box, yaw about +Y (montage: x axis -> (cos, -sin))
    c = M(cx, cy, cz)
    return flat(B.box((c.x, c.y, c.z), (sx, sz, sy), col, mi, rot=yaw, uvmode=None))


def mcyl(B, x, y, z, r1, r2, h, seg, col, mi, axis="y", cap=True):
    rot = (0, 0)
    if axis == "x": rot = (0, math.pi / 2)
    elif axis == "z": rot = (math.pi / 2, 0)
    c = M(x, y, z)
    return flat(B.cyl((c.x, c.y, c.z), r1, r2, h, seg, col, mi, cap=cap, rot=rot, uvmode=None))


def msphere(B, x, y, z, r, col, mi, sub=1, sq=1.0, smooth=False, rnd=None, amp=0.0):
    c = M(x, y, z)
    return B.blob((c.x, c.y, c.z - r * sq * 0.35), (r, r, r), sub, sq, col, mi, rnd=rnd, amp=amp, uvmode=None, flat_bottom=False, smooth=smooth)


def hexa(B, P, col, mi):
    """a skewed box from 8 montage points: bottom a b c d, top a b c d"""
    v = [B.bm.verts.new(M(*p)) for p in P]
    fs = []
    for q in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
        try: fs.append(B.bm.faces.new([v[i] for i in q]))
        except ValueError: pass
    B.tag(fs, col, mi)
    return flat(fs)


def triprism(B, a, b, c, o, col, mi):
    o = Vector(o)
    P = [Vector(a), Vector(b), Vector(c)]
    v0 = [B.bm.verts.new(M(*p)) for p in P]
    v1 = [B.bm.verts.new(M(*(p + o))) for p in P]
    fs = [B.bm.faces.new(v0), B.bm.faces.new(list(reversed(v1)))]
    for i in range(3):
        j = (i + 1) % 3
        fs.append(B.bm.faces.new((v0[i], v0[j], v1[j], v1[i])))
    B.tag(fs, col, mi)
    return flat(fs)


def slab(B, p00, p10, p11, p01, n, th, col, mi):
    """a thick quad (roof course, plate): 4 montage corners + an offset normal n * th"""
    n = Vector(n).normalized() * th
    P = [Vector(p) for p in (p00, p10, p11, p01)]
    return hexa(B, [tuple(p) for p in P] + [tuple(p + n) for p in P], col, mi)


def pipe(B, pts, rads, seg, col, mi, cap=True, colf=None):
    """a tube through montage points (no jitter: machined parts)"""
    pts = [Vector(p) for p in pts]
    rings = []
    n = len(pts)
    for i in range(n):
        d = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        t = Vector((0, 1, 0)) if abs(d.y) < 0.95 else Vector((1, 0, 0))
        u = d.cross(t).normalized(); w = d.cross(u)
        rings.append([B.bm.verts.new(M(*(pts[i] + (u * math.cos(k / seg * math.tau) + w * math.sin(k / seg * math.tau)) * rads[i]))) for k in range(seg)])
    fs = []
    for i in range(n - 1):
        for k in range(seg):
            k1 = (k + 1) % seg
            f = B.bm.faces.new((rings[i][k], rings[i][k1], rings[i + 1][k1], rings[i + 1][k]))
            B.tag([f], colf(i, k) if colf else col, mi); fs.append(f)
    if cap:
        for i in (0, n - 1):
            if rads[i] > 0.02:
                f = B.bm.faces.new(rings[i]); B.tag([f], col, mi); fs.append(f)
    return flat(fs)


def ring(B, c, R, r, seg, segr, col, mi, axis="y", colf=None):
    cx, cy, cz = c
    pts = []
    for k in range(seg + 1):
        a = k / seg * math.tau
        if axis == "y": pts.append((cx + math.cos(a) * R, cy, cz + math.sin(a) * R))
        elif axis == "x": pts.append((cx, cy + math.cos(a) * R, cz + math.sin(a) * R))
        else: pts.append((cx + math.cos(a) * R, cy + math.sin(a) * R, cz))
    return pipe(B, pts, [r] * len(pts), segr, col, mi, cap=False, colf=colf)


def loft(B, secs, colf, mi, closed=True, caps=(True, True)):
    """quads between consecutive sections (lists of montage points); colf(i, j, centre) -> colour"""
    V = [[B.bm.verts.new(M(*p)) for p in s] for s in secs]
    m = len(secs[0])
    fs = []
    for i in range(len(secs) - 1):
        for j in range(m if closed else m - 1):
            j1 = (j + 1) % m
            q = (V[i][j], V[i][j1], V[i + 1][j1], V[i + 1][j])
            try: f = B.bm.faces.new(q)
            except ValueError: continue
            cen = (Vector(secs[i][j]) + Vector(secs[i + 1][j1])) * 0.5
            B.tag([f], colf(i, j, cen), mi); fs.append(f)
    for which, ok in ((0, caps[0]), (len(secs) - 1, caps[1])):
        if ok:
            try:
                f = B.bm.faces.new(V[which]); B.tag([f], colf(which, -1, Vector(secs[which][0])), mi); fs.append(f)
            except ValueError: pass
    return flat(fs)


def extrude_xy(B, pts, z0, z1, col, mi, colf=None):
    secs = [[(x, y, z0) for x, y in pts], [(x, y, z1) for x, y in pts]]
    return loft(B, secs, colf or (lambda i, j, c: col), mi)


def extrude_xz(B, pts, y0, y1, col, mi):
    secs = [[(x, y0, z) for x, z in pts], [(x, y1, z) for x, z in pts]]
    return loft(B, secs, lambda i, j, c: col, mi)


class Pair:
    def __init__(self, name, low=False):
        self.B, self.E = B3(), B3()
        self.mi = self.B.mat(material(name + "_vc"))
        self.me = self.E.mat(material(name + "_glow_vc"))
        self.low = low


def pmodel(name, glow=False, lod=False, ao=0.45, top=0.28):
    def deco(fn):
        def reg(nm, low, glowpart):
            def run():
                P = Pair(nm, low)
                fn(P)
                if glowpart:
                    P.B.bm.free(); P.E.finish(nm, ao=0.0, top=0.0, bounce=0.42)
                else:
                    P.E.bm.free(); P.B.finish(nm, ao=ao, top=top)
            MODELS[nm] = run
        stem = name[:-5]
        reg(name, False, False)
        if glow: reg(stem + "_glow_cpw3", False, True)
        if lod:
            reg(stem + "_lod_cpw3", True, False)
            if glow: reg(stem + "_lod_glow_cpw3", True, True)
        return fn
    return deco


# ==== houses / lights ============================================================================================
@pmodel("lib_cottage_cpw3", glow=True)
def cottage(P):
    B, mi, E, me = P.B, P.mi, P.E, P.me
    rnd = random.Random(SEED + 101)
    mbox(B, -15, -3, -10, 15, 1.5, 10, STONE_DK, mi)  # plinth
    for sx in (-1, 1):  # quoins, long / short alternating
        for sz in (-1, 1):
            for k in range(4):
                y0 = 1.5 + k * 3.6
                lx, lz = (2.2, 1.0) if k % 2 == 0 else (1.0, 2.2)
                x0, x1 = (14 - lx, 14.25) if sx > 0 else (-14.25, -14 + lx)
                z0, z1 = (9 - lz, 9.25) if sz > 0 else (-9.25, -9 + lz)
                mbox(B, x0, y0, z0, x1, y0 + 3.3, z1, STONE_LT if (k + sx) % 2 else STONE, mi)
    mbox(B, -14, 1.5, -9, 14, 16, 9, PLASTER, mi)  # walls
    for z in (9.0, -9.0):  # timber bands
        s = 1 if z > 0 else -1
        mbox(B, -14.3, 8.5, z - 0.05 * s, 14.3, 9.3, z + 0.4 * s, TIMBER, mi)
        mbox(B, -14.3, 15.2, z - 0.05 * s, 14.3, 16.0, z + 0.4 * s, TIMBER, mi)
    for x in (14.0, -14.0):
        s = 1 if x > 0 else -1
        mbox(B, x - 0.05 * s, 8.5, -9.3, x + 0.4 * s, 9.3, 9.3, TIMBER, mi)
    for x in (-14, 14):  # gables
        triprism(B, (x, 16, -9), (x, 16, 9), (x, 26.6, 0), (0.4 if x > 0 else -0.4, 0, 0), PLASTER_SH, mi)
    for s in (-1, 1):  # slate roof: 4 courses x 3 runs per side, each course a thick slab stepped over the one below
        d = Vector((0, 11.8, -s * 11.2)); nrm = Vector((0, 11.2, s * 11.8)).normalized()
        for k in range(4):
            t0, t1 = k / 4, (k + 1) / 4 + 0.03
            for r in range(3):
                x0, x1 = -16.2 + r * 10.8, -16.2 + (r + 1) * 10.8
                lift = nrm * 0.28
                a = Vector((x0, 15.2 + 11.8 * t0, s * 11.2 * (1 - t0))) + lift
                b = Vector((x1, 15.2 + 11.8 * t0, s * 11.2 * (1 - t0))) + lift
                c = Vector((x1, 15.2 + 11.8 * t1, s * 11.2 * (1 - t1)))
                e2 = Vector((x0, 15.2 + 11.8 * t1, s * 11.2 * (1 - t1)))
                col = (SLATE, SLATE_DK, SLATE_LT)[rnd.randrange(3)]
                if k == 0 and rnd.random() < 0.3: col = LICHEN
                slab(B, a, b, c, e2, nrm, 0.7, col, mi)
        pipe(B, [(-16.4, 15.0, s * 11.5), (16.4, 15.0, s * 11.5)], [0.32, 0.32], 5, METAL_DK, mi)  # gutters
    mbox(B, -16.5, 26.4, -0.9, 16.5, 27.8, 0.9, SLATE_DK, mi)  # ridge
    for x in (-16.3, 16.3):  # barge boards
        for s in (-1, 1): pipe(B, [(x, 15.0, s * 11.4), (x, 27.2, 0)], [0.36, 0.36], 4, TIMBER, mi)
    mbox(B, 7, 14, 2, 11, 32, 6, BRICK, mi)  # chimney + courses + cap + pots
    for k in range(5): mbox(B, 6.95, 18 + k * 3, 1.95, 11.05, 18.4 + k * 3, 6.05, BRICK_DK, mi)
    mbox(B, 6.4, 32, 1.4, 11.6, 33, 6.6, STONE_DK, mi)
    mcyl(B, 8.0, 33, 4, 0.8, 0.65, 2.4, 8, BRICK_DK, mi); mcyl(B, 10.0, 33, 4, 0.8, 0.65, 1.9, 8, BRICK_DK, mi)
    def window(x0, x1, y0, y1, z, s, shutters=True):
        mbox(B, x0 - 0.5, y1, z, x1 + 0.5, y1 + 0.8, z + 0.6 * s, TIMBER, mi)
        mbox(B, x0 - 0.7, y0 - 0.7, z, x1 + 0.7, y0, z + 1.0 * s, STONE_LT, mi)
        mbox(B, x0 - 0.5, y0, z, x0, y1, z + 0.5 * s, TIMBER, mi); mbox(B, x1, y0, z, x1 + 0.5, y1, z + 0.5 * s, TIMBER, mi)
        xc = (x0 + x1) / 2
        mbox(B, xc - 0.18, y0, z + 0.2 * s, xc + 0.18, y1, z + 0.45 * s, TIMBER_DK, mi)
        mbox(B, x0, (y0 + y1) / 2 - 0.15, z + 0.2 * s, x1, (y0 + y1) / 2 + 0.15, z + 0.45 * s, TIMBER_DK, mi)
        if shutters:
            for sx, xa in ((-1, x0 - 0.6), (1, x1 + 0.6)):
                xb = xa + sx * 2.7
                mbox(B, min(xa, xb), y0, z + 0.05 * s, max(xa, xb), y1, z + 0.4 * s, SHUTTER, mi)
                for k in range(3): mbox(B, min(xa, xb), y0 + 0.8 + k * 2.1, z + 0.38 * s, max(xa, xb), y0 + 1.1 + k * 2.1, z + 0.5 * s, TIMBER_DK, mi)
        mbox(E, x0, y0, z + 0.02 * s, x1, y1, z + 0.12 * s, WARM, me)
    window(-8, -2, 5, 11, 9.0, 1); window(4, 10, 5, 11, 9.0, 1); window(-3, 1, 6, 10, -9.0, -1, shutters=False)
    mbox(B, 14, 1.5, -2.2, 14.35, 10.5, 2.2, TIMBER_DK, mi)  # side door, frame, step, porch, lamp
    for k in range(4): mbox(B, 14.3, 2.0, -2.0 + k * 1.1, 14.45, 10.0, -1.85 + k * 1.1, TIMBER, mi)
    mbox(B, 14, 10.5, -2.8, 14.6, 11.3, 2.8, TIMBER, mi)
    mbox(B, 14, -0.6, -3, 16.6, 1.5, 3, STONE, mi)
    slab(B, (14, 13.6, -3.6), (14, 13.6, 3.6), (17.8, 12.3, 3.6), (17.8, 12.3, -3.6), (0.33, 1, 0), 0.5, SLATE_DK, mi)
    for z in (-3.0, 3.0): pipe(B, [(14.1, 10.8, z), (16.6, 12.6, z)], [0.18, 0.18], 4, TIMBER_DK, mi)
    mbox(B, 14.2, 11.3, 3.0, 14.6, 11.6, 3.4, METAL_DK, mi)
    mbox(E, 14.5, 10.0, 2.9, 15.3, 11.3, 3.7, WARM, me)
    for x in (-12.0, -2.0):  # woodshed lean-to at the back + its log stack
        pipe(B, [(x, 0, -14.2), (x, 7.6, -14.2)], [0.3, 0.3], 4, TIMBER_DK, mi)
    slab(B, (-12.6, 10.2, -9.0), (-1.4, 10.2, -9.0), (-1.4, 7.4, -14.8), (-12.6, 7.4, -14.8), (0, 1, -0.48), 0.5, SLATE, mi)
    for row in range(3):
        for k in range(3 - row):
            mcyl(B, -11.4, 0.9 + row * 1.6, -10.4 - k * 1.7 - row * 0.85, 0.85, 0.85, 8.6, 7, WOOD if (k + row) % 2 else WOOD_LT, mi, axis="x")
    mcyl(B, 12.4, 1.5, 10.8, 1.6, 1.5, 3.6, 10, WOOD_DK, mi)  # rain barrel + hoops + downpipe
    for y in (2.2, 4.3): mcyl(B, 12.4, y, 10.8, 1.68, 1.66, 0.3, 10, METAL_DK, mi)
    pipe(B, [(13.9, 15.0, 9.6), (13.9, 5.6, 9.6), (12.9, 5.0, 10.4)], [0.25, 0.25, 0.25], 4, METAL_DK, mi)
    mbox(B, -13.2, 2.8, 10.0, -9.4, 3.2, 11.3, WOOD_LT, mi)  # bench
    for x in (-12.9, -9.7): mbox(B, x, 1.5, 10.2, x + 0.3, 2.8, 11.1, WOOD_DK, mi)


@pmodel("lib_lighthouse_cpw3", glow=True, lod=True)
def lighthouse(P):
    B, mi, E, me = P.B, P.mi, P.E, P.me
    seg = 10 if P.low else 18
    mcyl(B, 0, -7, 0, 13.8, 13.2, 8.5, 8, STONE_DK, mi); mcyl(B, 0, 1.5, 0, 12.2, 11.8, 1.8, 8, STONE, mi)
    def r_at(y): return 10.2 - 2.6 * (y - 3.3) / 81.0
    ys = [3.3 + k * 81.0 / 6 for k in range(7)]
    for k in range(6):
        y0, y1 = ys[k], ys[k + 1]
        mcyl(B, 0, y0, 0, r_at(y0), r_at(y1), y1 - y0, seg, WHITE if k % 2 == 0 else RED, mi, cap=False)
        if k > 0 and not P.low: mcyl(B, 0, y0 - 0.3, 0, r_at(y0) + 0.3, r_at(y0) + 0.3, 0.6, seg, STONE_LT, mi, cap=False)
    if not P.low:
        for k in range(5):  # windows spiralling up the stair
            a = 0.9 + k * 1.35; y = 14 + k * 14.5; r = r_at(y)
            mbox_c(B, math.cos(a) * (r + 0.05), y, math.sin(a) * (r + 0.05), 0.5, 3.4, 2.3, STONE_LT, mi, yaw=-a)
            mbox_c(B, math.cos(a) * (r + 0.2), y, math.sin(a) * (r + 0.2), 0.5, 2.5, 1.4, GLASS_DK, mi, yaw=-a)
        mbox(B, -3.2, 3.3, 9.0, 3.2, 10.4, 11.8, WHITE, mi)  # portico + door + pediment + steps
        mbox(B, -1.8, 3.5, 11.8, 1.8, 8.8, 11.95, TIMBER_DK, mi)
        triprism(B, (-3.8, 10.4, 9.0), (3.8, 10.4, 9.0), (0, 13.0, 9.0), (0, 0, 3.1), RED_DK, mi)
        for k in range(3): mbox(B, -2.6, 3.3 - (k + 1) * 0.9, 11.8 + k * 1.0, 2.6, 3.3 - k * 0.9, 12.8 + k * 1.0, STONE, mi)
    mcyl(B, 0, 84.3, 0, 12.2, 12.2, 1.6, seg, METAL_DK, mi)  # gallery deck + brackets + railing
    for k in range(8 if not P.low else 4):
        a = k / (8 if not P.low else 4) * math.tau
        pipe(B, [(math.cos(a) * 7.7, 79.5, math.sin(a) * 7.7), (math.cos(a) * 11.6, 84.3, math.sin(a) * 11.6)], [0.4, 0.4], 4, METAL_DK, mi)
    np_ = 8 if P.low else 18
    for k in range(np_):
        a = k / np_ * math.tau
        pipe(B, [(math.cos(a) * 11.7, 85.9, math.sin(a) * 11.7), (math.cos(a) * 11.7, 89.2, math.sin(a) * 11.7)], [0.14, 0.14], 3, METAL_DK, mi, cap=False)
    ring(B, (0, 89.2, 0), 11.7, 0.2, seg, 4, METAL_DK, mi)
    if not P.low: ring(B, (0, 87.6, 0), 11.7, 0.12, seg, 3, METAL_DK, mi)
    mcyl(B, 0, 85.9, 0, 6.8, 6.8, 2.5, seg, WHITE, mi)  # lantern: base wall, glass (lit), mullions, roof, cap, ball, rod
    mcyl(E, 0, 88.4, 0, 6.2, 6.2, 6.0, seg, WARM, me)
    for k in range(8):
        a = k / 8 * math.tau
        mbox_c(B, math.cos(a) * 6.3, 91.4, math.sin(a) * 6.3, 0.45, 6.0, 0.45, METAL_DK, mi, yaw=-a)
    mcyl(B, 0, 94.4, 0, 7.8, 7.6, 0.8, seg, METAL_DK, mi)
    mcyl(B, 0, 95.2, 0, 7.3, 0.9, 5.2, seg, VERDI, mi)
    msphere(B, 0, 101.0, 0, 1.2, VERDI, mi, sub=1)
    pipe(B, [(0, 101.5, 0), (0, 106.5, 0)], [0.16, 0.05], 4, METAL_DK, mi)


# ==== sea ========================================================================================================
def smooth01(e0, e1, x):
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3 - 2 * t)


def hull(B, mi, L, Wd, sh0, sh1, keel, col_top, col_bot, col_deck, wl=0.0, st=12, t0=0.0, t1=1.0, transom=0.78, rnd=None, rust=0.0, cut=None):
    """a lofted hull, stern (x = -L/2) to bow (+L/2); returns the sheer points per station (port, starboard)"""
    secs, sheer = [], []
    for i in range(st + 1):
        t = t0 + (t1 - t0) * i / st
        x = -L / 2 + L * t
        w = Wd / 2 * (transom + (1 - transom) * smooth01(0.0, 0.3, t))
        if t > 0.6: w *= max(0.03, math.cos((t - 0.6) / 0.4 * math.pi / 2)) ** 0.75
        w = max(w, 0.12)
        sy = sh0 + (sh1 - sh0) * t * t
        ky = keel * (1 - 0.8 * smooth01(0.72, 1.0, t)) * (1 - 0.25 * smooth01(0.08, 0.0, t))
        wly = wl
        pts = [(x, sy, -w), (x, wly + (sy - wly) * 0.25, -w * 0.99), (x, wly - (wly - ky) * 0.45, -w * 0.82),
               (x, ky + (wly - ky) * 0.08, -w * 0.32), (x, ky, 0), (x, ky + (wly - ky) * 0.08, w * 0.32),
               (x, wly - (wly - ky) * 0.45, w * 0.82), (x, wly + (sy - wly) * 0.25, w * 0.99), (x, sy, w)]
        if cut and ((cut == "end" and i == st) or (cut == "start" and i == 0)):  # a torn break: rim jittered
            pts = [(p[0] + rnd.uniform(-L * 0.025, L * 0.025), p[1] + rnd.uniform(-1, 1), p[2]) for p in pts]
        secs.append(pts); sheer.append((pts[0], pts[-1]))
    def cf(i, j, c):
        if j < 0: return col_top
        col = col_top if c.y > wl + 0.3 else col_bot
        if rust and rnd and rnd.random() < rust: col = RUSTC if col is col_top else RUST_LT
        return col
    loft(B, secs, cf, mi, closed=False, caps=(cut != "start", False))
    deck = [[s[0], s[-1]] for s in secs]
    loft(B, deck, lambda i, j, c: col_deck, mi, closed=False, caps=(False, False))
    return secs, sheer


@pmodel("lib_boat_cpw3", glow=True)
def boat(P):
    B, mi, E, me = P.B, P.mi, P.E, P.me
    rnd = random.Random(SEED + 201)
    secs, sheer = hull(B, mi, 36, 12, 3.0, 5.6, -5.0, HULL_W, ANTIF, WOOD_LT, wl=0.0, st=12)
    for s in (0, 1): pipe(B, [(p[s][0], p[s][1] - 0.6, p[s][2] * 1.03) for p in sheer], [0.32] * len(sheer), 4, METAL_DK, mi, cap=False)
    mbox(B, -9.5, 3.4, -4.3, 1.2, 10.6, 4.3, HULL_W, mi)  # wheelhouse + roof + windows + door
    mbox(B, -10.6, 10.6, -4.9, 2.4, 11.3, 4.9, hx("#3A5A78"), mi)
    for k in range(3):
        z0 = -3.4 + k * 2.3
        mbox(E, 1.2, 7.0, z0, 1.32, 9.7, z0 + 2.0, WARM, me)
    for s in (-1, 1):
        for k in range(2): mbox(E, -7.6 + k * 4.2, 7.0, s * 4.3, -4.4 + k * 4.2, 9.6, s * 4.42, WARM, me)
    mbox(B, -9.62, 3.8, -1.3, -9.5, 9.4, 1.3, METAL_DK, mi)
    ring(B, (-9.9, 7.2, 2.6), 1.25, 0.32, 10, 4, ORANGE, mi, axis="x", colf=lambda i, k: WHITE if (i // 3) % 2 else ORANGE)
    pipe(B, [(-3, 11.3, 0), (-3, 18.5, 0)], [0.25, 0.18], 5, METAL_LT, mi)  # mast, radar bar, light
    mbox(B, -5.2, 15.2, -0.4, -0.8, 15.7, 0.4, METAL_DK, mi)
    mbox(E, -3.3, 18.5, -0.3, -2.7, 19.2, 0.3, hx("#FFF4D0"), me)
    for i in range(7, 12):  # bow rail
        for s in (0, 1):
            p = sheer[i][s]
            pipe(B, [p, (p[0], p[1] + 2.0, p[2] * 0.95)], [0.1, 0.1], 3, METAL_LT, mi, cap=False)
    for s in (0, 1): pipe(B, [(sheer[i][s][0], sheer[i][s][1] + 2.0, sheer[i][s][2] * 0.95) for i in range(7, 13)], [0.12] * 6, 3, METAL_LT, mi, cap=False)
    for s in (-1, 1):  # fenders
        for k in range(3):
            x = -8 + k * 7
            mcyl(B, x, 0.8, s * 6.35, 0.6, 0.6, 2.2, 6, hx("#3A5A78") if k % 2 else WHITE, mi)
    mbox(B, -13.5, 3.0, -2.5, -11.5, 4.4, 2.5, METAL_DK, mi)  # engine hatch


@pmodel("lib_lifeboat_cpw3")
def lifeboat(P):
    B, mi = P.B, P.mi
    secs, sheer = hull(B, mi, 28, 9, 2.2, 3.4, -3.4, ORANGE, ANTIF, ORANGE, wl=0.0, st=10, transom=0.6)
    for s in (0, 1): pipe(B, [(p[s][0], p[s][1] - 0.4, p[s][2] * 1.04) for p in sheer], [0.3] * len(sheer), 4, WHITE, mi, cap=False)
    cs = []  # canopy: half-ellipse sections over the sheer
    for i in range(1, 10):
        (xa, ya, za), (xb, yb, zb) = sheer[i]
        w = abs(zb) * 0.96
        hgt = 3.3 * math.sin(min(1.0, (i - 0.5) / 9) * math.pi) ** 0.5 + 0.2
        cs.append([(xa, ya + math.sin(k / 8 * math.pi) * hgt, -math.cos(k / 8 * math.pi) * w) for k in range(9)])
    loft(B, cs, lambda i, j, c: hx("#EDEBE4") if c.y < 4.6 or (i + j) % 3 else hx("#D2D0C8"), mi, closed=False, caps=(True, True))
    for x in (-6.0, 4.0): mbox(B, x - 1.6, 5.4, -1.4, x + 1.6, 6.0, 1.4, ORANGE, mi)
    for s in (-1, 1):
        for k in range(6): mbox(B, -8 + k * 3.2, 3.9, s * 3.95 - 0.15, -6.6 + k * 3.2, 4.8, s * 3.95 + 0.15, GLASS_DK, mi)
    msphere(B, -10.5, 5.2, 0, 1.4, hx("#EDEBE4"), mi, sub=1, sq=0.7)


def container(P, open_door=False):
    B, mi = P.B, P.mi
    rnd = random.Random(SEED + (302 if open_door else 301))
    n = 19
    for s in (-1, 1):  # corrugated long sides
        for i in range(n):
            xa = -11.4 + 22.8 * i / n; xb = -11.4 + 22.8 * (i + 1) / n
            inset = 0.32 if i % 2 else 0.0
            if open_door and s > 0 and i in (6, 7, 8): inset += 0.9
            col = (NEU, NEU_DK, NEU_LT)[rnd.randrange(3)] if rnd.random() < 0.35 else NEU
            z1 = s * (5.0 - inset); z0 = s * (4.7 - inset)
            if rnd.random() < 0.22:
                mbox(B, xa, 0.7, min(z0, z1), xb, 4.2, max(z0, z1), NEU_RU, mi); mbox(B, xa, 4.2, min(z0, z1), xb, 10.3, max(z0, z1), col, mi)
            else: mbox(B, xa, 0.7, min(z0, z1), xb, 10.3, max(z0, z1), col, mi)
    mbox(B, -11.6, 10.3, -4.8, 11.6, 10.6, 4.8, NEU, mi)
    for k in range(6): mbox(B, -10 + k * 4, 10.6, -4.6, -9.2 + k * 4, 10.85, 4.6, NEU_DK, mi)
    mbox(B, -12.0, 0.7, -4.6, -11.6, 10.3, 4.6, NEU, mi)
    for k in range(5): mbox(B, -12.25, 1.5 + k * 1.9, -4.4, -12.0, 2.2 + k * 1.9, 4.4, NEU_DK, mi)
    def leaf(z0, z1):
        mbox(B, 11.6, 0.7, z0, 12.0, 10.3, z1, NEU, mi)
        for zz in (z0 + (z1 - z0) * 0.25, z0 + (z1 - z0) * 0.75):
            pipe(B, [(12.18, 0.9, zz), (12.18, 10.1, zz)], [0.12, 0.12], 4, METAL_DK, mi)
            mbox(B, 12.1, 4.6, zz - 0.15, 12.5, 5.2, zz + 0.6, METAL_DK, mi)
    leaf(-4.6, -0.05)
    if open_door:
        mbox(B, 11.2, 0.7, 0.0, 11.4, 10.3, 4.6, hx("#2E2E30"), mi)  # the dark inside
        mbox(B, 12.0, 0.7, 4.6, 16.4, 10.3, 5.0, NEU, mi)  # the open leaf, swung back past its hinge
        for zz in (13.1, 15.3): pipe(B, [(zz, 0.9, 5.15), (zz, 10.1, 5.15)], [0.12, 0.12], 4, METAL_DK, mi)
    else:
        leaf(0.05, 4.6)
    for x in (-12, 12):  # frame + corner castings
        for z in (-5, 5):
            mbox(B, x - 0.45, 0, z - 0.45, x + 0.45, 11, z + 0.45, NEU_DK, mi)
            for y in (0, 10.1): mbox(B, x - 0.55, y, z - 0.55, x + 0.55, y + 0.9, z + 0.55, METAL_DK, mi)
    for z in (-5, 5):
        mbox(B, -12, 0, z - 0.35, 12, 0.75, z + 0.35, NEU_DK, mi); mbox(B, -12, 10.3, z - 0.35, 12, 11, z + 0.35, NEU_DK, mi)


@pmodel("lib_container_a_cpw3")
def container_a(P): container(P, False)
@pmodel("lib_container_b_cpw3")
def container_b(P): container(P, True)


def ship(P, L, Wd, sh0, sh1, keel, part, cols, house=True):
    B, mi, E, me = P.B, P.mi, P.E, P.me
    rnd = random.Random(SEED + {"full": 401, "stern": 402, "bow": 403}[part])
    top, bot, deck = cols
    t0, t1, cut = {"full": (0.0, 1.0, None), "stern": (0.0, 0.55, "end"), "bow": (0.55, 1.0, "start")}[part]
    st = (8 if P.low else 16) if part == "full" else (5 if P.low else 9)
    xs = -L / 2 + L * (t0 + t1) / 2  # recentre the piece
    secs, sheer = hull(B, mi, L, Wd, sh0, sh1, keel, top, bot, deck, wl=0.0, st=st, t0=t0, t1=t1, transom=0.82, rnd=rnd, rust=0.12, cut=cut)
    # (the loft wrote world x; shift every vertex of this builder at the end)
    def X(x): return x
    if cut:  # the break: torn plating (shards) + exposed frames
        s = secs[-1] if cut == "end" else secs[0]
        cx = sum(p[0] for p in s) / len(s)
        for k in range(len(s) - 1):
            a, b = Vector(s[k]), Vector(s[k + 1])
            tip = (a + b) * 0.5 + Vector((rnd.uniform(-1, 1) * L * 0.02 + (L * 0.03 if cut == "end" else -L * 0.03), rnd.uniform(-2, 2), 0))
            triprism(B, tuple(a), tuple(b), tuple(tip), (0, 0.4, 0), RUSTC if k % 2 else top, mi)
        if not P.low:
            for k in range(4):
                fx = cx + (-1 if cut == "end" else 1) * (k * L * 0.012 + 1.5)
                j = 2 + k % 5
                pipe(B, [(fx, s[0][1] - 1, s[0][2] * 0.95), (fx, s[2][1], s[2][2] * 0.95), (fx, s[4][1] + 1, 0), (fx, s[6][1], s[6][2] * 0.95), (fx, s[8][1] - 1, s[8][2] * 0.95)], [0.6] * 5, 4, RUSTC, mi, cap=False)
    sx = sheer[len(sheer) // 2][0][0]
    dy = lambda x: sh0 + (sh1 - sh0) * ((x + L / 2) / L) ** 2
    if house and part in ("full", "stern"):  # tiered deckhouse aft, funnel, masts
        hx0 = -L / 2 + L * 0.06
        ysd = dy(hx0)
        w = Wd * 0.36
        for k, (a, b, ww) in enumerate(((0, 12, w), (12, 22, w * 0.9), (22, 31, w * 0.8))):
            mbox(B, hx0 + k * 1.5, ysd + a, -ww, hx0 + L * 0.13 - k * 1.5, ysd + b, ww, WHITE if part == "full" else hx("#8A8478"), mi)
            if not P.low:
                for row in range(2):
                    yy = ysd + a + 3 + row * 4.2
                    if yy + 2 < ysd + b:
                        for s2 in (-1, 1): mbox(E, hx0 + k * 1.5 + 2, yy, s2 * ww - 0.1, hx0 + L * 0.13 - k * 1.5 - 2, yy + 1.6, s2 * ww + 0.1, WARM_LO, me)
                        mbox(E, hx0 + L * 0.13 - k * 1.5 - 0.05, yy, -ww + 2, hx0 + L * 0.13 - k * 1.5 + 0.15, yy + 1.6, ww - 2, WARM_LO, me)
        mbox(B, hx0 + L * 0.09, ysd + 29.5, -Wd * 0.47, hx0 + L * 0.12, ysd + 31, Wd * 0.47, WHITE, mi)  # bridge wings
        mcyl(B, hx0 - 1.0, ysd + 12, 0, Wd * 0.13, Wd * 0.12, 24, 6 if P.low else 10, BLACK, mi)
        mcyl(B, hx0 - 1.0, ysd + 28, 0, Wd * 0.132, Wd * 0.132, 3.4, 6 if P.low else 10, RED, mi, cap=False)
        pipe(B, [(hx0 + L * 0.08, ysd + 31, 0), (hx0 + L * 0.08, ysd + 44, 0)], [0.5, 0.3], 5, METAL_LT, mi)
        mbox(B, hx0 + L * 0.08 - 3, ysd + 40, -0.3, hx0 + L * 0.08 + 3, ysd + 40.6, 0.3, METAL_LT, mi)
        mbox(E, hx0 + L * 0.13 - 3.2, ysd + 30.2, -1.0, hx0 + L * 0.13 - 1.4, ysd + 31.4, 1.0, REDL, me)
    if not P.low:  # deck pipe runs, catwalk, cranes
        xa = max(-L / 2 + L * 0.22, -L / 2 + L * t0 + 4); xb = min(L / 2 - L * 0.12, -L / 2 + L * t1 - 4)
        if xb > xa:
            for z in (-Wd * 0.12, 0, Wd * 0.12):
                pipe(B, [(xa, dy(xa) + 1.4, z), (xb, dy(xb) + 1.4, z)], [0.8, 0.8], 6, hx("#6A6A62"), mi)
            n = int((xb - xa) / 9)
            for k in range(n + 1):
                x = xa + (xb - xa) * k / max(1, n)
                pipe(B, [(x, dy(x), Wd * 0.05), (x, dy(x) + 3.4, Wd * 0.05)], [0.25, 0.25], 3, METAL_DK, mi, cap=False)
            mbox(B, xa, dy(xa) + 3.4, Wd * 0.03, xb, dy(xb) + 3.8, Wd * 0.08, METAL_DK, mi)
            xm = (xa + xb) / 2
            for s2 in (-1, 1):
                pipe(B, [(xm, dy(xm), s2 * Wd * 0.3), (xm, dy(xm) + 14, s2 * Wd * 0.3)], [0.9, 0.7], 6, YELLOW, mi)
                pipe(B, [(xm, dy(xm) + 13, s2 * Wd * 0.3), (xm + 14, dy(xm) + 8, s2 * Wd * 0.3)], [0.5, 0.4], 5, YELLOW, mi)
    if part in ("full", "bow"):  # forecastle + foremast
        xf = L / 2 - L * 0.1
        mbox(B, xf - L * 0.04, dy(xf) - 0.5, -Wd * 0.18, xf + L * 0.03, dy(xf) + 3, Wd * 0.18, top, mi)
        pipe(B, [(xf, dy(xf) + 3, 0), (xf, dy(xf) + 22, 0)], [0.6, 0.35], 5, METAL_LT, mi)
        mbox(E, xf - 0.6, dy(xf) + 22, -0.6, xf + 0.6, dy(xf) + 23.2, 0.6, WARM, me)
    if part == "full" and not P.low:  # a breach low on the starboard side
        for k in range(5):
            x = -L * 0.05 + rnd.uniform(-L * 0.04, L * 0.04)
            mbox(B, x - 4, rnd.uniform(-6, 2), Wd / 2 - 0.2, x + 4, rnd.uniform(3, 8), Wd / 2 + 0.25, BLACK, mi)
    for bb in (B, E):  # recentre the piece on x
        for v in bb.bm.verts: v.co.x -= xs


@pmodel("lib_tanker_cpw3", glow=True, lod=True)
def tanker(P): ship(P, 240, 50, 22, 28, -20, "full", (HULL_BLK, ANTIF, hx("#6A4A38")))
@pmodel("lib_wreck_stern_cpw3", glow=True, lod=True)
def wreck_stern(P): ship(P, 330, 40, 14, 18, -12, "stern", (hx("#5A2E22"), hx("#3A2A24"), hx("#6A6058")))
@pmodel("lib_wreck_bow_cpw3", lod=True)
def wreck_bow(P): ship(P, 330, 40, 14, 18, -12, "bow", (hx("#5A2E22"), hx("#3A2A24"), hx("#6A6058")), house=False)


@pmodel("lib_sub_cpw3", glow=True, lod=True)
def sub(P):
    B, mi, E, me = P.B, P.mi, P.E, P.me
    rnd = random.Random(SEED + 501)
    st, sg = (8, 8) if P.low else (16, 14)
    def r_at(t):
        if t > 0.8: return max(0.4, 10 * math.sqrt(max(0.0, 1 - ((t - 0.8) / 0.2) ** 2)))
        if t < 0.45: return 2.6 + 7.4 * math.sin(t / 0.45 * math.pi / 2)
        return 10.0
    secs = []
    for i in range(st + 1):
        t = i / st; x = -45 + 90 * t; r = r_at(t)
        secs.append([(x, math.sin(k / sg * math.tau) * r, math.cos(k / sg * math.tau) * r) for k in range(sg)])
    loft(B, secs, lambda i, j, c: VIOLET if i == st // 2 - 2 else (hx("#4E5458") if i % 2 else hx("#5A6064")), mi, closed=True, caps=(True, True))
    msphere(B, 41.5, 1.0, 0, 4.4, GLASS_DK, mi, sub=1)
    sail = [(-2, 0), (2, -2.8), (8, -3.2), (14, -2.6), (18, -1.2), (19.5, 0), (18, 1.2), (14, 2.6), (8, 3.2), (2, 2.8)]
    extrude_xz(B, sail, 7.5, 20.5, hx("#4A5054"), mi)
    mbox(B, 4, 15.0, -9.5, 9.5, 15.6, 9.5, hx("#40464A"), mi)  # sail planes
    if not P.low:
        for s in (-1, 1):
            for k in range(3): mbox(E, 6 + k * 3.6, 17.3, s * 3.15 - 0.1, 7.6 + k * 3.6, 18.4, s * 3.15 + 0.1, WARM_LO, me)
        mcyl(B, 19.0, 17.5, 0, 1.5, 1.5, 2.2, 8, METAL_DK, mi, axis="x"); mcyl(B, 21.1, 17.5, 0, 1.2, 1.2, 0.2, 8, GLASS_DK, mi, axis="x")
    for (dy, dz) in ((1, 0), (-1, 0), (0, 1), (0, -1)):  # cruciform fins
        a = Vector((-42.5, 0, 0)); b = Vector((-33, 0, 0)); c = Vector((-43.5, dy * 8.6, dz * 8.6))
        triprism(B, tuple(a), tuple(b), tuple(c), (0, 0.5 * abs(dz), 0.5 * abs(dy)), hx("#40464A"), mi)
    ring(B, (-45.5, 0, 0), 4.6, 0.7, 10 if P.low else 16, 4, METAL_DK, mi, axis="x")
    for k in range(4):  # prop blades
        a = k / 4 * math.tau + 0.4
        u = Vector((0, math.cos(a), math.sin(a))); w = Vector((0.6, -math.sin(a) * 0.5, math.cos(a) * 0.5))
        p0, p1 = Vector((-45.5, 0, 0)) + u * 0.6, Vector((-45.5, 0, 0)) + u * 4.0
        slab(B, tuple(p0 - w), tuple(p1 - w * 1.4), tuple(p1 + w * 1.4), tuple(p0 + w), (1, 0, 0), 0.25, METAL_LT, mi)
    if not P.low:  # the torn breach + bent plates, portholes (faint, lit)
        for k in range(4):
            x = -6 + rnd.uniform(-5, 5); a = rnd.uniform(0.2, 0.9)
            p = Vector((x, math.sin(a) * 10.15, math.cos(a) * 10.15))
            mbox_c(B, p.x, p.y, p.z, rnd.uniform(3, 6), rnd.uniform(2, 4), 0.3, BLACK, mi, yaw=0.0)
        for k in range(3):
            x = -8 + k * 3.5; a = 0.55 + k * 0.2
            base = Vector((x, math.sin(a) * 10, math.cos(a) * 10))
            triprism(B, tuple(base), tuple(base + Vector((3, 0.5, 0))), tuple(base + Vector((1.5, 2.5, 3.5))), (0, 0.3, 0), METAL, mi)
        for s in (-1, 1):
            for k in range(5):
                x = -26 + k * 11
                mcyl(E, x, 2.0, s * (r_at((x + 45) / 90) + 0.02), 1.1, 1.1, 0.3, 8, WARM_LO, me, axis="z")


# ==== the hunters' kit ===========================================================================================
@pmodel("lib_crawler_cpw3", glow=True, lod=True)
def crawler(P):
    B, mi, E, me = P.B, P.mi, P.E, P.me
    low = P.low
    prof = [(-13, 0), (13, 0)] + [(13 + 3 * math.cos(-math.pi / 2 + k / 6 * math.pi), 3 + 3 * math.sin(-math.pi / 2 + k / 6 * math.pi)) for k in range(1, 6)] + [(13, 6), (-13, 6)] + [(-13 + 3 * math.cos(math.pi / 2 + k / 6 * math.pi), 3 + 3 * math.sin(math.pi / 2 + k / 6 * math.pi)) for k in range(1, 6)]
    for s in (-1, 1):
        z0, z1 = sorted((s * 6.0, s * 12.0))
        extrude_xy(B, prof, z0, z1, hx("#26282A"), mi)
        if not low:
            for k in range(12):
                x = -12 + k * 2.2
                mbox(B, x, 5.95, z0 - 0.15, x + 0.7, 6.45, z1 + 0.15, hx("#1C1D1F"), mi); mbox(B, x, -0.45, z0 - 0.15, x + 0.7, 0.05, z1 + 0.15, hx("#1C1D1F"), mi)
        zo = s * 12.0
        for k in range(5):
            x = -10 + k * 5
            mcyl(B, x, 2.6, zo, 2.2, 2.2, 0.6 * s, 6 if low else 10, METAL_DK, mi, axis="z")
            if not low: mcyl(B, x, 2.6, zo + 0.6 * s, 0.8, 0.8, 0.3 * s, 6, METAL_LT, mi, axis="z")
        mcyl(B, 13, 3, zo, 2.9, 2.9, 0.7 * s, 10, METAL, mi, axis="z"); mcyl(B, -13, 3, zo, 2.6, 2.6, 0.7 * s, 10, METAL, mi, axis="z")
        mbox(B, -15.2, 6.4, min(s * 5.6, s * 12.6), 15.2, 7.0, max(s * 5.6, s * 12.6), hx("#7E7A72"), mi)  # track guards
        mbox(B, -15.6, 3.0, min(s * 6, s * 12.4), -15.2, 6.4, max(s * 6, s * 12.4), BLACK, mi)  # mud flap
    HULL = hx("#9C9890")
    hexa(B, [(-14, 5, -6), (14, 5, -6), (14, 5, 6), (-14, 5, 6), (-13, 14, -7), (11, 14, -7), (11, 14, 7), (-13, 14, 7)], HULL, mi)
    for s in (-1, 1): mbox(B, -13.6, 9, min(s * 6.75, s * 7.05), 12.4, 10.6, max(s * 6.75, s * 7.05), VIOLET, mi)
    CAB = hx("#8E8A84")
    hexa(B, [(3, 14, -6), (12.5, 14, -6), (12.5, 14, 6), (3, 14, 6), (3, 21.5, -5.6), (10.5, 21.5, -5.6), (10.5, 21.5, 5.6), (3, 21.5, 5.6)], CAB, mi)
    def xs_(y): return 12.5 - (y - 14) / 7.5 * 2.0
    slab(E, (xs_(16) + 0.08, 16, -4.8), (xs_(16) + 0.08, 16, 4.8), (xs_(20.8) + 0.08, 20.8, 4.8), (xs_(20.8) + 0.08, 20.8, -4.8), (1, 0.27, 0), 0.08, CYAN, me)
    for s in (-1, 1): mbox(E, 5, 16.5, s * 5.82 - 0.08, 9.6, 20.4, s * 5.82 + 0.08, CYAN, me)
    mbox(B, 2.6, 21.5, -6.1, 11.0, 22.2, 6.1, hx("#6E6A64"), mi)
    for z in (-3.0, 3.0): mbox(E, 9.4, 22.2, z - 0.8, 10.6, 22.9, z + 0.8, AMBER, me)
    mcyl(B, -8, 14, 0, 4, 3.6, 2.5, 8 if low else 12, METAL_DK, mi)  # crane: turret, boom, piston, cable, hook, lamp
    pipe(B, [(-8, 16, 0), (-17, 28, 2), (-26, 40, 4)], [1.7, 1.45, 1.2], 6, hx("#B48C34"), mi)
    if not low: pipe(B, [(-5.5, 15.2, 1.8), (-15, 27.0, 3.6)], [0.55, 0.45], 5, METAL_LT, mi)
    mbox_c(B, -26.5, 40.5, 4, 2.4, 2.0, 2.0, hx("#B48C34"), mi)
    pipe(B, [(-27.5, 39.5, 4.2), (-31.5, 24.5, 5.6)], [0.14, 0.14], 3, BLACK, mi)
    mbox_c(B, -31.6, 23.6, 5.6, 1.6, 1.8, 1.2, YELLOW, mi)
    if not low: pipe(B, [(-31.6, 22.6, 5.6), (-31.6, 21.4, 5.6), (-30.6, 20.8, 5.6), (-29.8, 21.6, 5.6)], [0.25] * 4, 4, METAL_DK, mi, cap=False)
    mbox_c(B, -25.0, 42.2, 4, 1.6, 1.2, 1.8, METAL_DK, mi)
    mbox(E, -24.4, 41.4, 3.3, -23.9, 42.6, 4.7, WARM, me)
    pipe(B, [(-12, 14, -5), (-12, 22.5, -5)], [0.6, 0.55], 6, METAL_DK, mi)  # stack + cap
    mbox_c(B, -12, 22.9, -5, 1.6, 0.3, 1.6, METAL_DK, mi)
    if not low:
        for s in (-1, 1):  # deck rails, ladder, boxes
            pts = [(-12.5, 15.8, s * 6.6), (2.0, 15.8, s * 6.6)]
            pipe(B, pts, [0.14, 0.14], 3, YELLOW, mi, cap=False)
            for x in (-12.5, -5.0, 2.0): pipe(B, [(x, 14, s * 6.6), (x, 15.8, s * 6.6)], [0.12, 0.12], 3, YELLOW, mi, cap=False)
        for z in (-1.4, 1.4): pipe(B, [(-14.6, 1.5, z), (-14.6, 14.5, z)], [0.15, 0.15], 3, METAL_LT, mi, cap=False)
        for k in range(6): pipe(B, [(-14.6, 2.5 + k * 2, -1.4), (-14.6, 2.5 + k * 2, 1.4)], [0.1, 0.1], 3, METAL_LT, mi, cap=False)
        mbox(B, -3, 14, 2.5, 1.5, 16.2, 6.0, hx("#5A5E50"), mi); mbox(B, -3.4, 14, -6.0, -0.6, 17.0, -3.4, hx("#7A3020"), mi)


@pmodel("lib_dometent_a_cpw3")
def dometent_a(P): dometent(P, FAB_O, FAB_O2)
@pmodel("lib_dometent_b_cpw3")
def dometent_b(P): dometent(P, FAB_W, FAB_W2)


def dometent(P, c1, c2):
    B, mi = P.B, P.mi
    rnd = random.Random(SEED + 601)
    ret = bmesh.ops.create_icosphere(B.bm, subdivisions=2, radius=1.0)
    vs = ret["verts"]
    for v in vs:
        p = v.co  # Blender coords: z up
        v.co = Vector((p.x, p.y, max(0.0, p.z) * 0.85))
    fs = list({f for v in vs for f in v.link_faces})
    kill = [f for f in fs if max(v.co.z for v in f.verts) < 1e-4]
    bmesh.ops.delete(B.bm, geom=kill, context="FACES_ONLY")
    fs = [f for f in fs if f.is_valid]
    for i, f in enumerate(fs): B.tag([f], c1 if (i * 7) % 3 else c2, mi); f.smooth = False
    for phi in (0.0, math.pi / 3, 2 * math.pi / 3):
        pts = [(math.cos(t) * math.cos(phi) * 1.01, math.sin(t) * 0.86, math.cos(t) * math.sin(phi) * 1.01) for t in [k / 10 * math.pi for k in range(11)]]
        pipe(B, pts, [0.022] * 11, 3, hx("#3A3A3E"), mi, cap=False)
    secs = [[(math.cos(k / 6 * math.pi) * 0.42, math.sin(k / 6 * math.pi) * 0.5, z) for k in range(7)] for z in (0.7, 1.0, 1.25)]
    loft(B, secs, lambda i, j, c: c1 if j % 2 else c2, mi, closed=False, caps=(False, False))
    poly = [(math.cos(k / 6 * math.pi) * 0.42, math.sin(k / 6 * math.pi) * 0.5, 1.25) for k in range(7)]
    v = [B.bm.verts.new(M(*p)) for p in poly]
    f = B.bm.faces.new(v); B.tag([f], hx("#2A2A2E"), mi)
    for k in range(9):  # snow skirt
        a = k / 9 * math.tau + 0.2
        if abs(math.sin(a) - 1) < 0.25 and math.cos(a) > -0.1: continue
        c = M(math.cos(a) * 1.0, -0.05, math.sin(a) * 1.0)
        B.blob((c.x, c.y, c.z), (0.32, 0.32, 0.14), 1, 1.0, SNOW_D, mi, rnd=rnd, amp=0.3, smooth=False)
    for k in range(4):  # guy lines + stakes
        a = k / 4 * math.tau + math.pi / 4
        pipe(B, [(math.cos(a) * 0.72, 0.56, math.sin(a) * 0.72), (math.cos(a) * 1.65, 0.02, math.sin(a) * 1.65)], [0.012, 0.012], 3, hx("#C8C8C0"), mi, cap=False)
        mbox_c(B, math.cos(a) * 1.66, 0.04, math.sin(a) * 1.66, 0.06, 0.12, 0.06, METAL_DK, mi)


@pmodel("lib_sled_cpw3")
def sled(P):
    B, mi = P.B, P.mi
    rnd = random.Random(SEED + 611)
    for s in (-1, 1):
        z = s * 2.6
        pipe(B, [(-8.4, 0.3, z), (5.6, 0.3, z), (7.4, 0.8, z), (8.5, 2.0, z), (8.6, 3.2, z)], [0.25] * 5, 4, METAL_LT, mi)
        for k in range(5):
            x = -7 + k * 3.2
            pipe(B, [(x, 0.4, z), (x, 1.5, z * 0.92)], [0.15, 0.15], 3, METAL_DK, mi, cap=False)
        pipe(B, [(-8, 2.4, z * 0.95), (6.5, 2.4, z * 0.95)], [0.14, 0.14], 3, METAL_DK, mi, cap=False)
    for k in range(10): mbox(B, -7.6 + k * 1.5, 1.5, -2.5, -6.5 + k * 1.5, 1.8, 2.5, WOOD if k % 2 else WOOD_LT, mi)
    c = M(-0.6, 1.8, 0)
    B.blob((c.x, c.y, c.z), (5.2, 2.1, 1.7), 1, 1.0, hx("#4C5A3C"), mi, rnd=rnd, amp=0.15, smooth=False)
    for x in (-4, -0.5, 3): mbox(B, x - 0.25, 1.7, -2.35, x + 0.25, 4.1, 2.35, hx("#2E2E2A"), mi)
    for s in (-1, 1): pipe(B, [(-8.2, 0.4, s * 2.3), (-8.6, 5.0, s * 2.2)], [0.16, 0.16], 4, METAL_DK, mi)
    pipe(B, [(-8.6, 5.0, -2.4), (-8.6, 5.0, 2.4)], [0.2, 0.2], 5, BLACK, mi)


def crate(P, metal=False):
    B, mi = P.B, P.mi
    rnd = random.Random(SEED + (622 if metal else 621))
    if not metal:
        mbox(B, -0.94, 0.02, -0.94, 0.94, 1.94, 0.94, hx("#3A2C1E"), mi)
        for side in range(4):
            for k in range(4):
                y0 = 0.04 + k * 0.48; y1 = y0 + 0.44
                col = (WOOD, WOOD_LT, hx("#9A7A56"))[rnd.randrange(3)]
                if side == 0: mbox(B, -0.94, y0, 0.94, 0.94, y1, 1.0, col, mi)
                elif side == 1: mbox(B, -0.94, y0, -1.0, 0.94, y1, -0.94, col, mi)
                elif side == 2: mbox(B, 0.94, y0, -0.94, 1.0, y1, 0.94, col, mi)
                else: mbox(B, -1.0, y0, -0.94, -0.94, y1, 0.94, col, mi)
        for k in range(4): mbox(B, -0.94 + k * 0.48, 1.94, -0.94, -0.5 + k * 0.48, 2.0, 0.94, (WOOD, WOOD_LT)[k % 2], mi)
        for (x, z) in ((-1, -1), (-1, 1), (1, -1), (1, 1)):
            mbox(B, x - 0.08 if x > 0 else x, 0, z - 0.08 if z > 0 else z, x if x > 0 else x + 0.08, 2.0, z if z > 0 else z + 0.08, WOOD_DK, mi)
            for y in (0.0, 1.86): mbox(B, x - 0.12 if x > 0 else x - 0.02, y, z - 0.12 if z > 0 else z - 0.02, x + 0.02 if x > 0 else x + 0.12, y + 0.16, z + 0.02 if z > 0 else z + 0.12, METAL_DK, mi)
        slab(B, (-0.9, 0.1, 1.0), (-0.7, 0.1, 1.0), (0.9, 1.9, 1.0), (0.7, 1.9, 1.0), (0, 0, 1), 0.06, WOOD_DK, mi)
        slab(B, (1.0, 0.1, -0.9), (1.0, 0.1, -0.7), (1.0, 1.9, 0.9), (1.0, 1.9, 0.7), (1, 0, 0), 0.06, WOOD_DK, mi)
        mbox(B, -0.6, 1.1, 1.06, 0.6, 1.4, 1.1, VIOLET, mi)
    else:
        G = hx("#56624E")
        mbox(B, -1, 0, -0.9, 1, 1.7, 0.9, G, mi)
        mbox(B, -1.04, 1.7, -0.94, 1.04, 1.95, 0.94, hx("#4A5644"), mi)
        for y in (0.3, 0.85, 1.4): mbox(B, -1.03, y, -0.93, 1.03, y + 0.12, 0.93, hx("#48523F"), mi)
        for x in (-0.55, 0.55):
            mbox(B, x - 0.12, 1.45, 0.9, x + 0.12, 1.8, 0.98, METAL_LT, mi)
        for s in (-1, 1): mbox(B, s * 1.0, 0.95, -0.35, s * 1.08, 1.1, 0.35, METAL_DK, mi)
        mbox(B, -0.7, 0.45, 0.9, 0.2, 0.7, 0.93, YELLOW, mi)
        for (x, z) in ((-1, -0.9), (-1, 0.9), (1, -0.9), (1, 0.9)):
            mbox_c(B, x, 0.1, z, 0.2, 0.2, 0.2, METAL_DK, mi); mbox_c(B, x, 1.85, z, 0.2, 0.2, 0.2, METAL_DK, mi)


@pmodel("lib_crate_a_cpw3")
def crate_a(P): crate(P, False)
@pmodel("lib_crate_b_cpw3")
def crate_b(P): crate(P, True)


@pmodel("lib_generator_cpw3", glow=True)
def generator(P):
    B, mi, E, me = P.B, P.mi, P.E, P.me
    BODY = hx("#9C8C34")
    for s in (-1, 1): mbox(B, -9.6, 0, min(s * 4.4, s * 5.8), 9.6, 1.0, max(s * 4.4, s * 5.8), METAL_DK, mi)
    mbox(B, -8.6, 1.0, -5.4, 8.6, 10.4, 5.4, BODY, mi)
    mbox(B, -8.8, 10.4, -5.6, 8.8, 10.9, 5.6, hx("#84762C"), mi)
    for s in (-1, 1):
        for k in range(6):
            y = 3.0 + k * 0.95
            mbox(B, -7.2, y, s * 5.4, -1.2, y + 0.42, s * 5.4 + s * 0.22, METAL_DK, mi)
        for k in range(8):  # hazard band along the foot
            mbox(B, -8.6 + k * 2.15, 1.0, s * 5.4, -7.6 + k * 2.15, 1.8, s * 5.4 + s * 0.06, BLACK if k % 2 else YELLOW, mi)
    for k in range(7): mbox(B, 8.6, 2.2 + k * 1.1, -4.4, 8.85, 2.65 + k * 1.1, 4.4, METAL_DK, mi)
    mcyl(B, 8.85, 6.0, 0, 3.2, 3.2, 0.3, 12, BLACK, mi, axis="x")
    mbox(B, 1.8, 3.0, 5.4, 7.8, 9.6, 6.1, METAL_DK, mi)
    mbox(E, 2.4, 8.1, 6.1, 7.2, 9.1, 6.24, GREEN_G, me)
    for k in range(3): mbox(E, 2.8 + k * 1.6, 6.0, 6.1, 3.5 + k * 1.6, 6.7, 6.22, AMBER if k != 1 else REDL, me)
    mcyl(B, -5, 10.9, 0, 2.0, 2.0, 10, 10, METAL, mi, axis="x")
    mcyl(B, 2.5, 12.6, 0, 0.6, 0.6, 0.6, 6, METAL_DK, mi)
    pipe(B, [(-6.5, 10.9, -3.6), (-6.5, 15.5, -3.6), (-7.3, 16.4, -3.6)], [0.5, 0.5, 0.45], 6, METAL_DK, mi)
    mbox_c(B, -7.6, 16.6, -3.6, 1.4, 0.25, 1.4, METAL_DK, mi)
    for x in (-7.8, 7.8): pipe(B, [(x, 10.9, -1.0), (x, 12.0, 0), (x, 10.9, 1.0)], [0.2] * 3, 4, METAL_LT, mi, cap=False)
    mcyl(B, -10.2, 3.2, 0, 2.6, 2.6, 1.8, 12, hx("#2E2E30"), mi, axis="x")


@pmodel("lib_desk_cpw3", glow=True)
def desk(P):
    B, mi, E, me = P.B, P.mi, P.E, P.me
    ST = hx("#4E5056")
    hexa(B, [(-14, 0, -9), (14, 0, -9), (14, 0, 9), (-14, 0, 9), (-14, 12, -9), (14, 12, -9), (14, 8, 9), (-14, 8, 9)], ST, mi)
    mbox(B, -13.6, 0, 8.9, 13.6, 1.0, 9.3, BLACK, mi)
    for k in range(4): mbox(B, -13 + k * 7, 1.6, 9.0, -7.6 + k * 7, 7.0, 9.15, hx("#44464C"), mi)
    n = Vector((0, 18, 4)).normalized()
    def on(x, zf, off=0.1):  # a point on the sloped top (zf 0 = back, 1 = front)
        z = -9 + 18 * zf; y = 12 - 4 * zf
        return Vector((x, y, z)) + n * off
    for k in range(3):
        x0 = -12 + k * 8.4
        slab(E, tuple(on(x0, 0.12)), tuple(on(x0 + 6.8, 0.12)), tuple(on(x0 + 6.8, 0.55)), tuple(on(x0, 0.55)), n, 0.08, CYAN if k != 1 else GREEN_G, me)
    for k in range(6):
        x0 = -12 + k * 4.2
        slab(B, tuple(on(x0, 0.66)), tuple(on(x0 + 3.4, 0.66)), tuple(on(x0 + 3.4, 0.86)), tuple(on(x0, 0.86)), n, 0.25, hx("#2A2C30"), mi)
    for k in range(5): slab(E, tuple(on(-11 + k * 5, 0.9, 0.12)), tuple(on(-10.2 + k * 5, 0.9, 0.12)), tuple(on(-10.2 + k * 5, 0.96, 0.12)), tuple(on(-11 + k * 5, 0.96, 0.12)), n, 0.1, (REDL, AMBER, GREEN_G)[k % 3], me)
    mbox(B, -13.5, 12, -9.6, 13.5, 20.5, -7.2, ST, mi)
    mbox(B, -13.8, 20.5, -9.8, 13.8, 21.2, -6.9, hx("#3A3C42"), mi)
    for k in range(3): mbox(E, -12.6 + k * 8.6, 13.2, -7.2, -5.6 + k * 8.6, 19.6, -7.05, CYAN, me)


@pmodel("lib_gantry_cpw3", glow=True, lod=True)
def gantry(P):
    B, mi, E, me = P.B, P.mi, P.E, P.me
    RAIL, YEL = hx("#5C5850"), hx("#B48C26")
    for x in (-60, 60):
        mbox(B, x - 2.5, 113.4, -120, x + 2.5, 114.2, 120, RAIL, mi); mbox(B, x - 0.5, 110.8, -120, x + 0.5, 113.4, 120, RAIL, mi)
        mbox(B, x - 2.5, 110, -120, x + 2.5, 110.8, 120, RAIL, mi)
        if not P.low:
            for k in range(13): mbox(B, x - 2.2, 110.8, -120 + k * 20 - 0.3, x + 2.2, 113.4, -120 + k * 20 + 0.3, hx("#4A4740"), mi)
        for z in (-118, 118): pipe(B, [(x, 110, z), (x + (8 if x > 0 else -8), 140, z)], [1.0, 1.0], 5, RAIL, mi)
    for z in (18.0, 26.0):  # the two truss girders
        mbox(B, -62, 109, z - 0.6, 62, 110.2, z + 0.6, YEL, mi); mbox(B, -58, 104, z - 0.6, 58, 105.2, z + 0.6, YEL, mi)
        n = 6 if P.low else 12
        for k in range(n + 1):
            x = -58 + 116 * k / n
            pipe(B, [(x, 105.2, z), (x, 109, z)], [0.35, 0.35], 4, YEL, mi, cap=False)
            if k < n: pipe(B, [(x, 105.2, z), (x + 116 / n, 109, z)], [0.3, 0.3], 4, YEL, mi, cap=False)
    mbox(B, -58, 104.6, 18.6, 58, 105.0, 25.4, hx("#3E3C38"), mi)
    if not P.low:
        for s, z in ((-1, 17.2), (1, 26.8)):
            for k in range(29): mbox(B, -58 + k * 4, 105.2, z - 0.15, -54 + k * 4, 106.8, z + 0.15, BLACK if k % 2 else YELLOW, mi)
    for x in (-60, 60):  # end trucks + wheels
        mbox(B, x - 3.6, 114.2, 13.5, x + 3.6, 118.2, 30.5, YEL, mi)
        for z in (15.5, 28.5): mcyl(B, x - 1.6, 115.2, z, 1.6, 1.6, 3.2, 8, METAL_DK, mi, axis="x")
        mbox(E, x - 1.0, 112.6, 30.5, x + 1.0, 114.0, 31.2, AMBER, me)
    mbox(B, -5.5, 110.2, 15.6, 5.5, 114.6, 28.4, YEL, mi)  # trolley + drum
    mcyl(B, 0, 110.6, 16.6, 2.4, 2.4, 10.8, 10, METAL_DK, mi, axis="z")
    mbox(E, -1.2, 103.4, 21.0, 1.2, 104.0, 23.0, hx("#FFF2D8"), me)


@pmodel("lib_floodrig_cpw3", glow=True)
def floodrig(P):
    B, mi, E, me = P.B, P.mi, P.E, P.me
    rnd = random.Random(SEED + 701)
    for k in range(3):
        a = k / 3 * math.tau + math.pi / 3
        pipe(B, [(math.cos(a) * 6.2, 0, math.sin(a) * 6.2), (0, 25, 0)], [0.55, 0.45], 5, hx("#4A4C52"), mi)
        c = M(math.cos(a) * 6.6, 0.2, math.sin(a) * 6.6)
        B.blob((c.x, c.y, c.z), (1.4, 0.9, 0.6), 1, 1.0, hx("#6A6048"), mi, rnd=rnd, amp=0.2, smooth=False)
        pipe(B, [(math.cos(a) * 3.1, 12.5, math.sin(a) * 3.1), (math.cos(a + math.tau / 3) * 3.1, 12.5, math.sin(a + math.tau / 3) * 3.1)], [0.22, 0.22], 3, hx("#4A4C52"), mi, cap=False)
    pipe(B, [(0, 23, 0), (0, 33, 0)], [0.7, 0.6], 6, METAL, mi)
    for y in (24.5, 28.5): mcyl(B, 0, y, 0, 0.95, 0.95, 0.8, 6, METAL_DK, mi)
    for z in (-4.6, 4.6): pipe(B, [(0, 31.5, 0), (0, 31.5, z), (2.5, 34.5, z)], [0.25] * 3, 4, METAL_DK, mi, cap=False)
    mbox(B, 0.6, 30.6, -4.2, 6.6, 38.4, 4.2, hx("#2E3034"), mi)
    for k in range(5): mbox(B, -0.4, 31.2 + k * 1.5, -3.8, 0.6, 31.7 + k * 1.5, 3.8, METAL_DK, mi)
    for (y, z) in ((32.4, -2.0), (32.4, 2.0), (36.4, -2.0), (36.4, 2.0)):
        mbox(B, 6.6, y - 1.7, z - 1.75, 6.9, y + 1.7, z + 1.75, METAL_DK, mi)
        mbox(E, 6.9, y - 1.4, z - 1.45, 7.05, y + 1.4, z + 1.45, hx("#FFF6E0"), me)
    pipe(B, [(0.8, 30.6, 0.8), (0.8, 1.0, 0.8), (-2, 0.3, 4), (-6, 0.3, 9)], [0.3] * 4, 4, BLACK, mi, cap=False)


# ==== ruins / relics =============================================================================================
@pmodel("lib_shrine_cpw3", glow=True)
def shrine(P):
    B, mi, E, me = P.B, P.mi, P.E, P.me
    rnd = random.Random(SEED + 801)
    ST, ST_DK, ST_LT = hx("#7C7060"), hx("#5E5448"), hx("#958A78")
    ROOF, ROOF_DK = hx("#7E3426"), hx("#5E261C")
    mbox(B, -19, -0.8, -11, 19, 1.4, 11, ST_DK, mi); mbox(B, -16.5, 1.4, -9.5, 16.5, 2.8, 9.5, ST, mi); mbox(B, -14, 2.8, -8, 14, 4.2, 8, ST_LT, mi)
    for k in range(3): mbox(B, -5, -0.8, 11.0 - k * 1.4, 5, 0.6 + k * 1.2, 13.4 - k * 1.4, ST if k % 2 else ST_LT, mi)  # front stair
    mbox(B, -11, 4.2, -7.2, 11, 20, -5.2, ST, mi)
    for s in (-1, 1): mbox(B, min(s * 9, s * 11), 4.2, -7.2, max(s * 9, s * 11), 20, 2.5, ST, mi)
    for (x, z) in ((-11.6, -7.6), (11.6, -7.6), (-11.6, 5.2), (11.6, 5.2)):
        mbox_c(B, x, 4.8, z, 3.4, 1.2, 3.4, ST_DK, mi)
        mcyl(B, x, 5.4, z, 1.45, 1.3, 14.2, 10, ROOF_DK if z > 0 else ST_LT, mi)
        mbox_c(B, x, 20.0, z, 3.2, 1.0, 3.2, ST_DK, mi)
    for z in (5.2, -7.6): mbox(B, -13.5, 20.4, z - 1.2, 13.5, 22.6, z + 1.2, LACQ, mi)
    mbox(B, -3.2, 4.2, -4.6, 3.2, 8.4, -0.6, ST_DK, mi)
    msphere(B, 0, 9.6, -2.6, 2.1, hx("#6A786A"), mi, sub=2, rnd=rnd, amp=0.15)
    mbox(E, -1.2, 9.2, -0.65, 1.2, 10.8, -0.45, hx("#9CFF80"), me)
    for s in (-1, 1):  # the curved roof: concave courses, upturned eaves, mossy tiles
        nk = 5
        for k in range(nk):
            def pt(t): return (22.2 + 12 * t ** 1.5, s * (13.0 * (1 - t)) - 0.8 * s * 0)
            t0, t1 = k / nk, (k + 1) / nk + 0.02
            (y0, z0), (y1, z1) = pt(t0), pt(t1)
            flare = 2.0 * (1 - t0) ** 2
            n = Vector((0, (abs(z0 - z1)), s * (y1 - y0))).normalized()
            for r in range(3):
                xa, xb = -17 - flare + r * (34 + 2 * flare) / 3, -17 - flare + (r + 1) * (34 + 2 * flare) / 3
                col = ROOF if rnd.random() < 0.6 else ROOF_DK
                if rnd.random() < 0.28: col = MOSS if rnd.random() < 0.6 else MOSS_LT
                slab(B, (xa, y0 + 0.25, z0), (xb, y0 + 0.25, z0), (xb, y1, z1), (xa, y1, z1), n, 0.8, col, mi)
        for x in (-19.2, 19.2):
            triprism(B, (x, 22.4, s * 13.0), (x * 0.92, 22.6, s * 11.0), (x * 1.04, 25.4, s * 14.2), (0.0, 0.6, 0), ROOF_DK, mi)
    mbox(B, -18, 34.0, -1.0, 18, 35.4, 1.0, ROOF_DK, mi)
    for x in (-18.5, 18.5): pipe(B, [(x, 34.6, 0), (x * 1.06, 37.5, 0), (x * 1.0, 39.0, 0)], [0.9, 0.6, 0.3], 5, ROOF_DK, mi)
    for x in (-13.4, 13.4):  # stone lanterns
        mbox_c(B, x, 4.8, 9.2, 2.6, 1.2, 2.6, ST_LT, mi)
        mcyl(B, x, 5.4, 9.2, 0.7, 0.6, 3.6, 6, ST_LT, mi)
        mbox_c(B, x, 10.2, 9.2, 2.4, 2.4, 2.4, ST, mi)
        mbox(E, x - 0.9, 9.4, 10.42, x + 0.9, 11.0, 10.5, WARM, me); mbox(E, x - 0.9, 9.4, 7.9, x + 0.9, 11.0, 7.98, WARM, me)
        mcyl(B, x, 11.4, 9.2, 2.3, 0.2, 2.0, 4, ST_DK, mi)
    for k in range(4):  # moss mats on the steps
        a = rnd.uniform(0, math.tau)
        c = M(math.cos(a) * 17, 1.0, math.sin(a) * 9.5)
        B.blob((c.x, c.y, c.z), (2.4, 2.4, 0.5), 1, 1.0, MOSS, mi, rnd=rnd, amp=0.3, smooth=False)


def ruinwall(P, tall=False):
    B, mi = P.B, P.mi
    rnd = random.Random(SEED + (812 if tall else 811))
    H = 26.0 if tall else 14.0
    course = 2.0
    for c in range(int(H / course)):
        y0 = c * course
        x = -rnd.uniform(0, 2.4) if c % 2 else 0.0
        while x < 16:
            w = rnd.uniform(2.6, 4.6)
            xa, xb = max(0.0, x + 0.06), min(16.0, x + w - 0.06)
            x += w
            if xb - xa < 0.6: continue
            xm = (xa + xb) / 2
            hmax = H * (1.0 - 0.42 * (xm / 16) ** 1.4) + 2.4 * math.sin(xm * 0.9 + (3 if tall else 0))
            if y0 + course > hmax: continue
            if tall and 4.8 < xm < 11.2 and 7.5 < y0 + 1 < 18.5: continue
            col = (ASHST, ASHST_DK, ASHST_LT)[rnd.randrange(3)]
            if rnd.random() < 0.14: col = SOOT
            zj = rnd.uniform(-0.18, 0.18)
            mbox(B, xa, y0 + 0.05, -4 + zj, xb, y0 + course - 0.05, 4 + zj, col, mi)
    if tall:  # the arch over the window
        cx, cy, R = 8.0, 15.0, 3.6
        for k in range(7):
            a0, a1 = k / 7 * math.pi, (k + 1) / 7 * math.pi
            p = lambda a, r: (cx + math.cos(a) * r, cy + math.sin(a) * r)
            (xa, ya), (xb, yb), (xc, yc), (xd, yd) = p(a0, R), p(a1, R), p(a1, R + 1.8), p(a0, R + 1.8)
            hexa(B, [(xa, ya, -4.1), (xb, yb, -4.1), (xb, yb, 4.1), (xa, ya, 4.1), (xd, yd, -4.1), (xc, yc, -4.1), (xc, yc, 4.1), (xd, yd, 4.1)], ASHST_LT if k % 2 else ASHST, mi)
        mbox(B, 4.2, 7.0, -4.3, 11.8, 8.0, 4.3, ASHST_LT, mi)
    for k in range(4 if tall else 3):  # fallen blocks
        x = rnd.uniform(1, 15); z = rnd.choice((-1, 1)) * rnd.uniform(5.5, 9)
        mbox_c(B, x, 0.6, z, rnd.uniform(2.4, 3.8), 1.6, rnd.uniform(1.8, 3.2), (ASHST, ASHST_DK, SOOT)[rnd.randrange(3)], mi, yaw=rnd.uniform(0, math.pi))


@pmodel("lib_ruinwall_a_cpw3")
def ruinwall_a(P): ruinwall(P, False)
@pmodel("lib_ruinwall_b_cpw3")
def ruinwall_b(P): ruinwall(P, True)


def standing(P, broken=False):
    B, mi = P.B, P.mi
    rnd = random.Random(SEED + (822 if broken else 821))
    kz = rnd.uniform(0, 50)
    lv = 7
    secs = []
    for i in range(lv + 1):
        t = i / lv; y = -1 + 21 * t
        w, d = 3.0 * (1 - 0.28 * t), 1.8 * (1 - 0.2 * t)
        if t > 0.8: w *= 1 - (t - 0.8) * 1.6; d *= 1 - (t - 0.8) * 1.4
        lean = (t * t * 2.2, 0) if broken else (0, 0)
        s = []
        for k in range(8):
            a = k / 8 * math.tau + math.pi / 8
            r = 1 + 0.12 * noise.noise(Vector((math.cos(a) * 1.3 + kz, t * 2.5, math.sin(a) * 1.3)))
            yy = y
            if broken and i == lv: yy = y - 3.5 - 4 * math.cos(a)
            s.append((math.cos(a) * w * r + lean[0], yy, math.sin(a) * d * r))
        secs.append(s)
    def cf(i, j, c):
        if j < 0: return STONE_LT
        nz = noise.noise(Vector((c.x * 0.4 + kz, c.y * 0.3, c.z * 0.4)))
        if c.y < 3 and nz > 0.1: return MOSS
        if nz > 0.35: return hx("#9C9A5A")
        if 2 <= i <= 5 and j in (1, 2) and (i + j) % 2 == 0: return STONE_DK
        return (hx("#7E7C78"), hx("#6E6C68"), hx("#8E8C86"))[(i * 3 + j) % 3]
    loft(B, secs, cf, mi, closed=True, caps=(True, True))
    for k in range(3):  # carved grooves on the face (thin dark inlays)
        y = 5 + k * 4.2
        mbox(B, -1.8 + (k % 2) * 0.6, y, 1.6 - k * 0.05, 1.4 + (k % 2) * 0.6, y + 0.45, 1.85 - k * 0.05, STONE_DK, mi)
    if broken:
        mbox_c(B, 4.8, 0.8, 2.2, 3.4, 2.0, 2.4, hx("#7E7C78"), mi, yaw=0.6)


@pmodel("lib_standing_a_cpw3")
def standing_a(P): standing(P, False)
@pmodel("lib_standing_b_cpw3")
def standing_b(P): standing(P, True)


@pmodel("lib_carvedface_cpw3")
def carvedface(P):
    B, mi = P.B, P.mi
    rnd = random.Random(SEED + 831)
    for r in range(5):  # the tablet as blocks (weathered shades)
        for c in range(4):
            x0, x1 = -36 + c * 18, -36 + (c + 1) * 18
            y0, y1 = 67 + r * 9, 67 + (r + 1) * 9
            mbox(B, x0 + 0.1, y0 + 0.1, -88, x1 - 0.1, y1 - 0.1, -82 + rnd.uniform(-0.2, 0.2), (FACE, FACE_DK, FACE_LT, FACE)[rnd.randrange(4)], mi)
    for (x0, y0, x1, y1) in ((-38, 65, 38, 67.5), (-38, 111, 38, 113.5), (-38.5, 65, -36, 113.5), (36, 65, 38.5, 113.5)):
        mbox(B, x0, y0, -88.5, x1, y1, -80.8, FACE_LT, mi)
    for x in (-12, 0, 12):  # socket rings
        mcyl(B, x, 92, -82, 4.4, 4.4, 1.6, 12, FACE_LT, mi, axis="z")
        mcyl(B, x, 92, -82, 3.0, 3.0, 1.0, 12, FACE_DK, mi, axis="z")
    mbox(B, -21, 97.5, -82, 21, 100.5, -79.2, FACE_LT, mi)  # brow + its sloped ends
    for s in (-1, 1):
        hexa(B, [(s * 21, 97.5, -82), (s * 28, 92.5, -82), (s * 28, 92.5, -80.6), (s * 21, 97.5, -79.2), (s * 21, 100.5, -82), (s * 28, 95.0, -82), (s * 28, 95.0, -80.6), (s * 21, 100.5, -79.2)], FACE_LT, mi)
    mbox(B, -1.6, 81.5, -82, 1.6, 87.5, -80.4, FACE_LT, mi)  # nose ridge
    mbox(B, -16, 75.5, -82, 16, 80, -81.2, FACE_DK, mi)  # the mouth slot, lips, bars
    mbox(B, -17.5, 80, -82, 17.5, 81.4, -80.3, FACE_LT, mi); mbox(B, -17.5, 74.0, -82, 17.5, 75.5, -80.3, FACE_LT, mi)
    for k in range(7): mbox(B, -12 + k * 4 - 0.6, 75.5, -81.4, -12 + k * 4 + 0.6, 80, -80.8, FACE, mi)
    for s in (-1, 1):  # carved dot columns
        for r in range(9):
            for c in range(2):
                if rnd.random() < 0.62:
                    x = s * (28 + c * 3.4)
                    mbox(B, x - 0.9, 71 + r * 4.0, -81.9, x + 0.9, 72.8 + r * 4.0, -81.5, FACE_DK, mi)
    for start in ((-34, 108), (22, 70)):  # cracks
        p = Vector((start[0], start[1], -81.8)); pts = [tuple(p)]
        for k in range(5):
            p = p + Vector((rnd.uniform(2, 5) * (1 if start[0] < 0 else -1) * 0.5, -rnd.uniform(3, 6) if start[1] > 90 else rnd.uniform(3, 6), 0))
            pts.append(tuple(p))
        pipe(B, pts, [0.32] * len(pts), 3, FACE_DK, mi, cap=False)


# ==== nature =====================================================================================================
@pmodel("lib_coral_brain_cpw3")
def coral_brain(P):
    B, mi = P.B, P.mi
    ret = bmesh.ops.create_icosphere(B.bm, subdivisions=3, radius=1.0)
    vs = ret["verts"]
    for v in vs:
        d = v.co.normalized()
        g = math.sin(9 * d.x + 4 * math.sin(7 * d.y)) * math.cos(8 * d.y - 3 * math.sin(6 * d.x))
        r = 1 + 0.05 * (1 if g > 0 else -1)
        p = d * r
        v.co = Vector((p.x, p.y, max(-0.1, p.z * 0.72)))
    fs = list({f for v in vs for f in v.link_faces})
    for f in fs:
        c = f.calc_center_median().normalized()
        g = math.sin(9 * c.x + 4 * math.sin(7 * c.y)) * math.cos(8 * c.y - 3 * math.sin(6 * c.x))
        B.tag([f], hx("#D8D2C8") if g > 0 else hx("#A49C90"), mi); f.smooth = False


@pmodel("lib_coral_branch_cpw3")
def coral_branch(P):
    B, mi = P.B, P.mi
    rnd = random.Random(SEED + 902)
    c = M(0, 0, 0)
    B.blob((c.x, c.y, c.z), (0.35, 0.35, 0.18), 1, 1.0, hx("#A49C90"), mi, rnd=rnd, amp=0.2, smooth=False)
    for k in range(7):
        a = k / 7 * math.tau + rnd.uniform(-0.3, 0.3)
        p0 = (math.cos(a) * 0.12, 0.05, math.sin(a) * 0.12)
        path = bend_path(M(*p0), M(math.cos(a) * 0.7, 1.0, math.sin(a) * 0.7) - M(0, 0, 0), rnd.uniform(0.8, 1.2), 3, rnd, 0.25)
        tube(B, path, [0.11, 0.09, 0.07, 0.04], 4, lambda nz, i: hx("#D8D2C8") if i >= 2 else hx("#BEB6AA"), mi, rnd)
        sub = bend_path(path[2], M(math.cos(a + 0.8) * 0.6, 0.9, math.sin(a + 0.8) * 0.6) - M(0, 0, 0), 0.45, 2, rnd, 0.3)
        tube(B, sub, [0.06, 0.045, 0.025], 4, lambda nz, i: hx("#E2DCD2"), mi, rnd)


@pmodel("lib_coral_table_cpw3")
def coral_table(P):
    B, mi = P.B, P.mi
    rnd = random.Random(SEED + 903)
    mcyl(B, 0, 0, 0, 0.2, 0.14, 0.55, 6, hx("#A49C90"), mi)
    for (cy, R, ox) in ((0.55, 1.0, 0.0), (0.4, 0.6, 0.55)):
        pts = []
        for k in range(28):
            a = k / 28 * math.tau
            r = R * (1.0 if k % 2 == 0 else 0.86) * (1 + 0.08 * math.sin(a * 3 + cy * 10))
            pts.append((ox + math.cos(a) * r, math.sin(a) * r))
        secs = [[(x, cy - 0.04, z) for x, z in pts], [(x, cy + 0.05, z) for x, z in pts]]
        loft(B, secs, lambda i, j, c: hx("#D8D2C8") if i else hx("#8E867A"), mi, closed=True, caps=(True, True))


def icespire(P, seed):
    B, mi = P.B, P.mi
    rnd = random.Random(SEED + seed)
    def crystal(base, d, L, r, tw):
        d = Vector(d).normalized()
        pts = [Vector(base), Vector(base) + d * L * 0.78, Vector(base) + d * L]
        rings = []
        t = Vector((0, 1, 0)) if abs(d.y) < 0.95 else Vector((1, 0, 0))
        u = d.cross(t).normalized(); w = d.cross(u)
        for i, rr in enumerate((r, r * 0.92)):
            rings.append([B.bm.verts.new(M(*(pts[i] + (u * math.cos(k / 6 * math.tau + tw) + w * math.sin(k / 6 * math.tau + tw)) * rr))) for k in range(6)])
        tip = B.bm.verts.new(M(*pts[2]))
        fs = []
        for k in range(6):
            k1 = (k + 1) % 6
            fs.append((B.bm.faces.new((rings[0][k], rings[0][k1], rings[1][k1], rings[1][k])), k))
            fs.append((B.bm.faces.new((rings[1][k], rings[1][k1], tip)), k + 1))
        fs.append((B.bm.faces.new(list(reversed(rings[0]))), 0))
        for f, k in fs:
            B.tag([f], (ICE, ICE_LT, ICE_DK)[k % 3] if rnd.random() > 0.15 else ICE_LT, mi); f.smooth = False
    crystal((0, -0.05, 0), (rnd.uniform(-0.08, 0.08), 1, rnd.uniform(-0.08, 0.08)), 1.05, 0.5, rnd.uniform(0, 1))
    for k in range(4):
        a = k / 4 * math.tau + rnd.uniform(-0.4, 0.4)
        crystal((math.cos(a) * 0.4, -0.05, math.sin(a) * 0.4), (math.cos(a) * 0.6, 1, math.sin(a) * 0.6), rnd.uniform(0.3, 0.55), rnd.uniform(0.14, 0.24), rnd.uniform(0, 1))
    c = M(0, -0.04, 0)
    B.blob((c.x, c.y, c.z), (0.85, 0.85, 0.09), 1, 1.0, ICE_FR, mi, rnd=rnd, amp=0.3, smooth=False)


@pmodel("lib_icespire_a_cpw3")
def icespire_a(P): icespire(P, 911)
@pmodel("lib_icespire_b_cpw3")
def icespire_b(P): icespire(P, 912)


def thunderspike(P, seed):
    B, mi = P.B, P.mi
    rnd = random.Random(SEED + seed)
    pts = [M(0, -0.05, 0)]
    for y in (0.35, 0.68, 1.0):
        pts.append(M(rnd.uniform(-0.12, 0.12), y, rnd.uniform(-0.12, 0.12)))
    def cf(nz, i):
        if i >= 2 and rnd.random() < 0.55: return SCORCH
        return (STORM, STORM_DK, STORM_LT)[rnd.randrange(3)]
    tube(B, pts, [1.0, 0.62, 0.33, 0.02], 5, cf, mi, rnd)
    for k in range(2):
        a = rnd.uniform(0, math.tau)
        sp = [M(math.cos(a) * 0.45, 0.1, math.sin(a) * 0.45), M(math.cos(a) * 0.8, 0.42, math.sin(a) * 0.8)]
        tube(B, sp, [0.25, 0.02], 4, cf, mi, rnd)


@pmodel("lib_thunderspike_a_cpw3")
def thunderspike_a(P): thunderspike(P, 921)
@pmodel("lib_thunderspike_b_cpw3")
def thunderspike_b(P): thunderspike(P, 922)


def obsidian(P, seed):
    B, mi = P.B, P.mi
    rnd = random.Random(SEED + seed)
    for k in range(4):
        a = k / 4 * math.tau + rnd.uniform(-0.5, 0.5)
        r0 = 0.0 if k == 0 else rnd.uniform(0.25, 0.5)
        base = (math.cos(a) * r0, -0.05, math.sin(a) * r0)
        L = 1.0 if k == 0 else rnd.uniform(0.35, 0.7)
        tip = (base[0] + math.cos(a) * L * 0.3, base[1] + L, base[2] + math.sin(a) * L * 0.3)
        pipe(B, [base, tip], [0.55 if k == 0 else rnd.uniform(0.18, 0.3), 0.0], 3, OBS, mi, colf=lambda i, j: (OBS, OBS_SH, OBS, OBS_VI)[(j + k) % 4])


@pmodel("lib_obsidian_a_cpw3")
def obsidian_a(P): obsidian(P, 931)
@pmodel("lib_obsidian_b_cpw3")
def obsidian_b(P): obsidian(P, 932)


def drift(P, seed, ex):
    B, mi = P.B, P.mi
    rnd = random.Random(SEED + seed)
    wind = rnd.uniform(0, math.tau)
    nr, ns = 7, 18
    def h(x, z):
        xr = x / ex
        r = math.sqrt(xr * xr + z * z)
        if r >= 1: return -0.03
        u = (x * math.cos(wind) + z * math.sin(wind))  # along the wind
        base = 0.28 * (1 - r * r) ** 0.8
        lee = 1.0 + 0.45 * max(-1.0, min(1.0, u * 1.6))
        rip = 0.018 * math.sin(22 * (x * math.sin(wind) - z * math.cos(wind)) + 3 * noise.noise(Vector((x, z, seed))))
        return base * lee + rip * (1 - r) - 0.03
    rows = []
    for i in range(nr + 1):
        r = i / nr
        row = []
        for j in range(ns):
            a = j / ns * math.tau + (i % 2) * math.pi / ns
            x, z = math.cos(a) * r * ex, math.sin(a) * r
            row.append(B.bm.verts.new(M(x, h(x, z), z)))
        rows.append(row)
    for i in range(nr):
        for j in range(ns):
            j1 = (j + 1) % ns
            for q in ((rows[i][j], rows[i + 1][j], rows[i + 1][j1]), (rows[i][j], rows[i + 1][j1], rows[i][j1])):
                try: f = B.bm.faces.new(q)
                except ValueError: continue
                f.normal_update()
                lee = (f.normal.x * math.cos(wind) - f.normal.y * math.sin(wind)) > 0.12
                B.tag([f], SNOW_DS if lee else SNOW_D, mi); f.smooth = False


@pmodel("lib_drift_a_cpw3", ao=0.2, top=0.2)
def drift_a(P): drift(P, 941, 1.0)
@pmodel("lib_drift_b_cpw3", ao=0.2, top=0.2)
def drift_b(P): drift(P, 942, 1.45)


def billows(P, spec, seed):
    B, mi = P.B, P.mi
    rnd = random.Random(SEED + seed)
    for (cx, cy, cz, r, lo, hi) in spec:
        c = M(cx, cy, cz)
        fs = B.blob((c.x, c.y, c.z), (r, r, r * 0.82), 1 if P.low else 2, 1.0, NEU, mi, rnd=rnd, amp=0.28, uvmode=None, flat_bottom=False, smooth=True)
        zs = [v.co.z for f in fs for v in f.verts]
        z0, z1 = min(zs), max(zs)
        for f in fs:
            t = (f.calc_center_median().z - z0) / max(1e-6, z1 - z0)
            k = lo + (hi - lo) * t
            B.tag([f], (k, k, k, 1.0), mi)


@pmodel("lib_plume_cpw3", lod=True, ao=0.25, top=0.15)
def plume(P):
    rnd = random.Random(SEED + 951)
    spec = []
    for i in range(9):
        t = i / 8
        spec.append((-0.36 * t + rnd.uniform(-0.03, 0.03), 0.06 + t * 0.8, 0.16 * t, 0.12 + 0.3 * t, 0.36 + 0.2 * t, 0.58 + 0.3 * t))
        if i % 2 == 1 and not P.low:
            a = rnd.uniform(0, math.tau)
            spec.append((-0.36 * t + math.cos(a) * (0.1 + 0.25 * t), 0.06 + t * 0.8 + 0.04, 0.16 * t + math.sin(a) * (0.1 + 0.25 * t), (0.07 + 0.16 * t), 0.45, 0.8))
    billows(P, spec, 951)


@pmodel("lib_smoke_cpw3", ao=0.25, top=0.15)
def smoke(P):
    rnd = random.Random(SEED + 952)
    spec = [(0.08 * (i / 4) + rnd.uniform(-0.03, 0.03), 0.12 + (i / 4) * 0.72, rnd.uniform(-0.03, 0.03), 0.16 + 0.2 * (i / 4), 0.42, 0.75) for i in range(5)]
    billows(P, spec, 952)


def perch(P, snow):
    B, mi = P.B, P.mi
    rnd = random.Random(SEED + (962 if snow else 961))
    ret = bmesh.ops.create_icosphere(B.bm, subdivisions=3, radius=1.0)
    vs = ret["verts"]
    k = rnd.uniform(0, 50)
    cuts = [(Vector((math.cos(a), math.sin(a), rnd.uniform(-0.25, 0.25))).normalized(), rnd.uniform(0.86, 0.95)) for a in [i / 6 * math.tau + rnd.uniform(-0.3, 0.3) for i in range(6)]]
    for v in vs:
        d = v.co.normalized()
        p = d * (1.0 + 0.1 * noise.noise(Vector((d.x * 2.2 + k, d.y * 2.2, d.z * 2.2))))
        for n, off in cuts:
            hh = p.dot(n)
            if hh > off: p = p - n * (hh - off)
        if p.z > 0.94: p.z = 0.94 + 0.025 * noise.noise(Vector((p.x * 3 + k, p.y * 3, 0)))
        v.co = p
    fs = list({f for v in vs for f in v.link_faces})
    B.bm.normal_update()
    ROCKS = (hx("#66758C"), hx("#55637A"), hx("#7586A0")) if snow else (ROCK_N, ROCK_N_DK, ROCK_N_LT)
    for f in fs:
        f.normal_update(); f.smooth = False
        z = f.calc_center_median().z
        band = int((z + 1.0) * 6.0 + noise.noise(Vector((f.calc_center_median().x * 2, 0, k))) * 1.4) % 3
        col = ROCKS[band]
        if snow and f.normal.z > 0.55: col = SNOW_D
        elif f.normal.z > 0.7: col = ROCKS[2]
        if abs(noise.noise(Vector((f.calc_center_median().x * 4 + k, f.calc_center_median().y * 4, z * 2)))) < 0.04: col = (0.3, 0.3, 0.32, 1.0) if not snow else hx("#3E4656")
        B.tag([f], col, mi)
    if snow:
        c = M(0, 0.9, 0)
        fs2 = B.blob((c.x, c.y, c.z), (0.82, 0.82, 0.62), 2, 0.36, SNOW_D, mi, rnd=rnd, amp=0.18, uvmode=None, flat_bottom=True, smooth=False)


@pmodel("lib_perch_cpw3", ao=0.4, top=0.25)
def perch_a(P): perch(P, False)
@pmodel("lib_perch_snow_cpw3", ao=0.35, top=0.22)
def perch_b(P): perch(P, True)


LIMIT = 60000   # each file under 64 KB: a bigger model is written as name, name_b ... at the same origin


def export_parts(name):
    p, tris = export(name)
    size = os.path.getsize(p)
    if size <= LIMIT:
        return [(name, p, tris)]
    os.remove(p)
    src = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]
    n = len(src.data.polygons)
    k = int(math.ceil(size / (LIMIT * 0.85)))
    out = []
    for i in range(k):
        a, b = n * i // k, n * (i + 1) // k
        bm = bmesh.new(); bm.from_mesh(src.data); bm.faces.ensure_lookup_table()
        bmesh.ops.delete(bm, geom=[f for j, f in enumerate(bm.faces) if j < a or j >= b], context="FACES_ONLY")
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
        nm = name if i == 0 else name[:-5] + "_" + "bcdefghijk"[i - 1] + name[-5:]
        me = bpy.data.meshes.new(nm); bm.to_mesh(me); bm.free()
        for m in src.data.materials: me.materials.append(m)
        ob = bpy.data.objects.new(nm, me); bpy.context.scene.collection.objects.link(ob)
        for o in bpy.context.scene.objects: o.select_set(o == ob)
        path = os.path.join(OUT, nm + ".glb")
        kw = dict(filepath=path, export_format="GLB", export_yup=True, export_apply=True, export_animations=False, export_skins=False,
                  export_extras=False, export_cameras=False, export_lights=False, export_materials="EXPORT", export_texcoords=False, use_selection=True)
        try:
            bpy.ops.export_scene.gltf(export_vertex_color="ACTIVE", **kw)
        except TypeError:
            bpy.ops.export_scene.gltf(export_colors=True, **kw)
        print("EXPORTED", nm, os.path.getsize(path), "bytes", b - a, "faces (part)")
        out.append((nm, path, b - a))
    return out


manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_cpworld3.py", "seed": SEED,
            "units": "code units of the montage, +Y up", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    try:
        fn()
    except Exception as ex:
        import traceback; traceback.print_exc(); print("FAILED", name, ex); continue
    for nm, p, tris in export_parts(name):
        manifest["assets"][nm] = {"faces": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_cpworld3_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
