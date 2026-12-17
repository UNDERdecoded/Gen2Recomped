-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE SUMMARY'S TYPE PICTURES (front round 6). The summary's info page (window
-- 0x54, element callback 0x8009567C: elements 0x13B / 0x13C = the first type /
-- the second type when it differs) and the moves page (window 0x56, 0x80094650:
-- each move's type box) draw a PICTURE, not text: the type table's row
-- (0x8035B500, 0x2C bytes) +0x02 u16 is a sprite row (0x8010C46C), drawn into
-- the 79 x 27 element by 0x801040F0 (x 0, y 0 = the element's own corner, the
-- sprite's own size). BattleMode6Import keeps the rows (typePics).
--
-- T.draw(f, W, ui, e, typeId, alpha) -> true when the picture was drawn (callers
-- keep their text otherwise, e.g. on a cache without the v7 import).

local T = {}
T.stats = { drawn = 0, missing = 0 }

function T.sprite(f, typeId)
  local F1 = f and f.cache and require("src.colosseum.front.Front1Import").load(f.cache)
  local pics = F1 and F1.battleMode6 and F1.battleMode6.typePics
  return pics and typeId and pics[typeId] or nil
end

function T.draw(f, W, ui, e, typeId, alpha)
  local s = T.sprite(f, typeId)
  local tex, sp
  if s then tex, sp = W:sprite(s) end
  if not (tex and sp and e) then T.stats.missing = T.stats.missing + 1; T.stats.why = ("type %s sprite %s tex %s"):format(tostring(typeId), tostring(s), tostring(tex)); return false end
  love.graphics.setColor(1, 1, 1, alpha or 1)
  ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, e.x, e.y, sp.w, sp.h)
  love.graphics.setColor(1, 1, 1, 1)
  T.stats.drawn = T.stats.drawn + 1
  return true
end

return T
