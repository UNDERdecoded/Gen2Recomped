-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE START MENU'S ENTRIES AND THE SAVE WINDOW (round 12).
--
-- Read from start.dol (docs/xd/FORMATS.md "Round 12"): the field menu 0x8005BC80 opens window
-- 0x57 when the P*DA is owned (0x8005C01C: flag 1009) and 0x58 when it is not; the picked
-- row goes through 0x8005BFCC (without the P*DA a row from 1 on is moved one on), then
-- 0 = the party (0x80015358 (1, ...)), 1 = the P*DA (0x8003A9E8), 2 = the ITEMS (0x800265F8),
-- 3 = SAVE (0x80037AF4); B / EXIT closes. So the rows are POKeMON, P*DA, ITEMS, SAVE, EXIT,
-- and POKeMON, ITEMS, SAVE, EXIT before the P*DA (the game's frame shows that one).
-- Labels: the game's own texts where the cache has them (pda_menu 15366 POKeMON, 15163 P*DA;
-- pocket_menu 15001 ITEMS, 15423 EXIT); "SAVE" is not in an imported text (RECONSTRUCTED).
-- SAVE: the game's window (the Dolphin frame, kit xd12 dolphin/shots/v1): the hero's name and
-- the play time on two plates at the top left, YES / NO at the right, the question in the
-- talk box - system_tool text 142 "Would you like to save your progress?". YES saves
-- (XdState.save); the lines after it are measured on the frames v2 / v3 when present.

local M = {}

M.TEXT = { POKEMON = { "pda_menu", 15366 }, PDA = { "pda_menu", 15163 }, ITEMS = { "pocket_menu", 15001 }, EXIT = { "pocket_menu", 15423 },
  QUESTION = { "orre_menu.system_tool", 142 }, NAME = nil }

local function plain(v) return (v:gsub("[%z\1-\31]", " "):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")) end
function M.text(f, file, id, fallback)
  f._txt12 = f._txt12 or {}
  if f._txt12[file] == nil then
    local ok, t = pcall(f.cache.loadLua, f.cache, "data/generated/xd_text/" .. file .. ".lua")
    f._txt12[file] = ok and type(t) == "table" and t or false
  end
  local v = f._txt12[file] and f._txt12[file][id]
  return type(v) == "string" and plain(v) or fallback
end

-- the rows (pure over hasPda)
function M.entries(hasPda)
  if hasPda then return { "POKEMON", "PDA", "ITEMS", "SAVE", "EXIT" } end
  return { "POKEMON", "ITEMS", "SAVE", "EXIT" }
end
-- the action of a picked row (pure): the game's index (0x8005BFCC's mapping)
function M.action(hasPda, row0)
  if hasPda or row0 < 1 then return row0 end
  return row0 + 1
end

function M.labels(f, list)
  local out = {}
  for i, e in ipairs(list) do
    local t = M.TEXT[e]
    out[i] = t and M.text(f, t[1], t[2], e) or e
  end
  return out
end

local function hasPda(f)
  local okX, X6 = pcall(require, "src.xd.Xd6Field")
  return okX and f.scripts and X6.hasPda(f.scripts) or false
end
M.hasPda = hasPda

-- the menu's keys (true = used)
-- THE PARTY'S ACTION WINDOW (the game's frame, kit xd11 dolphin/shots/m4): A on a member opens
-- SUMMARY / SWITCH / ITEM / CANCEL at the lower right (pocket_menu texts 15011, 15012, -, 15006)
-- and the prompt becomes "Do what with <name>?" (15042). SWITCH picks a second member and
-- swaps the two; ITEM is not ported (the window closes).
M.SUB = { "SUMMARY", "SWITCH", "ITEM", "CANCEL" }
function M.partyKey(bag, key)
  local u = bag.ui
  if not (u and u.kind == "party") or u.pick8 or u.use then return false end
  local A = key == "return" or key == "space" or key == "z" or key == "kpenter"
  local B = key == "escape" or key == "backspace" or key == "x"
  local up, down = key == "up" or key == "w", key == "down" or key == "s"
  local party = bag:party()
  if u.sub then
    local sub = u.sub
    if up then sub.sel = (sub.sel - 2) % #M.SUB + 1; return true end
    if down then sub.sel = sub.sel % #M.SUB + 1; return true end
    if B then u.sub = nil; return true end
    if A then
      local e = M.SUB[sub.sel]
      if e == "SUMMARY" then u.sub = nil; bag.ui = { kind = "summary", mon = u.sel, back = u }
      elseif e == "SWITCH" then u.sub = nil; u.switch = u.sel
      else u.sub = nil end
    end
    return true
  end
  if A and u.switch then
    local a, b = u.switch, u.sel
    if b <= #party and a ~= b then party[a], party[b] = party[b], party[a]; if bag.f.scripts and bag.f.scripts.state then bag.f.scripts.state.dirty = true end end
    u.switch = nil
    return true
  end
  if B and u.switch then u.switch = nil; return true end
  if A and (u.sel or 1) <= #party then u.sub = { sel = 1 }; return true end
  return false
end

function M.key(bag, key)
  if M.partyKey(bag, key) then return true end
  local u = bag.ui
  if not (u and (u.kind == "menu" or u.kind == "save12")) then return false end
  local f = bag.f
  local A = key == "return" or key == "space" or key == "z" or key == "kpenter"
  local B = key == "escape" or key == "backspace" or key == "x" or key == "m" or key == "tab"
  local up, down = key == "up" or key == "w", key == "down" or key == "s"
  if u.kind == "save12" then
    if u.done then if A or B then bag.ui = nil end; return true end
    if up or down then u.yes = not u.yes; return true end
    if B or (A and not u.yes) then bag.ui = u.back; return true end
    if A and u.yes then
      local St = require("src.xd.XdState")
      local st = f.scripts and f.scripts.state
      local ok = st and pcall(St.save, st)
      u.done = ok and "saved" or "failed"
      M.stats.saves = (M.stats.saves or 0) + 1
      return true
    end
    return true
  end
  local list = M.entries(hasPda(f))
  local n = #list
  u.sel = u.sel or 1
  if up then u.sel = (u.sel - 2) % n + 1; return true end
  if down then u.sel = u.sel % n + 1; return true end
  if B then bag:close(); return true end
  if not A then return true end
  local e = list[u.sel]
  if e == "POKEMON" then bag.ui = { kind = "party", sel = 1, back = u }
  elseif e == "PDA" then bag:close(); pcall(function() require("src.xd.Xd6Field").openPda(f.scripts, {}) end)
  elseif e == "ITEMS" then bag.ui = { kind = "bag", tab = 1, sel = 1, back = u }
  elseif e == "SAVE" then bag.ui = { kind = "save12", yes = true, back = u }
  else bag:close() end
  return true
end
M.stats = {}

-- the SAVE window: two plates (hero's name, play time), YES / NO, the question in the talk box
M.SAVE = { name = { 0, 22, 280, 48 }, time = { 0, 76, 280, 48 }, yesno = { 424, 152, 130, 82 }, box = { 30, 252, 546, 144 } } -- measured on the game's frame v1
function M.drawSave(ui, bag, L)
  local f = ui.f
  local u = bag.ui
  local g = love.graphics
  local vx, vy, vw, vh = L.view.x, L.view.y, L.view.w, L.view.h
  local s = math.min(vw / 640, vh / 480)
  local ox, oy = vx + (vw - 640 * s) / 2, vy + (vh - 480 * s) / 2
  local function R(b) return ox + b[1] * s, oy + b[2] * s, b[3] * s, b[4] * s end
  local function say(t, x, y, sc, col) ui.g:text(0, tostring(t), x, y, { scale = sc * s, color = col or { 1, 1, 1, 1 } }) end
  local m10 = require("src.xd.Xd10Menu").get(ui)
  local st = f.scripts and f.scripts.state or {}
  local St = require("src.xd.XdState")
  local function plate(b, label, value)
    local x, y, w, h = R(b)
    -- xd13: the game's dark plates: a grey rim, the right end rounded, a dark body (the frame v1)
    g.setColor(0.36, 0.36, 0.38, 0.95); g.rectangle("fill", x - h, y, w + h, h, h / 2, h / 2)
    g.setColor(0.1, 0.1, 0.1, 0.95); g.rectangle("fill", x - h, y + 4 * s, w + h - 5 * s, h - 8 * s, (h - 8 * s) / 2, (h - 8 * s) / 2)
    say(label, x + 20 * s, y + 4 * s, 0.85)
    say(value, x + w - 18 * s - ui.g:textWidth(0, value) * 1.0 * s, y + 24 * s, 1.0)
  end
  plate(M.SAVE.name, "Hero's name", St.playerName(st, f.cache) or "")
  local secs = math.floor(st.playSeconds or 0)
  plate(M.SAVE.time, "Play time", ("%d:%02d"):format(math.floor(secs / 3600), math.floor(secs / 60) % 60))
  -- the talk box with the question / the result
  local bx, by, bw, bh = R(M.SAVE.box)
  g.setColor(0.35, 0.35, 0.37, 0.95); g.rectangle("fill", bx, by, bw, bh, 8 * s, 8 * s)
  g.setColor(ui.col.body); g.rectangle("fill", bx + 6 * s, by + 6 * s, bw - 12 * s, bh - 12 * s, 6 * s, 6 * s)
  local q = u.done == "saved" and "Saved." or u.done == "failed" and M.text(f, "orre_menu.system_tool", 146, "Save failed!") or M.text(f, M.TEXT.QUESTION[1], M.TEXT.QUESTION[2], "Would you like to save your progress?") -- xd12: the game's own "saving" lines are not in an imported text (RECONSTRUCTED short lines)
  say(q, bx + 20 * s, by + 16 * s, 1.0)
  if not u.done then
    local yx, yy, yw, yh = R(M.SAVE.yesno)
    g.setColor(0.35, 0.35, 0.37, 0.95); g.rectangle("fill", yx, yy, yw, yh, 8 * s, 8 * s)
    g.setColor(ui.col.body); g.rectangle("fill", yx + 5 * s, yy + 5 * s, yw - 10 * s, yh - 10 * s, 6 * s, 6 * s)
    local rows = { "YES", "NO" }
    for i, t in ipairs(rows) do
      local ry = yy + (12 + (i - 1) * 32) * s
      local sel = (i == 1) == (u.yes == true)
      if sel then
        g.setColor(0.85, 0.85, 0.85, 1); g.setLineWidth(1.5 * s); g.rectangle("line", yx + 10 * s, ry, yw - 20 * s, 28 * s, 14 * s, 14 * s); g.setLineWidth(1)
        require("src.xd.Xd10Menu").cursor(ui, yx + 13 * s, ry + 3 * s, 22 * s)
      end
      say(t, yx + 42 * s, ry + 2 * s, 1.05)
    end
  end
  return true
end

return M
