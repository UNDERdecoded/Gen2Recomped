-- COLOSSEUM+ LEGENDS round 6 room "plus:i2_cistern": THE PHENAC WATERWORKS, room 3 of 5 - THE GREAT CISTERN (chapter I2
-- "The Old Waterworks", COLOSSEUM_PLUS.md 9 #4). The city's storage under the plazas: a deep basin between sandstone
-- gantries, PUMP TWO on an island in the middle. ASSEMBLED BY REFERENCE in Phenac's own sandstone / glyph plaster and the
-- disc's pool water (the gym-4 pump hall's kit, gym 4 being the same Waterworks' upper hall); the Under's pipes, the
-- Cipher lab's machinery. Original: the layout and THE WATER-LEVEL PUZZLE (puzzle/GymMech14 `tide` / `pump` / `float`):
--   1) the basin stands at MIDDLE; the lobby's edge is under water. Up the west stair to the WEST GANTRY: its VALVE sets
--      the water LOW / MIDDLE / HIGH;
--   2) at HIGH the three FLOATING SKIDS (the city's old maintenance pontoons) line up with the gantry and the ISLAND -
--      walk across. On the island, PUMP TWO has run dry: a WATER-type POKeMON PRIMES it (the TYPE PUZZLE kit's `basin`;
--      the ORRE RANGERS' loan POKeMON otherwise). The island's maintenance stair's GRILLE lifts once the pump runs;
--   3) the ISLAND VALVE: LOW - the basin drains. Down the island stair onto the basin floor: a stranded PSYDUCK in the
--      drain sump (main quest: rescued); the NE stair up to the NORTH GANTRY (a fence keeps it apart from the west
--      gantry: the basin floor is the only way) -> the door north (its gate lifts with pump two) -> THE OLD PUMP ROOM.
-- Without the grille the island cannot be reached from the floor; without LOW the north gantry cannot be reached: both
-- levels are needed. The room keeps no water level of its own (a room load starts at MIDDLE): every valve is reachable
-- from where Wes can stand, so nothing soft-locks.
local FLOOR = { room = "M1_out", mat = 1, px = { 193, 256, 253, 160 }, tile = 54 }
local WALL = { room = "M1_out", mat = 1, px = { 0, 371, 193, 216 }, tile = 40 }
local BAND = { room = "M1_out", mat = 1, px = { 193, 0, 333, 33 }, tile = 60, h = 6 }
local TRIM = { room = "M1_out", mat = 1, px = { 193, 416, 253, 144 }, tile = 48 }
local PLATE = { room = "M1_out", mat = 1, px = { 576, 0, 111, 187 }, tile = 40 }
local GRIME = { room = "M4_subway_B1", mat = 14, px = { 66, 66, 60, 60 }, tile = 26 }
local PUMP2 = { flag = "i2.pump2" }
-- sewer1 (user 2026-12-22: "floating water ... instead of it sitting over a pit"): the basin is a CLOSED PIT now - the west
-- and north gantries, the east footings, the island and a new SOUTH CATWALK (a 24 u retaining wall the lobby looks over;
-- before, the lobby's floor ran straight under the water). Its inner faces carry the water's marks: a dark wet band up
-- to MIDDLE (where the water stands most of the time), a ring at MIDDLE, a fainter ring at HIGH; a level gauge on the
-- north face the lobby sees; an inflow culvert on the east face that pours while the basin is MIDDLE / HIGH and stops
-- at LOW (sewer/SewerFx); the drained floor shows the sump grate, silt, a sunk barrel and the skids resting on it.
local function marks(faces)
  local out = {}
  for _, fc in ipairs(faces) do
    -- fc = { x0, z0, x1, z1 } a 0.4 u slab in front of a face
    out[#out + 1] = { fc[1], 0, fc[2], fc[3], 10.4, fc[4], "grime", tint = { 78, 88, 90 } }
    out[#out + 1] = { fc[1], 10.4, fc[2], fc[3], 11.6, fc[4], "grime", tint = { 40, 46, 48 } }
    out[#out + 1] = { fc[1], 21.2, fc[2], fc[3], 22.0, fc[4], "grime", tint = { 104, 108, 104 } }
  end
  return out
end
local BASIN_MARKS = marks({
  { -110, -140, -109.6, 120 },   -- the west gantry's face
  { -110, -140, 70, -139.6 },    -- the north gantry's face (west of the NE stair)
  { 109.6, -100, 110, 120 },     -- the east footings' face (south of the NE stair)
  { -110, 119.6, 110, 120 },     -- the south catwalk's face
  { -26.4, -50, -26, 10 }, { -26, -50.4, 24, -50 }, { -26, 10, 24, 10.4 }, -- the island
})
-- the level gauge on the north face (seen from the lobby): a white staff, LOW green / MIDDLE amber / HIGH red, ticks
local GAUGE = {
  { -76, 0, -139.6, -64, 23.6, -139.0, "trim", tint = { 228, 224, 214 } },
  { -78, 23.6, -139.8, -62, 26.2, -138.6, "band", tint = { 200, 196, 186 } },
  { -76, 0.4, -139.0, -64, 2.0, -138.6, "trim", tint = { 70, 170, 84 } },
  { -76, 10.2, -139.0, -64, 11.8, -138.6, "trim", tint = { 232, 186, 60 } },
  { -76, 21.2, -139.0, -64, 22.8, -138.6, "trim", tint = { 206, 66, 52 } },
}
for y = 4, 20, 2 do if y ~= 10 and y ~= 12 then GAUGE[#GAUGE + 1] = { -74, y, -139.0, -66, y + 0.35, -138.8, "trim", tint = { 60, 60, 64 } } end end
-- the inflow culvert in the east face (z 34..46): a stone frame, its sill (the lip the water leaves) and the dark bore
local CULVERT = {
  { 108.6, 26, 34, 110, 36, 46, "grime", tint = { 20, 22, 24 } },
  { 108.2, 36, 32, 110, 38.6, 48, "trim" }, { 108.2, 24, 32, 110, 36, 34, "trim" }, { 108.2, 24, 46, 110, 36, 48, "trim" },
  { 107.2, 24.6, 32, 110, 26.2, 48, "band" },
}
return {
  kind = "room",
  id = "plus:i2_cistern",
  base = "M1_houseA_1F",
  title = "THE GREAT CISTERN",
  -- 1 = down the stair from the tunnels (south); 2 = back from the old pump room (on the north gantry)
  entries = { { 0, 0, 206, 180 }, { 0, 24, -170, 0 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "hall", x0 = -150, z0 = -220, x1 = 150, z1 = 220,
    camCut = { h = 12 }, -- legends r10 (POLISH r8 audit: inner walls south of a walk hid Wes): drawn as low shelves (polish/PolishEdge; collision unchanged)
    wallH = 120,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = BAND, trim = TRIM, plate = PLATE },
    walls = {
      { -150, -146, -110, -140, 34 },                    -- the fence between the west and the north gantries
      { 110, -140, 150, 120, 40 },                        -- the east side's pump-house footings
      { -150, 190, -120, 220, 10 }, { 120, 190, 150, 220, 10 }, -- the lobby's corners (sewer1: 30 -> 10, the build-right audit's c SOUTH: they stood over Wes)
    },
    levels = {
      { -150, -140, -110, 120, 24 },                      -- the WEST GANTRY
      { -26, -50, 24, 10, 24 },                           -- the ISLAND (pump two)
      { -150, -220, 150, -140, 24 },                      -- the NORTH GANTRY
      { -110, 120, 110, 132, 24 },                        -- sewer1: the SOUTH CATWALK (the basin's retaining wall; the west ramp's head reaches it)
    },
    ramps = {
      { -150, 120, -110, 160, 24, 0 },                    -- lobby -> west gantry (high end north)
      { 24, -50, 64, 10, 24, 0, axis = "x" },             -- the island's maintenance stair down to the basin floor (high end west)
      { 70, -140, 110, -100, 24, 0 },                     -- the basin floor -> the north gantry (NE stair, high end north)
      { -106, 92, -82, 120, 0, 24 },                      -- sewer1: the basin floor -> the SOUTH CATWALK (the way back to the lobby at LOW; high end south)
    },
    plates = { { -30, 140, 30, 200, 0.6 } },
    clear = { 0.04, 0.05, 0.06 },
    light = { amb = { 0.4, 0.43, 0.48 }, inf = { { 0.3, 0.85, 0.45, 0.66, 0.66, 0.62 } },
      pts = { { 0, 50, 30, 0.45, 0.65, 0.85 }, { -130, 50, -40, 0.75, 0.66, 0.48 }, { 0, 60, -190, 0.8, 0.72, 0.5 } } },
    terrain = { -- (visual only: town/TownTerrain; open where the skids and the NE stair meet the gantries)
      surfaces = { steel = { room = "M1_out", mat = 1, px = { 193, 416, 253, 144 }, tile = 20 }, rail = { room = "M1_out", mat = 1, px = { 193, 0, 333, 33 }, tile = 30 } },
      railings = { { -110, -140, -110, -38, 24 }, { -110, -2, -110, 120, 24 }, { -110, -140, 70, -140, 24 } },
    },
    polish = {
      faces = false,
      surfaces = { wet = FLOOR, grime = GRIME },
      doorways = { { x = 0, z = -220, y = 24, f = 0, kind = "door", w = 15, h = 22, depth = 3, s = "trim", s2 = "band" } }, -- polishB: the north door's frame + recess (polish/DoorwayB)
      patches = {
        { x = -60, z = 60, r = 30, s = "grime", tint = { 96, 104, 100 } }, { x = 60, z = -90, r = 26, s = "grime", tint = { 96, 104, 100 } },
        { x = 40, z = 80, r = 20, s = "grime", tint = { 90, 98, 96 } }, { x = -80, z = 214, r = 18, s = "wet", tint = { 120, 134, 150 } },
      },
      hall = {
        surfaces = { grime = GRIME },
        pilasters = { every = 60, w = 12, d = 5, s = "trim", base = { h = 8, d = 2, s = "trim" }, cap = { h = 5, d = 3, s = "band" } },
        ledges = { { y = 70, h = 4, d = 3, s = "band" }, { y = 34, h = 3, d = 2, s = "band" } },
        cornice = { h = 6, d = 5, s = "trim" },
        skirting = { h = 6, d = 1.5, s = "trim" },
        -- the basin's water-stained lower walls, the drain sump's rim
        boxes = (function() -- sewer1: the marks, the gauge, the culvert (the old north grime slab sat inside the gantry: z-fought)
          local b = { { 28, -0.2, 70, 56, 0.6, 98, "trim", tint = { 120, 120, 126 } } }
          for _, l in ipairs({ BASIN_MARKS, GAUGE, CULVERT }) do for _, x in ipairs(l) do b[#b + 1] = x end end
          return b
        end)(),
        floor = {
          inlays = { { -24, 150, 24, 196, s = "band", tint = { 210, 220, 232 }, tile = 26, frame = { w = 2.5, h = 0.8, s = "trim" } } },
          grates = { { 32, 74, 52, 94, s = "trim", tint = { 150, 150, 156 } } },
          nosing = { s = "band", h = 2.4, d = 2.5 },
          ao = { w = 16, a = 0.5 },
        },
        rim = { w = 110, s = "trim", face = "wall", tint = { 200, 190, 172 } },
        apron = { depth = 160, s = "floor", tint = { 200, 190, 174 } },
      },
    },
  },
  look = {
    decals = { -- l11gen: ground wear (legends/LegendLife)
      { 14, 49, 9, 8, 15, kind = "blot", c = { 46, 58, 60 }, a = 0.34 },
      { -43, -72, 14, 12, 315, kind = "blot", c = { 46, 58, 60 }, a = 0.33 },
      { 86, 163, 18, 16, 294, kind = "blot", c = { 46, 58, 60 }, a = 0.29 },
      { -53, -147, 10, 7, 73, kind = "blot", c = { 46, 58, 60 }, a = 0.37 },
      { -70, -192, 18, 12, 289, kind = "blot", c = { 46, 58, 60 }, a = 0.29 },
      { 89, 128, 15, 10, 105, kind = "pebbles", c = { 46, 58, 60 }, a = 0.40 },
      { 36, 165, 9, 6, 158, kind = "pebbles", c = { 46, 58, 60 }, a = 0.35 },
      { -72, -194, 8, 5, 358, kind = "blot", c = { 46, 58, 60 }, a = 0.37 },
      { 78, 121, 15, 11, 198, kind = "blot", c = { 46, 58, 60 }, a = 0.31 },
      { -5, -55, 17, 16, 129, kind = "blot", c = { 46, 58, 60 }, a = 0.34 },
      { 33, -147, 17, 13, 190, kind = "blot", c = { 46, 58, 60 }, a = 0.29 },
      { -78, 6, 15, 14, 204, kind = "pebbles", c = { 46, 58, 60 }, a = 0.34 },
      { -86, 40, 11, 10, 354, kind = "blot", c = { 46, 58, 60 }, a = 0.29 },
      { 10, 64, 7, 6, 1, kind = "blot", c = { 46, 58, 60 }, a = 0.38 },
      { 48, 97, 8, 6, 41, kind = "pebbles", c = { 46, 58, 60 }, a = 0.29 },
      { 110, 182, 12, 10, 24, kind = "pebbles", c = { 46, 58, 60 }, a = 0.33 },
      { -50, 44, 8, 6, 166, kind = "oil", c = { 24, 22, 22 }, a = 0.31 },
      { 109, 131, 9, 8, 14, kind = "blot", c = { 46, 58, 60 }, a = 0.36 },
      { -87, -29, 8, 7, 142, kind = "blot", c = { 46, 58, 60 }, a = 0.41 },
      { 13, 82, 13, 11, 147, kind = "blot", c = { 46, 58, 60 }, a = 0.42 },
      { 75, 84, 14, 14, 203, kind = "pebbles", c = { 46, 58, 60 }, a = 0.39 },
      { 59, -15, 14, 10, 340, kind = "blot", c = { 46, 58, 60 }, a = 0.34 },
      { -57, 8, 14, 12, 326, kind = "blot", c = { 46, 58, 60 }, a = 0.38 },
      { 68, -115, 15, 13, 140, kind = "blot", c = { 46, 58, 60 }, a = 0.32 },
      { -122, -92, 17, 10, 135, kind = "oil", c = { 24, 22, 22 }, a = 0.28 },
      { 77, 10, 16, 12, 99, kind = "blot", c = { 46, 58, 60 }, a = 0.37 },
      { -44, -38, 9, 8, 335, kind = "pebbles", c = { 46, 58, 60 }, a = 0.32 },
      { -33, -100, 9, 6, 156, kind = "blot", c = { 46, 58, 60 }, a = 0.36 },
      { 54, 45, 8, 5, 69, kind = "blot", c = { 46, 58, 60 }, a = 0.39 },
      { 88, 53, 16, 10, 98, kind = "oil", c = { 24, 22, 22 }, a = 0.25 },
      { -38, 177, 9, 7, 358, kind = "pebbles", c = { 46, 58, 60 }, a = 0.37 },
      { -95, 68, 9, 7, 209, kind = "blot", c = { 46, 58, 60 }, a = 0.37 },
      { 103, 82, 14, 13, 271, kind = "pebbles", c = { 46, 58, 60 }, a = 0.33 },
      { -102, 199, 11, 7, 103, kind = "blot", c = { 46, 58, 60 }, a = 0.28 },
      { -3, 92, 12, 12, 196, kind = "blot", c = { 46, 58, 60 }, a = 0.38 },
      { -34, -130, 9, 6, 325, kind = "oil", c = { 24, 22, 22 }, a = 0.26 } },
    pools = { { -40, -206, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 40, -206, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 80, 174, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 0, 30, 34, c = { 0.45, 0.65, 0.85 }, a = 0.22 }, { -130, -40, 34, c = { 0.75, 0.66, 0.48 }, a = 0.22 }, { 0, -190, 34, c = { 0.80, 0.72, 0.50 }, a = 0.22 } }, -- l11gen: lamp light on the ground
    dust = { rate = 9, x0 = -150, z0 = -220, x1 = 150, z1 = 220, h = 26, c = { 0.85, 0.95, 1.0 }, a = 0.38, wind = 2 }, -- l11gen: motes in the air
    mist = { { -40, 40, 50, y = 4, c = { 0.65, 0.75, 0.8 }, a = 0.12 }, { 0, -20, 30, y = 26, c = { 0.7, 0.8, 0.85 }, a = 0.14, when = PUMP2 } },
    glows = {
      { 0, 34, -20, 10, c = { 0.95, 0.35, 0.2 }, a = 0.45, pulse = 1.5, when = { flag = "i2.pump2", is = false } },
      { 0, 34, -20, 12, c = { 0.4, 1.0, 0.55 }, a = 0.4, when = PUMP2 },
      { 0, 64, -216, 14, c = { 0.6, 0.85, 1.0 }, a = 0.35 },
    },
  },
  obstacles = {
    -- THE BASIN: LOW 0 / MIDDLE 11 / HIGH 22 (starts at MIDDLE); wade boxes shut its ways in while the water stands
    { id = "basin", kind = "tide", x = 0, y = 0, z = -10, x0 = -110, z0 = -140, x1 = 110, z1 = 120, levels = { 0, 11, 22 }, level = 2,
      wade = { { 28, -50, 72, 10 }, { 70, -134, 110, -92 }, { -106, 88, -82, 114 } } }, -- sewer1: the three stairs into the pit flood (the old south box: the lobby ran under the water)
    { id = "valve_w", kind = "pump", tide = "basin", x = -130, y = 24, z = -20, f = 90, look = "i2.basin_valve_look" },
    { id = "valve_i", kind = "pump", tide = "basin", x = 12, y = 24, z = 2, f = 0, look = "i2.basin_valve_look" },
    -- the NORTH GANTRY's valve: the way back (the basin starts at MIDDLE on every visit; the NE stair needs LOW)
    { id = "valve_n", kind = "pump", tide = "basin", x = 50, y = 24, z = -170, f = 0, look = "i2.basin_valve_look" },
    { id = "skid1", kind = "float", tide = "basin", x = -96, y = 0, z = -20, w = 28, d = 28 },
    { id = "skid2", kind = "float", tide = "basin", x = -68, y = 0, z = -20, w = 28, d = 28 },
    { id = "skid3", kind = "float", tide = "basin", x = -40, y = 0, z = -20, w = 28, d = 28 },
    -- PUMP TWO (TYPE PUZZLE: WATER primes it)
    { id = "pump2", kind = "type", thing = "basin", x = -6, y = 24, z = -34, f = 0, flag = "i2.pump2",
      look = "i2.pump2_look", hint = "i2.pump2_hint", solvedLine = "i2.pump2_solved", doneLook = "i2.pump2_done" },
    -- the island stair's GRILLE (lifts with pump two) and the north door's gate
    { id = "grille", kind = "gate", x = 27, y = 24, z = -20, w = 6, d = 60, look = "i2.grille_look", when = PUMP2 },
    { id = "north_gate", kind = "gate", x = 0, y = 24, z = -196, w = 40, d = 8, look = "i2.north_gate_look", when = PUMP2 },
    { id = "cistern_sign", kind = "sign", x = 40, y = 0, z = 190, f = 0, look = "i2.cistern_sign", piece = "original3.village_sign" },
  },
  -- sewer1: the basin valves wear the library's valve (a wheel on its stand; the bare pipe post read as a post)
  legendSkins = { { id = "valve_w", piece = "legends2.vent_valve", scale = 0.8 }, { id = "valve_i", piece = "legends2.vent_valve", scale = 0.8 }, { id = "valve_n", piece = "legends2.vent_valve", scale = 0.8 } },
  -- the stranded PSYDUCK in the drain sump (its disc model by reference) until it is rescued
  legendShow = { species = 54, x = 42, y = 0, z = 84, f = 0, h = 8, when = { flag = "i2.psyduck", is = false } },
  triggers = {
    { id = "i2_cistern_in", x = 0, y = 0, z = 180, w = 60, d = 30, script = "i2.cistern" },
    { id = "i2_psyduck", x = 42, y = 0, z = 70, w = 30, d = 18, script = "i2.psyduck" },
    { id = "sq12_plate3", x = -130, y = 24, z = 80, w = 30, d = 24, script = "sq12.plate3", when = { flag = "sq12.asked" } },
  },
  -- sewer1: the inflow culvert pours while the basin stands MIDDLE / HIGH (sewer/SewerFx)
  sewer = { falls = { { x = 107.2, z = 40, top = 25.6, w = 10, f = 270, tide = "basin", on = { 2, 3 }, reach = 3, mouth = { sill = 26.2, depth = 1.4 } } } }, -- falls3: pours out of the culvert's mouth (sewer/SewerFx)
  props = {
    -- sewer1: the basin floor (seen when drained): a sunk barrel, silted crates, an old pipe section, the outflow's iron mouth
    { id = "s1_piperun_w", piece = "crawler.pipe_run", x = -146, y = 24, z = -70, f = 90 },     -- the west gantry's mains with their valves + gauges
    { id = "s1_gauges_n", piece = "crawler.gauge_panel", x = 74, y = 24, z = -214, f = 0 },      -- the north gantry's pressure gauges
    { id = "s1_sunk_barrel", piece = "pyrite.barrel_lying", x = 66, y = 0, z = 30, f = 70, scale = 0.85, solid = false },
    { id = "s1_sunk_crate", piece = "outskirt.crate_weathered_a", x = -74, y = 0, z = 78, f = 20, scale = 0.42 },
    { id = "s1_sunk_pipe", piece = "under.pipe_section", x = -60, y = 0, z = -110, f = 15, scale = 1.6, solid = false },
    { id = "s1_outflow", piece = "under.pipe_elbow", x = 42, y = -14, z = 108, f = 180, scale = 0.55, solid = false },
    { id = "l11_1", piece = "cipher_lab.floor_clamp", x = -83, y = 0, z = 156, f = 185, scale = 0.78, solid = false }, -- l11gen
    { id = "l11_2", piece = "pyrite.barrel_lying", x = -80, y = 0, z = 166, f = 360, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_3", piece = "cipher_lab.steel_cylinders", x = -135, y = 24, z = -170, f = 279, scale = 1.06, solid = false }, -- l11gen
    { id = "l11_4", piece = "pyrite.barrel", x = -125, y = 24, z = -175, f = 202, scale = 0.87, solid = false }, -- l11gen
    { id = "l11_5", piece = "under.barrel", x = -134, y = 24, z = -161, f = 225, scale = 0.78, solid = false }, -- l11gen
    { id = "l11_6", piece = "cipher_lab.floor_clamp", x = -123, y = 24, z = -163, f = 33, scale = 0.83 }, -- l11gen
    { id = "l11_7", piece = "cipher_lab.steel_cylinders", x = -131, y = 24, z = -129, f = 83, scale = 0.83, solid = false }, -- l11gen
    { id = "l11_8", piece = "under.barrel", x = -133, y = 24, z = -127, f = 327, scale = 0.77, solid = false }, -- l11gen
    { id = "l11_9", piece = "pyrite.barrel_group", x = -95, y = 24, z = -208, f = 20, scale = 0.60 }, -- l11gen
    { id = "l11_10", piece = "pyrite.barrel", x = -102, y = 24, z = -194, f = 127, scale = 0.83, solid = false }, -- l11gen
    { id = "l11_11", piece = "interiors.barrels_crate", x = 82, y = 24, z = -204, f = 162, scale = 1.09 }, -- l11gen
    { id = "l11_12", piece = "cipher_lab.floor_clamp", x = 113, y = 0, z = 199, f = 245, scale = 0.91 }, -- l11gen
    -- the island: pump two's machine, its pipes
    { id = "pump2_machine", piece = "cipher_lab.machine_pipes", x = -10, y = 24, z = -46, f = 0, solid = false, scale = 0.8 },
    { id = "pump2_pipe", piece = "cipher_lab.pipe_post_a", x = 18, y = 24, z = -46, f = 0, solid = false },
    -- the north gantry: the door frame north, lamps, the pump house's ducts over the east footings
    -- polishB: the north door is a framed doorway (ground.polish.doorways) with the game's own door panel (door `look`)
    { id = "lamp_n1", piece = "lights.glass_lamp", x = -40, y = 24, z = -210, f = 0, solid = false },
    { id = "lamp_n2", piece = "lights.glass_lamp", x = 40, y = 24, z = -210, f = 0, solid = false },
    { id = "duct_e", piece = "pyrite.pipe_u", x = 140, y = 48, z = 0, f = 270, solid = false, scale = 2.5 },
    { id = "pipe_e", piece = "pyrite.pipe_l", x = 146, y = 48, z = -80, f = 270, solid = false, scale = 2.5 },
    { id = "tank_e", piece = "pyrite.water_tank", x = 130, y = 40, z = 60, f = 270, scale = 0.3 },
    { id = "pipe_w", piece = "cipher_lab.pipe_post_a", x = -146, y = 24, z = 60, f = 90, solid = false },
    { id = "cyl_n", piece = "cipher_lab.steel_cylinders", x = 120, y = 24, z = -190, f = 0 },
    -- the lobby: the city's planters, a lamp, spare skids stacked
    { id = "planter_w", piece = "phenac.planter_round", x = -100, y = 0, z = 200, f = 0, scale = 0.7 },
    { id = "lamp_l", piece = "lights.glass_lamp", x = 80, y = 0, z = 170, f = 0, solid = false },
    { id = "crates_l", piece = "pyrite.crate_stack_b", x = 104, y = 0, z = 140, f = 0 },
  },
  doors = {
    { id = "up_tunnels", x = 0, y = 0, z = 242, r = 10, to = { room = "plus:i2_tunnels", entry = 2 } },
    { id = "to_oldpump", x = 0, y = 24, z = -212, r = 10, to = { room = "plus:i2_oldpump", entry = 1 }, when = PUMP2,
      look = { room = "M1_out", set = 1, x = 0, y = 24, z = -218.8, f = 0 }, stepIn = true, _bld = "polishB" }, -- polishB: Phenac's door panel opens, Wes walks in (polish/DoorStepB); _bld = shut while locked (hm/HmDoor)
  },
}
