-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE HEART GAUGE WHILE WALKING (round 20), installed by field/FieldScripts.
--
-- start.dol 0x801ED3B8 runs once a step: every Shadow POKeMON in the party
-- counts its steps and at 256 the gauge changes by action 1 (the heart
-- tables x the nature's pair: Battle20Import.change) and the count starts
-- again. RECONSTRUCTED: what a "step" is in a free-moving field - here every
-- STEP_UNITS of distance Wes walks (the game calls the counter from its walk
-- code, not read).

local M = {}
M.STEPS = 256
M.STEP_UNITS = 12
M.stats = { steps = 0, changes = 0 }

function M.step(f, members)
  local d = require("src.colosseum.battle.Battle20").data(f)
  local B20 = require("src.colosseum.Battle20Import")
  for _, m in ipairs(members or {}) do
    if m.shadow and d and d.heart and d.heart[m.shadow] then
      m.heart = m.heart or d.heart[m.shadow].points * 100
      m.steps20 = (m.steps20 or 0) + 1
      if m.steps20 >= M.STEPS then
        m.steps20 = 0
        local nat = m.nature or (m.pid and m.pid % 25) or 0
        local before = m.heart
        m.heart = B20.change(d, m.heart, nat, 1)
        if m.heart ~= before then M.stats.changes = M.stats.changes + 1 end
      end
    end
  end
end

-- THE SUMMARY'S SHADOW AURA (FieldSummary17 calls this before the model's picture): the game plays
-- an effect (ids 0x25 / 0x87 from the member's Shadow flags: not decoded); here the model's own
-- silhouette, tinted dark violet, drawn around it in a slow pulse (RECONSTRUCTED look)
M.AURA = { 0.22, 0.02, 0.30 }
function M.aura(cv, box, w, h, m)
  local g = love.graphics
  local t = love.timer.getTime()
  local pulse = 0.55 + 0.25 * math.sin(t * 3)
  local sx, sy = box.w / w, box.h / h
  g.setColor(M.AURA[1], M.AURA[2], M.AURA[3], 0.35 * pulse)
  for k = 0, 7 do
    local a = k * math.pi / 4 + t * 0.6
    local r = 3 + 2 * pulse
    g.draw(cv, box.x + math.cos(a) * r, box.y + math.sin(a) * r - 1.5, 0, sx, sy)
  end
  g.setColor(1, 1, 1, 1)
  M.stats.auras = (M.stats.auras or 0) + 1
end

function M.install(scripts)
  local f = scripts and scripts.f
  if not f or f._field20 then return end
  f._field20 = true
  local F = getmetatable(f) and getmetatable(f).__index or {}
  local orig = f.update or F.update
  f.update = function(self, dt, ...)
    local p = self.player
    local x0, z0 = p and p.x, p and p.z
    local r = orig(self, dt, ...)
    if p and x0 and not self.battle then
      local dx, dz = (p.x or x0) - x0, (p.z or z0) - z0
      local dist = math.sqrt(dx * dx + dz * dz)
      if dist > 0 and dist < 50 then
        self.walk20 = (self.walk20 or 0) + dist
        while self.walk20 >= M.STEP_UNITS do
          self.walk20 = self.walk20 - M.STEP_UNITS
          M.stats.steps = M.stats.steps + 1
          local shop = self.scripts and self.scripts.shop
          if shop and shop.st then pcall(M.step, self, shop.st.party) end
        end
      end
    end
    return r
  end
end

return M
