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
-- xd20 (r22 menus): the port's OPTIONS row before EXIT (XD's START has none; the Colosseum port's field menu
-- has it in the same slot): the list the menu shows and keys (entries() stays the game's own)
M.OPTIONS_ROW = true
M.DISCORD_ROW = true -- discord4
M.QUIT_ROW = true -- quit1
M.TEXT.OPTIONS = { "title.system_tool", 17487 }
function M.portEntries(hasPda)
  local l = M.entries(hasPda)
  if M.OPTIONS_ROW then table.insert(l, #l, "OPTIONS") end
  if M.DISCORD_ROW then table.insert(l, #l, "DISCORD") end -- discord4: the port's DISCORD row (src/ui/online/xd/XdDiscord.lua)
  if M.QUIT_ROW then l[#l + 1] = "QUIT" end -- quit1: the port's QUIT row UNDER EXIT (back to the launcher; colosseum/field/QuitToLauncher1)
  return l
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
    local ok20, l20 = pcall(function() local X20 = require("src.xd.Xd20Menu"); return X20.label(f, X20.EL.START_TEXT[e]) end) -- xd20: the window's own labels (start.dol 17047 POKeMON, 17049 P*DA, 17048 ITEMS, 17229 SAVE, 17051 EXIT)
    if ok20 and l20 then out[i] = l20 end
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
      elseif e == "ITEM" then u.sub = nil; u.item20 = { sel = 1 } -- xd20: GIVE / TAKE / CANCEL (window 0x5D, Xd20Menu)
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
  if u and u.kind == "options22" then if u.scr then u.scr:keypressed(key) end; return true end -- xd20 (r22 menus): the OPTIONS screen (Xd22Options)
  if not (u and (u.kind == "menu" or u.kind == "save12")) then return false end
  local f = bag.f
  local A = key == "return" or key == "space" or key == "z" or key == "kpenter"
  local B = key == "escape" or key == "backspace" or key == "x" or key == "m" or key == "tab"
  local up, down = key == "up" or key == "w", key == "down" or key == "s"
  if u.kind == "save12" then
    if u.saving20 then return true end -- xd20: "Saving..." stays until the write (drawSave)
    if u.done then if A or B then bag.ui = (u.back and u.back.kind == "pc20") and u.back or nil end; return true end
    if up or down then u.yes = not u.yes; return true end
    if B or (A and not u.yes) then bag.ui = u.back; return true end
    if A and u.yes then
      u.saving20 = love and love.timer and love.timer.getTime() or 0 -- xd20: start.dol's flow: 144 "Saving to the Memory Card..." then 145 / 151 (Xd20Menu.SAVE_TEXT)
      return true
    end
    return true
  end
  local list = M.portEntries(hasPda(f)) -- xd20 (r22 menus): + OPTIONS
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
  elseif e == "OPTIONS" then M.openOptions(bag, u) -- xd20 (r22 menus)
  elseif e == "DISCORD" then pcall(function() require("src.ui.online.xd.XdDiscord").open(bag, u) end) -- discord4
  elseif e == "QUIT" then require("src.colosseum.field.QuitToLauncher1").ask(bag) -- quit1: confirm (on NO), then back to the launcher
  else bag:close() end
  return true
end
M.stats = {}

-- xd20 (r22 menus): START > OPTIONS: the OPTIONS screen (Xd22Options) over the field; closing it comes back
-- to the START menu (the decide sound is the menu's own: Xd20Menu's set 1)
function M.openOptions(bag, back)
  local ok, scr = pcall(function()
    return require("src.xd.Xd22Options").new({ field = bag.f, onClose = function()
      if bag.ui and bag.ui.kind == "options22" then bag.ui = back end
    end })
  end)
  if not ok or not scr then M.stats.optionsError = tostring(scr); return false end
  bag.ui = { kind = "options22", scr = scr, back = back }
  M.stats.options = (M.stats.options or 0) + 1
  return true
end

-- the SAVE window: two plates (hero's name, play time), YES / NO, the question in the talk box
M.SAVE = { name = { 0, 22, 280, 48 }, time = { 0, 76, 280, 48 }, yesno = { 424, 152, 130, 82 }, box = { 27, 291, 585, 147 } } -- measured on the game's frame v1 (xd20: the box re-measured: Dolphin's 960 x 720 holds the 640 x 480 frame at x 30 + 1.40625 x, y 1.5 y)
-- xd20: window 0x64 (0x80037CAC opens it): plates (part 0x11D) x 0 w 306 h 57 at y 57 / 117 / 177 / 237;
-- labels x 26 at y 64 + 60k (start.dol 15338 Hero's name, 15340 Play time, 15342 SHADOW POKeMON,
-- 15344 Purified POKeMON), values right in x 148 .. 281 at y 90 + 60k; the last two plates only past
-- a story value (0x80037B4C: value 964 >= a milestone, not read - RECONSTRUCTED: once a POKeMON was snagged)
M.SAVE20 = { plate = { 0, 57, 306, 57 }, pitch = 60, label = { 26, 64 }, value = { 148, 90, 133 }, texts = { 15338, 15340, 15342, 15344 } }
-- xd20 (r21 menus): 0x80037B4C, the callback of window 0x64's 3rd / 4th plates and their texts: shown when
-- story value 964 >= the milestone table's row 10 story value ([r13 - 0x74E4] = common_rel slot 0x804E893C,
-- 0x20-byte rows, +0x148 = row 10 +0x08; Xd8Import's xd_r8.milestones). nil = no table (the round-20 rule).
M.SAVE_MILESTONE_ROW = 10
M.SAVE_WIN, M.SAVE_PLATE_CB = 0x64, 0x80037B4C
function M.plates34(f, st)
  local okD, d = pcall(f.cache.loadLua, f.cache, "data/generated/xd_r8.lua")
  local m = okD and type(d) == "table" and d.milestones and d.milestones[M.SAVE_MILESTONE_ROW]
  if not (m and m.story) then return nil end
  return ((st and st.vals and st.vals[964]) or 0) >= m.story
end
M.SAVE_BACKDROP = true -- xd20 (r24 menus)
M.FIELD46 = true -- xd46m
function M.drawSave(ui, bag, L)
  local f = ui.f
  local u = bag.ui
  local g = love.graphics
  local vx, vy, vw, vh = L.view.x, L.view.y, L.view.w, L.view.h
  local s = math.min(vw / 640, vh / 480)
  local ox, oy = vx + (vw - 640 * s) / 2, vy + (vh - 480 * s) / 2
  local function R(b) return ox + b[1] * s, oy + b[2] * s, b[3] * s, b[4] * s end
  local function say(t, x, y, sc, col) ui.g:text(0, tostring(t), x, y, { scale = sc * s, color = col or { 1, 1, 1, 1 } }) end
  local X20 = require("src.xd.Xd20Menu")
  local st = f.scripts and f.scripts.state or {}
  local St = require("src.xd.XdState")
  -- xd20: the write after "Saving..." has shown
  if u.saving20 and love.timer.getTime() - u.saving20 >= X20.SAVE_SECONDS then
    local ok = f.scripts and f.scripts.state and pcall(require("src.xd.Xd22Settings").explicitSave, f.scripts.state) -- xd20 (r22 menus): a SAVE writes even with AUTOSAVE OFF
    u.saving20 = nil
    u.done = ok and "saved" or "failed"
    M.stats.saves = (M.stats.saves or 0) + 1
  end
  local P = M.SAVE20
  local secs = math.floor(st.playSeconds or 0)
  local snags, purified = 0, 0
  for _, r in pairs(st.snags or {}) do if type(r) == "table" and r.snagged then snags = snags + 1; if r.purified then purified = purified + 1 end end end
  local values = { St.playerName(st, f.cache) or "", ("%d:%02d"):format(math.floor(secs / 3600), math.floor(secs / 60) % 60), tostring(snags), tostring(purified) }
  local n = snags > 0 and 4 or 2
  do local okM, m4 = pcall(M.plates34, f, st); if okM and m4 ~= nil then n = m4 and 4 or 2 end end -- xd20 (r21 menus): the milestone READ (0x80037B4C)
  local drawn21 = false
  do -- xd20 (r21 menus): window 0x64 from its own data: the plates (part 0x11D of uv_savedata_00), the labels / values at
    -- their elements, the 3rd / 4th rows behind 0x80037B4C, the slide-in 0x17F (from x -320 in 15 frames) READ from the save code
    local okW, r = pcall(function()
      local W = require("src.xd.Xd21Win")
      local doc = W.doc(f.cache)
      if not doc then return false end
      if not (u.win21s and u.win21s.id == M.SAVE_WIN) then u.win21s = W.open(doc, M.SAVE_WIN) end
      local inst = u.win21s
      if not inst then return false end
      W.clock(inst, love.timer.getTime())
      local VAL = { [15339] = 1, [15341] = 2, [15343] = 3, [15345] = 4 }
      return W.draw(f, inst, ox, oy, s, { backdrops = M.SAVE_BACKDROP and not (M.FIELD46 and u.back and u.back.kind == "menu"), -- xd46m: from START the field shows behind (Dolphin s46 f405), -- xd20 (r24 menus): the window's backdrop part 0x3F2 (kind 3: the set uv_hanyou_bg_00, Xd24Msg)
        show = function(el) return el.e.cb ~= M.SAVE_PLATE_CB or n >= 4 end,
        text = function(el, x, y, w, h, a)
          local k = VAL[el.e.text]
          if k then
            local v = values[k] or ""
            say(v, ox + (x + w) * s - ui.g:textWidth(0, v) * 0.9 * s, oy + (y - 6) * s, 0.9, { 1, 1, 1, a })
          else say(X20.label(f, el.e.text, "") or "", ox + x * s, oy + y * s, 0.85, { 1, 1, 1, a }) end
        end })
    end)
    drawn21 = okW and r
  end
  for k = 1, drawn21 and 0 or n do
    local x, y, w, h = R({ P.plate[1], P.plate[2] + (k - 1) * P.pitch, P.plate[3], P.plate[4] })
    -- the game's dark plates: a grey rim, the right end rounded, a dark body (the frame v1)
    g.setColor(0.36, 0.36, 0.38, 0.95); g.rectangle("fill", x - h, y, w + h, h - 3 * s, h / 2, h / 2)
    g.setColor(0.1, 0.1, 0.1, 0.95); g.rectangle("fill", x - h, y + 4 * s, w + h - 5 * s, h - 11 * s, (h - 8 * s) / 2, (h - 8 * s) / 2)
    say(X20.label(f, P.texts[k], ({ "Hero's name", "Play time", "SHADOW POKeMON", "Purified POKeMON" })[k]), ox + P.label[1] * s, oy + (P.label[2] + (k - 1) * P.pitch) * s, 0.85)
    local v = values[k]
    say(v, ox + (P.value[1] + P.value[3]) * s - ui.g:textWidth(0, v) * 0.9 * s, oy + (P.value[2] + (k - 1) * P.pitch - 6) * s, 0.9)
  end
  -- the talk box with the question / the lines
  local bx, by, bw, bh = R(M.SAVE.box)
  g.setColor(0.35, 0.35, 0.37, 0.95); g.rectangle("fill", bx, by, bw, bh, 8 * s, 8 * s)
  g.setColor(ui.col.body); g.rectangle("fill", bx + 6 * s, by + 6 * s, bw - 12 * s, bh - 12 * s, 6 * s, 6 * s)
  local T = X20.SAVE_TEXT
  local id = u.saving20 and T.saving or u.done == "saved" and T.saved or u.done == "failed" and T.failed or T.question
  local raw = X20.sys(f, id)
  local lines = raw and (X20.fmt(raw)[1] or {}) or { M.text(f, M.TEXT.QUESTION[1], M.TEXT.QUESTION[2], "Would you like to save your progress?") }
  for i, l in ipairs(lines) do say(l, bx + 20 * s, by + (16 + (i - 1) * 26) * s, 1.0) end
  if not u.done and not u.saving20 then
    X20.yesNo(ui, f, u.yes, ox, oy, s, u) -- xd20 (r21 menus): + u (window 0x35 from its own data); xd20: window 0x35 at (0x1C2, 0xC0) (Xd20Menu.EL.YESNO)
  end
  return true
end

return M
