-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- WHOSE POKeMON IS WHOSE IN A CO-OP BATTLE (onlinebusy1; user reports: "SWITCH POKeMON shows the OTHER
-- player's party", "the partner's POKeMON gets thrown out automatically"). ColoCoopBattle's side holds both
-- players' POKeMON (m.coopOwner = 1 the battle host, 2 the partner). This makes the ownership explicit
-- on every screen and every send-out:
--   * THE PARTY PAGE (SWITCH, an item's target, a fainted POKeMON's replacement) lists only this
--     player's own POKeMON: while the page is up (draw / keys) the side's list is the owner's list
--     (`own`), and it is the real list again before any choice leaves the page (nextChooser), so the
--     wire's party indices stay the real side's.
--   * A FAINTED POKeMON is replaced by ITS OWNER, on the owner's game: the battle's rules still name a
--     pick when the turn is resolved (the host's engine), but at that send-out event the owner's game
--     opens its party page (own POKeMON only) and the other game waits ("Waiting for <name>...") for
--     the owner's pick: co_ko { bid, seq, slot, to = real party index }. Both games count those events
--     in playback order (seq), so they agree which send-out a pick belongs to; the pick goes through
--     FixCore1.applyChoice (the same swap a solo player's page makes) on both, and the host's state
--     after the next turn (adopted by the partner) carries it. With one POKeMON left there is nothing
--     to ask. A game whose mate is gone (or never answers within WAIT) keeps the rules' pick.
-- No game data in this file.

local M = {}

M.WAIT = 90           -- seconds a game waits for the other player's pick
M.stats = { pages = 0, ownPicks = 0, remotePicks = 0, waited = 0, timeouts = 0, sent = 0 }

local function now() return (love and love.timer and love.timer.getTime()) or os.clock() end
local function R() return require("src.colosseum.battle.BattleRules") end
local function FC() return require("src.colosseum.battle.FixCore1") end
local function CB() return require("src.colosseum.online.ColoCoopBattle") end

-- the owner's members of the side, in side order
function M.own(b, owner)
  local out = {}
  for _, m in ipairs(b.sides[1].party) do if m.coopOwner == owner then out[#out + 1] = m end end
  return out
end

-- the owner's able POKeMON not out (the replacement candidates)
function M.bench(b, owner, e)
  local side = b.sides[1]
  local out = {}
  for _, m in ipairs(side.party) do
    local inUse = false
    for _, a in ipairs(side.active) do if a == m and not (e and e.mon == m) then inUse = true end end
    if m.coopOwner == owner and R().alive(m) and not inUse then out[#out + 1] = m end
  end
  return out
end

-- a fainted POKeMON's send-out at the head of the queue (not handled yet)
local function koAtHead(self)
  local q = self.queue and self.queue[1]
  if q and q.t == "switch" and q.side == 1 and q.out and q.mon and not R().alive(q.out) and not q.coopKo then return q end
  return nil
end

-- the party page shows the owner's list (page up = command party stage, or this module's KO page)
local function pageUp(self)
  if self.phase == "ko19" and self.ko and self.ko.coopOwn then return true end
  local c = self.cmd
  return self.phase == "command" and c ~= nil and c.stage == "party"
end

local function withOwn(self, fn, ...)
  local ctx = self.coop
  if not (ctx and pageUp(self)) or self._coopReal then return fn(self, ...) end
  local side = self.b.sides[1]
  local real = side.party
  self._coopReal = real
  side.party = M.own(self.b, ctx.me)
  local r = { pcall(fn, self, ...) }
  if self._coopReal == real then side.party = real end
  self._coopReal = nil
  if not r[1] then error(r[2], 0) end
  return (table.unpack or unpack)(r, 2)
end

local function restoreReal(self)
  if self._coopReal then
    self.b.sides[1].party = self._coopReal
    self._coopReal = nil
  end
end

-- a pick (this game's or the wire's) on the KO event: the real side's POKeMON `m`
local function apply(self, q, m)
  if m and m ~= q.mon then
    pcall(FC().applyChoice, self.b, self.queue, q, m)
  end
  q.coopKo = "done"
end

function M.install(b, ctx)
  if b._coopOwn then return end
  b._coopOwn = true
  ctx.koSeq = 0
  ctx.koPicks = {}

  local oKey, oDraw, oNextCh, oNext = b.keypressed, b.draw, b.nextChooser, b.next
  function b.keypressed(self, key)
    local ko = self.phase == "ko19" and self.ko and self.ko.coopOwn and self.ko or nil
    local r = withOwn(self, oKey, key)
    if ko and self.ko == nil then
      -- this player's pick: the other game is told (the real side's index)
      local q = ko.e
      local to
      for i, m in ipairs(self.b.sides[1].party) do if m == q.mon then to = i end end
      q.coopKo = "done"
      M.stats.ownPicks = M.stats.ownPicks + 1
      if to and not ctx.gone and not ctx.over then
        local peer = ctx.role == "host" and ctx.mate or ctx.host
        CB().send(peer, { type = "co_ko", bid = ctx.bid, seq = ko.seq, slot = q.slot, to = to })
        M.stats.sent = M.stats.sent + 1
      end
    end
    return r
  end
  function b.draw(self, ...) return withOwn(self, oDraw, ...) end
  function b.nextChooser(self, ...)
    restoreReal(self)
    return oNextCh(self, ...)
  end

  function b.next(self, ...)
    -- a page or a wait holds the queue (the send-out plays once the pick is in)
    if ctx.koWait or (self.ko and self.ko.coopOwn) then return end
    local q = koAtHead(self)
    if q then
      ctx.koSeq = ctx.koSeq + 1
      q.coopSeq = ctx.koSeq
      local owner = q.out.coopOwner
      local bench = M.bench(self.b, owner, q)
      if #bench <= 1 then
        if bench[1] then apply(self, q, bench[1]) else q.coopKo = "none" end
      elseif owner == ctx.me then
        -- this player's own POKeMON fainted: its own page (own list), no cancel
        self.ko = { e = q, sel = 1, purpose = "ko", stage = "party", fc1 = true, coopOwn = true, seq = ctx.koSeq }
        for i, m in ipairs(M.own(self.b, ctx.me)) do if m == q.mon then self.ko.sel = i end end
        self.phase = "ko19"
        self.cur = nil
        q.coopKo = "asked"
        M.stats.pages = M.stats.pages + 1
        return
      elseif ctx.gone or ctx.over then
        q.coopKo = "rules"
      else
        -- the other player's: wait for their pick
        local pick = ctx.koPicks[ctx.koSeq]
        if pick then
          M.take(self, q, pick)
        else
          q.coopKo = "wait"
          ctx.koWait = { q = q, seq = ctx.koSeq, at = now() }
          ctx.waitFrom = now()
          self.phase = "coopwait"
          self.cur = nil
          M.stats.waited = M.stats.waited + 1
          return
        end
      end
    end
    return oNext(self, ...)
  end
  return b
end

-- the other player's pick for KO event q
function M.take(self, q, pick)
  local ctx = self.coop
  local side = self.b.sides[1]
  local m = side.party[tonumber(pick.to) or 0]
  local owner = q.out and q.out.coopOwner
  local ok = m and m.coopOwner == owner and R().alive(m)
  if ok then for _, a in ipairs(side.active) do if a == m and m ~= q.mon then ok = false end end end
  apply(self, q, ok and m or nil)
  M.stats.remotePicks = M.stats.remotePicks + 1
  ctx.koPicks[q.coopSeq or 0] = nil
end

-- per frame (hostUpdate / partnerUpdate): a waited-for pick, or the cap
function M.tick(self)
  local ctx = self.coop
  local w = ctx and ctx.koWait
  if not w then return end
  local pick = ctx.koPicks[w.seq]
  if pick or ctx.gone or ctx.over or now() - w.at > M.WAIT then
    ctx.koWait = nil
    if pick then M.take(self, w.q, pick)
    else
      w.q.coopKo = "rules"
      M.stats.timeouts = M.stats.timeouts + 1
    end
    if self.phase == "coopwait" then self.phase = "play" end
    ctx.waitFrom = nil
  end
end

-- a co_ko on either game
function M.msg(b, m)
  local ctx = b and b.coop
  if not (ctx and m and m.type == "co_ko" and m.bid == ctx.bid) then return false end
  local seq = tonumber(m.seq)
  if seq then ctx.koPicks[seq] = { slot = tonumber(m.slot), to = tonumber(m.to) } end
  M.tick(b)
  return true
end

return M
