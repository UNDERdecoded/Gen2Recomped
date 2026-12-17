-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 44: THE PLAYER'S STATUS-CURE ITEMS IN BATTLE (FRONT END round 2's
-- report: ANTIDOTE on a poisoned POKeMON said "It won't have any effect.").
-- Battle19 listed only the items with an HP amount and the balls.
--
-- start.dol: an item number's row (0x801440A0) byte +0x04 picks a 16-byte
-- EFFECT row (0x80143A94); the effect row's +0x03 low six bits are the cures
-- (0x20 sleep, 0x10 poison, 0x08 burn, 0x04 freeze, 0x02 paralysis, 0x01
-- confusion: the getters 0x80143878..0x80143940, read by the battle's item
-- kind 0x802126C4 as kind 3), +0x0A the HP amount (kind 2, 255 = all),
-- +0x04 bit 0x40 a revive. The rows are in the cache already
-- (Items26Import: items26.ai[number] = { hp, cure, rev, k }); Battle26AI uses
-- them for the trainers' items. The player's USE now goes through the same
-- rule (Battle26AI.useful: the item must do something to that POKeMON):
-- the cures clear the matching status (and confusion), the HP part heals;
-- a POKeMON it would not help keeps the game's "no effect" line.
-- RECONSTRUCTED: the cure's own message (the line the game prints after a
-- cure was not identified; the port shows the item line and the status
-- mark clearing, as for the trainers' cures).
--
-- No game data here.

local M = {}
M.stats = { listed = 0, cured = 0, healed = 0, noEffect = 0 }

local function band(a, b) local r, bit = 0, 1; while a > 0 and b > 0 do if a % 2 == 1 and b % 2 == 1 then r = r + bit end; a, b, bit = math.floor(a / 2), math.floor(b / 2), bit * 2 end; return r end
M.band = band
M.CURE_BITS = { slp = 0x20, psn = 0x10, tox = 0x10, brn = 0x08, frz = 0x04, par = 0x02 }

local function ai(self)
  local ok, A = pcall(require, "src.colosseum.battle.Battle26AI")
  if not ok then return nil end
  local b = self and self.b or {}
  local okD, d = pcall(A.doc, b)
  return okD and d or nil
end

-- apply an effect row to a POKeMON; returns what happened (pure)
function M.apply(x, m)
  local out = { healed = 0, cured = nil, confusion = false }
  if not (x and m) then return out end
  if (x.hp or 0) > 0 and m.hp and m.max and m.hp > 0 and m.hp < m.max then
    local v = x.hp >= 255 and m.max or x.hp
    local from = m.hp
    m.hp = math.min(m.max, m.hp + v)
    out.healed = m.hp - from
  end
  local cure = x.cure or 0
  if cure > 0 and m.hp and m.hp > 0 then
    local bit = m.status and M.CURE_BITS[m.status]
    if bit and band(cure, bit) > 0 then out.cured = m.status; m.status = nil; m.sleep = nil; m.toxic = nil end
    if m.confused and band(cure, 1) > 0 then m.confused = nil; out.confusion = true end
  end
  return out
end

function M.install()
  local B19 = require("src.colosseum.battle.Battle19")
  if B19._cure44 then return end
  B19._cure44 = true
  local oBag, oDo = B19.bagItems, B19.doItem
  function B19.bagItems(self)
    local out = oBag(self)
    local d = ai(self)
    local s = self.f and self.f.scripts and self.f.scripts.shop
    if not (d and s and s.st and s.st.bag) then return out end
    local have = {}
    for _, id in ipairs(out) do have[id] = true end
    local held = {}
    for _, ch in ipairs(self.choices or {}) do if ch.item then held[ch.item] = (held[ch.item] or 0) + 1 end end
    for id, n in pairs(s.st.bag) do
      local x = d[id]
      if not have[id] and x and (n - (held[id] or 0)) > 0 and (x.cure or 0) > 0 and x.rev ~= 1 then
        out[#out + 1] = id
        M.stats.listed = M.stats.listed + 1
      end
    end
    return out
  end
  function B19.doItem(self, ch, ev)
    local d = ai(self)
    local x = d and d[ch.item]
    if not (x and (x.cure or 0) > 0) then return oDo(self, ch, ev) end
    -- a cure (or a cure + HP: FULL RESTORE): the game's rule through the effect row
    local s = self.f and self.f.scripts and self.f.scripts.shop
    local m = ch.target
    if not (s and m) then return end
    local okU, useful = pcall(function() return require("src.colosseum.battle.Battle26AI").useful(x, m) end)
    if okU and not useful then ev[#ev + 1] = { t = "msg", id = 30279 }; M.stats.noEffect = M.stats.noEffect + 1; return end -- not used up
    ev[#ev + 1] = { t = "msg", id = B19.TEXT.USED, vars = { [0x13] = "WES", [0x29] = (s.itemName and s:itemName(ch.item)) or ("ITEM " .. ch.item) } }
    s:add(ch.item, -1)
    B19.stats.items = (B19.stats.items or 0) + 1
    local from = m.hp
    local r = M.apply(x, m)
    if r.healed > 0 then
      ev[#ev + 1] = { t = "hp", mon = m, from = from, to = m.hp }
      ev[#ev + 1] = { t = "msg", id = B19.TEXT.REGAINED, vars = { [0x10] = m } }
      M.stats.healed = M.stats.healed + 1
    end
    if r.cured or r.confusion then
      ev[#ev + 1] = { t = "status", mon = m }
      M.stats.cured = M.stats.cured + 1
    end
    if r.healed == 0 and not r.cured and not r.confusion then
      ev[#ev + 1] = { t = "msg", id = 30279 }
      M.stats.noEffect = M.stats.noEffect + 1
    end
  end
end

return M
