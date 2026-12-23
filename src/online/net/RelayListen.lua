-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- upd6: A WORLD HOST'S RELAY LISTENER (src/online/hub/Relay.lua "listening
-- rooms"). A host whose router never opened its port (UPnP / NAT-PMP failed
-- or blocked) could only be reached on its own network: a friend joining
-- from outside got "Couldn't reach the world". The host now also keeps one
-- control connection to its Link Hub's relay, under ONE code for as long as
-- the world is open; each friend who joins that code is called back, and the
-- host opens a fresh relay connection for them. Each such connection is an
-- ordinary relay Net (the same object Connector's relay rung gives a guest),
-- handed to WorldHost as a member.
--
--   local L = RelayListen.start(address, nonce)   -- the hub's "host:port", the world code's session number
--   L:update()           every frame (non-blocking jobs)
--   L.code               the listening code once the hub answered (nil before)
--   L.state              "connecting" | "listening" | "failed"
--   L:take()             -> list of new paired Net channels (guests)
--   L:close()
--
-- Every network step is a Util.job (non-blocking connect, bounded waits),
-- so nothing here holds a frame.

local Util = require("src.online.net.Util")

local RelayListen = {}
RelayListen.__index = RelayListen

-- upd7: every step to log.txt (codes are shareable; no address is logged)
local function rlog(fmt, ...)
  local msg = select("#", ...) > 0 and fmt:format(...) or fmt
  pcall(function() require("src.core.Logger").info("relay listener: %s", msg) end)
end

RelayListen.ACCEPT_TIMEOUT = 10
RelayListen.RETRY_SECONDS = 30

local function lineReader(tcp)
  local buf = ""
  return function()
    local data, err, partial = tcp:receive("*l")
    if data then local line = buf .. data buf = "" return line end
    if partial and partial ~= "" then buf = buf .. partial end
    if err == "closed" then return nil, "closed" end
    return nil
  end
end

-- one guest: a new connection, {type="accept"}, wait for "paired"
local function acceptJob(address, code, key, id)
  local Relay = require("src.online.net.Relay")
  local Net = require("src.link.Net")
  return Util.job(function(job)
    local tcp, why = Relay.connect(address)
    if not tcp then return nil, why end
    local net = Net.new()
    net.tcpSocket, net.rxBuf, net.txBuf, net.mode = tcp, "", "", "onlineJoining"
    net:send({ type = "accept", code = code, key = key, id = id })
    local deadline = Util.time() + RelayListen.ACCEPT_TIMEOUT
    while true do
      net:update()
      if net.paired then return net end
      if net.closed or net.error then
        local e = net.error or "the relay closed the connection"
        net:close()
        return nil, e
      end
      if Util.time() > deadline then net:close() return nil, "the relay didn't pair the guest" end
      Util.yield()
    end
  end)
end

function RelayListen.start(address, nonce)
  local self = setmetatable({ address = address, nonce = nonce, state = "connecting", ready = {}, accepts = {} }, RelayListen)
  self:open()
  return self
end

function RelayListen:open()
  local Json = require("src.link.Json")
  local Relay = require("src.online.net.Relay")
  local me = self
  self.state, self.code, self.key = "connecting", nil, nil
  rlog("connecting to the Link Hub relay")
  self.job = Util.job(function()
    local tcp, why = Relay.connect(me.address)
    if not tcp then return nil, why end
    me.tcp = tcp
    -- the session number lets a friend who TYPED the world code find this listener too
    tcp:send(Json.encode({ type = "listen", nonce = me.nonce }) .. "\n")
    me.read = lineReader(tcp)
    local deadline = Util.time() + 10
    while not me.code do
      local line, err = me.read()
      if line then
        local ok, m = pcall(Json.decode, line)
        if ok and type(m) == "table" then
          if m.type == "listening" and type(m.code) == "string" then
            me.code, me.key = m.code, m.key
          elseif m.type == "join_error" then
            pcall(tcp.close, tcp)
            return nil, "the relay refused (" .. tostring(m.reason) .. ")"
          end
        end
      elseif err == "closed" then
        return nil, "the relay closed the connection"
      elseif Util.time() > deadline then
        pcall(tcp.close, tcp)
        -- an older hub ignores "listen" entirely
        me.kind = "unsupported"
        return nil, "the relay didn't answer (this Link Hub has no listening rooms: update it)"
      else
        Util.yield()
      end
    end
    return true
  end)
end

-- the control connection: "incoming" calls (non-blocking reads)
function RelayListen:pumpControl()
  if not (self.tcp and self.read) then return end
  local Json = require("src.link.Json")
  for _ = 1, 8 do
    local line, err = self.read()
    if not line then
      if err == "closed" then
        self.state, self.reason = "failed", "the relay closed the listening connection"
        rlog("the relay closed the listening connection (retry in %d s)", RelayListen.RETRY_SECONDS)
        self.retryAt = Util.time() + RelayListen.RETRY_SECONDS
        pcall(self.tcp.close, self.tcp)
        self.tcp, self.read = nil, nil
      end
      return
    end
    local ok, m = pcall(Json.decode, line)
    if ok and type(m) == "table" and m.type == "incoming" and m.id then
      rlog("a guest is waiting (#%s): accepting", tostring(m.id))
      self.accepts[#self.accepts + 1] = acceptJob(self.address, self.code, self.key, m.id)
    end
  end
end

function RelayListen:update()
  if self.closed then return end
  if self.job then
    self.job:update()
    if self.job.state == "done" then
      self.job = nil
      self.state = "listening"
      rlog("listening as %s", tostring(self.code))
      if self.tcp then pcall(self.tcp.settimeout, self.tcp, 0) end
    elseif self.job.state ~= "running" then
      self.state, self.reason = "failed", self.job.reason
      rlog("FAILED: %s (retry in %d s)", require("src.online.net.Connector").scrub(tostring(self.reason)), RelayListen.RETRY_SECONDS)
      self.job = nil
      self.retryAt = Util.time() + RelayListen.RETRY_SECONDS
    end
  elseif self.state == "failed" and self.retryAt and Util.time() >= self.retryAt then
    self:open()
  end
  if self.state == "listening" then self:pumpControl() end
  local keep = {}
  for _, a in ipairs(self.accepts) do
    a:update()
    if a.state == "done" and a.result then
      self.ready[#self.ready + 1] = a.result
      rlog("guest paired")
    elseif a.state == "running" then keep[#keep + 1] = a
    else rlog("a guest could not be paired (%s)", tostring(a.reason)) end
  end
  self.accepts = keep
end

function RelayListen:take()
  local out = self.ready
  self.ready = {}
  return out
end

function RelayListen:close()
  self.closed = true
  if self.job and self.job.cancel then pcall(self.job.cancel, self.job) end
  if self.tcp then pcall(self.tcp.close, self.tcp) end
  for _, a in ipairs(self.accepts) do if a.cancel then pcall(a.cancel, a) end end
  self.tcp, self.read, self.accepts, self.ready = nil, nil, {}, {}
end

return RelayListen
