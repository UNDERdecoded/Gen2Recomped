-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE BATTLES' DATA AT IMPORT (round 4, cacheVersion 5). No love.* here.
--
-- Read from the player's disc (docs/xd/FORMATS.md "Battles (round 4)"):
--   * DECKS (deck_archive's DeckData_<name>.bin, file type 0x34; the _EU twins
--     are skipped): "DECK", then sections { magic, u32 size, u32 count, pad to
--     0x10 } whose rows follow the 0x10-byte header:
--       DTNR 0x38-byte trainers: +0x00 u16 the DSTR offset of its debug name,
--            +0x04 u16 the trainer CLASS, +0x06 u16 the NAME (message id),
--            +0x10 u16 the battle model, +0x14.. u16 message ids (kept),
--            +0x1C 6 x u16 the POKeMON (DPKM rows, 0 = none), +0x28 u16 the AI row
--       DPKM 0x20-byte POKeMON: +0x00 u16 species (the game's index), +0x02 u8
--            level, +0x04..0x13 kept raw (IVs / EVs / item / flags: not read),
--            +0x14 4 x u16 moves
--       DTAI 0x20-byte AI rows (kept raw), DSTR the debug names
--       DDPK (DeckData_DarkPokemon) 0x18-byte Shadow rows: +0x00 u8 flags,
--            +0x01 u8 the catch rate, +0x02 u8 the level, +0x04 u32 the Story
--            deck's DPKM row, +0x08 u16 the heart gauge, +0x0C 4 x u16 moves
--     The battle rows name a deck by number: 1 = Story, 4 = Virtual (the
--     battle sim: battle 14 = Virtual trainer 2, the opening's foe) - the rest
--     (xd29s, FROM DATA: the DECK header's +0x08) 2 Hundred, 3 Imasugu, 5 Bingo,
--     6 Colosseum, 7 Sample (was RECONSTRUCTED as 2 Colosseum, 3 Hundred,
--     5 Imasugu, 6 Bingo).
--   * common_rel's tables by their slots (the prolog's stores, XdFloors):
--       BATTLES   0x804E8984 (count -4): 0x3C-byte rows by battle id (native
--                 42.16's first argument): +0x00 u8 kind, +0x02 u8 style, +0x07 u8
--                 the battle FIELD, +0x0C u32 the name id, +0x10 u32 the music,
--                 +0x20.. the sides: { u16 deck, u16 trainer } x 4 (deck 0 = the
--                 player's own party)
--       FIELDS    0x804E897C: 0x18-byte rows (kept raw: +0x04 the name id,
--                 +0x10 an archive / scene word)
--       SPECIES   0x804EA638: 0x124-byte rows: +0x18 u32 the name id, +0x30 /
--                 +0x31 the types, +0x8E 6 x u16 the base stats (HP, ATK, DEF,
--                 SP.ATK, SP.DEF, SPEED)
--       MOVES     0x804E87F4: 0x38-byte rows: +0 priority, +1 PP, +2 type, +3
--                 target, +4 accuracy, +5 effect chance, +6 contact, +0x19 POWER,
--                 +0x1C u16 the EFFECT, +0x1E u16 the move's number, +0x20 u32 the
--                 name id (Colosseum's columns +2 from +0x17)
--       TYPES     0x804E87CC: 18 rows of 0x30: +0x0C 18 u16 effectiveness codes
--                 (Colosseum's codes: 0x3F x1, 0x41 x2, 0x42 x0.5, 0x43 x0)
--   * the species -> battle model table in start.dol (SPECIES_MODELS): 8-byte
--     rows { u32 the archive id, u32 the file id << 16 | 0x1E << 8 } by species
--     (row 0 empty); right before it the trainers' model rows (TRAINER_MODELS,
--     same shape; row 0 = pkx_rinto_0101, Michael); archive ids are the fsys
--     headers' (each archive seen at import)
--   * each pkx_ archive's .pkx: XD's header (XdFormats.pkxDat) holds the motion
--     rows (0xD0 each, the count at +0x10) at +0x84 (B.motions: XD's part kinds 1 / 2
--     and f32 timings, where Colosseum's rows have kind 0 and u32 half frames)
-- Written: xd_battle4.lua = { decks = { [name] = { trainers, mons, shadow } },
--   deckIds, battles, fields, types, species, moves, pkx = { species = {[sp] =
--   archive}, models = {[archive] = {mot, size}} } }

local B = {}

B.PATH = "data/generated/xd_battle4.lua"
B.SLOT = { battles = 0x804E8984, fields = 0x804E897C, species = 0x804EA638, moves = 0x804E87F4, types = 0x804E87CC, balls = 0x804E88CC, classes = 0x804E8954 } -- xd38m: + balls; xd39o3: + the trainer classes
B.ROW = { battles = 0x3C, fields = 0x18, species = 0x124, moves = 0x38, types = 0x30, trainer = 0x38, mon = 0x20, shadow = 0x18 }
B.DECK_IDS = { [1] = "Story", [2] = "Hundred", [3] = "Imasugu", [4] = "Virtual", [5] = "Bingo", [6] = "Colosseum", [7] = "Sample" } -- xd29s: FROM DATA, each DeckData file's header +0x08 u32 (Story 1, Hundred 2, Imasugu 3, Virtual 4, Bingo 5, Colosseum 6, Sample 7; DarkPokemon 0); the battle rows agree (deck 2's trainers 1..100 = Hundred's 100, deck 6's 1..68 = Colosseum's 68)
B.SPECIES_MODELS = 0x8040D0A8 -- row 0 empty, row k = species k
B.TRAINER_MODELS, B.TRAINER_MODEL_ROWS = 0x8040CE90, 67 -- the trainers' battle models (row 0 = the player's), right before the species rows
B.PKX_MOTIONS, B.PKX_MOTION_COUNT = 0x84, 0x10
B.EFFECT = { [0x3F] = 1, [0x41] = 2, [0x42] = 0.5, [0x43] = 0 }

local byte = string.byte
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function u32(s, o)
  local a, b, c, d = byte(s, o + 1, o + 4)
  if not d then return nil end
  return ((a * 256 + b) * 256 + c) * 256 + d
end
local function hex(s, o, n) return (s:sub(o + 1, o + n):gsub(".", function(c) return ("%02x"):format(byte(c)) end)) end

-- ---- decks ----------------------------------------------------------------------------------
function B.sections(s)
  if type(s) ~= "string" or s:sub(1, 4) ~= "DECK" then return nil end
  local out, o = {}, 0x10
  while o + 0x10 <= #s do
    local magic = s:sub(o + 1, o + 4)
    if not magic:match("^%u%u%u%u$") then break end
    local size, count = u32(s, o + 4), u32(s, o + 8)
    if not size or size < 0x10 or o + size > #s then break end
    out[magic] = { at = o + 0x10, size = size - 0x10, count = count }
    o = o + size
  end
  return out
end

function B.deck(s)
  local sec = B.sections(s)
  if not sec then return nil end
  local d = { trainers = {}, mons = {}, shadow = {} }
  local str = sec.DSTR
  local function name(off)
    if not str or not off then return nil end
    local a = str.at + off
    local e = s:find("%z", a + 1)
    return e and s:sub(a + 1, e - 1) or nil
  end
  local t = sec.DTNR
  if t then
    for i = 0, t.count - 1 do
      local o = t.at + i * B.ROW.trainer
      if o + B.ROW.trainer > #s then break end
      local mons = {}
      for k = 0, 5 do local p = u16(s, o + 0x1C + k * 2); if p and p > 0 then mons[#mons + 1] = p end end
      d.trainers[i] = { dbg = name(u16(s, o)), class = u16(s, o + 4), name = u16(s, o + 6), model = u16(s, o + 0x10),
        texts = { u16(s, o + 0x14), u16(s, o + 0x16), u16(s, o + 0x18), u16(s, o + 0x1A) }, mons = mons, ai = u16(s, o + 0x28),
        intro = u16(s, o + 0x12) } -- xd18: +0x12 the trainer's INTRO battle event (0x801FFDE0 -> 0x8028BED0; 0 = event 0x5F wzx_intro_zako)
    end
  end
  local p = sec.DPKM
  if p then
    for i = 0, p.count - 1 do
      local o = p.at + i * B.ROW.mon
      if o + B.ROW.mon > #s then break end
      local sp = u16(s, o)
      if sp and sp > 0 then
        d.mons[i] = { sp = sp, lv = byte(s, o + 3), moves = { u16(s, o + 0x14), u16(s, o + 0x16), u16(s, o + 0x18), u16(s, o + 0x1A) },
          raw = hex(s, o + 4, 0x10) }
      end
    end
  end
  local dk = sec.DDPK
  if dk then
    for i = 0, dk.count - 1 do
      local o = dk.at + i * B.ROW.shadow
      if o + B.ROW.shadow > #s then break end
      d.shadow[i] = { flags = byte(s, o + 1), catch = byte(s, o + 2), lv = byte(s, o + 3), mon = u32(s, o + 4),
        gauge = u16(s, o + 8), moves = { u16(s, o + 0x0C), u16(s, o + 0x0E), u16(s, o + 0x10), u16(s, o + 0x12) } }
      d.shadow[i].rev = byte(s, o + 0x15) -- xd7: +0x14 u8, the Reverse Mode chance column (0x8013EAD4 reads it through the Shadow record's +0x40; RECONSTRUCTED link)
      d.shadow[i].used = byte(s, o + 4) -- xdcache35 (cache 35, xdpost2): +0x03 u8, bit 7 = the row is in use (0x8014BFA8 counts these for 43.64; XdPost2.shadowTotal)
      d.shadow[i].miss = byte(s, o + 0x16) -- xdcache35 (cache 35, xdpost2): +0x15 u8, not 0 = marks a miss even when the player did not win (0x80209998 / 0x801F2434; XdPost2.marksMiss)
    end
  end
  return d
end

-- ---- per archive at import -----------------------------------------------------------------------
function B.collect(imp, fs, archive)
  imp.archiveNames4 = imp.archiveNames4 or {}
  if fs.archiveId then imp.archiveNames4[fs.archiveId] = archive end
  if archive == "deck_archive" or archive == "common" then
    for _, e in ipairs(fs.entries) do
      local nm = tostring(e.name or "")
      local deckName = nm:match("^DeckData_(%a+)%.bin$")
      if e.fileType == 0x34 and deckName then
        local ok, s = pcall(fs.read, fs, e)
        local d = ok and B.deck(s)
        if d then imp.decks4 = imp.decks4 or {}; imp.decks4[deckName] = d end
      end
    end
  end
  if archive:match("^pkx_") then
    for _, e in ipairs(fs.entries) do
      if e.fileType == 0x1E then
        local ok, s = pcall(fs.read, fs, e)
        if ok and type(s) == "string" and #s > 0xE60 then
          local count = u32(s, B.PKX_MOTION_COUNT) or 0
          local mot = B.motions(s, B.PKX_MOTIONS, math.min(count, 32))
          imp.pkx4 = imp.pkx4 or {}
          imp.pkx4[archive] = { mot = mot, id = fs.archiveId, size = (require("src.xd.XdFormats").pkxHead(s) or {}).size or 0 } -- xd34: the size class (header +0x14; 0x801D843C keeps it at the handler's +0x50), was 0
        end
        break
      end
    end
  end
end

-- XD's .pkx motion rows (0xD0, from +0x84): +0x04 u32 the part count, +0x10.. f32
-- timings (seconds: the battle's marks), +0x8C + 8p { u32 kind, u32 the DAT animation }
-- where kind 1 = a played animation, 2 = the idle loop (Colosseum's rows: kind 0, u32
-- half-frame timings). -> { [row] = { a = { anim, ... }, t = { half frames, ... } } }
function B.motions(s, o, count)
  local mot = {}
  local function f32(at)
    local v = u32(s, at)
    if not v or v == 0 then return 0 end
    local sign = v >= 0x80000000 and -1 or 1
    local e, m = math.floor(v / 0x800000) % 256, v % 0x800000
    if e == 0 or e == 255 then return 0 end
    return sign * (1 + m / 0x800000) * 2 ^ (e - 127)
  end
  for k = 0, count - 1 do
    local b = o + k * 0xD0
    if b + 0xD0 > #s then break end
    local parts = u32(s, b + 4) or 0
    local a, t = {}, {}
    for p = 0, math.min(parts, 8) - 1 do
      local kind, anim = u32(s, b + 0x8C + 8 * p), u32(s, b + 0x90 + 8 * p)
      if (kind == 1 or kind == 2) and anim and anim < 64 then a[#a + 1] = anim end
    end
    for j = 0, 15 do
      local v = f32(b + 0x10 + 4 * j)
      if v > 0 and v < 60 then t[#t + 1] = math.floor(v * 120 + 0.5) end
    end
    if #a > 0 then mot[k] = { a = a, t = t } end
  end
  return mot
end

-- ---- the tables -------------------------------------------------------------------------------------
local function slotTable(m, tabs, slot, row, s)
  local Rel = require("src.colosseum.RelModule")
  local off, n = Rel.table(m, tabs, slot)
  if not off or not n or n <= 0 or n > 8192 or off + n * row > #s then return nil end
  return off, n
end

function B.tables(commonRel)
  local Rel = require("src.colosseum.RelModule")
  local m = type(commonRel) == "string" and Rel.parse(commonRel)
  if not m then return {} end
  local tabs = Rel.prologTables(m)
  local s = commonRel
  local out = { battles = {}, fields = {}, species = {}, moves = {}, types = {} }
  local off, n = slotTable(m, tabs, B.SLOT.battles, B.ROW.battles, s)
  if off then
    for i = 0, n - 1 do
      local o = off + i * B.ROW.battles
      local sides = {}
      for k = 0, 3 do
        local deck, tr = u16(s, o + 0x20 + k * 4), u16(s, o + 0x22 + k * 4)
        if deck and tr and (deck > 0 or tr > 0) then sides[#sides + 1] = { deck = deck, trainer = tr } end
      end
      out.battles[i] = { kind = byte(s, o + 1), style = byte(s, o + 3), field = byte(s, o + 8), name = u32(s, o + 0x0C),
        music = u32(s, o + 0x10), sides = sides }
      out.battles[i].trans = u32(s, o + 0x14) -- xdcache34: +0x14 the transition row (0x801F16D0 lwz 0x14) into doc.trans (Trans7.rowForXd)
    end
  end
  off, n = slotTable(m, tabs, B.SLOT.fields, B.ROW.fields, s)
  if off then
    for i = 0, n - 1 do
      local o = off + i * B.ROW.fields
      out.fields[i] = { name = u32(s, o + 4), w10 = u32(s, o + 0x10), w14 = u32(s, o + 0x14), w0 = u32(s, o) }
    end
  end
  off, n = slotTable(m, tabs, B.SLOT.species, B.ROW.species, s)
  if off then
    for i = 0, n - 1 do
      local o = off + i * B.ROW.species
      local b = {}
      for k = 0, 5 do b[k + 1] = u16(s, o + 0x8E + k * 2) end
      out.species[i] = { n = u32(s, o + 0x18), t = { byte(s, o + 0x31), byte(s, o + 0x32) }, b = b, g = byte(s, o + 1), r = byte(s, o + 3), a = { byte(s, o + 0x33), byte(s, o + 0x34) } } -- xd12: + the growth group (+0x00), the gender ratio (+0x02), the two abilities (+0x32 / +0x33)
      -- xdcut15 (NEXT CACHE candidate, off until the coordinator's re-import round: XDCUT15TUTOR=1): the MOVE TUTOR
      -- compatibility bytes +0x6E .. +0x79 (FROM CODE 0x80149764: species row + 0x6E + tutor index != 0; the index from
      -- 0x801C5F44) -> tu = "0"/"1" x 12 (XdCut15.compatible reads it)
      if os.getenv("XDCUT15TUTOR") == "1" then
        local tu = {}
        for k = 0, 11 do tu[k + 1] = ((byte(s, o + 0x6E + k) or 0) ~= 0) and "1" or "0" end
        out.species[i].tu = table.concat(tu)
      end
    end
  end
  off, n = slotTable(m, tabs, B.SLOT.moves, B.ROW.moves, s)
  if off then
    for i = 0, n - 1 do
      local o = off + i * B.ROW.moves
      out.moves[i] = { pri = byte(s, o + 1), pp = byte(s, o + 2), type = byte(s, o + 3), target = byte(s, o + 4),
        acc = byte(s, o + 5), chance = byte(s, o + 6), contact = byte(s, o + 7), power = byte(s, o + 0x1A),
        effect = u16(s, o + 0x1C), name = u32(s, o + 0x20), desc = u32(s, o + 0x2C) } -- xd38m: + the description id (+0x2C, 0x8013D4DC field 0x22 -> 0x8013DD78)
      if os.getenv("XDCUT15TUTOR") == "1" then out.moves[i].hm = byte(s, o + 0x12) end -- xdcut15 (NEXT CACHE candidate): the HM byte (0x8013E514, native 0.152)
      if out.moves[i].pri and out.moves[i].pri >= 128 then out.moves[i].pri = out.moves[i].pri - 256 end
      out.moves[i].anim = u16(s, o + 0x32) -- xdcache34: the ANIMATION row (XdMoves1.seqRow; Shadow moves 356..373 -> id - 1). FROM DATA: 0-based +0x32 of the 0x38-byte row (the u16 at +0x34 is 0x0100 for POUND; xdmoves1's "+0x34" counted from the row's +0x02 field)
      do local c = byte(s, o + 0x14); if c == 1 or c == 2 then out.moves[i].cat = c end end -- xd40b7: +0x13 a Shadow move's category (0x8013E7F0: 1 physical / 2 special; other moves 0 = by type), Xd40Shadow
    end
  end
  off, n = slotTable(m, tabs, B.SLOT.types, B.ROW.types, s)
  if off then
    for t = 0, math.min(n, 18) - 1 do
      local o = off + t * B.ROW.types
      local eff = {}
      for d = 0, 17 do eff[d] = B.EFFECT[u16(s, o + 0x0C + d * 2) or 0] or 1 end
      out.types[t] = { cat = byte(s, o + 1), name = u32(s, o + 4), eff = eff, tag = u16(s, o + 2), nameId = u32(s, o + 8) } -- xd38m: + the tag picture part (+0x02, 0x80117A90) and the name id (+0x08, 0x80117AF4)
    end
  end
  off, n = slotTable(m, tabs, B.SLOT.balls, 2, s) -- xd38m: the ball item -> picture part table (0x80292298: [r13 - 0x7554], u16 per item)
  if off then
    out.balls = {}
    for i = 0, math.min(n, 64) - 1 do out.balls[i] = u16(s, off + i * 2) end
  end
  off, n = slotTable(m, tabs, B.SLOT.classes, 12, s) -- xd39o3 (cache 29): the trainer class table (XD-MENUS' xd41m row)
  if off then out.classes = B.classRows(s, off, math.min(n, 128)) end
  return out
end

-- xd39o3: the trainer class table (FORMATS "trainer class table": slot 0x804E8954, 0x0C-byte rows, +0x00 u16 the PAY,
-- +0x06 u16 the class name id (7001 + k from class 4); 51 rows, 0 .. 3 empty). Dolphin's RAM: class 0 at 0x80B27804.
-- (pure) rows from the table at off: { [class] = { name, pay } }
function B.classRows(s, off, n)
  local rows = {}
  for c = 0, n - 1 do
    local r = off + c * 12
    rows[c] = { name = u16(s, r + 6), pay = u16(s, r) }
  end
  return rows
end

-- start.dol: the species -> model rows (archive id, file word); stops at the first row out of shape
local function dolRows(dol, addr, rows, names)
  local out = {}
  if type(dol) ~= "string" then return out end
  local secs = {}
  for i = 0, 17 do
    local off, a, size = u32(dol, i * 4), u32(dol, 0x48 + i * 4), u32(dol, 0x90 + i * 4)
    if size and size > 0 then secs[#secs + 1] = { off = off, addr = a, size = size } end
  end
  local o
  for _, sc in ipairs(secs) do if addr >= sc.addr and addr < sc.addr + sc.size then o = sc.off + addr - sc.addr end end
  if not o then return out end
  for k = 0, rows - 1 do
    local id, file = u32(dol, o + k * 8), u32(dol, o + k * 8 + 4)
    if not (id and file) then break end
    if file % 0x10000 ~= 0x1E00 and not (id == 0 and file == 0) then break end
    local name = names and names[id]
    if name then out[k] = name end
  end
  return out
end

-- xdcache34: start.dol tables FROM CODE. The transition table 0x804137C0 (0x801F155C: 12-byte rows, count [r13 - 0x78B8]:
-- +0 u8 copy, +2 u16 sound, +4 f32 time, +8 the setter) and the move effect-class table 0x803FCC88 (0x18-byte rows by move
-- id, +0x10 the class function; rows end where +0x10 is not in a text section).
B.TRANS_TABLE, B.TRANS_COUNT_SDA = 0x804137C0, -0x78B8
B.MOVE_CLASS_TABLE, B.MOVE_CLASS_ROW, B.MOVE_CLASS_MAX = 0x803FCC88, 0x18, 400
local function dolMap(dol)
  local secs, text = {}, {}
  for i = 0, 17 do
    local off, a, size = u32(dol, i * 4), u32(dol, 0x48 + i * 4), u32(dol, 0x90 + i * 4)
    if size and size > 0 then secs[#secs + 1] = { off = off, addr = a, size = size }; if i < 7 then text[#text + 1] = secs[#secs] end end
  end
  local function at(addr, n) for _, sc in ipairs(secs) do if addr >= sc.addr and addr + (n or 4) <= sc.addr + sc.size then return sc.off + addr - sc.addr end end end
  local function isCode(v) for _, sc in ipairs(text) do if v >= sc.addr and v < sc.addr + sc.size then return true end end return false end
  return at, isCode, text
end
local function f32(s, o)
  local v = u32(s, o); if not v then return nil end
  local sign = v >= 0x80000000 and -1 or 1
  local e, m = math.floor(v / 0x800000) % 0x100, v % 0x800000
  if e == 0xFF then return nil end
  if e == 0 then return sign * m * 2 ^ -149 end
  return sign * (1 + m / 0x800000) * 2 ^ (e - 127)
end
function B.dolTables(dol)
  if type(dol) ~= "string" then return nil, nil end
  local at, isCode, text = dolMap(dol)
  local r13
  for _, sc in ipairs(text) do
    for k = 0, sc.size - 8, 4 do
      local w = u32(dol, sc.off + k)
      if w and math.floor(w / 0x10000) == 0x3DA0 then
        local w2 = u32(dol, sc.off + k + 4)
        if w2 and math.floor(w2 / 0x10000) == 0x61AD then r13 = (w % 0x10000) * 0x10000 + w2 % 0x10000; break end
      end
    end
    if r13 then break end
  end
  local trans
  local oc = r13 and at(r13 + B.TRANS_COUNT_SDA)
  local count = oc and u32(dol, oc)
  if count and count > 0 and count < 256 then
    trans = {}
    for i = 0, count - 1 do
      local o = at(B.TRANS_TABLE + i * 12, 12)
      if not o then break end
      local t = f32(dol, o + 4)
      trans[i] = { copy = byte(dol, o + 1), sound = u16(dol, o + 2), time = t and math.floor(t * 1000 + 0.5) / 1000, setter = u32(dol, o + 8) }
    end
  end
  local classes
  for m = 0, B.MOVE_CLASS_MAX - 1 do
    local o = at(B.MOVE_CLASS_TABLE + m * B.MOVE_CLASS_ROW + 0x10)
    local v = o and u32(dol, o)
    if not (v and isCode(v)) then break end
    classes = classes or {}
    classes[m] = v
  end
  return trans, classes
end

function B.speciesModels(dol, names, count) return dolRows(dol, B.SPECIES_MODELS, count or 415, names) end
function B.trainerModels(dol, names) return dolRows(dol, B.TRAINER_MODELS, B.TRAINER_MODEL_ROWS, names) end

-- start.dol: the POKeMON the new game starts with. A record is filled on the stack:
-- li rS, species / sth rS, 0x1E(r1); li rL, level / stb rL, 0x1D(r1); four moves
-- li rM, move / sth rM, 0x24 .. 0x2A(r1) (0x801CECF0 on the USA disc: the shape is
-- searched, the address is not stored). Returns { species, level, moves } or nil.
function B.starter(dol)
  if type(dol) ~= "string" then return nil end
  local secs = {}
  for i = 0, 6 do
    local off, size = u32(dol, i * 4), u32(dol, 0x90 + i * 4)
    if size and size > 0 then secs[#secs + 1] = { off = off, size = size } end
  end
  local function liValue(o, reg, from, to)
    for k = from, to, -4 do
      local w = u32(dol, o + k)
      if w and math.floor(w / 0x4000000) == 14 and math.floor(w / 0x200000) % 32 == reg and math.floor(w / 0x10000) % 32 == 0 then
        return w % 0x10000
      end
    end
  end
  for _, sc in ipairs(secs) do
    for o = sc.off + 64, sc.off + sc.size - 64, 4 do
      local w = u32(dol, o)
      -- sth rS, 0x1E(r1)
      if w and math.floor(w / 0x4000000) == 44 and w % 0x200000 == 0x1001E then
        local rs = math.floor(w / 0x200000) % 32
        local sp = liValue(o, rs, -4, -48)
        if sp and sp >= 1 and sp <= 411 then
          local lv, moves = nil, {}
          for k = -40, 40, 4 do
            local x = u32(dol, o + k) or 0
            local op, r, d = math.floor(x / 0x4000000), math.floor(x / 0x200000) % 32, x % 0x200000
            if op == 38 and d == 0x1001D then lv = liValue(o + k, r, -4, -64) end
            if op == 44 and d >= 0x10024 and d <= 0x1002A and d % 2 == 0 then
              moves[(d - 0x10024) / 2 + 1] = liValue(o + k, r, -4, -64)
            end
          end
          if lv and lv >= 1 and lv <= 100 and moves[1] then
            return { species = sp, level = lv, moves = { moves[1], moves[2], moves[3], moves[4] } }
          end
        end
      end
    end
  end
  return nil
end

function B.build(imp, commonRel, dol)
  local doc = B.tables(commonRel)
  doc.version = 1
  doc.decks = imp.decks4 or {}
  doc.deckIds = B.DECK_IDS
  local nsp = 0
  for k in pairs(doc.species) do if k + 1 > nsp then nsp = k + 1 end end
  doc.pkx = { species = B.speciesModels(dol, imp.archiveNames4, math.max(nsp > 0 and nsp or 415, 0x1A2)), models = imp.pkx4 or {} } -- xd28s: + the form rows 0x19D .. 0x1A1 (0x1A1 = an unpurified Shadow LUGIA, Xd28Dark)
  doc.trainerModels = B.trainerModels(dol, imp.archiveNames4)
  doc.starter = B.starter(dol)
  do local okT, tr, cl = pcall(B.dolTables, dol); if okT then doc.trans, doc.moveClasses = tr, cl end end -- xdcache34: the transition rows + the move effect classes
  -- a battle field's stage: the row's word that is the id of a "_bf" archive (RECONSTRUCTED: which word)
  for _, fr in pairs(doc.fields) do
    for _, v in ipairs({ fr.w10, fr.w14, fr.w0 }) do
      local nm = imp.archiveNames4 and imp.archiveNames4[v]
      if nm and nm:match("_bf$") then fr.archive = nm; break end
    end
  end
  local nb, nd = 0, 0
  for _ in pairs(doc.battles) do nb = nb + 1 end
  for _ in pairs(doc.decks) do nd = nd + 1 end
  if imp.stats then imp.stats.xdBattles, imp.stats.xdDecks = nb, nd end
  return doc
end

return B
