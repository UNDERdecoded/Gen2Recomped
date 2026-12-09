-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 121: more of the cartridges' own rules, read off the player's
-- ROM for field.gen2RomTables (registered into src/import/Gen2RomTables.lua's
-- `readers`).  Each reader checks the routine's instruction shape first; a
-- cartridge laid out another way contributes nothing.  Nothing here holds
-- cartridge data.
--
--   catchForms121  Polished Crystal: HeavyBallMultiplier's GetSpeciesWeight
--                  and MoonBallMultiplier's GetEvosAttacksPointer both go
--                  through GetSpeciesAndFormIndex, so a variant form (its own
--                  row in VariantSpeciesAndFormTable) has its OWN weight and
--                  its OWN evolutions.  Round 120 read species 1..NUM_SPECIES
--                  only; this reads the variant rows: weight[species][form]
--                  and moon[species][form] (true / false).
--   ballRng121     Prism: BallRandomBasedOnBall.  Every random byte of the
--                  catch (IsCriticalCapture, both bytes of each
--                  GetPokeBallWobble check) comes from StableRandom on an
--                  8-byte state picked by the ball (IsInSingularArray on a
--                  ball list; a ball not in it shares the default slot).
--                  The states are WRAM bank 2 -- SeedStableRNGSeedsWith
--                  TemporaryValues fills them from Random in
--                  FinishContinueFunction, so they last one session.  Read:
--                  the list, the default slot, StableRandom's two tables and
--                  its constants.
--   clockOption121 Prism: the OPTIONS menu row PrintHoursMins' 12 / 24-hour
--                  test reads (OptionsMenu_Options: address + bit, the value
--                  strings).
--   loadMap121     MapSetupScripts by hMapEntryMethod: `newloadmap <n>` names
--                  the setup the map is entered with (the Magnet Train's
--                  MAPSETUP_TRAIN).
local M = {}

local function byte(x, bank, a)
  local ok, v = pcall(function() return x.rom:byte(bank, a) end)
  return ok and v or nil
end
local function word(x, bank, a)
  local lo, hi = byte(x, bank, a), byte(x, bank, a + 1)
  return lo and hi and lo + hi * 256 or nil
end
local function sym(x, name)
  local ok, v = pcall(x.symbol, x, name)
  return ok and v or nil
end
local ANY = false
local function code(x, bank, a, want)
  for i, v in ipairs(want) do
    if v ~= false and byte(x, bank, a + i - 1) ~= v then return false end
  end
  return true
end
local function find(x, bank, from, span, want)
  for i = 0, span - 1 do
    if code(x, bank, from + i, want) then return from + i end
  end
  return nil
end
local function lo(v) return v % 256 end
local function hi(v) return math.floor(v / 256) % 256 end

local function charmap(x)
  if x._g2p121Charmap == nil then
    local ok, c = pcall(x.readSourceTable, x, "charmap")
    x._g2p121Charmap = ok and c or false
  end
  return x._g2p121Charmap or nil
end
-- a `@`-terminated string of plain glyphs
local function glyphs(x, bank, a, max)
  local bytes = {}
  for i = 0, (max or 24) - 1 do
    local b = byte(x, bank, a + i)
    if b == nil then return nil end
    if b == 0x50 then break end
    bytes[#bytes + 1] = b
  end
  local ok, s = pcall(x.gen2GlyphBytes, x, bytes, charmap(x))
  return ok and type(s) == "string" and s or nil, a + #bytes + 1
end

-- ------------------------------------------------------- Polished balls
local function catchForms121(x)
  if x.version ~= "polishedcrystal" then return nil end
  local okF, Forms = pcall(require, "src.import.Gen2PolishedForms")
  if not (okF and Forms.active(x)) then return nil end
  local T = Forms.tables(x)
  if not T then return nil end
  local out = {}
  -- HeavyBallMultiplier: `call GetSpeciesWeight`; GetSpeciesWeight:
  -- `call GetSpeciesAndFormIndex / ld hl, table / add hl, bc x4 / ld a, bank`
  local hb, gw, gi = sym(x, "HeavyBallMultiplier"), sym(x, "GetSpeciesWeight"), sym(x, "GetSpeciesAndFormIndex")
  if hb and gw and gi and find(x, hb.bank, hb.address, 16, { 0xCD, lo(gw.address), hi(gw.address) })
     and code(x, gw.bank, gw.address, { 0xCD, lo(gi.address), hi(gi.address), 0x21, ANY, ANY, 0x09, 0x09, 0x09, 0x09, 0x3E, ANY }) then
    local wt, wb = word(x, gw.bank, gw.address + 4), byte(x, gw.bank, gw.address + 11)
    local weight, n = {}, 0
    for _, row in ipairs(T.rows) do
      if row.position >= T.variantAt and row.form and row.form > 0 then
        local idx = T.first + row.position - T.variantAt
        local w = word(x, wb, wt + idx * 4)
        if w then
          weight[row.species] = weight[row.species] or {}
          weight[row.species][row.form] = math.floor(w / 256)
          n = n + 1
        end
      end
    end
    if n > 0 then out.weight = weight end
  end
  -- MoonBallMultiplier: `rst Predef` GetEvosAttacksPointer (which goes
  -- through GetSpeciesAndFormIndex into EvosAttacksPointers), then the type
  -- byte and, `inc hl` x n further, the item -- the same reads round 120's
  -- reader makes for the plain species
  local mb, ge, evo = sym(x, "MoonBallMultiplier"), sym(x, "GetEvosAttacksPointer"), sym(x, "EvosAttacksPointers")
  if mb and ge and evo and code(x, ge.bank, ge.address, { 0xCD, lo(gi and gi.address or 0), hi(gi and gi.address or 0), 0x21, lo(evo.address), hi(evo.address), 0x09, 0x09 }) then
    local c1 = find(x, mb.bank, mb.address, 24, { 0x3E, ANY, 0xCD, ANY, ANY, 0xFE, ANY, 0xC1, 0xC0 })
    if c1 then
      local q, incs = c1 + 9, 0
      while byte(x, mb.bank, q) == 0x23 and incs < 8 do incs = incs + 1 q = q + 1 end
      local c2 = find(x, mb.bank, q, 8, { 0x3E, ANY, 0xCD, ANY, ANY, 0xFE, ANY, 0xC1, 0xC0 })
      if c2 then
        local eb, ty, it = byte(x, mb.bank, c1 + 1), byte(x, mb.bank, c1 + 6), byte(x, mb.bank, c2 + 6)
        local moon, n = {}, 0
        for _, row in ipairs(T.rows) do
          if row.position >= T.variantAt and row.form and row.form > 0 then
            local idx = T.first + row.position - T.variantAt
            local pp = word(x, evo.bank, evo.address + idx * 2)
            if pp then
              moon[row.species] = moon[row.species] or {}
              moon[row.species][row.form] = (byte(x, eb, pp) == ty and byte(x, eb, pp + incs) == it)
              n = n + 1
            end
          end
        end
        if n > 0 then out.moon = moon end
      end
    end
  end
  return next(out) and out or nil
end

-- --------------------------------------------------------- Prism balls
local function ballRng121(x)
  local br, sr = sym(x, "BallRandomBasedOnBall"), sym(x, "StableRandom")
  local isa = sym(x, "IsInSingularArray")
  if not (br and sr and isa) then return nil end
  -- `push hl / push de / push bc / call .inner / pop bc / pop de / pop hl / ret`
  if not code(x, br.bank, br.address, { 0xE5, 0xD5, 0xC5, 0xCD, ANY, ANY, 0xC1, 0xD1, 0xE1, 0xC9 }) then return nil end
  local p = word(x, br.bank, br.address + 4)
  -- ld a, [wCurItem] / ld e, a / ld a, n / call StackCallInWRAMBankA / ld a, e
  -- ld hl, list / call IsInSingularArray / jr c, +2 / ld b, default / ld a, b
  -- ld bc, stride / ld hl, base / rst AddNTimes / farcall StableRandom
  local want = { 0xFA, ANY, ANY, 0x5F, 0x3E, ANY, 0xCD, ANY, ANY, 0x7B, 0x21, ANY, ANY,
                 0xCD, lo(isa.address), hi(isa.address), 0x38, 0x02, 0x06, ANY, 0x78,
                 0x01, ANY, 0x00, 0x21, ANY, ANY, 0xDF, 0xCF }
  if not code(x, br.bank, p, want) then return nil end
  local fb, fa = byte(x, br.bank, p + 29), word(x, br.bank, p + 30)
  if not (fb and fb % 0x80 == sr.bank and fa == sr.address) then return nil end
  local out = { slots = {}, default = byte(x, br.bank, p + 19), stride = byte(x, br.bank, p + 22) }
  local list = word(x, br.bank, p + 11)
  for i = 0, 31 do
    local v = byte(x, br.bank, list + i)
    if v == nil or v == 0xFF then break end
    if out.slots[v] == nil then out.slots[v] = i end
  end
  -- StableRandom: its parts, each checked by shape
  local b, a = sr.bank, sr.address
  local function inSR(want, span) return find(x, b, a, span or 0x160, want) end
  -- the LCG step: x*8 + (x&3)<<6 + x + add
  local lcg = inSR({ 0xC5, 0x7E, 0x06, 0x00, 0x1F, 0xCB, 0x18, 0x1F, 0xCB, 0x18, 0x7E, 0xCB, 0x37,
                     0x0F, 0xE6, 0xF8, 0x80, 0x86, 0xC6, ANY, 0x77, 0xC1, 0xC9 })
  -- the combiner: 0 add, 1 xor, 2 b - c, 3 c - b
  local mix = inSR({ 0xA7, 0x28, ANY, 0x3D, 0x28, ANY, 0x3D, 0x28, ANY, 0x79, 0x90, 0xC9,
                     0x78, 0x91, 0xC9, 0x78, 0x81, 0xC9, 0x78, 0xA9, 0xC9 })
  -- the 24-bit cycle table (`ld hl, n / ld b, 5`) and the low-byte table
  local cyc = inSR({ 0x21, ANY, ANY, 0x06, ANY, 0x23, 0x05, 0x28 })
  local low = inSR({ 0x21, ANY, ANY, 0x2A, 0xA7, 0x28, ANY, 0xBB, 0x20 })
  -- the multiply-with-carry step: `cp m / jr c / sub m`, `cp t`, `ld a, m / rst AddNTimes`
  local mod = inSR({ 0x2A, 0xFE, ANY, 0x38, 0x02, 0xD6, ANY, 0x57 })
  local top = inSR({ 0x7A, 0xFE, ANY, 0x20, 0x03, 0xCD })
  local mul = inSR({ 0x60, 0x6A, 0x3E, ANY, 0xDF })
  -- the xorshift head: three loads, `or`s and `call z, reseed`
  local head = code(x, b, a, { 0xC5, 0xD5, 0xE5, 0xCD, ANY, ANY, 0xCD, ANY, ANY, 0xCD, ANY, ANY,
                               0x23, 0x23, 0x23, 0xCD, ANY, ANY, 0xE1, 0xE5, 0x07, 0x07, 0x4F, 0xE6, 0x03 })
  if not (lcg and mix and cyc and low and mod and top and mul and head) then return nil end
  out.lcgAdd = byte(x, b, lcg + 19)
  local count = byte(x, b, cyc + 4) - 1
  local cycAt = word(x, b, cyc + 1) + 1
  out.cycle = {}
  for i = 0, count * 3 + 2 do out.cycle[#out.cycle + 1] = byte(x, b, cycAt + i) end
  local lowAt = word(x, b, low + 1)
  out.low = {}
  for i = 0, 31 do
    local v = byte(x, b, lowAt + i)
    out.low[#out.low + 1] = v
    if v == 0 or v == nil then break end
  end
  out.mod = byte(x, b, mod + 2)
  out.top = byte(x, b, top + 2)
  out.mul = byte(x, b, mul + 3)
  if byte(x, b, mod + 6) ~= out.mod then return nil end
  return out
end

-- -------------------------------------------------------- Prism clock
local function clockOption121(x)
  local ph, opts = sym(x, "PrintHoursMins"), sym(x, "OptionsMenu_Options")
  if not (ph and opts) then return nil end
  local o = find(x, ph.bank, ph.address, 8, { 0xFA, ANY, ANY, 0xE6, ANY, 0x28 })
  if not o then return nil end
  local addr, mask = word(x, ph.bank, o + 1), byte(x, ph.bank, o + 4)
  local bit
  for i = 0, 7 do if mask == 2 ^ i then bit = i end end
  if not bit then return nil end
  -- GetOptionPointer: `ld hl, OptionsMenu_Options / ld bc, 7`, each row
  -- `dw (bit << 13) | (address - $C000)`, `db max`, `dw strings`, `dw handler`
  local gp = sym(x, "GetOptionPointer")
  local size = 7
  if gp then
    local k = find(x, gp.bank, gp.address, 0x30, { 0x21, lo(opts.address), hi(opts.address), 0x01, ANY, 0x00 })
    if k then size = byte(x, gp.bank, k + 4) end
  end
  for r = 0, 24 do
    local at = opts.address + r * size
    local w = word(x, opts.bank, at)
    if not w then break end
    local rowBit = math.floor(w / 0x2000)
    local rowAddr = 0xC000 + w % 0x2000
    if rowAddr == addr and rowBit == bit then
      local max = byte(x, opts.bank, at + 2)
      local sp = word(x, opts.bank, at + 3)
      local values, q = {}, sp
      for _ = 0, max or 0 do
        local s
        s, q = glyphs(x, opts.bank, q, 16)
        if not s then return nil end
        values[#values + 1] = (s:gsub("%s+$", ""))
      end
      local out = { address = addr, bit = bit, row = r, values = values, twelve = 1 }
      -- its label: _RedrawOptions PlaceTexts the page's labels one after
      -- the other (GetOptionPageBaseData: `ld hl, table / add hl, bc x3`,
      -- rows `db count / dw text`; GetOptionPointer: `ld bc, rows*size /
      -- ld a, [page] / rst AddNTimes`)
      local pb = sym(x, "GetOptionPageBaseData")
      local perPage
      if gp then
        local k = find(x, gp.bank, gp.address, 0x30, { 0x01, ANY, 0x00, 0xFA, ANY, ANY, 0xDF })
        if k and byte(x, gp.bank, k + 1) % size == 0 then perPage = byte(x, gp.bank, k + 1) / size end
      end
      local k = pb and find(x, pb.bank, pb.address, 16, { 0x21, ANY, ANY, 0x09, 0x09, 0x09 })
      if perPage and k and x.gen2PrismDecodeTextAt then
        local tbl = word(x, pb.bank, k + 1)
        local page, line = math.floor(r / perPage), r % perPage
        local p = word(x, pb.bank, tbl + page * 3 + 1)
        for i = 0, line do
          if not p then break end
          local ok, s, len = pcall(x.gen2PrismDecodeTextAt, x, pb.bank, p, charmap(x))
          if not (ok and type(s) == "string" and type(len) == "number" and len > 0) then break end
          if i == line then out.label = (s:gsub("%s+$", "")) end
          p = p + len
        end
      end
      return out
    end
  end
  return nil
end

-- ------------------------------------------------- MapSetupScripts by n
local function loadMap121(x)
  local list, cmds = sym(x, "MapSetupScripts"), sym(x, "MapSetupCommands")
  if not list then return nil end
  local names = {}
  for name, loc in pairs(x.symbols or {}) do
    local kind = type(name) == "string" and name:match("^MapSetupScript_(%a+)$")
    if kind and type(loc) == "table" and cmds and tonumber(loc[1]) == cmds.bank then
      names[tonumber(loc[2])] = kind:lower()
    end
  end
  local out = {}
  for i = 0, 15 do
    local w = word(x, list.bank, list.address + i * 2)
    local kind = w and names[w]
    if not kind then break end
    out[0xF1 + i] = kind
  end
  return next(out) and { methods = out } or nil
end

-- ------------------------------------------- the lent mons (gift specials)
-- GiveShuckle (Gold / Silver / Crystal) and Prism's SpecialGiveNobusAggron:
--   ld a, species / ld [wCurPartySpecies], a / ld a, level / ld [..Level], a
--   ... ld [hl], item  (PartyMon1Item)
--   ld a, idHi / ld [hl+], a / ld [hl], idLo  (PartyMon1ID)
--   ld de, nickname / call CopyName2, ld de, OT / call CopyName2
--   (Prism: ld [hl], marker -- the byte past the OT's "@")
--   ld hl, flags / set bit, [hl]  (an EngineFlags row)
local function giftMon(x, label)
  local s = sym(x, label)
  if not s then return nil end
  local b, a = s.bank, s.address
  local cpy = sym(x, "CopyName2")
  local loads = {}
  local p = a
  for _ = 1, 4 do
    local k = find(x, b, p, 0x10, { 0x3E, ANY, 0xEA, ANY, ANY })
    if not k then break end
    loads[#loads + 1] = byte(x, b, k + 1)
    p = k + 5
    if #loads == 2 then break end
  end
  if #loads < 2 then return nil end
  local out = { species = loads[1], level = loads[2] }
  local it = find(x, b, p, 0x30, { 0x36, ANY, 0xC1, 0xF1 })
  if not it then return nil end
  out.item = byte(x, b, it + 1)
  local id = find(x, b, it, 0x20, { 0x3E, ANY, 0x22, 0x36, ANY })
  if not id then return nil end
  out.otId = byte(x, b, id + 1) * 256 + byte(x, b, id + 4)
  local names = {}
  local q = id
  for _ = 1, 2 do
    local k = cpy and find(x, b, q, 0x20, { 0x11, ANY, ANY, 0xCD, lo(cpy.address), hi(cpy.address) })
    if not k then return nil end
    names[#names + 1] = glyphs(x, b, word(x, b, k + 1), 12)
    q = k + 6
  end
  out.nickname, out.ot = names[1], names[2]
  if not (out.nickname and out.ot) then return nil end
  if code(x, b, q, { 0x36 }) then out.marker = true q = q + 2 end
  -- the flag: `ld hl, n / set bit, [hl]`, found in EngineFlags (`dw / db`)
  local f = find(x, b, q, 0x10, { 0x21, ANY, ANY, 0xCB, ANY })
  local ef = sym(x, "EngineFlags")
  if f and ef then
    local addr, op = word(x, b, f + 1), byte(x, b, f + 4)
    if op >= 0xC6 and (op - 0xC6) % 8 == 0 then
      local mask = 2 ^ ((op - 0xC6) / 8)
      for i = 0, 400 do
        local w, m = word(x, ef.bank, ef.address + i * 3), byte(x, ef.bank, ef.address + i * 3 + 2)
        if not w then break end
        if w == addr and m == mask then out.engineFlag = i break end
      end
    end
  end
  return out
end

-- ReturnShuckie: what it checks the handed-over mon against (Polished gives
-- Shuckie with a plain givepoke, so this is all it has):
--   ld a, [wCurPartySpecies] / cp species / jr nz
--   ld a, [hl+] / cp idHi / jr nz / ld a, [hl] / cp idLo / jr nz
--   ld de, OT / .CheckOT ... cp terminator
--   ld a, [hl] / cp happiness / ld a, 3 / jr nc   (happy to stay)
local function giftReturn(x, label)
  local s = sym(x, label)
  if not s then return nil end
  local b, a = s.bank, s.address
  local sp = find(x, b, a, 0x20, { 0xFA, ANY, ANY, 0xFE, ANY, 0x20 })
  local id = sp and find(x, b, sp, 0x30, { 0x2A, 0xFE, ANY, 0x20, ANY, 0x7E, 0xFE, ANY, 0x20 })
  local ck = sym(x, label .. ".CheckOT")
  if not (sp and id and ck) then return nil end
  local out = { species = byte(x, b, sp + 4), otId = byte(x, b, id + 2) * 256 + byte(x, b, id + 7) }
  local de = find(x, b, ck.address - 3, 3, { 0x11, ANY, ANY })
  local term = code(x, b, ck.address, { 0x1A, 0xBE, 0x20, ANY, 0xFE }) and byte(x, b, ck.address + 5)
  if not (de and term) then return nil end
  local p, bytes = word(x, b, de + 1), {}
  for i = 0, 15 do
    local v = byte(x, b, p + i)
    if v == nil or v == term or v == 0x50 then break end
    bytes[#bytes + 1] = v
  end
  local ok, str = pcall(x.gen2GlyphBytes, x, bytes, charmap(x))
  out.ot = ok and str or nil
  local h = find(x, b, ck.address, 0x40, { 0xFE, ANY, 0x3E, 0x03, 0x30 })
  if h then out.happy = byte(x, b, h + 1) end
  return out.ot and out or nil
end

-- Polished Crystal's LoadEnemyWildmon roaming arm (round 119's roamLoad reads
-- LoadEnemyMon's, which Polished does not have):
--   call GetRoamMonHP / ld a, [hl] / and a / jr z, .InitRoamHP
--   ld a, [hl] / ld [wEnemyMonHP + 1], a       -- the low byte only
--   ... .InitRoamHP: ... call GetRoamMonDVs / ... CopyBytes  -- the first
--   meeting's DVs (and personality / form) kept in the slot
local function roamLoad121(x)
  local s, hp, dv = sym(x, "LoadEnemyWildmon"), sym(x, "GetRoamMonHP"), sym(x, "GetRoamMonDVs")
  if not (s and hp and dv) then return nil end
  local k = find(x, s.bank, s.address, 0x300, { 0xCD, lo(hp.address), hi(hp.address), 0x7E, 0xA7, 0x28, ANY, 0x7E, 0xEA })
  if not k then return nil end
  local out = { width = 1, lowByte = true }
  local d = byte(x, s.bank, k + 6)
  local init = k + 7 + (d >= 128 and d - 256 or d)
  if find(x, s.bank, init, 0x20, { 0xCD, lo(dv.address), hi(dv.address) }) then out.dvs = true end
  return out
end

local function giftMons121(x)
  local out = {}
  out.shuckleReturn = giftReturn(x, "ReturnShuckie")
  out.shuckle = giftMon(x, "GiveShuckle")
  out.nobu = giftMon(x, "SpecialGiveNobusAggron")
  return next(out) and out or nil
end

function M.register(T)
  T.readers.giftMons121 = giftMons121
  T.readers.roamLoad121 = roamLoad121
  T.readers.catchForms121 = catchForms121
  T.readers.ballRng121 = ballRng121
  T.readers.clockOption121 = clockOption121
  T.readers.loadMap121 = loadMap121
end

M._catchForms121, M._ballRng121, M._clockOption121, M._loadMap121, M._giftMons121, M._roamLoad121 = catchForms121, ballRng121, clockOption121, loadMap121, giftMons121, roamLoad121

return M
