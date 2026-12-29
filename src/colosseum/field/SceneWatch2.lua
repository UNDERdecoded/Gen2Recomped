-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE STUCK-WATCH WATCHDOG (cpcoopscene2; user 2026-12-28: "he got stuck after putting the gear on looking at the
-- windmill which is a cutscene that plays and he couldn't get out of it at all"; "make sure this doesn't happen for
-- anyone else in anywhere else in the game").
-- A scene that changed rooms mid-way parks Wes at the target room's scene-only point (Warp24's origin, often inside
-- the scenery) and leaves the rest to that room's script. When nothing there picks it up (a chain gate that will
-- never open - field/SceneChain2 - or anything else: a remote / shared condition, a script the port runs
-- differently), the player sits there for good: no box, no fade, no lock, no thread blocked on anything, Wes hidden
-- or standing on the origin point, the camera on the script's shot.
-- Per frame (FieldScripts:update): such a stall is timed in game time (dt capped, so a slow client is no different);
--   at TRY seconds SceneChain2's plan runs again on the live flags (a continuation it can now unblock), and at
--   RELEASE seconds the watch is released cleanly: the script camera back, the lock off, Wes shown at the room's
--   first entry, one log line (room, seconds) - the player can walk again and the save is consistent (SceneRepair1 /
--   SceneChain2 finish the story part on the next room load).
-- No game data here.

local M = {}
M.ON = true
M.TRY, M.RELEASE = 12, 30 -- seconds of a stalled scene-only watch
M.R = 2                   -- "on the origin point": x, z within this of 0, 0
M.stats = { stalls = 0, retried = 0, released = 0 }
M.log = {}

local function say(fmt, ...)
  local ok, s = pcall(string.format, fmt, ...)
  s = ok and s or fmt
  M.log[#M.log + 1] = s
  pcall(function() require("src.core.Logger").info("scene watch: %s", s) end)
end

-- PURE over a field: is this frame a stalled scene-only watch?
function M.stalled(f, scripts)
  if not (f and scripts and f.rec and f.player) then return false end
  if not f._cs2atOrigin then return false end
  local p = f.player
  local atOrigin = math.abs(p.x or 99) < M.R and math.abs(p.z or 99) < M.R
  if not (atOrigin or f.playerHidden) then return false end
  if f.battle then return false end
  local ev = f.events
  if ev and (ev.phase or ev.box or ev.choiceBox) then return false end
  local cut = scripts.cut
  if cut and cut.locked then return false end
  if scripts.shop and scripts.shop.ui then return false end
  if f.bag and f.bag.ui then return false end
  local t = scripts.talk
  if t and t.state ~= "done" then return false end
  for _, th in ipairs(scripts.vm and scripts.vm.threads or {}) do
    if th.state == "block" then return false end -- waits on a message / a move / a clip: a scene still going
  end
  return true
end

function M.release(f, scripts, secs)
  local cut = scripts.cut
  if cut then cut.cam = nil; cut.locked = false end
  f.playerHidden = nil
  f._cs2atOrigin = nil
  pcall(function() f:spawn(1) end)
  M.stats.released = M.stats.released + 1
  say("%s: a scene-only watch stalled %.0f s (no box, fade, lock or blocked thread): released at entry 1", tostring(f.rec and f.rec.archive), secs)
  pcall(function() require("src.colosseum.field.SceneRepair2").backup() end)
end

function M.tick(scripts, dt)
  if not M.ON then return end
  local f = scripts and scripts.f
  if not M.stalled(f, scripts) then if scripts then scripts._cs2stall = nil end return end
  local s = scripts._cs2stall
  if not s then s = { t = 0, tried = false, room = f.rec.archive }; scripts._cs2stall = s; M.stats.stalls = M.stats.stalls + 1 end
  s.t = s.t + math.min(tonumber(dt) or 0, 0.1)
  if not s.tried and s.t >= M.TRY then
    s.tried = true
    M.stats.retried = M.stats.retried + 1
    local okP, plan = pcall(function()
      local C = require("src.colosseum.field.SceneChain2")
      f._cs2origin = true
      return C.onRoomLoad(scripts, f.rec)
    end)
    if okP and type(plan) == "table" and #plan > 0 then say("%s: stalled watch, the chain finished on the live flags", tostring(f.rec.archive)); s.t = 0 end
  elseif s.t >= M.RELEASE then
    scripts._cs2stall = nil
    M.release(f, scripts, s.t)
  end
end

return M
