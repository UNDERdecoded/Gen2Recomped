-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: ROUND 6'S LAYERS AT IMPORT (cacheVersion 8). No love.* here.
--
-- Read from the player's disc (docs/xd/FORMATS.md "Round 6"):
--   * THE FLOOR SONGS: common_rel's table at slot SONGS_SLOT (its count at
--     slot - 4), 12-byte rows { u8 1, u8 the volume, u16 the ROOM id, u16 the
--     SOUND id, u16 a fade, u16, u16 a condition (a flag / value id, 0 = none) }.
--     start.dol's floor-song picker 0x8012AAF4 takes the current room
--     (0x801262FC), walks the rows with that room (0x8012AB8C) in table order
--     and plays the first whose condition is 0 or set (0x801A02F0) through
--     0x8012AC48 (the sound kept when it is already the song; a stream fades
--     in over 0x1F4).
--   * THE E-MAIL TABLE: common.fsys's `mail` REL; its data holds 20-byte rows
--     { u32 the sender's message id, u32 the subject's, u32 the body's, u32,
--     u32 a flag id } - mail k (1-based, the id native 49.16 / 49.20 passes
--     to 0x801CF7A4: received unless 0x801D0014 finds it, 0x801CFF1C adds it)
--     is row k. The rows are found by their shape (three consecutive message
--     ids per row, each row's ids 3 past the last), not by an address.
--   * THE ITEM TABLE: common_rel's 0x28-byte rows, Colosseum's layout (ColosseumItems'
--     shape finder: names / descriptions counting up by one; +0x04 the pocket, +0x0A
--     the price, +0x14 / +0x18 the name / description ids, +0x1C the value).
-- Written: xd_r6.lua = { songs = { [room] = { { sound, vol, fade, cond }, ... } },
--   mails = { [k] = { from, subject, body, x, flag } }, items = { [id] = { n, d, p, c, b, v } } }

local X = {}

X.PATH = "data/generated/xd_r6.lua"
X.SONGS_SLOT, X.SONGS_ROW = 0x804E88FC, 12
X.MAIL_REL = "mail"
X.MSG_MIN, X.MSG_MAX = 1, 0xFFFF

local byte = string.byte
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function u32(s, o)
  local a, b, c, d = byte(s, o + 1, o + 4)
  if not d then return nil end
  return ((a * 256 + b) * 256 + c) * 256 + d
end

-- the floor-song rows by room (pure): { [room] = { { sound, vol, fade, cond }, ... } } in table order
function X.songRows(s, off, n)
  local out = {}
  for i = 0, n - 1 do
    local o = off + i * X.SONGS_ROW
    if o + X.SONGS_ROW > #s then break end
    local room, sound = u16(s, o + 2), u16(s, o + 4)
    if room and sound then
      out[room] = out[room] or {}
      local l = out[room]
      l[#l + 1] = { sound = sound, vol = byte(s, o + 2), fade = u16(s, o + 6), cond = u16(s, o + 10) }
    end
  end
  return out
end

function X.songs(commonRel)
  local Rel = require("src.colosseum.RelModule")
  local m = type(commonRel) == "string" and Rel.parse(commonRel)
  if not m then return nil end
  local off, n = Rel.table(m, Rel.prologTables(m), X.SONGS_SLOT)
  if not off or not n or n <= 0 or n > 4096 then return nil end
  return X.songRows(commonRel, off, n)
end

-- the floor's song (pure): the first row whose condition is 0 or set
-- (isSet(id) -> bool); nil when the room has no row
function X.pickSong(rows, isSet)
  for _, r in ipairs(rows or {}) do
    if (r.cond or 0) == 0 or (isSet and isSet(r.cond)) then return r end
  end
  return nil
end

-- the e-mail rows (pure): { [k] = { from, subject, body, x, flag } } or nil
function X.mails(rel)
  if type(rel) ~= "string" then return nil end
  local function rowAt(o)
    local a, b, c = u32(rel, o), u32(rel, o + 4), u32(rel, o + 8)
    if not (a and b and c) then return nil end
    if a < 1000 or a > X.MSG_MAX or b ~= a + 1 or c ~= a + 2 then return nil end
    return { from = a, subject = b, body = c, x = u32(rel, o + 12) or 0, flag = u32(rel, o + 16) or 0 }
  end
  for o = 0, #rel - 60, 4 do
    local r1, r2 = rowAt(o), rowAt(o + 20)
    if r1 and r2 and r2.from == r1.from + 3 then
      local out, k, at = {}, 1, o
      while true do
        local r = rowAt(at)
        if not r or (k > 1 and r.from ~= out[k - 1].from + 3) then break end
        out[k] = r
        k, at = k + 1, at + 20
      end
      return out
    end
  end
  return nil
end

-- per archive at import: keep the mail REL's bytes
function X.collect(imp, fs, archive)
  if archive ~= "common" then return end
  for _, e in ipairs(fs.entries) do
    if e.fileType == 0x1C and e.name == X.MAIL_REL then
      local ok, s = pcall(fs.read, fs, e)
      if ok and type(s) == "string" then imp.mail6 = s end
    end
  end
end

function X.finish(imp, commonRel)
  local doc = { songs = X.songs(commonRel) or {}, mails = X.mails(imp.mail6) or {} }
  -- XD's item table: common_rel's 0x28-byte rows in the Colosseum layout (ColosseumItems finds
  -- them by shape: +0x04 pocket, +0x0A price, +0x14 name id, +0x18 description id, +0x1C value)
  local CI = require("src.colosseum.ColosseumItems")
  local okT, t = pcall(CI.findItemTable, commonRel)
  if okT and t then doc.items = CI.decodeItems(commonRel, t) end
  imp.mail6 = nil
  local Base = require("src.colosseum.ColosseumImport")
  imp:_write(X.PATH, "return " .. Base.serialize(doc) .. "\n")
  return doc
end

function X.load(cache)
  local ok, v = pcall(cache.loadLua, cache, X.PATH)
  return ok and type(v) == "table" and v or nil
end

return X
