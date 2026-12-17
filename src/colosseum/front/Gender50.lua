-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE GENDER SIGNS (round 50, user bug: "??" next to names in the party menu and in battle).
-- No love.* here.
--
-- FROM THE DISC: the party / summary / Battle Mode gender sign is a message (0xD67 male, 0xD68
-- female). Its text is 0xFFFF 0x08 R G B A (a colour code with FOUR argument bytes), the sign
-- (U+2642 / U+2640), then 0xFFFF 0x08 FF FF FF FF (back to white). The text decoder (MsgTable)
-- took 0x08 as a code with no argument bytes, so the colour's bytes were read as characters
-- ("ｆ苿♀" for the female sign) - and for the male sign the colour's B A = FF FF was read as a
-- control code that swallowed the sign's high byte: "??" in the font. MsgTable now skips the
-- colour's four bytes (cache 67); caches decoded before keep the bad text, so `repair` re-encodes
-- such a string to the disc's UTF-16BE bytes and decodes it again with the right rule (exact: the
-- old decoder read the bytes in two-byte steps, so re-encoding gives the same bytes back).
-- The sign's colour is the code's RGB (read from the old-cache bytes when they are there; the
-- message's own words otherwise: male 3C B4 FF, female FF 46 82).

local M = {}
M.OFF = false -- true: the old drawing (harness before / after pictures)
M.MSG = { [0] = 0xD67, [1] = 0xD68 }
M.GLYPH = { [0] = "\226\153\130", [1] = "\226\153\128" } -- U+2642 / U+2640
M.CP = { [0] = 0x2642, [1] = 0x2640 }
M.COLOR = { [0] = { 0x3C / 255, 0xB4 / 255, 0xFF / 255, 1 }, [1] = { 0xFF / 255, 0x46 / 255, 0x82 / 255, 1 } }
M.stats = { repaired = 0, signs = 0 }

-- a decoded message -> the UTF-16BE bytes the disc holds (control codes as FF FF code)
function M.encode(s)
  local out = {}
  local i, n = 1, #s
  while i <= n do
    local b = s:byte(i)
    if b == 1 then
      out[#out + 1] = string.char(0xFF, 0xFF, s:byte(i + 1) or 0)
      i = i + 2
    else
      local c, l
      if b >= 0xE0 then c, l = (b % 16) * 4096 + ((s:byte(i + 1) or 128) % 64) * 64 + (s:byte(i + 2) or 128) % 64, 3
      elseif b >= 0xC0 then c, l = (b % 32) * 64 + (s:byte(i + 1) or 128) % 64, 2
      else c, l = b, 1 end
      out[#out + 1] = string.char(math.floor(c / 256) % 256, c % 256)
      i = i + l
    end
  end
  return table.concat(out)
end

-- a string decoded before the colour code's argument bytes were known -> decoded again
function M.repair(s)
  if M.OFF then return s end
  if type(s) ~= "string" or not s:find("\1\8", 1, true) then return s end
  local Msg = require("src.colosseum.MsgTable")
  if (Msg.ARG_BYTES[0x08] or 0) ~= 4 then return s end
  local ok, r = pcall(Msg.string, M.encode(s) .. "\0\0", 0)
  if ok and type(r) == "string" then M.stats.repaired = M.stats.repaired + 1; return r end
  return s
end

-- the colour of the first colour code in a (not yet repaired) decoded message, or nil
function M.colorOf(s)
  if type(s) ~= "string" then return nil end
  local raw = M.encode(s)
  local p = raw:find("\255\255\8", 1, true)
  if not p or #raw < p + 6 then return nil end
  local r, g, b = raw:byte(p + 3, p + 5)
  return { r / 255, g / 255, b / 255, 1 }
end

-- the sign for gender index gi (0 male, 1 female) in a window font: text, colour (nil = no sign)
function M.sign(W, gi, ui, font)
  if gi ~= 0 and gi ~= 1 then return nil end
  if M.OFF then return W and W.label and W:label(M.MSG[gi], ui, font), nil end
  local raw = W and W.text and W:text(M.MSG[gi])
  local s = raw and W.label and W:label(M.MSG[gi], ui, font)
  local glyph = M.GLYPH[gi]
  local f = ui and ui.font and ui:font(font or 1)
  if f and f.glyphs and not f.glyphs[M.CP[gi]] then return nil end -- the font has no sign: draw none rather than "?"
  if s and not s:find(glyph, 1, true) then s = nil end
  M.stats.signs = M.stats.signs + 1
  return s or glyph, M.colorOf(raw) or M.COLOR[gi]
end

return M
