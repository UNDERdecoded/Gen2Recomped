-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- WHY A LINK ENDED (online round 9).
--
-- Round 8's x8c: a world battle with an Emerald player ended on the
-- Colosseum side with a bare "The link was lost." The world host ended the
-- session because the other member's connection timed out (WorldHost:remove
-- "connection lost": ENet drops a peer that stays silent for 5 - 30 s, e.g. a
-- game that stops pumping its world, a phone that goes to the background).
-- The host says so, but in two messages: the session's w_end (reason
-- "partner left") and then w_left { pid, reason } to everyone. WorldClient
-- keeps the first (channel.endReason) and drops the second's reason, so
-- this module
--
--   * remembers every w_left reason per pid (one run-time wrap of
--     WorldClient.handle, in this process; WorldClient.lua untouched);
--   * turns a closed channel into the sentence the player reads
--     (W.text): "MAY's connection to the world was lost.", "MAY left the
--     world.", "Your connection to the world was lost.", "The world stopped
--     the link: <host's reason>", a direct link's transport error ...;
--   * waits up to W.GRACE seconds after a "partner left" close for the
--     w_left that explains it (W.settled), so the text is the real one.
--
-- The hub side (W.installHostLog, from ColoHubWorld.data in the hub's own
-- Lua state): every session end is logged with its reason ("world: session
-- 4 ended (partner left: MAY, connection lost)") - round 8's hub log had no
-- line for it.

local W = {}

W.GRACE = 0.8   -- seconds to wait for the w_left that follows a "partner left" w_end

local function now() return (love and love.timer and love.timer.getTime()) or os.clock() end

-- the innermost channel (ColoDirect.replay / ColoLinkBattle wrappers keep .inner)
function W.inner(ch)
  local c, n = ch, 0
  while type(c) == "table" and type(c.inner) == "table" and n < 8 do c, n = c.inner, n + 1 end
  return c
end

function W.install()
  local ok, WC = pcall(require, "src.online.world.WorldClient")
  if not ok or type(WC) ~= "table" or WC._why9 then return end
  local orig = WC.handle
  if type(orig) ~= "function" then return end
  WC._why9 = orig
  WC.handle = function(self, msg)
    if type(msg) == "table" and msg.type == "w_left" and msg.pid ~= nil then
      local m = self.members and self.members[msg.pid]
      self._leftWhy = self._leftWhy or {}
      self._leftWhy[msg.pid] = { reason = tostring(msg.reason or "left"), name = m and m.name, t = now() }
    end
    return orig(self, msg)
  end
end

local LEFT = {
  ["connection lost"] = "%s's connection to the world was lost.",
  left = "%s left the world.",
  kicked = "%s was removed from the world.",
  banned = "%s was removed from the world.",
  replaced = "%s joined the world again; the link ended.",
}

-- the sentence for a closed link channel; peerName: the partner's name
function W.text(ch, peerName)
  local c = W.inner(ch)
  if type(c) ~= "table" then return "The link was lost." end
  local name = tostring(peerName or c.peerName or "The other player")
  local client = c.client
  if type(client) == "table" and client.state == "closed" then
    return "Your connection to the world was lost."
  end
  local left = type(client) == "table" and c.peer ~= nil and client._leftWhy and client._leftWhy[c.peer]
  if left then
    local fmt = LEFT[left.reason] or "%s left the world."
    return fmt:format(name)
  end
  local r = c.endReason
  if r == "partner left" then return ("%s ended the link."):format(name) end
  if r == "closed" then return "The link was closed." end
  if r ~= nil then return ("The world stopped the link: %s"):format(tostring(r)) end
  local e = c.error
  if e == "peer disconnected" then return ("%s's game closed the link."):format(name) end
  if e ~= nil then return ("The link was lost (%s)."):format(tostring(e)) end
  return "The link was lost."
end

-- true once the reason can be told: the world closed, the w_left came, a
-- reason other than "partner left", or W.GRACE seconds since we saw it close
function W.settled(owner, ch)
  local c = W.inner(ch)
  if type(c) ~= "table" then return true end
  owner._whyAt = owner._whyAt or now()
  local client = c.client
  if type(client) ~= "table" then return true end
  if client.state == "closed" then return true end
  if c.peer ~= nil and client._leftWhy and client._leftWhy[c.peer] then return true end
  if c.endReason ~= "partner left" then return true end
  -- the world client goes on pumping (the w_left may be one poll behind)
  if client.update and not owner._whyPumped then owner._whyPumped = true pcall(client.update, client) end
  if c.peer ~= nil and client._leftWhy and client._leftWhy[c.peer] then return true end
  return now() - owner._whyAt >= W.GRACE
end

-- ------------------------------------------------------------ the hub's log

function W.installHostLog()
  local ok, WH = pcall(require, "src.online.world.WorldHost")
  if not ok or type(WH) ~= "table" or WH._why9 then return end
  local okL, Logger = pcall(require, "src.core.Logger")
  if not okL then return end
  local origEnd, origRemove = WH.endSession, WH.remove
  if type(origEnd) ~= "function" or type(origRemove) ~= "function" then return end
  WH._why9 = origEnd
  WH.remove = function(self, member, reason, ...)
    self._why9Leaving = { name = member and member.name, reason = reason }
    local r = { pcall(origRemove, self, member, reason, ...) }
    self._why9Leaving = nil
    if not r[1] then error(r[2], 0) end
    return unpack(r, 2)
  end
  WH.endSession = function(self, sid, reason, byPid)
    local s = self.sessions and self.sessions[sid]
    if s then
      local who = self._why9Leaving
      pcall(Logger.info, "world: session %s ended (%s%s)", tostring(sid), tostring(reason),
        who and (": " .. tostring(who.name) .. ", " .. tostring(who.reason)) or "")
    end
    return origEnd(self, sid, reason, byPid)
  end
end

return W
