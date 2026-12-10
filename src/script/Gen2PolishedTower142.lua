-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL'S BATTLE TOWER AND BATTLE FACTORY, ROUND 142.
--
-- The lobby / elevator / hallway / battle room scripts are extracted ROM
-- bytecode already; what never ran were the Special_BattleTower_* rows they
-- name.  They run here the way the Prism arcade does (Gen2PrismArcade141):
-- the cartridge's own code on the port's SM83 runner (Sm83Lite133) over the
-- engine the import cached (field.gen2RomTables.polishedTower142):
--   GetChallengeState / SetChallengeState / SetupRentalMode   the status byte
--   BeginChallenge          the seven trainers, the Frontier Brain on streak
--                           21n + 14, the selections into SRAM
--   PopulateBattleTowerTeam GenerateOpponentTrainer (tier table, sets, DV
--                           spreads, EVs by streak, BT_SetLevel 50, the
--                           repeat checks), the rentals (Factory)
--   RunBattleTowerTrainer   after the battle: BP for the line, the trainer
--                           count, the answer (0 next, 1 Brain next, 2 all
--                           seven beaten, 3 lost)
--   CommitChallengeResult   GiveBP per trainer beaten (bp_loop /
--                           BT_GetPointsForTrainer), the streak records
--   GenerateNextOpponent / NextRentalBattle (Factory) up to their text
-- Lua does what the cartridge does on screen or in the battle engine: the
-- party select (BT_PartySelect's rules: no eggs, no UberMons, three, no two
-- of a species or held item), the battle itself (battle.polishedTower: no
-- exp, no items, a loss is not a blackout), the trainer's lines
-- (BattleTowerText), the opponent's overworld sheet, the rental swap.
-- The run's SRAM / WRAM bytes are the routines' own, kept on
-- save.polishedTower142; BP is save.battlePoints (wBattlePoints).
-- Nothing here holds cartridge data.
local Commands = require("src.script.Commands")
local Sm83 = require("src.core.Sm83Lite133")

local M = {}

local function tables(game)
  local f = game and game.data and game.data.field
  local T = f and f.gen2RomTables and f.gen2RomTables.polishedTower142
  return type(T) == "table" and T.code and T.ram and T.entries and T or nil
end
M.tables = tables

local function state(save)
  if type(save) ~= "table" then return nil end
  local s = save.polishedTower142
  if type(s) ~= "table" then s = { ram = {} } save.polishedTower142 = s end
  s.ram = type(s.ram) == "table" and s.ram or {}
  return s
end
M.state = state

local function log(msg) pcall(function() require("src.core.Logger").info("tower142: " .. msg) end) end
local function warn(msg) pcall(function() require("src.core.Logger").warn("tower142: " .. msg) end) end

local installText -- below (battletowertext)

local function setVar(ctx, v)
  ctx.g2Var = v or 0
  ctx.lastCheck = (v or 0) ~= 0
end

-- ------------------------------------------------------------ the runner
local function bytes(T)
  if T._bytes then return T._bytes end
  local t = {}
  for _, c in ipairs(T.code) do
    for i = 0, #c.hex / 2 - 1 do
      t[c.bank * 65536 + c.start + i] = tonumber(c.hex:sub(i * 2 + 1, i * 2 + 2), 16)
    end
  end
  T._bytes = t
  return t
end

local function rnd() return love and love.math and love.math.random(0, 255) or math.random(0, 255) end

-- the byte ranges a run keeps: the SRAM block, the streak block, the BT
-- scratch the specials hand each other, the party areas between phases
local function ranges(T)
  local R = T.ram
  local out = {
    { R.sBattleTowerChallengeState, R.sBT_OTMonParty1 + 17 },
    { R.wBattleTowerCurStreak, (R.wBattleFactorySwapCount or R.wBattleTowerCurStreak + 8) },
  }
  if R.wBT_PartySelectCounter and R.wBT_OTMonParty then
    out[#out + 1] = { R.wBT_PartySelectCounter, R.wBT_OTMonParty + 5 }
  end
  return out
end

local function hl(c) return c.h * 256 + c.l end
local function setHL(c, v) v = v % 0x10000 c.h, c.l = math.floor(v / 256), v % 256 end
local function de(c) return c.d * 256 + c.e end
local function setDE(c, v) v = v % 0x10000 c.d, c.e = math.floor(v / 256), v % 256 end
local function bc(c) return c.b * 256 + c.c end

-- run (bank, addr) to its return inside a hook, back in the caller's bank
local function nested(cpu, bank, addr)
  local back, oldBank = cpu.pc, cpu.bank
  local stop = 0xFFFD
  cpu:push(stop)
  local depth = cpu.sp
  cpu.bank = (bank == 0) and oldBank or bank
  cpu.pc = addr
  for _ = 1, 400000 do
    if cpu.pc == stop and cpu.sp > depth then break end
    cpu:step()
  end
  cpu.bank = oldBank
  cpu.pc = back
end

local function newCpu(T, env)
  local t = bytes(T)
  local function rom(bank, addr)
    if addr < 0x4000 then bank = 0 end
    return t[bank * 65536 + addr]
  end
  env.capture = env.capture or {}
  local cap = env.capture
  local function ret(c) c.pc = c:pop() end
  local hooks = {}
  local Hn = T.hooks or {}
  local function hook(name, fn) if Hn[name] then hooks[Hn[name]] = fn end end
  local skip = {}
  for name, f in pairs(T.skipFar or {}) do skip[f.bank * 65536 + f.address] = name end
  -- the caller's own skips: routines a phase has already done
  for _, name in ipairs(env.skip or {}) do
    local e = T.entries[name]
    if e then skip[e.bank * 65536 + e.address] = name end
  end
  local missing = {}
  -- rst $10 FarCall: `dw addr` (bit 15 = jump), `db bank`
  hooks[0x0010] = function(c)
    local r = c:pop()
    local lo, hi, bank = c:read(r), c:read(r + 1), c:read(r + 2)
    local jump = hi >= 0x80
    local addr = lo + (hi % 0x80) * 256
    local cont = jump and c:pop() or (r + 3) % 0x10000
    local name = skip[bank * 65536 + addr]
    if name then
      if name == "CompareLoadedAndSavedPlayerID" then c.fz = true
      elseif name == "GetHyperTraining" then c.a = 0 end
      if env.onSkip then env.onSkip(name, c) end
    elseif rom(bank, addr) == nil then
      if not missing[bank * 65536 + addr] then
        missing[bank * 65536 + addr] = true
        warn(string.format("farcall %02X:%04X not cached, skipped", bank, addr))
      end
    else
      c.pc = cont
      nested(c, bank, addr)
    end
    c.pc = cont
  end
  -- rst $18 AddNTimes: hl += bc * a
  local function addN(c)
    if c.a > 0 then setHL(c, hl(c) + bc(c) * c.a) end
    ret(c)
  end
  hooks[0x0018] = addN
  hook("_AddNTimes", addN)
  -- rst $20 CopyBytes
  local function copy(c)
    local h, d, n = hl(c), de(c), bc(c)
    for i = 0, n - 1 do c:write(d + i, c:read(h + i)) end
    setHL(c, h + n) setDE(c, d + n)
    c.b, c.c = 0, 0
    ret(c)
  end
  hooks[0x0020] = copy
  hook("_CopyBytes", copy)
  -- rst $28 ByteFill
  local function fill(c)
    local h, n = hl(c), bc(c)
    for i = 0, n - 1 do c:write(h + i, c.a) end
    setHL(c, h + n)
    c.b, c.c = 0, 0
    ret(c)
  end
  hooks[0x0028] = fill
  hook("_ByteFill", fill)
  -- rst $30 PlaceString: captured, not drawn
  local function place(c) cap[#cap + 1] = { kind = "str", at = hl(c), ptr = de(c) } ret(c) end
  hooks[0x0030] = place
  hook("_PlaceString", place)
  -- rst $38 Predef: `db id` (bit 7 = jump); the stat / PP / battle predefs
  -- are the port's own, the rest run when their code is cached
  hooks[0x0038] = function(c)
    local r = c:pop()
    local id = c:read(r)
    local P = T.predefs and (T.predefs[id % 128] or T.predefs[tostring(id % 128)])
    local cont = id >= 0x80 and c:pop() or (r + 1) % 0x10000
    local name = P and P.name
    if env.onPredef and name then env.onPredef(name, c) end
    if P and name ~= "StartBattle" and name ~= "FillPP" and name ~= "CalcPkmnStats"
       and rom(P.bank, P.address) ~= nil then
      c.pc = cont
      nested(c, P.bank, P.address)
    end
    c.pc = cont
  end
  -- Random leaves its byte in hRandom (RandomRange reads it from there)
  local hr = T.ram.hRandom or 0xFFC8
  local function random(c)
    c.a = rnd()
    c.ram[hr] = c.a
    if T.ram.hRandomAdd then c.ram[T.ram.hRandomAdd] = c.a end
    if T.ram.hRandomSub then c.ram[T.ram.hRandomSub] = rnd() end
    ret(c)
  end
  hook("Random", random)
  hook("BattleRandom", random)
  for _, n in ipairs({ "GetSRAMBank", "CloseSRAM", "OpenSRAM", "GetPokemonName", "GetMoveName", "GetItemName",
      "DelayFrame", "DelayFrames", "WaitSFX", "PlaySFX", "PlayCry", "MaxVolume", "ApplyTilemapInVBlank",
      "ReturnToMapWithSpeechTextbox" }) do
    hook(n, ret)
  end
  hook("GetBaseData", function(c)
    if env.baseData then env.baseData(c) end
    ret(c)
  end)
  hook("PrintText", function(c)
    cap[#cap + 1] = { kind = "text", ptr = hl(c) }
    if env.onText then env.onText(hl(c), c) end
    ret(c)
  end)
  hook("YesNoBox", function(c)
    local yes = env.yesNo and env.yesNo(c)
    c.fc = not yes
    ret(c)
  end)
  hook("Crash", function() error({ crash = true }, 0) end)
  local cpu = Sm83.new({ rom = rom, hooks = hooks })
  return cpu
end
M._newCpu = newCpu

local function bp(save) return math.max(0, math.floor(tonumber(save and save.battlePoints) or 0)) end

local function loadState(T, game, s, cpu)
  local R = T.ram
  for _, r in ipairs(ranges(T)) do
    for a = r[1], r[2] do cpu.ram[a] = tonumber(s.ram[a] or s.ram[tostring(a)]) or 0 end
  end
  -- the OT / party areas a phase left for the next (the Factory's rentals)
  if type(s.party142) == "table" then
    for k, v in pairs(s.party142) do cpu.ram[tonumber(k)] = v end
  end
  -- the cartridge never runs these with an empty party (BT_SetLevel loops
  -- wPartyCount - 1 down to 0): the player's slot count stands in when the
  -- runner's party area is still blank
  if (cpu.ram[R.wPartyCount] or 0) == 0 then
    cpu.ram[R.wPartyCount] = math.max(1, math.min(6, #(game.save.party or {})))
  end
  local n = bp(game.save)
  cpu.ram[R.wBattlePoints], cpu.ram[R.wBattlePoints + 1] = math.floor(n / 256) % 256, n % 256
  if R.wSaveFileExists then cpu.ram[R.wSaveFileExists] = 1 end
  if R.wInitialOptions2 then
    local okP, PS = pcall(require, "src.pokemon.Gen2PolishedStats")
    local mode = okP and PS.options and (PS.options(game.data).evMode or 1) or 1
    cpu.ram[R.wInitialOptions2] = mode % 4
  end
end

local function storeState(T, game, s, cpu)
  local R = T.ram
  for _, r in ipairs(ranges(T)) do
    for a = r[1], r[2] do s.ram[a] = cpu.ram[a] or 0 s.ram[tostring(a)] = nil end
  end
  game.save.battlePoints = (cpu.ram[R.wBattlePoints] or 0) * 256 + (cpu.ram[R.wBattlePoints + 1] or 0)
  -- r144: the SRAM block also goes to its side file (Gen2PolishedResume144)
  if M.afterStore then pcall(M.afterStore, T, game, s) end
end

-- the party areas (wOTPartyCount .. names, wPartyCount .. mons) between phases
local function keepParties(T, s, cpu)
  local R = T.ram
  local out = {}
  local len = T.structLen or 0x30
  local function span(a, n) for i = 0, n - 1 do out[a + i] = cpu.ram[a + i] or 0 end end
  span(R.wOTPartyCount, 8 + 6 * len)
  span(R.wPartyCount, 8 + 6 * len)
  s.party142 = out
end

-- run one routine with the run's state in and out; returns the cpu
local function run(T, game, s, name, opts)
  opts = opts or {}
  local e = T.entries[name]
  if not e then warn("no entry " .. name) return nil end
  local env = opts.env or {}
  local cpu = newCpu(T, env)
  loadState(T, game, s, cpu)
  cpu.ram[T.ram.hScriptVar] = (opts.var or 0) % 256
  if opts.before then opts.before(cpu) end
  local ok, why = cpu:call(e.bank, e.address, opts.steps or 600000)
  if not ok then warn(name .. ": " .. tostring(why)) return nil end
  storeState(T, game, s, cpu)
  if opts.keep then keepParties(T, s, cpu) end
  return cpu
end
M._run = run

local function var(T, cpu) return cpu and cpu.ram[T.ram.hScriptVar] or 0 end

-- the run record as numbers
local function u16(s, a) return (tonumber(s.ram[a]) or 0) * 256 + (tonumber(s.ram[a + 1]) or 0) end
function M.record(game)
  local T, s = tables(game), state(game and game.save)
  if not (T and s) then return nil end
  local R = T.ram
  local st = tonumber(s.ram[R.sBattleTower]) or 0
  return { status = tonumber(s.ram[R.sBattleTowerChallengeState]) or 0, curTrainer = st % 8,
    swaps = math.floor(st / 8) % 8, towerStreak = u16(s, R.wBattleTowerCurStreak),
    towerTop = u16(s, R.wBattleTowerTopStreak), factoryStreak = u16(s, R.wBattleFactoryCurStreak),
    factoryTop = R.wBattleFactoryTopStreak and u16(s, R.wBattleFactoryTopStreak) or 0, bp = bp(game.save) }
end

-- ------------------------------------------------------------ the mons
local function crosswalk(game)
  local data = game.data
  if data._tower142cw then return data._tower142cw end
  local PS = require("src.save_convert.Gen2PolishedSave")
  local cw = PS._walks(data, require("src.save_convert.Gen2Save"))
  data._tower142cw = cw
  return cw
end

-- a party struct in the runner's WRAM, as a port mon at its level, healed
local function decodeMon(game, cpu, base)
  local PS = require("src.save_convert.Gen2PolishedSave")
  local L = PS.layout(game.data)
  if not L then return nil end
  local cw = crosswalk(game)
  local function at(o) return cpu.ram[base + o] or 0 end
  local ok, mon = pcall(PS._decodeCore, L, cw, at, L.party, nil)
  if not (ok and mon) then return nil end
  local data = game.data
  if not data.pokemon[mon.species] then return nil end
  -- FillPP is the port's: full PP for each move
  for _, mv in ipairs(mon.moves) do
    local def = data.moves[mv.id]
    mv.pp = def and def.pp or 0
    mv.ppUps = 0
  end
  local okS, Stats = pcall(require, "src.pokemon.Gen2PolishedStats")
  if okS then Stats.recalc(mon, data) end
  mon.hp = mon.stats and mon.stats.hp or mon.hp
  mon.status = nil
  local okG, Growth = pcall(require, "src.pokemon.Growth")
  local def = data.pokemon[mon.species]
  if okG and def then
    local okE, exp = pcall(Growth.expForLevel, def.growthRate, mon.level, data.growth_rates)
    if okE then mon.exp = exp end
  end
  return mon
end

local function decodeParty(T, game, cpu, countAt, monAt)
  local len = T.structLen or 0x30
  local n = math.min(6, cpu.ram[countAt] or 0)
  local out = {}
  for i = 1, n do
    local mon = decodeMon(game, cpu, monAt + (i - 1) * len)
    if mon then out[#out + 1] = mon end
  end
  return out
end
M._decodeParty = decodeParty

local function deepcopy(v, seen)
  if type(v) ~= "table" then return v end
  seen = seen or {}
  if seen[v] then return seen[v] end
  local t = {}
  seen[v] = t
  for k, w in pairs(v) do t[deepcopy(k, seen)] = deepcopy(w, seen) end
  return setmetatable(t, getmetatable(v))
end

-- the player's three at level 50: BT_SetLevel (CalcExpAtLevel, the hyper
-- training the mon has, CalcPkmnStats), healed (HealParty before and after)
local function levelled(game, mon, level)
  local m = deepcopy(mon)
  m.level = level
  local data = game.data
  local okS, Stats = pcall(require, "src.pokemon.Gen2PolishedStats")
  m.hp = nil
  if okS then Stats.recalc(m, data) end
  m.hp = m.stats and m.stats.hp or m.hp
  m.status, m.statusTurns, m.sleepTurns = nil, nil, nil
  for _, mv in ipairs(m.moves or {}) do
    local def = data.moves[mv.id]
    local base = def and def.pp or mv.pp or 0
    mv.pp = mv.maxPP or math.floor(base + base * (mv.ppUps or 0) / 5)
  end
  local def = data.pokemon[m.species]
  local okG, Growth = pcall(require, "src.pokemon.Growth")
  if okG and def then
    local okE, exp = pcall(Growth.expForLevel, def.growthRate, level, data.growth_rates)
    if okE then m.exp = exp end
  end
  return m
end

-- ------------------------------------------------------------ party select
local function speciesIndex(game, mon)
  local def = game.data.pokemon[mon.species]
  return def and tonumber(def.index) or tonumber(tostring(mon.species):match("(%d+)$")) or 0
end

local function banned(T, game, mon)
  if not mon or require("src.pokemon.Party").isEgg(mon) or mon.isEgg then return true end
  local sp = speciesIndex(game, mon)
  for _, u in ipairs(T.ubers or {}) do
    if u.species == sp % 256 and (u.form == 0 or u.form == (tonumber(mon.form) or 0)) then return true end
  end
  return false
end

-- BT_LegalityCheck over the picks: 1 same species, 2 same held item (not
-- in rental mode: `call BT_InRentalMode / jr z, .item_not_identical`)
local function legality(game, picks, rental)
  for i = 1, #picks do
    for j = i + 1, #picks do
      local a, b = picks[i], picks[j]
      if a.species == b.species then return 1 end
      if not rental and a.item and a.item == b.item then return 2 end
    end
  end
  return 0
end

M._legality, M._banned = legality, banned

-- `special Special_BattleTower_SelectParticipants`: BT_PartySelect -- three
-- mons off the party menu, wScriptVar 1 when entered, 0 when backed out
function M.select(ctx, want, rental)
  local T, s = tables(ctx.game), state(ctx.save)
  local game, runner = ctx.game, ctx.runner
  if not (T and s and runner) then return 0 end
  want = want or 3
  -- r143: the cartridge's own menu loop (src/script/Gen2PolishedSelect143.lua)
  local S143 = require("src.script.Gen2PolishedSelect143")
  if S143.tables(game) then return S143.select(ctx, want, rental, M) end
  local picks = {}
  for _ = 1, 60 do
    local picked
    require("src.ui.Screens").push(game, "PartyMenu", {
      pickOnly = true,
      pickPrompt = T.lines and T.lines.choose3 or nil,
      onCancel = function() runner:resume() end,
      onSwitch = function(mon) picked = mon runner:resume() end,
    })
    runner:yield()
    if not picked then
      if #picks == 0 then return 0 end
      table.remove(picks)
    elseif banned(T, game, picked) then
      require("src.core.Sound").play(game.data, "Error")
    else
      local at
      for i, p in ipairs(picks) do if p == picked then at = i end end
      if at then table.remove(picks, at)
      elseif #picks >= want then
        if T.lines and T.lines.tooMany then Commands.show_text(ctx, T.lines.tooMany) end
      else
        picks[#picks + 1] = picked
      end
      if #picks == want then
        local bad = legality(game, picks, rental)
        if bad ~= 0 then
          local line = T.lines and (bad == 1 and T.lines.sameSpecies or T.lines.sameItem)
          if line then Commands.show_text(ctx, line) end
          picks = {}
        else
          local R = T.ram
          s.ram[R.wBT_PartySelectCounter] = want
          for i = 1, 6 do s.ram[R.wBT_PartySelections + i - 1] = 0xFF end
          for i, p in ipairs(picks) do
            for k, mon in ipairs(ctx.save.party) do
              if mon == p then s.ram[R.wBT_PartySelections + i - 1] = k - 1 end
            end
          end
          log("picked " .. table.concat((function()
            local t = {} for _, p in ipairs(picks) do t[#t + 1] = tostring(p.species) .. "@" .. tostring(p.level) end return t end)(), ","))
          return 1
        end
      end
    end
  end
  warn("GAVE UP picking mons")
  return 0
end

function Commands.g2_pt142_select(ctx)
  setVar(ctx, M.select(ctx, 3))
end

-- ------------------------------------------------------------ the specials
function Commands.g2_pt142_get_state(ctx)
  local T, s = tables(ctx.game), state(ctx.save)
  if not (T and s) then return setVar(ctx, 0) end
  local cpu = run(T, ctx.game, s, "Special_BattleTower_GetChallengeState")
  setVar(ctx, var(T, cpu))
end

function Commands.g2_pt142_set_state(ctx)
  local T, s = tables(ctx.game), state(ctx.save)
  if not (T and s) then return end
  run(T, ctx.game, s, "Special_BattleTower_SetChallengeState", { var = ctx.g2Var or 0 })
end

function Commands.g2_pt142_setup_rental(ctx)
  local T, s = tables(ctx.game), state(ctx.save)
  if not (T and s) then return end
  run(T, ctx.game, s, "Special_BattleTower_SetupRentalMode", { var = ctx.g2Var or 0 })
end

function Commands.g2_pt142_max_volume() end

function Commands.g2_pt142_begin(ctx)
  local T, s = tables(ctx.game), state(ctx.save)
  if not (T and s) then return end
  run(T, ctx.game, s, "Special_BattleTower_BeginChallenge", { var = ctx.g2Var or 0 })
  s.opponent, s.party142 = nil, nil
  local r = M.record(ctx.game)
  log(("begin: status %d trainer %d streak %d"):format(r.status, r.curTrainer, r.towerStreak))
end

function Commands.g2_pt142_get_result(ctx)
  local T, s = tables(ctx.game), state(ctx.save)
  if not (T and s) then return setVar(ctx, 0) end
  local cpu = run(T, ctx.game, s, "Special_BattleTower_GetBattleResult", {
    env = { onSkip = function() end }, var = ctx.g2Var or 0 })
  local b3 = T.ram.wStringBuffer3
  if cpu and b3 then
    ctx.g2RamValues = ctx.g2RamValues or {}
    ctx.g2RamValues.wStringBuffer3 = (cpu.ram[b3] or 0) * 256 + (cpu.ram[b3 + 1] or 0)
  end
  setVar(ctx, var(T, cpu))
end

-- the trainer the run is on: index, name, class, sheet
local function currentTrainer(T, game, s)
  local cpu = run(T, game, s, "BT_GetCurTrainerIndex")
  if not cpu then return nil end
  local index = cpu.a
  local row = T.trainers and (T.trainers[index] or T.trainers[tostring(index)])
  if not row then return nil end
  local cls = T.classes and (T.classes[row.class] or T.classes[tostring(row.class)]) or {}
  return { index = index, name = row.name, class = row.class, sprite = cls.sprite, female = cls.female }
end

local function objectSprite(ctx, index, sprite)
  local ow = ctx.overworld
  if not (ow and ow.map and ow.map.def and sprite) then return end
  local objects = ow.map.def.objects
  local obj = type(objects) == "table" and objects[index] or nil
  if not obj then return end
  obj.sprite = sprite
  local npc = ow.npcByIndex and ow:npcByIndex(index) or nil
  if npc and npc.refreshSprite then pcall(npc.refreshSprite, npc, ctx.game.data) end
end

-- `special Special_BattleTower_LoadOpponentTrainerAndPokemonsWithOTSprite`:
-- WriteBattleTowerTrainerName, then BTTrainerClassSprites[class - 1] on the
-- map's first object (wMap1ObjectSprite)
function Commands.g2_pt142_load_opponent(ctx)
  local T, s = tables(ctx.game), state(ctx.save)
  if not (T and s) then return end
  local tr = currentTrainer(T, ctx.game, s)
  if not tr then warn("no current trainer") return end
  s.opponent = tr
  s.line = nil
  installText()
  objectSprite(ctx, 1, tr.sprite)
  log(("opponent %d %s class %d sprite %s"):format(tr.index, tostring(tr.name), tr.class, tostring(tr.sprite)))
end

-- BattleTowerText: the pool by class (Tycoon, Head, else the gender flag),
-- the line rolled once (slot 1) and kept for the battle's end lines
local function pool(T, tr)
  if not tr then return nil end
  if tr.class == T.tycoonClass then return T.texts.tycoon end
  if tr.class == T.headClass then return T.texts.head end
  return tr.female and T.texts.female or T.texts.male
end

local function lineFor(T, s, slot)
  local p = pool(T, s.opponent)
  if not p then return nil end
  local list = p[slot] or p[tostring(slot)]
  if not list then return nil end
  if slot == 1 or not s.line then
    s.line = (love and love.math and love.math.random(1, math.max(1, #list))) or 1
  end
  return list[math.min(s.line, #list)]
end
M._lineFor = lineFor

-- `battletowertext` lowers to g2_battle_tower_text (Crystal's tower); a
-- Polished opponent answers from its own pools.  Installed on first use, so
-- Gen2Commands' own definition is already in place underneath.
installText = function()
  if Commands._pt142Text then return end
  Commands._pt142Text = true
  local orig = Commands.g2_battle_tower_text
  Commands.g2_battle_tower_text = function(ctx, slot)
    local T = tables(ctx.game)
    local s = T and state(ctx.save)
    if T and s and s.opponent then
      local line = lineFor(T, s, slot or 1)
      if line and line ~= "" then Commands.show_text(ctx, line) end
      return
    end
    if orig then return orig(ctx, slot) end
  end
end

local function trainerRow(data, class)
  for key, row in pairs(data.trainers or {}) do
    if row.index == class and type(key) == "string" and key:find("^OPP_") then return key, row end
  end
  return nil
end

local function inRental(T, game, s)
  local cpu = run(T, game, s, "BT_InRentalMode")
  return cpu and cpu.fz or false
end
M.inRental = inRental

local function digits(T, cpu)
  local a = T.ram.wStringBuffer1
  local d0 = T.digit0 or 0xE0
  local out = {}
  for i = 0, 4 do
    local c = cpu.ram[a + i]
    if not c or c < d0 or c > d0 + 9 then break end
    out[#out + 1] = tostring(c - d0)
  end
  return table.concat(out)
end

-- `special Special_BattleTower_Battle`: RunBattleTowerTrainer.  Phase one
-- runs PopulateBattleTowerTeam (the opponent's three, the rentals); the port
-- fights them; phase two runs RunBattleTowerTrainer with the battle's result
-- in wBattleResult (HealParty / PopulateBattleTowerTeam / the StartBattle
-- predef / LoadPokemonData already done) for the answer and the BP line.
function Commands.g2_pt142_battle(ctx)
  local game, runner = ctx.game, ctx.runner
  local T, s = tables(game), state(ctx.save)
  if not (T and s and runner) then return setVar(ctx, 3) end
  local R = T.ram
  local rental = inRental(T, game, s)
  local cpu = run(T, game, s, "PopulateBattleTowerTeam", { keep = true })
  if not cpu then return setVar(ctx, 3) end
  local foes = decodeParty(T, game, cpu, R.wOTPartyCount, R.wOTPartyMon1)
  if #foes == 0 then warn("empty opponent party") return setVar(ctx, 3) end
  local mine = {}
  if rental then
    mine = decodeParty(T, game, cpu, R.wPartyCount, R.wPartyMon1)
  else
    for i = 0, 2 do
      local k = tonumber(s.ram[R.sBT_MonParty + i])
      local mon = k and k < 0xFF and ctx.save.party[k + 1]
      if mon then mine[#mine + 1] = levelled(game, mon, 50) end
    end
  end
  if #mine == 0 then warn("no player party") return setVar(ctx, 3) end
  local tr = s.opponent or currentTrainer(T, game, s) or {}
  local key, row = trainerRow(game.data, tr.class or cpu.ram[R.wOtherTrainerClass] or 0)
  local opponent = { class = tr.class, classKey = key, name = tr.name or (row and row.name) or "?", party = {} }
  for i, mon in ipairs(foes) do opponent.party[i] = { prebuilt = mon } end
  -- the battle party in place of the real one (the battle takes the player's
  -- side from save.party when it is built); LoadPokemonData puts it back
  local real = ctx.save.party
  ctx.save.party = mine
  local BattleState = require("src.battle.BattleState")
  local okB, battle = pcall(BattleState.newBattleTowerTrainer, game, opponent)
  if not okB then
    ctx.save.party = real
    warn("battle: " .. tostring(battle))
    return setVar(ctx, 3)
  end
  battle.battleTower = true
  battle.polishedTower = true
  -- wInBattleTowerBattle: no exp, BattleMenu_Pack's "items can't be used";
  -- BATTLETYPE_CANLOSE: a loss hands control back to the script
  battle.noExp, battle.noItems, battle.canLose = true, true, true
  local pl = pool(T, tr)
  if pl and s.line then
    local winList, lossList = pl[3] or pl["3"], pl[2] or pl["2"]
    battle.endBattleText = winList and winList[math.min(s.line, #winList)] or nil
    battle.lossText = lossList and lossList[math.min(s.line, #lossList)] or nil
  end
  local fs = {}
  for _, m in ipairs(foes) do fs[#fs + 1] = tostring(m.species) .. "@" .. tostring(m.level) end
  log(("battle vs %s (%s) %s; rental %s"):format(tostring(opponent.name), tostring(key), table.concat(fs, ","), tostring(rental)))
  local result
  battle.onFinish = function(r)
    result = r
    runner:resume()
  end
  if ctx.overworld and ctx.overworld.pushBattle then ctx.overworld:pushBattle(battle) else game.stack:push(battle) end
  runner:yield()
  ctx.save.party = real
  -- phase two
  local won = result == "win"
  local cpu2 = run(T, game, s, "RunBattleTowerTrainer", {
    env = { skip = { "PopulateBattleTowerTeam" } },
    before = function(c) c.ram[R.wBattleResult] = won and 0 or 1 end,
  })
  local answer = cpu2 and var(T, cpu2) or 3
  if cpu2 then
    local n = digits(T, cpu2)
    if n ~= "" then
      game.stringBuffers = game.stringBuffers or {}
      game.stringBuffers[1] = n
      ctx.g2RamValues = ctx.g2RamValues or {}
      ctx.g2RamValues.wStringBuffer1 = n
    end
    -- wStringBuffer3: the next opponent's number (streak + trainer + 1),
    -- `.AskNextBattle`'s {NUM:wStringBuffer3}
    local b3 = R.wStringBuffer3
    if b3 then
      ctx.g2RamValues = ctx.g2RamValues or {}
      ctx.g2RamValues.wStringBuffer3 = (cpu2.ram[b3] or 0) * 256 + (cpu2.ram[b3 + 1] or 0)
    end
  end
  local r = M.record(game)
  log(("result %s -> %d; trainer %d streak %d bp %d"):format(tostring(result), answer, r.curTrainer, r.towerStreak, r.bp))
  setVar(ctx, answer)
end

-- `special Special_BattleTower_CommitChallengeResult`: GiveBP per trainer
-- beaten, the records, the streak kept (won all seven) or reset
function Commands.g2_pt142_commit(ctx)
  local T, s = tables(ctx.game), state(ctx.save)
  if not (T and s) then return setVar(ctx, 0) end
  local before = bp(ctx.save)
  local cpu = run(T, ctx.game, s, "Special_BattleTower_CommitChallengeResult")
  s.opponent, s.party142, s.line = nil, nil, nil
  local r = M.record(ctx.game)
  log(("commit: bp %d -> %d, streak %d top %d"):format(before, r.bp, r.towerStreak, r.towerTop))
  setVar(ctx, var(T, cpu))
end

-- ------------------------------------------------------------ the Factory
-- `special Special_BattleTower_GenerateNextOpponent` (rental runs): the six
-- rentals (NewRentalTeam, first battle) or the kept three plus the last
-- opponent's three, then GenerateOpponentTrainer (a far jump: it returns)
function Commands.g2_pt142_generate_next(ctx)
  local T, s = tables(ctx.game), state(ctx.save)
  if not (T and s) then return end
  run(T, ctx.game, s, "Special_BattleTower_GenerateNextOpponent", { keep = true, var = ctx.g2Var or 0 })
end

local function nameOf(game, mon)
  local def = game.data.pokemon[mon.species]
  return mon.nickname or (def and def.name) or tostring(mon.species)
end

-- NextRentalBattle's hint: the move (GetMoveName) or type (GetTypeName) it
-- names is wNamedObjectIndex when the line prints
local function hintLine(T, game, ptr, named)
  local line = T.rentalHints and (T.rentalHints[ptr] or T.rentalHints[tostring(ptr)])
  if not line then return nil end
  local fill
  local keys = T.hintKeys or {}
  if ptr == keys.PrefersType then
    fill = T.typeNames and (T.typeNames[named] or T.typeNames[tostring(named)])
  else
    local order = (game.data.constants and game.data.constants.moveOrder) or {}
    local id = order[named]
    local mv = id and game.data.moves[id]
    fill = mv and mv.name
  end
  if fill then
    game.stringBuffers = game.stringBuffers or {}
    game.stringBuffers[1] = fill
  end
  return line
end

-- `special Special_BattleTower_NextRentalBattle`: the routine runs (the
-- rentals and the opponent loaded, BT_SetLevel 50, the hint chosen); its
-- hint prints; then on the first battle NewRentalsText and the three picked
-- from the six (BT_PartySelect / BT_SetPlayerOT's pairs into sBT_MonParty),
-- after that TradeBeforeBattle and BT_SwapRentals
function Commands.g2_pt142_next_rental(ctx)
  local game = ctx.game
  local T, s = tables(game), state(ctx.save)
  if not (T and s) then return setVar(ctx, 0) end
  local R = T.ram
  local printed = {}
  local env = {
    onText = function(ptr, c) printed[#printed + 1] = { ptr = ptr, named = c.ram[R.wNamedObjectIndex or 0] or 0 } end,
    yesNo = function() return false end,
    onSkip = function(name, c) if name == "BT_PartySelect" or name == "BT_SwapRentals" then c.fc = true end end,
    baseData = function(c) M.baseTypes(T, game, c) end,
  }
  local cpu = run(T, game, s, "Special_BattleTower_NextRentalBattle", { env = env, keep = true })
  if not cpu then return setVar(ctx, 0) end
  local six = decodeParty(T, game, cpu, R.wPartyCount, R.wPartyMon1)
  -- the opponent's three by name (wOTPartyMonNicknames: GetPokemonName per
  -- BT_AppendOTMon), for the hints that list them
  local foes = decodeParty(T, game, cpu, R.wOTPartyCount, R.wOTPartyMon1)
  ctx.g2RamValues = ctx.g2RamValues or {}
  for i, m in ipairs(foes) do ctx.g2RamValues["wOTPartyMon" .. i .. "Nickname"] = nameOf(game, m) end
  local hint = printed[1] and hintLine(T, game, printed[1].ptr, printed[1].named)
  if hint then Commands.show_text(ctx, hint) end
  local cur = M.record(game).curTrainer
  log(("next rental: trainer %d, party %d, hint %s"):format(cur, #six, tostring(printed[1] and printed[1].ptr)))
  if cur == 0 then
    if T.lines and T.lines.newRentals then Commands.show_text(ctx, T.lines.newRentals) end
    local real = ctx.save.party
    ctx.save.party = six
    local ok = M.select(ctx, 3, true)
    ctx.save.party = real
    if ok == 0 then return setVar(ctx, 0) end
    -- BT_SetPlayerOT (rental): each pick's (tier, index) pair into sBT_MonParty
    for i = 0, 2 do
      local k = tonumber(s.ram[R.wBT_PartySelections + i]) or 0
      s.ram[R.sBT_MonParty + i * 2] = tonumber(s.ram[R.wBT_MonParty + k * 2]) or 0
      s.ram[R.sBT_MonParty + i * 2 + 1] = tonumber(s.ram[R.wBT_MonParty + k * 2 + 1]) or 0
    end
    local names = {}
    for i = 0, 2 do local m = six[(tonumber(s.ram[R.wBT_PartySelections + i]) or 0) + 1] names[#names + 1] = m and nameOf(game, m) or "?" end
    log("rentals picked: " .. table.concat(names, ", "))
    return setVar(ctx, 1)
  end
  if T.lines and T.lines.trade then
    local answer
    Commands.show_text(ctx, T.lines.trade, nil, { choice = function(v) answer = v ctx.runner:resume() end })
    if answer then M.swap(ctx, T, s, six) end
  end
  setVar(ctx, 1)
end

-- GetBaseData for the hint's type count: the species' two types, as the
-- cartridge's type indices (TypeNames order)
function M.baseTypes(T, game, c)
  local R = T.ram
  if not (R.wBaseType1 and T.typeNames) then return end
  local idx = c.ram[R.wCurSpecies or 0] or 0
  local cw = crosswalk(game)
  local key = cw.speciesByIndex and cw.speciesByIndex[idx]
  local def = key and game.data.pokemon[key]
  if not def then return end
  local function index(name)
    name = tostring(name or ""):upper()
    for i, n in pairs(T.typeNames) do if tostring(n):upper() == name then return tonumber(i) end end
    return nil
  end
  local t1 = index(def.types and def.types[1] or def.type1)
  local t2 = index(def.types and def.types[2] or def.type2) or t1
  c.ram[R.wBaseType1] = t1 or 0
  c.ram[R.wBaseType2 or (R.wBaseType1 + 1)] = t2 or t1 or 0
end

-- BT_SwapRentals: one of yours (the first three LoadRentalParty loaded) for
-- one of the last opponent's (the other three, wBT_SecondaryMonParty), then
-- BT_IncrementCurSwaps
function M.swap(ctx, T, s, six)
  local game, runner = ctx.game, ctx.runner
  local R = T.ram
  local mine, theirs = {}, {}
  for i = 1, 3 do mine[i] = six[i] end
  for i = 4, 6 do theirs[#theirs + 1] = six[i] end
  if #theirs == 0 then return end
  local real = ctx.save.party
  local give, take
  -- r143: BT_SwapRentals' loop (src/script/Gen2PolishedSelect143.lua)
  local S143 = require("src.script.Gen2PolishedSelect143")
  if S143.tables(game) then
    local gi, ti = S143.swap(ctx, M, T, six)
    if not (gi and ti and mine[gi] and theirs[ti]) then return end
    give, take = mine[gi], theirs[ti]
    real = nil
  end
  if real then
  ctx.save.party = mine
  require("src.ui.Screens").push(game, "PartyMenu", { pickOnly = true,
    onCancel = function() runner:resume() end, onSwitch = function(mon) give = mon runner:resume() end })
  runner:yield()
  if give then
    ctx.save.party = theirs
    require("src.ui.Screens").push(game, "PartyMenu", { pickOnly = true,
      onCancel = function() runner:resume() end, onSwitch = function(mon) take = mon runner:resume() end })
    runner:yield()
  end
  ctx.save.party = real
  end
  if not (give and take) then return end
  local gi, ti
  for i, m in ipairs(mine) do if m == give then gi = i end end
  for i, m in ipairs(theirs) do if m == take then ti = i end end
  if not (gi and ti) then return end
  local a, b = R.sBT_MonParty + (gi - 1) * 2, R.wBT_SecondaryMonParty + (ti - 1) * 2
  s.ram[a], s.ram[a + 1] = s.ram[b], s.ram[b + 1]
  run(T, game, s, "BT_IncrementCurSwaps")
  log(("swapped %s for %s"):format(nameOf(game, give), nameOf(game, take)))
end

-- the special rows (Gen2HackParity merges these into its SPECIALS table)
M.SPECIALS = {
  Special_BattleTower_GetChallengeState = "g2_pt142_get_state",
  Special_BattleTower_SetChallengeState = "g2_pt142_set_state",
  Special_BattleTower_SetupRentalMode = "g2_pt142_setup_rental",
  Special_BattleTower_MaxVolume = "g2_pt142_max_volume",
  Special_BattleTower_SelectParticipants = "g2_pt142_select",
  Special_BattleTower_BeginChallenge = "g2_pt142_begin",
  Special_BattleTower_LoadOpponentTrainerAndPokemonsWithOTSprite = "g2_pt142_load_opponent",
  Special_BattleTower_Battle = "g2_pt142_battle",
  Special_BattleTower_GetBattleResult = "g2_pt142_get_result",
  Special_BattleTower_CommitChallengeResult = "g2_pt142_commit",
  Special_BattleTower_GenerateNextOpponent = "g2_pt142_generate_next",
  Special_BattleTower_NextRentalBattle = "g2_pt142_next_rental",
}

-- r144: save-and-quit / reset-mid-run resume (src/script/Gen2PolishedResume144.lua)
pcall(function() require("src.script.Gen2PolishedResume144").install(M) end)

return M
