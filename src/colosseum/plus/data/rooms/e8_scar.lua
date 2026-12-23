-- COLOSSEUM+ LEGENDS round 14 room "plus:e8_scar": THE SCAR - the impact crater at STARFALL BASIN's north end, where the first
-- fragment came down (COLOSSEUM_PLUS.md 9 #18; the fall's site DEOXYS r1 kept as R13's landmark - 24.1; chapter E8 "Star
-- Watch"). In from the basin (plus:e8_basin). A NEW outdoor layout (hm/HmGround `canyon`, shaped by legends/LegendShape: a
-- raised RIM of thrown rock round a scorched bowl, a gap in the rim's south side, the rim's east shoulder with its steps)
-- ASSEMBLED BY REFERENCE: Pyrite's rock tinted dark for the glassed bowl, its dirt for the ejecta, the disc's desert rocks /
-- shards; ORIGINAL (library_l14): the empty IMPACT PIT's meteorite shards, a fallen METEORITE (SQ67's third, on the bowl's east floor), the cliff
-- segments (library_l10).
-- The way: the rim's gap -> the bowl -> VESK's SURVEY RIG over the pit: LIEUTENANT SOLENNE (Shadow CLEFAIRY; a 3.7 re-issue
-- holder) -> the rig's CASE: IDA's stolen CHART PAGES (and the team's log: whatever fell here did not stay down - LQ14's
-- lead) -> back to IDA.
local GLASS = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 48 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local ASKED = { flag = "e8.asked" }
return {
  kind = "room",
  id = "plus:e8_scar",
  base = "M1_houseA_1F",
  title = "THE SCAR",
  entries = { { 0, 0, 196, 180 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "canyon", x0 = -220, z0 = -280, x1 = 220, z1 = 240,
    camCut = { h = 12 },
    blocks = { { -220, 218, 220, 240 } },
    dress = { floor = DIRT, wall = GLASS, trim = GLASS, plate = GLASS },
    polish = { edge = { h = 5, s = "wall", cap = "trim", face = "wall", drop = 18, clear = { 0 }, apron = { s = "floor", tint = { 140, 116, 104 }, hold = 0.5 } },
      faces = { inset = 1, peaks = 5, tint = { 120, 96, 90 } }, scree = { n = 5, r = 8, h = 6 },
      surfaces = { trail = GLASS },
      trails = { { pts = { { 0, 220 }, { -10, 120 }, { 10, 40 }, { 0, -20 } }, w = 18, lift = 1.0, tint = { 150, 126, 112 } } },
      relief = { seed = 144, noise = { amp = 2.6, scale = 40 }, trails = 1.0,
        mounds = { { -170, -200, 40, 40, 14, 0 }, { 170, -210, 40, 40, 14, 0 }, { -180, 120, 30, 30, 10, 0 } },
        flat = { { 0, 196, 26 }, { 0, -50, 50 }, { 130, -110, 24 } },
        shade = { k = 0.4 } } },
    clear = { 0.58, 0.5, 0.5 },
    light = { amb = { 0.54, 0.48, 0.5 }, inf = { { 0.35, 0.85, 0.35, 0.9, 0.8, 0.74 } } },
    terrain = { surfaces = { rock = GLASS, dirt = DIRT }, cliffs = { surface = "rock" } },
  },
  fx = { haze = { 0.8, 0.72, 0.7, 0.07 } },
  look = {
    decals = {
      { 0, -110, 70, 60, 0, kind = "blot", c = { 30, 26, 30 }, a = 0.55 },       -- the glassed pit's floor
      { 0, -110, 110, 90, 30, kind = "cracks", c = { 40, 30, 34 }, a = 0.35 },
      { -60, -40, 40, 30, 80, kind = "cracks", c = { 40, 30, 34 }, a = 0.3 },
      { 70, -30, 40, 30, 200, kind = "cracks", c = { 40, 30, 34 }, a = 0.3 },
    },
    pools = { { 0, -110, 60, c = { 0.55, 0.7, 1.0 }, a = 0.2 }, { 30, -40, 30, c = { 1.0, 0.8, 0.55 }, a = 0.18 } },
    glows = { { 0, 6, -110, 16, c = { 0.55, 0.75, 1.0 }, a = 0.45, pulse = 4 } },     -- the pit's glass, still faintly lit
    dust = { rate = 12, x0 = -220, z0 = -280, x1 = 220, z1 = 240, h = 30, c = { 0.9, 0.8, 0.78 }, a = 0.4, wind = 5 },
    mist = { { 0, -110, 80, y = -2, c = { 0.6, 0.66, 0.85 }, a = 0.14, rise = 3, top = 40 } },
    grade = { 0.9, 0.82, 0.84, 0.06, vignette = 0.3 },
  },
  obstacles = {
    { id = "scar_sign", kind = "sign", x = -30, y = 0, z = 170, f = 0, look = "e8.scar_sign", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "e8_solenne", char = 75, x = 40, y = 0, z = -40, f = 180, talk = "e8.talk_solenne", name = "e8.solenne_name", when = { all = { ASKED, { flag = "e8.solenne_gone", is = false } } } },
  },
  triggers = {
    { id = "e8_scar_in", x = 0, y = 0, z = 180, w = 40, d = 14, script = "e8.scar_in", when = ASKED },
    { id = "e8_aid_scar", x = 36, y = 0, z = 150, w = 12, d = 10, script = "e8.first_aid" },   -- the survey's first-aid case by the rim's gap
    { id = "e8_solenne_stop", x = 0, y = 0, z = 40, w = 60, d = 10, script = "e8.talk_solenne", when = { all = { ASKED, { flag = "e8.beat_solenne", is = false } } } },
    { id = "e8_case", x = 76, y = 0, z = -40, w = 12, d = 12, script = "e8.case", when = ASKED, uxHint = { icon = "item", spent = { flag = "e8.pages" } } },
    { id = "e8_pit", x = 0, y = 0, z = -60, w = 30, d = 10, script = "e8.pit", when = ASKED, uxHint = "clue" },
    { id = "sq67_m3", x = 100, y = 0, z = -26, w = 16, d = 14, script = "sq67.m3", when = { flag = "sq67.asked" }, uxHint = { icon = "hand", spent = { flag = "sq67.m3" } } },
  },
  props = {
    { id = "pD2_d1", piece = "desert.rock_pair_low", x = 19, y = 0, z = 131, f = 345, scale = 1.07, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d2", piece = "desert.boulder_c", x = -36, y = 0.8, z = 138, f = 300, scale = 0.85, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d3", piece = "desert.boulder_f", x = -58, y = 1.6, z = 160, f = 120, scale = 0.74, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d4", piece = "original.desert_shrub", x = 72, y = 0, z = 157, f = 240, scale = 0.84, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d5", piece = "original3.dry_grass", x = -73, y = -1.4, z = 134, f = 135, scale = 0.95, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d6", piece = "desert.rock_shards", x = 17, y = 0, z = 102, f = 285, scale = 0.82, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD_way1a", piece = "original3.lantern_post", x = -22, y = 0, z = 216, f = 0, solid = false }, -- polishD way-out marker
    { id = "pD_way1b", piece = "original3.lantern_post", x = 22, y = 0, z = 216, f = 0, solid = false }, -- polishD way-out marker
    -- THE PIT: the fragment's empty bed (glassed rock, shards) - nothing lies in it now
    { id = "pit_shard1", piece = "legends.meteorite", x = -30, y = 0, z = -120, f = 0, scale = 0.6 },
    { id = "pit_shard2", piece = "legends.meteorite", x = 26, y = 0, z = -96, f = 140, scale = 0.5 },
    { id = "pit_shard3", piece = "legends.meteorite", x = 10, y = 0, z = -140, f = 260, scale = 0.7 },
    { id = "pit_rocks", piece = "desert.rock_shards", x = 0, y = 0, z = -110, f = 0, solid = false, scale = 1.6 },
    -- VESK's SURVEY RIG over the pit: tripods, racks, the case, lamps
    { id = "rig_rack", piece = "legends.relay_rack", x = 70, y = 0, z = -70, f = 270, scale = 0.9 },
    { id = "rig_dish", piece = "legends.relay_dish", x = -70, y = 0, z = -70, f = 30, scale = 1.0 },
    { id = "rig_scope", piece = "legends.scope_small", x = 50, y = 0, z = -20, f = 0 },
    { id = "rig_case", piece = "cipher_lab.metal_crate", x = 76, y = 0, z = -52, f = 0, scale = 0.7 },
    { id = "rig_lamp1", piece = "lights.street_lamp", x = -50, y = 0, z = -10, f = 0 },
    { id = "rig_lamp2", piece = "lights.street_lamp", x = 50, y = 0, z = -150, f = 0 },
    { id = "rig_cyl", piece = "cipher_lab.steel_cylinders", x = -90, y = 0, z = -130, f = 0, scale = 0.8 },
    { id = "rig_aid", piece = "legends.trail_box", x = 50, y = 0, z = 150, f = 270 },
    -- SQ67's third meteorite on the bowl's east floor, below the shoulder
    { id = "met3", piece = "legends.meteorite", x = 116, y = 0, z = -40, f = 40, scale = 0.9 },
    -- the rim: thrown rock, cliff segments, hoodoos
    { id = "sw_w0", piece = "legends.mesa_wall", x = -214, y = 0, z = -40, f = 90, scale = 1.0, solid = false },
    { id = "se_w0", piece = "legends.mesa_wall", x = 214, y = 0, z = -40, f = 270, scale = 1.0, solid = false },
    { id = "sn_w0", piece = "legends.mesa_wall", x = -100, y = 0, z = -274, f = 0, scale = 1.0, solid = false },
    { id = "sn_w1", piece = "legends.mesa_wall", x = 100, y = 0, z = -274, f = 0, scale = 1.0, solid = false },
    { id = "s_hoodoo", piece = "desert.hoodoo_b", x = -180, y = 0, z = 180, f = 0 },
    { id = "s_rock1", piece = "desert.rock_cluster", x = -110, y = 0, z = 60, f = 0 },
    { id = "s_rock2", piece = "desert.rock_blocks", x = 120, y = 0, z = 70, f = 40, scale = 0.8 },
    { id = "s_rock3", piece = "desert.rock_trio", x = -140, y = 0, z = -160, f = 0 },
    { id = "s_shard1", piece = "desert.rock_shards", x = -60, y = 0, z = 100, f = 0, solid = false },
    { id = "s_shard2", piece = "desert.rock_shards", x = 80, y = 0, z = 120, f = 100, solid = false },
    { id = "s_bones", piece = "original3.bones", x = 150, y = 0, z = 160, f = 40, scale = 0.6, solid = false },
  },
  doors = {
    { id = "scar_out", x = 0, y = 0, z = 222, r = 12, to = { room = "plus:e8_basin", entry = 2 } },
  },
  finds = {
    { id = "e8_find_rim", x = -170, y = 0, z = 100, item = 109, n = 1, hidden = true },    -- STAR PIECE in the thrown rock (hidden)
  },
  zones = { { id = "e8_scar_wild", x = -120, y = 0, z = 20, w = 60, d = 80, h = 30, table = "dex_post.starfall_day", night = "dex_post.starfall_night", rate = 0.035 } },
}
