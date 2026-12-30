-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE STRATEGY MEMO'S SEARCH AND SIZE TAB (front round 6), for field/Memo2.
-- FORMATS "Front end round 6".
--
-- FROM THE GAME'S CODE:
--   * Search = window 0xCE (opened by X from the memo page 0x80044630); its
--     element callback 0x8003F464 draws the five buttons' labels Name / Color
--     / Type / Order / OK (messages 0x36E9..0x36ED), each criterion's value
--     from four lists at 0x802E52C8 + 0x24C (Name: Nonuse + the letter groups
--     ABC .. YZ; Color: Nonuse + Red .. Pink; Type: None + the type names;
--     Order: A to Z / Heaviest / Lightest / Tallest / Smallest), the state
--     bytes +0x158 name, +0x159 colour, +0x15A / +0x15B the two types,
--     +0x15C the order; the help lines (0x3707..0x370A per row, 0x3711 OK,
--     0x370C..0x3710 the chosen order);
--   * the search (0x8003D4C8): a POKeMON stays when its name starts with a
--     letter of the group, its body colour (species row +0x10C, 1 Red .. 10
--     Pink, 0x8011E1D4) is the chosen one, it has the chosen type(s)
--     (0x8003DC54: one type set = either of its types; both = both); then the
--     order; nothing left -> "No matching POKeMON were found." (0x3712), else
--     "Search completed!" (0x3714);
--   * the Size tab (0x800411FC): height = species row +0x0A as feet x 100 +
--     inches drawn as F'II'' (digits built right to left with the two
--     apostrophes), weight = +0x0C in tenths of a pound ("???.? lbs." is its
--     unknown form, message 0x371A); an entry the memo has only SEEN shows the
--     unknown lines (memo flag 0x8000).
-- RECONSTRUCTED: the cursor inside window 0xCE (up / down = the rows, left /
-- right = the value; the Type row's second type on L / R), keeping the result
-- as the memo's list until B; the X button is also C / F on a keyboard (X is
-- the port's keyboard cancel).

local M = {}

M.WIN = 0xCE
M.LABELS = { 0x36E9, 0x36EA, 0x36EB, 0x36EC, 0x36ED }
M.HELP = { 0x3707, 0x3708, 0x3709, 0x370A, 0x3711 }
M.ORDER_HELP = { [0] = 0x370C, 0x370D, 0x370E, 0x370F, 0x3710 }
M.NONE, M.DONE = 0x3712, 0x3714
M.EL = { LABEL = { 3453, 3452, 3451, 3450, 3449 }, VALUE = { 3448, 3447, 3446, 3444 }, TYPE2 = 3445, HELP = { 3443, 3442, 3441, 3440 },
  BTN_ON = { 3412, 3413, 3414, 3415, 3416 }, BTN_OFF = { 3407, 3408, 3409, 3410, 3411 } }
M.stats = { searches = 0, found = 0, opened = 0 }

-- the value lists (BattleMode6Import memoLists: Name, Color, Type, Order); empty without the v7 import
function M.lists(f)
  local F1 = require("src.colosseum.front.Front1Import").load(f.cache)
  local L = F1 and F1.battleMode6 and F1.battleMode6.memoLists
  return { name = L and L[1] or {}, color = L and L[2] or {}, type = L and L[3] or {}, order = L and L[4] or {} }
end

local function clean(s) return ((s or ""):gsub("\1%z", "\n"):gsub("\1.", ""):gsub("[%z\2-\9\11-\31]", "")) end

-- a pda_menu / common text by id
function M.text(f, id)
  M._t = M._t or {}
  for _, n in ipairs({ "pda_menu", "common" }) do
    if M._t[n] == nil then
      local ok, t = pcall(f.cache.loadLua, f.cache, "data/generated/colosseum_text/" .. n .. ".lua")
      M._t[n] = ok and type(t) == "table" and t or false
    end
    local s = M._t[n] and M._t[n][id]
    if type(s) == "string" then return clean(s) end
  end
  return ""
end

function M.species(f)
  local F1 = require("src.colosseum.front.Front1Import").load(f.cache)
  return F1 and F1.battleMode6 and F1.battleMode6.species or nil
end

-- ---- the Size tab ------------------------------------------------------------------------------
-- pure: the game's height / weight strings (0x800411FC)
function M.height(v)
  if type(v) ~= "number" then return nil end
  return ("%d'%02d''"):format(math.floor(v / 100), v % 100)
end
function M.weight(v)
  if type(v) ~= "number" then return nil end
  return ("%d.%d lbs."):format(math.floor(v / 10), v % 10)
end

-- ---- the search (0x8003D4C8) -------------------------------------------------------------------
-- pure: does sp pass s = { name, color, t1, t2 } (list indexes, 0 = Nonuse); info = { name, color, types = {} },
-- typeOf = { [list index] = type id }
function M.match(s, info, typeOf)
  if (s.name or 0) > 0 then
    local first = (info.name or ""):sub(1, 1):upper()
    local group = M.groupLetters(s.name)
    if not (first ~= "" and group:find(first, 1, true)) then return false end
  end
  if (s.color or 0) > 0 and info.color ~= s.color then return false end
  local function has(t) for _, x in ipairs(info.types or {}) do if x == t then return true end end return false end
  local a, b = (s.t1 or 0) > 0 and typeOf[s.t1] or nil, (s.t2 or 0) > 0 and typeOf[s.t2] or nil
  if a and b then return has(a) and has(b) end
  if a and not has(a) then return false end
  if b and not has(b) then return false end
  return true
end
-- the letter group k (1 ABC .. 9 YZ): three letters from A, the last two
function M.groupLetters(k)
  local a = string.byte("A") + (k - 1) * 3
  local out = ""
  for c = a, math.min(a + 2, string.byte("Z")) do out = out .. string.char(c) end
  return out
end

-- pure: sort list by order k (0 A to Z, 1 heaviest, 2 lightest, 3 tallest, 4 smallest); infos[sp]
-- dexw1: info.hid = the memo does not show what the order asks for (its name, or its size): after the others, by number
function M.sort(list, k, infos)
  local function key(sp) return infos[sp] or {} end
  local function inches(v) return v and (math.floor(v / 100) * 12 + v % 100) or 0 end
  table.sort(list, function(a, b)
    local A, B = key(a), key(b)
    if A.hid or B.hid then -- dexw1
      if A.hid ~= B.hid then return not A.hid end
      if (A.no or a) ~= (B.no or b) then return (A.no or a) < (B.no or b) end
      return a < b
    end
    local x, y
    if k == 1 then x, y = -(A.w or 0), -(B.w or 0)
    elseif k == 2 then x, y = A.w or 0, B.w or 0
    elseif k == 3 then x, y = -inches(A.h), -inches(B.h)
    elseif k == 4 then x, y = inches(A.h), inches(B.h)
    else x, y = A.name or "", B.name or "" end
    if x ~= y then return x < y end
    return a < b
  end)
  return list
end

-- run the search over the memo's whole list; returns the result list (possibly empty)
-- dexw1: stateOf(sp) = the memo's "caught" / "seen" / "none": a POKeMON not met passes no criterion, one only seen has
-- its name and colour, a caught one everything - so a search never says more than the memo's own page
function M.run(f, d, s, nameOf, stateOf)
  local sp6 = M.species(f) or {}
  local typeOf = {}
  local TL = M.lists(f).type
  for k = 2, #TL do
    for t, id in pairs(d.sum.types or {}) do if id == TL[k] then typeOf[k - 1] = t end end
  end
  local out, infos = {}, {}
  for _, sp in ipairs(d.list) do
    local row = sp6[sp] or {}
    local s17 = d.sum.species and d.sum.species[sp]
    local info = { name = nameOf(sp), color = row.c, types = s17 and s17.t or {}, h = row.h, w = row.w }
    local know = stateOf and stateOf(sp) or "caught" -- dexw1
    if know ~= "caught" then
      info.types, info.h, info.w = {}, nil, nil
      if know == "none" then info.name, info.color = nil, nil end
      info.no = d.toDex and d.toDex[sp] or sp
      info.hid = know == "none" or (s.order or 0) > 0 or nil
    end
    infos[sp] = info
    if M.match(s, info, typeOf) then out[#out + 1] = sp end
  end
  M.sort(out, s.order or 0, infos)
  M.stats.searches = M.stats.searches + 1
  M.stats.found = #out
  return out
end

-- ---- input --------------------------------------------------------------------------------------
function M.isSearchKey(key)
  if key == "c" or key == "f" then return true end
  if key ~= "x" then return false end
  -- the pad's X button arrives as "x" too (FieldBag's map): a held gamepad X means Search, a keyboard x stays cancel
  local ok, down = pcall(function()
    for _, j in ipairs(love.joystick.getJoysticks()) do if j:isGamepad() and j:isGamepadDown("x") then return true end end
    return false
  end)
  return ok and down or false
end

-- s = memo.search; returns "close" / "run" / nil
function M.key(s, key, L)
  local rows = 5
  if key == "up" or key == "w" then s.row = (s.row - 2) % rows + 1
  elseif key == "down" or key == "s" then s.row = s.row % rows + 1
  elseif key == "left" or key == "a" or key == "right" or key == "d" or key == "q" or key == "e" or key == "pageup" or key == "pagedown" then
    local dir = (key == "left" or key == "a" or key == "q" or key == "pageup") and -1 or 1
    local second = (key == "q" or key == "e" or key == "pageup" or key == "pagedown")
    if s.row == 1 then s.name = ((s.name or 0) + dir) % math.max(1, #L.name)
    elseif s.row == 2 then s.color = ((s.color or 0) + dir) % math.max(1, #L.color)
    elseif s.row == 3 then
      if second then s.t2 = ((s.t2 or 0) + dir) % math.max(1, #L.type) else s.t1 = ((s.t1 or 0) + dir) % math.max(1, #L.type) end
    elseif s.row == 4 then s.order = ((s.order or 0) + dir) % math.max(1, #L.order) end
  elseif key == "return" or key == "space" or key == "z" or key == "kpenter" then
    if s.row == 5 then return "run" end
    s.row = s.row % rows + 1
  elseif key == "escape" or key == "backspace" or key == "x" then return "close" end
  return nil
end

-- ---- drawing ------------------------------------------------------------------------------------
function M.draw(f, W, ui, s, msg)
  M.stats.opened = M.stats.opened + 1
  local skip = {}
  for k = 1, 5 do if k == s.row then skip[M.EL.BTN_OFF[k]] = true else skip[M.EL.BTN_ON[k]] = true end end
  W:drawWindow(ui, M.WIN, { skip = skip })
  local E = W.doc.elements
  local function put(id, text, color, align)
    local e = E[id]
    if not (e and text and text ~= "") then return end
    local tw = ui:textWidth(1, text)
    local sc = tw > e.w and e.w / tw or 1
    local g = love.graphics
    g.push(); g.translate(e.x + (align == "center" and (e.w - tw * sc) / 2 or 0), e.y + (e.h - ui:lineHeight(1)) / 2); g.scale(sc, 1)
    ui:text(1, text, 0, 0, { color = color or { 1, 1, 1, 1 } })
    g.pop()
  end
  for k = 1, 5 do put(M.EL.LABEL[k], M.text(f, M.LABELS[k]), k == s.row and { 1, 0.86, 0.35, 1 } or { 1, 1, 1, 1 }, "center") end
  local L = M.lists(f)
  put(M.EL.VALUE[1], M.text(f, L.name[(s.name or 0) + 1]), nil, "center")
  put(M.EL.VALUE[2], M.text(f, L.color[(s.color or 0) + 1]), nil, "center")
  put(M.EL.VALUE[3], M.text(f, L.type[(s.t1 or 0) + 1]), nil, "center")
  put(M.EL.TYPE2, M.text(f, L.type[(s.t2 or 0) + 1]), nil, "center")
  put(M.EL.VALUE[4], M.text(f, L.order[(s.order or 0) + 1]), nil, "center")
  local help = msg or M.text(f, (s.row == 4) and M.ORDER_HELP[s.order or 0] or M.HELP[s.row])
  local k = 0
  for line in (help .. "\n"):gmatch("([^\n]*)\n") do
    k = k + 1
    if M.EL.HELP[k] then put(M.EL.HELP[k], line) end
  end
end

return M
