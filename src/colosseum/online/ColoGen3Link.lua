-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- A TRADE BETWEEN COLOSSEUM AND A GEN 3 CARTRIDGE GAME (online round 5).
--
-- The cartridge side runs its own LINK unchanged (src/link/LinkState +
-- Protocol.TradeSession over the Connector channel). Colosseum speaks that
-- protocol here, so a Ruby / Sapphire / Emerald / FireRed / LeafGreen port
-- needs nothing new except MonCodec's one resolve line (ColoGen3.resolve):
--
--   hello     Handshake.hello-shaped (ColoCompat: game / family "colosseum",
--             gen 3, nationalDex = true); the host's carries mode "trade".
--             Handshake.checkCompat -> "family" both ways (CompatRules links
--             registered by ColoGen3.registerCompat).
--   party     { type = "party", mons = { MonCodec gen-3 packets } }: ours are
--             ColoGen3.toGen3 packets (numbers, `coloWire`), gated by
--             CompatRules.canSend; theirs go through CompatRules.canReceive
--             and ColoGen3.fromGen3 -> Colosseum party members. One that
--             can't be rebuilt ends the trade (a strict session's rule: a
--             dropped row would slide the indices).
--   pick      { type = "pick", index = position in the sender's list }
--   confirm   { type = "confirm", ok } (both yes = the swap, a no = cancelled)
--   bye       the other side left
--
-- The object has ColoLink's trade surface (phase hello / pick / confirm /
-- done / over, mine, theirs, blocked, myOffer, theirOffer, offer, confirm,
-- cancel, end_, popEvent, traded) so ColoLinkScreens.trade and the disc's
-- trade scene (ColoTradeScene) run on it unchanged.
--
-- RECONSTRUCTED: no escrow (the cartridge protocol swaps when both say yes,
-- as the cartridges' own link does); battles with a Gen 3 game are not
-- offered (the cartridge's family battles are host-authoritative snapshots
-- of its own engine: not ported to Colosseum's BattleRules yet).
-- No game data in this file.

local L = {}
L.__index = L

L.WAIT = 120 -- seconds without the other side's party before giving up

local function G3() return require("src.colosseum.online.ColoGen3") end
local function Codec() return require("src.colosseum.online.ColoMonCodec") end
local function now() return (love and love.timer and love.timer.getTime()) or os.clock() end

-- the hello Colosseum sends a cartridge game (mode = "trade" on the host)
function L.hello(name, mode)
  local C = require("src.colosseum.online.ColoCompat")
  C.register()
  pcall(function() G3().registerCompat(require("src.online.CompatRules")) end)
  local h = C.hello(name, nil)
  h.mode = mode
  h.mapSet, h.look = nil, nil
  h.nationalDex = true
  -- trade only: a cartridge reads `features` for what both can do
  h.features = { "trade" }
  return h
end

-- opts: { channel, role = "host" | "guest", name, peerHello, party = fn,
--         ctx = ColoGen3.ctxFromCache(...), ids = { tid, sid, ot }, save = fn,
--         lines = { shadowTrade } }
function L.new(opts)
  local self = setmetatable({ opts = opts, ch = opts.channel, role = opts.role or "guest", mode = "trade",
                              name = opts.name or "WES", phase = "hello", events = {}, mine = {}, theirs = nil,
                              blocked = {}, t0 = now(), gen3 = true }, L)
  local ph = opts.peerHello
  self.peerHello = ph
  self.peerName = type(ph) == "table" and type(ph.name) == "string" and ph.name:sub(1, 16) or "?"
  self.myHello = L.hello(self.name, self.role == "host" and "trade" or nil)
  if not opts.helloSent then self:send(self.myHello) end
  local Handshake = require("src.link.Handshake")
  self.verdict, self.reason = Handshake.checkCompat(self.myHello, ph)
  if self.verdict ~= "family" then
    self:end_("cancelled", "These two games can't link.")
    self:send({ type = "bye" })
    return self
  end
  self:sendParty()
  return self
end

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
  if self.phase ~= "done" and self.phase ~= "over" then self:send({ type = "bye" }) end
  self:end_("cancelled", why)
  self:close()
end

function L:close()
  if self.ch and not self.ch.closedByUs then pcall(self.ch.close, self.ch) end
end

-- ------------------------------------------------------------ parties

function L:sendParty()
  local party = self.opts.party and self.opts.party() or {}
  local ColoLink = require("src.colosseum.online.ColoLink")
  local el = ColoLink.eligible("trade", party, self.opts.lines)
  local CR = require("src.online.CompatRules")
  local ids = self.opts.ids or {}
  local mons = {}
  self.mine = {}
  for i, m in ipairs(party) do
    local e = el[i]
    if e and e.ok then
      local p = Codec().pack(m, { ot = ids.ot or self.name, tid = ids.tid, sid = ids.sid })
      local q, why = nil, "not a POKeMON"
      if p then q, why = G3().toGen3(p, self.opts.ctx) end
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
  self.needTwo = not ColoLink.canTrade(party) or nil
  self:send({ type = "party", mons = mons })
end

function L:takeParty(list)
  local CR = require("src.online.CompatRules")
  self.theirs = {}
  for _, q in ipairs(type(list) == "table" and list or {}) do
    local ok, why = CR.canReceive(q, self.myHello, self.peerHello)
    local m
    if ok then m, why = G3().fromGen3(q, self.opts.ctx) end
    if not m then
      self:send({ type = "bye" })
      return self:end_("cancelled", ("%s can't come to COLOSSEUM:\n%s"):format(
        tostring(type(q) == "table" and (q.nickname or q.species) or "A POKeMON"), tostring(why)))
    end
    self.theirs[#self.theirs + 1] = { member = m, packet = q }
  end
  if self.phase == "hello" then self.phase = "pick" end
  self:push({ kind = "party" })
end

-- ------------------------------------------------------------ per frame

function L:update()
  if not self.ch or self.phase == "over" then return end
  if self.ch.update then pcall(self.ch.update, self.ch) end
  local ok, msgs = pcall(self.ch.poll, self.ch)
  if ok and type(msgs) == "table" then
    for _, msg in ipairs(msgs) do
      if self.phase == "over" then break end
      self:handle(msg)
    end
  end
  if self.phase ~= "over" and self.phase ~= "done" and self.ch.closed then
    -- round 9: the reason the world gave (ColoLinkWhy9)
    local Why = require("src.colosseum.online.ColoLinkWhy9")
    if not Why.settled(self, self.ch) then return end
    self:end_("cancelled", Why.text(self.ch, self.peerName))
  end
  if self.phase == "hello" and now() - self.t0 > L.WAIT then
    self:cancel("The other game didn't answer.")
  end
end

function L:handle(msg)
  if type(msg) ~= "table" then return end
  local t = msg.type
  if t == "hello" then
    -- a repeat (or the hello arriving after we started): keep the first
    return
  elseif t == "party" then
    if self.theirs == nil then self:takeParty(msg.mons) end
  elseif t == "pick" then
    local i = tonumber(msg.index)
    if not (i and self.theirs and self.theirs[i]) then return self:cancel("The link started out of order.") end
    self.theirOffer = i
    self:push({ kind = "offer", index = i })
  elseif t == "confirm" then
    self.theirConfirm = msg.ok == true
    if not self.theirConfirm then
      return self:end_("cancelled", ("%s cancelled the trade."):format(tostring(self.peerName)))
    end
    self:advance()
  elseif t == "bye" then
    self:end_("cancelled", ("%s left."):format(tostring(self.peerName)))
  end
end

function L:bothOffered() return self.myOffer ~= nil and self.theirOffer ~= nil end

-- k = position in self.mine; nil = say NO to the offer on the table
function L:offer(k)
  if self.phase ~= "pick" then return false end
  if k == nil then
    if self:bothOffered() then
      self:send({ type = "confirm", ok = false })
      self:end_("cancelled", "The trade was cancelled.")
    end
    return true
  end
  if self.needTwo then return false, "two" end
  if self.myOffer ~= nil or not self.mine[k] then return false end
  self.myOffer = k
  self:send({ type = "pick", index = k })
  return true
end

function L:confirm()
  if self.phase ~= "pick" or not self:bothOffered() then return false end
  self.myConfirm = true
  self.phase = "confirm"
  self:send({ type = "confirm", ok = true })
  self:advance()
  return true
end

function L:advance()
  if self.myConfirm and self.theirConfirm and self.phase == "confirm" then
    self:apply()
  end
end

-- both said yes: the member in the slot is replaced, the field saves
function L:apply()
  local party = self.opts.party and self.opts.party() or {}
  local mine = self.mine[self.myOffer]
  local theirs = self.theirs[self.theirOffer]
  if not (mine and theirs) or party[mine.index] ~= mine.member then
    return self:end_("cancelled", "The party changed during the trade.")
  end
  party[mine.index] = theirs.member
  if self.opts.save then pcall(self.opts.save) end
  self.traded = { got = theirs.member, gave = mine.member }
  self.phase = "done"
  self:push({ kind = "traded", got = theirs.member, gave = mine.member })
end

return L
