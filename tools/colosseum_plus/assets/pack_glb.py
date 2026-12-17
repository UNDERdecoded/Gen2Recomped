# COLOSSEUM+ asset library (POLISH round 2, COLOSSEUM_PLUS.md 17.18): PACK a library .glb so the repo copy stays small.
#
# Blender's glTF exporter writes every face corner as its own vertex wherever the shading is flat or the uvs / colours
# split, and stores the vertex colour as float RGBA (16 bytes). A round-4 detail model is mostly vertex data (a 1100
# triangle market stall: ~95 KB of its 127 KB), so this tool, plain Python (no Blender, no extension needed):
#   1. WELDS corners that share position and uv, merging them when their normals differ by less than --angle degrees
#      (bevels and rounded parts shade smooth; box edges and hard creases stay sharp) and their baked colours by no
#      more than --tol of 255 per channel (the AO bake differs a little per face corner; the merged colour is the mean);
#   2. writes COLOR_0 as normalized unsigned bytes (VEC4, 4 bytes - a core glTF 2.0 form), indices as u16;
#   3. keeps POSITION / NORMAL / TEXCOORD_0 as float (core glTF: no KHR_mesh_quantization, nothing "required"),
#      the images, materials, nodes and samplers as they were - except that a round-4 DETAIL map worn by fewer than
#      --fold triangles (a bolt, a hinge) is folded into the model's most-used detail material (the colour is in the
#      vertex colours; only the fine grain changes), and images / textures / materials nobody uses are dropped.
# The result converts with PlusModelImport exactly as before (it reads normalized integer accessors).
# Usage: python pack_glb.py [--angle 40] file.glb [file.glb ...]   (rewrites in place; prints before / after)
import json, struct, sys, math

def load(path):
    b = open(path, "rb").read()
    magic, ver, total = struct.unpack("<III", b[:12])
    assert magic == 0x46546C67, "not a glb"
    off, j, binb = 12, None, b""
    while off < len(b):
        ln, kind = struct.unpack("<II", b[off:off + 8])
        chunk = b[off + 8:off + 8 + ln]
        if kind == 0x4E4F534A: j = json.loads(chunk)
        elif kind == 0x004E4942: binb = chunk
        off += 8 + ln
    return j, binb

FMT = {5126: ("f", 4), 5125: ("I", 4), 5123: ("H", 2), 5121: ("B", 1), 5122: ("h", 2), 5120: ("b", 1)}
NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}

def read_acc(j, binb, ai):
    a = j["accessors"][ai]
    bv = j["bufferViews"][a["bufferView"]]
    f, sz = FMT[a["componentType"]]
    n = NC[a["type"]]
    st = bv.get("byteStride", sz * n)
    base = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    out = []
    norm = a.get("normalized", False)
    div = {5121: 255.0, 5123: 65535.0, 5120: 127.0, 5122: 32767.0}.get(a["componentType"], 1.0)
    for k in range(a["count"]):
        v = struct.unpack_from("<" + f * n, binb, base + k * st)
        if norm: v = tuple(max(-1.0, x / div) for x in v)
        out.append(v)
    return out

def fold_details(j, binb, fold):
    mats = j.get("materials", [])
    def is_detail(mi): return mi is not None and mi < len(mats) and str(mats[mi].get("name", "")).startswith("detail_")
    tris = {}
    for mesh in j["meshes"]:
        for pr in mesh["primitives"]:
            n = j["accessors"][pr["indices"]]["count"] // 3 if "indices" in pr else j["accessors"][pr["attributes"]["POSITION"]]["count"] // 3
            mi = pr.get("material")
            if is_detail(mi): tris[mi] = tris.get(mi, 0) + n
    if not tris: return 0
    big = max(tris, key=lambda m: tris[m])
    moved = 0
    for mesh in j["meshes"]:
        for pr in mesh["primitives"]:
            mi = pr.get("material")
            if is_detail(mi) and mi != big and tris[mi] < fold: pr["material"] = big; moved += 1
    # drop unused materials -> textures -> images
    used = sorted({pr.get("material") for m in j["meshes"] for pr in m["primitives"] if pr.get("material") is not None})
    mmap = {old: new for new, old in enumerate(used)}
    j["materials"] = [mats[i] for i in used]
    for m in j["meshes"]:
        for pr in m["primitives"]:
            if pr.get("material") is not None: pr["material"] = mmap[pr["material"]]
    def tex_refs(o, fn):
        if isinstance(o, dict):
            for k, v in o.items():
                if k == "index" and isinstance(v, int) and "texCoord" in o or (k == "index" and isinstance(v, int)): o[k] = fn(v)
                else: tex_refs(v, fn)
        elif isinstance(o, list):
            for v in o: tex_refs(v, fn)
    tused = set()
    tex_refs(j["materials"], lambda v: (tused.add(v), v)[1])
    tl = sorted(tused)
    tmap = {old: new for new, old in enumerate(tl)}
    tex_refs(j["materials"], lambda v: tmap[v])
    texs = j.get("textures", [])
    j["textures"] = [texs[i] for i in tl]
    iused = sorted({t["source"] for t in j["textures"] if "source" in t})
    imap = {old: new for new, old in enumerate(iused)}
    for t in j["textures"]:
        if "source" in t: t["source"] = imap[t["source"]]
    j["images"] = [j["images"][i] for i in iused]
    return moved

def pack(path, angle=40.0, tol=14, fold=0):
    j, binb = load(path)
    if fold > 0: fold_details(j, binb, fold)
    before = len(open(path, "rb").read())
    cosA = math.cos(math.radians(angle))
    views, chunks = [], []
    blen = 0
    def add_view(data, target=None):
        nonlocal blen
        pad = (-blen) % 4
        if pad: chunks.append(b"\0" * pad); blen += pad
        v = {"buffer": 0, "byteOffset": blen, "byteLength": len(data)}
        if target: v["target"] = target
        chunks.append(data); blen += len(data)
        views.append(v)
        return len(views) - 1
    accs = []
    def add_acc(view, ctype, count, typ, mn=None, mx=None, normalized=False):
        a = {"bufferView": view, "componentType": ctype, "count": count, "type": typ}
        if mn is not None: a["min"], a["max"] = mn, mx
        if normalized: a["normalized"] = True
        accs.append(a)
        return len(accs) - 1
    # images keep their bytes (new views)
    img_view = {}
    for im in j.get("images", []):
        if "bufferView" in im:
            bv = j["bufferViews"][im["bufferView"]]
            data = binb[bv.get("byteOffset", 0):bv.get("byteOffset", 0) + bv["byteLength"]]
            im["bufferView"] = add_view(data)
    nv0 = nv1 = 0
    for mesh in j["meshes"]:
        for pr in mesh["primitives"]:
            A = pr["attributes"]
            P = read_acc(j, binb, A["POSITION"])
            N = read_acc(j, binb, A["NORMAL"]) if "NORMAL" in A else [(0.0, 1.0, 0.0)] * len(P)
            U = read_acc(j, binb, A["TEXCOORD_0"]) if "TEXCOORD_0" in A else None
            C = read_acc(j, binb, A["COLOR_0"]) if "COLOR_0" in A else None
            I = [i[0] for i in read_acc(j, binb, pr["indices"])] if "indices" in pr else list(range(len(P)))
            nv0 += len(P)
            def col8(c):
                if c is None: return (255, 255, 255, 255)
                r = [int(round(max(0.0, min(1.0, x)) * 255)) for x in c]
                return tuple(r + [255] * (4 - len(r)))
            # weld: key = position + uv + colour; clusters of normals within the angle
            groups = {}
            remap = [0] * len(P)
            outP, outN, outU, outC, nsum, csum, ccount = [], [], [], [], [], [], []
            for k in range(len(P)):
                key = (tuple(round(x, 4) for x in P[k]), tuple(round(x, 5) for x in U[k]) if U else None)
                c8 = col8(C[k] if C else None)
                n = N[k]
                lst = groups.setdefault(key, [])
                hit = None
                for idx in lst:
                    s = nsum[idx]
                    l = math.sqrt(s[0] ** 2 + s[1] ** 2 + s[2] ** 2) or 1.0
                    cs, cn = csum[idx], ccount[idx]
                    if (s[0] * n[0] + s[1] * n[1] + s[2] * n[2]) / l >= cosA and max(abs(cs[a] / cn - c8[a]) for a in range(4)) <= tol:
                        hit = idx; break
                if hit is None:
                    hit = len(outP)
                    outP.append(P[k]); outU.append(U[k] if U else None); nsum.append([0.0, 0.0, 0.0]); csum.append([0, 0, 0, 0]); ccount.append(0)
                    lst.append(hit)
                s = nsum[hit]
                s[0] += n[0]; s[1] += n[1]; s[2] += n[2]
                cs = csum[hit]
                for a in range(4): cs[a] += c8[a]
                ccount[hit] += 1
                remap[k] = hit
            for i in range(len(outP)): outC.append(tuple(int(round(csum[i][a] / ccount[i])) for a in range(4)))
            for s in nsum:
                l = math.sqrt(s[0] ** 2 + s[1] ** 2 + s[2] ** 2) or 1.0
                outN.append((s[0] / l, s[1] / l, s[2] / l))
            nv1 += len(outP)
            idx = [remap[i] for i in I]
            assert len(outP) < 65536
            newA = {}
            pdata = b"".join(struct.pack("<3f", *p) for p in outP)
            mn = [min(p[a] for p in outP) for a in range(3)]; mx = [max(p[a] for p in outP) for a in range(3)]
            newA["POSITION"] = add_acc(add_view(pdata, 34962), 5126, len(outP), "VEC3", mn, mx)
            newA["NORMAL"] = add_acc(add_view(b"".join(struct.pack("<3f", *n) for n in outN), 34962), 5126, len(outN), "VEC3")
            if U: newA["TEXCOORD_0"] = add_acc(add_view(b"".join(struct.pack("<2f", *u) for u in outU), 34962), 5126, len(outU), "VEC2")
            if C: newA["COLOR_0"] = add_acc(add_view(b"".join(struct.pack("<4B", *c) for c in outC), 34962), 5121, len(outC), "VEC4", normalized=True)
            pr["attributes"] = newA
            idata = b"".join(struct.pack("<H", i) for i in idx)
            pr["indices"] = add_acc(add_view(idata, 34963), 5123, len(idx), "SCALAR")
    j["accessors"], j["bufferViews"] = accs, views
    binb2 = b"".join(chunks)
    binb2 += b"\0" * ((-len(binb2)) % 4)
    j["buffers"] = [{"byteLength": len(binb2)}]
    js = json.dumps(j, separators=(",", ":")).encode("utf-8")
    js += b" " * ((-len(js)) % 4)
    out = struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(binb2))
    out += struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(binb2), 0x004E4942) + binb2
    open(path, "wb").write(out)
    return before, len(out), nv0, nv1

if __name__ == "__main__":
    args = sys.argv[1:]
    angle, tol, fold = 40.0, 14, 0
    while args and args[0].startswith("--"):
        if args[0] == "--angle": angle = float(args[1])
        elif args[0] == "--tol": tol = int(args[1])
        elif args[0] == "--fold": fold = int(args[1])
        args = args[2:]
    for p in args:
        b, a, v0, v1 = pack(p, angle, tol, fold)
        print("PACKED %s %d -> %d bytes, %d -> %d vertices" % (p, b, a, v0, v1))
