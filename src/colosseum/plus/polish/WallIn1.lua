-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- phwall1 (PHENAC-WALLS-1, 2026-12-28): THE "INSIDE A WALL" TEST for placed people / props on a disc room's collision.
-- USER BUG: "someone inside of a wall in phenac ... on the right side of the town as well as a crate pokeing through the
-- wall next to him" = COLOSSEUM+ I1's CORRA VELL (M1_out_i1.lua, 116,296) and her parcels crate (132,292), both placed
-- inside Phenac's east ring wall. The build-right scan missed them: a disc wall stops from its FRONT side only (Walls58),
-- so a point INSIDE the wall is never pushed (pushWalls says "free"), and REACH passed because Wes can stand 22 u away
-- on the walk. This test asks the other question: is the point BEHIND the nearest wall face over it?
--   * for each slot-2 wall triangle (|ny| < 0.3) whose plane projection of the point (at body heights) lies inside it and
--     whose plane is within M.DEPTH, take the one NEAREST to the point (by |d|);
--   * the point is INSIDE when that nearest face has the point behind it (d < -M.EPS_IN): a thin free-standing wall's
--     back face never wins over the front face the point stands before, and a walkable point faces every nearby face.
-- checkActor(coll, a) -> list of { check, detail }: INWALL (the centre), POKE (a footprint corner / ring point behind a
-- face by > M.POKE u), FLOAT / SUNK (the floor under it vs its y), PUSH (centre inside a two-sided box, r = 1).
-- Pure: needs only a FieldCollision-like object (slots[1] floors, slots[2] walls, parts { tris, dx, dy, dz, grid? }).
-- No game data here.
local M = {}
M.DEPTH = 40       -- phwall1: faces farther than this from the point are not looked at
M.EPS_IN = 0.25    -- phwall1: behind by more than this = inside
M.POKE = 1.5       -- phwall1: a footprint point behind a face by more than this = poking through
M.HEIGHTS = { 4, 10, 16 } -- phwall1: body heights above the actor's y

local abs, floor, max, min, sqrt, cos, sin, rad = math.abs, math.floor, math.max, math.min, math.sqrt, math.cos, math.sin, math.rad

local function near(P, x, z, r)
  local g = P.grid
  if not g then return P.tris end
  local out, seen = {}, {}
  local x0, x1 = max(0, floor((x - r - g.ox) / g.cw)), min(g.w - 1, floor((x + r - g.ox) / g.cw))
  local z0, z1 = max(0, floor((z - r - g.oz) / g.cd)), min(g.d - 1, floor((z + r - g.oz) / g.cd))
  for cz = z0, z1 do for cx = x0, x1 do
    local list = g.cells[cz * g.w + cx]
    if list then for k = 1, #list do local ti = list[k]; if not seen[ti] then seen[ti] = true; out[#out + 1] = P.tris[ti] end end end
  end end
  return out
end

-- the signed distance to the nearest wall face over (x, y, z) (positive = in front, negative = behind), or nil
function M.nearestFace(coll, x, y, z, depth)
  depth = depth or M.DEPTH
  local best, bestAbs
  for _, P in ipairs(coll.slots and coll.slots[2] or {}) do
    local px, py, pz = x - (P.dx or 0), y - (P.dy or 0), z - (P.dz or 0)
    for _, t in ipairs(near(P, px, pz, depth)) do
      local nx, ny, nz = t.nx or 0, t.ny or 0, t.nz or 0
      if abs(ny) < 0.3 then
        local d = nx * (px - t[1]) + ny * (py - t[2]) + nz * (pz - t[3])
        if abs(d) < depth and (not bestAbs or abs(d) < bestAbs) then
          local qx, qy, qz = px - d * nx, py - d * ny, pz - d * nz
          local pos, neg = false, false
          for k = 0, 2 do
            local i, j = k * 3, ((k + 1) % 3) * 3
            local ex, ey, ez = t[j + 1] - t[i + 1], t[j + 2] - t[i + 2], t[j + 3] - t[i + 3]
            local wx, wy, wz = qx - t[i + 1], qy - t[i + 2], qz - t[i + 3]
            local s = (ey * wz - ez * wy) * nx + (ez * wx - ex * wz) * ny + (ex * wy - ey * wx) * nz
            if s > 1e-6 then pos = true elseif s < -1e-6 then neg = true end
          end
          if not (pos and neg) then best, bestAbs = d, abs(d) end
        end
      end
    end
  end
  return best
end

-- how far (x, z) is behind a wall at the body heights over y (0 = not behind): behind at EVERY height (a counter /
-- low rail only at the knees is not a wall the person stands in - a shopkeeper behind the disc's counter is fine)
function M.behind(coll, x, y, z)
  local least
  for _, h in ipairs(M.HEIGHTS) do
    local d = M.nearestFace(coll, x, (y or 0) + h, z)
    if not (d and d < -M.EPS_IN) then return 0 end
    least = least and min(least, -d) or -d
  end
  return least or 0
end

-- the footprint points of an actor: a box prop's 4 corners + 4 edge middles (rotated by f), else a ring at 0.75 radius
function M.footprint(a)
  local pts = {}
  local w, d = a.w, a.d
  if w and d and w > 0 and d > 0 then
    local fa = rad(a.f or 0)
    local c, s = cos(fa), sin(fa)
    for _, q in ipairs({ { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 }, { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
      local lx, lz = q[1] * w / 2 * 0.9, q[2] * d / 2 * 0.9
      pts[#pts + 1] = { a.x + lx * c + lz * s, a.z - lx * s + lz * c }
    end
  else
    local r = (a.radius or 4) * 0.75
    for k = 0, 7 do local an = k * math.pi / 4; pts[#pts + 1] = { a.x + cos(an) * r, a.z + sin(an) * r } end
  end
  return pts
end

-- a: { x, y, z, f, radius?, w?, d?, kind = "npc"|"prop"|... }; returns a list of { check, detail }
function M.checkActor(coll, a, opt)
  opt = opt or {}
  local out = {}
  local y = a.y or 0
  if coll.floorAt then
    local ok, fy = pcall(coll.floorAt, coll, a.x, a.z, y + 6, 12)
    if ok and fy then
      if fy - y > 3 then out[#out + 1] = { "SUNK", ("%.1f u under the floor (floor %.1f)"):format(fy - y, fy) }
      elseif y - fy > 3 then out[#out + 1] = { "FLOAT", ("%.1f u over the floor (floor %.1f)"):format(y - fy, fy) } end
    elseif ok then
      local ok2, fy2 = pcall(coll.floorAt, coll, a.x, a.z, 4000, 8000)
      out[#out + 1] = { (ok2 and fy2 and fy2 > y) and "SUNK" or "FLOAT", ("no floor within 6 u of y %.1f (top floor %s)"):format(y, (ok2 and fy2) and ("%.1f"):format(fy2) or "none") }
    end
  end
  local bc = M.behind(coll, a.x, y, a.z)
  if bc > 0 then
    -- (a deep "behind" with most of the body ring clear = the far face of a corner / a lone sliver: EDGE, judge by eye)
    local nb = 0
    if not (a.w and a.d) then
      local r = (a.radius or 4) * 0.75
      for k = 0, 7 do local an = k * math.pi / 4; if M.behind(coll, a.x + cos(an) * r, y, a.z + sin(an) * r) > 0 then nb = nb + 1 end end
    else nb = 8 end
    if nb <= 2 and bc > 6 then out[#out + 1] = { "EDGE", ("centre %.1f u behind a face but %d/8 of the body ring clear at %.0f,%.0f"):format(bc, 8 - nb, a.x, a.z) }
    else out[#out + 1] = { "INWALL", ("centre %.1f u behind a wall face at %.0f,%.0f"):format(bc, a.x, a.z) } end
  end
  if opt.pushCheck ~= false and coll.pushWalls then
    local ok, px, pz = pcall(coll.pushWalls, coll, a.x, y, a.z, 1, 17)
    if ok and px and ((px - a.x) ^ 2 + (pz - a.z) ^ 2) > 0.25 then out[#out + 1] = { "PUSH", ("centre pushed %.1f u by the walls"):format(sqrt((px - a.x) ^ 2 + (pz - a.z) ^ 2)) } end
  end
  if bc == 0 then
    local worst, wx, wz = 0
    for _, p in ipairs(M.footprint(a)) do
      local b = M.behind(coll, p[1], y, p[2])
      if b > worst then worst, wx, wz = b, p[1], p[2] end
    end
    -- (a footprint point only a body / half a box from the centre: deeper "behind" is the far face of a corner, not this wall)
    local reach = (a.w and a.d) and (sqrt(a.w * a.w + a.d * a.d) / 2 + 2) or ((a.radius or 4) + 2)
    if worst > M.POKE and worst <= reach then out[#out + 1] = { "POKE", ("footprint %.1f u through a wall face at %.0f,%.0f"):format(worst, wx, wz) } end
  end
  return out
end

-- the nearest spot (2 u rings out to maxR) where the actor stands clear: no check fires there, a person has a ring of
-- 6 u free of wall faces and Wes's radius (4) is not pushed, and the floor is within 3 u of its y. Returns x, z or nil.
function M.nearestClear(coll, a, maxR)
  local y = a.y or 0
  local function clear(x, z)
    local t = { x = x, y = y, z = z, f = a.f, w = a.w, d = a.d, radius = a.radius }
    if coll.floorAt then local ok, fy = pcall(coll.floorAt, coll, x, z, y + 3, 6); if not (ok and fy and abs(fy - y) <= 3) then return false end end
    if #M.checkActor(coll, t, { pushCheck = true }) > 0 then return false end
    if not (a.w and a.d) then
      for k = 0, 7 do local an = k * math.pi / 4; if M.behind(coll, x + cos(an) * 6, y, z + sin(an) * 6) > 0 then return false end end
    end
    if coll.pushWalls then local ok, px, pz = pcall(coll.pushWalls, coll, x, y, z, 4, 17); if ok and px and ((px - x) ^ 2 + (pz - z) ^ 2) > 0.0625 then return false end end
    return true
  end
  for r = 2, maxR or 60, 2 do
    local best, bd
    local n = math.max(8, floor(2 * math.pi * r / 2))
    for k = 0, n - 1 do
      local an = 2 * math.pi * k / n
      local x, z = a.x + cos(an) * r, a.z + sin(an) * r
      if clear(x, z) then best, bd = { x, z }, r; break end
    end
    if best then return best[1], best[2] end
  end
  return nil
end

return M
