-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL'S BATTERY SAVE <-> this port's save table (round 114).
--
-- Gen2Save hands a Polished Crystal save here; Gold, Silver, Crystal and Prism
-- never reach this file.  Every address, size and constant comes from the
-- player's ROM at import (src/import/Gen2PolishedSave.lua ->
-- data.field.polished.save114); without that table the codec refuses, it
-- never guesses with Crystal's numbers.
--
-- WHAT THE HACK CHANGED, as its routines do it:
--
--   * the main block is one WRAM run (SavePlayerData / SavePokemonData) with
--     its own anchor, its own checksum range and its own check values; a
--     second, identical copy (SaveBackup*) is what TryLoadSaveFile falls back
--     to when the first fails its checksum
--   * sSaveVersion must hold the pair SaveCurrentVersion writes, or
--     VerifyGameVersion stops on the upgrade screen for ever
--   * NO BOX BUFFER.  Twenty boxes of twenty are tables of one-byte database
--     entries plus a flag array saying which of the two databases each lives
--     in (sNewBox*); the mons themselves sit in sBoxMons1A/1B/1C and
--     sBoxMons2A/2B/2C, 49 bytes each (savemon_struct).  The game LOADS the
--     table from its backup copy (LoadStorageSystem), so both are written.
--   * a stored mon keeps PP UPS only (DecodeTempMon refills PP), its
--     happiness..level block three bytes earlier, three EXTRA bytes (hyper
--     training first), a 10-char nickname and a 7-char OT with no
--     terminators, every name byte cut to seven bits (EncodeTempMon swaps
--     space, the terminator and $00 for three spare codes) and a 16-bit
--     checksum spread over the names' top bits (ChecksumTempMon).  A record
--     whose checksum fails is a BAD EGG on the cartridge and is skipped here.
--   * six DVs, EVs (the old stat-exp slot), a personality byte (shiny,
--     ability, nature) and a form byte (gender, egg, species > 255, form) --
--     the port's Gen2PolishedStats / Gen2PolishedNature model already keeps
--     them as mon.dvs / mon.statExp / mon.pcPersonality / mon.pcNature /
--     mon.form
--   * five bag lists (items, medicine, balls, berries, PC), a zero-ended key
--     item list, a TM/HM flag array, seven apricorn counts
--   * no stored day-care EGG: the man only remembers that he has one
local bit = require("bit")

local M = {}

local function layoutOf(data)
  local f = data and data.field
  local p = type(f) == "table" and f.polished or nil
  local t = type(p) == "table" and p.save114 or nil
  return type(t) == "table" and t or nil
end
M.layout = layoutOf

local function num(t, k) return t and (t[k] or t[tostring(k)]) end

-- ---------------------------------------------------------------- bytes

local function u8(bytes, off) return bytes:byte(off + 1) or 0 end
local function u16be(bytes, off) return u8(bytes, off) * 256 + u8(bytes, off + 1) end
local function u24be(bytes, off) return u8(bytes, off) * 65536 + u8(bytes, off + 1) * 256 + u8(bytes, off + 2) end
local function u16le(bytes, off) return u8(bytes, off) + u8(bytes, off + 1) * 256 end

local Buf = {}
Buf.__index = Buf
local function newBuf(src, size)
  local b = setmetatable({ n = size }, Buf)
  if src and #src == size then
    for i = 1, size do b[i] = src:byte(i) end
  else
    for i = 1, size do b[i] = 0 end
  end
  return b
end
function Buf:get(off) return self[off + 1] or 0 end
function Buf:set(off, v) self[off + 1] = bit.band(math.floor(tonumber(v) or 0), 0xFF) end
function Buf:set16be(off, v) v = math.floor(tonumber(v) or 0) self:set(off, bit.rshift(v, 8)) self:set(off + 1, v) end
function Buf:set24be(off, v)
  v = math.floor(tonumber(v) or 0)
  self:set(off, bit.rshift(v, 16)) self:set(off + 1, bit.rshift(v, 8)) self:set(off + 2, v)
end
function Buf:set16le(off, v) v = math.floor(tonumber(v) or 0) self:set(off, v) self:set(off + 1, bit.rshift(v, 8)) end
function Buf:bitSet(base, index, on)
  local off = base + math.floor(index / 8)
  local mask = bit.lshift(1, index % 8)
  local cur = self:get(off)
  self:set(off, on and bit.bor(cur, mask) or bit.band(cur, bit.bnot(mask)))
end
function Buf:string()
  local parts = {}
  for i = 1, self.n, 4096 do
    local chunk = {}
    for j = i, math.min(self.n, i + 4095) do chunk[#chunk + 1] = string.char(self[j]) end
    parts[#parts + 1] = table.concat(chunk)
  end
  return table.concat(parts)
end
local function sum16(get, from, len)
  local s = 0
  for i = from, from + len - 1 do s = s + get(i) end
  return bit.band(s, 0xFFFF)
end

local function bitGet(bytes, base, index)
  return bit.band(u8(bytes, base + math.floor(index / 8)), bit.lshift(1, index % 8)) ~= 0
end

-- WRAM address -> file offset through the import's mirrored runs
local function mapper(L)
  local runs = L.runs or {}
  local function off(addr)
    addr = tonumber(addr)
    if not addr then return nil end
    for _, r in ipairs(runs) do
      if addr >= r.wram and addr < r.wram + r.size then return r.file + (addr - r.wram) end
    end
    return nil
  end
  return off
end

-- ---------------------------------------------------------------- text

local function glyphTables(L)
  local byByte, byToken, maxToken = {}, {}, 1
  for k, g in pairs(L.glyphs or {}) do
    local b = tonumber(k)
    if b and type(g) == "string" and g ~= "" then
      byByte[b] = g
      local cur = byToken[g]
      -- the space is $7F; otherwise the lowest printable byte wins
      if cur == nil or (b ~= 0x7F and cur ~= 0x7F and b < cur) or g == " " and b == 0x7F then
        byToken[g] = b
      end
      if #g > maxToken then maxToken = #g end
    end
  end
  return { byByte = byByte, byToken = byToken, maxToken = maxToken }
end

local function decodeName(G, list, term)
  local out = {}
  for _, b in ipairs(list) do
    if b == term then break end
    out[#out + 1] = G.byByte[b] or "?"
  end
  return table.concat(out)
end

-- text -> at most `chars` bytes (no terminator added)
local function encodeChars(G, text, chars)
  text = tostring(text or "")
  local out, pos = {}, 1
  while #out < chars and pos <= #text do
    local b, len
    for try = math.min(G.maxToken, #text - pos + 1), 1, -1 do
      local v = G.byToken[text:sub(pos, pos + try - 1)]
      if v then b, len = v, try break end
    end
    if not b then
      local c = text:byte(pos)
      len = (c < 0x80 and 1) or (c < 0xE0 and 2) or (c < 0xF0 and 3) or 4
      b = G.byToken["?"] or 0x7F
    end
    out[#out + 1] = b
    pos = pos + len
  end
  return out
end

local function readList(bytes, off, n)
  local t = {}
  for i = 0, n - 1 do t[#t + 1] = u8(bytes, off + i) end
  return t
end

local function writeName(buf, G, off, len, chars, text, term)
  local list = encodeChars(G, text, chars)
  for i = 0, len - 1 do buf:set(off + i, list[i + 1] or term) end
end

-- ---------------------------------------------------------------- crosswalks

local function walks(data, G2)
  local cw = G2.crosswalks(data)
  cw.keyItemsByIndex, cw.keyItemIndex = {}, {}
  cw.speciesByIndex = {}
  for id, def in pairs(data.items or {}) do
    if type(def) == "table" and def.keyItemIndex then
      cw.keyItemsByIndex[def.keyItemIndex] = id
      cw.keyItemIndex[id] = def.keyItemIndex
    end
  end
  for id, def in pairs(data.pokemon or {}) do
    if type(def) == "table" and tonumber(def.index) then cw.speciesByIndex[tonumber(def.index)] = id end
  end
  return cw
end

-- ---------------------------------------------------------------- mons

local STATUS_BIT = { PSN = 3, BRN = 4, FRZ = 5, PAR = 6 }
local function decodeStatus(b)
  if bit.band(b, 7) > 0 then return "SLP" end
  if bit.band(b, 0x88) ~= 0 then return "PSN" end
  for name, idx in pairs(STATUS_BIT) do
    if bit.band(b, bit.lshift(1, idx)) ~= 0 then return name end
  end
  return nil
end
local function encodeStatus(status)
  if status == "SLP" then return 7 end
  if status and STATUS_BIT[status] then return bit.lshift(1, STATUS_BIT[status]) end
  return 0
end

local KEYS = { "hp", "attack", "defense", "speed", "spatk", "spdef" }

local function maxPP(cw, id, ups)
  local mdef = id and cw.moveDefs and cw.moveDefs[id]
  local base = math.max(0, tonumber(mdef and mdef.pp) or 0)
  return base + (ups or 0) * math.floor(base / 5)
end

local function speciesName(cw, species)
  local def = species and cw.speciesDefs[species]
  return (def and (def.translationSourceName or def.name)) or species or ""
end

-- the fields every layout shares, from a reader `at(field, i)` over the
-- struct the offsets name (party_struct, box_struct or savemon_struct)
local function decodeCore(L, cw, at, o, extra)
  local m = L.masks
  local formByte = at(o.Form)
  local idx = at(o.Species) + (bit.band(formByte, m.ext) ~= 0 and 256 or 0)
  if at(o.Species) == 0 then return nil end
  local species = cw.speciesByIndex[idx] or string.format("SPECIES_%03d", idx)
  local dv1, dv2, dv3 = at(o.DVs), at(o.DVs + 1), at(o.DVs + 2)
  local dvs = {
    hp = math.floor(dv1 / 16), attack = dv1 % 16, defense = math.floor(dv2 / 16), speed = dv2 % 16,
    spatk = math.floor(dv3 / 16), spdef = dv3 % 16,
  }
  dvs.special = dvs.spatk
  local evs = {}
  for c, k in ipairs(KEYS) do evs[k] = at(o.EVs + c - 1) end
  evs.hyper = extra and extra[1] or 0
  local personality = at(o.Personality)
  local mon = {
    species = species,
    otId = at(o.ID) * 256 + at(o.ID + 1),
    exp = at(o.Exp) * 65536 + at(o.Exp + 1) * 256 + at(o.Exp + 2),
    dvs = dvs,
    statExp = evs,
    pcPersonality = personality,
    pcFormByte = formByte,
    happiness = at(o.Happiness),
    pokerus = at(o.PokerusStatus),
    caughtData = at(o.CaughtData) * 256 + at(o.CaughtData + 1),
    caughtLocation = at(o.CaughtData + 2),
    level = at(o.Level),
    moves = {},
  }
  local nature = bit.band(personality, 0x1F)
  if nature < 25 then mon.pcNature = nature end
  if bit.band(personality, m.shiny) ~= 0 then mon.shiny = true end
  local form = bit.band(formByte, m.formMask)
  if form > 1 then mon.form = form end
  local def = cw.speciesDefs[species]
  if not (def and tonumber(def.genderRatio) == 255) then
    mon.gender = bit.band(formByte, m.female) ~= 0 and "female" or "male"
  end
  if extra then mon.pcExtra = { extra[1], extra[2], extra[3] } end
  local item = at(o.Item)
  if item > 0 then mon.item = cw.itemsByIndex[item] end
  for i = 0, 3 do
    local mv = at(o.Moves + i)
    if mv > 0 then mon.moves[#mon.moves + 1] = { id = cw.movesByIndex[mv] } end
  end
  if bit.band(formByte, m.egg) ~= 0 then
    mon.isEgg = true
    mon.eggSteps = (mon.happiness or 0) * 256
    mon.happiness = nil
  end
  return mon
end

-- PP bytes of a party / box struct
local function decodePP(mon, at, o)
  for i, mv in ipairs(mon.moves) do
    local b = at(o.PP + i - 1)
    mv.pp, mv.ppUps = bit.band(b, 0x3F), bit.rshift(b, 6)
  end
end

local function ensureForm(cw, mon, mask)
  local raw = tonumber(mon.pcFormByte)
  if mon.form then return mon.form end
  if raw and bit.band(raw, mask) <= 1 then return bit.band(raw, mask) end
  local def = cw.speciesDefs[mon.species]
  return (def and def.forms) and 1 or 0
end

-- the shared fields into `put(field offset, byte)`
local function encodeCore(L, cw, put, o, mon, data)
  local m = L.masks
  local okS, PS = pcall(require, "src.pokemon.Gen2PolishedStats")
  local dvs = (okS and PS.dvsOf) and PS.dvsOf(mon.dvs) or (mon.dvs or {})
  local evs = (okS and PS.evsOf) and PS.evsOf(mon.statExp) or (mon.statExp or {})
  local def = cw.speciesDefs[mon.species]
  local idx = tonumber(def and def.index) or cw.pokemonIndex[mon.species] or 0
  put(o.Species, idx % 256)
  put(o.Item, (mon.item and cw.itemsIndex[mon.item]) or 0)
  for i = 0, 3 do
    local mv = mon.moves and mon.moves[i + 1]
    put(o.Moves + i, mv and (cw.movesIndex[mv.id] or 0) or 0)
  end
  local id = math.floor(tonumber(mon.otId) or 0)
  put(o.ID, bit.rshift(id, 8)) put(o.ID + 1, id)
  local exp = math.floor(tonumber(mon.exp) or 0)
  put(o.Exp, bit.rshift(exp, 16)) put(o.Exp + 1, bit.rshift(exp, 8)) put(o.Exp + 2, exp)
  for c, k in ipairs(KEYS) do put(o.EVs + c - 1, math.min(255, tonumber(evs[k]) or 0)) end
  local function n(k) return (tonumber(dvs[k]) or 0) % 16 end
  put(o.DVs, n("hp") * 16 + n("attack"))
  put(o.DVs + 1, n("defense") * 16 + n("speed"))
  put(o.DVs + 2, n("spatk") * 16 + n("spdef"))
  -- personality: keep the stored ability bits, the nature the port keeps,
  -- the shiny flag
  local p = tonumber(mon.pcPersonality) or 0
  local nature = tonumber(mon.pcNature)
  if nature then p = bit.bor(bit.band(p, bit.bnot(0x1F)), nature % 32) end
  local shiny = mon.shiny
  if shiny == nil and mon.pcPersonality == nil then
    -- a mon the port made before it carried a personality byte: whatever
    -- the port shows it as
    local okP, Pokemon = pcall(require, "src.pokemon.Pokemon")
    if okP and Pokemon.isShiny then
      local ok, v = pcall(Pokemon.isShiny, mon)
      shiny = ok and v or nil
    end
  end
  if shiny == true then p = bit.bor(p, m.shiny) elseif shiny == false then p = bit.band(p, bit.bnot(m.shiny)) end
  put(o.Personality, p)
  local fb = ensureForm(cw, mon, m.formMask) % (m.formMask + 1)
  if idx > 255 then fb = bit.bor(fb, m.ext) end
  if mon.isEgg then fb = bit.bor(fb, m.egg) end
  local gender = mon.gender
  if gender == nil and tonumber(mon.pcFormByte) then
    gender = bit.band(tonumber(mon.pcFormByte), m.female) ~= 0 and "female" or "male"
  elseif gender == nil then
    local okP, Pokemon = pcall(require, "src.pokemon.Pokemon")
    if okP and Pokemon.genderOf then
      local ok, g = pcall(Pokemon.genderOf, data, mon)
      gender = ok and g or nil
    end
  end
  if gender == "female" then fb = bit.bor(fb, m.female) end
  put(o.Form, fb)
  if mon.isEgg then
    put(o.Happiness, math.max(0, math.min(255, math.ceil((tonumber(mon.eggSteps) or 0) / 256))))
  else
    put(o.Happiness, tonumber(mon.happiness) or 0)
  end
  put(o.PokerusStatus, tonumber(mon.pokerus) or 0)
  local cd = math.floor(tonumber(mon.caughtData) or 0)
  put(o.CaughtData, bit.rshift(cd, 8)) put(o.CaughtData + 1, cd)
  put(o.CaughtData + 2, tonumber(mon.caughtLocation) or 0)
  put(o.Level, tonumber(mon.level) or 1)
end

local function extraOf(mon)
  local e = type(mon.pcExtra) == "table" and mon.pcExtra or {}
  local hyper = type(mon.statExp) == "table" and tonumber(mon.statExp.hyper) or nil
  return { hyper or tonumber(e[1]) or 0, tonumber(e[2]) or 0, tonumber(e[3]) or 0 }
end

-- savemon_struct: checksum over the coded record (ChecksumTempMon)
local function checksumOf(S, rec)
  local s = S.seed or 0
  for i = 1, S.fullBytes do s = s + rec[i] * i end
  for i = 1, S.nameBytes do s = s + bit.band(rec[S.fullBytes + i], 0x7F) * (S.fullBytes + 1 + i) end
  return bit.band(s, 0xFFFF)
end

local function codeChar(S, b)
  for _, sw in ipairs(S.swaps) do if b == sw.raw then return sw.coded end end
  return bit.band(b, 0x7F)
end

local function uncodeChar(S, b)
  b = bit.band(b, 0x7F)
  for _, sw in ipairs(S.swaps) do if b == sw.coded then return sw.raw end end
  return bit.bor(b, 0x80)
end

function M.decodeSaveMon(L, cw, G, rec)
  local S = L.savemon
  local sum = checksumOf(S, rec)
  for i = 1, S.nameBytes do
    local want = (i <= 16) and bit.band(bit.rshift(sum, 16 - i), 1) or 0
    if bit.rshift(rec[S.fullBytes + i], 7) ~= want then return nil, "checksum" end
  end
  local function at(off) return rec[off + 1] or 0 end
  local extra = { at(S.Extra), at(S.Extra + 1), at(S.Extra + 2) }
  local mon = decodeCore(L, cw, at, S, extra)
  if not mon then return nil, "empty" end
  local ups = at(S.PPUps)
  for i, mv in ipairs(mon.moves) do
    mv.ppUps = bit.band(bit.rshift(ups, (i - 1) * 2), 3)
    mv.pp = maxPP(cw, mv.id, mv.ppUps)
  end
  local nick, ot = {}, {}
  for i = 0, S.nickChars - 1 do nick[#nick + 1] = uncodeChar(S, at(S.Nickname + i)) end
  for i = 0, S.otChars - 1 do ot[#ot + 1] = uncodeChar(S, at(S.OT + i)) end
  mon.ot = decodeName(G, ot, S.terminator)
  local name = decodeName(G, nick, S.terminator)
  if mon.isEgg or name ~= speciesName(cw, mon.species) then mon.nickname = name end
  return mon
end

function M.encodeSaveMon(L, cw, G, mon, playerName, data)
  local S = L.savemon
  local rec = {}
  for i = 1, S.size do rec[i] = 0 end
  local function put(off, v) rec[off + 1] = bit.band(math.floor(tonumber(v) or 0), 0xFF) end
  encodeCore(L, cw, put, S, mon, data)
  local ups = 0
  for i = 1, 4 do
    local mv = mon.moves and mon.moves[i]
    if mv then ups = bit.bor(ups, bit.lshift(math.min(3, tonumber(mv.ppUps) or 0), (i - 1) * 2)) end
  end
  put(S.PPUps, ups)
  local e = extraOf(mon)
  put(S.Extra, e[1]) put(S.Extra + 1, e[2]) put(S.Extra + 2, e[3])
  local nick = encodeChars(G, mon.nickname or (mon.isEgg and "EGG") or speciesName(cw, mon.species), S.nickChars)
  local ot = encodeChars(G, mon.ot or playerName, S.otChars)
  for i = 0, S.nickChars - 1 do put(S.Nickname + i, codeChar(S, nick[i + 1] or S.terminator)) end
  for i = 0, S.otChars - 1 do put(S.OT + i, codeChar(S, ot[i + 1] or S.terminator)) end
  local sum = checksumOf(S, rec)
  for i = 1, math.min(16, S.nameBytes) do
    if bit.band(bit.rshift(sum, 16 - i), 1) == 1 then
      rec[S.fullBytes + i] = bit.bor(rec[S.fullBytes + i], 0x80)
    end
  end
  return rec
end

-- ---------------------------------------------------------------- storage

-- OpenPokeDB: database d (1/2), entry e (1-based) -> file offset
local function dbOffset(L, d, e)
  local D = L.db
  local rows = D.rows[d]
  if not rows or e < 1 or e > D.entries then return nil end
  local a = (e - 1) % 256
  local r = 1
  local c1 = a < D.t1
  a = (a - D.t1) % 256
  if not c1 then r = r + 1 end
  local c2 = a < D.t2
  if c2 then r = r + 1 end
  local row = rows[r]
  local addr = row.pointer + (e - 1) * D.size
  if addr < 0xA000 or addr + D.size > 0xC000 then return nil end
  return row.bank * 0x2000 + (addr - 0xA000)
end
M.dbOffset = dbOffset

local function boxTable(L, bytes)
  local B = L.boxes
  -- LoadStorageSystem copies the BACKUP table over the live one on every
  -- load -- unless the last save stopped mid-write (WasMidSaveAborted), when
  -- WriteBackupSave copies the live one over the backup first
  if L.writing and u8(bytes, L.writing) == 1 then return B.at end
  return B.backup
end

-- ---------------------------------------------------------------- decode

local function badges(G2)
  local b = G2.BADGE_BITS
  return b and b.johto, b and b.kanto
end

function M.decode(bytes, data, G2)
  local L = layoutOf(data)
  assert(L, "no Polished Crystal save layout in this import -- re-import the ROM")
  local W, S = L.wram, L.savemon
  local off = mapper(L)
  local cw = walks(data, G2)
  cw.moveDefs = data.moves or {}
  local G = glyphTables(L)
  local term = S.terminator
  local warnings = {}
  local function warn(msg) warnings[#warnings + 1] = msg end

  -- which copy the cartridge would load: the primary unless its checksum
  -- fails and the backup's holds (TryLoadSaveFile)
  local C = L.checksum
  local function okPrimary(b)
    return sum16(function(i) return u8(b, i) end, C.start, C.length) == u16le(b, C.at)
  end
  if not okPrimary(bytes) then
    local K = L.backup
    if K and sum16(function(i) return u8(bytes, i) end, K.checksum.start, K.checksum.length)
             == u16le(bytes, K.checksum.at) then
      warn("primary save copy is corrupt; read the backup copy the cartridge would load")
      local s, e = C.start, C.start + C.length
      bytes = bytes:sub(1, s) .. bytes:sub(K.checksum.start + 1, K.checksum.start + C.length) .. bytes:sub(e + 1)
    else
      warn("main data checksum mismatch")
    end
  end
  for _, cv in ipairs(L.checkValues or {}) do
    local v = u8(bytes, cv.at)
    -- CheckPrimarySaveFile also takes Crystal's $63 at the first check byte
    if v ~= cv.value and not (cv.value == 0x61 and v == 0x63) then
      warn("save check values are not Polished Crystal's (this may not be its save)")
      break
    end
  end
  if L.version and (u8(bytes, L.version.at) ~= L.version.bytes[1] or u8(bytes, L.version.at + 1) ~= L.version.bytes[2]) then
    warn(("save version %d.%d is not this ROM's %d.%d"):format(u8(bytes, L.version.at), u8(bytes, L.version.at + 1),
      L.version.bytes[1], L.version.bytes[2]))
  end

  local function name(addr, len) return decodeName(G, readList(bytes, off(addr), len), term) end
  local playerName = name(W.playerName, W.otNameLen)
  local save = {
    meta = { format = "gen2_import" },
    player = {
      name = playerName,
      rival = name(W.rivalName, W.otNameLen),
      id = u16be(bytes, off(W.playerId)),
      gender = (u8(bytes, off(W.gender)) % 2 == 1) and "girl" or "boy",
    },
    money = u24be(bytes, off(W.money)),
    coins = u16be(bytes, off(W.coins)),
    inventory = {}, pcItems = {},
    pokedex = { seen = {}, owned = {} },
    flags = {}, party = {}, boxes = {}, boxNames = {},
    currentBox = 1,
  }

  -- bag: the four ItemAttributes pockets, the key item list, the TM shelf
  local bagOrder = {}
  for _, P in ipairs(L.pockets) do
    local base = off(P.count)
    local n = math.min(u8(bytes, base), P.cap)
    for i = 0, n - 1 do
      local idx, qty = u8(bytes, base + 1 + i * 2), u8(bytes, base + 2 + i * 2)
      if idx == 0 or idx == 0xFF then break end
      local id = cw.itemsByIndex[idx]
      if id and qty > 0 then
        save.inventory[id] = (save.inventory[id] or 0) + qty
        bagOrder[#bagOrder + 1] = id
      end
    end
  end
  local kBase, kCap = off(W.keyItems), W.keyItemsEnd - W.keyItems - 1
  for i = 0, kCap - 1 do
    local k = u8(bytes, kBase + i)
    if k == 0 then break end
    local id = cw.keyItemsByIndex[k]
    if id then save.inventory[id] = 1; bagOrder[#bagOrder + 1] = id end
  end
  for n = 1, L.machines do
    if bitGet(bytes, off(W.tmsHms), n - 1) then
      local id = cw.machinesByNumber[n]
      if id then save.inventory[id] = 1; bagOrder[#bagOrder + 1] = id end
    end
  end
  save.bagOrder = bagOrder
  local pcOrder = {}
  do
    local base = off(W.numPCItems)
    local cap = math.floor((W.pcItemsEnd - W.pcItems - 1) / 2)
    for i = 0, math.min(u8(bytes, base), cap) - 1 do
      local idx, qty = u8(bytes, base + 1 + i * 2), u8(bytes, base + 2 + i * 2)
      if idx == 0 or idx == 0xFF then break end
      local id = cw.itemsByIndex[idx]
      if id and qty > 0 then save.pcItems[id] = (save.pcItems[id] or 0) + qty; pcOrder[#pcOrder + 1] = id end
    end
  end
  save.pcOrder = pcOrder
  save.g2Apricorns = readList(bytes, off(W.apricorns), 7)
  save.g2Registered = readList(bytes, off(W.registeredItems), 4)
  save.g2RegisteredMigrated = true
  for _, k in ipairs(save.g2Registered) do
    if k ~= 0 then save.registeredItem = cw.keyItemsByIndex[k] break end
  end

  -- badges, event flags, scenes, engine flags, Fly points
  local johto, kanto = badges(G2)
  if johto then
    local jb, kb = u8(bytes, off(W.johtoBadges)), u8(bytes, off(W.kantoBadges))
    for i = 0, 7 do
      if bit.band(jb, bit.lshift(1, i)) ~= 0 then save.flags[johto[i]] = true end
      if bit.band(kb, bit.lshift(1, i)) ~= 0 then save.flags[kanto[i]] = true end
    end
  end
  local nEvents = (W.curBox - W.eventFlags) * 8
  for n = 0, nEvents - 1 do
    if bitGet(bytes, off(W.eventFlags), n) then save.flags[G2.eventFlagName(n)] = true end
  end
  -- the cartridge's own event state: not to be seeded again (Gen2Daily)
  save.g2InitialObjectFlagsSeeded = true
  local field = data.field or {}
  if type(field.mapSceneVars) == "table" then
    save.g2Scenes = {}
    for mapId, address in pairs(field.mapSceneVars) do
      local o = type(address) == "number" and off(address)
      if o then save.g2Scenes[mapId] = u8(bytes, o) end
    end
  end
  for _, row in ipairs(type(field.engineFlags) == "table" and field.engineFlags or {}) do
    local o = off(row.address)
    local b = tonumber(row.bit)
    if o and b and bit.band(u8(bytes, o), bit.lshift(1, b)) ~= 0 then save.flags[G2.engineFlagName(row.row)] = true end
  end
  if type(field.spawnFlags) == "table" then
    save.visited = {}
    for _, entry in ipairs(field.spawnFlags) do
      if entry.map and bitGet(bytes, off(W.visitedSpawns), entry.bit) then save.visited[entry.map] = true end
    end
  end

  -- pokedex: bit index - 1 per species, then the form rows past NUM_SPECIES
  for index, species in pairs(cw.speciesByIndex) do
    if bitGet(bytes, off(W.pokedexCaught), index - 1) then save.pokedex.owned[species] = true end
    if bitGet(bytes, off(W.pokedexSeen), index - 1) then save.pokedex.seen[species] = true end
  end
  for _, row in ipairs(L.dexForms or {}) do
    local species = cw.speciesByIndex[row.species]
    if species then
      if bitGet(bytes, off(W.pokedexCaught), row.bit) then save.pokedex.owned[species] = true end
      if bitGet(bytes, off(W.pokedexSeen), row.bit) then save.pokedex.seen[species] = true end
    end
  end

  -- party
  local P = L.party
  local count = math.min(u8(bytes, off(W.partyCount)), 6)
  for i = 0, count - 1 do
    local base = off(W.partyMons) + i * W.partyStride
    local function at(o) return u8(bytes, base + o) end
    local otAt = off(W.partyMonOTs) + i * W.nameLen
    local extra = readList(bytes, otAt + W.otNameLen, 3)
    local mon = decodeCore(L, cw, at, P, extra)
    if mon then
      decodePP(mon, at, P)
      mon.status = decodeStatus(at(P.Status))
      mon.hp = at(P.HP) * 256 + at(P.HP + 1)
      local st = P.Stats
      mon.stats = {
        hp = at(P.MaxHP) * 256 + at(P.MaxHP + 1),
        attack = at(st) * 256 + at(st + 1), defense = at(st + 2) * 256 + at(st + 3),
        speed = at(st + 4) * 256 + at(st + 5), spatk = at(st + 6) * 256 + at(st + 7),
        spdef = at(st + 8) * 256 + at(st + 9),
      }
      mon.stats.special = mon.stats.spatk
      mon.ot = decodeName(G, readList(bytes, otAt, W.otNameLen), term)
      local nick = decodeName(G, readList(bytes, off(W.partyMonNicks) + i * W.nameLen, W.nameLen), term)
      if mon.isEgg or nick ~= speciesName(cw, mon.species) then mon.nickname = nick end
      save.party[#save.party + 1] = mon
    end
  end

  -- boxes: twenty tables of database entries
  local B = L.boxes
  local tbl = boxTable(L, bytes)
  local bad = 0
  for b = 1, B.count do
    local base = tbl + (b - 1) * B.stride
    local mons = {}
    for c = 0, B.slots - 1 do
      local e = u8(bytes, base + c)
      if e ~= 0 then
        local d = bitGet(bytes, base + B.banksAt, c) and 2 or 1
        local at = dbOffset(L, d, e)
        local mon
        if at then mon = M.decodeSaveMon(L, cw, G, readList(bytes, at, S.size)) end
        if mon then mons[#mons + 1] = mon else bad = bad + 1 end
      end
    end
    save.boxes[b] = mons
    local nm = decodeName(G, readList(bytes, base + B.nameAt, B.nameLen), term)
    if nm ~= "" then save.boxNames[b] = nm end
    save.g2BoxThemes = save.g2BoxThemes or {}
    save.g2BoxThemes[b] = u8(bytes, base + B.themeAt)
  end
  if bad > 0 then warn(bad .. " stored Pokemon failed their checksum (BAD EGGs on the cartridge) and were left out") end
  save.currentBox = math.max(1, math.min(B.count, u8(bytes, off(W.curBox)) + 1))

  -- day care: two box_struct pens, no stored egg
  local X = L.box
  local function pen(monAddr, nickAddr, otAddr)
    local base = off(monAddr)
    local function at(o) return u8(bytes, base + o) end
    local extra = readList(bytes, off(otAddr) + W.otNameLen, 3)
    local mon = decodeCore(L, cw, at, X, extra)
    if not mon then return nil end
    decodePP(mon, at, X)
    mon.ot = decodeName(G, readList(bytes, off(otAddr), W.otNameLen), term)
    local nick = decodeName(G, readList(bytes, off(nickAddr), W.nameLen), term)
    if nick ~= speciesName(cw, mon.species) then mon.nickname = nick end
    return mon
  end
  local man, lady = u8(bytes, off(W.dayCareMan)), u8(bytes, off(W.dayCareLady))
  local breed = { steps = u8(bytes, off(W.stepsToEgg)), met = {} }
  if bit.band(man, 1) ~= 0 then
    local mon = pen(W.breedMon1, W.breedMon1Nick, W.breedMon1OT)
    if mon then breed[1] = { mon = mon, steps = 0, depositLevel = mon.level } end
  end
  if bit.band(lady, 1) ~= 0 then
    local mon = pen(W.breedMon2, W.breedMon2Nick, W.breedMon2OT)
    if mon then breed[2] = { mon = mon, steps = 0, depositLevel = mon.level } end
  end
  breed.met[1] = bit.band(man, 0x80) ~= 0 or nil
  breed.met[2] = bit.band(lady, 0x80) ~= 0 or nil
  save.daycare = { breed = breed }
  -- DAYCAREMAN_HAS_EGG_F: the cartridge builds the egg when it is collected;
  -- the port keeps a made one, so make it the way DayCare.step does
  if bit.band(man, 0x40) ~= 0 then
    local okD, DayCare = pcall(require, "src.pokemon.DayCare")
    local okP, Pokemon = pcall(require, "src.pokemon.Pokemon")
    if okD and okP then
      pcall(function()
        local species = DayCare.eggSpecies(data, save)
        if species then
          local egg = Pokemon.new(data, species, 5)
          egg.isEgg, egg.nickname = true, "EGG"
          egg.eggSteps = DayCare.eggSteps(data, egg.species)
          DayCare.inheritMoves(data, save, egg)
          breed.egg = egg
        end
      end)
    end
  end
  local okDay, DayCare = pcall(require, "src.pokemon.DayCare")
  if okDay and type(DayCare) == "table" and DayCare.syncFlags then DayCare.syncFlags(save) end

  -- map + position
  local group, number = u8(bytes, off(W.mapGroup)), u8(bytes, off(W.mapNumber))
  local mapId = cw.mapsByGroupNumber[group * 256 + number]
  if mapId then
    save.player.map = mapId
    save.player.x = u8(bytes, off(W.xCoord))
    save.player.y = u8(bytes, off(W.yCoord))
  else
    warn(("unknown map (group %d, number %d), defaulting spawn"):format(group, number))
  end
  save.playTime = u16be(bytes, off(W.gameTimeHours)) * 3600 + u8(bytes, off(W.gameTimeMins)) * 60
    + u8(bytes, off(W.gameTimeSecs)) + u8(bytes, off(W.gameTimeFrames)) / 60

  pcall(function() require("src.save_convert.Gen2MomSave125").decode(save, data, "polishedcrystal", off(W.money), function(o) return u8(bytes, o) end, L.checksum.start, L.checksum.start + L.checksum.length) end) -- r125: Mom's savings
  save.warnings = warnings
  save.rawImport = bytes
  return save
end

-- ---------------------------------------------------------------- encode

function M.encode(save, data, template, G2)
  local L = layoutOf(data)
  assert(L, "no Polished Crystal save layout in this import -- re-import the ROM")
  local W, S = L.wram, L.savemon
  local off = mapper(L)
  local cw = walks(data, G2)
  cw.moveDefs = data.moves or {}
  local G = glyphTables(L)
  local term = S.terminator
  local SIZE = 32768
  local src = template or save.rawImport
  local fresh = not (src and #src == SIZE)
  local buf = newBuf(src, SIZE)

  if fresh and L.options.default then
    for i, v in ipairs(L.options.default) do buf:set(L.options.at + i - 1, v) end
    buf:set(L.options.at3, L.options.default3 or 0)
  end

  local player = save.player or {}
  local playerName = player.name or save.playerName or "GOLD"
  local function name(addr, len, chars, text) writeName(buf, G, off(addr), len, chars, text, term) end
  name(W.playerName, W.nameLen, W.otNameLen - 1, playerName)
  name(W.rivalName, W.nameLen, W.otNameLen - 1, player.rival or "SILVER")
  buf:set16be(off(W.playerId), player.id or 0)
  -- r124: the ROM's MaxMoney (9,999,999 here; field.gen2RomTables.money123),
  -- 999999 only as the fallback for a cache imported before it
  local maxMoney = tonumber(((data.field or {}).gen2RomTables or {}).money123
    and data.field.gen2RomTables.money123.max) or 999999
  buf:set24be(off(W.money), math.max(0, math.min(math.floor(tonumber(save.money) or 0), maxMoney)))
  buf:set16be(off(W.coins), math.min(math.floor(tonumber(save.coins) or 0), 9999))
  do
    local g = off(W.gender)
    local cur = buf:get(g)
    buf:set(g, player.gender == "girl" and bit.bor(cur, 1) or bit.band(cur, 0xFE))
  end

  local flags = save.flags or {}
  local johto, kanto = badges(G2)
  if johto then
    local jb, kb = 0, 0
    for i = 0, 7 do
      if flags[johto[i]] then jb = bit.bor(jb, bit.lshift(1, i)) end
      if flags[kanto[i]] then kb = bit.bor(kb, bit.lshift(1, i)) end
    end
    buf:set(off(W.johtoBadges), jb)
    buf:set(off(W.kantoBadges), kb)
  end
  local nEvents = (W.curBox - W.eventFlags) * 8
  for n = 0, nEvents - 1 do buf:bitSet(off(W.eventFlags), n, flags[G2.eventFlagName(n)] and true or false) end
  local field = data.field or {}
  if type(field.mapSceneVars) == "table" then
    for mapId, address in pairs(field.mapSceneVars) do
      local o = type(address) == "number" and off(address)
      local scene = save.g2Scenes and save.g2Scenes[mapId]
      if o and type(scene) == "number" then buf:set(o, scene) end
    end
  end
  for _, row in ipairs(type(field.engineFlags) == "table" and field.engineFlags or {}) do
    local o = off(row.address)
    local b = tonumber(row.bit)
    if o and b then buf:bitSet(o, b, flags[G2.engineFlagName(row.row)] and true or false) end
  end
  if type(field.spawnFlags) == "table" then
    local visited = save.visited or {}
    for _, entry in ipairs(field.spawnFlags) do
      if entry.map then buf:bitSet(off(W.visitedSpawns), entry.bit, visited[entry.map] and true or false) end
    end
  end
  local dex = save.pokedex or {}
  for index, species in pairs(cw.speciesByIndex) do
    buf:bitSet(off(W.pokedexCaught), index - 1, (dex.owned and dex.owned[species]) and true or false)
    buf:bitSet(off(W.pokedexSeen), index - 1, (dex.seen and dex.seen[species]) and true or false)
  end

  -- bag
  local inventory = save.inventory or {}
  local order, seen = {}, {}
  for _, id in ipairs(save.bagOrder or {}) do if inventory[id] and not seen[id] then order[#order + 1] = id; seen[id] = true end end
  local rest = {}
  for id in pairs(inventory) do if not seen[id] then rest[#rest + 1] = id end end
  table.sort(rest, function(a, b) return tostring(a) < tostring(b) end)
  for _, id in ipairs(rest) do order[#order + 1] = id end
  local lists, firstList = {}, nil
  for _, P in ipairs(L.pockets) do lists[P.pocket] = { P = P, n = 0 }; firstList = firstList or lists[P.pocket] end
  local keys, kCap = {}, W.keyItemsEnd - W.keyItems - 1
  for _, P in ipairs(L.pockets) do buf:set(off(P.count), 0) buf:set(off(P.count) + 1, 0xFF) end
  for _, id in ipairs(order) do
    local qty = math.floor(tonumber(inventory[id]) or 0)
    local def = cw.itemDefs[id]
    if qty > 0 and def then
      if def.keyItemIndex then
        if #keys < kCap then keys[#keys + 1] = def.keyItemIndex end
      elseif def.machineNumber then
        -- the shelf below
      else
        local idx = cw.itemsIndex[id]
        local p = idx and num(L.itemPockets, idx)
        local list = (p and lists[p]) or (p == nil and firstList) or nil
        if idx and list and list.n < list.P.cap then
          local base = off(list.P.count)
          buf:set(base + 1 + list.n * 2, idx)
          buf:set(base + 2 + list.n * 2, math.min(qty, 99))
          list.n = list.n + 1
          buf:set(base, list.n)
          buf:set(base + 1 + list.n * 2, 0xFF)
        end
      end
    end
  end
  for i = 0, kCap do buf:set(off(W.keyItems) + i, keys[i + 1] or 0) end
  for n = 1, L.machines do
    local id = cw.machinesByNumber[n]
    buf:bitSet(off(W.tmsHms), n - 1, (id and (tonumber(inventory[id]) or 0) > 0) and true or false)
  end
  do
    local pcItems = save.pcItems or {}
    local pcOrder, pcSeen = {}, {}
    for _, id in ipairs(save.pcOrder or {}) do if pcItems[id] and not pcSeen[id] then pcOrder[#pcOrder + 1] = id; pcSeen[id] = true end end
    local more = {}
    for id in pairs(pcItems) do if not pcSeen[id] then more[#more + 1] = id end end
    table.sort(more, function(a, b) return tostring(a) < tostring(b) end)
    for _, id in ipairs(more) do pcOrder[#pcOrder + 1] = id end
    local base = off(W.numPCItems)
    local cap = math.floor((W.pcItemsEnd - W.pcItems - 1) / 2)
    local n = 0
    for _, id in ipairs(pcOrder) do
      local idx, qty = cw.itemsIndex[id], math.floor(tonumber(pcItems[id]) or 0)
      if idx and qty > 0 and n < cap then
        buf:set(base + 1 + n * 2, idx) buf:set(base + 2 + n * 2, math.min(qty, 99))
        n = n + 1
      end
    end
    buf:set(base, n)
    buf:set(base + 1 + n * 2, 0xFF)
  end
  if type(save.g2Apricorns) == "table" then
    for i = 1, 7 do buf:set(off(W.apricorns) + i - 1, math.min(255, tonumber(save.g2Apricorns[i]) or 0)) end
  end
  if type(save.g2Registered) == "table" then
    for i = 1, 4 do buf:set(off(W.registeredItems) + i - 1, tonumber(save.g2Registered[i]) or 0) end
  end

  -- party
  local P = L.party
  local party = save.party or {}
  local n = math.min(#party, 6)
  buf:set(off(W.partyCount), n)
  for i = 0, n - 1 do
    local mon = party[i + 1]
    local base = off(W.partyMons) + i * W.partyStride
    local function put(o, v) buf:set(base + o, v) end
    for o = 0, W.partyStride - 1 do put(o, 0) end
    encodeCore(L, cw, put, P, mon, data)
    for k = 0, 3 do
      local mv = mon.moves and mon.moves[k + 1]
      put(P.PP + k, mv and bit.bor(bit.lshift(math.min(3, tonumber(mv.ppUps) or 0), 6),
        math.min(63, tonumber(mv.pp) or 0)) or 0)
    end
    put(P.Status, encodeStatus(mon.status))
    local st = mon.stats or {}
    local function w16(o, v) v = math.floor(tonumber(v) or 0) put(o, bit.rshift(v, 8)) put(o + 1, v) end
    w16(P.HP, mon.hp or st.hp or 0)
    w16(P.MaxHP, st.hp or 0)
    w16(P.Stats, st.attack) w16(P.Stats + 2, st.defense) w16(P.Stats + 4, st.speed)
    w16(P.Stats + 6, st.spatk or st.special) w16(P.Stats + 8, st.spdef or st.special)
    local otAt = off(W.partyMonOTs) + i * W.nameLen
    writeName(buf, G, otAt, W.otNameLen, W.otNameLen - 1, mon.ot or playerName, term)
    local e = extraOf(mon)
    for k = 1, 3 do buf:set(otAt + W.otNameLen + k - 1, e[k]) end
    writeName(buf, G, off(W.partyMonNicks) + i * W.nameLen, W.nameLen, W.nameLen - 1,
      mon.nickname or (mon.isEgg and "EGG") or speciesName(cw, mon.species), term)
  end

  -- boxes: the database, filled from the first entry, and both tables
  local B = L.boxes
  local boxes = save.boxes or {}
  local d, e = 1, 0
  local dropped = 0
  for b = 1, B.count do
    local base = B.at + (b - 1) * B.stride
    local mons = boxes[b] or {}
    for c = 0, B.slots - 1 do
      buf:set(base + c, 0)
      buf:bitSet(base + B.banksAt, c, false)
    end
    local slot = 0
    for _, mon in ipairs(mons) do
      if slot >= B.slots then dropped = dropped + 1 break end
      e = e + 1
      if e > L.db.entries then d, e = d + 1, 1 end
      local at = d <= L.db.count and dbOffset(L, d, e)
      if not at then dropped = dropped + 1 else
        local rec = M.encodeSaveMon(L, cw, G, mon, playerName, data)
        for k = 1, S.size do buf:set(at + k - 1, rec[k]) end
        buf:set(base + slot, e)
        buf:bitSet(base + B.banksAt, slot, d == 2)
        slot = slot + 1
      end
    end
    local boxName = save.boxNames and save.boxNames[b]
    if type(boxName) == "string" and boxName ~= "" then
      writeName(buf, G, base + B.nameAt, B.nameLen, B.nameLen - 1, boxName, term)
    elseif fresh then
      writeName(buf, G, base + B.nameAt, B.nameLen, B.nameLen - 1, "Box " .. b, term)
    end
    if save.g2BoxThemes and tonumber(save.g2BoxThemes[b]) then buf:set(base + B.themeAt, tonumber(save.g2BoxThemes[b])) end
  end
  for i = 0, B.count * B.stride - 1 do buf:set(B.backup + i, buf:get(B.at + i)) end
  buf:set(off(W.curBox), math.max(1, math.min(B.count, tonumber(save.currentBox) or 1)) - 1)

  -- day care
  local X = L.box
  local breed = (save.daycare and save.daycare.breed) or {}
  local function pen(monAddr, nickAddr, otAddr, mon)
    local base = off(monAddr)
    local function put(o, v) buf:set(base + o, v) end
    if not mon then put(X.Species, 0) return end
    for o = 0, 31 do put(o, 0) end
    encodeCore(L, cw, put, X, mon, data)
    for k = 0, 3 do
      local mv = mon.moves and mon.moves[k + 1]
      put(X.PP + k, mv and bit.bor(bit.lshift(math.min(3, tonumber(mv.ppUps) or 0), 6),
        math.min(63, tonumber(mv.pp) or 0)) or 0)
    end
    writeName(buf, G, off(otAddr), W.otNameLen, W.otNameLen - 1, mon.ot or playerName, term)
    local e3 = extraOf(mon)
    for k = 1, 3 do buf:set(off(otAddr) + W.otNameLen + k - 1, e3[k]) end
    writeName(buf, G, off(nickAddr), W.nameLen, W.nameLen - 1, mon.nickname or speciesName(cw, mon.species), term)
  end
  local manMon = breed[1] and breed[1].mon or nil
  local ladyMon = breed[2] and breed[2].mon or nil
  pen(W.breedMon1, W.breedMon1Nick, W.breedMon1OT, manMon)
  pen(W.breedMon2, W.breedMon2Nick, W.breedMon2OT, ladyMon)
  local man, lady = buf:get(off(W.dayCareMan)), buf:get(off(W.dayCareLady))
  local function setb(v, mask, on) return on and bit.bor(v, mask) or bit.band(v, bit.bnot(mask)) end
  man = setb(man, 1, manMon ~= nil)
  man = setb(man, 0x40, breed.egg ~= nil)
  man = setb(man, 0x80, (breed.met and breed.met[1]) and true or false)
  lady = setb(lady, 1, ladyMon ~= nil)
  lady = setb(lady, 0x80, (breed.met and breed.met[2]) and true or false)
  buf:set(off(W.dayCareMan), man)
  buf:set(off(W.dayCareLady), lady)
  buf:set(off(W.stepsToEgg), math.min(math.floor(tonumber(breed.steps) or 0), 255))

  -- map + position, play time
  local mapDef = player.map and cw.mapDefs[player.map] or nil
  if mapDef and mapDef.group and mapDef.number then
    buf:set(off(W.mapGroup), mapDef.group)
    buf:set(off(W.mapNumber), mapDef.number)
    buf:set(off(W.xCoord), player.x or 0)
    buf:set(off(W.yCoord), player.y or 0)
  end
  local t = math.max(0, tonumber(save.playTime) or 0)
  buf:set16be(off(W.gameTimeHours), math.min(math.floor(t / 3600), 999))
  buf:set(off(W.gameTimeMins), math.floor(t / 60) % 60)
  buf:set(off(W.gameTimeSecs), math.floor(t) % 60)
  buf:set(off(W.gameTimeFrames), math.floor((t % 1) * 60))

  pcall(function() require("src.save_convert.Gen2MomSave125").encode(save, data, "polishedcrystal", off(W.money), function(o, v) buf:set(o, v) end, function(o) return buf:get(o) end, L.checksum.start, L.checksum.start + L.checksum.length) end) -- r125: Mom's savings
  -- version, save phase, check values, checksum, then the backup copy
  if L.version then
    buf:set(L.version.at, L.version.bytes[1]) buf:set(L.version.at + 1, L.version.bytes[2])
  end
  if L.writing then buf:set(L.writing, 0) end
  for _, cv in ipairs(L.checkValues) do buf:set(cv.at, cv.value) end
  local C = L.checksum
  local sum = sum16(function(i) return buf:get(i) end, C.start, C.length)
  buf:set16le(C.at, sum)
  local K = L.backup
  if K then
    for i = 0, L.options.size - 1 do buf:set(K.options.at + i, buf:get(L.options.at + i)) end
    buf:set(K.options.at3, buf:get(L.options.at3))
    for i = 0, C.length - 1 do buf:set(K.checksum.start + i, buf:get(C.start + i)) end
    buf:set16le(K.checksum.at, sum)
    for _, cv in ipairs(K.checkValues) do buf:set(cv.at, cv.value) end
  end
  if dropped > 0 then save.exportWarnings = { dropped .. " stored Pokemon did not fit the cartridge's PC" } end
  return buf:string()
end

-- r142: the struct reader for party structs the Battle Tower engine builds in
-- the SM83 runner's WRAM (src/script/Gen2PolishedTower142.lua)
M._decodeCore, M._decodePP, M._walks = decodeCore, decodePP, walks

return M
