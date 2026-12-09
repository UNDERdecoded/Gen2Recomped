-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL AND PRISM: THE HACKS' OWN FIELD ROUTINES.
--
-- Each `callasm` / `special` below names a routine that exists only on the
-- hack.  Gen2ScriptVM merges ASM and SPECIALS into its own tables (exact
-- labels win, nothing that already lowers changes), and the commands read
-- their tables from data.field.polished / data.field.prismParity, which the
-- importer reads off the player's ROM (Gen2PolishedObjects /
-- Gen2PrismParity).  Nothing here holds cartridge data.

local Commands = require("src.script.Commands")
local Logger = require("src.core.Logger")

-- ASM: callasm target -> row; SPECIALS: special label -> command name;
-- LOWER: opcode -> function(ir) returning rows
local M = { ASM = {}, SPECIALS = {}, LOWER = {} }

-- Returns NOTHING on purpose: the commands below end with `return setVar(..)`,
-- and ScriptRunner reads a command's numeric return value as a row to jump to
-- (a grotto answering "1" restarted its own callback forever).
local function setVar(ctx, value)
  value = value or 0
  ctx.g2Var = value
  ctx.lastCheck = value ~= 0
end
M.setVar = setVar

local function field(ctx, key)
  local data = ctx.game and ctx.game.data
  local f = data and data.field
  return f and f[key] or nil
end

local function polished(ctx, key)
  local p = field(ctx, "polished")
  return p and p[key] or nil
end
M.polished = polished

local function rand(n) return love.math.random(0, n - 1) end
M.rand = rand

local DIR = { up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }

local function facingCell(ctx)
  local ow = ctx.overworld or (ctx.game and ctx.game.overworld)
  local p = ow and ow.player
  if not p then return nil end
  local d = DIR[p.facing] or DIR.down
  return (p.cellX or 0) + d[1], (p.cellY or 0) + d[2]
end
M.facingCell = facingCell

local function flagSet(ctx, n)
  local Flags = require("src.script.Flags")
  return Flags.get(ctx.save, require("src.script.Gen2Flags").eventFlag(n)) and true or false
end
M.flagSet = flagSet

-- ---------------------------------------------------------------------------
-- VERMILION GYM'S TRASH CANS (Polished Crystal).
--
-- SampleVermilionGymTrashCans: the first switch is can (Random & 15) - 1,
-- re-rolled on zero; the second is AdjacencyTable[first * 4 + (Random >> 4
-- & 3)] -- always a neighbour.  It runs on entering the gym (the map's
-- callback) and again whenever a wrong can resets the locks.
--
-- CheckVermilionGymTrashCan answers 1 when the faced can holds the switch the
-- player is up to.  Before the first switch either can may be it -- finding
-- the second one first makes it the first, and the OTHER becomes the one to
-- find next (`ld a, [wTrashCan1] / ld [wTrashCan2], a`).
-- ---------------------------------------------------------------------------
function Commands.g2_pc_trashcans_sample(ctx)
  local t = polished(ctx, "trashCans")
  if not (t and ctx.save) then return end
  local r
  repeat r = rand(256) until r % 16 ~= 0
  local first = r % 16 - 1
  local second = t.adjacency[first * 4 + math.floor(r / 16) % 4 + 1] or 0
  ctx.save.g2PolishedTrashCans = { first, second }
end

function Commands.g2_pc_trashcan_check(ctx)
  local t = polished(ctx, "trashCans")
  local cans = ctx.save and ctx.save.g2PolishedTrashCans
  if not (t and cans) then
    Commands.g2_pc_trashcans_sample(ctx)
    cans = ctx.save and ctx.save.g2PolishedTrashCans
    if not cans then return setVar(ctx, 0) end
  end
  local fx, fy = facingCell(ctx)
  if not fx then return setVar(ctx, 0) end
  local d = math.floor((fx + t.border - t.xBias) / 2)
  local e = math.floor((fy + t.border - t.yBias) / 2)
  local can = e * 5 + d
  if flagSet(ctx, t.firstEvent) then
    return setVar(ctx, can == cans[2] and 1 or 0)
  end
  if can == cans[1] then return setVar(ctx, 1) end
  if can == cans[2] then
    cans[2] = cans[1]
    return setVar(ctx, 1)
  end
  return setVar(ctx, 0)
end

M.ASM.SampleVermilionGymTrashCans = { "g2_pc_trashcans_sample" }
M.ASM.CheckVermilionGymTrashCan = { "g2_pc_trashcan_check" }

-- ---------------------------------------------------------------------------
-- ROUTINES WHOSE ROWS DEPEND ON THE IMPORTED DATA: the importer reads which
-- labels / BB:AAAA blocks are bridge pokes etc., and the lowering asks here.
-- ---------------------------------------------------------------------------
local function loadedField()
  local Data = package.loaded["src.core.Data"]
  return type(Data) == "table" and type(Data.field) == "table" and Data.field or nil
end

M.dynamic = {}

function M.asmRow(target)
  if type(target) ~= "string" then return nil end
  local row = M.ASM[target]
  if row then return row end
  local f = loadedField()
  if not f then return nil end
  for _, probe in ipairs(M.dynamic) do
    local r = probe(f, target)
    if r then return r end
  end
  return nil
end

-- THE LAYERED BRIDGES (Polished Crystal).  `pokes[target]` is the routine's
-- list of { offset into wOverworldMapBlocks, block }; the buffer is the map
-- plus a three-block border on every side, so the stride is width + 6.
M.dynamic[#M.dynamic + 1] = function(f, target)
  local b = f.polished and f.polished.bridges
  if not b then return nil end
  local p = b.pokes and b.pokes[target]
  local f = b.finish and b.finish[target]
  if p and f then return { "g2_pc_bridge_step", target } end
  if p then return { "g2_pc_block_pokes", target } end
  if f then return { "g2_pc_bridge_finish", target } end
  return nil
end

function Commands.g2_pc_block_pokes(ctx, target)
  local b = polished(ctx, "bridges")
  local list = b and b.pokes and b.pokes[target]
  local ow = ctx.overworld
  if not (list and ow and ow.map) then return end
  local width = ow.map.def and tonumber(ow.map.def.width)
  if not width then return end
  local stride = width + 6
  local changed = false
  for _, p in ipairs(list) do
    local bx = p[1] % stride - 3
    local by = math.floor(p[1] / stride) - 3
    if bx >= 0 and by >= 0 and bx < width then
      ow.map:setBlock(bx, by, p[2])
      changed = true
    end
  end
  if changed and ow.map.renderer then
    ow.map.renderer:rebuild()
    ow.map.blocksDirty = nil
  end
end

-- ---------------------------------------------------------------------------
-- HIDDEN GROTTOES (Polished Crystal).  A grotto bg event runs
-- `setval <grotto> / jumpstd tree|cavegrotto`; the std stores the number
-- (StoreCurHiddenGrotto), asks, backs the current map up and warps into the
-- shared grotto map.  Its callback asks InitializeHiddenGrotto what is in
-- there today and shows the matching object; the scripts behind them read
-- GetHiddenGrottoContents and empty the grotto (kind 4).
-- ---------------------------------------------------------------------------
local function grotto(ctx)
  local g = polished(ctx, "grottoes")
  if not (g and ctx.save) then return nil end
  local s = ctx.save.g2Grotto or { contents = {} }
  ctx.save.g2Grotto = s
  s.contents = s.contents or {}
  return g, s
end

local function weightedPick(list)
  if type(list) ~= "table" or not list.total or list.total < 1 then return nil end
  local a = rand(list.total)
  for _, pair in ipairs(list) do
    a = a - pair[1]
    if a < 0 then
      if pair[1] == 0xFF then return 0 end
      return pair[2]
    end
  end
  return nil
end

local function grottoRow(g, s)
  local cur = tonumber(s.cur) or 0
  return g.rows and g.rows[cur], cur
end

function Commands.g2_pc_grotto_store(ctx)
  local g, s = grotto(ctx)
  if s then s.cur = tonumber(ctx.g2Var) or 0 end
end

-- _HiddenGrottoBackupMap copies wMapGroup/Number into wBackupMapGroup/Number;
-- with the grotto's own warp number (data byte 0, which InitializeHiddenGrotto
-- writes to wBackupWarpNumber) that is where the grotto's LAST_WARP exit goes
function Commands.g2_pc_grotto_backup(ctx)
  local g, s = grotto(ctx)
  local ow = ctx.overworld
  if not (g and ow and ow.map) then return end
  local row = grottoRow(g, s)
  local def = ow.map.def
  local warp = row and def and def.warps and def.warps[row[1]]
  local backup
  if warp then
    backup = { id = ow.map.id, x = warp.x, y = warp.y }
  else
    backup = { id = ow.map.id, x = ow.player.cellX, y = ow.player.cellY }
  end
  ow.backupWarp = backup
  ctx.save.backupWarp = backup
end

function Commands.g2_pc_grotto_init(ctx)
  local g, s = grotto(ctx)
  if not g then return setVar(ctx, 0) end
  local row, cur = grottoRow(g, s)
  if not row then return setVar(ctx, 0) end
  -- TryResetHiddenGrottoes: once a day (wDailyFlags4), everything refills
  local today = os.date("%Y-%m-%d")
  if s.day ~= today then
    s.day = today
    s.contents = {}
  end
  local have = s.contents[cur]
  if have and have[1] and have[1] ~= 0 then return setVar(ctx, have[1]) end
  local kind, value, form
  local Flags = require("src.script.Flags")
  local firstName = g.firstEvent and require("src.script.Gen2Flags").eventFlag(g.firstEvent)
  local pick = 0
  if firstName and Flags.get(ctx.save, firstName) then pick = rand(5) end
  if pick == 0 then
    if firstName then Flags.set(ctx.save, firstName) end
    local i = weightedPick(g.mons) or 0
    kind, value, form = 1, row[4 + i * 2], row[5 + i * 2]
  elseif pick % 2 == 1 then
    kind, value = 2, weightedPick(g.items)
    if value == 0xFF or value == nil then value = row[2] end
  else
    kind, value = 3, weightedPick(g.hiddenItems) or row[2]
  end
  s.contents[cur] = { kind, value or 0, form or 0 }
  -- the grotto's Pokemon object (sprite byte $F4) wears what was just drawn;
  -- the cartridge runs this callback before the objects are built, the port
  -- after, so the sheet is re-resolved here
  local ow = ctx.overworld
  local data = ctx.game and ctx.game.data
  if ow and data then
    for _, list in ipairs({ ow.npcs or {}, ow.npcPool or {} }) do
      for _, npc in pairs(list) do
        if npc.def and npc.def.sprite == "SPRITE_GROTTO_MON" and npc.refreshSprite then
          pcall(npc.refreshSprite, npc, data)
        end
      end
    end
  end
  return setVar(ctx, kind)
end

function Commands.g2_pc_grotto_contents(ctx)
  local g, s = grotto(ctx)
  local have = s and s.contents[tonumber(s.cur) or 0]
  ctx.g2GrottoForm = have and have[3] or 0
  return setVar(ctx, have and have[2] or 0)
end

function Commands.g2_pc_grotto_emptied(ctx)
  local g, s = grotto(ctx)
  local have = s and s.contents[tonumber(s.cur) or 0]
  if have then have[1] = 4 end
end

-- Script_loadgrottomon: the stored species and form, at the grotto's level
-- run through AdjustLevelForBadges (a level of $65 and up is an offset from
-- BadgeBaseLevels[badge count], clamped to 2..99)
function Commands.g2_pc_grotto_mon(ctx)
  local g, s = grotto(ctx)
  local have = s and s.contents[tonumber(s.cur) or 0]
  local row = g and grottoRow(g, s)
  if not (have and row) then return end
  local species = (have[2] or 0) + ((math.floor((have[3] or 0) / 0x20) % 2 == 1) and 256 or 0)
  local level = row[3] or 5
  if level >= 0x65 then
    local badges = require("src.inventory.Badges").count(ctx.game and ctx.game.data, ctx.save) or 0
    local base = g.badgeBase and g.badgeBase[math.min(badges, #g.badgeBase - 1) + 1] or 0
    local a = (base + level - 0xB2) % 256
    if a < 2 then level = 2
    elseif a < 100 then level = a
    elseif a < 0xB2 then level = 99
    else level = 2 end
  end
  ctx.g2Wild = { species = string.format("SPECIES_%03d", species), level = level }
  ctx.g2Trainer = nil
end

M.LOWER.loadgrottomon = function() return { { "g2_pc_grotto_mon" } } end
M.SPECIALS.InitializeHiddenGrotto = "g2_pc_grotto_init"
M.SPECIALS.GetHiddenGrottoContents = "g2_pc_grotto_contents"
M.SPECIALS.EmptiedHiddenGrotto = "g2_pc_grotto_emptied"
M.dynamic[#M.dynamic + 1] = function(f, target)
  local g = f.polished and f.polished.grottoes
  if not g then return nil end
  for _, k in ipairs(g.store or {}) do if k == target then return { "g2_pc_grotto_store" } end end
  for _, k in ipairs(g.backup or {}) do if k == target then return { "g2_pc_grotto_backup" } end end
  return nil
end

-- ---------------------------------------------------------------------------
-- shared helpers: the party picker SelectMonFromParty opens, and the WRAM
-- mirror the scripts' readmem / writemem use
-- ---------------------------------------------------------------------------
local function pickPartyMon(ctx)
  local game, runner = ctx.game, ctx.runner
  if not (game and runner) then return nil end
  local picked
  require("src.ui.Screens").push(game, "PartyMenu", {
    pickOnly = true,
    onCancel = function() runner:resume() end,
    onSwitch = function(mon) picked = mon runner:resume() end,
  })
  runner:yield()
  return picked
end
M.pickPartyMon = pickPartyMon

local function partySlot(ctx, mon)
  for i, m in ipairs(ctx.save and ctx.save.party or {}) do
    if m == mon then return i end
  end
  return nil
end
M.partySlot = partySlot

local function wram(ctx)
  if not ctx.save then return {} end
  ctx.save.g2Wram = ctx.save.g2Wram or {}
  return ctx.save.g2Wram
end
M.wram = wram

local function wramAddr(ctx, name)
  local w = polished(ctx, "wram")
  return w and w[name]
end
M.wramAddr = wramAddr

local function speciesNumber(id)
  return tonumber(tostring(id or ""):match("(%d+)%s*$")) or 0
end
M.speciesNumber = speciesNumber

-- the mon a special picked, as SelectMonFromParty leaves it: the nickname in
-- the string buffer, wCurPartySpecies for a following `readmem` + `pokepic`
local function adoptPicked(ctx, mon)
  ctx.g2FieldMon = mon
  local def = ctx.game.data.pokemon[mon.species]
  ctx.game.stringBuffer = mon.nickname or (def and def.name) or mon.species
  local at = wramAddr(ctx, "wCurPartySpecies")
  if at then wram(ctx)[at] = speciesNumber(mon.species) % 256 end
end
M.adoptPicked = adoptPicked

-- ---------------------------------------------------------------------------
-- MINT TEA (Celadon Mansion's manager, Polished Crystal).
--
-- Special_MintTeaPickMon: the party picker; 0 backed out, 1 an egg, 2 a mon
-- (remembered in wMintTeaPartyMon).  The script then writes the two flavour
-- menus' answers (1-5) to wMintTeaLikedFlavor / wMintTeaDislikedFlavor, and
-- Special_MintTeaChangeNature makes the nature (liked - 1) * 5 + (disliked -
-- 1) -- the personality byte's low five bits -- recalculates the stats and
-- answers disliked - liked: zero is a neutral tea.
-- ---------------------------------------------------------------------------
function Commands.g2_pc_mint_pick(ctx)
  local mon = pickPartyMon(ctx)
  if not mon then return setVar(ctx, 0) end
  if mon.isEgg or mon.egg then return setVar(ctx, 1) end
  adoptPicked(ctx, mon)
  ctx.g2MintMon = mon
  return setVar(ctx, 2)
end

function Commands.g2_pc_mint_change(ctx)
  local mem = wram(ctx)
  local liked = mem[wramAddr(ctx, "wMintTeaLikedFlavor") or -1] or 1
  local disliked = mem[wramAddr(ctx, "wMintTeaDislikedFlavor") or -1] or 1
  local mon = ctx.g2MintMon or ctx.g2FieldMon
  if mon then
    -- the five-bit nature field, then CalcPkmnStats (Stats.calc scales by
    -- it: Gen2PolishedNature)
    mon.pcNature = ((liked - 1) * 5 + (disliked - 1)) % 32
    local def = ctx.game.data.pokemon[mon.species]
    if def then
      local Stats = require("src.pokemon.Stats")
      local full = mon.stats and mon.hp and mon.hp >= (mon.stats.hp or 0)
      mon.stats = Stats.calc(def, mon.level or 1, mon.dvs or {}, mon.statExp, nil, mon.pcNature)
      mon.hp = full and mon.stats.hp or math.min(mon.hp or mon.stats.hp, mon.stats.hp)
    end
    adoptPicked(ctx, mon)
  end
  return setVar(ctx, (disliked - liked) % 256)
end

M.SPECIALS.Special_MintTeaPickMon = "g2_pc_mint_pick"
M.SPECIALS.Special_MintTeaChangeNature = "g2_pc_mint_change"

-- ---------------------------------------------------------------------------
-- THE ITEM MANIACS (Polished Crystal: fossil, gourmet and ore buyers).
--
--   special Special_ChooseItem       the bag, picking; 0 backed out, 1 an
--                                    item (left in wCurItem for the script's
--                                    own `readmem` + `takeitem $FF`)
--   special Get<X>ManiacPrice        1 and the price in hMoneyTemp when the
--                                    item is on that maniac's list, else 0
--   special Give_hMoneyTemp          pays hMoneyTemp out
-- ---------------------------------------------------------------------------
local function itemNumber(id)
  return tonumber(id) or tonumber(tostring(id or ""):match("(%d+)%s*$")) or 0
end

function Commands.g2_pc_choose_item(ctx)
  local game, runner = ctx.game, ctx.runner
  setVar(ctx, 0)
  if not (game and runner) then return end
  local chosen
  require("src.ui.Screens").push(game, "BagMenu", {
    pick = true,
    onPick = function(item) chosen = item runner:resume() end,
    onCancel = function() runner:resume() end,
  })
  runner:yield()
  if not chosen then return end
  local n = itemNumber(chosen)
  if n == 0 then return end
  ctx.g2ChosenItem = n
  local at = wramAddr(ctx, "wCurItem")
  if at then wram(ctx)[at] = n % 256 end
  local def = game.data.items and game.data.items[string.format("ITEM_%03d", n)]
  game.stringBuffer = def and def.name or game.stringBuffer
  return setVar(ctx, 1)
end

local function maniacPrice(kind)
  return function(ctx)
    local m = polished(ctx, "maniacs")
    local rows = m and m[kind]
    local item = ctx.g2ChosenItem
    setVar(ctx, 0)
    if not (rows and item) then return end
    for _, r in ipairs(rows) do
      if r[1] == item then
        ctx.g2MoneyTemp = r[2]
        ctx.game.stringBuffer = tostring(r[2])
        return setVar(ctx, 1)
      end
    end
  end
end
Commands.g2_pc_fossil_price = maniacPrice("Fossil")
Commands.g2_pc_gourmet_price = maniacPrice("Gourmet")
Commands.g2_pc_ore_price = maniacPrice("Ore")

function Commands.g2_pc_give_money_temp(ctx)
  local amount = tonumber(ctx.g2MoneyTemp) or 0
  if amount > 0 then Commands.give_money(ctx, amount) end
end

M.SPECIALS.Special_ChooseItem = "g2_pc_choose_item"
M.SPECIALS.GetFossilManiacPrice = "g2_pc_fossil_price"
M.SPECIALS.GetGourmetManiacPrice = "g2_pc_gourmet_price"
M.SPECIALS.GetOreManiacPrice = "g2_pc_ore_price"
M.SPECIALS.Give_hMoneyTemp = "g2_pc_give_money_temp"

-- CheckForLures: bit n set when the n-th lure key item is in the bag
function Commands.g2_pc_check_lures(ctx)
  local list = polished(ctx, "lures") or {}
  local inv = ctx.save and ctx.save.inventory or {}
  local v = 0
  for i, id in ipairs(list) do
    if (tonumber(inv[string.format("KEY_ITEM_%03d", id)]) or 0) > 0 then
      v = v + 2 ^ (i - 1)
    end
  end
  return setVar(ctx, v)
end
M.ASM.CheckForLures = { "g2_pc_check_lures" }

-- GetCurBoxName: the current box's name into the string buffer
function Commands.g2_pc_cur_box_name(ctx)
  local save = ctx.save
  if not save then return end
  local i = tonumber(save.currentBox) or 1
  local name = save.boxNames and save.boxNames[i]
  ctx.game.stringBuffer = name or ("BOX " .. tostring(i))
end
M.SPECIALS.GetCurBoxName = "g2_pc_cur_box_name"

-- A FLAG ROUTINE the importer translated op for op (Gen2PolishedObjects
-- flagRoutine): `hl` / `de` / `b` loads, bit / res / set on [hl] (an event
-- flag when hl is inside wEventFlags, else the WRAM mirror), EngineFlagAction
-- (b = 2: test flag de; Z when clear), jr / ret on Z, `ld a, [hl] / and a`.
-- `call z` (the roamers' respawn) is not modelled and is skipped.
local function runFlagRoutine(ctx, r)
  if not (r and r.ops) then return end
  local Flags = require("src.script.Flags")
  local Gen2Flags = require("src.script.Gen2Flags")
  local index = {}
  for i, o in ipairs(r.ops) do index[o.at] = i end
  local hl, de, b, a, z = 0, 0, 0, 0, false
  local mem = wram(ctx)
  local function eventOf(addr, bit)
    local off = addr - r.eventBase
    if off >= 0 and off < 0x200 then return Gen2Flags.eventFlag(off * 8 + bit) end
    return nil
  end
  local pc, guard = 1, 0
  while pc and pc <= #r.ops and guard < 4096 do
    guard = guard + 1
    local o = r.ops[pc]
    local nextPc = pc + 1
    if o.op == "hl" then hl = o.v
    elseif o.op == "de" then de = o.v
    elseif o.op == "b" then b = o.v
    elseif o.op == "bit" or o.op == "res" or o.op == "set" then
      local ev = eventOf(hl, o.bit)
      if ev then
        if o.op == "bit" then z = not Flags.get(ctx.save, ev)
        elseif o.op == "res" then Flags.clear(ctx.save, ev)
        else Flags.set(ctx.save, ev) end
      else
        local v = tonumber(mem[hl]) or 0
        local m = 2 ^ o.bit
        local on = math.floor(v / m) % 2 == 1
        if o.op == "bit" then z = not on
        elseif o.op == "res" and on then mem[hl] = v - m
        elseif o.op == "set" and not on then mem[hl] = v + m end
      end
    elseif o.op == "engine" then
      local name = Gen2Flags.scriptFlag and Gen2Flags.scriptFlag(de)
      if b == 2 then z = not (name and Flags.get(ctx.save, name)) end
    elseif o.op == "lda" then a = tonumber(mem[hl]) or 0
    elseif o.op == "anda" then z = a == 0
    elseif o.op == "jr" then
      if o.cond == nil or (o.cond == "z") == z then nextPc = index[o.to] end
    elseif o.op == "ret" then
      if o.cond == nil or (o.cond == "z") == z then return end
    end
    pc = nextPc
  end
end
M.runFlagRoutine = runFlagRoutine

function Commands.g2_pc_respawn_one_offs(ctx)
  runFlagRoutine(ctx, polished(ctx, "respawnOneOffs"))
end
M.SPECIALS.RespawnOneOffs = "g2_pc_respawn_one_offs"

-- THE ODD EGG / MYSTRI EGG (Polished Crystal, GiveSpecialEgg 1A:$593d).
-- Answers 1 into the party, 2 into a box, 0 no room anywhere -- the three-way
-- the Day-Care man and Mystri Stage scripts branch on.
function M.givePolishedEgg(ctx, which)
  local e = polished(ctx, "oddEggs")
  local data = ctx.game and ctx.game.data
  if not (e and data and ctx.save) then return setVar(ctx, 0) end
  local rec
  if which == "mystri" then
    rec = e.mystri
  else
    local roll = rand(100)
    for i, thr in ipairs(e.probabilities or {}) do
      if roll < thr then rec = e.eggs[i] break end
    end
    rec = rec or e.eggs[#e.eggs]
  end
  if not rec then return setVar(ctx, 0) end
  local species = rec[1] + ((math.floor((rec[2] or 0) / 0x20) % 2 == 1) and 256 or 0)
  local id = string.format("SPECIES_%03d", species)
  if not data.pokemon[id] then return setVar(ctx, 0) end
  local mon = require("src.pokemon.Pokemon").new(data, id, 1)
  local order = data.constants and data.constants.moveOrder or {}
  mon.moves = {}
  for k = 3, 6 do
    local m = rec[k]
    if m and m > 0 then
      local mid = order[m] or string.format("MOVE_%03d", m)
      local md = data.moves and data.moves[mid]
      mon.moves[#mon.moves + 1] = { id = mid, pp = md and md.pp or 0 }
    end
  end
  -- three DV bytes (HP/Atk, Def/Spe, SAt/SDf) in Crystal's two-byte shape
  local d1, d2, d3 = rec[7] or 0, rec[8] or 0, rec[9] or 0
  local atk, dfn, spd, spc = d1 % 16, math.floor(d2 / 16), d2 % 16, math.floor(d3 / 16)
  mon.dvs = { attack = atk, defense = dfn, speed = spd, special = spc,
              hp = math.floor(d1 / 16) }
  -- all six with Polished Crystal's stat model in (Gen2PolishedStats)
  if require("src.pokemon.Gen2PolishedStats").active(data) then
    mon.dvs = require("src.pokemon.Gen2PolishedStats").fromBytes(d1, d2, d3)
  end
  mon.pcPersonality = rec[10]
  -- round 114: what GiveSpecialEgg writes beside the record.  The form byte
  -- is the record's (the egg bit, the form, species > 255) OR'd with the Odd
  -- Egg's random gender bit; the nature rides in the personality's low bits;
  -- the egg starts at the routine's own cycle count, not the species'.
  local formByte = rec[2] or 0
  if which ~= "mystri" and tonumber(e.genderMask) and rand(2) == 1 then formByte = formByte + e.genderMask end
  local form = formByte % 0x20
  if form > 1 then mon.form = form end
  local def = data.pokemon[id]
  local ratio = def and tonumber(def.genderRatio)
  if tonumber(e.genderMask) and ratio and ratio ~= 0 and ratio < 254 then
    mon.gender = math.floor(formByte / e.genderMask) % 2 == 1 and "female" or "male"
  end
  local nature = (tonumber(rec[10]) or 0) % 32
  mon.pcNature = nature < 25 and nature or nil
  if tonumber(e.caughtBall) then mon.caughtData = e.caughtBall * 256 end
  mon.isEgg = true
  mon.nickname = "EGG"
  mon.happiness = 20
  pcall(function() mon.eggSteps = require("src.pokemon.DayCare").eggSteps(data, id) end)
  if tonumber(e.cycles) then mon.eggSteps = e.cycles * 256 end
  local Party = require("src.pokemon.Party")
  if Party.add(ctx.save.party, mon) then return setVar(ctx, 1) end
  local ok, stored = pcall(function() return require("src.pokemon.Boxes").deposit(ctx.save, mon) end)
  ctx.g2LastDepositBox = ok and stored or nil
  return setVar(ctx, (ok and stored) and 2 or 0)
end

function Commands.g2_pc_give_mystri_egg(ctx) M.givePolishedEgg(ctx, "mystri") end
M.SPECIALS.GiveMystriEgg = "g2_pc_give_mystri_egg"

-- Special_CurBoxFullCheck (12:$4ba6): 0 when a boxed gift went to the CURRENT
-- box; otherwise the current box moves to the one it went to and the answer
-- is nonzero (the next GetCurBoxName then names that box).
function Commands.g2_pc_cur_box_full_check(ctx)
  local box = ctx.g2LastDepositBox
  if ctx.save and box and box ~= ctx.save.currentBox then
    ctx.save.currentBox = box
    return setVar(ctx, box)
  end
  setVar(ctx, 0)
end
M.SPECIALS.Special_CurBoxFullCheck = "g2_pc_cur_box_full_check"

-- `trainerpic <class>` (Script_trainerpic -> Trainerpic, 09:$45fe): the
-- trainer class's pic in the same box `pokepic` opens ($00 = the script
-- variable), closed again by `closepokepic`.
function Commands.g2_pc_trainerpic(ctx, class)
  local ow, game = ctx.overworld, ctx.game
  if not (ow and game) then return end
  class = tonumber(class) or 0
  if class == 0 then class = tonumber(ctx.g2Var) or 0 end
  local trainer
  for _, t in pairs(game.data.trainers or {}) do
    if type(t) == "table" and tonumber(t.index) == class then trainer = t break end
  end
  local path = trainer and require("src.battle.BattleState").trainerPicPath(game.data, trainer)
  if not path then return end
  if ow.pokepicBox then ow.pokepicBox:remove() end
  local box = require("src.ui.PicBox").new(game, {
    path = path, passive = true, overworld = ow,
  })
  ow.pokepicBox = box
  game.stack:push(box)
end
M.LOWER.trainerpic = function(ir) return { { "g2_pc_trainerpic", ir[2] } } end

-- `warpmod <warp>, <group>, <map>` (Script_warpmod 25:$70e1): writes
-- wBackupWarpNumber / wBackupMapGroup / wBackupMapNumber -- the store a
-- LAST_WARP exit reads -- so the next "go back" door leads there instead.
function Commands.g2_pc_warpmod(ctx, warp, group, number)
  local data = ctx.game and ctx.game.data
  if not data then return end
  local mapId = type(group) == "string" and data.maps[group] and group or nil
  if not mapId and tonumber(group) and tonumber(number) then
    mapId = require("src.script.Gen2PrismTables").mapByGroupNumber(ctx, tonumber(group), tonumber(number))
  end
  local def = mapId and data.maps[mapId]
  local w = def and def.warps and def.warps[tonumber(warp) or 1]
  if not w then return end
  local backup = { id = mapId, x = w.x, y = w.y }
  if ctx.overworld then ctx.overworld.backupWarp = backup end
  ctx.save.backupWarp = backup
end
M.LOWER.warpmod = function(ir) return { { "g2_pc_warpmod", ir[2], ir[3], ir[4] } } end

-- `setquantity` (25:$7479): wItemQuantityChangeBuffer = the script variable
function Commands.g2_pc_setquantity(ctx)
  ctx.g2ItemQuantity = tonumber(ctx.g2Var) or 0
end
M.LOWER.setquantity = function() return { { "g2_pc_setquantity" } } end

-- ===========================================================================
-- PRISM
-- ===========================================================================
local function prism(ctx, key)
  local p = field(ctx, "prismParity")
  return p and p[key] or nil
end

-- `varblocks <table>` (VariableBlocks, 09:$64a2): each entry picks one block
-- by event flags -- n flags make an index into 2^n blocks, or a list is
-- searched for the first flag that holds.  This is the Goldenrod switch
-- puzzle's doors and every other map whose shape follows its story flags.
local function flagCond(ctx, f)
  local on = flagSet(ctx, f.flag)
  if f.neg then on = not on end
  return on
end

function Commands.g2_prism_varblocks(ctx, tbl)
  local ow = ctx.overworld
  local list = type(tbl) == "table" and tbl.varblocks
  if not (list and ow and ow.map) then return end
  local changed = false
  for _, e in ipairs(list) do
    local block
    if e.flags then
      local c = 0
      for _, f in ipairs(e.flags) do c = c * 2 + (flagCond(ctx, f) and 1 or 0) end
      block = e.blocks and e.blocks[c + 1]
    else
      block = e.default
      for _, f in ipairs(e.list or {}) do
        if flagCond(ctx, f) then block = f.block break end
      end
    end
    if block and block ~= 0xFF then
      ow.map:setBlock(e.bx, e.by, block)
      changed = true
    end
  end
  if changed and ow.map.renderer then
    ow.map.renderer:rebuild()
    ow.map.blocksDirty = nil
  end
end
M.LOWER.varblocks = function(ir) return { { "g2_prism_varblocks", ir[2] } } end

-- `callasmf <routine>`: callasm whose answer the next `sif` reads.  The rows
-- are the callasm ones; their commands already leave the answer where `sif`
-- looks (setVar sets both the variable and the last check).
M.LOWER.callasmf = function(ir)
  local row = M.asmRow(ir[2])
  if not row then return {} end
  local copy = {}
  for i = 1, #row do copy[i] = row[i] end
  return { copy }
end

-- RemoveSecondPartyMember (1D:$6983), Laurel Forest's Pokemon-only stretch.
-- If party mon 2's OT is the forest's own name ("Wild" on this build) it is
-- the one the player was walking as and it REPLACES mon 1, the answer being
-- mon 1's species; otherwise mon 2 simply leaves, the answer being its
-- species.  Either way one mon is left, and a fainted one gets 1 HP back.
function Commands.g2_prism_remove_second(ctx)
  local party = ctx.save and ctx.save.party
  if not (party and party[1]) then return setVar(ctx, 0) end
  local second = party[2]
  if not second then return setVar(ctx, 0) end
  local ot = prism(ctx, "laurelOt")
  local answer
  if ot and second.ot == ot then
    answer = speciesNumber(party[1].species)
    party[1] = second
  else
    answer = speciesNumber(second.species)
  end
  for i = #party, 2, -1 do table.remove(party, i) end
  local lead = party[1]
  if lead and (tonumber(lead.hp) or 0) <= 0 then lead.hp = 1 end
  return setVar(ctx, answer % 256)
end
M.ASM.RemoveSecondPartyMember = { "g2_prism_remove_second" }

-- DoRespawnableEventMonFlagActionFromScript: is the event mon the variable
-- names (1-based into RespawnableEventMonFlags) flagged?
function Commands.g2_prism_respawn_check(ctx)
  local list = prism(ctx, "respawnable")
  local n = tonumber(ctx.g2Var) or 0
  local ev = list and list[n]
  if not ev then return setVar(ctx, 0) end
  return setVar(ctx, flagSet(ctx, ev) and 1 or 0)
end
M.ASM.DoRespawnableEventMonFlagActionFromScript = { "g2_prism_respawn_check" }

-- CheckAsh (45:$7820), the Soot Sack's ash against a price: CompareFunds
-- walks `width` bytes of the counter against the halfword variable's bytes in
-- memory order -- 1 equal, 2 short (the subtraction borrowed), 0 enough.
function Commands.g2_prism_check_ash(ctx)
  local a = prism(ctx, "ash")
  if not a then return setVar(ctx, 2) end
  local mem = wram(ctx)
  local hw = tonumber(ctx.g2HalfwordVar) or 0
  local other = { hw % 256, math.floor(hw / 256) % 256 }
  for i = 0, (a.width or 2) - 1 do
    local mine = tonumber(mem[a.address + i]) or 0
    local theirs = other[i + 1] or 0
    if mine ~= theirs then return setVar(ctx, mine < theirs and 2 or 0) end
  end
  return setVar(ctx, 1)
end
M.ASM.CheckAsh = { "g2_prism_check_ash" }

-- Laurel Forest's inline block after its battle (1D:$6e93): `ld a,
-- [wBattleResult] / and $3f / ldh [hScriptVar], a` -- the result again, as
-- Script_startbattle left it (WIN 0, LOSE 1, DRAW 2)
function Commands.g2_prism_battle_result(ctx)
  setVar(ctx, Commands.G2_BATTLE_RESULT and Commands.G2_BATTLE_RESULT[ctx.lastBattleResult] or 0)
end
M.ASM["1D:6E93"] = { "g2_prism_battle_result" }

-- Route 47's triggers: the pokes and the finish in one inline block
function Commands.g2_pc_bridge_step(ctx, target)
  Commands.g2_pc_block_pokes(ctx, target)
  Commands.g2_pc_bridge_finish(ctx, target)
end

function Commands.g2_pc_bridge_finish(ctx, target)
  local b = polished(ctx, "bridges")
  local f = b and b.finish and b.finish[target]
  if not f then return end
  if f.scene ~= nil then Commands.g2_set_scene(ctx, "", f.scene) end
  if f.onBridge ~= nil and ctx.save then ctx.save.g2WalkingOnBridge = f.onBridge end
end

-- round 109's field routines (cut / rock items, apricorns, the Rugged Road
-- and Snowtop callbacks, lures, Rei, the shiny Ditto ...)
require("src.script.Gen2HackField").install(M)
-- round 110: Hyper Training and the EV fix-up (Gen2PolishedStats)
require("src.script.Gen2PolishedTraining").install(M)
-- round 110: Prism's multi-exit asm blocks (Merson, the Spurge gym)
require("src.script.Gen2PrismAsmBlocks").install(M)
-- round 111: Psychic Inver's inverse battle (Polished Crystal)
require("src.script.Gen2PolishedInver").install(M)
-- round 111: the EV / IV judge (Polished Crystal)
require("src.script.Gen2PolishedJudge").install(M)
-- round 115: the tutor's wScriptVar is the move (0 = the move reminder)
require("src.script.Gen2PolishedTutor").install(M)
-- round 118: Prism's park minigame, QR code signs and smelting
require("src.script.Gen2PrismField118").install(M)
-- round 127: Lyra's next-move call, the Bug Contest placings (Gen2NumFill127)
pcall(function() require("src.script.Gen2NumFill127").install(M) end)
-- round 128: held yes/no boxes, Elm's evolution call (Gen2YesNo128, Gen2Elm128)
pcall(function() require("src.script.Gen2YesNo128").install() end)
pcall(function() require("src.script.Gen2Elm128").install(M) end)
pcall(function() require("src.script.Gen2Contest128").install() end) -- r128: placings skip scaffold trainer rows
-- r141: Prism's Battle Arcade callasm rows (src/script/Gen2PrismArcade141.lua)
pcall(function()
  for target, row in pairs(require("src.script.Gen2PrismArcade141").ASM) do
    if M.ASM[target] == nil then M.ASM[target] = row end
  end
end)
-- r142: Polished's Battle Tower / Factory specials (src/script/Gen2PolishedTower142.lua)
pcall(function()
  for label, cmd in pairs(require("src.script.Gen2PolishedTower142").SPECIALS) do
    if M.SPECIALS[label] == nil then M.SPECIALS[label] = cmd end
  end
end)

return M
