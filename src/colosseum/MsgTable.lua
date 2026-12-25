-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- A MESSAGE TABLE (.msg, fsys type 0x0A): ids -> text (round 5).
--
-- No love.* here. Big-endian:
--   0x04 u16 string count, 0x06 "US" (region), 0x10 count x (u32 id,
--   u32 offset); strings are UTF-16BE ending in 0x0000.
--   0xFFFF + one code byte is a control code (round 6: 0x07 takes one
--   argument byte; round 5's survey missed it - the rest take none):
--     00 new line   02 end   03 next box (wait for a press, clear)
--     2B the player's name   2C / 59 the speaker's name   2D an item,
--     2F / 4B a number, 32 / 4E a Pokemon, 39 a move ... (variables)
--     3D a fanfare   04 kanji 05 reading 06 (furigana, Japanese leftovers)
--   U+2031 at a line's start stands for the speaker (generic NPCs: "X: ").
--
-- Decoded to UTF-8 with the control codes kept as "\x01" .. code byte, so
-- the text keeps its structure; MsgTable.pages turns one message into the
-- boxes the text box shows.

local M = {}

M.CTRL = "\1"
M.NEWLINE, M.END, M.NEXT = 0x00, 0x02, 0x03
M.PLAYER, M.SPEAKER, M.SPEAKER2 = 0x2B, 0x2C, 0x59
M.FURI_ON, M.FURI_READ, M.FURI_OFF = 0x04, 0x05, 0x06
M.SPEAKER_MARK = 0x2031
-- round 6: codes followed by argument bytes (0x07 + one byte: the menu
-- lines of some rooms and of the common tables in common_rel)
M.ARG_BYTES = { [0x07] = 1 }
-- round 13 (cacheVersion 12): 0x38 (a colour: one index byte) and 0x53 (one byte;
-- the P*DA card's right-aligned values) take one argument byte too: without it the
-- rest of the string was read one byte off (a disc-wide survey: 0x38 / 0x53 strings
-- decode cleanly with it; 0x27 / 0x58 did not improve and stay at none)
M.ARG_BYTES[0x38], M.ARG_BYTES[0x53] = 1, 1
M.ARG_BYTES[0x08] = 4 -- r50: 0xFFFF 0x08 R G B A = a text colour (the gender signs 0xD67 / 0xD68; read as text before, "??"); not kept (front/Gender50)

local function u32(s, o)
  local a, b, c, d = s:byte(o + 1, o + 4)
  if not d then return nil end
  return ((a * 256 + b) * 256 + c) * 256 + d
end
local function u16(s, o) local a, b = s:byte(o + 1, o + 2); return b and a * 256 + b or nil end

local function utf8(c)
  if c < 0x80 then return string.char(c)
  elseif c < 0x800 then return string.char(0xC0 + math.floor(c / 64), 0x80 + c % 64)
  else return string.char(0xE0 + math.floor(c / 4096), 0x80 + math.floor(c / 64) % 64, 0x80 + c % 64) end
end

-- one string at offset o -> UTF-8 with control codes as "\1" .. byte
function M.string(s, o, extra) -- xd30c: extra = { [code] = argument bytes } on top of ARG_BYTES (XD's 0x09; nil for Colosseum)
  local out = {}
  local p = o
  for _ = 1, 65536 do
    local c = u16(s, p)
    if not c or c == 0 then break end
    p = p + 2
    if c == 0xFFFF then
      local k = s:byte(p + 1)
      if not k then break end
      local a1 = s:byte(p + 2) -- xd31c: the first argument byte (extra.keep)
      p = p + 1 + ((extra and extra[k]) or M.ARG_BYTES[k] or 0) -- xd30c: + extra
      if k ~= 0x08 then out[#out + 1] = M.CTRL .. string.char(k) end -- r50: the colour code is dropped (a kept CTRL 0x08 marks text decoded before)
      if extra and extra.keep and extra.keep[k] and a1 and a1 < 8 then out[#out + 1] = M.CTRL .. string.char(0xF0 + a1) end -- xd31c: XD's code 0x07 keeps its font id as "\1" .. char(0xF0 + id) (Xd51Font)
    elseif c >= 0xD800 and c < 0xE000 then
      out[#out + 1] = "?"
    else
      out[#out + 1] = utf8(c)
    end
  end
  return table.concat(out)
end

-- the whole table: { [id] = text } (or nil, why)
function M.decode(s, extra) -- xd30c: extra argument-byte rows (M.string)
  if type(s) ~= "string" or #s < 0x10 then return nil, "too short for a message table" end
  local n = u16(s, 4)
  if 0x10 + n * 8 > #s then return nil, "message index outside the file" end
  local out = {}
  for i = 0, n - 1 do
    local id, off = u32(s, 0x10 + i * 8), u32(s, 0x14 + i * 8)
    if off and off < #s then out[id] = M.string(s, off, extra) end -- xd30c: extra
  end
  return out
end

-- just the ids (a set)
function M.ids(s)
  local out = {}
  if type(s) ~= "string" or #s < 0x10 then return out end
  local n = u16(s, 4)
  for i = 0, n - 1 do
    local id = u32(s, 0x10 + i * 8)
    if id then out[id] = true end
  end
  return out
end

local SPEAKER_UTF8 = utf8(M.SPEAKER_MARK)

-- One message -> boxes of lines for display: { { "line", "line" }, ... }.
-- vars: { player = "WES", speaker = nil (dropped with its ": "),
-- other = "..." }.
function M.pages(text, vars)
  vars = vars or {}
  local pages, lines, cur = {}, {}, {}
  local furi = 0 -- 1 kanji, 2 reading (dropped)
  local function endLine() lines[#lines + 1] = table.concat(cur); cur = {} end
  local function endPage()
    endLine()
    -- a leading speaker mark with no name: drop "X: "
    pages[#pages + 1] = lines
    lines = {}
  end
  local i, n = 1, #text
  while i <= n do
    local ch = text:sub(i, i)
    if ch == M.CTRL then
      local k = text:byte(i + 1) or M.END
      i = i + 2
      if k == M.NEWLINE then endLine()
      elseif k == M.NEXT then endPage()
      elseif k == M.END then break
      elseif k == M.PLAYER then cur[#cur + 1] = vars.player or "WES"
      -- round 8: 0x2C is the partner's name (field/FieldNames), 0x59 the speaker's
      elseif k == M.SPEAKER then cur[#cur + 1] = vars.partner or vars.speaker or "\2"
      elseif k == M.SPEAKER2 then cur[#cur + 1] = vars.speaker59 or vars.mark or vars.speaker or "\2" -- story78: speaker59 = variable 0x59 (field/Speaker78); else message 0xFA3 = the mark
      elseif k == M.FURI_ON then furi = 1
      elseif k == M.FURI_READ then furi = 2
      elseif k == M.FURI_OFF then furi = 0
      elseif k == 0x3D or k == 0x01 or k == 0x07 then -- sound / pacing: nothing to show
      else cur[#cur + 1] = (vars.codes and vars.codes[k]) or vars.other or "..." end -- round 8: codes = native 132's values
    else
      -- a UTF-8 sequence
      local b = text:byte(i)
      local l = b >= 0xF0 and 4 or b >= 0xE0 and 3 or b >= 0xC0 and 2 or 1
      local seq = text:sub(i, i + l - 1)
      i = i + l
      if furi ~= 2 then
        if seq == SPEAKER_UTF8 then seq = vars.mark or vars.speaker or "\2" end -- story78: vars.mark = the glyph itself (the game font's speech bubble, field/FieldNames)
        cur[#cur + 1] = seq
      end
    end
  end
  if #cur > 0 or #lines > 0 then endPage() end
  -- a speaker placeholder with no name: drop it and its ": "
  for _, pg in ipairs(pages) do
    for li, line in ipairs(pg) do
      line = line:gsub("^\2: ?", ""):gsub("\2", "")
      pg[li] = line
    end
  end
  return pages
end

return M
