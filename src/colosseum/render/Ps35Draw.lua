-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- DRAWING Ps35's particles (round 35): each particle a camera-facing quad of
-- its texture group's frame (`pose`), tinted by its primary colour, sized by
-- its `size` in world units at its depth, turned by its rotation.
-- RECONSTRUCTED: the game's TEV set-up (primary / environment colour
-- combine, the blend mode from the kind bits: psdisp.c, not traced) is
-- simplified to texture x primary colour with alpha blending (additive when
-- the caller asks); no depth test against the scene.

local Ps = require("src.colosseum.Ps35")

local M = {}
M.stats = { drawn = 0, noImage = 0 }

-- flick1 (USER BUG 2026-12-28 "black flickering ... driving"): THE NEAR-CAMERA FADE. A camera-facing quad is sized
-- size / depth, so a particle flying at the camera grows without bound and, the frame after, is behind it and gone:
-- COLOSSEUM+'s chase camera rides behind the bike and the journey's dust jet (field/Bike35) streams back into it - one
-- frame covered by a dust quad bigger than the screen (2.5-6.5 % darker, 10-26 times a minute at speed), then none.
-- A caller that opts in (opts.nearFade = its view height in pixels) gets each particle's alpha faded out while its
-- quad grows from FADE_FROM to FADE_TO view heights (gone past FADE_TO), so it thins away over several frames as it
-- nears the camera instead of popping. Opt-in only (the battles' deliberate screen-filling effects keep theirs).
M.NEAR_FADE = true -- flick1: false = the old draw (no fade) for every caller
M.FADE_FROM = 0.5
M.FADE_TO = 2.0
M.stats.nearFaded, M.stats.nearCulled = 0, 0
-- the alpha factor for a quad `side` pixels high in a view `viewH` pixels high (1 = untouched, 0 = not drawn)
function M.nearFade(side, viewH)
  if not M.NEAR_FADE or not viewH or viewH <= 0 then return 1 end
  local cov = side / viewH
  if cov <= M.FADE_FROM then return 1 end
  if cov >= M.FADE_TO then M.stats.nearCulled = M.stats.nearCulled + 1; return 0 end
  M.stats.nearFaded = M.stats.nearFaded + 1
  local u = (M.FADE_TO - cov) / (M.FADE_TO - M.FADE_FROM)
  return u * u * (3 - 2 * u) -- smoothstep: no kink where the fade starts
end -- flick1

-- project(x, y, z) -> sx, sy (pixels) or nil; groups[texGroup + 1] = { frames = { file... } };
-- image(file) -> a love Image; world(p) -> x, y, z (default p.x, p.y, p.z)
function M.draw(sys, project, groups, image, opts)
  opts = opts or {}
  local g = love.graphics
  local world = opts.world
  local scale = opts.scale or 1
  local list = {}
  for _, p in ipairs(sys.particles) do
    if not p.noTex then
      local x, y, z
      if world then x, y, z = world(p) else x, y, z = p.x, p.y, p.z end
      local sx, sy, d = project(x, y, z)
      if sx then
        local ux, uy = project(x, y + math.max(0.001, p.size * scale), z)
        list[#list + 1] = { p = p, sx = sx, sy = sy, d = d or 0, px = ux and math.sqrt((ux - sx) ^ 2 + (uy - sy) ^ 2) or 0 }
      end
    end
  end
  table.sort(list, function(a, b) return a.d > b.d end) -- far first
  g.push("all")
  g.setBlendMode(opts.additive and "add" or "alpha")
  for _, e in ipairs(list) do
    local p = e.p
    local grp = groups and groups[(p.tex or 0) + 1]
    local frames = grp and grp.frames
    local file = frames and #frames > 0 and frames[math.min(#frames, (p.pose or 0) + 1)]
    local img = file and image(file)
    local nf = (img and e.px > 0.2 and opts.nearFade) and M.nearFade(e.px * 2, opts.nearFade) or 1 -- flick1
    if img and e.px > 0.2 and nf > 0 then -- flick1: + nf
      local r, gg, b, a = Ps.colour(p)
      g.setColor(r, gg, b, a * nf) -- flick1: * nf
      local w, h = img:getWidth(), img:getHeight()
      local sz = e.px * 2
      g.draw(img, e.sx, e.sy, p.rot or 0, (p.flipS and -1 or 1) * sz / w, (p.flipT and -1 or 1) * sz / h, w / 2, h / 2)
      M.stats.drawn = M.stats.drawn + 1
    elseif not img then
      M.stats.noImage = M.stats.noImage + 1
    end
  end
  g.pop()
end

return M
