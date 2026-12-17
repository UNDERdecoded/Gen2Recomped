-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ONE PANEL FOR THE COLOSSEUM RUN MODES' SCREENS (NEW GAME setup, the P*DA's
-- RUN RULES page, RUN OVER, notices): a title, lines of text and a list of
-- rows, drawn in the game's own art (field/GameUi + field/FieldSkin: the
-- dark window, the menu font, gold for the cursor) on the 640 x 480 frame,
-- plain love.graphics when the cache has no menu art. Input is one set of
-- actions (up/down/left/right/a/b/start) for keys, pads and touch.
--
--   P.new{ title=, lines = {..} | fn, rows = { {label=, value=fn, grey=fn, run=fn(panel, dir), help=} },
--          modal = bool, onBack = fn }

local P = {}
P.__index = P

P.KEYS = { up = "up", down = "down", left = "left", right = "right", w = "up", s = "down", a = "left", d = "right",
  ["return"] = "a", kpenter = "a", z = "a", space = "a", x = "b", backspace = "b", escape = "b", m = "start" }
P.PAD = { dpup = "up", dpdown = "down", dpleft = "left", dpright = "right", a = "a", b = "b", start = "start", back = "b",
  leftshoulder = "left", rightshoulder = "right" }

local GOLD, WHITE, GREY, SHADOW = { 1, 0.86, 0.35, 1 }, { 1, 1, 1, 1 }, { 0.55, 0.55, 0.55, 1 }, { 0, 0, 0, 0.6 }

function P.new(o)
  local self = setmetatable({ o = o, sel = 1, scroll = 0, t = 0, closed = false }, P)
  self:skipGrey(1)
  return self
end

function P:rows() return self.o.rows or {} end
function P:lines()
  local l = self.o.lines
  if type(l) == "function" then return l() or {} end
  return l or {}
end

local function grey(r) return r.grey and r.grey() end

function P:skipGrey(dir)
  local rows = self:rows()
  for _ = 1, #rows do
    local r = rows[self.sel]
    if r and not grey(r) then return end
    self.sel = (self.sel - 1 + dir) % #rows + 1
  end
end

-- one action; returns what happened ("move", "toggle", "run", "back", nil)
function P:action(a)
  local rows = self:rows()
  if a == "up" or a == "down" then
    if #rows == 0 then
      self.scroll = math.max(0, self.scroll + (a == "up" and -1 or 1))
      return "move"
    end
    local d = a == "up" and -1 or 1
    self.sel = (self.sel - 1 + d) % #rows + 1
    self:skipGrey(d)
    return "move"
  elseif a == "left" or a == "right" or a == "a" or a == "start" then
    local r = rows[self.sel]
    if #rows == 0 then
      if a == "a" or a == "start" then return self:back() end
      return nil
    end
    if (a == "left" or a == "right") and not (r and r.value) then
      self.scroll = math.max(0, self.scroll + (a == "left" and -3 or 3))
      return "move"
    end
    if not r or grey(r) or not r.run then return nil end
    r.run(self, a == "left" and -1 or 1, a)
    return r.value and "toggle" or "run"
  elseif a == "b" then
    return self:back()
  end
  return nil
end

function P:back()
  if self.o.modal then return nil end
  self.closed = true
  if self.o.onBack then self.o.onBack(self) end
  return "back"
end

function P:close() self.closed = true end

function P:key(key) local a = P.KEYS[key]; if a then return self:action(a) end end
function P:pad(b) local a = P.PAD[b]; if a then return self:action(a) end end

-- ---- drawing ------------------------------------------------------------------------------------
function P:draw(L, ui)
  self.t = self.t + (love.timer and love.timer.getDelta and love.timer.getDelta() or 0)
  local g = love.graphics
  g.push("all")
  g.origin()
  g.setColor(0, 0, 0, 0.6)
  g.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h)
  g.pop()
  local okS, Skin = pcall(require, "src.colosseum.field.FieldSkin")
  if ui and okS and ui:font(Skin.F_MENU or 1) then
    local ok, err = pcall(self.drawGame, self, L, ui, Skin)
    if ok then return end
    self.drawError = tostring(err)
  end
  self:drawPlain(L)
end

-- the layout on the 640 x 480 frame: rows bottom-aligned, as many as fit (the list scrolls with the
-- cursor), at least two text lines above them, the help line at the bottom
P.X, P.Y, P.W, P.H = 40, 16, 560, 448
function P:layout(lh, nLines)
  local rows = self:rows()
  local step = math.floor(lh * 0.82)
  local helpH = math.floor(lh * 1.3)
  local textTop = P.Y + 14 + lh + 4
  local minText = nLines > 0 and math.min(nLines, 3) or 0
  local avail = P.Y + P.H - 12 - helpH - textTop - minText * math.floor(lh * 0.8)
  local fit = math.max(1, math.floor(avail / step))
  local shown = math.min(#rows, fit)
  self.rowTop = self.rowTop or 1
  if self.sel < self.rowTop then self.rowTop = self.sel end
  if self.sel > self.rowTop + shown - 1 then self.rowTop = self.sel - shown + 1 end
  self.rowTop = math.max(1, math.min(self.rowTop, math.max(1, #rows - shown + 1)))
  local rowsY = P.Y + P.H - 12 - helpH - shown * step
  return { step = step, shown = shown, rowsY = rowsY, textTop = textTop, textBottom = rowsY - 6, helpY = P.Y + P.H - 12 - helpH }
end

function P:drawGame(L, ui, Skin)
  local F = Skin.F_MENU or 1
  ui:begin(L)
  local x, y, w, h = P.X, P.Y, P.W, P.H
  pcall(Skin.window, ui, x, y, w, h)
  local g = love.graphics
  ui:text(F, self.o.title or "RUN", x + 24, y + 14, { color = GOLD, shadow = SHADOW })
  local lh = math.max(18, ui:lineHeight(F) + 4)
  local rows = self:rows()
  local wrapped = {}
  for _, line in ipairs(self:lines()) do
    local parts = ui:wrap(F, tostring(line), (w - 48) / 0.78)
    if #parts == 0 then parts = { "" } end
    for _, p in ipairs(parts) do wrapped[#wrapped + 1] = p end
  end
  local lay = self:layout(lh, #wrapped)
  self.lay = lay
  local tstep = math.floor(lh * 0.8)
  local room = math.max(1, math.floor((lay.textBottom - lay.textTop) / tstep))
  self.scroll = math.max(0, math.min(self.scroll, math.max(0, #wrapped - room)))
  local ty = lay.textTop
  for i = self.scroll + 1, math.min(#wrapped, self.scroll + room) do
    ui:text(F, wrapped[i], x + 24, ty, { color = WHITE, shadow = SHADOW, scale = 0.78 })
    ty = ty + tstep
  end
  if #wrapped > room then ui:text(F, ("%d-%d/%d"):format(self.scroll + 1, math.min(#wrapped, self.scroll + room), #wrapped), x + w - 120, y + 16, { color = GREY, scale = 0.65, align = "right", w = 96 }) end
  local ry = lay.rowsY
  for i = self.rowTop, math.min(#rows, self.rowTop + lay.shown - 1) do
    local r = rows[i]
    local gr = grey(r)
    local col = gr and GREY or (i == self.sel and GOLD or WHITE)
    if i == self.sel then ui:text(F, ">", x + 18, ry, { color = GOLD, shadow = SHADOW, scale = 0.82 }) end
    ui:text(F, r.label, x + 38, ry, { color = col, shadow = SHADOW, scale = 0.8 })
    if r.value then
      local v = r.value()
      ui:text(F, tostring(v), x + w - 200, ry, { color = gr and GREY or (v == "ON" and GOLD or WHITE), shadow = SHADOW, scale = 0.8, align = "right", w = 170 })
    end
    ry = ry + lay.step
  end
  if self.rowTop > 1 then ui:text(F, "^", x + w - 30, lay.rowsY - 4, { color = GREY, scale = 0.7 }) end
  if self.rowTop + lay.shown - 1 < #rows then ui:text(F, "v", x + w - 30, ry - lay.step, { color = GREY, scale = 0.7 }) end
  local r = rows[self.sel]
  if r and r.help then
    local hl = ui:wrap(F, r.help, (w - 48) / 0.68)
    ui:text(F, hl[1] or "", x + 24, lay.helpY + 2, { color = GREY, scale = 0.68 })
    if hl[2] then ui:text(F, hl[2], x + 24, lay.helpY + 2 + math.floor(lh * 0.6), { color = GREY, scale = 0.68 }) end
  end
  g.setColor(1, 1, 1, 1)
  ui:finish()
end

function P:drawPlain(L)
  local g = love.graphics
  local v = L.view
  local fh = g.getFont():getHeight()
  local x, y = v.x + 30, v.y + 20
  g.setColor(0.08, 0.12, 0.14, 0.95)
  g.rectangle("fill", v.x + 16, v.y + 10, v.w - 32, v.h - 20, 8, 8)
  g.setColor(GOLD); g.print(self.o.title or "RUN", x, y); y = y + fh + 8
  g.setColor(WHITE)
  for i, line in ipairs(self:lines()) do
    if i > self.scroll and y < v.y + v.h - (#self:rows() + 3) * fh then g.printf(tostring(line), x, y, v.w - 60); y = y + fh end
  end
  y = math.max(y + 8, v.y + v.h - (#self:rows() + 2) * fh - 20)
  for i, r in ipairs(self:rows()) do
    g.setColor(grey(r) and GREY or (i == self.sel and GOLD or WHITE))
    g.print((i == self.sel and "> " or "  ") .. r.label .. (r.value and ("   " .. tostring(r.value())) or ""), x, y)
    y = y + fh
  end
  g.setColor(1, 1, 1, 1)
end

-- touch: a tap on a row picks / runs it (y in screen units over the 640 x 480 frame)
function P:touch(L, ui, sx, sy)
  local rows = self:rows()
  local lay = self.lay
  if not ui or #rows == 0 or not lay then return self:action("a") end
  local s, oy = ui.s or 1, ui.oy or 0
  local gy = (sy - oy) / s
  local k = math.floor((gy - lay.rowsY) / lay.step) + self.rowTop
  if k >= self.rowTop and k < self.rowTop + lay.shown and k <= #rows then
    if self.sel == k then return self:action("a") end
    self.sel = k
    return "move"
  end
  return nil
end

return P
