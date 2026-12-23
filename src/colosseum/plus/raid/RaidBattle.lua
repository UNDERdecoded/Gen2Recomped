-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LEGENDS round 31: SHADOW RAIDS - one seat's BATTLE (COLOSSEUM_PLUS.md 19.42m). A + WILD battle (PlusBattle.start:
-- the boss already on the field, its cry) with the Shadow boss alone on its side and the player's two POKeMON out (a double),
-- dressed per instance (nothing global but the one ball wrapper):
--   * the boss is POWERED UP: max HP = the raid's POOL max (RaidState.hpx x its own), its other stats x STAT_UP;
--   * TURN SYNC: before its turn t the battle waits ("Waiting for the raid team...") until the raid's round t is open (the
--     host resolved round t - 1); then the boss's HP is set to the pool (the team's damage shown as an HP drop + a line);
--     the pool empty = the boss collapses here too (a won battle); the boss broke free / the team is down = the end;
--   * after its turn it reports the damage it dealt (HP before - after) and whether its side is out;
--   * NO BALLS at the boss (the raid's aura knocks them away; not used up) - the snag comes after a won raid (RaidDen);
--   * no RUN; a loss = lose "continue" (healed, no whiteout);
--   * the RAID HUD over the battle: the boss, ROUND r / MAX, the pool's bar, every seat's damage and state.
-- sess (plus/raid/RaidNet's session): sess.r (RaidState), sess.seat, sess:report(round, dmg, down), sess.name.

local RS = require("src.colosseum.plus.raid.RaidState")

local M = {}
M.stats = { started = 0, turns = 0, waits = 0, teamHits = 0, teamKo = 0, blocked = 0, freed = 0 }
M.LINES = {
  appear = "The RAID BEACON flares violet - SHADOW {mon} tears out of the light!",
  ball = "The raid's dark aura knocks the BALL away! Weaken it with the team first.",
  team = "The raid team's attacks hit SHADOW {mon}! ({n} HP)",
  ko = "SHADOW {mon} buckles under the whole team's attacks!",
  freed = "SHADOW {mon} breaks free of the RAID BEACON's light and vanishes!",
  down = "The whole raid team is out of POKeMON...",
  wait = "Waiting for the raid team...",
}

local function R() return require("src.colosseum.battle.BattleRules") end
local function now() return (love and love.timer and love.timer.getTime()) or os.clock() end
local function fmt(s, t) return (s:gsub("{(%w+)}", function(k) return tostring(t[k] or "") end)) end

-- pure: the battle spec of a raid's boss
function M.spec(bossId, opts)
  opts = opts or {}
  local b = RS.BY_ID[bossId]
  if not b then return nil end
  return { kind = "wild", ref = "raid." .. b.id, ns = "raid", id = b.id, name = "SHADOW " .. b.name,
    mons = { { species = b.species, level = b.level, shadow = b.sh } }, stage = opts.stage, double = true, lose = "continue", flee = false,
    catch = {}, catchable = false, raid = { boss = b.id } }
end

-- pure: power the boss up (max = the pool max, hp = the pool now, the other stats x STAT_UP)
function M.powerUp(m, hpMax, hp)
  if not (m and hpMax) then return false end
  m.max = hpMax
  m.hp = math.max(0, math.min(hpMax, hp or hpMax))
  m.disp = m.hp -- (Battle19's HP box shows m.disp, the HP its last "hp" event left: the pool from the first frame)
  for k, v in pairs(type(m.stats) == "table" and m.stats or {}) do
    if k ~= "hp" and type(v) == "number" then m.stats[k] = math.floor(v * RS.STAT_UP + 0.5) end
  end
  return true
end

local function bossOf(app)
  local foe = app.b and app.b.sides and app.b.sides[2]
  return foe and ((foe.active and foe.active[1]) or (foe.party and foe.party[1]))
end
M.bossOf = bossOf

-- a line by text (the fight table: a key of our own)
local function say(app, text)
  local fight = app.ctx and app.ctx.fight
  M._n = (M._n or 0) + 1
  local key = "plus_raid_" .. M._n
  if fight then rawset(fight, key, text) end
  return { t = "msg", id = key }
end

-- the ball block (once; only a raid battle)
function M.installBall()
  local B19 = require("src.colosseum.battle.Battle19")
  pcall(function() require("src.colosseum.plus.PlusCatch").install() end)
  pcall(function() require("src.colosseum.plus.summon.SummonBattle").installBall() end)
  if B19._raidBall then return end
  B19._raidBall = true
  local oBall = B19.doBall
  B19.doBall = function(self, ch, ev)
    if not (self and self.plusRaid) then return oBall(self, ch, ev) end
    M.stats.blocked = M.stats.blocked + 1
    if ch and ch.target then ev[#ev + 1] = { t = "motion", mon = ch.target, motion = "damage" } end
    ev[#ev + 1] = say(self, M.LINES.ball)
  end
end

-- does this side have anyone left?
local function sideUp(b, k) return R().usable(b.sides[k]) end

-- the pool -> this battle, before turn `want` (returns "run" | "wait" | "ended")
function M.sync(app, want)
  local rb = app.plusRaid
  local sess = rb.sess
  local r = sess.r
  local boss = bossOf(app)
  if not boss then return "run" end
  if r.state == "fight" and r.round < want then return "wait" end
  local ev = {}
  local nm = RS.BY_ID[r.boss] and RS.BY_ID[r.boss].name or "?"
  if R().alive(boss) and r.hp < boss.hp then
    local d = boss.hp - r.hp
    if r.hp <= 0 then
      ev[#ev + 1] = say(app, fmt(M.LINES.ko, { mon = nm }))
      R().hurt(app.b, boss, boss.hp, ev)
      M.stats.teamKo = M.stats.teamKo + 1
    else
      local from = boss.hp
      boss.hp = r.hp
      ev[#ev + 1] = { t = "motion", mon = boss, motion = "damage" }
      ev[#ev + 1] = { t = "hp", mon = boss, from = from, to = boss.hp }
      ev[#ev + 1] = say(app, fmt(M.LINES.team, { mon = nm, n = "-" .. d }))
      M.stats.teamHits = M.stats.teamHits + 1
    end
  end
  if r.state == "won" and R().alive(boss) then
    R().hurt(app.b, boss, boss.hp, ev)
  end
  if r.state == "won" then
    if not app.b.over then R().checkEnd(app.b, ev) end
  elseif r.state == "lost" then
    ev[#ev + 1] = say(app, r.freed and fmt(M.LINES.freed, { mon = nm }) or M.LINES.down)
    app.result = "lost"
    app.b.over = "lost"
    ev[#ev + 1] = { t = "finish" }
    M.stats.freed = M.stats.freed + 1
  end
  if #ev == 0 then return "run" end
  for _, e in ipairs(ev) do app:push(e) end
  if r.state ~= "fight" or app.b.over then
    app.phase, app.cmd = "play", nil
    return "ended"
  end
  return "synced"
end

-- PlusBattle.start's battle `app` for the raid session `sess`
function M.attach(app, sess)
  if not (app and app.b and sess and sess.r) then return false end
  M.installBall()
  local BA = require("src.colosseum.battle.BattleApp")
  local boss = bossOf(app)
  local r = sess.r
  M.powerUp(boss, r.hpMax, r.hp)
  local fight = app.ctx and app.ctx.fight
  local nm = RS.BY_ID[r.boss] and RS.BY_ID[r.boss].name or "?"
  if fight then rawset(fight, "plus_wild", fmt(M.LINES.appear, { mon = nm })) end
  local rb = { sess = sess, turn = 0, waiting = false, t0 = now() }
  app.plusRaid = rb
  -- the turn: wait for the round, sync the pool, run, report
  app.runTurn = function(self)
    local want = rb.turn + 1
    local st = M.sync(self, want)
    if st == "wait" then
      if not rb.waiting then rb.waitFrom = now(); M.stats.waits = M.stats.waits + 1 end
      rb.waiting = true
      self.phase = "raidwait"
      self.cmd = nil
      self.msg = { text = M.LINES.wait, t = 99, full = true }
      return
    end
    rb.waiting = false
    if st == "ended" then return end
    local before = boss and boss.hp or 0
    BA.runTurn(self)
    rb.turn = want
    M.stats.turns = M.stats.turns + 1
    local dealt = math.max(0, before - (boss and boss.hp or before))
    rb.dealt = (rb.dealt or 0) + dealt
    local down = not sideUp(self.b, 1)
    pcall(sess.report, sess, want, dealt, down)
  end
  local oUpdate = app.update
  app.update = function(self, dt)
    -- the team's damage as soon as its round is resolved: at the first command window of a turn (nothing chosen yet) the
    -- HP drop + its line play first, then the command window opens again
    local c = self.cmd
    if self.phase == "command" and c and c.k == 1 and c.stage == "cmd" and #(self.choices or {}) == 0 and rb.syncedFor ~= rb.turn + 1 then
      rb.syncedFor = rb.turn + 1
      local st = M.sync(self, rb.turn + 1)
      if st == "synced" then self.phase, self.cmd, self.msg = "play", nil, nil; self:push({ t = "command" }) end
    end
    if rb.waiting and self.phase == "raidwait" then
      local want = rb.turn + 1
      local r2 = rb.sess.r
      if r2.state ~= "fight" or r2.round >= want then self:runTurn() end
    end
    return oUpdate(self, dt)
  end
  local oDraw = app.draw
  app.draw = function(self, L)
    local a, b2 = oDraw(self, L)
    pcall(M.drawHud, self, L)
    return a, b2
  end
  -- no command windows while the turn waits (keys go nowhere)
  local oKey = app.keypressed
  app.keypressed = function(self, k, ...) if self.phase == "raidwait" then return true end return oKey(self, k, ...) end
  M.stats.started = M.stats.started + 1
  return true
end

-- ---- the RAID HUD -------------------------------------------------------------------------------------------------------
M.fonts = {}
local function font(n)
  n = math.floor(n)
  if not M.fonts[n] then local ok, ft = pcall(love.graphics.newFont, n); M.fonts[n] = ok and ft or love.graphics.getFont() end
  return M.fonts[n]
end
function M.drawHud(app, L)
  local rb = app.plusRaid
  if not (rb and love and love.graphics) then return end
  local r = rb.sess.r
  local g = love.graphics
  local W, H = g.getDimensions()
  local s = math.min(W / 960, H / 720)
  s = math.max(0.55, s)
  local w = math.min(W - 24, 560 * s)
  local x, y = (W - w) / 2, 8 * s
  local h = 58 * s
  g.push("all")
  g.setColor(0.07, 0.03, 0.1, 0.82); g.rectangle("fill", x, y, w, h, 8 * s, 8 * s)
  local pulse = 0.6 + 0.4 * math.sin(now() * 3)
  g.setColor(0.62, 0.3, 0.95, 0.6 + 0.4 * pulse); g.setLineWidth(2 * s); g.rectangle("line", x, y, w, h, 8 * s, 8 * s)
  local b = RS.BY_ID[r.boss]
  local f1, f2 = font(15 * s), font(12 * s)
  g.setFont(f1); g.setColor(0.92, 0.82, 1, 1)
  g.print(("SHADOW RAID  -  SHADOW %s"):format(b and b.name or "?"), x + 10 * s, y + 5 * s)
  local rt = ("ROUND %d / %d"):format(math.min(r.round, RS.MAX_ROUNDS), RS.MAX_ROUNDS)
  g.print(rt, x + w - 10 * s - f1:getWidth(rt), y + 5 * s)
  -- the pool
  local bx, by, bw, bh = x + 10 * s, y + 25 * s, w - 20 * s, 9 * s
  local frac = r.hpMax > 0 and r.hp / r.hpMax or 0
  local boss = bossOf(app)
  if boss and boss.shown and r.hpMax > 0 then frac = math.min(frac, boss.shown / r.hpMax) end
  g.setColor(0.15, 0.08, 0.2, 1); g.rectangle("fill", bx, by, bw, bh, 3 * s, 3 * s)
  g.setColor(0.7, 0.25 + 0.5 * frac, 0.95, 1); if frac > 0 then g.rectangle("fill", bx, by, bw * frac, bh, 3 * s, 3 * s) end
  g.setColor(1, 1, 1, 0.5); g.setLineWidth(1); g.rectangle("line", bx, by, bw, bh, 3 * s, 3 * s)
  -- the seats
  g.setFont(f2)
  local n = #r.seats
  local cw = (w - 20 * s) / math.max(1, n)
  for i, seat in ipairs(r.seats) do
    local cx = x + 10 * s + (i - 1) * cw
    local mine = i == rb.sess.seat
    local state = seat.gone and "LEFT" or (seat.down and "DOWN" or (seat.ai and "AI" or ""))
    local last = r.log[#r.log]
    local d = last and last.dmg and last.dmg[i]
    local txt = ("%s%s %d%s"):format(mine and ">" or "", seat.name, r.total[i] or 0, state ~= "" and (" " .. state) or "")
    if d and d > 0 and last.round == r.round - 1 then txt = txt .. ("  +%d"):format(d) end
    g.setColor(mine and 1 or 0.8, mine and 0.9 or 0.78, mine and 0.45 or 0.9, 1)
    g.print(txt, cx, y + 38 * s)
  end
  if rb.waiting then
    local t = M.LINES.wait
    g.setFont(f2); g.setColor(1, 0.9, 0.6, 0.6 + 0.4 * pulse)
    g.print(t, x + (w - f2:getWidth(t)) / 2, y + h + 4 * s)
  end
  g.pop()
end

return M
