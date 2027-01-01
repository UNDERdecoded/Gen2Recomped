-- COLOSSEUM+ asset library (JUMP round 1, 2026-12-22): ORIGINAL models for WES's JUMP AREAS (plus/jump, COLOSSEUM_PLUS.md 42):
-- running pillars, the runners' lookout, a step block, a bridge abutment with its broken footbridge, an aqueduct pier, the
-- take-off marker and broken planks. Made headless in Blender by tools/colosseum_plus/assets/make_library_models_j1.py
-- (seeded; no disc data). Each top's height / footprint matches its jump block exactly. assets/catalog/jump1.lua lists them.
return {
  kind = "models",
  list = {
    { id = "lib_j1_pillar_18", file = "models/lib_j1_pillar_18_cpm5.glb", title = "LIB-J1: Running pillar, top 18 u (r 12, ochre rim)" }, -- cpmodel5
    { id = "lib_j1_pillar_36", file = "models/lib_j1_pillar_36_cpm5.glb", title = "LIB-J1: Running pillar, top 36 u (r 12, ochre rim)" }, -- cpmodel5
    { id = "lib_j1_pillar_54", file = "models/lib_j1_pillar_54_cpm5.glb", title = "LIB-J1: Running pillar, top 54 u (r 12, ochre rim)" }, -- cpmodel5
    { id = "lib_j1_lookout_72", file = "models/lib_j1_lookout_72_ms7.glb", title = "LIB-J1: Runners' lookout, top 72 u (r 22, pennant, cairn)" },
    { id = "lib_j1_step_22", file = "models/lib_j1_step_22_ms6.glb", title = "LIB-J1: Step block 32 x 32, top 22 u" },
    { id = "lib_j1_abut_40", file = "models/lib_j1_abut_40_ms7.glb", title = "LIB-J1: Bridge abutment 40 x 40, top 40 u, broken footbridge on -Z" },
    { id = "lib_j1_pier_40", file = "models/lib_j1_pier_40_ms7.glb", title = "LIB-J1: Aqueduct pier 40 x 60, top 40 u (channel, arch springers)" },
    { id = "lib_j1_marker", file = "models/lib_j1_marker_cpm2.glb", title = "LIB-J1: Take-off marker (ochre-banded stake, white pennant)" }, -- cpmodel2: re-made (make_library_models_cpmodel2.py)
    { id = "lib_j1_planks", file = "models/lib_j1_planks_ms7.glb", title = "LIB-J1: Broken planks hanging off an edge (toward -Z)" },
    -- jump2: the rooms' tops as real stone (each top flat at its level's height over its whole rectangle) + the quarry's pieces
    { id = "lib_j1_q_t1", file = "models/lib_j1_q_t1.glb", title = "LIB-J2: Quarry terrace 80 x 80, top 22 (cut courses, shoring, spoil)" },
    { id = "lib_j1_q_t2", file = "models/lib_j1_q_t2.glb", title = "LIB-J2: Quarry terrace 80 x 60, top 44" },
    { id = "lib_j1_q_t3", file = "models/lib_j1_q_t3.glb", title = "LIB-J2: Quarry lookout cut 50 x 44, top 66" },
    { id = "lib_j1_q_m", file = "models/lib_j1_q_m.glb", title = "LIB-J2: Quarry gantry trestle 32 x 112, top 44" },
    { id = "lib_j1_q_g", file = "models/lib_j1_q_g.glb", title = "LIB-J2: Quarry high terrace 62 x 128, top 44" },
    { id = "lib_j1_c_c1", file = "models/lib_j1_c_c1_ms6.glb", title = "LIB-J2: Ruin plinth 32 x 62, top 20 (cornice, moss, fallen drums)" },
    { id = "lib_j1_c_c2", file = "models/lib_j1_c_c2_ms6.glb", title = "LIB-J2: Ruin plinth 32 x 62, top 40" },
    { id = "lib_j1_c_c3", file = "models/lib_j1_c_c3_ms6.glb", title = "LIB-J2: Ruin plinth 32 x 62, top 40 (b)" },
    { id = "lib_j1_c_dais", file = "models/lib_j1_c_dais_ms6.glb", title = "LIB-J2: Ruin dais 50 x 66, top 58" },
    { id = "lib_j1_winch", file = "models/lib_j1_winch_ms3.glb", title = "LIB-J2: Timber quarry derrick with winch, rope and a cut block" },
    { id = "lib_j1_cart", file = "models/lib_j1_cart_ms3.glb", title = "LIB-J2: Ore cart on a short rail run, loaded" },
    { id = "lib_j1_spoil", file = "models/lib_j1_spoil_cpm4.glb", title = "LIB-J2: Spoil heap of broken quarry stone" }, -- cpmodel4
    { id = "lib_j1_ladder", file = "models/lib_j1_ladder_ms7.glb", title = "LIB-J2: Broken ladder leaning on a face (toward -Z)" },
    { id = "lib_j1_e_l1", file = "models/lib_j1_e_l1_ms6.glb", title = "LIB-J2: Slot-canyon ledge 32 x 62, top 22 (red rock)" },
    { id = "lib_j1_e_l2", file = "models/lib_j1_e_l2_ms6.glb", title = "LIB-J2: Slot-canyon ledge 32 x 62, top 44" },
    { id = "lib_j1_e_l3", file = "models/lib_j1_e_l3_ms6.glb", title = "LIB-J2: Slot-canyon ledge 32 x 62, top 44 (b)" },
    { id = "lib_j1_e_l4", file = "models/lib_j1_e_l4_ms6.glb", title = "LIB-J2: Slot-canyon high ledge 48 x 72, top 66" },
    { id = "lib_j1_block_52", file = "models/lib_j1_block_52_ms6.glb", title = "LIB-J2: Cut-stone goal block 40 x 40, top 52" },
    { id = "lib_j1_house_20", file = "models/lib_j1_house_20_mb1.glb", title = "LIB-J2: Ruined tollhouse 40 x 40, flat roof at 20" }, -- mb1
    { id = "lib_j1_house_36", file = "models/lib_j1_house_36_mb1.glb", title = "LIB-J2: Ruined tollhouse 40 x 40, flat roof at 36" }, -- mb1
    { id = "lib_j1_house_50", file = "models/lib_j1_house_50_mb1.glb", title = "LIB-J2: Ruined tollhouse 40 x 40, flat roof at 50" }, -- mb1
    { id = "lib_j1_crumble_34", file = "models/lib_j1_crumble_34_ms7.glb", title = "LIB-J2: Crumbling slab on a rubble post, top 34 (it sinks)" },
  },
}
