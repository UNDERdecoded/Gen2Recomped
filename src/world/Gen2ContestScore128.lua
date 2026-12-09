-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 128: POLISHED CRYSTAL'S ContestScore.
--
-- BugContest.score is Crystal's ContestScore (04:$7900).  Polished's
-- (src/import/Gen2Parity128.lua score128) keeps the stat terms -- 4x max HP,
-- the other five stats, current HP / 8, +1 for a held item, every one the
-- low byte through the 16-bit .AddContestStat -- and replaces the rest:
--
--   .AddDVBonus   `and BIT / ret nz / ld a, b / add a, c`, once per DV
--                 nibble of its three DV bytes (six): each DV with that bit
--                 CLEAR adds `bonus`; the sum goes in as one more stat
--   shiny         `and MASK / jr z / ld a, n`: a shiny adds n
--
-- Gold, Silver and Crystal answer nil here and keep BugContest.score's own
-- formula.  Nothing here holds cartridge data.
local M = {}

local function rules()
  local D = package.loaded["src.core.Data"]
  local f = type(D) == "table" and D.field
  local bc = type(f) == "table" and f.gen2BugContest
  local s = type(bc) == "table" and bc.score128
  if type(s) == "table" and s.kind == "nibbles" then return s end
  return nil
end

local function low(v) return (math.floor(tonumber(v) or 0)) % 256 end

-- the score, or nil for a cartridge whose ContestScore is Crystal's
function M.score(mon, R)
  R = R or rules()
  if not R or type(mon) ~= "table" then return nil end
  local stats = mon.stats or mon
  local total = 4 * low(mon.maxHp or mon.maxHP or stats.hp)
  total = total + low(stats.attack) + low(stats.defense) + low(stats.speed)
    + low(stats.spatk or stats.special) + low(stats.spdef or stats.special)
  -- the six DVs, in the order the routine reads them (HP/Atk, Def/Spe,
  -- SAt/SDf; low nibble first -- the order does not change the sum)
  local dvs = mon.dvs or {}
  local okP, PS = pcall(require, "src.pokemon.Gen2PolishedStats")
  if okP and PS.dvsOf then dvs = PS.dvsOf(dvs) end
  local keys = { "attack", "hp", "speed", "defense", "spdef", "spatk" }
  local bonus = 0
  local bit = tonumber(R.bit) or 8
  for i = 1, math.min(#keys, tonumber(R.nibbles) or 6) do
    local v = (tonumber(dvs[keys[i]]) or 0) % 16
    if math.floor(v / bit) % 2 == 0 then bonus = (bonus + (tonumber(R.bonus) or 0)) % 256 end
  end
  total = total + bonus
  total = total + math.floor(low(mon.hp) / 8)
  if R.shinyBonus and require("src.pokemon.Pokemon").isShiny(mon) then
    total = total + R.shinyBonus
  end
  if mon.item and mon.item ~= "" then total = total + 1 end
  return total % 65536
end

return M
