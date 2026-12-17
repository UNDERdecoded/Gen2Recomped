-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- BATTLE MOVES' EFFECTS (round 33): the move -> sequence table (start.dol,
-- Wzx33Import) picks a move's attack and damage sequences; their type-3
-- records' particle banks give the pictures (the banks' texture groups).
--
-- FROM CODE: which sequences a move plays (attack on the user, damage on the
-- target: 0x801DDC10's kinds 1 / 2), the pictures (the banks' own images).
-- RECONSTRUCTED: the particle generators' programs (the GPT1 particle part)
-- and the type-4 commands are not run. Each texture group of the sequence's
-- banks plays as a flip-book billboard: the attack's groups at the user,
-- drifting toward the target over the motion; the damage's at the target;
-- additive blending; 0.7 s per sequence. The game's own motion, counts,
-- colours and sizes come from the generator programs (not read).

local M = {}
M.SEQ_TIME, M.SIZE, M.HEIGHT = 0.7, 1.6, 12
M.stats = { started = 0, drawn = 0, missing = 0, ms = 0, lastMove = 0 }

function M.data(f)
  if not f then return nil end
  if f._wzx33 == nil then
    local ok, v = pcall(f.cache.loadLua, f.cache, require("src.colosseum.Wzx33Import").PATH)
    f._wzx33 = ok and type(v) == "table" and v or false
  end
  return f._wzx33 or nil
end

-- the flip-books of one sequence (archive id): { { frames = {file...}, w, h } }
function M.books(d, archiveId)
  local b = d and d.banks and d.banks[archiveId]
  if not b then return nil end
  local out = {}
  for _, r in ipairs(b.records or {}) do
    for _, g in ipairs(r.groups or {}) do
      if g.frames and #g.frames > 0 then out[#out + 1] = { frames = g.frames, w = g.w, h = g.h } end
    end
  end
  return #out > 0 and out or nil
end

-- the effects to play for a move: { attack = books|nil, damage = books|nil }
function M.forMove(d, move)
  local r = d and d.moves and d.moves[move]
  if not r then return nil end
  return { attack = r.attack and M.books(d, r.attack[1]), damage = r.damage and M.books(d, r.damage[1]) }
end

function M.install()
  local BA = require("src.colosseum.battle.BattleApp")
  if BA._wzx33 then return end
  BA._wzx33 = true
  local oNext, oDraw3d = BA.next, BA.draw3d
  function BA:next(...)
    local r = oNext(self, ...)
    local e = self.cur
    if e then
      local ok, err = pcall(M.onEvent, self, e)
      if not ok then M.lastError = tostring(err) end
    end
    return r
  end
  function BA:draw3d(L, ...)
    local r = oDraw3d(self, L, ...)
    if self.fx33 and #self.fx33 > 0 then
      local ok, err = pcall(M.draw, self, L)
      if not ok then M.lastError = tostring(err) end
    end
    return r
  end
end

function M.onEvent(self, e)
  -- "<mon> used <move>!" names the move (BattleRules: message 30349, var 0x28)
  if e.t == "msg" and e.vars and type(e.vars[0x28]) == "table" and e.vars[0x28].move then
    self.move33 = { mon = e.vars[0x0F], move = e.vars[0x28].move }
    self.pendingDamage33 = nil -- round 34: a missed move's damage picture is not carried into the next one
    return
  end
  if e.t ~= "motion" then return end
  local d = M.data(self.f)
  if not d then return end
  local mv = self.move33
  if (e.motion == "attack" or e.motion == "special") and mv and mv.mon == e.mon then
    local fx = M.forMove(d, mv.move)
    M.stats.lastMove = mv.move
    if not fx then M.stats.missing = M.stats.missing + 1; return end
    self.fx33 = self.fx33 or {}
    local tgt = e.targets and e.targets[1]
    if fx.attack then
      self.fx33[#self.fx33 + 1] = { books = fx.attack, from = e.mon, to = tgt, t0 = self.t, dur = M.SEQ_TIME, travel = true }
      M.stats.started = M.stats.started + 1
    end
    self.pendingDamage33 = fx.damage and { books = fx.damage, mon = tgt, user = e.mon } or nil
  elseif e.motion == "damage" and self.pendingDamage33 then
    -- round 34: the damage picture belongs to the move's TARGET: a damage motion of
    -- anyone else (the user's own recoil, the next attack's hit on the user) does not
    -- take it (round 33 showed BITE's puff on the biter); it is placed at the target
    local p = self.pendingDamage33
    if (p.mon ~= nil and e.mon ~= p.mon) or (p.mon == nil and e.mon == p.user) then
      M.stats.skippedDamage = (M.stats.skippedDamage or 0) + 1
      return
    end
    self.pendingDamage33 = nil
    self.fx33 = self.fx33 or {}
    self.fx33[#self.fx33 + 1] = { books = p.books, from = p.mon or e.mon, t0 = self.t, dur = M.SEQ_TIME }
    M.stats.started = M.stats.started + 1
  end
end

local function spot(self, mon)
  local a = mon and self.actors and self.actors[mon]
  if not a then return nil end
  return a.x or 0, (a.y or 0) + M.HEIGHT, a.z or 0
end

function M.draw(self, L)
  local t0 = love.timer.getTime()
  local g = love.graphics
  local ui = require("src.colosseum.field.GameUi").get(self.f)
  if not ui then return end
  local keep = {}
  g.push("all")
  g.setBlendMode("add")
  for _, fx in ipairs(self.fx33) do
    local k = (self.t - fx.t0) / fx.dur
    if k < 1 then
      keep[#keep + 1] = fx
      local x, y, z = spot(self, fx.from)
      if fx.travel and fx.to then
        local x2, y2, z2 = spot(self, fx.to)
        if x2 then x, y, z = x + (x2 - x) * k, y + (y2 - y) * k, z + (z2 - z) * k end
      end
      if x then
        local sx, sy = self:project(ui, L, x, y, z)
        if sx then
          local s = ui.s or 1
          local px, py = sx * s + (ui.ox or 0), sy * s + (ui.oy or 0)
          local fade = k < 0.15 and k / 0.15 or (k > 0.75 and (1 - k) / 0.25 or 1)
          for bi, b in ipairs(fx.books) do
            local fi = math.min(#b.frames, math.floor(k * #b.frames) + 1)
            local img = ui:image(b.frames[fi])
            if img then
              local size = b.w * M.SIZE * s * (1 + 0.15 * (bi - 1))
              local rot = (self.t - fx.t0) * (bi % 2 == 0 and -2 or 2)
              g.setColor(1, 1, 1, fade * (bi == 1 and 1 or 0.7))
              g.draw(img, px, py, rot, size / img:getWidth(), size / img:getHeight(), img:getWidth() / 2, img:getHeight() / 2)
              M.stats.drawn = M.stats.drawn + 1
            end
          end
        end
      end
    end
  end
  g.pop()
  self.fx33 = keep
  M.stats.ms = (love.timer.getTime() - t0) * 1000
end

return M
