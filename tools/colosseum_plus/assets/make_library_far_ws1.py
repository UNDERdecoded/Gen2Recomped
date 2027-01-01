# COLOSSEUM+ asset library (WS1, 2026-12-31): FAR versions of what drifts and stands in the water (ocean/DriftBatch1): the library's own
# models on a sixth of their triangles, their pictures' colours laid into the vertices: one material for all of them, so a whole bay is one draw.
#   blender.exe -b --factory-startup --python make_library_far_ws1.py -- <models dir> <outdir>
import os, sys, json, struct, io, math
import bpy, numpy as np
A = sys.argv[sys.argv.index("--") + 1:]
SRC, OUT = A[0], A[1]
WANT = { # source file -> triangles kept
    "lib_fishing_boat_oc1": 1100, "lib_raft_oc1": 700, "lib_drift_crates_oc1": 650, "lib_net_floats_oc1": 650, "lib_drift_log_oc1": 420, "lib_kelp_mat_oc1": 700,
    "lib_sea_stack_oc1": 1100, "lib_sea_rocks_oc1": 700, "lib_reef_top_oc1": 1000, "lib_channel_marker_oc1": 650, "lib_gull_post_oc1": 550, "lib_sandbar_oc1": 700,
    "lib_beacon_oc1": 1300, "lib_sea_arch_oc1": 1100, "lib_rowboat_oc1": 620, "lib_buoy_ms3": 520, "lib_reeds_oc1": 520,
}
CT = {5120: "i1", 5121: "u1", 5122: "<i2", 5123: "<u2", 5125: "<u4", 5126: "<f4"}; NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
def acc(j, bn, i):
    a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; n = NC[a["type"]]; dt = np.dtype(CT[a["componentType"]])
    o = v.get("byteOffset", 0) + a.get("byteOffset", 0); st = v.get("byteStride") or dt.itemsize * n
    r = np.zeros((a["count"], n), dt)
    for k in range(n): r[:, k] = np.ndarray((a["count"],), dt, bn, o + k * dt.itemsize, (st,))
    r = r.astype("f8")
    if a.get("normalized"): r /= {5121: 255.0, 5123: 65535.0}[a["componentType"]]
    return r
def picture(j, bn, t):
    im = j["images"][j["textures"][t]["source"]]; v = j["bufferViews"][im["bufferView"]]; o = v.get("byteOffset", 0)
    p = os.path.join(OUT, "_t.png"); open(p, "wb").write(bn[o:o + v["byteLength"]])
    b = bpy.data.images.load(p, check_existing=False); b.colorspace_settings.name = "Non-Color"; w, h = b.size
    a = np.array(b.pixels[:], "f8").reshape(h, w, 4)[::-1, :, :3]; bpy.data.images.remove(b)
    r = max(1, w // 10) # as far off as these are used: a soft picture
    c = np.zeros_like(a); n = 0
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1): c += np.roll(np.roll(a, dy, 0), dx, 1); n += 1
    c = c / n # (vertex colours are linear in a glb, PlusModelImport makes them sRGB: the picture's have to be linear too)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
for name, keep in WANT.items():
    b = open(os.path.join(SRC, name + ".glb"), "rb").read(); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); bn = b[28 + n:]
    P, F, C, base = [], [], [], 0
    node = [q for q in j["nodes"] if "mesh" in q][0]; assert not any(k in node for k in ("rotation", "matrix")), node
    T = np.array(node.get("translation", (0, 0, 0)), "f8"); S = np.array(node.get("scale", (1, 1, 1)), "f8")
    for m in j["meshes"]:
        for p in m["primitives"]:
            at = p["attributes"]; pos = acc(j, bn, at["POSITION"]) * S + T; ix = acc(j, bn, p["indices"]).astype(int).reshape(-1, 3)
            col = acc(j, bn, at["COLOR_0"])[:, :3] if "COLOR_0" in at else np.ones((len(pos), 3))
            mt = j["materials"][p["material"]].get("pbrMetallicRoughness", {})
            col = col * np.array(mt.get("baseColorFactor", (1, 1, 1, 1)))[:3]
            if "baseColorTexture" in mt:
                tx = picture(j, bn, mt["baseColorTexture"]["index"]); uv = acc(j, bn, at["TEXCOORD_0"]); h, w = tx.shape[:2]
                col = col * tx[(np.floor(uv[:, 1] * h).astype(int)) % h, (np.floor(uv[:, 0] * w).astype(int)) % w]
            P.append(pos); F.append(ix + base); C.append(col); base += len(pos)
    P, F, C = np.concatenate(P), np.concatenate(F), np.concatenate(C)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    me = bpy.data.meshes.new("far"); me.from_pydata(P.tolist(), [], F.tolist()); ob = bpy.data.objects.new("far", me); bpy.context.scene.collection.objects.link(ob)
    ca = me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER"); li = np.zeros(len(me.loops), int); me.loops.foreach_get("vertex_index", li)
    ca.data.foreach_set("color", np.concatenate([C[li], np.ones((len(li), 1))], 1).ravel())
    bpy.context.view_layer.objects.active = ob; ob.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.remove_doubles(threshold=0.002); bpy.ops.object.mode_set(mode="OBJECT")
    d = ob.modifiers.new("far", "DECIMATE"); d.ratio = min(1.0, keep / max(1, len(me.polygons))); bpy.ops.object.modifier_apply(modifier="far")
    me = ob.data; me.shade_smooth() if hasattr(me, "shade_smooth") else None; me.set_sharp_from_angle(angle=math.radians(38)); me.calc_loop_triangles()
    ca = me.color_attributes["Col"]; seen, V, I = {}, [], []
    for t in me.loop_triangles:
        for l in t.loops:
            v = tuple(round(x, 4) for x in me.vertices[me.loops[l].vertex_index].co); c = tuple(int(max(0, min(1, x)) * 255 + 0.5) for x in ca.data[l].color[:3]) + (255,)
            nn = tuple(round(x, 2) for x in me.corner_normals[l].vector); k = (v, c, nn)
            if k not in seen: seen[k] = len(V); V.append(k)
            I.append(seen[k])
    pos = np.array([v[0] for v in V], "<f4"); nrm = np.array([v[2] for v in V], "f8"); nrm = (nrm / np.maximum(1e-6, np.linalg.norm(nrm, axis=1))[:, None]).astype("<f4")
    col = np.array([v[1] for v in V], "u1"); idx = np.array(I, "<u2")
    blob, views = b"", []
    for q, tg in ((pos.tobytes(), 34962), (nrm.tobytes(), 34962), (col.tobytes(), 34962), (idx.tobytes(), 34963)):
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(q), "target": tg}); blob += q + b"\0" * (-len(q) % 4)
    far = name.replace("_oc1", "").replace("_ms3", "") + "_far_ws1"
    js = {"asset": {"version": "2.0", "generator": "make_library_far_ws1"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": far}],
          "meshes": [{"name": far, "primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2}, "indices": 3, "material": 0}]}],
          "materials": [{"name": "ws1_far_vc", "doubleSided": True, "pbrMetallicRoughness": {"baseColorFactor": [1, 1, 1, 1], "metallicFactor": 0, "roughnessFactor": 0.9}}],
          "accessors": [{"bufferView": 0, "componentType": 5126, "count": len(V), "type": "VEC3", "min": pos.min(0).tolist(), "max": pos.max(0).tolist()}, {"bufferView": 1, "componentType": 5126, "count": len(V), "type": "VEC3"},
                        {"bufferView": 2, "componentType": 5121, "normalized": True, "count": len(V), "type": "VEC4"}, {"bufferView": 3, "componentType": 5123, "count": len(I), "type": "SCALAR"}],
          "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
    jb = json.dumps(js, separators=(",", ":")).encode(); jb += b" " * (-len(jb) % 4)
    open(os.path.join(OUT, far + ".glb"), "wb").write(b"glTF" + struct.pack("<II", 2, 28 + len(jb) + len(blob)) + struct.pack("<I", len(jb)) + b"JSON" + jb + struct.pack("<I", len(blob)) + b"BIN\0" + blob)
    print("EXPORTED", far, "tris", len(I) // 3, "of", len(F), "verts", len(V))
if os.path.exists(os.path.join(OUT, "_t.png")): os.remove(os.path.join(OUT, "_t.png"))
print("DONE")
