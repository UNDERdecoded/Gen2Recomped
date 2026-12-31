-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ACHIEVEMENTS: "Reset?" in the launcher (achsave1). One save, one game (all its saves) or every game. It opens on
-- CANCEL and takes mouse, touch, keys and pad while it is up (one line each in RomImporter, beside LauncherHidden's).

local Strings = require("src.core.Strings")
local M = {}

-- what = { games = { ids }, key = one save's record or nil, title, text }
function M.open(ui, what) what.sel, what.guard = 2, true; ui._achReset = what end
function M.close(ui) ui._achReset = nil end

function M.pick(ui, i)
  local m = ui._achReset
  if not m then return end
  if i == 1 then
    local A, all = require("src.achievements.Achievements"), true
    for _, g in ipairs(m.games) do if not A.reset(g, m.key) then all = false end end
    require("src.achievements.LauncherPage").forget()
    ui.pageScroll = 0
    if not all then m.text, m.games, m.sel, m.failed = Strings("It could not be written. Nothing else was changed."), {}, 2, true; return end
  end
  M.close(ui)
end

local function inside(r, x, y) return r and x >= r.x and y >= r.y and x < r.x + r.width and y < r.y + r.height end
function M.mousepressed(ui, x, y, button)
  local m = ui._achReset
  if not m then return false end
  if button == 1 then
    for i, r in ipairs(m.rects or {}) do if inside(r, x, y) then M.pick(ui, i); return true end end
    if m.panel and not inside(m.panel, x, y) then M.close(ui) end
  end
  return true
end
function M.keypressed(ui, key)
  local m = ui._achReset
  if not m then return false end
  if key == "up" or key == "down" or key == "left" or key == "right" or key == "tab" then m.sel = 3 - m.sel
  elseif key == "return" or key == "kpenter" or key == "space" then M.pick(ui, m.sel)
  elseif key == "escape" or key == "backspace" then M.close(ui) end
  return true
end
function M.gamepadpressed(ui, button)
  local m = ui._achReset
  if not m then return false end
  local action = require("src.core.GamepadMap").mapGamepadButton(button)
  if button:find("^dp") then m.sel = 3 - m.sel
  elseif action == "a" then M.pick(ui, m.sel)
  elseif action == "b" or button == "back" then M.close(ui) end
  return true
end

function M.draw(ui)
  local m = ui._achReset
  if not m then return end
  local g = love.graphics
  local W, H = g.getDimensions()
  local s = ui._s or 1
  local titleF, bodyF, btnF = ui.gameNameFont or g.getFont(), ui.detailFont or g.getFont(), ui.saveBtnFont or g.getFont()
  local pw = math.min(W - 24, 460 * s)
  local _, tl = titleF:getWrap(m.title, pw - 40 * s)
  local _, bl = bodyF:getWrap(m.text, pw - 40 * s)
  local bh = 48 * s
  local ph = 20 * s + #tl * titleF:getHeight() + 8 * s + #bl * bodyF:getHeight() + 18 * s + bh + 20 * s
  local px, py = (W - pw) / 2, (H - ph) / 2
  m.panel = { x = px, y = py, width = pw, height = ph }
  g.setColor(0, 0, 0, 0.6); g.rectangle("fill", 0, 0, W, H)
  g.setColor(0.06, 0.09, 0.2, 0.98); g.rectangle("fill", px, py, pw, ph, 14 * s, 14 * s)
  g.setColor(0.95, 0.45, 0.4, 1); g.setLineWidth(2); g.rectangle("line", px, py, pw, ph, 14 * s, 14 * s); g.setLineWidth(1)
  g.setFont(titleF); g.setColor(1, 1, 1, 1); g.printf(m.title, px + 20 * s, py + 20 * s, pw - 40 * s, "left")
  g.setFont(bodyF); g.setColor(0.82, 0.86, 1, 1)
  g.printf(m.text, px + 20 * s, py + 28 * s + #tl * titleF:getHeight(), pw - 40 * s, "left")
  local by, bw = py + ph - 20 * s - bh, (pw - 52 * s) / 2
  m.rects = { { x = px + 20 * s, y = by, width = bw, height = bh }, { x = px + 32 * s + bw, y = by, width = bw, height = bh } }
  require("src.import.PopupPointer").follow(ui, m)
  for i, r in ipairs(m.rects) do
    local sel = i == m.sel
    if i == 1 then g.setColor(0.75, 0.2, 0.2, sel and 1 or 0.55) else g.setColor(0.35, 0.45, 0.75, sel and 1 or 0.45) end
    g.rectangle("fill", r.x, r.y, r.width, r.height, 10 * s, 10 * s)
    if sel then g.setColor(1, 1, 1, 0.95); g.setLineWidth(2 * s); g.rectangle("line", r.x, r.y, r.width, r.height, 10 * s, 10 * s); g.setLineWidth(1) end
    g.setFont(btnF); g.setColor(1, 1, 1, 1)
    g.printf(i == 1 and (m.failed and Strings("OK") or Strings("RESET")) or Strings("CANCEL"), r.x, r.y + (r.height - btnF:getHeight()) / 2, r.width, "center")
  end
  g.setColor(1, 1, 1, 1)
end

return M
