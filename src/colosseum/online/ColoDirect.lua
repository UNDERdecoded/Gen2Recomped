-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- A DIRECT COLOSSEUM LINK: A TRADE OR A BATTLE WITHOUT A WORLD (online round 3).
--
-- What the cartridge games' LINK > HOST / JOIN do (src/link/LinkState over
-- the Connector ladder: LAN, the router's mapping, the friend's hub, the
-- typed address; never the relay), for Colosseum's two-player sessions:
--
--   HOST   D.host(ctx, mode, format): Connector.host (one guest) -> a
--          SESSION code (InviteCode kind 0, what the launcher's JOIN
--          FRIEND and every game's JOIN read). When the guest is in, the
--          session goes to ColoLink as the inviter ("host" role) with the
--          mode the host picked.
--   GUEST  D.join(ctx, code): Connector.join -> the channel; the HOST's
--          first message (ColoLink's c_hello) says the mode, so the guest
--          never has to pick: the session goes to ColoLink as "guest" with
--          that mode. A first message that is not a Colosseum one (a
--          cartridge game's hello) ends it: "That code is from another game."
--
-- The channel handed on is the Connector's own Net-API channel (send / poll /
-- update / close / closed / error), the same surface the world's session
-- channel has, so ColoLink runs unchanged over either. The messages read
-- before the mode was known are given back first (D.replay).
--
-- One session at a time; not while in a world (both would want the port).
--
-- Round 5, GEN 3 cross-play (ColoGen3, the GEN 3 LINKS setting): a
-- cartridge game's first message is its Handshake hello. As the GUEST, a
-- Ruby / Sapphire / Emerald / FireRed / LeafGreen host's hello (mode trade)
-- hands the channel to ColoGen3Link; as the HOST of a TRADE, the guest's
-- first message is read for D.PEEK seconds (a cartridge guest says hello
-- the moment it is in; a Colosseum guest says nothing until c_hello) and a
-- cartridge hello goes to ColoGen3Link, anything else to ColoLink.
-- No game data in this file.

local D = {}

D.WAIT_HELLO = 60     -- seconds a guest waits for the host's first message (round 5: 60, a cartridge host picks TRADE first)
D.PEEK = 1.5          -- round 5: seconds a TRADE host listens for a cartridge guest's hello
D.HOST_TIMEOUT = 0    -- 0 = the host's code stays up until cancelled
D.MODES = { trade = true, battle = true }
D.FORMATS = { double = true, single = true }

D.session = nil
D.handler = nil       -- function(ev): ColoOnline's startLink (ev = { kind = "session", channel, role, mode, format, peerName })
D.notice = nil

local function now() return (love and love.timer and love.timer.getTime()) or os.clock() end
local function log(fmt, ...)
  local msg = select("#", ...) > 0 and fmt:format(...) or fmt
  pcall(function() require("src.core.Logger").info("colosseum direct: %s", msg) end)
end

-- a channel whose first messages were already read: poll gives them back first
function D.replay(ch, first)
  local w = { inner = ch, first = first or {} }
  function w:send(msg) return self.inner:send(msg) end
  function w:update() if self.inner.update then return self.inner:update() end end
  function w:poll()
    local out = {}
    for _, m in ipairs(self.first) do out[#out + 1] = m end
    self.first = {}
    local ok, more = pcall(self.inner.poll, self.inner)
    if ok and type(more) == "table" then for _, m in ipairs(more) do out[#out + 1] = m end end
    self.closed, self.error = self.inner.closed, self.inner.error
    return out
  end
  function w:close()
    self.closedByUs = true
    self.closed = true
    return self.inner:close()
  end
  w.closed, w.error = ch.closed, ch.error
  return w
end

-- the host's first message -> mode, format, name | nil, why
function D.readHello(msg)
  if type(msg) ~= "table" then return nil, "bad message" end
  if type(msg.type) ~= "string" or msg.type:sub(1, 2) ~= "c_" then return nil, "That code is from another game." end
  if msg.type ~= "c_hello" then return nil, "The link started out of order." end
  if not D.MODES[msg.mode] then return nil, "The other player picked something this game can't do." end
  local name = type(msg.name) == "string" and msg.name:sub(1, 16) or "?"
  return msg.mode, name
end

local function connectorOpts(ctx)
  local CW = require("src.colosseum.online.ColoWorld")
  local o = CW.hostOptions(ctx)
  o.maxPeers, o.kind = 1, 0
  o.allowRelay, o.relayHost = false, false
  return o
end

-- ------------------------------------------------------------ host
function D.host(ctx, mode, format)
  if not D.MODES[mode] then return nil, "unknown mode" end
  if D.session then D.cancel() end
  local CW = require("src.colosseum.online.ColoWorld")
  if CW.current and CW.current() then return nil, "Leave the world first." end
  local Connector = require("src.online.net.Connector")
  local ok, h = pcall(Connector.host, connectorOpts(ctx))
  if not ok then return nil, tostring(h) end
  D.session = { role = "host", mode = mode, format = D.FORMATS[format] and format or (mode == "battle" and "double" or nil),
                connector = h, state = "opening", t0 = now(), ctx = ctx }
  log("hosting a %s", mode)
  return D.session
end

-- the code to give the friend (nil, why while the address is not known yet)
function D.code()
  local s = D.session
  if not (s and s.role == "host") then return nil end
  local c = s.connector
  if not c or c.state == "starting" or c.pending then return nil, "starting" end
  if c.state == "failed" then return nil, c.reason end
  local fields = c:inviteFields()
  if not fields then return nil, "no address" end
  if s.codeFor ~= c then
    local InviteCode = require("src.online.InviteCode")
    fields.kind = "session"
    local display, _, warning = InviteCode.encode(fields)
    s.code, s.warning, s.codeFor = display, warning, c
  end
  return s.code, s.warning
end

-- ------------------------------------------------------------ guest
function D.join(ctx, invite, opts)
  opts = opts or {}
  if D.session then D.cancel() end
  local InviteCode = require("src.online.InviteCode")
  local Util = require("src.online.net.Util")
  if type(invite) == "string" then
    local dec, why = InviteCode.findInText and InviteCode.findInText(invite, Util.lanIP())
    if not dec then dec, why = InviteCode.decode(invite, Util.lanIP()) end
    if not dec then return nil, why or "That code doesn't read." end
    invite = dec
  end
  if type(invite) ~= "table" then return nil, "no code" end
  if invite.kind == "world" or invite.kindId == 1 then return nil, "That is a world code." end
  local CW = require("src.colosseum.online.ColoWorld")
  if CW.current and CW.current() then CW.leave() end
  local Connector = require("src.online.net.Connector")
  local ok, job = pcall(Connector.join, invite, { maxPeers = 1, allowRelay = false, port = opts.port,
                                                   driver = opts.driver, timeouts = opts.timeouts })
  if not ok then return nil, tostring(job) end
  D.session = { role = "guest", job = job, state = "joining", t0 = now(), ctx = ctx }
  log("joining a direct link")
  return D.session
end

-- ------------------------------------------------------------ per frame
function D.fail(why)
  local s = D.session
  D.session = nil
  if s then
    if s.channel and not s.handed then pcall(s.channel.close, s.channel) end
    if s.connector then pcall(s.connector.close, s.connector) end
    if s.job and s.job.cancel and s.job.state == "trying" then pcall(s.job.cancel, s.job) end
  end
  D.notice = why
  log("ended: %s", tostring(why))
end

function D.cancel()
  local s = D.session
  if not s then return end
  D.session = nil
  if s.channel and not s.handed then pcall(s.channel.close, s.channel) end
  if s.connector and not s.handed then pcall(s.connector.close, s.connector) end
  if s.job and s.job.cancel and s.job.state == "trying" then pcall(s.job.cancel, s.job) end
end

function D.hand(s, ev)
  s.handed = true
  s.state = "linked"
  ev.kind = "session"
  local ok, err = true, nil
  if D.handler then ok, err = pcall(D.handler, ev) end
  if not ok or not D.handler then
    pcall(ev.channel.close, ev.channel)
    D.fail(ok and "Nothing to run the link." or tostring(err))
    return
  end
  -- the session now belongs to the link; the connector's socket goes with the channel
end

function D.tick()
  local s = D.session
  if not s or s.handed then return end
  if s.role == "host" then
    local c = s.connector
    pcall(c.update, c)
    if c.state == "failed" then return D.fail("Couldn't open the link:\n" .. tostring(c.reason)) end
    if c.state == "connected" and c.channel and not s.channel then
      s.channel, s.peekT = c.channel, now()
    end
    if s.channel then
      -- round 5: a TRADE host with GEN 3 LINKS on listens first (a cartridge guest's hello)
      local G3 = require("src.colosseum.online.ColoGen3")
      -- round 6: a BATTLE host listens too (a cartridge guest can't be served: it needs the host's engine)
      local peek = (s.mode == "trade" or s.mode == "battle") and G3.enabled()
      local first = {}
      if peek then
        local ch = s.channel
        if ch.update then pcall(ch.update, ch) end
        local ok, msgs = pcall(ch.poll, ch)
        if ok and type(msgs) == "table" then first = msgs end
        for i, m in ipairs(first) do
          if type(m) == "table" and m.type == "hello" and m.family == "colosseum" then
            -- a Colosseum guest with GEN 3 LINKS on: its hello says so; ColoLink as before
            table.remove(first, i)
            break
          end
          if type(m) == "table" and m.type == "hello" then
            local fam, why = G3.acceptsHello(m)
            if not fam then return D.fail(why) end
            if s.mode == "battle" then
              pcall(ch.send, ch, { type = "bye" })
              return D.fail("A GEN 3 game hosts its own battles: ask your friend for their BATTLE code and enter it here.")
            end
            local rest = {}
            for j = i + 1, #first do rest[#rest + 1] = first[j] end
            D.hand(s, { channel = D.replay(ch, rest), role = "host", mode = "trade", gen3 = true, hello = m,
                        peerName = type(m.name) == "string" and m.name:sub(1, 16) or "?" })
            return
          end
        end
      end
      if not peek or #first > 0 or now() - s.peekT > D.PEEK then
        D.hand(s, { channel = (#first > 0) and D.replay(s.channel, first) or s.channel, role = "host", mode = s.mode,
                    format = s.format, peerName = "?" })
      end
    end
  else
    local j = s.job
    if s.state == "joining" then
      pcall(j.update, j)
      if j.state == "failed" then return D.fail("Couldn't reach that player:\n" .. tostring(j.reason)) end
      if j.state == "connected" and j.channel then
        s.channel, s.state, s.helloT = j.channel, "hello", now()
        -- round 5: with GEN 3 LINKS on, say who we are at once, as a cartridge guest does
        -- (a cartridge host decides on the first message it reads)
        if require("src.colosseum.online.ColoGen3").enabled() then
          local name = s.ctx and s.ctx.name or "WES"
          pcall(j.channel.send, j.channel, require("src.colosseum.online.ColoGen3Battle").hello(name)) -- round 6: trade + battle
          s.helloSent = true
        end
      end
    end
    if s.state == "hello" then
      local ch = s.channel
      if ch.update then pcall(ch.update, ch) end
      local ok, msgs = pcall(ch.poll, ch)
      if ok and type(msgs) == "table" and #msgs > 0 then
        -- round 5: a Gen 3 cartridge host (its Handshake hello carries the mode)
        local m1 = msgs[1]
        if type(m1) == "table" and m1.type == "hello" then
          local fam, why = require("src.colosseum.online.ColoGen3").acceptsHello(m1)
          if not fam then return D.fail(why) end
          -- round 6: a cartridge BATTLE host too (ColoGen3Battle joins its host-authoritative battle)
          if m1.mode ~= "trade" and m1.mode ~= "battle" then return D.fail("That game wants a link Colosseum can't do.") end
          local rest = {}
          for j = 2, #msgs do rest[#rest + 1] = msgs[j] end
          D.hand(s, { channel = D.replay(ch, rest), role = "guest", mode = m1.mode, gen3 = true, hello = m1, helloSent = s.helloSent,
                      peerName = type(m1.name) == "string" and m1.name:sub(1, 16) or "?" })
          return
        end
        local mode, name = D.readHello(msgs[1])
        if not mode then return D.fail(name) end
        D.hand(s, { channel = D.replay(ch, msgs), role = "guest", mode = mode, peerName = name })
        return
      end
      if ch.closed then return D.fail("The link was closed:\n" .. tostring(ch.error or "")) end
      if now() - s.helloT > D.WAIT_HELLO then return D.fail("The other game didn't answer.") end
    end
  end
end

-- the link that took the session is over: the host's listener / router mapping go too
function D.done()
  local s = D.session
  D.session = nil
  if s and s.connector then pcall(s.connector.close, s.connector) end
end

function D.popNotice() local n = D.notice; D.notice = nil; return n end
function D.busy() return D.session ~= nil and not D.session.handed end

-- a few words for the LINK window
function D.status()
  local s = D.session
  if not s or s.handed then return nil end
  if s.role == "host" then
    local code, why = D.code()
    if code then return ("Waiting for your friend (%s)..."):format(s.mode == "trade" and "TRADE" or (s.format == "single" and "SINGLE BATTLE" or "DOUBLE BATTLE")) end
    return "Opening the link... " .. tostring(why or "")
  end
  local j = s.job
  if s.state == "hello" then return "Connected. Waiting for the host..." end
  return "Connecting... " .. tostring(j and j.progress or "")
end

return D
