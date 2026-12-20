-- COLOSSEUM+ LEGENDS round 8 room "plus:i1_trail": THE PHENAC OUTSKIRTS TRAIL (COLOSSEUM_PLUS.md 9 #3, chapter I1
-- "Dust Trail"). In from the ROCK GATE beside R1 THE LONG ROAD just outside Phenac (quests/i1.lua roadMark). A NEW outdoor
-- layout (hm/HmGround `canyon`) ASSEMBLED IN THE ORRE LOOK BY REFERENCE: Phenac's own desert sand (M1_out) as the floor,
-- walked as wind-built DUNES and hollows (polish/PolishRelief, flat pads where people and puzzles stand), Pyrite's red
-- cliff rock tinted to the sandstone of the outskirts for the canyon's faces (polish/PolishTerrain), the disc's desert rock
-- pieces (arches, hoodoos, ledges, boulders), cacti / bones / dead bushes, Phenac's palms at the trail's foot.
-- The way (south -> north): the trail's foot (Phenac's palms; the first DRAG MARKS) -> a dry WASH with a CIPHER PEON -> the
-- busker's first page -> the RIDGE across the trail with its one cleft choked by a SAND DRIFT (TYPE PUZZLE: FLYING blows
-- it away; the loan PIDGEY otherwise) -> the north flats (a DUNE HIKER, the second drag marks, the second page) -> the
-- dune gap north to DACE's camp (plus:i1_camp). A side pocket east, shut by dry BRAMBLES (TYPE PUZZLE: FIRE; the loan
-- GROWLITHE), holds the busker's third page and a find.
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }          -- Phenac's desert sand
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }       -- Pyrite's cliff rock (tinted)
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }       -- packed dirt (the wash bed)
local ASKED = { flag = "i1.asked" }
return {
  kind = "room",
  id = "plus:i1_trail",
  base = "M1_houseA_1F",
  title = "PHENAC OUTSKIRTS",
  -- 1 = in from Phenac's rock gate (south); 2 = back from DACE's camp (the dune gap, north)
  entries = { { 0, 0, 200, 180 }, { 0, 0, -262, 0 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "canyon", x0 = -220, z0 = -320, x1 = 220, z1 = 330,
    camCut = { h = 12 }, -- legends r10 (POLISH r8 audit: inner walls south of a walk hid Wes): drawn as low shelves (polish/PolishEdge; collision unchanged)
    blocks = { { -220, 244, 220, 330 } },                 -- (behind the camera, not walked)
    walls = {
      -- the RIDGE across the trail at z -40: one cleft (x -18..18), the sand drift in it
      { -220, -52, -18, -28, 40 }, { 18, -52, 220, -28, 40 },
      -- the BRAMBLE POCKET (east): its south and west sides, the bramble gap on the west at z 70..110
      { 110, 110, 220, 122, 34 }, { 110, 0, 122, 70, 34 },
      -- the dune gap to the camp (north): shoulders either side
      { -220, -320, -30, -290, 48 }, { 30, -320, 220, -290, 48 },
    },
    dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = DIRT },
    polish = { edge = { h = 5, s = "wall", cap = "trim", face = "wall", drop = 18, clear = { 0 }, apron = { s = "floor", tint = { 214, 190, 156 }, hold = 0.5 } }, -- legends r10 (the 70 u south wall filled the zoomed-out frame): a low lip, the land falls away (polish/PolishEdge)
      faces = { inset = 1, peaks = 4, tint = { 214, 184, 150 } }, -- legends r10: a thin skin behind the cliff models (the old 5 u skin stood in front of their tops); the low shelves keep it scree = { n = 5, r = 8, h = 6 },
      -- the TRAIL and the dry WASH as soft-edged worn ground (packed dirt, tinted toward the sand), sunk a little
      surfaces = { trail = DIRT },
      trails = {
        { pts = { { 0, 236 }, { -16, 170 }, { -10, 110 }, { 16, 50 }, { 0, -40 }, { -24, -130 }, { -6, -210 }, { 0, -292 } }, w = 20, lift = 1.0, tint = { 214, 190, 156 } },
        { pts = { { -216, 96 }, { -140, 84 }, { -60, 80 }, { 30, 98 }, { 104, 92 } }, w = 26, lift = 1.0, tint = { 200, 174, 140 } },
      },
      -- wind-built DUNES (long crests) and hollows, walked; pads where people, puzzles, the doors and the sign stand
      relief = { seed = 31, noise = { amp = 2.2, scale = 46 }, trails = 1.5,
        mounds = { --[[l11]]{ -193, -260, 31, 37, 11, 16 }, { -193, -180, 33, 34, 10, 10 }, { 181, -260, 25, 31, 11, 11 }, --[[/l11]]{ -150, 176, 46, 22, 14, 20 }, { 156, 196, 40, 20, 12, -15 }, { -176, 30, 36, 30, 16, 10 }, { 70, 20, 30, 16, 7, 30 },
          { -130, -170, 46, 24, 18, -20 }, { 150, -190, 48, 26, 18, 15 }, { 110, -90, 30, 16, 9, -30 }, { -170, -80, 26, 22, 10, 0 },
          { 176, 60, 22, 18, 5, 0 }, { 60, 160, 26, 14, 6, 40 }, { -80, 30, 22, 12, 5, -20 } },
        ridges = { { pts = { { -210, 140 }, { -150, 120 }, { -110, 140 } }, w = 18, h = 8 }, { pts = { { 120, 150 }, { 180, 130 }, { 210, 150 } }, w = 18, h = 8 },
                   { pts = { { -200, -230 }, { -120, -250 }, { -60, -240 } }, w = 22, h = 12 }, { pts = { { 60, -250 }, { 130, -230 }, { 200, -250 } }, w = 22, h = 12 } },
        flat = { { 0, 200, 26 }, { 50, 186, 12 }, { 0, -262, 24 }, { 0, -40, 24 }, { 116, 90, 22 }, { 80, 90, 18 }, { -52, -180, 18 }, { 30, 196, 14 },
          { -120, 120, 14 }, { 60, -120, 14 }, { 180, 50, 16 }, { -60, 150, 16 }, { -60, -110, 16 }, { 200, 30, 12 } },
        shade = { k = 0.3 } } },
    clear = { 0.78, 0.66, 0.5 },
    light = { amb = { 0.62, 0.56, 0.48 }, inf = { { 0.35, 0.85, 0.35, 0.98, 0.9, 0.76 } } },
    terrain = {
      surfaces = { rock = ROCK, sand = SAND, dirt = DIRT },
      cliffs = { surface = "rock" },
      lumps = { { x = -200, z = 210, r = 18, h = 12 }, { x = 200, z = 200, r = 16, h = 10 }, { x = -200, z = -120, r = 16, h = 11 },
                { x = 200, z = -100, r = 18, h = 12 }, { x = -60, z = -260, r = 14, h = 9 } },
    },
  },
  fx = { haze = { 0.96, 0.84, 0.66, 0.06 } },
  look = {
    decals = { -- l11gen: ground wear (legends/LegendLife)
      { -5, 254, 22, 17, 338, kind = "blot", c = { 120, 86, 52 }, a = 0.60 },
      { 106, -196, 25, 16, 56, kind = "blot", c = { 120, 86, 52 }, a = 0.69 },
      { -129, 171, 23, 17, 208, kind = "blot", c = { 120, 86, 52 }, a = 0.66 },
      { -183, -70, 27, 22, 307, kind = "cracks", c = { 120, 86, 52 }, a = 0.20 },
      { 52, -3, 12, 12, 1, kind = "blot", c = { 120, 86, 52 }, a = 0.55 },
      { 60, -141, 21, 16, 255, kind = "blot", c = { 120, 86, 52 }, a = 0.47 },
      { -92, 33, 15, 9, 217, kind = "pebbles", c = { 120, 86, 52 }, a = 0.46 },
      { -77, 185, 20, 18, 192, kind = "blot", c = { 120, 86, 52 }, a = 0.62 },
      { 94, -264, 24, 22, 319, kind = "blot", c = { 120, 86, 52 }, a = 0.63 },
      { -183, 291, 29, 19, 12, kind = "blot", c = { 120, 86, 52 }, a = 0.61 },
      { 193, 22, 24, 17, 169, kind = "cracks", c = { 120, 86, 52 }, a = 0.28 },
      { -175, -106, 19, 15, 328, kind = "blot", c = { 120, 86, 52 }, a = 0.54 },
      { -193, -215, 14, 14, 249, kind = "cracks", c = { 120, 86, 52 }, a = 0.26 },
      { 70, -232, 20, 16, 41, kind = "blot", c = { 120, 86, 52 }, a = 0.68 },
      { 183, -183, 13, 12, 149, kind = "blot", c = { 120, 86, 52 }, a = 0.48 },
      { -74, 65, 27, 17, 307, kind = "cracks", c = { 120, 86, 52 }, a = 0.29 },
      { -148, -237, 27, 19, 225, kind = "blot", c = { 120, 86, 52 }, a = 0.65 },
      { 49, -180, 18, 17, 282, kind = "blot", c = { 120, 86, 52 }, a = 0.56 },
      { -5, -202, 15, 12, 119, kind = "pebbles", c = { 120, 86, 52 }, a = 0.69 },
      { 98, -172, 16, 10, 106, kind = "pebbles", c = { 120, 86, 52 }, a = 0.57 },
      { 167, -293, 14, 11, 210, kind = "pebbles", c = { 120, 86, 52 }, a = 0.45 },
      { -195, -171, 12, 8, 288, kind = "pebbles", c = { 120, 86, 52 }, a = 0.50 },
      { -91, -167, 11, 9, 184, kind = "pebbles", c = { 120, 86, 52 }, a = 0.57 },
      { -135, -223, 18, 11, 346, kind = "cracks", c = { 120, 86, 52 }, a = 0.23 },
      { -67, 187, 13, 8, 72, kind = "pebbles", c = { 120, 86, 52 }, a = 0.47 },
      { 133, 123, 21, 19, 158, kind = "blot", c = { 120, 86, 52 }, a = 0.57 },
      { 187, -115, 25, 18, 70, kind = "blot", c = { 120, 86, 52 }, a = 0.47 },
      { -158, 122, 13, 12, 63, kind = "cracks", c = { 120, 86, 52 }, a = 0.21 },
      { 6, -146, 12, 12, 50, kind = "cracks", c = { 120, 86, 52 }, a = 0.26 },
      { -47, -53, 21, 16, 161, kind = "blot", c = { 120, 86, 52 }, a = 0.51 },
      { -75, 4, 25, 18, 344, kind = "blot", c = { 120, 86, 52 }, a = 0.46 },
      { 172, 99, 12, 12, 239, kind = "blot", c = { 120, 86, 52 }, a = 0.68 },
      { -190, -134, 9, 7, 334, kind = "pebbles", c = { 120, 86, 52 }, a = 0.65 },
      { -90, -22, 10, 9, 157, kind = "pebbles", c = { 120, 86, 52 }, a = 0.49 },
      { -167, 180, 12, 8, 261, kind = "cracks", c = { 120, 86, 52 }, a = 0.25 },
      { -66, 217, 19, 14, 208, kind = "cracks", c = { 120, 86, 52 }, a = 0.24 },
      { -110, 230, 15, 12, 330, kind = "pebbles", c = { 120, 86, 52 }, a = 0.57 },
      { 113, 243, 11, 9, 275, kind = "blot", c = { 120, 86, 52 }, a = 0.60 },
      { -133, -100, 20, 13, 286, kind = "blot", c = { 120, 86, 52 }, a = 0.59 },
      { -28, 127, 12, 8, 125, kind = "pebbles", c = { 120, 86, 52 }, a = 0.48 },
      { 100, -14, 26, 24, 14, kind = "blot", c = { 120, 86, 52 }, a = 0.58 },
      { -192, -132, 8, 8, 277, kind = "pebbles", c = { 120, 86, 52 }, a = 0.60 },
      { 101, 55, 22, 14, 164, kind = "blot", c = { 120, 86, 52 }, a = 0.64 },
      { -70, 12, 21, 15, 144, kind = "cracks", c = { 120, 86, 52 }, a = 0.21 },
      { 177, 196, 11, 11, 73, kind = "pebbles", c = { 120, 86, 52 }, a = 0.50 },
      { -84, 31, 10, 9, 325, kind = "pebbles", c = { 120, 86, 52 }, a = 0.54 },
      { -131, -12, 12, 11, 253, kind = "blot", c = { 120, 86, 52 }, a = 0.52 },
      { 53, 298, 14, 9, 348, kind = "pebbles", c = { 120, 86, 52 }, a = 0.50 },
      { 64, -73, 12, 8, 80, kind = "pebbles", c = { 120, 86, 52 }, a = 0.53 },
      { 50, -69, 12, 8, 242, kind = "blot", c = { 120, 86, 52 }, a = 0.67 },
      { 146, -226, 23, 18, 298, kind = "cracks", c = { 120, 86, 52 }, a = 0.20 },
      { -185, -118, 29, 20, 208, kind = "cracks", c = { 120, 86, 52 }, a = 0.27 },
      { -51, -90, 13, 10, 340, kind = "blot", c = { 120, 86, 52 }, a = 0.59 },
      { -158, -101, 10, 9, 172, kind = "cracks", c = { 120, 86, 52 }, a = 0.21 },
      { -200, -126, 24, 17, 229, kind = "blot", c = { 120, 86, 52 }, a = 0.52 },
      { -100, -5, 28, 20, 328, kind = "cracks", c = { 120, 86, 52 }, a = 0.27 },
      { -104, -71, 24, 21, 44, kind = "blot", c = { 120, 86, 52 }, a = 0.62 },
      { -60, 278, 28, 18, 184, kind = "blot", c = { 120, 86, 52 }, a = 0.65 },
      { -115, -247, 13, 9, 162, kind = "pebbles", c = { 120, 86, 52 }, a = 0.58 },
      { 143, -278, 16, 14, 238, kind = "blot", c = { 120, 86, 52 }, a = 0.48 },
      { -61, 277, 12, 11, 242, kind = "pebbles", c = { 120, 86, 52 }, a = 0.49 },
      { 22, 63, 20, 19, 53, kind = "blot", c = { 120, 86, 52 }, a = 0.67 },
      { 50, -226, 18, 18, 336, kind = "blot", c = { 120, 86, 52 }, a = 0.54 },
      { 135, 147, 13, 10, 96, kind = "blot", c = { 120, 86, 52 }, a = 0.62 },
      { 96, 175, 14, 12, 33, kind = "pebbles", c = { 120, 86, 52 }, a = 0.49 },
      { 104, -252, 13, 13, 353, kind = "pebbles", c = { 120, 86, 52 }, a = 0.49 },
      { -179, -159, 13, 8, 126, kind = "pebbles", c = { 120, 86, 52 }, a = 0.61 },
      { -117, 3, 17, 15, 12, kind = "blot", c = { 120, 86, 52 }, a = 0.59 },
      { -8, 203, 9, 34, 166, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { -13, 140, 9, 30, -174, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { 3, 80, 9, 33, -157, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { 8, 5, 9, 46, 170, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { -12, -85, 9, 47, 165, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { -15, -170, 9, 41, -167, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { -3, -251, 9, 41, -176, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { -178, 90, 12, 38, -99, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { -100, 82, 12, 40, -93, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { -15, 89, 12, 46, -79, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { 67, 95, 12, 37, -95, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 } },
    birds = { { 102, -128, 130, 110, n = 4, speed = 0.3, c = { 52, 40, 36 } }, { 45, 66, 160, 150, n = 2, speed = -0.22, c = { 52, 40, 36 } } }, -- l11gen: a flock overhead
    dust = { rate = 14, x0 = -220, z0 = -320, x1 = 220, z1 = 330, h = 34, c = { 1.0, 0.9, 0.72 }, a = 0.50, wind = 7 }, -- l11gen: motes in the air
    -- dust blowing low over the dunes, the heat's warm grade
    mist = { { 0, 120, 70, c = { 0.92, 0.8, 0.62 }, a = 0.12 }, { -120, -160, 60, c = { 0.92, 0.8, 0.62 }, a = 0.12 }, { 140, -200, 60, c = { 0.92, 0.8, 0.62 }, a = 0.1 } },
    grade = { 1.0, 0.86, 0.66, 0.05, vignette = 0.25 },
  },
  obstacles = {
    -- the SAND DRIFT in the ridge's cleft (TYPE PUZZLE: FLYING; the loan POKeMON otherwise)
    { id = "drift", kind = "type", thing = "sand_drift", x = 0, y = 0, z = -40, f = 0, w = 36, d = 24, h = 20, flag = "i1.drift",
      look = "i1.drift_look", hint = "i1.drift_hint", solvedLine = "i1.drift_solved", doneLook = "i1.drift_done", when = ASKED },
    -- the dry BRAMBLES across the east pocket's mouth (TYPE PUZZLE: FIRE)
    { id = "brambles", kind = "type", thing = "brambles", x = 116, y = 0, z = 90, f = 90, w = 40, d = 12, h = 16, flag = "i1.brambles",
      look = "i1.brambles_look", hint = "i1.brambles_hint", solvedLine = "i1.brambles_solved", doneLook = "i1.brambles_done" },
    { id = "trail_sign", kind = "sign", x = 30, y = 0, z = 196, f = 0, look = "i1.trail_title", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "i1_peon1", char = 30, x = 80, y = 0, z = 90, f = 270, trainer = "i1.peon1", sight = 60, name = "i1.peon_name", when = ASKED },
    { id = "i1_hiker", char = 12, x = -52, y = 0, z = -180, f = 90, trainer = "i1.hiker", sight = 60, name = "i1.hiker_name" },
    -- SQ10 "Dace Again": DACE back at the trail's foot once the chapter is done
    { id = "sq10_dace", char = 30, x = -60, y = 0, z = 150, f = 90, talk = "sq10.talk_dace", name = "i1.dace_name",
      when = { all = { { flag = "i1.done" }, { flag = "sq10.done", is = false } } } },
  },
  triggers = {
    { id = "i1_aid_trail", x = 44, y = 0, z = 186, w = 10, d = 8, script = "i1.first_aid" },        -- the courier's supply crate at the trail's foot
    { id = "i1_trail_in", x = 0, y = 0, z = 186, w = 40, d = 14, script = "i1.trail" },
    -- CORRA's crate: drag marks in the sand (south of the ridge, north of it, at the dune gap)
    { id = "i1_marks1", x = -60, y = 0, z = 150, w = 18, d = 18, script = "i1.marks1", when = ASKED },
    { id = "i1_marks2", x = -60, y = 0, z = -110, w = 18, d = 18, script = "i1.marks2", when = ASKED },
    -- SQ08: the busker's three blown-away pages
    { id = "sq08_p1", x = -120, y = 0, z = 120, w = 10, d = 10, script = "sq08.p1", when = { flag = "sq08.asked" } },
    { id = "sq08_p2", x = 60, y = 0, z = -120, w = 10, d = 10, script = "sq08.p2", when = { flag = "sq08.asked" } },
    { id = "sq08_p3", x = 180, y = 0, z = 50, w = 10, d = 10, script = "sq08.p3", when = { flag = "sq08.asked" } },
  },
  zones = {
    { id = "i1_trail_wild_s", x = -150, y = 0, z = 30, w = 50, d = 60, h = 30, table = "dex_roads.r2_sand", rate = 0.03 },
    { id = "i1_trail_wild_n", x = 140, y = 0, z = -180, w = 60, d = 70, h = 30, table = "dex_roads.r2_sand", rate = 0.03 },
  },
  props = {
    { id = "l11_1", piece = "desert.stone_c", x = -1, y = 0, z = 175, f = 31, scale = 0.79, solid = false }, -- l11gen
    { id = "l11_2", piece = "original3.dry_grass", x = 4, y = 0, z = 166, f = 62, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_3", piece = "desert.stone_a", x = -31, y = 0, z = 162, f = 61, scale = 0.67, solid = false }, -- l11gen
    { id = "l11_4", piece = "desert.stone_b", x = 4, y = 0, z = 147, f = 32, scale = 0.82, solid = false }, -- l11gen
    { id = "l11_5", piece = "original3.dry_grass", x = -31, y = 0, z = 144, f = 326, scale = 1.00, solid = false }, -- l11gen
    { id = "l11_6", piece = "original3.dry_grass", x = -10, y = 0, z = 72, f = 256, scale = 0.70, solid = false }, -- l11gen
    { id = "l11_7", piece = "desert.stone_b", x = -4, y = 0, z = 46, f = 232, scale = 0.63, solid = false }, -- l11gen
    { id = "l11_8", piece = "original3.dry_grass", x = 28, y = 0, z = 13, f = 173, scale = 1.00, solid = false }, -- l11gen
    { id = "l11_9", piece = "original3.dry_grass", x = -9, y = 0, z = -4, f = 104, scale = 0.89, solid = false }, -- l11gen
    { id = "l11_10", piece = "desert.stone_a", x = -27, y = 0, z = -63, f = 212, scale = 0.93, solid = false }, -- l11gen
    { id = "l11_11", piece = "original.desert_shrub", x = -2, y = 0, z = -100, f = 121, scale = 0.89, solid = false }, -- l11gen
    { id = "l11_12", piece = "original3.dry_grass", x = -29, y = 0, z = -93, f = 47, scale = 0.79, solid = false }, -- l11gen
    { id = "l11_13", piece = "desert.stone_b", x = -5, y = 0, z = -129, f = 62, scale = 0.82, solid = false }, -- l11gen
    { id = "l11_14", piece = "original3.dry_grass", x = -36, y = 0, z = -121, f = 186, scale = 0.90, solid = false }, -- l11gen
    { id = "l11_15", piece = "original3.dry_grass", x = -2, y = 0, z = -135, f = 196, scale = 0.82, solid = false }, -- l11gen
    { id = "l11_16", piece = "desert.stone_b", x = -26, y = 0, z = -182, f = 83, scale = 0.61, solid = false }, -- l11gen
    { id = "l11_17", piece = "desert.stone_b", x = 9, y = 0, z = -197, f = 328, scale = 0.76, solid = false }, -- l11gen
    { id = "l11_18", piece = "original.desert_shrub", x = -21, y = 0, z = -204, f = 180, scale = 0.91, solid = false }, -- l11gen
    { id = "l11_19", piece = "original3.dry_grass", x = 11, y = 0, z = -216, f = 86, scale = 0.81, solid = false }, -- l11gen
    { id = "l11_20", piece = "desert.stone_c", x = -19, y = 0, z = -218, f = 201, scale = 0.84, solid = false }, -- l11gen
    { id = "l11_21", piece = "desert.stone_a", x = 10, y = 0, z = -238, f = 274, scale = 0.96, solid = false }, -- l11gen
    { id = "l11_22", piece = "original3.dry_grass", x = -183, y = 0, z = 112, f = 178, scale = 0.79, solid = false }, -- l11gen
    { id = "l11_23", piece = "original.desert_shrub", x = -168, y = 0, z = 67, f = 166, scale = 0.73, solid = false }, -- l11gen
    { id = "l11_24", piece = "desert.stone_c", x = -143, y = 0, z = 108, f = 132, scale = 0.91, solid = false }, -- l11gen
    { id = "l11_25", piece = "original3.dry_grass", x = -134, y = 0, z = 106, f = 334, scale = 0.88, solid = false }, -- l11gen
    { id = "l11_26", piece = "original3.dry_grass", x = -136, y = 0, z = 60, f = 0, scale = 0.94, solid = false }, -- l11gen
    { id = "l11_27", piece = "original3.dry_grass", x = -107, y = 0, z = 104, f = 224, scale = 0.75, solid = false }, -- l11gen
    { id = "l11_28", piece = "desert.stone_b", x = -89, y = 0, z = 60, f = 341, scale = 0.70, solid = false }, -- l11gen
    { id = "l11_29", piece = "desert.stone_c", x = -53, y = 0, z = 104, f = 254, scale = 0.89, solid = false }, -- l11gen
    { id = "l11_30", piece = "desert.stone_b", x = -28, y = 0, z = 109, f = 268, scale = 0.69, solid = false }, -- l11gen
    { id = "l11_31", piece = "desert.stone_a", x = -19, y = 0, z = 66, f = 18, scale = 0.92, solid = false }, -- l11gen
    { id = "l11_32", piece = "original3.dry_grass", x = 79, y = 0, z = 114, f = 248, scale = 0.81, solid = false }, -- l11gen
    { id = "l11_33", piece = "original3.cactus_barrel", x = -170, y = 0, z = -257, f = 347, scale = 0.86, solid = false }, -- l11gen
    { id = "l11_34", piece = "original3.dry_grass", x = -161, y = 0, z = -252, f = 270, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_35", piece = "desert.stone_a", x = -44, y = 0, z = -268, f = 355, scale = 0.69, solid = false }, -- l11gen
    { id = "l11_36", piece = "original3.bones", x = -56, y = 0, z = -268, f = 68, scale = 0.80 }, -- l11gen
    { id = "l11_37", piece = "original3.prickly_pear", x = 59, y = 0, z = -256, f = 154, scale = 0.66, solid = false }, -- l11gen
    { id = "l11_38", piece = "original3.dry_grass", x = 57, y = 0, z = -247, f = 259, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_39", piece = "desert.boulder_b", x = 112, y = 0, z = -273, f = 8, scale = 0.63 }, -- l11gen
    { id = "l11_40", piece = "original3.prickly_pear", x = 101, y = 0, z = -269, f = 134, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_41", piece = "desert.boulder_b", x = 157, y = 0, z = -273, f = 97, scale = 0.89 }, -- l11gen
    { id = "l11_42", piece = "desert.stone_c", x = 151, y = 0, z = -282, f = 282, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_43", piece = "original3.prickly_pear", x = -112, y = 0, z = -226, f = 309, scale = 0.72, solid = false }, -- l11gen
    { id = "l11_44", piece = "original3.prickly_pear", x = -116, y = 0, z = -235, f = 181, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_45", piece = "original3.dry_grass", x = -44, y = 0, z = -229, f = 74, scale = 0.61, solid = false }, -- l11gen
    { id = "l11_46", piece = "desert.rock_trio", x = -148, y = 0, z = -166, f = 275, scale = 0.70 }, -- l11gen
    { id = "l11_47", piece = "original3.dry_grass", x = -119, y = 0, z = -180, f = 102, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_48", piece = "desert.rock_trio", x = 161, y = 0, z = -170, f = 3, scale = 0.83 }, -- l11gen
    { id = "l11_49", piece = "original.desert_shrub", x = 162, y = 0, z = -205, f = 273, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_50", piece = "desert.boulder_j", x = -188, y = 0, z = -90, f = 214, scale = 0.70 }, -- l11gen
    { id = "l11_51", piece = "original.desert_shrub", x = -187, y = 0, z = -101, f = 228, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_52", piece = "desert.boulder_e", x = -124, y = 0, z = -107, f = 222, scale = 0.69 }, -- l11gen
    { id = "l11_53", piece = "original3.cactus_barrel", x = -115, y = 0, z = -112, f = 13, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_54", piece = "desert.rock_cluster", x = 158, y = 0, z = -95, f = 305, scale = 0.77 }, -- l11gen
    { id = "l11_55", piece = "original3.dry_grass", x = 179, y = 0, z = -100, f = 335, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_56", piece = "desert.stone_c", x = -162, y = 0, z = 7, f = 185, scale = 0.62, solid = false }, -- l11gen
    { id = "l11_57", piece = "desert.stone_b", x = -163, y = 0, z = 14, f = 138, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_58", piece = "original3.cactus_barrel", x = -88, y = 0, z = 12, f = 303, scale = 0.71, solid = false }, -- l11gen
    { id = "l11_59", piece = "original3.dry_grass", x = -96, y = 0, z = 18, f = 96, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_60", piece = "original3.bones", x = 69, y = 0, z = 2, f = 37, scale = 0.88 }, -- l11gen
    { id = "l11_61", piece = "original3.dry_grass", x = 64, y = 0, z = 15, f = 152, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_62", piece = "original.desert_shrub", x = -177, y = 0, z = 182, f = 199, scale = 0.73, solid = false }, -- l11gen
    { id = "l11_63", piece = "desert.stone_a", x = -170, y = 0, z = 178, f = 172, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_64", piece = "desert.boulder_e", x = -212, y = 0, z = -24, f = 206, scale = 0.54, solid = false }, -- l11gen
    { id = "l11_65", piece = "desert.rock_cluster", x = -191, y = 0, z = -19, f = 329, scale = 0.52 }, -- l11gen
    { id = "l11_66", piece = "desert.rock_pair_low", x = -191, y = 0, z = -59, f = 29, scale = 0.63 }, -- l11gen
    { id = "l11_67", piece = "desert.rock_pair_low", x = -172, y = 0, z = -22, f = 296, scale = 0.55 }, -- l11gen
    { id = "l11_68", piece = "desert.rock_pair_low", x = -145, y = 0, z = -22, f = 89, scale = 0.58 }, -- l11gen
    { id = "l11_69", piece = "desert.rock_cluster", x = -127, y = 0, z = -19, f = 67, scale = 0.51 }, -- l11gen
    { id = "l11_70", piece = "desert.rock_shards", x = -107, y = 0, z = -22, f = 104, scale = 0.69 }, -- l11gen
    { id = "l11_71", piece = "desert.rock_trio", x = -107, y = 0, z = -65, f = 338, scale = 0.50 }, -- l11gen
    { id = "l11_72", piece = "desert.rock_cluster", x = -86, y = 0, z = -18, f = 208, scale = 0.61 }, -- l11gen
    { id = "l11_73", piece = "desert.rock_trio", x = -66, y = 0, z = -65, f = 300, scale = 0.49 }, -- l11gen
    { id = "l11_74", piece = "desert.rock_pair_low", x = 48, y = 0, z = -59, f = 139, scale = 0.64 }, -- l11gen
    { id = "l11_75", piece = "desert.rock_pair_low", x = 67, y = 0, z = -21, f = 227, scale = 0.67 }, -- l11gen
    { id = "l11_76", piece = "desert.rock_shards", x = 67, y = 0, z = -57, f = 26, scale = 0.56 }, -- l11gen
    { id = "l11_77", piece = "desert.rock_cluster", x = 87, y = 0, z = -20, f = 85, scale = 0.49 }, -- l11gen
    { id = "l11_78", piece = "desert.rock_cluster", x = 87, y = 0, z = -62, f = 15, scale = 0.66 }, -- l11gen
    { id = "l11_79", piece = "desert.rock_pair_low", x = 106, y = 0, z = -22, f = 91, scale = 0.59 }, -- l11gen
    { id = "l11_80", piece = "desert.boulder_e", x = 106, y = 0, z = -56, f = 219, scale = 0.50, solid = false }, -- l11gen
    { id = "l11_81", piece = "desert.rock_pair_low", x = 129, y = 0, z = -59, f = 117, scale = 0.64 }, -- l11gen
    { id = "l11_82", piece = "desert.rock_cluster", x = 159, y = 0, z = -18, f = 223, scale = 0.62 }, -- l11gen
    { id = "l11_83", piece = "desert.rock_cluster", x = 159, y = 0, z = -61, f = 290, scale = 0.54 }, -- l11gen
    { id = "l11_84", piece = "desert.rock_pair_low", x = 186, y = 0, z = -21, f = 105, scale = 0.67 }, -- l11gen
    { id = "l11_85", piece = "desert.boulder_e", x = 186, y = 0, z = -57, f = 221, scale = 0.61, solid = false }, -- l11gen
    { id = "l11_86", piece = "desert.rock_shards", x = 206, y = 0, z = -22, f = 93, scale = 0.61 }, -- l11gen
    { id = "l11_87", piece = "desert.rock_cluster", x = 206, y = 0, z = -62, f = 273, scale = 0.61 }, -- l11gen
    { id = "l11_88", piece = "desert.rock_cluster", x = 119, y = 0, z = 132, f = 9, scale = 0.64 }, -- l11gen
    { id = "l11_89", piece = "desert.boulder_e", x = 144, y = 0, z = 127, f = 95, scale = 0.60, solid = false }, -- l11gen
    { id = "l11_90", piece = "desert.rock_pair_low", x = 129, y = 0, z = 11, f = 35, scale = 0.68 }, -- l11gen
    -- legends r10 (coordinator: straight box cliff walls): CLIFF SEGMENTS + BUTTRESSES (original models, data/models/library_l10.lua)
    -- stand along every wall face the camera sees: the walls read as cliffs with depth, ribs and ledges
    { id = "tw_w0", piece = "legends.mesa_wall", x = -214, y = 0, z = -236, f = 90, scale = 1.08, solid = false },
    { id = "tw_w1", piece = "legends.mesa_wall", x = -214, y = 0, z = -128, f = 91, scale = 1.08, solid = false },
    { id = "tw_w2", piece = "legends.mesa_wall", x = -214, y = 0, z = -20, f = 91, scale = 1.08, solid = false },
    { id = "tw_w3", piece = "legends.mesa_wall", x = -214, y = 0, z = 88, f = 88, scale = 1.08, solid = false },
    { id = "tw_w4", piece = "legends.mesa_wall", x = -214, y = 0, z = 196, f = 87, scale = 1.08, solid = false },
    { id = "tw_s5", piece = "legends.mesa_spur", x = -212, y = 0, z = -184, f = 81, scale = 0.99, solid = false },
    { id = "tw_s6", piece = "legends.mesa_spur", x = -212, y = 0, z = 36, f = 94, scale = 0.93, solid = false },
    { id = "te_w0", piece = "legends.mesa_wall", x = 214, y = 0, z = -236, f = 271, scale = 1.08, solid = false },
    { id = "te_w1", piece = "legends.mesa_wall", x = 214, y = 0, z = -128, f = 268, scale = 1.08, solid = false },
    { id = "te_w2", piece = "legends.mesa_wall", x = 214, y = 0, z = -20, f = 270, scale = 1.08, solid = false },
    { id = "te_w3", piece = "legends.mesa_wall", x = 214, y = 0, z = 88, f = 268, scale = 1.08, solid = false },
    { id = "te_w4", piece = "legends.mesa_wall", x = 214, y = 0, z = 196, f = 272, scale = 1.08, solid = false },
    { id = "te_s5", piece = "legends.mesa_spur", x = 212, y = 0, z = -187, f = 283, scale = 0.83, solid = false },
    { id = "te_s6", piece = "legends.mesa_spur", x = 212, y = 0, z = 36, f = 263, scale = 0.90, solid = false },
    { id = "tn_w0", piece = "legends.mesa_wall", x = -172, y = 0, z = -284, f = 2, scale = 0.95, solid = false },
    { id = "tn_w1", piece = "legends.mesa_wall", x = -78, y = 0, z = -284, f = -3, scale = 0.95, solid = false },
    { id = "tn2_w0", piece = "legends.mesa_wall", x = 78, y = 0, z = -284, f = -3, scale = 0.95, solid = false },
    { id = "tn2_w1", piece = "legends.mesa_wall", x = 172, y = 0, z = -284, f = 2, scale = 0.95, solid = false },
    { id = "t_aid", piece = "legends.trail_box", x = 58, y = 0, z = 186, f = 0, scale = 0.8 },
    -- the trail's foot: Phenac's palms and its first rocks
    { id = "t_palm1", piece = "phenac.palm", x = -110, y = 0, z = 214, f = 0, scale = 0.8 },
    { id = "t_palm2", piece = "original.palm_short", x = 120, y = 0, z = 220, f = 40 },
    { id = "t_palm3", piece = "original.palm_short", x = -170, y = 0, z = 230, f = 90 },
    { id = "t_arch", piece = "desert.rock_arch", x = 180, y = 0, z = 170, f = 270, scale = 0.7 },
    { id = "t_bones", piece = "original3.bones", x = -40, y = 0, z = 60, f = 30, scale = 0.8, solid = false },
    { id = "t_cact1", piece = "original3.cactus_saguaro", x = 150, y = 0, z = 140, f = 0 },
    { id = "t_cact2", piece = "original3.cactus_barrel", x = -150, y = 0, z = 80, f = 0 },
    { id = "t_cact3", piece = "original3.cactus_saguaro", x = -180, y = 0, z = -200, f = 60 },
    { id = "t_cact4", piece = "original3.cactus_barrel", x = 130, y = 0, z = -240, f = 30 },
    { id = "t_bush1", piece = "mt_battle.bush_d", x = 40, y = 0, z = 150, f = 0, solid = false },
    { id = "t_bush2", piece = "mt_battle.bush_e", x = -160, y = 0, z = -60, f = 0, solid = false },
    -- the ridge's faces dressed with desert rock (ledges / clusters at their feet, hoodoos at the ends)
    { id = "t_ridge2", piece = "desert.rock_cluster", x = -40, y = 0, z = -22, f = 30 },
    { id = "t_ridge4", piece = "desert.boulder_j", x = 40, y = 0, z = -20, f = 60, scale = 1.2 },
    -- the east pocket (behind the brambles): a sheltered hollow with an old camp ring
    { id = "t_pocket1", piece = "desert.rock_trio", x = 204, y = 0, z = 96, f = 200 },
    { id = "t_pocket2", piece = "desert.stone_peak_b", x = 140, y = 0, z = 16, f = 0, scale = 1.2, solid = false },
    { id = "t_pocket3", piece = "outskirt.wagon_wheel", x = 160, y = 0, z = 30, f = 70, scale = 0.6, solid = false },
    -- the north flats and the dune gap
    { id = "t_north5", piece = "original3.bones", x = 110, y = 0, z = -130, f = 200, scale = 0.7, solid = false },
    -- Cipher's drops along the way: a dropped crate lid, a drum
    { id = "t_drop1", piece = "pyrite.crate_pair", x = -70, y = 0, z = 132, f = 40, scale = 0.4, solid = false },
    { id = "t_drop2", piece = "outskirt.drum_green", x = 70, y = 0, z = -150, f = 0, scale = 0.7, solid = false },
  },
  doors = {
    { id = "trail_out", x = 0, y = 0, z = 230, r = 12, to = { room = "plus:road_r1", entry = 1 } }, -- back onto R1 by the trail mouth: the entry is set at load (quests/i1.lua roadMark.newEntry)
    { id = "to_camp", x = 0, y = 0, z = -300, r = 12, to = { room = "plus:i1_camp", entry = 1 } },
  },
  finds = {
    { id = "i1_find_pocket", x = 200, z = 30, item = 22, n = 2 },              -- SUPER POTION x2 in the bramble pocket
    { id = "i1_find_bones", x = -40, z = 74, item = 13, n = 3, hidden = true },  -- POTION x3 by the bones (hidden)
  },
}
