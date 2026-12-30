-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ OPEN ROAD, ROAD round 2: the REAL DESTINATION beyond each road end (user request 2026-12-16:
-- "show the ACTUAL destination world beyond the warp point - not an impostor built from pieces").
--
-- At a segment's two ends the place's OWN room (the disc room the gate hands off to, from the player's cache,
-- BY REFERENCE: CmdlMesh.load of its .cmdl with the road's TexCache) is drawn as distant scenery, placed and
-- turned so its ARRIVAL ENTRY (the world-map arrival entry the hand-off loads - `segment.a/b.entry`) stands on
-- the road at the gate, facing the way the rider rides in: the town seen ahead is the town Wes arrives in, from
-- the same spot and heading. Render only: no NPCs, scripts, props or collision of that room; lit by the road's
-- clock light set; culled beyond FAR u (and drawn only while the camera is within that range).
-- LOW / phone (GfxSettings low or draw distance <= 0.6) or a room that fails to load: the round-1 impostor of
-- library pieces stays (RoadDecor / RoadGate). Memory and build time are measured per end (M.stats).

local M = {}
M.OFF = false
M.FAR = 7000            -- u: the place is drawn while the camera is nearer than this to its arrival point
M.SINK = 0.6            -- u: the place's floor sits this much under the plaza (no z-fight with the terrain)
M.INSET = 40            -- u: the arrival entry stands this far past the gate (inside the gate's opening)
M.stats = { built = 0, failed = 0, drawn = 0, lastMs = 0, lastMiB = 0, ends = {} }

local MM -- render/ModelMesh (lazy)

-- pure: the row-major model matrix taking a place's point q (its own room units) to the world, so that its
-- entry e = { x, y, z, f (deg) } lands on world point (px, py, pz) facing heading h (radians, field
-- convention: heading = atan2(dx, dz)). Ry(t) maps local +z to (sin t, cos t); t = h - rad(e.f).
function M.matrix(e, px, py, pz, h)
  local t = h - math.rad(e.f or e[4] or 0)
  local c, s = math.cos(t), math.sin(t)
  local ex, ey, ez = e.x or e[1], e.y or e[2], e.z or e[3]
  -- world = P + R (q - E)
  local tx = px - (c * ex + s * ez)
  local tz = pz - (-s * ex + c * ez)
  local ty = py - ey
  return { c, 0, s, tx, 0, 1, 0, ty, -s, 0, c, tz, 0, 0, 0, 1 }, t
end

-- pure: apply a row-major matrix to a point
function M.apply(m, x, y, z)
  return m[1] * x + m[2] * y + m[3] * z + m[4], m[5] * x + m[6] * y + m[7] * z + m[8], m[9] * x + m[10] * y + m[11] * z + m[12]
end

-- is LOW / the phone path on (the impostor then stays)
function M.low()
  local GS = package.loaded["src.colosseum.GfxSettings"]
  local low = false
  pcall(function() local e = GS and GS.eff and GS.eff(); low = e and (e.preset == "low" or (tonumber(e.drawDistance) or 1) <= 0.6) or false end)
  return low
end

-- the arrival entry of a place's room record (the room's REL entry table, cached in the index as rec.field)
function M.entryOf(rec, k)
  local entries = rec and rec.field and rec.field.entries or {}
  if #entries == 0 then return nil end
  k = ((k or 1) - 1) % #entries + 1
  local e = entries[k]
  return { x = e[1], y = e[2] or 0, z = e[3], f = e.f or 0 }
end

-- build the vistas of a road visit: st.vista = { a = { mesh, M, ... }, b = ... } (ends that loaded)
function M.build(st, f, session)
  st.vista = {}
  if M.OFF or M.low() or not (f and f.cache and f.texCache and st.isSegment) or st.seg.sea or st.seg.seabed then return st.vista end
  local CmdlMesh = require("src.colosseum.render.CmdlMesh")
  local seg, def = st.seg, st.segDef
  for _, which in ipairs({ "a", "b" }) do
    local e = def[which]
    local t0 = love.timer.getTime()
    local tm0 = love.graphics.getStats().texturememory or 0
    local lua0 = collectgarbage("count")
    local ok, err = pcall(function()
      local ix = e and session.field:roomIndex(f, e.place)
      local rec = ix and f.rooms[ix]
      if not rec then error("place not in the cache: " .. tostring(e and e.place)) end
      local ent = M.entryOf(rec, e.entry or 1)
      if not ent then error("no entry table for " .. tostring(e.place)) end
      local mesh, why = CmdlMesh.load(f.cache, rec.file, f.texCache)
      if not mesh then error(why or "no mesh") end
      local zg = which == "a" and (st.gateZ - M.INSET) or (seg.length - st.gateZ + M.INSET)
      local px, pz = seg.roadPoint(zg)
      local py = seg.base(zg) - M.SINK
      local h = seg.roadHeading(zg, which == "a") -- riding toward this end
      local m, t = M.matrix(ent, px, py, pz, h)
      st.vista[which] = { mesh = mesh, M = m, place = e.place, entry = ent, px = px, pz = pz, yaw = t, file = rec.file }
      do local okC, nC = pcall(M.clipFloaters, st.vista[which], f, seg, which, zg); if okC and nC and nC > 0 then M.stats.clipped = (M.stats.clipped or 0) + nC end; if not okC then M.stats.clipErr = tostring(nC) end end -- road6: no town floor over the road
      do local okB, nB = pcall(M.clipBorder, st.vista[which], f, seg, which, zg); if okB and nB and nB > 0 then M.stats.borderTris = (M.stats.borderTris or 0) + nB end; if not okB then M.stats.borderErr = tostring(nB) end end -- road9: the room's border sand cut where the road's land is the ground
      pcall(M.buildLod, st.vista[which], f) -- road5: the far LOD (only the big parts past LOD_NEAR)
    end)
    local ms = (love.timer.getTime() - t0) * 1000
    local mib = ((love.graphics.getStats().texturememory or 0) - tm0) / 1048576
    local luaK = collectgarbage("count") - lua0
    M.stats.ends[(def.id or "?") .. "." .. which] = { ok = ok, err = not ok and tostring(err) or nil, ms = math.floor(ms), texMiB = math.floor(mib * 10) / 10, luaKiB = math.floor(luaK) }
    if ok then M.stats.built = M.stats.built + 1 else M.stats.failed = M.stats.failed + 1 end
    M.stats.lastMs, M.stats.lastMiB = ms, mib
  end
  return st.vista
end

-- road5 (draw calls, "cheaper destination vistas"): a whole disc town ahead was 48-77 material draws from as far as
-- 7,000 u. Past LOD_NEAR the place draws a FAR LOD: the same LÖVE mesh, its materials and wrappers (a shallow copy of
-- the CmdlMesh), but only the parts at least LOD_MIN u across (the ground, the buildings, the walls); the small ones
-- (signs, lamps, pots, crates, plants - a few pixels at that range) are left out. Part sizes come from the room's own
-- vertex data (read once at the build, FFI, sampled per part).
M.LOD_FAR, M.LOD_MIN_FAR = 4000, 1500 -- road6: the second level (R8's Realgam ahead: draw calls)
M.LOD_NEAR, M.LOD_MIN = 2400, 400 -- (road5 kit: 3000 / 150 left R8 at 261 draws, 2400 / 400 at 248; the town still reads at that range)
function M.partSizes(bytes)
  local Cmdl = require("src.colosseum.CmdlFormat")
  local m = Cmdl.parse(bytes)
  if not m or m.vertexCount == 0 then return nil end
  local ffi = require("ffi")
  local base = ffi.cast("const uint8_t*", bytes)
  local vf = ffi.cast("const float*", base + m.vertexOffset)
  local i16 = ffi.cast("const uint16_t*", base + m.indexOffset)
  local i32 = ffi.cast("const uint32_t*", base + m.indexOffset)
  local out = {}
  for _, mat in ipairs(m.materials) do
    local first, count = mat.first, mat.count
    local step = math.max(1, math.floor(count / 600))
    local x0, y0, z0, x1, y1, z1 = math.huge, math.huge, math.huge, -math.huge, -math.huge, -math.huge
    for k = first, first + count - 1, step do
      local v = m.indexSize == 2 and i16[k] or i32[k]
      if v < m.vertexCount then
        local x, y, z = vf[v * 7], vf[v * 7 + 1], vf[v * 7 + 2]
        if x < x0 then x0 = x end; if x > x1 then x1 = x end
        if y < y0 then y0 = y end; if y > y1 then y1 = y end
        if z < z0 then z0 = z end; if z > z1 then z1 = z end
      end
    end
    out[first + 1] = x1 >= x0 and math.max(x1 - x0, y1 - y0, z1 - z0) or 0
  end
  return out
end
-- road6 (user bug 2026-12-16: "sand planes over the road areas, no-clip, the player goes UNDER them"): the destination
-- town is its whole disc room - its FLOOR is a flat plane at the arrival entry's height, and the part of it lying BEHIND
-- the gate (on the road side) floated wherever the road's land falls below the town's level: a sand plane with no
-- collision over the road. Every FLAT part (height range < FLAT_H) with vertices on the road side of the gate standing
-- more than FLOAT_TOL over the land is left out of the vista (the land under it is the road's own ground). Returns the
-- number of parts left out; v.clipped lists them (tests / logs).
M.FLAT_H, M.FLOAT_TOL, M.FLOAT_SHARE = 8, 2, 0.1
M.CLIP = true
M.REACH = 1400 -- road7: u a town part may run past the gate over the road's land before it is left out
function M.clipFloaters(v, f, seg, which, zg)
  if not M.CLIP then return 0 end
  local cm = v.mesh
  if not (cm and cm.parts and f and f.cache and v.file and seg and seg.height and seg.frame) then return 0 end
  local Cmdl = require("src.colosseum.CmdlFormat")
  local stored = f.cache:read(v.file)
  local bytes = stored and Cmdl.decompress(stored)
  local m = bytes and Cmdl.parse(bytes)
  if not m or m.vertexCount == 0 then return 0 end
  local ffi = require("ffi")
  local base = ffi.cast("const uint8_t*", bytes)
  local vf = ffi.cast("const float*", base + m.vertexOffset)
  local i16 = ffi.cast("const uint16_t*", base + m.indexOffset)
  local i32 = ffi.cast("const uint32_t*", base + m.indexOffset)
  local fr, M4 = seg.frame, v.M
  local drop, out = {}, {}
  for _, mat in ipairs(m.materials) do
    local first, count = mat.first, mat.count
    local step = math.max(1, math.floor(count / 400))
    local y0, y1, n, side, float = math.huge, -math.huge, 0, 0, 0
    local reach = 0 -- road7: how far the part runs past the gate over the road's own land
    for k = first, first + count - 1, step do
      local vi = m.indexSize == 2 and i16[k] or i32[k]
      if vi < m.vertexCount then
        local x, y, z = M.apply(M4, vf[vi * 7], vf[vi * 7 + 1], vf[vi * 7 + 2])
        if y < y0 then y0 = y end
        if y > y1 then y1 = y end
        n = n + 1
        local _, lz = fr:toLocal(x, z)
        if (which == "a" and lz > zg) or (which == "b" and lz < zg) then
          side = side + 1
          local past = which == "a" and (lz - zg) or (zg - lz)
          if past > reach then reach = past end
          if y > seg.height(x, z) + M.FLOAT_TOL then float = float + 1 end
        end
      end
    end
    if n > 0 and y1 - y0 < M.FLAT_H and side > 0 and float > math.max(1, side * M.FLOAT_SHARE) then drop[first + 1] = true; out[#out + 1] = { first = first + 1, float = float, side = side }
    elseif n > 0 and reach > M.REACH and side > n * 0.25 then drop[first + 1] = true; out[#out + 1] = { first = first + 1, reach = math.floor(reach), side = side, n = n } end -- road7: a town part reaching far over the road's land (Agate's backdrop over R5's glen falls)
  end
  v.clipped = out
  if #out == 0 then return 0 end
  local keep = {}
  for _, p in ipairs(cm.parts) do if not drop[p.first] then keep[#keep + 1] = p end end
  local c2 = {}
  for k, val in pairs(cm) do c2[k] = val end
  c2.parts, c2.sorted = keep, nil
  v.mesh = setmetatable(c2, getmetatable(cm))
  return #out
end

-- road9 (user bug 2026-12-17: "on the drivable route outside PHENAC, when I get close there's still SAND from the map's
-- BORDER poking through the ground"): a disc town's room carries a BORDER - a sand floor and rock skirt ~3,500 u wide
-- around the town (Phenac's M1_out: two parts 3,400-3,700 u across, reaching 1,500 u back over the road's land) - and
-- clipFloaters keeps it (not flat: its dunes span 30 u; mostly on the town's side of the gate). Where the road's own
-- terrain rises and dips around that floor's level its triangles poke through the ground in patches (and beside the
-- town the border's flat, lined sand stood over the road's dunes). Per TRIANGLE now (the part's index range rewritten:
-- kept triangles first, the part's count cut), for the room's WIDE parts only (BORDER_SPAN across: the town's own
-- buildings / plaza are far narrower): only the triangles over the TOWN itself stay - inside the box of the room's
-- other (narrow) parts grown by BORDER_MARGIN, on the town's side of the gate; everywhere else the road's own land is the
-- ground. Returns the triangles cut.
M.BORDER = true
M.BORDER_SPAN, M.BORDER_MARGIN = 2000, 60
function M.clipBorder(v, f, seg, which, zg)
  if not M.BORDER then return 0 end
  local cm = v.mesh
  local lm = cm and cm.mesh
  if not (cm and cm.parts and lm and f and f.cache and v.file and seg and seg.height and seg.frame) then return 0 end
  local Cmdl = require("src.colosseum.CmdlFormat")
  local stored = f.cache:read(v.file)
  local bytes = stored and Cmdl.decompress(stored)
  local m = bytes and Cmdl.parse(bytes)
  if not m or m.vertexCount == 0 or m.indexCount == 0 then return 0 end
  local ffi = require("ffi")
  local base = ffi.cast("const uint8_t*", bytes)
  local vf = ffi.cast("const float*", base + m.vertexOffset)
  local isz = m.indexSize
  local src = isz == 2 and ffi.cast("const uint16_t*", base + m.indexOffset) or ffi.cast("const uint32_t*", base + m.indexOffset)
  local fr, M4 = seg.frame, v.M
  local sgn = which == "a" and -1 or 1 -- (+1: the town lies at larger road z than the gate)
  local function world(vi) return M.apply(M4, vf[vi * 7], vf[vi * 7 + 1], vf[vi * 7 + 2]) end
  -- the wide parts (sampled extent, road units)
  local byFirst = {}
  for _, p in ipairs(cm.parts) do byFirst[p.first] = p end
  local wide = {}
  for _, mat in ipairs(m.materials) do
    local p = byFirst[mat.first + 1]
    if p and mat.count >= 3 and not p.translucent then -- (water stays: a port's sea)
      local step = math.max(1, math.floor(mat.count / 400))
      local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
      for k = mat.first, mat.first + mat.count - 1, step do
        local vi = src[k]
        if vi < m.vertexCount then
          local x, _, z = world(vi)
          local lx, lz = fr:toLocal(x, z)
          if lx < x0 then x0 = lx end; if lx > x1 then x1 = lx end
          if lz < z0 then z0 = lz end; if lz > z1 then z1 = lz end
        end
      end
      if math.max(x1 - x0, z1 - z0) >= M.BORDER_SPAN then wide[#wide + 1] = { mat = mat, p = p } end
    end
  end
  if #wide == 0 and not M.ROADSIDE then return 0 end -- r2gnd1: (the road-side pass below runs without a wide part too)
  -- the town's footprint: the narrow parts' extent (road units)
  local wideSet = {}
  for _, w in ipairs(wide) do wideSet[w.mat] = true end
  local tx0, tx1, tz0, tz1 = math.huge, -math.huge, math.huge, -math.huge
  for _, mat in ipairs(m.materials) do
    if not wideSet[mat] and byFirst[mat.first + 1] and mat.count >= 3 then
      local step = math.max(1, math.floor(mat.count / 200))
      for k = mat.first, mat.first + mat.count - 1, step do
        local vi = src[k]
        if vi < m.vertexCount then
          local x, _, z = world(vi)
          local lx, lz = fr:toLocal(x, z)
          if lx < tx0 then tx0 = lx end; if lx > tx1 then tx1 = lx end
          if lz < tz0 then tz0 = lz end; if lz > tz1 then tz1 = lz end
        end
      end
    end
  end
  local mg = M.BORDER_MARGIN
  tx0, tx1, tz0, tz1 = tx0 - mg, tx1 + mg, tz0 - mg, tz1 + mg
  v.townBox = { tx0, tz0, tx1, tz1 }
  local data = love.data.newByteData(m.indexCount * isz)
  local dst = isz == 2 and ffi.cast("uint16_t*", data:getFFIPointer()) or ffi.cast("uint32_t*", data:getFFIPointer())
  ffi.copy(dst, src, m.indexCount * isz)
  local cut = 0
  for _, w in ipairs(wide) do
    local mat = w.mat
    local o = mat.first
    local keptTris = 0
    for t = mat.first, mat.first + mat.count - 3, 3 do
      local a, b, c = src[t], src[t + 1], src[t + 2]
      local keep = true
      if a < m.vertexCount and b < m.vertexCount and c < m.vertexCount then
        local ax, ay, az = world(a)
        local bx, by, bz = world(b)
        local cx, cy, cz = world(c)
        local mx, mz = (ax + bx + cx) / 3, (az + bz + cz) / 3
        local lx, lz = fr:toLocal(mx, mz)
        if (lz - zg) * sgn < 0 then keep = false -- the road's side of the gate
        elseif M.ROADSIDE and M.cornerPast(fr, zg, sgn, ax, az, bx, bz, cx, cz) then keep = false -- r2gnd1: a big border triangle centred in the town reached over the gate (R2's pale sand wedge over the road)
        elseif lx < tx0 or lx > tx1 or lz < tz0 or lz > tz1 then keep = false end -- beside / beyond the town: the road's land
      end
      if keep then
        dst[o], dst[o + 1], dst[o + 2] = a, b, c
        o = o + 3
        keptTris = keptTris + 1
      end
    end
    local total = math.floor(mat.count / 3)
    cut = cut + (total - keptTris)
    w.p.count = keptTris * 3
    w.p.border9 = { kept = keptTris, of = total }
  end
  if M.ROADSIDE then cut = cut + M.cutRoadSide(m, src, dst, world, fr, seg, byFirst, wideSet, zg, sgn, v) end -- r2gnd1
  if cut > 0 then lm:setVertexMap(data, isz == 2 and "uint16" or "uint32") end
  data:release()
  local keep = {}
  for _, p in ipairs(cm.parts) do if p.count > 0 then keep[#keep + 1] = p end end -- (a part wholly cut is not drawn)
  if #keep < #cm.parts then cm.parts, cm.sorted = keep, nil end
  v.borderCut = cut
  return cut
end

-- r2gnd1 (user bug 2026-12-28: "route 2 wash road sand ground from phenac city is showing as a flat plane floating over
-- the road when you exit"): Phenac's M1_out sand FLOOR (a part ~1,060 u across: under BORDER_SPAN, and its dunes span
-- 60 u: not FLAT_H flat) runs ~160 u past the gate onto the road, where R2 drops 50 u in its first 350 u - the arrival
-- camera (behind Wes at z ~1,060) sat under a sand plane 30-40 u over the road. Per TRIANGLE (inside clipBorder's index
-- rewrite, the same kept-first scheme) for every FLOOR-LIKE part that is not a border part (FLOOR_SHARE of its sampled
-- triangles near-horizontal: |normal.y| >= HORIZ): a triangle with a corner on the ROAD side of the gate (past it by
-- CORNER_MARGIN) standing more than ROADSIDE_TOL over the road's land there is cut (the road's own land is the ground).
-- The border parts' pass (clipBorder) also cuts a triangle with ANY corner past the gate (one 600 u border triangle
-- centred in the town reached over the gate: a pale wedge on the road). Walls, buildings (not floor-like) and anything
-- on the town's side stay. Returns the triangles cut; v.roadSide lists the parts (tests / logs).
M.ROADSIDE = true
M.ROADSIDE_TOL, M.HORIZ, M.FLOOR_SHARE, M.CORNER_MARGIN = 2, 0.7, 0.6, 4
-- pure: is a world point past the gate onto the road (by more than CORNER_MARGIN u)? sgn as in clipBorder (-1: end a)
function M.pastGate(fr, zg, sgn, x, z)
  local _, lz = fr:toLocal(x, z)
  return (lz - zg) * sgn < -M.CORNER_MARGIN
end
function M.cornerPast(fr, zg, sgn, ax, az, bx, bz, cx, cz)
  return M.pastGate(fr, zg, sgn, ax, az) or M.pastGate(fr, zg, sgn, bx, bz) or M.pastGate(fr, zg, sgn, cx, cz)
end
-- a corner past the gate standing more than ROADSIDE_TOL over the road's land
function M.cornerFloats(fr, seg, zg, sgn, x, y, z)
  return M.pastGate(fr, zg, sgn, x, z) and y > seg.height(x, z) + M.ROADSIDE_TOL
end
function M.horizontal(ax, ay, az, bx, by, bz, cx, cy, cz)
  local ux, uy, uz = bx - ax, by - ay, bz - az
  local wx, wy, wz = cx - ax, cy - ay, cz - az
  local nx, ny, nz = uy * wz - uz * wy, uz * wx - ux * wz, ux * wy - uy * wx
  local len = math.sqrt(nx * nx + ny * ny + nz * nz)
  return len > 0 and math.abs(ny) / len >= M.HORIZ
end
function M.cutRoadSide(m, src, dst, world, fr, seg, byFirst, wideSet, zg, sgn, v)
  local cut = 0
  v.roadSide = {}
  local nv = m.vertexCount
  for _, mat in ipairs(m.materials) do
    local p = byFirst[mat.first + 1]
    if p and not wideSet[mat] and mat.count >= 3 then
      local tris = math.floor(mat.count / 3)
      local step = math.max(1, math.floor(tris / 300)) * 3
      local nH, nS = 0, 0
      for t = mat.first, mat.first + mat.count - 3, step do
        local a, b, c = src[t], src[t + 1], src[t + 2]
        if a < nv and b < nv and c < nv then
          local ax, ay, az = world(a); local bx, by, bz = world(b); local cx, cy, cz = world(c)
          nS = nS + 1
          if M.horizontal(ax, ay, az, bx, by, bz, cx, cy, cz) then nH = nH + 1 end
        end
      end
      if nS > 0 and nH >= nS * M.FLOOR_SHARE then
        local o, kept = mat.first, 0
        for t = mat.first, mat.first + mat.count - 3, 3 do
          local a, b, c = src[t], src[t + 1], src[t + 2]
          local keep = true
          if a < nv and b < nv and c < nv then
            local ax, ay, az = world(a); local bx, by, bz = world(b); local cx, cy, cz = world(c)
            if M.cornerFloats(fr, seg, zg, sgn, ax, ay, az) or M.cornerFloats(fr, seg, zg, sgn, bx, by, bz) or M.cornerFloats(fr, seg, zg, sgn, cx, cy, cz) then keep = false end
          end
          if keep then
            dst[o], dst[o + 1], dst[o + 2] = a, b, c
            o = o + 3
            kept = kept + 1
          end
        end
        if kept < tris then
          p.count = kept * 3
          p.roadSide = { kept = kept, of = tris }
          cut = cut + (tris - kept)
          v.roadSide[#v.roadSide + 1] = { first = p.first, cut = tris - kept, of = tris }
        end
      end
    end
  end
  return cut
end -- r2gnd1

function M.buildLod(v, f)
  local cm = v.mesh
  if not (cm and cm.parts and f and f.cache and v.file) then return end
  local Cmdl = require("src.colosseum.CmdlFormat")
  local stored = f.cache:read(v.file)
  local bytes = stored and Cmdl.decompress(stored)
  local sizes = bytes and M.partSizes(bytes)
  if not sizes then return end
  local keep = {}
  for _, p in ipairs(cm.parts) do if (sizes[p.first] or 1e9) >= M.LOD_MIN then keep[#keep + 1] = p end end
  if #keep == #cm.parts or #keep == 0 then return end
  local lod = {}
  for k, val in pairs(cm) do lod[k] = val end
  lod.parts, lod.sorted = keep, nil
  v.lod = setmetatable(lod, getmetatable(cm))
  v.lodParts, v.allParts = #keep, #cm.parts
  -- road6: a second, coarser level past LOD_FAR (only the parts LOD_MIN_FAR u across: the ground, the big walls)
  local keep2 = {}
  for _, p in ipairs(cm.parts) do if (sizes[p.first] or 1e9) >= M.LOD_MIN_FAR then keep2[#keep2 + 1] = p end end
  if #keep2 > 0 and #keep2 < #keep then
    local lod2 = {}
    for k, val in pairs(cm) do lod2[k] = val end
    lod2.parts, lod2.sorted = keep2, nil
    v.lod2 = setmetatable(lod2, getmetatable(cm))
    v.lod2Parts = #keep2
  end
  M.stats.lodBuilt = (M.stats.lodBuilt or 0) + 1
end

-- drawn inside the road room's draw (RoadPatch's f.room.draw, "-- road2" line): vp = the camera, o = opts
-- road4 (draw calls): a destination room is a whole disc town (100-300 material draws); riding AWAY from it (the place
-- wholly behind the chase camera: its arrival point more than M.RADIUS behind the eye along the view) it is not drawn
M.RADIUS = 2600
function M.behind(f, v)
  if not (f and f.camTarget and f.camYaw) then return false end
  local c = f.camTarget
  local dist = f.camDistEff or f.camDist or 95
  local cp = math.cos(f.camPitch or 0)
  local ex, ez = c[1] + math.sin(f.camYaw) * cp * dist, c[3] + math.cos(f.camYaw) * cp * dist
  local fx, fz = -math.sin(f.camYaw), -math.cos(f.camYaw)
  local along = (v.px - ex) * fx + (v.pz - ez) * fz
  if along < -M.RADIUS then M.stats.culled = (M.stats.culled or 0) + 1; return true end
  return false
end

function M.draw(st, vp, o)
  local V = st and st.vista
  if not V then return 0 end
  MM = MM or require("src.colosseum.render.ModelMesh")
  local f = st.f
  local c = f and f.camTarget or { st.x, 0, st.z }
  local n = 0
  for _, which in ipairs({ "a", "b" }) do
    local v = V[which]
    if v and v.mesh and ((v.px - c[1]) ^ 2 + (v.pz - c[3]) ^ 2) < M.FAR * M.FAR and not M.behind(f, v) then -- road4: not when wholly behind the camera
      local oo = {}
      for k, val in pairs(o or {}) do oo[k] = val end
      if o and o.view then oo.view = MM.mul4(o.view, v.M) end
      local dm = v.mesh
      local d2v = (v.px - c[1]) ^ 2 + (v.pz - c[3]) ^ 2
      if v.lod and d2v > M.LOD_NEAR * M.LOD_NEAR then dm = v.lod; M.stats.lodDrawn = (M.stats.lodDrawn or 0) + 1 end -- road5: the far LOD
      if v.lod2 and d2v > M.LOD_FAR * M.LOD_FAR then dm = v.lod2; M.stats.lod2Drawn = (M.stats.lod2Drawn or 0) + 1 end -- road6: the coarser one
      local okD, k = pcall(dm.draw, dm, MM.mul4(vp, v.M), oo)
      if okD then n = n + (k or 0); M.stats.drawn = M.stats.drawn + 1 else v.err = tostring(k); v.mesh = nil end
    end
  end
  return n
end

function M.release(st)
  for _, v in pairs(st and st.vista or {}) do if v.mesh then pcall(v.mesh.release, v.mesh) end; v.mesh = nil; v.lod = nil end -- (road5: the LOD shares the mesh)
  if st then st.vista = nil end
end

return M
