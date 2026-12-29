-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ CPLUS-SALVAGE-2 (cpsalv2, user 2026-12-26): THE LONG FURROW's shaped plans (chapter SV "SKYFALL"; quests/salv.lua).
-- Merged into legends/LegendShapeRooms (one tagged line, as mine/MineShapes) and cut by polish/PolishShape.cave: the floor is
-- the union of winding PATHS (points + widths), CHAMBERS and NOOKS minus standing PILLARS; the sand-rock outside it is the
-- collision and is drawn as one sculpted surface (polish/PolishSculpt), so the walls are curved and the collision follows them.
-- The user's bar for these areas (the mine's rules, kept for SKYFALL): "maze like ... don't just make it square rooms, make sure
-- it's highly detailed, polished and not cluttered" -> each area is branching ways - forks, a loop round a rock island, dead
-- ends that hold an optional item, squeezes opening into bays - with one landmark per branch (the fallen rib, the shelters'
-- line, the fulgurite spire, the nest) so the maze stays readable. Pure data.
local M = {}
local CAM = { sculpt = { over = 2 }, rise = 0.1, camCut = { h = 12 } }
local function spec(t) for k, v in pairs(CAM) do if t[k] == nil then t[k] = v end end; return t end

-- THE TRENCH (plus:salv_trench): the crash gouge. In from SKYFALL CAMP (south) to THE FORK. EAST: the WINCH BAY (the fallen rib
-- over the PLATING STACK, two counterweight cages on its ledges: T1 THE WINCH). MIDDLE: THE STORM CHANNEL (timed gusts down the
-- gouge, hull-plate shelters: T2) to the rejoin bowl and THE CLINKER SQUEEZE (ROCK SMASH) out to the Narrows (north). WEST: the
-- looter's cut - a loop round a sand-rock island to a glass-plugged dead end (ROCK SMASH, an optional find).
-- cpsalv5: each room's own sculpt table with SANDSTONE BEDS on the faces (PolishSculpt.strataMul; was the shared CAM one)
local function beds(period, wave, amp, seam) return { over = 2, strata = { period = period, wave = wave, amp = amp, seam = seam,
  warm = { 1.12, 1.0, 0.84 }, cool = { 0.86, 0.87, 0.95 } } } end -- cpsalv5; cpsalv6: warm / cool beds further apart (was 1.09 1.0 0.88 / 0.9 0.9 0.95)
-- cpsalv8: build-right c SOUTH MED (zoom cam: camera-side rock 46-50 u over Wes, 14-15 % of the frame) -> that rock's cap lower
-- (PolishSculpt zoomH, default 66; as MineShapes' cpmine8 rooms use 40)
local function zoomLow(t, h) t.zoomH = h; return t end
M["plus:salv_trench"] = spec({
  keepProps = { "^tr_" },
  sculpt = beds(13, 5, 1.5, 0.46), -- cpsalv5: the gouge's slumped walls cut through bedded sand-rock; cpsalv6: amp 1.5 / seam 0.46 (was 0.9 / 0.34: the sliced beds read faintly under the busy rock picture, SALVAGE-6 r3)
  cave = { cell = 12, wallH = 96, seed = 2201, rough = 0.4, jag = { amp = 12, scale = 34 }, lip = { 0.25, 0.55 },
    keep = { { -14, -205, 14, 95 } },   -- the storm channel's spine (the gust strip runs straight down it)
    paths = {
      { pts = { { 0, 330 }, { 0, 250 }, { -20, 180 }, { 0, 130 } }, w = { 60, 90, 110, 120 } },                                   -- the way in
      { pts = { { 40, 110 }, { 130, 100 }, { 200, 40 }, { 215, -20 } }, w = { 70, 64, 64, 80 } },                                 -- EAST to the winch bay
      { pts = { { 0, 110 }, { 6, 40 }, { -6, -40 }, { 0, -120 }, { 0, -200 } }, w = { 84, 80, 80, 80, 84 } },                     -- the STORM CHANNEL
      { pts = { { -40, 110 }, { -130, 110 }, { -200, 60 }, { -230, -10 } }, w = { 60, 56, 52, 52 } },                             -- WEST, the looter's cut
      { pts = { { -130, 110 }, { -150, 30 }, { -230, -10 } }, w = { 46, 44, 52 } },                                               -- ... its loop
      { pts = { { -230, -10 }, { -220, -45 }, { -212, -70 } }, w = { 46, 26, 34 } },                                               -- ... the glass plug squeeze
      { pts = { { 0, -215 }, { 0, -265 }, { 0, -305 }, { 0, -360 } }, w = { 70, 26, 26, 52 } },                                    -- THE CLINKER SQUEEZE north
    },
    chambers = { { 0, 125, 92 }, { 210, -80, 100 }, { 0, -218, 64 } },
    nooks = { { -212, -82, 22 }, { 92, 170, 22 }, { -70, 200, 18 }, { 290, -60, 16 }, { 64, -238, 16 } },
    pillars = { { -185, 62, 24 }, { 120, 160, 16 }, { -90, -160, 12 }, { 300, 40, 12 } },
  },
})

-- THE GLASS NARROWS (plus:salv_narrows): a fulgurite field the core's heat glassed. In from the Trench (south), four switchback
-- legs zig-zag north between glass-veined ridges - a side cave off the second leg's east end (a hidden find), a glass-plugged
-- squeeze on the third leg (ROCK SMASH) - to the Roost's foot, where SCRAPKING JUDD waits (north).
M["plus:salv_narrows"] = spec({
  keepProps = { "^na_" },
  sculpt = zoomLow(beds(11, 4, 1.4, 0.42), 40), -- cpsalv8: zoomLow 40; cpsalv5; cpsalv6: amp 1.4 / seam 0.42 (was 0.8 / 0.3)
  cave = { cell = 12, wallH = 100, seed = 2202, rough = 0.44, jag = { amp = 13, scale = 32 }, lip = { 0.25, 0.55 },
    paths = {
      { pts = { { 0, 320 }, { 0, 240 }, { -120, 200 }, { -200, 150 } }, w = { 60, 62, 56, 64 } },                                 -- leg 1 (west)
      { pts = { { -200, 150 }, { -80, 110 }, { 80, 80 }, { 200, 40 } }, w = { 60, 54, 54, 64 } },                                 -- leg 2 (east)
      { pts = { { 200, 40 }, { 250, 100 } }, w = { 40, 34 } },                                                                     -- ... the side cave
      { pts = { { 200, 40 }, { 100, -30 }, { 20, -30 }, { -60, -30 }, { -200, -100 } }, w = { 64, 54, 26, 50, 64 } },             -- leg 3 (west) + the squeeze
      { pts = { { -200, -100 }, { -120, -180 }, { 0, -240 }, { 0, -350 } }, w = { 60, 58, 80, 54 } },                             -- leg 4 to the Roost's foot
    },
    chambers = { { -200, 150, 52 }, { 200, 40, 54 }, { -200, -100, 54 }, { 0, -255, 80 } },
    nooks = { { 254, 110, 22 }, { 60, 116, 18 }, { -110, -60, 16 }, { 92, -222, 18 } },
    pillars = { { 0, 175, 18 }, { -10, 30, 16 }, { 70, -110, 14 }, { -60, -250, 12 } },
  },
})

-- cpsalv7: THE HUMMING HOLLOW (plus:salv_hollow): the cave behind the Narrows' east side cave, where the core's lightning glassed
-- the rock into singing fulgurite. In from the side cave (south) up a short winding way into THE SPIRE HALL (three fulgurite
-- spires: the POWER CELLS' tuning puzzle), the CELL RACK's niche north, a west branch to a static-charged dead end (a find).
M["plus:salv_hollow"] = spec({
  keepProps = { "^ho_" },
  sculpt = zoomLow(beds(10, 4, 1.2, 0.36), 40),   -- cpsalv8: zoomLow 40 (c SOUTH MED)
  cave = { cell = 12, wallH = 96, seed = 2207, rough = 0.42, jag = { amp = 11, scale = 30 }, lip = { 0.25, 0.55 },
    paths = {
      { pts = { { 0, 200 }, { 0, 140 }, { -24, 80 }, { 0, 30 } }, w = { 52, 54, 58, 64 } },                                         -- the way in
      { pts = { { 0, -30 }, { 12, -90 }, { 10, -118 } }, w = { 48, 44, 44 } },                                                       -- to the rack's niche
      { pts = { { -40, 40 }, { -104, 22 }, { -128, -30 } }, w = { 42, 38, 36 } },                                                    -- the west branch
      { pts = { { 70, 20 }, { 118, 6 }, { 146, 40 } }, w = { 38, 32, 28 } },                                                         -- cpsalv8: an east crevice (build-right cave compactness 8.0 < 10)
    },
    chambers = { { 0, 0, 84 }, { 10, -132, 42 } },
    nooks = { { -132, -48, 22 }, { 150, 48, 18 }, { -52, 124, 16 } },   -- cpsalv8: + the crevice's end, a bay on the way in
    pillars = { { 64, 120, 14 } },
  },
})

-- THE IRON ROOST (plus:salv_roost): the mesa top, open sky, a low broken rim. In from the Narrows' climb (south), switchback
-- ledges wind up round two outcrops - a dead-end lookout (east) - to the NEST (north): three STABILIZER FINS wedged in a ring
-- of torn plates (R1 THE THREE FINS).
M["plus:salv_roost"] = spec({
  keepProps = { "^ro_" },
  sculpt = beds(8, 3, 1.2, 0.36), -- cpsalv5: the mesa's low rim (34 u) - thinner beds; cpsalv6: amp 1.2 / seam 0.36 (was 0.7 / 0.26)
  cave = { cell = 12, wallH = 34, seed = 2203, rough = 0.5, jag = { amp = 14, scale = 30 }, lip = { 0.25, 0.55 },
    paths = {
      { pts = { { 0, 300 }, { 0, 210 }, { -140, 150 }, { -200, 60 }, { -120, 0 }, { 40, -20 } }, w = { 60, 66, 60, 62, 60, 66 } },
      { pts = { { 40, -20 }, { 160, -80 }, { 120, -160 }, { 0, -200 } }, w = { 64, 60, 60, 80 } },
      { pts = { { 40, -20 }, { 180, 60 }, { 230, 120 } }, w = { 50, 46, 40 } },                                                     -- the lookout (dead end)
    },
    chambers = { { 0, -215, 96 }, { -200, 60, 58 } },
    nooks = { { 236, 132, 20 }, { -230, 110, 16 }, { 190, -110, 16 } },
    pillars = { { -60, 110, 26 }, { 90, 60, 22 }, { 60, -110, 14 } },
  },
})

return M
