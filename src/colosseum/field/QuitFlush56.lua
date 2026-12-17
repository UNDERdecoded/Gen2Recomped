-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 56: NO SAVE LOST ON QUIT.
--
-- The save loss COLOSSEUM+ round 13 met (slot 1 with no CONTINUE row, then a
-- NEW GAME over it) came from the process quit: LOVE 11.5 does NOT wait for a
-- running love.thread when the process ends (measured: a thread sleeping 3 s
-- before its write never wrote; the process was gone in 1.6 s). The save
-- writers are such threads - SaveQueue42's (the field's room-entry saves) and
-- PlusSaveAsync's (every + state write, explicit ones included since ROAD r5;
-- a flush measured 13-18 s on a busy disk). A window close, love.event.quit,
-- a crash - none of them went through the field's quit or PlusSaveRules:quit,
-- so queued writes were dropped and a write in flight was cut (a leftover
-- colosseum_pc_items.lua.tmp55 in COLOSSEUM+'s slot copy is the trace).
--
-- What this does:
--   M.register(host)   ColosseumRuntime.boot: the running Colosseum host
--   M.processQuit()    main.lua love.quit: the running game's own quit (the
--                      same saves as Shift+Esc / START's leave: the field's
--                      quit + COLOSSEUM+'s quit), then every queued write
--                      flushed (waited for) and the writer threads stopped
--                      and joined, so the process ends only after the bytes
--                      are on the disk
--   M.flushAll(t)      wait for both writers (t seconds at most, default
--                      M.TIMEOUT); also the crash handler's and the + slot
--                      list's (the launcher never reads a slot while a write
--                      to it is queued)
--   M.stopThreads(t)   "quit" to both workers, then wait() for them
--
-- No game data here.

local M = {}
M.TIMEOUT = 120 -- seconds: a quit waits this long at most (ROAD measured 13-18 s flushes)
M.stats = { processQuits = 0, flushes = 0, timeouts = 0, stopped = 0, gameQuits = 0, lastMs = 0 }
M.host = nil

local function now()
  if love and love.timer and love.timer.getTime then return love.timer.getTime() end
  return os.clock()
end

function M.register(host) M.host = host end

local function writers()
  return package.loaded["src.colosseum.field.SaveQueue42"], package.loaded["src.colosseum.plus.PlusSaveAsync"]
end

-- queued writes still to land (both writers)
function M.pending()
  local Q, A = writers()
  local n = 0
  if Q and Q.pending then local ok, v = pcall(Q.pending); if ok then n = n + (v or 0) end end
  if A and A.pending then local ok, v = pcall(A.pending); if ok then n = n + (v or 0) end end
  return n
end

-- wait for both writers; true when nothing is left
function M.flushAll(timeout)
  timeout = timeout or M.TIMEOUT
  M.stats.flushes = M.stats.flushes + 1
  local t0 = now()
  local Q, A = writers()
  local left = timeout
  repeat
    -- the + writer first: its queued saves may still be followed by field files the + quit wrote
    if A and A.flush then pcall(A.flush) end
    if Q and Q.flush then pcall(Q.flush, math.max(0.5, left)) end
    left = timeout - (now() - t0)
  until M.pending() == 0 or left <= 0
  M.stats.lastMs = (now() - t0) * 1000
  if M.pending() > 0 then
    M.stats.timeouts = M.stats.timeouts + 1
    pcall(function() require("src.core.Logger").info("colosseum save: %d queued write(s) still pending after %.1f s", M.pending(), now() - t0) end)
    return false
  end
  return true
end

-- the workers end after the jobs already queued ("quit" is queued behind them), and the process waits for them
function M.stopThreads(timeout)
  local Q, A = writers()
  if Q and Q.stop then local ok, r = pcall(Q.stop, timeout or M.TIMEOUT); if ok and r then M.stats.stopped = M.stats.stopped + 1 end end
  if A and A.stop then local ok, r = pcall(A.stop, timeout or M.TIMEOUT); if ok and r then M.stats.stopped = M.stats.stopped + 1 end end
end

-- the running game's own quit (its saves), as Shift+Esc does it, without the way back to the launcher
function M.quitGame(host)
  host = host or M.host
  if not host or host.quitting or not host.game then return false end
  local plus, g = host.plus, host.game
  host.plus, host.game = nil, nil
  host.quitting = true
  M.stats.gameQuits = M.stats.gameQuits + 1
  if g.quit then pcall(g.quit, g) end
  if plus and plus.quit then pcall(plus.quit, plus) end
  return true
end

-- love.quit: the game's saves, every queued write on the disk, the writers joined
-- one frame saying the game is saving (the window waits for the disk; it must not look hung)
function M.drawSaving()
  local g = love and love.graphics
  if not (g and g.isActive and g.isActive() and g.present and g.clear) then return end
  pcall(function()
    g.origin(); g.clear(0, 0, 0, 1); g.setColor(1, 1, 1, 1)
    local w, h = g.getDimensions()
    g.printf("SAVING... do not turn off", 0, h / 2 - 8, w, "center")
    g.present()
  end)
end

function M.processQuit(timeout)
  M.stats.processQuits = M.stats.processQuits + 1
  pcall(M.quitGame)
  if M.pending() > 0 then M.drawSaving() end
  local ok = M.flushAll(timeout)
  M.stopThreads(timeout)
  return ok
end

-- a crash (love.errorhandler): no game code runs any more, but what is queued is complete - it lands
function M.crashFlush(timeout)
  local ok = M.flushAll(timeout or 60)
  M.stopThreads(timeout or 60)
  return ok
end

return M
