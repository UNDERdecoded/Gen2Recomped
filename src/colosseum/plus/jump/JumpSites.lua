-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ JUMP round 1 (COLOSSEUM_PLUS.md 46): the JUMP AREAS - places only a jumper reaches - joined to the loaded
-- content at load time (PlusContent.load, one "-- jump1" line after ROAD-HM's): the road rooms' own files stay untouched.
--
-- ON THE ROADS (M.ROADS; an anchor at `z` along the road and `off` from the road centre there - the ROAD-HM convention; the
-- site's own local frame: u = outward from the road, v = along it): JUMP BLOCKS (plus/jump/JumpBlocks: pillars / boxes with
-- walkable tops) drawn by the original jump1 library pieces (road decor, baked with the road), finds / people / props on a
-- block's top (`on = <block id>`: WesJump seats them there every frame - the road seats people on the land), a sign, the
-- site's JUMP AREA (room.jump.areas: where the 3D jump rules apply).
--   R1 THE LONG ROAD   RUNNER'S PILLARS - RIDGE RUNNER KESTA (quest jump1: the TRAIL BOOTS), four pillars rising 18 / 36 /
--                      54 u to the runners' LOOKOUT (72 u) with KESTA's cache
--   R3 THE DUST ROAD   OLD WASH FOOTBRIDGE - a step block, the near abutment (40 u), the span fallen (a 52 u gap), the far
--                      abutment with the toll keeper's strongbox
--   R5 THE VALLEY ROAD VALLEY AQUEDUCT - a plinth, two piers 50 u apart; ACROBAT DASHA (a hidden trainer) on the far pier
-- THE ROOMS (M.ROOMS: hm/HmGround caves built by road/RoadHm1.buildRoom - the same organic floor, donor textures, dressing,
-- camera and way out as ROAD-HM's hidden rooms - with raised LEVELS for the jumps; the whole room is a jump area):
--   SPRINGSTONE QUARRY (R4 THE MINE ROAD): three terraces cut up the west wall (22 / 44 / 66 u) to a lookout; the broken
--                      loading gantry across two 40 u gaps to the high east terrace and QUARRY HAND COLE (hidden trainer)
--   WINDCUT COLONNADE  (R2 THE WASH ROAD): fallen columns as stepping stones (20 / 40 / 40 u, a 60 u gap) up to the dais
-- Every site is OPTIONAL (nothing on a chapter's way needs the jump). No soft-lock: every landing a jump allows has a way
-- back (no drop deeper than JumpPhys.MAX_DROP lands; every raised top is within MAX_UP of a lower top or the ground on
-- the way back; walking off a road block is a fall to the land) - tests/colosseum_jump1_test.lua walks every site.

local M = {}
M.stats = { roads = 0, rooms = 0, blocks = 0, errors = 0 }

local floor, sqrt, abs, max, min = math.floor, math.sqrt, math.abs, math.max, math.min
local TM = function(n) return 288 + n end

local function deep(t)
  if type(t) ~= "table" then return t end
  local o = {}
  for k, v in pairs(t) do o[k] = deep(v) end
  return o
end

-- ---- the road sites (site-local u = outward, v = along the road) -----------------------------------------------------
M.ROADS = {
  {
    id = "j1_r1_pillars", road = "plus:road_r1", z = 7700, off = -380, title = "RUNNER'S PILLARS",
    blocks = {
      { id = "p1", u = 0, v = 0, r = 12, h = 18, piece = "jump1.pillar_18" },
      { id = "p2", u = 50, v = 26, r = 12, h = 36, piece = "jump1.pillar_36" },
      { id = "p3", u = 98, v = 0, r = 12, h = 54, piece = "jump1.pillar_54" },
      { id = "look", u = 150, v = 30, r = 22, h = 72, piece = "jump1.lookout_72" },
    },
    finds = { { id = "j1_r1_cache", u = 150, v = 30, item = 109, n = 2, on = "look" } }, -- STAR PIECE x2 (KESTA's stash)
    npcs = { { id = "j1_kesta", char = 13, u = -46, v = -40, face = 60, talk = "jump1.talk_kesta", name = "jump1.kesta_name" } },
    signs = { { id = "j1_r1_sign", u = -64, v = 36, look = "jump1.pillars_sign", piece = "original3.signpost_old", face = 0 } },
    markers = { { u = -50, v = 2, face = 90 }, { u = -40, v = -16, face = 90 } },
    area = { u = 74, v = 12, r = 150 },
  },
  {
    id = "j1_r3_trestle", road = "plus:road_r3", z = 13800, off = -120, title = "OLD WASH FOOTBRIDGE",
    blocks = {
      { id = "step", u = 0, v = 0, w = 32, d = 32, h = 22, piece = "jump1.step_22" },
      { id = "a", u = 0, v = 56, w = 40, d = 40, h = 40, piece = "jump1.abut_40", face = 180 },
      { id = "b", u = 0, v = 148, w = 40, d = 40, h = 40, piece = "jump1.abut_40", face = 0 },
    },
    finds = { { id = "j1_r3_box", u = 0, v = 152, item = 25, n = 1, on = "b" } }, -- MAX REVIVE (the toll keeper's strongbox)
    signs = { { id = "j1_r3_sign", u = -40, v = -36, look = "jump1.trestle_sign", piece = "original3.signpost_old", face = 0 } },
    markers = { { u = 10, v = -52, face = 0 } },
    area = { u0 = -60, v0 = -90, u1 = 60, v1 = 200 },
  },
  {
    id = "j1_r5_aqueduct", road = "plus:road_r5", z = 7800, off = 380, title = "VALLEY AQUEDUCT",
    blocks = {
      { id = "plinth", u = 0, v = 0, w = 32, d = 32, h = 22, piece = "jump1.step_22" },
      { id = "p1", u = 56, v = 0, w = 40, d = 60, h = 40, piece = "jump1.pier_40" },
      { id = "p2", u = 146, v = 0, w = 40, d = 60, h = 40, piece = "jump1.pier_40" },
    },
    finds = { { id = "j1_r5_box", u = 140, v = -18, item = 69, n = 1, on = "p2" } }, -- PP UP
    npcs = { { id = "j1_dasha", char = 5, u = 152, v = 12, face = 270, trainer = "jump1.r5_dasha", name = "jump1.r5_dasha_name", on = "p2", optional = true } },
    signs = { { id = "j1_r5_sign", u = -42, v = -44, look = "jump1.aqueduct_sign", piece = "legends.standing_stone", scale = 0.5, face = 0 } },
    markers = { { u = -52, v = 4, face = 90 } },
    area = { u0 = -70, v0 = -80, u1 = 210, v1 = 80 },
  },
  -- ---- jump2 (user 2026-12-22: "Ensure more jump areas are added too") ----------------------------------------------------
  -- R6 THE LAB TRACK: a MESA-TOP CHAIN up the salt surveyors' old marks to their trig point
  {
    id = "j2_r6_mesa", road = "plus:road_r6", z = 9900, off = -360, title = "SURVEYORS' MESA",
    blocks = {
      { id = "step", u = 0, v = 0, w = 32, d = 32, h = 22, piece = "jump1.step_22" },
      { id = "pier", u = 56, v = 0, w = 40, d = 60, h = 40, piece = "jump1.pier_40" },
      { id = "spire", u = 104, v = 20, r = 12, h = 54, piece = "jump1.pillar_54" },
      { id = "trig", u = 160, v = 10, r = 22, h = 72, piece = "jump1.lookout_72" },
    },
    finds = { { id = "j2_r6_cache", u = 160, v = 10, item = 110, n = 2, on = "trig" } }, -- NUGGET x2 (the surveyors' cache)
    signs = { { id = "j2_r6_sign", u = -50, v = -40, look = "jump1.mesa_sign", piece = "legends.standing_stone", scale = 0.5, face = 0 } },
    markers = { { u = -52, v = 6, face = 90 } },
    area = { u = 80, v = 6, r = 160 },
  },
  -- R8 THE TOWER ROAD: the RUINED TOLLHOUSES - rooftop hops across a dead hamlet to ROOFRUNNER PIA
  {
    id = "j2_r8_roofs", road = "plus:road_r8", z = 9900, off = -380, title = "OLD TOLL HAMLET",
    blocks = {
      { id = "h1", u = 0, v = 0, w = 40, d = 40, h = 20, piece = "jump1.house_20", face = 270 },
      { id = "h2", u = 56, v = 0, w = 40, d = 40, h = 36, piece = "jump1.house_36", face = 270 },
      { id = "h3", u = 146, v = 0, w = 40, d = 40, h = 36, piece = "jump1.house_36", face = 270 },
      { id = "h4", u = 186, v = 0, w = 40, d = 40, h = 50, piece = "jump1.house_50", face = 270 }, -- (the land climbs toward the mesa behind it: here the roof stands 21 u over h3's)
    },
    finds = { { id = "j2_r8_box", u = 186, v = 2, item = 109, n = 1, on = "h4" } }, -- STAR PIECE
    npcs = { { id = "j2_pia", char = 6, u = 194, v = -12, face = 90, trainer = "jump1.r8_pia", name = "jump1.r8_pia_name", on = "h4", optional = true } },
    signs = { { id = "j2_r8_sign", u = -44, v = -40, look = "jump1.hamlet_sign", piece = "original3.signpost_old", face = 0 } },
    markers = { { u = -50, v = 6, face = 90 } },
    area = { u0 = -70, v0 = -70, u1 = 260, v1 = 70 },
  },
  -- R11 THE COAST ROAD: SEA STACKS in the salt lagoon (the stacks' tops stand out of the water; a miss lands on the shore)
  {
    id = "j2_r11_stacks", road = "plus:road_r11", z = 10300, off = -436, title = "THE LAGOON STACKS", shore = true, -- (the anchor on the lagoon's east shore; u runs out over the water)
    blocks = {
      { id = "s1", u = 64, v = 0, r = 12, h = 20, piece = "jump1.pillar_36", modelH = 36 },
      { id = "s2", u = 126, v = 10, r = 12, h = 20, piece = "jump1.pillar_36", modelH = 36 },
      { id = "s3", u = 196, v = 0, r = 12, h = 20, piece = "jump1.pillar_36", modelH = 36 },
      { id = "s4", u = 276, v = 0, w = 40, d = 60, h = 22, piece = "jump1.pier_40", modelH = 40 },
    },
    finds = { { id = "j2_r11_box", u = 276, v = 10, item = 68, n = 1, on = "s4" } }, -- RARE CANDY
    signs = { { id = "j2_r11_sign", u = -30, v = -60, look = "jump1.stacks_sign", piece = "original3.signpost_old", face = 0 } },
    area = { u0 = -60, v0 = -90, u1 = 310, v1 = 90 },
  },
  -- R12 THE WIND ROAD (the canyon): the CRUMBLING RUN - three slabs that sink a moment after they are stood on
  {
    id = "j2_r12_crumble", road = "plus:road_r12", z = 7300, off = -120, title = "THE CRUMBLING RUN",
    blocks = {
      { id = "s", u = 0, v = 0, w = 32, d = 32, h = 22, piece = "jump1.step_22" },
      { id = "c1", u = 0, v = 60, w = 30, d = 30, h = 34, piece = "jump1.crumble_34", crumble = 1.4, respawn = 3.5 },
      { id = "c2", u = 0, v = 132, w = 30, d = 30, h = 34, piece = "jump1.crumble_34", crumble = 1.4, respawn = 3.5 },
      { id = "c3", u = 0, v = 204, w = 30, d = 30, h = 34, piece = "jump1.crumble_34", crumble = 1.4, respawn = 3.5 },
      { id = "goal", u = 0, v = 266, w = 40, d = 40, h = 52, piece = "jump1.block_52" },
    },
    finds = { { id = "j2_r12_box", u = 0, v = 270, item = TM(32), n = 1, on = "goal" } }, -- TM32
    signs = { { id = "j2_r12_sign", u = -44, v = -30, look = "jump1.crumble_sign", piece = "original3.signpost_old", face = 0 } },
    markers = { { u = 10, v = -52, face = 0 } },
    area = { u0 = -60, v0 = -80, u1 = 60, v1 = 310 },
  },
  -- R14 THE SHARD FIELD: three crystal-veined spires; a glint on the last one's top (a hidden find)
  {
    id = "j2_r14_spires", road = "plus:road_r14", z = 4500, off = 360, title = "THE SHARD SPIRES",
    blocks = {
      { id = "p1", u = 0, v = 0, r = 12, h = 18, piece = "jump1.pillar_18" },
      { id = "p2", u = 50, v = 26, r = 12, h = 36, piece = "jump1.pillar_36" },
      { id = "p3", u = 98, v = 0, r = 12, h = 54, piece = "jump1.pillar_54" },
    },
    finds = { { id = "j2_r14_glint", u = 98, v = 0, item = 109, n = 1, hidden = true, on = "p3" } }, -- STAR PIECE (hidden: a glint)
    signs = { { id = "j2_r14_sign", u = -50, v = -36, look = "jump1.spires_sign", piece = "legends.standing_stone", scale = 0.5, face = 0 } },
    markers = { { u = -50, v = 2, face = 90 } },
    area = { u = 50, v = 10, r = 120 },
  },
}

-- ---- the rooms (local units; bounds -160..160 x -220..200, the way in at the south porch) -----------------------------
M.ROOMS = {
  ["plus:j1_quarry"] = {
    title = "SPRINGSTONE QUARRY", road = "plus:road_r4", donor = "plus:r3_hollow", look = "mine", seed = 61,
    gate = { z = 4300, off = -320 },
    shape = { chambers = { { 0, 128, 70 }, { -88, -70, 96 }, { 48, -100, 84 } },
      paths = { { pts = { { 0, 140 }, { -30, 50 }, { -80, -30 } }, w = 70 }, { pts = { { 20, 110 }, { 50, 20 }, { 70, -70 } }, w = 58 },
        { pts = { { -60, 100 }, { -120, 70 }, { -136, 30 } }, w = 30 } },
      nooks = { { 110, 60, 26 }, { -130, 110, 22 }, { 120, -170, 24 }, { 10, -190, 22 } },
      pillars = { { 40, 60, 8 } } },
    levels = {
      { -142, -60, -62, 20, 22, jump = "t1", model = "jump1.q_t1" },       -- TERRACE 1 (from the floor)
      { -142, -148, -62, -88, 44, jump = "t2", model = "jump1.q_t2" },     -- TERRACE 2
      { -148, -210, -98, -166, 66, jump = "t3", model = "jump1.q_t3" },    -- the LOOKOUT cut
      { -22, -212, 10, -100, 44, jump = "m", model = "jump1.q_m" },       -- the gantry's middle trestle (cut back to the rock: no floor behind it the camera cannot see)
      { 50, -212, 112, -84, 44, jump = "g", model = "jump1.q_g" },        -- the HIGH EAST TERRACE (likewise)
    },
    finds = { { id = "j1_q_candy", x = -123, z = -190, item = 68, n = 1 }, { id = "j1_q_nugget", x = 96, z = -126, item = 110, n = 1, hidden = true } }, -- RARE CANDY, NUGGET
    npcs = { { id = "j1_cole", char = 18, x = 74, y = 44, z = -108, f = 270, trainer = "jump1.quarry_cole", name = "jump1.quarry_cole_name", optional = true } },
    obstacles = {
      { id = "j1_q_board", kind = "sign", x = -26, y = 0, z = 74, piece = "original3.village_sign", scale = 0.8, look = "jump1.quarry_board", uxHint = { icon = "clue" } },
      { id = "j1_q_gantry", kind = "sign", x = 80, y = 0, z = -62, piece = "desert.stone_b", scale = 0.6, look = "jump1.quarry_gantry_look", uxHint = { icon = "clue" } },
    },
    -- visual cues: take-off markers on the rims, the broken gantry's planks at its gaps
    jumpProps = {
      { piece = "jump1.marker", x = -70, y = 22, z = -56, f = 0 }, { piece = "jump1.marker", x = -70, y = 44, z = -144, f = 0 },
      { piece = "jump1.marker", x = -66, y = 44, z = -96, f = 90 }, { piece = "jump1.marker", x = 6, y = 44, z = -104, f = 90 },
      { piece = "jump1.marker", x = -112, y = 22, z = 14, f = 180 },
      { piece = "jump1.planks", x = -62, y = 44, z = -120, f = 270 }, { piece = "jump1.planks", x = -22, y = 44, z = -120, f = 90 },
      { piece = "jump1.planks", x = 10, y = 44, z = -120, f = 270 }, { piece = "jump1.planks", x = 50, y = 44, z = -116, f = 90 },
    },
    landmarks = { { "pyrite.crates_low", 60, 40, 10, 0.9 }, { "desert.rock_pair_tall", 120, -20, 90, 0.8 } },
    -- jump2: the quarry at work (original pieces; nothing solid under a jump's path)
    -- cpol2 (coordinator: "the terraces still read as rectangular boxes overall"): STEPPED CORNER SPURS (benches stepping down
    -- and out round the corners) and PARTIAL COLLAPSES (scree and tumbled blocks under the faces' fallen courses) - the plan
    -- and the silhouette broken; each a solid footprint (M.OUTWORK_FOOT), none in a jump's lane or under a ladder
    outworks = {
      { "cpol2.q_spur", -62, 20, 0, 0.5 }, { "cpol2.q_spur", -142, 20, 270, 0.4 }, { "cpol2.q_collapse", -92, 20, 0, 0.85 },
      { "cpol2.q_collapse", -128, -88, 0, 1.0 }, { "cpol2.q_spur", -98, -210, 90, 1.3 }, { "cpol2.q_collapse", -6, -100, 0, 0.95 },
      { "cpol2.q_spur", 112, -84, 0, 0.8 }, { "cpol2.q_spur", 112, -212, 90, 1.0 }, { "cpol2.q_collapse", 71, -84, 0, 1.0 },
    },
    dress2 = { { "jump1.winch", 128, -46, 250, 1.0, solid = true }, --[[ cpol2: off the high terrace's corner spur (was 120, -58) ]] { "jump1.cart", 24, -40, 20, 1.0, solid = true }, { "jump1.spoil", 116, 64, 0, 1.0, solid = true },
      { "jump1.spoil", -128, 104, 40, 0.8, solid = true }, { "jump1.ladder", -120, 25, 0, 1.0, solid = false, coll = "none" }, { "jump1.cart", -40, 120, 70, 1.0, solid = true } },
  },
  -- jump2: ECHO LEDGES (R9 THE CANYON ROAD): a slot canyon open to the sky, ledges up its back wall to CLIFF CLIMBER RHEA's
  -- high nook (the row runs east along the back rock: nothing walkable behind a tall ledge)
  ["plus:j2_ledges"] = {
    title = "ECHO LEDGES", road = "plus:road_r9", donor = "plus:r9_slot", look = "canyon", seed = 63,
    gate = { z = 10400, off = 170 },
    shape = { chambers = { { 0, 128, 70 }, { 0, -20, 96 }, { -100, -168, 52 }, { 100, -164, 56 } },
      paths = { { pts = { { 0, 130 }, { 0, -110 } }, w = 72 }, { pts = { { -140, -170 }, { 140, -170 } }, w = 84 },
        { pts = { { 40, 110 }, { 110, 80 }, { 130, 30 } }, w = 30 } },
      nooks = { { -110, 100, 26 }, { 120, 20, 22 }, { -126, 30, 22 }, { -100, -50, 24 } } },
    levels = {
      { -140, -212, -108, -150, 22, jump = "e1", model = "jump1.e_l1" },
      { -74, -212, -42, -150, 44, jump = "e2", model = "jump1.e_l2" },
      { 8, -212, 40, -150, 44, jump = "e3", model = "jump1.e_l3" },
      { 74, -212, 122, -140, 66, jump = "e4", model = "jump1.e_l4" },
    },
    finds = { { id = "j2_e_revive", x = 100, z = -186, item = 25, n = 1 } }, -- MAX REVIVE in the high nook
    npcs = { { id = "j2_rhea", char = 18, x = 86, y = 66, z = -166, f = 270, trainer = "jump1.e_rhea", name = "jump1.e_rhea_name", optional = true } },
    obstacles = {
      { id = "j2_e_lore", kind = "sign", x = -30, y = 0, z = 74, piece = "legends.standing_stone", scale = 0.55, look = "jump1.ledges_lore", uxHint = { icon = "clue" } },
    },
    jumpProps = {
      { piece = "jump1.marker", x = -112, y = 22, z = -154, f = 90 }, { piece = "jump1.marker", x = -46, y = 44, z = -154, f = 90 },
      { piece = "jump1.marker", x = 36, y = 44, z = -154, f = 90 }, { piece = "jump1.marker", x = -150, y = 0, z = -140, f = 90 },
    },
    dress2 = { { "desert.rock_pair_tall", 120, 50, 90, 0.8, solid = true }, { "original3.dry_grass", -60, 20, 0, 1.0, solid = false, coll = "none" },
      { "desert.rock_shards", 30, -60, 30, 0.8, solid = false, coll = "none" }, { "desert.hoodoo_a", -120, 60, 0, 0.35, solid = true } },
    landmarks = { { "desert.hoodoo_pair", -40, -40, 0, 0.45 }, { "desert.rock_pair_tall", 60, 0, 90, 0.7 }, { "original3.bones", 20, 60, 0, 0.8 },
      { "desert.rock_split", -30, -10, 20, 0.55 }, { "desert.stone_c", 24, 14, 0, 0.8 }, { "desert.rock_blocks", 14, -56, 40, 0.45 } }, -- (the floor's middle: fallen blocks)
  },
  ["plus:j1_colonnade"] = {
    title = "WINDCUT COLONNADE", road = "plus:road_r2", donor = "plus:r9_slot", look = "vault", seed = 62,
    gate = { z = 17200, off = 430 },
    -- the fallen columns stand in a row against the gallery's back rock (nothing walkable behind a tall stone: the camera
    -- always sees Wes) and the jumps run east along it
    shape = { chambers = { { 0, 128, 72 }, { 0, -20, 100 }, { -100, -168, 52 }, { 100, -168, 52 } },
      paths = { { pts = { { 0, 130 }, { 0, -110 } }, w = 76 }, { pts = { { -140, -170 }, { 140, -170 } }, w = 84 },
        { pts = { { -40, 110 }, { -110, 80 }, { -130, 30 } }, w = 30 } },
      nooks = { { 100, 100, 26 }, { 116, 20, 22 }, { -126, 40, 22 }, { -100, -40, 24 } } },
    -- (each pair of tops lies so the jump UP lands - 57 u on for +20 - and the jump back DOWN lands too - 82 u on: the
    --  stones are 32 u long along the line; c2 -> c3 is a 50 u gap at one height, 72 u on; the dais takes +18 / -18)
    levels = {
      { -130, -212, -98, -150, 20, jump = "c1", model = "jump1.c_c1" },
      { -64, -212, -32, -150, 40, jump = "c2", model = "jump1.c_c2" },
      { 18, -212, 50, -150, 40, jump = "c3", model = "jump1.c_c3" },
      { 84, -212, 134, -146, 58, jump = "dais", model = "jump1.c_dais" },
    },
    finds = { { id = "j1_c_ppmax", x = 109, z = -180, item = 71, n = 1 } }, -- PP MAX on the dais
    obstacles = {
      { id = "j1_c_lore", kind = "sign", x = -40, y = 0, z = 80, piece = "legends.standing_stone", scale = 0.55, look = "jump1.colonnade_lore", uxHint = { icon = "clue" } },
    },
    jumpProps = {
      { piece = "jump1.marker", x = -102, y = 20, z = -154, f = 90 }, { piece = "jump1.marker", x = -36, y = 40, z = -154, f = 90 },
      { piece = "jump1.marker", x = 46, y = 40, z = -154, f = 90 }, { piece = "jump1.marker", x = 88, y = 58, z = -150, f = 270 },
      { piece = "jump1.marker", x = -150, y = 0, z = -140, f = 90 },
    },
    landmarks = { { "original3.ruin_column", -70, -20, 0, 1.0 }, { "original3.ruin_column", 70, -40, 20, 0.9 }, { "original3.ruin_column", -8, -112, 40, 0.8 },
      { "original3.ruin_column", -30, -24, 15, 0.65 }, { "desert.rock_blocks", 26, 8, 30, 0.45 }, { "original3.ruin_column", 18, -52, 70, 0.6 }, -- (the court's middle: fallen drums)
      { "original3.ruin_column", 66, -128, 10, 0.85 } },
  },
}

-- ---- geometry ----------------------------------------------------------------------------------------------------------
-- a road site's local (u, v) -> road units (x, z): rigid at the anchor (u outward from the road)
function M.anchor(road, s)
  local T = require("src.colosseum.plus.road.Terrain")
  local rx = T.curve(road.segment.curve or { { 0, 0 } })
  local ax = rx(s.z) + s.off
  local side = (s.off < 0) and -1 or 1
  return ax, s.z, side
end
function M.toRoad(s, ax, az, side, u, v) return ax + side * u, az + v end

-- the site's blocks in road units ({ id, x, z, r, h } / { id, x0, z0, x1, z1, h })
function M.siteBlocks(road, s)
  local ax, az, side = M.anchor(road, s)
  local out = {}
  for _, b in ipairs(s.blocks) do
    local x, z = M.toRoad(s, ax, az, side, b.u, b.v)
    if b.r then out[#out + 1] = { id = s.id .. ":" .. b.id, x = floor(x + 0.5), z = floor(z + 0.5), r = b.r, h = b.h }
    else
      local hw, hd = b.w / 2, b.d / 2
      out[#out + 1] = { id = s.id .. ":" .. b.id, x0 = floor(x - hw + 0.5), z0 = floor(z - hd + 0.5), x1 = floor(x + hw + 0.5), z1 = floor(z + hd + 0.5), h = b.h }
    end
  end
  return out
end

-- ---- the road side (one site) ------------------------------------------------------------------------------------------
local function decorOf(road)
  local seg = road.segment
  seg.decor = seg.decor or {}
  seg.decor.place = seg.decor.place or {}
  return seg.decor.place
end

function M.roadSite(c, s)
  local road = c.rooms[s.road]
  if not (road and type(road.segment) == "table") then return nil, "road " .. tostring(s.road) .. " not loaded" end
  local ax, az, side = M.anchor(road, s)
  local function at(u, v) return M.toRoad(s, ax, az, side, u, v) end
  road.jump = road.jump or { areas = {}, blocks = {}, sites = {} }
  local J = road.jump
  local place = decorOf(road)
  local blocks = M.siteBlocks(road, s)
  local byId = {}
  for i, b in ipairs(blocks) do
    J.blocks[#J.blocks + 1] = b
    byId[s.blocks[i].id] = b
    M.stats.blocks = M.stats.blocks + 1
    local sb = s.blocks[i]
    local x, z = at(sb.u, sb.v)
    if s.shore then
      -- jump2: a stack in water: its base is the SHORE's height at the site's anchor (the tops stand that much over the shore,
      -- whatever the bed does); the model is a prop seated with its top on the block's (M.seat)
      b.baseAt = { ax, az }
      road.props = road.props or {}
      road.props[#road.props + 1] = { id = b.id .. "_stack", piece = sb.piece, x = floor(x + 0.5), y = 0, z = floor(z + 0.5), f = sb.face or 0, solid = false, coll = "none",
        jumpTopOf = b.id, modelH = sb.modelH or sb.h, jump1 = s.id }
    elseif sb.crumble then
      -- jump2: a crumbling slab moves (it sinks and comes back): a road PROP (an actor), seated each frame by M.seat
      b.crumble, b.respawn = sb.crumble, sb.respawn or 3.5
      road.props = road.props or {}
      road.props[#road.props + 1] = { id = b.id .. "_slab", piece = sb.piece, x = floor(x + 0.5), y = 0, z = floor(z + 0.5), f = sb.face or 0, solid = false, coll = "none",
        jumpCrumble = b.id, jump1 = s.id }
    else
      -- (the model's own facing: a road-units heading; a box stays axis-aligned in road units)
      place[#place + 1] = { sb.piece, floor(x + 0.5), floor(z + 0.5), sb.face or 0, 1.0, solid = false, jump1 = s.id }
    end
  end
  local a = s.area
  if a.r then local x, z = at(a.u, a.v); J.areas[#J.areas + 1] = { x = floor(x + 0.5), z = floor(z + 0.5), r = a.r, site = s.id }
  else
    local x0, z0 = at(a.u0, a.v0)
    local x1, z1 = at(a.u1, a.v1)
    J.areas[#J.areas + 1] = { min(x0, x1), min(z0, z1), max(x0, x1), max(z0, z1), site = s.id }
  end
  J.sites[#J.sites + 1] = s.id
  for _, mk in ipairs(s.markers or {}) do
    local x, z = at(mk.u, mk.v)
    place[#place + 1] = { "jump1.marker", floor(x + 0.5), floor(z + 0.5), mk.face or 0, 1.0, solid = false, jump1 = s.id }
  end
  road.finds = road.finds or {}
  for _, e in ipairs(s.finds or {}) do
    local x, z = at(e.u, e.v)
    road.finds[#road.finds + 1] = { id = e.id, x = floor(x + 0.5), z = floor(z + 0.5), item = e.item, n = e.n, hidden = e.hidden, jumpOn = e.on and byId[e.on].id or nil, jump1 = s.id }
  end
  road.npcs = road.npcs or {}
  for _, n in ipairs(s.npcs or {}) do
    local x, z = at(n.u, n.v)
    road.npcs[#road.npcs + 1] = { id = n.id, char = n.char, x = floor(x + 0.5), y = 0, z = floor(z + 0.5), f = n.face or 0, talk = n.talk, trainer = n.trainer,
      name = n.name, optional = n.optional, jumpOn = n.on and byId[n.on].id or nil, jump1 = s.id }
  end
  road.obstacles = road.obstacles or {}
  for _, g in ipairs(s.signs or {}) do
    local x, z = at(g.u, g.v)
    road.obstacles[#road.obstacles + 1] = { id = g.id, kind = "sign", x = floor(x + 0.5), y = 0, z = floor(z + 0.5), f = g.face or 0, look = g.look, piece = g.piece,
      scale = g.scale, _legendSign = "jump1", uxHint = { icon = "clue" }, jump1 = s.id }
  end
  M.stats.roads = M.stats.roads + 1
  return true
end

-- ---- the rooms' mouths on their roads (ROAD-HM's "open" mouth: a worn path of stones that ends at a cave mouth) -------
M.MOUTH = { mine = "road_pola.cave_mouth", vault = "road_pola.cave_mouth_sand", desert = "road_pola.cave_mouth_sand" }
function M.roadMouth(c, id, spec)
  local road = c.rooms[spec.road]
  if not (road and type(road.segment) == "table") then return nil, "road " .. tostring(spec.road) .. " not loaded" end
  local T = require("src.colosseum.plus.road.Terrain")
  local rx = T.curve(road.segment.curve or { { 0, 0 } })
  local g = spec.gate
  local x, z = floor(rx(g.z) + g.off + 0.5), g.z
  local s = (g.off < 0) and 1 or -1 -- (+1: the road lies at +x of the mouth)
  local face = (s > 0) and 90 or 270
  local LE = require("src.colosseum.plus.legends.LegendEntries")
  local back = LE.add(road, spec.road, "jump1:" .. id, { x + s * 56, 0, z + 12, 0 })
  road.doors = road.doors or {}
  road.doors[#road.doors + 1] = { id = "j1_to_" .. id:gsub("^plus:", ""), x = x, y = 0, z = z, r = 14, h = 4000, to = { room = id, entry = 1 }, noTour = true, jump1 = id }
  local place = decorOf(road)
  place[#place + 1] = { M.MOUTH[spec.look] or "road_pola.cave_mouth", x - s * 6, z, face, 1.0, solid = false, jump1 = id }
  place[#place + 1] = { "desert.boulder_c", x - s * 30, z - 46, face + 20, 0.55, jump1 = id }
  place[#place + 1] = { "desert.boulder_e", x - s * 30, z + 46, face - 30, 0.55, jump1 = id }
  place[#place + 1] = { "desert.rock_stack", x - s * 74, z + 6, face, 1.0, jump1 = id }
  for i = 0, 3 do
    place[#place + 1] = { (i % 2 == 0) and "desert.stone_a" or "desert.stone_b", x + s * (70 + i * 44), z + ((i % 2 == 0) and 22 or -22), face + i * 37, 0.45, solid = false, jump1 = id }
  end
  -- the runners' ochre mark on the mouth's cheek: a marker stake where the path ends
  place[#place + 1] = { "jump1.marker", x + s * 36, z + 30, face, 1.0, solid = false, jump1 = id }
  return back, x, z
end

-- cpol2: the outworks' footprints (field-local at f 0, scale 1: x east, z south; make_library_models_cpol2.py SPUR_FOOT /
-- COLLAPSE_FOOT) and their solid boxes in room units (turned as plus/assets/PiecesField turns a piece: x + c*lx + s*lz,
-- z - s*lx + c*lz)
M.OUTWORK_FOOT = {
  ["cpol2.q_spur"] = { { -31, 0, 19, 21 }, { 0, -24, 19, 21 } },
  ["cpol2.q_collapse"] = { { -13, 0, 13, 15 } },
}
function M.outworkBlocks(spec)
  local out = {}
  for _, o in ipairs(spec.outworks or {}) do
    local r = math.rad(o[4] or 0)
    local c, s, k = math.cos(r), math.sin(r), o[5] or 1
    for _, q in ipairs(M.OUTWORK_FOOT[o[1]] or {}) do
      local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
      for _, p in ipairs({ { q[1], q[2] }, { q[3], q[2] }, { q[3], q[4] }, { q[1], q[4] } }) do
        local lx, lz = p[1] * k, p[2] * k
        local wx, wz = o[2] + c * lx + s * lz, o[3] - s * lx + c * lz
        x0, z0, x1, z1 = min(x0, wx), min(z0, wz), max(x1, wx), max(z1, wz)
      end
      out[#out + 1] = { floor(x0 + 0.5), floor(z0 + 0.5), floor(x1 + 0.5), floor(z1 + 0.5), outwork = o[1] }
    end
  end
  return out
end

-- ---- one room ------------------------------------------------------------------------------------------------------------
function M.buildRoom(c, id, spec, backEntry)
  local RH = require("src.colosseum.plus.road.RoadHm1")
  local s2 = deep(spec)
  -- (RoadHm1.buildRoom's level boxes are plain { x0, z0, x1, z1, h })
  s2.levels = {}
  for _, l in ipairs(spec.levels) do s2.levels[#s2.levels + 1] = { l[1], l[2], l[3], l[4], l[5] } end
  s2.npcs = deep(spec.npcs)
  local rec = RH.buildRoom(c, id, s2, backEntry)
  rec.roadhm1 = nil
  rec.jump1 = true
  rec.title = spec.title
  local B = require("src.colosseum.plus.road.RoadHm1Sites").BOUNDS
  rec.jump = { areas = { { B.x0, B.z0, B.x1, B.z1 + 40, room = id } }, levels = deep(spec.levels) }
  -- jump2: the tops drawn as real stone (quarry terraces / ruin plinths: original models, each top flat at the level's
  -- height over its whole rectangle) instead of HmGround's plain boxes; an OPEN-AIR room (no cave black past the rock:
  -- the clock's sky and light, M.roomLight); the quarry's working pieces
  rec.ground.noLevelDraw = true
  rec.ground.clear = nil
  rec.openAir = true
  for _, l in ipairs(spec.levels) do
    if l.model then
      rec.props[#rec.props + 1] = { id = ("j1lv_%s_%s"):format(id:gsub("^plus:", ""), l.jump), piece = l.model, x = (l[1] + l[3]) / 2, y = 0, z = (l[2] + l[4]) / 2, f = 0,
        solid = false, coll = "none", seat = false }
    end
  end
  for i, p in ipairs(spec.dress2 or {}) do
    rec.props[#rec.props + 1] = { id = ("j1d2_%s_%d"):format(id:gsub("^plus:", ""), i), piece = p[1], x = p[2], y = 0, z = p[3], f = p[4] or 0, scale = p[5] or 1, solid = p.solid,
      coll = p.coll, seat = p.seat }
  end
  for i, p in ipairs(spec.jumpProps or {}) do
    rec.props[#rec.props + 1] = { id = ("j1p_%s_%d"):format(id:gsub("^plus:", ""), i), piece = p.piece, x = p.x, y = p.y, z = p.z, f = p.f or 0, scale = p.scale or 1, solid = false, coll = "none" }
  end
  -- cpol2: the outworks (spurs / collapses): drawn as props, solid as the ground's collision blocks; the room's own dressing
  -- keeps off them
  local blocks = M.outworkBlocks(spec)
  if #blocks > 0 then
    rec.ground.blocks = rec.ground.blocks or {}
    for _, b in ipairs(blocks) do rec.ground.blocks[#rec.ground.blocks + 1] = b end
    for i, o in ipairs(spec.outworks) do
      rec.props[#rec.props + 1] = { id = ("cpol2_ow_%s_%d"):format(id:gsub("^plus:", ""), i), piece = o[1], x = o[2], y = 0, z = o[3], f = o[4] or 0, scale = o[5] or 1,
        solid = false, coll = "none", seat = false }
    end
    local keep = {}
    for _, p in ipairs(rec.props) do
      local clash = false
      if type(p.id) == "string" and p.id:find("^rh1d_") then
        for _, b in ipairs(blocks) do if p.x > b[1] - 8 and p.x < b[3] + 8 and p.z > b[2] - 8 and p.z < b[4] + 8 then clash = true; break end end
      end
      if not clash then keep[#keep + 1] = p end
    end
    rec.props = keep
  end
  -- the dressing must keep off the levels' rims (RoadHm1.dress keeps out of the level keep boxes already)
  M.stats.rooms = M.stats.rooms + 1
  return rec
end

-- ---- PlusContent.load ------------------------------------------------------------------------------------------------------
function M.apply(c)
  M.stats.roads, M.stats.rooms, M.stats.blocks = 0, 0, 0
  if not (c and c.rooms) then return M.stats end
  for _, s in ipairs(M.ROADS) do
    local ok, why = pcall(M.roadSite, c, s)
    if not ok or why ~= true then
      local msg = ("jump1 site %s: %s"):format(s.id, tostring(why))
      if ok then c.warnings[#c.warnings + 1] = msg else c.errors[#c.errors + 1] = msg; M.stats.errors = M.stats.errors + 1 end
    end
  end
  local ids = {}
  for id in pairs(M.ROOMS) do ids[#ids + 1] = id end
  table.sort(ids)
  local Content = require("src.colosseum.plus.PlusContent")
  for _, id in ipairs(ids) do
    local spec = M.ROOMS[id]
    if c.rooms[id] then c.errors[#c.errors + 1] = "jump1: room " .. id .. " defined twice"
    elseif not c.rooms[spec.road] or not (c.text and c.text.en and c.text.en.jump1) then
      c.warnings[#c.warnings + 1] = "jump1: " .. id .. " skipped (its road / the jump1 data is not loaded)"
    else
      local okM, back = pcall(M.roadMouth, c, id, spec)
      if not okM then c.errors[#c.errors + 1] = ("jump1 mouth %s: %s"):format(id, tostring(back)) end
      local ok, rec = pcall(M.buildRoom, c, id, spec, okM and back or 1)
      if not ok then c.errors[#c.errors + 1] = ("jump1 room %s: %s"):format(id, tostring(rec)); M.stats.errors = M.stats.errors + 1
      else
        local v = Content.validate(rec, "jump1:" .. id)
        for _, e in ipairs(v.errors) do c.errors[#c.errors + 1] = e end
        if #v.errors == 0 then
          rec._file = "jump/JumpSites.lua#" .. id
          c.rooms[id] = rec
          pcall(function() require("src.colosseum.plus.polish.PolishEdge").apply(rec) end)
        end
      end
    end
  end
  -- the quest's journal spot: KESTA's real place on R1 (road units)
  local q = c.quests and c.quests.jump1
  local road = c.rooms["plus:road_r1"]
  if q and road then
    for _, n in ipairs(road.npcs or {}) do
      if n.id == "j1_kesta" then
        q.where = q.where or {}
        q.where.room, q.where.x, q.where.z = "plus:road_r1", n.x, n.z
        for _, st in ipairs(q.steps or {}) do if st.where and st.where.room == "plus:road_r1" then st.where.x, st.where.z = n.x, n.z end end
      end
    end
  end
  return M.stats
end

-- ---- jump2: the open-air rooms' light (WesJump.tick) ----------------------------------------------------------------------
-- An HmGround "cave" (ROAD-HM's builder) clears to black past its rock and takes a dim cave light: the quarry and the
-- colonnade are OPEN to the sky - the road clock's light set (the canyon rooms' own, HmGround.light("canyon")): its sun /
-- ambient, its sky -> horizon gradient behind the rock tops; the room's lamps kept as point lights; never darker than
-- M.MIN_AMB at night (the moon, the lamps).
M.MIN_AMB = 0.30
M.LIGHT_EVERY = 0.5
function M.roomLight(session, f)
  local G = package.loaded["src.colosseum.plus.hm.HmGround"]
  local st = G and G.state
  local def = f and f.rec and f.rec.plusRoom
  if not (st and st.f == f and def and def.openAir) then return end
  local now = love and love.timer and love.timer.getTime() or os.clock()
  if st._j2t and now - st._j2t < M.LIGHT_EVERY then return end
  st._j2t = now
  local okL, l, gfx = pcall(G.light, "canyon")
  if not (okL and l and gfx) then return end
  local amb = gfx.amb or { 0.4, 0.4, 0.4 }
  local k = math.max(1, M.MIN_AMB / math.max(0.01, (amb[1] + amb[2] + amb[3]) / 3))
  if k > 1 then
    gfx.amb = { amb[1] * k, amb[2] * k, amb[3] * k }
    if l.lights and l.lights.amb then local a = l.lights.amb; l.lights = { amb = { a[1] * k, a[2] * k, a[3] * k }, inf = l.lights.inf } end
  end
  gfx.pts = {}
  for i, p in ipairs(def.ground and def.ground.light and def.ground.light.pts or {}) do gfx.pts[i] = { p[1], p[2], p[3], p[4], p[5], p[6], k = p.k or { 1, 0.004, 0.00012 } } end
  st.light, st.gfx = l, gfx
  if not st._j2look then st.look = setmetatable({ clear = false }, { __index = st.look }); st._j2look = true end
  M.stats.lit = (M.stats.lit or 0) + 1
end

-- ---- the field (WesJump.tick): people / finds / props on a road block's top ------------------------------------------------
-- a road room's `jumpOn` entities are seated on their block's top (RoadPatch puts road people back on the land every 0.5 s)
function M.seat(session, f)
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local rs = RP and RP.state
  local JB = package.loaded["src.colosseum.plus.jump.JumpBlocks"]
  local cur = JB and JB.cur
  if not (rs and rs.f == f and cur and cur.blocks) then return end
  local def = f.rec and f.rec.plusRoom
  if not def then return end
  local top = {}
  for _, b in ipairs(cur.blocks) do top[b.id] = b.top end
  local pf = session.field
  for _, e in ipairs(def.npcs or {}) do
    if e.jumpOn and top[e.jumpOn] then
      local a = pf and pf.npcIndex and pf.npcIndex[e.id]
      if a then a.y = top[e.jumpOn]; a.noMerge = true end
    end
  end
  -- jump2: the crumbling slabs' actors follow their block (shake, sink, rise)
  do
    local byId = {}
    for _, b in ipairs(cur.blocks) do byId[b.id] = b end
    local t = love and love.timer and love.timer.getTime() or os.clock()
    for _, e in ipairs(def.props or {}) do
      local bt = e.jumpTopOf and byId[e.jumpTopOf]
      local at = bt and pf and pf.npcIndex and pf.npcIndex[e.id]
      if at then at.y = bt.top - (e.modelH or bt.h); at.noMerge = true end
      local b = e.jumpCrumble and byId[e.jumpCrumble]
      local a = b and pf and pf.npcIndex and pf.npcIndex[e.id]
      if a then
        local sink, shake = JB.sinkOf(b, t)
        a.y = b.base + sink + shake
        a.noMerge = true
      end
    end
  end
  local RF = package.loaded["src.colosseum.plus.road.RoadFinds"]
  for _, e in ipairs(def.finds or {}) do
    if e.jumpOn and top[e.jumpOn] and RF and RF.actors then
      local a = RF.actors[e.id]
      if a then a.y = top[e.jumpOn]; a.noMerge = true end
    end
  end
end

return M
