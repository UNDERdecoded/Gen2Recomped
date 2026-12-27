-- COLOSSEUM+ CPLUS-MINE-4 (cpmine4, user 2026-12-26) room "plus:i9_seam": B3 THE DROWNED SEAM (chapter I9, quests/i9.lua).
-- The old seam that flooded forty years ago; Cipher pumps it to reach the richest crystal, glowing UNDER the black water.
-- mine/MineShapes: the cage lift's LANDING (south), the JUNCTION and its pillar loop, the SUMP chamber west (its far passage
-- drowned) and the GENERATOR nook beyond, THE DROWNED DRIFT north to the CHASM under the ORE CRANE and the LIFT chamber
-- (down to the refinery), the RUBBLE squeeze east to the MINERS' CAMP and the FLOODED STOPE, a caved dead end by the landing.
-- PUZZLES: (1) THE PUMPS - the drift pumps are dead: drain the SUMP's passage with the hand pump (puzzle/GymMech14 tide +
-- pump; HIGH / MIDDLE / LOW), walk through to the GENERATOR and restart it (i9.b3_gen), then the DRIFT PUMPS (powered now,
-- one each end) drop THE DROWNED DRIFT to LOW and its walkway surfaces. Every water level can be set again; the room starts
-- flooded on each visit, the generator stays running (the flag), and a pump stands on each side: never a soft-lock.
-- (2) THE ORE CRANE - the lift's approach fell into a chasm; the old ore crane (GymMech14 crane + consoles, one each side)
-- swings its steel girder between the SPOIL pocket, the CHASM and the SIDING: only over the chasm does it make a bridge.
-- HM: ROCK SMASH (the squeeze to the camp), SURF (the flooded stope's islet - optional), FLASH (the dark; a hidden ELIXIR).
-- Trainers: PUMP TECH ODA (Shadow CHINCHOU) in the sump, TECH VARGA at the generator, ROGUE MINER FENN at the junction, PUMP
-- TECH SALL (Shadow KABUTO) at the stope, the DIVERS NELL & ROWE (double) at the lift. REN and GUS (freed) keep the miners'
-- camp: their cot heals (the guarded rest point). Original models: assets/catalog/brightvein.lua + kits by reference.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local GEN = { flag = "i9.b3_gen" }
local G = { 1.0, 0.8, 0.36 }
local CYAN = { 0.45, 0.85, 0.8 }
-- the stope's shore + its islet (SURF)
local STOPE = { { 140, -110 }, { 190, -96 }, { 240, -112 }, { 258, -160 }, { 236, -208 }, { 186, -222 }, { 136, -200 }, { 122, -156 } }
local ISLET = { { 196, -152 }, { 214, -146 }, { 222, -166 }, { 206, -182 }, { 188, -172 } }
local CRYSTALS = {
  { "sm_crys_m1", "brightvein.crystal_m", -262, 150, 120, 0.9 }, { "sm_crys_s1", "brightvein.crystal_s", 40, 270, 200, 1.0 },
  { "sm_crys_l1", "brightvein.crystal_l", -262, -120, 40, 0.8 }, { "sm_crys_s2", "brightvein.crystal_s", 60, -270, 300, 1.0 },
  { "sm_spire", "brightvein.spire", 230, 60, 250, 0.9 }, { "sm_crys_m2", "brightvein.crystal_m", 136, 232, 260, 0.8 },
  { "sm_crys_s3", "brightvein.crystal_s", -132, -132, 80, 1.0 },
}
local props, pools, glows = {}, {}, {}
for _, c in ipairs(CRYSTALS) do
  props[#props + 1] = { id = c[1], piece = c[2], x = c[3], y = 0, z = c[4], f = c[5], scale = c[6], solid = false }
  local big = c[2]:find("_l") or c[2]:find("spire")
  pools[#pools + 1] = { id = c[1] .. "_pool", x = c[3], z = c[4], r = big and 58 or 40 }
  glows[#glows + 1] = { c[3], big and 22 or 12, c[4], big and 18 or 11, c = G, a = big and 0.4 or 0.3, pulse = 2.5 + (#glows % 3) }
end
-- the richest crystal glowing UNDER the water (the drift + the sump + the stope): dim gold just under the surface
for k = 0, 3 do glows[#glows + 1] = { 0, -2, 20 - k * 40, 15, c = { 0.9, 0.72, 0.3 }, a = 0.22, pulse = 3 + k % 2 } end
for k = 0, 2 do glows[#glows + 1] = { -236, -2, 50 - k * 45, 14, c = { 0.9, 0.72, 0.3 }, a = 0.2, pulse = 3.5 } end
glows[#glows + 1] = { 190, -2, -160, 18, c = { 0.9, 0.72, 0.3 }, a = 0.24, pulse = 3 }
local more = {
  -- the landing: the cage, its winch, a shoring set, a lantern
  { id = "sm_lift_s", piece = "jump1.winch", x = 30, y = 0, z = 288, f = 270, scale = 0.6 },
  { id = "sm_shore1", piece = "brightvein.timber_set", x = 0, y = 0, z = 222, f = 0, scale = 1.05, solid = false },
  { id = "sm_lan1", piece = "brightvein.lantern", x = -30, y = 0, z = 250, f = 0 },
  -- the sump: the hand pump's hoses, a pipe post, the drowned passage's shoring
  { id = "sm_pipe1", piece = "cipher_lab.pipe_post_a", x = -128, y = 0, z = 178, f = 90, scale = 0.8 },
  { id = "sm_hose1", piece = "crawler.pipe_run", x = -196, y = 0, z = 150, f = 70, scale = 0.6, solid = false },
  { id = "sm_shore2", piece = "brightvein.timber_set", x = -228, y = 0, z = 40, f = 10, scale = 0.95, solid = false },
  { id = "sm_lan2", piece = "brightvein.lantern", x = -148, y = 0, z = 92, f = 0 },
  -- the generator nook: the dead generator + its fuel drums
  { id = "sm_gen", piece = "cipher_lab.generator", x = -248, y = 0, z = -110, f = 90, scale = 0.8 },
  { id = "sm_drums", piece = "cipher_lab.steel_cylinders", x = -214, y = 0, z = -126, f = 0, scale = 0.7 },
  -- the drift: shoring at both mouths, the drift pumps' pipe runs
  { id = "sm_shore3", piece = "brightvein.timber_set", x = 6, y = 0, z = 120, f = 0, scale = 1.0, solid = false },
  { id = "sm_shore4", piece = "brightvein.timber_set", x = 0, y = 0, z = -104, f = 0, scale = 1.0, solid = false },
  { id = "sm_pipe2", piece = "cipher_lab.machine_pipes", x = 66, y = 0, z = 112, f = 270, scale = 0.6 },
  { id = "sm_lan3", piece = "brightvein.lantern", x = -34, y = 0, z = 70, f = 0 },
  -- the crane pockets: a spoil heap (west), a parked cart on the siding (east)
  { id = "sm_spoil", piece = "desert.rock_shards", x = -104, y = 0, z = -140, f = 30, scale = 0.7, solid = false },
  { id = "sm_cart", piece = "brightvein.ore_cart_empty", x = 112, y = 0, z = -128, f = 90, scale = 0.85 },
  -- the lift chamber: the cage down to the refinery, a shoring set, lanterns
  { id = "sm_lift_n", piece = "jump1.winch", x = 0, y = 0, z = -292, f = 0, scale = 0.7 },
  { id = "sm_shore5", piece = "brightvein.timber_set", x = 0, y = 0, z = -206, f = 0, scale = 1.0, solid = false },
  { id = "sm_lan4", piece = "brightvein.lantern", x = 50, y = 0, z = -222, f = 0 },
  { id = "sm_lan5", piece = "brightvein.lantern", x = -50, y = 0, z = -268, f = 0 },
  -- the miners' camp: the cot, a crate table, a lantern
  { id = "sm_cot", piece = "camp1.cargo", x = 214, y = 0, z = 118, f = 0, scale = 0.6 },
  { id = "sm_lan6", piece = "brightvein.lantern", x = 176, y = 0, z = 70, f = 0 },
  { id = "sm_rocks1", piece = "desert.rock_shards", x = 116, y = 0, z = 246, f = 120, scale = 0.6, solid = false },
}
for _, p in ipairs(more) do props[#props + 1] = p end
return {
  kind = "room",
  id = "plus:i9_seam",
  base = "M2_houseA_1F",
  title = "THE BRIGHTVEIN - B3 THE DROWNED SEAM",
  densityClass = "cave",
  -- 1 = off the cage lift from the far gallery (south); 2 = back up the refinery lift (north)
  entries = { { 0, 0, 262, 180 }, { 0, 0, -276, 0 } },
  dark = { radius = 26, flash = 360, pools = pools },
  ground = {
    seatProps = true,
    kind = "cave", x0 = -320, z0 = -320, x1 = 320, z1 = 320,
    wallH = 100,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = DIRT, wall = ROCK, trim = ROCK },
    clear = { 0.006, 0.012, 0.012 },
    light = { amb = { 0.2, 0.26, 0.26 }, inf = { { 0.2, 0.9, 0.4, 0.42, 0.5, 0.48 } },
      pts = { { -248, 40, -110, 0.6, 0.9, 0.8 }, { 0, 40, -240, 1.0, 0.8, 0.45 }, { 196, 40, 96, 1.0, 0.75, 0.42 }, { 0, 40, 252, 1.0, 0.7, 0.4 } } },
    terrain = { surfaces = { rock = ROCK, gravel = DIRT }, cliffs = { surface = "rock" } },
    polish = {
      rock = ROCK,
      faces = { inset = 5, peaks = 22, tint = { 120, 140, 136 } },
      scree = { n = 1.1, r = 6, h = 4 },
      surfaces = { gravel = DIRT },
    },
  },
  fx = { haze = { 0.03, 0.07, 0.07, 0.16 } },
  look = {
    dust = { rate = 6, x0 = -320, z0 = -320, x1 = 320, z1 = 320, h = 50, c = { 0.7, 0.9, 0.86 }, a = 0.28, wind = 0.4 },
    mist = { { 0, 0, -40, y = 2, c = { 0.2, 0.3, 0.3 }, a = 0.22 }, { -236, 0, 10, y = 2, c = { 0.2, 0.3, 0.3 }, a = 0.2 }, { 190, 0, -160, y = 2, c = { 0.2, 0.3, 0.3 }, a = 0.2 } },
    glows = glows,
    grade = { 0.92, 1.0, 1.0, 0.06, vignette = 0.52 },
  },
  zones = { { id = "i9_b3_wild", x = -150, y = 0, z = 140, w = 120, d = 80, h = 40, table = "dex_i9.b3_seam", rate = 0.05 },
    { id = "i9_b3_wild2", x = 0, y = 0, z = -240, w = 120, d = 80, h = 40, table = "dex_i9.b3_seam", rate = 0.04 } },
  obstacles = {
    -- THE PUMPS: the SUMP's drowned passage (hand pump) and THE DROWNED DRIFT (two powered pumps, one each end)
    { id = "sm_sump", kind = "tide", x = -236, y = 0, z = 5, x0 = -272, z0 = -60, x1 = -200, z1 = 70, levels = { 0, 12, 24 }, level = 3,
      wade = { { -272, -60, -200, 70 } } },
    { id = "sm_sump_pump", kind = "pump", tide = "sm_sump", x = -150, y = 0, z = 162, f = 270, look = "i9.sump_pump_look" },
    { id = "sm_drift", kind = "tide", x = 0, y = 0, z = -38, x0 = -50, z0 = -116, x1 = 50, z1 = 40, levels = { 0, 12, 24 }, level = 3,
      wade = { { -50, -116, 50, 40 } } },
    { id = "sm_pump_s", kind = "pump", tide = "sm_drift", x = 58, y = 0, z = 100, f = 270, power = GEN, look = "i9.drift_pump_look", dead = "i9.drift_pump_dead" },
    { id = "sm_pump_n", kind = "pump", tide = "sm_drift", x = 44, y = 0, z = -246, f = 270, power = GEN, look = "i9.drift_pump_look", dead = "i9.drift_pump_dead" },
    -- THE ORE CRANE: SPOIL pocket / the CHASM (the only stop with a gap: the girder bridges it) / the SIDING (where it starts)
    { id = "sm_crane", kind = "crane", x = 0, y = 0, z = -150, at = 3, girder = { 100, 38 }, rail = { -150, -142, 150, -130, 80 },
      stops = {
        { x = -90, z = -132, name = "i9.stop_spoil" },
        { x = 0, z = -168, name = "i9.stop_chasm", gap = { -50, -186, 50, -150 } },
        { x = 90, z = -132, name = "i9.stop_siding" },
      } },
    { id = "sm_desk_s", kind = "console", crane = "sm_crane", x = -72, y = 0, z = -124, f = 0, look = "i9.crane_desk_look" },
    { id = "sm_desk_n", kind = "console", crane = "sm_crane", x = -44, y = 0, z = -250, f = 90, look = "i9.crane_desk_look" },
    -- THE FLOODED STOPE (SURF, optional) and its islet
    { id = "sm_stope", kind = "water", x = 190, y = 0, z = -160, r = 70, poly = STOPE, holes = { ISLET }, wild = "dex_i9.b3_surf", rate = 0.06 },
    -- ROCK SMASH: the rubble squeeze to the camp
    { id = "sm_rubble", kind = "crack", x = 104, y = 0, z = 126, f = 80 },
    { id = "sm_sign", kind = "sign", x = 36, y = 0, z = 214, f = 0, look = "i9.sign_seam", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "sm_fenn", char = 43, x = -30, y = 0, z = 160, f = 90, trainer = "i9.fenn", sight = 60, name = "i9.fenn_name" },
    { id = "sm_oda", char = 30, x = -186, y = 0, z = 146, f = 0, trainer = "i9.oda", sight = 60, name = "i9.oda_name" },
    { id = "sm_varga", char = 23, x = -226, y = 0, z = -84, f = 0, trainer = "i9.varga", sight = 50, name = "i9.varga_name" },
    { id = "sm_sall", char = 30, x = 220, y = 0, z = -86, f = 180, trainer = "i9.sall", sight = 50, name = "i9.sall_name" },
    { id = "sm_divers", char = 19, x = 30, y = 0, z = -214, f = 90, trainer = "i9.divers", sight = 60, name = "i9.divers_name" },
    { id = "i9_ren", char = 52, x = 188, y = 0, z = 120, f = 180, talk = "i9.talk_ren", name = "i9.ren_name" },
    { id = "i9_gus", char = 43, x = 224, y = 0, z = 90, f = 270, talk = "i9.talk_gus", name = "i9.gus_name" },
  },
  triggers = {
    { id = "i9_seam_in", x = 0, y = 0, z = 240, w = 50, d = 16, script = "i9.seam_in", walkIn = true },
    { id = "i9_generator", x = -238, y = 0, z = -98, w = 16, d = 12, script = "i9.generator", walkIn = false },
    { id = "i9_cot", x = 214, y = 0, z = 108, w = 16, d = 12, script = "i9.cot", walkIn = false },
    { id = "i9_lift_b4", x = 0, y = 0, z = -282, w = 40, d = 10, script = "i9.lift_b4", walkIn = false },
    { id = "i9_sample_b3", x = -254, y = 0, z = -126, w = 12, d = 12, script = "sq72.b3", walkIn = false, when = { flag = "sq72.asked" } },
    { id = "sq73_drums", x = -214, y = 0, z = -126, w = 14, d = 10, script = "sq73.oil", walkIn = false }, -- cpmine4: the generator's fuel drums (SQ73 lamp oil)
  },
  props = props,
  finds = {
    { id = "sm_f1", x = 205, z = -164, item = 68, n = 1 },                     -- RARE CANDY (the islet: SURF)
    { id = "sm_f2", x = 126, z = 232, item = 36, n = 1, hidden = true },       -- ELIXIR (the caved dead end: FLASH)
    { id = "sm_f3", x = -270, z = 150, item = 2, n = 3 },                      -- ULTRA BALL x3 (the sump's nook)
    { id = "sm_f4", x = 250, z = 40, item = 21, n = 2 },                       -- HYPER POTION x2 (the camp's nook)
  },
  doors = {
    { id = "to_gallery2", x = 0, y = 0, z = 300, r = 12, to = { room = "plus:i9_gallery2", entry = 2 } },
    { id = "to_press", x = 0, y = 0, z = -306, r = 12, to = { room = "plus:i9_press", entry = 1 }, when = { flag = "i9.b4_open" } },
  },
}
