-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE MARTS' DATA AND THE PLACE NAMES (round 20, XD-MENUS). No love.* here.
--
-- THE MARTS live in pocket_menu.fsys's REL (kept in the cache as read: XdUiImport's
-- xd_ui4/pocket_menu/pocket_menu.rel); its prolog stores the tables into start.dol's slots:
--   0x804E8864 the SHOPS (count at 0x804E8860): 4-byte rows by shop id (native 40.39's
--     argument, 0x80063204 -> r13 - 0x5528): +0 u8 the shop's LINES row, +1 u8 its TITLE
--     (start.dol 0x803C2598: 7 message ids), +2 u16 the first item in the item array;
--   0x804E8854 the ITEM ARRAY: u16 item ids, each list ended by 0 (0x80060A10);
--   0x804E884C the LINES (0x3C-byte rows, count 6): +0x00 u8 (kept), then u32 message ids:
--     greet, anything else, goodbye, "x, and you wanted n, $K?", thanks, no money, no room,
--     the PREMIER BALL bonus, the SCENT refusal, the sell offer, the sale line, can't buy,
--     how many (buy), how many (sell);
--   0x804E885C the COUPON EXCHANGES' lines (0x4C-byte rows, count 3) - shops whose title is a
--     COUPON EXCHANGE use them (not ported: their lists are prizes for coupons).
-- Shops 0x10..0x12 (0x80063518) are the BATTLE CD shops.
--
-- THE PLACE NAMES (the memo's "<place> (met)."): the game names the met floor (floor row
-- +0x18, not in the cache) - D.PLACE_BY_AREA below.

local D = {}

D.SLOTS = { shops = 0x804E8864, items = 0x804E8854, lines = 0x804E884C, coupons = 0x804E885C }
D.LINE_ROW, D.COUPON_ROW = 0x3C, 0x4C
D.TITLES = { [0] = 50658, 50660, 50665, 50665, 50665, 50673, 50659 } -- start.dol 0x803C2598 (the title row's message)
D.LINE_KEYS = { "greet", "more", "bye", "confirm", "thanks", "noMoney", "noRoom", "bonus", "scent", "offer", "sold", "cantBuy", "howMany", "howManySell" }

local function u16(s, o) local a, b = s:byte(o + 1, o + 2); return b and a * 256 + b or nil end
local function u32(s, o) local a, b, c, d = s:byte(o + 1, o + 4); return d and ((a * 256 + b) * 256 + c) * 256 + d or nil end

-- (pure) the marts from pocket_menu's REL bytes: { shops = { [id] = { lines, title, titleId, items } },
-- lines = { [row] = { style, greet = id, ... } } } or nil
function D.parse(rel)
  if type(rel) ~= "string" or #rel < 64 then return nil end
  local Rel = require("src.colosseum.RelModule")
  local okP, m = pcall(Rel.parse, rel)
  if not okP or not m then return nil end
  local T = Rel.prologTables(m)
  local so, sn = Rel.table(m, T, D.SLOTS.shops)
  local ao = Rel.table(m, T, D.SLOTS.items)
  local lo, ln = Rel.table(m, T, D.SLOTS.lines)
  return D.decode(rel, so, sn, ao, lo, ln)
end
-- (pure) the tables at their offsets (shops so x sn, the item array ao, the lines lo x ln)
function D.decode(rel, so, sn, ao, lo, ln)
  if not (so and sn and ao) or sn <= 0 or sn > 256 then return nil end
  local out = { shops = {}, lines = {} }
  for k = 0, sn - 1 do
    local o = so + k * 4
    if o + 4 > #rel then break end
    local row, title, first = rel:byte(o + 1), rel:byte(o + 2), u16(rel, o + 2)
    local list, p = {}, ao + first * 2
    while p + 2 <= #rel and #list < 64 do
      local v = u16(rel, p)
      if not v or v == 0 then break end
      list[#list + 1] = v
      p = p + 2
    end
    out.shops[k] = { lines = row, title = title, titleId = D.TITLES[title], items = list }
  end
  if lo and ln and ln > 0 and ln <= 64 then
    for r = 0, ln - 1 do
      local o = lo + r * D.LINE_ROW
      if o + D.LINE_ROW > #rel then break end
      local t = { style = rel:byte(o + 1) }
      for i, key in ipairs(D.LINE_KEYS) do local v = u32(rel, o + i * 4); if v and v > 0 then t[key] = v end end
      out.lines[r] = t
    end
  end
  return out
end

-- the cache's marts (memoised on the field)
function D.marts(f)
  if f._marts20 ~= nil then return f._marts20 or nil end
  local rel
  pcall(function()
    local ui = f.cache:loadLua(require("src.xd.XdUiImport").PATH)
    local p = ui and ui.pocket_menu and ui.pocket_menu.pocket_menu
    rel = p and f.cache:read(p)
  end)
  if not rel then pcall(function() rel = f.cache:read("data/generated/xd_ui4/pocket_menu/pocket_menu.rel") end) end
  f._marts20 = D.parse(rel) or false
  return f._marts20 or nil
end

-- the floors' names by the room's area prefix: the floor table's +0x18 (0x80123010) read per floor on
-- the USA disc (kit tools/floor20.lua) is one name per area - the common text's area names. Kept as
-- the message ids only (the names are the player's cache's); RECONSTRUCTED: by the archive prefix,
-- not by the met floor's own row (the cache does not keep the floor rows' +0x18)
D.PLACE_BY_AREA = { M1 = 3501, M2 = 3502, M3 = 3503, M5 = 3504, M6 = 3505, D1 = 3506, D2 = 3508, D3 = 3509, D4 = 3510,
  D5 = 3511, D6 = 3512, S1 = 3513, S2 = 3514, S3 = 3515, esaba_A = 3517, esaba_B = 3518, esaba_C = 3519 }
-- (pure) a room archive's place message id
function D.placeId(room)
  if type(room) ~= "string" then return nil end
  return D.PLACE_BY_AREA[room:match("^(%u%d)_") or ""] or D.PLACE_BY_AREA[room:match("^(esaba_%u)") or ""]
end
function D.placeName(f, room)
  local id = D.placeId(room)
  local H = require("src.xd.Xd20Menu")
  local s = id and H.common(f, id)
  return s and H.flat(s) or nil
end

return D
