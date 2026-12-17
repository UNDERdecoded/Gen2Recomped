-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 45: THE SCENTS FROM THE FIELD BAG (heart action 4), over field/FieldBag
-- (installed by field/Round45; FieldBag is not edited).
--
-- FROM THE GAME'S CODE (start.dol, USA): the scent handler 0x80022B3C (the item
-- use table 0x802E2494), on the party member picked in the bag:
--   * no effect unless the member is a valid POKeMON (0x80123FBC) and the item is
--     one of the three rows of its table (Round45Import: item, "used" line,
--     "opened" line);
--   * lines: the row's "used" line (var 0x2D the item, 0x32 the member's name),
--     the member's cry (the port: none), line 15095; when the member is in
--     Hyper Mode (member flag 0x3E, 0x80121ADC) the flag is cleared (0x80121B4C)
--     and line 17015 shows;
--   * when counter / 100 > 0.0 (0x8011FC14): the heart change with action 4 and
--     the item (0x8011F910: d x the item row's +0x18 for a pocket-6 item;
--     field/Heart44.change with that factor), then the row's "opened" line.
-- The item kind of a scent is its pocket byte 6 (the item row's byte 0 seen by
-- 0x80144014; the port's item rows keep it as .b, the factor +0x18 as .v).
-- RECONSTRUCTED: the scent is taken from the bag (the handler's caller is not
-- read); the screen-flash wait (0x800F78A4, 60 + 96 frames) is not played; the
-- lines show on the bag's note line, joined.
--
-- No game data here.

local M = {}
M.ENABLED = true
M.POCKET = 6
M.TEXT = { DELIGHTED = 15095, SENSES = 17015 }
M.stats = { used = 0, opened = 0, calmed = 0 }

local function doc(f)
  if not f then return nil end
  if f._r45 == nil then f._r45 = require("src.colosseum.Round45Import").load(f.cache) or false end
  return f._r45 or nil
end

local function line(bag, id, m, itemName)
  local shop = bag:shop()
  local c = shop and shop:common()
  local s = c and c[id]
  if type(s) ~= "string" then return nil end
  local N = require("src.colosseum.field.FieldNames")
  local names = N.get(bag.f)
  s = s:gsub("\1%+", (names and names.player) or "WES"):gsub("\0012", m.name or ""):gsub("\1%-", itemName or "")
  return (s:gsub("\1%z", " "):gsub("\1.", ""):gsub("[%z\2-\31]", ""))
end

-- pure: the member after a scent (counter, hyper) -> new counter, calmed, opened
function M.apply(d20, m, factor)
  local H = require("src.colosseum.field.Heart44")
  local calmed = m.hyper and true or false
  local before = m.heart or 0
  local opened = false
  if H.f32(before / 100) > 0.0 then
    local nat = m.nature
    if type(nat) ~= "number" or nat > 24 then nat = (m.pid and m.pid % 25) or 0 end -- 0xFF on Shadow rows
    m.heart = H.change(d20, before, nat, 4, factor)
    opened = true
  end
  return calmed, opened, before
end

function M.install()
  if M.installed or not M.ENABLED then return end
  local okB, B = pcall(require, "src.colosseum.field.FieldBag")
  if not (okB and type(B) == "table" and B.use and B.useOn) then return end
  M.installed = true
  local oUse, oUseOn = B.use, B.useOn
  B.use = function(self, id)
    local it = self:item(id)
    if it and it.b == M.POCKET then
      self.ui = { kind = "party", sel = 1, use = id, back = self.ui and self.ui.back or self.ui }
      return true
    end
    return oUse(self, id)
  end
  B.useOn = function(self, id, i)
    local it = self:item(id)
    if not (it and it.b == M.POCKET) then return oUseOn(self, id, i) end
    local m = self:party()[i]
    local d = doc(self.f)
    local row = d and d.scents and d.scents[id]
    if not (m and row and not m.egg) then self:say("It won't have any effect."); return false end
    local shop = self:shop()
    local itemName = shop and shop.itemName and shop:itemName(id) or ""
    local out = {}
    out[#out + 1] = line(self, row.used, m, itemName)
    out[#out + 1] = line(self, M.TEXT.DELIGHTED, m)
    local d20 = require("src.colosseum.battle.Battle20").data(self.f)
    local hadHyper = m.hyper
    m.hyper = nil
    if hadHyper then out[#out + 1] = line(self, M.TEXT.SENSES, m); M.stats.calmed = M.stats.calmed + 1 end
    local _, opened, before = M.apply(d20, m, it.v or 1)
    if opened then out[#out + 1] = line(self, row.opened, m); M.stats.opened = M.stats.opened + 1 end
    if shop then shop:add(id, -1) end
    M.stats.used = M.stats.used + 1
    M.last = { id = id, mon = m.name, before = before, after = m.heart }
    self:say(table.concat(out, " "))
    return true
  end
end

return M
