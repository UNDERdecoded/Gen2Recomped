-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- MODEL AUDIT (models round 1). No love.* here: runs in tests and in the
-- full-disc scratch audit.
--
-- Takes ONE decoded model the way the port draws it - the .cmdl (CmdlFormat:
-- bind-space vertices, up to four palette joints per vertex, the joint
-- table) plus its clips (CanmFormat.decodeClip) and, for a .pkx, the header
-- (PkxImport.parseHead: size class + motion rows) - poses it on the CPU with
-- the runtime's own skeleton (Skeleton.lua: world x inverse bind, the IK
-- pass) and measures what a broken rig looks like:
--
--   bone    vertex -> nearest bone segment of its heaviest joint (joint ->
--           parent, joint -> children), / the model's size; p95 per pose
--   spread  a skinned vertex placed by each of its joints ALONE: how far
--           apart those places are (0 in the bind pose; a wrong inverse bind
--           or bind-space vertex pulls them apart); p95 / size
--   stretch triangle edges posed vs the bind-space mesh (the authored
--           shape): the share of edges longer than 2x or shorter than 0.5x
--   foot    the idle pose's lowest point / height (POKeMON stand on y = 0)
--   bind    rest pose vs bind space (models whose rest is another pose)
--   tex     texture decode failures, untextured materials
--   normals zero / NaN normals; weights: influence lists not summing to 1
--   flags   billboards, quaternion / user-matrix joints, non-uniform scale
--           chains (HSD's scl rule), Skin39 owners animated by a clip
--
-- RECONSTRUCTED: the thresholds and the score; the formulas are the
-- renderer's.

local Skeleton = require("src.colosseum.Skeleton")

local M = {}

M.COLUMNS = { "archive", "name", "type", "score", "verts", "tris", "joints", "pal", "clips", "skinned",
  "size", "height", "cls", "foot", "bone", "spread", "spreadRest", "stretch", "stretchMax", "bind",
  "texFail", "untex", "mats", "xlu", "zeroN", "wBad", "wOver4", "bill", "quat", "nonuni", "ownAnim",
  "worst", "error" }

local hasFfi, ffi = pcall(require, "ffi")
if hasFfi and type(ffi) ~= "table" then hasFfi = false end
local F32 = hasFfi and ffi.new("union { float f; uint8_t b[4]; }") or nil
local byte, floor, sqrt = string.byte, math.floor, math.sqrt

local function f32at(s, o)
  local a, b, c, d = byte(s, o + 1, o + 4)
  if F32 then F32.b[0], F32.b[1], F32.b[2], F32.b[3] = a, b, c, d; return F32.f end
  local sign = d >= 128 and -1 or 1
  local e = (d % 128) * 2 + floor(c / 128)
  local m = ((c % 128) * 256 + b) * 256 + a
  if e == 0 then return 0 end
  return sign * (1 + m / 0x800000) * 2 ^ (e - 127)
end
M.f32at = f32at

-- the base (bind-space) positions, skin indices / weights, normals, triangles of a parsed cmdl
function M.geometry(cmdl, bytes)
  local n = cmdl.vertexCount
  local g = { n = n, pos = {}, nrm = {}, js = {}, ws = {}, tri = {} }
  for v = 0, n - 1 do
    local o = cmdl.vertexOffset + v * 28
    g.pos[v * 3 + 1], g.pos[v * 3 + 2], g.pos[v * 3 + 3] = f32at(bytes, o), f32at(bytes, o + 4), f32at(bytes, o + 8)
    local nx, ny, nz = byte(bytes, o + 25, o + 27)
    g.nrm[v * 3 + 1], g.nrm[v * 3 + 2], g.nrm[v * 3 + 3] = (nx - 127.5) / 127.5, (ny - 127.5) / 127.5, (nz - 127.5) / 127.5
    if cmdl.skin then
      local so = cmdl.skin.offset + v * 8
      local a, b, c, d, wa, wb, wc, wd = byte(bytes, so + 1, so + 8)
      g.js[v * 4 + 1], g.js[v * 4 + 2], g.js[v * 4 + 3], g.js[v * 4 + 4] = a, b, c, d
      g.ws[v * 4 + 1], g.ws[v * 4 + 2], g.ws[v * 4 + 3], g.ws[v * 4 + 4] = wa, wb, wc, wd
    end
  end
  local io, is = cmdl.indexOffset, cmdl.indexSize
  for i = 0, cmdl.indexCount - 1 do
    local o = io + i * is
    local a, b, c, d = byte(bytes, o + 1, o + is)
    g.tri[i + 1] = is == 2 and (a + b * 256) or (a + b * 256 + c * 65536 + d * 16777216)
  end
  return g
end

-- skin every vertex with the skeleton's current palette -> flat xyz array
function M.skin(g, pal, out)
  out = out or {}
  local pos, js, ws = g.pos, g.js, g.ws
  for v = 0, g.n - 1 do
    local x, y, z = pos[v * 3 + 1], pos[v * 3 + 2], pos[v * 3 + 3]
    local px, py, pz, wt = 0, 0, 0, 0
    for k = 1, 4 do
      local w = ws[v * 4 + k]
      if w and w > 0 then
        local b = js[v * 4 + k] * 12
        local f = w / 255
        px = px + f * (pal[b + 1] * x + pal[b + 2] * y + pal[b + 3] * z + pal[b + 4])
        py = py + f * (pal[b + 5] * x + pal[b + 6] * y + pal[b + 7] * z + pal[b + 8])
        pz = pz + f * (pal[b + 9] * x + pal[b + 10] * y + pal[b + 11] * z + pal[b + 12])
        wt = wt + f
      end
    end
    if wt <= 0 then px, py, pz = x, y, z end
    out[v * 3 + 1], out[v * 3 + 2], out[v * 3 + 3] = px, py, pz
  end
  return out
end

local function bbox(p, n)
  local mn = { math.huge, math.huge, math.huge }
  local mx = { -math.huge, -math.huge, -math.huge }
  for v = 0, n - 1 do
    for a = 1, 3 do
      local c = p[v * 3 + a]
      if c == c then
        if c < mn[a] then mn[a] = c end
        if c > mx[a] then mx[a] = c end
      end
    end
  end
  return mn, mx
end
M.bbox = bbox

local function pct(list, q)
  if #list == 0 then return 0 end
  table.sort(list)
  return list[math.max(1, math.min(#list, floor(#list * q + 0.5)))]
end
M.pct = pct

-- distance from a point to segment ab
local function segDist(px, py, pz, ax, ay, az, bx, by, bz)
  local dx, dy, dz = bx - ax, by - ay, bz - az
  local l2 = dx * dx + dy * dy + dz * dz
  local t = 0
  if l2 > 1e-12 then t = ((px - ax) * dx + (py - ay) * dy + (pz - az) * dz) / l2; if t < 0 then t = 0 elseif t > 1 then t = 1 end end
  local qx, qy, qz = ax + t * dx - px, ay + t * dy - py, az + t * dz - pz
  return sqrt(qx * qx + qy * qy + qz * qz)
end
M.segDist = segDist

-- per pose metrics; P = skinned positions, size = model scale
local function poseMetrics(g, sk, P, size, children, sampleStep, ref)
  local world, palette = sk.world, sk.palette
  local bone, spread = {}, {}
  local pal = sk.pal
  local worstJ, worstD = nil, -1
  for v = 0, g.n - 1, sampleStep do
    local px, py, pz = P[v * 3 + 1], P[v * 3 + 2], P[v * 3 + 3]
    -- heaviest joint
    local bk, bw = 1, -1
    for k = 1, 4 do local w = g.ws[v * 4 + k] or 0; if w > bw then bk, bw = k, w end end
    local J = palette[(g.js[v * 4 + bk] or 0) + 1]
    local w = J and world[J]
    if w then
      local ax, ay, az = w[4], w[8], w[12]
      local d = sqrt((px - ax) ^ 2 + (py - ay) ^ 2 + (pz - az) ^ 2)
      local par = sk.joints[J].parent
      if par and par > 0 and world[par] then
        local q = world[par]
        local e = segDist(px, py, pz, ax, ay, az, q[4], q[8], q[12]); if e < d then d = e end
      end
      for _, c in ipairs(children[J] or {}) do
        local q = world[c]
        local e = segDist(px, py, pz, ax, ay, az, q[4], q[8], q[12]); if e < d then d = e end
      end
      d = d / size
      bone[#bone + 1] = d
      if d > worstD then worstD, worstJ = d, J end
    end
    -- spread between the influences' own placements
    local x, y, z = g.pos[v * 3 + 1], g.pos[v * 3 + 2], g.pos[v * 3 + 3]
    local pts = {}
    for k = 1, 4 do
      if (g.ws[v * 4 + k] or 0) > 8 then
        local b = g.js[v * 4 + k] * 12
        pts[#pts + 1] = { pal[b + 1] * x + pal[b + 2] * y + pal[b + 3] * z + pal[b + 4],
          pal[b + 5] * x + pal[b + 6] * y + pal[b + 7] * z + pal[b + 8],
          pal[b + 9] * x + pal[b + 10] * y + pal[b + 11] * z + pal[b + 12] }
      end
    end
    if #pts >= 2 then
      local s = 0
      for a = 1, #pts - 1 do for b = a + 1, #pts do
        local q = sqrt((pts[a][1] - pts[b][1]) ^ 2 + (pts[a][2] - pts[b][2]) ^ 2 + (pts[a][3] - pts[b][3]) ^ 2)
        if q > s then s = q end
      end end
      spread[#spread + 1] = s / size
    end
  end
  -- edges vs the bind-space mesh
  -- (the ratio is taken relative to the pose's median ratio: a bind space at another scale
  -- than the pose is not a fault, a part stretched against the rest is)
  local stretched, edges, smax = 0, 0, 1
  local tri, B = g.tri, ref or g.pos -- the reference shape: the idle pose when there is one (a bind
  -- space carrying Skin39's envelope model matrix is not the authored shape)
  local ratios = {}
  local js, ws = g.js, g.ws
  local function sig(v) return js[v * 4 + 1] * 16777216 + ws[v * 4 + 1] * 65536 + js[v * 4 + 2] * 256 + ws[v * 4 + 2] end
  for t = 1, #tri - 2, 3 * sampleStep do
    -- only triangles across joints: a part on ONE joint may scale freely (the
    -- POKeMON hide their spare eyes / mouths by scaling a joint to 0)
    local mixed = sig(tri[t]) ~= sig(tri[t + 1]) or sig(tri[t]) ~= sig(tri[t + 2])
    for e = 0, mixed and 2 or -1 do
      local a, b = tri[t + e], tri[t + (e + 1) % 3]
      local lb = sqrt((B[a * 3 + 1] - B[b * 3 + 1]) ^ 2 + (B[a * 3 + 2] - B[b * 3 + 2]) ^ 2 + (B[a * 3 + 3] - B[b * 3 + 3]) ^ 2)
      if lb > 1e-5 then
        local lp = sqrt((P[a * 3 + 1] - P[b * 3 + 1]) ^ 2 + (P[a * 3 + 2] - P[b * 3 + 2]) ^ 2 + (P[a * 3 + 3] - P[b * 3 + 3]) ^ 2)
        ratios[#ratios + 1] = lp / lb
      end
    end
  end
  local sorted = {}
  for i, r in ipairs(ratios) do sorted[i] = r end
  local med = math.max(pct(sorted, 0.5), 1e-6)
  for _, r in ipairs(ratios) do
    r = r / med -- lengthened only (a shrink to nothing is a hidden part)
    edges = edges + 1
    if r > 2 then stretched = stretched + 1 end
    if r > smax then smax = r end
  end
  local nSpread = #spread
  return { bone = pct(bone, 0.95), boneMean = (function() local s = 0 for _, d in ipairs(bone) do s = s + d end return #bone > 0 and s / #bone or 0 end)(),
    spread = nSpread > 0 and pct(spread, 0.95) or 0, stretch = edges > 0 and stretched / edges or 0, stretchMax = smax,
    worstJ = worstJ }
end

-- which poses: a .pkx's motion rows (idle 0, attack 2, damage 8, faint 10), else the first clips
function M.poses(L)
  local out = {}
  local clips = L.clips or {}
  local function add(label, ci, t)
    if ci and clips[ci] then out[#out + 1] = { label = label, clip = clips[ci], frame = (clips[ci].frames - 0.01) * t } end
  end
  local mot = L.head and L.head.mot
  if mot and next(mot) then
    local function mc(k) local m = mot[k]; return m and m.a[1] + 1 end
    add("idle", mc(0), 0.5); add("attack", mc(2), 0.5); add("damage", mc(8), 0.4); add("faint", mc(10), 0.7)
  else
    for ci = 1, math.min(3, #clips) do add("clip" .. ci, ci, 0.5) end
  end
  return out
end

-- HSD's scl chain (0x801A3600): a joint without CLASSICAL_SCALE (0x8) gets
-- scl = its scale x the parent's scl; the matrix maker (0x801A8884) then
-- compensates the parent's scl: local = T * Sp^-1 * R * Sp * S. Counts the
-- joints where that differs from the classical T * R * S (non-uniform scl).
function M.nonUniform(joints, chanOf)
  local scl, count = {}, 0
  for i, j in ipairs(joints) do
    local s = chanOf and chanOf(i) or j.s
    local p = j.parent
    local ps = p and p > 0 and scl[p] or nil
    if floor((j.flags or 0) / 8) % 2 == 1 then scl[i] = ps
    else scl[i] = ps and { s[1] * ps[1], s[2] * ps[2], s[3] * ps[3] } or { s[1], s[2], s[3] } end
    if ps and floor((j.flags or 0) / 8) % 2 == 0 then
      local a, b, c = math.abs(ps[1]), math.abs(ps[2]), math.abs(ps[3])
      local hi, lo = math.max(a, b, c), math.min(a, b, c)
      if hi > 1e-6 and (hi - lo) / hi > 0.01 then
        -- only matters when the joint turns (rotation) or carries non-zero translation
        local r = j.r
        if math.abs(r[1]) + math.abs(r[2]) + math.abs(r[3]) > 1e-4 then count = count + 1 end
      end
    end
  end
  return count
end

-- Skin39 bakes the envelope model matrix from the REST pose of the path
-- x .. owner (x = the nearest SKELETON / SKELETON_ROOT at or above the
-- owner). Counts the envelope owners whose path joints a clip animates
-- (the bake is then only right at rest). dat: HalDat; skel: HsdScene skel
-- (index: JObj -> joint number); clips: decoded clips.
function M.ownerAnimated(dat, skel, clips)
  if not (dat and skel and clips and #clips > 0) then return 0, {} end
  local Scene = require("src.colosseum.HsdScene")
  local parent, owners = {}, {}
  local function walk(j, p, depth)
    local guard = 0
    while j and guard < 4096 and depth < 200 do
      guard = guard + 1
      if parent[j] ~= nil then return end
      parent[j] = p or false
      local f = dat:u32(j + 4)
      local d = (floor(f / 0x4000) % 2 == 0 and floor(f / 0x20) % 2 == 0) and dat:ptr(j + 0x10) or nil
      local dg = 0
      while d and dg < 256 do
        dg = dg + 1
        local pobj, pg = dat:ptr(d + 0x0C), 0
        while pobj and pg < 1024 do
          pg = pg + 1
          local pf = dat:u16(pobj + 0x0C) % 0x4000
          if pf >= 0x2000 and pf < 0x3000 then owners[j] = true end
          pobj = dat:ptr(pobj + 4)
        end
        d = dat:ptr(d + 4)
      end
      local c = dat:ptr(j + 8)
      if c and floor(f / 0x1000) % 2 == 0 then walk(c, j, depth + 1) end
      j = dat:ptr(j + 0x0C)
    end
  end
  for _, r in ipairs(Scene.modelRoots(dat)) do walk(r, nil, 0) end
  local animated = {}
  for _, c in ipairs(clips) do
    for ji, tracks in pairs(c.tracks or {}) do
      for _, tr in pairs(tracks) do
        local k = tr.keys
        if k and #k > 1 then animated[ji] = true end
      end
    end
  end
  local n, list = 0, {}
  for o in pairs(owners) do
    if floor(dat:u32(o + 4) / 2) % 2 == 0 then
      local x, path, guard = o, {}, 0
      while x and guard < 256 do
        guard = guard + 1
        path[#path + 1] = x
        local f = dat:u32(x + 4)
        if f % 4 ~= 0 then break end
        x = parent[x] or nil
      end
      if x and x ~= o then
        for _, q in ipairs(path) do
          local ix = skel.index[q]
          if ix and animated[ix] then n = n + 1; list[#list + 1] = ix; break end
        end
      end
    end
  end
  return n, list
end

function M.run(L, opts)
  opts = opts or {}
  local cmdl, bytes = L.cmdl, L.bytes
  local row = { verts = cmdl.vertexCount, tris = cmdl.indexCount / 3, mats = #cmdl.materials, clips = L.clips and #L.clips or 0 }
  local g = M.geometry(cmdl, bytes)
  -- materials / textures / normals
  local untex, xlu = 0, 0
  for _, m in ipairs(cmdl.materials) do
    if not m.texture then untex = untex + 1 end
    if m.translucent then xlu = xlu + 1 end
  end
  row.untex, row.xlu = untex, xlu
  row.texFail = L.res and L.res.stats and (L.res.stats.textureFailures or 0) or 0
  local zn = 0
  for v = 0, g.n - 1 do
    local x, y, z = g.nrm[v * 3 + 1], g.nrm[v * 3 + 2], g.nrm[v * 3 + 3]
    local l = x * x + y * y + z * z
    if not (l == l) or l < 0.25 then zn = zn + 1 end
  end
  row.zeroN = zn
  -- envelope weights (the decoder's influence lists, before the 4-joint cut)
  local wBad, wOver = 0, 0
  if L.res then
    local seen = {}
    for _, m in ipairs(L.res.meshes) do
      for _, inf in ipairs(m.skin or {}) do
        if inf and not seen[inf] then
          seen[inf] = true
          local s, k = 0, 0
          for q = 2, #inf, 2 do s = s + (inf[q] or 0); k = k + 1 end
          if math.abs(s - 1) > 0.01 then wBad = wBad + 1 end
          if k > 4 then wOver = wOver + 1 end
        end
      end
    end
  end
  row.wBad, row.wOver4 = wBad, wOver
  row.cls = L.head and L.head.size or ""
  if not cmdl.skin then
    local mn, mx = bbox(g.pos, g.n)
    local size = sqrt((mx[1] - mn[1]) ^ 2 + (mx[2] - mn[2]) ^ 2 + (mx[3] - mn[3]) ^ 2)
    row.skinned, row.size, row.height = 0, size, mx[2] - mn[2]
    row.joints, row.pal = 0, 0
    row.score = (row.texFail > 0 and 0.5 or 0) + (zn > 0 and 0.2 or 0)
    return row
  end
  row.skinned = 1
  local joints = cmdl.skin.joints
  row.joints, row.pal = #joints, #cmdl.skin.palette
  -- flags
  local bill, quat = 0, 0
  for _, j in ipairs(joints) do
    local f = j.flags or 0
    if floor(f / 0x200) % 8 ~= 0 or floor(f / 0x2000) % 2 == 1 then bill = bill + 1 end
    if floor(f / 0x20000) % 2 == 1 or floor(f / 0x800000) % 2 == 1 then quat = quat + 1 end
  end
  row.bill, row.quat = bill, quat
  row.nonuni = M.nonUniform(joints)
  row.ownAnim = L.ownerAnimated or 0
  local children = {}
  for i, j in ipairs(joints) do
    if j.parent and j.parent > 0 then children[j.parent] = children[j.parent] or {}; table.insert(children[j.parent], i) end
  end
  local sk = Skeleton.new(joints, cmdl.skin.palette)
  if L.constraints and #L.constraints > 0 then -- RObj position constraints (field/Rider35's pass)
    require("src.colosseum.field.Rider35").patchSkeleton()
    sk.cnst35 = L.constraints
  end
  if L.ikChains then require("src.colosseum.models.HsdIK").attachChains(sk, L.ikChains) end -- round 3: the game's IK solve (models/HsdIK)
  local step = g.n > 6000 and 3 or 1
  -- rest
  sk:pose(nil, 0)
  local R = M.skin(g, sk.pal)
  local mn, mx = bbox(R, g.n)
  local poses = M.poses(L)
  local P1
  if poses[1] then sk:pose(poses[1].clip, poses[1].frame); P1 = M.skin(g, sk.pal); mn, mx = bbox(P1, g.n) end
  local size = sqrt((mx[1] - mn[1]) ^ 2 + (mx[2] - mn[2]) ^ 2 + (mx[3] - mn[3]) ^ 2)
  if size < 1e-6 then size = 1 end
  row.size, row.height = size, mx[2] - mn[2]
  row.foot = (mn[2]) / math.max(row.height, 1e-6)
  -- rest vs bind
  local bd = {}
  for v = 0, g.n - 1, step do
    bd[#bd + 1] = sqrt((R[v * 3 + 1] - g.pos[v * 3 + 1]) ^ 2 + (R[v * 3 + 2] - g.pos[v * 3 + 2]) ^ 2 + (R[v * 3 + 3] - g.pos[v * 3 + 3]) ^ 2) / size
  end
  row.bind = pct(bd, 0.95)
  sk:pose(nil, 0)
  local rm = poseMetrics(g, sk, R, size, children, step, P1)
  row.spreadRest = rm.spread
  local bone, spread, stretch, smax, worst = rm.bone, rm.spread, 0, 1, "rest"
  for _, p in ipairs(poses) do
    sk:pose(p.clip, p.frame)
    local P = M.skin(g, sk.pal)
    local m = poseMetrics(g, sk, P, size, children, step, P1)
    if m.bone > bone then bone = m.bone; worst = p.label .. ":j" .. tostring(m.worstJ) end
    if m.spread > spread then spread = m.spread end
    if m.stretch > stretch then stretch = m.stretch end
    if m.stretchMax > smax then smax = m.stretchMax end
  end
  row.bone, row.spread, row.stretch, row.stretchMax, row.worst = bone, spread, stretch, smax, worst
  -- the score: rig faults dominate; texture / normal faults add a little
  local s = 0
  s = s + math.max(0, bone - 0.08) * 10
  s = s + math.max(0, spread - 0.05) * 6
  s = s + stretch * 40
  s = s + math.max(0, row.spreadRest - 0.01) * 10
  if opts.kind == 0x1E and row.foot and poses[1] and poses[1].label == "idle" then s = s + math.max(0, math.abs(row.foot) - 0.1) * 2 end
  if row.texFail > 0 then s = s + 0.5 end
  if zn > 0 then s = s + 0.2 end
  if wBad > 0 then s = s + 0.3 end
  if row.ownAnim > 0 then s = s + 0.5 end
  row.score = s
  return row
end

function M.line(row)
  local t = {}
  for i, c in ipairs(M.COLUMNS) do
    local v = row[c]
    if type(v) == "number" then
      if v ~= floor(v) then v = ("%.4f"):format(v) else v = tostring(v) end
    elseif v == nil then v = "" else v = tostring(v):gsub("[\t\n]", " ") end
    t[i] = v
  end
  return table.concat(t, "\t")
end

return M
