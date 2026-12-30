-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE P*DA GADGET IN THE FIELD (round 10), for field/FieldBag (+ FieldShop).
--
-- The cache's skinned P*DA (MenuGadget, cacheVersion 9: pda_menu's pda_00
-- with its one 29-frame clip, its camera and lights) drawn over the field
-- in the menus' 640 x 480 space, posed by its clip:
--
--   FROM THE GAME'S CODE (native 27, start.dol): the clip runs from frame 0
--   at rate 1.0 (60 frames a second: 29 frames = 0.48 s) seen from the
--   scene's own camera (eye 0, 0, 71 -> the origin, vertical field of view
--   41.5 degrees) under the scene's lights; sound effect 0x448 starts with
--   it (counted: no audio yet); the menu waits for the clip's end before it
--   takes input; leaving fades to black in 0.8 s (native 28 kind 3). Only
--   the Strategy Memo's pages load pda_bg (its looping 299-frame clip, seen
--   from cam_PDA_bg); round 13: the main page fills the screen
--   (field/FieldPdaScreen).
--   THE PORT'S CHOICES: the game opens the gadget for the P*DA menu only
--   (no other menu's code loads pda_00). MODE "pda" (round 12: the
--   default, the game's behaviour) opens it for the P*DA only; MODE "all"
--   (round 10's user request, an option) also opens it for the field menu,
--   the party, the bag, the summary and the PC. Closing plays
--   the clip BACKWARDS under the 0.8 s fade (the game has no closing clip);
--   a page change dips the screen's glow (0.12 s: reconstructed); the field
--   behind is dimmed (reconstructed).
--
-- Performance: one shared skinned mesh (FieldActor.model: the same
-- CmdlMesh / texture cache as the field), posed only while the clip plays
-- (a held pose is not re-posed); one canvas at the menu space's size, drawn
-- again only when the pose or the size changes.

local Actor = require("src.colosseum.field.FieldActor")
local MM = require("src.colosseum.render.ModelMesh")

local Gd = {}
Gd.__index = Gd

Gd.PATH = "data/generated/colosseum_gadget.lua"
-- round 12: "pda" (the game's: only the P*DA loads the device, FieldMenuFlow) is the
-- default; "all" (round 10's choice: the device behind every menu page) is an option
Gd.MODE = "pda"
-- the field behind, once open (reconstructed), over the field menu's own half-dim
-- (FieldMenuFlow): 1 - 0.5 * (1 - 0.64) = the round 10 look's 0.82
Gd.DIM = 0.64
-- round 10b: the open device's share of the menu space's height. The
-- game's own camera (eye at 71, ~41.5 degrees) shows it at about a fifth
-- (measured at room load: stats.gameShare); the port moves the eye in
-- along the same path so the device is the screen's focus
Gd.FILL = 0.8
Gd.MEASURE_W, Gd.MEASURE_H = 256, 192
-- round 10b: the party / bag / summary pages sit ON the main screen: the
-- camera moves in until the screen fills the menu space (reconstructed)
Gd.FOCUS_SECONDS = 0.25
Gd.PAGE_SECONDS = 0.12     -- a page change's glow dip (reconstructed)
Gd.W, Gd.H = 640, 480

-- the cache's gadget (one per field), false when the cache has none
function Gd.get(field)
  if not field then return nil end
  if field.gadget ~= nil then return field.gadget or nil end
  local ok, doc = pcall(field.cache.loadLua, field.cache, Gd.PATH)
  if not ok or type(doc) ~= "table" or type(doc.model) ~= "table" then field.gadget = false; return nil end
  local code = doc.code or {}
  local self = setmetatable({ f = field, doc = doc, state = "closed", frame = 0, rate = code.rate or 1,
    fps = code.fps or 60, fade = code.leaveFadeSeconds or 0.8, sound = code.sound, dirty = true,
    stats = { opened = 0, closed = 0, pages = 0, sounds = 0, renders = 0, renderMs = 0 } }, Gd)
  field.gadget = self
  return self
end

function Gd:model()
  -- a room change releases the field's shared meshes (Field:unloadRoom): load again
  if self.m and (self.f.models or {})[self.doc.model.file] ~= self.m then self.m = nil; self.dirty = true end
  if self.m == nil then
    local m = Actor.model(self.f, self.doc.model)
    self.m = (m and m.mesh and m.mesh.skin and m.anims) and m or false
    if self.m then
      self.actor = Actor.new(self.m, nil, 0, 0, 0, 0)
      self.actor.clip, self.actor.frame = false, 0
      self.clip = Actor.clip(self.m, 1)
      self.last = self.clip and math.max(0, self.clip.frames - 1) or 0
    end
  end
  return self.m or nil
end

-- ---- state --------------------------------------------------------------------------------
-- open: the clip forward from frame 0 (native 27)
function Gd:open()
  if not self:model() then return false end
  if not self.zoom then pcall(self.measure, self) end
  self.state, self.frame, self.after = "opening", 0, nil
  self.stats.opened = self.stats.opened + 1
  self.stats.sounds = self.stats.sounds + 1 -- sound effect 0x448
  if self.sound then pcall(require("src.colosseum.ColosseumAudio").play, self.sound) end -- round 14
  self.lastSound = self.sound
  self.dirty = true
  return true
end

-- close: the clip backwards under the fade; after() once it is shut
function Gd:close(after)
  if self.state == "closed" then if after then after() end return end
  self.state, self.after = "closing", after
  self.focusWant = 0
  if self.frame <= 0 then self.frame = self.last end
  self.stats.closed = self.stats.closed + 1
  self.dirty = true
end

function Gd:page()
  if self.state == "open" then self.pageT = 0; self.stats.pages = self.stats.pages + 1 end
end

function Gd:busy()
  return self.state == "opening" or self.state == "closing" or (self.focusT or 0) ~= (self.focusWant or 0)
end
-- 1: zoom onto the main screen (a sub-page), 0: the whole device
function Gd:focus(v) self.focusWant = v end
function Gd:focused() return (self.focusT or 0) >= 1 end
function Gd:shown() return self.state ~= "closed" end

-- 0..1: how far open (the clip's progress)
function Gd:progress() return self.last > 0 and math.max(0, math.min(1, self.frame / self.last)) or 1 end

function Gd:update(dt)
  dt = math.min(dt or 0, 0.1)
  if self.state == "opening" then
    self.frame = math.min(self.last, self.frame + dt * self.fps * self.rate)
    self.dirty = true
    if self.frame >= self.last then self.state = "open" end
  elseif self.state == "closing" then
    -- backwards over the fade's length
    self.frame = math.max(0, self.frame - dt * self.last / self.fade)
    self.dirty = true
    if self.frame <= 0 then
      self.state = "closed"
      local a = self.after
      self.after = nil
      if a then a() end
    end
  end
  local want = self.focusWant or 0
  local f = self.focusT or 0
  if f ~= want then
    local step = dt / Gd.FOCUS_SECONDS
    f = want > f and math.min(want, f + step) or math.max(want, f - step)
    self.focusT = f
    self.dirty = true
  end
  if self.pageT then
    self.pageT = self.pageT + dt
    if self.pageT >= Gd.PAGE_SECONDS then self.pageT = nil end
  end
end

-- ---- drawing ------------------------------------------------------------------------------
-- the point at t (0..1) along a path's points (by length; a polyline:
-- the paths read so far have 2 points, where the spline is that line)
function Gd.pathAt(pts, t)
  local n = #pts
  if n == 1 then return pts[1][1], pts[1][2], pts[1][3] end
  local lens, total = {}, 0
  for i = 1, n - 1 do
    local a, b = pts[i], pts[i + 1]
    local d = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2 + (b[3] - a[3]) ^ 2)
    lens[i], total = d, total + d
  end
  local want = math.max(0, math.min(1, t)) * total
  for i = 1, n - 1 do
    if want <= lens[i] or i == n - 1 then
      local k = lens[i] > 0 and math.min(1, want / lens[i]) or 0
      local a, b = pts[i], pts[i + 1]
      return a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k
    end
    want = want - lens[i]
  end
  return pts[n][1], pts[n][2], pts[n][3]
end

-- the eye at a frame: on its path (track type 4 = the position along it)
-- when the scene has one, else EventCamera's tracks / the rest position
function Gd.eyeAt(cam, frame)
  local p = cam.eyePath
  local tr = cam.eyeT and cam.eyeT[4]
  if p and p.points and tr and tr.keys then
    local A = require("src.colosseum.HsdAnim")
    local t = A.evaluate(tr.keys, frame + (A.startSign or 1) * (tr.start or 0)) or 0
    return Gd.pathAt(p.points, t)
  end
  local EC = require("src.colosseum.EventCamera")
  local ex, ey, ez = EC.at(cam, frame)
  return ex, ey, ez
end

-- the camera, framed (round 10b): the game's eye path scaled towards the
-- look-at point by self.zoom and both shifted by the device's centre
-- (self.cx, self.cy), so the open device fills Gd.FILL of the height;
-- `game` = true: the game's own camera, untouched
function Gd:camera(w, h, frame, game)
  local cam = self.doc.camera or {}
  local a = cam.at or { 0, 0, 0 }
  local ex, ey, ez = 0, 0, 71
  if cam.eye then ex, ey, ez = Gd.eyeAt(cam, frame or 0) end
  local ax, ay, az = a[1], a[2], a[3]
  if not game and self.zoom then
    local z, cx, cy = self.zoom, self.cx, self.cy
    local f = self.focusT or 0
    if f > 0 and self.focusK then
      local e = f * f * (3 - 2 * f)
      z = z * (1 - e + e / self.focusK)
      cx, cy = cx + e * self.focusX, cy + e * self.focusY
    end
    ex, ey, ez = ax + (ex - ax) * z + cx, ay + (ey - ay) * z + cy, az + (ez - az) * z
    ax, ay = ax + cx, ay + cy
  end
  local view = MM.lookAt(ex, ey, ez, ax, ay, az)
  local proj = MM.perspective(math.rad(cam.fov or 41.5), w / h, math.max(0.1, (cam.near or 0.1) * (self.zoom or 1)), math.min(4000, cam.far or 4000))
  return MM.mul4(proj, view), view
end

-- the visible height at the look-at point's depth, for a camera at frame f
function Gd:visibleH(frame, zoom)
  local cam = self.doc.camera or {}
  local a = cam.at or { 0, 0, 0 }
  local ex, ey, ez = 0, 0, 71
  if cam.eye then ex, ey, ez = Gd.eyeAt(cam, frame) end
  local d = math.sqrt((ex - a[1]) ^ 2 + (ey - a[2]) ^ 2 + (ez - a[3]) ^ 2) * (zoom or 1)
  return 2 * d * math.tan(math.rad(cam.fov or 41.5) / 2)
end

-- Measure the OPEN device (its last frame) seen from the game's camera on a
-- small canvas read back once: the silhouette's box (any alpha) and the
-- main screen's box (the biggest patch of the screens' green). From them:
-- the game's framing (stats.gameShare), the zoom and centre for Gd.FILL,
-- and the screen's rectangle in the 640 x 480 menu space.
function Gd:measure()
  local g = love.graphics
  local W, H = Gd.MEASURE_W, Gd.MEASURE_H
  local cv = g.newCanvas(W, H, { dpiscale = 1 })
  local a = self.actor
  a.clip, a.frame = self.clip or false, self.last
  g.push("all")
  g.setCanvas({ cv, depth = true })
  g.clear(0, 0, 0, 0, true, 1)
  g.setColor(1, 1, 1, 1)
  local vp, view = self:camera(W, H, self.last, true)
  a:draw(vp, view, { flipY = -1, texMatrix = true })
  g.setCanvas()
  g.pop()
  local id = cv:newImageData()
  cv:release()
  -- silhouette box + a green mask (the screens: green clearly above red / blue)
  local x0, y0, x1, y1 = W, H, -1, -1
  local green = {}
  for y = 0, H - 1 do
    for x = 0, W - 1 do
      local r, gg, b, al = id:getPixel(x, y)
      if al > 0.1 then
        if x < x0 then x0 = x end; if x > x1 then x1 = x end
        if y < y0 then y0 = y end; if y > y1 then y1 = y end
        if gg > 0.12 and gg > r * 1.5 + 0.03 and gg > b * 1.05 then green[y * W + x] = true end
      end
    end
  end
  id:release()
  if x1 < 0 then return false end
  -- the biggest 4-connected green patch
  local seen, best = {}, nil
  for k in pairs(green) do
    if not seen[k] then
      local stack, n, bx0, by0, bx1, by1 = { k }, 0, W, H, -1, -1
      seen[k] = true
      while #stack > 0 do
        local c = table.remove(stack)
        n = n + 1
        local x, y = c % W, math.floor(c / W)
        if x < bx0 then bx0 = x end; if x > bx1 then bx1 = x end
        if y < by0 then by0 = y end; if y > by1 then by1 = y end
        for _, nb in ipairs({ c - 1, c + 1, c - W, c + W }) do
          if green[nb] and not seen[nb] then seen[nb] = true; stack[#stack + 1] = nb end
        end
      end
      if not best or n > best.n then best = { n = n, x0 = bx0, y0 = by0, x1 = bx1, y1 = by1 } end
    end
  end
  -- pixels -> world units on the look-at plane (game camera)
  local vh = self:visibleH(self.last)
  local vw = vh * W / H
  local function wx(px) return (px / W - 0.5) * vw end
  local function wy(py) return (0.5 - py / H) * vh end
  local sw, sh = wx(x1 + 1) - wx(x0), wy(y0) - wy(y1 + 1)
  self.stats.gameShare = (y1 - y0 + 1) / H
  local aspect = Gd.W / Gd.H
  local need = math.max(sh, sw / aspect) / Gd.FILL
  self.zoom = need / vh
  self.cx, self.cy = (wx(x0) + wx(x1 + 1)) / 2, (wy(y0) + wy(y1 + 1)) / 2
  -- the main screen in the menu space (the framed camera: linear from world)
  if best then
    local vh2 = vh * self.zoom
    local function mx(px) return (wx(px) - self.cx) / (vh2 * aspect) * Gd.W + Gd.W / 2 end
    local function my(py) return Gd.H / 2 - (wy(py) - self.cy) / vh2 * Gd.H end
    self.screen = { x = mx(best.x0), y = my(best.y0), w = mx(best.x1 + 1) - mx(best.x0), h = my(best.y1 + 1) - my(best.y0) }
    -- the focus on the screen: how much closer, and the world shift to its centre
    local sc = self.screen
    self.focusK = math.min(Gd.W / sc.w, Gd.H / sc.h) * 1.02
    self.focusX = ((sc.x + sc.w / 2) - Gd.W / 2) / Gd.W * vh2 * aspect
    self.focusY = -((sc.y + sc.h / 2) - Gd.H / 2) / Gd.H * vh2
  end
  self.device = { x = (wx(x0) - self.cx) / (vh * self.zoom * aspect) * Gd.W + Gd.W / 2,
    y = Gd.H / 2 - (wy(y0) - self.cy) / (vh * self.zoom) * Gd.H }
  self.device.w = Gd.W - 2 * self.device.x
  self.device.h = Gd.H - 2 * self.device.y
  self.dirty = true
  return true
end

-- Warm up before the first open (round 10b: the first open hitched while
-- the model, its clip, the skin shader, the texture and the menu atlases
-- loaded): one step a frame while no menu is up.
Gd.WARM_ATLASES = { "menu_040", "menu_032", "menu_010", "menu006", "menu002", "menu003", "menu_013", "menu_026" }
function Gd:warm(L, s)
  if self.m and (self.f.models or {})[self.doc.model.file] ~= self.m then self.warmStep = nil end
  local st = self.warmStep or 0
  if st >= 4 then return true end
  local t0 = love.timer.getTime()
  if st == 0 then self:model()
  elseif st == 1 then if self:model() and not self.zoom then pcall(self.measure, self) end
  elseif st == 2 then
    local ui = require("src.colosseum.field.GameUi").get(self.f)
    if ui then for _, t in ipairs(Gd.WARM_ATLASES) do ui:texImage(t) end end
  elseif st == 3 then
    if self:model() then
      local w, h = math.max(16, math.floor(Gd.W * s + 0.5)), math.max(16, math.floor(Gd.H * s + 0.5))
      self.dirty = true
      self:render(w, h)
    end
  end
  self.warmStep = st + 1
  self.stats.warmMs = (self.stats.warmMs or 0) + (love.timer.getTime() - t0) * 1000
  return false
end

-- render the posed gadget into its canvas (w x h pixels)
function Gd:render(w, h)
  local g = love.graphics
  if not self.canvas or self.canvas:getWidth() ~= w or self.canvas:getHeight() ~= h then
    if self.canvas then self.canvas:release() end
    self.canvas = g.newCanvas(w, h, { dpiscale = 1, msaa = 0 })
    self.canvas:setFilter("linear", "linear")
    self.dirty = true
  end
  if not self.dirty then return self.canvas end
  local t0 = love.timer.getTime()
  local a = self.actor
  a.clip, a.frame = self.clip or false, self.frame
  g.push("all")
  g.setCanvas({ self.canvas, depth = true })
  g.clear(0, 0, 0, 0, true, 1)
  g.setColor(1, 1, 1, 1) -- (the vertex colours are multiplied by it)
  local vp, view = self:camera(w, h, self.frame)
  a:draw(vp, view, { flipY = -1, texMatrix = true })
  g.setCanvas()
  g.pop()
  self.dirty = false
  self.stats.renders = self.stats.renders + 1
  self.stats.renderMs = (love.timer.getTime() - t0) * 1000
  return self.canvas
end

-- draw over the field: dim, the gadget in the 640 x 480 space (s, ox, oy:
-- GameUi:begin's scale and origin), the fade while closing
function Gd:draw(L, s, ox, oy)
  if self.state == "closed" or not self:model() then return end
  local g = love.graphics
  local k = self:progress()
  g.push("all")
  g.origin()
  -- the dim follows the clip both ways (reconstructed)
  g.setColor(0, 0, 0, Gd.DIM * (self.state == "open" and 1 or k))
  g.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h)
  local w, h = math.max(16, math.floor(Gd.W * s + 0.5)), math.max(16, math.floor(Gd.H * s + 0.5))
  local cv = self:render(w, h)
  g.setColor(1, 1, 1, 1)
  g.setBlendMode("alpha", "premultiplied")
  g.draw(cv, ox, oy, 0, (Gd.W * s) / w, (Gd.H * s) / h)
  g.setBlendMode("alpha")
  if self.state == "closing" then
    g.setColor(0, 0, 0, 1 - k)
    g.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h)
  end
  g.pop()
end

-- the menu pages' alpha: nothing until the device is open (native 27 waits
-- for the clip), a dip on a page change
function Gd:menuAlpha()
  if self.state == "opening" then return 0 end
  if self.state == "closing" then return 0 end
  if self.pageT then
    local t = self.pageT / Gd.PAGE_SECONDS
    return 0.35 + 0.65 * math.abs(1 - 2 * t)
  end
  return 1
end

function Gd:hudLine()
  local s = self.stats
  return ("gadget %s frame %.1f/%d  opened %d closed %d pages %d  se 0x%x x%d  render %.2f ms (%d)"):format(self.state,
    self.frame, self.last or 0, s.opened, s.closed, s.pages, self.sound or 0, s.sounds, s.renderMs, s.renders)
end

function Gd:release()
  if self.canvas then self.canvas:release(); self.canvas = nil end
  if self.menuCanvas then self.menuCanvas:release(); self.menuCanvas = nil end
end

-- ======================================================================================
-- FieldBag: the gadget around the field menu's pages, and the P*DA page
-- ======================================================================================
-- The P*DA page's entries: pda_menu's text (14003 e-mail, 14004 Snag List,
-- 14005 Strategy Memo, 14001 CANCEL; 14002 its title "P*DA"). Native 27's
-- code runs a three-choice menu (then its pages: Snag List / Strategy Memo
-- / e-mail - not ported yet: a note).
Gd.PDA_TEXT = "data/generated/colosseum_text/pda_menu.lua"
Gd.PDA = { TITLE = 14002, ENTRIES = { 14003, 14004, 14005, 14001 } }

local AK = { ["return"] = true, space = true, z = true, kpenter = true }
local BK = { escape = true, backspace = true, x = true }

function Gd.pdaText(field, id, fallback)
  if field.pdaText == nil then
    local ok, t = pcall(field.cache.loadLua, field.cache, Gd.PDA_TEXT)
    field.pdaText = ok and type(t) == "table" and t or false
  end
  local s = field.pdaText and field.pdaText[id]
  if type(s) ~= "string" then return fallback end
  -- \1 + = the player's name; the black star (P*DA) is not in the fonts' glyphs
  s = s:gsub("\1%+", function() local n = require("src.colosseum.PlayerName").get(); return n == "WES" and "Wes" or n end):gsub("\1.", ""):gsub("[%z\2-\31]", ""):gsub("\226\152\133", "*")
  return s
end

function Gd.bag(B)
  local GameUi = require("src.colosseum.field.GameUi")
  local oOpen, oClose, oKey, oDraw, oRects = B.open, B.close, B.keypressed, B.draw, B.rects

  local function gadget(self) return Gd.get(self.f) end

  function B:open()
    local ok = oOpen(self)
    if ok and Gd.MODE == "all" then
      local gd = gadget(self)
      if gd then gd:open() end
    end
    return ok
  end

  -- with the gadget up: the clip backwards under the fade, then the menu goes
  function B:close()
    local gd = gadget(self)
    if gd and gd:shown() and self.ui then
      if gd.state ~= "closing" then gd:close(function() oClose(self) end) end
      return
    end
    oClose(self)
  end

  local function pdaKeys(self, u, key)
    local n = #Gd.PDA.ENTRIES
    if key == "up" or key == "w" then u.sel = (u.sel - 2) % n + 1
    elseif key == "down" or key == "s" then u.sel = u.sel % n + 1
    elseif BK[key] or (AK[key] and u.sel == n) then
      local gd = gadget(self)
      local back = u.back
      if Gd.MODE == "pda" and gd and gd:shown() then gd:close(function() self.ui = back end)
      else self.ui = back; if gd then gd:page() end end
    elseif AK[key] then
      u.note = Gd.pdaText(self.f, Gd.PDA.ENTRIES[u.sel], "P*DA") .. ": not ported yet."
    end
    return true
  end

  function B:keypressed(key)
    local gd = gadget(self)
    local u = self.ui
    if gd and u and gd:busy() then return true end -- the menu waits for the clip (native 27)
    if u and u.kind == "pda" then return pdaKeys(self, u, key) end
    if u and u.kind == "menu" and AK[key] and B.MENU[u.sel] == "PDA" then
      self.ui = { kind = "pda", sel = 1, back = u }
      if gd then if gd:shown() then gd:page() else gd:open() end end
      return true
    end
    local before = u and u.kind
    local r = oKey(self, key)
    if gd and self.ui and before and self.ui.kind ~= before then gd:page() end
    return r
  end

  -- round 10b: the field menu and the P*DA page drawn ON the device's main
  -- screen (its rectangle measured from the open device: Gd:measure)
  local function onScreen(self)
    local gd = gadget(self)
    local u = self.ui
    return gd and gd.screen and gd.state == "open" and (gd.focusT or 0) <= 0 and u and (u.kind == "menu" or u.kind == "pda") and gd or nil
  end
  function B.screenRows(gd, n, title)
    local sc = gd.screen
    local pad = sc.h * 0.06
    local top = sc.y + pad + (title and sc.h * 0.16 or 0)
    local rh = (sc.y + sc.h - pad - top) / n
    local rows = {}
    for i = 1, n do rows[i] = { i = i, x = sc.x + sc.w * 0.06, y = top + (i - 1) * rh, w = sc.w * 0.88, h = rh } end
    return rows
  end

  function B:rects(L)
    local sgd = onScreen(self)
    if sgd then
      local ui = GameUi.get(self.f)
      if ui then
        ui:begin(L); ui:finish()
        local kind = self.ui.kind
        local rows = B.screenRows(sgd, kind == "pda" and #Gd.PDA.ENTRIES or #B.MENU, kind == "pda")
        local r = { rows = {}, tabs = {}, lh = rows[1].h * (ui.s or 1), fn = self.f:font(19 * L.u) }
        for i, b in ipairs(rows) do r.rows[i] = ui:toScreen(b) end
        r.panel = ui:toScreen(sgd.screen)
        return r
      end
    end
    if self.ui and self.ui.kind == "pda" then
      local ui = GameUi.get(self.f)
      if ui then
        ui:begin(L); ui:finish()
        local r = { rows = {}, tabs = {}, lh = 30 * (ui.s or 1), fn = self.f:font(19 * L.u) }
        for i, b in ipairs(B.pdaLayout()) do r.rows[i] = ui:toScreen(b) end
        r.panel = ui:toScreen({ x = 150, y = 120, w = 340, h = 220 })
        return r
      end
    end
    return oRects(self, L)
  end

  -- the P*DA page (layout reconstructed: native 27's window ids 0xF0 /
  -- 0x10D / 0x71 are not mapped to atlas pieces yet)
  function B.pdaLayout()
    local rows = {}
    for i = 1, #Gd.PDA.ENTRIES do rows[i] = { i = i, x = 200, y = 160 + (i - 1) * 36, w = 240, h = 32 } end
    return rows
  end

  local function drawPda(self, L)
    local ui = GameUi.get(self.f)
    local K = require("src.colosseum.field.FieldSkin")
    local u = self.ui
    if not ui then return end
    ui:begin(L)
    K.window(ui, 150, 112, 340, 230)
    local white, gold, shadow = { 1, 1, 1, 1 }, { 1, 0.86, 0.35, 1 }, { 0, 0, 0, 0.55 }
    ui:text(K.F_MSG, Gd.pdaText(self.f, Gd.PDA.TITLE, "P*DA"), 150, 122, { color = gold, shadow = shadow, align = "center", w = 340 })
    for _, b in ipairs(B.pdaLayout()) do
      local sel = b.i == u.sel
      ui:text(K.F_MENU, Gd.pdaText(self.f, Gd.PDA.ENTRIES[b.i], "?"), b.x + 16, b.y + 6, { color = sel and gold or white, shadow = shadow })
      if sel then K.hand(ui, b.x + 10, b.y + b.h / 2, 0.5) end
    end
    if u.note then K.descBox(ui, L, u.note) end
    ui:finish()
  end

  -- the entries on the screen: label(i) -> text; the hand on the chosen one
  local function drawOnScreen(self, L, ui, gd, labels, title, note)
    local K = require("src.colosseum.field.FieldSkin")
    local u = self.ui
    local white, gold, shadow = { 1, 1, 1, 1 }, { 1, 0.86, 0.35, 1 }, { 0, 0, 0, 0.6 }
    local rows = B.screenRows(gd, #labels, title ~= nil)
    local sc = gd.screen
    ui:begin(L)
    local sz = math.max(0.5, math.min(1.15, rows[1].h / 26))
    if title then
      ui:text(K.F_MENU, title, sc.x, sc.y + sc.h * 0.05, { color = gold, shadow = shadow, align = "center", w = sc.w, scale = sz })
    end
    for _, b in ipairs(rows) do
      local sel = b.i == u.sel
      if sel then
        love.graphics.setColor(0.6, 1, 0.75, 0.16 + 0.1 * GameUi.pulse(1.6))
        love.graphics.rectangle("fill", b.x, b.y + 1, b.w, b.h - 2, 4, 4)
        love.graphics.setColor(1, 1, 1, 1)
      end
      ui:text(K.F_MENU, labels[b.i], b.x + b.h * 0.9, b.y + (b.h - 18 * sz) / 2, { color = sel and gold or white, shadow = shadow, scale = sz })
      if sel then K.hand(ui, b.x + b.h * 0.8, b.y + b.h / 2, 0.42 * sz) end
    end
    -- the money under the device (field menu)
    if u.kind == "menu" then
      local mp = K.piece(ui, "MONEY")
      local shop = self:shop()
      if mp and gd.device then
        local my = math.min(Gd.H - mp.h - 6, gd.device.y + gd.device.h + 4)
        K.moneyBar(ui, mp, (Gd.W - mp.w) / 2, my, tostring(shop and shop.st.money or 0))
      end
    end
    if note then K.descBox(ui, L, note) end
    ui:finish()
  end

  function B:draw(L)
    local gd = gadget(self)
    if gd and not gd:shown() and not self.ui then
      -- warm the gadget up while the field runs (one step a frame)
      local ui = GameUi.get(self.f)
      local s = ui and (function() ui:begin(L); ui:finish(); return ui.s end)() or math.min(L.view.w / Gd.W, L.view.h / Gd.H)
      gd:warm(L, s)
    end
    if gd and gd:shown() and onScreen(self) then
      gd:update(love.timer.getDelta())
      local ui = GameUi.get(self.f)
      if ui then
        ui:begin(L); ui:finish()
        gd:draw(L, ui.s, ui.ox, ui.oy)
        local u = self.ui
        if u.kind == "menu" then
          local labels = {}
          for i, e in ipairs(B.MENU) do labels[i] = self:label(e) end
          drawOnScreen(self, L, ui, gd, labels, nil, u.note)
        else
          local labels = {}
          for i, id in ipairs(Gd.PDA.ENTRIES) do labels[i] = Gd.pdaText(self.f, id, "?") end
          drawOnScreen(self, L, ui, gd, labels, Gd.pdaText(self.f, Gd.PDA.TITLE, "P*DA"), u.note)
        end
        return
      end
    end
    if gd and gd:shown() then
      -- a sub-page: the camera moves onto the main screen first (Gd.focus)
      local sub = self.ui and self.ui.kind ~= "menu" and self.ui.kind ~= "pda" and gd.screen ~= nil
      gd:focus(sub and gd.state == "open" and 1 or 0)
      gd:update(love.timer.getDelta())
      local ui = GameUi.get(self.f)
      local s, ox, oy
      if ui then ui:begin(L); ui:finish(); s, ox, oy = ui.s, ui.ox, ui.oy
      else
        local v = L.view
        s = math.min(v.w / Gd.W, v.h / Gd.H); ox, oy = v.x + (v.w - Gd.W * s) / 2, v.y + (v.h - Gd.H * s) / 2
      end
      gd:draw(L, s, ox, oy)
      if not self.ui then return end
      local a = gd:menuAlpha()
      if sub and not gd:focused() then a = 0 end
      if not sub and (gd.focusT or 0) > 0 then a = 0 end -- moving back out to the device
      if a <= 0 then self.skinOf = nil; return end -- the menu's slide-in starts once the device is open
      if a < 1 then
        -- a page change: the menu through a canvas at that alpha
        local g = love.graphics
        local w, h = g.getDimensions()
        if not gd.menuCanvas or gd.menuCanvas:getWidth() ~= w or gd.menuCanvas:getHeight() ~= h then
          if gd.menuCanvas then gd.menuCanvas:release() end
          gd.menuCanvas = g.newCanvas(w, h)
        end
        g.push("all")
        g.setCanvas(gd.menuCanvas)
        g.clear(0, 0, 0, 0)
        if self.ui.kind == "pda" then drawPda(self, L) else oDraw(self, L) end
        g.setCanvas()
        g.pop()
        g.push("all")
        g.origin()
        g.setBlendMode("alpha", "premultiplied")
        g.setColor(a, a, a, a)
        g.draw(gd.menuCanvas, 0, 0)
        g.pop()
        return
      end
    end
    if self.ui and self.ui.kind == "pda" then return drawPda(self, L) end
    return oDraw(self, L)
  end

  local oHud = B.hudLine
  function B:hudLine()
    local gd = gadget(self)
    local s = oHud and oHud(self) or ""
    if gd then s = s .. "  " .. gd:hudLine() end
    return s
  end
end

return Gd
