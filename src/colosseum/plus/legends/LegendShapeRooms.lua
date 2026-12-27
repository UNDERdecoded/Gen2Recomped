-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LEGENDS round 12: the SHAPE SPECS of the legends rooms (read by legends/LegendShape; the builder is POLISH's
-- polish/PolishShape - COLOSSEUM_PLUS.md 23). One block per room: the organic floor (outline / winding passages /
-- chambers / nooks / rock pillars / a jagged edge), raised levels and their steps. Every door, trigger, entry, person,
-- obstacle and building footprint is kept open by LegendShape itself. Coordinates are the room's own (x east, z south;
-- the default camera looks north). Pure data (plain Lua tables; no love.*).
local M = {}

-- ---- plus:i5_ridge --------------------------------------------------------------------------------------------
M["plus:i5_ridge"] = (function()
-- ECHO RIDGE (legends13: the density pass - COLOSSEUM_PLUS.md 22's wild line): a winding valley trail pinched between rock
-- shoulders, the meadow broken into small bays (the wild POKeMON's grass south-west and north-east), outcrops left
-- standing, a raised KNOLL terrace (west, steps up from the trail), the gap behind the camera filled with rock
return {
  drop = { "l11_29" },  -- (a flat piece the relief pokes through: POLISH audit b FLAT)
  camCut = { h = 12 },
  caves = { { wscale = 0.56, z1 = 236, cell = 12, wallH = 46, seed = 21, rough = 0.4, jag = { amp = 10, scale = 34 }, lip = { 0.28, 0.6 },
    paths = {
      { pts = { { 0, 250 }, { -14, 190 }, { -34, 130 }, { -6, 70 }, { 8, 20 }, { 0, -40 }, { -24, -110 }, { 6, -190 }, { 0, -300 } },
        w = { 90, 100, 96, 92, 96, 70, 96, 92, 80 } },
      { pts = { { -30, 140 }, { -72, 132 }, { -120, 96 }, { -150, 56 } }, w = { 72, 70, 66, 60 } },        -- cairn 1, Tobin's page
      { pts = { { -4, 74 }, { 40, 110 }, { 84, 84 }, { 110, 80 } }, w = { 66, 70, 66, 40 } },           -- the hiker, the gully
      { pts = { { -24, -110 }, { -62, -120 }, { -110, -176 }, { -124, -206 } }, w = { 74, 72, 68, 64 } }, -- the climber, CASS
      { pts = { { 4, -170 }, { 44, -150 }, { 76, -160 } }, w = { 66, 60, 56 } },                         -- cairn 2
      { pts = { { -60, 100 }, { -100, 30 } }, w = 52 },                                                  -- up to the knoll
      { pts = { { -24, 180 }, { -90, 190 }, { -150, 190 } }, w = { 60, 60, 66 } },                       -- the south-west grass (wild)
      { pts = { { 76, -160 }, { 110, -176 }, { 140, -180 } }, w = { 56, 64, 70 } },                      -- the north-east grass (wild)
      { pts = { { 110, 80 }, { 140, 76 }, { 166, 92 } }, w = { 40, 44, 48 } },                           -- LARK's ledge (SQ32)
      { pts = { { -110, 96 }, { -150, 60 } }, w = 40 },
      { pts = { { 0, -80 }, { 44, -86 } }, w = 40 },                                                     -- the rangers' aid box (north)
    },
    chambers = { { 4, 196, 46 }, { 160, 82, 32 }, { -150, 60, 28 }, { -66, -124, 34 }, { 68, -160, 28 }, { -100, 10, 38 },
      { -150, 190, 28 }, { 140, -180, 36 } },
    nooks = { { 70, 176, 16 }, { 64, 30, 14 }, { -56, -14, 14 }, { 50, -234, 14 }, { -64, -254, 14 }, { 120, 122, 12 } },
    pillars = { { -36, 60, 11 }, { 34, -116, 10 }, { -84, -168, 9 }, { 30, 160, 9 }, { -166, 210, 7 }, { 156, -160, 8 } },
    levels = { { circle = { -104, 4, 34 }, h = 10 } },
  }, { z0 = 236, z1 = 330, cell = 12, wallH = 16, seed = 22, rough = 0.5, jag = { amp = 8, scale = 26 }, lip = { 0.5, 0.8 } } },  -- (the band behind the camera: low scree, so the zoomed camera is not pulled in)
  ramps = { { -96, 36, -70, 60, 10, 0, axis = "z" } },
}
end)()

-- ---- plus:i5_vista --------------------------------------------------------------------------------------------
M["plus:i5_vista"] = (function()
-- THE OVERLOOK (legends13: the density pass - COLOSSEUM_PLUS.md 22's wild line): the saddle's trail climbs between rock
-- flanks to a lookout knob at the open lip (north, the far country below stays in view); the spring bay in the east rock
-- (PHANPY), the west grass bay (the wild POKeMON), TOBIN's third page in a cleft north-west, the band behind the camera
-- low scree
return {
  camCut = { h = 12 },
  caves = { { wscale = 0.86, z0 = -260, z1 = 236, x0 = -192, x1 = 192, cell = 12, wallH = 44, seed = 33, rough = 0.4, jag = { amp = 10, scale = 34 }, lip = { 0.28, 0.6 },
    paths = {
      { pts = { { 0, 250 }, { 14, 190 }, { 36, 130 }, { 6, 70 }, { -20, 20 }, { -6, -40 }, { 4, -120 }, { 0, -214 } }, w = { 48, 52, 50, 50, 54, 60, 54, 64 } },
      { pts = { { 10, -110 }, { 80, -104 }, { 130, -116 } }, w = { 40, 42, 46 } },     -- the spring bay (PHANPY)
      { pts = { { -16, 40 }, { -84, 56 }, { -140, 60 } }, w = { 42, 46, 52 } },        -- the west grass (wild)
      { pts = { { -6, -180 }, { -96, -194 }, { -170, -180 } }, w = { 36, 34, 36 } },   -- the cleft (TOBIN's third page)
      { pts = { { -6, -50 }, { -40, -60 } }, w = 40 },                                 -- KETT's stand
      { pts = { { 14, 190 }, { 44, 186 } }, w = 30 },                                  -- the rangers' aid box
    },
    chambers = { { 0, -222, 38 }, { 130, -128, 26 }, { -140, 62, 26 } },
    nooks = { { 60, 120, 12 }, { -60, 120, 12 }, { 56, 20, 12 }, { -60, -120, 12 }, { 60, -170, 12 } },
    pillars = { { 40, -230, 9 }, { -40, -224, 8 }, { 34, 96, 8 }, { -140, 74, 6 } },
    levels = { { circle = { 0, -236, 20 }, h = 8 } },   -- the lookout's stone knob at the lip
  }, { z0 = 236, z1 = 300, x0 = -192, x1 = 192, cell = 12, wallH = 16, seed = 34, rough = 0.5, jag = { amp = 8, scale = 26 }, lip = { 0.5, 0.8 } } },
  ramps = { { -12, -218, 12, -206, 8, 0, axis = "z" } },
}
end)()

-- ---- plus:i6_yard ---------------------------------------------------------------------------------------------
M["plus:i6_yard"] = (function()
-- THE RELAY YARD: a compound dug into the mesa's foot - the service track winds in between sandstone BERMS and outcrops,
-- the station's forecourt, the parts bay west, the loading ledge east behind its catwalk; a raised LOADING DOCK (west,
-- steps) and the mast's PLINTH beside the station
return {
  keepProps = { "^y[wen]_[ws]%d", "^y_mast", "^y_dish1" },
  cave = { wscale = 0.85, z0 = -232, z1 = 230, cell = 12, wallH = 56, seed = 44, rough = 0.3, jag = { amp = 10, scale = 36 }, lip = { 0.3, 0.62 },
    outline = { { -110, -164 }, { 110, -164 }, { 104, -130 }, { 70, -110 }, { 60, -40 }, { 84, 10 }, { 60, 60 }, { 90, 110 }, { 70, 160 },
      { 40, 236 }, { -40, 236 }, { -60, 170 }, { -100, 130 }, { -170, 110 }, { -176, 30 }, { -130, 0 }, { -110, -50 }, { -160, -80 },
      { -170, -140 }, { -130, -170 } },
    paths = { { pts = { { 60, -40 }, { 100, -70 } }, w = 40 }, { pts = { { 0, 20 }, { 60, 40 }, { 96, 0 } }, w = 56 } },
    chambers = { { 160, -74, 40 }, { -60, 60, 30 } },
    nooks = { { 100, 140, 18 }, { -130, 160, 16 }, { 90, 60, 16 }, { 120, -120, 14 } },
    pillars = { { -40, 120, 12 }, { 30, -60, 9 }, { -96, 70, 10 } },
    levels = { { rect = { -170, -140, -116, -90 }, h = 10 }, { circle = { 90, -190, 22 }, h = 8 } },
  },
  ramps = { { -116, -130, -96, -100, 10, 0, axis = "x" } },
}
end)()

-- ---- plus:i1_trail --------------------------------------------------------------------------------------------
M["plus:i1_trail"] = (function()
-- THE DUST TRAIL (legends13: the density pass - COLOSSEUM_PLUS.md 22's wild line): a dry wash winding between sandstone
-- shoulders, pinched to a real trail - the camp-raider's marks in side bays, the drift across the narrows, the bramble
-- shelf east (SQ08's third page), a raised SHELF of packed earth (west) with steps, the two scrub patches where the wild
-- POKeMON live (west and north-east bays), the gap behind the camera filled with rock
return {
  camCut = { h = 12 },
  caves = { { wscale = 0.5, z1 = 236, cell = 12, wallH = 44, seed = 8, rough = 0.4, jag = { amp = 10, scale = 32 }, lip = { 0.28, 0.6 },
    paths = {
      { pts = { { 0, 250 }, { 16, 190 }, { -10, 120 }, { 20, 50 }, { 0, -40 }, { -30, -110 }, { -10, -190 }, { 0, -300 } },
        w = { 84, 96, 92, 92, 76, 96, 92, 84 } },
      { pts = { { -10, 150 }, { -60, 150 }, { -120, 120 } }, w = { 70, 72, 60 } },   -- DACE's marks, SQ08 page 1
      { pts = { { 20, 80 }, { 80, 92 }, { 110, 90 } }, w = { 64, 64, 44 } },          -- the peon, the brambles
      { pts = { { -30, -110 }, { -64, -112 } }, w = 64 }, { pts = { { -20, -150 }, { -52, -184 } }, w = 60 },
      { pts = { { -20, -110 }, { 60, -120 } }, w = 60 },                             -- SQ08 page 2
      { pts = { { -10, 124 }, { -72, 126 }, { -104, 124 } }, w = { 50, 48, 46 } },    -- up to the shelf
      { pts = { { 0, 4 }, { -80, 10 }, { -150, 26 } }, w = { 50, 50, 60 } },          -- the west scrub (wild), under the shelf
      { pts = { { -10, -190 }, { 70, -190 }, { 140, -180 } }, w = { 56, 56, 64 } },   -- the north-east scrub (wild)
      { pts = { { 110, 90 }, { 150, 70 }, { 180, 50 } }, w = { 40, 40, 44 } },        -- SQ08 page 3 under the brambles
    },
    chambers = { { 4, 196, 44 }, { -66, 150, 30 }, { -60, -180, 30 }, { 64, -124, 26 }, { -150, 32, 34 }, { 140, -180, 38 }, { -104, 72, 28 } },
    nooks = { { 76, 170, 16 }, { -90, 200, 14 }, { 96, -200, 14 }, { -110, -60, 14 }, { 50, -250, 14 } },
    pillars = { { -30, 40, 10 }, { 30, -170, 9 }, { 40, 130, 8 }, { -150, 40, 7 }, { 144, -170, 8 } },
    levels = { { circle = { -104, 70, 26 }, h = 10 } },
  }, { z0 = 236, z1 = 330, cell = 12, wallH = 16, seed = 9, rough = 0.5, jag = { amp = 8, scale = 26 }, lip = { 0.5, 0.8 } } },  -- (the band behind the camera: low scree, so the zoomed camera is not pulled in)
  ramps = { { -116, 84, -92, 112, 10, 0, axis = "z" } },
}
end)()

-- ---- plus:i1_camp ---------------------------------------------------------------------------------------------
M["plus:i1_camp"] = (function()
-- DACE'S CAMP (legends13: the density pass - COLOSSEUM_PLUS.md 22's wild line, walk <= 0.29): a hollow in the rock at the
-- trail's end - the way in squeezes between boulders, a tight camp floor round the fire, the sunken PIT bay west (SQ11's
-- egg), the supply bay east, the raider's raised TARP LEDGE at the back; the dune gap behind the camera is rock now
-- legends13 (POLISH audit c SOUTH at the west edge): the west strip's rock is a LOW shelf (LegendShape `low`)
local SPEC = {
  sculpt = { over = 2 },  -- (polish13 frame rule: the rock in the frame stands only 2 u over the frame's bottom ray)
  rise = 0.1,  -- (POLISH r12 audit c SOUTH: the pit bay's rock rose 23 u over Wes on the camera side at 0.4 and 0.25)
  camCut = { h = 12 },
  caves = { { wscale = 0.86, z0 = -236, z1 = 108, cell = 12, wallH = 50, seed = 5, rough = 0.4, jag = { amp = 10, scale = 30 }, lip = { 0.28, 0.6 },
    paths = {
      { pts = { { 0, 112 }, { 4, 70 }, { -12, 24 }, { 6, -30 }, { 0, -90 }, { 0, -176 } }, w = { 40, 46, 44, 50, 56, 60 } },
      { pts = { { -14, -100 }, { -70, -128 }, { -120, -150 } }, w = { 40, 38, 36 } },   -- the pit bay (SQ11)
      { pts = { { -126, -150 }, { -130, -96 }, { -70, -70 }, { -20, -60 } }, w = { 32, 32, 30, 30 } },   -- legends13: the bay's way round the rock (no dead end with rock on its camera side)
      { pts = { { 12, -96 }, { 60, -100 }, { 54, -150 } }, w = { 40, 36, 32 } },       -- the supply bay (the crate, SQ09)
      { pts = { { -10, 16 }, { -44, 0 } }, w = 34 },                                   -- the lookout's perch
      { pts = { { 4, 70 }, { 50, 66 } }, w = 26 },                                     -- the rangers' aid box
      { pts = { { 20, 20 }, { 90, 36 }, { 150, 30 } }, w = { 30, 34, 40 } },            -- the scrub east (the wild patch)
    },
    chambers = { { 0, -96, 40 }, { -122, -152, 28 }, { 56, -132, 24 } },
    nooks = { { -40, 60, 14 }, { 34, 20, 12 }, { -58, -60, 12 }, { 44, -60, 12 }, { 30, -190, 12 }, { -30, -196, 12 } },
    pillars = { { 26, -84, 7 }, { -96, -126, 6 } },
    levels = { { rect = { -50, -200, 50, -150 }, h = 10 } },
  }, { z0 = 108, z1 = 300, cell = 12, wallH = 16, seed = 6, rough = 0.5, jag = { amp = 8, scale = 26 }, lip = { 0.5, 0.8 } } },  -- (the dune gap behind the camera: low scree, so the zoomed camera is not pulled in)
  ramps = { { -50, -150, -20, -126, 10, 0, axis = "z" } },
}
SPEC.caves[1].low = { { -200, -100, 22 } }  -- (the west strip's rock: a low shelf)
return SPEC
end)()

-- ---- plus:i7_platform -----------------------------------------------------------------------------------------
M["plus:i7_platform"] = (function()
-- THE FREIGHT PLATFORM: the depot sits in a winding cut of red rock - the road comes down a gully into the loaders'
-- yard, rock spurs split the yard into bays (the lamp hut west, the crate bay east on a raised LOADING DOCK with steps),
-- the platform runs between the engine shed and the signal box
return {
  camCut = { h = 12 },
  cave = { z0 = -104, z1 = 236, cell = 12, wallH = 46, seed = 17, rough = 0.3, jag = { amp = 8, scale = 36 }, lip = { 0.3, 0.62 },
    outline = { { -200, -104 }, { 200, -104 }, { 200, 0 }, { 176, 20 }, { 120, 30 }, { 96, 60 }, { 160, 80 }, { 176, 150 }, { 120, 176 },
      { 70, 170 }, { 50, 236 }, { -50, 236 }, { -60, 200 }, { -110, 186 }, { -186, 176 }, { -190, 110 }, { -120, 90 }, { -100, 40 },
      { -150, 20 }, { -200, 10 } },
    nooks = { { 100, 210, 16 }, { -100, 210, 16 }, { 180, 40, 14 }, { -60, 110, 16 } },
    pillars = { { 40, 100, 11 }, { -40, 60, 10 } },
    levels = { { rect = { 100, 96, 176, 150 }, h = 8 } },
  },
  ramps = { { 70, 110, 100, 140, 0, 8, axis = "x" } },
}
end)()

-- ---- plus:lq01_trail ------------------------------------------------------------------------------------------
M["plus:lq01_trail"] = (function()
-- THE FROSTLINE TRAIL: a switchback climb through frozen rock - the trail doubles back between the old spurs, snow
-- bays hold the clues, a frozen spring under its overhang, the boulder in the high narrows, an ice SHELF with steps
return {
  camCut = { h = 12 },
  keepProps = { "^fr_", "^f_spring" },
  caves = { { wscale = 0.72, z1 = 236, cell = 12, wallH = 50, seed = 13, rough = 0.35, jag = { amp = 10, scale = 32 }, lip = { 0.28, 0.6 },
    keep = { { -26, -240, 26, -196 } },   -- the STRENGTH boulder's push cell north of the cleft (one push, 24 u)
    paths = {
      { pts = { { 0, 250 }, { 10, 190 }, { -20, 130 }, { 0, 72 }, { 40, 30 }, { 76, 10 }, { 30, -16 }, { -4, -50 }, { -40, -90 },
        { -100, -112 }, { -60, -150 }, { -10, -170 }, { 0, -190 }, { 30, -224 }, { 90, -256 }, { 90, -300 } },
        w = { 100, 96, 84, 84, 80, 84, 80, 76, 80, 84, 80, 76, 56, 76, 72, 64 } },
      { pts = { { -10, 150 }, { -66, 150 } }, w = 64 }, { pts = { { 0, 150 }, { 60, 130 } }, w = 56 },
    },
    chambers = { { 4, 196, 54 }, { -66, 146, 34 }, { 80, 20, 34 }, { -100, -120, 36 }, { -40, -168, 30 }, { 90, 130, 40 } },
    nooks = { { 100, 170, 20 }, { 110, 60, 18 }, { -120, -10, 18 }, { 120, -140, 18 }, { -110, -240, 16 } },
    pillars = { { 10, 60, 10 }, { -70, -40, 9 } },
    levels = { { circle = { 96, 130, 32 }, h = 8 } },
  }, { z0 = 236, z1 = 330, cell = 12, wallH = 16, seed = 14, rough = 0.5, jag = { amp = 8, scale = 26 }, lip = { 0.5, 0.8 } } },  -- (the band behind the camera: low snowy scree)
  ramps = { { 46, 118, 66, 142, 0, 8, axis = "x" } },
}
end)()

-- ---- plus:lq02_mesa -------------------------------------------------------------------------------------------
M["plus:lq02_mesa"] = (function()
-- WATCHTOWER MESA (legends13: the density pass - COLOSSEUM_PLUS.md 22's wild line; the mesa top was one open board):
-- the three tiers are ROCK now, cut by the relay's light lines (every line a mirror uses stays a clear, walked lane) and
-- the few paths between them - up each tier's ramp, to the trainers, the earth node, the lift, the wild grass bay (T1)
-- and the storm platform under the mast; the band behind the camera is low scree
local function strip(x0, z0, x1, z1) return { math.min(x0, x1) - 14, math.min(z0, z1) - 14, math.max(x0, x1) + 14, math.max(z0, z1) + 14 } end
local LANES = { strip(-180, 60, -20, 60), strip(-20, 60, -20, 0), strip(-20, 0, 150, 0), strip(180, -60, 60, -60), strip(60, -60, 60, -140),
  strip(60, -140, -60, -140), strip(-60, -140, -60, -60), strip(-180, -200, -100, -200), strip(-100, -200, -100, -270),
  strip(-100, -270, 100, -270), strip(100, -270, 100, -200) }
local C = { cell = 12, wallH = 26, rough = 0.45, jag = { amp = 8, scale = 30 }, lip = { 0.3, 0.62 }, keep = LANES,
  paths = {
    -- T0: the door -> the foot -> the first ramp (east); MARTA
    { pts = { { 0, 244 }, { 0, 186 }, { 60, 156 }, { 138, 150 }, { 138, 98 } }, w = { 60, 56, 50, 52, 48 } },
    { pts = { { 0, 190 }, { -60, 180 } }, w = 40 },
    -- T1: the ramp's top -> the first line's sink; the technician; the wild grass bay -> the second ramp (west)
    { pts = { { 138, 96 }, { 150, 50 }, { 150, 0 } }, w = { 50, 46, 40 } },
    { pts = { { 110, 30 }, { 70, 36 } }, w = 40 },
    { pts = { { -20, 30 }, { -100, 30 }, { -132, 4 }, { -132, -42 } }, w = { 46, 52, 46, 44 } },
    -- T2: the ramp's top -> the second technician -> the second line; the earth node (east); the third ramp; the lift
    { pts = { { -132, -44 }, { -120, -96 }, { -60, -100 } }, w = { 46, 44, 40 } },
    { pts = { { 60, -60 }, { 120, -80 }, { 172, -96 } }, w = { 40, 40, 44 } },
    { pts = { { 60, -120 }, { 118, -124 }, { 118, -156 } }, w = { 40, 46, 46 } },
    { pts = { { -120, -110 }, { -150, -130 }, { -172, -146 } }, w = { 40, 40, 44 } },
    -- T3: the ramp's top -> the third line's sink -> the storm platform (LIESEL, the engineer)
    { pts = { { 118, -166 }, { 100, -200 } }, w = 50 },
    { pts = { { 100, -210 }, { 50, -232 }, { 0, -246 } }, w = { 46, 50, 56 } },
  },
  chambers = { { -100, 30, 40 }, { 0, -258, 50 }, { 118, -172, 26 } },
  pillars = {}, nooks = { { -150, 150, 14 }, { 150, 196, 14 }, { 40, 110, 12 } },
}
local function tier(z0, z1, base, seed)
  local c = {}
  for k, v in pairs(C) do c[k] = v end
  c.z0, c.z1, c.base, c.seed = z0, z1, base, seed
  return c
end
-- one rock pass per tier (the rock stands on its own tier's floor): 0 / 20 / 40 / 60
return { caves = { tier(100, 236, 0, 27), tier(-40, 100, 20, 28), tier(-160, -40, 40, 29), tier(-300, -160, 60, 30),
  { z0 = 236, z1 = 330, cell = 12, wallH = 16, seed = 31, rough = 0.5, jag = { amp = 8, scale = 26 }, lip = { 0.5, 0.8 } } } }
end)()

-- ---- plus:e10_ranch -------------------------------------------------------------------------------------------
M["plus:e10_ranch"] = (function()
-- THE FOUNDING (legends17, E10 era 2): the frontier oasis where PHENAC is being built, sixty years ago - the arrival flat
-- (south), the oasis and the dig round it (west / centre), the ranch and its corrals (east), the rocky shelf of PYRITE's
-- first shaft (north-east, raised, with its ramp)
return {
  keepProps = { "^rn_", "^dig_", "^mine_" },
  cave = { cell = 12, wallH = 60, seed = 171, rough = 0.3, jag = { amp = 10, scale = 44 }, lip = { 0.3, 0.6 },
    paths = {
      { pts = { { 0, 250 }, { 0, 160 }, { -10, 60 }, { -20, -40 }, { -10, -140 }, { 0, -230 } }, w = { 180, 220, 240, 240, 220, 180 } },
      { pts = { { -20, 40 }, { -120, 40 }, { -200, 20 }, { -200, -120 } }, w = { 200, 200, 160, 140 } },     -- the dig (west)
      { pts = { { -10, 60 }, { 110, 90 }, { 190, 60 }, { 200, -60 } }, w = { 180, 180, 160, 150 } },          -- the ranch (east)
      { pts = { { -10, -140 }, { 90, -170 }, { 170, -190 } }, w = { 150, 140, 130 } },                       -- to the mine shelf
    },
    chambers = { { 0, 210, 70 }, { -70, -10, 90 }, { 170, -190, 70 } },
    levels = { { circle = { 175, -195, 52 }, h = 10 } },
  },
  ramps = { { 104, -186, 128, -162, 0, 10, axis = "x" } },
}
end)()

-- ---- plus:e10_ridge -------------------------------------------------------------------------------------------
M["plus:e10_ridge"] = (function()
-- THE RIDGE (legends17, E10 era 3 - the glimpse ahead): a short dark ridge top under the night sky, the land falling away
-- to the north (low walls: the far coast and the storm over the sea stay in view)
return {
  keepProps = { "^rg_" },
  cave = { cell = 12, wallH = 6, seed = 173, rough = 0.25, jag = { amp = 8, scale = 36 }, lip = { 0.3, 0.6 },
    paths = { { pts = { { 0, 90 }, { 0, 20 }, { 0, -60 } }, w = { 90, 120, 140 } } },
    chambers = { { 0, -50, 70 } },
  },
}
end)()

-- ---- plus:e10_valley ------------------------------------------------------------------------------------------
M["plus:e10_valley"] = (function()
-- THE GREEN AGE VALLEY (legends16, E10): a wide valley floor between forested slopes - CELEBI's glade (south), the river's
-- east bank (west), the caretakers' terrace (east), the drowned grove (north-west); three raised RISES with their steps
return {
  keepProps = { "^hut_", "^v_spire", "^dg_", "^rise_" },
  cave = { cell = 12, wallH = 70, seed = 161, rough = 0.3, jag = { amp = 12, scale = 40 }, lip = { 0.3, 0.62 },
    paths = {
      { pts = { { 0, 300 }, { 10, 200 }, { 30, 120 }, { 60, 50 }, { 100, -10 }, { 60, -110 }, { 30, -180 }, { -40, -220 }, { -100, -250 } },
        w = { 200, 230, 240, 240, 240, 230, 220, 220, 200 } },
      { pts = { { -150, 280 }, { -170, 140 }, { -170, 0 }, { -170, -140 }, { -170, -280 } }, w = { 130, 140, 140, 140, 120 } },   -- the river and its bank
      { pts = { { 100, -10 }, { 190, 40 }, { 190, -90 }, { 160, -180 } }, w = { 150, 140, 140, 120 } },                        -- the terrace
      { pts = { { 60, 50 }, { 170, 130 }, { 200, 220 } }, w = { 120, 110, 110 } },                                             -- the east slope
    },
    chambers = { { 0, 236, 70 }, { -110, -260, 80 } },
    levels = { { circle = { -130, 90, 26 }, h = 10 }, { circle = { 176, 130, 26 }, h = 10 }, { circle = { 40, -240, 28 }, h = 12 } },
  },
  ramps = { { -142, 112, -118, 138, 10, 0, axis = "z" }, { 128, 118, 152, 142, 0, 10, axis = "x" }, { 28, -214, 52, -190, 12, 0, axis = "z" } },
}
end)()

-- ---- plus:e11_archive -----------------------------------------------------------------------------------------
M["plus:e11_archive"] = (function()
-- THE LIGHT ARCHIVE (legends18, E11): the keepers' vault of record stones - a long vaulted hall (south entry from the root
-- stair), side aisles of alcoves and shelves, the three RECORD STONES on their plinths before the INNER SEAL (north), a raised
-- reading dais in the middle, the PRISM ALCOVE in the east aisle
return {
  keepProps = { "^ar_" },
  cave = { cell = 12, wallH = 100, seed = 182, rough = 0.22, jag = { amp = 8, scale = 34 }, lip = { 0.3, 0.6 },
    paths = {
      { pts = { { 0, 250 }, { 0, 150 }, { 0, 40 }, { 0, -80 }, { 0, -200 }, { 0, -270 } }, w = { 70, 170, 220, 220, 170, 70 } },
      { pts = { { 0, 120 }, { -150, 110 }, { -170, -60 }, { -130, -170 } }, w = { 70, 80, 80, 70 } },   -- the west aisle
      { pts = { { 0, 120 }, { 150, 110 }, { 170, -60 }, { 140, -150 } }, w = { 70, 80, 80, 70 } },     -- the east aisle (the prism alcove)
    },
    chambers = { { 0, 0, 110 }, { 0, -190, 80 } },
    nooks = { { -190, 40, 16 }, { 190, -20, 16 }, { -100, 200, 14 }, { 100, 200, 14 } },
    pillars = { { -80, 70, 10 }, { 80, 70, 10 }, { -80, -90, 10 }, { 80, -90, 10 } },
    levels = { { circle = { 0, -10, 40 }, h = 8 } },
  },
  ramps = { { -14, 26, 14, 50, 8, 0, axis = "z" }, { -14, -70, 14, -46, 0, 8, axis = "z" } },
}
end)()

-- ---- plus:e11_deep --------------------------------------------------------------------------------------------
M["plus:e11_deep"] = (function()
-- THE DEEPEST LIGHT (legends18, E11): the bottom of the Depths - an amphitheatre of rock terraces falling to the LIGHT WELL;
-- in from the archive on the top terrace (30), broad stepped ramps down (15) to the well's floor (0) where the remnant's rig
-- stands over the pool
return {
  keepProps = { "^dp_" },
  cave = { cell = 12, wallH = 120, seed = 183, rough = 0.32, jag = { amp = 12, scale = 36 }, lip = { 0.28, 0.6 },
    paths = {
      { pts = { { 0, 250 }, { 0, 170 }, { 0, 60 }, { 0, -60 }, { 0, -170 } }, w = { 80, 240, 300, 300, 220 } },
    },
    chambers = { { 0, 0, 150 }, { 0, -150, 110 } },
    nooks = { { -200, 100, 18 }, { 200, 90, 18 }, { -180, -120, 16 }, { 180, -130, 16 } },
    levels = { { circle = { 0, 190, 70 }, h = 30 }, { circle = { -150, 40, 45 }, h = 15 }, { circle = { 150, 40, 45 }, h = 15 } },
  },
  ramps = { { -24, 66, 24, 126, 0, 30, axis = "z" }, { -162, -44, -138, 0, 0, 15, axis = "z" }, { 138, -44, 162, 0, 0, 15, axis = "z" } },
}
end)()

-- ---- plus:e11_stair -------------------------------------------------------------------------------------------
M["plus:e11_stair"] = (function()
-- THE ROOT STAIR (legends18, E11): down from the GROVE'S HEART into the lower Depths - a tall shaft the roots of the Time Grove
-- hang through; three landings step down round its walls (60, 40, 20 u) by root-gripped flights; the shaft's floor far below
-- (the abyss you look into from every landing) is reached by the last flight
return {
  keepProps = { "^st_" },
  cave = { cell = 12, wallH = 110, seed = 181, rough = 0.3, jag = { amp = 10, scale = 30 }, lip = { 0.28, 0.6 },
    paths = {
      { pts = { { 0, 250 }, { 0, 170 }, { 0, 90 }, { 0, 30 }, { -70, 6 }, { -150, 0 }, { -150, -90 }, { -110, -180 }, { -20, -230 }, { 0, -290 } },
        w = { 110, 140, 90, 110, 90, 100, 80, 120, 150, 70 } },
      { pts = { { 0, 30 }, { 80, -60 }, { 60, -170 }, { -20, -230 } }, w = { 90, 150, 160, 150 } },      -- the abyss under the landings
    },
    chambers = { { 0, 170, 70 }, { 30, -110, 110 }, { -40, -220, 80 } },
    nooks = { { 70, 200, 16 }, { -70, 140, 14 }, { -196, 30, 14 } },
    levels = { { circle = { 0, 170, 64 }, h = 60 }, { circle = { 0, 30, 48 }, h = 40 }, { circle = { -150, 0, 46 }, h = 20 } },
  },
  ramps = { { -16, 70, 16, 110, 40, 60, axis = "z" }, { -112, -10, -48, 22, 20, 40, axis = "x" }, { -166, -132, -134, -40, 0, 20, axis = "z" } },
}
end)()

-- ---- plus:e8_basin --------------------------------------------------------------------------------------------
M["plus:e8_basin"] = (function()
-- STARFALL BASIN (legends14, E8): the old crater's floor is no open plate - the eroded rim's spurs and the floor's rock
-- islands split it into lanes: the main lane winds north from the rim's gap to the neck where the FISSURE opened (the only
-- way to THE SCAR); a west lane past GAUL's survey gear to the WEST knoll and the north-west scrub; an east lane to the
-- hunter's camp, the dry wash and its bank; a lower east bay (the wild grass) to the EAST knoll; the NORTH knoll off the
-- lane's head. Each SIGHTING STONE stands on a raised knoll with its steps
return {
  keepProps = { "^stone_", "^met", "^camp_", "^b_hoodoo" },
  cave = { cell = 12, wallH = 60, seed = 143, rough = 0.34, jag = { amp = 12, scale = 38 }, lip = { 0.3, 0.62 },
    paths = {
      { pts = { { 0, 304 }, { -20, 220 }, { 10, 150 }, { -30, 80 }, { 0, 10 }, { 30, -80 }, { 0, -150 }, { 0, -200 }, { 0, -216 }, { 0, -252 }, { 0, -264 }, { 30, -290 }, { 0, -318 } },
        w = { 48, 52, 54, 52, 48, 50, 48, 44, 30, 30, 40, 44, 44 } },   -- postgame11: narrower (the zoomed density; the knolls' lanes keep their width) -- (the neck: 30 u where the FISSURE lies, so the slab is the only way)
      { pts = { { -30, 80 }, { -110, 70 }, { -170, 130 }, { -206, 170 } }, w = { 56, 62, 60, 54 } },          -- the west lane, the scrub
      { pts = { { -110, 70 }, { -160, 20 }, { -180, -20 } }, w = { 50, 52, 54 } },                            -- to the WEST knoll
      { pts = { { -180, -40 }, { -236, -60 } }, w = 34 },                                                    -- under the rim (a find)
      { pts = { { 10, 150 }, { 90, 196 }, { 160, 170 }, { 212, 120 }, { 222, 40 } }, w = { 42, 46, 44, 42, 40 } },  -- the camp, the wash, its bank
      { pts = { { 204, 104 }, { 244, 90 } }, w = 36 },   -- postgame11: R13's east gate (the trail's door in the rim)
      { pts = { { 0, 10 }, { 100, -30 }, { 170, -10 } }, w = { 54, 56, 56 } },                               -- to the EAST knoll
      { pts = { { 100, -30 }, { 150, -110 }, { 190, -150 } }, w = { 54, 62, 56 } },                            -- the lower east bay (wild)
      { pts = { { 0, -150 }, { 60, -166 }, { 90, -170 } }, w = { 48, 50, 50 } },                              -- to the NORTH knoll
      { pts = { { 30, -80 }, { -60, -110 }, { -110, -130 } }, w = { 42, 42, 42 } },                            -- the west hollow (a meteorite)
    },
    chambers = { { -180, -40, 32 }, { 180, -20, 32 }, { 90, -170, 30 }, { -60, 100, 28 }, { 100, 210, 32 }, { -150, 140, 46 }, { 170, -120, 44 } },   -- postgame11: smaller (density)
    nooks = { { -60, 230, 14 }, { 60, 260, 12 }, { 50, 60, 14 }, { -60, -30, 12 } },
    pillars = { { 40, 40, 14 }, { -40, -60, 12 } },
    levels = { { circle = { -180, -40, 24 }, h = 10 }, { circle = { 180, -20, 24 }, h = 10 }, { circle = { 90, -170, 22 }, h = 10 } },
  },
  ramps = { { -166, -50, -136, -30, 10, 0, axis = "x" }, { 136, -30, 166, -10, 0, 10, axis = "x" }, { 44, -180, 76, -160, 0, 10, axis = "x" } },
}
end)()

-- ---- plus:e8_grounds ------------------------------------------------------------------------------------------
M["plus:e8_grounds"] = (function()
-- THE OBSERVATORY GROUNDS (legends14, E8): the mesa's top between sandstone outcrops - the switchback's head (south-west)
-- climbs to the astronomers' camp hollow (west), the path bends past KADE's outcrop to the observatory's forecourt (a ring
-- round the dome), the STAR TRAIL's head drops off the north-east rim; a raised SKY TERRACE behind the dome's west flank
-- with its steps, a wild scrub bay east, a rock bay south-east
return {
  keepProps = { "^obs_", "^camp_", "^g_hoodoo", "^gn_", "^g_post" },
  cave = { wscale = 0.9, cell = 12, wallH = 56, seed = 141, rough = 0.32, jag = { amp = 10, scale = 36 }, lip = { 0.3, 0.62 },
    paths = {
      { pts = { { -150, 262 }, { -140, 170 }, { -80, 100 }, { -20, 40 }, { 0, -40 }, { 0, -90 } }, w = { 56, 60, 64, 60, 64, 70 } },
      { pts = { { -20, 40 }, { 60, -20 }, { 120, -120 }, { 150, -200 }, { 150, -290 } }, w = { 50, 48, 52, 50, 46 } },   -- to the STAR TRAIL
      { pts = { { -80, 100 }, { -130, 40 }, { -140, -40 } }, w = { 56, 66, 70 } },                                          -- the camp
      { pts = { { -20, 40 }, { 80, 90 }, { 150, 150 } }, w = { 44, 50, 60 } },                                              -- the scrub bay (wild)
      { pts = { { 0, -90 }, { -60, -110 }, { -110, -120 } }, w = { 50, 46, 44 } },                                          -- to the terrace steps
    },
    chambers = { { -150, -20, 62 }, { 0, -130, 84 }, { 40, 20, 36 }, { 150, 150, 50 }, { -110, -160, 40 } },
    nooks = { { 60, 200, 16 }, { -196, -100, 14 }, { 100, -200, 16 }, { -60, 170, 14 } },
    pillars = { { 70, 120, 14 }, { -30, 150, 12 } },
    levels = { { circle = { -110, -170, 34 }, h = 10 } },     -- the SKY TERRACE (the dish, a view north)
  },
  ramps = { { -122, -144, -98, -114, 10, 0, axis = "z" } },
}
end)()

-- ---- plus:e8_scar ---------------------------------------------------------------------------------------------
M["plus:e8_scar"] = (function()
-- THE SCAR (legends14, E8): the impact crater - the way in climbs through the gap in the thrown rim, then the walk runs ROUND
-- the scorched bowl's edge (the glassed pit and its shards fill the middle), SOLENNE's survey rig on the bowl's east lip,
-- a nook in the west rim (a STAR PIECE), the rim's raised east SHOULDER with its steps (the view over the pit)
return {
  keepProps = { "^pit_", "^rig_", "^met3", "^s_hoodoo" },
  cave = { cell = 12, wallH = 60, seed = 144, rough = 0.32, jag = { amp = 10, scale = 34 }, lip = { 0.3, 0.6 },
    paths = {
      { pts = { { 0, 238 }, { -10, 160 }, { 10, 90 }, { 0, 40 } }, w = { 50, 56, 56, 60 } },
      { pts = { { 0, 40 }, { 60, 0 }, { 90, -60 }, { 80, -140 }, { 30, -190 }, { -40, -190 }, { -90, -140 }, { -90, -60 }, { -50, 0 }, { 0, 40 } },
        w = { 60, 60, 56, 54, 50, 50, 52, 54, 56, 60 } },                                                     -- the ring round the bowl
      { pts = { { -10, 140 }, { -100, 110 }, { -170, 100 } }, w = { 40, 40, 34 } },                            -- the west rim's nook
      { pts = { { 90, -60 }, { 130, -110 } }, w = 40 },                                                        -- to the shoulder's steps
      { pts = { { 0, 40 }, { 0, -60 } }, w = 40 },                                                             -- down to the pit's lip
    },
    chambers = { { 0, -100, 56 }, { 130, -110, 32 }, { -120, 20, 30 } },
    nooks = { { -120, -170, 14 }, { 120, 60, 12 }, { 50, 150, 12 } },
    levels = { { circle = { 130, -110, 30 }, h = 12 } },     -- the rim's east shoulder
  },
  ramps = { { 82, -122, 110, -100, 0, 12, axis = "x" } },
}
end)()

-- ---- plus:e8_trail --------------------------------------------------------------------------------------------
M["plus:e8_trail"] = (function()
-- THE STAR TRAIL (legends14, E8): the old survey path winds down the mesa's back between sandstone flanks and scree - the
-- head (south), the switchbacks west, the wild bay, the GULLY where the rockslide came down (the only way on), PIP's bend,
-- on north to the basin's rim; a raised SCREE SHELF on the west with its steps (SQ66's lens, a STAR PIECE)
return {
  keepProps = { "^t_spur", "^t_hoodoo", "^t_stone", "^t_post" },
  cave = { cell = 12, wallH = 60, seed = 142, rough = 0.35, jag = { amp = 10, scale = 34 }, lip = { 0.28, 0.6 },
    paths = {
      { pts = { { 0, 276 }, { -60, 170 }, { -110, 90 }, { -50, 0 }, { 10, -30 }, { 60, -50 }, { 110, -130 }, { 50, -210 }, { 20, -316 } },
        w = { 56, 60, 66, 52, 40, 48, 58, 60, 56 } },
      { pts = { { -110, 90 }, { -150, 96 } }, w = 40 },          -- to the shelf's steps
    },
    chambers = { { -110, 100, 46 }, { 110, -140, 42 }, { 0, 236, 40 }, { -166, 55, 30 } },
    nooks = { { 40, 170, 14 }, { -70, -60, 14 }, { 150, -90, 16 }, { 160, -120, 14 } },
    pillars = { { -10, 120, 10 } },
    levels = { { circle = { -165, 55, 28 }, h = 12 } },       -- the scree shelf
  },
  ramps = { { -162, 68, -140, 100, 12, 0, axis = "z" } },
}
end)()

-- ---- plus:i3_adit ---------------------------------------------------------------------------------------------
M["plus:i3_adit"] = (function()
-- THE RUSTGATE ADIT: the drift winds into the hill - the track runs up its spine (kept clear), the rock bellies in and
-- out, a timbered side BAY for the lookout and the aid box, SQ19's seam in a west pocket, a raised spoil SHELF (east)
-- with steps, rock pillars left standing where the miners worked round them
local TRACK = { -16, -250, 16, 210 }
return {
  drop = { "l11_18" },  -- (legends13: on I8's bulkhead way-back entry)
  cave = { cell = 10, wallH = 80, seed = 19, rough = 0.35, jag = { amp = 10, scale = 30 }, lip = { 0.2, 0.45 },
    keep = { TRACK },
    paths = { { pts = { { 0, 210 }, { -20, 150 }, { 16, 90 }, { -10, 20 }, { 10, -60 }, { 0, -130 }, { 0, -250 } }, w = { 90, 80, 96, 70, 84, 64, 70 } },
      { pts = { { 0, -60 }, { -84, -70 } }, w = 50 }, { pts = { { 0, 4 }, { 50, 6 } }, w = 40 },
      { pts = { { -10, 22 }, { -80, 28 }, { -150, 30 } }, w = { 44, 40, 40 } } },  -- legends13: the WEST DRIFT to the old ore line's bulkhead (I8)
    chambers = { { 56, 92, 46 }, { -80, -70, 34 }, { 70, -10, 30 } },
    nooks = { { -66, 120, 20 }, { 90, 150, 16 }, { -60, 40, 18 }, { 50, -100, 16 }, { -48, -190, 14 } },
    pillars = { { -46, 80, 10 }, { 90, 30, 9 } },
    levels = { { circle = { 74, -12, 28 }, h = 10 } },
  },
  ramps = { { 30, -4, 48, 20, 0, 10, axis = "x" } },
}
end)()

-- ---- plus:i3_cells --------------------------------------------------------------------------------------------
M["plus:i3_cells"] = (function()
-- THE HOLDING CELLS (legends13: shape + density): the ore store's floor broken up - the guard post (a solid desk block)
-- in the middle of the store, the corners cut by spoil and a collapsed crib, the pens along both walls as before
return {
  camCut = { h = 12 },
  plan = { kind = "rect", wallH = 90, cell = 6,
    cut = { { -24, -60, 24, -30, 22 }, { -150, 120, -84, 166, 30 }, { 30, 120, 150, 200, 30 }, { -40, 40, -10, 64, 22 } },
  },
}
end)()

-- ---- plus:i3_gallery ------------------------------------------------------------------------------------------
M["plus:i3_gallery"] = (function()
-- THE GALLERY: the worked-out stope's benches kept (its own tiers / walls), the side walls broken into irregular rock -
-- bays where the benches meet the rock, pillars of ore left standing, the digger's corner a niche
return {
  cave = { cell = 10, wallH = 80, seed = 23, rough = 0.35, jag = { amp = 8, scale = 28 }, lip = { 0.25, 0.5 },
    outline = { { -40, 230 }, { 40, 230 }, { 90, 200 }, { 110, 150 }, { 150, 140 }, { 150, -150 }, { 140, -200 }, { 120, -236 },
      { -120, -236 }, { -150, -200 }, { -150, 140 }, { -100, 150 }, { -80, 200 } },
    keep = { { -20, -240, 20, 230 }, { -96, -140, 96, 80 } },
    nooks = { { 120, 180, 16 }, { -120, 180, 14 } },
    pillars = { { 120, -170, 9 }, { -100, -170, 9 }, { 70, 170, 9 } },
  },
  -- spoil heaped against the benches' north faces (a strip Wes stood in with the bench right south of him: POLISH audit c SOUTH)
  walls = { { 104, -152, 160, -140, 8 }, { -160, -152, -104, -140, 8 } }, -- legends22: 12 -> 8 u (build-right c SOUTH MED: "12 u over Wes")
}
end)()

-- ---- plus:i3_haulage ------------------------------------------------------------------------------------------
M["plus:i3_haulage"] = (function()
-- THE HAULAGE SHAFT (legends13: shape + density, COLOSSEUM_PLUS.md 22 / 23): below the top station's shelf the shaft floor
-- is no longer one open hall - the ore track winds down between rock ribs and spoil, side drifts hold the lamp (SQ23) and
-- the seam (SQ19), the bottom station opens round its landing; the top station's shelf (the room's own level) is untouched
return {
  cave = { z0 = -176, z1 = 330, cell = 12, wallH = 120, seed = 61, rough = 0.4, jag = { amp = 10, scale = 30 }, lip = { 0.22, 0.5 },
    paths = {
      -- the ore track (the cart's own line) and the walk beside it
      { pts = { { -120, -176 }, { -124, -100 }, { -132, -30 }, { -116, 30 }, { -58, 66 }, { 10, 98 }, { 86, 128 }, { 128, 186 }, { 136, 240 } },
        w = { 70, 64, 60, 60, 60, 60, 60, 60, 70 } },
      { pts = { { -58, 66 }, { -64, 100 } }, w = 40 },                       -- the lamp drift (SQ23)
      { pts = { { 86, 128 }, { 120, 90 }, { 140, 60 } }, w = { 40, 38, 40 } }, -- the seam drift (SQ19)
      { pts = { { 0, 250 }, { -60, 250 }, { -116, 290 } }, w = { 70, 60, 40 } },
    },
    outline = { { -150, 206 }, { 150, 206 }, { 150, 300 }, { 40, 300 }, { 20, 330 }, { -20, 330 }, { -40, 300 }, { -150, 300 } }, -- the bottom station
    chambers = { { -124, -60, 34 }, { 40, 110, 30 }, { -64, 104, 18 } },
    nooks = { { -80, -120, 14 }, { -60, 20, 14 }, { 100, 170, 14 }, { -150, 150, 14 } },
    pillars = { { 0, 250, 9 }, { -100, 250, 8 } },
    levels = { { rect = { 60, 262, 150, 300 }, h = 8 } },                       -- the bottom station's loading dock
  },
  ramps = { { 40, 262, 60, 300, 0, 8, axis = "x" } },
}
end)()

-- ---- plus:i3_lab ----------------------------------------------------------------------------------------------
M["plus:i3_lab"] = (function()
-- THE DEEP LAB (legends13: shape + density, COLOSSEUM_PLUS.md 23 built interiors): a T - the boring gallery across the
-- north (BRASK, the desk, the lift, the machine's bed), the stem south to the cells' door; two side bays off the stem for
-- the benches, the old survey plinth standing in the stem, a raised west gallery over the boring floor with its stair
return {
  drop = { "l11_2" },  -- (legends13: on DEEPLAB's new way-back entry from the Deep Lab stair)
  camCut = { h = 12 },
  plan = { kind = "T", arm = 64, wallH = 100, cell = 6,
    rooms = { { -150, -180, 150, -84 }, { -150, -40, -32, 96 }, { 32, -20, 150, 80 }, { -64, 136, -30, 164 } },
    cut = { { -20, 4, 20, 44, 26 }, { -150, 100, -110, 180, 40 }, { 110, 110, 150, 180, 40 } },
    mezzanines = { { -150, -180, -96, -120, h = 24, stair = { -96, -160, -76, -132, axis = "x", up = -1 } } },
  },
}
end)()

-- ---- plus:i6_hall ---------------------------------------------------------------------------------------------
M["plus:i6_hall"] = (function()
-- THE RELAY HALL (legends13: shape + density): a U round the transmitter core - the operator's floor across the north
-- (ROWE, the console, the doors to the vault and the dead lift), the rack aisles down both sides, the south hall at the
-- door; the core stands solid in the middle, split by a cable aisle
return {
  plan = { kind = "U", arm = 92, wallH = 90, cell = 6,
    rooms = { { -60, -150, 60, -50 }, { -16, -50, 16, 58 } },
    cut = { { -150, 96, -34, 150, 30 }, { 84, 96, 150, 150, 30 } },
  },
}
end)()

-- ---- plus:i6_tower --------------------------------------------------------------------------------------------
M["plus:i6_tower"] = (function()
-- THE MAST TOWER (legends13: shape + density): the climb narrows - the south landing (the rack, the sign) bends round a
-- column of the mast's foot, the shaft's catwalk gap stays the only way north, the north landing sits under a raised
-- maintenance step with its stair (VANCE before the roof stair)
return {
  drop = { "l11_23" },  -- (a flat piece under the new landing: POLISH audit b FLAT)
  plan = { kind = "rect", wallH = 110, cell = 6,
    cut = { { -110, 90, -30, 150, 30 }, { 30, 104, 110, 150, 30 }, { -18, 30, 18, 60, 26 }, { -110, -140, -76, -100, 40 }, { 76, -100, 110, -60, 40 } },
    mezzanines = { { -110, -200, -60, -150, h = 20, stair = { -60, -190, -40, -160, axis = "x", up = -1 } } },
  },
}
end)()

-- ---- plus:i6_vault --------------------------------------------------------------------------------------------
M["plus:i6_vault"] = (function()
-- THE CABLE VAULT (legends13: shape + density): a U round the cable well - the junction galleries down both sides (west and
-- east junctions), the north passage (the fuse cage, the north junction), the south hall (the board, the racks, the
-- bench, the locker); the well's casing stands solid in the middle
return {
  drop = { "l11_22" },  -- (a flat piece under the new gantry: POLISH audit b FLAT)
  plan = { kind = "U", arm = 96, wallH = 80, cell = 6,
    rooms = { { -60, -150, 60, -94 } },
    cut = { { -150, -150, -120, -110, 40 }, { -150, 100, -34, 150, 30 }, { 34, 100, 84, 150, 30 } },
    mezzanines = { { 110, -110, 150, -70, h = 16, stair = { 110, -70, 150, -52, axis = "z", up = -1 } } },
  },
}
end)()

-- ---- plus:i7_b4 -----------------------------------------------------------------------------------------------
M["plus:i7_b4"] = (function()
-- B4 SIDING: the Under's siding as a T - the track hall along the north, a stem south to the platform end, a raised
-- LAMP GALLERY (mezzanine) in the west wing with its stair, the lamp-men's bays either side of the stem
return {
  drop = { "l11_3" },  -- (a flat piece the relief pokes through: POLISH audit b FLAT)
  plan = { z0 = -36, z1 = 150, x0 = -180, x1 = 168, kind = "rect", wallH = 60, cell = 6,
    rooms = {},
    cut = { { -180, 96, -150, 150 }, { 110, 60, 168, 100 }, { -60, 60, -10, 100 } },   -- rock / masonry bites (solid)
    mezzanines = { { -180, -36, -140, 30, h = 12, stair = { -140, 0, -120, 30, axis = "x", up = -1 } } },
  },
}
end)()

-- ---- plus:i7_box ----------------------------------------------------------------------------------------------
M["plus:i7_box"] = (function()
-- THE SIGNAL BOX (legends13: shape + density): an L-ish box - the lever gallery behind its gate along the north windows,
-- the frame's battery bay west (the interlock), TESS's desk bay east, the route board on its post; the stove corner and
-- the coal bunker cut out of the south, the frame's base standing in the middle
return {
  plan = { kind = "rect", wallH = 70, cell = 6,
    cut = { { -130, 60, -30, 130, 30 }, { 30, 96, 130, 130, 30 }, { -24, -40, 24, -14, 22 }, { 100, -60, 130, -10, 36 } },
  },
}
end)()

-- ---- plus:i7_cars ---------------------------------------------------------------------------------------------
M["plus:i7_cars"] = (function()
-- THE FREIGHT CARS (legends13: shape + density): the cars' floors are cut by their loads - cage stacks and crates against
-- alternate walls, so the walk zigzags car to car through the gangways (PIKE, FENN, VESK at the engine end, the brake)
return {
  plan = { kind = "rect", wallH = 46, cell = 6,
    cut = { { -50, 56, -18, 96, 26 }, { 18, 10, 50, 40, 26 }, { -50, -100, -18, -60, 26 }, { 18, -180, 50, -144, 26 }, { -50, -240, -18, -200, 26 },
      { 18, -250, 50, -216, 26 }, { -50, -340, -22, -312, 26 }, { 22, -376, 50, -344, 26 } },
  },
}
end)()

-- ---- plus:i7_shed ---------------------------------------------------------------------------------------------
M["plus:i7_shed"] = (function()
-- THE ENGINE SHED (legends13: shape + density): the shed's floor is cut by the old tender road (north-west, solid), the
-- coal stage (south-west) and the sand bin (south-east); the pit road (north-east) runs to the handcar between its kerbs,
-- a raised tool gallery over the east wall with its stair, the inspection plinth in the middle
return {
  plan = { kind = "rect", wallH = 80, cell = 6,
    cut = { { -150, -148, -70, -68, 40 }, { -150, 90, -30, 150, 30 }, { 30, 96, 150, 150, 30 }, { -10, -30, 22, 0, 22 } },
    mezzanines = { { 110, -150, 150, -90, h = 20, stair = { 110, -90, 150, -66, axis = "z", up = -1 } } },
  },
}
end)()

-- ---- plus:i8_oreline ------------------------------------------------------------------------------------------
M["plus:i8_oreline"] = (function()
-- THE OLD ORE LINE (legends13, I8): the line winds north under the hill between red rock masses - the bulkhead's sill, the
-- loader's spur, a miner's side drift west, the COLLAPSED STRETCH (the pit, narrowed so the GHOST walkway is the only way),
-- the lamp man's stretch, a raised SIGNAL LEDGE (east) with its steps, on to the railhead's door
-- legends13 (POLISH audit c SOUTH at the west edge): the west strip's rock is a LOW shelf (LegendShape `low`)
local SPEC = {
  sculpt = { over = 2 },  -- (polish13 frame rule, as i1_camp)
  rise = 0.12,  -- (POLISH r12 audit c SOUTH: the side drift's dead end had 31-55 u of rock on its camera side)
  cave = { cell = 10, wallH = 90, seed = 113, rough = 0.4, jag = { amp = 10, scale = 30 }, lip = { 0.22, 0.5 },
    keep = { { -12, -296, 12, 216 } },   -- the track's spine
    paths = {
      { pts = { { 0, 220 }, { 0, 170 }, { 30, 110 }, { 10, 50 }, { -40, 0 }, { -20, -70 }, { 0, -120 }, { 10, -180 }, { -10, -240 }, { 0, -300 } },
        w = { 64, 70, 60, 64, 60, 56, 60, 60, 58, 50 } },
      { pts = { { -40, 0 }, { -80, -20 }, { -112, -36 }, { -116, 10 }, { -84, 56 }, { -10, 64 } }, w = { 40, 36, 34, 32, 32, 36 } },   -- the miner's side drift (the tin): a loop back to the line round a rock island
      { pts = { { 10, 50 }, { 44, 64 } }, w = 40 },                                -- the loader's spur
      { pts = { { 0, 170 }, { 56, 176 } }, w = 30 },                               -- the crew's medical crate
    },
    chambers = { { 60, -200, 26 }, { 0, 180, 36 } },
    nooks = { { -50, 140, 12 }, { 50, 0, 12 }, { -50, -170, 12 }, { 40, -260, 12 } },
    pillars = { { -60, 60, 8 } },
    levels = { { circle = { 64, -200, 22 }, h = 10 } },                         -- the signal ledge
  },
  ramps = { { 24, -212, 42, -188, 0, 10, axis = "x" } },
}
SPEC.cave.low = { { -160, -96, 22 } }  -- (the west strip's rock: a low shelf)
return SPEC
end)()

-- ---- plus:i8_vault --------------------------------------------------------------------------------------------
M["plus:i8_vault"] = (function()
-- THE RAILHEAD VAULT (legends13, I8): a U round the turntable pit - the loading deck along the north (the siding's three ore
-- cars, the RELEASE LEVER west, VESK), the walkways down both sides, the south landing from the line; a raised GANTRY
-- (east) over the deck with its stair; the pit's casing stands solid in the middle
return {
  camCut = { h = 12 },
  plan = { kind = "U", arm = 70, wallH = 80, cell = 6,
    rooms = { { -150, -200, 150, -60 } },
    cut = { { -150, 110, -70, 160, 30 }, { 70, 110, 150, 160, 30 } },
    mezzanines = { { 110, -200, 150, -120, h = 20, stair = { 110, -120, 150, -96, axis = "z", up = -1 } } },
  },
}
end)()

-- ---- plus:lq01_chamber ----------------------------------------------------------------------------------------
M["plus:lq01_chamber"] = (function()
-- THE FROST CHAMBER (legends13: shape + density): the cavern narrows round the WEATHER UNIT - the way in bends between
-- ice-crusted rock, two side galleries hold the tech's cases, the unit's deck stays a raised floor with its steps
return {
  cave = { cell = 12, wallH = 90, seed = 81, rough = 0.35, jag = { amp = 10, scale = 30 }, lip = { 0.25, 0.55 },
    keep = { { -90, -170, 90, -88 } },   -- the WEATHER UNIT's deck and its steps (the room's own level / ramp)
    paths = {
      { pts = { { 0, 190 }, { 20, 130 }, { -20, 60 }, { 10, -10 }, { 0, -90 } }, w = { 50, 56, 60, 66, 90 } },
      { pts = { { -20, 60 }, { -90, 30 }, { -120, -20 } }, w = { 50, 46, 44 } },     -- the west gallery
      { pts = { { 10, -10 }, { 90, -20 }, { 120, -70 } }, w = { 50, 46, 44 } },      -- the east gallery
    },
    chambers = { { 0, -60, 70 }, { -120, -30, 30 }, { 120, -76, 30 } },
    nooks = { { 70, 120, 14 }, { -70, 140, 14 }, { 60, 40, 12 }, { -60, -100, 12 } },
    pillars = { { -40, 110, 9 }, { 50, 80, 8 } },
  },
}
end)()

-- ---- plus:lq15_grove ------------------------------------------------------------------------------------------
M["plus:lq15_grove"] = (function()
-- THE TIME GROVE (legends15, LQ15): the walk winds between giant trunks and root walls - the door's landing, the west
-- switchback under the great trees, the brook's cleft (narrowed to the vine bridge), the round HOUR CLEARING, the narrow way
-- north through the ROOT WALL to the heart; an east bay of wild grass climbing to a raised MOSS BANK (its steps), a west
-- hollow by the fallen log
return {
  keepProps = { "^hour_", "^g[wen]_t", "^g_trunk", "^aid_box" },
  cave = { cell = 12, wallH = 70, seed = 151, rough = 0.36, jag = { amp = 12, scale = 36 }, lip = { 0.3, 0.62 },
    paths = {
      -- legends16: the forest is WIDE now (the trees in the walk frame it, not rock walls): broad sweeps either side of the
      -- trail; the brook's cleft (30) and the root wall (46) stay the only ways through
      { pts = { { 0, 300 }, { -30, 230 }, { -56, 170 }, { -60, 120 }, { -48, 92 }, { -42, 74 }, { -40, 62 }, { -40, 52 }, { -40, 28 }, { -38, 18 }, { -34, 4 }, { -28, -24 }, { -24, -50 }, { 0, -90 } },
        w = { 170, 210, 220, 180, 90, 40, 30, 30, 30, 30, 40, 90, 170, 200 } },
      { pts = { { 0, -170 }, { 0, -200 }, { 0, -226 }, { 0, -240 }, { 0, -260 }, { 0, -274 }, { 0, -296 }, { 0, -332 } }, w = { 200, 130, 60, 46, 46, 60, 120, 160 } },   -- through the ROOT WALL
      { pts = { { -30, 230 }, { 30, 230 }, { 60, 242 } }, w = { 50, 46, 40 } },                                       -- the keepers' cache
      { pts = { { -56, 190 }, { 40, 196 }, { 110, 170 }, { 120, 110 } }, w = { 50, 56, 60, 62 } },  -- the east bay (south of the brook)
      { pts = { { -24, -10 }, { -90, -10 }, { -132, 4 } }, w = { 44, 40, 40 } },                                     -- the fallen log's hollow
    },
    chambers = { { 0, -125, 88 }, { 150, 160, 32 }, { 0, 250, 44 } },
    nooks = { { -100, 230, 14 }, { 70, -60, 12 }, { -70, -60, 12 }, { -150, 60, 14 } },
    pillars = { { 60, 150, 12 } },
    levels = { { circle = { 156, 160, 28 }, h = 8 } },     -- the MOSS BANK
  },
  ramps = { { 112, 150, 134, 172, 0, 8, axis = "x" } },
}
end)()

-- ---- plus:lq15_heart ------------------------------------------------------------------------------------------
M["plus:lq15_heart"] = (function()
-- THE GROVE'S HEART (legends15, LQ15): the root archway opens into a hollow walled by root-bays - the open floor, the old
-- ROOT DAIS raised in the north under the brand (its steps on the south), root pillars left standing, a west bay by the
-- keepers' root house (a find), an east bay of ferns
return {
  keepProps = { "^h_t%d", "^h_roothouse", "^lq15_dais", "^h_arch" },
  cave = { cell = 12, wallH = 70, seed = 152, rough = 0.34, jag = { amp = 12, scale = 34 }, lip = { 0.3, 0.62 },
    paths = {
      { pts = { { 0, 222 }, { -10, 150 }, { 10, 90 }, { 0, 20 } }, w = { 56, 62, 66, 70 } },
      { pts = { { -10, 150 }, { -60, 156 } }, w = 40 },                                   -- the keepers' log (a rest)
      { pts = { { -40, -40 }, { -110, -100 }, { -120, -130 } }, w = { 54, 50, 46 } },     -- the root house's bay
      { pts = { { 40, -20 }, { 110, 20 }, { 120, 60 } }, w = { 54, 54, 50 } },            -- the fern bay
      { pts = { { 30, -150 }, { 100, -190 }, { 156, -224 } }, w = { 40, 46, 40 } },       -- legends18: the root stair down (E11)
    },
    chambers = { { 0, -40, 100 }, { 0, -160, 46 }, { 40, 60, 40 } },
    nooks = { { -110, 60, 14 }, { 110, -120, 14 } },
    pillars = { { -70, 20, 12 }, { 70, -80, 12 } },
    levels = { { circle = { 0, -164, 40 }, h = 10 } },     -- the ROOT DAIS
  },
  ramps = { { -16, -132, 16, -112, 10, 0, axis = "z" } },
}
end)()

-- ---- plus:es_steppe -------------------------------------------------------------------------------------------
M["plus:es_steppe"] = (function()
-- EMBER STEPPE (legends19, SQ68): a scorched grass plain east of the caldera's flank - the way in from the rim trail (south),
-- the drovers' camp (east), the hot-spring terraces (north-west: pools under steam, a low rock shelf), the EMBER STONE on its
-- rise (north-east), the thorn-choked gully to the springs (west)
return {
  keepProps = { "^es_" },
  cave = { cell = 12, wallH = 50, seed = 191, rough = 0.32, jag = { amp = 14, scale = 46 }, lip = { 0.3, 0.6 },
    paths = {
      { pts = { { 0, 290 }, { 10, 180 }, { 0, 60 }, { -20, -60 }, { -10, -180 }, { 30, -260 } }, w = { 140, 260, 300, 300, 260, 180 } },
      { pts = { { 0, 60 }, { 170, 80 }, { 230, 160 } }, w = { 160, 160, 120 } },              -- the drovers' camp (east)
      { pts = { { -20, -60 }, { -150, -40 }, { -212, -110 }, { -228, -170 }, { -235, -250 } }, w = { 120, 110, 62, 74, 100 } },  -- the gully, the channel, the spring shelf
      { pts = { { -10, -180 }, { 140, -200 }, { 200, -150 } }, w = { 140, 130, 120 } },        -- to the EMBER STONE
    },
    chambers = { { -235, -255, 58 }, { 190, -170, 80 }, { 160, 110, 70 } },
    levels = { { circle = { 200, -170, 50 }, h = 12 } },
  },
  ramps = { { 132, -186, 156, -158, 0, 12, axis = "x" } },
}
end)()

-- ---- plus:bv_basin --------------------------------------------------------------------------------------------
M["plus:bv_basin"] = (function()
-- BLOOMVALE BASIN (legends19, SQ69): a green basin under the HIGHMESA's west rim - the climbers' ledge (south, raised 40 u:
-- the ROCK CLIMB face down), the meadow, the moated island of the OLD BLOOM (centre), the canopy wood (north / east), the
-- botanist's camp (west)
return {
  keepProps = { "^bv_" },
  cave = { cell = 12, wallH = 70, seed = 192, rough = 0.3, jag = { amp = 12, scale = 44 }, lip = { 0.3, 0.6 },
    paths = {
      { pts = { { 0, 290 }, { 0, 230 }, { 0, 140 }, { 0, 40 }, { 0, -80 }, { 0, -200 }, { 20, -270 } }, w = { 120, 140, 260, 320, 320, 280, 180 } },
      { pts = { { 0, 40 }, { -170, 40 }, { -240, -40 } }, w = { 180, 170, 140 } },          -- the botanist's camp (west)
      { pts = { { 0, -80 }, { 180, -60 }, { 240, -160 } }, w = { 200, 180, 140 } },          -- the canopy wood (east)
    },
    chambers = { { 0, -40, 150 }, { 0, -220, 110 }, { -200, -20, 80 } },
    levels = { { circle = { 0, 244, 62 }, h = 40 } },
  },
}
end)()

-- ---- plus:ds_rift ---------------------------------------------------------------------------------------------
M["plus:ds_rift"] = (function()
-- DRAGONSPINE RIFT (legends19, SQ70): a fault canyon of violet crystal west of the Scoured Flats - the way in on a high
-- terrace (south, 20 u) and its stair down, the rift floor under the DRAGON'S SPINE, a west neck over a fault crack to the
-- crystal grotto, the ROOST on its ledge (north-east, 30 u) up a stair the old dragon seal closes
return {
  keepProps = { "^ds_" },
  cave = { cell = 12, wallH = 90, seed = 193, rough = 0.34, jag = { amp = 14, scale = 40 }, lip = { 0.28, 0.6 },
    paths = {
      { pts = { { 0, 300 }, { 0, 240 }, { 0, 140 }, { 0, 20 }, { 20, -120 }, { 60, -220 } }, w = { 120, 150, 140, 220, 220, 170 } },
      { pts = { { 0, 20 }, { -140, -20 }, { -205, -30 }, { -208, -100 }, { -230, -160 } }, w = { 120, 90, 62, 58, 110 } },     -- the west neck to the grotto
      { pts = { { 20, -120 }, { 120, -170 }, { 190, -210 } }, w = { 130, 120, 130 } },                    -- up to the ROOST
    },
    chambers = { { 0, 20, 130 }, { -230, -170, 70 }, { 190, -210, 70 }, { 0, 240, 70 } },
    nooks = { { 140, 120, 16 }, { -150, 130, 16 }, { 100, -60, 14 } },
    levels = { { circle = { 0, 240, 72 }, h = 20 }, { circle = { 196, -214, 62 }, h = 30 } },
  },
  ramps = { { -18, 140, 18, 172, 0, 20, axis = "z" }, { 98, -228, 130, -200, 0, 30, axis = "x" } },
}
end)()

-- ---- plus:bw_yard ---------------------------------------------------------------------------------------------
M["plus:bw_yard"] = (function()
-- THE DRY GULLY (legends21, MQH): a winding gully up from R5 (south mouth) - the courier's van in a sand clearing, the
-- peons' camp on a bend, a narrow LOADING NECK (the STRENGTH crate), the apron under the cliff and the LOADING DOCK
-- with the works' blast door in the north face (played: the raised dock's steps stopped Wes at the top tread - flat now)
return {
  keepProps = { "^bw_" },
  cave = { cell = 12, wallH = 80, seed = 211, rough = 0.36, jag = { amp = 12, scale = 36 }, lip = { 0.3, 0.62 },
    paths = {
      { pts = { { 0, 300 }, { 10, 230 }, { -60, 140 }, { -50, 50 }, { 40, -30 }, { 30, -100 }, { 0, -132 } }, w = { 110, 120, 150, 84, 100, 110, 80 } }, -- (build-right density: narrower, walk 0.89)
      { pts = { { 0, -132 }, { 0, -146 }, { 0, -176 }, { 0, -190 } }, w = { 70, 30, 30, 90 } },   -- the LOADING NECK
      { pts = { { 0, -190 }, { 0, -250 }, { 0, -290 } }, w = { 150, 170, 150 } },               -- the apron and the dock
      { pts = { { -50, 50 }, { -150, 40 }, { -190, -20 } }, w = { 56, 64, 60 } },                -- a side wash (the peons' latrine and junk)
    },
    chambers = { { -90, 140, 58 }, { 60, -40, 50 }, { 0, -240, 80 }, { 0, 262, 54 }, { -180, -10, 44 } },
    nooks = { { 120, 120, 18 }, { -150, -110, 16 }, { 110, -200, 16 }, { -120, 230, 16 } },
    keep = { { -14, -204, 14, -138 }, { -44, -206, 44, -170 } }, -- (+ the neck's north mouth round the pushed crate, legends22) (the crate's lane through the LOADING NECK kept exact: played, a jag moved by an edit elsewhere stopped push 2)
    pillars = { { -40, 90, 12 }, { 34, 178, 12 }, { 20, 22, 14 }, { -12, 64, 12 } }, -- (+ three red-rock stacks: the gully's landmarks)
  },
}
end)()

-- ---- plus:bw_hall ---------------------------------------------------------------------------------------------
M["plus:bw_hall"] = (function()
-- THE INCUBATOR HALL (legends21, MQH): a T of lab floor - the long north bank under the nursery shutter, the stem down to the
-- gully door, two side bays open onto the stem (west: bank A; east: bank C), the records door in the bank's west end; a raised control step by the shutter
return {
  plan = { kind = "T", arm = 110, wallH = 90, cell = 6,
    rooms = { { -150, -70, -55, 60 }, { 55, -70, 150, 60 } },   -- (the bays open onto the stem: played, the way round by the west wall stepped into the records door)
    cut = { { -150, 120, -100, 180, 30 }, { 100, 120, 150, 180, 30 } },
  },
}
end)()

-- ---- plus:bw_records ------------------------------------------------------------------------------------------
M["plus:bw_records"] = (function()
-- THE RECORDS OFFICE (legends21, MQH): an L - the clerks' south room in from the hall's west door, the archive arm running
-- north (shelves, the ledger desk, the PC with the heat-interlock log); a crew bunk in the corner
return {
  plan = { kind = "L", arm = 96, side = "w", wallH = 80, cell = 6 },
}
end)()

-- ---- plus:bw_nursery ------------------------------------------------------------------------------------------
M["plus:bw_nursery"] = (function()
-- THE NURSERY (legends21, MQH): a U round a sealed linen store - the south bay in from the shutter, the west arm (KEEPER ISKA's
-- cribs), the east arm (KEEPER DORNE's cribs) up to the lamp room's door
return {
  plan = { kind = "U", arm = 96, wallH = 80, cell = 6,
    cut = { { -150, 120, -110, 150, 26 }, { 110, 120, 150, 150, 26 } },
  },
}
end)()

-- ---- plus:bw_lamp ---------------------------------------------------------------------------------------------
M["plus:bw_lamp"] = (function()
-- THE SHADOW LAMP (legends21, MQH): an octagonal hall (corners cut away) round the raised LAMP DAIS (12 u, a stair south),
-- the switch cage behind it, cable trenches; in from the nursery (south)
return {
  plan = { kind = "rect", wallH = 110, cell = 6,
    cut = { { -170, -170, -100, -100, 40 }, { 100, -170, 170, -100, 40 }, { -170, 100, -110, 170, 40 }, { 110, 100, 170, 170, 40 } },
  },
}
end)()

-- ---- plus:i3_sump (legends22, SQ17) -------------------------------------------------------------------------------
M["plus:i3_sump"] = (function()
-- THE FLOODED SUMP: the old No. 1 drift in from the gallery, the sump chamber round the pump stage (west), a spoil bench
-- (east), the flooded drift on north to the shaft bottom (the water's grate fills it: the only way on)
return {
  cave = { cell = 10, wallH = 90, seed = 221, rough = 0.36, jag = { amp = 9, scale = 30 }, lip = { 0.25, 0.55 },
    paths = {
      { pts = { { 0, 170 }, { 0, 120 }, { -10, 70 } }, w = { 64, 72, 90 } },
      { pts = { { 0, -40 }, { 0, -100 }, { 0, -180 } }, w = { 70, 60, 56 } },
    },
    chambers = { { -20, 10, 96 }, { 90, -20, 44 }, { -110, 4, 40 } },
    nooks = { { 110, 110, 18 }, { -60, 110, 14 }, { 70, -80, 16 } },
    pillars = { { 40, -4, 10 } },
    keep = { { -32, -150, 32, -52 }, { -144, -38, -60, 48 } },
  },
}
end)()

-- ---- plus:i3_shaft (legends22, SQ17) ------------------------------------------------------------------------------
M["plus:i3_shaft"] = (function()
-- THE OLD SHAFT BOTTOM: the drift in from the sump, the tall shaft chamber round the cage's landing, the old lamp room
-- (north-east, its bench step), a rubble bay west where the ONIX lies
return {
  cave = { cell = 10, wallH = 120, seed = 222, rough = 0.34, jag = { amp = 9, scale = 30 }, lip = { 0.25, 0.55 },
    paths = { { pts = { { 0, 160 }, { 0, 100 }, { 0, 40 } }, w = { 64, 70, 90 } } },
    chambers = { { 0, -60, 104 }, { 110, -110, 46 }, { -80, -90, 48 }, { 72, 40, 38 } },
    nooks = { { -110, 110, 16 }, { -120, 20, 16 } },
    pillars = { { -40, 20, 10 }, { 54, -20, 9 } },
    keep = { { -46, -168, 46, -100 }, { 86, -152, 148, -96 } },
  },
}
end)()

-- ---- plus:sq15_wing (legends23, SQ15; legends24: a stadium hall) ------------------------------------------------------
M["plus:sq15_wing"] = (function()
-- THE EXHIBITION WING (Phenac Stadium's side wing): the hall's corners stepped round (the stands wrap the ring in a U), the
-- STAGE's APSE at the north end, the ENTRANCE TUNNEL in from the south door
return {
  plan = { kind = "rect", wallH = 96, cell = 6,
    cut = {
      { -150, -140, -90, -116, 40 }, { -150, -116, -120, -90, 40 }, { 90, -140, 150, -116, 40 }, { 120, -116, 150, -90, 40 }, -- the apse
      { -150, 76, -132, 112, 30 }, { 132, 76, 150, 112, 30 },                                                                     -- the south corners
      { -150, 112, -26, 150, 30 }, { 26, 112, 150, 150, 30 },                                                                     -- the tunnel's walls
    },
  },
}
end)()
-- ---- plus:sq18_line (legends25, SQ18) ------------------------------------------------------------------------------
M["plus:sq18_line"] = (function()
-- THE OLD ORE LINE: the start / finish floor along the south, the climb's cutting up the west wall, the junction shelf's
-- chamber across the north, the short cut's cutting through the middle-east and the long loop's along the east wall; a rock
-- core between them
return {
  cave = { cell = 10, wallH = 90, seed = 225, rough = 0.34, jag = { amp = 8, scale = 30 }, lip = { 0.25, 0.55 },
    paths = {
      { pts = { { -160, 140 }, { -60, 146 }, { 0, 150 }, { 80, 146 }, { 160, 138 } }, w = { 60, 70, 70, 70, 60 } },   -- the platforms
      { pts = { { -130, 130 }, { -134, 40 }, { -134, -40 }, { -126, -110 } }, w = { 44, 40, 40, 44 } },               -- the climb
      { pts = { { 50, -100 }, { 72, -36 }, { 88, 30 }, { 92, 120 } }, w = { 44, 40, 40, 44 } },                        -- the short cut
      { pts = { { 140, -130 }, { 152, -40 }, { 152, 60 }, { 140, 130 } }, w = { 40, 34, 34, 40 } },                    -- the long loop
      { pts = { { -93, -100 }, { -93, -50 }, { -110, 0 } }, w = { 34, 34, 34 } },                                     -- the crews' stair
    },
    chambers = { { -60, -138, 42 }, { 20, -140, 44 }, { 100, -138, 42 } }, -- (the shelf only: the rock core runs up to its cliff)
    keep = { { -160, -176, 160, -100 }, { -150, 120, 160, 170 } },
  },
}
end)()
-- ---- plus:bt_lobby / plus:bt_arena (legends29, THE ORRE BATTLE HALL) -------------------------------------------------
M["plus:bt_lobby"] = (function()
-- the lobby: the corners stepped round, the BP counter's alcove (west) and the board's (east) cut into the side walls' ends
return {
  plan = { kind = "rect", wallH = 90, cell = 6,
    cut = { { -140, -120, -96, -96, 40 }, { 96, -120, 140, -96, 40 }, { -140, 100, -118, 140, 30 }, { 118, 100, 140, 140, 30 },
      { -140, 52, -130, 100, 10 }, { 130, 52, 140, 100, 10 } }, -- (low: south of the walk rows)
  },
}
end)()
M["plus:bt_arena"] = (function()
-- the arena: an octagon round the sand court (the stands down the long sides)
return {
  plan = { kind = "rect", wallH = 96, cell = 6,
    cut = { { -140, -130, -96, -104, 40 }, { 96, -130, 140, -104, 40 }, { -140, 104, -110, 130, 30 }, { 110, 104, 140, 130, 30 } },
  },
}
end)()
do local okM, MS = pcall(require, "src.colosseum.plus.mine.MineShapes"); if okM and type(MS) == "table" then for k, v in pairs(MS) do if M[k] == nil then M[k] = v end end end end -- cpmine2: THE BRIGHTVEIN's cave plans (mine/MineShapes: claim yard, B1 drifts, B1 haulage)
do local okS, SS = pcall(require, "src.colosseum.plus.salv.SalvShapes"); if okS and type(SS) == "table" then for k, v in pairs(SS) do if M[k] == nil then M[k] = v end end end end -- cpsalv2: SKYFALL's LONG FURROW plans (salv/SalvShapes: trench, narrows, roost)
do local okL, LS = pcall(require, "src.colosseum.plus.league.LeagueShapes"); if okL and type(LS) == "table" then for k, v in pairs(LS) do if M[k] == nil then M[k] = v end end end end -- league1: VICTORY ROAD's cave plans (league/LeagueShapes)
return M
