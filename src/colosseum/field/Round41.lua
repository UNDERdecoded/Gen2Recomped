-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 41'S PIECES, installed with the room's natives (FieldScripts), after round 40's:
--   * REALGAM'S DOME DOORS: the common script's function 12 (read this round:
--     a per-door branch on its 4th parameter plays the door's models
--     (natives 151 / 197 / 157), then native 34 (0x01000007, 163, room,
--     code, entry, lift id) rides to the room) - links { k = "common",
--     fn = 12, m = 1, p = { room id, entry (0-based), lift id, code } }. The
--     port never ran it, so Wes stood at the dome doors. They now warp as
--     the WARP function does (room id -> the room with that floor id, entry
--     p[2] + 1). RECONSTRUCTED: the door's own model animation (natives
--     151 / 197) is not played; the warp's usual fade stands in.
--   * the recoil of SHADOW RUSH from code (battle/Recoil41, through
--     BattleRules' recoil line - no install needed).

local M = {}
M.FN_DOME = 12
M.stats = { domeLinks = 0, domeWarps = 0 }

-- the room archive whose floor id is rid (nil when not in the cache)
local function roomByRid(f, rid)
  for _, rec in ipairs(f.rooms or {}) do
    if rec.field and rec.field.rid == rid then return rec.archive end
  end
end

-- the links of rec with the dome doors as warps (pure on its inputs)
function M.links(f, list)
  local out, changed
  for i, k in ipairs(list or {}) do
    if k.k == "common" and k.fn == M.FN_DOME and k.m == 1 and type(k.p) == "table" and type(k.p[1]) == "number" then
      if not out then out = {}; for j = 1, i - 1 do out[j] = list[j] end end
      local to = roomByRid(f, k.p[1])
      out[#out + 1] = { t = k.t, m = 1, k = "warp", to = to or false, e = (k.p[2] or 0) + 1, rid = k.p[1], dome41 = true }
      changed = true
    elseif out then
      out[#out + 1] = k
    end
  end
  return changed and out or list
end

function M.installEvents()
  local E = require("src.colosseum.field.FieldEvents")
  if E._r41 then return end
  E._r41 = true
  local oLinks = E.links
  function E:links(rec)
    local list = oLinks(self, rec)
    if not (self.f and rec) then return list end
    self._links41 = self._links41 or setmetatable({}, { __mode = "k" })
    local c = self._links41[rec]
    if c == nil then
      c = M.links(self.f, list)
      if c ~= list then for _, k in ipairs(c) do if k.dome41 then M.stats.domeLinks = M.stats.domeLinks + 1 end end end
      self._links41[rec] = c
    end
    return c
  end
  local oStart = E.startWarp
  function E:startWarp(k)
    if k and k.dome41 then M.stats.domeWarps = M.stats.domeWarps + 1 end
    return oStart(self, k)
  end
end

function M.install(scripts, t)
  pcall(M.installEvents)
end

return M
