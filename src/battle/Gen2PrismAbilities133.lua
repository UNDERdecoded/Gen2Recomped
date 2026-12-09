-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON PRISM'S ABILITIES (round 133).  Prism only; every entry point
-- answers nil off Prism or on a cache from before prism-parity133-v1.
--
-- WHICH ABILITY.  Each species has two (GetMonAbilities' rows,
-- field.gen2RomTables.prismAbilities133.species).  A party or wild mon takes
-- the second when the number of set bits in its two DV bytes is odd
-- (CalcMonAbility: CountSetBits / rra / jr nc).  A trainer's mon -- and a
-- link foe, which the cartridge also runs in trainer mode -- runs
-- CalcTrainerMonAbility: eight bytes (species, class, level, trainer id,
-- the OT mon index and party count, the two DV bytes, the first move) put
-- through StableRandom five times, bit 0 of the answer picking the slot.
-- That routine's own instructions are in the import cache and
-- src/core/Sm83Lite133.lua runs them, so the answer is the cartridge's.
--
-- WHAT IT IS CALLED.  The ROM's AbilityNames, slugged the way
-- src/battle/Abilities.lua keys its rules (Gen2PolishedAbilityHooks.slug), so
-- that file's rules apply where Prism's code does the same thing.
--
-- WHERE PRISM DIFFERS -- tables read off its own routines, applied by
-- src/battle/Gen2Abilities133.lua at BattleState's ability seams:
--   contact   ContactAbilityEffect: 30% (BattleRandomPercentage < k), the
--             one ability that never rolls (Aftermath: a quarter of the
--             attacker's max HP when the holder faints), Effect Spore's
--             cut points, the status lines that name the ability
--   immunity  GetAbilityDamageModifier's rows: none (Levitate, Soundproof on
--             sound moves, Lightningrod, Motor Drive, Volt / Water Absorb,
--             Flash Fire) or half (Heatproof, Thick Fat) -- the half on the
--             matchup, not Hoenn's halved attack stat
--   absorbs   CheckAbilityImmunities: Volt / Water Absorb a quarter back,
--             Motor Drive +1 Speed, Lightningrod +1 Sp. Atk, Flash Fire
--   entrance  CheckAbilityOnMonEntrance's rows: Intimidate, Frisk, Download,
--             Trace, Pressure / Mold Breaker / Air Lock lines, the four
--             weather setters (five turns, eight with the matching rock --
--             not Hoenn's permanent weather), Natural Cure on the way IN
--   end turn  EndTurn_Abilities: Speed Boost with the ability's line
--   pinch     InAPinchBoost's rows and fraction (Abilities.lua agrees)
local Sm83 = require("src.core.Sm83Lite133")

local M = {}

local function isPrism()
  local ok, GV = pcall(require, "src.core.GameVersion")
  return ok and GV.get and GV.get() == "prism" or false
end
M.isPrism = isPrism

local function dataOf(data)
  if data then return data end
  local D = package.loaded["src.core.Data"]
  if type(D) == "table" and D.field then return D end
  local G = package.loaded["src.core.Game"]
  return type(G) == "table" and G.data or nil
end

function M.tables(data)
  if not isPrism() then return nil end
  data = dataOf(data)
  local f = type(data) == "table" and data.field
  local t = type(f) == "table" and type(f.gen2RomTables) == "table" and f.gen2RomTables.prismAbilities133 or nil
  return type(t) == "table" and t or nil
end

local function battleOf()
  local ok, G45 = pcall(require, "src.battle.Gen45Abilities")
  return ok and G45.battle or nil
end

local function speciesIndex(data, mon)
  local def = data and data.pokemon and data.pokemon[mon.species]
  local n = def and tonumber(def.index)
  if n then return n end
  return tonumber(tostring(mon.species):match("(%d+)$"))
end

local function moveIndex(data, id)
  local m = data and data.moves and data.moves[id]
  return m and tonumber(m.index) or 0
end

-- the two DV bytes as the party struct holds them
function M.dvBytes(mon)
  local d = type(mon.dvs) == "table" and mon.dvs or {}
  local a, df, s, sp = tonumber(d.attack) or 0, tonumber(d.defense) or 0, tonumber(d.speed) or 0,
    tonumber(d.special or d.spatk) or 0
  return a * 16 + df, s * 16 + sp
end

local function popcount(v)
  local n = 0
  while v > 0 do n = n + v % 2 v = math.floor(v / 2) end
  return n
end

-- CalcMonAbility: the slot by the parity of the set DV bits
function M.slotFor(T, mon)
  local b1, b2 = M.dvBytes(mon)
  local bits = popcount(b1)
  if not (T.calc and T.calc.dvBytes == 1) then bits = bits + popcount(b2) end
  local odd = bits % 2 == 1
  if T.calc and T.calc.oddSecond == false then odd = not odd end
  return odd and 2 or 1
end

-- CalcTrainerMonAbility, run from its own instructions
function M.trainerAbility(T, data, mon, ctx)
  local tr = T.trainer
  if not (tr and tr.code and tr.wram) then return nil end
  local seg = {}
  for _, c in ipairs(tr.code) do
    seg[#seg + 1] = { bank = c.bank, lo = c.start, hi = c.start + #c.hex / 2 - 1, hex = c.hex }
  end
  local tbl = T.table
  local function rom(bank, addr)
    for _, s in ipairs(seg) do
      if s.bank == bank and addr >= s.lo and addr <= s.hi then
        local i = (addr - s.lo) * 2 + 1
        return tonumber(s.hex:sub(i, i + 1), 16)
      end
    end
    -- GetMonAbilities' table: served from the imported rows
    if tbl and bank == tbl.bank and addr >= tbl.base then
      local off = addr - tbl.base
      local sp, k = math.floor(off / tbl.stride), off % tbl.stride
      if k < 2 then
        local r = T.species[sp]
        return r and r[k + 1] or 0
      end
    end
    return nil
  end
  local hooks = {}
  if tr.prismFarcall then hooks[0x0008] = Sm83.prismFarcallHook end
  local cpu = Sm83.new({ rom = rom, hooks = hooks })
  local w = tr.wram
  local sp = speciesIndex(data, mon) or 0
  local b1, b2 = M.dvBytes(mon)
  local first = mon.moves and mon.moves[1] and moveIndex(data, mon.moves[1].id) or 0
  local ram = cpu.ram
  ram[w.curSpecies] = sp
  ram[w.species] = sp
  ram[w.firstMove] = first
  ram[w.level] = tonumber(mon.level) or 1
  ram[w.trainerClass] = tonumber(ctx.trainerClass) or 0
  ram[w.trainerId] = tonumber(ctx.trainerId) or 0
  ram[w.curOTMon] = tonumber(ctx.curOTMon) or 0
  ram[w.otPartyCount] = tonumber(ctx.otPartyCount) or 1
  ram[w.dvs], ram[w.dvs + 1] = b1, b2
  cpu:setHL(w.dvs)
  local ok, why = cpu:call(tr.bank, tr.entry, 200000)
  if not ok then return nil, why end
  return cpu.a
end

-- the context a trainer mon's hash reads, off the battle that owns it
local function trainerContext(battle, battler)
  if not battle or battler.isPlayer then return nil end
  local link = battle.kind == "link" or battle.isLink or battle.link
  if battle.kind ~= "trainer" and not link then return nil end
  local party = battle.enemyParty or {}
  local idx = 0
  for i, m in ipairs(party) do if m == battler.mon then idx = i - 1 break end end
  return {
    trainerClass = battle.trainer and tonumber(battle.trainer.index) or 0,
    trainerId = tonumber(battle.partyIndex) or 0,
    curOTMon = idx, otPartyCount = math.max(1, #party),
  }
end

-- the ability id (0 = none) of a battler or a bare mon; nil off Prism
function M.abilityId(data, battlerOrMon, battle)
  local T = M.tables(data)
  if not T or type(battlerOrMon) ~= "table" then return nil end
  data = dataOf(data)
  local battler = battlerOrMon.mon and battlerOrMon or nil
  local mon = battler and battler.mon or battlerOrMon
  if battler and battler.prismAbility133 ~= nil and battler.prismAbility133Mon == mon then return battler.prismAbility133 end
  local sp = speciesIndex(data, mon)
  local row = sp and T.species and T.species[sp]
  if not row then return 0 end
  local id
  local ctx = battler and trainerContext(battle or battleOf(), battler) or nil
  if ctx then
    id = M.trainerAbility(T, data, mon, ctx)
  end
  if id == nil then id = row[M.slotFor(T, mon)] or 0 end
  if battler then battler.prismAbility133, battler.prismAbility133Mon = id, mon end
  return id
end

function M.name(data, id)
  local T = M.tables(data)
  return T and T.names and id and T.names[id] or nil
end

function M.slug(name)
  return require("src.battle.Gen2PolishedAbilityHooks").slug(name)
end

-- Abilities.of: the slug, false for none, nil off Prism
function M.of(battler)
  if not isPrism() or type(battler) ~= "table" or not battler.mon then return nil end
  local T = M.tables()
  if not T then return nil end
  local id = M.abilityId(nil, battler)
  if not id or id == 0 then return false end
  return M.slug(T.names[id]) or false
end

-- the id behind a slug (for the tables keyed by id)
function M.idOf(battler)
  if not isPrism() then return nil end
  if battler and battler.abilityOverrideId133 then return battler.abilityOverrideId133 end
  return M.abilityId(nil, battler)
end

-- ------------------------------------------------------------------ text
-- a ROM line with its tokens filled; the para (\012) reads as a scroll
function M.line(text, fills)
  if type(text) ~= "string" then return nil end
  local out = text:gsub("{([%w_:]+)}", function(k)
    local v = fills[k]
    if v ~= nil then return v end
    return nil
  end)
  out = out:gsub("\012", "\v")
  return out
end

function M.text(data, key)
  local T = M.tables(data)
  return T and T.texts and T.texts[key] or nil
end

-- ---------------------------------------------------------------- tables
function M.contactRow(battler)
  local T = M.tables()
  local C = T and T.contact
  if not C then return nil end
  local id = M.idOf(battler)
  for _, r in ipairs(C.rows or {}) do if r.ability == id then return r, C end end
  return nil
end

function M.immunity(defender, move, data)
  data = dataOf(data)
  local T = M.tables(data)
  local I = T and T.immune
  if not (I and move) then return nil end
  local id = M.idOf(defender)
  if not id or id == 0 then return nil end
  local A = require("src.battle.Abilities")
  local mt = A.normalizeType(move.type)
  for _, r in ipairs(I.rows or {}) do
    if r.ability == id then
      if id == I.sound then
        local idx = data and data.moves and data.moves[move.id] and data.moves[move.id].index
          or tonumber(move.index)
        if (I.soundMove and idx == I.soundMove) or (I.soundTypeName and mt == A.normalizeType(I.soundTypeName)) then
          return r.mod
        end
      elseif r.typeName and mt == A.normalizeType(r.typeName) then
        return r.mod
      end
    end
  end
  return nil
end

function M.entranceRow(battler)
  local T = M.tables()
  local E = T and T.entrance
  if not E then return nil end
  local id = M.idOf(battler)
  for _, r in ipairs(E.rows or {}) do if r.ability == id then return r, E end end
  return nil
end

function M.endTurnRow(battler)
  local T = M.tables()
  if not (T and T.endTurn) then return nil end
  local id = M.idOf(battler)
  for _, r in ipairs(T.endTurn) do if r.ability == id then return r end end
  return nil
end

function M.statName(data, stat)
  local T = M.tables(data)
  local order = { attack = 1, defense = 2, speed = 3, spatk = 4, spdef = 5, accuracy = 6, evasion = 7 }
  local n = T and T.statNames and T.statNames[order[stat] or 0]
  return n
end

return M
