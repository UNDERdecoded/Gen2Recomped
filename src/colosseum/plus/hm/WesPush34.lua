-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- STRENGTH r2 (COLOSSEUM_PLUS.md 34.7): WES's PUSH POSE - an ORIGINAL procedural pose made on his own skeleton at run
-- time (no clip from anywhere): both arms forward with the palms at the boulder's face, the body leaning into it, the
-- legs braced (the idle stance's legs, a step back). Nothing is stored: it is solved once per model from the skeleton's
-- own joints -
--   * the HEAD = the highest joint, the HANDS = the two leaf joints farthest out to the sides at the rest pose, each
--     ARM = the chain from the hand up to the joint nearest the body's middle (shoulder);
--   * a small coordinate-descent IK over the arm joints' rotation channels puts each hand at a target in front of the
--     chest (model +z = forward, the field actor's facing);
--   * the LEAN = the spine joint (on the head's chain at about waist height) turned on whichever channel moves the head
--     forward most.
-- Skeleton.pose calls `chanHook` after the clip's channels (one anchored line in src/colosseum/Skeleton.lua); the hook
-- blends the solved pose in by M.w (0..1, eased by Strength34 while a push lasts) and leaves the clip alone at 0.

local M = {}
M.stats = { solved = 0, failed = 0, hooks = 0, why = nil }
M.cache = setmetatable({}, { __mode = "k" })

local abs, sqrt, max = math.abs, math.sqrt, math.max

local function pos(w) return w[4], w[8], w[12] end

-- the skeleton of a field actor (FieldActor -> CmdlMesh.skin -> CmdlSkin.skeleton)
function M.skeletonOf(actor)
  local m = actor and actor.m and actor.m.mesh
  local sk = m and m.skin
  return sk and sk.skeleton or nil
end

-- copy the channels (to restore / snapshot)
local function snap(chan) local o = {}; for i, c in ipairs(chan) do o[i] = { c[1], c[2], c[3], c[4], c[5], c[6], c[7], c[8], c[9] } end; return o end
local function load(chan, s) for i, c in ipairs(s) do local d = chan[i]; for k = 1, 9 do d[k] = c[k] end end end

-- world positions after setting the chan to `base` + `off` (off: { [joint] = { dr1, dr2, dr3 } })
local function evalWith(skel, base, off)
  load(skel.chan, base)
  for j, d in pairs(off) do local c = skel.chan[j]; c[1], c[2], c[3] = c[1] + d[1], c[2] + d[2], c[3] + d[3] end
  skel:_compute()
end

-- solve the pose for a skeleton; base = the stance channels (a snapshot); -> { off = { [j] = { r1, r2, r3 } }, base } | nil, why
function M.solve(skel, base)
  local n = skel.n
  load(skel.chan, base)
  skel:_compute()
  local W = skel.world
  local head, hy = nil, -1e9
  local minY = 1e9
  for i = 1, n do local _, y = pos(W[i]); if y > hy then head, hy = i, y end; if y < minY then minY = y end end
  local H = hy - minY
  if H <= 0 then return nil, "flat skeleton" end
  local kids = {}
  for i = 1, n do local p = skel.joints[i].parent; if p and p > 0 then kids[p] = (kids[p] or 0) + 1 end end
  -- hands: leaves farthest out on each side, between knee and head height
  local hand = {}
  for i = 1, n do
    if not kids[i] then
      local x, y = pos(W[i])
      if y > minY + H * 0.3 and y < hy - H * 0.05 then
        if x > 0 and (not hand.l or x > hand.lx) then hand.l, hand.lx = i, x end
        if x < 0 and (not hand.r or x < hand.rx) then hand.r, hand.rx = i, x end
      end
    end
  end
  if not (hand.l and hand.r) then return nil, "no hands" end
  -- the arm chain: from the hand up to the shoulder (stop where |x| < 0.3 of the hand's reach)
  local function chain(h)
    local out = {}
    local reach = abs((pos(W[h])))
    local j = skel.joints[h].parent
    while j and j > 0 do
      local x = pos(W[j])
      if abs(x) < reach * 0.15 then break end
      table.insert(out, 1, j)
      j = skel.joints[j].parent
    end
    return out
  end
  local arms = { l = chain(hand.l), r = chain(hand.r) }
  if #arms.l == 0 or #arms.r == 0 then return nil, "no arm chain" end
  -- the spine joint: on the head's chain, nearest 0.55 H
  local spine, sd
  do
    local j = skel.joints[head].parent
    while j and j > 0 do
      local _, y = pos(W[j])
      local d = abs(y - (minY + H * 0.55))
      if not sd or d < sd then spine, sd = j, d end
      j = skel.joints[j].parent
    end
  end
  local off = {}
  -- the lean: the spine channel that moves the head most forward (+z) for 0.32 rad
  if spine then
    local hx0, hy0, hz0 = pos(W[head])
    local best, bz
    for ch = 1, 3 do
      for _, sgn in ipairs({ 1, -1 }) do
        local o2 = { [spine] = { 0, 0, 0 } }
        o2[spine][ch] = 0.32 * sgn
        evalWith(skel, base, o2)
        local _, y, z = pos(skel.world[head])
        local score = (z - hz0) - abs(y - hy0) * 0.3
        if not bz or score > bz then best, bz = o2[spine], score end
      end
    end
    if best and bz > H * 0.03 then off[spine] = best end
  end
  -- the arms: hands forward at chest height, a little in from the shoulders
  for _, side in ipairs({ "l", "r" }) do
    local h = hand[side]
    evalWith(skel, base, off)
    local sx, sy, sz = pos(skel.world[arms[side][1]])
    local tx, ty, tz = sx * 0.75, sy - H * 0.05, sz + H * 0.34
    local js = arms[side]
    for _, j in ipairs(js) do off[j] = off[j] or { 0, 0, 0 } end
    local function err()
      evalWith(skel, base, off)
      local x, y, z = pos(skel.world[h])
      return (x - tx) ^ 2 + (y - ty) ^ 2 + (z - tz) ^ 2
    end
    local e = err()
    local step = 0.5
    for _ = 1, 90 do
      local improved = false
      for _, j in ipairs(js) do
        for ch = 1, 3 do
          for _, sgn in ipairs({ 1, -1 }) do
            local o = off[j][ch]
            off[j][ch] = o + step * sgn
            if abs(off[j][ch]) > 2.6 then off[j][ch] = o else
              local e2 = err()
              if e2 < e then e, improved = e2, true else off[j][ch] = o end
            end
          end
        end
      end
      if not improved then step = step * 0.5; if step < 0.01 then break end end
    end
    M.stats["err_" .. side] = sqrt(e) / H
  end
  load(skel.chan, base)
  skel:_compute()
  -- strength3: the LEGS - a braced push stance (the back leg stretched behind, the front knee bent, both feet planted),
  -- solved twice (left back / right back) so the feet can trade places in small steps while the boulder slides
  local legs, feet = {}, {}
  for i = 1, n do
    if not kids[i] then
      local x, y = pos(W[i])
      if y < minY + H * 0.12 then
        if x > 0 and (not feet.l or y < feet.ly) then feet.l, feet.ly = i, y end
        if x < 0 and (not feet.r or y < feet.ry) then feet.r, feet.ry = i, y end
      end
    end
  end
  local stance = {}
  if feet.l and feet.r then
    for _, side in ipairs({ "l", "r" }) do
      local js, j = {}, skel.joints[feet[side]].parent
      while j and j > 0 do
        local _, y = pos(W[j])
        table.insert(js, 1, j)
        if y > minY + H * 0.42 then break end
        j = skel.joints[j].parent
      end
      legs[side] = js
    end
    for si, back in ipairs({ "l", "r" }) do
      local o2 = {}
      for side, js in pairs(legs) do
        for _, j2 in ipairs(js) do o2[j2] = { 0, 0, 0 } end
      end
      for _, side in ipairs({ "l", "r" }) do
        local fj = feet[side]
        evalWith(skel, base, off)
        local fx, fy, fz = pos(skel.world[fj])
        local tz = (side == back) and (fz - H * 0.16) or (fz + H * 0.07)
        local ty = (side == back) and (fy + H * 0.015) or fy
        local function err()
          local all = {}
          for k2, v in pairs(off) do all[k2] = v end
          for k2, v in pairs(o2) do all[k2] = v end
          evalWith(skel, base, all)
          local x, y, z = pos(skel.world[fj])
          return (x - fx) ^ 2 + (y - ty) ^ 2 * 2 + (z - tz) ^ 2
        end
        local e, step = err(), 0.4
        for _ = 1, 70 do
          local improved = false
          for _, j2 in ipairs(legs[side]) do
            for ch = 1, 3 do
              for _, sgn in ipairs({ 1, -1 }) do
                local o = o2[j2][ch]
                o2[j2][ch] = o + step * sgn
                if abs(o2[j2][ch]) > 1.8 then o2[j2][ch] = o else
                  local e2 = err()
                  if e2 < e then e, improved = e2, true else o2[j2][ch] = o end
                end
              end
            end
          end
          if not improved then step = step * 0.5; if step < 0.01 then break end end
        end
        M.stats["leg" .. si .. side] = sqrt(e) / H
      end
      stance[si] = o2
    end
  end
  load(skel.chan, base)
  skel:_compute()
  return { off = off, base = base, H = H, head = head, spine = spine, hands = hand, arms = arms, stance = stance, legs = legs, feet = feet }
end

-- the hook (Skeleton.pose): blend the solved pose over the clip by M.w
local function hook(skel, chan)
  local P = M.cache[skel]
  local w = M.w or 0
  -- strength3: the field's two-bone leg IK (SkeletonIK, run after this hook for a clip) put the clip's feet back -
  -- played: the back foot lifted as in a stride; it is held off while the push pose shows, put back after
  if not P or w <= 0.001 then
    if skel._s34ik then skel.ik, skel._s34ik = skel._s34ik, nil end
    return
  end
  if skel.ik then skel._s34ik, skel.ik = skel.ik, nil end
  M.stats.hooks = M.stats.hooks + 1
  local sA, sB = P.stance and P.stance[1], P.stance and P.stance[2]
  local t = M.step or 0 -- (0 = left leg back, 1 = right leg back; Strength34 steps it while the boulder slides)
  for i, c in ipairs(chan) do
    local b = P.base[i]
    local o = P.off[i]
    local la, lb = sA and sA[i], sB and sB[i]
    for k = 1, 3 do
      local want = b[k] + (o and o[k] or 0)
      if la and lb then want = want + la[k] + (lb[k] - la[k]) * t end
      c[k] = c[k] + (want - c[k]) * w
    end
  end
end

-- make sure the actor's skeleton has the pose solved and the hook set (true = ready)
function M.prepare(actor, stanceClip)
  local skel = M.skeletonOf(actor)
  if not skel then M.stats.why = "no skeleton"; return false end
  if M.cache[skel] == nil then
    local ok, res = pcall(function()
      -- the stance: the idle clip's first frame (else the rest pose)
      skel:pose(stanceClip or nil, 0)
      local base = snap(skel.chan)
      return M.solve(skel, base)
    end)
    if ok and res then M.cache[skel] = res; M.stats.solved = M.stats.solved + 1
    else M.cache[skel] = false; M.stats.failed = M.stats.failed + 1; M.stats.why = tostring(res) end
  end
  if M.cache[skel] then skel.chanHook = hook; return true end
  return false
end

return M
