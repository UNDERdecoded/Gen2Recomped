-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- Round 107: Hyrule Town's houses and a few other rooms whose room code (roomInit.c sub_StateChange_*) the port
-- never ran, so their people, shop goods and rewards were missing: Stockwell's shop had an empty counter, the Post
-- Office no postman board, the Inn no Oracles upstairs, the school no pupils after the festival, ...
--
-- Found by a scan of every room's sub_unk3 / sub_StateChange in the player's ROM (the entity lists their literal
-- pools load that no port names), then each function read in zeldaret/tmc src/roomInit.c and checked against its
-- compiled code (flag ids / list addresses / conditions as the USA build has them).  Only addresses, flag ids, item
-- ids and tile positions are here; the lists come from the importer's entity region, the two Post Office tables and
-- the Goron cave's tile patches from RomTables (read from the player's ROM at import).
--
-- CARTRIDGE BEHAVIOUR (USA):
--   $23:00 StockwellShop: gUnk_080F5758 (shield, bombs 10); no ITEM_QST_DOGFOOD and bank-2 KHOUSE52_KINOKO ($8F) ->
--     gUnk_080F57E8 (dog food); not SHOP00_SAIFU ($55) -> gUnk_080F57A8 (big wallet), else gBombBagSizes[bag] >= 30
--     -> gUnk_080F57C8 (bombs 30), no boomerang and no magic boomerang -> gUnk_080F5888 (boomerang), else not
--     SHOP00_BOMBBAG ($CD) -> gUnk_080F58A8 (bomb bag); the bow or LV3_CLEAR -> gUnk_080F5868 (arrows) and not
--     SHOP00_YAZUTSU ($56) -> gUnk_080F5828 (quiver) else gUnk_080F5848; not hasAllFigurines -> gUnk_080F5788
--     (30 shells: the figurine completion rule).
--   $21:01 PostOffice: KINSTONE_2C fused -> gUnk_080D6340; j = how many of gUnk_080D64F8's 8 items Link has; with
--     BILL01_TESSIN_RESERVED ($8B) the first of gUnk_080D6508's first j flags not yet set is set, RESERVED cleared,
--     BRANDNEW ($8C) set; then each TESSIN_1 .. 8 ($1F .. $26) -> gUnk_080D6360 + $20 * n.
--   $21:04 Inn1F: progress > 7 -> gUnk_080D6924.
--   $21:08 InnWest2F: progress >= 4: by RENTED_HOUSE_DIN / NAYRU / FARORE ($2B .. $2D) and NEW_HOUSE_DIN / NAYRU /
--     FARORE ($2E .. $30) one of the UpperInn lists (the Oracles still at the Inn).
--   $21:0B SchoolWest: progress <= 7 -> gUnk_080D7038.  $21:0C SchoolEast: progress 6 -> gUnk_080D7140, 7 ->
--     gUnk_080D7170, > 7 -> gUnk_080D71A0 and gUnk_080D71F0, else gUnk_080D71D0.
--   $22:00 Stranger: not POWERGLOVE_HINT ($4A) -> gUnk_080F1C68 else gUnk_080F1C88.
--   $22:01 WestOracle: NEW_HOUSE_DIN / NAYRU / FARORE -> gUnk_080F1D90 / DB0 / DD0.
--   $22:08 Percy: KINSTONE_21 fused: not local $42 (MHOUSE08_03): not $43 -> gUnk_080F2718 (+ the tile entities
--     gUnk_080F2860) else gUnk_080F2758; else not $3F -> gUnk_080F27D8 else gUnk_080F2798.
--   $22:09 EastOracle: RENTED_HOUSE_DIN / NAYRU / FARORE -> gUnk_080F28D4 / 8F4 / 914.
--   $22:14 StockwellLakeHouse: ITEM_QST_DOGFOOD == 1, not BIN_DOGFOOD ($5B), not Minish -> gUnk_080F30CC.
--   $23:04 Simon: progress > 7 -> gUnk_080F5DD0.
--   $23:06 BorlovEntrance: progress > 4 -> property 8; not local $92 -> property 9 else property 10.
--   $20:10 / $20:11 / $20:12 MelariMines SW / SE / E: WHITE_SWORD_END ($56) -> gUnk_080DAEE8 / 080DAF80 / 080DB018.
--   $20:23 Librari: progress > 8 -> gUnk_080DB238.
--   $25:05 Grimblade's dojo: not local 3 -> gUnk_080D827C, else TILE_TYPE_118 at (2, 2) and (12, 2) on the top layer.
--   $2F:01 GoronCave: local $68 (GORON_DOUKUTU_APPEAR) set; KINSTONE_2F / 2B / 26 / 2A / 25 fused (first match) ->
--     gUnk_080D8B24 / AC4 / A74 / A34 / A04, else gUnk_080D89E4; KINSTONE_25 / 26 / 2F fused -> sub_0807BB68 tile
--     patches gUnk_080D8BBC at $7C5, gUnk_080D8BFA at $503, gUnk_080D8C68 at $281 (layer 1).
-- SIMPLIFIED / NOT PORTED: Percy's gUnk_080F2860 is a DARKNESS tile entity (the darkness is drawn for
--   ToDObjects.DARK_AREAS only) and is not loaded; SchoolWest's SetWorldMapPos; Simon's / the Inn's wake-up beds
--   (sub_080751E8(1, ...): BED_COVER type 0, script_BedAtSimons); the Inn rooms' random tile entities; the dojo's
--   UnDarkRoom; the rooms whose code is partly ported elsewhere (Library1F, Romio, the Minish holes' library and Rem's
--   shoe shop) are left as they are; sub_0801AFE4 (the Minish holes' collision) is left to the modules that draw them.
local M = {}

local RT = require("src.zelda.tmc.RomTables")

M.ITEM = { BOOMERANG = 0x0B, MAGIC_BOOMERANG = 0x0C, BOW = 0x09, DOGFOOD = 0x36 }
M.G = { LV3_CLEAR = 0x04, RENTED_DIN = 0x2B, RENTED_NAYRU = 0x2C, RENTED_FARORE = 0x2D, NEW_DIN = 0x2E,
        NEW_NAYRU = 0x2F, NEW_FARORE = 0x30, POWERGLOVE_HINT = 0x4A, BIN_DOGFOOD = 0x5B, WHITE_SWORD_END = 0x56 }
M.L = { SHOP00_SAIFU = 0x55, SHOP00_BOMBBAG = 0xCD, SHOP00_YAZUTSU = 0x56, KHOUSE52_KINOKO = 0x8F,
        TESSIN_RESERVED = 0x8B, TESSIN_BRANDNEW = 0x8C, TESSIN_1 = 0x1F, MHOUSE08_00 = 0x3F, MHOUSE08_03 = 0x42,
        MHOUSE08_04 = 0x43, BORLOV_92 = 0x92, GORON_APPEAR = 0x68 }
M.FLAG_BANK_2 = 0x200
M.UPPER_INN = { ORACLES = 0x080D6BF4, NO_FARORE = 0x080D6C34, NO_DIN = 0x080D6C64, NO_NAYRU = 0x080D6C94,
                DIN = 0x080D6CC4, NAYRU = 0x080D6CE4, FARORE = 0x080D6D04 }

local function g(f, i) return f:flag("global", i) end
local function loc(f, i) return f:flag("local", i) end
local function inv(f, i) return f:inventory(i) or 0 end
local function list(f, addr) if addr then f:loadEntityList(addr) end end
local function progress(f) return f.save.progress or 1 end
local function prop(f, i) -- the room's property i (gAreaTable[area][room][i], imported in the room header)
  local h = f.room and f.room.maps and f.room.maps.header
  local p = h and h.props
  return p and p[i]
end

local rooms = {}
M.rooms = rooms
local function reg(area, room, fn) rooms[area * 256 + room] = fn end

-- $23:00
reg(0x23, 0x00, function(f)
  list(f, 0x080F5758)
  if inv(f, M.ITEM.DOGFOOD) == 0 and f:flag("bank", M.L.KHOUSE52_KINOKO, M.FLAG_BANK_2) then list(f, 0x080F57E8) end
  if not loc(f, M.L.SHOP00_SAIFU) then list(f, 0x080F57A8)
  else
    if require("src.zelda.tmc.Bombs").bagSize(f) >= 30 then list(f, 0x080F57C8) end
    if inv(f, M.ITEM.BOOMERANG) == 0 and inv(f, M.ITEM.MAGIC_BOOMERANG) == 0 then list(f, 0x080F5888)
    elseif not loc(f, M.L.SHOP00_BOMBBAG) then list(f, 0x080F58A8) end
  end
  if inv(f, M.ITEM.BOW) ~= 0 or g(f, M.G.LV3_CLEAR) then
    list(f, 0x080F5868)
    if not loc(f, M.L.SHOP00_YAZUTSU) then list(f, 0x080F5828) else list(f, 0x080F5848) end
  end
  if not require("src.zelda.tmc.Drops").hasAllFigurines(f) then list(f, 0x080F5788) end
end)

-- $21:01
function M.postOffice(f)
  if f:kinstoneFused(0x2C) then list(f, 0x080D6340) end
  local items, flags = RT.t("Rooms107.POST_ITEMS"), RT.t("Rooms107.POST_FLAGS")
  local j = 0
  for i = 0, 7 do if items and items[i] and inv(f, items[i]) ~= 0 then j = j + 1 end end
  if loc(f, M.L.TESSIN_RESERVED) and flags then
    for i = 0, j - 1 do
      if not loc(f, flags[i]) then
        f:setFlag("local", flags[i], true)
        f:setFlag("local", M.L.TESSIN_RESERVED, false)
        f:setFlag("local", M.L.TESSIN_BRANDNEW, true)
        break
      end
    end
  end
  for n = 0, 7 do
    if loc(f, M.L.TESSIN_1 + n) then list(f, 0x080D6360 + 0x20 * n) end
  end
end
reg(0x21, 0x01, M.postOffice)

reg(0x21, 0x04, function(f) if progress(f) > 7 then list(f, 0x080D6924) end end)

-- $21:08 (the branches as compiled)
function M.upperInn(f)
  local U, G = M.UPPER_INN, M.G
  if progress(f) < 4 then return nil end
  local a
  if g(f, G.RENTED_DIN) then
    if g(f, G.NEW_NAYRU) then a = U.FARORE elseif g(f, G.NEW_FARORE) then a = U.NAYRU else a = U.NO_DIN end
  elseif g(f, G.RENTED_NAYRU) then
    if g(f, G.NEW_DIN) then a = U.FARORE elseif g(f, G.NEW_FARORE) then a = U.DIN else a = U.NO_NAYRU end
  elseif g(f, G.RENTED_FARORE) then
    if g(f, G.NEW_DIN) then a = U.NAYRU elseif g(f, G.NEW_NAYRU) then a = U.DIN else a = U.NO_FARORE end
  else a = U.ORACLES end
  return a
end
reg(0x21, 0x08, function(f) list(f, M.upperInn(f)) end)

reg(0x21, 0x0B, function(f) if progress(f) <= 7 then list(f, 0x080D7038) end end)
reg(0x21, 0x0C, function(f)
  local p = progress(f)
  if p == 6 then list(f, 0x080D7140) end
  if p == 7 then list(f, 0x080D7170) end
  if p > 7 then list(f, 0x080D71A0); list(f, 0x080D71F0) else list(f, 0x080D71D0) end
end)

reg(0x22, 0x00, function(f) if not g(f, M.G.POWERGLOVE_HINT) then list(f, 0x080F1C68) else list(f, 0x080F1C88) end end)
reg(0x22, 0x01, function(f)
  if g(f, M.G.NEW_DIN) then list(f, 0x080F1D90) elseif g(f, M.G.NEW_NAYRU) then list(f, 0x080F1DB0)
  elseif g(f, M.G.NEW_FARORE) then list(f, 0x080F1DD0) end
end)
reg(0x22, 0x08, function(f)
  if not f:kinstoneFused(0x21) then return end
  if not loc(f, M.L.MHOUSE08_03) then
    if not loc(f, M.L.MHOUSE08_04) then list(f, 0x080F2718) else list(f, 0x080F2758) end
  elseif not loc(f, M.L.MHOUSE08_00) then list(f, 0x080F27D8) else list(f, 0x080F2798) end
end)
reg(0x22, 0x09, function(f)
  if g(f, M.G.RENTED_DIN) then list(f, 0x080F28D4) elseif g(f, M.G.RENTED_NAYRU) then list(f, 0x080F28F4)
  elseif g(f, M.G.RENTED_FARORE) then list(f, 0x080F2914) end
end)
reg(0x22, 0x14, function(f)
  if inv(f, M.ITEM.DOGFOOD) == 1 and not g(f, M.G.BIN_DOGFOOD) and not (f.player and f.player.minish) then list(f, 0x080F30CC) end
end)
reg(0x23, 0x04, function(f) if progress(f) > 7 then list(f, 0x080F5DD0) end end)
reg(0x23, 0x06, function(f)
  if progress(f) > 4 then list(f, prop(f, 8)) end
  if not loc(f, M.L.BORLOV_92) then list(f, prop(f, 9)) else list(f, prop(f, 10)) end
end)
reg(0x20, 0x10, function(f) if g(f, M.G.WHITE_SWORD_END) then list(f, 0x080DAEE8) end end)
reg(0x20, 0x11, function(f) if g(f, M.G.WHITE_SWORD_END) then list(f, 0x080DAF80) end end)
reg(0x20, 0x12, function(f) if g(f, M.G.WHITE_SWORD_END) then list(f, 0x080DB018) end end)
reg(0x20, 0x23, function(f) if progress(f) > 8 then list(f, 0x080DB238) end end)
reg(0x25, 0x05, function(f)
  if not loc(f, 3) then list(f, 0x080D827C)
  else
    f:objects():setTileType(2, 2, 2, 118)
    f:objects():setTileType(2, 12, 2, 118)
  end
end)

-- sub_0807BB68: { type, offset } rows from a base tile position
local function patch(f, name, base, layer)
  local t = RT.t(name)
  if not t then return end
  for i = 0, #t do
    local r = t[i]
    if r then
      local pos = base + r[2]
      f:objects():setTileType(layer, pos % 64, math.floor(pos / 64), r[1] % 65536)
    end
  end
end
M.patch = patch
reg(0x2F, 0x01, function(f)
  if not loc(f, M.L.GORON_APPEAR) then f:setFlag("local", M.L.GORON_APPEAR, true) end
  local K = function(id) return f:kinstoneFused(id) end
  if K(0x2F) then list(f, 0x080D8B24) elseif K(0x2B) then list(f, 0x080D8AC4) elseif K(0x26) then list(f, 0x080D8A74)
  elseif K(0x2A) then list(f, 0x080D8A34) elseif K(0x25) then list(f, 0x080D8A04) else list(f, 0x080D89E4) end
  if K(0x25) then patch(f, "Rooms107.GORON_25", 0x7C5, 1) end
  if K(0x26) then patch(f, "Rooms107.GORON_26", 0x503, 1) end
  if K(0x2F) then patch(f, "Rooms107.GORON_2F", 0x281, 1) end
end)

function M.roomInit(f)
  local r = f.room
  if not r or f.isAux107 or (f.save and f.save.aux107) then return end
  local fn = rooms[r.area * 256 + r.room]
  if fn then fn(f) end
end

return M
