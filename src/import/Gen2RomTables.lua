-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2: the small tables the field and battle runtimes used to carry as hand
-- copies, read off the player's ROM instead (round 117;
-- field.gen2RomTables).  Every reader walks the routine that uses its table,
-- so a cartridge without that routine (or laid out another way) contributes
-- nothing for it and the runtime falls back to "not on this cartridge".
-- Nothing here holds cartridge data.
--
--   magikarp     CalcMagikarpLength: `ld hl, MagikarpLengths`, the `ld a, n`
--                start index and the `cp n / jr c` end of its .read loop;
--                rows of `dw threshold, db divisor`
--   apricorns    FindApricornsInBag's ApricornBalls: `db apricorn, ball` to $FF
--   roam         InitRoamMons run as straight-line code (ld a / inc a /
--                xor a / ld [nn], a) over wRoamMon1..3 (species, level, map
--                group, map number), and RoamMaps: `map, db n, n x map, db 0`
--                rows to $FF
--   gsBall       Crystal's GoldenrodPokecenter1F_GSBallSceneLeft.gsball
--                (`checkevent <got it>`, then the other `setevent`) and the
--                first `setevent` of HallOfFameEnterScript
--   initialEvents  every event the new-game set turns on (the importer's own
--                gen2InitialEvents walk)
--   givebadge    Script_givebadge: `cp n / jr c / xor m` (the Kanto fold) and
--                `ld de, k / add a, e` (the EngineFlags row of badge 0)
--   craft        Prism's GiveCraftingEXPScript `loadarray`: rows of
--                `dw level byte, dw text`
--   unown        UnlockedUnownLetterSets: dw pointers, each set of letters
--                ended by $FF, and wUnlockedUnowns
--   typeBoost    TypeBoostItems: `db held effect, type` to $FF
--   cardFlip     PlaceCardFaceDown's `ld de, <stamp>` (5 x 6 tiles) and the
--                `ld [hl], n` pairs of CardFlip_BlankDiscardedCardSlot's
--                twelve arms
local M = {}

local function byte(x, bank, a)
  local ok, v = pcall(function() return x.rom:byte(bank, a) end)
  return ok and v or nil
end
local function word(x, bank, a)
  local lo, hi = byte(x, bank, a), byte(x, bank, a + 1)
  return lo and hi and lo + hi * 256 or nil
end

-- SM83 instruction lengths for a linear walk (operands never read as ops)
local LEN = {}
for _, o in ipairs({ 0x06, 0x0E, 0x16, 0x1E, 0x26, 0x2E, 0x36, 0x3E, 0xC6, 0xCE, 0xD6, 0xDE,
    0xE6, 0xEE, 0xF6, 0xFE, 0x18, 0x20, 0x28, 0x30, 0x38, 0xE0, 0xF0, 0xE8, 0xF8, 0xCB, 0x10 }) do
  LEN[o] = 2
end
for _, o in ipairs({ 0x01, 0x11, 0x21, 0x31, 0x08, 0xC2, 0xC3, 0xC4, 0xCA, 0xCC, 0xCD, 0xD2,
    0xD4, 0xDA, 0xDC, 0xEA, 0xFA }) do
  LEN[o] = 3
end
-- the hacks' inline far calls: Polished's `rst $10` and Prism's `rst $08`
-- carry a three-byte dba, Prism's `rst $20` a predef byte
local function oplen(op, x)
  local v = x and x.version
  if v == "polishedcrystal" and op == 0xD7 then return 4 end
  if v == "prism" and op == 0xCF then return 4 end
  if v == "prism" and op == 0xE7 then return 2 end
  return LEN[op] or 1
end

-- ---------------------------------------------------------------------------
local function magikarp(x)
  local s, tbl = x:symbol("CalcMagikarpLength"), x:symbol("MagikarpLengths")
  if not (s and tbl) or s.bank ~= tbl.bank then return nil end
  local pc, stop = s.address, s.address + 0x100
  local loaded, start, finish, less
  while pc < stop do
    local op = byte(x, s.bank, pc)
    if not op then return nil end
    if op == 0x21 and word(x, s.bank, pc + 1) == tbl.address then
      loaded = pc
    elseif loaded and not start and op == 0x3E then
      start = byte(x, s.bank, pc + 1)
    elseif start and op == 0xFE and byte(x, s.bank, pc + 2) == 0x38 then
      finish = byte(x, s.bank, pc + 1)
    elseif start and op == 0x78 and byte(x, s.bank, pc + 1) == 0xBA and byte(x, s.bank, pc + 2) == 0xD8 then
      -- .BCLessThanDE: `ld a, b / cp d / ret c`, then either `ret nc` (the
      -- high byte decides alone) or straight on to `ld a, c / cp e / ret`
      -- (a set high byte still loses to a smaller low byte)
      local after = byte(x, s.bank, pc + 3)
      if after == 0xD0 then less = "high"
      elseif after == 0x79 and byte(x, s.bank, pc + 4) == 0xBB then less = "low" end
      break
    end
    pc = pc + oplen(op, x)
  end
  if not (start and less) then return nil end
  if finish and (finish <= start or finish - start > 32) then return nil end
  -- with no `cp n / jr c` the loop has no count, and the rows are the run of
  -- rising thresholds
  local rows, last = {}, -1
  for i = 0, (finish and finish - start or 32) - 1 do
    local at = tbl.address + i * 3
    local t, d = word(x, tbl.bank, at), byte(x, tbl.bank, at + 2)
    if not (t and d) then return nil end
    if not finish and (t <= last or d == 0) then break end
    if d == 0 then return nil end
    rows[#rows + 1] = { t, d }
    last = t
  end
  if #rows == 0 then return nil end
  return { start = start, rows = rows, less = less, counted = finish ~= nil }
end

local function apricorns(x)
  local s = x:symbol("ApricornBalls")
  if not s then return nil end
  local out = {}
  for i = 0, 15 do
    local id = byte(x, s.bank, s.address + i * 2)
    if not id or id == 0xFF then break end
    out[#out + 1] = string.format("ITEM_%03d", id)
  end
  return #out > 0 and out or nil
end

-- InitRoamMons as straight-line code: the registers a and hl and the WRAM
-- bytes they write, stopping at the first instruction outside that set.
local function initRoamWrites(x, s)
  local mem, a, hl = {}, nil, nil
  local pc = s.address
  for _ = 1, 96 do
    local op = byte(x, s.bank, pc)
    if op == nil then return nil end
    if op == 0x3E then a = byte(x, s.bank, pc + 1)
    elseif op == 0x3C then a = a and (a + 1) % 256
    elseif op == 0x3D then a = a and (a - 1) % 256
    elseif op == 0xAF then a = 0
    elseif op == 0xEA then mem[word(x, s.bank, pc + 1)] = a
    elseif op == 0x21 then hl = word(x, s.bank, pc + 1)
    elseif op == 0x77 then if hl then mem[hl] = a end
    elseif op == 0x22 then if hl then mem[hl] = a hl = hl + 1 end
    elseif op == 0x32 then if hl then mem[hl] = a hl = hl - 1 end
    elseif op == 0x36 then if hl then mem[hl] = byte(x, s.bank, pc + 1) end
    elseif op == 0x23 then hl = hl and hl + 1
    elseif op == 0x2B then hl = hl and hl - 1
    elseif op == 0xC9 then break
    -- (round 118) Prism's single roamer opens on its HP guard: `ld hl, HP+1
    -- / ld a, [hl-] / or [hl] / ret nz` -- "already out there, leave it" --
    -- and the release is the fall-through path
    elseif op == 0x3A then a = nil hl = hl and hl - 1
    elseif op == 0x2A then a = nil hl = hl and hl + 1
    elseif op == 0xB6 then a = nil
    elseif op == 0xC0 then mem.guarded = true
    else return nil end
    pc = pc + oplen(op, x)
  end
  return mem
end

-- (round 118) CheckEncounterRoamMon's roll: `call Random / cp n / jr nc`,
-- then either `and 3 / jr z / dec a` (a slot picked from the same byte, the
-- three-beast games) or straight on to the one roamer's map compare (Prism)
local function roamRoll(x)
  local s = x:symbol("CheckEncounterRoamMon")
  if not s then return nil end
  local pc = s.address
  for _ = 1, 24 do
    local op = byte(x, s.bank, pc)
    if not op then return nil end
    if op == 0xFE and byte(x, s.bank, pc + 2) == 0x30 then
      local roll = byte(x, s.bank, pc + 1)
      local slotted = byte(x, s.bank, pc + 4) == 0xE6 and byte(x, s.bank, pc + 5) == 0x03
      return roll, slotted
    end
    pc = pc + oplen(op, x)
  end
  return nil
end

local function roam(x)
  local init, maps = x:symbol("InitRoamMons"), x:symbol("RoamMaps")
  if not (init and maps) then return nil end
  local index = x:gen2MapIndex()
  -- the dataset's own map ids, by the attributes label the index carries
  local idByLabel = {}
  for id, def in pairs(x._gen2MapDefs or {}) do
    if type(def) == "table" and type(def.label) == "string" and not idByLabel[def.label] then
      idByLabel[def.label] = id
    end
  end
  local function mapId(group, number)
    local entry = index and index[group * 256 + number]
    return entry and idByLabel[entry.label] or nil
  end
  local out = { slots = {}, maps = {}, order = {} }
  local mem = initRoamWrites(x, init)
  -- (round 118) a cartridge with no wRoamMon symbols and a one-roamer roll
  -- (Prism: the struct sits at $DFCF and is written through hl): its one
  -- slot is the lowest byte InitRoamMons writes -- species, level, map
  -- group, map number, as in wRoamMon1
  local roll, slotted = roamRoll(x)
  if mem and not x:symbol("wRoamMon1") and roll and not slotted then
    local low
    for k in pairs(mem) do if type(k) == "number" and (not low or k < low) then low = k end end
    local species, level = low and mem[low], low and mem[low + 1]
    local group, number = low and mem[low + 2], low and mem[low + 3]
    if species and species > 0 and level and group and number then
      out.slots[1] = { species = string.format("SPECIES_%03d", species), level = level, map = mapId(group, number) }
      out.single, out.roll, out.guarded = true, roll, mem.guarded or nil
    end
  end
  if mem then
    for n = 1, 3 do
      local base = x:symbol("wRoamMon" .. n)
      if base then
        local species = mem[base.address]
        local level = mem[base.address + 1]
        local group, number = mem[base.address + 2], mem[base.address + 3]
        if species and species > 0 and group and number then
          out.slots[n] = {
            species = string.format("SPECIES_%03d", species),
            level = level,
            map = mapId(group, number),
          }
        else
          out.slots[n] = false
        end
      end
    end
  end
  local at = maps.address
  for _ = 1, 64 do
    local group = byte(x, maps.bank, at)
    if group == nil or group == 0xFF then break end
    local from = mapId(group, byte(x, maps.bank, at + 1) or 0)
    local count = byte(x, maps.bank, at + 2) or 0
    local list = {}
    for i = 0, count - 1 do
      local id = mapId(byte(x, maps.bank, at + 3 + i * 2) or 0, byte(x, maps.bank, at + 4 + i * 2) or 0)
      if id then list[#list + 1] = id end
    end
    at = at + 3 + count * 2
    if byte(x, maps.bank, at) ~= 0 then return nil end
    at = at + 1
    if from then
      out.maps[from] = list
      out.order[#out.order + 1] = from
    end
  end
  if #out.order == 0 then out.maps, out.order = nil, nil end
  if not next(out.slots) then out.slots = nil end
  return (out.slots or out.maps) and out or nil
end

-- A short linear walk over a script: { name, operands... } per command.
local SIZE = { b = 1, w = 2, p = 2, t = 2, d = 2, M = 2, f = 3, T = 3, D = 3, m = 3,
               j = 1, s = 1, L = 1, c = 1, E = 1 }
local function scriptRows(x, sym, steps)
  if not sym then return nil end
  local commands = require("src.import.Gen2ScriptOps").commandsFor(x.version)
  local rows, pc = {}, sym.address
  for _ = 1, steps do
    local op = byte(x, sym.bank, pc)
    local command = op and commands[op + 1]
    if not command then break end
    local row = { command[1] }
    pc = pc + 1
    for i = 1, #command[2] do
      local kind = command[2]:sub(i, i)
      local n = SIZE[kind]
      if not n then return rows end
      row[#row + 1] = n == 1 and byte(x, sym.bank, pc) or word(x, sym.bank, pc)
      pc = pc + n
    end
    rows[#rows + 1] = row
    if command[1] == "end" or command[1] == "return" then break end
  end
  return rows
end

local function gsBall(x)
  local rows = scriptRows(x, x:symbol("GoldenrodPokecenter1F_GSBallSceneLeft.gsball"), 40)
  local fame = scriptRows(x, x:symbol("HallOfFameEnterScript"), 40)
  if not (rows and fame and rows[1] and rows[1][1] == "checkevent") then return nil end
  local got, kurt, e4 = rows[1][2], nil, nil
  for _, r in ipairs(rows) do
    if r[1] == "setevent" and r[2] ~= got then kurt = r[2] break end
  end
  for _, r in ipairs(fame) do
    if r[1] == "setevent" then e4 = r[2] break end
  end
  if not (got and kurt and e4) then return nil end
  local F = require("src.script.Gen2Flags")
  return { gotGsBall = F.eventFlag(got), canGiveToKurt = F.eventFlag(kurt), beatEliteFour = F.eventFlag(e4) }
end

local function initialEvents(x)
  local set = x:gen2InitialEvents()
  if type(set) ~= "table" then return nil end
  local out = {}
  for id, on in pairs(set) do if on then out[#out + 1] = id end end
  table.sort(out)
  return #out > 0 and out or nil
end

-- (round 118) `wildoff` in the new-game script: wStatusFlags bit 5 starts
-- set (Prism), so wild encounters wait for the story's `wildon`.  nil on a
-- cartridge whose InitializeEventsScript never switches it.
local function wildOff(x)
  local rows = scriptRows(x, x:symbol("InitializeEventsScript"), 256)
  for _, r in ipairs(rows or {}) do
    if r[1] == "wildoff" then return { start = true } end
  end
  return nil
end

local function givebadge(x)
  local s = x:symbol("Script_givebadge")
  if not s then return nil end
  local cp, xor, add
  local pc = s.address
  for _ = 1, 24 do
    local op = byte(x, s.bank, pc)
    if not op then return nil end
    if op == 0xFE and not cp and byte(x, s.bank, pc + 2) == 0x38 then cp = byte(x, s.bank, pc + 1)
    elseif op == 0xEE and cp and not xor then xor = byte(x, s.bank, pc + 1)
    elseif op == 0x11 and byte(x, s.bank, pc + 3) == 0x83 then add = word(x, s.bank, pc + 1) break
    end
    pc = pc + oplen(op, x)
  end
  if not (cp and xor and add) then return nil end
  return { cp = cp, xor = xor, add = add }
end

local function craft(x)
  local s = x:symbol("GiveCraftingEXPScript")
  if not s then return nil end
  local rows = scriptRows(x, s, 12)
  local array
  for _, r in ipairs(rows or {}) do
    if r[1] == "loadarray" then array = { at = r[2], size = r[3] } break end
  end
  if not (array and array.size == 4) then return nil end
  local cm
  pcall(function() cm = x:readSourceTable("charmap") end)
  local out = {}
  for i = 0, 7 do
    local at = array.at + i * 4
    local level, text = word(x, s.bank, at), word(x, s.bank, at + 2)
    if not (level and text and level >= 0xC000 and level < 0xE000 and text >= 0x4000 and text < 0x8000) then break end
    local ok, line = pcall(x.decodeGen2TextAt, x, s.bank, text, cm, true)
    out[i] = { level = level, text = ok and type(line) == "string" and line ~= "" and line or nil }
  end
  return out[0] and out or nil
end

local function unown(x)
  local s = x:symbol("UnlockedUnownLetterSets")
  if not s then return nil end
  local first = word(x, s.bank, s.address)
  if not (first and first > s.address and first - s.address <= 16) then return nil end
  local sets = {}
  for i = 0, (first - s.address) / 2 - 1 do
    local at = word(x, s.bank, s.address + i * 2)
    local set = {}
    for j = 0, 31 do
      local v = at and byte(x, s.bank, at + j)
      if not v or v == 0xFF then break end
      set[#set + 1] = v
    end
    if #set == 0 then return nil end
    sets[#sets + 1] = set
  end
  local w = x:symbol("wUnlockedUnowns")
  return { sets = sets, address = w and w.address or nil }
end

local function typeBoost(x)
  local s = x:symbol("TypeBoostItems")
  if not s then return nil end
  local out = {}
  for i = 0, 63 do
    local effect = byte(x, s.bank, s.address + i * 2)
    if not effect or effect == 0xFF then break end
    local name = x:gen2TypeName(byte(x, s.bank, s.address + i * 2 + 1) or 0)
    if name then out[effect] = name end
  end
  return next(out) and out or nil
end

local function cardFlip(x)
  local face, blank = x:symbol("PlaceCardFaceDown"), x:symbol("CardFlip_BlankDiscardedCardSlot")
  if not (face and blank) then return nil end
  local stamp
  local pc = face.address
  for _ = 1, 12 do
    local op = byte(x, face.bank, pc)
    if not op then return nil end
    if op == 0x11 then stamp = word(x, face.bank, pc + 1) break end
    pc = pc + oplen(op, x)
  end
  if not stamp then return nil end
  local back = {}
  for i = 0, 29 do back[i + 1] = byte(x, face.bank, stamp + i) end
  -- the twelve arms in code order: Level1, discarded2, Level2, discarded1,
  -- Level3, discarded4, ... each writing two tiles with `ld [hl], n`
  local pairs_, cur = {}, {}
  pc = blank.address
  for _ = 1, 400 do
    local op = byte(x, blank.bank, pc)
    if not op then return nil end
    if op == 0x36 then cur[#cur + 1] = byte(x, blank.bank, pc + 1)
    elseif op == 0xC9 and #cur > 0 then
      pairs_[#pairs_ + 1] = cur
      cur = {}
      if #pairs_ == 12 then break end
    end
    pc = pc + oplen(op, x)
  end
  if #pairs_ ~= 12 then return nil end
  for _, p in ipairs(pairs_) do if #p ~= 2 then return nil end end
  local out = {
    back = back,
    top = pairs_[1][1], both = pairs_[2][2], tail = pairs_[3][2],
    upper = {}, lower = {},
  }
  for p = 0, 2 do
    out.upper[p + 1] = pairs_[p * 4 + 1][2]
    out.lower[p + 1] = pairs_[p * 4 + 3][1]
  end
  return out
end

M.readers = {
  magikarp = magikarp, apricorns = apricorns, roam = roam, gsBall = gsBall,
  initialEvents = initialEvents, givebadge = givebadge, craft = craft,
  unown = unown, typeBoost = typeBoost, cardFlip = cardFlip,
  wildOff = wildOff,
}
-- round 119: JumpRoamMons' pick and LoadEnemyMon's roaming HP / DVs
require("src.import.Gen2RomTables119").register(M)
-- round 120: the catch, TryEnemyFlee, the roamers' timing, Prism's START clock
require("src.import.Gen2Battle120").register(M)
-- round 121: Polished's form-aware Heavy / Moon Ball, Prism's per-ball
-- StableRandom and clock option, MapSetupScripts by newloadmap method
require("src.import.Gen2Parity121").register(M)
-- round 122: happiness (ChangeHappiness / StepHappiness / haircuts) and the
-- rest of the hand-copied lists (src/import/Gen2Happiness122.lua,
-- src/import/Gen2Parity122.lua)
require("src.import.Gen2Happiness122").register(M)
pcall(function() require("src.import.Gen2Parity122").register(M) end)
-- round 123: the Magnet Train picture, the herbs / HP amounts, money caps
pcall(function() require("src.import.Gen2Parity123").register(M) end)
-- round 124: the train rider's frames, the money sign, Polished's EV berries,
-- Prism's string buffers (src/import/Gen2Parity124.lua)
pcall(function() require("src.import.Gen2Parity124").register(M) end)
-- round 125: Mom's share of a trainer prize, Polished's held berries (src/import/Gen2Parity125.lua)
pcall(function() require("src.import.Gen2Parity125").register(M) end)
-- round 126: new mons' / hatched / traded happiness, Polished's Gluttony (src/import/Gen2Parity126.lua)
pcall(function() require("src.import.Gen2Parity126").register(M) end)
-- round 127: Polished's <PLURAL> rules (src/import/Gen2Parity127.lua)
pcall(function() require("src.import.Gen2Parity127").register(M) end)
-- round 128: Polished's Elm evolution call (src/import/Gen2Parity128.lua)
pcall(function() require("src.import.Gen2Parity128").register(M) end)
-- round 129: Prism's mart lines via GetMartDialogGroup (src/import/Gen2PrismMart129.lua)
pcall(function() require("src.import.Gen2PrismMart129").register(M) end)
-- round 130: the hacks' move-effect scripts (src/import/Gen2Effects130.lua)
pcall(function() require("src.import.Gen2Effects130").register(M) end)
-- round 130: the Bargain Shop / rooftop sale tables (src/import/Gen2Marts130.lua)
pcall(function() require("src.import.Gen2Marts130").register(M) end)
-- round 130: PlayerEvents drops the map-name sign (Crystal, Polished; src/import/Gen2Parity130.lua)
pcall(function() require("src.import.Gen2Parity130").register(M) end)
-- round 131: recoil and the hacks' last effects (src/import/Gen2Effects131.lua)
pcall(function() require("src.import.Gen2Effects131").register(M) end)
-- round 131: Polished's own mart types (src/import/Gen2PolishedMarts131.lua)
pcall(function() require("src.import.Gen2PolishedMarts131").register(M) end)
-- round 131: Gold / Silver have no map-name sign (src/import/Gen2Parity131.lua)
pcall(function() require("src.import.Gen2Parity131").register(M) end)
-- round 132: Spikes layers, Trick Room's end line, the Blue Card box, the Candy Jar (src/import/Gen2Parity132.lua)
pcall(function() require("src.import.Gen2Parity132").register(M) end)
-- round 133: Prism's abilities and Trainer Notes page, Polished's ability banner (src/import/Gen2Parity133.lua)
pcall(function() require("src.import.Gen2Parity133").register(M) end)
-- round 134: the rest of Prism's abilities, its crit and power code (src/import/Gen2Parity134.lua)
pcall(function() require("src.import.Gen2Parity134").register(M) end)
-- round 135: Polished's grounding items, Prism's leftover abilities (src/import/Gen2Parity135.lua)
pcall(function() require("src.import.Gen2Parity135").register(M) end)
-- round 136: Prism's damage division and GetSpeed, Polished's speed arms and Blue Card cost column (src/import/Gen2Parity136.lua)
pcall(function() require("src.import.Gen2Parity136").register(M) end)
-- round 137: Polished's candy menu, stat-difference box and mart screen; Prism's GUARD, badge type boosts, confusion hit (src/import/Gen2Parity137.lua)
pcall(function() require("src.import.Gen2Parity137").register(M) end)
-- round 138: Polished's shop art, item icons, Exp. Candy descriptions; the quantity box (Polished, Prism); Prism's Pokemon-mode guards and tower bit (src/import/Gen2Parity138.lua)
pcall(function() require("src.import.Gen2Parity138").register(M) end)
-- round 139: the battle level-up stats box (GSC, Prism); GSC's quantity box; Polished's TM icon (src/import/Gen2Parity139.lua)
pcall(function() require("src.import.Gen2Parity139").register(M) end)
-- round 140: the battle HUD -- gender / level / status cells (all five), Polished's whole HUD (src/import/Gen2Parity140.lua)
pcall(function() require("src.import.Gen2Parity140").register(M) end)
-- round 141: caught ball / fixed HUD tiles / Polished attr map, Polished BT quantity box, Prism Battle Arcade engine (src/import/Gen2Parity141.lua)
pcall(function() require("src.import.Gen2Parity141").register(M) end)
-- round 142: Polished's Battle Tower / Battle Factory engine (src/import/Gen2Parity142.lua)
pcall(function() require("src.import.Gen2Parity142").register(M) end)
-- round 143: the party menu cells, Polished's BT_PartySelect menus, Polished's unnamed glyphs (src/import/Gen2Parity143.lua)
pcall(function() require("src.import.Gen2Parity143").register(M) end)
-- round 144: Prism's buy-screen top-left box and the arcade's signless total (src/import/Gen2Parity144.lua)
pcall(function() require("src.import.Gen2Parity144").register(M) end)
-- round 145: the buy list's description box + CANCEL row, the party menu's lines, the save box (src/import/Gen2Parity145.lua)
pcall(function() require("src.import.Gen2Parity145").register(M) end)
-- round 146: START -> SAVE's question, YES/NO spot and save lines (src/import/Gen2Parity146.lua)
pcall(function() require("src.import.Gen2Parity146").register(M) end)
-- round 147: YES/NO spots per caller, the buy list's rows, the save lines' text speed (src/import/Gen2Parity147.lua)
pcall(function() require("src.import.Gen2Parity147").register(M) end)
-- round 148: <ENEMY> per cartridge, the lines that use it (src/import/Gen2Parity148.lua)
pcall(function() require("src.import.Gen2Parity148").register(M) end)
-- round 149: Bill's PC palettes + MOVE PKMN W/O MAIL, Polished's unnamed glyphs (src/import/Gen2Parity149.lua)
pcall(function() require("src.import.Gen2Parity149").register(M) end)
-- round 150: Polished's Bill's PC screen art, themes, cursor, minis (src/import/Gen2Parity150.lua)
pcall(function() require("src.import.Gen2Parity150").register(M) end)
-- round 151: the START menu's rows, order and MENU ACCOUNT lines (src/import/Gen2Parity151.lua)
pcall(function() require("src.import.Gen2Parity151").register(M) end)
-- round 152: the PACK screen run from the cartridge, its list, Polished's pockets (src/import/Gen2Parity152.lua)
pcall(function() require("src.import.Gen2Parity152").register(M) end)
-- round 153: the party menu's MOVE / MAIL rows and the MOVE screen run from the cartridge (src/import/Gen2Parity153.lua)
pcall(function() require("src.import.Gen2Parity153").register(M) end)
-- round 154: MonSubmenu's box (src/import/Gen2Parity154.lua)
pcall(function() require("src.import.Gen2Parity154").register(M) end)
-- round 155: screens run from the cartridge -- stats, Pokedex, Pokegear ... (src/import/Gen2Screens155.lua)
pcall(function() require("src.import.Gen2Screens155").register(M) end)
-- round 156: whole screens run frame by frame from the cartridge -- the Pokedex main screen ... (src/import/Gen2Screens156.lua)
pcall(function() require("src.import.Gen2Screens156").register(M) end)
-- round 157: the Pokegear's MAP / PHONE / RADIO cards run frame by frame with the sprite engine live (src/import/Gen2Screens157.lua)
pcall(function() require("src.import.Gen2Screens157").register(M) end)
-- round 158: the Hall of Fame (induction and PC) run frame by frame (src/import/Gen2Screens158.lua)
pcall(function() require("src.import.Gen2Screens158").register(M) end)

function M.read(x)
  local out = {}
  for name, reader in pairs(M.readers) do
    local ok, v = pcall(reader, x)
    if ok and v ~= nil then out[name] = v end
  end
  return next(out) and out or nil
end

-- the runtime's view: game.data.field.gen2RomTables[name], nil when absent
function M.get(game, name)
  local data = game and game.data
  local field = data and data.field
  local t = field and field.gen2RomTables
  return t and t[name] or nil
end

return M
