-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL'S FIELD ROUTINES, ROUND TWO: read off the cartridge.
--
-- Registered into Gen2PolishedObjects.extenders, so it only ever runs for
-- version 'polishedcrystal' and lands in data.field.polished.  Every value is
-- read from the player's ROM; a routine whose bytes do not look the way this
-- build's do contributes nothing.
--
--   asmRows      callasm target (BB:AAAA for a dotted label) -> runtime row
--                (Gen2HackField answers them)
--   rockItems    RockItems: (chance, item) pairs walked with one Random byte
--   apricorns    ApricornNames, wApricorns and the script variable that is
--                wKurtApricornQuantity
--   region       RegionCheck's landmark bounds (Johto < kanto <= Kanto < orange)
--   prevWarp     the Rugged Road bridge callback's wPrevWarp tests
--   panning      Snowtop Mountain's camera pan
local M = {}

local function hex(bank, address) return string.format("%02X:%04X", bank, address) end

local function byteAt(x, sym, offset)
  local ok, b = pcall(function() return x.rom:byte(sym.bank, sym.address + offset) end)
  return ok and b or nil
end

local function label(sym) return string.format("S%02X_%04X", sym.bank, sym.address) end

-- RockItems (2E:$43f8): `call Random / .loop: sub [hl] / jr c, .ok / inc hl
-- / inc hl / jr .loop`, then `.ok: ld a, [hl+] / cp -1` -- the chances add
-- up to 256, and a chance of $FF ends the table
local function rockItems(x)
  local s = x:symbol("RockItems")
  if not s then return nil end
  local out, sum = {}, 0
  for i = 0, 63 do
    local chance = x.rom:byte(s.bank, s.address + i * 2)
    if chance == 0xFF then break end
    out[#out + 1] = { chance, x.rom:byte(s.bank, s.address + i * 2 + 1) }
    sum = sum + chance
    if sum >= 256 then break end
  end
  return #out > 0 and out or nil
end

-- RegionCheck (00:$259b): `call GetCurrentLandmark / ld e, 2 / cp ORANGE /
-- ret nc / dec e / cp KANTO / ret nc / dec e`
local function region(x)
  local s = x:symbol("RegionCheck")
  if not s then return nil end
  if byteAt(x, s, 5) ~= 0xFE or byteAt(x, s, 9) ~= 0xFE then return nil end
  return { orange = byteAt(x, s, 6), kanto = byteAt(x, s, 10) }
end

-- The variable whose VarActionTable entry is wKurtApricornQuantity (the
-- entries are the WRAM address minus $4000 with the action in the top bits)
local function kurtVar(x)
  local t, q = x:symbol("VarActionTable"), x:symbol("wKurtApricornQuantity")
  local stop = x:symbol("_GetVarAction")
  if not (t and q and stop) or stop.bank ~= t.bank then return nil end
  local n = math.floor((stop.address - t.address) / 2)
  for i = 0, math.min(n, 64) - 1 do
    local w = x.rom:word(t.bank, t.address + i * 2)
    if w % 0x4000 == q.address % 0x4000 and w >= 0x8000 then return i end
  end
  return nil
end

local function apricorns(x)
  local names = x:symbol("ApricornNames") and x:varNames("ApricornNames", 7)
  local box = x:symbol("wApricorns")
  if not (names and box) then return nil end
  return { names = names, address = box.address, kurtVar = kurtVar(x) }
end

-- RuggedRoadNorthFixBridgeCallback.RuggedRoadSouthFixBridge (3E:$5f88):
--   ld hl, wPrevWarp / ld a, [hl+] / dec a | cp w / jr nz | ret nz
--   ld a, [hl+] / cp group / jr nz | ret nz / ld a, [hl] / cp map / ...
--   xor a | ld a, v / [jr .got_scene] ... .got_scene: ld [addr], a ... ret
local function prevWarpScene(x, s)
  local prev = x:symbol("wPrevWarp")
  if not prev then return nil end
  local bank, at = s.bank, s.address
  local function b(o) return x.rom:byte(bank, o) end
  local cases = {}
  for _ = 1, 8 do
    if b(at) ~= 0x21 or x.rom:word(bank, at + 1) ~= prev.address then break end
    at = at + 3
    local c = {}
    -- warp: `ld a, [hl+]` then `dec a` (warp 1) or `cp w`
    if b(at) ~= 0x2A then return nil end
    if b(at + 1) == 0x3D then c.warp, at = 1, at + 2
    elseif b(at + 1) == 0xFE then c.warp, at = b(at + 2), at + 3
    else return nil end
    local function skipFail()
      if b(at) == 0x20 then at = at + 2 elseif b(at) == 0xC0 then at = at + 1 else return false end
      return true
    end
    if not skipFail() then return nil end
    if b(at) ~= 0x2A or b(at + 1) ~= 0xFE then return nil end
    c.group, at = b(at + 2), at + 3
    if not skipFail() then return nil end
    if b(at) ~= 0x7E or b(at + 1) ~= 0xFE then return nil end
    c.number, at = b(at + 2), at + 3
    if not skipFail() then return nil end
    if b(at) == 0xAF then c.value, at = 0, at + 1
    elseif b(at) == 0x3E then c.value, at = b(at + 1), at + 2
    else return nil end
    cases[#cases + 1] = c
    if b(at) == 0x18 then
      at = at + 2  -- the jr to .got_scene; the next case follows it
    end
  end
  if #cases == 0 then return nil end
  -- .got_scene: the stores that end in `ret`
  local stores = {}
  for _ = 1, 4 do
    if b(at) ~= 0xEA then break end
    stores[#stores + 1] = x.rom:word(bank, at + 1)
    at = at + 3
  end
  if #stores == 0 then return nil end
  local bridge = x:symbol("wWalkingOnBridge")
  return { cases = cases, stores = stores, onBridge = bridge and bridge.address or nil }
end

-- Snowtop Mountain's outlook: the pan start, the coordinate compares the
-- stop script loops on, the WRAM byte CheckMenuOW reads, and the script it
-- calls on B (`ld a, BANK / ld hl, Script / call CallScript`)
local function panning(x, rows)
  local base = "SnowtopMountainOutsideStartPanningScript"
  local prep = x:symbol(base .. ".PreparePlayerSubstitute")
  local cy = x:symbol("SnowtopMountainOutsideStopPanningScript.CompareYCoord")
  local cx = x:symbol("SnowtopMountainOutsideStopPanningScript.CompareXCoord")
  local stop = x:symbol("SnowtopMountainOutsideStopPanningScript")
  local flag = x:symbol("wPanningAroundTinyMap")
  local saved = x:symbol("wSavedXCoord")
  if not (prep and cy and cx and stop and flag) then return nil end
  -- CompareYCoord: `ld a, [wYCoord] / sub n / ldh [hScriptVar], a`
  if byteAt(x, cy, 3) ~= 0xD6 then return nil end
  rows[hex(prep.bank, prep.address)] = { "g2_pc_pan_start" }
  rows[hex(cy.bank, cy.address)] = { "g2_pc_pan_compare", "y", byteAt(x, cy, 4) }
  rows[hex(cx.bank, cx.address)] = { "g2_pc_pan_compare", "x" }
  return { flag = flag.address, saved = saved and saved.address or nil, stop = label(stop) }
end

local function glyphs(x, bank, at, len, charmap)
  local bytes = {}
  for i = 0, len - 1 do
    local b = x.rom:byte(bank, at + i)
    if b == 0x53 or b == 0x50 then break end
    bytes[#bytes + 1] = b
  end
  local ok, s = pcall(x.gen2GlyphBytes, x, bytes, charmap)
  return ok and type(s) == "string" and s or nil
end

-- SpecialGiveShinyDitto (01:$7dc1) builds the party struct by hand; each
-- value is the immediate of a known instruction (checked byte for byte)
local function shinyDitto(x, charmap)
  local s = x:symbol("SpecialGiveShinyDitto")
  local nick = x:symbol("SpecialGiveShinyDitto.Nickname")
  local ot = x:symbol("SpecialGiveShinyDitto.OTAndExtra")
  if not (s and nick and ot) then return nil end
  local function imm(off, op) if byteAt(x, s, off) == op then return byteAt(x, s, off + 1) end end
  local species, item, move = imm(0x16, 0x3E), imm(0x22, 0x3E), imm(0x25, 0x3E)
  local level, personality = imm(0x38, 0x16), imm(0x55, 0x3E)
  if not (species and item and move and level and personality) then return nil end
  return {
    species = species, item = item, move = move, level = level,
    personality = personality,
    nickname = glyphs(x, nick.bank, nick.address, 11, charmap),
    ot = glyphs(x, ot.bank, ot.address, 8, charmap),
  }
end

-- Data_ReiBlessing: (chance, answer, happiness change) rows to a $FF
-- chance; HappinessChanges: three signed deltas a change, by band
-- (ChangeHappiness: `cp 100` / `cp 160`)
local function rei(x)
  local s, h, c = x:symbol("Data_ReiBlessing"), x:symbol("HappinessChanges"), x:symbol("ChangeHappiness")
  if not (s and h and c) then return nil end
  local rows = {}
  for i = 0, 7 do
    local r = x.rom:bytes(s.bank, s.address + i * 3, 3)
    rows[#rows + 1] = r
    if r[1] == 0xFF then break end
  end
  local n = 32
  local changes = {}
  for i = 0, n - 1 do changes[i + 1] = x.rom:bytes(h.bank, h.address + i * 3, 3) end
  local bands = { byteAt(x, c, 0x19), byteAt(x, c, 0x20) }
  return rows, changes, bands
end

-- EngineFlags: (address, mask) triples; the one IsKantoRadioOffAir tests
local function kantoRadio(x)
  local s, flags = x:symbol("IsKantoRadioOffAir"), x:symbol("EngineFlags")
  if not (s and flags) then return nil end
  -- `ld a, [addr] / bit n, a` at +8
  if byteAt(x, s, 8) ~= 0xFA or byteAt(x, s, 11) ~= 0xCB then return nil end
  local address = x.rom:word(s.bank, s.address + 9)
  local bit = math.floor((byteAt(x, s, 12) - 0x47) / 8)
  local mask = 2 ^ bit
  for i = 0, 400 do
    local at = flags.address + i * 3
    if at + 2 >= 0x8000 then break end
    if x.rom:word(flags.bank, at) == address and x.rom:byte(flags.bank, at + 2) == mask then
      return { engineFlag = i }
    end
  end
  return nil
end

function M.extend(x)
  local out = {}
  local rows = {}
  local charmap
  pcall(function() charmap = x:readSourceTable("charmap") end)
  local okd, d = pcall(shinyDitto, x, charmap)
  if okd and d then out.shinyDitto = d end
  local okr, reiRows, changes, bands = pcall(rei, x)
  if okr and reiRows then
    out.reiBlessing, out.happinessChanges, out.happinessBands = reiRows, changes, bands
  end
  local okk, k = pcall(kantoRadio, x)
  if okk and k then out.kantoRadio = k end
  -- the move each field-move check really asks CheckPartyMove for: `ld de,
  -- MOVE << 8 | ...` (HasRockSmash asks BRICK_BREAK on this build)
  local fieldMoves = {}
  for routine, move in pairs({ HasRockSmash = "ROCK_SMASH" }) do
    local s = x:symbol(routine)
    if s and byteAt(x, s, 0) == 0x11 then fieldMoves[move] = byteAt(x, s, 2) end
  end
  if next(fieldMoves) then out.fieldMoves = fieldMoves end
  -- THE TRAINER HOUSE: DailyTrainerHouseOpponents (class, id) pairs -- as
  -- many as PickDailyTrainerHouseOpponent's `ld a, n / call RandomRange`
  -- draws from -- and BTTrainerClassSprites (one sprite byte a class)
  local th = {}
  local pick = x:symbol("TrainerHouseB1FCallback.PickDailyTrainerHouseOpponent")
  local opps = x:symbol("DailyTrainerHouseOpponents")
  local sprites = x:symbol("BTTrainerClassSprites")
  if pick and opps and sprites and byteAt(x, pick, 10) == 0x3E then
    local n = byteAt(x, pick, 11)
    if n and n >= 1 and n <= 16 then
      th.opponents = {}
      for i = 0, n - 1 do
        th.opponents[i + 1] = { x.rom:byte(opps.bank, opps.address + i * 2), x.rom:byte(opps.bank, opps.address + i * 2 + 1) }
      end
      th.classSprites = x.rom:bytes(sprites.bank, sprites.address, 160)
      local rows109 = rows
      for name, cmd in pairs({
        ["TrainerHouseB1FCallback.PickDailyTrainerHouseOpponent"] = "g2_pc_trainer_house_pick",
        ["TrainerHouseReceptionistScript.GetOpponentName"] = "g2_pc_trainer_house_name",
        ["TrainerHouseReceptionistScript.LoadOpponentTrainer"] = "g2_pc_trainer_house_load",
      }) do
        local s = x:symbol(name)
        if s then rows109[hex(s.bank, s.address)] = { cmd } end
      end
      out.trainerHouse = th
    end
  end
  -- WONDER TRADE (Goldenrod's Teala): ValidPokemonLevels (min, max) a
  -- species -- DoWonderTrade draws RandomRange16 over the count its `ld bc,
  -- n` names and keeps a species the offered mon's level fits -- the two
  -- 256-name OT lists, and the six text_far lines it prints
  local wt = x:symbol("DoWonderTrade.random_trademon")
  local levels = x:symbol("ValidPokemonLevels")
  local ot1, ot2 = x:symbol("WonderTradeOTNames1"), x:symbol("WonderTradeOTNames2")
  if wt and levels and ot1 and ot2 and byteAt(x, wt, 11) == 0x01 then
    local count = x.rom:word(wt.bank, wt.address + 12)
    if count > 0 and count <= 600 then
      local w = { levels = {}, ot = {}, texts = {} }
      for i = 0, count - 1 do
        w.levels[i + 1] = { x.rom:byte(levels.bank, levels.address + i * 2), x.rom:byte(levels.bank, levels.address + i * 2 + 1) }
      end
      for _, list in ipairs({ ot1, ot2 }) do
        for i = 0, 255 do
          w.ot[#w.ot + 1] = glyphs(x, list.bank, list.address + i * 8, 8, charmap) or ""
        end
      end
      for key, name in pairs({ question = "WonderTrade.Text_WonderTradeQuestion",
          prompt = "WonderTrade.Text_WonderTradePrompt", confirm = "WonderTrade.Text_WonderTradeConfirm",
          setup = "WonderTrade.Text_WonderTradeSetup", ready = "WonderTrade.Text_WonderTradeReady" }) do
        local s = x:symbol(name)
        if s and byteAt(x, s, 0) == 0x08 then
          local okt, t = pcall(x.decodeGen2TextAt, x, byteAt(x, s, 3), x.rom:word(s.bank, s.address + 1), charmap, true)
          if okt and type(t) == "string" then w.texts[key] = t end
        end
      end
      out.wonderTrade = w
    end
  end
  local trendy = x:symbol("SpecialTrendyPhrase.DefaultTrendyPhrase")
  if trendy then
    local okt, t = pcall(glyphs, x, trendy.bank, trendy.address, 11, charmap)
    if okt and t then out.trendyDefault = t end
  end
  local ok, v = pcall(rockItems, x)
  if ok and v then out.rockItems = v end
  ok, v = pcall(region, x)
  if ok and v and v.kanto and v.orange then
    out.region = v
    local s = x:symbol("PokeCenter2FTileCallback.CheckKanto")
    if s then rows[hex(s.bank, s.address)] = { "g2_pc_region_kanto" } end
  end
  ok, v = pcall(apricorns, x)
  if ok and v then
    out.apricorns = v
    local s = x:symbol("Kurt1.CheckHaveAnyApricorns")
    if s then rows[hex(s.bank, s.address)] = { "g2_pc_any_apricorns" } end
  end
  local prev = {}
  for _, name in ipairs({ "RuggedRoadNorthFixBridgeCallback.RuggedRoadSouthFixBridge" }) do
    local s = x:symbol(name)
    if s then
      local okp, p = pcall(prevWarpScene, x, s)
      if okp and p then
        prev[hex(s.bank, s.address)] = p
        rows[hex(s.bank, s.address)] = { "g2_pc_prev_warp_scene", hex(s.bank, s.address) }
      end
    end
  end
  if next(prev) then out.prevWarp = prev end
  ok, v = pcall(panning, x, rows)
  if ok and v then out.panning = v end
  -- presentation-only inline blocks the port's renderer already covers:
  -- palette / sprite refreshes, the facing fix-ups on arrival, the Sinjoh
  -- chamber's Unown sounds, the Eevee mail's OT stamp
  for _, name in ipairs({
    "SnowtopMountainInsideFixFacing.FixFacing",
    "SnowtopMountainOutsideFlyPointAndFixFacing.FixFacing",
    "RuinsofAlphSinjohChamberSignpost.PlayUnownSound1",
    "RuinsofAlphSinjohChamberSignpost.PlayUnownSound2",
    "RuinsofAlphSinjohChamberSignpost.PlayUnownSound3",
    "EcruteakPokeCenter1FBillScript.SetEeveeMailOT",
  }) do
    local s = x:symbol(name)
    if s and not rows[hex(s.bank, s.address)] then rows[hex(s.bank, s.address)] = { "g2_nop" } end
  end
  if next(rows) then out.asmRows = rows end
  return out
end

function M.register(objects)
  objects.extenders[#objects.extenders + 1] = function(x)
    local out = M.extend(x)
    return "field109", next(out) and out or nil
  end
end

return M
