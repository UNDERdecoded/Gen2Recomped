-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- A TEXEL'S ALPHA ONLY WHERE THE TOBJ SAYS SO (models round 5, user bug "Loudred's nose is missing").
-- No disc data here.
--
-- READ (sysdolphin's TObj flags, the import's HsdScene meshFor): a TObj's ALPHAMAP field (flags >> 20 & 0xF)
-- says how its texel alpha enters the TEV's alpha output; 0 = NONE: the texel alpha never reaches it, the
-- material's alpha is the fragment alpha, so neither the alpha test nor the blend ever sees the texel alpha.
-- The port multiplied texel alpha in always (CmdlMesh: c = texel x colour x diffuse) and cut opaque parts
-- below 0.3: Loudred's snout (an RGBA8 32x32 whose top two thirds are alpha 0 over the body's blue) was cut
-- away. On the disc (scratch models5/lua/alpha5.lua): 113 base maps of opaque materials in 71 .pkx carry
-- texels below 0.3 alpha, every one with ALPHAMAP NONE (Loudred, Whismur, Wes ken_a1, the gym leaders,
-- Pidgeot, Gyarados, Rayquaza ...).
-- The import now records the base map's ALPHAMAP in the material's pe word (HsdScene / CmdlFormat
-- "-- models r5" lines: bits 24-27 = alphamap + 1, mat.alphamap). Here the opaque parts of such materials
-- draw with no alpha cut and the "replace" blend (their colour as it is, as GX draws it); everything else is
-- untouched. Hooks: MatAnim's CmdlMesh.load wrapper (attach) and CM.partHook (chained in front of GRAPHICS'
-- hook at draw time; the uniform send is guarded).

local M = {}
M.OFF = false
M.stats = { models = 0, parts = 0 }

-- after CmdlMesh.load: mark the parts whose base map's alpha is unused (ALPHAMAP NONE, opaque material)
function M.attach(cm)
  if type(cm) ~= "table" or not (cm.info and cm.info.materials and cm.parts) then return 0 end
  local byFirst = {}
  for _, mat in ipairs(cm.info.materials) do
    if mat.alphamap == 0 then byFirst[(mat.first or 0) + 1] = true end
  end
  if not next(byFirst) then return 0 end
  local n = 0
  for _, p in ipairs(cm.parts) do
    p._ta = true -- this mesh needs the alpha cut sent per part
    if byFirst[p.first] and not p.translucent then p.noTexAlpha = true; n = n + 1 end
  end
  if n > 0 then M.stats.models = M.stats.models + 1; M.stats.parts = M.stats.parts + n end
  return n
end

local prev = nil
local function hook(sh, p)
  if prev then prev(sh, p) end
  if M.OFF or not p._ta then return end
  if M.held62 then -- droid602: CmdlMesh.draw has sent this part's alpha cut (only on a change)
    if p.noTexAlpha then love.graphics.setBlendMode("replace", "premultiplied") end
    return
  end
  if p.noTexAlpha then
    pcall(sh.send, sh, "alphaCut", -1)
    love.graphics.setBlendMode("replace", "premultiplied")
  else
    local CMz = package.loaded["src.colosseum.render.CmdlMesh"]
    pcall(sh.send, sh, "alphaCut", p.translucent and ((not (CMz and CMz.Z14 == false) and p.alphaCut) or 0.02) or 0.3) -- models r14: a translucent part's own alpha test (models/ZMode14)
  end
end

M.hook62 = hook -- droid602: (CmdlMesh.draw: is it the part hook of this draw?)

-- keep our hook in front of whatever CM.partHook is now (called from MatAnim's CM.draw wrapper)
function M.ensure(CM)
  if CM.partHook ~= hook then prev = CM.partHook; CM.partHook = hook end
end

return M
