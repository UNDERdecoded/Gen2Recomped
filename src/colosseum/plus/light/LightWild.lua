-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LIGHT round 3: DAY / NIGHT WILD TABLES for + ROOM zones (COLOSSEUM_PLUS.md 10.5: the plan's area tables come
-- in `day` / `night` pairs - Relic Hollow: Unown / Abra / Ralts / Baltoy by day, Unown / Drowzee / Misdreavus by night).
-- The road segments already roll their biome's `night` table (road/RoadZones); a room's encounter zone had one table.
-- A zone may now name its night table:
--
--   zones = { { id, x, y, z, w, d, table = "<day table>", night = "<night table>"?, dusk = ?, dawn = ? } }
--
-- The clock is the road's (road/RoadPatch: the real clock, or the dev clock file in developer runs); dawn / dusk roll the
-- zone's own `dawn` / `dusk` table if it has one, else the day table (the road's rule). No shared file is edited: the
-- PlusField class's startWild is wrapped once at run time (LightField.install); a zone without `night` is unchanged.

local M = {}
M.stats = { swaps = 0, rolls = 0 }

-- the clock's phase now ("night" | "dawn" | "day" | "dusk")
function M.phase()
  if M.forcePhase then return M.forcePhase end
  local ok, RP = pcall(require, "src.colosseum.plus.road.RoadPatch")
  if not ok then return "day" end
  local okL, l = pcall(function() return RP.lightAt((RP.clockMinutes())) end)
  return okL and l and l.phase or "day"
end

-- pure: the table a zone rolls in a phase
function M.tableFor(zone, phase)
  if type(zone) ~= "table" then return nil end
  return (phase and zone[phase] ~= nil and type(zone[phase]) == "string" and phase ~= "table" and zone[phase]) or zone.table
end

-- the zone record of a room set by id
local function zoneOf(set, id)
  for _, z in ipairs((set and set.zones) or {}) do if z.id == id then return z end end
  return nil
end

function M.install()
  local ok, PF = pcall(require, "src.colosseum.plus.PlusField")
  if not ok or type(PF) ~= "table" or PF._light3wild or type(PF.startWild) ~= "function" then return false end
  PF._light3wild = true
  local o = PF.startWild
  PF.startWild = function(self, ref, zoneId, stage)
    M.stats.rolls = M.stats.rolls + 1
    if zoneId then
      local okZ, z = pcall(function() local f = self:field(); return f and zoneOf(self:roomSet(f), zoneId) end)
      if okZ and z and (z.night or z.dusk or z.dawn) and ref == z.table then
        local ph = M.phase()
        local t = M.tableFor(z, ph)
        if t and t ~= ref then ref = t; M.stats.swaps = M.stats.swaps + 1; M.last = { zone = zoneId, phase = ph, table = t } end
      end
    end
    return o(self, ref, zoneId, stage)
  end
  return true
end

return M
