-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- DRAWING THE BATTLE SEQUENCES' PARTICLES (fx round 1): render/Ps35Draw's
-- camera-facing quads plus the particle program's MIRROR state (opcodes
-- 0xAE..0xB1, kept by Ps35 as p.mirror 0..3: none / S / T / both). A
-- mirrored particle's quad runs its texture coordinates 0..2 with the
-- mirror wrap, so a picture of one quarter (a starburst's corner, a ring's
-- quarter) becomes the whole shape round the particle's centre; drawn
-- without it every such particle showed as a square with its picture in
-- one corner. Here a mirrored quad is drawn as 2 or 4 flipped copies.
-- FROM CODE too (the draw 0x8016AB94): a particle without the kind bit
-- 0x400 has no texture - a GX point of its size (x 6, at most 255, in sixths
-- of a pixel); the mirror sets the wrap to mirror with the texture matrix
-- scale 2 (T also offset 1). Round 3 (FROM CODE): the mirror drawn as ONE quad over the mirror-wrapped
-- texture space (round 1's copies were pushed half a quad apart: the "+" split); the TEV per kind (texel x
-- primary, or mix(environment, primary, texel) after opcode 0xAD); GX subtract unweighted; the filters from
-- kind 0x200. Still RECONSTRUCTED: the lit cases (kind 0x80000000: the light channel), no depth test.

local Ps = require("src.colosseum.Ps35")

local M = {}
M.stats = { drawn = 0, noImage = 0, mirrored = 0 }
M.GAME_BLEND = true -- fx r2: per-particle blend from the kind word (false = round 1's one blend)
-- fx r2: the graphics settings' particle density (1 when render/gfx is not loaded or is off)
function M.density()
  local Gfx = package.loaded["src.colosseum.render.gfx.Gfx"]
  if type(Gfx) ~= "table" or Gfx.disabled or type(Gfx.eff) ~= "function" then return 1 end
  local ok, e = pcall(Gfx.eff)
  local d = ok and type(e) == "table" and tonumber(e.particles) or 1
  return math.max(0.05, math.min(1, d or 1))
end

-- the copies of a quad: { du, dv (centre offsets in half sizes), sx, sy (flip signs) }
-- (S: u runs left -> right, the left half plain; T: the plain half is the BOTTOM one - the arrangement that
-- puts a corner picture's corner at the centre, checked on the screen against the banks' starbursts)
local COPIES = {
  [0] = { { 0, 0, 1, 1, 1 } },
  [1] = { { -0.5, 0, 1, 1, 0.5 }, { 0.5, 0, -1, 1, 0.5 } },
  [2] = { { 0, 0.5, 1, 1, 0.5 }, { 0, -0.5, 1, -1, 0.5 } },
  [3] = { { -0.5, 0.5, 1, 1, 0.5 }, { 0.5, 0.5, -1, 1, 0.5 }, { -0.5, -0.5, 1, -1, 0.5 }, { 0.5, -0.5, -1, -1, 0.5 } },
}
M.COPIES = COPIES

-- fx r3: a Quad over the picture's mirror-wrapped texture space (S: u 0..2, T: v 1..3 - the texture matrix of
-- 0x8016AB94), or nil when the GPU cannot mirror-wrap this image (NPOT on GLES2 phones: then the copies)
M.FILTERS = true
M.PRIM_ENV = true
-- the PRIM / ENV TEV stage (0x8016EC1C case 0x480): rgb = mix(env, prim, texel), a = mix(env.a, prim.a, texel.a)
local envShader = nil
function M.envShader()
  if envShader == nil then
    local ok, sh = pcall(love.graphics.newShader, [[
uniform vec4 envColour;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 t = Texel(tex, uv);
    return vec4(mix(envColour.rgb, colour.rgb, t.rgb), mix(envColour.a, colour.a, t.a));
}
]])
    envShader = ok and sh or false
  end
  return envShader or nil
end
M.USE_QUADS = true
local quads = setmetatable({}, { __mode = "k" })
local npotOk = nil
function M.mirrorQuad(img, mir)
  if not M.USE_QUADS then return nil end
  local w, h = img:getWidth(), img:getHeight()
  local function isPot(v) while v > 1 and v % 2 == 0 do v = v / 2 end return v == 1 end
  local pot = isPot(w) and isPot(h)
  if not pot then
    if npotOk == nil then
      local ok, f = pcall(love.graphics.getSupported)
      npotOk = ok and type(f) == "table" and f.fullnpot == true or false
    end
    if not npotOk then return nil end
  end
  local ws, wt = (mir % 2 == 1) and "mirroredrepeat" or "clamp", (mir >= 2) and "mirroredrepeat" or "clamp"
  if not pcall(img.setWrap, img, ws, wt) then return nil end
  local t = quads[img]
  if not t then t = {}; quads[img] = t end
  local q = t[mir]
  if not q then
    q = love.graphics.newQuad(0, (mir >= 2 and mir < 4) and h or 0, (mir % 2 == 1) and 2 * w or w, (mir >= 2) and 2 * h or h, w, h) -- xd40b18: mir 6 / 7 (XD rows' T range 0..2) start T at 0; 0..3 unchanged
    t[mir] = q
  end
  return q
end

function M.draw(sys, project, groups, image, opts)
  opts = opts or {}
  local g = love.graphics
  local world = opts.world
  local list = {}
  -- fx r2: the PARTICLES density of the graphics settings (LOW / phones 0.5) - the same per-particle keep as
  -- render/gfx's Ps35Draw wrapper, which these battle particles never went through
  local density = M.density and M.density() or 1
  for _, p in ipairs(sys.particles) do
    local keep = true
    if density < 0.999 then
      keep = p._gfxKeep
      if keep == nil then keep = math.random() < density; p._gfxKeep = keep end
    end
    if not keep then M.stats.culled = (M.stats.culled or 0) + 1
    elseif not p.noTex then
      local x, y, z
      if world then x, y, z = world(p) else x, y, z = p.x, p.y, p.z end
      local sx, sy, d = project(x, y, z)
      if sx then
        local ux, uy = project(x, y + math.max(0.001, p.size), z)
        list[#list + 1] = { p = p, sx = sx, sy = sy, d = d or 0, px = ux and math.sqrt((ux - sx) ^ 2 + (uy - sy) ^ 2) or 0 }
      end
    end
  end
  if sys.stable20 and sys.ctx26 then for i, it in ipairs(list) do it.i20 = i; it.c26 = sys.ctx26(it.p) or 0 end; table.sort(list, function(a, b) if a.c26 ~= b.c26 then return a.c26 < b.c26 end; if a.d ~= b.d then return a.d > b.d end; return a.i20 < b.i20 end) -- xdopen26: opt-in (XD opening banks only; sys.ctx26 nil for Colosseum): the GS render context's order first (0x802B7F5C links each context after the last: kind 4 after kind 2), then far first
  elseif sys.stable20 then for i, it in ipairs(list) do it.i20 = i end; table.sort(list, function(a, b) if a.d ~= b.d then return a.d > b.d end; return a.i20 < b.i20 end) -- xd39o20: opt-in (XD opening banks, src/xd/Xd39Ptcl): equal depths keep the system's own order (the game draws each emitter's list in turn)
  else table.sort(list, function(a, b) return a.d > b.d end) end -- far first
  g.push("all")
  g.setBlendMode(opts.additive and "add" or "alpha")
  local curBlend = -1
  -- fx r4: the caller's shader (e.g. a depth-aware one) is the base: kept for the plain particles and put back
  -- after the PRIM / ENV ones; opts.envShader = the caller's own PRIM / ENV variant (it must take envColour)
  local baseShader = g.getShader and g.getShader() or nil
  local curShader = baseShader
  local pxScale = (opts.screenW or love.graphics.getWidth()) / 640
  for _, e in ipairs(list) do
    local p = e.p
    -- fx r2, FROM CODE (0x8016AB94 -> GXSetBlendMode, gfx round 3's reading): each particle's blend is its
    -- kind word's bits 22-23 (0 alpha, 1 add, 2 subtract, 3 multiply). Drawn alpha-blended, the additive
    -- glows (Shadow Ball, Sludge Bomb, the balls' flashes) showed their dark pictures as squares.
    if M.GAME_BLEND then
      local b = math.floor((tonumber(p.kind) or 0) / 4194304) % 4
      if b ~= curBlend then
        curBlend = b
        if b == 1 then g.setBlendMode("add", "alphamultiply")
        elseif b == 2 then g.setBlendMode("subtract", M.SUB_ALPHA and "alphamultiply" or "premultiplied") -- fx r3: GX_BM_SUBTRACT = dst - src, factors ignored (0x800BCDDC(3, ...)): the TEV colour unweighted by its alpha
        elseif b == 3 then g.setBlendMode("multiply", "premultiplied")
        else g.setBlendMode(opts.additive and "add" or "alpha", "alphamultiply") end
        M.stats.blends = M.stats.blends or {}
        M.stats.blends[b] = (M.stats.blends[b] or 0) + 1
      end
    end
    if not p.texOn and math.floor((p.kind or 0) / 0x400) % 2 == 0 then
      -- no texture bit (0x400, set by the program's frame opcodes 0x8016F878 / 0x80171358 - Ps35's
      -- p.texOn - or the descriptor): a GX POINT of size x 6 / 6 pixels on the 640-wide screen, at most 255 / 6
      -- (0x8016AB94 -> 0x8016B860: 0x800B944C point size min(255, size * 6), GX_POINTS one vertex)
      if curShader ~= baseShader then g.setShader(baseShader); curShader = baseShader end -- fx r4: the caller's shader
      local r, gg, b, a = Ps.colour(p)
      g.setColor(r, gg, b, a)
      local d = math.max(1, math.min(255 / 6, p.size or 1) * pxScale)
      g.rectangle("fill", e.sx - d / 2, e.sy - d / 2, d, d)
      M.stats.points = (M.stats.points or 0) + 1
      goto continue
    end
    local grp = groups and groups[(p.tex or 0) + 1]
    local frames = grp and grp.frames
    local file = frames and #frames > 0 and frames[math.min(#frames, (p.pose or 0) + 1)]
    local img = file and image(file)
    if img and e.px > 0.2 then
      local r, gg, b, a = Ps.colour(p)
      g.setColor(r, gg, b, a)
      -- fx r3, FROM CODE (0x8016EC1C, the TEV set-up by kind & 0x80100480; opcode 0xAD = 0x80170A18 sets the
      -- kind bit 0x80): textured, unlit: colour = mix(C1, C0, TEXC), alpha = mix(A1, A0, TEXA) with C0 = the
      -- primary colour (GXSetTevColor 1), C1 = the ENVIRONMENT colour (2) when the bit 0x80 is set, else 0
      -- (0x8016E3F8) - i.e. texel x primary unless 0xAD: then the picture's dark parts take the environment
      -- colour (Hyper Mode's smoke: a dark core with red edges; round 1 drew texel x primary only).
      local penv = p.primEnv or math.floor((tonumber(p.kind) or 0) / 0x80) % 2 == 1
      if penv and M.PRIM_ENV then
        local sh = opts.envShader or M.envShader() -- fx r4: a caller's own PRIM / ENV variant first
        if sh then
          local c = Ps.lerpCol(p.env, p.envT, p.envN, p.envR)
          if curShader ~= sh then g.setShader(sh); curShader = sh end
          sh:send("envColour", { c[1] / 255, c[2] / 255, c[3] / 255, c[4] / 255 })
          M.stats.primEnv = (M.stats.primEnv or 0) + 1
        end
      elseif curShader ~= baseShader then g.setShader(baseShader); curShader = baseShader end -- fx r4: the caller's shader
      local w, h = img:getWidth(), img:getHeight()
      local sz = e.px * 2
      local rot = p.rot or 0
      local cr, sr = math.cos(rot), math.sin(rot)
      local fs, ft = p.flipS and -1 or 1, p.flipT and -1 or 1
      -- the mirror is the particle's kind bits 0x20 (S) / 0x40 (T) (opcodes 0xAE..0xB1 only change
      -- them: 0x80170A28..0x80170A70); a descriptor can start with them set
      local mir = p.mirror
      if mir == nil then mir = math.floor((p.kind or 0) / 32) % 4 end
      local copies = COPIES[mir] or COPIES[0]
      if M.TRACE then
        local key = ("b%d m%d g%d p%d"):format(math.floor((tonumber(p.kind) or 0) / 4194304) % 4, mir, (p.tex or 0) + 1, p.pose or 0)
        M.trace = M.trace or {}
        M.trace[key] = (M.trace[key] or 0) + 1
      end
      if #copies > 1 then M.stats.mirrored = M.stats.mirrored + 1 end
      -- fx r3, FROM CODE (0x8016AB94 -> 0x800BAC58 / 0x800BA9E4 GXInitTexObj): wrap S / T = GX_MIRROR when the
      -- kind bit 0x20 / 0x40 is set, else CLAMP; the texture matrix scales S / T by 2 (T also + 1), so ONE quad
      -- shows the picture and its mirror image with no seam (bilinear across the mirror line). The filters:
      -- kind 0x200 = min AND mag NEAR (GXInitTexObjLOD 0x800BACA0 at 0x8016B7E8: both from the same bit), else linear.
      local kd = tonumber(p.kind) or 0
      local fmin = math.floor(kd / 0x200) % 2 == 1 and "nearest" or "linear"
      local fmag = fmin
      if M.FILTERS and img.getFilter then
        local a1, a2 = img:getFilter()
        if a1 ~= fmin or a2 ~= fmag then img:setFilter(fmin, fmag) end
      end
      if M.partHook25 and p.lay25 then M.partHook25(g, p) end -- xdopen25: an XD opening billboard's render layer (Xd18Ptcl.layers25 -> Xd39Ptcl); nil for Colosseum
      if M.trailHook and M.trailHook(g, e, p, img, mir, fs, ft, project, world, penv and M.PRIM_ENV) then M.stats.drawn = M.stats.drawn + 1; goto continue end -- fx r11: trails / direction-aligned pictures (battle/fx/Trail11)
      local q = mir > 0 and M.mirrorQuad and M.mirrorQuad(img, mir)
      if q then
        local qw, qh = (mir % 2 == 1) and 2 * w or w, (mir >= 2) and 2 * h or h
        g.draw(img, q, e.sx, e.sy, rot, fs * sz * (p.ax or 1) / qw, ft * sz * (p.ay or 1) / qh, qw / 2, qh / 2) -- xd18: p.ax / p.ay = an XD billboard's width / height share
        M.stats.mirrorQuads = (M.stats.mirrorQuads or 0) + 1
      else
        for _, c in ipairs(copies) do
          -- fx r3: the offsets are half a COPY's size (round 1 used half the whole quad: the four quarters were
          -- pushed apart and a "+"-shaped gap ran through every mirrored particle - the user's split)
          local k = c[5]
          local ox, oy = c[1] * sz * k, c[2] * sz * k
          if M.OLD_OFFSETS then ox, oy = c[1] * sz, c[2] * sz end
          local cx, cy = e.sx + ox * cr - oy * sr, e.sy + ox * sr + oy * cr
          g.draw(img, cx, cy, rot, fs * c[3] * sz * k * (p.ax or 1) / w, ft * c[4] * sz * k * (p.ay or 1) / h, w / 2, h / 2) -- xd18: p.ax / p.ay (XD billboards)
        end
      end
      if mir > 0 and q then img:setWrap("clamp", "clamp") end
      M.stats.drawn = M.stats.drawn + 1
    elseif not img then
      M.stats.noImage = M.stats.noImage + 1
    end
    ::continue::
  end
  if sys.strips40 and M.stripHook40 then local okR, errR = pcall(M.stripHook40, g, sys, project, groups, image, world); if not okR then M.stats.stripErr40 = tostring(errR) end end -- xd40b8: XD type-6 ribbons (src/xd/Xd40Strip; nil for every other system)
  if sys.mesh30 and M.meshHook30 then local okR, errR = pcall(M.meshHook30, g, sys, project, world); if not okR then M.stats.meshErr30 = tostring(errR) end end -- xd40b30: XD type-2 mesh rows (src/xd/Xd40Mesh30; nil for every other system)
  g.pop()
end

return M
