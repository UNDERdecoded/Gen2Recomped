-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ CPLUS-LEAGUE-1 (tag "-- league1"; COLOSSEUM_PLUS.md 50): the ORGANIC SHAPES of VICTORY ROAD's caves, in
-- legends/LegendShape's spec format (merged into legends/LegendShapeRooms by one "-- league1" line there). Each spec is
-- the floor plan the rock is cut round: winding passages (`paths`: points + widths, 50-150 u as doc 23's standard),
-- chambers, nooks, standing rock PILLARS (perimeter for doc 23's compactness, and landmarks: >= 900 u2), raised levels;
-- `ramps` are the flights between levels. `sculpt` / `rise` / `camCut` = the camera rule (polish13's frame rule: the
-- rock on the camera side stands only 2 u over the frame's bottom ray; build-right c SOUTH). Every door / trigger /
-- person / obstacle keeps its own floor (LegendShape's autoKeep), so the shape can never bury one. Pure data.
local M = {}
local CAM = { sculpt = { over = 2 }, rise = 0.1, camCut = { h = 12 } }
local function spec(t) for k, v in pairs(CAM) do if t[k] == nil then t[k] = v end end; return t end

-- VR 1 THE WARDEN'S HALL: in from R13's mouth (south) up the carved BADGE WAY to the great chamber round its standing
-- rock; the east TERRACE (18) by its stair; the north tunnel sealed by a cracked rock (ROCK SMASH); a west passage to a
-- second crack (an item).
M["plus:vr_gate"] = spec({
  keepProps = { "^vg_" },
  cave = { cell = 12, wallH = 60, seed = 501, rough = 0.32, jag = { amp = 10, scale = 30 }, lip = { 0.28, 0.6 },
    paths = {
      { pts = { { 0, 270 }, { 0, 200 }, { 0, 120 }, { 10, 40 }, { 0, -40 }, { -10, -130 }, { 0, -220 }, { 0, -275 } }, w = { 60, 120, 120, 120, 150, 120, 70, 50 } },
      { pts = { { -10, 0 }, { -90, -10 }, { -165, -40 } }, w = { 70, 60, 50 } },
      { pts = { { 10, 60 }, { 80, 60 }, { 130, 60 } }, w = { 70, 90, 110 } },
    },
    chambers = { { 0, -40, 90 }, { 130, 60, 60 } },
    nooks = { { -80, 160, 22 }, { -190, -40, 18 }, { 60, -150, 16 }, { -70, -170, 14 } },
    pillars = { { 0, -14, 18 }, { -60, -100, 12 }, { 50, -60, 10 } },
    levels = { { circle = { 130, 60, 62 }, h = 18 } },
  },
  ramps = { { 38, 40, 68, 80, 0, 18, axis = "x" } },
})

-- VR 2 THE BOULDER GALLERY: a gallery bending west; a CREVICE (two 24 u cells) splits it where the rock pinches; two
-- boulders wait south of it; past it the NORTH LEDGE (24) whose stair has broken away (a STRENGTH stepslot) holds the
-- way on; a side bay east with the gallery's find.
M["plus:vr_gallery"] = spec({
  keepProps = { "^vy_" },
  cave = { cell = 12, wallH = 60, seed = 502, rough = 0.32, jag = { amp = 10, scale = 30 }, lip = { 0.28, 0.6 },
    paths = {
      { pts = { { 0, 255 }, { 0, 180 }, { -20, 100 }, { -30, 40 }, { -40, -40 }, { -40, -150 }, { 0, -230 }, { 0, -285 } }, w = { 60, 140, 150, 60, 150, 180, 150, 50 } },
      { pts = { { -20, 130 }, { 110, 120 }, { 175, 80 } }, w = { 90, 80, 60 } },
    },
    chambers = { { -40, -110, 100 } },
    nooks = { { 80, -60, 16 }, { 60, -250, 14 }, { -100, -40, 14 }, { 150, 140, 14 }, { -90, -200, 12 }, { 70, 220, 12 }, { -150, -120, 14 }, { 50, -120, 12 }, { -140, 100, 12 }, { 140, -230, 12 }, { -140, -250, 12 } },
    pillars = { { 20, 160, 17 }, { -70, -80, 14 }, { 10, -140, 12 }, { -60, 205, 9 }, { 60, 110, 9 }, { -100, -150, 10 }, { 30, -205, 9 }, { 60, -40, 8 }, { -110, -110, 9 }, { 40, -160, 8 }, { -130, -20, 8 }, { 110, 170, 8 }, { 34, 222, 7 } },
    levels = { { rect = { -200, -300, 200, -170 }, h = 24 } },
  },
})

-- VR 3 THE BLIND DEEP: a black cavern (FLASH / the LIGHT call) round a great standing rock; three pools of old lamp light;
-- a dead SHORING WINCH (a `relay`: SPARK powers it) lifts the cage gate across the north passage; beyond it the rangers'
-- timber shoring still closes the way to the UNDERLAKE (VR 4, a later round).
M["plus:vr_deep"] = spec({
  keepProps = { "^vd_" },
  cave = { cell = 12, wallH = 60, seed = 503, rough = 0.34, jag = { amp = 12, scale = 30 }, lip = { 0.28, 0.6 },
    paths = {
      { pts = { { 0, 255 }, { 20, 170 }, { 60, 80 }, { 20, 0 }, { -60, -80 }, { -30, -170 }, { 0, -240 }, { 0, -285 } }, w = { 60, 120, 140, 150, 140, 120, 90, 50 } },
    },
    chambers = { { 40, 60, 100 }, { -50, -100, 90 } },
    nooks = { { -120, -60, 22 }, { 120, 140, 16 }, { 90, -100, 14 }, { -80, 40, 16 }, { 140, 0, 14 }, { -60, 210, 12 } },
    pillars = { { 0, 20, 18 }, { -60, -120, 14 }, { 70, 110, 12 }, { 40, 170, 10 }, { -40, -40, 10 }, { 110, 30, 9 }, { 10, -130, 8 } },
  },
})

return M
