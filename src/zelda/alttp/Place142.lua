-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 142: WHEN THE SAVED PLACE IS RECORDED (Death141's recorder checked
-- against the cartridge's callers).
--
-- Traced on the GBA: the place copy 0x080BDE8C has three callers: the save
-- (0x080BE204), the starting-point setter 0x080BE9A0 (`bl` 0x080BE9AA: the
-- uncle / Sanctuary / rescue sprites that change which_starting_point) and
-- 0x080BE9C8, which skips the copy when the room (+0x9DA, the literal of
-- 0x080BE9CC) is `cmp r0, #0` (0x080BE9D2) and the area (+0x9DA - `subs r1,
-- #n` 0x080BE9D6) is `cmp r0, #n` (0x080BE9DC), else copies and sets +0x16AC.
-- 0x080BE9C8's callers are all overworld module ends (0x08073490 /
-- 0x08073496 / 0x08073572 / 0x080736EE / 0x08073C5A: the area / exit ends;
-- 0x080B33A6): none of them runs when Link goes indoors.
-- Found: Death141's recorder (r141) also recorded an interior's entrance when
-- Link walked in from outdoors (OURS there), and took the pyramid area with
-- room 0.
-- Now: going indoors keeps the last outdoor place (the house / cave deaths'
-- "Start From Saved Place" goes back out where Link last arrived, as the
-- copy's callers allow); an area entry with room 0 in the compared area is
-- not recorded. The save's and the starting points' places are Start140 /
-- Death141's as before.

local M = { NAME = "place142" }

M.SITES = { rec = 0x080BE9C8, roomLit = 0x080BE9CC, roomCmp = 0x080BE9D2, areaSub = 0x080BE9D6, areaCmp = 0x080BE9DC,
            copyCall = 0x080BE9E0, copy = 0x080BDE8C, spCall = 0x080BE9AA, saveCall = 0x080BE204,
            callers = { 0x08073490, 0x08073496, 0x08073572, 0x080736EE, 0x08073C5A, 0x080B33A6 } }

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit, blTarget = F.imm8, F.lit, F.blTarget

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local t = {}
  local ok = lit(rom, S.roomLit) == 0x9DA and imm8(rom, S.roomCmp, 0xF800, 0x2800) == 0
  local sub = imm8(rom, S.areaSub, 0xF800, 0x3800)
  t.area = imm8(rom, S.areaCmp, 0xF800, 0x2800)
  ok = ok and sub and t.area and blTarget(rom, S.copyCall) == S.copy and blTarget(rom, S.spCall) == S.copy
    and blTarget(rom, S.saveCall) == S.copy
  if ok then for _, a in ipairs(S.callers) do if blTarget(rom, a) ~= S.rec then ok = false end end end
  if check then check(ok == true, "place142: the place recorder's skip rule / callers (literal / compares / calls checked)") end
  if not ok then return {} end
  t.ok = true
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T

-- after Death141.track: undo an interior entrance record; skip the compared area with room 0
function M.after(game, t, before, beforeKey)
  local pl = game.place141
  if pl == before then return false end
  if pl and pl.from == "entrance" then
    game.place141, game.place141Key = before, beforeKey
    game.places142Kept = (game.places142Kept or 0) + 1
    return true
  end
  if pl and pl.from == "area" and game.area and game.area.parent == t.area and (game.room142 or -1) == 0 then
    game.place141 = before
    game.places142Skipped = (game.places142Skipped or 0) + 1
    return true
  end
  return false
end

function M.install(G)
  if G.place142Installed then return end
  G.place142Installed = true
  local D = require("src.zelda.alttp.Death141")
  local tr0 = D.track
  D.track = function(game, ...)
    local t = not M.disabled and T(game)
    if not t then return tr0(game, ...) end
    if game.state == "room" and game.interior then game.room142 = game.interior.room end
    local before, bk = game.place141, game.place141Key
    local r = tr0(game, ...)
    M.after(game, t, before, bk)
    return r
  end
end

return M
