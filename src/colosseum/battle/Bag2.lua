-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE BAG IN BATTLE IS THE FIELD'S BAG (front round 2, user bug d), over battle/Battle19's
-- reconstructed list (installed by front/FrontBattle; Battle19 is not edited).
--
-- FROM THE GAME'S CODE (start.dol, USA): the battle's ITEMS command (0x80263BC8 ->
-- 0x80264488) calls 0x80018F88(1, &pocket, battler): mode r13 - 0x6540 = 1, the battler
-- r13 - 0x652C, the pocket it opens on = the caller's remembered pocket (0..4, else 0;
-- written back on leaving), scene 0x38F = pocket_menu - the SAME bag as the field's
-- (native 16: windows 0x59 the bag, 0x5A the item's actions). It returns the chosen item
-- (r13 - 0x6530; 0 = none). The action list is the pocket row's (0x80266918, 0x4C bytes)
-- + 0x24 + mode * 8 (0x80017CB8), i.e. the BATTLE list at + 0x2C / + 0x30: on the USA
-- disc USE / CANCEL for the items, balls and berries pockets and CANCEL alone for the TM
-- and key item pockets (Front1Import reads the table into the cache: doc.pockets).
-- What USE then does in battle (the target, the ball throw) stays Battle19's: the chosen
-- item is handed to its own USE path (a heal item asks for the POKeMON on its party page,
-- a ball picks the foe). Sounds: window 0x59's / 0x5A's own sound sets (BattleApp:sound).
-- RECONSTRUCTED: the pocket remembered per battle (the game keeps it in the caller's
-- word: per battler, not read), an item the battle cannot use (no HP to restore, not a
-- ball) answers with Battle19's note.

local Bag2 = {}
Bag2.OFF = false
Bag2.WIN_BAG, Bag2.WIN_ACTION = 0x59, 0x5A
Bag2.USE, Bag2.CANCEL = 305, 308
Bag2.stats = { opened = 0, used = 0, draws = 0 }

local A = { ["return"] = true, space = true, z = true, kpenter = true }
local Bk = { escape = true, backspace = true, x = true }

-- the battle action list of a field-bag tab (pocket_menu's title 11001 + tab - 1), from the cache's table
function Bag2.actions(doc, tab)
  local want = 11000 + tab
  for _, row in ipairs(doc and doc.pockets or {}) do
    if row.title == want and row.battle and #row.battle > 0 then
      local out = {}
      for _, e in ipairs(row.battle) do out[#out + 1] = { msg = e.msg, what = e.msg == Bag2.USE and "use" or (e.msg == Bag2.CANCEL and "cancel" or "other"), grey = false } end
      return out
    end
  end
  return { { msg = Bag2.USE, what = "use", grey = false }, { msg = Bag2.CANCEL, what = "cancel", grey = false } }
end

local function frontDoc(f) return f and f.cache and require("src.colosseum.front.Front1Import").load(f.cache) or nil end

-- a field bag object for this battle (the field's windows, its tab memory)
function Bag2.bag(self)
  if self._bag2 == nil then
    local ok, B = pcall(require, "src.colosseum.field.FieldBag")
    self._bag2 = ok and B.new(self.f) or false
    if self._bag2 then self._bag2.battle = self end
  end
  return self._bag2 or nil
end

function Bag2.open(self, c)
  local bag = Bag2.bag(self)
  if not bag then return false end
  self._bag2Tab = self._bag2Tab or 1
  bag.ui = { kind = "bag", tab = self._bag2Tab, sel = 1 }
  c.bag2 = bag
  Bag2.stats.opened = Bag2.stats.opened + 1
  self:sound(Bag2.WIN_BAG, "open")
  return true
end

local function wrap(i, n) return n > 0 and ((i - 1) % n + 1) or 1 end

-- keys while the bag is up (the field bag's own rules: left / right the pocket, up / down the row
-- incl. CANCEL, A the action window, B back)
function Bag2.key(self, c, key)
  local bag = c.bag2
  local u = bag.ui
  local up, down = key == "up" or key == "w", key == "down" or key == "s"
  local left, right = key == "left" or key == "a", key == "right" or key == "d"
  if u.kind == "bag" then
    local list = bag:tabItems(u.tab)
    if left or right then u.tab, u.sel = wrap(u.tab + (right and 1 or -1), 5), 1; self._bag2Tab = u.tab; u.note = nil; self:sound(Bag2.WIN_BAG, "move")
    elseif up or down then u.sel = wrap(u.sel + (down and 1 or -1), #list + 1); u.note = nil; self:sound(Bag2.WIN_BAG, "move")
    elseif Bk[key] or (A[key] and u.sel > #list) then
      self:sound(Bag2.WIN_BAG, "cancel")
      c.bag2, c.stage, c.sel = nil, "cmd", 2
    elseif A[key] then
      self:sound(Bag2.WIN_BAG, "decide")
      bag.ui = { kind = "action", item = list[u.sel], sel = 1, back = u, battle = Bag2.actions(frontDoc(self.f), u.tab) }
    end
    return true
  end
  if u.kind == "action" then
    local n = #u.battle
    if up or down then u.sel = wrap(u.sel + (down and 1 or -1), n); self:sound(Bag2.WIN_ACTION, "move")
    elseif Bk[key] then bag.ui = u.back; self:sound(Bag2.WIN_ACTION, "cancel")
    elseif A[key] then
      local e = u.battle[u.sel]
      if not e or e.what ~= "use" then bag.ui = u.back; self:sound(Bag2.WIN_ACTION, "cancel"); return true end
      -- USE: Battle19's own path for this one item (its list holds the usable ones)
      local M = require("src.colosseum.battle.Battle19")
      local usable = M.bagItems(self)
      local ok = false
      for _, id in ipairs(usable) do if id == u.item then ok = true end end
      if not ok then
        bag.ui = u.back
        bag.ui.note = "It won't have any effect."
        self:sound(Bag2.WIN_ACTION, "cancel")
        return true
      end
      Bag2.stats.used = Bag2.stats.used + 1
      c.bag2 = nil
      c.stage, c.items, c.sel, c.fromBag2 = "bag", { u.item }, 1, true
      Bag2.using = true
      local okU, r = pcall(Bag2.orig.menuKey, self, "return")
      Bag2.using = false
      if not okU then error(r, 0) end
      return r
    end
    return true
  end
  return true
end

function Bag2.install()
  if Bag2.installed or Bag2.OFF then return end
  local okM, M = pcall(require, "src.colosseum.battle.Battle19")
  local okA, BA = pcall(require, "src.colosseum.battle.BattleApp")
  if not (okM and okA and M.menuKey and M.drawBag) then return end
  Bag2.installed = true
  Bag2.orig = { menuKey = M.menuKey, drawBag = M.drawBag, draw = BA.draw }
  M.menuKey = function(self, key)
    local c = self.cmd
    if c and c.stage == "bag" and not c.bag2 and not Bag2.using then Bag2.open(self, c) end
    if c and c.stage == "bag" and c.bag2 then return Bag2.key(self, c, key) end
    return Bag2.orig.menuKey(self, key)
  end
  M.drawBag = function(self, W, ui, c)
    -- the command's stage became "bag": the field bag takes over from the next frame
    local cc = self.cmd
    if cc and cc.stage == "bag" and not cc.bag2 and not Bag2.using then Bag2.open(self, cc) end
    if cc and cc.bag2 and (c == cc) then return end
    if cc and cc.stage == "btarget" and cc.fromBag2 then return end -- the game's bag is gone once a ball is chosen
    return Bag2.orig.drawBag(self, W, ui, c)
  end
  -- the field bag draws itself (its windows, its own ui pass) over the battle
  local oDraw = BA.draw
  BA.draw = function(self, L, ...)
    local r = oDraw(self, L, ...)
    local c = self.cmd
    if c and c.stage == "bag" and c.bag2 and self.phase == "command" then
      -- the action window lists the BATTLE list (FieldBagWindows asks FieldBag15.entries for it)
      local FB15 = require("src.colosseum.field.FieldBag15")
      local oE = FB15.entries
      local u = c.bag2.ui
      if u and u.kind == "action" and u.battle then FB15.entries = function() return u.battle end end
      local ok, err = pcall(c.bag2.draw, c.bag2, L)
      FB15.entries = oE
      Bag2.stats.draws = Bag2.stats.draws + 1
      if not ok then Bag2.stats.lastError = err end
    end
    return r
  end
end

return Bag2
