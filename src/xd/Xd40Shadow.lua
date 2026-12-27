-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- XD's SHADOW MOVES in battle (-- xd40b7, XD BATTLE-FX round 7). FROM CODE (start.dol, read in a
-- Dolphin RAM image of the sim battle):
--   * 0x8013D03C = "is a Shadow move": move id in [0x164, 0x176) (SHADOW BLITZ .. SHADOW HALF).
--   * The type step (0x80216198 / 0x80216594: the chart per defending type + same-type x1.5) is
--     SKIPPED for a Shadow move (0x802162FC / 0x802166F4 branch past it, as for STRUGGLE 0xA5): no
--     chart, no same-type bonus. The rows' type byte is 0 (NORMAL) for every Shadow move - the port
--     read it as a NORMAL move (SHADOW RUSH "not very effective" on METAGROSS, no effect on GHOSTs).
--   * Then 0x80216D84: a Shadow move does x2 with the "super effective" flag (0x41) unless the
--     target is a Shadow POKeMON (0x8013EFEC -> 0x80149014), which takes x5/10 with the "not very
--     effective" flag (0x42).
--   * The physical / special split (0x8013E7F0): a Shadow move's category is its row's +0x13 byte
--     (1 physical, 2 special); any other move takes its TYPE's category.
-- In the port: XdBattle.new -> M.attach puts copies of the Shadow move rows in the battle's own
-- move table, typed M.TYPE (no chart row, never an attacker's type) with their category; the
-- BattleRules hooks below turn M.TYPE into x2 / x0.5. Colosseum battles never see M.TYPE.
-- xd40b8 (round 8), FROM CODE:
--   * SHADOW SKY (0x8022AB48 .. 0x8022AB74, the damage routine 0x80229FE4): while the weather kind
--     (0x801F45D0(0, 1): 0 under CLOUD NINE / AIR LOCK) is 5, a Shadow move's base damage is x 15 / 10,
--     before the + 2 and after the rain / sun step. Kind 5 = field condition 0x52 (XD's conditions:
--     0x4F / 0x50 / 0x51 permanent sun / rain / sand, 0x52 SHADOW SKY, 0x53 hail, 0x54 / 0x55 / 0x56 sun /
--     rain / sand). Its end of turn (0x802291A8) counts it like hail and plays the weather animation
--     0x1E -> kind-4 sequence 0xDC (0x8021125C). M.SKY_KIND / M.SKY_NUM / M.SKY_DEN.
--   * NO PP FOR A SHADOW MOVE (0x8020EEEC .. 0x8020EF08): STRUGGLE (0xA5) or a Shadow move sets the
--     hit marker bit 0x800, and ppreduce (0x8021705C: `andi. 0xA00`, the PRESSURE 0x2E rule after it)
--     then takes no PP. The port's R.act took one: M.install's act wrap gives it back.
--   * The category without the imported `cat` (cache 29 has none): PHYSICAL (M.CAT_DEFAULT), a rule with
--     no disc values (RECONSTRUCTED; the round-7 table copied from Dolphin's RAM is gone - nothing from
--     the disc in the repo). Cache 30's `cat` (+0x13) wins.
-- NOT PORTED: SHADOW SKY's move (effect 215 - the field condition's set, its lines, the end-of-turn
-- hurt rule are not traced); nothing in the port sets weather kind 5 yet, so the x 1.5 waits on it.

local M = {}

M.FIRST, M.LAST = 0x164, 0x175 -- FROM CODE 0x8013D03C
M.TYPE = -40                   -- the port's marker for "a Shadow move" (no row in the type chart)
M.SUPER, M.RESISTED = 2, 0.5   -- FROM CODE 0x80216DAC / 0x80216DE8
M.CAT_DEFAULT = 1              -- xd40b8: no imported `cat` -> physical (no disc values; cache 30's +0x13 wins)
M.SKY_KIND, M.SKY_NUM, M.SKY_DEN = 5, 15, 10 -- xd40b8: FROM CODE 0x8022AB50 / 0x8022AB6C
M.stats = { attached = 0, hits = 0, resisted = 0, sky = 0, ppKept = 0 }

function M.isShadowMove(id) return type(id) == "number" and id >= M.FIRST and id <= M.LAST end

function M.isShadowMon(m)
  return type(m) == "table" and (m.shadowId ~= nil or m.shadow == true) and not m.purified and true or false
end

function M.category(id, row)
  local c = row and row.cat
  if c == 1 or c == 2 then return c end
  return M.CAT_DEFAULT -- xd40b8
end

-- xd40b8: SHADOW SKY on the base damage (before the + 2); w = battle/Weather1
function M.skyBase(w, b, mv, d)
  if type(d) ~= "number" or not (mv and (mv.shadow40 or mv.type == M.TYPE)) then return d end
  if not (w and w.kind) or w.kind(b, true) ~= M.SKY_KIND then return d end
  M.stats.sky = M.stats.sky + 1
  return math.floor(d * M.SKY_NUM / M.SKY_DEN)
end

-- the multiplier for a Shadow move on `def`
function M.multiplier(def) return M.isShadowMon(def) and M.RESISTED or M.SUPER end

local installed = false
function M.install()
  if installed then return end
  installed = true
  local R = require("src.colosseum.battle.BattleRules")
  local oEff = R.effectiveness
  R.effectiveness = function(b, mvType, def, ...)
    if mvType == M.TYPE then
      local e = M.multiplier(def)
      if e < 1 then M.stats.resisted = M.stats.resisted + 1 else M.stats.hits = M.stats.hits + 1 end
      return e
    end
    return oEff(b, mvType, def, ...)
  end
  local oCat = R.category
  R.category = function(b, mv, ...)
    if type(mv) == "table" and mv.xd40cat then return mv.xd40cat end
    return oCat(b, mv, ...)
  end
  -- xd40b8: a Shadow move takes no PP (hit marker 0x800, ppreduce 0x8021705C)
  local oAct = R.act
  R.act = function(b, a, ev, say, ...)
    local slot = type(a) == "table" and a.mon and a.mon.moves and a.mon.moves[a.move]
    local keep = slot and type(a.mv) == "table" and a.mv.shadow40 and slot.pp
    local n0 = type(ev) == "table" and #ev or 0
    local r = oAct(b, a, ev, say, ...)
    if keep and type(slot.pp) == "number" and slot.pp < keep then slot.pp = keep; M.stats.ppKept = M.stats.ppKept + 1 end
    if type(a) == "table" and type(a.mv) == "table" and a.mv.effect == M.SKY.effect then pcall(M.skyMove, b, ev, n0) end -- xd40b9
    return r
  end
  -- xd40b9: XD battles have no Weather1 install (only Colosseum's field scripts install it): the two weather hooks for the
  -- SHADOW SKY alone, kept only while nothing else set them (Weather1.wrapRules replaces them and calls the same code)
  if R.weatherBase == nil then R.weatherBase = function(b, att, def, mv, d) local okW2, W2 = pcall(require, "src.colosseum.battle.Weather1"); if okW2 then return M.skyBase(W2, b, mv, d) end; return d end end
  if R.weatherEndTurn == nil then R.weatherEndTurn = function(b, ev, say) local w = b and b.weather; if w and w.kind == M.SKY_KIND then local okW2, W2 = pcall(require, "src.colosseum.battle.Weather1"); if okW2 then pcall(W2.endTurn, R, b, ev, say) end end end end
  -- xd40b8: SHADOW SKY's x 1.5 after Weather1's own base step (Weather1 calls M.base through its table)
  local okW, W = pcall(require, "src.colosseum.battle.Weather1")
  if okW and type(W) == "table" and type(W.base) == "function" then
    local oBase = W.base
    W.base = function(b, att, def, mv, d, ...)
      return M.skyBase(W, b, mv, oBase(b, att, def, mv, d, ...))
    end
    M.installSky(W)
  end
  pcall(M.installSkyFx) -- xd40b10
end

-- xd40b10: THE SHADOW SKY's ANIMATION in XD battles. Weather1's presentation (BA.next -> startFx on a "weather" event) is only
-- installed by Colosseum's field (Weather1.install); XD battles carried the events with no picture. Here the sky's own events
-- (kind 5, set / goes on / each end of turn) start its sequence (Weather1.SEQ_ID[5] = 0x846 wzx_darkweather_all, FROM DATA:
-- the weather animation 0x1E -> kind-4 0xDC, 0x8021125C) through Weather1.startFx, XD battles only, and only while
-- Weather1's own hook is not installed (then it already plays it). XD's other weathers still have no rules / lines in XD battles (docs/xd/PLAN.md Round 40 ROUND 10).
M.XDRULES1_WEATHER = not (os.getenv and os.getenv("XDRULES1") == "0") -- xdrules1
-- xdrules1: only a weather whose sequence NAME (Weather1.SEQ, wzx_amagoi_all ...) is in XD's sequence data (never Colosseum's numeric fallback ids)
function M.namedWeather(app, kind)
  local okS, SP = pcall(require, "src.colosseum.battle.fx.SeqPlayer1")
  local okW, W = pcall(require, "src.colosseum.battle.Weather1")
  local D = okS and app and app.f and SP.data(app.f)
  return (D and D.names and okW and W.SEQ and W.SEQ[kind] and D.names[W.SEQ[kind]] ~= nil) and true or false
end
function M.installSkyFx()
  local BA = require("src.colosseum.battle.BattleApp")
  if BA._xd40skyfx then return end
  BA._xd40skyfx = true
  local oNext = BA.next
  BA.next = function(self, ...)
    local r = oNext(self, ...)
    local e = self.cur
    if e and e.t == "weather" and (e.kind == M.SKY_KIND or (M.XDRULES1_WEATHER and M.namedWeather(self, e.kind))) and e.what ~= "stop" and self.xd17 and not BA._weather1 then -- xdrules1: RAIN DANCE / SUNNY DAY / SANDSTORM / HAIL now have rules in XD battles (battle/Effects3.installXd): their sequences too (Weather1.SEQ by name) -- (the "stop" sequence id 1638 is Colosseum's: XD's end animation not traced)
      local okW, W = pcall(require, "src.colosseum.battle.Weather1")
      if okW and W.startFx then local ok = pcall(W.startFx, self, e); if ok then M.stats.skyFx = (M.stats.skyFx or 0) + 1 end end
    end
    return r
  end
end

-- xd40b9: THE SHADOW SKY MOVE (effect 215) through Weather1's move path: it sets weather kind 5 for 5 turns. FROM CODE / DATA:
-- the lines are fight_common 20461 (start) / 20462 (goes on) / 20463 (ends) / 20464 (the hurt line, var 0x0F), the weather
-- animation kind-4 0xDC -> wzx archive 0x846 (0x8040DDC0 / 0x804100F0), the 5-turn count as hail (0x802291A8).
-- RECONSTRUCTED: the end-of-turn hurt = 1/16 of the max HP to every non-Shadow POKeMON on the field (the hurt command's
-- kind-2 branch is not traced); "But it failed" while the sky is already up (as the other weather moves).
M.SKY = { effect = 215, start = 20461, cont = 20462, stop = 20463, hurt = 20464, seq = 0x846 }
function M.skyHurt(W, b, m)
  if not (m and (m.hp or 0) > 0) or W.kind(b, true) ~= M.SKY_KIND then return 0 end
  if M.isShadowMon(m) or M.isShadowMon(m.src) then return 0 end
  return math.max(1, math.floor((m.max or 0) / 16))
end
-- the move's "But it failed!" (BattleRules' not-ported line) becomes its result: the sky set (20461), or failed if it is up
function M.skyMove(b, ev, n0)
  local done = false
  for i = #ev, n0 + 1, -1 do
    local x = ev[i]
    if x.t == "msg" and x.unported == M.SKY.effect then
      x.unported = nil
      if done then table.remove(ev, i)
      elseif b.weather and b.weather.kind == M.SKY_KIND then done = true -- stays "But it failed!"
      else
        b.weather = { kind = M.SKY_KIND, turns = 0, permanent = false, why = "move" }
        x.id, x.vars = M.SKY.start, {}
        table.insert(ev, i, { t = "weather", kind = M.SKY_KIND, what = "cont" })
        M.stats.skySet = (M.stats.skySet or 0) + 1
        done = true
      end
    end
  end
end
function M.installSky(W)
  if W._xd40sky then return end
  W._xd40sky = true
  W.MOVE_EFFECT[M.SKY.effect] = M.SKY_KIND
  W.TEXT[M.SKY_KIND] = { start = M.SKY.start, cont = M.SKY.cont, stop = M.SKY.stop }
  W.HURT[M.SKY_KIND] = M.SKY.hurt
  W.NAME[M.SKY_KIND] = "shadowsky"
  W.SEQ_ID[M.SKY_KIND] = M.SKY.seq
  local oEnd = W.endTurn
  W.endTurn = function(R, b, ev, say, ...)
    local w = b and b.weather
    if W.OFF or not (w and w.kind == M.SKY_KIND) then return oEnd(R, b, ev, say, ...) end
    if b.over or not (R.usable(b.sides[1]) and R.usable(b.sides[2])) then return end
    w.turns = (w.turns or 0) + 1
    if w.turns >= W.TURNS then
      b.weather = nil
      ev[#ev + 1] = { t = "weather", kind = M.SKY_KIND, what = "stop" }
      say(M.SKY.stop)
      return
    end
    ev[#ev + 1] = { t = "weather", kind = M.SKY_KIND, what = "cont" }
    say(M.SKY.cont)
    local list = W.actives(b)
    table.sort(list, function(x, y) return R.speed(x) > R.speed(y) end)
    for _, m in ipairs(list) do
      local d = M.skyHurt(W, b, m)
      if d > 0 and not b.over then say(M.SKY.hurt, { [0x0F] = m }); R.hurt(b, m, d, ev); M.stats.skyHurt = (M.stats.skyHurt or 0) + 1 end
    end
  end
end

-- app = an XD battle (XdBattle.new) with its rules table app.b
function M.attach(app)
  local b = app and app.b
  if not (b and b.data and b.data.moves) then return false end
  M.install()
  local base = b.data.moves
  if b.xd40shadow then return true end
  local over = setmetatable({}, { __index = base })
  for id = M.FIRST, M.LAST do
    local r = base[id]
    if r then
      local c = {}
      for k, v in pairs(r) do c[k] = v end
      c.xd40type, c.type, c.xd40cat, c.shadow40 = r.type, M.TYPE, M.category(id, r), true
      over[id] = c
    end
  end
  b.data.moves = over
  b.xd40shadow = true
  M.stats.attached = M.stats.attached + 1
  return true
end

return M
