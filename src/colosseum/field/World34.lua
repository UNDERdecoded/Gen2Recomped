-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE WORLD MAP'S JOURNEY (round 34): Wes riding across the desert between
-- two places, played when a place is picked on the world map (FieldMenus /
-- Mail27), at the black of the fade, before the place's room loads.
--
-- FROM CODE (start.dol 0x80025F84; Ev34Import has the table and the models):
--   * the scene is world_map's move_demo: its model sets shown, the rider on
--     set 0's (path) joint - bike_hizuki when flag 0x3E5 is set, else
--     bike_pokemon - playing its clip 0 in a loop;
--   * ONE row of the journey table per journey: row 10 + a counter that
--     runs 0..9 and wraps (the branch taken while the byte r13 - 0x64A0 is
--     0; the other branch, the counter's own rows 0..9, is not chosen:
--     what sets that byte is not read); the row's camera (an event camera
--     DAT of world_map) and the path set's clip n play together;
--   * one frame, then 174 frames, then the fade.
-- RECONSTRUCTED: the desert set's own clip loops from the start; the bike's
-- dust (the particle 0x0C831400) is not drawn (no particle player); the
-- frames after the 174 (0x78 minus a count read at 0x800262BC) are cut to
-- the field's fade; the counter starts at 0 each session.

local Actor = require("src.colosseum.field.FieldActor")
local MM = require("src.colosseum.render.ModelMesh")
local EC = require("src.colosseum.EventCamera")
local EvI = require("src.colosseum.Ev34Import")

local M = {}
M.stats = { journeys = 0, skipped = 0 }
M.FPS = 60

local function travelDoc(f)
  local ev = require("src.colosseum.field.Event34")
  local d = ev.doc(f)
  return d and d.travel or nil
end

-- the row of the next journey (1-based into rows) and the counter after it
function M.pickRow(counter)
  local T = EvI.TRAVEL
  local i = counter or 0
  local row = T.SECOND_LIST + i + 1
  local nxt = i + 1
  if nxt > T.COUNTER - 1 then nxt = 0 end
  return row, nxt
end

-- row-major T * Rz * Ry * Rx
function M.trs(x, y, z, rx, ry, rz)
  local cx, sx, cy, sy, cz, sz = math.cos(rx), math.sin(rx), math.cos(ry), math.sin(ry), math.cos(rz), math.sin(rz)
  local r11, r12, r13 = cz * cy, cz * sy * sx - sz * cx, cz * sy * cx + sz * sx
  local r21, r22, r23 = sz * cy, sz * sy * sx + cz * cx, sz * sy * cx - cz * sx
  local r31, r32, r33 = -sy, cy * sx, cy * cx
  return { r11, r12, r13, x, r21, r22, r23, y, r31, r32, r33, z, 0, 0, 0, 1 }
end

local J = {}
J.__index = J

function M.start(f)
  local t = travelDoc(f)
  if not (t and t.rows and #t.rows > 0 and t.path) then return nil, "no journey in the cache" end
  local row, nxt = M.pickRow(f._travel34n)
  local r = t.rows[row]
  if not r then return nil, "no row " .. row end
  f._travel34n = nxt
  local cams = require("src.colosseum.field.FieldEventCam").cameras(f)
  local cam = cams and cams[math.floor(r.cam / 65536)]
  local path = t.path.clips[r.n + 1]
  if not (cam and path) then return nil, "camera / path missing" end
  local self = setmetatable({ f = f, row = row, n = r.n, cam = cam, path = path, t = 0, frames = 0, sets = {} }, J)
  for si, rec in pairs(t.sets or {}) do
    local m = Actor.model(f, rec)
    if m.mesh then
      local a = Actor.new(m, nil, 0, 0, 0, 0)
      a.clip, a.clipIx, a.frame, a.role = Actor.clip(m, 1) or false, 1, 0, "travel"
      self.sets[#self.sets + 1] = a
    end
  end
  local flags = f.flags
  local name = (flags and flags:test(EvI.TRAVEL.RIDER_FLAG)) and EvI.TRAVEL.RIDER_ON or EvI.TRAVEL.RIDER_OFF
  local rec = f:modelRec(name, EvI.TRAVEL.ARCHIVE)
  if rec then
    local m = Actor.model(f, rec)
    if m.mesh then
      self.rider = Actor.new(m, nil, 0, 0, 0, 0)
      self.rider.clip, self.rider.clipIx, self.rider.frame = Actor.clip(m, 1) or false, 1, 0
      self.riderName = name
    end
  end
  self.len = 1 + EvI.TRAVEL.WAIT
  M.stats.journeys = M.stats.journeys + 1
  return self
end

function J:update(dt)
  self.t = self.t + dt
  self.frames = self.frames + dt * M.FPS
  for _, a in ipairs(self.sets) do
    local c = a.clip
    if c then a.frame = (a.frame + dt * M.FPS) % math.max(1, c.frames) end
  end
  if self.rider then self.rider:update(dt) end
  if self.frames >= self.len then self.done = true end
end

function J:pathMatrix()
  local fr = self.path.f
  local k = math.max(0, self.frames - 1)
  local i = math.min(#fr - 1, math.floor(k))
  local a, b = fr[i + 1], fr[math.min(#fr, i + 2)]
  local u = math.min(1, k - i)
  local function l(j) return a[j] + (b[j] - a[j]) * u end
  return M.trs(l(1), l(2), l(3), l(4), l(5), l(6))
end

function J:camera(vw, vh, far)
  local fr = math.max(0, self.frames - 1)
  local ex, ey, ez, ax, ay, az, fov = EC.at(self.cam, math.min(fr, self.cam.frames or fr))
  local view = MM.lookAt(ex, ey, ez, ax, ay, az)
  local farV = math.max(far or 4000, self.cam.far or 0, 20000)
  return MM.mul4(MM.perspective(math.rad(fov), vw / vh, (self.cam.near and self.cam.near > 0) and self.cam.near or 2, farV), view), view
end

function J:draw(vp, view, opts)
  for _, a in ipairs(self.sets) do a:draw(vp, view, opts) end
  local r = self.rider
  if r and r.m.mesh then
    local W = self:pathMatrix()
    local mesh = r.m.mesh
    if mesh.skin then mesh:setPose(r.clip or nil, r.frame) end
    local o = {}
    for k, v in pairs(opts or {}) do o[k] = v end
    o.view = MM.mul4(view, W)
    o.lights = r.m.rec.lights
    o.noSort = true
    mesh:draw(MM.mul4(vp, W), o)
  end
end

-- ---- hooks -------------------------------------------------------------------------------
function M.patchEvents()
  local E = require("src.colosseum.field.FieldEvents")
  if E._world34 then return end
  E._world34 = true
  -- only a place picked on the world map is a journey (scripts' room changes also fade with trig -1)
  for _, name in ipairs({ "menuKey", "menuTouch" }) do
    local o = E[name]
    if o then
      E[name] = function(self, ...)
        local had = self.map ~= nil
        local r = o(self, ...)
        if had and self.map == nil and self.phase == "out" and self.target then self.target.map34 = true end
        return r
      end
    end
  end
  local oFade = E.updateFade
  function E:updateFade(dt)
    local j = self._travel34
    if j then
      j:update(math.min(dt, 1 / 20))
      if j.done then
        self._travel34 = nil
        self.phase, self.fade = "out", 0
      end
      return
    end
    local tg = self.target
    if self.phase == "out" and tg and tg.map34 and not tg.travelled and self.fade + dt / (E.FADE or 0.3) >= 1 then
      tg.travelled = true
      local ok, jr = pcall(M.start, self.f)
      if ok and jr then
        self._travel34 = jr
        self.phase, self.fade = "travel34", 0
        return
      end
      M.stats.skipped = M.stats.skipped + 1
      M.lastError = tostring(jr)
    end
    return oFade(self, dt)
  end
end

function M.wrapField(f)
  if f._world34wrapped then return end
  f._world34wrapped = true
  local oDraw3d = f.draw3d
  f.draw3d = function(self, L)
    local j = self.events and self.events._travel34
    if not j then return oDraw3d(self, L) end
    local scale = (self.SCALES or {})[self.scaleIx] or 1
    local vw, vh = math.max(16, math.floor(L.view.w * scale)), math.max(16, math.floor(L.view.h * scale))
    if not self.canvas or self.canvas:getWidth() ~= vw or self.canvas:getHeight() ~= vh then
      self.canvas = love.graphics.newCanvas(vw, vh, { dpiscale = 1 })
    end
    local g = love.graphics
    g.push("all")
    g.setCanvas({ self.canvas, depth = true })
    require("src.colosseum.render.gfx.Gfx").bind(self, "world") -- gfx: graphics settings target (MSAA / HDR / depth texture)
    g.clear(0.55, 0.62, 0.72, 1, true, 1)
    local vp, view = j:camera(vw, vh, self.far)
    j:draw(vp, view, { flipY = -1, texMatrix = true })
    require("src.colosseum.render.gfx.Gfx").finish(self, vp, view) -- gfx: shadows / post-processing
    g.setCanvas()
    g.pop()
    g.setColor(1, 1, 1)
    self.canvas:setFilter("linear", "linear")
    g.draw(self.canvas, L.view.x, L.view.y, 0, L.view.w / vw, L.view.h / vh)
  end
end

function M.install(scripts)
  local f = scripts and scripts.f
  if not f then return end
  M.patchEvents()
  M.wrapField(f)
end

return M
