-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- story78: THE SPEAKER'S NAME (message variable 0x59) FROM THE BATTLE-WIN FLAGS.
--
-- From start.dol, the talk start 0x80189990 (0x8018A1FC .. 0x8018A24C): the
-- room character row's u16 at +0x08 (0x80116EE0; RoomRel's `char`) indexes
-- common_rel's 8-byte table at r13 - 0x789C (u16 flag, u16 0, u32 name id).
-- Message variable 0x59 (0x80132A38 -> 0x80132B20, sth r13 - 0x597E) becomes
--   * the row's name id when the row has no flag (0) or its flag is set
--     (0x801902E0 = the flag test) - a trainer you have beaten, a named
--     townsperson;
--   * else message 0xFA3 (4003, the speaker mark U+2031 alone: what a
--     nameless line shows - the port leaves the mark and its ": " out).
-- The text's control code 0x59 (1,350 lines: trainers' "\1Y: ...") prints
-- that message (handler 0x801316A0). The plain U+2031 lines (generic NPCs)
-- are a glyph, not the variable: they are not changed here.
--
-- The rows by index are the battle-win piece's version 2 (`rows`, BattleWin77Import;
-- cache 78). An older cache (version 1) has no rows: the old behaviour (no name).

local M = {}

M.ON = true
M.MARK_MSG = 0xFA3

local function doc(f)
  if f.win78 ~= nil then return f.win78 or nil end
  local ok, d = pcall(f.cache.loadLua, f.cache, require("src.colosseum.BattleWin77Import").PATH)
  f.win78 = (ok and type(d) == "table" and type(d.rows) == "table") and d or false
  return f.win78 or nil
end

local function common(f)
  local ev = f.events
  if ev and ev.common == nil then
    local ok, v = pcall(f.cache.loadLua, f.cache, "data/generated/colosseum_text/common.lua")
    ev.common = ok and type(v) == "table" and v or false
  end
  return ev and ev.common or nil
end

-- the room row (1-based) whose name variable 0x59 holds: native 54's speaker when it is a
-- room row, else the character Wes talked to
function M.row(f, speaker)
  if speaker and speaker[1] ~= nil then
    local scope, id = tonumber(speaker[1]), tonumber(speaker[2])
    if scope and id and not (scope == 0 and (id == 100 or id == 101)) then return math.floor(id) + 1 end
  end
  local n = f.events and f.events.talkNpc
  return n and n.row or nil
end

-- the name message id for a room row, or nil (no row / flag clear -> message 0xFA3)
function M.nameId(f, row, flags)
  local d = doc(f)
  local npcs = f.rec and f.rec.field and f.rec.field.npcs
  local n = npcs and row and npcs[row]
  local ch = n and n.ch
  local r = d and ch and d.rows[ch]
  if not r then return nil end
  local flag, name = r[1] or 0, r[2] or 0
  if name == 0 then return nil end
  if flag ~= 0 then
    local fl = flags or (f.scripts and f.scripts.flags)
    if not (fl and fl:test(flag)) then return nil end
  end
  return name
end

-- THE MARK (GAPS "message box marks"): U+2031 is not a control code - the game font draws it. Its glyph in
-- common_rel's fonts 0 (22 px) and 1 (18 px) is a SPEECH BUBBLE (fonts 2-4 blank): generic townspeople's lines
-- and an unbeaten trainer's name (message 0xFA3 = the mark alone) begin "<bubble>: ". When the field box is
-- drawn with the game's fonts (field/FieldSkin + GameUi, font 0) the mark is kept and drawn; the LOVE-font box
-- (no game fonts in the cache) keeps round 8's rule (the mark and its ": " left out).
M.MARK_UTF8 = "\226\128\177"
M.MARK_ON = true
M.MSG_FONT = 0

function M.mark(f)
  if not (M.MARK_ON and f) then return nil end
  local okG, G = pcall(require, "src.colosseum.field.GameUi")
  local okU, ui = false, nil
  if okG and G.get then okU, ui = pcall(G.get, f) end
  if not okU then ui = nil end
  local font = ui and ui:font(M.MSG_FONT)
  if not (font and font.glyphs and font.glyphs[0x2031]) then return nil end
  return M.MARK_UTF8
end

-- the text for variable 0x59 (nil: the mark, left out)
function M.name(f, speaker)
  if not M.ON then return nil end
  local id = M.nameId(f, M.row(f, speaker))
  local t = id and common(f)
  local s = t and t[id]
  if type(s) ~= "string" or s == "" then return nil end
  return s
end

return M
