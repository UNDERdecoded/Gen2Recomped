-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ONLINE RIDERS ON THE COLOSSEUM+ ROADS (cpride1, user 2026-12-28: "In the
-- roads I can't see other players bikes, also their name tags aren't visible
-- if I'm on my bike and their player sprites are visible even if they're off
-- their bikes ... on my bike I don't have my proper look and model"; and
-- "it doesn't seem like it tracks my players right in the road nametags
-- don't travel after a while").
--
-- THE CAUSES (each fixed where it lives, tagged "-- cpride1"):
--   1. the ride state was never sent: ColoPos.ofField sent the hidden Wes's
--      role (idle / walk), so a rider was a walker to everyone. Now mv =
--      "bike" while riding (the world protocol already keeps "bike": an old
--      Colosseum viewer reads it as "walk", the old behaviour).
--   2. a road is 20,480 u long and the wire's x / y stop at +-4,096: every
--      player past that clamped to the edge - the tags "stop travelling after
--      a while". ColoPos now sends a road position past the edge at 1/8
--      scale, flagged by d's UPPER bit (a road has no floor over another; an
--      old viewer just reads "upper floor").
--   3. the road's own 3D pass (RoadPatch.draw3d) never ran the field props'
--      draw that ColoPresence hangs the ghosts on: no other player was drawn on
--      a road at all. RoadPatch.draw3d now draws them.
--   4. ColoOnline hid every name tag while f.playerHidden - and riding hides
--      the field's Wes (the bike model carries him). Riding no longer hides
--      the tags.
--   5. the bike model (the disc's journey bike, World34's) has Wes baked into
--      its skin: riding showed that Wes, never MY LOOK.
--
-- THIS FILE: a rider in a look ON THE BIKE. The bike model's character
-- subtrees hang from 0x86 joints (RideFx.riderJoints). The subtree whose joint
-- count matches the look's own skeleton is Wes's: its posed joint matrices are
-- copied onto the look's skeleton (same rig = the look sits exactly where Wes
-- sits, in the bike's riding pose), Wes's subtree on the bike collapses (the
-- palette trick RideFx uses for the parked bike), and the look is drawn with
-- the bike's world matrix. A look whose rig does not match (another disc
-- person with another skeleton) keeps the bike's own Wes, tinted in the look's
-- colour. Remote riders: their own bike instance (the parked journey bike:
-- its sidecar riders hidden), at their place and heading, their look on it.
-- No game data in this file.

local M = {}
M.ON = true
M.stats = { localDraws = 0, ghostDraws = 0, retargets = 0, fallbacks = 0, noBike = 0 }
M.TAG_LIFT = 6           -- a rider's name tag: this much over the look's height (the bike and the seat)

local function Actor() return require("src.colosseum.field.FieldActor") end
local function Fx() return require("src.colosseum.plus.road.RideFx") end
local function RP() return package.loaded["src.colosseum.plus.road.RoadPatch"] end

local function skelOf(a)
  local m = a and a.m
  local mesh = m and m.mesh
  return mesh and mesh.skin and mesh.skin.skeleton or nil
end
M.skelOf = skelOf

-- the road this field rides on (RoadPatch's state for f), or nil
function M.road(f)
  local R = RP()
  local st = R and R.state
  if st and st.f == f then return st end
  return nil
end

-- is the local player riding on f?
function M.riding(f)
  local st = M.road(f)
  return st ~= nil and st.mode == "ride", st
end

-- the subtree sizes of the bike's character roots: { [root] = size }
function M.subtrees(sk)
  local out = {}
  if not sk then return out end
  local _, roots = Fx().riderJoints(sk)
  for _, r in ipairs(roots) do
    local n = 1
    for k = r + 1, sk.n do
      local p = sk.joints[k].parent or 0
      if p < r then break end
      n = n + 1
    end
    out[r] = n
  end
  return out
end

-- the bike root whose subtree fits a look skeleton of n joints: root, offset
-- (offset 0: look joint k = bike joint root + k - 1; offset 1: the look's
-- joint 1 is a model root above the character root, look k = root + k - 2)
function M.match(subs, n, bsk)
  local best
  local keys = {}
  for r in pairs(subs) do keys[#keys + 1] = r end
  table.sort(keys)
  for _, r in ipairs(keys) do
    local size = subs[r]
    if size == n then return r, 0 end
    if size == n - 1 then best = best or r end
  end
  if best then return best, 1 end
  -- another rig (the journey riders have ~48-51 joints, the field people ~38): the DRIVER = the character root
  -- nearest the bike's centre line (the sidecar rides on the model's +x: real app c4 - the first root, 38 in
  -- bike_hizuki, is Rui in the sidecar), joints matched by their rest places (M.mapping)
  if keys[1] and n and n > 0 then
    local pick, px = keys[1], math.huge
    if bsk and bsk.restWorld then
      for _, r in ipairs(keys) do
        local sx, cnt = 0, 0 -- the subtree's mean x (a root joint can sit at the origin with its body offset below it)
        for k = r, math.min(r + subs[r] - 1, #bsk.restWorld) do local w = bsk.restWorld[k]; if w then sx, cnt = sx + w[4], cnt + 1 end end
        local ax = cnt > 0 and math.abs(sx / cnt) or math.huge
        if subs[r] >= 8 and ax < px then pick, px = r, ax end
      end
    end
    return pick, 0
  end
  return nil
end

local function copy12(dst, src) for q = 1, 12 do dst[q] = src[q] end end

-- the first character root (flags 0x86) of a skeleton, its subtree's joints
local function subtreeOf(sk, r)
  local out = { r }
  for k = r + 1, sk.n do
    local p = sk.joints[k].parent or 0
    if p < r then break end
    out[#out + 1] = k
  end
  return out
end
function M.charRoot(sk)
  for j = 1, sk.n do if (sk.joints[j].flags or 0) % 256 == 0x86 then return j end end
  return nil
end

-- the rigs differ (the journey Wes: 51 joints, the field Wes: 38 - an extra joint here and there): each look joint
-- takes the bike joint nearest its own rest place (both relative to their character root, scaled by the rig's height);
-- joints above the look's character root take the bike root's parent. Cached per (look skeleton, bike skeleton, root).
function M.mapping(lsk, bsk, broot)
  local cache = rawget(lsk, "_cpride1Map")
  if not cache then cache = setmetatable({}, { __mode = "k" }); rawset(lsk, "_cpride1Map", cache) end
  local per = cache[bsk]
  if per and per[broot] ~= nil then return per[broot] or nil end
  per = per or {}; cache[bsk] = per
  local lroot = M.charRoot(lsk)
  if not (lroot and lsk.restWorld and bsk.restWorld) then per[broot] = false; return nil end
  local function rel(sk, list, r)
    local o, base = {}, sk.restWorld[r]
    local lo, hi = math.huge, -math.huge
    for _, k in ipairs(list) do
      local w = sk.restWorld[k]
      local p = { w[4] - base[4], w[8] - base[8], w[12] - base[12] }
      o[k] = p
      lo, hi = math.min(lo, p[2]), math.max(hi, p[2])
    end
    local h = math.max(1e-6, hi - lo)
    for _, p in pairs(o) do p[1], p[2], p[3] = p[1] / h, p[2] / h, p[3] / h end
    return o
  end
  local ll, bl = subtreeOf(lsk, lroot), subtreeOf(bsk, broot)
  local lp, bp = rel(lsk, ll, lroot), rel(bsk, bl, broot)
  local map = {}
  for k = 1, lroot - 1 do map[k] = bsk.joints[broot].parent or broot end
  for _, k in ipairs(ll) do
    local best, bd = broot, math.huge
    local a = lp[k]
    for _, j in ipairs(bl) do
      local b = bp[j]
      local d = (a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2
      if d < bd then best, bd = j, d end
    end
    map[k] = best
  end
  for k = 1, lsk.n do if not map[k] then map[k] = broot end end
  per[broot] = map
  return map
end

-- ridepose1: the look's own parts and the bike rider's (RidePose1), cached; nil = not a person's skeleton
function M.riderParts(sk, bsk, root)
  local RPs = require("src.colosseum.online.RidePose1")
  local c = rawget(sk, "_ridepose1")
  if c == nil then
    local ok, p = pcall(RPs.parts, sk.joints, sk.restWorld, 1, sk.n)
    c = ok and p or false; rawset(sk, "_ridepose1", c)
  end
  local t = rawget(bsk, "_ridepose1")
  if not t then t = {}; rawset(bsk, "_ridepose1", t) end
  if t[root] == nil then
    local ok, p = pcall(RPs.parts, bsk.joints, bsk.restWorld, root, root + (M.subtrees(bsk)[root] or 1) - 1)
    t[root] = ok and p or false
  end
  if c and t[root] then return c, t[root] end
  return nil
end

-- draw look actor `a` on bike skeleton `bsk` (posed this frame) with world W
function M.drawRetarget(a, bsk, root, offset, W, vp, view, opts)
  local sk = skelOf(a)
  if not (sk and bsk and root) then return false end
  local S = getmetatable(sk).__index
  local own = rawget(sk, "_palette")
  local bw = bsk.world
  local LP, BP = M.riderParts(sk, bsk, root)
  local map = not LP and M.mapping(sk, bsk, root)
  -- ridepose1: the look actor stood where it was last drawn (the road's start): past the CHARACTER DISTANCE the gfx skipped it
  a.x, a.y, a.z = W[4], W[8], W[12]
  a.lodKeep, a.hidden = true, nil
  rawset(sk, "_palette", function(self)
    local w = self.world
    if LP then
      local okP, eP = pcall(require("src.colosseum.online.RidePose1").pose, self.joints, self.restWorld, self.n, LP, bw, bsk.restWorld, BP, w)
      if not okP then M.lastError = tostring(eP) end
    else
    for k = 1, self.n do
      local j
      if map then j = map[k]
      else
        j = root + k - 1 - offset
        if k == 1 and offset == 1 then j = bsk.joints[root].parent or 0 end
      end
      local src = bw[j]
      if src and w[k] then copy12(w[k], src) end
    end
    end
    if own then own(self) else S._palette(self) end
  end)
  local ow = rawget(a, "world")
  a.world = function() return W end
  local ok = pcall(a.draw, a, vp, view, opts)
  a.world = ow
  rawset(sk, "_palette", own)
  if ok then M.stats.retargets = M.stats.retargets + 1 end
  return ok
end

-- one draw of the bike with its palette changed after the normal pass:
-- keep(root) false = that character subtree collapses
local function drawMasked(bsk, keep, fn)
  local h = bsk and rawget(bsk, "_plusHide")
  if not h then return fn() end
  local own = rawget(bsk, "_palette")
  rawset(bsk, "_palette", function(self)
    if own then own(self) else getmetatable(self).__index._palette(self) end
    local pal = self.pal
    for _, k in ipairs(h.slots) do
      if not keep(h.slotRoot[k]) then local o = (k - 1) * 12; for q = 1, 12 do pal[o + q] = 0 end end
    end
  end)
  local ok, r = pcall(fn)
  rawset(bsk, "_palette", own)
  if not ok then error(r, 0) end
  return r
end
M.drawMasked = drawMasked

-- ---- the local rider in MY LOOK ----------------------------------------------------------------

-- the look actor for the local player (ColoSelfLook's: WES WEARS on and a look chosen), or nil
function M.localLook(f)
  local SL = require("src.colosseum.online.ColoSelfLook")
  local look, rowId, tint, parts = SL.wanted()
  if not look then return nil end
  local st = SL.actorFor(f, look, rowId, tint, parts)
  return st and st.actor, st and st.tint
end

-- per frame (ColoOnline's post-update): the road's rider draw wrapped once per rider actor
function M.step(f, dt)
  if not M.ON then return end
  local st = M.road(f)
  local a = st and st.rider
  if not a or rawget(a, "_cpride1") then return end
  local orig = a.draw
  rawset(a, "_cpride1", orig)
  a.draw = function(self, vp, view, opts)
    local road = M.road(f)
    local look, tint = nil, nil
    if road and road.mode == "ride" and road.rider == self then look, tint = M.localLook(f) end
    if not look then return orig(self, vp, view, opts) end
    local bsk = skelOf(self)
    Fx().installHide(self)
    local root, offset = M.match(M.subtrees(bsk), (skelOf(look) or {}).n or -1, bsk)
    local g = love.graphics
    if not root then
      M.stats.fallbacks = M.stats.fallbacks + 1
      if tint then g.setColor(tint[1], tint[2], tint[3], 1) end
      local r = orig(self, vp, view, opts)
      g.setColor(1, 1, 1, 1)
      return r
    end
    local r = drawMasked(bsk, function(rt) return rt ~= root end, function() return orig(self, vp, view, opts) end)
    local W = road.W or Fx().matrix(self.x, self.y, self.z, road.heading or 0, 0, 0)
    if tint then g.setColor(tint[1], tint[2], tint[3], 1) end
    M.drawRetarget(look, bsk, root, offset, W, vp, view, opts)
    g.setColor(1, 1, 1, 1)
    M.stats.localDraws = M.stats.localDraws + 1
    return r
  end
end

-- ---- remote riders --------------------------------------------------------------------------------

-- the bike model for ghosts on this field (the parked journey bike), cached per field models
function M.bikeModel(f)
  local c = f._cpride1Bike
  if c and c.models == f.models then return c.m or nil end
  local EvI = require("src.colosseum.Ev34Import")
  local T = EvI.TRAVEL
  local name = T.RIDER_OFF
  local rec = f.modelRec and f:modelRec(T.RIDER_OFF, T.ARCHIVE)
  if not rec and f.modelRec then rec = f:modelRec(T.RIDER_ON, T.ARCHIVE); name = T.RIDER_ON end
  local m
  if rec then
    local okM, m0 = pcall(Actor().model, f, rec)
    if okM and m0 and m0.mesh and m0.mesh.skin then m = m0; m._cpride1Name = name end
  end
  f._cpride1Bike = { models = f.models, m = m or false }
  return m
end

-- a ghost's own bike actor
function M.bikeFor(f, g)
  local m = M.bikeModel(f)
  if not m then return nil end
  if g.bike and g.bike.m == m then return g.bike end
  local A = Actor()
  local b = A.new(m, nil, g.actor.x, g.actor.y, g.actor.z, 0)
  b.clip, b.clipIx, b.frame, b.role = A.clip(m, 1) or false, 1, 0, "ride"
  pcall(function() require("src.colosseum.field.Rider35").attach({ rider = b, riderName = m._cpride1Name }, f) end)
  Fx().installHide(b)
  g.bike = b
  return b
end

-- one frame of a riding ghost's bike clip (the riders' loop at the ground speed)
function M.update(f, g, dt, speed)
  local b = M.bikeFor(f, g)
  if not b then return end
  local a = g.actor
  b.x, b.y, b.z, b.facing = a.x, a.y, a.z, a.facing
  b.rate = math.max(0.15, math.min(2, math.abs(speed or 0) / 150))
  pcall(b.update, b, dt or 0)
end

-- draw a riding ghost: its bike (riders hidden) + its look in the riding pose; false = draw it walking
function M.drawGhost(f, g, vp, view, opts)
  if not M.ON then return false end
  local b = M.bikeFor(f, g)
  if not b then M.stats.noBike = M.stats.noBike + 1; return false end
  local a = g.actor
  local W = Fx().matrix(a.x, a.y, a.z, math.rad(a.facing or 0), 0, 0)
  b.world = function() return W end
  local bsk = skelOf(b)
  local subs = M.subtrees(bsk)
  local root, offset = M.match(subs, (skelOf(a) or {}).n or -1, bsk)
  local gfx = love.graphics
  gfx.setColor(1, 1, 1, 1)
  if root then
    pcall(drawMasked, bsk, function() return false end, function() return b:draw(vp, view, opts) end)
    local c = g.tint
    if c then gfx.setColor(c[1], c[2], c[3], 1) end
    M.drawRetarget(a, bsk, root, offset, W, vp, view, opts)
  else
    -- another rig: the bike's own rider (the biggest subtree = Wes) in the look's colour; the sidecar hidden
    M.stats.fallbacks = M.stats.fallbacks + 1
    local wes, best = nil, -1
    for r, n in pairs(subs) do if n > best then wes, best = r, n end end
    local c = g.tint
    if c then gfx.setColor(c[1], c[2], c[3], 1) end
    pcall(drawMasked, bsk, function(rt) return rt == wes end, function() return b:draw(vp, view, opts) end)
  end
  b.world = nil
  gfx.setColor(1, 1, 1, 1)
  M.stats.ghostDraws = M.stats.ghostDraws + 1
  return true
end

return M
