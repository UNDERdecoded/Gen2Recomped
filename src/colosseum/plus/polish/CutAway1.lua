-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- CPLUS-TRAINERCULL-1 (tag cptc1): A ROOF SEEN FROM OUTSIDE IS SEE-THROUGH WHERE IT HIDES WES (Heart of Orre only).
-- User: "if your viewing a texture from the outside for example it's a roof ... it should be see through this will fix the camera in some
-- areas when viewing from above"; "the see through roofs etc was meant for heart of ore".
--
-- polish/OneSide1 drops the BACKS of our walls and overhangs. A solid (a house, a rock mass, a roof slab, a tower) still turns its outside to
-- a camera above or behind it. Here: frame(f, vp, view) (one line after the camera of the three + field draws: Field, HmGround, RoadPatch)
-- asks a few times a second whether something solid stands between the eye and Wes, and if so opens a soft-edged hole round him in
-- whatever is NEARER than he is. render/CmdlMesh's pixel shader does it (cutHole / cutZ, sent only while a hole is open or closing; plain
-- Colosseum and XD never send them: 0 = off, the picture as before). People, Wes and the shadow pass are never cut.
--   * the hole ends at his feet: on the screen the floor before him lies lower, so no hole in the ground;
--   * it opens and closes in about a quarter of a second, its rim is a fine dot pattern (no blending: phones too);
--   * no extra draw, no canvas, no texture.
-- WHAT COUNTS AS IN THE WAY: an assembled room's own triangles, a disc room's drawn walls (both field/CameraOcclusion: the cull setting
-- respected; a room without them: polish/PolishCamGuard's record), and props / buildings of 14 u and more by their boxes. Leaves (their
-- own shader, foliage/*) are never cut, only the trunk.

local M = { ON = true, stats = { checks = 0, blocked = 0, frames = 0 } }
M.EVERY = 0.12            -- s between two looks
M.IN, M.OUT = 6, 5        -- the hole's speed (1 / s)
M.POINTS = { 5, 10, 15.5 } -- u over his feet; hidden = two of the three
M.R = 17                  -- the hole's half height in u round his middle (he is 17 u tall)
M.NEAR = 7                -- u in front of him from which things are cut
M.TALL = 14
M.SKIP = { "bush", "fern", "grass", "flag", "banner" }

-- townfit6: the same hole for modules that draw their own steel with their own shader (umbral/UmbralLook, space/SpaceLook, lava/LavaLook's
-- solid shader = deeplab/DeepLook's shutters): DECL among the pixel uniforms, HIT first in effect() (its screen argument is `sc`), send() before
-- the draw, send(sh, true) after it
M.DECL = "uniform LOVE_HIGHP_OR_MEDIUMP float cutZ; uniform LOVE_HIGHP_OR_MEDIUMP vec4 cutHole; uniform float cutLow; // CutAway1 (0 = none)\n"
M.HIT = [[
    if (cutZ > 0.0 && gl_FragCoord.z < cutZ) {
        vec2 cq = (sc / love_ScreenSize.xy - cutHole.xy) * cutHole.zw;
        float cd = dot(cq, cq);
        if (cq.y < cutLow && (cd < 0.75 || (cd < 1.0 && mod(floor(sc.x) + floor(sc.y), 2.0) < 0.5))) { discard; }
    }
]]
local sent = setmetatable({}, { __mode = "k" }) -- shader -> a hole is set in it
function M.send(sh, off)
  local cu = not off and package.loaded["src.colosseum.render.CmdlMesh"]
  cu = cu and cu.cut or nil
  if not cu and not sent[sh] then return end
  if not sh:hasUniform("cutZ") then return end
  sh:send("cutZ", cu and cu[6] or 0)
  if cu then sh:send("cutHole", { cu[1], cu[2], cu[3], cu[4] }); sh:send("cutLow", cu[5]) end
  sent[sh] = cu ~= nil or nil
end

local sqrt, min, max, abs, sin, cos, rad = math.sqrt, math.min, math.max, math.abs, math.sin, math.cos, math.rad

-- pure: the eye of a row-major view matrix
function M.eye(v)
  local tx, ty, tz = v[4], v[8], v[12]
  return -(v[1] * tx + v[5] * ty + v[9] * tz), -(v[2] * tx + v[6] * ty + v[10] * tz), -(v[3] * tx + v[7] * ty + v[11] * tz)
end

-- pure: does the segment p -> e enter a box (its bounds bn / bx, at x y z, facing deg, scale s; shrunk by k on the sides)?
function M.boxHit(bn, bx, x, y, z, facing, s, k, px, py, pz, ex, ey, ez, inside)
  local a = rad(facing or 0)
  local c, d = cos(a), sin(a)
  local function loc(qx, qy, qz) local dx, dz = qx - x, qz - z; return (dx * c - dz * d) / s, (qy - y) / s, (dx * d + dz * c) / s end
  local ax, ay, az = loc(px, py, pz)
  local gx, gy, gz = loc(ex, ey, ez)
  local mx, mz, hx, hz = (bn[1] + bx[1]) / 2, (bn[3] + bx[3]) / 2, (bx[1] - bn[1]) / 2 * k, (bx[3] - bn[3]) / 2 * k
  if not inside and abs(ax - mx) < hx and abs(az - mz) < hz and ay > bn[2] and ay < bx[2] then return false end -- (Wes stands inside its box: a doorway, a porch)
  local t0, t1 = 0, 1
  for i = 1, 3 do
    local o, g = (i == 1 and ax or i == 2 and ay or az), (i == 1 and gx or i == 2 and gy or gz)
    local lo, hi = (i == 1 and mx - hx or i == 2 and bn[2] or mz - hz), (i == 1 and mx + hx or i == 2 and bx[2] or mz + hz)
    local dl = g - o
    if abs(dl) < 1e-9 then if o < lo or o > hi then return false end
    else
      local u, w = (lo - o) / dl, (hi - o) / dl
      if u > w then u, w = w, u end
      t0, t1 = max(t0, u), min(t1, w)
      if t0 > t1 then return false end
    end
  end
  return true
end

local function skips(a)
  if a._tc1skip == nil then
    local e = type(a.plus) == "table" and a.plus or {}
    local s = (tostring(e.piece or "") .. " " .. tostring(e.model or "")):lower()
    a._tc1skip = e.char ~= nil or e.talk ~= nil and e.piece == nil
    for _, w in ipairs(M.SKIP) do if s:find(w, 1, true) then a._tc1skip = true end end
  end
  return a._tc1skip
end

-- a model's own triangles (read back from its mesh once, when its box first stands in the way; at most one model a look):
-- { P = 9 numbers a triangle, n, bn, bx }; an arch, a bed or a lamp has a big box and hides nobody
M.MAX_TRIS = 24000 -- (above it every 2nd, 3rd ... triangle)
function M.tris(mesh)
  local count, map = mesh:getVertexCount(), mesh:getVertexMap()
  local n = math.floor((map and #map or count) / 3)
  local step = math.ceil(n / M.MAX_TRIS)
  local P, k, bn, bx = {}, 0, { 1e9, 1e9, 1e9 }, { -1e9, -1e9, -1e9 }
  for t = 0, n - 1, step do
    for i = 1, 3 do
      local j = t * 3 + i
      local x, y, z = mesh:getVertexAttribute(map and map[j] or j, 1)
      P[k + 1], P[k + 2], P[k + 3] = x, y, z; k = k + 3
      if x < bn[1] then bn[1] = x end; if y < bn[2] then bn[2] = y end; if z < bn[3] then bn[3] = z end
      if x > bx[1] then bx[1] = x end; if y > bx[2] then bx[2] = y end; if z > bx[3] then bx[3] = z end
    end
  end
  return { P = P, n = k / 9, bn = bn, bx = bx }
end

-- pure: does the segment o -> e (model space) hit one of the triangles?
function M.triHit(T, ox, oy, oz, ex, ey, ez)
  local P = T.P
  local dx, dy, dz = ex - ox, ey - oy, ez - oz
  for i = 0, T.n - 1 do
    local k = i * 9
    local ax, ay, az = P[k + 1], P[k + 2], P[k + 3]
    local ux, uy, uz = P[k + 4] - ax, P[k + 5] - ay, P[k + 6] - az
    local wx, wy, wz = P[k + 7] - ax, P[k + 8] - ay, P[k + 9] - az
    local px, py, pz = dy * wz - dz * wy, dz * wx - dx * wz, dx * wy - dy * wx
    local det = ux * px + uy * py + uz * pz
    if det > 1e-9 or det < -1e-9 then
      local inv = 1 / det
      local tx, ty, tz = ox - ax, oy - ay, oz - az
      local u = (tx * px + ty * py + tz * pz) * inv
      if u >= 0 and u <= 1 then
        local qx, qy, qz = ty * uz - tz * uy, tz * ux - tx * uz, tx * uy - ty * ux
        local v = (dx * qx + dy * qy + dz * qz) * inv
        if v >= 0 and u + v <= 1 then local t = (wx * qx + wy * qy + wz * qz) * inv; if t > 0 and t < 1 then return true end end
      end
    end
  end
  return false
end

local infos = setmetatable({}, { __mode = "k" }) -- love mesh -> M.tris / false
function M.info(mesh)
  if not mesh then return false end
  local I = infos[mesh]
  if I == nil and (M._budget or 1) > 0 then
    M._budget = (M._budget or 1) - 1
    local t0 = love.timer.getTime()
    local ok, r = pcall(M.tris, mesh)
    I = ok and r or false; infos[mesh] = I
    M.stats.models = (M.stats.models or 0) + 1; M.stats.modelMs = math.max(M.stats.modelMs or 0, (love.timer.getTime() - t0) * 1000)
  end
  return I
end

-- one prop: its box, then its triangles
local function propHides(a, px, py, pz, ex, ey, ez, notIn)
  local cm = a.m.mesh
  local lm = cm and cm.mesh
  local rec = a.m.rec
  local s = tonumber(a.scale) or 1
  local bn, bx = rec and rec.bmin, rec and rec.bmax
  local I
  if not (bn and bx) then I = lm and M.info(lm); if not I then return false end; bn, bx = I.bn, I.bx end
  if (bx[2] - bn[2]) * s < M.TALL then return false end
  if not M.boxHit(bn, bx, a.x, a.y or 0, a.z, a.facing, s, 1, px, py, pz, ex, ey, ez, not notIn) then return false end -- townfit6: notIn
  if not lm then return true end
  I = I or M.info(lm)
  if not I then return false end
  local r = rad(a.facing or 0)
  local c, d = cos(r), sin(r)
  local function loc(qx, qy, qz) local dx, dz = qx - a.x, qz - a.z; return (dx * c - dz * d) / s, (qy - (a.y or 0)) / s, (dx * d + dz * c) / s end
  local ox, oy, oz = loc(px, py, pz)
  local gx, gy, gz = loc(ex, ey, ez)
  return M.triHit(I, ox, oy, oz, gx, gy, gz)
end

-- the solid scenery some rooms draw with modules of their own (world space): the round rooms' shell, the canyon rings round a room
M.STEEL = { "src.colosseum.plus.umbral.UmbralLook", "src.colosseum.plus.space.SpaceLook" }
-- pure: a point into the frame of a row-major matrix (turn + even scale + move)
function M.inv(m, x, y, z)
  local dx, dy, dz = x - m[4], y - m[8], z - m[12]
  local k = 1 / max(1e-9, m[1] * m[1] + m[5] * m[5] + m[9] * m[9])
  return (m[1] * dx + m[5] * dy + m[9] * dz) * k, (m[2] * dx + m[6] * dy + m[10] * dz) * k, (m[3] * dx + m[7] * dy + m[11] * dz) * k
end
function M.shells(f)
  local out = {}
  local function mine(name) local S = package.loaded[name]; local s = S and not S.OFF and S.state; return s and s.parts and s.rec == f.rec and s.parts or nil end
  local p = mine("src.colosseum.plus.aerie.AerieRound"); if p then out[#out + 1] = p.shell end
  p = mine("src.colosseum.plus.salv.SalvVista"); if p then out[#out + 1] = p.mesas; for _, m in ipairs(p.flanks or {}) do out[#out + 1] = m end end
  p = mine("src.colosseum.plus.salv.SalvAerie"); if p then out[#out + 1] = p.rock end
  -- townfit6: the crater's mouth and its painted sky (the farthest zoom from behind stands outside it), THE AERIE's hull over the camp (its own
  -- matrix), the steel of the umbral / space rooms
  if p then if p.sky then out[#out + 1] = p.sky end; if p.mouth then out[#out + 1] = p.mouth end end
  if p and p.ship and p.ship.hull then
    local S = package.loaded["src.colosseum.plus.salv.SalvAerie"]
    local ok, m = pcall(S.model, S.state.sa)
    if ok and m then out[#out + 1] = { p.ship.hull, m }; if p.ship.belly then out[#out + 1] = { p.ship.belly, m } end end
  end
  for _, n in ipairs(M.STEEL) do
    local S = package.loaded[n]
    local s = S and not S.OFF and S.state
    if type(s) == "table" and s.rec == f.rec then out[#out + 1] = s.steel; if s.steel2 then out[#out + 1] = s.steel2 end end
  end
  local B = package.loaded["src.colosseum.plus.prologue.P1Backdrop"]
  local def = f.rec and f.rec.plusRoom
  local m = B and B.cache and def and B.cache[def]
  if m and m.mesh then out[#out + 1] = m.mesh end
  return out
end

-- what stands between the point (px, py, pz) and the eye: "room" / "disc" / the prop's id, or nil
function M.between(f, px, py, pz, ex, ey, ez, notIn) -- townfit6: notIn = a prop whose box holds the point is the subject itself
  local HG = package.loaded["src.colosseum.plus.hm.HmGround"]
  local st = HG and HG.state
  if st and st.f == f and type(st.def) == "table" then
    local CG = require("src.colosseum.plus.polish.PolishCamGuard")
    -- the room's own triangles (cave shells, overhangs, reshaped rock: more than the guard's boxes know); the ray grid once a room
    local mesh = st.mesh
    if mesh and mesh._tc1bytes then
      local t0 = love.timer.getTime()
      local CO = require("src.colosseum.field.CameraOcclusion")
      local big = CO.BIG
      CO.BIG = 1200 -- (a disc room leaves out faces over 260 u: skies; ours has walls and slabs that long)
      local okO, occ = pcall(CO.new, mesh._tc1bytes)
      CO.BIG = big
      mesh._tc1occ, mesh._tc1bytes = okO and occ or nil, nil
      M.stats.gridMs = (love.timer.getTime() - t0) * 1000
    end
    local o1 = mesh and mesh._tc1occ
    if o1 then
      local dx, dy, dz = ex - px, ey - py, ez - pz
      local L = sqrt(dx * dx + dy * dy + dz * dz)
      if L > 12 then
        local k = M.SKIN / L -- townfit6: was 5 / L: under a leaning cave wall (the sea cave's corner) the rock starts 3 u before his face
        local t = o1:firstHit(px + dx * k, py + dy * k, pz + dz * k, ex, ey, ez)
        if t then M._hd = min(M._hd or 99, M.SKIN + t * (L - M.SKIN)); return "room" end
      end
    end
    if not o1 and st.def.camGuard ~= false then -- (not CG.firstHit: it forgives a line that starts inside rock - Wes in a low passage under a rock mass is exactly the case)
      local dx, dy, dz = ex - px, ey - py, ez - pz
      local L = sqrt(dx * dx + dy * dy + dz * dz)
      local n = min(60, math.ceil(L / 4))
      for k = 1, n do local t = k / n; if t * L >= 5 and CG.solidAt(st.def, px + dx * t, py + dy * t, pz + dz * t, 0) then return "room" end end
    end
  elseif f.occ and f.occ.firstHit then
    if f.occ:firstHit(px, py, pz, ex, ey, ez) then return "disc" end
  end
  for _, lm in ipairs(M.shells(f)) do
    local I = M.info(type(lm) == "table" and lm[1] or lm)
    if I then
      local ax, ay, az, gx, gy, gz = px, py, pz, ex, ey, ez
      if type(lm) == "table" then ax, ay, az = M.inv(lm[2], px, py, pz); gx, gy, gz = M.inv(lm[2], ex, ey, ez) end -- townfit6
      if M.triHit(I, ax, ay, az, gx, gy, gz) then return "shell" end
    end
  end
  -- townfit6: a deep lab's shut steel shutters (deeplab/DeepField: boxes, drawn from a stream)
  local pr = f.rec and f.rec.plusRoom
  if pr and type(pr.deep) == "table" and pr.deep.shutters then
    local SC = require("src.colosseum.plus.scene.SceneCam")
    local ok, c = pcall(SC.ctx, f)
    for _, s in ipairs(ok and c.slabs or {}) do
      local bn, bx = { min(s.x0, s.x1), s.y or 0, min(s.z0, s.z1) }, { max(s.x0, s.x1), (s.y or 0) + (s.h or 80), max(s.z0, s.z1) }
      if M.boxHit(bn, bx, 0, 0, 0, 0, 1, 1, px, py, pz, ex, ey, ez, true) then return "shutter" end
    end
  end
  for _, a in ipairs(f.npcs or {}) do
    if a.x and not a.hidden and a.m and a.m.mesh and not a.m.mesh.skin and not skips(a) and propHides(a, px, py, pz, ex, ey, ez, notIn) then
      return tostring(type(a.plus) == "table" and a.plus.id or a.id)
    end
  end
  return nil
end

-- townfit6: the roadside pieces (road/RoadPatch draws them outside f.npcs): only those near the line are looked at
function M.roadside(f, px, py, pz, ex, ey, ez)
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local st = RP and RP.state
  if not (st and st.f == f and st.decor) then return nil end
  local dx, dz = ex - px, ez - pz
  local L2 = max(1, dx * dx + dz * dz)
  for _, a in ipairs(st.decor) do
    local ax, az = a.x, a.z
    if ax and not a.hidden then
      local rx, rz = ax - px, az - pz
      local t = max(0, min(1, (rx * dx + rz * dz) / L2))
      local qx, qz = rx - dx * t, rz - dz * t
      if qx * qx + qz * qz < M.SIDE * M.SIDE and a.m and a.m.mesh and not a.m.mesh.skin and not skips(a) and propHides(a, px, py, pz, ex, ey, ez) then
        return tostring(type(a.plus) == "table" and a.plus.id or a.id or "decor")
      end
    end
  end
  return nil
end
M.SIDE = 90
M.SKIN = 2 -- u from him where the look into the room's own rock starts

-- townfit6: WHOM the hole is for. On foot Wes; on the road bike the bike (Wes himself is not drawn then: the rider model is); while one of
-- OUR scene cameras holds the view (plus/scene/SceneCam: quest scenes, the survey photo, the tours) the person or thing the shot is about.
-- -> { x, y (feet), z, mid (its middle over the feet), r (hole half height), near (u in front of it that are never cut), pts } or nil = no hole
M.BIKE = { mid = 11, r = 24, near = 26, pts = { 6, 12, 18 } }
M.SCENE_MAX = 40 -- a subject wider than this (a building, a view) is not "hidden" by a thing in front of it
local WES = { mid = 9.5 }
function M.subject(f)
  local SS = package.loaded["src.colosseum.plus.space.SpaceScene"]
  if SS and SS.f == f and (SS.owned ~= nil or SS.path ~= nil) and SS.cur and SS.cur.at then
    local SC = package.loaded["src.colosseum.plus.scene.SceneCam"]
    local last = SC and SC.last
    local s = last and last.info and last.info.subject
    if not s then return nil end
    if s.list then s = s.list[1] end -- (a frame that keeps several in view: its first one)
    local r = s.r or 10
    if r > M.SCENE_MAX then return nil end
    local mid = min(14, max(8, r))
    return { x = s.x, y = s.y - mid, z = s.z, mid = mid, r = min(44, max(17, r * 1.4)), near = max(M.NEAR, r + 3), pts = { mid - 4, mid, mid + 4 }, scene = true }
  end
  local cut = f.scripts and f.scripts.cut
  if cut and cut.cam and not (f.rec and f.rec.plusRoom) then return nil end -- (the disc's own staged shots stay as the game frames them)
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local st = RP and RP.state
  if st and st.f == f and st.mode == "ride" and st.x then
    local B = M.BIKE
    B.x, B.y, B.z = st.x, st.y or 0, st.z
    return B
  end
  if f.playerHidden then return nil end
  local p = f.player
  WES.x, WES.y, WES.z, WES.r, WES.near, WES.pts = p.x, p.y or 0, p.z, M.R, M.NEAR, M.POINTS
  return WES
end

function M.hidden(f, ex, ey, ez, s)
  local p = s or f.player
  local n, who = 0, nil
  for i, h in ipairs(s and s.pts or M.POINTS) do
    local w = M.between(f, p.x, (p.y or 0) + h, p.z, ex, ey, ez, s and s.scene) or M.roadside(f, p.x, (p.y or 0) + h, p.z, ex, ey, ez) -- townfit6
    if w then n, who = n + 1, w end
    if n >= 2 then return who end
    if i == 2 and n == 0 then return nil end
  end
  return nil
end

-- pure: the hole for a strength k (0..1): { cx, cy, 1 / rx, 1 / ry, low, z } in canvas parts (0..1, y down), or nil off the picture
function M.hole(vp, view, aspect, x, y, z, k, mid, R, near) -- townfit6: mid / R / near of another subject than Wes
  mid, R, near = mid or 9.5, R or M.R, near or M.NEAR
  local ex, ey, ez = M.eye(view)
  local function proj(px, py, pz)
    local w = vp[13] * px + vp[14] * py + vp[15] * pz + vp[16]
    if w < 1 then return nil end
    return (1 + (vp[1] * px + vp[2] * py + vp[3] * pz + vp[4]) / w) / 2, (1 - (vp[5] * px + vp[6] * py + vp[7] * pz + vp[8]) / w) / 2, ((vp[9] * px + vp[10] * py + vp[11] * pz + vp[12]) / w + 1) / 2, w
  end
  local cx, cy, _, w = proj(x, y + mid, z)
  local _, fy = proj(x, y, z)
  if not (cx and fy) then return nil end
  if cx < -0.2 or cx > 1.2 or cy < -0.2 or cy > 1.2 then return nil end
  local ry = R * sqrt(vp[5] ^ 2 + vp[6] ^ 2 + vp[7] ^ 2) / w / 2 * max(0.05, k)
  local rx = ry / aspect
  local dx, dy, dz = ex - x, ey - (y + mid), ez - z
  local L = sqrt(dx * dx + dy * dy + dz * dz)
  if L < near + 4 then return nil end
  local t = near / L
  local _, _, cz = proj(x + dx * t, y + mid + dy * t, z + dz * t)
  if not cz then return nil end
  return { cx, cy, 1 / rx, 1 / ry, (fy - cy) / ry, cz }
end

local function CMesh() return require("src.colosseum.render.CmdlMesh") end

function M.frame(f, vp, view, vw, vh)
  local CM = CMesh()
  CM.cut = nil
  if not M.ON or not (f and f.player and f.player.x and vp and view) or f.battle then return end
  local who1 = M.subject(f) -- townfit6: Wes / the bike / our scene's subject (was: Wes only, nothing while playerHidden or in our scenes in a disc room)
  if not who1 then return end
  M.stats.frames = M.stats.frames + 1
  local st = f._tc1cut
  if not st or st.rec ~= f.rec then st = { rec = f.rec, k = 0, t = -1 }; f._tc1cut = st end
  local now = love and love.timer and love.timer.getTime() or 0
  local dt = min(0.1, max(0, now - (st.last or now))); st.last = now
  if M.FORCE_NOW or now - st.t > M.EVERY or now < st.t then
    M._budget = M.FORCE_NOW and 999 or 1
    st.t = now; M.stats.checks = M.stats.checks + 1
    local e1, e2, e3 = M.eye(view)
    M._hd = nil
    local ok, who = pcall(M.hidden, f, e1, e2, e3, who1)
    if ok and who then st.near = M._hd and M._hd < who1.near and max(2, M._hd - 0.8) or nil end -- (rock closer than the usual cut depth: cut from there)
    if not ok then M.stats.err = tostring(who); who = nil end
    st.who = who; if who then M.stats.blocked = M.stats.blocked + 1 end
  end
  st.k = st.who and min(1, st.k + dt * M.IN) or max(0, st.k - dt * M.OUT)
  if M.FORCE_NOW then st.k = st.who and 1 or 0 end
  if st.k <= 0.01 then return end
  CM.cut = M.hole(vp, view, vw / vh, who1.x, who1.y, who1.z, st.k, who1.mid, who1.r, st.near or who1.near)
end

return M
