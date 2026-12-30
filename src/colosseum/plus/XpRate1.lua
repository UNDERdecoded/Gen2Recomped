-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- HEART OF ORRE EXP RATE (CPLUS-XPRATE-1, user 2026-12-28: "the progression could be adjusted you seem to level up
-- really quick"). -- cpxp1
--
-- What made it quick: (1) every faint pays through Battle19.expEvents, which always adds the TRAINER bonus (x1.5) - right
-- for the disc (it has no wild POKeMON), wrong for Heart of Orre's wild ones; (2) Heart of Orre adds far more battles than
-- the original story has, all at the full rate, with nothing that slows a team already above its foes.
--
-- NORMAL (the default), per POKeMON and per foe; d = its level - the foe's level:
--   * a wild foe pays without the trainer bonus (the Gen 3 rule);
--   * the original story's own battles pay the original EXP up to FREE levels above the foe;
--   * the added battles pay ADDED of the EXP at the foe's level or above, rising to all of it CATCHUP levels below, so a
--     team (or a new member) that is behind catches up as fast as before;
--   * above the foe's level the EXP falls by FALL per level, down to FLOOR.
-- FAST (the old rate) = everything as it was. OPTIONS > TEXT & GAMEPLAY > EXP RATE (ColoOptionsSettings `xpRate`), read at
-- every faint. Levels already gained are never touched. A Shadow POKeMON's kept-back EXP (member.storedExp) follows the
-- same rule when it is stored and is paid out in full at the purification (field/Relic29, untouched).
--
-- Plain Colosseum and XD: untouched (install() runs from a Heart of Orre session or a co-op battle that carries a stamp;
-- without a live session or a stamp the wrapper hands the events through).
--
-- CO-OP: both games work out both players' EXP and the host's numbers win, so both must use the OWNER's rate: co_join /
-- co_go carry each player's rate and the POKeMON are stamped (mon.xpRate1). A side that sends none (plain Colosseum, an
-- older version) is FAST = the original numbers; a host that sends none makes the whole battle FAST.

local M = {}
M.ENABLED = os.getenv("CPXP1") ~= "0" -- the switch (env CPXP1=0 = the old rate everywhere, whatever the option says)
M.FREE = 1        -- story battles: levels above the foe that still pay in full
M.ADDED = 0.6     -- added battles: the share paid at the foe's level
M.CATCHUP = 4     -- added battles: this many levels below the foe = the full EXP
M.FALL = 0.15     -- lost per level above
M.FLOOR = 0.1
M.SYN_BATTLE = 60000 -- PlusBattle.SYN.battle: an added battle's id
M.stats = { events = 0, scaled = 0, before = 0, after = 0 }

-- pure: the factor for a POKeMON of level `lv` against a foe of level `foeLv`; kind = "story" | "added" | "wild"
function M.factor(kind, lv, foeLv)
  local d = (lv or 1) - (foeLv or 1)
  local f
  if kind == "story" then
    f = 1 - M.FALL * math.max(0, d - M.FREE)
  elseif d <= 0 then
    f = M.ADDED + (1 - M.ADDED) * math.min(1, -d / M.CATCHUP)
  else
    f = M.ADDED * (1 - M.FALL * d)
  end
  return math.max(M.FLOOR, math.min(1, f))
end

-- pure: the EXP paid for `amount` (what the battle code worked out, trainer bonus included)
function M.scale(rate, kind, lv, foeLv, amount)
  if rate ~= "normal" then return amount end
  local x = amount
  if kind == "wild" then x = x / 1.5 end
  return math.max(1, math.floor(x * M.factor(kind, lv, foeLv) + 1e-6))
end

function M.live()
  local PB = package.loaded["src.colosseum.plus.PlusBoot"]
  return PB and PB.active ~= nil or false
end

-- this player's rate: "normal" | "fast"; nil outside Heart of Orre
function M.mine()
  if not M.live() then return nil end
  if not M.ENABLED then return "fast" end
  local ok, v = pcall(function()
    local S = require("src.colosseum.ColoOptionsSettings")
    return S.get(S.load(), "xpRate")
  end)
  return ok and v == "fast" and "fast" or "normal"
end

function M.kind(battle)
  local spec = battle and battle.plusSpec
  if spec then return spec.kind == "wild" and "wild" or "added" end
  return (tonumber(battle and battle.id) or 0) >= M.SYN_BATTLE and "added" or "story"
end

-- the rate for one of side 1's POKeMON
function M.rateOf(battle, mon)
  if battle and battle.coop then return mon and mon.xpRate1 or "fast" end
  return M.mine() or "fast"
end

-- co-op: rates = { [1] = the host's, [2] = the partner's }
function M.stamp(battle, hostRate, mateRate)
  local ok = (hostRate == "normal" or hostRate == "fast")
  for _, m in ipairs(battle and battle.b and battle.b.sides[1].party or {}) do
    local r = "fast"
    if ok then r = (m.coopOwner == 2 and mateRate or m.coopOwner ~= 2 and hostRate) or "fast" end
    m.xpRate1 = r == "normal" and "normal" or "fast"
  end
  if ok then M.wrap() end
end

local function member(m) return m and m.src and m.src.member end

-- a Heart of Orre session: the EXP code is wrapped when the first battle opens. By then the story rounds have put theirs
-- in, in their own order (Battle20's Shadow share, Ev49, Held50), and this one has to be the outermost.
function M.install()
  if M.installed then return true end
  local ok, BA = pcall(require, "src.colosseum.battle.BattleApp")
  if not (ok and type(BA) == "table" and BA.new) then return false end
  M.installed = true
  local oNew = BA.new
  BA.new = function(...)
    if M.live() then pcall(M.wrap) end
    return oNew(...)
  end
  return true
end

function M.wrap()
  if M.wrapped then return true end
  local ok, B19 = pcall(require, "src.colosseum.battle.Battle19")
  if not (ok and type(B19) == "table" and B19.expEvents) then return false end
  -- the held items' split (EXP. SHARE / LUCKY EGG) works the amounts out again: it has to be inside this wrapper
  if not B19._held50 then pcall(function() require("src.colosseum.battle.Held50").installExp() end) end
  M.wrapped = true
  local oExp = B19.expEvents
  B19.expEvents = function(self, foe, ...)
    local stored = {}
    local party = self and self.b and self.b.sides[1].party or {}
    for _, m in ipairs(party) do
      local mem = m.heartPts and member(m)
      if mem then stored[m] = mem.storedExp or 0 end
    end
    local out = oExp(self, foe, ...)
    local okA, why = pcall(function()
      if not foe then return end
      local kind = M.kind(self)
      local function pay(m, amount)
        local x = M.scale(M.rateOf(self, m), kind, m.level, foe.level, amount)
        M.stats.events = M.stats.events + 1
        if x ~= amount then M.stats.scaled = M.stats.scaled + 1 end
        M.stats.before, M.stats.after = M.stats.before + amount, M.stats.after + x
        return x
      end
      for _, e in ipairs(out) do
        if e.t == "exp19" and e.mon and e.amount then e.amount = pay(e.mon, e.amount) end
      end
      for m, was in pairs(stored) do -- a Shadow POKeMON's kept-back EXP (Battle20 has just added it)
        local mem = member(m)
        local add = (mem.storedExp or 0) - was
        if add > 0 then mem.storedExp = was + pay(m, add) end
      end
    end)
    if not okA then M.lastError = tostring(why) end
    return out
  end
  return true
end

return M
