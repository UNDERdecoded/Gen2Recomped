-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- NEXT-GEN LIGHT ON THE MENUS' 3D PICTURES (graphics round 7).
--
-- The summary / storage / evolution POKeMON (field/FieldSummary17 S.render)
-- and the P*DA gadget (field/FieldGadget Gd:render) draw into their own small
-- canvases with no frame of the graphics settings (round 3 only gave them
-- MSAA). With MENU 3D PICTURES = NEXT-GEN LIGHT (and NEXT-GEN on) each render
-- runs inside a small frame of its own: the single-target next-gen variant
-- (per-pixel light, Fresnel highlights, the CHARACTER DETAIL normal maps and
-- sheen), the picture's own light as the key light. No SSAO / SSR / shadows /
-- post (there is no depth texture and no room): those stay on the 3D scenes.
-- Wrapped from outside (no file edits); a failure falls back to the plain draw.

local M = {}
M.stats = { renders = 0, fails = 0 }

function M.wanted()
  local okG, Gfx = pcall(require, "src.colosseum.render.gfx.Gfx")
  if not okG or Gfx.disabled or not Gfx._global then return false end
  local eff = Gfx.eff()
  return eff.nextgen and eff.ngPreviewNg ~= false and Gfx.caps().nextgen ~= false
end

-- the frame state a picture draws in
function M.state(owner, forceKind)
  local Gfx = require("src.colosseum.render.gfx.Gfx")
  local eff = Gfx.eff()
  local st = { owner = owner, kind = "preview", preview = true, eff = eff, ng = true, hdr = false, sent = {}, roomSent = {},
    mrt = false, useVariant = true, forceKind = forceKind, look = { on = false }, t0 = love.timer.getTime() }
  st.surf = require("src.colosseum.render.gfx.GfxSurface").frameState(st, eff, Gfx.caps())
  st.surf.pom = 0
  st.surf.aoMin = false
  pcall(require("src.colosseum.render.gfx.GfxSurface").frameStart, st)
  return st
end

-- the camera of the first model draw (Gfx's CM.draw calls this for a preview frame)
function M.camera(st, vp, opts)
  local GM = require("src.colosseum.render.gfx.GfxMath")
  local view = opts.view
  st.cam = true
  st.vp, st.view = vp, view
  local iv = GM.inverse(view)
  local proj = iv and GM.mul4(vp, iv)
  st.proj = proj
  st.invProj = proj and GM.inverse(proj)
  st.eye = iv and { iv[4], iv[8], iv[12] } or { 0, 0, 0 }
  -- the picture's own light (toward the light, model space) as the key
  local inf = opts.lights and opts.lights.inf and opts.lights.inf[1]
  local dx, dy, dz = 0.35, 0.8, 0.5
  local col = { 1, 0.97, 0.92 }
  if inf then dx, dy, dz = inf[1], inf[2], inf[3]; col = { math.min(1, inf[4] or 1), math.min(1, inf[5] or 1), math.min(1, inf[6] or 1) } end
  st.keyView = { GM.normalize(GM.rotate(view, dx, dy, dz)) }
  st.keyCol = col
  st.upView = { GM.normalize(GM.rotate(view, 0, 1, 0)) }
  st.keyFrom = "picture"
end

local function wrap(render, forceKind)
  return function(obj, w, h, ...)
    if not M.wanted() then return render(obj, w, h, ...) end
    local Gfx = require("src.colosseum.render.gfx.Gfx")
    local keep = Gfx.frame
    local okS, st = pcall(M.state, obj, forceKind)
    if not okS then M.stats.fails = M.stats.fails + 1; M.lastError = tostring(st); return render(obj, w, h, ...) end
    Gfx.frame = st
    local res = { pcall(render, obj, w, h, ...) }
    Gfx.frame = keep
    M.stats.renders = M.stats.renders + 1
    if not res[1] then
      M.stats.fails = M.stats.fails + 1
      M.lastError = tostring(res[2])
      -- a second try without the next-gen frame (the picture must not vanish)
      return render(obj, w, h, ...)
    end
    return unpack(res, 2)
  end
end
M.wrap = wrap

function M.install()
  if M._installed then return end
  M._installed = true
  local okS, S = pcall(require, "src.colosseum.field.FieldSummary17")
  if okS and type(S) == "table" and type(S.render) == "function" then S.render = wrap(S.render, "pokemon") end
  local okG, Gd = pcall(require, "src.colosseum.field.FieldGadget")
  if okG and type(Gd) == "table" and type(Gd.render) == "function" then Gd.render = wrap(Gd.render, "panel") end
end

return M
