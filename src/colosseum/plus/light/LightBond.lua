-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LIGHT round 2: THE BOND ENCOUNTER of a wild, naturally LIGHT POKeMON (COLOSSEUM_PLUS.md 7.4).
--
-- A calm wild battle (a + wild spec with `bond = { ... }`) where the aim is NOT to knock it out. A BOND meter (0..100)
-- fills with:
--   * CALL (the battle's own CALL command): it listens;
--   * SHOW: switching in a party member it likes (its liked types in the spec; any other member a little);
--   * holding back: a turn where Wes's POKeMON used a move without power (or did nothing to it);
--   * driving off a Shadow attacker that comes with it (a Shadow foe beside it, knocked out) - when the spec has one;
-- and drops when a damaging move hits the LIGHT POKeMON itself. At a full meter it JOINS ON ITS OWN (the ball is a
-- formality: the battle's own "Gotcha!" line and the snag event put it in the party / PC as an ordinary member, with
-- PlusCatch's + record) as a LIGHT POKeMON (tier 1, 4,500 Glow: wild Light POKeMON start at LIGHT). If it faints or
-- Wes runs, it leaves (the script decides when it comes back). The Snag Machine does not apply: no trainer, nothing
-- to snag - a ball thrown before the meter is full is refused with a line (no ball is spent).
-- Pure rules (M.score / M.apply) for the tests; the battle wrappers act only on a battle whose spec carries `bond`.

local M = {}
M.stats = { battles = 0, calls = 0, shows = 0, holds = 0, hurts = 0, joined = 0, left = 0, drove = 0 }
M.DEFAULT = { call = 34, show = 30, showOther = 10, hold = 20, hurt = -15, drive = 25, max = 100 }

local function log(fmt, ...) local a = { ... }; pcall(function() require("src.core.Logger").info("colosseum+ light bond: " .. fmt, unpack(a)) end) end

-- ---- pure rules ---------------------------------------------------------------------------------
-- one turn's points: act = { call = n, show = { types }, liked = { types }, hold = bool, hurt = bool, drove = n }
function M.score(act, R)
  R = R or M.DEFAULT
  local n = 0
  if (act.call or 0) > 0 then n = n + R.call * act.call end
  if act.show then
    local like = false
    for _, t in ipairs(act.show) do for _, l in ipairs(act.liked or {}) do if t == l then like = true end end end
    n = n + (like and R.show or R.showOther)
  end
  if act.hold then n = n + R.hold end
  if act.hurt then n = n + R.hurt end
  if (act.drove or 0) > 0 then n = n + R.drive * act.drove end
  return n
end
function M.apply(meter, pts, R)
  R = R or M.DEFAULT
  return math.max(0, math.min(R.max, (meter or 0) + pts))
end

-- ---- the battle ----------------------------------------------------------------------------------
local function rules(spec) local b = spec and spec.bond; return b and b.rules or M.DEFAULT end
local function lightOf(self) for _, m in ipairs(self.b.sides[2].party or {}) do if m.lightBond then return m end end end
local function say(self, s)
  local ev = {}
  require("src.colosseum.plus.light.LightBattle").say(self.b, ev, s)
  for _, e in ipairs(ev) do self:push(e) end
end
local function typesOf(self, m) return { m.types and m.types[1], m.types and m.types[2] } end

-- PlusBattle put the spec on the app: a bond battle? (called once from LightBattle's next() wrapper)
function M.attach(self)
  local spec = self.plusSpec
  if spec and not spec.bond and spec.kind == "wild" and spec.ref then
    -- the encounter table's own `bond` (a + script's p.wild(ref) builds its spec from the table: PlusBattle.wildSpec)
    pcall(function()
      local s = require("src.colosseum.plus.light.LightField").session
      local c = s and s.watcher and s.watcher.content
      local t = c and c.encounters and c.encounters[spec.ref]
      if t and t.bond then spec.bond = t.bond end
    end)
  end
  if not (spec and spec.bond and self.b) or self.lightBondOn then return false end
  self.lightBondOn = true
  self.bond = { meter = 0, spec = spec.bond, turn = 0, log = {} }
  local foe = self.b.sides[2].party[1]
  if foe then
    foe.lightBond = true
    -- it IS a LIGHT POKeMON (7.4): the gold aura on its side too (the only foe that ever has one)
    pcall(require("src.colosseum.plus.light.LightBattle").mark, foe, 1, self.b)
  end
  M.stats.battles = M.stats.battles + 1
  -- the turn: read Wes's choices before the rules run, score the turn after
  local oRun = self.runTurn
  self.runTurn = function(s)
    local bd = s.bond
    local act = { liked = bd.spec.liked }
    local before = {}
    local natu = lightOf(s)
    if natu then before.hp = natu.hp end
    for _, ch in ipairs(s.choices or {}) do
      if ch.kind == "call" then act.call = (act.call or 0) + 1
      elseif ch.kind == "switch" then local inM = ch.to; act.show = inM and typesOf(s, inM) or {}
      elseif ch.kind ~= "ball" and ch.kind ~= "item" then
        local slot = ch.mon and ch.mon.moves and ch.mon.moves[ch.move]
        local mv = slot and s.d.battle.moves[slot.id]
        if mv and (mv.power or 0) <= 1 then act.hold = true end
      end
    end
    local shadowsUp = 0
    for _, m in ipairs(s.b.sides[2].active or {}) do if m.shadowId and (m.hp or 0) > 0 then shadowsUp = shadowsUp + 1 end end
    local r = oRun(s)
    if natu and before.hp and (natu.hp or 0) < before.hp then act.hurt = true; act.hold = false end
    local down = 0
    for _, m in ipairs(s.b.sides[2].active or {}) do if m.shadowId and (m.hp or 0) <= 0 then down = down + 1 end end
    act.drove = math.max(0, math.min(shadowsUp, down))
    local pts = M.score(act, rules(s.plusSpec))
    bd.meter = M.apply(bd.meter, pts, rules(s.plusSpec))
    bd.turn = bd.turn + 1
    if act.call then M.stats.calls = M.stats.calls + 1 end
    if act.show then M.stats.shows = M.stats.shows + 1 end
    if act.hold then M.stats.holds = M.stats.holds + 1 end
    if act.hurt then M.stats.hurts = M.stats.hurts + 1 end
    if act.drove > 0 then M.stats.drove = M.stats.drove + act.drove end
    bd.log[#bd.log + 1] = ("t%d %+d -> %d"):format(bd.turn, pts, bd.meter)
    log("turn %d: call %s show %s hold %s hurt %s drove %d: %+d -> %d", bd.turn, tostring(act.call), tostring(act.show and #act.show), tostring(act.hold), tostring(act.hurt), act.drove, pts, bd.meter)
    local nm = natu and tostring(natu.name) or "It"
    -- the lines (after the turn's own events): what the POKeMON felt
    if natu and (natu.hp or 0) > 0 and not s.b.over then
      if act.hurt then say(s, ("%s backed away from the hit... It doesn't trust Wes yet."):format(nm))
      elseif act.call then say(s, ("%s tilted its head and listened to Wes's voice."):format(nm))
      elseif act.show then say(s, ("%s looked the new POKeMON over with its round eyes."):format(nm))
      elseif act.hold then say(s, ("%s saw that Wes was holding back."):format(nm)) end
      if bd.meter >= rules(s.plusSpec).max then M.join(s, natu) end
    end
    return r
  end
  -- a ball before the meter is full: refused (none spent)
  return true
end

-- the meter is full: it joins on its own (the game's "Gotcha!" and snag event; PlusCatch keeps it ordinary)
function M.join(self, m)
  if self.bond.joined then return end
  self.bond.joined = true
  M.stats.joined = M.stats.joined + 1
  local nm = tostring(m.name)
  say(self, ("%s's heart is shining... It glided down to Wes on its own!"):format(nm))
  local B19 = require("src.colosseum.battle.Battle19")
  m.caught, m.caughtHp, m.hp = true, m.hp, 0
  self:push({ t = "faint", mon = m, caught = true })
  self:push({ t = "msg", id = B19.TEXT.GOTCHA, vars = { [0x16] = m } })
  self:push({ t = "snag19", mon = m, item = self.bond.spec.ball or 4 })
  self.lightBondJoined = m
  log("%s joined at turn %d", nm, self.bond.turn)
end

-- after Battle19.snagged made the member (LightBattle's snag wrapper calls this): the LIGHT record
function M.onMember(self, mem)
  if not (self and self.lightBondJoined and mem) then return false end
  local L = require("src.colosseum.plus.light.LightRules")
  local D = L.data()
  mem.shadow = nil
  mem.light = { tier = 1, glow = D.tiers.light.glow, wins = 0, swaps = {}, wild = true }
  mem.friendship = math.max(mem.friendship or 70, (self.bond.spec.friendship or 120))
  mem.plusBond = { meter = self.bond.meter, turns = self.bond.turn, where = self.f and self.f.rec and self.f.rec.name }
  M.lastMember = mem
  -- the quest's own + flag (the encounter table's bond.flag, e.g. "i4.natu")
  local fl = self.bond.spec.flag
  if fl then pcall(function() local st = require("src.colosseum.plus.light.LightField").session.store; st:setFlag(fl, true); st.dirty = true end) end
  return true
end

-- the bond meter over the battle HUD (the foe's box side): BOND and a gold bar
function M.draw(self, W, ui)
  local bd = self.bond
  if not bd then return end
  local R = rules(self.plusSpec)
  local k = math.max(0, math.min(1, bd.meter / R.max))
  local x, y, w, h = 386, 136, 200, 12
  local g = love.graphics
  local GOLD = { 1, 0.82, 0.35, 1 }
  ui:text(1, "BOND", x - (ui:textWidth(1, "BOND") or 50) * 0.8 - 6, y - 3, { color = GOLD, shadow = { 0, 0, 0, 0.8 }, scale = 0.8 })
  g.setColor(0, 0, 0, 0.55); g.rectangle("fill", x, y, w, h, 3, 3)
  local pulse = 0.85 + 0.15 * math.sin(love.timer.getTime() * 4)
  g.setColor(1 * pulse, 0.82 * pulse, 0.35 * pulse, 1); g.rectangle("fill", x + 1, y + 1, (w - 2) * k, h - 2, 3, 3)
  g.setColor(1, 1, 1, 0.35); g.rectangle("fill", x + 1, y + 1, (w - 2) * k, (h - 2) * 0.4)
  g.setColor(1, 1, 1, 0.7); g.rectangle("line", x, y, w, h, 3, 3)
  for i = 1, 4 do g.line(x + w * i / 5, y + 2, x + w * i / 5, y + h - 2) end
  g.setColor(1, 1, 1, 1)
end

return M
