-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- BATTLE MOVES' PARTICLES (round 35): the sequences battle/Wzx33 starts now
-- RUN their GPT1 banks' particle programs (Ps35: generators, the command
-- interpreter, motion, colour, size) instead of round 33's flip-books.
--
-- FROM CODE: the bank parse, generator set-up, emission, the program
-- interpreter and particle motion (Ps35's addresses); the pictures (the
-- banks' texture groups, Wzx33Import) chosen by the particles' own texture
-- group and frame.
-- RECONSTRUCTED: which generators a record starts (every descriptor no
-- program starts - Ps35.scan's roots; the record body's two words are kept
-- in the cache, their meaning is not read); the bank's frame placed at the
-- user (attack) or the target (damage) with its +z turned toward the other
-- side; units = the battle's; a sequence ends when its particles are gone
-- (at most M.MAX_TIME seconds). Moves without an imported particle part keep
-- round 33's flip-books.

local Ps = require("src.colosseum.Ps35")
local Draw = require("src.colosseum.render.Ps35Draw")

local M = {}
M.MAX_TIME, M.FPS = 4, 60
M.stats = { systems = 0, frames = 0, ms = 0 }

function M.doc(f)
  if not f then return nil end
  if f._ps35 == nil then
    local ok, v = pcall(f.cache.loadLua, f.cache, require("src.colosseum.Ps35Import").PATH)
    f._ps35 = ok and type(v) == "table" and v or false
  end
  return f._ps35 or nil
end

local function bankOf(f, file)
  f._ps35banks = f._ps35banks or {}
  local b = f._ps35banks[file]
  if b == nil then
    local ok, s = pcall(f.cache.read, f.cache, file)
    if not ok or type(s) ~= "string" then
      local ok2, s2 = pcall(love.filesystem.read, f.cache.root and (f.cache.root .. "/" .. file) or file)
      s = ok2 and s2 or nil
    end
    b = s and Ps.parseBank(s, 0) or false
    if b then b.scan = Ps.scan(b) end
    f._ps35banks[file] = b
  end
  return b or nil
end
M.bankOf = bankOf

-- the systems of one sequence (archive id): { { sys, groups } }
function M.systems(self, archiveId)
  local d = M.doc(self.f)
  local w = require("src.colosseum.battle.Wzx33").data(self.f)
  local ent = d and d.banks and d.banks[archiveId]
  local wb = w and w.banks and w.banks[archiveId]
  if not (ent and wb) then return nil end
  local out = {}
  for _, r in ipairs(ent.recs or {}) do
    local bank = bankOf(self.f, r.file)
    local groups
    for _, wr in ipairs(wb.records or {}) do if wr.id == r.id then groups = wr.groups end end
    if bank and groups then
      local sys = Ps.new(bank)
      for _, i in ipairs(bank.scan.roots) do sys:generator(i, 0, 0, 0) end
      out[#out + 1] = { sys = sys, groups = groups }
      M.stats.systems = M.stats.systems + 1
    end
  end
  return #out > 0 and out or nil
end

local function spot(self, mon)
  local a = mon and self.actors and self.actors[mon]
  if not a then return nil end
  return a.x or 0, (a.y or 0) + 12, a.z or 0
end

function M.install()
  local W = require("src.colosseum.battle.Wzx33")
  if W._ps35 then return end
  W._ps35 = true
  -- the books remember their sequence
  local oBooks = W.books
  function W.books(d, archiveId)
    local b = oBooks(d, archiveId)
    if b then b.archiveId = archiveId end
    return b
  end
  local oDraw = W.draw
  function W.draw(self, L)
    local t0 = love.timer.getTime()
    local old, mine = {}, {}
    for _, fx in ipairs(self.fx33 or {}) do
      if fx.ps35 == nil and fx.books and fx.books.archiveId then fx.ps35 = M.systems(self, fx.books.archiveId) or false end
      if fx.ps35 then mine[#mine + 1] = fx else old[#old + 1] = fx end
    end
    self.fx33 = old
    if #old > 0 then oDraw(self, L) end
    local keep = self.fx33 or {}
    local ui = require("src.colosseum.field.GameUi").get(self.f)
    for _, fx in ipairs(mine) do
      local el = self.t - fx.t0
      local want = math.floor(el * M.FPS)
      fx.done35 = fx.done35 or 0
      local alive = false
      for _, e in ipairs(fx.ps35) do
        for _ = fx.done35 + 1, math.min(want, fx.done35 + 8) do e.sys:update(); M.stats.frames = M.stats.frames + 1 end
        if not e.sys:done() then alive = true end
      end
      fx.done35 = math.min(want, fx.done35 + 8)
      if alive and el < M.MAX_TIME then
        keep[#keep + 1] = fx
        local x, y, z = spot(self, fx.from)
        if x and ui then
          local yaw = 0
          local x2, _, z2 = spot(self, fx.to or fx.user)
          if x2 then yaw = math.atan2(x2 - x, z2 - z) end
          local cy, sy = math.cos(yaw), math.sin(yaw)
          local s = ui.s or 1
          local function project(px, py, pz)
            local sx, sy2 = self:project(ui, L, px, py, pz)
            if not sx then return nil end
            local m = self.vp
            return sx * s + (ui.ox or 0), sy2 * s + (ui.oy or 0), m[13] * px + m[14] * py + m[15] * pz + m[16]
          end
          local function world(p) return x + p.x * cy + p.z * sy, y + p.y, z - p.x * sy + p.z * cy end
          for _, e in ipairs(fx.ps35) do
            Draw.draw(e.sys, project, e.groups, function(file) return ui:image(file) end, { world = world })
          end
        end
      end
    end
    self.fx33 = keep
    M.stats.ms = (love.timer.getTime() - t0) * 1000
  end
end

return M
