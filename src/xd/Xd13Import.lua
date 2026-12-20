-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 13 IMPORT: start.dol's own message tables and the heal machine's numbers.
-- Everything is read from the user's disc at import time; no game data here.
--
--   * MESSAGE TABLES IN start.dol. The boot code (0x8005C4C8..) hands start.dol-resident
--     message tables to 0x80108D20 (lis r3 / addi r3 then bl): the same layout as a room's .msg
--     (src/colosseum/MsgTable: u16 count at +4, {id, offset} rows from +0x10). They hold the
--     lines no room or common_rel table has - the POKeMON Center's heal lines (50401..50407,
--     talk_104_pc_f), the save lines ("Saving to the Memory Card in Slot A..."), the disc
--     errors. A table of file names (ids with "_" and no space: the game's own resource names)
--     is skipped. -> doc.text (id -> string), merged in registration order.
--   * THE HEAL MACHINE (native 35.101 -> 0x801CF474): its numbers from the instructions:
--     the BGM fade before (li r3 at 0x801CF594, ms), the ball's sound (li r3 at 0x801CF604), the
--     wait after each ball (lfs at 0x801CF60C, s), the jingle (li r3 at 0x801CF654), the wait
--     after the balls are taken off (lfs at 0x801CF6D0, s), the BGM fade back (li r4 at
--     0x801CF6DC, ms); the ball models by the POKeMON's ball (the item id): the table at the
--     address the code's lis / addi build (0x801CF4F0 / 0x801CF500), each word's high half the
--     people_archive.fsys entry id -> that entry's model name.
--   * THE LIFT DOORS: the door table (common_rel slot 0x804E890C, 0x18-byte rows) has Colosseum's
--     row layout (Door23Import.row: open / close clips +0 / +1, the ride clips +5 / +6, the kind +7,
--     the joint +8, the room +0x0C, the flag +0x0E, the model +0x14) - and XD's common script's
--     elevator / elevator_out (common_rel's TCOD functions 6 / 7) send 43.24 the same modes as
--     Colosseum's native 197 (0x81 in, 0xA4 / 0xA8 ride, 0x24 / 0x28 arrive, 0xC0, 0x82 out). The
--     kind-2 rows (the lifts) -> doc.lifts (id -> row) for models/LiftDoors (Xd13Lift).

local X = {}
X.PATH = "data/generated/xd_r13.lua"
X.BOOT_FROM, X.BOOT_TO = 0x8005C380, 0x8005C600
X.REGISTER = 0x80108D20
X.HEAL = { fadeOut = 0x801CF594, ballSound = 0x801CF604, ballWait = 0x801CF60C, jingle = 0x801CF654,
  endWait = 0x801CF6D0, fadeIn = 0x801CF6DC, ballLis = 0x801CF4F0, ballAddi = 0x801CF500 }
X.R2 = 0x804F3DC0
X.BALLS_MAX = 32

local byte = string.byte
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function u32(s, o)
  local a, b, c, d = byte(s, o + 1, o + 4)
  if not d then return nil end
  return ((a * 256 + b) * 256 + c) * 256 + d
end
local function s16(v) return v >= 0x8000 and v - 0x10000 or v end
local function f32(v)
  if not v then return nil end
  local sign = v >= 2147483648 and -1 or 1
  local e = math.floor(v / 8388608) % 256
  local m = v % 8388608
  if e == 0 then return 0 end
  return sign * (1 + m / 8388608) * 2 ^ (e - 127)
end
X.f32 = f32

-- a DOL address -> file offset
function X.dolAt(dol, addr)
  for i = 0, 17 do
    local off, a, size = u32(dol, i * 4), u32(dol, 0x48 + i * 4), u32(dol, 0x90 + i * 4)
    if size and size > 0 and addr >= a and addr < a + size then return off + addr - a end
  end
  return nil
end
local function word(dol, addr) local o = X.dolAt(dol, addr); return o and u32(dol, o) end

-- (pure) the address a bl at pc branches to, or nil
function X.blTarget(w, pc)
  if not w or math.floor(w / 0x4000000) ~= 18 or w % 4 ~= 1 then return nil end
  local li = w % 0x4000000 - 1
  if li >= 0x2000000 then li = li - 0x4000000 end
  return (pc + li) % 0x100000000
end

-- (pure) the li rD, imm of a word (addi rD, r0, imm), or nil
function X.li(w)
  if not w or math.floor(w / 0x4000000) ~= 14 or math.floor(w / 0x10000) % 32 ~= 0 then return nil end
  return s16(w % 0x10000)
end

-- the tables the boot code registers: their addresses (lis r3 / addi r3 / bl REGISTER)
function X.tableAddrs(dol)
  local out, hi = {}, nil
  for pc = X.BOOT_FROM, X.BOOT_TO - 4, 4 do
    local w = word(dol, pc)
    if not w then break end
    local op, rd, ra = math.floor(w / 0x4000000), math.floor(w / 0x200000) % 32, math.floor(w / 0x10000) % 32
    if op == 15 and rd == 3 and ra == 0 then hi = (w % 0x10000) * 0x10000
    elseif op == 14 and rd == 3 and ra == 3 and hi then hi = (hi + s16(w % 0x10000)) % 0x100000000
    elseif X.blTarget(w, pc) == X.REGISTER and hi then out[#out + 1] = hi; hi = nil
    elseif X.blTarget(w, pc) then hi = nil end
  end
  return out
end

-- (pure) a table of resource names: its first strings have "_" and no space
function X.namesOnly(t)
  local n, names = 0, 0
  local ids = {}
  for id in pairs(t) do ids[#ids + 1] = id end
  table.sort(ids)
  for i = 1, math.min(8, #ids) do
    local s = t[ids[i]]
    if type(s) == "string" and #s > 0 then
      n = n + 1
      if s:find("_", 1, true) and not s:find(" ", 1, true) then names = names + 1 end
    end
  end
  return n > 0 and names == n
end

function X.texts(dol)
  local MT = require("src.colosseum.MsgTable")
  local out, tables = {}, {}
  for _, addr in ipairs(X.tableAddrs(dol)) do
    local o = X.dolAt(dol, addr)
    local n = o and u16(dol, o + 4)
    if n and n > 0 and n < 20000 then
      -- the table's span: its rows, then its strings (up to the furthest offset + a margin)
      local maxOff = 0
      for i = 0, n - 1 do local off = u32(dol, o + 0x14 + i * 8); if off and off > maxOff then maxOff = off end end
      local blob = dol:sub(o + 1, math.min(#dol, o + maxOff + 0x2000))
      local ok, t = pcall(MT.decode, blob)
      if ok and t and not X.namesOnly(t) then
        local c = 0
        for id, s in pairs(t) do if out[id] == nil then out[id] = s; c = c + 1 end end
        tables[#tables + 1] = { addr = addr, n = c }
      end
    end
  end
  return out, tables
end

local function lfsValue(dol, addr)
  local w = word(dol, addr)
  if not w or math.floor(w / 0x4000000) ~= 48 or math.floor(w / 0x10000) % 32 ~= 2 then return nil end
  return f32(word(dol, (X.R2 + s16(w % 0x10000)) % 0x100000000))
end

function X.heal(dol, peopleIds)
  local H = X.HEAL
  local function liAt(a) return X.li(word(dol, a)) end
  local h = { fadeOutMs = liAt(H.fadeOut), ballSound = liAt(H.ballSound), ballWait = lfsValue(dol, H.ballWait),
    jingle = liAt(H.jingle), endWait = lfsValue(dol, H.endWait), fadeInMs = liAt(H.fadeIn), balls = {} }
  local wl, wa = word(dol, H.ballLis), word(dol, H.ballAddi)
  if wl and wa and math.floor(wl / 0x4000000) == 15 and math.floor(wa / 0x4000000) == 14 then
    local base = ((wl % 0x10000) * 0x10000 + s16(wa % 0x10000)) % 0x100000000
    for i = 0, X.BALLS_MAX - 1 do
      local v = word(dol, base + i * 4)
      if not v or v == 0 or v >= 0x80000000 then break end
      local fid = math.floor(v / 0x10000)
      h.balls[i] = peopleIds and peopleIds[fid] or fid
    end
  end
  return h
end

-- people_archive.fsys: entry id -> name
function X.peopleNames(imp)
  local disc = imp and imp.disc
  local f = disc and disc.find and disc:find("people_archive.fsys")
  local raw = f and disc:readFile(f)
  local fs = raw and require("src.colosseum.Fsys").parse(raw, "people_archive.fsys")
  local out = {}
  for _, e in ipairs(fs and fs.entries or {}) do if e.id and e.name then out[e.id] = e.name end end
  return out
end

X.DOORS_SLOT, X.DOORS_ROW, X.LIFT_KIND = 0x804E890C, 0x18, 2

-- the door table's lift rows (kind 2) in Door23Import's row form
function X.lifts(commonRel)
  local Rel = require("src.colosseum.RelModule")
  local m = type(commonRel) == "string" and Rel.parse(commonRel)
  if not m then return {} end
  local off, n = Rel.table(m, Rel.prologTables(m), X.DOORS_SLOT)
  if not off or not n or n <= 0 or n > 4096 then return {} end
  local D23 = require("src.colosseum.Door23Import")
  local out = {}
  for i = 0, n - 1 do
    local r = D23.row(commonRel, off + i * X.DOORS_ROW)
    if r and r.kind == X.LIFT_KIND then out[i] = r end
  end
  return out
end

function X.finish(imp, dol, commonRel)
  local doc = { text = {}, heal = nil, lifts = {} }
  do local okL, l = pcall(X.lifts, commonRel); if okL then doc.lifts = l else imp.log[#imp.log + 1] = "round 13 lifts: " .. tostring(l) end end
  if type(dol) == "string" then
    local okT, t, tabs = pcall(X.texts, dol)
    if okT then doc.text, doc.tables = t, tabs else imp.log[#imp.log + 1] = "round 13 text: " .. tostring(t) end
    local okP, names = pcall(X.peopleNames, imp)
    local okH, h = pcall(X.heal, dol, okP and names or nil)
    if okH then doc.heal = h else imp.log[#imp.log + 1] = "round 13 heal: " .. tostring(h) end
  end
  imp:_write(X.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  return doc
end

function X.load(cache)
  if not cache then return nil end
  local ok, v = pcall(cache.loadLua, cache, X.PATH)
  return ok and type(v) == "table" and v or nil
end

return X
