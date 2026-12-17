-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 47: THE PLAYER'S REVIVES AND X ITEMS IN BATTLE. Battle19 listed only
-- the items with an HP amount and the balls (Cure44 added the cures): a
-- REVIVE in the bag said "It won't have any effect." on a fainted member and
-- the X items were not on the battle's USE page at all.
--
-- start.dol: the battle's item kinds (0x802126C4, round 26) sort an item by
-- its EFFECT row for BOTH sides - kind 2 an HP amount (the effect row's
-- +0x04 bit 0x40 = a revive: only on a fainted POKeMON; 254 = half the HP,
-- 255 = all), kind 5 a stat boost (the X items: +n stages on the POKeMON
-- that uses it). The trainers' use is Battle26AI.useful / useItem (round 26);
-- the player's USE now goes through the same two functions.
-- RECONSTRUCTED: the X item goes straight to the POKeMON whose turn it is
-- (no party page, as the Gen 3 games do; not traced in the menu code) and
-- the revive's line is the HP line the trainers' items print.
--
-- No game data here.

local R = require("src.colosseum.battle.BattleRules")
local M = { stats = { listed = 0, revived = 0, boosted = 0, noEffect = 0, direct = 0 } }

local function ai(self)
  local ok, A = pcall(require, "src.colosseum.battle.Battle26AI")
  if not ok then return nil end
  local okD, d = pcall(A.doc, self and self.b or {})
  return okD and d or nil
end

-- a stat-boost item (kind 5) with no HP / cure part
function M.isStat(x)
  if not x or x.rev == 1 or (x.hp or 0) > 0 or (x.cure or 0) > 0 then return false end
  for _, n in pairs(x.st or {}) do if n > 0 then return true end end
  return false
end
function M.isRevive(x) return x and x.rev == 1 and (x.hp or 0) > 0 end

local function shopOf(self) return self.f and self.f.scripts and self.f.scripts.shop end

-- the bag stage's A on an X item: the POKeMON whose turn it is uses it (no party page)
local function direct(self, key, inner)
  local c = self.cmd
  if c and c.stage == "bag" and (key == "return" or key == "z" or key == "space" or key == "kpenter") and c.items then
    local id = c.items[c.sel]
    local d = ai(self)
    if id and d and M.isStat(d[id]) and c.mon then
      M.stats.direct = M.stats.direct + 1
      if self.sound and self.WIN then pcall(self.sound, self, self.WIN.CMD, "decide") end
      self.choices[#self.choices + 1] = { kind = "item", mon = c.mon, item = id, target = c.mon }
      return self:nextChooser()
    end
  end
  return inner(self, key)
end

function M.install()
  local B19 = require("src.colosseum.battle.Battle19")
  if B19._items47 then return end
  B19._items47 = true
  local oBag, oDo, oKey = B19.bagItems, B19.doItem, B19.menuKey
  function B19.bagItems(self)
    local out = oBag(self)
    local d = ai(self)
    local s = shopOf(self)
    if not (d and s and s.st and s.st.bag) then return out end
    local have, held = {}, {}
    for _, id in ipairs(out) do have[id] = true end
    for _, ch in ipairs(self.choices or {}) do if ch.item then held[ch.item] = (held[ch.item] or 0) + 1 end end
    for id, n in pairs(s.st.bag) do
      local x = d[id]
      if not have[id] and (n - (held[id] or 0)) > 0 and (M.isRevive(x) or M.isStat(x)) then
        out[#out + 1] = id
        M.stats.listed = M.stats.listed + 1
      end
    end
    return out
  end
  function B19.doItem(self, ch, ev)
    local d = ai(self)
    local x = d and d[ch.item]
    if not (M.isRevive(x) or M.isStat(x)) then return oDo(self, ch, ev) end
    local s = shopOf(self)
    local m = M.isStat(x) and (ch.mon or ch.target) or ch.target
    if not (s and m) then return end
    local A = require("src.colosseum.battle.Battle26AI")
    if not A.useful(x, m) then ev[#ev + 1] = { t = "msg", id = 30279 }; M.stats.noEffect = M.stats.noEffect + 1; return end
    ev[#ev + 1] = { t = "msg", id = B19.TEXT.USED, vars = { [0x13] = "WES", [0x29] = (s.itemName and s:itemName(ch.item)) or ("ITEM " .. ch.item) } }
    s:add(ch.item, -1)
    B19.stats.items = (B19.stats.items or 0) + 1
    local was = R.alive(m)
    A.useItem(self.b, m, ch.item, ev)
    if M.isRevive(x) and not was and R.alive(m) then
      m.status, m.sleep, m.toxic, m.confused = nil, nil, nil, nil
      m.stages = { atk = 0, def = 0, spa = 0, spd = 0, spe = 0, acc = 0, eva = 0 }
      M.stats.revived = M.stats.revived + 1
    elseif M.isStat(x) then
      M.stats.boosted = M.stats.boosted + 1
    end
  end
  function B19.menuKey(self, key) return direct(self, key, oKey) end
  -- Bag2's USE calls the menu's original key handler: the X item goes straight to the user there too
  local okB, Bag2 = pcall(require, "src.colosseum.battle.Bag2")
  if okB and Bag2.orig and Bag2.orig.menuKey and not Bag2._items47 then
    Bag2._items47 = true
    local inner = Bag2.orig.menuKey
    Bag2.orig.menuKey = function(self, key) return direct(self, key, inner) end
  end
end

return M
