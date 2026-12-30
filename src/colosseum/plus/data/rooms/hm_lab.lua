-- COLOSSEUM+ round 7 room "plus:hm_lab": the FIELD-MOVE TEST CANYON (COLOSSEUM_PLUS.md 16.11), on
-- ORIGINAL geometry (`ground`: hm/HmGround builds the floor and strata walls; the base disc room is only
-- the field's setup). Three bays: ROCK SMASH (a cracked rock in a gap, an item behind it), STRENGTH (a
-- boulder two cells from a switch that opens the gate to the cave), and the cave door (FLASH, plus:hm_cave);
-- a ROCK CLIMB face, a calm pool and a deep patch show the later HMs' prompts. Developer content: reached
-- from the model lab and from gym 1's quarry passage.
return {
  kind = "room",
  outdoors = true, -- round 8: FLY works here (open sky)
  id = "plus:hm_lab",
  base = "M1_houseA_1F",
  title = "QUARRY TRAIL", -- polish1: players reach it through gym 1's quarry passage (was "TEST: Field-move canyon")
  entries = { { 0, 0, 250, 180 }, { 0, 0, -250, 0 }, { 120, 0, -160, 180 }, { -160, 30, -270, 90 } }, -- 4: back from the fog flats (on the ledge)
  ground = {
    seatProps = true, -- legends17 (coordinator): wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    camCut = { h = 12 }, -- polish8 (sweep: inner wall blocks hid Wes from the camera): their north side drawn as a low shelf (polish/PolishEdge.cutWalls; collision unchanged)
    kind = "canyon", x0 = -200, z0 = -300, x1 = 200, z1 = 360, -- polish1: z1 300 -> 360 (the camera stood inside the south wall)
    -- polish1: dressed as a Pyrite quarry canyon (M2_out's own dirt / canyon rock / Phenac cobbles, by reference) - it
    -- drew untextured original strata before (hm/HmGround's plain buffer)
    dress = {
      floor = { room = "M2_out", mat = 7, px = { 532, 498, 244, 96 }, tile = 64 },
      wall = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 48 },
      trim = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 48 },
      plate = { room = "M1_out", mat = 1, px = { 196, 132, 250, 120 }, tile = 30 },
    },
    polish = {
      edge = { h = 4, s = "wall", cap = false, face = "wall", drop = 22, apron = { s = "floor", tint = { 200, 166, 126 }, hold = 0.5 } }, -- polish8 (sweep: the 70 u south wall filled the frame): the quarry floor ends at a rock lip (polish/PolishEdge)
      -- polish4 (user 2026-12-17: cave doors must read as ways INTO the rock): framed cave MOUTHS with a dark tunnel at the
      -- three rock doors - the drift (on a rock outcrop raised round its door, wall below), the fog flats (on the ledge) and
      -- the Ore Hall's quarry passage (polish/PolishExit; visual, the doors' triggers unchanged)
      mouths = {
        { x = 120, z = -208, w = 28, h = 30, depth = 18, s = "rock", tint = { 214, 196, 182 } },
        { x = -180, z = -300, y = 30, w = 24, h = 28, depth = 12, s = "rock", tint = { 214, 196, 182 } },
        { x = 0, z = -300, w = 26, h = 30, depth = 12, s = "rock", tint = { 214, 196, 182 } },
      },
      patches = {
        { x = -160, z = -60, r = 34, s = "gravel", tint = { 200, 184, 166 } }, { x = -150, z = 120, r = 30, s = "gray" }, { x = 150, z = 60, r = 36, s = "gravel", tint = { 200, 184, 166 } },
        { x = 60, z = 180, r = 30, s = "gray" }, { x = -90, z = 230, r = 28, s = "gravel", tint = { 200, 184, 166 } }, { x = 160, z = -190, r = 30, s = "gray" },
        { x = -70, z = -150, r = 26, s = "gravel", tint = { 200, 184, 166 } }, { x = 120, z = 280, r = 26, s = "gravel", tint = { 200, 184, 166 } },
      }, -- polish1: SOFT patches (polish/PolishTerrain: smooth outlines, not 6 u steps)
      faces = { inset = 4, peaks = 30, tint = { 222, 206, 192 }, skip = { { 104, -214, 136, -200 }, { -194, -306, -166, -294 }, { -15, -306, 15, -294 } } }, -- polish4: the mouths' openings left clear
      scree = { n = 2.4, r = 7, h = 5 },
      -- polish2: RELIEF (polish/PolishRelief) - a rutted quarry floor, the track worn in, spoil heaps against the faces;
      -- every HM obstacle (rocks, the boulder's run to its switch, the gate, the climb face, the pools) on flat ground
      relief = {
        seed = 91,
        noise = { amp = 1.1, scale = 45 },
        trails = 1.4,
        mounds = { { 160, 300, 30, 24, 7 }, { -160, 300, 30, 26, 7 }, { 170, 130, 22, 40, 6 }, { -170, 40, 22, 44, 6 }, { 160, -60, 22, 30, 5 } },
        flat = { { 120, 0, 36 }, { 96, 0, 20 }, { 120, -150, 30 }, { -60, -215, 26 } }, -- polish8: the pools' flat pads -> shores (below)
        -- polish8 (sweep: the DIVE pool's flat disc lay 0.8 u UNDER its pad - invisible - and the SURF pool's floated 1.2 u over
        -- its pad with no bank): real banks, the bed falling under the water, a wandering waterline (polish/PolishRelief shores)
        shore = { { water = "lab_pool", band = 16, rise = 0.6, depth = 6, wav = 4, slope = 0.5, edge = 1 }, { water = "lab_deep", band = 16, rise = 0.6, depth = 9, wav = 4, slope = 0.5, edge = 1 } },
        shade = { k = 0.3 },
      },
      surfaces = { trail = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 20 } }, -- a pale sandy track (Agate's grassy path read wrong in the desert)
      trails = { { pts = { { 0, 330 }, { 0, 252 }, { -20, 180 }, { -10, 100 }, { 10, 20 }, { 0, -80 }, { 20, -170 }, { 0, -290 } }, w = 16, tint = { 214, 200, 186 } } },
    },
    terrain = {
      surfaces = {
        gravel = { room = "M1_out", mat = 1, px = { 900, 204, 120, 120 }, tile = 20 },
        gray = { room = "M2_out", mat = 7, px = { 4, 424, 118, 118 }, tile = 40 },
        rock = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 30 },
      },
      cliffs = { surface = "rock", skip = { { -80, -240, -40, -220 } } }, -- the ledge's face (the ROCK CLIMB spot left to its own model)
      lumps = {
        { x = -190, z = 330, r = 14, h = 7, s = "rock" }, { x = -110, z = 334, r = 12, h = 6, s = "rock" }, { x = -45, z = 330, r = 12, h = 6, s = "rock" },
        { x = 45, z = 330, r = 12, h = 6, s = "rock" }, { x = 110, z = 332, r = 13, h = 7, s = "rock" }, { x = 190, z = 330, r = 14, h = 6, s = "rock" },
        { x = 80, z = 120, r = 8, h = 4, s = "rock" }, { x = -60, z = 60, r = 7, h = 3, s = "rock" },
      },
    },
    -- kit = { room = "M2_out" }: OFF (see gym1_hall.lua)
    walls = {
      -- the ROCK SMASH bay (west): a wall with a gap at z -13..13
      { -130, -90, -120, -13 }, { -130, 13, -120, 90 },
      -- the cave bay (north-east): a wall across z -110 with a gap at x 100..140 (the gate)
      { 40, -115, 100, -105 }, { 140, -115, 200, -105 },
      { 30, -300, 40, -105 },
      { 96, -300, 144, -208, 46 }, -- polish4: the drift's rock outcrop (its mouth framed toward the bay; the door stays in front of it)
      { -200, 300, -14, 308, 3 }, { 14, 300, 200, 308, 3 }, -- polish1: a low rock curb on the camera side (the way out open)
    },
    plates = { { -24, 236, 24, 268, 0.6, "stone" } },
    -- round 9: a MESA LEDGE (30 u up) in the north-west corner: ROCK CLIMB is the only way up; a trail on
    -- top leads on to the fog flats (DEFOG, plus:hm_fog)
    levels = { { -200, -300, -20, -230, 30 } },
  },
  obstacles = {
    { id = "smash_rock", kind = "crack", x = -125, y = 0, z = 0, f = 30, item = 13, n = 1 },
    { id = "loose_rock", kind = "crack", x = -60, y = 0, z = 140, f = 100, wild = "hm.rock_bits", chance = 1.0 },
    { id = "lab_boulder", kind = "boulder", x = 96, y = 0, z = 0 },
    { id = "lab_switch", kind = "switch", x = 144, y = 0, z = 0, opens = "cave_gate", flag = "hm.lab_cave_open" },
    { id = "cave_gate", kind = "gate", x = 120, y = 0, z = -110, w = 40, d = 10 },
    { id = "lab_climb", kind = "climb", x = -60, y = 0, z = -230, f = 0, w = 30, h = 30, d = 22 }, -- round 9: up onto the ledge
    { id = "lab_pool", kind = "water", x = -150, y = 0, z = 220, r = 28 },
    { id = "lab_deep", kind = "deep", x = 150, y = 0, z = 220, r = 26 },
    { id = "lab_sign", kind = "sign", x = 30, y = 0, z = 230, f = 0, look = "hm.lab_sign", piece = "original3.village_sign" }, -- polish1: faces the camera, the disc's signpost -- polish2: the board-on-posts village sign (lib_village_sign)
  },
  -- polish1: a worked quarry's litter from the disc (Snagem's desert rocks, Pyrite's crates / barrels, Outskirt's wheel,
  -- Mt. Battle's bushes by the water) - every piece square to the camera, clear of the HM obstacles and their walks
  props = {
    { id = "q_rocks_w", piece = "desert.rock_cluster", x = -172, y = 0, z = 160, f = 0 },
    { id = "q_boulder_e", piece = "desert.boulder_a", x = 176, y = 0, z = 140, f = 0 },
    { id = "q_hoodoo", piece = "desert.hoodoo_a", x = 182, y = 0, z = 268, f = 0, scale = 0.8 },
    { id = "q_trio", piece = "desert.rock_trio", x = -40, y = 0, z = -160, f = 0 },
    { id = "q_flat", piece = "desert.rock_flat_a", x = 90, y = 0, z = 90, f = 0 },
    { id = "q_shards", piece = "desert.rock_shards", x = -80, y = 0, z = 110, f = 0 },
    { id = "q_crates", piece = "pyrite.crate_stack_a", x = -178, y = 0, z = -70, f = 0 },
    { id = "q_barrels", piece = "pyrite.barrel_group", x = 70, y = 0, z = 150, f = 0 },
    { id = "q_wheel", piece = "outskirt.wagon_wheel", x = -60, y = 0, z = 200, f = 0, coll = "none" },
    { id = "q_lantern_a", piece = "lights.barrel_lantern", x = 70, y = 0, z = -180, f = 0 },
    { id = "q_lantern_b", piece = "lights.barrel_lantern", x = -20, y = 0, z = 230, f = 0 },
    { id = "q_bush_a", piece = "mt_battle.bush_b", x = -112, y = 0, z = 252, f = 0 },
    { id = "q_reeds", piece = "original.reeds", x = -178, y = 0, z = 192, f = 0 },
    { id = "q_shrub", piece = "original.desert_shrub", x = 110, y = 0, z = 250, f = 0 },
    { id = "q_scrap", piece = "original2.scrap_pile", x = 170, y = 0, z = -60, f = 0 },
    -- polishB: the way back to Pyrite marked where the trail leaves the quarry (two lantern posts at the curb's gap)
    { id = "q_exit_w", piece = "original3.lantern_post", x = -22, y = 0, z = 286, f = 0 },
    { id = "q_exit_e", piece = "original3.lantern_post", x = 22, y = 0, z = 286, f = 0 },
  },
  doors = {
    { id = "to_pyrite", x = 0, y = 0, z = 292, r = 8, to = { room = "M2_out", entry = 1, building = "gym1", at = { 10, -292, 0 } } }, -- townfit4: follows the hall -- polish1: out to Pyrite by the Ore Hall (was the developer model lab)
    { id = "to_gym1", x = 0, y = 0, z = -292, r = 8, to = { room = "plus:gym1_hall", entry = 2 } },
    { id = "to_cave", x = 120, y = 0, z = -190, r = 10, to = { room = "plus:hm_cave", entry = 1 } },
    -- round 9: on top of the ledge, the trail to the fog flats
    { id = "to_fog", x = -180, y = 30, z = -290, r = 10, to = { room = "plus:hm_fog", entry = 1 } },
  },
}
