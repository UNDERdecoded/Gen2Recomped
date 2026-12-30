-- COLOSSEUM+ assets round 2 (asset library) room "plus:pyrite_market": the SCRAP MARKET, Pyrite's back-alley market
-- behind a new arch against the east cliff above the town's south entrance (overlays/M2_out_assets2.lua). A NEW layout
-- (hm/HmGround "canyon") ASSEMBLED in the ORRE LOOK: Pyrite's own packed dirt and canyon rock (M2_out's atlas, by
-- reference), shanty buildings of the Pyrite BUILDING KIT (bk_pyrite) through the assembler, Pyrite's crates,
-- barrels and pipes, Under awnings and lanterns from the asset library, market stalls (original models), people
-- from the disc's characters. Two enterable interiors: the junk dealer (a mart) and the tinker's house.
return {
  kind = "room",
  outdoors = true,
  id = "plus:pyrite_market",
  exitMarks = true, -- polish4: every building's interior gets its way out framed and lit (assets/Buildings -> polish/PolishExit)
  base = "M1_houseA_1F",
  title = "SCRAP MARKET",
  entries = { { 0, 0, 168, 180 }, { -95, 0, -76, 0 }, { 86, 0, -76, 0 }, { 52, 5, -164, 0 } }, -- legends26: 4 = back from the BACK ALLEYS (SQ22); 2 / 3 stay the junk dealer's / the tinker's (their `back`, set by assets/Buildings)
  ground = {
    seatProps = true, -- legends17 (coordinator): wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "canyon", x0 = -170, z0 = -185, x1 = 170, z1 = 262, wallH = 64, -- polish1: z1 200 -> 262 (the camera stood inside the south wall at the way in)
    dress = {
      floor = { room = "M2_out", mat = 7, px = { 532, 498, 244, 96 }, tile = 64 }, -- polish1: without the rect's stripe band
      wall = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 48 },
      trim = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 48 },
      plate = { room = "M2_out", mat = 7, px = { 2, 418, 124, 92 }, tile = 40 },
    },
    -- the concrete market floor and a loading strip
    plates = {}, -- polish1: the plaza's raised grey slab -> worn concrete patches (terrain); polish2: the loading strip -> a raised terrace (polish.relief)
    walls = { { -170, 204, -16, 212, 3 }, { 16, 204, 170, 212, 3 } }, -- polish1: a low rock curb on the camera side (the way out open)
    -- polish1: Pyrite's canyon walls as rock skins with a broken top line (the disc's town sits in a red canyon), worn
    -- concrete and gravel, oil-dark ground under the stalls, a trail to each door (polish/PolishTerrain, town/TownTerrain)
    polish = {
      doorways = { { x = 52, z = -185, y = 5, f = 0, kind = "rock", w = 18, h = 26, depth = 12 } }, -- legends26: the rock passage to the BACK ALLEYS (SQ22; f 0 = facing south, into the market)
      edge = { h = 6, s = "wall", cap = "plate", face = "wall", drop = 16, clear = { 0 }, posts = { every = 56, w = 6, h = 13, s = "wall", cap = "plate" }, apron = { s = "floor", tint = { 206, 178, 140 }, hold = 0.55 } }, -- polish8 (sweep: the 64 u south wall filled the frame): a low rock parapet, the slope below (polish/PolishEdge)
      patches = {
        { x = -50, z = 20, r = 40, s = "gray" }, { x = 30, z = 30, r = 44, s = "gray" }, { x = 70, z = -30, r = 30, s = "gray" },
        { x = -60, z = -40, r = 30, s = "gray" }, { x = 0, z = 100, r = 34, s = "gray" }, { x = -10, z = 60, r = 28, s = "gray", tint = { 170, 166, 160 } },
        { x = -140, z = 110, r = 28, s = "gravel", tint = { 200, 184, 166 } }, { x = 140, z = 90, r = 30, s = "gravel", tint = { 200, 184, 166 } }, { x = -130, z = -60, r = 24, s = "gravel", tint = { 200, 184, 166 } },
        { x = 150, z = -60, r = 20, s = "gravel", tint = { 200, 184, 166 } }, { x = 0, z = 180, r = 26, s = "gravel", tint = { 200, 184, 166 } },
      }, -- polish1: SOFT patches (polish/PolishTerrain: smooth outlines, not 6 u steps)
      faces = { inset = 4, peaks = 34, tint = { 222, 204, 190 } },
      scree = { n = 2, r = 7, h = 5 },
      -- polish2: RELIEF (polish/PolishRelief) - the shops on a RAISED concrete loading terrace (two stepped curbs),
      -- the market floor rutted and rolling, dirt heaps against the canyon sides; baked shade
      relief = {
        seed = 61,
        noise = { amp = 1.3, scale = 48 },
        plazas = { { -166, -183, 166, -90, 5, steps = 2, sw = 5, s = "gray", curb = "curb", tint = { 226, 218, 210 } } },
        mounds = { { -150, 124, 24, 34, 6 }, { 150, 112, 24, 34, 6 }, { -62, 200, 30, 16, 3.5 }, { 72, 204, 30, 14, 3.5 }, { -150, -40, 18, 24, 4 }, { 152, -44, 18, 24, 4 } },
        ridges = { { pts = { { -40, 150 }, { -46, 40 }, { -40, -60 } }, w = 7, h = -1.2 }, { pts = { { 40, 150 }, { 46, 40 }, { 40, -60 } }, w = 7, h = -1.2 } }, -- cart ruts
        shade = { k = 0.38 },
        surfaces = { curb = { room = "M2_out", mat = 7, px = { 2, 418, 124, 92 }, tile = 26 } },
      },
    },
    terrain = {
      surfaces = {
        gray = { room = "M2_out", mat = 7, px = { 4, 424, 118, 118 }, tile = 40 },
        gravel = { room = "M1_out", mat = 1, px = { 900, 204, 120, 120 }, tile = 20 },
        rock = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 26 },
      },
      paths = { { pts = { { 0, 214 }, { 0, 120 } }, w = 20, s = "gray" }, { pts = { { -95, -40 }, { -95, -92 } }, w = 16, s = "gray" }, { pts = { { 86, -40 }, { 86, -92 } }, w = 16, s = "gray" } },
      lumps = { { x = -150, z = 230, r = 14, h = 7, s = "rock" }, { x = -80, z = 232, r = 12, h = 6, s = "rock" }, { x = 80, z = 230, r = 12, h = 6, s = "rock" }, { x = 150, z = 232, r = 14, h = 7, s = "rock" } },
    },
  },
  obstacles = {
    { id = "market_sign", kind = "sign", x = 30, y = 0, z = 165, f = 0, look = "towns2.market_sign", color = { 214, 140, 60 }, piece = "original3.village_sign" }, -- polish1: the disc's signpost -- polish2: the board-on-posts village sign (lib_village_sign)
  },
  buildings = {
    { id = "junk_dealer", style = "pyrite", kit = "shell_shop", x = -95, z = -118, f = 0,
      door = { stepIn = true, at = 0, to = { room = "plus:pyrite_market_shop", entry = 1 }, back = 2 },
      parts = { { piece = "pyrite.crates_barrel", x = -44, z = 20 }, { piece = "bk_pyrite.pipe", x = 30, z = -20, kit = { len = 44 } } },
      interior = { room = "plus:pyrite_market_shop", title = "JUNK DEALER", w = 140, d = 100, dress = "home_pyrite",
        props = {
          { id = "counter", piece = "interiors.bar_counter", x = 0, y = 0, z = -22, f = 0 },
          { id = "crates", piece = "interiors.crate_tower", x = -56, y = 0, z = -40, f = 0 },
          { id = "barrels", piece = "interiors.barrels_crate", x = 54, y = 0, z = -40, f = 0 },
          { id = "lockers", piece = "interiors.locker", x = 60, y = 0, z = 10, f = 270 },
        },
        npcs = { { id = "junk_clerk", char = 41, x = 0, y = 0, z = -36, f = 0, talk = "towns2.talk_junk_clerk", name = "towns2.junk_name" } } } },
    { id = "tinker_house", style = "pyrite", kit = "shell_house2", x = 98, z = -118, f = 0,
      door = { stepIn = true, at = -12, to = { room = "plus:pyrite_market_house", entry = 1 }, back = 3 },
      parts = { { piece = "pyrite.water_tank", x = 30, y = 58, z = -8, scale = 0.45 } },
      interior = { room = "plus:pyrite_market_house", title = "TINKER'S HOUSE", w = 130, d = 96, dress = "home_pyrite",
        props = {
          { id = "desk", piece = "interiors.desk", x = -40, y = 0, z = -36, f = 0 },
          { id = "chair", piece = "interiors.office_chair", x = -40, y = 0, z = -22, f = 180 },
          { id = "bed", piece = "interiors.bed_purple", x = 44, y = 0, z = -30, f = 0 },
          { id = "fan", piece = "interiors.wall_fan_copper", x = 10, y = 0, z = -44, f = 0 },
        },
        npcs = { { id = "tinker", char = 43, x = -10, y = 0, z = -6, f = 180, talk = "towns2.talk_tinker", name = "towns2.tinker_name" } } } },
    { id = "stall_shed", style = "pyrite", kit = "shell_hut", x = -136, z = 40, f = 20, door = false, awning = { w = 30, d = 12, y = 22 } }, -- polish4: turned +20 deg
    { id = "water_tower", style = "pyrite", kit = "shell_tower", x = 140, z = 40, f = 348, door = false }, -- interiors1: square to the camera (was f 270) -- polish4: turned -12 deg
    { id = "back_shack", style = "pyrite", kit = "shell_warehouse", x = 0, z = -152, f = 0, door = false, w = 70, d = 34 },
  },
  props = {
    { id = "stall_a", piece = "original2.market_stall", x = -50, y = 0, z = 14, f = 0 },
    { id = "stall_b", piece = "original2.market_stall", x = 0, y = 0, z = 14, f = 0, scale = 0.95 },
    { id = "stall_c", piece = "original2.market_stall", x = 50, y = 0, z = 14, f = 0 },
    { id = "awning", piece = "original2.canvas_awning", x = 110, y = 0, z = 60, f = 0 },
    { id = "produce_a", piece = "original2.produce_crates", x = -20, y = 0, z = 44, f = 0 },
    { id = "produce_b", piece = "original2.produce_crates", x = 70, y = 0, z = 60, f = 0 },
    { id = "tank_roof", piece = "original2.roof_tank", x = 0, y = 34, z = -150, f = 0 },
    { id = "mailbox", piece = "original2.mailbox_post", x = -60, y = 0, z = 150, f = 0 },
    { id = "crates_a", piece = "pyrite.crate_stack_a", x = -150, y = 0, z = 140, f = 0 },
    { id = "crates_b", piece = "pyrite.crates_red_teal", x = 145, y = 0, z = 140, f = 0 },
    { id = "barrels", piece = "pyrite.barrel_group", x = -40, y = 0, z = -60, f = 0 },
    { id = "pipe_a", piece = "pyrite.pipe_u", x = 150, y = 0, z = -40, f = 0 },
    { id = "grate", piece = "pyrite.grate_plate", x = 0, y = 0.5, z = 100, f = 0 },
    { id = "lantern_a", piece = "lights.barrel_lantern", x = -30, y = 0, z = 90, f = 0 },
    { id = "lantern_b", piece = "lights.barrel_lantern", x = 30, y = 0, z = 90, f = 0 },
    { id = "scrap_a", piece = "original2.scrap_pile", x = -130, y = 0, z = -50, f = 0 },
    { id = "scrap_b", piece = "original2.scrap_pile", x = 120, y = 0, z = 110, f = 0, scale = 0.8 },
    { id = "fence", piece = "original2.scrap_fence", x = -90, y = 0, z = 150, f = 0 },
  },
  npcs = {
    { id = "stall_keeper_a", char = 12, x = -50, y = 0, z = 0, f = 0, talk = "towns2.talk_stall_a", name = "towns2.stall_name" },
    { id = "stall_keeper_b", char = 26, x = 50, y = 0, z = 0, f = 0, talk = "towns2.talk_stall_b", name = "towns2.stall_name" },
    { id = "market_kid", char = 23, x = -20, y = 0, z = 130, f = 20, talk = "towns2.talk_market_kid", name = "towns2.kid_name" },
    { id = "sq22_moll", char = 53, x = 30, y = 0, z = -72, f = 0, talk = "sq22.talk_moll", name = "sq22.moll_name", when = { flag = "i3.asked" } }, -- legends26: SQ22 ALLEY RUMBLE's giver
  },
  doors = {
    { id = "to_pyrite", x = 0, y = 0, z = 194, r = 10, to = { room = "M2_out", entry = 1, building = "market_gate", at = { 65.9, 151, 338 } } }, -- townfit4: turned with the gate -- townfit3: follows the gate (was 62,187)
    { id = "to_alleys", x = 52, y = 5, z = -180, r = 7, to = { room = "plus:sq22_alleys", entry = 1 }, when = { flag = "sq22.asked" } }, -- legends26: SQ22 ALLEY RUMBLE
  },
  triggers = { { id = "sq22_alley_card", x = 52, y = 5, z = -174, w = 14, d = 8, script = "sq22.door_closed", when = { flag = "sq22.asked", is = false }, uxHint = { icon = "hand" } } }, -- legends26: the passage's closed line (A)
}
