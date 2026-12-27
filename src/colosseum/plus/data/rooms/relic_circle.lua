-- COLOSSEUM+ LIGHT round 2 room "plus:relic_circle": THE RELIC HOLLOW, room 4 of 4 - THE RELIC CIRCLE (chapter I4 "The First
-- Glow", COLOSSEUM_PLUS.md 3.4 I4 / 7 / 9 #7). A round clearing at the Hollow's end, open to the sky through the forest
-- far above. LIGHT round 3 (the coordinator's critique: "a flat grass box with straight wall slabs, the dais a square
-- decal, blocky pillar stones"): the clearing is a sunken bowl - SCULPTED mossy rock faces all round (plus/light/LightCave,
-- the sanctuary's own cliff picture by reference) whose tops roll back into the forest floor, the sanctuary's pines on that
-- rim, uneven ground (polish/PolishRelief), the sanctuary's carved SUN-DAIS rebuilt as a ROUND STEPPED platform fitted into
-- the grass (its height is walked on), seven TAPERED, WEATHERED STANDING STONES with their glyphs cut into the faces that
-- look toward the camera, a low rocky lip on the south with the way back to the Echo Hall in it.
--   * the shining NATU on the middle stone (its disc battle model by reference, legends/LegendField legendShow): the BOND
--     encounter (quests/i4.lua `natu`, plus/light/LightBond);
--   * SEFA comes down once it has chosen Wes: the chapter's END BEAT (light.unlocked);
--   * the RING'S STONES: the RADIANT TRIAL (west, sun), the LIGHT RITUAL (east, cupped hands), the PRISM - the IRIDESCENT
--     trial (north, star; after E9), the teaching stone (north-west) - plus/light/LightRitual / LightField;
--   * the +250 Glow visit (LightData.places.relicCircle = this room's id; once per 2 hours of play per POKeMON).
local GRASS = { room = "M3_shrine_1F", mat = 1, px = { 770, 2, 252, 252 }, tile = 48 }
local CLIFF = { room = "M3_shrine_1F", mat = 1, px = { 770, 770, 252, 252 }, tile = 60 }
local CLIFF2 = { room = "M3_shrine_1F", mat = 1, px = { 770, 452, 252, 316 }, tile = 60 }
local DAISTEX = { room = "M3_shrine_1F", mat = 1, px = { 2, 514, 508, 508 }, tile = 152 }
local PAVE = { room = "M3_shrine_1F", mat = 1, px = { 2, 2, 124, 124 }, tile = 30 }
local SLAB = { room = "M3_shrine_1F", mat = 1, px = { 130, 2, 124, 124 }, tile = 30 }
local NATU = { flag = "i4.natu" }
local UNLOCKED = { flag = "light.unlocked" }
-- the dais: three low steps (each riser 1.4 u: walked over), the carved sun on the top, the NATU's drum in the middle
local DAIS = { x = 0, z = -20, steps = { { 84, 1.4 }, { 75, 2.8 }, { 66, 4.2 } }, pedestal = { 9, 7.5 }, texR = 70, pedestalOff = "e9.asked", -- (light4: the drum slides aside for E9)
  top = DAISTEX, side = SLAB, ring = SLAB }
return {
  kind = "room",
  outdoors = true,
  id = "plus:relic_circle",
  base = "M1_houseA_1F",
  title = "RELIC CIRCLE",
  -- 1 = in from the echo hall (south)
  entries = { { 0, 0, 182, 180 }, { 0, 0, 12, 0 }, { -138, 0, 4, 90 } }, -- light4: 2 = back up the spiral from the RELIC DEPTHS (on the dais, south of the drum); -- cpgems1: 3 = back from the RESONANCE ALTAR (west rock)
  ground = {
    seatProps = true, -- legends17 (coordinator): wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "canyon", x0 = -180, z0 = -230, x1 = 180, z1 = 214,
    wallH = -2, southH = -2, -- light3: the box walls are not drawn (collision only): the sculpted rock is LightCave's
    dress = { floor = GRASS, wall = CLIFF, trim = CLIFF2, plate = PAVE },
    -- collision: the rock's bays (the rounded corners), the standing stones, the NATU's drum
    blocks = {
      { -180, -230, -140, -196 }, { 140, -230, 180, -196 }, { -180, -196, -166, -150 }, { 166, -196, 180, -150 },
      { -180, 150, -172, 214 }, { 172, 150, 180, 214 },
      { -127, -26, -113, -14 }, { 113, -26, 127, -14 }, { -7, -146, 7, -134 }, { -92, -111, -78, -99 },
      { 78, -111, 92, -99 }, { -92, 59, -78, 71 }, { 78, 59, 92, 71 }, { -9, -29, 9, -11 },
    },
    polish = {
      faces = false,
      surfaces = { pave = PAVE },
      patches = { { x = 0, z = 120, r = 30, s = "pave", tint = { 220, 220, 210 } }, { x = 0, z = 82, r = 20, s = "pave", tint = { 220, 220, 210 } } },
      relief = {
        seed = 61,
        noise = { amp = 1.6, scale = 46 },
        mounds = { { -150, 120, 30, 26, 6 }, { 150, 110, 28, 26, 5 }, { -150, -90, 26, 34, 7 }, { 152, -80, 26, 34, 6 }, { -110, -190, 34, 22, 8 },
          { 110, -192, 34, 22, 8 }, { 0, -205, 40, 18, 6 }, { -60, 150, 22, 18, 2.5 }, { 70, 160, 22, 18, 2.5 },
          { -120, 140, 26, 22, 3 }, { 124, 130, 24, 22, 3 }, { -100, 40, 18, 16, 1.8 }, { 104, 30, 18, 16, 1.8 } }, -- (light4: gentle swells in the south half)
        flat = { { 0, -20, 92 }, { 0, 182, 26 } },
        lightDais = DAIS,
        shade = { k = 0.25 },
      },
    },
    light = { amb = { 0.5, 0.52, 0.46 }, inf = { { 0.1, 0.95, 0.25, 0.95, 0.86, 0.62 } },
      pts = { { 0, 70, -20, 1.0, 0.9, 0.6 }, { 0, 30, 140, 0.8, 0.78, 0.6 } } },
  },
  look = {
    cam = { dist = 230, pitch = 0.62 }, -- the framing camera (legends/LegendLook): wide enough for the walls, their carvings and the way on
    -- light3: the sunken clearing's rock (plus/light/LightCave): west -> north -> east, open on the camera's side
    cave = {
      pts = { { -182, 214 }, { -184, 130 }, { -182, 20 }, { -176, -110 }, { -164, -176 }, { -132, -214 }, { -70, -236 }, { 0, -240 },
        { 70, -236 }, { 132, -214 }, { 164, -176 }, { 176, -110 }, { 182, 20 }, { 184, 130 }, { 182, 214 } },
      h = 62, open = true, back = 30, amp = 14, scale = 24, foot = 3, tile = 56, seed = 7,
      tex = CLIFF, crownTex = GRASS, crown = 260, crownTile = 48, tint = { 230, 236, 220 }, topDark = 0.15,
      lip = { pts = { { -184, -30 }, { 30, 184 } }, z = 216, h = 6, r = 9 },
      apron = { z = 214, depth = 340, drop = 10, bump = 2, tex = GRASS },
    },
    dais = DAIS,
    stoneTex = SLAB,
    -- the ring's STANDING STONES (collision = ground.blocks); their glyphs gold once the Light is found
    stones = {
      { x = -120, z = -20, w = 7, d = 5.5, h = 40, f = 70, lean = 0.02, lx = -1, g = "sun", lit = UNLOCKED, gy = 22, gs = 5.2 },
      { x = 120, z = -20, w = 7, d = 5.5, h = 40, f = 290, lean = 0.02, lx = 1, g = "hands", lit = UNLOCKED, gy = 22, gs = 5.2 },
      { x = 0, z = -140, w = 7.5, d = 5.5, h = 46, f = 0, g = "star", lit = UNLOCKED, col = { 210, 230, 255 }, gy = 25, gs = 5.6 },
      { x = -85, z = -105, w = 6.5, d = 5, h = 36, f = 25, lean = 0.03, lz = -1, g = "stone", lit = UNLOCKED, gy = 20, gs = 5 },
      { x = 85, z = -105, w = 6.5, d = 5, h = 36, f = 335, lean = 0.03, lz = -1, g = "bird", lit = NATU, gy = 20, gs = 5 },
      { x = -85, z = 65, w = 6.5, d = 5, h = 34, f = 10, lean = 0.025, lx = -1, g = "eye", lit = UNLOCKED, gy = 19, gs = 5 },
      { x = 85, z = 65, w = 6.5, d = 5, h = 34, f = 350, lean = 0.025, lx = 1, g = "heart", lit = UNLOCKED, gy = 19, gs = 5 },
    },
    carvings = {
      -- the NATU's drum: a small sun on its rim (always faintly warm)
      { x = 0, y = 4.9, z = -10.6, f = 0, s = 1.4, g = "sun", glow = 0.5 },
    },
    shafts = { { 0, -24, 30, 200, a = 0.1 }, { -10, -30, 16, 200, a = 0.08 } },
    motes = { -90, -110, 90, 70, 40, 90 },
    -- light4 ROOM FULLNESS (plus/light/LightDress4): the pilgrims' STEPPING STONES up to the dais, old fallen stones in the
    -- grass, roots from the rim's pines creeping down the bowl, a plinth under each standing stone, butterflies / moths
    stepTex = PAVE,
    steps = { { pts = { { 0, 190 }, { -8, 150 }, { 6, 112 }, { 0, 70 } }, every = 12, size = 11, h = 0.5, wide = 3 },
      { pts = { { -100, -10 }, { -140, 30 }, { -150, 80 } }, every = 14, size = 8, h = 0.4, wide = 2, seed = 9 },
      { pts = { { 100, -10 }, { 140, 30 }, { 146, 70 } }, every = 14, size = 8, h = 0.4, wide = 2, seed = 11 } },
    plinthTex = SLAB,
    plinths = { { x = -120, z = -20, r = 9 }, { x = 120, z = -20, r = 9 }, { x = 0, z = -140, r = 9.5 }, { x = -85, z = -105, r = 8.5 },
      { x = 85, z = -105, r = 8.5 }, { x = -85, z = 65, r = 8.5 }, { x = 85, z = 65, r = 8.5 } },
    rubbleTex = CLIFF,
    rubble = { { -150, 160, 16, 9, s = 5.5 }, { 150, 166, 16, 9, s = 5.5 }, { -166, -40, 12, 7, s = 5 }, { 166, -30, 12, 7, s = 5 },
      { -120, -180, 16, 9, s = 5.5 }, { 120, -186, 16, 9, s = 5.5 }, { -40, -196, 10, 6, s = 3 }, { 46, -200, 10, 6, s = 3 },
      { -128, 110, 6, 4, s = 2.4 }, { 60, 128, 6, 4, s = 2.2 }, { -60, 120, 5, 3, s = 2 }, { -120, 150, 10, 6, s = 3.5 }, { 124, 140, 10, 6, s = 3.5 }, { -36, 70, 5, 3, s = 2 }, { 40, 60, 5, 3, s = 2 } },
    rootTex = CLIFF,
    roots = {
      { pts = { { -176, -110 }, { -150, -96 }, { -132, -100 } }, r0 = 6, r1 = 1.4, sink = 0.5, tint = { 170, 150, 120 } },
      { pts = { { 176, -110 }, { 150, -118 }, { 130, -112 } }, r0 = 6, r1 = 1.4, sink = 0.5, seed = 3, tint = { 170, 150, 120 } },
      { pts = { { -70, -236 }, { -60, -210 }, { -44, -200 } }, r0 = 6, r1 = 1.4, sink = 0.5, seed = 5, tint = { 170, 150, 120 } },
      { pts = { { 70, -236 }, { 64, -212 }, { 50, -204 } }, r0 = 6, r1 = 1.4, sink = 0.5, seed = 7, tint = { 170, 150, 120 } },
      { pts = { { -182, 120 }, { -160, 126 }, { -146, 140 } }, r0 = 5, r1 = 1.2, sink = 0.5, seed = 9, tint = { 170, 150, 120 } },
    },
    flies = { { -170, -200, 170, 180, 22, 6, 30, c = { 255, 240, 170 } } },
    -- light4: E9 - the drum OPENED (the sun-dais's way down to the RELIC DEPTHS, once the stone has sung: e9.asked)
    wellTex = SLAB, wells = { { x = 0, z = -20, r = 7.5, y = 4.25, rim = 1.6, when = "e9.asked" } },
    glows = {
      { -144, 6, 60, 9, c = { 1.0, 0.85, 0.4 }, a = 0.6, pulse = 1.8, when = { all = { { flag = "sq29.asked" }, { flag = "sq29.bloom4", is = false }, { flag = "light.night" } } } }, -- light3: a NIGHTBLOOM
      { 0, 12, -24, 18, c = { 1.0, 0.86, 0.5 }, a = 0.35, pulse = 1.1, when = { flag = "i4.natu", is = false } },
      { 0, 6, -20, 60, c = { 1.0, 0.9, 0.6 }, a = 0.16, pulse = 0.6 },
      { 0, 7, -20, 12, c = { 1.0, 0.85, 0.5 }, a = 0.4, pulse = 1.3, when = { flag = "e9.asked" } }, -- light4: gold rising out of the opened drum
    },
  },
  legendShow = { species = 177, x = 0, y = 7.5, z = -20, f = 0, h = 11, bob = 0.6, when = { flag = "i4.natu", is = false } },
  obstacles = {
    { id = "circle_sign", kind = "sign", x = -40, y = 0, z = 160, f = 0, look = "i4.circle_sign", piece = "original3.village_sign" },
  },
  npcs = {
    { id = "i4_sefa_circle", char = 17, x = 40, y = 0, z = 40, f = 270, talk = "i4.talk_sefa_circle", name = "i4.sefa_name", when = NATU },
  },
  triggers = {
    { id = "sq29_b4", x = -146, y = 0, z = 60, w = 10, d = 10, script = "sq29.bloom4", when = { all = { { flag = "sq29.asked" }, { flag = "sq29.bloom4", is = false }, { flag = "light.night" } } } }, -- light3
    { id = "lboard_circle", x = 0, y = 0, z = 150, w = 40, d = 14, script = "lboard.circle", when = { all = { { flag = "lboard.r2_on" }, { flag = "lboard.r2_walked", is = false } } } }, -- light3: the board's R2
    { id = "i4_circle_in", x = 0, y = 0, z = 166, w = 40, d = 14, script = "i4.circle" },
    { id = "i4_natu", x = 0, y = 0, z = 6, w = 16, d = 8, script = "i4.natu", when = { flag = "i4.natu", is = false } },
    { id = "i4_trial", x = -100, y = 0, z = -20, w = 8, d = 10, script = "i4.trial_stone" },
    { id = "i4_ritual", x = 100, y = 0, z = -20, w = 8, d = 10, script = "i4.ritual_stone" },
    { id = "i4_prism", x = 0, y = 0, z = -122, w = 10, d = 8, script = "i4.prism_stone" },
    { id = "i4_teach", x = -70, y = 0, z = -90, w = 8, d = 8, script = "i4.teach_stone" },
    { id = "e9_well_look", x = 0, y = 0, z = 2, w = 10, d = 5, script = "e9.well", when = { all = { { flag = "i4.natu" }, { flag = "e9.gate" }, { flag = "e9.door", is = false } } } }, -- light4: the drum (E9)
  },
  props = {
    { id = "sq29_bloom4", piece = "relic_forest.tall_plants", x = -144, y = 0, z = 60, f = 0, solid = false, when = { all = { { flag = "sq29.asked" }, { flag = "sq29.bloom4", is = false }, { flag = "light.night" } } } }, -- light3: SQ29
    -- the sanctuary's pines on the bowl's rim (by reference: up on the forest floor, behind the rock - nothing tall
    -- stands between the camera and the clearing), mossy mounds, roots and plants on the clearing's edge
    { id = "pine_1", piece = "relic_forest.tree_pine_a", x = -190, y = 60, z = -230, f = 0, scale = 1.5 },
    { id = "pine_2", piece = "relic_forest.tree_tall_a", x = 196, y = 60, z = -222, f = 0, scale = 1.5 },
    { id = "pine_3", piece = "relic_forest.tree_pine_c", x = -214, y = 60, z = -90, f = 0, scale = 1.5 },
    { id = "pine_4", piece = "relic_forest.tree_tall_d", x = 214, y = 60, z = -100, f = 0, scale = 1.5 },
    { id = "pine_5", piece = "relic_forest.tree_pine_b", x = -70, y = 60, z = -270, f = 0, scale = 1.4 },
    { id = "pine_6", piece = "relic_forest.tree_pine_d", x = 80, y = 60, z = -272, f = 0, scale = 1.4 },
    { id = "pine_7", piece = "relic_forest.tree_tall_b", x = 0, y = 60, z = -290, f = 0, scale = 1.5 },
    { id = "pine_8", piece = "relic_forest.tree_pine_a", x = -222, y = 60, z = 30, f = 0, scale = 1.3 },
    { id = "pine_9", piece = "relic_forest.tree_pine_b", x = 222, y = 60, z = 20, f = 0, scale = 1.3 },
    { id = "mound", piece = "relic_forest.mound_moss", x = 150, y = 0, z = -150, f = 0, scale = 0.45 },
    { id = "plants_1", piece = "relic_forest.tall_plants", x = -150, y = 0, z = 100, f = 0, solid = false },
    { id = "plants_2", piece = "relic_forest.tall_plants", x = 146, y = 0, z = 90, f = 0, solid = false },
    { id = "plants_3", piece = "relic_forest.tall_plants", x = -60, y = 0, z = -170, f = 0, solid = false },
    { id = "plants_4", piece = "relic_forest.tall_plants", x = 120, y = 0, z = 150, f = 0, solid = false },
    { id = "roots_1", piece = "relic_forest.root_arch_grass", x = -150, y = 0, z = -120, f = 0, scale = 0.8, solid = false },
    { id = "roots_2", piece = "relic_forest.root_snake", x = 136, y = 0, z = -130, f = 0, scale = 0.7, solid = false },
    { id = "roots_3", piece = "relic_forest.root_curl", x = -160, y = 0, z = 40, f = 0, scale = 0.6, solid = false },
    { id = "rock_1", piece = "relic_forest.rock_moss_a", x = 160, y = 0, z = 40, f = 0, scale = 0.9 },
    { id = "rock_2", piece = "relic_forest.rock_moss_b", x = -120, y = 0, z = 160, f = 0, scale = 0.9 },
    -- light4: flowers and ferns in clumps round the bowl's foot, bushes under the rim, a mossy stump - the clearing alive
    { id = "l4_bush1", piece = "mt_battle.bush_a", x = -164, y = 0, z = 130, f = 0, scale = 0.8, solid = false },
    { id = "l4_bush2", piece = "mt_battle.bush_c", x = 166, y = 0, z = 130, f = 0, scale = 0.8, solid = false },
    { id = "l4_bush3", piece = "mt_battle.bush_b", x = -150, y = 0, z = -150, f = 0, scale = 0.8, solid = false },
    { id = "l4_bush4", piece = "mt_battle.bush_d", x = 152, y = 0, z = -160, f = 0, scale = 0.8, solid = false },
    { id = "l4_fern1", piece = "mt_battle.fern_cluster_a", x = -164, y = 0, z = 0, f = 0, solid = false },
    { id = "l4_fern2", piece = "mt_battle.fern_cluster_b", x = 164, y = 0, z = -6, f = 0, solid = false },
    { id = "l4_fern3", piece = "mt_battle.fern_cluster_a", x = -90, y = 0, z = -190, f = 0, solid = false },
    { id = "l4_fern4", piece = "mt_battle.fern_cluster_b", x = 96, y = 0, z = -194, f = 0, solid = false },
    { id = "l4_flow1", piece = "mt_battle.flower_pink", x = -110, y = 0, z = 120, f = 0, solid = false },
    { id = "l4_flow2", piece = "mt_battle.flower_orange", x = 106, y = 0, z = 116, f = 0, solid = false },
    { id = "l4_flow3", piece = "mt_battle.flower_pink", x = -40, y = 0, z = -170, f = 0, solid = false },
    { id = "l4_flow4", piece = "mt_battle.flower_orange", x = 40, y = 0, z = -172, f = 0, solid = false },
    { id = "l4_flow5", piece = "mt_battle.flower_pink", x = 150, y = 0, z = 40, f = 0, solid = false },
    { id = "l4_flow6", piece = "mt_battle.flower_orange", x = -140, y = 0, z = -60, f = 0, solid = false },
    { id = "l4_sprout1", piece = "mt_battle.sprout", x = 56, y = 0, z = 100, f = 0, solid = false },
    { id = "l4_sprout2", piece = "mt_battle.sprout", x = -60, y = 0, z = 96, f = 0, solid = false },
    { id = "l4_stump", piece = "agate.stump", x = 140, y = 0, z = 170, f = 0, scale = 0.5 },
    -- light4: tall grasses grown up round the standing stones' backs (north of each: nothing hides a glyph)
    { id = "l4_tg1", piece = "relic_forest.tall_plants", x = -128, y = 0, z = -34, f = 0, solid = false },
    { id = "l4_tg2", piece = "relic_forest.tall_plants", x = 128, y = 0, z = -34, f = 0, solid = false },
    { id = "l4_tg3", piece = "relic_forest.tall_plants", x = -94, y = 0, z = -118, f = 0, solid = false },
    { id = "l4_tg4", piece = "relic_forest.tall_plants", x = 94, y = 0, z = -118, f = 0, solid = false },
    { id = "l4_tg5", piece = "relic_forest.tall_plants", x = 10, y = 0, z = -154, f = 0, solid = false },
    { id = "l4_tg6", piece = "relic_forest.tall_plants", x = -94, y = 0, z = 54, f = 0, solid = false },
    { id = "l4_tg7", piece = "relic_forest.tall_plants", x = 94, y = 0, z = 54, f = 0, solid = false },
    { id = "l4_fern5", piece = "mt_battle.fern_cluster_a", x = -126, y = 0, z = 150, f = 0, solid = false },
    { id = "l4_fern6", piece = "mt_battle.fern_cluster_b", x = 124, y = 0, z = 140, f = 0, solid = false },
    -- light4 (after the first look): the clearing's south half - low clumps and old stones either side of the pilgrims' path
    { id = "l4_s1", piece = "mt_battle.fern_cluster_b", x = -70, y = 0, z = 140, f = 0, solid = false },
    { id = "l4_s2", piece = "mt_battle.fern_cluster_a", x = 76, y = 0, z = 132, f = 0, solid = false },
    { id = "l4_s3", piece = "relic_forest.tall_plants", x = -110, y = 0, z = 90, f = 0, solid = false },
    { id = "l4_s4", piece = "relic_forest.tall_plants", x = 112, y = 0, z = 84, f = 0, solid = false },
    { id = "l4_s5", piece = "relic_forest.rock_moss_b", x = -46, y = 0, z = 172, f = 30, scale = 0.55 },
    { id = "l4_s6", piece = "relic_forest.rock_moss_a", x = 52, y = 0, z = 176, f = 0, scale = 0.5 },
    { id = "l4_s7", piece = "mt_battle.bush_e", x = -150, y = 0, z = 60, f = 0, scale = 0.7, solid = false },
    { id = "l4_s8", piece = "mt_battle.bush_b", x = 150, y = 0, z = 70, f = 0, scale = 0.7, solid = false },
    { id = "l4_s9", piece = "mt_battle.flower_pink", x = -30, y = 0, z = 120, f = 0, solid = false },
    { id = "l4_s10", piece = "mt_battle.flower_orange", x = 34, y = 0, z = 104, f = 0, solid = false },
    { id = "l4_s11", piece = "mt_battle.fern_cluster_a", x = -100, y = 0, z = 190, f = 0, solid = false },
    { id = "l4_s12", piece = "mt_battle.fern_cluster_b", x = 104, y = 0, z = 196, f = 0, solid = false },
    { id = "l4_moss2", piece = "relic_forest.mound_moss", x = -150, y = 0, z = -20, f = 0, scale = 0.4, solid = false },
    -- cpgems1: the RESONANCE ALTAR's doorway in the west rock (open frame, the Hollow's columns either side, lanterns)
    { id = "gsh_door_frame", piece = "bk_north.door_frame", x = -166, y = 0, z = 4, f = 90, kit = { dw = 20, dh = 26, open = true }, when = { all = { { credits = true }, { flag = "gcut.gem_held" } } } }, -- (first look: at -178 the rock face hid it)
    { id = "gsh_door_col_n", piece = "original3.ruin_column", x = -164, y = 0, z = -14, f = 90, scale = 1.3, when = { all = { { credits = true }, { flag = "gcut.gem_held" } } } },
    { id = "gsh_door_col_s", piece = "original3.ruin_column", x = -164, y = 0, z = 22, f = 90, scale = 1.3, when = { all = { { credits = true }, { flag = "gcut.gem_held" } } } },
    { id = "gsh_door_lamp", piece = "lights.barrel_lantern", x = -152, y = 0, z = 28, f = 0, solid = false, when = { all = { { credits = true }, { flag = "gcut.gem_held" } } } },
  },
  doors = {
    { id = "to_echo", x = 0, y = 0, z = 208, r = 10, to = { room = "plus:i4_echo", entry = 2 } },
    { id = "to_depths", x = 0, y = 0, z = -20, r = 15, to = { room = "plus:e9_well", entry = 1 }, when = { flag = "e9.asked" } }, -- light4: down the opened drum (E9)
    { id = "to_gem_altar", x = -160, y = 0, z = 4, r = 9, to = { room = "plus:gem_altar", entry = 1 }, when = { all = { { credits = true }, { flag = "gcut.gem_held" } } } }, -- cpgems1: the RESONANCE ALTAR (after the credits, a legendary gem held)
  },
}
