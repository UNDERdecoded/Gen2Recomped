# COLOSSEUM+ asset library (CPLUS-INTRO-12, 2026-12-26, "-- cpintro12"): THE HUNTER CRAFT - ORIGINAL models for the
# hunters' pursuit vehicles in the opening cinematic's beast chases (CpiChase) and the post-credits montage's chases,
# drawn through src/colosseum/plus/intro/CpiCraft.lua. USER 2026-12-26: "The ships chasing are still very primitive polish
# the models add more details". Cipher-style livery: black / gunmetal armour, a red stripe and red team mark (a red
# diamond "eye" in a black field), white numbers-free hazard plates, cyan engine light.
#   * lib_craft_bike_cpi12      the HOVER-BIKE: a lofted hull with a raked nose, glass fairing, twin engine pods with
#                               intakes, dart guns, rear fins, skids, antenna, and its crouched rider (armour, helmet)
#   * lib_craft_gunship_cpi12   the HARPOON GUNSHIP: a lofted fuselage, glass canopy, intakes, twin-fin tail boom,
#                               stub wings carrying ducted lift fans (rotor = its own file), harpoon rails, missile pods,
#                               a chin turret, a mortar pod, searchlight, skids, antennae, panel lines
#   * lib_craft_boat_cpi12      the JET BOAT: a V hull with chines, a cabin with a raked windscreen, a radar arch, the bow
#                               net cannon, twin outboard cowls, deck rails, a pilot and a gunner
#   * lib_craft_sub_cpi12       the PURSUIT SUB: a cigar hull, a sail with viewports, dive planes, cross tail, a harpoon
#                               tube, sonar dome, searchlights (its propeller = its own file)
#   * lib_craft_drone_cpi12     the HUNTER DRONE: an armoured pod, four arms with open ducts (rotor = its own file), a
#                               sensor turret, a net launcher, skids, antenna; lib_craft_drone_lod_cpi12 = the swarm LOD
#   * *_glow_cpi12              each craft's emissive parts at the same origin (engine light, lamps, visors, nav lights):
#                               drawn with full emission by CpiCraft
#   * lib_craft_rotor_cpi12 / lib_craft_prop_cpi12   a three-blade lift rotor (spun about +Y) / a five-blade propeller
#                               (spun about +Z)
# cpintro13 (CPLUS-INTRO-13, same user line): detail pass 2 - vent grilles, true diagonal hazard stripes, rivet rows, unit
# plates, glass glints, muzzle brakes, crew doors, duct grilles, a prop shroud, deck gear, a fuller rider kit, bloom-friendly
# white-hot light cores + halo rings; hull black a touch lighter. Same file names / origins (CpiCraft.PARTS lists the parts).
# Units: code units of the cinematic (CpiChase): model +Z forward (Blender -Y = glTF +Z), +Y up. Seeded: a run rebuilds
# the same files. Original geometry from code; no disc data, no reference image.
#   blender.exe -b --factory-startup --python make_library_models_cpintro12.py -- <outdir> [name,name,...]
import os, sys, json
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])   # PAL, hx, reset, material, Builder, export, model, MODELS, OUT, ONLY
import random
MODELS.clear()
SEED = 2612

BLACK, BLACK_LT = hx("#24262C"), hx("#33363E")   # cpintro13: a touch lighter (was #1C1D22 / #2C2E35) so panel detail reads in the dark shots
GUN, GUN_DK = hx("#454B55"), hx("#30343C")
STEEL = hx("#7A808A")
RED, RED_DK = hx("#C42B2B"), hx("#7E1A1C")
WHITE = hx("#D8DCE2")
HAZ_Y = hx("#E2B83A")
GLASS, GLASS_HI = hx("#1E3446"), hx("#5D8AA6")
SUIT, SUIT_LT = hx("#24262C"), hx("#3A3D46")
CYAN, CYAN_DK = hx("#7FF2FF"), hx("#3FB8D6")
LAMP = hx("#FFF2D8")
NAV_R, NAV_G = hx("#FF3A2E"), hx("#4CFF7A")
VISOR = hx("#FF4A3A")
WAKEW = hx("#E8F2F6")

# cpintro15 (CPLUS-INTRO-15, USER 2026-12-26: "A close-up of each vehicle in its chase and an enemy driving it"): CREW = True
# (default; CPI_CREW=0 builds the old set) takes the baked crew OUT of the bike / boat bodies and the opaque glass OUT of the
# gunship canopy / boat windscreen: the crew are posable parts (lib_crew_*_cpi15, make_library_models_cpintro15.py) drawn
# by CpiCraft at CREW_AT, the glass its own translucent part (lib_craft_*_glass_cpi15). The gunship canopy is taller (two
# crew in tandem show through it), the boat cabin open-sided (a T-top on posts), the gunship gets belly lamps.
CREW = os.environ.get("CPI_CREW", "1") != "0"   # (GS_CANOPY15 / BOAT_SCREEN15 / CREW_AT: after figure_glow below)


def V(x, y, z):
    """code coords (x, y up, z forward) -> Blender (x, -z, y)"""
    return Vector((x, -z, y))


def vc(B, key):
    return B.mat(material("cpintro12_vc_" + key))


def box(B, c, s, col, mi, bevel=0.0, yaw=0.0):
    """a box at code centre c, code size s = (x, y, z) (bevel ignored: the base bevel leaves faces untagged = white)"""
    return B.box((c[0], -c[2], c[1]), (s[0], s[2], s[1]), col, mi, bevel=0.0, rot=yaw)


def cylz(B, c, r1, r2, h, seg, col, mi, cap=True):
    """a cylinder / cone from code point c running h forward along +z (r1 at c, r2 at the front)"""
    return B.cyl((c[0], -c[2], c[1]), r1, r2, h, seg, col, mi, cap=cap, rot=(math.pi / 2, 0))


def cyly(B, c, r1, r2, h, seg, col, mi, cap=True):
    """a cylinder from code point c running h up (+y)"""
    return B.cyl((c[0], -c[2], c[1]), r1, r2, h, seg, col, mi, cap=cap)


def cylx(B, c, r1, r2, h, seg, col, mi, cap=True):
    """a cylinder from code point c running h along +x"""
    return B.cyl((c[0], -c[2], c[1]), r1, r2, h, seg, col, mi, cap=cap, rot=(0, math.pi / 2))


def prof(w, h, y0, ch=0.35, x0=0.0):
    """an 8-point chamfered section (half-width w/2, bottom y0, height h) in code x / y, counter-clockwise"""
    hw = w / 2.0
    c = min(hw, h / 2.0) * ch
    y1 = y0 + h
    return [(x0 - hw + c, y0), (x0 + hw - c, y0), (x0 + hw, y0 + c), (x0 + hw, y1 - c), (x0 + hw - c, y1), (x0 - hw + c, y1), (x0 - hw, y1 - c), (x0 - hw, y0 + c)]


def ring(r, n, yc=0.0, sy=1.0, sx=1.0):
    return [(math.cos(2 * math.pi * k / n) * r * sx, yc + math.sin(2 * math.pi * k / n) * r * sy) for k in range(n)]


def loft(B, secs, col, mi, caps=True, smooth=False):
    """faces between consecutive code sections [(z, [(x, y)...]), ...] (same point count); end caps; normals made outward"""
    bm = B.bm
    rings = []
    for z, pts in secs:
        rings.append([bm.verts.new(V(x, y, z)) for (x, y) in pts])
    fs = []
    for a, b in zip(rings[:-1], rings[1:]):
        n = len(a)
        for k in range(n):
            k2 = (k + 1) % n
            try:
                fs.append(bm.faces.new([a[k], a[k2], b[k2], b[k]]))
            except ValueError:
                pass
    if caps:
        for r in (rings[0], rings[-1]):
            try:
                fs.append(bm.faces.new(r))
            except ValueError:
                pass
    bmesh.ops.recalc_face_normals(bm, faces=fs)
    B.tag(fs, col, mi)
    for f in fs: f.smooth = smooth
    return fs


def panel_lines(B, z0, z1, n, y, w, mi, col=None):
    """thin dark seams across the top at y (code), from z0 to z1"""
    for k in range(n):
        z = z0 + (z1 - z0) * (k + 0.5) / n
        box(B, (0, y, z), (w, 0.06, 0.12), col or BLACK, mi)


def emblem(B, c, side, s, mi):
    """the hunters' mark on a side panel: a black square, a red diamond, a dark pupil (side = +1 / -1 = which flank)"""
    x = c[0] + side * 0.02
    box(B, (x, c[1], c[2]), (0.06, s, s), BLACK, mi)
    box(B, (x + side * 0.04, c[1], c[2]), (0.06, s * 0.62, s * 0.62), RED, mi, yaw=0)
    box(B, (x + side * 0.08, c[1], c[2]), (0.06, s * 0.22, s * 0.22), BLACK_LT, mi)


def figure(B, mi, base, lean=0.5, helmet=True, scale=1.0):
    """a crouched hunter (rider / pilot): code base = hips; black suit, armour plates, white helmet (the visor is glow)"""
    x, y, z = base
    k = scale
    box(B, (x, y + 0.55 * k, z - 0.15 * k), (0.95 * k, 1.1 * k, 0.7 * k), SUIT, mi, bevel=0.06)            # the torso
    box(B, (x, y + 0.75 * k, z - 0.45 * k), (0.8 * k, 0.8 * k, 0.35 * k), SUIT_LT, mi, bevel=0.05)         # the pack
    box(B, (x, y + 0.7 * k, z + 0.22 * k), (0.7 * k, 0.6 * k, 0.12 * k), GUN, mi)                         # the chest plate
    for s in (-1, 1):
        box(B, (x + s * 0.58 * k, y + 0.95 * k, z), (0.32 * k, 0.28 * k, 0.5 * k), RED_DK, mi, bevel=0.04)  # the shoulder pads
        box(B, (x + s * 0.45 * k, y + 0.55 * k, z + 0.5 * k), (0.22 * k, 0.22 * k, 0.85 * k), SUIT, mi)     # the arms forward
        box(B, (x + s * 0.32 * k, y - 0.15 * k, z + 0.35 * k), (0.3 * k, 0.32 * k, 0.9 * k), SUIT, mi)     # the thighs
        box(B, (x + s * 0.32 * k, y - 0.55 * k, z + 0.75 * k), (0.28 * k, 0.75 * k, 0.3 * k), SUIT_LT, mi)  # the shins
    if helmet:
        B.blob((x, -(z + 0.05 * k), y + 1.25 * k), (0.42 * k, 0.48 * k, 0.42 * k), 1, 1.0, WHITE, mi, amp=0.0, flat_bottom=False)
        box(B, (x, y + 1.58 * k, z - 0.05 * k), (0.12 * k, 0.12 * k, 0.6 * k), RED, mi)                     # the helmet crest stripe
        # cpintro13 rider kit: visor frame + chin guard, ear pods, a neck seal, gloves on the grips, forearm guards, elbow
        # pads, boots, a belt with a red buckle, a holster, twin air cylinders and a whip aerial on the pack
        box(B, (x, y + 1.42 * k, z + 0.33 * k), (0.72 * k, 0.26 * k, 0.1 * k), BLACK, mi)
        box(B, (x, y + 1.2 * k, z + 0.3 * k), (0.42 * k, 0.16 * k, 0.16 * k), GUN_DK, mi)
        for s in (-1, 1):
            box(B, (x + s * 0.43 * k, y + 1.3 * k, z), (0.1 * k, 0.24 * k, 0.26 * k), GUN, mi)
    box(B, (x, y + 1.08 * k, z - 0.05 * k), (0.4 * k, 0.14 * k, 0.4 * k), BLACK, mi)
    box(B, (x, y + 0.06 * k, z - 0.12 * k), (1.0 * k, 0.15 * k, 0.76 * k), BLACK_LT, mi)
    box(B, (x, y + 0.06 * k, z + 0.27 * k), (0.2 * k, 0.12 * k, 0.04 * k), RED, mi)
    box(B, (x + 0.52 * k, y - 0.1 * k, z + 0.1 * k), (0.12 * k, 0.4 * k, 0.24 * k), GUN_DK, mi)
    for s in (-1, 1):
        box(B, (x + s * 0.45 * k, y + 0.55 * k, z + 0.98 * k), (0.27 * k, 0.26 * k, 0.24 * k), BLACK_LT, mi)   # the gloves
        box(B, (x + s * 0.45 * k, y + 0.67 * k, z + 0.62 * k), (0.25 * k, 0.07 * k, 0.4 * k), GUN, mi)        # forearm guards
        box(B, (x + s * 0.47 * k, y + 0.6 * k, z + 0.18 * k), (0.26 * k, 0.26 * k, 0.16 * k), RED_DK, mi)     # elbow pads
        box(B, (x + s * 0.32 * k, y - 0.95 * k, z + 0.86 * k), (0.32 * k, 0.2 * k, 0.5 * k), BLACK, mi)       # boots
        box(B, (x + s * 0.32 * k, y - 0.3 * k, z + 0.8 * k), (0.3 * k, 0.24 * k, 0.08 * k), GUN, mi)          # knee guards
        cyly(B, (x + s * 0.2 * k, y + 0.45 * k, z - 0.68 * k), 0.12 * k, 0.12 * k, 0.7 * k, 6, STEEL, mi)     # air cylinders
    cyly(B, (x - 0.3 * k, y + 1.15 * k, z - 0.55 * k), 0.02, 0.015, 0.9 * k, 4, STEEL, mi)                      # the pack aerial


def figure_glow(B, mi, base, scale=1.0):
    x, y, z = base
    box(B, (x, y + 1.42 * scale, z + 0.38 * scale), (0.6 * scale, 0.16 * scale, 0.08 * scale), VISOR, mi)
    box(B, (x, y + 1.42 * scale, z + 0.40 * scale), (0.34 * scale, 0.07 * scale, 0.08 * scale), VISOR_HOT, mi)   # cpintro13: the visor's hot core (bloom)


# cpintro15: the crew-set shapes (see CREW above), shared with make_library_models_cpintro15.py (the glass parts)
GS_CANOPY15 = [(5.0, prof(2.6, 0.5, 1.3, 0.5)), (6.6, prof(2.9, 1.25, 1.2, 0.6)), (8.2, prof(2.5, 1.05, 1.0, 0.6)),
               (9.6, prof(1.6, 0.5, 0.85, 0.6)), (10.6, prof(0.6, 0.2, 0.75, 0.5))]
BOAT_SCREEN15 = [(0.6, [(-1.5, 1.4), (1.5, 1.4), (1.35, 2.8), (-1.35, 2.8)]), (1.6, [(-1.5, 1.4), (1.5, 1.4), (1.2, 1.7), (-1.2, 1.7)])]
CREW_AT = {"bike": [(0, 2.15, -0.9)], "gunship": [(0, 0.7, 7.75), (0, 0.8, 6.05)], "boat": [(0, 1.9, -0.75), (0, 1.95, 4.2)]}   # hips (CpiCraft.CREW)


# ---- detail helpers (cpintro13, USER 2026-12-26 again: "The ships chasing are still very primitive polish the models add
# more details"): vent grilles, hazard stripes (true diagonal panels), rivet rows, white decal plates, glass glints, muzzle
# brakes, rider kit. Everything stays plain faces + vertex colour (no textures).
TRIM = hx("#9AA1AC")        # light edge trim that catches the light along a silhouette
DECAL = hx("#E6E8EC")       # white decal / number plates
GRILLE = hx("#101114")      # the dark recess behind a grille
GLINT = hx("#A9CFE3")       # a streak of sky on glass
GLINT_HI = hx("#E4F4FC")
VISOR_HOT = hx("#FFC2A8")
CORE = hx("#EAFFFF")        # the white-hot core of an engine light (bloom)
STROBE = hx("#FFFFFF")


def face3(B, pts, col, mi, nrm):
    """one face through code points pts, turned so it faces the code direction nrm"""
    vs = [B.bm.verts.new(V(*p)) for p in pts]
    f = B.bm.faces.new(vs)
    f.normal_update()
    if f.normal.dot(V(*nrm)) < 0:
        f.normal_flip()
    B.tag([f], col, mi)
    return f


def _clip(poly, lo, hi):
    """clip a 2D convex polygon [(t, y)...] to lo <= t <= hi"""
    def cut(pts, keep, edge):
        out = []
        for i in range(len(pts)):
            a, b = pts[i], pts[(i + 1) % len(pts)]
            ia, ib = keep(a), keep(b)
            if ia: out.append(a)
            if ia != ib:
                t = (edge - a[0]) / (b[0] - a[0])
                out.append((edge, a[1] + (b[1] - a[1]) * t))
        return out
    p = cut(poly, lambda q: q[0] >= lo, lo)
    return cut(p, lambda q: q[0] <= hi, hi) if len(p) >= 3 else p


def stripes(B, o, u, v, w, h, n, mi, nrm, ca=None, cb=None, slant=0.8):
    """hazard stripes on a flat panel: corner o, w along code unit u, h along v, n diagonal ca stripes on a cb plate"""
    ca, cb = ca or HAZ_Y, cb or BLACK
    def P(t, y, d=0.0):
        return tuple(o[k] + u[k] * t + v[k] * y + nrm[k] * d for k in range(3))
    face3(B, [P(0, 0), P(w, 0), P(w, h), P(0, h)], cb, mi, nrm)
    s = w / (2.0 * n)
    sk = h * slant
    for k in range(-int(sk / (2 * s)) - 1, n + 1):
        a = k * 2 * s
        poly = _clip([(a, 0), (a + s, 0), (a + s + sk, h), (a + sk, h)], 0.0, w)
        if len(poly) >= 3:
            face3(B, [P(t, y, 0.012) for (t, y) in poly], ca, mi, nrm)


def vent_x(B, x, y, z, side, h, ln, n, mi):
    """a slatted vent grille on a +-x flank (side = +1 / -1): gunmetal frame, black recess, n light slats"""
    box(B, (x, y, z), (0.05, h + 0.14, ln + 0.14), GUN, mi)
    box(B, (x + side * 0.03, y, z), (0.05, h, ln), GRILLE, mi)
    for k in range(n):
        box(B, (x + side * 0.055, y - h / 2 + h * (k + 0.5) / n, z), (0.04, h / n * 0.38, ln * 0.94), STEEL, mi)


def vent_y(B, x, y, z, w, ln, n, mi):
    """a slatted vent on a top surface: frame, recess, n slats across z"""
    box(B, (x, y, z), (w + 0.14, 0.05, ln + 0.14), GUN, mi)
    box(B, (x, y + 0.03, z), (w, 0.05, ln), GRILLE, mi)
    for k in range(n):
        box(B, (x, y + 0.055, z - ln / 2 + ln * (k + 0.5) / n), (w * 0.94, 0.04, ln / n * 0.38), STEEL, mi)


def rivets(B, p0, p1, n, mi, s=0.07, col=None):
    """n small studs from code point p0 to p1"""
    for k in range(n):
        t = (k + 0.5) / n
        box(B, tuple(p0[i] + (p1[i] - p0[i]) * t for i in range(3)), (s, s, s), col or STEEL, mi)


def decal_x(B, x, y, z, side, h, ln, mi):
    """a white unit plate on a +-x flank with three dark code bars (no text)"""
    box(B, (x, y, z), (0.04, h, ln), DECAL, mi)
    for k in range(3):
        box(B, (x + side * 0.025, y - h * 0.05, z - ln * 0.3 + k * ln * 0.3), (0.04, h * 0.55, ln * 0.12), BLACK, mi)
    box(B, (x + side * 0.025, y + h * 0.36, z), (0.04, h * 0.12, ln * 0.8), RED, mi)


def glint(B, pts, wd, mi, col=None):
    """a thin streak lying on glass through code points [(x, y, z)...] (z increasing): the sky caught on a canopy"""
    secs = [(z, [(x - wd / 2, y), (x + wd / 2, y), (x + wd / 2, y + 0.025), (x - wd / 2, y + 0.025)]) for (x, y, z) in pts]
    loft(B, secs, col or GLINT, mi, caps=False)


def muzzle(B, c, r, mi):
    """a muzzle brake at code point c (barrel radius r, pointing +z): a ported sleeve, a black bore, side ports"""
    cylz(B, (c[0], c[1], c[2] - 0.05), r * 1.7, r * 1.6, 0.42, 8, GUN_DK, mi)
    cylz(B, (c[0], c[1], c[2] + 0.37), r * 0.75, r * 0.75, 0.02, 8, GRILLE, mi)
    for s in (-1, 1):
        box(B, (c[0] + s * r * 1.68, c[1], c[2] + 0.16), (0.03, r * 1.2, 0.12), GRILLE, mi)


def cross(B, c, r, mi, col=None):
    """an intake / duct stator cross (code point c, facing z)"""
    box(B, c, (r * 2, 0.06, 0.05), col or STEEL, mi)
    box(B, c, (0.06, r * 2, 0.05), col or STEEL, mi)


# ---- the hover-bike ------------------------------------------------------------------------------------------------------
@model
def lib_craft_bike_cpi12():
    B = Builder(); mi = vc(B, "bike")
    loft(B, [(-3.7, prof(1.7, 0.9, 0.85, 0.4)), (-2.2, prof(2.2, 1.25, 0.7, 0.4)), (0.2, prof(2.1, 1.3, 0.72, 0.4)),
             (2.4, prof(1.7, 1.05, 0.8, 0.45)), (4.0, prof(1.0, 0.7, 0.95, 0.5)), (5.3, prof(0.25, 0.22, 1.12, 0.5))], BLACK, mi)
    loft(B, [(-3.0, prof(1.5, 0.3, 2.0, 0.5)), (-1.2, prof(1.5, 0.35, 1.98, 0.5)), (0.2, prof(1.3, 0.25, 1.98, 0.5))], GUN, mi)   # the seat
    for s in (-1, 1):
        box(B, (s * 1.08, 1.32, -0.2), (0.05, 0.22, 5.4), RED, mi)                                      # the red flank stripe
        box(B, (s * 1.02, 1.08, 1.6), (0.05, 0.08, 2.4), BLACK_LT, mi)                                  # a seam
        emblem(B, (s * 1.06, 1.45, -2.4), s, 0.5, mi)
        # the engine pods: a cowl, an intake lip, a nozzle
        cylz(B, (s * 1.45, 0.9, -3.7), 0.55, 0.62, 3.2, 10, GUN_DK, mi)
        cylz(B, (s * 1.45, 0.9, -0.5), 0.62, 0.5, 0.6, 10, GUN, mi)
        cylz(B, (s * 1.45, 0.9, 0.1), 0.5, 0.36, 0.25, 10, BLACK, mi)                                   # the intake throat
        cylz(B, (s * 1.45, 0.9, -4.05), 0.42, 0.55, 0.35, 10, STEEL, mi, cap=False)                      # the nozzle
        box(B, (s * 1.12, 0.9, -1.8), (0.5, 0.25, 1.4), GUN, mi)                                        # the pod pylon
        box(B, (s * 1.45, 1.55, -2.2), (0.08, 0.5, 0.9), RED, mi)                                       # the pod's red fin tip
        # the dart guns under the nose
        cylz(B, (s * 0.72, 0.78, 1.8), 0.13, 0.13, 3.3, 6, STEEL, mi)
        cylz(B, (s * 0.72, 0.78, 1.5), 0.22, 0.2, 0.7, 6, GUN_DK, mi)
        # the rear fins (raked) and the skids
        box(B, (s * 0.55, 2.0, -3.25), (0.08, 0.9, 0.9), GUN, mi, yaw=0)
        box(B, (s * 0.7, 0.22, -0.6), (0.14, 0.12, 5.2), STEEL, mi)
        box(B, (s * 0.7, 0.48, 1.4), (0.1, 0.45, 0.12), STEEL, mi)
        box(B, (s * 0.7, 0.48, -2.6), (0.1, 0.45, 0.12), STEEL, mi)
        box(B, (s * 0.85, 2.25, 0.7), (0.28, 0.1, 0.12), STEEL, mi)                                     # the handlebar grips
    loft(B, [(0.5, [(-0.62, 2.0), (0.62, 2.0), (0.42, 2.25), (-0.42, 2.25)]), (1.9, [(-0.5, 1.75), (0.5, 1.75), (0.3, 2.65), (-0.3, 2.65)])], GLASS, mi)  # the fairing glass
    box(B, (0, 2.62, 1.86), (0.62, 0.06, 0.08), GLASS_HI, mi)
    box(B, (0, 1.2, 4.6), (0.5, 0.1, 0.8), RED, mi)                                                     # the nose cap
    cyly(B, (-0.35, 1.9, -3.4), 0.04, 0.02, 1.8, 4, STEEL, mi)                                         # the whip antenna
    box(B, (0, 1.62, -3.6), (0.9, 0.12, 0.25), HAZ_Y, mi)                                               # the tail hazard plate
    # cpintro13 detail pass 2: flank vents + seams + rivets, pod bands / intake stators / nozzle sleeves, pod decals, hazard
    # stripes on the tail face, belly armour, a handlebar + mirrors, lamp housings, muzzle brakes, the fairing frame + glint
    for s in (-1, 1):
        vent_x(B, s * 1.07, 1.02, 0.7, s, 0.34, 1.3, 4, mi)
        for z in (-1.1, 2.7):
            box(B, (s * 1.07, 1.05, z), (0.05, 0.52, 0.06), BLACK_LT, mi)
        rivets(B, (s * 1.1, 1.17, -3.0), (s * 1.1, 1.17, 2.0), 7, mi, s=0.06)
        box(B, (s * 1.08, 1.75, 0.3), (0.05, 0.05, 6.2), TRIM, mi)                                     # the shoulder trim line
        for z in (-3.0, -1.7):
            cylz(B, (s * 1.45, 0.9, z), 0.645, 0.645, 0.12, 10, STEEL, mi, cap=False)                    # pod bands
        cross(B, (s * 1.45, 0.9, 0.3), 0.38, mi)
        cylz(B, (s * 1.45, 0.9, -4.35), 0.5, 0.58, 0.32, 10, GUN_DK, mi, cap=False)                      # the nozzle sleeve
        cylz(B, (s * 1.45, 0.9, -4.0), 0.3, 0.3, 0.05, 10, GRILLE, mi)
        decal_x(B, s * 2.08, 0.95, -2.3, s, 0.34, 0.8, mi)
        box(B, (s * 0.75, 0.62, 0.0), (0.32, 0.07, 4.0), GUN_DK, mi)                                    # belly armour
        box(B, (s * 0.95, 2.52, 0.95), (0.05, 0.4, 0.05), STEEL, mi)                                    # mirror stalks + heads
        box(B, (s * 1.0, 2.72, 0.98), (0.24, 0.14, 0.05), BLACK_LT, mi)
        box(B, (s * 0.5, 1.02, 4.4), (0.34, 0.2, 0.1), GUN_DK, mi)                                      # headlamp housings
        muzzle(B, (s * 0.72, 0.78, 5.0), 0.13, mi)
        loft(B, [(0.5, [(s * 0.6, 2.0), (s * 0.68, 2.0), (s * 0.48, 2.27), (s * 0.4, 2.27)]),
                 (1.9, [(s * 0.48, 1.75), (s * 0.56, 1.75), (s * 0.36, 2.67), (s * 0.28, 2.67)])], GUN, mi)   # fairing frame posts
    stripes(B, (-0.62, 0.98, -3.73), (1, 0, 0), (0, 1, 0), 1.24, 0.5, 4, mi, (0, 0, -1))
    box(B, (0, 2.22, 0.7), (1.5, 0.08, 0.08), STEEL, mi)                                                # the handlebar
    glint(B, [(-0.3, 2.06, 0.62), (-0.08, 2.4, 1.25), (0.08, 2.62, 1.82)], 0.07, mi)
    box(B, (-0.35, 1.9, -3.4), (0.16, 0.12, 0.16), GUN_DK, mi)                                          # the antenna base
    if not CREW:   # cpintro15: the rider is a posable crew part now (CpiCraft.CREW.bike)
        figure(B, mi, (0, 2.15, -0.9), scale=0.95)
    B.finish("lib_craft_bike_cpi12", ao=0.35, top=0.3)


@model
def lib_craft_bike_glow_cpi12():
    B = Builder(); mi = vc(B, "bikeg")
    for s in (-1, 1):
        cylz(B, (s * 1.45, 0.9, -4.12), 0.36, 0.36, 0.08, 10, CYAN, mi)                                  # the exhausts
        box(B, (s * 0.5, 1.02, 4.45), (0.22, 0.1, 0.08), LAMP, mi)                                      # the twin headlamps
        box(B, (s * 0.95, 1.62, -3.62), (0.12, 0.12, 0.06), NAV_R, mi)                                  # the tail lights
    box(B, (0, 0.62, -0.6), (1.2, 0.06, 4.4), CYAN_DK, mi)                                              # the hover strip
    for s in (-1, 1):   # cpintro13: white-hot exhaust cores + a cyan halo ring (bloom), lamp cores, a dash screen, flank running lights
        cylz(B, (s * 1.45, 0.9, -4.2), 0.2, 0.2, 0.06, 10, CORE, mi)
        cylz(B, (s * 1.45, 0.9, -4.3), 0.5, 0.5, 0.04, 12, CYAN_DK, mi, cap=False)
        box(B, (s * 0.5, 1.02, 4.5), (0.1, 0.05, 0.06), STROBE, mi)
        box(B, (s * 1.09, 1.5, 1.2), (0.04, 0.05, 1.6), CYAN_DK, mi)
    box(B, (0, 2.08, 0.62), (0.5, 0.06, 0.2), CYAN_DK, mi)
    if not CREW:   # cpintro15
        figure_glow(B, mi, (0, 2.15, -0.9), scale=0.95)
    B.finish("lib_craft_bike_glow_cpi12", ao=0.0, top=0.0, bounce=0.4)


# ---- the gunship ---------------------------------------------------------------------------------------------------------
GS_FANS = ((-8.6, 0.4, 0.0), (8.6, 0.4, 0.0))


@model
def lib_craft_gunship_cpi12():
    B = Builder(); mi = vc(B, "gunship")
    loft(B, [(-8.5, prof(3.8, 2.6, -1.2, 0.45)), (-4.0, prof(5.2, 3.5, -1.7, 0.4)), (2.0, prof(5.4, 3.6, -1.75, 0.4)),
             (6.5, prof(4.4, 3.0, -1.5, 0.45)), (9.8, prof(2.6, 2.0, -1.0, 0.5)), (12.0, prof(0.8, 0.7, -0.4, 0.5))], BLACK, mi)
    if not CREW:
        loft(B, [(5.2, prof(2.6, 0.4, 1.3, 0.5)), (7.0, prof(2.8, 1.0, 1.2, 0.6)), (9.4, prof(1.8, 0.6, 0.85, 0.6)), (10.6, prof(0.6, 0.2, 0.75, 0.5))], GLASS, mi)  # the canopy
        for z in (7.3, 8.6):
            box(B, (0, 2.2 - (z - 7.3) * 0.35, z), (2.6, 0.1, 0.12), GUN, mi)                           # the canopy frames
    else:   # cpintro15: the canopy glass is its own translucent part (lib_craft_gunship_glass_cpi15); here its frames, the
        # cockpit tub, two seats, the instrument panel + side consoles, the pilot's stick and the gunner's trigger grips
        for z, y, w in ((5.05, 1.78, 2.5), (6.9, 2.44, 2.85), (8.45, 1.98, 2.3), (9.7, 1.36, 1.45)):
            box(B, (0, y, z), (w, 0.1, 0.12), GUN, mi)                                                   # canopy hoops
        loft(B, [(5.0, [(-0.07, 1.8), (0.07, 1.8), (0.07, 1.88), (-0.07, 1.88)]), (6.6, [(-0.07, 2.44), (0.07, 2.44), (0.07, 2.52), (-0.07, 2.52)]),
                 (8.2, [(-0.07, 2.05), (0.07, 2.05), (0.07, 2.13), (-0.07, 2.13)]), (9.6, [(-0.07, 1.35), (0.07, 1.35), (0.07, 1.43), (-0.07, 1.43)])], GUN, mi, caps=False)  # the spine rail
        for s in (-1, 1):
            loft(B, [(5.0, [(s * 1.28, 1.28), (s * 1.38, 1.28), (s * 1.38, 1.36), (s * 1.28, 1.36)]), (6.6, [(s * 1.43, 1.18), (s * 1.53, 1.18), (s * 1.53, 1.26), (s * 1.43, 1.26)]),
                     (8.2, [(s * 1.23, 0.98), (s * 1.33, 0.98), (s * 1.33, 1.06), (s * 1.23, 1.06)]), (9.6, [(s * 0.78, 0.83), (s * 0.88, 0.83), (s * 0.88, 0.91), (s * 0.78, 0.91)])], GUN, mi, caps=False)  # sill rails
            box(B, (s * 1.1, 1.22, 6.9), (0.28, 0.32, 2.6), GUN_DK, mi)                                 # side consoles
            for k in range(3):
                box(B, (s * 1.1, 1.4, 6.0 + k * 0.7), (0.2, 0.04, 0.3), BLACK_LT, mi)                   # their switch banks
        box(B, (0, 1.12, 7.1), (2.3, 0.2, 3.6), BLACK, mi)                                               # the tub floor
        for z in (7.75, 6.05):
            box(B, (0, 1.0, z - 0.55), (0.9, 1.3, 0.22), GUN_DK, mi)                                    # seat backs
            box(B, (0, 1.72, z - 0.6), (0.6, 0.3, 0.2), RED_DK, mi)                                     # head rests
        box(B, (0, 1.35, 8.75), (1.9, 0.42, 0.5), GUN_DK, mi)                                            # instrument panel
        box(B, (0, 1.58, 8.62), (1.6, 0.06, 0.32), BLACK_LT, mi)                                         # its hood
        cyly(B, (0, 1.0, 8.35), 0.06, 0.05, 0.55, 5, STEEL, mi); box(B, (0, 1.58, 8.35), (0.16, 0.2, 0.14), BLACK_LT, mi)   # the stick
        for s in (-1, 1):
            box(B, (s * 0.38, 1.42, 6.75), (0.12, 0.22, 0.12), BLACK_LT, mi)                            # the gunner's trigger grips
            box(B, (s * 0.38, 1.3, 6.75), (0.08, 0.16, 0.08), STEEL, mi)
        box(B, (0, 1.32, 6.75), (0.9, 0.12, 0.3), GUN_DK, mi)                                            # the harpoon fire-control bar
    loft(B, [(-8.4, prof(2.6, 2.0, -0.6, 0.5)), (-12.5, prof(1.5, 1.3, -0.1, 0.5)), (-16.0, prof(0.9, 0.9, 0.2, 0.5))], GUN_DK, mi)  # the tail boom
    for s in (-1, 1):
        box(B, (s * 1.0, 2.6, -14.6), (0.14, 3.6, 2.4), BLACK, mi, yaw=0)                               # twin fins (canted by placement)
        box(B, (s * 1.05, 4.1, -15.0), (0.16, 0.7, 1.6), RED, mi)                                       # their red tips
        emblem(B, (s * 1.1, 2.4, -14.4), s, 1.2, mi)
        box(B, (s * 2.2, 0.55, -15.0), (3.0, 0.14, 1.4), GUN, mi)                                       # the stabilisers
        # the flanks: the red stripe, intakes, panel seams, emblem
        box(B, (s * 2.72, 0.25, -1.0), (0.06, 0.55, 13.5), RED, mi)
        box(B, (s * 2.74, 0.25, -1.0), (0.06, 0.12, 13.5), RED_DK, mi)
        box(B, (s * 2.3, 1.2, 5.0), (0.8, 1.0, 1.6), BLACK_LT, mi, bevel=0.1)                           # the intakes
        box(B, (s * 2.45, 1.2, 5.85), (0.55, 0.75, 0.1), BLACK, mi)
        for z in (-6.0, -2.0, 2.0):
            box(B, (s * 2.72, -0.6, z), (0.06, 1.4, 0.08), BLACK_LT, mi)
        emblem(B, (s * 2.75, 1.0, -4.5), s, 1.1, mi)
        # the stub wing and the ducted lift fan (an open duct: outer wall, inner wall, rim; the rotor is its own file)
        fx = s * 8.6
        box(B, (s * 4.8, 0.1, 0.0), (5.0, 0.55, 3.0), GUN, mi, bevel=0.1)
        box(B, (s * 4.8, 0.4, 0.9), (5.0, 0.08, 0.3), RED, mi)
        cyly(B, (fx, -0.4, 0.0), 3.3, 3.3, 1.5, 16, GUN_DK, mi, cap=False)
        cyly(B, (fx, -0.4, 0.0), 2.95, 2.95, 1.5, 16, BLACK, mi, cap=False)
        cyly(B, (fx, 1.1, 0.0), 3.4, 2.9, 0.18, 16, STEEL, mi, cap=False)
        cyly(B, (fx, -0.4, 0.0), 0.5, 0.45, 1.2, 8, STEEL, mi)                                          # the fan hub
        for a in range(4):
            ang = a * math.pi / 2 + math.pi / 4
            box(B, (fx + math.cos(ang) * 1.7, 0.1, math.sin(ang) * 1.7), (0.14, 0.14, 2.6), GUN_DK, mi, yaw=-ang + math.pi / 2)  # the stator struts
        box(B, (fx, -0.1, 0.0), (6.8, 0.12, 0.3), BLACK, mi)
        # under the wing: the harpoon rail + harpoon, the missile pod
        box(B, (s * 4.2, -0.65, 1.2), (0.5, 0.35, 5.0), STEEL, mi)
        cylz(B, (s * 4.2, -1.05, -1.0), 0.22, 0.22, 4.2, 6, GUN, mi)
        cylz(B, (s * 4.2, -1.05, 3.2), 0.3, 0.0, 1.2, 6, WHITE, mi)                                    # the barbed head
        for b in (-1, 1):
            box(B, (s * 4.2 + b * 0.35, -1.05, 3.0), (0.5, 0.06, 0.4), STEEL, mi)
        cylz(B, (s * 5.8, -0.9, -1.4), 0.7, 0.7, 3.4, 8, BLACK_LT, mi)                                 # the missile pod
        for k in range(4):
            ang = k * math.pi / 2 + math.pi / 4
            cylz(B, (s * 5.8 + math.cos(ang) * 0.35, -0.9 + math.sin(ang) * 0.35, 1.95), 0.18, 0.18, 0.1, 6, RED, mi)
        # the landing skids
        box(B, (s * 1.9, -2.7, 1.0), (0.22, 0.2, 9.0), STEEL, mi)
        box(B, (s * 1.9, -2.2, 4.0), (0.16, 1.0, 0.16), STEEL, mi)
        box(B, (s * 1.9, -2.2, -2.5), (0.16, 1.0, 0.16), STEEL, mi)
        # the tail nozzles
        cylz(B, (s * 1.2, 0.3, -9.5), 0.55, 0.75, 1.2, 10, STEEL, mi, cap=False)
    panel_lines(B, -7.5, 4.0, 5, 1.86, 3.0, mi)
    box(B, (0, 1.95, -3.0), (1.4, 0.4, 3.0), GUN, mi, bevel=0.1)                                        # the dorsal spine housing
    cyly(B, (0, 2.3, -5.0), 0.05, 0.03, 2.2, 4, STEEL, mi); cyly(B, (0.5, 2.2, -1.5), 0.05, 0.03, 1.3, 4, STEEL, mi)   # antennae
    box(B, (0, -2.25, -1.5), (2.4, 1.0, 3.6), GUN_DK, mi, bevel=0.15)                                   # the mortar pod
    for k in range(3):
        cyly(B, (-0.7 + k * 0.7, -2.95, -1.5), 0.25, 0.25, 0.3, 6, BLACK, mi)
    B.blob((0, -9.2, -1.6), (0.9, 0.9, 0.8), 1, 1.0, GUN, mi, amp=0.0, flat_bottom=False)            # the chin turret
    for s in (-1, 1):
        cylz(B, (s * 0.3, -1.85, 9.4), 0.1, 0.1, 2.0, 5, STEEL, mi)
    box(B, (0, -0.75, 11.0), (1.0, 0.5, 0.8), GUN_DK, mi)                                               # the searchlight housing
    box(B, (0, 0.95, 10.9), (0.7, 0.1, 0.9), RED, mi)                                                   # the nose flash
    # cpintro13 detail pass 2: canopy glints, crew doors with hazard sills, rivet rows, a flank seam + trim, dorsal vents,
    # intake stators, exhaust sleeves, hazard-striped wing walks, duct safety grilles + rim studs, missile noses, harpoon
    # cable spools, unit plates, a satcom dish, a belly winch, muzzle brakes on the chin guns, the searchlight bezel
    if not CREW:   # cpintro15: (the glints ride on the glass part)
        glint(B, [(-0.85, 2.14, 6.3), (-0.55, 2.25, 7.0), (-0.25, 2.12, 8.0), (0.05, 1.74, 9.0)], 0.12, mi)
        glint(B, [(-0.45, 2.15, 6.6), (-0.25, 2.25, 7.1), (-0.05, 2.15, 7.9)], 0.05, mi, GLINT_HI)
    else:   # cpintro15: belly lamp housings (the lamps are in the glow part) - the underside read as a dark box from below
        for s in (-1, 1):
            box(B, (s * 1.3, -1.82, 2.0), (0.4, 0.12, 5.0), GUN, mi)
            box(B, (s * 4.2, -0.42, -1.6), (0.5, 0.1, 0.5), GUN, mi)
        box(B, (0, -1.6, 7.6), (0.8, 0.12, 1.2), GUN, mi)
    for s in (-1, 1):
        box(B, (s * 2.76, 0.35, 1.0), (0.05, 2.0, 1.8), GUN, mi)                                        # the crew door
        box(B, (s * 2.79, 0.75, 1.0), (0.04, 0.55, 0.8), GLASS, mi)
        box(B, (s * 2.8, 0.95, 0.85), (0.03, 0.08, 0.45), GLINT, mi)
        box(B, (s * 2.79, 0.2, 1.55), (0.04, 0.12, 0.3), STEEL, mi)                                     # the handle
        stripes(B, (s * 2.81, -0.78, 0.1), (0, 0, 1), (0, 1, 0), 1.8, 0.28, 5, mi, (s, 0, 0))
        rivets(B, (s * 2.75, 0.62, -7.0), (s * 2.75, 0.62, -0.2), 7, mi)
        rivets(B, (s * 2.75, 0.62, 2.2), (s * 2.75, 0.62, 5.0), 3, mi)
        box(B, (s * 2.73, -0.25, -1.0), (0.05, 0.05, 13.0), BLACK_LT, mi)
        box(B, (s * 2.4, 1.62, 0.5), (0.05, 0.05, 11.0), TRIM, mi)
        cross(B, (s * 2.45, 1.2, 5.92), 0.36, mi)
        cylz(B, (s * 1.2, 0.3, -10.1), 0.9, 0.8, 0.55, 10, GUN_DK, mi, cap=False)                       # exhaust sleeves
        cylz(B, (s * 1.2, 0.3, -9.4), 0.45, 0.45, 0.05, 10, GRILLE, mi)
        stripes(B, (s * 3.2, 0.4, -1.45), (0, 0, 1), (s, 0, 0), 2.0, 1.6, 4, mi, (0, 1, 0))
        fx = s * 8.6
        box(B, (fx, 1.22, 0.0), (6.0, 0.06, 0.08), STEEL, mi)                                           # duct safety grille
        box(B, (fx, 1.22, 0.0), (0.08, 0.06, 6.0), STEEL, mi)
        for a in range(10):
            ang = a * 2 * math.pi / 10
            box(B, (fx + math.cos(ang) * 3.15, 1.3, math.sin(ang) * 3.15), (0.12, 0.08, 0.12), TRIM, mi)
        for k in range(4):
            ang = k * math.pi / 2 + math.pi / 4
            cylz(B, (s * 5.8 + math.cos(ang) * 0.35, -0.9 + math.sin(ang) * 0.35, 2.0), 0.16, 0.0, 0.42, 6, RED, mi)   # missile noses
        cylx(B, (s * 4.2 - 0.25, -0.62, -1.8), 0.34, 0.34, 0.5, 8, GUN_DK, mi)                          # harpoon cable spool
        decal_x(B, s * 2.76, 1.05, 3.5, s, 0.42, 1.1, mi)
        box(B, (s * 1.08, 1.6, -14.6), (0.05, 0.05, 2.2), TRIM, mi)                                     # fin leading trim
        for fy in (1.3, 3.35):
            box(B, (s * 1.08, fy, -14.6), (0.05, 0.05, 2.3), BLACK_LT, mi)                              # fin panel seams
        box(B, (s * 1.08, 2.4, -13.55), (0.05, 2.2, 0.05), BLACK_LT, mi)
        decal_x(B, s * 1.09, 3.55, -13.9, s, 0.3, 0.9, mi)
        stripes(B, (s * 2.4, 0.63, -15.6), (0, 0, 1), (s, 0, 0), 1.2, 1.2, 3, mi, (0, 1, 0))           # stabiliser walk stripes
        rivets(B, (s * 0.52, 0.55, -15.5), (s * 1.24, 0.3, -9.0), 6, mi)                               # boom rivets
    vent_y(B, 0, 2.17, -3.0, 1.0, 2.2, 6, mi)
    cyly(B, (-0.9, 1.45, -6.2), 0.06, 0.06, 0.85, 4, STEEL, mi); cyly(B, (-0.9, 2.3, -6.2), 0.45, 0.38, 0.1, 10, WHITE, mi)   # satcom dish
    cyly(B, (0, -2.3, 4.6), 0.3, 0.3, 0.6, 8, GUN_DK, mi); cyly(B, (0, -3.3, 4.6), 0.04, 0.04, 1.0, 4, STEEL, mi)   # belly winch + cable
    box(B, (0, -3.4, 4.6), (0.35, 0.22, 0.12), HAZ_Y, mi)
    for s in (-1, 1):
        muzzle(B, (s * 0.3, -1.85, 11.2), 0.1, mi)
    cylz(B, (0, -0.75, 11.38), 0.55, 0.55, 0.06, 10, STEEL, mi, cap=False)                             # searchlight bezel
    B.finish("lib_craft_gunship_cpi12", ao=0.35, top=0.3)


@model
def lib_craft_gunship_glow_cpi12():
    B = Builder(); mi = vc(B, "gunshipg")
    for s in (-1, 1):
        cylz(B, (s * 1.2, 0.3, -9.55), 0.52, 0.52, 0.06, 10, CYAN, mi)                                   # the tail exhausts
        box(B, (s * 11.9, 0.45, 0.0), (0.22, 0.22, 0.4), NAV_R if s < 0 else NAV_G, mi)                 # nav lights on the duct rims
        box(B, (s * 1.05, 4.5, -15.0), (0.2, 0.2, 0.3), NAV_R, mi)                                      # fin beacons
    box(B, (0, -0.75, 11.42), (0.7, 0.32, 0.06), LAMP, mi)                                              # the searchlight lens
    if not CREW:   # cpintro15: (crew set: the panel's screens + console lights below)
        box(B, (0, 1.55, 6.2), (1.4, 0.06, 1.2), CYAN_DK, mi)                                           # the cockpit's instrument glow
    for s in (-1, 1):   # cpintro13: exhaust cores + halos, flank formation strips, door lamps, wingtip strobes, a belly strobe
        cylz(B, (s * 1.2, 0.3, -9.65), 0.28, 0.28, 0.06, 10, CORE, mi)
        cylz(B, (s * 1.2, 0.3, -10.12), 0.82, 0.82, 0.04, 12, CYAN_DK, mi, cap=False)
        box(B, (s * 2.76, 0.9, -3.0), (0.04, 0.07, 3.2), CYAN_DK, mi)
        box(B, (s * 2.81, 1.22, 1.0), (0.04, 0.1, 0.25), HAZ_Y, mi)
        box(B, (s * 5.0, 0.42, -1.5), (0.18, 0.12, 0.14), STROBE, mi)
    box(B, (0, -1.8, -4.0), (0.3, 0.1, 0.3), NAV_R, mi)
    box(B, (0, -0.75, 11.44), (0.3, 0.14, 0.05), STROBE, mi)                                            # the searchlight's hot spot
    if CREW:   # cpintro15: belly lamp strips + under-wing lamps + the lift ducts' cyan underglow rings, the cockpit's own panel
        for s in (-1, 1):
            box(B, (s * 1.3, -1.9, 2.0), (0.26, 0.05, 4.6), LAMP, mi)
            box(B, (s * 1.3, -1.92, 2.0), (0.1, 0.05, 4.2), STROBE, mi)
            box(B, (s * 4.2, -0.48, -1.6), (0.36, 0.05, 0.36), LAMP, mi)
            cyly(B, (s * 8.6, -0.46, 0.0), 2.92, 2.92, 0.08, 20, CYAN_DK, mi, cap=False)
            box(B, (s * 1.1, 1.39, 6.9), (0.06, 0.04, 2.2), CYAN_DK, mi)                               # console edge lights
        box(B, (0, -1.68, 7.6), (0.6, 0.05, 0.9), NAV_R, mi)                                             # the belly beacon
        box(B, (0, 1.5, 8.5), (1.5, 0.04, 0.05), CYAN, mi)                                               # the panel's screens
        for k in range(3):
            box(B, (-0.5 + k * 0.5, 1.45, 8.51), (0.36, 0.2, 0.04), CYAN_DK if k != 1 else VISOR, mi)
    B.finish("lib_craft_gunship_glow_cpi12", ao=0.0, top=0.0, bounce=0.4)


@model
def lib_craft_rotor_cpi12():
    """a three-blade lift rotor, radius 2.8, spinning about +Y at the origin"""
    B = Builder(); mi = vc(B, "rotor")
    for k in range(3):
        ang = k * 2 * math.pi / 3
        c = (math.cos(ang) * 1.45, 0.0, math.sin(ang) * 1.45)
        box(B, c, (2.7, 0.06, 0.42), GUN_DK, mi, yaw=-ang)
        box(B, (math.cos(ang) * 2.65, 0.04, math.sin(ang) * 2.65), (0.3, 0.07, 0.44), RED, mi, yaw=-ang)   # red tips
    cyly(B, (0, -0.1, 0), 0.35, 0.3, 0.3, 8, STEEL, mi)
    B.finish("lib_craft_rotor_cpi12", ao=0.1, top=0.3)


# ---- the jet boat --------------------------------------------------------------------------------------------------------
def boatsec(w, top, keel):
    hw = w / 2.0
    return [(0.0, keel), (hw * 0.82, keel + (top - keel) * 0.45), (hw, top), (-hw, top), (-hw * 0.82, keel + (top - keel) * 0.45)]


@model
def lib_craft_boat_cpi12():
    B = Builder(); mi = vc(B, "boat")
    loft(B, [(-6.6, boatsec(4.6, 1.3, -0.3)), (-3.0, boatsec(5.0, 1.35, -0.7)), (1.5, boatsec(5.0, 1.4, -0.8)),
             (5.0, boatsec(4.2, 1.55, -0.55)), (7.6, boatsec(2.4, 1.8, 0.0)), (9.2, boatsec(0.3, 2.0, 0.9))], BLACK, mi)
    loft(B, [(-6.5, prof(4.3, 0.12, 1.3, 0.2)), (6.6, prof(3.6, 0.12, 1.5, 0.2)), (8.6, prof(0.8, 0.12, 1.85, 0.2))], GUN, mi)   # the deck
    for s in (-1, 1):
        box(B, (s * 2.5, 0.95, -0.5), (0.06, 0.32, 11.0), RED, mi)                                      # the red sheer stripe
        box(B, (s * 2.15, 0.05, -0.5), (0.06, 0.1, 10.0), WHITE, mi)                                    # the chine line
        emblem(B, (s * 2.52, 0.55, 3.6), s, 0.7, mi)
        cylz(B, (s * 2.1, 1.75, -6.0), 0.07, 0.07, 10.5, 4, STEEL, mi)                                  # the deck rails
        for z in (-5.0, -1.0, 3.0):
            box(B, (s * 2.1, 1.6, z), (0.08, 0.35, 0.08), STEEL, mi)
        # the twin outboards: cowl, leg, intake grille
        box(B, (s * 1.2, 1.3, -7.0), (1.1, 1.3, 1.4), GUN_DK, mi, bevel=0.15)
        box(B, (s * 1.2, 2.0, -7.0), (1.0, 0.2, 1.2), RED, mi)
        box(B, (s * 1.2, -0.2, -7.2), (0.35, 1.6, 0.6), STEEL, mi)
        for k in range(3):
            box(B, (s * 1.2 + s * 0.56, 1.3, -6.6 - k * 0.3), (0.04, 0.8, 0.1), BLACK, mi)
    # the cabin: walls, raked windscreen glass, roof, the radar arch with dome and antenna
    if not CREW:
        box(B, (0, 2.1, -1.2), (3.2, 1.5, 3.6), GUN_DK, mi, bevel=0.12)
        loft(B, [(0.6, [(-1.5, 1.4), (1.5, 1.4), (1.35, 2.8), (-1.35, 2.8)]), (1.6, [(-1.5, 1.4), (1.5, 1.4), (1.2, 1.7), (-1.2, 1.7)])], GLASS, mi)
    else:   # cpintro15: an OPEN helm under a T-top (the pilot shows): waist-high side walls, a rear coaming, the dash with its
        # wheel + throttles, four roof posts; the windscreen glass is its own translucent part (lib_craft_boat_glass_cpi15)
        for s in (-1, 1):
            box(B, (s * 1.55, 1.95, -1.2), (0.14, 1.1, 3.6), GUN_DK, mi)                                # side walls
            box(B, (s * 1.55, 2.52, -1.2), (0.2, 0.06, 3.6), TRIM, mi)                                  # their capping
            for z in (0.5, -2.85):
                box(B, (s * 1.45, 2.51, z), (0.12, 2.22, 0.12), STEEL, mi)                              # T-top posts (roof raised to 3.7)
        box(B, (0, 1.8, -2.95), (3.2, 0.8, 0.14), GUN_DK, mi)                                            # rear coaming
        box(B, (0, 1.75, 0.35), (3.0, 0.7, 0.5), GUN_DK, mi)                                             # the dash
        box(B, (0, 2.12, 0.25), (2.4, 0.06, 0.4), BLACK_LT, mi)
        cylz(B, (0.0, 2.25, -0.05), 0.34, 0.34, 0.06, 12, BLACK, mi, cap=False)                           # the wheel rim
        cylz(B, (0.0, 2.25, -0.05), 0.06, 0.06, 0.3, 6, STEEL, mi)                                        # its column
        for k in range(2):
            box(B, (0.75 + k * 0.18, 2.2, 0.1), (0.07, 0.3, 0.07), RED if k == 0 else STEEL, mi)          # throttles
        box(B, (0, 1.6, -0.7), (0.5, 0.35, 0.5), BLACK_LT, mi)                                           # the helm pedestal
    box(B, (0, 3.7 if CREW else 2.92, -1.0), (3.4, 0.16, 4.2), BLACK_LT, mi)                              # (cpintro15: the T-top sits higher over the seated pilot)
    for s in (-1, 1):
        box(B, (s * 1.5, 3.9, -2.4), (0.22, 2.2, 0.3), STEEL, mi)
    box(B, (0, 5.0, -2.4), (3.2, 0.25, 0.4), STEEL, mi)
    B.blob((0, 2.4, 5.4), (0.55, 0.55, 0.35), 1, 1.0, WHITE, mi, amp=0.0, flat_bottom=True)             # the radar dome
    cyly(B, (1.1, 5.1, -2.4), 0.04, 0.02, 2.4, 4, STEEL, mi)
    box(B, (0, 5.2, -2.4), (1.6, 0.08, 0.2), RED, mi)                                                    # the radar bar
    # the bow net cannon: a pedestal, a drum magazine, the barrel, its shield
    cyly(B, (0, 1.5, 5.2), 0.45, 0.4, 0.8, 8, GUN_DK, mi)
    cylx(B, (-0.55, 2.55, 5.0), 0.55, 0.55, 1.1, 10, BLACK_LT, mi)
    cylz(B, (0, 2.6, 5.2), 0.22, 0.28, 2.8, 8, STEEL, mi)
    box(B, (0, 2.7, 5.6), (1.6, 0.9, 0.12), GUN, mi)
    box(B, (0, 2.6, 8.05), (0.62, 0.62, 0.1), RED, mi)                                                  # the muzzle ring
    # cpintro13 detail pass 2: spray rails + rub rail, cabin side windows with glints, unit plates, a windscreen mullion
    # and glints, roof vents, a life ring, deck crates with hazard tops, fuel cans, hazard stripes on the bow deck, the
    # gunner shield's sight slit, a muzzle brake, outboard grilles, cleats
    for s in (-1, 1):
        box(B, (s * 1.0, -0.3, 0.0), (0.14, 0.1, 8.0), GUN_DK, mi)
        box(B, (s * 1.62, 0.02, 0.0), (0.14, 0.1, 9.0), GUN_DK, mi)
        box(B, (s * 2.53, 1.38, 0.0), (0.12, 0.14, 13.0), BLACK_LT, mi)                                 # rub rail
        if not CREW:   # cpintro15: (open helm: no side windows)
            box(B, (s * 1.62, 2.32, -1.4), (0.04, 0.55, 2.3), GLASS, mi)                                # cabin side windows
            box(B, (s * 1.64, 2.32, -1.4), (0.03, 0.62, 0.08), GUN, mi)
            box(B, (s * 1.645, 2.45, -1.85), (0.03, 0.08, 0.7), GLINT, mi)
        decal_x(B, s * 1.63, 1.72, -1.9, s, 0.3, 1.2, mi)
        box(B, (s * 1.65, 1.75, 3.0), (0.2, 0.1, 0.35), STEEL, mi)                                      # cleats
        box(B, (s * 1.65, 1.75, -5.6), (0.2, 0.1, 0.35), STEEL, mi)
        for bx, by, sx, sy in ((0, 0.31, 0.86, 0.12), (0, -0.31, 0.86, 0.12), (0.43, 0, 0.12, 0.6), (-0.43, 0, 0.12, 0.6)):
            box(B, (s * 1.2 + bx, 1.2 + by, -7.74), (sx, sy, 0.1), GUN, mi)                             # jet nozzle bezels
        box(B, (s * 1.2, -1.05, -7.2), (0.9, 0.06, 1.0), GUN, mi)                                       # cavitation plates
        box(B, (s * 1.2, -1.35, -7.05), (0.08, 0.55, 0.7), GUN_DK, mi)                                  # skegs
        for z in (-4.2, -0.6, 3.0):
            box(B, (s * 2.3, 0.75, z), (0.05, 0.8, 0.06), BLACK_LT, mi)                                 # hull plate seams
    loft(B, [(0.6, [(-0.06, 2.78), (0.06, 2.78), (0.06, 2.86), (-0.06, 2.86)]), (1.6, [(-0.06, 1.68), (0.06, 1.68), (0.06, 1.76), (-0.06, 1.76)])], GUN, mi)
    if not CREW:   # cpintro15: (the windscreen glints ride on the glass part)
        loft(B, [(0.66, [(-1.0, 2.75), (-0.86, 2.75), (-0.86, 2.79), (-1.0, 2.79)]), (1.5, [(-0.5, 1.83), (-0.36, 1.83), (-0.36, 1.87), (-0.5, 1.87)])], GLINT, mi)
        loft(B, [(0.66, [(0.5, 2.75), (0.56, 2.75), (0.56, 2.79), (0.5, 2.79)]), (1.3, [(0.8, 2.05), (0.86, 2.05), (0.86, 2.09), (0.8, 2.09)])], GLINT_HI, mi)
    vent_y(B, 0.6, 3.8 if CREW else 3.02, -1.9, 1.0, 1.3, 5, mi)   # (cpintro15: on the raised roof)
    cylz(B, (-0.8, 2.1, -3.14), 0.5, 0.5, 0.14, 12, WHITE, mi)                                          # the life ring
    cylz(B, (-0.8, 2.1, -3.16), 0.27, 0.27, 0.16, 10, GUN_DK, mi)
    for a in range(4):
        ang = a * math.pi / 2 + math.pi / 4
        box(B, (-0.8 + math.cos(ang) * 0.39, 2.1 + math.sin(ang) * 0.39, -3.19), (0.16, 0.16, 0.05), RED, mi)
    box(B, (1.0, 1.85, -4.4), (1.1, 0.7, 1.0), GUN_DK, mi)                                              # deck crates
    stripes(B, (0.45, 2.21, -4.9), (1, 0, 0), (0, 0, 1), 1.1, 1.0, 3, mi, (0, 1, 0))
    box(B, (-1.1, 1.75, -4.6), (0.8, 0.5, 0.8), GUN, mi)
    box(B, (-1.1, 2.01, -4.6), (0.84, 0.04, 0.84), STEEL, mi)
    for k in range(2):
        box(B, (-0.4 + k * 0.42, 1.8, -5.6), (0.34, 0.6, 0.22), RED_DK, mi)                             # fuel cans
    stripes(B, (-0.9, 1.66, 5.95), (1, 0, 0), (0, 0, 1), 1.8, 0.6, 4, mi, (0, 1, 0))
    box(B, (0, 2.95, 5.68), (0.62, 0.1, 0.04), GRILLE, mi)                                              # the shield's sight slit
    muzzle(B, (0, 2.6, 7.6), 0.25, mi)
    if not CREW:   # cpintro15: (the pilot + gunner are posable crew parts: CpiCraft.CREW.boat)
        figure(B, mi, (0, 1.95, 4.2), scale=0.9)                                                        # the gunner
    B.finish("lib_craft_boat_cpi12", ao=0.35, top=0.3)


@model
def lib_craft_boat_glow_cpi12():
    B = Builder(); mi = vc(B, "boatg")
    box(B, (0, 5.0, -2.15), (0.9, 0.35, 0.08), LAMP, mi)                                                # the searchlight on the arch
    box(B, (-2.4, 1.9, 4.5), (0.12, 0.18, 0.18), NAV_R, mi); box(B, (2.4, 1.9, 4.5), (0.12, 0.18, 0.18), NAV_G, mi)
    for s in (-1, 1):
        box(B, (s * 1.2, 1.2, -7.72), (0.7, 0.5, 0.06), CYAN_DK, mi)                                    # the jet nozzles (cpintro13: CYAN -> CYAN_DK; the core blooms)
    box(B, (0, 2.0, 0.55), (2.4, 0.2, 0.08), CYAN_DK, mi)                                               # the dash glow
    for k in range(4):   # cpintro13: the arch light bar, jet cores, the searchlight hot spot, a mast strobe, deck lamps
        box(B, (-1.05 + k * 0.7, 5.16, -2.15), (0.3, 0.14, 0.08), LAMP, mi)
    for s in (-1, 1):
        box(B, (s * 1.2, 1.2, -7.76), (0.22, 0.12, 0.05), CORE, mi)
        box(B, (s * 1.62, 2.75, -3.02), (0.08, 0.1, 0.05), HAZ_Y, mi)
    box(B, (0, 5.0, -2.1), (0.4, 0.16, 0.05), STROBE, mi)
    box(B, (1.1, 7.5, -2.4), (0.12, 0.12, 0.12), STROBE, mi)
    if not CREW:   # cpintro15
        figure_glow(B, mi, (0, 2.0, -0.4), scale=0.95)
        figure_glow(B, mi, (0, 1.95, 4.2), scale=0.9)
    else:   # cpintro15: the helm's screens + the wheel hub light
        box(B, (0, 2.16, 0.28), (1.6, 0.04, 0.28), CYAN_DK, mi)
        box(B, (-0.7, 2.17, 0.3), (0.4, 0.04, 0.2), VISOR, mi)
        cylz(B, (0.0, 2.25, 0.02), 0.1, 0.1, 0.03, 8, CYAN, mi)
    B.finish("lib_craft_boat_glow_cpi12", ao=0.0, top=0.0, bounce=0.4)


# ---- the pursuit sub -----------------------------------------------------------------------------------------------------
@model
def lib_craft_sub_cpi12():
    B = Builder(); mi = vc(B, "sub")
    secs = []
    for z, r in ((-9.0, 0.4), (-7.5, 1.4), (-4.0, 2.2), (2.0, 2.4), (6.0, 2.1), (8.4, 1.3), (9.4, 0.3)):
        secs.append((z, ring(r, 12, sy=0.9)))
    loft(B, secs, BLACK, mi)
    for z in (-3.0, 0.5, 4.0):                                                                          # hull bands (seams)
        cylz(B, (0, 0, z), 2.42, 2.42, 0.12, 12, BLACK_LT, mi, cap=False)
    cylz(B, (0, 0, -6.2), 1.95, 2.25, 0.5, 12, RED, mi, cap=False)                                      # the red tail band
    # the sail: a lofted fin with viewports and a mast
    loft(B, [(-1.6, prof(1.2, 2.4, 1.6, 0.5)), (1.2, prof(1.4, 2.6, 1.6, 0.5)), (2.8, prof(0.5, 1.8, 1.6, 0.5))], GUN_DK, mi)
    box(B, (0, 4.25, -0.2), (1.0, 0.12, 2.8), RED, mi)
    for s in (-1, 1):
        box(B, (s * 1.75, 3.4, -0.2), (2.2, 0.12, 0.9), GUN, mi)                                        # the sail planes
        emblem(B, (s * 0.72, 3.0, -0.4), s, 0.8, mi)
        box(B, (s * 2.9, 0.0, 6.0), (2.0, 0.14, 1.0), GUN, mi)                                          # the bow planes
        box(B, (s * 2.0, 0.0, -8.0), (2.4, 0.14, 1.2), GUN_DK, mi)                                      # the cross tail (horizontal)
        box(B, (s * 3.15, 0.0, -8.0), (0.12, 0.8, 1.2), RED, mi)
        cylz(B, (s * 0.9, -0.9, 8.0), 0.22, 0.22, 1.0, 6, STEEL, mi)                                    # the harpoon tubes
    box(B, (0, 0.0, -8.0), (0.14, 4.2, 1.2), GUN_DK, mi)                                                # the cross tail (vertical)
    cyly(B, (0.3, 4.3, 0.3), 0.06, 0.04, 1.6, 4, STEEL, mi); cyly(B, (-0.3, 4.3, -0.4), 0.1, 0.1, 0.9, 6, STEEL, mi)   # the masts
    B.blob((0, -8.9, -1.6), (0.8, 0.9, 0.6), 1, 1.0, GUN, mi, amp=0.0, flat_bottom=True)              # the sonar chin
    box(B, (0, 2.1, 3.5), (1.2, 0.2, 2.0), BLACK_LT, mi)                                                # a hatch
    # cpintro13 detail pass 2: ballast vent rows, plating seams, a deck walkway, a hatch ring, viewport frames, sail unit
    # plates, hazard stripes on the bow planes, harpoon-tube muzzles, lamp housings, a prop shroud with stator struts, a
    # towed-array fairing and rivets along the red band
    for s in (-1, 1):
        for z, xv in ((-2.0, 2.12), (1.8, 2.24), (5.0, 2.06)):
            vent_x(B, s * xv, -0.75, z, s, 0.42, 1.3, 3, mi)
        box(B, (s * 1.25, 1.86, 0.5), (0.06, 0.06, 12.0), BLACK_LT, mi)
        box(B, (s * 0.6, 3.2, 1.05), (0.06, 0.48, 0.65), BLACK, mi)                                     # viewport frames
        decal_x(B, s * 0.71, 2.25, 0.3, s, 0.4, 0.9, mi)
        stripes(B, (s * 2.95, 0.08, 5.5), (s, 0, 0), (0, 0, 1), 0.95, 1.0, 3, mi, (0, 1, 0))
        muzzle(B, (s * 0.9, -0.9, 8.9), 0.22, mi)
        box(B, (s * 1.1, 0.6, 8.45), (0.6, 0.6, 0.2), GUN_DK, mi)
    box(B, (0, 2.18, -2.5), (1.0, 0.06, 6.0), GUN_DK, mi)                                               # deck walkway
    for k in range(6):
        box(B, (0, 2.22, -5.0 + k * 1.0), (0.9, 0.04, 0.08), STEEL, mi)
    cyly(B, (0, 2.15, -4.6), 0.55, 0.5, 0.14, 10, STEEL, mi)                                            # the hatch ring
    box(B, (0, 2.32, -4.6), (0.5, 0.06, 0.08), GUN_DK, mi)
    cylz(B, (0, 0, -9.8), 1.75, 1.65, 0.8, 14, GUN_DK, mi, cap=False)                                   # the prop shroud
    cylz(B, (0, 0, -9.82), 1.85, 1.85, 0.1, 14, RED, mi, cap=False)
    box(B, (0, 0, -9.84), (3.4, 0.12, 0.06), STEEL, mi)
    box(B, (0, 0, -9.84), (0.12, 3.4, 0.06), STEEL, mi)
    cylz(B, (2.0, -1.3, -6.0), 0.22, 0.22, 9.0, 6, GUN, mi)                                             # towed-array fairing
    for a in range(10):
        ang = a * 2 * math.pi / 10
        box(B, (math.cos(ang) * 2.2, math.sin(ang) * 1.98, -5.95), (0.1, 0.1, 0.1), STEEL, mi)
    B.finish("lib_craft_sub_cpi12", ao=0.35, top=0.3)


@model
def lib_craft_sub_glow_cpi12():
    B = Builder(); mi = vc(B, "subg")
    for s in (-1, 1):
        box(B, (s * 0.62, 3.2, 1.05), (0.12, 0.3, 0.45), CYAN, mi)                                      # the sail viewports
        box(B, (s * 1.1, 0.6, 8.6), (0.4, 0.4, 0.08), LAMP, mi)                                         # the bow searchlights
    box(B, (0, 4.95, 0.3), (0.16, 0.16, 0.16), NAV_R, mi)
    cylz(B, (0, 0, -9.08), 0.3, 0.3, 0.05, 8, CYAN_DK, mi)
    for s in (-1, 1):   # cpintro13: lamp cores, flank running lights, plane-tip lamps
        box(B, (s * 1.1, 0.6, 8.66), (0.18, 0.18, 0.05), STROBE, mi)
        box(B, (s * 2.3, 0.35, -0.5), (0.05, 0.07, 3.0), CYAN_DK, mi)
        box(B, (s * 3.9, 0.0, 6.0), (0.08, 0.1, 0.3), NAV_R if s < 0 else NAV_G, mi)
    B.finish("lib_craft_sub_glow_cpi12", ao=0.0, top=0.0, bounce=0.4)


@model
def lib_craft_prop_cpi12():
    """a five-blade propeller, radius 1.5, spinning about +Z at the origin"""
    B = Builder(); mi = vc(B, "prop")
    for k in range(5):
        ang = k * 2 * math.pi / 5
        bm = B.bm
        c, s = math.cos(ang), math.sin(ang)
        pts = [(0.25, -0.18), (1.5, -0.32), (1.5, 0.22), (0.25, 0.14)]
        vs = [bm.verts.new(V(c * r - s * t * 0.4, s * r + c * t * 0.4, t)) for (r, t) in pts]
        f = bm.faces.new(vs)
        B.tag([f], STEEL, mi)
        f2 = bm.faces.new(list(reversed([bm.verts.new(v.co) for v in vs])))
        B.tag([f2], STEEL, mi)
    cylz(B, (0, 0, -0.3), 0.35, 0.18, 0.7, 8, GUN, mi)
    B.finish("lib_craft_prop_cpi12", ao=0.1, top=0.3)


# ---- the hunter drone ----------------------------------------------------------------------------------------------------
DR_ARMS = 4
DR_R = 6.4


@model
def lib_craft_drone_cpi12():
    B = Builder(); mi = vc(B, "drone")
    loft(B, [(-3.4, prof(2.6, 1.8, -0.9, 0.5)), (-1.5, prof(4.0, 2.8, -1.4, 0.45)), (1.5, prof(4.0, 2.8, -1.4, 0.45)),
             (3.2, prof(2.8, 2.0, -1.0, 0.5)), (4.1, prof(1.4, 1.1, -0.55, 0.5))], BLACK, mi)
    box(B, (0, 1.45, 0.0), (2.6, 0.2, 4.2), GUN, mi, bevel=0.1)                                         # the armour top plate
    box(B, (0, 1.58, 0.0), (0.6, 0.08, 4.0), RED, mi)                                                   # the red spine stripe
    for s in (-1, 1):
        box(B, (s * 2.02, 0.0, 0.0), (0.06, 0.4, 3.2), RED, mi)
        emblem(B, (s * 2.03, 0.55, -1.2), s, 0.75, mi)
    for a in range(DR_ARMS):
        ang = a * math.pi / 2 + math.pi / 4
        cx, cz = math.cos(ang) * DR_R, math.sin(ang) * DR_R
        box(B, (math.cos(ang) * DR_R * 0.55, 0.2, math.sin(ang) * DR_R * 0.55), (DR_R * 0.75, 0.45, 0.7), GUN_DK, mi, yaw=-ang)   # the arm
        cyly(B, (cx, -0.5, cz), 2.25, 2.25, 1.0, 14, GUN, mi, cap=False)                                # the duct (outer)
        cyly(B, (cx, -0.5, cz), 1.95, 1.95, 1.0, 14, BLACK, mi, cap=False)                              # (inner)
        cyly(B, (cx, 0.5, cz), 2.3, 1.9, 0.12, 14, RED if a % 2 == 0 else STEEL, mi, cap=False)          # the rim
        cyly(B, (cx, -0.6, cz), 0.4, 0.35, 1.0, 6, STEEL, mi)                                           # the motor
        box(B, (cx, -1.6, cz), (0.12, 1.8, 0.12), STEEL, mi)                                            # the skid leg
    box(B, (0, -2.5, 0.0), (DR_R * 2.0, 0.1, 0.16), STEEL, mi)
    box(B, (0, -2.5, 0.0), (0.16, 0.1, DR_R * 2.0), STEEL, mi)
    # the sensor turret (front), the net launcher (belly), the antenna
    B.blob((0, -3.7, 0.1), (0.9, 0.8, 0.8), 1, 1.0, GUN, mi, amp=0.0, flat_bottom=False)
    cylz(B, (0, 0.1, 4.3), 0.5, 0.42, 0.35, 10, BLACK_LT, mi)
    box(B, (0, -1.65, 0.8), (1.6, 0.6, 2.0), GUN_DK, mi, bevel=0.08)
    for s in (-1, 1):
        cylz(B, (s * 0.45, -1.65, 1.7), 0.22, 0.22, 0.6, 6, STEEL, mi)
    cyly(B, (0.6, 1.5, -1.6), 0.05, 0.03, 1.8, 4, STEEL, mi)
    # cpintro13 detail pass 2: twin top vents, hazard-striped arms, duct rim studs, motor caps, a sensor bezel + side
    # cameras, net-launcher muzzles, flank unit plates, seams and rivets, a tail light bar housing
    for s in (-1, 1):
        vent_y(B, s * 0.85, 1.56, -0.9, 0.62, 1.3, 4, mi)
        decal_x(B, s * 2.04, -0.45, 1.0, s, 0.36, 0.9, mi)
        box(B, (s * 2.03, 0.5, 1.45), (0.05, 0.9, 0.06), BLACK_LT, mi)
        rivets(B, (s * 2.05, -0.85, -1.4), (s * 2.05, -0.85, 1.4), 5, mi, s=0.07)
        cylz(B, (s * 0.7, 0.1, 4.0), 0.16, 0.16, 0.3, 6, GUN_DK, mi)                                    # side cameras
        muzzle(B, (s * 0.45, -1.65, 2.25), 0.22, mi)
    cylz(B, (0, 0.1, 4.6), 0.55, 0.55, 0.08, 10, STEEL, mi, cap=False)                                 # the sensor bezel
    for a in range(DR_ARMS):
        ang = a * math.pi / 2 + math.pi / 4
        ca, sa = math.cos(ang), math.sin(ang)
        cx, cz = ca * DR_R, sa * DR_R
        stripes(B, (ca * 2.9 + sa * 0.3, 0.44, sa * 2.9 - ca * 0.3), (ca, 0, sa), (-sa, 0, ca), 1.2, 0.6, 3, mi, (0, 1, 0))
        cyly(B, (cx, 0.4, cz), 0.3, 0.2, 0.18, 6, RED if a % 2 == 0 else GUN, mi)                       # motor caps
        for k in range(8):
            b = k * 2 * math.pi / 8
            box(B, (cx + math.cos(b) * 2.1, 0.64, cz + math.sin(b) * 2.1), (0.12, 0.06, 0.12), TRIM, mi)
    box(B, (0, 0.4, -3.45), (1.6, 0.3, 0.08), GUN_DK, mi)
    B.finish("lib_craft_drone_cpi12", ao=0.35, top=0.3)


@model
def lib_craft_drone_glow_cpi12():
    B = Builder(); mi = vc(B, "droneg")
    cylz(B, (0, 0.1, 4.62), 0.32, 0.32, 0.06, 10, NAV_R, mi)                                            # the sensor eye
    for a in range(DR_ARMS):
        ang = a * math.pi / 2 + math.pi / 4
        cx, cz = math.cos(ang) * DR_R, math.sin(ang) * DR_R
        cyly(B, (cx, -0.6, cz), 1.9, 1.9, 0.05, 12, CYAN_DK, mi)                                        # the duct glow
        box(B, (math.cos(ang) * (DR_R + 2.3), 0.5, math.sin(ang) * (DR_R + 2.3)), (0.22, 0.22, 0.22), (NAV_R if cx < 0 else NAV_G), mi)
    box(B, (0.6, 3.35, -1.6), (0.14, 0.14, 0.14), NAV_R, mi)                                             # the antenna tip
    cylz(B, (0, 0.1, 4.66), 0.14, 0.14, 0.05, 8, VISOR_HOT, mi)                                         # cpintro13: the eye's hot core,
    for s in (-1, 1):                                                                                   # camera lenses, the tail bar
        cylz(B, (s * 0.7, 0.1, 4.3), 0.09, 0.09, 0.04, 6, NAV_R, mi)
    box(B, (0, 0.4, -3.5), (1.3, 0.12, 0.05), NAV_R, mi)
    B.finish("lib_craft_drone_glow_cpi12", ao=0.0, top=0.0, bounce=0.4)


@model
def lib_craft_drone_lod_cpi12():
    """the swarm drone (far / many): the pod, four arms, four lit duct discs - one file, glow colours baked bright"""
    B = Builder(); mi = vc(B, "dronel")
    box(B, (0, 0, 0.3), (3.6, 2.4, 6.4), BLACK, mi, bevel=0.3)
    box(B, (0, 1.25, 0.3), (0.6, 0.1, 5.0), RED, mi)
    for a in range(DR_ARMS):
        ang = a * math.pi / 2 + math.pi / 4
        cx, cz = math.cos(ang) * DR_R, math.sin(ang) * DR_R
        box(B, (math.cos(ang) * DR_R * 0.55, 0.2, math.sin(ang) * DR_R * 0.55), (DR_R * 0.75, 0.4, 0.6), GUN_DK, mi, yaw=-ang)
        cyly(B, (cx, -0.4, cz), 2.2, 2.2, 0.8, 8, GUN, mi)
        cyly(B, (cx, 0.42, cz), 1.8, 1.8, 0.04, 8, CYAN, mi)
    box(B, (0, 0.1, 3.55), (0.6, 0.6, 0.1), NAV_R, mi)
    B.finish("lib_craft_drone_lod_cpi12", ao=0.25, top=0.3, bounce=0.1)


# ---- run -----------------------------------------------------------------------------------------------
LIMIT = 60000   # (each file under 64 KB: a bigger model is written as name, name_b, name_c ... at the same origin)


def export_parts(name):
    p, tris = export(name)
    size = os.path.getsize(p)
    if size <= LIMIT:
        return [(name, p, tris)]
    os.remove(p)
    src = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]
    n = len(src.data.polygons)
    k = int(math.ceil(size / (LIMIT * 0.88)))
    out = []
    for i in range(k):
        a, b = n * i // k, n * (i + 1) // k
        bm = bmesh.new(); bm.from_mesh(src.data); bm.faces.ensure_lookup_table()
        bmesh.ops.delete(bm, geom=[f for j, f in enumerate(bm.faces) if j < a or j >= b], context="FACES_ONLY")
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
        nm = name if i == 0 else name.replace("_cpi12", "_%s_cpi12" % "bcdefg"[i - 1])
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


manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_cpintro12.py", "seed": SEED,
            "units": "code units of the cinematic, +Z forward", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    for nm, p, tris in export_parts(name):
        manifest["assets"][nm] = {"faces": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_cpintro12_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
