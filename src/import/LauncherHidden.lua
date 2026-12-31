-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- HIDDEN GAMES (user request): a game's page has a HIDE button; the Games pages have HIDDEN GAMES (n) while any game is
-- hidden, which opens a list to bring them back (one by one, or all).
--
-- Only the launcher's lists change (options.launcherHidden = { [id] = true }): the imported game, its saves, its favourite
-- star and cloud sync all stay as they are. Left out: the console / type / game lists and their counts, FAVORITES,
-- RECENT, CONTINUE and the tools' game list. The classic tab-bar layout shows every game (it has no way to unhide).
--
-- The pop-up takes mouse, touch (a drag scrolls it), keys and pad while it is open (the hooks are one line each in
-- RomImporter, beside GcSaveUI's).

local Strings = require("src.core.Strings")

local M = {}
M.TOAST_T = 5

function M.is(opts, id)
  return type(opts and opts.launcherHidden) == "table" and opts.launcherHidden[id] == true
end

function M.set(opts, id, on)
  opts.launcherHidden = type(opts.launcherHidden) == "table" and opts.launcherHidden or {}
  opts.launcherHidden[id] = on and true or nil
end

-- the ids of `list` that are not hidden
function M.visible(opts, list)
  local out = {}
  for _, id in ipairs(list) do if not M.is(opts, id) then out[#out + 1] = id end end
  return out
end

-- the hidden games, in the launcher's own order
function M.list(opts)
  local out = {}
  for _, id in ipairs(require("src.import.LauncherSidebar").allGames()) do if M.is(opts, id) then out[#out + 1] = id end end
  return out
end

local function save(ui, id, on)
  ui._settingsCache = nil -- fresh: another panel may have written the options since (as RI.play)
  local opts = ui:_settings()
  if id == "all" then opts.launcherHidden = {} else M.set(opts, id, on) end
  pcall(require("src.core.SaveData").saveOptions, opts)
  ui._settingsCache = nil
end

-- HIDE on a game's page: back to the nearest list that still has something in it
function M.hide(ui, id)
  save(ui, id, true)
  local SB = require("src.import.LauncherSidebar")
  local opts = ui:_settings()
  ui.pageScroll = 0
  if #M.visible(opts, SB.gamesFor(ui.browseConsole, ui.browseSeries)) > 0 then ui.gamesView = "list"
  elseif #M.visible(opts, SB.gamesFor(ui.browseConsole)) > 0 then ui.gamesView = "series"
  else ui.gamesView = "consoles" end
  ui._hidToast = { t = M.TOAST_T, text = Strings("%s is hidden. HIDDEN GAMES brings it back.", SB.nameOf(id)) }
end

function M.unhide(ui, id)
  save(ui, id, false)
  local m = ui._hidGames
  if m and #M.list(ui:_settings()) == 0 then M.close(ui) end
end

function M.open(ui) ui._hidGames = { sel = 1, scroll = 0 }; ui._hidToast = nil end
function M.close(ui) ui._hidGames = nil end

-- the rows: every hidden game, then UNHIDE ALL (two or more) and CLOSE
function M.rows(ui)
  local SB = require("src.import.LauncherSidebar")
  local out, names = {}, {}
  for _, c in ipairs(SB.CONSOLES) do names[c.id] = c.name end
  local list = M.list(ui:_settings())
  for _, id in ipairs(list) do
    local e = SB.extra(id)
    out[#out + 1] = { id = id, label = SB.nameOf(id), detail = Strings(names[e and e.console or SB.consoleOf(id)] or ""), action = Strings("UNHIDE") }
  end
  if #list > 1 then out[#out + 1] = { all = true, label = Strings("UNHIDE ALL") } end
  out[#out + 1] = { close = true, label = Strings("CLOSE") }
  return out
end

function M.choose(ui, row)
  if not row then return end
  if row.close then return M.close(ui) end
  if row.all then return M.unhide(ui, "all") end
  M.unhide(ui, row.id)
  local m = ui._hidGames
  if m then m.sel = math.min(m.sel, #M.rows(ui)) end
end

function M.move(ui, d)
  local m = ui._hidGames
  m.sel = (m.sel - 1 + d) % #M.rows(ui) + 1
  m.follow = true
end

-- ---- input (true = taken) ----------------------------------------------------------------------------------------
local function inside(r, x, y) return r and x >= r.x and y >= r.y and x < r.x + r.width and y < r.y + r.height end

function M.mousepressed(ui, x, y, button)
  local m = ui._hidGames
  if not m then return false end
  if button ~= 1 then return true end
  if inside(m.view, x, y) then
    local rows = M.rows(ui)
    for i, r in ipairs(m.rects or {}) do if inside(r, x, y) then m.sel = i; M.choose(ui, rows[i]); return true end end
  elseif m.panel and not inside(m.panel, x, y) then M.close(ui) end
  return true
end

function M.keypressed(ui, key)
  local m = ui._hidGames
  if not m then return false end
  if key == "up" or key == "w" then M.move(ui, -1)
  elseif key == "down" or key == "s" or key == "tab" then M.move(ui, 1)
  elseif key == "return" or key == "kpenter" or key == "space" or key == "z" then M.choose(ui, M.rows(ui)[m.sel])
  elseif key == "escape" or key == "backspace" or key == "x" then M.close(ui) end
  return true
end

function M.gamepadpressed(ui, button)
  local m = ui._hidGames
  if not m then return false end
  local action = require("src.core.GamepadMap").mapGamepadButton(button)
  if button == "dpup" then M.move(ui, -1)
  elseif button == "dpdown" then M.move(ui, 1)
  elseif action == "a" then M.choose(ui, M.rows(ui)[m.sel])
  elseif action == "b" or button == "back" then M.close(ui) end
  return true
end

function M.wheelmoved(ui, dy)
  local m = ui._hidGames
  if not m then return false end
  m.scroll = math.max(0, math.min(m.max or 0, m.scroll - dy * 48 * (ui._s or 1)))
  return true
end

function M.update(ui, dt)
  local t = ui._hidToast
  if t then t.t = t.t - dt; if t.t <= 0 then ui._hidToast = nil end end
end

-- ---- drawing -----------------------------------------------------------------------------------------------------
local function fit(font, text, w)
  if font:getWidth(text) <= w then return text end
  local utf8 = require("utf8")
  while #text > 0 and font:getWidth(text .. "...") > w do text = text:sub(1, (utf8.offset(text, -1) or #text) - 1) end
  return text .. "..."
end

function M.draw(ui)
  local g = love.graphics
  local W, H = g.getDimensions()
  local s = ui._s or 1
  local toast = ui._hidToast
  if toast then
    local f = ui.hintFont or g.getFont()
    local tw = math.min(W - 32, f:getWidth(toast.text) + 36 * s)
    local _, lines = f:getWrap(toast.text, tw - 24 * s)
    local th = #lines * f:getHeight() + 22 * s
    local a = math.min(1, toast.t)
    g.setColor(0.06, 0.09, 0.2, 0.95 * a); g.rectangle("fill", (W - tw) / 2, H - th - 24 * s, tw, th, 10 * s, 10 * s)
    g.setFont(f); g.setColor(1, 1, 1, a)
    g.printf(toast.text, (W - tw) / 2 + 12 * s, H - th - 13 * s, tw - 24 * s, "center")
  end
  local m = ui._hidGames
  if not m then g.setColor(1, 1, 1, 1); return end
  g.setColor(0, 0, 0, 0.6); g.rectangle("fill", 0, 0, W, H)
  local rows = M.rows(ui)
  local titleF, rowF, hintF = ui.gameNameFont or g.getFont(), ui.saveBtnFont or g.getFont(), ui.hintFont or g.getFont()
  local rowH, gap = math.floor(rowF:getHeight() + hintF:getHeight() + 20 * s), 8 * s
  local topY = H > 600 * s and 78 * s or 12 -- (clear of the Discord button on a tall window)
  local pw = math.min(W - 24, math.floor(600 * s))
  local sub = Strings("Pick a game to show it in the launcher again. Its saves were never touched.")
  local _, subLines = hintF:getWrap(sub, pw - 32 * s)
  local head = 14 * s + titleF:getHeight() + 6 * s + #subLines * hintF:getHeight() + 12 * s
  local listH = #rows * (rowH + gap) - gap
  local ph = math.ceil(math.min(H - 12 - topY, head + listH + 16 * s))
  local px, py = math.floor((W - pw) / 2), math.floor(math.max(topY, (H - ph) / 2))
  m.panel = { x = px, y = py, width = pw, height = ph }
  g.setColor(0.06, 0.09, 0.2, 0.98); g.rectangle("fill", px, py, pw, ph, 14 * s, 14 * s)
  g.setColor(0.55, 0.7, 1, 1); g.setLineWidth(2); g.rectangle("line", px, py, pw, ph, 14 * s, 14 * s); g.setLineWidth(1)
  g.setFont(titleF); g.setColor(1, 1, 1, 1)
  g.printf(Strings("HIDDEN GAMES"), px, py + 14 * s, pw, "center")
  g.setFont(hintF); g.setColor(0.8, 0.85, 1, 1)
  g.printf(sub, px + 16 * s, py + 14 * s + titleF:getHeight() + 6 * s, pw - 32 * s, "center")
  local view = { x = px + 16 * s, y = py + head, width = pw - 32 * s, height = ph - head - 16 * s }
  m.view, m.max = view, listH - view.height > 1 and listH - view.height or 0
  if m.follow then
    m.follow = nil
    local top = (m.sel - 1) * (rowH + gap)
    m.scroll = math.max(top + rowH - view.height, math.min(top, m.scroll))
  end
  m.scroll = math.max(0, math.min(m.max, m.scroll))
  local osx, osy, osw, osh = g.getScissor()
  g.setScissor(view.x, view.y, view.width, math.max(0, view.height))
  m.rects = {}
  local barW = m.max > 0 and 10 * s or 0
  for i = 1, #rows do m.rects[i] = { x = view.x, y = view.y + (i - 1) * (rowH + gap) - m.scroll, width = view.width - barW, height = rowH } end
  require("src.import.PopupPointer").follow(ui, m) -- ptr1
  for i, r in ipairs(rows) do
    local c = m.rects[i]
    local sel = i == m.sel
    g.setColor(sel and 0.55 or 0.18, sel and 0.7 or 0.22, sel and 1 or 0.36, sel and 1 or 0.9)
    g.rectangle("fill", c.x, c.y, c.width, c.height, 10 * s, 10 * s)
    local ink = sel and { 0.04, 0.06, 0.15, 1 } or { 1, 1, 1, 1 }
    g.setColor(ink); g.setFont(rowF)
    if r.id then
      local aw = hintF:getWidth(r.action) + 24 * s
      g.print(fit(rowF, r.label, c.width - aw - 36 * s), c.x + 14 * s, c.y + 7 * s)
      g.setFont(hintF)
      g.print(r.detail, c.x + 14 * s, c.y + 9 * s + rowF:getHeight())
      local ah = hintF:getHeight() + 12 * s
      g.rectangle("line", c.x + c.width - aw - 12 * s, c.y + (rowH - ah) / 2, aw, ah, 6 * s, 6 * s)
      g.printf(r.action, c.x + c.width - aw - 12 * s, c.y + (rowH - hintF:getHeight()) / 2, aw, "center")
    else
      g.printf(r.label, c.x, c.y + (rowH - rowF:getHeight()) / 2, c.width, "center")
    end
  end
  if m.max > 0 then
    local bh = view.height * view.height / listH
    g.setColor(0.55, 0.7, 1, 0.8)
    g.rectangle("fill", view.x + view.width - 5 * s, view.y + (view.height - bh) * m.scroll / m.max, 5 * s, bh, 2 * s, 2 * s)
  end
  if osx then g.setScissor(osx, osy, osw, osh) else g.setScissor() end
  g.setColor(1, 1, 1, 1)
end

return M
