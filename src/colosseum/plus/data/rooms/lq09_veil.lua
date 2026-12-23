-- COLOSSEUM+ RAYQUAZA round 1 room "plus:lq09_veil": HIGHMESA SPIRE, floor 4 - THE VEILED STAIR (LQ09 "Tethered Sky",
-- COLOSSEUM_PLUS.md 31). The elders' third trial: the Spire's floor here is broken - a wide hole in its heart, filled to the
-- brim with CLOUD. Somewhere under the white, a way of stone SLABS; everywhere else, nothing. Red rock sculpted round it
-- (plus/lava/LavaShape -> LavaRock); the crew's LAMP posts stand on a few slabs (the disc's barrel lanterns, by reference -
-- plus/spire/SpireLink puts them on the grid's lamp cells). ORIGINAL (plus/spire/SpireLook): the cloud's opaque sheet and
-- drifting wisps, the slabs fading in where they are shown, the lamps' and the lead's glow on the cloud.
-- PUZZLE 3 (plus/spire/SpireRules veil, plus/spire/SpireField): a slab shows within the lead's GLOW (LIGHT 40 u, RADIANT 70 u,
-- IRIDESCENT 96 u; a plain lead none) and round a LIT LAMP (80 u for 15 s; stepping onto a lamp's slab lights it, again any
-- time). A step into the cloud = the crew's net below: back to the last lamp / the landing, a scrape - never a soft-lock.
-- The way (18 slabs) runs up the middle and swings east; a longer way goes round by the west; three false trails dead-end
-- in the cloud.
--   * SKY SCOUT LIRA on the north landing (sight; + Shadow MASQUERAIN).
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local SLAB = { room = "M3_shrine_1F", mat = 1, px = { 130, 2, 124, 124 }, tile = 30 }
return {
  kind = "room",
  id = "plus:lq09_veil",
  base = "M2_houseA_1F",
  title = "HIGHMESA SPIRE - VEILED STAIR",
  -- 1 = up from the GALE BRIDGES (the south landing); 2 = back down from the SKY DOCK (the north landing)
  entries = { { 0, 0, 186, 180 }, { 0, 0, -214, 0 } },
  ground = {
    seatProps = true, -- rayquaza5: props seated on the terrain (legends/LegendGround; doc 31.14)
    kind = "cave", x0 = -180, z0 = -260, x1 = 180, z1 = 230,
    wallH = -2,
    south = { h = -2, gaps = { { -18, 18 } }, porch = 28 },
    exitMark = true,
    dress = { floor = DIRT, wall = ROCK, trim = ROCK, plate = SLAB },
    plates = { { -60, 140, 60, 220, 0.6 }, { -70, -256, 70, -176, 0.6 } },   -- the landings' old paving
    blocks = { { -180, -176, -133, 140 }, { 133, -176, 180, 140 } },          -- the hole's rock sides (the way is over the cloud)
    clear = { 0.06, 0.06, 0.07 },
    light = { amb = { 0.56, 0.54, 0.56 }, inf = { { 0.2, 0.95, 0.25, 0.75, 0.76, 0.8 } },
      pts = { { 0, 60, 190, 1.0, 0.84, 0.6, k = { 1, 0.004, 0.0001 } }, { 0, 60, -220, 1.0, 0.84, 0.6, k = { 1, 0.004, 0.0001 } },
        { 0, 120, -20, 0.9, 0.92, 1.0, k = { 1, 0.002, 0.00002 } } },
      fog = { 260, 1000, 0.62, 0.64, 0.68 } },
    terrain = {
      surfaces = { rock = ROCK, bank = DIRT, ash = DIRT },
      sink = 4,
      lumps = { { x = -160, z = 200, r = 10, h = 10 }, { x = 160, z = 200, r = 10, h = 10 } },
    },
    polish = { doorways = { { x = 0, z = -262, y = 0, f = 0, kind = "rock", w = 26, h = 30, depth = 8 } }, -- polishD doorways (polish/DoorwayB): the doors' framed openings
      
      faces = { inset = 5, peaks = 20, tint = { 204, 160, 136 } }, scree = { n = 1.2, r = 6, h = 5 },
    },
  },
  shape = {
    cell = 8, fill = "rock", tall = 90, low = 14, seed = 231, run = 30,
    open = { { -134, -178, 134, 140 } },                     -- the cloud-filled hole (exact: the grid)
    paths = {
      { pts = { { 0, 232 }, { -4, 190 }, { 0, 142 } }, w = { 70, 150, 200 } },      -- the south landing
      { pts = { { 0, -176 }, { 6, -214 }, { 0, -262 } }, w = { 200, 150, 70 } },    -- the north landing
    },
    discs = { { -70, 190, 34 }, { 70, 196, 34 }, { 70, -214, 34 } },
  },
  look = {
    cam = { dist = 300, pitch = 0.86 },
    cave = {
      pts = { { -180, 226 }, { -180, 60 }, { -180, -120 }, { -170, -230 }, { -130, -258 }, { -40, -260 }, { 40, -260 }, { 130, -258 },
        { 170, -230 }, { 180, -120 }, { 180, 60 }, { 180, 226 } },
      h = 240, over = 12, amp = 16, scale = 30, foot = 4, tile = 46, seed = 233, drips = 6,
      tex = ROCK, crownTex = ROCK, crown = 260, tint = { 206, 156, 132 }, topDark = 0.7,
      lip = { pts = { { -190, -26 }, { 26, 190 } }, z = 222, h = 6, r = 8 },
      apron = { z = 220, depth = 240, drop = 0, bump = 1, under = 0.9, dark = true, tex = ROCK },
    },
    rubbleTex = ROCK,
    rubble = { { -166, 160, 12, 8, s = 3.0 }, { 166, 150, 12, 8, s = 3.0 }, { -166, -220, 10, 7, s = 3 }, { 166, -220, 10, 7, s = 3 } },
    pools = { { 0, 190, 50, c = { 1.0, 0.85, 0.6 }, a = 0.22 }, { 0, -214, 50, c = { 1.0, 0.85, 0.6 }, a = 0.22 } },
    dust = { rate = 10, x0 = -130, z0 = -176, x1 = 130, z1 = 140, h = 30, c = { 1, 1, 1 }, a = 0.35, wind = 1.5 },
    mist = { { 0, -20, 160, y = 4, c = { 0.92, 0.93, 0.96 }, a = 0.18, rise = 3, top = 50 } },
    grade = { 0.5, 0.5, 0.52, 0.03, vignette = 0.34 },
  },
  lava = { ns = "lq09" },
  spire = {
    -- the grid: 11 x 13 cells of 24 u from (-132, -174); row 1 = north. SS the south step, GG the north step.
    veil = {
      x0 = -132, z0 = -174, cell = 24,
      rows = {
        "## ## __ __ __ GG __ __ __ ## ##",
        "## __ __ __ .. .. .. .. __ __ ##",
        "__ __ .. .. .. __ __ LL __ __ __",
        "__ __ .. __ __ __ __ .. __ __ __",
        "__ .. LL __ __ __ __ .. .. __ __",
        "__ .. __ __ __ .. __ __ .. __ __",
        "__ .. .. .. __ .. __ __ .. __ __",
        "__ __ __ .. __ LL .. .. .. __ __",
        "__ __ __ .. __ .. __ __ __ __ __",
        "__ __ __ LL .. .. __ __ __ __ __",
        "__ __ __ __ __ .. __ .. .. __ __",
        "__ __ __ __ __ LL .. .. __ __ __",
        "__ __ __ __ __ SS __ __ __ __ __",
      },
    },
    clouds = { { y = 1.6, x0 = -134, z0 = -176, x1 = 134, z1 = 140, n = 60, r = 40, dy = 0.2, seed = 17, a = 0.75, drift = 0.01, tint = { 1, 1, 1 } } },
  },
  obstacles = {
    { id = "lq09_veil_sign", kind = "sign", x = 60, y = 0, z = 176, f = 0, look = "lq09.veil_sign", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "lq09_lira", char = 49, x = 76, y = 0, z = -214, f = 270, trainer = "lq09.lira", sight = 60, name = "lq09.lira_name" },
  },
  triggers = {
    { id = "lq09_veil_in", x = 0, y = 0, z = 168, w = 70, d = 12, script = "lq09.veil_in", when = { flag = "lq09.seen_veil", is = false } },
    { id = "lq09_veil_done", x = 0, y = 0, z = -196, w = 70, d = 14, script = "lq09.veil_done" },
  },
  props = {
    { id = "pD2_d1", piece = "desert.rock_stack", x = -79, y = 0, z = 163, f = 180, scale = 0.63, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d2", piece = "desert.boulder_c", x = -79, y = 0, z = 131, f = 30, scale = 0.75, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d3", piece = "desert.boulder_h", x = -96, y = 0, z = 178, f = 75, scale = 0.92, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d4", piece = "desert.rock_shards", x = 96, y = 0, z = 178, f = 90, scale = 0.72, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d5", piece = "desert.rock_pair_low", x = 87, y = 0, z = 145, f = 330, scale = 0.89, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d6", piece = "desert.rock_stack", x = -111, y = 0, z = 131, f = 30, scale = 0.68, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "sl_lamp_w", piece = "lights.barrel_lantern", x = -60, y = 0, z = 200, f = 0, solid = false },
    { id = "sl_lamp_e", piece = "lights.barrel_lantern", x = 60, y = 0, z = 210, f = 0, solid = false },
    { id = "sl_crates", piece = "under.crate_stack", x = -110, y = 0, z = 170, f = 90, scale = 0.55 },
    { id = "sl_rope", piece = "original2.rope_coil", x = 100, y = 0, z = 160, f = 0, solid = false },
    { id = "nl_col_w", piece = "original3.ruin_column", x = -100, y = 0, z = -240, f = 0, scale = 0.9 },
    { id = "nl_col_e", piece = "original3.ruin_column", x = 110, y = 0, z = -244, f = 0, scale = 0.8 },
    { id = "nl_drums", piece = "under.barrels_pair", x = -60, y = 0, z = -246, f = 0, scale = 0.6, solid = false },
    { id = "nl_lamp", noSeat = true, piece = "lights.red_light_bar", x = 0, y = 50, z = -258, f = 0, solid = false },
  },
  finds = {
    { id = "veil_f1", x = -72, z = -18, item = 109, n = 1 },                 -- STAR PIECE on the west way's slab
    { id = "veil_f2", x = 94, z = -240, item = 25, n = 1, hidden = true }, -- MAX REVIVE on the north landing (hidden) -- polishD
  },
  doors = {
    { id = "to_gale", x = 0, y = 0, z = 228, r = 10, to = { room = "plus:lq09_gale", entry = 2 } },
    { id = "to_dock", x = 0, y = 0, z = -256, r = 10, to = { room = "plus:lq09_dock", entry = 1 } },
  },
}
