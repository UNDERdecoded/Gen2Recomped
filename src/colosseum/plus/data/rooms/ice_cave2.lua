-- COLOSSEUM+ NORTHERN ICE REGION, round 1 room "plus:ice_cave2": THE DEEP RIME, the glacier's heart under the Rimeglass
-- Cavern (COLOSSEUM_PLUS.md 15.23). A NEW layout (hm/HmGround `cave`) ASSEMBLED in the ORRE LOOK BY REFERENCE (Mt. Battle's
-- cavern rock, legends/LegendLook's cold look), the south side open (16.4a).
-- A long hall with a slick ICE floor in the middle (hm/HmGym11 `ice`: free walkways on both sides - nothing soft-locks), the
-- Snagem VAULT DIGGERS' camp (the key quest: ORRIN, and his cache frozen under a SNOW PILE - FIRE melts it, TypePuzzle
-- `snow_pile`), and at the north wall THE ICE VAULT'S SEAL - LQ11's entrance (COLOSSEUM_PLUS.md 8: Regice, post-credits):
-- it answers only with the RIME KEY (legends/LegendKeys' pattern, row 0x7E3B) after the credits with STRENGTH's badge (2).
local ROCK = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 48 }
local ROCKWALL = { room = "D2_magma_1", mat = 1, px = { 820, 10, 200, 320 }, tile = 56 }
local PLATE = { room = "D2_magma_1", mat = 1, px = { 600, 770, 160, 180 }, tile = 40 }
return {
  kind = "room",
  id = "plus:ice_cave2",
  base = "M1_houseA_1F",
  title = "THE DEEP RIME",
  entries = { { 0, 0, 176, 180 } },
  ground = {
    sculpt = { rise = 0.45 }, -- polish12: the sculpted rock (polish/PolishSculpt) rises gently on the camera side of the nooks
    camCut = { h = 8 }, -- polish11: 8 (was 12): the shape builder's rock rings on the camera side read as low ledges, under the audit's 12 u line; -- polish8 (sweep: inner wall blocks hid Wes from the camera): their north side drawn as a low shelf (polish/PolishEdge.cutWalls; collision unchanged)
    kind = "cave", x0 = -160, z0 = -240, x1 = 160, z1 = 190,
    wallH = 100,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    dress = { floor = ROCK, wall = ROCKWALL, trim = ROCKWALL, plate = PLATE },
    polish = { faces = { inset = 4, peaks = 12, minH = 20, tint = { 170, 186, 214 } }, scree = { n = 4, r = 6, h = 5 },
      -- polish5: no black void past the cut south wall and the wall tops: the cave floor runs on into the dark, the rock tops carried out
      hall = { apron = { depth = 140, s = "floor", tint = { 120, 134, 156 } }, rim = { w = 110, s = "trim", tint = { 96, 108, 128 } } } },
    walls = {
      { -30, -20, -14, -4, 14, rock12 = true }, { 20, 30, 36, 46, 14, rock12 = true }, -- (polish12: drawn sculpted)                  -- two rocks on the slick floor
      { -160, -240, -120, -170, 60 }, { 120, -240, 160, -170, 60 },       -- the seal's flanking buttresses
    },
    plates = { { 60, -200, 140, -120, 0.5 } },
    clear = { 0.02, 0.04, 0.07 },
    light = { amb = { 0.4, 0.5, 0.68 }, inf = { { 0.2, 0.9, 0.3, 0.42, 0.55, 0.78 } },
      pts = { { 0, 30, 0, 0.45, 0.65, 1.0, k = { 1, 0.004, 0.00012 } }, { 0, 30, -200, 0.5, 0.8, 1.0, k = { 1, 0.005, 0.00015 } },
        { 100, 24, -150, 1.0, 0.7, 0.4, k = { 1, 0.008, 0.0003 } } } },
    terrain = {
      surfaces = { rock = ROCK, frost = ROCK },
      cliffs = { surface = "rock" },
      lumps = { { x = -146, z = 170, r = 12, h = 8 }, { x = 146, z = 160, r = 12, h = 9 }, { x = -140, z = -60, r = 14, h = 12 }, { x = 142, z = -20, r = 12, h = 10 } },
    },
  },
  fx = {
    vents = { { -130, 0, -120, dark = true }, { 130, 0, 120, dark = true } },
    haze = { 0.68, 0.8, 1.0, 0.07 },
  },
  look = {
    -- polish12: the slick floor's rocks fitted to their 16 u boxes (r 13 reached 16 u: Wes stood inside the drawn rock)
    rocks = { { -22, -12, 8.5, 19, snow = true }, { 28, 38, 8.5, 19, snow = true }, { -146, 120, 16, 34, lean = 0.2 }, { 146, 110, 14, 30, lean = -0.2 },
      { -150, -200, 22, 64 }, { 150, -200, 22, 62 }, { -150, -10, 10, 18, snow = true }, { 150, 40, 9, 16, snow = true } },
    hideIce = true,
    ice = { { -60, -60, 60, 80, r = 22, soft = 7 } },
    frost = { { 0, 150, 46, 0.55 }, { 0, -170, 60, 0.6 }, { -110, -100, 30, 0.45 }, { 110, -140, 30, 0.45 }, { -120, 60, 26, 0.4 }, { 120, 80, 26, 0.4 } },
    drifts = { { -144, 172, 16, 12, 7 }, { 146, 166, 15, 12, 8 }, { -100, -210, 22, 14, 9 }, { 100, -214, 22, 14, 9 } },
    icicles = { { -160, -241, 160, -241, 80, 30, 16 }, { -120, -170.5, 120, -170.5, 40, 10, 9 } },
    crystals = { { -40, -214, 22, n = 6 }, { 40, -214, 22, n = 6 }, { 0, -226, 30, n = 7 }, { -130, 40, 12 }, { 130, -60, 13 }, { -120, -150, 11, n = 4 } },
    roof = { -160, -240, 160, 190, 100, 44, droop = 20, openSouth = 60 },
    mist = { { 0, -200, 80 }, { -120, 150, 40 }, { 120, 150, 40 } },
    sparkle = 10,
    glows = { { 0, 30, -215, 46, c = { 0.45, 0.75, 1.0 }, a = 0.34, pulse = 0.8 }, { 100, 16, -150, 18, c = { 1.0, 0.7, 0.35 }, a = 0.2, pulse = 1.6 } },
    grade = { 0.48, 0.7, 1.0, 0.08, vignette = 0.75 },
  },
  doors = {
    { id = "cave2_out", x = 0, y = 0, z = 212, r = 10, to = { room = "plus:ice_cave1", entry = 2 } },
  },
  zones = { { id = "cave2_wild", x = 0, y = 0, z = 120, w = 280, d = 80, h = 40, table = "ice.deep", rate = 0.05 } },
  triggers = {
    { id = "vault_seal", x = 0, y = 0, z = -208, w = 110, d = 34, script = "ice.vault_seal" },
  },
  obstacles = {
    { id = "ice2", kind = "ice", x = 0, y = 0, z = 10, w = 120, d = 140 },
    { id = "cache", kind = "type", thing = "snow_pile", x = 100, y = 0, z = -150, f = 0, w = 26, d = 26, h = 18, flag = "ice_key.cache_thawed",
      look = "ice_key.tp_cache" }, -- (always there: obstacles are built on entering the room)
  },
  npcs = {
    -- ORRIN, the Snagem vault digger (the key quest): his battle and lines are his talk script (ice_key.talk_orrin)
    { id = "ice_orrin", char = 41, x = 56, y = 0, z = -112, f = 0, talk = "ice_key.talk_orrin", name = "ice.orrin_name", when = { flag = "ice_key.asked" } },
  },
  props = {
    { id = "c2_blocks_w", piece = "desert.rock_blocks", x = -60, y = 0, z = -228, f = 0 },
    { id = "c2_blocks_e", piece = "desert.rock_blocks", x = 60, y = 0, z = -228, f = 0 },
    { id = "c2_col_w", piece = "original3.ruin_column", x = -100, y = 0, z = -222, f = 0 },
    { id = "c2_col_e", piece = "original3.ruin_column", x = 100, y = 0, z = -222, f = 0 },
    { id = "c2_tent", piece = "original.camp_tent", x = 120, y = 0, z = -120, f = 270 },
    { id = "c2_lamp", piece = "lights.barrel_lantern", x = 80, y = 0, z = -110, f = 0 },
    { id = "c2_crates", piece = "outskirt.crate_weathered_a", x = 132, y = 0, z = -150, f = 20, scale = 0.5 }, -- polishC: half size (the 60 u crate read as a blank box)
  },
  finds = {
    { id = "ice_cave2_f1", x = -140, z = -140, item = 39, n = 1 },                 -- MAX ELIXIR by the west buttress (the disc's row 39)
    { id = "cave2_f2", x = 140, z = 60, item = 71, n = 1, hidden = true },     -- PP MAX in the east ice
  },
}
