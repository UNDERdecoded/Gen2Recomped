-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- PARTICLES INSIDE THE SCENE PASS (graphics round 2, next-gen only).
--
-- With PARTICLES IN THE SCENE on, Gfx's Ps35Draw.draw wrapper keeps each call
-- (the system, its texture groups, its image loader, its world transform)
-- instead of drawing it over the screen; the next Gfx.finish draws them here,
-- into the scene canvas before the post chain, so they are tone mapped,
-- bloomed and anti-aliased with the rest:
--
--   * projected with the frame's own camera (st.vp), sized like Ps35Draw
--     (the particle's size in world units at its depth), far first;
--   * SOFT: each one fades where it meets the scene's depth (no hard cut
--     through floors and walls) - the depth texture, compared per pixel;
--   * GLOWS: additive calls are drawn brighter than 1 in the HDR target, so
--     the bloom picks them up.
--
-- The battle's particles are kept from the screen pass after draw3d, so they
-- are one frame behind the battle's update (16 ms).
--
-- Graphics round 3, FROM CODE: the game's particle draw (start.dol 0x8016AB94)
-- sets the blend from the particle's kind word (+0x04) bits 22-23,
-- (kind >> 22) & 3, through GXSetBlendMode (0x800BCDDC):
--   0  BLEND, SRCALPHA, INVSRCALPHA   (alpha)
--   1  BLEND, SRCALPHA, ONE           (add)
--   2  SUBTRACT                       (dst - src)
--   3  BLEND, DSTCLR, ZERO            (multiply)
-- and bits 5 / 6 the texture's S / T wrap (GX_MIRROR when set, else clamp).
-- With PARTICLE BLENDING = GAME RULES every particle is drawn with its own
-- mode, here and on the screen path (drawScreen, the Ps35Draw wrapper).
-- The TEV colour combine (primary / environment) is still Ps35Draw's.

local GM = require("src.colosseum.render.gfx.GfxMath")

local M = {}
M.BLENDS = { [0] = "alpha", [1] = "add", [2] = "subtract", [3] = "multiply" }

-- a particle's blend from its kind word: 0 alpha, 1 add, 2 subtract, 3 multiply (pure)
function M.blendOf(kind)
  return math.floor((tonumber(kind) or 0) / 4194304) % 4
end
-- LOVE blend mode + alpha mode for a game blend (pure)
function M.loveBlend(b, additiveCaller)
  if b == 1 then return "add", "alphamultiply" end
  if b == 2 then return "subtract", "alphamultiply" end
  if b == 3 then return "multiply", "premultiplied" end
  return additiveCaller and "add" or "alpha", "alphamultiply"
end
-- whether a system has a particle whose blend is not plain alpha
function M.hasGameBlends(sys)
  for _, p in ipairs(sys and sys.particles or {}) do
    if M.blendOf(p.kind) ~= 0 then return true end
  end
  return false
end
M.stats2 = { byBlend = { [0] = 0, 0, 0, 0 } }

-- the screen path (no depth): Ps35Draw's picture, each particle with its own
-- blend; mirror wrap from kind bits 5 / 6. oDraw: the original Ps35Draw.draw
function M.drawScreen(sys, project, groups, image, opts, oDraw)
  opts = opts or {}
  local Ps = require("src.colosseum.Ps35")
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
        local ux, uy = project(x, y + math.max(0.001, (p.size or 1) * scale), z)
        list[#list + 1] = { p = p, sx = sx, sy = sy, d = d or 0, px = ux and math.sqrt((ux - sx) ^ 2 + (uy - sy) ^ 2) or 0 }
      end
    end
  end
  table.sort(list, function(a, b) return a.d > b.d end)
  g.push("all")
  local lastB
  for _, e in ipairs(list) do
    local p = e.p
    local grp = groups and groups[(p.tex or 0) + 1]
    local frames = grp and grp.frames
    local file = frames and #frames > 0 and frames[math.min(#frames, (p.pose or 0) + 1)]
    local img = file and image(file)
    local nf = (img and e.px > 0.2 and opts.nearFade) and require("src.colosseum.render.Ps35Draw").nearFade(e.px * 2, opts.nearFade) or 1 -- flick1: the near-camera fade (render/Ps35Draw.nearFade)
    if img and e.px > 0.2 and nf > 0 then -- flick1: + nf
      local b = M.blendOf(p.kind)
      if b ~= lastB then lastB = b; g.setBlendMode(M.loveBlend(b, opts.additive)) end
      M.stats2.byBlend[b] = (M.stats2.byBlend[b] or 0) + 1
      local r, gg, bb, a = Ps.colour(p)
      a = a * nf -- flick1
      if b == 3 then g.setColor(r * a + (1 - a), gg * a + (1 - a), bb * a + (1 - a), 1) else g.setColor(r, gg, bb, a) end
      local w, h = img:getWidth(), img:getHeight()
      local sz = e.px * 2
      g.draw(img, e.sx, e.sy, p.rot or 0, (p.flipS and -1 or 1) * sz / w, (p.flipT and -1 or 1) * sz / h, w / 2, h / 2)
    end
  end
  g.pop()
end

M.SOFT = 6          -- world units over which a particle fades into a surface
M.GLOW_GAIN = 1.7   -- additive particles in the HDR target
M.stats = { drawn = 0, calls = 0 }

local function project(vp, W, H, x, y, z)
  local cx = vp[1] * x + vp[2] * y + vp[3] * z + vp[4]
  local cy = vp[5] * x + vp[6] * y + vp[7] * z + vp[8]
  local cw = vp[13] * x + vp[14] * y + vp[15] * z + vp[16]
  if cw <= 0.5 then return nil end
  return (cx / cw * 0.5 + 0.5) * W, (0.5 - cy / cw * 0.5) * H, cw
end
M.project = project

-- st: the Gfx frame (scene, depth, vp, invProj, hdr); q: the kept calls
function M.draw(st, q)
  local P = require("src.colosseum.render.gfx.GfxPost")
  local sh = P.shader("PARTICLE")
  if not sh then return end
  local Ps = require("src.colosseum.Ps35")
  local g = love.graphics
  local W, H = st.scene:getDimensions()
  local vp = st.vp
  M.stats.drawn, M.stats.calls = 0, #q
  g.push("all")
  g.setCanvas(st.scene) -- not the depth buffer: the shader reads it
  g.origin()
  g.setDepthMode()
  g.setShader(sh)
  sh:send("depthTex", st.depth)
  sh:send("sceneSize", { W, H })
  sh:send("soft", M.SOFT)
  if sh:hasUniform("invProj") then sh:send("invProj", "row", GM.rows(st.invProj)) end
  if sh:hasUniform("proj") and st.proj then sh:send("proj", "row", GM.rows(st.proj)) end
  for _, call in ipairs(q) do
    local sys, opts = call.sys, call.opts or {}
    local world = opts.world
    local scale = opts.scale or 1
    local list = {}
    for _, p in ipairs(sys.particles or {}) do
      if not p.noTex then
        local x, y, z
        if world then x, y, z = world(p) else x, y, z = p.x, p.y, p.z end
        local sx, sy, d = project(vp, W, H, x, y, z)
        if sx then
          local ux, uy = project(vp, W, H, x, y + math.max(0.001, (p.size or 1) * scale), z)
          list[#list + 1] = { p = p, sx = sx, sy = sy, d = d, px = ux and math.sqrt((ux - sx) ^ 2 + (uy - sy) ^ 2) or 0 }
        end
      end
    end
    table.sort(list, function(a, b) return a.d > b.d end)
    local add = opts.additive
    local game = st.eff and st.eff.ptBlend == "game"
    g.setBlendMode(add and "add" or "alpha")
    sh:send("gain", (add and st.hdr) and M.GLOW_GAIN or 1)
    local lastB
    for _, e in ipairs(list) do
      local p = e.p
      if game then
        local bl = M.blendOf(p.kind)
        if bl ~= lastB then
          lastB = bl
          g.setBlendMode(M.loveBlend(bl, add))
          sh:send("gain", ((bl == 1 or (bl == 0 and add)) and st.hdr) and M.GLOW_GAIN or 1)
        end
      end
      local grp = call.groups and call.groups[(p.tex or 0) + 1]
      local frames = grp and grp.frames
      local file = frames and #frames > 0 and frames[math.min(#frames, (p.pose or 0) + 1)]
      local img = file and call.image(file)
      local nf = (img and e.px > 0.2 and opts.nearFade) and require("src.colosseum.render.Ps35Draw").nearFade(e.px * 2, H) or 1 -- flick1: the near-camera fade, against this scene's own height
      if img and e.px > 0.2 and nf > 0 then -- flick1: + nf
        local r, gg, b, a = Ps.colour(p)
        g.setColor(r, gg, b, a * nf) -- flick1: * nf
        sh:send("pDist", e.d)
        local w, h = img:getWidth(), img:getHeight()
        local sz = e.px * 2
        g.draw(img, e.sx, e.sy, p.rot or 0, (p.flipS and -1 or 1) * sz / w, (p.flipT and -1 or 1) * sz / h, w / 2, h / 2)
        M.stats.drawn = M.stats.drawn + 1
      end
    end
  end
  g.pop()
end

return M
