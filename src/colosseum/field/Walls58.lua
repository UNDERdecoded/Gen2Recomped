-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 58: THE WALLS STOP FROM THEIR FRONT SIDE ONLY (start.dol 0x8010E53C, the static-object case of
-- the wall push 0x8010EFE4 over each collision object's slot-2 part; round 52 read it, the port never used it).
--
-- Per wall triangle (0x34 bytes: three vertices, the unit normal at +0x24, the attribute at +0x30):
--   * the plane distance d = n . (p - v0) (0x8010C77C) must be >= 0 - a point BEHIND the triangle is never
--     stopped by it (not by its face, its edges or its corners);
--   * FACE: the point's projection on the plane (0x8010FA54) inside the triangle (0x8010F71C) and closer than
--     the radius -> pushed out from it;
--   * else EDGES: the attribute's upper half, low 3 bits (lhz +0x30 & 7), bit k (table r2 - 0x67B0 = 1 / 2 / 4)
--     makes edge k (vertex k -> k + 1) solid: the projection's parameter in [0, 1] (0x8010F5A4) and closer
--     than the radius;
--   * else CORNERS: vertex k is solid when edge k AND edge k + 2 (the one ending at it) are (table r2 - 0x67A8);
--   * the push puts the point at radius + 0.0001 from the hit (0x8010F6A0); 0x8010EFE4 repeats up to 10 times.
-- The game runs the face pass over every nearby triangle first, then the edge pass, then the corner pass; the
-- port takes, per triangle, its face, else an edge, else a corner (the same hits for one wall; the order only
-- matters where two walls meet).
-- The port keeps its body test (three spheres from the step height to the head) and its horizontal push-out.
--
-- Why it matters (round 57's v57c stall): M2_out's script turns collision object 28 on (native 118) while
-- flag 1027 is set and 1028 clear - a 200-unit plane across Pyrite's plaza facing south. In the game it keeps
-- Wes from leaving north after the "Help me" scene and lets him in from the north; the port's two-sided walls
-- shut the plaza from the north too (Wes coming back from the world map could not reach the windmill).
-- COLOSSEUM+ rooms (rec.plusRoom) keep the old two-sided push (their walls are made by the + tools).
--
-- No game data here.

local M = { ENABLED = true }
M.EPS = 0.0001                 -- r2 - 0x6798
M.EDGE_BITS = { 1, 2, 4 }      -- r2 - 0x67B0 / r2 - 0x67A8
M.stats = { calls = 0, face = 0, edge = 0, corner = 0, behind = 0 }

local sqrt, max, floor, abs = math.sqrt, math.max, math.floor, math.abs

local function bit(flags, k) return floor(flags / M.EDGE_BITS[k]) % 2 == 1 end

-- the attribute's edge flags (the upper half's low 3 bits)
function M.flags(attr) return floor((attr or 0) / 65536) % 8 end

-- the hit point of one triangle for the point p (part space), or nil: q, kind
function M.hit(t, px, py, pz, r)
  local ax, ay, az = t[1], t[2], t[3]
  local nx, ny, nz = t.nx or 0, t.ny or 0, t.nz or 0
  local d = nx * (px - ax) + ny * (py - ay) + nz * (pz - az)
  if d < 0 then return nil, "behind" end
  local r2 = r * r
  -- face: the projection inside the triangle
  if d < r then
    local qx, qy, qz = px - d * nx, py - d * ny, pz - d * nz
    -- (e x w) . n has one sign for all three edges when q is inside (either winding)
    local pos, neg = false, false
    for k = 0, 2 do
      local i, j = k * 3, ((k + 1) % 3) * 3
      local ex, ey, ez = t[j + 1] - t[i + 1], t[j + 2] - t[i + 2], t[j + 3] - t[i + 3]
      local wx, wy, wz = qx - t[i + 1], qy - t[i + 2], qz - t[i + 3]
      local s = (ey * wz - ez * wy) * nx + (ez * wx - ex * wz) * ny + (ex * wy - ey * wx) * nz
      if s > 1e-6 then pos = true elseif s < -1e-6 then neg = true end
    end
    if not (pos and neg) then return qx, qy, qz, "face" end
  end
  local fl = M.flags(t.attr)
  if fl == 0 then return nil end
  -- edges
  for k = 1, 3 do
    if bit(fl, k) then
      local i, j = (k - 1) * 3, (k % 3) * 3
      local ex, ey, ez = t[j + 1] - t[i + 1], t[j + 2] - t[i + 2], t[j + 3] - t[i + 3]
      local ee = ex * ex + ey * ey + ez * ez
      if ee > 0 then
        local u = ((px - t[i + 1]) * ex + (py - t[i + 2]) * ey + (pz - t[i + 3]) * ez) / ee
        if u >= 0 and u <= 1 then
          local qx, qy, qz = t[i + 1] + u * ex, t[i + 2] + u * ey, t[i + 3] + u * ez
          if (px - qx) ^ 2 + (py - qy) ^ 2 + (pz - qz) ^ 2 < r2 then return qx, qy, qz, "edge" end
        end
      end
    end
  end
  -- corners: vertex k between edge k and edge k + 2
  for k = 1, 3 do
    local prev = (k + 1) % 3 + 1
    if bit(fl, k) and bit(fl, prev) then
      local i = (k - 1) * 3
      local qx, qy, qz = t[i + 1], t[i + 2], t[i + 3]
      if (px - qx) ^ 2 + (py - qy) ^ 2 + (pz - qz) ^ 2 < r2 then return qx, qy, qz, "corner" end
    end
  end
  return nil
end

-- pt_c4 (PLAYTEST-C4, 2026-12-28): THE PINCH. M2_cave_1F_2 (Pyrite cave, MIROR B.'s stage): after battle 164 the
-- disc's own fn 21 places Wes ON the stage (native 59 (0, 100, 1.47, 9.75, -51.0), facing the ramp) and Rui behind
-- him; the stage's only way down is a ramp whose mouth is 7.64 u wide between two flagged vertical corner edges
-- (collision object 3: (-2.33, -42.42) and (5.31, -42.48)). With radius 4.0 both corners push Wes back (net -z, the
-- sideways parts cancel) and he stops at z -43.6 for ever: PLUSLE (row 8 fn 9, 1045) and the way out (fn 12, 1046)
-- were unreachable - a story soft-lock. The character step's radius is the row's +0x18 (0x8018E9B4 -> 0x8018F5E4),
-- or 3.0 without a row (sda2 -0x5EB4); the game's own story needs Wes through this 7.64 u mouth, so a body pinched
-- between walls pushing in OPPOSITE directions is re-solved with a smaller radius (down to PINCH_MIN, never below
-- the game's 3.0): only gaps between 2 x PINCH_MIN and 2 x radius change; a single wall, a corner or a doorway face
-- keeps the full radius.
M.PINCH_C4 = true      -- pt_c4: switch
M.PINCH_MIN = 3.75     -- pt_c4: the smallest radius a pinch may use (gaps >= 7.5 u pass)
M.PINCH_STEP = 0.0625  -- pt_c4
M.stats.pinch, M.stats.pinchFit = 0, 0 -- pt_c4

function M.install(FC, candidates)
  if FC._walls58 then return end
  FC._walls58 = true
  local old = FC.pushWalls
  M.oldPush = old
  local cand = {}
  local push58 -- pt_c4: the push below as a function of the radius (returns x, z, hits, pinched)
  FC.pushWalls = function(self, x, y, z, r, h, slots) -- pt_c4: the pinch wrapper
    if not M.ENABLED or self.walls58 == false or not candidates then return old(self, x, y, z, r, h, slots) end
    local ox, oz, hits, pinched = push58(self, x, y, z, r, h, slots)
    if not (pinched and M.PINCH_C4) then return ox, oz, hits end
    M.stats.pinch = M.stats.pinch + 1
    local rr = r - M.PINCH_STEP
    while rr >= M.PINCH_MIN - 1e-9 do
      local px, pz, ph, pp = push58(self, x, y, z, rr, h, slots)
      if not pp then M.stats.pinchFit = M.stats.pinchFit + 1; return px, pz, ph end
      rr = rr - M.PINCH_STEP
    end
    return ox, oz, hits
  end
  push58 = function(self, x, y, z, r, h, slots)
    local dirs = {} -- pt_c4: horizontal push directions of this call
    M.stats.calls = M.stats.calls + 1
    self:_keys()
    slots = slots or { 2 }
    local hits = 0
    local y0 = y + FC.STEP + r
    local y1 = y + max(h - r, FC.STEP + r)
    local heights = { y0, (y0 + y1) / 2, y1 }
    for _ = 1, 10 do -- 0x8010EFE4: up to 10 push-outs
      local moved = false
      for _, slot in ipairs(slots) do
        for _, P in ipairs(self.slots[slot]) do
          local px, pz = x - P.dx, z - P.dz
          local n = candidates(self, P, px, pz, r, cand)
          for k = 1, n do
            local t = P.tris[cand[k]]
            if abs(t.ny) < 0.9 then
              for hi = 1, #heights do
                local cy = heights[hi] - P.dy
                local qx, qy, qz, kind = M.hit(t, px, cy, pz, r)
                if qx then
                  local dx, dy, dz = px - qx, cy - qy, pz - qz
                  local hl = sqrt(dx * dx + dz * dz)
                  local nx, nz
                  if hl > 1e-4 then nx, nz = dx / hl, dz / hl
                  else
                    local l = sqrt(t.nx * t.nx + t.nz * t.nz)
                    if l < 1e-4 then nx, nz = 0, 0 else nx, nz = t.nx / l, t.nz / l end
                  end
                  local need = sqrt(max(0, (r + M.EPS) ^ 2 - dy * dy)) - hl
                  if need > 0 and (nx ~= 0 or nz ~= 0) then
                    px, pz = px + nx * need, pz + nz * need
                    hits, moved = hits + 1, true
                    M.stats[kind] = M.stats[kind] + 1
                    if #dirs < 16 then dirs[#dirs + 1] = { nx, nz } end -- pt_c4
                  end
                elseif qy == "behind" then -- r59: hit returns nil, "behind" (the 2nd value; the stat never counted)
                  M.stats.behind = M.stats.behind + 1
                end
              end
            end
          end
          x, z = px + P.dx, pz + P.dz
        end
      end
      if not moved then break end
    end
    local pinched = false -- pt_c4: two pushes in opposite directions (a gap narrower than the body)
    for i = 1, #dirs - 1 do
      for j = i + 1, #dirs do
        if dirs[i][1] * dirs[j][1] + dirs[i][2] * dirs[j][2] < -0.7 then pinched = true; break end
      end
      if pinched then break end
    end
    return x, z, hits, pinched
  end
end

return M
