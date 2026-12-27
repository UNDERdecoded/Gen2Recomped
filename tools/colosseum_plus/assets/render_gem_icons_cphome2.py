# COLOSSEUM+ (CPLUS-HOMECOMING-2, "-- cphome2"): the BAG ICONS of the eighteen legendary gems - each original gem .glb
# (make_library_models_cphome2.py) rendered at four turn angles on a transparent background (frames <key>_<0..3>.png);
# tools/colosseum_plus/assets/compose_gem_icons_cphome2.py packs them into data/textures/gem_icons_cph2.png
# (18 rows x 4 columns, 96 px cells; plus/legends/GemView draws the turning icon in the bag's square).
#   blender.exe -b --factory-startup --python render_gem_icons_cphome2.py -- <glbdir> <framedir> [px]
import bpy, sys, os, math
from mathutils import Vector
argv = sys.argv[sys.argv.index("--") + 1:]
src, out = argv[0], argv[1]
PX = int(argv[2]) if len(argv) > 2 else 96
os.makedirs(out, exist_ok=True)
KEYS = ["rime", "storm", "ember", "magma", "tide", "eon_rose", "eon_azure", "silver", "sky", "boulder", "glacier", "iron",
        "wish", "meteor", "time", "rainbow", "gene", "psyche"]


def mats(obj):
    me = obj.data
    cname = me.color_attributes[0].name if len(me.color_attributes) else "Color"
    for slot in obj.material_slots:
        nm = slot.material.name if slot.material else "x_body"
        kind = next((k for k in ("shell", "glow", "vein", "body") if ("_" + k) in nm), "body")
        m = bpy.data.materials.new(nm + "_i"); m.use_nodes = True
        nt = m.node_tree
        for n in list(nt.nodes): nt.nodes.remove(n)
        o = nt.nodes.new("ShaderNodeOutputMaterial")
        vc = nt.nodes.new("ShaderNodeVertexColor"); vc.layer_name = cname
        if kind in ("glow", "vein"):
            em = nt.nodes.new("ShaderNodeEmission"); nt.links.new(vc.outputs["Color"], em.inputs["Color"])
            em.inputs["Strength"].default_value = 1.6
            nt.links.new(em.outputs[0], o.inputs["Surface"])
        else:
            b = nt.nodes.new("ShaderNodeBsdfPrincipled")
            nt.links.new(vc.outputs["Color"], b.inputs["Base Color"]); nt.links.new(vc.outputs["Color"], b.inputs["Emission Color"])
            b.inputs["Emission Strength"].default_value = 0.6; b.inputs["Roughness"].default_value = 0.12
            if kind == "shell":
                b.inputs["Alpha"].default_value = 0.7
                try: m.surface_render_method = "BLENDED"
                except Exception: m.blend_method = "BLEND"
            nt.links.new(b.outputs[0], o.inputs["Surface"])
        slot.material = m


for key in KEYS:
    fn = os.path.join(src, "lib_cph2_" + key + ".glb")
    if not os.path.exists(fn): continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=fn)
    sc = bpy.context.scene
    piv = bpy.data.objects.new("piv", None); sc.collection.objects.link(piv)
    for o in [o for o in sc.objects if o.type == "MESH"]:
        mats(o); o.parent = piv
    try: sc.render.engine = "BLENDER_EEVEE_NEXT"
    except Exception: sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x = sc.render.resolution_y = PX
    sc.render.film_transparent = True
    sc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
    w.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.4
    for nm, loc, en in (("key", (6, -8, 9), 900), ("fill", (-9, -4, 3), 300), ("back", (0, 9, 6), 500)):
        L = bpy.data.lights.new(nm, "AREA"); L.energy = en; L.size = 6
        lo = bpy.data.objects.new(nm, L); sc.collection.objects.link(lo); lo.location = loc
        lo.rotation_euler = (-Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.type = "ORTHO"; cam.data.ortho_scale = 8.4
    d = Vector((0.0, -math.cos(math.radians(12)), math.sin(math.radians(12))))
    cam.location = d * 30.0
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    for i in range(4):
        piv.rotation_euler = (0, 0, math.radians(-25 + 90 * i))
        sc.render.filepath = os.path.join(out, "%s_%d.png" % (key, i))
        bpy.ops.render.render(write_still=True)
    print("ICONS", key)
print("ICONS DONE")
