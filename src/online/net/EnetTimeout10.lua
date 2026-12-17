-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- A LONGER ENET TIMEOUT FOR WORLD LINKS (Colosseum online round 10).
--
-- Round 10's link-loss runs (scratch online10, a machine whose disk and CPU
-- were saturated by other work) saw whole processes stop for 8 - 15 s with no
-- file call in the frame at all (a client's 12.5 s frame right after a quick
-- chat line, the launcher hub's world thread answering 1.3 s late): no
-- keep-alive can run when the process itself is not scheduled. ENet's own
-- defaults (the port never set peer:timeout: limit 32, minimum 5 s, maximum
-- 30 s) dropped the frozen peer after ~5 - 9 s, and its world session (a
-- battle, a trade) ended with it.
--
-- Here every ENet peer a Transport connects gets peer:timeout(LIMIT, MINIMUM,
-- MAXIMUM) as it connects (both directions: the event says "connect" on the
-- dialling side and on the host). With MINIMUM 15 s a peer has to be silent
-- at least 15 s before it is dropped, so a stall shorter than that costs a
-- pause, not the link; a game that really closed is noticed ~15 - 40 s later
-- (ColoLinkWhy9 then says why). Installed by the Colosseum client (ColoRound10)
-- and by the Link Hub (HubIo10: tools/online-hub and the launcher's hub
-- thread). A peer whose other side keeps ENet's defaults still drops on that
-- side's own clock (an older build, a Gen 3 port's client).

local M = {}

M.LIMIT, M.MINIMUM, M.MAXIMUM = 32, 15000, 40000
-- online r11: a test harness on an overloaded machine (whole-process stalls of 30 - 200 s) may stretch both (env, ms)
M.MINIMUM = tonumber(os.getenv and os.getenv("POKEPORT_ENET_MIN_MS") or "") or M.MINIMUM
M.MAXIMUM = math.max(M.MINIMUM, tonumber(os.getenv and os.getenv("POKEPORT_ENET_MAX_MS") or "") or M.MAXIMUM)
M.stats = { set = 0, failed = 0 }

-- set the timeout on one ENet peer (pure over the handle's method)
function M.apply(handle)
  if handle == nil then return false end
  local ok = pcall(function() handle:timeout(M.LIMIT, M.MINIMUM, M.MAXIMUM) end)
  if ok then M.stats.set = M.stats.set + 1 else M.stats.failed = M.stats.failed + 1 end
  return ok
end

function M.install(Transport)
  Transport = Transport or require("src.online.net.Transport")
  if type(Transport) ~= "table" or Transport._timeout10 or type(Transport.handleEvent) ~= "function" then return false end
  local orig = Transport.handleEvent
  Transport._timeout10 = orig
  Transport.handleEvent = function(self, ev, ...)
    if type(ev) == "table" and ev.type == "connect" and ev.peer ~= nil then M.apply(ev.peer) end
    return orig(self, ev, ...)
  end
  return true
end

return M
