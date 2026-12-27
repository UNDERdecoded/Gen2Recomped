-- COLOSSEUM+ CPLUS-MINE-3 (cpmine3, user 2026-12-26) room "plus:i9_gallery2": B2 THE FAR GALLERY (chapter I9, quests/i9.lua).
-- Past the SEAL the second cavern: the FOSSIL SEAM west (crystal-cased fossils; behind a cracked wall), the RIG LEDGE north,
-- the COUNTERWEIGHT SPUR east of it, the FLOODED SEAM right across the cavern (black water, the richest crystal glowing under
-- it) and the far bank with the cage lift down to B3 (MINE-4 builds B3: the cable hangs slack until then). mine/MineShapes.
-- PUZZLES: (1) THE RIG - a Cipher harvest rig is parked across the ledge with its clamp arm locked out; the empty ORE CART
-- rolls on its rails BY HAND (cpmine5: `free`, no HM) two cells onto the COUNTERWEIGHT PLATE (i9.rig) and the arm swings clear
-- (the cart resets with the room until then: never a soft-lock). (2) cpmine5 (USER 2026-12-27: "Surf crossing replaced with a
-- puzzle" / "Boulders to make a bridge and watergate puzzles"): THE SLUICE CROSSING - the flooded seam is too deep to wade; an
-- old TRENCH (3 cells) runs across it under the water. A SLUICE GATE (one wheel on each bank, GymMech14 pump + `pair`) sends
-- the water one way or the other: SEAM LOW = the SPILL BAY floods, SEAM HIGH = the bay drains. Two loose boulders on old ore
-- skids sit in the bay, one on the shore (all `free`: pushed by hand). Sink the shore boulder into the first trench cell, drain
-- the bay, roll its boulders OUT onto the shore, turn the wheel the other way (the seam drops to wading depth, the bay floods)
-- and roll them along the trench: each sinks into the next cell - a causeway of crowns to the far bank. Filled cells stay
-- filled (Strength34 vars); every visit starts flooded (one wheel turn on either bank lowers it); A on a jammed boulder or
-- leaving the room puts the loose ones back: never a soft-lock (tests/colosseum_cpmine5_test.lua sweeps every state).
-- HM: ROCK SMASH (the fossil seam, optional), FLASH (the dark; a hidden ELIXIR) - none on the way on. Trainers: RIG TECH SABLE
-- on the ledge, ROGUE MINER BRANKO (double) at the shore, CRYSTAL CUTTER MAEVE (Shadow ANORITH) in the fossil seam. TOMAS
-- DELL is held on the far bank by the lift. The bay's floor holds the MAX REVIVE (was the SURF islet's).
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local RIG = { flag = "i9.rig" }
local G = { 1.0, 0.8, 0.36 }
-- the FLOODED SEAM's shore (world x, z) and its islet
local SEAM = { { -300, -96 }, { -220, -90 }, { -140, -98 }, { -60, -92 }, { 20, -100 }, { 100, -92 }, { 180, -98 }, { 300, -100 },
  { 300, -200 }, { 220, -208 }, { 120, -198 }, { 40, -194 }, { -40, -198 }, { -120, -206 }, { -220, -198 }, { -300, -204 } }
local ISLET = { { -194, -132 }, { -164, -126 }, { -150, -148 }, { -162, -172 }, { -190, -168 }, { -202, -150 } } -- (cpmine5: unused now - the SURF islet is gone)
-- cpmine5: THE SLUICE CROSSING (24 u cells: the trench at x 0, cells z -126 / -150 / -174; the push rows z -78 and x 0)
local CH = { z0 = -186, z1 = -114 }                  -- the channel (deep: walled off but for the trench)
local BAY = { -264, -114, -156, -18 }                -- the spill bay's basin (x0, z0, x1, z1)
local SEAM_LV, BAY_LV = { 6, 14, 24 }, { 0, 12, 24 } -- seam LOW = wading depth over the crowns; bay LOW = dry
local CRYSTALS = {
  { "g2_crys_l1", "brightvein.crystal_l", -262, 84, 120, 0.9 }, { "g2_crys_m1", "brightvein.crystal_m", -190, 32, 60, 0.9 },
  { "g2_crys_s1", "brightvein.crystal_s", -40, 220, 200, 1.0 }, { "g2_crys_m2", "brightvein.crystal_m", 96, 66, 300, 0.9 },
  { "g2_crys_s2", "brightvein.crystal_s", 176, 120, 40, 1.0 }, { "g2_spire", "brightvein.spire", 52, -262, 20, 1.0 },
  { "g2_crys_m3", "brightvein.crystal_m", -50, -262, 160, 0.9 }, { "g2_crys_s3", "brightvein.crystal_s", 186, -50, 260, 1.0 },
  { "g2_crys_s4", "brightvein.crystal_s", -186, -138, 90, 0.8 },
}
local props, pools, glows = {}, {}, {}
for _, c in ipairs(CRYSTALS) do
  props[#props + 1] = { id = c[1], piece = c[2], x = c[3], y = 0, z = c[4], f = c[5], scale = c[6], solid = false }
  local big = c[2]:find("_l") or c[2]:find("spire")
  pools[#pools + 1] = { id = c[1] .. "_pool", x = c[3], z = c[4], r = big and 58 or 40 }
  glows[#glows + 1] = { c[3], big and 22 or 12, c[4], big and 18 or 11, c = G, a = big and 0.42 or 0.32, pulse = 2.5 + (#glows % 3) }
end
-- the crystal glowing UNDER the water: dim gold glows just below the surface along the seam
for k = 0, 5 do glows[#glows + 1] = { -230 + k * 92, -3, -150 + ((k % 2) * 18 - 9), 16, c = { 0.9, 0.72, 0.3 }, a = 0.22, pulse = 3 + k % 2 } end
local more = {
  { id = "g2_shore1", piece = "brightvein.timber_set", x = 0, y = 0, z = 250, f = 0, scale = 1.0, solid = false },
  { id = "g2_lan1", piece = "brightvein.lantern", x = 40, y = 0, z = 210, f = 0 },
  -- the fossil seam: crystal-cased fossil slabs (scars + rock), a cutter's bench, a cart of cut stone
  { id = "g2_scar1", piece = "brightvein.scar", x = -236, y = 0, z = 44, f = 30, solid = false },
  { id = "g2_scar2", piece = "brightvein.scar", x = -170, y = 0, z = 140, f = 200, scale = 0.8, solid = false },
  { id = "g2_bench", piece = "original3.workbench", x = -206, y = 0, z = 100, f = 90, scale = 0.8 },
  { id = "g2_cart1", piece = "brightvein.ore_cart", x = -140, y = 0, z = 166, f = 100, scale = 0.85 },
  -- the rig ledge: the parked rig is the gate (obstacles); a shoring set, a lantern, the plate on the spur
  { id = "g2_shore2", piece = "brightvein.timber_set", x = 30, y = 0, z = 118, f = 10, scale = 0.95, solid = false },
  { id = "g2_lan2", piece = "brightvein.lantern", x = 116, y = 0, z = 156, f = 0 },
  { id = "g2_plate_rim", piece = "brightvein.points", x = 176, y = 0, z = 60, f = 270, scale = 0.8 },
  -- the shore: mooring posts of an old punt, a pump that died long ago
  { id = "g2_rocks1", piece = "desert.rock_shards", x = -70, y = 0, z = -106, f = 50, scale = 0.6, solid = false }, -- cpmine5: off the push row (was z -80)
  { id = "g2_rocks2", piece = "desert.rock_shards", x = 110, y = 0, z = -82, f = 200, scale = 0.6, solid = false },
  -- the far bank: the B3 cage lift and its winch
  { id = "g2_lift", piece = "jump1.winch", x = 0, y = 0, z = -290, f = 0, scale = 0.7 },
  { id = "g2_shore3", piece = "brightvein.timber_set", x = 0, y = 0, z = -232, f = 0, scale = 1.0, solid = false },
  { id = "g2_lan3", piece = "brightvein.lantern", x = -40, y = 0, z = -224, f = 0 },
  -- cpmine5: THE SLUICE GATE's two wheels (stone plinth + valve wheel; the pump obstacles draw no model of their own), the
  -- spill bay's old skid rails, the trench's marker posts (one each bank) and a lantern at each wheel
  { id = "g2_sluice_n", piece = "legends.first_pump", x = -110, y = 0, z = -48, f = 180, scale = 0.8, solid = false },
  { id = "g2_sluice_s", piece = "legends.first_pump", x = 34, y = 0, z = -214, f = 270, scale = 0.8, solid = false },
  { id = "g2_skids", piece = "brightvein.points", x = -206, y = 0, z = -30, f = 90, scale = 0.7, solid = false },
  { id = "g2_post_n", piece = "brightvein.timber_set", x = 30, y = 0, z = -104, f = 0, scale = 0.55, solid = false },
  { id = "g2_post_s", piece = "brightvein.timber_set", x = -30, y = 0, z = -196, f = 180, scale = 0.55, solid = false },
  { id = "g2_lan4", piece = "brightvein.lantern", x = -134, y = 0, z = -40, f = 0 },
  { id = "g2_lan5", piece = "brightvein.lantern", x = 56, y = 0, z = -230, f = 0 },
}
for _, p in ipairs(more) do props[#props + 1] = p end
return {
  kind = "room",
  id = "plus:i9_gallery2",
  base = "M2_houseA_1F",
  title = "THE BRIGHTVEIN - B2 FAR GALLERY",
  densityClass = "cave",
  -- 1 = in through the SEAL from the glowing galleries (south); 2 = back up the B3 lift (north; MINE-4)
  entries = { { 0, 0, 262, 180 }, { 0, 0, -270, 0 } },
  dark = { radius = 26, flash = 360, pools = pools },
  ground = {
    seatProps = true,
    kind = "cave", x0 = -320, z0 = -320, x1 = 320, z1 = 320,
    wallH = 110,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    blocks = { { -320, CH.z0, -12, CH.z1 }, { 12, CH.z0, 320, CH.z1 } }, -- cpmine5: the seam's deep water either side of the trench
    dress = { floor = DIRT, wall = ROCK, trim = ROCK },
    clear = { 0.01, 0.01, 0.008 },
    light = { amb = { 0.28, 0.25, 0.21 }, inf = { { 0.2, 0.9, 0.4, 0.55, 0.46, 0.32 } },
      pts = { { -262, 40, 84, 1.0, 0.8, 0.4 }, { 52, 50, -262, 1.0, 0.82, 0.42 }, { 0, 40, 220, 1.0, 0.7, 0.4 } } },
    terrain = { surfaces = { rock = ROCK, gravel = DIRT }, cliffs = { surface = "rock" } },
    polish = {
      rock = ROCK,
      faces = { inset = 5, peaks = 24, tint = { 160, 136, 112 } },
      scree = { n = 1.2, r = 6, h = 4 },
      surfaces = { gravel = DIRT },
    },
  },
  fx = { haze = { 0.06, 0.06, 0.05, 0.12 } },
  look = {
    dust = { rate = 8, x0 = -320, z0 = -320, x1 = 320, z1 = 320, h = 50, c = { 1.0, 0.86, 0.5 }, a = 0.32, wind = 0.6 },
    mist = { { -100, 0, -150, y = 2, c = { 0.26, 0.26, 0.24 }, a = 0.2 }, { 140, 0, -150, y = 2, c = { 0.26, 0.26, 0.24 }, a = 0.2 }, { 206, 0, -28, y = 2, c = { 0.3, 0.27, 0.22 }, a = 0.14 } },
    glows = glows,
    grade = { 1.0, 0.96, 0.88, 0.06, vignette = 0.5 },
  },
  zones = { { id = "i9_b2f_wild", x = -150, y = 0, z = 120, w = 140, d = 120, h = 40, table = "dex_i9.b2_far", rate = 0.05 } },
  obstacles = {
    -- THE RIG across the ledge (opens on i9.rig) and its counterweight: the empty cart (STRENGTH) two cells north onto the plate
    { id = "g2_rig", kind = "gate", x = 30, y = 0, z = 76, w = 100, d = 14, when = RIG, look = "i9.rig_look", piece = "brightvein.rig", scale = 1.0 },
    { id = "g2_cart", kind = "boulder", x = 150, y = 0, z = 110, piece = "brightvein.ore_cart_empty", scale = 0.8, look = "i9.rig_look", free = true, uxHint = "hand" }, -- cpmine5: rolls on its rails by hand (no STRENGTH)
    { id = "g2_plate", kind = "switch", x = 150, y = 0, z = 62, flag = "i9.rig", toast = "The ore cart thumps onto the counterweight plate. The rig's arm swings up and clear of the ledge!" },
    -- cpmine5: THE SLUICE CROSSING (was THE FLOODED SEAM - SURF): the seam + the spill bay (one watergate between them), the
    -- trench under the seam (3 cells, filled by hand-rolled boulders), the bay's two loose boulders + one on the shore
    { id = "cw_seam", kind = "tide", x = 0, y = 0, z = -150, x0 = -300, z0 = CH.z0, x1 = 300, z1 = CH.z1, levels = SEAM_LV, level = 3,
      wade = { { -12, CH.z0, 12, CH.z1, above = 7 } } },
    { id = "cw_bay", kind = "tide", x = -210, y = 0, z = -66, x0 = BAY[1], z0 = BAY[2], x1 = BAY[3], z1 = BAY[4], levels = BAY_LV, level = 3,
      wade = { { BAY[1], BAY[2], BAY[3], BAY[4] } } },
    { id = "cw_wheel_n", kind = "pump", tide = "cw_seam", pair = "cw_bay", x = -110, y = 0, z = -48, f = 180, model = false, look = "i9.sluice_look", sound = 0x47, flag = "i9.sluice" },
    { id = "cw_wheel_s", kind = "pump", tide = "cw_seam", pair = "cw_bay", x = 34, y = 0, z = -214, f = 270, model = false, look = "i9.sluice_look_s", sound = 0x47, flag = "i9.sluice" },
    { id = "cw_trench", kind = "crevice", x = 0, y = 0, z = -150, w = 24, d = 72, cross = "z", free = true, look = "i9.trench_look", uxHint = "clue" }, -- (no STRENGTH symbol: filled by hand)
    { id = "cw_rock0", kind = "boulder", x = 72, y = 0, z = -54, free = true, uxHint = "hand" },
    { id = "cw_rock1", kind = "boulder", x = -192, y = 0, z = -78, free = true, uxHint = "hand" },
    { id = "cw_rock2", kind = "boulder", x = -216, y = 0, z = -54, free = true, uxHint = "hand" },
    -- ROCK SMASH: the cracked wall into the fossil seam
    { id = "g2_crack", kind = "crack", x = -112, y = 0, z = 170, f = 80 },
    { id = "g2_sign", kind = "sign", x = 44, y = 0, z = 236, f = 0, look = "i9.sign_gallery2", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "g2_sable", char = 19, x = 24, y = 0, z = 140, f = 0, trainer = "i9.sable", sight = 60, name = "i9.sable_name" },
    { id = "g2_branko", char = 43, x = 120, y = 0, z = -92, f = 270, trainer = "i9.branko", sight = 70, name = "i9.branko_name" }, -- cpmine5: off the push lanes, his sight clear of both wheels (was 10, -56)
    { id = "g2_maeve", char = 19, x = -222, y = 0, z = 70, f = 0, trainer = "i9.maeve", sight = 60, name = "i9.maeve_name" },
    { id = "i9_tomas", char = 43, x = 36, y = 0, z = -266, f = 270, talk = "i9.talk_tomas", name = "i9.tomas_name", when = { flag = "i9.tomas", is = false } }, -- cpmine4: chained until freed
    { id = "sq72_tomas", char = 43, x = 36, y = 0, z = -266, f = 270, talk = "sq72.talk_tomas", name = "sq72.tomas_name", when = { all = { { flag = "i9.tomas" }, { flag = "i9.relit", is = false } } } }, -- cpmine4: freed, he gives SQ72 when talked to (at the claim yard after the relight)
  },
  triggers = {
    { id = "i9_gallery2_in", x = 0, y = 0, z = 244, w = 50, d = 16, script = "i9.gallery2_in", walkIn = true },
    { id = "i9_seam_lift", x = 0, y = 0, z = -276, w = 40, d = 10, script = "i9.seam_lift", walkIn = false },
  },
  props = props,
  finds = {
    { id = "g2_f1", x = -246, z = -96, item = 25, n = 1 },                     -- MAX REVIVE (cpmine5: the spill bay's floor, when drained; was the SURF islet)
    { id = "g2_f2", x = 206, z = -26, item = 36, n = 1, hidden = true },       -- ELIXIR (the east dead end: FLASH)
    { id = "g2_f3", x = -254, z = 28, item = 2, n = 2 },                       -- ULTRA BALL x2 (the fossil seam)
  },
  doors = {
    { id = "to_galleries", x = 0, y = 0, z = 296, r = 12, to = { room = "plus:i9_galleries", entry = 2 } },
    { id = "to_seam", x = 0, y = 0, z = -300, r = 12, to = { room = "plus:i9_seam", entry = 1 }, when = { flag = "i9.b3_open" } }, -- cpmine4: the B3 cage lift (i9.seam_lift)
  },
}
