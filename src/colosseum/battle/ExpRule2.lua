-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM'S EXP RULE, WHOLE (user request: "make sure ... xp earned ... match colosseum"). Read again from start.dol
-- 0x802232F4, FROM CODE (Colosseum and Heart of Orre; XD keeps the old route in Battle19 / Held50):
--   * e = the foe's EXP yield x its level / 7. With an EXP. SHARE holder standing: half of e over the members that faced
--     the foe, half over the holders; else e over the members that faced it. Each part is cut to a whole number (at
--     least 1) BEFORE the multipliers (the port multiplied first: up to 1 point off when shared).
--   * A Lv 100 member still counts for the split and gets nothing itself.
--   * then, each cut to a whole number: LUCKY EGG x150/100, the battle kind's byte +0x11 x150/100 (set for every battle
--     kind that pays EXP), another trainer's POKeMON x150/100 (its trainer id / name are not the player's, 0x80129D64)
--     with "gained a boosted ..." (line 30004 in 30002). A snagged POKeMON takes the player's id (0x80213A78): no boost.
--     The disc's four gifts with a trainer of their own (0x80130660 / 770 / 890 / 9A0) are boosted.
--   * A Shadow POKeMON's EXP is kept back ONLY once its heart gauge is under 60 % (heart level 3 or more, 0x8011F77C);
--     before that it is lost. (The port kept all of it.)
-- OPTIONS EXP SHARE = WHOLE TEAM (battle/ExpTeam1) changes the first step only. Co-op: no boost (each game would call
-- the other player's POKeMON a stranger's, and both have to work out the same numbers).

local M = {}
M.OFF = false
M.KEEP_LEVEL = 3
M.BOOSTED = 30004
M.stats = { boosted = 0, lost = 0 }

-- the gifts' own trainers: { common text id of the name, trainer id }, by species as given (HO-OH, PIKACHU, CELEBI, PLUSLE)
M.GIFT_OT = { [353] = { 4780, 37149 }, [250] = { 4781, 10048 }, [25] = { 4782, 31121 }, [251] = { 4783, 31121 } }

-- a gift made before this rule has no trainer noted: noted now (its summary shows it too)
function M.claim(common, mem)
  if type(mem) ~= "table" or not mem.gift or mem.ot or mem.shadow or mem.purified then return end
  local g = M.GIFT_OT[mem.species] or (mem.species == 26 and M.GIFT_OT[25]) or nil
  local name = g and common and common[g[1]]
  if type(name) ~= "string" then return end
  name = name:gsub("\1.", ""):gsub("[%z\1-\31]", "")
  if name:match("%S") then mem.ot, mem.otId = name, g[2] end
end

function M.foreign(battle, m)
  if battle.coop then return false end
  local mem = m.src and m.src.member
  if not mem then return false end
  M.claim(battle.d and battle.d.common, mem)
  local PN = require("src.colosseum.PlayerName")
  local ok, name = pcall(PN.trainer, mem, PN.get())
  return ok and name ~= nil
end

local function up(m) return ((m.disp or m.hp) or 0) > 0 end
local function x150(n) return math.floor(n * 150 / 100) end

-- fought = the members that faced the foe and stand. Returns the "exp19" events, in party order
function M.events(battle, foe, fought)
  local H = require("src.colosseum.battle.Held50")
  local T1 = require("src.colosseum.battle.ExpTeam1")
  local team = T1.on(battle)
  local party = battle.b.sides[1].party
  local isIn, holds, lucky, nh = {}, {}, {}, 0
  for _, m in ipairs(fought) do isIn[m] = true end
  if not H.OFF then
    for _, m in ipairs(party) do
      local ok, h = pcall(H.effect, battle.b, m)
      if ok and up(m) then
        if h == H.H.EXP_SHARE and not team then holds[m] = true; nh = nh + 1 end
        if h == H.H.LUCKY_EGG then lucky[m] = true end
      end
    end
  end
  local e = math.floor((foe.baseExp or 60) * (foe.level or 1) / 7)
  local part, share = 0, 0
  if team then part, share = math.max(1, e), math.max(1, math.floor(e * T1.BENCH))
  else
    local half = nh > 0 and math.floor(e / 2) or e
    if #fought > 0 then part = math.max(1, math.floor(half / #fought)) end
    if nh > 0 then share = math.max(1, math.floor(half / nh)) end
  end
  local out, bench = {}, {}
  for _, m in ipairs(party) do
    local x = isIn[m] and part or 0
    if holds[m] then x = x + share end
    local mem = m.src and m.src.member
    local rest = team and not isIn[m] and up(m) and not (mem and mem.egg)
    if rest then x = share end
    if x > 0 and (m.level or 1) < 100 then
      if lucky[m] then x = x150(x) end
      x = x150(x)
      local boost = M.foreign(battle, m)
      if boost then x = x150(x); M.stats.boosted = M.stats.boosted + 1 end
      if m.heartPts and require("src.colosseum.Battle20Import").level(m.heartCounter, m.heartPts) < M.KEEP_LEVEL then
        M.stats.lost = M.stats.lost + 1
      else
        local ev = { t = "exp19", mon = m, amount = x, boost = boost or nil, team = rest or nil }
        if rest then bench[#bench + 1] = ev else out[#out + 1] = ev end
      end
    end
  end
  for _, ev in ipairs(bench) do out[#out + 1] = ev end
  return out
end

return M
