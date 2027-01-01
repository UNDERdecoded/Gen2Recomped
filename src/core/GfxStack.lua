-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- canvasleak1 (user's Xbox, the outpost menu's UNLOCKS: "present cannot be called while a Canvas is active"): a draw that fails half
-- way leaves the graphics stack it had pushed, and the canvas that was set in it. `run` puts both back whatever happens in fn;
-- `beforePresent` is the last net of a frame (main.lua): a canvas still set there stops the whole game.
local M = { stats = { failed = 0, unwound = 0, saved = 0 } }

local function depth() local g = love.graphics; return g.getStackDepth and g.getStackDepth() or nil end

-- fn() between a push("all") and its pop -> ok, error
function M.run(fn, ...)
  local g = love.graphics
  local d = depth()
  g.push("all")
  local ok, err = pcall(fn, ...)
  if not ok then M.stats.failed = M.stats.failed + 1; M.lastError = tostring(err) end
  if d then
    if g.getStackDepth() > d + 1 then M.stats.unwound = M.stats.unwound + 1 end
    while g.getStackDepth() > d do g.pop() end
  else g.pop() end
  return ok, err
end

-- once a frame, before love.graphics.present: nothing may be left open
function M.beforePresent()
  local g = love.graphics
  local d = depth()
  if g.getCanvas() == nil and (d or 0) == 0 then return false end
  while (depth() or 0) > 0 do g.pop() end
  if g.getCanvas() ~= nil then g.setCanvas() end
  M.stats.saved = M.stats.saved + 1
  if M.stats.saved <= 3 then pcall(function() require("src.core.Logger").warn("graphics: a canvas or a push was left open at the end of a frame (%s)", tostring(M.lastError or "no error noted")) end) end
  return true
end

return M
