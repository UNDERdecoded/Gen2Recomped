-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE ROOMS' TV SCREENS AT RUN TIME (tv round 1).
--
-- The game renders a broadcast (a news set + presenter: a character model with
-- its own camera) into a w x h picture every frame and points the screen
-- set's textures at it (video/TvImport has the code addresses). Here: the
-- broadcast is a FieldActor posed with the row's clip (its material clips run
-- through models/MatAnim like any actor), drawn with the row's camera
-- (EventCamera data, the CObj's aspect) into a Canvas, and every part of the
-- room's meshes whose picture is one of the screen set's textures draws the
-- Canvas instead. On a room change the parts go back with the room.
--
-- From code: the table, row 0 on room load, native 171 (key k: stop, start
-- the row with key k, 1 / 0), the picture size, the clip, the camera, which
-- textures are replaced. Reconstructed: the clip loops at 60 frames a second
-- (the field's clip rate), the clear colour (black), the near plane (the
-- CObj's 0.1 is raised to 1 for depth precision).
--
-- Cost: one small skinned model into a 256 x 256 canvas. Desktop renders it
-- every frame; LOW / phones every second frame (RATE_LOW); RATE = 0 turns the
-- TV pass off (the screens then keep the placeholder).

local TvImport = require("src.colosseum.video.TvImport")

local M = {}

M.FPS = 60
M.RATE_HIGH, M.RATE_LOW = 60, 30
M.RATE = nil            -- forced pictures a second (tests / harnesses); nil = by platform / preset
M.CLEAR = { 0, 0, 0, 1 }
M.NEAR_MIN = 1
M.NATIVE = 171
M.stats = { started = 0, stopped = 0, renders = 0, swapped = 0, missing = 0, natives = 0, ms = 0, lastError = nil }

local function isPhone()
  local os = love and love.system and love.system.getOS() or ""
  return os == "Android" or os == "iOS"
end

-- pictures a second for this device / preset
function M.rate()
  if M.RATE then return M.RATE end
  if isPhone() then return M.RATE_LOW end
  local ok, eff = pcall(function() return require("src.colosseum.render.gfx.Gfx").eff() end)
  if ok and type(eff) == "table" and eff.preset == "low" then return M.RATE_LOW end
  return M.RATE_HIGH
end

-- pure: the row with key k
function M.rowFor(room, k)
  for _, r in ipairs(room and room.rows or {}) do if r.k == k then return r end end
  return nil
end

-- pure: the next frame of a looping clip
function M.advance(frame, dt, frames)
  frames = math.max(1, frames or 1)
  return (frame + dt * M.FPS) % frames
end

-- the room document for a field room record
function M.roomDoc(f, rec)
  local d = TvImport.load(f and f.cache)
  if not (d and rec) then return nil end
  return d.rooms[rec.archive or ""] or d.rooms[rec.name or ""]
end

-- ---- the screen parts ----------------------------------------------------------------------
local function meshesOf(f)
  local list = {}
  if f.room then list[#list + 1] = f.room end
  for _, m in pairs(f.models or {}) do if type(m) == "table" and m.mesh then list[#list + 1] = m.mesh end end
  return list
end

-- point the screen parts at the canvas (idempotent; picks up props / models loaded later)
function M.swap(f, st)
  if not (st.canvas and f.texCache) then return 0 end
  if not st.placeholders then
    st.placeholders = {}
    for _, h in ipairs(st.room.screen or {}) do
      local ok, img = pcall(f.texCache.get, f.texCache, h)
      if ok and img then st.placeholders[img] = true end
    end
  end
  local n = 0
  for _, mesh in ipairs(meshesOf(f)) do
    if mesh ~= st.newsMesh then
      for _, p in ipairs(mesh.parts or {}) do
        if p.image and st.placeholders[p.image] then
          p._tvOrig = p.image
          p.image = st.canvas
          n = n + 1
        elseif p._tvOrig and p.image ~= st.canvas then
          p.image = st.canvas
          n = n + 1
        end
      end
    end
  end
  st.swapped = (st.swapped or 0) + n
  M.stats.swapped = M.stats.swapped + n
  return n
end

-- put the placeholders back (native 171 with an unknown key)
function M.unswap(f, st)
  for _, mesh in ipairs(meshesOf(f)) do
    for _, p in ipairs(mesh.parts or {}) do
      if p._tvOrig then p.image = p._tvOrig; p._tvOrig = nil end
    end
  end
end

-- ---- rows ---------------------------------------------------------------------------------
function M.stop(f, st)
  if not st then return end
  if st.row then M.stats.stopped = M.stats.stopped + 1 end
  st.row, st.actor, st.newsMesh, st.cam = nil, nil, nil, nil
end

-- start the row with key k; returns 1, or 0 when the room has no such row
function M.start(f, st, k)
  M.stop(f, st)
  st.cur = k
  local row = M.rowFor(st.room, k)
  if not row then M.unswap(f, st); return 0 end
  local Actor = require("src.colosseum.field.FieldActor")
  local rec = row.model and f.modelRec and f:modelRec(row.model, (f.rec and (f.rec.archive or f.rec.name)) or nil)
  if not rec then M.stats.missing = M.stats.missing + 1; M.stats.lastError = "no model " .. tostring(row.model); return 0 end
  local okM, m = pcall(Actor.model, f, rec)
  if not (okM and m and m.mesh) then M.stats.missing = M.stats.missing + 1; M.stats.lastError = tostring(m); return 0 end
  local a = Actor.new(m, nil, 0, 0, 0, 0)
  a.role = "tv"
  a.clipIx = row.clip + 1
  a.clip = Actor.clip(m, a.clipIx)
  a.frame = 0
  local cams = require("src.colosseum.field.FieldEventCam").cameras(f)
  st.cam = cams and cams[row.cam] or nil
  if not st.cam then M.stats.missing = M.stats.missing + 1; M.stats.lastError = "no camera " .. tostring(row.cam) end
  st.row, st.actor, st.newsMesh, st.camT = row, a, m.mesh, 0
  if not st.canvas or st.canvas:getWidth() ~= st.room.w or st.canvas:getHeight() ~= st.room.h then
    st.canvas = love.graphics.newCanvas(st.room.w or 256, st.room.h or 256, { dpiscale = 1 })
    st.canvas:setFilter("linear", "linear")
    st.placeholders = nil
  end
  st.due = 0
  M.swap(f, st)
  M.stats.started = M.stats.started + 1
  return 1
end

-- the field's state for its current room (set up on the first frame of a room)
function M.state(f)
  local st = f._tv
  if st and st.rec == f.rec and st.roomMesh == f.room then return st end
  if st then M.stop(f, st) end
  if st and f._tvNews then -- a bulletin of the room left behind ends with it (its script is gone)
    if f.events and f.events.box and f.events.box.tvStyle then f.events.box = nil end
    f._tvNews = nil
  end
  local room = M.roomDoc(f, f.rec)
  st = { rec = f.rec, roomMesh = f.room, room = room, cur = -1, canvas = st and st.canvas or nil }
  f._tv = st
  if room then M.start(f, st, 0) end -- the room loader starts key 0 (0x80117E58)
  return st
end

-- native 171 (k): from code (0x80117AE4)
function M.native(f, k)
  M.stats.natives = M.stats.natives + 1
  local st = M.state(f)
  if not st.room then return 0 end
  k = math.floor(tonumber(k) or 0)
  if st.cur == k and st.row then return k end
  return M.start(f, st, k)
end

-- ---- per frame ----------------------------------------------------------------------------
function M.update(f, st, dt)
  local a = st.actor
  if not a then return end
  if a.clip then a.frame = M.advance(a.frame, dt, a.clip.frames) end
  st.camT = (st.camT or 0) + dt * M.FPS
  local fr = st.cam and st.cam.frames or 0
  if fr > 0 then st.camT = st.camT % fr end
end

-- draw the broadcast into the canvas (outside the scene's canvas)
function M.render(f, st)
  if not (st.actor and st.canvas) then return false end
  local MM = require("src.colosseum.render.ModelMesh")
  local EC = require("src.colosseum.EventCamera")
  local row = st.row
  local ex, ey, ez, ax, ay, az, fov
  if st.cam then ex, ey, ez, ax, ay, az, fov = EC.at(st.cam, st.camT or 0)
  else ex, ey, ez, ax, ay, az, fov = 0, 14, 30, 0, 14, 0, 30 end
  local near = math.max(M.NEAR_MIN, row.near or 0)
  local far = math.max(near + 100, math.min(row.far or 4000, 8000))
  local aspect = (row.aspect and row.aspect > 0.2 and row.aspect < 5) and row.aspect or 4 / 3
  local view = MM.lookAt(ex, ey, ez, ax, ay, az)
  local vp = MM.mul4(MM.perspective(math.rad(fov or 30), aspect, near, far), view)
  local g = love.graphics
  local t0 = love.timer.getTime()
  local Gfx = package.loaded["src.colosseum.render.gfx.Gfx"]
  local savedFrame = Gfx and Gfx.frame
  if Gfx then Gfx.frame = nil end -- the scene pass's frame state (shadows, MRT targets) is not this pass's
  g.push("all")
  g.setCanvas({ st.canvas, depth = true })
  g.clear(M.CLEAR[1], M.CLEAR[2], M.CLEAR[3], M.CLEAR[4], true, 1)
  local ok, e = pcall(st.actor.draw, st.actor, vp, view, { flipY = -1, texMatrix = true })
  g.pop()
  if Gfx then Gfx.frame = savedFrame end
  if not ok then M.stats.lastError = tostring(e); return false end
  M.stats.renders = M.stats.renders + 1
  M.stats.ms = (love.timer.getTime() - t0) * 1000
  return true
end

-- Field:draw3d's wrapper body: before the scene pass
function M.beforeDraw(f, dt)
  local st = M.state(f)
  if not st.room or not st.actor then return end
  -- props / models loaded after the room keep the screen too
  local nModels = 0
  for _ in pairs(f.models or {}) do nModels = nModels + 1 end
  if nModels ~= st.nModels then st.nModels = nModels; M.swap(f, st) end
  M.update(f, st, dt)
  local rate = M.rate()
  if rate <= 0 then return end
  st.due = (st.due or 0) - dt
  if st.due > 0 and st.rendered then return end
  st.due = math.max(0, st.due) + 1 / rate
  if st.due > 2 / rate then st.due = 1 / rate end
  st.rendered = M.render(f, st) or st.rendered
end

function M.hudLine(f)
  local st = f and f._tv
  if not (st and st.room) then return nil end
  return ("tv key %s model %s clip %s frame %.0f  renders %d  %.2f ms  parts %d"):format(tostring(st.cur),
    tostring(st.row and st.row.model), tostring(st.row and st.row.clip), st.actor and st.actor.frame or 0, M.stats.renders,
    M.stats.ms, st.swapped or 0)
end

-- ---- install (video.install) ------------------------------------------------------------------
-- the per-frame pieces: before a field's scene pass, and its update
function M.frameDraw(self)
  local now = love.timer.getTime()
  local dt = self._tvT and math.min(0.1, now - self._tvT) or 0
  self._tvT = now
  M.currentField = self
  local ok, e = pcall(M.beforeDraw, self, dt)
  if not ok then M.stats.lastError = tostring(e) end
  -- natives 171 / 182 on the room's VM (its table is built per room by FieldScripts)
  local vm = self.scripts and self.scripts.vm
  if vm and vm.natives and vm.natives[M.NATIVE] ~= M._handler then M.addNatives(vm.natives) end
end

function M.frameUpdate(self, dt)
  M.currentField = self
  if self._tvNews then
    local ok, e = pcall(require("src.colosseum.video.TvNews").update, self, dt or 0)
    if not ok then M.stats.lastError = tostring(e); self._tvNews = nil end
  end
end

-- wrap one field INSTANCE (outermost at this moment): other rounds wrap draw3d / update per
-- instance (Event34, Evo30, Name31, World34) and call what they captured, so a class-level
-- wrap installed after the field exists would never run
function M.attach(f)
  if type(f) ~= "table" or f._tvAttached or type(f.draw3d) ~= "function" then return false end
  f._tvAttached = true
  local d3, up = f.draw3d, f.update
  f.draw3d = function(self, ...)
    M.frameDraw(self)
    return d3(self, ...)
  end
  if type(up) == "function" then
    f.update = function(self, dt, ...)
      M.frameUpdate(self, dt)
      return up(self, dt, ...)
    end
  end
  return true
end

function M.install(host)
  local okF, F = pcall(require, "src.colosseum.field.Field")
  if not (okF and type(F) == "table" and F.new) then return end
  -- the field the runtime already made (the runtime installs after newGame)
  local g = host and host.game
  if g then M.attach(g.screen or g); if g.screen == nil and g.field then M.attach(g.field) end end
  if M.installed then return end
  M.installed = true
  -- fields made later (a continue from the front end, a harness)
  local oNew = F.new
  F.new = function(...)
    local f, e = oNew(...)
    if type(f) == "table" then pcall(M.attach, f) end
    return f, e
  end
  if F.loadRoom then
    local oLoad = F.loadRoom
    F.loadRoom = function(self, ...) M.currentField = self; return oLoad(self, ...) end
  end
  local okS, S = pcall(require, "src.colosseum.field.FieldScripts")
  if okS and type(S) == "table" and S.natives then
    local oNat = S.natives
    S.natives = function(self, ...)
      local t = oNat(self, ...)
      if type(t) == "table" then M.addNatives(t) end
      return t
    end
  end
  pcall(function() local H = require("src.colosseum.ScriptNatives").HANDLED; H[M.NATIVE] = true; H[182] = true; H[100] = true end)
  pcall(function() require("src.colosseum.video.TvNews").installEvents() end)
end

-- natives 171 (the TV's key) and 182 (watching the news: video/TvNews) into a VM's table
function M.addNatives(t)
  t[M.NATIVE] = M._handler
  t[182] = require("src.colosseum.video.TvNews").handler
  if t[100] == nil then t[100] = require("src.colosseum.video.SceneRows").handler end -- user bug: the Stand's truck row (video/SceneRows)
end

-- the VM handler: (vm, th, args); args[2] = k (args[1] is the call's handle)
M._handler = function(vm, th, a)
  local f = M.currentField
  if not f then return 0 end
  local ok, r = pcall(M.native, f, a and a[2])
  return ok and r or 0
end

return M
