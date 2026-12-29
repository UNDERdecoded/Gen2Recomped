-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE BIKE'S DUST (round 35) on the world map's journey (field/World34): the
-- particle bank the journey gives the rider (0x80025F84 -> 0x800E3C08 with
-- the reference 0x0C831400: world_map's bike_effect_poke) runs on Ps35.
--
-- FROM CODE: the bank (its generators, programs, motion, colours, sizes,
-- textures), attached to the rider.
-- RECONSTRUCTED: which generator the rider's effect starts (0x800ED1CC's
-- per-motion table is not read): the bank's first root generator
-- (descriptor 0, the dust jet), started again whenever it ends; the bank's
-- frame is the rider's path joint (the bike rides its +z); a particle keeps
-- the rider's frame of the frame it was born in; drawn over the scene
-- without a depth test.

local Ps = require("src.colosseum.Ps35")
local Draw = require("src.colosseum.render.Ps35Draw")

local M = {}
M.ROOT = 0
M.stats = { journeys = 0, particles = 0, drawn = 0, ms = 0 }
M.NEAR_FADE = true -- flick1: the dust fades out as it nears the camera (render/Ps35Draw.nearFade); false = as before

local function doc(f)
  return require("src.colosseum.battle.Ps35Battle").doc(f)
end

local function mulPoint(W, x, y, z)
  return W[1] * x + W[2] * y + W[3] * z + W[4], W[5] * x + W[6] * y + W[7] * z + W[8], W[9] * x + W[10] * y + W[11] * z + W[12]
end
M.mulPoint = mulPoint

function M.attach(j, f)
  local d = doc(f)
  local bike = d and d.bike
  if not bike then return end
  local bank = require("src.colosseum.battle.Ps35Battle").bankOf(f, bike.file)
  if not bank then return end
  local sys = Ps.new(bank)
  local W0 = j:pathMatrix()
  -- every particle keeps the rider's frame of its birth
  local oPart = sys.particle
  function sys:particle(...)
    local p = oPart(self, ...)
    if p then p.W = j._ps35W or W0; M.stats.particles = M.stats.particles + 1 end
    return p
  end
  j._ps35 = { sys = sys, groups = bike.groups, done = 0 }
  M.stats.journeys = M.stats.journeys + 1
  local oUpdate, oDraw = j.update, j.draw
  function j:update(dt)
    oUpdate(self, dt)
    local e = self._ps35
    self._ps35W = self:pathMatrix()
    local want = math.floor(self.frames)
    for _ = e.done + 1, math.min(want, e.done + 8) do
      local root = false
      for _, g in ipairs(e.sys.gens) do if g.d.idx == M.ROOT then root = true end end
      if not root then e.sys:generator(M.ROOT, 0, 0, 0) end
      e.sys:update()
    end
    e.done = math.max(e.done, math.min(want, e.done + 8))
  end
  function j:draw(vp, view, opts)
    oDraw(self, vp, view, opts)
    local t0 = love.timer.getTime()
    local e = self._ps35
    local g = love.graphics
    local cw, ch = g.getCanvas() and g.getCanvas():getWidth() or g.getWidth(), g.getCanvas() and g.getCanvas():getHeight() or g.getHeight()
    local flip = opts and opts.flipY or 1
    local function project(x, y, z)
      local cx = vp[1] * x + vp[2] * y + vp[3] * z + vp[4]
      local cy = vp[5] * x + vp[6] * y + vp[7] * z + vp[8]
      local w = vp[13] * x + vp[14] * y + vp[15] * z + vp[16]
      if w <= 0.01 then return nil end
      local ny = cy / w
      if flip < 0 then ny = ny end
      return (cx / w * 0.5 + 0.5) * cw, (0.5 - ny * 0.5) * ch, w
    end
    local function world(p) return mulPoint(p.W, p.x, p.y, p.z) end
    local ui = require("src.colosseum.field.GameUi").get(self.f)
    if ui then
      g.push("all")
      g.setDepthMode()
      Draw.draw(e.sys, project, e.groups, function(file) return ui:image(file) end, { world = world, nearFade = M.NEAR_FADE and ch or nil }) -- flick1: + nearFade (the view height: render/Ps35Draw.nearFade - COLOSSEUM+'s chase camera rides into this dust)
      g.pop()
    end
    M.stats.ms = (love.timer.getTime() - t0) * 1000
  end
end

function M.install()
  local Wd = require("src.colosseum.field.World34")
  if Wd._bike35 then return end
  Wd._bike35 = true
  local oStart = Wd.start
  function Wd.start(f)
    local j, err = oStart(f)
    if j then
      -- round 35: the rider's seat (the model's RObj constraints: field/Rider35)
      local okR, eR = pcall(require("src.colosseum.field.Rider35").attach, j, f)
      if not okR then M.lastError = tostring(eR) end
      local ok, e = pcall(M.attach, j, f); if not ok then M.lastError = tostring(e) end
    end
    return j, err
  end
end

return M
