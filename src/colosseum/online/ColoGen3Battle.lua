-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- A LINK BATTLE BETWEEN COLOSSEUM AND A GEN 3 CARTRIDGE GAME (online round 6).
--
-- Two games of one family battle HOST-AUTHORITATIVELY (WS5,
-- src/online/LinkBattleModern.lua): the host runs its own engine and streams
-- its state after every turn; the guest simulates the turn with its own
-- engine to have something to show, then ADOPTS the host's state. Colosseum
-- joins such a battle as the guest of an Emerald / FireRed / ... host:
--
--   hello     ColoGen3Link.hello (features trade + battle); the host's hello
--             carries mode "battle"; Handshake.checkCompat -> "family" ->
--             LinkBattle.modeFor -> "host" on the cartridge side
--   party     ours at once ({ type = "party", mons = gen-3 packets }); the
--             host's after its rules picker: { mons, seed, rules, forceLevel }
--   turn      { type = "action", kind = move | struggle | locked | switch |
--             run, slot, index } (a double: kind "double", acts = { ["0"],
--             ["2"] } in the SENDER's numbering, target = a position in it)
--   state     { type = "state", turn, snap }: the host's state at the turn's
--             end in the CANONICAL frame (0 host left, 1 guest left, 2 host
--             right, 3 guest right): parties (hp / status / pp), who stands
--             where, stages
--   replace   a fainted POKeMON's replacement round; Colosseum sends an empty
--             pick for every round up front ({} = "the first healthy", the
--             cartridge's own time-out rule), so a host never waits on it
--   final     { type = "final", result, snap }: the host's last word when the
--             battle ends without a turn state (LinkBattleModern's one
--             "-- online" line; sent to a Colosseum guest only)
--   forfeit / bye
--
-- The battle shown is Colosseum's own (battle/BattleRules, the 3D scene via
-- ColoLinkBattle, canonical side 1 = the host, side 2 = us): each turn is
-- simulated by R.turn (the KO switch held back), then the host's state is
-- adopted: HP / status / PP / who stands where, the difference played as
-- correction events (HP bars, a faint, a send-out). The result is the host's.
--
-- Rules (both sides refuse cleanly): SHADOW POKeMON stay out (the disc's
-- line); a move past the Gen 3 move list (354), a held item with no Gen 3
-- name, an EGG or a species without a national number never enters; the
-- host's BattleRules (level, team size, clauses, heal) apply to both teams.
-- RECONSTRUCTED: Colosseum's replacement is always the first healthy
-- POKeMON (as its link battle's autoKo); Colosseum cannot HOST a Gen 3 battle
-- (the cartridge guest would need its engine's snapshots); a host-side
-- locked move (charge / rampage) is sent as the move slot. Round 7 sends
-- "locked" for charge / rampage / recharge / Bide; round 8 adds the rest of
-- the host engine's lockedAction: its own trapping move, ENCORE, and BOUND
-- (the other lead's trapping move: no action).
-- No game data in this file.

local B = {}
B.__index = B

B.WAIT = 180       -- seconds without the host's party (its rules picker is a menu)
-- round 7: the player picks a fainted POKeMON's replacement (B.PICK_TIME, the
-- cartridge's own time-out: then the first healthy); a round we never saw
-- (the two engines disagreed on a faint) is answered with the time-out's
-- pick after B.PICK_FALLBACK seconds without the host's word
B.CHOOSE = true
B.PICK_TIME = 30
B.PICK_FALLBACK = 30
-- Gen 3 move effects (the move rows' effect numbers): two-turn moves charge
-- first (no damage that turn), RECHARGE rests the turn after
B.CHARGE_FX = { [39] = true, [75] = true, [145] = true, [151] = true, [155] = true } -- RAZOR WIND, SKY ATTACK, SKULL BASH, SOLARBEAM, FLY / DIG / DIVE / BOUNCE
B.RECHARGE_FX = 80
B.STATE_WAIT = 90  -- seconds for the host's word on a turn
B.ROUNDS = 12      -- replacement rounds pre-answered (6 v 6 doubles: at most 10)
B.MAX_MOVE = 354   -- the Gen 3 move list
B.STAGE_KEYS = { attack = "atk", defense = "def", spatk = "spa", spdef = "spd", speed = "spe",
                 accuracy = "acc", evasion = "eva" }
B.STATUS = { SLP = "slp", PSN = "psn", BRN = "brn", FRZ = "frz", PAR = "par", TOX = "psn" }
B.TEXT = { FAINTED = 30465, GO = 30330, SENT = 30326 }

local function G3() return require("src.colosseum.online.ColoGen3") end
local function Codec() return require("src.colosseum.online.ColoMonCodec") end
local function R() return require("src.colosseum.battle.BattleRules") end
local function now() return (love and love.timer and love.timer.getTime()) or os.clock() end
local floor = math.floor

-- ------------------------------------------------------------ the frame (pure)

-- canonical side / slot <-> canonical position (host-first)
function B.posOf(side, slot) return (side == 1 and 0 or 1) + 2 * ((tonumber(slot) or 1) - 1) end
function B.slotOf(pos)
  pos = tonumber(pos) or 0
  return (pos % 2 == 0) and 1 or 2, floor(pos / 2) + 1
end
-- the guest's own numbering is the mirror (its 0 is canonical 1)
function B.guestPos(canon) return (canon % 2 == 0) and canon + 1 or canon - 1 end

-- my choices (ColoLinkBattle: { slot, move, tside, tslot }, canonical sides,
-- me = side 2) -> the cartridge's action message
function B.wireAction(acts, double)
  local function one(a)
    local e = {}
    local mv = tonumber(a.move) or 1
    if a.locked then e.kind = "locked" -- round 7: the host's engine plays the lock (charge / rampage / recharge)
    elseif mv == 0 then e.kind = "struggle" else e.kind, e.slot = "move", mv end
    if double and a.tside then e.target = B.guestPos(B.posOf(tonumber(a.tside) or 1, a.tslot)) end
    return e
  end
  if not double then
    local a = acts and acts[1]
    local e = a and one(a) or { kind = "struggle" }
    return { type = "action", kind = e.kind, slot = e.slot }
  end
  local out = {}
  for _, a in ipairs(acts or {}) do
    local key = ((tonumber(a.slot) or 1) == 1) and "0" or "2"
    out[key] = one(a)
  end
  return { type = "action", kind = "double", acts = out }
end

-- the host's message -> { { slot, kind, move, index, tside, tslot } } on canonical side 1
function B.readAction(msg, double)
  if type(msg) ~= "table" then return nil end
  if msg.kind == "run" then return { run = true } end
  local function one(e, slot)
    if type(e) ~= "table" then return nil end
    local a = { slot = slot, kind = e.kind }
    if e.kind == "move" then a.move = floor(tonumber(e.slot) or 1)
    elseif e.kind == "struggle" then a.move = 0
    elseif e.kind == "switch" then a.index = floor(tonumber(e.index) or 1)
    else a.kind = "locked" end
    local t = tonumber(e.target)
    if t and t >= 0 and t <= 3 then a.tside, a.tslot = B.slotOf(t) end
    return a
  end
  local out = {}
  if msg.kind == "double" then
    local acts = type(msg.acts) == "table" and msg.acts or {}
    out[#out + 1] = one(acts["0"], 1)
    out[#out + 1] = one(acts["2"], 2)
  else
    out[#out + 1] = one(msg, 1)
  end
  return out
end

-- a cartridge stage table -> Colosseum's stage keys
function B.stages(t)
  local out = { atk = 0, def = 0, spa = 0, spd = 0, spe = 0, acc = 0, eva = 0 }
  for k, v in pairs(type(t) == "table" and t or {}) do
    local key = B.STAGE_KEYS[k]
    if key and type(v) == "number" then out[key] = math.max(-6, math.min(6, floor(v))) end
  end
  return out
end

function B.status(s) return type(s) == "string" and B.STATUS[s:upper()] or nil end

-- what a Gen 3 battle refuses of a Colosseum packet (colo1): nil = fine
function B.refusal(p, ctx)
  if type(p) ~= "table" then return "not a POKeMON" end
  if p.sh and p.sh ~= 0 then return "SHADOW POKeMON cannot be entered!" end
  for _, id in ipairs(p.mv or {}) do
    if (tonumber(id) or 0) > B.MAX_MOVE then return "a move GEN 3 games don't know" end
  end
  if p.it and ctx and ctx.itemName and not ctx.itemName(p.it) then return "its held item isn't in GEN 3 games" end
  return nil
end

-- the host's state on Colosseum's battle b (canonical: side 1 = host).
-- Appends the correction events to ev; returns the number of changes.
function B.adopt(b, snap, ev)
  local changes = 0
  if type(snap) ~= "table" then return 0 end
  local Rm = R()
  local function faint(m)
    ev[#ev + 1] = { t = "motion", mon = m, motion = "faint" }
    ev[#ev + 1] = { t = "msg", id = B.TEXT.FAINTED, vars = { [0x1E] = m } }
    ev[#ev + 1] = { t = "faint", mon = m }
  end
  local function isActive(side, m) for _, x in ipairs(side.active) do if x == m then return true end end return false end
  -- the parties: HP, status, PP
  for k = 1, 2 do
    local side = b.sides[k]
    local rows = snap.parties and snap.parties[k]
    for j, row in ipairs(type(rows) == "table" and rows or {}) do
      local m = side.party[j]
      if m and type(row) == "table" then
        local hp = math.max(0, math.min(m.max or 999, floor(tonumber(row.hp) or m.hp)))
        if hp ~= m.hp then
          changes = changes + 1
          local from = m.hp
          m.hp = hp
          if isActive(side, m) then
            if from <= 0 and hp > 0 then
              -- the host kept it standing: it comes back
              local slot
              for i, x in ipairs(side.active) do if x == m then slot = i end end
              ev[#ev + 1] = { t = "switch", side = k, slot = slot or 1, mon = m, out = m }
            end
            ev[#ev + 1] = { t = "hp", mon = m, from = math.max(0, from), to = hp }
            if hp == 0 and from > 0 then faint(m) end
          end
        end
        local st = B.status(row.status)
        if st ~= m.status then
          changes = changes + 1
          m.status = st
          if isActive(side, m) then ev[#ev + 1] = { t = "status", mon = m, status = st } end
        end
        for i, pp in ipairs(type(row.pp) == "table" and row.pp or {}) do
          if m.moves[i] and tonumber(pp) then m.moves[i].pp = math.max(0, floor(pp)) end
        end
      end
    end
  end
  -- who stands where
  local n = b.double and 2 or 1
  for i = 1, 4 do
    local pos = i - 1
    local k, slot = B.slotOf(pos)
    if slot <= n then
      local side = b.sides[k]
      local idx = tonumber(snap.active and snap.active[i]) or 0
      local want = side.party[idx]
      local cur = side.active[slot]
      if want and want ~= cur then
        changes = changes + 1
        side.active[slot] = want
        want.slot, want.side = slot, k
        ev[#ev + 1] = { t = "switch", side = k, slot = slot, mon = want, out = cur }
        if k == 2 then ev[#ev + 1] = { t = "msg", id = B.TEXT.GO, vars = { [0x0D] = want } }
        else ev[#ev + 1] = { t = "msg", id = B.TEXT.SENT, vars = { [0x25] = side.name or "", [0x0D] = want } } end
      end
      local row = snap.battlers and snap.battlers[i]
      local m = side.active[slot]
      if m and type(row) == "table" and type(row.stages) == "table" then m.stages = B.stages(row.stages) end
    end
  end
  return changes
end

-- a side with nobody standing: "won" / "lost" from side 1's view, "draw", nil
function B.outcome(b)
  local Rm = R()
  local a, c = Rm.usable(b.sides[1]), Rm.usable(b.sides[2])
  if not a and not c then return "draw" end
  if not a then return "lost" end
  if not c then return "won" end
  return nil
end

-- the host's word ("win" = the host won) -> side 1's view
function B.hostResult(r)
  if r == "win" then return "won" elseif r == "lose" then return "lost" elseif r == "draw" then return "draw" end
  return nil
end

-- the other player's battle model: the disc's own GBA trainers ("pkx_agb_m_a1" /
-- "pkx_agb_f_a1", the models its Battle Mode links stand for a GBA player) by
-- the cartridge hello's look gender; models = d.b18.models. RECONSTRUCTED: which
-- of the two a hello without a gender gets (the boy).
function B.peerModel(models, hello)
  local look = type(hello) == "table" and type(hello.look) == "table" and hello.look or {}
  local want = look.gender == "girl" and "pkx_agb_f_a1" or "pkx_agb_m_a1"
  local other = want == "pkx_agb_f_a1" and "pkx_agb_m_a1" or "pkx_agb_f_a1"
  local has = {}
  for _, m in pairs(models or {}) do if type(m) == "table" and type(m.archive) == "string" then has[m.archive] = true end end
  if has[want] then return want end
  if has[other] then return other end
  return nil
end

-- ------------------------------------------------------------ the link

-- opts: { channel, name, peerHello, helloSent, party = fn, ctx = ColoGen3.ctxFromCache,
--         ids = { tid, sid, ot }, lines = { shadowBattle }, battle = { data, src(member) },
--         stage, peerModel }
function B.new(opts)
  local self = setmetatable({ opts = opts, ch = opts.channel, role = "guest", mode = "battle", gen3 = true,
    name = opts.name or "WES", phase = "hello", events = {}, mine = {}, t0 = now(), me = 2, turn = 1,
    verified = 0, corrections = 0, states = {}, hostActs = {}, log = {} }, B)
  local ph = opts.peerHello
  self.peerHello = ph
  self.peerName = type(ph) == "table" and type(ph.name) == "string" and ph.name:sub(1, 16) or "?"
  self.peerModel = opts.peerModel
  self.rules = { stage = opts.stage }
  self.myHello = B.hello(self.name)
  if not opts.helloSent then self:send(self.myHello) end
  local Handshake = require("src.link.Handshake")
  self.verdict = Handshake.checkCompat(self.myHello, ph)
  if self.verdict ~= "family" then
    self:send({ type = "bye" })
    self:end_("cancelled", "These two games can't battle.")
    return self
  end
  self:sendParty()
  return self
end

function B.hello(name)
  local h = require("src.colosseum.online.ColoGen3Link").hello(name, nil)
  h.features = { "trade", "battle" }
  return h
end

function B:send(msg)
  if self.ch and not self.ch.closed then pcall(self.ch.send, self.ch, msg) end
end
function B:push(ev) self.events[#self.events + 1] = ev end
function B:popEvent() return table.remove(self.events, 1) end
function B:note(s) self.log[#self.log + 1] = s; if #self.log > 200 then table.remove(self.log, 1) end end

function B:end_(result, why, quiet)
  if self.phase == "over" then return end
  self.phase = "over"
  self.result, self.why = result, why
  if not quiet then self:push({ kind = "over", result = result, why = why }) end
end

function B:cancel(why)
  if self.phase ~= "over" then self:send({ type = "bye" }) end
  self:end_("cancelled", why)
  self:close()
end

function B:close()
  if self.ch and not self.ch.closedByUs then pcall(self.ch.close, self.ch) end
end

function B:mySide() return self.b and self.b.sides[2] end
function B:foeSide() return self.b and self.b.sides[1] end

-- ------------------------------------------------------------ parties

function B:sendParty()
  local party = self.opts.party and self.opts.party() or {}
  local ColoLink = require("src.colosseum.online.ColoLink")
  local el = ColoLink.eligible("battle", party, self.opts.lines)
  local CR = require("src.online.CompatRules")
  local ids = self.opts.ids or {}
  local mons = {}
  self.mine = {}
  for i, m in ipairs(party) do
    local e = el[i]
    if e and e.ok then
      local p = Codec().pack(m, { ot = ids.ot or self.name, tid = ids.tid, sid = ids.sid })
      local why = p and B.refusal(p, self.opts.ctx) or (not p and "not a POKeMON") or nil
      local q
      if not why then q, why = G3().toGen3(p, self.opts.ctx) end
      if q then
        local ok, gwhy = CR.canSend(q, self.myHello, self.peerHello)
        if not ok then q, why = nil, gwhy end
      end
      if q then
        mons[#mons + 1] = q
        self.mine[#self.mine + 1] = { index = i, member = m, packet = q }
      else
        el[i] = { ok = false, why = why }
      end
    end
  end
  self.blocked = el
  if #mons == 0 then
    self:send({ type = "bye" })
    return self:end_("cancelled", "None of your POKeMON can battle that game.")
  end
  self:send({ type = "party", mons = mons })
end

-- a team (the rules' pick of the packets) as Colosseum battle sources
function B:team(packets, rules, theirs)
  local BR = require("src.online.BattleRules")
  local CR = require("src.online.CompatRules")
  local out = {}
  for _, q in ipairs(BR.team(rules, packets)) do
    if theirs then
      local ok, why = CR.canReceive(q, self.myHello, self.peerHello)
      if not ok then return nil, why end
    end
    local c = {}
    for k, v in pairs(q) do c[k] = v end
    local lv = BR.levelFor(rules, q)
    if lv then c.level = lv; c.hp = nil end
    local m, why = G3().fromGen3(c, self.opts.ctx)
    if not m then return nil, why end
    if rules.heal or lv then
      m.hp, m.status = m.max or m.hp, nil
    end
    out[#out + 1] = m
  end
  return out
end

function B:takeParty(msg)
  local BR = require("src.online.BattleRules")
  local rules = type(msg.rules) == "table" and BR.sanitize(msg.rules, 3) or BR.fromForceLevel(msg.forceLevel, 3)
  self.battleRules = rules
  local mineP = {}
  for _, e in ipairs(self.mine) do mineP[#mineP + 1] = e.packet end
  local okA, whyA = BR.check(rules, BR.team(rules, mineP), nil)
  local okB, whyB = BR.check(rules, BR.team(rules, msg.mons or {}), nil)
  if not (okA and okB) then
    self:send({ type = "bye" })
    return self:end_("cancelled", tostring(whyA or whyB))
  end
  local hostTeam, why = self:team(msg.mons or {}, rules, true)
  if not hostTeam then
    self:send({ type = "bye" })
    return self:end_("cancelled", ("Their POKeMON can't come to COLOSSEUM:\n%s"):format(tostring(why)))
  end
  local myTeam, why2 = self:team(mineP, rules, false)
  if not myTeam or #myTeam == 0 or #hostTeam == 0 then
    self:send({ type = "bye" })
    return self:end_("cancelled", tostring(why2 or "The link battle can't start."))
  end
  -- my members keep their own names on screen
  local bo = self.opts.battle
  if not (bo and bo.data and bo.src) then return self:cancel("no battle engine") end
  local function srcs(list)
    local out = {}
    for _, m in ipairs(list) do out[#out + 1] = bo.src(m) end
    return out
  end
  local double = rules.format == "double" and #hostTeam >= 2 and #myTeam >= 2
  self.b = R().new(bo.data, {
    { name = self.peerName, party = srcs(hostTeam) },
    { name = self.name, party = srcs(myTeam) },
  }, { seed = tonumber(msg.seed) or 1, double = double })
  self.rules.format = double and "double" or "single"
  self.rules.seed = msg.seed
  self.rules.lv = type(rules.level) == "table" and rules.level.value or nil
  -- every replacement round answered up front: {} = the first healthy (round 6);
  -- round 7: the player picks (B.CHOOSE), each round answered when it opens
  self.rounds = 0
  if not B.CHOOSE then
    for r = 1, B.ROUNDS do self:send({ type = "replace", round = r, picks = {} }) end
    self.rounds = B.ROUNDS
  end
  self.phase = "battle"
  self:note(("battle %s, %d v %d, rules %s"):format(self.rules.format, #hostTeam, #myTeam, tostring(rules.id or rules.name or "-")))
  self:push({ kind = "battle" })
end

-- ------------------------------------------------------------ per frame

function B:update()
  if not self.ch or self.phase == "over" then return end
  if self.ch.update then pcall(self.ch.update, self.ch) end
  local ok, msgs = pcall(self.ch.poll, self.ch)
  if ok and type(msgs) == "table" then
    for _, msg in ipairs(msgs) do
      if self.phase == "over" then break end
      self:handle(msg)
    end
  end
  if self.phase == "over" then return end
  self:tryResolve()
  self:tryAdopt()
  if self.phase ~= "over" and self.ch.closed then
    -- round 9: the reason the world gave (ColoLinkWhy9), after its w_left had a moment to come
    local Why = require("src.colosseum.online.ColoLinkWhy9")
    if not Why.settled(self, self.ch) then return end
    self:end_("cancelled", Why.text(self.ch, self.peerName))
    self:note("link ended: " .. tostring(self.why))
  end
  if self.phase == "hello" and now() - self.t0 > B.WAIT then
    self:cancel("The other game didn't start the battle.")
  end
  -- round 7: the pick's clock (the cartridge's time-out: the first healthy)
  if self.ask and now() > self.ask.deadline then
    self:note(("round %d: time-out, the first healthy"):format(self.ask.round))
    self:autoPick()
  end
  -- a round the host opened that our turn did not show: its time-out answer
  if B.CHOOSE and self.pending and not self.ask and self.waitState and not self.fellBack
     and now() - self.waitState > B.PICK_FALLBACK then
    self.fellBack = true
    self.rounds = (self.b.double and (self.rounds or 0) or (self.counted or 0)) + 1
    self:note(("round %d: no state for %d s, answered with the time-out pick"):format(self.rounds, B.PICK_FALLBACK))
    self:send({ type = "replace", round = self.rounds, picks = {} })
  end
  if self.waitState and now() - self.waitState > B.STATE_WAIT then
    self:cancel("The link was lost (no word from the host).")
  end
end

function B:handle(msg)
  if type(msg) ~= "table" then return end
  local t = msg.type
  if t == "hello" then return
  elseif t == "party" then
    if self.phase == "hello" then self:takeParty(msg) end
  elseif t == "action" then
    self.hostActs[#self.hostActs + 1] = msg
  elseif t == "state" then
    self.states[#self.states + 1] = { snap = msg.snap, turn = msg.turn }
  elseif t == "final" then
    self.final = { snap = msg.snap, result = msg.result, turn = msg.turn }
  elseif t == "forfeit" then
    self.final = self.final or { result = "lose", forfeit = true }
  elseif t == "bye" then
    self.peerGone = true
  end
  -- (replace: the host's own picks; its next state says who came out.
  -- Round 7: their round number keeps our count of rounds in step)
  if t == "replace" and B.CHOOSE then
    local r = tonumber(msg.round)
    if r then self.hostRound = math.max(self.hostRound or 0, r) end
    if r and r > (self.rounds or 0) then
      self:note(("host's round %d ahead of ours (%d)"):format(r, self.rounds or 0))
      self.rounds = r
    end
  end
end

-- my choices for this turn: { { slot, move, tside, tslot } } (canonical, side 2)
function B:choose(acts)
  if self.phase ~= "battle" or self.myActs then return false end
  self.myActs = acts
  self:send(B.wireAction(acts, self.b.double))
  self:tryResolve()
  return true
end

function B:forfeit()
  -- the cartridge's own time-out word: the host wins at once
  self:send({ type = "forfeit" })
  self:send({ type = "bye" })
  self:end_(self.b and "lost" or "cancelled", "You gave up.")
  self:close()
end

local function actionFor(b, k, a, lastMove, lock)
  local Rm = R()
  local side = b.sides[k]
  local m = side.active[a.slot or 1]
  if not (m and Rm.alive(m)) then return nil end
  local move = a.move
  if a.kind == "locked" or a.locked then
    -- round 7: the host's own state says what the lock is
    if lock and lock.recharge then return nil end
    -- round 8: bound (no action) and Bide storing (no hit until it unleashes: the host's state shows it)
    if lock and (lock.bound or lock.bide) then return nil end
    move = (lock and lock.slot) or lastMove[m] or 1
  end
  move = tonumber(move) or 1
  -- round 7: a two-turn move's first turn only charges (Colosseum's rules
  -- would hit at once: a correction every time)
  local slotMv = m.moves[move]
  local def = slotMv and b.data and b.data.moves and b.data.moves[slotMv.id]
  if def and B.CHARGE_FX[def.effect or -1] and not (lock and lock.charge) and not a.locked and a.kind ~= "locked" then
    lastMove[m] = move
    return nil
  end
  if move ~= 0 and not m.moves[move] then move = 1 end
  if move ~= 0 and m.moves[move] and m.moves[move].pp <= 0 then
    local any = false
    for _, s in ipairs(m.moves) do if s.pp > 0 then any = true end end
    if not any then move = 0 end
  end
  local ts = b.sides[a.tside or Rm.foe(k)] or b.sides[Rm.foe(k)]
  local target = ts.active[a.tslot or 1]
  if not (target and Rm.alive(target)) then
    for _, x in ipairs(b.sides[Rm.foe(k)].active) do if Rm.alive(x) then target = x break end end
  end
  if move ~= 0 then lastMove[m] = move end
  return { mon = m, move = move, target = target }
end

-- both choices in: the turn is simulated here (to show it), then waits for the host's state
function B:tryResolve()
  if self.phase ~= "battle" or self.pending or not self.myActs or #self.hostActs == 0 then return end
  local hostMsg = table.remove(self.hostActs, 1)
  local mine = self.myActs
  self.myActs = nil
  local b = self.b
  local Rm = R()
  local ev = {}
  local host = B.readAction(hostMsg, b.double) or {}
  if host.run then
    self.final = { result = "lose", forfeit = true }
    self.pending = { ev = ev, sim = true }
    return
  end
  self.lastMove = self.lastMove or setmetatable({}, { __mode = "k" })
  local actions = {}
  -- the host's switches go first (a switch comes before every move)
  for _, a in ipairs(host) do
    if a.kind == "switch" then
      local side = b.sides[1]
      local m = side.party[a.index or 0]
      local cur = side.active[a.slot or 1]
      local inUse = false
      for _, x in ipairs(side.active) do if x == m then inUse = true end end
      if m and Rm.alive(m) and not inUse and cur then
        side.active[a.slot or 1] = m
        m.slot, m.side = a.slot or 1, 1
        ev[#ev + 1] = { t = "switch", side = 1, slot = a.slot or 1, mon = m, out = cur }
        ev[#ev + 1] = { t = "msg", id = B.TEXT.SENT, vars = { [0x25] = side.name or "", [0x0D] = m } }
      end
    end
  end
  for _, a in ipairs(host) do
    if a.kind ~= "switch" then
      local act = actionFor(b, 1, a, self.lastMove, self:lockAt(1, a.slot or 1))
      if act then actions[#actions + 1] = act end
    end
  end
  for _, a in ipairs(mine) do
    local act = actionFor(b, 2, { slot = a.slot, move = a.move, tside = a.tside, tslot = a.tslot, locked = a.locked },
                          self.lastMove, self:lockAt(2, a.slot or 1))
    if act then actions[#actions + 1] = act end
  end
  -- the turn, without the rules' own KO switch (the host's state says who comes out)
  local oCheck = Rm.checkEnd
  Rm.checkEnd = function() return nil end
  local ok, sim = pcall(Rm.turn, b, actions)
  Rm.checkEnd = oCheck
  if ok and type(sim) == "table" then for _, e in ipairs(sim) do ev[#ev + 1] = e end
  else self:note("sim failed: " .. tostring(sim)) end
  b.over = nil
  self.pending = { ev = ev, turn = self.turn, start = self:startOf() }
  self.waitState = now()
  -- round 7: a single's replacement round opens on the host BEFORE its state
  -- (the faint's own step): play the turn now and ask for the pick
  if B.CHOOSE and not b.double then
    local need = B.need(b)
    local ours = false
    for _, e in ipairs(need) do if e.side == 2 then ours = true end end
    -- (a host-only round is not counted from the simulation: the host's
    -- state says whether it happened, B:countSingle)
    if ours then
      self:openRound((self.counted or 0) + 1, need)
      if self.ask then
        self:push({ kind = "turn", turn = self.turn, events = ev, partial = true })
        self:push({ kind = "pick", round = self.ask.round, slots = self.ask.slots })
        self.pending.ev = {}
      end
    end
  end
end

-- the host's word on the pending turn: adopt it, play the turn + its corrections
function B:tryAdopt()
  local p = self.pending
  if not p or self.phase ~= "battle" then
    -- a forfeit / final between turns
    if self.phase == "battle" and self.final and not p then self:finish({}, self.final) end
    if self.phase == "battle" and self.peerGone and not p and not self.final then
      self:end_("cancelled", ("%s left the battle."):format(tostring(self.peerName)))
    end
    return
  end
  local st = table.remove(self.states, 1)
  if not st and not self.final then
    if self.peerGone then
      self.pending = nil
      self.waitState = nil
      self:end_("cancelled", ("%s left the battle."):format(tostring(self.peerName)))
    end
    return
  end
  self.pending, self.waitState, self.fellBack = nil, nil, nil
  local ev = p.ev
  local snap = st and st.snap or (self.final and self.final.snap)
  local n = 0
  if snap then
    local okA, c = pcall(B.adopt, self.b, snap, ev)
    n = okA and c or 0
    if not okA then self:note("adopt failed: " .. tostring(c)) end
    self.verified = self.verified + 1
    if n > 0 then self.corrections = self.corrections + 1 end
  end
  if snap then self:takeLocks(snap) end
  self:note(("turn %d: %d events, host state %s, %d corrections"):format(self.turn, #ev, snap and "in" or "-", n))
  self.turn = self.turn + 1
  if not st and self.final then return self:finish(ev, self.final) end
  -- a side out of POKeMON without the host's final word (an older host): ours decides
  local o = B.outcome(self.b)
  if o then return self:finish(ev, { result = o == "won" and "win" or (o == "lost" and "lose" or "draw") }) end
  -- round 7: the replacement rounds from the host's state
  local opened = snap and B.CHOOSE and self:roundsFromState(p.start, snap, ev)
  self:push({ kind = "turn", turn = self.turn - 1, events = ev, partial = self.ask ~= nil })
  if opened and self.ask then self:push({ kind = "pick", round = self.ask.round, slots = self.ask.slots }) end
end

-- the end: f.result is the host's ("win" = the host won)
function B:finish(ev, f)
  local r = B.hostResult(f.result)
  local b = self.b
  if r == "won" or r == "lost" then
    b.over = r
    ev[#ev + 1] = { t = "end", result = r }
    self:push({ kind = "turn", turn = self.turn, events = ev })
    local mine = r == "won" and "lost" or "won"
    self:end_(mine, f.forfeit and (mine == "won" and ("%s gave up."):format(tostring(self.peerName)) or nil) or nil)
  else
    self:push({ kind = "turn", turn = self.turn, events = ev })
    self:end_("cancelled", "The battle is a draw!")
  end
  self:send({ type = "bye" })
  self:close()
end

-- ------------------------------------------------------------ round 7: picks, locks

-- the canonical positions a replacement round fills, host first, each side
-- only as many as it has healthy POKeMON on its bench (LinkBattleModern's
-- emptySlots): { { pos, side, slot } }
function B.need(b)
  local Rm = R()
  local n = b.double and 2 or 1
  local spare = {}
  for k = 1, 2 do
    local side = b.sides[k]
    local on = {}
    for _, m in ipairs(side.active) do if m and Rm.alive(m) then on[m] = true end end
    spare[k] = 0
    for _, m in ipairs(side.party) do if Rm.alive(m) and not on[m] then spare[k] = spare[k] + 1 end end
  end
  local out = {}
  for pos = 0, 2 * n - 1 do
    local k, slot = B.slotOf(pos)
    local m = b.sides[k].active[slot]
    if (not m or not Rm.alive(m)) and spare[k] > 0 then
      spare[k] = spare[k] - 1
      out[#out + 1] = { pos = pos, side = k, slot = slot }
    end
  end
  return out
end

-- the turn's start: the round count and who stands (party indices), canonical sides
function B:startOf()
  local st = { rounds = self.counted or 0, act = {} }
  for k = 1, 2 do
    local side = self.b.sides[k]
    local m = side.active[1]
    -- (a fainted one standing: its round was counted from the last state)
    if m and R().alive(m) then
      for i, x in ipairs(side.party) do if x == m then st.act[k] = i end end
    end
  end
  return st
end

-- a single's round count from the host's state: a round happened this turn
-- when a POKeMON that stood at the turn's start fainted and another came
-- out (either side; both at once is one round)
function B.roundInState(start, snap)
  for k = 1, 2 do
    local i = start.act[k]
    local row = i and snap.parties and snap.parties[k] and snap.parties[k][i]
    local now = snap.active and snap.active[k] -- canonical positions 0 (host) / 1 (guest) = active[1] / [2]
    if type(row) == "table" and (tonumber(row.hp) or 1) <= 0 and tonumber(now) and tonumber(now) ~= i and tonumber(now) > 0 then
      return 1
    end
  end
  return 0
end

-- after the host's state: a single's round that already ran (its faint and
-- send-out are in the state) is counted; a slot the state shows empty (a
-- fainted POKeMON still standing, a healthy one on the bench) is a round the
-- host opens NOW (a double always; a single when its state came first): our
-- part is asked (or, picked already from the simulation, put out here).
-- Returns true when a new ask opened.
function B:roundsFromState(start, snap, ev)
  local counted = self.counted or 0
  if not self.b.double and start then counted = start.rounds + B.roundInState(start, snap) end
  local opened = false
  local need = B.need(self.b)
  if #need > 0 then
    counted = counted + 1
    local ours = false
    for _, e in ipairs(need) do if e.side == 2 then ours = true end end
    if ours then
      if self.lastSent == counted and self.lastPicks then
        self:putOut(self.lastPicks, ev) -- picked already: ours come out now
      elseif not (self.ask and self.ask.round == counted) then
        self.ask = nil
        self:openRound(counted, need)
        opened = self.ask ~= nil
      end
    end
  elseif self.ask then
    -- the simulation saw a faint the host did not: no round
    self:note(("round %d: the host's state has no faint, ask dropped"):format(self.ask.round))
    self.ask = nil
  end
  counted = math.max(counted, self.hostRound or 0)
  self.counted = counted
  self.rounds = counted
  return opened
end

-- our picks out on our side (a round after the host's state: its next state
-- comes after the next turn), the send-out events appended to ev
function B:putOut(picks, ev)
  local side = self.b.sides[2]
  for s2, i in pairs(picks) do
    local m, cur = side.party[i], side.active[s2]
    if m and m ~= cur and R().alive(m) then
      side.active[s2] = m
      m.slot, m.side = s2, 2
      ev[#ev + 1] = { t = "switch", side = 2, slot = s2, mon = m, out = cur }
      ev[#ev + 1] = { t = "msg", id = B.TEXT.GO, vars = { [0x0D] = m } }
    end
  end
end

-- a round with our slots in it: the ask (the scene shows the party; B:pick answers)
function B:openRound(round, need)
  local mine = {}
  for _, e in ipairs(need) do if e.side == 2 then mine[#mine + 1] = e.slot end end
  self:note(("round %d opens (%d slots, %d ours)"):format(round, #need, #mine))
  self.rounds = math.max(self.rounds or 0, round)
  if #mine == 0 then return end
  self.ask = { round = round, slots = mine, picks = {}, deadline = now() + B.PICK_TIME }
end

-- the healthy members of my side that may come out (not standing, not chosen)
function B:bench()
  local Rm = R()
  local side = self.b.sides[2]
  local taken = {}
  for _, m in ipairs(side.active) do if m and Rm.alive(m) then taken[m] = true end end
  for _, idx in pairs(self.ask and self.ask.picks or {}) do if side.party[idx] then taken[side.party[idx]] = true end end
  local out = {}
  for i, m in ipairs(side.party) do if Rm.alive(m) and not taken[m] then out[#out + 1] = i end end
  return out
end

-- the player's pick for the asked slot (party index of my side); true when taken
function B:pick(idx)
  local a = self.ask
  if not a then return false end
  local ok = false
  for _, i in ipairs(self:bench()) do if i == idx then ok = true end end
  if not ok then return false end
  local slot
  for _, s in ipairs(a.slots) do if not a.picks[s] then slot = s break end end
  if not slot then return false end
  a.picks[slot] = idx
  for _, s in ipairs(a.slots) do if not a.picks[s] then return true end end
  -- all in: the sender's own numbering (0 left, 2 right) -> party index
  local wire = {}
  for s, i in pairs(a.picks) do wire[tostring(B.guestPos(B.posOf(2, s)))] = i end
  self:send({ type = "replace", round = a.round, picks = wire })
  self:note(("round %d: picked %s"):format(a.round, require("src.link.Json").encode(wire)))
  self.picked = (self.picked or 0) + 1
  self.ask = nil
  self.lastSent, self.lastPicks = a.round, a.picks
  -- the host's state already in (its round after the state): ours come out
  -- here and the next turn goes on; else the state brings the send-out
  if not self.pending then
    local ev = {}
    self:putOut(a.picks, ev)
    self:push({ kind = "turn", turn = self.turn, events = ev })
  end
  return true
end

-- the time-out: the first healthy for every slot still open
function B:autoPick()
  local guard = 0
  while self.ask and guard < 4 do
    guard = guard + 1
    local list = self:bench()
    if #list == 0 then
      -- nobody to send: the host's rule fills nothing either
      self:send({ type = "replace", round = self.ask.round, picks = {} })
      self.ask = nil
      break
    end
    self:pick(list[1])
  end
end

-- the cartridge's move id ("SOLAR_BEAM") and a Colosseum move's name compared as letters
local function letters(s) return type(s) == "string" and s:upper():gsub("[^%w]", "") or nil end
function B:moveLetters(id)
  local ctx = self.opts.ctx
  local row = ctx and ctx.moves and ctx.moves[id]
  local nm = row and ctx.common and row.n and ctx.common[row.n]
  if type(nm) == "string" then nm = nm:gsub("\1.", ""):gsub("[%z\2-\31]", "") end
  return letters(nm)
end

-- the host's state's lock for each standing battler (charge ready / rampage /
-- recharge; vars = the cartridge battler's scalars: chargeReady, thrashTurns,
-- mustRecharge, bideTurns, lastMove)
function B:takeLocks(snap)
  self.locks = {}
  for i = 1, 4 do
    local row = snap.battlers and snap.battlers[i]
    local v = type(row) == "table" and type(row.vars) == "table" and row.vars or nil
    if v then
      local L = { charge = v.chargeReady == true, rampage = (tonumber(v.thrashTurns) or 0) > 0,
                  recharge = v.mustRecharge == true or (tonumber(v.mustRecharge) or 0) > 0,
                  bide = v.bideTurns ~= nil and v.bideTurns ~= false, last = v.lastMove }
      -- round 8: the rest of the host engine's lockedAction (BattleState: menu + fight locks):
      -- its own trapping move going on, ENCORE (the encored move while it has PP), and BOUND
      -- (the other side's lead holds a trapping move on it: no action at all)
      L.trapping = (tonumber(v.trappingTurns) or 0) > 0
      if v.encoreTurns and (tonumber(v.encoreTurns) or 1) > 0 and type(v.encoreMove) == "string" then L.encore = v.encoreMove end
      local k0 = B.slotOf(i - 1)
      local oppRow = snap.battlers[k0 == 1 and B.posOf(2, 1) + 1 or B.posOf(1, 1) + 1]
      local ov = type(oppRow) == "table" and type(oppRow.vars) == "table" and oppRow.vars or nil
      -- (the engine holds it while the counter is set at all: it can sit at 0 until the turn ends)
      L.bound = ov ~= nil and ov.trappingTurns ~= nil and ov.trappingTurns ~= false and not L.trapping and not L.bide
      if L.charge or L.rampage or L.recharge or L.bide or L.trapping or L.encore or L.bound then
        local k, slot = B.slotOf(i - 1)
        local m = self.b and self.b.sides[k].active[slot]
        local want = letters(L.encore or L.last)
        for j, mv in ipairs(m and m.moves or {}) do
          if want and self:moveLetters(mv.id) == want then L.slot = j end
        end
        self.locks[i - 1] = L
        self.lockSeen = (self.lockSeen or 0) + 1
      end
    end
  end
end

-- the lock at canonical side k / slot (nil = free to choose)
function B:lockAt(k, slot)
  return self.locks and self.locks[B.posOf(k, slot)] or nil
end

-- is my POKeMON in this slot locked (the command window skips it)?
function B:lockedMine(slot) return self:lockAt(2, slot) end

return B
