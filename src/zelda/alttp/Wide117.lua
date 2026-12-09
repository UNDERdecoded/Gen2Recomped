-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 117: THE SPRITE EFFECTS IN A WIDE OR ZOOMED VIEW (OURS; no ROM reads).
--
-- Several later rounds draw their OAM effects from G:drawHud, just under the
-- HUD: the repulse spark (Spark108), the boss / projectile poof (Poof109), the
-- wall tap spark (Wall110), the chicken lady's poof (Chicken115), the charge /
-- spin sparkles (Spark116, Spark117) and the carvings' sparkle garnish
-- (Spark117). On the cartridge's own 240 x 160 that is the same picture. But
-- with widescreen or the zoom on, ZeldaRuntime draws the HUD into the centred
-- 240 x 160 canvas over the field at the normal scale (drawOverlay): these
-- sprites were cut at the GBA screen's edges (a spin by an area's edge lost the
-- sparkles past it) and, zoomed, sat at the wrong scale / place.
--
-- Here, with the view's own canvas in use (zoomOverlay), the effects are drawn
-- at the end of the field (outdoors G:draw, indoors G:drawRoom) at the view's
-- origin -- G:drawHud runs with Game.lua's own HUD body skipped
-- (hudWorldOnly117) -- and the HUD pass runs without their lists. M.bounds
-- gives the hooked draws the view's rectangle in cartridge-screen pixels for
-- their off-screen tests ("sprites are not culled by the screen", Wide.lua).

local M = { NAME = "wide117" }

M.LISTS = { "spark108", "poofs109", "wallSpark110", "poofs115", "spark116", "garnish117" }

function M.extract() return {} end

-- the cartridge camera the hooked draws subtract (as their cartCam)
local function core(game)
  if game.state == "room" and game.interior then return game.roomCam end
  return game.coreCam or game.cam
end

-- the view's rectangle in cartridge-screen pixels (x0, y0, x1, y1), or the
-- defaults when no wider pass is running
function M.bounds(game, dx0, dy0, dx1, dy1)
  local b = game and game.wideBox117
  if not b then return dx0, dy0, dx1, dy1 end
  return math.min(dx0, b[1]), math.min(dy0, b[2]), math.max(dx1, b[3]), math.max(dy1, b[4])
end

function M.any(game)
  for _, k in ipairs(M.LISTS) do if game[k] then return true end end
  return false
end

-- the world pass at the end of the field's draw
function M.worldPass(game)
  if M.disabled or game.headless or not game.zoomOverlay or not M.any(game) then return false end
  local c = core(game)
  if not (c and game.viewOrigin) then return false end
  local vx, vy = game:viewOrigin(c.x, c.y)
  local w, h = game.viewW or 240, game.viewH or 160
  local ox, oy = c.x - vx, c.y - vy
  local lg = love.graphics
  lg.push()
  lg.translate(ox, oy)
  game.wideBox117 = { -ox - 16, -oy - 16, -ox + w, -oy + h }
  game.hudWorldOnly117 = true
  local ok = pcall(game.drawHud, game)
  game.hudWorldOnly117, game.wideBox117 = nil, nil
  lg.pop()
  lg.setColor(1, 1, 1, 1)
  game.widePasses117 = (game.widePasses117 or 0) + 1
  return ok
end

function M.install(G)
  if G.wide117Installed then return end
  G.wide117Installed = true
  local draw0 = G.draw
  function G:draw(...)
    local r = draw0(self, ...)
    if self.state == "play" and not self.owmap and self.zoomOverlay then M.worldPass(self) end
    return r
  end
  local room0 = G.drawRoom
  function G:drawRoom(...)
    local r = room0(self, ...)
    if self.zoomOverlay then M.worldPass(self) end
    return r
  end
  -- the HUD pass over the field: without the effects drawn in the world pass
  local ov0 = G.drawOverlay
  if ov0 then
    function G:drawOverlay(...)
      if M.disabled or not self.zoomOverlay then return ov0(self, ...) end
      local kept = {}
      for _, k in ipairs(M.LISTS) do kept[k] = self[k]; self[k] = nil end
      local ok, r = pcall(ov0, self, ...)
      for _, k in ipairs(M.LISTS) do if self[k] == nil then self[k] = kept[k] end end
      if not ok then error(r) end
      return r
    end
  end
end

return M
