-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- NATIVE 95 IS A ROOM CHANGE, AND AN ENTRY PAST THE ROOM'S LIST (round 24).
-- From start.dol:
--   * NATIVE 95 (room, entry), 0x80113828, fills the transition record
--     (0x80408378: +0 the floor left, +4 the room, +8 pending, +0xC the
--     entry) exactly as native 125 (room, entry, k) does, without 125's
--     sound (0x3F9 when k is 1 or less than 0). Round 8 kept it quiet and
--     round 14 played it as a sound effect: both wrong. 59 calls on the USA
--     disc (the end of a scene: Pyrite building 4F's scene leaves by
--     95 (M2_out, 180)).
--   * THE ARRIVAL (0x801129CC): an entry index within the room's entry list
--     places the player there; an index PAST the list (180 / 200 in the
--     scripts) places the player at (0, 0, 0) facing 0 - the arrival
--     room's own script then moves him (M2_out's main loop, came from 4F:
--     its scene puts Wes in front of the building).
-- Round 8's 125 handler wrapped a past-the-list entry round the list
-- (Field:spawn); that is kept for entries inside it and replaced past it.
-- Also: round 22's "continue where saved" set the spot during the scripts'
-- install, which runs BEFORE Field:spawn - the spawn put the player back on
-- the entry; the spawn now keeps the saved spot (f._continueAt).
-- RECONSTRUCTED: the y of (0, 0, 0) is the floor under it (nearest floor
-- when there is none), so the port's walker stands on something.

local M = {}
M.N = { ROOM = 95, WARP = 125 }
M.stats = { changes = 0, origin = 0 }

local function num(v) return type(v) == "number" and v or 0 end

-- run a room change (room id, entry): the port's field warp; true when started
function M.change(f, rid, entry)
  local ev = f and f.events
  local target
  for _, rec in ipairs(f and f.rooms or {}) do
    if rec.field and rec.field.rid == rid and rec.name == rec.archive then target = rec; break end
  end
  if not (ev and target) then return false end
  local n = #(target.field.entries or {})
  if f.scripts and f.scripts.cut then f.scripts.cut.locked = false end
  f._warp24origin = entry >= n or nil
  ev:startWarp({ k = "warp", to = target.archive, e = entry + 1, t = -1 })
  pcall(require("src.colosseum.field.Warp82").kill, f, "native 95") -- r82: the room's threads end with the room change (0x800FF58C)
  M.stats.changes = M.stats.changes + 1
  return true
end

-- Field:spawn wrapped: an arrival flagged "past the list" goes to the origin
function M.wrapSpawn(f)
  if f._warp24 then return end
  f._warp24 = true
  local oSpawn = f.spawn
  f.spawn = function(self, k)
    if self._continueAt then
      -- a continued game (Field22): the saved spot, not the entry (Field22 sets it before the spawn)
      local at = self._continueAt
      self._continueAt = nil
      if self.rec and self.rec.archive == at.room then
        local p = self.player
        p.x, p.y, p.z, p.facing = at.x, at.y, at.z, at.f or 0
        M.stats.continued = (M.stats.continued or 0) + 1
        return
      end
    end
    if self._warp24origin then
      self._warp24origin = nil
      local p = self.player
      local y = self.coll and self.coll:floorAt(0, 0, 50, 100)
      if y then p.x, p.y, p.z = 0, y, 0
      else
        local c = self.coll and self.coll:nearestFloor(0, 0)
        if c then p.x, p.y, p.z = c[1], c[2], c[3] end
      end
      p.facing = 0
      self.entryIx = nil
      M.stats.origin = M.stats.origin + 1
      return
    end
    return oSpawn(self, k)
  end
end

function M.install(scripts, t)
  local f = scripts.f
  if not f then return end
  M.wrapSpawn(f)
  pcall(function() require("src.colosseum.field.Items24").install() end) -- round 24: key items by the scripts' numbers
  local H = require("src.colosseum.ScriptNatives").HANDLED
  local function h(n, fn) t[n] = fn; H[n] = true end
  h(M.N.ROOM, function(_, _, a)
    M.change(f, num(a[2]), num(a[3]))
    return 0
  end)
  local o125 = t[M.N.WARP]
  h(M.N.WARP, function(vm, th, a)
    local rid, entry = num(a[2]), num(a[3])
    local target
    for _, rec in ipairs(f.rooms or {}) do
      if rec.field and rec.field.rid == rid and rec.name == rec.archive then target = rec; break end
    end
    f._warp24origin = (target and entry >= #(target.field.entries or {})) or nil
    if o125 then return o125(vm, th, a) end
    M.change(f, rid, entry)
    return 0
  end)
end

return M
