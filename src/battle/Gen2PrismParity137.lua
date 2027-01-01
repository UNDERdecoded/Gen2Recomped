-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON PRISM, ROUND 137: what round 136's damage run still left out.
--
--   GUARD        In Pokemon-only mode (the engine flag LoadBattleMenu tests;
--                Script_startpokeonly sets it) the battle menu reads Fight /
--                Team / Guard / Run.  Guard sets a substatus bit and goes on
--                to the move menu; the guarding side moves first
--                (DetermineMoveOrder), its turn is only the guard line
--                (CheckPlayerTurn), and BattleCommand_DamageVariation steps
--                the damage exponent down once on any non-critical hit while
--                the bit is set (half damage).  The bit goes after the
--                enemy's turn.
--   badge types  DoBadgeTypeBoosts: the player's own moves (not link, not
--                the special battle types) gain 1% per owned badge whose row
--                in the cartridge's table is the move's type: modifiers x
--                (base + n) / 100.
--   confusion    HitConfusion runs HitSelfInConfusion (power 40, the user's
--                own attack and defence -- its OWN screen -- Light Ball,
--                PhysicalAbilityModifiers, the user's Eviolite, Metal Powder
--                read off the foe), then BattleCommand_DamageCalc with the
--                percentage put back to 100 and no DamageVariation: the
--                random byte stays ResetDamage's zero.
--   crit stats   CheckCriticalDiscardStatBoosts on a critical hit: a LOWERED
--                attack is swapped for the unboosted stat (no stage, no badge,
--                no burn), a RAISED defence for the unboosted one.
-- Every number and line is field.gen2RomTables.prism137
-- (src/import/Gen2Parity137.lua).  Nothing here holds cartridge data.
local M = {}

M.MODE_FLAG = "PRISM_POKEONLY_MODE137" -- the port's name for the engine flag

local function dataOf(data)
  if data then return data end
  local D = package.loaded["src.core.Data"]
  if type(D) == "table" and D.field then return D end
  local G = package.loaded["src.core.Game"]
  return type(G) == "table" and G.data or nil
end

function M.tables(data)
  local P = require("src.battle.Gen2PrismAbilities133")
  if not P.isPrism() then return nil end
  data = dataOf(data)
  local f = data and data.field
  local t = f and f.gen2RomTables and f.gen2RomTables.prism137
  return type(t) == "table" and t or nil
end

-- --------------------------------------------------------------- GUARD
function M.guardMode(battle)
  local T = battle and M.tables(battle.data)
  if not (T and T.guard and T.guard.menu) then return false end
  if battle.linkRole or battle.safari or battle.bugContest or battle:isDouble() then return false end
  local save = battle.game and battle.game.save
  -- round 138: the flag LoadBattleMenu reads is the maps' own `setflag`
  -- (ENGINE_POKEMON_MODE; src/script/Gen2PokeOnly138.lua)
  local okP, on = pcall(require("src.script.Gen2PokeOnly138").active, battle.data, save)
  if okP and on then return true end
  return save and save.flags and save.flags[M.MODE_FLAG] and true or false
end

-- BattleMenu_PackOrGuard: the third item sets the bit and opens FIGHT
function M.chooseGuard(battle)
  if not M.guardMode(battle) then return false end
  local acting = battle.player
  if not acting then return false end
  acting.prismGuard137 = true
  return true
end

-- CheckPlayerTurn's guard arm: the line, and no move
function M.guardTurn(battle, user)
  if not (user and user.prismGuard137 and user == battle.player) then return false end
  local T = M.tables(battle.data)
  local line = T and T.guard and T.guard.line
  local name = user.name or "?"
  if line then
    line = line:gsub("{USER}", name):gsub("{TARGET}", name)
  else
    line = require("src.core.Strings")("%s's\nguarding itself!", name)
  end
  battle:sayNext(line)
  return true
end

-- DamageVariation: how far the exponent steps down for this hit
function M.guardSteps(data, defender, crit)
  local T = M.tables(data)
  if not (T and T.guard and T.guard.halves) then return 0 end
  if crit or not (defender and defender.prismGuard137) then return 0 end
  return 1
end

-- DetermineMoveOrder: a guarding player goes first
function M.guardFirst(battle)
  local T = battle and M.tables(battle.data)
  return (T and T.guard and T.guard.first and battle.player and battle.player.prismGuard137) and true or false
end

-- the bit goes after the enemy's turn
function M.endTurn(battle)
  if battle and battle.player then battle.player.prismGuard137 = nil end
end

-- the Pokemon-only battle menu (PokemonOnlyModeBattleMenuHeader)
function M.drawMenu(battle, col, row)
  local Font = require("src.render.Font")
  local T = M.tables(battle.data)
  local m = T.guard.menu
  Font.drawBox(m.x1, m.y1, m.x2 - m.x1 + 1, m.y2 - m.y1 + 1)
  love.graphics.setColor(0, 0, 0, 1)
  local sp = m.spacing or 6
  local L = m.labels or {}
  -- the 2D menu: text from x1 + 2 on rows y1 + 2 and y1 + 4, the second
  -- column `spacing` further, the cursor one cell left of each
  local x0, y0 = m.x1 + 2, m.y1 + 2
  local cells = { { x0, y0 }, { x0 + sp, y0 }, { x0, y0 + 2 }, { x0 + sp, y0 + 2 } }
  for i = 1, 4 do
    if L[i] then Font.draw(L[i], cells[i][1] * 8, cells[i][2] * 8) end
  end
  local c = cells[row * 2 + col + 1]
  Font.drawCode(0xED, (c[1] - 1) * 8, c[2] * 8)
  love.graphics.setColor(1, 1, 1, 1)
end

-- ------------------------------------------------------------ badge types
local function playerSave(opts)
  local b = opts and opts.battle137
  return b and b.game and b.game.save or nil, b
end

-- DoBadgeTypeBoosts' factor for this hit, or nil
function M.badgeFactor(data, attacker, move, opts)
  local T = M.tables(data)
  local B = T and T.badges
  if not (B and B.types and attacker and attacker.isPlayer and move) then return nil end
  local save, battle = playerSave(opts)
  if not save then return nil end
  if battle and (battle.linkRole or battle.towerBattle) then return nil end
  -- round 138: wInBattleTowerBattle's mask -- the Battle Tower's bit (and the
  -- arcade's) skip the boost, a mirror battle's does not (prism138.tower)
  local TW = (function()
    local d = dataOf(data)
    local f = d and d.field
    local p = f and f.gen2RomTables and f.gen2RomTables.prism138
    return p and p.tower
  end)()
  if battle and battle.battleTower and (not TW or TW.tower) then return nil end
  if battle and battle.prismArcade and TW and TW.arcade then return nil end
  local Badges = require("src.inventory.Badges")
  local list = Badges.list(data)
  local A = require("src.battle.Abilities")
  local want = A.normalizeType(move.type)
  local n = 0
  for i, row in ipairs(B.types) do
    local entry = list[i]
    if entry and row.name and A.normalizeType(row.name) == want and Badges.has(save, entry) then n = n + 1 end
  end
  if n == 0 then return nil end
  return (B.base or 100) + n, (B.den or 100)
end

-- ------------------------------------------------------------ crit stats
function M.critStats(c, atk, dfn)
  if not (c and c.crit and M.tables(c.opts and c.opts.data)) then return atk, dfn end
  local Damage = require("src.battle.Damage")
  local a, d = c.attacker, c.defender
  if Damage.stageOf(a, c.atkStat) < 0 and a.curStats and a.curStats[c.atkStat] then
    atk = math.max(1, a.curStats[c.atkStat])
  end
  if Damage.stageOf(d, c.defStat) > 0 and d.curStats and d.curStats[c.defStat] then
    dfn = math.max(1, d.curStats[c.defStat])
  end
  return atk, dfn
end

-- ------------------------------------------------------------ confusion
local function itemIndex(data, mon)
  local id = mon and (mon.item or mon.heldItem)
  local def = id and data and data.items and data.items[id]
  return def and tonumber(def.index) or nil
end

local function speciesIndex(data, mon)
  local def = mon and data and data.pokemon and data.pokemon[mon.species]
  return def and tonumber(def.index) or nil
end

-- Damage.compute's typeless seam: the self-hit's damage, or nil
function M.confusion(c)
  local opts = c.opts or {}
  local data = dataOf(opts.data)
  local T = M.tables(data)
  local C = T and T.confusion
  local R136 = require("src.battle.Gen2PrismDamage136")
  local D = R136.tables(data)
  if not (C and D) then return nil end
  local user, foe = c.attacker, opts.screens
  if not (user and user.mon) then return nil end
  local A = require("src.battle.Abilities")
  local atk, dfn = math.max(1, c.atk or 1), math.max(1, c.dfn or 1)
  -- the user's OWN Reflect, not the foe's (Damage.compute put the foe's in)
  if foe and foe.reflect then dfn = math.max(1, math.floor(dfn / 2)) end
  if C.ownScreen and user.reflect then dfn = dfn * 2 end
  local atkMods, defMods = 0, 0
  local move = c.move
  -- PhysicalAbilityModifiers: the user's attack abilities, the FOE's defence ones
  local an, ad = A.attackMultiplier(user, move, false)
  if an == 2 and ad == 1 then atk = atk * 2 elseif an == 3 and ad == 2 then atkMods = atkMods + 1 end
  if foe then
    local dn, dd = A.defenceMultiplier(foe, move, false)
    if dn == 3 and dd == 2 then defMods = defMods + 1 end
  end
  -- LightBallBoost: the user's species and item
  local LB = D.lightBall
  if LB and speciesIndex(data, user.mon) == LB.species and itemIndex(data, user.mon) == LB.item then atk = atk * 2 end
  -- CheckEviolite on the user (SwitchTurn around it)
  if D.eviolite and itemIndex(data, user.mon) == D.eviolite then
    local def = data.pokemon and data.pokemon[user.mon.species]
    if def and type(def.evolutions) == "table" and #def.evolutions > 0 then defMods = defMods + 1 end
  end
  -- DittoMetalPowder: the opponent's species and item
  local MP = D.metalPowder
  if MP and foe and foe.mon and speciesIndex(data, foe.mon) == MP.species and itemIndex(data, foe.mon) == MP.item then
    dfn = dfn * 2
  end
  local st = {
    level = user.mon.level, pnum = tonumber(C.power) or 40, pden = 1, atk = atk, def = dfn,
    pct = tonumber(C.pct) or 100, atkMods = atkMods, defMods = defMods, critCount = 0,
    exp = 0, rnd = 0, modN = 1, modD = 1,
  }
  M.last = st
  local d, why = R136.run(D, st)
  if not d then
    print("[prism137] " .. tostring(why))
    return nil
  end
  return math.max(1, d)
end

return M
