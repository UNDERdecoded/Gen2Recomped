-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- XD MATERIAL KINDS: GLASS WALLS AND METAL GRATING (graphics PBR round 3b).
--
-- Round 2 sent XD's rooms through Colosseum's material classifier (GfxMatClass: GX flags + texture statistics).
-- Two kinds of XD surface came out wrong (measured in kit scratch_claude/colosseum/pbr2, tourq.lua KLOG: every drawn
-- part's flags, tint, texture statistics and box):
--   * GLASS WALLS read as WATER. XD's labs and Cipher bases build their glass from UNTEXTURED translucent parts with a
--     blue / cyan / green material colour (Krane's lab 2F: the lift tube's rings, tint 0.70,0.86,0.87 a 0.60; the
--     Cipher lab: the capsules / tanks (props, tint 0.00,0.80,1.00 a 0.40, 17 x 20 x 5) and the coloured floor-light
--     panes (tint 0.00,1.00,0.13 / 0.00,0.64,1.00)). GfxMatClass calls a blue untextured translucent part water (a
--     Colosseum rule: its pools / fountains are drawn that way), so they got water's waves and full reflection.
--     XD's OUTDOOR water is drawn the same way (Gateon's harbour: tint 0.32,0.59,0.75 / 0.06,0.61,0.65) and stays
--     water. The rule here: in a lab / base interior (room name: LABS) such a part is glass; anywhere else a prop
--     whose box STANDS UP (height >= STAND x its larger side: a tank, a capsule, a pane) is glass - a water surface
--     lies flat; the room's own standing water (falls, fountain sheets) is left alone.
--   * METAL GRATING read as PANEL / STONE: the Kids' Grid / lab floors and fences are a white lattice texture with
--     alpha holes (16 x 16 reduction: mean alpha 0.25 - 0.59, grey, brightness spread 0.30 - 0.47), tinted grey.
--     The rule: a textured part (not additive) whose texture is grey (saturation < 0.2), has holes (mean alpha
--     between ALPHA_LO and ALPHA_HI) with a strong lattice contrast (spread >= STD), under a light, unsaturated
--     material colour (dark tints are the grates' shadow decals, saturated ones the lab's indicator lamps) is metal.
-- Only XD's environment draws (the room / stage and props, never characters); Colosseum is untouched. NEXT-GEN off:
-- the kinds are not used. GfxXdKinds.ON = false = round 2's kinds. Nothing here reads the disc; the numbers above are
-- measurements, not data in the repo.

local XK = {}
XK.ON = true
XK.LABS = { "labo", "garage", "factory", "fort", "ship_" }
XK.STAND = 0.6
XK.ALPHA_LO, XK.ALPHA_HI, XK.STD, XK.SAT = 0.15, 0.85, 0.25, 0.2
XK.TINT_LUM, XK.TINT_SAT = 0.3, 0.3
XK.stats = { glass = 0, grating = 0 }

-- (pure) a lab / Cipher base interior (by the room's archive name)
function XK.isLab(room)
  local r = tostring(room or ""):lower()
  for _, k in ipairs(XK.LABS) do if r:find(k, 1, true) then return true end end
  return false
end

-- (pure) does a part's box stand up (ext = { dx, dy, dz })
function XK.stands(ext)
  if type(ext) ~= "table" then return false end
  local w = math.max(ext[1] or 0, ext[3] or 0)
  return (ext[2] or 0) >= XK.STAND * math.max(w, 1e-6)
end

-- (pure) a lattice texture with holes under a light grey material colour
function XK.grating(info)
  local s = info.stats
  if not (s and info.hasImage) or info.blend == "add" then return false end
  local a = s.a or 1
  if a < XK.ALPHA_LO or a > XK.ALPHA_HI or (s.sat or 1) >= XK.SAT or (s.std or 0) < XK.STD then return false end
  local t = info.tint or { 1, 1, 1 }
  local mx, mn = math.max(t[1], t[2], t[3]), math.min(t[1], t[2], t[3])
  local lum = 0.299 * t[1] + 0.587 * t[2] + 0.114 * t[3]
  local sat = mx > 1e-4 and (mx - mn) / mx or 0
  return lum >= XK.TINT_LUM and sat < XK.TINT_SAT
end

-- (pure) the kind of an XD environment part: info = GfxMatClass.classify's info, kind = its answer,
-- ext = the part's box (GfxPbr3.measure), scene = the part belongs to the room / stage (not a prop)
function XK.refine(info, kind, ext, scene)
  if not XK.ON or not info or not info.env then return kind end
  if kind == "water" then
    if XK.isLab(info.room) or (not scene and XK.stands(ext)) then return "glass", "glass" end
    return kind
  end
  if kind ~= "glass" and kind ~= "metal" and XK.grating(info) then return "metal", "grating" end
  return kind
end

-- GfxMatClass.kindOf's hook (one anchored line there): XD's environment draws only
function XK.apply(st, part, info, kind)
  if not XK.ON or not (st and st.drawEnv) then return kind end
  local P2 = require("src.colosseum.render.gfx.GfxPbr2")
  if not P2.isXd(st) then return kind end
  local k, why = XK.refine(info, kind, part and part.ext3, P2.isScene(st, st.drawModel))
  if why and part and not part._xk then part._xk = why; XK.stats[why] = (XK.stats[why] or 0) + 1 end
  return k
end

return XK
