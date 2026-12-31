-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- THE LAUNCHER ON A PHONE HELD UPRIGHT (user request: "revamp vertical phone mode for better visibility and ui layout").
--
--   * the size of everything follows the WIDTH (it followed the height, so an upright phone got a tall window's big text
--     on a narrow page: cut-off titles, buttons wrapping, one word a line in the mod list);
--   * the icon strip down the left is a labelled bar along the bottom, within the thumb's reach, and the page gets the
--     whole width. Five places: News, Games, Awards, Online and More; More opens a sheet with the rest and Quit.
--   * RomImporter / LauncherSidebar ask M.on(ui) where a page lays itself out differently (one column, stacked).
--
-- A window that is taller than wide by a clear margin; the classic tab-bar layout is not touched.

local Strings = require("src.core.Strings")

local M = { WIDE = 400 } -- the page's width in interface units on an upright phone

function M.want(ui, w, h) return ui.sidebarMode and w < h * 0.8 or false end
function M.scale(w, h) return math.max(0.7, math.min(1.6, math.min(h / 700, w / M.WIDE))) end
function M.on(ui) return ui._upright == true end

M.BAR = { "news", "games", "achievements", "hub", "more" }
local SHORT = { achievements = "Awards", hub = "Online", more = "More" }

local function sections() return require("src.import.LauncherSidebar").SECTIONS end
local function inBar(id) for _, b in ipairs(M.BAR) do if b == id then return true end end return false end

-- the sheet's rows: every section that has no place in the bar, then Quit
function M.rows()
  local out = {}
  for _, sec in ipairs(sections()) do if not inBar(sec.id) then out[#out + 1] = { id = sec.id, label = Strings(sec.label) } end end
  local okQ, Q = pcall(require, "src.import.LauncherQuit1")
  if okQ and Q.allowed and Q.allowed() then out[#out + 1] = { id = "quit", label = Strings("Quit") } end
  return out
end

local function moreIcon(cx, cy, r)
  for i = -1, 1 do love.graphics.circle("fill", cx + i * r * 0.75, cy, r * 0.2) end
end

function M.barHeight(s) return math.floor(60 * s) end

function M.drawBar(ui, x, y, w, h, s, P, col)
  local g = love.graphics
  local SB = require("src.import.LauncherSidebar")
  ui._sb = { nav = {} }
  ui._sbRail = { x = x, y = y, w = w, h = h, compact = true, navBottom = y + h }
  ui._sbQuit = nil
  col(P.bgTop or P.bgBot, 1); g.rectangle("fill", x, y, w, love.graphics.getHeight() - y) -- (down to the glass, under a home bar too)
  col(P.cardBorder, 0.45); g.rectangle("fill", x, y, w, math.max(1, s))
  local cw = w / #M.BAR
  local f = ui.warningFont
  for i, id in ipairs(M.BAR) do
    local r = { x = x + (i - 1) * cw, y = y, width = cw, height = h, pinned = true, id = id }
    local on = ui._sbMore and id == "more" or not ui._sbMore and (ui.section == id or id == "more" and not inBar(ui.section))
    if on then
      local pw = math.min(cw - 10 * s, 58 * s)
      col(P.link, 0.24); g.rectangle("fill", r.x + (cw - pw) / 2, y + 6 * s, pw, 30 * s, 15 * s, 15 * s)
    elseif ui:_hover(r) then col(P.white, 0.06); g.rectangle("fill", r.x, y, cw, h) end
    col(on and P.ink or P.warning, on and 1 or 0.9)
    local cx, cy = r.x + cw / 2, y + 21 * s
    if id == "more" then moreIcon(cx, cy, 10 * s) else SB.icon(id, cx, cy, 10 * s, s) end
    local label = SHORT[id]
    if not label then for _, sec in ipairs(sections()) do if sec.id == id then label = sec.label end end end
    g.setFont(f)
    g.printf(Strings(label or id), r.x, y + h - f:getHeight() - 5 * s, cw, "center")
    ui._sb.nav[#ui._sb.nav + 1] = r
  end
end

-- ---- the More sheet ------------------------------------------------------------------------------------------------
function M.open(ui) ui._sbMore = { sel = 1 } end
function M.close(ui) ui._sbMore = nil end
function M.pick(ui, i)
  local row = M.rows()[i]
  M.close(ui)
  if not row then return end
  if row.id == "quit" then return ui:_q1Open() end
  ui:_sbGo(row.id)
end

local function inside(r, x, y) return r and x >= r.x and y >= r.y and x < r.x + r.width and y < r.y + r.height end
function M.mousepressed(ui, x, y, button)
  local m = ui._sbMore
  if not m then return false end
  if button == 1 then
    for i, r in ipairs(m.rects or {}) do if inside(r, x, y) then M.pick(ui, i); return true end end
    M.close(ui)
    for _, r in ipairs(ui._sb and ui._sb.nav or {}) do if r.id ~= "more" and inside(r, x, y) then ui:_sbGo(r.id) end end
  end
  return true
end
function M.keypressed(ui, key)
  local m = ui._sbMore
  if not m then return false end
  local n = #M.rows()
  if key == "up" then m.sel = (m.sel - 2) % n + 1 elseif key == "down" or key == "tab" then m.sel = m.sel % n + 1
  elseif key == "return" or key == "kpenter" or key == "space" then M.pick(ui, m.sel)
  elseif key == "escape" or key == "backspace" then M.close(ui) end
  return true
end
function M.gamepadpressed(ui, button)
  local m = ui._sbMore
  if not m then return false end
  local action = require("src.core.GamepadMap").mapGamepadButton(button)
  if button == "dpup" then M.keypressed(ui, "up") elseif button == "dpdown" then M.keypressed(ui, "down")
  elseif action == "a" then M.pick(ui, m.sel) elseif action == "b" or button == "back" then M.close(ui) end
  return true
end

function M.draw(ui)
  local m, rail = ui._sbMore, ui._sbRail
  if not m then return end
  if not (M.on(ui) and rail) then M.close(ui); return end -- turned sideways meanwhile
  local g, s = love.graphics, ui._s or 1
  local SB = require("src.import.LauncherSidebar")
  local rows = M.rows()
  local rowH, pad = 54 * s, 10 * s
  local h = #rows * rowH + pad * 2
  local x, y = rail.x + 8 * s, rail.y - h - 8 * s
  local w = rail.w - 16 * s
  g.setColor(0, 0, 0, 0.55); g.rectangle("fill", 0, 0, g.getWidth(), rail.y)
  g.setColor(0.08, 0.11, 0.24, 1); g.rectangle("fill", x, y, w, h, 16 * s, 16 * s)
  g.setColor(0.55, 0.7, 1, 0.5); g.setLineWidth(math.max(1, s)); g.rectangle("line", x, y, w, h, 16 * s, 16 * s); g.setLineWidth(1)
  m.rects = {}
  for i = 1, #rows do m.rects[i] = { x = x + 6 * s, y = y + pad + (i - 1) * rowH, width = w - 12 * s, height = rowH } end
  require("src.import.PopupPointer").follow(ui, m)
  for i, row in ipairs(rows) do
    local r = m.rects[i]
    local here = ui.section == row.id
    if (i == m.sel and (ui._hoverEnabled or m.keys)) or here then g.setColor(0.55, 0.7, 1, here and 0.22 or 0.13); g.rectangle("fill", r.x, r.y + 2 * s, r.width, r.height - 4 * s, 10 * s, 10 * s) end
    g.setColor(1, 1, 1, 0.95)
    local cx, cy = r.x + 26 * s, r.y + rowH / 2
    if row.id == "quit" then require("src.import.LauncherQuit1").powerIcon(cx, cy, 10 * s, s) else SB.icon(row.id, cx, cy, 10 * s, s) end
    g.setFont(ui.stateFont); g.print(row.label, r.x + 52 * s, r.y + (rowH - ui.stateFont:getHeight()) / 2)
  end
  g.setColor(1, 1, 1, 1)
end

return M
