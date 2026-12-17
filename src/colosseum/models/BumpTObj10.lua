-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- TEX_BUMP TOBJS AND THE COLOUR MAP (models round 10). No love.* here.
--
-- User bug 2026-12-16 "ONIX's textures are broken". Round 5 made every TEX_BUMP TObj (TObjDesc
-- flags 0x01000000) "never the colour map" because Sharpedo drew its 256x256 bump noise white. On
-- Onix (pkx_iwark) 17 of its 20 MObjs carry ONE TObj only, and that TObj has the bump bit: the r5
-- rule left them without any texture (plain lit white material), so the body segments lost their
-- rock texture. Same fault: Torkoal, Seedot, Registeel, Huntail, the egg (27 MObjs on the disc).
--
-- What the game's code does with a bump TObj (start.dol, the HSD library):
--   0x801BC33C  TObj assign resources: the LAST bump TObj of a chain keeps a texmap id and gets TWO
--               texcoords (coord, coord + 1; the second a GX_TG_BUMP emboss coord, 0x801BDA58);
--               other bump TObjs get id 0xFF (not drawn).
--   0x801A7128  MObj make-TExp (MObj class +0x44, set at 0x801A6A34): for EVERY TObj whose lightmap
--               has DIFFUSE / AMBIENT (then SPECULAR 0x20, EXT 0x80) and whose id is not 0xFF it calls
--               the TObj's make-TExp (0x801BC8BC, TObj class +0x44, set at 0x801BBAC8) - no bump test
--               there, so a bump TObj's texel goes through its COLORMAP op like any other TObj.
-- So a bump TObj IS a colour layer: Onix's 0x01030010 TObjs are COLORMAP BLEND at blending 1.0 on
-- the DIFFUSE lightmap = the texture replaces the material colour (its rock texture). Sharpedo's
-- bump TObjs are BLEND at blending 0.0: lerp(previous, texel, 0) adds nothing - that is why they
-- must not be its colour map, not the bump bit itself.
--
-- Rule here (replaces the r5 one in HsdScene meshFor, TevImport.layers, MatAnimImport layerOf):
-- a TEX_BUMP TObj is skipped as a colour layer only when its colour op adds nothing (BLEND at
-- blending < 0.001, NONE, PASS) or when it is not the chain's last bump TObj (id 0xFF in the game).
-- Not drawn: the emboss relief itself (the coord + 1 GX_TG_BUMP stage) - census in the round-10 kit.

local M = {}

local floor = math.floor

M.BUMP = 0x1000000

function M.isBump(f) return floor((f or 0) / M.BUMP) % 2 == 1 end

-- true when the TObj's colour op leaves the colour as it was (NONE 0, PASS 6, BLEND 3 at 0)
function M.addsNothing(dat, t)
  local f = dat:u32(t + 0x40) or 0
  local cm = floor(f / 65536) % 16
  if cm == 0 or cm == 6 then return true end
  if cm == 3 then
    local b = dat.f32 and dat:f32(t + 0x44) or 0 -- a reader without f32 (old tests): blending 0
    if b ~= b then b = 0 end
    return b < 0.001
  end
  return false
end

-- the chain's last bump TObj (0x801BC33C keeps only that one), or nil
function M.lastBump(dat, mobj)
  local t, g, last = dat:ptr(mobj + 8), 0, nil
  while t and g < 8 do
    g = g + 1
    if M.isBump(dat:u32(t + 0x40)) then last = t end
    t = dat:ptr(t + 4)
  end
  return last
end

-- true when TObj t (in MObj mobj's chain) is a bump TObj that is NOT a colour layer
function M.skip(dat, t, mobj)
  if not t then return false end
  local f = dat:u32(t + 0x40) or 0
  if not M.isBump(f) then return false end
  if M.addsNothing(dat, t) then return true end
  if mobj and M.lastBump(dat, mobj) ~= t then return true end
  return false
end

return M
