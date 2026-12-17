-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE KEEP-ALIVE THROUGH THE SAVE QUEUE'S WAIT (online round 10).
--
-- Round 9's ColoKeepAlive9 services the world's ENet inside long frames at
-- every file read / write. Story round 43 scoped SaveQueue42 to Colosseum's
-- field: a "colosseum_" write made on the main thread while queued copies are
-- still out, and the field's quit, first WAIT for the worker (SaveQueue42.flush:
-- `demand(0.25)` in a loop, up to FLUSH_TIMEOUT = 5 s) - a wait with no file
-- call in it, so no pulse: on a busy disk that is a 5 s frame with the world
-- link unserviced (ENet drops a peer after ~5 - 30 s). Here SaveQueue42.flush
-- is wrapped from outside: the same wait in short slices (the original
-- flush with a 0.25 s timeout), ColoKeepAlive9.pulse between them, the same
-- total cap and the same result. Without love.thread / a queue nothing changes.

local K = {}

K.SLICE = 0.25
K.stats = { waits = 0, slices = 0 }

local function now() return love and love.timer and love.timer.getTime() or os.clock() end

-- the sliced wait (pure over its arguments): orig(timeout) -> done?; pulse() between slices
function K.sliced(orig, pulse, timeout, clock)
  clock = clock or now
  local t0 = clock()
  local ok = orig(K.SLICE)
  if ok then return true end
  K.stats.waits = K.stats.waits + 1
  while true do
    K.stats.slices = K.stats.slices + 1
    pcall(pulse)
    local left = timeout - (clock() - t0)
    if left <= 0 then return false end
    ok = orig(math.min(K.SLICE, left))
    if ok then return true end
  end
end

function K.install()
  local okQ, SQ = pcall(require, "src.colosseum.field.SaveQueue42")
  if not (okQ and type(SQ) == "table" and type(SQ.flush) == "function") or SQ._keep10 then return false end
  local orig = SQ.flush
  SQ._keep10 = orig
  SQ.flush = function(timeout)
    timeout = timeout or SQ.FLUSH_TIMEOUT or 5
    local KA = package.loaded["src.colosseum.online.ColoKeepAlive9"]
    if not (KA and KA.ENABLED and KA.pulse) then return orig(timeout) end
    return K.sliced(orig, function() KA.pulse() end, timeout)
  end
  return true
end

return K
