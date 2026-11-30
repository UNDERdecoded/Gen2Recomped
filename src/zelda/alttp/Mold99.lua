-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 99: the Moldorms' position history is written by the sprite's own
-- frame, not by the picture.
--
-- Sprite_09_GiantMoldorm (zelda3 0x869469; the GBA keeps the order) calls
-- GiantMoldorm_Draw first, every frame the sprite runs: it stores the head's
-- position at moldorm_x/y[sprite_subtype2 & 0x7F] and, from that history,
-- places segment C (0x28 back) and the tail (0x30 back), and runs the tail's
-- damage check (Moldorm_HandleTail) before the AI moves the head. Only a
-- sprite off screen skips it (Sprite_PrepOamCoordOrDoubleRet returns from
-- the whole routine: Pause97). Sprite_18_MiniMoldorm's Moldorm_Draw does the
-- same with its 32 entries.
-- The port wrote the history in its draw (Hera.drawGiant / Hera.draw), i.e.
-- once per picture: a headless game (the harness, a test) never wrote it, so
-- the Giant Moldorm's tail -- the only part that takes damage -- stayed at
-- the spawn point; and with several logic ticks per drawn frame (ZeldaRuntime
-- runs up to 8) entries were skipped, so the tail jumped to positions 128
-- frames old. Here the entry is written at the start of the sprite's update,
-- as the cartridge does; the draw's own write (the same entry, the same
-- position) stays. No ROM reads.

local bit = require("bit")
local band = bit.band

local M = { NAME = "mold99" }

function M.extract(rom, R, check) return {} end

-- the cartridge's write: Giant Moldorm 128 entries, Mini Moldorm 32
function M.record(a)
  if not a or a.dead or not a.hist then return false end
  if a.type == 0x09 then
    if a.tailOf or a.exploding then return false end
    a.hist[band(a.sub2 or 0, 0x7F)] = { a.x, a.y }
    a.s2f99 = a.sub2 or 0
    return true
  elseif a.type == 0x18 then
    if a.pitFall then return false end
    a.hist[band(a.sub2 or 0, 31)] = { a.x, a.y }
    return true
  end
  return false
end

function M.install(G)
  if G.mold99Installed then return end
  G.mold99Installed = true
  local Hera = require("src.zelda.alttp.Hera")
  local up0 = Hera.update
  Hera.update = function(self, a, lk)
    if a and (a.type == 0x09 or a.type == 0x18) then M.record(a) end
    -- the tail looks 0x30 back from the frame's own entry (the draw runs
    -- before the AI adds 1 / 2 to sprite_subtype2), not from the next one
    local b = a and a.type == 0x09 and a.tailOf
    if b and b.s2f99 and b.sub2 then
      local s2 = b.sub2
      b.sub2 = b.s2f99
      local ok, err = pcall(up0, self, a, lk)
      b.sub2 = s2
      if not ok then error(err, 0) end
      return
    end
    return up0(self, a, lk)
  end
end

return M
