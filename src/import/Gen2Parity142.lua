-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 142, read off the player's ROM (field.gen2RomTables).
--
-- polishedTower142 (Polished Crystal)
--   The Battle Tower / Battle Factory engine as code the port's SM83 runner
--   (src/core/Sm83Lite133.lua) runs: the bank that holds the specials
--   (Special_BattleTower_Battle up to BattleTowerText), the bank that holds
--   the trainers, tier table, sets and DV spreads (BattleTowerTrainers up to
--   the end of BattleTower_DVSpreads), GiveBP and Divide, and every home
--   routine those reach.  Plus: the home routines the runtime gives natively
--   (hooks), the predef table rows the code names, the entry points by
--   label, the WRAM / SRAM / HRAM the routines use (manifest symbols), the
--   trainers' names and classes, each class's overworld sheet and gender,
--   BattleTowerText's line lists, UberMons, the party-select error lines.
-- Everything lands in the import cache; nothing here holds cartridge data.
-- Opcode values are the SM83 ISA; rst vectors are Polished's own layout
-- ($10 FarCall: dw addr (bit 15 = jump), db bank; $38 Predef: db id).
local H = require("src.import.Gen2Parity133")._h
local byte, word, sym = H.byte, H.word, H.sym

local M = {}

local function charmap(x)
  local ok, c = pcall(x.readSourceTable, x, "charmap")
  return ok and c or nil
end

-- an "@"-ended string or a text, n-grams and compression resolved
local function str(x, bank, a)
  if not (bank and a) then return nil end
  local okT, chars = pcall(x.gen2PolishedText, x, bank, a, 0)
  if okT and type(chars) == "table" then
    local okG, s = pcall(x.gen2GlyphBytes, x, chars, charmap(x))
    if okG and type(s) == "string" then return (s:gsub("%s+$", "")) end
  end
  return nil
end

local function text(x, bank, a)
  if not (bank and a) then return nil end
  local ok, v = pcall(x.decodeGen2TextAt, x, bank, a, charmap(x))
  if ok and type(v) == "string" and v ~= "" then return (v:gsub("%s+$", "")) end
  return str(x, bank, a)
end

-- the next label in `bank` past `a` that does not belong to the engine
local function stopAfter(x, bank, a, keep)
  local stop = 0x8000
  for name, loc in pairs(x.symbols or {}) do
    if type(loc) == "table" and tonumber(loc[1]) == bank then
      local b = tonumber(loc[2])
      if b and b > a and b < stop and not name:find("%.") and not (keep and keep(name)) then stop = b end
    end
  end
  return stop
end

-- every byte reachable from `entries` (bank, address), as merged ranges;
-- Polished's inline-operand rsts sized, far calls followed only into `farOk`
local function reach(x, entries, skip, farOk, predefIds)
  local ranges, seen, queue = {}, {}, {}
  local function add(b, a)
    if not a or a >= 0x8000 then return end
    if a < 0x4000 then b = 0 end
    local k = b * 65536 + a
    if skip[k] or seen[k] then return end
    seen[k] = true
    queue[#queue + 1] = { b, a }
  end
  for _, e in ipairs(entries) do add(e[1], e[2]) end
  local guard = 0
  while #queue > 0 and guard < 800 do
    guard = guard + 1
    local e = table.remove(queue, 1)
    local b, a = e[1], e[2]
    for _ = 1, 600 do
      local op = byte(x, b, a)
      if not op then break end
      local n = H.len(x, op)
      local pc = x.version == "polishedcrystal"
      if op == 0xFF and pc then n = 2 end
      local bb = a < 0x4000 and 0 or b
      ranges[bb] = ranges[bb] or {}
      table.insert(ranges[bb], { a, a + n - 1 })
      local jump = false
      if op == 0xCD or op == 0xC3 or op == 0xC4 or op == 0xCC or op == 0xD4 or op == 0xDC
         or op == 0xC2 or op == 0xCA or op == 0xD2 or op == 0xDA then
        add(b, word(x, b, a + 1))
      elseif op == 0x18 or op == 0x20 or op == 0x28 or op == 0x30 or op == 0x38 then
        local d = byte(x, b, a + 1) or 0
        add(b, a + 2 + (d > 127 and d - 256 or d))
      elseif op == 0xD7 and pc then
        local lo, hi, fb = byte(x, b, a + 1) or 0, byte(x, b, a + 2) or 0, byte(x, b, a + 3) or 0
        jump = hi >= 0x80
        local fa = lo + (hi % 0x80) * 256
        if farOk(fb, fa) then add(fb, fa) end
      elseif op == 0xFF and pc then
        local id = byte(x, b, a + 1) or 0
        if predefIds then predefIds[id % 0x80] = true end
        jump = id >= 0x80
      end
      a = a + n
      if op == 0xC9 or op == 0xC3 or op == 0x18 or op == 0xE9 or op == 0xD9 or jump then break end
    end
  end
  local out = {}
  for b, list in pairs(ranges) do
    table.sort(list, function(p, q) return p[1] < q[1] end)
    local merged = {}
    for _, r in ipairs(list) do
      local last = merged[#merged]
      if last and r[1] <= last[2] + 1 then last[2] = math.max(last[2], r[2])
      else merged[#merged + 1] = { r[1], r[2] } end
    end
    for _, r in ipairs(merged) do out[#out + 1] = { bank = b, from = r[1], to = r[2] } end
  end
  return out
end

local function hexOf(x, bank, from, to)
  local t = {}
  for p = from, to do t[#t + 1] = string.format("%02x", byte(x, bank, p) or 0) end
  return table.concat(t)
end

-- home routines the runtime gives natively (or skips)
local HOOK_NAMES = { "GetSRAMBank", "CloseSRAM", "OpenSRAM", "Random", "BattleRandom", "GetPokemonName",
  "GetMoveName", "GetBaseData", "PrintText", "YesNoBox", "DelayFrame", "DelayFrames", "_PlaceString",
  "PlaceString", "Crash", "ReturnToMapWithSpeechTextbox", "WaitSFX", "PlaySFX", "ApplyTilemapInVBlank",
  "_CopyBytes", "_ByteFill", "_AddNTimes", "GetItemName", "PlayCry", "MaxVolume" }
-- banked routines a farcall reaches that the runtime skips (or answers)
local SKIP_FAR = { "HealParty", "LoadPokemonData", "CalcExpAtLevel", "GetHyperTraining",
  "CompareLoadedAndSavedPlayerID", "BT_PartySelect", "BT_SwapRentals", "GetTypeName", "GetUsedSprite",
  "FreezeMonIcons", "WriteBattleTowerTrainerName" }
-- banked routines whose code is cached and run
local RUN_FAR = { "GiveBP", "Divide" }
-- labels the runtime calls by name
local ENTRY_NAMES = { "Special_BattleTower_Battle", "Special_BattleTower_GetBattleResult",
  "RunBattleTowerTrainer", "Special_BattleTower_CommitChallengeResult", "Special_BattleTower_GetChallengeState",
  "Special_BattleTower_SetChallengeState", "Special_BattleTower_SetupRentalMode",
  "Special_BattleTower_GenerateNextOpponent", "Special_BattleTower_NextRentalBattle",
  "Special_BattleTower_BeginChallenge", "Special_BattleTower_LoadOpponentTrainerAndPokemonsWithOTSprite",
  "BT_GetCurTrainer", "BT_GetCurTrainerIndex", "BT_InRentalMode", "BT_GetChallengeState", "BT_IncrementCurSwaps",
  "BT_GetPointsForTrainer", "BT_LegalityCheck", "BT_SetPlayerOT", "BT_LoadPartySelections",
  "PopulateBattleTowerTeam", "GenerateOpponentTrainer", "NewRentalTeam", "LoadRentalParty", "LoadOpponentParty",
  "BT_SetLevel", "BT_AppendOTMon", "GiveBP", "WriteBattleTowerTrainerName" }
local RAM_NAMES = { "wBattleResult", "wStringBuffer1", "wStringBuffer3", "wBT_PartySelectCounter", "wBT_PartySelections",
  "wBT_MonParty", "wBT_SecondaryMonParty", "wBT_OTMonParty", "wOTPartyCount", "wOTPartyMon1", "wPartyCount",
  "wPartyMon1", "wBattleTowerCurStreak", "wBattleTowerTopStreak", "wBattleFactoryCurStreak",
  "wBattleFactoryTopStreak", "wBattleFactorySwapCount", "wBattlePoints", "wOTPlayerName", "wOtherTrainerClass",
  "wMap1ObjectSprite", "wSaveFileExists", "wInitialOptions2", "wOptions2", "wInBattleTowerBattle",
  "wBattleTowerBattleEnded", "wLinkMode", "sBattleTowerChallengeState", "sBattleTower", "sBTTrainers",
  "sBT_MonParty", "sBT_OTMonParty1", "sBT_OTMonParty3", "wOTPartyMonNicknames", "wPartyMonNicknames",
  "hScriptVar", "hRandom", "hRandomAdd", "hRandomSub", "wCurPartyMon", "wBaseType1", "wBaseType2", "wNamedObjectIndex", "wCurSpecies", "wCurForm" }

local function at(s) return s and { bank = s.bank, address = s.address } or nil end

local function polishedTower(x)
  if x.version ~= "polishedcrystal" then return nil end
  local first, btText = sym(x, "Special_BattleTower_Battle"), sym(x, "BattleTowerText")
  local trainers, tiers = sym(x, "BattleTowerTrainers"), sym(x, "BattleTowerTierTable")
  local dv, pd = sym(x, "BattleTower_DVSpreads"), sym(x, "PredefPointers")
  if not (first and btText and trainers and tiers and dv and pd) then return nil end
  local out = { entries = {}, hooks = {}, skipFar = {}, predefs = {}, ram = {} }
  for _, n in ipairs(ENTRY_NAMES) do out.entries[n] = at(sym(x, n)) end
  if not (out.entries.RunBattleTowerTrainer and out.entries.GenerateOpponentTrainer) then return nil end
  local skip = {}
  for _, n in ipairs(HOOK_NAMES) do
    local s = sym(x, n)
    if s and s.address < 0x4000 then out.hooks[n] = s.address skip[s.address] = true end
  end
  for _, n in ipairs(SKIP_FAR) do
    local s = sym(x, n)
    if s then out.skipFar[n] = { bank = s.bank, address = s.address } skip[s.bank * 65536 + s.address] = true end
  end
  local runFar = {}
  for _, n in ipairs(RUN_FAR) do
    local s = sym(x, n)
    if s then runFar[s.bank * 65536 + s.address] = true end
  end
  -- the two engine ranges
  local b22, b1A = first.bank, trainers.bank
  local stop22 = btText.address
  local stop1A = stopAfter(x, b1A, dv.address)
  local chunks = { { bank = b22, from = first.address, to = stop22 - 1 },
    { bank = b1A, from = trainers.address, to = stop1A - 1 } }
  local function inChunks(b, a)
    for _, c in ipairs(chunks) do if c.bank == b and a >= c.from and a <= c.to then return true end end
    return false
  end
  local function farOk(b, a) return inChunks(b, a) or runFar[b * 65536 + a] == true end
  -- reach: the engine ranges, GiveBP, Divide
  local entries = {}
  for k in pairs(runFar) do entries[#entries + 1] = { math.floor(k / 65536), k % 65536 } end
  for _, c in ipairs(chunks) do
    for p = c.from, c.to do
      local op = byte(x, c.bank, p)
      if op == 0xCD or op == 0xC3 then
        local t = word(x, c.bank, p + 1)
        if t and t >= 0x100 and t < 0x4000 and not skip[t] then entries[#entries + 1] = { 0, t } end
      end
    end
  end
  local ids = {}
  local reached = reach(x, entries, skip, farOk, ids)
  -- the predef rows the reached code names (`dw` low, bank, high)
  local function predefName(b, a)
    for _, n in ipairs({ "StartBattle", "FillPP", "CalcPkmnStats", "FlagAction", "SmallFarFlagAction" }) do
      local s = sym(x, n)
      if s and s.address == a and (a < 0x4000 or s.bank == b) then return n end
    end
    return nil
  end
  for _, c in ipairs(chunks) do
    for p = c.from, c.to do
      if byte(x, c.bank, p) == 0xFF then ids[(byte(x, c.bank, p + 1) or 0) % 0x80] = true end
    end
  end
  for id in pairs(ids) do
    local t = pd.address + id * 3
    local lo, pb, hi = byte(x, pd.bank, t), byte(x, pd.bank, t + 1), byte(x, pd.bank, t + 2)
    if lo and pb and hi then
      local a = lo + hi * 256
      out.predefs[id] = { bank = pb, address = a, name = predefName(pb, a) }
    end
  end
  out.code = {}
  local total = 0
  local function addChunk(b, f, t)
    out.code[#out.code + 1] = { bank = b, start = f, hex = hexOf(x, b, f, t) }
    total = total + (t - f + 1)
  end
  for _, c in ipairs(chunks) do addChunk(c.bank, c.from, c.to) end
  for _, r in ipairs(reached) do
    if not inChunks(r.bank, r.from) or not inChunks(r.bank, r.to) then
      local to = r.to
      -- a banked routine's trailing operand table (_GiveUpto50K's cap) sits
      -- between its last instruction and the next label
      if r.bank ~= 0 then
        local nxt = stopAfter(x, r.bank, r.to)
        if nxt - 1 > to and nxt - 1 - to <= 0x10 then to = nxt - 1 end
      end
      addChunk(r.bank, r.from, to)
    end
  end
  if total > 0x6000 then
    pcall(function() require("src.core.Logger").warn("polishedTower142: code too large (" .. total .. " bytes)") end)
    return nil
  end
  out.codeBytes = total
  -- RAM (manifest symbols)
  for _, n in ipairs(RAM_NAMES) do
    local s = sym(x, n)
    if s then out.ram[n] = s.address end
  end
  if not (out.ram.sBattleTowerChallengeState and out.ram.sBT_OTMonParty1 and out.ram.wOTPartyMon1
          and out.ram.wBattleTowerCurStreak and out.ram.wBattlePoints) then return nil end
  out.ram.hScriptVar = out.ram.hScriptVar or 0xFF85
  -- the party struct's length: BT_LegalityCheck.NextPartyMon `ld bc, n`
  out.structLen = 0x30
  local np = sym(x, "BT_LegalityCheck.NextPartyMon")
  if np and byte(x, np.bank, np.address + 1) == 0x01 then out.structLen = word(x, np.bank, np.address + 2) end
  -- the trainers: WriteBattleTowerTrainerName `ld hl, BattleTowerTrainers /
  -- ld a, rowLen / rst AddNTimes / ld de, wOTPlayerName / ld bc, nameLen`
  local wn = sym(x, "WriteBattleTowerTrainerName")
  local rowLen, nameLen = 11, 10
  if wn and byte(x, wn.bank, wn.address + 3) == 0x3E then rowLen = byte(x, wn.bank, wn.address + 4) end
  if wn and byte(x, wn.bank, wn.address + 9) == 0x01 then nameLen = word(x, wn.bank, wn.address + 10) end
  local cm = charmap(x)
  out.trainers = {}
  local count = math.floor((tiers.address - trainers.address) / rowLen)
  for i = 0, count - 1 do
    local base = trainers.address + i * rowLen
    local chars = {}
    for k = 0, nameLen - 1 do
      local c = byte(x, b1A, base + k)
      if not c or c == 0x50 or c == 0x53 then break end
      chars[#chars + 1] = c
    end
    local okG, name = pcall(x.gen2GlyphBytes, x, chars, cm)
    out.trainers[i] = { name = okG and name or "", class = byte(x, b1A, base + rowLen - 1) or 0 }
  end
  out.trainerCount = count
  -- BTTrainerClassSprites (class - 1) -> overworld sheet; the genders flags
  local sp = sym(x, "BTTrainerClassSprites")
  local ow = (x.gen2OverworldSprites and x:gen2OverworldSprites()) or {}
  local gs = sym(x, "BTTrainerClassGenders")
  out.classes = {}
  local maxClass = 0
  for _, t in pairs(out.trainers) do if t.class > maxClass then maxClass = t.class end end
  for c = 1, maxClass do
    local row = {}
    if sp then
      local id = byte(x, sp.bank, sp.address + c - 1)
      row.spriteId = id
      row.sprite = id and ow[id] and ow[id].id or nil
    end
    if gs then
      local b = byte(x, gs.bank, gs.address + math.floor((c - 1) / 8)) or 0
      row.female = math.floor(b / 2 ^ ((c - 1) % 8)) % 2 == 1
    end
    out.classes[c] = row
  end
  -- BattleTowerText: the two special classes (`ld a, [wOtherTrainerClass] /
  -- cp tycoon / jr z / cp head`), then each pool's three line lists
  out.texts = {}
  local tb = btText.bank
  local p0 = btText.address
  if byte(x, tb, p0) == 0xFA and byte(x, tb, p0 + 3) == 0xFE then out.tycoonClass = byte(x, tb, p0 + 4) end
  if byte(x, tb, p0 + 7) == 0xFE then out.headClass = byte(x, tb, p0 + 8) end
  local rr = sym(x, "RandomRange")
  local function pool(key, label, n)
    local s = sym(x, label)
    if not s then return end
    local lists = {}
    for slot = 0, 2 do
      local lp = word(x, tb, s.address + slot * 2)
      local list = {}
      for i = 0, n - 1 do
        local tp = lp and word(x, tb, lp + i * 2)
        list[i + 1] = tp and str(x, tb, tp) or ""
      end
      lists[slot + 1] = list
    end
    out.texts[key] = lists
  end
  -- the pool sizes: `ld a, n / call RandomRange / ld hl, list`
  local sizes = {}
  if rr then
    local rl, rh = rr.address % 256, math.floor(rr.address / 256)
    for p = p0, p0 + 0x60 do
      if byte(x, tb, p) == 0x3E and byte(x, tb, p + 2) == 0xCD and byte(x, tb, p + 3) == rl
         and byte(x, tb, p + 4) == rh and byte(x, tb, p + 5) == 0x21 then
        sizes[word(x, tb, p + 6)] = byte(x, tb, p + 1)
      end
    end
  end
  local function size(label)
    local s = sym(x, label)
    return s and sizes[s.address] or 1
  end
  pool("male", "BTMaleTrainerTexts", size("BTMaleTrainerTexts"))
  pool("female", "BTFemaleTrainerTexts", size("BTFemaleTrainerTexts"))
  pool("tycoon", "BTTycoonTexts", 1)
  pool("head", "BFHeadTexts", 1)
  -- UberMons: (species, form) pairs to a zero
  local ub = sym(x, "UberMons")
  if ub then
    out.ubers = {}
    for i = 0, 40 do
      local s = byte(x, ub.bank, ub.address + i * 2)
      if not s or s == 0 then break end
      out.ubers[#out.ubers + 1] = { species = s, form = byte(x, ub.bank, ub.address + i * 2 + 1) or 0 }
    end
  end
  -- the party select's lines
  out.lines = {}
  -- Choose3MonString ends in Polished's two-tile PK MN glyph pair ($D2 $D3),
  -- which this build's charmap does not name (the Gen 2 fallback reads them
  -- as 'm 'r): they are handed to the glyph pass as "PK" / "MN"
  local c3 = sym(x, "Choose3MonString")
  if c3 then
    local okT, chars = pcall(x.gen2PolishedText, x, c3.bank, c3.address, 0)
    if okT and type(chars) == "table" then
      -- the text up to the pair, the pair as tile codes (drawn with
      -- Font.drawCode, as the battle menu draws the same two tiles)
      local head, codes = {}, {}
      for _, c in ipairs(chars) do
        if c == 0xD2 or c == 0xD3 then codes[#codes + 1] = c
        elseif #codes == 0 then head[#head + 1] = c end
      end
      local okG, v = pcall(x.gen2GlyphBytes, x, head, cm)
      if okG and type(v) == "string" then
        -- the glyph pass trims a trailing space; the pair stands after it
        if head[#head] == 0x7F then v = v .. " " end
        out.lines.choose3 = { text = v, codes = codes, plain = v .. (#codes > 0 and "PKMN" or "") }
      end
    end
  end
  for k, label in pairs({ sameSpecies = "BTText_SameSpecies", sameItem = "BTText_SameItem",
      tooMany = "BT_PartySelect.too_many_mons_text", newRentals = "Special_BattleTower_NextRentalBattle.NewRentalsText",
      trade = "Special_BattleTower_NextRentalBattle.TradeBeforeBattle" }) do
    local s = sym(x, label)
    if s then out.lines[k] = text(x, s.bank, s.address) end
  end
  -- NextRentalBattle's hint lines, by address (the PrintText the runner
  -- captures names one of these)
  out.rentalHints, out.hintKeys = {}, {}
  for _, k in ipairs({ "ExpectThese3", "ExpectThese2", "ExactMonUsingMove", "SomeMonUsingMove", "NoTypePreference",
      "PrefersType" }) do
    local s = sym(x, "Special_BattleTower_NextRentalBattle." .. k)
    if s then
      out.rentalHints[s.address] = text(x, s.bank, s.address)
      out.hintKeys[k] = s.address
    end
  end
  -- TypeNames: one self-relative offset per type up to EggGroupNames
  local tn, eg = sym(x, "TypeNames"), sym(x, "EggGroupNames")
  if tn and eg and eg.bank == tn.bank and eg.address > tn.address then
    out.typeNames = {}
    for i = 0, eg.address - tn.address - 1 do
      local o = byte(x, tn.bank, tn.address + i)
      out.typeNames[i] = o and str(x, tn.bank, tn.address + i + o) or nil
    end
  end
  -- the charmap's "0" (RunBattleTowerTrainer writes `add $digit0` into
  -- wStringBuffer1)
  local digits = {}
  for code, g in pairs(cm or {}) do if g == "0" then digits[#digits + 1] = tonumber(code) end end
  table.sort(digits)
  out.digit0 = digits[1]
  return out
end

-- prismArcade142 (Prism): what the score screens still lacked
--   glyphs      the charmap's glyph for every tile code, so a tile the score
--               routines write straight into the tilemap (the subtotal's
--               `ld [hl], $F1` multiply sign, the stopwatch digits) draws
--   stopwatch   _PrintFormattedStopwatchValue and the home SimpleDivide it
--               calls, so the battle time is the cartridge's own layout
local function prismArcade(x)
  if x.version ~= "prism" then return nil end
  local out = {}
  local cm = charmap(x)
  out.glyphs = {}
  for c = 0, 255 do
    local ok, g = pcall(x.textGlyph, x, cm, c)
    if ok and type(g) == "string" and not g:find("^{") and not g:find("^<") then
      -- the port's Gen 2 font spells the multiply sign "x", as the PACK does
      if g == "\195\151" then g = "x" end
      out.glyphs[c] = g
    end
  end
  local pf = sym(x, "_PrintFormattedStopwatchValue")
  if pf then
    local stop = stopAfter(x, pf.bank, pf.address, function(n) return n:find("^_PrintFormatted") ~= nil end)
    local reached = reach(x, { { pf.bank, pf.address } }, {}, function() return false end)
    out.code = {}
    local hasTail = false
    for _, r in ipairs(reached) do
      out.code[#out.code + 1] = { bank = r.bank, start = r.from, hex = hexOf(x, r.bank, r.from, r.to) }
      if r.bank == pf.bank and r.to >= pf.address then hasTail = true end
    end
    if stop - 1 > pf.address and stop - pf.address <= 0x100 then
      out.code[#out.code + 1] = { bank = pf.bank, start = pf.address, hex = hexOf(x, pf.bank, pf.address, stop - 1) }
    end
    out.stopwatch = { bank = pf.bank, address = pf.address, reached = hasTail }
  end
  return next(out.glyphs) and out or nil
end

function M.register(T)
  T.readers.polishedTower142 = polishedTower
  T.readers.prismArcade142 = prismArcade
end

M._polishedTower, M._prismArcade = polishedTower, prismArcade
return M
