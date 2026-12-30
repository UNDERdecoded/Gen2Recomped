-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- PHONES AND TABLETS WITH LITTLE MEMORY (tag "-- lowmem1"; asked for: Galaxy Tab A9+, 4 GB).
-- small()      true on an Android device sold as 4 GB or less (it reports 3.4 - 3.8 GB: the system keeps some for itself).
--              There, and nowhere else:
--                * the GameCube games start with NEXT-GEN MODE off (GfxSettings; the player can turn it on and it stays on)
--                * Lua's collector starts its next round at 1.4 x the live memory, not 2 x (M.tune)
-- low()        the system says memory runs out (love.lowmemory, every phone): caches that are built again when needed are let go
-- Not a love.* module at load (tests run it under plain Lua).

local M = { LIMIT_MB = 4400, PAUSE = 140, stats = { low = 0 } }

-- pure: MB from the text of /proc/meminfo (nil: not there)
function M.parse(text)
  local kb = type(text) == "string" and text:match("MemTotal:%s*(%d+)%s*kB")
  return kb and tonumber(kb) / 1024 or nil
end

-- pure
function M.isSmall(os_, mb) return os_ == "Android" and type(mb) == "number" and mb > 0 and mb <= M.LIMIT_MB end

function M.totalMB()
  if M._mb == nil then
    local ok, mb = pcall(function()
      local f = io.open("/proc/meminfo", "r")
      if not f then return nil end
      local s = f:read(400)
      f:close()
      return M.parse(s)
    end)
    M._mb = ok and mb or false
  end
  return M._mb or nil
end

function M.small()
  if M.force ~= nil then return M.force end -- (tests, measuring)
  local ok, os_ = pcall(function() return love.system.getOS() end)
  if not ok or os_ ~= "Android" then return false end
  return M.isSmall(os_, M.totalMB())
end

function M.tune()
  if M.small() then collectgarbage("setpause", M.PAUSE); return true end
  return false
end

-- only modules that are loaded, only caches that fill themselves again
function M.low()
  M.stats.low = M.stats.low + 1
  local P = package.loaded["src.colosseum.plus.assets.Pieces"]
  if type(P) == "table" and P.flush then pcall(P.flush) end
  collectgarbage("collect")
  collectgarbage("collect")
  pcall(function() require("src.core.Logger").warn("low memory: caches let go, %d MB of Lua left", math.floor(collectgarbage("count") / 1024)) end)
end

return M
