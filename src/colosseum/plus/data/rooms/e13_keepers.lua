-- COLOSSEUM+ RAYQUAZA round 5 room "plus:e13_keepers": THE SAND-CRAWLER, forward - THE VAULT ANTECHAMBER (chapter E13 "The
-- Collector", COLOSSEUM_PLUS.md 3.5 E13, 21.8 (the UMBRAL LENS), 31.14). Down the hatch under the bridge house: a dim,
-- carpeted gallery of the Collector's trophies, the VAULT DOOR at its far end. The Under's plates, the Cipher lab's
-- cylinders and crates, the library's columns by reference.
--   * P5 THE VAULT CODE: the vault door's three DIALS (each turns through CROWN, SCALE, KEY, EYE). The code is painted on
--     three plates round the gallery in DARKNESS CONCENTRATE - only E17's UMBRAL LENS reads it (`e17.key`; without it a
--     plate is a dark smear). A wrong code: the door's bolts stay put (no harm; the dials turn round and round).
--   * THE VAULT KEEPERS (the Collector's own trainers, no Shadows - section 8 LQ17): KEEPER ODILE and KEEPER MARSH (sight).
local FLOOR = { room = "M4_subway_B1", mat = 10, px = { 130, 386, 125, 125 }, tile = 40 }
local WALL = { room = "M4_subway_B1", mat = 14, px = { 130, 130, 124, 124 }, tile = 34 }
local BAND = { room = "M4_subway_B1", mat = 14, px = { 257, 258, 255, 40 }, tile = 60, h = 7 }
local PLATE = { room = "M4_subway_B1", mat = 10, px = { 386, 386, 126, 126 }, tile = 48 }
local CARPET = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local OPEN = { flag = "e13.code_open" }
return {
  kind = "room",
  id = "plus:e13_keepers",
  base = "M1_houseA_1F",
  title = "THE SAND-CRAWLER - THE VAULT ANTECHAMBER",
  -- 1 = down the hatch from the TOP DECK (south); 2 = back out of the VAULT (north)
  entries = { { 0, 0, 176, 180 }, { 0, 0, -176, 0 } },
  ground = {
    seatProps = true, -- rayquaza5: props seated on the terrain (legends/LegendGround)
    kind = "hall", x0 = -150, z0 = -240, x1 = 150, z1 = 200,
    wallH = 96,
    south = { h = 9, gaps = { { -20, 20 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = BAND, trim = BAND, plate = CARPET },
    walls = {
      -- the trophy alcoves' piers along both walls (the gallery is no box: bays between them)
      { -150, 80, -118, 100, 22 }, { 118, 80, 150, 100, 22 }, { -150, -60, -118, -40, 22 }, { 118, -60, 150, -40, 22 }, -- (low: the camera sees into the alcoves)
      -- the vault door's frame (north)
      { -150, -240, -50, -222, 90 }, { 50, -240, 150, -222, 90 },
      -- rayquaza6 (density 22): the runner's STANCHION ROPES either side (gaps at the islands' crossings and the keepers' lines)
      { -28, 66, -24, 150, 6 }, { 24, 66, 28, 150, 6 }, { -28, -98, -24, 12, 6 }, { 24, -102, 28, 12, 6 }, { -28, -190, -24, -140, 6 }, { 24, -190, 28, -140, 6 },
    },
    plates = { { -40, -200, 40, 170, 0.6 } },   -- the carpet runner
    -- rayquaza6 (density standard 22): the gallery's display islands either side of the runner
    levels = { { -104, 64, -52, 120, 6 }, { 52, 64, 104, 120, 6 }, { -104, -104, -52, -46, 6 }, { 52, -62, 104, -8, 6 } },
    clear = { 0.02, 0.015, 0.02 },
    light = { amb = { 0.4, 0.35, 0.4 }, inf = { { 0.3, 0.85, 0.4, 0.52, 0.46, 0.52 } },
      pts = { { 0, 60, 120, 1.0, 0.78, 0.5 }, { -120, 50, 20, 1.0, 0.72, 0.45 }, { 120, 50, -110, 1.0, 0.72, 0.45 }, { 0, 70, -200, 0.75, 0.55, 1.0 } } },
    polish = {
      faces = false,
      hall = {
        pilasters = { every = 40, w = 10, d = 6, s = "band", base = { h = 6, d = 2, s = "plate" }, cap = { h = 6, d = 3, s = "band" } },
        ledges = { { y = 60, h = 4, d = 5, s = "band" } },
        cornice = { h = 10, d = 6, s = "band" },
        skirting = { h = 7, d = 1.5, s = "plate" },
        floor = { ao = { w = 18, a = 0.6 } },
        rim = { w = 110, s = "band", face = "wall", tint = { 110, 96, 104 } },
        apron = { depth = 140, s = "floor", tint = { 110, 100, 104 } },
      },
    },
  },
  look = {
    cam = { dist = 300, pitch = 0.9 },
    pools = { { 0, -200, 50, c = { 0.7, 0.5, 1.0 }, a = 0.18 }, { -130, 140, 24, c = { 0.5, 0.2, 0.7 }, a = 0.22 }, { -136, 0, 24, c = { 0.5, 0.2, 0.7 }, a = 0.22 },
      { 136, -100, 24, c = { 0.5, 0.2, 0.7 }, a = 0.22 } },
    glows = { { 0, 40, -228, 30, c = { 0.65, 0.4, 1.0 }, a = 0.3, pulse = 1.5 }, { 0, 40, -228, 30, c = { 0.5, 1.0, 0.6 }, a = 0.3, when = OPEN } },
    grade = { 0.94, 0.86, 0.96, 0.06, vignette = 0.6 },
  },
  -- the VAULT DOOR: a steel shutter (plus/deeplab's, by rule) until the code holds
  deep = { shutters = { { id = "e13_vault_door", x0 = -50, z0 = -236, x1 = 50, z1 = -222, open = OPEN, h = 80 } } },
  spire = { deck = {
      wear = {
        { 0, 0, 8, 150, kind = "worn" },
        { -120, 140, 14, 10, kind = "oil" },
        { 110, -90, 12, 8, kind = "rust" },
        { 0, 176, 30, 14, kind = "sand" },
      },
  } },   -- rayquaza6: wear on the floor (plus/spire/CrawlerLook.wear)
  npcs = {
    { id = "e13_odile", char = 30, x = -60, y = 0, z = 30, f = 90, trainer = "e13.odile", sight = 60, name = "e13.odile_name" },
    { id = "e13_marsh", char = 29, x = 60, y = 0, z = -120, f = 270, trainer = "e13.marsh", sight = 60, name = "e13.marsh_name" },
  },
  triggers = {
    { id = "e13_keepers_in", x = 0, y = 0, z = 150, w = 60, d = 12, script = "e13.keepers_in", when = { flag = "e13.keepers_scene", is = false } },
    -- the three dark plates (the UMBRAL LENS reads them) and the door's dials
    { id = "e13_plate1_at", x = -116, y = 0, z = 140, w = 16, d = 12, script = "e13.plate1", uxHint = "clue" },
    { id = "e13_plate2_at", x = -122, y = 0, z = 0, w = 12, d = 16, script = "e13.plate2", uxHint = "clue" },
    { id = "e13_plate3_at", x = 122, y = 0, z = -100, w = 12, d = 16, script = "e13.plate3", uxHint = "clue" },
    { id = "e13_dial1_at", x = -40, y = 0, z = -206, w = 12, d = 8, script = "e13.dial1", uxHint = "hand" },
    { id = "e13_dial2_at", x = 0, y = 0, z = -206, w = 12, d = 8, script = "e13.dial2", uxHint = "hand" },
    { id = "e13_dial3_at", x = 40, y = 0, z = -206, w = 12, d = 8, script = "e13.dial3", uxHint = "hand" },
    { id = "e13_keepers_aid", x = 130, y = 0, z = 150, w = 12, d = 12, script = "e13.first_aid", uxHint = "heal" },
  },
  props = {
    { id = "e13_k_isle1", piece = "crawler.case", x = -78, y = 6, z = 92, f = 0, noSeat = true },
    { id = "e13_k_isle2", piece = "crawler.case", x = 78, y = 6, z = 92, f = 0, noSeat = true },
    { id = "e13_k_isle3", piece = "crawler.case", x = -78, y = 6, z = -74, f = 0, noSeat = true },
    { id = "e13_k_isle4", piece = "crawler.case", x = 78, y = 6, z = -34, f = 0, noSeat = true },
    -- rayquaza6: the gallery's trophies in display cases, the vault door's ring, the door's gauge panel (crawler kit)
    { id = "e13_k_case1", piece = "crawler.case", x = -134, y = 0, z = 130, f = 0 },
    { id = "e13_k_case2", piece = "crawler.case", x = 134, y = 0, z = 130, f = 0 },
    { id = "e13_k_case3", piece = "crawler.case", x = -134, y = 0, z = -140, f = 0 },
    { id = "e13_k_case4", piece = "crawler.case", x = 134, y = 0, z = -140, f = 0 },
    { id = "e13_k_case6", piece = "crawler.case", x = 134, y = 0, z = -20, f = 0 },
    { id = "e13_k_ring", piece = "crawler.vault_ring", x = 0, y = 0, z = -239, f = 0, scale = 1.35, solid = false, noSeat = true },
    { id = "e13_k_gauges", piece = "crawler.gauge_panel", x = 80, y = 0, z = -214, f = 0 },
    -- the plates (dark panels in the alcoves), the trophies
    { id = "e13_plate1", piece = "cipher_lab.metal_crate", x = -132, y = 0, z = 150, f = 90, scale = 0.45 },
    { id = "e13_plate2", piece = "cipher_lab.metal_crate", x = -138, y = 0, z = -6, f = 90, scale = 0.45 },
    { id = "e13_plate3", piece = "cipher_lab.metal_crate", x = 138, y = 0, z = -106, f = 270, scale = 0.45 },
    { id = "e13_trophy1", piece = "original3.ruin_column", x = -134, y = 0, z = 60, f = 0, scale = 0.6 },
    { id = "e13_trophy2", piece = "original3.ruin_column", x = 134, y = 0, z = 40, f = 0, scale = 0.6 },
    { id = "e13_trophy3", piece = "cipher_lab.steel_cylinder", x = 134, y = 0, z = -170, f = 0, scale = 0.7 },
    { id = "e13_trophy4", piece = "cipher_lab.steel_cylinder", x = -134, y = 0, z = -170, f = 0, scale = 0.7 },
    { id = "e13_dials", piece = "cipher_lab.wall_bracket", x = 0, y = 0, z = -226, f = 0, scale = 0.8, solid = false },
    { id = "e13_keepers_lamp1", piece = "lights.barrel_lantern", x = -60, y = 0, z = 170, f = 0, solid = false },
    { id = "e13_keepers_lamp2", piece = "lights.barrel_lantern", x = 60, y = 0, z = -190, f = 0, solid = false },
    { id = "e13_keepers_aidbox", piece = "interiors.crate_stack_small", x = 136, y = 0, z = 166, f = 0, scale = 0.6, solid = false },
  },
  doors = {
    { id = "to_deck", x = 0, y = 0, z = 222, r = 10, to = { room = "plus:e13_deck", entry = 2 } },
    { id = "to_vault", x = 0, y = 0, z = -232, r = 12, to = { room = "plus:e13_vault", entry = 1 }, when = OPEN },
  },
}
