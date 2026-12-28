-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- QUIT IN THE FIELD MENU: BACK TO THE LAUNCHER (LAUNCHER-QUIT-1, a user request). -- quit1
--
-- The Gen 1-5 START menus give the port's way out its own row under the
-- cartridge's EXIT (Gen3StartMenu "QUIT GAME", StartMenu "QUIT"), behind a
-- confirm whose cursor rests on NO. Colosseum (incl. COLOSSEUM+) and XD had
-- none: EXIT only closes the menu, the way the disc's does. This gives both
-- the same row, QUIT, under EXIT:
--
--   * Colosseum / COLOSSEUM+: the field menu is the disc's window 0x41 /
--     0x109 (FieldWindows + FieldMenuFlow). GameWindows.get is wrapped like
--     ui/colosseum/ColoOptionsMenu does for OPTIONS, but the copy of EXIT's
--     row goes one slot BELOW EXIT (text id QUIT_M, no disc message uses
--     it); everything under EXIT's row moves down one slot and a frame piece
--     that spans the buttons grows by the same gap. FieldWindows.MENU_KEYS
--     learns QUIT_M -> "QUIT", so FieldBag.MENU ends ..., EXIT, QUIT.
--   * XD: Xd12Menu.portEntries ends ..., EXIT, QUIT and Xd10Menu.startWin
--     builds the row from EXIT's pieces (src/xd/Xd12Menu.lua, Xd10Menu.lua).
--
-- A on QUIT closes the menu and asks in the field's own text box, then the
-- game's YES / NO with the cursor on NO. YES leaves exactly the way the
-- field's BACK (F:back) and a window close do: the runtime host's quit -
-- the field's quit (room unload, music off), COLOSSEUM+'s quit (its saves,
-- slot paths off), the online world left (ColoOnline's quit wrap), XD's save
-- map off (XdRuntime) - and HostShell.toLauncher; then every queued save
-- write is waited for (QuitFlush56.flushAll, the writers' own flush) so the
-- launcher never lists a slot with a write still in flight. No game data here.

local M = {}
M.QUIT_M = 0x7FF71       -- a text id no disc message uses (the port's own; ColoOptionsMenu has 0x7FF01)
M.EXIT_M = 314           -- the field menu's EXIT (common text)
M.WINDOWS = { [0x41] = true, [0x109] = true }
M.KEY = "QUIT"
M.LABEL = "QUIT"
M.ASK = "Quit and go back to the launcher?"
M.FLUSH_SECONDS = 60
M.stats = { asked = 0, yes = 0, no = 0, left = 0, augmented = 0, flushOk = nil, lastErr = nil }

local function Strings(s)
  local ok, S = pcall(require, "src.core.Strings")
  if ok and type(S) == "function" then local ok2, v = pcall(S, s); if ok2 and type(v) == "string" then return v end end
  if ok and type(S) == "table" and getmetatable(S) and getmetatable(S).__call then local ok2, v = pcall(S, s); if ok2 and type(v) == "string" then return v end end
  return s
end

local function copy(e)
  local o = {}
  for k, v in pairs(e) do o[k] = v end
  return o
end

local function isXd(f)
  local sc = f and f.scripts
  local XS = package.loaded["src.xd.XdFieldScripts"]
  return sc and XS and getmetatable(sc) == XS or false
end
M.isXd = isXd

-- the menu window's elements with QUIT under EXIT (list of { i, e }); pure
function M.augment(list)
  if type(list) ~= "table" then return list end
  local exit, prev
  for _, el in ipairs(list) do
    if math.floor((el.e.f or 0) / 0x80) % 2 == 1 then
      if el.e.m == M.EXIT_M then exit = el end
      if el.e.m == M.QUIT_M then return list end
    end
  end
  if not exit then return list end
  for _, el in ipairs(list) do
    local c = el.e
    if math.floor((c.f or 0) / 0x80) % 2 == 1 and el ~= exit and c.y < exit.e.y and (not prev or c.y > prev.e.y) then prev = el end
  end
  local gap = prev and (exit.e.y - prev.e.y) or (exit.e.h + 4)
  if gap <= 0 then gap = exit.e.h + 4 end
  local y0, y1 = exit.e.y, exit.e.y + exit.e.h
  local row, last = {}, nil
  for i, el in ipairs(list) do
    local e = el.e
    if e.y >= y0 - 1 and e.y < y1 and e.h <= exit.e.h * 1.5 then row[el] = true; last = i end
  end
  local out = {}
  for i, el in ipairs(list) do
    local e = el.e
    if row[el] then
      out[#out + 1] = el
    elseif e.y >= y1 then
      local ne = copy(e); ne.y = e.y + gap
      out[#out + 1] = { i = el.i, e = ne }
    elseif e.y < y0 and e.y + e.h > y0 + 1 and e.h > exit.e.h * 1.5 then
      local ne = copy(e); ne.h = e.h + gap -- a frame piece that spans the buttons grows with them
      out[#out + 1] = { i = el.i, e = ne }
    else
      out[#out + 1] = el
    end
    if i == last then
      -- the QUIT row: copies of EXIT's pieces one slot under EXIT, right after EXIT's row
      for _, r in ipairs(list) do
        if row[r] then
          local ne = copy(r.e); ne.y = r.e.y + gap
          if r == exit then ne.m = M.QUIT_M end
          out[#out + 1] = { i = 300000 + r.i, e = ne, quit1 = true }
        end
      end
    end
  end
  M.stats.augmented = M.stats.augmented + 1
  M.stats.gap = gap
  return out
end

function M.patch(W)
  if not W or W._quit1 then return W end
  W._quit1 = true
  local cache = {}
  local oEls = W.elements
  W.elements = function(w, id, ...)
    if M.WINDOWS[id] then
      local c = cache[id]
      if not c then c = M.augment(oEls(w, id, ...)); cache[id] = c end
      return c
    end
    return oEls(w, id, ...)
  end
  local oLabel = W.label
  W.label = function(w, id, ...)
    if id == M.QUIT_M then return Strings(M.LABEL) end
    return oLabel(w, id, ...)
  end
  return W
end

-- the runtime host (the object ColosseumRuntime.boot returned)
local function hostOf(f)
  local QF = package.loaded["src.colosseum.field.QuitFlush56"]
  if QF and QF.host and not QF.host.quitting then return QF.host end
  return f and f.host or nil
end

-- YES: the host's quit (the field's BACK path), then the save writers waited for
function M.go(f)
  M.stats.yes = M.stats.yes + 1
  local h = hostOf(f)
  pcall(function() require("src.core.Logger").info("quit1: QUIT -> back to the launcher") end)
  local QF = package.loaded["src.colosseum.field.QuitFlush56"]
  if h and h.quit then
    local ok, err = pcall(h.quit, h)
    if not ok then M.stats.lastErr = tostring(err) end
  elseif f and f.back then
    pcall(f.back, f)
  end
  if QF then
    if QF.pending and (QF.pending() or 0) > 0 and QF.drawSaving then pcall(QF.drawSaving) end
    local okF, r = pcall(QF.flushAll, M.FLUSH_SECONDS)
    M.stats.flushOk = okF and r or false
  end
  M.stats.left = M.stats.left + 1
  return true
end

-- A on QUIT: the menu closes, the question in the field's text box, then YES / NO on NO
function M.ask(bag)
  local f = bag and bag.f
  local ev = f and f.events
  M.stats.asked = M.stats.asked + 1
  pcall(function() bag:close() end)
  if not ev then return M.go(f) end
  local function choose()
    local function cb(pick)
      if pick == 0 then M.go(f) else M.stats.no = M.stats.no + 1 end
    end
    if ev.openChoice then ev:openChoice(cb) else ev.choiceBox = { sel = 1, opts = { "YES", "NO" }, cb = cb } end
    if ev.choiceBox then ev.choiceBox.sel = 2; ev.choiceBox.quit1 = true end -- the cursor on NO (defaultNo, like the Gen games)
  end
  local Msg = require("src.colosseum.MsgTable")
  local okP, pages = pcall(Msg.pages, Strings(M.ASK), { player = "" })
  if okP and type(pages) == "table" and #pages > 0 then
    ev.box = { pages = pages, page = 1, shown = 0, id = 0, onClose = choose, quit1 = true }
  else
    choose()
  end
  return true
end

local AK = { ["return"] = true, space = true, z = true, kpenter = true }

function M.install()
  if M._installed then return end
  M._installed = true
  local FW = require("src.colosseum.field.FieldWindows")
  FW.MENU_KEYS[M.QUIT_M] = M.KEY
  local GW = require("src.colosseum.field.GameWindows")
  local oGet = GW.get
  GW.get = function(field, ...)
    local W = oGet(field, ...)
    if W and not isXd(field) then M.patch(W) end
    return W
  end
  local B = require("src.colosseum.field.FieldBag")
  local oKey = B.keypressed
  B.keypressed = function(self, key, ...)
    local u = self.ui
    if u and u.kind == "menu" and AK[key] and B.MENU[u.sel] == M.KEY and not isXd(self.f) then return M.ask(self) end
    return oKey(self, key, ...)
  end
  local oLabel = B.label
  if type(oLabel) == "function" then
    B.label = function(self, k, ...)
      if k == M.KEY then return Strings(M.LABEL) end
      return oLabel(self, k, ...)
    end
  end
end

return M
