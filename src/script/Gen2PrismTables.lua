-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- Prism's halfword-addressed tables and the inline asm blocks around them, at
-- run time.  The bytes come from the player's own ROM (RomExtractorGen2
-- gen2ResolveHalfwordData / gen2DynamicMenu / gen2AsmResume); this module only
-- holds the rules for reading them.
--
-- The shape, from MagnetTrainOrMinecartScript (one script, five stations and
-- three minecart lines, each guard handing it its own table):
--
--   writehalfword <table>          the table (ctx.g2HalfwordRef)
--   loadarray -1, 0                ...becomes the current array
--   readarrayhalfword 0            a field: the station's map list
--   isinarray wMapGroup, -1, ..    which entry is THIS map -> var
--   <asm>                          park it, build the destination list
--   readarrayhalfword 2 / writetext -1         "Where to?"
--   readarrayhalfword 4 / loadmenudata -1      a DYNAMIC menu over that list
--   verticalmenu                   var = the chosen destination (B = $FF)
--   readarrayhalfword 6 / scall -1             the fare / PASS check
--   readarrayhalfword 8 / playmusic -1
--   ... callasm -1 (the ride), loadarray -1, 4 / warp from the map list
--   readarrayhalfword $0D / jump -1            the arrival script
--
-- Every `-1` operand above was dropped before this module: the guard said
-- nothing and the minecarts never ran.

local Commands = require("src.script.Commands")
local Logger = require("src.core.Logger")

local M = {}

local HALFWORD = "<halfwordvar>"

local function setVar(ctx, value)
  value = value or 0
  ctx.g2Var = value
  ctx.lastCheck = value ~= 0
end

local function wram(ctx)
  local save = ctx.save
  if not save then return nil end
  save.g2Wram = save.g2Wram or {}
  return save.g2Wram
end

-- registry key of the map whose (group, number) the cartridge uses
function M.mapByGroupNumber(ctx, group, number)
  local maps = ctx.game and ctx.game.data and ctx.game.data.maps or {}
  for id, def in pairs(maps) do
    if type(def) == "table" and def.group == group and def.number == number then
      return id
    end
  end
  return nil
end

-- `loadarray -1, <size>`: the table the halfword variable points at.  A
-- singular array (size 0) reads entry 0; otherwise the entry is the script
-- variable, as Script_loadarray does.
function Commands.g2_loadarray_halfword(ctx, size)
  local ref = ctx.g2HalfwordRef
  if type(ref) == "table" and ref.array and not ref.bytes then ref = ref.array end
  if type(ref) ~= "table" or type(ref.bytes) ~= "table" then
    ctx.g2Array = nil
    return
  end
  size = tonumber(size) or 0
  ctx.g2Array = ref
  ctx.g2ArraySize = size
  ctx.g2ArrayEntry = size > 0 and (ctx.g2Var or 0) or 0
end

-- Script_pusharray / poparray: save and restore the whole array state, so a
-- nested table read (the map list inside the station table) can come back.
function Commands.g2_pusharray(ctx)
  ctx.g2ArrayStack = ctx.g2ArrayStack or {}
  local st = ctx.g2ArrayStack
  st[#st + 1] = { ctx.g2Array, ctx.g2ArraySize, ctx.g2ArrayEntry }
end

function Commands.g2_poparray(ctx)
  local st = ctx.g2ArrayStack
  local top = st and #st > 0 and table.remove(st) or nil
  if not top then return end
  ctx.g2Array, ctx.g2ArraySize, ctx.g2ArrayEntry = top[1], top[2], top[3]
end

-- `loadmenudata -1`.  A static header the extractor read as labels; a dynamic
-- one is built from the WRAM list (`db count, values..., -1`) the asm block
-- filled, each value naming a row out of the names table.
function Commands.g2_loadmenu_halfword(ctx)
  local ref = ctx.g2HalfwordRef
  local menu = type(ref) == "table" and ref.menu or nil
  if type(menu) ~= "table" then
    ctx.g2Menu = nil
    Logger.warn("gen2 script: loadmenudata -1 has no resolved menu")
    return
  end
  if not menu.dynamic then
    ctx.g2Menu = menu
    return
  end
  local mem = wram(ctx) or {}
  local list = tonumber(menu.dynamic)
  local count = mem[list] or 0
  local items, values = {}, {}
  for i = 1, math.min(count, 16) do
    local v = mem[list + i]
    if v == nil or v == 0xFF then break end
    local name = menu.names and menu.names[v + 1]
    if name then
      items[#items + 1] = name
      values[#values + 1] = v
    end
  end
  if #items == 0 then
    ctx.g2Menu = nil
    Logger.warn("gen2 script: dynamic menu list at %04X is empty", list or 0)
    return
  end
  items.values = values
  items.default = menu.default
  ctx.g2Menu = items
end

-- `jump -1` / the jump half of `scall -1`: the runner jumps to the label this
-- returns (the VM compiled every candidate into the same row list).
function Commands.g2_jump_halfword(ctx)
  local ref = ctx.g2HalfwordRef
  local label = type(ref) == "table" and ref.script or nil
  if type(label) == "string" and label ~= "" then return label end
end

-- Script_isinarray: compare <cmp> bytes at the WRAM operand against each of
-- <count> entries <stride> apart; the variable becomes the matching index or
-- $FF.  wMapGroup is answered from the map the player is standing in.
function Commands.g2_isinarray(ctx, addr, tbl, packed, count, what)
  if tbl == HALFWORD then
    local ref = ctx.g2HalfwordRef
    tbl = type(ref) == "table" and (ref.array or (ref.bytes and ref)) or nil
  end
  local bytes = type(tbl) == "table" and tbl.bytes or nil
  packed = tonumber(packed) or 0
  local stride, cmpLen = packed % 16, math.floor(packed / 16) % 16
  count = tonumber(count) or 0
  if not bytes or stride == 0 or cmpLen == 0 then setVar(ctx, 0xFF) return end
  local want = {}
  if what == "map" then
    local def = ctx.overworld and ctx.overworld.map and ctx.overworld.map.def
    if not def then setVar(ctx, 0xFF) return end
    want = { def.group, def.number }
  else
    local mem = wram(ctx) or {}
    for i = 0, cmpLen - 1 do want[i + 1] = mem[(tonumber(addr) or 0) + i] or 0 end
  end
  for entry = 0, count - 1 do
    local base = entry * stride
    local match = true
    for i = 1, cmpLen do
      if bytes[base + i] ~= want[i] then match = false break end
    end
    if match then setVar(ctx, entry) return end
  end
  setVar(ctx, 0xFF)
end

-- `playmusic -1`: the music id the table field holds
function Commands.g2_music_halfword(ctx)
  if Commands.g2_music then return Commands.g2_music(ctx, ctx.g2HalfwordVar) end
end

-- `callasm -1`: a far routine named by the table.  The rides themselves
-- (MagnetTrainAnimation, the minecart's) are presentation the port draws with
-- its own warp transition; anything else is named in the log.
local FAR_ROUTINES = {
  MagnetTrainAnimation = function() end,
}
local warnedFar = {}
function Commands.g2_callasm_halfword(ctx)
  local ref = ctx.g2HalfwordRef
  local name = type(ref) == "table" and ref.asm or nil
  local run = name and FAR_ROUTINES[name]
  if run then return run(ctx) end
  local key = tostring(name)
  if not warnedFar[key] then
    warnedFar[key] = true
    Logger.warn("gen2 script: callasm -1 to %s is not ported", key)
  end
end

-- An inline asm block the port has no handler for.  The script around it
-- still runs (the extractor resumed decoding after it); say which, once.
local warnedBlock = {}
function Commands.g2_asm_block(ctx, addr)
  local key = tostring(addr)
  if not warnedBlock[key] then
    warnedBlock[key] = true
    Logger.warn("gen2 script: inline asm block %s is not ported (skipped)", key)
  end
end

-- MagnetTrainOrMinecartScript's block (12:$4550):
--   ldh a, [hScriptVar] / ld [wD0BF], a / ld b, a     -- the station we're in
--   ld hl, wD03E / ld a, 4 / ld [hli], a              -- four rows
--   c = 0..4, skipping b: ld [hli], a                 -- every other entry
--   ld [hl], -1 / xor a / ld [wCF76], a               -- end, cursor reset
-- The list's last value (4) is the names table's CANCEL row.
local STATION_CURRENT, STATION_LIST, MENU_CURSOR = 0xD0BF, 0xD03E, 0xCF76
local STATION_ROWS, STATION_VALUES = 4, 5
function Commands.g2_station_menu_list(ctx)
  local mem = wram(ctx)
  if not mem then return end
  local here = ctx.g2Var or 0
  mem[STATION_CURRENT] = here
  mem[STATION_LIST] = STATION_ROWS
  local at = STATION_LIST + 1
  for value = 0, STATION_VALUES - 1 do
    if value ~= here then
      mem[at] = value
      at = at + 1
    end
  end
  mem[at] = 0xFF
  mem[MENU_CURSOR] = 0
end

-- TradeScript's block (25:$70D1): NPCTrade with the trade index the script
-- variable holds (the object's PERSONTYPE_JUMPSTD parameter)
function Commands.g2_trade_var(ctx)
  if Commands.g2_trade then return Commands.g2_trade(ctx, ctx.g2Var or 0) end
end

return M
