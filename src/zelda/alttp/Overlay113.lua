-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 113: area 0x1B's overlay 0x96 kept on through a warp (r111 / r112's
-- open point; the numbers are Overlay111's, read at import), traced with the
-- r113 kit.
--
--   Overworld_LoadOverlays2 (0x08072F1C), overlay 0x96: for the saved area
--   +0x1AA6 == 0x5B (`cmp r4, #0x5b` 0x080731C2) BG3CNT |= 3 (0x08073210);
--   == 0x1B (`cmp r4, #0x1b` 0x080731C6): the "overlay on" byte +0x9B5 is
--   cleared unless the submodule +0x9AD is 0x23 or 0x2C (`cmp r0, #0x23` /
--   `#0x2c` 0x080731D0 / 0x080731D4), then BG3CNT `=0xFC43` (priority 3,
--   0x08073246); any other area +0x9B5 = 0. Submodules 0x23 / 0x2C of the
--   overworld module are the mirror / warp sequence (0x080747B8, its
--   sub-submodule table 0x0814D678: entry 4 0x08073644 finalises the warp,
--   entry 0x0A 0x08073ACC runs LoadOverlays2). So arriving in area 0x1B (the
--   castle) by the mirror or a warp keeps the castle's 0x96 overlay shown,
--   behind BG2, until the next overlay load (the next area or the next full
--   load clears +0x9B5). Walking in, or coming out of the castle, it is off
--   (the port's only case before).
--
-- OURS: the blend is the pyramid's (BLDCNT is not written on that path; the
-- one left from the previous load is not tracked); arrival "by warp" is the
-- port's world switch (game.link.world lw <-> dw) between two frames.

local M = { NAME = "overlay113" }

function M.install(G)
  if G.overlay113Installed then return end
  G.overlay113Installed = true
  local O = require("src.zelda.alttp.Overlay111")
  local cur0 = O.current
  function O.current(game, ...)
    local r = cur0(game, ...)
    if r or M.disabled then return r end
    local t = O.T(game)
    local k = game.ov113
    if not (t and k and game.area and game.state == "play") then return r end
    local area = game.area.parent
    if area ~= k.area or game.link.world ~= k.world or area ~= t.castle then return r end
    local e = game.progress and game.progress.owEvents or {}
    local ev = function(a) return tonumber(e[tostring(a)]) or 0 end
    -- the pyramid's own mode (0x96 shown there), at the castle's priority 3
    local md = O.mode(t, t.other, t.pyramid, ev, false)
    if not md then return r end
    md = { prio = t.prioBack, blend = md.blend, eva = md.eva, evb = md.evb }
    game.ov113Shown = (game.ov113Shown or 0) + 1
    return { ov = t.other, mode = md, area = area, room = 0, key = tostring(game.link.world) .. ":" .. area .. ":" .. t.other .. ":113" }
  end
  local up0 = G.update
  function G:update(dt, ...)
    local w0, a0 = self.link and self.link.world, self.area and self.area.parent
    local s0 = self.state
    local r = up0(self, dt, ...)
    if not M.disabled then
      local w1, a1 = self.link and self.link.world, self.area and self.area.parent
      local t = O.T(self)
      if s0 == "play" and self.state == "play" and t and w0 ~= w1 and (w1 == "lw" or w1 == "dw") and (w0 == "lw" or w0 == "dw") then
        -- a warp: LoadOverlays2 in submodule 0x23 / 0x2C
        self.ov113 = (a1 == t.castle) and { area = a1, world = w1 } or nil
        if self.ov113 then self.ov113Warps = (self.ov113Warps or 0) + 1 end
      elseif self.ov113 and (self.state ~= "play" or a1 ~= self.ov113.area or w1 ~= self.ov113.world) then
        self.ov113 = nil
      end
    end
    return r
  end
end

function M.extract() return {} end

return M
