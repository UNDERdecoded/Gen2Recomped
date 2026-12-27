# COLOSSEUM+ CPLUS-PLACES-2 (-- cpplaces2): THE THREE CROWNS' storm / fire perches. The montage's perch (lib_perch_cpw3.glb, an
# ORIGINAL model of the cpworld3 kit) is a neutral grey that intro/CpcWorld tints per placement; a field room cannot tint a
# piece, so it read as a plain white crag on the THUNDERHEAD and EMBER crowns. This writes two recoloured copies (vertex
# COLOR_0 multiplied by a tint; geometry untouched): lib_perch_storm_cpp2.glb (dark storm slate) and lib_perch_ember_cpp2.glb
# (scorched red-brown basalt). Original data only (the repo's own model in, new files out).
#   python tools/colosseum_plus/assets/make_perch_tints_cpp2.py
import json, os, struct, sys

HERE = os.path.dirname(os.path.abspath(__file__))
MODELS = os.path.join(HERE, "..", "..", "..", "src", "colosseum", "plus", "data", "models")
SRC = "lib_perch_cpw3.glb"
OUT = {"lib_perch_storm_cpp2.glb": (0.26, 0.28, 0.37), "lib_perch_ember_cpp2.glb": (0.42, 0.22, 0.16)}


def recolour(data, tint):
    n = struct.unpack("<I", data[12:16])[0]
    j = json.loads(data[20:20 + n])
    bin_start = 20 + n + 8
    out = bytearray(data)
    seen = set()
    for m in j["meshes"]:
        for p in m["primitives"]:
            ai = p["attributes"].get("COLOR_0")
            if ai is None or ai in seen:
                continue
            seen.add(ai)
            a = j["accessors"][ai]
            bv = j["bufferViews"][a["bufferView"]]
            comp = {"VEC3": 3, "VEC4": 4}[a["type"]]
            fmt = {5126: "f", 5121: "B", 5123: "H"}[a["componentType"]]
            mx = {5126: 1.0, 5121: 255.0, 5123: 65535.0}[a["componentType"]]
            sz = struct.calcsize(fmt)
            stride = bv.get("byteStride", sz * comp)
            off = bin_start + bv.get("byteOffset", 0) + a.get("byteOffset", 0)
            for i in range(a["count"]):
                o = off + i * stride
                v = list(struct.unpack_from("<" + fmt * comp, out, o))
                for k in range(3):
                    x = v[k] / mx * tint[k]
                    v[k] = x if fmt == "f" else int(round(min(1.0, x) * mx))
                struct.pack_into("<" + fmt * comp, out, o, *v)
    return bytes(out)


def main():
    src = open(os.path.join(MODELS, SRC), "rb").read()
    for name, tint in OUT.items():
        path = os.path.join(MODELS, name)
        if os.path.exists(path) and "--force" not in sys.argv:
            print("exists (use --force):", name)
            continue
        with open(path, "wb") as fh:
            fh.write(recolour(src, tint))
        print("wrote", name, os.path.getsize(path), "bytes")


if __name__ == "__main__":
    main()
