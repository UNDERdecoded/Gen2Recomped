-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- fgait2 (user 2026-12-29: "for pokemon that are in the sitting position see if you can find an animation frame where its
-- standing from the battle animations and use those!"): A SITTER'S STANDING POSE. A species whose idle sits, lies or
-- crouches (FollowGait: st.sit) is looked up in its own battle clips, from the user's cache at run time: every few frames
-- are posed and judged - all feet on one floor, the hips high over them, the trunk and head as upright as in the idle, the
-- body over its feet and off the ground. The best one becomes the pose it WALKS in: it gets up into it (the joints' own
-- channels blended), FollowStride walks its legs from there, and it sits down again when it stops. Nothing passes ->
-- FollowGait's own unfolding, as before. The search runs inside FollowClips' survey job (a few ms a frame, once per model).
-- Pure: no love.*; no disc data here.

local N = {}
N.ON = not (os and os.getenv and os.getenv("FOLLOWSTAND") == "0")
N.STEP = 3          -- frames between looks
N.GAIN = 0.08       -- the hips must stand this much higher (x leg) than in the idle
N.MIN = 0.64       -- and at least this x the leg's bones over the floor
N.FEET = 0.16       -- x leg: the feet's heights apart at most
N.CLEAR = 0.045     -- x height: the trunk's own skin over the floor
N.TRY = 6           -- candidates looked at by their skin
N.OFF = {[115] = true, [311] = true, [312] = true } -- national dex -> true: no standing pose for it, by eye (NINETALES' lies flat, KANGASKHAN's squats, PLUSLE's / MINUN's leaps)
N.PICK = {          -- national dex -> { clip = i, frame = f }: a frame chosen by eye (numbers only)
  -- fgait3 (seen in the app: SNORLAX slid along on its back, ESPEON / GROWLITHE / ARCANINE walked propped up as in a sit)
  [38] = { clip = 5, frame = 15, tail = 0.6 }, -- (fgait4: tail = how much of that frame its tails take: the rest is the idle's, up off the floor)
 [58] = { clip = 6, frame = 75 }, [59] = { clip = 3, frame = 21 }, [143] = { clip = 7, frame = 93 }, -- fgait4: SNORLAX' calm face, both arms down (5 @ 33 yawned)
  [3] = { clip = 7, frame = 27 }, [289] = { clip = 5, frame = 84 }, -- fgait4: VENUSAUR up on its four feet; SLAKING sitting up (its legs are let down from there)
  [186] = { clip = 2, frame = 21 }, [196] = { clip = 4, frame = 93 }, [199] = { clip = 4, frame = 21 },
}
if os and os.getenv and os.getenv("FOLLOWPICK") == "0" then N.PICK = {} end -- fgait3: before / after film
N.SKIP = { faint = true, ["hit+faint"] = true }
N.stats = { searched = 0, found = 0 }
local abs, max, min, sqrt, huge = math.abs, math.max, math.min, math.sqrt, math.huge

-- the look of a posed skeleton to the rig's legs: mean hip height over the lowest foot (x bones), the feet's spread, ...
function N.look(sk, rig)
  local W = sk.world
  local legs = rig.legs
  local gy, ys = huge, {}
  for i, l in ipairs(legs) do
    local fw = W[l.foot]
    local lo = huge
    if l.mirror or l.alt then lo = fw[8] - (l.fy and max(0, min(l.fy - rig.ground, 0.15 * rig.height)) or 0)
    else for _, c in ipairs(l.cpts or {}) do lo = min(lo, fw[5] * c[1] + fw[6] * c[2] + fw[7] * c[3] + fw[8]) end end
    if lo == huge then lo = fw[8] end
    ys[i] = lo; gy = min(gy, lo)
  end
  local o = { ground = gy, hip = 0, spread = 0, out = 0, low = huge }
  local n = #legs
  local hx, hz, fx, fz = 0, 0, 0, 0
  local L, Lz, Ln, R, Rz, Rn, F, Fn, B, Bn, Fz, Bz = 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
  for i, l in ipairs(legs) do
    local hw, fw = W[l.hip], W[l.foot]
    local len = max(0.3, (l.chain or 0) + max(0, (l.fy or rig.ground) - rig.ground))
    local r = (hw[8] - gy) / len
    o.hip = o.hip + r / n
    o.low = min(o.low, r)
    o.spread = max(o.spread, (ys[i] - gy) / len)
    o.out = o.out + (abs(fw[12] - hw[12]) + 0.6 * max(0, abs(fw[4] - hw[4]) - 0.3 * len)) / len / n
    hx, hz = hx + hw[4] / n, hz + hw[12] / n
    if l.side > 0 then L, Lz, Ln = L + hw[4], Lz + hw[12], Ln + 1 else R, Rz, Rn = R + hw[4], Rz + hw[12], Rn + 1 end
    if l.front > 0 then F, Fz, Fn = F + hw[8], Fz + hw[12], Fn + 1 else B, Bz, Bn = B + hw[8], Bz + hw[12], Bn + 1 end
  end
  o.x, o.z = hx, hz
  if Ln > 0 and Rn > 0 then o.yaw = math.atan2(-(Lz / Ln - Rz / Rn), L / Ln - R / Rn) else o.yaw = 0 end
  if n >= 4 and Fn > 0 and Bn > 0 then o.tilt = math.atan2(F / Fn - B / Bn, max(0.01, Fz / Fn - Bz / Bn)) else o.tilt = 0 end
  local hd = rig.head and W[rig.head]
  if hd then
    local dx, dy, dz = hd[4] - hx, hd[8] - (n >= 4 and (F / max(1, Fn)) or (F + B) / n), hd[12] - hz
    o.head, o.ahead = dy, dz
    o.roll = math.atan2(dx, max(0.1, sqrt(dy * dy + dz * dz)))
  else o.head, o.ahead, o.roll = 0, 0, 0 end
  return o
end

local function channels(sk)
  local o = {}
  for i = 1, sk.n do local c = sk.chan[i]; o[i] = { c[1], c[2], c[3], c[4], c[5], c[6], c[7], c[8], c[9] } end
  return o
end

-- fgait4: the joints of what hangs behind the hips (tails: no leg, no head in or above them) -> { [joint] = true }
function N.behind(sk, rig)
  local W, ends, o = sk.world, rig.ends, {}
  if not ends then return o end
  local back = huge
  for _, l in ipairs(rig.legs) do back = min(back, W[l.hip][12]) end
  local j = 2
  while j <= sk.n do
    local e = ends[j] or j
    local leg = rig.head and rig.head >= j and rig.head <= e
    for _, l in ipairs(rig.legs) do if l.hip <= e and l.hipEnd >= j then leg = true end end
    if leg then
      local inLeg
      for _, l in ipairs(rig.legs) do if l.hip == j then inLeg = l.hipEnd end end
      j = inLeg and inLeg + 1 or j + 1
    else
      local z, n = 0, 0
      for k = j, e do if W[k] then z, n = z + W[k][12], n + 1 end end
      if n > 0 and z / n < back then for k = j, e do o[k] = true end end
      j = e + 1
    end
  end
  return o
end

-- the search. clips = FollowClips.clipList's; getV = the skin reader (FollowRig.skinSample). -> { clip, frame, chan, rig } / nil, why
function N.find(sk, rig, clips, idleIx, idleClip, dex, getV, nv, yield)
  if not (N.ON and rig and #(rig.legs or {}) >= 2) or N.OFF[dex or 0] then return nil, "off" end
  local Rig = require("src.colosseum.follow.FollowRig")
  N.stats.searched = N.stats.searched + 1
  sk:pose(idleClip, 0)
  local ref = N.look(sk, rig)
  local idle0 = channels(sk)
  local h = rig.height
  local legLen = 0
  for _, l in ipairs(rig.legs) do legLen = legLen + max(0.3, l.chain or 0) / #rig.legs end
  local cand = {}
  local pick = N.PICK[dex or 0]
  for _, c in ipairs(clips) do
    if c.clip and not N.SKIP[c.role] and (not pick or pick.clip == c.ix) then
      local nf = max(1, c.clip.frames)
      local best
      for fr = pick and pick.frame or 0, pick and pick.frame or nf - 1, N.STEP do
        sk:pose(c.clip, fr)
        local o = N.look(sk, rig)
        local dyaw = abs(o.yaw - ref.yaw); if dyaw > math.pi then dyaw = 2 * math.pi - dyaw end
        local off = sqrt((o.x - ref.x) ^ 2 + (o.z - ref.z) ^ 2) / h
        local sink = max(0, ref.head - o.head) / h
        local ok = pick or (o.hip >= max(N.MIN, ref.hip + N.GAIN) and o.low >= 0.5 and o.spread <= N.FEET and dyaw < 0.5 and abs(o.tilt) < 0.45
          and abs(o.roll - ref.roll) < 0.35 and abs(o.ground - rig.ground) < 0.8 * h and sink < 0.3)
        if N.DEBUG then N.DEBUG(dex, c, fr, o, ref, dyaw, sink, h, ok) end
        if ok then
          local sc = min(o.hip, 0.97) + 0.4 * min(o.low, 0.95) - 0.8 * o.spread - 0.45 * o.out - 0.5 * dyaw - 0.7 * abs(o.tilt) - 0.7 * abs(o.roll - ref.roll)
            - 0.7 * max(0, o.ahead - ref.ahead) / h - 0.35 * off - 0.9 * sink - 0.6 * abs(o.ground - rig.ground) / h - ((c.role == "hit") and 0.05 or 0)
          if not best or sc > best.sc then best = { sc = sc, clip = c, fr = fr, look = o } end
        end
        if yield and fr % (N.STEP * 6) == 0 then yield() end
      end
      if best then cand[#cand + 1] = best end
    end
  end
  table.sort(cand, function(a, b) return a.sc > b.sc end)
  local why = #cand == 0 and "no frame" or nil
  for i = 1, min(N.TRY, #cand) do
    local b = cand[i]
    local pal = sk:pose(b.clip.clip, b.fr)
    local copy = {}
    for k = 1, #pal do copy[k] = pal[k] end
    local ch = channels(sk)
    if pick then -- fgait3: a picked frame stands on its lowest skin (a lying species' leg list says little about its feet)
      local _, ys, _, _, ny = Rig.skinSample(sk, copy, nv, getV, 600)
      local lo = huge
      for k = 1, ny do lo = min(lo, ys[k]) end
      if lo < huge then b.look.ground = pick.floor and b.look.ground or lo end
      if pick.legs then Rig.FORCE = { joints = #sk.joints, legs = pick.legs } end
    end
    local okR, r2 = pcall(Rig.analyze, sk, copy, nv, getV, dex, b.look.ground)
    if pick then Rig.FORCE = nil end
    if okR and r2 and #r2.legs < #rig.legs then -- (the pose hides a leg from the search: the idle's own list)
      local list = {}
      for k, l in ipairs(rig.legs) do list[k] = { l.hip, l.foot } end
      Rig.FORCE = { joints = #sk.joints, legs = list }
      okR, r2 = pcall(Rig.analyze, sk, copy, nv, getV, dex, b.look.ground)
      Rig.FORCE = nil
    end
    if yield then yield() end
    if okR and r2 and #r2.legs >= #rig.legs then
      -- the trunk off the floor (its low profile), the size still the idle's
      local lo = huge
      for _, q in ipairs(r2.lowProfile or {}) do lo = min(lo, q[2]) end
      local need = min(N.CLEAR * h, huge)
      -- (a tail or a skirt that always lies on the floor is no seat when the hips stand well up)
      if (lo >= need and not r2.sitting) or (b.look.hip >= 0.8 and b.look.low >= 0.72 and lo > -0.05 * h) or pick then
        -- over the idle's own spot: the root moved back under it
        local dx, dz = b.look.x - ref.x, b.look.z - ref.z
        N.stats.found = N.stats.found + 1
        return { clip = b.clip.ix, frame = b.fr, role = b.clip.role, score = b.sc, hip = b.look.hip, hip0 = ref.hip, chan = ch, idle0 = idle0,
          rig = r2, dx = dx, dz = dz, keep = pick and pick.tail and N.behind(sk, rig) or nil, tail = pick and pick.tail } -- fgait4: + keep
      end
      why = r2.sitting and "sits" or "low"
    else why = "legs" end
  end
  return nil, why
end

-- a found pose on a gait state (FollowGait.new): its second gait walks from it
function N.apply(st, found)
  local G = require("src.colosseum.follow.FollowGait")
  local v0 = st.v2
  if not (found and found.rig and v0) then return false end
  local s2 = G.new(found.rig, st.code)
  local pick = N.PICK[found.rig.dex or 0] -- fgait3: (a frame picked by eye stands, whatever the numbers say)
  if not pick and s2.sit and s2.sit.lift and not s2.sit.pitch and s2.sit.lift > 0.15 * found.rig.height then return false end
  local v = s2.v2
  if not v or (v.stub and not pick) then return false end -- (feet without legs: nothing to stand up on)
  v.st = s2
  v.on, v.pose, v.pk = v0.on, found, 0
  st.v2 = v
  return true
end

-- Skeleton._compute's hook (FollowGait.install): the channels between the idle and the standing pose
local TAU = 2 * math.pi
function N.blend(sk, st)
  local v = st.v2
  local P, k = v and v.pose, v and v.pk or 0
  if not P or k < 0.004 then return end
  local chan, C, I = sk.chan, P.chan, P.idle0
  k = k * k * (3 - 2 * k)
  local br = 0.35 * k -- (the idle's breathing goes on in the standing pose)
  local skip, keep = sk.skip2, P.keep -- fgait4: + keep
  for i = 1, sk.n do
    local c, s, z = chan[i], C[i], I[i]
    if s and not (skip and skip[i]) then
      local k = (keep and keep[i]) and k * P.tail or k -- fgait4
      for q = 1, 3 do
        local a = c[q]
        local live = a - z[q]
        if live > 3 or live < -3 then live = 0 end
        local d = s[q] - a
        if d > math.pi or d < -math.pi then d = d - TAU * math.floor(d / TAU + 0.5) end
        c[q] = a + d * k + live * br
      end
      for q = 4, 9 do c[q] = c[q] + (s[q] - c[q]) * k end
    end
  end
  local r = chan[1]
  r[4], r[6] = r[4] - P.dx * k, r[6] - P.dz * k
end

return N
