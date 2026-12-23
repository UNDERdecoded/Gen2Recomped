-- COLOSSEUM+ LEGENDS round 11 room "plus:i7_cars": THE FREIGHT CARS (chapter I7 "Freight Line"; COLOSSEUM_PLUS.md 3.4 "train
-- cars"). Inside the stopped freight in the B4 siding, walked from the brake van at the back (south) to the engine (north):
-- three corrugated cars coupled by gangway plates - crates and drums lashed down, the Shadow POKeMON cages Vesk was
-- shipping - and the engine's cab with its BRAKE. Narrow by design (the cars are 100 u wide): the default camera frames
-- one car at a time; the gangways (24 u) are the only ways through.
-- ASSEMBLED BY REFERENCE: the Stand diner's planks for the car floors (S1_shop_1F), the Under subway's steel for the sides,
-- the Cipher lab's bands, Pyrite's / the Stand's / the Under's crates, drums and cages; original: the layout, the life.
--   * car 1: the guard PIKE (sight);
--   * car 2: the CAGES (the shipment), SQ38's stowaway FENN behind the drums, SQ39's third manifest page;
--   * car 3: tarpaulined crates; VESK steps out of the cab (a stop line across the gangway);
--   * the CAB: the BRAKE (i7.stopped).
local FLOOR = { room = "M4_subway_B1", mat = 10, px = { 130, 386, 125, 125 }, tile = 40 }  -- the Under's steel floor sheets
local WALL = { room = "M4_subway_B1", mat = 14, px = { 130, 130, 124, 124 }, tile = 34 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
local IRON = { room = "M2_out", mat = 7, px = { 912, 562, 110, 80 }, tile = 24 }
local VESK_HERE = { flag = "i7.beat_vesk", is = false }
return {
  kind = "room",
  id = "plus:i7_cars",
  base = "M1_houseA_1F",
  title = "THE FREIGHT CARS",
  entries = { { 0, 0, 96, 180 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "hall", x0 = -50, z0 = -380, x1 = 50, z1 = 120,
    camCut = { h = 12, cope = "capb", capTex = WALL, capTint = { 92, 96, 104 } }, -- polishB r2: the cut walls' tops in the room's own wall picture shaded dark, as the disc's cut walls read (they were white band slabs: tables in the field camera) --
    wallH = 46,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60, h = 6 }, trim = BAND, plate = IRON },
    walls = {
      -- the GANGWAYS between the cars (24 u openings)
      { -50, -4, -12, 4, 30 }, { 12, -4, 50, 4, 30 },
      { -50, -134, -12, -126, 30 }, { 12, -134, 50, -126, 30 },
      { -50, -264, -12, -256, 30 }, { 12, -264, 50, -256, 30 },
    },
    clear = { 0.02, 0.02, 0.025 },
    light = { amb = { 0.36, 0.34, 0.36 }, inf = { { 0.3, 0.85, 0.4, 0.55, 0.5, 0.48 } },
      pts = { { 0, 36, 60, 1.0, 0.8, 0.5 }, { 0, 36, -66, 1.0, 0.8, 0.5 }, { 0, 36, -196, 1.0, 0.8, 0.5 }, { 0, 30, -330, 1.0, 0.5, 0.25 } } },
    polish = {
      faces = false,
      hall = {
        pilasters = { every = 40, w = 6, d = 3, s = "trim", base = { h = 6, d = 2, s = "trim" }, cap = { h = 4, d = 2, s = "band" } },
        cornice = { h = 5, d = 4, s = "trim" },
        skirting = { h = 5, d = 1.5, s = "trim" },
        floor = { ao = { w = 12, a = 0.55 } },
        rim = { w = 100, s = "trim", face = "wall", tint = { 120, 118, 120 } },
        apron = { depth = 100, s = "floor", tint = { 90, 84, 80 } },
      },
    },
  },
  look = {
    decals = { -- l11gen: ground wear (legends/LegendLife)
      { -14, 49, 13, 11, 314, kind = "oil", c = { 24, 22, 22 }, a = 0.24 },
      { 10, 75, 13, 8, 220, kind = "pebbles", c = { 60, 40, 26 }, a = 0.34 },
      { 14, -87, 8, 5, 242, kind = "blot", c = { 60, 40, 26 }, a = 0.30 },
      { 4, -42, 12, 8, 60, kind = "blot", c = { 60, 40, 26 }, a = 0.41 },
      { 14, -204, 10, 8, 249, kind = "blot", c = { 60, 40, 26 }, a = 0.36 },
      { 20, -56, 18, 14, 237, kind = "blot", c = { 60, 40, 26 }, a = 0.41 },
      { 2, -216, 16, 11, 317, kind = "blot", c = { 60, 40, 26 }, a = 0.36 },
      { 17, -51, 18, 16, 17, kind = "oil", c = { 24, 22, 22 }, a = 0.22 },
      { -23, 6, 16, 14, 35, kind = "oil", c = { 24, 22, 22 }, a = 0.27 },
      { 15, -248, 13, 13, 185, kind = "blot", c = { 60, 40, 26 }, a = 0.30 },
      { 12, 84, 17, 17, 9, kind = "blot", c = { 60, 40, 26 }, a = 0.36 },
      { -2, -178, 13, 11, 262, kind = "blot", c = { 60, 40, 26 }, a = 0.30 },
      { -10, -325, 9, 7, 112, kind = "blot", c = { 60, 40, 26 }, a = 0.31 } },
    pools = { { 0, 64, 30, c = { 0.75, 0.9, 1.0 }, a = 0.30 }, { 0, -62, 30, c = { 0.75, 0.9, 1.0 }, a = 0.30 }, { 0, -192, 30, c = { 0.75, 0.9, 1.0 }, a = 0.30 }, { 0, 60, 34, c = { 1.00, 0.80, 0.50 }, a = 0.22 }, { 0, -66, 34, c = { 1.00, 0.80, 0.50 }, a = 0.22 }, { 0, -196, 34, c = { 1.00, 0.80, 0.50 }, a = 0.22 }, { 0, -330, 34, c = { 1.00, 0.50, 0.25 }, a = 0.22 } }, -- l11gen: lamp light on the ground
    dust = { rate = 9, x0 = -50, z0 = -380, x1 = 50, z1 = 120, h = 26, c = { 1.0, 0.85, 0.6 }, a = 0.38, wind = 2 }, -- l11gen: motes in the air
    glows = {
      { 0, 36, 60, 7, c = { 1.0, 0.82, 0.5 }, a = 0.45 }, { 0, 36, -66, 7, c = { 1.0, 0.82, 0.5 }, a = 0.45 },
      { 0, 36, -196, 7, c = { 1.0, 0.82, 0.5 }, a = 0.45 },
      { 0, 18, -340, 18, c = { 1.0, 0.45, 0.15 }, a = 0.5, pulse = 4, when = { flag = "i7.stopped", is = false } },   -- the firebox
      -- the cages' Shadow glow (until the train is stopped and the cages opened)
      { -30, 14, -60, 10, c = { 0.55, 0.2, 0.75 }, a = 0.45, pulse = 2, when = { flag = "i7.stopped", is = false } },
      { 30, 14, -90, 10, c = { 0.55, 0.2, 0.75 }, a = 0.45, pulse = 2, when = { flag = "i7.stopped", is = false } },
    },
    mist = { { 0, -350, 20, y = 10, c = { 0.7, 0.7, 0.74 }, a = 0.18, rise = 6, top = 30, when = { flag = "i7.stopped", is = false } } },
    grade = { 0.9, 0.82, 0.76, 0.06, vignette = 0.38 },
  },
  npcs = {
    { id = "i7_pike", char = 30, x = 20, y = 0, z = 30, f = 0, trainer = "i7.pike", sight = 60, name = "i7.pike_name" },
    { id = "i7_vesk", char = 113, x = 0, y = 0, z = -300, f = 0, talk = "i7.talk_vesk", name = "i7.vesk_name", when = VESK_HERE },
    { id = "sq38_fenn", char = 27, x = 34, y = 0, z = -110, f = 270, talk = "sq38.talk_fenn", name = "sq38.fenn_name", when = { flag = "sq38.found", is = false } },
  },
  triggers = {
    { id = "i7_vesk_stop", x = 0, y = 0, z = -272, w = 100, d = 10, script = "i7.talk_vesk", when = VESK_HERE },
    { id = "i7_brake", x = 0, y = 0, z = -356, w = 40, d = 12, script = "i7.brake" },
    { id = "sq39_p3", x = -30, y = 0, z = -30, w = 16, d = 12, script = "sq39.p3", when = { flag = "i7.asked" } },
  },
  props = {
    -- car 1 (the brake van end): lashed crates and drums
    { id = "c1_crates1", piece = "under.crate_stack", x = -36, y = 0, z = 80, f = 0 },
    { id = "c1_crates2", piece = "pyrite.crate_pair", x = 38, y = 0, z = 100, f = 0, scale = 0.8 },
    { id = "c1_drums", piece = "outskirt.drums_green_pair", x = -38, y = 0, z = 20, f = 0, scale = 0.8 },
    { id = "c1_box", piece = "under.metal_box", x = 38, y = 0, z = -20, f = 0, scale = 1.4 },
    { id = "c1_lamp", piece = "lights.tube_light", x = 0, y = 44, z = 60, f = 0, solid = false },
    -- car 2: the CAGES (the shipment) and FENN's hiding place
    { id = "c2_cage1", piece = "snagem.scrap_bars", x = -32, y = 0, z = -60, f = 90, scale = 0.6 },
    { id = "c2_cage2", piece = "snagem.scrap_bars", x = 32, y = 0, z = -90, f = 90, scale = 0.6 },
    { id = "c2_drums", piece = "outskirt.drums_green_trio", x = 36, y = 0, z = -122, f = 0, scale = 0.7 },
    { id = "c2_crates", piece = "cipher_lab.metal_crates", x = -36, y = 0, z = -110, f = 0, scale = 0.7 },
    { id = "c2_tray", piece = "interiors.crate_stack_small", x = -36, y = 0, z = -24, f = 0 },
    { id = "c2_lamp", piece = "lights.tube_light", x = 0, y = 44, z = -66, f = 0, solid = false },
    -- car 3: tarpaulined crates
    { id = "c3_crates1", piece = "pyrite.crate_stack_b", x = -36, y = 0, z = -160, f = 0, scale = 0.8 },
    { id = "c3_crates2", piece = "pyrite.crates_barrel", x = 36, y = 0, z = -200, f = 0, scale = 0.8 },
    { id = "c3_barrel", piece = "pyrite.barrel_lying", x = -34, y = 0, z = -232, f = 90, scale = 0.8 },
    { id = "c3_lamp", piece = "lights.tube_light", x = 0, y = 44, z = -196, f = 0, solid = false },
    -- the CAB: the firebox, the brake column, gauges
    { id = "cab_fire", piece = "pyrite.furnace_shed", x = 0, y = 0, z = -376, f = 0, scale = 0.3, solid = false },
    { id = "cab_brake", piece = "cipher_lab.pipe_post_b", x = 0, y = 0, z = -364, f = 0, scale = 0.7, solid = false },
    { id = "cab_gauge1", piece = "signage.screen_green", x = -30, y = 26, z = -378, f = 0, solid = false },
    { id = "cab_coal", piece = "pyrite.barrel_sheet", x = 34, y = 0, z = -330, f = 0, scale = 0.7 },
    { id = "cab_pipe", piece = "pyrite.pipe_u", x = -40, y = 0, z = -320, f = 90, scale = 0.7, solid = false },
  },
  doors = {
    { id = "cars_out", x = 0, y = 0, z = 142, r = 10, to = { room = "plus:i7_b4", entry = 2 } },
  },
  finds = {
    { id = "i7_find_cars", x = 6, z = -228, item = 2, n = 3 },     -- ULTRA BALL x3 in car 3 -- polishB: (38, -240) lay 12 u inside car 3's cage-stack cut (legends/LegendShapeRooms): beside the load, in the car's aisle
  },
}
