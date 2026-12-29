-- COLOSSEUM+ LEGENDS round 13 room "plus:i8_vault": THE RAILHEAD VAULT (chapter I8 "Eve of the Tower", COLOSSEUM_PLUS.md
-- 3.4 I8). The old ore line's forgotten terminus below the Rustgate workings: a U of walkways round the old turntable pit's
-- casing (legends/LegendShape plan: the room shape standard for built interiors, section 23), the loading deck along the
-- north with the siding's three ore cars - loaded with Cipher's cages - a raised gantry over the deck. ASSEMBLED BY
-- REFERENCE in the Under subway's concrete and tiles (M4_subway_B1, as the I7 siding), Pyrite's rock, the freight cars of
-- the I7 line (legends.boxcar_a / b), the gang's scrap bars for the cage fronts, Cipher's crates. Original: the layout.
--   * VESK on the deck (Shadow MACHAMP; a 3.7 re-issue holder); beaten, DEPUTY RHEA of the Pyrite police takes him;
--   * the RELEASE LEVER (west of the deck) opens every cage on the siding.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }
local FLOOR = { room = "M4_subway_B1", mat = 10, px = { 130, 386, 125, 125 }, tile = 40 }
local WALL = { room = "M4_subway_B1", mat = 14, px = { 130, 130, 124, 124 }, tile = 34 }
local BAND = { room = "M4_subway_B1", mat = 14, px = { 257, 258, 255, 40 }, tile = 60, h = 7 }
local PLATE = { room = "M4_subway_B1", mat = 10, px = { 386, 386, 126, 126 }, tile = 48 }
local CONCRETE = { room = "M4_subway_B1", mat = 14, px = { 260, 260, 248, 248 }, tile = 14 }
local GRIME = { room = "M4_subway_B1", mat = 14, px = { 66, 66, 60, 60 }, tile = 26 }
local TIMBER = { room = "M4_subway_B1", mat = 10, px = { 2, 2, 60, 252 }, tile = 8 }
local BEATEN = { flag = "i8.beat_vesk" }
return {
  kind = "room",
  id = "plus:i8_vault",
  base = "M2_houseA_1F",
  title = "RAILHEAD VAULT",
  entries = { { 0, 0, 130, 180 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "hall", x0 = -150, z0 = -200, x1 = 150, z1 = 160,
    wallH = 80,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    camCut = { h = 12, cope = "capb", capTex = WALL, capTint = { 92, 96, 104 } }, -- polishB r2: the cut walls' tops in the room's own wall picture shaded dark, as the disc's cut walls read (they were white band slabs: tables in the field camera)
    dress = { floor = FLOOR, wall = WALL, band = BAND, trim = BAND, plate = PLATE },
    walls = {},
    plates = { { -140, -196, 140, -150, 0.6 } },        -- the loading deck along the siding
    clear = { 0.03, 0.03, 0.035 },
    light = { amb = { 0.36, 0.35, 0.36 }, inf = { { 0.3, 0.85, 0.45, 0.58, 0.55, 0.52 } },
      pts = { { 0, 40, 120, 0.9, 0.7, 0.45 }, { -110, 30, -110, 0.95, 0.45, 0.35 }, { 110, 30, -110, 0.7, 0.62, 0.5 }, { 0, 40, -170, 0.8, 0.7, 0.5 } } },
    polish = {
      faces = false,
      surfaces = { grime = GRIME, wet = FLOOR, rock = ROCK },
      patches = { { x = -110, z = 20, r = 22, s = "grime", tint = { 110, 100, 90 } }, { x = 110, z = -20, r = 22, s = "grime", tint = { 110, 100, 90 } } },
      hall = {
        surfaces = { concrete = CONCRETE, grime = GRIME, wood = TIMBER, rock = ROCK },
        pilasters = { every = 64, w = 9, d = 5, s = "concrete", to = 60, base = { h = 6, d = 2, s = "band" }, cap = { h = 4, d = 3, s = "band" } },
        cornice = { h = 6, d = 5, s = "band" },
        skirting = { h = 5, d = 1.5, s = "concrete" },
        floor = { ao = { w = 16, a = 0.55 } },
        rim = { w = 100, s = "rock", face = "rock", tint = { 170, 140, 120 } },
        apron = { depth = 140, s = "floor", tint = { 120, 120, 126 } },
      },
    },
  },
  look = {
    rails = { { -150, -176, 150, -176, y = 1.6 } }, railTex = PLATE, -- cprail1: the siding's rails
    pools = { { 0, 120, 30, c = { 1.0, 0.8, 0.5 }, a = 0.3 }, { -110, -110, 30, c = { 1.0, 0.35, 0.28 }, a = 0.3 }, { 110, -110, 30, c = { 0.75, 0.9, 1.0 }, a = 0.26 },
      { 0, -170, 40, c = { 0.9, 0.75, 0.5 }, a = 0.24 } },
    dust = { rate = 9, x0 = -150, z0 = -200, x1 = 150, z1 = 160, h = 26, c = { 1.0, 0.85, 0.6 }, a = 0.36, wind = 2 },
    glows = {
      { -124, 30, -120, 8, c = { 1.0, 0.3, 0.2 }, a = 0.45, pulse = 2, when = { flag = "i8.freed", is = false } },  -- the lever's red lamp
      { -124, 30, -120, 8, c = { 0.4, 1.0, 0.55 }, a = 0.4, when = { flag = "i8.freed" } },
    },
  },
  obstacles = {
    { id = "i8_vault_sign", kind = "sign", x = -40, y = 0, z = 140, f = 0, look = "i8.vault_sign", piece = "original3.village_sign" },
  },
  npcs = {
    { id = "i8_vesk", char = 113, x = 0, y = 0, z = -100, f = 0, talk = "i8.talk_vesk", name = "i8.vesk_name", when = { flag = "i8.freed", is = false } },  -- (held by RHEA until the cages open)
    { id = "i8_rhea", char = 47, x = 30, y = 0, z = -70, f = 180, talk = "i8.talk_rhea", name = "i8.rhea_name", when = BEATEN },
  },
  triggers = {
    { id = "i8_vault_in", x = 0, y = 0, z = 110, w = 40, d = 14, script = "i8.vault" },
    { id = "i8_vesk_stop", x = 0, y = 0, z = -80, w = 60, d = 10, script = "i8.talk_vesk", when = { all = { { flag = "i8.asked" }, { flag = "i8.beat_vesk", is = false } } } },
    { id = "i8_lever", x = -110, y = 0, z = -110, w = 12, d = 12, script = "i8.lever" },
    { id = "i8_aid_vault", x = -56, y = 0, z = 140, w = 10, d = 8, script = "i8.first_aid" },   -- the Cipher crew's medical crate by the landing
  },
  props = {
    -- the siding's three ore cars with their cages, along the deck
    { id = "v_car1", piece = "legends.boxcar_a", x = -70, y = 2.6, z = -176, f = 0 },
    { id = "v_car2", piece = "legends.boxcar_b", x = -24, y = 2.6, z = -176, f = 0 },
    { id = "v_car3", piece = "legends.boxcar_a", x = 22, y = 2.6, z = -176, f = 0 },
    { id = "v_car4", piece = "legends.boxcar_b", x = 68, y = 2.6, z = -176, f = 0 },
    { id = "v_bars1", piece = "snagem.scrap_bars", x = -60, y = 0, z = -160, f = 0, solid = false, when = { flag = "i8.freed", is = false } },
    { id = "v_bars2", piece = "snagem.scrap_bars", x = 30, y = 0, z = -160, f = 0, solid = false, when = { flag = "i8.freed", is = false } },
    { id = "v_lever", piece = "cipher_lab.pipe_post_a", x = -124, y = 0, z = -120, f = 0, solid = false },
    { id = "v_crates1", piece = "cipher_lab.metal_crates", x = -130, y = 0, z = 40, f = 90 },
    { id = "v_aid", piece = "cipher_lab.metal_crate", x = -66, y = 0, z = 150, f = 90, scale = 0.6 },
    { id = "v_crates2", piece = "cipher_lab.metal_crate", x = 126, y = 0, z = 20, f = 0 },
    { id = "v_cyl", piece = "cipher_lab.steel_cylinders", x = 130, y = 0, z = -40, f = 90, solid = false },
    { id = "v_lamp1", piece = "lights.barrel_lantern", x = -26, y = 0, z = 140, f = 0, solid = false },
    { id = "v_lamp2", piece = "lights.barrel_lantern", x = 26, y = 0, z = 140, f = 0, solid = false },
    { id = "v_red", piece = "lights.red_light_bar", x = -124, y = 30, z = -124, f = 0, solid = false },
    { id = "v_tube", piece = "lights.tube_light_b", x = 0, y = 50, z = -196, f = 0, solid = false },
    { id = "v_barrels", piece = "pyrite.barrel_group", x = -120, y = 0, z = -40, f = 0, solid = false },
    { id = "v_ties", piece = "legends.track_ties", x = -80, y = 0.6, z = -176, f = 0, solid = false }, -- cprail1: the siding UNDER its four box cars, wall to wall (one piece lay crosswise, 0,-184 f 90)
    { id = "v_ties_b", piece = "legends.track_ties", x = 80, y = 0.6, z = -176, f = 0, solid = false }, -- cprail1
  },
  doors = {
    { id = "to_line", x = 0, y = 0, z = 182, r = 10, to = { room = "plus:i8_oreline", entry = 2 } },
  },
}
