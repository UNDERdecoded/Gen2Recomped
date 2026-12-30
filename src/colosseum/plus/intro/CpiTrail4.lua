-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- MEW / MEWTWO ENERGY TRAILS ON THE RIG (cptrail4). The user (2026-12-27): "some of the trails on new and mewtwo could be
-- in better areas" (new = Mew). Before: a shot's { actor = "mew" } ribbon drew ONE polyline through a guessed body centre
-- (lerp root joint -> head 0.35), so the trail floated beside / under the body (Mew's root sits far below its hovering
-- idle) and could run through the camera on close passes. Now each named actor carries trails from real joints of its
-- posed skeleton (CpiRig.rigOf: the spine pivot = the body core, the tail chain's tip, the arms' tips), one history per
-- anchor, so the trails leave from the body and the tail tip and stream behind the direction of travel; the newest end is
-- the anchor itself (drawRibbon tapers width + alpha toward the oldest point). A sudden jump (a pose snap, a teleport)
-- restarts that anchor's history (no detached streak across the frame); points near the camera are cut (no ribbon through
-- the lens). Colours stay the shot's (Mew pink / cyan, Mewtwo purple). Pure helpers (tests drive them without LOVE).
-- Original code. -- cptrail4

local M = {}
M.ON = true
-- per actor: { anchor, width factor, alpha factor, length factor }
M.SPEC = {
  mew = { { "core", 1.0, 0.85, 1.0 }, { "tail", 0.55, 1.0, 0.6 } },
  mewtwo = { { "core", 1.0, 0.8, 1.0 }, { "tail", 0.6, 1.0, 0.65 }, { "armR", 0.32, 0.6, 0.4 }, { "armL", 0.32, 0.6, 0.4 } },
}
M.MAX = 120        -- points kept per anchor
M.JUMP = 2.2       -- a step longer than JUMP x the actor's height restarts the anchor's history
M.NEAR = 7         -- world units: trail points closer than this to the eye are cut
M.stats = { captures = 0, resets = 0, cut = 0 }

local function sub(a, b) return { a[1] - b[1], a[2] - b[2], a[3] - b[3] } end
local function len(v) return math.sqrt(v[1] * v[1] + v[2] * v[2] + v[3] * v[3]) end
local function apply(w, p)
  return { w[1] * p[1] + w[2] * p[2] + w[3] * p[3] + w[4], w[5] * p[1] + w[6] * p[2] + w[7] * p[3] + w[8], w[9] * p[1] + w[10] * p[2] + w[11] * p[3] + w[12] }
end
M.apply = apply

-- the anchors' joint numbers from a rig (CpiRig.classify / rigOf output); pure
function M.joints(rig)
  if not rig then return nil end
  local j = {}
  j.core = rig.spine or (rig.chain and rig.chain[math.max(1, math.floor(#rig.chain * 0.45))]) or nil
  if rig.tail and rig.tail.tip then j.tail = rig.tail.tip end
  if rig.armR and rig.armR.tip then j.armR = rig.armR.tip end
  if rig.armL and rig.armL.tip then j.armL = rig.armL.tip end
  return j
end

-- world positions of the anchors: sk = the posed skeleton (world[j] row-major 3x4), w = the actor's model matrix
function M.anchorsW(joints, sk, w)
  local out = {}
  if not (joints and sk and sk.world and w) then return out end
  for name, jn in pairs(joints) do
    local q = sk.world[jn]
    if q then out[name] = apply(w, { q[4], q[8], q[12] }) end
  end
  return out
end

-- called by CpIntro.drawActor after the pose: remember this frame's anchors for the actor (only named trail actors)
function M.capture(P, a, spec, w)
  if not (M.ON and M.SPEC[spec.who] and a and a.m and a.m.mesh and a.m.mesh.skin) then return end
  if spec.reflection then return end
  local Rig = require("src.colosseum.plus.intro.CpiRig")
  a.trail4 = a.trail4 or M.joints(Rig.rigOf(a)) or false
  if not a.trail4 then return end
  local an = M.anchorsW(a.trail4, a.m.mesh.skin.skeleton, w)
  if spec.headW and not an.core then an.core = spec.headW end
  P.anch4 = P.anch4 or {}
  P.anch4[spec.who] = an
  M.stats.captures = M.stats.captures + 1
end

-- push this frame's anchors into the histories (h4[who][anchor] = list); H = the actor's height (units); pure
function M.push(h4, who, an, H)
  if not an then return end
  local hw = h4[who] or {}
  h4[who] = hw
  for name, p in pairs(an) do
    local h = hw[name] or {}
    hw[name] = h
    local last = h[#h]
    if last and len(sub(p, last)) > M.JUMP * (H or 10) then
      for i = #h, 1, -1 do h[i] = nil end
      M.stats.resets = M.stats.resets + 1
    end
    h[#h + 1] = { p[1], p[2], p[3] }
    if #h > M.MAX then table.remove(h, 1) end
  end
end

-- the ribbons to draw for one { actor = who, len, w, col, a } spec: a list of { pts, w, col, a } (each pts split where it
-- comes near the eye); nil when the actor has no anchor history (the caller then keeps the old centre trail); pure
-- one Chaikin corner-cutting pass (a whirl sampled once a frame read as a polygon); the end points stay; pure
function M.smooth(p)
  if #p < 3 then return p end
  local o = { p[1] }
  for i = 1, #p - 1 do
    local a, b = p[i], p[i + 1]
    o[#o + 1] = { a[1] * 0.75 + b[1] * 0.25, a[2] * 0.75 + b[2] * 0.25, a[3] * 0.75 + b[3] * 0.25 }
    o[#o + 1] = { a[1] * 0.25 + b[1] * 0.75, a[2] * 0.25 + b[2] * 0.75, a[3] * 0.25 + b[3] * 0.75 }
  end
  o[#o + 1] = p[#p]
  return o
end

-- H (optional) = the actor's height: a hovering / slow actor's trails fade (no scribble of tail loops in place) and every
-- trail is cut at PATH x H of path length (no long streak hanging off a fast dodge)
M.PATH = 11
M.SLOW = 0.05 -- body-core travel per frame (x H) under which the trails fade
function M.speedK(hw, H)
  local c = hw and hw.core
  if not (c and H and #c >= 3) then return 1 end
  local n = math.min(8, #c - 1)
  local d = len(sub(c[#c], c[#c - n])) / n
  local k = d / (M.SLOW * H)
  return k >= 1 and 1 or (k <= 0.2 and 0 or (k - 0.2) / 0.8)
end
function M.expand(h4, rb, eye, H)
  local hw = h4 and h4[rb.actor]
  local spec = M.SPEC[rb.actor]
  if not (hw and spec) then return nil end
  local out = {}
  local sk = M.speedK(hw, H)
  if sk <= 0 then return out end
  for _, s in ipairs(spec) do
    local h = hw[s[1]]
    if h and #h >= 2 then
      local n = math.max(2, math.floor((rb.len or 40) * s[4]))
      local first = math.max(1, #h - n + 1)
      if H then -- the path-length cap, walked back from the newest point
        local acc = 0
        for i = #h, first + 1, -1 do acc = acc + len(sub(h[i], h[i - 1])); if acc > M.PATH * H then first = i - 1; break end end
      end
      local seg = {}
      local function flush() if #seg >= 2 then seg = M.smooth(seg); out[#out + 1] = { pts = seg, w = (rb.w or 1) * s[2], col = rb.col, a = (rb.a or 1) * s[3] * sk } end; seg = {} end
      for i = first, #h do
        local p = h[i]
        if eye and len(sub(p, eye)) < M.NEAR then M.stats.cut = M.stats.cut + 1; flush() else seg[#seg + 1] = p end
      end
      flush()
    end
  end
  return out
end

return M
