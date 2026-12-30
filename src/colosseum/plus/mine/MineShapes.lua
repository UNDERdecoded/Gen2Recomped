-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ CPLUS-MINE-2 (cpmine2, user 2026-12-26): THE BRIGHTVEIN's cave plans (chapter I9; quests/i9.lua). Merged into
-- legends/LegendShapeRooms (one tagged line, as league/LeagueShapes) and cut by polish/PolishShape.cave: the floor is the
-- union of winding PATHS (points + widths), CHAMBERS, NOOKS, minus standing PILLARS; the rock outside it is the collision and
-- is drawn as one sculpted surface (polish/PolishSculpt), so the walls are curved and the collision follows them.
-- USER 2026-12-26: "Make sure the mine is multiple rooms and maze like tunnels don't just make it square rooms, make sure it's
-- highly detailed, polished and not cluttered" -> every level is several rooms joined by branching drifts: forks, a loop
-- round a rock island, dead ends that hold an optional item, a raised ledge, squeezes opening into caverns; each branch has a
-- landmark (a lantern, the headframe, the cart dock, the lamp room) so the maze stays readable.
-- The camera rule of the shaped caves (league/LeagueShapes CAM: polish13's frame rule, build-right c SOUTH). Pure data.
local M = {}
local CAM = { sculpt = { over = 2 }, rise = 0.1, camCut = { h = 12 } }
local function spec(t) for k, v in pairs(CAM) do if t[k] == nil then t[k] = v end end; return t end

-- THE CLAIM YARD (plus:i9_claim): the box canyon's head - in from R16 (south) across the yard to the ADIT under the
-- HEADFRAME (north); the fake SURVEY OFFICE in its west bay; the ORE BINS' loop east round a rock island with the raised
-- LOADING TERRACE (14) and its ramp; the conveyor gantry running INTO the rock beside the adit.
M["plus:i9_claim"] = spec({
  keepProps = { "^cy_" },
  cave = { cell = 12, wallH = 110, seed = 901, rough = 0.42, jag = { amp = 14, scale = 36 }, lip = { 0.25, 0.55 },
    paths = {
      { pts = { { 0, 300 }, { 0, 220 }, { 10, 110 }, { -10, 0 }, { 10, -120 }, { 0, -230 }, { 0, -325 } }, w = { 70, 150, 200, 210, 180, 120, 60 } },
      { pts = { { -10, 60 }, { -110, 50 }, { -190, 20 } }, w = { 90, 80, 70 } },                                         -- the survey office's bay
      { pts = { { 20, -20 }, { 120, -50 }, { 180, -130 }, { 130, -210 }, { 40, -200 } }, w = { 80, 74, 70, 70, 74 } },   -- the ore bins' loop
    },
    chambers = { { -185, 20, 62 }, { 0, 40, 120 } },
    nooks = { { -95, 180, 24 }, { 95, 150, 22 }, { -85, -200, 20 }, { 128, 40, 20 }, { -115, -60, 18 } },   -- (each bites into a drift's edge: reachable)
    pillars = { { 110, -130, 28 }, { -80, -130, 16 }, { 90, 190, 12 }, { -60, 200, 10 } },
    levels = { { circle = { 180, -140, 44 }, h = 14 } },
  },
  ramps = { { 120, -175, 140, -135, 0, 14, axis = "x" } },
})

-- B1 THE OLD WORKINGS (plus:i9_drifts): the old timbered drifts. In from the adit (south) - a WEST FORK to a caved stope
-- (a cracked wall: ROCK SMASH, an optional find) - the CART DOCK chamber (the ore cart, the brake, the ROUTE BOARD) - the
-- EAST LOOP round a rock island (Lisk around its corner) - the HAULAGE LINE north past three POINTS levers and two dead-end
-- SIDINGS (buffers) to the timber BARRICADE (the runaway cart breaks it) - the UPPER DRIFT, a raised ledge (18) behind the
-- STAIR GATE that the WEIGHT PLATE opens (STRENGTH: push the old handcar onto it).
M["plus:i9_drifts"] = spec({
  keepProps = { "^dr_" },
  cave = { cell = 10, wallH = 90, seed = 902, rough = 0.4, jag = { amp = 11, scale = 30 }, lip = { 0.25, 0.55 },
    keep = { { -10, -340, 10, -60 } },  -- the haulage line's spine
    paths = {
      { pts = { { 0, 300 }, { 0, 230 }, { -40, 160 }, { -20, 90 }, { 40, 30 }, { 60, -20 } }, w = { 60, 70, 64, 60, 70, 90 } },       -- the adit drift
      { pts = { { -40, 160 }, { -130, 150 }, { -200, 110 }, { -240, 40 } }, w = { 54, 50, 50, 46 } },                                   -- WEST FORK -> the caved stope
      { pts = { { 60, -20 }, { 150, 40 }, { 225, 0 }, { 215, -90 }, { 140, -110 }, { 80, -80 } }, w = { 60, 56, 56, 56, 56, 60 } },    -- EAST LOOP
      { pts = { { 60, -20 }, { 30, -90 }, { 0, -150 }, { -10, -230 }, { 0, -300 }, { 0, -350 } }, w = { 80, 64, 60, 60, 64, 56 } },     -- the HAULAGE LINE
      { pts = { { 20, -110 }, { -80, -120 }, { -160, -140 } }, w = { 44, 40, 38 } },                                                    -- siding 1 (buffer)
      { pts = { { -8, -200 }, { -100, -230 }, { -150, -270 } }, w = { 40, 38, 36 } },                                                   -- siding 2 (buffer)
      { pts = { { 140, -110 }, { 170, -170 }, { 200, -230 } }, w = { 50, 50, 50 } },                                                    -- the stair up to the UPPER DRIFT
      { pts = { { 92, -84 }, { 96, -170 } }, w = { 56, 52 } },                                                                           -- the handcar's lane to the WEIGHT PLATE
    },
    chambers = { { 70, -20, 80 }, { 210, -240, 56 } },
    nooks = { { -258, 10, 26 }, { -170, -150, 18 }, { -160, -282, 18 }, { 240, 30, 16 }, { -44, 226, 18 }, { 120, 120, 14 } },
    pillars = { { 150, -40, 30 }, { -110, 90, 16 }, { 60, -180, 14 }, { -60, -290, 12 }, { 20, 180, 10 } },
    levels = { { circle = { 210, -240, 58 }, h = 18 } },
  },
  ramps = { { 178, -196, 206, -176, 0, 18, axis = "z" } },
})

-- B1 THE HAULAGE DRIFT (plus:i9_haulage): pitch dark (FLASH; or the junction lamps' pools). In through the broken barricade
-- (south) - JUNCTION WEST and the LAMP ROOM (Olin, the first-aid box, the lamp-man's board) - JUNCTION MIDDLE in the wide GUARD
-- CAVERN - JUNCTION EAST, a dead end under the unshored roof (a hidden find) - north through a RUBBLE squeeze (ROCK SMASH) to the
-- INCLINE chamber: the cage lift down to B2 behind its gate, opened by a boulder on the old weight plate (STRENGTH).
M["plus:i9_haulage"] = spec({
  keepProps = { "^hl_" },
  cave = { cell = 10, wallH = 90, seed = 903, rough = 0.44, jag = { amp = 12, scale = 30 }, lip = { 0.25, 0.55 },
    paths = {
      { pts = { { 0, 300 }, { 20, 210 }, { -40, 150 }, { -60, 120 } }, w = { 60, 64, 60, 70 } },                                         -- the drift in
      { pts = { { -60, 120 }, { -140, 140 }, { -200, 140 } }, w = { 56, 56, 60 } },                                                       -- to the LAMP ROOM
      { pts = { { -60, 120 }, { -20, 40 }, { 20, -20 }, { 40, -60 } }, w = { 60, 70, 90, 90 } },                                          -- to the GUARD CAVERN
      { pts = { { 40, -60 }, { 140, -70 }, { 210, -140 } }, w = { 70, 60, 60 } },                                                         -- to JUNCTION EAST
      { pts = { { 210, -140 }, { 245, -60 }, { 240, 10 } }, w = { 46, 42, 40 } },                                                         -- the unshored dead end
      { pts = { { 210, -140 }, { 160, -220 }, { 110, -240 }, { 40, -270 }, { -40, -280 } }, w = { 60, 54, 50, 70, 90 } },                 -- the rubble squeeze -> the incline
      { pts = { { -40, -280 }, { 0, -320 }, { 0, -352 } }, w = { 90, 70, 56 } },
    },
    chambers = { { -200, 140, 64 }, { 10, -40, 110 }, { -40, -285, 74 } },
    nooks = { { 240, 20, 20 }, { -230, 70, 16 }, { 100, 20, 18 }, { -110, -120, 16 }, { 100, 230, 14 }, { -150, -230, 16 } },
    pillars = { { 30, -30, 22 }, { -120, 40, 16 }, { 150, -150, 14 }, { 100, 120, 14 }, { -90, -200, 12 } },
  },
})

-- cpmine3: B2 THE GLOWING GALLERIES (plus:i9_galleries): the cage-lift LANDING (south) - the SUNSHAFT CHAMBER (west, the lens)
-- - THE PRISM ROAD, four winding drifts that follow the beam's legs (east from the shaft, north, east, north, west) through the
-- great GALLERY round its rock island - the SEAL's passage north; a cracked squeeze east (ROCK SMASH) to the SINGING GROTTO
-- and the crystal-walled bonus nook behind it; a west dead end under the unlit crystals (a FLASH find); a dead-end nook by the
-- landing. The beam's legs keep 30+ u of floor each side (its path must not cross rock: GymMech14.trace).
M["plus:i9_galleries"] = spec({
  keepProps = { "^gl_" },
  cave = { cell = 10, wallH = 110, seed = 904, rough = 0.45, jag = { amp = 13, scale = 32 }, lip = { 0.25, 0.55 },
    keep = { { -200, 116, -30, 144 }, { -54, -60, -26, 140 }, { -50, -64, 130, -36 }, { 106, -210, 134, -40 }, { 10, -214, 130, -186 } },  -- the beam's legs
    paths = {
      { pts = { { 0, 300 }, { 0, 240 }, { -10, 190 }, { -30, 140 } }, w = { 60, 80, 70, 80 } },                          -- the landing drift
      { pts = { { -30, 140 }, { -120, 135 }, { -210, 130 } }, w = { 80, 80, 90 } },                                        -- leg 1 west to the SUNSHAFT
      { pts = { { -40, 130 }, { -54, 60 }, { -36, -10 }, { -40, -50 } }, w = { 80, 74, 70, 90 } },                          -- leg 2 north
      { pts = { { -40, -50 }, { 40, -62 }, { 120, -50 } }, w = { 90, 80, 100 } },                                           -- leg 3 east
      { pts = { { 120, -50 }, { 134, -130 }, { 120, -200 } }, w = { 100, 80, 90 } },                                        -- leg 4 north
      { pts = { { 120, -200 }, { 70, -208 }, { 20, -200 } }, w = { 90, 80, 90 } },                                          -- leg 5 west to the SEAL
      { pts = { { 20, -200 }, { 20, -260 }, { 20, -300 } }, w = { 90, 70, 56 } },                                           -- the SEAL's passage
      { pts = { { -10, 190 }, { 80, 180 }, { 160, 140 }, { 210, 110 } }, w = { 56, 48, 60, 70 } },                          -- the squeeze east -> SINGING GROTTO
      { pts = { { 210, 110 }, { 252, 72 }, { 276, 52 } }, w = { 50, 44, 40 } },                                             -- the bonus nook (behind the crystal wall)
      { pts = { { -36, -10 }, { -130, -30 }, { -200, -88 } }, w = { 52, 46, 44 } },                                         -- the west dead end (FLASH find)
      { pts = { { 0, 240 }, { 60, 250 }, { 98, 224 } }, w = { 44, 40, 36 } },                                               -- the landing's dead-end nook
    },
    chambers = { { -200, 130, 84 }, { 40, -125, 86 }, { 210, 110, 68 }, { 0, 268, 46 } },
    nooks = { { -252, 186, 20 }, { 100, 222, 18 }, { -208, -96, 22 }, { 282, 48, 20 }, { -110, 70, 16 }, { 160, -250, 16 } },
    pillars = { { 40, -128, 28 }, { -150, 184, 14 }, { 70, 120, 12 }, { -100, -80, 12 } },
  },
})

-- cpmine3: B2 THE FAR GALLERY (plus:i9_gallery2): in through the SEAL (south) - the FOSSIL SEAM west (MAEVE, behind a cracked
-- wall: ROCK SMASH) - north up the RIG LEDGE (the parked harvest rig blocks it) with the COUNTERWEIGHT SPUR east (STRENGTH: the
-- empty ore cart onto the plate) - the FLOODED SEAM right across the cavern (SURF; a rock islet with a find, two rock stacks in
-- the water) - the far bank and the B3 cage lift; an east dead end off the ledge (a hidden find).
M["plus:i9_gallery2"] = spec({
  keepProps = { "^g2_" },
  sculpt = { over = -1, zoomH = 40 }, camCut = { h = 9 }, -- cpmine8: build-right c SOUTH MED (17 rows): the camera-side rock lower (default cam < 12 u over Wes, zoom cam band < 13 %) (m8d: over 2 left 10 def-cam rows at 13 u)
  cave = { cell = 10, wallH = 110, seed = 905, rough = 0.45, jag = { amp = 13, scale = 32 }, lip = { 0.25, 0.55 },
    -- cpmine5: THE SLUICE CROSSING's push lanes stay clean floor (the trench column x 0 + the shore row z -78 from the bay)
    keep = { { -14, -212, 14, -20 }, { -252, -92, 10, -22 }, { 0, -66, 108, -42 } },
    paths = {
      { pts = { { 0, 300 }, { 0, 240 }, { 10, 190 } }, w = { 60, 80, 90 } },                                               -- in from the SEAL
      { pts = { { -150, -70 }, { -60, -74 }, { 0, -80 } }, w = { 60, 60, 70 } },                                           -- cpmine5: the near shore -> the SPILL BAY
      { pts = { { 10, 190 }, { -110, 170 }, { -200, 120 }, { -240, 50 } }, w = { 60, 54, 56, 60 } },                         -- the FOSSIL SEAM (west)
      { pts = { { 10, 190 }, { 30, 120 }, { 30, 40 }, { 40, -40 }, { 0, -90 } }, w = { 80, 70, 64, 70, 90 } },               -- the RIG LEDGE (north; straight at the rig)
      { pts = { { 40, 140 }, { 150, 140 }, { 150, 40 } }, w = { 50, 50, 48 } },                                             -- the COUNTERWEIGHT SPUR
      { pts = { { -260, -150 }, { 0, -140 }, { 260, -150 } }, w = { 110, 130, 110 } },                                      -- the FLOODED SEAM
      { pts = { { 0, -140 }, { 0, -220 }, { 0, -300 } }, w = { 100, 90, 60 } },                                             -- the far bank -> the B3 lift
      { pts = { { 40, -40 }, { 140, -60 }, { 200, -30 } }, w = { 50, 44, 40 } },                                            -- the east dead end
    },
    chambers = { { 0, 200, 70 }, { -220, 70, 62 }, { 0, -255, 62 }, { 40, 10, 44 }, { -206, -70, 54 } }, -- cpmine5: + the SPILL BAY (west of the shore)
    nooks = { { -254, 30, 20 }, { 206, -28, 18 }, { 160, 30, 16 }, { -90, 200, 16 }, { 70, -250, 16 } },
    pillars = { { -60, 120, 14 }, { 100, 190, 12 }, { 150, -146, 16 }, { -84, -170, 12 } },
  },
})

-- cpmine4: B3 THE DROWNED SEAM (plus:i9_seam): off the cage lift (south LANDING) - the JUNCTION - west to the SUMP chamber (its
-- far passage drowned: the hand pump drains it) and on to the GENERATOR nook; north up THE DROWNED DRIFT (flooded until the
-- generator powers the drift pumps) to the chasm under the ORE CRANE (its girder bridges the chasm) and the LIFT chamber down
-- to the refinery; east through a RUBBLE squeeze (ROCK SMASH) to the MINERS' CAMP (REN + GUS: the guarded rest point) and the
-- FLOODED STOPE beyond (SURF: an islet find); a loop round the junction's pillar; a caved dead end by the landing (a find).
M["plus:i9_seam"] = spec({
  keepProps = { "^sm_" },
  cave = { cell = 10, wallH = 100, seed = 906, rough = 0.44, jag = { amp = 12, scale = 30 }, lip = { 0.25, 0.55 },
    keep = { { -36, -186, 36, 40 } },  -- the drift + the chasm crossing stay one clean lane (the tide box and the crane's gap)
    paths = {
      { pts = { { 0, 300 }, { 0, 250 }, { -14, 196 }, { 6, 150 } }, w = { 60, 80, 70, 80 } },                                   -- the landing drift
      { pts = { { 6, 150 }, { -90, 140 }, { -170, 120 } }, w = { 66, 62, 74 } },                                                   -- west to the SUMP
      { pts = { { -14, 196 }, { -80, 190 }, { -120, 160 } }, w = { 46, 42, 46 } },                                                 -- the loop round the pillar
      { pts = { { -220, 80 }, { -236, 10 }, { -236, -50 }, { -236, -90 } }, w = { 56, 56, 54, 60 } },                               -- the SUMP's drowned passage -> GENERATOR
      { pts = { { 6, 150 }, { 10, 60 }, { -8, -30 }, { 0, -120 } }, w = { 70, 66, 64, 70 } },                                      -- THE DROWNED DRIFT (north)
      { pts = { { 0, -120 }, { 0, -168 }, { 0, -200 } }, w = { 70, 66, 90 } },                                                     -- the chasm crossing
      { pts = { { -110, -132 }, { -40, -132 } }, w = { 36, 36 } },                                                                  -- the crane's west pocket (spoil)
      { pts = { { 40, -132 }, { 110, -132 } }, w = { 36, 36 } },                                                                    -- the crane's east pocket (siding)
      { pts = { { 0, -210 }, { 0, -270 }, { 0, -310 } }, w = { 90, 70, 56 } },                                                     -- the LIFT chamber
      { pts = { { 6, 150 }, { 100, 128 }, { 180, 96 } }, w = { 56, 46, 56 } },                                                     -- east: the rubble squeeze
      { pts = { { 180, 96 }, { 236, 20 }, { 226, -70 }, { 196, -130 } }, w = { 56, 60, 70, 80 } },                                  -- the MINERS' CAMP -> the FLOODED STOPE
      { pts = { { 0, 250 }, { 80, 262 }, { 120, 236 } }, w = { 40, 36, 32 } },                                                     -- the caved dead end
    },
    chambers = { { 0, 252, 50 }, { -180, 120, 76 }, { -238, -100, 46 }, { 196, 96, 56 }, { 190, -150, 78 }, { 0, -236, 70 } },
    nooks = { { 124, 232, 18 }, { -118, -132, 20 }, { 118, -132, 20 }, { 60, 100, 16 }, { -270, 150, 18 }, { 250, 40, 16 } },
    pillars = { { -60, 168, 16 }, { 140, -20, 14 }, { -120, 60, 12 } },
  },
})

-- cpmine4: B4 THE WORKS - THE PRESS HALL (plus:i9_press): the cave cut square and panelled, but the rock still shows between
-- the panels. In from the lift (south) - the great PRESS HALL (the inversion press west, the conveyor fed from the east) - the
-- EAST DRIFT to the CONVEYOR HEAD (the stop lever) - the PIPE GALLERY, a winding service maze north-west with the two COOLANT
-- JUNCTIONS, a loop and a dead end - the north passage to the cradles; a short south-west spur to the press operators' bay.
M["plus:i9_press"] = spec({
  keepProps = { "^pr_" },
  cave = { cell = 10, wallH = 110, seed = 907, rough = 0.3, jag = { amp = 8, scale = 34 }, lip = { 0.25, 0.55 },
    paths = {
      { pts = { { 0, 300 }, { 0, 250 }, { 10, 190 }, { 0, 140 } }, w = { 60, 80, 76, 90 } },                                       -- the landing drift
      { pts = { { 60, 40 }, { 150, 60 }, { 220, 40 } }, w = { 60, 56, 70 } },                                                        -- the EAST DRIFT -> the conveyor head
      { pts = { { -110, -40 }, { -190, -60 }, { -240, -120 }, { -200, -190 }, { -120, -220 }, { -60, -200 } }, w = { 50, 46, 46, 46, 46, 50 } }, -- the PIPE GALLERY
      { pts = { { -240, -120 }, { -260, -40 }, { -250, 40 } }, w = { 40, 38, 40 } },                                                 -- the gallery's dead end (a hidden find)
      { pts = { { -200, -190 }, { -150, -140 }, { -110, -40 } }, w = { 36, 34, 40 } },                                               -- the loop's inner cut
      { pts = { { 0, -80 }, { 0, -200 }, { 0, -300 } }, w = { 70, 64, 56 } },                                                        -- the north passage
      { pts = { { -60, -200 }, { 0, -200 } }, w = { 46, 50 } },
      { pts = { { -60, 150 }, { -150, 170 }, { -200, 150 } }, w = { 46, 44, 50 } },                                                  -- the operators' bay
    },
    chambers = { { 0, 30, 126 }, { 222, 40, 56 }, { 0, 252, 48 }, { -204, 150, 46 } },
    nooks = { { -252, 50, 18 }, { 250, 90, 16 }, { 120, -60, 18 }, { -120, -250, 16 }, { 90, 200, 14 } },
    pillars = { { -170, -120, 22 }, { 80, -40, 12 }, { -80, 100, 12 } },
  },
})

-- cpmine4: B4 THE WORKS - THE CRADLE HALL (plus:i9_cradles): in from the press hall (south) - the CRADLE HALL, two rows of
-- dosing cradles under violet light - the VAT GALLERY west - the DISPATCH OFFICE east (the board, the ledger) - the north
-- DESCENT to the Heartvein behind the works' blast door; a dead-end cable run north-east (a find).
M["plus:i9_cradles"] = spec({
  keepProps = { "^cr_" },
  cave = { cell = 10, wallH = 110, seed = 908, rough = 0.3, jag = { amp = 8, scale = 34 }, lip = { 0.25, 0.55 },
    paths = {
      { pts = { { 0, 300 }, { 0, 240 }, { -10, 170 } }, w = { 60, 76, 80 } },
      { pts = { { -80, 40 }, { -170, 20 }, { -230, -30 } }, w = { 60, 56, 64 } },                                                    -- the VAT GALLERY
      { pts = { { 80, 30 }, { 170, 10 }, { 220, -20 } }, w = { 56, 50, 60 } },                                                       -- the DISPATCH OFFICE
      { pts = { { 0, -60 }, { -20, -160 }, { 10, -240 }, { 0, -300 } }, w = { 70, 60, 60, 56 } },                                   -- the DESCENT
      { pts = { { 10, -240 }, { 110, -250 }, { 180, -210 } }, w = { 36, 34, 36 } },                                                  -- the cable run (dead end)
    },
    chambers = { { 0, 50, 116 }, { -230, -30, 56 }, { 222, -20, 52 } },
    nooks = { { 184, -206, 18 }, { -260, 40, 16 }, { 250, 40, 14 }, { 90, 200, 14 } },
    pillars = { { -110, -80, 12 }, { 110, -90, 12 } },
  },
})

-- cpmine4: B5 THE HEARTVEIN (plus:i9_heart): a cathedral geode. In from the descent (south) down a winding gallery past two
-- crystal side chambers - the HEART chamber: the HEARTSTONE in the middle, the ring of six emitters round it, CAIRN's catwalk
-- north; the ore-cart siding north-east where the escape starts.
M["plus:i9_heart"] = spec({
  keepProps = { "^ht_" },
  sculpt = { over = 2, zoomH = 40 }, camCut = { h = 9 }, -- cpmine8: build-right c SOUTH MED (~23 zoom-cam rows): the camera-side rock lower (m8d: zoomH 44 left one row at 13 %)
  cave = { cell = 12, wallH = 150, seed = 909, rough = 0.46, jag = { amp = 14, scale = 40 }, lip = { 0.25, 0.55 },
    paths = {
      { pts = { { 0, 300 }, { -30, 240 }, { 20, 180 }, { -10, 120 } }, w = { 60, 66, 70, 80 } },                                    -- the winding way in
      { pts = { { -30, 240 }, { -130, 220 }, { -180, 180 } }, w = { 44, 40, 46 } },                                                  -- a crystal side chamber (west)
      { pts = { { 20, 180 }, { 120, 190 }, { 180, 150 } }, w = { 44, 40, 46 } },                                                     -- a crystal side chamber (east)
      { pts = { { 140, -140 }, { 220, -200 }, { 250, -260 } }, w = { 56, 56, 60 } },                                                 -- the ore-cart siding
    },
    chambers = { { 0, -40, 170 }, { -186, 176, 44 }, { 186, 146, 44 }, { 250, -262, 50 } },
    nooks = { { -150, -180, 20 }, { 160, 60, 18 }, { -200, 30, 18 } },
    pillars = { { -120, 60, 14 }, { 110, -10, 12 } },
  },
})

-- cpmine7: THE ESCAPE (plus:i9_escape): the haulage line out of the collapsing Heartvein - one long serpentine rail drift,
-- four switchback passes up to the portal (south, +z) and the sunset. Ride-only (mine/MineCart7 drives the cart along
-- paths[1]; no door, no walking): the twin-track bed is as wide as the lean (MineCart7.LANE).
M["plus:i9_escape"] = spec({
  keepProps = { "^es_" },
  sculpt = { over = 2, zoomH = 40 }, -- cpmine8: build-right c SOUTH MED (zoom-cam rows at 50 u over Wes)
  cave = { cell = 12, wallH = 120, seed = 917, rough = 0.36, jag = { amp = 10, scale = 36 }, lip = { 0.25, 0.55 },
    paths = {
      { pts = { { 250, -300 }, { 200, -250 }, { 0, -240 }, { -200, -250 }, { -260, -200 }, { -250, -130 }, { -180, -100 },
          { 0, -90 }, { 180, -80 }, { 255, -30 }, { 250, 40 }, { 180, 70 }, { 0, 70 }, { -180, 80 }, { -255, 130 }, { -250, 200 },
          { -180, 240 }, { 0, 240 }, { 120, 250 }, { 165, 280 }, { 178, 306 } },
        w = { 70, 64, 62, 64, 72, 72, 66, 62, 64, 72, 72, 66, 62, 64, 72, 72, 66, 62, 64, 70, 76 } },
    },
    chambers = { { 250, -290, 44 } },
    nooks = { { 0, -270, 14 }, { 0, 100, 14 }, { -234, -262, 18 }, { -230, 80, 18 } }, -- (the outer rail of two bends)
  },
})

return M
