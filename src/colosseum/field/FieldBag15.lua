-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE BAG'S ITEM ACTIONS AS THE GAME LISTS THEM (round 15), over FieldBag
-- (installed by FieldPartyActions.install, so it sees the keys first).
--
-- FROM THE GAME'S CODE: window 0x5A's five text boxes (566..570) share one
-- draw callback (start.dol 0x80014C38): it finds its box among the five,
-- takes entry (box - (5 - count)) of a run-time list (12-byte entries:
-- +0 the string, +8 bit 0 = greyed, drawn 0x7F7F7F) - the list is
-- BOTTOM-ALIGNED in the five boxes. The labels are common 305-308 (use,
-- give, toss, cancel; 309 is the
-- prompt).
-- RECONSTRUCTED (the code that builds the list is not read): the list
-- use / give / toss / cancel for an item, give and toss greyed for key
-- items; give puts the item in the chosen POKeMON's hold (the summary's
-- item box), one held item each (the old one goes back to the bag).

local FB15 = {}
FB15.LABELS = { 305, 306, 307, 308 }
FB15.ACTIONS = { "use", "give", "toss", "cancel" }
FB15.PROMPT = 309
FB15.GREY = { 0.5, 0.5, 0.5, 1 }
FB15.KEY_POCKETS = { [5] = true, [6] = true }

local A = { ["return"] = true, space = true, z = true, kpenter = true }
local Bk = { escape = true, backspace = true, x = true }

function FB15.entries(bag, item)
  local it = bag:item(item)
  local key = it and FB15.KEY_POCKETS[it.b]
  local out = {}
  for k, id in ipairs(FB15.LABELS) do
    local what = FB15.ACTIONS[k]
    out[k] = { what = what, msg = id, grey = key and (what == "give" or what == "toss") or false }
  end
  return out
end

function FB15.install(B)
  local oKey = B.keypressed
  function B:keypressed(key)
    local u = self.ui
    if u and u.kind == "action" and u.item then
      local list = FB15.entries(self, u.item)
      local n = #list
      u.sel = math.max(1, math.min(n, u.sel or 1))
      if key == "up" then u.sel = (u.sel - 2) % n + 1; return true end
      if key == "down" then u.sel = u.sel % n + 1; return true end
      if Bk[key] then self.ui = u.back; return true end
      if A[key] then
        local e = list[u.sel]
        if e.grey then u.note = "That can't be done."; return true end
        if e.what == "use" then
          if not self:use(u.item) then local note = u.note; self.ui = u.back; self.ui.note = note end
        elseif e.what == "give" then
          self.ui = { kind = "party", sel = 1, give = u.item, back = u.back }
        elseif e.what == "toss" then
          local shop = self:shop()
          if shop then shop:add(u.item, -1); self.stats.tossed = self.stats.tossed + 1 end
          self.ui = u.back
          self.ui.note = "Threw away one."
        else
          self.ui = u.back
        end
        self.stats.actions15 = (self.stats.actions15 or 0) + 1
        return true
      end
      return true
    end
    if u and u.kind == "party" and u.give and A[key] then
      local party = self:party()
      local m = party[u.sel]
      if m then
        local shop = self:shop()
        if shop and (shop.st.bag[u.give] or 0) > 0 then
          if m.item and m.item > 0 then shop:add(m.item, 1) end
          shop:add(u.give, -1)
          m.item = u.give
          self.stats.given = (self.stats.given or 0) + 1
          local it = self:item(u.give)
          u.note = ("%s holds %s."):format(m.name or "?", it and self:common(it.n, "it") or "it")
        end
        u.give = nil
        return true
      end
    end
    return oKey(self, key)
  end
end

return FB15
