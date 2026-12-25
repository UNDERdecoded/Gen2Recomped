-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE TITLE SCREEN AND ITS TOP MENU (round 3; round 4: the disc's
-- own layout, animation and menu).
--
-- From the title archive (cache: xd_title.lua + xd_ui4.lua, read at import):
--   * the 3D backdrop title_start_bg (its first clip looping) through the
--     Colosseum model path, seen from the camera DAT title_camera (round 3);
--   * the 0x30 set title_start_00 (XdSwf30 / XdSwfDraw, round 4): its own
--     timeline places, scales, fades and turns the logo's pictures; its frame
--     LABELS drive the screen (FORMATS.md "0x30 sets: the tag stream"):
--       start .. end      the logo's entrance (played once; START skips it)
--       end               held: PRESS START (its sprite blinks) and the logo's glint
--       end .. back_play  START: PRESS START fades, the bar folds, the menu's band
--                         comes in (window, menu_play .. menu_end), then held
--       back_play .. (the last frame) B: the band goes, then end again
--   * the top menu (XD's own): NEW GAME / CONTINUE / VS MODE, OPTIONS / EXIT,
--     the help line under them; its frames and outlines are the texture
--     uv_ttl_select_00 (XdGtx), the labels and help lines the title's
--     system_tool messages (17481 NEW GAME, 17482 CONTINUE, 17484 VS MODE,
--     17483 OPTIONS, 17500 EXIT; help 17122 / 17121 / 17486 / 17123 / 17126);
--     NEW GAME asks 17113 (the new-story question, YES / NO with
--     the cursor on NO, as the game does), or 17228 over a save.
-- RECONSTRUCTED (measured on the running game, not read from its code): where
-- the menu's buttons, pills, help box and the question's YES / NO stand (MENU),
-- which piece of uv_ttl_select_00 is which (PIECES), the label font (LOVE's).
-- VS MODE is not ported: its pick shows a line saying so. OPTIONS (round 22) opens Xd22Options: the disc's
-- screen (window 0x117: Sound, Rumble Feature, EXIT) and the port's pages (every Colosseum option, graphics).
-- Input: Enter / Space / Z = A, Esc / X / Backspace = B, arrows / WASD;
-- pad A / B / START / D-pad; touch / mouse: a tap = A, a tap on a button picks it.

local T = {}
T.__index = T

T.FADE = 0.5
T.LABELS = { new = 17481, continue = 17482, vs = 17484, options = 17483, exit = 17500 }
T.HELP = { new = 17122, continue = 17121, vs = 17486, options = 17123, exit = 17126 }
T.ASK_NEW, T.ASK_OVER = 17113, 17228
T.NO_SAVE = 156
T.TEXT = "data/generated/xd_text/title.system_tool.lua"
T.UI = "data/generated/xd_ui4.lua"
-- the menu's layout on the set's 640 x 480 screen (RECONSTRUCTED from the running game)
T.MENU = {
  new = { 139, 293, "big" }, continue = { 319, 293, "big" }, vs = { 499, 293, "big" },
  options = { 372, 364, "pill" }, exit = { 528, 364, "pill" },
  help = { 65, 392, 510, 56 }, helpText = { 82, 420 },
  big = { 148, 72 }, bigOutline = { 156, 77 }, pill = { 134, 31 },
}
T.ORDER = { "new", "continue", "vs", "options", "exit" }
T.NAV = { new = { r = "continue", d = "options" }, continue = { l = "new", r = "vs", d = "options" },
  vs = { l = "continue", d = "exit" }, options = { u = "continue", r = "exit" }, exit = { u = "vs", l = "options" } }
T.NAV.new.d = "continue" -- xd50m: Dolphin (kit xd/menus50 frames/t50opt f49 -> f97): down on NEW GAME picks CONTINUE, a second down OPTIONS (f145), a third stays
-- uv_ttl_select_00's pieces { x, y, w, h } (RECONSTRUCTED: the islands of the texture)
T.PIECES = { button = { 12, 2, 160, 69 }, outline = { 14, 75, 166, 75 }, pill = { 13, 156, 121, 24 }, pill2 = { 89, 187, 151, 24 } }

local function plain(s) return ((s or ""):gsub("\1%z", "\n"):gsub("\1.", ""):gsub("[%z\2-\9\11-\31]", "")) end

function T.new(opts)
  local self = setmetatable({ opts = opts or {}, cache = opts and opts.cache, t = 0, state = "intro", fade = 1,
    sel = "new", mode = "front", stats = { pictures = 0, frames = 0 } }, T)
  self.screen = self
  local cache = self.cache
  local okI, idx = pcall(cache.loadLua, cache, require("src.xd.XdImport").INDEX)
  self.index = okI and type(idx) == "table" and idx or {}
  local okD, doc = pcall(cache.loadLua, cache, require("src.xd.XdImport").TITLE_DOC)
  self.doc = okD and type(doc) == "table" and doc or {}
  local okU, ui = pcall(cache.loadLua, cache, T.UI)
  self.ui = okU and type(ui) == "table" and ui or {}
  local okT, txt = pcall(cache.loadLua, cache, T.TEXT)
  self.text = okT and type(txt) == "table" and txt or {}
  self.hasSave = require("src.xd.XdState").exists()
  if self.hasSave then self.sel = "continue" end
  self:_loadScene()
  self:_loadSet()
  self:_loadAtlas()
  return self
end

function T:msg(id) return plain(self.text[id]) end

function T:_loadScene()
  self.pf = { cache = self.cache, index = self.index }
  local okT, TC = pcall(require, "src.colosseum.render.TexCache")
  if okT then pcall(function() self.pf.texCache = TC.new(self.cache, self.index, {}) end) end
  local rec
  for _, m in ipairs(self.index.models or {}) do
    if m.archive == require("src.xd.XdImport").TITLE_ARCHIVE and m.name == "title_start_bg" then rec = m end
  end
  if rec and self.pf.texCache then
    local A = require("src.colosseum.field.FieldActor")
    local ok, m = pcall(A.model, self.pf, rec)
    if ok and m and m.mesh then
      -- round 4: the backdrop's material clip (its clouds' colour) plays in time after each pose,
      -- as the Colosseum front end's scenes do (models/MatAnim.ambient)
      if m.mesh.matAnim and not m.mesh._xdAmbient then
        m.mesh._xdAmbient = true
        local MA = require("src.colosseum.models.MatAnim")
        local oPose = m.mesh.setPose
        m.mesh.setPose = function(mesh, ...) local r = oPose(mesh, ...); pcall(MA.ambient, mesh); return r end
      end
      -- xd5: THE SKY'S LAYERS. The backdrop is three nested cylinders (joints scaled 0.72 /
      -- 0.68 / 0.64): the outer one the purple nebula (a C8 picture, RGB565 palette, opaque),
      -- then two grey cloud layers (I8 pictures, the TObj's colour map MODULATE, no alpha map).
      -- The DAT's PEDescs: the first cloud layer type 1 (BLEND) src ONE, dst INVSRCCLR (a
      -- SCREEN), the second ONE / ONE (add, which the shared importer records). The screen
      -- is not in the cache's material record, so it is set here (the title's own model: its
      -- second part is that layer, the DAT's draw order). NOT the purple tint's fix: with it
      -- the sky is still black at PRESS START; the nebula part draws purple alone and in
      -- some frames (docs/xd/FORMATS.md "Round 5: the title's sky")
      local p2 = m.mesh.parts and m.mesh.parts[2]
      if p2 and not p2.blend and p2.image then p2.blend, p2.translucent = "screen", true end
      -- xd6: THE PURPLE TINT'S CAUSE. The load-time TexAlpha pass (models/TexAlpha: an OPAQUE
      -- material whose base map's ALPHAMAP is NONE draws with the "replace" blend) marked this
      -- layer while it was still opaque, so its draw REPLACED the nebula under it, whatever blend
      -- was set here (r6 kit: a per-draw log of the blend state: part 2 "replace premultiplied").
      -- A screen layer is not opaque: its replace mark goes
      if p2 and p2.blend == "screen" then p2.noTexAlpha = nil end -- xd6
      local a = A.new(m, nil, 0, 0, 0, 0)
      a.clip, a.frame = A.clip(m, 1) or false, 0
      self.bg = { m = m, a = a }
    end
  end
  for _, c in pairs(self.doc.cameras or {}) do self.cam = c end
end

function T:_loadSet()
  local path
  for name, rel in pairs(self.doc.pics or {}) do if name == "title_start_00" then path = rel end end
  local s = path and self.cache:read(path)
  if not s then return end
  local ok, D = pcall(require("src.xd.XdSwfDraw").new, s)
  if ok and D then
    self.swf = D
    for _ in pairs(D.images) do self.stats.pictures = self.stats.pictures + 1 end
    D:play("start", "end")
  end
end

function T:_loadAtlas()
  local rel = self.ui.title and self.ui.title.uv_ttl_select_00
  local s = rel and self.cache:read(rel)
  if not s then return end
  local ok, img = pcall(function()
    local rgba, w, h = require("src.xd.XdGtx").decode(s)
    if not rgba then return nil end
    local im = love.graphics.newImage(love.image.newImageData(w, h, "rgba8", rgba))
    im:setFilter("linear", "linear")
    return im
  end)
  if ok and img then
    self.atlas = img
    self.quads = {}
    for k, p in pairs(T.PIECES) do self.quads[k] = love.graphics.newQuad(p[1], p[2], p[3], p[4], img:getDimensions()) end
  end
end

-- ---- frames ---------------------------------------------------------------------------------
function T:update(dt)
  dt = math.min(dt or 0, 0.1)
  if self.opt22 then pcall(self.opt22.update, self.opt22, dt) end -- xd20 (r22 menus)
  self.t = self.t + dt
  if self.bg and self.bg.a.clip then
    local len = math.max(1, self.bg.a.clip.frames)
    self.bg.a.frame = (self.bg.a.frame + dt * 60) % len
  end
  local D = self.swf
  if D then
    D:update(dt)
    self.stats.frames = D.frame
    if self.state == "intro" and D.done then self:toPress() end
    if self.state == "menu_in" and D.done then self.state = "menu" end
    if self.state == "back" and D.done then self:toPress() end
  elseif self.state == "intro" and self.t > 1.5 then
    self.state = "press"
  end
  if self.state ~= "out" then self.fade = math.max(0, self.fade - dt / T.FADE) end
  if self.state == "out" then
    self.fade = math.min(1, self.fade + dt / T.FADE)
    if self.fade >= 1 and not self.started then
      self.started = true
      if self.opts.start then self.opts.start(self.pick == "new") end
    end
  end
  if self.note then self.note.t = self.note.t - dt; if self.note.t <= 0 then self.note = nil end end
end

function T:toPress()
  self.state = "press"
  if self.swf then local e = self.swf:label("end") or 1; self.swf:play(e, e + 1) end -- held on `end` (its sprites keep running)
end

function T:press()
  if self.question then return self:answer(self.question.sel == 1) end
  if self.note then self.note = nil; return end
  if self.state == "intro" then self:toPress()
  elseif self.state == "press" then
    self.state = "menu_in"
    if self.swf then self.swf:play("end", "back_play") else self.state = "menu" end
  elseif self.state == "menu" then self:choose(self.sel) end
end

function T:choose(item)
  if item == "new" then
    self.question = { sel = 2, text = self:msg(self.hasSave and T.ASK_OVER or T.ASK_NEW) } -- the game puts the cursor on NO
  elseif item == "continue" then
    if self.hasSave then self.pick = "continue"; self.state = "out" else self.note = { text = self:msg(T.NO_SAVE), t = 3 } end
  elseif item == "exit" then
    if self.opts.quit then self.opts.quit() end
  elseif item == "options" then -- xd20 (r22 menus): the disc's OPTIONS screen (window 0x117) + the port's pages (Xd22Options)
    local ok, scr = pcall(function() return require("src.xd.Xd22Options").new({ cache = self.cache, onClose = function() self.opt22 = nil end }) end)
    if ok and scr then self.opt22 = scr else self.note = { text = "OPTIONS: " .. tostring(scr), t = 2.5 } end
  else
    self.note = { text = (item == "vs" and "VS MODE" or "OPTIONS") .. " is not in this port yet.", t = 2.5 }
  end
end

function T:answer(yes)
  self.question = nil
  if yes then self.pick = "new"; self.state = "out" end
end

function T:back()
  if self.question then self.question = nil; return true end
  if self.note then self.note = nil; return true end
  if self.state == "menu" then
    self.state = "back"
    if self.swf then self.swf:play("back_play", nil) else self:toPress() end
    return true
  end
end

function T:move(dir)
  if self.question then
    if dir == "u" or dir == "d" then self.question.sel = self.question.sel == 1 and 2 or 1 end
    return
  end
  if self.state ~= "menu" then return end
  local n = T.NAV[self.sel] and T.NAV[self.sel][dir]
  if n then self.sel = n end
end

local A_KEYS = { ["return"] = true, kpenter = true, space = true, z = true }
local B_KEYS = { escape = true, x = true, backspace = true }
local DIRS = { up = "u", w = "u", down = "d", s = "d", left = "l", a = "l", right = "r", d = "r" }
function T:keypressed(key)
  if self.opt22 then return self.opt22:keypressed(key) end -- xd20 (r22 menus): the OPTIONS screen takes the keys
  if A_KEYS[key] then self:press()
  elseif B_KEYS[key] then
    if not self:back() and (self.state == "press" or self.state == "intro") and self.opts.quit and key == "escape" then self.opts.quit() end
  elseif DIRS[key] then self:move(DIRS[key]) end
end
function T:gamepadpressed(_, b)
  if self.opt22 then return self.opt22:gamepadpressed(b) end -- xd20 (r22 menus)
  if b == "a" or b == "start" then self:press()
  elseif b == "b" or b == "back" then self:back()
  elseif b == "dpup" then self:move("u") elseif b == "dpdown" then self:move("d")
  elseif b == "dpleft" then self:move("l") elseif b == "dpright" then self:move("r") end
end
function T:touchpressed(_, x, y)
  if self.opt22 then return self.opt22:touchpressed(x, y) end -- xd20 (r22 menus)
  local function hit(r) return r and x >= r.x and x <= r.x + r.w and y >= r.y and y <= r.y + r.h end
  if self.question then
    for i, r in ipairs(self.qrects or {}) do if hit(r) then self.question.sel = i; return self:press() end end
    return
  end
  if self.state == "menu" then
    for k, r in pairs(self.rects or {}) do if hit(r) then self.sel = k; return self:press() end end
    return
  end
  self:press()
end
function T:mousepressed(x, y, b) if b == 1 then return self:touchpressed(nil, x, y) end end

-- ---- drawing -----------------------------------------------------------------------------------
function T:screenRect()
  local w, h = love.graphics.getDimensions()
  local k = math.min(w / 640, h / 480)
  return (w - 640 * k) / 2, (h - 480 * k) / 2, k
end

function T:drawScene()
  local g = love.graphics
  local w, h = g.getDimensions()
  g.clear(0, 0, 0, 1)
  if not self.bg then return end
  if not self.canvas or self.canvas:getWidth() ~= w or self.canvas:getHeight() ~= h then
    self.canvas = g.newCanvas(w, h, { dpiscale = 1 })
  end
  local MM = require("src.colosseum.render.ModelMesh")
  local ex, ey, ez, ax, ay, az, fov = 0, 0, 20, 0, 0, 0, 30
  if self.cam then ex, ey, ez, ax, ay, az, fov = require("src.colosseum.EventCamera").at(self.cam, 0) end
  local view = MM.lookAt(ex, ey, ez, ax, ay, az)
  local proj = MM.perspective(math.rad(fov or 30), w / h, math.max(0.05, (self.cam and self.cam.near) or 0.1),
    math.min(40000, (self.cam and self.cam.far) or 1000))
  g.push("all")
  g.setCanvas({ self.canvas, depth = true })
  g.clear(0, 0, 0, 1, true, 1)
  g.setColor(1, 1, 1, 1)
  pcall(self.bg.a.draw, self.bg.a, MM.mul4(proj, view), view, { flipY = -1, texMatrix = true })
  g.setCanvas()
  g.pop()
  g.setColor(1, 1, 1, 1)
  g.draw(self.canvas, 0, 0)
end

function T:font(size)
  self.fonts = self.fonts or {}
  size = math.max(8, math.floor(size))
  local f = self.fonts[size]
  if not f then f = love.graphics.newFont(size); self.fonts[size] = f end
  return f
end

local function piece(self, name, cx, cy, w, h, ox, oy, k, r, g, b, a)
  local q = self.quads and self.quads[name]
  if not q then return false end
  local _, _, qw, qh = q:getViewport()
  love.graphics.setColor(r or 1, g or 1, b or 1, a or 1)
  love.graphics.draw(self.atlas, q, ox + (cx - w / 2) * k, oy + (cy - h / 2) * k, 0, w * k / qw, h * k / qh)
  return true
end

function T:drawMenu(ox, oy, k)
  local g = love.graphics
  local M = T.MENU
  self.rects = {}
  local appear = 1
  if self.state == "menu_in" and self.swf then
    local a, b = self.swf:label("menu_play") or 1, self.swf:label("back_play") or 2
    appear = math.max(0, math.min(1, (self.swf.frame - a) / math.max(1, (b - a) * 0.6)))
  end
  if appear <= 0 then return end
  for _, it in ipairs(T.ORDER) do
    local p = M[it]
    local cx, cy, kind = p[1], p[2], p[3]
    local sel = self.sel == it and self.state == "menu" and not self.question
    if kind == "big" then
      if not piece(self, "button", cx, cy, M.big[1], M.big[2], ox, oy, k, 1, 1, 1, appear) then
        g.setColor(0.25, 0.25, 0.27, appear); g.rectangle("fill", ox + (cx - 74) * k, oy + (cy - 36) * k, 148 * k, 72 * k, 8 * k)
      end
      if sel then piece(self, "outline", cx, cy, M.bigOutline[1], M.bigOutline[2], ox, oy, k, 1, 1, 1, appear) end
      self.rects[it] = { x = ox + (cx - 78) * k, y = oy + (cy - 38) * k, w = 156 * k, h = 77 * k }
    else
      local w, h = M.pill[1], M.pill[2]
      g.setColor(0.08, 0.08, 0.1, 0.92 * appear)
      g.rectangle("fill", ox + (cx - w / 2) * k, oy + (cy - h / 2) * k, w * k, h * k, h / 2 * k)
      local c = sel and 1 or 0.55
      piece(self, "pill", cx, cy, w, h, ox, oy, k, c, c, c, appear)
      self.rects[it] = { x = ox + (cx - w / 2) * k, y = oy + (cy - h / 2) * k, w = w * k, h = h * k }
    end
    local label = self:msg(T.LABELS[it])
    local font = self:font((kind == "big" and 17 or 16) * k)
    g.setFont(font)
    local lines = select(2, label:gsub("\n", "")) + 1
    local th = font:getHeight() * lines
    g.setColor(1, 1, 1, appear)
    local r = self.rects[it]
    local ui51 = self:ui51() -- xd51m: the label's own codes (0x07 font 1, 0x53 centred) in the disc font (Xd51Font)
    local w51 = (kind == "big" and M.big[1] or M.pill[1]) * k
    local h51 = (kind == "big" and M.big[2] or M.pill[2]) * k
    if not (ui51 and require("src.xd.Xd51Font").draw(ui51, self.text[T.LABELS[it]] or label, ox + cx * k - w51 / 2, oy + cy * k - h51 / 2 + T.LABEL_DY51 * k, w51, h51,
      { scale = k, color = { 1, 1, 1, appear }, align = "center", vcenter = true })) then
      g.printf(label, r.x, r.y + (r.h - th) / 2, r.w, "center")
    end
  end
  -- the help box and its line
  local hb = M.help
  g.setColor(0.06, 0.06, 0.08, 0.72 * appear)
  g.rectangle("fill", ox + hb[1] * k, oy + hb[2] * k, hb[3] * k, hb[4] * k, 8 * k)
  local help = self.note and self.note.text or self.question and self.question.text or self:msg(T.HELP[self.sel])
  g.setFont(self:font(17 * k))
  g.setColor(1, 1, 1, appear)
  local ui51 = self:ui51() -- xd51m: the help line in the disc font 0 at scale 1 (Dolphin t50opt f193: 445 px = font 0's 448)
  if ui51 then
    local X51 = require("src.xd.Xd51Font")
    local n51 = select(2, help:gsub("\n", "")) + 1
    local step = X51.lineStep(ui51, 0)
    local y51 = T.HELP51[2] - ((n51 - 1) * step) / 2
    for i, l in ipairs((function() local t = {} for ln in (help .. "\n"):gmatch("(.-)\n") do t[#t + 1] = ln end return t end)()) do
      if i <= n51 then ui51.g:text(0, l, ox + T.HELP51[1] * k, oy + (y51 + (i - 1) * step) * k, { scale = k, color = { 1, 1, 1, appear } }) end
    end
  else
    g.printf(help, ox + M.helpText[1] * k, oy + (M.helpText[2] - 9 * (select(2, help:gsub("\n", "")) + 1)) * k, (hb[3] - 34) * k, "left")
  end
end

-- xd51m: the disc font (Xd7Ui) for the title's words; nil without a cache / fonts (LOVE's font then)
T.LABEL_DY51 = -2     -- RECONSTRUCTED: the label block's offset from the capsule's centre (run t51a ink 2 px low vs Dolphin t50opt f193)
T.HELP51 = { 66, 404 } -- the help line's pen (game units): Dolphin t50opt f193 ink from x 67, y 411 (RECONSTRUCTED: run t51a ink 4 px low at 408)
function T:ui51()
  if self._ui51 == nil then
    local ok, ui = pcall(function() return require("src.xd.Xd7Ui").get({ cache = self.cache, index = self.index }) end)
    self._ui51 = (ok and ui) or false
  end
  return self._ui51 or nil
end

function T:drawQuestion(ox, oy, k)
  local q = self.question
  if not q then return end
  local g = love.graphics
  local x, y, w, h = 52, 250, 92, 62
  g.setColor(0.1, 0.1, 0.12, 0.94)
  g.rectangle("fill", ox + x * k, oy + y * k, w * k, h * k, 8 * k)
  g.setColor(0.6, 0.6, 0.62, 1)
  g.rectangle("line", ox + x * k, oy + y * k, w * k, h * k, 8 * k)
  self.qrects = {}
  g.setFont(self:font(16 * k))
  for i, lab in ipairs({ "YES", "NO" }) do
    local ry = y + 8 + (i - 1) * 26
    local r = { x = ox + (x + 8) * k, y = oy + ry * k, w = (w - 16) * k, h = 22 * k }
    self.qrects[i] = r
    if q.sel == i then
      g.setColor(0.75, 0.1, 0.1, 1); g.circle("fill", r.x + 9 * k, r.y + r.h / 2, 6 * k)
    end
    g.setColor(1, 1, 1, 1)
    g.printf(lab, r.x, r.y + (r.h - g.getFont():getHeight()) / 2, r.w, "center")
  end
end

function T:draw()
  local g = love.graphics
  self:drawScene()
  local ox, oy, k = self:screenRect()
  if self.swf then
    self.swf:draw(ox, oy, k)
  else
    g.setColor(1, 1, 1, 1); g.setFont(self:font(24 * k)); g.printf("POKEMON XD", 0, oy + 160 * k, g.getWidth(), "center")
    if self.state == "press" then g.printf("PRESS START", 0, oy + 300 * k, g.getWidth(), "center") end
  end
  if self.state == "menu" or self.state == "menu_in" or self.state == "out" then self:drawMenu(ox, oy, k) end
  self:drawQuestion(ox, oy, k)
  if self.fade > 0 then
    g.setColor(0, 0, 0, self.fade)
    g.rectangle("fill", 0, 0, g.getWidth(), g.getHeight())
  end
  if self.opt22 then pcall(self.opt22.draw, self.opt22) end -- xd20 (r22 menus): the OPTIONS screen over the title
  g.setColor(1, 1, 1, 1)
end

function T:quit()
  for _, m in pairs(self.pf and self.pf.models or {}) do if m.mesh and m.mesh.release then pcall(m.mesh.release, m.mesh) end end
  if self.pf and self.pf.texCache and self.pf.texCache.release then pcall(self.pf.texCache.release, self.pf.texCache) end
  if self.swf then self.swf:release() end
  if self.atlas then self.atlas:release(); self.atlas = nil end
end

return T
