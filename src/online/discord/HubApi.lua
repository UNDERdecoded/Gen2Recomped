-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ONE QUESTION TO THE LINK HUB: a discord_* message over the hub's TCP port
-- (the same newline-JSON port short codes use), one answer back. Runs as a
-- Util.job, so a frame never waits on the network.
--
--   local job = HubApi.call(address, { type = "discord_poll", ... }, { timeout = 8 })
--   each frame: job:update(); job.state == "done" -> job.result = the reply
--
-- HubApi.transport may be replaced (tests): function(address, msg) -> reply
-- | nil, why, run synchronously inside the job.
--
-- Which hub: POKEPORT_DISCORD_HUB (harness / private hub), else the hub the
-- player signed in through, else the official server (src/online/OfficialHub).

local Json = require("src.link.Json")

local HubApi = {}

HubApi.TIMEOUT = 8
HubApi.transport = nil

function HubApi.defaultAddress(saved)
  local env = os.getenv("POKEPORT_DISCORD_HUB")
  if env and env ~= "" then return env end
  if type(saved) == "string" and saved ~= "" then return saved end
  local okO, OH = pcall(require, "src.online.OfficialHub")
  if okO and OH.address then
    local a = OH.address()
    if a then return a end
  end
  return nil
end

local function tcpRequest(address, msg, timeout)
  local Util = require("src.online.net.Util")
  local socket = Util.socket
  if not socket then return nil, "this build has no network sockets" end
  local host, port = Util.splitEndpoint(address, 7778)
  if not host then return nil, "bad hub address" end
  local tcp = Util.tcp()
  tcp:settimeout(0)
  local ok, err = tcp:connect(host, tonumber(port))
  if not ok and err ~= "timeout" and err ~= "Operation already in progress" then
    tcp:close()
    return nil, "can't reach the hub (" .. tostring(err) .. ")"
  end
  local line = Json.encode(msg) .. "\n"
  local deadline = Util.time() + timeout
  local sent, buf = 0, ""
  while Util.time() < deadline do
    if sent < #line then
      local _, w = socket.select(nil, { tcp }, 0)
      if w and #w > 0 then
        local n, e, partial = tcp:send(line, sent + 1)
        n = n or partial
        if n then sent = n end
        if e == "closed" then break end
      end
    else
      local data, e, partial = tcp:receive("*l")
      if data then
        tcp:close()
        local okJ, m = pcall(Json.decode, buf .. data)
        if okJ and type(m) == "table" then return m end
        return nil, "the hub answered something else"
      end
      if partial and partial ~= "" then buf = buf .. partial end
      if e == "closed" then break end
    end
    Util.yield()
  end
  tcp:close()
  return nil, "the hub did not answer"
end

function HubApi.request(address, msg, opts)
  opts = opts or {}
  if not address then return nil, "no Link Hub to sign in through" end
  if HubApi.transport then return HubApi.transport(address, msg, opts) end
  return tcpRequest(address, msg, opts.timeout or HubApi.TIMEOUT)
end

function HubApi.call(address, msg, opts)
  local Util = require("src.online.net.Util")
  return Util.job(function()
    local reply, why = HubApi.request(address, msg, opts)
    if not reply then return nil, why end
    if reply.type == "discord_error" then
      return nil, tostring(reply.text or reply.reason or "the hub refused")
    end
    if (reply.type == "hub_error" or reply.type == "join_error") and msg.type ~= "hub_ping" then
      return nil, "this Link Hub is too old for Discord sign-in" -- adl1: was "has no Discord sign-in" (Auth.explainHub)
    end
    return reply
  end)
end

return HubApi
