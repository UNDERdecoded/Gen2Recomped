-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POSTGAME round 2: the organic plans of the POSTGAME rooms (E3 SNAGEM REGROUPS' new wings; COLOSSEUM_PLUS.md
-- 3.5 E3 / 23). A room record may carry
--
--   pgShape = { cave = { <polish/PolishShape.cave spec> } }   -- winding dug passages, chambers, pillars, raised ledges
--   pgShape = { plan = { <polish/PolishShape.plan spec> } }   -- a built wing on an L / U / T plan with mezzanines
--
-- (bounds / wallH default to the room's ground). At content load (postgame/CellKit.apply, already hooked by its
-- "-- postgame1" line) the builder's walls / levels / ramps are appended to the room's ground ONCE: the collision, the
-- sculpted rock drawing (polish/PolishSculpt), the camera cut and the audit all read the same records. Pure Lua.

local M = {}
M.stats = { rooms = 0 }

function M.applyRoom(r)
  local p = type(r) == "table" and r.pgShape
  local g = type(r) == "table" and r.ground
  if type(p) ~= "table" or type(g) ~= "table" or r._pgShape then return false end
  local okS, S = pcall(require, "src.colosseum.plus.polish.PolishShape")
  if not okS then return false end
  local src = p.cave or p.plan
  if type(src) ~= "table" then return false end
  local spec = {}
  for k, v in pairs(src) do spec[k] = v end
  spec.x0, spec.z0, spec.x1, spec.z1 = spec.x0 or g.x0, spec.z0 or g.z0, spec.x1 or g.x1, spec.z1 or g.z1
  spec.wallH = spec.wallH or (g.wallH and g.wallH > 0 and g.wallH) or 64
  local out = p.cave and S.cave(spec) or S.plan(spec)
  S.apply(g, out)
  r._pgShape = out
  M.stats.rooms = M.stats.rooms + 1
  return true
end

function M.apply(c)
  local n = 0
  for _, r in pairs(c and c.rooms or {}) do if M.applyRoom(r) then n = n + 1 end end
  return n
end

return M
