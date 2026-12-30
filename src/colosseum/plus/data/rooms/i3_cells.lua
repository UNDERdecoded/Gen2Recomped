-- COLOSSEUM+ LEGENDS round 7 room "plus:i3_cells": THE RUSTGATE MINE, room 4 of 7 (5 built) - THE HOLDING CELLS
-- (chapter I3 "Rustgate", COLOSSEUM_PLUS.md 3.4 I3 "a holding cell", 9 #5). The mine's old ore store, fenced into pens by
-- GRAVEL's crew: where Pyrite's missing POKeMON wait to be carried off. ASSEMBLED BY REFERENCE in Pyrite's rock and the
-- Under subway's concrete and tiles (M4_subway_B1, as the Under's B4), the gang's scrap bars and plates for the pen
-- fronts (snagem), Cipher's metal crates; the pens' POKeMON are disc models by reference (legends/LegendField).
--   * the store's floor: the CIPHER COURIER (the 3.7 RE-ISSUE holder: Shadows knocked out in an earlier chapter come back
--     with him, once); the pens along both side walls; the pens' RELEASE LEVER (padlocked: GRAVEL's keys);
--   * DEPUTY RHEA locked in the east cell (side quest SQ20: GRAVEL's keys open it);
--   * GRAVEL, the Snagem mine boss, before the barred gate to the deep workings (Shadow NUMEL + Shadow BALTOY);
--   * beaten, he throws Wes his keys: the gate opens, the pens open (a stray NUMEL stays with Wes) -> the DEEP LAB.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }
local FLOOR = { room = "M4_subway_B1", mat = 10, px = { 130, 386, 125, 125 }, tile = 40 }
local WALL = { room = "M4_subway_B1", mat = 14, px = { 130, 130, 124, 124 }, tile = 34 }
local BAND = { room = "M4_subway_B1", mat = 14, px = { 257, 258, 255, 40 }, tile = 60, h = 7 }
local PLATE = { room = "M4_subway_B1", mat = 10, px = { 386, 386, 126, 126 }, tile = 48 }
local CONCRETE = { room = "M4_subway_B1", mat = 14, px = { 260, 260, 248, 248 }, tile = 14 }
local GRIME = { room = "M4_subway_B1", mat = 14, px = { 66, 66, 60, 60 }, tile = 26 }
local TIMBER = { room = "M4_subway_B1", mat = 10, px = { 2, 2, 60, 252 }, tile = 8 }
local KEYS = { flag = "i3.beat_gravel" }
return {
  kind = "room",
  id = "plus:i3_cells",
  base = "M2_houseA_1F",
  title = "HOLDING CELLS",
  -- 1 = in from the ore gallery (south doorway); 2 = back from the deep lab (north)
  entries = { { 0, 0, 170, 180 }, { 0, 0, -176, 0 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "hall", x0 = -150, z0 = -210, x1 = 150, z1 = 200,
    wallH = 90,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = BAND, trim = BAND, plate = PLATE },
    walls = {
      -- the PENS: low concrete partitions along both side walls (their fronts are scrap-bar props)
      { -150, -100, -112, -96, 24 }, { -150, -20, -112, -16, 24 }, { -150, 60, -112, 64, 24 },
      { 112, -100, 150, -96, 24 }, { 112, -20, 150, -16, 24 }, { 112, 60, 150, 64, 24 },
      -- the deep workings' gate niche (north)
      { -150, -210, -30, -190, 60 }, { 30, -210, 150, -190, 60 },
    },
    plates = { { -40, -170, 40, -130, 0.6 } },        -- GRAVEL's stand before the gate
    clear = { 0.03, 0.03, 0.035 },
    light = { amb = { 0.34, 0.33, 0.34 }, inf = { { 0.3, 0.85, 0.45, 0.58, 0.55, 0.52 } },
      pts = { { 0, 40, 120, 0.9, 0.7, 0.45 }, { -120, 30, -40, 0.7, 0.62, 0.5 }, { 120, 30, -40, 0.7, 0.62, 0.5 }, { 0, 40, -150, 0.95, 0.45, 0.35 } } },
    polish = {
      doorways = { { x = 0, z = -210, f = 0, kind = "door", w = 15, h = 22, depth = 3, s = "rock", s2 = "concrete" } }, -- polishB: framed doorways on the walls (polish/DoorwayB)
      faces = false,
      surfaces = { grime = GRIME, wet = FLOOR, rock = ROCK },
      patches = {
        { x = -60, z = 100, r = 26, s = "grime", tint = { 110, 100, 90 } }, { x = 70, z = -60, r = 22, s = "grime", tint = { 110, 100, 90 } },
        { x = -130, z = 20, r = 18, s = "rock", tint = { 170, 140, 120 } }, { x = 130, z = 100, r = 18, s = "rock", tint = { 170, 140, 120 } },
      },
      hall = {
        surfaces = { concrete = CONCRETE, grime = GRIME, wood = TIMBER, rock = ROCK },
        pilasters = { every = 64, w = 9, d = 5, s = "wood", to = 60, base = { h = 6, d = 2, s = "band" }, cap = { h = 4, d = 3, s = "band" } },
        ledges = { { y = 60, h = 4, d = 4, s = "wood" } },
        cornice = { h = 6, d = 5, s = "band" },
        skirting = { h = 5, d = 1.5, s = "concrete" },
        floor = {
          grates = { { -20, 40, 20, 52, s = "band", tint = { 140, 140, 146 } } },
          ao = { w = 16, a = 0.55 },
        },
        rim = { w = 100, s = "rock", face = "rock", tint = { 170, 140, 120 } },
        apron = { depth = 140, s = "floor", tint = { 120, 120, 126 } },
      },
    },
  },
  look = {
    decals = { -- l11gen: ground wear (legends/LegendLife)
      { -6, 126, 13, 11, 193, kind = "pebbles", c = { 60, 40, 26 }, a = 0.38 },
      { 4, -52, 12, 12, 242, kind = "blot", c = { 60, 40, 26 }, a = 0.39 },
      { -11, 42, 8, 7, 143, kind = "pebbles", c = { 60, 40, 26 }, a = 0.30 },
      { 80, -26, 14, 12, 203, kind = "blot", c = { 60, 40, 26 }, a = 0.40 },
      { -122, -108, 16, 14, 22, kind = "oil", c = { 24, 22, 22 }, a = 0.26 },
      { -83, 71, 18, 12, 339, kind = "blot", c = { 60, 40, 26 }, a = 0.36 },
      { -8, -86, 16, 13, 262, kind = "blot", c = { 60, 40, 26 }, a = 0.33 },
      { 92, -140, 10, 9, 310, kind = "oil", c = { 24, 22, 22 }, a = 0.32 },
      { -82, 102, 8, 5, 312, kind = "blot", c = { 60, 40, 26 }, a = 0.28 },
      { -82, -155, 12, 11, 9, kind = "blot", c = { 60, 40, 26 }, a = 0.33 },
      { -31, -83, 16, 15, 128, kind = "oil", c = { 24, 22, 22 }, a = 0.29 },
      { -96, -12, 14, 10, 0, kind = "blot", c = { 60, 40, 26 }, a = 0.28 },
      { 61, 94, 16, 10, 261, kind = "blot", c = { 60, 40, 26 }, a = 0.38 },
      { 61, 64, 12, 9, 114, kind = "blot", c = { 60, 40, 26 }, a = 0.33 },
      { -65, -66, 15, 10, 213, kind = "pebbles", c = { 60, 40, 26 }, a = 0.36 },
      { -129, -148, 8, 5, 179, kind = "pebbles", c = { 60, 40, 26 }, a = 0.40 },
      { 129, 113, 9, 6, 344, kind = "pebbles", c = { 60, 40, 26 }, a = 0.28 },
      { 74, 117, 15, 9, 81, kind = "pebbles", c = { 60, 40, 26 }, a = 0.30 },
      { 1, -17, 7, 6, 166, kind = "blot", c = { 60, 40, 26 }, a = 0.28 },
      { -85, -181, 9, 6, 174, kind = "pebbles", c = { 60, 40, 26 }, a = 0.36 },
      { 27, -170, 15, 10, 316, kind = "blot", c = { 60, 40, 26 }, a = 0.35 },
      { 26, 17, 13, 9, 25, kind = "pebbles", c = { 60, 40, 26 }, a = 0.30 },
      { -73, -24, 12, 10, 329, kind = "blot", c = { 60, 40, 26 }, a = 0.36 },
      { -42, 6, 12, 9, 76, kind = "blot", c = { 60, 40, 26 }, a = 0.42 },
      { 39, -158, 9, 8, 68, kind = "blot", c = { 60, 40, 26 }, a = 0.33 },
      { -130, 19, 12, 8, 114, kind = "oil", c = { 24, 22, 22 }, a = 0.22 },
      { -13, 175, 13, 8, 291, kind = "blot", c = { 60, 40, 26 }, a = 0.42 },
      { 35, -56, 13, 13, 5, kind = "oil", c = { 24, 22, 22 }, a = 0.31 },
      { 120, -12, 17, 15, 343, kind = "oil", c = { 24, 22, 22 }, a = 0.22 },
      { -74, 105, 12, 7, 327, kind = "pebbles", c = { 60, 40, 26 }, a = 0.36 },
      { -90, 159, 9, 9, 280, kind = "pebbles", c = { 60, 40, 26 }, a = 0.33 },
      { 108, -92, 14, 13, 226, kind = "blot", c = { 60, 40, 26 }, a = 0.37 },
      { 21, 92, 12, 11, 253, kind = "blot", c = { 60, 40, 26 }, a = 0.37 },
      { -93, -96, 16, 15, 220, kind = "blot", c = { 60, 40, 26 }, a = 0.32 } },
    pools = { { -40, 154, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 40, 190, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 0, -202, 26, c = { 1.0, 0.3, 0.25 }, a = 0.30 }, { -148, 24, 30, c = { 0.75, 0.9, 1.0 }, a = 0.30 }, { 148, -36, 30, c = { 0.75, 0.9, 1.0 }, a = 0.30 }, { 0, 120, 34, c = { 0.90, 0.70, 0.45 }, a = 0.22 }, { -120, -40, 34, c = { 0.70, 0.62, 0.50 }, a = 0.22 }, { 120, -40, 34, c = { 0.70, 0.62, 0.50 }, a = 0.22 }, { 0, -150, 34, c = { 0.95, 0.45, 0.35 }, a = 0.22 } }, -- l11gen: lamp light on the ground
    dust = { rate = 9, x0 = -150, z0 = -210, x1 = 150, z1 = 200, h = 26, c = { 1.0, 0.85, 0.6 }, a = 0.38, wind = 2 }, -- l11gen: motes in the air
    glows = {
      { 0, 40, -196, 12, c = { 1.0, 0.3, 0.2 }, a = 0.45, pulse = 2, when = { flag = "i3.beat_gravel", is = false } },  -- the gate's red lamp
      { 0, 40, -196, 12, c = { 0.4, 1.0, 0.55 }, a = 0.4, when = KEYS },
      { -132, 26, -60, 7, c = { 1.0, 0.8, 0.5 }, a = 0.35, pulse = 5 }, { 132, 26, 20, 7, c = { 1.0, 0.8, 0.5 }, a = 0.35, pulse = 6 },
    },
    mist = { { 0, 0, 0, y = 2, c = { 0.45, 0.45, 0.5 }, a = 0.12 } },
  },
  obstacles = {
    -- the barred gate to the deep workings (GRAVEL's keys)
    { id = "lab_gate", kind = "gate", x = 0, y = 0, z = -200, w = 60, d = 6, look = "i3.lab_gate_look", when = KEYS },
    -- DEPUTY RHEA's cell door (east; GRAVEL's keys)
    { id = "rhea_door", kind = "gate", piece = "bk_pyrite.fence", f = 90, scale = 1.9, x = 112, y = 0, z = 22, w = 6, d = 76, look = "sq20.rhea_door", when = KEYS },
    { id = "cells_sign", kind = "sign", x = -60, y = 0, z = 170, f = 0, look = "i3.cells_sign", piece = "labkit.sign_cells" }, -- cpmodel3: a steel CELLS board, same spot
  },
  -- the pens' POKeMON (disc models by reference) until the pens open: a stray NUMEL, a MAREEP, a MACHOP
  legendShow = { species = 339, x = -132, y = 0, z = -58, f = 90, h = 8, when = { flag = "i3.numel", is = false } },
  npcs = {
    { id = "i3_courier", char = 81, x = -70, y = 0, z = 70, f = 90, trainer = "i3.courier", sight = 60, name = "i3.courier_name" },
    { id = "i3_gravel", char = 144, x = 0, y = 0, z = -150, f = 0, talk = "i3.talk_gravel", name = "i3.gravel_name",
      when = { flag = "i3.beat_gravel", is = false } },
    { id = "sq20_rhea", char = 47, x = 132, y = 0, z = 22, f = 270, talk = "sq20.talk_rhea", name = "sq20.rhea_name",
      when = { flag = "sq20.done", is = false } },
  },
  triggers = {
    { id = "i3_cells_in", x = 0, y = 0, z = 140, w = 40, d = 16, script = "i3.cells" },
    { id = "i3_pens", x = -96, y = 0, z = -150, w = 12, d = 12, script = "i3.pens" },
    { id = "i3_aid_cells", x = -116, y = 0, z = 182, w = 10, d = 8, script = "i3.first_aid" },      -- GRAVEL's crew's own med crate
    { id = "sq20_find", x = 96, y = 0, z = 22, w = 10, d = 34, script = "sq20.find", when = { flag = "i3.asked" } },
  },
  props = {
    { id = "l11_1", piece = "cipher_lab.steel_cylinder", x = 77, y = 0, z = -168, f = 327, scale = 0.84, solid = false }, -- l11gen
    { id = "l11_2", piece = "under.metal_box", x = 69, y = 0, z = -166, f = 21, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_3", piece = "under.metal_box", x = -102, y = 0, z = -113, f = 66, scale = 0.70, solid = false }, -- l11gen
    { id = "l11_4", piece = "under.metal_box", x = -96, y = 0, z = -106, f = 317, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_5", piece = "interiors.crate_stack_small", x = -53, y = 0, z = -126, f = 171, scale = 0.90 }, -- l11gen
    { id = "l11_6", piece = "cipher_lab.floor_clamp", x = -60, y = 0, z = -136, f = 90, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_7", piece = "under.metal_box", x = 51, y = 0, z = -122, f = 10, scale = 0.84, solid = false }, -- l11gen
    { id = "l11_8", piece = "under.metal_box", x = 43, y = 0, z = -117, f = 133, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_9", piece = "under.metal_box", x = 83, y = 0, z = -128, f = 90, scale = 0.62, solid = false }, -- l11gen
    { id = "l11_10", piece = "interiors.crate_stack_small", x = 92, y = 0, z = -133, f = 52, scale = 0.80 }, -- l11gen
    { id = "l11_11", piece = "interiors.crate_stack_small", x = -45, y = 0, z = -60, f = 268, scale = 0.83 }, -- l11gen
    { id = "l11_12", piece = "under.barrel", x = -54, y = 0, z = -54, f = 279, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_13", piece = "under.barrel", x = -20, y = 0, z = -85, f = 286, scale = 0.71, solid = false }, -- l11gen
    { id = "l11_14", piece = "under.barrel", x = -12, y = 0, z = -88, f = 61, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_15", piece = "cipher_lab.steel_cylinder", x = 43, y = 0, z = -79, f = 191, scale = 0.88, solid = false }, -- l11gen
    { id = "l11_16", piece = "under.metal_box", x = 45, y = 0, z = -87, f = 7, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_17", piece = "interiors.crate_stack_small", x = -10, y = 0, z = -8, f = 0, scale = 0.81 }, -- l11gen
    { id = "l11_18", piece = "cipher_lab.floor_clamp", x = -13, y = 0, z = -20, f = 103, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_19", piece = "cipher_lab.steel_cylinder", x = 26, y = 0, z = -8, f = 340, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_20", piece = "cipher_lab.steel_cylinder", x = 22, y = 0, z = -2, f = 298, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_21", piece = "interiors.crate_stack_small", x = -80, y = 0, z = 15, f = 88, scale = 0.74 }, -- l11gen
    { id = "l11_22", piece = "under.barrel", x = -87, y = 0, z = 7, f = 106, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_23", piece = "cipher_lab.floor_clamp", x = -10, y = 0, z = 32, f = 345, scale = 0.83 }, -- l11gen
    { id = "l11_24", piece = "interiors.crate_stack_small", x = -19, y = 0, z = 40, f = 17, scale = 0.80 }, -- l11gen
    { id = "l11_25", piece = "cipher_lab.metal_crate", x = 27, y = 0, z = 35, f = 88, scale = 0.71 }, -- l11gen
    { id = "l11_26", piece = "cipher_lab.steel_cylinder", x = 24, y = 0, z = 47, f = 240, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_27", piece = "interiors.crate_stack_small", x = 16, y = 0, z = 88, f = 135, scale = 0.65, solid = false }, -- l11gen
    { id = "l11_28", piece = "interiors.crate_stack_small", x = 21, y = 0, z = 99, f = 72, scale = 0.80 }, -- l11gen
    { id = "l11_29", piece = "cipher_lab.metal_crate", x = 50, y = 0, z = 82, f = 346, scale = 0.85 }, -- l11gen
    { id = "l11_30", piece = "cipher_lab.steel_cylinder", x = -56, y = 0, z = 110, f = 40, scale = 0.85, solid = false }, -- l11gen
    { id = "l11_31", piece = "cipher_lab.steel_cylinder", x = -59, y = 0, z = 104, f = 151, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_32", piece = "under.crate_stack", x = -126, y = 0, z = -169, f = 268, scale = 0.60 }, -- l11gen
    { id = "l11_33", piece = "interiors.crate_stack_small", x = -124, y = 0, z = -154, f = 212, scale = 0.71 }, -- l11gen
    { id = "l11_36", piece = "under.barrel", x = 122, y = 0, z = -152, f = 23, scale = 0.71, solid = false }, -- l11gen
    { id = "l11_37", piece = "cipher_lab.steel_cylinders", x = 53, y = 0, z = -186, f = 70, scale = 0.60, solid = false }, -- l11gen
    -- the pen fronts: scrap bars and plates, the pens' crates and troughs
    { id = "pen_w1", piece = "bk_pyrite.fence", x = -112, y = 0, z = -58, f = 90, scale = 1.9 },
    { id = "pen_w2", piece = "bk_pyrite.fence", x = -112, y = 0, z = 22, f = 90, scale = 1.9 },
    { id = "pen_w3", piece = "bk_pyrite.fence", x = -112, y = 0, z = 100, f = 90, scale = 1.9 },
    { id = "pen_e1", piece = "bk_pyrite.fence", x = 112, y = 0, z = -58, f = 270, scale = 1.9 },
    { id = "pen_e3", piece = "bk_pyrite.fence", x = 112, y = 0, z = 100, f = 270, scale = 1.9 },
    { id = "plate_w", piece = "snagem.scrap_plate", x = -132, y = 0, z = 100, f = 0, solid = false },
    { id = "bars_w", piece = "snagem.scrap_bars", x = -132, y = 0, z = -30, f = 0, solid = false },
    { id = "hay_e", piece = "pyrite.barrel_lying", x = 134, y = 0, z = 90, f = 0, solid = false },
    { id = "crate_e", piece = "pyrite.crate_pair", x = 134, y = 0, z = -60, f = 270, scale = 0.6 },
    -- the release lever's post, Cipher's crates, the courier's cart, lamps
    { id = "lever_post", piece = "cipher_lab.pipe_post_a", x = -100, y = 0, z = -162, f = 0, solid = false },
    { id = "crates_c1", piece = "cipher_lab.metal_crates", x = 80, y = 0, z = 150, f = 0 },
    { id = "crates_c2", piece = "cipher_lab.metal_crate", x = 60, y = 0, z = 120, f = 0 },
    { id = "cylinders", piece = "cipher_lab.steel_cylinders", x = -130, y = 0, z = 150, f = 90 },
    { id = "aid_box", piece = "cipher_lab.metal_crate", x = -136, y = 0, z = 186, f = 90, scale = 0.6 },
    { id = "lamp_c1", piece = "lights.barrel_lantern", x = -40, y = 0, z = 150, f = 0, solid = false },
    { id = "lamp_c2", piece = "lights.barrel_lantern", x = 40, y = 0, z = 186, f = 0, solid = false },
    { id = "red_gate", piece = "lights.red_light_bar", x = 0, y = 36, z = -206, f = 0, solid = false },
    { id = "tube_w", piece = "lights.tube_light_b", x = -148, y = 44, z = 20, f = 90, solid = false },
    { id = "tube_e", piece = "lights.tube_light_b", x = 148, y = 44, z = -40, f = 270, solid = false },
    -- polishB: the lab door is a framed doorway (ground.polish.doorways) with the game's own door panel (door `look`)
  },
  doors = {
    { id = "to_gallery", x = 0, y = 0, z = 222, r = 10, to = { room = "plus:i3_gallery", entry = 2 } },
    { id = "to_lab", x = 0, y = 0, z = -214, r = 10, to = { room = "plus:i3_lab", entry = 1 }, when = KEYS,
      look = { room = "M4_out", set = 2, x = 0, y = 0, z = -208.8, f = 0 }, stepIn = true, _bld = "polishB" }, -- polishB: the Under's door panel opens, Wes walks in (polish/DoorStepB); _bld = shut while locked (hm/HmDoor)
  },
}
