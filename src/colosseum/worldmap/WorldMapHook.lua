-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE WORLD MAP SCREEN IN THE FIELD (world map round 1): installed once by
-- field/FieldScripts (one "-- wmap" line), after rounds 27 / 34 so it sits
-- on top of their map hooks. What opens the map, as in the game:
--   * a map-edge exit (a link to floor 0x38E: FieldEvents' "map" links);
--   * a script's floor change to 0x38E (native 95 / 125 through
--     field/Warp24.change - before this round such a change found no room
--     and was dropped).
-- The screen replaces the round 6 / 9 / 27 list (FieldMenus + FieldSkin +
-- Mail27); when the cache lacks window 0xBD or the place rows the list is
-- kept. A pick hands over to round 34's journey (field/World34), which now
-- also takes the west row set (the direction byte the map sets) and plays
-- the journey's sound row 0x449 (0x80025F84).

local S = require("src.colosseum.worldmap.WorldMapScreen")

local H = {}
H.WORLD_MAP = 0x38E
H.stats = { opens = 0, fromScript = 0, west = 0, east = 0 }

local function scr(E) local m = E.map; return m and m.wmap end

function H.patchEvents(E)
  if not E or E._wmap1 then return end
  E._wmap1 = true
  local oOpen, oKey, oTouch, oDraw, oAfter, oFade = E.openMap, E.menuKey, E.menuTouch, E.drawMenus, E.afterMove, E.updateFade

  function E:openMap()
    if self.map then return end
    local here = self.f and self.f.rec and self.f.rec.field and self.f.rec.field.rid
    local ok, s = pcall(S.open, self, here)
    if ok and s then
      self.map = { wmap = s, list = {}, sel = 1 }
      self.armed = false
      self.maps = (self.maps or 0) + 1
      H.stats.opens = H.stats.opens + 1
      return
    end
    if not ok then H.lastError = tostring(s) end
    return oOpen(self)
  end

  function E:menuKey(key)
    local s = scr(self)
    if s and not self.choiceBox then return s:key(key) end
    return oKey(self, key)
  end

  function E:menuTouch(L, x, y)
    local s = scr(self)
    if s and not self.choiceBox then return s:touch(x, y) end
    return oTouch(self, L, x, y)
  end

  function E:drawMenus(L)
    local s = scr(self)
    if s and not self.choiceBox then return s:draw(L) end
    return oDraw(self, L)
  end

  function E:afterMove(dt)
    local s = scr(self)
    if s then s:tick() end
    return oAfter(self, dt)
  end

  -- after the journey the destination loads at once (round 34 faded the old room in and out again)
  function E:updateFade(dt)
    local had = self._travel34 ~= nil
    local r = oFade(self, dt)
    if had and self._travel34 == nil and self.phase == "out" and self.target and self.target.wmap then self.fade = 1 end
    return r
  end
end

-- round 34's journey: the west rows (the byte 0x80025730's input sets) + the journey's sound
function H.patchJourney()
  local Wd = require("src.colosseum.field.World34")
  if Wd._wmap1 then return end
  Wd._wmap1 = true
  local oStart, oPick = Wd.start, Wd.pickRow
  local west = false
  function Wd.pickRow(counter)
    if not west then return oPick(counter) end
    local i = counter or 0
    local nxt = i + 1
    if nxt > 9 then nxt = 0 end
    return i + 1, nxt   -- rows 0..9 with their own counter (0x8047A398)
  end
  function Wd.start(f)
    west = f and f._wmapWest and true or false
    local wasWest = west
    local keep
    if west then keep = f._travel34n; f._travel34n = f._wmapWestN end
    local ok, j, why = pcall(oStart, f)
    if west then f._wmapWestN = f._travel34n; f._travel34n = keep end
    west = false
    if f then f._wmapWest = nil end
    if not ok then error(j) end
    if j then
      H.stats[wasWest and "west" or "east"] = H.stats[wasWest and "west" or "east"] + 1
      pcall(function() require("src.colosseum.ColosseumAudio").play(0x449, f.cache) end)
    end
    return j, why
  end
end

-- a script's floor change to the world map opens it (Warp24.change found no room for 0x38E)
function H.patchWarp()
  local W = require("src.colosseum.field.Warp24")
  if W._wmap1 then return end
  W._wmap1 = true
  local oChange = W.change
  function W.change(f, rid, entry)
    if rid == H.WORLD_MAP and f and f.events and f.events.openMap then
      if f.scripts and f.scripts.cut then f.scripts.cut.locked = false end
      f.events:openMap()
      H.stats.fromScript = H.stats.fromScript + 1
      return true
    end
    return oChange(f, rid, entry)
  end
end

function H.install(scripts)
  local f = scripts and scripts.f
  local E = (f and getmetatable(f.events) and getmetatable(f.events).__index) or require("src.colosseum.field.FieldEvents")
  pcall(H.patchEvents, E)
  pcall(H.patchJourney)
  pcall(H.patchWarp)
end

return H
