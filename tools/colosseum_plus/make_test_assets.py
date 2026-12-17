# COLOSSEUM+ round 4: headless Blender export of ORIGINAL test assets -> glTF .glb
# Run: blender.exe -b --factory-startup --python make_test_assets.py -- <outdir>
# Builds from scratch (no disc data): a cube, a textured rock, a small skinned figure with one clip.
# Units: 1 Blender unit = 1 port field unit (Wes is ~17.5 u tall in the port's field).
import bpy, bmesh, math, random, sys, os, json

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = argv[0] if argv else os.path.join(os.path.dirname(__file__), "out")
os.makedirs(OUT, exist_ok=True)
random.seed(4)

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def export(name):
    path = os.path.join(OUT, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', export_yup=True,
                              export_apply=True, export_animations=True,
                              export_skins=True, export_extras=False, export_cameras=False,
                              export_lights=False, export_materials='EXPORT')
    print("EXPORTED", path, os.path.getsize(path))
    return path

def material(name, rgba, image=None, rough=0.8):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Roughness"].default_value = rough
    if image is not None:
        tex = m.node_tree.nodes.new("ShaderNodeTexImage")
        tex.image = image
        m.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    return m

# ---------------------------------------------------------------- 1. cube
reset()
bpy.ops.mesh.primitive_cube_add(size=12, location=(0, 0, 6))
cube = bpy.context.object
cube.name = "plus_test_cube"
cube.data.materials.append(material("cube_paint", (0.42, 0.25, 0.63, 1.0), rough=0.45))  # Cipher-ish accent purple
bpy.ops.object.shade_flat()
export("test_cube")

# ---------------------------------------------------------------- 2. textured rock
reset()
# an original procedural strata texture (64x64), painted in Python: red rock bands (clean-remaster palette)
W = H = 64
img = bpy.data.images.new("rock_strata", W, H, alpha=False)
px = []
bands = [(0.70, 0.36, 0.22), (0.86, 0.62, 0.45), (0.45, 0.22, 0.14), (0.80, 0.50, 0.32)]
for y in range(H):
    b = bands[(y // 9) % len(bands)]
    for x in range(W):
        n = 0.92 + 0.08 * math.sin(x * 0.7 + y * 0.31) * math.cos(y * 0.9)
        px += [b[0] * n, b[1] * n, b[2] * n, 1.0]
img.pixels = px
img.pack()
bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3, radius=10, location=(0, 0, 6))
rock = bpy.context.object
rock.name = "plus_test_rock"
me = rock.data
for v in me.vertices:  # flattened, chunky strata block
    v.co.x *= 1.3 + 0.12 * random.random()
    v.co.y *= 1.0 + 0.1 * random.random()
    v.co.z *= 0.7
    v.co.z = round(v.co.z / 2.5) * 2.5 * 0.6 + v.co.z * 0.4
# planar UVs from world XY->(x, y) so the bands are horizontal
bm = bmesh.new(); bm.from_mesh(me)
uv = bm.loops.layers.uv.active or bm.loops.layers.uv.new("UVMap")
for f in bm.faces:
    for l in f.loops:
        co = l.vert.co
        l[uv].uv = ((co.x + co.y) / 40.0 + 0.5, co.z / 20.0 + 0.5)
bm.to_mesh(me); bm.free()
me.materials.append(material("rock_red", (1, 1, 1, 1), image=img, rough=0.78))
bpy.ops.object.shade_smooth()
export("test_rock")

# ---------------------------------------------------------------- 3. skinned figure + one clip
reset()
scene = bpy.context.scene
scene.render.fps = 60
arm_data = bpy.data.armatures.new("figure_rig")
arm = bpy.data.objects.new("plus_test_figure", arm_data)
scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode='EDIT')
def bone(name, head, tail, parent=None):
    b = arm_data.edit_bones.new(name)
    b.head, b.tail = head, tail
    if parent: b.parent = arm_data.edit_bones[parent]
    return b
# Blender Z-up; exported Y-up. Figure ~16 u tall.
bone("root", (0, 0, 0), (0, 0, 6))
bone("body", (0, 0, 6), (0, 0, 12), "root")
bone("head", (0, 0, 12), (0, 0, 16), "body")
bone("arm_l", (2.5, 0, 11), (6.5, 0, 11), "body")
bone("arm_r", (-2.5, 0, 11), (-6.5, 0, 11), "body")
bpy.ops.object.mode_set(mode='OBJECT')

# mesh: boxes per bone, each fully weighted to its bone (rigid skin), one blend ring at the neck
parts = {"root": ((0, 0, 3), (2.4, 1.6, 3)), "body": ((0, 0, 9), (2.4, 1.6, 3)),
         "head": ((0, 0, 14), (1.8, 1.8, 2)), "arm_l": ((4.5, 0, 11), (2.0, 0.7, 0.7)),
         "arm_r": ((-4.5, 0, 11), (2.0, 0.7, 0.7))}
colors = {"root": (0.25, 0.30, 0.45, 1), "body": (0.85, 0.55, 0.20, 1), "head": (0.95, 0.80, 0.65, 1),
          "arm_l": (0.85, 0.55, 0.20, 1), "arm_r": (0.85, 0.55, 0.20, 1)}
me = bpy.data.meshes.new("figure_mesh")
obj = bpy.data.objects.new("figure_body", me)
scene.collection.objects.link(obj)
bm = bmesh.new()
groups = {}
vert_group = []
mat_index = {}
for i, (bn, (c, h)) in enumerate(parts.items()):
    mat_index[bn] = i
    me.materials.append(material("fig_" + bn, colors[bn], rough=0.6))
    ret = bmesh.ops.create_cube(bm, size=1.0)
    for v in ret["verts"]:
        v.co.x = c[0] + v.co.x * 2 * h[0]
        v.co.y = c[1] + v.co.y * 2 * h[1]
        v.co.z = c[2] + v.co.z * 2 * h[2]
        vert_group.append((v, bn))
    faces = {f for v in ret["verts"] for f in v.link_faces}
    for f in faces: f.material_index = i
bm.verts.index_update()
bm.to_mesh(me); bm.free()
for bn in parts: obj.vertex_groups.new(name=bn)
for vi, (v, bn) in enumerate(vert_group):
    obj.vertex_groups[bn].add([vi], 1.0, 'REPLACE')
obj.parent = arm
mod = obj.modifiers.new("Armature", 'ARMATURE'); mod.object = arm

# one clip: "wave" (60 frames, loops): body sways, arm_l waves, head nods
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode='POSE')
act = bpy.data.actions.new("wave")
arm.animation_data_create(); arm.animation_data.action = act
for fr, sway, wave, nod in [(1, 0, 0, 0), (16, 0.15, 0.9, 0.12), (31, 0, 0, 0), (46, -0.15, 0.9, -0.12), (61, 0, 0, 0)]:
    pb = arm.pose.bones
    for b in pb: b.rotation_mode = 'XYZ'
    pb["body"].rotation_euler = (0, 0, sway); pb["body"].keyframe_insert("rotation_euler", frame=fr)
    pb["arm_l"].rotation_euler = (wave, 0, 0); pb["arm_l"].keyframe_insert("rotation_euler", frame=fr)
    pb["head"].rotation_euler = (nod, 0, 0); pb["head"].keyframe_insert("rotation_euler", frame=fr)
scene.frame_start, scene.frame_end = 1, 61
bpy.ops.object.mode_set(mode='OBJECT')
export("test_figure")

with open(os.path.join(OUT, "export_manifest.json"), "w") as f:
    json.dump({"tool": "blender " + bpy.app.version_string, "script": "make_test_assets.py", "seed": 4,
               "assets": ["test_cube", "test_rock", "test_figure"], "units": "1 BU = 1 field unit"}, f, indent=1)
print("DONE")
