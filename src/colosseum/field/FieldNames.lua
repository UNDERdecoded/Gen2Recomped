-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- SPEAKER NAMES IN MESSAGES (round 8), for field/FieldEvents.
--
-- The game prints a speaker's name inline ("NAME: ..."): most story lines
-- carry the name as text; the rest use a control code (MsgTable):
--   0x2B  the player's name
--   0x2C  the partner's name (all 217 uses on the disc start a line the
--         partner speaks: as the room's row 0 in Phenac before she joins,
--         as character 101 after)
--   0x59 / U+2031  "the speaker" (trainers before their battle, townspeople):
--         shown as the speaker's name when the speaker is the player or the
--         partner, else left out with its ": " (**unverified**: the game's
--         font may draw a mark there)
-- The player's and the partner's names are the name entry menu's default
-- names (cached from the disc at import: FieldImport, name_entry_menu.lua):
-- the first run of six plain one-word names; the first is the player's
-- default, the fourth the partner's (**unverified**: no partner naming
-- screen was found; the list holds three of each).

local N = {}

N.PATH = "data/generated/colosseum_text/name_entry_menu.lua"
N.FALLBACK_PLAYER, N.FALLBACK_PARTNER = "WES", "?"

-- t: { [id] = text } -> player, partner (or nil)
function N.defaults(t)
  if type(t) ~= "table" then return nil end
  local ids = {}
  for id, s in pairs(t) do if type(id) == "number" and type(s) == "string" then ids[#ids + 1] = id end end
  table.sort(ids)
  local function plain(s) return type(s) == "string" and #s >= 2 and #s <= 10 and s:match("^[A-Z]+$") ~= nil end
  for i = 1, #ids - 5 do
    local ok = true
    for k = 0, 5 do
      if ids[i + k] ~= ids[i] + k or not plain(t[ids[i + k]]) then ok = false; break end
    end
    if ok then return t[ids[i]], t[ids[i + 3]] end
  end
  return nil
end

-- the field's names (loaded once per field)
function N.get(field)
  if field.names then return field.names end
  local names = { player = N.FALLBACK_PLAYER, partner = N.FALLBACK_PARTNER, fromDisc = false }
  local ok, t = pcall(field.cache.loadLua, field.cache, N.PATH)
  local p, q = N.defaults(ok and t or nil)
  if p then names.player, names.partner, names.fromDisc = p, q, true end
  pcall(function() local sv = require("src.colosseum.front.Name60").load(); if sv then names.player = sv.player or names.player; names.partner = sv.partner or names.partner; names.typed = true end end) -- story60: the names typed in the name entry (colosseum_names60.lua)
  field.names = names
  return names
end

-- MsgTable.pages vars for a message: speaker = { scope, id } of native 54
-- (nil: native 7, no speaker); codes = values scripts set (native 132)
function N.vars(field, speaker, codes)
  local names = N.get(field)
  local v = { player = names.player, partner = names.partner, codes = codes }
  if speaker then
    local scope, id = speaker[1], speaker[2]
    if speaker.xdName then v.speaker = speaker.xdName end -- xd5: XD's speaker name (XdFieldScripts.speakerName)
    if scope == 0 and id == 100 then v.speaker = names.player
    elseif scope == 0 and id == 101 then v.speaker = names.partner end
  end
  do local okS, nm = pcall(require("src.colosseum.field.Speaker78").name, field, speaker); if okS and nm then v.speaker59 = nm end end -- story78: variable 0x59 = the row's name once its battle-win flag is set (field/Speaker78)
  do local okM, mk = pcall(require("src.colosseum.field.Speaker78").mark, field); if okM and mk then v.mark = mk end end -- story78: U+2031 is the game font's speech-bubble glyph (drawn when the game's fonts draw the box)
  if field.xd7ui then pcall(require("src.xd.Xd47Talk").vars, field, speaker, v) end -- xd47m: XD's talk boxes keep the speaker mark (message 6002 = U+2031, start.dol font 0's bubble)
  return v
end

return N
