-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- A move's description as the TM/HM pocket prints it (round 116).
--
-- TMHM_ShowTMMoveDescription puts the hovered machine's move into wCurMove
-- and calls PrintMoveDesc: `ld hl, MoveDescriptions / ld a, [move] / dec a /
-- add hl, bc` twice -- a dw pointer per move, into the same bank -- then the
-- string printer (PlaceString on Polished Crystal, PlaceText on Prism, whose
-- strings are TX_COMPRESSED).  decodeGen2TextAt already reads both formats.
--
-- Used for the machine items the importer synthesises (Prism and Polished
-- number their machines outside the item space, so those items carry no
-- ItemDescriptions row and the pack's box fell back to the money line).  The
-- pointer table is found through PrintMoveDesc's own `ld hl, n` so a build
-- that moved it still reads right.  Nothing here holds cartridge data.
local M = {}

local function tableOf(x)
  local sym = x:symbol("MoveDescriptions")
  local fn = x:symbol("PrintMoveDesc")
  if fn then
    -- push hl / ld hl, MoveDescriptions
    for at = fn.address, fn.address + 4 do
      if x.rom:byte(fn.bank, at) == 0x21 then
        local w = x.rom:word(fn.bank, at + 1)
        if sym and sym.bank == fn.bank and w ~= sym.address then return nil end
        return { bank = fn.bank, address = w }
      end
    end
  end
  return sym
end

local function moveIndex(x, key)
  if type(key) == "number" then return key end
  if x._moveIndexByKey == nil then
    local map = {}
    local ok, byIndex = pcall(x.gen2MoveIdsByIndex, x)
    if ok and type(byIndex) == "table" then
      for i, k in pairs(byIndex) do if type(i) == "number" then map[k] = i end end
    end
    x._moveIndexByKey = map
  end
  return x._moveIndexByKey[key] or tonumber(tostring(key):match("^MOVE_(%d+)$"))
end

function M.get(x, move)
  local n = moveIndex(x, move)
  if not (n and n >= 1 and n <= 255 and x.rom) then return nil end
  x._moveDescriptions = x._moveDescriptions or {}
  local memo = x._moveDescriptions
  if memo[n] ~= nil then return memo[n] or nil end
  memo[n] = false
  local t = tableOf(x)
  if not t then return nil end
  x._moveDescCharmap = x._moveDescCharmap
    or (function() local ok, c = pcall(x.readSourceTable, x, "charmap") return ok and c or false end)()
  local ok, text = pcall(function()
    local address = x.rom:word(t.bank, t.address + (n - 1) * 2)
    if address < 0x4000 or address >= 0x8000 then return nil end
    local s = x:decodeGen2TextAt(t.bank, address, x._moveDescCharmap or nil, false)
    if type(s) ~= "string" then return nil end
    s = s:gsub("%s+$", "")
    if s == "" or s:match("^%s*$") then return nil end
    return s
  end)
  if ok and text then memo[n] = text end
  return memo[n] or nil
end

return M
