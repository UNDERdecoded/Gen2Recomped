-- COLOSSEUM+ CPLUS-MINE-2 (cpmine2) room "plus:i9_claim": THE CLAIM YARD - the surface level of THE BRIGHTVEIN (chapter I9,
-- quests/i9.lua; docs/colosseum/COLOSSEUM_PLUS.md "I9 The Brightvein"). The head of R16's box canyon: the old claim's
-- timber HEADFRAME over the ADIT, a conveyor gantry running INTO the mountain (not out of it - the first wrong thing), the
-- fake ORRE MINERAL SURVEY office, stencilled crates (REALGAM / LAB / PROJECT AERIE), ore bins and a loading terrace.
-- A NEW layout (hm/HmGround `cave` + mine/MineShapes' winding canyon floor: shape / density standards 22 / 23) ASSEMBLED BY
-- REFERENCE in Pyrite's own red cliff rock and packed dirt (the town's outdoor sheet M2_out, as the I3 adit); library pieces
-- by reference (legends.headframe / wagon / track_ties, league3 shoring, camp1 watchtower / palisade / gate, pg13 trestle).
-- Original: the layout. People: RUNNER PIK (Shadow MACHOP) by the office, the GATE CREW (a double) at the adit, the SURVEY
-- CLERK. C1 THE CLAIM on arrival. The adit's cage gate opens with PIK's key once both fights are won (i9.adit).
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }   -- Pyrite's red cliff rock
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }   -- Pyrite's packed dirt
local CONC = { room = "M2_out", mat = 7, px = { 2, 436, 124, 124 }, tile = 40 }     -- worn concrete
local RAIL = { room = "M2_police_1F", mat = 3, px = { 0, 8, 410, 37 }, tile = 60 }  -- the rusty rail strip
local TIMBER = { room = "M4_subway_B1", mat = 10, px = { 2, 2, 60, 252 }, tile = 8 }  -- the Under's plank timber
local ADIT = { flag = "i9.adit_open" }
return {
  kind = "room",
  id = "plus:i9_claim",
  base = "M2_houseA_1F",
  title = "THE BRIGHTVEIN - CLAIM YARD",
  densityClass = "cave",
  -- 1 = back up out of the adit (north); the south way in from R16 is quests/r16.lua's roomAdds (key r16:claim_south)
  entries = { { 0, 0, -276, 0 } },
  ground = {
    seatProps = true,
    kind = "cave", x0 = -260, z0 = -330, x1 = 260, z1 = 300,
    wallH = 110,
    south = { h = 9, gaps = { { -20, 20 } }, porch = 28 },
    exitMark = true,
    dress = { floor = DIRT, wall = ROCK, trim = ROCK, plate = CONC },
    plates = { { -40, -330, 40, -290, 0.6 } },                 -- the adit's concrete apron
    clear = { 0.78, 0.52, 0.38 },                                -- late-afternoon canyon sky over the rock
    light = { amb = { 0.62, 0.52, 0.46 }, inf = { { -0.35, 0.8, 0.45, 1.0, 0.82, 0.62 } },
      pts = { { 0, 40, -300, 0.75, 0.42, 0.95 }, { -185, 30, 20, 1.0, 0.75, 0.4 }, { 170, 30, -150, 1.0, 0.7, 0.36 } } },
    terrain = { surfaces = { rock = ROCK, gravel = DIRT, conc = CONC, rail = RAIL }, cliffs = { surface = "rock" } },
    polish = {
      doorways = { { x = 0, z = -330, f = 0, kind = "rock", w = 34, h = 40, depth = 10 } },
      rock = ROCK,
      faces = { inset = 5, peaks = 26, tint = { 206, 170, 150 } },
      scree = { n = 1.6, r = 7, h = 5 },
      surfaces = { gravel = DIRT, conc = CONC },
      patches = { { x = 40, z = -230, r = 30, s = "gravel", tint = { 150, 110, 150 } }, { x = -40, z = 120, r = 40, s = "gravel", tint = { 170, 140, 118 } }, -- (violet-stained spoil by the adit)
        -- cpmine3: the yard floor (was plain + flat) - the office's concrete pad, trampled gravel along the haul road, spoil round the bins, violet seep by the conveyor
        { x = -190, z = 30, r = 52, s = "conc", tint = { 176, 164, 150 } }, { x = 0, z = 60, r = 46, s = "gravel", tint = { 160, 132, 112 } },
        { x = 10, z = -110, r = 40, s = "gravel", tint = { 150, 124, 104 } }, { x = 175, z = -150, r = 46, s = "gravel", tint = { 140, 112, 100 } },
        { x = 96, z = -270, r = 26, s = "gravel", tint = { 140, 104, 150 } }, { x = -110, z = -200, r = 30, s = "gravel", tint = { 168, 140, 120 } } },
      hall = {
        surfaces = { wood = TIMBER, rail = RAIL },
        floor = {
          -- the TRACK from the ore bins' loop into the adit (the yard's spine), on a plank bed
          inlays = { { -10, -328, 10, -40, s = "wood", tint = { 140, 112, 90 } },
            { 10, -58, 150, -42, s = "wood", tint = { 132, 106, 86 } } },   -- cpmine3: the spur east to the ore bins
          grates = { { -6, -328, -4, -40, s = "rail", tint = { 170, 150, 140 } }, { 4, -328, 6, -40, s = "rail", tint = { 170, 150, 140 } },
            { 10, -54, 150, -52, s = "rail", tint = { 170, 150, 140 } }, { 10, -48, 150, -46, s = "rail", tint = { 170, 150, 140 } } },  -- cpmine3
          ao = { w = 18, a = 0.5 },
        },
      },
    },
  },
  look = {
    pools = { { -185, 20, 40, c = { 1.0, 0.8, 0.5 }, a = 0.22 }, { 0, -300, 46, c = { 0.62, 0.4, 0.95 }, a = 0.3 }, { 170, -150, 34, c = { 1.0, 0.78, 0.45 }, a = 0.2 } },
    dust = { rate = 8, x0 = -260, z0 = -330, x1 = 260, z1 = 300, h = 60, c = { 1.0, 0.82, 0.62 }, a = 0.3, wind = 3 },
    glows = { { 0, 14, -318, 26, c = { 0.62, 0.36, 1.0 }, a = 0.38, pulse = 4 } },     -- violet light leaking out of the adit
    grade = { 1.02, 0.97, 0.92, 0.04, vignette = 0.35 },
  },
  obstacles = {
    { id = "cy_adit_gate", kind = "gate", x = 0, y = 0, z = -300, w = 60, d = 8, when = ADIT, look = "i9.adit_locked", piece = "camp1.gate", scale = 1.0 },
    { id = "cy_sign", kind = "sign", x = -40, y = 0, z = 230, f = 0, look = "r16.claim_sign", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "cy_pik", char = 30, x = -150, y = 0, z = 60, f = 90, trainer = "i9.pik", sight = 70, name = "i9.pik_name" },
    { id = "cy_gate_crew", char = 30, x = 30, y = 0, z = -250, f = 180, trainer = "i9.gate_crew", sight = 70, name = "i9.gate_crew_name" },
    { id = "cy_clerk", char = 108, x = -210, y = 0, z = 0, f = 90, talk = "i9.talk_clerk", name = "i9.clerk_name" },
    -- cpmine4: the end of the chapter in the yard - the sunset arrest (RHEA + the cuffed CAIRN by his derailed cart) and the dawn
    -- (DELL + TOMAS with the freed miners); quests/i9.lua relight -> arrest -> dawn
    { id = "i9_rhea", char = 47, x = 40, y = 0, z = -150, f = 0, talk = "i9.talk_rhea", name = "i9.rhea_name", when = { all = { { flag = "i9.relit" }, { flag = "i9.done", is = false } } } },
    { id = "cy_cairn", char = 23, x = 70, y = 0, z = -170, f = 270, talk = "i9.talk_cairn_cuffed", name = "i9.cairn_name", when = { all = { { flag = "i9.relit" }, { flag = "i9.done", is = false } } } },
    { id = "i9_dell", char = 29, x = -30, y = 0, z = -120, f = 0, talk = "i9.talk_dell", name = "i9.dell_name", when = { flag = "i9.relit" } },
    { id = "i9_tomas_yard", char = 43, x = -60, y = 0, z = -130, f = 30, talk = "sq72.talk_tomas", name = "sq72.tomas_name", when = { flag = "i9.relit" } }, -- (SQ72's giver, home in the yard)
    { id = "i9_ren_yard", char = 52, x = 90, y = 0, z = -100, f = 300, talk = "i9.talk_ren", name = "i9.ren_name", when = { all = { { flag = "i9.relit" }, { flag = "i9.ren" } } } },
  },
  triggers = {
    { id = "i9_claim_in", x = 0, y = 0, z = 240, w = 60, d = 20, script = "i9.claim_in", walkIn = true },
    { id = "i9_dispatch", x = -222, y = 0, z = 40, w = 14, d = 14, script = "i9.dispatch", walkIn = false },
    { id = "i9_adit", x = 0, y = 0, z = -286, w = 40, d = 10, script = "i9.adit", walkIn = false },
  },
  props = {
    { id = "cy_headframe", piece = "legends.headframe", x = 0, y = 0, z = -318, f = 0, scale = 1.3, solid = false },
    { id = "cy_adit", piece = "road_pola.cave_mouth", x = 0, y = 0, z = -334, f = 0, scale = 1.0, solid = false },
    { id = "cy_conveyor", piece = "pg13.rail_trestle", x = 80, y = 0, z = -280, f = 90, scale = 0.5 },
    { id = "cy_wagon", piece = "brightvein.ore_cart", x = 0, y = 0, z = -150, f = 90, scale = 1.0 },        -- cpmine3: the original ore cart on the track (was legends.wagon)
    { id = "cy_cart2", piece = "brightvein.ore_cart_empty", x = 110, y = 0, z = -50, f = 0, scale = 1.0 },  -- cpmine3: an empty tub on the bins' spur
    { id = "cy_points", piece = "brightvein.points", x = 24, y = 0, z = -66, f = 0, scale = 0.9, solid = false }, -- cpmine3: the spur's points
    { id = "cy_lan1", piece = "brightvein.lantern", x = 40, y = 0, z = -300, f = 0 },                       -- cpmine3
    { id = "cy_lan2", piece = "brightvein.lantern", x = -30, y = 0, z = 20, f = 0 },                        -- cpmine3
    { id = "cy_glim", piece = "brightvein.crystal_s", x = -110, y = 0, z = -250, f = 40, scale = 0.9, solid = false }, -- cpmine3
    { id = "cy_office", piece = "pyrite.crate_stack_a", x = -230, y = 0, z = 60, f = 90, scale = 0.8 },      -- the office's desk crates (the DISPATCH NOTE)
    { id = "cy_crates", piece = "outskirt.crate_weathered_a", x = -120, y = 0, z = -40, f = 20, scale = 1.0 },  -- the stencilled crates
    { id = "cy_tower", piece = "camp1.watchtower", x = -170, y = 0, z = -170, f = 45, scale = 0.8 },
    { id = "cy_bins", piece = "pyrite.barrel_group", x = 200, y = 14, z = -150, f = 0, scale = 0.9 },
    { id = "cy_shoring", piece = "brightvein.timber_set", x = 0, y = 0, z = -296, f = 0, scale = 0.95, solid = false }, -- cpmine3 (was league3.shoring_frame)
    { id = "cy_lamp1", piece = "lights.street_lamp", x = -60, y = 0, z = -270, f = 0, solid = false },
    { id = "cy_lamp2", piece = "lights.barrel_lantern", x = -170, y = 0, z = 90, f = 0, solid = false },
    { id = "cy_lamp3", piece = "lights.barrel_lantern", x = 150, y = 14, z = -110, f = 0, solid = false },
    { id = "cy_palisade", piece = "camp1.palisade", x = 120, y = 0, z = 120, f = 70, scale = 0.8 },
    { id = "cy_spoil1", piece = "desert.rock_shards", x = 70, y = 0, z = -230, f = 30, scale = 1.0, solid = false },
    { id = "cy_spoil2", piece = "glasslab.shards", x = 50, y = 0, z = -210, f = 110, scale = 0.7, solid = false },
    { id = "cy_crystal", piece = "brightvein.crystal_m", x = -90, y = 0, z = -260, f = 0, scale = 0.9 },  -- cpmine3 (was legends.crystal_cluster)   -- a raw light crystal set out for loading
  },
  finds = {
    { id = "cy_f1", x = -92, z = -204, item = 34, n = 1 },                        -- ETHER (by the watchtower)
    { id = "cy_f2", x = 134, z = 40, item = 110, n = 1, hidden = true },          -- NUGGET (the east nook)
  },
  doors = {
    { id = "to_drifts", x = 0, y = 0, z = -326, r = 12, to = { room = "plus:i9_drifts", entry = 1 }, when = ADIT },
  },
}
