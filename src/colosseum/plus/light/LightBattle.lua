-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LIGHT round 1: THE LIGHT LAYER IN BATTLE (COLOSSEUM_PLUS.md 7.5 / 7.8).
--
-- Installed once a + run starts (LightField.install); every wrapper below acts only on battlers this module
-- MARKED (m.lightTier), and only BA.new / ColoLink.startBattle mark: in a + run the player's members with a
-- Light record (never a foe: original foes never have Light POKeMON or Light moves), in a link battle the
-- packets' Light blocks when ColoLight9.battleLight says both sides run the layer (R7: on between + players,
-- off with a "classic" room rule, OFF for both sides against a vanilla Colosseum or a Gen 3 peer).
-- A vanilla run never marks anything, so every wrapper passes straight through.
--   * the stat bonus: LIGHT +5 %, RADIANT +10 % on every stat but HP, for the battle only (taken off again
--     before Stats47's write-back stores the record, put back after a level-up's recompute);
--   * LIGHT MOVES: + rows 0x210.. in the battle data (each a copy of the disc move it borrows the sequence
--     of, by reference); typeless; x2 and "super effective" against a Shadow POKeMON, neutral otherwise;
--     never knock out a Shadow POKeMON (they stop at 1 HP); KINDLE / HALO GUARD / CLEAR SKY's own effects;
--   * LIGHT BURST (once per battle per POKeMON): a heavy hit or the partner's faint; +1 to every stat stage
--     and no misses for 2 turns (LIGHT) / 3 turns (RADIANT: Light moves x1.5, a CALL snaps adjacent foe
--     Shadows out of Hyper Mode);
--   * the gold aura (LightFx, drawn over the 3D scene, opposite the Shadow aura) and the Burst's flare;
--   * after the battle (LightField.afterBattle): Glow, wins, the faint loss.

local Rules = require("src.colosseum.plus.light.LightRules")

local M = {}
M.stats = { battles = 0, marked = 0, bursts = 0, lightHits = 0, capped = 0, kindles = 0, halos = 0, haloBlocks = 0,
  clears = 0, snaps = 0, rows = 0, links = 0, linkOff = 0 }
M.TEXT_PREFIX = "light_"
M.fights = setmetatable({}, { __mode = "k" })

local function log(fmt, ...) local a = { ... }; pcall(function() require("src.core.Logger").info("colosseum+ light: " .. fmt, unpack(a)) end) end

-- ---- the move rows -------------------------------------------------------------------------------
function M.row(def, base, D)
  D = D or Rules.data()
  local r = {}
  for k, v in pairs(base or {}) do r[k] = v end
  r.type, r.power, r.acc, r.pp = D.lightType, def.power, def.acc, def.pp
  r.effect, r.chance, r.pri = def.power > 0 and 0 or (base and base.effect or 0), 0, 0
  r.name = "plus:move:" .. def.id
  r.plus, r.light, r.lightFx, r.lightCat, r.borrowed = def.id, def.tier or 1, def.fx, def.cat, def.anim
  if def.id == "dawn_wave" then r.target = 4 end -- both foes (R.TARGET.FOES)
  if def.fx then r.target = 5 end -- self (the effect picks its own targets)
  if def.id == "gleam_rush" or def.id == "opal_lance" then r.target = 0 end
  r.lightNoMiss = def.noMiss or nil -- LIGHT r2: OPAL LANCE never misses
  return r
end

function M.installRows(d)
  if not (d and d.battle and d.battle.moves) or d.battle.moves._lightMoves then return false end
  local D = Rules.data()
  for _, def in ipairs(D.moves) do
    d.battle.moves[def.num] = M.row(def, d.battle.moves[def.anim], D)
    if d.common then d.common["plus:move:" .. def.id] = def.name end
    M.stats.rows = M.stats.rows + 1
    pcall(function() require("src.colosseum.plus.PlusMoves").NUM[def.id] = def.num end)
  end
  d.battle.moves._lightMoves = true
  if d.fight then M.fights[d.fight] = true end
  return true
end

-- ---- texts (the battle's fight table takes string ids: the + lines, preformatted) -----------------
function M.say(b, ev, s)
  b.lightTexts = b.lightTexts or {}
  b.lightN = (b.lightN or 0) + 1
  local id = M.TEXT_PREFIX .. tostring(b.lightN) .. "_" .. tostring(b.lightSerial or 0)
  b.lightTexts[id] = require("src.colosseum.PlayerName").fix(s) -- myname1
  local tbl = b.lightFight
  if tbl then rawset(tbl, id, s) end
  for t in pairs(M.fights) do rawset(t, id, s) end -- (a link battle's text proxy falls through to the data's table)
  ev[#ev + 1] = { t = "msg", id = id, light = true }
end

local function nm(m) return tostring(m and m.name or "?") end

-- ---- marking -------------------------------------------------------------------------------------
-- a battler gets its tier (and the stat bonus) from its record
function M.mark(m, tier, b)
  if not m or (tier or 0) < 1 then return false end
  m.lightTier = tier
  m.lightB = b
  if m.stats then
    m.lightBase = m.stats
    m.stats = Rules.boost(m.stats, tier)
  end
  M.stats.marked = M.stats.marked + 1
  return true
end

-- every battler of a Light battle knows its battle (R.fainted gets no battle: the partner's Burst)
function M.bind(b)
  for k = 1, 2 do for _, m in ipairs(b and b.sides and b.sides[k] and b.sides[k].party or {}) do m.lightB = b end end
end

local function unboost(m) if m.lightBase and m.stats then m.stats = m.lightBase end end
local function reboost(m) if m.lightTier and m.stats then m.lightBase = m.stats; m.stats = Rules.boost(m.stats, m.lightTier) end end

-- a story / + battle in a + run: the player's members with a Light record
function M.markApp(self)
  if not (self and self.b and self.b.sides and self.b.sides[1]) then return 0 end
  if not M.active() then return 0 end
  local n = 0
  for _, m in ipairs(self.b.sides[1].party or {}) do
    local mem = m.src and m.src.member
    local t = mem and Rules.tier(mem) or 0
    if t >= 1 and M.mark(m, t, self.b) then n = n + 1 end
    m.lightTook = nil
  end
  for _, m in ipairs(self.b.sides[1].active or {}) do m.lightTook = true end
  self.b.lightOn = true
  -- LIGHT r2: the trial's ECHO foes, once PlusBattle has put its spec on the app (after BA.new returns)
  local oNext = self.next
  if oNext and not self._lightEchoWrap then
    self._lightEchoWrap = true
    self.next = function(s, ...)
      if not s._lightEchoChk and s.plusSpec then
        s._lightEchoChk = true
        pcall(M.markEcho, s)
        -- LIGHT r2: a wild LIGHT POKeMON's BOND encounter (plus/light/LightBond)
        local okB, on = pcall(require("src.colosseum.plus.light.LightBond").attach, s)
        if okB and on then
          local oHp = s.hpBoxes
          s.hpBoxes = function(s2, W, ui, ...)
            local r = oHp(s2, W, ui, ...)
            pcall(require("src.colosseum.plus.light.LightBond").draw, s2, W, ui)
            return r
          end
        end
      end
      return oNext(s, ...)
    end
  end
  M.bind(self.b)
  self.b.lightSerial = (M.serial or 0) + 1
  M.serial = self.b.lightSerial
  self.b.lightFight = self.ctx and self.ctx.fight
  if n > 0 then M.stats.battles = M.stats.battles + 1; log("battle %s: %d Light battler(s)", tostring(self.id), n) end
  return n
end

-- a link battle (ColoLink.startBattle, both machines): the packets' Light blocks when the layer is on
-- lists = { host entries, guest entries } (entries { member, packet }, in the order of the sides' parties)
function M.markLink(b, on, hostList, guestList)
  if not b then return 0 end
  if not on then M.stats.linkOff = M.stats.linkOff + 1; b.lightOn = false; return 0 end
  local n = 0
  for k, list in ipairs({ hostList or {}, guestList or {} }) do
    local side = b.sides[k]
    for i, e in ipairs(list) do
      local m = side and side.party[i]
      local lx = e.packet and e.packet.lx
      local t = type(lx) == "table" and tonumber(lx.t) or 0
      if m and t >= 1 then
        M.mark(m, math.min(3, t), b) -- LIGHT r2: IRIDESCENT on the wire too (R7)
        -- the wire carries the ORDINARY moves: the Light moves go back into their slots for this battle
        for _, s in ipairs(type(lx.sw) == "table" and lx.sw or {}) do
          local mv = b.data and b.data.moves and b.data.moves[s.l]
          local slot = m.moves[s.s]
          if mv and slot and slot.id == s.o then slot.id, slot.pp, slot.max = s.l, mv.pp, mv.pp end
        end
        n = n + 1
      end
    end
  end
  b.lightOn = true
  M.bind(b)
  M.stats.links = M.stats.links + 1
  return n
end

-- LIGHT r2: the IRIDESCENT trial's ECHO foes (+ trainers "light.echo*"): Shadow POKeMON the Relic Circle shows - they
-- fight as Shadows (a disc Shadow row's id BY REFERENCE for the aura / Hyper Mode rows) but are never snagged (no member
-- is ever made: the ball is refused with a line)
function M.markEcho(self)
  local spec = self.plusSpec
  if not (spec and type(spec.ref) == "string" and spec.ref:find("^light%.echo")) then return 0 end
  local d19 = require("src.colosseum.battle.Battle19").data(self.f)
  local id
  for k in pairs(d19 and d19.shadow or {}) do if type(k) == "number" and k < 1024 and (not id or k < id) then id = k end end
  if not id then return 0 end
  local n = 0
  for _, m in ipairs(self.b.sides[2].party or {}) do m.shadowId, m.lightEcho = id, true; n = n + 1 end
  self.b.lightEchoes = n
  return n
end

function M.active()
  local ok, Save = pcall(require, "src.colosseum.plus.PlusSave")
  return ok and Save.activeDir() ~= nil
end

-- ---- the Burst ----------------------------------------------------------------------------------
M.BURST_NAME = { [1] = "LIGHT BURST", [2] = "RADIANT BURST", [3] = "IRIDESCENT BURST" }
function M.startBurst(b, m, ev, why)
  if not m or (m.lightTier or 0) < 1 or (m.hp or 0) <= 0 or (m.lightBurst or 0) > 0 then return false end
  local D = Rules.data()
  -- LIGHT r2: IRIDESCENT may burst twice in one battle (LightData.burst.uses)
  if m.lightBurstUsed and (m.lightBurstCount or 1) >= Rules.burstUses(m.lightTier, D) then return false end
  m.lightBurstUsed = true
  m.lightBurstCount = (m.lightBurstCount or 0) + 1
  m.lightBurst = Rules.burstTurns(m.lightTier, D)
  m.lightBurstStages = {}
  ev[#ev + 1] = { t = "lightburst", mon = m, tier = m.lightTier }
  M.say(b, ev, ("%s's heart blazes with light!"):format(nm(m)))
  M.say(b, ev, ("%s! %s shines for %d turns!"):format(M.BURST_NAME[math.min(3, m.lightTier)] or "LIGHT BURST", nm(m), m.lightBurst))
  for _, k in ipairs({ "atk", "def", "spa", "spd", "spe" }) do
    local cur = m.stages[k] or 0
    local v = math.min(6, cur + D.burst.stages)
    m.lightBurstStages[k] = v - cur
    m.stages[k] = v
  end
  M.stats.bursts = M.stats.bursts + 1
  log("%s: %s (%s, #%d)", nm(m), M.BURST_NAME[math.min(3, m.lightTier)] or "?", tostring(why), m.lightBurstCount)
  return true
end

function M.endBurst(b, m, ev)
  m.lightBurst = nil
  for k, n in pairs(m.lightBurstStages or {}) do m.stages[k] = math.max(-6, (m.stages[k] or 0) - n) end
  m.lightBurstStages = nil
  if (m.hp or 0) > 0 then M.say(b, ev, ("%s's light settles."):format(nm(m))) end
  ev[#ev + 1] = { t = "lightburst", mon = m, off = true }
end

-- ---- the rules' wrappers -----------------------------------------------------------------------
function M.installRules()
  local R = require("src.colosseum.battle.BattleRules")
  if R._light1 then return end
  R._light1 = true
  local D = Rules.data()

  local oCat = R.category
  R.category = function(b, mv)
    if mv and mv.lightCat then return mv.lightCat == "special" and R.SPECIAL or R.PHYSICAL end
    return oCat(b, mv)
  end

  local oDamage = R.damage
  R.damage = function(b, att, def, mv, o)
    local d, eff, crit = oDamage(b, att, def, mv, o)
    if mv and mv.light and att ~= def and b and b.lightOn then
      M.stats.lightHits = M.stats.lightHits + 1
      local before = d
      d, eff = Rules.lightDamage(d, eff, def, (att.lightBurst or 0) > 0 and (att.lightTier or 0) >= 2, D)
      if def and def.shadowId and before and d < before * D.shadowFactor then M.stats.capped = M.stats.capped + 1 end
      -- groudon1 (user 2026-12-18): a Light hit that leaves a Shadow at its cap marks it (set in R.hurt once it holds)
      if def and def.shadowId and def ~= att and (def.hp or 0) > 1 and (d or 0) >= def.hp - 1 then def.lightCapPend = true end
    end
    -- groudon1: a battler hitting ITSELF (confusion, Hyper Mode's "attacked itself"): the next hurt on it is self-inflicted
    if def and att == def then def.lightSelf = true end
    -- HALO GUARD: a hit on the guarded battler does nothing this turn
    if def and b and def.lightHalo == b.turn and att and att.side ~= def.side and (d or 0) > 0 then
      d = 0
      def.lightHaloHit = att
    end
    return d, eff, crit
  end

  local oHits = R.hits
  R.hits = function(b, att, def, mv)
    if att and (att.lightBurst or 0) > 0 and D.burst.noMiss then return true end
    if mv and mv.lightNoMiss and b and b.lightOn then return true end -- LIGHT r2: OPAL LANCE
    if def and b and def.lightHalo == b.turn and att and att.side ~= def.side then return true end -- the guard answers, not a miss
    return oHits(b, att, def, mv)
  end

  local oHurt = R.hurt
  R.hurt = function(b, m, d, ev, later)
    -- groudon1 (user 2026-12-18): once a Light move left a Shadow at its capped HP, its OWN damage (recoil of its Shadow
    -- moves, SHADOW HALF / END on itself, Hyper Mode or confusion hitting itself, Struggle) clamps at that HP for the rest
    -- of the battle; the line and the motion still play. Damage from the other side follows the Light rules as before.
    if m then
      local selfHit = m.lightSelf or (b and b.lightActor == m)
      m.lightSelf = nil
      if selfHit and m.lightCapped and (m.hp or 0) > 0 and (d or 0) > 0 then
        local keep = math.max(0, math.min(d, m.hp - m.lightCapped))
        if keep < d then M.stats.selfHeld = (M.stats.selfHeld or 0) + 1; M.lastSelfHeld = { name = m.name, d = d, kept = keep, hp = m.hp } end
        d = keep
      end
    end
    local from = m and m.hp
    -- HALO GUARD blocked it (R.damage gave 0): the line, the heart loss of a Shadow attacker
    if m and m.lightHaloHit and (d or 0) <= 0 then
      local att = m.lightHaloHit
      m.lightHaloHit = nil
      M.stats.haloBlocks = M.stats.haloBlocks + 1
      M.say(b, ev, ("%s's HALO GUARD held!"):format(nm(m)))
      if att.shadowId then
        att.lightHeartLoss = (att.lightHeartLoss or 0) + 1
        M.say(b, ev, ("The light reached %s's closed heart!"):format(nm(att)))
      end
      return
    end
    oHurt(b, m, d, ev, later)
    if m and m.lightCapPend then
      m.lightCapPend = nil
      if (m.hp or 0) > 0 and m.hp <= 1 and m.shadowId then m.lightCapped = m.hp; M.stats.capMarked = (M.stats.capMarked or 0) + 1 end
    end
    if b and b.lightOn and m and from and Rules.burstOnHit(m, from - (m.hp or 0), D) then M.startBurst(b, m, ev, "heavy hit") end
  end

  local oFainted = R.fainted
  R.fainted = function(m, ev)
    oFainted(m, ev)
    if not m then return end
    m.lightFainted = true
    local b = m.lightB -- every battler of a Light battle holds its battle (M.bind)
    if not (b and b.lightOn and D.burst.partnerFaint and b.sides[m.side]) then return end
    for _, x in ipairs(b.sides[m.side].active or {}) do
      if x ~= m and (x.lightTier or 0) >= 1 and (x.hp or 0) > 0 then M.startBurst(b, x, ev, "partner fainted") end
    end
  end

  local oAct = R.act
  R.act = function(b, a, ev, say)
    local m = a and a.mon
    if b and b.lightOn and m then
      if (m.side == 1 or m.lightTier) and m.lightTook == nil then m.lightTook = true end
      -- KINDLE's calm: a Shadow battler in Hyper Mode may come to its senses before acting
      if m.hyper and (m.lightCalm or 0) > 0 and b.rand(2) == 0 then
        m.hyper = nil
        ev[#ev + 1] = { t = "hyper20", mon = m, on = false }
        M.say(b, ev, ("The warm light calmed %s!"):format(nm(m)))
      end
      local slot = m.moves and m.moves[a.move]
      local mv = slot and b.data.moves[slot.id]
      if mv and mv.lightFx then return M.effect(b, a, m, slot, mv, ev, say) end
    end
    -- groudon1: whose action this is (recoil / self-damage inside it is that battler's own)
    local prev = b and b.lightActor
    if b then b.lightActor = m end
    local r1, r2 = oAct(b, a, ev, say)
    if b then b.lightActor = prev end
    return r1, r2
  end

  local oTurn = R.turn
  R.turn = function(b, actions)
    if b and b.lightOn then
      for k = 1, 2 do for _, m in ipairs(b.sides[k].active or {}) do if m.side == 1 or m.lightTier then m.lightTook = true end end end
    end
    local ev = oTurn(b, actions)
    -- groudon1: the held-at-the-cap mark leaves with the battler (switched out / snagged)
    if b and b.sides then
      for k = 1, 2 do
        local on = {}
        for _, m in ipairs(b.sides[k].active or {}) do on[m] = true end
        for _, m in ipairs(b.sides[k].party or {}) do if m.lightCapped and (not on[m] or m.caught or not m.shadowId) then m.lightCapped = nil end end
      end
    end
    if b and b.lightOn then
      for k = 1, 2 do
        for _, m in ipairs(b.sides[k].party or {}) do
          if (m.lightBurst or 0) > 0 then
            m.lightBurst = m.lightBurst - 1
            if m.lightBurst <= 0 then M.endBurst(b, m, ev) end
          end
          if (m.lightCalm or 0) > 0 then m.lightCalm = m.lightCalm - 1 end
        end
      end
    end
    return ev
  end
end

-- the status Light moves (KINDLE / HALO GUARD / CLEAR SKY)
function M.effect(b, a, m, slot, mv, ev, say)
  local R = require("src.colosseum.battle.BattleRules")
  local D = Rules.data()
  if m.status == "slp" or m.status == "frz" or m.flinch then
    -- asleep / frozen / flinched: the ordinary rules decide (the move then fails as a status move would)
    local oFx = mv.lightFx
    mv.lightFx = nil
    local okA = pcall(R.act, b, a, ev, say)
    mv.lightFx = oFx
    return
  end
  slot.pp = math.max(0, slot.pp - 1)
  ev[#ev + 1] = { t = "msg", id = 30349, vars = { [0x0F] = m, [0x28] = { move = slot.id }, [0x0E] = "!" } }
  ev[#ev + 1] = { t = "motion", mon = m, motion = "special", targets = { m } }
  local own, foe = b.sides[m.side], b.sides[R.foe(m.side)]
  if mv.lightFx == "kindle" then
    M.stats.kindles = M.stats.kindles + 1
    local healed = false
    for _, x in ipairs(own.active or {}) do
      if x ~= m and R.alive(x) and x.hp < x.max then
        R.heal(x, math.max(1, math.floor(x.max / 4)), ev)
        M.say(b, ev, ("%s was warmed by the light!"):format(nm(x)))
        healed = true
      end
    end
    local calmed = false
    for _, x in ipairs(foe.active or {}) do
      if x.shadowId and R.alive(x) then x.lightCalm = D.kindleTurns; calmed = true end
    end
    if calmed then M.say(b, ev, "A gentle glow settles over the Shadow POKeMON!") end
    if not healed and not calmed then say(30279) end
  elseif mv.lightFx == "halo" then
    M.stats.halos = M.stats.halos + 1
    if m.lightHaloLast == b.turn - 1 and b.rand(2) == 0 then say(30279); m.lightHaloLast = nil; return end -- (twice in a row may fail, as PROTECT)
    m.lightHalo, m.lightHaloLast = b.turn, b.turn
    M.say(b, ev, ("A halo of light surrounds %s!"):format(nm(m)))
  elseif mv.lightFx == "clear" then
    M.stats.clears = M.stats.clears + 1
    local any = false
    if b.weather then b.weather = nil; any = true; ev[#ev + 1] = { t = "weather", kind = nil, off = true } end
    if b.shadowField then b.shadowField = nil; any = true end
    if any then M.say(b, ev, "The sky cleared! A soft light shines down.") else say(30279) end
  end
end

-- ---- the app's wrappers (BattleApp) -------------------------------------------------------------
function M.installApp()
  local BA = require("src.colosseum.battle.BattleApp")
  if BA._light1 then return end
  BA._light1 = true
  pcall(function() require("src.colosseum.battle.Stats47").install() end) -- before ours: our wrapper must be outermost
  local B19 = require("src.colosseum.battle.Battle19")
  local oNew = BA.new
  BA.new = function(f, battleId, opts, ...)
    local self, err = oNew(f, battleId, opts, ...)
    if self and self.b then
      pcall(M.installRows, self.d)
      local okM, e = pcall(M.markApp, self)
      if not okM then log("mark failed: %s", tostring(e)) end
      if self.b.lightOn then pcall(require("src.colosseum.plus.light.LightFx").attach, self) end
    end
    return self, err
  end
  -- the record is stored without the bonus; the Glow / wins / faint after the battle
  local oWrite = BA.writeBack
  BA.writeBack = function(self, ...)
    local list = self.b and self.b.sides and self.b.sides[1] and self.b.sides[1].party or {}
    for _, m in ipairs(list) do unboost(m) end
    local r = oWrite(self, ...)
    for _, m in ipairs(list) do reboost(m) end
    if self.b and self.b.lightOn then pcall(require("src.colosseum.plus.light.LightField").afterBattle, self) end
    return r
  end
  local oLevel = B19.levelUp
  if oLevel then
    B19.levelUp = function(self, m, lv)
      if m and m.lightTier then unboost(m) end
      local out = oLevel(self, m, lv)
      if m and m.lightTier then reboost(m) end
      return out
    end
  end
  -- RADIANT BURST: a CALL snaps the adjacent foe Shadows out of Hyper Mode
  local oCall = B19.doCall
  if oCall then
    B19.doCall = function(self, ch, ev)
      local r = oCall(self, ch, ev)
      local m = ch and ch.mon
      local b = self.b
      if b and b.lightOn and m and (m.lightBurst or 0) > 0 and (m.lightTier or 0) >= 2 and Rules.data().burst.radiantCallSnap then
        for _, x in ipairs(b.sides[m.side == 1 and 2 or 1].active or {}) do
          if x.hyper then
            x.hyper = nil
            ev[#ev + 1] = { t = "hyper20", mon = x, on = false }
            M.say(b, ev, ("%s's light reached %s! It came to its senses!"):format(nm(m), nm(x)))
            M.stats.snaps = M.stats.snaps + 1
          end
        end
      end
      return r
    end
  end
  -- LIGHT r2: an ECHO is never snagged
  local oBall = B19.doBall
  if oBall then
    B19.doBall = function(self, ch, ev)
      local m = ch and ch.target
      if m and m.lightEcho and self.b then
        M.say(self.b, ev, ("%s is only an echo of light... It can't be snagged!"):format(nm(m)))
        return
      end
      -- LIGHT r2: a bond encounter - no ball until it chooses Wes (none spent)
      if m and m.lightBond and self.b and not (self.bond and self.bond.joined) then
        M.say(self.b, ev, ("%s fluttered away from the ball. It isn't ready to trust Wes yet."):format(nm(m)))
        return
      end
      return oBall(self, ch, ev)
    end
  end
  -- HALO GUARD's heart loss on a Shadow foe that is then snagged
  local oSnag = B19.snagged
  if oSnag then
    B19.snagged = function(self, m, item)
      oSnag(self, m, item)
      -- LIGHT r2: a snag counts toward IRIDESCENT for every RADIANT member in the party (LightRules.noteShadow)
      local mem0 = self.snaggedList and self.snaggedList[#self.snaggedList]
      if m and m.lightBond then pcall(require("src.colosseum.plus.light.LightBond").onMember, self, mem0) end
      if self.b and self.b.lightOn and m and m.shadowId and not m.lightEcho and not m.lightBond then
        local okF, LFd = pcall(require, "src.colosseum.plus.light.LightField")
        for _, x in ipairs(okF and LFd.partyOf(self.f) or {}) do if Rules.noteShadow(x) then LFd.stats.shadowCredits = (LFd.stats.shadowCredits or 0) + 1 end end
      end
      local mem = self.snaggedList and self.snaggedList[#self.snaggedList]
      if mem and m and (m.lightHeartLoss or 0) > 0 and mem.shadow then
        local pts = m.heartPts or (mem.heart and math.floor(mem.heart / 100)) or 0
        local full = (pts or 0) * 100
        if mem.heart and full > 0 then
          mem.heart = math.max(0, mem.heart - math.floor(full * Rules.data().haloHeart * m.lightHeartLoss))
          pcall(require("src.colosseum.plus.light.LightField").clampSeals, self.f)
          log("snagged %s keeps %d HALO GUARD heart losses", nm(m), m.lightHeartLoss)
        end
      end
    end
  end
end

function M.install()
  M.installRules()
  M.installApp()
end

return M
