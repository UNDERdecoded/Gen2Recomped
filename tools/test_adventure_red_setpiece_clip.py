"""Headless check of tools/blender/adventure_red_setpieces/setpiece_clip.py (no Blender).
  python tools/test_adventure_red_setpiece_clip.py
Every clipped triangle lies in ONE 8x8 tile of ONE metatile, the pieces keep the
polygon's area, and the texels land on the polygon's own art (UV is affine)."""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "blender", "adventure_red_setpieces"))
import setpiece_clip as CL  # noqa: E402

WINDOW = [[19, 20], [27, 28], [35, 36]]
fails = 0


def check(ok, what):
    global fails
    print(("ok   " if ok else "FAIL ") + what)
    fails += 0 if ok else 1


def tri_area(t):
    return CL._area3(t[0], t[1], t[2])


# a quad spanning four tiles in u and two in v, facing south (z = 0)
quad = [(0, 0, 0, 3, 3), (32, 0, 0, 29, 3), (32, 20, 0, 29, 21), (0, 20, 0, 3, 21)]
tris = CL.clip_polygon(quad, WINDOW)
check(len(tris) > 0, "quad clips to triangles")
check(abs(sum(tri_area(t) for t in tris) - 32 * 20) < 1e-6 * 640, "clipped pieces keep the area")
one_tile = True
for t in tris:
    mts = {v[3] for v in t}
    xs = [v[4] for v in t]
    ys = [v[5] for v in t]
    one_tile &= len(mts) == 1 and all(0 <= c <= 16 for c in xs + ys)
    one_tile &= (max(xs) - min(xs) <= 8 + 1e-9) and (max(ys) - min(ys) <= 8 + 1e-9)
check(one_tile, "every triangle is in one metatile and spans at most 8 px")
# triangles tile boundaries: for each triangle, all texels in one tile column and row
ok = True
for t in tris:
    for axis in (4, 5):
        lo = min(v[axis] for v in t)
        hi = max(v[axis] for v in t)
        ok &= math.floor(lo / 8 + 1e-9) == math.floor((hi - 1e-9) / 8) or hi - lo < 1e-9
check(ok, "no triangle straddles an 8 px line")
# the window row/col picks the metatile: u 3..13 v 3..13 is the top-left metatile (19)
t0 = CL.clip_polygon([(0, 0, 0, 2, 2), (4, 0, 0, 6, 2), (4, 4, 0, 6, 6), (0, 4, 0, 2, 6)], WINDOW)
check(all(v[3] == 19 for t in t0 for v in t), "texels inside the first tile use metatile 19")
t1 = CL.clip_polygon([(0, 0, 0, 20, 26), (4, 0, 0, 24, 26), (4, 4, 0, 24, 30)], WINDOW)
check(all(v[3] == 28 for t in t1 for v in t), "u 20..24 / v 26..30 is metatile 28")
# a degenerate polygon (zero 3D area) yields nothing
check(CL.clip_polygon([(0, 0, 0, 1, 1), (0, 0, 0, 2, 1), (0, 0, 0, 2, 2)], WINDOW) == [], "degenerate polygon is dropped")
print("FAILED" if fails else "ALL CHECKS PASSED")
sys.exit(1 if fails else 0)
