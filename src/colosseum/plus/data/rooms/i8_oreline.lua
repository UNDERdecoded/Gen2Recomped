-- COLOSSEUM+ LEGENDS round 13 room "plus:i8_oreline": THE OLD ORE LINE (chapter I8 "Eve of the Tower", COLOSSEUM_PLUS.md
-- 3.4 I8). Through the BULKHEAD in the Rustgate adit's west drift: the forgotten ore line that ran from the Pyrite pits
-- under the hill toward the Under. A NEW layout (hm/HmGround "hall" + legends/LegendShape's winding cave: the shape and
-- density standards, sections 22 / 23), ASSEMBLED BY REFERENCE in Pyrite's own red cliff rock and packed dirt (the town's
-- outdoor sheet M2_out, as the adit), the police station's rusty rail strip, the Under's plank timber; Pyrite's lamps,
-- crates and barrels. Original: the layout.
--   * the line runs north from the bulkhead past timber sets, a loader's spur (LOADER GRUSK - Shadow MANECTRIC), a miner's
--     side drift (a forgotten tin), a crew's medical crate;
--   * the COLLAPSED STRETCH: the floor has fallen into a pit under the rails (TYPE PUZZLE: GHOST - the old walkway drawn out of
--     the dark; the ORRE RANGERS' loan POKeMON otherwise), the lamp man NIBB beyond it, a raised signal ledge;
--   * the line goes on north to the RAILHEAD VAULT (plus:i8_vault).
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }   -- Pyrite's red cliff rock
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }   -- Pyrite's packed dirt
local CONC = { room = "M2_out", mat = 7, px = { 2, 436, 124, 124 }, tile = 40 }     -- worn concrete
local RAIL = { room = "M2_police_1F", mat = 3, px = { 0, 8, 410, 37 }, tile = 60 }  -- the rusty rail strip
local TIMBER = { room = "M4_subway_B1", mat = 10, px = { 2, 2, 60, 252 }, tile = 8 }  -- the Under's plank timber
local PATH = { flag = "i8.path" }
return {
  kind = "room",
  id = "plus:i8_oreline",
  base = "M2_houseA_1F",
  title = "THE OLD ORE LINE",
  -- 1 = in through the bulkhead (south); 2 = back from the railhead vault (north)
  entries = { { 0, 0, 196, 180 }, { 0, 0, -262, 0 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "hall", x0 = -160, z0 = -300, x1 = 160, z1 = 220,
    camCut = { h = 12 },
    wallH = 90,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = DIRT, wall = ROCK, band = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 40, h = 10 }, trim = ROCK, plate = CONC },
    walls = {},
    plates = { { -30, 170, 30, 210, 0.6 } },           -- the bulkhead's concrete sill
    clear = { 0.03, 0.025, 0.02 },
    light = { amb = { 0.34, 0.3, 0.28 }, inf = { { 0.25, 0.85, 0.45, 0.66, 0.54, 0.42 } },
      pts = { { 0, 40, 170, 0.95, 0.62, 0.3 }, { 40, 30, 60, 0.85, 0.55, 0.26 }, { -90, 26, -36, 0.8, 0.52, 0.26 },
        { 0, 30, -150, 0.6, 0.5, 0.7 }, { 60, 30, -210, 0.85, 0.55, 0.26 } } },
    terrain = { surfaces = { rock = ROCK, gravel = DIRT, conc = CONC, rail = RAIL }, cliffs = { surface = "rock" } },
    polish = {
      doorways = { { x = 0, z = -300, f = 0, kind = "door", w = 15, h = 22, depth = 3, s = "conc", s2 = "rail" } }, -- polishB: framed doorways on the walls (polish/DoorwayB)
      rock = ROCK,
      faces = { inset = 5, peaks = 22, tint = { 200, 176, 160 } },
      scree = { n = 1.2, r = 6, h = 4 },
      surfaces = { gravel = DIRT, conc = CONC },
      patches = { { x = 30, z = 90, r = 26, s = "gravel", tint = { 160, 140, 120 } }, { x = -30, z = -60, r = 24, s = "gravel", tint = { 150, 128, 108 } } },
      hall = {
        surfaces = { wood = TIMBER, rail = RAIL },
        floor = {
          -- the TRACK along the line: the rusty rail strip as two rails on a plank bed (the line's spine)
          inlays = { { -10, -296, 10, 200, s = "wood", tint = { 140, 112, 90 } } },
          grates = { { -6, -296, -4, 200, s = "rail", tint = { 170, 150, 140 } }, { 4, -296, 6, 200, s = "rail", tint = { 170, 150, 140 } } },
          ao = { w = 18, a = 0.55 },
        },
      },
    },
  },
  look = {
    rails = { { 0, 200, 0, -296, gauge = 10 } }, railTex = RAIL, -- cprail1: steel rails the whole line, over the pit too (the painted strips lay flat in the planks)
    pools = { { 0, 170, 30, c = { 1.0, 0.8, 0.5 }, a = 0.3 }, { 40, 60, 30, c = { 1.0, 0.8, 0.5 }, a = 0.26 }, { -90, -36, 26, c = { 1.0, 0.8, 0.5 }, a = 0.24 },
      { 0, -150, 34, c = { 0.55, 0.5, 0.75 }, a = 0.22 }, { 60, -210, 30, c = { 1.0, 0.8, 0.5 }, a = 0.26 } },
    dust = { rate = 10, x0 = -160, z0 = -300, x1 = 160, z1 = 220, h = 26, c = { 1.0, 0.85, 0.6 }, a = 0.36, wind = 2 },
    mist = { { 0, 0, -120, y = 2, c = { 0.35, 0.33, 0.45 }, a = 0.18 } },
    glows = { { 0, 6, -120, 22, c = { 0.55, 0.5, 0.9 }, a = 0.32, pulse = 3, when = PATH } },
  },
  obstacles = {
    -- the COLLAPSED STRETCH: a pit under the rails across the whole line (GHOST)
    { id = "i8_ghost_path", kind = "type", thing = "ghost_path", x = 0, y = 0, z = -120, f = 0, w = 100, d = 36, flag = "i8.path",
      look = "i8.path_look", hint = "i8.path_hint", solvedLine = "i8.path_done" },
    { id = "i8_line_sign", kind = "sign", x = -40, y = 0, z = 150, f = 0, look = "i8.line_sign", piece = "original3.village_sign" },
  },
  npcs = {
    { id = "i8_grusk", char = 81, x = 40, y = 0, z = 60, f = 270, trainer = "i8.grusk", sight = 60, name = "i8.grusk_name" },
    { id = "i8_nibb", char = 30, x = -20, y = 0, z = -200, f = 0, trainer = "i8.nibb", sight = 50, name = "i8.nibb_name" },
  },
  triggers = {
    { id = "i8_line_in", x = 0, y = 0, z = 170, w = 40, d = 16, script = "i8.line" },
    { id = "i8_cache", x = -112, y = 0, z = -36, w = 12, d = 12, script = "i8.cache" },
    { id = "i8_aid_line", x = 56, y = 0, z = 176, w = 10, d = 8, script = "i8.first_aid" },
  },
  props = {
    { id = "ol_aid", piece = "cipher_lab.metal_crate", x = 68, y = 0, z = 176, f = 90, scale = 0.6 },
    { id = "ol_lamp1", piece = "lights.barrel_lantern", x = -26, y = 0, z = 186, f = 0, solid = false },
    { id = "ol_lamp2", piece = "lights.barrel_lantern", x = 62, y = 0, z = 70, f = 0, solid = false },
    { id = "ol_lamp3", piece = "lights.barrel_lantern", x = 50, y = 0, z = -214, f = 0, solid = false },
    { id = "ol_crates", piece = "pyrite.crate_stack_a", x = 70, y = 0, z = 40, f = 90 },
    { id = "ol_barrels", piece = "pyrite.barrel_group", x = 66, y = 0, z = 92, f = 0, solid = false },
    { id = "ol_wheel", piece = "outskirt.wagon_wheel", x = -40, y = 0, z = 110, f = 60, scale = 0.6, solid = false },
    { id = "ol_tin", piece = "pyrite.barrel_lying", x = -122, y = 0, z = -44, f = 30, scale = 0.6, solid = false },
    { id = "ol_ties1", piece = "legends.track_ties", x = 0, y = 0, z = -20, f = 90, solid = false }, -- cprail1: along the line (they lay ACROSS it, f 0, sleepers without rails)
    { id = "ol_ties2", piece = "legends.track_ties", x = 0, y = 0, z = -218, f = 90, solid = false }, -- cprail1
    { id = "ol_shards", piece = "desert.rock_shards", x = 30, y = 0, z = -96, f = 0, scale = 0.7, solid = false },
    { id = "ol_boulder", piece = "desert.boulder_b", x = -44, y = 0, z = -100, f = 20, scale = 0.6 },
    { id = "ol_cart", piece = "pyrite.crates_barrel", x = -50, y = 0, z = 20, f = 90, scale = 0.7 },
    { id = "ol_tube", piece = "lights.tube_light", x = 0, y = 40, z = -240, f = 0, solid = false },
    -- polishB: the vault door is a framed doorway (ground.polish.doorways) with the game's own door panel (door `look`)
  },
  doors = {
    { id = "to_adit", x = 0, y = 0, z = 240, r = 10, to = { room = "plus:i3_adit", entry = 3 } },
    { id = "to_vault", x = 0, y = 0, z = -290, r = 10, to = { room = "plus:i8_vault", entry = 1 }, when = PATH,
      look = { room = "M4_out", set = 2, x = 0, y = 0, z = -298.8, f = 0 }, stepIn = true, _bld = "polishB" }, -- polishB: the Under's door panel opens, Wes walks in (polish/DoorStepB); _bld = shut while locked (hm/HmDoor); z -296 -> -290 (in front of the panel)
  },
}
