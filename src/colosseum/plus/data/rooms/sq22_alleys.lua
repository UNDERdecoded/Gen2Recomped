-- COLOSSEUM+ LEGENDS round 26 room "plus:sq22_alleys": PYRITE'S BACK ALLEYS (side quest SQ22 "Alley Rumble", chapter I3;
-- COLOSSEUM_PLUS.md 3.4 I3 "Areas: Pyrite back alleys" / 4). Through a rock passage in the SCRAP MARKET's north wall
-- (plus:pyrite_market, between the back shack and the tinker's house). A NEW layout (hm/HmGround "canyon", as the market)
-- ASSEMBLED in the ORRE LOOK: Pyrite's packed dirt and canyon rock (M2_out's atlas, by reference), shanty buildings of the
-- Pyrite BUILDING KIT (bk_pyrite) whose walls make the lanes, Pyrite's crates, barrels, pipes and the Under's lanterns.
--   * the YARD in from the passage (south), the long LANE north between two shanties, THE CROSSING (a little square), the
--     west dead-end (a find), THE RUMBLE's BARRICADE across the north lane (TYPE PUZZLE: FIGHTING - the loan MACHOP otherwise),
--     THE RUMBLE COURT (north-east) where KNUCKLES KADE holds court;
--   * the RUMBLE: CRASH, VIX, BRICK, LUGG (sight trainers in the lanes) and KADE (talk); the arrival scene.
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 96 }, tile = 64 }
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 48 }
local PLATE = { room = "M2_out", mat = 7, px = { 2, 418, 124, 92 }, tile = 40 }
return {
  kind = "room",
  outdoors = true,
  densityClass = "outdoor town", -- Pyrite's own streets (the "canyon" ground is the town's look, not wild country: buildright/rules classOf)
  id = "plus:sq22_alleys",
  base = "M1_houseA_1F",
  title = "BACK ALLEYS",
  -- 1 = in from the scrap market's passage (south)
  entries = { { 0, 0, 150, 180 } },
  ground = {
    seatProps = true,
    kind = "canyon", x0 = -150, z0 = -170, x1 = 150, z1 = 190, wallH = 64,
    dress = { floor = DIRT, wall = ROCK, trim = ROCK, plate = PLATE },
    walls = { { -150, 168, -16, 176, 3 }, { 16, 168, 150, 176, 3 }, -- a low rock curb on the camera side (the way out open)
      -- rock shoulders breaking the canyon's box: the yard's corners, the north-west, the court's back corner
      { -150, 128, -128, 168, 10 }, { 128, 128, 150, 168, 10 }, { -150, -170, -112, -160, 40 }, { 136, -170, 150, -126, 40 },
      { -112, -170, -12, -136, 30 } }, -- (the north-west shanty's back yard filled: the court is reached only past the barricade)
    -- the lane's sides are the shanties' own walls: collision blocks under their footprints (not drawn - walls grew rock skins
    -- out past the shanties), so the court is cut off by the barricade, not by a prop
    blocks = { { -121, -138, 15, -46 }, { 88, -54, 150, -6 } },
    polish = {
      edge = { h = 6, s = "wall", cap = "plate", face = "wall", drop = 16, clear = { 0 }, posts = { every = 56, w = 6, h = 13, s = "wall", cap = "plate" }, apron = { s = "floor", tint = { 206, 178, 140 }, hold = 0.55 } },
      patches = {
        { x = 0, z = 120, r = 34, s = "gray" }, { x = 0, z = 10, r = 40, s = "gray" }, { x = 80, z = -120, r = 46, s = "gray", tint = { 170, 160, 150 } },
        { x = -132, z = -100, r = 22, s = "gravel", tint = { 200, 184, 166 } }, { x = 40, z = -50, r = 24, s = "gravel", tint = { 200, 184, 166 } },
      },
      faces = { inset = 4, peaks = 34, tint = { 222, 204, 190 } },
      scree = { n = 2, r = 7, h = 5 },
    },
    terrain = {
      surfaces = {
        gray = { room = "M2_out", mat = 7, px = { 4, 424, 118, 118 }, tile = 40 },
        gravel = { room = "M1_out", mat = 1, px = { 900, 204, 120, 120 }, tile = 20 },
        rock = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 26 },
      },
      paths = { { pts = { { 0, 180 }, { 0, 40 }, { 20, -10 }, { 34, -100 } }, w = 18, s = "gray" } },
      lumps = { { x = -146, z = 150, r = 14, h = 7, s = "rock" }, { x = 146, z = 150, r = 14, h = 7, s = "rock" }, { x = -146, z = -160, r = 14, h = 8, s = "rock" } },
    },
    clear = { 0.62, 0.52, 0.42 },
  },
  look = {
    dust = { rate = 6, x0 = -150, z0 = -170, x1 = 150, z1 = 190, h = 24, c = { 1.0, 0.86, 0.62 }, a = 0.32, wind = 3 },
    glows = {
      { -24, 26, 96, 8, c = { 1.0, 0.72, 0.36 }, a = 0.42, pulse = 4 }, { 24, 26, 60, 8, c = { 1.0, 0.72, 0.36 }, a = 0.42, pulse = 5 },
      { 70, 26, -150, 10, c = { 1.0, 0.5, 0.3 }, a = 0.45, pulse = 6 }, -- the court's oil-drum fire
    },
  },
  buildings = {
    -- the shanties that make the lanes (no doors: their backs face the alleys)
    { id = "sq22_shanty_sw", style = "pyrite", kit = "shell_house", x = -72, z = 92, f = 0, door = false, w = 104, d = 76, fh = 16 }, -- legends27: low lean-to sheds on the camera side (their roofs hid Wes in the crossing)
    { id = "sq22_shanty_se", style = "pyrite", kit = "shell_house", x = 76, z = 96, f = 0, door = false, w = 100, d = 68, fh = 16 },
    { id = "sq22_shanty_nw", style = "pyrite", kit = "shell_warehouse", x = -53, z = -92, f = 0, door = false, w = 140, d = 96 }, -- (an L house left its rock core showing in its notch: a plain block)
    { id = "sq22_shanty_ne", style = "pyrite", kit = "shell_hut", x = 116, z = -30, f = 0, door = false, w = 60, d = 52 },
    { id = "sq22_shack_c", style = "pyrite", kit = "shell_hut", x = -84, z = 6, f = 0, door = false, w = 56, d = 40, fh = 18 }, -- the crossing's shack (the square was bare floor)
    { id = "sq22_tower_c", style = "pyrite", kit = "shell_tower", x = -26, z = -12, f = 0, door = false, w = 36, d = 32 }, -- the crossing's water tower (played: at 50, 4 it stood between the camera and the barricade)
  },
  obstacles = {
    -- THE RUMBLE's BARRICADE across the north lane (TYPE PUZZLE: FIGHTING; the loan MACHOP otherwise)
    { id = "sq22_barricade", kind = "type", thing = "heavy_crate", x = 37, y = 0, z = -46, f = 0, w = 98, d = 20, h = 24, flag = "sq22.barricade",
      look = "sq22.barricade_look", hint = "sq22.barricade_hint", solvedLine = "sq22.barricade_solved", doneLook = "sq22.barricade_done" },
    { id = "sq22_sign", kind = "sign", x = 30, y = 0, z = 150, f = 0, look = "sq22.alley_sign", piece = "original3.village_sign" },
  },
  legendSkins = { { id = "sq22_barricade", piece = "outskirt.crate_weathered_b", scale = 0.5, unsolved = true } },
  npcs = {
    { id = "sq22_crash", char = 7, x = 0, y = 0, z = 70, f = 0, trainer = "sq22.crash", sight = 50, name = "sq22.crash_name" },
    { id = "sq22_vix", char = 27, x = -36, y = 0, z = 20, f = 90, trainer = "sq22.vix", sight = 50, name = "sq22.vix_name" },
    { id = "sq22_brick", char = 108, x = 98, y = 0, z = 12, f = 270, trainer = "sq22.brick", sight = 50, name = "sq22.brick_name" },
    { id = "sq22_lugg", char = 79, x = 30, y = 0, z = -96, f = 0, trainer = "sq22.lugg", sight = 50, name = "sq22.lugg_name" },
    { id = "sq22_kade", char = 21, x = 90, y = 0, z = -136, f = 0, trainer = "sq22.kade", name = "sq22.kade_name" },
  },
  triggers = {
    { id = "sq22_alleys_in", x = 0, y = 0, z = 130, w = 50, d = 16, script = "sq22.alleys_in", walkIn = true },
    { id = "sq22_court_in", x = 50, y = 0, z = -86, w = 50, d = 12, script = "sq22.court_in", walkIn = true },
  },
  finds = { { id = "sq22_find", x = -134, y = 0, z = -150, item = 24, n = 1 } }, -- REVIVE in the west dead-end
  props = {
    -- the yard: crates, barrels, a lantern post, a pipe run along the shanty
    { id = "sq22_crates_y", piece = "pyrite.crate_stack_a", x = -40, y = 0, z = 150, f = 0, scale = 0.8 },
    { id = "sq22_barrels_y", piece = "pyrite.barrel_sheet", x = 44, y = 0, z = 140, f = 270, solid = false },
    { id = "sq22_lamp_y", piece = "lights.barrel_lantern", x = -24, y = 0, z = 96, f = 0, solid = false },
    { id = "sq22_lamp_l", piece = "lights.barrel_lantern", x = 24, y = 0, z = 60, f = 0, solid = false },
    { id = "sq22_pipe_l", piece = "bk_pyrite.pipe", x = -21, y = 0, z = 90, f = 90, kit = { len = 60 }, solid = false },
    -- the lane's clutter (legends26 audit: the lane read as open floor): crate stacks and barrels against the shanty walls, an
    -- awning strung across
    { id = "sq22_lane_c1", piece = "pyrite.crate_stack_a", x = -12, y = 0, z = 112, f = 10, scale = 0.6 },
    { id = "sq22_lane_c2", piece = "pyrite.crates_barrel", x = 18, y = 0, z = 92, f = 350, scale = 0.6 },
    { id = "sq22_lane_c3", piece = "pyrite.barrel", x = -14, y = 0, z = 52, f = 0, scale = 0.7 },
    { id = "sq22_lane_c4", piece = "pyrite.crate_stack_a", x = 18, y = 0, z = 40, f = 200, scale = 0.55 },
    -- the crossing: a stall gone to rust, a cart wheel, junk
    { id = "sq22_stall", piece = "original2.market_stall", x = 110, y = 0, z = 44, f = 270, scale = 0.85 },
    { id = "sq22_crates_c2", piece = "pyrite.crates_barrel", x = -130, y = 0, z = 44, f = 0, scale = 0.7 },
    { id = "sq22_wheel", piece = "outskirt.crate_wheel", x = 132, y = 0, z = 14, f = 30, scale = 0.6 }, -- (at 60, 0 it filled the camera side of the barricade)
    { id = "sq22_drums", piece = "outskirt.drums_green_pair", x = 64, y = 0, z = 2, f = 0, solid = false },
    -- the west dead-end
    { id = "sq22_crates_w", piece = "pyrite.barrel_lying", x = -136, y = 0, z = -158, f = 30, scale = 0.8, solid = false }, -- (crates there closed the dead-end)
    -- the court: the oil-drum fire, KADE's crate throne, scrap, spray paint
    { id = "sq22_fire", piece = "pyrite.barrel", x = 70, y = 0, z = -150, f = 0, scale = 0.9 },
    { id = "sq22_throne", piece = "pyrite.crates_barrel", x = 104, y = 0, z = -154, f = 0, scale = 0.7 },
    { id = "sq22_scrap", piece = "desert.rock_shards", x = 140, y = 0, z = -110, f = 0, solid = false, scale = 0.5 },
    { id = "sq22_tank", piece = "pyrite.water_tank", x = 140, y = 0, z = -150, f = 0, scale = 0.45 },
    { id = "sq22_lamp_c", piece = "lights.barrel_lantern", x = 20, y = 0, z = -150, f = 0, solid = false },
  },
  doors = {
    { id = "to_market", x = 0, y = 0, z = 182, r = 10, to = { room = "plus:pyrite_market", entry = 4 } },
  },
}
