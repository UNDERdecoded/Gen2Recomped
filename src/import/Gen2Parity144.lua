-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2 IMPORT, ROUND 144: PRISM'S COMMAND CHARACTERS, READ OFF ITS OWN CODE.
--
-- Prism's PlaceNextChar sends $44-$5F through TextControlCodeJumptable, and a
-- handful of those handlers are `push de / ld de, <string> / jp
-- PlaceCommandCharacter`: they print a fixed string.  Two of them matter:
--   $54 ("#")   PlacePOKe -> "Poké" in ordinary letters (Crystal: "POKé"),
--               so every "#mon" in Prism's dialogue is "Pokémon"; the import
--               spelled all of them Crystal's way ("POKémon", 660 lines)
--   $4D <POKE>  PlacePOKE -> the two ligature tiles ($E4 $E5, small-caps
--               "PO" "Ké").  The font mapped the plain letters "PO" to the
--               first of them, so every PO in any string -- the port's own
--               "Choose a POKéMON.", POTION, a nickname -- drew the half-size
--               ligature tile.  A ligature is for READING the cartridge's own
--               bytes, never for spelling a word (the rule RomExtractorGen3
--               already applies to Emerald's PO/Ke tiles): the font no longer
--               maps a sequence to a tile only such a string prints.
-- `commandText` answers the string for a code whose handler has that shape;
-- RomExtractorGen2:textGlyph asks it for Prism codes PRISM_GLYPHS does not
-- name.  `ligatureCode` answers true for a tile only those strings print.
-- Nothing here holds cartridge data: the opcode bytes are the SM83 ISA.
local H = require("src.import.Gen2Parity133")._h
local byte, word, sym = H.byte, H.word, H.sym

local M = {}

local function isPrism(x)
  local ok, v = pcall(x.layout, x, "prismCharmap", 0)
  return ok and v ~= 0
end

-- the cartridge's own charmap (the manifest's, read from Prism's
-- macros/charmap.asm), else the source table
local function charmapOf(x)
  if x._cmdCharmap144 ~= nil then return x._cmdCharmap144 or nil end
  local m = x.manifest and x.manifest.charmap
  if type(m) == "table" and next(m) then x._cmdCharmap144 = m return m end
  local ok, t = pcall(x.readSourceTable, x, "charmap")
  x._cmdCharmap144 = ok and t or false
  return x._cmdCharmap144 or nil
end

-- { [code] = { bytes } } for every $44-$5F handler that prints a fixed string
local function commands(x)
  if x._cmd144 ~= nil then return x._cmd144 or nil end
  x._cmd144 = false
  if not isPrism(x) then return nil end
  local jt = sym(x, "TextControlCodeJumptable")
  if not jt then return nil end
  local out = {}
  for code = 0x44, 0x5F do
    local h = word(x, jt.bank or 0, jt.address + (code - 0x44) * 2)
    -- push de ($D5) / ld de, nn ($11) / jp nn ($C3)
    if h and h < 0x4000 and byte(x, 0, h) == 0xD5 and byte(x, 0, h + 1) == 0x11 and byte(x, 0, h + 4) == 0xC3 then
      local s = word(x, 0, h + 2)
      if s and s < 0x4000 then
        local raw = {}
        for i = 0, 15 do
          local b = byte(x, 0, s + i)
          if b == nil or b == 0x50 then break end
          raw[#raw + 1] = b
        end
        if #raw > 0 then out[code] = raw end
      end
    end
  end
  if next(out) then x._cmd144 = out end
  return x._cmd144 or nil
end
M._commands = commands

-- the string a command character prints (printable codes only), or nil
function M.commandText(x, value)
  if type(x) ~= "table" or type(value) ~= "number" then return nil end
  x._cmdText144 = x._cmdText144 or {}
  local hit = x._cmdText144[value]
  if hit ~= nil then return hit or nil end
  x._cmdText144[value] = false
  local C = commands(x)
  local raw = C and C[value]
  if not raw then return nil end
  local cm = charmapOf(x)
  local parts = {}
  for _, b in ipairs(raw) do
    if b < 0x60 then return nil end
    local ok, g = pcall(x.textGlyph, x, cm or nil, b)
    if not ok or type(g) ~= "string" or g:find("{", 1, true) then return nil end
    parts[#parts + 1] = g
  end
  local s = table.concat(parts)
  -- a string that spells a multi-letter tile ("PO", "KE") is a ligature run,
  -- not letters: leave that code to PRISM_GLYPHS / the Crystal default
  for _, b in ipairs(raw) do
    local g = (cm or {})[tostring(b)]
    if type(g) == "string" and #g >= 2 and g:match("^%u%u$") then return nil end
  end
  x._cmdText144[value] = s
  return s
end

-- true for a tile only a command character's ligature string prints
function M.ligatureCode(x, code)
  local C = type(x) == "table" and commands(x)
  if not C then return false end
  local cm = charmapOf(x)
  for _, raw in pairs(C) do
    for _, b in ipairs(raw) do
      if b == code then
        local g = (cm or {})[tostring(b)]
        if type(g) == "string" and g:match("^%u%u$") then return true end
      end
    end
  end
  return false
end

-- ------------------------------------------------------------ prismMart144
-- Prism's buy screens (Mart_PlaceMoneyTopRight and the arcade's
-- PlaceArcadeTicketsTopRight both end in PlaceItemQuantityTopLeft): no "BUY"
-- title -- a top-left box (its MenuHeader's corners) holding the VWF line it
-- prints ("Pack x"), and Mart_UpdateItemDescription's PrintNum of the pack's
-- count of the highlighted item (its cell, digits).  `signless`: the Battle
-- Arcade sets the flag SelectQuantityToBuy_CustomPrice tests before PrintNum
-- (`ld a, 1 / ld [flag], a` in BattleArcadeExchangeCorner), which drops the
-- money sign from the quantity box's total -- tickets, not money.
local function tilemapBase(x)
  local s = sym(x, "wTilemap", "wTileMap")
  if s then return s.address end
  for _, n in ipairs({ "ClearTileMapNoDelay", "ClearTilemapNoDelay", "ClearTileMap", "ClearTilemap" }) do
    local c = sym(x, n)
    for p = c and c.address or 0, c and c.address + 12 or -1 do
      if byte(x, c.bank, p) == 0x21 then
        for q = p + 3, p + 6 do
          if byte(x, c.bank, q) == 0x01 and word(x, c.bank, q + 1) == 360 then return word(x, c.bank, p + 1) end
        end
      end
    end
  end
  return nil
end

local function prismMart(x)
  if not isPrism(x) then return nil end
  local out = {}
  local tl = sym(x, "PlaceItemQuantityTopLeft")
  if tl then
    for p = tl.address, tl.address + 40 do
      local op = byte(x, tl.bank, p)
      if op == 0x21 and not out.box then
        local h = word(x, tl.bank, p + 1)
        if h and h >= 0x4000 then
          local y1, x1, y2, x2 = byte(x, tl.bank, h + 1), byte(x, tl.bank, h + 2), byte(x, tl.bank, h + 3), byte(x, tl.bank, h + 4)
          if y1 and x2 and x2 < 20 and y2 < 18 then out.box = { x1 = x1, y1 = y1, x2 = x2, y2 = y2 } end
        end
      elseif op == 0x11 and out.box and byte(x, tl.bank, p + 3) == 0x19 and not out.labelAt then
        -- the label's cells: MenuBoxCoord2Tile + de (`ld de, n / add hl, de`)
        local n = word(x, tl.bank, p + 1)
        if n then out.labelAt = { dx = n % 20, dy = math.floor(n / 20) } end
      elseif op == 0x11 and out.box and not out.label then
        -- ld de, <string> ... jp PlaceVWFString
        local sp = word(x, tl.bank, p + 1)
        local okC, cm = pcall(charmapOf, x)
        local parts = {}
        for i = 0, 15 do
          local b = sp and byte(x, tl.bank, sp + i)
          if not b or b == 0x50 then break end
          local ok, g = pcall(x.textGlyph, x, okC and cm or nil, b)
          if ok and type(g) == "string" then parts[#parts + 1] = g end
        end
        if #parts > 0 then out.label = table.concat(parts) end
      end
    end
  end
  local ud = sym(x, "Mart_UpdateItemDescription")
  local base = tilemapBase(x)
  if ud and base then
    for p = ud.address, ud.address + 80 do
      if byte(x, ud.bank, p) == 0x21 and byte(x, ud.bank, p + 3) == 0x01 then
        local v = word(x, ud.bank, p + 1)
        local bcv = word(x, ud.bank, p + 4)
        if v and v >= base and v < base + 360 and bcv then
          out.count = { col = (v - base) % 20, row = math.floor((v - base) / 20), digits = bcv % 256, bytes = math.floor(bcv / 256) % 16 }
          break
        end
      end
    end
  end
  local ex = sym(x, "BattleArcadeExchangeCorner")
  local qb = sym(x, "SelectQuantityToBuy_CustomPrice")
  if ex and qb and byte(x, ex.bank, ex.address) == 0x3E and byte(x, ex.bank, ex.address + 1) ~= 0
     and byte(x, ex.bank, ex.address + 2) == 0xEA then
    local flag = word(x, ex.bank, ex.address + 3)
    for p = qb.address, qb.address + 120 do
      if byte(x, qb.bank, p) == 0xFA and word(x, qb.bank, p + 1) == flag then out.signless = true break end
    end
  end
  if not (out.box and out.label) then return nil end
  return out
end
M._prismMart = prismMart

function M.register(T)
  T.readers.prismMart144 = prismMart
end

return M
