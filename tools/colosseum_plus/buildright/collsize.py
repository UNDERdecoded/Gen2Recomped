#!/usr/bin/env python3
"""cpcoll1 (CPLUS-COLLIDE-1): build-right audit - does a piece's solid box match its model?

    python tools/colosseum_plus/buildright/collsize.py [--out DIR] [--typed] [ref ...]

Every catalog piece with an original model: the footprint of its .glb at body height (1.5 - 15 u over its foot; outer rows
filled less than a fifth - guy ropes, fringes, thin spikes - do not count) against the solid shape of its catalog entry.
  BIG    a side of the box stands out of the model by more than 25% of the model's size there (and > 3 u): an invisible
         wall. Exit code 1 (a box's w / d in the catalog are HALF sizes: that is the usual cause).
  SMALL  the model stands out of the box by as much: Wes walks through it. Listed only (a tree's boughs, a rock's skirt
         and a tent's porch are open on purpose).
--typed = the sizes as typed (assets/TrueColl off). refs = these pieces with a map of their footprint. --out writes collsize.tsv there.
No game data: only our own models are read.
"""
import json
import math
import os
import struct
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
DATA = os.path.join(REPO, "src", "colosseum", "plus", "data")
LO, HI, FRINGE, OFF, OFF_U = 1.5, 15.0, 0.2, 0.25, 3.0
# box on purpose: piece -> why
EXEMPT = {
    "aerie2b.blocker": "a hidden road collider: the ice station's own walls",
    "aerie2b.blocker_s": "a hidden road collider: the ice station's wings",
    "crowns.skiff": "one of six parts (skiff_b .. _f are its sails and runners): the box is the whole skiff's",
    "salvage.tractor": "one of two halves (tractor_b): the box is the whole tractor's",
    "salvage.hull": "the aerie's old hull, no longer placed",
    "pg13.tunnel_portal": "roads only (one circle), no longer placed",
    "pg15.vault_door": "roads only (one circle)",
}
FMT = {5120: ("b", 1), 5121: ("B", 1), 5122: ("h", 2), 5123: ("H", 2), 5125: ("I", 4), 5126: ("f", 4)}
NUM = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
UNIT = [[1, 0, 0, 0], [0, 1, 0, 0], [0, 0, 1, 0], [0, 0, 0, 1]]


def accessor(j, b, i):
    a = j["accessors"][i]
    v = j["bufferViews"][a["bufferView"]]
    c, s = FMT[a["componentType"]]
    n = NUM[a["type"]]
    st = v.get("byteStride") or s * n
    o = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    k = {5120: 127.0, 5121: 255.0, 5122: 32767.0, 5123: 65535.0}.get(a["componentType"], 1.0) if a.get("normalized") else 1
    return [tuple(q / k for q in struct.unpack_from("<%d%s" % (n, c), b, o + e * st)) for e in range(a["count"])]


def matrix(n):
    if "matrix" in n:
        return [[n["matrix"][c * 4 + r] for c in range(4)] for r in range(4)]
    t, s = n.get("translation", [0, 0, 0]), n.get("scale", [1, 1, 1])
    x, y, z, w = n.get("rotation", [0, 0, 0, 1])
    q = [[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
         [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
         [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]
    return [[q[r][c] * s[c] for c in range(3)] + [t[r]] for r in range(3)] + [[0, 0, 0, 1]]


def triangles(path, scale):
    d = open(path, "rb").read()
    n = struct.unpack_from("<I", d, 12)[0]
    j, b, out = json.loads(d[20:20 + n]), d[28 + n:], []

    def walk(i, M):
        nd = j["nodes"][i]
        L = matrix(nd)
        M = [[sum(M[r][k] * L[k][c] for k in range(4)) for c in range(4)] for r in range(4)]
        if "mesh" in nd:
            W = UNIT if "skin" in nd else M
            for p in j["meshes"][nd["mesh"]]["primitives"]:
                P = [tuple((W[r][0] * v[0] + W[r][1] * v[1] + W[r][2] * v[2] + W[r][3]) * scale for r in range(3))
                     for v in accessor(j, b, p["attributes"]["POSITION"])]
                I = [q[0] for q in accessor(j, b, p["indices"])] if "indices" in p else range(len(P))
                I = [int(v) for v in I]
                out.extend((P[I[k]], P[I[k + 1]], P[I[k + 2]]) for k in range(0, len(I) - 2, 3))
        for c in nd.get("children", []):
            walk(c, M)

    for r in j["scenes"][j.get("scene", 0)]["nodes"]:
        walk(r, UNIT)
    return out


def clip(poly, y, up):
    out = []
    for i, b in enumerate(poly):
        a = poly[i - 1]
        if ((a[1] >= y) == up) != ((b[1] >= y) == up):
            t = (y - a[1]) / (b[1] - a[1])
            out.append((a[0] + t * (b[0] - a[0]), y, a[2] + t * (b[2] - a[2])))
        if (b[1] >= y) == up:
            out.append(b)
    return out


def footprint(tris):
    """the 1 u cells the model fills between LO and HI"""
    cells = set()
    for t in tris:
        p = clip(clip(list(t), LO, True), HI, False)
        for k in range(1, len(p) - 1):
            a, b, c = p[0], p[k], p[k + 1]
            far = max(math.hypot(u[0] - v[0], u[2] - v[2]) for u, v in ((a, b), (a, c), (b, c)))
            n = max(1, min(200, int(far * 1.5) + 1))
            for i in range(n + 1):
                for q in range(n + 1 - i):
                    u, v = i / n, q / n
                    cells.add((math.floor(a[0] + u * (b[0] - a[0]) + v * (c[0] - a[0])), math.floor(a[2] + u * (b[2] - a[2]) + v * (c[2] - a[2]))))
    return cells


def extent(c):
    return min(p[0] for p in c), min(p[1] for p in c), max(p[0] for p in c) + 1, max(p[1] for p in c) + 1


def core(c):
    """the footprint's box without its thin outer rows"""
    x0, z0, x1, z1 = extent(c)
    go = True
    while go:
        go, w, d = False, x1 - x0, z1 - z0
        if w > 4 and sum((x0, z) in c for z in range(z0, z1)) < FRINGE * d:
            x0, go = x0 + 1, True
        if w > 4 and sum((x1 - 1, z) in c for z in range(z0, z1)) < FRINGE * d:
            x1, go = x1 - 1, True
        if d > 4 and sum((x, z0) in c for x in range(x0, x1)) < FRINGE * w:
            z0, go = z0 + 1, True
        if d > 4 and sum((x, z1 - 1) in c for x in range(x0, x1)) < FRINGE * w:
            z1, go = z1 - 1, True
    return x0, z0, x1, z1


def grade(shape, c):
    """-> grade, box (its bounds), the model's whole and core footprint"""
    kind, _, nums = shape.partition(":")
    if not nums or not c:
        return "-", None, extent(c) if c else None, core(c) if c else None
    B = [tuple(float(v) for v in b.split(",")) for b in nums.split(";")]
    b = (min(q[0] for q in B), min(q[1] for q in B), max(q[2] for q in B), max(q[3] for q in B))
    e, k = extent(c), core(c)
    w, d = e[2] - e[0], e[3] - e[1]
    out = max((e[0] - b[0]) / w, (b[2] - e[2]) / w, (e[1] - b[1]) / d, (b[3] - e[3]) / d)
    out_u = max(e[0] - b[0], b[2] - e[2], e[1] - b[1], b[3] - e[3])
    lack = max((b[0] - k[0]) / w, (k[2] - b[2]) / w, (b[1] - k[1]) / d, (k[3] - b[3]) / d)
    lack_u = max(b[0] - k[0], k[2] - b[2], b[1] - k[1], k[3] - b[3])
    both = max((b[2] - b[0]) / w, (b[3] - b[1]) / d) # both sides together: 13% too far on each is 26% too wide
    if (out > OFF or both > 1 + OFF) and out_u > OFF_U:
        return "BIG", b, e, k
    if lack > OFF and lack_u > OFF_U:
        return "SMALL", b, e, k
    return "ok", b, e, k


def rows(typed):
    env = dict(os.environ, COLLSIZE_TYPED="1" if typed else "0")
    r = subprocess.run([sys.executable, os.path.join(REPO, "tools", "run_lua_check.py"), "tools/colosseum_plus/buildright/collsize.lua"],
                       cwd=REPO, env=env, capture_output=True, text=True, errors="replace")
    out = [l.split("\t")[1:] for l in r.stdout.splitlines() if l.startswith("COLLSIZE\t")]
    if not out:
        sys.exit("collsize: the catalog did not load\n" + (r.stdout + r.stderr)[-800:])
    return out


def main():
    a, out, typed, want = sys.argv[1:], None, False, set()
    while a:
        k = a.pop(0)
        if k == "--out":
            out = a.pop(0)
        elif k == "--typed":
            typed = True
        else:
            want.add(k)
    txt = lambda q: "-" if q is None else "%.0f,%.0f..%.0f,%.0f" % tuple(q)
    lines, n = ["grade\tpiece\tplaced solid\tbox\tmodel at body height\tits core\twhy"], {}
    for ref, file, scale, shape, used in rows(typed):
        p = os.path.join(DATA, file)
        if (want and ref not in want) or not os.path.exists(p):
            continue
        c = footprint(triangles(p, float(scale)))
        g, b, e, k = grade(shape, c)
        why = EXEMPT.get(ref, "")
        if g == "BIG" and why:
            g = "exempt"
        n[g] = n.get(g, 0) + 1
        lines.append("\t".join((g, ref, used, txt(b), txt(e), txt(k), why)))
        if g == "BIG" or want or g == "SMALL":
            print(lines[-1])
        if want and c:
            s = max(1, math.ceil(max(e[2] - e[0], e[3] - e[1]) / 60))
            for z in range(e[1], e[3], s * 2):
                print("%5d %s" % (z, "".join("#" if any((x + i, z + q) in c for i in range(s) for q in range(s * 2)) else "." for x in range(e[0], e[2], s))))
    print("collsize: " + ", ".join("%s %d" % q for q in sorted(n.items())))
    if out:
        os.makedirs(out, exist_ok=True)
        with open(os.path.join(out, "collsize.tsv"), "w", encoding="utf-8", newline="\n") as fh:
            fh.write("\n".join(lines) + "\n")
    return 1 if n.get("BIG") else 0


if __name__ == "__main__":
    sys.exit(main())
