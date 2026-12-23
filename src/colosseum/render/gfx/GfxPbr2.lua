-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- XD ROOMS THROUGH THE NEXT-GEN PATH (graphics PBR round 2).
--
-- Round 1 found that XD's room geometry never showed the next-gen surface work (no surface maps, no relief, the
-- debug views left it untouched) while XD's characters went through the variant. The draw path is the same as
-- Colosseum's (Field.loadRoom -> CmdlMesh.load, Field.draw -> CmdlMesh.draw -> the variant, GfxSurface.bind per
-- part). What differs is the MODEL: GfxSurface (round 8) treats a model whose bounds are taller than 900 units as
-- a SKY / BACKDROP model and draws it in the game's colour - no surface map, no per-pixel light, no fog / SSR, no
-- debug view (GfxShaders ngShade's first line). Colosseum's sky domes are models of their own; XD's rooms carry
-- their sky dome / mountain panorama INSIDE the room model, so the whole room's bounds pass 900 (M5_out, the
-- Phenac / Gateon outdoors, most battle stages) and every part of the room was drawn as a backdrop.
--
-- The rule now: the room / battle stage model of an XD field or battle is never a backdrop AS A WHOLE; its sky /
-- panorama PARTS are still backdrops through models/Sky23 (a shell round the eye: GfxSurface's per-part test, the
-- XD r23 sky fix). Every other part takes the Colosseum rules: surface maps (run-time height or the store's maps),
-- the pre-lit (baked) surfaces re-lit by the per-pixel normal, AO on the ambient, material kinds from the part's
-- flags and texture (GfxMatClass). Colosseum / COLOSSEUM+ models are untouched (their rule stays round 8's).
-- NEXT-GEN off: the backdrop test only runs in the next-gen variant - nothing changes.
--
-- Nothing here reads the disc.

local P2 = {}
P2.ON = true
P2.stats = { xdRoomDraws = 0 }

-- (pure) is this frame an XD field / battle?
function P2.isXd(st)
  local o = st and st.owner
  if type(o) ~= "table" then return false end
  local idx = o.index or (type(o.f) == "table" and o.f.index) or nil
  if type(idx) == "table" and idx.game == "xd" then return true end
  local rec = o.rec or (type(o.f) == "table" and o.f.rec) or nil
  return type(rec) == "table" and rec.xd and true or false
end

-- (pure) the scene model of the frame's owner: the field's room or the battle's stage
function P2.isScene(st, model)
  local o = st and st.owner
  if type(o) ~= "table" or model == nil then return false end
  return model == o.room or model == o.stage
end

-- GfxSurface's whole-model backdrop test, with XD's room / stage exempt (its sky parts stay backdrops: Sky23)
function P2.backdrop(st, model, base)
  if P2.ON and P2.isXd(st) and P2.isScene(st, model) then
    P2.stats.xdRoomDraws = P2.stats.xdRoomDraws + 1
    return false
  end
  return base(model)
end

return P2
