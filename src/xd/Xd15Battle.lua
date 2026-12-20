-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE BATTLE SCENE'S OPAQUE COVERAGE (round 15). No game data here.
--
-- The opening sim battle's stage (T1_ancient_colo) drew its tiered stands and arches BLACK. Measured on
-- the stage model (kit xd15 probe/, out/probe_t1.txt): every part that showed black has vertex colours
-- whose ALPHA is 0 (the stands, steps and arches: 25 materials, alpha 0..27), while the parts that drew
-- right (the cliffs, the ring) carry alpha 255. Those materials have no alpha map (ALPHAMAP NONE), so the
-- load-time TexAlpha pass draws them with the "replace" blend and no alpha test: their colour is right,
-- but the alpha they leave in the battle's scene canvas is the vertex alpha - 0. The canvas is then
-- composited onto the screen with the alpha blend, and those pixels let the black clear through.
-- On the GameCube the frame buffer's alpha is never shown: the picture is the colour alone.
-- Fix: after the scene pass (Gfx.finish, the canvas still the battle's), the canvas' ALPHA channel is set
-- to 1 for XD battles (colour untouched), so the screen shows the colour as the console does.
-- Colosseum battles are unchanged (their stages carry no such parts; M.ALL = true applies it to every
-- BattleApp scene).

local M = { ON = true, ALL = false }
M.stats = { filled = 0 }

-- (pure) does this owner's scene get its alpha filled?
function M.wants(owner)
  if not M.ON or type(owner) ~= "table" then return false end
  return M.ALL or owner.xd15Alpha == true
end

-- the fill: alpha := 1 over the whole canvas, colour kept
function M.fill(canvas)
  if not canvas then return false end
  local g = love.graphics
  g.push("all")
  g.setCanvas(canvas)
  g.setShader()
  g.setDepthMode()
  g.setColorMask(false, false, false, true)
  g.setBlendMode("replace", "premultiplied")
  g.setColor(1, 1, 1, 1)
  g.origin()
  g.rectangle("fill", 0, 0, canvas:getWidth(), canvas:getHeight())
  g.pop()
  M.stats.filled = M.stats.filled + 1
  return true
end

function M.install()
  local Gfx = require("src.colosseum.render.gfx.Gfx")
  if not Gfx._xd15 then
    Gfx._xd15 = true
    local oFinish = Gfx.finish
    Gfx.finish = function(owner, vp, view, ...)
      local r = oFinish(owner, vp, view, ...)
      if M.wants(owner) then pcall(M.fill, owner.canvas) end
      return r
    end
  end
  local XB = require("src.xd.XdBattle")
  if XB._xd15 then return end
  XB._xd15 = true
  local oNew = XB.new
  XB.new = function(...)
    local me, why = oNew(...)
    if type(me) == "table" then me.xd15Alpha = true end
    return me, why
  end
end

return M
