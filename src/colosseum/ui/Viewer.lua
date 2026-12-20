-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE COLOSSEUM VIEWER (round 2): what Play opens until the field exists.
--
-- A list of what the import cached (ROOMS / POKEMON / MODELS) and a 3D view
-- of the selected one, read from the CACHE only -- the disc is not needed
-- after the import. Orbit camera; keyboard, gamepad, mouse and touch.
-- The HUD is the performance probe the plan asks for: frame time, 3D draw
-- calls, texture and mesh memory, Lua memory, load time.
--
--   keyboard  Up/Down pick, PgUp/PgDn page, Tab / Q E list, Enter load,
--             arrows+drag / A D W S orbit, wheel / + - zoom, F frame,
--             T texture quality, R render scale, G lighting, U uv matrix,
--             H HUD, Esc / Backspace back to the launcher;
--             round 3: P play/pause, , . previous/next clip, K GPU/CPU
--             skinning, C room collision overlay, V environment maps,
--             L the model's own lights
--             (also on screen: the anim bar, COLL)
--             round 4: J (WALK) walks the selected room (field mode)
--   gamepad   d-pad pick, LB/RB list, A load, left stick orbit, right stick
--             zoom, X quality, Y HUD, B / START back, L3 play/pause,
--             R3 next clip
--   touch     tap a row to load, drag the list to scroll, drag the view to
--             orbit, pinch to zoom, BACK / buttons along the top

local CmdlMesh = require("src.colosseum.render.CmdlMesh")
local TexCache = require("src.colosseum.render.TexCache")
local MM = require("src.colosseum.render.ModelMesh")

local V = {}
V.__index = V

-- round 3: the trainers' battle models (.pkx too) have their own list
V.TABS = { { id = "rooms", label = "ROOMS" }, { id = "pokemon", label = "POKEMON" },
  { id = "trainers", label = "TRAINERS" }, { id = "models", label = "MODELS" } }
V.FPS = 60 -- HSD animation frames per second
V.SCALES = { 1, 0.75, 0.5 }

local function isPhone()
  local os_ = love.system.getOS()
  return os_ == "Android" or os_ == "iOS"
end

function V.new(opts)
  opts = opts or {}
  local self = setmetatable({}, V)
  self.host = opts.host
  self.cache = opts.cache or require("src.colosseum.ColosseumCache").open(opts.version or "colosseum")
  local Import = require("src.colosseum.ColosseumImport")
  local index, err = self.cache:loadLua(Import.INDEX)
  if type(index) ~= "table" then error("the Colosseum cache has no index: " .. tostring(err), 0) end
  self.index = index
  self.tab = 1
  self.sel = { 1, 1, 1, 1 }
  self.scroll = { 0, 0, 0, 0 }
  self.playing = true
  self.animFrame = 0
  self.quality = opts.quality or (isPhone() and "half" or "full")
  self.scaleIx = isPhone() and 2 or 1
  self.lambert = 0
  -- round 3: the HSD texture matrix (repeat / scale, translate) is on by
  -- default -- checked on the disc: tiled floors and the sky tile right
  -- with it (U toggles it off for comparison)
  self.texMatrix = true
  self.showHud = true
  self.yaw, self.pitch, self.dist = 0.7, 0.45, 10
  self.target = { 0, 0, 0 }
  self.touches = {}
  self.frameMs, self.frameMax, self.fpsT, self.frameN = 0, 0, 0, 0
  self.stats3d = { drawcalls = 0 }
  self.texCache = TexCache.new(self.cache, index, { quality = self.quality })
  self.fonts = {}
  if #self:list() > 0 then self:loadSelected() end
  return self
end

function V:list() return self.index[V.TABS[self.tab].id] or {} end

function V:font(size)
  size = math.max(8, math.floor(size + 0.5))
  local f = self.fonts[size]
  if not f then f = love.graphics.newFont(size); self.fonts[size] = f end
  return f
end

-- ---- loading ------------------------------------------------------------------
function V:unload()
  if self.model then self.model:release() end
  self.model = nil
  self.anims, self.clip, self.clipIx = nil, nil, nil
  if self.collision then self.collision:release(); self.collision = nil end
  self.collisionError = nil
  if self.texCache then self.texCache:release() end
  self.texCache = TexCache.new(self.cache, self.index, { quality = self.quality })
  collectgarbage("collect")
end

function V:loadSelected()
  local rec = self:list()[self.sel[self.tab]]
  if not rec then return end
  self:unload()
  local t0 = love.timer.getTime()
  local model, err = CmdlMesh.load(self.cache, rec.file, self.texCache)
  self.loadMs = (love.timer.getTime() - t0) * 1000
  self.texMs = self.texCache.loadSeconds * 1000
  self.current = rec
  self.model = model
  self.loadError = not model and err or nil
  if model and model.info then
    self.meshBytes = model.info.vertexCount * 28 + model.info.indexCount * model.info.indexSize
  end
  self:loadAnims(rec)
  self:frame()
end

-- ---- animation (round 3) ---------------------------------------------------------
-- The model's .canm (if it has one): clip list, the first clip of at least
-- V.IDLE_MIN frames as the default (short clips are poses / transitions).
V.IDLE_MIN = 30
function V:loadAnims(rec)
  self.anims, self.clip, self.clipIx, self.animFrame = nil, nil, nil, 0
  self.animError = nil
  self.targetOffset = nil
  if not (rec.anim and self.model and self.model.skin) then return end
  self.restCenter = self:jointCenter()
  local Canm = require("src.colosseum.CanmFormat")
  local stored = self.cache:read(rec.anim)
  local bytes, err = Canm.decompress(stored)
  local parsed
  if bytes then parsed, err = Canm.parse(bytes) end
  if not parsed then self.animError = err; return end
  self.anims = parsed
  local pick = 1
  for i, c in ipairs(parsed.clips) do if c.frames >= V.IDLE_MIN then pick = i; break end end
  self:setClip(pick)
end

function V:setClip(i)
  if not self.anims then return end
  local n = #self.anims.clips
  if n == 0 then return end
  i = (i - 1) % n + 1
  local t0 = love.timer.getTime()
  self.clip = require("src.colosseum.CanmFormat").decodeClip(self.anims, i)
  self.clipMs = (love.timer.getTime() - t0) * 1000
  self.clipIx = i
  self.animFrame = 0
  self:applyPose()
end

-- the centre of the skinned joints (the camera follows a clip that moves
-- the whole body: rest pose -> clip pose offset, self.follow)
function V:jointCenter()
  local sk = self.model and self.model.skin and self.model.skin.skeleton
  if not sk then return nil end
  local x, y, z, n = 0, 0, 0, 0
  for k = 1, sk.np do
    local w = sk.world[sk.palette[k]]
    if w then x, y, z, n = x + w[4], y + w[8], z + w[12], n + 1 end
  end
  if n == 0 then return nil end
  return { x / n, y / n, z / n }
end

function V:applyPose()
  if self.model and self.model.skin then
    self.model:setPose(self.clip, self.animFrame)
    self.poseMs = self.model.skin.poseMs
    local c, r = self:jointCenter(), self.restCenter
    self.targetOffset = (self.follow ~= false and c and r) and { c[1] - r[1], c[2] - r[2], c[3] - r[3] } or nil
  end
end

-- ROOM COLLISION OVERLAY (round 3): the room's cached .ccd
function V:toggleCollision()
  if self.collision then
    self.collision:release()
    self.collision = nil
    return
  end
  local rec = self.current
  if not (rec and rec.ccd) then self.collisionError = "no collision for this model"; return end
  local Cmdl = require("src.colosseum.CmdlFormat")
  local bytes, err = Cmdl.decompress(self.cache:read(rec.ccd))
  local ov
  if bytes then ov, err = require("src.colosseum.render.CollisionOverlay").new(bytes) end
  self.collision, self.collisionError = ov, not ov and err or nil
end

function V:drawCollision(vp)
  return self.collision:draw(vp, { flipY = -1 })
end

function V:stepAnim(dt)
  if not (self.clip and self.playing) then return end
  local len = math.max(1, self.clip.frames)
  self.animFrame = (self.animFrame + dt * V.FPS) % len
  self:applyPose()
end

function V:frame()
  local rec = self.current
  if not rec then return end
  local mn, mx = rec.cmin or rec.bmin, rec.cmax or rec.bmax
  if not (mn and mx) then return end
  self.target = { (mn[1] + mx[1]) / 2, (mn[2] + mx[2]) / 2, (mn[3] + mx[3]) / 2 }
  local r = math.max(mx[1] - mn[1], mx[2] - mn[2], mx[3] - mn[3]) * 0.5
  self.radius = math.max(r, 1e-3)
  local bm, bx = rec.bmin, rec.bmax
  self.far = math.max(self.radius * 40, math.max(bx[1] - bm[1], bx[2] - bm[2], bx[3] - bm[3]) * 2)
  self.dist = self.radius * 2.8
  self.yaw, self.pitch = 0.7, 0.45
  -- a posed model: frame the joints of the current pose instead (a clip's
  -- pose can sit far from the rest pose the bounds were taken from)
  local sk = self.model and self.model.skin and self.clip and self.model.skin.skeleton
  if sk then
    local inf = math.huge
    local lo, hi = { inf, inf, inf }, { -inf, -inf, -inf }
    for k = 1, sk.np do
      local w = sk.world[sk.palette[k]]
      if w then
        for a, v in ipairs({ w[4], w[8], w[12] }) do
          if v < lo[a] then lo[a] = v end
          if v > hi[a] then hi[a] = v end
        end
      end
    end
    if lo[1] < inf then
      self.target = { (lo[1] + hi[1]) / 2, (lo[2] + hi[2]) / 2, (lo[3] + hi[3]) / 2 }
      self.radius = math.max(1e-3, math.max(hi[1] - lo[1], hi[2] - lo[2], hi[3] - lo[3]) * 0.5 * 1.5)
      self.dist = self.radius * 3.6
      self.restCenter = self:jointCenter()
      self.targetOffset = nil
    end
  end
end

-- ---- layout ---------------------------------------------------------------------
function V:layout()
  local w, h = love.graphics.getDimensions()
  local u = math.max(0.75, math.min(w, h) / 720)
  local L = { w = w, h = h, u = u, top = math.floor(44 * u) }
  if w >= h then
    local lw = math.max(math.floor(260 * u), math.floor(w * 0.30))
    L.list = { x = 0, y = L.top, w = lw, h = h - L.top }
    L.view = { x = lw, y = L.top, w = w - lw, h = h - L.top }
  else
    local vh = math.floor((h - L.top) * 0.55)
    L.view = { x = 0, y = L.top, w = w, h = vh }
    L.list = { x = 0, y = L.top + vh, w = w, h = h - L.top - vh }
  end
  L.row = math.floor(30 * u)
  L.tabsH = math.floor(34 * u)
  -- top bar buttons
  local bw = math.floor(84 * u)
  L.buttons = {
    { id = "back", label = "< BACK", x = 0, y = 0, w = bw, h = L.top },
  }
  local x = w
  local top = { { id = "hud", label = "HUD" }, { id = "scale", label = "RES" },
                       { id = "quality", label = "TEX" }, { id = "frame", label = "FRAME" },
                       { id = "collision", label = "COLL" } }
  -- round 4: WALK opens the selected room in the field (FieldApp host)
  if self.host and self.host.openField and self.current and self.current.ccd then
    top[#top + 1] = { id = "walk", label = "WALK" }
  end
  for _, b in ipairs(top) do
    x = x - bw
    L.buttons[#L.buttons + 1] = { id = b.id, label = b.label, x = x, y = 0, w = bw - 4, h = L.top }
  end
  -- the animation bar along the bottom of the view (a skinned model with clips)
  L.animButtons = {}
  if self.anims then
    local bh = math.floor(36 * u)
    local y = L.view.y + L.view.h - bh - math.floor(4 * u)
    local items = { { id = "prevanim", label = "<" }, { id = "play", label = self.playing and "PAUSE" or "PLAY" },
      { id = "nextanim", label = ">" }, { id = "skinmode", label = "GPU/CPU" } }
    local widths = { 0.7, 1.3, 0.7, 1.5 }
    local x0 = L.view.x + math.floor(6 * u)
    for i, it in ipairs(items) do
      local w = math.floor(widths[i] * 64 * u)
      L.animButtons[i] = { id = it.id, label = it.label, x = x0, y = y, w = w, h = bh }
      x0 = x0 + w + math.floor(4 * u)
    end
    L.animInfoX = x0 + math.floor(6 * u)
  end
  return L
end

local function inside(r, x, y) return r and x >= r.x and y >= r.y and x < r.x + r.w and y < r.y + r.h end

-- ---- update / input -----------------------------------------------------------------
function V:update(dt)
  self.frameN = self.frameN + 1
  self.fpsT = self.fpsT + dt
  self.frameMs = self.frameMs * 0.9 + dt * 1000 * 0.1
  if dt * 1000 > self.frameMax then self.frameMax = dt * 1000 end
  if self.fpsT > 1 then self.fpsT, self.frameMaxShown, self.frameMax = 0, self.frameMax, 0 end
  -- keyboard orbit
  local k = love.keyboard.isDown
  local rot = dt * 1.6
  if k("a") then self.yaw = self.yaw - rot end
  if k("d") then self.yaw = self.yaw + rot end
  if k("w") then self.pitch = self.pitch + rot end
  if k("s") then self.pitch = self.pitch - rot end
  if k("=") or k("kp+") then self.dist = self.dist * (1 - dt * 1.5) end
  if k("-") or k("kp-") then self.dist = self.dist * (1 + dt * 1.5) end
  -- gamepads
  local ok, sticks = pcall(love.joystick.getJoysticks)
  if ok then
    for _, j in ipairs(sticks) do
      if j:isGamepad() then
        local lx, ly = j:getGamepadAxis("leftx"), j:getGamepadAxis("lefty")
        local ry = j:getGamepadAxis("righty")
        local tl, tr = j:getGamepadAxis("triggerleft"), j:getGamepadAxis("triggerright")
        if math.abs(lx) > 0.2 then self.yaw = self.yaw + lx * rot end
        if math.abs(ly) > 0.2 then self.pitch = self.pitch - ly * rot end
        if math.abs(ry) > 0.2 then self.dist = self.dist * (1 + ry * dt * 1.5) end
        if tr > 0.2 then self.dist = self.dist * (1 - tr * dt * 1.5) end
        if tl > 0.2 then self.dist = self.dist * (1 + tl * dt * 1.5) end
      end
    end
  end
  self.pitch = math.max(-1.45, math.min(1.45, self.pitch))
  self:stepAnim(dt)
  local r = self.radius or 1
  self.dist = math.max(r * 0.05, math.min(r * 30, self.dist))
end

function V:move(d)
  local n = #self:list()
  if n == 0 then return end
  self.sel[self.tab] = math.max(1, math.min(n, self.sel[self.tab] + d))
  self:ensureVisible()
end

function V:ensureVisible()
  local L = self:layout()
  local rows = math.max(1, math.floor((L.list.h - L.tabsH) / L.row))
  local s = self.sel[self.tab]
  local top = self.scroll[self.tab]
  if s - 1 < top then top = s - 1 end
  if s > top + rows then top = s - rows end
  self.scroll[self.tab] = math.max(0, top)
end

function V:setTab(t)
  self.tab = (t - 1) % #V.TABS + 1
  self:ensureVisible()
end

function V:back()
  if self.host and self.host.quit then return self.host:quit() end
end

function V:action(id)
  if id == "back" then return self:back()
  elseif id == "hud" then self.showHud = not self.showHud
  elseif id == "scale" then self.scaleIx = self.scaleIx % #V.SCALES + 1; self.canvas = nil
  elseif id == "quality" then
    self.quality = self.quality == "full" and "half" or "full"
    local keep = { self.yaw, self.pitch, self.dist, self.target }
    self:loadSelected()
    self.yaw, self.pitch, self.dist, self.target = keep[1], keep[2], keep[3], keep[4]
  elseif id == "frame" then self:frame()
  elseif id == "lambert" then self.lambert = 1 - self.lambert
  elseif id == "uv" then self.texMatrix = not self.texMatrix
  elseif id == "play" then self.playing = not self.playing
  elseif id == "prevanim" then if self.clipIx then self:setClip(self.clipIx - 1) end
  elseif id == "nextanim" then if self.clipIx then self:setClip(self.clipIx + 1) end
  elseif id == "skinmode" then
    local sk = self.model and self.model.skin
    if sk then sk:setMode(sk.mode == "gpu" and "cpu" or "gpu") end
  elseif id == "collision" then self:toggleCollision()
  elseif id == "walk" then
    if self.host and self.host.openField and self.current and self.current.ccd then return self.host:openField(self.current) end
  end
end

function V:keypressed(key)
  local L = self:layout()
  local rows = math.max(1, math.floor((L.list.h - L.tabsH) / L.row))
  if key == "escape" or key == "backspace" then return self:back()
  elseif key == "up" then self:move(-1)
  elseif key == "down" then self:move(1)
  elseif key == "pageup" then self:move(-rows)
  elseif key == "pagedown" then self:move(rows)
  elseif key == "home" then self:move(-1e9)
  elseif key == "end" then self:move(1e9)
  elseif key == "tab" or key == "e" then self:setTab(self.tab + 1)
  elseif key == "q" then self:setTab(self.tab - 1)
  elseif key == "return" or key == "space" or key == "kpenter" then self:loadSelected()
  elseif key == "left" then self.yaw = self.yaw - 0.15
  elseif key == "right" then self.yaw = self.yaw + 0.15
  elseif key == "f" then self:action("frame")
  elseif key == "t" then self:action("quality")
  elseif key == "r" then self:action("scale")
  elseif key == "g" then self:action("lambert")
  elseif key == "u" then self:action("uv")
  elseif key == "h" then self:action("hud")
  elseif key == "p" then self:action("play")
  elseif key == "," then self:action("prevanim")
  elseif key == "." then self:action("nextanim")
  elseif key == "k" then self:action("skinmode")
  elseif key == "c" then self:action("collision")
  elseif key == "v" then self.noEnv = not self.noEnv
  elseif key == "l" then self.noLights = not self.noLights
  elseif key == "j" then self:action("walk")
  end
end

function V:gamepadpressed(_, b)
  if b == "dpup" then self:move(-1)
  elseif b == "dpdown" then self:move(1)
  elseif b == "dpleft" then self:move(-10)
  elseif b == "dpright" then self:move(10)
  elseif b == "leftshoulder" then self:setTab(self.tab - 1)
  elseif b == "rightshoulder" then self:setTab(self.tab + 1)
  elseif b == "a" then self:loadSelected()
  elseif b == "x" then self:action("quality")
  elseif b == "y" then self:action("hud")
  elseif b == "back" then self:action("scale")
  elseif b == "b" or b == "start" then self:back()
  elseif b == "leftstick" then self:action("play")
  elseif b == "rightstick" then self:action("nextanim")
  end
end

function V:wheelmoved(_, y)
  local mx, my = love.mouse.getPosition()
  local L = self:layout()
  if inside(L.list, mx, my) then
    local n = #self:list()
    self.scroll[self.tab] = math.max(0, math.min(math.max(0, n - 3), self.scroll[self.tab] - y * 3))
  else
    self.dist = self.dist * (y > 0 and 0.88 or 1.14)
  end
end

-- touch (the mouse arrives here as id "mouse", via main.lua's pointer path)
function V:touchpressed(id, x, y)
  local L = self:layout()
  for _, b in ipairs(L.buttons) do
    if inside(b, x, y) then self.touches[id] = { button = b.id, x = x, y = y }; return end
  end
  for _, b in ipairs(L.animButtons or {}) do
    if inside(b, x, y) then self.touches[id] = { button = b.id, x = x, y = y }; return end
  end
  local t = { x = x, y = y, sx = x, sy = y, moved = 0 }
  if inside(L.list, x, y) then
    t.area = "list"
    t.scroll0 = self.scroll[self.tab]
  elseif inside(L.view, x, y) then
    t.area = "view"
  end
  self.touches[id] = t
end

function V:touchmoved(id, x, y)
  local t = self.touches[id]
  if not t or t.button then return end
  local dx, dy = x - t.x, y - t.y
  t.moved = t.moved + math.abs(dx) + math.abs(dy)
  t.x, t.y = x, y
  local L = self:layout()
  if t.area == "list" then
    local n = #self:list()
    self.scroll[self.tab] = math.max(0, math.min(math.max(0, n - 3), t.scroll0 - (y - t.sy) / L.row))
  elseif t.area == "view" then
    -- two fingers in the view: pinch zoom
    local other
    for oid, o in pairs(self.touches) do if oid ~= id and o.area == "view" then other = o end end
    if other then
      local d1 = math.sqrt((x - dx - other.x) ^ 2 + (y - dy - other.y) ^ 2)
      local d2 = math.sqrt((x - other.x) ^ 2 + (y - other.y) ^ 2)
      if d1 > 1 and d2 > 1 then self.dist = self.dist * d1 / d2 end
    else
      self.yaw = self.yaw + dx * 0.008
      self.pitch = self.pitch + dy * 0.008
    end
  end
end

function V:touchreleased(id, x, y)
  local t = self.touches[id]
  self.touches[id] = nil
  if not t then return end
  local L = self:layout()
  if t.button then
    for _, b in ipairs(L.buttons) do if b.id == t.button and inside(b, x, y) then return self:action(b.id) end end
    for _, b in ipairs(L.animButtons or {}) do if b.id == t.button and inside(b, x, y) then return self:action(b.id) end end
    return
  end
  if t.area == "list" and t.moved < 12 * L.u then
    if y < L.list.y + L.tabsH then
      local tw = L.list.w / #V.TABS
      self:setTab(math.floor((x - L.list.x) / tw) + 1)
      return
    end
    local row = math.floor((y - L.list.y - L.tabsH) / L.row) + 1 + math.floor(self.scroll[self.tab])
    if self:list()[row] then
      self.sel[self.tab] = row
      self:loadSelected()
    end
  end
end

-- ---- drawing ------------------------------------------------------------------------
function V:draw3d(L)
  local scale = V.SCALES[self.scaleIx]
  local vw, vh = math.max(16, math.floor(L.view.w * scale)), math.max(16, math.floor(L.view.h * scale))
  if not self.canvas or self.canvas:getWidth() ~= vw or self.canvas:getHeight() ~= vh then
    self.canvas = love.graphics.newCanvas(vw, vh, { dpiscale = 1 })
  end
  local g = love.graphics
  g.push("all")
  g.setCanvas({ self.canvas, depth = true })
  g.clear(0.20, 0.23, 0.28, 1, true, 1)
  local before = g.getStats()
  if self.model then
    local r = self.radius or 1
    local t = self.target
    local o = self.targetOffset
    if o then t = { t[1] + o[1], t[2] + o[2], t[3] + o[3] } end
    local ex = t[1] + math.sin(self.yaw) * math.cos(self.pitch) * self.dist
    local ey = t[2] + math.sin(self.pitch) * self.dist
    local ez = t[3] + math.cos(self.yaw) * math.cos(self.pitch) * self.dist
    local near = math.max(r * 0.01, self.dist * 0.02)
    local view = MM.lookAt(ex, ey, ez, t[1], t[2], t[3])
    local vp = MM.mul4(MM.perspective(math.rad(50), vw / vh, near, self.far or r * 40), view)
    self.viewProj, self.viewMat = vp, view
    self.model:draw(vp, { flipY = -1, lambert = self.lambert, texMatrix = self.texMatrix, view = view,
      noEnv = self.noEnv, lights = (not self.noLights) and self.current and self.current.lights or nil })
    if self.collision and self.drawCollision then self:drawCollision(vp) end
  end
  local after = g.getStats()
  self.stats3d = { drawcalls = after.drawcalls - before.drawcalls, texturememory = after.texturememory }
  g.setCanvas()
  g.pop()
  g.setColor(1, 1, 1)
  self.canvas:setFilter("linear", "linear")
  g.draw(self.canvas, L.view.x, L.view.y, 0, L.view.w / vw, L.view.h / vh)
end

function V:drawList(L)
  local g = love.graphics
  local u = L.u
  local r = L.list
  g.setColor(0.08, 0.09, 0.11, 1)
  g.rectangle("fill", r.x, r.y, r.w, r.h)
  local tw = r.w / #V.TABS
  local f = self:font(13 * u)
  g.setFont(f)
  for i, t in ipairs(V.TABS) do
    local on = i == self.tab
    g.setColor(on and 0.85 or 0.18, on and 0.32 or 0.2, on and 0.25 or 0.24, 1)
    g.rectangle("fill", r.x + (i - 1) * tw + 1, r.y + 1, tw - 2, L.tabsH - 2)
    g.setColor(1, 1, 1, on and 1 or 0.7)
    local label = ("%s %d"):format(t.label, #(self.index[t.id] or {}))
    g.printf(label, r.x + (i - 1) * tw, r.y + (L.tabsH - f:getHeight()) / 2, tw, "center")
  end
  local list = self:list()
  local top = math.floor(self.scroll[self.tab])
  local rows = math.floor((r.h - L.tabsH) / L.row)
  g.setScissor(r.x, r.y + L.tabsH, r.w, r.h - L.tabsH)
  local small = self:font(10 * u)
  for i = 1, rows + 1 do
    local ix = top + i
    local rec = list[ix]
    if not rec then break end
    local y = r.y + L.tabsH + (i - 1) * L.row
    if ix == self.sel[self.tab] then
      g.setColor(0.25, 0.45, 0.75, 1)
      g.rectangle("fill", r.x + 2, y + 1, r.w - 4, L.row - 2)
    elseif ix % 2 == 0 then
      g.setColor(1, 1, 1, 0.04)
      g.rectangle("fill", r.x, y, r.w, L.row)
    end
    g.setColor(1, 1, 1, 1)
    g.setFont(f)
    g.print(rec.name, r.x + 8 * u, y + 2 * u)
    g.setColor(1, 1, 1, 0.55)
    g.setFont(small)
    g.print(("%s  %dk tris  %d mat"):format(rec.archive, math.floor((rec.tris or 0) / 1000 + 0.5), rec.mats or 0),
      r.x + 8 * u, y + 2 * u + f:getHeight() - 1)
  end
  g.setScissor()
end

function V:drawTop(L)
  local g = love.graphics
  g.setColor(0.05, 0.05, 0.07, 1)
  g.rectangle("fill", 0, 0, L.w, L.top)
  local f = self:font(14 * L.u)
  g.setFont(f)
  for _, b in ipairs(L.buttons) do
    g.setColor(0.2, 0.22, 0.27, 1)
    g.rectangle("fill", b.x + 2, b.y + 4, b.w - 4, b.h - 8, 6, 6)
    g.setColor(1, 1, 1, 1)
    g.printf(b.label, b.x, b.y + (b.h - f:getHeight()) / 2, b.w, "center")
  end
  local title = "POKEMON COLOSSEUM  -  PRE-ALPHA VIEWER (cache)"
  if self.cache and self.cache.version == "xd" then title = "POKEMON XD  -  PRE-ALPHA VIEWER (cache)" end -- xd1: the XD cache in the same viewer
  local x0 = L.buttons[1].w + 10
  local x1 = L.buttons[#L.buttons].x - 10
  if x1 - x0 > f:getWidth(title) then
    g.setColor(1, 0.8, 0.35, 1)
    g.print(title, x0, (L.top - f:getHeight()) / 2)
  end
end

function V:drawHud(L)
  local g = love.graphics
  local st = g.getStats()
  local rec = self.current
  local lines = {}
  if rec then
    lines[#lines + 1] = ("%s  (%s)"):format(rec.name, rec.archive)
    lines[#lines + 1] = ("%d verts  %d tris  %d materials  %d textures  %.0f KB cached"):format(
      rec.verts or 0, rec.tris or 0, rec.mats or 0, #(rec.tex or {}), (rec.bytes or 0) / 1024)
  end
  lines[#lines + 1] = ("frame %.2f ms (max %.1f)  %d fps  3D draw calls %d  total %d"):format(
    self.frameMs, self.frameMaxShown or 0, love.timer.getFPS(), self.stats3d.drawcalls or 0, st.drawcalls)
  lines[#lines + 1] = ("model tex %.1f MB (GPU total %.1f)  mesh %.1f MB  lua %.1f MB  load %.0f ms (tex %.0f)"):format(
    self.texCache.bytes / 1048576, st.texturememory / 1048576, (self.meshBytes or 0) / 1048576,
    collectgarbage("count") / 1024, self.loadMs or 0, self.texMs or 0)
  lines[#lines + 1] = ("tex %s%s  res %d%%  light %s  uv %s  env %s  model lights %s"):format(self.quality,
    self.texCache.dxt and " DXT1" or " RGBA", V.SCALES[self.scaleIx] * 100, self.lambert == 1 and "on" or "off",
    self.texMatrix and "matrix" or "raw", self.noEnv and "off" or "on",
    (rec and rec.lights) and (self.noLights and "off" or (#rec.lights.inf .. " dir")) or "none")
  local sk = self.model and self.model.skin
  if sk then
    lines[#lines + 1] = ("skin %s (%d joints, palette %d%s)  pose %.3f ms%s"):format(sk.mode:upper(), sk.joints, sk.np,
      sk.mode == "gpu" and (" -> bucket " .. tostring(require("src.colosseum.render.CmdlSkin").bucketFor(sk.np))) or "",
      self.poseMs or 0, sk.why and ("  (" .. tostring(sk.why) .. ")") or "")
  end
  if self.clip then
    lines[#lines + 1] = ("anim %d/%d  %d frames  frame %.1f  %s  %d keys (decoded in %.1f ms)"):format(self.clipIx, #self.anims.clips,
      self.clip.frames, self.animFrame, self.playing and "playing" or "paused", self.clip.keys or 0, self.clipMs or 0)
  end
  if self.animError then lines[#lines + 1] = "anim error: " .. tostring(self.animError) end
  if self.collision then
    local c = self.collision.counts
    lines[#lines + 1] = ("collision: %d triangles  floors %d  walls %d  low walls %d  slot4 %d  (C)"):format(
      self.collision.triangles, c[1] or 0, c[2] or 0, c[3] or 0, c[4] or 0)
  elseif self.collisionError then lines[#lines + 1] = "collision: " .. tostring(self.collisionError) end
  if self.loadError then lines[#lines + 1] = "LOAD ERROR: " .. tostring(self.loadError) end
  if self.texCache.lastError then lines[#lines + 1] = "texture error: " .. tostring(self.texCache.lastError) end
  local f = self:font(12 * L.u)
  g.setFont(f)
  local lh = f:getHeight() + 2
  local h = #lines * lh + 8
  g.setColor(0, 0, 0, 0.55)
  g.rectangle("fill", L.view.x, L.view.y, L.view.w, h)
  g.setColor(1, 1, 1, 1)
  for i, s in ipairs(lines) do g.print(s, L.view.x + 6, L.view.y + 4 + (i - 1) * lh) end
end

function V:drawAnimBar(L)
  if not (L.animButtons and #L.animButtons > 0) then return end
  local g = love.graphics
  local f = self:font(13 * L.u)
  g.setFont(f)
  for _, b in ipairs(L.animButtons) do
    g.setColor(0.08, 0.09, 0.12, 0.85)
    g.rectangle("fill", b.x, b.y, b.w, b.h, 6, 6)
    g.setColor(1, 1, 1, 1)
    g.printf(b.label, b.x, b.y + (b.h - f:getHeight()) / 2, b.w, "center")
  end
  local b = L.animButtons[1]
  local text = ("ANIM %d/%d  %df  f%.0f"):format(self.clipIx or 0, #self.anims.clips, self.clip and self.clip.frames or 0, self.animFrame)
  g.setColor(0, 0, 0, 0.6)
  g.rectangle("fill", L.animInfoX - 4, b.y, f:getWidth(text) + 8, b.h, 4, 4)
  g.setColor(1, 0.85, 0.4, 1)
  g.print(text, L.animInfoX, b.y + (b.h - f:getHeight()) / 2)
end

function V:draw()
  local L = self:layout()
  love.graphics.clear(0, 0, 0, 1)
  self:draw3d(L)
  self:drawList(L)
  self:drawTop(L)
  self:drawAnimBar(L)
  if self.showHud then self:drawHud(L) end
  love.graphics.setColor(1, 1, 1, 1)
end

function V:quit()
  if self.model then self.model:release() end
  if self.texCache then self.texCache:release() end
  self.model = nil
end

return V
