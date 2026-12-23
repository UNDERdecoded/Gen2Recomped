-- COLOSSEUM+ round 12 room "plus:cinderstep": CINDERSTEP, a NEW town on the volcano's flank beyond Mt. Battle
-- (COLOSSEUM_PLUS.md 16.17; user request 2026-12-16: "a NEW TOWN near MT. BATTLE, similar to the LAYOUT of AGATE but
-- with LAVA instead of WATER, with STEPPED mountain / volcano-side areas, and MOVE the FIRE GYM there").
--
-- AGATE'S STRUCTURE, studied from the disc (M3_out, scratch kit plus12: a top-down render + its floor heights), kept
-- here with lava where Agate has water: the way in is a long BRIDGE over the water at the south-west; the POKeMON
-- CENTER stands just inside, near the entrance, in the middle of the lowest tier; the village CLIMBS in TIERS cut by
-- cliff faces, joined by wooden stairs and ramps; a STREAM comes down a big FALL on the east side and zig-zags across
-- the tiers, dropping over each tier's edge, crossed by small plank BRIDGES, into the water along the south; houses
-- sit on the terraces (three on the upper west tier); the top holds the village's landmark (Agate's hollow tree and
-- the Relic Stone) with the elder's home.
--
-- CINDERSTEP (original layout, ASSEMBLED in the ORRE LOOK): T0 (y 0) the entrance - the bridge over the LAVA MOAT, the
-- POKeMON CENTER and the MART, a lava pond; T1 (y 24) the kiln house and the smelter shed; T2 (y 48) the upper west
-- houses and, on its OWN TERRACE (y 60), the EMBER STATION (gym 5, moved here from Mt. Battle's west lawn); T3 (y 72)
-- the ELDER's lodge, the CINDER STONE shrine and the VIEWPOINT over the volcano. The LAVA comes down a fall from the
-- mountain into the crater pool on T3 (east), runs south through T3 and T2 in a channel, falls to T1, turns west,
-- falls to T0 and runs into the moat; plank bridges cross it on every tier. Lava BLOCKS walking (ground `blocks`, as
-- water does); no wild POKeMON inside the town. Everything faces the fixed north-looking camera (fronts and doors to
-- the south, +z); nothing stands in front of a door or a person.
--
-- By reference (the player's own disc): the rock floor / cliff faces (Mt. Battle's magma-cavern sheet D2_magma_1), the
-- planks of the bridges and decks (Agate, M3_out), the building kits (bk_agate / bk_pyrite / bk_realgam: Agate's,
-- Pyrite's and Realgam's atlases), the disc pieces (Agate's roots, stumps and decks, Mt. Battle's plants, rocks, lamps),
-- the people. Original: the layout, the lava / falls / glow / embers / volcano (plus/town/TownFx), the round-3 originals
-- (basalt, cinder vents, conifers, dead logs). The way in from R5 (the Valley Road) is added on the road's side by
-- plus/town/TownLink (no edit of the road's files); FLY / FAST TRAVEL lists the town once visited (plus/town/TownMap).
local GYM_OPEN = { any = { { all = { { credits = true }, { badges = 4 } } }, { flag = "hm.circuit_open" } } }
local function stakeUp(n) return { all = { { flag = "hm_rock_climb.asked" }, { flag = "hm_rock_climb.stake" .. n, is = false } } } end
return {
  kind = "room",
  outdoors = true,
  id = "plus:cinderstep",
  exitMarks = true, -- polish4: every building's interior gets its way out framed and lit (assets/Buildings -> polish/PolishExit)
  base = "M1_houseA_1F",
  title = "CINDERSTEP",
  -- FLY / FAST TRAVEL once visited (plus/town/TownMap): a marker right of MT. BATTLE's, the plaza entry
  townMap = { near = "D2_out", dx = 38, dy = -4, entry = 7, blurb = "mapmarks.cinderstep", at = { 332, 64 }, visitedIf = { flag = "e4.seen_rim" } }, -- mapmarks1: at = the marker's spot on the world map (the volcano's east flank); visitedIf = older saves -- (right of the peak: the top edge is the frame)
  densityClass = "outdoor town", -- legends30: a TOWN on terraces (the "canyon" ground is its look, not wild country - as sq22_alleys; doc 22)
  -- 1 = from the road (on the bridge, facing north into town); 2-6 = out of the buildings (door.back); 7 = FLY /
  -- FAST TRAVEL (the plaza before the POKeMON CENTER); 8 = out of the EMBER STATION
  entries = { { -190, 0, 336, 180 }, { -190, 0, 336, 180 }, { -190, 0, 336, 180 }, { -190, 0, 336, 180 }, { -190, 0, 336, 180 },
    { -190, 0, 336, 180 }, { -20, 0, 262, 180 }, { 85, 60, -150, 0 },
    { -120, 72, -458, 0 }, { 225, 0, 232, 180 } }, -- plus13: 9 = out of EMBER CAVE (before its mouth on T3); legends29: 10 = out of the BATTLE HALL (T0 east)
  ground = {
    kind = "canyon", x0 = -700, z0 = -1000, x1 = 700, z1 = 760, wallH = 0.6,
    dress = {
      floor = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 64 },   -- volcanic rock
      wall = { room = "D2_magma_1", mat = 1, px = { 820, 10, 200, 320 }, tile = 60 },    -- the cliff faces
      trim = { room = "D2_magma_1", mat = 1, px = { 566, 340, 240, 250 }, tile = 64 },
      plate = { room = "D2_magma_1", mat = 1, px = { 180, 884, 236, 76 }, tile = 30 },  -- plus13: riveted steel deck plates (bridges, decks)
    },
    -- the gorge: rock walls east and west, the land rising to the volcano in the north, the moat's far side closed
    walls = { { -700, -1000, -300, 760, 170 }, { 300, -1000, 700, 760, 170 } },
    blocks = {
      { -300, 384, 300, 760 },                                  -- beyond the moat (the road gate's door stands before it)
      -- LAVA (collision only; the surfaces are fx.lava): the moat (the bridge x -213..-167 is open), the T0 pond
      { -300, 300, -213, 362 }, { -167, 300, 300, 362 }, { -286, 184, -214, 256 },
      { 120, 118, 150, 220 }, { 120, 244, 150, 302 },          -- T0 channel (bridge z 220..244)
      { 120, 60, 150, 122 }, { 120, 30, 166, 60 }, { 190, 30, 230, 60 }, { 200, -62, 230, 30 },   -- T1 (bridge x 166..190)
      { 200, -242, 230, -112 }, { 200, -88, 230, -60 },        -- T2 (bridge z -112..-88)
      { 200, -400, 230, -332 }, { 200, -308, 230, -240 },      -- T3 (bridge z -332..-308)
      { 173, -480, 277, -380 },                                 -- the crater pool
    },
    levels = {
      { -300, -60, 300, 120, 24 },        -- T1
      { -300, -240, 300, -60, 48 },       -- T2
      { 0, -240, 170, -110, 60 },         -- the EMBER STATION's terrace
      { -300, -480, 300, -240, 72 },      -- T3
      { -300, -1000, 300, -480, 80 },     -- the mountain beyond the viewpoint rail (low: the view from T3 passes over it)
      { 195, -560, 255, -480, 104 },      -- the spring rock the big fall pours from
      { -175, -600, -65, -480, 150 },     -- plus13: the CRAG over T3 with EMBER CAVE's mouth in its face
      { -300, 92, -230, 120, 30 }, { 230, 96, 300, 120, 30 },   -- rock shoulders on T1's edge (a broken skyline)
      { -300, -84, -250, -60, 54 }, { 250, -84, 300, -60, 54 },  -- and on T2's
    },
    ramps = { -- stairs (wooden flights in Agate's way)
      { -170, 120, -134, 168, 24, 0 },    -- T0 -> T1 (west of the POKeMON CENTER)
      { 60, -60, 96, -12, 48, 24 },       -- T1 -> T2
      { 66, -110, 104, -80, 60, 48 },     -- T2 -> the gym terrace
      { -60, -240, -24, -192, 72, 48 },   -- T2 -> T3
    },
    plates = { -- bridges and decks (Agate's planks; a plate is a box from the ground up to its height)
      { -215, 294, -165, 366, 1.4 },      -- the entrance bridge over the moat
      { 116, 220, 154, 244, 1.4 },        -- T0 bridge
      { 166, 26, 190, 64, 25.4 },         -- T1 bridge
      { 196, -112, 234, -88, 49.4 },      -- T2 bridge
      { 196, -332, 234, -308, 73.4 },     -- T3 bridge
      { -100, 212, 20, 236, 0.6 },        -- the deck before the POKeMON CENTER
      { 10, -478, 150, -456, 72.6 },      -- the viewpoint deck
    },
    -- plus13 (16.18, the POLISH round): a warm light from the lava on the rock around it (point lights), over the clock's
    light = { pts = {
      { -190, 8, 330, 1.0, 0.45, 0.16, k = { 1, 0.004, 0.0001 } }, { 40, 8, 330, 1.0, 0.45, 0.16, k = { 1, 0.004, 0.0001 } },
      { 135, 8, 200, 1.0, 0.45, 0.16, k = { 1, 0.004, 0.0001 } }, { 180, 32, 45, 1.0, 0.45, 0.16, k = { 1, 0.004, 0.0001 } },
      { 215, 56, -150, 1.0, 0.45, 0.16, k = { 1, 0.004, 0.0001 } }, { 225, 80, -428, 1.0, 0.45, 0.16, k = { 1, 0.004, 0.0001 } },
      { 225, 96, -490, 1.0, 0.5, 0.2, k = { 1, 0.003, 0.00008 } }, { -250, 8, 220, 0.9, 0.42, 0.14, k = { 1, 0.005, 0.00012 } },
    } },
    -- plus13: the TERRAIN past the slabs (town/TownTerrain): rock faces on every tier edge, the lava SUNK in its channels
    -- (banks of Mt. Battle's rock glowing at the foot), METAL bridges, ground cover, paved walkways, the foreground dressed,
    -- EMBER CAVE's mouth in the crag. Every picture a disc atlas sub-rectangle BY REFERENCE.
    terrain = {
      surfaces = {
        rock = { room = "D2_magma_1", mat = 1, px = { 820, 10, 200, 320 }, tile = 44 },       -- Mt. Battle's cliff rock
        bank = { room = "D2_magma_1", mat = 1, px = { 816, 340, 208, 150 }, tile = 40 },      -- rock fading to the lava's glow
        steel = { room = "D2_magma_1", mat = 1, px = { 556, 770, 96, 190 }, tile = 14 },      -- Mt. Battle's riveted steel beam (girders)
        rail = { room = "D2_magma_1", mat = 1, px = { 556, 770, 96, 190 }, tile = 10 },       -- (rails, posts)
        ash = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 36 },            -- Mt. Battle's grey dust (ash)
        cinder = { room = "D2_magma_1", mat = 1, px = { 566, 340, 240, 250 }, tile = 40 },    -- the magma sheet's darker rock (cinder gravel)
        paving = { room = "M1_out", mat = 1, px = { 194, 130, 226, 126 }, tile = 30 },        -- Phenac's flagstones, darkened (walkways)
        scorch = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 50 },     -- the magma sheet's rock, burnt near black (scorched ground)
        sign = { room = "M3_out", mat = 1, px = { 546, 260, 92, 60 }, tile = 16 },             -- Agate's carved "P.C." board
        emblem = { room = "M3_out", mat = 1, px = { 386, 514, 52, 52 }, tile = 10 },          -- Agate's POKe BALL emblem
      },
      sink = 7,
      cliffs = { surface = "rock" },
      mouths = { { x0 = -134, x1 = -106, y = 72, h = 30, z = -480, depth = 22 } },
      bridges = {
        { -215, 294, -165, 366, 1.4, axis = "z" },     -- the gate bridge over the MOAT
        { 116, 220, 154, 244, 1.4, axis = "x" },       -- T0
        { 166, 26, 190, 64, 25.4, axis = "z" },        -- T1
        { 196, -112, 234, -88, 49.4, axis = "x" },     -- T2
        { 196, -332, 234, -308, 73.4, axis = "x" },    -- T3
      },
      railings = {
        { -300, 371, -222, 371, 0 }, { -158, 371, 300, 371, 0 },          -- the moat's south bank (the town's foreground)
        { 10, -480, 150, -480, 72.6 },                                     -- the viewpoint's rail
      },
      signs = {
        { s = "sign", x = -60, y = 31, z = 211, w = 18, h = 11.7 },       -- P.C. on the CENTER's upper floor (over the awning)
        { s = "emblem", x = 30, y = 32, z = 211, w = 10, h = 10 },        -- the POKe BALL on the SUPPLY's upper floor
      },
      -- (polish4: the ground-cover patches moved to ground.polish - soft outlines, kept to their tiers)
      paths = {
        -- the walkway from the gate bridge to the CENTER's porch and on to the stairs (T0)
        { s = "paving", w = 26, tint = { 104, 96, 92 }, pts = { { -190, 290 }, { -150, 250 }, { -60, 230 }, { 50, 230 } } },
        { s = "paving", w = 22, tint = { 104, 96, 92 }, pts = { { -150, 250 }, { -152, 172 } } },
        -- T1: the stairs' head to the next flight
        { s = "paving", w = 20, y = 24, tint = { 104, 96, 92 }, pts = { { -152, 112, 24 }, { -120, 40, 24 }, { 40, 20, 24 }, { 78, -8, 24 } } },
        -- T2: to the station's ramp and the T3 stairs
        { s = "paving", w = 20, y = 48, tint = { 104, 96, 92 }, pts = { { 78, -66, 48 }, { 20, -100, 48 }, { -42, -186, 48 } } },
        { s = "scorch", w = 16, y = 48, tint = { 104, 86, 78 }, pts = { { 78, -66, 48 }, { 150, -96, 48 }, { 200, -100, 48 } } },
        -- T3: to the lodge, the shrine, the cave and the viewpoint
        { s = "paving", w = 20, y = 72, tint = { 104, 96, 92 }, pts = { { -42, -246, 72 }, { -60, -360, 72 }, { -120, -440, 72 } } },
        { s = "paving", w = 18, y = 72, tint = { 104, 96, 92 }, pts = { { -60, -360, 72 }, { 40, -420, 72 }, { 80, -452, 72 } } },
        { s = "scorch", w = 14, y = 72, tint = { 104, 86, 78 }, pts = { { -60, -360, 72 }, { -170, -380, 72 } } },
      },
      lumps = {
        -- the foreground past the moat: rubble and boulders, low near the moat, bigger south
        { x = -270, z = 400, r = 16, h = 8 }, { x = -110, z = 410, r = 12, h = 6 }, { x = -10, z = 400, r = 18, h = 7 }, { x = 120, z = 404, r = 14, h = 7 },
        { x = 250, z = 410, r = 20, h = 9 }, { x = -200, z = 470, r = 26, h = 12 }, { x = 40, z = 480, r = 22, h = 11 }, { x = 200, z = 500, r = 28, h = 14 },
        { x = -60, z = 560, r = 34, h = 18 }, { x = 120, z = 600, r = 40, h = 22 }, { x = -250, z = 620, r = 44, h = 26 }, { x = 260, z = 660, r = 46, h = 30 },
        -- around the pools (rims)
        { x = -290, z = 190, r = 10, h = 5 }, { x = -214, z = 246, r = 9, h = 4 }, { x = 180, y = 72, z = -470, r = 12, h = 6 }, { x = 272, y = 72, z = -410, r = 12, h = 7 },
        -- scattered boulders on the open ground (kept off the walkways and doors)
        { x = -280, z = 230, r = 8, h = 6 }, { x = 280, z = 180, r = 10, h = 7 }, { x = 280, y = 24, z = 30, r = 9, h = 6 }, { x = -10, y = 24, z = 100, r = 7, h = 4 },
        { x = 280, y = 48, z = -130, r = 9, h = 6 }, { x = -280, y = 48, z = -200, r = 10, h = 7 }, { x = 280, y = 72, z = -250, r = 9, h = 6 },
        -- on the tiers' backs (the cliff feet broken up)
        { x = -280, y = 24, z = -50, r = 12, h = 8 }, { x = 280, y = 48, z = -228, r = 12, h = 7 }, { x = -290, y = 72, z = -460, r = 14, h = 9 },
        { x = 60, y = 80, z = -520, r = 18, h = 12 }, { x = -260, y = 80, z = -520, r = 20, h = 14 },
      },
    },
    -- polish4: the GROUND COVER as SOFT patches (polish/PolishTerrain: smooth fading outlines; `fit` keeps each one to its
    -- tier and off the lava) - town/TownTerrain's patches stepped in 6 u squares
    polish = {
      faces = false,
      -- polish4: EMBER CAVE's mouth framed in rock jambs and a lintel over town/TownTerrain's dark recess (visual)
      mouths = { { x = -120, z = -480, y = 72, w = 28, h = 30, depth = 4, tunnel = false, s = "rock", tint = { 196, 170, 158 } } },
      fit = true,
      patches = {
        -- T0
        { x = 150, z = 160, r = 70, s = "ash", tint = { 158, 132, 120 } }, { x = -230, z = 140, r = 56, s = "cinder", tint = { 170, 150, 140 } },
        { x = 230, z = 300, r = 50, s = "scorch", tint = { 104, 86, 78 } }, { x = 60, z = 290, r = 40, s = "ash", tint = { 150, 124, 114 } },
        -- T1
        { x = -40, y = 24, z = 60, r = 70, s = "cinder", tint = { 170, 150, 140 } }, { x = 230, y = 24, z = 90, r = 50, s = "scorch", tint = { 104, 86, 78 } },
        { x = -260, y = 24, z = -20, r = 44, s = "ash", tint = { 158, 132, 120 } },
        -- T2
        { x = -60, y = 48, z = -150, r = 60, s = "ash", tint = { 158, 132, 120 } }, { x = 260, y = 48, z = -180, r = 40, s = "scorch", tint = { 104, 86, 78 } },
        { x = 140, y = 48, z = -200, r = 30, s = "cinder", tint = { 170, 150, 140 } },
        -- T3
        { x = 100, y = 72, z = -380, r = 70, s = "ash", tint = { 158, 132, 120 } }, { x = -150, y = 72, z = -300, r = 60, s = "cinder", tint = { 170, 150, 140 } },
        { x = -110, y = 72, z = -462, r = 26, s = "scorch", tint = { 96, 78, 70 } },
        -- plus13b: the big bare stretches broken up (T0 plaza sides, T1 middle, T2 east, T3 west)
        { x = -120, z = 200, r = 46, s = "cinder", tint = { 150, 134, 126 } }, { x = 10, z = 280, r = 40, s = "cinder", tint = { 150, 134, 126 } },
        { x = 230, z = 220, r = 44, s = "ash", tint = { 150, 124, 114 } }, { x = -40, y = 24, z = -40, r = 40, s = "ash", tint = { 150, 124, 114 } },
        { x = 100, y = 24, z = 100, r = 36, s = "scorch", tint = { 104, 86, 78 } }, { x = -200, y = 48, z = -100, r = 40, s = "cinder", tint = { 150, 134, 126 } },
        { x = 40, y = 48, z = -200, r = 36, s = "ash", tint = { 150, 124, 114 } }, { x = -230, y = 72, z = -270, r = 44, s = "ash", tint = { 150, 124, 114 } },
        { x = 40, y = 72, z = -300, r = 50, s = "cinder", tint = { 150, 134, 126 } }, { x = 240, y = 72, z = -270, r = 30, s = "scorch", tint = { 104, 86, 78 } },
        -- the foreground past the moat
        { x = -100, z = 470, r = 90, s = "ash", tint = { 150, 124, 114 } }, { x = 150, z = 440, r = 80, s = "cinder", tint = { 160, 142, 134 } },
        { x = -230, z = 560, r = 70, s = "scorch", tint = { 104, 86, 78 } }, { x = 60, z = 600, r = 100, s = "ash", tint = { 142, 118, 108 } },
      },
    },
  },
  fx = {
    lava = {
      { -300, 302, 300, 360, 0, flow = { -1, 0, 0.45 } },                       -- the MOAT (plus13: flow = direction, speed)
      { 120, 120, 150, 302, 0, flow = { 0, 1, 0.8 } },                          -- T0 channel into the moat
      { 120, 60, 150, 120, 24, flow = { 0, 1, 0.8 } }, { 120, 30, 230, 60, 24, flow = { -1, 0, 0.8 } }, { 200, -60, 230, 30, 24, flow = { 0, 1, 0.8 } },   -- T1: the zig-zag
      { 200, -240, 230, -60, 48, flow = { 0, 1, 0.8 } },                        -- T2
      { 200, -400, 230, -240, 72, flow = { 0, 1, 0.8 } },                       -- T3
      { 207, -560, 243, -480, 104, flow = { 0, 1, 1 } },                        -- the spring on its rock, running to the fall
    },
    discs = { { 225, -428, 50, 72 }, { -250, 220, 36, 0 } },   -- the crater pool (T3), the pond (T0)
    falls = {
      { 120, 150, 120, 24, 0, face = 1, reach = 12 },  -- T1 -> T0 (polish4: reach 12 - the default 6 read as a flat sheet)
      { 200, 230, -60, 48, 24, face = 1, reach = 11 }, -- T2 -> T1 (polish4)
      { 200, 230, -240, 72, 48, face = 1, reach = 11 }, -- T3 -> T2 (polish4)
      { 207, 243, -480, 104, 72, face = 1, reach = 16 }, -- (polish4: reach 16) the spring rock -> the crater pool (the big fall, Agate's east falls)
    },
    vents = { { -262, 0, 196 }, { 264, 24, 8 }, { 250, 48, -200 }, { 150, 72, -440, dark = true }, { -40, 80, -520, dark = true },
      -- plus13: CHIMNEY SMOKE (the kiln, the forge, the houses) and the vents by the cave mouth
      { -204, 68, 0, dark = true }, { 206, 66, 90, dark = true }, { -40, 62, -20, dark = true }, { -214, 104, -174, dark = true }, { -186, 116, -414, dark = true },
      { -150, 72, -470 }, { -90, 72, -472 } },
    -- far to the north: from the viewpoint's rail (camera ~86 u up, looking 7 deg down at the lowest the field allows)
    -- the cone stands between ~1 and ~14 deg over the horizon - the whole mountain in view, the plume rising out of it
    volcano = { x = 200, z = -5400, r = 3200, h = 1250, crater = 300, y = 40 },
    haze = { 1, 0.42, 0.16, 0.045 },
  },
  obstacles = {
    { id = "town_sign", kind = "sign", x = -116, y = 0, z = 292, f = 0, look = "cinder.town_sign" },
    { id = "station_sign", kind = "sign", x = 40, y = 48, z = -76, f = 0, look = "cinder.station_sign" }, -- (west of the stairs: nobody behind it)
    { id = "view_sign", kind = "sign", x = 160, y = 72, z = -452, f = 0, look = "cinder.view_sign" },
    { id = "cave_sign", kind = "sign", x = -160, y = 72, z = -452, f = 0, look = "cinder_cave.cave_sign" }, -- plus13
  },
  buildings = {
    -- legends29: THE ORRE BATTLE HALL on T0's east bank (z 186: its roof clear of the camera's line to the SMITH up on T1) (across the lava channel's bridge; quests/bt.lua, rooms/bt_lobby.lua) - after the credits
    { id = "battle_hall", style = "realgam", kit = "shell_hall", wing = false, x = 225, y = 0, z = 186, f = 0, w = 78, d = 40, floors = 2, windows = 2, sign = { w = 40, h = 8, y = 34 },
      door = { stepIn = true, at = 0, to = { room = "plus:bt_lobby", entry = 1 }, when = { credits = true }, back = 10 },
      parts = { { piece = "lights.street_lamp", x = -24, z = 26, f = 0 }, { piece = "lights.street_lamp", x = 24, z = 26, f = 0 }, { piece = "original2.gym_emblem", x = 0, y = 48, z = 20.6, f = 0 } } },
    -- T0: the POKeMON CENTER near the entrance, the MART beside it
    -- plus13 (16.18): a VOLCANIC TOWN's buildings - the Under's kit: dark brick, rust and metal roofs (by reference; the Snagem
    -- kit's S2_out_1 has no collision file, so it is not in the field's room list and cannot dress a field room),
    -- chimneys, awnings; the CENTER marked by Agate's carved P.C. board, the SUPPLY by the POKe BALL (terrain `signs`)
    { id = "cinder_pc", style = "under", kit = "shell_shop", x = -60, z = 180, f = 0, sign = false, blade = false,
      door = { stepIn = true, at = 0, to = { room = "plus:cinder_pc", entry = 1 }, back = 2 },
      parts = { { piece = "lights.street_lamp", x = -40, z = 34 }, { piece = "mt_battle.flower_orange", x = 30, z = 30 } },
      interior = { room = "plus:cinder_pc", title = "POKeMON CENTER", w = 140, d = 100, dress = "pc",
        npcs = { { id = "cinder_nurse", char = 39, x = 0, y = 0, z = -36, f = 0, talk = "cinder.talk_nurse", name = "cinder.nurse_name" } } } },
    { id = "cinder_mart", style = "under", kit = "shell_shop", x = 50, z = 180, f = 0, sign = { w = 30, h = 7, y = 20 },
      door = { stepIn = true, at = 0, to = { room = "plus:cinder_mart", entry = 1 }, back = 3 },
      parts = { { piece = "interiors.barrel_crate", x = 30, z = 30 }, { piece = "pyrite.crates_barrel", x = -32, z = 32, f = 0 } },
      interior = { room = "plus:cinder_mart", title = "CINDER SUPPLY", w = 140, d = 100, dress = "mart",
        npcs = { { id = "cinder_clerk", char = 55, x = 0, y = 0, z = -34, f = 0, talk = "cinder.talk_clerk", name = "cinder.clerk_name" } } } },
    -- T1: the KILN HOUSE (a potter's family), the smelter shed
    { id = "kiln_house", style = "under", kit = "shell_house", x = -220, y = 24, z = 10, f = 15, chimney = { 16, -10 }, roof = "gable", -- polish4: turned +15 deg
      door = { stepIn = true, at = 0, to = { room = "plus:cinder_kiln", entry = 1 }, back = 4 },
      parts = { { piece = "pyrite.barrel_group", x = 40, z = 32 }, { piece = "lights.barrel_lantern", x = -36, z = 30 } },
      interior = { room = "plus:cinder_kiln", title = "KILN HOUSE", w = 130, d = 96, dress = "home_wood",
        npcs = { { id = "kiln_potter", char = 53, x = 30, y = 0, z = -26, f = 0, talk = "cinder.talk_potter", name = "cinder.potter_name" } } } },
    { id = "smelter", style = "under", kit = "shell_warehouse", x = -40, y = 24, z = -14, f = 0, door = false, w = 76, d = 44, -- (polish4: kept square - turned, it narrowed the T1 walk)
      parts = { { piece = "pyrite.pipe_l", x = -30, z = 26, f = 0 } } },
    -- plus13: THE FORGE (T1): a hut of the Under's kit, its chimney smoking, the smith at work beside it
    { id = "forge", style = "under", kit = "shell_hut", x = 196, y = 24, z = 96, f = 340, door = false, chimney = { 10, -6 } }, -- polish4: turned -20 deg
    -- T2: the upper west houses (one open, one a neighbour's)
    { id = "glass_house", style = "under", kit = "shell_house2", x = -230, y = 48, z = -164, f = 0, chimney = { 16, -10 },
      door = { stepIn = true, at = 0, to = { room = "plus:cinder_glass", entry = 1 }, back = 5 },
      parts = { { piece = "mt_battle.bush_c", x = 40, z = 30 } },
      interior = { room = "plus:cinder_glass", title = "GLASSBLOWER'S HOUSE", w = 130, d = 96, dress = "home_wood",
        npcs = { { id = "glassblower", char = 29, x = -30, y = 0, z = -26, f = 0, talk = "cinder.talk_glassblower", name = "cinder.glassblower_name" } } } },
    { id = "upper_house", style = "under", kit = "shell_lhouse", x = -130, y = 48, z = -180, f = 0, door = false, roof = "shed" }, -- (polish4: kept square - turned, it narrowed the T2 walk)
    -- the EMBER STATION (gym 5) on its own terrace, its lit entrance to the camera (COLOSSEUM_PLUS.md 16.17)
    { id = "gym5", style = "realgam", kit = "shell_hall", wing = false, x = 85, y = 60, z = -194, f = 0, w = 56, d = 34, floors = 2, windows = 2,
      sign = { w = 30, h = 8, y = 34 },
      door = { stepIn = true, at = 0, to = { room = "plus:gym5_ember", entry = 1 }, when = GYM_OPEN, back = 8 },
      parts = {
        { piece = "original.gym_sign", x = -20, z = 26, f = 0 },
        { piece = "original2.gym_emblem", x = 0, y = 50, z = 17.6, f = 0 },
        { piece = "lights.street_lamp", x = -12, z = 24, f = 0 },
        { piece = "lights.street_lamp", x = 12, z = 24, f = 0 },
        { piece = "original.badge_plinth", x = 24, z = 26, f = 0 },
      } },
    -- T3: the ELDER's lodge
    { id = "lodge", style = "under", kit = "shell_lhouse", x = -200, y = 72, z = -404, f = 0, roof = "gable", chimney = { 14, -10 },
      door = { stepIn = true, at = 0, to = { room = "plus:cinder_lodge", entry = 1 }, back = 6 },
      parts = { { piece = "lights.barrel_lantern", x = 26, z = 28 } },
      interior = { room = "plus:cinder_lodge", title = "ELDER'S LODGE", w = 130, d = 96, dress = "home_wood",
        npcs = { { id = "elder", char = 14, x = 0, y = 0, z = -30, f = 0, talk = "cinder.talk_elder", name = "cinder.elder_name" } } } },
  },
  props = {
    -- legends30: PROF. HALDANE's FIELD RESEARCH camp on T1 (quests/research.lua): the tent, the telescope on its pier, the board, field crates
    { id = "rs_tent", piece = "raid31.rs_tent", x = -72, y = 24, z = 58, f = 0 }, -- legends31: the wall tent (was glasslab.tent)
    { id = "rs_scope", piece = "raid31.rs_scope", x = -12, y = 24, z = 64, f = 240, scale = 1.15 }, -- legends31: the field refractor (was the great telescope's pier)
    { id = "rs_board", piece = "signage.chalkboard", x = -104, y = 24, z = 74, f = 90, scale = 1.6 },
    { id = "rs_table", piece = "interiors.table_stools", x = -24, y = 24, z = 96, f = 0 },
    { id = "rs_crates", piece = "pyrite.crates_low", x = -126, y = 24, z = 58, f = 0, scale = 0.8 },
    { id = "rs_lantern_1", piece = "lights.barrel_lantern", x = -48, y = 24, z = 66, f = 0 },
    { id = "rs_lantern_2", piece = "lights.barrel_lantern", x = 10, y = 24, z = 96, f = 0 },
    { id = "rs_rope", piece = "original2.rope_coil", x = -84, y = 24, z = 88, f = 0, solid = false },
    -- legends31: the SHADOW RAID BEACON (quests/raid.lua; plus/raid) east of the camp
    { id = "raid_beacon", piece = "raid31.raid_beacon", x = 64, y = 24, z = 78, f = 0 },
    -- the entrance: the bridge's rails and gate posts
    { id = "gate_l", piece = "original.road_gate_post", x = -218, y = 0, z = 372, f = 0 },
    { id = "gate_r", piece = "original.road_gate_post", x = -162, y = 0, z = 372, f = 0 },
    { id = "lamp_bridge_a", piece = "lights.street_lamp", x = -222, y = 0, z = 290, f = 0 },
    { id = "lamp_bridge_b", piece = "lights.street_lamp", x = -158, y = 0, z = 290, f = 0 },
    -- T0 plaza
    { id = "t0_bench", piece = "original2.stone_bench", x = -10, y = 0, z = 250, f = 0 },
    { id = "t0_lamp", piece = "lights.street_lamp", x = 96, y = 0, z = 250, f = 0 },
    { id = "t0_rocks_a", piece = "original3.basalt_rock", x = -270, y = 0, z = 150, f = 20 },
    { id = "t0_vent_a", piece = "original3.lava_vent", x = -262, y = 0, z = 196, f = 0 },
    { id = "t0_rocks_b", piece = "original3.basalt_rock", x = 250, y = 0, z = 140, f = 0 },
    { id = "t0_log", piece = "original3.fallen_log", x = 200, y = 0, z = 270, f = 80 },
    { id = "t0_shrub", piece = "mt_battle.bush_e", x = -88, y = 0, z = 294, f = 0 },
    { id = "t0_pine", piece = "relic_forest.tree_pine_b", x = 270, y = 0, z = 260, f = 0, scale = 0.5 }, -- polish4: the sanctuary's pine (disc cut, by reference; was original3.orre_pine)
    { id = "t0_stump", piece = "original3.fallen_log", x = 180, y = 0, z = 150, f = 20 }, -- plus13: a charred log
    -- T1
    { id = "t1_deck", piece = "pyrite.crates_low", x = -120, y = 24, z = 70, f = 0, solid = false }, -- plus13: crates, not Agate's deck
    { id = "t1_rocks", piece = "original3.basalt_rock", x = 270, y = 24, z = -30, f = 300 },
    { id = "t1_vent", piece = "original3.lava_vent", x = 264, y = 24, z = 8, f = 0 },
    { id = "t1_lamp", piece = "lights.street_lamp", x = 100, y = 24, z = 80, f = 0 },
    { id = "t1_pine", piece = "relic_forest.tree_pine_d", x = -280, y = 24, z = -40, f = 0, scale = 0.45 }, -- polish4: sanctuary pine
    { id = "t1_fern", piece = "mt_battle.fern_cluster_a", x = 40, y = 24, z = 40, f = 0 },
    -- T2
    { id = "t2_rocks", piece = "original3.basalt_rock", x = 268, y = 48, z = -230, f = 0 },
    { id = "t2_vent", piece = "original3.lava_vent", x = 250, y = 48, z = -200, f = 0 },
    { id = "t2_log", piece = "original3.fallen_log", x = -60, y = 48, z = -100, f = 10 },
    { id = "t2_lamp", piece = "lights.street_lamp", x = 50, y = 48, z = -90, f = 0 },
    { id = "t2_bush", piece = "mt_battle.bush_a", x = -170, y = 48, z = -100, f = 0 },
    -- T3: the CINDER STONE shrine, the viewpoint, the elder's garden
    { id = "cinder_stone", piece = "desert.stone_peak_a", x = -30, y = 72, z = -446, f = 0, scale = 0.8 },
    { id = "shrine_lantern_a", piece = "lights.barrel_lantern", x = -56, y = 72, z = -424, f = 0 },
    { id = "shrine_lantern_b", piece = "lights.barrel_lantern", x = -4, y = 72, z = -424, f = 0 },
    { id = "shrine_plinth", piece = "original.badge_plinth", x = -30, y = 72, z = -420, f = 0 },
    { id = "view_bench", piece = "original2.stone_bench", x = 110, y = 72.6, z = -464, f = 0 },
    { id = "t3_vent", piece = "original3.lava_vent", x = 150, y = 72, z = -440, f = 0 },
    { id = "t3_rocks", piece = "original3.basalt_rock", x = 280, y = 72, z = -300, f = 40 },
    { id = "t3_pine_a", piece = "relic_forest.tree_pine_a", x = -280, y = 72, z = -300, f = 0, scale = 0.55 }, -- polish4: sanctuary pine
    { id = "t3_tree", piece = "relic_forest.tree_pine_c", x = -262, y = 72, z = -346, f = 0, scale = 0.42 }, -- plus13: off the cave mouth, a hardy pine -- polish4: a sanctuary pine (scale 0.42; nudged clear of the first)
    -- the tiers' edges broken up: rock ledges and boulders at the feet of the cliff faces, charred trees, the mountain's crags
    { id = "edge_t1_a", piece = "original3.basalt_rock", x = -250, y = 0, z = 128, f = 0, scale = 0.8 },
    { id = "edge_t1_b", piece = "original3.basalt_rock", x = -60, y = 0, z = 130, f = 70 },
    { id = "edge_t1_c", piece = "original3.basalt_rock", x = 270, y = 0, z = 132, f = 0, scale = 0.8 },
    { id = "edge_t2_a", piece = "original3.basalt_rock", x = -110, y = 24, z = -52, f = 0, scale = 0.8 },
    { id = "edge_t2_b", piece = "original3.basalt_rock", x = 160, y = 24, z = -50, f = 20, scale = 0.9 },
    { id = "edge_t2_c", piece = "original3.basalt_rock", x = -270, y = 24, z = -50, f = 0 },
    { id = "edge_t3_a", piece = "original3.basalt_rock", x = -200, y = 48, z = -232, f = 0, scale = 0.8 },
    { id = "edge_t3_b", piece = "original3.basalt_rock", x = 150, y = 48, z = -232, f = 200 },
    { id = "edge_gt_a", piece = "original3.basalt_rock", x = 10, y = 48, z = -102, f = 0, scale = 0.7 },
    { id = "bank_t0", piece = "original3.basalt_rock", x = 160, y = 0, z = 290, f = 140, scale = 0.7 },
    { id = "bank_t2", piece = "original3.basalt_rock", x = 190, y = 48, z = -180, f = 300, scale = 0.7 },
    { id = "crag_a", piece = "desert.stone_peak_b", x = -220, y = 80, z = -560, f = 0 },
    { id = "crag_b", piece = "desert.rock_stack", x = -40, y = 80, z = -600, f = 0 },
    { id = "crag_c", piece = "desert.stone_peak_c", x = 110, y = 80, z = -640, f = 0 },
    { id = "crag_pine_a", piece = "relic_forest.tree_tall_b", x = -100, y = 150, z = -560, f = 0, scale = 0.45 }, -- plus13: up on the crag -- polish4: a tall sanctuary pine
    { id = "crag_pine_b", piece = "relic_forest.tree_tall_a", x = 40, y = 80, z = -560, f = 0, scale = 0.5 },
    { id = "crag_vent", piece = "original3.lava_vent", x = -40, y = 80, z = -520, f = 0 },
    -- plus13: charred logs and basalt where round 12 had Agate's roots
    { id = "char_t0", piece = "original3.fallen_log", x = -270, y = 0, z = 280, f = 40, scale = 0.9 },
    { id = "char_t1", piece = "original3.fallen_log", x = -280, y = 24, z = 40, f = 300 },
    { id = "char_t2", piece = "original3.basalt_rock", x = 30, y = 48, z = -230, f = 70 },
    { id = "char_t3", piece = "original3.basalt_rock", x = -270, y = 72, z = -460, f = 10 },
    -- plus13: THE FORGE on T1 (the smith works at it), braziers along the walkways, the station's pipes, the cave's sign
    { id = "forge_barrels", piece = "pyrite.barrel_sheet", x = 166, y = 24, z = 104, f = 0, solid = false },
    { id = "brazier_t0a", piece = "lights.barrel_lantern_b", x = -120, y = 0, z = 262, f = 0 },
    { id = "brazier_t0b", piece = "lights.barrel_lantern_b", x = 96, y = 0, z = 200, f = 0 },
    { id = "brazier_t1", piece = "lights.barrel_lantern_b", x = -100, y = 24, z = 30, f = 0 },
    { id = "brazier_t2", piece = "lights.barrel_lantern_b", x = -10, y = 48, z = -130, f = 0 },
    { id = "brazier_t3a", piece = "lights.barrel_lantern_b", x = -146, y = 72, z = -460, f = 0 },
    { id = "brazier_t3b", piece = "lights.barrel_lantern_b", x = -94, y = 72, z = -460, f = 0 },
    { id = "station_pipe", piece = "cipher_lab.pipe_post_a", x = 150, y = 60, z = -150, f = 0 },
    { id = "station_cyl", piece = "cipher_lab.steel_cylinders", x = 20, y = 60, z = -150, f = 0 },
    -- PELL's survey flags (HM05), shown while his quest asks for the stakes
    { id = "survey_flag1", piece = "signage.signpost", x = 232, y = 0, z = 240, f = 0, scale = 0.8, when = stakeUp(1) },
    { id = "survey_flag2", piece = "signage.signpost", x = 268, y = 24, z = 80, f = 0, scale = 0.8, when = stakeUp(2) },
    { id = "survey_flag3", piece = "signage.signpost", x = 160, y = 72, z = -306, f = 0, scale = 0.8, when = stakeUp(3) },
  },
  npcs = {
    { id = "rs_prof", char = 21, x = -42, y = 24, z = 94, f = 0, talk = "research.talk_prof", name = "research.prof_name", when = { credits = true } }, -- legends30: FIELD RESEARCH
    { id = "rs_aide", char = 15, x = -118, y = 24, z = 88, f = 90, talk = "research.talk_aide", name = "research.aide_name", when = { credits = true } }, -- legends30
    -- T0
    { id = "warden", char = 43, x = -140, y = 0, z = 280, f = 270, talk = "cinder.talk_warden", name = "cinder.warden_name" },
    { id = "pond_kid", char = 48, x = -230, y = 0, z = 270, f = 180, talk = "cinder.talk_kid", name = "cinder.kid_name" },
    { id = "hiker", char = 12, x = 180, y = 0, z = 212, f = 90, talk = "cinder.talk_hiker", name = "cinder.hiker_name" }, -- legends29: (230, 200) -> west, out of the BATTLE HALL's doorway
    -- T1
    { id = "potter_son", char = 49, x = -170, y = 24, z = 60, f = 270, talk = "cinder.talk_potter_son", name = "cinder.potter_son_name" },
    { id = "smith", char = 11, x = 226, y = 24, z = 100, f = 270, talk = "cinder.talk_smith", name = "cinder.smith_name" }, -- plus13: at the forge
    -- T2: PELL (HM05 "Survey Lines", after the credits) by the station's stairs
    { id = "pell", char = 24, x = 128, y = 48, z = -96, f = 270, talk = "hm_rock_climb.talk_pell", name = "hm_rock_climb.pell_name", when = { credits = true } },
    { id = "neighbour", char = 25, x = -150, y = 48, z = -120, f = 0, talk = "cinder.talk_neighbour", name = "cinder.neighbour_name" },
    -- T3
    { id = "watcher", char = 16, x = 60, y = 72, z = -440, f = 180, talk = "cinder.talk_watcher", name = "cinder.watcher_name" },
    { id = "keeper", char = 18, x = -80, y = 72, z = -416, f = 90, talk = "cinder.talk_keeper", name = "cinder.keeper_name" },
  },
  triggers = {
    { id = "rs_camp_in", x = -132, y = 24, z = 96, w = 14, d = 44, script = "research.camp_in", walkIn = true, when = { credits = true } }, -- legends30: the camp's scene
    { id = "rs_board_look", x = -96, y = 24, z = 74, w = 12, d = 18, script = "research.board", uxHint = { icon = "hand" }, when = { credits = true } }, -- legends30
    { id = "rs_scope_look", x = -10, y = 24, z = 82, w = 16, d = 10, script = "research.scope", uxHint = { icon = "hand" } }, -- legends30
    { id = "raid_beacon_use", x = 64, y = 24, z = 96, w = 22, d = 10, script = "raid.beacon", uxHint = { icon = "hand" }, when = { credits = true } }, -- legends31: the RAID BEACON (its lobby)
    -- the VIEWPOINT (T3, by the rail): look up at the volcano
    { id = "viewpoint", x = 80, y = 72, z = -470, w = 30, d = 8, h = 20, script = "cinder.viewpoint" },
    -- PELL's survey stakes, one on each tier (HM05 quest, shown while it asks for them)
    { id = "stake1", x = 232, y = 0, z = 250, w = 16, d = 12, script = "hm_rock_climb.stake1", when = stakeUp(1) },
    { id = "stake2", x = 268, y = 24, z = 90, w = 16, d = 12, script = "hm_rock_climb.stake2", when = stakeUp(2) },
    { id = "stake3", x = 160, y = 72, z = -296, w = 16, d = 12, script = "hm_rock_climb.stake3", when = stakeUp(3) },
  },
  finds = { -- hidden items (road/RoadFinds' A press: the spot within 12 u)
    { id = "cs_pp_up", x = 288, z = 56, item = 69, hidden = true },           -- T1, past the smith (PP UP)
    { id = "cs_rare_candy", x = 280, z = -150, item = 68, hidden = true },    -- T2, over the bridge
    { id = "cs_max_ether", x = 270, z = -330, item = 35, hidden = true },     -- T3, over the bridge
  },
  doors = {
    -- the road gate (the R5 turn-off): its entry on the road is set by plus/town/TownLink when the content loads
    { id = "to_road", x = -190, y = 0, z = 376, r = 12, to = { room = "plus:road_r5", entry = 1 } },
    -- plus13: EMBER CAVE, the dark mouth in the crag over T3 (four rooms down to the INNER VOLCANO)
    { id = "to_cave", x = -120, y = 72, z = -474, r = 10, to = { room = "plus:cinder_cave1", entry = 1 } },
  },
}
