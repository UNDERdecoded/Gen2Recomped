-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- POKEMON COLOSSEUM / XD REAL SAVES <-> A NEUTRAL RECORD (-- gcsave1). No love.* here.
--
-- read(bytes)   a .gci / memory card image / .gcs -> list of the Colosseum and XD
--               saves in it (a card can hold both; pick one) -> parse(choice)
-- parse(file)   one save file's data (0x56000 XD / 0x60000 Colosseum) -> record:
--     { game = "xd" | "colo", region = "E" .., trainer = { name, tid, sid, gender },
--       money, coupons, playSeconds, party = { member.. }, boxes = { { name, mons = { [1..30] } } },
--       items = { [item id] = count }, pockets = { [item id] = pocket }, shadow = { [shadow id] =
--       { species, pid, heart, purified, snagged } } (XD), memo = { [species] = { seen, owned } } }
--     members use the port's keys (species = the game's internal index, as the port
--     keeps it; name, level, exp, hp, max, stats, ivs, evs, moves, pp, ppUps, item,
--     friendship, pid, nature, otId, otSid, otName, ball, metLevel, metLoc, abilityBit,
--     egg, shadow, heart (Colosseum: in the member; XD: from the shadow table)).
-- patch(file, record) -> new save file data: the record written over the base save's
--     newest slot as a new newest slot (the old one stays as the game's backup).
--     XD story flags / values + room: r.flags / r.vals / r.room / r.areaRoom (GcStory; -- gcsave3).
--     r.pcItems / r.mail (gcsave8). Everything the record does not model (
--     ribbons, the bytes of a member the port has no key for) stays as in the base.
--
-- Layouts (public research; PKHeX's SAV3XD / SAV3Colosseum / XK3 / CK3 / StrategyMemo /
-- ShadowInfoEntryXD documentation; all big-endian, offsets in the decrypted slot):
--   XD   sub-block table: offsets at 0x40 (lo u16, hi u16), each + 0xA8. Config = sub0
--        (+0 game, +1 region, +2 original region, +3 language; +0x30 f64 play time),
--        Trainer = sub1 (+0 name UTF-16 x10, +0x2C SID, +0x2E TID, +0x30 party 6 x 0xC4,
--        +0x4C8 pockets, +0x8E0 gender, +0x8E4 money, +0x8E8 coupons), boxes = sub2
--        (8 x (0x14 + 30 x 0xC4), the name first), memo = sub5, shadow table = sub7 (0x48 rows).
--   Colosseum  config 0x08 (+0x20 f32 play time), name 0x78, SID 0xA4, TID 0xA6, party
--        0xA8 6 x 0x138, pockets 0x7F8, gender 0xAF8, money 0xAFC, coupons 0xB00, boxes 0xB90
--        (3 x 0x24A4), memo 0x82B0.

local Card = require("src.save_convert.GcMemCard")
local C = require("src.save_convert.GcSaveCrypto")
local g16, s16, g32, s32 = C.g16, C.s16, C.g32, C.s32
local floor = math.floor

local M = {}

M.GAMES = { GXX = "xd", GC6 = "colo" }
M.REGIONS = { E = "USA", P = "Europe", J = "Japan" }
M.SUPPORTED_REGION = "E" -- the port runs the USA discs (GC6E / GXXE)
-- gcsave7: the OPTIONS screen's RUMBLE byte (config block offset; 0 = on, 1 = off), found in Dolphin by saving the options
-- screen (XD: sub-block 0 +0x29; Colosseum: config 0x08 + 0x29 = plain 0x31). SOUND (stereo / mono) is NOT in the save:
-- both games keep it in the console's SRAM (Dolphin's SRAM.raw), so it never travels with a card.
M.RUMBLE = { xd = 0x29, colo = 0x29 }
-- gcsave8: PC ITEM STORAGE (4-byte rows u16 id, u16 count, packed from the first row) and the P*DA E-MAIL list
-- (u16 ids in arrival order, unused rows 0x00FF as the game fills them, the count after the rows, then the READ bits:
-- docs/colosseum/FORMATS.md rounds 27 / 28, block 10). Colosseum: the PC rows right after the 3 boxes (0x797C, 235
-- rows), the mail block after them (0x7D28, 0x200 ids). XD: the mailbox is sub-block 3 (0x4A bytes: 32 ids, count,
-- 4 bytes of bits ...), the PC rows after the 8 boxes in sub-block 2. Offsets and bit order checked in Dolphin (NOTES).
M.PC_ROWS = { xd = 235, colo = 235 }
M.MAIL_ROWS = { xd = 32, colo = 0x200 }
M.MAIL_EMPTY = 0x00FF
M.MAX_PC_COUNT = 999

-- ---- text: the games' UTF-16BE names <-> UTF-8 ----------------------------------------------------
local function utf8char(c)
  if c < 0x80 then return string.char(c) end
  if c < 0x800 then return string.char(0xC0 + floor(c / 64), 0x80 + c % 64) end
  return string.char(0xE0 + floor(c / 4096), 0x80 + floor(c / 64) % 64, 0x80 + c % 64)
end
function M.readName(t, o, n)
  local out = {}
  for i = 0, n - 1 do
    local c = g16(t, o + 2 * i)
    if c == 0 then break end
    out[#out + 1] = utf8char(c)
  end
  return table.concat(out)
end
local function codepoints(s)
  local cps, i = {}, 1
  while i <= #s do
    local b = s:byte(i)
    if b < 0x80 then cps[#cps + 1] = b; i = i + 1
    elseif b < 0xE0 then cps[#cps + 1] = (b % 32) * 64 + (s:byte(i + 1) or 0) % 64; i = i + 2
    elseif b < 0xF0 then cps[#cps + 1] = (b % 16) * 4096 + ((s:byte(i + 1) or 0) % 64) * 64 + (s:byte(i + 2) or 0) % 64; i = i + 3
    else cps[#cps + 1] = 0x3F; i = i + 4 end
  end
  return cps
end
M.SHADOW_FROM, M.SHADOW_FROM_LEN = 0x28, 10 -- gcsave9: XD Shadow record +0x28 "Snagged from" (10 characters + terminator)
-- gcsave10: XD Shadow record +0x16 u16 = the ROOM id where the POKeMON was spotted; the Shadow Monitor's "Spotted:" shows
-- that room's place name (Dolphin probe: 0x8D M5_labo_2F -> POKeMON HQ LAB, 0x77 M2_out -> PYRITE TOWN, 0x84 M3_out ->
-- AGATE VILLAGE, 0x99 M6_out -> GATEON PORT; 0 -> PHENAC CITY, the list's first name). A real snag of battle 224 wrote 0x8D.
M.SHADOW_SPOT = 0x16 -- gcsave10
-- gcsave11: the record's STATE below 3 (start.dol): 1 = SPOTTED (0x8014C2B8, state 0 -> 1 only: +0x13 = the player's spot
-- counter (trainer +0x938, then +1), +0x16 = the room, byte 1 bit 0x20 = "new" (yellow in the monitor list, cleared when the
-- entry is opened, 0x80051014)), 2 = MET IN BATTLE but not snagged (0x80209A24, state < 2 -> 2; +0x20 = trainer +0x948
-- while state < 3). The monitor lists states >= 1; its detail (0x8005054C) reads "Spotted: <place>" + msg 15205 for
-- states 1-2, 15203 for >= 3. The port: snags[id] with seen (battled / missed) = 2, a row without seen = 1. Dolphin
-- (kit gc/saves11 s11): exported states 2 / 1 listed as VULPIX / SPHEAL, "Spotted: PYRITE TOWN / AGATE VILLAGE".
M.SHADOW_SPOTTED, M.SHADOW_SEQ = 0x20, 0x13 -- gcsave11: byte 1 bit / +0x13 spot counter (info; not written)
-- n characters max, the rest of the 2*(n+1)-byte field zeroed
function M.writeName(t, o, n, s)
  local cps = codepoints(tostring(s or ""))
  for i = 0, n do
    local c = (i < n and cps[i + 1]) or 0
    s16(t, o + 2 * i, c)
  end
end

-- ---- floats -------------------------------------------------------------------------------------
local function f64(t, o)
  local hi, lo = g32(t, o), g32(t, o + 4)
  local sign = hi >= 0x80000000 and -1 or 1
  local e = floor(hi / 0x100000) % 0x800
  local mant = (hi % 0x100000) * 4294967296 + lo
  if e == 0 then return sign * mant * 2 ^ -1074 end
  if e == 0x7FF then return 0 end
  return sign * (1 + mant / 2 ^ 52) * 2 ^ (e - 1023)
end
local function setf64(t, o, v)
  v = tonumber(v) or 0
  if v <= 0 or v ~= v then s32(t, o, 0); s32(t, o + 4, 0); return end
  local m, e = math.frexp(v) -- v = m * 2^e, 0.5 <= m < 1
  local exp = e - 1 + 1023
  local mant = (m * 2 - 1) * 2 ^ 52
  local hi = exp * 0x100000 + floor(mant / 4294967296)
  s32(t, o, hi); s32(t, o + 4, mant % 4294967296)
end
local function f32(t, o)
  local w = g32(t, o)
  local sign = w >= 0x80000000 and -1 or 1
  local e = floor(w / 0x800000) % 0x100
  local mant = w % 0x800000
  if e == 0 then return sign * mant * 2 ^ -149 end
  if e == 0xFF then return 0 end
  return sign * (1 + mant / 2 ^ 23) * 2 ^ (e - 127)
end
local function setf32(t, o, v)
  v = tonumber(v) or 0
  if v <= 0 or v ~= v then s32(t, o, 0); return end
  local m, e = math.frexp(v)
  local exp = e - 1 + 127
  local mant = floor((m * 2 - 1) * 2 ^ 23 + 0.5)
  if mant >= 0x800000 then mant = 0; exp = exp + 1 end
  s32(t, o, exp * 0x800000 + mant)
end
M.f64, M.setf64, M.f32, M.setf32 = f64, setf64, f32, setf32

-- ---- member formats -------------------------------------------------------------------------------
M.XK3 = { size = 0xC4, species = 0x00, item = 0x02, hp = 0x04, friendship = 0x06, metLoc = 0x08,
  metLevel = 0x0E, ball = 0x0F, otGender = 0x10, level = 0x11, flags = 0x1D, exp = 0x20, sid = 0x24,
  tid = 0x26, pid = 0x28, otName = 0x38, nickDisp = 0x4E, nick = 0x64, moves = 0x80, stats = 0x90,
  evs = 0x9C, ivs = 0xA8, ivSize = 1, shadow = 0xBA, origin = 0x34 }
M.CK3 = { size = 0x138, species = 0x00, pid = 0x04, metLoc = 0x0C, metLevel = 0x0E, ball = 0x0F,
  otGender = 0x10, sid = 0x14, tid = 0x16, otName = 0x18, nickDisp = 0x2E, nick = 0x44, exp = 0x5C,
  level = 0x60, moves = 0x78, item = 0x88, hp = 0x8A, stats = 0x8C, evs = 0x98, ivs = 0xA4, ivSize = 2,
  friendship = 0xB0, egg = 0xCB, ability = 0xCC, shadow = 0xD8, heart = 0xDC, origin = 0x08 }

local function i32(v) if v >= 2147483648 then return v - 4294967296 end return v end

function M.readMember(t, o, F)
  local sp = g16(t, o + F.species)
  if sp == 0 then return nil end
  local m = { species = sp }
  m.pid = g32(t, o + F.pid)
  m.nature = m.pid % 25
  m.name = M.readName(t, o + F.nick, 10)
  m.otName = M.readName(t, o + F.otName, 10)
  m.otSid, m.otId = g16(t, o + F.sid), g16(t, o + F.tid)
  m.otGender = t[o + F.otGender + 1]
  m.level = t[o + F.level + 1]
  m.exp = g32(t, o + F.exp)
  m.item = g16(t, o + F.item); if m.item == 0 then m.item = nil end
  m.hp = g16(t, o + F.hp)
  m.friendship = g16(t, o + F.friendship) % 256
  m.metLoc, m.metLevel, m.ball = g16(t, o + F.metLoc), t[o + F.metLevel + 1], t[o + F.ball + 1]
  m.moves, m.pp, m.ppUps = {}, {}, {}
  for i = 0, 3 do
    local id = g16(t, o + F.moves + 4 * i)
    if id ~= 0 then m.moves[#m.moves + 1] = id; m.pp[#m.pp + 1] = t[o + F.moves + 4 * i + 3]; m.ppUps[#m.ppUps + 1] = t[o + F.moves + 4 * i + 4] end
  end
  m.stats, m.evs, m.ivs = {}, {}, {}
  for i = 0, 5 do
    m.stats[i + 1] = g16(t, o + F.stats + 2 * i)
    m.evs[i + 1] = math.min(255, g16(t, o + F.evs + 2 * i))
    m.ivs[i + 1] = (F.ivSize == 1 and t[o + F.ivs + i + 1] or g16(t, o + F.ivs + 2 * i)) % 32
  end
  m.max = m.stats[1]
  if F.flags then
    local fl = t[o + F.flags + 1]
    m.abilityBit = floor(fl / 64) % 2
    m.egg = fl >= 128 or nil
  else
    m.abilityBit = t[o + F.ability + 1] % 2
    m.egg = t[o + F.egg + 1] ~= 0 or nil
  end
  local sh = g16(t, o + F.shadow)
  if sh ~= 0 then m.shadow = sh end
  if F.heart then
    local h = i32(g32(t, o + F.heart))
    -- -100 = no gauge: a purified Shadow POKeMON, and every ordinary one
    if m.shadow then if h == -100 then m.purified = true else m.heart = math.max(0, h) end end
  end
  return m
end

-- writes the modelled fields of m over the bytes at o (a new member: the slot cleared first);
-- originDefault = the 4 version / region / region / language bytes for a new member
function M.writeMember(t, o, F, m, fresh, originDefault, statsFn)
  if fresh then for i = 1, F.size do t[o + i] = 0 end end
  if not m then for i = 1, F.size do t[o + i] = 0 end; return end
  s16(t, o + F.species, m.species)
  s32(t, o + F.pid, m.pid or 0)
  M.writeName(t, o + F.nick, 10, m.name)
  M.writeName(t, o + F.nickDisp, 10, m.name)
  if m.otName or fresh then M.writeName(t, o + F.otName, 10, m.otName or "") end
  s16(t, o + F.sid, m.otSid or 0); s16(t, o + F.tid, m.otId or 0)
  if m.otGender then t[o + F.otGender + 1] = m.otGender % 256 end
  t[o + F.level + 1] = math.max(1, math.min(100, floor(m.level or 1)))
  s32(t, o + F.exp, m.exp or 0)
  s16(t, o + F.item, m.item or 0)
  s16(t, o + F.hp, m.hp or m.max or 1)
  if m.friendship then s16(t, o + F.friendship, m.friendship) end
  if m.metLoc then s16(t, o + F.metLoc, m.metLoc) end
  t[o + F.metLevel + 1] = math.max(0, math.min(100, floor(m.metLevel or m.level or 1)))
  t[o + F.ball + 1] = (m.ball or 4) % 256
  for i = 0, 3 do
    local id = m.moves and m.moves[i + 1] or 0
    s16(t, o + F.moves + 4 * i, id)
    if id == 0 then t[o + F.moves + 4 * i + 3], t[o + F.moves + 4 * i + 4] = 0, 0
    else
      if m.pp and m.pp[i + 1] then t[o + F.moves + 4 * i + 3] = m.pp[i + 1] % 256 end
      if m.ppUps and m.ppUps[i + 1] then t[o + F.moves + 4 * i + 4] = m.ppUps[i + 1] % 4 end
    end
  end
  for i = 0, 5 do
    local st = m.stats and m.stats[i + 1]
    if i == 0 then st = m.max or st end
    if st then s16(t, o + F.stats + 2 * i, st) end
    s16(t, o + F.evs + 2 * i, (m.evs and m.evs[i + 1]) or 0)
    local iv = (m.ivs and m.ivs[i + 1]) or 0
    if F.ivSize == 1 then t[o + F.ivs + i + 1] = iv % 32 else s16(t, o + F.ivs + 2 * i, iv % 32) end
  end
  if F.flags then
    local fl = t[o + F.flags + 1]
    fl = fl - (floor(fl / 64) % 2) * 64 + ((m.abilityBit or 0) % 2) * 64
    fl = (fl % 128) + (m.egg and 128 or 0)
    t[o + F.flags + 1] = fl
  else
    t[o + F.ability + 1] = (m.abilityBit or 0) % 2
    t[o + F.egg + 1] = m.egg and 1 or 0
  end
  -- both games keep the shadow id after purification (Colosseum marks it with heart -100,
  -- XD with the shadow table's purified bit)
  s16(t, o + F.shadow, m.shadow or 0)
  local origin = fresh and (m.origin or originDefault)
  if origin and F.origin then for i = 1, 4 do t[o + F.origin + i] = origin[i] or 0 end end
  -- the port keeps no stats for XD members: a stats function from the caller fills them
  if statsFn and (fresh or not (m.stats and m.stats[2])) then
    local st = statsFn(m)
    if type(st) == "table" then for i = 1, 6 do if st[i] then s16(t, o + F.stats + 2 * (i - 1), st[i]) end end end
    if type(st) == "table" and st[1] and (m.hp or 0) > st[1] then s16(t, o + F.hp, st[1]) end -- gcsave4: HP never above the computed max (port 70 / max 68)
  end
  if F.heart then
    if m.shadow and not m.purified then s32(t, o + F.heart, math.max(0, floor(m.heart or 0)))
    else s32(t, o + F.heart, -100 + 4294967296) end
  end
end

-- ---- pockets --------------------------------------------------------------------------------------
M.POCKETS = {
  xd = { { "items", 0x000, 30 }, { "key", 0x078, 43 }, { "balls", 0x124, 16 }, { "tms", 0x164, 64 },
         { "berries", 0x264, 46 }, { "colognes", 0x31C, 3 }, { "discs", 0x328, 60 } },
  colo = { { "items", 0x000, 20 }, { "key", 0x050, 43 }, { "balls", 0x0FC, 16 }, { "tms", 0x13C, 64 },
           { "berries", 0x23C, 46 }, { "colognes", 0x2F4, 3 } },
}
-- a new item's pocket from the Gen 3 / GameCube id ranges (an item already in the base save keeps its pocket)
function M.pocketFor(game, id)
  if id >= 1 and id <= 12 then return "balls" end
  if id >= 289 and id <= 346 then return "tms" end
  if id >= 133 and id <= 175 then return "berries" end
  if id >= 543 and id <= 545 and game == "colo" then return "colognes" end
  if id >= 259 then return "key" end
  return "items"
end

-- ---- layout of one game -------------------------------------------------------------------------------
local function layout(game, t)
  if game == "xd" then
    local off, len = C.xdSubOffsets(t)
    local pcAt = off[2] + 0xA8 + 8 * (30 * 0xC4 + 0x14) -- gcsave8: only when the sub-block table says the rows are there
    local hasPc = len[2] and len[2] >= 8 * (30 * 0xC4 + 0x14) + 4 * M.PC_ROWS.xd
    local hasMail = len[3] and len[3] >= 2 * M.MAIL_ROWS.xd + 2 + M.MAIL_ROWS.xd / 8
    local cfg, tr = off[0] + 0xA8, off[1] + 0xA8
    return { F = M.XK3, cfg = cfg, region = cfg + 2, playtime = cfg + 0x30, f64 = true,
      name = tr, sid = tr + 0x2C, tid = tr + 0x2E, party = tr + 0x30, pouch = tr + 0x4C8,
      gender = tr + 0x8E0, money = tr + 0x8E4, coupons = tr + 0x8E8,
      box = off[2] + 0xA8, boxes = 8, memo = off[5] + 0xA8, shadow = off[7] + 0xA8, shadowSize = 0x48,
      story = off[8] and (off[8] + 0xA8) or nil, -- gcsave3: sub-block 8 = the game-state block (flags / values, GcStory)
      pc = hasPc and pcAt or nil, pcRows = M.PC_ROWS.xd, -- gcsave8: after the 8 boxes
      mail = hasMail and (off[3] + 0xA8) or nil, mailRows = M.MAIL_ROWS.xd, mailBits = M.MAIL_READ_BITS.xd } -- gcsave8: sub-block 3
  end
  return { F = M.CK3, cfg = 0x08, region = 0x0A, playtime = 0x28, f64 = false,
    name = 0x78, name2 = 0x8C, sid = 0xA4, tid = 0xA6, party = 0xA8, pouch = 0x7F8,
    gender = 0xAF8, money = 0xAFC, coupons = 0xB00, box = 0xB90, boxes = 3, memo = 0x82B0,
    story = 0x1BDC4, -- gcsave3: the game-state flag block (GcStory.COLO_BLOCK)
    pc = 0xB90 + 3 * (30 * 0x138 + 0x14), pcRows = M.PC_ROWS.colo, -- gcsave8: 0x797C, after the 3 boxes
    mail = 0x7D28, mailRows = M.MAIL_ROWS.colo, mailBits = M.MAIL_READ_BITS.colo } -- gcsave8: block 10
end
M.layout = layout

-- ---- gcsave8: PC item storage + the e-mail list ------------------------------------------------------
function M.readPc(t, L) -- -> { [id] = count }, { ids in row order }
  local items, order = {}, {}
  for i = 0, L.pcRows - 1 do
    local id, n = g16(t, L.pc + 4 * i), g16(t, L.pc + 4 * i + 2)
    if id ~= 0 and n ~= 0 then
      if not items[id] then order[#order + 1] = id end
      items[id] = (items[id] or 0) + n
    end
  end
  return items, order
end
-- rows packed from the first: the base's order first (the player's), then new ids sorted
function M.writePc(t, L, items, base)
  local _, baseOrder = M.readPc(base or t, L)
  local order, seen = {}, {}
  for _, id in ipairs(baseOrder) do if (items[id] or 0) > 0 then order[#order + 1] = id; seen[id] = true end end
  local new = {}
  for id, n in pairs(items) do if type(id) == "number" and (tonumber(n) or 0) > 0 and not seen[id] then new[#new + 1] = id end end
  table.sort(new)
  for _, id in ipairs(new) do order[#order + 1] = id end
  for i = 0, L.pcRows - 1 do
    local id = order[i + 1]
    s16(t, L.pc + 4 * i, id or 0)
    s16(t, L.pc + 4 * i + 2, id and math.min(M.MAX_PC_COUNT, floor(items[id])) or 0)
  end
  return math.max(0, #order - L.pcRows) -- rows that did not fit
end
-- the READ bit of mail `id` (Dolphin, NOTES CKPT: MAIL_BIT)
M.MAIL_BIT = { by = "id", msb = true } -- gcsave8
-- XD keeps no read state: reading a mail and saving (Dolphin xd8b) left sub-block 3's bytes after the count at 0 and
-- changed nothing else, so XD's record has no read set (noRead) and the bits are never written (they stay 0).
M.MAIL_READ_BITS = { colo = true, xd = false } -- gcsave8
local function mailBit(L, i)
  local byteAt = L.mail + 2 * L.mailRows + 2 + floor(i / 8)
  local b = i % 8
  return byteAt, 2 ^ (M.MAIL_BIT.msb and (7 - b) or b)
end
function M.readMail(t, L) -- -> { list = { ids in arrival order }, read = { [id] = true } }
  local n = math.min(L.mailRows, g16(t, L.mail + 2 * L.mailRows))
  local m = { list = {}, read = {}, noRead = not L.mailBits or nil }
  for i = 0, n - 1 do
    local id = g16(t, L.mail + 2 * i)
    m.list[#m.list + 1] = id
    local k = M.MAIL_BIT.by == "id" and id or i
    if not L.mailBits then k = L.mailRows end -- gcsave8: XD: no read bits
    local at, mask = mailBit(L, k)
    if k < L.mailRows and floor(t[at + 1] / mask) % 2 == 1 then m.read[id] = true end
  end
  return m
end
function M.writeMail(t, L, m)
  local list = {}
  for _, id in ipairs(m.list or {}) do if type(id) == "number" and id >= 0 and id < 0xFFFF and #list < L.mailRows then list[#list + 1] = id end end
  for i = 0, L.mailRows - 1 do s16(t, L.mail + 2 * i, list[i + 1] or M.MAIL_EMPTY) end
  s16(t, L.mail + 2 * L.mailRows, #list)
  if not L.mailBits then return #list end -- gcsave8: XD keeps no read state (the base's zero bytes stay)
  for i = 0, L.mailRows / 8 - 1 do t[L.mail + 2 * L.mailRows + 2 + i + 1] = 0 end
  for i, id in ipairs(list) do
    local k = M.MAIL_BIT.by == "id" and id or (i - 1)
    if (m.read or {})[id] and k < L.mailRows then
      local at, mask = mailBit(L, k)
      t[at + 1] = t[at + 1] + mask
    end
  end
  return #list
end

local REGION_LETTER = { [1] = "J", [2] = "E", [3] = "P" } -- GCRegion: 1 NTSC-J, 2 NTSC-U, 3 PAL

-- ---- reading ------------------------------------------------------------------------------------------
-- the saves in a container: list of { game, gamecode, region, entry, data, label }
function M.read(bytes)
  local files, why = Card.readAny(bytes)
  if not files then return nil, why end
  local out = {}
  for _, f in ipairs(files) do
    local game = M.GAMES[f.entry.gamecode:sub(1, 3)]
    if game then
      out[#out + 1] = { game = game, gamecode = f.entry.gamecode, region = f.entry.gamecode:sub(4, 4),
        entry = f.entry, data = f.data, source = f.source,
        label = (game == "xd" and "POKEMON XD" or "POKEMON COLOSSEUM") .. " (" .. (M.REGIONS[f.entry.gamecode:sub(4, 4)] or f.entry.gamecode) .. ")" }
    end
  end
  if #out == 0 then return nil, "no Pokemon Colosseum or XD save in this file" end
  return out
end

-- a version check for the port: nil when fine, else the message to show
function M.regionProblem(choice, wantGame)
  if wantGame and choice.game ~= wantGame then
    return ("this is a %s save, not %s"):format(choice.game == "xd" and "POKEMON XD" or "POKEMON COLOSSEUM",
      wantGame == "xd" and "POKEMON XD" or "POKEMON COLOSSEUM")
  end
  if choice.region ~= M.SUPPORTED_REGION then
    return ("this save is from the %s version (%s); the port plays the USA disc, so only USA saves (%s) can be used")
      :format(M.REGIONS[choice.region] or "unknown", choice.gamecode, choice.game == "xd" and "GXXE" or "GC6E")
  end
  return nil
end

function M.parse(data, game, popts) -- gcsave3: popts.story = GcStory.layout (XD story flags / values + room)
  local o, why = C.open(data, game)
  if not o then return nil, why end
  if not o.valid then return nil, "the save's newest slot fails its checksum (damaged save)" end
  local t = o.plain
  local L = layout(game, t)
  local F = L.F
  local r = { game = game, slot = o.index, counter = o.counter }
  r.region = REGION_LETTER[t[L.region + 1]] or "?"
  r.trainer = { name = M.readName(t, L.name, 10), sid = g16(t, L.sid), tid = g16(t, L.tid), gender = t[L.gender + 1] }
  r.money, r.coupons = g32(t, L.money), g32(t, L.coupons)
  r.playSeconds = L.f64 and f64(t, L.playtime) or f32(t, L.playtime)
  r.party = {}
  for i = 0, 5 do
    local m = M.readMember(t, L.party + i * F.size, F)
    if m then r.party[#r.party + 1] = m end
  end
  r.boxes = {}
  local boxSize = 30 * F.size + 0x14
  for b = 0, L.boxes - 1 do
    local bo = L.box + b * boxSize
    local box = { name = M.readName(t, bo, 8), mons = {} }
    for i = 0, 29 do box.mons[i + 1] = M.readMember(t, bo + 0x14 + i * F.size, F) end
    r.boxes[b + 1] = box
  end
  r.items, r.pockets = {}, {}
  for _, p in ipairs(M.POCKETS[game]) do
    for i = 0, p[3] - 1 do
      local io = L.pouch + p[2] + i * 4
      local id, n = g16(t, io), g16(t, io + 2)
      if id ~= 0 and n ~= 0 then r.items[id] = (r.items[id] or 0) + n; r.pockets[id] = p[1] end
    end
  end
  -- strategy memo
  r.memo = {}
  local count = math.min(500, g16(t, L.memo))
  for i = 0, count - 1 do
    local eo = L.memo + 4 + i * 12
    local w = g16(t, eo)
    local sp = w % 512
    if sp ~= 0 then
      local flag0, flag1 = floor(w / 16384) % 2 == 1, floor(w / 32768) % 2 == 1
      if game == "xd" then r.memo[sp] = { seen = true, complete = flag1 }
      else r.memo[sp] = { seen = true, owned = flag0 or not flag1 } end
    end
  end
  -- XD shadow table: the heart gauge and purified / snagged state per shadow id
  if L.shadow then
    r.shadow = {}
    for id = 1, 127 do
      local so = L.shadow + id * L.shadowSize
      local sp = g16(t, so + 0x1A)
      if sp ~= 0 then
        local b0 = t[so + 1]
        r.shadow[id] = { species = sp, pid = g32(t, so + 0x1C), heart = i32(g32(t, so + 0x24)),
          purified = floor(b0 / 32) % 8 == 4, snagged = floor(b0 / 32) % 8 >= 3 } -- gcsave5: bits 5-7 = state (3 snagged, 4 purified; see patch)
        -- gcsave9: +0x28 = "Snagged from": the foe trainer's name, UTF-16BE, 0x16 bytes (Dolphin snag of battle 224:
        -- "NAPS" + the game's copy runs on into the next name of the text table, "DATAN", after the terminator)
        local from = M.readName(t, so + M.SHADOW_FROM, M.SHADOW_FROM_LEN)
        if from ~= "" then r.shadow[id].from = from end -- gcsave9
        local spotRid = g16(t, so + M.SHADOW_SPOT) -- gcsave10: "Spotted:" room id
        if spotRid ~= 0 then r.shadow[id].spotRoom = spotRid end -- gcsave10
        r.shadow[id].state = floor(b0 / 32) % 8 -- gcsave11: 0 none, 1 spotted, 2 met in battle, 3 snagged, 4 purified
      end
    end
    local function fromTable(m)
      local row = m and m.shadow and r.shadow[m.shadow]
      if row then
        if row.purified then m.purified = true else m.heart = math.max(0, row.heart) end
      end
    end
    for _, m in ipairs(r.party) do fromTable(m) end
    for _, box in ipairs(r.boxes) do for i = 1, 30 do fromTable(box.mons[i]) end end
  end
  -- gcsave3: XD story flags / values (sub-block 8 through the disc's descriptor rows) + the room (sub-block 0)
  do -- gcsave3: XD and Colosseum alike (Colosseum: config 0x08, block 0x1BDC4)
    local Story = require("src.save_convert.GcStory")
    r.room, r.areaRoom = g32(t, L.cfg + Story.ROOM), g32(t, L.cfg + Story.AREA_ROOM)
    if game == "xd" then r.spot = require("src.save_convert.GcXdField").readSpot(t, C.xdSubOffsets(t)) end -- xdnpc1: CONTINUE's spot (sub-block 1 +0x93C)
    if game == "xd" and r.spot then r.spot.f = require("src.save_convert.GcXdField").readFacing(t, C.xdSubOffsets(t)) end -- gcsave5: + the facing (sub-block 1 +0x93A, degrees)
    if game == "xd" then r.snag = require("src.save_convert.GcXdField").readSnag(t, C.xdSubOffsets(t)) end -- gcsave6: +0x959 (2 = the Snag Machine; info only, the port derives it from the story)
    if M.RUMBLE[game] then r.rumble = t[L.cfg + M.RUMBLE[game] + 1] == 0 end -- gcsave7: OPTIONS > RUMBLE (0 = on, 1 = off)
    if L.pc then r.pcItems = M.readPc(t, L) end -- gcsave8: PC item storage
    if L.mail then r.mail = M.readMail(t, L) end -- gcsave8: the P*DA e-mails
    if popts and popts.story and L.story then r.flags, r.vals = Story.readAll(t, L.story, popts.story) end
  end
  r._plain, r._opened = t, o
  return r
end

-- ---- writing ----------------------------------------------------------------------------------------
-- members are matched to the base's by personality so the bytes the record does not model
-- (ribbons, markings, contest stats, battle state) survive a round trip
local function memberIndex(t, L)
  local F, idx = L.F, {}
  local function add(o) local sp = g16(t, o + F.species); if sp ~= 0 then idx[g32(t, o + F.pid) .. ":" .. sp] = o end end
  for i = 0, 5 do add(L.party + i * F.size) end
  local boxSize = 30 * F.size + 0x14
  for b = 0, L.boxes - 1 do for i = 0, 29 do add(L.box + b * boxSize + 0x14 + i * F.size) end end
  return idx
end

-- data = the base save file (its newest slot is the template); r = the record;
-- opts.stats(m) -> { hp, atk, def, spa, spd, spe } for members without stats. Returns new data.
function M.patch(data, r, opts)
  opts = opts or {}
  local game = r.game
  local o, why = C.open(data, game)
  if not o then return nil, why end
  if not o.valid then return nil, "the base save fails its checksum" end
  local base = o.plain
  local t = {}
  for i = 1, #base do t[i] = base[i] end
  local L = layout(game, t)
  local F = L.F
  local idx = memberIndex(base, L)
  local origin = { base[L.cfg + 1], base[L.cfg + 2], base[L.cfg + 3], base[L.cfg + 4] }
  local function put(dst, m)
    if not m then M.writeMember(t, dst, F, nil); return end
    local src = idx[(m.pid or -1) .. ":" .. m.species]
    if src then for i = 1, F.size do t[dst + i] = base[src + i] end; M.writeMember(t, dst, F, m, false, origin, opts.stats)
    else M.writeMember(t, dst, F, m, true, origin, opts.stats) end
  end
  -- trainer
  if r.trainer then
    if r.trainer.name then M.writeName(t, L.name, 10, r.trainer.name); if L.name2 then M.writeName(t, L.name2, 10, r.trainer.name) end end
    if r.trainer.tid then s16(t, L.tid, r.trainer.tid) end
    if r.trainer.sid then s16(t, L.sid, r.trainer.sid) end
  end
  if r.money then s32(t, L.money, math.max(0, math.min(9999999, floor(r.money)))) end
  if r.coupons then s32(t, L.coupons, math.max(0, math.min(9999999, floor(r.coupons)))) end
  if r.playSeconds then if L.f64 then setf64(t, L.playtime, r.playSeconds) else setf32(t, L.playtime, r.playSeconds) end end
  -- party (packed from slot 0) and boxes
  if r.party then
    for i = 0, 5 do put(L.party + i * F.size, r.party[i + 1]) end
  end
  if r.boxes then
    local boxSize = 30 * F.size + 0x14
    for b = 0, L.boxes - 1 do
      local box = r.boxes[b + 1]
      if box then
        local bo = L.box + b * boxSize
        if box.name then M.writeName(t, bo, 7, box.name) end
        for i = 0, 29 do put(bo + 0x14 + i * F.size, box.mons and box.mons[i + 1]) end
      end
    end
  end
  -- pockets: rebuild each pocket; items keep the base's pocket, new ones go by id range
  if r.items then
    local basePocket = {}
    for _, p in ipairs(M.POCKETS[game]) do
      for i = 0, p[3] - 1 do local id = g16(base, L.pouch + p[2] + i * 4); if id ~= 0 then basePocket[id] = p[1] end end
    end
    local lists = {}
    local ids = {}
    for id, n in pairs(r.items) do if n and n > 0 then ids[#ids + 1] = id end end
    table.sort(ids)
    for _, id in ipairs(ids) do
      local pk = basePocket[id] or (r.pockets and r.pockets[id]) or M.pocketFor(game, id)
      lists[pk] = lists[pk] or {}
      table.insert(lists[pk], id)
    end
    -- base order first (the player's sorting), then the new ids
    for _, p in ipairs(M.POCKETS[game]) do
      local name, po, n = p[1], p[2], p[3]
      local want, order, seen = lists[name] or {}, {}, {}
      local wantSet = {}
      for _, id in ipairs(want) do wantSet[id] = true end
      for i = 0, n - 1 do local id = g16(base, L.pouch + po + i * 4); if wantSet[id] and not seen[id] then order[#order + 1] = id; seen[id] = true end end
      for _, id in ipairs(want) do if not seen[id] then order[#order + 1] = id; seen[id] = true end end
      for i = 0, n - 1 do
        local id = order[i + 1]
        local io = L.pouch + po + i * 4
        if id then s16(t, io, id); s16(t, io + 2, math.min(name == "key" and 1 or 999, r.items[id])) else s16(t, io, 0); s16(t, io + 2, 0) end
      end
    end
  end
  -- XD shadow table: heart gauge + purified per shadow id (rows the base already has)
  if L.shadow and r.shadow then
    for id, row in pairs(r.shadow) do
      local so = L.shadow + id * L.shadowSize
      if id >= 1 and id <= 127 and g16(t, so + 0x1A) ~= 0 then
        if row.heart then s32(t, so + 0x24, (floor(row.heart) + 4294967296) % 4294967296) end
        -- gcsave5: byte 0 bits 5-7 = the record's STATE (start.dol 0x8014B31C set / 0x8014B2F4 get): 3 = snagged
        -- (0x8014C314: snagged = state >= 3, what the save screen's SHADOW POKeMON counts), 4 = purified (0x8014C358).
        -- (Before: purified toggled bit 7 alone and snagged added 0x40 = state 2, so Dolphin counted only purified ones.)
        local b0 = t[so + 1]
        local low, state = b0 % 32, floor(b0 / 32) % 8
        if row.purified == true then state = 4
        elseif row.purified == false and state == 4 then state = 3 end
        if row.snagged and state < 3 then state = 3 end
        local seenState = tonumber(row.seenState) -- gcsave11: 1 spotted / 2 met in battle (only raised, as the game does)
        if not row.snagged and (seenState == 1 or seenState == 2) and state < seenState then
          state = seenState -- (byte 1 bit 0x20 = the monitor's "new" highlight, cleared when viewed (0x80051014): not set)
        end -- gcsave11
        t[so + 1] = state * 32 + low -- gcsave5
        -- gcsave9: "Snagged from": written only where the record has none (a name the game wrote stays as it is)
        if type(row.from) == "string" and row.from ~= "" and state >= 3 and g16(t, so + M.SHADOW_FROM) == 0 then
          M.writeName(t, so + M.SHADOW_FROM, M.SHADOW_FROM_LEN, row.from)
        end -- gcsave9
        -- gcsave10: "Spotted:" room id, also only where the record has none (the game's own value stays)
        local spotRid = tonumber(row.spotRoom)
        if spotRid and spotRid > 0 and spotRid < 65536 and g16(t, so + M.SHADOW_SPOT) == 0 then s16(t, so + M.SHADOW_SPOT, floor(spotRid)) end -- gcsave10
      end
    end
  end
  -- gcsave3: XD story flags / values + the room (opts.story = GcStory.layout; r.room = room id)
  do -- gcsave3: XD and Colosseum alike
    local Story = require("src.save_convert.GcStory")
    if opts.story and L.story and (r.flags or r.vals) then Story.writeAll(t, L.story, opts.story, r.flags, r.vals) end
    if r.room then s32(t, L.cfg + Story.ROOM, r.room) end
    if r.areaRoom then s32(t, L.cfg + Story.AREA_ROOM, r.areaRoom) end
    if r.room and game == "xd" and opts.keepField ~= true then -- gcsave11: rebuilt with only the camera entry (else CONTINUE had no camera rows); old full drop as fallback
      local XF, so, sl = require("src.save_convert.GcXdField"), C.xdSubOffsets(t)
      if not (XF.KEEP_CAMERA and XF.cameraFlor(t, so, sl)) then XF.dropFlor(t, so) end
    end -- gcsave11 (xdnpc1's reason for dropping the old blob: the base save's field snapshot ('FLOR' characters) would replace the room's own NPCs at CONTINUE; GcXdField)
    if r.spot and game == "xd" then -- gcsave5: a kept snapshot's player record gets the spot too (else CONTINUE used the old one)
      local XF = require("src.save_convert.GcXdField")
      local so, sl = C.xdSubOffsets(t)
      local old = XF.readSpot(t, so)
      if old then XF.writeFlorPlayer(t, so, sl, old, r.spot, r.spot.f) end
    end -- gcsave5
    if r.spot and game == "xd" then require("src.save_convert.GcXdField").writeSpot(t, C.xdSubOffsets(t), r.spot) end -- xdnpc1: CONTINUE's spot (sub-block 1 +0x93C)
    if r.spot and game == "xd" and r.spot.f ~= nil then require("src.save_convert.GcXdField").writeFacing(t, C.xdSubOffsets(t), r.spot.f) end -- gcsave5: + the facing (+0x93A)
    if game == "xd" and r.vals and r.vals[964] then require("src.save_convert.GcXdField").writePlayerState(t, C.xdSubOffsets(t), r.vals[964], r.snagPort) end -- gcsave6: the Snag Machine (+0x959 from the story) + +0x958 = 0; xdmich1: the port's own byte (XdState.snag) wins
    if r.rumble ~= nil and M.RUMBLE[game] then t[L.cfg + M.RUMBLE[game] + 1] = r.rumble and 0 or 1 end -- gcsave7: OPTIONS > RUMBLE
    if r.pcItems and L.pc then r.pcDropped = M.writePc(t, L, r.pcItems, base) end -- gcsave8: PC item storage
    if r.mail and L.mail then M.writeMail(t, L, r.mail) end -- gcsave8: the P*DA e-mails
  end
  return C.close(data, o, t)
end

-- ---- containers out ------------------------------------------------------------------------------------
-- a .gci of new data under the base file's directory entry (fresh modification time)
function M.toGci(entry, data, now)
  local e = {}
  for k, v in pairs(entry) do e[k] = v end
  e.modTime = Card.gcTime(now)
  e.firstBlock = 0
  return Card.buildGci(e, data), Card.gciName(e)
end

return M
