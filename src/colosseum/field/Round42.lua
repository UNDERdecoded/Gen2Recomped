-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 42'S PIECES, installed with the room's natives (FieldScripts), after round 41's:
--   * THE COME-NEAR DOME / TOWER DOORS: common function 12 rows with method 2
--     (come near: Realgam Tower's 1F -> 2F lift and 2F's two doors) were
--     left out by round 41 (method 1 only), so the tower's upper floors had
--     no way in. They now warp the same way (the method-2 trigger plane is
--     touched as Wes walks onto it, as the doors' own planes are).
--   * THE ROOM-ENTRY STALL (SaveQueue42): the room-entry save's file writes
--     go to a worker thread (3-8 s frames measured; see that file).
--     M.SAVE_QUEUE = false keeps them synchronous.
local M = {}
M.stats = { nearLinks = 0 }

local function roomByRid(f, rid)
  for _, rec in ipairs(f.rooms or {}) do
    if rec.field and rec.field.rid == rid then return rec.archive end
  end
end

-- the links with the method-2 function-12 rows as warps (pure on its inputs)
function M.links(f, list)
  local out, changed
  for i, k in ipairs(list or {}) do
    if k.k == "common" and k.fn == 12 and k.m == 2 and type(k.p) == "table" and type(k.p[1]) == "number" then
      if not out then out = {}; for j = 1, i - 1 do out[j] = list[j] end end
      out[#out + 1] = { t = k.t, m = 1, k = "warp", to = roomByRid(f, k.p[1]) or false, e = (k.p[2] or 0) + 1, rid = k.p[1], dome41 = true, near42 = true }
      changed = true
    elseif out then
      out[#out + 1] = k
    end
  end
  return changed and out or list
end

function M.installEvents()
  local E = require("src.colosseum.field.FieldEvents")
  if E._r42 then return end
  E._r42 = true
  local oLinks = E.links
  function E:links(rec)
    local list = oLinks(self, rec)
    if not (self.f and rec) then return list end
    self._links42 = self._links42 or setmetatable({}, { __mode = "k" })
    local c = self._links42[rec]
    if c == nil then
      c = M.links(self.f, list)
      if c ~= list then for _, k in ipairs(c) do if k.near42 then M.stats.nearLinks = M.stats.nearLinks + 1 end end end
      self._links42[rec] = c
    end
    return c
  end
end

function M.install(scripts, t)
  pcall(M.installEvents)
  if M.SAVE_QUEUE ~= false then pcall(function() require("src.colosseum.field.SaveQueue42").install(scripts) end) end
end

return M
