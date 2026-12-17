-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- OPTIONS IN THE FIELD MENU (graphics round 2, a user request).
--
-- The field menu is the disc's window 0x41 (0x109 once flag 0x8AE is set):
-- POKeMON / P*DA / ITEMS / EXIT, drawn and animated by field/FieldWindows +
-- field/FieldMenuFlow from the game's own window table. This adds one more
-- button, OPTIONS, before EXIT - the place the game gives its closing entry
-- the last slot - built from the game's own pieces at run time:
--
--   * GameWindows.get is wrapped: the menu windows' element lists gain a copy
--     of EXIT's row (its button sprite + text slot) at EXIT's place, with the
--     text id OPTIONS_M; EXIT's row and everything under it move one slot
--     down (the slot gap = EXIT's y minus the button above it); a frame
--     piece that spans the buttons grows by the same gap. The disc's tables
--     are not changed (copies only).
--   * the label for OPTIONS_M is the game's own word: common text 6450
--     ("OPTIONS", the title menu's entry), "OPTIONS" when the cache has none.
--   * FieldWindows.MENU_KEYS learns OPTIONS_M -> "OPTIONS", so the menu's
--     entry order (FieldBag.MENU) comes out of the window as before.
--   * FieldBag.keypressed is wrapped: A on OPTIONS plays the menu's decide
--     sound (the window's sound set) and opens the OPTIONS hub
--     (ui/colosseum/GfxOptions); closing it comes back to the field menu.
--
-- The online agent's LINK entry lives in the P*DA's list (window 0x72,
-- ColoOnline wraps FieldPdaScreen.rows / the GameWindows instance's label):
-- this wrap touches only windows 0x41 / 0x109 and chains the label, so both
-- entries show.

local M = {}
M.OPTIONS_M = 0x7FF01   -- a text id no disc message uses (the port's own)
M.GAME_TEXT = 6450      -- common text: "OPTIONS" (the title menu's entry)
M.EXIT_M = 314
M.WINDOWS = { [0x41] = true, [0x109] = true }
M.KEY = "OPTIONS"
M.stats = { opened = 0, augmented = 0 }

local function copy(e)
  local o = {}
  for k, v in pairs(e) do o[k] = v end
  return o
end

-- the menu window's elements with OPTIONS before EXIT (list of { i, e })
function M.augment(list)
  if type(list) ~= "table" then return list end
  local exit, prev
  local choices = {}
  for _, el in ipairs(list) do
    if math.floor((el.e.f or 0) / 0x80) % 2 == 1 then
      choices[#choices + 1] = el
      if el.e.m == M.EXIT_M then exit = el end
      if el.e.m == M.OPTIONS_M then return list end
    end
  end
  if not exit then return list end
  for _, c in ipairs(choices) do
    if c ~= exit and c.e.y < exit.e.y and (not prev or c.e.y > prev.e.y) then prev = c end
  end
  local gap = prev and (exit.e.y - prev.e.y) or (exit.e.h + 4)
  if gap <= 0 then gap = exit.e.h + 4 end
  local y0, y1 = exit.e.y, exit.e.y + exit.e.h
  local out = {}
  local row, inserted = {}, false
  -- EXIT's row: the pieces inside its band (its button, its text slot)
  for _, el in ipairs(list) do
    local e = el.e
    if e.y >= y0 - 1 and e.y < y1 and e.h <= exit.e.h * 1.5 then row[el] = true end
  end
  for _, el in ipairs(list) do
    local e = el.e
    if el == exit and not inserted then
      -- the OPTIONS row: copies of EXIT's pieces at EXIT's place
      for _, r in ipairs(list) do
        if row[r] then
          local ne = copy(r.e)
          if r == exit then ne.m = M.OPTIONS_M end
          out[#out + 1] = { i = 200000 + r.i, e = ne, gfxOptions = true }
        end
      end
      inserted = true
    end
    if row[el] or e.y >= y1 then
      local ne = copy(e)
      ne.y = e.y + gap
      out[#out + 1] = { i = el.i, e = ne }
    elseif e.y < y0 and e.y + e.h > y0 + 1 and e.h > exit.e.h * 1.5 then
      -- a frame piece that spans the buttons grows with them
      local ne = copy(e)
      ne.h = e.h + gap
      out[#out + 1] = { i = el.i, e = ne }
    else
      out[#out + 1] = el
    end
  end
  M.stats.augmented = M.stats.augmented + 1
  M.stats.gap = gap
  return out
end

function M.label(W)
  local s = W and W.text and W:text(M.GAME_TEXT)
  s = s and (s:gsub("\1.", ""):gsub("[%z\2-\31]", "")) or nil
  if not s or s == "" then s = "OPTIONS" end
  return s
end

function M.patch(W)
  if not W or W._gfxOptions then return W end
  W._gfxOptions = true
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
    if id == M.OPTIONS_M then return M.label(w) end
    return oLabel(w, id, ...)
  end
  return W
end

-- the field menu's decide sound (the window's sound set, as FieldMenuFlow plays it)
local function sound(f, what)
  pcall(function()
    local MF = require("src.colosseum.field.FieldMenuFlow")
    local doc = MF.tables(f)
    local set = doc and doc.soundSets and doc.soundSets[MF.SOUND_SET] or nil
    local id = set and set[what] or 0
    if id and id > 0 then require("src.colosseum.ColosseumAudio").play(id, f.cache) end
  end)
end

local AK = { ["return"] = true, space = true, z = true, kpenter = true }

function M.open(bag)
  local Gfx = require("src.colosseum.render.gfx.Gfx")
  M.stats.opened = M.stats.opened + 1
  sound(bag.f, "decide")
  Gfx.openOptions(bag.f, "graphics", function() sound(bag.f, "cancel") end)
  return true
end

function M.install()
  if M._installed then return end
  M._installed = true
  local FW = require("src.colosseum.field.FieldWindows")
  FW.MENU_KEYS[M.OPTIONS_M] = M.KEY
  local GW = require("src.colosseum.field.GameWindows")
  local oGet = GW.get
  GW.get = function(field, ...)
    local W = oGet(field, ...)
    if W then M.patch(W) end
    return W
  end
  local B = require("src.colosseum.field.FieldBag")
  local oKey = B.keypressed
  B.keypressed = function(self, key, ...)
    local u = self.ui
    if u and u.kind == "menu" and AK[key] and B.MENU[u.sel] == M.KEY then return M.open(self) end
    return oKey(self, key, ...)
  end
  -- the round-8 fallback menu (no window table) names its rows by key
  local oLabel = B.label
  if type(oLabel) == "function" then
    B.label = function(self, k, ...)
      if k == M.KEY then return "OPTIONS" end
      return oLabel(self, k, ...)
    end
  end
end

return M
