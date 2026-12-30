-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- CPLUS-TRAINERCULL-1 (tag cptc1): A SURFACE IS SEEN FROM ITS OWN SIDE ONLY.
-- User: "if your viewing a texture from the outside for example it's a roof and your viewing it from the outside of it it should be see
-- through this will fix the camera in some areas when viewing from above".
--
-- THE DISC does this already: 25,596 of its 28,374 mesh objects carry GX "cull back", the importer keeps the bits and
-- render/CmdlMesh honours them (checked: the port never drew the disc's own rooms two-sided). OUR rooms did not: hm/HmDress.mesh
-- wrote cull = 0 for every wall, rock face, overhang and roof, so a camera behind or above one looked at its back.
--
-- parts(list) (called by HmDress.mesh before the room's mesh is built) turns each triangle so its winding agrees with the normal it is
-- lit by, and marks the part "cull back": the GPU then drops the back faces (no shader, no extra pass: the same on phones and with the
-- enhanced graphics on or off). The rules:
--   * the normals of our builders point into the room (walls, overhangs) or out of the solid (rocks, blocks): that side stays;
--   * a triangle whose normal lies in its own plane (grass blades, cards lit from above) has no outside: it is kept two-sided (a second
--     copy, turned round); a part made mostly of those stays as it was;
--   * translucent sheets (water edges, dust, glass, soft patches) and M.TWO surfaces (cloth, leaves, fences) stay two-sided;
--   * a part says `twoSided = true` to be left alone, a room `ground.oneSide = false`.
-- Pure Lua (tests run it without love).

local M = { ON = true, stats = { parts = 0, one = 0, kept = 0, tris = 0, turned = 0, both = 0 } }
M.FLAT = 0.12     -- |cos| between a triangle and its normal below this: no outside
M.MOSTLY = 0.35   -- share of such triangles from which a part is left two-sided
M.TWO = { "cloth", "leaf", "leaves", "tuft", "grass", "fence", "glass", "sign", "banner", "net", "rope", "vine", "foam", "cover" }

local sqrt, abs = math.sqrt, math.abs
local ST = 12 -- x y z  u v  r g b a  nx ny nz

function M.keepsTwo(p)
  if p.translucent or p.twoSided then return true end
  local s = tostring(p.surface or "")
  for _, w in ipairs(M.TWO) do if s:find(w, 1, true) then return true end end
  return false
end

-- pure: one part's vertex list -> turned in place (GX front faces wind clockwise: cross product AGAINST the normal); returns
-- turned, both (triangles copied), or nil when the part has too many triangles without an outside (left as it was)
function M.orient(v)
  local n = #v
  local tris = math.floor(n / (3 * ST))
  if tris == 0 then return nil end
  local flip, flat = {}, {}
  for t = 0, tris - 1 do
    local a = t * 3 * ST
    local b, c = a + ST, a + 2 * ST
    local ux, uy, uz = v[b + 1] - v[a + 1], v[b + 2] - v[a + 2], v[b + 3] - v[a + 3]
    local wx, wy, wz = v[c + 1] - v[a + 1], v[c + 2] - v[a + 2], v[c + 3] - v[a + 3]
    local gx, gy, gz = uy * wz - uz * wy, uz * wx - ux * wz, ux * wy - uy * wx
    local nx, ny, nz = v[a + 10] + v[b + 10] + v[c + 10], v[a + 11] + v[b + 11] + v[c + 11], v[a + 12] + v[b + 12] + v[c + 12]
    local lg, ln = sqrt(gx * gx + gy * gy + gz * gz), sqrt(nx * nx + ny * ny + nz * nz)
    if lg > 1e-7 then
      local d = ln > 1e-6 and (gx * nx + gy * ny + gz * nz) / (lg * ln) or 0
      if abs(d) < M.FLAT then flat[#flat + 1] = a elseif d > 0 then flip[#flip + 1] = a end
    end
  end
  if #flat > tris * M.MOSTLY then return nil end
  for _, a in ipairs(flip) do for k = 1, ST do v[a + ST + k], v[a + 2 * ST + k] = v[a + 2 * ST + k], v[a + ST + k] end end
  for _, a in ipairs(flat) do
    for _, o in ipairs({ 0, 2 * ST, ST }) do for k = 1, ST do n = n + 1; v[n] = v[a + o + k] end end
  end
  return #flip, #flat
end

-- the parts of a room's mesh: `cull` = 2 on every part that now has an outside
function M.parts(list, def)
  local S = M.stats
  if not M.ON or (type(def) == "table" and def.oneSide == false) then return list end
  for _, p in ipairs(list or {}) do
    S.parts = S.parts + 1
    if p.cull == nil and not M.keepsTwo(p) and type(p.verts) == "table" then
      local turned, both = M.orient(p.verts)
      if turned then p.cull = 2; S.one, S.turned, S.both = S.one + 1, S.turned + turned, S.both + both; S.tris = S.tris + #p.verts / (3 * ST)
      else S.kept = S.kept + 1 end
    else S.kept = S.kept + 1 end
  end
  return list
end

return M
