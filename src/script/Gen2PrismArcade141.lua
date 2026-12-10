-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON PRISM'S BATTLE ARCADE, ROUND 141.
--
-- The lobby script (BattleArcadeLobbyBattleNPC) and MainArcadeScript are
-- extracted ROM bytecode already; what never ran were the callasm rows they
-- name.  This file is those rows:
--   BattleArcadeLobby_LegalityCheck  wScriptVar = how many party mons are no
--                                    egg and at least the routine's level
--   ChooseThreePartyMonsForBattle    three distinct eligible mons off the party
--                                    menu, then the routine's own "OK?" line
--   CopyArcadeParty                  the party becomes those three
--   InitializeArcadeRun              wOptions backed up, battle style SET, the
--                                    run block zeroed
--   IncrementArcadeRoundCounter      } the cartridge's own code, run by the
--   StartArcadeBattle                } port's SM83 runner (Sm83Lite133) over
--                                      the bank the import cached
--                                      (field.gen2RomTables.prismArcade141)
--   RestorePartyPPAndStatus          PP refilled, status cleared
-- StartArcadeBattle runs InitializeArcadeBattle (GenerateArcadeParty off
-- BattleArcadeSets, scaled to the three levels; LoadArcadeTrainerData's class,
-- id, battle type and wInBattleTowerBattle = 6), the port fights that party
-- (battle.prismArcade: no exp, no items, a loss is not a blackout), then the
-- code after the StartBattle predef -- ScoreArcadeBattle or ArcadeRunOver --
-- runs with its prints captured: the score screens are drawn from those
-- captures, cell for cell, and the run record (score, best score, best round,
-- tickets) is the routine's own WRAM, kept on save.prismArcade141.
-- Nothing here holds cartridge data.
local Commands = require("src.script.Commands")
local Sm83 = require("src.core.Sm83Lite133")
local Font = require("src.render.Font")

local M = {}

local function tables(game)
  local f = game and game.data and game.data.field
  local T = f and f.gen2RomTables and f.gen2RomTables.prismArcade141
  if type(T) ~= "table" or not (T.code and T.ram and T.entries) then return nil end
  -- r142: the glyph table and the stopwatch printer (Gen2Parity142)
  local X = f.gen2RomTables.prismArcade142
  if T.ext142 == nil then T.ext142 = type(X) == "table" and X or false end
  return T
end
M.tables = tables

local function state(save)
  if type(save) ~= "table" then return nil end
  local s = save.prismArcade141
  if type(s) ~= "table" then s = { ram = {} } save.prismArcade141 = s end
  s.ram = type(s.ram) == "table" and s.ram or {}
  return s
end
M.state = state

local function setVar(ctx, v)
  ctx.g2Var = v or 0
  ctx.lastCheck = (v or 0) ~= 0
end

-- ------------------------------------------------------------ the runner
local function bytes(T)
  if T._bytes then return T._bytes end
  local t = {}
  local lists = { T.code }
  if T.ext142 and T.ext142.code then lists[2] = T.ext142.code end
  for _, list in ipairs(lists) do
    for _, c in ipairs(list) do
      for i = 0, #c.hex / 2 - 1 do
        t[c.bank * 65536 + c.start + i] = tonumber(c.hex:sub(i * 2 + 1, i * 2 + 2), 16)
      end
    end
  end
  T._bytes = t
  return t
end

-- the run-record block the routines own (wBattleArcadeMaxScore .. the end of
-- wBattleArcadeRunData)
local function recordRange(T)
  local R = T.ram
  local a = R.wBattleArcadeMaxScore or R.wBattleArcadeRunData
  local b = R.wBattleArcadeRoundScore and (R.wBattleArcadeRoundScore + 1) or (a + 18)
  return a, b
end

local function rnd() return love and love.math and love.math.random(0, 255) or math.random(0, 255) end

-- run (bank, addr) to its return inside a hook, back in the caller's bank
local function nested(cpu, bank, addr)
  local back, oldBank = cpu.pc, cpu.bank
  local stop = 0xFFFD
  cpu:push(stop)
  local depth = cpu.sp
  cpu.bank = (bank == 0) and oldBank or bank
  cpu.pc = addr
  for _ = 1, 200000 do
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
  local cap = env.capture
  local function ret(c) c.pc = c:pop() end
  local hooks = {}
  local Hn = T.hooks or {}
  local function hook(name, fn) if Hn[name] then hooks[Hn[name]] = fn end end
  -- rst $08: Prism's inline far call; the stopwatch and the stat / PP
  -- helpers are given natively, the rest run
  local far = T.far or {}
  local function isFar(name, bank, addr)
    local f = far[name]
    return f and f.bank == bank and f.address == addr
  end
  hooks[0x0008] = function(c)
    local r = c:pop()
    local bank, addr = c:read(r) % 128, c:read(r + 1) + c:read(r + 2) * 256
    if isFar("ReadStopwatch", bank, addr) then
      local w = env.watch or { 0, 0, 0 }
      c.b, c.c = math.floor(w[1] / 256) % 256, w[1] % 256
      c.d, c.e = w[2], w[3]
      c.pc = r + 3 return
    elseif isFar("PrintStopwatchValue", bank, addr) then
      -- r142: _PrintFormattedStopwatchValue itself, from the formatted
      -- time (b hours, c minutes, d seconds, e hundredths), writing its
      -- tiles at de; the old capture stays for an import without it
      local sw = T.ext142 and T.ext142.stopwatch
      if sw and env.watch and rom(sw.bank, sw.address) then
        local w = env.watch
        local mins = w[1] or 0
        local dest = c.d * 256 + c.e
        c.h, c.l = math.floor(dest / 256), dest % 256
        c.b, c.c = math.min(255, math.floor(mins / 60)), mins % 60
        c.d, c.e = w[2] or 0, w[3] or 0
        c.pc = r + 3
        nested(c, sw.bank, sw.address)
        c.pc = r + 3 return
      end
      cap[#cap + 1] = { kind = "watch", at = c.d * 256 + c.e }
      c.pc = r + 3 return
    elseif isFar("CalcExpAtLevel", bank, addr) or isFar("RestoreAllPP", bank, addr) then
      c.pc = r + 3 return
    end
    c:push(r)
    Sm83.prismFarcallHook(c)
  end
  -- rst $10 (GenericBankswitch): one inline byte; the RAM here is flat
  hooks[0x0010] = function(c) local r = c:pop() c.pc = (r + 1) % 0x10000 end
  -- rst $20: `db id` -- PrintBigNumber is captured, the stat / PP / battle
  -- predefs are the port's own, the arithmetic ones run
  hooks[0x0020] = function(c)
    local r = c:pop()
    local id = c:read(r)
    local P = T.predefs and (T.predefs[id % 128] or T.predefs[tostring(id % 128)])
    local cont = (r + 1) % 0x10000
    local name = P and P.name
    if name == "PrintBigNumber" then
      local v = ((c.b * 256 + c.c) * 256 + c.d) * 256 + c.e
      cap[#cap + 1] = { kind = "num", at = c.h * 256 + c.l, value = v, fmt = c:read(0xFFAB) }
    elseif P and (name == "Multiply" or name == "DivideLong" or name == "Divide" or name == "FlagAction") then
      c.pc = cont
      nested(c, P.bank, P.address)
    end
    if id >= 0x80 then c.pc = c:pop() else c.pc = cont end
  end
  -- rst $30: CopyBytes
  hooks[0x0030] = function(c)
    local hl, de, bc = c.h * 256 + c.l, c.d * 256 + c.e, c.b * 256 + c.c
    for i = 0, bc - 1 do c:write(de + i, c:read(hl + i)) end
    hl, de = (hl + bc) % 0x10000, (de + bc) % 0x10000
    c.h, c.l, c.d, c.e, c.b, c.c = math.floor(hl / 256), hl % 256, math.floor(de / 256), de % 256, 0, 0
    c.pc = c:pop()
  end
  hook("Random", function(c) c.a = rnd() ret(c) end)
  for _, n in ipairs({ "GetBaseData", "GetPokemonName", "DelayFrames", "DelayFrame", "GetJoypad",
      "WaitPlaySFX", "PlayWaitSFX", "WaitSFX", "ApplyTilemapInVBlank", "PlaySFX", "PrintText" }) do
    hook(n, ret)
  end
  hook("CopyBytes", hooks[0x0030])
  hook("PlaceText", function(c) cap[#cap + 1] = { kind = "text", at = c.h * 256 + c.l, ptr = c.d * 256 + c.e } ret(c) end)
  hook("PlaceString", function(c) cap[#cap + 1] = { kind = "str", at = c.h * 256 + c.l, ptr = c.d * 256 + c.e } ret(c) end)
  hook("TextBox", function(c)
    cap[#cap + 1] = { kind = "box", at = c.h * 256 + c.l, rows = c.b, cols = c.c }
    ret(c)
  end)
  local cpu = Sm83.new({ rom = rom, hooks = hooks })
  -- WaitForButtonPress polls hJoyPressed & (A | B)
  cpu.ram[0xFFA7] = 3
  -- r142: a tile written straight into the tilemap (the subtotal's
  -- multiply sign, the stopwatch digits) is captured where it lands
  if T.ext142 and T.ext142.glyphs then
    local base = T.ram.wTilemap or T.ram.wTileMap or 0xC4A0
    local rawWrite = cpu.write
    cpu.write = function(self, addr, v)
      if addr >= base and addr < base + 360 then cap[#cap + 1] = { kind = "tile", at = addr, value = v } end
      return rawWrite(self, addr, v)
    end
  end
  return cpu
end

local function loadRecord(T, s, cpu)
  local a, b = recordRange(T)
  for addr = a, b - 1 do cpu.ram[addr] = tonumber(s.ram[addr] or s.ram[tostring(addr)]) or 0 end
end

local function storeRecord(T, s, cpu)
  local a, b = recordRange(T)
  for addr = a, b - 1 do s.ram[addr] = cpu.ram[addr] or 0 s.ram[tostring(addr)] = nil end
end

local function be(ram, a, n)
  local v = 0
  for i = 0, n - 1 do v = v * 256 + (ram[a + i] or 0) end
  return v
end

local function rec(T, s, name, n)
  local a = T.ram[name]
  if not a then return 0 end
  local v = 0
  for i = 0, n - 1 do v = v * 256 + (tonumber(s.ram[a + i]) or 0) end
  return v
end

-- the record as numbers (best score, best round, tickets, this run)
function M.record(game)
  local T, s = tables(game), state(game and game.save)
  if not (T and s) then return nil end
  return { maxScore = rec(T, s, "wBattleArcadeMaxScore", 4), maxRound = rec(T, s, "wBattleArcadeMaxRound", 2),
    tickets = rec(T, s, "wBattleArcadeTickets", 3), score = rec(T, s, "wBattleArcadeRunData", 4),
    round = rec(T, s, "wBattleArcadeCurrentRound", 2), difficulty = rec(T, s, "wBattleArcadeDifficulty", 1) }
end

-- the party into WRAM: levels, HP, max HP (what GenerateArcadePartyScaledData
-- and ScoreArcadeBattle read), and the seen flags SelectArcadeSet checks
local function loadParty(T, game, cpu)
  local R, len = T.ram, T.structLen or 0x30
  local party = game.save.party or {}
  if R.wPartyCount then cpu.ram[R.wPartyCount] = #party end
  for i, mon in ipairs(party) do
    if i > 6 then break end
    local base = R.wPartyMon1 + (i - 1) * len
    cpu.ram[base] = tonumber(tostring(mon.species):match("(%d+)$")) or 0
    cpu.ram[base + 0x1F] = mon.level or 1
    local hp, max = mon.hp or 0, (mon.stats and mon.stats.hp) or 1
    cpu.ram[base + 0x22], cpu.ram[base + 0x23] = math.floor(hp / 256) % 256, hp % 256
    cpu.ram[base + 0x24], cpu.ram[base + 0x25] = math.floor(max / 256) % 256, max % 256
  end
  if R.wPokedexSeen then
    local dex = game.save.pokedex or {}
    local seen = dex.seen or {}
    for k, v in pairs(seen) do
      local n = type(k) == "number" and k or tonumber(tostring(k):match("(%d+)$"))
      if v and n and n >= 1 and n <= 256 then
        local a = R.wPokedexSeen + math.floor((n - 1) / 8)
        local bit = 2 ^ ((n - 1) % 8)
        if math.floor((cpu.ram[a] or 0) / bit) % 2 == 0 then cpu.ram[a] = (cpu.ram[a] or 0) + bit end
      end
    end
  end
end

-- ------------------------------------------------------------ script rows
local function eligible(T, mon)
  if not mon then return false end
  if require("src.pokemon.Party").isEgg(mon) then return false end
  return (mon.level or 0) >= (T.minLevel or 40)
end

function Commands.g2_arcade141_legality(ctx)
  local T = tables(ctx.game)
  if not T then return setVar(ctx, 0) end
  local n = 0
  for _, mon in ipairs(ctx.save.party or {}) do if eligible(T, mon) then n = n + 1 end end
  setVar(ctx, n)
end

function Commands.g2_arcade141_choose(ctx)
  local T, s = tables(ctx.game), state(ctx.save)
  local game, runner = ctx.game, ctx.runner
  if not (T and s and runner) then return setVar(ctx, 0) end
  local want = T.pickCount or 3
  for _ = 1, 8 do
    local picks = {}
    local guard = 0
    while #picks < want and guard < 40 do
      guard = guard + 1
      local picked
      require("src.ui.Screens").push(game, "PartyMenu", {
        pickOnly = true,
        onCancel = function() runner:resume() end,
        onSwitch = function(mon) picked = mon runner:resume() end,
      })
      runner:yield()
      if not picked then
        -- B with nothing picked backs out; otherwise it drops the last pick
        if #picks == 0 then return setVar(ctx, 0) end
        table.remove(picks)
      elseif not eligible(T, picked) then
        require("src.core.Sound").play(game.data, "Error")
      else
        local dup = false
        for _, p in ipairs(picks) do if p == picked then dup = true end end
        if not dup then picks[#picks + 1] = picked end
      end
    end
    if guard >= 40 then
      require("src.core.Logger").warn("arcade141: GAVE UP picking mons")
      return setVar(ctx, 0)
    end
    local yes
    -- show_text yields until the choice resumes it (Gen2Specials.confirm)
    Commands.show_text(ctx, T.confirmText or "", nil, {
      choice = function(v) yes = v runner:resume() end,
    })
    if yes then
      local idx = {}
      for _, p in ipairs(picks) do
        for i, mon in ipairs(ctx.save.party) do if mon == p then idx[#idx + 1] = i end end
      end
      s.picks = idx
      return setVar(ctx, 1)
    end
  end
  setVar(ctx, 0)
end

function Commands.g2_arcade141_copy_party(ctx)
  local s = state(ctx.save)
  if not (s and s.picks) then return end
  local party, out = ctx.save.party or {}, {}
  for _, i in ipairs(s.picks) do if party[i] then out[#out + 1] = party[i] end end
  if #out > 0 then ctx.save.party = out end
end

function Commands.g2_arcade141_init_run(ctx)
  local T, s = tables(ctx.game), state(ctx.save)
  if not (T and s) then return end
  -- wOptions -> wOptionsBackup, then `or $C0`: battle style SET, scene off
  local o = ctx.save.options or {}
  ctx.save.options = o
  s.optionsBackup = { battleStyle = o.battleStyle, animations = o.animations }
  o.battleStyle = "set"
  local a = T.ram.wBattleArcadeRunData
  for i = 0, 8 do s.ram[a + i] = 0 end
  s.active = true
end

local function restoreOptions(ctx, s)
  local b = s.optionsBackup
  if b then
    local o = ctx.save.options or {}
    o.battleStyle, o.animations = b.battleStyle, b.animations
    s.optionsBackup = nil
  end
end
M.restoreOptions = restoreOptions

local function roundValue(T, s)
  return rec(T, s, "wBattleArcadeCurrentRound", 2)
end

function Commands.g2_arcade141_inc_round(ctx)
  local T, s = tables(ctx.game), state(ctx.save)
  if not (T and s) then return end
  local cpu = newCpu(T, { capture = {} })
  loadRecord(T, s, cpu)
  local ok, why = cpu:call(T.bank, T.entries.inc, 20000)
  if not ok then require("src.core.Logger").warn("arcade141: IncrementArcadeRoundCounter " .. tostring(why)) return end
  storeRecord(T, s, cpu)
  ctx.g2RamValues = ctx.g2RamValues or {}
  ctx.g2RamValues.wBattleArcadeCurrentRound = roundValue(T, s)
end

function Commands.g2_arcade141_restore_pp(ctx)
  for _, mon in ipairs(ctx.save.party or {}) do
    for _, mv in ipairs(mon.moves or {}) do
      local def = ctx.game.data.moves[mv.id]
      local base = def and def.pp or mv.pp or 0
      mv.pp = mv.maxPP or math.floor(base + base * (mv.ppUps or 0) / 5)
    end
    mon.status, mon.statusTurns, mon.sleepTurns = nil, nil, nil
  end
end

-- the generated party, as port mons
local function keyIndex(data)
  if data._arcade141Items then return data._arcade141Items end
  local t = {}
  for id, it in pairs(data.items or {}) do if tonumber(it.index) then t[tonumber(it.index)] = id end end
  data._arcade141Items = t
  return t
end

function M.generate(game)
  local T, s = tables(game), state(game.save)
  if not (T and s) then return nil, "no arcade tables" end
  local cpu = newCpu(T, { capture = {} })
  loadRecord(T, s, cpu)
  loadParty(T, game, cpu)
  local ok, why = cpu:call(T.bank, T.entries.init, 400000)
  if not ok then return nil, "InitializeArcadeBattle: " .. tostring(why) end
  storeRecord(T, s, cpu)
  local R, len, data = T.ram, T.structLen or 0x30, game.data
  local Pokemon, Stats = require("src.pokemon.Pokemon"), require("src.pokemon.Stats")
  local moveOrder = (data.constants and data.constants.moveOrder) or {}
  local items = keyIndex(data)
  local n = math.min(6, cpu.ram[R.wOTPartyCount] or 0)
  local party = {}
  for i = 1, n do
    local b = (R.wOTPartyMon1 or (R.wOTPartyCount + 8)) + (i - 1) * len
    local sp = cpu.ram[b]
    local key = string.format("SPECIES_%03d", sp)
    local level = math.max(1, math.min(100, cpu.ram[b + 0x1F] or 1))
    if data.pokemon[key] then
      local mon = Pokemon.new(data, key, level)
      local d1, d2 = cpu.ram[b + 0x15] or 0, cpu.ram[b + 0x16] or 0
      mon.dvs = { attack = math.floor(d1 / 16), defense = d1 % 16, speed = math.floor(d2 / 16), special = d2 % 16 }
      mon.statExp = { hp = be(cpu.ram, b + 0x0B, 2), attack = be(cpu.ram, b + 0x0D, 2), defense = be(cpu.ram, b + 0x0F, 2),
        speed = be(cpu.ram, b + 0x11, 2), special = be(cpu.ram, b + 0x13, 2) }
      local item = cpu.ram[b + 1] or 0
      mon.item = item > 0 and (items[item] or string.format("ITEM_%03d", item)) or nil
      mon.moves = {}
      for m = 0, 3 do
        local mv = cpu.ram[b + 2 + m] or 0
        local id = mv > 0 and (moveOrder[mv] or string.format("MOVE_%03d", mv)) or nil
        if id and data.moves[id] then mon.moves[#mon.moves + 1] = { id = id, pp = data.moves[id].pp or 0 } end
      end
      mon.happiness = cpu.ram[b + 0x1B] or mon.happiness
      local def = require("src.pokemon.Gen4Forms").definition(data, mon)
      mon.stats = Stats.calc(def, level, mon.dvs, mon.statExp)
      mon.hp = mon.stats.hp
      mon.exp = nil
      mon.exp = require("src.pokemon.Growth").expForLevel(def.growthRate, level, data.growth_rates)
      party[#party + 1] = mon
    end
  end
  if #party == 0 then return nil, "empty party" end
  return { party = party, class = cpu.ram[R.wOtherTrainerClass or 0] or 0, id = cpu.ram[R.wOtherTrainerID or 0] or 1,
    battleType = R.wBattleType and cpu.ram[R.wBattleType] or nil,
    towerByte = R.wInBattleTowerBattle and cpu.ram[R.wInBattleTowerBattle] or nil }
end

-- the trainer row the class byte names
local function trainerRow(data, class)
  for key, row in pairs(data.trainers or {}) do
    if row.index == class and type(key) == "string" and key:find("^OPP_") then return key, row end
  end
  return nil
end

-- the score screens: run the code after the StartBattle predef with the
-- battle's outcome, capture its prints
function M.score(game, won, seconds)
  local T, s = tables(game), state(game.save)
  if not (T and s) then return nil end
  local cap = {}
  local secs = math.max(0, seconds or 0)
  local mins = math.floor(secs / 60)
  local env = { capture = cap, watch = { math.min(0xFFFF, mins), math.floor(secs % 60), math.floor((secs * 100) % 100) } }
  local cpu = newCpu(T, env)
  loadRecord(T, s, cpu)
  loadParty(T, game, cpu)
  cpu.ram[0xFF85] = 1
  if T.ram.wBattleResult then cpu.ram[T.ram.wBattleResult] = won and 0 or 1 end
  local ok, why = cpu:call(T.bank, T.entries.after, 400000)
  if not ok then require("src.core.Logger").warn("arcade141: score " .. tostring(why)) return nil end
  storeRecord(T, s, cpu)
  return { var = cpu.ram[0xFF85] or 0, capture = cap, watch = env.watch }
end

-- one score screen: a frame the size TextBox was given, and every capture
-- at its tilemap cell
local Screen = {}
Screen.__index = Screen
Screen.isOpaque = true

local function cell(T, at)
  local base = T.ram.wTilemap or T.ram.wTileMap or 0xC4A0
  local d = at - base
  return d % 20, math.floor(d / 20)
end

function Screen.new(game, T, items, names, watch, onDone)
  return setmetatable({ game = game, T = T, items = items, names = names, watch = watch, onDone = onDone, t = 0 }, Screen)
end

function Screen:update(dt)
  self.t = self.t + (dt or 0)
  local input = self.game.input
  -- NextArcadeScreen: DelayFrames 30, then A or B
  if self.t > 0.5 and (input:wasPressed("a") or input:wasPressed("b")) then
    self.game.stack:pop()
    if self.onDone then self.onDone() end
  end
end

local function fmtNum(v, fmt)
  local digits = (fmt or 0) % 32
  local s = tostring(v)
  if digits > 0 and #s < digits then s = string.rep(" ", digits - #s) .. s end
  return s
end

function Screen:draw()
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.rectangle("fill", 0, 0, 160, 144)
  local T = self.T
  for _, it in ipairs(self.items) do
    local x, y = cell(T, it.at)
    if it.kind == "box" then
      Font.drawBox(x, y, (it.cols or 18) + 2, (it.rows or 16) + 2)
    elseif it.kind == "tile" then
      -- the cell is the tile's alone: clear it, then its glyph
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.rectangle("fill", x * 8, y * 8, 8, 8)
      local g = T.ext142 and T.ext142.glyphs and (T.ext142.glyphs[it.value] or T.ext142.glyphs[tostring(it.value)])
      if g and g ~= " " then
        love.graphics.setColor(0, 0, 0, 1)
        Font.draw(g, x * 8, y * 8)
      end
    else
      love.graphics.setColor(0, 0, 0, 1)
      local text
      if it.kind == "num" then text = fmtNum(it.value, it.fmt)
      elseif it.kind == "watch" then
        local w = self.watch or { 0, 0, 0 }
        text = string.format("%d:%02d.%02d", w[1], w[2], w[3])
      else
        text = self.names[it.ptr] or (T.texts and (T.texts[it.ptr] or T.texts[tostring(it.ptr)])) or ""
      end
      local row = 0
      for line in (tostring(text):gsub("\f", "\n") .. "\n"):gmatch("(.-)\n") do
        -- the score screens print single-spaced (the routine's rows land one
        -- under the other: the difficulty's number sits on "Difficulty")
        Font.draw(line, x * 8, (y + row) * 8)
        row = row + 1
      end
    end
    love.graphics.setColor(1, 1, 1, 1)
  end
end

-- split the captures at every TextBox (CreateFullscreenTextbox)
local function screens(cap)
  local out, cur = {}, nil
  for _, it in ipairs(cap) do
    if it.kind == "box" then cur = { it } out[#out + 1] = cur
    elseif cur then cur[#cur + 1] = it end
  end
  return out
end
M._screens = screens

function Commands.g2_arcade141_start_battle(ctx)
  local game, runner = ctx.game, ctx.runner
  local T, s = tables(game), state(ctx.save)
  if not (T and s) then return setVar(ctx, 0) end
  local Logger = require("src.core.Logger")
  local gen, why = M.generate(game)
  if not gen then
    Logger.warn("arcade141: " .. tostring(why))
    restoreOptions(ctx, s)
    return setVar(ctx, 0)
  end
  local key, row = trainerRow(game.data, gen.class)
  local name = row and ((row.partyNames and row.partyNames[gen.id]) or row.name) or "?"
  local opponent = { class = gen.class, classKey = key, name = name, party = {} }
  for i, mon in ipairs(gen.party) do opponent.party[i] = { prebuilt = mon } end
  local BattleState = require("src.battle.BattleState")
  local battle = BattleState.newBattleTowerTrainer(game, opponent)
  battle.battleTower = nil
  battle.prismArcade = true
  battle.prismTowerByte = gen.towerByte
  -- wInBattleTowerBattle = 6: `and 5` is set, so CatchPokemon_GiveExperience
  -- and BattleMenu_PackOrGuard return early; BATTLETYPE_CANLOSE (1)
  battle.noExp, battle.noItems, battle.canLose = true, true, true
  local rv = tostring(roundValue(T, s))
  battle.endBattleText = T.winText and (T.winText:gsub("{RAM:wBattleArcadeCurrentRound}", rv)) or nil
  -- r142: LoadArcadeTrainerData's loss pointer ("Round N lost."), which
  -- HandlePlayerBlackOut prints in place of the blackout lines
  battle.lossText = T.lossText and (T.lossText:gsub("{RAM:wBattleArcadeCurrentRound}", rv)) or nil
  s.lastOpponent = { class = gen.class, id = gen.id, species = {} }
  for i, mon in ipairs(gen.party) do s.lastOpponent.species[i] = mon.species .. "@" .. mon.level end
  Logger.info("arcade141: round " .. tostring(roundValue(T, s)) .. " vs " .. tostring(key) .. " " .. table.concat(s.lastOpponent.species, ","))
  local t0 = love and love.timer and love.timer.getTime() or os.clock()
  local result
  battle.onFinish = function(r)
    result = r
    if ctx.overworld and r ~= "win" then ctx.overworld:afterBattle(r, battle) end
    runner:resume()
  end
  ctx.g2ArcadeBattle141 = battle
  if ctx.overworld and ctx.overworld.pushBattle then ctx.overworld:pushBattle(battle) else game.stack:push(battle) end
  runner:yield()
  local secs = (love and love.timer and love.timer.getTime() or os.clock()) - t0
  local sc = M.score(game, result == "win", secs)
  if not sc then restoreOptions(ctx, s) return setVar(ctx, 0) end
  -- the party's nicknames where ScoreArcadeBattle places wPartyMonNicknames rows
  local names = {}
  local nn = T.ram.wPartyMonNicknames
  if nn then
    for i, mon in ipairs(game.save.party or {}) do
      local def = game.data.pokemon[mon.species]
      names[nn + (i - 1) * 11] = mon.nickname or (def and def.name) or ""
    end
  end
  for _, items in ipairs(screens(sc.capture)) do
    local done = false
    game.stack:push(Screen.new(game, T, items, names, sc.watch, function() done = true runner:resume() end))
    runner:yield()
    local _ = done
  end
  s.lastScreens = #screens(sc.capture)
  if sc.var == 0 then
    s.active = nil
    restoreOptions(ctx, s)
  end
  setVar(ctx, sc.var)
end

-- the callasm rows (Gen2HackParity merges these into its ASM table)
M.ASM = {
  BattleArcadeLobby_LegalityCheck = { "g2_arcade141_legality" },
  ChooseThreePartyMonsForBattle = { "g2_arcade141_choose" },
  CopyArcadeParty = { "g2_arcade141_copy_party" },
  InitializeArcadeRun = { "g2_arcade141_init_run" },
  IncrementArcadeRoundCounter = { "g2_arcade141_inc_round" },
  RestorePartyPPAndStatus = { "g2_arcade141_restore_pp" },
  StartArcadeBattle = { "g2_arcade141_start_battle" },
}

M._newCpu = newCpu
return M
