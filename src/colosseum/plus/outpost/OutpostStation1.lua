-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- cpopux1 (user 2026-12-28: "I can make a stone foundation without a workbench in the build menu make sure we have a
-- workbench before we can make these with the build menu in our outposts"): THE STATION GATE of THE EDITOR's pieces.
-- Every piece the editor makes from raw materials (OutpostData3 / OutpostData14's `editor` + `cost` pieces: foundations,
-- floors, walls, openings, stairs, roofs, details, warp doors) is the same work as the kit recipes, and every structure kit
-- is a WORKBENCH recipe (OutpostData.RECIPES at = "bench") - so each one needs a WORKBENCH placed in this outpost. A build
-- may name its own station (bd.station = "furnace" | ...) or opt out (bd.station = false). Kit pieces (already crafted at
-- a bench) and moves / undo / redo of pieces you already have are never gated.
-- Pure (no love.*): OutpostEdit.check / run call M.need when the editor's edit state asks (ed.gate, set by OutpostEditor.open).

local M = {}
M.ON = true
M.stats = { refused = 0 }
M.NAMES = { workbench = "WORKBENCH", furnace = "STONE FURNACE", kiln = "BRICK KILN", sawmill = "SAWMILL", crusher = "WATERWHEEL CRUSHER" }

-- the station a build needs (nil = none)
function M.stationOf(bd)
  if not bd then return nil end
  if bd.station ~= nil then return bd.station or nil end
  if bd.editor and bd.cost then return "workbench" end
  return nil
end

-- has the base a placed piece of build `station`?
function M.has(base, station)
  for _, q in ipairs(base and base.pieces or {}) do if q and q.b == station then return true end end
  return false
end

-- the missing station for building `bd` in `base` (nil = may build)
function M.need(base, bd)
  if not M.ON then return nil end
  local s = M.stationOf(bd)
  if s and not M.has(base, s) then return s end
  return nil
end

function M.name(s) return M.NAMES[s] or tostring(s or ""):upper() end
function M.label(s) return "NEEDS A " .. M.name(s) end

return M
