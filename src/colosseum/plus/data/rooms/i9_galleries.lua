-- COLOSSEUM+ CPLUS-MINE-3 (cpmine3, user 2026-12-26) room "plus:i9_galleries": B2 THE GLOWING GALLERIES (chapter I9,
-- quests/i9.lua). The showpiece: natural caverns where gold LIGHT CRYSTALS are the only light (hm/HmObstacles `dark`: FLASH shows
-- the whole cavern and the hidden finds; without it Wes walks from one crystal's pool to the next). mine/MineShapes: the cage
-- lift's LANDING, the SUNSHAFT CHAMBER, THE PRISM ROAD's five winding legs round the great GALLERY's rock island, the SEAL's
-- passage north, the SINGING GROTTO east (behind a ROCK SMASH squeeze) and its crystal-walled nook, two dead ends.
-- PUZZLES: (1) THE PRISM ROAD - the SUNSHAFT LENS throws a beam east; four PRISM MOUNTS (puzzle/GymMech14 mirrors, A: turn,
-- every one starts wrong) carry it east-north-east-north-west into the SEAL's socket crystal (a receiver: i9.seal) and the SEAL
-- door opens; the beam lights its own path in the dark; the surveyor's note by the shaft gives the legs. (2) THE SINGING GROTTO
-- (optional, the bonus) - four singing crystals woken FAINTEST to LOUDEST (statue trial; a wrong one silences all, try again):
-- the crystal wall falls (i9.chime) - a STAR PIECE + a MOON STONE. HM: ROCK SMASH (the squeeze), FLASH (the dark; a hidden
-- STAR PIECE in the west dead end). Trainers: DRILL FOREMAN KORVO (double, Shadow SHUPPET) in the great gallery, HARVESTER DUNN
-- (Shadow LILEEP) on the fifth leg, SCIENTIST NIM in the grotto. MINER BETTE chained to a harvest rig in the sunshaft chamber.
-- Original models: assets/catalog/brightvein.lua (make_library_models_i9.py); the rock / dirt by reference as B1.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local SEAL = { flag = "i9.seal" }
local CHIME = { flag = "i9.chime" }
local G = { 1.0, 0.8, 0.36 }      -- the crystals' gold
-- the crystal light: a pool on the floor + a soft glow per cluster (their own baked bright model is the rest)
local CRYSTALS = {
  { "gl_crys_l1", "brightvein.crystal_l", -248, 92, 200, 1.0 }, { "gl_crys_m1", "brightvein.crystal_m", -168, 196, 160, 1.0 },
  { "gl_spire", "brightvein.spire", -236, 170, 30, 1.0 }, { "gl_crys_s1", "brightvein.crystal_s", -120, 100, 20, 1.0 },
  { "gl_crys_m2", "brightvein.crystal_m", -86, 40, 80, 0.9 }, { "gl_crys_s2", "brightvein.crystal_s", 0, -96, 300, 1.0 },
  { "gl_crys_l2", "brightvein.crystal_l", 90, -132, 120, 0.9 }, { "gl_crys_m3", "brightvein.crystal_m", 168, -96, 250, 1.0 },
  { "gl_crys_s3", "brightvein.crystal_s", 168, -180, 40, 1.0 }, { "gl_crys_m4", "brightvein.crystal_m", 62, -246, 200, 0.9 },
  { "gl_crys_s4", "brightvein.crystal_s", -24, -246, 100, 1.0 }, { "gl_crys_m5", "brightvein.crystal_m", 40, 228, 10, 0.8 },
  { "gl_crys_s5", "brightvein.crystal_s", 106, 168, 60, 1.0 }, { "gl_crys_l3", "brightvein.crystal_l", 262, 150, 300, 0.8 },
}
local props, pools, glows = {}, {}, {}
for _, c in ipairs(CRYSTALS) do
  props[#props + 1] = { id = c[1], piece = c[2], x = c[3], y = 0, z = c[4], f = c[5], scale = c[6], solid = false }
  local big = c[2]:find("_l") or c[2]:find("spire")
  pools[#pools + 1] = { id = c[1] .. "_pool", x = c[3], z = c[4], r = big and 58 or 40 }
  glows[#glows + 1] = { c[3], big and 22 or 12, c[4], big and 18 or 11, c = G, a = big and 0.42 or 0.32, pulse = 2.5 + (#glows % 3) }
end
local more = {
  -- the landing: the cage lift's foot, a shoring set, the survey company's sign
  { id = "gl_lift", piece = "jump1.winch", x = 30, y = 0, z = 290, f = 270, scale = 0.6 },
  { id = "gl_shore1", piece = "brightvein.timber_set", x = 0, y = 0, z = 228, f = 0, scale = 1.05, solid = false },
  { id = "gl_lan1", piece = "brightvein.lantern", x = 34, y = 0, z = 262, f = 0 },
  -- the SUNSHAFT CHAMBER: the harvest rig BETTE is chained to, scars where the crystal was cut
  { id = "gl_rig1", piece = "brightvein.rig", x = -190, y = 0, z = 196, f = 0, scale = 0.9 },
  { id = "gl_scar1", piece = "brightvein.scar", x = -150, y = 0, z = 196, f = 40, solid = false },
  { id = "gl_scar2", piece = "brightvein.scar", x = -262, y = 0, z = 120, f = 160, scale = 0.9, solid = false },
  -- the great GALLERY: KORVO's drill crew - a parked rig, carts of cut crystal, scars, a shoring set at each leg's mouth
  { id = "gl_rig2", piece = "brightvein.rig", x = -6, y = 0, z = -168, f = 0, scale = 0.85 },
  { id = "gl_cart1", piece = "brightvein.ore_cart", x = 70, y = 0, z = -92, f = 90, scale = 0.9 },
  { id = "gl_cart2", piece = "brightvein.ore_cart_empty", x = 10, y = 0, z = -96, f = 90, scale = 0.9 },
  { id = "gl_scar3", piece = "brightvein.scar", x = 92, y = 0, z = -158, f = 300, solid = false },
  { id = "gl_scar4", piece = "brightvein.scar", x = -16, y = 0, z = -128, f = 200, scale = 0.8, solid = false },
  { id = "gl_shore2", piece = "brightvein.timber_set", x = -40, y = 0, z = 70, f = 0, scale = 1.0, solid = false },
  { id = "gl_shore3", piece = "brightvein.timber_set", x = 126, y = 0, z = -126, f = 0, scale = 1.0, solid = false },
  { id = "gl_shore4", piece = "brightvein.timber_set", x = 20, y = 0, z = -240, f = 0, scale = 0.95, solid = false },
  { id = "gl_lan2", piece = "brightvein.lantern", x = -82, y = 0, z = -40, f = 0 },
  { id = "gl_lan3", piece = "brightvein.lantern", x = 160, y = 0, z = -40, f = 0 },
  -- the SINGING GROTTO: the slate (the order), the miners' old bench
  { id = "gl_slate", piece = "original3.village_sign", x = 186, y = 0, z = 160, f = 0, scale = 0.6 },
  { id = "gl_lan4", piece = "brightvein.lantern", x = 150, y = 0, z = 160, f = 0 },
  { id = "gl_rocks1", piece = "desert.rock_shards", x = 118, y = 0, z = 186, f = 20, scale = 0.6, solid = false },
}
for _, p in ipairs(more) do props[#props + 1] = p end
for k = 0, 4 do glows[#glows + 1] = { -200, 16 + k * 22, 130, 20 - k * 2, c = { 1.0, 0.9, 0.62 }, a = 0.3 - k * 0.04, pulse = 6 } end
return {
  kind = "room",
  id = "plus:i9_galleries",
  base = "M2_houseA_1F",
  title = "THE BRIGHTVEIN - B2 GLOWING GALLERIES",
  densityClass = "cave",
  -- 1 = off the cage lift from B1 (south); 2 = back through the SEAL from the far gallery (north)
  entries = { { 0, 0, 258, 180 }, { 20, 0, -276, 0 } },
  dark = { radius = 26, flash = 360, pools = pools },
  ground = {
    seatProps = true,
    kind = "cave", x0 = -320, z0 = -320, x1 = 320, z1 = 320,
    wallH = 110,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = DIRT, wall = ROCK, trim = ROCK },
    clear = { 0.012, 0.01, 0.006 },
    light = { amb = { 0.3, 0.26, 0.2 }, inf = { { 0.2, 0.9, 0.4, 0.6, 0.48, 0.3 } },
      pts = { { -236, 50, 170, 1.0, 0.82, 0.42 }, { 90, 40, -132, 1.0, 0.8, 0.4 }, { 262, 40, 150, 1.0, 0.8, 0.4 }, { 0, 40, 260, 1.0, 0.7, 0.4 } } },
    terrain = { surfaces = { rock = ROCK, gravel = DIRT }, cliffs = { surface = "rock" } },
    polish = {
      rock = ROCK,
      faces = { inset = 5, peaks = 24, tint = { 170, 140, 110 } },
      scree = { n = 1.2, r = 6, h = 4 },
      surfaces = { gravel = DIRT },
    },
  },
  fx = { haze = { 0.09, 0.07, 0.03, 0.12 } },
  look = {
    dust = { rate = 9, x0 = -320, z0 = -320, x1 = 320, z1 = 320, h = 50, c = { 1.0, 0.86, 0.5 }, a = 0.36, wind = 0.6 },
    mist = { { -208, 0, -96, y = 2, c = { 0.3, 0.27, 0.2 }, a = 0.16 }, { 276, 0, 52, y = 2, c = { 0.4, 0.34, 0.2 }, a = 0.14 } },
    glows = glows, -- (+ the SUNSHAFT's column below: soft glows stacked from the lens to the crack in the roof)
    pools = { { -200, 130, 46, c = { 1.0, 0.9, 0.62 }, a = 0.4 } },
    grade = { 1.02, 0.96, 0.84, 0.06, vignette = 0.5 },
  },
  zones = { { id = "i9_b2_wild", x = 40, y = 0, z = -120, w = 170, d = 150, h = 40, table = "dex_i9.b2_gallery", rate = 0.06 },
    { id = "i9_b2_wild2", x = -120, y = 0, z = 140, w = 150, d = 90, h = 40, table = "dex_i9.b2_gallery", rate = 0.05 } },
  obstacles = {
    -- THE PRISM ROAD: lens -> M1 (-40,130) -> M2 (-40,-50) -> M3 (120,-50) -> M4 (120,-200) -> the SEAL's socket (20,-200).
    -- The right states: M1 0, M2 0, M3 0, M4 1 (GymMech14.reflect) - each starts on the other.
    { id = "gl_lens", kind = "beam", x = -200, y = 0, z = 130, f = 90, look = "i9.lens_look", piece = "brightvein.sunlens", scale = 0.9 },
    { id = "gl_m1", kind = "mirror", x = -40, y = 0, z = 130, state = 1, look = "i9.prism_look", piece = "brightvein.prism", scale = 0.9 },
    { id = "gl_m2", kind = "mirror", x = -40, y = 0, z = -50, state = 1, look = "i9.prism_look", piece = "brightvein.prism", scale = 0.9 },
    { id = "gl_m3", kind = "mirror", x = 120, y = 0, z = -50, state = 1, look = "i9.prism_look", piece = "brightvein.prism", scale = 0.9 },
    { id = "gl_m4", kind = "mirror", x = 120, y = 0, z = -200, state = 0, look = "i9.prism_look", piece = "brightvein.prism", scale = 0.9 },
    { id = "gl_socket", kind = "receiver", x = 20, y = 0, z = -200, flag = "i9.seal", look = "i9.seal_socket", litLook = "i9.seal_lit",
      piece = { "brightvein.scar", "brightvein.crystal_m" }, toast = "The socket crystal blazes gold - the SEAL grinds aside!" },
    { id = "gl_seal", kind = "gate", x = 18, y = 0, z = -268, w = 90, d = 10, when = SEAL, look = "i9.seal_look", piece = "brightvein.seal", scale = 1.0 },
    -- THE SINGING GROTTO: the four voices (FAINTEST 1 -> LOUDEST 4), set out so the order is not their places
    { id = "gl_chime1", kind = "statue", trial = "i9chime", order = 1, of = 4, x = 236, y = 0, z = 86, f = 270, flag = "i9.chime", look = "i9.chime_look", doneLine = "i9.chime_done", piece = "brightvein.crystal_s" },
    { id = "gl_chime2", kind = "statue", trial = "i9chime", order = 2, of = 4, x = 182, y = 0, z = 82, f = 90, flag = "i9.chime", look = "i9.chime_look", doneLine = "i9.chime_done", piece = "brightvein.crystal_m" },
    { id = "gl_chime3", kind = "statue", trial = "i9chime", order = 3, of = 4, x = 240, y = 0, z = 134, f = 270, flag = "i9.chime", look = "i9.chime_look", doneLine = "i9.chime_done", piece = "brightvein.crystal_l" },
    { id = "gl_chime4", kind = "statue", trial = "i9chime", order = 4, of = 4, x = 196, y = 0, z = 132, f = 90, flag = "i9.chime", look = "i9.chime_look", doneLine = "i9.chime_done", piece = "brightvein.spire" },
    { id = "gl_chime_wall", kind = "gate", x = 254, y = 0, z = 70, w = 84, d = 10, when = CHIME, look = "i9.chime_gate", piece = "brightvein.crystal_l", scale = 0.9 },
    -- ROCK SMASH: the squeeze into the grotto
    { id = "gl_squeeze", kind = "crack", x = 92, y = 0, z = 176, f = 80 },
    { id = "gl_sign", kind = "sign", x = 34, y = 0, z = 200, f = 0, look = "i9.sign_galleries", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "gl_korvo", char = 43, x = 0, y = 0, z = -78, f = 270, trainer = "i9.korvo", sight = 70, name = "i9.korvo_name" },
    { id = "gl_dunn", char = 30, x = 60, y = 0, z = -228, f = 0, trainer = "i9.dunn", sight = 50, name = "i9.dunn_name" }, -- cpmine4: was (74,-168) f 90 - his sight covered PRISM MOUNT 4's press spot and the battle cut into its open prompt (hm.use_mirror never ended: the runner stayed busy, a soft-lock); now on leg 5's north side looking south
    { id = "gl_nim", char = 23, x = 166, y = 0, z = 118, f = 270, trainer = "i9.nim", sight = 60, name = "i9.nim_name" },
    { id = "i9_bette", char = 52, x = -166, y = 0, z = 172, f = 180, talk = "i9.talk_bette", name = "i9.bette_name", when = { flag = "i9.bette", is = false } }, -- cpmine4: chained until freed
    { id = "sq73_bette", char = 52, x = -166, y = 0, z = 172, f = 180, talk = "sq73.talk_bette", name = "sq73.bette_name", when = { flag = "i9.bette" } }, -- cpmine4: freed, she gives SQ73 when talked to
  },
  triggers = {
    { id = "i9_galleries_in", x = 0, y = 0, z = 240, w = 50, d = 16, script = "i9.galleries_in", walkIn = true },
    { id = "i9_prism_note", x = -176, y = 0, z = 100, w = 12, d = 10, script = "i9.prism_note", walkIn = false },
    { id = "i9_chime_tablet", x = 186, y = 0, z = 150, w = 12, d = 10, script = "i9.chime_tablet", walkIn = false },
    { id = "i9_sunshard", x = -200, y = 0, z = 170, w = 16, d = 10, script = "i9.sunshard", walkIn = false }, -- cpmine4: the SUNSHARD for B4's press override
    { id = "i9_sample_b2", x = -236, y = 0, z = 170, w = 12, d = 12, script = "sq72.b2", walkIn = false, when = { flag = "sq72.asked" } }, -- cpmine4: SQ72 sample 1
  },
  props = props,
  finds = {
    { id = "gl_f1", x = -212, z = -100, item = 109, n = 1, hidden = true },    -- STAR PIECE (the west dead end: FLASH)
    { id = "gl_f2", x = 278, z = 46, item = 94, n = 1 },                       -- MOON STONE (the grotto's nook)
    { id = "gl_f3", x = 270, z = 62, item = 109, n = 1 },                      -- STAR PIECE (the grotto's nook)
    { id = "gl_f4", x = 102, z = 222, item = 2, n = 3 },                       -- ULTRA BALL x3 (the landing's nook)
    { id = "gl_f5", x = -254, z = 190, item = 23, n = 2 },                     -- FULL HEAL x2 (the sunshaft chamber)
  },
  doors = {
    { id = "to_haulage", x = 0, y = 0, z = 300, r = 12, to = { room = "plus:i9_haulage", entry = 2 } },
    { id = "to_gallery2", x = 20, y = 0, z = -300, r = 12, to = { room = "plus:i9_gallery2", entry = 1 }, when = SEAL },
  },
}
