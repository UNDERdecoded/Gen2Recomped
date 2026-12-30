-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- WHAT LIES BEHIND A HILL IS NOT DRAWN (GFX-ANDROID60-5, tag "-- droid605"; user: "Implement occlusion culling as well if possible").
--
-- MEASURED first (kit droid605, u3: every model of the finished picture asked for one visible pixel): on the roads a third of the
-- models (R4, R1, R8: 14 - 32 models, 41 - 127 draw calls) stood wholly behind the land; Phenac, Agate, a cave, a lab and a battle had
-- none, Pyrite, the grove and the league lobby a few. So this is for ROADS only, and the land itself is the only thing that hides.
--
-- HOW. The land is a height field. Round the eye 128 directions are kept; for each the steepest slope that the land is CERTAIN to cover
-- out to every distance (the smallest height of every 128 u square the direction can touch, 6 u + the eye's own allowance taken off).
-- A box is left out when, in every direction it spans, land nearer than its nearest side covers more than the slope to its top.
--   * no GPU question, nothing late: the answer is this frame's. Every rounding errs towards "seen";
--   * a direction is worked out when a box asks for it and holds while the eye stays within 10 u, an answer "hidden" for 8 u more
--     (both allowances are in the numbers), an answer "seen" for 6 frames;
--   * land counts only where its mesh is up (a chunk still streaming hides nothing);
--   * asked: land chunks, the baked groups (road/RoadMerge), single still pieces and trees. Never people, POKeMON, the bike, flames,
--     anything skinned; never the shadow pass (a hidden thing may cast a shadow that shows);
--   * off while CutAway1's hole is open (it looks through the land), when the eye is not above the land, and for any other view matrix
--     than the frame's own.
--
-- SHIPS OFF (M.ON = false = everything in the picture's sides is drawn as before). MEASURED (kit droid605, c3: R4 dry + rain, R1, R8, phone
-- stand-in, old / new in turns): the roads' land is low and rolling and the eye only ~ 37 u over it, so what can be PROVED hidden is 0 - 5 of
-- 207 - 381 draw calls and 0 - 0.1 ms of a frame - the third that is really hidden (0.7 - 2 ms) hides behind rises of a few units. And one of 36
-- pictures (R4, looking back) was not the same (max 19 / 255 on 2,064 pixels), cause not found. Do not switch on before that is.

local M = { ON = false }
M.stats = { asked = 0, hidden = 0, bins = 0, frames = 0, chunks = 0, ms = 0 }
local floor, abs, sqrt, min, max, atan2, asin, pi, huge = math.floor, math.abs, math.sqrt, math.min, math.max, math.atan2, math.asin, math.pi, math.huge

local bit = require("bit")
M.BINS = 128
M.MOVE = 10       -- u the eye may move before a direction is worked out again
M.RISE = 2.5      -- ... and u it may rise or sink
M.HOLD = 8        -- "hidden" stands while the eye stays within this ( + RISE); "seen" is asked again after M.AGAIN frames
M.AGAIN = 6
M.SINK = 3        -- u taken off the land's heights
M.COVER = 34      -- u the ground cover stands over a chunk's land
M.BUDGET = 0.0004 -- s a frame for squaring new land up
local NEAR, FAR = 18, 16 -- 64 u steps from 64 to 1,216, then 128 u steps to 3,264
M.NEAR, M.FAR = NEAR, FAR
local C = 2048 -- (Terrain.CHUNK)
local HOLE = -1e9

local function id(cx, cz) return (cx + 512) * 1024 + cz + 512 end

-- ---- the land's smallest heights -------------------------------------------------------------------------------------
-- pure: a chunk's 16 x 16 squares of 128 u: the smallest of each square's 5 x 5 points (its rim too: every level of detail's
-- triangles hang between points of one square)
function M.squares(h, out, from, to)
  out = out or {}
  for b = from or 0, to or 255 do
    local j0, i0 = floor(b / 16) * 4, b % 16 * 4
    local lo = huge
    for j = j0, j0 + 4 do
      local o = j * 65 + 1 + i0
      for k = o, o + 4 do local v = h[k]; if v < lo then lo = v end end
    end
    out[b + 1] = lo
  end
  return out
end
local function sq(set, c, i, j) -- square i, j of chunk c, or its neighbour's
  local cx, cz = c.cx, c.cz
  if i < 0 then i, cx = i + 16, cx - 1 elseif i > 15 then i, cx = i - 16, cx + 1 end
  if j < 0 then j, cz = j + 16, cz - 1 elseif j > 15 then j, cz = j - 16, cz + 1 end
  local n = (cx == c.cx and cz == c.cz) and c or set[id(cx, cz)]
  return n and n.up and n.r and n.r[j * 16 + i + 1] or HOLE
end
-- pure: E = per 64 u cell, the smallest height within 64 u of it; F = per 128 u square, within 128 u of it
function M.widen(set, c, row)
  local E, F = c.E, c.F
  for i = 0, 31 do
    local i0, i1, j0, j1 = floor((i - 1) / 2), floor((i + 1) / 2), floor((row - 1) / 2), floor((row + 1) / 2)
    local v = min(sq(set, c, i0, j0), sq(set, c, i1, j0), sq(set, c, i0, j1), sq(set, c, i1, j1))
    E[row * 32 + i + 1] = v
  end
  if row < 16 then
    for i = 0, 15 do
      local v = huge
      for dj = -1, 1 do for di = -1, 1 do local q = sq(set, c, i + di, row + dj); if q < v then v = q end end end
      F[row * 16 + i + 1] = v
    end
  end
end

-- the chunks of a stream kept up: which are drawn, squares for new ones, a few rows a frame
local function land(S, stream, now)
  local set = S.set
  local todo = false
  for k, m in pairs(stream.meshes) do
    local c = S.byKey[k]
    local g = stream.grids[k]
    if g and g.h and not c then
      local cx, cz = k:match("^(-?%d+),(-?%d+)$"); cx, cz = tonumber(cx), tonumber(cz)
      c = { cx = cx, cz = cz, key = k, at = 0, E = {}, F = {} }
      for i = 1, 1024 do c.E[i] = HOLE end; for i = 1, 256 do c.F[i] = HOLE end
      S.byKey[k] = c; set[id(cx, cz)] = c
      M.stats.chunks = M.stats.chunks + 1
    end
    if c then
      if not c.up then c.up = true; S.change = true end
      c.mesh, c.g = m, g or c.g
      if not c.r or c.row then todo = true end
    end
  end
  for k, c in pairs(S.byKey) do
    if c.up and not stream.meshes[k] then c.up = false; S.change = true end -- (released: hides nothing)
  end
  if S.change then -- a chunk came or went: its neighbours' rims are measured again (until then they keep the old, a gone one is taken out below)
    S.change = false
    for _, c in pairs(S.byKey) do
      local s = 0
      for dz = -1, 1 do for dx = -1, 1 do local n = set[id(c.cx + dx, c.cz + dz)]; s = s * 2 + ((n and n.up and n.r) and 1 or 0) end end
      if c.sig ~= s then
        if c.sig and c.r and bit.band(c.sig, bit.bnot(s)) ~= 0 then -- lost a neighbour: nothing it lent may stand
          c.row = 0; for i = 1, 1024 do c.E[i] = HOLE end; for i = 1, 256 do c.F[i] = HOLE end
        end
        c.sig = s; if c.r then c.row = 0 end; todo = true
      end
    end
    S.epoch = S.epoch + 1
  end
  if not todo then return end
  local t0 = now()
  for _, c in pairs(S.byKey) do
    if c.up and not c.r then
      c.raw = c.raw or {}
      while c.at < 256 do
        M.squares(c.g.h, c.raw, c.at, c.at + 15); c.at = c.at + 16
        if now() - t0 > M.BUDGET then break end
      end
      if c.at >= 256 then c.r = c.raw; S.change = true end
      if now() - t0 > M.BUDGET then return end
    end
  end
  if S.change then return end
  for _, c in pairs(S.byKey) do
    if c.up and c.r and c.row then
      while c.row < 32 do
        M.widen(set, c, c.row); c.row = c.row + 1
        if now() - t0 > M.BUDGET then break end
      end
      if c.row >= 32 then c.row = nil; S.epoch = S.epoch + 1 end
      if now() - t0 > M.BUDGET then return end
    end
  end
end

-- ---- one direction ---------------------------------------------------------------------------------------------------
-- b.s[k] = the steepest slope covered by the land up to ring k (rising); the ring ends at M.ringEnd(k)
local END = {}
for k = 1, NEAR do END[k] = 64 + k * 64 end
for k = 1, FAR do END[NEAR + k] = 1216 + k * 128 end
M.END = END
local SIN, COS = {}, {}
for i = 1, M.BINS do local a = (i - 0.5) / M.BINS * 2 * pi; SIN[i], COS[i] = math.sin(a), math.cos(a) end
local function ray(S, i, ex, ey, ez)
  local b = S.bins[i]
  if not b then b = { s = {} }; S.bins[i] = b end
  b.x, b.y, b.z, b.epoch = ex, ey, ez, S.epoch
  local s, sn, cs, set = b.s, SIN[i], COS[i], S.set
  local top = -huge
  local base = ey + 2 * M.RISE + M.SINK -- (once for the direction's own age, once for the kept answers')
  local lastId, c
  for k = 1, NEAR + FAR do
    local r1 = END[k]
    local r0 = k <= NEAR and r1 - 64 or r1 - 128
    local r = (r0 + r1) * 0.5
    local x, z = ex + sn * r, ez + cs * r
    local cx, cz = floor(x / C), floor(z / C)
    local q = (cx + 512) * 1024 + cz + 512
    if q ~= lastId then lastId = q; c = set[q]; if c and not c.up then c = nil end end
    if c then
      local h
      if k <= NEAR then h = c.E[floor((z - cz * C) / 64) * 32 + floor((x - cx * C) / 64) + 1]
      else h = c.F[floor((z - cz * C) / 128) * 16 + floor((x - cx * C) / 128) + 1] end
      h = h - base
      local v = h >= 0 and h / r1 or h / r0
      if v > top then top = v end
    end
    s[k] = top
  end
  M.stats.bins = M.stats.bins + 1
  return b
end

-- ---- the question ----------------------------------------------------------------------------------------------------
-- is the box x0 .. z1 (its top at y1) wholly behind the land for the frame's eye - and for every eye within HOLD of it (RISE up / down)?
-- (the box is taken HOLD wider all round, the land 2 x RISE + SINK lower; the land's allowance: MOVE + HOLD <= what M.widen leaves, 18 - 20 u)
function M.hidden(S, x0, z0, x1, z1, y1)
  local ex, ey, ez = S.ex, S.ey, S.ez
  x0, z0, x1, z1 = x0 - M.HOLD, z0 - M.HOLD, x1 + M.HOLD, z1 + M.HOLD
  local dx, dz = max(x0 - ex, 0, ex - x1), max(z0 - ez, 0, ez - z1)
  local d0 = sqrt(dx * dx + dz * dz)
  if d0 < 192 then return false end
  M.stats.asked = M.stats.asked + 1
  local cx, cz = (x0 + x1) * 0.5 - ex, (z0 + z1) * 0.5 - ez
  local r = sqrt((x1 - x0) ^ 2 + (z1 - z0) ^ 2) * 0.5
  local dc = sqrt(cx * cx + cz * cz)
  local rise = y1 - ey
  local need = rise > 0 and rise / d0 or rise / (dc + r)
  -- the last ring wholly nearer than the box
  local k
  if d0 >= 1216 then k = min(NEAR + FAR, NEAR + floor((d0 - 1216) / 128)) else k = floor((d0 - 64) / 64) end
  if k < 1 then return false end
  -- the directions it spans: its four corners
  local mid = atan2(cx, cz)
  local a0, a1 = huge, -huge
  for i = 1, 4 do
    local a = atan2((i <= 2 and x0 or x1) - ex, (i % 2 == 0 and z0 or z1) - ez) - mid
    if a > pi then a = a - 2 * pi elseif a < -pi then a = a + 2 * pi end
    if a < a0 then a0 = a end; if a > a1 then a1 = a end
  end
  local n = M.BINS
  local b0, b1 = floor((mid + a0) / (2 * pi) * n - 0.02), floor((mid + a1) / (2 * pi) * n + 0.02)
  if b1 - b0 > n / 3 then return false end
  local bins, ep = S.bins, S.epoch
  for q = b0, b1 do
    local i = q % n + 1
    local b = bins[i]
    if not b or b.epoch ~= ep or abs(b.x - ex) + abs(b.z - ez) > M.MOVE * (0.6 + 0.4 * (i * 7 % 16) / 16) or abs(b.y - ey) > M.RISE then b = ray(S, i, ex, ey, ez) end
    if b.s[k] < need then return false end
  end
  M.stats.hidden = M.stats.hidden + 1
  return true
end

-- ---- the frame -------------------------------------------------------------------------------------------------------
M.cur = nil
-- RoadPatch.draw3d, once the frame's camera is known
function M.begin(st, f, view)
  M.cur = nil
  if not (M.ON and st and st.isSegment and st.stream and view) then return end
  local CM = package.loaded["src.colosseum.render.CmdlMesh"]
  if CM and CM.cut then return end
  local t0 = love.timer.getTime()
  local S = st.occ605
  if not S or S.stream ~= st.stream then S = { stream = st.stream, byKey = {}, set = {}, bins = {}, epoch = 0, frame = 0, ans = setmetatable({}, { __mode = "k" }), at = setmetatable({}, { __mode = "k" }) }; st.occ605 = S end
  S.frame = S.frame + 1
  land(S, st.stream, love.timer.getTime)
  local tx, ty, tz = view[4], view[8], view[12]
  S.ex, S.ey, S.ez = -(view[1] * tx + view[5] * ty + view[9] * tz), -(view[2] * tx + view[6] * ty + view[10] * tz), -(view[3] * tx + view[7] * ty + view[11] * tz)
  local okG, g = pcall(st.coll.sample, st.coll, S.ex, S.ez)
  M.stats.ms = (love.timer.getTime() - t0) * 1000
  if not okG or type(g) ~= "number" or S.ey < g + 2 then return end
  S.view = view
  M.stats.frames = M.stats.frames + 1
  M.cur = S
end
function M.finish() M.cur = nil end

-- answers kept (o = the chunk's record / the group's box / the piece): nil = ask
local function kept(S, o)
  local a = S.ans[o]
  if not a or a.epoch ~= S.epoch then return nil end
  if a.hid then
    if abs(a.x - S.ex) + abs(a.z - S.ez) <= M.HOLD and abs(a.y - S.ey) <= M.RISE then M.stats.held = (M.stats.held or 0) + 1; return true end
    return nil
  end
  if S.frame < a.till then return false end
  return nil
end
local function keep(S, o, hid)
  local a = S.ans[o]
  if not a then a = {}; S.ans[o] = a; S.nth = (S.nth or 0) + 1 end
  a.hid, a.epoch, a.x, a.y, a.z = hid, S.epoch, S.ex, S.ey, S.ez
  a.till = S.frame + M.AGAIN
  return hid
end
-- a land chunk (road/RoadStream): its own top; the ground cover stands up to 40 u over it
function M.chunk(view, k, cx, cz)
  local S = M.cur
  if not S or S.view ~= view then return false end
  local c = S.byKey[k]
  local h = c and c.r and c.g and c.g.h
  if not h then return false end
  local had = kept(S, c); if had ~= nil then return had end
  if not c.top then -- the tops of its 4 x 4 fields of 512 u
    c.top, c.last = {}, 0
    for q = 0, 15 do
      local t, j0, i0 = -huge, floor(q / 4) * 16, q % 4 * 16
      for j = j0, j0 + 16 do local o = j * 65 + 1; for i = o + i0, o + i0 + 16 do local v = h[i]; if v > t then t = v end end end
      c.top[q + 1] = t + M.COVER
    end
  end
  for n = 0, 15 do -- (the field seen last time first: a chunk in sight costs one question)
    local q = (c.last + n) % 16
    local x, z = cx * C + q % 4 * 512, cz * C + floor(q / 4) * 512
    if not M.hidden(S, x - 12, z - 12, x + 524, z + 524, c.top[q + 1]) then c.last = q; return keep(S, c, false) end
  end
  return keep(S, c, true)
end
-- a baked group's box
function M.box(view, b)
  local S = M.cur
  if not S or S.view ~= view then return false end
  local had = kept(S, b); if had ~= nil then return had end
  return keep(S, b, M.hidden(S, b[1] - 4, b[3] - 4, b[4] + 4, b[6] + 4, b[5] + 4))
end
-- a single piece of the road's dressing
function M.piece(view, a)
  local S = M.cur
  if not S or S.view ~= view then return false end
  local r, y
  local t = a.cpTree
  if t then r, y = t.h * 0.9 + 8, (a.y or 0) + t.h * 1.4 + 8
  else
    if a.occ605 == nil then
      a.occ605 = false
      local mesh = a.m and a.m.mesh
      local i = mesh and not mesh.skin and mesh.info
      local FF = package.loaded["src.colosseum.plus.fx.FlameFx"]
      if i and i.bmin and i.bmax and rawget(a, "draw") == nil and rawget(a, "world") == nil and not a.fade and not a.campPhase and not (FF and FF.kindOf and FF.kindOf(a)) then
        local lo, hi = i.bmin, i.bmax
        local x, z = max(abs(lo[1]), abs(hi[1])), max(abs(lo[3]), abs(hi[3]))
        a.occ605 = { sqrt(x * x + z * z) + 4, hi[2] + 6 }
      end
    end
    local o = a.occ605
    if not o or rawget(a, "world") ~= nil or rawget(a, "draw") ~= nil then return false end
    r, y = o[1], (a.y or 0) + o[2]
  end
  local had = kept(S, a); if had ~= nil and S.at[a] == a.x + a.z * 3 + y * 7 then return had end -- (a piece that moved is asked again)
  S.at[a] = a.x + a.z * 3 + y * 7
  return keep(S, a, M.hidden(S, a.x - r, a.z - r, a.x + r, a.z + r, y))
end

return M
