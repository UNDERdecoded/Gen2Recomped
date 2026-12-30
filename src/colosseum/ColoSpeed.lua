-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- GAME SPEED for POKEMON COLOSSEUM, HEART OF ORRE and XD (user request: "speed the game up like we have for the other
-- games"). OPTIONS > TEXT & GAMEPLAY > GAME SPEED, ColoOptionsSettings `gameSpeed`.
--
-- As src/core/GameSpeed does it: the game's update runs N times a screen frame, each with an ordinary step, so walking,
-- text, battles and scenes all go N times faster while music and sounds keep their pitch and tempo. The wrap sits on the
-- host INSIDE online / graphics / input (ColosseumRuntime.boot installs it right after the mod and the front end):
-- those run once a frame at any speed, and so do the stick's menu repeats (host._speedSub, ColosseumRuntime).
--
-- N is a target: the extra steps stop once a frame has spent M.BUDGET seconds, so a slow device gets fewer steps, not a
-- slide show. Normal speed: with another player (a world, a link, a trade or battle), and on the title / menus / movies.

local M = {}
M.LEVELS = { 1, 2, 3, 4, 10 }
M.BUDGET = 0.022
M.STEP_MAX = 1 / 30
M.stats = { frames = 0, steps = 0, cut = 0 }

local function now() return love and love.timer and love.timer.getTime() or os.clock() end

function M.option()
  local ok, v = pcall(function()
    local S = require("src.colosseum.ColoOptionsSettings")
    return S.get(S.load(), "gameSpeed")
  end)
  v = ok and tonumber(v) or 1
  return math.max(1, math.floor(v))
end

-- another player is there: both games have to run at the same pace
function M.online()
  local C = package.loaded["src.colosseum.online.ColoOnline"]
  local co = type(C) == "table" and C.current or nil
  if not co then return false end
  if co.link or co.directScreen then return true end
  local ok, c = pcall(function() return co:world().client() end)
  return ok and c ~= nil and c.state == "in"
end

function M.fieldOf(host)
  local app = host and host.game
  local s = app and app.screen
  return type(s) == "table" and s.player and s.rec and s or nil
end

function M.factor(host)
  local n = M.option()
  if n <= 1 or host.error or host.quitting or not M.fieldOf(host) or M.online() then return 1 end
  return n
end

function M.install(host)
  if not host or host._coloSpeed then return end
  host._coloSpeed = true
  local base = host.update
  host.update = function(h, dt, ...)
    local n = M.factor(h)
    if n <= 1 then return base(h, dt, ...) end
    local t0, screen = now(), M.fieldOf(h)
    local room = screen.rec
    M.stats.frames = M.stats.frames + 1
    local r = base(h, dt, ...)
    local step = math.min(dt, M.STEP_MAX)
    for _ = 2, n do
      local s = M.fieldOf(h)
      if h.error or h.quitting or s ~= screen or s.rec ~= room then break end -- a new room starts on a new frame
      if now() - t0 >= M.BUDGET then M.stats.cut = M.stats.cut + 1; break end
      h._speedSub = true
      local ok, err = pcall(base, h, step, ...)
      h._speedSub = nil
      if not ok then error(err, 0) end
      M.stats.steps = M.stats.steps + 1
    end
    return r
  end
end

return M
