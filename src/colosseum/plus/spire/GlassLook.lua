-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ RAYQUAZA round 7: THE GLASS FLATS and THE GLASS LABYRINTH drawn (chapter E14 / LQ18 MEWTWO, COLOSSEUM_PLUS.md
-- 31.18). From a room's `spire.glass` record (the props are library_r7's Blender models; this adds what moves):
--   * mirrors = { { axis = "x" | "z", at, a0, a1, side, reach? } }   REFLECTIONS: a mirror line (the plane axis = at, spanning
--               a0..a1 along the other axis; `side` = the sign of the room's real side) shows MIRRORED copies of Wes, RUI,
--               the + people and the props within `reach` in front of it - the model drawn again through a reflection
--               matrix (a true mirror image: handedness flipped, culling off). Behind each mirror the room's floor runs
--               on (a blocked "annex"), so the image stands on a floor of its own and depth sorts it against the room;
--   * storm   = { x0, z0, x1, z1, every?, y? }   THE GLASS STORM: lightning strikes the flats (a jagged white-violet bolt
--               from the sky, a flash pool and a ring of glints where it lands, every few seconds at hashed spots);
--   * glints  = { { x0, z0, x1, z1, n?, y? } }   GLASS SAND: four-point sparkles twinkling over fused ground;
--   * trails  = { { pts = { { x, z } ... }, when = <cond> } }   the PSI TRAIL the compass shows: violet motes drifting along
--               a path (the repeating rooms' true door);
--   * clue    = { pts = { { x, y, z } ... }, when = <cond>, beat? } the PRISM COURT's mirror clue: a pulse on each reflected
--               statue in turn, then a pause (the order the trial wants);
--   * aura    = { x, y, z, r, when }   MEWTWO's psychic aura over the cage (slow violet rings rising).
-- Called from plus/spire/SpireLook.draw3d (this line's own pass) with its vertex lists. Original code, no disc data.

local M = {}
M.stats = { ghosts = 0, bolts = 0, glints = 0, trails = 0, clues = 0, draws = 0, ghostErr = nil }
local sin, cos, floor, min, max, abs, sqrt, pi = math.sin, math.cos, math.floor, math.min, math.max, math.abs, math.sqrt, math.pi
local function hash(i, j, s) local n = sin(i * 127.1 + j * 311.7 + (s or 0) * 74.7) * 43758.5453; return n - floor(n) end
M.hash = hash

-- ---- pure helpers (tested) -------------------------------------------------------------------------------------------
-- the row-major reflection matrix of a mirror plane (axis "x": x = at; axis "z": z = at)
function M.reflectMat(axis, at)
  if axis == "x" then return { -1, 0, 0, 2 * at, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1 } end
  return { 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, -1, 2 * at, 0, 0, 0, 1 }
end
-- a point's image in the mirror
function M.reflectPt(axis, at, x, z)
  if axis == "x" then return 2 * at - x, z end
  return x, 2 * at - z
end
-- does the mirror see an actor at (x, z)? (in front of it on the room's side, within reach, inside the span + a margin)
function M.sees(m, x, z)
  local d, along
  if m.axis == "x" then d, along = (x - m.at) * (m.side or 1), z else d, along = (z - m.at) * (m.side or 1), x end
  if d <= 0.5 or d > (m.reach or 170) then return false end
  local a0, a1 = min(m.a0, m.a1), max(m.a0, m.a1)
  return along >= a0 - 30 and along <= a1 + 30
end
-- the n-th lightning strike: when it falls (seconds) and where (deterministic)
function M.strike(storm, k)
  local every = storm.every or 5
  local t0 = k * every + hash(k, 3, 7) * every * 0.6
  local x = storm.x0 + (storm.x1 - storm.x0) * hash(k, 1, 11)
  local z = storm.z0 + (storm.z1 - storm.z0) * hash(k, 2, 13)
  return t0, x, z
end
-- the bolt's jagged points from (x, top, z) down to (x, y, z)
function M.boltPts(x, z, y, top, k, n)
  local pts = {}
  n = n or 9
  for i = 0, n do
    local u = i / n
    local jx = (i == 0 or i == n) and 0 or (hash(k, i, 5) - 0.5) * 70 * (1 - u * 0.5)
    local jz = (i == 0 or i == n) and 0 or (hash(k, i, 9) - 0.5) * 50 * (1 - u * 0.5)
    pts[#pts + 1] = { x + jx, top + (y - top) * u, z + jz }
  end
  return pts
end
-- the clue's lit statue at time t: 1..#pts, or nil in the pause
function M.clueAt(n, t, beat)
  beat = beat or 1.1
  local cyc = (n + 2) * beat
  local u = (t % cyc) / beat
  local i = floor(u) + 1
  if i > n then return nil, 0 end
  return i, u - floor(u)
end

-- ---- the reflections: actors drawn again through the mirror ------------------------------------------------------------
local function actorDrawMirrored(a, vp, view, R)
  local MM = require("src.colosseum.render.ModelMesh")
  local mesh = a.m and a.m.mesh
  if not mesh or a.hidden then return 0 end
  if mesh.skin and a.clip ~= nil then mesh:setPose(a.clip, a.frame or 0) end
  local w = MM.mul4(R, a:world())
  return mesh:draw(MM.mul4(vp, w), { flipY = -1, texMatrix = true, view = MM.mul4(view, w), lights = a.m.rec and a.m.rec.lights, noSort = true, noCull = true })
end
M.drawMirrored = actorDrawMirrored -- league4: hm/HmGround's polished floors draw the people and props mirrored under them
function M.ghosts(f, vp, view, mirrors)
  if not (f and vp and view and mirrors and #mirrors > 0) then return 0 end
  local g = love.graphics
  local n = 0
  g.push("all")
  local ok, err = pcall(function()
    for _, m in ipairs(mirrors) do
      local R = M.reflectMat(m.axis, m.at)
      local list = {}
      if f.player and not f.playerHidden then list[#list + 1] = f.player end
      local pa = f.partner
      if pa and f.scripts and f.scripts.cut and f.scripts.cut.partnerShown and f.scripts.cut:partnerShown() then list[#list + 1] = pa end
      for _, a in ipairs(f.npcs or {}) do
        if a.plus and not a.plus.noReflect and not a.hidden then list[#list + 1] = a end
        if (a.lavaCaptive or a.hmObstacle) and not a.hidden then list[#list + 1] = a end
      end
      for _, a in ipairs(list) do
        if a.x and M.sees(m, a.x, a.z) then
          actorDrawMirrored(a, vp, view, R)
          n = n + 1
        end
      end
    end
  end)
  g.pop()
  if not ok then M.stats.ghostErr = tostring(err) end
  M.stats.ghosts = n
  return n
end

-- ---- the 3D pass (vertex lists) ----------------------------------------------------------------------------------------
function M.draw(d, t, v, w, a, quad, box, test, f)
  M.stats.draws = M.stats.draws + 1
  -- THE GLASS STORM: the strikes of the last second (a bolt lasts 0.35 s, its glow 1 s)
  local storm = d.storm
  if storm then
    local every = storm.every or 5
    local k0 = floor(t / every)
    local y = storm.y or 0
    for k = k0 - 1, k0 do
      if k >= 0 then
        local t0, x, z = M.strike(storm, k)
        local age = t - t0
        if age >= 0 and age < 1.0 then
          if age < 0.35 then
            local pts = M.boltPts(x, z, y, (storm.top or 520), k)
            local wid = 5
            for i = 1, #pts - 1 do
              local p, q = pts[i], pts[i + 1]
              local fl = (age < 0.08 or (age > 0.16 and age < 0.22)) and 1 or 0.55
              quad(w, { p[1] - wid, p[2], p[3], 0, 0, 0.95, 0.9, 1.0, fl }, { p[1] + wid, p[2], p[3], 1, 0, 0.95, 0.9, 1.0, fl },
                { q[1] + wid, q[2], q[3], 1, 1, 0.8, 0.7, 1.0, fl }, { q[1] - wid, q[2], q[3], 0, 1, 0.8, 0.7, 1.0, fl })
              quad(w, { p[1], p[2], p[3] - wid, 0, 0, 0.95, 0.9, 1.0, fl * 0.6 }, { p[1], p[2], p[3] + wid, 1, 0, 0.95, 0.9, 1.0, fl * 0.6 },
                { q[1], q[2], q[3] + wid, 1, 1, 0.8, 0.7, 1.0, fl * 0.6 }, { q[1], q[2], q[3] - wid, 0, 1, 0.8, 0.7, 1.0, fl * 0.6 })
            end
            M.stats.bolts = M.stats.bolts + 1
          end
          local k2 = max(0, 1 - age)
          local R = 60 + age * 50
          quad(w, { x - R, y + 1.2, z - R, 0, 0, 0.9, 0.85, 1.0, 0.7 * k2 }, { x + R, y + 1.2, z - R, 1, 0, 0.9, 0.85, 1.0, 0.7 * k2 },
            { x + R, y + 1.2, z + R, 1, 1, 0.7, 0.6, 1.0, 0.7 * k2 }, { x - R, y + 1.2, z + R, 0, 1, 0.7, 0.6, 1.0, 0.7 * k2 })
          for i = 1, 10 do
            local an = i / 10 * 2 * pi + hash(k, i, 3)
            local rr = 20 + age * 90 * hash(k, i, 4)
            local gx, gz = x + cos(an) * rr, z + sin(an) * rr
            local s = 3 * k2
            quad(w, { gx - s, y + 2, gz, 0, 0, 1, 1, 1, k2 }, { gx, y + 2 + s, gz, 1, 0, 1, 1, 1, k2 }, { gx + s, y + 2, gz, 1, 1, 1, 1, 1, k2 }, { gx, y + 2 - s, gz, 0, 1, 1, 1, 1, k2 })
          end
        end
      end
    end
  end
  -- GLASS SAND: four-point sparkles twinkling
  for gi, gl in ipairs(d.glints or {}) do
    local n = gl.n or 60
    for i = 1, n do
      local ph = (t * (0.5 + hash(i, gi, 2)) + hash(i, gi, 6)) % 1
      local k = max(0, 1 - abs(ph - 0.5) * 6)
      if k > 0.01 then
        local x = gl[1] + (gl[3] - gl[1]) * hash(i, gi, 8)
        local z = gl[2] + (gl[4] - gl[2]) * hash(i, gi, 10)
        local y = (gl.y or 0.8)
        local s = 2.6 * k
        quad(w, { x - s * 2, y, z, 0, 0, 1, 1, 1, k * 0.8 }, { x, y, z - s * 0.4, 1, 0, 1, 1, 1, k * 0.8 }, { x + s * 2, y, z, 1, 1, 1, 1, 1, k * 0.8 }, { x, y, z + s * 0.4, 0, 1, 1, 1, 1, k * 0.8 })
        quad(w, { x - s * 0.4, y, z, 0, 0, 1, 1, 1, k * 0.8 }, { x, y, z - s * 2, 1, 0, 1, 1, 1, k * 0.8 }, { x + s * 0.4, y, z, 1, 1, 1, 1, 1, k * 0.8 }, { x, y, z + s * 2, 0, 1, 1, 1, 1, k * 0.8 })
        M.stats.glints = M.stats.glints + 1
      end
    end
  end
  -- the mirrors' silver sheen over their images (alpha list, depth-tested: drawn after the mirrored actors)
  for mi, m in ipairs(d.mirrors or {}) do
    local h = m.h or 60
    local a0, a1 = min(m.a0, m.a1), max(m.a0, m.a1)
    local off = 0.6 * (m.side or 1)
    local sh = 0.12 + 0.05 * sin(t * 0.7 + mi)
    local n = max(1, floor((a1 - a0) / 40))
    for i = 0, n - 1 do
      local s0, s1 = a0 + (a1 - a0) * i / n, a0 + (a1 - a0) * (i + 1) / n
      local k0 = sh + 0.1 * hash(i, mi, 1)
      local P = function(s, y, al) if m.axis == "x" then return { m.at + off, y, s, 0, 0, 0.82, 0.9, 0.96, al } end return { s, y, m.at + off, 0, 0, 0.82, 0.9, 0.96, al } end
      quad(a, P(s0, 2, k0 + 0.1), P(s1, 2, k0 + 0.1), P(s1, h, k0), P(s0, h, k0))
    end
  end
  -- THE PSI TRAIL: violet motes along the path to the true door
  for ti, tr in ipairs(d.trails or {}) do
    if test(tr.when) then
      local pts = tr.pts
      local segL, total = {}, 0
      for i = 1, #pts - 1 do local L = sqrt((pts[i + 1][1] - pts[i][1]) ^ 2 + (pts[i + 1][2] - pts[i][2]) ^ 2); segL[i] = L; total = total + L end
      local n = floor(total / 14)
      for i = 0, n do
        local s = ((i * 14 + t * 30) % total)
        local j, acc = 1, 0
        while j < #pts - 1 and acc + segL[j] < s do acc = acc + segL[j]; j = j + 1 end
        local u = segL[j] > 0 and (s - acc) / segL[j] or 0
        local x = pts[j][1] + (pts[j + 1][1] - pts[j][1]) * u
        local z = pts[j][2] + (pts[j + 1][2] - pts[j][2]) * u
        local y = 3 + sin(t * 3 + i) * 1.5
        local k = 0.55 + 0.45 * sin(t * 4 + i * 1.7)
        local r = 4
        quad(w, { x - r, y, z - r, 0, 0, 0.72, 0.4, 1.0, k }, { x + r, y, z - r, 1, 0, 0.72, 0.4, 1.0, k }, { x + r, y, z + r, 1, 1, 0.72, 0.4, 1.0, k }, { x - r, y, z + r, 0, 1, 0.72, 0.4, 1.0, k })
      end
      M.stats.trails = M.stats.trails + 1
    end
  end
  -- THE PRISM COURT's mirror clue: a pulse on each reflected statue in turn
  local cl = d.clue
  if cl and test(cl.when) then
    local i, u = M.clueAt(#cl.pts, t, cl.beat)
    if i then
      local p = cl.pts[i]
      local k = sin(u * pi)
      local r = 16 + 10 * k
      quad(w, { p[1] - r, p[2], p[3] - r, 0, 0, 0.5, 1.0, 0.95, 0.85 * k }, { p[1] + r, p[2], p[3] - r, 1, 0, 0.5, 1.0, 0.95, 0.85 * k },
        { p[1] + r, p[2], p[3] + r, 1, 1, 0.5, 1.0, 0.95, 0.85 * k }, { p[1] - r, p[2], p[3] + r, 0, 1, 0.5, 1.0, 0.95, 0.85 * k })
      quad(w, { p[1] - r, p[2] + 14, p[3], 0, 0, 0.5, 1.0, 0.95, 0.6 * k }, { p[1] + r, p[2] + 14, p[3], 1, 0, 0.5, 1.0, 0.95, 0.6 * k },
        { p[1] + r, p[2] + 40, p[3], 1, 1, 0.5, 1.0, 0.95, 0.0 }, { p[1] - r, p[2] + 40, p[3], 0, 1, 0.5, 1.0, 0.95, 0.0 })
      M.stats.clues = M.stats.clues + 1
    end
  end
  -- MEWTWO's psychic aura: slow violet rings rising over the cage
  local au = d.aura
  if au and test(au.when) then
    for i = 0, 3 do
      local u = ((t * 0.35) + i / 4) % 1
      local y = au.y + u * (au.h or 60)
      local r = au.r * (0.7 + 0.5 * u)
      local k = (1 - u) * 0.5
      local N = 6
      for j = 0, N - 1 do
        local a0, a1 = j / N * 2 * pi + t * 0.4, (j + 1) / N * 2 * pi + t * 0.4
        quad(w, { au.x + cos(a0) * r, y, au.z + sin(a0) * r, 0, 0, 0.7, 0.4, 1.0, k }, { au.x + cos(a1) * r, y, au.z + sin(a1) * r, 1, 0, 0.7, 0.4, 1.0, k },
          { au.x + cos(a1) * r, y + 3, au.z + sin(a1) * r, 1, 1, 0.7, 0.4, 1.0, 0 }, { au.x + cos(a0) * r, y + 3, au.z + sin(a0) * r, 0, 1, 0.7, 0.4, 1.0, 0 })
      end
    end
  end
end

return M
