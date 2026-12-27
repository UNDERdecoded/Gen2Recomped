-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- A COLOSSEUM LINK SESSION: TRADE OR BATTLE BETWEEN TWO PLAYERS (online round 2).
--
-- Runs over a world session channel (WorldClient's SessionChannel: send /
-- poll / close, role "host" = the inviter, "guest"), so the hub's relay and
-- the world codes work unchanged. Messages (all `c_*`: a cartridge link
-- never sees them, and WorldHost's own party / pick checks do not apply;
-- ColoLinkHost adds the Colosseum checks on the host):
--
--   c_hello  { v, mode, name }
--   c_party  { mons = { ColoMonCodec packets } }        both sides, once
--   TRADE    c_offer { i }  (nil i = take it back)  ->  c_ok { mine, theirs }
--            round 3: both ok -> the ESCROW commit (ColoEscrow): host
--            journal + its POKeMON into escrow -> c_commit; guest journal +
--            swap + save -> c_done; host takes the guest's POKeMON -> c_fin.
--            c_hello carries each player's own id (pid) and the host's trade
--            id (tid); c_resume { list } settles a trade a lost link left
--            open, the next time the two link
--   BATTLE   c_rules { format, seed }  (host)  ->  c_act { turn, acts }
--            both -> the turn is resolved on both machines with the same
--            engine (battle/BattleRules: R.turn), the same seed and the
--            CANONICAL order (the host's side is side 1 on both machines,
--            its actions first: WS5's trick) -> c_hash { turn, h } compared:
--            a mismatch ends the battle ("The link was lost").
--   c_cancel { why }   c_forfeit
--
-- RULES (what the disc says, ColoLink.RULES):
--   * a SHADOW POKeMON can't be traded: the disc's TRADE CENTER line (its
--     GBA trades; Colosseum has no GameCube-to-GameCube trade, so applying it
--     here is our call); the check in start.dol was NOT located
--   * "at least two POKeMON with you to make a trade": the disc's line
--   * link battles: SHADOW POKeMON stay out (round 4: the disc's Battle Mode
--     says so - system_tool "SHADOW POKeMON cannot be entered!" - and its
--     trade menu "A SHADOW POKeMON can't be traded.": the lines come from the
--     cache through opts.lines; where the disc's own check lives in start.dol
--     is still not located)
--   * round 4: the LEVEL RULE (c_rules.lv: 50 = the Battle Mode's "Max. Lv
--     50", 100 = "Max. Lv 100"). Round 5: as the Battle Mode does, an
--     entry with a POKeMON over the rule is REFUSED (the disc's level-rule
--     line), on both machines alike (both have both parties); the counter
--     checks the inviter's own party before the invite goes out.
-- No game data in this file.

local Codec = require("src.colosseum.online.ColoMonCodec")
local function EscrowMod() return require("src.colosseum.online.ColoEscrow") end

local L = {}
L.__index = L

L.VERSION = 2 -- round 3: the escrow trade (c_commit / c_fin / c_resume)
L.TEXT = { TWO = 17641, TWO_FILE = "M1_pc_B1" } -- the disc's line for the two-POKeMON rule
L.FORMATS = { double = true, single = true }

local function now() return (love and love.timer and love.timer.getTime()) or os.clock() end
local function Plus9() return require("src.colosseum.online.ColoPlus9") end -- round 9

-- opts: { channel, mode = "trade" | "battle", role = "host" | "guest",
--   name, peerName, party = function() -> members, data = ColoMonCodec data,
--   battle = { data, src(packet) -> BattleRules src } (battles), format,
--   save = function() (after a trade), seed }
function L.new(opts)
  local self = setmetatable({ ch = opts.channel, mode = opts.mode, role = opts.role or "guest",
    name = opts.name or "?", peerName = opts.peerName or "?", opts = opts, phase = "hello",
    events = {}, log = {}, t0 = now() }, L)
  self.mine = {}
  -- round 3: this player's id (the escrow journal's partner key) and the host's trade id
  self.myId = opts.playerId
  if self.mode == "trade" and self.role == "host" then self.tid = opts.tradeId or EscrowMod().newTradeId() end
  -- round 9: a COLOSSEUM+ player says so (ColoPlus9.hello: nil for vanilla; older builds ignore it)
  self.myPlus = Plus9().hello()
  self:send({ type = "c_hello", v = L.VERSION, mode = self.mode, name = self.name, tm = opts.trainerModel,
              pid = self.myId, tid = self.tid, plus = self.myPlus })
  self:sendParty()
  return self
end

-- round 3: the trade journal (ColoEscrow's file store, or opts.journal in tests)
function L:journal() return self.opts.journal or EscrowMod().default end

function L:send(msg)
  if self.ch and not self.ch.closed then pcall(self.ch.send, self.ch, msg) end
end

function L:push(ev) self.events[#self.events + 1] = ev end
function L:popEvent() return table.remove(self.events, 1) end

function L:end_(phase, why, quiet)
  if self.phase == "over" then return end
  self.phase = "over"
  self.result, self.why = phase, why
  if not quiet then self:push({ kind = "over", result = phase, why = why }) end
end

function L:cancel(why)
  -- round 3: nc = "I did not swap" (a guest that swapped never says it: the host keeps its escrow)
  if self.phase ~= "done" then self:send({ type = "c_cancel", why = why, nc = true }) end
  self:end_("cancelled", why)
  self:close()
end

function L:close()
  if self.ch and not self.ch.closedByUs then pcall(self.ch.close, self.ch) end
end

-- ------------------------------------------------------------ parties

-- which members may go: { ok = bool, why = string } per index; lines = the
-- disc's lines (round 4: opts.lines.shadowTrade / shadowBattle) or nil
function L.eligible(mode, party, lines)
  local out = {}
  lines = lines or {}
  for i, m in ipairs(party or {}) do
    local e = { ok = true }
    if not m.species then e.ok, e.why = false, "not a POKeMON"
    elseif Codec.isShadow(m) then
      e.ok, e.why = false, mode == "trade" and (lines.shadowTrade or "A SHADOW POKeMON can't be traded.")
        or (lines.shadowBattle or "SHADOW POKeMON cannot be entered!")
    end
    out[i] = e
  end
  return out
end

-- the disc's rule for trades: at least two POKeMON with you
function L.canTrade(party)
  local n = 0
  for _, m in ipairs(party or {}) do if m.species then n = n + 1 end end
  return n >= 2
end

function L:sendParty()
  local party = self.opts.party and self.opts.party() or {}
  local mons = {}
  self.mine = {}
  local el = L.eligible(self.mode, party, self.opts.lines)
  for i, m in ipairs(party) do
    if el[i] and el[i].ok then
      -- round 9: the ORDINARY member + the Light block (ColoLight9; flag off = m as it is)
      local Light = require("src.colosseum.online.ColoLight9")
      local src, lx = m, nil
      if Light.ENABLED then src, lx = Light.wireMember(m) end
      local p = Codec.pack(src, { ot = self.name, tid = self.opts.tid, sid = self.opts.sid }) -- round 5: the OT's ids
      if p and lx then p.lx = lx end
      if p then pcall(function() require("src.colosseum.plus.light.LightLink").onSend(m) end) end -- light1: the sender's Light ledger row (7.8)
      if p then
        mons[#mons + 1] = p
        self.mine[#self.mine + 1] = { index = i, member = m, packet = p }
      end
    end
  end
  self.blocked = el
  if self.mode == "trade" and not L.canTrade(party) then
    self.needTwo = true
  end
  self:send({ type = "c_party", mons = mons })
end

-- ------------------------------------------------------------ per frame

function L:update()
  if not self.ch then return end
  if self.ch.update then pcall(self.ch.update, self.ch) end
  -- what arrived first (a closed channel keeps its inbox: the last hash /
  -- c_done may be in it), then whether the link is gone
  local ok, msgs = pcall(self.ch.poll, self.ch)
  if ok and type(msgs) == "table" then
    for _, msg in ipairs(msgs) do
      if self.phase == "over" then break end
      local okH, err = pcall(self.handle, self, msg)
      if not okH then self:cancel("bad message: " .. tostring(err)) end
    end
  end
  if self.phase == "battle" then self:tryResolve() end
  if self.phase ~= "over" and self.ch.closed and not self.ch.closedByUs then
    -- round 9: the reason the world gave (ColoLinkWhy9), after its w_left had a moment to come
    local Why = require("src.colosseum.online.ColoLinkWhy9")
    if self.phase ~= "done" and not Why.settled(self, self.ch) then return end
    if self.phase == "done" then self:end_("traded")
    elseif self.phase == "commit" then
      self:end_("lost", ("%s Your POKeMON is held safe until you link with %s again."):format(Why.text(self.ch, self.peerName), tostring(self.peerName)))
    else self:end_("lost", Why.text(self.ch, self.peerName)) end
  end
end

function L:handle(msg)
  if type(msg) ~= "table" then return end
  local t = msg.type
  -- round 3: a message that is not Colosseum's before its hello: another game on the other end
  if type(t) ~= "string" then return end
  if t:sub(1, 2) ~= "c_" then
    -- round 5: a Colosseum guest with GEN 3 LINKS on says a cartridge-style hello first (ColoDirect)
    if t == "hello" and msg.family == "colosseum" then return end
    if not self.peerHello then return self:cancel("That player is not playing Pokemon Colosseum.") end
    return
  end
  if t == "c_hello" then
    if msg.mode ~= self.mode then return self:cancel("The other player picked something else.") end
    if type(msg.v) ~= "number" or msg.v < L.VERSION then return self:cancel("The other game is an older version: update it to link.") end
    self.peerHello = true
    local E = self:journal()
    if EscrowMod().validId(msg.pid) then self.peerId = msg.pid end
    if self.role == "guest" and self.mode == "trade" and EscrowMod().validId(msg.tid) then self.tid = msg.tid end
    -- a trade a lost link left open with this player: settle it first
    if self.peerId and self.opts.escrow ~= false then
      self:send({ type = "c_resume", list = E:with(self.peerId) })
    end
    self.peerName = type(msg.name) == "string" and msg.name or self.peerName
    -- round 9: their COLOSSEUM+ block (nil: vanilla) and whether the Light layer would run
    self.peerPlus = Plus9().cleanHello(msg.plus)
    if self.mode == "battle" and (self.myPlus ~= nil) ~= (self.peerPlus ~= nil) then -- onlmods2 (was onlmods1's "can't battle"): COLOSSEUM+ vs the original game battle under the ORIGINAL rules (ColoPlus9.classicBlock)
      self.classic = true -- onlmods2: no Light layer, no + moves; both machines run the disc's BattleRules
      local why = Plus9().classicBlock(self.mine, self.peerName) -- onlmods2: my + content the original game can't play
      if why then return self:cancel(why) end
    end
    self.lightOn = require("src.colosseum.online.ColoLight9").battleLight(self.myPlus, self.peerPlus, self.rules)
    if self.classic then self.lightOn = false end -- onlmods2: the original rules, on both machines
    -- round 3: their battle model (a trainer model the disc has, else ours stands in)
    if type(msg.tm) == "string" and self.opts.knownModel and self.opts.knownModel(msg.tm) then self.peerModel = msg.tm end
  elseif t == "c_party" then
    if type(msg.mons) ~= "table" or #msg.mons > 6 then return self:cancel("bad party") end
    local theirs = {}
    for i, p in ipairs(msg.mons) do
      local m, why = Codec.unpack(p, self.opts.data, { name = self.opts.speciesName })
      if not m and type(p) == "table" and type(p.mv) == "table" then -- onlmods2: name a COLOSSEUM+ move this (original) game can't represent
        for _, id in ipairs(p.mv) do
          if Plus9().isPlusMove(id) and not (self.opts.data and self.opts.data.moves and self.opts.data.moves[id]) then
            return self:cancel(("Their %s knows a HEART OF ORRE move the original game doesn't have. They can take it out of their party."):format(tostring(p.nm or ("POKeMON " .. i)))) -- cprename1
          end
        end
      end
      if not m then return self:cancel(("Their POKeMON %d: %s"):format(i, tostring(why))) end
      if Codec.isShadow(m) then return self:cancel("They sent a SHADOW POKeMON.") end
      -- round 9: a Light block restores into a COLOSSEUM+ save only (ColoPlus9.restoreLight)
      if p.lx ~= nil then pcall(function() Plus9().restoreLight(m, p.lx) end) end
      theirs[i] = { member = m, packet = p }
    end
    self.theirs = theirs
    self:partiesReady()
  elseif t == "c_offer" then
    local i = msg.i
    if i ~= nil and not (type(i) == "number" and self.theirs and self.theirs[i]) then return self:cancel("bad offer") end
    self.theirOffer = i
    self.theirOk = nil
    if self.myOk then self.myOk = nil end
    self:push({ kind = "offer", i = i })
  elseif t == "c_ok" then
    self.theirOk = { mine = msg.mine, theirs = msg.theirs }
    self:tryCommit()
  elseif t == "c_resume" then
    if type(msg.list) ~= "table" or #msg.list > 32 then return self:cancel("bad resume") end
    self:resume(msg.list)
  elseif t == "c_commit" then
    self:onCommit(msg)
  elseif t == "c_done" then
    self:onDone(msg)
  elseif t == "c_fin" then
    if type(msg.tid) == "string" then
      local e = self:journal():entry(msg.tid)
      if e and e.role == "guest" then self:journal():drop(msg.tid) end
      if msg.tid == self.tid and self.phase == "done" then self:end_("traded") self:close() end
    end
  elseif t == "c_rules" then
    if self.role ~= "guest" then return end
    if not L.FORMATS[msg.format] or type(msg.seed) ~= "number" then return self:cancel("bad rules") end
    self.rules = { format = msg.format, seed = math.floor(msg.seed) }
    -- round 4: the level rule (50 / 100; anything else = no rule)
    if msg.lv == 50 or msg.lv == 100 then self.rules.lv = msg.lv end
    -- round 3: the 3D scene's stage (a battle-field row; checked against the cache by ColoLinkBattle)
    if type(msg.stage) == "number" and msg.stage == math.floor(msg.stage) and msg.stage >= 0 and msg.stage < 4096 then
      self.rules.stage = msg.stage
    end
    self:partiesReady()
  elseif t == "c_act" then
    if type(msg.acts) ~= "table" or type(msg.turn) ~= "number" then return self:cancel("bad action") end
    self.peerActs = self.peerActs or {}
    self.peerActs[msg.turn] = msg.acts
  elseif t == "c_hash" then
    self.peerHash = self.peerHash or {}
    self.peerHash[msg.turn or -1] = msg.h
    self:checkHash()
  elseif t == "c_forfeit" then
    if self.b then self:end_("won", "The other player gave up.") else self:end_("cancelled", "The other player left.") end
    self:close()
  elseif t == "c_cancel" then
    -- round 3: the guest turned the commit down before swapping: the host's POKeMON comes back
    if self.phase == "commit" and self.role == "host" and msg.nc == true and self.escrow then
      local E = self:journal()
      local party = self.opts.party and self.opts.party() or {}
      EscrowMod().repair(party, self.escrow, "abort", self.opts.data)
      E:drop(self.escrow.tid)
      if self.opts.save then pcall(self.opts.save) end
      self.escrow = nil
    end
    self:end_("cancelled", type(msg.why) == "string" and msg.why or "The other player cancelled.")
    self:close()
  end
end

function L:partiesReady()
  if not self.theirs then return end
  if self.mode == "trade" then
    if self.phase == "hello" then
      self.phase = "pick"
      if self.needTwo then self:push({ kind = "rule", text = "two" }) end
      self:push({ kind = "ready" })
    end
    return
  end
  -- battle: the host deals the rules
  if self.role == "host" and not self.rules then
    local seed = self.opts.seed or math.floor((now() * 1000) % 2147483646) + 1
    local lv = (self.opts.lv == 50 or self.opts.lv == 100) and self.opts.lv or nil
    self.rules = { format = L.FORMATS[self.opts.format] and self.opts.format or "double", seed = seed, stage = self.opts.stage, lv = lv }
    self:send({ type = "c_rules", format = self.rules.format, seed = seed, stage = self.rules.stage, lv = lv })
  end
  if self.rules and self.phase == "hello" then
    if #self.mine == 0 or #self.theirs == 0 then
      return self:cancel(#self.mine == 0 and "You have no POKeMON that can link battle." or "They have no POKeMON that can link battle.")
    end
    -- round 5: the level rule refuses the entry (any member over it), the same verdict on both machines
    local mineOk, theirsOk = L.underRule(self.mine, self.rules.lv), L.underRule(self.theirs, self.rules.lv)
    if #mineOk < #self.mine or #theirsOk < #self.theirs then
      local line = (self.opts.lines and self.opts.lines.levelRule) or "There is at least one POKeMON that does not meet the level rule!"
      self:end_("cancelled", #mineOk < #self.mine and line or ("%s: %s"):format(tostring(self.peerName), line))
      self:close()
      return
    end
    self:startBattle()
  end
end

-- ------------------------------------------------------------ trade

function L:offer(i)
  if self.phase ~= "pick" and self.phase ~= "confirm" then return false end
  if i ~= nil and not self.mine[i] then return false end
  if self.needTwo and i ~= nil then return false, "two" end
  self.myOffer = i
  self.myOk = nil
  self:send({ type = "c_offer", i = i })
  self.phase = "pick"
  return true
end

function L:bothOffered() return self.myOffer ~= nil and self.theirOffer ~= nil end

function L:confirm()
  if not self:bothOffered() then return false end
  self.myOk = { mine = self.myOffer, theirs = self.theirOffer }
  self.phase = "confirm"
  self:send({ type = "c_ok", mine = self.myOffer, theirs = self.theirOffer })
  self:tryCommit()
  return true
end

function L:tryCommit()
  local a, b = self.myOk, self.theirOk
  if not (a and b) or self.phase == "done" or self.phase == "over" or self.phase == "commit" then return end
  if b.mine ~= a.theirs or b.theirs ~= a.mine then return end
  -- round 3: the host coordinates (ColoEscrow); the guest swaps on c_commit
  if self.role ~= "host" then return end
  local give, get = self.mine[a.mine], self.theirs[a.theirs]
  if not (give and get) then return self:cancel("trade lost its POKeMON") end
  local party = self.opts.party and self.opts.party() or {}
  if party[give.index] ~= give.member then return self:cancel("your party changed") end
  if not (self.peerId and self.tid) then return self:cancel("The other game can't trade safely: update it.") end
  local E = self:journal()
  local e = { tid = self.tid, peer = self.peerId, peerName = self.peerName, role = "host", state = "escrow",
              give = give.packet, gi = give.index, get = get.packet, at = os.time() }
  if not E:put(e) then return self:cancel("Couldn't write the trade journal.") end
  -- the very member offered leaves the party (not a search: a clone stays)
  table.remove(party, give.index)
  e.out = true
  if self.opts.save then pcall(self.opts.save) end
  E:put(e)
  self.phase = "commit"
  self.escrow = e
  self:send({ type = "c_commit", tid = self.tid, mine = a.mine, theirs = a.theirs })
end

-- guest: the host's POKeMON is in escrow; swap
function L:onCommit(msg)
  if self.role ~= "guest" or self.phase == "done" or self.phase == "over" then return end
  local a = self.myOk
  if not (a and msg.tid == self.tid and msg.mine == a.theirs and msg.theirs == a.mine) then return self:cancel("bad commit") end
  local give, get = self.mine[a.mine], self.theirs[a.theirs]
  if not (give and get) then return self:cancel("trade lost its POKeMON") end
  local party = self.opts.party and self.opts.party() or {}
  if party[give.index] ~= give.member then return self:cancel("your party changed") end
  local E = self:journal()
  local e = { tid = self.tid, peer = self.peerId or "?", peerName = self.peerName, role = "guest", state = "committed",
              give = give.packet, gi = give.index, get = get.packet, at = os.time() }
  if not E:put(e) then return self:cancel("Couldn't write the trade journal.") end
  local m = get.member
  m.ot = m.ot or self.peerName
  party[give.index] = m
  if self.opts.save then pcall(self.opts.save) end
  e.out, e.inn = true, true
  E:put(e)
  self.traded = { gave = give.member, got = m }
  self.phase = "done"
  self:send({ type = "c_done", tid = self.tid })
  self:push({ kind = "traded", gave = give.member, got = m })
end

-- host: the guest swapped; take its POKeMON, close the journal entry
function L:onDone(msg)
  if self.role ~= "host" or self.phase ~= "commit" or msg.tid ~= self.tid then return end
  local E = self:journal()
  local e = self.escrow
  local party = self.opts.party and self.opts.party() or {}
  EscrowMod().repair(party, e, "finish", self.opts.data)
  local m = party[math.max(1, math.min(e.gi or #party, #party))]
  if m then m.ot = m.ot or self.peerName end
  if self.opts.save then pcall(self.opts.save) end
  E:drop(self.tid)
  local give = self.myOk and self.mine[self.myOk.mine]
  self.traded = { gave = give and give.member, got = m }
  self.phase = "done"
  self:send({ type = "c_fin", tid = self.tid })
  self:push({ kind = "traded", gave = self.traded.gave, got = m })
  self:end_("traded")
end

-- the partner's open entries with us (c_resume): settle ours
function L:resume(list)
  if not self.peerId then return end
  local E = self:journal()
  local party = self.opts.party and self.opts.party() or {}
  local acts, changed = E:settle(self.peerId, list, party, self.opts.data)
  for _, x in ipairs(acts) do
    if x.act == "finish" or x.act == "abort" then self:send({ type = "c_fin", tid = x.tid }) end
  end
  if changed then
    if self.opts.save then pcall(self.opts.save) end
    self:sendParty()
  end
  if #acts > 0 then self:push({ kind = "resumed", acts = acts }) end
  self.resumed = acts
end

-- ------------------------------------------------------------ battle

-- the state hash of a battle (canonical: side 1 = the host's)
function L.hash(b)
  local parts = { tostring(b.turn) }
  for k = 1, 2 do
    local side = b.sides[k]
    for _, m in ipairs(side.party) do
      local st = m.stages or {}
      parts[#parts + 1] = ("%s:%d:%s:%d%d%d%d%d%d%d"):format(tostring(m.species), m.hp or -1, tostring(m.status or "-"),
        st.atk or 0, st.def or 0, st.spa or 0, st.spd or 0, st.spe or 0, st.acc or 0, st.eva or 0)
      for _, mv in ipairs(m.moves or {}) do parts[#parts + 1] = tostring(mv.pp) end
    end
    for i, m in ipairs(side.active) do parts[#parts + 1] = ("a%d=%s"):format(i, tostring(m and m.species)) end
  end
  local s = table.concat(parts, "|")
  local h = 5381
  for i = 1, #s do h = (h * 33 + s:byte(i)) % 4294967296 end
  return h
end

function L:startBattle()
  local bo = self.opts.battle
  if not bo then return self:cancel("no battle engine") end
  local R = require("src.colosseum.battle.BattleRules")
  local function srcs(list)
    local out = {}
    for _, e in ipairs(list) do out[#out + 1] = bo.src(e.packet) end
    return out
  end
  -- round 4: members over the level rule stay out (L.underRule, both machines alike)
  local mineIn, theirsIn = L.underRule(self.mine, self.rules.lv), L.underRule(self.theirs, self.rules.lv)
  local hostList = self.role == "host" and mineIn or theirsIn
  local guestList = self.role == "host" and theirsIn or mineIn
  local hostName = self.role == "host" and self.name or self.peerName
  local guestName = self.role == "host" and self.peerName or self.name
  self.b = R.new(bo.data, {
    { name = hostName, party = srcs(hostList) },
    { name = guestName, party = srcs(guestList) },
  }, { seed = self.rules.seed, double = self.rules.format == "double" })
  pcall(function() require("src.colosseum.plus.light.LightLink").onBattle(self) end) -- light1: the Light layer when both sides run it (7.8 / R7)
  self.me = self.role == "host" and 1 or 2
  self.turn = 1
  self.phase = "battle"
  self:push({ kind = "battle" })
end

-- round 4: the entries ({ member, packet }) a level rule keeps (lv nil / 100 = all), in order
function L.underRule(list, lv)
  local out = {}
  for _, e in ipairs(list or {}) do
    local m = e.member
    if not lv or lv >= 100 or (type(m) == "table" and (tonumber(m.level) or 0) <= lv) then out[#out + 1] = e end
  end
  return out
end

function L:mySide() return self.b and self.b.sides[self.me] end
function L:foeSide() return self.b and self.b.sides[3 - self.me] end

-- my choices for this turn: { { slot, move (index, 0 = Struggle), tside, tslot } }
function L:choose(acts)
  if self.phase ~= "battle" or self.myActs then return false end
  self.myActs = acts
  self:send({ type = "c_act", turn = self.turn, acts = acts })
  self:tryResolve()
  return true
end

local function toAction(b, sideK, a)
  local side = b.sides[sideK]
  local m = side and side.active[tonumber(a.slot) or 0]
  if not m then return nil end
  local R = require("src.colosseum.battle.BattleRules")
  local move = tonumber(a.move) or 1
  if move ~= 0 and not m.moves[move] then move = 1 end
  if move ~= 0 and m.moves[move] and m.moves[move].pp <= 0 then
    local any = false
    for _, s in ipairs(m.moves) do if s.pp > 0 then any = true end end
    if not any then move = 0 end
  end
  local ts = b.sides[tonumber(a.tside) or R.foe(sideK)]
  local target = ts and ts.active[tonumber(a.tslot) or 1]
  return { mon = m, move = move, target = target }
end

function L:tryResolve()
  local peer = self.peerActs and self.peerActs[self.turn]
  if not (self.myActs and peer) or self.phase ~= "battle" then return end
  local R = require("src.colosseum.battle.BattleRules")
  local b = self.b
  -- canonical order: the host's side, then the guest's, each by slot
  local hostActs = self.me == 1 and self.myActs or peer
  local guestActs = self.me == 1 and peer or self.myActs
  local actions = {}
  local function add(k, list)
    local bySlot = {}
    for _, a in ipairs(list) do if type(a) == "table" then bySlot[tonumber(a.slot) or 0] = a end end
    for slot = 1, #b.sides[k].active do
      local a = bySlot[slot]
      local m = b.sides[k].active[slot]
      if m and R.alive(m) then
        local act = a and toAction(b, k, a) or { mon = m, move = 1 }
        actions[#actions + 1] = act
      end
    end
  end
  add(1, hostActs)
  add(2, guestActs)
  local ev = R.turn(b, actions)
  self.peerActs[self.turn] = nil
  self.myActs = nil
  local h = L.hash(b)
  self.myHash = self.myHash or {}
  self.myHash[self.turn] = h
  self:send({ type = "c_hash", turn = self.turn, h = h })
  self:push({ kind = "turn", turn = self.turn, events = ev })
  self.lastTurn = self.turn
  self.turn = self.turn + 1
  if b.over then
    -- b.over is side 1's view
    local won = (b.over == "won") == (self.me == 1)
    self.pendingEnd = won and "won" or "lost"
  end
  self:checkHash()
end

function L:checkHash()
  if not (self.myHash and self.peerHash) then return end
  for turn, h in pairs(self.peerHash) do
    local mine = self.myHash[turn]
    if mine ~= nil then
      if mine ~= h then
        self.desync = turn
        self:send({ type = "c_cancel", why = "desync" })
        self:end_("desync", "The link was lost (the two battles differ).")
        self:close()
        return
      end
      self.peerHash[turn] = nil
      self.verified = (self.verified or 0) + 1
      self.lastVerified = math.max(self.lastVerified or 0, turn)
    end
  end
  -- the battle is over once both machines agree on its last turn
  if self.pendingEnd and (self.lastVerified or 0) >= (self.lastTurn or 0) then
    local r = self.pendingEnd
    self.pendingEnd = nil
    self:end_(r, nil)
    self:close()
  end
end

-- ------------------------------------------------------------ the world host's checks

-- WorldHost:inspect only knows the cartridge messages (party / pick); a
-- Colosseum session's c_party / c_offer are checked here: every packet
-- ColoMonCodec.check (plus species / moves when the host has the cache:
-- L.hostData), no SHADOW POKeMON in a party, an offer inside the party.
-- Installed at run time (the game hosting a world: ColoWorld.hostWorld; the
-- hub thread: ColoHubWorld.data), WorldHost.lua untouched.
L.hostData = nil

-- onlmods2: every move the host's (disc) data lacks is a COLOSSEUM+ move number
function L.onlyPlusMovesMissing(p, data)
  if not (type(p) == "table" and type(p.mv) == "table" and data and data.moves) then return false end
  local okP, P9 = pcall(Plus9)
  if not okP then return false end
  for _, id in ipairs(p.mv) do
    if not data.moves[id] and not P9.isPlusMove(id) then return false end
  end
  local okC = Codec.check(p)
  return okC == true
end

function L.inspectColo(sess, from, msg)
  local t = msg.type
  if t == "c_party" then
    local mons = msg.mons
    if type(mons) ~= "table" or #mons > 6 then return false, "bad party" end
    for i, p in ipairs(mons) do
      local ok, why = Codec.validate(p, L.hostData)
      if not ok and why == "no such move" and L.onlyPlusMovesMissing(p, L.hostData) then ok = true end -- onlmods2: a COLOSSEUM+ move is the two players' business (the receiving game names it / refuses it), not a bad packet
      if not ok then return false, ("party slot %d: %s"):format(i, tostring(why)) end
      if Codec.isShadow(p) then return false, ("party slot %d: a SHADOW POKeMON"):format(i) end
    end
    sess.coloSeen = sess.coloSeen or {}
    sess.coloSeen[from] = #mons
  elseif t == "c_offer" then
    local n = sess.coloSeen and sess.coloSeen[from]
    local i = msg.i
    if i ~= nil and not (n and type(i) == "number" and i == math.floor(i) and i >= 1 and i <= n) then
      return false, "bad offer"
    end
  elseif t == "c_act" then
    if type(msg.acts) ~= "table" or #msg.acts > 2 then return false, "bad action" end
  elseif t == "c_resume" then
    if type(msg.list) ~= "table" or #msg.list > 32 then return false, "bad resume" end
  end
  return true
end

function L.installHostCheck()
  local ok, WH = pcall(require, "src.online.world.WorldHost")
  if not ok or type(WH) ~= "table" or WH._coloInspect then return end
  local orig = WH.inspect
  WH._coloInspect = orig
  WH.inspect = function(self, sess, from, msg)
    if type(msg) == "table" and type(msg.type) == "string" and msg.type:sub(1, 2) == "c_" then
      return L.inspectColo(sess, from, msg)
    end
    return orig(self, sess, from, msg)
  end
end

function L:forfeit()
  self:send({ type = "c_forfeit" })
  self:end_(self.b and "lost" or "cancelled", "You gave up.")
  self:close()
end

return L
