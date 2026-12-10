-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL'S SAVE FILE, read off the player's ROM at import (round
-- 114, field.polished.save114).  Only ever runs for version 'polishedcrystal'
-- (Gen2PolishedObjects.extenders); src/save_convert/Gen2PolishedSave.lua is
-- the codec that reads it.
--
-- Everything is a symbol address or a constant the save routines themselves
-- carry, each checked against the instruction bytes around it so a build with
-- another shape yields nil (and Gen2Save keeps refusing the save):
--
--   runs          SavePlayerData / SavePokemonData: `ld hl, wram / ld de,
--                 sram / ld bc, n / rst CopyBytes` -- the WRAM blocks the
--                 file mirrors
--   checksum      SaveChecksum: `ld hl, start / ld bc, n / ... call Checksum /
--                 ld a, e / ld [lo], a / ld a, d / ld [hi], a`
--   checkValues   ValidateSave: `ld a, v / ld [at], a` twice
--   backup        SaveBackupOptions/PlayerData/PokemonData/Checksum and
--                 ValidateBackupSave: the second copy TryLoadSaveFile falls
--                 back to
--   options       SaveOptions (7 bytes + wOptions3) and DefaultOptions
--   version       SaveCurrentVersion: the two bytes VerifyGameVersion wants
--                 at sSaveVersion (any other pair halts on the upgrade screen)
--   writing       SetSavePhase's sWritingBackup byte
--   boxes         GetStorageBoxPointer: box b at base + b * stride, twenty
--                 entry bytes then a flag array (set = database 2); names and
--                 themes from the sNewBox1 symbols; SaveStorageSystem copies
--                 the table to sBackupNewBox1, which LoadStorageSystem reads
--                 BACK on every load -- the backup copy is the one that counts
--   db            OpenPokeDB: per database, three (bank, biased pointer) rows
--                 picked by the entry index against two thresholds;
--                 NewStoragePointer's entry / database limits
--   savemon       the 49-byte storage struct (sBoxMons1AMon1* offsets) and
--                 EncodeTempMon / ChecksumTempMon: PP-up packing, the 7-bit
--                 name charmap swaps, the checksum's seed and weights
--   party / box   party_struct / box_struct offsets (wPartyMon1*, wBreedMon1*)
--   wram          the WRAM fields the codec reads, by symbol
--   pockets       _ReceiveItem.Pockets: pocket id -> its count byte;
--                 itemPockets: each item's ItemAttributes pocket byte
--   machines      TMHM_GetCurrentTMHM's `cp NUM_TMS + NUM_HMS + 1`, less
--                 the one: the machine count (bits 0..n-1 of wTMsHMs)
--   glyphs        the name glyph for every byte $80-$FF (the import's own
--                 decoder), the terminator and the space
--   dexForms      GetCosmeticSpeciesAndFormIndex's extra rows (dex bits past
--                 NUM_SPECIES, one per cosmetic / variant form)
local M = {}

local function byteAt(x, bank, address)
  local ok, b = pcall(function() return x.rom:byte(bank, address) end)
  return ok and b or nil
end

local function wordAt(x, bank, address)
  local lo, hi = byteAt(x, bank, address), byteAt(x, bank, address + 1)
  return lo and hi and lo + hi * 256 or nil
end

-- want: bytes, false = any
local function codeIs(x, bank, address, want)
  for i, w in ipairs(want) do
    local b = byteAt(x, bank, address + i - 1)
    if b == nil or (w ~= false and b ~= w) then return false end
  end
  return true
end

local function sym(x, name)
  return x:symbol(name)
end

-- SRAM (bank, address) -> 0-based file offset in the 32 KiB image
local function fileOf(bank, address)
  if not (bank and address) or address < 0xA000 or address >= 0xC000 then return nil end
  return bank * 0x2000 + (address - 0xA000)
end

-- `ld a, bank / call GetSRAMBank` at the routine's start -> bank, next pc
local function sramBank(x, s)
  if not s or not codeIs(x, s.bank, s.address, { 0x3E, false, 0xCD }) then return nil end
  return byteAt(x, s.bank, s.address + 1), s.address + 5
end

-- `ld hl, a / ld de, b / ld bc, n / rst $20` at pc
local function copyAt(x, bank, pc)
  if not codeIs(x, bank, pc, { 0x21, false, false, 0x11, false, false, 0x01, false, false, 0xE7 }) then
    return nil
  end
  return wordAt(x, bank, pc + 1), wordAt(x, bank, pc + 4), wordAt(x, bank, pc + 7), pc + 10
end

local function runs(x)
  local out = {}
  for _, name in ipairs({ "SavePlayerData", "SavePokemonData" }) do
    local s = sym(x, name)
    local sbank, pc = sramBank(x, s)
    if not sbank then return nil end
    for _ = 1, 4 do
      local from, to, n, nextPc = copyAt(x, s.bank, pc)
      if not from then break end
      local file = fileOf(sbank, to)
      if not file then return nil end
      out[#out + 1] = { wram = from, file = file, size = n }
      pc = nextPc
    end
  end
  return #out > 0 and out or nil
end

-- SaveChecksum / SaveBackupChecksum
local function checksumAt(x, name)
  local s = sym(x, name)
  if not (s and codeIs(x, s.bank, s.address, { 0x21, false, false, 0x01, false, false, 0x3E, false,
       0xCD, false, false, 0xCD, false, false, 0x7B, 0xEA, false, false, 0x7A, 0xEA, false, false })) then
    return nil
  end
  local bank = byteAt(x, s.bank, s.address + 7)
  local start = fileOf(bank, wordAt(x, s.bank, s.address + 1))
  local n = wordAt(x, s.bank, s.address + 4)
  local lo = fileOf(bank, wordAt(x, s.bank, s.address + 16))
  local hi = fileOf(bank, wordAt(x, s.bank, s.address + 20))
  if not (start and n and lo and hi and hi == lo + 1) then return nil end
  return { start = start, length = n, at = lo }
end

-- ValidateSave / ValidateBackupSave: `ld a, v / ld [at], a` twice
local function checkValues(x, name)
  local s = sym(x, name)
  local bank, pc = sramBank(x, s)
  if not (bank and codeIs(x, s.bank, pc, { 0x3E, false, 0xEA, false, false, 0x3E, false, 0xEA, false, false })) then
    return nil
  end
  return {
    { at = fileOf(bank, wordAt(x, s.bank, pc + 3)), value = byteAt(x, s.bank, pc + 1) },
    { at = fileOf(bank, wordAt(x, s.bank, pc + 8)), value = byteAt(x, s.bank, pc + 6) },
  }
end

-- SaveOptions / SaveBackupOptions: options block + wOptions3's byte
local function options(x, name)
  local s = sym(x, name)
  local bank, pc = sramBank(x, s)
  if not bank then return nil end
  local from, to, n, nextPc = copyAt(x, s.bank, pc)
  if not (from and codeIs(x, s.bank, nextPc, { 0xFA, false, false, 0xEA, false, false })) then return nil end
  return { at = fileOf(bank, to), size = n, at3 = fileOf(bank, wordAt(x, s.bank, nextPc + 4)) }
end

local function saveVersion(x)
  local s = sym(x, "SaveCurrentVersion")
  local bank, pc = sramBank(x, s)
  if not (bank and codeIs(x, s.bank, pc, { 0x3E, false, 0xEA, false, false, 0x3E, false, 0xEA, false, false })) then
    return nil
  end
  local a1, a2 = wordAt(x, s.bank, pc + 3), wordAt(x, s.bank, pc + 8)
  if a2 ~= a1 + 1 then return nil end
  return { at = fileOf(bank, a1), bytes = { byteAt(x, s.bank, pc + 1), byteAt(x, s.bank, pc + 6) } }
end

-- SetSavePhase: push af / ld a, bank / call GetSRAMBank / pop af / ld [at], a
local function writingByte(x)
  local s = sym(x, "SetSavePhase")
  if not (s and codeIs(x, s.bank, s.address, { 0xF5, 0x3E, false, 0xCD, false, false, 0xF1, 0xEA })) then
    return nil
  end
  return fileOf(byteAt(x, s.bank, s.address + 2), wordAt(x, s.bank, s.address + 8))
end

local function boxes(x)
  local g = sym(x, "GetStorageBoxPointer")
  local n = sym(x, "NewStorageBoxPointer")
  local save = sym(x, "SaveStorageSystem")
  local copy = sym(x, "CopyStorageSystem")
  local b1, nm, th, bk = sym(x, "sNewBox1"), sym(x, "sNewBox1Name"), sym(x, "sNewBox1Theme"), sym(x, "sNewBox1Banks")
  local b2 = sym(x, "sNewBox2")
  if not (g and n and save and copy and b1 and nm and th and bk and b2) then return nil end
  -- ld a, b / and a / ld a, 9 / jp z, Crash / ld a, 1 / call GetSRAMBank /
  -- push hl / push bc / ld a, b / ld hl, BASE / ld bc, STRIDE / rst $18
  if not codeIs(x, g.bank, g.address, { 0x78, 0xA7, 0x3E, false, 0xCA, false, false, 0x3E, false, 0xCD, false, false,
       0xE5, 0xC5, 0x78, 0x21, false, false, 0x01, false, false, 0xDF }) then return nil end
  local bank = byteAt(x, g.bank, g.address + 8)
  local base = wordAt(x, g.bank, g.address + 16)
  local stride = wordAt(x, g.bank, g.address + 19)
  if base + stride ~= b1.address or b2.address - b1.address ~= stride or b1.bank ~= bank then return nil end
  -- NewStorageBoxPointer: ld a, [wCurBox] / inc a / ld b, a / ld d, BOXES /
  -- .outer ld c, 1 ... cp SLOTS
  if not codeIs(x, n.bank, n.address, { 0xFA, false, false, 0x3C, 0x47, 0x16, false, 0x0E, 0x01 }) then return nil end
  local count = byteAt(x, n.bank, n.address + 6)
  local slots
  for i = 0, 20 do
    if codeIs(x, n.bank, n.address + 9 + i, { 0x79, 0x0C, 0xFE }) then
      slots = byteAt(x, n.bank, n.address + 12 + i)
      break
    end
  end
  if not (count and slots and bk.address - b1.address == slots) then return nil end
  -- SaveStorageSystem: ld hl, sNewBox1 / ld de, BACKUP / CopyStorageSystem:
  -- ld a, bank / call GetSRAMBank / ld bc, SIZE
  if not (codeIs(x, save.bank, save.address, { 0x21, b1.address % 256, math.floor(b1.address / 256), 0x11 })
          and codeIs(x, copy.bank, copy.address, { 0x3E, bank, 0xCD, false, false, 0x01 })) then
    return nil
  end
  local backup = wordAt(x, save.bank, save.address + 4)
  local size = wordAt(x, copy.bank, copy.address + 6)
  if size ~= count * stride then return nil end
  return {
    count = count, slots = slots, stride = stride,
    at = fileOf(bank, b1.address), backup = fileOf(bank, backup),
    banksAt = bk.address - b1.address, nameAt = nm.address - b1.address,
    nameLen = th.address - nm.address, themeAt = th.address - b1.address,
  }
end

-- OpenPokeDB: ld a, d / dec a / ld hl, P1 / jr z / ld hl, P2 / ld a, e /
-- dec a / sub T1 / call nc, Next / sub T2 / call c, Next / ld a, [hl+] /
-- call GetSRAMBank / ld a, [hl+] / ld h, [hl] / ld l, a / ld bc, SIZE
local function db(x)
  local s = sym(x, "OpenPokeDB")
  local p = sym(x, "NewStoragePointer.GetStorage")
  if not (s and p) then return nil end
  if not codeIs(x, s.bank, s.address, { 0x7A, 0x3D, 0x21, false, false, 0x28, 0x03, 0x21, false, false,
       0x7B, 0x3D, 0xD6, false, 0xD4, false, false, 0xD6, false, 0xDC, false, false, 0x2A, 0xCD, false, false,
       0x2A, 0x66, 0x6F, 0x01, false, false }) then return nil end
  local size = wordAt(x, s.bank, s.address + 30)
  local t1, t2 = byteAt(x, s.bank, s.address + 13), byteAt(x, s.bank, s.address + 18)
  local function rows(at)
    local out = {}
    for i = 0, 2 do
      out[i + 1] = { bank = byteAt(x, s.bank, at + i * 3), pointer = wordAt(x, s.bank, at + i * 3 + 1) }
    end
    return out
  end
  -- NewStoragePointer.GetStorage: ld d, 1 / .outer ld e, 1 / .inner call
  -- IsStorageUsed / jr z / inc e / ld a, e / cp ENTRIES+1 / jr nz / inc d /
  -- ld a, d / cp DATABASES+1
  if not codeIs(x, p.bank, p.address, { 0x16, 0x01, 0x1E, 0x01, 0xCD, false, false, 0x28, false, 0x1C, 0x7B, 0xFE,
       false, 0x20, false, 0x14, 0x7A, 0xFE }) then return nil end
  return {
    size = size, t1 = t1, t2 = t2,
    entries = byteAt(x, p.bank, p.address + 12) - 1,
    count = byteAt(x, p.bank, p.address + 18) - 1,
    rows = { rows(wordAt(x, s.bank, s.address + 3)), rows(wordAt(x, s.bank, s.address + 8)) },
  }
end

-- the struct offsets, named the way the codec reads them
local FIELDS = { "Species", "Item", "Moves", "ID", "Exp", "EVs", "DVs", "Personality", "Form",
  "PP", "PPUps", "Happiness", "PokerusStatus", "CaughtData", "Level", "Extra", "Nickname", "OT",
  "Status", "HP", "MaxHP", "Stats", "End" }

local function offsets(x, prefix)
  local base = sym(x, prefix)
  if not base then return nil end
  local out = {}
  for _, f in ipairs(FIELDS) do
    local s = sym(x, prefix .. f)
    if s then out[f] = s.address - base.address end
  end
  return out
end

local function savemon(x)
  local o = offsets(x, "sBoxMons1AMon1")
  local m2 = sym(x, "sBoxMons1AMon2")
  local m1 = sym(x, "sBoxMons1AMon1")
  local enc = sym(x, "EncodeTempMon.charmap_loop")
  local ck = sym(x, "ChecksumTempMon")
  local dec = sym(x, "DecodeTempMon.outer_loop")
  if not (o and m1 and m2 and enc and ck and dec and o.Nickname and o.OT and o.Extra and o.PPUps) then return nil end
  o.size = m2.address - m1.address
  -- .charmap_loop: ld a, [hl] / ld c, A' / cp A / jr z / inc c / cp B /
  -- jr z / inc c / and a / jr nz / .replace ld a, c / .removebit and $7f
  if not codeIs(x, enc.bank, enc.address, { 0x7E, 0x0E, false, 0xFE, false, 0x28, false, 0x0C, 0xFE, false,
       0x28, false, 0x0C, 0xA7, 0x20, false, 0x79, 0xE6, 0x7F }) then return nil end
  local swapBase = byteAt(x, enc.bank, enc.address + 2)
  o.swaps = {
    { raw = byteAt(x, enc.bank, enc.address + 4), coded = swapBase % 128 },
    { raw = byteAt(x, enc.bank, enc.address + 9), coded = (swapBase + 1) % 128 },
    { raw = 0x00, coded = (swapBase + 2) % 128 },
  }
  -- ChecksumTempMon: ld bc, wEncodedTempMon / ld hl, SEED / ld de, $2000 /
  -- call .DoChecksum / ld bc, names / ld d, $91 / call .DoChecksum
  if not codeIs(x, ck.bank, ck.address, { 0x01, false, false, 0x21, false, false, 0x11, 0x00, false, 0xCD, false, false,
       0x01, false, false, 0x16, false, 0xCD }) then return nil end
  o.seed = wordAt(x, ck.bank, ck.address + 4)
  o.fullBytes = byteAt(x, ck.bank, ck.address + 8)          -- d = $20: 32 plain bytes
  o.nameBytes = (byteAt(x, ck.bank, ck.address + 16) or 0) - 0x80  -- d = $91: 17 seven-bit bytes
  -- .outer_loop: ld a, TERMINATOR / ld [de], a
  if not codeIs(x, dec.bank, dec.address, { 0x3E, false, 0x12 }) then return nil end
  o.terminator = byteAt(x, dec.bank, dec.address + 1)
  o.nickChars = o.OT - o.Nickname
  o.otChars = o.size - o.OT
  o.extraLen = o.Nickname - o.Extra
  if o.fullBytes ~= o.Nickname or o.nameBytes ~= o.nickChars + o.otChars then return nil end
  return o
end

local WRAM = {
  playerId = "wPlayerID", gender = "wPlayerGender", playerName = "wPlayerName", rivalName = "wRivalName",
  gameTimeHours = "wGameTimeHours", gameTimeMins = "wGameTimeMinutes", gameTimeSecs = "wGameTimeSeconds",
  gameTimeFrames = "wGameTimeFrames", money = "wMoney", coins = "wCoins",
  johtoBadges = "wJohtoBadges", kantoBadges = "wKantoBadges",
  tmsHms = "wTMsHMs", tmsHmsEnd = "wTMsHMsEnd", keyItems = "wKeyItems", keyItemsEnd = "wKeyItemsEnd",
  numPCItems = "wNumPCItems", pcItems = "wPCItems", pcItemsEnd = "wPCItemsEnd",
  apricorns = "wApricorns", pokegearFlags = "wPokegearFlags",
  eventFlags = "wEventFlags", curBox = "wCurBox", visitedSpawns = "wVisitedSpawns",
  mapGroup = "wMapGroup", mapNumber = "wMapNumber", yCoord = "wYCoord", xCoord = "wXCoord",
  partyCount = "wPartyCount", partyMons = "wPartyMons", partyMonOTs = "wPartyMonOTs",
  partyMonNicks = "wPartyMonNicknames", partyMonNicksEnd = "wPartyMonNicknamesEnd",
  pokedexCaught = "wPokedexCaught", pokedexSeen = "wPokedexSeen", pokedexEnd = "wEndPokedexSeen",
  dayCareMan = "wDayCareMan", dayCareLady = "wDayCareLady", stepsToEgg = "wStepsToEgg",
  breedMon1Nick = "wBreedMon1Nickname", breedMon1OT = "wBreedMon1OT", breedMon1 = "wBreedMon1",
  breedMon2Nick = "wBreedMon2Nickname", breedMon2OT = "wBreedMon2OT", breedMon2 = "wBreedMon2",
  registeredItems = "wRegisteredItems",
}

local function wram(x)
  local out = {}
  for k, name in pairs(WRAM) do
    local s = sym(x, name)
    if not s then return nil, name end
    out[k] = s.address
  end
  local o = sym(x, "wPartyMon1Extra")
  local ot = sym(x, "wPartyMon1OT")
  local p2 = sym(x, "wPartyMon2")
  local p1 = sym(x, "wPartyMon1")
  if not (o and ot and p1 and p2) then return nil, "wPartyMon1Extra" end
  out.otNameLen = o.address - ot.address
  out.partyStride = p2.address - p1.address
  out.nameLen = (out.partyMonNicksEnd - out.partyMonNicks) / 6
  return out
end

-- _ReceiveItem: ... ld a, [wItemPocket?] / dec a / call StackJumpTable /
-- .Pockets dw ... -- each target `ld hl, wNumX / jp PutItemInPocket`
local function pockets(x)
  local t = sym(x, "_ReceiveItem.Pockets")
  if not t then return nil end
  local out = {}
  for i = 0, 7 do
    local target = wordAt(x, t.bank, t.address + i * 2)
    if not target then break end
    if target >= 0x4000 and target < 0x8000 and codeIs(x, t.bank, target, { 0x21, false, false, 0xC3 }) then
      out[i + 1] = wordAt(x, t.bank, target + 1)
    elseif target >= 0x4000 and target < 0x8000 and i > 0 and not out[i] then
      break
    end
  end
  local lists = {}
  for id, count in pairs(out) do lists[#lists + 1] = { pocket = id, count = count } end
  table.sort(lists, function(a, b) return a.count < b.count end)
  -- capacity: the pair run to the next pocket's count byte (one terminator)
  local nextAt = sym(x, "wNumPCItems")
  for i, row in ipairs(lists) do
    local stop = lists[i + 1] and lists[i + 1].count or (nextAt and nextAt.address)
    if not stop then return nil end
    row.cap = math.floor((stop - row.count - 2) / 2)
  end
  return lists
end

local function itemPockets(x)
  local attrs = sym(x, "ItemAttributes")
  if not attrs then return nil end
  local width = x:layout("itemAttrBytes", 7)
  local at = x:layout("itemAttrPocketAt", 5)
  local out = {}
  for index = 1, 255 do
    local b = byteAt(x, attrs.bank, attrs.address + (index - 1) * width + at)
    if b == nil then break end
    out[index] = b % 16   -- CheckItemPocket: `and $0F`
  end
  return out
end

-- TMHM_GetCurrentTMHM.loop: inc c / ld a, c / cp NUM + 1 / jr nc -- c runs
-- 1..NUM, so the immediate is one past the last machine (round 115: read as
-- the count itself, the codec walked one bit past wTMsHMs' last machine)
local function machines(x)
  local s = sym(x, "TMHM_GetCurrentTMHM.loop")
  if not (s and codeIs(x, s.bank, s.address, { 0x0C, 0x79, 0xFE })) then return nil end
  local n = byteAt(x, s.bank, s.address + 3)
  return n and n - 1 or nil
end

local function glyphs(x)
  local cm
  local ok, t = pcall(function() return x:readSourceTable("charmap") end)
  if ok and type(t) == "table" then cm = t end
  local out = {}
  for b = 0x7F, 0xFF do
    local g = x:textGlyph(cm, b)
    if type(g) == "string" and g ~= "" then out[b] = g end
  end
  return out
end

local function dexForms(x)
  local T = require("src.import.Gen2PolishedForms").tables(x)
  if not T then return nil end
  local out = {}
  for _, row in ipairs(T.rows) do
    out[#out + 1] = { bit = T.first + row.position, species = row.species, form = row.form }
  end
  return out
end

-- personality / form byte masks: CheckShininess `ld a, [bc] / and MASK`;
-- GetLeadAbility `ld a, [wPartyMon1IsEgg] / and MASK / xor MASK / ret z`
local function masks(x)
  local s = sym(x, "CheckShininess")
  local l, egg = sym(x, "GetLeadAbility"), sym(x, "wPartyMon1IsEgg")
  local f = require("src.import.Gen2PolishedBattle").formByte(x)
  if not (s and f and l and egg and codeIs(x, s.bank, s.address, { 0x0A, 0xE6, false })
          and codeIs(x, l.bank, l.address, { 0xFA, egg.address % 256, math.floor(egg.address / 256), 0xE6, false, 0xEE })) then
    return nil
  end
  return { shiny = byteAt(x, s.bank, s.address + 2), ext = f.ext, formMask = f.formMask, female = f.female,
           egg = byteAt(x, l.bank, l.address + 4) }
end

-- KEY ITEMS (round 114).  GetKeyItemAttr: `ld hl, KeyItemAttributes / ld c, a
-- / ld b, 0 / add hl, bc / ... / ld a, [wCurItem] / dec a / ld c, a / ld a,
-- STRIDE / rst AddNTimes` -- a STRIDE-byte row per key item, the caller's
-- offset into it; CheckSelectableKeyItem asks offset `ld a, SEL` and treats
-- non-zero as "may go on SELECT"; CheckKeyItemContext / CheckKeyItemMenu
-- read the other byte's low and high nibbles.
function M.keyItemAttrs(x)
  local g, sel, attrs = sym(x, "GetKeyItemAttr"), sym(x, "CheckSelectableKeyItem"), sym(x, "KeyItemAttributes")
  if not (g and sel and attrs) then return nil end
  if not codeIs(x, g.bank, g.address, { 0xE5, 0xC5, 0x21, attrs.address % 256, math.floor(attrs.address / 256),
       0x4F, 0x06, 0x00, 0x09, 0xAF, 0xEA, false, false, 0xFA, false, false, 0x3D, 0x4F, 0x3E, false, 0xDF }) then
    return nil
  end
  if not codeIs(x, sel.bank, sel.address, { 0x3E, false, 0xCD, g.address % 256, math.floor(g.address / 256), 0xA7, 0xC8 }) then
    return nil
  end
  local stride = byteAt(x, g.bank, g.address + 19)
  local selAt = byteAt(x, sel.bank, sel.address + 1)
  local ctxAt = selAt == 0 and 1 or 0
  return function(n)
    local row = attrs.address + (n - 1) * stride
    local s, c = byteAt(x, attrs.bank, row + selAt), byteAt(x, attrs.bank, row + ctxAt)
    if s == nil or c == nil then return nil end
    return { registerable = s ~= 0, context = c % 16, menu = math.floor(c / 16) }
  end
end

-- THE FOUR SELECT SLOTS.  RegisterKeyItem walks `ld hl, wRegisteredItems /
-- ld d, SLOTS`; GetRegisteredItem tests hJoyPressed `bit 0` (A: the first
-- filled slot), `and MASK` (cancel), then `bit U` / `bit L` / `bit R` for
-- slots 1-3, anything else slot 4.  Joypad bits 4-7 are RIGHT LEFT UP DOWN.
local JOY = { [4] = "right", [5] = "left", [6] = "up", [7] = "down" }
function M.registerSlots(x)
  local r, g, w = sym(x, "RegisterKeyItem.already_registered_loop"), sym(x, "GetRegisteredItem.got_input"), sym(x, "wRegisteredItems")
  local rk = sym(x, "RegisterKeyItem")
  if not (r and g and w and rk) then return nil end
  -- ld hl, wRegisteredItems / ld a, [wCurItem] / ld e, a / ld d, SLOTS
  if not codeIs(x, rk.bank, r.address - 9, { 0x21, w.address % 256, math.floor(w.address / 256), 0xFA, false, false, 0x5F, 0x16 }) then
    return nil
  end
  local slots = byteAt(x, rk.bank, r.address - 1)
  -- bit 0, a / jr nz / and MASK / jr nz / ld de, wRegisteredItems / ld a, [hl] /
  -- bit U, a / jr nz / inc de / bit L, a / jr nz / inc de / bit R, a / jr nz / inc de
  if not codeIs(x, g.bank, g.address, { 0xCB, 0x47, 0x20, false, 0xE6, false, 0x20, false, 0x11, w.address % 256,
       math.floor(w.address / 256), 0x7E, 0xCB, false, 0x20, false, 0x13, 0xCB, false, 0x20, false, 0x13, 0xCB, false,
       0x20, false, 0x13 }) then
    return nil
  end
  local function bitOf(op) return math.floor((op - 0x47) / 8) end
  local keys = {}
  local used = {}
  for i, at in ipairs({ 13, 18, 23 }) do
    local b = bitOf(byteAt(x, g.bank, g.address + at))
    keys[i] = JOY[b]
    used[b] = true
  end
  for b = 4, 7 do if not used[b] then keys[4] = JOY[b] end end
  if slots ~= 4 or #keys ~= 4 then return nil end
  return { slots = slots, keys = keys, cancelMask = byteAt(x, g.bank, g.address + 5) }
end

function M.extract(x)
  if not (x and x.version == "polishedcrystal" and x.rom) then return nil end
  local w, missing = wram(x)
  if not w then return nil, "no " .. tostring(missing) end
  local out = {
    runs = runs(x),
    checksum = checksumAt(x, "SaveChecksum"),
    checkValues = checkValues(x, "ValidateSave"),
    backup = {
      checksum = checksumAt(x, "SaveBackupChecksum"),
      checkValues = checkValues(x, "ValidateBackupSave"),
      options = options(x, "SaveBackupOptions"),
    },
    options = options(x, "SaveOptions"),
    version = saveVersion(x),
    writing = writingByte(x),
    boxes = boxes(x),
    db = db(x),
    savemon = savemon(x),
    party = offsets(x, "wPartyMon1"),
    box = offsets(x, "wBreedMon1"),
    wram = w,
    pockets = pockets(x),
    itemPockets = itemPockets(x),
    machines = machines(x),
    glyphs = glyphs(x),
    dexForms = dexForms(x),
    masks = masks(x),
  }
  for _, k in ipairs({ "runs", "checksum", "checkValues", "options", "version", "boxes", "db", "savemon",
                       "party", "box", "pockets", "itemPockets", "machines", "glyphs", "masks" }) do
    if out[k] == nil then return nil, "no " .. k end
  end
  -- the backup copy is optional (the codec mirrors it only when all of it read)
  if not (out.backup.checksum and out.backup.checkValues and out.backup.options) then out.backup = nil end
  -- DefaultOptions / DefaultOptions3 for a save built from nothing
  local d, d3 = sym(x, "DefaultOptions"), sym(x, "DefaultOptions3")
  if d and d3 then
    local bytes = {}
    for i = 0, out.options.size - 1 do bytes[i + 1] = byteAt(x, d.bank, d.address + i) end
    out.options.default = bytes
    out.options.default3 = byteAt(x, d3.bank, d3.address)
  end
  return out
end

function M.register(Objects)
  Objects.extenders[#Objects.extenders + 1] = function(x)
    local t = M.extract(x)
    if t then return "save114", t end
  end
  Objects.extenders[#Objects.extenders + 1] = function(x)
    if not (x and x.version == "polishedcrystal" and x.rom) then return nil end
    local t = M.registerSlots(x)
    if t then return "register114", t end
  end
end

return M
