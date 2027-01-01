# COLOSSEUM+ asset library (RK1, 2026-12-31; user: "Add some areas that require having a pokemon chop trees down to access as well"): ORIGINAL
# models (no disc data, no game art): WOOD BARS, a way between two rocks closed by standing and fallen trees (road/RoadMore1 "woodbar"), ~92 u wide:
#   * lib_wood_bar_rk1        dry dead wood (desert, canyon)      * lib_wood_bar_green_rk1  mossy trunks, leaves, ferns (green roads)
#   * lib_wood_bar_snow_rk1   grey trunks under snow (ice road)
# Helpers = make_library_models_fos1.py's (tube, blob, preview). Fronts face -Y.
#   blender.exe -b --factory-startup --python make_library_models_rk1.py -- <outdir> [name,name,...]
import os, sys
_h9 = os.path.dirname(os.path.abspath(__file__))
_s9 = open(os.path.join(_h9, "make_library_models_fos1.py"), encoding="utf-8").read()
exec(_s9.split("def shell(B")[0])
_RUN = _RUN.replace("make_library_models_fos1.py", "make_library_models_rk1.py").replace("library_fos1_manifest", "library_rk1_manifest")
MODELS.clear()


def mix(a, b, t): return tuple(a[i] + (b[i] - a[i]) * t for i in range(3)) + (1,)


def trunk(B, a, b, r0, r1, bark, mi, rnd, seg=8, bend=3.0, stubs=3, leaf=None, cap=None):
    """a trunk from a to b: swollen foot, bent, knotted, with broken branch stubs (and leaves on them); cap = snow / moss lying on its back"""
    a, b = Vector(a), Vector(b); d = b - a; n = 7; w = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-0.3, 0.6))) * bend
    P = [a + d * (i / n) + w * math.sin(math.pi * i / n) + Vector((rnd.uniform(-.5, .5), rnd.uniform(-.5, .5), rnd.uniform(-.5, .5))) for i in range(n + 1)]
    R = [(r0 + (r1 - r0) * i / n) * (1.28 if i == 0 else 1.0) * rnd.uniform(0.92, 1.1) for i in range(n + 1)]
    tube(B, P, R, seg, lambda i: mix(bark[0], bark[1], rnd.random()), mi)
    u = d.normalized()
    for k in range(stubs):
        t = rnd.uniform(0.3, 0.92); i = int(t * n); p = P[i]; s = u.cross(Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(0.1, 1)))).normalized()
        if s.z < -0.2: s = -s
        L = rnd.uniform(6, 15) * (r0 / 5) ** 0.5; q = p + (s * 0.85 + u * 0.4).normalized() * L; m = (p + q) / 2 + Vector((0, 0, 1.4))
        tube(B, [p, m, q], [R[i] * 0.42, R[i] * 0.3, R[i] * 0.1], 6, bark[0], mi)
        if leaf:
            for j in range(2): B.blob(tuple(q + Vector((rnd.uniform(-3, 3), rnd.uniform(-3, 3), rnd.uniform(-1, 3)))), (rnd.uniform(3.4, 5.4),) * 3, 1, 0.72, mix(leaf[0], leaf[1], rnd.random()), mi, rnd, amp=0.32)
        else:
            for j in range(2): tube(B, [m, m + Vector((rnd.uniform(-5, 5), rnd.uniform(-3, 3), rnd.uniform(2, 7)))], [R[i] * 0.16, 0.12], 5, bark[1], mi)
    if cap:
        for i in range(1, n):
            if rnd.random() < 0.5: B.blob(tuple(P[i] + Vector((0, 0, R[i] * 0.62))), (R[i] * 1.05, R[i] * 1.0, R[i] * 0.55), 1, 0.7, mix(cap[0], cap[1], rnd.random()), mi, rnd, amp=0.12)
    return P, R


def roots(B, c, r, bark, mi, rnd, out):
    for k in range(9):
        a = k / 9 * tau + rnd.uniform(-.2, .2); s = Vector((0, math.cos(a), math.sin(a))); s = s + Vector((out * 0.45, 0, 0))
        p = Vector(c); q = p + s * r * rnd.uniform(1.6, 2.5); tube(B, [p, p + s * r * 1.0 + Vector((out * 1.5, 0, 0)), q], [r * 0.42, r * 0.28, 0.25], 6, mix(bark[0], bark[1], rnd.random()), mi)


def bar(name, seed, bark, leaf=None, cap=None, ground=None):
    rnd = random.Random(seed); B = Builder(); mi = B.mat(material(name + "_vc"))
    # standing: seven trees close together, some snapped off, two leaning on each other
    for i, (x, y, h, r, lx) in enumerate(((-43, 4, 50, 4.6, -3), (-31, -4, 34, 3.8, 5), (-18, 6, 58, 5.0, -2), (-3, 1, 40, 4.2, -7), (13, 7, 60, 5.2, 4), (28, -3, 38, 4.0, -5), (42, 4, 52, 4.8, 3))):
        P, R = trunk(B, (x, y, -5), (x + lx, y + rnd.uniform(-4, 4), h), r, r * 0.5, bark, mi, rnd, stubs=4, bend=2.4, leaf=leaf if h > 45 else None, cap=None)
        t, w = P[-1], R[-1]
        if h > 45 and leaf:
            for j in range(6): B.blob(tuple(t + Vector((rnd.uniform(-9, 9), rnd.uniform(-7, 7), rnd.uniform(-9, 8)))), (rnd.uniform(5, 8.5),) * 3, 1, 0.7, mix(leaf[0], leaf[1], rnd.random()), mi, rnd, amp=0.3)
        else:       # a splintered top
            for j in range(4): tube(B, [t + Vector((rnd.uniform(-w, w) * .6, rnd.uniform(-w, w) * .6, -2)), t + Vector((rnd.uniform(-w, w), rnd.uniform(-w, w), rnd.uniform(3, 8)))], [w * 0.4, 0.15], 5, BONE2, mi)
        for k in range(4):   # the foot's roots over the ground
            a = rnd.uniform(0, tau); tube(B, [Vector((x, y, 2.6)), Vector((x + math.cos(a) * r * 1.5, y + math.sin(a) * r * 1.5, 0.9)), Vector((x + math.cos(a) * r * 2.6, y + math.sin(a) * r * 2.6, -1.2))], [r * .42, r * .3, r * .12], 6, bark[1], mi)
        if cap: B.blob((x, y - r, 0.2), (r * 2.4, r * 2.0, 1.8), 1, 0.6, cap[0], mi, rnd, amp=0.12)
    # fallen across the front: three great trunks on top of each other, one with its root plate
    trunk(B, (-47, -11, 5.5), (44, -13, 4.6), 6.2, 4.4, bark, mi, rnd, seg=9, stubs=4, bend=1.6, cap=cap); roots(B, (-46, -11, 5.5), 6.0, bark, mi, rnd, -1)
    trunk(B, (46, -10, 13.5), (-34, -13, 15.5), 5.2, 3.4, bark, mi, rnd, seg=8, stubs=5, bend=1.8, leaf=leaf, cap=cap)
    trunk(B, (-26, -17, 1.5), (31, -7, 27), 4.2, 2.4, bark, mi, rnd, seg=8, stubs=4, bend=2.4, leaf=leaf, cap=cap)
    trunk(B, (-44, 10, 6), (40, 12, 9), 4.8, 3.6, bark, mi, rnd, seg=8, stubs=2, bend=2, cap=cap)
    # brush at the foot
    for i in range(10):
        x, y = rnd.uniform(-46, 46), rnd.choice((-1, 1)) * rnd.uniform(9, 19)
        if ground: B.blob((x, y, 0.6), (rnd.uniform(3, 5.5), rnd.uniform(2.6, 4.4), rnd.uniform(1.6, 3.4)), 1, 0.7, mix(ground[0], ground[1], rnd.random()), mi, rnd, amp=0.28)
        else: tube(B, [Vector((x, y, 0.4)), Vector((x + rnd.uniform(-8, 8), y + rnd.uniform(-3, 3), rnd.uniform(1.5, 5)))], [0.7, 0.2], 5, bark[1], mi)
    B.finish(name, ao=0.42, top=0.3)


@model
def lib_wood_bar_rk1(): bar("lib_wood_bar_rk1", 71, (hx("#8C7458"), hx("#B59A78")))
@model
def lib_wood_bar_green_rk1(): bar("lib_wood_bar_green_rk1", 72, (hx("#5C4632"), hx("#7C6246")), leaf=(hx("#3F6B2E"), hx("#76A04A")), cap=(hx("#5E8A3C"), hx("#7FA455")), ground=(hx("#4B7534"), hx("#86AA55")))
@model
def lib_wood_bar_snow_rk1(): bar("lib_wood_bar_snow_rk1", 73, (hx("#5E5650"), hx("#857B72")), cap=(hx("#EEF4FA"), hx("#D6E4F0")), ground=(hx("#F2F6FB"), hx("#DCE8F2")))



def hold(name, seed, cols):
    """a climbing hold: a rough ledge of the wall's own rock, chalky and worn on top, sunk into the face behind it (+Y)"""
    rnd = random.Random(seed); B = Builder(); mi = B.mat(material(name + "_vc")); a, b, worn = cols
    B.blob((0, 5, -2.2), (9.5, 8, 3.6), 2, 0.8, a, mi, rnd, amp=0.2, flat_bottom=False)
    B.blob((-5.5, 6, -4.2), (5.5, 7, 4.0), 2, 0.9, b, mi, rnd, amp=0.22, flat_bottom=False)
    B.blob((5.0, 6.5, -3.4), (6.0, 6.5, 3.2), 2, 0.9, mix(a, b, .5), mi, rnd, amp=0.22, flat_bottom=False)
    B.blob((0.6, 2.2, 0.4), (6.6, 4.6, 1.1), 2, 0.6, worn, mi, rnd, amp=0.1, flat_bottom=False)
    B.finish(name, ao=0.4, top=0.3)


@model
def lib_climb_hold_rk1(): hold("lib_climb_hold_rk1", 81, (hx("#A5623F"), hx("#87492F"), hx("#D8B08A")))
@model
def lib_climb_hold_b_rk1(): hold("lib_climb_hold_b_rk1", 82, (hx("#9C5A3A"), hx("#7E442C"), hx("#D2A780")))

exec(_RUN)
