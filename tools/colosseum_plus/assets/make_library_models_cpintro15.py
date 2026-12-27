# COLOSSEUM+ asset library (CPLUS-INTRO-15, 2026-12-26, "-- cpintro15"): THE HUNTER CREW - ORIGINAL posable pilot / rider /
# gunner parts for the hunter craft (src/colosseum/plus/intro/CpiCraft.lua draws them inside each craft at CREW_AT and poses
# them: lean, steer, aim, point, shout, look). USER 2026-12-26: "A close-up of each vehicle in its chase and an enemy driving
# it : the camera rarely lets them fill the frame". Cipher-hunter look of the craft set: black suit, gunmetal armour, dark-red
# shoulder / elbow pads, a white helmet with a red crest, a black visor frame round a red-glowing visor, the hunters' red-eye
# mark on both helmet sides and the chest plate.
#   * lib_crew_seat_cpi15        the seated legs (pelvis, thighs, knee guards, shins, boots, holster); origin = the hips
#   * lib_crew_torso_cpi15       the torso on the hips (belt, harness, chest plate, pack + air cylinders, shoulder pads, the
#                                LEFT arm reaching forward-down to the controls); its neck at (0, 1.05, 0.02), the right
#                                shoulder joint at (-0.5, 0.88, 0.02)
#   * lib_crew_head_cpi15        the helmet on the neck (origin = the neck base): visor frame, crest, chin guard, ear pods,
#                                side marks, aerial; lib_crew_head_glow_cpi15 = the visor + the marks' red eyes (emissive)
#   * lib_crew_arm_cpi15         the RIGHT arm (origin = the shoulder joint, pointing +Z): upper arm, elbow pad, forearm with
#                                its guard, the glove with the index finger out (steer / trigger / point by aim)
#   * lib_craft_gunship_glass_cpi15 / lib_craft_boat_glass_cpi15   the gunship's canopy and the boat's windscreen as their
#                                own (translucent) parts, with sky glints; the craft bodies (make_library_models_cpintro12.py
#                                CREW = True) have frames / cockpit tub / open helm instead of opaque glass
# Units: the craft set's code units at crew scale 1 (CpiCraft.CREW scales them per craft): +Z forward, +Y up, +X = the crew's
# left. Seeded, original geometry from code; no disc data, no reference image.
#   blender.exe -b --factory-startup --python make_library_models_cpintro15.py -- <outdir> [name,name,...]
import os, sys, json
_here = os.path.dirname(os.path.abspath(__file__))
_src12 = open(os.path.join(_here, "make_library_models_cpintro12.py"), encoding="utf-8").read()
__file__ = os.path.join(_here, "make_library_models_cpintro12.py")
exec(_src12.split("# ---- the hover-bike")[0])   # the craft set's palette, Builder, helpers, GS_CANOPY15 / BOAT_SCREEN15
__file__ = os.path.join(_here, "make_library_models_cpintro15.py")
MODELS.clear()
GLASS_T = hx("#4C7A98")   # the translucent glass parts: lighter than the old opaque GLASS (CpiCraft draws them at ~0.35 alpha)


def seg(B, p0, p1, w, h, col, mi, up=(0.0, 1.0, 0.0)):
    """a box of section w x h running from code point p0 to p1 (limbs, straps)"""
    a, b = Vector(p0), Vector(p1)
    d = (b - a).normalized()
    u = Vector(up).cross(d)
    if u.length < 1e-4:
        u = Vector((1.0, 0.0, 0.0)).cross(d)
    u.normalize()
    v = d.cross(u).normalized()
    vs = []
    for p in (a, b):
        for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            q = p + u * (sx * w / 2.0) + v * (sy * h / 2.0)
            vs.append(B.bm.verts.new(V(q.x, q.y, q.z)))
    fs = []
    for t in ((0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)):
        fs.append(B.bm.faces.new([vs[i] for i in t]))
    bmesh.ops.recalc_face_normals(B.bm, faces=fs)
    B.tag(fs, col, mi)
    return fs


def arc_boxes(B, y, r, z0, h, th, n, spread, col, mi):
    """n thin boxes round the front of the helmet (a curved visor / frame): radius r about (0, y, z0), +-spread rad"""
    for i in range(n):
        a = -spread + 2 * spread * i / max(1, n - 1)
        w = 2 * r * math.sin(spread / max(1, n - 1)) * 1.15
        box(B, (math.sin(a) * r, y, z0 + math.cos(a) * r), (w, h, th), col, mi, yaw=a)


@model
def lib_crew_seat_cpi15():
    B = Builder(); mi = vc(B, "crewseat")
    box(B, (0, -0.02, 0.0), (0.9, 0.22, 0.6), SUIT, mi)                                                 # the pelvis
    for s in (-1, 1):
        seg(B, (s * 0.25, -0.05, 0.05), (s * 0.27, -0.1, 0.8), 0.3, 0.3, SUIT, mi)                        # thighs
        box(B, (s * 0.27, -0.06, 0.88), (0.3, 0.26, 0.08), GUN, mi)                                       # knee guards
        seg(B, (s * 0.27, -0.12, 0.84), (s * 0.27, -0.85, 0.94), 0.26, 0.26, SUIT_LT, mi)                 # shins
        box(B, (s * 0.27, -0.5, 0.99), (0.22, 0.4, 0.04), GUN_DK, mi)                                     # shin plates
        box(B, (s * 0.27, -0.93, 1.02), (0.3, 0.2, 0.5), BLACK, mi)                                       # boots
        box(B, (s * 0.27, -1.0, 1.02), (0.32, 0.06, 0.52), BLACK_LT, mi)                                  # their soles
        box(B, (s * 0.42, -0.08, 0.45), (0.04, 0.2, 0.5), RED_DK, mi)                                     # a red side seam
    box(B, (0.5, -0.12, 0.15), (0.12, 0.38, 0.24), GUN_DK, mi)                                            # the holster
    box(B, (0.5, 0.02, 0.15), (0.14, 0.08, 0.2), BLACK_LT, mi)
    B.finish("lib_crew_seat_cpi15", ao=0.3, top=0.3)


@model
def lib_crew_torso_cpi15():
    B = Builder(); mi = vc(B, "crewtorso")
    box(B, (0, 0.08, 0.0), (0.95, 0.16, 0.6), BLACK_LT, mi)                                              # the belt
    box(B, (0, 0.08, 0.31), (0.2, 0.12, 0.04), RED, mi)                                                   # its red buckle
    for s in (-1, 1):
        box(B, (s * 0.36, 0.08, 0.31), (0.14, 0.12, 0.06), GUN_DK, mi)                                    # belt pouches
    box(B, (0, 0.34, 0.0), (0.82, 0.4, 0.55), SUIT, mi)                                                   # the abdomen
    box(B, (0, 0.73, 0.0), (1.0, 0.52, 0.62), SUIT, mi)                                                   # the chest
    box(B, (0, 0.73, 0.33), (0.8, 0.46, 0.08), GUN, mi)                                                   # the chest plate
    box(B, (0, 0.9, 0.375), (0.8, 0.06, 0.03), RED, mi)                                                   # its red stripe
    box(B, (0, 0.66, 0.37), (0.26, 0.26, 0.03), BLACK, mi)                                                # the hunters' mark
    box(B, (0, 0.66, 0.385), (0.16, 0.16, 0.03), RED, mi, yaw=0)
    box(B, (0, 0.66, 0.4), (0.06, 0.06, 0.02), BLACK_LT, mi)
    for s in (-1, 1):
        seg(B, (s * 0.3, 1.0, 0.33), (s * 0.18, 0.18, 0.33), 0.09, 0.035, BLACK, mi, up=(0, 0, 1))      # harness straps
        box(B, (s * 0.6, 0.95, 0.0), (0.36, 0.28, 0.54), RED_DK, mi)                                      # shoulder pads
        box(B, (s * 0.6, 1.1, 0.0), (0.32, 0.04, 0.5), GUN, mi)                                           # their trim
        box(B, (s * 0.79, 0.92, 0.0), (0.04, 0.2, 0.44), TRIM, mi)
        box(B, (s * 0.5, 0.5, 0.0), (0.04, 0.5, 0.5), SUIT_LT, mi)                                        # side panels
        cyly(B, (s * 0.2, 0.32, -0.64), 0.11, 0.11, 0.64, 8, STEEL, mi)                                   # air cylinders
        cyly(B, (s * 0.2, 0.96, -0.64), 0.06, 0.04, 0.1, 6, GUN_DK, mi)                                   # their valves
    box(B, (0, 0.63, -0.43), (0.78, 0.7, 0.3), SUIT_LT, mi)                                               # the pack
    box(B, (0, 0.82, -0.585), (0.5, 0.18, 0.04), RED_DK, mi)
    vent_y(B, 0.0, 0.99, -0.43, 0.5, 0.2, 3, mi)
    cyly(B, (-0.3, 0.97, -0.52), 0.02, 0.012, 0.8, 4, STEEL, mi)                                          # the whip aerial
    box(B, (0, 1.02, 0.02), (0.46, 0.12, 0.42), BLACK, mi)                                                # the collar seal
    # the LEFT arm, fixed to the torso, reaching forward-down to the controls (the right arm is its own part)
    seg(B, (0.5, 0.88, 0.02), (0.53, 0.55, 0.42), 0.22, 0.22, SUIT, mi)
    box(B, (0.53, 0.55, 0.42), (0.26, 0.24, 0.2), RED_DK, mi)                                             # elbow pad
    seg(B, (0.53, 0.55, 0.42), (0.45, 0.5, 0.92), 0.2, 0.2, SUIT, mi)
    seg(B, (0.53, 0.62, 0.5), (0.46, 0.58, 0.86), 0.21, 0.05, GUN, mi)                                    # forearm guard
    box(B, (0.45, 0.5, 1.01), (0.26, 0.24, 0.22), BLACK_LT, mi)                                           # the glove
    box(B, (0.45, 0.5, 0.86), (0.24, 0.24, 0.06), RED_DK, mi)                                             # its cuff
    B.finish("lib_crew_torso_cpi15", ao=0.3, top=0.3)


@model
def lib_crew_head_cpi15():
    B = Builder(); mi = vc(B, "crewhead")
    cyly(B, (0, -0.02, 0.0), 0.15, 0.15, 0.22, 8, BLACK, mi)                                              # the neck
    B.blob((0, -0.02, 0.42), (0.4, 0.44, 0.42), 1, 1.0, WHITE, mi, amp=0.0, flat_bottom=False)           # the helmet shell
    box(B, (0, 0.84, -0.02), (0.11, 0.08, 0.62), RED, mi)                                                 # the crest
    box(B, (0, 0.8, -0.02), (0.2, 0.04, 0.66), GUN_DK, mi)
    arc_boxes(B, 0.42, 0.45, 0.02, 0.3, 0.06, 7, 0.95, BLACK, mi)                                         # the visor frame
    arc_boxes(B, 0.2, 0.36, 0.04, 0.16, 0.08, 5, 0.7, GUN_DK, mi)                                         # the chin guard
    box(B, (0, 0.13, 0.4), (0.12, 0.1, 0.1), RED_DK, mi)                                                  # its breather
    for s in (-1, 1):
        box(B, (s * 0.41, 0.4, -0.02), (0.1, 0.26, 0.28), GUN, mi)                                       # ear pods
        emblem(B, (s * 0.44, 0.44, -0.02), s, 0.2, mi)                                                   # the red-eye mark
        box(B, (s * 0.3, 0.7, -0.28), (0.04, 0.04, 0.3), TRIM, mi)                                       # shell trim
    cyly(B, (-0.4, 0.5, -0.12), 0.02, 0.012, 0.45, 4, STEEL, mi)                                         # the helmet aerial
    B.finish("lib_crew_head_cpi15", ao=0.25, top=0.35)


@model
def lib_crew_head_glow_cpi15():
    B = Builder(); mi = vc(B, "crewheadg")
    arc_boxes(B, 0.42, 0.49, 0.02, 0.17, 0.03, 7, 0.85, VISOR, mi)                                        # the visor
    arc_boxes(B, 0.43, 0.51, 0.02, 0.06, 0.02, 5, 0.5, VISOR_HOT, mi)                                     # its hot core (bloom)
    for s in (-1, 1):
        box(B, (s * 0.55, 0.44, -0.02), (0.03, 0.06, 0.06), VISOR, mi)                                    # the marks' red eyes
    B.finish("lib_crew_head_glow_cpi15", ao=0.0, top=0.0, bounce=0.4)


@model
def lib_crew_arm_cpi15():
    B = Builder(); mi = vc(B, "crewarm")
    seg(B, (0, 0, 0), (0, -0.08, 0.48), 0.22, 0.22, SUIT, mi)                                            # upper arm
    box(B, (0, -0.08, 0.48), (0.25, 0.25, 0.2), RED_DK, mi)                                               # elbow pad
    seg(B, (0, -0.08, 0.48), (0, 0.0, 0.95), 0.2, 0.2, SUIT, mi)                                         # forearm
    seg(B, (0, 0.08, 0.56), (0, 0.11, 0.88), 0.21, 0.05, GUN, mi)                                        # forearm guard
    box(B, (0, 0.0, 0.92), (0.24, 0.24, 0.06), RED_DK, mi)                                               # cuff
    box(B, (0, 0.0, 1.04), (0.26, 0.24, 0.22), BLACK_LT, mi)                                             # the glove
    box(B, (-0.06, 0.04, 1.23), (0.07, 0.07, 0.2), BLACK_LT, mi)                                         # the index finger
    box(B, (0.11, 0.05, 1.1), (0.07, 0.07, 0.13), BLACK_LT, mi)                                          # the thumb
    box(B, (0.04, -0.04, 1.17), (0.16, 0.12, 0.08), BLACK, mi)                                           # the curled fingers
    B.finish("lib_crew_arm_cpi15", ao=0.3, top=0.3)


@model
def lib_craft_gunship_glass_cpi15():
    B = Builder(); mi = vc(B, "gsglass")
    loft(B, GS_CANOPY15, GLASS_T, mi)
    glint(B, [(-0.7, 1.83, 5.1), (-0.6, 2.47, 6.6), (-0.45, 2.07, 8.2), (-0.25, 1.37, 9.6)], 0.12, mi)
    glint(B, [(-0.35, 1.83, 5.2), (-0.3, 2.48, 6.6), (-0.22, 2.08, 8.0)], 0.05, mi, GLINT_HI)
    glint(B, [(0.55, 2.47, 6.8), (0.45, 2.07, 8.2)], 0.06, mi)
    B.finish("lib_craft_gunship_glass_cpi15", ao=0.0, top=0.35)


@model
def lib_craft_boat_glass_cpi15():
    B = Builder(); mi = vc(B, "bglass")
    loft(B, BOAT_SCREEN15, GLASS_T, mi)
    loft(B, [(0.66, [(-1.0, 2.75), (-0.86, 2.75), (-0.86, 2.79), (-1.0, 2.79)]), (1.5, [(-0.5, 1.83), (-0.36, 1.83), (-0.36, 1.87), (-0.5, 1.87)])], GLINT, mi)
    loft(B, [(0.66, [(0.5, 2.75), (0.56, 2.75), (0.56, 2.79), (0.5, 2.79)]), (1.3, [(0.8, 2.05), (0.86, 2.05), (0.86, 2.09), (0.8, 2.09)])], GLINT_HI, mi)
    B.finish("lib_craft_boat_glass_cpi15", ao=0.0, top=0.35)


# ---- run (every part is far under the 64 KB file limit: no splitting) -----------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_cpintro15.py",
            "units": "code units of the cinematic, +Z forward; crew at scale 1", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"faces": tris, "bytes": os.path.getsize(p)}
    print("EXPORTED", name, os.path.getsize(p), "bytes", tris, "faces")
with open(os.path.join(OUT, "library_cpintro15_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
