-- COLOSSEUM+ KYOGRE round 6 room "plus:saltwind_isles": THE SALTWIND ISLES (COLOSSEUM_PLUS.md 9 #14), chapter E5 SALTWIND
-- "The Net Raiders" (ns "e5"). Out on the Saltwind Sea north-east of the Cove (sea_s1's islet "SALTWIND ISLES": SURF there,
-- land on the beach). An island in the open sea (plus/ocean/OceanShape; the sea all round runs to the horizon -
-- OceanLook.rimCap's sea plane; the water outline is SURFable):
--   * THE BEACH (3): the landing from the sea; NETTER BRISA; the raiders' cut nets drying on poles;
--   * THE HEADLAND (24) up the west cliff path, and THE LIGHTHOUSE KNOLL (48): the old LIGHTHOUSE (its keeper BRAM inside:
--     SQ53; the lamp room's MIRRORS - PUZZLE 1, plus:saltwind_light);
--   * THE REEF PATH (3) east to the camp: in the dark the path is lost among the reef rocks - only the relit lighthouse beam
--     shows it (OceanField lock); RAIDER GULLY (+ Shadow GOREBYSS);
--   * THE RAIDERS' CAMP (6) on the north-east point: tents of stolen nets, crates, the JETTY with the SALVAGE WINCH and its
--     DIVING BELL (PUZZLE 2: the bell's depth from the camp's three notes); BOSUN KELLAN (+ Shadow WAILORD).
-- Pieces by reference / originals; the people are disc characters.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local GRASS = { room = "M3_out", mat = 1, px = { 520, 8, 236, 112 }, tile = 64 } -- kyogre13: the valley meadow grass (the plaza turf crop drew a striped rectangle with dotted lines)
local PAVE = { room = "M1_out", mat = 1, px = { 196, 260, 248, 152 }, tile = 36 }
local LIT = { any = { { flag = "e5.lit" }, { flag = "e5.done" } } } -- cpol3: E5 done = the beam lit (a save holding e5.done without e5.lit - POSTGAME's fixture slot - kept the reef path dark and the camp cut off: the build-right reach 91k -> 66.5k u2)
local BEACH = { { -200, 150 }, { -150, 210 }, { -60, 250 }, { 60, 252 }, { 160, 212 }, { 200, 150 }, { 120, 108 }, { 0, 118 }, { -120, 106 } }
local HEAD = { { -270, 70 }, { -140, 70 }, { -104, 0 }, { -136, -80 }, { -250, -96 }, { -296, -10 } }
local CAMP = { { 140, -10 }, { 262, -26 }, { 296, -130 }, { 230, -196 }, { 120, -172 }, { 100, -84 } }
local SEA = { { -640, -960 }, { 960, -960 }, { 960, 640 }, { -640, 640 } } -- kyogre9: out east / north to take in the WRECK REEF
-- kyogre7: LQ06 "Nets over the Isles" - three OUTER ISLES north across open water (SURF between them; none a circle)
local GANNET = { { -300, -420 }, { -220, -384 }, { -142, -402 }, { -112, -470 }, { -158, -540 }, { -262, -560 }, { -322, -500 } }
local SKERRY = { { 8, -402 }, { 92, -380 }, { 158, -412 }, { 104, -482 }, { 52, -476 }, { -2, -452 } }
local YARD = { { 196, -416 }, { 330, -398 }, { 424, -448 }, { 434, -560 }, { 344, -612 }, { 228, -594 }, { 186, -508 } }
-- kyogre13: each outer isle sits on a SAND SHELF a step above the water (its beach sloping into the sea, not a plate in a
-- rock ring): the isle's outline grown 7-12 u from its middle, h 1.6 (the yard's less: its west point nears the Skerry's boom)
local function grow(pts, d)
  local cx, cz = 0, 0
  for _, q in ipairs(pts) do cx, cz = cx + q[1] / #pts, cz + q[2] / #pts end
  local out = {}
  for i, q in ipairs(pts) do local dx, dz = q[1] - cx, q[2] - cz; local l = math.max(1, math.sqrt(dx * dx + dz * dz)); out[i] = { math.floor(q[1] + dx / l * d), math.floor(q[2] + dz / l * d) } end
  return out
end
local G_SHELF, S_SHELF, Y_SHELF = grow(GANNET, 12), grow(SKERRY, 8), grow(YARD, 7)
-- kyogre15: THE SEA EXPANSION (quests/sea15.lua "Charted Waters") - three new waters round the isles, each with a purpose:
--   * SMUGGLER'S COVE (south-west): a horseshoe of cliff round a hidden lagoon and a sand beach (a smuggler's sea chest),
--     its mouth screened by two sea stacks;
--   * BARNACLE BAR (south-east): a low reef where a skiff lies half sunk - its hold silted (TYPE PUZZLE WATER `basin`);
--   * GULL STACK (north): a sea stack on a landing shelf - the old salt MARLOW keeps it (a sight trainer).
local function oct(cx, cz, r) local t = {}; for i = 0, 7 do local a = (i + 0.5) / 8 * 2 * math.pi; t[#t + 1] = { math.floor(cx + math.cos(a) * r), math.floor(cz + math.sin(a) * r) } end; return t end
-- kyogre16 (coordinator, by eye on r15: "extruded sand blobs, layer-cake sides, cylinders for stacks"): the cliffs now ROCK
-- tiers (shape.ledge.byTier: wet dark rock at the water, strata, a paler weathered lip, turf crowns), their outlines ragged
-- (more points, headlands and notches); the sea stacks and the arch are rock models standing in the water (models/
-- library_k16: weathered, nests, gulls, guano), GULL STACK a climbable stack - a landing shelf, rock steps up to MARLOW's
-- ledge with rope railings, the stack itself behind him
local C_WEST = { { -606, 302 }, { -578, 288 }, { -552, 300 }, { -546, 336 }, { -538, 372 }, { -546, 404 }, { -538, 440 }, { -552, 472 }, { -560, 500 }, { -584, 508 }, { -598, 482 }, { -612, 446 }, { -604, 410 }, { -614, 372 }, { -606, 336 } }
local C_NORTH = { { -606, 302 }, { -566, 284 }, { -520, 292 }, { -478, 280 }, { -436, 290 }, { -398, 282 }, { -374, 302 }, { -370, 330 }, { -404, 340 }, { -440, 334 }, { -480, 340 }, { -520, 336 }, { -548, 344 } }
local C_EAST = { { -424, 332 }, { -396, 326 }, { -372, 334 }, { -360, 364 }, { -366, 396 }, { -358, 424 }, { -380, 448 }, { -402, 458 }, { -420, 444 }, { -426, 414 }, { -434, 384 } }
local C_BEACH = { { -542, 344 }, { -500, 340 }, { -460, 342 }, { -430, 338 }, { -432, 392 }, { -446, 404 }, { -480, 414 }, { -514, 410 }, { -538, 404 } } -- kyogre16: deeper (the den filled the old strip; played: Wes boxed in)
local BAR = { { 600, 300 }, { 640, 290 }, { 680, 286 }, { 706, 300 }, { 722, 320 }, { 714, 344 }, { 702, 362 }, { 666, 366 }, { 630, 368 }, { 606, 356 }, { 594, 338 } }
local G_SHELF2 = { { 82, -760 }, { 104, -732 }, { 150, -724 }, { 190, -740 }, { 206, -780 }, { 200, -822 }, { 190, -846 }, { 150, -858 }, { 104, -850 }, { 78, -816 } }
local G_LEDGE = { { 86, -822 }, { 122, -818 }, { 162, -818 }, { 188, -822 }, { 196, -852 }, { 190, -886 }, { 156, -906 }, { 112, -902 }, { 84, -876 }, { 80, -846 } }
-- (the water's holes: one outline per islet - the lake shader's edge budget, OceanLook edges[192])
local COVE_HOLE = { { -584, 508 }, { -612, 446 }, { -614, 372 }, { -606, 302 }, { -566, 284 }, { -478, 280 }, { -398, 282 }, { -374, 302 }, { -360, 364 },
  { -358, 424 }, { -380, 448 }, { -402, 458 }, { -420, 444 }, { -426, 414 }, { -432, 396 }, { -446, 404 }, { -480, 414 }, { -514, 410 }, { -538, 404 },
  { -538, 440 }, { -552, 472 }, { -560, 500 } }
local STACK_HOLE = { { 82, -760 }, { 104, -732 }, { 150, -724 }, { 190, -740 }, { 206, -780 }, { 200, -822 }, { 196, -852 }, { 190, -886 }, { 156, -906 },
  { 112, -902 }, { 84, -876 }, { 78, -816 } }
-- kyogre16: the cove's water reaches in under its cliffs (by eye r16: the hole's outline lay outside the smoothed rock, a
-- ring of bare sand floor between the water and the cliff's foot) - the outline inset 13 u (the stack's 8) along each corner's bisector
local function inset(pts, d, keep)
  local n, area = #pts, 0
  for i = 1, n do local a, b = pts[i], pts[i % n + 1]; area = area + a[1] * b[2] - b[1] * a[2] end
  local s = area > 0 and 1 or -1
  local out = {}
  for i = 1, n do
    local p, a, b = pts[i], pts[(i - 2) % n + 1], pts[i % n + 1]
    local function nrm(q, r) local dx, dz = r[1] - q[1], r[2] - q[2]; local l = math.max(1e-6, math.sqrt(dx * dx + dz * dz)); return -dz / l * s, dx / l * s end
    local n1x, n1z = nrm(a, p); local n2x, n2z = nrm(p, b)
    local mx, mz = n1x + n2x, n1z + n2z
    local ml = math.max(0.3, math.sqrt(mx * mx + mz * mz))
    local dd = (keep and keep[i]) and 0 or d -- (the beach's own sand edge stays: the water laps up to it, not over it)
    out[i] = { math.floor(p[1] + mx / ml * dd + 0.5), math.floor(p[2] + mz / ml * dd + 0.5) }
  end
  return out
end
local HOLES15 = { inset(COVE_HOLE, 13, { [15] = true, [16] = true, [17] = true, [18] = true, [19] = true }), BAR, inset(STACK_HOLE, 8) }
local HOLES = { BEACH, HEAD, CAMP, G_SHELF, S_SHELF, Y_SHELF, -- kyogre13: the outer isles' shelves are land (was GANNET, SKERRY, YARD)
  -- the cliff path's foot (cpol3: the hole narrowed to the stair's own width north of the beach - the 8-12 u strips either
  -- side of it were dry SEABED at y 0, a dark pit beside the stair that the audit's reach walked into)
  { { -184, 156 }, { -116, 156 }, { -116, 108 }, { -127, 108 }, { -127, 56 }, { -177, 56 }, { -177, 108 }, { -184, 108 } },
  { { -218, -110 }, { -166, -110 }, { -166, -64 }, { -218, -64 } },    -- the knoll's stair
  { { -262, -100 }, { -118, -100 }, { -118, -214 }, { -262, -214 } },   -- the knoll
  { { 158, 196 }, { 246, 96 }, { 244, -34 }, { 200, -34 }, { 214, 96 }, { 140, 170 } }, -- the reef path
  { { 186, -180 }, { 214, -180 }, { 214, -272 }, { 186, -272 } },       -- the jetty
}
for _, h in ipairs(HOLES15) do HOLES[#HOLES + 1] = h end -- kyogre15
return {
  kind = "room",
  id = "plus:saltwind_isles",
  base = "M1_houseA_1F",
  title = "SALTWIND ISLES",
  outdoors = true,
  -- 1 = landed from the sea (the beach); 2 = out of the lighthouse (its door.back); 3 = (spare) the jetty
  entries = { { 0, 3, 200, 180 }, { -190, 48, -120, 0 }, { 200, 6, -190, 0 }, { -200, 4, -420, 180 }, { 50, 4, -420, 180 }, { 236, 5, -430, 180 }, { 600, 0, -560, 270 }, { -470, 0, -570, 180 } }, -- kyogre7: 4-6 the outer isles' landings (LQ06); kyogre8: 7 back from the WRECK REEF (surfing); kyogre9: 8 back from the WHIRL SHOALS (surfing)
  ground = {
    kind = "canyon", seatProps = true, --[[ kyogre9: the LEGENDS fix (LegendGround seats floor props on terrain relief; these flat tiers keep explicit y) ]] x0 = -640, z0 = -960, x1 = 960, z1 = 640,
    wallH = -2,
    dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = PAVE },
    polish = { faces = false, fit = true, surfaces = { grass = GRASS, sand = SAND },
      patches = { { x = -200, z = -10, r = 60, s = "grass", y = 24 }, { x = -190, z = -150, r = 50, s = "grass", y = 48 }, { x = 200, z = -100, r = 50, s = "grass", y = 6 },
        -- kyogre15: the new islets' beaches and reef in sand (kyogre16: the cliff tops are the rock tiers' turf crowns)
        { x = -484, z = 362, r = 50, s = "sand", y = 3 }, { x = 656, z = 328, r = 66, s = "sand", y = 3 }, { x = 140, z = -780, r = 66, s = "sand", y = 3.5 } } },
  },
  ocean = {
    shape = {
      cell = 8, fill = 2, openEdge = true, simplify = 6, smoothTops = true, -- kyogre9: organic shores (the tiers' tops drawn as smoothed outlines, not stepped slabs)
      -- kyogre9: the sea to the horizon all round (no rock ring at the square's edge: the wreck on the outer reef shows)
      areas = {
        { "poly", h = 0, pts = SEA },
        { "poly", h = 3, pts = BEACH }, { "disc", -150, 128, 30, h = 3 },
        { "poly", h = 24, pts = HEAD },
        { "disc", -190, -150, 62, h = 48 }, { "disc", -230, -180, 36, h = 48 },
        { "poly", h = 6, pts = CAMP },
        { "path", h = 3, w = 28, pts = { { 160, 176 }, { 228, 96 }, { 222, -6 } } },     -- THE REEF PATH
        { "path", h = 6, w = 26, pts = { { 200, -170 }, { 200, -266 } } },             -- the jetty
        -- kyogre7: the outer isles (LQ06)
        { "poly", h = 1.6, pts = G_SHELF }, { "poly", h = 1.6, pts = S_SHELF }, { "poly", h = 1.6, pts = Y_SHELF }, -- kyogre13: the sand shelves
        { "poly", h = 4, pts = GANNET }, { "poly", h = 4, pts = SKERRY } --[[ kyogre8: h 6 -> 4, played: the SURF landing is one step (HmGround.STEP 5) ]], { "poly", h = 5, pts = YARD },
        -- kyogre13: varied heights - a dune on GANNET ISLE, a rock knob on THE SKERRY, a gravel rise at the yard's south-west
        { "disc", -186, -500, 30, h = 7 }, { "disc", 26, -440, 18, h = 7 }, { "disc", 258, -578, 18, h = 8 },
        -- kyogre15: SMUGGLER'S COVE (cliff arms 24, the beach 3), BARNACLE BAR (a reef at 3), GULL STACK (kyogre16: its landing
        -- shelf 4, MARLOW's ledge 24 up the rock steps; the stacks and the arch are models in the water)
        { "poly", h = 24, pts = C_WEST }, { "poly", h = 24, pts = C_NORTH }, { "poly", h = 24, pts = C_EAST }, { "poly", h = 3, pts = C_BEACH },
        { "poly", h = 3, pts = BAR }, { "disc", 648, 344, 14, h = 5 }, -- cpol2: a low dune on the bar (not one flat sand plate)
        { "poly", h = 3.5, pts = G_SHELF2 } --[[ (3.5: the outer isles are the h 4 / 5 polys - tests kyogre7 / kyogre12) ]], { "poly", h = 24, pts = G_LEDGE },
      },
      ramps = {
        { -176, 64, -128, 112, 24, 3, axis = "z", draw = false },     -- the cliff path: the beach -> the headland (cpol4: dressed by cpol4.cliff_stair, not box steps)
        { -214, -104, -170, -72, 48, 24, axis = "z", draw = false },  -- the headland -> the lighthouse knoll (cpol4: cpol4.knoll_stair on the snapped ramp -208..-176)
        { 206, -18, 240, 10, 6, 3, axis = "z" },        -- the reef path -> the camp
        { 164, -820, 188, -772, 24, 3.5, axis = "z" },    -- kyogre16: GULL STACK's rock steps, the shelf -> MARLOW's ledge
      },
      face = { h = 60, over = 0, open = true, back = 20, amp = 10, scale = 40, low = 10, lowCrown = 20, tile = 50, tex = ROCK, crownTex = GRASS,
        tint = { 214, 204, 190 }, topDark = 0.1, seed = 71, strata = { period = 18, amp = 0.8, seam = 0.4, wave = 4 } },
      ledge = { amp = 3, tex = SAND, tint = { 226, 214, 186 }, -- kyogre13: low steps read as sloping sand (the rock ledge drew a thin brown ring round every isle)
        -- kyogre16: a tier 20 u or more is a CLIFF (ocean/OceanRock.tierLook): rock, ragged, banded, wet and dark at the water,
        -- paler at the weathered lip, a turf crown (the headland, the knoll, the cove's arms, MARLOW's ledge)
        byTier = { { min = 20, tex = ROCK, crown = GRASS, amp = 9, scale = 16, tint = { 168, 160, 152 },
          strata = { period = 6, amp = 0.9, seam = 0.55, wave = 2.5, warm = { 1.08, 1.0, 0.9 }, cool = { 0.86, 0.9, 0.96 } },
          wet = { h = 7, k = 0.42, top = 5, topK = 1.2 } } } },
    },
    lake = { water = { "isles_sea" }, y = 0.8, minY = 0.4 },
    -- kyogre10: THE STORM over the Whirl Shoals on the north-west horizon while LQ08 runs (OceanLook farStorm: a dark cloud
    -- wall, rain curtains, lightning walking along its foot)
    farStorm = { squall = true, seaY = 0.8, --[[ kyogre14: a translucent squall (OceanLook.squallVerts), not the opaque wall that read as a black slab ]] x = -620, z = -1180, r = 380, --[[ kyogre13: tried nearer (-600, -1000, r 320): the default camera at the shoals' mouth sat inside the cloud wall - kept here ]] h = 280, every = 4.5, when = { all = { { any = { { flag = "lq08.asked" }, { flag = "lq08k.asked" } } }, { flag = "lq08.done", is = false } } } }, -- kyogre12: also while OSSIE's key quest runs (she shows Wes the storm)
    -- kyogre9: THE WRECK REEF's ship seen across the open sea (draw only - ocean/OceanHull; the same ship as plus:wreck_deck,
    -- moved out past the yard: `at`); its door is the SURF spot off its port side
    hull = {
      at = { 770, -640 },
      walk = { inset = 8, rise = 99, hole = "isles_sea" }, -- (its footprint out of reach: no SURFing through the hull)
      ship = { 0, -300, 250, 110, { n = 22, bow = 0.42, teeth = 7, bite = 22 } },
      list = { -110, 32, 110, 2 }, off = 1.6, keel = -10, plank = 9, seam = 56,
      rails = { gaps = { { 30, 150, side = 1 }, { -240, -175, side = -1 } } },
      mast = { -10, 20, 46, fall = { 150, -1, -40 }, stays = { { -100, -40 }, { -98, 90 }, { -60, 200 } } },
      crates = { { -70, 60, 16, 16, 14, 10, stack = true }, { -52, 92, 14, 14, 12, -15 }, { 60, -60, 18, 14, 12, 30 }, { 40, 140, 16, 16, 12, 5, stack = true } },
      hatches = { { 0, -205, 28, 20, lid = true }, { -30, 165, 24, 18 } },
      stern = { z = 250, teeth = 14 },
      wash = { side = 1, w = 18, below = 7 },
    },
    -- kyogre7: LATIAS caught in the poachers' net (OceanField captives: the disc's battle model by reference) until the net drops
    captives = { { id = "latias", species = 407, x = 318, y = 5, z = -512, f = 200, mh = 34, when = { all = { { flag = "lq06.seen_net" }, { flag = "lq06.net_down", is = false } } } } },
    -- the sea to the horizon (OceanLook.rimCap's sea plane; the cap itself flat at the water over the room's edge)
    rimCap = { h = 0.6, rise = 0, crest = 10, top = 0.6, hold = 0, out = 10, foot = 0.6, ellipse = 1.0, step = 32, smooth = 0, sea = { y = 0.2, r = 7000, c = { 0.09, 0.25, 0.38 } }, tint = { 0.1, 0.27, 0.4 } }, -- kyogre9: the far sea in the lake's own deep blue (the open edge)
    -- THE REEF PATH in the dark: only the relit beam shows it
    locks = { { id = "reef_dark", x0 = 166, z0 = 120, x1 = 236, z1 = 164, open = LIT, line = "e5.reef_dark" },
      -- kyogre12: the sea line's KEYS (COLOSSEUM_PLUS.md 8 keys; plus/legends/LegendKeys `{ room, ocean = id }` ANDs each
      -- legendary's HAVE into `open` - with no key system loaded they stand open, never a soft-lock): the raiders' BOOMS round
      -- the three outer isles (LQ06, the BOOM KEY - quests/lq06k.lua draws the floats), the wreck's sheer side at its boarding
      -- spot (LQ07, the GRAPNEL), the storm's wall at the shoals' mouth (LQ08, the STORM GLASS)
      { id = "lq06k_boom_g", x0 = -345, z0 = -585, x1 = -90, z1 = -362, line = "lq06k.boom_line" },
      { id = "lq06k_boom_s", x0 = -25, z0 = -505, x1 = 180, z1 = -358, line = "lq06k.boom_line" },
      { id = "lq06k_boom_y", x0 = 165, z0 = -635, x1 = 458, z1 = -375, line = "lq06k.boom_line" },
      { id = "lq07k_hull", x0 = 604, z0 = -604, x1 = 676, z1 = -516, line = "lq07k.hull_line" },   -- (entry 7, back from the wreck, stays outside)
      { id = "lq08k_wall", x0 = -514, z0 = -658, x1 = -426, z1 = -580, line = "lq08k.wall_line" }, -- (entry 8, back from the shoals, stays outside)
    },
    falls = {},
    glows = {
      { -190, 130, -165, 18, c = { 1.0, 0.92, 0.6 }, pulse = 0.6, when = LIT },
      { 228, 8, 96, 8, c = { 1.0, 0.9, 0.6 }, when = LIT }, { 214, 8, 40, 8, c = { 1.0, 0.9, 0.6 }, when = LIT }, { 196, 8, 150, 8, c = { 1.0, 0.9, 0.6 }, when = LIT },
      { 200, 14, -250, 7, c = { 0.5, 0.9, 1.0 } },
    },
    boulders = { { -260, 140, 16, 10 }, { 260, 60, 14, 9 }, { -60, 270, 12, 7 }, { 250, 120, 12, 8, y = 0 }, { 190, 60, 10, 7, y = 0 }, { 170, 120, 9, 6, y = 0 },
      { -300, -150, 18, 12 }, { 300, -200, 16, 10 },
      -- kyogre16: boulders at the cliffs' feet (the cove's arms, the stack's ledge), half in the water
      { -616, 330, 12, 9, y = 0 }, { -620, 420, 14, 10, y = 0 }, { -566, 512, 11, 8, y = 0 }, { -352, 350, 12, 9, y = 0 }, { -352, 410, 10, 7, y = 0 },
      { -404, 470, 12, 8, y = 0 }, { -440, 276, 12, 9, y = 0 }, { -520, 276, 13, 9, y = 0 }, { 206, -866, 12, 9, y = 0 }, { 120, -914, 14, 10, y = 0 },
      { 74, -880, 11, 8, y = 0 } },
    -- kyogre16: KELP in the cove's lagoon, round the bar and the stack (OceanLook.kelpVerts: fronds swaying on the swell)
    kelp = { { x = -500, z = 440, n = 5 }, { x = -456, z = 478, n = 4 }, { x = -610, z = 560, n = 5 }, { x = 606, z = 396, n = 5 }, { x = 712, z = 392, n = 4 },
      { x = 560, z = 300, n = 4 }, { x = 70, z = -760, n = 5 }, { x = 222, z = -780, n = 4 }, { x = -380, z = 520, n = 4 } },
    -- kyogre16: SHOALS - the clear turquoise water over BARNACLE BAR's reef and the cove's lagoon (OceanLook's lake shader)
    shoals = { { 655, 330, 150 }, { -484, 440, 70 } },
  },
  -- kyogre16: gulls wheeling over the new islets (legends/LegendLife flocks)
  look = { cam = { dist = 270, pitch = 0.86 },
    birds = { { -500, 520, 80, 46, n = 4, speed = 0.6, s = 4, c = { 240, 240, 234 } }, { 150, -880, 120, 40, n = 5, speed = 0.5, s = 4, c = { 240, 240, 234 } },
      { 660, 330, 64, 56, n = 3, speed = 0.7, s = 4, c = { 240, 240, 234 } } } },
  obstacles = {
    { id = "isles_sea", kind = "water", x = 160, y = 0, z = -160, r = 1130, poly = SEA, holes = HOLES, wild = "dex_roads.sea1_surf", rate = 0.03,
      -- kyogre15: the new waters' own wild tables (plus/hm/HmSurf.wildAt; encounters/isles15.lua)
      wildAt = { { -484, 450, 150, "isles15.cove_surf", 0.05 }, { 660, 340, 160, "isles15.reef_surf", 0.05 }, { 150, -800, 170, "isles15.stack_surf", 0.05 } } },
    { id = "e5_note_a", kind = "sign", x = 150, y = 6, z = -40, f = 180, look = "e5.note_a", piece = "signage.chalkboard" },
    { id = "e5_note_b", kind = "sign", x = 250, y = 6, z = -96, --[[ kyogre12: out of the crate pair's collider (scan PROP) ]] f = 270, look = "e5.note_b", piece = "desert.stone_a" },
    { id = "e5_note_c", kind = "sign", x = 160, y = 6, z = -150, f = 90, look = "e5.note_c", piece = "original2.fish_crates" },
  },
  buildings = {
    { id = "isles_light", style = "coast", kit = "shell_tower", w = 44, d = 44, floors = 4, x = -190, y = 48, z = -170, f = 0,
      door = { at = 0, to = { room = "plus:saltwind_light", entry = 1 }, back = 2 } },
  },
  npcs = {
    { id = "e5_brisa", char = 49, x = 60, y = 3, z = 150, f = 200, trainer = "e5.brisa", sight = 70, name = "e5.brisa_name" },
    { id = "e5_gully", char = 27, x = 230, y = 3, z = 60, f = 0, trainer = "e5.gully", sight = 60, name = "e5.gully_name" },
    { id = "e5_kellan", char = 29, x = 200, y = 6, z = -200, f = 0, talk = "e5.talk_kellan", name = "e5.kellan_name", when = { flag = "e5.kellan_gone", is = false } },
    -- kyogre7: LQ06 - HASK's crew on each outer isle, HASK at the netting yard
    { id = "lq06_dorry", char = 43, x = -210, y = 4, z = -440, f = 0, trainer = "lq06.dorry", sight = 70, name = "lq06.dorry_name", when = { flag = "lq06.asked" } },
    { id = "lq06_prue", char = 49, x = 66, y = 4, z = -430, f = 0, trainer = "lq06.prue", sight = 60, name = "lq06.prue_name", when = { flag = "lq06.asked" } },
    { id = "lq06_cole", char = 27, x = 250, y = 5, z = -450, f = 340, trainer = "lq06.cole", sight = 75, name = "lq06.cole_name", when = { flag = "lq06.asked" } }, -- kyogre8: faces the YARD's landing (played: his 22-degree cone missed Wes coming ashore)
    { id = "lq06_hask", char = 29, x = 380, y = 5, z = -470, f = 270, talk = "lq06.talk_hask", name = "lq06.hask_name", when = { all = { { flag = "lq06.asked" }, { flag = "lq06.hask_gone", is = false } } } },
  },
  triggers = {
    { id = "e5_landed", x = 0, y = 3, z = 196, w = 80, d = 16, h = 30, script = "e5.arrive_isles", when = { flag = "e5.isles", is = false } },
    { id = "e5_camp", x = 214, y = 6, z = -40, w = 40, d = 14, h = 30, script = "e5.arrive_camp", when = { flag = "e5.camp", is = false } },
    { id = "e5_winch", x = 200, y = 6, z = -236, w = 20, d = 14, h = 30, script = "e5.winch", when = { flag = "e5.done", is = false } }, -- kyogre12: spent once E5 is done (its A no longer takes the jetty's end from lq06k's GRISK)
    -- kyogre7: LQ06 - the isles' arrivals, the NET PULLEYS (the yard's puzzle: three levers, each heaves its own corner and
    -- slackens the next one round)
    { id = "lq06_gannet", x = -205, y = 4, z = -428, w = 64, d = 30, h = 30, script = "lq06.gannet", when = { all = { { flag = "lq06.asked" }, { flag = "lq06.gannet", is = false } } } },
    { id = "lq06_skerry", x = 55, y = 4, z = -426, w = 50, d = 30, h = 30, script = "lq06.skerry", when = { all = { { flag = "lq06.asked" }, { flag = "lq06.skerry", is = false } } } },
    { id = "lq06_yard", x = 230, y = 5, z = -440, w = 40, d = 16, h = 30, script = "lq06.yard", when = { all = { { flag = "lq06.asked" }, { flag = "lq06.seen_net", is = false } } } },
    { id = "lq08_storm", x = -440, y = 0, z = -560, w = 90, d = 50, h = 30, script = "lq08.storm", walkIn = true, --[[ kyogre11: a contact scene (touchtext1) ]] when = { all = { { flag = "e5.done" }, { flag = "hm.badge_7" }, { flag = "lq08.asked", is = false } } } }, -- kyogre9: LQ08 - the storm seen out past GANNET ISLE
    { id = "lq07_call", x = 360, y = 5, z = -555, w = 36, d = 30, h = 30, script = "lq07.call", walkIn = true, --[[ kyogre11: a contact scene (touchtext1) ]] when = { all = { { flag = "lq06.done" }, { flag = "lq07.asked", is = false } } } }, -- kyogre8: LQ07 - LATIAS calls across the reef
    { id = "lq06_lever1", x = 262, y = 5, z = -488, w = 16, d = 14, h = 30, script = "lq06.lever1", when = { flag = "lq06.asked" } },
    { id = "lq06_lever2", x = 380, y = 5, z = -510, w = 16, d = 14, h = 30, script = "lq06.lever2", when = { flag = "lq06.asked" } },
    { id = "lq06_lever3", x = 312, y = 5, z = -572, w = 16, d = 14, h = 30, script = "lq06.lever3", when = { flag = "lq06.asked" } },
  },
  props = {
    { id = "pe2_d1_1", piece = "station_pole.shore_life", x = -112, y = 3, z = 140, f = 0, solid = false }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_2", piece = "original3.barnacle_rock", x = -94, y = 3, z = 134, f = 30, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_3", piece = "original.coral_rock", x = -128, y = 3, z = 150, f = 0, scale = 0.7 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_1", piece = "station_pole.shore_life", x = -8, y = 3, z = 149, f = 0, solid = false }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_2", piece = "original3.barnacle_rock", x = 10, y = 3, z = 143, f = 30, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_3", piece = "original.coral_rock", x = -24, y = 3, z = 159, f = 0, scale = 0.7 }, -- polishE2: density (REF11 near / walk)
    -- the beach: the stolen nets drying, a dinghy, driftwood
    { id = "b_nets1", piece = "original2.net_rack", x = -60, y = 3, z = 170, f = 0 },
    { id = "b_nets2", piece = "original2.net_rack", x = 110, y = 3, z = 150, f = 30 },
    { id = "b_boat", seat = false, piece = "original2.rowboat", x = -10, y = 1, z = 262, f = 80, solid = false },
    { id = "b_palm1", piece = "phenac.palm", x = -140, y = 3, z = 170, f = 0 },
    { id = "b_palm2", piece = "phenac.palm", x = 150, y = 3, z = 196, f = 60 },
    { id = "b_crates", piece = "original2.fish_crates", x = 40, y = 3, z = 128, f = 20 },
    { id = "b_lamp", piece = "original3.lantern_post", x = -170, y = 3, z = 128, f = 0 },
    -- the headland and the knoll
    { id = "h_bush1", piece = "mt_battle.bush_a", x = -250, y = 24, z = 30, f = 0, scale = 1.4 },
    { id = "h_bush2", piece = "mt_battle.bush_c", x = -150, y = 24, z = 40, f = 0, scale = 1.2 },
    { id = "h_lamp", piece = "original3.lantern_post", x = -170, y = 48, z = -112, f = 0 },
    { id = "h_rock", piece = "desert.stone_b", x = -250, y = 48, z = -190, f = 0 },
    -- cpol3: the headland's top was one open lawn (build-right density, the stair's foot before the beam is lit: zoom walk
    -- 0.41, one landmark) - the keeper's net shed and a weathered outcrop standing clear of the cliff's edge (their own
    -- landmarks, not one blob with the sea), gorse; the way from the stair round them to the knoll's steps stays open
    -- cpol4 (coordinator: "the headland's net shed reads as a dark box"): the keeper's NET SHED (cpol4.net_shed: pale silvered
    -- boards, a rust shingle roof, open teal doors, a net and floats under the eave, its drying rack, pots, a barrel), its
    -- doors to the camera; scale 1.6: the doorway 18 u (Wes 17.5 - at 1.0 it came to his shoulder); the collider its real
    -- footprint (half sizes, x the scale - the old w 34 / d 26 walled 68 x 52 u off)
    { id = "cp3_h_shed", piece = "cpol4.net_shed", x = -172, y = 24, z = -32, f = 0, scale = 1.6, coll = { "box", w = 19.5, d = 11.5, x = 1.5, z = 2 } },
    -- cpol4 (coordinator: "the cliff-path stair is a few huge flat plank tiles"): the two ramps' TIMBER STAIRS - real step
    -- boards with risers, stringers, a coursed stone base, posts and rope rails (the ramps' box steps are off: draw = false)
    -- cpol4: the keeper's yard in front of the shed (build-right density, the dark state's stair-head spot: the smaller true
    -- collider left the lawn too open - zoom walk 0.31 > 0.29): a skiff hauled up on the grass for caulking, fish crates by
    -- the window, a rope coil; the way from the stair round the shed's east side to the knoll stays open
    { id = "cp4_h_crates", piece = "original2.fish_crates", x = -152, y = 24, z = -2, f = 10 },
    { id = "cp4_h_nets", piece = "original2.net_rack", x = -180, y = 24, z = 36, f = 90 },   -- (west of the way north from the stair's head)
    { id = "cp4_b_crates", piece = "original2.fish_crates", x = -166, y = 3, z = 136, f = 350 }, -- (the beach west of the stair's foot, off the way up from the landing)
    { id = "cp4_b_rock", piece = "original3.barnacle_rock", x = -118, y = 3, z = 164, f = 200, scale = 1.4, coll = { "cyl", r = 9 } }, -- (south of the way up from the landing)
    { id = "cp4_h_rope", piece = "original2.rope_coil", x = -164, y = 24, z = 6, f = 0, solid = false },
    { id = "cp4_stair_cliff", piece = "cpol4.cliff_stair", x = -152, y = 3, z = 88, f = 0, solid = false, seat = false, noSeat = true },
    { id = "cp4_stair_knoll", piece = "cpol4.knoll_stair", x = -192, y = 24, z = -88, f = 0, solid = false, seat = false, noSeat = true },
    { id = "cp3_h_crag", piece = "desert.rock_pair_tall", x = -206, y = 24, z = 22, f = 200, scale = 0.8, coll = { "cyl", r = 11 } },
    { id = "cp3_h_gorse1", piece = "mt_battle.bush_c", x = -200, y = 24, z = 48, f = 40, scale = 1.4, solid = false }, -- cpmap3: it shut a 27 u way
    { id = "cp3_h_gorse2", piece = "mt_battle.bush_a", x = -236, y = 24, z = -44, f = 0, scale = 1.3, solid = false }, -- cpmap3: 27 u of a 72 u way left
    { id = "cp3_h_gorse3", piece = "mt_battle.bush_b", x = -214, y = 24, z = -6, f = 70, scale = 1.3 },
    -- cpol3: and at the stair's foot - a bleached log washed up east of it, a barnacled rock west of it (the way from the
    -- stair down the beach to the landing stays open)
    { id = "cp3_b_log", piece = "original3.fallen_log", x = -104, y = 3, z = 122, f = 20, scale = 1.2, coll = { "box", w = 30, d = 9 } },
    { id = "cp3_b_rock", piece = "original3.barnacle_rock", x = -190, y = 3, z = 152, f = 120, scale = 1.9, coll = { "cyl", r = 13 } },
    -- the camp: tents of stolen nets, crates, the winch and the bell
    { id = "c_tent1", piece = "original2.net_rack", x = 250, y = 6, z = -60, f = 270 },
    { id = "c_tent2", piece = "original2.net_rack", x = 140, y = 6, z = -110, f = 90 },
    { id = "c_crates1", piece = "pyrite.crate_pair", x = 270, y = 6, z = -150, f = 30 },
    { id = "c_crates2", piece = "cipher_lab.metal_crates", x = 130, y = 6, z = -150, f = 0, scale = 0.8 },
    { id = "c_rope", piece = "original2.rope_coil", x = 230, y = 6, z = -170, f = 0, solid = false },
    { id = "c_lamp1", piece = "lights.barrel_lantern", x = 160, y = 6, z = -30, f = 0, solid = false },
    { id = "c_lamp2", piece = "lights.barrel_lantern", x = 240, y = 6, z = -36, f = 0, solid = false }, -- kyogre12: off the camp's wet edge (build-right scan WATER)
    { id = "c_winch", piece = "outskirt.wagon_wheel", x = 214, y = 6, z = -246, f = 90, scale = 0.8 },
    { id = "c_bell", piece = "cipher_lab.steel_cylinders", x = 194, y = 6, z = -260, f = 0, scale = 0.6 }, -- kyogre12: on the jetty's boards, not its edge (scan WATER)
    { id = "c_buoy1", seat = false, piece = "original2.buoy", x = 240, y = 0, z = -280, f = 0, solid = false },
    { id = "c_buoy2", seat = false, piece = "original2.buoy", x = 150, y = 0, z = -300, f = 0, solid = false },
    -- kyogre7: the outer isles - GANNET ISLE (rock and gull scrub), THE SKERRY (a bare rock with the crew's beacon), THE
    -- NETTING YARD (racks, the great net over LATIAS on three pulley posts, the poachers' crates)
    { id = "g_rock1", piece = "desert.rock_trio", x = -280, y = 4, z = -500, f = 30 },
    { id = "g_bush", piece = "mt_battle.bush_b", x = -160, y = 7, z = -500, f = 0, scale = 1.3 }, -- kyogre13: on the dune (h 7)
    { id = "g_palm", piece = "phenac.palm", x = -250, y = 4, z = -410, f = 40 },
    { id = "g_nets", piece = "original2.net_rack", x = -200, y = 7, z = -520, f = 0 }, -- kyogre13: on the dune (h 7)
    { id = "s_beacon", piece = "lights.barrel_lantern", x = 100, y = 4, z = -460, f = 0, solid = false },
    { id = "s_rock", piece = "desert.rock_pair_tall", x = 30, y = 4, z = -470, f = 0, scale = 0.8 },
    { id = "y_post1", piece = "outskirt.wagon_wheel", x = 262, y = 5, z = -502, f = 90, scale = 0.8 },
    { id = "y_post2", piece = "outskirt.wagon_wheel", x = 392, y = 5, z = -522, f = 0, scale = 0.8 },
    { id = "y_post3", piece = "outskirt.wagon_wheel", x = 312, y = 5, z = -586, f = 0, scale = 0.8 },
    { id = "y_net1", piece = "original2.net_rack", x = 272, y = 5, z = -526, f = 20, solid = false },
    { id = "y_net2", piece = "original2.net_rack", x = 362, y = 5, z = -490, f = 300, solid = false },
    { id = "y_racks", piece = "original2.net_rack", x = 400, y = 5, z = -440, f = 270 },
    { id = "y_crates", piece = "pyrite.crate_pair", x = 220, y = 5, z = -560, f = 30 },
    { id = "y_lamp", piece = "lights.barrel_lantern", x = 230, y = 5, z = -470, f = 0, solid = false },
    { id = "y_boat", seat = false, piece = "original2.rowboat", x = 440, y = 1, z = -600, f = 60, solid = false },
    -- kyogre13: the isles dressed as isles (coordinator: "flat sand plates") - driftwood, palms, beach grass, rocks; and the
    -- beach's landmark (a beached wreck's ribs), the reef rocks the swell breaks on round the wreck's boarding spot
    { id = "k13_g_palm2", piece = "phenac.palm", x = -134, y = 4, z = -470, f = 200 },
    { id = "k13_g_log", piece = "original3.fallen_log", x = -290, y = 4, z = -470, f = 30 },
    { id = "k13_g_grass1", piece = "original3.dry_grass", x = -200, y = 7, z = -494, f = 0, solid = false },
    { id = "k13_g_grass2", piece = "original3.dry_grass", x = -176, y = 7, z = -510, f = 90, solid = false },
    { id = "k13_g_grass3", piece = "original3.dry_grass", x = -236, y = 4, z = -448, f = 40, solid = false },
    { id = "k13_g_rock", piece = "original3.barnacle_rock", x = -262, y = 4, z = -540, f = 60, scale = 0.9 },
    { id = "k13_s_grass1", piece = "original3.dry_grass", x = 22, y = 7, z = -436, f = 0, solid = false },
    { id = "k13_s_grass2", piece = "original3.dry_grass", x = 140, y = 4, z = -416, f = 120, solid = false },
    { id = "k13_s_log", piece = "original3.fallen_log", x = 128, y = 4, z = -406, f = 70, scale = 0.8 },
    { id = "k13_s_rock", piece = "original3.barnacle_rock", x = 66, y = 4, z = -464, f = 10, scale = 0.8 },
    { id = "k13_y_palm", piece = "phenac.palm", x = 206, y = 5, z = -474, f = 120 },
    { id = "k13_y_log", piece = "original3.fallen_log", x = 414, y = 5, z = -526, f = 100 },
    { id = "k13_y_grass1", piece = "original3.dry_grass", x = 256, y = 8, z = -578, f = 0, solid = false },
    { id = "k13_y_grass2", piece = "original3.dry_grass", x = 270, y = 8, z = -568, f = 60, solid = false },
    { id = "k13_b_arch", piece = "desert.rock_arch", x = -84, y = 3, z = 186, f = 90 },
    { id = "k13_b_rocks", piece = "desert.rock_trio", x = -44, y = 3, z = 216, f = 30, scale = 1.5 }, -- kyogre13: sea-worn rocks by the landing (the close camera's second landmark; west of the way up) -- kyogre13: a sea-worn rock arch on the beach (its landmark in the close camera; clear of the way up from the landing)
    { id = "k13_b_wreck",piece = "snagem.wreck_hull", x = 24, y = 3, z = 160, f = 300, scale = 0.7 }, -- (an old hull beached on the sand: the beach's landmark by the landing, east of the way up)
    { id = "k13_h_reef1", seat = false, solid = false, piece = "original3.barnacle_rock", x = 600, y = 0, z = -612, f = 0, scale = 1.2 },
    { id = "k13_h_reef2", seat = false, solid = false, piece = "original.coral_rock", x = 640, y = 0, z = -614, f = 70 },
    { id = "k13_h_reef3", seat = false, solid = false, piece = "original3.barnacle_rock", x = 680, y = 0, z = -596, f = 140, scale = 1.1 },
    { id = "k13_h_reef4", seat = false, solid = false, piece = "original3.barnacle_rock", x = 598, y = 0, z = -514, f = 210, scale = 1.0 },
    { id = "k13_h_reef5", seat = false, solid = false, piece = "original.coral_rock", x = 640, y = 0, z = -508, f = 20 },
    -- kyogre13: the bar at the shoals' mouth the storm's surf breaks over (LQ08's wall: seen, not a blank stretch of sea)
    { id = "k13_w_bar1", seat = false, solid = false, piece = "original3.barnacle_rock", x = -520, y = 0, z = -580, f = 30, scale = 1.3 },
    { id = "k13_w_bar2", seat = false, solid = false, piece = "original3.barnacle_rock", x = -486, y = 0, z = -572, f = 100, scale = 1.1 },
    { id = "k13_w_bar3", seat = false, solid = false, piece = "original.coral_rock", x = -446, y = 0, z = -576, f = 200 },
    { id = "k13_w_bar4", seat = false, solid = false, piece = "original3.barnacle_rock", x = -418, y = 0, z = -604, f = 300, scale = 1.2 },
    { id = "k13_w_bar5", seat = false, solid = false, piece = "original3.barnacle_rock", x = -420, y = 0, z = -644, f = 60, scale = 1.0 },
  },
  finds = {
    { id = "isles_f1", x = -260, z = 0, item = 109, n = 1 },                  -- STAR PIECE (the headland)
    { id = "isles_f2", x = 280, z = -90, item = 22, n = 3, hidden = true },   -- SUPER POTION x3 (the camp)
    { id = "isles_f3", x = -470, z = 386, item = 71, n = 2 }, --[[ kyogre16: out on the den's sand (played r16: by the chest it sat behind the props) ]]                 -- kyogre15: PP MAX x2 (SMUGGLER'S COVE, by the sea chest)
    { id = "isles_f4", x = -526, z = 360, item = 68, n = 1, hidden = true },  -- kyogre15: RARE CANDY (the cove, under the cliff)
  },
  doors = {
    { id = "to_sea", x = 0, y = 0, z = 300, r = 22, to = { room = "plus:sea_s1", entry = 15 }, surface = true },
    { id = "to_shoals", x = -470, y = 0, z = -614, r = 26, to = { room = "plus:whirl_shoals", entry = 1 }, surface = true, when = { flag = "lq08.asked" } }, -- kyogre9: LQ08 - SURF north-west into the storm
    { id = "to_wreck", x = 636, y = 0, z = -560, r = 26, to = { room = "plus:wreck_deck", entry = 1 } }, -- kyogre8: LQ07 - SURF to the poachers' wreck on the outer reef
  },
}
