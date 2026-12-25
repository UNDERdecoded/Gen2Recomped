-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE NAME ENTRY (round 4): NEW GAME -> the name question -> the field.
--
-- XD's own screen, from its archive name_entry_menu (read at import, kept as
-- read: xd_ui4.lua) and its message table (xd_text/name_entry_menu.lua):
--   * the keyboard: two pages (UPPER / lower) of six rows - messages 15101..15104
--     + 15348 / 15349 (UPPER) and 15105..15108 + 15350 / 15351 (lower), eleven
--     columns each (a space is a gap); BACK (15128) and DONE (15127) under
--     them; the title question (15121); the page names 15124 / 15125, SET
--     (15378); the question "Is \1M OK?" (15130) + YES / NO; the longest name 7
--     (the seven boxes the game draws); an empty name = the first of the
--     disc's default names (15136..: XdState.defaultNames)
--   * the art: menu_014 (frames, the buttons' icons), menu_017 (the striped
--     backdrop tile) - GTX textures (XdGtx)
--   * Michael standing at the left: the archive's character model (rinto_0000)
--     through the Colosseum model path, its idle clip
-- RECONSTRUCTED (measured on the running game): where everything stands
-- (LAYOUT), the backdrop's red tint and the ball shape behind Michael, the
-- model's camera, the cursor's look; the font is LOVE's.
-- Controls: arrows / D-pad move, A = Enter / Space / Z picks a key, B =
-- Backspace / X deletes, Tab / Q / pad X switch UPPER / lower, START / M jumps
-- to DONE; typing a letter on a keyboard enters it (port); touch / mouse: tap
-- a key, BACK, DONE, YES / NO.
-- done(name) is called after YES (the screen fades to black first).

local N = {}
N.__index = N

N.TEXT = "data/generated/xd_text/name_entry_menu.lua"
N.UI = "data/generated/xd_ui4.lua"
N.PAGES = { { 15101, 15102, 15103, 15104, 15348, 15349 }, { 15105, 15106, 15107, 15108, 15350, 15351 } }
N.PAGE_NAMES = { 15124, 15125 }
N.MSG = { TITLE = 15121, ASK = 15130, DONE = 15127, BACK = 15128, SET = 15378 }
N.MAX = 7
N.COLS = 11
N.FADE = 0.5
-- 640 x 480 layout (RECONSTRUCTED from the running game)
N.LAYOUT = { titleBox = { 267, 93, 322, 32 }, panel = { 267, 131, 323, 300 }, inner = { 285, 136, 286, 291 },
  slots = { 345, 141, 24.5, 23, 33 }, grid = { 305, 198, 24.4, 30 }, back = { 467, 365, 93, 23 }, done = { 467, 396, 93, 23 },
  hints = { 389, 40 }, model = { 175, 250 } }
N.CAMZ49 = 30; N.LAYOUT.model[2] = 228 -- xd49m: Michael nearer and higher (RECONSTRUCTED: measured on Dolphin t49kbd f60, head y ~50, feet ~300 of 318)
N.RED49 = { 0.24, 0, 0 } -- xd49m: the stripes' red (RECONSTRUCTED: matched to Dolphin t49kbd's 24 .. 57)

local function plain(s) return ((s or ""):gsub("\1.", ""):gsub("[%z\2-\31]", "")) end
local function chars(s)
  local out = {}
  for c in (s or ""):gmatch("[%z\1-\127\194-\244][\128-\191]*") do out[#out + 1] = c end
  return out
end
N.chars = chars

-- ---- the state machine (no love.* here) -----------------------------------------------------------
function N.new(opts)
  opts = opts or {}
  local self = setmetatable({ opts = opts, text = opts.text or {}, page = 1, row = 0, col = 0, name = {}, phase = "keys",
    t = 0, fade = 1, fadeIn = true, mode = "front" }, N)
  self.screen = self
  self.rows = {}
  for p = 1, 2 do
    self.rows[p] = {}
    for r, id in ipairs(N.PAGES[p]) do self.rows[p][r] = chars(plain(self.text[id])) end
  end
  self.defaults = opts.defaults or {}
  return self
end

function N:msg(id) return plain(self.text[id]) end
function N:nameString() return table.concat(self.name) end

-- the key under the cursor: a character, "back", "done" or nil (a gap)
function N:key(row, col)
  row, col = row or self.row, col or self.col
  if row == 6 then return "back" elseif row == 7 then return "done" end
  local r = self.rows[self.page][row + 1]
  local c = r and r[col + 1]
  if not c or c == " " or c == "" then return nil end
  return c
end

function N:type(c)
  if #self.name < N.MAX then self.name[#self.name + 1] = c; self.lastSound = "type" end
  if #self.name >= N.MAX then self.row, self.col = 7, 10 end -- full: the cursor goes to DONE (the game's rule, RECONSTRUCTED)
end

function N:delete() if #self.name > 0 then table.remove(self.name); self.lastSound = "delete" end end

function N:finishKeys()
  local name = self:nameString():gsub("^%s+", ""):gsub("%s+$", "")
  if name == "" then name = self.defaults[1] or "" end
  if name == "" then return end
  self.pending = name
  self.phase = "ask"
  self.ask = { sel = 1, text = (plain((self.text[N.MSG.ASK] or "Is \1M OK?"):gsub("\1M", function() return name end))) }
end

function N:answer(yes)
  self.ask = nil
  if yes then self.phase = "out"; self.fadeIn = false
  else self.phase = "keys" end
end

-- game buttons: up / down / left / right / a / b / x / start
function N:press(b)
  if self.phase == "ask" then
    if b == "up" or b == "down" then self.ask.sel = self.ask.sel == 1 and 2 or 1
    elseif b == "a" or b == "start" then self:answer(self.ask.sel == 1)
    elseif b == "b" then self:answer(false) end
    return
  end
  if self.phase ~= "keys" then return end
  if b == "left" or b == "right" then
    if self.row >= 6 then return end
    local d = b == "right" and 1 or -1
    for _ = 1, N.COLS do
      self.col = (self.col + d) % N.COLS
      if self:key() then break end
    end
  elseif b == "up" or b == "down" then
    local d = b == "down" and 1 or -1
    local r = self.row
    for _ = 1, 8 do
      r = (r + d) % 8
      if r >= 6 then self.row = r; return end
      local c = self:key(r, self.col)
      if not c then
        -- the nearest key on that row
        for k = 1, N.COLS do
          if self:key(r, (self.col - k) % N.COLS) then c = true; self.col = (self.col - k) % N.COLS; break end
        end
      end
      if c then self.row = r; return end
    end
  elseif b == "a" then
    local k = self:key()
    if k == "back" then self:delete()
    elseif k == "done" then self:finishKeys()
    elseif k then self:type(k) end
  elseif b == "b" then self:delete()
  elseif b == "x" then self.page = self.page == 1 and 2 or 1
  elseif b == "start" then
    if self.row == 7 then self:finishKeys() else self.row, self.col = 7, 10 end
  end
end

-- a typed character found on either page is entered (port)
function N:typeChar(ch)
  if self.phase ~= "keys" then return false end
  for p = 1, 2 do
    for r = 1, 6 do
      for c, x in ipairs(self.rows[p][r] or {}) do
        if x == ch and x ~= " " then self.page, self.row, self.col = p, r - 1, c - 1; self:type(ch); return true end
      end
    end
  end
  return false
end

function N:update(dt)
  dt = math.min(dt or 0, 0.1)
  self.t = self.t + dt
  if self.fadeIn then self.fade = math.max(0, self.fade - dt / N.FADE)
  elseif self.phase == "out" then
    self.fade = math.min(1, self.fade + dt / N.FADE)
    if self.fade >= 1 and not self.finished then
      self.finished = true
      if self.opts.done then self.opts.done(self.pending) end
    end
  end
  if self.actor and self.actor.clip then
    self.actor.frame = (self.actor.frame + dt * 60) % math.max(1, self.actor.clip.frames)
  end
end

local KEYMAP = { up = "up", down = "down", left = "left", right = "right", w = "up", s = "down",
  ["return"] = "a", kpenter = "a", space = "a", z = "a", backspace = "b", x = "b", escape = "b", tab = "x", q = "x", m = "start" }
function N:keypressed(key)
  if self.phase == "keys" and #key == 1 and key:match("%w") and not (key == "x" or key == "z" or key == "q" or key == "m" or key == "w" or key == "s") then
    local up = love and love.keyboard and (love.keyboard.isDown("lshift") or love.keyboard.isDown("rshift"))
    local ch = (up or self.page == 1) and key:upper() or key:lower()
    if self:typeChar(ch) then return end
  end
  local b = KEYMAP[key]
  if b then self:press(b) end
end
function N:textinput() end
function N:gamepadpressed(_, b)
  local m = { dpup = "up", dpdown = "down", dpleft = "left", dpright = "right", a = "a", b = "b", x = "x", y = "x", start = "start" }
  if m[b] then self:press(m[b]) end
end
function N:touchpressed(_, x, y)
  local function hit(r) return r and x >= r.x and x <= r.x + r.w and y >= r.y and y <= r.y + r.h end
  if self.phase == "ask" then
    for i, r in ipairs(self.askRects or {}) do if hit(r) then self.ask.sel = i; return self:press("a") end end
    return
  end
  for _, r in ipairs(self.keyRects or {}) do
    if hit(r) then self.row, self.col = r.row, r.col; return self:press("a") end
  end
end
function N:mousepressed(x, y, b) if b == 1 then return self:touchpressed(nil, x, y) end end

-- ---- art --------------------------------------------------------------------------------------------
function N:loadArt(cache, index)
  self.cache, self.index = cache, index
  local okU, ui = pcall(cache.loadLua, cache, N.UI)
  ui = okU and type(ui) == "table" and ui.name_entry_menu or {}
  local function img(name)
    local s = ui[name] and cache:read(ui[name])
    if not s then return nil end
    local ok, im = pcall(function()
      local rgba, w, h = require("src.xd.XdGtx").decode(s)
      if not rgba then return nil end
      local i = love.graphics.newImage(love.image.newImageData(w, h, "rgba8", rgba))
      i:setFilter("linear", "linear")
      return i
    end)
    return ok and im or nil
  end
  self.tile = img("menu_017")
  if self.tile then self.tile:setWrap("repeat", "repeat") end
  do -- xd49m: the tile's intensity as red (Dolphin t49kbd: the stripes R 24 .. 57, G / B ~0; the tile's own colours are cyan, so the red tint left it navy-black)
    local s = ui["menu_017"] and cache:read(ui["menu_017"])
    local ok, rgba, w, h = pcall(require("src.xd.XdGtx").decode, s or "")
    if ok and rgba then
      local ok2 = pcall(function()
        local d = love.image.newImageData(w, h, "rgba8", rgba)
        d:mapPixel(function(_, _, r, g, b, a) return math.max(r, g, b), 0, 0, a end)
        self.tile49 = love.graphics.newImage(d); self.tile49:setWrap("repeat", "repeat"); self.tile49:setFilter("linear", "linear")
      end)
      if not ok2 then self.tile49 = nil end
    end
  end
  -- Michael (the archive's character model)
  local rec
  for _, m in ipairs(index and index.models or {}) do
    if m.archive == "name_entry_menu" and m.name == "rinto_0000" then rec = m end
  end
  if rec then
    pcall(function()
      self.pf = { cache = cache, index = index, texCache = require("src.colosseum.render.TexCache").new(cache, index, {}) }
      local A = require("src.colosseum.field.FieldActor")
      local m = A.model(self.pf, rec)
      if m and m.mesh then
        local a = A.new(m, nil, 0, 0, 0, 0)
        local idle = A.roleClip and A.roleClip(m, nil, "idle")
        a.clip, a.frame = (idle and A.clip(m, idle)) or A.clip(m, 4) or false, 0
        self.actor = a
      end
    end)
  end
end

function N:screenRect()
  local w, h = love.graphics.getDimensions()
  local k = math.min(w / 640, h / 480)
  return (w - 640 * k) / 2, (h - 480 * k) / 2, k
end

function N:font(size)
  self.fonts = self.fonts or {}
  size = math.max(8, math.floor(size))
  if not self.fonts[size] then self.fonts[size] = love.graphics.newFont(size) end
  return self.fonts[size]
end

function N:drawBackdrop(ox, oy, k)
  local g = love.graphics
  g.setShader(); g.setBlendMode("alpha") -- xd49m: no shader / blend left over from the 3D pass (the tile showed untinted, navy, not red: Dolphin t49kbd)
  g.clear(0, 0, 0, 1)
  if self.tile49 then -- xd49m
    local tw, th = self.tile49:getDimensions()
    self.quad49 = self.quad49 or g.newQuad(0, 0, 640, 480, tw, th)
    g.setColor(N.RED49[1], N.RED49[2], N.RED49[3], 1)
    g.draw(self.tile49, self.quad49, ox, oy, 0, k, k)
  elseif self.tile then
    local tw, th = self.tile:getDimensions()
    self.quad = self.quad or g.newQuad(0, 0, 640, 480, tw, th)
    g.setColor(0.95, 0.12, 0.12, 0.55)
    g.draw(self.tile, self.quad, ox, oy, 0, k, k)
  else
    for y = 0, 480, 6 do g.setColor(0.35, 0.02, 0.02, 0.6); g.rectangle("fill", ox, oy + y * k, 640 * k, 3 * k) end
  end
  -- the ball shape behind Michael (RECONSTRUCTED)
  g.setColor(0, 0, 0, 0.92)
  g.rectangle("fill", ox, oy + 180 * k, 640 * k, 62 * k)
  g.circle("fill", ox + 190 * k, oy + 250 * k, 150 * k)
  g.setColor(0, 0, 0, 0.5)
  g.rectangle("fill", ox, oy, 640 * k, 36 * k)
  g.rectangle("fill", ox, oy + 444 * k, 640 * k, 36 * k)
end

function N:drawModel(ox, oy, k)
  local a = self.actor
  if not a then return end
  local g = love.graphics
  local w, h = g.getDimensions()
  if not self.canvas or self.canvas:getWidth() ~= w or self.canvas:getHeight() ~= h then self.canvas = g.newCanvas(w, h, { dpiscale = 1 }) end
  local MM = require("src.colosseum.render.ModelMesh")
  -- RECONSTRUCTED camera: Michael in full, left of the panel
  local view = MM.lookAt(0, 9, N.CAMZ49 or 34, 0, 8.2, 0) -- xd49m: nearer (Dolphin t49kbd: Michael ~1.13x taller)
  local proj = MM.perspective(math.rad(30), w / h, 0.5, 2000)
  g.push("all")
  g.setCanvas({ self.canvas, depth = true })
  g.clear(0, 0, 0, 0, true, 1)
  g.setColor(1, 1, 1, 1)
  pcall(a.draw, a, MM.mul4(proj, view), view, { flipY = -1, texMatrix = true })
  g.setCanvas()
  g.pop()
  g.setColor(1, 1, 1, 1)
  -- the model's screen is centred: shift it left to the layout's spot
  local mx = ox + N.LAYOUT.model[1] * k - w / 2
  g.draw(self.canvas, mx, oy + (N.LAYOUT.model[2] - 240) * k)
end

-- xd50m: THE HINTS AND THE TITLE IN THE GAME'S OWN ART (Dolphin kit xd/menus49 frames/t49kbd f300, a 640 x 512 dump: y x 480 / 512):
-- the X / A / B glyphs are uv_cmn_help_00's three discs (Xd10Menu.glyph), the words start.dol's font 0 (Xd7Ui) - LOVE's font
-- before. Measured ink: X 359 .. 372 / "lower" 377 .. 430, y 40 .. 53; A 483 .. 502 / "SET" 507 .. 544; B 510 .. 529, y 61 .. 80 /
-- "BACK" 534 .. 591, y 67 .. 79; "Your name?" 377 .. 499, y 102 .. 115; a dark band behind each hint (to x 472 / 582 / 610).
-- RECONSTRUCTED: the font's scale (fitted to those widths) and the bands (the window's own plates are not read).
N.HINTS50 = true
N.FONT50 = { font = 0, sx = 1.0, sy = 0.98, ink = 4, bold = 0.9 }       -- RECONSTRUCTED: font 0's ink top in its cell / the scale fitted to "Your name?" = 123 px (run t50a: 0.78 drew 91)
N.TITLE50 = { cx = 438, y = 102 }
N.HINT50 = { X = { 353, 34, 25, 375, 40, 472 }, A = { 479, 34, 25, 505, 41, 582 }, B = { 506, 58, 25, 532, 67, 610 } } -- xd53m: discs 15 -> 20 px (h 19 -> 25, same centre), text x -2 (run t53a vs Dolphin t49kbd f300, tmp/ink53.py; was 356/37/19/377, 482/37/19/507, 509/61/19/534) -- glyph x, y, h; text x, ink y; band end
function N:ui50()
  if self._ui50 == nil then
    local ok, ui = pcall(function() return self.cache and require("src.xd.Xd7Ui").get({ cache = self.cache }) end)
    self._ui50 = ok and ui or false
  end
  return self._ui50 or nil
end
-- font 0 text in 640 x 480 units: spec { x | cx, y = the ink top }; false without the font
N.FONT52 = { sx = 1, sy = 1, ink = 4 } -- xd53m: was -2; run t53a "Your name?"/lower/SET/BACK ink 6 px BELOW Dolphin t49kbd f300 (tmp/ink53.py, Dolphin 512 -> 480 squeeze; OPTIONS rows match exactly in that mapping) -- (run t52b at ink 2: "Your name?" 5 px / BACK 3 px above Dolphin t49kbd f300, same ink tool; not re-filmed) -- xd52m: a code-7 line in its own font (cache 31: "\1\7\1\241" = font 1) at scale 1, drawn once; ink = font 1's ink top in its cell (Xd51Font: title capsules)
function N:text50(s, spec, ox, oy, k, raw) -- xd52m: + raw (the cached text: its code 7's font)
  local ui = N.HINTS50 and self:ui50()
  if not (ui and ui.g and s and s ~= "") then return false end
  local F = N.FONT50
  do
    local X51 = require("src.xd.Xd51Font")
    local f7 = raw and X51.font7(raw)
    if f7 then f7 = X51.resolve(ui, f7); F = { font = f7, sx = N.FONT52.sx, sy = N.FONT52.sy, ink = N.FONT52.ink, bold = false } end
  end
  local gu = ui.g
  local w = gu:textWidth(F.font, s) * F.sx
  if w <= 0 then return false end
  local x = spec.cx and (spec.cx - w / 2) or spec.x
  local g = love.graphics
  for _, dx in ipairs(F.bold and { 0, F.bold } or { 0 }) do -- the "\1\7" lines read bold in Dolphin (strokes ~2 px): drawn twice, dx apart (RECONSTRUCTED: the game's code-7 draw is not read)
    g.push(); g.translate(ox + (x + dx) * k, oy + (spec.y - F.ink * F.sy) * k); g.scale(k * F.sx, k * F.sy)
    gu:text(F.font, s, 0, 0, { color = spec.color or { 1, 1, 1, 1 } })
    g.pop()
  end
  return true, w
end
function N:hints50(ox, oy, k, pageName)
  local ui = N.HINTS50 and self:ui50()
  if not (ui and ui.pic and ui:pic("uv_cmn_help_00")) then return false end
  local g = love.graphics
  local Mn = require("src.xd.Xd10Menu")
  for _, it in ipairs({ { "X", pageName, self.page52raw }, { "A", self:msg(N.MSG.SET), self.text[N.MSG.SET] }, { "B", self:msg(N.MSG.BACK), self.text[N.MSG.BACK] } }) do -- xd52m: + the raw texts (code 7's font)
    local h = N.HINT50[it[1]]
    g.setColor(0, 0, 0, 0.55)
    g.rectangle("fill", ox + (h[1] + h[3] / 2) * k, oy + h[2] * k, (h[6] - h[1] - h[3] / 2) * k, h[3] * k, h[3] / 2 * k)
    g.push(); g.translate(ox, oy); g.scale(k)
    pcall(Mn.glyph, ui, it[1], h[1], h[2], h[3])
    g.pop()
    self:text50(it[2], { x = h[4], y = h[5] }, ox, oy, k, it[3])
  end
  g.setColor(1, 1, 1, 1)
  return true
end

function N:draw()
  local g = love.graphics
  local ox, oy, k = self:screenRect()
  self:drawBackdrop(ox, oy, k)
  self:drawModel(ox, oy, k)
  local L = N.LAYOUT
  local function box(r, fill, line, rad)
    g.setColor(fill); g.rectangle("fill", ox + r[1] * k, oy + r[2] * k, r[3] * k, r[4] * k, (rad or 8) * k)
    if line then g.setColor(line); g.setLineWidth(2 * k); g.rectangle("line", ox + r[1] * k, oy + r[2] * k, r[3] * k, r[4] * k, (rad or 8) * k); g.setLineWidth(1) end
  end
  -- hints: X lower / A SET / B BACK
  g.setFont(self:font(16 * k))
  g.setColor(1, 1, 1, 1)
  local pageName = self:msg(N.PAGE_NAMES[self.page == 1 and 2 or 1])
  self.page52raw = self.text and self.text[N.PAGE_NAMES[self.page == 1 and 2 or 1]] -- xd53m: the X hint's raw text (its code 7's font; was never set)
  if not self:hints50(ox, oy, k, pageName) then -- xd50m: the game's glyphs + font 0 (Dolphin t49kbd)
  g.print("X " .. pageName, ox + L.hints[1] * k, oy + (L.hints[2] - 8) * k)
  g.print("A " .. self:msg(N.MSG.SET), ox + 476 * k, oy + (L.hints[2] - 8) * k)
  g.print("B " .. self:msg(N.MSG.BACK), ox + 500 * k, oy + (L.hints[2] + 16) * k)
  end -- xd50m
  -- the title bar
  box(L.titleBox, { 0.42, 0.42, 0.44, 1 }, nil, 16)
  box({ L.titleBox[1] + 18, L.titleBox[2] + 3, L.titleBox[3] - 36, L.titleBox[4] - 6 }, { 0.1, 0.1, 0.11, 1 }, nil, 13)
  g.setColor(1, 1, 1, 1)
  if not self:text50(self:msg(N.MSG.TITLE), N.TITLE50, ox, oy, k, self.text[N.MSG.TITLE]) then -- xd52m: + raw -- xd50m: font 0 (Dolphin t49kbd: "Your name?" 377 .. 499)
  g.printf(self:msg(N.MSG.TITLE), ox + L.titleBox[1] * k, oy + (L.titleBox[2] + 6) * k, L.titleBox[3] * k, "center")
  end -- xd50m
  -- the panel
  box(L.panel, { 0.42, 0.42, 0.44, 1 }, nil, 10)
  box(L.inner, { 0.1, 0.1, 0.11, 1 }, nil, 8)
  -- the name's boxes
  local sl = L.slots
  g.setFont(self:font(20 * k))
  for i = 1, N.MAX do
    local x = sl[1] + (i - 1) * sl[3]
    local filled = self.name[i] ~= nil
    g.setColor(filled and 0.72 or 0.32, filled and 0.72 or 0.32, filled and 0.74 or 0.34, 1)
    g.rectangle("fill", ox + x * k, oy + sl[2] * k, sl[4] * k, sl[5] * k, 2 * k)
    if filled then
      g.setColor(1, 1, 1, 1)
      g.printf(self.name[i], ox + x * k, oy + (sl[2] + 4) * k, sl[4] * k, "center")
      g.rectangle("fill", ox + (x + 2) * k, oy + (sl[2] + sl[5] - 3) * k, (sl[4] - 4) * k, 2 * k)
    end
  end
  -- the keys
  local gr = L.grid
  self.keyRects = {}
  g.setFont(self:font(20 * k))
  for r = 0, 5 do
    for c = 0, N.COLS - 1 do
      local ch = self:key(r, c)
      if ch then
        local x, y = gr[1] + c * gr[3], gr[2] + r * gr[4]
        local rect = { x = ox + (x - 11) * k, y = oy + (y - 13) * k, w = 22 * k, h = 26 * k, row = r, col = c }
        self.keyRects[#self.keyRects + 1] = rect
        if self.phase == "keys" and self.row == r and self.col == c then
          local pulse = 0.85 + 0.15 * math.sin(self.t * 6)
          g.setColor(0.35 * pulse, 0.05, 0.08, 1); g.rectangle("fill", rect.x, rect.y, rect.w, rect.h, 3 * k)
          g.setColor(1, 1, 1, 1); g.setLineWidth(2 * k); g.rectangle("line", rect.x, rect.y, rect.w, rect.h, 3 * k); g.setLineWidth(1)
        end
        g.setColor(1, 1, 1, 1)
        g.printf(ch, rect.x, rect.y + (rect.h - g.getFont():getHeight()) / 2, rect.w, "center")
      end
    end
  end
  -- BACK / DONE
  g.setFont(self:font(18 * k))
  for i, it in ipairs({ { "back", L.back, N.MSG.BACK, 6 }, { "done", L.done, N.MSG.DONE, 7 } }) do
    local r = it[2]
    local sel = self.phase == "keys" and self.row == it[4]
    box(r, sel and { 0.55, 0.08, 0.1, 1 } or { 0.36, 0.36, 0.38, 1 }, sel and { 1, 1, 1, 1 } or nil, r[4] / 2)
    g.setColor(1, 1, 1, 1)
    g.printf(self:msg(it[3]), ox + r[1] * k, oy + (r[2] + (r[4] - g.getFont():getHeight() / k) / 2) * k, r[3] * k, "center")
    self.keyRects[#self.keyRects + 1] = { x = ox + r[1] * k, y = oy + r[2] * k, w = r[3] * k, h = r[4] * k, row = it[4], col = 10 }
  end
  -- the question
  if self.phase == "ask" and self.ask then
    local qx, qy, qw, qh = 120, 396, 400, 56
    g.setColor(0.08, 0.08, 0.1, 0.95); g.rectangle("fill", ox + qx * k, oy + qy * k, qw * k, qh * k, 8 * k)
    g.setFont(self:font(18 * k)); g.setColor(1, 1, 1, 1)
    g.printf(self.ask.text, ox + (qx + 16) * k, oy + (qy + 16) * k, (qw - 32) * k, "left")
    local bx, by = 430, 300
    g.setColor(0.1, 0.1, 0.12, 0.95); g.rectangle("fill", ox + bx * k, oy + by * k, 90 * k, 62 * k, 8 * k)
    self.askRects = {}
    for i, lab in ipairs({ "YES", "NO" }) do
      local r = { x = ox + (bx + 8) * k, y = oy + (by + 8 + (i - 1) * 26) * k, w = 74 * k, h = 22 * k }
      self.askRects[i] = r
      if self.ask.sel == i then g.setColor(0.75, 0.1, 0.1, 1); g.circle("fill", r.x + 8 * k, r.y + r.h / 2, 6 * k) end
      g.setColor(1, 1, 1, 1); g.printf(lab, r.x, r.y + (r.h - g.getFont():getHeight()) / 2, r.w, "center")
    end
  end
  if self.fade > 0 then g.setColor(0, 0, 0, self.fade); g.rectangle("fill", 0, 0, g.getWidth(), g.getHeight()) end
  g.setColor(1, 1, 1, 1)
end

function N:quit()
  if self.pf and self.pf.texCache and self.pf.texCache.release then pcall(self.pf.texCache.release, self.pf.texCache) end
end

pcall(function() local F = require("src.xd.Xd46Font"); F.wrap(N, "draw") end) -- xd46m: the game's font (Xd46Font)
return N
