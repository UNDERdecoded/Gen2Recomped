-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ROOM FOR THE COMPILED CODE (GFX-ANDROID60-2, tag "-- droid602"). LuaJIT keeps a limited number of compiled pieces of
-- code (`maxtrace`) and bytes of them (`maxmcode`); when either is reached it THROWS ALL OF IT AWAY and starts over. A
-- next-gen frame of this game needs about 5000 pieces, more than LOVE allows, so the compiler never came to rest: every
-- 12 frames everything was thrown away, for ever. That was the long-frame rise of GFX-ANDROID60-1 on computers, and most
-- of its garbage. Measured in two fresh sessions (HIGH + next-gen, processor time of update + draw, 480 frames a room):
--     Phenac    as it was  median 17.9 ms, P95 30.6, P99 35.9, 372 KB a frame   with room for it  9.8 / 11.4 / 12.7, 139 KB
--     road R1              median 16.3 ms, P95 27.8, P99 34.3, 450 KB                            10.0 / 15.0 / 19.5, 230 KB
-- Upper limits only: memory is taken as code is made. Where the compiler is off (LOVE turns it off on ARM: Android, iOS,
-- Apple Silicon) nothing is changed. Nothing about the picture depends on it.

local M = { ON = true, MAXTRACE = 20000, MAXMCODE = 49152 } -- traces; KB
M.stats = {}

function M.install()
  if M.done or not M.ON then return false end
  M.done = true
  if type(jit) ~= "table" or not (jit.opt and jit.opt.start and jit.status) then return false end
  if not jit.status() then M.stats.why = "compiler off"; return false end
  local ok, e = pcall(jit.opt.start, "maxtrace=" .. M.MAXTRACE, "maxmcode=" .. M.MAXMCODE)
  M.stats.ok, M.stats.why = ok, not ok and tostring(e) or nil
  if ok and not tostring(jit.arch):find("^arm") then pcall(jit.flush) end -- coordfix jittest: (ARM with GfxJitTest on: a flush gives the room reserved at start-up away)
  -- (start clean: what was given up for want of room is compiled again)
  return ok
end

return M
