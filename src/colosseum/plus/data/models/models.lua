-- COLOSSEUM+ round 4: ORIGINAL test models made headless in Blender
-- (tools/colosseum_plus/make_test_assets.py: a cube, a textured rock, a small
-- skinned figure with one clip). No disc data. PlusModelImport converts each
-- .glb to the port's .cmdl / .canm in the save folder (guarded against the
-- player's disc) and the field draws them with the port's renderer.
-- A prop or npc uses one as model = "plus:<id>". Limits: PlusModelImport.LIMITS.
return {
  kind = "models",
  list = {
    { id = "test_cube", file = "models/test_cube.glb", title = "TEST: paint cube" },
    { id = "test_rock", file = "models/test_rock.glb", scale = 0.5, title = "TEST: strata rock (textured)" },
    { id = "test_figure", file = "models/test_figure.glb", title = "TEST: skinned figure (clip: wave)", loop = true },
  },
}
