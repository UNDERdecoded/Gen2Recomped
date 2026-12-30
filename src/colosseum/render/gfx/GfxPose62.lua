-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- CHEAPER POSES, THE SAME NUMBERS (GFX-ANDROID60-2, tag "-- droid602"). A skeleton's pose reads every animated channel's
-- key list from its first key up to the clip's current frame (HsdAnim.evaluate): the later in the clip, the dearer. Here a
-- channel is walked ONCE (the same state machine); what it held at each key is kept, and a frame looks its key up (the last
-- one used first, then by halves). The arithmetic after that is evaluate's own, in the same order: bit-identical results
-- (tests/gfx_droid602_test.lua compares them with ==). A channel this cannot hold is left to evaluate.
--
--   ON     clips through the kept key states (false = HsdAnim.evaluate for every channel, as before)
--   LOCAL  (Skeleton._compute) a joint whose nine channel values and parent scale are the last pose's keeps its local matrix

local A = require("src.colosseum.HsdAnim")
local floor = math.floor

local M = { ON = true, LOCAL = true }
M.stats = { tracks = 0, slow = 0 }

local SLP, CON, LIN, SPL0, SPL, KEY = A.OP_SLP, A.OP_CON, A.OP_LIN, A.OP_SPL0, A.OP_SPL, A.OP_KEY

-- (pure) keys -> { n = segments, last = value after the last key, [1 ..] = 8 numbers a segment } or nil (use evaluate).
-- A segment ends at a key that can end evaluate's loop. Its numbers: the latest end time up to here (never falls, so the
-- first segment whose number is over the frame is the one evaluate stops at), kind (0 = holds p0, 1 = line, 2 = curve),
-- t0, d, p0, p1, d0 * d, d1 * d
function M.compile(keys)
  local p0, p1, d0, d1, t0, t1 = 0, 0, 0, 0, 0, 0
  local opI, op = CON, CON
  local s, n, far = {}, 0, -math.huge
  for i = 1, #keys do
    local k = keys[i]
    opI = op
    op = k[4]
    if op == CON or op == LIN then
      p0 = p1; p1 = k[2]
      if opI ~= SLP then d0 = d1; d1 = 0 end
      t0 = t1; t1 = k[1]
    elseif op == SPL0 then
      p0 = p1; d0 = d1; p1 = k[2]; d1 = 0
      t0 = t1; t1 = k[1]
    elseif op == SPL then
      p0 = p1; p1 = k[2]; d0 = d1; d1 = k[3]
      t0 = t1; t1 = k[1]
    elseif op == SLP then
      d0 = d1; d1 = k[3]
    elseif op == KEY then
      p1 = k[2]; p0 = k[2]
    end
    if not (p0 and p1 and d0 and d1 and t1 and t1 == t1) then return nil end
    if op ~= SLP then
      if t1 > far then far = t1 end
      local o, d = n * 8, t1 - t0
      n = n + 1
      s[o + 1] = far
      s[o + 2] = (t1 == t0 or opI == CON or opI == KEY) and 0 or opI == LIN and 1 or 2
      s[o + 3], s[o + 4], s[o + 5], s[o + 6], s[o + 7], s[o + 8] = t0, d, p0, p1, d0 * d, d1 * d
    end
  end
  if n == 0 then return nil end
  s.n, s.last, s.at = n, p1, 0
  return s
end

-- (pure) the value of compiled channel s at `frame` (a number, not NaN)
local function value(s, frame)
  local n = s.n
  if s[(n - 1) * 8 + 1] <= frame then return s.last end
  local at = s.at -- 0-based segment used last
  if not (s[at * 8 + 1] > frame and (at == 0 or s[at * 8 - 7] <= frame)) then
    if at + 1 < n and s[at * 8 + 1] <= frame and s[at * 8 + 9] > frame then at = at + 1
    else
      local lo, hi = 0, n - 1
      while lo < hi do
        local mid = floor((lo + hi) / 2)
        if s[mid * 8 + 1] > frame then hi = mid else lo = mid + 1 end
      end
      at = lo
    end
    s.at = at
  end
  local o = at * 8
  local kind = s[o + 2]
  if kind == 0 then return s[o + 5] end
  local d, x = s[o + 4], frame - s[o + 3]
  if kind == 1 then return s[o + 5] + (s[o + 6] - s[o + 5]) * x / d end
  local t = x / d
  local t2, t3 = t * t, t * t * t
  return s[o + 5] * (2 * t3 - 3 * t2 + 1) + s[o + 6] * (-2 * t3 + 3 * t2) + s[o + 7] * (t3 - 2 * t2 + t) + s[o + 8] * (t3 - t2)
end
M.value = value

-- a clip's channels as one flat list (joint, channel, start, state or false, track), kept on the clip
local function listOf(clip)
  local l = clip._p62
  if l and l.tracks == clip.tracks then return l end
  l = { tracks = clip.tracks }
  local n = 0
  for ji, tracks in pairs(clip.tracks) do
    for ch, tr in pairs(tracks) do
      local s = M.compile(tr.keys)
      M.stats.tracks = M.stats.tracks + 1
      if not s then M.stats.slow = M.stats.slow + 1 end
      l[n + 1], l[n + 2], l[n + 3], l[n + 4], l[n + 5] = ji, ch, tr.start, s or false, tr
      n = n + 5
    end
  end
  l.n = n
  clip._p62 = l
  return l
end
M.listOf = listOf

-- Skeleton.pose's channel loop: chan[joint][channel] = the clip's value at `frame`
function M.sample(clip, frame, chan, skip)
  local l = listOf(clip)
  for i = 1, l.n, 5 do
    local ji = l[i]
    local c = not (skip and skip[ji]) and chan[ji]
    if c then
      local s, f, v = l[i + 3], frame + l[i + 2], nil
      if s and f == f then v = value(s, f) else v = A.evaluate(l[i + 4].keys, f) end
      if v and v == v then c[l[i + 1]] = v end
    end
  end
end

return M
