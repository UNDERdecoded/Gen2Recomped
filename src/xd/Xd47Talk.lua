-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 47 (XD-MENUS, -- xd47m): THE SPEAKER MARK IN XD's TALK BOXES.
-- start.dol's message box (0x802A3258) sets the text code 0x59 (\1Y) to the speaker's name row when its
-- "known" value is set (XdFieldScripts.speakerName), else to the generic speaker mark: message 0x1772
-- (6002) = U+2031 alone. U+2031 is a glyph of start.dol's font 0 (22 px, Xd7Import's atlas): a SPEECH
-- BUBBLE, so a nameless line reads "<bubble>: Yes, sir!" (Dolphin open1 o1 s00126: the lab's first line
-- after the sim battle). The port dropped the mark and its ": " (round 8's Colosseum rule); here an XD
-- field (one whose talk box is drawn with the game's fonts, Xd7Ui) keeps it, and a known name still wins.
-- One line in colosseum/field/FieldNames.vars.

local M = {}
M.ON = true
M.MARK_UTF8 = "\226\128\177" -- U+2031
M.MARK_CODE = 0x2031
M.stats = { marks = 0 }

-- (pure) whether a font row (Xd7Import's fonts[i]) has the mark's glyph
function M.hasGlyph(font)
  return type(font) == "table" and type(font.glyphs) == "table" and font.glyphs[M.MARK_CODE] ~= nil
end

-- an XD field's names for MsgTable.pages (v = FieldNames.vars' table, changed in place)
function M.vars(field, speaker, v)
  if not (M.ON and type(field) == "table" and field.xd7ui and type(v) == "table") then return false end
  local ui = field.xd7ui
  local fonts = ui.g and ui.g.fonts
  v.speaker59 = speaker and speaker.xdName or nil -- XD's own rule (XdFieldScripts.speakerName): a known name, else the mark
  if fonts and M.hasGlyph(fonts[0]) then v.mark = M.MARK_UTF8; M.stats.marks = M.stats.marks + 1 else v.mark = nil end
  return true
end

return M
